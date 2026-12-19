#!/usr/bin/env python3
"""Create only the private Ghost layout on a blank, already mounted Linux volume."""
from argparse import Namespace
from contextlib import contextmanager
import fcntl
import json
import os
from pathlib import Path
import re
import stat
import sys
from typing import NamedTuple

sys.path.insert(0, str(Path(__file__).resolve().parent))
import guard
from guard import require
import host_volume
import qualify_volume
import storage_monitor as monitor


def device_number(path):
    # No opening or reading a raw device. Inventory must pin its canonical node.
    require(Path("/dev") in path.parents and ".." not in path.parts, "device_path")
    with host_volume.directory(path.parent) as parent:
        info = os.stat(path.name, dir_fd=parent, follow_symlinks=False)
        require(stat.S_ISBLK(info.st_mode), "block_device_required")
        return info.st_rdev


def check_disk(args, disk, expected):
    monitor.locked(disk)
    info = guard.owned(disk, True)
    with host_volume.directory(args.mount) as current:
        require(guard.verify_mount(args.mount, current) == guard.mount_id(disk)
                and os.path.samestat(info, os.fstat(current)), "mount_changed")
    require(info.st_dev == expected == device_number(args.expected_device), "wrong_device")
    free = os.fstatvfs(disk)
    require(not free.f_flag & os.ST_RDONLY and free.f_favail > 0
            and free.f_bavail * free.f_frsize >= args.min_free_bytes, "capacity")


def check_contents(disk, mid, initialized=False):
    entries = set(os.listdir(disk))
    expected = {"ghost"} if initialized else set()
    require(entries in (expected, expected | {"lost+found"}), "volume_not_blank")
    if "lost+found" in entries:
        found = os.open("lost+found", guard.DIR, dir_fd=disk)
        try:
            require(guard.mount_id(found) == mid, "nested_mount")
            guard.owned(found, True)
            require(not os.listdir(found), "volume_not_blank")
        finally:
            os.close(found)


@contextmanager
def create_private(parent, name, mid):
    # mkdir is exclusive. Never resume or repair an existing directory.
    os.mkdir(name, 0o700, dir_fd=parent)
    os.fsync(parent)
    fd = os.open(name, guard.DIR, dir_fd=parent)
    try:
        require(guard.mount_id(fd) == mid and not os.listdir(fd), "layout_changed")
        guard.owned(fd, True)
        yield fd
    finally:
        os.close(fd)


class Volume(NamedTuple):
    disk: int
    mid: str
    expected: int

    def check(self, args, *, initialized=False):
        check_disk(args, self.disk, self.expected)
        check_contents(self.disk, self.mid, initialized=initialized)


@contextmanager
def blank_volume(args):
    require(os.geteuid() != 0, "root_forbidden")
    require(re.fullmatch(r"[a-f0-9]{32}", args.volume_id) and args.mode == "initial"
            and type(args.min_free_bytes) is int and args.min_free_bytes > 0, "configuration")
    expected = device_number(args.expected_device)
    with host_volume.directory(args.mount) as disk:
        mid = guard.verify_mount(args.mount, disk)
        try:
            fcntl.flock(disk, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise guard.Hold("writer_active") from None
        volume = Volume(disk, mid, expected)
        volume.check(args)
        yield volume


def initialize(args, disk, mid, expected):
    with create_private(disk, "ghost", mid) as base, create_private(base, "work", mid) as work:
        # The identifier is written last. A partial layout is left for review.
        os.fsync(work)
        check_disk(args, disk, expected)
        guard.write_synced(base, "volume-id", (args.volume_id + "\n").encode("ascii"))
        os.fsync(disk)
        qualify_volume.inspect(args, disk, base, work)
        check_contents(disk, mid, initialized=True)
        check_disk(args, disk, expected)


def prepare(args):
    with blank_volume(args) as volume:
        initialize(args, *volume)


def separate(left, right):
    require(os.fstat(left).st_dev != os.fstat(right).st_dev, "same_device")


def pair(source, target, *, write=False):
    require(type(write) is bool and source.volume_id != target.volume_id
            and source.expected_device != target.expected_device
            and source.mount != target.mount and source.mount not in target.mount.parents
            and target.mount not in source.mount.parents, "configuration")
    # Keep both locks and the original file descriptors through the last check.
    with blank_volume(source) as first, blank_volume(target) as second:
        separate(first.disk, second.disk)
        first.check(source)
        second.check(target)
        if not write:
            return "pair_checked"
        initialize(source, *first)
        second.check(target)
        initialize(target, *second)
        first.check(source, initialized=True)
        return "pair_prepared"


def pair_command(argv):
    parser = monitor.Options(prog="prepare_storage.py pair", allow_abbrev=False,
                             description="Check both blank volumes. Only --prepare writes.")
    for role in ("source", "target"):
        parser.add_argument("--" + role, type=Path, required=True)
        parser.add_argument("--" + role + "-device", type=Path, required=True)
        parser.add_argument("--" + role + "-id", required=True)
    parser.add_argument("--min-free-bytes", type=int, required=True)
    parser.add_argument("--prepare", action="store_true")
    options = parser.parse_args(argv)
    source = Namespace(mount=options.source, expected_device=options.source_device,
                       volume_id=options.source_id, min_free_bytes=options.min_free_bytes,
                       mode="initial")
    target = Namespace(mount=options.target, expected_device=options.target_device,
                       volume_id=options.target_id, min_free_bytes=options.min_free_bytes,
                       mode="initial")
    return pair(source, target, write=options.prepare)


def main():
    parser = monitor.Options(description=__doc__, allow_abbrev=False,
                             epilog="For two blank disks use prepare_storage.py pair --help.")
    parser.add_argument("--mount", type=Path, required=True)
    parser.add_argument("--expected-device", type=Path, required=True)
    parser.add_argument("--volume-id", required=True)
    parser.add_argument("--min-free-bytes", type=int, required=True)
    parser.set_defaults(mode="initial")
    os.umask(0o077)
    try:
        if sys.argv[1:2] == ["pair"]:
            result = pair_command(sys.argv[2:])
        else:
            prepare(parser.parse_args())
            result = "layout_prepared"
    except guard.Hold as exc:
        result = str(exc)
    except (OSError, ValueError, IndexError, TypeError, OverflowError):
        result = "preparation_refused"
    print(json.dumps(dict(result=result, production_storage_qualified=False,
                          release_authorized=False, worker_started=False, release="BLOCKED")))
    return 0 if result in ("layout_prepared", "pair_checked", "pair_prepared") else 2


if __name__ == "__main__":
    sys.exit(main())
