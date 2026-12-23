#!/usr/bin/env python3
"""Compare the SPP v1.1 pins and historical hosted results offline.

Exit 0 means the supplied records matched. No network, proof, signing or
activation is attempted. A catalog entry does not establish hosted support.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from provider_review import unique
from settlement_inputs import KEYS, LIMIT, ROOT, plain, require

REFERENCE = ROOT / "tools/spp-v11.json"
REFERENCE_SHA = "ee09f590f7347835add4a9d11277cc3bdc51b0949a8b211533720a3c65f9ae86"
LOCKS = "prover/server/prover/provingkeys/"


def pinned(path, digest):
    if ".." in path.parts:
        require(not any(p.is_symlink() for p in path.parents))
    with plain(Path(os.path.abspath(path))).open("rb") as stream:
        raw = stream.read(LIMIT + 1)
    require(len(raw) <= LIMIT and hashlib.sha256(raw).hexdigest() == digest)
    return raw


def reference():
    ref = json.loads(pinned(REFERENCE, REFERENCE_SHA))
    require(ref["previous_keys"] == KEYS and ref["keys"].keys() == KEYS.keys())
    require(len(KEYS) == 4 and all(ref["keys"][k] != KEYS[k] for k in KEYS))
    return ref


def check_pool(path, ref):
    elf = pinned(path, ref["pool"]["sha256"])
    require(len(elf) == ref["pool"]["bytes"])
    for digest in ref["keys"].values():
        record = (b"=======BEGIN GROTH16 VK SETUP V1=======\0name\0VERIFYINGKEY\0"
                  b"insecure_test_setup\0false\0proving_key_sha256\0" + digest.encode("ascii") +
                  b"\0=======END GROTH16 VK SETUP V1=======\0")
        require(elf.count(record) == 1 and elf.count(bytes.fromhex(digest)) == 1)


def check_upstream(directory, ref):
    files = {path: pinned(directory / path, digest).decode("utf-8")
             for path, digest in ref["source_sha256"].items()}
    proving = json.loads(files[LOCKS + "proving-keys.lock"])
    zopro = json.loads(files[LOCKS + "zopro-keys.lock"])
    require(proving["prefix"] == zopro["prefix"] == ref["catalog_prefix"])
    keys, server = proving["keys"], zopro["keys"]
    require({"proving_keys": len(keys), "zopro": len(server)} == ref["catalog_counts"])
    require({k: keys[k]["sha256"] for k in KEYS} == ref["keys"])
    require({k: server[k] for k in KEYS if k in server} == ref["zopro_keys"])
    require(all(v["key_sha256"] == keys[k]["sha256"] for k, v in server.items()))
    # The published release and the rotated source declare the same TS version.
    # Compare every TS digest against the lock instead of trusting package.json.
    require(json.loads(files["sdk-libs/ts/package.json"])["version"] == ref["typescript"])
    ts = files["sdk-libs/ts/src/interface/proving-keys.ts"]
    table = unique(re.findall(r'"([^"]+\.key)":\s*"([0-9a-f]{64})"', ts))
    require(table == {k: v["sha256"] for k, v in keys.items()})
    for name in ("spr-client", "spr-prover-tee", "spr-interface"):
        require(re.search(rf'^{name} = .*version = "{re.escape(ref["rust"])}"', files["Cargo.toml"], re.M))


def historical(ref):
    evidence = ref["hosted_evidence"]
    report = json.loads(pinned(ROOT / evidence["path"], evidence["sha256"]))
    v1, v2 = report["observations"]
    require(v1["verification"]["key_sha256"] == ref["previous_keys"])
    require(v1["verification"]["proofs_verified"] == 4 and v2["verification"] is None)
    for sample, wire, expected in [(v1, "v1", "received"), (v2, "v2", "proving_key_not_served")]:
        delivery = sample["delivery"]
        require(delivery["wire"] == wire and delivery["synthetic"] is True)
        outcomes = unique((r["route"], r["outcome"]) for r in delivery["routes"])
        require(outcomes == {"/prove/" + k.removesuffix(".key"): expected for k in KEYS})
    return {"source": evidence["path"], "v1_previous_proofs_verified": 4,
            "v2_proving_key_not_served": 4}


def compare(upstream=None, pool=None):
    ref = reference()
    if upstream is not None:
        check_upstream(upstream, ref)
    if pool is not None:
        check_pool(pool, ref)
    return dict(upstream=ref["upstream"]["commit"], upstream_files_checked=upstream is not None,
                pool=ref["pool"], pool_file_checked=pool is not None,
                upstream_ts_version=ref["typescript"], upstream_rust_version=ref["rust"],
                rotated_keys=sorted(ref["keys"]), upstream_zopro_entries=sorted(ref["zopro_keys"]),
                historical=historical(ref), live_prover_checked=False, activation_checked=False,
                release="BLOCKED", release_authorized=False)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument("--upstream", type=Path, help="check the pinned upstream catalogs and SDK files")
    parser.add_argument("--pool", type=Path, help="check the extracted pool ELF and all four key records")
    args = parser.parse_args(argv)
    try:
        result = compare(args.upstream, args.pool)
    except (ValueError, KeyError, TypeError, OSError):
        print(json.dumps(dict(comparison_failed=True, release="BLOCKED", release_authorized=False)))
        return 1
    print(json.dumps(result, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
