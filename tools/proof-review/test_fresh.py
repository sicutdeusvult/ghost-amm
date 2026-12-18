"""Public controls only. No CLI path to operator files, release proofs or a live ledger."""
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
    """Only build and exercise synthetic SPR scenarios in CI. Never stage Xark or V70."""
    os.umask(0o077)
    temp = Path(os.environ['RUNNER_TEMP'])
    with tempfile.TemporaryDirectory(dir=temp) as td:
        stage = Path(td) / 'stage'
        f['prepare'](ROOT, HERE, stage)
        f['compile_host'](stage, temp / 'fresh-registry/registry', Path(td) / 'build')
        f['stage_spr'](stage, temp / 'spr')
        cmd = f['BASE'] + ['--ro-bind', stage, '/stage', '--chdir', '/tmp', '--',
                          '/usr/bin/python3', '-I', '-B', '-u', '-c',
                          "import runpy;runpy.run_path('/stage/fresh.py')['generate']()"]
        subprocess.run(cmd, check=True, env=f['ENV'], stdin=subprocess.DEVNULL, timeout=600)
        print('Three client proofs, 13 new SPR proofs and both Rust statement digests passed.')


if __name__ == '__main__':
    if sys.argv[1:] == ['--public-control']:
        public_control()
    else:
        unittest.main()
