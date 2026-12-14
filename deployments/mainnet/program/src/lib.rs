//! GHOST V49B: revision 5, the ring; revision 7 since V62A. This build is for one address and one platform.
//!
//! This program is a ring of the shielded pool: every note that carries its id moves only in a pool transaction
//! this program has signed with the ring's address. It lends that signature to three things, and each is a door.
//!   - The plain doors. A deposit into the ring, and a transaction in which every owner authorizes her own notes,
//!     by signing or inside the proof. This is how a trader makes an order: a note that a market's address owns and
//!     that commits, in its ring data, to her terms and to the address to pay. Of a deposit the program asks
//!     nothing more than the pool does. Of such a transaction it asks two things more, so that a token that is in
//!     the ring stays in it: no token moves in the open, in or out, and no output is marked as a note of the
//!     pool's default ring, where this program has no say. Lamports may move in the open.
//!   - The market door. A market's address owns its two reserve notes and every order made out to it, and it has no
//!     key: its nullifier secret is the public constant zero. It signs only here, for one pool transaction, after
//!     a proof of the market relation of V49A has verified for exactly that transaction and exactly the state this
//!     program stored: the opening, the fill of an order at the pool's price and within the order's limit, or the
//!     payment of the fees owed to the creator or to the platform.
//!   - The refund door. For an order nobody filled by its last slot, a market's address signs the pool transaction
//!     that pays the whole order back to the address the order names, after a proof of the refund relation of
//!     V49A has verified for exactly that transaction. No state of the market is read or written, and no key of
//!     the market or of whoever runs it is involved: the way back is the maker's own.
//! A market's address signs nowhere else. There is no operator key, administrator, pause, upgrade hook, fee switch
//! or fallback path.
//!
//! One market per mint, any number of markets. A market is the account at [b"ghost-v49-market", mint].
//!
//! Who decides what:
//!   - Whoever holds the mint authority of a mint with the whole fixed supply creates its market and gives the
//!     authority up in the same instruction. The creator names the fee tier (2%, 3% or 4%), the shielded address
//!     her 30% of every fee is paid to, the state she will open the market from (its hash and the two notes she
//!     deposits for the market's address: the whole supply and one lamport), and the name, the symbol and the
//!     metadata link of the launch form.
//!   - The platform's shielded address is fixed in this build and is the same for every market.
//!   - The creator alone opens the market (the project owner's decision): the opening is the transition of
//!     version 0, and the door takes it only from the creator's own wallet.
//!   - After the opening the door asks for no signature at all, only for the proof: whoever holds the market's
//!     pool key can make one, and anybody may deliver it. What a proof can do is fixed by the relation.
//!
//! The statement of a market proof is not taken from whoever delivers it. The program writes it: the config, the
//! version, the phase, the state hash, the two reserve notes and the key commitment are the ones in the market's
//! account; the two new reserve notes and the private transaction hash are read from the pool transaction it is
//! about to sign; and only what is new comes with the instruction: the successor state hash, the phase after, the
//! slot window, the next key commitment, the encrypted checkpoint and the encrypted result. After the pool
//! returns, the account holds the successor.
//!
//! Instructions, by first data byte:
//!    1  register       [payer (signer), protocol config, ring address, system, pool program]
//!                      The pool's create_ring_config for this program, with a ring authority of zero.
//!    2  deposit        the pool's ring_deposit: its data from the second byte on, its accounts in its order
//!    3  transact       the pool's ring_transact, likewise, on a rail where owners authorize their own notes;
//!                      with no public transfer of a token, and no output marked for the pool's default ring
//!    4  create market  [market, creator (signer), mint, token program, system]
//!                      fee in basis points[2] creator's owner hash[32] state hash[32] supply note[32]
//!                      lamport note[32] name length[1] symbol length[1] link length[1] name symbol link
//!    5  stage begin    [owner (signer), stage, system]                 digest[32] expiry slot[8] length[2] bytes[0..=900]
//!    6  stage write    [owner (signer), stage]                         digest[32] offset[2] bytes[1..=900]
//!    7  stage cancel   [owner (signer), stage]                         digest[32]
//!    8  market door    [market, payer (signer), the pool's ring_transact accounts after its payer, stage]
//!                      digest[32] successor[32] phase after[1] first slot[8] last slot[8] next key
//!                      commitment[32] checkpoint[7 x 32] result[4 x 32]
//!    9  refund door    [payer (signer), the pool's ring_transact accounts after its payer, stage]
//!                      digest[32] mint[32] first slot[8] result[32]
//!   24  market door    [market, payer (signer), the pool's ring_transact accounts after its payer]
//!                      what 8 carries after its digest, then the payload itself
//!   25  refund door    [payer (signer), the pool's ring_transact accounts after its payer]
//!                      what 9 carries after its digest, then the payload itself
//! A door's payload is the proof (256 bytes), then the pool's ring_transact data. It does not fit a transaction of
//! the old format, which holds 1232 bytes: there it is staged first. A stage is named by its owner and the SHA-256
//! digest of its payload, expires within 32 slots and returns its rent when the door has passed or its owner
//! cancels it. A transaction of the newer format holds 4096 bytes: there the door carries its payload (24, 25: a
//! door's byte with sixteen added), and one transaction is the whole delivery. This is revision 6: revision 5 and
//! those two bytes.
//!
//! Revision 7 is revision 6 and two refusals at door 3. The tokens of a launch stay in the pool (the project
//! owner's decision). A token can leave a ring in two ways, and both go through door 3, because the ring's address
//! signs a transaction of a wallet's own notes nowhere else. One is a public transfer of a token: the door refuses
//! a transaction that names one (7405). The other makes no public transfer at all: the pool's ring circuits let a
//! transaction of a ring make a note of the pool's default ring, and the default ring spends and withdraws without
//! any ring's signature. The pool publishes the owner of an output if and only if the output's body is marked as
//! confidentially encrypted, and its circuits accept a real note of the default ring only where its owner is
//! published: so the door refuses a transaction with an output the pool would count as marked, by the pool's own
//! test (7406). The two doors of a market let neither through: they take no public transfer, and both relations
//! fix every note of their transaction to this ring. A deposit brings in and takes nothing out.
//!
//! Program id DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp: its own address, and its ring's. Both verifying keys come from a setup made in
//! parts. The platform's address is the one this build was made for.
// The entrypoint macro tests two cargo features that this crate does not define.
#![allow(unexpected_cfgs)]
// No guard stands here: this build is for the address and the platform named above, with the keys of a setup
// made in parts. What such keys are worth depends on who made them.
use solana_program::{account_info::AccountInfo,clock::Clock,entrypoint::ProgramResult,instruction::{AccountMeta,Instruction},program::invoke_signed,program_error::ProgramError,pubkey::Pubkey,rent::Rent,sysvar::Sysvar};
use ghost_state_verifier::{MARKET_FIELDS,REFUND_FIELDS,PROOF_BYTES,SETUP,verify_market,verify_refund};
use spr_interface::{SHIELDED_POOL_PROGRAM_ID,SPL_TOKEN_PROGRAM_ID,RING_AUTH_PDA_SEED,N_PUBLIC_SLOTS,instruction::{tag,instruction_data::transact::{TransactIxDataRef,CircuitId,is_confidential_encrypted_output}}};
solana_program::entrypoint!(process_instruction);

const ID:Pubkey=Pubkey::new_from_array([183,1,60,122,15,43,54,174,80,106,198,116,139,34,88,99,165,23,222,104,179,234,135,86,217,197,165,148,206,238,0,61]);
const POOL:Pubkey=Pubkey::new_from_array(SHIELDED_POOL_PROGRAM_ID);
const SYS:Pubkey=Pubkey::new_from_array([0;32]);
const TOKEN:Pubkey=Pubkey::new_from_array(SPL_TOKEN_PROGRAM_ID);
/// The ring as every note of it carries it: the hash of this program's id, a field element, little-endian. The
/// relations hold every note of a market to it.
const RING_FIELD:[u8;32]=[37,105,240,63,50,45,138,205,10,168,228,207,157,249,104,128,138,73,217,102,51,206,107,130,203,128,224,173,41,102,25,6];
/// The platform's shielded address as a note names its owner: the owner hash, little-endian. 70% of every fee is
/// owed to it. Fixed in the build: a creator cannot name another. In this build it is the address the build was
/// made for: the shielded address of the platform wallet in the values file.
const PLATFORM:[u8;32]=[2,242,154,2,42,220,95,134,117,28,33,165,103,132,153,149,33,45,186,245,215,180,91,168,70,92,145,116,5,107,162,24];
/// The order of the field the relations compute in, little-endian. A value at or above it is no field element.
const MODULUS:[u8;32]=[1,0,0,240,147,245,225,67,145,112,185,121,72,232,51,40,93,88,129,129,182,69,80,184,41,160,49,225,114,78,100,48];
/// The launch profile's supply, in base units of six decimals. The relation opens a market with exactly this.
const SUPPLY:u64=1_000_000_000_000_000;
const DECIMALS:u8=6;
const TIERS:[u64;3]=[200,300,400];
const POOL_SEED:&[u8]=b"ghost-v49-market";
const ST_SEED:&[u8]=b"ghost-v49-stage";
/// Market: magic | config, the 8 fields every statement of this market carries (market address, mint, ring, fee,
/// creator, platform) | version | phase | state hash | reserve notes, 2 fields | commitment of the pool key that
/// opens this state | nonce | ciphertext, 7 fields | slot of the last transition | slots of creation, opening and
/// graduation | bump | lengths of name, symbol and link | creator's wallet | mint | name | symbol | link.
/// Key commitment, nonce and ciphertext are the private checkpoint: fields 21, 19 and 22..28 of the statement.
const PM:&[u8;8]=b"GHOSTMK5";
const PLEN:usize=1008;
const P_CONFIG:usize=8;
const P_VERSION:usize=264;
const P_PHASE:usize=272;
const P_STATE:usize=280;
const P_ANCHORS:usize=312;
const P_KEY:usize=376;
const P_NONCE:usize=408;
const P_CIPHER:usize=440;
const P_SLOT:usize=664;
const P_CREATED:usize=672;
const P_OPENED:usize=680;
const P_GRADUATED:usize=688;
const P_BUMP:usize=696;
const P_LENGTHS:usize=697;
const P_CREATOR:usize=700;
const P_MINT:usize=732;
const P_NAME:usize=764;
const P_SYMBOL:usize=796;
const P_LINK:usize=806;
const NAME_MAX:usize=32;
const SYMBOL_MAX:usize=10;
const LINK_MAX:usize=200;
/// The statement of the market relation, 33 fields of 32 little-endian bytes after the proof: config 0..7, prior 8,
/// successor 9, phase 10..11, version 12, slot window 13..14, prior reserve notes 15..16, new reserve notes 17..18,
/// private transaction hash 19, prior and next key commitment 20..21, checkpoint 22..28, result 29..32.
const WIRE:usize=PROOF_BYTES+MARKET_FIELDS*32;
/// The statement of the refund relation, 6 fields: market address 0..1, ring 2, first slot 3, private transaction
/// hash 4, result 5.
const REFUND_WIRE:usize=PROOF_BYTES+REFUND_FIELDS*32;
/// What comes with a market door instruction after the digest: successor, phase after, first slot, last slot,
/// next key commitment, checkpoint, result.
const FRESH:usize=32+1+8+8+32+7*32+4*32;
/// Stage: magic | owner | digest | expiry slot | written | length, then the payload.
const ST_MAGIC:&[u8;8]=b"GHOSTST5";
const ST_HEADER:usize=84;
const ST_MAX:usize=2048;
const ST_CHUNK:usize=900;

fn err(n:u32)->ProgramError{ProgramError::Custom(n)}
fn wfield(w:&[u8],i:usize)->&[u8]{&w[PROOF_BYTES+i*32..PROOF_BYTES+(i+1)*32]}
/// A number as a field element on the wire.
fn fe(n:u64)->[u8;32]{let mut b=[0;32];b[..8].copy_from_slice(&n.to_le_bytes());b}
/// A field element of the pool's instruction data, big-endian there, as the wire carries it.
fn le(x:&[u8;32])->[u8;32]{let mut b=*x;b.reverse();b}
/// A 32-byte key as the two 16-byte limbs a statement carries it in.
fn limbs(key:&[u8;32])->[u8;64]{let mut out=[0;64];out[..16].copy_from_slice(&key[..16]);out[32..48].copy_from_slice(&key[16..]);out}
fn num(x:&[u8])->u64{u64::from_le_bytes(x.try_into().unwrap())}
/// Whether 32 little-endian bytes are a field element: a number below the field's order.
fn canonical(x:&[u8])->bool{
    for i in (0..32).rev(){if x[i]!=MODULUS[i]{return x[i]<MODULUS[i]}}false
}
fn auth_actor(a:&AccountInfo)->bool{a.is_signer&&a.is_writable&&!a.executable&&a.owner==&SYS&&a.data_len()==0}
/// Text as the launch form takes it: valid UTF-8 without control characters.
fn text(b:&[u8])->bool{core::str::from_utf8(b).is_ok_and(|s|!s.chars().any(char::is_control))}
/// A symbol as the launch form takes it: capital letters and digits.
fn ticker(b:&[u8])->bool{b.iter().all(|c|c.is_ascii_uppercase()||c.is_ascii_digit())}
/// Turns an empty system account at a program address into a zeroed account of `size` bytes owned by this program.
/// The payer tops it up to rent exemption; the address signs only its own allocation and assignment.
#[inline(never)]
fn alloc_raw<'a>(pid:&Pubkey,payer:&AccountInfo<'a>,target:&AccountInfo<'a>,system:&AccountInfo<'a>,size:usize,seeds:&[&[u8]])->ProgramResult{
    if !auth_actor(payer)||!target.is_writable||target.is_signer||target.executable||target.owner!=&SYS||target.data_len()!=0||target.key==payer.key||system.key!=&SYS||!system.executable{return Err(err(7426))}
    let before=target.lamports();let topup=Rent::get()?.minimum_balance(size).saturating_sub(before);if payer.lamports()<topup{return Err(err(7427))}
    if topup>0{let mut data=2u32.to_le_bytes().to_vec();data.extend_from_slice(&topup.to_le_bytes());let ix=Instruction{program_id:SYS,accounts:vec![AccountMeta::new(*payer.key,true),AccountMeta::new(*target.key,false)],data};invoke_signed(&ix,&[payer.clone(),target.clone(),system.clone()],&[])?;}
    let mut data=8u32.to_le_bytes().to_vec();data.extend_from_slice(&(size as u64).to_le_bytes());let ix=Instruction{program_id:SYS,accounts:vec![AccountMeta::new(*target.key,true)],data};invoke_signed(&ix,&[target.clone(),system.clone()],&[seeds])?;
    let mut data=1u32.to_le_bytes().to_vec();data.extend_from_slice(pid.as_ref());let ix=Instruction{program_id:SYS,accounts:vec![AccountMeta::new(*target.key,true)],data};invoke_signed(&ix,&[target.clone(),system.clone()],&[seeds])?;
    if target.owner!=pid||target.data_len()!=size||target.lamports()!=before.checked_add(topup).ok_or_else(||err(7427))?||target.try_borrow_data()?.iter().any(|v|*v!=0){return Err(err(7426))}Ok(())
}
/// Closes a stage and returns all its lamports to its owner.
#[inline(never)]
fn close(owner:&AccountInfo,target:&AccountInfo)->ProgramResult{
    let amount=target.lamports();let total=owner.lamports().checked_add(amount).ok_or_else(||err(7427))?;
    target.try_borrow_mut_data()?.fill(0);target.resize(0)?;**owner.try_borrow_mut_lamports()?=total;**target.try_borrow_mut_lamports()?=0;target.assign(&SYS);
    solana_program::msg!("GHOST_V49_RENT_RETURNED {}",amount);Ok(())
}

/// Calls the pool with `metas_from` in their order, raising the ring's address to a signer and, when a door has
/// opened for it, one market's address too: `market` is its mint, its bump and the address. Every other signer
/// flag is passed on as it came. An address of this program signs only when this program says so, so none may
/// arrive as a signer: not the ring's, not the market's, and no account this program owns.
#[inline(never)]
fn call_pool(pid:&Pubkey,metas_from:&[AccountInfo],infos:&[AccountInfo],data:Vec<u8>,market:Option<(&[u8],u8,&Pubkey)>)->ProgramResult{
    let (ring,rb)=Pubkey::find_program_address(&[RING_AUTH_PDA_SEED],pid);let door=|k:&Pubkey|market.is_some_and(|m|k==m.2);
    if !infos.iter().any(|a|a.key==&POOL&&a.executable)||metas_from.iter().filter(|a|a.key==&ring).count()!=1||metas_from.iter().any(|a|a.key==pid){return Err(err(7402))}
    if metas_from.iter().any(|a|a.is_signer&&(a.owner==pid||a.key==&ring||door(a.key))){return Err(err(7402))}
    // The market's address is passed as the pool's builder names an owner: a signer that is not written to.
    let metas=metas_from.iter().map(|a|{if door(a.key){AccountMeta::new_readonly(*a.key,true)}else{let signer=a.is_signer||a.key==&ring;if a.is_writable{AccountMeta::new(*a.key,signer)}else{AccountMeta::new_readonly(*a.key,signer)}}}).collect();
    let ix=Instruction{program_id:POOL,accounts:metas,data};let rb=[rb];
    match market{
        Some((mint,mb,_))=>{let mb=[mb];invoke_signed(&ix,infos,&[&[RING_AUTH_PDA_SEED,&rb],&[POOL_SEED,mint,&mb]])}
        None=>invoke_signed(&ix,infos,&[&[RING_AUTH_PDA_SEED,&rb]])
    }
}
/// The plain transact door: a pool transaction in which every owner authorizes her own notes, by signing or inside
/// the proof. The ring's signature is lent to these two rails and to no other: not to a rail that moves notes
/// without their owner, and not to one this program has not been measured with. And it is lent to nothing that
/// takes a token out of the ring: not to a public transfer of a token (7405; lamports may move), and not to a
/// transaction with an output the pool counts as marked for its default ring (7406). The test of a mark is the
/// pool's own function, on the bytes the pool will read.
#[inline(never)]
fn plain_transact(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if data.len()<2||data[1]!=tag::RING_TRANSACT{return Err(err(7403))}
    let (rail,token,marked)={let tx=TransactIxDataRef::from_bytes(&data[2..]).map_err(|_|err(7404))?;
        (matches!(tx.circuit,CircuitId::ConfidentialRingEddsa(..)|CircuitId::AnonymousRingEddsa(..)),tx.interface_transfers.iter().any(|t|t.is_spl()),tx.outputs.iter().any(|o|o.data.is_some_and(is_confidential_encrypted_output)))};
    if !rail{return Err(err(7404))}
    if token{return Err(err(7405))}
    if marked{return Err(err(7406))}
    call_pool(pid,accounts,accounts,data[1..].to_vec(),None)
}
/// What the pool's ring_transact data must be for a door to let a market's address sign it: the rail on which
/// owners sign, nothing public moving in or out, and nothing attached beside the notes.
fn signable(bytes:&[u8],code:u32)->Result<TransactIxDataRef<'_>,ProgramError>{
    let tx=TransactIxDataRef::from_bytes(bytes).map_err(|_|err(code))?;
    let rail=matches!(tx.circuit,CircuitId::ConfidentialRingEddsa(_,_,n) if usize::from(n)==N_PUBLIC_SLOTS as usize);
    if !rail||!tx.interface_transfers.is_empty()||!tx.messages.is_empty()||tx.data_hash.is_some()||tx.ring_data_hash.is_some(){return Err(err(code))}
    Ok(tx)
}

/// The mint of a launch: the classic token program's, initialized, six decimals, the whole supply minted, nobody
/// able to freeze an account. Returns the mint authority, if there still is one.
fn launch_mint(mint:&AccountInfo)->Result<Option<[u8;32]>,ProgramError>{
    if mint.owner!=&TOKEN||mint.executable{return Err(err(7412))}
    let m=mint.try_borrow_data()?;
    if m.len()!=82||m[45]!=1||m[44]!=DECIMALS||num(&m[36..44])!=SUPPLY||m[46..50]!=[0;4]{return Err(err(7412))}
    match u32::from_le_bytes(m[..4].try_into().unwrap()){0=>Ok(None),1=>Ok(Some(m[4..36].try_into().unwrap())),_=>Err(err(7412))}
}
/// Creates the market of a mint. The signer must hold the mint authority, and it is given up here: the supply is
/// final from this instruction on, and the market's creator is the one who could have minted. The creator names
/// the state the market will be opened from: its hash, and the commitments of the two notes she deposits for the
/// market's address. Nothing here checks them; a market whose opening state is not what its creator can prove is
/// a market nobody can open, and the supply that was to enter it stays where it is.
#[inline(never)]
fn create_market(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    const FIXED:usize=1+2+4*32+3;
    if accounts.len()!=5||data.len()<FIXED{return Err(err(7410))}
    let market=&accounts[0];let creator=&accounts[1];let mint=&accounts[2];let token=&accounts[3];let system=&accounts[4];
    let bps=u64::from(u16::from_le_bytes(data[1..3].try_into().unwrap()));let (nl,sl,ll)=(usize::from(data[131]),usize::from(data[132]),usize::from(data[133]));
    if !TIERS.contains(&bps)||nl==0||nl>NAME_MAX||sl==0||sl>SYMBOL_MAX||ll>LINK_MAX||data.len()!=FIXED+nl+sl+ll||!text(&data[FIXED..FIXED+nl])||!ticker(&data[FIXED+nl..FIXED+nl+sl])||!text(&data[FIXED+nl+sl..]){return Err(err(7410))}
    // The creator's owner hash, the state hash and the two note commitments are field elements, or no proof could
    // ever name them.
    if data[3..131].chunks(32).any(|x|!canonical(x)){return Err(err(7416))}
    if !auth_actor(creator)||token.key!=&TOKEN||!token.executable||!mint.is_writable||mint.key==creator.key||system.key!=&SYS||!system.executable{return Err(err(7411))}
    let (key,bump)=Pubkey::find_program_address(&[POOL_SEED,mint.key.as_ref()],pid);
    if *market.key!=key||market.is_signer||market.executable||market.owner!=&SYS||market.data_len()!=0{return Err(err(7414))}
    // The mint as it must be, with the creator still able to mint. That ability ends in the next line.
    if launch_mint(mint)?!=Some(creator.key.to_bytes()){return Err(err(7413))}
    let ix=Instruction{program_id:TOKEN,accounts:vec![AccountMeta::new(*mint.key,false),AccountMeta::new_readonly(*creator.key,true)],data:vec![6,0,0]};
    invoke_signed(&ix,&[mint.clone(),creator.clone(),token.clone()],&[])?;
    if launch_mint(mint)?.is_some(){return Err(err(7415))}
    let bb=[bump];alloc_raw(pid,creator,market,system,PLEN,&[POOL_SEED,mint.key.as_ref(),&bb])?;
    let now=Clock::get()?.slot;let mut p=market.try_borrow_mut_data()?;
    p[..8].copy_from_slice(PM);
    p[P_CONFIG..P_CONFIG+64].copy_from_slice(&limbs(&market.key.to_bytes()));p[P_CONFIG+64..P_CONFIG+128].copy_from_slice(&limbs(&mint.key.to_bytes()));p[P_CONFIG+128..P_CONFIG+160].copy_from_slice(&RING_FIELD);
    p[P_CONFIG+160..P_CONFIG+168].copy_from_slice(&bps.to_le_bytes());p[P_CONFIG+192..P_CONFIG+224].copy_from_slice(&data[3..35]);p[P_CONFIG+224..P_CONFIG+256].copy_from_slice(&PLATFORM);
    p[P_STATE..P_ANCHORS].copy_from_slice(&data[35..67]);p[P_ANCHORS..P_KEY].copy_from_slice(&data[67..131]);
    p[P_CREATED..P_CREATED+8].copy_from_slice(&now.to_le_bytes());p[P_BUMP]=bump;p[P_LENGTHS..P_LENGTHS+3].copy_from_slice(&data[131..134]);
    p[P_CREATOR..P_CREATOR+32].copy_from_slice(creator.key.as_ref());p[P_MINT..P_MINT+32].copy_from_slice(mint.key.as_ref());
    p[P_NAME..P_NAME+nl].copy_from_slice(&data[FIXED..FIXED+nl]);p[P_SYMBOL..P_SYMBOL+sl].copy_from_slice(&data[FIXED+nl..FIXED+nl+sl]);p[P_LINK..P_LINK+ll].copy_from_slice(&data[FIXED+nl+sl..]);
    solana_program::msg!("GHOST_V49_MARKET_CREATED fee_bps={}",bps);Ok(())
}

fn stage_identity(pid:&Pubkey,owner:&AccountInfo,stage:&AccountInfo,digest:&[u8])->Result<u8,ProgramError>{
    if !auth_actor(owner)||!stage.is_writable||stage.is_signer||stage.executable||stage.key==owner.key||digest.len()!=32{return Err(err(7420))}
    let (key,b)=Pubkey::find_program_address(&[ST_SEED,owner.key.as_ref(),digest],pid);if *stage.key!=key{return Err(err(7420))}Ok(b)
}
fn stage_len(s:&[u8])->usize{u16::from_le_bytes(s[82..84].try_into().unwrap()) as usize}
fn stage_written(s:&[u8])->usize{u16::from_le_bytes(s[80..82].try_into().unwrap()) as usize}
fn stage_header(pid:&Pubkey,owner:&AccountInfo,stage:&AccountInfo,digest:&[u8],s:&[u8])->ProgramResult{
    if stage.owner!=pid||s.len()<=ST_HEADER||&s[..8]!=ST_MAGIC||&s[8..40]!=owner.key.as_ref()||&s[40..72]!=digest||s.len()!=ST_HEADER+stage_len(s){return Err(err(7421))}Ok(())
}
/// Opens a stage for one payload, named by its owner and the payload's SHA-256 digest. It expires within 32 slots.
/// The first bytes of the payload may come with it.
#[inline(never)]
fn stage_begin(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if accounts.len()!=3||data.len()<43||data.len()>43+ST_CHUNK{return Err(err(7422))}let owner=&accounts[0];let stage=&accounts[1];let system=&accounts[2];let digest=&data[1..33];let first=&data[43..];
    let b=stage_identity(pid,owner,stage,digest)?;let expiry=num(&data[33..41]);let now=Clock::get()?.slot;let len=u16::from_le_bytes(data[41..43].try_into().unwrap()) as usize;
    if expiry<=now||expiry-now>32||len<=PROOF_BYTES||len>ST_MAX||first.len()>len{return Err(err(7422))}
    let bb=[b];alloc_raw(pid,owner,stage,system,ST_HEADER+len,&[ST_SEED,owner.key.as_ref(),digest,&bb])?;
    let mut s=stage.try_borrow_mut_data()?;s[..8].copy_from_slice(ST_MAGIC);s[8..40].copy_from_slice(owner.key.as_ref());s[40..72].copy_from_slice(digest);s[72..80].copy_from_slice(&expiry.to_le_bytes());
    s[80..82].copy_from_slice(&(first.len() as u16).to_le_bytes());s[82..84].copy_from_slice(&(len as u16).to_le_bytes());s[ST_HEADER..ST_HEADER+first.len()].copy_from_slice(first);Ok(())
}
/// Appends the next chunk in order (6), or cancels the stage and returns its rent to its owner (7).
#[inline(never)]
fn stage_write(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if accounts.len()!=2||data.len()<33{return Err(err(7422))}let owner=&accounts[0];let stage=&accounts[1];let digest=&data[1..33];stage_identity(pid,owner,stage,digest)?;
    let mut s=stage.try_borrow_mut_data()?;stage_header(pid,owner,stage,digest,&s)?;
    if data[0]==7{if data.len()!=33{return Err(err(7422))}drop(s);return close(owner,stage)}
    if data.len()<=35||data.len()>35+ST_CHUNK||Clock::get()?.slot>num(&s[72..80]){return Err(err(7423))}
    let offset=u16::from_le_bytes(data[33..35].try_into().unwrap()) as usize;let end=offset+data.len()-35;
    if offset!=stage_written(&s)||end>stage_len(&s){return Err(err(7423))}
    s[ST_HEADER+offset..ST_HEADER+end].copy_from_slice(&data[35..]);s[80..82].copy_from_slice(&(end as u16).to_le_bytes());Ok(())
}
/// The payload of a stage a door is asked to act on: the stage is its owner's, complete, unexpired, and its
/// SHA-256 digest is the stage's name.
#[inline(never)]
fn staged(pid:&Pubkey,owner:&AccountInfo,stage:&AccountInfo,digest:&[u8])->Result<Vec<u8>,ProgramError>{
    stage_identity(pid,owner,stage,digest)?;let s=stage.try_borrow_data()?;stage_header(pid,owner,stage,digest,&s)?;
    if Clock::get()?.slot>num(&s[72..80])||stage_written(&s)!=stage_len(&s){return Err(err(7424))}
    let d=&s[ST_HEADER..];if solana_program::hash::hash(d).to_bytes().as_slice()!=digest{return Err(err(7425))}Ok(d.to_vec())
}

/// The market door, steps 1 to 7. Its payload comes in a stage its deliverer filled before (8), or with the
/// instruction itself (24): a transaction of the newer format holds both. A door that carries its payload names no
/// stage and no digest; everything else is the same door.
#[inline(never)]
fn market_door(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    let carried=data[0]==24;
    if carried{if data.len()<=1+FRESH+PROOF_BYTES||data.len()>1+FRESH+ST_MAX||accounts.len()<7{return Err(err(7430))}}
    else if data.len()!=33+FRESH||accounts.len()<8{return Err(err(7430))}
    let last=accounts.len()-usize::from(!carried);let market=&accounts[0];let payer=&accounts[1];let d=if carried{&data[1..1+FRESH]}else{&data[33..]};
    // 1. The market is an account of this program at the address of its mint, and it does not arrive as a signer.
    //    Whoever delivers pays, and owns the stage.
    if !auth_actor(payer)||!market.is_writable||market.is_signer||market.executable||market.key==payer.key||(!carried&&accounts[..last].iter().any(|a|a.key==accounts[last].key)){return Err(err(7431))}
    if market.owner!=pid||market.data_len()!=PLEN{return Err(err(7432))}
    let (version,phase,bump,mint,before)={
        let p=market.try_borrow_data()?;if &p[..8]!=PM{return Err(err(7432))}
        // 2. The opening is the transition of version 0, and it is the creator's: nobody else's wallet delivers it.
        if num(&p[P_VERSION..P_PHASE])==0&&&p[P_CREATOR..P_MINT]!=payer.key.as_ref(){return Err(err(7433))}
        let mut mint=[0u8;32];mint.copy_from_slice(&p[P_MINT..P_NAME]);
        (num(&p[P_VERSION..P_PHASE]),num(&p[P_PHASE..P_STATE]),p[P_BUMP],mint,solana_program::hash::hash(&p[..]).to_bytes())
    };
    // 3. The phase after is curve or pool, and the clock slot is inside the window, at most 32 slots wide.
    let phase_after=u64::from(d[32]);let first=num(&d[33..41]);let end=num(&d[41..49]);let now=Clock::get()?.slot;
    if phase_after>1||now<first||now>end||end.checked_sub(first).is_none_or(|n|n>32){return Err(err(7434))}
    // 4. The payload: the proof, then the pool transaction the market's address is asked to sign. That transaction
    //    is on the rail where owners sign, moves nothing public and carries nothing beside its notes.
    let payload=if carried{data[1+FRESH..].to_vec()}else{staged(pid,payer,&accounts[last],&data[1..33])?};
    let (ix_data,w)={
        let tx=signable(&payload[PROOF_BYTES..],7436)?;if tx.outputs.len()<2{return Err(err(7436))}
        // 5. The statement, written here: what the account holds, what the pool transaction is, and what is new.
        let mut w=Vec::with_capacity(WIRE);let p=market.try_borrow_data()?;
        w.extend_from_slice(&payload[..PROOF_BYTES]);w.extend_from_slice(&p[P_CONFIG..P_VERSION]);w.extend_from_slice(&p[P_STATE..P_ANCHORS]);w.extend_from_slice(&d[..32]);
        w.extend_from_slice(&fe(phase));w.extend_from_slice(&fe(phase_after));w.extend_from_slice(&fe(version));w.extend_from_slice(&fe(first));w.extend_from_slice(&fe(end));
        w.extend_from_slice(&p[P_ANCHORS..P_KEY]);w.extend_from_slice(&le(tx.outputs[0].utxo_hash));w.extend_from_slice(&le(tx.outputs[1].utxo_hash));w.extend_from_slice(&le(tx.private_tx_hash));
        w.extend_from_slice(&p[P_KEY..P_NONCE]);w.extend_from_slice(&d[49..]);
        let mut ix_data=Vec::with_capacity(payload.len()-PROOF_BYTES+1);ix_data.push(tag::RING_TRANSACT);ix_data.extend_from_slice(&payload[PROOF_BYTES..]);(ix_data,w)
    };
    if w.len()!=WIRE||!verify_market(&w){return Err(err(7435))}
    solana_program::msg!("GHOST_V49_MARKET_PROOF_ACCEPTED");
    // 6. The pool, with the ring's signature and this market's.
    solana_program::msg!("GHOST_V49_CPI_ENTER");
    call_pool(pid,&accounts[1..last],&accounts[1..last],ix_data,Some((&mint,bump,market.key)))?;
    solana_program::msg!("GHOST_V49_CPI_RETURNED");
    // 7. Only now: version + 1, the phase, the state hash, the new reserve notes, the checkpoint as proven, the slot.
    {
        let next_version=version.checked_add(1).ok_or_else(||err(7434))?;
        let mut p=market.try_borrow_mut_data()?;if p.len()!=PLEN||solana_program::hash::hash(&p[..]).to_bytes()!=before{return Err(err(7438))}
        p[P_VERSION..P_PHASE].copy_from_slice(&next_version.to_le_bytes());p[P_PHASE..P_STATE].copy_from_slice(&phase_after.to_le_bytes());p[P_STATE..P_ANCHORS].copy_from_slice(wfield(&w,9));
        p[P_ANCHORS..P_ANCHORS+32].copy_from_slice(wfield(&w,17));p[P_ANCHORS+32..P_KEY].copy_from_slice(wfield(&w,18));p[P_KEY..P_NONCE].copy_from_slice(wfield(&w,21));p[P_NONCE..P_CIPHER].copy_from_slice(wfield(&w,19));
        p[P_CIPHER..P_SLOT].copy_from_slice(&w[PROOF_BYTES+22*32..PROOF_BYTES+29*32]);p[P_SLOT..P_CREATED].copy_from_slice(&now.to_le_bytes());
        if version==0{p[P_OPENED..P_GRADUATED].copy_from_slice(&now.to_le_bytes());}
        if phase_after!=phase{p[P_GRADUATED..P_BUMP].copy_from_slice(&now.to_le_bytes());solana_program::msg!("GHOST_V49_GRADUATED");}
        solana_program::msg!("GHOST_V49_STATE_WRITTEN version={} phase={}",next_version,phase_after);
    }
    if carried{Ok(())}else{close(payer,&accounts[last])}
}

/// The refund door. It reads no market and writes none: the address it signs for is the program address of the
/// mint it is given, whether or not a market was ever created there. Its payload comes in a stage (9) or with the
/// instruction itself (25), as the market door's does.
#[inline(never)]
fn refund_door(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    let carried=data[0]==25;
    if carried{if data.len()<=73+PROOF_BYTES||data.len()>73+ST_MAX||accounts.len()<6{return Err(err(7440))}}
    else if data.len()!=105||accounts.len()<7{return Err(err(7440))}
    let last=accounts.len()-usize::from(!carried);let payer=&accounts[0];let head=if carried{&data[1..73]}else{&data[33..105]};let mint=&head[..32];let first=num(&head[32..40]);
    if !auth_actor(payer)||(!carried&&accounts[..last].iter().any(|a|a.key==accounts[last].key)){return Err(err(7441))}
    // 1. The refund may land from its first slot on. The proof holds the order's last slot below it.
    if Clock::get()?.slot<first{return Err(err(7442))}
    let (address,bump)=Pubkey::find_program_address(&[POOL_SEED,mint],pid);
    // 2. The payload: the proof, then the pool transaction, which is on the rail where owners sign, moves nothing
    //    public and carries nothing beside its notes.
    let payload=if carried{data[73..].to_vec()}else{staged(pid,payer,&accounts[last],&data[1..33])?};
    let (ix_data,w)={
        let tx=signable(&payload[PROOF_BYTES..],7444)?;
        // 3. The statement, written here: the address this program would sign for, its own ring, the first slot, the
        //    pool transaction, and the encrypted result.
        let mut w=Vec::with_capacity(REFUND_WIRE);
        w.extend_from_slice(&payload[..PROOF_BYTES]);w.extend_from_slice(&limbs(&address.to_bytes()));w.extend_from_slice(&RING_FIELD);w.extend_from_slice(&fe(first));w.extend_from_slice(&le(tx.private_tx_hash));w.extend_from_slice(&head[40..]);
        let mut ix_data=Vec::with_capacity(payload.len()-PROOF_BYTES+1);ix_data.push(tag::RING_TRANSACT);ix_data.extend_from_slice(&payload[PROOF_BYTES..]);(ix_data,w)
    };
    if w.len()!=REFUND_WIRE||!verify_refund(&w){return Err(err(7443))}
    solana_program::msg!("GHOST_V49_REFUND_PROOF_ACCEPTED");
    // 4. The pool, with the ring's signature and that address's.
    call_pool(pid,&accounts[..last],&accounts[..last],ix_data,Some((mint,bump,&address)))?;
    solana_program::msg!("GHOST_V49_REFUND_SETTLED");
    if carried{Ok(())}else{close(payer,&accounts[last])}
}

pub fn process_instruction(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if *pid!=ID||(SETUP!="ceremony"&&SETUP!="single-party")||MARKET_FIELDS!=33||REFUND_FIELDS!=6||data.is_empty(){return Err(err(7400))}
    match data[0]{
        1=>{
            if data.len()!=1||accounts.len()!=5||!accounts[0].is_signer||accounts[3].key!=&SYS{return Err(err(7401))}
            // create_ring_config: this program's id, then the ring authority. Zero: no key can pause the ring.
            let mut d=vec![tag::CREATE_RING_CONFIG];d.extend_from_slice(pid.as_ref());d.extend_from_slice(&[0;32]);
            call_pool(pid,&accounts[..4],accounts,d,None)?;solana_program::msg!("GHOST_V49_RING_REGISTERED");Ok(())
        }
        2=>{if data.len()<2||data[1]!=tag::RING_DEPOSIT{return Err(err(7403))}call_pool(pid,accounts,accounts,data[1..].to_vec(),None)}
        3=>plain_transact(pid,accounts,data),
        4=>create_market(pid,accounts,data),
        5=>stage_begin(pid,accounts,data),
        6|7=>stage_write(pid,accounts,data),
        8|24=>market_door(pid,accounts,data),
        9|25=>refund_door(pid,accounts,data),
        _=>Err(err(7400)),
    }
}
