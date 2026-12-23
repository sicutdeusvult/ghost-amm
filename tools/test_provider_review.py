"""Public metadata only. No RPC, prover or test wallet is needed."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parent))
import provider_review as p


class ProviderTest(unittest.TestCase):
    def setUp(self):
        self.report = dict(genesis=p.chain.GENESIS, ghostProgram=p.chain.PROGRAM,
                           ghostSha256=p.chain.FILE_HASH, registration=p.chain.RING,
                           poolProgram=p.chain.POOL, poolProgramData=p.pool.DATA,
                           poolUpgradeAuthority=p.pool.AUTHORITY, poolDeploymentSlot=p.pool.DEPLOYED,
                           poolBytes=p.pool.SIZE, poolSha256=p.pool.SHA, expectedPoolSha256=p.pool.SHA,
                           profile=p.pool.SNAPSHOT, matchesTarget=True, releaseAuthorized=False,
                           embeddedProvingKeyDigests=p.KEYS.copy(), finalizedSlot=483067379)
        self.health = dict(status="ok", keys=[n[:-4] for n in p.KEYS])
        self.rows = [dict(name=n, artifacts=[dict(format="gnark", sha256=h, size=p.KEY_SIZES[n])])
                     for n, h in p.KEYS.items()]
        self.catalog = dict(keys=self.rows, runtime=dict(abi="spr-confidential-v1",
                            programId=p.chain.POOL, verifyingKeys={}))
        self.name = self.rows[0]["name"]

    def review(self):
        result = p.compare(self.report, self.health, self.catalog)
        self.assertEqual(result["release"], "BLOCKED")
        self.assertEqual(result["hosted_gnark_compatibility"], "unverified")
        return result

    def test_metadata_only_with_unrelated_entries(self):
        self.rows[0]["artifacts"].append(dict(format="zopro", sha256="unrelated"))
        self.rows.append(dict(name="other.key", artifacts=[]))
        self.health["keys"].append("other")
        self.assertTrue(self.review()["metadata_match"])

    def test_downloads_are_independent_of_routes(self):
        self.health["keys"].pop(0)
        row = self.review()["keys"][self.name]
        self.assertFalse(row["served"])
        self.assertEqual(row["artifact"], "match")
        self.assertFalse(self.review()["metadata_match"])
        del self.health["keys"]
        self.assertFalse(self.review()["checks"]["served_keys_listed"])
        self.assertIsNone(self.review()["keys"][self.name]["served"])

    def test_serving_does_not_confirm_hash(self):
        self.rows.pop(0)
        self.assertTrue(self.review()["keys"][self.name]["served"])
        self.assertEqual(self.review()["keys"][self.name]["artifact"], "missing")
        self.assertFalse(self.review()["metadata_match"])

    def test_pool_upgrade_requires_new_key_manifest(self):
        self.report["finalizedSlot"] = p.pool.V11_DEPLOYED
        self.assertFalse(self.review()["checks"]["pool_profile"])
        keys, sizes = p.pins(p.pool.V11)
        self.report.update(profile=p.pool.V11, poolDeploymentSlot=p.pool.V11_DEPLOYED,
                           poolBytes=p.pool.V11_SIZE, poolSha256=p.pool.V11_SHA,
                           expectedPoolSha256=p.pool.V11_SHA, embeddedProvingKeyDigests=keys.copy())
        self.assertTrue(self.review()["checks"]["pool_profile"])
        self.assertFalse(self.review()["metadata_match"])
        for row in self.rows:
            name = row["name"]
            row["artifacts"][0].update(sha256=keys[name], size=sizes[name])
        self.assertTrue(self.review()["metadata_match"])
        self.report["finalizedSlot"] -= 1
        self.assertFalse(self.review()["metadata_match"])

    def test_rotated_eddsa(self):
        item = next(r for r in self.rows if r["name"] == "transfer_eddsa_ring_1_2.key")
        item["artifacts"][0]["sha256"] = "6cd9fece05b23e9d1d7d43b552b1e4c26b1c9d48e14cac7629fd32eff39f9712"
        result = self.review()
        self.assertFalse(result["metadata_match"])
        self.assertEqual(result["keys"][item["name"]]["artifact"], "hash_mismatch")

    def test_ambiguous_size_and_format(self):
        artifacts = self.rows[0]["artifacts"]
        artifacts.append(artifacts[0])
        self.assertFalse(self.review()["metadata_match"])
        artifacts.pop()
        artifacts[0]["size"] += 1
        self.assertEqual(self.review()["keys"][self.name]["artifact"], "size_mismatch")
        artifacts[0]["format"] = "zopro"
        self.assertFalse(self.review()["metadata_match"])

    def test_duplicate_entries(self):
        for entries in (self.rows, self.health["keys"]):
            entries.append(entries[0])
            with self.assertRaises(ValueError):
                self.review()
            entries.pop()

    def test_conflicting_names_and_runtime_pins(self):
        self.assertEqual(self.review()["keys"][self.name]["runtime_pin"], "unlisted")
        verifier = dict(provingKeySha256=p.KEYS[self.name])
        self.catalog["runtime"]["verifyingKeys"][self.name] = verifier
        self.assertEqual(self.review()["keys"][self.name]["runtime_pin"], "match")
        self.catalog["runtime"]["verifyingKeys"][self.name[:-4]] = verifier
        self.assertFalse(self.review()["metadata_match"])
        self.catalog["runtime"]["verifyingKeys"].clear()
        self.rows.append(dict(name=self.name[:-4], artifacts=[]))
        self.assertFalse(self.review()["metadata_match"])

    def test_pool_and_runtime_conflicts(self):
        for obj, key, value in [(self.report, "matchesTarget", 1),
                                (self.report, "poolSha256", "0"*64),
                                (self.report, "profile", "spr-0.10"),
                                (self.report, "finalizedSlot", 0),
                                (self.report["embeddedProvingKeyDigests"], self.name, "x"),
                                (self.catalog["runtime"], "programId", "other"),
                                (self.health, "status", "loading")]:
            original, obj[key] = obj[key], value
            self.assertFalse(self.review()["metadata_match"])
            obj[key] = original
        self.catalog["runtime"]["verifyingKeys"][self.name] = {"provingKeySha256": "wrong"}
        self.assertFalse(self.review()["metadata_match"])

    def test_cli_status_and_redaction(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp)
            cmd = [sys.executable, "-I", "-B", p.__file__]
            for label, obj in (("pool-report", self.report), ("health", self.health),
                               ("catalog", self.catalog)):
                (path / label).write_text(json.dumps(obj))
                cmd.extend(["--" + label, str(path / label)])

            def run(expected):
                reply = subprocess.run(cmd, capture_output=True, timeout=10)
                self.assertEqual(reply.returncode, expected)
                self.assertFalse(reply.stderr)
                self.assertNotIn(b"DO_NOT_ECHO", reply.stdout)
                self.assertNotIn(temp.encode(), reply.stdout)
                self.assertEqual(json.loads(reply.stdout)["release"], "BLOCKED")

            run(0)
            f = path / "health"
            f.write_text('{"status":"ok","keys":["DO_NOT_ECHO"]}')
            run(2)
            for raw in ('{"status":"ok","status":"DO_NOT_ECHO"}', '[]',
                        '{"keys":[1]}', '{"keys":NaN}', " "*(2**20+1)):
                f.write_text(raw)
                run(1)
            f.unlink()
            f.symlink_to(path / "catalog")
            run(1)


if __name__ == "__main__":
    unittest.main()
