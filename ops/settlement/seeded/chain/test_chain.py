"""Offline tests of the isolated chain profile. No validator or wallet needed."""
import ast
from pathlib import Path
import runpy
import shutil
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import Mock

s = runpy.run_path(str(Path(__file__).with_name('stage.py')))


class Chain(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory(dir=s['ROOT'].parent)
        self.addCleanup(tmp.cleanup)
        self.runtime = Path(tmp.name).resolve()
        self.svm = self.runtime / 'tools/svm'
        self.svm.mkdir(parents=True)
        for name in s['MODULES']:
            shutil.copyfile(s['ROOT'] / 'tools/svm' / name, self.svm / name)

    def test_identity_bound_before_deriving_accounts(self):
        copies = s['modules'](self.runtime)
        for name, code in copies.items():
            compile(code, name, 'exec')
            self.assertNotIn('def main(', code)
            s['checked'](self.svm / name, s['MODULES'][name])
        vm = copies['rehearse.py']
        identity = vm.index('GHOST = Pubkey.from_bytes(bytes([84]) * 32)')
        self.assertLess(identity, vm.index('RING, BUMP ='))
        self.assertLess(identity, vm.index('MARKET, MARKET_BUMP ='))
        self.assertNotIn(s['RELEASE_SHA'], vm)
        self.assertIn(s['GHOST_SHA'], vm)
        self.assertIn(s['CREATION'], copies['launch.py'])
        self.assertIn(s['CONSTANTS'], copies['launch.py'])
        self.assertIn('Mainnet forbidden', copies['validator.py'])

    def test_pool_selection_preserves_the_image_guards(self):
        legacy = s['modules'](self.runtime)
        current = s['modules'](self.runtime, profile=s['ROTATED'])
        old = f"PROFILE = '{s['ARCHIVED']}'"
        self.assertIn(old, legacy['validator.py'])
        self.assertIn('PROFILE = vm.ROTATED', current['validator.py'])
        self.assertIn('vm.load(pool, *vm.POOL_PROFILES[PROFILE])', current['validator.py'])
        self.assertIn('ROTATED = "' + s['ROTATED'] + '"', current['rehearse.py'])
        self.assertEqual(current, {**legacy, 'validator.py':
                                   legacy['validator.py'].replace(old, 'PROFILE = vm.ROTATED')})
        with self.assertRaisesRegex(ValueError, 'profile'):
            s['modules'](self.runtime, profile='latest')

    def test_immutable_templates(self):
        path = self.svm / 'launch.py'
        (self.svm / 'alias').hardlink_to(path)
        with self.assertRaisesRegex(ValueError, 'Unsafe'):
            s['modules'](self.runtime)
        path.unlink()
        path.symlink_to(self.svm / 'alias')
        with self.assertRaisesRegex(ValueError, 'Unsafe'):
            s['modules'](self.runtime)
        path.unlink()
        path.write_bytes((self.svm / 'alias').read_bytes() + b'\n')
        with self.assertRaisesRegex(ValueError, 'profile'):
            s['modules'](self.runtime)

    def test_wrong_directory_fixture_or_image(self):
        with self.assertRaisesRegex(ValueError, 'checkout'):
            s['stage'](s['ROOT'], {})
        pins = dict(program=s['PROGRAM'], creation_sha=s['CREATION'])
        for field in pins:
            with self.assertRaisesRegex(ValueError, 'fixture'):
                s['stage'](self.runtime, {**pins, field: 'other'})
        (self.runtime / 'ghost.so').write_bytes(b'\x7fELF' + bytes(s['GHOST_SIZE'] - 4))
        with self.assertRaisesRegex(ValueError, 'profile'):
            s['test_image'](self.runtime)

    def test_only_settlement_before_any_image_or_ledger_access(self):
        code = s['modules'](self.runtime)['validator.py']
        # Exercise only the generated function, with no RPC, binary loader,
        # filesystem setup or subprocess in its namespace.
        tree = ast.parse(code)
        tree.body = [node for node in tree.body if isinstance(node, ast.FunctionDef) and node.name == 'scenario']
        calls = []
        path = Mock(wraps=Path)
        path.cwd.return_value = Path('/tmp')
        loader = Mock(side_effect=RuntimeError('image check'))
        scope = dict(check_isolation=lambda: calls.append('isolated'), check=s['require'], Path=path,
                     vm=SimpleNamespace(load=loader), VALIDATOR='test')
        exec(compile(tree, 'validator.py', 'exec'), scope)
        args = dict(binary=Path('/runtime/validator'), ghost=Path('/runtime/ghost.so'),
                    pool=Path('/runtime/pool.so'), work_root=Path('/work'), images=[],
                    mode='settle', fixture=([], []))
        for change in (dict(mode='worker'), dict(mode='creation'), dict(control_only=True),
                       dict(opening={}), dict(fixture=([1], [])), dict(work_root=Path('/other')),
                       dict(ghost=Path('/other.so')), dict(binary=Path('/other'))):
            with self.assertRaisesRegex(ValueError, 'paths'):
                scope['scenario'](**{**args, **change})
            self.assertEqual(calls, ['isolated'])
            calls.clear()
        loader.assert_not_called()
        with self.assertRaisesRegex(RuntimeError, 'image check'):
            scope['scenario'](**args)
        loader.assert_called_once_with(args['binary'], 256_000_000, 'test')


if __name__ == '__main__':
    unittest.main()
