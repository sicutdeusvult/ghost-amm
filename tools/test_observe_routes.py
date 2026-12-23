"""Offline tests of the two SDK locks and paired report. Never contacts an RPC."""
import copy
import hashlib
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import observe_routes as probe


class Pair(unittest.TestCase):
    def setUp(self):
        saved = probe.load(probe.ROOT / "docs/evidence/2026-12-19-hosted-routes.json")
        self.chain = saved["chain"]
        self.samples = {s["wire"]: s for s in saved["observations"]}
        self.now = max([self.chain["checked_at"]] + [s["finished"] for s in self.samples.values()])

    def test_post_rotation_catalog_replay(self):
        saved = probe.load(probe.ROOT / "docs/evidence/2026-12-23-spp-v11.json")
        chain = saved["chain"]
        samples = {s["wire"]: s for s in saved["observations"]}
        pool = probe.routes.monitor.observer.pool
        self.assertEqual(chain["profile"], pool.V11)
        self.assertEqual(saved["pool"]["embeddedProvingKeyDigests"], pool.V11_KEYS)
        result = probe.compare_pair(chain, samples, chain["checked_at"])
        self.assertEqual(result, saved["summary"])
        for wire, total, hits in [("v1", 136, 0), ("v2", 91, 1)]:
            row = result["observations"][wire]
            self.assertEqual((row["entries"], row["exact_keys"]), (total, hits))
            self.assertFalse(row["metadata_match"])
        self.assertFalse(result["serving_verified"] or result["release_authorized"])

    def test_exact_locks(self):
        with tempfile.TemporaryDirectory() as tmp:
            for wire, version in probe.SDK.items():
                work = Path(tmp) / wire
                probe.stage(work, wire)
                raw = (work / "package-lock.json").read_bytes()
                self.assertEqual(hashlib.sha256(raw).hexdigest(), probe.LOCK[wire])
                if wire == "v2":
                    self.assertEqual(raw, (probe.ROOT / "launchpad/package-lock.json").read_bytes())
                packages = json.loads(raw)["packages"]
                deps = probe.load(work / "package.json")["dependencies"]
                self.assertEqual(packages[""]["dependencies"], deps)
                self.assertEqual(deps["@heliuslabs/spr"], version)
                self.assertEqual(packages["node_modules/@heliuslabs/spr"]["version"], version)
                self.assertEqual("node_modules/@lightprotocol/hasher.rs" in packages, wire == "v1")
                for name in ("@hpke/hybridkem-x-wing", "mlkem"):
                    self.assertEqual("node_modules/" + name in packages, wire == "v2")
                with patch.dict(probe.LOCK, {wire: "0"*64}), self.assertRaises(ValueError):
                    probe.stage(Path(tmp) / "changed", wire)

    def test_tampering_refused_before_staging(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp).resolve()
            for folder in ("launchpad", "tools"):
                (root / folder).mkdir()
            project = Path("launchpad/package.json")
            lock = Path("launchpad/package-lock.json")
            v1 = Path("tools/spr-v1-delta.json")
            v2 = Path("tools/spr-v2-delta.json")
            for name in (project, lock, v1, v2):
                (root / name).write_bytes((probe.ROOT / name).read_bytes())

            def reject(name, changed, wires=probe.SDK):
                file = root / name
                saved = file.read_bytes()
                file.write_bytes(changed)
                for wire in wires:
                    work = root / wire
                    with patch.object(probe, "ROOT", root), self.assertRaises(ValueError):
                        probe.stage(work, wire)
                    self.assertFalse(work.exists())
                file.write_bytes(saved)

            # A change in the v2-only records must fail even on a v1 request.
            raw = (root / lock).read_bytes()
            reject(lock, raw + b"\n")
            reject(lock, raw.replace(b"mlkem-", b"altered-"))
            reject(project, (root / project).read_bytes().replace(b"0.10.0-alpha", b"0.9.0-alpha"))
            reject(v2, b"{}")
            reject(v2, (root / v2).read_bytes().replace(b"sha512-", b"altered-"))
            reject(v1, b"{}", ("v1",))
            reject(v1, (root / v1).read_bytes().replace(b"sha512-", b"altered-"), ("v1",))

    def test_reports_disagreement_without_approval(self):
        report = probe.compare_pair(self.chain, self.samples, self.now)
        self.assertEqual(report["ring"], "pending")
        self.assertEqual([x["exact_keys"] for x in report["observations"].values()], [4, 0])
        self.assertNotIn("https:", json.dumps(report))
        self.assertFalse(report["serving_verified"] or report["release_authorized"])

    def test_mixed_clients_expiry_or_rpc_failure(self):
        replaced = dict(self.samples, v2=copy.deepcopy(self.samples["v1"]))
        for chain, pair, now in [(self.chain, replaced, self.now),
                                 (self.chain, self.samples, self.now+121),
                                 (dict(self.chain, healthy=False), self.samples, self.now)]:
            with self.assertRaises(ValueError):
                probe.compare_pair(chain, pair, now)


if __name__ == "__main__":
    unittest.main()
