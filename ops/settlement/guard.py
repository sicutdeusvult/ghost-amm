#!/usr/bin/env python3
"""Offline Linux volume check and single-writer reservation. Never starts the service."""
import argparse
from contextlib import contextmanager, ExitStack
import fcntl
import json
import os
from pathlib import Path
import re
import secrets
import stat
import sys

DIR = os.O_DIRECTORY | os.O_NOFOLLOW | os.O_CLOEXEC
READ = os.O_RDONLY | os.O_NONBLOCK | os.O_NOFOLLOW | os.O_CLOEXEC
CREATE = os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW | os.O_CLOEXEC
PENDING = "reconcile.pending"
BARRIER = b"review required before any restart\n"
STATE = {"record.bin", "journal.tsv", "addresses.txt", "claims.txt"}


class Hold(Exception):
    """Fixed diagnostic codes only. No local paths, file contents or request details."""


def require(ok, code):
    if not ok:
        raise Hold(code)


def mount_id(fd):
    info = Path(f"/proc/self/fdinfo/{fd}").read_text("ascii")
    ids = re.findall(r"^mnt_id:\s*([0-9]+)$", info, re.M)
    require(len(ids) == 1, "mount_identity")
    return ids[0]


def verify_mount(path, fd):
    # st_dev alone misses a bind mount. Match the open fd to its Linux mount ID.
    mid = mount_id(fd)
    rows = (line.split() for line in Path("/proc/self/mountinfo").read_bytes().splitlines())
    row, = [r for r in rows if r[0] == mid.encode()]
    actual = re.sub(rb"\\([0-7]{3})", lambda m: bytes([int(m[1], 8)]), row[4])
    require(actual == os.fsencode(path) and row[3] == b"/", "dedicated_mount_required")
    require(row[row.index(b"-") + 1] in (b"ext4", b"xfs") and b"rw" in row[5].split(b","),
            "unsupported_mount")
    require(os.fstat(fd).st_dev != os.stat("/").st_dev, "system_mount")
    return mid


def owned(fd, directory):
    s = os.fstat(fd)
    require(s.st_uid == os.geteuid(), "wrong_owner")
    require(stat.S_IMODE(s.st_mode) == (0o700 if directory else 0o600), "unsafe_mode")
    if not directory:
        require(stat.S_ISREG(s.st_mode) and s.st_nlink == 1, "unsafe_file")
    return s


def write_synced(parent, name, data):
    fd = os.open(name, CREATE, 0o600, dir_fd=parent)
    try:
        require(os.write(fd, data) == len(data), "short_write")
        os.fsync(fd)
    finally:
        os.close(fd)
    os.fsync(parent)


def probe(parent):
    # Only touch our own exclusive scratch entries. A failed operation leaves
    # evidence which also stops the next preflight.
    temp = ".probe-" + secrets.token_hex(16)
    os.mkdir(temp, 0o700, dir_fd=parent)
    sub = os.open(temp, DIR, dir_fd=parent)
    try:
        data = secrets.token_bytes(64)
        write_synced(sub, "new", data)
        os.rename("new", "saved", src_dir_fd=sub, dst_dir_fd=sub)
        os.fsync(sub)
        fd = os.open("saved", READ, dir_fd=sub)
        try:
            require(os.read(fd, 65) == data, "readback")
        finally:
            os.close(fd)
        os.unlink("saved", dir_fd=sub)
    finally:
        os.close(sub)
    os.rmdir(temp, dir_fd=parent)
    os.fsync(parent)


@contextmanager
def _volume(mount, volume_id, *, review=False):
    path = Path(mount)
    require(os.geteuid() != 0, "root_forbidden")
    require(path.is_absolute() and ".." not in path.parts and path != Path("/"), "mount_path")
    require(re.fullmatch(r"[a-f0-9]{32}", volume_id), "configuration")
    with ExitStack() as stack:
        def opened(name, flags, parent=None):
            fd = os.open(name, flags, dir_fd=parent)
            stack.callback(os.close, fd)
            return fd
        disk = opened("/", DIR)
        for part in path.parts[1:]:
            disk = opened(part, DIR, disk)
        mid = verify_mount(path, disk)
        s = os.fstat(disk)
        require(s.st_uid in (0, os.geteuid()) and not s.st_mode & 0o022, "unsafe_mount_owner")
        try:
            fcntl.flock(disk, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise Hold("writer_active") from None

        def local(parent, name, *, directory=False):
            fd = opened(name, DIR if directory else READ, parent)
            require(mount_id(fd) == mid, "nested_mount")
            owned(fd, directory)
            return fd

        base = local(disk, "ghost", directory=True)
        layout = set(os.listdir(base))
        if review:
            require(PENDING in layout, "missing_barrier")
            marker = local(base, PENDING)
            require(os.read(marker, 128) == BARRIER, "invalid_barrier")
        else:
            require(PENDING not in layout, "reconciliation_required")
            require(layout == {"volume-id", "work"}, "unexpected_layout")
        identity = local(base, "volume-id")
        require(os.read(identity, 34) == (volume_id + "\n").encode("ascii"), "wrong_volume")
        yield disk, base, local


@contextmanager
def _checked(mount, volume_id, minimum_bytes, mode):
    require(type(minimum_bytes) is int and minimum_bytes > 0, "configuration")
    require(mode in ("initial", "restore"), "mode")
    with _volume(mount, volume_id) as (disk, base, local):
        work = local(base, "work", directory=True)
        names = set(os.listdir(work))
        if mode == "initial":
            require(not names, "initial_state_exists")
        else:
            # A restored worker compares both snapshots against its replay.
            # An empty snapshot is valid, a missing snapshot is not.
            require(names == STATE, "restore_inventory")
            for name in names:
                fd = local(work, name)
                if name in ("record.bin", "journal.tsv"):
                    require(os.fstat(fd).st_size > 0, "empty_state")
        capacity = os.fstatvfs(work)
        require(capacity.f_bavail * capacity.f_frsize >= minimum_bytes, "free_space")
        probe(work)
        os.fsync(base)
        os.fsync(disk)
        yield disk, base


@contextmanager
def reserve_writer(mount, volume_id, minimum_bytes, mode):
    """Hold until process exit. Pass the yielded fd to the one supervised child."""
    with _checked(mount, volume_id, minimum_bytes, mode) as (lock, base):
        # Even a normal exit leaves this in place. There is deliberately no
        # retry, clear command, or path to discard a prior signature.
        write_synced(base, PENDING, BARRIER)
        yield lock


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--mount", required=True)
    parser.add_argument("--volume-id", required=True)
    parser.add_argument("--min-free-bytes", required=True, type=int)
    parser.add_argument("--mode", required=True, choices=["initial", "restore"])
    args = parser.parse_args()
    os.umask(0o077)
    try:
        with _checked(args.mount, args.volume_id, args.min_free_bytes, args.mode):
            result = "storage_probe_passed"
    except Hold as exc:
        result = str(exc)
    except (OSError, ValueError, IndexError, OverflowError):
        result = "storage_check_failed"
    print(json.dumps(dict(result=result, release="BLOCKED", worker_started=False)))
    return 0 if result == "storage_probe_passed" else 1


if __name__ == "__main__":
    sys.exit(main())
