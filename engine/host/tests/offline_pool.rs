//! Prove and verify synthetic SPR pool transactions on both ring rails.
//! GHOST relations run natively. No application proofs, ledger, RPC or Solana
//! signatures. Start the pinned SPR 0.10.0 loopback prover with the four keys
//! in docs/SETTLEMENT_INPUTS.md. Run from engine/host with
//! cargo test --release --frozen --test offline_pool -- --ignored --test-threads=1
#![allow(dead_code, unused_imports)]
include!("../src/core.rs");

include!("support/pool.rs");

#[test]
#[ignore = "requires the pinned SPR 0.10.0 prover on 127.0.0.1:3001"]
fn expired_order_pool_proof() {
    refund_flow(|_, _| {});
}

#[test]
#[ignore = "requires the pinned SPR 0.10.0 prover on 127.0.0.1:3001"]
fn market_pool_proofs() {
    market_flow(|_, _| {});
}
