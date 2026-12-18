#!/usr/bin/env python3
"""Compare finalized GHOST and pool deployment bytes with a named local test target.

The default target is the historical SPR 0.10 artifact. The mainnet snapshot
is a separate test profile. Exit 0 means matching bytes only, 2 a profile or
local file mismatch, 1 an unverified snapshot. No signing or activation.
"""
import argparse
import hashlib
import json
from pathlib import Path

import check_mainnet as chain
from check_mainnet import require
from settlement_inputs import KEYS, POOL as GATE_SHA, ROOT

# Observed independently at finalized slots 483056840 and 483056930.
DATA = "CMV9fRyA66cwi1ce4bynyXR9zDU7f99gXZWCUNesp8xr"
AUTHORITY = "CuZ42BsoBcLaNTUboJpGhekGmrYMZ7sRhwVki4frz1FB"
DEPLOYED = 482586541
SIZE = 590720
SHA = "1d9e89c90eace62ab44137ba93e0d672c57495403b86353eaf25818be950bcb4"
SNAPSHOT = "mainnet-482586541"
HISTORICAL = "spr-0.10"


def check_key_records(elf):
    """Verify exported Groth16 setup metadata. This cannot establish service availability."""
    for name, digest in KEYS.items():
        record = (b"=======BEGIN GROTH16 VK SETUP V1=======\0name\0VERIFYINGKEY\0"
                  b"insecure_test_setup\0false\0proving_key_sha256\0" + digest.encode("ascii") +
                  b"\0=======END GROTH16 VK SETUP V1=======\0")
        require(elf.count(record) == 1 and elf.count(bytes.fromhex(digest)) == 1,
                f"Missing or ambiguous pool setup record for {name}.")


def read_snapshot():
    require(chain.rpc("getGenesisHash", []) == chain.GENESIS, "Wrong network.")
    addresses = [chain.PROGRAM, chain.DATA, chain.RING, chain.POOL, DATA]
    result = chain.rpc("getMultipleAccounts", [addresses, {"commitment": "finalized", "encoding": "base64"}])
    slot = result["context"]["slot"]
    require(type(slot) is int and slot >= 483056840, "Missing or stale slot.")
    ghost, ghost_data, ring, pool, pool_data = result["value"]
    # Also ensures the registration belongs to the pool whose bytes we inspect.
    _, flags = chain.validate([ghost, ghost_data, ring])
    program = chain.account(pool, chain.LOADER, True, 36)
    require(program[:4] == b"\x02\0\0\0" and chain.b58(program[4:]) == DATA,
            "Unexpected pool ProgramData link.")
    raw = chain.account(pool_data, chain.LOADER, False, 45 + SIZE)
    require(raw[:4] == b"\x03\0\0\0" and int.from_bytes(raw[4:12], "little") == DEPLOYED,
            "Pool loader state or deployment slot changed.")
    require(raw[12] == 1 and chain.b58(raw[13:45]) == AUTHORITY, "Pool upgrade authority changed.")
    elf = raw[45:]
    require(hashlib.sha256(elf).hexdigest() == SHA, "Pool executable changed.")
    check_key_records(elf)
    return slot, flags, elf


def compare(profile, local=None, dump=None):
    slot, flags, elf = read_snapshot()
    expected = {HISTORICAL: GATE_SHA, SNAPSHOT: SHA}[profile]
    digest = hashlib.sha256(elf).hexdigest()
    local_match = None
    if local is not None:
        require(local.is_file() and not local.is_symlink(), "Expected an ordinary local file.")
        local_match = local.stat().st_size == len(elf) and local.read_bytes() == elf
    match = digest == expected and local_match is not False
    if dump and match:
        # Never overwrite the historical release or store generated ELFs in this checkout.
        target = dump.resolve()
        require(ROOT not in target.parents and not dump.is_symlink(), "Use a fresh path outside the checkout.")
        with target.open("xb") as file:
            file.write(elf)
    return {
        "genesis": chain.GENESIS, "finalizedSlot": slot, "ghostProgram": chain.PROGRAM,
        "ghostSha256": chain.FILE_HASH, "registration": chain.RING, "ring": flags,
        "poolProgram": chain.POOL, "poolProgramData": DATA, "poolUpgradeAuthority": AUTHORITY,
        "poolDeploymentSlot": DEPLOYED, "poolBytes": len(elf), "poolSha256": digest,
        "poolSolanaVerifySha256": hashlib.sha256(elf.rstrip(b"\0")).hexdigest(),
        "embeddedProvingKeyDigests": KEYS, "proverServiceChecked": False,
        "matchesHistoricalGate": digest == GATE_SHA, "profile": profile,
        "expectedPoolSha256": expected, "localMatchesMainnet": local_match,
        "matchesTarget": match, "releaseAuthorized": False,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--profile", choices=[HISTORICAL, SNAPSHOT], default=HISTORICAL)
    parser.add_argument("--local", type=Path, help="check a local pool file against all deployed bytes")
    parser.add_argument("--dump", type=Path, help="save matching pool bytes at a new path outside this checkout")
    args = parser.parse_args()
    try:
        report = compare(args.profile, args.local, args.dump)
    except (ValueError, KeyError, TypeError, OSError) as exc:
        parser.exit(1, f"Comparison stopped. {exc}\n")
    print(json.dumps(report, indent=2))
    if not report["matchesTarget"]:
        parser.exit(2)


if __name__ == "__main__":
    main()
