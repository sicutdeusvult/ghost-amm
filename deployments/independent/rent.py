#!/usr/bin/env python3
"""Read mainnet rent for exact-length loader-v3 programs and one new Ghost tree."""
import argparse
from functools import cache
import json
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parents[1] / "tools")]
import bootstrap
import check_mainnet as chain


def quote(pool_bytes, ghost_bytes, selected=bootstrap.DEFAULT_QUEUE):
    """Quote both queue choices separately. Each assumes --max-len equals ELF bytes."""
    chain.require(type(selected) is int and selected in bootstrap.BATCHES, "Unexpected queue size.")
    sizes = {"pool": pool_bytes, "ghost": ghost_bytes}
    for size in sizes.values():
        chain.require(type(size) is int and 0 < size <= 10 * 1024**2 - 45, "Invalid program length.")
    genesis = chain.rpc("getGenesisHash", [])
    chain.require(genesis == chain.GENESIS, "Expected Solana mainnet.")

    @cache
    def rent(size):
        amount = chain.rpc("getMinimumBalanceForRentExemption", [size, {"commitment": "finalized"}])
        chain.require(type(amount) is int and 0 < amount < 2**64, "Invalid rent response.")
        return amount

    # ProgramData uses 45 header bytes, while the transient upload buffer uses 37.
    accounts = {"protocol_config": rent(166), "asset_counter": rent(16), "ring": rent(69)}
    buffers = {}
    for program, size in sizes.items():
        accounts[program + "_program"] = rent(36)
        accounts[program + "_program_data"] = rent(45 + size)
        buffers[program] = rent(37 + size)

    profiles = {}
    for batch in bootstrap.BATCHES:
        tree = bootstrap.tree_capital(rent, batch)
        total = sum(accounts.values()) + tree
        sol, remainder = divmod(total, 10**9)
        profiles[str(batch)] = dict(
            proof_batch=batch // 100,
            tree_account_rent_lamports=rent(bootstrap.TREE_BYTES),
            tree_working_capital_lamports=tree - rent(bootstrap.TREE_BYTES),
            tree_lamports=tree,
            persistent_subtotal_lamports=total,
            persistent_subtotal_sol=f"{sol}.{remainder:09d}",
        )
    return dict(
        genesis=genesis, program_bytes=sizes, persistent_lamports=accounts,
        selected_queue=selected, selected_persistent_sol=profiles[str(selected)]["persistent_subtotal_sol"],
        temporary_buffer_lamports=buffers, profiles=profiles,
        assumptions=[
            "Each program uses loader-v3 with --max-len exactly equal to its compiled size.",
            "Choose one tree profile. Its subtotal includes rent and required nullifier working capital.",
            "Buffer rents are separate. Uploads can require additional temporary funds.",
            "Subtotals exclude signer balances, transaction fees, liquidity, per-mint accounts and operations.",
        ],
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    for name in ("pool", "ghost"):
        parser.add_argument("--" + name + "-bytes", type=int, required=True)
    parser.add_argument("--batch", type=int, choices=bootstrap.BATCHES, default=bootstrap.DEFAULT_QUEUE)
    args = parser.parse_args()
    try:
        result = quote(args.pool_bytes, args.ghost_bytes, args.batch)
    except ValueError as exc:
        parser.exit(1, f"Quote stopped. {exc}\n")
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
