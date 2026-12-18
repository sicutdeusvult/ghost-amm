"""Rehearse orders from the VM with the Rust service's scanner, fills and refunds.

Compile just an integration test in an isolated copy. The only change to pinned
source there is the ring ID used to derive PDAs and commitments. Never build a
service from this copy. No Solana node, operator input or production setup.
"""
import argparse
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
CORE = 'b6aefb4f261b0aced8b7db214c7d779c17b0373587f389356ddcd1cc92dc91aa'
RING = '183,1,60,122,15,43,54,174,80,106,198,116,139,34,88,99,165,23,222,104,179,234,135,86,217,197,165,148,206,238,0,61'


def prepare(path):
    for sub in ('circuit', 'refund', 'host', 'verifier'):
        shutil.copytree(ROOT / 'engine' / sub, path / 'engine' / sub,
                        ignore=shutil.ignore_patterns('target', '.git', 'node_modules'))
    host = path / 'engine/host'
    source = host / 'src/core.rs'
    raw = source.read_bytes()
    marker = b'const RING:[u8;32]=[84;32];'
    if hashlib.sha256(raw).hexdigest() != CORE or raw.count(marker) != 1:
        raise ValueError('Review the pinned host source and test address first.')
    source.write_bytes(raw.replace(marker, f'const RING:[u8;32]=[{RING}];'.encode('ascii')))
    # Keep the temporary crate incapable of starting the operator service.
    shutil.rmtree(host / 'src/bin')
    (path / 'tools').mkdir()
    (path / 'tools/proof-review').symlink_to(ROOT / 'tools/proof-review', target_is_directory=True)
    spec = host / 'tests/offline_application.rs'
    spec.write_bytes(spec.read_bytes() + b'\n' + (HERE / 'handoff.rs').read_bytes())
    return host


def run_test(host, env, target, name):
    test = subprocess.run(['cargo', 'test', '--frozen', '--release', '--test', target,
                           '--', '--ignored', '--exact', name, '--nocapture', '--color', 'never'],
                          cwd=host, env=env, text=True, stdout=subprocess.PIPE)
    print(test.stdout, end='', flush=True)
    test.check_returncode()
    # cargo also exits zero when an exact name no longer matches a test.
    if f'test {name} ... ok' not in test.stdout.splitlines():
        raise RuntimeError(f'Missing expected test result for {name}')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--fixtures', type=Path, default=HERE / 'fixtures')
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--pool-only', action='store_true', help='Use the loopback SPR prover only')
    mode.add_argument('--prove', action='store_true', help='Requires the seeded GHOST setup and loopback SPR prover')
    args = parser.parse_args()
    if args.fixtures.resolve() == (HERE / 'fixtures').resolve():
        digest = hashlib.sha256((args.fixtures / 'orders.json').read_bytes() +
                                (args.fixtures / 'roots.json').read_bytes()).hexdigest()
        proof_digest = hashlib.sha256((args.fixtures / 'proofs.bin').read_bytes()).hexdigest()
        if (digest != '94cbe5a96452b414d87327db332d7c09539a7318896ba75bece6ab346090925b' or
                proof_digest != '46d3bfa66943537218af0443e3183f539bc27022bf218d3a2ff6110c1032f1e5'):
            parser.error('Reference fixture changed')
    elif args.fixtures.resolve() == (HERE / 'fixtures/agave').resolve():
        expected = {
            'proofs.bin': 'a8d5e71b863934fb6a09f05fe93d0ccfa372237db3f4758d29608193bb4856fe',
            'orders.json': '8147f77bf00d3d3e41c1356095e31804e64344318cc3283e2f15800cc2fdd342',
            'roots.json': 'bb3dbda09c7229ca19bd0fbeec72c756f978b043c9d3d2fbbe9653a6ae866774',
        }
        if any(hashlib.sha256((args.fixtures / k).read_bytes()).hexdigest() != v for k, v in expected.items()):
            parser.error('Agave fixture changed')
    else:
        print('Checking custom synthetic fixtures, outside the reference digest pins.', flush=True)
    env = dict(os.environ, GHOST_FIXTURE_PATH=str(args.fixtures.resolve()), CARGO_NET_OFFLINE='true',
               CARGO_PROFILE_RELEASE_OPT_LEVEL='0', CARGO_PROFILE_RELEASE_DEBUG='0', CARGO_INCREMENTAL='0',
               RUSTUP_TOOLCHAIN='1.98.1', RUSTUP_AUTO_INSTALL='0', NO_PROXY='127.0.0.1,localhost',
               no_proxy='127.0.0.1,localhost')
    env['CARGO_TARGET_DIR'] = str(Path(env.get('CARGO_TARGET_DIR', ROOT / 'engine/host/target/host-check')).resolve())
    env.pop('GHOST_PROVE_HANDOFF', None)
    env.pop('GHOST_FIXTURE_CREATION', None)
    env.pop('GHOST_FIXTURE_CONSTANTS', None)
    if args.fixtures.resolve() == (HERE / 'fixtures/agave').resolve():
        creation = HERE / 'fixtures/creation.json'
        constants = ROOT / 'deployments/mainnet/constants.json'
        if (hashlib.sha256(creation.read_bytes()).hexdigest() != '35cf806e96982b06f5467ae85a62483111432b0a78fd646806bbe6396f32f900' or
                hashlib.sha256(constants.read_bytes()).hexdigest() != '7afdf5c220d2adb265a4429b775425674c1859dd2e5ee6d19c518f7e61e11315'):
            parser.error('Creation fixture or deployment constants changed')
        env['GHOST_FIXTURE_CREATION'] = str(creation)
        env['GHOST_FIXTURE_CONSTANTS'] = str(constants)
    if args.pool_only:
        env['GHOST_PROVE_HANDOFF'] = 'pool'
    if args.prove:
        if not env.get('GHOST_TEST_CANDIDATE') or not env.get('GHOST_TEST_XARK_SHA256'):
            parser.error('Set the marked test candidate and reviewed Xark digest first.')
        env['GHOST_PROVE_HANDOFF'] = '1'
    env['GHOST_TEST_SDK_PROOFS'] = str(args.fixtures.resolve() / 'proofs.bin')
    run_test(ROOT / 'engine/host', env, 'sdk_proofs', 'client_proof_bundle')
    with tempfile.TemporaryDirectory(prefix='ghost-read-') as name:
        host = prepare(Path(name))
        run_test(host, env, 'offline_application', 'sdk_order_handoff')


if __name__ == '__main__':
    main()
