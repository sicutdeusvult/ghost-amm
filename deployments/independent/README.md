# Ghost's independent shielded pool

**Mainnet preparation · No public deployment · Funded trading disabled**

The unsigned plan selects **1,000 entries per queue and 10 per proof**. The registration
ends inactive. The 499,900-entry option remains available for an explicit comparison.

A new Solana program owns its own protocol configuration, custody, trees and ring registrations.
The second program is a new Ghost V70 build bound to that pool. The original deployed programs,
their governance and their funds stay separate. Balances, notes, liquidity and anonymity sets
do not carry over. Helius governance has no activation role in this pair.

## What ran

[The first build](https://github.com/sicutdeusvult/ghost-amm/actions/runs/51325946972)
loaded both independent SBF programs as upgradeable programs on two fresh Agave 4.3.2 ledgers.
Each ledger started without protocol state, old program accounts or real wallets. The validator
verified the loader, program images and genesis before accepting test transactions. Every run
uses disposable signers. There is no public network route in the validator namespace.

| [Queue of 1,000](../../docs/evidence/2026-12-23-independent/queue-1000.json) and [queue of 499,900](../../docs/evidence/2026-12-23-independent/queue-499900.json) | Result per ledger |
| --- | --- |
| Finalized transactions | 25, including 9 expected rejections |
| Configuration | Only the deployment authority could initialize |
| Governance | Registered inactive, activated, deactivated before deposits, rotated, reactivated |
| Access controls | Rejected unauthorized initialization, tree and counter creation, incorrect or former authorities and two inactive deposits |
| Synthetic custody | 1 test SOL and 5,000,000,000,000 base units of a new test token in separate accounts, two leaves |
| Separate authority spending rail | Disabled throughout |

The receipt files are the original CI artifacts from revision `89c2f37`. Their signatures belong
to ephemeral ledgers. The current workflow also recomputes each root with the launchpad SDK
and checks the unsigned plan against the rehearsed images. For each queue it opens a second
ledger and exercises ten transactions with a disposable copy of the proposed signer arrangement.
The deployment wallet holds the administration roles, a separate payer registers the ring,
and only the former can activate it. The deposit ciphertext is synthetic. These runs
do not establish note recovery, spendability, withdrawal, market settlement, or live performance.
The earlier V70 replay and self-hosted prover tests use different addresses.

## Mainnet authority and funding

The [original deploy transaction](https://explorer.solana.com/tx/3JuFgWKCagFktXvShQAwcGyZoyvUjkcbsxGDccVpEXVZVepUqb9r13hh2s6pLBdR468WiRH1zAdyr19KwRYsUieh)
and the [program's loader record](../mainnet/README.md) identify
`4SzSXhgfpshaubUusMSNu6ePP7Ysmi9yDyeMN37vjgr7`.
The unsigned plan proposes that wallet for activation, both upgrades, protocol administration,
tree creation and treasury control. Review this concentration of authority before signing.
The forester gets a separate key for tree maintenance. A separate payer registers Ghost through CPI
without passing the deployment wallet into the ring. All permissionless flags start off.
Protocol administration must register each supported SPL mint. A protocol administrator can
rotate the activation authority. Deactivating a funded ring can strand its users' notes.

[Mainnet RPC quote on 23 December 2026](../../docs/evidence/2026-12-23-independent/selected-rent.json)
for the [592,296-byte pool and 94,840-byte Ghost build](https://github.com/sicutdeusvult/ghost-amm/actions/runs/51328112596),
using loader v3 and exact program capacity.

| Tree queue | Proof batch | Tree rent and reserve | Total persistent funding including both programs |
| ---: | ---: | ---: | ---: |
| **1,000 (selected)** | 10 | 1.177310600 SOL | **2.950056475 SOL** |
| 499,900 | 4,999 | 536.883658100 SOL | 538.656403975 SOL |

The [upstream formula](https://github.com/helius-labs/privacy-rings/blob/f328bb498463527664f7bc6455f6d4f69dbdbf56/program-libs/interface/src/state/tree.rs)
reserves three queue generations of 11-byte nullifier account rent. Local validator rent
rates can differ. These figures are required balances. Allow for temporary upload buffers
(about 1.526 SOL for the pool and 0.245 SOL for Ghost), transaction fees, account funding,
mint registration, operations and separate market liquidity. Reprice the actual build before
authorizing a transaction.

## Check the smaller queue under load

The forester groups identifiers of spent notes (nullifiers) into proofs of ten and updates
the tree. It alternates between two buffers of 1,000. When both are full, a single ten-entry
proof does not free enough space to reuse a buffer. The forester must finish all 100 batches
in the oldest buffer. Under sustained load, monitor applied batches and free buffer space.

To reproduce the native test on a Linux build host with Rust 1.98.1, Go 1.27.5, a C compiler
and the upstream checkout described below, run from the repository root.

```bash
bash deployments/independent/throughput.sh "$RUNNER_TEMP/upstream" "$RUNNER_TEMP/throughput.json"
```

The test uses the pinned public 40×10 proving key and one local worker with
`GOMAXPROCS=4`. It fills both buffers, checks refusal at capacity, verifies 210
consecutive proofs against the upstream tree implementation and an independent
reference tree, and reuses space for 100 more entries. It also checks replay handling,
the final empty backlog and the boundary at which earlier accounts can be reclaimed.
The pinned prover reports gnark 0.16.4 against a constraint system built with 0.16.3.
Keep this compatibility warning in the release review even when the proofs verify.
Timings cover witness generation, proving, native verification and application.
They exclude indexing, network delivery, on-chain execution and account closure.
Each trade can spend multiple notes, so the resulting rate measures nullifiers per second.
Validate the full service against actual peak demand before opening funded markets.

### Four-worker capacity test

The [parallel workflow](../../.github/workflows/parallel-forester.yml) runs on a manual
dispatch or a change to the test. It uses the same 2,100 synthetic entries, native
verifier and expected final root as the serial test. It never uses an operator key.

Each worker reconstructs the same ordered witnesses, proves every fourth position
and checks its own results. A separate collector checks all positions, then verifies
and applies every proof in order, compares each root with the reference tree and
checks queue rollover. Results appear in the `parallel-forester-evidence` artifact.

The [synthetic buy and sell fills](../../tools/svm/settle.py#L296) consume three
spent-note identifiers each. The 100-fill/minute target for this stage therefore
requires 300 entries per minute, or all 210 batches within 420 seconds. The clock
starts before distributing the compiled executable. It includes worker scheduling,
key downloads, proving, artifact transfer and ordered verification. Compilation is
excluded. The workflow fails on invalid proofs or missing results. Its
`average_met` field reports the timing outcome separately from functional success.

This is a bulk capacity test. The collector waits for all four workers, so its
internal first-buffer time starts after collection. A production forester would need
to submit verified batches as they become ready. This run measures neither steady
per-minute delivery nor finalized trading. The [settlement service](../../engine/host/src/service.rs)
also generates market and transfer proofs and currently handles one delivery at a
time. Test the complete trading path under load before making a trading rate claim.
The benchmark does not change the Render services or the 1,000-entry mainnet plan.

## Prepare public identities

On the operator's trusted, backed-up Linux machine with Solana CLI and OpenSSL,
review [keys.sh](keys.sh) and run it once from the repository root. This is separate
from CI and does not read or modify the deployment wallet, contact a network or spend SOL.

```bash
bash deployments/independent/keys.sh
```

The script creates a private directory at `~/.ghost-independent-mainnet`. Its four Solana
keypairs are unencrypted. Use encrypted storage. The separate secp256k1 attester file uses
a new local encryption passphrase. Back up the entire directory securely. Only the single
line of public JSON in `public.json` may be copied to the build machine. Keep all other files,
passphrases, wallets and seed phrases private. Operators with protected signers can supply
the same five public fields directly. The attester is the 64-byte x and y public coordinates
in lowercase hexadecimal, without the 04 prefix.

## Build and rehearse

Use a clean Linux x86-64 build account with Bubblewrap, Python 3.10+ and venv, Node as
pinned by the launchpad, Git, curl, OpenSSL and GNU tar. Use a fresh checkout with no wallet.
The preparation step installs dependencies in the launchpad checkout and fresh scratch.
The [workflow](../../.github/workflows/independent-pool.yml) reproduces these steps
using disposable public IDs when the second argument to `rehearse.sh` is omitted.

```bash
set -euo pipefail
export RUNNER_TEMP="$(mktemp -d)"
git clone https://github.com/helius-labs/privacy-rings.git "$RUNNER_TEMP/upstream"
git -C "$RUNNER_TEMP/upstream" checkout --detach f328bb498463527664f7bc6455f6d4f69dbdbf56
here=deployments/independent
bash "$here/prepare.sh"
bash "$here/rehearse.sh" "$RUNNER_TEMP/upstream" /path/to/public.json
# Optional read-only mainnet check and funding estimate for the smaller profile.
"$RUNNER_TEMP/venv/bin/python3" -IB "$here/mainnet.py" /path/to/public.json plan \
    "$RUNNER_TEMP" --read-mainnet
```

The optional check verifies mainnet genesis, the original deployed code and authority, and
that the new addresses are unused. It can use `GHOST_RPC_URL` for a trusted HTTPS endpoint.
Inspect `pool-out/pool.json`, `ring-out/constants.json`, both SBF files, the receipts and
`review-1000.json` under the temporary directory. The test also produces
`review-499900.json` for comparison. Only an explicit `--batch 499900` selects
that profile in the plan command.
The review plans contain unsigned instruction descriptions. Never combine both profiles.
The four tree instructions use identical data with distinct recent blockhashes. The asset
counter takes rent from the protocol signer. Registration ends inactive. The separate
activation proposal calls the pool directly and leaves authority spending disabled.

## Release boundaries

- The build stages [Apache-2.0 upstream source](https://github.com/helius-labs/privacy-rings/tree/f328bb498463527664f7bc6455f6d4f69dbdbf56)
  from a pinned Git archive. Changed files carry notices. Keep the emitted license and
  third-party notices with the build. The pool uses its own program ID, CPI authority,
  SOL vault, contact and public attester. The production attester feature slot contains the
  operator's key. Ordinary proof checks require its signature. Ring proofs require the ring
  program and proof verification. The build rejects optional attestation and public withdrawal.
- The second program retains V70's platform owner hash and both single-party verifiers.
  Confirm the platform recipient, proving material and setup provenance separately.
  The independent pool has no inherited audit or approval.
- Before a funded release, complete the independent program review, rebind the client,
  worker, prover, indexer and recovery paths, verify fresh settlement, refund and withdrawal,
  exercise forester capacity and signer recovery, and provision liquidity. The Render lab
  is still a synthetic environment. No website setting activates either pool.
- The scripts do not sign, deploy to mainnet or issue live governance instructions.
  Review real IDs, costs, instruction accounts and signer access before deployment.
  Verify both finalized loader records and byte-for-byte images before initialization.
  Verify the inactive registration and a recoverable exit path before activation.
