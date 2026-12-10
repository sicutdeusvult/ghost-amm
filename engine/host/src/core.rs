// V50A common code: what a client of GHOST and the service of GHOST both need, and nothing only one of them may
// know. This file is included, as text, by the service binary (src/bin/ghost-service.rs) and by the harness
// (tests/market_service.rs): both run exactly these lines. It holds the wire formats of the GHOST program of V49B,
// the launch profile's arithmetic, the notes of the ring, the SDK transactions, the witnesses of the two relations of
// V49A, the reading of a market account, the scanning of the ledger and the calls to the provers. Synthetic keys and
// assets; never deploy.
use ghost_amm_note_binding::{MarketTransitionInputs,state_hash,order_hash,movement_anchors,key_commitment,next_pool_key,checkpoint_pad,result_pad,
    SUPPLY,GRADUATION_VALUATION,STEEPNESS,GRADUATION_QUOTE,CREATOR_SHARE,DUST,PRICE_UNIT,ORDER_DOMAIN,CURVE,POOL,OPEN,BUY,SELL,CLAIM_PLATFORM,CLAIM_CREATOR};
use ghost_amm_note_binding::refund::{self,OrderRefundInputs};
use spr_circuit::{Field,SigningPubkey,UtxoOwner,to_bytes,from_bytes};
use spr_circuit::protocol::{Utxo as CircuitNote,UtxoMeta};
use spr_instruction::{derive_output_blinding_seed,derive_private_tx_blinding,derive_transact_output_blinding};
use spr_keypair::{ShieldedKeypair,ShieldedAddress,NullifierKey,X25519Pubkey};
use spr_hasher::{Hasher,Sha256,Poseidon};
use spr_transaction::{Utxo,Data,DataRecord,Mint,WalletUtxo,SppProofOutputUtxo,TransactionError,owner_utxo_hash,serialization::confidential::{Confidential,ConfidentialEncode,ConfidentialOutputPlaintext},
    instructions::transact::{ConfidentialTransaction,SppProofInputs,OutputEncoder,OutputEncryption,ResolvedOwnerTag,BN254_MODULUS_DEC}};
use solana_address::Address;
use solana_keypair::Keypair;
use solana_signer::Signer;
use std::{collections::{BTreeMap,HashSet},fmt::Write as _,fs,path::{Path,PathBuf}};
use solana_instruction::{AccountMeta,Instruction};
use solana_pubkey::Pubkey;
use spr_client::{MerkleContext,MerkleProof,NonInclusionProof,ProverClient,Prover,ProverExt,SpendProof,ProofAuthority,TransferInput,ClientError,STATE_TREE_HEIGHT,NULLIFIER_TREE_HEIGHT,
    attach_input_proofs,input_utxos_from_nullifiers,AnonymousRingEddsaProver,AnonymousRingEddsaProofResult,RingTransferProver,RingTransferProofResult,ProofCompressed,Shape,prover::transact::anonymous_ring_eddsa::anonymous_signer_pk_hashes};
use spr_interface::{SHIELDED_POOL_PROGRAM_ID,N_PUBLIC_SLOTS,pda,verifying_keys::{AnonymousRingEddsaProofData,Bsb22Commitment,CacheAccess},instruction::{tag,EncryptedRingDepositData,InterfaceTransfer,MessageData,RingDepositIxData,DepositAssetKind,instruction_data::transact::{CircuitId,OwnerTag,TransactIxData,TransactProof}}};
use spr_instruction::instruction::{DepositAsset,DepositSplAccounts,RingAssetDeposit,RingDeposit};
use spr_merkle_tree::{indexed::IndexedMerkleTree,MerkleTree};
use spr_tree::TreeAccount;
use num_bigint::BigUint;

/// The GHOST program's id, a byte pattern nobody holds a key for. It is the ring's id inside every note, and a
/// market's address is a program address of it.
const RING:[u8;32]=[84;32];
const POOL_SEED:&[u8]=b"ghost-v49-market";
const ST_SEED:&[u8]=b"ghost-v49-stage";
/// Every pool transaction of this gate expires long after the clock of the simulated ledger.
const EXPIRY:u64=1_900_000_000;
const NOW:i64=1_800_000_000;
const SIDE_BUY:u64=1;const SIDE_SELL:u64=2;
/// The market account of program revision 5, as V49B fixed it.
const P_LEN:usize=1008;const P_CONFIG:usize=8;const P_VERSION:usize=264;const P_PHASE:usize=272;const P_STATE:usize=280;const P_ANCHORS:usize=312;const P_KEY:usize=376;const P_NONCE:usize=408;const P_CIPHER:usize=440;
const P_SLOT:usize=664;const P_CREATED:usize=672;const P_OPENED:usize=680;const P_GRADUATED:usize=688;const P_BUMP:usize=696;const P_LENGTHS:usize=697;const P_CREATOR:usize=700;const P_MINT:usize=732;const P_NAME:usize=764;const P_SYMBOL:usize=796;const P_LINK:usize=806;
const ST_HEADER:usize=84;const CHUNK:usize=900;const PROOF_BYTES:usize=256;const FRESH:usize=433;
const FIELDS:usize=33;const REFUND_FIELDS:usize=6;
const AT_PRIOR:usize=8;const AT_SUCCESSOR:usize=9;const AT_PHASE:usize=10;const AT_VERSION:usize=12;const AT_ANCHORS:usize=15;const AT_TX:usize=19;const AT_KEY:usize=20;const AT_CHECKPOINT:usize=22;const AT_RESULT:usize=29;

fn f(n:u64)->Field{Field::from(n)}
fn limbs(b:&[u8;32])->[Field;2]{[Field::from(u128::from_le_bytes(b[..16].try_into().unwrap())),Field::from(u128::from_le_bytes(b[16..].try_into().unwrap()))]}
fn le(x:Field)->[u8;32]{let mut b=to_bytes(&x);b.reverse();b}
fn rev(b:&[u8;32])->[u8;32]{let mut x=*b;x.reverse();x}
fn hex(b:&[u8])->String{b.iter().map(|x|format!("{x:02x}")).collect()}
fn unhex(s:&str)->Option<Vec<u8>>{if s.len()%2!=0{return None}(0..s.len()/2).map(|i|u8::from_str_radix(s.get(2*i..2*i+2)?,16).ok()).collect()}
fn unhex32(s:&str)->Option<[u8;32]>{unhex(s)?.try_into().ok()}
fn fe(n:u64)->[u8;32]{let mut b=[0u8;32];b[24..].copy_from_slice(&n.to_be_bytes());b}
fn field(b:&[u8;32])->Field{from_bytes(b).unwrap()}
fn n64(b:&[u8])->u64{u64::from_le_bytes(b.try_into().unwrap())}
fn in_field(b:&[u8;32])->bool{BigUint::from_bytes_be(b)<BigUint::parse_bytes(BN254_MODULUS_DEC.as_bytes(),10).unwrap()}
/// A token as a note names it: its mint, and the number the pool gave the mint when it registered it. The number
/// is no part of a note's commitment. It stands in the encrypted part of a note in place of the mint, and whoever
/// reads the note resolves it through the pool's registry: a wallet of the pool's own making finds a note only
/// under that number. 0 is no number: the pool numbers SOL 1 and its tokens from 2. (Up to V54B this file took
/// the first byte of a mint for its number, which no registry held.)
fn token_of(base:&[u8;32],number:u64)->Mint{Mint::new(Address::new_from_array(*base),number)}
/// Where the pool keeps what it registered of a mint: an account of its own, at an address it derives for the mint.
fn registry_of(mint:&[u8;32])->Pubkey{pda::spl_asset_registry(&Pubkey::new_from_array(*mint))}
/// The number in a registry account, if the account is the pool's own and names this mint. Anything else at that
/// address is no registration: lamports somebody sent there, or a record of another mint.
fn number_in(pool:&Pubkey,mint:&[u8;32],owner:&Pubkey,data:&[u8])->Option<u64>{
    let r=spr_interface::state::SplAssetRegistry::from_account_bytes(data).ok()?;
    (owner==pool&&r.mint.to_bytes()==*mint&&r.asset_id>=spr_interface::state::SplAssetCounter::FIRST_ASSET_ID).then_some(r.asset_id)
}
/// 31 bytes of SHA-256 over a label and its parts: below the field modulus, and a field element as it is.
fn tagged(label:&str,parts:&[&[u8]])->[u8;32]{let mut all:Vec<&[u8]>=vec![b"GHOST V50A",label.as_bytes()];all.extend_from_slice(parts);let mut h=Sha256::hashv(&all).unwrap();h[0]=0;h}
/// The ring as a note carries it.
fn ring()->Field{field(&spr_transaction::utxo::program_id_proof_input_hash(&Some(Address::new_from_array(RING))).unwrap())}
fn key_of(a:&Address)->Pubkey{Pubkey::new_from_array(a.to_bytes())}

// ---------------------------------------------------------------------------------------------------------------
// What the service derives from its one secret. The functions are public knowledge; the master is not. The harness
// of this gate writes the master into the file the service reads, and uses these functions afterwards to hold the
// ledger against what the service must have done. It gives the service nothing else.
// ---------------------------------------------------------------------------------------------------------------
/// The seed of the service's own key pair: its viewing key is the one every market's notes are encrypted to, and
/// its Solana address pays for what it delivers.
fn service_identity(master:&[u8;32])->[u8;32]{Sha256::hashv(&[b"GHOST V50A service identity",master]).unwrap()}
/// The pool key that opens the checkpoint of state `version` of a market (1 is the state after the opening). The
/// first one is drawn from the master and the market's address; every later one is the successor of the one before,
/// as the relation holds it from the second move on. The service keeps to it from the first.
fn service_pool_key(master:&[u8;32],market:&[u8;32],version:u64)->Field{assert!(version>=1);let mut k=field(&tagged("pool key",&[master,market]));for _ in 1..version{k=next_pool_key(k);}k}
fn service_salt(master:&[u8;32],market:&[u8;32],version:u64)->Field{field(&tagged("state salt",&[master,market,&version.to_le_bytes()]))}
/// The seed of one pool transaction: of this market, from this state, in this slot, for this subject (the order note a
/// fill spends, or which fee ledger a claim pays). Two transactions that differ in anything share no blinding.
fn service_seed(master:&[u8;32],market:&[u8;32],version:u64,slot:u64,subject:&[u8;32])->[u8;32]{tagged("transaction seed",&[master,market,&version.to_le_bytes(),&slot.to_le_bytes(),subject])}
/// The tags of the two reserve notes a transition makes (j = 0, 1) and of what a claim pays (j = 2).
fn service_tag(master:&[u8;32],market:&[u8;32],version:u64,j:u8)->[u8;32]{tagged("note tag",&[master,market,&version.to_le_bytes(),&[j]])}

// ---------------------------------------------------------------------------------------------------------------
// The launch profile in plain integers, as the relation of V49A holds it.
// ---------------------------------------------------------------------------------------------------------------
/// What an order says: which way, the worst price its maker accepts in lamports for a million tokens, the last slot
/// it may be filled in, a number its maker draws at random, and the shielded address to pay.
#[derive(Clone,Copy,Debug,PartialEq)]
struct Order{side:u64,limit:u64,expiry:u64,nonce:u64,pay:ShieldedAddress}
const TERMS_BYTES:usize=25;const ADDRESS_BYTES:usize=99;
impl Order{
    /// The 25 bytes of the terms as an order note carries them: side, then limit, last slot and nonce,
    /// little-endian. In an order paid from shielded notes they are all that travels, inside the note's encrypted
    /// body as its ring data: with the 99 bytes of the address the transaction would no longer fit the common
    /// format. The note commits to the address, and its maker gives it to the service. An order made by a public
    /// deposit has room and carries both.
    fn terms(&self)->Vec<u8>{let mut b=vec![u8::try_from(self.side).unwrap()];for n in [self.limit,self.expiry,self.nonce]{b.extend_from_slice(&n.to_le_bytes());}assert_eq!(b.len(),TERMS_BYTES);b}
    /// The terms as read from somebody else's bytes, for the address `pay`. Whether it is the address the note
    /// commits to shows when the note's commitment is recomputed. None for bytes that are no terms.
    fn read(b:&[u8],pay:&ShieldedAddress)->Option<Order>{
        if b.len()!=TERMS_BYTES||!(u64::from(b[0])==SIDE_BUY||u64::from(b[0])==SIDE_SELL){return None}
        Some(Order{side:u64::from(b[0]),limit:n64(&b[1..9]),expiry:n64(&b[9..17]),nonce:n64(&b[17..25]),pay:*pay})
    }
    /// The six elements the relations take: the terms and the two halves of the address.
    fn fields(&self)->[Field;6]{let h=halves(&self.pay);[f(self.side),f(self.limit),f(self.expiry),f(self.nonce),h[0],h[1]]}
    /// What the order note commits to as its ring data hash, computed with the SDK's hasher from the shielded
    /// address as the SDK hashes it. The relations compute the same from the six elements.
    fn hash(&self)->[u8;32]{
        let h=Poseidon::hashv(&[&fe(ORDER_DOMAIN),&fe(self.side),&fe(self.limit),&fe(self.expiry),&fe(self.nonce),&self.pay.address_hash().unwrap()]).unwrap();
        assert_eq!(h,to_bytes(&order_hash(self.fields())),"the order commitment of the relation and of the SDK's hasher");h
    }
    /// The tag of the j-th note a fill or a refund of the order note `note` pays to the order's address. Whoever
    /// knows the terms and the address computes it, and nobody else can: neither is public.
    fn result_tag(&self,note:&[u8;32],j:u8)->[u8;32]{tagged("result tag",&[&self.terms(),&self.pay.to_bytes(),note,&[j]])}
}
/// The two halves of a shielded address as the SDK hashes it: the owner (signing key and nullifier key) and the
/// viewing key.
fn halves(a:&ShieldedAddress)->[Field;2]{
    let owner=field(&a.owner_hash().unwrap());let viewing=spr_circuit::hash_bytes(a.viewing_pubkey.as_bytes()).unwrap();
    assert_eq!(Poseidon::hashv(&[&to_bytes(&owner),&to_bytes(&viewing)]).unwrap(),a.address_hash().unwrap(),"the two halves of a shielded address");[owner,viewing]
}
/// A market's state as its checkpoint holds it: base reserve, quote reserve, fees owed to the platform, fees owed to
/// the creator; the phase; and the version (1 after the opening).
#[derive(Clone,Copy,Debug,PartialEq)]
struct State{x:[u64;4],phase:u64,version:u64}
/// One transition in plain numbers: what the relation takes as its private inputs.
#[derive(Clone,Debug)]
struct Row{op:u64,bps:u64,old:[u64;4],new:[u64;4],phase:[u64;2],version:u64,window:[u64;2],amount:u64,change:u64,order:Option<Order>,delta:[u64;4],aux:[u64;3],flags:[u64;9]}
impl Row{fn after(&self)->State{State{x:self.new,phase:self.phase[1],version:self.version+1}}}
fn wide(v:u64)->u128{u128::from(v)}
fn ceil_fee(v:u64,bps:u64)->u64{u64::try_from((wide(v)*wide(bps)+9999)/10000).unwrap()}
fn open_row(bps:u64,window:[u64;2])->Row{
    Row{op:OPEN,bps,old:[0;4],new:[SUPPLY,0,0,0],phase:[CURVE,CURVE],version:0,window,amount:SUPPLY,change:0,order:None,delta:[0;4],aux:[0;3],flags:[1,0,0,0,0,0,0,0,0]}
}
/// The two sides of the product a state's price is taken from, and the factor a reserve counts with: on the curve
/// STEEPNESS * reserve + its constant, in the pool the reserve itself.
fn sides(base:u64,quote:u64,phase:u64)->(u128,u128,u128){
    if phase==CURVE{(wide(STEEPNESS)*wide(base)+wide(SUPPLY),wide(STEEPNESS)*wide(quote)+wide(GRADUATION_VALUATION),wide(STEEPNESS))}else{(wide(base),wide(quote),1)}
}
/// The least payment whose amount after the fee is exactly `need`, if there is one.
fn gross_for(need:u64,bps:u64)->Option<u64>{
    let guess=u64::try_from((wide(need)*10000+wide(10000-bps)-1)/wide(10000-bps)).ok()?;
    (guess.saturating_sub(3)..=guess.checked_add(3)?).find(|g|g-ceil_fee(*g,bps)==need)
}
/// The fill of an order that holds `amount` (lamports for a buy, base units for a sale) in a window of slots: floor
/// price, fee rounded up, the creator's share rounded down; a buy on the curve takes no more of its order than
/// completes the curve. None when the relation would refuse the fill: the limit, the last slot, an output of
/// nothing, a reserve emptied, a number that does not fit. The relation, run natively before a proof is asked for,
/// remains the authority; this says the same without a panic.
fn trade_row(s:&State,bps:u64,order:&Order,amount:u64,window:[u64;2])->Option<Row>{
    let buy=order.side==SIDE_BUY;if !buy&&order.side!=SIDE_SELL||amount==0||s.version==0{return None}
    if window[1]<window[0]||window[1]-window[0]>32||window[1]>order.expiry{return None}
    let old=s.x;let pp=u64::from(s.phase==POOL);let (x,y,steps)=sides(old[0],old[1],s.phase);
    let (out,fee,gross,rem,base,quote,change,fee_base)=if buy{
        let used=if pp==0&&amount-ceil_fee(amount,bps)>=GRADUATION_QUOTE-old[1]{gross_for(GRADUATION_QUOTE-old[1],bps)?}else{amount};
        if used>amount{return None}
        let fee=ceil_fee(used,bps);let net=used.checked_sub(fee)?;if net==0{return None}
        let den=y+steps*wide(net);u64::try_from(den).ok()?;let n=x*wide(net);let q=u64::try_from(n/den).ok()?;
        if wide(used)*wide(PRICE_UNIT)>wide(order.limit)*wide(q){return None}
        (q,fee,q,u64::try_from(n%den).ok()?,old[0].checked_sub(q)?,old[1].checked_add(net)?,amount-used,used)
    }else{
        let den=x+steps*wide(amount);u64::try_from(den).ok()?;let n=y*wide(amount);let q=u64::try_from(n/den).ok()?;let fee=ceil_fee(q,bps);let out=q.checked_sub(fee)?;
        if wide(out)*wide(PRICE_UNIT)<wide(order.limit)*wide(amount){return None}
        (out,fee,q,u64::try_from(n%den).ok()?,old[0].checked_add(amount)?,old[1].checked_sub(q)?,0,q)
    };
    if out==0||base==0||(pp==1&&quote==0)||(pp==0&&quote>GRADUATION_QUOTE){return None}
    let slack=u64::try_from(wide(fee)*10000-wide(fee_base)*wide(bps)).ok()?;
    let share=wide(fee)*wide(CREATOR_SHARE[0]);let part=u64::try_from(share/wide(CREATOR_SHARE[1])).ok()?;let grad=u64::from(buy&&pp==0&&quote==GRADUATION_QUOTE);
    if change>0&&grad==0{return None}
    let new=[base,quote,old[2].checked_add(fee-part)?,old[3].checked_add(part)?];new[1].checked_add(new[2])?.checked_add(new[3])?.checked_add(DUST)?;
    let (nx,ny,_)=sides(new[0],new[1],s.phase);if nx.checked_mul(ny)?<x*y{return None}
    Some(Row{op:if buy{BUY}else{SELL},bps,old,new,phase:[s.phase,s.phase+grad],version:s.version,window,amount,change,order:Some(*order),delta:[out,fee,gross,part],
        aux:[rem,slack,u64::try_from(share%wide(CREATOR_SHARE[1])).unwrap()],flags:[0,u64::from(buy),u64::from(!buy),0,0,pp,grad,0,u64::from(change>0)]})
}
/// The payment of one fee ledger, whole. None when nothing is owed.
fn claim_row(s:&State,bps:u64,platform:bool,window:[u64;2])->Option<Row>{
    let k=if platform{2}else{3};if s.version==0||s.x[k]==0||window[1]<window[0]||window[1]-window[0]>32{return None}
    let mut new=s.x;new[k]=0;
    Some(Row{op:if platform{CLAIM_PLATFORM}else{CLAIM_CREATOR},bps,old:s.x,new,phase:[s.phase,s.phase],version:s.version,window,amount:s.x[k],change:0,order:None,delta:[0;4],aux:[0;3],
        flags:if platform{[0,0,0,1,0,0,0,0,0]}else{[0,0,0,0,1,0,0,0,0]}})
}
/// The least limit a buy accepts and the greatest a sale accepts: the price it is filled at, rounded to the unit.
fn price_of(r:&Row)->u64{
    let (out,used)=(wide(r.delta[0]),wide(r.amount-r.change));
    u64::try_from(if r.op==BUY{(used*wide(PRICE_UNIT)+out-1)/out}else{out*wide(PRICE_UNIT)/wide(r.amount)}).unwrap()
}
/// An order with no limit and no last slot, to price a fill before anybody commits to one.
fn any_order(side:u64,pay:&ShieldedAddress)->Order{Order{side,limit:if side==SIDE_BUY{u64::MAX}else{0},expiry:u64::MAX,nonce:0,pay:*pay}}

// ---------------------------------------------------------------------------------------------------------------
// Wallets, markets and notes of the ring.
// ---------------------------------------------------------------------------------------------------------------
/// A wallet of the ring: its shielded keys, its shielded address, the Solana address its Ed25519 key is, and the
/// nullifier key that spends its notes.
struct Wallet{seed:[u8;32],keys:ShieldedKeypair,address:ShieldedAddress,solana:Pubkey,key:NullifierKey}
fn wallet(seed:[u8;32])->Wallet{
    let k=Keypair::new_from_array(seed);let keys=ShieldedKeypair::from_keypair(&k).unwrap();let address=keys.shielded_address().unwrap();
    assert_eq!(address.solana_address().unwrap().to_bytes(),k.pubkey().to_bytes());let key=NullifierKey::from_secret(*keys.nullifier_key.secret());
    Wallet{seed,keys,address,solana:k.pubkey(),key}
}
/// A market: its address is a program address of GHOST for its mint, and owns the market's notes. The nullifier
/// secret is the public constant zero, so only a signature of the program address can authorize a spend. What is
/// sent to a market is encrypted to the viewing key of the service: that is how the service reads an order. The
/// relations know neither that key nor the service.
#[derive(Clone)]
struct Market{base:[u8;32],mint:Mint,address:ShieldedAddress,solana:Pubkey,bump:u8}
fn market_key()->NullifierKey{let key=NullifierKey::from_secret([0;31]);assert_eq!(key.pubkey().unwrap(),spr_interface::ZERO_NULLIFIER_PUBKEY);key}
/// `number` is the pool's number for the market's mint, or 0 for a mint the pool has not registered.
fn market_at(base:&[u8;32],service:&ShieldedAddress,number:u64)->Market{
    let (a,bump)=Address::find_program_address(&[POOL_SEED,base],&Address::new_from_array(RING));
    let address=ShieldedAddress::for_pda(&a,market_key().pubkey().unwrap(),service.viewing_pubkey);assert_eq!(address.solana_address().unwrap(),a);
    Market{base:*base,mint:token_of(base,number),address,solana:key_of(&a),bump}
}
/// The eight elements every statement of a market carries: its address and its mint in two limbs each, the ring,
/// the fee tier, and the owner hashes of the creator's and the platform's shielded addresses.
fn config_of(m:&Market,bps:u64,creator:Field,platform:Field)->[Field;8]{let pl=limbs(&m.solana.to_bytes());let ml=limbs(&m.base);[pl[0],pl[1],ml[0],ml[1],ring(),f(bps),creator,platform]}
/// The state a market is created in, before anything is deposited: nothing in it, no key. Its salt is the public
/// constant zero, so anybody who knows the config can name its hash, and whoever proves the opening needs no secret
/// of the creator's beyond the two notes she deposited.
fn creation_state_hash(config:[Field;8])->Field{state_hash(config,[f(0);4],f(CURVE),f(0),f(0),f(0))}

/// A note of the ring: it carries the ring's program id, and its commitment differs from the default-ring note with
/// the same opening. An order note also commits to its order as ring data, and is another note again. Whoever does
/// not hold the owner's nullifier key leaves the nullifier at zero: only the owner can compute it.
fn note(owner:&ShieldedAddress,key:Option<&NullifierKey>,mint:Mint,amount:u64,index:u64,blinding:[u8;32],order:Option<&Order>)->WalletUtxo{
    let (data,ring_data)=match order{Some(o)=>(Data::new(vec![DataRecord::RingData(o.terms())]),o.hash()),None=>(Data::default(),[0;32])};
    let utxo=Utxo{owner:owner.signing_pubkey,asset:mint,amount,blinding,ring_program_id:Some(Address::new_from_array(RING)),data};
    let hash=utxo.hash(&owner.nullifier_pubkey,&[0;32],&ring_data,0).unwrap();
    let nullifier=match key{Some(k)=>{assert_eq!(k.pubkey().unwrap(),owner.nullifier_pubkey);k.nullifier(&hash,&blinding).unwrap()}None=>[0;32]};
    WalletUtxo{utxo,nullifier_pubkey:owner.nullifier_pubkey,utxo_hash:hash,nullifier,tx_viewing_key:None,data_hash:None,ring_data_hash:order.map(|o|o.hash()),tree_id:0,leaf_index:index,latest_tree_id:None,slot:0,tx_signature:Default::default(),slot_index:0}
}
fn circuit_note(n:&WalletUtxo,owner:&ShieldedAddress)->CircuitNote{
    let c=CircuitNote{owner:UtxoOwner::new(SigningPubkey::new(0x53,*owner.solana_address().unwrap().as_array()),field(&n.nullifier_pubkey)),asset:*n.utxo.asset.asset.as_array(),amount:n.utxo.amount,blinding:field(&n.utxo.blinding),
        ring_data_hash:n.ring_data_hash.map(|h|field(&h)).unwrap_or(f(0)),ring_program_id:ring(),tree_id:0,meta:UtxoMeta{nullifier:field(&n.nullifier),..Default::default()},..Default::default()};
    assert_eq!(to_bytes(&c.hash().unwrap()),n.utxo_hash,"relation and SDK commitments");c
}
/// An unused slot of a witness: a note of the ring that holds nothing.
fn placeholder(owner:&ShieldedAddress)->CircuitNote{
    CircuitNote{owner:UtxoOwner::new(SigningPubkey::new(0x53,*owner.solana_address().unwrap().as_array()),field(&owner.nullifier_pubkey)),asset:*Mint::SOL.asset.as_array(),amount:0,blinding:f(777),ring_program_id:ring(),tree_id:0,..Default::default()}
}
/// The leaf a ring deposit makes, from what the deposit publishes: the asset, the amount, the hash its ring data
/// commits to and the hidden owner. Anybody can compute it; nobody learns the owner from it.
fn deposit_leaf(asset:&[u8;32],amount:u64,ring_data_hash:&[u8;32],owner_utxo:&[u8;32])->[u8;32]{
    let ring_hash=Poseidon::hashv(&[ring_data_hash,&to_bytes(&ring())]).unwrap();
    Poseidon::hashv(&[&fe(3),&fe(0),&to_bytes(&spr_circuit::hash_bytes(asset).unwrap()),&fe(amount),&[0u8;32],&ring_hash,owner_utxo]).unwrap()
}

/// What each output slot publishes as its tag. The stock transaction builder writes the owner's public key there,
/// on a ring as on the default ring, which would name whoever a market pays. This encoder writes the tags it is
/// given.
struct ViewTags(Vec<[u8;32]>);
impl OutputEncoder for ViewTags{
    fn owner_tags(&self,_:&ConfidentialTransaction,_:&ShieldedAddress)->Result<Vec<ResolvedOwnerTag>,TransactionError>{Ok(self.0.iter().map(|t|ResolvedOwnerTag{tag:OwnerTag::Inline(*t),resolved:*t}).collect())}
    /// The stock body of a slot is: 1 (encrypted), its length, a scheme byte, the recipient's viewing key in the
    /// clear, the ciphertext. That key names the recipient to anybody who knows the recipient's address. The
    /// recipient does not need it to decrypt, so this encoder writes the transaction's own viewing key in its place,
    /// which the instruction publishes anyway.
    fn encode_slot(&self,plaintext:&ConfidentialOutputPlaintext,view_tag:[u8;32],cx:&ConfidentialEncode)->Result<MessageData,TransactionError>{
        let mut m=Confidential.encode_slot(plaintext,view_tag,cx)?;assert_eq!(&m.data[BODY_KEY],&cx.recipient_pubkey.as_bytes()[..]);m.data[BODY_KEY].copy_from_slice(cx.tx.pubkey().as_bytes());Ok(m)
    }
}
/// Where the stock encoding of an output slot carries the recipient's viewing key, and where its ciphertext starts.
const BODY_KEY:std::ops::Range<usize>=6..39;
/// One real output: who owns it, the nullifier key if the builder holds it, which asset and how much, and the order
/// it carries.
#[derive(Clone)]
struct Out<'a>{to:&'a ShieldedAddress,key:Option<&'a NullifierKey>,asset:Mint,amount:u64,order:Option<Order>}
/// Who sends a ring transaction: the address its padding borrows and the viewing key its own key is derived from.
/// A wallet sends for itself; for a market's address the service's viewing key does.
struct Sender<'a>{address:&'a ShieldedAddress,viewing:&'a ShieldedKeypair}
/// One SDK transaction of the ring before any proof: what the prover needs, the opened real outputs, the private
/// transaction hash, its blinding and the Solana signers the shielded pool will ask for.
struct Built{proof_inputs:SppProofInputs,opened:Vec<WalletUtxo>,hash:[u8;32],private_blinding:Field,signers:Vec<Address>}
/// The SDK transaction of a ring operation: the given notes in, the given outputs in this order, compact padding to
/// the proof shape. `tags` are the tags the output slots publish.
#[allow(clippy::too_many_arguments)]
fn ring_transaction(inputs:&[WalletUtxo],payer:&Pubkey,sender:&Sender,outs:&[Out],tags:Vec<[u8;32]>,shape:Shape,seed:[u8;32],next_index:u64)->Built{
    let ring=Address::new_from_array(RING);let first=inputs[0].nullifier;assert_eq!(inputs.len(),shape.n_inputs(),"no padded input in this gate");assert!(outs.len()<=shape.n_outputs());
    let output_seed=derive_output_blinding_seed(&first,&seed).unwrap();let private_blinding=field(&derive_private_tx_blinding(&first,&seed).unwrap());
    let mut tx=ConfidentialTransaction::new_compact_with_ring(inputs.to_vec(),Address::new_from_array(payer.to_bytes()),ring).unwrap().with_blinding_seed(seed).unwrap().with_output_tree_id(0).unwrap();
    let mut opened=Vec::new();
    for (i,o) in outs.iter().enumerate(){
        let plain=SppProofOutputUtxo::new(o.asset,o.amount,*o.to).unwrap();
        tx.add_output_utxo(match &o.order{None=>plain.with_ring_program_id(ring),Some(x)=>plain.with_ring_data(ring,x.terms(),x.hash())}).unwrap();
        opened.push(note(o.to,o.key,o.asset,o.amount,next_index+i as u64,derive_transact_output_blinding(&first,&output_seed,i as u32).unwrap(),o.order.as_ref()));
    }
    tx.pad_utxos_with_empty_outputs(shape,sender.address).unwrap();
    let vk=sender.viewing.get_transaction_viewing_key(&first).unwrap();
    let mut tags=tags;assert_eq!(tags.len(),outs.len());tags.resize(shape.n_outputs(),[0;32]);
    let mut proof_inputs=OutputEncryption{sender:sender.address,tx_viewing_key:&vk,encoder:&ViewTags(tags)}.encrypt(tx).unwrap();
    // The pool instruction is ring_transact, and the proof expires.
    proof_inputs.external_data.instruction_discriminator=tag::RING_TRANSACT;proof_inputs.external_data.expiry_unix_ts=EXPIRY;
    assert_eq!(proof_inputs.input_utxos.len(),shape.n_inputs());assert_eq!(proof_inputs.output_utxos.len(),shape.n_outputs());
    for (i,n) in opened.iter().enumerate(){assert_eq!(proof_inputs.output_utxos[i].hash(0).unwrap(),n.utxo_hash,"SDK output opening {i}");}
    for o in &proof_inputs.output_utxos[outs.len()..]{assert!(o.is_dummy()&&o.compact);}
    let hash=proof_inputs.padding_independent_private_tx_hash().unwrap();let signers=proof_inputs.owner_signer_pubkeys().unwrap();
    Built{proof_inputs,opened,hash,private_blinding,signers}
}

/// Real inputs, real outputs and the proof shape of a transition. The shapes are the ones V48B FIX1 proved on the
/// ring rails: three notes in and up to four out for a fill, two in and up to four out for everything else.
fn shape_of(row:&Row)->(usize,usize,(usize,usize)){match row.op{OPEN=>(2,2,(2,4)),BUY=>(3,if row.change>0{4}else{3},(3,4)),SELL=>(3,3,(3,4)),_=>(2,3,(2,4))}}
/// What a transition needs beside its numbers and its notes: the two state salts, the two pool keys (none before an
/// opening), the tags of the two new reserve notes and of what a claim pays, and the seed of the pool transaction.
struct Secrets{salt:[Field;2],keys:[Field;2],tags:[[u8;32];3],seed:[u8;32]}
/// One market transition before any proof: the SDK transaction and the relation witness bound to it.
struct Op{row:Row,inputs:Vec<WalletUtxo>,built:Built,app:MarketTransitionInputs,tags:Vec<[u8;32]>}
/// The relation witness of one transition, bound to that exact SDK transaction. Every note a market's transaction
/// spends is the market's, so its address is the only signer the shielded pool asks for. Whoever delivers pays.
/// `payee` is who a claim pays; a fill pays the address of its order.
#[allow(clippy::too_many_arguments)]
fn build(row:&Row,config:[Field;8],inputs:&[WalletUtxo],m:&Market,payer:&Pubkey,viewing:&ShieldedKeypair,payee:Option<&ShieldedAddress>,s:&Secrets,next_index:u64)->Op{
    let (n_in,n_out,shape)=shape_of(row);assert_eq!(inputs.len(),n_in);let paid_to=row.order.map(|o|o.pay).or(payee.copied());
    let to_market=|asset:Mint,amount:u64|Out{to:&m.address,key:None,asset,amount,order:None};
    let mut outs=vec![to_market(m.mint,row.new[0]),to_market(Mint::SOL,row.new[1]+row.new[2]+row.new[3]+DUST)];
    let mut tags=vec![s.tags[0],s.tags[1]];
    if row.op!=OPEN{
        let to=paid_to.as_ref().expect("a transition that pays names whom");let to_payee=|asset:Mint,amount:u64|Out{to,key:None,asset,amount,order:None};
        match row.op{BUY=>{outs.push(to_payee(m.mint,row.delta[0]));if row.change>0{outs.push(to_payee(Mint::SOL,row.change));}}SELL=>outs.push(to_payee(Mint::SOL,row.delta[0])),_=>outs.push(to_payee(Mint::SOL,row.amount))}
        // What the output slots publish: for a fill the tags the order implies, for a claim a tag the service draws.
        match &row.order{Some(o)=>for j in 0..outs.len()-2{tags.push(o.result_tag(&inputs[2].utxo_hash,j as u8));},None=>tags.push(s.tags[2])}
        assert_eq!(outs.len(),n_out);
        let built=ring_transaction(inputs,payer,&Sender{address:&m.address,viewing},&outs,tags.clone(),Shape::new(shape.0,shape.1),s.seed,next_index);
        return witness(row,config,inputs,m,to,built,s,tags)
    }
    let built=ring_transaction(inputs,payer,&Sender{address:&m.address,viewing},&outs,tags.clone(),Shape::new(shape.0,shape.1),s.seed,next_index);
    let nobody=m.address;witness(row,config,inputs,m,&nobody,built,s,tags)
}
#[allow(clippy::too_many_arguments)]
fn witness(row:&Row,config:[Field;8],inputs:&[WalletUtxo],m:&Market,payee:&ShieldedAddress,built:Built,s:&Secrets,tags:Vec<[u8;32]>)->Op{
    let (n_in,n_out,_)=shape_of(row);
    assert_eq!(built.signers,vec![Address::new_from_array(m.solana.to_bytes())],"owner signers of a market's transaction");
    let input_notes:[CircuitNote;3]=std::array::from_fn(|i|if i<n_in{circuit_note(&inputs[i],&m.address)}else{placeholder(&m.address)});
    let output_notes:[CircuitNote;4]=std::array::from_fn(|i|if i<2{circuit_note(&built.opened[i],&m.address)}else if i<n_out{circuit_note(&built.opened[i],payee)}else{placeholder(payee)});
    let anchors=movement_anchors(&input_notes,&output_notes,n_in,n_out,built.private_blinding);
    assert_eq!(to_bytes(&anchors[4]),built.hash,"relation anchor and SDK private transaction hash");
    let mut x=MarketTransitionInputs{config,prior:f(0),successor:f(0),phase:row.phase.map(f),request:[f(row.version),f(row.window[0]),f(row.window[1])],anchors,key:[f(0);2],checkpoint:[f(0);7],result:[f(0);4],
        old:row.old.map(f),new:row.new.map(f),amount:f(row.amount),change:f(row.change),order:row.order.map(|o|o.fields()).unwrap_or([f(0);6]),delta:row.delta.map(f),aux:row.aux.map(f),flags:row.flags.map(f),
        salt:s.salt,pool_key:s.keys,inputs:input_notes,outputs:output_notes,private_blinding:built.private_blinding};
    // The key schedule, both state hashes, the checkpoint under the next pool key and the result under its secret.
    let open=row.version==0;let (kp,kn)=(s.keys[0],s.keys[1]);assert_eq!(open,kp==f(0));
    x.key=[if open{f(0)}else{key_commitment(kp)},key_commitment(kn)];
    x.prior=state_hash(x.config,x.old,x.phase[0],x.request[0],x.salt[0],x.key[0]);x.successor=state_hash(x.config,x.new,x.phase[1],x.request[0]+f(1),x.salt[1],x.key[1]);
    let sealed=[x.new[0],x.new[1],x.new[2],x.new[3],x.salt[1],x.outputs[0].blinding,x.outputs[1].blinding];for i in 0..7{x.checkpoint[i]=sealed[i]+checkpoint_pad(kn,x.anchors[4],i as u64);}
    let (o,trade,claim,ch)=(x.flags[0],x.flags[1]+x.flags[2],x.flags[3]+x.flags[4],x.flags[8]);let moved=f(1)-o;
    let paid=[trade*x.delta[0]+claim*x.amount,moved*x.outputs[2].blinding,x.change,ch*x.outputs[3].blinding];let secret=trade*x.inputs[2].blinding+claim*kn;
    for i in 0..4{x.result[i]=moved*(paid[i]+result_pad(secret,x.anchors[4],i as u64));}
    Op{row:row.clone(),inputs:inputs.to_vec(),built,app:x,tags}
}
/// One refund before any proof.
struct Refund{order:Order,not_before:u64,spent:WalletUtxo,built:Built,app:OrderRefundInputs}
/// The witness of a refund, bound to the SDK transaction whoever made the order builds: one note of the market in,
/// one note of the address the order names out. The market's address is the only signer the shielded pool asks for,
/// which is why a refund needs the program and this proof, and nothing else. `sender` lends its address to the
/// padding and its viewing key to the transaction; `key` is the nullifier key of the address paid, if the builder
/// holds it. A relayer pays.
#[allow(clippy::too_many_arguments)]
fn refund_of(order:&Order,spent:&WalletUtxo,m:&Market,sender:&Wallet,key:Option<&NullifierKey>,not_before:u64,payer:&Pubkey,seed:[u8;32],next_index:u64)->Refund{
    let built=ring_transaction(std::slice::from_ref(spent),payer,&Sender{address:&sender.address,viewing:&sender.keys},&[Out{to:&order.pay,key,asset:spent.utxo.asset,amount:spent.utxo.amount,order:None}],vec![order.result_tag(&spent.utxo_hash,0)],Shape::new(1,2),seed,next_index);
    assert_eq!(built.signers,vec![Address::new_from_array(m.solana.to_bytes())],"owner signers of a refund");
    let s=circuit_note(spent,&m.address);let o=circuit_note(&built.opened[0],&order.pay);let tx=field(&built.hash);
    let app=OrderRefundInputs{pool:limbs(&m.solana.to_bytes()),ring:ring(),not_before:f(not_before),private_tx_hash:tx,result:o.blinding+result_pad(s.blinding,tx,0),order:order.fields(),spent:s,paid:o,private_blinding:built.private_blinding};
    assert_eq!(spr_circuit::poseidon(&[app.spent.hash().unwrap(),app.paid.hash().unwrap(),f(0),app.private_blinding]).unwrap(),tx,"the private transaction hash of one note in and one out");
    Refund{order:*order,not_before,spent:spent.clone(),built,app}
}

fn statement(x:&MarketTransitionInputs)->Vec<u8>{x.config.into_iter().chain([x.prior,x.successor]).chain(x.phase).chain(x.request).chain(x.anchors).chain(x.key).chain(x.checkpoint).chain(x.result).flat_map(le).collect()}
fn refund_statement(x:&OrderRefundInputs)->Vec<u8>{x.pool.into_iter().chain([x.ring,x.not_before,x.private_tx_hash,x.result]).flat_map(le).collect()}
/// The relations themselves, evaluated natively over these inputs: the same functions `xark build` compiles. Each
/// panics on the first unsatisfied constraint and names its line. The Groth16 prover remains the authority; this is
/// an early, readable check.
fn relation(x:&MarketTransitionInputs){
    ghost_amm_note_binding::__market_transition_entry(x.config,x.prior,x.successor,x.phase,x.request,x.anchors,x.key,x.checkpoint,x.result,x.old,x.new,x.amount,x.change,x.order,x.delta,x.aux,x.flags,x.salt,x.pool_key,x.inputs.clone(),x.outputs.clone(),x.private_blinding);
}
fn refund_relation(x:&OrderRefundInputs){refund::__order_refund_entry(x.pool,x.ring,x.not_before,x.private_tx_hash,x.result,x.order,x.spent.clone(),x.paid.clone(),x.private_blinding);}
fn accepted(x:&MarketTransitionInputs)->bool{std::panic::catch_unwind(std::panic::AssertUnwindSafe(||relation(x))).is_ok()}
fn refund_accepted(x:&OrderRefundInputs)->bool{std::panic::catch_unwind(std::panic::AssertUnwindSafe(||refund_relation(x))).is_ok()}

/// A field element of a statement, and the plaintext of a checkpoint under a pool key.
fn fe_of(public:&[u8],i:usize)->Field{let mut b:[u8;32]=public[32*i..32*i+32].try_into().unwrap();b.reverse();from_bytes(&b).unwrap()}
fn small(v:&Field)->Option<u64>{let b=to_bytes(v);if b[..24].iter().any(|z|*z!=0){None}else{Some(u64::from_be_bytes(b[24..].try_into().unwrap()))}}
/// What a market's account publishes of its state, laid out as the statement that proved it: the config, the state
/// hash in the place of the successor, the phase and the version after, the two reserve notes in the place of the
/// new ones, the nonce, the key commitment in the place of the next one, and the ciphertext. The rest is zero.
/// None for bytes that are no market account, or for a market that is not open yet.
fn published(account:&[u8])->Option<Vec<u8>>{
    if account.len()!=P_LEN||&account[..8]!=b"GHOSTMK5"{return None}let mut s=vec![0u8;FIELDS*32];let at=|i:usize|32*i..32*i+32;
    s[..256].copy_from_slice(&account[P_CONFIG..P_VERSION]);s[at(AT_SUCCESSOR)].copy_from_slice(&account[P_STATE..P_ANCHORS]);
    s[at(AT_PHASE+1)][..8].copy_from_slice(&account[P_PHASE..P_STATE]);let version=n64(&account[P_VERSION..P_PHASE]);if version==0{return None}
    s[at(AT_VERSION)][..8].copy_from_slice(&(version-1).to_le_bytes());
    s[32*(AT_ANCHORS+2)..32*(AT_ANCHORS+4)].copy_from_slice(&account[P_ANCHORS..P_KEY]);s[at(AT_TX)].copy_from_slice(&account[P_NONCE..P_CIPHER]);
    s[at(AT_KEY+1)].copy_from_slice(&account[P_KEY..P_NONCE]);s[32*AT_CHECKPOINT..32*(AT_CHECKPOINT+7)].copy_from_slice(&account[P_CIPHER..P_SLOT]);Some(s)
}
/// Cold start, from a statement or from what an account publishes: the commitment of the key that opens the state
/// is named there, and a key that does not match is refused before anything is decrypted. Decrypted elements are
/// accepted only if they reproduce what was proven: the state hash, which contains that commitment, and both
/// reserve notes. Returns the reserves and ledgers, the state salt and the two reserve notes ready to spend.
fn reopen(public:&[u8],k:Field,m:&Market,first_leaf:u64)->Option<([u64;4],Field,Vec<WalletUtxo>)>{
    if key_commitment(k)!=fe_of(public,AT_KEY+1){return None}
    let d:[Field;7]=std::array::from_fn(|i|fe_of(public,AT_CHECKPOINT+i)-checkpoint_pad(k,fe_of(public,AT_TX),i as u64));
    let x=[small(&d[0])?,small(&d[1])?,small(&d[2])?,small(&d[3])?];
    let config:[Field;8]=std::array::from_fn(|i|fe_of(public,i));
    if state_hash(config,x.map(f),fe_of(public,AT_PHASE+1),fe_of(public,AT_VERSION)+f(1),d[4],fe_of(public,AT_KEY+1))!=fe_of(public,AT_SUCCESSOR){return None}
    let quote=x[1].checked_add(x[2])?.checked_add(x[3])?.checked_add(DUST)?;let key=market_key();
    let notes:Vec<WalletUtxo>=(0..2).map(|j|note(&m.address,Some(&key),if j==0{m.mint}else{Mint::SOL},if j==0{x[0]}else{quote},first_leaf+j as u64,to_bytes(&d[5+j]),None)).collect();
    if notes[0].utxo_hash!=to_bytes(&fe_of(public,AT_ANCHORS+2))||notes[1].utxo_hash!=to_bytes(&fe_of(public,AT_ANCHORS+3)){return None}
    Some((x,d[4],notes))
}
/// What a result opens to under a secret: the note paid and the change, as notes of `to` ready to spend, if they
/// are the outputs the ledger shows at `leaf` and after it. `result` are the four elements the door published and
/// `tx` the private transaction hash of the pool transaction beside them. A wrong secret gives amounts that are no
/// amounts or notes that are not there.
fn paid_notes(result:&[u8],tx:&[u8;32],secret:Field,to:&Wallet,asset:Mint,outputs:&[[u8;32]],leaf:u64)->Option<Vec<WalletUtxo>>{
    let nonce=field(tx);let m:[Field;4]=std::array::from_fn(|i|fe_of(result,i)-result_pad(secret,nonce,i as u64));
    let (amount,change)=(small(&m[0])?,small(&m[2])?);if amount==0{return None}
    let mut notes=vec![note(&to.address,Some(&to.key),asset,amount,leaf,to_bytes(&m[1]),None)];
    if change>0{notes.push(note(&to.address,Some(&to.key),Mint::SOL,change,leaf+1,to_bytes(&m[3]),None));}else if m[3]!=f(0){return None}
    if notes.len()!=outputs.len()||notes.iter().zip(outputs).any(|(n,h)|n.utxo_hash!=*h){return None}
    Some(notes)
}
/// What a refund's result opens to under the blinding of the order note: the note paid back.
fn refunded_note(result:&[u8],tx:&[u8;32],secret:Field,to:&Wallet,asset:Mint,amount:u64,output:&[u8;32],leaf:u64)->Option<WalletUtxo>{
    let blinding=fe_of(result,0)-result_pad(secret,field(tx),0);let n=note(&to.address,Some(&to.key),asset,amount,leaf,to_bytes(&blinding),None);(n.utxo_hash==*output).then_some(n)
}

// ---------------------------------------------------------------------------------------------------------------
// Proofs of the shielded pool.
// ---------------------------------------------------------------------------------------------------------------
/// The nullifier secrets of the owners of a transaction: each input is completed by the key that reproduces its
/// nullifier. A market owns its notes with the public zero secret.
struct Keys<'a>(Vec<&'a NullifierKey>);
impl ProofAuthority for Keys<'_>{
    fn complete_inputs(&self,inputs:&mut [TransferInput])->Result<(),ClientError>{
        for (index,input) in inputs.iter_mut().enumerate(){if input.nullifier_secret.is_some(){continue}
            let h=input.utxo.hash()?;
            let key=self.0.iter().find(|k|k.nullifier(&h,&input.utxo.blinding).is_ok_and(|n|BigUint::from_bytes_be(&n)==input.nullifier)).ok_or(ClientError::InputNullifierMismatch{index})?;
            key.complete_inputs(std::slice::from_mut(input))?;
        }Ok(())
    }
}
/// The shielded tree as whoever follows the ledger holds it: every leaf in order, and the nullifier tree, which
/// nothing in this gate changes (spent nullifiers wait in the pool's queue).
struct Tree{st:MerkleTree<Poseidon>,nf:IndexedMerkleTree<Poseidon,usize>,leaves:u64}
impl Tree{
    fn new()->Self{Tree{st:MerkleTree::<Poseidon>::new(STATE_TREE_HEIGHT,0),nf:IndexedMerkleTree::<Poseidon,usize>::new_with_next_value(NULLIFIER_TREE_HEIGHT,0,BigUint::parse_bytes(BN254_MODULUS_DEC.as_bytes(),10).unwrap()-1u32).unwrap(),leaves:0}}
    fn append(&mut self,leaf:&[u8;32]){self.st.append(leaf).unwrap();self.leaves+=1;}
    fn root(&self)->[u8;32]{self.st.root()}
}
/// What the tree account says of itself: leaves, the index of its newest root, that root, and the nullifier root.
fn tree_state(data:&[u8],tree:&Pubkey)->(u64,u64,[u8;32],[u8;32]){
    let mut b=data.to_vec();let mut t=TreeAccount::from_bytes(&mut b,tree.to_bytes()).unwrap();
    let (n,h,r)={let u=t.utxo_tree();(u.next_index(),u.current_root_index(),u.root())};
    (u64::try_from(n).unwrap(),u64::try_from(h).unwrap(),r,t.get_nullifier_tree_root(0).unwrap())
}
/// Membership of every input in the tree as it is now, and absence of its nullifier from the nullifier tree.
/// `history` is the index of the newest root in the tree account and `nf_root` its nullifier root.
fn spend_proofs(inputs:&[WalletUtxo],t:&Tree,history:u64,nf_root:[u8;32])->Vec<SpendProof>{
    let context=MerkleContext{tree_type:0,tree:Address::new_from_array(pda::tree(0).to_bytes())};
    inputs.iter().map(|n|{let i=n.leaf_index as usize;let w=t.nf.get_non_inclusion_proof(&BigUint::from_bytes_be(&n.nullifier)).unwrap();
        SpendProof{state:MerkleProof{leaf:n.utxo_hash,merkle_context:context.clone(),path:t.st.get_proof_of_leaf(i,true).unwrap().to_vec(),leaf_index:i as u64,root:t.st.root(),root_seq:0,root_index:history.try_into().unwrap()},
            nullifier:NonInclusionProof{leaf:n.nullifier,merkle_context:context.clone(),path:w.merkle_proof.to_vec(),low_element:w.leaf_lower_range_value,low_element_index:w.leaf_index as u64,high_element:w.leaf_higher_range_value,high_element_index:0,root:nf_root,root_seq:0,root_index:0}}}).collect()
}
/// The local shielded pool prover. It must hold the pinned proving keys.
fn local_prover()->ProverClient{
    let prover=ProverClient::local();prover.check_proving_keys().expect("pinned local prover keys");prover
}
/// One proof on the signer rail of a ring: every owner signs the transaction.
fn prove_signer(prover:&ProverClient,built:&RingTransferProofResult)->TransactProof{
    let proof=prover.prove_transfer_ring(&built.inputs).expect("the local prover returned no ring proof on the owner-signed rail (transfer_ring)");ProofCompressed::try_from(proof).unwrap().to_transact_proof()
}
/// One proof on the anonymous rail of a ring: the hidden owner's signature is verified inside the proof.
fn prove_anonymous(prover:&ProverClient,built:&AnonymousRingEddsaProofResult)->(TransactProof,Bsb22Commitment){
    let proof=prover.prove(&built.inputs).expect("the local prover returned no ring proof on the anonymous rail (transfer_eddsa_ring)");ProofCompressed::try_from(proof).unwrap().into_committed_transact_parts().unwrap()
}
/// Proves a ring transaction for the tree as it is and returns the pool's instruction data. With a hidden owner the
/// proof is on the anonymous rail and that owner signs nothing on the ledger; without one it is on the signer rail.
fn prove_ring(prover:&ProverClient,proof_inputs:&SppProofInputs,spends:&[SpendProof],hidden:Option<&Wallet>,keys:&Keys)->TransactIxData{
    let ring=Address::new_from_array(RING);let shape=proof_inputs.check_shape().unwrap();let shape=Shape::new(shape.n_inputs(),shape.n_outputs());let external=&proof_inputs.external_data;
    let inputs=attach_input_proofs(proof_inputs.input_utxos.clone(),spends,&[]).unwrap();let (n_in,n_out,n_slots)=(shape.n_inputs() as u8,shape.n_outputs() as u8,N_PUBLIC_SLOTS as u8);
    let (proof,circuit,nullifiers,indexes,private_tx_hash,tree_contexts)=match hidden{
        None=>{
            let mut built=RingTransferProver{blinding_seed:proof_inputs.blinding_seed,output_tree_id:proof_inputs.output_tree_id,inputs,outputs:proof_inputs.output_utxos.clone(),external_data:external.clone(),public_transfers:proof_inputs.public_transfers().unwrap(),
                signer_pk_hashes:proof_inputs.signer_pk_hashes(shape.signer_width()).unwrap(),allow_dummy_inputs:true,ring_program_id:Some(ring),shape}.build().unwrap();
            keys.complete_inputs(&mut built.inputs.inputs).unwrap();let proof=prove_signer(prover,&built);
            (proof,CircuitId::ConfidentialRingEddsa(n_in,n_out,n_slots),built.nullifiers,built.input_tree_indexes,built.private_tx_hash,built.tree_contexts)
        }
        Some(owner)=>{
            let mut built=AnonymousRingEddsaProver{blinding_seed:proof_inputs.blinding_seed,output_tree_id:proof_inputs.output_tree_id,inputs,outputs:proof_inputs.output_utxos.clone(),external_data:external.clone(),public_transfers:proof_inputs.public_transfers().unwrap(),
                signer_pk_hashes:anonymous_signer_pk_hashes(proof_inputs,&owner.keys.signing_pubkey()).unwrap(),allow_dummy_inputs:true,owner:(&owner.keys.signing_key).into(),ring_program_id:Some(ring),shape}.build().unwrap();
            keys.complete_inputs(&mut built.inputs.transfer.inputs).unwrap();assert!(built.default_owner_tag.is_none(),"a ring spend publishes no owner");let (proof,commitment)=prove_anonymous(prover,&built);
            (proof,CircuitId::AnonymousRingEddsa(n_in,n_out,n_slots,AnonymousRingEddsaProofData{bsb22_commitment:commitment,default_owner_tag:None}),built.nullifiers,built.input_tree_indexes,built.private_tx_hash,built.tree_contexts)
        }
    };
    TransactIxData{proof,expiry_unix_ts:external.expiry_unix_ts,private_tx_hash,circuit,inputs:input_utxos_from_nullifiers(&nullifiers,&indexes).unwrap(),tree_contexts,interface_transfers:external.interface_transfers.iter().map(|t|t.interface_transfer()).collect(),
        data_hash:external.data_hash,ring_data_hash:external.ring_data_hash,tx_viewing_pk:external.tx_viewing_pk,salt:external.salt,outputs:external.outputs.clone(),messages:external.messages.clone()}
}
/// One application proof, made by the sealed circuit tool in the folder of the relation's build, under the seeded
/// test key that folder holds. The witness is written to `work`, with every private value in it; the proof comes
/// back as the 256 bytes the program verifies, with the statement the tool proved behind them. The witness file is
/// removed once the proof is made, also when the tool refuses it.
fn application_proof(xark:&Path,circuit:&Path,work:&Path,name:&str,witness_json:&str,crate_name:&str,fields:usize)->Result<Vec<u8>,String>{
    fs::create_dir_all(work).map_err(|e|e.to_string())?;let json=work.join(format!("{name}.json"));fs::write(&json,witness_json).map_err(|e|e.to_string())?;
    let (proofs,export)=(work.join(format!("{name}.proof")),work.join(format!("{name}.export")));for d in [&proofs,&export]{if d.exists(){fs::remove_dir_all(d).map_err(|e|e.to_string())?;}}
    let run=|args:&[&std::ffi::OsStr]|->Result<(),String>{
        let out=std::process::Command::new(xark).args(args).current_dir(circuit).stdin(std::process::Stdio::null()).output().map_err(|e|format!("the circuit tool did not start: {e}"))?;
        if out.status.success(){Ok(())}else{Err(format!("the circuit tool refused {name}: {}",String::from_utf8_lossy(&out.stderr).lines().rev().find(|l|!l.trim().is_empty()).unwrap_or("").trim()))}
    };
    let (proof,public)=(proofs.join("proof.bin"),proofs.join("public_inputs.bin"));
    if let Err(why)=run(&["prove".as_ref(),"--inputs".as_ref(),json.as_os_str(),"--out".as_ref(),proofs.as_os_str()]){let _=fs::remove_file(&json);return Err(why)}
    run(&["export".as_ref(),"--proof".as_ref(),proof.as_os_str(),"--public-inputs".as_ref(),public.as_os_str(),"--out".as_ref(),export.as_os_str(),"--crate-name".as_ref(),crate_name.as_ref()])?;
    // The witness holds every private value of the transition: it is not kept once the proof exists.
    fs::remove_file(&json).map_err(|e|e.to_string())?;
    let wire=fs::read(export.join("instruction_data.bin")).map_err(|e|e.to_string())?;
    if wire.len()!=PROOF_BYTES+32*fields{return Err(format!("{name}: the circuit tool exported {} bytes",wire.len()))}Ok(wire)
}

// ---------------------------------------------------------------------------------------------------------------
// Reading the ledger.
// ---------------------------------------------------------------------------------------------------------------
/// What an output slot of a ring transaction opens to under a viewing key: the asset, the amount, the blinding and
/// the ring data it carries, if any. None if the key does not open it or what it opens to is no note of this ring.
/// The ciphertext follows the 33 bytes in which the stock builder names the recipient; nobody needs them.
struct Slot{mint:Mint,amount:u64,blinding:[u8;32],terms:Option<Vec<u8>>}
fn open_slot(viewer:&ShieldedKeypair,mints:&[Mint],d:&TransactIxData,slot:usize)->Option<Slot>{
    let body=d.outputs.get(slot)?.data.as_ref()?;if body.len()<BODY_KEY.end||(body[0],u32::from_le_bytes(body[1..5].try_into().unwrap()) as usize,body[5])!=(1,body.len()-5,4){return None}
    let plain=viewer.decrypt_utxo(&body[BODY_KEY.end..],&X25519Pubkey::from_bytes(d.tx_viewing_pk).ok()?,d.salt,slot as u32).ok()?;
    let x=ConfidentialOutputPlaintext::deserialize(&plain).ok()?;
    let mint=*mints.iter().find(|m|m.asset_id==x.asset_id)?;if x.ring_program_id!=Some(Address::new_from_array(RING))||!in_field(&x.blinding){return None}
    let terms=match (x.data.records.len(),x.data.ring_data()){(0,_)=>None,(1,Some(b))=>Some(b.to_vec()),_=>return None};
    Some(Slot{mint,amount:x.amount,blinding:x.blinding,terms})
}
/// What a holder of a viewing key does with an output slot of a ring transaction: try the key, and keep the slot if
/// the opening it yields recomputes the published commitment as a note of `owner`. A wallet scans for itself; the
/// service scans for a market's address with the viewing key the market's notes are encrypted to. A note that
/// carries an order is recognised with one of the addresses the scanner knows: the order's terms are in the note,
/// the address it pays is only committed to. Returns the note and the order it carries, if any.
#[allow(clippy::too_many_arguments)]
fn scan(viewer:&ShieldedKeypair,owner:&ShieldedAddress,key:Option<&NullifierKey>,known:&[ShieldedAddress],mints:&[Mint],d:&TransactIxData,slot:usize,index:u64)->Option<(WalletUtxo,Option<Order>)>{
    let s=open_slot(viewer,mints,d,slot)?;
    let orders:Vec<Option<Order>>=match &s.terms{None=>vec![None],Some(b)=>known.iter().filter_map(|a|Order::read(b,a)).map(Some).collect()};
    orders.into_iter().map(|order|(note(owner,key,s.mint,s.amount,index,s.blinding,order.as_ref()),order)).find(|(n,_)|n.utxo_hash==d.outputs[slot].utxo_hash)
}
/// What the body of a public order holds for the service: the blinding its maker chose, the terms, and the address
/// to pay. Encrypted to the market's viewing key under a key of this deposit alone.
fn order_body(blinding:&[u8;32],order:&Order)->Vec<u8>{let mut b=blinding.to_vec();b.extend_from_slice(&order.terms());b.extend_from_slice(&order.pay.to_bytes());assert_eq!(b.len(),32+TERMS_BYTES+ADDRESS_BYTES);b}
/// What the body of a creation deposit holds for the service: the blinding of the note, and nothing else. With it
/// the service can prove the opening, and the creator never holds a key of the market.
fn creation_body(blinding:&[u8;32])->Vec<u8>{blinding.to_vec()}
/// One entry of a ring deposit as the instruction publishes it.
struct Entry<'a>{amount:u64,ring_data_hash:&'a [u8;32],owner_utxo:&'a [u8;32],body:&'a EncryptedRingDepositData}
fn open_entry(viewer:&ShieldedKeypair,e:&Entry)->Option<Vec<u8>>{
    if e.body.ciphertext.is_empty(){return None}
    viewer.viewing_key.decrypt_ring_deposit(&e.body.ciphertext,&X25519Pubkey::from_bytes(e.body.tx_viewing_pk).ok()?,e.body.salt).ok()
}
/// Whatever reads bytes somebody else wrote may meet bytes nobody foresaw. A reading that fails found nothing.
fn guarded<T>(read:impl FnOnce()->Option<T>)->Option<T>{std::panic::catch_unwind(std::panic::AssertUnwindSafe(read)).ok().flatten()}
/// What the service does with the opened body of a deposit that carries ring data: keep the note if the blinding,
/// the terms and the address in it recompute what the deposit publishes: the hash its ring data commits to and the
/// hidden owner. The amount and the asset of a deposit are public.
fn scan_deposit(plain:&[u8],owner:&ShieldedAddress,mint:Mint,e:&Entry,index:u64)->Option<(WalletUtxo,Order)>{
    if plain.len()!=32+TERMS_BYTES+ADDRESS_BYTES{return None}
    let blinding:[u8;32]=plain[..32].try_into().unwrap();let to=ShieldedAddress::from_bytes(plain[32+TERMS_BYTES..].try_into().unwrap()).ok()?;
    let order=Order::read(&plain[32..32+TERMS_BYTES],&to)?;if !in_field(&blinding)||!sound(&to)||order.hash()!=*e.ring_data_hash{return None}
    if owner_utxo_hash(&owner.owner_hash().ok()?,&blinding).ok()?!=*e.owner_utxo{return None}
    let key=market_key();Some((note(owner,Some(&key),mint,e.amount,index,blinding,Some(&order)),order))
}
/// A creation deposit: a plain note of the market's address whose body is its blinding.
fn scan_creation(plain:&[u8],owner:&ShieldedAddress,mint:Mint,e:&Entry,index:u64)->Option<WalletUtxo>{
    let blinding:[u8;32]=plain.try_into().ok()?;
    if !in_field(&blinding)||*e.ring_data_hash!=[0;32]||owner_utxo_hash(&owner.owner_hash().ok()?,&blinding).ok()?!=*e.owner_utxo{return None}
    let key=market_key();Some(note(owner,Some(&key),mint,e.amount,index,blinding,None))
}
/// An address is used only if both of its hashes exist: 99 bytes that parse as an address need not be one.
fn sound(a:&ShieldedAddress)->bool{a.owner_hash().is_ok()&&a.address_hash().is_ok()}
/// The body of a deposit entry for the market's viewing key: encrypted under a key of this deposit alone, which its
/// maker derives from her own viewing key and a context only she uses once.
fn deposit_body(maker:&ShieldedKeypair,context:&[u8;32],to:&ShieldedAddress,salt:[u8;16],body:&[u8])->EncryptedRingDepositData{
    let key=maker.get_transaction_viewing_key(context).unwrap();
    EncryptedRingDepositData{tx_viewing_pk:*key.pubkey().as_bytes(),salt,ciphertext:key.encrypt_ring_deposit(&to.viewing_pubkey,body,salt).unwrap()}
}

// ---------------------------------------------------------------------------------------------------------------
// The instructions of the GHOST program of V49B.
// ---------------------------------------------------------------------------------------------------------------
/// The addresses every instruction names.
#[derive(Clone)]
struct Env{app:Pubkey,spp:Pubkey,sys:Pubkey,tree:Pubkey,sol:Pubkey,token:Pubkey,ring_auth:Pubkey,config:Pubkey}
fn env()->Env{let app=Pubkey::new_from_array(RING);Env{app,spp:Pubkey::new_from_array(SHIELDED_POOL_PROGRAM_ID),sys:Pubkey::default(),tree:pda::tree(0),sol:pda::sol_interface(),token:pda::spl_token_program_id(),ring_auth:pda::ring_auth(&app).0,config:pda::protocol_config()}}
fn stage_key(e:&Env,owner:&Pubkey,digest:&[u8;32])->Pubkey{Pubkey::find_program_address(&[ST_SEED,owner.as_ref(),digest],&e.app).0}
fn digest_of(payload:&[u8])->[u8;32]{Sha256::hash(payload).unwrap()}
/// `first` are the bytes of the payload that come with the stage's opening: none, or up to a chunk.
fn begin(e:&Env,owner:&Pubkey,digest:&[u8;32],expiry:u64,len:usize,first:&[u8])->Instruction{
    let mut data=vec![5];data.extend_from_slice(digest);data.extend_from_slice(&expiry.to_le_bytes());data.extend_from_slice(&u16::try_from(len).unwrap().to_le_bytes());data.extend_from_slice(first);
    Instruction{program_id:e.app,accounts:vec![AccountMeta::new(*owner,true),AccountMeta::new(stage_key(e,owner,digest),false),AccountMeta::new_readonly(e.sys,false)],data}
}
fn write(e:&Env,owner:&Pubkey,digest:&[u8;32],offset:usize,chunk:&[u8])->Instruction{
    let mut data=vec![6];data.extend_from_slice(digest);data.extend_from_slice(&u16::try_from(offset).unwrap().to_le_bytes());data.extend_from_slice(chunk);
    Instruction{program_id:e.app,accounts:vec![AccountMeta::new(*owner,true),AccountMeta::new(stage_key(e,owner,digest),false)],data}
}
fn cancel(e:&Env,owner:&Pubkey,digest:&[u8;32])->Instruction{let mut data=vec![7];data.extend_from_slice(digest);Instruction{program_id:e.app,accounts:vec![AccountMeta::new(*owner,true),AccountMeta::new(stage_key(e,owner,digest),false)],data}}
/// A door's payload: the application proof, then the pool's ring_transact data.
fn payload(proof:&[u8],spp:&[u8])->Vec<u8>{assert_eq!(proof.len(),PROOF_BYTES);let mut p=proof.to_vec();p.extend_from_slice(spp);p}
/// The instructions that stage a payload: the stage is opened with the first chunk, and the rest follows in order.
fn staging(e:&Env,owner:&Pubkey,pay:&[u8],expiry:u64)->Vec<Instruction>{
    let digest=digest_of(pay);let head=pay.len().min(CHUNK);let mut v=vec![begin(e,owner,&digest,expiry,pay.len(),&pay[..head])];
    for (i,chunk) in pay[head..].chunks(CHUNK).enumerate(){v.push(write(e,owner,&digest,head+i*CHUNK,chunk));}v
}
/// The pool's ring_transact accounts as its SDK lists them for the ring: payer, output tree, pool program, system,
/// the ring's address, input tree, one nullifier record per input, then the owners that sign.
fn pool_accounts(e:&Env,payer:&Pubkey,owners:Vec<Pubkey>,data:&TransactIxData)->Vec<AccountMeta>{
    let ix=spr_instruction::instruction::RingTransact{payer:*payer,input_trees:vec![e.tree],output_tree:e.tree,ring_program_id:e.app,owner_signers:owners,interface_transfer_accounts:vec![],data:data.clone()}.instruction();
    assert_eq!((ix.program_id,ix.data[0]),(e.app,tag::RING_TRANSACT));assert!(!ix.accounts.iter().any(|k|k.pubkey==e.ring_auth&&k.is_signer),"the ring's address signs no transaction");ix.accounts
}
/// The plain transact door: the pool's instruction behind the door's byte. `owners` are the owners named as signers.
fn plain_door(e:&Env,payer:&Pubkey,owners:Vec<Pubkey>,data:&TransactIxData)->Instruction{
    let mut d=vec![3,tag::RING_TRANSACT];d.extend_from_slice(&data.serialize().unwrap());Instruction{program_id:e.app,accounts:pool_accounts(e,payer,owners,data),data:d}
}
/// The pool accounts of a door: the market's address is named as the owner that signs, and its flag is cleared. A
/// program address cannot sign a transaction; only the program can raise the flag again.
fn door_accounts(e:&Env,payer:&Pubkey,market:&Pubkey,data:&TransactIxData)->Vec<AccountMeta>{
    let mut accounts=pool_accounts(e,payer,vec![*market],data);let n=accounts.iter_mut().filter(|k|k.pubkey==*market).map(|k|k.is_signer=false).count();assert_eq!(n,1,"the market's address is among the owners once");accounts
}
/// What a market door instruction carries of a statement: successor, phase after, slot window, next key commitment,
/// checkpoint and result. Everything else the program writes itself.
fn fresh_of(public:&[u8])->Vec<u8>{
    assert_eq!(public.len(),FIELDS*32);let at=|i:usize|&public[32*i..32*i+32];let small=|i:usize|{assert!(at(i)[8..].iter().all(|v|*v==0));&at(i)[..8]};
    let mut d=at(AT_SUCCESSOR).to_vec();d.push(small(AT_PHASE+1)[0]);assert!(small(AT_PHASE+1)[1..].iter().all(|v|*v==0));d.extend_from_slice(small(AT_VERSION+1));d.extend_from_slice(small(AT_VERSION+2));d.extend_from_slice(at(AT_KEY+1));
    d.extend_from_slice(&public[32*AT_CHECKPOINT..]);assert_eq!(d.len(),FRESH);d
}
/// The market door: the market, whoever delivers, the pool's accounts after the payer, the stage.
fn market_door(e:&Env,market:&Pubkey,payer:&Pubkey,digest:&[u8;32],fresh:&[u8],pool:&[AccountMeta])->Instruction{
    assert_eq!(pool[0].pubkey,*payer);let mut data=vec![8];data.extend_from_slice(digest);data.extend_from_slice(fresh);
    let mut accounts=vec![AccountMeta::new(*market,false)];accounts.extend_from_slice(pool);accounts.push(AccountMeta::new(stage_key(e,payer,digest),false));Instruction{program_id:e.app,accounts,data}
}
/// The refund door: whoever delivers, the pool's accounts after the payer, the stage. It names a mint, not a market.
fn refund_door(e:&Env,payer:&Pubkey,digest:&[u8;32],mint:&[u8;32],not_before:u64,result:&[u8],pool:&[AccountMeta])->Instruction{
    assert_eq!(pool[0].pubkey,*payer);let mut data=vec![9];data.extend_from_slice(digest);data.extend_from_slice(mint);data.extend_from_slice(&not_before.to_le_bytes());data.extend_from_slice(result);assert_eq!(data.len(),105);
    let mut accounts=pool.to_vec();accounts.push(AccountMeta::new(stage_key(e,payer,digest),false));Instruction{program_id:e.app,accounts,data}
}
/// The create market instruction: the fee tier, the creator's owner hash, the state the market will be opened from
/// (its hash and the two notes she deposits), then name, symbol and link.
#[allow(clippy::too_many_arguments)]
fn create(e:&Env,market:&Pubkey,creator:&Pubkey,mint:&Pubkey,bps:u16,owner_hash:&[u8;32],prior:&[u8;32],anchors:&[[u8;32];2],name:&[u8],symbol:&[u8],link:&[u8])->Instruction{
    let mut data=vec![4];data.extend_from_slice(&bps.to_le_bytes());data.extend_from_slice(owner_hash);data.extend_from_slice(prior);data.extend_from_slice(&anchors[0]);data.extend_from_slice(&anchors[1]);
    data.extend_from_slice(&[name.len() as u8,symbol.len() as u8,link.len() as u8]);data.extend_from_slice(name);data.extend_from_slice(symbol);data.extend_from_slice(link);
    Instruction{program_id:e.app,accounts:vec![AccountMeta::new(*market,false),AccountMeta::new(*creator,true),AccountMeta::new(*mint,false),AccountMeta::new_readonly(e.token,false),AccountMeta::new_readonly(e.sys,false)],data}
}
/// A ring deposit through the deposit door.
fn deposit(e:&Env,depositor:Pubkey,entries:Vec<RingAssetDeposit>)->Instruction{
    let ix=RingDeposit{tree:e.tree,depositor,ring_program_id:e.app,deposits:entries}.instruction().unwrap();assert_eq!((ix.program_id,ix.data[0]),(e.app,tag::RING_DEPOSIT));
    assert_eq!(ix.accounts.iter().filter(|x|x.is_signer).map(|x|x.pubkey).collect::<Vec<_>>(),vec![depositor]);let mut data=vec![2];data.extend_from_slice(&ix.data);Instruction{program_id:e.app,accounts:ix.accounts,data}
}
/// Where two byte strings first differ, if they do.
fn differ(a:&[u8],b:&[u8])->Option<usize>{if a.len()!=b.len(){return Some(a.len().min(b.len()))}a.iter().zip(b).position(|(x,y)|x!=y)}

// ---------------------------------------------------------------------------------------------------------------
// The lines the service and whoever runs it exchange. One instruction is one line: program, data, then each account
// as its address and two flags (signer, writable).
// ---------------------------------------------------------------------------------------------------------------
fn ix_line(ix:&Instruction)->String{
    let metas:Vec<String>=ix.accounts.iter().map(|m|format!("{}:{}{}",hex(m.pubkey.as_ref()),u8::from(m.is_signer),u8::from(m.is_writable))).collect();
    format!("{} {} {}",hex(ix.program_id.as_ref()),if ix.data.is_empty(){"-".to_string()}else{hex(&ix.data)},metas.join(","))
}
fn ix_of(line:&str)->Option<Instruction>{
    let mut p=line.split(' ');let program_id=Pubkey::new_from_array(unhex32(p.next()?)?);let d=p.next()?;let data=if d=="-"{vec![]}else{unhex(d)?};let m=p.next().unwrap_or("");if p.next().is_some(){return None}
    let accounts=m.split(',').filter(|x|!x.is_empty()).map(|x|{let (k,fl)=x.split_once(':')?;let fl=fl.as_bytes();if fl.len()!=2||fl.iter().any(|c|*c!=b'0'&&*c!=b'1'){return None}
        Some(AccountMeta{pubkey:Pubkey::new_from_array(unhex32(k)?),is_signer:fl[0]==b'1',is_writable:fl[1]==b'1'})}).collect::<Option<Vec<_>>>()?;
    Some(Instruction{program_id,accounts,data})
}

// ---------------------------------------------------------------------------------------------------------------
// Transactions of version 1, and the doors that carry their payload (V52A).
// ---------------------------------------------------------------------------------------------------------------
/// What every transaction of this gate offers for a compute unit, in millionths of a lamport. A transaction of
/// version 1 names the lamports for the whole of it: the units it asks for times this price, rounded up.
const PRICE:u64=1_000;
/// The account data a transaction may load, as the pool's SDK writes it into every transaction: the runtime's
/// ceiling. A header of version 1 that leaves it out is read as zero.
const LOADED:u32=64*1024*1024;
/// What the header of a version 1 transaction of this gate says is in it: the priority fee (two bits), the compute
/// unit limit, and the limit on loaded account data.
const CONFIG:u32=0b1111;
/// The compute units a transaction asks for, by the one instruction it carries: what V51A measured with the
/// released pool program and room above it, since the units an instruction takes vary with the addresses it
/// derives; far less than the 1,400,000 a transaction may ask for. A door that carries its payload asks for what a
/// door with a stage asks for.
fn units_of(ix:&Instruction)->u32{
    // Sent to the pool itself, with no program of GHOST in between: a deposit of the default ring does the pool's
    // work of a deposit; anything else of this run does none.
    if ix.program_id.to_bytes()==SHIELDED_POOL_PROGRAM_ID{return if ix.data.first()==Some(&tag::DEPOSIT){200_000}else{60_000}}
    if ix.program_id.to_bytes()!=RING{return 60_000}
    match ix.data.first(){Some(8|24)=>500_000,Some(9|25)=>350_000,Some(3)=>280_000,Some(2)=>200_000,_=>60_000}
}
/// What a transaction of this gate offers above the fee of its signature, in lamports.
fn priority_of(ix:&Instruction)->u64{(u64::from(units_of(ix))*PRICE).div_ceil(1_000_000)}
/// What a transaction of this gate costs its signer: 5,000 lamports for the one signature, and what it offers.
fn fee_of(ix:&Instruction)->u64{5_000+priority_of(ix)}
/// The market door that carries its payload (24: the door's byte with sixteen added): the market, whoever
/// delivers, the pool's accounts after the payer. What a staged door carries after its digest, then the payload
/// itself. One transaction is the whole delivery.
fn market_door_with(e:&Env,market:&Pubkey,payer:&Pubkey,fresh:&[u8],pay:&[u8],pool:&[AccountMeta])->Instruction{
    assert_eq!(pool[0].pubkey,*payer);assert_eq!(fresh.len(),FRESH);let mut data=vec![24];data.extend_from_slice(fresh);data.extend_from_slice(pay);
    let mut accounts=vec![AccountMeta::new(*market,false)];accounts.extend_from_slice(pool);Instruction{program_id:e.app,accounts,data}
}
/// The refund door that carries its payload (25): whoever delivers, the pool's accounts after the payer.
fn refund_door_with(e:&Env,payer:&Pubkey,mint:&[u8;32],not_before:u64,result:&[u8],pay:&[u8],pool:&[AccountMeta])->Instruction{
    assert_eq!(pool[0].pubkey,*payer);let mut data=vec![25];data.extend_from_slice(mint);data.extend_from_slice(&not_before.to_le_bytes());data.extend_from_slice(result);assert_eq!(data.len(),73);data.extend_from_slice(pay);
    Instruction{program_id:e.app,accounts:pool.to_vec(),data}
}
/// The payload a door carries, wherever in its data it begins: after the byte and what is new for a market door,
/// after the byte, the mint, the first slot and the result for a refund door. None for any other instruction.
fn carried(data:&[u8])->Option<&[u8]>{match data.first(){Some(24)=>data.get(1+FRESH..),Some(25)=>data.get(73..),_=>None}}
/// One transaction of version 1, the format the pool's SDK and the wallets of the network use: at most 4,096 bytes
/// and 64 addresses, no instruction for the compute budget, since the header says what the transaction may use.
/// It carries one instruction and is signed by the one wallet that pays for it. After the version byte: the three
/// counts of the header, what the header configures, a recent blockhash, the number of instructions and of
/// addresses, the addresses (the payer first, then what is written to, then what is only read, each group in the
/// order of the addresses themselves, as the network's own message compiler puts them), the configured values,
/// the instruction's header (program, number of accounts, length of data), its accounts and its data. The
/// signature follows the message.
fn signed(seed:&[u8;32],ix:&Instruction,blockhash:&[u8;32])->Vec<u8>{
    let k=Keypair::new_from_array(*seed);let mut keys:Vec<(Pubkey,bool,bool)>=vec![(k.pubkey(),true,true)];
    for (key,signer,writable) in ix.accounts.iter().map(|m|(m.pubkey,m.is_signer,m.is_writable)).chain(std::iter::once((ix.program_id,false,false))){
        match keys.iter_mut().find(|x|x.0==key){Some(x)=>{x.1|=signer;x.2|=writable;}None=>keys.push((key,signer,writable))}
    }
    assert!(keys.iter().filter(|x|x.1).count()==1,"one wallet signs a transaction of this gate, and it pays");
    let group=|f:(bool,bool)|{let mut g:Vec<Pubkey>=keys.iter().filter(|x|(x.1,x.2)==f).map(|x|x.0).collect();g.sort();g};
    let order:Vec<Pubkey>=[(true,true),(false,true),(false,false)].into_iter().flat_map(group).collect();
    let at=|key:&Pubkey|order.iter().position(|x|x==key).unwrap() as u8;
    assert!(order.len()<=64&&ix.accounts.len()<=255&&ix.data.len()<=usize::from(u16::MAX),"a transaction of version 1 names at most 64 addresses");
    let mut m=vec![0x81,1,0,keys.iter().filter(|x|!x.1&&!x.2).count() as u8];m.extend_from_slice(&CONFIG.to_le_bytes());m.extend_from_slice(blockhash);m.push(1);m.push(order.len() as u8);
    for key in &order{m.extend_from_slice(key.as_ref());}
    m.extend_from_slice(&priority_of(ix).to_le_bytes());m.extend_from_slice(&units_of(ix).to_le_bytes());m.extend_from_slice(&LOADED.to_le_bytes());
    m.push(at(&ix.program_id));m.push(ix.accounts.len() as u8);m.extend_from_slice(&(ix.data.len() as u16).to_le_bytes());
    for a in &ix.accounts{m.push(at(&a.pubkey));}m.extend_from_slice(&ix.data);
    let signature=k.sign_message(&m);let mut t=m;t.extend_from_slice(signature.as_ref());
    assert!(t.len()<=4096,"a transaction of version 1 holds 4096 bytes; this one has {}",t.len());t
}
/// Reads a transaction of that shape back: its signature, who pays, the units it asks for, the lamports it
/// offers, and its instruction, each account with what the transaction lets be done with it.
fn unsigned(t:&[u8])->Option<([u8;64],Pubkey,u32,u64,Instruction)>{
    if t.len()>4096||t.len()<4+4+32+2+64||t[0]!=0x81||t[1]!=1||t[2]!=0||t[4..8]!=CONFIG.to_le_bytes(){return None}
    let m=&t[..t.len()-64];let signature:[u8;64]=t[t.len()-64..].try_into().ok()?;let read_only=usize::from(m[3]);
    if m[40]!=1{return None}let n=usize::from(m[41]);if n<2||n>64||read_only>n-1{return None}let mut at=42;
    let keys:Vec<Pubkey>=(0..n).map(|i|m.get(at+32*i..at+32*i+32).map(|k|Pubkey::new_from_array(k.try_into().unwrap()))).collect::<Option<_>>()?;at+=32*n;
    let priority=u64::from_le_bytes(m.get(at..at+8)?.try_into().ok()?);let units=u32::from_le_bytes(m.get(at+8..at+12)?.try_into().ok()?);if m.get(at+12..at+16)?!=LOADED.to_le_bytes(){return None}at+=16;
    let program=*keys.get(usize::from(*m.get(at)?))?;let count=usize::from(*m.get(at+1)?);let len=usize::from(u16::from_le_bytes(m.get(at+2..at+4)?.try_into().ok()?));at+=4;
    let accounts=(0..count).map(|i|{let j=usize::from(*m.get(at+i)?);Some(AccountMeta{pubkey:*keys.get(j)?,is_signer:j==0,is_writable:j<n-read_only})}).collect::<Option<Vec<_>>>()?;at+=count;
    let data=m.get(at..at+len)?.to_vec();if at+len!=m.len(){return None}
    Some((signature,keys[0],units,priority,Instruction{program_id:program,accounts,data}))
}
