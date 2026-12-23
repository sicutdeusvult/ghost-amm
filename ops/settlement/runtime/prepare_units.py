"""Prepare systemd files for review on the target host. No installation or startup."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import pwd
import sys
import tempfile
import time

sys.path.insert(0, str(Path(__file__).resolve().parent))
import supervisor as s
import restore_drill
from guard import require

ROOT = Path(__file__).resolve().parents[3]
OUT = Path('/root')
SIGNER = 'ghost-fee-signer.service'
WORKER = 'ghost-settlement.service'
INIT = 'ghost-fee-signer-init.service'


def units(*, local=False):
    manifest = (ROOT / 'docs/review.sha256').read_text('ascii').splitlines()
    files = {}
    for folder, name in (('custody', SIGNER), ('runtime', WORKER)):
        path = ROOT / 'ops/settlement' / folder / name
        data = path.read_bytes()
        require(f'{hashlib.sha256(data).hexdigest()}  {path.relative_to(ROOT)}' in manifest,
                'unit_digest')
        files[name] = data
    # Keep every mount and process restriction from the service. Initializing
    # creates a journal exclusively. It neither listens nor removes a socket.
    lines = files[SIGNER].decode('ascii').splitlines()
    for old, new in (('Type=exec', 'Type=oneshot'),
                     ('Description=Ghost settlement fee signer', 'Description=Initialize fresh Ghost signer journal'),
                     ('ExecStart=/opt/ghost/bin/ghost-fee-signer --serve',
                      'ExecStart=/opt/ghost/bin/ghost-fee-signer --initialize')):
        require(lines.count(old) == 1, 'unit_layout')
        lines[lines.index(old)] = new
    for hook in ('ExecStartPost=', 'ExecStopPost='):
        line, = [v for v in lines if v.startswith(hook)]
        lines.remove(line)
    require([v.split('=')[0] for v in lines if v.startswith('Exec')] == ['ExecStart']
            and '[Install]' not in lines, 'unit_layout')
    files[INIT] = ('\n'.join(lines) + '\n').encode('ascii')
    if local:
        for name in s.LOCAL_UNITS:
            path = s.LOCAL / 'units' / name
            data = path.read_bytes()
            require(f'{hashlib.sha256(data).hexdigest()}  {path.relative_to(ROOT)}' in manifest,
                    'local_unit_digest')
            files[name] = data
        links = b'ghost-local-spp.service ghost-spp-proxy.socket'
        require(files[WORKER].count(b'[Unit]\n') == 1, 'unit_layout')
        files[WORKER] = files[WORKER].replace(b'[Unit]\n', b'[Unit]\nBindsTo=' + links + b'\nAfter=' + links + b'\n')
    return files


def current(raw, plan):
    require(not os.path.lexists(s.CONFIG / 'STOP') and s.fixed('release.json') == raw
            and int(time.time()) < plan['expires_unix'], 'authorization_unavailable')


def administrator():
    require(os.geteuid() == 0, 'administrator_required')
    s.artifacts._entry(OUT, ancestor=True)


def prepare():
    administrator()
    raw, plan, _ = s.approval()
    current(raw, plan)
    worker = pwd.getpwnam('ghost').pw_uid
    signer = pwd.getpwnam('ghost-signer').pw_uid
    require(0 < worker < 2**32-1 and 0 < signer < 2**32-1 and worker != signer, 'accounts')
    # Only measure files here. The full SDK inventory runs as the worker.
    paths = s.artifacts._paths(s.RELEASE)
    require(s.artifacts._measure(s.RELEASE, paths) == plan['pins'], 'release_files')
    local = plan['schema'] == 2
    if local:
        require(pwd.getpwnam('ghost-prover').pw_uid not in (0, signer, worker), 'accounts')
        s.local_install(plan['proving'])
    files = units(local=local)
    files['fee-signer.env'] = (
        f"GHOST_WORKER_UID={worker}\nGHOST_FEE_PAYER={plan['fee_payer']}\n"
        f"GHOST_SIGNER_MINT={plan['mint']}\nGHOST_SIGNER_CAP={plan['signer_cap']}\n"
        f"GHOST_SIGNER_UNTIL={plan['expires_unix']}\n").encode('ascii')
    name = 'ghost-units-' + hashlib.sha256(raw).hexdigest()
    with tempfile.TemporaryDirectory(dir=OUT) as temp:
        parent = os.open(OUT, s.guard.DIR)
        try:
            with restore_drill._directory(parent, Path(temp).name) as stage:
                for file, data in files.items():
                    s.guard.write_synced(stage, file, data)
            current(raw, plan)
            restore_drill._publish(parent, os.fsencode(Path(temp).name), os.fsencode(name))
        finally:
            os.close(parent)
    return OUT / name


if __name__ == '__main__':
    argparse.ArgumentParser(description=__doc__).parse_args()
    os.umask(0o077)
    try:
        directory = prepare()
    except Exception:
        sys.exit('Unit preparation refused. Check signed release, host accounts, files and existing package.')
    print(json.dumps(dict(package=str(directory), installed=False, worker_started=False, release='BLOCKED')))
