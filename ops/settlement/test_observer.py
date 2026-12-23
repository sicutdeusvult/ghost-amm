"""Offline deployment observer tests. No network, signer, project or external binary."""

import base64
import hashlib
import io
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import observer as o


def account(data, owner, executable=False):
    return dict(data=[base64.b64encode(data).decode("ascii"), "base64"],
                owner=owner, executable=executable)


class Observation(unittest.TestCase):
    def setUp(self):
        # Deny actual network I/O even if the request implementation regresses.
        self.replace(patch("socket.getaddrinfo", side_effect=AssertionError("network")))
        self.replace(patch.object(o.urllib.request, "build_opener",
                                  side_effect=AssertionError("network")))
        self.now = 1_800_000_000
        self.replace(patch.object(o.time, "time", return_value=self.now))
        self.start = o.MIN_SLOT + 500
        self.calls = {host: [] for host in o.HOSTS}
        chain, pool = o.chain, o.pool
        ghost = b"G" * 94840
        self.replace(patch.multiple(chain, FILE_HASH=hashlib.sha256(ghost).hexdigest(),
                                    VERIFY_HASH=hashlib.sha256(ghost).hexdigest(),
                                    DATA=chain.b58(bytes([7]) * 32),
                                    PROGRAM=chain.b58(bytes([8]) * 32),
                                    AUTHORITY=chain.b58(bytes([9]) * 32)))
        self.replace(patch.multiple(o, GOVERNANCE=chain.b58(bytes([10]) * 32)))
        elf = b"".join(
            b"=======BEGIN GROTH16 VK SETUP V1=======\0name\0VERIFYINGKEY\0"
            b"insecure_test_setup\0false\0proving_key_sha256\0" + digest.encode() +
            b"\0=======END GROTH16 VK SETUP V1=======\0" + bytes.fromhex(digest)
            for digest in pool.V11_KEYS.values())
        self.replace(patch.multiple(pool, DATA=chain.b58(bytes([11]) * 32),
                                    AUTHORITY=chain.b58(bytes([12]) * 32), V11_SIZE=len(elf),
                                    V11_SHA=hashlib.sha256(elf).hexdigest()))
        self.data = [
            bytes([2, 0, 0, 0]) + bytes([7]) * 32,
            bytes([3, 0, 0, 0]) + (477906333).to_bytes(8, "little") + b"\x01" + bytes([9]) * 32 + ghost,
            b"\x04" + bytes(32) + bytes([8]) * 32 + bytes([0, 0, 0, 253]),
            bytes([2, 0, 0, 0]) + bytes([11]) * 32,
            bytes([3, 0, 0, 0]) + pool.V11_DEPLOYED.to_bytes(8, "little") + b"\x01" + bytes([12]) * 32 + elf,
            b"\x03" + bytes(96) + bytes([10]) * 32 + bytes(32) + bytes([0, 0, 1, 0, 0]),
        ]
        self.host = o.HOSTS[1]
        self.records = {host: self.bank() for host in o.HOSTS}
        self.rpc = self.replace(patch.object(o, "_read", side_effect=self.reply))

    def replace(self, obj):
        self.addCleanup(obj.stop)
        return obj.start()

    def bank(self):
        rows = [account(data, o.chain.POOL if idx in (2, 5) else o.chain.LOADER,
                        idx in (0, 3)) for idx, data in enumerate(self.data)]
        return dict(getGenesisHash=o.chain.GENESIS, getSlot=self.start,
                    getMultipleAccounts=dict(context=dict(slot=self.start + 2), value=rows),
                    getBlockTime=self.now - 10)

    def reply(self, host, method, params):
        self.calls[host].append((method, params))
        return self.records[host][method]

    def expect_hold(self, error):
        report = o.observe()
        self.assertIs(report["healthy"], False)
        self.assertEqual(report["error"], error)
        self.assertEqual(report["state"], "unknown")
        for field in ("activated", "paused", "authority_rail"):
            self.assertIsNone(report[field])
        self.assertEqual(report["release"], "BLOCKED")
        self.assertIs(report["release_authorized"], False)
        return report

    def change(self, idx, offset, host=None):
        data = bytearray(self.data[idx])
        data[offset] ^= 1
        self.records[host or self.host]["getMultipleAccounts"]["value"][idx]["data"][0] = (
            base64.b64encode(data).decode("ascii"))

    def test_exact_pinned_finalized_reads(self):
        with patch.dict("os.environ", {"GHOST_RPC_URL": "https://ignored.invalid/"}):
            result = o.observe()
        self.assertTrue(result["healthy"])
        self.assertEqual(result["profile"], "mainnet-484623741")
        self.assertEqual(result["state"], "pending")
        self.assertEqual(result["checked_at"], self.now)
        self.assertFalse(result["release_authorized"])
        self.assertEqual(result["release"], "BLOCKED")
        for host in ("api.mainnet-beta.solana.com", "solana-rpc.publicnode.com"):
            self.assertEqual(self.calls[host], [
                ("getGenesisHash", []), ("getSlot", [{"commitment": "finalized"}]),
                ("getMultipleAccounts", [
                    [o.chain.PROGRAM, o.chain.DATA, o.chain.RING, o.chain.POOL, o.pool.DATA, o.CONFIG],
                    dict(encoding="base64", commitment="finalized", minContextSlot=self.start)]),
                ("getBlockTime", [self.start + 2])])

    def test_v11_cli_agreement_requires_both_images_and_local_bytes(self):
        with tempfile.TemporaryDirectory() as work, patch.object(o.chain, "rpc") as single:
            local = Path(work).resolve() / "local.so"
            out = local.with_name("copy.so")
            local.write_bytes(self.data[4][45:])
            result = o.pool.compare(o.pool.V11, local=local)
            self.assertTrue(result["matchesTarget"])
            self.assertFalse(result["releaseAuthorized"] or result["proverServiceChecked"])
            self.assertEqual(result["poolDeploymentSlot"], 484623741)
            self.assertEqual(result["embeddedProvingKeyDigests"], o.pool.V11_KEYS)
            self.assertEqual(result["finalizedSlots"], {h: self.start + 2 for h in o.HOSTS})
            self.assertEqual(result["observed"]["state"], "pending")
            local.write_bytes(local.read_bytes()[:-1] + b"!")
            self.assertFalse(o.pool.compare(o.pool.V11, local=local, dump=out)["matchesTarget"])
            self.change(4, 45)
            with self.assertRaises(ValueError):
                o.pool.compare(o.pool.V11, dump=out)
            self.assertFalse(out.exists())
            single.assert_not_called()

    def test_legacy_pool_slot_or_old_setup_digest_invalidates_v11(self):
        image = self.data[4]
        old = o.pool.DEPLOYED.to_bytes(8, "little")
        key = next(iter(o.pool.KEYS))
        for changed in (image[:4] + old + image[12:],
                        image.replace(o.pool.V11_KEYS[key].encode(), o.pool.KEYS[key].encode())):
            row = self.records[self.host]["getMultipleAccounts"]["value"][4]
            row["data"][0] = base64.b64encode(changed).decode("ascii")
            self.expect_hold("provider_check_failed")

    def test_no_flag_authorizes_a_release(self):
        for offset, state in ((67, "active"), (66, "paused"), (65, "unexpected_authority_rail")):
            with self.subTest(state=state):
                self.change(2, offset)
                self.expect_hold("ring_disagreement")
                self.change(2, offset, o.HOSTS[0])
                report = o.observe()
                self.assertTrue(report["healthy"])
                self.assertEqual(report["state"], state)
                self.assertFalse(report["release_authorized"])
                self.assertEqual(report["release"], "BLOCKED")
                self.records = {host: self.bank() for host in o.HOSTS}

    def test_pool_ghost_registration_and_governance_pins(self):
        for idx, offset in ((0, 4), (1, 12), (1, 45), (2, 33), (2, 68), (3, 4),
                            (4, 0), (4, 4), (4, 12), (4, 13), (4, 45),
                            (5, 0), (5, 97), (5, 162), (5, 163)):
            self.records[self.host] = self.bank()
            self.change(idx, offset)
            with self.subTest(idx=idx, offset=offset):
                self.expect_hold("provider_check_failed")
        self.records[self.host] = self.bank()
        with patch.object(o.pool, "check_key_records", side_effect=ValueError("ambiguous")):
            self.expect_hold("provider_check_failed")

    def test_malformed_views_fail_closed(self):
        for field, value in (("getGenesisHash", "foreign"), ("getSlot", True),
                             ("getSlot", o.MIN_SLOT - 1), ("getBlockTime", None),
                             ("getBlockTime", False), ("getMultipleAccounts", {}),
                             ("getMultipleAccounts", {"context": {"slot": self.start}, "value": []})):
            with self.subTest(field=field, value=value), patch.dict(self.records[self.host], {field: value}):
                self.expect_hold("provider_check_failed")
        for slot in (self.start - 1, self.start + o.MAX_ADVANCE + 1, False):
            with patch.dict(self.records[self.host]["getMultipleAccounts"]["context"], slot=slot):
                self.expect_hold("provider_check_failed")

    def test_old_synchronized_views_are_stale(self):
        for stamp in (self.now - o.MAX_AGE - 1, self.now + o.MAX_FUTURE + 1):
            for view in self.records.values():
                view["getBlockTime"] = stamp
            self.expect_hold("stale_or_clock_skew")

    def test_head_snapshot_and_clock_divergence(self):
        view = self.records[self.host]
        with patch.dict(view, getSlot=self.start - 65):
            self.expect_hold("provider_lag")
        with patch.dict(view["getMultipleAccounts"]["context"], slot=self.start + 67):
            self.expect_hold("provider_lag")
        with patch.dict(view, getBlockTime=self.now - 56):
            self.expect_hold("provider_lag")

    def test_errors_and_command_line_inputs_are_redacted(self):
        self.rpc.side_effect = TimeoutError("do-not-log")
        report = self.expect_hold("provider_check_failed")
        self.assertNotIn("do-not-log", json.dumps(report))
        self.rpc.reset_mock()
        with patch.object(sys, "argv", ["observer.py", "do-not-log"]), patch("sys.stdout", new=io.StringIO()) as out:
            self.assertEqual(o.main(), 2)
            self.assertNotIn("do-not-log", out.getvalue())
            self.rpc.assert_not_called()


class Transport(unittest.TestCase):
    def test_refuse_other_targets_and_methods(self):
        with patch.object(o.urllib.request, "build_opener") as network:
            for host, method in (("untrusted.invalid", "getSlot"), (o.HOSTS[0], "sendTransaction")):
                with self.assertRaises(ValueError):
                    o._read(host, method, [])
            network.assert_not_called()
        with self.assertRaises(ValueError):
            o.NoRedirect().redirect_request(None, None, 307, None, None, "https://untrusted.invalid")

    def test_reject_ambiguous_malformed_or_oversize_results(self):
        with patch.object(o.urllib.request, "build_opener") as network:
            result = network.return_value.open.return_value.__enter__.return_value
            result.status = 200
            result.geturl.return_value = "https://" + o.HOSTS[0] + "/"
            for body in (b'{"jsonrpc":"2.0","id":true,"result":1}',
                         b'{"jsonrpc":"2.0","id":1,"id":1,"result":1}',
                         b'{"jsonrpc":"2.0","id":1,"error":{},"result":1}',
                         b'{"jsonrpc":"2.0","id":1,"result":NaN}',
                         b'{"jsonrpc":"2.0","id":1,"result":1.5}',
                         b"[" * (o.MAX_BODY + 1)):
                result.read.return_value = body
                with self.assertRaises(ValueError):
                    o._read(o.HOSTS[0], "getSlot", [])
            result.read.return_value = b'{"jsonrpc":"2.0","id":1,"result":42}'
            self.assertEqual(o._read(o.HOSTS[0], "getSlot", []), 42)
            self.assertEqual(network.return_value.open.call_args.args[0].full_url, result.geturl.return_value)


if __name__ == "__main__":
    unittest.main()
