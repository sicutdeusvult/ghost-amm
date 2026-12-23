"""Offline regression checks for the hosted driver and saved public test proofs."""
import copy
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import prove_routes as probe


class Delivery(unittest.TestCase):
    def setUp(self):
        evidence = probe.clients.ROOT / "docs/evidence"
        self.proofs = evidence / "2026-12-20-helius-v1"
        self.one, self.two = probe.load(evidence / "2026-12-20-helius.json")["observations"]
        self.settings = probe.config("v1")

    def test_published_replay_hashes_and_v2_refusals(self):
        probe.complete(self.one["delivery"], self.settings)
        with tempfile.TemporaryDirectory() as out:
            hashes = probe.verifier.stage(self.proofs, Path(out))
        receipt = self.one["verification"]
        self.assertEqual(hashes, receipt["canonical_proof_sha256"])
        self.assertEqual(receipt["key_sha256"], probe.KEYS)
        self.assertEqual(receipt["public_statement_sha256"], probe.verifier.STATEMENTS)
        self.assertFalse(receipt["provenance_verified"])
        self.assertFalse(self.two["synthetic_delivery_verified"])
        self.assertIsNone(self.two["verification"])
        rows = self.two["delivery"]["routes"]
        self.assertEqual(len(rows), 4)
        self.assertTrue(all(r["encrypted_status"] == 404 and
                            r["outcome"] == "proving_key_not_served" for r in rows))
        with self.assertRaises(ValueError):
            probe.complete(self.two["delivery"], probe.config("v2"))

    def test_wrong_session_endpoint_route_or_delivery(self):
        sample = self.one["delivery"]
        for field in ("wire", "sdk", "attested", "pcr0", "endpoint", "synthetic"):
            with self.assertRaises(ValueError):
                probe.complete({**sample, field: None}, self.settings)
        for field, value in [("route", sample["routes"][0]["route"]), ("http", 404),
                             ("permit_http", 429), ("dispatched", False),
                             ("wire_header", False), ("outcome", "invalid_reply")]:
            altered = copy.deepcopy(sample)
            altered["routes"][1][field] = value
            with self.assertRaises(ValueError):
                probe.complete(altered, self.settings)

    @patch.object(probe, "digest")
    @patch.object(probe, "collect")
    @patch.object(probe.verifier, "run")
    def test_only_full_verified_delivery_counts(self, verify, collect, digest):
        digest.side_effect = lambda path: {"new-check": "binary", **probe.KEYS}[path.name]
        collect.return_value = (self.two["delivery"], 2)
        failed, status = probe.run("v2", Path("keys"), "binary")
        self.assertEqual(status, 2)
        self.assertFalse(failed["synthetic_delivery_verified"])
        verify.assert_not_called()
        collect.return_value = (self.one["delivery"], 0)
        verify.side_effect = ValueError()
        with self.assertRaises(ValueError):
            probe.run("v1", Path("keys"), "binary")
        verify.side_effect = None
        verify.return_value = self.one["verification"]
        result, status = probe.run("v1", Path("keys"), "binary")
        self.assertEqual((result, status), (self.one, 0))
        self.assertFalse(result["release_authorized"])

    @patch.object(probe, "collect")
    @patch.object(probe, "digest", return_value="changed")
    def test_wrong_binary_or_key_stops_before_requests(self, _, collect):
        for binary in ("correct", "changed"):
            with self.assertRaises(ValueError):
                probe.run("v1", Path("keys"), binary)
        collect.assert_not_called()


    def test_retired_driver_blocks_before_staging_or_dispatch(self):
        pool = probe.clients.routes.monitor.observer.pool
        with patch.object(pool, "read_snapshot", return_value=(pool.V11_DEPLOYED, {}, b"")), \
                patch.object(probe.clients, "stage") as stage, self.assertRaises(ValueError):
            probe.collect(Path("."), self.settings)
        stage.assert_not_called()


if __name__ == "__main__":
    unittest.main()
