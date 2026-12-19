"""Small public tests. No operator data, external tools or chain required."""
from hashlib import sha256
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch
import zipfile

sys.path.insert(0, str(Path(__file__).resolve().parent))
import settlement as s
import worker_control as worker


def load_tests(loader, tests, pattern):
    """Include the offline storage and provider checks in the existing Linux CI job."""
    root = Path(__file__).resolve().parents[2]
    sys.path[:0] = [str(root / 'ops/settlement'), str(root / 'tools')]
    import test_guard
    import test_intent
    import test_admission
    import test_limits
    import test_provider_review
    for module in (test_guard, test_intent, test_limits, test_admission, test_provider_review):
        tests.addTests(loader.loadTestsFromModule(module))
    return tests


class SettlementTests(unittest.TestCase):
    def test_operator_summary_against_pinned_accounting(self):
        # A summary consistency check only. This test has no private receipts.
        evidence = Path(__file__).resolve().parents[2] / 'docs/evidence'
        original = json.loads((evidence / 'worker-77e5878.json').read_text())
        latest = json.loads((evidence / 'worker-6b5be48.json').read_text())
        expected = dict(synthetic=True, validator_executed=True, finalized=25, expected_rejections=3,
                        settlement_proofs=6, release='BLOCKED', **worker.EXPECTED, gnark_version_warning=True)
        self.assertEqual(latest, expected)
        for field in latest:
            self.assertIs(type(latest[field]), type(expected[field]))
        self.assertEqual({key for key, value in original.items() if value != latest[key]}, {'worker_restarts'})
        self.assertEqual(set(latest) - set(original), {'sell_confirmation_interrupted',
                         'original_sell_reconciled', 'sell_intent_matched', 'restart_submissions'})
        fees = latest['creator_fee_lamports'] + latest['platform_fee_lamports']
        self.assertEqual(fees + 8_683_893_541 + 30_854_026_041 + 55_990_919_307, 100_000_000_000)

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name).resolve()
        self.archive = self.root / 'worker.zip'
        self.payload = [b'\x7fELF\x02\x01' + bytes(12) + b'\x3e\x00' + bytes([i]) for i in range(2)]
        self.pins = [sha256(data).hexdigest() for data in self.payload]

    def write(self, names):
        with zipfile.ZipFile(self.archive, 'w') as archive:
            for i, name in enumerate(names):
                archive.writestr(name, self.payload[i % 2])

    def test_require_complete_pair_before_installation(self):
        self.write(s.BINARIES)
        for pins in (self.pins[::-1], [self.pins[0], '0'*64], self.pins[:1], ['0'*64]*2):
            with self.assertRaises(SystemExit):
                s.install(self.archive, pins, self.root)
            self.assertFalse(any((self.root / n).exists() for n in s.BINARIES))
        s.install(self.archive, self.pins, self.root)
        for n, data in zip(s.BINARIES, self.payload):
            self.assertEqual((self.root / n).read_bytes(), data)
            self.assertEqual((self.root / n).stat().st_mode & 0o777, 0o500)

    def test_archive_shape_and_type(self):
        for names in [s.BINARIES[:1], ('../ghost-service', 'worker_fixture'), (*s.BINARIES, 'extra')]:
            self.write(names)
            with self.assertRaises(SystemExit):
                s.install(self.archive, self.pins, self.root)
        self.payload[1] = b'not executable'
        self.write(s.BINARIES)
        with self.assertRaises(SystemExit):
            s.install(self.archive, [sha256(p).hexdigest() for p in self.payload], self.root)

    def test_worker_crc_and_output_readback(self):
        self.write(s.BINARIES)
        self.archive.write_bytes(self.archive.read_bytes().replace(self.payload[1], b'x' * len(self.payload[1])))
        with self.assertRaisesRegex(SystemExit, r'Worker ZIP worker_fixture extraction stopped\. BadZipFile'):
            s.install(self.archive, self.pins, self.root)
        self.assertFalse(any((self.root / name).exists() for name in s.BINARIES))
        self.write(s.BINARIES)
        read = Path.read_bytes
        with patch.object(Path, 'read_bytes', lambda p: b'wrong' if p.name == 'worker_fixture' else read(p)), \
                self.assertRaisesRegex(SystemExit, 'Installed worker worker_fixture SHA-256 mismatch'):
            s.install(self.archive, self.pins, self.root)
        for name in s.BINARIES:
            self.assertFalse((self.root / name).stat().st_mode & 0o111)

    def wheels(self, first='solders/first.py'):
        requirements, files = [], {}
        for name in s.echo.WHEEL_PACKAGES:
            archive = self.root / (name + '-1.0-py3-none-any.whl')
            with zipfile.ZipFile(archive, 'w', compression=zipfile.ZIP_DEFLATED) as z:
                for i in range(19):
                    entry = first if name == 'solders' and i == 0 else f'{name}/{i}.py'
                    data = bytes([i]) * (131072 if i else 0)
                    z.writestr(entry, data)
                    files[entry.filename if isinstance(entry, zipfile.ZipInfo) else entry] = data
            requirements.append(f'{name}==1.0 --hash=sha256:{sha256(archive.read_bytes()).hexdigest()}')
        req = self.root / 'tools/svm/requirements.txt'
        req.parent.mkdir(parents=True, exist_ok=True)
        req.write_text('\n'.join(requirements))
        digest = sha256()
        for path, data in sorted(files.items()):
            digest.update(f'{sha256(data).hexdigest()}  {path}\n'.encode())
        return digest.hexdigest()

    def test_installed_wheel_tree(self):
        lib = self.root / 'lib'
        with patch.object(s.echo, 'WHEEL_TREE', self.wheels()):
            s.echo.install_wheels(self.root, self.root, lib)
            sizes = {p.relative_to(lib).as_posix(): p.stat().st_size for p in lib.rglob('*.py')}
            self.assertEqual(len(sizes), 57)
            file = lib / 'solders/1.py'
            file.write_bytes(bytes(sizes['solders/1.py']))
            with self.assertRaisesRegex(SystemExit, 'dependency SHA-256 mismatch'):
                s.echo.verify_wheel_tree(lib, sizes)
            (lib / 'unexpected').touch()
            with self.assertRaisesRegex(SystemExit, 'Unexpected validator dependency files'):
                s.echo.verify_wheel_tree(lib, sizes)

    def test_wheel_digest_and_diagnostics(self):
        self.wheels()
        wheel = self.root / 'solders-1.0-py3-none-any.whl'
        wheel.write_bytes(b'broken')
        with patch.object(zipfile, 'ZipFile') as parser, self.assertRaisesRegex(SystemExit, 'solders SHA-256'):
            s.echo.install_wheels(self.root, self.root, self.root / 'a')
        parser.assert_not_called()
        self.wheels()
        with patch.object(zipfile, 'ZipFile', side_effect=zipfile.BadZipFile('sensitive path')), \
                self.assertRaisesRegex(SystemExit, r'^Validator wheel solders extraction stopped\. BadZipFile\.$'):
            s.echo.install_wheels(self.root, self.root, self.root / 'b')

    def test_wheel_rejects_unsafe_paths_links_and_duplicates(self):
        link = zipfile.ZipInfo('link')
        link.external_attr = 0o120777 << 16
        for i, name in enumerate(('../escape', '/absolute', 'x//y', r'x\y', 'jsonalias/1.py', link)):
            with self.subTest(name=name):
                self.wheels(name)
                with self.assertRaisesRegex(SystemExit, 'unsupported entry'):
                    s.echo.install_wheels(self.root, self.root, self.root / str(i))
                self.assertFalse((self.root / 'escape').exists())

    def test_only_public_values(self):
        p = self.root / 'public'
        header = ('GHOST values 1\nprogram ' + s.PROGRAM + '\nplatform ' + 'a'*198
                  + '\nplatform-wallet ' + 'b'*44 + '\n').encode()
        def checked(data):
            return data + b'check ' + sha256(data).hexdigest().encode() + b'\n'
        for data in [b'[]', header, checked(header) + b'extra\n', checked(header.replace(b'aaa', b'zzz')),
                     checked(header.replace(s.PROGRAM.encode(), b'wrong')), checked(header).replace(b'bbb', b'ccc')]:
            p.write_bytes(data)
            with self.assertRaises(SystemExit):
                s.stage_platform(p, self.root)
            self.assertFalse((self.root / 'platform').exists())
        p.write_bytes(checked(header))
        s.stage_platform(p, self.root)
        self.assertEqual((self.root / 'platform').read_bytes(), b'a'*198)
        self.assertEqual((self.root / 'platform-wallet').read_bytes(), b'b'*44)

    def test_operator_mounts(self):
        for key in ('projects', 'xark', 'platform', 'platform-wallet'):
            stage = self.root / key
            stage.mkdir()
            (stage / key).touch()
            with patch('subprocess.run') as child, self.assertRaises(SystemExit):
                s.launch(stage, self.root / 'runtime', operator=False)
            child.assert_not_called()
        with patch('subprocess.run') as child:
            child.return_value.returncode = 0
            s.launch(stage, self.root / 'runtime', operator=True)
            cmd = child.call_args.args[0]
            self.assertIn('--unshare-all', cmd)
            self.assertEqual([cmd[i+2] for i,x in enumerate(cmd) if x=='--bind'], ['/work'])
            self.assertNotIn(stage, cmd)
            self.assertEqual(cmd[-1], 'settle')
            for n in ('projects', 'xark', 'platform', 'platform-wallet', 'deployments/mainnet/verifier'):
                i = cmd.index('/release/' + n)
                self.assertEqual(cmd[i-2:i], ['--ro-bind', stage / n])

    def test_settlement_needs_complete_receipts_and_expected_totals(self):
        rows = [dict(signature=str(i), label=n, code=None, units=5000, slot=i+64)
                for i,n in enumerate(['init']*13 + worker.LABELS)]
        for i, rc in ((1,7003), (10,1), (12,1)):
            rows[i]['code'] = rc
        summary = dict(worker.EXPECTED)
        report = dict(mode='settle', finalized=len(rows), transactions=rows, settlement=summary)
        result = worker.settled(report)
        self.assertEqual((result['release'], result['settlement_proofs']), ('BLOCKED', 6))
        for field in summary:
            with patch.dict(summary, {field: int(not summary[field])}), self.assertRaises(SystemExit):
                worker.settled(report)
        for field, value in [('signature','21'), ('label','skip'), ('code',1), ('units',0), ('slot',85)]:
            with patch.dict(rows[-1], {field:value}), self.assertRaises(SystemExit):
                worker.settled(report)


if __name__ == '__main__':
    unittest.main()
