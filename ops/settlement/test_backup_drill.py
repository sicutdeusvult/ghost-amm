"""Private scratch directories, no credentials or real mount operations."""
from argparse import Namespace
import fcntl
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
import backup_drill as b
import guard
from test_guard import VolumeFixture


class BackupTests(VolumeFixture, unittest.TestCase):
    def setUp(self):
        super().setUp()
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.target = Path(tmp.name).resolve() / "target"
        self.detached = self.target.parent / "offline-source"
        self.dest = self.target / "ghost" / "work"
        self.dest.mkdir(parents=True, mode=0o700)
        self.dest.parent.chmod(0o700)
        self.target.chmod(0o700)
        self.target_id = "cd" * 16
        self.target_identity = self.dest.parent / "volume-id"
        self.target_identity.write_text(self.target_id + "\n")
        self.target_identity.chmod(0o600)
        self.archive = self.dest / b.DRILL / "vault" / b.backup.ARCHIVE
        self.quarantine = self.dest / b.DRILL / "quarantine"
        self.args = Namespace(source=self.mount, source_id=self.id, target=self.target,
                              target_id=self.target_id, min_free_bytes=1)
        self.isolated()

    def detach(self):
        self.base.rename(self.detached)

    def simulate(self, after=None, serials=("101", "102", "103")):
        # Simulate the kernel mount events only. Use real file I/O, locks and AES-GCM.
        def between():
            self.detach()
            if after is not None:
                after()
        with patch.object(b.host_volume, "mount_serial", side_effect=serials), patch.object(b, "separate"):
            return b.run(self.args, between)

    def test_round_trip_exact_and_never_admitted(self):
        result = self.simulate()
        self.assertEqual(result["worker_files_matched"], 4)
        self.assertEqual(result["all_files_matched"], 7)
        self.assertEqual(result["archive_sha256"], b.backup.digest(self.archive.read_bytes()))
        self.assertTrue(result["quarantined"])
        self.assertEqual((self.quarantine / guard.PENDING).read_bytes(), guard.BARRIER)
        self.assertTrue((self.quarantine / "delivery" / "pending.json").is_dir())
        original = self.detached / "work" / b.DRILL / "source"
        files = [p for p in original.rglob("*") if p.is_file()]
        self.assertEqual(len(files), 7)
        for p in files:
            self.assertEqual(p.read_bytes(), (self.quarantine / p.relative_to(original)).read_bytes())
        for mode in ("initial", "restore"):
            with self.assertRaises(guard.Hold), guard.reserve_writer(self.target, self.target_id, 1, mode):
                self.fail("admitted a quarantined writer")

    def test_same_device_rejected_before_probe(self):
        with patch.object(b.host_volume, "mount_serial", side_effect=("101", "102")), \
                self.assertRaisesRegex(guard.Hold, "same_device"):
            b.run(self.args, self.fail)
        self.assertEqual(list(self.work.iterdir()) + list(self.dest.iterdir()), [])

    def test_bad_configuration(self):
        for value in (dict(target=self.mount), dict(source=self.dest),
                      dict(target_id=self.id), dict(min_free_bytes=0)):
            with self.subTest(value=value), self.assertRaisesRegex(guard.Hold, "configuration"):
                b.run(Namespace(**{**vars(self.args), **value}), self.fail)

    def test_refuse_nonempty_source_or_target_preserve_data(self):
        for folder in (self.work, self.dest, self.mount, self.target):
            entry = folder / "existing"
            entry.write_bytes(b"untouched")
            with self.subTest(folder=folder), self.assertRaises(guard.Hold):
                self.simulate()
            self.assertEqual(entry.read_bytes(), b"untouched")
            entry.unlink()
            self.assertEqual(list(self.work.iterdir()) + list(self.dest.iterdir()), [])

    def test_source_and_target_busy(self):
        for folder in (self.mount, self.target):
            fd = os.open(folder, guard.DIR)
            try:
                fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
                with self.assertRaisesRegex(guard.Hold, "writer_active"):
                    self.simulate()
            finally:
                os.close(fd)

    def test_insufficient_space_before_any_writes(self):
        self.args.min_free_bytes = 10**30
        with self.assertRaisesRegex(guard.Hold, "free_space"):
            self.simulate()
        self.assertEqual(list(self.work.iterdir()) + list(self.dest.iterdir()), [])

    def test_source_still_present(self):
        with patch.object(self, "detach"), self.assertRaisesRegex(guard.Hold, "source_not_detached"):
            self.simulate()
        self.assertFalse(self.quarantine.exists())

    def test_unchanged_target_mount(self):
        with self.assertRaisesRegex(guard.Hold, "target_not_remounted"):
            self.simulate(serials=("101", "102", "102"))
        self.assertFalse(self.quarantine.exists())

    def test_target_identity_changed(self):
        with self.assertRaisesRegex(guard.Hold, "wrong_volume"):
            self.simulate(lambda: self.target_identity.write_text(self.id + "\n"))
        self.assertFalse(self.quarantine.exists())

    def test_contender_after_remount(self):
        def contend():
            fd = os.open(self.target, guard.DIR)
            self.addCleanup(os.close, fd)
            fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        with self.assertRaisesRegex(guard.Hold, "writer_active"):
            self.simulate(contend)
        self.assertFalse(self.quarantine.exists())

    def test_damaged_archive(self):
        def corrupt():
            self.archive.write_bytes(self.archive.read_bytes()[:-1])
        with self.assertRaisesRegex(guard.Hold, "archive_changed"):
            self.simulate(corrupt)
        self.assertFalse(self.quarantine.exists())

    def test_quarantine_not_overwritten(self):
        with self.assertRaisesRegex(guard.Hold, "drill_layout"):
            self.simulate(lambda: self.quarantine.mkdir(mode=0o700))
        self.assertEqual(list(self.quarantine.iterdir()), [])

    def test_published_worker_bytes_rechecked(self):
        restore = b.backup.restore
        def damaged(*args):
            restore(*args)
            (self.quarantine / "store" / "claims.txt").write_bytes(b"wrong")
        with patch.object(b.backup, "restore", damaged), self.assertRaisesRegex(guard.Hold, "restored_file_changed"):
            self.simulate()

    def test_missing_barrier_rejected(self):
        restore = b.backup.restore
        def missing(*args):
            restore(*args)
            (self.quarantine / guard.PENDING).unlink()
        with patch.object(b.backup, "restore", missing), self.assertRaisesRegex(guard.Hold, "recovery_barrier"):
            self.simulate()

    def test_cli_no_real_mount_and_redacted(self):
        proc = subprocess.run([sys.executable, "-I", "-B", HERE / "backup_drill.py",
                               "--source", self.mount, "--target", self.target,
                               "--source-id", self.id, "--target-id", self.target_id,
                               "--min-free-bytes", "1"], input=b"", capture_output=True, timeout=15)
        self.assertEqual(proc.returncode, 2)
        self.assertEqual(proc.stderr, b"")
        for value in (self.mount, self.target, self.id, self.target_id):
            self.assertNotIn(os.fsencode(value), proc.stdout)
        result = json.loads(proc.stdout)
        self.assertFalse(result["production_storage_qualified"])
        self.assertFalse(result["release_authorized"])
        self.assertFalse(result["worker_started"])
        self.assertEqual(result["release"], "BLOCKED")


if __name__ == "__main__":
    unittest.main()
