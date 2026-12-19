# GHOST settlement review packet

**Decision on 19 December 2026 — hold funded launches and orders.** This is a review plan. Independent reviewers have yet to certify the implementation or reproduce a complete settlement run with the intended production components.

The review covers private GHOST markets on Solana Privacy Rings. The older public market program and Meteora pools have separate settlement paths. Record the exact candidate commit for each run.

## What the public evidence establishes

- **Operator report.** [The December 10 status report](STATUS.md) describes separate successful runs on the operator's local validator. V68A exercised the engine. V70 used the earlier V62A engine for the launchpad. Request the original run manifests and independently reproduce the combined release.
- **Program reproduction.** The [mainnet build workflow](../.github/workflows/ring.yml) succeeded on 14 December in GitHub Actions run `49277771337` at commit `1519d1617fc7c78f9211bcdf1167227a790867dd`. The [release source](../deployments/mainnet/program/src/lib.rs) reconstructs the executable deployed in slot 477906333. The build compares the full 94,840-byte digest. Keep that digest distinct from the Solana Verify hash after trimming trailing zero bytes.
- **Two key sets.** The [mainnet verifier](../deployments/mainnet/verifier/src/lib.rs) consumes the market and refund verification keys recovered from the pinned executable. The [reconstruction tool](../tools/rebuild_mainnet.py) pins each key's digest. The operator describes a single-party setup. A byte match cannot demonstrate the setup history or destruction of secret randomness. The [test verifier](../engine/verifier/src/lib.rs) uses different, seeded keys. Its proof results apply only to the local fixtures.

## Validator evidence and limitations

Read the [Agave record](AGAVE_REHEARSAL.md) and [58 synthetic receipts](evidence/agave-50332272511.json). Verify the [pool image](POOL_RELEASE.md) separately from the historical gate. The three ledgers demonstrate order placement, a SOL withdrawal, rollback and market creation with the deployed programs. No opening, fill, fee claim or refund was accepted on those ledgers. Require the [operator file checks](RELEASE_INPUTS.md), an independently verified setup and one uninterrupted market lifecycle with the exact service before release.

The [19 December baseline](WORKER_REHEARSAL.md) covered a confirmed buy,
restart, sell, both claims, two partial withdrawals and a full refund.
The [second operator run](INTERRUPTION.md) also interrupted the sell between
submission and confirmation. Each run finalized 25 synthetic transactions.
The [second summary](evidence/worker-6b5be48.json) reports recovery of the
original sell, a match to the stored intent and zero restart submissions.
Neither summary contains transaction receipts. Reproduce both cases with
independently collected ledger evidence on the proposed release.

The [public sender test](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50471535193/job/155733505083)
also withheld a separate deposit until blockhash expiry. Review that case
separately from a V70 fill that never lands, which still needs testing.
Review [the three gnark warnings](GNARK.md) before selecting a prover.

## Order verification added on 18 December

Repeat the [two-provider governance check](GOVERNANCE.md), compare the [seven wire vectors](../tools/sdk-vectors.md) and replay the [pinned orders in LiteSVM](SVM_REHEARSAL.md). Retain the five tree roots, custody changes, rejection codes and atomic rollback result. Run the Rust verifier and scanner on the same three files. The supplementary test substitutes the deployed address in a disposable copy of the test host. Inspect that change and the assumed reserves before evaluating results.

Treat the two fills and two refunds as mutually exclusive offline scenarios. The temporary host, public synthetic identities, local governance and seeded GHOST keys cannot authorize production. Require actual opening commitments, an uninterrupted validator history, independent setup evidence, and client and service recovery from that history before approving a release.

## What reviewers need

| Boundary | Evidence to collect |
|---|---|
| Deployed code | Start with the [deployment record](../deployments/mainnet/README.md). Independently read finalized program data, loader, executable digest, upgrade authority, pool configuration, ring address, activation, pause and authority permissions. Record genesis hash and slot. Recheck before enabling any new orders. |
| Reproducible build | Rebuild the release from the public [constants](../deployments/mainnet/constants.json), [SDK patch](../deployments/mainnet/spr-hasher.diff), locked dependencies and mainnet verifier. Compare the resulting bytes with the executable at the agreed slot using [the read-only checker](../tools/check_mainnet.py). Keep the [local test program and service](../engine/README.md) isolated from any production signer. |
| Proof systems | Review both GHOST relations, their setup transcripts, the deployed verifier, the shielded pool's program and the matching pool circuits and keys. Bind each prover and indexer to its intended deployment. Record who can see order and note data. |
| Settlement process | Identify the exact service binary, configuration, node, durable store, recovery procedure, access controls and signer custody. [The HTTP listener](../engine/host/src/door.rs) assumes a trusted caller. Verify network isolation and restrict control and status operations to the operator. |
| Client | Pin the actual client, SDK lockfile and relay revision. Compare [launch instructions](../launchpad/shared/src/ghost-engine/instructions.ts), [order terms](../launchpad/shared/src/ghost-engine/order.ts) and [payment discovery](../launchpad/shared/src/ghost-engine/fate.ts) with the signed transaction and confirmed notes. Verify each supported browser and wallet path. |

## Reproduction order

1. Follow [the source and ledger checks](VERIFY.md). Report the count of verified source files and the two seeded verifier files outside those digest pins. Keep the seeded keys and synthetic wallets confined to the local test environment.
2. Run the [host tests](HOST_TESTS.md) and then the [isolated pool proofs](#isolated-pool-proofs). Retain tool versions, exit status, test names, warnings and skipped cases. The default host suites skip the pool proof tests.
3. Reconstruct the sealed inputs described in [the gate prerequisites](VERIFY.md#the-chain-and-what-is-missing-from-it-here). V45 FIX1, V46B1 and V46B2 are missing from the published sequence. Refuse unverified replacements. Run [V68A](../gates/engine/ghost-atomic-cpi-v68a-ledger-by-names.sh) on a loopback validator with the pinned pool, real local prover and synthetic balances. Keep the [signed service test](../engine/host/tests/signed_service.rs) results and [separate ledger reconciliation](../engine/check.py) together.
4. Reproduce [V70](../gates/launchpad/ghost-launchpad-v70-a-launchpads-shape.sh) against its original V62A engine. Then run the proposed client and service together against V68A or the exact successor proposed for release. V70 alone leaves this integration untested. Use a fresh ledger for each run and label any simulated proof or response.

## Isolated pool proofs

The [opt-in Rust tests](../engine/host/tests/offline_pool.rs) use the [host transaction builders](../engine/host/src/core.rs), synthetic notes and the SPR 0.10.0 prover. On 18 December 2026 both tests passed in 34.51 seconds on a local test host with lazy key loading. The SDK verified eight Groth16 proofs against its pinned verification keys and locally computed public inputs. For every proof it rejected a changed public input and a damaged proof, 16 negative checks in all.

| Circuit | Proofs | Synthetic scenario |
|---|---:|---|
| `transfer_ring_1_2` | 1 | Recover a maker's full expired buy order refund. |
| `transfer_ring_2_4` | 3 | Open a 300 basis point market and collect creator and platform fees after trading. |
| `transfer_eddsa_ring_1_2` | 2 | Place a shielded buy and use the recovered token payout to place a sell. |
| `transfer_ring_3_4` | 2 | Graduate the market with change due to the buyer, then fill the sell. |

After [preparing the host build](HOST_TESTS.md), [check the six file hashes and start the loopback prover](SPR_RESTORE.md#run-a-loopback-check). Keep the prover running for the following command from the repository root. Stop it afterwards. The settings reuse the host build cache.

```bash
export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$PWD/engine/host/target/host-check}"
export CARGO_PROFILE_RELEASE_OPT_LEVEL=0 CARGO_PROFILE_RELEASE_DEBUG=0
export CARGO_PROFILE_RELEASE_STRIP=debuginfo CARGO_INCREMENTAL=0
cargo test --manifest-path engine/host/Cargo.toml --release --frozen \
  --test offline_pool -- --ignored --test-threads=1 --nocapture
```

Keep the gnark compatibility warning in the evidence. The 0.16.4 binary reported constraint objects from 0.16.3 on all three signer circuits. The tests evaluate GHOST market and refund constraints natively. They leave GHOST application proofs, instruction submission and on-chain verification untested. The fixture tracks spent notes in memory with a synthetic tree and an empty nullifier tree. It cannot establish replay protection on a ledger. No Solana transaction was signed or broadcast.

## Matched pool and application proofs

The [joint run](PROOF_CHECKS.md#run-both-proof-systems-together) also passed on December 18. The two
anonymous order placements use only SPR proofs. For opening, buy and sell fills, both fee claims and
the expired buy refund, the test linked each SPR transfer to the GHOST witness by its private
transaction hash. It verified all eight SPR proofs and six seeded GHOST proofs in 33.83 seconds,
including 22 rejection checks. This timing excludes setup and build time. It is not a throughput estimate.
The GHOST test setup is publicly reproducible and insecure. No mainnet proving keys were involved.

Read the [file digest manifest](review.sha256) from a commit you trust. Run
`sha256sum --check docs/review.sha256` at the repository root to check the selected files.
The manifest covers the engine, deployment source and verifier, client transaction modules, lockfiles
and settlement checks. It is separate from the gate's historical pins and supplies no independent signature.

## Invariants and acceptance evidence

Compare the [test program](../engine/program/src/lib.rs) to the [release source](../deployments/mainnet/program/src/lib.rs). Review the [market relation](../engine/circuit/src/lib.rs), [refund relation](../engine/refund/src/lib.rs) and [integer pricing rules](../launchpad/shared/src/ghost-engine/profile.ts) separately. Recompute the expected amounts independently of the component under test.

| Invariant | Required evidence from the isolated run |
|---|---|
| Creation and opening | Reconcile the three [launch transactions](../launchpad/shared/src/ghost-engine/flows.ts). Verify mint, supply, asset number, fee tier, market address, recipients, both creation notes and initial reserve commitments. Interrupt after each confirmed step and demonstrate recovery without a duplicate mint or deposit. |
| Authorized movement | Bind the GHOST proof and pool proof to the same transaction, ring, market and valid slot interval. Include acceptance and refusal receipts. A refused operation leaves both reserves, order status and fee liabilities unchanged. |
| Buy and sell | Exercise both directions before and after graduation at 200, 300 and 400 basis points. Reconcile input, output, change and price limit in base units. Distinguish the rounded public quote from the executed price. |
| Graduation and fees | Check the boundary just below, at and above 88,576,623,265 net quote lamports. Confirm a single transition to the pool and return all excess. Round fees up and the creator's 30% share down. Reconcile the platform remainder and both claims, including repeat requests. |
| Expiry and refund | At the last permitted slot a valid fill remains possible and a refund must fail. Starting one slot later only a refund may spend an unfilled order. Verify the entire original amount, asset and committed recipient, unchanged reserves and exactly one spend. Account for network and proof-related costs separately. |
| Ownership and privacy | Recover receipts from the intended wallet and verify balances against the ledger. Exercise the [token restrictions](notes/engine/TOKENS-STAY-IN.md) and permitted lamport exits. Document what the service, prover, node and public each learn, including the public source and amount of a direct SOL deposit. |

## Recovery drills

- **Service unavailable.** Stop settlement after a funded test order. Preserve the maker's recovery data, wait for expiry, then demonstrate the [maker's refund](notes/engine/REFUNDS.md) using the necessary proofs without the market key. Restore the service and verify that a second refund cannot spend the note. Repeat with the service refund first. A slot passing makes a refund eligible. Someone still needs to submit it.
- **Uncertain delivery.** Interrupt the [service](../engine/host/src/service.rs) after submission and before confirmation. Reconcile the signature, market state, spent notes and payout before retrying. Show that one writer alone can resume. Restore the durable record, registered addresses and claims from an encrypted backup on a clean host. Confirm that the same reserves and fee liabilities are recovered.
- **Ledger disagreement.** Compare full-block ingestion against [reading by transaction names](notes/engine/LEDGER-BY-NAMES.md). Record the last matching tree, rewind, exit code 4, supervised restart and block replay. Cover a delayed transaction with no leaf outside the 100-slot reread window and across restart. Require an independent full reconciliation or halt if the two histories disagree.
- **Loss of dependencies.** Exercise unavailable RPC, indexer and prover, stale data and a stopped writer. Verify that new orders stop, outstanding obligations remain visible, and recovery resumes after restoration. Test recovery of the operator's key under the approved custody process using synthetic credentials. A permanently lost pool key can strand fees and halt trading.

## Release decision

Keep the hold in place while any required evidence is missing, a material finding remains unresolved, or a component differs from the reviewed build. The [published trust assumptions](TRUST.md) include a single upgrade wallet, a single setup contributor for each relation and operator discretion over ordering. Require independently verified multi-party setups, governed upgrade control and explicit disclosure of operator visibility and sequencing. Rebuild and recheck all affected identities after a key or code change.

The reviewer should record independence, scope, exclusions, commit IDs, artifact digests, environments, commands, results, unresolved findings, remediation owners and retest decisions. The release owner should separately record authorization for a bounded pilot, its loss limit, monitoring, stop conditions and tested recovery route. Ring activation alone grants no release approval.

Publish only sanitized results. Keep credentials, wallets, recovery data, raw journals, order terms, proving material and private endpoints outside the repository. Follow [SECURITY.md](../SECURITY.md) for private disclosure.
