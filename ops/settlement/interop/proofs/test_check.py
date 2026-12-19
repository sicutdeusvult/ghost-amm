"""Check the evidence parser independently of the Go proof generation step."""
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parent))
import check

SHARED = ["transfer_ring_1_2.key", "transfer_ring_2_4.key", "transfer_ring_3_4.key"]
WARNING = "WRN gnark version (binary) mismatch binary=0.16.4 object=0.16.3"
SUFFIX = " verified and alternate statement rejected"


def logs():
    old, new, cross = [], ["LOCAL v0.16.4 transfer_eddsa_ring_1_2.key" + SUFFIX], []
    for key in SHARED:
        old.append("LOCAL v0.16.3 " + key + SUFFIX)
        new.extend([WARNING, "LOCAL v0.16.4 " + key + SUFFIX,
                    "CROSS v0.16.3 v0.16.4 " + key + SUFFIX])
        cross.append("CROSS v0.16.4 v0.16.3 " + key + SUFFIX)
    return dict(produce=old, both=new, consume=cross)


class ProofTest(unittest.TestCase):
    def test_exact_matrix(self):
        for mode, lines in logs().items():
            check.check(mode, "\n".join(lines).encode())
            for i in range(len(lines)):
                with self.assertRaises(ValueError):
                    check.check(mode, "\n".join(lines[:i] + lines[i+1:]).encode())

    def test_ambiguous_evidence_is_rejected(self):
        data = "\n".join(logs()["both"])
        for bad in (data + "\n" + data, data.replace("0.16.3", "0.16.4"),
                    data.replace("object=0.16.3", "object=0.16.2"),
                    data.replace("rejected", "accepted"),
                    data.replace("eddsa_ring", "ring"),
                    data + "\n00:00:00 ERR unexpected failure", data + " " * 65536):
            with self.assertRaises(ValueError):
                check.check("both", bad.encode())


if __name__ == "__main__":
    unittest.main()
