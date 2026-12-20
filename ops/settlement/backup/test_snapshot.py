"""Private temporary files and synthetic worker state. No wallet or RPC."""
from dataclasses import asdict, replace
import fcntl
import hashlib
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
import snapshot as snap
from snapshot import admission, codec, guard, limits
from test_guard import VolumeFixture


def populate(work, source_id, vault_id):
    """Match the Rust worker framing. The genesis string is a public test label."""
    market = '1' * 31 + '3'
    scope = hashlib.sha256(json.dumps(['ghost-mainnet-v1', admission._MAINNET, market, '44' * 32],
                                      separators=(',', ':')).encode('ascii')).hexdigest()
    policy = limits.Policy(scope, ('11' * 32,), 1, 21, 4, 6, 6, 8)
    limits.initialize(work / 'limits', policy)
    limits.reserve(work / 'limits', policy, 2, '22' * 32, '11' * 32, 4, 18)
    limits.halt(work / 'limits', policy)
    first = bytes(9)
    files = {'record.bin': len(first).to_bytes(4, 'little') + first +
             bytes.fromhex(codec.digest(bytes(32) + first)),
             'journal.tsv': b'start\t0\ttest\t-\n', 'addresses.txt': b'',
             'claims.txt': b'42' * 32 + b' creator\n'}
    wire = 'ab' * 32
    receipt = dict(genesis=admission._MAINNET, program=admission._PROGRAM, scope=market,
                   kind=25, schema=1, signature='1' * 63 + '2', wire_sha256=wire,
                   blockhash='1' * 31 + '6', first_slot=65, last_slot=249,
                   last_valid_block_height=320)
    raw = json.dumps(receipt, sort_keys=True, separators=(',', ':')).encode('ascii')
    with admission._delivery_lock(work) as root:
        with codec._directory(root, 'store', create=True) as store:
            for name, body in files.items():
                guard.write_synced(store, name, body)
        with codec._directory(root, 'delivery', create=True) as delivery:
            guard.write_synced(delivery, 'genesis', admission._MAINNET.encode('ascii'))
            guard.write_synced(delivery, f'finalized-{wire}.json', raw)
    return dict(schema=1, source_id=source_id, vault_id=vault_id, genesis=admission._MAINNET,
                generation=1, release_sha256='44' * 32, market=market, policy=asdict(policy),
                archives={wire: codec.digest(raw)}, store={n: codec.digest(b) for n, b in files.items()},
                limits_sha256=codec.digest((work / 'limits' / limits.STATE).read_bytes()))


def pipe(raw):
    read, write = os.pipe()
    try:
        assert len(raw) <= 4096 and os.write(write, raw) == len(raw)
    finally:
        os.close(write)
    return read


def invoke(key, conf, *args):
    a, b = pipe(key), pipe(json.dumps(conf).encode('ascii'))
    try:
        return subprocess.run([sys.executable, '-I', '-B', HERE / 'snapshot.py', *args,
                               '--key-fd', str(a), '--checkpoint-fd', str(b),
                               '--min-free-bytes', '1'], pass_fds=(a, b), env={},
                              capture_output=True, timeout=30)
    finally:
        os.close(a)
        os.close(b)


class ColdBackup(VolumeFixture, unittest.TestCase):
    def setUp(self):
        super().setUp()
        self.isolated()
        self.vault_id, self.target_id = 'cd' * 16, 'ef' * 16

        def volume(identity):
            tmp = tempfile.TemporaryDirectory()
            self.addCleanup(tmp.cleanup)
            path = Path(tmp.name).resolve()
            base = path / 'ghost'
            base.mkdir(mode=0o700)
            (base / 'work').mkdir(mode=0o700)
            (base / 'volume-id').write_text(identity + '\n')
            (base / 'volume-id').chmod(0o600)
            return path

        self.vault, self.target = volume(self.vault_id), volume(self.target_id)
        with guard.reserve_writer(*self.args):
            self.config = populate(self.work, self.id, self.vault_id)
        self.cp = self.plan()
        self.key = os.urandom(32)
        self.archive = self.vault / 'ghost/work' / self.cp.name
        self.dest = self.target / 'ghost/work/quarantine'

    def plan(self, **changes):
        return snap.checkpoint(json.dumps({**self.config, **changes}).encode())

    def seal(self, cp=None):
        with patch.object(snap, 'separate'):
            return snap.seal(self.mount, self.vault, cp or self.cp, self.key, 1)

    def restore(self, pin, cp=None, key=None):
        with patch.object(snap, 'separate'):
            return snap.restore(self.vault, self.target, self.target_id, cp or self.cp,
                                key or self.key, 1, pin)

    def test_cold_restore_after_source_loss(self):
        pin = self.seal()
        self.assertEqual(self.archive.stat().st_mode & 0o777, 0o600)
        self.assertNotIn(admission._MAINNET.encode(), self.archive.read_bytes())
        self.assertNotIn(self.key, self.archive.read_bytes())
        self.base.rename(self.mount / 'detached')
        self.assertEqual(self.restore(pin), 7)
        for folder, name, digest in self.cp.inventory():
            self.assertEqual(codec.digest((self.dest / folder / name).read_bytes()), digest)
        self.assertTrue((self.dest / 'delivery/pending.json').is_dir())
        self.assertEqual((self.dest / guard.PENDING).read_bytes(), guard.BARRIER)
        self.assertTrue(limits.inspect(self.dest / 'limits', self.cp.review.policy).halted)
        for mode in ('initial', 'restore'):
            with self.assertRaises(guard.Hold), guard.reserve_writer(self.target, self.target_id, 1, mode):
                self.fail('unexpected admission')
        with self.assertRaises(guard.Hold):
            self.restore(pin)

    def test_foreign_checkpoint_or_ciphertext(self):
        pin = self.seal()
        with self.assertRaises(guard.Hold):
            self.restore('cc' * 32)
        with self.assertRaises(snap.InvalidTag):
            self.restore(pin, key=os.urandom(32))
        with self.assertRaisesRegex(guard.Hold, 'policy_scope'):
            self.plan(release_sha256='55' * 32)
        scope = snap.scope_sha256(admission._MAINNET, self.config['market'], '55' * 32)
        with self.assertRaises(snap.InvalidTag):
            self.restore(pin, self.plan(release_sha256='55' * 32,
                                        policy={**self.config['policy'], 'scope_sha256': scope}))
        data = bytearray(self.archive.read_bytes())
        data[4] ^= 1
        self.archive.write_bytes(data)
        with self.assertRaises(snap.InvalidTag):
            self.restore(codec.digest(data))
        self.assertFalse((self.target / 'ghost' / guard.PENDING).exists())

    def test_stale_generation_refused_without_overwrite(self):
        pin = self.seal()
        with self.assertRaises(guard.Hold):
            self.seal()
        self.seal(self.plan(generation=2))
        self.assertEqual(codec.digest(self.archive.read_bytes()), pin)
        with self.assertRaises(guard.Hold):
            self.restore(pin)

    def test_wrong_device_or_busy_lock(self):
        with self.assertRaisesRegex(guard.Hold, 'same_or_nested_volume'):
            snap.seal(self.mount, self.vault, self.cp, self.key, 1)
        for path in (self.mount, self.vault, self.work, self.archive.parent,
                     *(self.work / name for name in snap.FOLDERS)):
            fd = os.open(path, guard.DIR)
            try:
                fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
                with self.assertRaises((guard.Hold, BlockingIOError)):
                    self.seal()
            finally:
                os.close(fd)
        self.assertFalse(self.archive.exists())

    def test_broken_inventory_or_submission_in_flight(self):
        for path in (self.work / 'store' / 'witness', self.work / 'delivery' / 'pending.json',
                     self.work / 'signer', self.work / 'limits' / 'limits.pending'):
            path.touch(mode=0o600)
            with self.assertRaises(guard.Hold):
                self.seal()
            path.unlink()
        (self.work / 'store' / 'claims.txt').write_bytes(b'bad\n')
        with self.assertRaises(guard.Hold):
            self.seal()
        with self.assertRaisesRegex(guard.Hold, 'invalid_snapshot_lines'):
            self.seal(self.plan(store={**self.config['store'], 'claims.txt': codec.digest(b'bad\n')}))
        self.assertFalse(self.archive.exists())

    def test_checkpoint_structure(self):
        for change in (dict(schema=True), dict(generation=False), dict(vault_id=self.id),
                       dict(store={}), dict(archives={'../../escape': '99' * 32}),
                       dict(genesis='1' * 31 + '2'), dict(unexpected='field')):
            with self.assertRaises(guard.Hold):
                self.plan(**change)
        with self.assertRaisesRegex(guard.Hold, 'duplicate_field'):
            snap.checkpoint(b'{"schema":1,"schema":1}')
        with self.assertRaisesRegex(guard.Hold, 'checkpoint_changed'):
            self.seal(replace(self.cp, generation=3))

    def test_bad_key_or_low_space(self):
        for key in (bytes(32), os.urandom(16), os.urandom(33)):
            with self.assertRaisesRegex(guard.Hold, 'key_format'):
                snap.seal(self.mount, self.vault, self.cp, key, 1)
        with self.assertRaisesRegex(guard.Hold, 'capacity'):
            snap.seal(self.mount, self.vault, self.cp, self.key, 2**64 - 1)
        self.assertFalse(self.archive.exists())

    def test_links_and_partial_archives_fail_closed(self):
        link = self.vault / 'lost+found'
        link.symlink_to(self.work)
        with self.assertRaises(guard.Hold):
            self.seal()
        link.unlink()
        journal = self.work / 'store' / 'journal.tsv'
        link = self.target / 'copy'
        link.hardlink_to(journal)
        with self.assertRaisesRegex(guard.Hold, 'unsafe_file'):
            self.seal()
        link.unlink()
        partial = self.archive.parent / '.sealing'
        partial.touch(mode=0o600)
        with self.assertRaises(guard.Hold):
            self.seal()
        self.assertTrue(partial.exists())
        self.assertFalse(self.archive.exists())

    def test_vault_permissions_and_foreign_state(self):
        self.archive.parent.chmod(0o750)
        with self.assertRaises(guard.Hold):
            self.seal()
        self.archive.parent.chmod(0o700)
        (self.work / 'delivery/genesis').write_bytes(b'wrong')
        with self.assertRaises(guard.Hold):
            self.seal()
        (self.work / 'delivery/genesis').write_bytes(admission._MAINNET.encode())
        (self.base / guard.PENDING).unlink()
        with self.assertRaises(guard.Hold):
            self.seal()

    def test_interrupt_keeps_barrier_before_first_plaintext_write(self):
        pin = self.seal()
        original = guard.write_synced

        def interrupted(fd, name, raw):
            if name == 'genesis':
                raise OSError()
            original(fd, name, raw)

        with patch.object(guard, 'write_synced', interrupted), self.assertRaises(OSError):
            self.restore(pin)
        self.assertFalse(self.dest.exists())
        self.assertEqual((self.target / 'ghost' / guard.PENDING).read_bytes(), guard.BARRIER)
        with self.assertRaises(guard.Hold):
            self.restore(pin)

    def test_cli_rejects_regular_mount_without_disclosure(self):
        proc = invoke(self.key, self.config, 'seal', '--source', self.mount, '--vault', self.vault)
        self.assertEqual(proc.returncode, 2)
        self.assertEqual(proc.stderr, b'')
        self.assertEqual(json.loads(proc.stdout), dict(result='refused', worker_started=False,
                                                      release_authorized=False, release='BLOCKED'))
        with self.archive.parent.parent.joinpath('volume-id').open('rb') as f:
            with self.assertRaises(guard.Hold):
                snap.receive(f.fileno(), 64)


if __name__ == '__main__':
    unittest.main()
