"""Offline metadata tests. All accounts, mount rows and resource limits are synthetic."""
from contextlib import nullcontext
from io import BytesIO
import json
import os
from pathlib import Path
import sys
from types import SimpleNamespace
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import host_check as host


class Host(unittest.TestCase):
    def mock(self, module, name, **options):
        manager = patch.object(module, name, **options)
        self.addCleanup(manager.stop)
        return manager.start()

    def setUp(self):
        self.render = Path('/var/data/ghost-test')
        self.accounts = {'ghost': 31001, 'ghost-signer': 31002}
        self.mock(host.pwd, 'getpwnam', side_effect=lambda n: SimpleNamespace(pw_uid=self.accounts[n]))
        self.mock(os, 'geteuid', return_value=31001)
        self.mock(host.resource, 'getrlimit', return_value=(-1, -1))
        self.mock(Path, 'open', return_value=BytesIO(b'Filename Type Size Used Priority\n'))
        self.metadata = {
            path: SimpleNamespace(st_uid=31002 if path == host.JOURNAL else 31001,
                                  st_mode=0o700, st_dev=i)
            for i, path in enumerate([host.STATE, host.VAULT, host.JOURNAL, host.SCRATCH, self.render], 10)
        }
        self.mock(os, 'stat', return_value=SimpleNamespace(st_dev=1))
        self.mock(os, 'fstat', side_effect=self.metadata.__getitem__)
        self.free = self.mock(os, 'fstatvfs', return_value=SimpleNamespace(
            f_flag=0, f_frsize=4096, f_bavail=host.FLOOR // 4096))
        self.directory = self.mock(host, '_directory', side_effect=nullcontext)
        self.mount = self.mock(host, '_mount', side_effect=lambda p:
                               (os.fsencode(p), True, b'tmpfs' if p == host.SCRATCH else b'ext4', True))

    def test_complete_metadata_does_not_authorize(self):
        report = host.inspect()
        self.assertTrue(report['distinct_devices'])
        self.assertEqual(report['proof_scratch'], 'private_tmpfs')
        self.assertEqual(report['swap'], 'disabled')
        self.assertEqual(report['signer_identity'], 'distinct')
        self.assertEqual(report['memlock'], 'unlimited')
        self.assertEqual(report['render_disk']['layout'], 'not_requested')
        self.assertEqual(report['release'], 'BLOCKED')
        self.assertIs(report['worker_started'], False)
        self.assertIs(report['production_storage_qualified'], False)
        self.assertNotRegex(json.dumps(report), r'[/]|3100[12]')

    def test_render_mount_is_separate_from_required_devices(self):
        info = self.metadata[self.render]
        info.st_uid, info.st_mode = 0, 0o2775
        self.free.return_value.f_bavail -= 1
        self.mount.side_effect = lambda p: (os.fsencode(p), p != self.render, b'ext4', True)
        report = host.inspect(self.render)
        self.assertEqual(report['render_disk'], dict(layout='managed_subdirectory',
                         filesystem='ext4', writable=True, owner='group_or_world_writable', free_1gib=False))
        self.assertEqual(report['state']['layout'], 'dedicated')
        self.assertTrue(report['distinct_devices'])
        self.assertNotIn(str(self.render), json.dumps(report))

    def test_alias_system_device_and_overlay(self):
        self.metadata[host.VAULT].st_dev = self.metadata[host.STATE].st_dev
        self.assertFalse(host.inspect()['distinct_devices'])
        self.metadata[host.VAULT].st_dev = 1
        report = host.inspect()
        self.assertIsNone(report['distinct_devices'])
        self.assertEqual(report['vault']['layout'], 'system_device')
        self.mount.side_effect = lambda p: (b'/', True, b'overlay', False)
        report = host.inspect()
        self.assertEqual(report['state']['layout'], 'not_mount')
        self.assertEqual(report['state']['filesystem'], 'other')
        self.assertFalse(report['state']['writable'])
        self.assertEqual(report['proof_scratch'], 'requires_writable_tmpfs')

    def test_closed_on_unavailable_metadata(self):
        self.mount.side_effect = FileNotFoundError('/unavailable')
        self.mock(host.resource, 'getrlimit', side_effect=ValueError('private'))
        self.accounts.clear()
        report = host.inspect(self.render)
        self.assertEqual(report['worker_identity'], 'missing')
        self.assertEqual(report['signer_identity'], 'missing')
        self.assertEqual(report['memlock'], 'unknown')
        self.assertEqual(report['proof_scratch'], 'unknown')
        self.assertEqual(report['render_disk']['layout'], 'unknown')
        self.assertIsNone(report['distinct_devices'])
        self.assertNotRegex(json.dumps(report), 'unavailable|private|/')
        self.directory.side_effect = FileNotFoundError
        self.assertEqual(host.inspect()['proof_scratch'], 'missing')

    def test_signer_permissions_and_uid_and_swap(self):
        self.metadata[host.JOURNAL].st_mode = 0o750
        self.assertEqual(host.inspect()['signer_journal']['owner'], 'not_private')
        self.accounts['ghost-signer'] = 31001
        self.mock(Path, 'open', return_value=BytesIO(b'Filename Type Size Used Priority\n/private'))
        self.mock(host.resource, 'getrlimit', return_value=(8192, 8192))
        report = host.inspect()
        self.assertEqual(report['signer_identity'], 'same_uid')
        self.assertEqual(report['swap'], 'enabled')
        self.assertEqual(report['memlock'], 'limited')
        self.assertNotIn('/private', json.dumps(report))


class Metadata(unittest.TestCase):
    def test_existing_server_projection(self):
        private = 'private-disk-and-operator'
        row = dict(name=private, type='disk', size=2 << 30, ro=False, rm=False, mountpoints=[None])
        variants = [{}, dict(type='loop'), dict(ro=True), dict(children=[{'name': private}]),
                    dict(rm=True), dict(mountpoints=['/' + private]), dict(size=1 << 30)]
        rows = [dict(row, **change, **{'maj:min': f'8:{i}'}) for i, change in enumerate(variants)]
        result = SimpleNamespace(stdout=json.dumps({'blockdevices': rows}).encode())
        base = dict(render_disk={}, release='BLOCKED', production_storage_qualified=False,
                    worker_started=False)
        with patch.object(host, 'inspect', return_value=base), \
                patch.object(host.subprocess, 'run', return_value=result) as run, \
                patch.object(os, 'uname', return_value=SimpleNamespace(release='6.8.1-WSL2-'+private)), \
                patch.object(Path, 'read_text', return_value='MemTotal: 1048576 kB'):
            data = host.existing()
        self.assertEqual(data['block_devices'], dict(fixed_disks=5, unmounted_whole_over_1gib=1))
        self.assertTrue(data['kernel_6_8_or_later'] and data['wsl'])
        self.assertEqual(data['memory_mib'], 1024)
        self.assertFalse(data['release_authorized'] or data['signer_started'] or data['worker_started'])
        self.assertFalse(data['production_storage_qualified'])
        self.assertNotIn(private, json.dumps(data))
        self.assertNotIn('render_disk', data)
        run.assert_called_once()
        self.assertEqual(run.call_args.args[0][0], '/usr/bin/lsblk')
        self.assertNotIn('SERIAL', str(run.call_args))

    def test_disk_inventory_unknown_when_unavailable_or_ambiguous(self):
        row = {'type':'disk', 'maj:min':'8:1', 'ro':True, 'rm':False}
        for raw in (b'{', b'{}', b'{"blockdevices":[null]}',
                    json.dumps({'blockdevices':[row, row]}).encode()):
            with patch.object(host.subprocess, 'run', return_value=SimpleNamespace(stdout=raw)):
                self.assertIsNone(host._disk_counts())
        with patch.object(host.subprocess, 'run', side_effect=host.subprocess.TimeoutExpired('lsblk', 10)):
            self.assertIsNone(host._disk_counts())

    def test_match_exact_open_mount(self):
        rows = (b'1 1 4:3 / / rw - ext4 /dev/other rw\n'
                rb'2 1 4:4 /private /sub\040path rw,nodev - xfs /dev/state rw' + b'\n')
        with patch.object(Path, 'read_bytes', side_effect=[b'mnt_id:\t2\n', rows]):
            self.assertEqual(host._mount(5), (b'/sub path', False, b'xfs', True))
        for info, layout in [(b'', rows), (b'mnt_id: 2\n', rows + rows),
                             (b'mnt_id: 2\n', b'2 1 4:3 / / rw\n')]:
            with patch.object(Path, 'read_bytes', side_effect=[info, layout]), self.assertRaises(ValueError):
                host._mount(5)

    def test_only_path_descriptors_and_no_parent_escape(self):
        with patch.object(os, 'open', side_effect=[3, 4, 5]) as opened, patch.object(os, 'close') as closed:
            with host._directory(host.STATE) as fd:
                self.assertEqual(fd, 5)
            self.assertEqual([x.args[0] for x in opened.call_args_list], ['/', 'srv', 'ghost-state'])
            self.assertEqual([x.args[0] for x in closed.call_args_list], [3, 4, 5])
            self.assertTrue(all(x.args[1] == os.O_PATH | os.O_DIRECTORY | os.O_NOFOLLOW | os.O_CLOEXEC
                                for x in opened.call_args_list))
            for path in (Path('/'), Path('../a'), Path('/a/../b')):
                with self.assertRaises(ValueError), host._directory(path):
                    self.fail()
            self.assertEqual(opened.call_count, 3)


if __name__ == '__main__':
    unittest.main()
