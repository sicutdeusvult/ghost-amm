"""Build the separate v1.1 self-hosted worker. No signing or service start."""
import argparse
import hashlib
import io
from pathlib import Path
import runpy
import shutil
import tarfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
INTERFACE = 'spr-interface-0.10.0'
ARCHIVE = '2ae17a9d46679cac7fa6877ae8e50c91d31d214260245c6eaf08b7a939ccbb11'
# privacy-rings f328bb498463527664f7bc6455f6d4f69dbdbf56, full verifier directory.
VERIFIERS = '47d4ee1091c38e47e44ce7d486707a3226680b271d0e21ef12908d72cc56c7e7'
SOCKET = '/run/ghost-spp.sock'


def require(ok, message):
    if not ok:
        raise ValueError(message)


def one(data, before, after):
    require(data.count(before) == 1, 'Unexpected worker source')
    return data.replace(before, after)


def regular(path, limit):
    require(path.is_file() and not path.is_symlink() and path.stat().st_size <= limit, 'Invalid source')
    return path.read_bytes()


def verifiers(upstream):
    directory = upstream / 'program-libs/interface/src/verifying_keys'
    files = {}
    tree = hashlib.sha256()
    for path in sorted(directory.iterdir()):
        raw = regular(path, 65536)
        tree.update(path.name.encode('ascii') + b'\0' + hashlib.sha256(raw).digest())
        files[path.name] = raw
    require(len(files) == 136 and tree.hexdigest() == VERIFIERS, 'Unrecognized v1.1 verifier set')
    return files


def interface(host, registry, upstream):
    # Replace only generated verification data, leaving transaction encoders
    # and the instruction ABI used by the V70 worker untouched.
    files = verifiers(upstream)
    source = registry / 'cache/index.crates.io-1949cf8c6b5b557f' / (INTERFACE + '.crate')
    raw = regular(source, 300000)
    require(hashlib.sha256(raw).hexdigest() == ARCHIVE, 'Wrong spr-interface archive')
    target = host / INTERFACE
    target.mkdir(mode=0o700)
    changed = 0
    with tarfile.open(fileobj=io.BytesIO(raw), mode='r:gz') as archive:
        for member in archive:
            part = Path(member.name)
            require(member.isfile() and '..' not in part.parts and part.parts[0] == INTERFACE,
                    'Unexpected archive entry')
            path = host / part
            data = archive.extractfile(member).read()
            if path.parent == target / 'src/verifying_keys':
                rotated = files.pop(part.name)
                if data != rotated:
                    require(part.name.startswith(('transfer_', 'merge_')), 'Non-key source changed')
                    data = rotated
                    changed += 1
            path.parent.mkdir(parents=True, exist_ok=True)
            with path.open('xb') as handle:
                handle.write(data)
    require(not files and changed == 93, 'Incomplete rotation')

    cargo = host / 'Cargo.toml'
    lock = host / 'Cargo.lock'
    manifest = one(cargo.read_text(), 'spr-circuit = "=0.10.0"',
                   'spr-api = "=0.10.0"\nspr-circuit = "=0.10.0"')
    manifest = one(manifest, 'serde_json = "=1.0.154"',
                   'serde = { version = "=1.0.229", features = ["derive"] }\nserde_json = "=1.0.154"')
    require('[patch.' not in manifest, 'Unexpected patch section')
    manifest += '\n[patch.crates-io]\nspr-interface = { path = "' + INTERFACE + '" }\n'
    key = 'name = "spr-interface"\nversion = "0.10.0"\n'
    frozen = one(lock.read_text(), key + 'source = "registry+https://github.com/rust-lang/crates.io-index"\n'
                 + f'checksum = "{ARCHIVE}"\n', key)
    start = frozen.index('name = "ghost-atomic-cpi-host"')
    end = frozen.index('[[package]]', start)
    frozen = frozen[:start] + one(frozen[start:end], ' "spr-circuit",',
                                  ' "spr-api",\n "spr-circuit",') + frozen[end:]
    end = frozen.index('[[package]]', start)
    frozen = frozen[:start] + one(frozen[start:end], ' "serde_json",',
                                  ' "serde",\n "serde_json",') + frozen[end:]
    cargo.write_text(manifest)
    lock.write_text(frozen)


def stage(src, registry, upstream, *, seeded):
    src = src.resolve(strict=True)
    require(not src.is_relative_to(ROOT) and type(seeded) is bool, 'Disposable build required')
    core = (src / 'core.rs').read_text()
    fixture = 'const RING:[u8;32]=[84;32];' in core
    require(fixture == seeded, 'Wrong build identity')
    interface(src.parent, registry, upstream)
    start = core.index('/// The local shielded pool prover.')
    stop = core.index('/// Proves a ring transaction for the tree', start)
    # This is a compile-time transport selection. The release executable never
    # connects to a TCP port, including as fallback after a Unix socket error.
    socket = 'None' if seeded else f'Some("{SOCKET}")'
    core = core[:start] + f'const LOCAL_SPP_SOCKET: Option<&str> = {socket};\ninclude!("local_spp/worker.rs");\n' + core[stop:]
    core = one(core, 'fn prove_ring(prover:&ProverClient,', 'fn prove_ring(prover:&local_spp::Local,')
    if not seeded:
        core = one(core, '/// Every pool transaction of this gate expires long after the clock of the simulated ledger.\n'
                   'const EXPIRY:u64=1_900_000_000;\n', '')
        core = one(core, 'expiry_unix_ts=EXPIRY;', 'expiry_unix_ts=local_spp::expiry();')
    service = src / 'service.rs'
    service.write_text(one(service.read_text(), 'prover:ProverClient,', 'prover:local_spp::Local,'))
    (src / 'core.rs').write_text(core)
    out = src / 'local_spp'
    out.mkdir()
    for name in ('worker.rs', 'local.rs', 'transport.rs', 'tests.rs'):
        shutil.copyfile(HERE / name, out / name)
    for name in ('transfer_ring_1_2', 'transfer_ring_2_4', 'transfer_ring_3_4', 'transfer_eddsa_ring_1_2'):
        for profile, folder in [('current', '2026-12-23-spp-v11-local'), ('previous', '2026-12-20-helius-v1')]:
            shutil.copyfile(ROOT / 'docs/evidence' / folder / f'{name}.key.json', out / f'{profile}-{name}.json')


def candidate(dest, registry, upstream):
    runtime = runpy.run_path(str(HERE.parent / 'runtime/stage.py'))
    host = runtime['stage'](dest, local_inputs=(registry, upstream))
    entry = host / 'src/runtime.rs'
    code = one(entry.read_text(), '--check-helius', '--check-local-spp-v11')
    code = one(code, 'helius-v1', 'local-spp-v11')
    require(code.count('helius::preflight()') == 2, 'Missing release preflight')
    code = code.replace('helius::preflight()', 'local_spp::preflight()')
    code = one(code, 'Helius preflight failed', 'Local SPP preflight failed')
    code = one(code, 'Helius v1 policy and key catalog verified.', 'Local v1.1 catalog and four loaded routes checked.')
    entry.write_text(one(code, 'unverified hosted prover', 'unverified local prover'))
    return host


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument('--registry', required=True, type=Path)
    parser.add_argument('--upstream', required=True, type=Path)
    parser.add_argument('dest', type=Path)
    args = parser.parse_args()
    print(candidate(args.dest.resolve(), args.registry.resolve(strict=True), args.upstream.resolve(strict=True)))
