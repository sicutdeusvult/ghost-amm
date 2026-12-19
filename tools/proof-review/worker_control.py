"""Run a synthetic worker with isolated CI and operator entry points."""
import hashlib
import json
import os
from pathlib import Path
import re
import runpy
import shutil
import socket
import subprocess
import sys
import zipfile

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


OVERLAY = {
    'door.rs': '1ad326d5f8b44a1a4fb6f1a2fb431c7391671df9b04e3473e95220ebb7001bf5',
    'service.rs': '25eecc1fe2871e6b01d6b8113f9aeb48bf937d8bc2e7f251904bebfdc5629078',
    'delivery.rs': '2ad49a036d2f32c3c1843b43d0f221feb21c6098974702fa6c4e05c45210641f',
}


FLOW = {
    'worker_spend.rs': '83d0633d4ba1522f91aaa69a121a39e6fa97f846794390d831f1c61f4f14b43a',
    'worker_flow.rs': 'b45fa6941aed484c8acf7d2cb4f14b3685190b7bb76c80a37f8644788655f9ff',
}


def stage_sources(root, dest):
    f.prepare(root, HERE, dest)
    for name, digest in HOST.items():
        relative = Path('engine/host/src') / name
        f.checked(root / relative, digest, dest / relative)
    # Preserve the historical gates and their exact source. The isolated candidate
    # replaces the complete send path, including the old automatic rebroadcast.
    src = dest / 'engine/host/src'
    for name, digest in OVERLAY.items():
        f.checked(root / 'ops/settlement/host' / name, digest, src / name)
    node = src / 'node.rs'
    raw = node.read_text()
    raw = raw[:raw.index('/// A transaction the node has taken')] + raw[raw.index('/// (By names.'): ]
    raw = raw[:raw.index('    /// Hands one signed transaction')] + '}\ninclude!("delivery.rs");\n' + raw[raw.index('/// A transaction as a node hands it out'):]
    need('.call("sendTransaction"' not in raw and 'fn hand_in' not in raw, 'Unexpected legacy delivery code.')
    # One explicit transport attempt and no redirect to a second host.
    raw = raw.replace('Client::builder().timeout(', 'Client::builder().redirect(reqwest::redirect::Policy::none()).retry(reqwest::retry::never()).timeout(')
    need(raw.count('reqwest::retry::never()') == 1, 'Unexpected RPC client.')
    node.write_text(raw)
    core = src / 'core.rs'
    raw = core.read_text()
    # Remove private inputs immediately on return from prove, even if export fails.
    proof = raw.index('    if let Err(why)=run(&["prove"')
    export = raw.index('    run(&["export"', proof)
    end = raw.index('    // The witness holds every private', export)
    after = raw.index('    let wire=fs::read(export', end)
    raw = (raw[:proof] + '    let result=run(&["prove".as_ref(),"--inputs".as_ref(),json.as_os_str(),"--out".as_ref(),proofs.as_os_str()]);\n'
           + '    if let Err(err)=fs::remove_file(&json) { assert!(result.is_err() && err.kind()==std::io::ErrorKind::NotFound, "witness removal failed"); } result?;\n' + raw[export:end] + raw[after:])
    raw = raw.replace('std::process::Command::new(xark).args(args)', 'std::process::Command::new(xark).env_clear().env("PATH","/usr/bin:/bin").env("HOME","/tmp").args(args)')
    core.write_text(raw)
    f.checked(HERE / 'worker_fixture.rs', 'daa11064319ab1e7d3558d9876accbda18eb640c1e6286a92eef0522a6901fa9',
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
    import settlement as s
    s.modules(root, runtime)
    pins = tuple(hashlib.sha256((src / name).read_bytes()).hexdigest() for name in s.BINARIES)
    archive = src / 'test.zip'
    with zipfile.ZipFile(archive, 'x', compression=zipfile.ZIP_DEFLATED) as z:
        for name in s.BINARIES:
            z.write(f.plain(src / name), name)
    s.install(archive, pins, runtime)
    s.launch(stage, runtime, operator=False)
    return pins


def publish_ci(runtime, output, pins):
    from settlement import BINARIES
    output.mkdir(mode=0o700)
    for name, pin in zip(BINARIES, pins, strict=True):
        shutil.copyfile(f.plain(runtime / name), output / name)
        need(hashlib.sha256((output / name).read_bytes()).hexdigest() == pin, 'Worker executable changed.')
        print(name.upper().replace('-', '_') + '_SHA256=' + pin, flush=True)


WITHHELD = ('withheld_deposit_expired', 'withheld_deposit_absent', 'withheld_accounts_unchanged')


def verdict(report):
    rows = report['transactions']
    absent = report.get('withheld')
    need(type(absent) is dict and set(absent) == set(WITHHELD)
         and all(absent[k] is True for k in WITHHELD), 'Incomplete withheld order evidence.')
    need(report['mode'] == 'worker' and report['finalized'] == len(rows) == 15
         and len({r['signature'] for r in rows}) == 15
         and [r['code'] for r in rows[:13] if r['code'] is not None] == [7003, 1, 1]
         and [r['label'] for r in rows[13:]] == ['Worker buy 1', 'Worker buy 2']
         and all(r['code'] is None and 0 < r['units'] <= 200_000 for r in rows[13:])
         and rows[12]['slot'] < rows[13]['slot'] < rows[14]['slot'],
         'Pending worker order receipts missing or out of sequence.')
    return dict(synthetic=True, finalized=15, worker_restarts=2, pending_orders=2,
                unread_orders=0, torn_tail_recovered=True, deposit_sender_interrupted=True, settlement_proofs=0,
                fills=0, release='BLOCKED', **absent)


LABELS = ['Fund worker', 'Worker opening', 'Buy deposit', 'Worker buy fill', 'Sell order',
          'Worker sell fill', 'Worker creator claim', 'Worker platform claim',
          'Seller SOL withdrawal', 'Creator SOL withdrawal', 'Expired deposit', 'Worker refund']
EXPECTED = dict(worker_restarts=2, sell_confirmation_interrupted=True, original_sell_reconciled=True,
                sell_intent_matched=True, restart_submissions=0, worker_transactions=5, market_version=5, graduated=True, fills=2,
                creator_fee_lamports=1341348333, platform_fee_lamports=3129812778,
                seller_exit_lamports=27995459653, creator_exit_lamports=670674166,
                duplicate_claims_rejected=2, refunded_lamports=100000000, leaves=24)


def settled(report):
    rows = report['transactions']
    need(report['mode'] == 'settle' and report['finalized'] == len(rows) == 25
         and len({r['signature'] for r in rows}) == 25
         and [r['code'] for r in rows[:13] if r['code'] is not None] == [7003, 1, 1]
         and [r['label'] for r in rows[13:]] == LABELS
         and all(r['code'] is None and 0 < r['units'] <= 500_000 for r in rows[13:])
         and all(left['slot'] < right['slot'] for left, right in zip(rows[12:], rows[13:]))
         and report['settlement'] == EXPECTED
         and all(type(report['settlement'][k]) is type(v) for k, v in EXPECTED.items()), 'Unexpected finalized settlement receipts or accounting.')
    return dict(synthetic=True, validator_executed=True, finalized=25, expected_rejections=3,
                settlement_proofs=6, release='BLOCKED', **report['settlement'])


def model(runtime, env):
    env = dict(env, ZOLANA_PROVER_URL='http://127.0.0.1:3001')
    child = subprocess.run([runtime / 'worker_fixture', '--exact', 'worker_flow_model'], env=env,
                           stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, timeout=240)
    if child.returncode or b'test result: ok. 1 passed' not in child.stdout:
        lines = re.findall(rb'(worker_flow|worker_spend|core)\.rs:([0-9]{1,6}):', child.stdout)
        raise SystemExit('Worker model failed at ' + str([(n.decode(),int(i)) for n,i in lines[:4]]))
    print('Model passed with nine SPR proofs and fresh service checkpoint recovery at versions 1 to 5. No Xark or ledger in this model.', flush=True)


def inside():
    need(os.geteuid() and Path.cwd() == Path('/tmp') and not Path('/mnt/c').exists()
         and {n for _, n in socket.if_nameindex()} == {'lo'}, 'Expected private loopback.')
    runtime = Path('/runtime')
    sys.path[:0] = ['/runtime/lib', '/runtime/tools/svm']
    import validator as v
    import settle
    v.check_isolation()
    need(sys.argv[1:] in (['worker'], ['settle']), 'Choose the isolated worker mode.')
    mode = sys.argv[1]
    need(Path('/release').exists() == (mode == 'settle'), 'Unexpected worker mounts.')
    settle.self_test()
    if mode == 'settle':
        f.xark(Path('/release'))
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
            if mode == 'worker':
                for suite, count in [('control_tests::', 4), ('durable_storage::', 6), ('delivery_tests::', 2)]:
                    check = subprocess.run([runtime / 'worker_fixture', suite, '--test-threads=1'],
                                           env=dict(env, HOME='/tmp', TMPDIR='/tmp'),
                                           stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                                           stderr=subprocess.STDOUT, timeout=60)
                    need(check.returncode == 0 and f'test result: ok. {count} passed'.encode() in check.stdout,
                         'Worker checks failed for ' + suite)
                    print(f'{suite} {count} checks passed', flush=True)
                model(runtime, env)
            else:
                print('Starting synthetic ECHO settlement. Release remains blocked.', flush=True)
            report = v.scenario(binary, ghost, pool, images, ([], []), mode, work_root=work)
    except v.vm.CheckFailed as exc:
        sys.exit('Worker check stopped. ' + str(exc).split('RPC ')[0][:160])
    result = verdict(report) if mode == 'worker' else settled(report)
    print(json.dumps(dict(result, gnark_version_warning=bool(warning)), indent=2), flush=True)


if __name__ == '__main__':
    inside()
