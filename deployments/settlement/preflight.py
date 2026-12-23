"""Render preflight for a separate, disposable disk. No settlement entry point."""
from contextlib import contextmanager
import ctypes
import errno
import fcntl
import hashlib
import json
import os
from pathlib import Path
import secrets
import signal
import stat
import sys
import threading
import time

HERE = Path(__file__).resolve().parent
OPS = HERE.parents[1] / "ops/settlement"
sys.path[:0] = [str(HERE), str(OPS), str(OPS / "runtime")]
import host_check
import guard
import observer
import qualify_volume

MOUNT = Path("/var/data/ghost-test")
MIN_FREE = 256 * 1024**2
INTERVAL = 300
# Only this disposable staging service participates. The identifier selects
# the experiment, it is not an authentication mechanism or a production ID.
STAGING_SERVICE = "d8472a827820e97c35ce3ce60a9376a55fc4568e35db6d4074e2d563e2530ba6"
MARKER = ".ghost-synthetic-v1"
# Disposable service receipt recorded at 2026-12-19T18:27:28Z on f546d38.
EXPECTED_RECEIPT = "1f42a314d4cc8e7e03d6d03bbc52a531cd765e866a797165755c4deb64e5ec4d"
CHECKPOINT = ".ghost-synthetic-ledger-v1"
# Synthetic checkpoint created at 2026-12-19T20:12:18Z on e2ffc47.
EXPECTED_CHECKPOINT = "742ca21b7c18340f4046f66076e0bfaf9b3439d8495145952d2b5ba04f089591"
REASONS = frozenset({
    "mount_identity", "dedicated_mount_required", "unsupported_mount", "system_mount",
    "unsafe_mount_owner", "unexpected_files", "insufficient_capacity", "mount_changed",
    "unprivileged_mount_required", "short_write", "readback", "no_arguments_allowed",
    "managed_layout_mismatch", "unsafe_scratch", "lock_not_exclusive",
    "staging_receipt", "missing_marker", "invalid_marker", "child_check_failed",
    "invalid_checkpoint", "missing_checkpoint", "checkpoint_receipt", "checkpoint_publish",
    "restore_check", "anonymous_archive", "archive_readback", "restore_mismatch", "restore_hold",
    "restore_count", "restore_layout", "restore_hash", "delivery_hold", "limits_hold", "lock_lost",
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


def loopback_check(parent):
    """Rehearse the managed storage protocol without contacting a remote service."""
    from render_lab import service
    result = service.scratch(parent)
    restore, signer = result['recovery'], result['signer']
    guard.require(result['proofs_requested'] == 0 and result['local_transport'] is True
                  and restore['resumed'] and restore['generation'] == 2
                  and restore['encrypted_files_verified'] == 7 and restore['rollback_rejected']
                  and restore['changed_archive_rejected'] and signer['resumed']
                  and signer['reservations'] == 1 and signer['retry_verified']
                  and signer['duplicate_rejected'] and signer['policy_rejected'], "restore_check")
    return dict(passed=True, transport="encrypted_loopback", synthetic=True, generations=2,
                files_restored=7, rollback_rejected=True, duplicate_rejected=True,
                retry_verified=True, remote_services=False, proofs_requested=0)


def managed_scratch(disk, mid, report=None):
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
        if report is not None:
            parent = MOUNT / name
            guard.require(os.path.samestat(info, parent.lstat()), "unsafe_scratch")
            try:
                report["render_lab"] = loopback_check(parent)
            except Exception:
                # This is an additional capability measurement. The original
                # mount and continuity checks must still run after the probe.
                report["render_lab"] = dict(passed=False, remote_services=False)
        guard.require(not os.listdir(child) and
                      os.path.samestat(info, os.stat(name, dir_fd=disk, follow_symlinks=False)), "unsafe_scratch")
        os.rmdir(name, dir_fd=disk)
        os.fsync(disk)
    finally:
        os.close(child)


def selected():
    return hashlib.sha256(os.fsencode(os.environ.get("RENDER_SERVICE_ID", ""))).hexdigest() == STAGING_SERVICE


def readback(disk, mid, expected=None, *, enroll=False):
    """Keep 64 random test bytes. Never replace, reset, or use them as worker state."""
    created = MARKER not in os.listdir(disk)
    if created:
        guard.require(enroll and expected is None, "missing_marker")
        os.mkdir(MARKER, 0o700, dir_fd=disk)
        os.fsync(disk)
    scratch = os.open(MARKER, guard.DIR, dir_fd=disk)
    try:
        info = os.fstat(scratch)
        guard.require(info.st_uid == os.geteuid() and stat.S_IMODE(info.st_mode) in (0o700, 0o2700)
                      and guard.mount_id(scratch) == mid, "invalid_marker")
        if created:
            nonce = secrets.token_bytes(32)
            data = nonce + hashlib.sha256(b"ghost-synthetic-v1" + nonce).digest()
            # Child must contend for the held lock, sync, publish without replacement and exit.
            qualify_volume.child(disk, scratch, data)
            expected = hashlib.sha256(data).hexdigest()
        guard.require(os.listdir(scratch) == ["published"], "invalid_marker")
        fd = os.open("published", guard.READ, dir_fd=scratch)
        try:
            record = guard.owned(fd, False)
            guard.require(record.st_size == 64 and guard.mount_id(fd) == mid, "invalid_marker")
            value = os.read(fd, 65)
            guard.require(len(value) == 64 and value[32:] == hashlib.sha256(b"ghost-synthetic-v1" + value[:32]).digest()
                          and os.path.samestat(record, os.stat("published", dir_fd=scratch, follow_symlinks=False))
                          and os.path.samestat(info, os.stat(MARKER, dir_fd=disk, follow_symlinks=False)),
                          "invalid_marker")
            receipt = hashlib.sha256(value).hexdigest()
            guard.require(expected is None or receipt == expected, "staging_receipt")
            return receipt, created
        finally:
            os.close(fd)
    finally:
        os.close(scratch)


def fixture(marker, nonce):
    """Disposable recovery fixture. No worker formats, keys or real transactions."""
    ident = nonce.hex()
    payload = f"synthetic|{marker}|{ident}|halted".encode("ascii")
    return {
        "genesis": nonce,
        "record.bin": len(payload).to_bytes(4, "little") + payload + hashlib.sha256(payload).digest(),
        "journal.tsv": f"1\t{ident}\tpending\n2\t{ident}\treconciled\n".encode("ascii"),
        "claims.txt": f"{ident} synthetic-claim-consumed\n".encode("ascii"),
        "addresses.txt": b"synthetic-source\nsynthetic-sink\n",
        "delivery.json": json.dumps({"synthetic": ident, "retry": False}).encode("ascii"),
        "limits.json": b'{"halted":true,"max_orders":0}',
    }


def inventory(files):
    rows = sorted((name, hashlib.sha256(data).hexdigest()) for name, data in files.items())
    return hashlib.sha256(json.dumps(rows, separators=(",", ":")).encode("ascii")).hexdigest()


@contextmanager
def checkpoint_directory(disk, mid, name):
    directory = os.open(name, guard.DIR, dir_fd=disk)
    try:
        info = os.fstat(directory)
        guard.require(info.st_uid == os.geteuid() and stat.S_IMODE(info.st_mode) in (0o700, 0o2700)
                      and guard.mount_id(directory) == mid, "invalid_checkpoint")
        yield directory
        guard.require(os.path.samestat(info, os.stat(CHECKPOINT, dir_fd=disk, follow_symlinks=False)),
                      "invalid_checkpoint")
    finally:
        os.close(directory)


def publish(disk, mid, files):
    # Keep incomplete generations for inspection. Never overwrite another entry.
    name = ".staging-" + secrets.token_hex(24)
    os.mkdir(name, 0o700, dir_fd=disk)
    os.fsync(disk)
    with checkpoint_directory(disk, mid, name) as directory:
        guard.require(not os.listdir(directory), "invalid_checkpoint")
        for entry, data in files.items():
            guard.write_synced(directory, entry, data)
        guard.require(os.path.samestat(os.fstat(directory), os.stat(name, dir_fd=disk, follow_symlinks=False)),
                      "invalid_checkpoint")
        rename = getattr(ctypes.CDLL(None), "renameat2", None)
        guard.require(rename is not None, "checkpoint_publish")
        rename.argtypes = [ctypes.c_int, ctypes.c_char_p, ctypes.c_int, ctypes.c_char_p, ctypes.c_uint]
        rename.restype = ctypes.c_int
        guard.require(rename(disk, os.fsencode(name), disk, os.fsencode(CHECKPOINT), 1) == 0,
                      "checkpoint_publish")  # RENAME_NOREPLACE
        os.fsync(disk)


def read_entry(directory, mid, name, size):
    fd = os.open(name, guard.READ, dir_fd=directory)
    try:
        info = guard.owned(fd, False)
        guard.require(info.st_size == size and guard.mount_id(fd) == mid, "invalid_checkpoint")
        data = os.read(fd, size + 1)
        guard.require(len(data) == size and
                      os.path.samestat(info, os.stat(name, dir_fd=directory, follow_symlinks=False)),
                      "invalid_checkpoint")
        return data
    finally:
        os.close(fd)


def checkpoint(disk, mid, marker, expected, *, enroll=False):
    created = CHECKPOINT not in os.listdir(disk)
    if created:
        guard.require(enroll and expected is None, "missing_checkpoint")
        files = fixture(marker, secrets.token_bytes(32))
        expected = inventory(files)
        publish(disk, mid, files)
    with checkpoint_directory(disk, mid, CHECKPOINT) as directory:
        entries = set(os.listdir(directory))
        guard.require("genesis" in entries, "invalid_checkpoint")
        files = fixture(marker, read_entry(directory, mid, "genesis", 32))
        guard.require(entries == files.keys(), "invalid_checkpoint")
        for name, data in files.items():
            guard.require(read_entry(directory, mid, name, len(data)) == data, "invalid_checkpoint")
        guard.require(set(os.listdir(directory)) == entries, "invalid_checkpoint")
        digest = inventory(files)
        guard.require(expected is None or digest == expected, "checkpoint_receipt")
    return digest, created, len(files)


def validate(fd, mount, continuity=False):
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
    allowed = {"lost+found"}
    if continuity and kind == "managed_subdirectory":
        allowed.add(MARKER)
        if EXPECTED_RECEIPT is not None:
            allowed.add(CHECKPOINT)
    guard.require(set(os.listdir(fd)) <= allowed, "unexpected_files")
    fs = os.fstatvfs(fd)
    guard.require(not fs.f_flag & os.ST_RDONLY and fs.f_favail > 0
                  and fs.f_frsize * fs.f_bavail >= MIN_FREE, "insufficient_capacity")
    return mid, kind


def encrypted_check(disk, digest):
    """Run once per process on a reopened, pinned fixture, under the volume lock."""
    import managed_restore
    result = managed_restore.exercise(disk, digest)
    expected = dict(encrypted_restore_checked=True, encrypted_files_verified=7,
                    changed_archive_rejected=True, quarantine_verified=True)
    guard.require(result == expected and all(type(result[k]) is type(v) for k, v in expected.items()),
                  "restore_check")
    return expected


@contextmanager
def volume(mount, evidence=None):
    guard.require(os.geteuid() and mount.is_absolute() and mount.resolve(strict=True) == mount,
                  "unprivileged_mount_required")
    disk = os.open(mount, guard.DIR)
    try:
        # Keep the lock across observations. Never create or reset a worker identity.
        fcntl.flock(disk, fcntl.LOCK_EX | fcntl.LOCK_NB)
        continuity = evidence is not None and selected() and mount == MOUNT
        mid, kind = validate(disk, mount, continuity)
        receipt = None
        digest = None
        if continuity:
            guard.require(kind == "managed_subdirectory", "managed_layout_mismatch")
            receipt, created = readback(disk, mid, EXPECTED_RECEIPT, enroll=True)
            evidence.update(marker_sha256=receipt, marker_origin="created" if created else "reopened",
                            receipt_pinned=EXPECTED_RECEIPT is not None)
            if EXPECTED_RECEIPT is not None:
                digest, created, count = checkpoint(disk, mid, receipt, EXPECTED_CHECKPOINT, enroll=True)
                evidence.update(checkpoint_sha256=digest, checkpoint_files=count,
                                checkpoint_origin="created" if created else "reopened",
                                checkpoint_pinned=EXPECTED_CHECKPOINT is not None)
                if EXPECTED_CHECKPOINT is not None and not created:
                    evidence["recovery"] = encrypted_check(disk, digest)
                    # Verify both original pins and the directory allowlist again
                    # in probe() before any result is emitted.

        def probe():
            fd = os.open(mount, guard.DIR)
            try:
                guard.require(os.path.samestat(os.fstat(fd), os.fstat(disk))
                              and validate(fd, mount, continuity) == (mid, kind), "mount_changed")
                try:
                    fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
                except BlockingIOError:
                    pass
                else:
                    raise guard.Hold("lock_not_exclusive")
                if kind == "managed_subdirectory":
                    lab = (continuity and digest and "recovery" in evidence
                           and "render_lab" not in evidence)
                    managed_scratch(disk, mid, evidence if lab else None)
                else:
                    guard.probe(disk)
                if receipt:
                    readback(fd, mid, receipt)
                if digest:
                    checkpoint(fd, mid, receipt, digest)
                guard.require(validate(disk, mount, continuity) == (mid, kind), "mount_changed")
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
    evidence = {}
    with volume(mount, evidence) as probe:
        while not stop.is_set():
            kind = probe()
            host = host_check.inspect(mount)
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
                 managed_io_passed=managed, dedicated_guard="rejected" if managed else "passed",
                 host=host, **evidence)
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
