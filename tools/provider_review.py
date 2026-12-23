#!/usr/bin/env python3
"""Compare three saved public reports offline. Exit 0 means matching metadata only."""
import argparse
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import check_mainnet as chain
import check_pool_release as pool
from restore_spr import KEY_SIZES
from settlement_inputs import KEYS, read, require


def unique(items):
    result = {}
    for key, value in items:
        require(key not in result)
        result[key] = value
    return result


def invalid_number(_):
    raise ValueError("Invalid JSON number")


def load(path):
    # read() rejects links, devices and files over 1 MiB. Never echo input data.
    doc = json.loads(read(path.absolute()), object_pairs_hook=unique,
                     parse_constant=invalid_number, parse_float=invalid_number)
    require(isinstance(doc, dict))
    return doc


def pins(profile):
    if profile == pool.V11:
        return pool.V11_KEYS, {**KEY_SIZES, "transfer_eddsa_ring_1_2.key": 90_975_788}
    require(profile == pool.SNAPSHOT)
    return KEYS, KEY_SIZES


def profile_matches(report):
    profile = report.get("profile")
    if profile not in (pool.V11, pool.SNAPSHOT):
        return False
    current = profile == pool.V11
    deployed, size, sha = ((pool.V11_DEPLOYED, pool.V11_SIZE, pool.V11_SHA) if current
                           else (pool.DEPLOYED, pool.SIZE, pool.SHA))
    low, high = (deployed, 2**64) if current else (483056840, pool.V11_DEPLOYED)
    expected = dict(genesis=chain.GENESIS, ghostProgram=chain.PROGRAM,
                    ghostSha256=chain.FILE_HASH, registration=chain.RING,
                    poolProgram=chain.POOL, poolProgramData=pool.DATA,
                    poolUpgradeAuthority=pool.AUTHORITY, poolDeploymentSlot=deployed,
                    poolBytes=size, poolSha256=sha, expectedPoolSha256=sha,
                    profile=profile, matchesTarget=True, releaseAuthorized=False,
                    embeddedProvingKeyDigests=pins(profile)[0])
    slot = report.get("finalizedSlot")
    return (type(slot) is int and low <= slot < high
            and (report.get("localMatchesMainnet") is None or report["localMatchesMainnet"] is True)
            and all(type(report.get(k)) is type(v) and report[k] == v for k, v in expected.items()))


def artifact_status(name, row, keys, sizes):
    if row is None:
        return "missing"
    artifacts = row.get("artifacts")
    require(isinstance(artifacts, list))
    require(all(isinstance(a, dict) and isinstance(a.get("format"), str) for a in artifacts))
    candidates = [a for a in artifacts if a["format"] == "gnark"]
    if len(candidates) != 1:
        return "missing_or_ambiguous_gnark"
    item = candidates[0]
    if item.get("sha256") != keys[name]:
        return "hash_mismatch"
    if type(item.get("size")) is not int or item["size"] != sizes[name]:
        return "size_mismatch"
    return "match"


def compare(report, health, catalog):
    profile = report.get("profile")
    recognized = profile in (pool.V11, pool.SNAPSHOT)
    keys, sizes = pins(profile) if recognized else ({}, {})
    require(not recognized or (set(keys) == set(sizes) == set(KEYS) and len(keys) == 4))
    names = health.get("keys", [])
    require(isinstance(names, list) and all(isinstance(n, str) and n for n in names))
    served = set(names)
    require(len(served) == len(names))
    rows = catalog.get("keys")
    require(isinstance(rows, list) and all(
        isinstance(r, dict) and isinstance(r.get("name"), str) and r["name"] for r in rows))
    indexed = unique((r["name"], r) for r in rows)
    runtime = catalog.get("runtime", {})
    require(isinstance(runtime, dict))
    # Helius normally lists only confidential signer and merge circuits here.
    verifiers = runtime.get("verifyingKeys", {})
    require(isinstance(verifiers, dict))
    checks = {
        "pool_profile": profile_matches(report),
        "health_ok": health.get("status") == "ok",
        "served_keys_listed": "keys" in health,
        "runtime_program": runtime.get("programId") == chain.POOL,
        "runtime_abi": runtime.get("abi") == "spr-confidential-v1",
    }
    per_key = {}
    for name in keys:
        route = name.removesuffix(".key")
        item = verifiers.get(name)
        runtime_pin = "unlisted"
        if route in verifiers or route in indexed or name in served:
            runtime_pin = "ambiguous_name"
        elif name in verifiers:
            matches = isinstance(item, dict) and item.get("provingKeySha256") == keys[name]
            runtime_pin = "match" if matches else "conflict"
        per_key[name] = dict(served=route in served if "keys" in health else None,
                             artifact=artifact_status(name, indexed.get(name), keys, sizes),
                             runtime_pin=runtime_pin)
    ok = all(checks.values()) and all(
        row["served"] and row["artifact"] == "match" and row["runtime_pin"] in ("match", "unlisted")
        for row in per_key.values())
    return dict(schema=1, checks=checks, keys=per_key, metadata_match=ok,
                hosted_gnark_compatibility="unverified", attestation_checked=False,
                live_proofs_tested=False, governance_checked=False, release="BLOCKED")


def main():
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    for name in ("pool-report", "health", "catalog"):
        parser.add_argument("--" + name, required=True, type=Path)
    args = parser.parse_args()
    try:
        report = compare(load(args.pool_report), load(args.health), load(args.catalog))
    except (OSError, ValueError, RecursionError, OverflowError):
        print(json.dumps(dict(metadata_match=False, error="invalid_public_report", release="BLOCKED")))
        return 1
    print(json.dumps(report, indent=2, sort_keys=True))
    return 0 if report["metadata_match"] else 2


if __name__ == "__main__":
    sys.exit(main())
