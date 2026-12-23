"""Entrypoint in the private namespace. Export only a synthetic accounting summary."""
from contextlib import contextmanager
import hashlib
import json
import os
from pathlib import Path
import re
import runpy
import socket
import subprocess
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import echo
import fresh as f
from fresh import need
import v70_result as reference
from worker_control import settled

FIXTURE = '6cbf7fb7c0279e80816e0de71c073831b8f8fbcd775718aa6d457a14167ab549'


def evidence(report, warning, profile=echo.ARCHIVED):
    need(profile in echo.POOLS and type(warning) is bool, 'Expected a pinned pool and warning status.')
    summary = dict(settled(report), gnark_version_warning=warning)
    # Keep every accounting, interruption and replay field from V70. Only
    # the current Go build and rotated keys must have no gnark mismatch.
    expected = reference.EXPECTED
    if profile == echo.ROTATED:
        expected = dict(expected, gnark_version_warning=False)
    reference.exact(json.dumps(summary), expected)
    rows = report['transactions']
    need(re.fullmatch('[1-9A-HJ-NP-Za-km-z]{32,44}', report['genesis'])
         and report['genesis'] != '5eykt4UsFv8P8NJdTREpY1vzqKqZKvdpKuc147dw2N9d'
         and len({row['digest'] for row in rows}) == len(rows), 'Unexpected ledger identity or replay.')
    public = []
    for i, (row, label) in enumerate(zip(rows, reference.LABELS, strict=True)):
        code = reference.REJECTED.get(i)
        need(row['label'] == label and type(row['code']) is type(code) and row['code'] == code
             and re.fullmatch('[0-9a-f]{64}', row['digest'])
             and re.fullmatch('[1-9A-HJ-NP-Za-km-z]{64,88}', row['signature'])
             and all(type(row[k]) is int and row[k] > 0 for k in ('units', 'lamports', 'slot'))
             and (not i or rows[i-1]['slot'] <= row['slot']), 'Unexpected finalized row ' + str(i))
        public.append({k: row[k] for k in ('label', 'code', 'units', 'lamports')})
    result = dict(profile='public-seeded-test-only', summary=summary, receipts=public)
    if profile == echo.ROTATED:
        result.update(pool_profile=profile, pool_sha256=echo.POOLS[profile],
                      local_prover=True, hosted_proof_requests=0, release_authorized=False)
    return result


@contextmanager
def prover(profile):
    if profile == echo.ROTATED:
        # The current launcher verifies every file and checks the four-key
        # preload, explicit route allowlist and absence of version warnings.
        import serve
        with serve.active(Path('/spr')):
            yield False
        return
    need(profile == echo.ARCHIVED, 'Unknown pool profile.')
    gate = runpy.run_path('/gate.py')
    helper = runpy.run_path('/helper.py')
    audit = runpy.run_path('/spr/check.py')
    with gate['active_prover'](Path('/spr'), audit, helper) as warning:
        yield warning


def inside(profile):
    need(os.geteuid() and Path.cwd() == Path('/tmp') and HERE == Path('/runtime')
         and {n for _, n in socket.if_nameindex()} == {'lo'}, 'Expected private loopback.')
    sys.path[:0] = ['/runtime/lib', '/runtime/tools/svm']
    import validator as v
    import settle
    v.check_isolation()
    need(profile in echo.POOLS and profile == v.PROFILE
         and v.vm.POOL_PROFILES[profile][1] == echo.POOLS[profile],
         'Different validator and worker pool profiles.')
    settle.self_test()
    f.xark(Path('/release'))
    binary, ghost, pool = (HERE / name for name in ('validator', 'ghost.so', 'pool.so'))
    images = [(v.vm.GHOST, v.vm.load(ghost, v.vm.GHOST_SIZE, v.vm.GHOST_SHA)),
              (v.vm.POOL, v.vm.load(pool, *v.vm.POOL_PROFILES[v.PROFILE]))]
    work = Path('/work')
    need(work.is_dir() and not any(work.iterdir()), 'Expected a fresh private ledger.')
    fixture = Path('/tmp/worker-fixture.json')
    env = dict(f.ENV, GHOST_FIXTURE_CREATION='/runtime/tools/svm/fixtures/creation.json',
               GHOST_WORKER_FIXTURE=str(fixture))
    proc = subprocess.run([HERE / 'worker_fixture', '--exact', 'worker_fixture'], env=env,
                          stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                          stderr=subprocess.STDOUT, timeout=45)
    need(proc.returncode == 0 and b'test result: ok. 1 passed' in proc.stdout
         and hashlib.sha256(f.plain(fixture).read_bytes()).hexdigest() == FIXTURE,
         'Seeded worker fixture mismatch.')
    try:
        with prover(profile) as warning:
            print('Starting test-key settlement on a disposable Agave ledger.', flush=True)
            report = v.scenario(binary, ghost, pool, images, ([], []), 'settle', work_root=work)
    except v.vm.CheckFailed as exc:
        sys.exit('Seeded settlement stopped. ' + str(exc).split('RPC ')[0][:160])
    print('SEED_TEST', json.dumps(evidence(report, warning, profile), sort_keys=True), flush=True)


if __name__ == '__main__':
    need(len(sys.argv) == 2, 'Expected one pinned pool profile.')
    inside(sys.argv[1])
