"""Public-input and deployment isolation tests. No network or wallet."""
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import unittest

from solders.keypair import Keypair
from solders.pubkey import Pubkey

sys.path.insert(0, str(Path(__file__).resolve().parent))
import pool_source as pool

UPSTREAM = Path(os.environ.get("GHOST_POOL_UPSTREAM", "upstream"))


def public_key():
    # Keep the one-use private key in a pipe, outside the build and its output.
    return subprocess.check_output([
        "bash", "-o", "pipefail", "-c",
        "openssl ecparam -name secp256k1 -genkey -noout | openssl pkey -pubout -outform DER",
    ])[-64:].hex()


class PoolSource(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.program = Keypair().pubkey()

    def test_require_new_deployable_address(self):
        for invalid in [*pool.RESERVED, Pubkey.find_program_address([b"tree"], self.program)[0]]:
            with self.assertRaises(ValueError):
                pool.addresses(invalid)

    def test_reject_unknown_interface_without_writing(self):
        path = self.root / "lib.rs"
        raw = str(pool.ORIGINAL).encode()
        path.write_bytes(raw)
        with self.assertRaises(ValueError):
            pool.rebind(path, self.program)
        self.assertEqual(path.read_bytes(), raw)

    def test_require_attester_public_point(self):
        value = public_key()
        self.assertEqual(pool.public_attester(value), bytes.fromhex(value))
        for bad in (value[:64], "0" * 128, "1" * 128, "04" + value, value + "\n"):
            with self.assertRaises(ValueError):
                pool.public_attester(bad)

    def test_invalid_binary_fails_before_output(self):
        image = self.root / "bad.so"
        image.write_bytes(b"\x7fELF")
        with self.assertRaisesRegex(ValueError, "SBF v3"):
            pool.collect(self.root, self.program, self.root / "out", public_key(), image)
        self.assertFalse((self.root / "out").exists())

    @unittest.skipUnless((UPSTREAM / pool.PROGRAM).is_file(), "Requires pinned upstream checkout")
    def test_upstream_attesters_excluded(self):
        text = (UPSTREAM / pool.ATTESTER).read_text()
        blocks = re.findall(r"pub const ATTESTER: \[u8; 64\] = \[\n([^\]]+)\];", text)
        self.assertEqual(len(blocks), 3)
        for block in blocks:
            with self.assertRaisesRegex(ValueError, "distinct attester"):
                pool.public_attester("".join(re.findall("0x([0-9a-f]{2})", block)))

    @unittest.skipUnless((UPSTREAM / pool.PROGRAM).is_file(), "Requires pinned upstream checkout")
    def test_feature_records_require_both_protections(self):
        # Reconstruct the descriptor from the pinned SDK's actual key hashes.
        keys = UPSTREAM / pool.INTERFACE.parent / "verifying_keys"
        hashes = b""
        for path in sorted(keys.glob("transfer_confidential_eddsa_*.rs")):
            data = re.search(r"VERIFYINGKEY_PROVING_KEY_SHA256: \[u8; 32\] = \[([^\]]+)\]", path.read_text())
            key_hash = bytes(int(x) for x in re.findall(r"(\d+)u8", data[1]))
            hashes += b"proving_key_sha256\0" + key_hash.hex().encode() + b"\0"
        features = b"".join(
            b"=======BEGIN SPR CIRCUIT FEATURE V1=======\0name\0" + name + b"\0enabled\0"
            + value + b"=======END SPR CIRCUIT FEATURE V1=======\0"
            for name, value in [(b"confidential-eddsa", b"true\0" + hashes),
                                (b"public-withdraw", b"false\0"), (b"unattested-proofs", b"false\0")]
        )
        pool.verify_features(features)
        for name in (b"public-withdraw", b"unattested-proofs"):
            with self.assertRaisesRegex(ValueError, "feature flags"):
                pool.verify_features(features.replace(name + b"\0enabled\0false", name + b"\0enabled\0true"))

    @unittest.skipUnless((UPSTREAM / pool.PROGRAM).is_file(), "Requires pinned upstream checkout")
    def test_staged_identity_authority_and_verifiers(self):
        dest = self.root / "export"
        public = public_key()
        pool.stage(UPSTREAM, self.program, dest, public)
        self.assertFalse((dest / ".git").exists())
        changed = {p.relative_to(dest) for p in dest.rglob("*")
                   if p.is_file() and p.read_bytes() != (UPSTREAM / p.relative_to(dest)).read_bytes()}
        self.assertEqual(changed, {pool.INTERFACE, pool.PROGRAM, pool.ATTESTER})
        program = (dest / pool.PROGRAM).read_text()
        self.assertIn(f'declare_id!("{self.program}")', program)
        self.assertNotIn(str(pool.ORIGINAL), program)
        self.assertIn(pool.PROJECT + "/security/advisories/new", program)
        attester = (dest / pool.ATTESTER).read_text()
        self.assertIn(", ".join(f"0x{x:02x}" for x in bytes.fromhex(public)), attester)
        interface = (dest / pool.INTERFACE).read_text()
        self.assertIn(f'pubkey_array!("{self.program}")', interface)
        self.assertNotIn(str(pool.ORIGINAL), interface)
        for name, seeds in [("SOL_INTERFACE", [b"sol_interface", b"\0"]),
                            ("SHIELDED_POOL_CPI_AUTHORITY", [b"cpi_authority"])]:
            pda, bump = Pubkey.find_program_address(seeds, self.program)
            self.assertRegex(interface, rf'{name}: \[u8; 32\] =\s+pubkey_array!\("{pda}"\);')
            self.assertIn(f"{name}_BUMP: u8 = {bump};", interface)
        with self.assertRaises(ValueError):
            pool.rebind(dest / pool.INTERFACE, self.program)
        setups = b"".join(p.read_bytes().replace(b"\\x00", b"\0")
                          for p in (dest / "program-libs").rglob("*.rs"))
        pool.verify_setups(setups)
        with self.assertRaises(ValueError):
            pool.verify_setups(setups.replace(b"insecure_test_setup\0false", b"insecure_test_setup\0true", 1))


if __name__ == "__main__":
    unittest.main()
