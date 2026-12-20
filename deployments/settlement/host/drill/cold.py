"""Only the deterministic public seven-file test fixture inside the offline guest."""
from dataclasses import asdict
import hashlib
import json
import os
from pathlib import Path
import sys
import tempfile

sys.path.insert(0, '/opt/ghost-bootstrap/backup')
from test_snapshot import admission, codec, guard, invoke, limits, populate, snap
import fee


def check(ok):
    if not ok:
        raise RuntimeError('invalid synthetic recovery')


def fixture(source_id, vault_id):
    """Compute expected inventory independently of the worker and sealed archive."""
    with tempfile.TemporaryDirectory(dir='/tmp') as tmp:
        tmp = Path(tmp)
        conf = populate(tmp, source_id, vault_id)
        files = {name: (tmp / 'store' / name).read_bytes() for name in conf['store']}
        wire, = conf['archives']
        receipt = json.loads((tmp / 'delivery' / f'finalized-{wire}.json').read_bytes())
        receipt['scope'] = fee.MARKET
        body = json.dumps(receipt, sort_keys=True, separators=(',', ':')).encode('ascii')
        scope = snap.scope_sha256(conf['genesis'], fee.MARKET, conf['release_sha256'])
        policy = limits.Policy(scope, (fee.PAYEE,), 100, 240, 1000000, 1000000, 1000000, 1000000)
        expected = tmp / 'expected'
        limits.initialize(expected, policy)
        limits.reserve(expected, policy, 104, '33' * 32, fee.PAYEE, 1000000, 147)
        limits.halt(expected, policy)
        conf.update(market=fee.MARKET, archives={wire: codec.digest(body)}, policy=asdict(policy),
                    limits_sha256=codec.digest((expected / limits.STATE).read_bytes()))
    contents = dict(store=files, delivery={'genesis': conf['genesis'].encode('ascii'),
                                         f'finalized-{wire}.json': body})
    return policy, conf, contents


def main():
    check(os.geteuid() > 0 and Path('/sys/class/dmi/id/product_name').read_text().strip() ==
          'Ghost disposable NVMe drill')
    os.umask(0o077)
    source, vault, target = map(Path, ('/srv/ghost-state', '/srv/ghost-vault', '/srv/ghost-restore'))
    action, source_id, vault_id, *args = sys.argv[1:]
    # Public test material only. The real snapshot tool still receives both
    # inputs from independent anonymous pipes, never on its command line.
    key = hashlib.sha256(b'QEMU public disposable fixture').digest()
    policy, conf, contents = fixture(source_id, vault_id)
    if action == 'fill':
        with guard.reserve_writer(source, source_id, 1048576, 'initial'):
            with admission._delivery_lock(source / 'ghost/work') as root:
                for folder, files in contents.items():
                    with codec._directory(root, folder, create=True) as dst:
                        for name, body in files.items():
                            guard.write_synced(dst, name, body)
            fee.supervise(True, policy)
        return
    if action == 'replay':
        with guard._volume(source, source_id, review=True):
            fee.supervise(False, policy)
        return
    if action == 'seal':
        result = invoke(key, conf, 'seal', '--source', source, '--vault', vault)
        check(result.returncode == 0 and not result.stderr)
        receipt = json.loads(result.stdout)
        check(receipt['result'] == 'sealed' and not receipt['release_authorized'])
        print(receipt['archive_sha256'])
        return
    check(action == 'restore' and not source.is_mount())
    target_id, pin = args
    result = invoke(key, conf, 'restore', '--target', target, '--target-id', target_id,
                    '--vault', vault, '--archive-sha256', pin)
    check(result.returncode == 0 and not result.stderr and json.loads(result.stdout) == dict(
        result='quarantined', generation=1, files_verified=7, worker_started=False,
        release_authorized=False, release='BLOCKED'))
    root = target / 'ghost/work/quarantine'
    for folder, name, digest in snap.checkpoint(json.dumps(conf).encode()).inventory():
        check(codec.digest((root / folder / name).read_bytes()) == digest)
    check((root / 'delivery/pending.json').is_dir())
    for mode in ('initial', 'restore'):
        try:
            with guard.reserve_writer(target, target_id, 1, mode):
                raise RuntimeError('quarantine unexpectedly writable')
        except guard.Hold as failure:
            check(str(failure) == 'reconciliation_required')
    print('seven_verified')


if __name__ == '__main__':
    main()
