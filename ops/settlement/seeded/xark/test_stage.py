"""Public files and disposable fake CLI data only. No setup, RPC or validator."""
import hashlib
import json
from pathlib import Path
import runpy
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import stage as s
sys.path.insert(0, str(s.ROOT / 'tools'))
from check_release_inputs import compressed_vk


def digest(blob):
    return hashlib.sha256(blob).hexdigest()


class Staging(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory(dir=s.ROOT.parent)
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name).resolve()
        self.out = self.root / 'out'
        self.work = self.root / 'work'
        self.cli = self.root / 'xark'
        self.cli.write_text('fixture only')
        self.cli.chmod(0o500)
        s.prepare(self.work)
        self.build = {}
        for name, (seed, fields, reference, vk_digest) in s.SEEDED.items():
            folder = s.fresh.CIRCUITS[name][0]
            vk = (s.ROOT / 'engine/verifier' / f'{name}.verifying_key.solana.bin').read_bytes()
            self.assertEqual(digest(vk), reference)
            self.assertEqual(digest(compressed_vk(vk)), vk_digest)
            project = self.work / folder / 'target/xark/ghost-amm-note-binding'
            self.build[name] = project
            project.mkdir(parents=True)
            (project / 'circuit.xbc').write_bytes(b'test circuit')
            (project / 'schema.json').write_bytes(b'{}')
            (project / 'pk.bin').write_bytes(b'test only')
            (project / 'vk.bin').write_bytes(compressed_vk(vk))
            (project / 'metadata.json').write_text(json.dumps(dict(
                production_safe=False, deterministic_rng_seed=seed, num_public_inputs=fields,
                circuit_hash=digest(b'test circuit'), verifying_key_sha256=vk_digest)))
        fixture = {name:(folder, digest(b'test circuit'), digest(b'{}'))
                   for name, (folder, _, _) in s.fresh.CIRCUITS.items()}
        override = patch.object(s.fresh, 'CIRCUITS', fixture)
        override.start()
        self.addCleanup(override.stop)

    def test_isolated_bridge_and_exact_files(self):
        s.stage(self.work, self.cli, self.out)
        self.assertEqual({x.name for x in self.out.iterdir()},
                         {'xark', 'projects', 'verifier', 'worker_xark.py', 'DO_NOT_DEPLOY.txt'})
        for name in s.SEEDED:
            self.assertEqual({f.name for f in (self.out / 'projects' / name).iterdir()},
                             {'circuit.xbc', 'schema.json', 'vk.bin', 'pk.bin', 'metadata.json'})
        bridge = runpy.run_path(str(self.out / 'worker_xark.py'))
        self.assertEqual(bridge['RELEASE'], Path('/release'))
        with patch.dict(bridge['dispatch'].__globals__, RELEASE=self.out):
            (self.out / 'DO_NOT_DEPLOY.txt').write_text('wrong marker')
            with self.assertRaises(ValueError):
                bridge['dispatch']([])
        with self.assertRaises(FileExistsError):
            s.stage(self.work, self.cli, self.out)

    def test_refuse_non_test_setup(self):
        path = self.build['market'] / 'metadata.json'
        path.write_text(json.dumps(dict(json.loads(path.read_bytes()), production_safe=True)))
        with self.assertRaises(ValueError):
            s.stage(self.work, self.cli, self.out)
        self.assertFalse((self.out / 'DO_NOT_DEPLOY.txt').exists())

    def test_refuse_mismatched_test_key(self):
        (self.build['refund'] / 'vk.bin').write_bytes((self.build['market'] / 'vk.bin').read_bytes())
        with self.assertRaisesRegex(SystemExit, 'digest mismatch'):
            s.stage(self.work, self.cli, self.out)
        self.assertFalse((self.out / 'DO_NOT_DEPLOY.txt').exists())


if __name__ == '__main__':
    unittest.main()
