//! V49A refund relation: the way out of a market that needs nobody's key. Test keys only; never deploy.
//!
//! An order is a note of the shielded pool that belongs to a market's address and commits, in its ring data, to its
//! terms and to the shielded address to pay. The market relation (circuit/src/lib.rs) fills it. If nobody fills it
//! by its last slot, this relation pays it back: the whole note, in the asset it holds, to the address the order
//! names, and to nobody else. Whoever knows what the order commits to can prove it: its maker always does. No pool
//! key, no state of the market and no reserve note is involved, so a refund does not depend on whoever runs the
//! market, and it cannot touch a reserve: a reserve note carries no ring data, and an order's ring data is a hash.
//!
//! 6 public fields:
//!   pool                 = the market's address (2 limbs)
//!   ring                 = the ring program id as every note of the ring carries it
//!   not_before           = the first slot this refund may land in; the order's last slot is before it
//!   private_tx_hash      = the private hash of the shielded pool transaction: one note spent, one note made
//!   result               = the blinding of the note paid, sealed with the blinding of the order note
//! A program must hold the pool address against the address it signs for, the ring against its own id, not_before
//! against the clock, and the private transaction hash against the shielded pool transaction it lets that address
//! sign.
use xark::{circuit, Field, Private, Public, require_eq};
use spr_circuit::{poseidon, require};
use spr_circuit::protocol::Utxo;

/// "GHOSTORD": the tag of an order's commitment, the one the market relation fills.
pub const ORDER_DOMAIN:u64=0x47484f53544f5244;
/// "GHOSTMKR": the pad of what is paid, the one the market relation seals a fill with.
pub const RESULT_DOMAIN:u64=0x47484f53544d4b52;

fn f(x:u64)->Field { Field::from(x) }
// Range checks. Run natively (a client, a test), a value out of range is reported at the line that states the
// bound, and never with the value: it may be private. The circuit build does not contain that report.
#[cfg(not(xark))]
#[track_caller]
fn fits(x:Field,bits:usize) { assert!(spr_circuit::to_bytes(&x)[..32-bits/8].iter().all(|b|*b==0),"range check failed (the circuit rejects these values)"); }
#[cfg_attr(not(xark),track_caller)]
fn r64(x:Field) {
    #[cfg(not(xark))]
    fits(x,64);
    require_eq(Field::from_bits::<64>(x.to_bits::<64>()),x);
}
#[cfg_attr(not(xark),track_caller)]
fn r128(x:Field) {
    #[cfg(not(xark))]
    fits(x,128);
    require_eq(Field::from_bits::<128>(x.to_bits::<128>()),x);
}
fn key_limbs(bytes:&[u8;32])->[Field;2] {
    let mut out=[f(0);2];
    for i in 0..16 { out[0]=out[0]*f(256)+Field::from(bytes[15-i]);out[1]=out[1]*f(256)+Field::from(bytes[31-i]); }
    out
}

// order = [side, limit, last slot, nonce, owner hash of the address to pay, hash of its viewing key]. This relation
// reads the last slot and the address. It asks nothing of the side, the limit or the nonce, so that no order a
// maker can write is left without a way back, as long as its last slot is a slot.
#[circuit]
pub fn order_refund(
    pool:Public<[Field;2]>, ring:Public<Field>, not_before:Public<Field>, private_tx_hash:Public<Field>, result:Public<Field>,
    order:Private<[Field;6]>, spent:Private<Utxo>, paid:Private<Utxo>, private_blinding:Private<Field>
) {
    let z=f(0);
    r128(pool[0]);r128(pool[1]);
    // The notes are notes of a ring, and the private hash is blinded.
    require(ring!=z);
    require(private_blinding!=z);
    // The note spent is one of this market's: its address owns it with the public nullifier key Poseidon(0) of the
    // pinned SDK, so only the program address can let it be spent.
    let owner=key_limbs(spent.owner.key().bytes());
    for i in 0..2 { require_eq(owner[i],pool[i]); }
    let pool_nk=Field::from(0x2a09a9fd93c590c26b91effbb2499f07u128)*Field::from(0x80000000000000000000000000000000u128)*f(2)+Field::from(0xe8f7aa12e2b4940a3aed2411cb65e11cu128);
    require_eq(spent.owner.nullifier_pk(),pool_nk);
    require_eq(Field::from(spent.domain),Field::from(Utxo::default().domain));
    require_eq(spent.ring_program_id,ring);
    require_eq(spent.data_hash,z);
    // It is an order: its ring data is the commitment to these terms and this address.
    require_eq(spent.ring_data_hash,poseidon(&[f(ORDER_DOMAIN),order[0],order[1],order[2],order[3],poseidon(&[order[4],order[5]]).unwrap()]).unwrap());
    // It holds something.
    r64(Field::from(spent.amount)-f(1));
    // It has lapsed: its last slot is before the first slot this refund may land in.
    r64(order[2]);r64(not_before);
    r64(not_before-order[2]-f(1));
    // It is paid back whole, in the asset it holds, to the address the order names, as a plain note of the ring.
    require_eq(Field::from(paid.domain),Field::from(Utxo::default().domain));
    require_eq(paid.ring_program_id,ring);
    require_eq(paid.data_hash,z);
    require_eq(paid.ring_data_hash,z);
    let held=key_limbs(&spent.asset);let back=key_limbs(&paid.asset);
    for i in 0..2 { require_eq(back[i],held[i]); }
    require_eq(Field::from(paid.amount),Field::from(spent.amount));
    require_eq(paid.owner.hash().unwrap(),order[4]);
    // Both notes are the ones of the shielded pool transaction with this private hash, and its only ones.
    let ih=spent.hash().unwrap();let oh=paid.hash().unwrap();require(ih!=z);require(oh!=z);
    require_eq(private_tx_hash,poseidon(&[ih,oh,z,private_blinding]).unwrap());
    // Whoever knows the order note can open what was paid.
    require_eq(result,paid.blinding+poseidon(&[f(RESULT_DOMAIN),spent.blinding,private_tx_hash,z]).unwrap());
}
