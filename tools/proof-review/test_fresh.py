"""Public controls only. No operator files, release proofs or mainnet transactions."""
import hashlib
import os
from pathlib import Path
import runpy
import subprocess
import sys
import tempfile
import unittest
import zipfile
from unittest.mock import patch

HERE = Path(__file__).resolve().parent
f = runpy.run_path(str(HERE / 'fresh.py'))
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE))
import echo
import worker_control


class FreshChecks(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name).resolve()

    def test_all_pins_and_tools_match(self):
        stage = self.root / 'stage'
        audit = f['prepare'](ROOT, HERE, stage)
        self.assertEqual(audit['ROOT'], stage)
        self.assertFalse((stage / 'engine/host/src/bin').exists())
        self.assertFalse((stage / 'engine/host/target').exists())
        self.assertEqual(set(f['SUITES']), set(f['STATEMENTS']))
        self.assertEqual(sum(v[1] for v in f['SUITES'].values()), 13)
        self.assertEqual(sum(v[0].count('m') for v in f['SUITES'].values()), 8)
        self.assertEqual(sum(v[0].count('r') for v in f['SUITES'].values()), 3)
        (stage / 'tools').mkdir(exist_ok=True)
        with patch('subprocess.run') as child, self.assertRaises((OSError, SystemExit)):
            f['projects'](ROOT, stage, self.root, audit)
        child.assert_not_called()

    def test_ledger_verdict(self):
        rows = [dict(signature=str(i), code=None, label='test') for i in range(14)]
        for i, code in ((1, 7003), (11, 1), (12, 1), (13, 7435)):
            rows[i]['code'] = code
        rows[-1]['label'] = 'Reject empty ECHO proof'
        rows[-1]['slot'] = 101
        report = dict(finalized=14, transactions=rows)
        self.assertFalse(echo.verdict(report, True)['opening_accepted'])
        with self.assertRaises(SystemExit):
            echo.verdict(report, False)
        rows.append(dict(signature='14', code=None, slot=102, label='Open ECHO', units=300_000))
        report['finalized'] = 15
        with self.assertRaises(SystemExit):
            echo.verdict(report, False)
        for label, slot, code in [('Deposit ECHO buy', 103, None), ('Fill ECHO buy', 141, None),
                                  ('Place ECHO sell', 142, None), ('Fill ECHO sell', 181, None),
                                  ('Place expiring ECHO buy', 182, None), ('Reject early ECHO refund', 183, 7442),
                                  ('Refund ECHO buy', 242, None)]:
            rows.append(dict(signature=str(len(rows)), code=code, slot=slot, label=label, units=100_000))
        report['finalized'] = 22
        result = echo.verdict(report, False)
        self.assertEqual((result['market_version'], result['fills'], result['release']), (3, 2, 'BLOCKED'))
        self.assertTrue(result['early_refund_rollback'] and result['refund_accepted'])
        for i, key, value in [(14, 'signature', '12'), (14, 'slot', 133), (14, 'code', 7435),
                              (15, 'slot', 102), (16, 'units', 500001), (17, 'label', 'Wrong'),
                              (18, 'slot', 179), (19, 'code', 7442), (20, 'code', None),
                              (20, 'slot', 241), (21, 'units', 0), (21, 'slot', 240)]:
            with self.subTest(i=i, key=key), patch.dict(rows[i], {key: value}), self.assertRaises(SystemExit):
                echo.verdict(report, False)
        with patch.dict(rows[13], {'code': None}), self.assertRaises(SystemExit):
            echo.verdict(report, False)

    @patch('builtins.print')
    def test_roundtrip_handoff(self, _print):
        stage, work, out = (self.root / p for p in ('stage', 'work', 'out'))
        out.mkdir()
        fields = [bytes([i + 1]) * (192 if i == 3 else 1056) for i in range(4)]
        for i, raw in enumerate(fields):
            src = work / str(i)
            src.mkdir(parents=True)
            (src / 'expected.le').write_bytes(raw)
            (src / 'synthetic.json').write_text('private')
            for name in (echo.SIZES if i == 0 else echo.TRADE_FILES):
                length = echo.SIZES[name] if i == 0 else (238 if name.endswith('accounts') else 32)
                (src / name).write_bytes(bytes(length))
        digest = hashlib.sha256(b''.join(fields)).hexdigest()
        with patch.object(echo, 'STATEMENT', hashlib.sha256(fields[0]).hexdigest()), \
                patch.object(echo.f, 'xark') as tool:
            echo.export_cases(stage, work, out, True)
            tool.assert_not_called()
            self.assertFalse(list(out.rglob('synthetic.json')))
            echo.check_statements(out, True, digest)
            with self.assertRaises(SystemExit):
                echo.check_statements(out, False, digest)
            with self.assertRaises(SystemExit):
                echo.check_statements(out, True, '0' * 64)
            (out / '2/wire').write_bytes(bytes(256) + fields[1])
            with self.assertRaises(SystemExit):
                echo.check_statements(out, True, digest)
            (work / '3/order_root').write_bytes(bytes(31))
            second = self.root / 'second'
            second.mkdir()
            with self.assertRaises(SystemExit):
                echo.export_cases(stage, work, second, True)
            (work / '3/order_root').write_bytes(bytes(32))
            vk = stage / 'deployments/mainnet/verifier'
            vk.mkdir(parents=True)
            for name, length in [('market', 2624), ('refund', 896)]:
                (vk / (name + '.verifying_key.solana.bin')).write_bytes(bytes(length))
            def proof(tool, project, src, code, expected):
                self.assertEqual(project.name, 'refund' if code == 'r' else 'market')
                return bytes(896 if code == 'r' else 2624), bytes([1]) * 256 + expected
            third = self.root / 'third'
            third.mkdir()
            with patch.object(echo.f, 'prove_one', side_effect=proof) as prover:
                echo.export_cases(stage, work, third, False)
                self.assertEqual([x.args[3] for x in prover.call_args_list], list('mmmr'))
                echo.check_statements(third, False, digest)
                self.assertFalse(list(third.rglob('synthetic.json')))

    def test_worker_separate_build_and_rejection(self):
        stage = self.root / 'worker'
        worker_control.stage_sources(ROOT, stage)
        self.assertTrue((stage / 'engine/host/src/bin/ghost-service.rs').is_file())
        self.assertTrue((stage / 'engine/host/tests/worker_fixture.rs').is_file())
        self.assertFalse((stage / 'projects').exists())
        for item in ('xark', 'projects'):
            (stage / item).mkdir()
            with patch('subprocess.run') as child, self.assertRaises(SystemExit):
                worker_control.exercise_ci(ROOT, stage, self.root, self.root, self.root)
            child.assert_not_called()
            (stage / item).rmdir()

    def test_worker_needs_both_distinct_order_receipts(self):
        rows = [dict(signature=str(i), label='setup', code=None, slot=70+i, units=19000) for i in range(15)]
        for i, code in ((1, 7003), (10, 1), (12, 1)):
            rows[i]['code'] = code
        rows[13]['label'], rows[14]['label'] = 'Worker buy 1', 'Worker buy 2'
        report = dict(mode='worker', transactions=rows, finalized=len(rows))
        with self.assertRaises(SystemExit):
            worker_control.verdict(report)
        report['withheld'] = dict.fromkeys(worker_control.WITHHELD, True)
        for field in worker_control.WITHHELD:
            for bad in (False, 1, None):
                with patch.dict(report['withheld'], {field: bad}), self.assertRaises(SystemExit):
                    worker_control.verdict(report)
        value = worker_control.verdict(report)
        self.assertEqual((value['pending_orders'], value['fills'], value['release']), (2, 0, 'BLOCKED'))
        for key, wrong in [('label', 'Worker buy 1'), ('slot', 83), ('signature', '13'),
                           ('code', 1), ('units', 0), ('units', 200001)]:
            with patch.dict(rows[14], {key: wrong}), self.assertRaises(SystemExit):
                worker_control.verdict(report)
        with patch.dict(report, {'finalized': 14}), self.assertRaises(SystemExit):
            worker_control.verdict(report)

    def test_echo_public_sources_and_isolation(self):
        stage = self.root / 'stage'
        echo.prepare(ROOT, stage)
        self.assertTrue((stage / 'engine/host/tests/opening.rs').exists())
        self.assertFalse((stage / 'projects').exists())
        with patch('socket.if_nameindex', return_value=[(1, 'lo'), (2, 'eth0')]), \
                patch('subprocess.Popen') as start, self.assertRaisesRegex(SystemExit, 'loopback'):
            echo.prove(False)
        start.assert_not_called()

    def test_refuse_substitution_and_symlinks(self):
        src = self.root / 'public'
        src.write_bytes(b'wrong')
        fake = self.root / 'linked'
        fake.symlink_to(src)
        with self.assertRaisesRegex(SystemExit, 'digest mismatch'):
            f['checked'](src, f['XARK'], self.root / 'xark')
        self.assertFalse((self.root / 'xark').exists())
        with self.assertRaisesRegex(SystemExit, 'linked'):
            f['plain'](fake)

    def test_build_progress_redacts_untrusted_output(self):
        deps = self.root / 'target/release/deps'
        deps.mkdir(parents=True)
        (deps / 'sample.rmeta').touch()
        with tempfile.TemporaryFile(dir=self.root) as log:
            log.write(b'panicked\n' + b'x' * 65536 + b'\n')
            log.write(b'   Compiling syn v2.1.0 (/private/path)\n')
            log.write(b'   Compiling untrusted_name v0.1.2\n')
            log.write(b'Blocking waiting for file lock on package cache\n')
            log.write(b'No space left on device (os error 28)\n')
            log.flush()
            pos = log.tell()
            result = f['cargo_progress'](log, self.root, {b'syn'}, f['time'].monotonic())
            self.assertEqual(log.tell(), pos)
        self.assertEqual(result['last_started_crate'], 'syn')
        self.assertEqual(result['metadata_files'], 1)
        self.assertEqual(result['log_markers'], ['lock_wait', 'disk_full'])
        self.assertEqual(result['os_errors'], [28])
        self.assertNotIn('private', str(result))
        self.assertNotIn('untrusted_name', str(result))

    def test_build_unknown_crate_and_panic(self):
        with tempfile.TemporaryFile(dir=self.root) as log:
            log.write(b'Compiling unknown v0.1.2\nthread panicked: out of memory\nSIGKILL')
            log.flush()
            result = f['cargo_progress'](log, self.root, {b'syn'}, f['time'].monotonic())
        self.assertIsNone(result['last_started_crate'])
        self.assertEqual(set(result['log_markers']), {'memory', 'panic', 'killed'})


    def test_artifact_requires_pinned_single_regular_elf(self):
        blob = b'\x7fELF\x02\x01' + bytes(12) + b'\x3e\x00' + b'placeholder'
        pin = hashlib.sha256(blob).hexdigest()
        archive, target = self.root / 'test.zip', self.root / 'fresh'
        for case in ('wrong-pin', 'extra', 'path', 'symlink', 'wrong-arch', 'broken'):
            with self.subTest(case=case):
                entry = zipfile.ZipInfo('../fresh' if case == 'path' else 'fresh')
                if case == 'symlink':
                    entry.external_attr = 0o120777 << 16
                with zipfile.ZipFile(archive, 'w') as z:
                    z.writestr(entry, bytes(20) if case == 'wrong-arch' else blob)
                    if case == 'extra':
                        z.writestr('other', b'other')
                if case == 'broken':
                    archive.write_bytes(b'broken')
                with self.assertRaises(SystemExit):
                    echo.install_harness(archive, '0' * 64 if case == 'wrong-pin' else pin, target)
                self.assertFalse(target.exists())
        with zipfile.ZipFile(archive, 'w', compression=zipfile.ZIP_DEFLATED) as z:
            z.writestr('fresh', blob)
        echo.install_harness(archive, pin, target)
        self.assertEqual(target.read_bytes(), blob)
        self.assertEqual(target.stat().st_mode & 0o777, 0o500)
        with self.assertRaises(FileExistsError):
            echo.install_harness(archive, pin, target)

    def test_prebuilt_does_not_skip_release_checks(self):
        args = ['echo.py', '--assets', str(self.root), '--v62a', str(self.root), '--v70', str(self.root),
                '--search', str(self.root), '--harness-zip', str(self.root / 'fake.zip'),
                '--harness-sha256', 'a' * 64]
        gate = {'validator_path': lambda *_: self.root / 'validator'}
        with patch.object(echo.os, 'geteuid', return_value=1000), patch.object(echo.os, 'access', return_value=True), \
                patch.object(Path, 'home', return_value=self.root), patch('runpy.run_path', return_value=gate), \
                patch.object(echo, 'ledger_files'), patch.object(echo, 'ledger_step') as probe, \
                patch.object(echo, 'prepare'), patch.object(echo, 'install_harness') as install, \
                patch.object(echo, 'check_harness') as check, patch.object(echo.f, 'compile_host') as build, \
                patch.object(echo.f, 'projects', side_effect=SystemExit('Wrong project')) as projects, \
                patch.object(echo, 'checked'), patch.object(sys, 'argv', args):
            with self.assertRaisesRegex(SystemExit, 'Wrong project'):
                echo.main()
            probe.assert_called_once()
            install.assert_called_once()
            check.assert_called_once()
            projects.assert_called_once()
            build.assert_not_called()

    def test_isolated_ledger_mounts_and_cleanup(self):
        runtime = self.root / 'runtime'
        handoff = self.root / 'handoff'
        folders = []
        def capture(cmd, **kwargs):
            self.assertIn('--unshare-all', cmd)
            self.assertNotIn('/stage', cmd)
            work = Path(cmd[cmd.index('/work') - 1])
            self.assertEqual(work.parent, self.root)
            self.assertEqual(work.stat().st_mode & 0o777, 0o700)
            self.assertFalse(any(work.iterdir()))
            folders.append(work)
            if len(folders) == 1:
                self.assertNotIn('/handoff', cmd)
                self.assertIn("['startup']", cmd[-1])
            else:
                self.assertIn("['validate']", cmd[-1])
                self.assertEqual(cmd[cmd.index('/handoff')-2:cmd.index('/handoff')], ['--ro-bind', handoff])
            return subprocess.CompletedProcess(cmd, 0)
        with patch('subprocess.run', side_effect=capture):
            echo.ledger_step(runtime, False)
            echo.ledger_step(runtime, False, handoff)
        self.assertEqual(len(set(folders)), 2)
        self.assertTrue(all(not path.exists() for path in folders))

    def test_startup_before_build_or_operator_data(self):
        args = ['echo.py', '--assets', str(self.root), '--v62a', str(self.root)]
        gate = {'validator_path': lambda *_: self.root / 'validator'}
        with patch.object(echo.os, 'geteuid', return_value=1000), patch.object(echo.os, 'access', return_value=True), \
                patch.object(Path, 'home', return_value=self.root), patch('runpy.run_path', return_value=gate), \
                patch.object(echo, 'ledger_files') as files, patch.object(echo, 'prepare') as prepare, \
                patch.object(echo, 'ledger_step') as probe, patch.object(echo.f, 'compile_host') as build:
            with patch.object(sys, 'argv', args + ['--startup-only']):
                echo.main()
            self.assertEqual(files.call_args.args[-1], self.root / 'ghost.so')
            probe.assert_called_once()
            probe.side_effect = SystemExit('Startup stopped')
            with patch.object(sys, 'argv', args + ['--search', '/unused', '--v70', '/unused']), \
                    self.assertRaisesRegex(SystemExit, 'Startup stopped'):
                echo.main()
            prepare.assert_not_called()
            build.assert_not_called()

    def test_wrong_statements_never_reach_proving(self):
        name = 'sdk_order_handoff'
        for i, relation in enumerate(f['SUITES'][name][0]):
            d = self.root / name / str(i)
            d.mkdir(parents=True)
            (d / 'expected.le').write_bytes(bytes(1056 if relation == 'm' else 192))
        with self.assertRaisesRegex(SystemExit, 'statement digest'):
            f['statements'](self.root, name)
        (self.root / name / '5').mkdir()
        with self.assertRaisesRegex(SystemExit, 'number'):
            f['statements'](self.root, name)

    def test_missing_exports_cannot_pass(self):
        with patch('subprocess.run') as node, self.assertRaises(SystemExit):
            f['verify_exports'](self.root)
        node.assert_not_called()

    def test_no_network_or_windows_mount(self):
        self.assertIn('--unshare-all', f['BASE'])
        self.assertNotIn('--share-net', f['BASE'])
        self.assertNotIn('/mnt/c', f['BASE'])
        with patch('socket.if_nameindex', return_value=[(1, 'lo'), (2, 'eth0')]), \
                patch('subprocess.Popen') as start, self.assertRaisesRegex(SystemExit, 'loopback'):
            f['inside']()
        start.assert_not_called()

    def test_nonzero_even_with_success_text(self):
        result = subprocess.CompletedProcess(['test'], 1, b'Proof verified')
        with patch('subprocess.run', return_value=result), self.assertRaises(SystemExit):
            f['run'](['test'], {}, b'Proof verified', 'rejected')


def public_control():
    """Exercise synthetic SPR and local rejection in CI. Never stage Xark or V70."""
    os.umask(0o077)
    temp = Path(os.environ['RUNNER_TEMP'])
    with tempfile.TemporaryDirectory(dir=temp) as td:
        stage = Path(td) / 'stage'
        echo.prepare(ROOT, stage)
        runtime = Path(td) / 'runtime'
        assets = temp / 'echo-public'
        echo.ledger_files(ROOT, runtime, assets, temp / 'solana-test-validator', assets / 'ghost.so')
        echo.ledger_step(runtime, True)
        f['compile_host'](stage, temp / 'fresh-registry/registry', Path(td) / 'build')
        # Exercise the same archive import as the operator. Publish only this exact executable.
        original = Path(td) / 'original'
        (stage / 'fresh').rename(original)
        digest = hashlib.sha256(original.read_bytes()).hexdigest()
        archive = Path(td) / 'test.zip'
        with zipfile.ZipFile(archive, 'w', compression=zipfile.ZIP_DEFLATED) as z:
            z.write(original, 'fresh')
        echo.install_harness(archive, digest, stage / 'fresh')
        echo.check_harness(stage / 'fresh')
        f['stage_spr'](stage, temp / 'spr')
        echo.execute(stage, runtime, True)
        print('Checking pending orders with a new Agave ledger and two worker restarts.', flush=True)
        pins = worker_control.exercise_ci(ROOT, stage, runtime, temp / 'fresh-registry/registry', Path(td) / 'build')
        worker_control.publish_ci(runtime, temp / 'worker-artifact', pins)
        dest = temp / 'echo-artifact'
        dest.mkdir(mode=0o700)
        (stage / 'fresh').rename(dest / 'fresh')
        if hashlib.sha256((dest / 'fresh').read_bytes()).hexdigest() != digest:
            raise SystemExit('ECHO executable changed during testing.')
        print('ECHO_EXECUTABLE_SHA256=' + digest)
        print('Three client proofs, 13 SPR checks, both statement digests and ECHO rollback passed.')


if __name__ == '__main__':
    if sys.argv[1:] == ['--public-control']:
        public_control()
    else:
        unittest.main()
