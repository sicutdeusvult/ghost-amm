"""Disposable encrypted round trip. Only ciphertext reaches the managed disk."""
from contextlib import contextmanager
from dataclasses import replace
import os
from pathlib import Path
import stat
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'ops/settlement'))
import guard
from guard import require
import restore_drill as codec
from storage_monitor import locked


@contextmanager
def _private_scratch(parent):
    """Keep Render's inherited setgid bit off the disposable ledger tree."""
    with tempfile.TemporaryDirectory(dir=parent) as tmp:
        path = Path(tmp)
        fd = os.open(path, guard.DIR)
        try:
            info = os.fstat(fd)
            require(info.st_uid == os.geteuid() and not os.listdir(fd), 'restore_scratch')
            # Only normalize a newly created, empty, already private directory.
            # Shared parents, the managed volume and existing files stay untouched.
            if stat.S_IMODE(info.st_mode) == 0o2700:
                os.fchmod(fd, 0o700)
            guard.owned(fd, True)
            require(os.path.samestat(info, path.lstat()), 'restore_scratch')
            yield path
        finally:
            os.close(fd)


def _round_trip(disk, blob, expected):
    # O_EXCL with O_TMPFILE also prevents linking this inode into the directory.
    # Never fall back to a named file on the managed disk.
    fd = os.open('.', os.O_TMPFILE | os.O_EXCL | os.O_RDWR | os.O_CLOEXEC, 0o600, dir_fd=disk)
    try:
        info = os.fstat(fd)
        require(stat.S_ISREG(info.st_mode) and stat.S_IMODE(info.st_mode) == 0o600
                and info.st_uid == os.geteuid() and info.st_nlink == 0 and not info.st_size
                and guard.mount_id(fd) == guard.mount_id(disk), 'anonymous_archive')
        require(os.write(fd, blob) == len(blob), 'short_write')
        os.fsync(fd)
        data = os.pread(fd, len(blob) + 1, 0)
        require(codec.digest(data) == expected and os.fstat(fd).st_nlink == 0, 'archive_readback')
        return data
    finally:
        os.close(fd)


def _recover(base, data, key, cp, pin):
    vault = base / 'vault'
    vault.mkdir(mode=0o700)
    with codec.admission._delivery_lock(vault) as fd:
        guard.write_synced(fd, codec.ARCHIVE, data)
    # A changed receipt must stop before any plaintext is published. With the
    # correct receipt but a different controller checkpoint, authentication fails.
    for candidate, receipt, reason in (
            (cp, codec.digest(data + b'!'), 'archive_changed'),
            (replace(cp, generation=cp.generation + 1), pin, 'restore_drill_refused')):
        try:
            codec.restore(base, key, candidate, receipt)
        except guard.Hold as exc:
            require(str(exc) == reason and (candidate is cp or isinstance(exc.__context__, codec.InvalidTag))
                    and os.listdir(base) == ['vault'], 'restore_mismatch')
        else:
            raise guard.Hold('restore_mismatch')
    codec.restore(base, key, cp, pin)
    quarantine = base / 'quarantine'
    with codec.admission._delivery_lock(quarantine) as root:
        require(set(os.listdir(root)) == {guard.PENDING, 'delivery', 'store', 'limits'}
                and codec._read(root, guard.PENDING, len(guard.BARRIER)) == guard.BARRIER, 'restore_hold')
        entries = list(cp.inventory())
        require(len(entries) == 7, 'restore_count')
        for folder in ('delivery', 'store', 'limits'):
            with codec._directory(root, folder) as fd:
                files = {name: digest for group, name, digest in entries if group == folder}
                extra = {'pending.json'} if folder == 'delivery' else set()
                require(set(os.listdir(fd)) == set(files) | extra, 'restore_layout')
                for name, digest in files.items():
                    require(codec.digest(codec._read(fd, name, codec.MAX_BYTES)) == digest, 'restore_hash')
                if folder == 'delivery':
                    with codec._directory(fd, 'pending.json') as block:
                        require(not os.listdir(block), 'delivery_hold')
    require(codec.limits.inspect(quarantine / 'limits', cp.review.policy).halted, 'limits_hold')
    return len(entries)


def exercise(disk_fd: int, checkpoint: str) -> dict:
    """Caller owns the selected service lock and verifies the existing checkpoint."""
    require(os.geteuid() and codec.digest32(checkpoint), 'restore_inputs')
    locked(disk_fd)
    disk = Path(f'/proc/self/fd/{disk_fd}').resolve(strict=True)
    scratch = Path(tempfile.gettempdir()).resolve(strict=True)
    require(not scratch.is_relative_to(disk), 'restore_scratch')
    key = codec.AESGCM.generate_key(bit_length=256)
    with _private_scratch(scratch) as base:
        # The Render checkpoint is a continuity fixture. Bind its pinned hash
        # to a separate synthetic worker-format snapshot as authenticated data.
        cp = replace(codec.fixture(base), volume=checkpoint)
        pin = codec.seal(base, key, cp)
        with codec.admission._delivery_lock(base / 'vault') as vault:
            blob = codec._read(vault, codec.ARCHIVE, codec.MAX_BYTES + codec.NONCE + codec.TAG)
    data = _round_trip(disk_fd, blob, pin)
    with _private_scratch(scratch) as dst:
        count = _recover(dst, data, key, cp, pin)
    locked(disk_fd)
    return dict(encrypted_restore_checked=True, encrypted_files_verified=count,
                changed_archive_rejected=True, quarantine_verified=True)
