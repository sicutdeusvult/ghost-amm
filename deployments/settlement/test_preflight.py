"""Build checks with a simulated mount and real POSIX locks and file operations."""
import contextlib
import io
import json
import os
from pathlib import Path
import sys
import tempfile
import threading
import time
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import preflight as p


class Tick(threading.Event):
    def wait(self, timeout=None):
        self.set()


class Preflight(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.mount = Path(tmp.name).resolve()
        self.addCleanup(patch.stopall)
        self.verify = patch.object(p.guard, "verify_mount", return_value="1").start()
        patch.object(p, "MIN_FREE", 1).start()
        # The real service rejects root. Some image builders run as root.
        patch.object(p.os, "geteuid", return_value=os.geteuid() or 1010).start()
        self.observe = patch.object(p.observer, "observe").start()

    def test_exclusive_and_clean(self):
        with p.volume(self.mount) as probe:
            with self.assertRaises(BlockingIOError), p.volume(self.mount):
                pass
            probe()
            self.assertEqual(list(self.mount.iterdir()), [])
            self.verify.return_value = "2"
            with self.assertRaises(p.guard.Hold):
                probe()

    def test_first_mount_refusals(self):
        with patch.object(p, "MIN_FREE", 2**80), self.assertRaises(p.guard.Hold), p.volume(self.mount):
            pass
        with patch.object(p.os, "geteuid", return_value=0), self.assertRaises(p.guard.Hold), p.volume(self.mount):
            pass
        self.observe.assert_not_called()

    def test_any_previous_state_refuses(self):
        for item in ("ghost", ".probe-interrupted", "record.bin"):
            path = self.mount / item
            path.write_bytes(b"untouched")
            with self.assertRaises(p.guard.Hold):
                p.run(self.mount, Tick())
            self.assertEqual(path.read_bytes(), b"untouched")
            path.unlink()
        self.observe.assert_not_called()

    def test_chain_status_never_releases(self):
        for state, valid, age in [("active",True,0), ("pending",True,0), ("secret",True,0),
                                  ("active",False,0), ("active",True,120)]:
            self.observe.return_value = dict(healthy=valid,state=state,checked_at=int(time.time())-age,
                                             release="BLOCKED",release_authorized=False)
            with contextlib.redirect_stdout(io.StringIO()) as out:
                p.run(self.mount, Tick())
            data = json.loads(out.getvalue())
            self.assertEqual(data["ring"],state if valid and not age and state != "secret" else "unknown")
            self.assertFalse(data["release_authorized"])
            self.assertFalse(data["worker_started"])
            self.assertEqual(data["release"], "BLOCKED")

    def test_failed_probe_prevents_observation(self):
        with patch.object(p.guard, "probe", side_effect=OSError()), self.assertRaises(OSError):
            p.run(self.mount, Tick())
        self.observe.assert_not_called()

    def test_only_fixed_diagnostics(self):
        for exc, reason in [(p.guard.Hold("unsafe_mount_owner"), "unsafe_mount_owner"),
                            (p.guard.Hold("private path"), "check_failed"),
                            (OSError(13, "private path"), "EACCES"),
                            (ValueError("private path"), "check_failed")]:
            with patch.object(p, "run", side_effect=exc), patch.object(p, "MOUNT", self.mount), \
                    patch.object(p.signal, "signal"), patch.object(p.os, "umask"), \
                    patch.object(p.sys, "argv", ["preflight"]), contextlib.redirect_stdout(io.StringIO()) as out:
                self.assertEqual(p.main(), 2)
            self.assertNotIn(str(self.mount), out.getvalue())
            self.assertNotIn("private", out.getvalue())
            row = json.loads(out.getvalue())
            self.assertEqual(row["reason"], reason)
            self.assertFalse(row["disk_probe_passed"] or row["worker_started"] or row["release_authorized"])
            self.assertFalse(row["exact_mount"])
            self.assertEqual(row["release"], "BLOCKED")


if __name__ == "__main__":
    unittest.main()
