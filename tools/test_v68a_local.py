"""Rejection, isolation and evidence parser tests. No validator or operator archive."""
import io
import json
from pathlib import Path
import tempfile
import unittest
from contextlib import redirect_stdout
from unittest.mock import patch

import settlement_inputs as audit
import v68a_local as gate


class LocalGateTests(unittest.TestCase):
    def setUp(self):
        work = tempfile.TemporaryDirectory()
        self.addCleanup(work.cleanup)
        self.root = Path(work.name).resolve()

    def test_pins_match_checkout(self):
        root = Path(__file__).resolve().parents[1]
        self.assertEqual(gate.digest(root / "tools/prover_smoke.py"), gate.HELPER)
        self.assertEqual(gate.digest(root / "tools/settlement_inputs.py"), gate.CHECKER)
        self.assertEqual(gate.digest(root / gate.GATE), audit.GATES[str(gate.GATE)])

    def test_rejects_unpinned_helper_and_link(self):
        source = self.root / "wrong.py"
        source.write_text("raise AssertionError()")
        link = self.root / "link.py"
        link.symlink_to(source)
        with self.assertRaisesRegex(SystemExit, "mismatched"):
            gate.verified_script([link], gate.digest(source), self.root / "copy.py")
        with self.assertRaisesRegex(SystemExit, "mismatched"):
            gate.verified_script([source], gate.HELPER, self.root / "copy.py")

    def test_does_not_execute_archived_validator_by_name(self):
        fake = self.root / "solana-test-validator"
        fake.write_text("wrong")
        fake.chmod(0o700)
        with patch("subprocess.Popen") as start, self.assertRaisesRegex(SystemExit, "Agave"):
            gate.validator_path(None, fake)
        start.assert_not_called()

    def test_host_network_refused_before_process_start(self):
        with patch("socket.if_nameindex", return_value=[(1, "lo"), (2, "eth0")]), \
                patch("subprocess.Popen") as start, self.assertRaisesRegex(SystemExit, "loopback"):
            gate.inside()
        start.assert_not_called()

    def test_mounts_and_sandbox(self):
        w = self.root / "ghost-amm-atomic-cpi.ABCDEF"
        candidate, fresh = w / "tokens-stay-v62a.ABCDEF", self.root / "out"
        rust = self.root / ".rustup/toolchains" / gate.TOOLCHAIN
        wasm = rust / "lib/rustlib/wasm32-unknown-unknown/lib/libstd-test.rlib"
        rustup = self.root / ".cargo/bin/rustup"
        for path in (rustup, wasm):
            path.parent.mkdir(parents=True)
            path.touch(mode=0o700)
        for name in ("index", "cache"):
            (w / "cargo/registry" / name).mkdir(parents=True)
        old = [w / (prefix + ".ABCDEF") for prefix in audit.PRIOR] + [candidate]
        with patch.object(Path, "home", return_value=self.root), \
                patch.object(gate, "archive", return_value=old), patch("subprocess.run") as run:
            mounts = gate.runtime_mounts(candidate, fresh, vars(audit), self.root / "validator")
            run.return_value.returncode = 2
            self.assertEqual(gate.sandbox(self.root / "stage", candidate, mounts, 128), 2)
        cmd = run.call_args.args[0]
        self.assertIn("--unshare-all", cmd)
        self.assertNotIn("--share-net", cmd)
        self.assertEqual(cmd.count("--bind"), 1)
        self.assertEqual(cmd[cmd.index("--bind") + 1], str(fresh))
        for folder in old:
            self.assertEqual(cmd[cmd.index(str(folder)) - 1], "--ro-bind")
        config = (fresh / "cargo/config.toml").read_text()
        self.assertIn("[net]\noffline = true", config)
        self.assertIn('[env]\nRUST_MIN_STACK = { value = "16777216", force = true }', config)
        self.assertFalse((w / "cargo/config.toml").exists())
        self.assertNotIn(str(w / "cargo/credentials.toml"), cmd)
        self.assertEqual(run.call_args.kwargs["env"]["GHOST_TEST_VALIDATOR"], "/spr/solana-test-validator")

    def test_failed_gate_cannot_pass_or_print_raw_log(self):
        def fail(*args, **kwargs):
            kwargs["stdout"].write((gate.PASS + "\nprivate-output\n").encode())
            kwargs["stdout"].flush()
            return type("Exit", (), {"poll": lambda _: 1})()
        output = io.StringIO()
        with patch("subprocess.Popen", side_effect=fail), redirect_stdout(output), \
                self.assertRaisesRegex(SystemExit, "status 1") as stopped:
            gate.run_gate(self.root / "candidate")
        self.assertNotIn("private-output", output.getvalue() + str(stopped.exception))

    def test_reject_manifest_traversal_and_bad_hash(self):
        evidence = self.root / "evidence"
        evidence.mkdir()
        (self.root / "fixture").write_text("different")
        for name in ("../outside", "/absolute", "fixture"):
            (evidence / "v68a-results.sha256").write_text("0" * 64 + "  " + name + "\n")
            with self.assertRaisesRegex(SystemExit, "digest mismatch"):
                gate.verify_result(self.root)

    def test_incomplete_result_rejected(self):
        evidence = self.root / "evidence"
        evidence.mkdir()
        empty = evidence / "gate-status.json"
        empty.write_text(json.dumps({"release": "BLOCKED"}))
        (evidence / "v68a-results.sha256").write_text(gate.digest(empty) + "  evidence/gate-status.json\n")
        with self.assertRaisesRegex(SystemExit, "Missing sealed"):
            gate.verify_result(self.root)

    def test_quiet_market_compilation(self):
        run = self.root / "ledger-by-names-v68a.sample"
        (run / "evidence").mkdir(parents=True)
        banner = b"xark building circuit `ghost-amm-note-binding`\n"
        self.assertEqual(len(banner), 47)
        (run / "evidence/build-circuit.txt").write_bytes(banner)
        deps = run / "circuit/target/xark-wasm/wasm32-unknown-unknown/release/deps"
        deps.mkdir(parents=True)
        (deps / "one.rmeta").touch()
        report = gate.build_report(self.root)
        self.assertTrue(report["market"]["banner_only"])
        self.assertEqual(report["market"]["metadata_files"], {"host": 0, "wasm": 1})
        self.assertNotIn("refund", report)
        self.assertEqual(report["signals"], [])
        self.assertNotIn("release", report)

    def test_postmortem_is_read_only_and_redacts_log_lines(self):
        work = self.root / "ghost-v68a-sample"
        e = work / "ledger-by-names-v68a.sample/evidence"
        e.mkdir(parents=True)
        (work / "gate.log").write_text("SensitiveName signal: 9\n")
        log = e / "build-circuit.txt"
        raw = b"private/path: error[E0463]: can't find crate for `std`\nxark: cargo build of the circuit failed"
        log.write_bytes(raw)
        output = io.StringIO()
        with patch.object(Path, "home", return_value=self.root), \
                patch("sys.argv", ["runner", "--diagnose", str(work)]), \
                patch("subprocess.Popen") as start, redirect_stdout(output):
            self.assertEqual(gate.main(), 0)
        start.assert_not_called()
        self.assertEqual(raw, log.read_bytes())
        text = output.getvalue()
        for secret in ("private/path", str(work), "SensitiveName", "can't find crate"):
            self.assertNotIn(secret, text)
        report = json.loads(text)
        self.assertEqual(report["rust_errors"], ["E0463"])
        self.assertIn("missing_target", report["signals"])
        self.assertIn("process_killed", report["signals"])

    def test_diagnose_skips_links(self):
        e = self.root / "ledger-by-names-v68a.sample/evidence"
        e.mkdir(parents=True)
        secret = self.root / "unrelated"
        secret.write_text("permission denied")
        (e / "build-refund.txt").symlink_to(secret)
        self.assertEqual(gate.build_report(self.root), {"rust_errors": [], "signals": []})

    def test_child_signal_without_rust_error_code(self):
        work = self.root / "ledger-by-names-v68a.sample"
        e = work / "evidence"
        e.mkdir(parents=True)
        (self.root / "gate.log").write_text("exit status: 1\n")
        (e / "build-circuit.txt").write_text(
            "error: could not compile `ghost-amm-note-binding` (lib)\n"
            "Caused by:\n  process didn't exit successfully: `/private/rustc --crate-name "
            "ghost_amm_note_binding --extern " + "x" * 4600 +
            "` (signal: 11, SIGSEGV: invalid memory reference)\nxark: cargo build of the circuit failed\n")
        report = gate.build_report(self.root)
        self.assertEqual(report["rust_errors"], [])
        self.assertIn("fatal_signal", report["signals"])
        self.assertEqual(report["market"]["cargo"], {
            "crate": "circuit", "signal": [11], "child_failed": True, "rustc_failed": True})
        self.assertNotIn("private", json.dumps(report))
        self.assertNotIn("extern", json.dumps(report))

    def test_cargo_diagnostics_are_scoped_and_allowlisted(self):
        e = self.root / "ledger-by-names-v68a.sample/evidence"
        e.mkdir(parents=True)
        (e / "build-circuit.txt").write_text("xark building circuit `ghost-amm-note-binding`\n")
        (e / "build-refund.txt").write_text(
            "could not compile `secret-name`\nprocess didn't exit successfully: `/secret/path` "
            "(exit status: 101)\nresource temporarily unavailable (os error 11) "
            "(os error 11) (os error 9876543) signal: 12345")
        report = gate.build_report(self.root)
        self.assertNotIn("cargo", report["market"])
        self.assertIn("resource_limit", report["signals"])
        self.assertEqual(report["refund"]["cargo"], {
            "crate": "other_or_unknown", "exit_status": [101], "child_failed": True, "os_error": [11]})
        self.assertNotIn("secret", json.dumps(report))

    def test_spr_compiler_stack_suggestion_is_only_a_diagnostic(self):
        e = self.root / "ledger-by-names-v68a.sample/evidence"
        e.mkdir(parents=True)
        log = e / "build-circuit.txt"
        log.write_text("error: rustc interrupted by SIGSEGV, printing backtrace\n"
                       "help: try setting RUST_MIN_STACK=16777216\n"
                       "error: could not compile `spr-circuit` (lib)\n"
                       "process didn't exit successfully: `rustc --crate-name spr_circuit` "
                       "(signal: 11, SIGSEGV: invalid memory reference)")
        report = gate.build_report(self.root)
        self.assertIn("rustc_interrupted", report["signals"])
        self.assertNotIn("stack_overflow", report["signals"])
        self.assertEqual(report["market"]["cargo"], {
            "crate": "spr-circuit", "suggested_stack_bytes": 16777216,
            "signal": [11], "child_failed": True, "rustc_failed": True})
        log.write_text("help: try setting RUST_MIN_STACK=999999999\n")
        self.assertEqual(gate.build_report(self.root)["market"]["cargo"]["suggested_stack_bytes"], 999999999)
        self.assertNotIn("999999999", gate.CARGO_CONFIG)


if __name__ == "__main__":
    unittest.main()
