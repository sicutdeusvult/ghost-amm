"""Use owner-only temporary fixtures. Simulate only mount and reboot metadata."""
from argparse import Namespace
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import guard
import host_volume as h
from test_guard import VolumeFixture


class HostVolume(VolumeFixture, unittest.TestCase):
    def setUp(self):
        super().setUp()
        other = tempfile.TemporaryDirectory()
        self.addCleanup(other.cleanup)
        self.receipt = Path(other.name).resolve() / "record"
        self.opts = Namespace(action="prepare", mount=self.mount, mode="initial",
                              volume_id=self.id, min_free_bytes=1, expect="boot-change",
                              receipt=self.receipt, receipt_sha256=None)
        self.isolated()
        self.boot = self.mock(h, "boot", return_value="cd" * 32)
        self.serial = self.mock(h, "mount_serial", return_value="101")

    def mock(self, *args, **kwargs):
        context = patch.object(*args, **kwargs)
        self.addCleanup(context.stop)
        return context.start()

    def prepare(self):
        self.mock(h, "separate")
        result = h.run(self.opts)
        self.assertEqual(result["result"], "prepared")
        self.assertEqual(result["receipt_sha256"], h.digest(self.receipt.read_bytes()))
        self.assertEqual(self.receipt.stat().st_mode & 0o777, 0o600)
        self.assertNotIn(self.id, self.receipt.read_text())
        self.opts.receipt_sha256 = result["receipt_sha256"]
        self.opts.action = "verify"
        folder, = self.work.iterdir()
        self.marker = folder / "published"
        self.assertEqual(self.marker.stat().st_size, 64)

    def test_boot_readback_and_replay_refusal(self):
        self.prepare()
        with self.assertRaisesRegex(guard.Hold, "boot_unchanged"):
            h.run(self.opts)
        self.assertTrue(self.marker.is_file())
        self.boot.return_value = "ec" * 32
        outcome = h.run(self.opts)
        self.assertEqual(outcome["result"], "boot_change_readback_passed")
        self.assertTrue(outcome["boot_changed"])
        self.assertEqual(os.listdir(self.work), [])
        self.assertEqual(self.identity.read_text(), self.id + "\n")
        self.assertEqual(h.digest(self.receipt.read_bytes()), self.opts.receipt_sha256)
        with self.assertRaisesRegex(guard.Hold, "unexpected_work"):
            h.run(self.opts)

    def test_same_boot_requires_new_mount_and_cannot_claim_reboot(self):
        self.opts.expect = "remount"
        self.prepare()
        with self.assertRaisesRegex(guard.Hold, "mount_unchanged"):
            h.run(self.opts)
        self.serial.return_value = "102"
        with patch.object(self.opts, "expect", "boot-change"), self.assertRaisesRegex(guard.Hold, "different_target"):
            h.run(self.opts)
        self.boot.return_value = "ec" * 32
        with self.assertRaisesRegex(guard.Hold, "unexpected_boot_change"):
            h.run(self.opts)
        self.boot.return_value = "cd" * 32
        outcome = h.run(self.opts)
        self.assertFalse(outcome["boot_changed"])
        self.assertEqual(outcome["result"], "same_boot_remount_readback_passed")

    def test_missing_unique_id_fails_before_writing(self):
        self.mock(h, "separate")
        self.opts.expect = "remount"
        self.serial.side_effect = guard.Hold("unique_mount_id_unavailable")
        with self.assertRaisesRegex(guard.Hold, "unique_mount_id_unavailable"):
            h.run(self.opts)
        self.assertEqual(os.listdir(self.work), [])
        self.assertFalse(self.receipt.exists())

    def test_capacity_loss_and_wrong_volume_prevent_cleanup(self):
        self.prepare()
        self.boot.return_value = "ec" * 32
        original = self.marker.read_bytes()
        with patch.object(os, "fstatvfs") as stats:
            stats.return_value = Namespace(f_flag=0, f_favail=1, f_bavail=0, f_frsize=4096)
            with self.assertRaisesRegex(guard.Hold, "capacity"):
                h.run(self.opts)
        self.identity.write_text("00" * 16 + "\n")
        with self.assertRaisesRegex(guard.Hold, "wrong_volume"):
            h.run(self.opts)
        self.assertEqual(self.marker.read_bytes(), original)

    def test_off_volume_private_receipt_required(self):
        self.opts.receipt = self.work / "receipt"
        with self.assertRaisesRegex(guard.Hold, "receipt_on_test_volume"):
            h.run(self.opts)
        self.opts.receipt = self.receipt
        self.mock(h, "separate")
        self.receipt.parent.chmod(0o750)
        with self.assertRaisesRegex(guard.Hold, "unsafe_mode"):
            h.run(self.opts)
        self.receipt.parent.chmod(0o700)
        self.receipt.write_bytes(b"existing")
        with self.assertRaisesRegex(guard.Hold, "receipt_exists"):
            h.run(self.opts)
        self.assertEqual(self.receipt.read_bytes(), b"existing")
        self.assertEqual(os.listdir(self.work), [])

    def test_prepare_refuses_nonempty_volume_and_busy_writer(self):
        self.mock(h, "separate")
        with guard._volume(self.mount, self.id), self.assertRaisesRegex(guard.Hold, "writer_active"):
            h.run(self.opts)
        for path in (self.base / guard.PENDING, self.work / "record.bin", self.mount / "other"):
            path.write_bytes(b"untouched")
            with self.assertRaises(guard.Hold):
                h.run(self.opts)
            self.assertEqual(path.read_bytes(), b"untouched")
            path.unlink()
        self.assertFalse(self.receipt.exists())

    def test_corruption_and_wrong_independent_digest_do_not_clear_marker(self):
        self.prepare()
        self.boot.return_value = "ec" * 32
        data = self.receipt.read_bytes()
        for value in (None, "ff" * 32, "invalid"):
            with patch.object(self.opts, "receipt_sha256", value), self.assertRaises(guard.Hold):
                h.run(self.opts)
        self.receipt.write_bytes(data + b"\n")
        with self.assertRaisesRegex(guard.Hold, "receipt_digest"):
            h.run(self.opts)
        self.receipt.write_bytes(data)
        with patch.object(self.opts, "min_free_bytes", 2), self.assertRaisesRegex(guard.Hold, "different_target"):
            h.run(self.opts)
        self.marker.write_bytes(bytes(64))
        with self.assertRaisesRegex(guard.Hold, "marker_mismatch"):
            h.run(self.opts)
        self.assertEqual(self.marker.read_bytes(), bytes(64))

    def test_receipt_hard_links_and_marker_symlinks_refused(self):
        self.prepare()
        self.boot.return_value = "ec" * 32
        other = self.receipt.parent / "other"
        os.link(self.receipt, other)
        with self.assertRaisesRegex(guard.Hold, "unsafe_file"):
            h.run(self.opts)
        other.unlink()
        other.write_bytes(self.marker.read_bytes())
        self.marker.unlink()
        self.marker.symlink_to(other)
        with self.assertRaises(OSError):
            h.run(self.opts)
        self.assertTrue(self.marker.is_symlink())
        self.assertEqual(other.stat().st_size, 64)

    def test_leftovers_or_storage_hold_prevent_cleanup(self):
        self.prepare()
        self.boot.return_value = "ec" * 32
        original = self.marker.read_bytes()
        for path in (self.work / "journal.tsv", self.marker.parent / "unknown",
                     self.base / guard.PENDING, self.mount / "unrelated"):
            path.write_bytes(b"untouched")
            with self.assertRaises(guard.Hold):
                h.run(self.opts)
            self.assertEqual(self.marker.read_bytes(), original)
            self.assertEqual(path.read_bytes(), b"untouched")
            path.unlink()
        self.assertEqual(os.listdir(self.marker.parent), ["published"])

    def test_failed_publication_preserves_drill_and_prevents_reinitialization(self):
        self.mock(h, "separate")
        with patch.object(guard, "write_synced", side_effect=OSError()), self.assertRaises(OSError):
            h.run(self.opts)
        self.assertFalse(self.receipt.exists())
        with self.assertRaisesRegex(guard.Hold, "initial_state_exists"):
            h.run(self.opts)
        folder, = self.work.iterdir()
        self.assertTrue((folder / "published").exists())

    def test_cli_regular_directory_is_refused_and_redacted(self):
        result = subprocess.run([sys.executable, "-I", "-B", HERE / "host_volume.py", "prepare",
                                 "--mount", self.mount, "--volume-id", self.id, "--min-free-bytes", "1",
                                 "--receipt", self.receipt], capture_output=True)
        self.assertEqual(result.returncode, 2)
        self.assertEqual(result.stderr, b"")
        for private in (self.mount, self.receipt, self.id):
            self.assertNotIn(os.fsencode(private), result.stdout)
        report = json.loads(result.stdout)
        self.assertFalse(report["production_storage_qualified"] or report["release_authorized"] or report["worker_started"])
        self.assertEqual(report["release"], "BLOCKED")
        self.assertFalse(self.receipt.exists())


if __name__ == "__main__":
    unittest.main()
