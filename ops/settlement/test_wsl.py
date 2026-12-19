"""Simulated reports only. Run locally without a worker, network or V70 projects."""
import contextlib
import hashlib
import io
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import wsl
import test_v70_result as fixtures
import v70_result


class WSL(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.archive = self.root / 'worker.zip'
        self.archive.write_bytes(b'fake')
        self.pin = hashlib.sha256(self.archive.read_bytes()).hexdigest()
        self.capture = io.StringIO()

    def send(self, data, status=0):
        transcript = self.root / 'test'
        transcript.write_bytes(data)
        cmd = [sys.executable, '-I', '-B', '-c',
               'import sys; sys.stdout.buffer.write(open("test","rb").read()); sys.exit(int(sys.argv[1]))', str(status)]
        with patch.object(v70_result, 'OPERATOR_ZIP', self.pin), contextlib.redirect_stdout(self.capture):
            wsl.report(cmd, self.root, self.archive, v70_result)

    def test_worker_only_transcript(self):
        lines = fixtures.simulated().splitlines(keepends=True)
        self.send(b''.join(lines[4:-1]))
        output = self.capture.getvalue()
        row = json.loads(output[output.index('{'):])
        self.assertEqual(row['harness'], dict(source=wsl.HARNESS, manifest_sha256=wsl.REVIEW))
        self.assertEqual(row['source'], v70_result.SOURCE)
        self.assertEqual(row['release'], 'BLOCKED')
        self.assertFalse(row['independently_verified'])
        self.assertNotIn('PRIVATE', output)

    def test_bad_output_or_status_stops(self):
        for data, status in [(b'PRIVATE', 0), (fixtures.simulated(), 1), (b'X' * (v70_result.MAX_OUTPUT + 1), 0)]:
            with self.assertRaises(SystemExit):
                self.send(data, status)
        self.assertNotIn('PRIVATE', self.capture.getvalue())
        self.assertNotIn('operator_report', self.capture.getvalue())

    def test_package_is_data(self):
        self.assertEqual(wsl.WORKER, v70_result.PINS['ghost-worker-linux-x86_64.zip'])
        fake = self.root / 'fake.zip'
        with fake.open('wb') as f:
            f.truncate(18325254)
        with patch.object(wsl.zipfile, 'ZipFile') as parser, self.assertRaisesRegex(SystemExit, 'checksum'):
            wsl.unpack(fake, self.root / 'other')
        parser.assert_not_called()


if __name__ == '__main__':
    unittest.main()
