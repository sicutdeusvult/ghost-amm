"""Render preflight for a separate, disposable disk. No settlement entry point."""
from contextlib import contextmanager
import errno
import fcntl
import json
import os
from pathlib import Path
import secrets
import signal
import stat
import sys
import threading
import time

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "ops/settlement"))
import guard
import observer

MOUNT = Path("/var/data/ghost-test")
MIN_FREE = 256 * 1024**2
INTERVAL = 300
REASONS = frozenset({
    "mount_identity", "dedicated_mount_required", "unsupported_mount", "system_mount",
    "unsafe_mount_owner", "unexpected_files", "insufficient_capacity", "mount_changed",
    "unprivileged_mount_required", "short_write", "readback", "no_arguments_allowed",
    "managed_layout_mismatch", "unsafe_scratch", "lock_not_exclusive",
})


def describe_failure(exc, mount):
    """Bounded facts only. Never log system messages, paths, mount rows or filenames."""
    reason = "check_failed"
    if isinstance(exc, guard.Hold) and str(exc) in REASONS:
        reason = str(exc)
    elif isinstance(exc, OSError):
        reason = errno.errorcode.get(exc.errno, "io_error")
    facts = dict(reason=reason, unprivileged=bool(os.geteuid()))
    try:
        info = mount.lstat()
        facts.update(owner_matches=info.st_uid == os.geteuid(), owner_root=info.st_uid == 0,
                     mode=format(info.st_mode & 0o7777, "04o"), distinct_device=info.st_dev != os.stat("/").st_dev)
        rows = (line.split() for line in Path("/proc/self/mountinfo").read_bytes().splitlines())
        matches = [r for r in rows if r[4] == os.fsencode(mount)]
        facts["exact_mount"] = len(matches) == 1
        if len(matches) == 1:
            row, = matches
            fs = row[row.index(b"-") + 1]
            facts.update(root_mount=row[3] == b"/", writable=b"rw" in row[5].split(b","),
                         filesystem=fs.decode() if fs in (b"ext4", b"xfs", b"btrfs", b"tmpfs") else "other")
    except (OSError, ValueError, IndexError):
        pass
    return facts


def managed_mount(fd, mount):
    """Only for the disposable Render scratch benchmark. Never issue a worker reservation."""
    mid = guard.mount_id(fd)
    rows = (line.split() for line in Path("/proc/self/mountinfo").read_bytes().splitlines())
    matching = [r for r in rows if r[4] == os.fsencode(mount)]
    root = os.fstat(fd)
    guard.require(mount == MOUNT and len(matching) == 1, "managed_layout_mismatch")
    row, = matching
    guard.require(row[0] == mid.encode() and row[3].startswith(b"/") and row[3] != b"/"
                  and row[row.index(b"-") + 1] == b"ext4" and b"rw" in row[5].split(b",")
                  and root.st_dev != os.stat("/").st_dev and root.st_uid == 0
                  and stat.S_IMODE(root.st_mode) == 0o2775
                  and root.st_gid in {os.getegid(), *os.getgroups()}, "managed_layout_mismatch")
    return mid


def managed_scratch(disk, mid):
    # Never use the group-writable parent for any data file. Create a fresh
    # unguessable private directory and refuse substitution or nested mounts.
    name = ".staging-" + secrets.token_hex(24)
    os.mkdir(name, 0o700, dir_fd=disk)
    child = os.open(name, guard.DIR, dir_fd=disk)
    try:
        info = os.fstat(child)
        guard.require(info.st_uid == os.geteuid() and stat.S_IMODE(info.st_mode) in (0o700, 0o2700)
                      and guard.mount_id(child) == mid and not os.listdir(child), "unsafe_scratch")
        guard.probe(child)
        guard.require(not os.listdir(child) and
                      os.path.samestat(info, os.stat(name, dir_fd=disk, follow_symlinks=False)), "unsafe_scratch")
        os.rmdir(name, dir_fd=disk)
        os.fsync(disk)
    finally:
        os.close(child)


def validate(fd, mount):
    try:
        mid = guard.verify_mount(mount, fd)
    except guard.Hold as exc:
        if str(exc) != "dedicated_mount_required" or mount != MOUNT:
            raise
        mid = managed_mount(fd, mount)
        kind = "managed_subdirectory"
    else:
        root = os.fstat(fd)
        guard.require(root.st_uid in (0, os.geteuid()) and not root.st_mode & 0o022, "unsafe_mount_owner")
        kind = "dedicated"
    # Refuse state, interrupted probes and even empty application directories.
    guard.require(set(os.listdir(fd)) <= {"lost+found"}, "unexpected_files")
    fs = os.fstatvfs(fd)
    guard.require(not fs.f_flag & os.ST_RDONLY and fs.f_favail > 0
                  and fs.f_frsize * fs.f_bavail >= MIN_FREE, "insufficient_capacity")
    return mid, kind


@contextmanager
def volume(mount):
    guard.require(os.geteuid() and mount.is_absolute() and mount.resolve(strict=True) == mount,
                  "unprivileged_mount_required")
    disk = os.open(mount, guard.DIR)
    try:
        # Keep the lock across observations. Never create or reset a worker identity.
        fcntl.flock(disk, fcntl.LOCK_EX | fcntl.LOCK_NB)
        mid, kind = validate(disk, mount)
        def probe():
            fd = os.open(mount, guard.DIR)
            try:
                guard.require(os.path.samestat(os.fstat(fd), os.fstat(disk))
                              and validate(fd, mount) == (mid, kind), "mount_changed")
                try:
                    fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
                except BlockingIOError:
                    pass
                else:
                    raise guard.Hold("lock_not_exclusive")
                if kind == "managed_subdirectory":
                    managed_scratch(disk, mid)
                else:
                    guard.probe(disk)
                guard.require(validate(disk, mount) == (mid, kind), "mount_changed")
                return kind
            finally:
                os.close(fd)
        yield probe
    finally:
        os.close(disk)


def emit(state, **fields):
    print(json.dumps(dict(preflight=state, release="BLOCKED", worker_started=False,
                          production_storage_qualified=False, release_authorized=False,
                          **fields), sort_keys=True), flush=True)


def run(mount, stop):
    with volume(mount) as probe:
        while not stop.is_set():
            kind = probe()
            result = observer.observe()
            if stop.is_set():
                break
            # Emit bounded status only, including for upstream disagreement.
            state = result.get("state")
            healthy = (result.get("healthy") is True
                       and result.get("release_authorized") is False
                       and result.get("release") == "BLOCKED"
                       and state in ("pending", "active", "paused", "unexpected_authority_rail")
                       and type(result.get("checked_at")) is int
                       and 0 <= time.time() - result["checked_at"] <= 60)
            managed = kind == "managed_subdirectory"
            status = "managed_io_passed" if managed else "probe_passed"
            emit(status if healthy else "chain_unknown", layout=kind, exclusive_lock=True,
                 ring=state if healthy else "unknown", disk_probe_passed=not managed,
                 managed_io_passed=managed, dedicated_guard="rejected" if managed else "passed")
            stop.wait(INTERVAL)


def main():
    os.umask(0o077)
    stop = threading.Event()
    for sig in (signal.SIGTERM, signal.SIGINT):
        signal.signal(sig, lambda *_: stop.set())
    try:
        guard.require(len(sys.argv) == 1, "no_arguments_allowed")
        run(MOUNT, stop)
    except Exception as exc:
        emit("failed", disk_probe_passed=False, **describe_failure(exc, MOUNT))
        return 2
    emit("stopped")
    return 0


if __name__ == "__main__":
    sys.exit(main())
