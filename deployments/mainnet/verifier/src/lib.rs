//! The two verifying keys of the market door and the one call the circuit tool's own exported crates make with a
//! key. Nothing else: no key is read from an account, and neither key can be exchanged without another build.
//!
//! `market.verifying_key.solana.bin` is the key of the market relation (33 public fields) and
//! `refund.verifying_key.solana.bin` the key of the refund relation (6 public fields), each byte for byte as
//! `xark export` wrote it. Both come from a setup made in parts with `xark ceremony`: what they are worth depends
//! on the phase-1 file the setup was begun from, and on who added a part to it.
#![cfg_attr(any(target_os = "solana", target_arch = "bpf"), no_std)]

/// Public fields of the market relation and of the refund relation.
pub const MARKET_FIELDS: usize = 33;
pub const REFUND_FIELDS: usize = 6;
/// How both keys were made. A program can refuse to run with a key of another kind.
pub const SETUP: &str = "single-party";
/// A proof on the wire: 256 bytes, then the public fields, 32 little-endian bytes each.
pub const PROOF_BYTES: usize = 256;

pub const MARKET_KEY: &[u8] = include_bytes!("../market.verifying_key.solana.bin");
pub const REFUND_KEY: &[u8] = include_bytes!("../refund.verifying_key.solana.bin");
// A key for N public fields is 448 bytes and N + 1 points of 64 bytes: checked when this crate is compiled.
const _: () = assert!(MARKET_KEY.len() == 448 + (MARKET_FIELDS + 1) * 64);
const _: () = assert!(REFUND_KEY.len() == 448 + (REFUND_FIELDS + 1) * 64);

/// Whether `wire` is a proof of the market relation for exactly the 33 fields that follow it. False for anything
/// else: another length, a point or a field that is not canonical, a pairing that does not hold.
///
/// Never inlined, as in an exported crate: inlined into a caller, the buffers of the pairing check can take that
/// one stack frame past the limit of 4,096 bytes.
#[inline(never)]
pub fn verify_market(wire: &[u8]) -> bool {
    wire.len() == PROOF_BYTES + MARKET_FIELDS * 32
        && xark_verifier::verify_proof_only_strict(MARKET_KEY, wire).unwrap_or(false)
}

/// Whether `wire` is a proof of the refund relation for exactly the 6 fields that follow it.
#[inline(never)]
pub fn verify_refund(wire: &[u8]) -> bool {
    wire.len() == PROOF_BYTES + REFUND_FIELDS * 32
        && xark_verifier::verify_proof_only_strict(REFUND_KEY, wire).unwrap_or(false)
}
