"""Public, offline checks for the disposable ECHO fixture builder."""
from pathlib import Path
import runpy
import tempfile
import unittest

s = runpy.run_path(str(Path(__file__).with_name('stage.py')))
import worker_control


class Fixture(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory(dir=s['ROOT'].parent)
        self.addCleanup(tmp.cleanup)
        self.work = Path(tmp.name).resolve()
        worker_control.stage_sources(s['ROOT'], self.work)
        self.src = self.work / 'engine/host/src'
        self.tests = self.src.parent / 'tests'

    def test_only_disposable_sources(self):
        s['stage'](self.src)
        for name in ('worker_fixture.rs', 'worker_flow.rs'):
            self.assertIn(s['PROGRAM'], (self.tests / name).read_text())
            self.assertIn(s['ORIGINAL'], (s['ROOT'] / 'tools/proof-review' / name).read_text())
        self.assertIn(s['OWNER'], (self.tests / 'worker_flow.rs').read_text())
        self.assertEqual((self.tests / 'seeded_creation.rs').read_bytes(),
                         (s['HERE'] / 'creation.rs').read_bytes())
        with self.assertRaises(SystemExit):
            s['stage'](self.src)
        with self.assertRaises(SystemExit):
            s['stage'](s['ROOT'] / 'engine/host/src')

    def test_reject_foreign_host(self):
        (self.src / 'core.rs').write_text('const RING:[u8;32]=[1;32];')
        with self.assertRaisesRegex(SystemExit, 'identity'):
            s['stage'](self.src)
        self.assertFalse((self.tests / 'seeded_creation.rs').exists())

    def test_reject_linked_copy(self):
        original = self.tests / 'worker_flow.rs'
        (self.work / 'alias').hardlink_to(original)
        with self.assertRaises(SystemExit):
            s['stage'](self.src)
        self.assertIn(s['ORIGINAL'], original.read_text())
        alias = self.work / 'alias-src'
        alias.symlink_to(self.src)
        with self.assertRaises(SystemExit):
            s['stage'](alias)

    def test_identity_insufficient_without_exact_digests(self):
        constants = dict(id='54'*32, program=s['PROGRAM'], ringField=s['RING'], platform=s['OWNER'])
        doc = dict(constants=constants, creation=dict(market=s['MARKET']), platform='')
        doc['platform-wallet'] = ''
        with self.assertRaisesRegex(SystemExit, 'digest mismatch'):
            s['encoded'](doc)
        constants['program'] = s['ORIGINAL']
        with self.assertRaisesRegex(SystemExit, 'identity'):
            s['encoded'](doc)


if __name__ == '__main__':
    unittest.main()
