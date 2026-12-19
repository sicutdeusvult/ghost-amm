"""Non-root tests for blank-volume initialization using disposable directories."""
from argparse import Namespace
from contextlib import redirect_stdout
from io import StringIO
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

        self.backup = self.root / "backup"
        self.backup.mkdir(mode=0o700)
        self.target = Namespace(mount=self.backup, expected_device=Path("/dev/loop322"),
                                volume_id="ab" * 16, min_free_bytes=1, mode="initial")
        self.pair_flags = ["--source", str(self.mount), "--source-device", str(self.args.expected_device),
                           "--source-id", self.args.volume_id, "--target", str(self.backup),
                           "--target-device", str(self.target.expected_device),
                           "--target-id", self.target.volume_id, "--min-free-bytes", "1"]

    def invoke_pair(self, *extra):
        output = StringIO()
        with patch.object(sys, "argv", ["prepare_storage.py", "pair", *self.pair_flags, *extra]), \
                redirect_stdout(output):
            old = os.umask(0o077)
            try:
                status = prepare.main()
            finally:
                os.umask(old)
        data = output.getvalue()
        for value in (str(self.root), self.args.volume_id, self.target.volume_id, "/dev/loop"):
            self.assertNotIn(value, data)
        result = json.loads(data)
        self.assertEqual(result["release"], "BLOCKED")
        for field in ("worker_started", "production_storage_qualified", "release_authorized"):
            self.assertFalse(result[field])
        return status, result["result"]

    def test_pair_read_only_by_default(self):
        # Both temporary directories share a device. Simulate separation only.
        with patch.object(prepare, "separate"), patch.object(os, "mkdir", side_effect=AssertionError), \
                patch.object(os, "write", side_effect=AssertionError):
            self.assertEqual(self.invoke_pair(), (0, "pair_checked"))
            self.assertEqual(self.invoke_pair("--prep"), (2, "configuration"))
        self.assertEqual(os.listdir(self.mount) + os.listdir(self.backup), [])

    def test_pair_rejects_same_device_and_aliases(self):
        self.assertEqual(self.invoke_pair("--prepare"), (2, "same_device"))
        for change in (dict(volume_id=self.args.volume_id), dict(expected_device=self.args.expected_device),
                       dict(mount=self.mount), dict(mount=self.mount / "nested"), dict(mount=self.root)):
            target = Namespace(**{**vars(self.target), **change})
            with self.subTest(change=change), self.assertRaisesRegex(guard.Hold, "configuration"):
                prepare.pair(self.args, target, write=True)
        self.assertEqual(os.listdir(self.mount) + os.listdir(self.backup), [])

    def test_pair_rejects_nonempty_or_busy_backup_before_first_write(self):
        item = self.backup / "existing"
        item.write_bytes(b"keep")
        self.assertEqual(self.invoke_pair("--prepare"), (2, "volume_not_blank"))
        self.assertEqual(item.read_bytes(), b"keep")
        item.unlink()
        with prepare.host_volume.directory(self.backup) as disk:
            fcntl.flock(disk, fcntl.LOCK_EX | fcntl.LOCK_NB)
            self.assertEqual(self.invoke_pair("--prepare"), (2, "writer_active"))
        self.assertEqual(os.listdir(self.mount) + os.listdir(self.backup), [])

    def test_pair_rechecks_inventory_before_first_write(self):
        def changed(left, right):
            self.number.return_value = self.device + 1
        with patch.object(prepare, "separate", changed):
            self.assertEqual(self.invoke_pair("--prepare"), (2, "wrong_device"))
        self.assertEqual(os.listdir(self.mount) + os.listdir(self.backup), [])

    def test_pair_prepare_retains_both_locks_and_verifies_layouts(self):
        original = guard.write_synced
        def observe(*args):
            for path in (self.mount, self.backup):
                with prepare.host_volume.directory(path) as disk, self.assertRaises(BlockingIOError):
                    fcntl.flock(disk, fcntl.LOCK_EX | fcntl.LOCK_NB)
            original(*args)
        with patch.object(prepare, "separate"), patch.object(guard, "write_synced", observe):
            self.assertEqual(self.invoke_pair("--prepare"), (0, "pair_prepared"))
        for volume in (self.args, self.target):
            with guard._checked(volume.mount, volume.volume_id, 1, "initial"):
                self.assertEqual(os.listdir(volume.mount / "ghost/work"), [])
        self.assertEqual(self.invoke_pair("--prepare"), (2, "volume_not_blank"))

    def test_pair_error_on_second_write_preserves_first_and_blocks_retry(self):
        original = guard.write_synced
        def fail_second(parent, name, data):
            if data == (self.target.volume_id + "\n").encode():
                raise OSError()
            original(parent, name, data)
        with patch.object(prepare, "separate"), patch.object(guard, "write_synced", fail_second):
            self.assertEqual(self.invoke_pair("--prepare"), (2, "preparation_refused"))
        self.assertEqual((self.base / "volume-id").read_text(), self.args.volume_id + "\n")
        self.assertEqual(os.listdir(self.backup / "ghost"), ["work"])
        self.assertEqual(self.invoke_pair("--prepare"), (2, "volume_not_blank"))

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
