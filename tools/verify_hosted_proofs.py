"""Offline verifier driver for check.sh's freshly built binary and synthetic inputs."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parent))
from provider_review import KEYS, KEY_SIZES, load, require
from settlement_inputs import digest, plain

ANON = "transfer_eddsa_ring_1_2.key"
# SHA-256 of Public().MarshalBinary() from the pinned input at index 0.
STATEMENTS = {
    ANON: "4a48c0be92a8c258ffaa2585428b0d029c55917a4b55cf7e1a39ab0bedd5f7d7",
    "transfer_ring_1_2.key": "641415c34e2438ee60e89e979792eb64bb692cde1249b48b1b2e8e6bff62e7c3",
    "transfer_ring_2_4.key": "4b25bd3ceb5edb7abed5f6639695ac2a1f8427f6e9a33c90289c8488ae95a181",
    "transfer_ring_3_4.key": "b1394c0435683bbd695af41ac368b8f0a0e0573432c902762f910d15c338609f",
}


def pair(value):
    return isinstance(value, list) and len(value) == 2 and all(
        isinstance(x, str) and re.fullmatch(r"0x[0-9a-f]{64}", x) for x in value)


def canonical(name, obj):
    if "proof" in obj:
        require(set(obj) <= {"proof", "proofDurationMs"})
        duration = obj.get("proofDurationMs", 0)
        require(type(duration) is int and 0 <= duration < 2**63)
        obj = obj["proof"]
    fields = ["ar", "bs", "krs"]
    if name == ANON:
        fields.extend(["proofCommitment", "proofCommitmentPok"])
    require(isinstance(obj, dict) and set(obj) == {*fields, "provingKeySha256"})
    require(obj["provingKeySha256"] == KEYS[name])
    require(all(pair(obj[k]) for k in fields if k != "bs"))
    require(isinstance(obj["bs"], list) and len(obj["bs"]) == 2 and all(map(pair, obj["bs"])))
    ordered = {k: obj[k] for k in fields + ["provingKeySha256"]}
    return json.dumps(ordered, separators=(",", ":")).encode("ascii")


def stage(responses, dest):
    require(STATEMENTS.keys() == KEYS.keys() == KEY_SIZES.keys())
    require(not responses.is_symlink() and responses.is_dir())
    require({p.name for p in responses.iterdir()} == {n + ".json" for n in KEYS})
    hashes = {}
    for name in sorted(KEYS):
        path = plain(responses.absolute() / (name + ".json"))
        require(0 < path.stat().st_size <= 8192)
        body = canonical(name, load(path))
        (dest / path.name).write_bytes(body)
        hashes[name] = hashlib.sha256(body).hexdigest()
    return hashes


def check_log(data, hashes):
    require(len(data) < 65536 and hashes.keys() == STATEMENTS.keys())
    lines = re.sub(rb"\x1b\[[0-9;]*m", b"", data).decode("ascii").splitlines()
    expected = [f"RESPONSE {n} {STATEMENTS[n]} {hashes[n]}" for n in sorted(KEYS)]
    require([line for line in lines if line.startswith("RESPONSE ")] == expected)
    warnings = [line for line in lines if "gnark version (binary) mismatch" in line]
    require(len(warnings) == 3)
    require(all("binary=0.16.4" in line and "object=0.16.3" in line for line in warnings))
    require(not any(" ERR " in line or (" WRN " in line and line not in warnings) for line in lines))


def run(args):
    # check.sh creates the binary in a private build directory, separate from the bundle.
    require(digest(Path.cwd() / "new-check") == args.verifier_sha256)
    for name in KEYS:
        require(plain(args.keys.absolute() / name).stat().st_size == KEY_SIZES[name])
    with tempfile.TemporaryDirectory(dir=Path.cwd()) as temp:
        hashes = stage(args.responses, Path(temp))
        result = subprocess.run(["./new-check", "responses", args.keys, "inputs", temp],
                                env={"GOMAXPROCS": "4"}, stdin=subprocess.DEVNULL,
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=180)
        require(result.returncode == 0)
        check_log(result.stdout, hashes)
    return dict(schema=1, synthetic=True, evidence="local_control" if args.self_test else "supplied",
                proofs_verified=4, alternate_statements_rejected=4, version_warnings=3,
                public_statement_sha256=STATEMENTS, canonical_proof_sha256=hashes, key_sha256=KEYS,
                provenance_verified=False, hosted_compatibility_verified=False,
                validator_executed=False, release_authorized=False, release="BLOCKED")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument("--keys", type=Path, required=True)
    parser.add_argument("--responses", type=Path, required=True)
    parser.add_argument("--verifier-sha256", required=True)
    parser.add_argument("--self-test", action="store_true")
    try:
        print(json.dumps(run(parser.parse_args()), indent=2, sort_keys=True))
    except (OSError, ValueError, KeyError, RecursionError, subprocess.SubprocessError):
        sys.exit("Synthetic response verification incomplete. Release remains blocked.")
