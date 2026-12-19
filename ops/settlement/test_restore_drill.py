"""Private temporary files only. No user paths, signing material or network."""
from dataclasses import replace
import fcntl
import json
import os
from pathlib import Path
import shutil
import signal
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import restore_drill as r


class RestoreTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.base = Path(temp.name).resolve()
        self.source = self.base / 'source'
        self.archive = self.base / 'vault' / r.ARCHIVE
        self.out = self.base / 'quarantine'
        self.cp = r.fixture(self.base)
        self.key = r.AESGCM.generate_key(bit_length=256)

    def seal(self):
        return r.seal(self.base, self.key, self.cp)

    def restore(self, pin, checkpoint=None):
        r.restore(self.base, self.key, checkpoint or self.cp, pin)

    def test_loss_of_source_then_quarantined_restore(self):
        contents = {p.relative_to(self.source): p.read_bytes()
                    for p in self.source.rglob('*') if p.is_file()}
        pin = self.seal()
        raw = self.archive.read_bytes()
        self.assertEqual(self.archive.stat().st_mode & 0o777, 0o600)
        self.assertNotIn(self.key, raw)
        self.assertNotIn(self.cp.review.genesis.encode(), raw)
        self.assertNotIn(contents[Path('store/journal.tsv')], raw)
        shutil.rmtree(self.source)
        self.assertIsNone(self.restore(pin))
        for path, data in contents.items():
            self.assertEqual((self.out / path).read_bytes(), data)
            self.assertEqual((self.out / path).stat().st_mode & 0o777, 0o600)
        self.assertEqual((self.out / r.guard.PENDING).read_bytes(), r.guard.BARRIER)
        self.assertTrue((self.out / 'delivery/pending.json').is_dir())
        with r.admission._delivery_lock(self.out / 'delivery') as lock:
            with self.assertRaisesRegex(r.Hold, 'delivery_pending'):
                r.admission._check_delivery(lock, self.cp.review)
        book = r.limits.inspect(self.out / 'limits', self.cp.review.policy)
        self.assertTrue(book.halted)
        self.assertEqual((book.unresolved, book.outstanding), (1, 4))
        with self.assertRaises(r.Hold):
            self.restore(pin)

    def test_worker_and_admission_locks(self):
        for name in ('delivery', 'store', 'limits'):
            with self.subTest(name=name):
                fd = os.open(self.source/name, r.guard.DIR)
                try:
                    fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
                    with self.assertRaises(r.Hold):
                        self.seal()
                    self.assertFalse(self.archive.exists())
                finally:
                    os.close(fd)

    def test_pending_delivery_and_incomplete_store_refused(self):
        for name in ('delivery/pending.json', 'store/.claims.txt.next',
                     'limits/limits.pending', 'identity', 'state', 'control-token'):
            with self.subTest(name=name):
                entry = self.source / name
                entry.touch(0o600)
                with self.assertRaises(r.Hold):
                    self.seal()
                entry.unlink()
        (self.source/'store/claims.txt').unlink()
        with self.assertRaises(r.Hold):
            self.seal()
        self.assertFalse(self.archive.exists())

    def test_symlink_hardlink_and_public_modes(self):
        claims = self.source/'store/claims.txt'
        saved = claims.rename(self.base/'original')
        claims.symlink_to(saved)
        with self.assertRaises(r.Hold):
            self.seal()
        claims.unlink()
        os.link(saved, claims)
        with self.assertRaises(r.Hold):
            self.seal()
        saved.unlink()
        claims.chmod(0o644)
        with self.assertRaises(r.Hold):
            self.seal()
        self.assertFalse(self.archive.exists())

    def test_unhalted_intake_rejected_even_with_matching_snapshot(self):
        path = self.source / 'limits'
        shutil.rmtree(path)
        r.limits.initialize(path, self.cp.review.policy)
        review = replace(self.cp.review, limits_sha256=r.digest((path/r.limits.STATE).read_bytes()))
        with self.assertRaisesRegex(r.Hold, 'limits_not_frozen'):
            r.seal(self.base, self.key, replace(self.cp, review=review))
        self.assertFalse(self.archive.exists())

    def test_corruption_even_with_new_local_digest(self):
        path = self.source / 'store/record.bin'
        raw = path.read_bytes()
        for changed in (raw[:-1], raw[:-1]+bytes([raw[-1] ^ 1])):
            path.write_bytes(changed)
            store = dict(self.cp.store)
            store[path.name] = r.digest(changed)
            with self.assertRaisesRegex(r.Hold, 'incomplete_record|frame_digest'):
                r.seal(self.base, self.key, replace(self.cp, store=tuple(store.items())))

    def test_plaintext_change_at_publication_is_refused(self):
        original = r.guard.write_synced
        def change(*args):
            original(*args)
            (self.source / 'store/claims.txt').write_bytes(b'')
        with patch.object(r.guard, 'write_synced', side_effect=change), self.assertRaises(r.Hold):
            self.seal()
        self.assertFalse(self.archive.exists())
        self.assertTrue((self.base / 'vault/.sealing').exists())
        with self.assertRaises(r.Hold):
            self.seal()

    def test_authenticated_ciphertext_mutation_and_wrong_key(self):
        pin = self.seal()
        with self.assertRaises(r.Hold):
            r.restore(self.base, r.AESGCM.generate_key(bit_length=256), self.cp, pin)
        original = self.archive.read_bytes()
        for case in (original[:-1], original+b'0', bytes([original[0]^1])+original[1:],
                     original[:-1]+bytes([original[-1]^1])):
            self.archive.write_bytes(case)
            with self.assertRaisesRegex(r.Hold, 'archive_changed'):
                self.restore(pin)
            # Even replacing the public checksum cannot authorize changed bytes.
            with self.assertRaisesRegex(r.Hold, 'restore_drill_refused'):
                self.restore(r.digest(case))
        self.assertFalse(self.out.exists())
        self.assertFalse((self.base / '.restoring').exists())

    def test_older_generation_and_wrong_volume_or_review_refused(self):
        pin = self.seal()
        review = self.cp.review
        genesis = '1'*31+'7'
        policy = replace(review.policy, scope_sha256=r.admission.scope_sha256(
            genesis, review.market, review.review_sha256))
        other = replace(review, genesis=genesis, policy=policy)
        for cp in (replace(self.cp, generation=2), replace(self.cp, volume='ba'*32),
                   replace(self.cp, review=other),
                   replace(self.cp, review=replace(review, synthetic=False)),
                   replace(self.cp, review=replace(review, genesis=r.admission._MAINNET))):
            with self.assertRaises(r.Hold):
                self.restore(pin, cp)
        self.assertFalse(self.out.exists())

    def test_fail_closed_after_process_death(self):
        pin = self.seal()
        pid = os.fork()
        if pid == 0:
            try:
                def kill_before_publish(*args):
                    os.kill(os.getpid(), signal.SIGKILL)
                with patch.object(r, '_publish', kill_before_publish):
                    self.restore(pin)
            finally:
                os._exit(5)
        self.assertEqual(os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1]), -signal.SIGKILL)
        self.assertFalse(self.out.exists())
        self.assertTrue((self.base / '.restoring' / r.guard.PENDING).exists())
        with self.assertRaises(r.Hold):
            self.restore(pin)
        self.assertEqual(r.digest(self.archive.read_bytes()), pin)

    def test_no_overwrite_even_on_late_collision(self):
        pin = self.seal()
        first = self.archive.read_bytes()
        with self.assertRaises(r.Hold):
            self.seal()
        self.assertEqual(self.archive.read_bytes(), first)
        original = r._publish
        def collision(*args):
            self.out.mkdir(mode=0o700)
            original(*args)
        with patch.object(r, '_publish', collision), self.assertRaisesRegex(r.Hold, 'publish_refused'):
            self.restore(pin)
        self.assertEqual(list(self.out.iterdir()), [])

    def test_failed_parent_sync_leaves_quarantine_closed(self):
        pin = self.seal()
        original = os.fsync
        def sync(fd):
            if self.out.exists():
                raise OSError('synthetic disk failure')
            original(fd)
        with patch.object(os, 'fsync', sync), self.assertRaises(r.Hold):
            self.restore(pin)
        self.assertTrue((self.out/'delivery/pending.json').is_dir())
        with self.assertRaises(r.Hold):
            self.restore(pin)

    def test_cli_no_paths_or_sensitive_output(self):
        cmd = [sys.executable, '-I', '-B', r.__file__]
        result = subprocess.run(cmd, capture_output=True, check=True)
        self.assertEqual(json.loads(result.stdout), dict(synthetic=True, encrypted_restore_checked=True,
                         quarantined=True, worker_started=False, release='BLOCKED'))
        result = subprocess.run([*cmd, str(self.base)], capture_output=True)
        self.assertEqual(result.returncode, 1)
        self.assertEqual(result.stdout, b'Restore drill refused. Release remains blocked.\n')
        self.assertFalse(result.stderr)


if __name__ == '__main__':
    unittest.main()
