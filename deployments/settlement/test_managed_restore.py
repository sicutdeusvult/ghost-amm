"""Local synthetic-only tests for the managed Render disk exercise."""
import errno
import fcntl
import os
from pathlib import Path
import stat
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import managed_restore as drill


@unittest.skipIf(os.geteuid() == 0, 'synthetic exercise requires a non-root user')
class ManagedRestore(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.disk = Path(tmp.name).resolve()
        self.fd = os.open(self.disk, drill.guard.DIR)
        self.addCleanup(os.close, self.fd)
        fcntl.flock(self.fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        self.pin = 'ab' * 32
        self.prior = self.disk / 'previous-checkpoint'
        self.prior.write_bytes(b'unchanged')
        self.addCleanup(self.unchanged)

    def unchanged(self):
        self.assertEqual(os.listdir(self.fd), [self.prior.name])
        self.assertEqual(self.prior.read_bytes(), b'unchanged')

    def test_round_trip_on_same_mount_with_no_named_archive(self):
        roots, blobs = [], []
        fixture, read = drill.codec.fixture, os.pread

        def capture(path):
            roots.append(path)
            return fixture(path)

        def verify(fd, length, offset):
            self.assertFalse(roots[-1].exists())
            self.unchanged()
            self.assertEqual(os.fstat(fd).st_nlink, 0)
            self.assertEqual(drill.guard.mount_id(fd), drill.guard.mount_id(self.fd))
            blobs.append(read(fd, length, offset))
            return blobs[-1]

        with patch.object(drill.codec, 'fixture', capture), patch.object(os, 'pread', verify):
            for _ in range(2):
                result = drill.exercise(self.fd, self.pin)
                self.assertEqual(result, dict(encrypted_restore_checked=True, encrypted_files_verified=7,
                                              changed_archive_rejected=True, quarantine_verified=True))
        self.assertNotEqual(blobs[0], blobs[1])
        for data in blobs:
            self.assertNotIn(b'start\t0\ttest', data)
            self.assertNotIn(self.pin.encode(), data)

    def test_inherited_setgid_only_cleared_on_private_scratch(self):
        with tempfile.TemporaryDirectory() as group:
            parent = Path(group).resolve()
            parent.chmod(0o2700)
            before = self.disk.stat().st_mode
            with patch.object(tempfile, 'gettempdir', return_value=str(parent)):
                result = drill.exercise(self.fd, self.pin)
            self.assertEqual(result['encrypted_files_verified'], 7)
            self.assertTrue(result['quarantine_verified'])
            self.assertEqual(stat.S_IMODE(parent.stat().st_mode), 0o2700)
            self.assertEqual(os.listdir(parent), [])
            self.assertEqual(self.disk.stat().st_mode, before)

    def test_unexpected_scratch_permissions_still_refused(self):
        create = tempfile.TemporaryDirectory

        def unexpected(*args, **kwargs):
            folder = create(*args, **kwargs)
            os.chmod(folder.name, 0o750)
            return folder

        with patch.object(tempfile, 'TemporaryDirectory', side_effect=unexpected), \
                patch.object(os, 'fchmod') as change, \
                self.assertRaisesRegex(drill.guard.Hold, 'unsafe_mode'):
            drill.exercise(self.fd, self.pin)
        change.assert_not_called()

    def test_requires_pin_and_held_disk(self):
        for invalid in [None, '0' * 64, 'x' * 64, 'ab' * 31]:
            with self.assertRaisesRegex(drill.guard.Hold, 'restore_inputs'):
                drill.exercise(self.fd, invalid)
        fcntl.flock(self.fd, fcntl.LOCK_UN)
        with self.assertRaisesRegex(drill.guard.Hold, 'lock_lost'):
            drill.exercise(self.fd, self.pin)

    def test_plaintext_never_staged_under_disk(self):
        with patch.object(tempfile, 'gettempdir', return_value=str(self.disk)), \
                self.assertRaisesRegex(drill.guard.Hold, 'restore_scratch'):
            drill.exercise(self.fd, self.pin)

    def test_no_named_fallback(self):
        real = os.open

        def unsupported(name, flags, *args, **kwargs):
            if flags & os.O_TMPFILE == os.O_TMPFILE:
                raise OSError(errno.EOPNOTSUPP, 'unsupported')
            return real(name, flags, *args, **kwargs)

        with patch.object(os, 'open', unsupported), self.assertRaises(OSError) as exc:
            drill.exercise(self.fd, self.pin)
        self.assertEqual(exc.exception.errno, errno.EOPNOTSUPP)

    def test_corrupt_readback_fails_before_decryption(self):
        with patch.object(os, 'pread', return_value=b'wrong'), \
                patch.object(drill.codec, 'restore') as restore, \
                self.assertRaisesRegex(drill.guard.Hold, 'archive_readback'):
            drill.exercise(self.fd, self.pin)
        restore.assert_not_called()

    def test_failed_mismatch_check_cannot_report_success(self):
        with patch.object(drill.codec, 'restore', return_value=None), \
                self.assertRaisesRegex(drill.guard.Hold, 'restore_mismatch'):
            drill.exercise(self.fd, self.pin)

    def test_missing_quarantine_fails(self):
        restore = drill.codec.restore

        def incomplete(base, *args):
            restore(base, *args)
            (base / 'quarantine' / drill.guard.PENDING).unlink()

        with patch.object(drill.codec, 'restore', incomplete), \
                self.assertRaisesRegex(drill.guard.Hold, 'restore_hold'):
            drill.exercise(self.fd, self.pin)


if __name__ == '__main__':
    unittest.main()
