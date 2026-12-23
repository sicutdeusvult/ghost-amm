import json
import os
from pathlib import Path
import sys
import tempfile
import unittest

from solders.keypair import Keypair
from solders.pubkey import Pubkey

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ring_source as ring


class RingBuild(unittest.TestCase):
    def setUp(self):
        self.pool = Keypair().pubkey()
        self.ring = Keypair().pubkey()
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)

    def test_refuse_reuse(self):
        for bad in (ring.MAIN_POOL, ring.MAIN_RING, ring.SEEDED_RING,
                    Pubkey.default(), Pubkey.find_program_address([b'ring_auth'], self.ring)[0]):
            with self.assertRaises(ValueError):
                ring.validated(bad, self.ring)
            with self.assertRaises(ValueError):
                ring.validated(self.pool, bad)
        with self.assertRaises(ValueError):
            ring.validated(self.ring, self.ring)

    def test_two_known_sdk_fields(self):
        self.assertEqual(ring.field(ring.SEEDED_RING),
                         '0714db39e27612b6251f5ac09934c99a2727e035d1d24f98efba4dfb879fe205')

    def test_wrong_interface(self):
        crate = self.root / 'wrong.crate'
        crate.write_bytes(b'wrong')
        with self.assertRaisesRegex(ValueError, 'Unexpected spr-interface'):
            ring.interface(self.root, crate, self.pool)

    def test_missing_verifier(self):
        path = self.root / 'invalid.so'
        path.write_bytes(b'\x7fELF\x02\x01' + bytes(12) + b'\xf7\x00')
        with self.assertRaisesRegex(ValueError, 'verifier'):
            ring.collect(self.root, path, self.root / 'out')
        self.assertFalse((self.root / 'out').exists())

    @unittest.skipUnless(os.environ.get('GHOST_INTERFACE_CRATE'), 'ring_build.sh supplies pinned crate')
    def test_new_ring_with_original_verifiers(self):
        out = self.root / 'staged'
        ring.stage(self.pool, self.ring, Path(os.environ['GHOST_INTERFACE_CRATE']), out)
        old = ring.v70()
        constants = json.loads((out / 'constants.json').read_text())
        self.assertEqual(constants['platform'], json.loads(old['constants.json'])['platform'])
        self.assertEqual(constants['program'], str(self.ring))
        self.assertEqual(constants['id'], bytes(self.ring).hex())
        self.assertEqual(constants['ringField'], ring.field(self.ring))
        for name, raw in old.items():
            if name.startswith(('vendor/', 'verifier/')):
                self.assertEqual((out / name).read_bytes(), raw)
        program = (out / 'program/src/lib.rs').read_text()
        self.assertIn(ring.array(constants['id']), program)
        self.assertIn(ring.array(constants['ringField']), program)
        self.assertIn('SETUP!="single-party"', program)
        self.assertNotIn('local-insecure-test-only', (out / 'program/Cargo.toml').read_text())
        interface = (out / ring.INTERFACE / 'src/lib.rs').read_text()
        self.assertIn(str(self.pool), interface)
        self.assertNotIn(str(ring.MAIN_POOL), interface)
        self.assertNotIn(ring.ARCHIVE, (out / 'program/Cargo.lock').read_text())


if __name__ == '__main__':
    unittest.main()
