# Publish GHOST on Solana

The objective is to let people identify the GHOST program, read its interface, privately report weaknesses and verify the source of the executable. The steps write separate metadata and verification accounts. They do not replace the executable, change its upgrade authority, activate the ring, or launch a market.

The [source pinned for verification](https://github.com/sicutdeusvult/ghost-amm/commit/3eabdc558c47d664d4ed8c4dc5bd6998e3dcbc6a) builds the program deployed at slot 477906333. Retain that commit in public Git history so remote rebuilds can check it out. Use a merge commit when integrating this branch. See the [build record](README.md) for reproduction and both hashes.

## 1. Review without signing

Use a clean checkout on a trusted Linux machine with Python 3.12+, Node.js 24 and npm. Run these commands from the repository root.

```bash
npm ci --prefix tools/pmp --ignore-scripts --no-audit --no-fund
python3 -B tools/test_ring_idl.py
python3 -B tools/test_mainnet_release.py
node --test tools/pmp/test_metadata.mjs
python3 tools/mainnet_release.py plan
```

The plan checks mainnet genesis, finalized program and ring accounts, the exact executable, upgrade authority and GitHub private reporting. It prints unsigned instructions using the official [Program Metadata CLI](https://github.com/solana-program/program-metadata) 0.11.0. No local signer is needed. The keypair path is used only for the signing steps below.

| Canonical record | What to review | Estimated rent on 14 December 2026 |
|---|---|---|
| [Security](metadata/security.json) | Name, description, private reports, policy, source and exact Git revision | 0.001573325 SOL |
| [IDL](metadata/idl.json) | 11 selectors, 2 account types and 35 custom errors | 0.010853625 SOL |

The preview produced one security transaction and six IDL transactions. The metadata rent total was 0.012426950 SOL. Recheck the current plan. Budget separately for transaction fees and the verification account. Only approve the expected program, accounts, instructions and costs.

**Native interface.** This is a display IDL for explorers. It describes the fixed prefixes for selectors 2, 3, 4, 5, 6, 24 and 25 and the Stage header. Those records have raw tails without standard Borsh length prefixes. Some accounts are supplied dynamically in pool order. For transactions use the [native builders](../../engine/host/src/core.rs). To inspect a raw instruction use `python3 tools/ring_idl.py instruction 01` or `python3 tools/ring_idl.py instruction --file data.bin`. The decoder leaves pool-specific bodies opaque.

## 2. Sign the verification record locally

Use Git, Docker, the Solana CLI with a working local configuration, and [solana-verify 0.6.1](https://github.com/solana-foundation/solana-verifiable-build/releases/tag/v0.6.1). Keep the authority keypair on the signing machine outside this checkout. Never put it in a message, repository, CI secret or web form. These scripts support a local file signer. The expected **public** address is `4SzSXhgfpshaubUusMSNu6ePP7Ysmi9yDyeMN37vjgr7`.

```bash
read -r -p "Absolute path of the existing authority file (path only) " GHOST_AUTHORITY_KEYPAIR
export GHOST_AUTHORITY_KEYPAIR
solana-keygen pubkey "$GHOST_AUTHORITY_KEYPAIR"
python3 tools/mainnet_release.py verify
```

The default RPC is `https://api.mainnet-beta.solana.com`. If rate limited, set `GHOST_RPC_URL` to a trusted mainnet HTTPS endpoint. The verification CLI can display the endpoint in its output and process arguments. Keep credentials and logs private.

The helper validates the authority and network, checks that the authority’s verification account is absent, and runs `solana-verify verify-from-repo`. It builds the pinned commit in Docker with `--workspace-path deployments/mainnet/program --library-name ghost_ring_mainnet --arch v3`. Approve the CLI prompt only when both hashes equal `9924742a072212f68970f6863806c02e03cd4f0b406f5796f623147412623479`. A declined prompt, build mismatch or missing record cannot trigger a remote job. If finalization takes longer than the wait, inspect the account before proceeding.

## 3. Request public verification

```bash
python3 tools/mainnet_release.py submit
```

This checks the authority's finalized verification account and confirms the program, signer, deployment slot, commit, repository, CLI version and build arguments before submitting the job. Keep the job ID. Use `solana-verify remote get-job --job-id JOB_ID -u mainnet-beta` to track it and `python3 tools/mainnet_release.py status` for the public verdict. Do not resubmit a pending job. A successful [remote rebuild](https://solana.com/developers/docs/programs/verified-builds) is required for the explorer verification indicator. A successful local comparison alone is insufficient.

## 4. Publish the two canonical metadata records

These are independent of the remote queue. Each command displays the plan and prompts for the record name before spending SOL. A matching record is left in place. A different record or existing upload buffer stops the operation.

```bash
python3 tools/mainnet_release.py security
python3 tools/mainnet_release.py idl
unset GHOST_AUTHORITY_KEYPAIR
```

If an upload is interrupted, inspect the account and recent transactions before attempting recovery. Never close a partial buffer blindly. To check a single record, run `node tools/pmp/ring_metadata.mjs check security` or use `check idl`.

## 5. Confirm the result

```bash
python3 tools/mainnet_release.py check
```

This final read-only check requires both canonical accounts to decompress to the reviewed files and the public verifier to report the exact source and hash. An explorer can take longer to refresh.

- [Program](https://explorer.solana.com/address/DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp) and [verification status](https://verify.osec.io/status/DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp)
- [Authority verification account](https://explorer.solana.com/address/6GZxM3ixR7ZWDzKeymfw15j9qo8g1KATe76XMrD4AbgF)
- [Canonical security account](https://explorer.solana.com/address/8yypawuGpoe4h6UpBm5tDK6M715ErcKEQ4XkNpENrrr9) and [canonical IDL account](https://explorer.solana.com/address/HnVoYWmLjptzPQrLvckCKx4FsnTTo3FEmnW37NQxDxFG)
- [IDL Explorer documentation](https://idl.solana.com/docs) and [private vulnerability reports](https://github.com/sicutdeusvult/ghost-amm/security/advisories/new)

Build verification is independent of an audit. The project is unaudited and the ring requires separate activation by Rings governance.
