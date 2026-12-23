"""Offline unit tests. Use --bundle for a fresh local four-proof rehearsal."""
from contextlib import ExitStack
import hashlib
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_prover
import proving
from proving import prepare, serve, smoke


class Inventory(unittest.TestCase):
    def setUp(self):
        stack = ExitStack()
        self.addCleanup(stack.close)
        self.root = Path(stack.enter_context(tempfile.TemporaryDirectory())).resolve()
        (self.root / 'spr').mkdir()
        (self.root / 'new-check').write_bytes(b'test')
        inputs = self.root / 'inputs'
        inputs.mkdir(mode=0o700)
        for leaf in proving.LEAVES:
            (inputs / leaf).write_bytes(b'test')
        self.request = inputs / (next(iter(smoke.REQUESTS)) + '.request')
        stack.enter_context(patch.dict(smoke.REQUESTS, dict.fromkeys(smoke.REQUESTS,
                                                                    hashlib.sha256(b'test').hexdigest())))
        self.bundle = stack.enter_context(patch.object(serve, 'verify'))
        self.verifier = stack.enter_context(patch.object(serve, 'check_file'))

    def test_only_public_runtime_inventory(self):
        proving.inspect(self.root)
        self.bundle.assert_called_once_with(self.root / 'spr')
        self.verifier.assert_called_once_with(self.root / 'new-check',
                                              (17_548_670, prepare.REBUILD['verifier_sha256']), executable=True)
        (self.root / 'replies').mkdir()
        with self.assertRaises(ValueError):
            proving.inspect(self.root)

    def test_request_pins_and_links(self):
        self.request.write_bytes(b'changed')
        with self.assertRaises(ValueError):
            proving.inspect(self.root)
        self.request.unlink()
        self.request.symlink_to(self.root / 'new-check')
        with self.assertRaises(ValueError):
            proving.inspect(self.root)

    def test_never_replace_existing_output(self):
        with patch.object(prepare, 'fetch') as fetch, self.assertRaises(ValueError):
            build_prover.build(self.root, self.root)
        fetch.assert_not_called()

    def test_native_runtime_path_and_wrong_compiler(self):
        work = self.root
        go = work / 'go/bin/go'
        go.parent.mkdir(parents=True)
        go.write_bytes(b'fake')
        go.chmod(0o500)
        with patch.dict(os.environ, PATH='/usr/bin'), patch.object(prepare, 'run') as invoke:
            with self.assertRaises(ValueError):
                build_prover.toolchain(work)
            invoke.assert_not_called()
            with patch.object(build_prover, 'GO_SHA256', prepare.digest(go)):
                invoke.return_value = prepare.GO
                build_prover.toolchain(work)
            env = invoke.call_args.args[-1]
            self.assertEqual(env['PATH'].split(':')[0], str(go.parent))
            self.assertEqual(env['GOMODCACHE'], str(work / 'modules/pkg/mod'))

    def test_archived_proof_is_rejected(self):
        report = json.loads(prepare.pinned(prepare.REPORT, prepare.REPORT_HASH))
        with tempfile.TemporaryDirectory() as work, patch.object(smoke, 'request', return_value=b'test'), \
                patch.object(serve, 'metadata'), patch.object(serve, 'get'), \
                patch.object(smoke, 'check', return_value={'proof_sha256': report['canonical_proof_sha256']}), \
                self.assertRaises(ValueError):
            proving.batch(self.root, Path(work).resolve(), lambda: None)


class Lifecycle(unittest.TestCase):
    def test_inherited_group_bit_is_confined_to_new_scratch(self):
        with tempfile.TemporaryDirectory() as parent:
            directory = Path(parent).resolve()
            directory.chmod(0o2700)
            with proving.private_temp(directory) as scratch:
                self.assertEqual(scratch.stat().st_mode & 0o7777, 0o700)
                child = scratch / 'bundle'
                child.mkdir(mode=0o700)
                self.assertEqual(child.stat().st_mode & 0o7777, 0o700)
            self.assertEqual(directory.stat().st_mode & 0o7777, 0o2700)
            self.assertFalse(scratch.exists())

    def test_root_cannot_launch(self):
        with patch.object(os, 'geteuid', return_value=0), patch.object(proving, 'inspect') as check, \
                self.assertRaises(ValueError), proving.backend(Path('/unused')):
            self.fail('unexpected backend')
        check.assert_not_called()

    @unittest.skipIf(os.geteuid() == 0, 'use an unprivileged user for private scratch')
    def test_only_command_no_inherited_secrets(self):
        with patch.object(proving, 'inspect'), \
                patch.object(proving.socket, 'socket'), patch.object(proving.subprocess, 'Popen') as launch, \
                patch.object(serve, 'drain', side_effect=lambda pipe, loaded, failed: loaded.set()), \
                patch.object(serve, 'get'), patch.object(serve, 'metadata'), patch.object(proving, 'batch') as batch:
            proc = launch.return_value
            proc.poll.return_value = None
            with proving.backend(Path('/unused')) as handler:
                self.assertEqual(set(launch.call_args.kwargs['env']),
                                 {'PATH', 'GOMAXPROCS', 'GOMEMLIMIT', 'HOME', 'TMPDIR'})
                self.assertEqual(launch.call_args.args[0], serve.command(Path('/unused/spr')))
                for invalid in ({}, 'prove_all', {'op': 'prove'}, {'op': 'prove_all', 'witness': ''}):
                    with self.assertRaises(ValueError):
                        handler(invalid)
                batch.assert_not_called()
                handler({'op': 'prove_all'})
                batch.assert_called_once()
                proc.poll.return_value = 1
                with self.assertRaises(ValueError):
                    handler({'op': 'prove_all'})
                proc.poll.return_value = None
            proc.terminate.assert_called_once()
            with self.assertRaises(ValueError):
                handler({'op': 'prove_all'})


def integration(root):
    with proving.backend(root) as handler:
        result = handler({'op': 'prove_all'})
    serve.require(result['proofs_verified'] == result['alternate_statements_rejected'] == 4
                  and result['proof_sha256'].keys() == smoke.REQUESTS.keys()
                  and result['synthetic'] is True and result['hosted_proof_requests'] == 0
                  and result['release'] == 'BLOCKED' and result['release_authorized'] is False)
    print(json.dumps(result, sort_keys=True))


if __name__ == '__main__':
    if len(sys.argv) == 3 and sys.argv[1] == '--bundle':
        integration(Path(sys.argv[2]).absolute())
    else:
        unittest.main()
