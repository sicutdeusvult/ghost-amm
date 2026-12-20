"""One disposable Agave test. No operator arguments or remote ledger."""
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


def build_worker(tmp):
    source = tmp / 'test-source'
    sources(source)
    with tempfile.TemporaryDirectory(dir=tmp, prefix='compile-') as build:
        f.compile_host(source, tmp / 'fresh-registry/registry', Path(build), worker_control=True)
    print('Both test binaries compiled for [84;32]. No release binaries accepted.', flush=True)


def runtime_files(tmp, runtime, stage):
    src = plain(tmp / 'test-source', True)
    inputs = plain(tmp / 'echo-public', True)
    # Authenticate the public templates first. Install the separate test ELF
    # before executing any fixture or starting a ledger.
    echo.ledger_files(ROOT, runtime, inputs, tmp / 'solana-test-validator', inputs / 'ghost.so')
    settlement.modules(ROOT, runtime)
    for name in settlement.BINARIES:
        shutil.copyfile(plain(src / name), runtime / name)
        (runtime / name).chmod(0o500)
    for file in (HERE / 'inside.py', HERE.parent / 'v70_result.py'):
        shutil.copyfile(plain(file), runtime / file.name)
    stage.mkdir(mode=0o700)
    shutil.copyfile(plain(tmp / 'ghost-seeded.so'), runtime / 'ghost.so')
    pins = api('fixture')['generate'](runtime / 'worker_fixture', runtime, stage)
    chain = api('chain')['stage'](runtime, pins)
    print('Local program and synthetic creation checked', json.dumps(chain, sort_keys=True), flush=True)
    app = plain(tmp / 'seeded-xark', True)
    bridge = runtime / 'worker_xark.py'
    bridge.unlink()
    shutil.copyfile(plain(app / 'worker_xark.py'), bridge)
    bridge.chmod(0o500)
    for name in ('v68a_local.py', 'prover_smoke.py'):
        f.checked(src / 'tools' / name, f.HELPERS[name], stage / 'tools' / name)
    f.stage_spr(stage, plain(tmp / 'spr', True))
    return app


def launch(tmp):
    with tempfile.TemporaryDirectory(prefix='seeded-', dir=tmp) as private:
        runtime, stage, ledger = (Path(private) / name for name in ('runtime', 'stage', 'ledger'))
        app = runtime_files(tmp, runtime, stage)
        ledger.mkdir(mode=0o700)
        command = f.BASE + ['--ro-bind', runtime, '/runtime', '--bind', ledger, '/work',
                            '--ro-bind', stage / 'spr', '/spr',
                            '--ro-bind', stage / 'tools/v68a_local.py', '/gate.py',
                            '--ro-bind', stage / 'tools/prover_smoke.py', '/helper.py']
        for leaf in ('xark', 'projects', 'verifier', 'DO_NOT_DEPLOY.txt', 'platform', 'platform-wallet'):
            source = (stage if leaf.startswith('platform') else app) / leaf
            command += ['--ro-bind', plain(source, leaf in ('verifier', 'projects')), '/release/' + leaf]
        command += ['--chdir', '/tmp', '--', '/usr/bin/python3', '-I', '-B', '-u', '/runtime/inside.py']
        result = subprocess.run(command, env=f.ENV, stdin=subprocess.DEVNULL, timeout=1200)
        need(result.returncode == 0, 'Seeded rehearsal did not complete.')


def main():
    os.umask(0o077)
    need(os.geteuid() and os.environ.get('GITHUB_ACTIONS') == 'true'
         and os.environ.get('GHOST_RUNNER_ENVIRONMENT') == 'github-hosted'
         and os.environ.get('RUNNER_OS') == 'Linux' and os.access('/usr/bin/bwrap', os.X_OK),
         'Use a disposable GitHub-hosted Linux runner.')
    tmp = plain(Path(os.environ['RUNNER_TEMP']), True)
    need(tmp != Path('/') and tmp.stat().st_uid == os.geteuid() and not tmp.is_relative_to(ROOT),
         'Private build space required.')
    need(sys.argv[1:] in (['compile'], ['run']), 'Choose compile or run.')
    if sys.argv[1] == 'compile':
        build_worker(tmp)
    else:
        launch(tmp)


if __name__ == '__main__':
    main()
