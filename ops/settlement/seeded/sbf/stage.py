"""Private Agave rehearsal only. Never read or modify an operator project."""
import hashlib
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[4]
sys.path.insert(0, str(ROOT / 'tools'))
from rebuild_mainnet import SOURCES, checked

# The engine target checks SETUP == "seeded" and the program ID [84; 32].
KEYS = {
    'market': (1432, '7b44099f722dcd4e147cd5210f962026d2bf5be4f687ea1afb063ac87eb3c9e4'),
    'refund': (4056, '2f37aa1eef33d154d5756d5931f490750c9ca587230ba9fb7e66dbc708d247a0'),
}
VENDOR = '4806cbc7448546af0c8711883947d12976ecf5f23e49e77e4204e1b1cf95930f'
LOCK = '3dcc188453fa8d5e7f114f6a7d4a72e218757d90652278f9db326b58224fb401'
ELF = 'f284dc89bce36df58e270999cdc2172396160f7eef2b0b63f52d9b1a034b4f04'
SIZE = 94792


def key(name):
    rel = f'verifier/{name}.verifying_key.solana.bin'
    return rel, checked((ROOT / 'engine' / rel).read_bytes(), KEYS[name][1], rel)


def stage(dest):
    dest.mkdir(mode=0o700)
    files = {path: checked((ROOT / 'engine' / path).read_bytes(), pin, path)
             for path, pin in SOURCES.items()}
    files.update(key(name) for name in KEYS)

    # v3 needs the repository's static-syscall dependency patch. Copy that
    # dependency alone. Both Rust sources and the seeded verifier stay intact.
    vendor = ROOT / 'deployments/mainnet/vendor/spr-hasher'
    digest = hashlib.sha256()
    for path in sorted(vendor.rglob('*')):
        if path.is_symlink() or not (path.is_dir() or path.is_file()):
            raise ValueError('unexpected vendor entry')
        if path.is_file():
            rel = path.relative_to(vendor).as_posix()
            raw = path.read_bytes()
            digest.update(rel.encode('ascii') + b'\0' + hashlib.sha256(raw).digest())
            files['vendor/spr-hasher/' + rel] = raw
    if digest.hexdigest() != VENDOR:
        raise ValueError('unexpected static syscall dependency')
    files['program/Cargo.toml'] += b'[patch.crates-io]\nspr-hasher = { path = "../vendor/spr-hasher" }\n'
    # The only lockfile change is removal of this vendored crate's source and checksum.
    drop = (b'source = "registry+https://github.com/rust-lang/crates.io-index"\n'
            b'checksum = "586ea6741991290671566cd7125ed73a27028b0a81b6a5db63522fdee3d89e6d"\n')
    files['program/Cargo.lock'] = checked(files['program/Cargo.lock'].replace(drop, b''), LOCK, 'staged lock')
    for path, raw in files.items():
        target = dest / path
        target.parent.mkdir(parents=True, exist_ok=True)
        with target.open('xb') as f:
            f.write(raw)


def collect(program, output):
    if program.is_symlink() or not program.is_file() or program.stat().st_size != SIZE:
        raise ValueError('unexpected test program')
    raw = checked(program.read_bytes(), ELF, 'seeded test ELF')
    for name, (offset, _) in KEYS.items():
        _, vk = key(name)
        if raw.count(vk) != 1 or not raw.startswith(vk, offset):
            raise ValueError('wrong verifier')
    with output.open('xb') as f:
        f.write(raw)
    print(f'Synthetic test program only, {SIZE} bytes, SHA-256 {ELF}')


if __name__ == '__main__':
    if len(sys.argv) == 3 and sys.argv[1] == 'stage':
        stage(Path(sys.argv[2]))
    elif len(sys.argv) == 4 and sys.argv[1] == 'collect':
        collect(Path(sys.argv[2]), Path(sys.argv[3]))
    else:
        sys.exit('Use build.sh in the disposable worker rehearsal.')
