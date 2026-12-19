"""No network or operator files. Use private throwaway directories."""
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


class VolumeFixture:
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.mount = Path(tmp.name).resolve()
        self.base = self.mount / "ghost"
        self.work = self.base / "work"
        self.base.mkdir(mode=0o700)
        self.work.mkdir(mode=0o700)
        self.id = "ab" * 16
        self.identity = self.base / "volume-id"
        self.identity.write_text(self.id + "\n")
        self.identity.chmod(0o600)
        self.args = (self.mount, self.id, 1, "initial")

    def isolated(self):
        # Exercise real locking and I/O in a temporary directory. Only the
        # dedicated filesystem qualification is replaced for these tests.
        m = patch.object(guard, "verify_mount", lambda path, fd: guard.mount_id(fd))
        m.start()
        self.addCleanup(m.stop)


class GuardTests(VolumeFixture, unittest.TestCase):
    def test_cli_rejects_regular_directory_and_redacts(self):
        proc = subprocess.run([sys.executable, "-I", "-B", HERE / "guard.py", "--mount",
                               self.mount, "--volume-id", self.id, "--min-free-bytes", "1",
                               "--mode", "initial"], capture_output=True, check=False)
        self.assertEqual(proc.returncode, 1)
        self.assertEqual(proc.stderr, b"")
        self.assertNotIn(os.fsencode(self.mount), proc.stdout)
        self.assertNotIn(self.id.encode(), proc.stdout)
        self.assertEqual(json.loads(proc.stdout)["release"], "BLOCKED")
        self.assertFalse(json.loads(proc.stdout)["worker_started"])

    def test_qualified_mount_and_rejection_of_another_device(self):
        fd = os.open(self.mount, guard.DIR)
        self.addCleanup(os.close, fd)
        mid = guard.mount_id(fd)
        row = f"{mid} 1 1:2 / {self.mount} rw - ext4 /dev/x rw\n".encode()
        with patch.object(Path, "read_bytes", return_value=row), patch.object(os, "stat") as stat:
            stat.return_value.st_dev = -1
            self.assertEqual(guard.verify_mount(self.mount, fd), mid)
            stat.return_value.st_dev = os.fstat(fd).st_dev
            with self.assertRaisesRegex(guard.Hold, "system_mount"):
                guard.verify_mount(self.mount, fd)
        for bad in (row.replace(b" ext4 ", b" tmpfs "), row.replace(b" rw -", b" ro -"),
                    row.replace(b" / ", b" /subdir ")):
            with patch.object(Path, "read_bytes", return_value=bad), self.assertRaises(guard.Hold):
                guard.verify_mount(self.mount, fd)

    def test_probe_is_repeatable_and_does_not_reserve(self):
        self.isolated()
        for _ in range(2):
            with guard._checked(*self.args):
                self.assertEqual(list(self.work.iterdir()), [])
                self.assertFalse((self.base / guard.PENDING).exists())

    def test_wrong_volume_low_space_and_private_mode(self):
        self.isolated()
        for vid, space, reason in [("00"*16, 1, "wrong_volume"), (self.id, 10**30, "free_space")]:
            with self.assertRaisesRegex(guard.Hold, reason), guard.reserve_writer(
                    self.mount, vid, space, "initial"):
                self.fail()
        self.work.chmod(0o750)
        with self.assertRaisesRegex(guard.Hold, "unsafe_mode"), guard.reserve_writer(*self.args):
            self.fail()
        self.assertFalse((self.base / guard.PENDING).exists())

    def test_symlink_and_hard_link_fail(self):
        self.isolated()
        link = self.mount / "linked"
        link.symlink_to(self.mount)
        with self.assertRaises(OSError), guard.reserve_writer(link, *self.args[1:]):
            self.fail()
        os.link(self.identity, self.mount / "copy")
        with self.assertRaisesRegex(guard.Hold, "unsafe_file"), guard.reserve_writer(*self.args):
            self.fail()

    def test_restore_inventory(self):
        self.isolated()
        restore = (*self.args[:3], "restore")
        with self.assertRaises(guard.Hold), guard.reserve_writer(*restore):
            self.fail()
        for name in guard.STATE:
            path = self.work / name
            path.write_bytes(b"synthetic shape check only")
            path.chmod(0o600)
        with guard._checked(*restore):
            pass
        with self.assertRaises(guard.Hold), guard.reserve_writer(*self.args):
            self.fail()
        (self.work / "unfinished.json").touch()
        with self.assertRaisesRegex(guard.Hold, "restore_inventory"), guard.reserve_writer(*restore):
            self.fail()

    def test_restore_requires_both_snapshots_even_when_empty(self):
        self.isolated()
        restore = (*self.args[:3], "restore")
        for name in ("record.bin", "journal.tsv"):
            path = self.work / name
            path.write_bytes(b"synthetic shape check only")
            path.chmod(0o600)
        for names in [(), ("addresses.txt",), ("claims.txt",)]:
            with self.subTest(present=names):
                for name in names:
                    (self.work / name).touch(mode=0o600)
                with self.assertRaisesRegex(guard.Hold, "restore_inventory"), guard.reserve_writer(*restore):
                    self.fail()
                self.assertFalse((self.base / guard.PENDING).exists())
                for name in names:
                    (self.work / name).unlink()
        for name in ("addresses.txt", "claims.txt"):
            (self.work / name).touch(mode=0o600)
        with guard._checked(*restore):
            pass
        for name in ("record.bin", "journal.tsv"):
            path = self.work / name
            path.write_bytes(b"")
            with self.assertRaisesRegex(guard.Hold, "empty_state"), guard.reserve_writer(*restore):
                self.fail()
            path.write_bytes(b"synthetic shape check only")

    def test_child_keeps_lock_then_crash_still_blocks_retry(self):
        self.isolated()
        with guard.reserve_writer(*self.args) as lock:
            with self.assertRaisesRegex(guard.Hold, "writer_active"), guard.reserve_writer(*self.args):
                self.fail()
            proc = subprocess.Popen([sys.executable, "-I", "-B", "-c",
                                     "import signal; signal.pause()"], pass_fds=(lock,))
        try:
            with self.assertRaisesRegex(guard.Hold, "writer_active"), guard.reserve_writer(*self.args):
                self.fail()
        finally:
            proc.kill()
            proc.wait(timeout=5)
        with self.assertRaisesRegex(guard.Hold, "reconciliation_required"), guard.reserve_writer(*self.args):
            self.fail()

    def test_marker_sync_failure_never_admits_writer(self):
        self.isolated()
        with patch.object(guard, "probe"), patch.object(os, "fsync",
                side_effect=[None, None, None, OSError("barrier")]):
            with self.assertRaises(OSError), guard.reserve_writer(*self.args):
                self.fail()
        with self.assertRaisesRegex(guard.Hold, "reconciliation_required"), guard.reserve_writer(*self.args):
            self.fail()


if __name__ == "__main__":
    unittest.main()
