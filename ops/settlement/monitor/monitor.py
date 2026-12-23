#!/usr/bin/env python3
"""Read-only ring monitor. Only "sample" contacts public RPCs. No control channel."""
from contextlib import contextmanager
import fcntl
import hashlib
import json
import os
from pathlib import Path
import stat
import sys
import time

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import observer

ROOT = Path("/run/ghost-observer")
NAME = "result.json"
NEXT = ".result.next"
LIMIT = 4096
MAX_AGE = 360
ERRORS = ("provider_check_failed", "stale_or_clock_skew", "provider_lag",
          "ring_disagreement", "monitor_unavailable")


def require(ok):
    if not ok:
        raise ValueError("invalid monitor state")


def encode(obj):
    return json.dumps(obj, sort_keys=True, separators=(",", ":"), allow_nan=False).encode("ascii")


def validate(report, now, *, profile=observer.pool.V11):
    """Check all allowed fields before anything from disk can reach stdout."""
    require(profile in (observer.pool.SNAPSHOT, observer.pool.V11) and report["profile"] == profile)
    # Historical observations may only be replayed explicitly, in their own slot range.
    low, high = ((observer.ARCHIVE_MIN_SLOT, observer.MIN_SLOT) if profile == observer.pool.SNAPSHOT
                 else (observer.MIN_SLOT, 2**64))
    stamp = report["checked_at"]
    require(type(stamp) is int and 0 <= now - stamp <= MAX_AGE)
    if report["healthy"] is False:
        require(report["error"] in ERRORS)
        expected = observer._report(stamp, {}, error=report["error"], profile=profile)
    else:
        views = report["providers"]
        require(set(views) == set(observer.HOSTS))
        a, b = [views[host] for host in observer.HOSTS]
        for view in (a, b):
            require(set(view) == {"head", "slot", "block_time"}
                    and all(type(v) is int for v in view.values())
                    and low <= view["head"] <= view["slot"] < high
                    and view["slot"] - view["head"] <= observer.MAX_ADVANCE
                    and -observer.MAX_FUTURE <= stamp - view["block_time"] <= observer.MAX_AGE)
        require(abs(a["head"] - b["head"]) <= observer.MAX_SPREAD
                and abs(a["slot"] - b["slot"]) <= observer.MAX_SPREAD
                and abs(a["block_time"] - b["block_time"]) <= 45)
        flags = {name: report[name] for name in ("activated", "paused", "authority_rail")}
        require(all(type(v) is bool for v in flags.values()))
        expected = observer._report(stamp, views, flags, profile=profile)
    # Exact canonical comparison catches extra fields, invalid release decisions,
    # non-boolean equivalents and inconsistent state labels.
    require(encode(report) == encode(expected))
    return expected


def pack(report):
    return encode(dict(report=report, sha256=hashlib.sha256(encode(report)).hexdigest())) + b"\n"


@contextmanager
def directory(write):
    require(os.geteuid() != 0 and ROOT.is_absolute() and ROOT.resolve(strict=True) == ROOT)
    fd = os.open(ROOT, os.O_DIRECTORY | os.O_RDONLY | os.O_NOFOLLOW)
    try:
        info = os.fstat(fd)
        require(info.st_uid == os.geteuid() and stat.S_IMODE(info.st_mode) == 0o700)
        fcntl.flock(fd, fcntl.LOCK_NB | (fcntl.LOCK_EX if write else fcntl.LOCK_SH))
        names = set(os.listdir(fd))
        require(names <= {NAME, NEXT} if write else names == {NAME})
        for name in names:
            check_file(os.stat(name, dir_fd=fd, follow_symlinks=False))
        yield fd
    finally:
        os.close(fd)


def check_file(info):
    require(stat.S_ISREG(info.st_mode) and info.st_uid == os.geteuid()
            and info.st_nlink == 1 and stat.S_IMODE(info.st_mode) == 0o600)


def publish(fd, report):
    raw = pack(report)
    require(len(raw) <= LIMIT)
    flags = os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW
    with os.fdopen(os.open(NEXT, flags, 0o600, dir_fd=fd), "wb") as target:
        check_file(os.fstat(target.fileno()))
        require(target.write(raw) == len(raw))
        target.flush()
        os.fsync(target.fileno())
    os.replace(NEXT, NAME, src_dir_fd=fd, dst_dir_fd=fd)
    try:
        os.fsync(fd)
    except OSError:
        os.unlink(NAME, dir_fd=fd)
        raise


def sample():
    with directory(True) as fd:
        # A timeout, process death or failed write must never preserve a
        # previous healthy sample. Discard any interrupted temporary write.
        for name in os.listdir(fd):
            require(name in (NAME, NEXT))
            os.unlink(name, dir_fd=fd)
        os.fsync(fd)
        report = observer.observe()
        if report["healthy"] is False:
            report = observer._report(report["checked_at"], {}, error=report["error"])
        result = validate(report, int(time.time()))
        publish(fd, result)
        return result


def status():
    with directory(False) as fd:
        flags = os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK
        with os.fdopen(os.open(NAME, flags, dir_fd=fd), "rb") as source:
            info = os.fstat(source.fileno())
            check_file(info)
            raw = source.read(LIMIT + 1)
            require(0 < len(raw) == info.st_size <= LIMIT)
        # Exact envelope equality also rejects duplicate fields and trailing data.
        report = json.loads(raw)["report"]
        require(pack(report) == raw)
        return validate(report, int(time.time()))


def main():
    try:
        if sys.argv[1:] == ["sample"]:
            report = sample()
        elif sys.argv[1:] == ["status"]:
            report = status()
        else:
            raise ValueError("expected sample or status")
    except Exception:
        report = observer._report(int(time.time()), {}, error="monitor_unavailable")
    print(encode(report).decode("ascii"))
    return 0 if report["healthy"] else 2


if __name__ == "__main__":
    sys.exit(main())
