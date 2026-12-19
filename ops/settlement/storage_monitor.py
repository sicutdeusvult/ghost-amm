#!/usr/bin/env python3
"""Hold an offline Ghost storage probe and report continued disk health. Never run a worker."""
import argparse
from contextlib import ExitStack
import json
import os
from pathlib import Path
import re
import signal
import socket
import sys
import time

sys.path.insert(0, str(Path(__file__).resolve().parent))
import guard
from guard import require


def locked(fd):
    # Reacquiring flock would hide a gap in ownership. Inspect this specific
    # open file description, not the current pathname or a different process.
    rows = Path(f"/proc/self/fdinfo/{fd}").read_text("ascii")
    owners = re.findall(r"^lock:\s+\d+:\s+FLOCK\s+ADVISORY\s+WRITE\s+(\d+)\s+\S+\s+0\s+EOF$", rows, re.M)
    require(owners == [str(os.getpid())], "lock_lost")


def stamp(fd):
    # Do not include atime. Reading a directory or identifier may update it.
    info = os.fstat(fd)
    return (info.st_dev, info.st_ino, info.st_uid, info.st_gid, info.st_mode,
            info.st_nlink, info.st_size, info.st_ctime_ns, info.st_mtime_ns)


def inspect(args, disk, original_base):
    """Rewalk the configured path. An open descriptor can outlive a detached mount."""
    locked(disk)
    with ExitStack() as stack:
        def opened(name, flags, parent=None):
            fd = os.open(name, flags, dir_fd=parent)
            stack.callback(os.close, fd)
            return fd

        path = Path(args.mount)
        current = opened("/", guard.DIR)
        for part in path.parts[1:]:
            current = opened(part, guard.DIR, current)
        mid = guard.verify_mount(path, current)
        root = os.fstat(current)
        require(mid == guard.mount_id(disk) and os.path.samestat(root, os.fstat(disk)), "mount_changed")
        require(root.st_uid in (0, os.geteuid()) and not root.st_mode & 0o022, "unsafe_mount_owner")
        entries = {}

        def local(parent, name, directory=False):
            fd = opened(name, guard.DIR if directory else guard.READ, parent)
            require(guard.mount_id(fd) == mid, "nested_mount")
            guard.owned(fd, directory)
            entries[fd] = stamp(fd)
            return fd

        base = local(current, "ghost", True)
        require(os.path.samestat(os.fstat(base), os.fstat(original_base)), "base_changed")
        layout = set(os.listdir(base))
        require(guard.PENDING not in layout, "reconciliation_required")
        require(layout == {"volume-id", "work"}, "unexpected_layout")
        identity = local(base, "volume-id")
        require(os.read(identity, 34) == (args.volume_id + "\n").encode("ascii"), "wrong_volume")
        work = local(base, "work", True)
        names = set(os.listdir(work))
        if args.mode == "initial":
            require(not names, "initial_state_exists")
        else:
            require(args.mode == "restore" and names == guard.STATE, "restore_inventory")
            for name in sorted(names):
                fd = local(work, name)
                if name in ("record.bin", "journal.tsv"):
                    require(os.fstat(fd).st_size > 0, "empty_state")
        free = os.fstatvfs(work)
        require(not free.f_flag & os.ST_RDONLY, "read_only")
        require(free.f_bavail * free.f_frsize >= args.min_free_bytes, "free_space")
        require(free.f_favail > 0, "free_inodes")
        require(all(stamp(fd) == before for fd, before in entries.items()), "state_changed")
        locked(disk)
        return mid, root.st_uid, root.st_gid, root.st_mode, tuple(entries.values())


def notifier(args):
    addr = os.environ.get("NOTIFY_SOCKET")
    watchdog = os.environ.get("WATCHDOG_USEC")
    pid = os.environ.get("WATCHDOG_PID")
    require(not args.require_notify or (addr and watchdog), "notify_configuration")
    if not addr:
        require(addr is None and watchdog is None and pid is None, "notify_configuration")
        return lambda payload: None
    require(len(addr) > 1 and addr[0] in "/@", "notify_configuration")
    if addr.startswith("@"):
        addr = "\0" + addr[1:]
    require(pid is None or (watchdog and pid == str(os.getpid())), "notify_configuration")
    if watchdog is not None:
        require(re.fullmatch(r"[1-9][0-9]{0,18}", watchdog)
                and int(watchdog) >= args.interval * 3_000_000, "watchdog_period")

    def notify(payload):
        if payload == b"WATCHDOG=1" and watchdog is None:
            return
        with socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM) as sock:
            sock.settimeout(1)
            require(sock.sendto(payload, addr) == len(payload), "notify_failed")

    return notify


def now():
    return time.clock_gettime(time.CLOCK_BOOTTIME)


def report(result):
    print(json.dumps({"result": result, "worker_started": False, "release": "BLOCKED"}), flush=True)


def supervise(args, stop):
    require(1 <= args.interval <= 60, "interval")
    notify = notifier(args)
    # _checked holds the guard's exclusive lock while yielding both descriptors.
    # This rehearsal performs the initial probe but never enters reserve_writer,
    # whose durable restart barrier belongs exclusively to a real writer.
    with guard._checked(args.mount, args.volume_id, args.min_free_bytes, args.mode) as (disk, base):
        baseline = None
        last = now()
        while not stop.is_set():
            sample = inspect(args, disk, base)
            checked = now()
            require(0 <= checked - last < 3 * args.interval, "stale_check")
            if stop.is_set():
                break
            if baseline is None:
                baseline = sample
                notify(b"READY=1\nSTATUS=Offline storage checks active. Settlement blocked.")
                report("storage_monitor_ready")
            else:
                require(sample == baseline, "state_changed")
                notify(b"WATCHDOG=1")
            last = checked
            stop.wait(args.interval)
        notify(b"STOPPING=1")


class Termination:
    """Consume SIGTERM/INT synchronously, including while sleeping between checks."""
    signals = {signal.SIGTERM, signal.SIGINT}

    def __init__(self):
        signal.pthread_sigmask(signal.SIG_BLOCK, self.signals)
        self.done = False

    def wait(self, seconds):
        self.done = self.done or signal.sigtimedwait(self.signals, seconds) is not None

    def is_set(self):
        self.wait(0)
        return self.done


class Options(argparse.ArgumentParser):
    def error(self, message):
        raise guard.Hold("configuration")


def main():
    parser = Options(description=__doc__, allow_abbrev=False)
    parser.add_argument("--mount", required=True)
    parser.add_argument("--volume-id", required=True)
    parser.add_argument("--min-free-bytes", type=int, required=True)
    parser.add_argument("--mode", choices=["initial", "restore"], required=True)
    parser.add_argument("--interval", type=int, default=10)
    parser.add_argument("--require-notify", action="store_true")
    os.umask(0o077)
    try:
        supervise(parser.parse_args(), Termination())
    except guard.Hold as exc:
        report(str(exc))
        return 2
    except (OSError, ValueError, IndexError, OverflowError):
        report("storage_monitor_failed")
        return 2
    report("storage_monitor_stopped")
    return 0


if __name__ == "__main__":
    sys.exit(main())
