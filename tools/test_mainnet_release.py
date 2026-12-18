"""Offline publication guard tests. No network, signer, or Docker needed."""
import json
import unittest
from unittest.mock import patch, call
import mainnet_release as release
import check_mainnet as chain


class Guards(unittest.TestCase):
    def test_pins(self):
        with patch.object(release, "run") as run:
            for seed in release.DIGESTS:
                release.metadata("plan", seed)
            self.assertEqual(run.call_args_list, [
                call(["node", "tools/pmp/ring_metadata.mjs", "plan", seed]) for seed in release.DIGESTS
            ])
        with patch.dict(release.DIGESTS, {"idl": "changed"}):
            with self.assertRaises(ValueError):
                release.metadata("publish", "idl")

    def test_declined_upload_and_mismatch(self):
        with patch.object(release, "verification_account", return_value=None), \
             patch.object(release, "verifier"), patch.object(release, "authority_path", return_value="/unused"), \
             patch.object(release.time, "sleep"), patch.object(release, "run") as run:
            with self.assertRaises(ValueError):
                release.main("verify")
            self.assertEqual(run.call_count, 1)
            cmd = run.call_args.args[0]
            self.assertEqual(cmd[:2], ["solana-verify", "verify-from-repo"])
            self.assertNotIn("--skip-build", cmd)
            self.assertNotIn("--skip-prompt", cmd)
            self.assertIn(release.REV, cmd)
            self.assertNotIn("submit-job", cmd)

    def test_no_overwrite(self):
        with patch.object(release, "verification_account", return_value={"owner": "any"}), \
             patch.object(release, "verifier"), patch.object(release, "run") as run:
            with self.assertRaises(ValueError):
                release.main("verify")
            run.assert_not_called()

    def test_submit_guard(self):
        proof = {"Program Id": chain.PROGRAM, "Signer": chain.AUTHORITY, "Git Url": release.REPO,
                 "Commit": release.REV, "Deployed Slot": "477906333", "Version": "0.6.1",
                 "Args": json.dumps(release.BUILD)}
        def describe(fields):
            return "\n".join(f"{key}: {value}" for key, value in fields.items())
        record = {"owner": release.VERIFY_PROGRAM, "executable": False}
        with patch.object(release, "verification_account", return_value=record), \
             patch.object(release, "verifier"), patch.object(release, "run") as run:
            for field in proof:
                run.return_value = describe({**proof, field: "[]"})
                with self.assertRaises(ValueError):
                    release.main("submit")
            self.assertTrue(all(c.args[0][1] == "get-program-pda" for c in run.call_args_list))
            run.return_value = describe(proof)
            release.main("submit")
            self.assertEqual(run.call_args.args[0][:3], ["solana-verify", "remote", "submit-job"])

    def test_authority_and_cluster(self):
        with patch.dict(release.os.environ, {"GHOST_AUTHORITY_KEYPAIR": "local.json"}):
            with self.assertRaises(ValueError):
                release.authority_path()
        with patch.object(chain, "rpc", return_value="devnet"), patch("sys.argv", ["check_mainnet"]):
            with self.assertRaises(SystemExit) as exc:
                chain.main()
            self.assertEqual(exc.exception.code, 1)
        self.assertEqual(chain.b58(bytes(32)), "1" * 32)

    def test_no_sign_on_cancel(self):
        with patch.object(release, "authority_path"), patch.object(release, "preflight") as preflight, \
             patch.object(release, "metadata") as send, patch("builtins.input", return_value=""):
            with self.assertRaises(ValueError):
                release.main("security")
            preflight.assert_called_once_with(True)
            send.assert_called_once_with("plan", "security")


if __name__ == "__main__":
    unittest.main()
