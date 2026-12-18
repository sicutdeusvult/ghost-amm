//! Integration tests for both GHOST verifier crates, compiled separately.
use ghost_state_verifier::*;
use xark_verifier::verify_proof_only_strict;

const CONTROL: &[u8] = include_bytes!("arithmetic-square/instruction_data.bin");
const CONTROL_KEY: &[u8] = include_bytes!("arithmetic-square/verifying_key.solana.bin");

#[test]
fn genuine_control_and_tampered_public_field() {
    assert!(verify_proof_only_strict(CONTROL_KEY, CONTROL).unwrap());
    let mut altered = CONTROL.to_vec();
    altered[PROOF_BYTES] ^= 1;
    assert!(!verify_proof_only_strict(CONTROL_KEY, &altered).unwrap());
}

fn reject_foreign(key: &[u8], fields: usize, verify: fn(&[u8]) -> bool) {
    assert_eq!(SETUP, env!("GHOST_TEST_SETUP"));
    let mut wire = vec![0; PROOF_BYTES + fields * 32];
    wire[..PROOF_BYTES].copy_from_slice(&CONTROL[..PROOF_BYTES]);
    for i in 0..fields {
        wire[PROOF_BYTES + 32 * i] = (i + 1) as u8;
    }
    // The full-size negative control must reach the pairing and return
    // Ok(false), not fail on decoding or be rejected by length alone.
    assert!(!verify_proof_only_strict(key, &wire).unwrap());
    assert!(!verify(&wire));
    assert!(!verify(&wire[..wire.len() - 1]));
    wire.push(0);
    assert!(!verify(&wire));
    wire.pop();
    wire[PROOF_BYTES..PROOF_BYTES + 32].fill(0xff);
    assert!(!verify(&wire));
}

#[test]
fn market_rejects_foreign_and_malformed() {
    assert_eq!(MARKET_FIELDS, 33);
    reject_foreign(MARKET_KEY, MARKET_FIELDS, verify_market);
}

#[test]
fn refund_rejects_foreign_and_malformed() {
    assert_eq!(REFUND_FIELDS, 6);
    reject_foreign(REFUND_KEY, REFUND_FIELDS, verify_refund);
}
