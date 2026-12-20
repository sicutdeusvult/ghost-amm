"""Exercise the private staging layout with disposable data and simulated inventory results."""
from contextlib import redirect_stdout
import io
import json
import os
from pathlib import Path
import stat
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import prepare_inputs as p


class PrepareInputs(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(dir=p.audit.ROOT.parent)
        self.addCleanup(temp.cleanup)
        root = Path(temp.name).resolve()
        self.v70, self.v62a = root / 'original', root / 'old'
        self.out = root / 'private' / 'inputs'
        self.out.parent.mkdir(mode=0o700)
        self.values, self.power = root / 'values', root / 'ptau'
        self.xark = self.v62a / 'tools/xark'
        for path in [self.values, self.power, self.xark, *(self.v70 / f for f in p.bundle_files())]:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(path.name.encode())
        self.args = dict(v70=self.v70, v62a=self.v62a, out=self.out, values=self.values, ptau=self.power)
        self.ok = dict(inventory_ok=True, platform_owner_status='matched',
                       checks={str(i): True for i in range(9)})
        self.inventory = self.mock(p.audit, 'inventory', return_value=self.ok)
        self.mock(p.shutil, 'which', return_value='/usr/bin/node')
        self.mock(p.fresh, 'XARK', p.digest(self.xark))
        self.mock(p.fresh, 'CIRCUITS', {
            name: (folder, pin, p.audit.sha(b'schema.json'))
            for name, (folder, pin, _) in p.fresh.CIRCUITS.items()})

    def mock(self, *args, **kwargs):
        cm = patch.object(*args, **kwargs)
        self.addCleanup(cm.stop)
        return cm.start()

    def refuse(self, **overrides):
        with self.assertRaises((ValueError, OSError)):
            p.prepare(**(self.args | overrides))
        self.assertEqual(list(self.out.parent.iterdir()), [])

    def test_only_required_inputs_copied_and_checked_twice(self):
        for rel in ('wallet.json', 'keys/market/randomness', 'evidence/paths.txt', 'bin/ghost-service'):
            path = self.v70 / rel
            path.parent.mkdir(exist_ok=True)
            path.write_bytes(b'PRIVATE')
        self.assertEqual(p.prepare(**self.args), 48)
        self.assertEqual(self.inventory.call_count, 2)
        self.assertEqual(self.inventory.call_args_list[0].kwargs['bundle'], self.v70)
        self.assertEqual(self.inventory.call_args_list[1].kwargs['values'].name, 'values')
        self.assertNotEqual(self.inventory.call_args_list[1].kwargs['bundle'], self.v70)
        for entry in self.out.rglob('*'):
            self.assertFalse(entry.is_symlink())
            mode = stat.S_IMODE(entry.stat().st_mode)
            if entry.is_dir():
                self.assertEqual(mode, 0o700)
                continue
            self.assertEqual(mode, 0o500 if entry == self.out / 'bin/xark' else 0o400)
            self.assertEqual(entry.stat().st_nlink, 1)
            self.assertNotIn(b'PRIVATE', entry.read_bytes())
        self.assertEqual({f.name for f in self.out.iterdir()},
                         {'v70', 'bin', 'values', 'circuit.sha256', p.audit.POWER})
        self.assertEqual(list((self.out / 'bin').iterdir()), [self.out / 'bin/xark'])
        self.assertEqual(p.digest(self.out / 'circuit.sha256'), p.workspace.RECORD_SHA256)
        self.assertFalse((self.out / 'values').samefile(self.values))

    def test_failed_inventory_refuses_publication(self):
        for bad in (dict(inventory_ok=False), dict(platform_owner_status='owner_mismatch'), dict(checks={})):
            for reports in ([self.ok | bad], [self.ok, self.ok | bad]):
                self.inventory.side_effect = reports
                self.refuse()

    def test_untrusted_or_missing_input(self):
        for path in (self.xark, self.v70 / 'refund' / p.audit.BUILD / 'schema.json'):
            original = path.read_bytes()
            path.write_bytes(b'changed')
            self.refuse()
            path.write_bytes(original)
        self.values.unlink()
        self.refuse()
        self.values.symlink_to(self.power)
        self.refuse()
        self.values.unlink()
        os.link(self.power, self.values)
        self.refuse()
        self.values.unlink()
        os.mkfifo(self.values)
        self.refuse()
        self.inventory.assert_not_called()

    def test_existing_paths_and_unsafe_destinations(self):
        with patch.object(p.os, 'geteuid', return_value=0):
            self.refuse()
        self.refuse(out=Path('relative'))
        self.refuse(out=self.out.parent / 'missing' / 'inputs')
        self.v70.chmod(0o700)
        self.refuse(out=self.v70 / 'inputs')
        self.out.parent.chmod(0o755)
        self.refuse()
        self.out.parent.chmod(0o700)
        link = self.out.parent.parent / 'link'
        link.symlink_to(self.out.parent)
        self.refuse(out=link / 'inputs')
        self.out.mkdir()
        with self.assertRaises(ValueError):
            p.prepare(**self.args)
        self.assertFalse(list(self.out.iterdir()))
        self.inventory.assert_not_called()

    def test_changes_during_staging_and_exclusive_publication(self):
        def mutate(**paths):
            if paths['bundle'] != self.v70:
                self.values.write_bytes(b'changed')
            return self.ok

        self.inventory.side_effect = mutate
        self.refuse()
        stage = self.out.parent.parent / 'temporary'
        stage.mkdir()
        self.out.mkdir()
        with self.assertRaises(ValueError):
            p.publish(stage, self.out)
        self.assertTrue(stage.is_dir())

    def test_cli_fails_closed_without_raw_diagnostics(self):
        argv = [arg for k, v in self.args.items() for arg in ('--' + k, str(v))]
        self.inventory.side_effect = OSError('PRIVATE')
        for args in (argv, argv + ['--PRIVATE']):
            with redirect_stdout(io.StringIO()) as output:
                self.assertEqual(p.main(args), 2)
            self.assertEqual(json.loads(output.getvalue()), dict(
                release='BLOCKED', prepared=False, installed=False, worker_started=False))


if __name__ == '__main__':
    unittest.main()
