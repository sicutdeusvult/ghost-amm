#!/usr/bin/env python3
"""Verify one synthetic record across a host boot change or same-boot remount."""
from contextlib import contextmanager
import ctypes
import hashlib
import json
import os
from pathlib import Path
import re
import secrets
import stat
import struct
import subprocess
import sys
import uuid

sys.path.insert(0, str(Path(__file__).resolve().parent))
import guard
from guard import require
import qualify_volume
import storage_monitor as monitor


PREFIX = b"GHOST-VOL-CHECK\x00"
HEX = r"[0-9a-f]{64}"


def digest(raw):
    return hashlib.sha256(raw).hexdigest()


def boot():
    raw = Path("/proc/sys/kernel/random/boot_id").read_text("ascii").strip()
    value = uuid.UUID(raw)
    require(str(value) == raw and value.int != 0, "missing_boot_id")
    return digest(value.bytes)


def mount_serial(fd):
    # Linux 6.8+ UAPI, linux/stat.h. Ordinary /proc mount IDs can be reused.
    statx = getattr(ctypes.CDLL(None), "statx", None)
    require(statx is not None, "unique_mount_id_unavailable")
    statx.argtypes = [ctypes.c_int, ctypes.c_char_p, ctypes.c_int, ctypes.c_uint, ctypes.c_void_p]
    statx.restype = ctypes.c_int
    buf = ctypes.create_string_buffer(256)
    empty_path, unique = 0x1000, 0x4000
    require(statx(fd, b"", empty_path, unique, buf) == 0
            and struct.unpack_from("=I", buf)[0] & unique, "unique_mount_id_unavailable")
    number, = struct.unpack_from("=Q", buf, 0x90)
    require(number > 0, "unique_mount_id_unavailable")
    return str(number)


@contextmanager
def directory(path):
    """Open an absolute path one component at a time without following links."""
    require(path.is_absolute() and ".." not in path.parts and path != Path("/"), "invalid_path")
    fd = os.open("/", guard.DIR)
    try:
        for part in path.parts[1:]:
            next_fd = os.open(part, guard.DIR, dir_fd=fd)
            os.close(fd)
            fd = next_fd
        yield fd
    finally:
        os.close(fd)


def separate(disk, parent):
    require(os.fstat(parent).st_dev != os.fstat(disk).st_dev, "receipt_on_test_volume")


def read_receipt(parent, name):
    fd = os.open(name, guard.READ, dir_fd=parent)
    try:
        info = guard.owned(fd, False)
        require(guard.mount_id(fd) == guard.mount_id(parent) and info.st_size <= 256, "receipt_layout")
        raw = os.read(fd, 257)
        require(len(raw) == info.st_size, "receipt_read")
        return raw
    finally:
        os.close(fd)


def target_hash(args):
    fields = [args.volume_id, str(args.mount), args.min_free_bytes, args.expect]
    return digest(json.dumps(fields, separators=(",", ":")).encode("ascii"))


def make_receipt(args, disk, marker):
    target = target_hash(args)
    serial = mount_serial(disk) if args.expect == "remount" else "-"
    return f"GHOST-VOLUME-1\n{target}\n{boot()}\n{serial}\n{marker}\n".encode("ascii")


def verify_receipt(args, disk, raw):
    require(digest(raw) == args.receipt_sha256, "receipt_digest")
    magic, target, previous, serial, marker, end = raw.decode("ascii").split("\n")
    require(magic == "GHOST-VOLUME-1" and not end and re.fullmatch(HEX, previous)
            and re.fullmatch(HEX, marker), "receipt_format")
    require(target == target_hash(args), "different_target")
    current_boot = boot()
    if args.expect == "boot-change":
        require(serial == "-" and previous != current_boot, "boot_unchanged")
    else:
        require(previous == current_boot, "unexpected_boot_change")
        require(re.fullmatch(r"[1-9][0-9]{0,19}", serial) and serial != mount_serial(disk), "mount_unchanged")
    return marker


def read_marker(args, disk, base, work, local, marker):
    """Recheck the live mount, private directories and entire drill inventory."""
    monitor.locked(disk)
    with directory(Path(args.mount)) as current:
        require(guard.verify_mount(Path(args.mount), current) == guard.mount_id(disk) and
                os.path.samestat(os.fstat(current), os.fstat(disk)), "mount_changed")
    require(set(os.listdir(disk)) <= {"ghost", "lost+found"} and
            os.path.samestat(os.fstat(local(disk, "ghost", directory=True)), os.fstat(base)),
            "unexpected_volume_entries")
    if "lost+found" in os.listdir(disk):
        info = os.stat("lost+found", dir_fd=disk, follow_symlinks=False)
        require(stat.S_ISDIR(info.st_mode) and info.st_uid in (0, os.geteuid()) and
                not info.st_mode & 0o022 and info.st_dev == os.fstat(disk).st_dev, "unexpected_volume_entries")
    require(set(os.listdir(base)) == {"volume-id", "work"} and
            os.path.samestat(os.fstat(local(base, "work", directory=True)), os.fstat(work)) and
            os.read(local(base, "volume-id"), 34) == (args.volume_id + "\n").encode("ascii"), "layout_changed")
    free = os.fstatvfs(work)
    require(not free.f_flag & os.ST_RDONLY and free.f_favail > 0 and
            free.f_bavail * free.f_frsize >= args.min_free_bytes, "capacity")
    name = ".host-volume-" + marker
    require(os.listdir(work) == [name], "unexpected_work")
    scratch = local(work, name, directory=True)
    require(os.listdir(scratch) == ["published"], "unexpected_drill_files")
    file = local(scratch, "published")
    data = os.read(file, 65)
    require(len(data) == 64 and data.startswith(PREFIX) and digest(data) == marker, "marker_mismatch")
    require(os.path.samestat(os.fstat(file), os.stat("published", dir_fd=scratch, follow_symlinks=False))
            and os.path.samestat(os.fstat(scratch), os.stat(name, dir_fd=work, follow_symlinks=False)),
            "marker_changed")
    return name, scratch


def run(args):
    require(args.mode == "initial" and type(args.min_free_bytes) is int and args.min_free_bytes > 0
            and args.action in ("prepare", "verify") and args.expect in ("boot-change", "remount")
            and ((args.action == "prepare" and args.receipt_sha256 is None) or
                 (args.action == "verify" and re.fullmatch(HEX, args.receipt_sha256 or ""))), "configuration")
    receipt = Path(args.receipt)
    require(receipt.name not in ("", ".", ".."), "receipt_path")
    with guard._volume(args.mount, args.volume_id) as (disk, base, local), directory(receipt.parent) as parent:
        guard.owned(parent, True)
        separate(disk, parent)
        work = local(base, "work", directory=True)
        if args.action == "prepare":
            qualify_volume.inspect(args, disk, base, work)
            require(receipt.name not in os.listdir(parent), "receipt_exists")
            payload = PREFIX + secrets.token_bytes(64 - len(PREFIX))
            marker = digest(payload)
            raw = make_receipt(args, disk, marker)
            name = ".host-volume-" + marker
            os.mkdir(name, 0o700, dir_fd=work)
            os.fsync(work)
            scratch = local(work, name, directory=True)
            qualify_volume.child(disk, scratch, payload)
            for fd in (work, base, disk):
                os.fsync(fd)
            read_marker(args, disk, base, work, local, marker)
            guard.write_synced(parent, receipt.name, raw)
            require(read_receipt(parent, receipt.name) == raw, "receipt_read")
            return dict(result="prepared", receipt_sha256=digest(raw))

        marker = verify_receipt(args, disk, read_receipt(parent, receipt.name))
        name, scratch = read_marker(args, disk, base, work, local, marker)
        # Only the exact synthetic marker in its exclusive directory is removed.
        # Keep the independent receipt. Any incomplete cleanup remains a hold.
        os.unlink("published", dir_fd=scratch)
        os.fsync(scratch)
        require(os.path.samestat(os.fstat(scratch), os.stat(name, dir_fd=work, follow_symlinks=False)),
                "marker_changed")
        os.rmdir(name, dir_fd=work)
        for fd in (work, base, disk):
            os.fsync(fd)
        qualify_volume.inspect(args, disk, base, work)
        changed = args.expect == "boot-change"
        return dict(result="boot_change_readback_passed" if changed else "same_boot_remount_readback_passed",
                    boot_changed=changed, receipt_sha256=args.receipt_sha256)


def main():
    parser = monitor.Options(description=__doc__, allow_abbrev=False)
    parser.add_argument("action", choices=["prepare", "verify"])
    parser.add_argument("--mount", required=True)
    parser.add_argument("--volume-id", required=True)
    parser.add_argument("--min-free-bytes", type=int, required=True)
    parser.add_argument("--receipt", required=True)
    parser.add_argument("--receipt-sha256")
    parser.add_argument("--expect", choices=["boot-change", "remount"], default="boot-change")
    parser.set_defaults(mode="initial")
    os.umask(0o077)
    try:
        fields = run(parser.parse_args())
    except guard.Hold as exc:
        fields = dict(result=str(exc))
    except (OSError, ValueError, IndexError, OverflowError, subprocess.SubprocessError):
        fields = dict(result="host_drill_failed")
    print(json.dumps(dict(**fields, synthetic=True, production_storage_qualified=False,
                          worker_started=False, release_authorized=False, release="BLOCKED")))
    return 0 if "receipt_sha256" in fields else 2


if __name__ == "__main__":
    sys.exit(main())
