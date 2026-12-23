"""Offline checks for pool snapshot identity and separation from historical test files."""
import base64
import hashlib
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import check_pool_release as release


class PoolPins(unittest.TestCase):
    def test_staged_pins_match_the_public_v11_manifest(self):
        review = json.loads((release.ROOT / "tools/spp-v11.json").read_text())
        self.assertEqual(review["previous_pool"], dict(slot=release.DEPLOYED,
                                                      bytes=release.SIZE, sha256=release.SHA))
        self.assertEqual(review["pool"], dict(slot=release.V11_DEPLOYED,
                                             bytes=release.V11_SIZE, sha256=release.V11_SHA))
        self.assertEqual(review["previous_keys"], release.KEYS)
        self.assertEqual(review["keys"], release.V11_KEYS)
        self.assertEqual(release.KEYS.keys(), release.V11_KEYS.keys())
        self.assertTrue(set(release.KEYS.values()).isdisjoint(release.V11_KEYS.values()))


class PoolComparison(unittest.TestCase):
    def setUp(self):
        self.elf = b"\x7fELF synthetic test image\0\0" + b"".join(
            b"=======BEGIN GROTH16 VK SETUP V1=======\0name\0VERIFYINGKEY\0"
            b"insecure_test_setup\0false\0proving_key_sha256\0" + digest.encode() +
            b"\0=======END GROTH16 VK SETUP V1=======\0" + bytes.fromhex(digest)
            for digest in release.KEYS.values())
        self.flags = {"activated": False, "paused": False, "authority_rail": False}
        self.program = b"\x02\0\0\0" + bytes([1]) * 32
        self.data = (b"\x03\0\0\0" + release.DEPLOYED.to_bytes(8, "little")
                     + b"\x01" + bytes([2]) * 32 + self.elf)
        overrides = patch.multiple(release, DATA=release.chain.b58(self.program[4:]),
                                   AUTHORITY=release.chain.b58(self.data[13:45]), SIZE=len(self.elf),
                                   SHA=hashlib.sha256(self.elf).hexdigest())
        overrides.start()
        self.addCleanup(overrides.stop)
        chain = patch.object(release.chain, "validate", return_value=(b"ghost", self.flags))
        self.ghost = chain.start()
        self.addCleanup(chain.stop)
        self.slot = 483056840
        self.genesis = release.chain.GENESIS
        rpc = patch.object(release.chain, "rpc", side_effect=self.response)
        self.rpc = rpc.start()
        self.addCleanup(rpc.stop)
        self.program_owner = release.chain.LOADER
        self.data_executable = False

    def response(self, method, params):
        if method == "getGenesisHash":
            return self.genesis
        self.assertEqual(method, "getMultipleAccounts")
        chain = release.chain
        self.assertEqual(params, [[chain.PROGRAM, chain.DATA, chain.RING, chain.POOL, release.DATA],
                                  {"commitment": "finalized", "encoding": "base64"}])

        def account(body, owner, executable):
            return {"owner": owner, "executable": executable,
                    "data": [base64.b64encode(body).decode(), "base64"]}

        return {"context": {"slot": self.slot}, "value": [
            "program", "data", "ring", account(self.program, self.program_owner, True),
            account(self.data, chain.LOADER, self.data_executable)]}

    def test_same_bank_and_profile_separation(self):
        report = release.compare(release.SNAPSHOT)
        self.ghost.assert_called_once_with(["program", "data", "ring"])
        self.assertEqual(self.rpc.call_count, 2)
        self.assertTrue(report["matchesTarget"])
        self.assertFalse(report["matchesHistoricalGate"])
        self.assertFalse(report["releaseAuthorized"])
        self.assertFalse(report["ring"]["activated"])
        self.assertEqual(len(report["embeddedProvingKeyDigests"]), 4)
        self.assertFalse(report["proverServiceChecked"])
        self.assertFalse(release.compare(release.HISTORICAL)["matchesTarget"])

    def test_setup_markers_must_be_unambiguous_and_complete(self):
        with self.assertRaises(ValueError):
            release.check_key_records(self.elf, release.V11)
        for variant in (self.elf + self.elf, self.elf[:-1],
                        self.elf.replace(b"false", b"true", 1),
                        self.elf.replace(b"proving_key_sha256", b"unknown", 1)):
            with self.assertRaises(ValueError):
                release.check_key_records(variant)

    def test_refuses_untrusted_snapshot(self):
        for field, value in [("genesis", "other"), ("slot", 123), ("slot", True),
                             ("slot", release.V11_DEPLOYED),
                             ("program_owner", "unknown"), ("data_executable", True),
                             ("program", b"\x01" + self.program[1:]),
                             ("program", self.program[:-1] + b"\0"),
                             ("data", self.data[:-1]), ("data", self.data + b"\0")]:
            with self.subTest(field=field, value=value), patch.object(self, field, value):
                with self.assertRaises(ValueError):
                    release.compare(release.SNAPSHOT)
        # Loader tag, deployment slot, option marker, upgrade authority and ELF.
        for index in (0, 4, 12, 13, 45, -1):
            changed = bytearray(self.data)
            changed[index] ^= 1
            with self.subTest(index=index), patch.object(self, "data", bytes(changed)):
                with self.assertRaises(ValueError):
                    release.compare(release.SNAPSHOT)

    def test_bad_registration_blocks_comparison(self):
        self.ghost.side_effect = ValueError("wrong ring")
        with self.assertRaises(ValueError):
            release.compare(release.SNAPSHOT)

    def test_writes_only_matching_fresh_files_outside_checkout(self):
        with tempfile.TemporaryDirectory() as work:
            folder = Path(work).resolve()
            repo = folder / "checkout"
            repo.mkdir()
            out = folder / "snapshot.so"
            local = folder / "candidate.so"
            local.write_bytes(self.elf[:-1] + b"\x01")
            with patch.object(release, "ROOT", repo):
                self.assertFalse(release.compare(release.HISTORICAL, dump=out)["matchesTarget"])
                self.assertFalse(release.compare(release.SNAPSHOT, local, out)["matchesTarget"])
                self.assertFalse(out.exists())
                with self.assertRaises(ValueError):
                    release.compare(release.SNAPSHOT, dump=repo / "pool.so")
                local.write_bytes(self.elf)
                self.assertTrue(release.compare(release.SNAPSHOT, local, out)["matchesTarget"])
                self.assertEqual(out.read_bytes(), self.elf)
                with self.assertRaises(FileExistsError):
                    release.compare(release.SNAPSHOT, dump=out)


if __name__ == "__main__":
    unittest.main()
