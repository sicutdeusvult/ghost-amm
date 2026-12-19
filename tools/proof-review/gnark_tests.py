"""Public inputs and synthetic diagnostic tests. No prover required."""
from pathlib import Path
import tempfile
import runpy
import sys
import unittest
from unittest.mock import patch


HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import gnark

READY = b"Successfully preloaded all keys count=1\n"
MESSAGE = b"gnark version (binary) mismatch! binary=0.16.4 object=0.16.3\n"
BUILD = b"\ndep\tgithub.com/consensys/gnark\tv0.16.4\th1:example\n"
TOOLS = HERE.parent


class Diagnostics(unittest.TestCase):
    def test_selectors_match_pinned_helper(self):
        helper = gnark.verified(TOOLS / "prover_smoke.py", gnark.SMOKE)
        audit = gnark.verified(TOOLS / "settlement_inputs.py", gnark.CHECKER)
        selectors = [gnark.selector(name) for name in audit["KEYS"]]
        self.assertEqual(selectors, helper["PRELOAD"].split(","))

    def test_mismatch_and_redaction(self):
        log = b"\x1b[32mprivate/ignored 0.19.1\x1b[0m\n" + MESSAGE + READY
        self.assertEqual(gnark.summary(log), dict(
            mismatch=True, warning_count=1, reported_binary="0.16.4", reported_object="0.16.3",
            warning_versions=["0.16.3", "0.16.4"]))
        self.assertTrue(gnark.summary(gnark.WARNING + b"\n" + READY)["mismatch"])
        self.assertFalse(gnark.summary(READY)["mismatch"])

    def test_version_fields_are_named_and_unambiguous(self):
        swapped = gnark.summary(gnark.WARNING + b' object=0.16.4 binary=0.16.3\n' + READY)
        self.assertEqual(swapped['reported_binary'], '0.16.3')
        self.assertEqual(swapped['reported_object'], '0.16.4')
        ambiguous = gnark.summary(MESSAGE + MESSAGE.replace(b"0.16.4", b"0.16.5") + READY)
        self.assertIsNone(ambiguous['reported_binary'])
        self.assertTrue(ambiguous['mismatch'])

    def test_unreliable_output_rejected(self):
        for log in (b"", MESSAGE, READY * 2, READY.replace(b"1", b"4"), b"x" * gnark.LIMIT + READY):
            with self.assertRaises(SystemExit):
                gnark.summary(log)

    def test_module_identity_and_ambiguity(self):
        crypto = BUILD.replace(b"gnark", b"gnark-crypto").replace(b"0.16.4", b"0.22.0")
        self.assertEqual(gnark.build_version(crypto + BUILD), "0.16.4")
        self.assertIsNone(gnark.build_version(crypto))
        self.assertIsNone(gnark.build_version(BUILD * 2))

    def test_failed_inventory_never_starts_prover(self):
        audit = {"inventory": lambda args: {"inventory_ok": False}}
        with patch.object(gnark, "preload") as proc, self.assertRaises(SystemExit):
            gnark.inspect_inventory(HERE, audit)
        proc.assert_not_called()

    def test_mixed_versions_preserve_warning(self):
        with tempfile.TemporaryDirectory() as work:
            root = Path(work)
            (root / "keys").mkdir()
            (root / "prover").write_bytes(BUILD)
            audit = runpy.run_path(str(TOOLS / "settlement_inputs.py"))
            audit["inventory"] = lambda args: {"inventory_ok": True}
            for name in audit["KEYS"]:
                (root / "keys" / name).write_bytes(b"0.16.4" if "eddsa" in name else b"0.16.3")
            def simulated(audit, name):
                return gnark.summary(READY if "eddsa" in name else MESSAGE + READY)
            with patch.object(gnark, "preload", simulated):
                report = gnark.inspect_inventory(root, audit)
                self.assertEqual(report["mismatched_keys"], 3)
                self.assertTrue(report["markers_explain_warnings"])
                self.assertTrue(report["gnark_version_warning"])
                self.assertEqual(report["release"], "BLOCKED")
                (root / "prover").write_bytes(b"")
                self.assertEqual(gnark.inspect_inventory(root, audit)["gnark_binary"], "0.16.4")
                (root / "prover").write_bytes(BUILD.replace(b"0.16.4", b"0.16.3"))
                self.assertIsNone(gnark.inspect_inventory(root, audit)["gnark_binary"])
                (root / "prover").write_bytes(BUILD)
                (root / "keys" / name).write_bytes(b"0.16.3 0.16.4")
                report = gnark.inspect_inventory(root, audit)
                self.assertFalse(report["markers_explain_warnings"])
                self.assertTrue(report["gnark_version_warning"])
                self.assertEqual(report["release"], "BLOCKED")


if __name__ == "__main__":
    unittest.main()
