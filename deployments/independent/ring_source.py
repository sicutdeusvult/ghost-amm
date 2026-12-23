"""Build inputs for an independent Ghost ring. No signing material or RPC."""
import hashlib
import io
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tarfile

from solders.pubkey import Pubkey

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE))
from pool_source import rebind

BASE = ROOT / 'deployments/mainnet'
# The V70 release source, both public single-party verifier keys, platform
# constants, locked dependency graph and the static syscall spr-hasher patch.
SOURCE = '06755c41bd60606bc8146e8b8e119eddd373a1847e80c7b9528331277074e111'
INTERFACE = 'spr-interface-0.10.0'
ARCHIVE = '2ae17a9d46679cac7fa6877ae8e50c91d31d214260245c6eaf08b7a939ccbb11'
MAIN_POOL = Pubkey.from_string('ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW')
MAIN_RING = Pubkey.from_string('DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp')
MAIN_IMAGE = 'a4f1387c6364806454d7d2c6eb2044e10693f0e4c4beafa50c830481f162beee'
SEEDED_RING = Pubkey.from_bytes(bytes([84]) * 32)


def require(ok, label):
    if not ok:
        raise ValueError(label)


def validated(pool, ring):
    excluded = {MAIN_POOL, MAIN_RING, SEEDED_RING, Pubkey.default()}
    require(len({pool, ring}) == 2 and not {pool, ring} & excluded
            and pool.is_on_curve() and ring.is_on_curve(),
            'Use two fresh, separate Solana program addresses')


def v70():
    files = {}
    for path in ('constants.json', 'program/Cargo.toml', 'program/Cargo.lock',
                 'program/src/lib.rs', 'verifier/Cargo.toml', 'verifier/src/lib.rs',
                 'verifier/market.verifying_key.solana.bin', 'verifier/refund.verifying_key.solana.bin'):
        files[path] = (BASE / path).read_bytes()
    for path in (BASE / 'vendor/spr-hasher').rglob('*'):
        require(not path.is_symlink() and (path.is_dir() or path.is_file()), 'Bad vendor entry')
        if path.is_file():
            files[path.relative_to(BASE).as_posix()] = path.read_bytes()
    digest = hashlib.sha256()
    for name in sorted(files):
        digest.update(name.encode('ascii') + b'\0' + hashlib.sha256(files[name]).digest())
    require(digest.hexdigest() == SOURCE, 'Unexpected V70 source or verifier')
    return files


def field(ring):
    # The circuit binds the program address itself, never its ring_auth PDA.
    # Use the launchpad's locked SDK, including a known answer for byte order.
    sdk = """
import { hashBytes } from '@heliuslabs/spr/internal';
import { initializePoseidon } from '@heliuslabs/spr/keypair';
await initializePoseidon();
for (const id of process.argv.slice(1)) {
  process.stdout.write(Buffer.from(hashBytes(Buffer.from(id, 'hex'))).reverse());
}
"""
    node = shutil.which('node')
    require(node and Path(node).is_absolute(), 'Install Node and launchpad dependencies')
    raw = subprocess.run([node, '--input-type=module', '--eval', sdk,
                          bytes(MAIN_RING).hex(), bytes(ring).hex()],
                         env={'PATH': os.defpath}, cwd=ROOT / 'launchpad',
                         stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                         timeout=30, check=True).stdout
    require(len(raw) == 64 and
            raw[:32].hex() == '2569f03f322d8acd0aa8e4cf9df968808a49d96633ce6b82cb80e0ad29661906',
            'Unexpected ring field encoding')
    return raw[32:].hex()


def one(raw, before, after):
    require(raw.count(before) == 1, 'Expected one source anchor')
    return raw.replace(before, after)


def array(value):
    return '[' + ','.join(map(str, bytes.fromhex(value))) + ']'


def interface(dest, crate, pool):
    require(crate.is_file() and not crate.is_symlink() and crate.stat().st_size <= 300000,
            'Expected one spr-interface archive')
    raw = crate.read_bytes()
    require(hashlib.sha256(raw).hexdigest() == ARCHIVE, 'Unexpected spr-interface')
    with tarfile.open(fileobj=io.BytesIO(raw), mode='r:gz') as archive:
        for item in archive:
            path = Path(item.name)
            require(item.isfile() and '..' not in path.parts and path.parts[0] == INTERFACE,
                    'Unexpected archive entry')
            target = dest / path
            target.parent.mkdir(parents=True, exist_ok=True)
            with target.open('xb') as handle:
                handle.write(archive.extractfile(item).read())
    # Default features are disabled in V70. Only the instruction interface is
    # used by this program. The independent pool verifies its own SPP proofs.
    rebind(dest / INTERFACE / 'src/lib.rs', pool)


def stage(pool, ring, crate, dest):
    validated(pool, ring)
    require(not dest.resolve().is_relative_to(ROOT), 'Use scratch space outside the checkout')
    files = v70()
    original = json.loads(files['constants.json'])
    constants = dict(original, program=str(ring), id=bytes(ring).hex(), ringField=field(ring))
    require(constants['ringField'] != original['ringField'], 'Unchanged ring field')
    files['constants.json'] = (json.dumps(constants, indent=2) + '\n').encode()
    src = files['program/src/lib.rs'].decode()
    src = one(src, str(MAIN_RING), str(ring))
    for name in ('id', 'ringField'):
        src = one(src, array(original[name]), array(constants[name]))
    files['program/src/lib.rs'] = src.encode()
    manifest = files['program/Cargo.toml'].decode()
    manifest = one(manifest, 'name = "ghost_ring_mainnet"', 'name = "ghost_ring_independent"')
    manifest = one(manifest, '[features]\nlocal-insecure-test-only = []\n', '')
    manifest = one(manifest, '[patch.crates-io]\n',
                   f'[patch.crates-io]\nspr-interface = {{ path = "../{INTERFACE}" }}\n')
    files['program/Cargo.toml'] = manifest.encode()
    key = 'name = "spr-interface"\nversion = "0.10.0"\n'
    drop = 'source = "registry+https://github.com/rust-lang/crates.io-index"\n'
    files['program/Cargo.lock'] = one(files['program/Cargo.lock'].decode(),
                                      key + drop + f'checksum = "{ARCHIVE}"\n', key).encode()
    dest.mkdir(mode=0o700)
    interface(dest, crate, pool)
    for name, raw in files.items():
        path = dest / name
        path.parent.mkdir(parents=True, exist_ok=True)
        with path.open('xb') as handle:
            handle.write(raw)


def collect(src, binary, dest):
    require(not binary.is_symlink() and binary.is_file() and binary.stat().st_size < 200000,
            'Missing or invalid ring SBF')
    raw = binary.read_bytes()
    require(raw.startswith(b'\x7fELF\x02\x01') and raw[18:20] == b'\xf7\x00', 'Expected SBF ELF')
    require(hashlib.sha256(raw).hexdigest() != MAIN_IMAGE, 'Rejected original mainnet ring image')
    for name, data in v70().items():
        if name.endswith('.solana.bin'):
            require(raw.count(data) == 1, 'Missing or duplicate V70 verifier')
    dest.mkdir(mode=0o700)
    (dest / 'ring.so').write_bytes(raw)
    (dest / 'constants.json').write_bytes((src / 'constants.json').read_bytes())
    print(f'Independent ring candidate, {len(raw)} bytes, SHA-256 {hashlib.sha256(raw).hexdigest()}')


if __name__ == '__main__':
    if len(sys.argv) == 6 and sys.argv[1] == 'stage':
        stage(Pubkey.from_string(sys.argv[2]), Pubkey.from_string(sys.argv[3]),
              Path(sys.argv[4]), Path(sys.argv[5]))
    elif len(sys.argv) == 5 and sys.argv[1] == 'collect':
        collect(*map(Path, sys.argv[2:]))
    else:
        sys.exit('Use ring_build.sh with two public program addresses')
