"""Small inert fixtures for result handling. The integration job uses real pins."""
from hashlib import sha256
import json
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import compare as c


class Reports(unittest.TestCase):
    def setUp(self):
        self.payload = b'000000000000abc'
        pin = sha256(self.payload).hexdigest()
        self.name = 'transfer_ring_1_2.key'
        for var, value in ((c.KEYS, pin), (c.KEY_SIZES, len(self.payload))):
            context = patch.dict(var, {self.name: value})
            context.start()
            self.addCleanup(context.stop)
        parts = {}
        for tag, char in zip(('pk','vk','cs'), (b'a',b'b',b'c')):
            digest = sha256(char).hexdigest()
            parts[tag] = dict(length=1, written=1, identical=True, source=digest, encoded=digest)
        self.row = dict(parts=parts, artifact=pin, reader=c.CURRENT, crypto='v0.22.0',
                        object='0.16.3', **{k:1 for k in c.COUNTS})
        self.warn = c.WARN + ' binary=\x1b[0m0.16.4 object=0.16.3\n'

    def read(self, raw=None):
        data = (self.warn + 'GHOST_READER ' + json.dumps(self.row)).encode()
        return c.compare(self.name, raw or self.payload, c.CURRENT, data)

    def test_pinned_boundaries_and_ansi_warning(self):
        self.assertEqual(self.read()['object_version'], '0.16.3')

    def test_warning_cannot_disappear_or_change(self):
        for value in (self.warn * 2, self.warn.replace('0.16.3', '0.16.4'), ''):
            self.warn = value
            with self.assertRaises(ValueError):
                self.read()

    def test_other_file_rejected(self):
        with self.assertRaises(ValueError):
            self.read(b'000000000000abd')

    def test_version_count_and_pair_checks(self):
        for k, bad in [('reader',c.OLD), ('crypto','v0.21.0'), ('public',True), ('object','0.16.4')]:
            with patch.dict(self.row, {k:bad}), self.assertRaises(ValueError):
                self.read()

    def test_bad_roundtrip_or_segment_boundary(self):
        for tag in self.row['parts']:
            for key, bad in [('source','a'*64),('encoded','b'*64),('length',2),('written',0),('identical',False)]:
                with patch.dict(self.row['parts'][tag], {key:bad}), self.assertRaises(ValueError):
                    self.read()


if __name__ == '__main__':
    unittest.main()
