#!/usr/bin/env python3
"""Compare finalized GHOST and pool deployment bytes with a named local test target.

The default target is the historical SPR 0.10 artifact. The v1.1 profile
requires two fresh finalized observations. Exit 0 means matching bytes only,
2 a profile or local file mismatch, 1 an unverified snapshot. No signing or activation.
"""
import argparse
import hashlib
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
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

# Read-only v1.1 identity. Keep the archived test and worker pins above intact.
# These values are checked against tools/spp-v11.json by test_pool_release.py.
V11 = "mainnet-484623741"
V11_DEPLOYED = 484623741
V11_SIZE = 592264
V11_SHA = "a66756a1d13af2707d76ad017fec67b9ef2e3ee0f31be3d2485e8acaff2a7f3b"
V11_KEYS = {
    "transfer_eddsa_ring_1_2.key": "7c1279993d4dbf7001fb53d772aaedd5e3298cc921c07172007d7a1aa1b073fe",
    "transfer_ring_1_2.key": "4b8aef1041505021e293579fdb44b68a3d045b86a1136632b0b80e87ab33c858",
    "transfer_ring_2_4.key": "dcf605014f0f692c266fb0fc6d8c00e6ed314fdf44aa08ef3b0260aaa7c860ce",
    "transfer_ring_3_4.key": "173e11da31931b66f3819e7dd5620de68560655faf88de9439e272ddaa4566e7",
}


def check_key_records(elf, profile=SNAPSHOT):
    """Verify exported Groth16 setup metadata. This cannot establish service availability."""
    keys = {SNAPSHOT: KEYS, V11: V11_KEYS}[profile]
    require(len(keys) == len(set(keys.values())) == 4, "Expected four distinct key digests.")
    for name, digest in keys.items():
        record = (b"=======BEGIN GROTH16 VK SETUP V1=======\0name\0VERIFYINGKEY\0"
                  b"insecure_test_setup\0false\0proving_key_sha256\0" + digest.encode("ascii") +
                  b"\0=======END GROTH16 VK SETUP V1=======\0")
        require(elf.count(record) == 1 and elf.count(bytes.fromhex(digest)) == 1,
                f"Missing or ambiguous pool setup record for {name}.")


def validate_pool(pool, pool_data, profile):
    deployed, size, sha = {SNAPSHOT: (DEPLOYED, SIZE, SHA),
                           V11: (V11_DEPLOYED, V11_SIZE, V11_SHA)}[profile]
    program = chain.account(pool, chain.LOADER, True, 36)
    require(program[:4] == b"\x02\0\0\0" and chain.b58(program[4:]) == DATA,
            "Unexpected pool ProgramData link.")
    raw = chain.account(pool_data, chain.LOADER, False, 45 + size)
    require(raw[:4] == b"\x03\0\0\0" and int.from_bytes(raw[4:12], "little") == deployed,
            "Pool loader state or deployment slot changed.")
    require(raw[12] == 1 and chain.b58(raw[13:45]) == AUTHORITY, "Pool upgrade authority changed.")
    elf = raw[45:]
    require(hashlib.sha256(elf).hexdigest() == sha, "Pool executable changed.")
    check_key_records(elf, profile)
    return elf


def read_snapshot():
    require(chain.rpc("getGenesisHash", []) == chain.GENESIS, "Wrong network.")
    addresses = [chain.PROGRAM, chain.DATA, chain.RING, chain.POOL, DATA]
    result = chain.rpc("getMultipleAccounts", [addresses, {"commitment": "finalized", "encoding": "base64"}])
    slot = result["context"]["slot"]
    require(type(slot) is int and 483056840 <= slot < V11_DEPLOYED, "Outside archived snapshot period.")
    ghost, ghost_data, ring, pool, pool_data = result["value"]
    _, flags = chain.validate([ghost, ghost_data, ring])
    return slot, flags, validate_pool(pool, pool_data, SNAPSHOT)


def compare(profile, local=None, dump=None):
    expected = {HISTORICAL: GATE_SHA, SNAPSHOT: SHA, V11: V11_SHA}[profile]
    extra = {}
    if profile == V11:
        # Use the same six-account checks as the monitor. Never route a current
        # deployment through the historical scanner's single RPC override.
        sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "ops/settlement"))
        import observer
        report, elf = observer.observe_pool()
        require(report["healthy"] is True and report["profile"] == V11 and elf is not None,
                "Could not verify the v1.1 deployment with both providers.")
        slots = {host: report["providers"][host]["slot"] for host in observer.HOSTS}
        slot = min(slots.values())
        flags = {k: report[k] for k in ("activated", "paused", "authority_rail")}
        extra = dict(observed=report, finalizedSlots=slots)
        deployed, keys = V11_DEPLOYED, V11_KEYS
    else:
        slot, flags, elf = read_snapshot()
        deployed, keys = DEPLOYED, KEYS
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
        "poolDeploymentSlot": deployed, "poolBytes": len(elf), "poolSha256": digest,
        "poolSolanaVerifySha256": hashlib.sha256(elf.rstrip(b"\0")).hexdigest(),
        "embeddedProvingKeyDigests": keys, "proverServiceChecked": False,
        "matchesHistoricalGate": digest == GATE_SHA, "profile": profile,
        "expectedPoolSha256": expected, "localMatchesMainnet": local_match,
        "matchesTarget": match, "releaseAuthorized": False, **extra,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--profile", choices=[HISTORICAL, SNAPSHOT, V11], default=HISTORICAL)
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
