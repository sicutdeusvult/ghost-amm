#!/usr/bin/env python3
"""Read-only inventory of local V68A engine inputs and optional V70 prerequisites.

No gate, executable from a candidate, compiler, RPC, signer or proof is invoked.
Exit zero means the limited inventory passed. The original gates are mandatory.
"""
import argparse
import hashlib
import http.client
import json
import os
import platform
import re
import shutil
import stat
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
GATES = {
    "gates/engine/ghost-atomic-cpi-v68a-ledger-by-names.sh":
        "040a8870b65bf9b39f3c362b0d6f3e028182cb97dd823899d1c943524f191dd9",
    "gates/launchpad/ghost-launchpad-v70-a-launchpads-shape.sh":
        "47ef3c9fc03ab748bca2f8684c373f9c46153280ea0c600c55a51546ede82bc8",
}
POOL = "dc68dd2793403f3aa23102cfbaba580eb612def73c05685a7ef99787d08030a2"
PROVER = "4be11e2d877e5312bb64f298fb50eb69bb46b26059e8d523678338c0e10d11b2"
KEYS = {
    "transfer_eddsa_ring_1_2.key": "be870f661af275e750811807628d07117a6ff353d6dd69695e16940bbea4f016",
    "transfer_ring_1_2.key": "22437f8f22194cb10bf8938a4c66c634d75f6d2abf4c8ed0b1f4c4e3ba9a09fe",
    "transfer_ring_2_4.key": "4695b1c2e454fd05c6a50f1deb35bb93df2951caa948a8ce187379d149892b21",
    "transfer_ring_3_4.key": "f24e44410cb5d321676da222f7c29d3d2f018f89ad8f94fc0ae4a678930574dd",
}
PTAU = {
    "powersOfTau28_hez_final_15.ptau":
        "982372c867d229c236091f767e703253249a9b432c1710b4f326306bfa2428a17b06240359606cfe4d580b10a5a1f63fbed499527069c18ae17060472969ae6e",
    "powersOfTau28_hez_final_16.ptau":
        "6a6277a2f74e1073601b4f9fed6e1e55226917efb0f0db8a07d98ab01df1ccf43eb0e8c3159432acd4960e2f29fe84a4198501fa54c8dad9e43297453efec125",
}
PRIOR = """master-regression-v45-fix1 native-reserve-v46b1 native-reserve-v46b2
signed-settlement-v46b3-fix1 default-ring-proofs-v46c1 default-ring-program-v46c2
signed-lifecycle-v46c3 reserve-checkpoint-v46d1 private-checkpoint-v46d2
private-checkpoint-program-v46d3 signed-recovery-v46d4 live-proofs-v46d5
private-funding-v46e1 launch-profile-v47a-fix1 market-door-v49a market-program-v49b
market-service-v50a signed-service-v51a one-transaction-v52a node-ledger-v53a
front-door-v54a suite-v54b pool-numbers-v57a refunds-v58a""".split()
FILES = (
    "spp.so", "token.so", "tools/xark", "sbf/ghost_atomic_cpi_gate.so",
    "verifier/market.verifying_key.solana.bin", "verifier/refund.verifying_key.solana.bin",
    "evidence/prior-paths.txt", "evidence/validator.json", "evidence/gate-status.json",
)
LIMIT = 2 ** 20


def require(condition):
    if not condition:
        raise ValueError("Invalid inventory input")


def plain(path):
    # Never follow a candidate link to some other directory or open FIFOs/devices.
    require(path.is_absolute() and ".." not in path.parts)
    require(not any(p.is_symlink() for p in (path, *path.parents)))
    require(stat.S_ISREG(path.stat().st_mode))
    return path


def read(path):
    with plain(path).open("rb") as stream:
        data = stream.read(LIMIT + 1)
    require(0 < len(data) <= LIMIT)
    return data.decode("utf-8")


def digest(path, algorithm="sha256"):
    hasher = hashlib.new(algorithm)
    with plain(path).open("rb") as stream:
        for chunk in iter(lambda: stream.read(LIMIT), b""):
            hasher.update(chunk)
    return hasher.hexdigest()


def manifest(candidate, version):
    """Parse names only. Never open a path taken from a manifest."""
    text = read(candidate / "evidence" / (version + "-results.sha256"))
    entries = {}
    for line in text.splitlines():
        match = re.fullmatch(r"([0-9a-f]{64})  (.+)", line)
        require(match and match[2] not in entries)
        entries[match[2]] = match[1]
    return entries


def chain(candidate):
    """Only allow the 24 sibling directories the gate references, in gate order."""
    workspace = candidate.parent
    require(workspace.parent == Path.home().resolve())
    require(workspace.name.startswith("ghost-amm-atomic-cpi."))
    require(candidate.name.startswith("tokens-stay-v62a."))
    entries = read(candidate / "evidence/prior-paths.txt").splitlines()
    require(len(entries) == len(PRIOR))
    prior = []
    for line, prefix in zip(entries, PRIOR):
        folder = Path(line)
        require(folder.parent == workspace and folder.name.startswith(prefix + "."))
        require(str(folder) == line and not folder.is_symlink())
        prior.append(folder)
    return prior


def inspect_candidate(candidate, checks):
    prior = chain(candidate)
    checks["candidate_paths"] = True
    for name in ("cargo", "home"):
        path = candidate.parent / name
        checks["workspace/" + name] = path.is_dir() and not path.is_symlink()
    for prefix, folder in zip(PRIOR, prior):
        version = "v" + prefix.rsplit("-v", 1)[1]
        if version == "v46b3-fix1":
            version = "v46b3"
        seal = folder / "evidence" / (version + "-results.sha256")
        try:
            checks["manifest/" + version] = plain(seal).stat().st_size > 0
        except (ValueError, OSError):
            checks["manifest/" + version] = False

    current = manifest(candidate, "v62a")
    checks["manifest/v62a"] = len(current) == 1189
    for name in FILES:
        try:
            checks["v62a/" + name] = digest(candidate / name) == current.get(name)
        except (OSError, ValueError):
            checks["v62a/" + name] = False

    checks["pool_pin"] = current.get("spp.so") == POOL and digest(prior[0] / "spp.so") == POOL
    checks["token_lineage"] = current.get("token.so") == digest(prior[0] / "token.so")
    early = manifest(prior[4], "v46c1")
    checks["xark_lineage"] = (
        current.get("tools/xark") == early.get("tools/xark") == digest(prior[4] / "tools/xark")
        and os.access(candidate / "tools/xark", os.X_OK)
    )
    status = json.loads(read(candidate / "evidence/gate-status.json"))
    checks["local_record"] = (
        isinstance(status, dict) and status.get("suite_revision") == "V62A"
        and status.get("release") == "BLOCKED"
        and all(status.get(key) == "PASSED_LOCAL_VALIDATOR_SEEDED_KEYS"
                for key in ("tokens_stay_in", "the_refunds_of_the_service", "the_numbers_of_the_pool"))
    )


def validator_matches(candidate, validator):
    # Never use the path recorded in the supplied candidate to select a binary.
    record = json.loads(read(candidate / "evidence/validator.json"))
    return (isinstance(record, dict) and isinstance(record.get("version_line"), str)
            and bool(re.match(r"^solana-test-validator 4\.3\.2(\s|$)", record["version_line"]))
            and digest(validator) == record.get("sha256") and os.access(validator, os.X_OK))


def prover_get(path):
    # Fixed loopback endpoint. http.client neither follows redirects nor uses proxies.
    conn = http.client.HTTPConnection("127.0.0.1", 3001, timeout=4)
    try:
        conn.request("GET", path)
        response = conn.getresponse()
        require(response.status == 200)
        data = response.read(LIMIT + 1)
        require(len(data) <= LIMIT)
        return data
    finally:
        conn.close()


def prover_pins(payload):
    rows = json.loads(payload)
    require(isinstance(rows, dict) and isinstance(rows.get("keys"), list))
    matched = set()
    for row in rows["keys"]:
        require(isinstance(row, dict) and isinstance(row.get("name"), str))
        name = row["name"]
        if name not in KEYS:
            continue
        require(name not in matched and isinstance(row.get("artifacts"), list))
        require(all(isinstance(a, dict) for a in row["artifacts"]))
        pins = [a.get("sha256") for a in row["artifacts"] if a.get("format") == "gnark"]
        require(pins == [KEYS[name]])
        matched.add(name)
    return matched == KEYS.keys()


FAILURES = (OSError, ValueError, RecursionError, http.client.HTTPException)


def engine_inventory(args, checks):
    checks["linux_x86_64"] = sys.platform == "linux" and platform.machine() == "x86_64"
    tools = ["cargo", "rustc", "rustup", "python3", "sha256sum", "realpath", "cmp", "mktemp"]
    if args.launchpad:
        tools.extend(["node", "npm"])
    for tool in tools:
        checks["path/" + tool] = bool(shutil.which(tool))
    for gate, expected in GATES.items():
        try:
            checks[gate] = digest(ROOT / gate) == expected
        except FAILURES:
            checks[gate] = False
    checks["candidate_paths"] = checks["candidate_scan_completed"] = False
    if args.candidate:
        try:
            inspect_candidate(args.candidate, checks)
            checks["candidate_scan_completed"] = True
        except FAILURES:
            pass
    checks["validator_record"] = False
    if args.validator and checks["candidate_paths"]:
        try:
            checks["validator_record"] = validator_matches(args.candidate, args.validator)
        except FAILURES:
            pass
    if args.launchpad:
        for command in ("solana", "solana-keygen", "cargo-build-sbf"):
            checks["agave/" + command] = bool(
                args.validator and os.access(args.validator.parent / command, os.X_OK)
                and (args.validator.parent / command).is_file()
            )
        try:
            checks["phase1"] = bool(args.ptau and digest(args.ptau, "blake2b") in PTAU.values())
        except FAILURES:
            checks["phase1"] = False


def inventory(args):
    checks = {}
    pins = {"spp_so_sha256": POOL, "gnark_sha256": KEYS, "prover_sha256": PROVER}
    scope = "SPR files"
    if args.spr_dir:
        sources = {"spp.so": POOL, "prover": PROVER}
        sources.update({"keys/" + key: pin for key, pin in KEYS.items()})
        base = Path(os.path.abspath(args.spr_dir))
        for filename, pin in sources.items():
            try:
                checks["spr/" + filename] = digest(base / filename) == pin
            except FAILURES:
                checks["spr/" + filename] = False
    if not args.spr_only:
        scope = "V68A + V70 inputs" if args.launchpad else "V68A inputs"
        pins.update({"prior_candidates": PRIOR, "rust": "1.98.1", "xark": "0.3.1", "validator": "4.3.2"})
        if args.launchpad:
            pins.update({"ptau_blake2b": PTAU, "sbf_tools": "v1.54"})
        engine_inventory(args, checks)
    if args.check_prover or not args.spr_only:
        checks["prover_health"] = checks["gnark_key_metadata"] = False
    if args.check_prover:
        try:
            prover_get("/health")
            checks["prover_health"] = True
            checks["gnark_key_metadata"] = prover_pins(prover_get("/proving-keys"))
        except FAILURES:
            pass
    return {
        "schema": 1, "scope": scope, "expected": pins,
        "release": "BLOCKED", "gates_executed": False, "prover_queried": args.check_prover,
        "inventory_ok": bool(checks) and all(checks.values()), "checks": checks,
        "failed_or_unchecked": sorted(name for name, ok in checks.items() if not ok),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--candidate", type=Path, help="Absolute path of the original V62A folder")
    parser.add_argument("--validator", type=Path, help="Absolute path of the validator from the V62A run")
    parser.add_argument("--check-prover", action="store_true", help="Read loopback health and proving key metadata")
    parser.add_argument("--launchpad", action="store_true", help="Also inventory selected V70 inputs")
    parser.add_argument("--ptau", type=Path, help="Absolute path of the public ceremony file")
    parser.add_argument("--spr-dir", type=Path, help="Local directory containing spp.so, prover, and keys/")
    parser.add_argument("--spr-only", action="store_true", help="Limit checks to the restored SPR files and optional prover metadata")
    args = parser.parse_args()
    if args.spr_only and (not args.spr_dir or args.candidate or args.validator or args.launchpad):
        parser.error("--spr-only requires --spr-dir and excludes engine and launchpad inputs")
    if args.ptau and not args.launchpad:
        parser.error("--ptau requires --launchpad")
    report = inventory(args)
    print(json.dumps(report, indent=2, sort_keys=True))
    return 0 if report["inventory_ok"] else 2


if __name__ == "__main__":
    sys.exit(main())
