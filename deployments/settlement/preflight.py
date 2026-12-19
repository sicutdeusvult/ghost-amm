"""Render preflight for a separate, disposable disk. No settlement entry point."""
from contextlib import contextmanager
import fcntl
import json
import os
from pathlib import Path
import signal
import sys
import threading
import time

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "ops/settlement"))
import guard
import observer

MOUNT = Path("/var/data/ghost-test")
MIN_FREE = 256 * 1024**2
INTERVAL = 300


def validate(fd, mount):
    mid = guard.verify_mount(mount, fd)
    root = os.fstat(fd)
    guard.require(root.st_uid in (0, os.geteuid()) and not root.st_mode & 0o022, "unsafe_mount_owner")
    # Refuse state, interrupted probes and even empty application directories.
    guard.require(set(os.listdir(fd)) <= {"lost+found"}, "unexpected_files")
    fs = os.fstatvfs(fd)
    guard.require(not fs.f_flag & os.ST_RDONLY and fs.f_favail > 0
                  and fs.f_frsize * fs.f_bavail >= MIN_FREE, "insufficient_capacity")
    return mid


@contextmanager
def volume(mount):
    guard.require(os.geteuid() and mount.is_absolute() and mount.resolve(strict=True) == mount,
                  "unprivileged_mount_required")
    disk = os.open(mount, guard.DIR)
    try:
        # Keep the lock across observations. Never create or reset a worker identity.
        fcntl.flock(disk, fcntl.LOCK_EX | fcntl.LOCK_NB)
        mid = validate(disk, mount)
        def probe():
            fd = os.open(mount, guard.DIR)
            try:
                guard.require(os.path.samestat(os.fstat(fd), os.fstat(disk))
                              and validate(fd, mount) == mid, "mount_changed")
                guard.probe(disk)
                guard.require(validate(disk, mount) == mid, "mount_changed")
            finally:
                os.close(fd)
        yield probe
    finally:
        os.close(disk)


def emit(state, **fields):
    print(json.dumps(dict(preflight=state, release="BLOCKED", worker_started=False,
                          release_authorized=False, **fields), sort_keys=True), flush=True)


def run(mount, stop):
    with volume(mount) as probe:
        while not stop.is_set():
            probe()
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
            emit("probe_passed" if healthy else "chain_unknown",
                 ring=state if healthy else "unknown", disk_probe_passed=True)
            stop.wait(INTERVAL)


def main():
    os.umask(0o077)
    stop = threading.Event()
    for sig in (signal.SIGTERM, signal.SIGINT):
        signal.signal(sig, lambda *_: stop.set())
    try:
        guard.require(len(sys.argv) == 1, "no_arguments_allowed")
        run(MOUNT, stop)
    except Exception:
        emit("failed")
        return 2
    emit("stopped")
    return 0


if __name__ == "__main__":
    sys.exit(main())
