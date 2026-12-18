"""Public controls only. No operator files, release proofs or mainnet transactions."""
import os
from pathlib import Path
import runpy
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

HERE = Path(__file__).resolve().parent
f = runpy.run_path(str(HERE / 'fresh.py'))
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE))
import echo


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
        report = dict(finalized=14, transactions=rows)
        self.assertFalse(echo.verdict(report, True)['opening_accepted'])
        with self.assertRaises(SystemExit):
            echo.verdict(report, False)
        rows.append(dict(signature='14', code=None, slot=102, label='Open ECHO', units=300_000))
        report['finalized'] = 15
        result = echo.verdict(report, False)
        self.assertEqual((result['market_version'], result['release']), (1, 'BLOCKED'))
        for key, value in [('signature', '12'), ('slot', 133), ('code', 7435), ('units', 0)]:
            with patch.dict(rows[-1], {key: value}), self.assertRaises(SystemExit):
                echo.verdict(report, False)
        with patch.dict(rows[13], {'code': None}), self.assertRaises(SystemExit):
            echo.verdict(report, False)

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
        f['stage_spr'](stage, temp / 'spr')
        echo.execute(stage, runtime, True)
        print('Three client proofs, 13 SPR checks, both statement digests and ECHO rollback passed.')


if __name__ == '__main__':
    if sys.argv[1:] == ['--public-control']:
        public_control()
    else:
        unittest.main()
