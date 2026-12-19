"""Offline child-exit and lock rehearsal on an empty, provisioned Linux volume."""
import ctypes
import fcntl
import json
import os
from pathlib import Path
import secrets
import stat
import subprocess
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import guard
import storage_monitor as monitor
from guard import require


def _write(disk, scratch, data):
    # Reopen the mount to obtain an independent file description. Re-locking the
    # inherited descriptor would succeed even when the parent holds the lock.
    other = os.open(".", guard.DIR, dir_fd=disk)
    try:
        try:
            fcntl.flock(other, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            pass
        else:
            raise guard.Hold("second_writer_admitted")
    finally:
        os.close(other)
    require(len(data) == 64 and not os.listdir(scratch), "scratch_layout")
    guard.write_synced(scratch, "pending", data)
    # RENAME_NOREPLACE prevents overwriting even a concurrently created entry.
    rename = getattr(ctypes.CDLL(None), "renameat2", None)
    require(rename is not None, "rename_unavailable")
    rename.argtypes = [ctypes.c_int, ctypes.c_char_p, ctypes.c_int, ctypes.c_char_p, ctypes.c_uint]
    rename.restype = ctypes.c_int
    require(rename(scratch, b"pending", scratch, b"published", 1) == 0, "rename_failed")
    os.fsync(scratch)


def child(disk, scratch, data):
    # Abrupt process exit after the final fsync. No worker, network or wallet.
    code = ("import os,sys; sys.path.insert(0,sys.argv[1]); import qualify_volume as q; "
            "q._write(int(sys.argv[2]),int(sys.argv[3]),sys.stdin.buffer.read(65)); os._exit(0)")
    proc = subprocess.run([sys.executable, "-I", "-B", "-c", code, HERE, str(disk), str(scratch)],
                          input=data, pass_fds=(disk, scratch), env={}, timeout=30,
                          stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    require(proc.returncode == 0, "child_check_failed")


def inspect(args, disk, base, work):
    # The monitor reopens each path component and checks the live lock owner,
    # device, identity, modes, capacity, free inodes and empty work directory.
    monitor.inspect(args, disk, base)
    entries = set(os.listdir(disk))
    require(entries in ({"ghost"}, {"ghost", "lost+found"}), "unexpected_volume_entries")
    if "lost+found" in entries:
        s = os.stat("lost+found", dir_fd=disk, follow_symlinks=False)
        require(stat.S_ISDIR(s.st_mode) and s.st_uid in (0, os.geteuid())
                and not s.st_mode & 0o022 and s.st_dev == os.fstat(disk).st_dev,
                "unexpected_volume_entries")
    require(os.path.samestat(os.fstat(work), os.stat("work", dir_fd=base, follow_symlinks=False)),
            "work_changed")


def rehearse(args):
    require(args.mode == "initial" and type(args.min_free_bytes) is int and args.min_free_bytes > 0,
            "configuration")
    with guard._volume(args.mount, args.volume_id) as (disk, base, local):
        work = local(base, "work", directory=True)
        inspect(args, disk, base, work)
        name = ".exit-drill-" + secrets.token_hex(16)
        os.mkdir(name, 0o700, dir_fd=work)
        os.fsync(work)
        scratch = local(work, name, directory=True)
        payload = secrets.token_bytes(64)
        child(disk, scratch, payload)

        # Only clean up a verified success. Any incomplete drill leaves a
        # nonempty work directory, blocking both this command and initial mode.
        monitor.locked(disk)
        fresh = local(work, name, directory=True)
        require(os.path.samestat(os.fstat(scratch), os.fstat(fresh))
                and os.listdir(fresh) == ["published"], "scratch_changed")
        fd = local(fresh, "published")
        require(os.read(fd, 65) == payload and os.path.samestat(
            os.fstat(fd), os.stat("published", dir_fd=fresh, follow_symlinks=False)), "readback")
        os.unlink("published", dir_fd=fresh)
        os.fsync(fresh)
        require(os.path.samestat(os.fstat(fresh), os.stat(name, dir_fd=work, follow_symlinks=False)),
                "scratch_changed")
        os.rmdir(name, dir_fd=work)
        for directory in (work, base, disk):
            os.fsync(directory)
        inspect(args, disk, base, work)


def main():
    parser = monitor.Options(description=__doc__, allow_abbrev=False)
    parser.add_argument("--mount", required=True)
    parser.add_argument("--volume-id", required=True)
    parser.add_argument("--min-free-bytes", type=int, required=True)
    parser.set_defaults(mode="initial")
    os.umask(0o077)
    try:
        rehearse(parser.parse_args())
        result = "child_exit_probe_passed"
    except guard.Hold as exc:
        result = str(exc)
    except (OSError, ValueError, IndexError, OverflowError, subprocess.SubprocessError):
        result = "child_exit_probe_failed"
    print(json.dumps(dict(result=result, production_storage_qualified=False,
                          release="BLOCKED", worker_started=False)))
    return 0 if result == "child_exit_probe_passed" else 2


if __name__ == "__main__":
    sys.exit(main())
