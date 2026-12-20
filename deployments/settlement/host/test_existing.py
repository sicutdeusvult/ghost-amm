"""Simulated Linux mounts only. No raw devices, privileged calls or service starts."""
from contextlib import nullcontext, redirect_stdout
import io
import json
import os
from pathlib import Path
import stat
import sys
from types import SimpleNamespace
import unittest
from unittest.mock import Mock, patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import existing as e

PINS = [f"{i:08d}-0123-abcd-4567-000000000000" for i in range(1, 4)]
ARGS = [value for pair in zip(e.FLAGS, PINS) for value in pair]
MOUNTS = [Path(p) for p in ("/srv/ghost-state", "/srv/ghost-vault", "/var/lib/ghost-fee-signer")]


class Existing(unittest.TestCase):
    def mock(self, *args, **kwargs):
        cm = patch.object(*args, **kwargs)
        self.addCleanup(cm.stop)
        return cm.start()

    def setUp(self):
        self.mock(e, "os", SimpleNamespace(**vars(os)))
        self.host = Mock(STATE=MOUNTS[0], VAULT=MOUNTS[1], JOURNAL=MOUNTS[2])
        self.host._swap.return_value = "disabled"
        self.host._scratch.return_value = "private_tmpfs"
        self.volume = Mock()
        lookup = dict(zip(MOUNTS, [1, 2, 3]))
        lookup.update({e.DEV: 9, e.DEV / "disk/by-uuid": 10})
        self.volume.directory.side_effect = lambda path: nullcontext(lookup[path])
        self.volume.guard.verify_mount.side_effect = lambda path, fd: str(fd)
        self.volume.guard.mount_id.side_effect = lambda fd: str(min(3, fd))
        self.volume.guard.DIR = os.O_DIRECTORY | os.O_NOFOLLOW
        self.mock(e, "modules", return_value=(self.host, self.volume))
        self.worker = Mock(pw_uid=42, pw_gid=43)
        self.signer = Mock(pw_uid=44, pw_gid=45)
        self.mock(e.pwd, "getpwnam", side_effect={"ghost": self.worker, "ghost-signer": self.signer}.__getitem__)
        self.mock(e.os, "geteuid", return_value=0)
        self.mock(e.os, "uname", return_value=Mock(sysname="Linux", machine="x86_64", release="6.8.0"))
        self.lock = self.mock(e.fcntl, "flock")
        self.info = {i: Mock(st_mode=stat.S_IFDIR | 0o700, st_uid=42 if i < 3 else 44,
                             st_dev=min(i, 3), st_ino=i) for i in range(1, 5)}
        self.info.update({i + 11: Mock(st_mode=stat.S_IFBLK, st_rdev=i + 1, st_dev=77, st_ino=i + 1)
                          for i in range(3)})
        self.mock(e.os, "fstat", side_effect=self.info.__getitem__)
        self.space = Mock(f_flag=0, f_bavail=16, f_favail=2)
        self.mock(e.os, "fstatvfs", return_value=self.space)
        self.entries = {3: ["lost+found"], 4: []}
        self.mock(e.os, "listdir", side_effect=self.entries.__getitem__)
        self.alias = Mock(st_mode=stat.S_IFLNK, st_uid=0)
        self.nodes = {"sda": 11, "sdb": 12, "sdc": 13, "lost+found": 4}
        self.mock(e.os, "stat", side_effect=lambda n, *, dir_fd, follow_symlinks:
                  self.alias if dir_fd == 10 else self.info[self.nodes[n]])
        self.link = self.mock(e.os, "readlink", side_effect=lambda n, **kw: "../../sd" + "abc"[PINS.index(n)])
        self.open = self.mock(e.os, "open", side_effect=lambda n, *args, **kw: self.nodes[n])
        self.mock(e.os, "close")
        self.probes = PINS.copy()
        self.pairs = []
        self.mock(e, "run", side_effect=self.command)

    def command(self, cmd, **kwargs):
        if cmd[0] == "/usr/sbin/blkid":
            fd, = kwargs["pass_fds"]
            self.assertEqual(cmd, ["/usr/sbin/blkid", "-p", "-s", "UUID", "-o", "value", f"/proc/self/fd/{fd}"])
            return self.probes[fd - 11] + "\n"
        self.pairs.append((cmd, kwargs))
        result = "pair_prepared" if "--prepare" in cmd else "pair_checked"
        return json.dumps(dict(e.RESULT, result=result))

    def invoke(self, argv, expected="refused"):
        with redirect_stdout(io.StringIO()) as out:
            self.assertEqual(e.main(argv), 2 if expected == "refused" else 0)
        self.assertEqual(json.loads(out.getvalue()), dict(
            result=expected, release="BLOCKED", production_storage_qualified=False,
            release_authorized=False, worker_started=False, signer_started=False))

    def test_check_default_and_explicit_worker_only_preparation(self):
        self.invoke(ARGS, "pair_checked")
        self.invoke(ARGS + ["--prepare"], "pair_prepared")
        self.assertEqual(len(self.pairs), 2)
        for i, (cmd, options) in enumerate(self.pairs):
            self.assertEqual(cmd[:6], ["/usr/bin/python3", "-I", "-B", "-S", str(e.OPS / "prepare_storage.py"), "pair"])
            self.assertEqual(options, dict(user=42, group=43, extra_groups=(), umask=0o077))
            self.assertEqual(cmd.count("--prepare"), i)
            for path, flag, pin, dev in zip(MOUNTS, ("--source", "--target"), PINS, ("sda", "sdb")):
                self.assertEqual(cmd[cmd.index(flag) + 1], str(path))
                self.assertEqual(cmd[cmd.index(flag + "-id") + 1], pin.replace("-", ""))
                self.assertEqual(cmd[cmd.index(flag + "-device") + 1], "/dev/" + dev)
            self.assertNotIn(str(MOUNTS[2]), cmd)
            self.assertNotIn("/dev/sdc", cmd)
        self.assertEqual(self.lock.call_count, 2)
        self.assertTrue(all(call.args[1] & os.O_NOFOLLOW for call in self.open.call_args_list))

    def test_bad_arguments_no_dispatch(self):
        for bad in (PINS[0], PINS[2].upper(), "0" * 36, str(e.uuid.UUID(int=0)), "../x"):
            self.invoke(ARGS[:-1] + [bad])
        for bad in (["--prep"], ["--prepare", "--prepare"], ["--state-uuid", PINS[1]]):
            self.invoke(ARGS + bad)
        e.run.assert_not_called()

    def test_stale_alias_wrong_uuid_and_changed_node(self):
        self.probes[1] = PINS[2]
        self.invoke(ARGS + ["--prepare"])
        self.probes[:] = PINS
        with patch.object(e.os, "readlink", return_value="../../subdir/sda"):
            self.invoke(ARGS)
        with patch.object(e.os, "open", return_value=12):
            self.invoke(ARGS)
        for obj, change in [(self.alias, dict(st_uid=42)), (self.info[11], dict(st_mode=stat.S_IFLNK)),
                            (self.info[13], dict(st_rdev=2)), (self.info[2], dict(st_dev=1))]:
            with patch.multiple(obj, **change):
                self.invoke(ARGS + ["--prepare"])
        self.assertFalse(self.pairs)

    def test_permissions_mount_and_scratch(self):
        for obj, change in [(self.signer, dict(pw_uid=42)), (self.worker, dict(pw_gid=0)),
                            (self.info[1], dict(st_uid=0)), (self.info[3], dict(st_mode=stat.S_IFDIR | 0o750)),
                            (self.info[4], dict(st_uid=0)), (self.space, dict(f_flag=os.ST_RDONLY))]:
            with patch.multiple(obj, **change):
                self.invoke(ARGS + ["--prepare"])
        with patch.object(e.os, "geteuid", return_value=42):
            self.invoke(ARGS)
        with patch.object(self.host, "_swap", return_value="enabled"):
            self.invoke(ARGS)
        with patch.object(self.host, "_scratch", return_value="missing"):
            self.invoke(ARGS)
        self.volume.guard.verify_mount.side_effect = ValueError("PRIVATE")
        self.invoke(ARGS)
        self.assertFalse(self.pairs)

    def test_busy_or_nonempty_signer_and_partial_pair_failure(self):
        self.entries[4] = ["old"]
        self.invoke(ARGS + ["--prepare"])
        self.entries[3] = ["ledger.v1"]
        self.invoke(ARGS + ["--prepare"])
        self.entries[3] = []
        self.lock.side_effect = BlockingIOError
        self.invoke(ARGS + ["--prepare"])
        self.assertFalse(self.pairs)
        self.lock.side_effect = None
        e.run.side_effect = [*PINS, '{"result":"pair_prepared"}']
        self.invoke(ARGS + ["--prepare"])

    def test_device_rechecked_after_child(self):
        e.run.side_effect = [*PINS, json.dumps(dict(e.RESULT, result="pair_prepared")), PINS[1]]
        self.invoke(ARGS + ["--prepare"])
        self.assertEqual(e.run.call_count, 5)


if __name__ == "__main__":
    unittest.main()
