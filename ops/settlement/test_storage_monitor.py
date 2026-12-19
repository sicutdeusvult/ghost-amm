"""Offline storage supervision on disposable directories and local AF_UNIX sockets."""
from argparse import Namespace
import fcntl
import json
import os
from pathlib import Path
import selectors
import signal
import socket
import subprocess
import sys
import unittest
from unittest.mock import patch

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import guard
import storage_monitor as monitor
from test_guard import VolumeFixture


class Cycles:
    def __init__(self, *steps):
        self.steps = iter(steps)
        self.done = False

    def is_set(self):
        return self.done

    def wait(self, seconds):
        assert seconds == 10
        fn = next(self.steps, None)
        if fn is None:
            self.done = True
        else:
            fn()


class MonitorTests(VolumeFixture, unittest.TestCase):
    def setUp(self):
        super().setUp()
        self.isolated()
        self.options = Namespace(mount=str(self.mount), volume_id=self.id, min_free_bytes=1,
                                 mode="initial", interval=10, require_notify=False)
        self.cli = ["--mount", str(self.mount), "--volume-id", self.id,
                    "--min-free-bytes", "1", "--mode", "initial"]
        self.env = {k: v for k, v in os.environ.items()
                    if k not in ("NOTIFY_SOCKET", "WATCHDOG_PID", "WATCHDOG_USEC")}
        cleared = patch.dict(os.environ, self.env, clear=True)
        cleared.start()
        self.addCleanup(cleared.stop)
        silent = patch.object(monitor, "report")
        self.output = silent.start()
        self.addCleanup(silent.stop)

    def serve(self, *steps):
        monitor.supervise(self.options, Cycles(*steps))

    def restore(self):
        self.options.mode = "restore"
        for name in sorted(guard.STATE):
            file = self.work / name
            file.write_bytes(b"ok" if name in ("record.bin", "journal.tsv") else b"")
            file.chmod(0o600)

    def receiver(self):
        os.environ.update(NOTIFY_SOCKET="/run/notify", WATCHDOG_PID=str(os.getpid()), WATCHDOG_USEC="60000000")
        self.options.require_notify = True
        transport = patch.object(socket, "socket")
        factory = transport.start()
        self.addCleanup(transport.stop)
        self.sent = []
        def record(data, target):
            self.assertEqual(target, "/run/notify")
            self.sent.append(data)
            return len(data)
        sock = factory.return_value.__enter__.return_value
        sock.sendto.side_effect = record
        return sock

    def test_real_systemd_datagram(self):
        try:
            sock = socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM)
        except PermissionError:
            self.skipTest("local AF_UNIX datagrams disabled on this host")
        self.addCleanup(sock.close)
        addr = str(self.mount / "notify")
        sock.bind(addr)
        sock.settimeout(1)
        os.environ.update(NOTIFY_SOCKET=addr, WATCHDOG_PID=str(os.getpid()), WATCHDOG_USEC="60000000")
        self.options.require_notify = True
        self.serve(lambda: None)
        self.assertTrue(sock.recv(256).startswith(b"READY=1"))
        self.assertEqual(sock.recv(256), b"WATCHDOG=1")
        self.assertEqual(sock.recv(256), b"STOPPING=1")

    def test_holds_exclusive_lock_until_stopped_and_probes_once(self):
        def second_writer():
            with self.assertRaisesRegex(guard.Hold, "writer_active"), guard.reserve_writer(*self.args):
                self.fail()
        with patch.object(guard, "probe", wraps=guard.probe) as probe:
            self.serve(second_writer, second_writer)
            probe.assert_called_once()
        self.output.assert_called_once_with("storage_monitor_ready")
        self.assertEqual(list(self.work.iterdir()), [])
        self.assertEqual(set(os.listdir(self.base)), {"work", "volume-id"})
        with guard._checked(*self.args):
            pass

    def test_valid_restore_is_untouched(self):
        self.restore()
        def snapshot():
            return {p.name: (p.stat().st_ctime_ns, p.read_bytes()) for p in self.work.iterdir()}
        before = snapshot()
        self.serve(lambda: None)
        self.assertEqual(snapshot(), before)

    def test_marker_blocks_before_or_after_ready(self):
        def hold():
            (self.base / guard.PENDING).write_bytes(guard.BARRIER)
        with self.assertRaisesRegex(guard.Hold, "reconciliation_required"):
            self.serve(hold)
        self.output.reset_mock()
        with self.assertRaisesRegex(guard.Hold, "reconciliation_required"):
            self.serve()
        self.output.assert_not_called()
        self.assertEqual((self.base / guard.PENDING).read_bytes(), guard.BARRIER)

    def test_restore_inventory_and_same_size_change(self):
        self.restore()
        path = self.work / "record.bin"
        def rewrite():
            path.write_bytes(b"no")
            os.utime(path, ns=(1, 1))
        with self.assertRaisesRegex(guard.Hold, "state_changed"):
            self.serve(rewrite)
        with self.assertRaisesRegex(guard.Hold, "restore_inventory"):
            self.serve(path.unlink)

    def test_replaced_identity_with_same_value(self):
        def replace():
            self.identity.rename(self.mount / "old")
            self.identity.write_text(self.id + "\n")
            self.identity.chmod(0o600)
        with self.assertRaisesRegex(guard.Hold, "state_changed"):
            self.serve(replace)

    def test_changed_identity_or_work_permissions(self):
        with self.assertRaisesRegex(guard.Hold, "unsafe_mode"):
            self.serve(lambda: self.work.chmod(0o755))
        self.work.chmod(0o700)
        with self.assertRaisesRegex(guard.Hold, "wrong_volume"):
            self.serve(lambda: self.identity.write_text("00"*16 + "\n"))

    def test_replaced_work_and_symlinked_ancestor(self):
        def replace():
            self.work.rename(self.mount / "old")
            self.work.mkdir(mode=0o700)
        with self.assertRaisesRegex(guard.Hold, "state_changed"):
            self.serve(replace)
        def swap():
            self.base.rename(self.mount / "backup")
            self.base.symlink_to(self.mount / "backup")
        with self.assertRaises(OSError):
            self.serve(swap)

    def test_mount_or_lock_loss(self):
        with guard._checked(*self.args) as (lock, base):
            with patch.object(guard, "verify_mount", return_value="-1"):
                with self.assertRaisesRegex(guard.Hold, "mount_changed"):
                    monitor.inspect(self.options, lock, base)
            fcntl.flock(lock, fcntl.LOCK_UN)
            with self.assertRaisesRegex(guard.Hold, "lock_lost"):
                monitor.inspect(self.options, lock, base)

    def test_space_readonly_and_inodes_rechecked(self):
        for changed, reason in [({"f_bavail": 0}, "free_space"), ({"f_flag": os.ST_RDONLY}, "read_only"),
                                ({"f_favail": 0}, "free_inodes")]:
            free = Namespace(f_bavail=4, f_frsize=4096, f_flag=0, f_favail=2)
            with self.subTest(reason=reason), patch.object(os, "fstatvfs", return_value=free):
                with self.assertRaisesRegex(guard.Hold, reason):
                    self.serve(lambda: vars(free).update(changed))

    def test_systemd_heartbeat_and_stop(self):
        self.receiver()
        self.serve(lambda: None, lambda: None)
        self.assertTrue(self.sent[0].startswith(b"READY=1\nSTATUS="))
        self.assertEqual(self.sent[1:], [b"WATCHDOG=1", b"WATCHDOG=1", b"STOPPING=1"])
        for call in socket.socket.call_args_list:
            self.assertEqual(call.args, (socket.AF_UNIX, socket.SOCK_DGRAM))

    def test_no_heartbeat_for_stale_or_failed_check(self):
        self.receiver()
        with patch.object(monitor, "now", side_effect=[100, 101, 131]):
            with self.assertRaisesRegex(guard.Hold, "stale_check"):
                self.serve(lambda: None)
        with self.assertRaisesRegex(guard.Hold, "initial_state_exists"):
            self.serve(lambda: (self.work / "unexpected").touch())
        self.assertEqual(len(self.sent), 2)
        self.assertTrue(all(x.startswith(b"READY=1") for x in self.sent))

    def test_configuration_fails_before_probe(self):
        self.options.require_notify = True
        for env in ({}, {"NOTIFY_SOCKET": "/tmp/x"}, {"NOTIFY_SOCKET": "bad", "WATCHDOG_USEC": "60000000"},
                    {"NOTIFY_SOCKET": "/tmp/x", "WATCHDOG_PID": "0", "WATCHDOG_USEC": "60000000"},
                    {"NOTIFY_SOCKET": "/tmp/x", "WATCHDOG_USEC": "12000000"}):
            with self.subTest(env=env), patch.dict(os.environ, env, clear=True), patch.object(guard, "probe") as probe:
                with self.assertRaises(guard.Hold):
                    self.serve()
                probe.assert_not_called()
        self.output.assert_not_called()

    def test_lost_socket_is_fatal(self):
        sock = self.receiver()
        def disconnect():
            sock.sendto.side_effect = OSError("receiver unavailable")
        with self.assertRaises(OSError):
            self.serve(disconnect)
        self.assertEqual(len(self.sent), 1)
        with guard._checked(*self.args):
            pass

    def test_invalid_cli_and_mount_never_print_volume_or_paths(self):
        for args in (self.cli, self.cli + ["--interval", "0"], self.cli + ["--unknown", self.id]):
            proc = subprocess.run([sys.executable, "-I", "-B", HERE / "storage_monitor.py", *args],
                                  capture_output=True, timeout=5)
            self.assertEqual(proc.returncode, 2)
            self.assertEqual(proc.stderr, b"")
            self.assertNotIn(self.id.encode(), proc.stdout)
            self.assertNotIn(os.fsencode(self.mount), proc.stdout)
            self.assertEqual(json.loads(proc.stdout)["release"], "BLOCKED")
            self.assertFalse(json.loads(proc.stdout)["worker_started"])

    def test_real_signal_and_unprivileged_monitor_process(self):
        # The child uses the existing directory fixture. Only the dedicated
        # device check is substituted, as in test_guard.py.
        script = ("import sys; sys.path.insert(0,sys.argv.pop(1)); import guard, storage_monitor; "
                  "guard.verify_mount=lambda p,fd:guard.mount_id(fd); sys.exit(storage_monitor.main())")
        proc = subprocess.Popen([sys.executable, "-I", "-B", "-c", script, HERE, *self.cli],
                                stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        try:
            with selectors.DefaultSelector() as selector:
                selector.register(proc.stdout, selectors.EVENT_READ)
                self.assertTrue(selector.select(timeout=5))
                self.assertEqual(json.loads(proc.stdout.readline())["result"], "storage_monitor_ready")
            with self.assertRaisesRegex(guard.Hold, "writer_active"), guard.reserve_writer(*self.args):
                self.fail()
            proc.send_signal(signal.SIGTERM)
            stdout, stderr = proc.communicate(timeout=5)
            self.assertEqual(proc.returncode, 0)
            self.assertEqual(stderr, b"")
            self.assertEqual(json.loads(stdout)["result"], "storage_monitor_stopped")
        finally:
            if proc.poll() is None:
                proc.kill()
                proc.communicate()
        with guard._checked(*self.args):
            pass


if __name__ == "__main__":
    unittest.main()
