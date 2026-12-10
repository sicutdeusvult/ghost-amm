//! V49A market relation: the proof that holds the market door. Test keys only; never deploy.
//!
//! A market is one token of the launchpad and its pool. Nobody trades with the pool directly. A trader makes an
//! order: a note of the shielded pool that belongs to the market's address and commits, in its ring data, to which
//! way she trades, the worst price she accepts, the last slot the order may be filled in and the shielded address
//! to pay. This relation is what must be proven before the market's address may spend anything. It allows five
//! things and nothing else:
//!   - opening the market: the whole supply and one lamport become the two reserve notes;
//!   - filling a buy order: the order's lamports enter the quote reserve, and base at the pool's price is paid to
//!     the address the order names;
//!   - filling a sell order: the order's base enters the base reserve, and lamports at the pool's price are paid to
//!     the address the order names;
//!   - paying the platform the fees it is owed, to the one address the market was opened with;
//!   - paying the creator the fees she is owed, to the one address the market was opened with.
//! An order that is not filled is paid back by the refund relation (refund/src/lib.rs), which needs none of this.
//!
//! The mechanics are the launch profile V47A FIX1 proved, unchanged:
//!   - a fixed supply of 1,000,000,000 tokens (six decimals), all of it in the pool, none for the creator;
//!   - a curve that starts at a valuation of 30 SOL and ends at a valuation of 420 SOL: the constant product of
//!     13 * base reserve + supply and 13 * quote reserve + 420 SOL (13 is 420 / 30 - 1);
//!   - a fee of 2%, 3% or 4% in the quote asset, fixed for the life of the token and the same on the curve and after
//!     graduation: on a buy it is taken from what the buy uses of its order, on a sell from the amount paid out,
//!     rounded up to the lamport;
//!   - of every fee, on the curve and after graduation, the creator is owed 30%, rounded down, and the platform the
//!     rest;
//!   - no buy may take the quote reserve past 88.576623265 SOL, and the buy that reaches it exactly graduates the
//!     market: from then on the price is the plain constant product of the two reserves. Nothing is burned, nothing
//!     is charged for graduation and nothing leaves the pool;
//!   - the liquidity is locked for good: there are no LP shares, and no operation takes anything out of a reserve
//!     except a trade at the pool's price.
//! What an order adds to them:
//!   - an order is filled whole. The one exception is the buy that completes the curve: it takes the least payment
//!     that completes it, and what the order holds beyond that goes back to the address the order names;
//!   - a buy pays at most the order's limit, in lamports for a million tokens, fee included; a sale is paid at
//!     least the order's limit, fee taken off;
//!   - a fill may land no later than the order's last slot;
//!   - what a fill pays, it pays to the address the order names, and what a claim pays, to the address of the config.
//! Reserves and both fee ledgers are private state. Every transition publishes them encrypted under the pool key
//! (the key schedule, pad and commitments of V46D2 and V47A FIX1, with one change: the first move after the opening
//! may choose its next key freely, so that whoever opened a market need not be able to read it afterwards). Every
//! transition that pays somebody also publishes the amount and the blinding of what it paid, sealed for the one who
//! is paid: a trader opens them with the blinding of her own order note, a holder of the pool key those of a claim.
//! Hashes carry their own domain tags and the config carries the ring, so no state, proof or note of V47A FIX1 or
//! of the liquidity-pool relation satisfies this relation.
//!
//! 33 public fields:
//!   config     = [pool address (2 limbs), base mint (2 limbs), ring, fee in basis points, creator, platform]
//!                ring: the ring program id as every note of the ring carries it; creator, platform: the owner
//!                hashes of the two shielded addresses that fees are paid to
//!   prior, successor state hash
//!   phase      = [before, after]: 0 curve, 1 pool
//!   request    = [version, first slot, last slot]
//!   anchors    = [prior base note, prior quote note, new base note, new quote note, private transaction hash]
//!   key        = [commitment of the prior pool key, commitment of the next pool key]
//!   checkpoint = 7 ciphertext elements: reserves (base, quote), fees owed (platform, creator), state salt, the
//!                blindings of the two new reserve notes
//!   result     = 4 ciphertext elements: amount and blinding of the note paid, amount and blinding of the change
//! The statement does not say whether a move is a buy, a sale or a claim: version 0 is the opening and every later
//! version is a move. A program must hold the config, the prior state hash, the version, both prior anchors and the
//! prior key commitment against what it stored, the slot window against the clock, and the private transaction hash
//! against the shielded pool transaction it lets the market's address sign.
use xark::{circuit, Field, Private, Public, require_eq};
use spr_circuit::poseidon;

/// The launch profile. Amounts are base units (six decimals) and lamports.
pub const SUPPLY:u64=1_000_000_000_000_000;
pub const START_VALUATION:u64=30_000_000_000;
pub const GRADUATION_VALUATION:u64=420_000_000_000;
/// GRADUATION_VALUATION / START_VALUATION - 1. On the curve the price is taken from the constant product of
/// STEEPNESS * base + SUPPLY and STEEPNESS * quote + GRADUATION_VALUATION. With an empty quote reserve that price
/// values the supply at START_VALUATION. With a quote reserve of GRADUATION_QUOTE it values the supply at
/// GRADUATION_VALUATION, and it is then also the plain price quote / base of the two reserves: the pool goes on from
/// there with what it holds.
pub const STEEPNESS:u64=13;
/// The quote reserve at which the curve is complete: the last whole lamport at which the valuation is not above
/// GRADUATION_VALUATION. It is the amount raised that the launchpad's mainnet tier records name.
pub const GRADUATION_QUOTE:u64=88_576_623_265;
/// The creator's share of a fee: CREATOR_SHARE[0] / CREATOR_SHARE[1], rounded down.
pub const CREATOR_SHARE:[u64;2]=[3,10];
/// One lamport that enters the quote reserve note when the market is created and never leaves it: the note exists
/// from the first state on, also while the quote reserve and both fee ledgers are zero.
pub const DUST:u64=1;
/// A million whole tokens in base units: an order's limit is a price in lamports for this many units. On the curve
/// one token costs between 30 and 420 lamports, so a price in lamports for one token could say little.
pub const PRICE_UNIT:u64=1_000_000_000_000;
pub const CURVE:u64=0;
pub const POOL:u64=1;
/// What a transition is. The witness says it with its flags; the statement does not.
pub const OPEN:u64=0;
pub const BUY:u64=1;
pub const SELL:u64=2;
pub const CLAIM_PLATFORM:u64=3;
pub const CLAIM_CREATOR:u64=4;
/// "GHOSTORD": the tag of an order's commitment, as V48B FIX1 measured it on the ring rails.
pub const ORDER_DOMAIN:u64=0x47484f53544f5244;
// The profile's numbers belong together: checked when this file is compiled.
const _:()=assert!(GRADUATION_VALUATION==START_VALUATION*(STEEPNESS+1));
const _:()=assert!((STEEPNESS as u128*GRADUATION_QUOTE as u128+GRADUATION_VALUATION as u128).pow(2)<=(STEEPNESS as u128+1)*(GRADUATION_VALUATION as u128).pow(2));
const _:()=assert!((STEEPNESS as u128*(GRADUATION_QUOTE as u128+1)+GRADUATION_VALUATION as u128).pow(2)>(STEEPNESS as u128+1)*(GRADUATION_VALUATION as u128).pow(2));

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
#[cfg_attr(not(xark),track_caller)]
fn bit(x:Field) { require_eq(x*(x-f(1)),f(0)); }

// "GHOSTMKC", "GHOSTMKS": config and state.
pub fn config_hash(c:[Field;8])->Field { poseidon(&[f(0x47484f53544d4b43),c[0],c[1],c[2],c[3],c[4],c[5],c[6],c[7]]).unwrap() }
/// x = [base reserve, quote reserve, fees owed to the platform, fees owed to the creator].
pub fn state_hash(c:[Field;8],x:[Field;4],phase:Field,version:Field,salt:Field,key:Field)->Field {
    poseidon(&[f(0x47484f53544d4b53),config_hash(c),x[0],x[1],x[2],x[3],phase,version,salt,key]).unwrap()
}
/// order = [side (1 buy, 2 sell), limit, last slot, nonce, owner hash of the address to pay, hash of its viewing key].
/// The last two are the two halves of the shielded address as the pinned SDK hashes it.
pub fn order_hash(order:[Field;6])->Field {
    poseidon(&[f(ORDER_DOMAIN),order[0],order[1],order[2],order[3],poseidon(&[order[4],order[5]]).unwrap()]).unwrap()
}
// The pool key: a holder can always reopen the pool, nobody else can read a checkpoint, and the key moves forward
// once per transition. "GHOSTMKK", "GHOSTMKN", "GHOSTMKE".
pub fn key_commitment(k:Field)->Field { poseidon(&[f(0x47484f53544d4b4b),k]).unwrap() }
pub fn next_pool_key(k:Field)->Field { poseidon(&[f(0x47484f53544d4b4e),k]).unwrap() }
pub fn checkpoint_pad(k:Field,nonce:Field,i:u64)->Field { poseidon(&[f(0x47484f53544d4b45),k,nonce,f(i)]).unwrap() }
/// "GHOSTMKR": the pad of what a transition pays. `secret` is the blinding of the order note for a fill and for a
/// refund, and the next pool key for a claim.
pub fn result_pad(secret:Field,nonce:Field,i:u64)->Field { poseidon(&[f(0x47484f53544d4b52),secret,nonce,f(i)]).unwrap() }
// pool_key = [prior key, next key]. Opening a market has no prior key: its commitment is 0 and the next key is free.
// Afterwards the prior key must open the stored commitment. The next key is its successor, except in the first move
// after the opening, which may choose it: whoever opened the market knows the first key, and need not know another.
// The nonce is the private transaction hash: two transactions never share a pad, and the prover cannot choose it.
fn seal_checkpoint(new:[Field;4],salt:Field,open:Field,first:Field,key:[Field;2],checkpoint:[Field;7],nonce:Field,pool_key:[Field;2],outputs:&[Utxo;4]) {
    let one=f(1);let z=f(0);
    require_eq(open*key[0],z);
    require_eq((one-open)*(key[0]-key_commitment(pool_key[0])),z);
    require_eq((one-open-first)*(pool_key[1]-next_pool_key(pool_key[0])),z);
    require_eq(key[1],key_commitment(pool_key[1]));
    let plain=[new[0],new[1],new[2],new[3],salt,outputs[0].blinding,outputs[1].blinding];
    for i in 0..7 { require_eq(checkpoint[i],plain[i]+checkpoint_pad(pool_key[1],nonce,i as u64)); }
}

// old/new = [base, quote, platform fees, creator fees].
// amount: open = the supply; buy = the lamports the order holds; sell = the base the order holds; claim = the
//         lamports claimed.
// change: what the buy that completes the curve leaves of its order; 0 for everything else.
// order = [side, limit, last slot, nonce, owner hash of the address to pay, hash of its viewing key]; a trade only.
// delta = [output to the trader, fee, gross quote output of a sell (the output, for a buy), creator's part of the fee].
// aux   = [remainder of the price division, slack of the fee rounding, remainder of the fee split].
// flags = [open, buy, sell, claim of the platform, claim of the creator, pool phase before, graduating,
//          first move after the opening, change is paid].
#[circuit]
pub fn market_transition(
    config:Public<[Field;8]>, prior:Public<Field>, successor:Public<Field>,
    phase:Public<[Field;2]>, request:Public<[Field;3]>, anchors:Public<[Field;5]>,
    key:Public<[Field;2]>, checkpoint:Public<[Field;7]>, result:Public<[Field;4]>,
    old:Private<[Field;4]>, new:Private<[Field;4]>, amount:Private<Field>, change:Private<Field>,
    order:Private<[Field;6]>, delta:Private<[Field;4]>, aux:Private<[Field;3]>, flags:Private<[Field;9]>,
    salt:Private<[Field;2]>, pool_key:Private<[Field;2]>,
    inputs:Private<[Utxo;3]>, outputs:Private<[Utxo;4]>, private_blinding:Private<Field>
) {
    let z=f(0); let one=f(1);
    for i in 0..4 { r128(config[i]); }
    // The fee is one of the three tiers.
    let bps=config[5];require_eq((bps-f(200))*(bps-f(300))*(bps-f(400)),z);
    for i in 0..4 { r64(old[i]);r64(new[i]);r64(delta[i]); }
    // A remainder or a slack is never negative.
    for i in 0..3 { r64(aux[i]); }
    for i in 0..3 { r64(request[i]); }
    r64(amount);r64(change);
    // Every transition moves something: nothing is bought, sold or claimed in an amount of zero.
    r64(amount-one);
    // Change is a part of what the order holds.
    r64(amount-change);
    // What the quote reserve note holds fits in 64 bits, before and after. There is no other cap.
    r64(old[1]+old[2]+old[3]+f(DUST));r64(new[1]+new[2]+new[3]+f(DUST));
    r64(request[0]+one);r64(request[2]-request[1]);
    // The window is at most 32 slots after its first.
    r64(f(32)-(request[2]-request[1]));
    let o=flags[0];let b=flags[1];let t=flags[2];let cp=flags[3];let cc=flags[4];let pp=flags[5];let grad=flags[6];let first=flags[7];let ch=flags[8];
    for i in 0..9 { bit(flags[i]); }
    // Exactly one operation.
    require_eq(o+b+t+cp+cc,one);
    let trade=b+t;let claim=cp+cc;let curve=trade*(one-pp);let moved=one-o;
    // A market is opened once, by its first transition: version 0 is the opening and nothing else is.
    require_eq(o*request[0],z);
    r64(moved*(request[0]-one));
    // The first move is the one of version 1.
    require_eq(first*(request[0]-one),z);
    // Phases. A market opens on the curve. A trade is priced by the phase it starts in. The one way from the curve
    // to the pool is the buy that completes the curve; nothing leads back. A claim leaves the phase alone.
    require_eq(trade*(phase[0]-pp),z);
    require_eq((one-trade)*pp,z);
    require_eq(grad*(one-b*(one-pp)),z);
    require_eq(o*phase[0],z);
    require_eq(o*phase[1],z);
    require_eq(trade*(phase[1]-phase[0]-grad),z);
    require_eq(claim*(phase[1]-phase[0]),z);
    require_eq(claim*phase[0]*(phase[0]-one),z);
    // Opening: nothing before, the whole supply after.
    for i in 0..4 { require_eq(o*old[i],z); }
    require_eq(o*(amount-f(SUPPLY)),z);
    require_eq(o*(new[0]-f(SUPPLY)),z);
    for i in 1..4 { require_eq(o*new[i],z); }
    // Only a trade has an order, an output, a fee and their roundings.
    for i in 0..6 { require_eq((one-trade)*order[i],z); }
    for i in 0..4 { require_eq((one-trade)*delta[i],z); }
    for i in 0..3 { require_eq((one-trade)*aux[i],z); }
    // An order is filled whole. Only the buy that completes the curve leaves change, and change is paid exactly
    // when there is some.
    require_eq((one-grad)*change,z);
    require_eq((one-ch)*change,z);
    r64(ch*(change-one));
    // ---- trades
    let out=delta[0];let fee=delta[1];let gross=delta[2];let creator_part=delta[3];
    // What a buy takes of its order.
    let used=amount-change;
    // The order is of the side that is filled.
    require_eq(trade*(order[0]-b-f(2)*t),z);
    let limit=order[1];let last_slot=order[2];
    r64(limit);r64(last_slot);
    // The two sides of the product the price is taken from: on the curve STEEPNESS * reserve + its constant, in the
    // pool the reserve itself.
    let steps=one+curve*f(STEEPNESS-1);
    let x=steps*old[0]+curve*f(SUPPLY);
    let y=steps*old[1]+curve*f(GRADUATION_VALUATION);
    // The fee, rounded up: of the quote paid in (buy) or of the gross quote paid out (sell).
    let fee_base=b*used+t*gross;
    require_eq(trade*(fee*f(10000)-fee_base*bps-aux[1]),z);
    r64(trade*(f(9999)-aux[1]));
    // The buy that completes the curve takes the least payment that completes it: one lamport less would pay the
    // same fee and leave the curve one lamport short.
    r64(grad*(f(9999)-bps-aux[1]));
    // What is left of a payment after the fee buys something.
    let net=used-fee;
    r64(b*(net-one));
    // The price, rounded down: buy = x * net / (y + steps * net); sell = y * amount / (x + steps * amount).
    let den=b*(y+steps*net)+t*(x+steps*amount);
    let numerator=b*x*net+t*y*amount;
    r64(den);
    r64(trade*(den-one-aux[0]));
    require_eq(trade*(numerator-den*gross-aux[0]),z);
    require_eq(b*(out-gross),z);
    require_eq(t*(out+fee-gross),z);
    // Something is paid out.
    r64(trade*(out-one));
    // The order's limit, in lamports for a million tokens: a buy pays no more, fee included; a sale is paid no
    // less, fee taken off.
    r128(b*(limit*out-used*f(PRICE_UNIT)));
    r128(t*(out*f(PRICE_UNIT)-limit*amount));
    // A fill may land no later than the order's last slot.
    r64(trade*(last_slot-request[2]));
    // The split of the fee, on the curve and in the pool alike: the creator's share, rounded down; the rest is the
    // platform's.
    require_eq(trade*(fee*f(CREATOR_SHARE[0])-f(CREATOR_SHARE[1])*creator_part-aux[2]),z);
    r64(trade*(f(CREATOR_SHARE[1]-1)-aux[2]));
    // No trade empties the base reserve, and no trade in the pool empties the quote reserve. (On the curve a sell may
    // take the last of the quote reserve: the curve's constant remains to price against.)
    r64(trade*(new[0]-one));
    r64(trade*pp*(new[1]-one));
    // On the curve the quote reserve never passes the graduation amount, and the buy that reaches it exactly
    // graduates the market.
    require_eq(grad*(f(GRADUATION_QUOTE)-new[1]),z);
    r64(curve*(one-grad)*(f(GRADUATION_QUOTE)-one-new[1]));
    // ---- claims: the whole of one ledger.
    require_eq(claim*(amount-cp*old[2]-cc*old[3]),z);
    // ---- the state after. (Opening is fixed above.) A reserve changes by a trade and by nothing else: there is no
    // operation that adds or removes liquidity.
    require_eq(moved*(new[0]-old[0]+b*out-t*amount),z);
    require_eq(moved*(new[1]-old[1]-b*net+t*gross),z);
    require_eq(moved*(new[2]-old[2]-trade*(fee-creator_part)+cp*old[2]),z);
    require_eq(moved*(new[3]-old[3]-trade*creator_part+cc*old[3]),z);
    // The product the price is taken from never decreases.
    r128(trade*((steps*new[0]+curve*f(SUPPLY))*(steps*new[1]+curve*f(GRADUATION_VALUATION))-x*y));
    require_eq(prior,state_hash(config,old,phase[0],request[0],salt[0],key[0]));
    require_eq(successor,state_hash(config,new,phase[1],request[0]+one,salt[1],key[1]));
    seal_checkpoint(new,salt[1],o,first,key,checkpoint,anchors[4],pool_key,&outputs);
    bind_movement(config,order,old,new,amount,out,change,flags,anchors,&inputs,&outputs,private_blinding);
    // What was paid, for the one who was paid: a trader opens it with the blinding of her order note, a holder of the
    // pool key opens that of a claim. An opening pays nobody.
    let secret=trade*inputs[2].blinding+claim*pool_key[1];
    let paid=[trade*out+claim*amount,moved*outputs[2].blinding,change,ch*outputs[3].blinding];
    for i in 0..4 { require_eq(result[i],moved*(paid[i]+result_pad(secret,anchors[4],i as u64))); }
}

// Exact note shapes. Every note is a note of the ring the config names, without application data; only an order
// carries ring data.
// OPEN      [pool base, pool quote]         -> [pool base, pool quote]
// BUY       [pool base, pool quote, order]  -> [pool base, pool quote, base to the order's address, change to it]
// SELL      [pool base, pool quote, order]  -> [pool base, pool quote, lamports to the order's address]
// CLAIM     [pool base, pool quote]         -> [pool base, pool quote, lamports to the address of the config]
// An inactive slot is a zero amount and is left out of the private hash; no public transfers and no address
// creations. The relation does not name a tree: a note is in the tree the shielded pool put it in.
use spr_circuit::protocol::Utxo;
use spr_circuit::require;
fn key_limbs(bytes:&[u8;32])->[Field;2] {
    let mut out=[f(0);2];
    for i in 0..16 { out[0]=out[0]*f(256)+Field::from(bytes[15-i]);out[1]=out[1]*f(256)+Field::from(bytes[31-i]); }
    out
}
// The commitment of a note that must be exactly this, and the hash of its owner.
fn note_hash(note:&Utxo,asset:[Field;2],amount:Field,ring:Field,ring_data:Field)->[Field;2] {
    let mint=key_limbs(&note.asset);
    for i in 0..2 { require_eq(mint[i],asset[i]); }
    require_eq(Field::from(note.domain),Field::from(Utxo::default().domain));
    require_eq(note.data_hash,f(0));
    require_eq(note.ring_data_hash,ring_data);
    require_eq(note.ring_program_id,ring);
    require_eq(Field::from(note.amount),amount);
    let owner=note.owner.hash().unwrap();
    let h=note.hash_with(&owner,&spr_circuit::hash_bytes(&note.asset).unwrap()).unwrap();require(h!=f(0));[h,owner]
}
// A note of the market: its address owns it with the public nullifier key Poseidon(0) of the pinned SDK, so its
// spend authority is the proof-constrained program address and not a secret.
fn pool_note(note:&Utxo,pool:[Field;2],asset:[Field;2],amount:Field,ring:Field,ring_data:Field)->Field {
    let owner=key_limbs(note.owner.key().bytes());
    for i in 0..2 { require_eq(owner[i],pool[i]); }
    let pool_nk=Field::from(0x2a09a9fd93c590c26b91effbb2499f07u128)*Field::from(0x80000000000000000000000000000000u128)*f(2)+Field::from(0xe8f7aa12e2b4940a3aed2411cb65e11cu128);
    require_eq(note.owner.nullifier_pk(),pool_nk);
    note_hash(note,asset,amount,ring,ring_data)[0]
}
// The pinned SDK's chain over the real notes of a transaction.
fn chain2(h:[Field;2])->Field { poseidon(&[h[0],h[1]]).unwrap() }
#[cfg(not(xark))]
pub fn movement_anchors(inputs:&[Utxo;3],outputs:&[Utxo;4],n_in:usize,n_out:usize,blinding:Field)->[Field;5] {
    let ih:[Field;3]=core::array::from_fn(|i|inputs[i].hash().unwrap());let oh:[Field;4]=core::array::from_fn(|i|outputs[i].hash().unwrap());
    let fold=|h:&[Field]|h[1..].iter().fold(h[0],|c,v|poseidon(&[c,*v]).unwrap());
    [ih[0],ih[1],oh[0],oh[1],poseidon(&[fold(&ih[..n_in]),fold(&oh[..n_out]),f(0),blinding]).unwrap()]
}
fn bind_movement(config:[Field;8],order:[Field;6],old:[Field;4],new:[Field;4],amount:Field,out:Field,change:Field,flags:[Field;9],anchors:[Field;5],inputs:&[Utxo;3],outputs:&[Utxo;4],blinding:Field) {
    let o=flags[0];let b=flags[1];let t=flags[2];let cp=flags[3];let cc=flags[4];let ch=flags[8];let claim=cp+cc;let trade=b+t;let one=f(1);let z=f(0);
    let pool=[config[0],config[1]];let base=[config[2],config[3]];let sol=[z,z];let ring=config[4];
    // The notes are notes of a ring, the base asset is not the quote asset (whose mint is zero), and the private
    // hash is blinded.
    require(ring!=z);
    require(config[2]+config[3]!=z);
    require(blinding!=z);
    // Inputs: the two reserve notes -- at opening, the two notes the creation deposited for the pool address: the
    // whole supply and the one lamport -- then the order: a note of the market that commits to its terms.
    let ih=[pool_note(&inputs[0],pool,base,old[0]+o*f(SUPPLY),ring,z),
            pool_note(&inputs[1],pool,sol,old[1]+old[2]+old[3]+f(DUST),ring,z),
            pool_note(&inputs[2],pool,[t*base[0],t*base[1]],trade*amount,ring,trade*order_hash(order))];
    // Outputs: the two reserve notes, then what is paid, then the change of the buy that completes the curve.
    let paid=note_hash(&outputs[2],[b*base[0],b*base[1]],trade*out+claim*amount,ring,z);
    let rest=note_hash(&outputs[3],sol,change,ring,z);
    let oh=[pool_note(&outputs[0],pool,base,new[0],ring,z),
            pool_note(&outputs[1],pool,sol,new[1]+new[2]+new[3]+f(DUST),ring,z),
            paid[0],rest[0]];
    // A fill pays the address its order names; a claim pays the address the market was opened with.
    require_eq((one-o)*(paid[1]-trade*order[4]-cp*config[7]-cc*config[6]),z);
    require_eq(ch*(rest[1]-order[4]),z);
    for i in 0..2 { require_eq(anchors[i],ih[i]); }
    for i in 0..2 { require_eq(anchors[2+i],oh[i]); }
    let i2=chain2([ih[0],ih[1]]);let o2=chain2([oh[0],oh[1]]);require(i2!=z);require(o2!=z);
    let i3=chain2([i2,ih[2]]);let o3=chain2([o2,oh[2]]);let o4=chain2([o3,oh[3]]);
    require(trade*i3+(one-trade)!=z);require((one-o)*o3+o!=z);require(ch*o4+(one-ch)!=z);
    let ic=trade*i3+(one-trade)*i2;let oc=o*o2+(one-o)*((one-ch)*o3+ch*o4);
    require_eq(anchors[4],poseidon(&[ic,oc,z,blinding]).unwrap());
}

/// The refund relation, for native use only: a test or a client runs both relations from this crate. The circuit
/// tool builds each from its own crate and never sees this line.
#[cfg(not(xark))]
#[path = "../../refund/src/lib.rs"]
pub mod refund;
