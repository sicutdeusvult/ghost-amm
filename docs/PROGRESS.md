# Ghost AMM · 18 December 2026

[Open the terminal](https://privacycash.fun/ghost-amm) · [Run the local checks](LOCAL_SETTLEMENT.md) · [Review the evidence](AUDIT_SCOPE.md)

**What can I try?** Open **Local simulator** and choose a fee tier. Buy enough to complete the
bonding curve, then sell some tokens into the pool. Switch between price and valuation, inspect
the volume of each fill and reset to start again. The ECHO chart uses local inputs and simulated
trades. It requires no wallet and sends no transactions.

**Can I trade privately on mainnet?** No. The program is deployed and registered. Ring activation is
pending, the website has no connected settlement service and the market list is empty. The site
keeps launches and orders closed pending independent review.

[![Desktop terminal with local ECHO fills and mainnet activation status](pictures/terminal/echo.png)](https://privacycash.fun/ghost-amm)

## From a buy to a refund

A buyer commits to an order with a price limit, a final slot and a payment address. The settlement
service can read the order. The public sees a rounded market view. A direct SOL deposit exposes the
source and amount. See [the trust model](TRUST.md) before treating an order as private.

A valid fill can spend the order through its final slot. Once that slot passes, an unfilled order
can instead return the entire input asset to the committed address. A buy returns SOL and a sell
returns tokens. The [3% example](LOCAL_SETTLEMENT.md) follows 101.25 simulated SOL through
graduation, a sale, a second buy and an expired order. The refund is **3.632094902 SOL**.

| What we ran | What it establishes |
| --- | --- |
| [Client and accounting](../launchpad/ops/engine-lifecycle.ts) | Four unsigned messages and eight simulated receipts per run. A separate [integer checker](../tools/check_lifecycle.py) reconciled the 2%, 3% and 4% scenarios. |
| [Rust host](HOST_TESTS.md) | 16 tests passed. Native constraints checked 18 market transitions and both kinds of expired orders. |
| [Service restart](../launchpad/ops/engine-local-service.ts) | The TypeScript client reached all seven routes on a real local process. It recovered a registered address after a torn write and refused a damaged initial record. The RPC fixture served an empty ledger. |
| [SPR proofs](AUDIT_SCOPE.md#isolated-pool-proofs) | Eight proofs verified across four pool circuits. Sixteen checks rejected changes to proofs or public inputs. The pinned prover logged a gnark version warning. |
| [Joint proof run](PROOF_CHECKS.md#run-both-proof-systems-together) | The same synthetic transactions passed eight SPR and six GHOST checks, including a full refund. Both exported GHOST keys matched the repository’s deliberately insecure test keys. No production key was used. |
| [Verifier controls](PROOF_CHECKS.md) | Six Rust and nine Node checks passed using a public arithmetic control and invalid GHOST inputs. The test and deployed keys differ. |
| [Launchpad snapshot](../launchpad) | 1,359 tests passed and 135 were skipped. This snapshot uses the TypeScript 0.9.0-alpha SDK. The service uses Rust SDK 0.10.0. Wallet compatibility testing for the upgrade remains separate. |

The tests use disposable data. They do not prove that the two proof systems settled a transaction
together. The earlier [V68A and V70 validator results](STATUS.md) are historical operator reports.

## What is on Solana

The [mainnet build](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50300834999) passed.
The [read-only preflight](../launchpad/ops/engine-preflight.ts) checked the following at finalized
slot **483,013,452**. Read again before relying on any status.

| Field | Observation |
| --- | --- |
| Program | [DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp](https://explorer.solana.com/address/DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp) |
| Deployed | Slot 477,906,333 · 94,840 bytes |
| Full file SHA-256 | `a4f1387c6364806454d7d2c6eb2044e10693f0e4c4beafa50c830481f162beee` |
| Ring | [FpgJWBu2xjZSFKgTU3hSE6Wjt3HFjNuLbULo6KV3f8AJ](https://explorer.solana.com/address/FpgJWBu2xjZSFKgTU3hSE6Wjt3HFjNuLbULo6KV3f8AJ) · awaiting governance activation |
| Upgrade control | A single wallet can replace the program. See [deployment details](../deployments/mainnet/README.md). |

## Elsewhere on privacycash.fun

The [public market view](https://privacycash.fun/token?mint=GKg5RfhuCVprXSyESwpNznuzrWD5mCmjeg1eb1LejyZP)
charts a sample of finalized Meteora swaps, with time ranges, volume, a trades table and public
holder analytics. The sample is partial. Largest token accounts can include pools or custodians.
These views do not reveal private Ghost balances or fills.

[![Meteora PRV and SOL tick chart on the public market page](pictures/terminal/public-swaps.png)](https://privacycash.fun/token?mint=GKg5RfhuCVprXSyESwpNznuzrWD5mCmjeg1eb1LejyZP)

| [Ghost on mobile](https://privacycash.fun/ghost-amm) | [Portfolio](https://privacycash.fun/portfolio) |
| --- | --- |
| <img src="pictures/terminal/mobile.png" width="300" alt="Mobile Ghost simulator and activation status"> | <img src="pictures/terminal/portfolio.png" width="300" alt="Portfolio with no wallet selected"> |

The portfolio separates public balances from the rings view. Unrealized P&amp;L requires a cost basis.
The gallery shows the website on December 18. The launchpad directory preserves a separate test snapshot.

## Before the first private market

1. Recover the [original validator inputs](SETTLEMENT_INPUTS.md) or establish and independently review a new baseline. Run the exact client and service together with both proofs and a ledger reconciliation.
2. Finish SDK compatibility work, especially incomplete history, wallet recovery and prevention of duplicate spends. Review proof setup and upgrade control independently.
3. Validate a durable, isolated service, its signer, indexer, prover and restart policy. Recheck governance activation and all [release criteria](AUDIT_SCOPE.md) before any capped pilot.

[Mainnet build and IDL changes](https://github.com/sicutdeusvult/ghost-amm/pull/1) · [Read-only preflight and rehearsal](https://github.com/sicutdeusvult/ghost-amm/pull/2) · [Report a concern privately](../SECURITY.md)
