"""Summarize synthetic checks. Reject partial coverage and never publish raw logs."""
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[4] / "tools"))
from settlement_inputs import KEYS
from restore_spr import KEY_SIZES

ANON = "transfer_eddsa_ring_1_2.key"
OLD, NEW = "v0.16.3", "v0.16.4"
STEPS = (("old", "produce"), ("new", "both"), ("old", "consume"))


def require(ok):
    if not ok:
        raise ValueError("unexpected proof results")


def expected(mode):
    rows = []
    for name in sorted(KEYS):
        if mode == "produce" and name != ANON:
            rows.append(f"LOCAL {OLD} {name}")
        if mode == "both":
            rows.append(f"LOCAL {NEW} {name}")
            if name != ANON:
                rows.append(f"CROSS {OLD} {NEW} {name}")
        if mode == "consume" and name != ANON:
            rows.append(f"CROSS {NEW} {OLD} {name}")
    return [s + " verified and alternate statement rejected" for s in rows]


def check(mode, data):
    require(mode in {m for _, m in STEPS} and len(data) < 65536)
    lines = re.sub(rb"\x1b\[[0-9;]*m", b"", data).decode("ascii").splitlines()
    require([line for line in lines if line.startswith(("LOCAL ", "CROSS "))] == expected(mode))
    warnings = [line for line in lines if "gnark version (binary) mismatch" in line]
    require(len(warnings) == (3 if mode == "both" else 0))
    require(all("binary=0.16.4" in line and "object=0.16.3" in line for line in warnings))
    require(not any(" ERR " in line or (" WRN " in line and line not in warnings) for line in lines))


def run(keys):
    require(len(KEYS) == 4 and ANON in KEYS and KEYS.keys() == KEY_SIZES.keys())
    for name, digest in KEYS.items():
        path = keys / name
        require(path.is_file() and not path.is_symlink() and path.stat().st_size == KEY_SIZES[name])
        require(hashlib.sha256(path.read_bytes()).hexdigest() == digest)
    for version, mode in STEPS:
        run = subprocess.run(["./" + version + "-check", mode, keys, "inputs", "out"],
                             env={"GOMAXPROCS": "4"}, stdin=subprocess.DEVNULL,
                             stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=300)
        require(run.returncode == 0)
        check(mode, run.stdout)
    return dict(schema=1, synthetic=True, fresh_proofs=7, cross_version_verifications=6,
                alternate_statements_rejected=13, version_warnings=3, release="BLOCKED",
                key_sha256=KEYS, producer_versions={name: [NEW] if name == ANON else [OLD, NEW]
                                                   for name in KEYS},
                hosted_compatibility_verified=False, validator_executed=False)


if __name__ == "__main__":
    try:
        require(len(sys.argv) == 2)
        print(json.dumps(run(Path(sys.argv[1])), indent=2, sort_keys=True))
    except (OSError, ValueError, KeyError, subprocess.SubprocessError):
        sys.exit("Synthetic SPR proof checks incomplete. Release remains blocked.")
