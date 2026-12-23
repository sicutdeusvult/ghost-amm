#!/usr/bin/env python3
"""Build a public review plan for the new pair. No wallet access, blockhash or signing."""
import argparse
import json
from hashlib import sha256
from pathlib import Path
import sys

from solders.pubkey import Pubkey

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parents[1] / "tools")]
import bootstrap as b
import check_mainnet as chain
import pool_source
import ring_source
from check_mainnet import require

OWNER = Pubkey.from_string(chain.AUTHORITY)
PUBLIC_FIELDS = {"pool", "ghost", "forester", "registration_payer", "attester"}


def unique(pairs):
    require(len(pairs) == len(dict(pairs)), "Duplicate public field.")
    return dict(pairs)


def identities(path):
    require(path.is_file() and not path.is_symlink() and path.stat().st_size <= 1024,
            "Expected a small public manifest.")
    data = json.loads(path.read_bytes(), object_pairs_hook=unique)
    require(type(data) is dict and data.keys() == PUBLIC_FIELDS
            and all(type(value) is str for value in data.values()), "Expected five public fields.")
    pool_source.public_attester(data["attester"])
    keys = [Pubkey.from_string(data[k]) for k in ("pool", "ghost", "forester", "registration_payer")]
    require(len(set(keys)) == 4 and OWNER not in keys, "Separate addresses required.")
    for key in keys:
        pool_source.addresses(key)
    ring_source.validated(*keys[:2])
    return (*keys, data["attester"])


def describe(name, ix):
    return dict(name=name, program=str(ix.program_id), data_hex=ix.data.hex(),
                accounts=[dict(address=str(k.pubkey), writable=k.is_writable, signer=k.is_signer)
                          for k in ix.accounts])


def proposal(a, forester, sponsor, batch):
    # The historical deployment wallet retains governance. Registration is a
    # separate permissionless CPI so the ring never sees an admin signature.
    roles, instructions, activate = b.wallet_instructions(a, OWNER, forester, sponsor, batch)
    steps = [describe(label, ix) for label, ix in instructions]
    return dict(
        genesis=chain.GENESIS, release="BLOCKED", transactions_sent=0,
        upgrade_authority=str(OWNER), governance={k: str(v) for k, v in vars(roles).items()},
        addresses={key: str(v) for key, v in vars(a).items() if isinstance(v, Pubkey)},
        queue=batch, proof_batch=batch // 100, default_queue=b.DEFAULT_QUEUE,
        unsigned_initialization=steps,
        expected_after_initialization=dict(config_hex=roles.config_bytes(1).hex(),
            ring_hex=(b"\x04" + bytes(32) + bytes(a.ghost) + bytes([0, 0, 0, a.bump])).hex()),
        separate_review_only=describe("activate_ring_without_authority_transact", activate))


def preflight(a):
    require(chain.rpc("getGenesisHash", []) == chain.GENESIS, "Unexpected cluster.")
    fresh = [str(v) for v in vars(a).values() if isinstance(v, Pubkey)]
    fresh += [str(b.pda(b.LOADER, bytes(a.ghost)))]
    # Some public endpoints cap each read at ten keys. Keep each group together
    # and disallow a second read from an older bank.
    config = {"commitment": "finalized", "encoding": "base64"}
    original = chain.rpc("getMultipleAccounts", [[chain.PROGRAM, chain.DATA, chain.RING], config])
    chain.validate(original["value"], str(OWNER))
    slot = original["context"]["slot"]
    result = chain.rpc("getMultipleAccounts", [fresh, dict(config, minContextSlot=slot)])
    require(result["context"]["slot"] >= slot, "RPC returned stale deployment data.")
    require(result["value"] == [None] * len(fresh), "New deployment account already exists.")
    return result["context"]["slot"]


def plan(manifest, output, batch, live):
    pool, ghost, forester, sponsor, attester = identities(manifest)
    a = b.Addresses(pool, ghost)
    report = proposal(a, forester, sponsor, batch)
    p = output / "pool-out"
    r = output / "ring-out"
    metadata = json.loads((p / "pool.json").read_bytes(), object_pairs_hook=unique)
    constants = json.loads((r / "constants.json").read_bytes(), object_pairs_hook=unique)
    pool_image = (p / "pool.so").read_bytes()
    ghost_image = (r / "ring.so").read_bytes()
    pool_source.verify_setups(pool_image)
    pool_source.verify_features(pool_image)
    require(metadata["sha256"] == sha256(pool_image).hexdigest()
            and metadata["upstream"] == pool_source.UPSTREAM and metadata["attester"] == attester
            and (b"spr-attester-v1\0" + bytes.fromhex(attester)) in pool_image
            and bytes(pool) in pool_image and bytes(pool_source.ORIGINAL) not in pool_image
            and all(metadata[k] == v for k, v in pool_source.addresses(pool).items()),
            "Pool image or address mismatch.")
    v70 = ring_source.v70()
    require(constants == dict(json.loads(v70["constants.json"]), program=str(ghost),
                              id=bytes(ghost).hex(), ringField=ring_source.field(ghost)),
            "Ring identity mismatch.")
    for name in ("pool", "ghost"):
        image = pool_image if name == "pool" else ghost_image
        report[name] = dict(size=len(image), sha256=sha256(image).hexdigest())
    # Match the exact pair and the activation controls executed on the private ledger.
    receipt = json.loads((output / f"receipts/queue-{batch}.json").read_bytes(), object_pairs_hook=unique)
    require(receipt["pool"] == str(pool) and receipt["ghost"] == str(ghost)
            and receipt["pool_sha256"] == report["pool"]["sha256"]
            and receipt["ghost_sha256"] == report["ghost"]["sha256"]
            and receipt["batch"] == batch and receipt["proof_batch"] == report["proof_batch"]
            and receipt["synthetic"] is True
            and receipt["release"] == "BLOCKED" and receipt["activation_rotated"] is True
            and receipt["authority_transact"] is False and receipt["finalized"] == 25
            and receipt["rejections"] == 9 and receipt["leaves"] == 2,
            "Independent rehearsal evidence mismatch.")
    control = receipt["wallet_control"]
    require(control["synthetic"] is True and control["release"] == "BLOCKED"
            and control["genesis"] != receipt["genesis"] and control["finalized"] == 10
            and control["owner"] != str(OWNER)
            and all(control[k] == receipt[k] for k in ("pool_sha256", "ghost_sha256", "batch",
                                                       "pool", "ghost", "authority_transact")),
            "Deployment wallet rehearsal mismatch.")
    report.update(attester=attester, upstream=pool_source.UPSTREAM, constants=constants,
                  synthetic_genesis=receipt["genesis"])
    if live:
        report["checked_at_finalized_slot"] = preflight(a)
        import rent
        report["rent_estimate"] = rent.quote(len(pool_image), len(ghost_image), batch)
    return report


def parse_args(argv=None):
    cli = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    cli.add_argument("public", type=Path)
    sub = cli.add_subparsers(dest="action", required=True)
    sub.add_parser("inputs")
    planner = sub.add_parser("plan", allow_abbrev=False)
    planner.add_argument("build_dir", type=Path)
    planner.add_argument("--batch", type=int, default=b.DEFAULT_QUEUE, choices=b.BATCHES,
                         help="Input queue size (default %(default)s, proof batches of 10)")
    planner.add_argument("--read-mainnet", action="store_true", help="Check account availability and quote rent")
    return cli.parse_args(argv)


if __name__ == "__main__":
    args = parse_args()
    if args.action == "inputs":
        pool, ghost, _, _, attester = identities(args.public)
        print(pool, ghost, attester)
    else:
        print(json.dumps(plan(args.public, args.build_dir, args.batch, args.read_mainnet), indent=2))
