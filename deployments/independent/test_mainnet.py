"""Unsigned public plan checks. No request goes to an RPC or an operator wallet."""
import json
import os
from pathlib import Path
import secrets
import select
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

from solders.keypair import Keypair

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import mainnet as m
from test_pool_source import public_key


class MainnetTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.path = Path(folder.name) / "public.json"
        self.data = {field: str(Keypair().pubkey()) for field in m.PUBLIC_FIELDS - {"attester"}}
        self.data["attester"] = public_key()
        self.path.write_text(json.dumps(self.data))
        pool, ghost, self.forester, self.sponsor, _ = m.identities(self.path)
        self.a = m.b.Addresses(pool, ghost)

    def test_public_only(self):
        for bad in (dict(self.data, extra=1), dict(self.data, forester=str(m.OWNER)),
                    dict(self.data, registration_payer=self.data["pool"]),
                    dict(self.data, ghost=m.chain.PROGRAM), dict(self.data, pool=m.chain.POOL),
                    dict(self.data, attester="00"*64), [], {}):
            self.path.write_text(json.dumps(bad))
            with self.assertRaises(ValueError):
                m.identities(self.path)
        self.path.write_text('{"pool": 1, "pool": 2}')
        with self.assertRaisesRegex(ValueError, "Duplicate"):
            m.identities(self.path)

    def test_unsigned_queue_selection(self):
        argv = [str(self.path), "plan", str(self.path.parent)]
        for flags, queue, proof_batch in (([], 1000, 10), (["--batch", "1000"], 1000, 10),
                                          (["--batch", "499900"], 499900, 4999)):
            with self.subTest(flags=flags):
                args = m.parse_args(argv + flags)
                self.assertFalse(args.read_mainnet)
                doc = m.proposal(self.a, self.forester, self.sponsor, args.batch)
                self.assertEqual(doc["default_queue"], 1000)
                self.assertEqual((doc["queue"], doc["proof_batch"]), (queue, proof_batch))
                self.assertEqual((doc["transactions_sent"], doc["release"]), (0, "BLOCKED"))
                for step in doc["unsigned_initialization"][1:5]:
                    raw = bytes.fromhex(step["data_hex"])
                    self.assertEqual(int.from_bytes(raw[3:11], "little"), queue)
                    self.assertEqual(int.from_bytes(raw[11:19], "little"), proof_batch)

    def test_wallet_and_registration(self):
        for batch in m.b.BATCHES:
            doc = m.proposal(self.a, self.forester, self.sponsor, batch)
            self.assertEqual(doc["governance"]["activation"], m.chain.AUTHORITY)
            self.assertEqual(doc["governance"]["forester"], str(self.forester))
            self.assertEqual(doc["release"], "BLOCKED")
            steps = doc["unsigned_initialization"]
            self.assertEqual(len(steps), 7)
            self.assertEqual(steps[0]["accounts"][1]["address"], m.chain.AUTHORITY)
            self.assertTrue(all(ix["program"] == str(self.a.pool) for ix in steps[:-1]))
            self.assertEqual(steps[-1]["program"], str(self.a.ghost))
            self.assertEqual([a["address"] for a in steps[-1]["accounts"] if a["signer"]], [str(self.sponsor)])
            self.assertNotIn(m.chain.AUTHORITY, json.dumps(steps[-1]))
            self.assertEqual(bytes.fromhex(doc["expected_after_initialization"]["ring_hex"])[65:68], bytes(3))
            act = doc["separate_review_only"]
            self.assertEqual(act["program"], str(self.a.pool))
            self.assertEqual(act["accounts"][0]["address"], m.chain.AUTHORITY)
            self.assertEqual(act["data_hex"], "0b0100")

    def test_fail_closed_before_preparing_occupied_addresses(self):
        with patch.object(m.chain, "rpc", return_value="devnet") as rpc:
            with self.assertRaisesRegex(ValueError, "cluster"):
                m.preflight(self.a)
            rpc.assert_called_once_with("getGenesisHash", [])
        def rpc(method, args):
            if method == "getGenesisHash":
                return m.chain.GENESIS
            self.assertEqual(method, "getMultipleAccounts")
            self.assertEqual(args[1]["commitment"], "finalized")
            self.assertLessEqual(len(args[0]), 10)
            if args[0] == [m.chain.PROGRAM, m.chain.DATA, m.chain.RING]:
                return {"context": {"slot": 100}, "value": [None] * 3}
            self.assertIn(str(self.a.ring), args[0])
            self.assertEqual(args[1]["minContextSlot"], 100)
            return {"context": {"slot": 101}, "value": [None] * (len(args[0])-1) + [{}]}
        with patch.object(m.chain, "rpc", side_effect=rpc), patch.object(m.chain, "validate") as verify:
            with self.assertRaisesRegex(ValueError, "already exists"):
                m.preflight(self.a)
            verify.assert_called_once_with([None] * 3, m.chain.AUTHORITY)

    @unittest.skipUnless(os.environ.get("RUNNER_TEMP") and
                         (Path(os.environ["RUNNER_TEMP"]) / "solana-keygen").is_file(), "Needs pinned Agave")
    def test_offline_key_helper(self):
        # Fresh private test home. No real wallet or secrets. Only the public JSON may reach stdout.
        root = Path(os.environ["RUNNER_TEMP"])
        secret = secrets.token_hex(18).encode()
        with tempfile.TemporaryDirectory(dir=root) as home:
            master, slave = os.openpty()
            try:
                def start():
                    return subprocess.Popen(["/bin/bash", HERE / "keys.sh"], cwd=home, stdout=subprocess.PIPE,
                                            stdin=slave, stderr=slave, start_new_session=True,
                                            env=dict(HOME=home, PATH=f"{root}:/usr/bin:/bin", LANG="C"))
                with start() as proc:
                    try:
                        for _ in range(3):
                            prompt = b""
                            while b"phrase" not in prompt.lower():
                                if not select.select([master], [], [], 10)[0]:
                                    self.fail("Expected interactive encryption prompt")
                                prompt += os.read(master, 2048)
                            os.write(master, secret + b"\n")
                        raw = proc.communicate(timeout=20)[0]
                    finally:
                        if proc.poll() is None:
                            proc.kill()
                    self.assertEqual(proc.returncode, 0)
                data = Path(home) / ".ghost-independent-mainnet"
                public = data / "public.json"
                self.assertTrue(secret not in raw and raw == public.read_bytes())
                m.identities(public)
                self.assertEqual(len(list(data.glob("*-keypair.json"))), 4)
                self.assertTrue((data / "attester.pem").read_bytes().startswith(b"-----BEGIN ENCRYPTED"))
                self.assertTrue(all(p.stat().st_mode & 0o077 == 0 for p in (data, *data.iterdir())))
                with start() as retry:
                    self.assertNotEqual(retry.wait(timeout=5), 0)
                self.assertTrue(raw == public.read_bytes())
            finally:
                os.close(master)
                os.close(slave)


if __name__ == "__main__":
    unittest.main()
