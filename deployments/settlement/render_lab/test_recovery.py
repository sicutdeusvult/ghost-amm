"""Non-root local checks for the Render lab. No managed disk or network needed."""
from contextlib import ExitStack
import base64
import fcntl
import json
import os
from pathlib import Path
import stat
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import recovery as r


@unittest.skipIf(not os.geteuid(), 'the managed storage check refuses root')
class Recovery(unittest.TestCase):
    def setUp(self):
        stack = ExitStack()
        self.addCleanup(stack.close)
        self.base = Path(stack.enter_context(tempfile.TemporaryDirectory())).resolve()
        self.worker, self.vault = self.base / 'worker', self.base / 'vault'
        for root in (self.worker, self.vault):
            root.mkdir(mode=0o700)
        self.state = self.worker / r.STATE
        self.backup = self.vault / r.VAULT
        self.key = os.urandom(32)
        self.calls = []

    def request(self, req):
        self.calls.append(req)
        return r.vault(self.vault, req)

    def exercise(self, call=None):
        return r.exercise(self.worker, call or self.request, self.key)

    def test_round_trip_restart_and_limited_public_result(self):
        result = self.exercise()
        self.assertEqual(result, dict(
            synthetic=True, generation=2, resumed=False, encrypted_files_verified=7,
            changed_archive_rejected=True, quarantine_verified=True, rollback_rejected=True,
            production_storage_qualified=False, release='BLOCKED'))
        self.assertEqual([x['op'] for x in self.calls], ['get', 'append', 'get', 'append', 'get', 'first'])
        for root, names in ((self.state, {'receipt-1', 'receipt-2'}),
                            (self.backup, {'archive-1', 'archive-2'})):
            self.assertEqual(set(os.listdir(root)), names)
            for path in root.iterdir():
                self.assertEqual(stat.S_IMODE(path.stat().st_mode), 0o600)
                raw = path.read_bytes()
                self.assertNotIn(self.key, raw)
                self.assertNotIn(b'start\t0\ttest', raw)
                self.assertEqual(path.stat().st_nlink, 1)
                if root == self.state:
                    self.assertEqual(len(raw), 64)
        self.assertNotIn(self.key.hex(), json.dumps(self.calls))
        self.assertNotIn(base64.b64encode(self.key).decode('ascii'), json.dumps(self.calls))
        self.calls.clear()
        before = {p: p.read_bytes() for root in (self.state, self.backup) for p in root.iterdir()}
        self.assertEqual(self.exercise(), dict(result, resumed=True))
        self.assertEqual([x['op'] for x in self.calls], ['get', 'first'])
        self.assertTrue(all(p.read_bytes() == value for p, value in before.items()))

    def test_interruption_before_upload_retries_only_original_ciphertext(self):
        def stop(req):
            if req['op'] == 'append':
                raise TimeoutError
            return self.request(req)

        with self.assertRaises(TimeoutError):
            self.exercise(stop)
        blob = (self.state / 'pending-1').read_bytes()[32:]
        self.assertEqual(os.listdir(self.backup), [])
        self.assertTrue(self.exercise()['resumed'])
        self.assertEqual((self.backup / 'archive-1').read_bytes()[32:], blob)
        self.assertFalse((self.state / 'pending-1').exists())

    def test_lost_second_upload_ack_reuses_verified_generation(self):
        def lost(req):
            result = self.request(req)
            if req.get('generation') == 2:
                raise TimeoutError
            return result

        with self.assertRaises(TimeoutError):
            self.exercise(lost)
        self.assertEqual(set(os.listdir(self.state)), {'pending-2', 'receipt-1'})
        staged = self.calls[-1]
        stored = (self.backup / 'archive-2').stat().st_ino
        self.assertTrue(self.exercise()['resumed'])
        self.assertEqual([x for x in self.calls if x.get('generation') == 2], [staged, staged])
        self.assertEqual(stored, (self.backup / 'archive-2').stat().st_ino)
        self.assertEqual(set(os.listdir(self.state)), {'receipt-1', 'receipt-2'})

    def test_restart_after_receipt_before_cleanup(self):
        unlink = os.unlink

        def fail(name, **kwargs):
            if name == 'pending-2':
                raise OSError
            return unlink(name, **kwargs)

        with patch.object(os, 'unlink', side_effect=fail), self.assertRaises(OSError):
            self.exercise()
        self.assertEqual(set(os.listdir(self.state)), {'receipt-1', 'receipt-2', 'pending-2'})
        self.calls.clear()
        self.assertTrue(self.exercise()['resumed'])
        self.assertEqual(set(os.listdir(self.state)), {'receipt-1', 'receipt-2'})
        self.assertNotIn('append', [r['op'] for r in self.calls])

    def test_roll_back_worker_or_vault_fails_closed(self):
        self.exercise()
        for path in (self.state / 'receipt-2', self.backup / 'archive-2'):
            held = self.base / 'displaced'
            path.rename(held)
            self.calls.clear()
            with self.assertRaisesRegex(r.guard.Hold, 'lab_split_state'):
                self.exercise()
            self.assertNotIn('append', [r['op'] for r in self.calls])
            held.rename(path)

    def test_rolled_back_head_rejected_before_restore(self):
        self.exercise()
        old = self.request({'op': 'first'})
        with patch.object(r.drill, '_recover') as recover, self.assertRaises(r.guard.Hold):
            self.exercise(lambda req: old)
        recover.assert_not_called()

    def test_bad_ack_or_corrupted_readback_cannot_publish_receipt(self):
        def wrong_ack(req):
            response = self.request(req)
            if req['op'] == 'append':
                response['generation'] = True
            return response

        with self.assertRaisesRegex(r.guard.Hold, 'lab_ack'):
            self.exercise(wrong_ack)
        self.assertEqual(os.listdir(self.state), ['pending-1'])
        self.flip(self.backup / 'archive-1')
        with self.assertRaisesRegex(r.guard.Hold, 'lab_stale_archive'):
            self.exercise()
        self.assertEqual(os.listdir(self.state), ['pending-1'])

    @staticmethod
    def flip(path):
        data = path.read_bytes()
        path.write_bytes(data[:-1] + bytes([data[-1] ^ 1]))

    def test_wrong_secret_tamper_and_corrupt_chain(self):
        self.exercise()
        with self.assertRaisesRegex(r.guard.Hold, 'lab_receipt'):
            r.exercise(self.worker, self.request, os.urandom(32))
        for path in (self.backup / 'archive-1', self.backup / 'archive-2',
                     self.state / 'receipt-1', self.state / 'receipt-2'):
            self.flip(path)
            with self.assertRaises(r.guard.Hold):
                self.exercise()
            self.flip(path)
        self.assertEqual(self.exercise()['encrypted_files_verified'], 7)

    def test_vault_accepts_only_identical_latest_retry(self):
        self.exercise()
        first, last = [c for c in self.calls if c['op'] == 'append']
        self.assertEqual(self.request(last)['generation'], 2)
        for req in (first, dict(last, archive=first['archive']), dict(last, unexpected=True),
                    dict(last, previous='00'*32), dict(first, generation=True),
                    dict(last, archive='a' * 32768), dict(last, op='delete'),
                    {'op': 'get', 'extra': True}):
            with self.assertRaises(r.guard.Hold):
                self.request(req)
        self.assertTrue(self.exercise()['resumed'])

    def test_staged_tamper_blocks_retry(self):
        def stop(req):
            if req['op'] == 'append':
                raise TimeoutError
            return self.request(req)

        with self.assertRaises(TimeoutError):
            self.exercise(stop)
        self.flip(self.state / 'pending-1')
        self.calls.clear()
        with self.assertRaisesRegex(r.guard.Hold, 'lab_pending'):
            self.exercise()
        self.assertEqual(self.calls, [])

    def test_wrong_mount_stale_file_and_privilege(self):
        self.assertIsNone(r.check_mount(self.worker))
        self.assertEqual(os.listdir(self.worker), [])
        with patch.object(os, 'geteuid', return_value=0), self.assertRaises(r.guard.Hold):
            self.exercise()
        with patch.object(r, 'MOUNT', self.worker), self.assertRaisesRegex(r.guard.Hold, 'lab_mount'):
            self.exercise()
        self.worker.chmod(0o750)
        with self.assertRaisesRegex(r.guard.Hold, 'lab_private_scratch'):
            self.exercise()
        self.worker.chmod(0o700)
        (self.worker / 'sentinel').write_bytes(b'untouched')
        with self.assertRaisesRegex(r.guard.Hold, 'lab_unexpected_files'):
            self.exercise()
        self.assertEqual(os.listdir(self.worker), ['sentinel'])
        self.assertEqual((self.worker / 'sentinel').read_bytes(), b'untouched')
        self.assertEqual(self.calls, [])

    def test_setgid_managed_parent_and_symlink_refusal(self):
        for root in (self.worker, self.vault):
            root.chmod(0o2700)
        self.exercise()
        self.assertEqual(stat.S_IMODE(self.worker.stat().st_mode), 0o2700)
        link = self.base / 'symlink'
        link.symlink_to(self.worker)
        with self.assertRaises(OSError):
            r.exercise(link, self.request, self.key)
        victim = self.state / 'receipt-1'
        victim.rename(self.base / 'receipt')
        victim.symlink_to(self.base / 'receipt')
        with self.assertRaises(OSError):
            self.exercise()

    def test_worker_and_vault_are_exclusively_locked(self):
        for root in (self.worker, self.vault):
            fd = os.open(root, r.guard.DIR)
            try:
                fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
                with self.assertRaisesRegex(r.guard.Hold, 'lab_writer_active'):
                    self.exercise()
            finally:
                os.close(fd)
        self.exercise()

    def test_short_write_and_no_overwrite(self):
        with r._store(self.worker, r.STATE) as fd:
            with patch.object(os, 'link', side_effect=PermissionError), self.assertRaises(PermissionError):
                r._publish(fd, 'file', b'unsupported')
            self.assertEqual(os.listdir(fd), [])
            with patch.object(os, 'write', return_value=1), self.assertRaisesRegex(
                    r.guard.Hold, 'lab_short_write'):
                r._publish(fd, 'file', b'new')
            self.assertEqual(os.listdir(fd), [])
            r._publish(fd, 'file', b'first')
            with self.assertRaises(FileExistsError):
                r._publish(fd, 'file', b'overwrite')
            self.assertEqual((self.state / 'file').read_bytes(), b'first')


if __name__ == '__main__':
    unittest.main()
