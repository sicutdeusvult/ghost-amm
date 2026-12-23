"""Offline negative controls for pinned public SPP v1.1 replay. No Go or network."""
import json
import os
from pathlib import Path
import runpy
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import replay_spp_v11 as replay


class ReplayTests(unittest.TestCase):
    def test_only_shared_assembly_paths_are_rewritten(self):
        helper = str(Path(replay.__file__).with_name('trim_gnark_asm.py'))
        prefix = 'github.com/consensys/gnark-crypto'
        module = prefix + '@v0.22.0'
        for tool, package, rewrite in [('asm', prefix + '/ecc/bn254/fr', True),
                                       ('asm', 'another/pkg', False),
                                       ('compile', prefix + '/ecc/bn254/fr', False)]:
            argv = [helper, '/tool/' + tool, '-trimpath', 'keep', 'a.s']
            with patch.object(sys, 'argv', argv), patch('os.execv') as forward, \
                    patch.dict(os.environ, GOMODCACHE='/cache', TOOLEXEC_IMPORTPATH=package):
                runpy.run_path(helper)
            expected = 'keep' + (f';/cache/{module}=>{module}' if rewrite else '')
            forward.assert_called_once_with(argv[1], [argv[1], '-trimpath', expected, 'a.s'])

    def test_unsafe_assembly_path_mapping(self):
        for path in (b'/a;/b', b'/a=>b', b'relative'):
            with patch.object(replay, 'run', return_value=path), self.assertRaises(ValueError):
                replay.build_flags(Path('/go'), {})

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
