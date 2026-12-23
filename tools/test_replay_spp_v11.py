"""Offline negative controls for pinned public SPP v1.1 replay. No Go or network."""
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import replay_spp_v11 as replay


class ReplayTests(unittest.TestCase):
    def test_public_responses(self):
        report = json.loads(replay.pinned(replay.REPORT, replay.REPORT_HASH))
        ref = replay.reference()
        self.assertEqual(report['key_sha256'], ref['keys'])
        self.assertEqual(report['public_statement_sha256'], replay.STATEMENTS)
        self.assertEqual(set(report['canonical_proof_sha256']), set(ref['keys']))
        for name, digest in report['canonical_proof_sha256'].items():
            data = replay.pinned(replay.REPORT.with_suffix('') / (name + '.json'), digest)
            self.assertEqual(json.loads(data)['provingKeySha256'], ref['keys'][name])
        self.assertFalse(report['hosted_compatibility_verified'])
        self.assertFalse(report['release_authorized'])

    def test_clean_source_required_before_build(self):
        with tempfile.TemporaryDirectory() as temp, patch.object(replay, 'run') as command:
            upstream = Path(temp)
            source = upstream / 'prover/server'
            source.mkdir(parents=True)
            (source / 'unexpected.go').write_text('package main\n')
            with self.assertRaises(ValueError):
                replay.replay(upstream, upstream)
            command.assert_not_called()

    def test_response_tamper(self):
        report = json.loads(replay.pinned(replay.REPORT, replay.REPORT_HASH))
        name, digest = next(iter(report['canonical_proof_sha256'].items()))
        data = replay.pinned(replay.REPORT.with_suffix('') / (name + '.json'), digest)
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / 'response.json'
            path.write_bytes(data + b' ')
            with self.assertRaises(ValueError):
                replay.pinned(path, digest)

    def test_source_names_are_pinned(self):
        with tempfile.TemporaryDirectory() as temp:
            home = Path(temp).resolve()
            source = home / 'source'
            source.mkdir()
            (source / 'copy.go').symlink_to(replay.REPORT)
            with self.assertRaises(ValueError):
                replay.stage_source(source, home / 'build')


if __name__ == '__main__':
    unittest.main()
