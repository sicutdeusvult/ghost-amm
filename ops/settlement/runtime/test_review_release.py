"""Disposable supervisor fixtures only. No operator data or credentials."""
from contextlib import redirect_stderr, redirect_stdout
import hashlib
import io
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
import review_release as r
import test_supervisor as fixtures


class ReviewRelease(unittest.TestCase):
    def setUp(self):
        # Reuse the supervisor's short-lived in-memory, synthetic test vector.
        fixture = fixtures.Supervisor()
        self.addCleanup(fixture.doCleanups)
        fixture.setUp()
        self.raw, self.plan = fixture.raw, fixture.plan
        temp = tempfile.TemporaryDirectory(prefix='PRIVATE-')
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name).resolve()
        docs = {'release': self.raw, 'report': b'test', 'pins': json.dumps(self.plan['pins']).encode()}
        signed = {'reviewer-pub': fixture.keys[0], 'reviewer-sig': fixture.signatures[0],
                  'owner-pub': fixture.keys[1], 'owner-sig': fixture.signatures[1]}
        self.docs, self.signed = [], []
        for data, args in ((docs, self.docs), (signed, self.signed)):
            for name, blob in data.items():
                path = self.root / name
                path.write_bytes(blob)
                args.extend(['--' + name, str(path)])
        self.inspect = ['inspect', *self.docs]
        self.verify = ['verify', *self.docs, *self.signed]

    def check(self, args, success=False, now=299):
        with patch.object(r.time, 'time', return_value=now), redirect_stdout(io.StringIO()) as out, \
                redirect_stderr(io.StringIO()) as err:
            self.assertEqual(r.main(args), 0 if success else 2)
        self.assertEqual(err.getvalue(), '')
        self.assertNotIn('PRIVATE', out.getvalue())
        self.assertNotIn(self.plan['service_address'], out.getvalue())
        result = json.loads(out.getvalue())
        self.assertEqual(result['release'], 'BLOCKED')
        self.assertIs(result['release_authorized'], False)
        self.assertIs(result['checks_passed'], success)
        self.assertIs(result['signatures_verified'], success and args[0] == 'verify')
        if not success:
            self.assertIn('failed_stage', result)
            self.assertNotIn('payload_sha256', result)
        return result

    def test_exact_bytes_and_real_public_verification(self):
        def contents():
            return {f.name: f.read_bytes() for f in self.root.iterdir()}
        before = contents()
        with patch.object(r.s, 'run', side_effect=AssertionError), \
                patch.object(r.s, 'approval', side_effect=AssertionError), \
                patch.object(r.s.observer, '_read', side_effect=AssertionError):
            for args in (self.inspect, self.verify):
                result = self.check(args, True)
                self.assertEqual(result['release_sha256'], hashlib.sha256(self.raw).hexdigest())
                self.assertEqual(result['report_sha256'], hashlib.sha256(b'test').hexdigest())
                payload = b'ghost-settlement-release-v1\x00' + self.raw
                self.assertEqual(result['payload_sha256'], hashlib.sha256(payload).hexdigest())
        self.assertEqual(before, contents())

    def test_expiry_report_and_all_seven_measurements(self):
        for args in (self.inspect, self.verify):
            self.check(args, now=300)
            self.check(args, now=301)
        for key in self.plan['pins']:
            measured = {**self.plan['pins'], key: '98'*32}
            (self.root / 'pins').write_text(json.dumps(measured))
            for args in (self.inspect, self.verify):
                self.assertEqual(self.check(args)['failed_stage'], 'pins')
        (self.root / 'pins').write_text(json.dumps(self.plan['pins']))
        (self.root / 'report').write_bytes(b'test\n')
        self.check(self.inspect)
        self.check(self.verify)

    def test_role_separation_and_unchanged_payload(self):
        for ext in ('pub', 'sig'):
            a, b = self.root / ('reviewer-' + ext), self.root / ('owner-' + ext)
            x, y = a.read_bytes(), b.read_bytes()
            for first, second in ((x, x), (y, x), (x[:-1], y), (x, y + b'0')):
                a.write_bytes(first)
                b.write_bytes(second)
                self.check(self.verify)
            a.write_bytes(x)
            b.write_bytes(y)
        (self.root / 'release').write_bytes(self.raw + b'\n')
        changed = self.check(self.inspect, True)
        self.assertNotEqual(changed['payload_sha256'], hashlib.sha256(r.s.DOMAIN + self.raw).hexdigest())
        self.check(self.verify)

    def test_bad_release_or_pins_and_duplicate_fields(self):
        for raw in (b'{', b'\xff', b'', b'{}', b'{"schema":1,' + self.raw[1:],
                    json.dumps({**self.plan, 'bps': True}).encode(),
                    json.dumps({**self.plan, 'policy': {}}).encode(),
                    json.dumps({**self.plan, 'PRIVATE': 'secret'}).encode()):
            (self.root / 'release').write_bytes(raw)
            self.check(self.inspect)
        (self.root / 'release').write_bytes(self.raw)
        pins = self.root / 'pins'
        original = pins.read_bytes()
        for raw in (b'{}', b'[]', b'null', b'NaN', original[:-1] + b',' + original[1:]):
            pins.write_bytes(raw)
            self.check(self.inspect)

    def test_no_missing_or_ambiguous_signature_inputs(self):
        self.check(['verify', *self.docs])
        for n in range(0, len(self.signed), 2):
            self.check(['verify', *self.docs, *self.signed[:n], *self.signed[n+2:]])
        self.check([*self.verify, *self.signed[:2]])
        self.check([*self.inspect, *self.signed])
        self.check([*self.verify, '--PRIVATE'])
        (self.root / 'owner-sig').unlink()
        self.check(self.verify)

    def test_file_boundaries(self):
        target = self.root / 'release'
        target.write_bytes(self.raw + b' ' * r.s.MAX_DOC)
        self.check(self.inspect)
        target.write_bytes(self.raw)
        link = self.root / 'link'
        os.link(target, link)
        self.check(self.inspect)
        link.unlink()
        target.rename(link)
        target.symlink_to(link)
        self.check(self.inspect)
        target.unlink()
        os.mkfifo(target)
        self.check(self.inspect)
        self.check(['inspect', '--release', 'relative', *self.docs[2:]])

    def test_standalone_cli_rejects_expired_fixture_without_diagnostics(self):
        result = subprocess.run([sys.executable, '-I', '-B', HERE / 'review_release.py', *self.verify],
                                capture_output=True, timeout=15)
        self.assertEqual(result.returncode, 2)
        self.assertEqual(result.stderr, b'')
        self.assertNotIn(b'PRIVATE', result.stdout)
        self.assertEqual(json.loads(result.stdout)['failed_stage'], 'expiry')


if __name__ == '__main__':
    unittest.main()
