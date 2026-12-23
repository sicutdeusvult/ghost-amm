"""Render rehearsal only. Keep receipts on the worker, ciphertext on a separate vault.

There are exactly two synthetic generations. Neither service can authorize settlement.
This detects independent rollback, not coordinated rollback of both stores.
"""
from contextlib import contextmanager, ExitStack
from dataclasses import replace
import base64
import fcntl
import hmac
import os
from pathlib import Path
import stat
import sys
import tempfile

from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.kdf.hkdf import HKDF

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import managed_restore as drill
from managed_restore import codec, guard, locked, require

MOUNT = Path('/var/data/ghost-lab')
LIMIT = 8192
ZERO = bytes(32)
STATE = 'ghost-lab-state-v1'
VAULT = 'ghost-lab-vault-v1'


def _disk(root, stack):
    require(os.geteuid() and root.is_absolute() and '..' not in root.parts and root != Path('/'),
            'lab_root')
    fd = os.open('/', guard.DIR)
    stack.callback(os.close, fd)
    for name in root.parts[1:]:
        fd = os.open(name, guard.DIR, dir_fd=fd)
        stack.callback(os.close, fd)
    s = os.fstat(fd)
    if root == MOUNT:
        # Managed mount allowed only for this disposable exercise. Never
        # substitute the lab for the supervisor's dedicated volume checks.
        rows = [r.split() for r in Path('/proc/self/mountinfo').read_bytes().splitlines()
                if r.split()[4] == os.fsencode(MOUNT)]
        require(len(rows) == 1, 'lab_mount')
        row, = rows
        require(row[0] == guard.mount_id(fd).encode() and row[3].startswith(b'/')
                and row[row.index(b'-') + 1] in (b'ext4', b'xfs') and b'rw' in row[5].split(b',')
                and s.st_dev != os.stat('/').st_dev and s.st_uid in (0, os.geteuid())
                and not (s.st_mode & 0o002), 'lab_mount')
    else:
        require(s.st_uid == os.geteuid() and stat.S_IMODE(s.st_mode) in (0o700, 0o2700),
                'lab_private_scratch')
    free = os.fstatvfs(fd)
    require(free.f_bavail * free.f_frsize >= 1024**2 and not free.f_flag & os.ST_RDONLY,
            'lab_capacity')
    return fd


def check_mount(root: Path) -> None:
    """Validate the lab filesystem without creating a layout or taking ownership."""
    with ExitStack() as stack:
        _disk(root, stack)


@contextmanager
def _store(root, role):
    with ExitStack() as stack:
        disk = _disk(root, stack)
        try:
            fcntl.flock(disk, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise guard.Hold('lab_writer_active') from None
        locked(disk)
        require(set(os.listdir(disk)) <= {role}, 'lab_unexpected_files')
        if role not in os.listdir(disk):
            os.mkdir(role, 0o700, dir_fd=disk)
        child = os.open(role, guard.DIR, dir_fd=disk)
        stack.callback(os.close, child)
        info = os.fstat(child)
        require(info.st_uid == os.geteuid() and stat.S_IMODE(info.st_mode) in (0o700, 0o2700)
                and guard.mount_id(child) == guard.mount_id(disk), 'lab_private_directory')
        # A previous process may have stopped between mkdir/link and fsync.
        # Even an idempotent retry must confirm the observed names are durable.
        os.fsync(child)
        os.fsync(disk)
        yield child
        locked(disk)
        again = _disk(root, stack)
        require(os.path.samestat(os.fstat(disk), os.fstat(again))
                and guard.mount_id(disk) == guard.mount_id(again)
                and set(os.listdir(again)) == {role}
                and os.path.samestat(info, os.stat(role, dir_fd=again, follow_symlinks=False)),
                'lab_mount_changed')


def _publish(parent, name, data):
    # An unlinked partial write dies with its fd. linkat publishes a complete
    # record without overwriting an existing name, including after a crash.
    fd = os.open('.', os.O_TMPFILE | os.O_RDWR | os.O_CLOEXEC, 0o600, dir_fd=parent)
    try:
        require(os.write(fd, data) == len(data), 'lab_short_write')
        os.fsync(fd)
        require(os.pread(fd, len(data) + 1, 0) == data, 'lab_readback')
        os.link(f'/proc/self/fd/{fd}', name, dst_dir_fd=parent, follow_symlinks=True)
        os.fsync(parent)
        require(os.path.samestat(guard.owned(fd, False),
                                 os.stat(name, dir_fd=parent, follow_symlinks=False))
                and codec._read(parent, name, len(data)) == data, 'lab_publish')
    finally:
        os.close(fd)


def _digest(blob):
    return bytes.fromhex(codec.digest(blob))


def _blob(raw):
    require(codec.NONCE + codec.TAG < len(raw) <= LIMIT, 'lab_archive_size')
    return raw


def _parse(record):
    require(type(record) is dict and record.keys() == {'generation', 'previous', 'archive'}
            and type(record['generation']) is int and record['generation'] in (1, 2)
            and type(record['previous']) is str and len(record['previous']) == 64
            and type(record['archive']) is str and len(record['archive']) <= LIMIT * 2,
            'lab_record')
    previous = bytes.fromhex(record['previous'])
    archive = _blob(base64.b64decode(record['archive'], validate=True))
    require(len(previous) == 32 and previous.hex() == record['previous']
            and base64.b64encode(archive).decode('ascii') == record['archive'], 'lab_encoding')
    return record['generation'], previous, archive


def _record(generation, previous, blob):
    return dict(generation=generation, previous=previous.hex(),
                archive=base64.b64encode(blob).decode('ascii'))


def vault(root: Path, request: dict) -> dict:
    """Called ONLY after the transport has authenticated the worker. No backup key here."""
    require(type(request) is dict and type(request.get('op')) is str, 'lab_request')
    operation = request['op']
    if operation == 'append':
        generation, previous, blob = _parse({k: v for k, v in request.items() if k != 'op'})
    else:
        require(operation in ('get', 'first') and request.keys() == {'op'}, 'lab_request')
    with _store(root, VAULT) as fd:
        files = set(os.listdir(fd))
        require(files in (set(), {'archive-1'}, {'archive-1', 'archive-2'}), 'lab_vault_layout')
        head = ZERO
        records = [dict(generation=0)]
        for i in range(1, len(files) + 1):
            data = codec._read(fd, f'archive-{i}', LIMIT + 32)
            require(data[:32] == head, 'lab_chain')
            current = _blob(data[32:])
            records.append(_record(i, head, current))
            head = _digest(current)
        if operation == 'get':
            return records[-1]
        if operation == 'first':
            require(len(files) == 2, 'lab_incomplete')
            return records[1]
        if generation == len(files):
            require(records[-1] == _record(generation, previous, blob), 'lab_conflict')
        else:
            require(generation == len(files) + 1 and previous == head, 'lab_vault_order')
            _publish(fd, f'archive-{generation}', previous + blob)
        return dict(generation=generation, digest=_digest(blob).hex())


def _tag(key, label, generation, previous, pin):
    return hmac.digest(key, label + bytes([generation]) + previous + pin, 'sha256')


def _ledger(fd, key):
    # A pending ciphertext exists only until a confirmed receipt has been
    # fsynced. An interrupted append resumes with the exact same ciphertext.
    files = set(os.listdir(fd))
    pins = [ZERO]
    for i in (1, 2):
        name = f'receipt-{i}'
        if name not in files:
            break
        files.remove(name)
        raw = codec._read(fd, name, 64)
        require(len(raw) == 64 and hmac.compare_digest(
            raw[32:], _tag(key, b'confirmed', i, pins[-1], raw[:32])), 'lab_receipt')
        pins.append(raw[:32])
    if not files:
        return pins, None
    require(len(files) == 1, 'lab_worker_layout')
    name, = files
    for i in (len(pins) - 1, len(pins)):
        if i in (1, 2) and name == f'pending-{i}':
            raw = codec._read(fd, name, LIMIT + 32)
            pin = _digest(_blob(raw[32:]))
            require(hmac.compare_digest(raw[:32], _tag(key, b'pending', i, pins[i-1], pin))
                    and (i == len(pins) or pin == pins[i]), 'lab_pending')
            return pins, (i, raw[32:])
    raise guard.Hold('lab_worker_layout')


def _checkpoint(scratch, generation, previous):
    return replace(codec.fixture(scratch), generation=generation,
                   volume=codec.digest(b'ghost-lab-v1' + previous))


def _backup(scratch, key, generation, previous):
    with drill._private_scratch(scratch) as src:
        cp = _checkpoint(src, generation, previous)
        pin = codec.seal(src, key, cp)
        with codec.admission._delivery_lock(src / 'vault') as vault_fd:
            blob = _blob(codec._read(vault_fd, codec.ARCHIVE, LIMIT))
        require(codec.digest(blob) == pin, 'lab_archive_changed')
        return blob


def _match(record, pins):
    generation, previous, blob = _parse(record)
    require(generation == len(pins) - 1 and previous == pins[-2]
            and _digest(blob) == pins[-1], 'lab_stale_archive')
    return blob


def _restore(scratch, key, head, pins):
    blob = _match(head, pins)
    with drill._private_scratch(scratch) as src:
        cp = _checkpoint(src, len(pins) - 1, pins[-2])
    with drill._private_scratch(scratch) as dest:
        require(drill._recover(dest, blob, key, cp, pins[-1].hex()) == 7, 'lab_recovery')


def exercise(root: Path, call, secret: bytes) -> dict:
    """Run on a worker with its own stable, private 32-byte lab secret."""
    require(type(secret) is bytes and len(secret) == 32 and secret != ZERO, 'lab_key')
    keys = HKDF(algorithm=hashes.SHA256(), length=64, salt=None,
                info=b'ghost-render-lab-recovery-v1').derive(secret)
    key, signing = keys[:32], keys[32:]
    scratch = Path(tempfile.gettempdir()).resolve(strict=True)
    require(not scratch.is_relative_to(root), 'lab_scratch')
    with _store(root, STATE) as fd:
        pins, pending = _ledger(fd, signing)
        resumed = len(pins) > 1 or pending is not None
        head = call({'op': 'get'})
        # The vault may lead the worker by one only after an interrupted PUT.
        require(type(head) is dict and type(head.get('generation')) is int, 'lab_head')
        if head['generation'] == len(pins) - 1:
            if len(pins) > 1:
                _restore(scratch, key, head, pins)
            else:
                require(head == {'generation': 0}, 'lab_empty')
        else:
            require(pending and pending[0] == len(pins), 'lab_split_state')
            _match(head, pins + [_digest(pending[1])])
        if pending and pending[0] == len(pins) - 1:
            os.unlink(f'pending-{pending[0]}', dir_fd=fd)
            os.fsync(fd)
            pending = None
        while len(pins) <= 2:
            i, previous = len(pins), pins[-1]
            if pending is None:
                blob = _backup(scratch, key, i, previous)
                tag = _tag(signing, b'pending', i, previous, _digest(blob))
                _publish(fd, f'pending-{i}', tag + blob)
            else:
                blob = pending[1]
            pin = _digest(blob)
            ack = call(dict(op='append', **_record(i, previous, blob)))
            require(type(ack) is dict and type(ack.get('generation')) is int and
                    ack == dict(generation=i, digest=pin.hex()), 'lab_ack')
            pins.append(pin)
            _restore(scratch, key, call({'op': 'get'}), pins)
            _publish(fd, f'receipt-{i}', pin + _tag(signing, b'confirmed', i, previous, pin))
            os.unlink(f'pending-{i}', dir_fd=fd)
            os.fsync(fd)
            pending = None
        # Challenge the same restore gate with the genuine earlier ciphertext.
        old = call({'op': 'first'})
        _match(old, pins[:-1])
        try:
            _match(old, pins)
        except guard.Hold as exc:
            require(str(exc) == 'lab_stale_archive', 'lab_rollback_control')
        else:
            raise guard.Hold('lab_rollback_control')
        require(_ledger(fd, signing) == (pins, None), 'lab_readback')
    return dict(synthetic=True, generation=2, resumed=resumed, encrypted_files_verified=7,
                changed_archive_rejected=True, quarantine_verified=True, rollback_rejected=True,
                production_storage_qualified=False, release='BLOCKED')
