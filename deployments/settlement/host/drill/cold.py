"""Only the deterministic public seven-file test fixture inside the offline guest."""
import hashlib
import json
import os
from pathlib import Path
import sys
import tempfile

sys.path.insert(0, '/opt/ghost-bootstrap/backup')
from test_snapshot import codec, guard, invoke, populate, snap


def check(ok):
    if not ok:
        raise RuntimeError('invalid synthetic recovery')


def main():
    check(os.geteuid() > 0 and Path('/sys/class/dmi/id/product_name').read_text().strip() ==
          'Ghost disposable NVMe drill')
    os.umask(0o077)
    source, vault, target = map(Path, ('/srv/ghost-state', '/srv/ghost-vault', '/srv/ghost-restore'))
    action, source_id, vault_id, *args = sys.argv[1:]
    # Public test material only. The real snapshot tool still receives both
    # inputs from independent anonymous pipes, never on its command line.
    key = hashlib.sha256(b'QEMU public disposable fixture').digest()
    if action == 'seal':
        with guard.reserve_writer(source, source_id, 1048576, 'initial'):
            conf = populate(source / 'ghost/work', source_id, vault_id)
        result = invoke(key, conf, 'seal', '--source', source, '--vault', vault)
        check(result.returncode == 0 and not result.stderr)
        receipt = json.loads(result.stdout)
        check(receipt['result'] == 'sealed' and not receipt['release_authorized'])
        print(receipt['archive_sha256'])
        return
    check(action == 'restore' and not source.is_mount())
    target_id, pin = args
    # Recreate the deterministic expected inventory only in volatile memory.
    # No checkpoint or key is obtained from the archive or source device.
    with tempfile.TemporaryDirectory(dir='/tmp') as tmp:
        conf = populate(Path(tmp), source_id, vault_id)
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
