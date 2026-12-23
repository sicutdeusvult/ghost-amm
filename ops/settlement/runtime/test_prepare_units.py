"""Use disposable approvals and a temporary directory. Never run or install a unit."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import stat
import subprocess
import sys
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import patch

from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from cryptography.hazmat.primitives.serialization import Encoding, PublicFormat

sys.path.insert(0, str(Path(__file__).resolve().parent))
import prepare_units as p
from test_supervisor import release


class PrepareUnits(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.out = Path(temp.name).resolve()
        self.plan = release()
        self.raw = json.dumps(self.plan).encode('ascii')
        self.fixed = {'release.json': self.raw, 'review.txt': b'test'}
        for role in ('owner', 'reviewer'):
            key = Ed25519PrivateKey.generate()
            self.fixed[role + '.pub'] = key.public_key().public_bytes(Encoding.Raw, PublicFormat.Raw)
            self.fixed[role + '.sig'] = key.sign(p.s.DOMAIN + self.raw)
        self.uids = {'ghost': 1001, 'ghost-signer': 1002}
        self.clock = self.apply(p.time, 'time', return_value=299)
        self.apply(p, 'administrator')
        self.apply(p, 'OUT', new=self.out)
        self.apply(p.s, 'CONFIG', new=self.out)
        self.apply(p.s, 'fixed', side_effect=self.fixed.__getitem__)
        self.apply(p.pwd, 'getpwnam', side_effect=lambda n: SimpleNamespace(pw_uid=self.uids[n]))
        self.apply(p.s.artifacts, '_paths', return_value={})
        self.measure = self.apply(p.s.artifacts, '_measure', return_value=self.plan['pins'])

    def apply(self, obj, name, **options):
        mock = patch.object(obj, name, **options)
        self.addCleanup(mock.stop)
        return mock.start()

    def test_exact_files_and_policy(self):
        dst = p.prepare()
        self.assertEqual(dst, self.out / ('ghost-units-' + hashlib.sha256(self.raw).hexdigest()))
        self.assertEqual(set(os.listdir(dst)), {p.WORKER, p.SIGNER, p.INIT, 'fee-signer.env'})
        self.assertEqual(stat.S_IMODE(dst.stat().st_mode), 0o700)
        for file in dst.iterdir():
            self.assertEqual(stat.S_IMODE(file.stat().st_mode), 0o600)
        self.assertEqual((dst / 'fee-signer.env').read_text().splitlines(), [
            'GHOST_WORKER_UID=1001', 'GHOST_FEE_PAYER=' + self.plan['fee_payer'],
            'GHOST_SIGNER_MINT=' + self.plan['mint'], 'GHOST_SIGNER_CAP=6', 'GHOST_SIGNER_UNTIL=300'])
        init = (dst / p.INIT).read_text().splitlines()
        self.assertIn('Type=oneshot', init)
        self.assertEqual([v for v in init if v.startswith('Exec')],
                         ['ExecStart=/opt/ghost/bin/ghost-fee-signer --initialize'])
        self.assertNotIn('[Install]', init)
        for line in (dst / p.SIGNER).read_text().splitlines():
            if not line.startswith(('Type=', 'Description=', 'Exec')):
                self.assertIn(line, init)

    def test_no_replacement_or_partial_directory(self):
        dst = p.prepare()
        (dst / 'keep').write_bytes(b'existing')
        with self.assertRaises(p.s.guard.Hold):
            p.prepare()
        self.assertEqual((dst / 'keep').read_bytes(), b'existing')
        self.assertEqual(list(self.out.iterdir()), [dst])

    def test_signatures_and_review_verified_before_output(self):
        self.fixed['review.txt'] += b'!'
        with self.assertRaises(p.s.guard.Hold):
            p.prepare()
        self.fixed['review.txt'] = b'test'
        self.fixed['reviewer.sig'] = self.fixed['owner.sig']
        with self.assertRaises(InvalidSignature):
            p.prepare()
        self.assertFalse(os.listdir(self.out))

    def test_accounts_and_pins(self):
        for who in (0, 1002):
            self.uids['ghost'] = who
            with self.assertRaises(p.s.guard.Hold):
                p.prepare()
        self.uids['ghost'] = 1001
        self.measure.return_value = dict(self.plan['pins'], signer='00' * 32)
        with self.assertRaises(p.s.guard.Hold):
            p.prepare()
        self.assertFalse(os.listdir(self.out))

    def test_expiry_during_preparation_and_stop_flag(self):
        self.clock.side_effect = [299, 300]
        with self.assertRaises(p.s.guard.Hold):
            p.prepare()
        self.assertFalse(os.listdir(self.out))
        (self.out / 'STOP').touch()
        with self.assertRaises(p.s.guard.Hold):
            p.prepare()
        self.assertEqual(os.listdir(self.out), ['STOP'])

    def test_local_prover_units_separate_network_and_uid(self):
        files = p.units(local=True)
        for name in p.s.LOCAL_UNITS:
            self.assertEqual(hashlib.sha256(files[name]).hexdigest(), p.s.local_profile()['services'][name])
        for directive in (b'BindsTo=', b'After='):
            self.assertIn(directive + b'ghost-local-spp.service ghost-spp-proxy.socket', files[p.WORKER])
        for name in ('ghost-local-spp.service', 'ghost-spp-proxy.service'):
            self.assertIn(b'PrivateNetwork=yes', files[name])
            self.assertIn(b'User=ghost-prover', files[name])
        self.assertIn(b'JoinsNamespaceOf=ghost-local-spp.service', files['ghost-spp-proxy.service'])
        self.assertIn(b'SocketMode=0600', files['ghost-spp-proxy.socket'])
        self.assertIn(b'ListenStream=/run/ghost-spp.sock', files['ghost-spp-proxy.socket'])
        self.assertNotIn(b'ghost-local-spp.service', p.units()[p.WORKER])

    def test_unreviewed_template(self):
        with patch.object(Path, 'read_bytes', return_value=b'unreviewed'), self.assertRaises(p.s.guard.Hold):
            p.prepare()
        self.assertFalse(os.listdir(self.out))

    @unittest.skipUnless(shutil.which('systemd-analyze') and Path('/tmp').is_dir(),
                         'systemd-analyze and its temporary directory required')
    def test_systemd_accepts_all_three_units(self):
        dst = p.prepare()
        files = [dst / name for name in (p.INIT, p.SIGNER, p.WORKER)]
        for path in files[:2]:
            path.write_text(path.read_text().replace('/opt/ghost/bin/ghost-fee-signer', '/usr/bin/true'))
        subprocess.run(['systemd-analyze', 'verify', *files], check=True)


if __name__ == '__main__':
    unittest.main()
