"""Offline local SPP checks. No sockets, executables, private data or downloads."""
from contextlib import ExitStack
from copy import deepcopy
import hashlib
import io
import json
import os
import stat
from types import SimpleNamespace
from pathlib import Path
import sys
import tempfile
import threading
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import prepare
import serve
import smoke
from replay_spp_v11 import REPORT, REPORT_HASH


class Pins(unittest.TestCase):
    def test_inventory_matches_release_and_local_report(self):
        ref = prepare.reference()
        report = json.loads(prepare.pinned(REPORT, REPORT_HASH))
        self.assertEqual(prepare.REBUILD['prover_sha256'], serve.PROVER[1])
        self.assertEqual(report['upstream_commit'], ref['upstream']['commit'])
        self.assertEqual(serve.KEYS.keys(), ref['keys'].keys())
        self.assertEqual(serve.KEYS.keys(), smoke.REQUESTS.keys())
        self.assertEqual(len(serve.KEYS), 4)
        for k, (size, sha) in serve.KEYS.items():
            self.assertEqual(sha, ref['keys'][k])
            self.assertEqual(sha, report['key_sha256'][k])
            self.assertEqual(size, report['key_bytes'][k])
            self.assertNotEqual(sha, ref['previous_keys'][k])

    def test_go_instrumentation_and_credential_settings_are_not_inherited(self):
        with patch.dict(os.environ, {'GOFLAGS': '-race', 'GOAUTH': 'netrc',
                                     'GOTOOLCHAIN': 'auto', 'PROVER_API_KEY': 'unused'}):
            env = prepare.build_environment(Path('/scratch'))
        self.assertEqual(env['GOAUTH'], 'off')
        self.assertEqual(env['GOWORK'], 'off')
        self.assertEqual(env['GOTOOLCHAIN'], 'local')
        self.assertNotIn('GOFLAGS', env)
        self.assertNotIn('PROVER_API_KEY', env)

    def test_exact_loopback_routes_and_no_legacy_or_fallback(self):
        cmd = serve.command(Path('/spr'))
        self.assertEqual(cmd[:2], ['/spr/prover', 'start'])
        self.assertIn('--legacy-prove-paths=false', cmd)
        self.assertIn('--auto-download=false', cmd)
        self.assertEqual(cmd[cmd.index('--prover-address') + 1], '127.0.0.1:3001')
        self.assertEqual(cmd[cmd.index('--metrics-address') + 1], '127.0.0.1:9998')
        self.assertEqual([cmd[i + 1] for i, t in enumerate(cmd) if t == '--serve'], serve.NAMES)
        self.assertEqual(len(set(serve.NAMES)), 4)

    def test_no_external_interface_or_root(self):
        for uid, devices in [(0, [(1, 'lo')]), (1000, [(1, 'lo'), (2, 'eth0')]), (1000, [])]:
            with patch.object(os, 'geteuid', return_value=uid), \
                    patch.object(serve.socket, 'if_nameindex', return_value=devices), \
                    patch.object(serve.socket, 'socket') as sock, self.assertRaises(ValueError):
                serve.isolation()
            sock.assert_not_called()

    def test_altered_request_blocked_before_post(self):
        with patch.object(smoke.http.client, 'HTTPConnection') as conn, self.assertRaises(ValueError):
            smoke.request(next(iter(serve.KEYS)), b'{}')
        conn.assert_not_called()


class Bundle(unittest.TestCase):
    def setUp(self):
        stack = ExitStack()
        self.addCleanup(stack.close)
        self.tmp = Path(stack.enter_context(tempfile.TemporaryDirectory())).resolve()
        self.root = self.tmp / 'spr'
        self.root.mkdir(mode=0o700)
        self.binary = self.root / 'prover'
        self.binary.write_bytes(b'fake')
        self.binary.chmod(0o500)
        (self.root / 'keys').mkdir(mode=0o700)
        self.key = self.root / 'keys' / 'a.key'
        self.key.write_bytes(b'abc')
        self.key.chmod(0o600)
        stack.enter_context(patch.object(serve, 'PROVER', (4, hashlib.sha256(b'fake').hexdigest())))
        stack.enter_context(patch.object(serve, 'KEYS', {'a.key': (3, hashlib.sha256(b'abc').hexdigest())}))

    def test_plain_bundle_and_changed_key(self):
        serve.verify(self.root)
        for content in [b'xyz', b'ab', b'abcd']:
            self.key.write_bytes(content)
            with self.assertRaises(ValueError):
                serve.verify(self.root)

    def test_symlinks_hardlinks_and_surplus_files(self):
        extra = self.tmp / 'outside'
        extra.write_bytes(b'abc')
        self.key.unlink()
        self.key.symlink_to(extra)
        with self.assertRaises(ValueError):
            serve.verify(self.root)
        self.key.unlink()
        os.link(extra, self.key)
        with self.assertRaises(ValueError):
            serve.verify(self.root)
        extra.unlink()
        serve.verify(self.root)
        self.key.with_name('old.key').write_bytes(b'old')
        with self.assertRaises(ValueError):
            serve.verify(self.root)

    def test_mutable_bundle_permissions_and_unexecutable_prover(self):
        for path, mode in [(self.root, 0o777), (self.key, 0o620), (self.binary, 0o400)]:
            previous = path.stat().st_mode & 0o777
            path.chmod(mode)
            with self.assertRaises(ValueError):
                serve.verify(self.root)
            path.chmod(previous)

    def test_no_overwrites_or_ambiguous_destinations(self):
        link = self.tmp / 'link'
        link.symlink_to(self.root)
        for path in [Path('relative'), self.root, link / 'new', prepare.ROOT / 'local-spp-test']:
            with self.assertRaises(ValueError):
                prepare.destination(path)


class Service(unittest.TestCase):
    def setUp(self):
        self.health = dict(indexed=False, status='ok', keys=serve.NAMES.copy(),
                           circuits=['transfer-eddsa-ring', 'transfer-ring'])
        self.catalog = {'keys': [dict(name=name, artifacts=[dict(format='gnark', size=size, sha256=sha)])
                                 for name, (size, sha) in serve.KEYS.items()]}

    def test_health_must_match_served_keys(self):
        serve.metadata(self.health, self.catalog)
        for field, altered in [('indexed', True), ('status', 'loading'), ('keys', serve.NAMES[:1]),
                               ('keys', serve.NAMES + ['other']), ('circuits', ['transfer-ring'])]:
            with self.assertRaises(ValueError):
                serve.metadata({**self.health, field: altered}, self.catalog)

    def test_wrong_digest_size_duplicate_gnark_and_alias_rejected(self):
        row = self.catalog['keys'][0]
        self.catalog['keys'].append(dict(name='unrelated.key', artifacts=[]))
        row['artifacts'].append(dict(format='zopro'))
        serve.metadata(self.health, self.catalog)
        for change in [{'sha256': '0' * 64}, {'size': 1}, {'format': 'zopro'}]:
            bad = deepcopy(self.catalog)
            bad['keys'][0]['artifacts'][0].update(change)
            with self.assertRaises(ValueError):
                serve.metadata(self.health, bad)
        for alias in (row['name'], row['name'].removesuffix('.key')):
            bad = deepcopy(self.catalog)
            bad['keys'].append(dict(name=alias, artifacts=[]))
            with self.assertRaises(ValueError):
                serve.metadata(self.health, bad)
        row['artifacts'].append(row['artifacts'][0])
        with self.assertRaises(ValueError):
            serve.metadata(self.health, self.catalog)

    def test_startup_version_warning_cannot_count_as_success(self):
        signal = threading.Event()
        ready = threading.Event()
        class Log(io.BytesIO):
            def readline(self, *args):
                if self.tell() == len(self.getvalue()):
                    self.eof_warning = signal.is_set()
                return super().readline(*args)
        for first, warning in [(b'', False), (b'gnark version (binary) mismatch\n', True)]:
            log = Log(first + b'Successfully preloaded all keys count=4\n')
            signal.clear()
            ready.clear()
            serve.drain(log, ready, signal)
            self.assertTrue(ready.is_set())
            self.assertEqual(log.eof_warning, warning)
            self.assertTrue(signal.is_set())  # EOF stops the session.


class Managed(unittest.TestCase):
    def test_only_immutable_root_owned_bundle(self):
        root = Path('/opt/ghost-spp')
        self.assertRaises(ValueError, serve.managed_bundle, Path('/tmp'))

        def check(mode=0o555, uid=0):
            def metadata(path):
                if path in root.parents:
                    return SimpleNamespace(st_mode=stat.S_IFDIR | 0o755, st_uid=0)
                if path in (root, root / 'keys'):
                    return SimpleNamespace(st_mode=stat.S_IFDIR | 0o555, st_uid=0, st_gid=0)
                leaf = mode if path.name == 'prover' else 0o444
                return SimpleNamespace(st_mode=stat.S_IFREG | leaf, st_uid=uid, st_gid=0)
            with patch.object(Path, 'lstat', metadata), patch.object(os, 'listxattr', return_value=[]):
                serve.managed_bundle(root)
        check()
        self.assertRaises(ValueError, check, mode=0o755)
        self.assertRaises(ValueError, check, uid=1234)

    def test_notification_uses_only_manager_socket(self):
        with patch.object(serve.socket, 'socket') as sock:
            for path in ('@external', '/run/../tmp/sock', '/tmp/notify'):
                self.assertRaises(ValueError, serve.notify_ready, path)
            sock.assert_not_called()
            channel = sock.return_value.__enter__.return_value
            channel.sendto.return_value = 7
            serve.notify_ready('/run/systemd/notify')
            channel.sendto.assert_called_once_with(b'READY=1', '/run/systemd/notify')
            channel.sendto.return_value = 0
            self.assertRaises(ValueError, serve.notify_ready, '/run/systemd/notify')

    def test_proxy_and_prover_share_only_private_network(self):
        units = Path(__file__).parent / 'units'
        local = (units / 'ghost-local-spp.service').read_text().splitlines()
        proxy = (units / 'ghost-spp-proxy.service').read_text().splitlines()
        sock = (units / 'ghost-spp-proxy.socket').read_text().splitlines()
        for lines in (local, proxy):
            for line in ('PrivateNetwork=yes', 'NoNewPrivileges=yes', 'User=ghost-prover',
                         'ProtectSystem=strict', 'LimitCORE=0', 'MemorySwapMax=0', 'Type=notify'):
                self.assertIn(line, lines)
            denied = {path.lstrip('-') for line in lines if line.startswith('InaccessiblePaths=')
                      for path in line.split('=', 1)[1].split()}
            self.assertTrue({'/srv/ghost-state', '/srv/ghost-vault', '/run/ghost-worker-secrets',
                             '/run/ghost-signer-secrets', '/var/lib/ghost-fee-signer'} <= denied)
        self.assertIn('NotifyAccess=main', local)
        self.assertIn('JoinsNamespaceOf=ghost-local-spp.service', proxy)
        self.assertIn('After=ghost-local-spp.service ghost-spp-proxy.socket', proxy)
        self.assertIn('BindsTo=ghost-local-spp.service ghost-spp-proxy.socket', proxy)
        self.assertEqual([line for line in proxy if line.startswith('ExecStart=')], [
            'ExecStart=/usr/lib/systemd/systemd-socket-proxyd --connections-max=8 127.0.0.1:3001'])
        self.assertEqual([line for line in sock if line.startswith('Listen')], [
            'ListenStream=/run/ghost-spp.sock'])
        for line in ('SocketMode=0600', 'SocketUser=ghost', 'SocketGroup=ghost', 'RemoveOnStop=yes'):
            self.assertIn(line, sock)


if __name__ == '__main__':
    unittest.main()
