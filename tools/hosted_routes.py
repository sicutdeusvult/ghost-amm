#!/usr/bin/env python3
"""Compare one saved attested SDK observation to a fresh dual-RPC pool report, offline."""
import argparse
import json
from pathlib import Path
import re
import sys
import time

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT / "tools"), str(ROOT / "ops/settlement/monitor")]
import monitor
from provider_review import KEYS, KEY_SIZES, load, pins, require

ENDPOINT = "https://privacycash.fun/api/helius/v1/spr"
SEQUENCE = ["policy", "attestation", "health", "catalog", "runtime", "health"]
BASELINE = ROOT / "docs/evidence/2026-12-19-hosted-catalogs.json"
MAX_AGE = 120
LIMITS = dict(serving_verified=False, proofs_tested=False, release="BLOCKED", release_authorized=False)


def health(row, event):
    require(set(row) == {"ok", "count", "listed"} and type(row["ok"]) is bool)
    routes, count = row["listed"], row["count"]
    require(type(routes) is dict and routes.keys() == KEYS.keys())
    require(all(x in ("yes", "no", "unknown", "alias") for x in routes.values()))
    if count is None:
        require(not row["ok"] and set(routes.values()) == {"unknown"})
    else:
        require(type(count) is int and count >= sum(x in ("yes", "alias") for x in routes.values()))
        require(all((x == "unknown") == (count == 0) for x in routes.values()))
        require(event["status"] == 200 and event["wire_header_matches"] is True)
    return routes


def artifact(name, entry, digests, sizes):
    if entry is None:
        return "missing"
    require(set(entry) == {"size", "sha256"} and type(entry["size"]) is int and entry["size"] >= 0)
    require(re.fullmatch(r"[a-f0-9]{64}", entry["sha256"]))
    if entry["sha256"] != digests[name]:
        return "hash_mismatch"
    return "match" if entry["size"] == sizes[name] else "size_mismatch"


def compare(chain, sample, now):
    # The monitor validates both independent finalized heads, slot spread,
    # timestamps, ring flags and snapshot label, including contradictory flags.
    digests, sizes = pins(chain["profile"])
    report = monitor.validate(chain, now, profile=chain["profile"])
    require(report["healthy"] is True)
    require(set(sample) == {"schema", "endpoint", "started", "requests", "attested",
                            "proof_requested", "serving_verified", "release", "sdk",
                            "wire", "pcr0", "before", "entries", "artifacts",
                            "runtime", "after", "finished"})
    require(type(sample["schema"]) is int and sample["schema"] == 1 and sample["endpoint"] == ENDPOINT)
    require(sample["proof_requested"] is False and sample["serving_verified"] is False
            and sample["release"] == "BLOCKED" and sample["attested"] is True)
    baseline, = [r for r in load(BASELINE)["catalogs"] if r["sdk"] == sample["sdk"]]
    require(sample["wire"] == baseline["wire"] and re.fullmatch(r"[a-f0-9]{96}", sample["pcr0"]))
    started, finished = sample["started"], sample["finished"]
    require(type(started) is int and type(finished) is int and 0 <= started <= finished)
    events = sample["requests"]
    require(type(events) is list and [x["label"] for x in events] == SEQUENCE)
    for event in events:
        status = event["status"]
        require(set(event) == {"label", "status", "wire_header_matches"}
                and type(event["wire_header_matches"]) is bool)
        require(status is None or (type(status) is int and 100 <= status <= 599))
        if event["label"] != "health":
            require(status == 200)
        if event["label"] in ("catalog", "runtime"):
            require(event["wire_header_matches"])
    before = health(sample["before"], events[2])
    after = health(sample["after"], events[5])
    entries = sample["artifacts"]
    require(type(entries) is dict and entries.keys() == KEYS.keys() == KEY_SIZES.keys())
    require(type(sample["entries"]) is int and sample["entries"] >= sum(x is not None for x in entries.values()))
    require(sample["runtime"] in ("default_key_loaded", "runtime_missing", "runtime_refused"))
    keys = {k: dict(artifact=artifact(k, entries[k], digests, sizes),
                    health=before[k] if before[k] == after[k] else "changed") for k in KEYS}
    checks = {
        "fresh": finished <= now and now - started <= MAX_AGE
                 and now - report["checked_at"] <= MAX_AGE
                 and all(now - v["block_time"] <= MAX_AGE for v in report["providers"].values()),
        "same_image_as_baseline": baseline["pcr0"] == sample["pcr0"],
        "default_runtime_loaded": sample["runtime"] == "default_key_loaded",
        "health_ok": sample["before"]["ok"] and sample["after"]["ok"],
        "stable_health": sample["before"] == sample["after"],
        "four_circuits_listed": all(r["health"] == "yes" for r in keys.values()),
        "four_exact_artifacts": all(r["artifact"] == "match" for r in keys.values()),
    }
    return dict(schema=1, sdk=baseline["sdk"], wire=baseline["wire"], ring=report["state"],
                profile=report["profile"], health_http=[events[i]["status"] for i in (2, 5)],
                runtime=sample["runtime"], checks=checks, keys=keys, metadata_match=all(checks.values()),
                **LIMITS)


def main():
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument("--chain", required=True, type=Path)
    parser.add_argument("--sample", required=True, type=Path)
    args = parser.parse_args()
    try:
        result = compare(load(args.chain), load(args.sample), int(time.time()))
    except (OSError, KeyError, TypeError, RecursionError, OverflowError, ValueError):
        print(json.dumps(dict(metadata_match=False, error="invalid_or_unavailable_evidence", **LIMITS)))
        return 1
    print(json.dumps(result, indent=2, sort_keys=True))
    return 0 if result["metadata_match"] else 2


if __name__ == "__main__":
    sys.exit(main())
