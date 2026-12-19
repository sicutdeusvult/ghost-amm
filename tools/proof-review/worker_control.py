"""Run a synthetic worker with isolated CI and operator entry points."""
import json
import os
from pathlib import Path
import re
import runpy
import shutil
import socket
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import fresh as f
from fresh import need

# The normal operator proof build gets no service entry point.
HOST = {
    'bin/ghost-service.rs': '43e732af3177d31bbc0125049da992cc00d74a7f702b3158b046a009b548ee1c',
    'service.rs': '3859130c7e2f0faab9412386db3387d1e8bc97e607b1564f08e0b76c2bd24249',
    'node.rs': '5accd8ca16546442a4eabff7696469390370b3329df280bb55011cb30026a940',
    'door.rs': '69f14f9c607193c9ceef3a49a81b01b6f994f1e31a30030eab3942e09c8ded66',
}


FLOW = {
    'worker_spend.rs': '4da9bbf8e5a2d74c9a1f440f70141da015a342b9d1d1f378a72060a85c2c81db',
    'worker_flow.rs': '002bcd3dbdf732390ab7ed0360c858556dac42b21e7007a0bd97468592a1b74d',
}


def stage_sources(root, dest):
    f.prepare(root, HERE, dest)
    for name, digest in HOST.items():
        relative = Path('engine/host/src') / name
        f.checked(root / relative, digest, dest / relative)
    f.checked(HERE / 'worker_fixture.rs', 'aa91b1dbccd6c63f8965bd93e46f96a3595662f3f9bdd1f5f65306983104073a',
              dest / 'engine/host/tests/worker_fixture.rs')
    tests = dest / 'engine/host/tests'
    for name, digest in FLOW.items():
        f.checked(HERE / name, digest, tests / name)
        with (tests / 'worker_fixture.rs').open('a') as source:
            source.write(f'\ninclude!("{name}");\n')


def exercise_ci(root, stage, runtime, registry, build):
    need(not (stage / 'projects').exists() and not (stage / 'xark').exists(),
         'Public worker control cannot use operator projects.')
    src = stage.parent / 'worker-build'
    stage_sources(root, src)
    f.compile_host(src, registry, build, worker_control=True)
    for name in ('ghost-service', 'worker_fixture'):
        shutil.copy(f.plain(src / name), runtime / name)
    shutil.copyfile(HERE / 'worker_control.py', runtime / 'worker_control.py')
    shutil.copyfile(root / 'tools/svm/worker_service.py', runtime / 'tools/svm/worker_service.py')
    with tempfile.TemporaryDirectory(dir=stage.parent, prefix='worker-ledger-') as work:
        cmd = f.BASE + ['--ro-bind', runtime, '/runtime', '--bind', work, '/work',
                        '--ro-bind', stage / 'spr', '/spr',
                        '--ro-bind', stage / 'tools/v68a_local.py', '/gate.py',
                        '--ro-bind', stage / 'tools/prover_smoke.py', '/helper.py',
                        '--chdir', '/tmp', '--', '/usr/bin/python3', '-I', '-B', '-u',
                        '/runtime/worker_control.py']
        result = subprocess.run(cmd, env=f.ENV, stdin=subprocess.DEVNULL, timeout=360)
        need(result.returncode == 0, 'Worker restart check failed. Release remains blocked.')


def verdict(report):
    rows = report['transactions']
    need(report['mode'] == 'worker' and report['finalized'] == len(rows) == 15
         and len({r['signature'] for r in rows}) == 15
         and [r['code'] for r in rows[:13] if r['code'] is not None] == [7003, 1, 1]
         and [r['label'] for r in rows[13:]] == ['Worker buy 1', 'Worker buy 2']
         and all(r['code'] is None and 0 < r['units'] <= 200_000 for r in rows[13:])
         and rows[12]['slot'] < rows[13]['slot'] < rows[14]['slot'],
         'Pending worker order receipts missing or out of sequence.')
    return dict(synthetic=True, finalized=15, worker_restarts=2, pending_orders=2,
                unread_orders=0, torn_tail_recovered=True, settlement_proofs=0,
                fills=0, release='BLOCKED')


def model(runtime, env):
    env = dict(env, ZOLANA_PROVER_URL='http://127.0.0.1:3001')
    child = subprocess.run([runtime / 'worker_fixture', '--exact', 'worker_flow_model'], env=env,
                           stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, timeout=240)
    if child.returncode or b'test result: ok. 1 passed' not in child.stdout:
        lines = re.findall(rb'(worker_flow|worker_spend|core)\.rs:([0-9]{1,6}):', child.stdout)
        raise SystemExit('Worker model failed at ' + str([(n.decode(),int(i)) for n,i in lines[:4]]))
    print('Native worker model passed with loopback SPR proofs. No application proof or ledger in this model.', flush=True)


def inside():
    need(os.geteuid() and Path.cwd() == Path('/tmp') and not Path('/mnt/c').exists()
         and {n for _, n in socket.if_nameindex()} == {'lo'}, 'Expected private loopback.')
    runtime = Path('/runtime')
    sys.path[:0] = ['/runtime/lib', '/runtime/tools/svm']
    import validator as v
    v.check_isolation()
    binary, ghost, pool = (runtime / name for name in ('validator', 'ghost.so', 'pool.so'))
    v.vm.load(binary, 256_000_000, v.VALIDATOR)
    images = [(v.vm.GHOST, v.vm.load(ghost, 94840, v.vm.GHOST_SHA)),
              (v.vm.POOL, v.vm.load(pool, *v.vm.POOL_PROFILES[v.PROFILE]))]
    work = Path('/work')
    need(work.is_dir() and not any(work.iterdir()), 'Worker needs a fresh private ledger.')
    env = dict(f.ENV, GHOST_FIXTURE_CREATION='/runtime/tools/svm/fixtures/creation.json',
               GHOST_WORKER_FIXTURE='/tmp/worker-fixture.json')
    proc = subprocess.run([runtime / 'worker_fixture', '--exact', 'worker_fixture'], env=env,
                          stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                          stderr=subprocess.STDOUT, timeout=45)
    if proc.returncode or b'test result: ok. 1 passed' not in proc.stdout:
        lines = re.findall(rb'worker_fixture\.rs:([0-9]{1,6}):', proc.stdout)
        raise SystemExit('Synthetic worker fixture failed at lines ' + str([int(n) for n in lines[:3]]))
    gate = runpy.run_path('/gate.py')
    helper = runpy.run_path('/helper.py')
    audit = runpy.run_path('/spr/check.py')
    try:
        with gate['active_prover'](Path('/spr'), audit, helper) as warning:
            model(runtime, env)
            report = v.scenario(binary, ghost, pool, images, ([], []), 'worker', work_root=work)
    except v.vm.CheckFailed as exc:
        sys.exit('Worker check stopped. ' + str(exc).split('RPC ')[0][:160])
    print(json.dumps(dict(verdict(report), gnark_version_warning=bool(warning))), flush=True)


if __name__ == '__main__':
    inside()
