"""Only the dedicated mount is simulated for positive unit tests."""
from argparse import Namespace
import json
import os
from pathlib import Path
import subprocess
import sys
import unittest
from unittest.mock import patch

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import guard
import qualify_volume as q
from test_guard import VolumeFixture


class ChildProbe(VolumeFixture, unittest.TestCase):
    def setUp(self):
        super().setUp()
        self.options = Namespace(mount=self.mount, volume_id=self.id, min_free_bytes=1, mode="initial")

    def test_regular_directory_and_bad_configuration_are_redacted(self):
        for extra in ([], ["--mode", "restore"]):
            result = subprocess.run([sys.executable, "-I", "-B", HERE / "qualify_volume.py",
                                     "--mount", self.mount, "--volume-id", self.id, "--min-free-bytes", "1",
                                     *extra], capture_output=True)
            self.assertEqual(result.returncode, 2)
            self.assertEqual(result.stderr, b"")
            self.assertNotIn(os.fsencode(self.mount), result.stdout)
            self.assertNotIn(self.id.encode(), result.stdout)
            report = json.loads(result.stdout)
            self.assertFalse(report["production_storage_qualified"] or report["worker_started"])
            self.assertEqual(report["release"], "BLOCKED")
            self.assertEqual(list(self.work.iterdir()), [])

    def test_child_exit_readback_repeatable(self):
        self.isolated()
        for i in range(2):
            if i:
                (self.mount / "lost+found").mkdir(mode=0o700)
            q.rehearse(self.options)
            self.assertEqual(list(self.work.iterdir()), [])
            self.assertEqual(set(os.listdir(self.base)), {"volume-id", "work"})
            self.assertEqual(self.identity.read_text(), self.id + "\n")

    def test_unlocked_parent_is_detected_by_child(self):
        fd = os.open(self.mount, guard.DIR)
        self.addCleanup(os.close, fd)
        work = os.open(self.work, guard.DIR)
        self.addCleanup(os.close, work)
        with self.assertRaisesRegex(guard.Hold, "child_check_failed"):
            q.child(fd, work, bytes(64))
        self.assertEqual(list(self.work.iterdir()), [])

    def test_blocked_before_writes(self):
        self.isolated()
        with patch.object(q, "child") as child:
            for parent, name in [(self.mount, "unrelated"), (self.work, "record.bin"),
                                 (self.base, guard.PENDING)]:
                file = parent / name
                file.write_bytes(b"untouched")
                with self.assertRaises(guard.Hold):
                    q.rehearse(self.options)
                self.assertEqual(file.read_bytes(), b"untouched")
                file.unlink()
            for field, value in [("mode", "restore"), ("volume_id", "cc"*16),
                                 ("min_free_bytes", 0), ("min_free_bytes", 10**30)]:
                with patch.object(self.options, field, value), self.assertRaises(guard.Hold):
                    q.rehearse(self.options)
            with guard._volume(self.mount, self.id), self.assertRaisesRegex(guard.Hold, "writer_active"):
                q.rehearse(self.options)
            child.assert_not_called()
        self.assertEqual(list(self.work.iterdir()), [])

    def test_corruption_blocks_cleanup_and_retry(self):
        self.isolated()
        def corrupt(disk, scratch, data):
            q._write(disk, scratch, bytes([data[0] ^ 1]) + data[1:])
        with patch.object(q, "child", corrupt), self.assertRaisesRegex(guard.Hold, "readback"):
            q.rehearse(self.options)
        directory, = self.work.iterdir()
        self.assertEqual((directory / "published").stat().st_size, 64)
        with self.assertRaisesRegex(guard.Hold, "initial_state_exists"):
            q.rehearse(self.options)

    def test_rename_cannot_replace_a_concurrent_destination(self):
        self.isolated()
        def race(disk, scratch, data):
            write = guard.write_synced
            def race_write(fd, name, raw):
                write(fd, name, raw)
                write(fd, "published", b"existing")
            with patch.object(guard, "write_synced", race_write):
                q._write(disk, scratch, data)
        with patch.object(q, "child", race), self.assertRaisesRegex(guard.Hold, "rename_failed"):
            q.rehearse(self.options)
        directory, = self.work.iterdir()
        self.assertEqual((directory / "published").read_bytes(), b"existing")


if __name__ == "__main__":
    unittest.main()
