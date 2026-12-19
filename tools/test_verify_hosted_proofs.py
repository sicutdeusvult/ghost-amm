"""Driver contract tests only. check.sh also tests the real Helius codec and verifier."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parent))
import verify_hosted_proofs as v

PAIR = ["0x" + "00" * 32, "0x" + "01" * 32]
REGULAR = "transfer_ring_1_2.key"


def example(name):
    proof = dict(ar=PAIR, bs=[PAIR, PAIR], krs=PAIR)
    if name == v.ANON:
        proof.update(proofCommitment=PAIR, proofCommitmentPok=PAIR)
    return dict(**proof, provingKeySha256=v.KEYS[name])


class ResponseTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.dest = Path(temp.name)
        self.folder = self.dest / "replies"
        self.folder.mkdir()
        for name in v.KEYS:
            (self.folder / (name + ".json")).write_text(json.dumps(example(name), sort_keys=True))
        self.path = self.folder / (REGULAR + ".json")

    def test_exact_canonical_body_bare_and_timed(self):
        self.path.write_text(json.dumps(dict(proof=example(REGULAR), proofDurationMs=14)))
        hashes = v.stage(self.folder, self.dest)
        self.assertEqual(len(hashes), 4)
        for name in hashes:
            raw = json.dumps(example(name), separators=(",", ":")).encode()
            self.assertEqual((self.dest / (name + ".json")).read_bytes(), raw)
            self.assertEqual(hashes[name], hashlib.sha256(raw).hexdigest())

    def test_wrong_shape_key_or_metadata(self):
        other = example(v.ANON)
        for obj in [dict(other, provingKeySha256=v.KEYS[REGULAR]), example("transfer_ring_2_4.key"),
                    dict(example(REGULAR), ar=PAIR[:1]), dict(example(REGULAR), bs=[PAIR, [1, 2]]),
                    dict(example(REGULAR), krs=["0x1", "0x2"]), dict(example(REGULAR), publicInputs=[]),
                    dict(example(REGULAR), resolution=None), dict(proof=example(REGULAR), key="untrusted"),
                    dict(proof=example(REGULAR), proofDurationMs=True), dict(proof=None)]:
            with self.assertRaises(ValueError):
                v.canonical(REGULAR, obj)
        del other["proofCommitmentPok"]
        with self.assertRaises(ValueError):
            v.canonical(v.ANON, other)

    def test_exact_file_set(self):
        extra = self.folder / "extra"
        extra.touch()
        with self.assertRaises(ValueError):
            v.stage(self.folder, self.dest)
        extra.unlink()
        self.path.unlink()
        with self.assertRaises(ValueError):
            v.stage(self.folder, self.dest)

    def test_duplicate_keys_oversize_and_symlink(self):
        for body in ['{"ar":[],' + json.dumps(example(REGULAR))[1:],
                     json.dumps(example(REGULAR)) + " " * 8192]:
            self.path.write_text(body)
            with self.assertRaises(ValueError):
                v.stage(self.folder, self.dest)
        self.path.unlink()
        target = self.dest / "target"
        target.write_text(json.dumps(example(REGULAR)))
        self.path.symlink_to(target)
        with self.assertRaises(ValueError):
            v.stage(self.folder, self.dest)

    def test_incomplete_or_mismatched_results(self):
        hashes = v.stage(self.folder, self.dest)
        rows = [f"RESPONSE {n} {v.STATEMENTS[n]} {hashes[n]}" for n in sorted(hashes)]
        warn = "time WRN gnark version (binary) mismatch binary=0.16.4 object=0.16.3"
        valid = rows + [warn] * 3

        def check(lines):
            v.check_log("\n".join(lines).encode(), hashes)

        check(valid)
        for bad in [valid[1:], valid + [rows[0]], valid[:-1], list(reversed(valid)),
                    valid + ["time ERR failed"], valid + ["time WRN unexpected"],
                    [rows[0][:-1] + "!"] + valid[1:], rows + [warn.replace("0.16.3", "0.16.2")] * 3]:
            with self.assertRaises(ValueError):
                check(bad)

    def test_refuses_untrusted_binary_without_echoing_input(self):
        binary = self.dest / "new-check"
        binary.write_text("#!/bin/sh\necho unexpected-execution\n")
        binary.chmod(0o700)
        proc = subprocess.run([sys.executable, "-I", "-B", str(Path(v.__file__).resolve()),
                               "--keys", self.folder, "--responses", self.folder,
                               "--verifier-sha256", "0" * 64],
                              cwd=self.dest, capture_output=True, timeout=10)
        self.assertEqual(proc.returncode, 1)
        self.assertEqual(proc.stdout, b"")
        self.assertEqual(proc.stderr, b"Synthetic response verification incomplete. Release remains blocked.\n")


if __name__ == "__main__":
    unittest.main()
