# Run the Ghost AMM settlement checks

The [Agave rehearsal](AGAVE_REHEARSAL.md) now covers creation, funding, order notes, rollback and withdrawal against the deployed program pair. The earlier experiments below remain separate.

The client exercise, native engine and pool proofs are separate experiments. A complete validator test
still has to bind both proofs to the same transaction and reconcile the resulting ledger.
No funded wallet, validator, public RPC or live order is needed here.

## 1. Follow an order on a laptop

Use Node.js 22.13 or later and Python 3.11 or later. Run from the repository root in a fresh checkout.

```bash
npm ci --prefix launchpad
(cd launchpad && npm run --silent engine:lifecycle -- 300)
(cd launchpad && npm run --silent engine:lifecycle -- 300) | python3 -B tools/check_lifecycle.py
python3 -B tools/test_lifecycle.py
```

Choose 200, 300 or 400 basis points. The [TypeScript client](../launchpad/ops/engine-lifecycle.ts)
generates new disposable keys and four unsigned messages. It reads eight simulated receipts, recovers
the seller's SOL, spends the proceeds and recovers a lapsed buy. The exit check stops at proof inputs.
The [Python checker](../tools/check_lifecycle.py) independently reconstructs amounts, limits, slot
boundaries, remaining reserves and the fee split from the report. It rejects altered reports.

The 300 bps example starts with 101.25 SOL of simulated public funding, excluding network costs, rent
and the one-lamport deposit. The fee ledgers are still outstanding in this example.

| Where the simulated SOL ends up | SOL |
| --- | ---: |
| Pool quote reserve | 84.610899850 |
| Change at graduation | 9.933893541 |
| Refund to the maker | 3.632094902 |
| Creator fees | 0.921933511 |
| Platform fees | 2.151178196 |
| **Total** | **101.250000000** |

This uses the repository's pinned TypeScript SDK 0.9.0-alpha. The Rust host uses SPR 0.10.0.
These tests cannot establish compatibility of a new wallet SDK with live settlement.

## 2. Build the service and run the pool prover locally

Use a private Linux x86-64 test machine with Rust 1.98.1, a native compiler and linker, Bash, curl,
Node.js, npm and Python as above. Leave IPv4 loopback ports 3001 and 9998 free. Use a fresh clone
and an empty sibling folder for the Helius artifacts. These preparation steps need downloads.

```bash
rustup toolchain install 1.98.1 --profile minimal
npm ci --prefix launchpad
cargo +1.98.1 fetch --locked --manifest-path engine/host/Cargo.toml
cargo +1.98.1 fetch --locked --manifest-path engine/program/Cargo.toml
cargo +1.98.1 fetch --locked --manifest-path deployments/mainnet/program/Cargo.toml
python3 -B tools/restore_spr.py --fetch ../prover-010
```

Run the [combined check](../tools/check-settlement.sh) without external network access after preparation.

```bash
bash tools/check-settlement.sh "$(realpath ../prover-010)"
```

The runner checks the source pins, file lengths and hashes, then builds a low-optimization test service.
It starts the historical prover on loopback with automatic downloads disabled and stops it on exit.
The independent inventory always reports `release: BLOCKED`, even when all local inputs match.

| Stage | What to look for |
| --- | --- |
| [Client model](../launchpad/tests/engine-lifecycle.test.ts) | All three fee tiers reconcile. A fill can use the order's final slot. A refund must wait for the following slot. |
| [Native host](HOST_TESTS.md) | 10 scripted node tests, four service tests and two refund tests. Eighteen market transitions cover opening, fills, graduation, change and both fee claims. |
| [Verifier controls](PROOF_CHECKS.md) | Two Rust verifier crates and a separate Node verifier accept the upstream arithmetic example with its own key and reject substitutions under the GHOST keys. |
| [Service process](../launchpad/ops/engine-local-service.ts) | The compiled service and TypeScript client exercise all seven routes on a scripted empty ledger. A duplicate registration is idempotent. A partial write is discarded on restart and a corrupt first record stops startup. |
| [Pool proof checks](AUDIT_SCOPE.md#isolated-pool-proofs) | Eight successful verifications across four circuits. Altering the public input or proof must fail in each case. The in-memory tree has no validator nullifier queue. |

The process test gives the service a new temporary directory and identity. The RPC fixture accepts only
`getSlot`, `getAccountInfo` and `getSignaturesForAddress`. A missing market must return no quote,
opening or fee claim. The worker must stay idle. Keep the HTTP ports private. The service assumes a
trusted caller. Never expose the control routes to a browser.

Record the gnark 0.16.4 / 0.16.3 warning from the [restored prover](SPR_RESTORE.md).
For the combined proof run, [prepare the seeded test circuits](PROOF_CHECKS.md#run-both-proof-systems-together) and use `--with-ghost`. The [input inventory](SETTLEMENT_INPUTS.md)
and [audit packet](AUDIT_SCOPE.md) describe what remains for a complete validator run.
