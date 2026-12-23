# GHOST and Privacy Rings in LiteSVM

**23 December 2026.** [The pool upgrade](SPP_V11.md) replaced all four
Ghost keys. The current v2 catalog matched one. The ring remains inactive.
The earlier results below apply to the historical releases.

[The rehearsal](../tools/svm/rehearse.py) runs the deployed GHOST program bytes and the pinned Helius shielded pool in a fresh, in-memory Solana VM. It exercises signed transactions with public test identities. No wallet, RPC connection or background prover is used during execution.

**Scope** — The VM reaches order-note creation and a SOL withdrawal. The synthetic market stays unopened at version zero. The test does not execute an AMM fill, verify a GHOST transition proof or refund an expired order. Canceling a payload stage returns storage rent only. Mainnet activation, independent review and the [historical validator requirements](SETTLEMENT_INPUTS.md) remain separate.

## Run the reference scenario

Use an isolated Linux x86-64 environment with Python 3.12. The setup commands below fetch hash-locked dependencies, read the finalized mainnet program and download the [Helius pool release](https://github.com/helius-labs/privacy-rings/releases/tag/shielded-pool-v1.0.0). Run them at the repository root with a fresh sibling directory. The [deployment checker](../tools/check_mainnet.py) refuses a changed deployment or authority. Keep downloaded binaries outside Git.

```bash
set -eu
work=$(mktemp -d ../ghost-svm.XXXXXXXX)
python3 -m venv "$work/venv"
py="$work/venv/bin/python"
"$py" -m pip install --only-binary=:all: --require-hashes -r tools/svm/requirements.txt
"$py" -B tools/check_mainnet.py --dump "$work/mainnet.so"
curl -fsSL --proto '=https' --proto-redir '=https' \
  https://github.com/helius-labs/privacy-rings/releases/download/shielded-pool-v1.0.0/shielded_pool_program.so \
  -o "$work/spp.so"
```

With those files available, the following command is entirely local. The harness verifies both ELFs and the combined fixture hash before loading a program. It exits nonzero on any failed check.

```bash
"$py" -B tools/svm/rehearse.py \
  --ghost "$work/mainnet.so" --pool "$work/spp.so" \
  --orders tools/svm/fixtures/orders.json --roots tools/svm/fixtures/roots.json
```

If you already [restored the prover inputs](SPR_RESTORE.md), pass `--pool ../prover-010/spp.so` to reuse that image. Omitting both fixture flags runs only setup, ring, market and staging checks. It explicitly reports the skipped order tests.

| Input | SHA-256 |
| --- | --- |
| GHOST, 94,840 bytes | `a4f1387c6364806454d7d2c6eb2044e10693f0e4c4beafa50c830481f162beee` |
| Helius pool, 634,120 bytes | `dc68dd2793403f3aa23102cfbaba580eb612def73c05685a7ef99787d08030a2` |
| Unsigned orders JSON concatenated with roots JSON, exact file bytes | `94cbe5a96452b414d87327db332d7c09539a7318896ba75bece6ab346090925b` |

## What the VM verifies

The synthetic genesis supplies a permissioned SPR 0.10.0 protocol config and rent on the SOL custody and CPI authority accounts. LiteSVM supplies its built-in system and SPL programs. Fixed, publicly known 32-byte seeds contain the repeated bytes 43 through 46 for the local payer, mint, governance and token account respectively. A separate public test service fixture uses repeated byte 47 to exercise recovery. Never fund these identities.

GHOST registers its ring through a cross-program invocation. The pool creates an inactive account with zero ring authority. A non-governance signer receives error 7003. Four real pool instructions initialize the tree at index zero. The system and token programs create a six-decimal mint and issue one billion tokens. GHOST rejects a 250 bps fee, creates the unopened market at 300 bps, revokes mint authority and rejects a duplicate. Placeholder opening commitments cannot demonstrate a valid opening. Pool governance creates the SPL registry and vault for asset ID 2.

The first deposit fails with 7059 before local governance activates the ring. The authority rail stays disabled. The VM starts at slot 80. The five steps below run at slots 81 through 85, before both orders expire. The harness checks the current root and its history entry against the expected root, the number of leaves, the root cursor, both SPL balances, SOL custody and the synthetic user's SOL balance after fees at every step.

| Fixture step | Root index | Leaves | Change in public custody |
| --- | ---: | ---: | --- |
| Deposit SOL | 1 | 1 | +1,000,000,000 lamports |
| Create buy order note | 2 | 3 | None |
| Withdraw SOL from change | 3 | 4 | −200,000,000 lamports |
| Deposit SPL | 4 | 5 | +5,000,000,000,000 base units |
| Create sell order note | 5 | 7 | None |

The synthetic order terms can be checked separately with the test service fixture. The VM checks the public commitments and the pool proofs. Observing an order commitment cannot establish that the order was filled.

For each of the three spend instructions, a one-bit mutation in the proof must fail with 7008. The original must then pass. Resubmitting it with a fresh blockhash must fail with 7043, indicating a queued nullifier. The test compares every writable instruction account after rejection and accounts separately for the payer's transaction fee. It also checks stage writes at the wrong offset and past expiry, then verifies exact rent recovery for both an incomplete and a complete stage.

A second empty VM repeats registration and tree creation. A version 1 transaction containing a deposit, order and duplicate order must fail at the third instruction and roll back all writes. A two-instruction transaction then succeeds atomically. Its final root matches the separate deposit and order path. Both appends share a slot, so the final root occupies history entry 1. This demonstrates local version 1 execution only. Cluster support and wallet signing remain untested.

## Regenerated synthetic fixtures

Use `--custom-fixture` only with a newly generated, local synthetic pair. It removes the reference JSON digest requirement while retaining both ELF checks, instruction restrictions, expected state transitions, root comparisons and negative checks. The output identifies this mode. A regenerated fixture is separate evidence from the reference run.

The orders file holds exactly five JSON objects in the sequence above. Each carries `programId`, base64 `data` and an `accounts` array of `pubkey`, `isSigner` and `isWritable` fields. The only signer is the synthetic payer. Each instruction calls the GHOST program with selector 2 or 3 and the appropriate SPR tag. The roots file is a JSON array of five lowercase 64-digit hexadecimal strings in tree account byte order. The harness reads the UTXO tree at offset 72, its root at 80 and its history cursor at 112, following the [SPR 0.10.0 tree layout](https://github.com/helius-labs/privacy-rings/blob/c16997e04f804cc7fe09e69529b062788cd89dcc/program-libs/tree/src/smt.rs).

## Check the same orders in Rust

On 18 December 2026 both the published fixture and a newly generated set passed **27 accepted transactions and 14 expected rejections** across two VMs. The supplementary Rust checks below use the same orders. Start with Rust 1.98.1 and the [locked host dependencies](HOST_TESTS.md). Populate the Cargo cache before going offline.

```bash
sha256sum --check docs/review.sha256
cargo fetch --locked --manifest-path engine/host/Cargo.toml
python3 -B tools/svm/check_handoff.py
```

[The runner](../tools/svm/check_handoff.py) checks the reference digests before running either test. For a separate local experiment, pass `--fixtures /absolute/path/to/fixture` with all three regenerated files and use the same JSON files with the VM's `--custom-fixture` flag. Never supply wallet exports, witnesses or user data.

1. [The Rust verifier](../engine/host/tests/sdk_proofs.rs) checks the buy, withdrawal and sell proofs against the pinned SPR verification key. It checks canonical serialization, the compressed points, commitment, private transaction hash, output counts and the SOL withdrawal amount. Each modified proof and modified statement must fail. The VM separately verifies each spend against the actual tree.
2. [The order reader](../tools/svm/handoff.rs) matches the three instruction bodies byte for byte, rebuilds all five roots and checks the seven leaves and three spent nullifiers. The host normally uses the synthetic program address `[84; 32]`. The runner checks the source digest, copies the host into a temporary directory, removes the service entry points and substitutes the VM program address for this integration test only. The scanner can identify both orders with test identity 47 and maker 43. The wrong maker fails.
3. Two independent copies of that history test mutually exclusive outcomes. The first builds maker refunds at slot 9,002, one slot after expiry, and recovers both original inputs with matching nullifiers. The second appends two **assumed** reserve commitments for a graduated 300 bps market. It checks the limits, state transitions, recipient notes and conservation of both assets.

| Synthetic order | Refund after expiry | Fill before expiry in the assumed pool |
| --- | ---: | ---: |
| Buy | 400,000,000 lamports | 919,780,527,989 token base units at slot 100 |
| Sell | 3,000,000,000,000 token base units | 1,215,563,768 lamports at slot 140 |

The default Rust run checks the three supplied proofs and computes both outcomes without generating new proofs. For proof generation follow the [seeded setup and joint test instructions](PROOF_CHECKS.md#run-both-proof-systems-together) with the pinned SPR inputs and installed launchpad dependencies. Run `bash tools/check-settlement.sh "$(realpath ../prover-010)" --with-ghost`. The two outcomes add four SPR proofs and four seeded GHOST proofs to the existing joint test. In the reference run all eight verified. Each modified proof failed, as did each modified SPR public input. The pinned prover logged a gnark version warning when loading the saved objects. The GHOST keys are intentionally insecure.

Neither outcome was submitted to LiteSVM. The unopened version-zero market uses placeholder creation commitments. The offline reserve assumptions cannot demonstrate that those commitments opened or that the deployed verifier would accept a fill or refund.

### Public proof file

`proofs.bin` has SHA-256 `46d3bfa66943537218af0443e3183f539bc27022bf218d3a2ff6110c1032f1e5`. It contains three consecutive frames in spend order. Each has a 32-byte statement hash, 32-byte private transaction hash, uncompressed big-endian proof points (negated A, B and C of 64, 128 and 64 bytes), a 64-byte commitment and 64-byte commitment proof of knowledge, then a little-endian unsigned 16-bit length and that many bytes of GHOST instruction data. These are synthetic public proof and transaction fields. The [serialization vectors](../tools/sdk-vectors.md) are a separate test using placeholder proof bytes.
