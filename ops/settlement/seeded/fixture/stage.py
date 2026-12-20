"""Rebuild ECHO instructions for the seeded [84;32] V68A application, offline."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
sys.path.insert(0, str(ROOT / 'tools/proof-review'))
import fresh
from fresh import need, plain

ORIGINAL = 'DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp'
ORIGINAL_OWNER = '02f29a022adc5f86751c21a567849995212dbaf5d7b45ba8465c9174056ba218'
PROGRAM = '6gBq2J7rg3x2ic1de6QBSXq5WLfuaLfswGz7tvmKkz6P'
MARKET = 'GHwhPJGc9ceFnvFmLSj3ThhwpPc2kgRm4neten285cHK'
RING = '0714db39e27612b6251f5ac09934c99a2727e035d1d24f98efba4dfb879fe205'
OWNER = 'a8b781e5430934921b853bf7536e0e8095bbfc637a26e456f12c394cc2cbae22'
CREATION = 'tools/svm/fixtures/creation.json'
CONSTANTS = 'deployments/mainnet/constants.json'
PINS = {
    'creation': '7fc3d933b2519365436020997baf0bd9cdf24b569826df581455ffb7cdbdcf24',
    'constants': 'c96fa0531263c05dc3284ed70ea0764288270efe4d81c63287ba7cf4a858b15f',
    'platform': '48578973e32120f4ed1bdc2448ec4d8ce8db1ed4038771818173e522fc8e48a0',
    'platform-wallet': 'd15b24cb715d46dd8cdcf77f79756fd3938e67cfb7a2a1d33589aaa8d4aaf52a',
}


def digest(raw):
    return hashlib.sha256(raw).hexdigest()


def disposable(path, directory=False):
    path = plain(path, directory)
    need(not path.is_relative_to(ROOT) and (directory or path.stat().st_nlink == 1),
         'Use a fresh staging directory outside the checkout.')
    return path


def one(text, old, new):
    need(text.count(old) == 1, 'Unexpected worker fixture template.')
    return text.replace(old, new)


def stage(src):
    """Called after worker_control.stage_sources and before the seed-only build."""
    disposable(src, True)
    need('const RING:[u8;32]=[84;32];' in disposable(src / 'core.rs').read_text(),
         'Seeded host identity required.')
    tests = disposable(src.parent / 'tests', True)
    fixture = disposable(tests / 'worker_fixture.rs')
    flow = disposable(tests / 'worker_flow.rs')
    primary = one(fixture.read_text(), ORIGINAL, PROGRAM)
    client = one(flow.read_text(), ORIGINAL, PROGRAM)
    client = one(client, ORIGINAL_OWNER, OWNER)
    wallet = 'wallet([49; 32])'
    # Match the role in signed_service.rs, including the independent model.
    primary = one(primary, wallet, 'wallet([172; 32])')
    client = one(client, wallet, 'wallet([172; 32])')
    with (tests / 'seeded_creation.rs').open('xb') as output:
        output.write((HERE / 'creation.rs').read_bytes())
    fixture.write_text(primary + '\ninclude!("seeded_creation.rs");\n')
    flow.write_text(client)


def encoded(doc):
    need(type(doc) is dict and doc.keys() == PINS.keys(), 'Unexpected generated fixture.')
    need(doc['constants'] == dict(id='54'*32, program=PROGRAM, ringField=RING, platform=OWNER)
         and type(doc['creation']) is dict and doc['creation'].get('market') == MARKET
         and all(type(doc[k]) is str for k in ('platform', 'platform-wallet')),
         'Unexpected seeded application identity.')
    results = {}
    for key, value in doc.items():
        raw = ((json.dumps(value, sort_keys=True, separators=(',', ':')) + '\n').encode('ascii')
               if key in ('constants', 'creation') else value.encode('ascii'))
        need(digest(raw) == PINS[key], 'Seeded fixture digest mismatch.')
        results[key] = raw
    return results


def install(doc, runtime, stage):
    """Only overwrite the two public, verified templates in a disposable copy."""
    disposable(runtime, True)
    disposable(stage, True)
    outputs = encoded(doc)
    for name in (CREATION, CONSTANTS):
        fresh.checked(disposable(runtime / name), fresh.SOURCES[name])
    need(not any(os.path.lexists(stage / k) for k in ('platform', 'platform-wallet')),
         'Existing platform fixture.')
    for key in ('platform', 'platform-wallet'):
        with (stage / key).open('xb') as dest:
            dest.write(outputs[key])
    for name, key in ((CREATION, 'creation'), (CONSTANTS, 'constants')):
        (runtime / name).write_bytes(outputs[key])
    return dict(creation_sha=PINS['creation'], program=PROGRAM, market=MARKET,
                platform_sha=PINS['platform'])


def generate(fixture, runtime, stage):
    """Run only the creation test in private loopback. No prover, signer or ledger."""
    need(os.geteuid() != 0, 'Unprivileged Linux required.')
    disposable(fixture)
    template = disposable(runtime / CREATION)
    fresh.checked(template, fresh.SOURCES[CREATION])
    with tempfile.TemporaryDirectory() as tmp:
        result = Path(tmp) / 'fixture.json'
        cmd = fresh.BASE + ['--ro-bind', fixture, '/fixture', '--ro-bind', template, '/template',
                            '--bind', tmp, '/out', '--chdir', '/tmp', '--', '/fixture',
                            '--ignored', '--exact', 'seeded_creation']
        env = dict(fresh.ENV, GHOST_FIXTURE_CREATION='/template',
                   GHOST_FIXTURE_OUTPUT='/out/fixture.json')
        test = subprocess.run(cmd, env=env, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                              stderr=subprocess.STDOUT, timeout=45)
        need(test.returncode == 0 and b'test result: ok. 1 passed' in test.stdout
             and plain(result).stat().st_size <= 8192, 'Seeded fixture generation failed.')
        doc = json.loads(result.read_bytes())
    return install(doc, runtime, stage)
