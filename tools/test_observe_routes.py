"""Offline tests of the two SDK locks and paired report. Never contacts an RPC."""
import copy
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

    def test_exact_locks(self):
        with tempfile.TemporaryDirectory() as tmp:
            for wire in probe.SDK:
                probe.stage(Path(tmp) / wire, wire)
            with patch.dict(probe.LOCK, v2="0"*64), self.assertRaises(ValueError):
                probe.stage(Path(tmp) / "changed", "v2")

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
