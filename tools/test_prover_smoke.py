from contextlib import redirect_stdout, redirect_stderr
import hashlib
import io
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import prover_smoke as smoke
import settlement_inputs as audit


class SmokeTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.dest = self.root / "stage"
        self.dest.mkdir()
        old = Path.cwd()
        self.addCleanup(os.chdir, old)
        os.chdir(Path(__file__).resolve().parents[1])

    def test_bad_inputs_never_started(self):
        (self.root / "prover-server").write_bytes(b"wrong")
        (self.root / "prover").symlink_to(self.root / "prover-server")
        os.mkfifo(self.root / "spp.so")
        with patch("subprocess.Popen") as start:
            with self.assertRaisesRegex(SystemExit, "Missing or mismatched"):
                smoke.stage(self.root, self.dest)
            start.assert_not_called()
        self.assertFalse((self.dest / "prover").exists())

    def test_checker_must_be_pinned(self):
        with patch.object(smoke, "CHECKER", "0" * 64), patch("runpy.run_path") as load:
            with self.assertRaisesRegex(SystemExit, "digest mismatch"):
                smoke.stage(self.root, self.dest)
            load.assert_not_called()

    def test_bounded_reads_and_length_changes(self):
        data = b"x" * (smoke.CHUNK * 2 + 5)
        parts = list(smoke.chunks(io.BytesIO(data), len(data)))
        self.assertEqual(list(map(len, parts)), [smoke.CHUNK, smoke.CHUNK, 5])
        self.assertEqual(b"".join(parts), data)
        for size in (len(data) - 1, len(data) + 1):
            with self.assertRaises(ValueError):
                list(smoke.chunks(io.BytesIO(data), size))

    def test_wrong_digest_never_writes_a_copy(self):
        data = b"fixture" * 200_000
        src, target = self.root / "prover", self.dest / "prover"
        src.write_bytes(data)
        self.assertFalse(smoke.copy_match(vars(audit), src, target, "0" * 64))
        self.assertFalse(target.exists())
        self.assertTrue(smoke.copy_match(vars(audit), src, target, hashlib.sha256(data).hexdigest()))
        self.assertEqual(target.read_bytes(), data)

    def test_progress_does_not_print_search_paths(self):
        report = io.StringIO()
        data = b"fixture"
        (self.root / "spp.so").write_bytes(data)
        def fake_inventory(_):
            return dict(vars(audit), POOL=hashlib.sha256(data).hexdigest())
        with patch("runpy.run_path", side_effect=fake_inventory), \
                patch("time.monotonic", side_effect=[0, 6, 6]), redirect_stdout(report):
            with self.assertRaisesRegex(SystemExit, "Missing or mismatched"):
                smoke.stage(self.root, self.dest)
        self.assertIn("Directories scanned: 1", report.getvalue())
        self.assertIn("Verified 1/6 spp.so", report.getvalue())
        self.assertNotIn(str(self.root), report.getvalue())

    def test_signal_is_reported_as_shell_status(self):
        err = io.StringIO()
        with patch("subprocess.run") as run, redirect_stderr(err):
            run.return_value.returncode = -9
            self.assertEqual(smoke.sandbox(self.dest), 137)
        self.assertIn("signal 9", err.getvalue())

    def test_exact_preload_count(self):
        line = b"Successfully preloaded all keys \x1b[36mcount=\x1b[0m"
        self.assertEqual(smoke.log_checks(line + b"4"), (True, False))
        for value in (b"3", b"40", b"\ncount=4"):
            self.assertFalse(smoke.log_checks(line + value)[0])
        self.assertEqual(smoke.log_checks(b"gnark version (binary) mismatch"), (False, True))

    def test_sandbox_required(self):
        with patch("subprocess.run") as run:
            run.return_value.returncode = 1
            self.assertEqual(smoke.sandbox(self.dest), 1)
            run.assert_called_once()
            cmd = run.call_args.args[0]
            self.assertIn("--unshare-all", cmd)
            self.assertNotIn("--share-net", cmd)
            self.assertNotIn("--bind", cmd)
            self.assertIn("--die-with-parent", cmd)
            self.assertEqual(set(run.call_args.kwargs["env"]), {"PATH", "HOME", "GOMAXPROCS"})

    def test_timeout_stops_only_own_child(self):
        audit = {"inventory": lambda _: {"inventory_ok": True}, "KEYS": {}}
        with patch("runpy.run_path", return_value=audit), patch("subprocess.Popen") as start, \
                patch("time.monotonic", side_effect=[0, 121]):
            child = start.return_value
            child.poll.return_value = None
            with self.assertRaisesRegex(SystemExit, "Timed out"):
                smoke.smoke(self.dest, self.dest / "log")
            cmd = start.call_args.args[0]
            self.assertIn("--auto-download=false", cmd)
            self.assertIn("127.0.0.1:3001", cmd)
            self.assertIn("127.0.0.1:9998", cmd)
            child.terminate.assert_called_once()
            child.wait.assert_called_once_with(timeout=5)


if __name__ == "__main__":
    unittest.main()
