"""One disposable Agave test. No operator paths, keys or remote ledger."""
import argparse
import json
import os
from pathlib import Path
import runpy
import shutil
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(ROOT / 'tools/proof-review'))
import echo
import fresh as f
from fresh import need, plain
import settlement
import worker_control


def api(folder):
    return runpy.run_path(str(HERE / folder / 'stage.py'))


def sources(dest):
    need(not dest.is_relative_to(ROOT) and not dest.exists(), 'Choose a new test build.')
    worker_control.stage_sources(ROOT, dest)
    fixture = api('fixture')
    fixture['stage'](dest / 'engine/host/src')
    # The existing compile helper reads the id from the disposable copy.
    # Replace the complete file so it cannot mix test and production constants.
    identity = dest / fixture['CONSTANTS']
    f.checked(identity, f.SOURCES[fixture['CONSTANTS']])
    raw = json.dumps(dict(program=fixture['PROGRAM'], id='54'*32, platform=fixture['OWNER'],
                          ringField=fixture['RING']), sort_keys=True, separators=(',', ':')) + '\n'
    need(fixture['digest'](raw.encode('ascii')) == fixture['PINS']['constants'], 'Wrong test identity.')
    identity.write_text(raw, encoding='ascii')


def worker_root(tmp, profile):
    need(profile in echo.POOLS, 'Unsupported pool profile.')
    return tmp / ('test-source-v11' if profile == echo.ROTATED else 'test-source')


def build_worker(tmp, profile=echo.ARCHIVED):
    source = worker_root(tmp, profile)
    sources(source)
    registry = tmp / 'fresh-registry/registry'
    if profile == echo.ROTATED:
        # Use the same verifier selection and local transport as the pinned
        # worker candidate, preserving only the isolated [84;32] identity.
        adapter = runpy.run_path(str(HERE.parent / 'local_spp/stage.py'))
        adapter['stage'](source / 'engine/host/src', registry, ROOT / 'upstream', seeded=True)
    with tempfile.TemporaryDirectory(dir=tmp, prefix='compile-') as build:
        f.compile_host(source, registry, Path(build), worker_control=True)
    print('Both test binaries compiled for [84;32] and', profile, flush=True)


def runtime_files(tmp, runtime, stage, profile=echo.ARCHIVED):
    src = plain(worker_root(tmp, profile), True)
    inputs = plain(tmp / 'echo-public', True)
    # Authenticate the public templates first. Install the separate test ELF
    # before executing any fixture or starting a ledger.
    echo.ledger_files(ROOT, runtime, inputs, tmp / 'solana-test-validator', inputs / 'ghost.so',
                      profile=profile)
    settlement.modules(ROOT, runtime)
    for name in settlement.BINARIES:
        shutil.copyfile(plain(src / name), runtime / name)
        (runtime / name).chmod(0o500)
    for file in (HERE / 'inside.py', HERE.parent / 'v70_result.py'):
        shutil.copyfile(plain(file), runtime / file.name)
    stage.mkdir(mode=0o700)
    shutil.copyfile(plain(tmp / 'ghost-seeded.so'), runtime / 'ghost.so')
    pins = api('fixture')['generate'](runtime / 'worker_fixture', runtime, stage)
    chain = api('chain')['stage'](runtime, pins, profile=profile)
    print('Local program and synthetic creation checked', json.dumps(chain, sort_keys=True), flush=True)
    app = plain(tmp / 'seeded-xark', True)
    bridge = runtime / 'worker_xark.py'
    bridge.unlink()
    shutil.copyfile(plain(app / 'worker_xark.py'), bridge)
    bridge.chmod(0o500)
    spr = plain(tmp / 'spr', True)
    if profile == echo.ROTATED:
        # The allowlist is checked before mounting and again inside the
        # loopback-only namespace. No legacy prover or key files are mounted.
        launcher = plain(ROOT / 'tools/local-spp/serve.py')
        runpy.run_path(str(launcher))['verify'](spr)
        shutil.copyfile(launcher, runtime / 'serve.py')
        return app, ['--ro-bind', spr, '/spr']
    for name in ('v68a_local.py', 'prover_smoke.py'):
        f.checked(src / 'tools' / name, f.HELPERS[name], stage / 'tools' / name)
    f.stage_spr(stage, spr)
    return app, ['--ro-bind', stage / 'spr', '/spr',
                 '--ro-bind', stage / 'tools/v68a_local.py', '/gate.py',
                 '--ro-bind', stage / 'tools/prover_smoke.py', '/helper.py']


def launch(tmp, profile=echo.ARCHIVED):
    with tempfile.TemporaryDirectory(prefix='seeded-', dir=tmp) as private:
        runtime, stage, ledger = (Path(private) / name for name in ('runtime', 'stage', 'ledger'))
        app, mounts = runtime_files(tmp, runtime, stage, profile)
        ledger.mkdir(mode=0o700)
        command = f.BASE + ['--ro-bind', runtime, '/runtime', '--bind', ledger, '/work'] + mounts
        for leaf in ('xark', 'projects', 'verifier', 'DO_NOT_DEPLOY.txt', 'platform', 'platform-wallet'):
            source = (stage if leaf.startswith('platform') else app) / leaf
            command += ['--ro-bind', plain(source, leaf in ('verifier', 'projects')), '/release/' + leaf]
        command += ['--chdir', '/tmp', '--', '/usr/bin/python3', '-I', '-B', '-u', '/runtime/inside.py',
                    profile]
        result = subprocess.run(command, env=f.ENV, stdin=subprocess.DEVNULL, timeout=1200)
        need(result.returncode == 0, 'Seeded rehearsal did not complete.')


def options(argv):
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument('step', choices=('compile', 'run'))
    parser.add_argument('--pool-profile', choices=echo.POOLS, default=echo.ARCHIVED)
    return parser.parse_args(argv)


def main():
    args = options(sys.argv[1:])
    os.umask(0o077)
    need(os.geteuid() and os.environ.get('GITHUB_ACTIONS') == 'true'
         and os.environ.get('GHOST_RUNNER_ENVIRONMENT') == 'github-hosted'
         and os.environ.get('RUNNER_OS') == 'Linux' and os.access('/usr/bin/bwrap', os.X_OK),
         'Use a disposable GitHub-hosted Linux runner.')
    tmp = plain(Path(os.environ['RUNNER_TEMP']), True)
    need(tmp != Path('/') and tmp.stat().st_uid == os.geteuid() and not tmp.is_relative_to(ROOT),
         'Private build space required.')
    if args.step == 'compile':
        build_worker(tmp, args.pool_profile)
    else:
        launch(tmp, args.pool_profile)


if __name__ == '__main__':
    main()
