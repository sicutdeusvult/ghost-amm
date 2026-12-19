#!/usr/bin/env python3
"""Read-only inventory of a V70 application bundle against the recorded deployment.

Exit 0 means the selected file checks passed. This never approves production,
runs a supplied tool, generates proofs, reads a wallet or makes an RPC call.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

from rebuild_mainnet import BINARY, CONSTANTS, KEYS, PROGRAM, ROOT
from settlement_inputs import PTAU, digest, plain, read, require

DEPLOYMENT = ROOT / 'deployments/mainnet'
POWER = 'powersOfTau28_hez_final_15.ptau'
BUILD = Path('target/xark/ghost-amm-note-binding')
PROJECT = {'market': 'circuit', 'refund': 'refund'}
# docs/STATUS.md pins the bytes of contribution_0001.json for each setup.
RECORD = {
    'market': 'd870992b6533aee240755cad4225062b0f8b202af1bd7ebd991a59dcecb66ab8',
    'refund': '7d677a8d259f5438a46c608929a2519dcb93e401b4ac252e2dea1e58d32afb4a',
}
ERRORS = (OSError, ValueError, RuntimeError, subprocess.SubprocessError)
# Cold module loads through /mnt/c can be slow. This bounds the entire Node
# invocation, not the hashing operation alone.
SDK_TIMEOUT_SECONDS = 90


class PlatformError(ValueError):
    """Only locally defined status codes are safe to include in a report."""


def sha(data):
    return hashlib.sha256(data).hexdigest()


def strict_json(data):
    def unique(pairs):
        result = dict(pairs)
        require(len(result) == len(pairs))
        return result
    obj = json.loads(data, object_pairs_hook=unique)
    require(isinstance(obj, dict))
    return obj


def exact(path, size):
    require(plain(path).stat().st_size == size)
    with path.open('rb') as stream:
        data = stream.read(size + 1)
    require(len(data) == size)
    return data


# Run only the installed, locked SDK from this reviewed checkout. Public input
# travels over stdin. No candidate code, command-line values or error logs.
SDK_CHECK = """
import { readFileSync } from 'node:fs';
import { getAddressEncoder } from '@solana/kit';
import { hashBytes } from '@heliuslabs/spr/internal';
import { initializePoseidon, ShieldedAddress } from '@heliuslabs/spr/keypair';
const { expected, wallet, platform } = JSON.parse(readFileSync(0, 'utf8'));
await initializePoseidon();
const a = ShieldedAddress.fromBytes(Uint8Array.from(Buffer.from(platform, 'hex')));
const id = getAddressEncoder().encode(expected.program);
const hex = b => Buffer.from(b).toString('hex');
const le = b => hex(Uint8Array.from(b).reverse());
function reject(reason) { process.exitCode = 2; process.stdout.write(reason); }
if (wallet === expected.program || a.signingPublicKey.signatureType() !== 'ed25519' ||
    a.solanaAddress() !== wallet || hex(a.toBytes()) !== platform) reject('wallet');
else if (hex(id) !== expected.id || le(hashBytes(id)) !== expected.ringField) reject('program');
else if (le(a.ownerHash()) !== expected.platform) reject('owner');
else process.stdout.write('match');
"""


def check_values(path, expected, bundle):
    # Exactly the five public lines from ghost-values.sh. The checksum detects
    # damage but does not authenticate the viewing public key.
    data = read(path)
    lines = data.split('\n')
    require(len(lines) == 6 and lines[-1] == '' and lines[0] == 'GHOST values 1')
    require(lines[1] == 'program ' + PROGRAM)
    require(re.fullmatch('platform [0-9a-f]{198}', lines[2]))
    require(re.fullmatch(r'platform-wallet [1-9A-HJ-NP-Za-km-z]{32,44}', lines[3]))
    require(lines[4] == 'check ' + sha(('\n'.join(lines[:4]) + '\n').encode('ascii')))
    node = shutil.which('node')
    if not node or not Path(node).is_absolute():
        raise PlatformError('node_unavailable')
    if bundle:
        require(not Path(node).resolve().is_relative_to(bundle.resolve()))
        require(not (ROOT / 'launchpad').resolve().is_relative_to(bundle.resolve()))
    payload = dict(expected=expected, wallet=lines[3].split()[1], platform=lines[2].split()[1])
    try:
        run = subprocess.run([node, '--input-type=module', '--eval', SDK_CHECK],
                             cwd=ROOT / 'launchpad', env={'PATH': os.defpath},
                             input=json.dumps(payload).encode('ascii'), timeout=SDK_TIMEOUT_SECONDS,
                             stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    except subprocess.TimeoutExpired:
        raise PlatformError('sdk_timeout') from None
    except (OSError, subprocess.SubprocessError):
        raise PlatformError('sdk_error') from None
    if run.returncode == 2:
        raise PlatformError({b'wallet': 'wallet_mismatch', b'program': 'program_mismatch',
                             b'owner': 'owner_mismatch'}.get(run.stdout, 'sdk_error'))
    if run.returncode != 0 or run.stdout != b'match':
        raise PlatformError('sdk_error')


def phase1(keys, ptau):
    require(digest(ptau, 'blake2b') == PTAU[POWER])
    require(read(keys / 'phase1.txt').splitlines() == [
        'blake2b ' + PTAU[POWER], f'bytes {plain(ptau).stat().st_size}', 'public yes',
        'file ' + POWER, 'power 15'])


def compressed_vk(vk):
    """Serialize a pinned Solana VK in Xark 0.3.1's compressed Arkworks layout."""
    # The input is always the trusted public file, never a supplied point.
    # G2 uses c0, c1 on the wire and compares c1 first to choose the sign.
    q = 21888242871839275222246405745257275088696311157297823662689037894645226208583

    def point(at, size):
        encoded = vk[at:at + size * 2]
        if not any(encoded):
            return bytes(size - 1) + b'\x40'
        x = bytearray(encoded[:size])
        for offset in range(2 * size - 32, size - 1, -32):
            y = int.from_bytes(encoded[offset:offset + 32], 'little')
            if y:
                if y > q // 2:
                    x[-1] |= 128
                break
        return bytes(x)

    require(len(vk) > 448 and len(vk) % 64 == 0)
    count = (len(vk) - 448) // 64
    return (point(0, 32) + b''.join(point(i, 64) for i in (64, 192, 320))
            + count.to_bytes(8, 'little') + b''.join(point(i, 32) for i in range(448, len(vk), 64)))


def pinned_vk(name):
    _, fields, fingerprint = KEYS[name]
    vk = exact(DEPLOYMENT / 'verifier' / f'{name}.verifying_key.solana.bin', 448 + (fields + 1) * 64)
    require(sha(vk) == fingerprint)
    return vk


def check_export(bundle, name):
    vk = pinned_vk(name)
    require(exact(bundle / 'export' / name / 'verifying_key.solana.bin', len(vk)) == vk)


def check_record(folder, name):
    require(read(folder / 'contribution_count').strip() == '1')
    require([p.name for p in folder.glob('contribution_*.json')] == ['contribution_0001.json'])
    record = read(folder / 'contribution_0001.json')
    require(sha(record.encode()) == RECORD[name])
    data = strict_json(record)
    before = exact(folder / 'baseline_delta_g1.bin', 32).hex()
    require(data.get('prev_delta_g1') == before)
    after = data.get('new_delta_g1')
    require(isinstance(after, str) and re.fullmatch('[0-9a-f]{64}', after) and after != before)
    return bytes.fromhex(after)


def check_pk(path, vk, after, domain):
    # Xark 0.3.1 ceremony output uses XKPK v2, compressed mode. Inspect the
    # embedded VK, delta and vector framing. The full ceremony still needs
    # verification by a separately trusted Xark build.
    size = plain(path).stat().st_size
    with path.open('rb') as stream:
        require(stream.read(14) == b'XKPK\x02\x00' + domain.to_bytes(8, 'little'))
        require(stream.read(len(vk)) == vk)
        require(len(stream.read(32)) == 32 and stream.read(32) == after)
        lengths = []
        for width in (32, 32, 64, 32, 32):
            raw = stream.read(8)
            require(len(raw) == 8)
            count = int.from_bytes(raw, 'little')
            require(count and stream.tell() + count * width <= size)
            stream.seek(count * width, os.SEEK_CUR)
            lengths.append(count)
        require(lengths[0] == lengths[1] == lengths[2] and lengths[3] == domain - 1)
        require(stream.tell() == size)


def circuit_pin(record, project):
    name = str(Path(project) / BUILD / 'circuit.xbc')
    # Never open paths found in an operator-supplied manifest or deps file.
    lines = [line for line in read(record).splitlines() if line.endswith('  ' + name)]
    require(len(lines) == 1 and re.fullmatch('[0-9a-f]{64}  ' + re.escape(name), lines[0]))
    return lines[0][:64]


def check_project(bundle, record, name):
    project, fields = PROJECT[name], KEYS[name][1]
    folder = bundle / 'keys' / name
    build = bundle / project / BUILD
    for filename in ('Cargo.toml', 'Cargo.lock', 'src/lib.rs'):
        require(digest(bundle / project / filename) == digest(ROOT / 'engine' / project / filename))
    circuit = circuit_pin(record, project)
    require(digest(build / 'circuit.xbc') == circuit)
    require(digest(bundle / 'keys/circuits' / name / 'circuit.xbc') == circuit)
    for artifact in ('deps', 'sources.json', 'digest', 'schema.json', 'build-key'):
        require(plain(build / artifact).stat().st_size > 0)

    vk = compressed_vk(pinned_vk(name))
    require(exact(folder / 'verifying_key.bin', len(vk)) == vk)
    require(exact(build / 'vk.bin', len(vk)) == vk)
    initial = strict_json(read(folder / 'circuit_meta.json'))
    metadata = read(folder / 'metadata.json')
    require(read(build / 'metadata.json') == metadata)
    final = strict_json(metadata)
    for info in (initial, final):
        require(info.get('circuit_hash') == circuit)
        require(type(info.get('num_public_inputs')) is int and info['num_public_inputs'] == fields)
    require(final.get('protocol') == 'groth16' and final.get('curve') == 'bn254')
    require(final.get('backend_version') == '0.3.1' and final.get('production_safe') is True)
    require(final.get('setup_mode') == 'phase2-from-ptau+mpc[1 contributors]')
    require(final.get('deterministic_rng_seed') is None and final.get('verifying_key_sha256') == sha(vk))
    domain, rows = final.get('qap_domain_size'), final.get('num_constraints')
    require(type(domain) is int and type(rows) is int and 0 < rows <= domain <= 2**15)
    require(domain & (domain - 1) == 0)
    after = check_record(folder, name)
    check_pk(folder / 'proving_key.bin', vk, after, domain)
    require(digest(folder / 'proving_key.bin') == digest(build / 'pk.bin'))


def inventory(bundle=None, values=None, ptau=None, circuits=None):
    checks = {}
    platform_status = 'input_unverified'

    def check(label, supplied, run):
        checks[label] = False
        if supplied:
            try:
                run()
                checks[label] = True
            except ERRORS:
                pass  # No paths, key material, labels, subprocess output or raw errors.

    def platform():
        nonlocal platform_status
        constants = read(DEPLOYMENT / 'constants.json')
        require(sha(constants.encode()) == CONSTANTS)
        try:
            check_values(values, strict_json(constants), bundle)
        except PlatformError as error:
            platform_status = str(error)
            raise
        platform_status = 'matched'

    def program():
        require(digest(bundle / 'engine/sbf/ghost_atomic_cpi_gate.so') == BINARY)

    check('program', bundle, program)
    check('platform_owner', values, platform)
    check('phase1', bundle and ptau, lambda: phase1(bundle / 'keys', ptau))
    for name in PROJECT:
        check(name + '/exported_verifier', bundle, lambda: check_export(bundle, name))
        check(name + '/contribution', bundle, lambda: check_record(bundle / 'keys' / name, name))
        check(name + '/bound_project', bundle and circuits, lambda: check_project(bundle, circuits, name))

    return {'schema': 1, 'release': 'BLOCKED', 'inventory_ok': all(checks.values()),
            'platform_owner_status': platform_status,
            'ceremony_verified': False, 'validator_executed': False,
            'checks': checks, 'failed_or_unchecked': sorted(k for k, ok in checks.items() if not ok)}


def main():
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument('--bundle', type=Path, help='Absolute V70 candidate path, mounted read-only')
    parser.add_argument('--values', type=Path, help='Absolute path to the public GHOST values file')
    parser.add_argument('--ptau', type=Path, help='Absolute path to the public power-15 phase-1 file')
    parser.add_argument('--circuits', type=Path, help='Independently trusted circuit.sha256 record')
    result = inventory(**vars(parser.parse_args()))
    print(json.dumps(result, indent=2, sort_keys=True))
    return 0 if result['inventory_ok'] else 2


if __name__ == '__main__':
    sys.exit(main())
