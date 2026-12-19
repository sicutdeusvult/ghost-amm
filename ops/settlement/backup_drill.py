#!/usr/bin/env python3
"""Exercise encrypted recovery after detaching two blank synthetic test filesystems."""
from contextlib import contextmanager, ExitStack
from dataclasses import replace
import fcntl
import json
import os
from pathlib import Path
import resource
import stat
import sys
from types import SimpleNamespace

sys.path.insert(0, str(Path(__file__).resolve().parent))
import guard
from guard import require
import host_volume
import qualify_volume
import restore_drill as backup
import storage_monitor as monitor

DRILL = ".ghost-backup-v1"
FOLDERS = ("delivery", "store", "limits")


def check(volume, expected):
    """Check the lock, configured paths, identity, free space and exact drill layout."""
    disk, base, work, local = volume.disk, volume.base, volume.work, volume.local
    monitor.locked(disk)
    with host_volume.directory(volume.mount) as reopened:
        require(guard.verify_mount(volume.mount, reopened) == guard.mount_id(disk)
                and os.path.samestat(os.fstat(disk), os.fstat(reopened)), "mount_changed")
    require(set(os.listdir(disk)) <= {"ghost", "lost+found"}, "unexpected_volume_entries")
    if "lost+found" in os.listdir(disk):
        info = os.stat("lost+found", dir_fd=disk, follow_symlinks=False)
        require(stat.S_ISDIR(info.st_mode) and info.st_uid in (0, os.geteuid())
                and not info.st_mode & 0o022 and info.st_dev == os.fstat(disk).st_dev,
                "unexpected_volume_entries")
    require(os.path.samestat(os.fstat(local(disk, "ghost", directory=True)), os.fstat(base))
            and set(os.listdir(base)) == {"volume-id", "work"}
            and os.read(local(base, "volume-id"), 34) == (volume.volume_id + "\n").encode("ascii")
            and os.path.samestat(os.fstat(local(base, "work", directory=True)), os.fstat(work)),
            "layout_changed")
    free = os.fstatvfs(work)
    require(not free.f_flag & os.ST_RDONLY and free.f_favail > 0 and
            free.f_bavail * free.f_frsize >= volume.min_free_bytes, "capacity")
    require(os.listdir(work) == [DRILL], "unexpected_work")
    root = local(work, DRILL, directory=True)
    require(set(os.listdir(root)) == expected, "drill_layout")
    return root


@contextmanager
def locked(mount, volume_id, minimum, initial):
    with guard._volume(mount, volume_id) as (disk, base, local):
        work = local(base, "work", directory=True)
        volume = SimpleNamespace(mount=mount, volume_id=volume_id, disk=disk, base=base,
                                 local=local, work=work, min_free_bytes=minimum,
                                 mode="initial", root=mount / "ghost" / "work" / DRILL,
                                 serial=host_volume.mount_serial(disk))
        if initial:
            qualify_volume.inspect(volume, disk, base, work)
        # Reopen the directory with a distinct file description, as a second writer would.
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
        yield volume
        for fd in (work, base, disk):
            os.fsync(fd)
        monitor.locked(disk)


def separate(left, right):
    require(os.fstat(left.disk).st_dev != os.fstat(right.disk).st_dev, "same_device")


def check_detached(source):
    # The source mount point must now be an empty directory on its parent mount.
    with host_volume.directory(source) as root:
        parent = os.open("..", guard.DIR, dir_fd=root)
        try:
            require(guard.mount_id(root) == guard.mount_id(parent) and not os.listdir(root),
                    "source_not_detached")
        finally:
            os.close(parent)


def read_archive(volume, expected, pin):
    root = check(volume, expected)
    with backup._directory(root, "vault") as vault:
        require(os.listdir(vault) == [backup.ARCHIVE], "vault_layout")
        blob = backup._read(vault, backup.ARCHIVE, backup.MAX_BYTES + backup.NONCE + backup.TAG)
        require(backup.digest(blob) == pin, "archive_changed")
        return blob


def prepare(args, key):
    with locked(args.source, args.source_id, args.min_free_bytes, True) as source, \
            locked(args.target, args.target_id, args.min_free_bytes, True) as target:
        separate(source, target)
        for volume in (source, target):
            guard.probe(volume.work)
            qualify_volume.inspect(volume, volume.disk, volume.base, volume.work)
            os.mkdir(DRILL, mode=0o700, dir_fd=volume.work)
            os.fsync(volume.work)
            check(volume, set())
        binding = backup.digest((args.source_id + "/" + args.target_id).encode("ascii"))
        checkpoint = replace(backup.fixture(source.root), volume=binding)
        pin = backup.seal(source.root, key, checkpoint)
        blob = read_archive(source, {"source", "vault"}, pin)
        with backup._directory(check(target, set()), "vault", create=True) as vault:
            guard.write_synced(vault, ".copying", blob)
            require(backup._read(vault, ".copying", len(blob)) == blob, "copy_readback")
            backup._publish(vault, b".copying", backup.ARCHIVE.encode("ascii"))
        require(read_archive(target, {"vault"}, pin) == blob, "archive_readback")
        return checkpoint, pin, target.serial


def verify_quarantine(target, checkpoint, pin):
    """Reopen the published files. The on-disk manifest cannot select any paths."""
    root = check(target, {"vault", "quarantine"})
    with backup._directory(root, "quarantine") as quarantine, ExitStack() as stack:
        require(set(os.listdir(quarantine)) == {*FOLDERS, guard.PENDING}
                and backup._read(quarantine, guard.PENDING, 128) == guard.BARRIER, "recovery_barrier")
        folders = {f: stack.enter_context(backup._directory(quarantine, f)) for f in FOLDERS}
        pending = stack.enter_context(backup._directory(folders["delivery"], "pending.json"))
        require(not os.listdir(pending), "pending_barrier")
        expected = {f: set() for f in FOLDERS}
        expected["delivery"].add("pending.json")
        for folder, name, digest in checkpoint.inventory():
            expected[folder].add(name)
            data = backup._read(folders[folder], name, backup.MAX_BYTES)
            require(backup.digest(data) == digest, "restored_file_changed")
        for folder, fd in folders.items():
            require(set(os.listdir(fd)) == expected[folder], "recovery_inventory")
    read_archive(target, {"vault", "quarantine"}, pin)


def run(args, wait):
    require(type(args.min_free_bytes) is int and args.min_free_bytes > 0
            and args.source_id != args.target_id and args.source != args.target
            and args.source not in args.target.parents and args.target not in args.source.parents,
            "configuration")
    # Keep the one-use synthetic key and the trusted checkpoint only in this process.
    key = backup.AESGCM.generate_key(bit_length=256)
    checkpoint, pin, previous = prepare(args, key)
    wait()
    check_detached(args.source)
    with locked(args.target, args.target_id, args.min_free_bytes, False) as target:
        require(target.serial != previous, "target_not_remounted")
        read_archive(target, {"vault"}, pin)
        backup.restore(target.root, key, checkpoint, pin)
        verify_quarantine(target, checkpoint, pin)
        check_detached(args.source)
    return dict(result="recovery_verified", source_mount_empty=True, target_mount_changed=True,
                archive_sha256=pin, encrypted_restore_checked=True, worker_files_matched=len(guard.STATE),
                all_files_matched=sum(1 for _ in checkpoint.inventory()), quarantined=True)


def emit(**fields):
    print(json.dumps(dict(**fields, synthetic=True, production_storage_qualified=False,
                          worker_started=False, release_authorized=False, release="BLOCKED")), flush=True)


def wait_for_reattach():
    emit(result="awaiting_detach", action="Detach both volumes, reattach only the target and enter recover.")
    require(sys.stdin.buffer.readline(9) == b"recover\n", "recovery_cancelled")


def main():
    parser = monitor.Options(description=__doc__, allow_abbrev=False)
    for role in ("source", "target"):
        parser.add_argument("--" + role, required=True, type=Path)
        parser.add_argument("--" + role + "-id", required=True)
    parser.add_argument("--min-free-bytes", type=int, required=True)
    os.umask(0o077)
    try:
        resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
        result = run(parser.parse_args(), wait_for_reattach)
    except guard.Hold as exc:
        emit(result=str(exc))
        return 2
    except (OSError, ValueError, IndexError, TypeError, OverflowError):
        emit(result="backup_drill_failed")
        return 2
    emit(**result)
    return 0


if __name__ == "__main__":
    sys.exit(main())
