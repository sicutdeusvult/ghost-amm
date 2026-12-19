"""Non-root tests for blank-volume initialization using disposable directories."""
from argparse import Namespace
import fcntl
import json
import os
from pathlib import Path
import stat
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import prepare_storage as prepare
import guard


class PrepareTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name).resolve()
        self.mount = self.root / "volume"
        self.mount.mkdir(mode=0o700)
        self.base = self.mount / "ghost"
        self.device = self.mount.stat().st_dev
        self.args = Namespace(mount=self.mount, expected_device=Path("/dev/loop321"),
                              volume_id="de" * 16, min_free_bytes=1, mode="initial")
        # Simulate the kernel device and mount inventory only.
        mock = patch.object(guard, "verify_mount", lambda path, fd: guard.mount_id(fd))
        mock.start()
        self.addCleanup(mock.stop)
        self.real_device = prepare.device_number
        device = patch.object(prepare, "device_number", return_value=self.device)
        self.number = device.start()
        self.addCleanup(device.stop)

    def test_exact_layout_and_guard_readback(self):
        prepare.prepare(self.args)
        self.assertEqual(list(self.mount.iterdir()), [self.base])
        self.assertEqual(set(os.listdir(self.base)), {"work", "volume-id"})
        self.assertEqual((self.base / "volume-id").read_bytes(), (self.args.volume_id + "\n").encode())
        for path, mode in ((self.base, 0o700), (self.base / "work", 0o700), (self.base / "volume-id", 0o600)):
            self.assertEqual(stat.S_IMODE(path.stat().st_mode), mode)
        with guard._checked(self.mount, self.args.volume_id, 1, "initial"):
            self.assertEqual(os.listdir(self.base / "work"), [])

    def test_blank_lost_found_preserved(self):
        found = self.mount / "lost+found"
        found.mkdir(mode=0o700)
        before = found.stat()
        prepare.prepare(self.args)
        self.assertTrue(os.path.samestat(before, found.stat()))

    def test_existing_layout_never_reinitialized(self):
        prepare.prepare(self.args)
        original = (self.base / "volume-id").read_bytes()
        self.args.volume_id = "12" * 16
        with self.assertRaisesRegex(guard.Hold, "volume_not_blank"):
            prepare.prepare(self.args)
        self.assertEqual((self.base / "volume-id").read_bytes(), original)

    def test_nonempty_lost_found_rejected(self):
        found = self.mount / "lost+found"
        found.mkdir(mode=0o700)
        item = found / "existing"
        item.write_bytes(b"keep")
        with self.assertRaisesRegex(guard.Hold, "volume_not_blank"):
            prepare.prepare(self.args)
        self.assertEqual(item.read_bytes(), b"keep")
        self.assertFalse(self.base.exists())

    def test_symlink_is_never_followed(self):
        (self.mount / "lost+found").symlink_to(self.root)
        with self.assertRaises(OSError):
            prepare.prepare(self.args)
        self.assertFalse(self.base.exists())

    def test_wrong_device_before_write(self):
        self.number.return_value = self.device + 1
        with self.assertRaisesRegex(guard.Hold, "wrong_device"):
            prepare.prepare(self.args)
        self.assertFalse(self.base.exists())

    def test_device_changes_during_initialization(self):
        self.number.side_effect = [self.device, self.device, self.device + 1]
        with self.assertRaisesRegex(guard.Hold, "wrong_device"):
            prepare.prepare(self.args)
        self.assertFalse((self.base / "volume-id").exists())
        self.number.side_effect = None
        with self.assertRaisesRegex(guard.Hold, "volume_not_blank"):
            prepare.prepare(self.args)

    def test_invalid_device_path_and_char_device(self):
        for path in ("/dev/null", "/dev/../etc", "relative", "/"):
            with self.subTest(path=path), self.assertRaises(guard.Hold):
                self.real_device(Path(path))

    def test_rejects_root(self):
        with patch.object(os, "geteuid", return_value=0), self.assertRaisesRegex(guard.Hold, "root_forbidden"):
            prepare.prepare(self.args)
        self.assertFalse(self.base.exists())

    def test_not_private(self):
        self.mount.chmod(0o755)
        with self.assertRaisesRegex(guard.Hold, "unsafe_mode"):
            prepare.prepare(self.args)
        self.assertFalse(self.base.exists())

    def test_invalid_id_and_capacity(self):
        for value in (dict(volume_id="AB" * 16), dict(min_free_bytes=0), dict(min_free_bytes=10**30)):
            with self.subTest(value=value), self.assertRaises(guard.Hold):
                prepare.prepare(Namespace(**{**vars(self.args), **value}))
            self.assertFalse(self.base.exists())

    def test_lock_contention(self):
        fd = os.open(self.mount, guard.DIR)
        try:
            fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
            with self.assertRaisesRegex(guard.Hold, "writer_active"):
                prepare.prepare(self.args)
            self.assertFalse(self.base.exists())
        finally:
            os.close(fd)

    def test_sync_failure_leaves_partial_state_blocked(self):
        with patch.object(os, "fsync", side_effect=OSError()), self.assertRaises(OSError):
            prepare.prepare(self.args)
        self.assertTrue(self.base.is_dir())
        with self.assertRaisesRegex(guard.Hold, "volume_not_blank"):
            prepare.prepare(self.args)

    def test_cli_refusal_redacted(self):
        proc = subprocess.run([sys.executable, "-I", "-B", HERE / "prepare_storage.py",
                               "--mount", self.mount, "--expected-device", "/dev/null",
                               "--volume-id", self.args.volume_id, "--min-free-bytes", "1"],
                              capture_output=True, timeout=15)
        self.assertEqual(proc.returncode, 2)
        self.assertEqual(proc.stderr, b"")
        self.assertNotIn(os.fsencode(self.mount), proc.stdout)
        self.assertNotIn(self.args.volume_id.encode(), proc.stdout)
        result = json.loads(proc.stdout)
        self.assertEqual(result["release"], "BLOCKED")
        self.assertFalse(result["worker_started"])
        self.assertFalse(result["production_storage_qualified"])
        self.assertFalse(result["release_authorized"])


if __name__ == "__main__":
    unittest.main()
