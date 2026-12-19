"""Encrypted, isolated settlement restore exercise. No worker, network or signing path."""
from contextlib import contextmanager, ExitStack
import ctypes
from dataclasses import asdict, dataclass
import fcntl
import hashlib
import json
import os
from pathlib import Path
import sys
import tempfile

from cryptography.exceptions import InvalidTag
from cryptography.hazmat.primitives.ciphers.aead import AESGCM

sys.path.insert(0, str(Path(__file__).resolve().parent))
import admission
import guard
from guard import Hold, require
from intent import digest32, u64
import limits

MAX_BYTES = 16 * 1024 * 1024
NONCE = 12
TAG = 16
ARCHIVE = 'snapshot.gcm'


def digest(raw):
    return hashlib.sha256(raw).hexdigest()


@dataclass(frozen=True, repr=False)
class Checkpoint:
    """The controller holds this independently of the untrusted backup medium."""
    generation: int
    volume: str
    review: admission.Review
    store: tuple[tuple[str, str], ...]

    def validate(self):
        require(type(self.review) is admission.Review and u64(self.generation)
                and digest32(self.volume), 'checkpoint')
        self.review.validate()
        require(type(self.store) is tuple and len(self.store) == len(guard.STATE)
                and all(type(row) is tuple and len(row) == 2 and row[0] in guard.STATE
                        and digest32(row[1]) for row in self.store)
                and set(dict(self.store)) == guard.STATE, 'store_inventory')

    def associated(self):
        self.validate()
        return json.dumps(['ghost-restore-drill-v1', asdict(self)], sort_keys=True,
                          separators=(',', ':')).encode('ascii')

    def inventory(self):
        # Ciphertext never supplies names, paths, policy or the target identity.
        yield 'delivery', 'genesis', digest(self.review.genesis.encode('ascii'))
        for wire, pin in sorted(self.review.archives):
            yield 'delivery', f'finalized-{wire}.json', pin
        for name, pin in sorted(self.store):
            yield 'store', name, pin
        yield 'limits', limits.STATE, self.review.limits_sha256


@contextmanager
def _directory(parent, name, create=False):
    if create:
        os.mkdir(name, 0o700, dir_fd=parent)
        os.fsync(parent)
    fd = os.open(name, guard.DIR, dir_fd=parent)
    try:
        guard.owned(fd, True)
        require(guard.mount_id(fd) == guard.mount_id(parent), 'nested_mount')
        # Same order as the staged Rust service and the admission controller.
        fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        yield fd
    finally:
        os.close(fd)


def _read(fd, name, bound):
    handle = os.open(name, guard.READ, dir_fd=fd)
    try:
        info = guard.owned(handle, False)
        require(guard.mount_id(handle) == guard.mount_id(fd) and info.st_size <= bound, 'file_bound')
        raw = os.read(handle, info.st_size + 1)
        require(len(raw) == info.st_size, 'short_read')
        return raw
    finally:
        os.close(handle)


def _validate_records(raw):
    # Check the Rust length/hash chain. Only the worker can replay its semantics.
    offset, previous = 0, bytes(32)
    require(raw, 'empty_record')
    while offset < len(raw):
        size = int.from_bytes(raw[offset:offset+4], 'little')
        end = offset + 4 + size
        require(size >= 9 and end + 32 <= len(raw), 'incomplete_record')
        frame = raw[offset+4:end]
        require(frame[0] in ((0,) if offset == 0 else (1, 2, 3, 4)), 'frame_kind')
        previous = hashlib.sha256(previous + frame).digest()
        require(previous == raw[end:end+32], 'frame_digest')
        offset = end + 32


def _snapshot(folders, checkpoint):
    review = checkpoint.review
    require(set(os.listdir(folders['store'])) == guard.STATE, 'store_layout')
    admission._check_delivery(folders['delivery'], review)
    book = limits._read(folders['limits'], review.policy)
    require(book.halted and digest(book.encode()) == review.limits_sha256, 'limits_not_frozen')
    data = bytearray()
    for folder, name, pin in checkpoint.inventory():
        raw = _read(folders[folder], name, MAX_BYTES - len(data) - 4)
        require(digest(raw) == pin, 'state_changed')
        if name == 'record.bin':
            _validate_records(raw)
        if name == 'journal.tsv':
            require(raw.endswith(b'\n') and all(row.count(b'\t') == 3
                    for row in raw[:-1].split(b'\n')), 'invalid_journal')
        data.extend(len(raw).to_bytes(4, 'big'))
        data.extend(raw)
    return bytes(data)


def _unpack(data, checkpoint):
    offset = 0
    files = []
    for folder, name, pin in checkpoint.inventory():
        require(offset + 4 <= len(data), 'truncated_snapshot')
        size = int.from_bytes(data[offset:offset+4], 'big')
        offset += 4
        raw = data[offset:offset+size]
        require(len(raw) == size and digest(raw) == pin, 'snapshot_digest')
        files.append((folder, name, raw))
        offset += size
    require(offset == len(data), 'snapshot_length')
    return files


def _publish(parent, stage, final):
    # Linux RENAME_NOREPLACE. Refuse even a concurrently created empty destination.
    rename = getattr(ctypes.CDLL(None, use_errno=True), 'renameat2', None)
    require(rename is not None, 'noreplace_unavailable')
    rename.argtypes = [ctypes.c_int, ctypes.c_char_p, ctypes.c_int, ctypes.c_char_p, ctypes.c_uint]
    rename.restype = ctypes.c_int
    require(rename(parent, stage, parent, final, 1) == 0, 'publish_refused')
    os.fsync(parent)


@contextmanager
def _isolated(path, key, checkpoint):
    require(type(key) is bytes and len(key) == 32 and type(checkpoint) is Checkpoint,
            'invalid_inputs')
    checkpoint.validate()
    try:
        # Protected fixture root; all child opens are relative to locked directory fds.
        with admission._delivery_lock(Path(path)) as root:
            yield root
    except (OSError, InvalidTag, OverflowError, TypeError, ValueError):
        raise Hold('restore_drill_refused') from None


def seal(path, key, checkpoint):
    """Freeze a synthetic snapshot. Retain the returned digest outside the vault."""
    with _isolated(path, key, checkpoint) as root, ExitStack() as locks:
        source = locks.enter_context(_directory(root, 'source'))
        require(set(os.listdir(source)) == {'store', 'delivery', 'limits'}, 'source_layout')
        folders = {name: locks.enter_context(_directory(source, name))
                   for name in ('delivery', 'store', 'limits')}
        vault = locks.enter_context(_directory(root, 'vault'))
        require(not os.listdir(vault), 'vault_occupied')
        data = _snapshot(folders, checkpoint)
        nonce = os.urandom(NONCE)
        blob = nonce + AESGCM(key).encrypt(nonce, data, checkpoint.associated())
        guard.write_synced(vault, '.sealing', blob)
        require(_read(vault, '.sealing', len(blob)) == blob, 'archive_write')
        require(_snapshot(folders, checkpoint) == data, 'source_changed')
        _publish(vault, b'.sealing', ARCHIVE.encode('ascii'))
        return digest(blob)


def restore(path, key, checkpoint, expected):
    """Recover to a separate, permanently held quarantine. No resume operation."""
    with _isolated(path, key, checkpoint) as root, _directory(root, 'vault') as vault:
        require(digest32(expected) and set(os.listdir(vault)) == {ARCHIVE}, 'vault_layout')
        blob = _read(vault, ARCHIVE, MAX_BYTES + NONCE + TAG)
        require(len(blob) > NONCE + TAG and digest(blob) == expected, 'archive_changed')
        data = AESGCM(key).decrypt(blob[:NONCE], blob[NONCE:], checkpoint.associated())
        files = _unpack(data, checkpoint)
        require('quarantine' not in os.listdir(root), 'restore_exists')
        with _directory(root, '.restoring', create=True) as stage, ExitStack() as locks:
            guard.write_synced(stage, guard.PENDING, guard.BARRIER)
            folders = {name: locks.enter_context(_directory(stage, name, create=True))
                       for name in ('delivery', 'store', 'limits')}
            for folder, name, raw in files:
                guard.write_synced(folders[folder], name, raw)
            require(_snapshot(folders, checkpoint) == data, 'restore_readback')
            # An empty directory, never a forged transaction record. The sender
            # rejects any pending.json entry and the admission lock checks it too.
            os.mkdir('pending.json', 0o700, dir_fd=folders['delivery'])
            os.fsync(folders['delivery'])
            os.fsync(stage)
            _publish(root, b'.restoring', b'quarantine')


def fixture(base):
    """One deterministic throwaway ledger. Nothing is imported from a wallet."""
    source = base / 'source'
    for folder in (base / 'vault', source, source / 'store', source / 'delivery'):
        folder.mkdir(mode=0o700)
    genesis, market = '1' * 31 + '2', '1' * 31 + '3'
    scope = admission.scope_sha256(genesis, market, '44'*32)
    policy = limits.Policy(scope, ('11'*32,), 1, 21, 4, 6, 6, 8)
    book = source / 'limits'
    limits.initialize(book, policy)
    limits.reserve(book, policy, 2, '22'*32, '11'*32, 4, 18)
    limits.halt(book, policy)
    # Match the minimal beginning() record in host/service.rs.
    first = bytes(9)
    files = {'record.bin': len(first).to_bytes(4, 'little') + first + hashlib.sha256(bytes(32)+first).digest(),
             'journal.tsv': b'start\t0\ttest\t-\n', 'addresses.txt': b'',
             'claims.txt': b'42' * 32 + b' creator\n'}
    with admission._delivery_lock(source / 'store') as store:
        for name, raw in files.items():
            guard.write_synced(store, name, raw)
    wire = 'ab'*32
    receipt = dict(genesis=genesis, program=admission._PROGRAM, scope=market, kind=25,
                   schema=1, signature='1'*63+'2', wire_sha256=wire, blockhash='1'*31+'6',
                   first_slot=65, last_slot=249, last_valid_block_height=320)
    raw = json.dumps(receipt, sort_keys=True, separators=(',', ':')).encode('ascii')
    with admission._delivery_lock(source / 'delivery') as delivery:
        guard.write_synced(delivery, 'genesis', genesis.encode('ascii'))
        guard.write_synced(delivery, f'finalized-{wire}.json', raw)
    review = admission.Review(True, genesis, market, '44'*32, policy,
                              digest((book / limits.STATE).read_bytes()), ((wire, digest(raw)),))
    return Checkpoint(1, '55'*32, review, tuple(sorted((n, digest(b)) for n, b in files.items())))


def main():
    os.umask(0o077)
    try:
        require(len(sys.argv) == 1 and os.geteuid() != 0, 'drill_only')
        with tempfile.TemporaryDirectory() as name:
            path = Path(name).resolve()
            checkpoint = fixture(path)
            key = AESGCM.generate_key(bit_length=256)
            pin = seal(path, key, checkpoint)
            restore(path, key, checkpoint, pin)
    except (Hold, OSError, ValueError):
        print('Restore drill refused. Release remains blocked.')
        return 1
    print(json.dumps(dict(synthetic=True, encrypted_restore_checked=True,
                          quarantined=True, worker_started=False, release='BLOCKED')))
    return 0


if __name__ == '__main__':
    sys.exit(main())
