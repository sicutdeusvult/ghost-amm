import argparse
import hashlib
import json
import re
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import settlement_inputs as audit


def inputs(**values):
    defaults = dict(candidate=None, validator=None, launchpad=False, ptau=None, check_prover=False, spr_dir=None, spr_only=False)
    return argparse.Namespace(**{**defaults, **values})


def payload():
    return {"keys": [{"name": name, "artifacts": [{"format": "gnark", "sha256": pin}]}
                     for name, pin in audit.KEYS.items()]}


class InventoryTests(unittest.TestCase):
    def test_pins_match_published_gates(self):
        engine, launch = [(audit.ROOT / name).read_text() for name in audit.GATES]
        for name, pin in audit.GATES.items():
            self.assertEqual(audit.digest(audit.ROOT / name), pin)
        self.assertIn("'spp.so':'" + audit.POOL + "'", engine)
        for key, pin in audit.KEYS.items():
            for source in (engine, launch):
                self.assertIn("'" + key + "':'" + pin + "'", source.replace(" ", ""))
        for name, pin in audit.PTAU.items():
            self.assertIn("'" + pin + "': ('" + name + "'", launch)
        self.assertEqual(audit.PRIOR, re.findall(r"== ([a-z0-9-]+)\.\*", engine)[1:25])

    def test_offline_by_default_and_no_paths_in_report(self):
        with patch.object(audit, "prover_get") as query:
            report = audit.inventory(inputs(candidate=Path("/not-a-workspace/test-label")))
            query.assert_not_called()
        self.assertNotIn("test-label", json.dumps(report))
        self.assertFalse(report["inventory_ok"])
        self.assertFalse(report["gates_executed"])
        self.assertEqual(report["release"], "BLOCKED")

    def test_declared_digests_must_be_unambiguous(self):
        self.assertTrue(audit.prover_pins(json.dumps(payload())))
        for change in ("missing", "extra", "wrong", "wrong_shape", "duplicate_artifact"):
            data = payload()
            row = data["keys"][0]
            if change == "missing":
                data["keys"].pop()
            elif change == "extra":
                data["keys"].append(row)
            elif change == "wrong":
                row["artifacts"][0]["sha256"] = "0" * 64
            elif change == "wrong_shape":
                row["artifacts"] = [True]
            else:
                row["artifacts"] *= 2
            with patch.object(audit, "prover_get", side_effect=[b"healthy", json.dumps(data)]):
                report = audit.inventory(inputs(check_prover=True))
            self.assertFalse(report["checks"]["gnark_key_metadata"], change)

    def test_restored_spr_files_must_all_match(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp).resolve()
            opts = inputs(spr_dir=root, spr_only=True)
            self.assertEqual(len(audit.inventory(opts)["failed_or_unchecked"]), 6)
            (root / "keys").mkdir()
            def write(name):
                path = root / name
                path.write_bytes(name.encode("ascii"))
                return hashlib.sha256(path.read_bytes()).hexdigest()
            keys = {key: write("keys/" + key) for key in audit.KEYS}
            with patch.object(audit, "KEYS", keys), patch.object(audit, "POOL", write("spp.so")), \
                    patch.object(audit, "PROVER", write("prover")), patch.object(audit, "prover_get") as query:
                clean = audit.inventory(opts)
                self.assertTrue(clean["inventory_ok"])
                self.assertEqual(clean["release"], "BLOCKED")
                query.assert_not_called()
                (root / "prover").write_bytes(b"modified")
                self.assertEqual(audit.inventory(opts)["failed_or_unchecked"], ["spr/prover"])
                (root / "spp.so").unlink()
                (root / "spp.so").symlink_to(root / "prover")
                self.assertIn("spr/spp.so", audit.inventory(opts)["failed_or_unchecked"])

    def test_bad_metadata_never_leaks_response(self):
        with patch.object(audit, "prover_get", side_effect=[b"ok", b"<html>not-for-report</html>"]):
            result = audit.inventory(inputs(check_prover=True))
        self.assertFalse(result["checks"]["gnark_key_metadata"])
        self.assertNotIn("not-for-report", json.dumps(result))

    def test_refuses_any_redirect_and_closes(self):
        with patch.object(audit.http.client, "HTTPConnection") as constructor:
            conn = constructor.return_value
            conn.getresponse.return_value.status = 302
            result = audit.inventory(inputs(check_prover=True))
            constructor.assert_called_once_with("127.0.0.1", 3001, timeout=4)
            conn.request.assert_called_once_with("GET", "/health")
            conn.close.assert_called_once()
            self.assertFalse(result["checks"]["prover_health"])

    def test_missing_extra_or_redirected_siblings(self):
        with tempfile.TemporaryDirectory() as tmp, patch.object(Path, "home", return_value=Path(tmp)):
            workspace = Path(tmp).resolve() / "ghost-amm-atomic-cpi.DEMO"
            base = workspace / "tokens-stay-v62a.DEMO"
            (base / "evidence").mkdir(parents=True)
            record = base / "evidence/prior-paths.txt"
            paths = [str(workspace / (prefix + ".fixture")) for prefix in audit.PRIOR]
            record.write_text("\n".join(paths))
            self.assertEqual(len(audit.chain(base)), 24)
            for invalid in [paths[:-1], paths + paths[:1], ["/etc"] + paths[1:], paths[::-1]]:
                record.write_text("\n".join(invalid))
                self.assertRaises(ValueError, audit.chain, base)
            record.write_text("\n".join(paths))
            Path(paths[0]).symlink_to(tmp)
            self.assertRaises(ValueError, audit.chain, base)
            record.unlink()
            record.symlink_to(workspace)
            self.assertRaises(ValueError, audit.chain, base)

    def test_inventory_does_not_authorize_even_when_all_selected_inputs_match(self):
        with tempfile.TemporaryDirectory() as tmp, patch.object(Path, "home", return_value=Path(tmp)):
            workspace = Path(tmp).resolve() / "ghost-amm-atomic-cpi.DEMO"
            base = workspace / "tokens-stay-v62a.DEMO"
            (workspace / "cargo").mkdir(parents=True)
            (workspace / "home").mkdir()
            (base / "evidence").mkdir(parents=True)
            prior = [workspace / (prefix + ".fixture") for prefix in audit.PRIOR]
            for folder, prefix in zip(prior, audit.PRIOR):
                (folder / "evidence").mkdir(parents=True)
                name = ("v" + prefix.rsplit("-v", 1)[1]).replace("v46b3-fix1", "v46b3")
                (folder / "evidence" / (name + "-results.sha256")).write_text("placeholder")
            for name in audit.FILES:
                path = base / name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(b"fixture")
            (base / "evidence/prior-paths.txt").write_text("\n".join(map(str, prior)))
            (base / "evidence/gate-status.json").write_text(json.dumps({
                "suite_revision": "V62A", "release": "BLOCKED",
                "tokens_stay_in": "PASSED_LOCAL_VALIDATOR_SEEDED_KEYS",
                "the_refunds_of_the_service": "PASSED_LOCAL_VALIDATOR_SEEDED_KEYS",
                "the_numbers_of_the_pool": "PASSED_LOCAL_VALIDATOR_SEEDED_KEYS",
            }))
            binary = base / "validator"
            binary.write_bytes(b"fixture")
            binary.chmod(0o700)
            pin = audit.digest(binary)
            (base / "evidence/validator.json").write_text(json.dumps({
                "version_line": "solana-test-validator 4.3.2", "sha256": pin,
            }))
            (base / "tools/xark").chmod(0o700)
            (prior[0] / "spp.so").write_bytes(b"fixture")
            (prior[0] / "token.so").write_bytes(b"fixture")
            (prior[4] / "tools").mkdir()
            (prior[4] / "tools/xark").write_bytes(b"fixture")
            (prior[4] / "evidence/v46c1-results.sha256").write_text(pin + "  tools/xark")
            lines = [audit.digest(base / key) + "  " + key for key in audit.FILES]
            lines.extend(pin + "  filler/" + str(i) for i in range(1189 - len(lines)))
            (base / "evidence/v62a-results.sha256").write_text("\n".join(lines))
            options = inputs(candidate=base, validator=binary, check_prover=True)
            with patch.object(audit, "POOL", pin), patch.object(audit.shutil, "which", return_value="fixture"), \
                    patch.object(audit.platform, "machine", return_value="x86_64"), \
                    patch.object(audit.sys, "platform", "linux"), \
                    patch.object(audit, "prover_get", return_value=json.dumps(payload())):
                clean = audit.inventory(options)
                self.assertTrue(clean["inventory_ok"], clean["failed_or_unchecked"])
                self.assertFalse(clean["gates_executed"])
                self.assertEqual(clean["release"], "BLOCKED")
                (base / "spp.so").write_bytes(b"modified")
                self.assertIn("v62a/spp.so", audit.inventory(options)["failed_or_unchecked"])

    def test_manifest_digest_uniqueness(self):
        with tempfile.TemporaryDirectory() as tmp:
            candidate = Path(tmp).resolve()
            (candidate / "evidence").mkdir()
            seal = candidate / "evidence/test-results.sha256"
            line = audit.POOL + "  spp.so\n"
            seal.write_text(line)
            self.assertEqual(audit.manifest(candidate, "test"), {"spp.so": audit.POOL})
            seal.write_text(line * 2)
            self.assertRaises(ValueError, audit.manifest, candidate, "test")

    def test_validator_digest_and_exact_version(self):
        with tempfile.TemporaryDirectory() as tmp:
            candidate = Path(tmp).resolve()
            (candidate / "evidence").mkdir()
            binary = candidate / "placeholder"
            binary.write_bytes(b"fixture")
            binary.chmod(0o700)
            metadata = candidate / "evidence/validator.json"
            for version in ("4.3.20", "4.3.2"):
                metadata.write_text(json.dumps({
                    "version_line": "solana-test-validator " + version + " (local)",
                    "sha256": hashlib.sha256(b"fixture").hexdigest(),
                    "path": "/ignored",
                }))
                self.assertEqual(audit.validator_matches(candidate, binary), version == "4.3.2")
            binary.write_bytes(b"changed")
            self.assertFalse(audit.validator_matches(candidate, binary))


if __name__ == "__main__":
    unittest.main()
