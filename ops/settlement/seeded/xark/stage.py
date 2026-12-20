"""Stage the seeded V68A application tests outside the source checkout."""
import argparse
import json
import os
from pathlib import Path
import runpy
import shutil
import sys

ROOT = Path(__file__).resolve().parents[4]
sys.path.insert(0, str(ROOT / 'tools/proof-review'))
import fresh

MARKER = b'Synthetic test setup only\n'
BRIDGE_SHA = 'adf9473b849ab2827f0631cd1f43902fdd94b27cb2ea233040c909e6f913e99b'
# Seeds from V68A, public field counts and the SHA-256 of the seeded Solana
# verifier and its standard Xark serialization, respectively.
SEEDED = {
    'market': (4711, 33, '7b44099f722dcd4e147cd5210f962026d2bf5be4f687ea1afb063ac87eb3c9e4',
               '0563b71651cc457a2dfbac13840f37f05220ae73517c7c59a25b8fc6421a3974'),
    'refund': (4712, 6, '2f37aa1eef33d154d5756d5931f490750c9ca587230ba9fb7e66dbc708d247a0',
               '9e7edc0751193a0226432d6f33a70d8e601caceadefbcee6e32b6bbafc15a5bd'),
}


def require(ok):
    if not ok:
        raise ValueError('Seeded test inputs or staging directory did not match')


def new(path):
    require(path.is_absolute() and path.resolve() == path and not path.is_relative_to(ROOT))
    path.mkdir(mode=0o700)


def prepare(work):
    new(work)
    (work / 'home').mkdir()
    (work / 'cargo/registry').mkdir(parents=True)
    gate = runpy.run_path(str(ROOT / 'tools/v68a_local.py'))
    (work / 'cargo/config.toml').write_text(gate['CARGO_CONFIG'])
    for folder, _, _ in fresh.CIRCUITS.values():
        for name in ('Cargo.toml', 'Cargo.lock', 'src/lib.rs', 'rust-toolchain.toml'):
            rel = f'engine/{folder}/{name}'
            pin = ('dbc9ef41d801c3173680ffbadb5b0afbd818eb8b06fee6ed6d88cc8f375984dd'
                   if name == 'rust-toolchain.toml' else fresh.SOURCES[rel])
            fresh.checked(ROOT / rel, pin, work / folder / name)


def worker_bridge():
    """Adapt only the isolated bridge's verifier reference and test guards."""
    source = ROOT / 'tools/proof-review/worker_xark.py'
    fresh.checked(source, BRIDGE_SHA)
    code = source.read_text()
    code = code[:code.index('"""')] + '"""Seeded local test bridge only."""\n' + code[code.index('import os'):]
    code = code.replace("RELEASE / 'deployments/mainnet/verifier'", "RELEASE / 'verifier'")
    code = code.replace("V70 worker proof check failed", "Seeded worker proof check failed")
    code = code.replace('    project = Path.cwd()',
                        f"    require(regular(RELEASE / 'DO_NOT_DEPLOY.txt').read_bytes() == {MARKER!r})\n"
                        "    project = Path.cwd()")
    require("RELEASE / 'verifier'" in code and 'mainnet' not in code and 'DO_NOT_DEPLOY.txt' in code)
    return code


def project(work, dest, name):
    seed, fields, reference, vk_digest = SEEDED[name]
    folder, circuit, schema = fresh.CIRCUITS[name]
    vk = f'{name}.verifying_key.solana.bin'
    fresh.checked(ROOT / 'engine/verifier' / vk, reference, dest / 'verifier' / vk)
    source = work / folder / 'target/xark/ghost-amm-note-binding'
    out = dest / 'projects' / name
    for filename, pin in [('circuit.xbc', circuit), ('schema.json', schema), ('vk.bin', vk_digest)]:
        fresh.checked(source / filename, pin, out / filename)
    metadata = fresh.plain(source / 'metadata.json')
    require(0 < metadata.stat().st_size <= 65536)
    info = json.loads(metadata.read_bytes())
    require(info['production_safe'] is False and info['deterministic_rng_seed'] == seed
            and info['num_public_inputs'] == fields and info['circuit_hash'] == circuit
            and info['verifying_key_sha256'] == vk_digest)
    proving_key = fresh.plain(source / 'pk.bin')
    require(0 < proving_key.stat().st_size <= 64 * 1024 * 1024)
    for file in (proving_key, metadata):
        require(file.stat().st_nlink == 1)
        shutil.copyfile(file, out / file.name)


def stage(work, cli, dest):
    fresh.plain(work, True)
    fresh.plain(cli)
    require(not work.is_relative_to(ROOT) and not cli.is_relative_to(ROOT)
            and cli.stat().st_nlink == 1 and os.access(cli, os.X_OK))
    new(dest)
    for name in SEEDED:
        project(work, dest, name)
    shutil.copyfile(cli, dest / 'xark')
    (dest / 'xark').chmod(0o500)
    (dest / 'worker_xark.py').write_text(worker_bridge())
    (dest / 'worker_xark.py').chmod(0o500)
    (dest / 'DO_NOT_DEPLOY.txt').write_bytes(MARKER)
    print('Both seeded projects match the public test verifiers. No production authorization.')


if __name__ == '__main__':
    os.umask(0o077)
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    sub = parser.add_subparsers(dest='action', required=True)
    sub.add_parser('prepare').add_argument('work', type=Path)
    pack = sub.add_parser('stage')
    for field in ('work', 'cli', 'dest'):
        pack.add_argument(field, type=Path)
    args = parser.parse_args()
    if args.action == 'prepare':
        prepare(args.work)
    else:
        stage(args.work, args.cli, args.dest)
