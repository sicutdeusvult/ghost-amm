"""Offline catalog and deployment comparisons. No proof operations or RPC."""
from contextlib import redirect_stdout
from io import StringIO
import json
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import check_spp_v11 as v


class Rotation(unittest.TestCase):
    def test_comparison_does_not_infer_hosted_availability(self):
        r = v.compare()
        self.assertEqual(r["rotated_keys"], sorted(v.KEYS))
        self.assertEqual(r["upstream_zopro_entries"], ["transfer_eddsa_ring_1_2.key"])
        self.assertEqual(r["historical"]["v1_previous_proofs_verified"], 4)
        self.assertEqual(r["historical"]["v2_proving_key_not_served"], 4)
        self.assertEqual(r["release"], "BLOCKED")
        for field in ("upstream_files_checked", "pool_file_checked", "live_prover_checked",
                      "activation_checked", "release_authorized"):
            self.assertIs(r[field], False)

    def test_reject_changed_reference_and_wrong_history(self):
        with patch.object(v, "REFERENCE_SHA", "0" * 64), self.assertRaises(ValueError):
            v.reference()
        ref = v.reference()
        with patch.dict(v.KEYS, ref["keys"]), self.assertRaises(ValueError):
            v.reference()
        ref["previous_keys"] = ref["keys"]
        with self.assertRaises(ValueError):
            v.historical(ref)

    def test_exact_key_records_and_binary_digest_required_once(self):
        ref = v.reference()
        def record(key):
            return (b"=======BEGIN GROTH16 VK SETUP V1=======\0name\0VERIFYINGKEY\0"
                    b"insecure_test_setup\0false\0proving_key_sha256\0" + key.encode() +
                    b"\0=======END GROTH16 VK SETUP V1=======\0" + bytes.fromhex(key))
        rows = [record(k) for k in ref["keys"].values()]
        good = b"".join(rows)
        for i, image in enumerate([good, good[:-32], good + rows[0], good + rows[0][-32:],
                                   good.replace(b"false", b"true"), b"".join(rows[1:])]):
            ref["pool"]["bytes"] = len(image)
            with self.subTest(case=i), patch.object(v, "pinned", return_value=image):
                if i == 0:
                    v.check_pool(None, ref)
                else:
                    with self.assertRaises(ValueError):
                        v.check_pool(None, ref)

    def test_catalogs_must_agree_with_sdk_and_rotated_pins(self):
        ref = v.reference()
        ref["catalog_counts"] = {"proving_keys": 4, "zopro": 1}
        keys = {k: {"sha256": sha} for k, sha in ref["keys"].items()}
        def catalog(items):
            return json.dumps(dict(prefix=ref["catalog_prefix"], keys=items)).encode()
        ts = "sdk-libs/ts/src/interface/proving-keys.ts"
        files = {
            "Cargo.toml": b'\n'.join(f'{name} = {{ version = "0.11.0" }}'.encode()
                                     for name in ("spr-client", "spr-prover-tee", "spr-interface")),
            "sdk-libs/ts/package.json": b'{"version":"0.10.0-alpha"}',
            ts: json.dumps(ref["keys"]).encode(),
            v.LOCKS + "proving-keys.lock": catalog(keys),
            v.LOCKS + "zopro-keys.lock": catalog(ref["zopro_keys"]),
        }
        with patch.object(v, "pinned", side_effect=lambda p, _: files[str(p)]):
            v.check_upstream(Path("."), ref)
            for name, bad in [(ts, json.dumps(v.KEYS).encode()), (ts, files[ts] * 2),
                              (v.LOCKS + "zopro-keys.lock", catalog({}))]:
                with patch.dict(files, {name: bad}), self.assertRaises(ValueError):
                    v.check_upstream(Path("."), ref)

    def test_wrong_local_file_fails_without_exposing_paths(self):
        for arg in ("--pool", "--upstream"):
            with redirect_stdout(StringIO()) as out:
                self.assertEqual(v.main([arg, __file__]), 1)
            self.assertEqual(json.loads(out.getvalue()), dict(
                release="BLOCKED", release_authorized=False, comparison_failed=True))


if __name__ == "__main__":
    unittest.main()
