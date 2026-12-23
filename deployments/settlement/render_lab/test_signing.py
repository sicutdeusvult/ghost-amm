"""Disposable signer protocol checks. No external keys or transaction encoding."""
import fcntl
import json
import os
from pathlib import Path
import stat
import sys
import tempfile
import unittest
from unittest.mock import patch

from cryptography.exceptions import InvalidSignature

sys.path.insert(0, str(Path(__file__).resolve().parent))
import signing as lab


@unittest.skipIf(os.geteuid() == 0, 'use an unprivileged test user')
class SignerTests(unittest.TestCase):
    def setUp(self):
        work = tempfile.TemporaryDirectory()
        self.addCleanup(work.cleanup)
        self.root = Path(work.name).resolve()
        self.dir = self.root / lab.FOLDER
        self.request = dict(op='reserve', intent='fill', slot=1)

    def call(self, request):
        return json.loads(json.dumps(lab.respond(self.root, request)))

    def test_lost_reply_and_reopen(self):
        self.root.chmod(0o2700)
        original = self.call(self.request)
        self.assertFalse(original['resumed'])
        self.assertEqual(self.call(self.request), dict(original, resumed=True))
        recovered = lab.exercise(self.call)
        self.assertTrue(recovered['resumed'])
        self.assertEqual(recovered['reservations'], 1)
        self.assertEqual(lab.exercise(self.call, recovered['signer_id']), recovered)
        self.assertNotIn((self.dir / 'fixture').read_bytes().hex(), json.dumps(original))
        self.assertEqual(stat.S_IMODE(self.root.stat().st_mode), 0o2700)
        self.assertEqual(stat.S_IMODE(self.dir.stat().st_mode), 0o700)

    def test_unacceptable_requests_leave_disk_untouched(self):
        for value in (None, [], {}, {'op': 'sign'}, {'slot': True}, {'slot': 1.0}, {'slot': -1},
                      {'slot': 2}, {'intent': 'refund'}, {'intent': 'payment'}, {'message': 'test'}):
            req = dict(self.request, **value) if value else value
            self.assertEqual(self.call(req), {'refused': 'policy'})
        self.assertFalse(self.dir.exists())

    def test_conflict_lock_and_replaced_identity(self):
        self.assertFalse(lab.exercise(self.call)['resumed'])
        self.assertEqual(self.call(dict(self.request, intent='refund')), {'refused': 'duplicate'})
        with self.assertRaisesRegex(lab.guard.Hold, 'signer_replaced'):
            lab.exercise(self.call, '00' * 32)
        lock = os.open(self.dir, lab.guard.DIR)
        self.addCleanup(os.close, lock)
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        with self.assertRaises(BlockingIOError):
            self.call(self.request)

    def test_interrupted_publication_never_issues_again(self):
        with patch.object(os, 'rename', side_effect=OSError()), self.assertRaises(OSError):
            self.call(self.request)
        self.assertTrue((self.dir / 'pending').exists())
        with self.assertRaisesRegex(lab.guard.Hold, 'signer_inventory'):
            self.call(self.request)
        self.assertFalse((self.dir / 'receipt').exists())

    def test_cached_receipt_must_still_sync(self):
        first = self.call(self.request)
        with patch.object(os, 'fsync', side_effect=OSError()), self.assertRaises(OSError):
            self.call(self.request)
        self.assertEqual(self.call(self.request), dict(first, resumed=True))

    def test_altered_signature_and_extra_link(self):
        self.call(self.request)
        receipt = self.dir / 'receipt'
        receipt.write_bytes(bytes(64))
        with self.assertRaises(InvalidSignature):
            self.call(self.request)
        os.link(receipt, self.root / 'alias')
        with self.assertRaisesRegex(lab.guard.Hold, 'unsafe_file'):
            self.call(self.request)
        receipt.unlink()
        with self.assertRaisesRegex(lab.guard.Hold, 'signer_inventory'):
            self.call(self.request)

    def test_client_rejects_bad_signature_and_false_retry(self):
        original = self.call(self.request)
        with self.assertRaises(InvalidSignature):
            lab.exercise(lambda _: dict(original, signature='00' * 64))
        with self.assertRaisesRegex(lab.guard.Hold, 'signer_retry'):
            lab.exercise(lambda _: original)

    def test_symlink_refused(self):
        self.dir.symlink_to(self.root)
        with self.assertRaises(OSError):
            self.call(self.request)

    def test_refuse_initialization_beside_unrelated_data(self):
        (self.root / 'foreign').write_bytes(b'other')
        with self.assertRaisesRegex(lab.guard.Hold, 'signer_wrong_disk'):
            self.call(self.request)
        self.assertEqual(os.listdir(self.root), ['foreign'])


if __name__ == '__main__':
    unittest.main()
