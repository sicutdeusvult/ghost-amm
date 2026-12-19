"""Exercise the worker CLI protocol using a fake Xark process and public bytes."""
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import worker_xark as bridge


FAKE = """#!/usr/bin/python3 -I
from pathlib import Path
import sys
action, project, *args = sys.argv[1:]
root = Path(project)
fault = (root / 'fault').read_text()
with (root / 'calls').open('a') as calls:
    print(action, file=calls)
print('witness must stay private', file=sys.stderr)
if fault == action:
    sys.exit(1)
flags = dict(zip(args[::2], args[1::2]))
fields = {'market': 33, 'refund': 6}[root.name]
if action == 'prove':
    assert Path(flags['--proving-key']) == root / 'pk.bin'
    assert Path(flags['--inputs']).read_bytes() == b'witness'
    out = Path(flags['--out'])
    out.mkdir()
    (out / 'proof.bin').write_bytes(b'proof')
    (out / 'public_inputs.bin').write_bytes((fields + (fault == 'count')).to_bytes(8, 'little')
                                            + bytes(fields * 32 - (fault == 'short')))
else:
    assert Path(flags['--verifying-key']) == root / 'vk.bin'
    assert Path(flags['--proof']).read_bytes() == b'proof'
    statement = Path(flags['--public-inputs']).read_bytes()[8:]
    if action == 'verify':
        if fault != 'silent':
            print('Proof verified')
    else:
        assert action == 'export'
        assert flags['--crate-name'] == f'ghost-{root.name}-verifier'
        out = Path(flags['--out'])
        out.mkdir()
        (out / 'verifying_key.solana.bin').write_bytes(
            bytes([fault == 'wrong_vk']) * (2624 if fields == 33 else 896))
        wire = bytes(256 - (fault == 'truncated')) + statement[:-1] + bytes([fault == 'changed'])
        (out / 'instruction_data.bin').write_bytes(wire)
"""


class WorkerXark(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name).resolve()
        self.release = self.root / 'release'
        self.release.mkdir()
        tool = self.release / 'xark'
        tool.write_text(FAKE)
        tool.chmod(0o500)
        self.addCleanup(os.chdir, Path.cwd())
        self.addCleanup(patch.stopall)
        patch.object(bridge, 'RELEASE', self.release).start()
        patch.object(bridge, 'TMP', self.root).start()
        patch.object(bridge.socket, 'if_nameindex', return_value=[(1, 'lo')]).start()
        patch.object(bridge.os, 'geteuid', return_value=1000).start()
        self.addCleanup(os.umask, os.umask(0o077))
        self.case = 0

    def prepare(self, name='market', basename='fill-3-v1-s104', fault=''):
        self.case += 1
        state = self.root / str(self.case) / 'state'
        state.mkdir(parents=True)
        os.chdir(self.root)
        project = self.release / 'projects' / name
        project.mkdir(parents=True, exist_ok=True)
        (project / 'fault').write_text(fault)
        self.calls = project / 'calls'
        self.calls.unlink(missing_ok=True)
        vk = self.release / 'deployments/mainnet/verifier' / f'{name}.verifying_key.solana.bin'
        vk.parent.mkdir(parents=True, exist_ok=True)
        vk.write_bytes(bytes(2624 if name == 'market' else 896))
        os.chdir(project)
        self.witness = state / (basename + '.json')
        self.witness.write_bytes(b'witness')
        proof = state / (basename + '.proof')
        self.export = state / (basename + '.export')
        self.prove_args = ['prove', '--inputs', str(self.witness), '--out', str(proof)]
        self.export_args = ['export', '--proof', str(proof / 'proof.bin'),
                            '--public-inputs', str(proof / 'public_inputs.bin'),
                            '--out', str(self.export), '--crate-name', f'ghost-{name}-verifier']

    def test_worker_requests(self):
        for basename in ('open-00aabbcc-s99', 'fill-4-v2-s107', 'claim-deadbeef-creator-v3-s124',
                         'claim-deadbeef-platform-v4-s130', 'refund-19-s242'):
            with self.subTest(basename=basename):
                refund = basename.startswith('refund')
                self.prepare('refund' if refund else 'market', basename)
                bridge.main(self.prove_args)
                self.witness.unlink()
                bridge.main(self.export_args)
                self.assertEqual(self.calls.read_text().split(), ['prove', 'verify', 'export'])
                self.assertEqual(len((self.export / 'instruction_data.bin').read_bytes()),
                                 256 + (192 if refund else 1056))
                self.assertFalse(self.witness.exists())

    def test_export_refuses_an_unremoved_witness(self):
        self.prepare()
        bridge.main(self.prove_args)
        with self.assertRaises(SystemExit):
            bridge.main(self.export_args)
        self.assertEqual(self.calls.read_text().split(), ['prove'])
        self.assertFalse(self.export.exists())

    def test_refusal_cleans_witness_and_reports_only_static_error(self):
        for fault in ('prove', 'count', 'short', 'verify', 'silent', 'export',
                      'wrong_vk', 'truncated', 'changed'):
            with self.subTest(fault=fault):
                self.prepare(fault=fault)
                with self.assertRaisesRegex(SystemExit, '^V70 worker proof check failed$'):
                    bridge.main(self.prove_args)
                    self.witness.unlink()
                    bridge.main(self.export_args)
                self.assertFalse(self.witness.exists())
                if fault in ('count', 'short', 'verify', 'silent'):
                    self.assertFalse(self.export.exists())

    def test_reject_crossed_or_supplemental_arguments(self):
        self.prepare()
        with self.assertRaises(SystemExit):
            bridge.main(self.prove_args + ['--proving-key', '/other'])
        self.assertFalse(self.calls.exists())
        self.prepare()
        bridge.main(self.prove_args)
        self.witness.unlink()
        with self.assertRaises(SystemExit):
            bridge.main(self.export_args[:-1] + ['ghost-refund-verifier'])
        self.assertFalse(self.witness.exists())
        self.assertEqual(self.calls.read_text().split(), ['prove'])
        self.prepare('refund')
        with self.assertRaises(SystemExit):
            bridge.main(self.prove_args)
        self.assertFalse(self.calls.exists())

    def test_reject_linked_input_and_existing_output(self):
        self.prepare()
        real = self.witness.rename(self.root / 'real')
        self.witness.symlink_to(real)
        with self.assertRaises(SystemExit):
            bridge.main(self.prove_args)
        self.assertEqual(real.read_bytes(), b'witness')
        self.assertFalse(self.calls.exists())
        self.prepare()
        Path(self.prove_args[-1]).mkdir()
        with self.assertRaises(SystemExit):
            bridge.main(self.prove_args)
        self.assertFalse(self.calls.exists())


if __name__ == '__main__':
    unittest.main()
