"""Build checks with a simulated mount and real POSIX locks and file operations."""
import contextlib
import io
import json
import os
from pathlib import Path
import sys
import tempfile
import threading
import time
from types import SimpleNamespace
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import preflight as p


class Tick(threading.Event):
    def wait(self, timeout=None):
        self.set()


class Preflight(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.mount = Path(tmp.name).resolve()
        self.addCleanup(patch.stopall)
        self.verify = patch.object(p.guard, "verify_mount", return_value="1").start()
        patch.object(p, "MIN_FREE", 1).start()
        # The real service rejects root. Some image builders run as root.
        patch.object(p.os, "geteuid", return_value=os.geteuid() or 1010).start()
        self.observe = patch.object(p.observer, "observe").start()

    def test_exclusive_and_clean(self):
        with p.volume(self.mount) as probe:
            with self.assertRaises(BlockingIOError), p.volume(self.mount):
                pass
            probe()
            self.assertEqual(list(self.mount.iterdir()), [])
            self.verify.return_value = "2"
            with self.assertRaises(p.guard.Hold):
                probe()

    def test_first_mount_refusals(self):
        with patch.object(p, "MIN_FREE", 2**80), self.assertRaises(p.guard.Hold), p.volume(self.mount):
            pass
        with patch.object(p.os, "geteuid", return_value=0), self.assertRaises(p.guard.Hold), p.volume(self.mount):
            pass
        self.observe.assert_not_called()

    def test_any_previous_state_refuses(self):
        for item in ("ghost", ".probe-interrupted", "record.bin"):
            path = self.mount / item
            path.write_bytes(b"untouched")
            with self.assertRaises(p.guard.Hold):
                p.run(self.mount, Tick())
            self.assertEqual(path.read_bytes(), b"untouched")
            path.unlink()
        self.observe.assert_not_called()

    def test_chain_status_never_releases(self):
        for state, valid, age in [("active",True,0), ("pending",True,0), ("secret",True,0),
                                  ("active",False,0), ("active",True,120)]:
            self.observe.return_value = dict(healthy=valid,state=state,checked_at=int(time.time())-age,
                                             release="BLOCKED",release_authorized=False)
            with contextlib.redirect_stdout(io.StringIO()) as out:
                p.run(self.mount, Tick())
            data = json.loads(out.getvalue())
            self.assertEqual(data["ring"],state if valid and not age and state != "secret" else "unknown")
            self.assertFalse(data["release_authorized"])
            self.assertFalse(data["worker_started"])
            self.assertEqual(data["release"], "BLOCKED")
            self.assertFalse(data["host"]["production_storage_qualified"])
            self.assertNotIn("recovery", data)

    def test_unexpected_recovery_evidence_is_refused(self):
        import managed_restore
        for result in (dict(encrypted_restore_checked=True),
                       dict(encrypted_restore_checked=1, encrypted_files_verified=7,
                            changed_archive_rejected=True, quarantine_verified=True)):
            with patch.object(managed_restore, "exercise", return_value=result), self.assertRaisesRegex(
                    p.guard.Hold, "restore_check"):
                p.encrypted_check(1, "ab"*32)

    @unittest.skipIf(os.geteuid() == 0, "managed rehearsal needs a non-root identity")
    def test_managed_lab_cleanup_and_refusal(self):
        self.mount.chmod(0o2700)
        with patch.object(p, "MOUNT", self.mount):
            disk = os.open(self.mount, p.guard.DIR)
            self.addCleanup(os.close, disk)
            mid = p.guard.mount_id(disk)
            report = {}
            p.managed_scratch(disk, mid, report)
            self.assertTrue(report["render_lab"]["passed"])
            self.assertFalse(report["render_lab"]["remote_services"])
            self.assertEqual(report["render_lab"]["files_restored"], 7)
            self.assertEqual(os.listdir(disk), [])
            with patch.object(p, "loopback_check", side_effect=ValueError("private")):
                p.managed_scratch(disk, mid, report)
            self.assertEqual(report, {"render_lab": dict(passed=False, remote_services=False)})
            self.assertEqual(os.listdir(disk), [])

    def test_failed_probe_prevents_observation(self):
        with patch.object(p.guard, "probe", side_effect=OSError()), self.assertRaises(OSError):
            p.run(self.mount, Tick())
        self.observe.assert_not_called()

    def test_only_fixed_diagnostics(self):
        for exc, reason in [(p.guard.Hold("unsafe_mount_owner"), "unsafe_mount_owner"),
                            (p.guard.Hold("private path"), "check_failed"),
                            (OSError(13, "private path"), "EACCES"),
                            (ValueError("private path"), "check_failed")]:
            with patch.object(p, "run", side_effect=exc), patch.object(p, "MOUNT", self.mount), \
                    patch.object(p.signal, "signal"), patch.object(p.os, "umask"), \
                    patch.object(p.sys, "argv", ["preflight"]), contextlib.redirect_stdout(io.StringIO()) as out:
                self.assertEqual(p.main(), 2)
            self.assertNotIn(str(self.mount), out.getvalue())
            self.assertNotIn("private", out.getvalue())
            row = json.loads(out.getvalue())
            self.assertEqual(row["reason"], reason)
            self.assertFalse(row["disk_probe_passed"] or row["worker_started"] or row["release_authorized"])
            self.assertFalse(row["exact_mount"])
            self.assertEqual(row["release"], "BLOCKED")

    def test_staging_result_is_not_a_dedicated_mount(self):
        # This fixture represents a fresh, unrelated service even when Render
        # runs the build inside the selected service's environment.
        patch.dict(os.environ, {"RENDER_SERVICE_ID": "fixture-unrelated"}).start()
        self.assertFalse(p.selected())
        self.verify.side_effect = p.guard.Hold("dedicated_mount_required")
        self.observe.return_value = dict(healthy=True, state="pending", checked_at=int(time.time()),
                                         release="BLOCKED", release_authorized=False)
        with patch.object(p, "MOUNT", self.mount), patch.object(p, "managed_mount", return_value="9"), \
                patch.object(p.guard, "mount_id", return_value="9"), \
                patch.object(p.os, "geteuid", return_value=os.stat(self.mount).st_uid or 1010), \
                contextlib.redirect_stdout(io.StringIO()) as out:
            if os.stat(self.mount).st_uid == 0:
                # The actual probe refuses uid zero. Test the classification at build time.
                with patch.object(p, "managed_scratch"):
                    p.run(self.mount, Tick())
            else:
                p.run(self.mount, Tick())
            self.assertEqual(os.listdir(self.mount), [])
            (self.mount / "ghost").mkdir()
            with self.assertRaisesRegex(p.guard.Hold, "unexpected_files"):
                p.run(self.mount, Tick())
        data = json.loads(out.getvalue())
        self.assertEqual(data["preflight"], "managed_io_passed")
        self.assertNotIn("marker_sha256", data)
        self.assertEqual(data["dedicated_guard"], "rejected")
        self.assertTrue(data["managed_io_passed"] and data["exclusive_lock"])
        self.assertFalse(data["production_storage_qualified"] or data["disk_probe_passed"]
                         or data["release_authorized"] or data["worker_started"])
        self.assertEqual(data["release"], "BLOCKED")

    def test_selection_requires_exact_service_identity(self):
        with patch.object(p, "STAGING_SERVICE", p.hashlib.sha256(b"fixture-selected").hexdigest()), \
                patch.dict(os.environ, {"RENDER_SERVICE_ID": "fixture-selected"}):
            self.assertTrue(p.selected())
            os.environ["RENDER_SERVICE_ID"] += "-copy"
            self.assertFalse(p.selected())
            del os.environ["RENDER_SERVICE_ID"]
            self.assertFalse(p.selected())

    def test_managed_mount_is_exact_and_never_relaxes_other_failures(self):
        mount = p.MOUNT
        line = b"9 1 4:3 /sub /var/data/ghost-test rw - ext4 /dev/test rw"
        mock_stat = SimpleNamespace(st_uid=0, st_gid=os.getegid(), st_mode=0o2775, st_dev=-1)
        with patch.object(p.guard, "mount_id", return_value="9"), \
                patch.object(p.os, "fstat", return_value=mock_stat), patch.object(Path, "read_bytes") as raw:
            raw.return_value = line
            self.assertEqual(p.managed_mount(1, mount), "9")
            for old, new in [(b"/sub", b"/"), (b"/ghost-test",b"/other"), (b"rw", b"ro"),
                             (b"ext4", b"tmpfs"), (b"9 ", b"10 ")]:
                raw.return_value = line.replace(old, new)
                with self.assertRaises(p.guard.Hold):
                    p.managed_mount(1, mount)
            raw.return_value = line
            mock_stat.st_mode = 0o2777
            with self.assertRaises(p.guard.Hold):
                p.managed_mount(1, mount)
        with patch.object(p, "managed_mount") as managed:
            for reason in ("system_mount", "unsupported_mount", "mount_identity"):
                self.verify.side_effect = p.guard.Hold(reason)
                with self.assertRaises(p.guard.Hold):
                    p.validate(1, mount)
            managed.assert_not_called()

    @unittest.skipIf(os.geteuid() == 0, "requires the runtime uid")
    def test_marker_survives_lock_release_and_requires_matching_receipt(self):
        self.verify.side_effect = p.guard.Hold("dedicated_mount_required")
        self.observe.return_value = dict(healthy=True, state="pending", checked_at=int(time.time()),
                                         release="BLOCKED", release_authorized=False)
        def sample():
            with contextlib.redirect_stdout(io.StringIO()) as out:
                p.run(self.mount, Tick())
            return json.loads(out.getvalue())

        mid = p.guard.mount_id
        def managed(fd, mount):
            return mid(fd)
        with patch.object(p, "MOUNT", self.mount), patch.object(p, "selected", return_value=True), \
                patch.object(p, "managed_mount", side_effect=managed), patch.object(p, "EXPECTED_RECEIPT", None):
            first = sample()
            self.assertEqual(first["marker_origin"], "created")
            self.assertFalse(first["receipt_pinned"] or first["production_storage_qualified"])
            record = self.mount / p.MARKER / "published"
            data = record.read_bytes()
            self.assertEqual(len(data), 64)
            self.assertEqual(first["marker_sha256"], p.hashlib.sha256(data).hexdigest())
            self.assertNotIn(data.hex(), json.dumps(first))
            with patch.object(p, "EXPECTED_RECEIPT", first["marker_sha256"]), \
                    patch.object(p, "EXPECTED_CHECKPOINT", None):
                second = sample()
                self.assertNotIn("recovery", first)
                self.assertNotIn("recovery", second)
                self.assertEqual(second["marker_origin"], "reopened")
                self.assertTrue(second["receipt_pinned"])
                self.assertEqual(second["marker_sha256"], first["marker_sha256"])
                self.assertFalse(second["production_storage_qualified"] or second["worker_started"])
                self.assertEqual(second["checkpoint_origin"], "created")
                self.assertFalse(second["checkpoint_pinned"])
                with patch.object(p, "EXPECTED_CHECKPOINT", second["checkpoint_sha256"]):
                    with patch.object(p, "encrypted_check", side_effect=p.guard.Hold("restore_check")):
                        self.observe.reset_mock()
                        with self.assertRaisesRegex(p.guard.Hold, "restore_check"):
                            sample()
                        self.observe.assert_not_called()
                    third = sample()
                    self.assertEqual(third["recovery"], dict(encrypted_restore_checked=True,
                                                             encrypted_files_verified=7,
                                                             changed_archive_rejected=True,
                                                             quarantine_verified=True))
                    self.assertEqual(set(os.listdir(self.mount)), {p.MARKER, p.CHECKPOINT})
                self.assertEqual(third["checkpoint_origin"], "reopened")
                self.assertEqual(third["checkpoint_files"], 7)
                self.assertTrue(third["checkpoint_pinned"])
                self.assertEqual(third["checkpoint_sha256"], second["checkpoint_sha256"])
                self.assertFalse(third["production_storage_qualified"] or third["worker_started"]
                                 or third["release_authorized"] or third["disk_probe_passed"])
                self.assertEqual(third["release"], "BLOCKED")
            # Remove only our test fixture to isolate the original marker refusal checks.
            folder = self.mount / p.CHECKPOINT
            for entry in folder.iterdir():
                entry.unlink()
            folder.rmdir()
            with patch.object(p, "EXPECTED_RECEIPT", "0" * 64), self.assertRaisesRegex(p.guard.Hold, "staging_receipt"):
                sample()
            self.assertEqual(record.read_bytes(), data)
            with patch.object(p, "selected", return_value=False), self.assertRaisesRegex(p.guard.Hold, "unexpected_files"):
                sample()
            record.write_bytes(bytes(64))
            with self.assertRaisesRegex(p.guard.Hold, "invalid_marker"):
                sample()
            record.unlink()
            record.parent.rmdir()
            with patch.object(p, "EXPECTED_RECEIPT", first["marker_sha256"]), self.assertRaisesRegex(p.guard.Hold, "missing_marker"):
                sample()
            self.assertEqual(os.listdir(self.mount), [])

    @unittest.skipIf(os.geteuid() == 0, "requires the runtime uid")
    def test_checkpoint_never_replaces_disappeared_or_changed_files(self):
        disk = os.open(self.mount, p.guard.DIR)
        self.addCleanup(os.close, disk)
        mid = p.guard.mount_id(disk)
        p.fcntl.flock(disk, p.fcntl.LOCK_EX | p.fcntl.LOCK_NB)
        marker, _ = p.readback(disk, mid, enroll=True)
        p.fcntl.flock(disk, p.fcntl.LOCK_UN)
        self.verify.side_effect = p.guard.Hold("dedicated_mount_required")
        patch.object(p, "selected", return_value=True).start()
        patch.object(p, "MOUNT", self.mount).start()
        patch.object(p, "managed_mount", side_effect=lambda fd, _: p.guard.mount_id(fd)).start()
        patch.object(p, "EXPECTED_RECEIPT", marker).start()
        evidence = {}
        folder = self.mount / p.CHECKPOINT
        journal = folder / "journal.tsv"
        with patch.object(p, "EXPECTED_CHECKPOINT", None), p.volume(self.mount, evidence) as probe:
            probe()
            self.assertNotIn((folder / "genesis").read_bytes().hex(), json.dumps(evidence))
            original = journal.read_bytes()
            journal.write_bytes(b"x" * len(original))
            with self.assertRaisesRegex(p.guard.Hold, "invalid_checkpoint"):
                probe()
            self.assertEqual(journal.read_bytes(), b"x" * len(original))
            journal.write_bytes(original)
            probe()
            with tempfile.TemporaryDirectory(dir=self.mount.parent) as holding:
                moved = folder.rename(Path(holding) / "detached")
                with self.assertRaisesRegex(p.guard.Hold, "missing_checkpoint"):
                    probe()
                self.assertFalse(folder.exists())
                moved.rename(folder)
        with patch.object(p, "EXPECTED_CHECKPOINT", "0" * 64), \
                self.assertRaisesRegex(p.guard.Hold, "checkpoint_receipt"), p.volume(self.mount, {}):
            pass
        with self.assertRaisesRegex(p.guard.Hold, "checkpoint_publish"):
            p.publish(disk, mid, p.fixture(marker, bytes(32)))
        self.assertEqual(journal.read_bytes(), original)
        with self.assertRaisesRegex(p.guard.Hold, "unexpected_files"), p.volume(self.mount, {}):
            pass
        self.observe.assert_not_called()

    @unittest.skipIf(os.geteuid() == 0, "requires the runtime uid")
    def test_missing_partial_linked_or_unexpected_checkpoint_refuses(self):
        disk = os.open(self.mount, p.guard.DIR)
        self.addCleanup(os.close, disk)
        mid = p.guard.mount_id(disk)
        marker = p.EXPECTED_RECEIPT
        with self.assertRaisesRegex(p.guard.Hold, "missing_checkpoint"):
            p.checkpoint(disk, mid, marker, "0" * 64, enroll=True)
        self.assertEqual(os.listdir(self.mount), [])
        digest, _, _ = p.checkpoint(disk, mid, marker, None, enroll=True)
        folder = self.mount / p.CHECKPOINT
        source = folder / "limits.json"
        copy = self.mount / "extra"
        os.link(source, copy)
        with self.assertRaisesRegex(p.guard.Hold, "unsafe_file"):
            p.checkpoint(disk, mid, marker, digest)
        source.unlink()
        with self.assertRaisesRegex(p.guard.Hold, "invalid_checkpoint"):
            p.checkpoint(disk, mid, marker, None, enroll=True)
        source.symlink_to(copy)
        with self.assertRaises(OSError):
            p.checkpoint(disk, mid, marker, digest)
        copy.rename(source)
        (folder / "extra").touch()
        with self.assertRaisesRegex(p.guard.Hold, "invalid_checkpoint"):
            p.checkpoint(disk, mid, marker, digest)

    def test_selected_disk_is_already_enrolled(self):
        self.assertRegex(p.EXPECTED_RECEIPT, "^[0-9a-f]{64}$")
        self.assertRegex(p.EXPECTED_CHECKPOINT, "^[0-9a-f]{64}$")
        disk = os.open(self.mount, p.guard.DIR)
        self.addCleanup(os.close, disk)
        with self.assertRaisesRegex(p.guard.Hold, "missing_marker"):
            p.readback(disk, p.guard.mount_id(disk), p.EXPECTED_RECEIPT, enroll=True)
        with self.assertRaisesRegex(p.guard.Hold, "missing_checkpoint"):
            p.checkpoint(disk, p.guard.mount_id(disk), p.EXPECTED_RECEIPT,
                         p.EXPECTED_CHECKPOINT, enroll=True)
        self.assertEqual(os.listdir(self.mount), [])

    def test_marker_never_adopts_an_interrupted_or_linked_file(self):
        disk = os.open(self.mount, p.guard.DIR)
        self.addCleanup(os.close, disk)
        mid = p.guard.mount_id(disk)
        scratch = self.mount / p.MARKER
        scratch.mkdir(mode=0o700)
        with self.assertRaises(p.guard.Hold):
            p.readback(disk, mid, enroll=True)
        other = self.mount / 'other'
        other.write_bytes(b"untouched")
        (scratch / "published").symlink_to(other)
        with self.assertRaises(OSError):
            p.readback(disk, mid, enroll=True)
        self.assertEqual(other.read_bytes(), b"untouched")

    @unittest.skipIf(os.geteuid() == 0, "requires the runtime uid")
    def test_missing_live_marker_is_never_reseeded(self):
        self.verify.side_effect = p.guard.Hold("dedicated_mount_required")
        with patch.object(p, "MOUNT", self.mount), patch.object(p, "selected", return_value=True), \
                patch.object(p, "managed_mount", side_effect=lambda fd, _: p.guard.mount_id(fd)), \
                patch.object(p, "EXPECTED_RECEIPT", None), p.volume(self.mount, {}) as probe:
            probe()
            folder = self.mount / p.MARKER
            (folder / "published").unlink()
            folder.rmdir()
            with self.assertRaisesRegex(p.guard.Hold, "missing_marker"):
                probe()
            self.assertEqual(os.listdir(self.mount), [])

    def test_lock_must_block_second_writer(self):
        with patch.object(p.fcntl, "flock"), self.assertRaisesRegex(p.guard.Hold, "lock_not_exclusive"):
            p.run(self.mount, Tick())
        self.observe.assert_not_called()


if __name__ == "__main__":
    unittest.main()
