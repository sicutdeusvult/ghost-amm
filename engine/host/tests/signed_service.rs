//! V68A: the ledger by names. The service of GHOST on the project's pinned local validator, with the released
//! shielded pool program and revision 7 of the GHOST program, as the gate before this one built it. Synthetic
//! keys and assets; never deploy.
//!
//! This file is the clients, and what stands around the service. It starts the service (src/bin/ghost-service.rs)
//! as a separate program and asks it at its front door, over HTTP. It shares the common code (src/core.rs) with the
//! service and none of the service's own (src/node.rs, src/door.rs, src/service.rs). The ledger is a validator on
//! this machine. The clients reach it through a third program, bridge.py, which translates lines of hex into the
//! validator's JSON-RPC and back, and does nothing else. Between the service and the validator stands a relay, as
//! in V54A: it passes every question and every answer on, word for word, and writes down what was asked: of a
//! block its slot, of the pool's tree account how many leaves the answer had, of the pool's registry account of
//! a mint the mint and the number the answer held. Of a transaction the service hands
//! in it asks this file what becomes of it; and when this file asks it to, it holds the service's question for
//! the tree account until this file lets it go on.
//!
//! What the gate before this one could not show, and this run does. A second copy of the service reads the ledger
//! by what its node names of the pool and of the GHOST program, and reads no block unless it has to. For that
//! copy the relay can be told to be a node that is not to be relied on: one that says three times that it has
//! not come as far as it is asked for; one that leaves a transaction out of what it names; and one that names
//! a transaction only at the next look. The copy asks again. It finds its tree is not the ledger's, goes back
//! and ends with the code 4. In its next life it finds the late name, goes back to before it and ends with 4
//! again. Started again each time, it reads every block of the stretch it went back over, and holds what the
//! first copy holds, which reads every block as before. (Of the pool's tree account the relay writes down, since
//! this gate, the slot the answer was for as well; and of a question for names how many names the answer held.)
//!
//! What V58A could not show, and the gate before this one did, this run does again. The program is revision 7:
//! its door for a wallet's own notes lets
//! no token move in the open, and lets no note leave the ring for the pool's default ring. The run of V58A goes
//! through that door as it did: the eight orders made of shielded notes, each as it was. Before two of them are
//! sent, changed copies of them are, each signed and paid for by the same relayer:
//!   - with a withdrawal of one unit of the token added; with a deposit of one added; and with such a withdrawal
//!     added behind one of a lamport. The program refuses each, 7405, and the pool is not asked;
//!   - with the body of an output marked as a note of the pool's default ring: the one output of an order without
//!     a rest, and the first and the second of an order with one. The program refuses each, 7406;
//!   - with a withdrawal of one lamport added; and with a mark whose length does not fit, which the pool does not
//!     count as a mark. The program lets both through, and the pool refuses them: the proof they carry is the
//!     order's, and no proof of them (7008).
//! The proof of a changed copy is the proof of the order it was made from. What the pool would say of the six the
//! program refuses with a proof of their own, this run does not show: the program refuses them by what they say,
//! before the pool reads a proof.
//!
//! What V57A could not show, and V58A did, this run does again. An order whose last slot has passed is paid back
//! by the service,
//! by itself, when it has no payment to make and no order to fill: the whole note, to the address the order names.
//! Up to V57A only whoever knew the order did that, with two proofs of her own; she still can.
//!   - The stranger's small order, which the service never filled because its fee was below the service's least,
//!     lapses and is paid back by the service. So is an order of alice's, made of shielded notes, that was good
//!     for two slots. Each finds the note she was paid, as after any refund.
//!   - Each of the two then has her own refund built and sent, not knowing: the pool refuses it, because the
//!     order's note is spent. Nothing is paid twice.
//!   - Three orders are paid back by their makers, as before: one the service cannot read, one whose maker comes
//!     before the service's next turn, and one of the market the service does not run, in the old way.
//!   - The service's wallet signs a refund door as it signs a market door, and nothing else.
//!   - A stranger's order that pays an address nothing can be encrypted to lapses too. Its refund cannot be
//!     built: the service finds that out, keeps the order back for as long as it lives, and pays back the next
//!     order in the same turn. Every later life finds it out again, once.
//!
//! What V54B could not show, and V57A did, this run does again. A note names its token to whoever reads it by
//! a number. The pool
//! gives every mint it registers a number and keeps it in an account of its own, and the pool's own wallets
//! resolve the number of a note through that registry. Up to V54B the ledger of these runs had no registry, and
//! the service and this file agreed on a number of their own: the first byte of a mint. Now the ledger starts
//! with the pool's registry of the three tokens, numbered 3, 4 and 2, as a pool numbers tokens that were
//! registered in another order than this file names them, and with the pool's counter at 5.
//!   - The service asks its node for the registry account of a market's token when it reads that the market was
//!     created, in every life, and writes and reads the number it finds there.
//!   - This file takes the numbers from what it wrote into the starting accounts. Whoever is paid finds her note
//!     by trying her viewing key on the outputs: a note under another number is nobody's, and the run stops.
//!   - At the end every wallet reads the transactions of the ring with the pool's SDK and with the registry as
//!     the ledger holds it. An output of this ring does not name its recipient, so the wallet tries its own
//!     viewing key on every output; the rest is the SDK's. It finds every note this file says it was paid, with
//!     its mint, its number and its amount, and no note it cannot place.
//!
//! What V54A could not show, and V54B did, this run does again.
//!   - The service keeps a record of what it read of the ledger. A life that finds one reads no block again. A
//!     record whose last line was cut off is read up to there. A copy started on a record that is not this
//!     ledger's finds that out the first time it looks, and stops.
//!   - A copy that is told to begins with the pool's tree as the ledger holds it, and follows it from there.
//!   - The service proves against the tree it read also when a stranger's leaf has landed before it saw the
//!     ledger's tree: it names the place its root has among the roots the pool keeps.
//!   - The service is given an indexer, one of this file's own, which says where a nullifier is not: it answers,
//!     it lies, and it says nothing, and only what holds against the ledger is used.
//!   - The service shows the public a market in steps and rounded, and makes its quotes from that view: after a
//!     fill the view is behind the ledger until the step ends.
//!   - Left alone, the service fills, pays a fee ledger, answers while its deliveries are on their way, and is
//!     stopped with one on its way.
//!   - It takes no master secret from a file others can read.
//! Every question asked at a door and every answer is written down (evidence/door-a.txt and the like), what the
//! indexer was asked too (evidence/indexer.txt), and the service keeps a journal and a record in its work folder.
//!
//! The rest is the run of V54A: a creator who creates three markets, deposits their supply, and delivers the
//! opening the service proved for two of them (she opens the third with a key of her own and in the old way, with
//! a stage, and the service leaves it alone); alice and carol, who trade from shielded notes; bob, who buys from a
//! public wallet and sells what he was paid; a stranger who tries what a stranger can try, deposits into the pool
//! itself, and sends the pool bytes that look like its record; a relayer who pays for other people's
//! transactions. Orders that lapse are paid back through the refund door: by a transaction their maker builds
//! herself, or by the service. The service is stopped without warning and started again; stopped with a delivery
//! in its hands; stopped after its delivery landed and before it heard so; has a delivery lost once, and lost for
//! good; one that is only late; one taken by a stranger, who delivers it himself; and runs once as two copies
//! racing for the same order.
//!
//! Limits of this harness: one validator on one machine, which never forks, never drops a transaction it was given
//! and is never busy; every transaction is sent when the one before it is confirmed, so no two share a slot. The
//! pool's protocol config, its tree, its token vaults, its registry of the three tokens and its counter are put in
//! place at genesis: no instruction of the pool registers a token in this run. Nobody tends the pool's
//! nullifier tree here: on a network a forester moves spent notes into it in batches. The indexer of this run
//! answers for the first tree of spent notes, which is the only one this ledger ever has.
#![allow(dead_code,unused_imports)]
include!("../src/core.rs");
use mollusk_svm::{Mollusk,program::{loader_keys::{LOADER_V2,LOADER_V3},create_program_account_loader_v2,create_program_account_loader_v3,keyed_account_for_system_program}};
use solana_account::Account;
use spr_client::rpc::{compile_message,transaction_size,ComputeBudgetConfig};
use spr_event::{encode_event_instruction,EventKind,GeneralEvent,OutputUtxo};
use spr_event::{is_confidential_encrypted_output,ring_confidential_encrypted_output_body,CONFIDENTIAL_ENCRYPTED_SCHEME_TAG};
use spr_instruction::instruction::{AssetDeposit,Deposit};
use spr_interface::instruction::{deposit_blinding,DepositIxData};
use spr_interface::state::{default_tree_fees,discriminator::{TREE_ACCOUNT_DISCRIMINATOR,PROTOCOL_CONFIG,RING_CONFIG,SPL_ASSET_COUNTER},nullifier_tree_params,tree_account_size,ProtocolConfig,RingConfig,SplAssetCounter,SplAssetRegistry,STATE_HEIGHT};
use spr_transaction::{AssetRegistry,ShieldedTransaction,OutputSlot,OutputContext,decrypt::{decrypt,verify_owned}};
use std::collections::HashMap;
use std::io::{BufRead as _,BufReader,Read as _,Write as _};
use std::net::{TcpListener,TcpStream};
use std::process::{Child,ChildStdin,ChildStdout,Command,Stdio};
use std::sync::{Arc,Mutex,atomic::{AtomicBool,AtomicU8,Ordering},mpsc::{channel,Receiver,RecvTimeoutError,Sender as Teller}};
use std::time::{Duration,Instant};

/// The three markets of this gate: (label, fee in basis points, base mint, name, symbol, metadata link). The mints
/// are synthetic addresses.
const MARKETS:[(&str,u64,[u8;32],&str,&str,&str);3]=[("t300",300,[71;32],"Ghost Three","GHTHREE","https://example.invalid/ghost-three.json"),
    ("t200",200,[72;32],"Ghost Two","GHTWO","https://example.invalid/ghost-two.json"),("t400",400,[73;32],"Ghost Four","GH400","")];
const T300:usize=0;const T200:usize=1;const T400:usize=2;
/// The number the pool gave each of the three mints: what a pool holds that registered them in the order t400,
/// t300, t200. The next token it registers gets the fifth number. None is the first byte of its mint.
const NUMBERS:[u64;3]=[3,4,2];const NEXT_NUMBER:u64=5;
/// Who there is, each a synthetic key anyone can derive: the creator of the three tokens and the platform, whose
/// shielded addresses the fees are paid to; alice and carol, who trade from shielded notes and are never named;
/// bob, who buys from a public wallet; a relayer who pays for other people's transactions; a public wallet that
/// funds alice's and carol's first notes; the pool's ring-activation authority; and a stranger. The service is the
/// tenth: its keys come from the master secret, and this file derives them the way the service does, to know its
/// address. It signs nothing with them.
const ROLES:[(&str,u8);9]=[("creator",171),("platform",172),("alice",173),("bob",174),("carol",180),("relayer",176),("funder",177),("governance",178),("stranger",179)];
const CREATOR:usize=0;const PLATFORM:usize=1;const ALICE:usize=2;const BOB:usize=3;const CAROL:usize=4;const RELAYER:usize=5;const FUNDER:usize=6;const GOVERNANCE:usize=7;const STRANGER:usize=8;const SERVICE:usize=9;
/// The least fee the service of this run works for, in lamports: a fill whose fee is less, and a fee ledger that
/// holds less, is left alone. A delivery costs the service the tree fee and the fee of one transaction.
const LEAST_FEE:u64=30_000;
/// How long the service of this run rests between two looks at a delivery it is waiting for, in milliseconds.
const LOOK_MS:u64=100;
const WALLET:u64=400_000_000_000;
const SOL9:u64=1_000_000_000;
/// The last slot of an order that is good for as long as this run lasts.
const FAR:u64=1_000_000;
/// What the program says of a transaction of a wallet's own notes that moves a token in the open, and of one with
/// an output marked for the pool's default ring; and what the pool says of a proof that is no proof of the
/// transaction it came with.
const TOKEN_IN_THE_OPEN:u32=7405;const MARKED:u32=7406;const NOT_PROVED:u32=7008;
/// The master secret of the test service. It is a fixture of this candidate and no secret at all.
fn master()->[u8;32]{Sha256::hashv(&[b"GHOST V50A fixture: the master secret of the test service"]).unwrap()}
/// Blindings, nonces and seeds of the clients must be unguessable in use. Here they are derived from fixed labels
/// so that every run makes the same notes; 31 bytes of SHA-256 are below the field modulus. The labels are those
/// of V50A: the people and what they hold are the same.
fn prf_bytes(label:&str,n:u64)->[u8;32]{let mut h=Sha256::hashv(&[b"GHOST V50A fixture",label.as_bytes(),&n.to_le_bytes()]).unwrap();h[0]=0;h}
fn prf64(label:&str,n:u64)->u64{u64::from_be_bytes(prf_bytes(label,n)[24..].try_into().unwrap())}

type Accounts=Vec<(Pubkey,Account)>;
fn acct(owner:Pubkey,data:Vec<u8>,lamports:u64)->Account{Account{owner,data,lamports,executable:false,rent_epoch:0}}
fn get<'a>(a:&'a Accounts,k:&Pubkey)->&'a Account{&a.iter().find(|(p,_)|p==k).unwrap_or_else(||panic!("no account {}",hex(k.as_ref()))).1}
/// An address nobody has funded is an empty system account with no lamports.
fn peek(a:&Accounts,k:&Pubkey)->Account{a.iter().find(|(p,_)|p==k).map(|(_,v)|v.clone()).unwrap_or_default()}
fn token(a:&Account)->u64{assert_eq!(a.data.len(),165);u64::from_le_bytes(a.data[64..72].try_into().unwrap())}
fn total(a:&Accounts)->u128{a.iter().map(|(_,v)|v.lamports as u128).sum()}
fn with(a:&Accounts,ix:&Instruction)->Accounts{let mut b=a.clone();for m in &ix.accounts{if !b.iter().any(|(k,_)|*k==m.pubkey){b.push((m.pubkey,Account::default()));}}b}
/// What this run compares of an account: who owns it, what it holds, what is written in it.
fn same(a:&Account,b:&Account)->bool{(a.owner,a.lamports,&a.data)==(b.owner,b.lamports,&b.data)}
fn role_name(i:usize)->&'static str{if i==SERVICE{"service"}else{ROLES[i].0}}
fn value<'a>(text:&'a str,key:&str)->&'a str{text.split(' ').find_map(|p|p.strip_prefix(key).and_then(|r|r.strip_prefix('='))).unwrap_or_else(||panic!("no {key}= in {text}"))}

/// A note of the tree as somebody of this run opened it: who made it, whose it is, and what it is.
struct Noted{leaf:u64,made_by:String,owner:String,note:WalletUtxo,what:&'static str}
/// An order as its maker made it: its market, who made it and how, its terms, its note, and what became of it.
struct Made{name:String,market:usize,maker:usize,way:&'static str,order:Order,note:WalletUtxo,slot:u64,filled:Option<String>,refunded:Option<String>}
/// What a door that landed did, as the clients of this run read it from the ledger.
#[derive(Clone,Debug,PartialEq,Default)]
struct Landed{market:usize,order:Option<usize>,paid:Vec<(usize,u64,bool)>}
#[derive(Default)]
struct Tables{ix:String,accounts:String,lamports:String,tokens:String,records:String,leaves:String,refused:String,unsent:String,script:String,timing:String}
/// A transaction on its way: its name in this run, its bytes, who signed and pays, the instruction it carries, the
/// accounts it names as this run saw them before, what kind it is, the payload a door settles, and when it left.
struct Sending{name:String,tx:Vec<u8>,signature:[u8;64],payer:Pubkey,by:String,units:u32,ix:Instruction,keys:Vec<Pubkey>,before:Accounts,kind:u8,payload:Option<Vec<u8>>,started:Instant}
/// What the clients of this run know of the ledger, and the link to it. `a` holds every account this run has asked
/// the ledger for, as the ledger last showed it; `log` every instruction this run saw succeed, with its slot;
/// `feed` what the validator's blocks hold of the same, read through the bridge; `never` the signatures of what
/// the service's node refused; `first` the first slot the service reads; `validator` where the validator listens.
struct World{b:Bridge,e:Env,a:Accounts,slot:u64,told:Option<u64>,heard:Vec<u64>,window_end:Option<u64>,meanwhile:Vec<(&'static str,String,String)>,at_tree:Option<(String,u64)>,asked_meanwhile:Vec<String>,inside:Option<String>,log:Vec<(u64,Instruction)>,feed:Vec<(u64,Instruction)>,fed_to:u64,sent:Vec<([u8;64],u64,bool)>,lost:Vec<(String,Vec<u8>)>,never:Vec<[u8;64]>,first:u64,validator:u16,indexer:u16,indexer_does:Arc<AtomicU8>,indexer_next:Option<u8>,
    tree:Tree,leaves:Vec<[u8;32]>,history:u64,changed:Option<u64>,nf_root:[u8;32],snap:PathBuf,names:HashSet<String>,
    w:Vec<Wallet>,roles:Vec<(String,Pubkey)>,tokens:Vec<(String,Pubkey)>,markets:Vec<Market>,mints:Vec<Mint>,stage_order:Vec<Pubkey>,
    notes:Vec<Noted>,orders:Vec<Made>,held:Vec<Vec<WalletUtxo>>,own_key:Vec<Option<Field>>,landed:Option<Landed>,t:Tables,events:usize,counts:BTreeMap<&'static str,u64>,began:Instant,ledger_ms:u128,moves:Vec<(u64,[u8;64],u64,TransactIxData)>}
// ---------------------------------------------------------------------------------------------------------------
// The ledger: a validator on this machine, reached through the bridge.
// ---------------------------------------------------------------------------------------------------------------
/// What the ledger says of a transaction it took into a block: the slot, the fee, the compute units, and why it
/// failed if it did.
struct Receipt{slot:u64,fee:u64,units:u64,err:Option<String>}
/// The bridge: a program of its own that turns lines of hex into the validator's JSON-RPC and back. It holds no
/// key and builds no transaction. An answer that begins with `!` is the validator refusing to answer.
struct Bridge{child:Child,stdin:ChildStdin,out:BufReader<ChildStdout>}
impl Bridge{
    fn start(python:&str,script:&Path,url:&str,transcript:&Path)->Bridge{
        let mut child=Command::new(python).args(["-I","-B"]).arg(script).arg("serve").arg(url).arg(transcript).stdin(Stdio::piped()).stdout(Stdio::piped()).spawn().expect("the bridge starts");
        let stdin=child.stdin.take().unwrap();let out=BufReader::new(child.stdout.take().unwrap());Bridge{child,stdin,out}
    }
    fn line(&mut self)->String{let mut l=String::new();let n=self.out.read_line(&mut l).expect("the bridge answers");assert!(n>0,"the bridge stopped; what it said last is above");l.trim_end().to_string()}
    fn raw(&mut self,q:&str)->String{writeln!(self.stdin,"{q}").and_then(|_|self.stdin.flush()).expect("the bridge listens");self.line()}
    fn ask(&mut self,q:&str)->String{let l=self.raw(q);assert!(!l.starts_with('!'),"the validator refused {}: {l}",q.split(' ').next().unwrap());l}
    fn counted(&mut self,q:&str)->Vec<String>{let n:usize=self.ask(q).parse().expect("a count");(0..n).map(|_|self.line()).collect()}
    fn slot(&mut self)->u64{self.ask("SLOT").parse().expect("a slot")}
    fn blockhash(&mut self)->[u8;32]{unhex32(&self.ask("BLOCKHASH")).expect("a blockhash")}
    /// Accounts as the ledger holds them now, a line each: NONE, or owner, lamports and data.
    fn account_lines(&mut self,keys:&[Pubkey])->Vec<String>{
        let q=format!("ACCOUNTS {}",keys.iter().map(|k|hex(k.as_ref())).collect::<Vec<_>>().join(" "));let first=self.ask(&q);
        std::iter::once(first).chain((1..keys.len()).map(|_|self.line())).collect()
    }
    fn accounts(&mut self,keys:&[Pubkey])->Vec<Account>{if keys.is_empty(){return vec![]}self.account_lines(keys).iter().map(|l|account_of(l)).collect()}
    /// Hands a signed transaction to the validator as it is. Returns the last block height it is good for.
    fn send(&mut self,tx:&[u8])->Result<u64,String>{let l=self.raw(&format!("SEND {}",hex(tx)));match l.strip_prefix("OK "){Some(h)=>Ok(h.parse().expect("a block height")),None=>Err(l)}}
    /// Waits until the ledger has confirmed the transaction with that signature, or until it can no longer land.
    fn wait(&mut self,signature:&[u8;64],height:u64)->Option<Receipt>{
        let l=self.ask(&format!("WAIT {} {height}",hex(signature)));let p:Vec<&str>=l.split(' ').collect();
        match p.as_slice(){["LANDED",slot,fee,units,err]=>Some(Receipt{slot:slot.parse().unwrap(),fee:fee.parse().unwrap(),units:units.parse().unwrap(),err:(*err!="OK").then(||err.to_string())}),_=>None}
    }
    /// What the validator's blocks of these slots hold: every instruction of every transaction that succeeded, in
    /// the order of the blocks, without the validator's own votes.
    /// (A line that begins with a plus is something one of them invoked: the checker reads those, this run does not.)
    fn feed(&mut self,from:u64,to:u64)->Vec<(u64,Instruction)>{
        self.counted(&format!("FEED {from} {to}")).iter().filter(|l|!l.starts_with('+')).map(|l|{let (slot,ix)=l.split_once(' ').unwrap();(slot.parse().unwrap(),ix_of(ix).expect("an instruction"))}).collect()
    }
    /// The last block height a transaction signed now is good for.
    fn height(&mut self)->u64{self.ask("HEIGHT").parse().expect("a block height")}
    fn rent(&mut self,sizes:&[usize])->Vec<u64>{self.ask(&format!("RENT {}",sizes.iter().map(|n|n.to_string()).collect::<Vec<_>>().join(" "))).split(' ').map(|v|v.parse().unwrap()).collect()}
    fn quit(mut self){assert_eq!(self.raw("QUIT"),"BYE");assert!(self.child.wait().unwrap().success(),"the bridge ends well");}
}
fn account_of(line:&str)->Account{
    if line=="NONE"{return Account::default()}let mut p=line.split(' ');
    let owner=Pubkey::new_from_array(unhex32(p.next().unwrap()).expect("an owner"));let lamports=p.next().unwrap().parse().expect("lamports");let data=match p.next().unwrap(){"-"=>vec![],d=>unhex(d).expect("data")};
    acct(owner,data,lamports)
}
/// Why a transaction failed, in the words the simulator of V50A had for the same thing. The validator names the
/// instruction that failed by its place in the transaction: a transaction of this run carries one, the first.
fn refusal(err:&str)->String{
    match err.strip_prefix("{\"InstructionError\":[0,{\"Custom\":").and_then(|r|r.strip_suffix("}]}")).and_then(|n|n.parse::<u32>().ok()){Some(n)=>format!("Err(Custom({n}))"),None=>err.to_string()}
}
/// What a door carries beside its payload, whichever way the payload comes: after the digest of its stage, or
/// first. For a market door that is what is new of the statement; for a refund door the mint, the first slot and
/// the result.
fn door_head(ix:&Instruction)->&[u8]{match ix.data[0]{8|9=>&ix.data[33..],24=>&ix.data[1..1+FRESH],25=>&ix.data[1..73],_=>panic!("no door")}}
/// The leaves a ring deposit makes, from the instruction alone.
fn deposit_leaves(ix:&Instruction)->Vec<[u8;32]>{
    let x=RingDepositIxData::deserialize(&ix.data[2..]).unwrap();let mut at=4;let mut assets=Vec::new();
    for k in &x.assets{match k{DepositAssetKind::Sol=>{assets.push([0u8;32]);at+=2;}DepositAssetKind::Spl{..}=>{assets.push(ix.accounts[at+1].pubkey.to_bytes());at+=4;}}}
    x.deposits.iter().map(|en|deposit_leaf(&assets[usize::from(en.asset_index)],en.amount,&en.ring_data_hash,&en.owner_utxo_hash)).collect()
}
/// The leaves a deposit of the default ring makes, from the instruction and the place of its first leaf: the pool
/// derives each note's blinding from the tree and the leaf's place, in the open, and no ring is in the note.
fn outside_leaves(ix:&Instruction,tree:&Pubkey,first:u64)->Vec<[u8;32]>{
    let x=DepositIxData::deserialize(&ix.data[1..]).unwrap();
    x.deposits.iter().enumerate().map(|(j,en)|{
        assert!(matches!(x.assets[usize::from(en.asset_index)],DepositAssetKind::Sol),"a deposit of lamports");
        let blinding=deposit_blinding(&tree.to_bytes(),first+j as u64).unwrap();let owner_utxo=Poseidon::hashv(&[&en.owner,&blinding]).unwrap();
        Poseidon::hashv(&[&fe(3),&fe(0),&to_bytes(&spr_circuit::hash_bytes(&[0u8;32]).unwrap()),&fe(en.amount),&[0u8;32],&Poseidon::zero_bytes()[1],&owner_utxo]).unwrap()
    }).collect()
}
/// A note of the default ring, as a deposit sent to the pool itself makes it: no ring, no data, lamports.
fn outside_note(owner:&ShieldedAddress,key:&NullifierKey,amount:u64,index:u64,blinding:[u8;32])->WalletUtxo{
    let utxo=Utxo{owner:owner.signing_pubkey,asset:Mint::SOL,amount,blinding,ring_program_id:None,data:Data::default()};let hash=utxo.hash(&owner.nullifier_pubkey,&[0;32],&[0;32],0).unwrap();
    WalletUtxo{utxo,nullifier_pubkey:owner.nullifier_pubkey,utxo_hash:hash,nullifier:key.nullifier(&hash,&blinding).unwrap(),tx_viewing_key:None,data_hash:None,ring_data_hash:None,tree_id:0,leaf_index:index,latest_tree_id:None,slot:0,tx_signature:Default::default(),slot_index:0}
}
/// A note of the ring with whatever its ring data commits to: what a deposit makes, whether or not it is an order.
fn raw_note(owner:&ShieldedAddress,key:&NullifierKey,mint:Mint,amount:u64,index:u64,blinding:[u8;32],ring_data:[u8;32])->WalletUtxo{
    let utxo=Utxo{owner:owner.signing_pubkey,asset:mint,amount,blinding,ring_program_id:Some(Address::new_from_array(RING)),data:Data::default()};let hash=utxo.hash(&owner.nullifier_pubkey,&[0;32],&ring_data,0).unwrap();
    WalletUtxo{utxo,nullifier_pubkey:owner.nullifier_pubkey,utxo_hash:hash,nullifier:key.nullifier(&hash,&blinding).unwrap(),tx_viewing_key:None,data_hash:None,ring_data_hash:(ring_data!=[0;32]).then_some(ring_data),tree_id:0,leaf_index:index,latest_tree_id:None,slot:0,tx_signature:Default::default(),slot_index:0}
}
impl World{
    /// The newest slot the ledger has confirmed, as far as this run knows. It never runs backwards.
    fn now(&mut self)->u64{let s=self.b.slot();self.slot=self.slot.max(s);self.slot}
    /// Waits until the ledger has confirmed a slot. Nobody can hurry a ledger.
    fn wait(&mut self,slot:u64,why:&str){
        if self.now()>=slot{return}
        println!("GHOST V68A WAITING for slot {slot}: {why}; the ledger is at {}",self.slot);
        while self.now()<slot{std::thread::sleep(Duration::from_millis(100));}
    }
    fn count(&mut self,what:&'static str)->u64{let n=self.counts.entry(what).or_default();*n+=1;*n}
    fn asset_name(&self,m:&Mint)->String{if *m==Mint::SOL{"sol".to_string()}else{MARKETS[self.markets.iter().position(|k|k.mint==*m).unwrap()].0.to_string()}}
    /// One line of the script: what somebody did or asked, and what came of it, with the newest slot the ledger had
    /// confirmed when the line was written. It is asked for here, after the thing the line tells of: whatever slot
    /// the service was told while it answered is no newer.
    fn said(&mut self,kind:&str,name:&str,detail:&str,answer:&str){
        self.now();
        writeln!(self.t.script,"{}\t{}\t{kind}\t{name}\t{detail}\t{answer}",self.events,self.slot).unwrap();self.events+=1;println!("GHOST V68A {} slot={} {name} {detail} -> {answer}",kind.to_uppercase(),self.slot);
    }
    /// A leaf of the tree, opened by somebody of this run.
    fn noted(&mut self,leaf:u64,made_by:&str,owner:String,note:WalletUtxo,what:&'static str){
        assert_eq!((note.leaf_index,Some(&note.utxo_hash)),(leaf,self.leaves.get(leaf as usize)),"{made_by}: the note at leaf {leaf} is the one the ledger holds there");
        assert!(!self.notes.iter().any(|n|n.leaf==leaf),"{made_by}: leaf {leaf} opened twice");self.notes.push(Noted{leaf,made_by:made_by.to_string(),owner,note,what});
    }
    /// Asks the ledger for the accounts this run has not seen yet.
    fn know(&mut self,keys:&[Pubkey]){
        let mut new:Vec<Pubkey>=Vec::new();for k in keys{if !new.contains(k)&&!self.a.iter().any(|(p,_)|p==k){new.push(*k);}}
        let got=self.b.accounts(&new);self.a.extend(new.into_iter().zip(got));
    }
    /// A client hands in one instruction: as a transaction that the one wallet the instruction names as its signer
    /// signs and pays for. The service's wallet is no client's: what the service hands in, it signed itself.
    fn exec(&mut self,name:&str,ix:&Instruction)->Result<u64,String>{
        let signers:Vec<Pubkey>=ix.accounts.iter().filter(|k|k.is_signer).map(|k|k.pubkey).collect();assert_eq!(signers.len(),1,"{name}: one wallet signs an instruction of this run");
        let who=(0..SERVICE).find(|i|self.w[*i].solana==signers[0]).unwrap_or_else(||panic!("{name}: signed by a wallet no client of this run holds"));
        let recent=self.b.blockhash();let tx=signed(&self.w[who].seed,ix,&recent);self.send(name,&tx)
    }
    /// A transaction before it is handed to the ledger: who signed it and what it carries, held against what the
    /// pool's SDK makes of the same instruction, and every account it names as this run last saw it.
    fn sending(&mut self,name:&str,tx:&[u8])->Sending{
        assert!(self.names.insert(name.to_string()),"{name} twice");
        let (signature,payer,units,offered,ix)=unsigned(tx).unwrap_or_else(||panic!("{name}: not a transaction of the shape of this run"));
        let by=self.roles.iter().find(|(_,k)|*k==payer).map(|(n,_)|n.clone()).unwrap_or_else(||panic!("{name}: paid by a wallet nobody of this run holds"));
        assert_eq!((units,offered),(units_of(&ix),priority_of(&ix)),"{name}: the compute units a transaction of this run asks for, and what it offers for them");
        // The pool's SDK compiles the same instruction, for the same payer and under the same blockhash, into the
        // same message, byte for byte, and counts the same size.
        let recent:[u8;32]=tx[8..40].try_into().unwrap();let budget=ComputeBudgetConfig::new(units).with_priority_fee(offered);
        let sdk=compile_message(&payer,std::slice::from_ref(&ix),recent.into(),budget).unwrap_or_else(|e|panic!("{name}: the pool's SDK does not compile the instruction: {e}")).serialize();
        assert!(sdk[..]==tx[..tx.len()-64],"{name}: the message is not the one the pool's SDK compiles for the same instruction");
        let size=transaction_size(&payer,std::slice::from_ref(&ix),budget).unwrap();assert!(size.fits()&&size.bytes==tx.len()&&size.addresses==usize::from(tx[41]),"{name}: the size and the addresses the pool's SDK counts");
        let mut keys=vec![payer];for m in &ix.accounts{if !keys.contains(&m.pubkey){keys.push(m.pubkey);}}
        self.know(&keys);let before:Accounts=keys.iter().map(|k|(*k,peek(&self.a,k))).collect();
        // What kind of instruction it is: the first byte of what the GHOST program is asked, or, for an instruction
        // sent to the pool itself, a hundred and the pool's own tag.
        let kind=if ix.program_id==self.e.app{ix.data.first().copied().unwrap_or(0)}else if ix.program_id==self.e.spp{100+ix.data.first().copied().unwrap_or(0)}else{0};
        // A door settles the payload it carries, or what its stage holds: read before the door closes the stage.
        let payload:Option<Vec<u8>>=match kind{8|9=>peek(&before,&ix.accounts.last().unwrap().pubkey).data.get(ST_HEADER..).map(|d|d.to_vec()),24|25=>carried(&ix.data).map(|d|d.to_vec()),_=>None};
        Sending{name:name.to_string(),tx:tx.to_vec(),signature,payer,by,units,ix,keys,before,kind,payload,started:Instant::now()}
    }
    /// Hands one signed transaction to the ledger and waits until the ledger has confirmed it in a block. If it
    /// succeeded, everything this run records of it is written down: whom it named, what it carried, what it did to
    /// the tree and to every balance this run watches. If it failed, the validator rolled it back: the fee is gone
    /// from the wallet that pays, nothing else changed, and the failure is on the ledger for good.
    fn sent(&mut self,s:Sending,height:u64)->Result<u64,String>{
        let Sending{name,tx,signature,payer,by,units,ix,keys,before,kind,payload,started}=s;let (name,tx)=(name.as_str(),&tx[..]);
        let l=self.b.wait(&signature,height).unwrap_or_else(||panic!("{name}: the transaction was sent and did not land before its blockhash ran out"));
        let ms=started.elapsed().as_millis();self.ledger_ms+=ms;
        // Each transaction of this run is sent when the one before it is confirmed: none shares a slot with another.
        assert!(self.sent.last().is_none_or(|x|x.1<l.slot),"{name}: landed in slot {}, not after the transaction before it",l.slot);
        self.slot=self.slot.max(l.slot);self.sent.push((signature,l.slot,l.err.is_none()));writeln!(self.t.timing,"transaction\t{name}\t{}\t{ms}\t{ms}",l.slot).unwrap();
        assert_eq!(l.fee,fee_of(&ix),"{name}: the fee the ledger took");
        let old_lamports:Vec<u64>=self.roles.iter().map(|(_,k)|peek(&self.a,k).lamports).collect();let old_tokens:Vec<u64>=self.tokens.iter().map(|(_,k)|token(get(&self.a,k))).collect();
        let got=self.b.accounts(&keys);let after:Accounts=keys.iter().copied().zip(got).collect();
        for (k,v) in &after{let at=self.a.iter().position(|(p,_)|p==k).unwrap();self.a[at].1=v.clone();}
        for (i,(what,key)) in self.roles.iter().enumerate(){writeln!(self.t.lamports,"{name}\t{what}\t{}\t{}",old_lamports[i],peek(&self.a,key).lamports).unwrap();}
        let weighed=format!("{}\t{}\t{}\t{}\t{units}\t{}\t{}",ix.data.len(),ix.accounts.len(),l.units,l.fee,tx.len(),hex(&signature));
        if let Some(err)=&l.err{
            for ((k,b),(_,a)) in before.iter().zip(&after){let mut b=b.clone();if *k==payer{b.lamports-=l.fee;}assert!(same(&b,a),"{name}: a transaction that failed changed the account {}",hex(k.as_ref()));}
            let why=refusal(err);writeln!(self.t.refused,"{name}\t{}\t{by}\t{why}\t{weighed}",l.slot).unwrap();
            fs::write(self.snap.join(format!("refused-{name}.ix.bin")),&ix.data).unwrap();fs::write(self.snap.join(format!("refused-{name}.tx.bin")),tx).unwrap();
            for (j,k) in ix.accounts.iter().enumerate(){writeln!(self.t.accounts,"{name}\t{j}\t{}\t{}\t{}",hex(k.pubkey.as_ref()),k.is_signer as u8,k.is_writable as u8).unwrap();}
            println!("GHOST V68A FAILED ON THE LEDGER {name} slot={} by={by} fee={} {why}",l.slot,l.fee);return Err(why)
        }
        assert_eq!(total(&before),total(&after)+u128::from(l.fee),"{name}: lamports are conserved, but for the fee");
        let cu=l.units;let seq=self.log.len();let slot=l.slot;
        // What the instruction did to the tree, as anybody who follows the ledger reads it.
        let (made,moved):(Vec<[u8;32]>,Option<TransactIxData>)=match kind{
            2=>(deposit_leaves(&ix),None),
            // A deposit of the default ring, sent to the pool itself: the same tree.
            115=>(outside_leaves(&ix,&self.e.tree,self.tree.leaves),None),
            3=>{let x=TransactIxData::deserialize(&ix.data[2..]).unwrap();(x.outputs.iter().map(|o|o.utxo_hash).collect(),Some(x))}
            8|9|24|25=>{let pay=payload.as_ref().unwrap();fs::write(self.snap.join(format!("{seq:03}-{name}.payload.bin")),pay).unwrap();
                let x=TransactIxData::deserialize(&pay[PROOF_BYTES..]).unwrap();(x.outputs.iter().map(|o|o.utxo_hash).collect(),Some(x))}
            _=>(vec![],None)};
        let first=self.tree.leaves;
        // (Every transaction of the ring is kept as it landed: at the end each wallet reads them all with the pool's SDK.)
        if let Some(x)=&moved{self.moves.push((slot,signature,first,x.clone()));}
        if !made.is_empty(){
            for h in &made{writeln!(self.t.leaves,"{}\t{slot}\t{name}\t{}",self.tree.leaves,hex(h)).unwrap();self.tree.append(h);self.leaves.push(*h);}
            // The pool keeps one root for each slot: a second change of the tree in a slot takes the place of the first.
            if self.changed!=Some(slot){self.history+=1;self.changed=Some(slot);}
            assert_eq!(tree_state(&get(&self.a,&self.e.tree).data,&self.e.tree),(self.tree.leaves,self.history,self.tree.root(),self.nf_root),"{name}: the tree account holds exactly the leaves read from the instruction, under the root of this slot");
            fs::write(self.snap.join(format!("{seq:03}-{name}.tree.bin")),&get(&self.a,&self.e.tree).data).unwrap();
        }
        if let Some(x)=&moved{for (j,n) in x.inputs.iter().enumerate(){let key=pda::nullifier_pda(&self.e.tree,&n.nullifier_hash).0;let k=get(&self.a,&key);
            writeln!(self.t.records,"{name}\t{j}\t{}\t{}\t{}\t{}",hex(key.as_ref()),hex(&n.nullifier_hash),k.lamports,hex(&k.data)).unwrap();}}
        if matches!(kind,4|8|24){fs::write(self.snap.join(format!("{seq:03}-{name}.market.bin")),&get(&self.a,&ix.accounts[0].pubkey).data).unwrap();}
        if kind==5{self.stage_order.push(ix.accounts[1].pubkey);}
        for (i,(what,key)) in self.tokens.iter().enumerate(){writeln!(self.t.tokens,"{name}\t{what}\t{}\t{}",old_tokens[i],token(get(&self.a,key))).unwrap();}
        for (j,k) in ix.accounts.iter().enumerate(){writeln!(self.t.accounts,"{name}\t{j}\t{}\t{}\t{}",hex(k.pubkey.as_ref()),k.is_signer as u8,k.is_writable as u8).unwrap();}
        writeln!(self.t.ix,"{seq}\t{slot}\t{name}\t{by}\t{}\t{weighed}",hex(ix.program_id.as_ref())).unwrap();
        fs::write(self.snap.join(format!("{seq:03}-{name}.ix.bin")),&ix.data).unwrap();fs::write(self.snap.join(format!("{seq:03}-{name}.tx.bin")),tx).unwrap();
        self.log.push((slot,ix.clone()));self.landed=None;
        match (kind,&moved){(8|24,Some(x))=>self.read_market_door(name,&ix,x,first),(9|25,Some(x))=>self.read_refund_door(name,&ix,x,first),_=>{}}
        Ok(cu)
    }
    /// Hands one signed transaction to the ledger, through the bridge, and waits until the ledger has confirmed it.
    fn send(&mut self,name:&str,tx:&[u8])->Result<u64,String>{
        let s=self.sending(name,tx);let height=self.b.send(tx).unwrap_or_else(|why|panic!("{name}: the validator did not take the transaction: {why}"));self.sent(s,height)
    }
    /// A transaction the service's node refused when it ran it before taking it. It never reached the ledger: no
    /// account it names has changed, no fee was taken, and the ledger will never know its signature.
    fn unsent(&mut self,s:Sending,why:&str){
        let now=self.b.accounts(&s.keys);for ((k,b),a) in s.before.iter().zip(&now){assert!(same(b,a),"{}: a transaction that was never sent changed the account {}",s.name,hex(k.as_ref()));}
        let why=refusal(why);writeln!(self.t.unsent,"{}\t{}\t{}\t{why}\t{}\t{}\t{}\t{}",s.name,self.slot,s.by,s.ix.data.len(),s.ix.accounts.len(),s.tx.len(),hex(&s.signature)).unwrap();
        fs::write(self.snap.join(format!("unsent-{}.ix.bin",s.name)),&s.ix.data).unwrap();fs::write(self.snap.join(format!("unsent-{}.tx.bin",s.name)),&s.tx).unwrap();
        for (j,k) in s.ix.accounts.iter().enumerate(){writeln!(self.t.accounts,"{}\t{j}\t{}\t{}\t{}",s.name,hex(k.pubkey.as_ref()),k.is_signer as u8,k.is_writable as u8).unwrap();}
        self.never.push(s.signature);println!("GHOST V68A REFUSED BEFORE IT WAS SENT {} by={} {why}",s.name,s.by);
    }
    /// Reads the validator's blocks up to the newest slot it has confirmed and holds them against this run's own
    /// record: the instructions that succeeded, in the order of the blocks, each in its slot, byte for byte and
    /// account for account. What the service is told of the ledger comes from here.
    fn read_blocks(&mut self){
        let now=self.now();
        if now>self.fed_to{let got=self.b.feed(self.fed_to+1,now);self.feed.extend(got);self.fed_to=now;}
        if self.feed!=self.log{
            let at=self.feed.iter().zip(&self.log).position(|(a,b)|a!=b).unwrap_or(self.feed.len().min(self.log.len()));
            panic!("the validator's blocks hold {} instructions that succeeded, this run saw {}; they first differ at {at}",self.feed.len(),self.log.len());
        }
    }
    /// The accounts this run has asked for, asked for again: none changed behind its back.
    fn audit(&mut self){
        let keys:Vec<Pubkey>=self.a.iter().map(|(k,_)|*k).collect();
        for part in keys.chunks(50){for (k,v) in part.iter().zip(self.b.accounts(part)){assert!(same(&v,get(&self.a,k)),"the account {} changed and no transaction of this run changed it",hex(k.as_ref()));}}
    }
    /// A market door landed. The two new reserve notes are opened with the pool key of the market's new state: the
    /// one the master gives, or the creator's own for the market she runs herself. Whoever was paid finds her notes
    /// by trying her viewing key on the outputs; the maker of a filled order also opens them from what the door
    /// published and the blinding of her order note, and finds the same.
    fn read_market_door(&mut self,name:&str,ix:&Instruction,x:&TransactIxData,first:u64){
        let mi=self.markets.iter().position(|k|k.solana==ix.accounts[0].pubkey).expect("a market of this run");let k=self.markets[mi].clone();let label=MARKETS[mi].0;
        let data=get(&self.a,&k.solana).data.clone();let version=n64(&data[P_VERSION..P_PHASE]);
        let key=self.own_key[mi].unwrap_or_else(||service_pool_key(&master(),&k.solana.to_bytes(),version));
        let (_,_,reserve)=reopen(&published(&data).unwrap(),key,&k,first).unwrap_or_else(||panic!("{name}: the pool key of state {version} does not open the market account"));
        for n in reserve{let leaf=n.leaf_index;self.noted(leaf,name,format!("market_{label}"),n,"reserve");}
        let order=(x.inputs.len()==3).then(||self.orders.iter().position(|o|o.note.nullifier==x.inputs[2].nullifier_hash).unwrap_or_else(||panic!("{name}: spends a note that is no order of this run")));
        let mut paid=Vec::new();let mut found=Vec::new();
        for j in 2..x.outputs.len(){
            let leaf=first+j as u64;
            let (who,n)=(0..self.w.len()).find_map(|i|scan(&self.w[i].keys,&self.w[i].address,Some(&self.w[i].key),&[],&self.mints,x,j,leaf).map(|(n,_)|(i,n))).unwrap_or_else(||panic!("{name}: output {j} is nobody's of this run"));
            paid.push((who,n.utxo.amount,n.utxo.asset==Mint::SOL));found.push(n.clone());self.held[who].push(n.clone());self.noted(leaf,name,role_name(who).to_string(),n,if j==2{"paid"}else{"change"});
        }
        if let Some(o)=order{
            let (maker,secret,asset)={let m=&self.orders[o];assert!(m.filled.is_none()&&m.refunded.is_none(),"{name}: an order is settled once");assert_eq!(m.market,mi,"{name}: an order of this market");
                (m.maker,field(&m.note.utxo.blinding),if m.order.side==SIDE_BUY{k.mint}else{Mint::SOL})};
            let result=&door_head(ix)[FRESH-128..];let hashes:Vec<[u8;32]>=x.outputs[2..].iter().map(|u|u.utxo_hash).collect();
            let opened=paid_notes(result,&x.private_tx_hash,secret,&self.w[maker],asset,&hashes,first+2).unwrap_or_else(||panic!("{name}: the maker cannot open what the door published"));
            assert!(opened.len()==found.len()&&opened.iter().zip(&found).all(|(a,b)|(a.utxo_hash,a.nullifier,a.utxo.amount)==(b.utxo_hash,b.nullifier,b.utxo.amount))&&paid.iter().all(|p|p.0==maker),"{name}: what the maker opens is what she finds by scanning, and all of it is hers");
            self.orders[o].filled=Some(name.to_string());
        }
        self.landed=Some(Landed{market:mi,order,paid});
    }
    /// A refund door landed: the maker of the order opens what was paid back with the blinding of her order note,
    /// and finds the same note by scanning.
    fn read_refund_door(&mut self,name:&str,ix:&Instruction,x:&TransactIxData,first:u64){
        let o=self.orders.iter().position(|o|o.note.nullifier==x.inputs[0].nullifier_hash).unwrap_or_else(||panic!("{name}: pays back a note that is no order of this run"));
        let (maker,mi,secret,asset,amount)={let m=&self.orders[o];assert!(m.filled.is_none()&&m.refunded.is_none(),"{name}: an order is settled once");(m.maker,m.market,field(&m.note.utxo.blinding),m.note.utxo.asset,m.note.utxo.amount)};
        let n=refunded_note(&door_head(ix)[40..],&x.private_tx_hash,secret,&self.w[maker],asset,amount,&x.outputs[0].utxo_hash,first).unwrap_or_else(||panic!("{name}: the maker cannot open what was paid back"));
        let (seen,_)=scan(&self.w[maker].keys,&self.w[maker].address,Some(&self.w[maker].key),&[],&self.mints,x,0,first).unwrap_or_else(||panic!("{name}: the maker does not find what was paid back"));assert_eq!((seen.utxo_hash,seen.nullifier),(n.utxo_hash,n.nullifier));
        self.held[maker].push(n.clone());self.noted(first,name,role_name(maker).to_string(),n,"refund");self.orders[o].refunded=Some(name.to_string());
        self.landed=Some(Landed{market:mi,order:Some(o),paid:vec![(maker,amount,asset==Mint::SOL)]});
    }
    /// A client's own delivery: a door that carries its payload, or, in the old way, a stage and its door, in
    /// order. Nothing after the first that does not land is tried.
    fn submit(&mut self,name:&str,ixs:&[Instruction])->Result<(),String>{
        let mut writes=0;
        for ix in ixs{let n=match ix.data[0]{5=>format!("{name}.begin"),6=>{writes+=1;format!("{name}.write{}",writes-1)}7=>format!("{name}.cancel"),_=>format!("{name}.door")};self.exec(&n,ix)?;}Ok(())
    }
}

// ---------------------------------------------------------------------------------------------------------------
// The service, as a process, and the relay between it and the validator.
// ---------------------------------------------------------------------------------------------------------------
/// What the relay tells the test of what passes through it.
enum Relayed{
    /// The node told the service the newest slot the ledger has confirmed.
    Slot(u64),
    /// The service handed in a transaction it had not handed in before, and whether it asked its node to run the
    /// transaction once before taking it. The test says what becomes of it.
    Handed(Vec<u8>,bool,Teller<Verdict>),
    /// What the node said of a transaction the relay passed on: taken, or refused with this error.
    Passed(Result<(),String>),
    /// The service asks for the pool's tree account, and the test had asked to be told: the question goes on to
    /// the validator when the test says so.
    Tree(Teller<()>),
}
/// What the test lets the relay do with a transaction: pass it on and pass the answer back; pass it on and never
/// say anything back; take it as a node would, and lose it, every time it is handed in or this once; or close the
/// line.
#[derive(Clone,Copy,PartialEq)]
enum Verdict{Pass,PassAndSayNothing,Swallow,SwallowOnce,Close}
/// One HTTP message off a stream: its first line and its body. None when the other side is gone.
fn http_read(r:&mut BufReader<TcpStream>)->Option<(String,Vec<u8>)>{
    let mut first=String::new();if r.read_line(&mut first).ok()?==0{return None}
    let (mut length,mut chunked)=(None,false);
    loop{
        let mut h=String::new();if r.read_line(&mut h).ok()?==0{return None}let h=h.trim_end();if h.is_empty(){break}
        let (k,v)=h.split_once(':')?;let (k,v)=(k.to_ascii_lowercase(),v.trim());
        if k=="content-length"{length=v.parse::<usize>().ok();}
        if k=="transfer-encoding"&&v.eq_ignore_ascii_case("chunked"){chunked=true;}
    }
    let mut body=Vec::new();
    if chunked{loop{let mut n=String::new();r.read_line(&mut n).ok()?;let n=usize::from_str_radix(n.trim().split(';').next()?,16).ok()?;let mut part=vec![0;n+2];r.read_exact(&mut part).ok()?;if n==0{break}body.extend_from_slice(&part[..n]);}}
    else if let Some(n)=length{body.resize(n,0);r.read_exact(&mut body).ok()?;}
    else{r.read_to_end(&mut body).ok()?;}
    Some((first.trim_end().to_string(),body))
}
/// Passes one question on to the validator, word for word, and returns its answer.
fn upstream(port:u16,body:&[u8])->Vec<u8>{
    let mut s=TcpStream::connect(("127.0.0.1",port)).expect("the validator listens");let _=s.set_nodelay(true);
    // (Head and body leave in one piece: two small writes in a row wait for each other on a local socket.)
    let mut asked=format!("POST / HTTP/1.1\r\nHost: 127.0.0.1:{port}\r\nContent-Type: application/json\r\nContent-Length: {}\r\nConnection: close\r\n\r\n",body.len()).into_bytes();asked.extend_from_slice(body);
    s.write_all(&asked).expect("the validator listens");
    let (first,answer)=http_read(&mut BufReader::new(s)).expect("the validator answers");assert!(first.contains(" 200 "),"the validator answered {first}");answer
}
/// The relay of one life of the service. It listens where the service looks for its node, passes every question on
/// to the validator and every answer back, word for word, and writes down what was asked. Of a transaction the
/// service hands in for the first time it asks the test what becomes of it; the same transaction handed in again
/// goes the same way, unless the test said it is lost this once: then the test is asked again. Nothing here changes
/// a byte of what the service or the validator said, but for the two things the test can tell the node of a life
/// to be: behind, and then it says so in a node's own words and the validator is not asked; or holding a name
/// less than the ledger does, for good or for a while, and then that one entry is taken out of the validator's
/// list and nothing else is.
fn relay(validator:u16,events:Teller<Relayed>,transcript:PathBuf,tree:Pubkey,hold:Arc<AtomicBool>,pool:Pubkey,tokens:Vec<[u8;32]>,lapse:Arc<Lapse>)->u16{
    let listener=TcpListener::bind("127.0.0.1:0").expect("a port for the relay");let port=listener.local_addr().unwrap().port();
    let said=Arc::new(Mutex::new((fs::OpenOptions::new().create(true).append(true).open(transcript).expect("the relay's record"),HashMap::<Vec<u8>,Verdict>::new())));
    writeln!(said.lock().unwrap().0,"@").unwrap();
    std::thread::spawn(move||{for stream in listener.incoming(){
        let Ok(stream)=stream else{break};let (events,said,hold,tokens,lapse)=(events.clone(),said.clone(),hold.clone(),tokens.clone(),lapse.clone());
        std::thread::spawn(move||{
            let _=stream.set_nodelay(true);let mut out=stream.try_clone().expect("a stream");let mut r=BufReader::new(stream);
            while let Some((_,body))=http_read(&mut r){
                let v:serde_json::Value=serde_json::from_slice(&body).expect("the service asks in JSON");let method=v["method"].as_str().unwrap_or("?").to_string();
                let answer=if method=="sendTransaction"{
                    use base64::Engine as _;
                    let tx=base64::engine::general_purpose::STANDARD.decode(v["params"][0].as_str().expect("a transaction")).expect("base64");assert!(tx.len()>64,"a transaction");
                    let name=tx[tx.len()-64..].to_vec();let checked=v["params"][1]["skipPreflight"].as_bool()!=Some(true);
                    let standing=said.lock().unwrap().1.get(&name).copied();
                    let (verdict,first)=match standing{Some(x)=>(x,false),None=>{
                        let (tell,told)=channel();if events.send(Relayed::Handed(tx.clone(),checked,tell)).is_err(){return}
                        let Ok(x)=told.recv() else{return};if x!=Verdict::SwallowOnce{said.lock().unwrap().1.insert(name.clone(),x);}(x,true)}};
                    writeln!(said.lock().unwrap().0,"sendTransaction\t{}\t{}\t{}",hex(&name),if checked{"run_first"}else{"as_it_is"},match verdict{Verdict::Pass|Verdict::PassAndSayNothing=>"passed_on",Verdict::Swallow|Verdict::SwallowOnce=>"lost",Verdict::Close=>"line_closed"}).unwrap();
                    match verdict{
                        Verdict::Close=>return,
                        Verdict::Swallow|Verdict::SwallowOnce=>serde_json::json!({"jsonrpc":"2.0","result":bs58::encode(&name).into_string(),"id":v["id"]}).to_string().into_bytes(),
                        Verdict::Pass|Verdict::PassAndSayNothing=>{
                            let a=upstream(validator,&body);
                            if first{
                                let heard:serde_json::Value=serde_json::from_slice(&a).expect("the validator answers in JSON");let e=&heard["error"];
                                let passed=if e.is_null(){Ok(())}else if e["code"].as_i64()==Some(-32002){Err(serde_json::to_string(&e["data"]["err"]).unwrap())}else{Err(format!("!{}",e["message"].as_str().unwrap_or("")))};
                                if events.send(Relayed::Passed(passed)).is_err(){return}
                            }
                            if verdict==Verdict::PassAndSayNothing{loop{std::thread::park();}}
                            a
                        }
                    }
                }else{
                    // The pool's tree account: if the test asked to be told, it is told now, and the question waits
                    // until the test lets it go on. Once.
                    let of_the_tree=method=="getAccountInfo"&&v["params"][0].as_str()==Some(tree.to_string().as_str());
                    if of_the_tree&&hold.swap(false,Ordering::SeqCst){let (tell,told)=channel();if events.send(Relayed::Tree(tell)).is_err()||told.recv().is_err(){return}}
                    // (By names.) A node that has not come as far as it was asked for says so; the validator is
                    // not asked.
                    let names=method=="getSignaturesForAddress";let about=v["params"][0].as_str().unwrap_or("?").to_string();
                    if names&&lapse.behind.load(Ordering::SeqCst)>0{
                        lapse.behind.fetch_sub(1,Ordering::SeqCst);lapse.said_behind.fetch_add(1,Ordering::SeqCst);writeln!(said.lock().unwrap().0,"{method}\t{about}\tbehind").unwrap();
                        let answer=serde_json::json!({"jsonrpc":"2.0","error":{"code":-32016,"message":"Minimum context slot has not been reached"},"id":v["id"]}).to_string().into_bytes();
                        let mut back=format!("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: {}\r\n\r\n",answer.len()).into_bytes();back.extend_from_slice(&answer);
                        if out.write_all(&back).is_err(){return}
                        continue
                    }
                    let mut a=upstream(validator,&body);
                    // (By names.) The name the test said this node does not hold is taken out of the list, and
                    // nothing else of the answer is touched. How many names the answer held as it went on is
                    // written down.
                    if names{
                        let mut listed:serde_json::Value=serde_json::from_slice(&a).expect("the validator answers in JSON");let hidden=lapse.leaves_out.lock().unwrap().clone();let mut fewer=0;
                        if let Some(list)=listed["result"].as_array_mut(){let n=list.len();list.retain(|e|!e["signature"].as_str().is_some_and(|s|hidden.iter().any(|h|h==s)));fewer=n-list.len();}
                        assert!(fewer<=1,"no two names the test hides are in one answer");
                        if fewer>0{lapse.left_out.fetch_add(fewer as u8,Ordering::SeqCst);a=listed.to_string().into_bytes();}
                        writeln!(said.lock().unwrap().0,"{method}\t{about}\t{}\t{}",listed["result"].as_array().map_or(0,|l|l.len()),if fewer>0{"one_left_out"}else{"whole"}).unwrap();
                    }
                    if method=="getTransaction"{writeln!(said.lock().unwrap().0,"{method}\t{about}").unwrap();}
                    // (Of a question for the slot, the slot that was answered is written down beside it; of one for
                    // the tree account, how many leaves the tree had in the answer, where its newest root stood and,
                    // since V68A, the slot the answer was for: a copy that reads by names writes that slot down;
                    // of one for the pool's registry account of a mint of this run, the mint and the number the
                    // answer held, or that it held none.)
                    let heard=serde_json::from_slice::<serde_json::Value>(&a).ok();
                    let slot=if method=="getSlot"{heard.as_ref().and_then(|x|x["result"].as_u64())}else if method=="getBlock"{v["params"][0].as_u64()}else{None};
                    let shown=if of_the_tree{use base64::Engine as _;heard.as_ref().and_then(|x|x["result"]["value"]["data"][0].as_str().map(str::to_string)).and_then(|d|base64::engine::general_purpose::STANDARD.decode(d).ok()).map(|d|tree_state(&d,&tree))}else{None};
                    let asked_for=if method=="getAccountInfo"{tokens.iter().find(|m|v["params"][0].as_str()==Some(registry_of(m).to_string().as_str())).copied()}else{None};
                    let number=asked_for.map(|m|{use base64::Engine as _;let held=heard.as_ref().map(|x|&x["result"]["value"]).filter(|a|!a.is_null()&&a["owner"].as_str()==Some(pool.to_string().as_str()));
                        (m,held.and_then(|a|base64::engine::general_purpose::STANDARD.decode(a["data"][0].as_str()?).ok()).and_then(|d|number_in(&pool,&m,&pool,&d)))});
                    // (A block asked for with the names of its transactions and nothing else is marked as that.)
                    let only_names=method=="getBlock"&&v["params"][1]["transactionDetails"].as_str()==Some("signatures");
                    match (slot,shown,number){(Some(s),_,_)=>writeln!(said.lock().unwrap().0,"{method}\t{s}{}",if only_names{"\tnames"}else{""}).unwrap(),(_,Some((leaves,newest,_,_)),_)=>writeln!(said.lock().unwrap().0,"{method}\ttree\t{leaves}\t{newest}\t{}",heard.as_ref().and_then(|x|x["result"]["context"]["slot"].as_u64()).map_or("-".to_string(),|s|s.to_string())).unwrap(),
                        (_,_,Some((m,n)))=>writeln!(said.lock().unwrap().0,"{method}\tnumber\t{}\t{}",hex(&m),n.map_or("-".to_string(),|n|n.to_string())).unwrap(),_ if names||method=="getTransaction"=>{},_=>writeln!(said.lock().unwrap().0,"{method}").unwrap()}
                    if let (Some(s),"getSlot")=(slot,method.as_str()){if events.send(Relayed::Slot(s)).is_err(){return}}
                    a
                };
                let mut back=format!("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: {}\r\n\r\n",answer.len()).into_bytes();back.extend_from_slice(&answer);
                if out.write_all(&back).is_err(){return}
            }
        });
    }});
    port
}
/// What the indexer of this run does with the next question: it answers as the tree of spent notes is; it answers
/// with a neighbour that is not one; or it lets the caller in and says nothing.
const HONEST:u8=0;const LIES:u8=1;const SILENT:u8=2;
/// The indexer of this run. It answers one question of the pool's indexer, in that indexer's words: where in the
/// tree of spent notes a nullifier is not. Nobody tends that tree here, so it is the first tree, which holds
/// nothing, and the answer for every nullifier is its two ends. Every question is written down, with what the
/// indexer did. It is no indexer of anybody's network: it stands where one would stand.
fn indexer(tree:Pubkey,nf_root:[u8;32],mode:Arc<AtomicU8>,transcript:PathBuf)->u16{
    let listener=TcpListener::bind("127.0.0.1:0").expect("a port for the indexer");let port=listener.local_addr().unwrap().port();
    std::thread::spawn(move||{
        let first=Tree::new();assert_eq!(first.nf.root(),nf_root,"the tree of spent notes the ledger starts with is the first");let b58=|b:&[u8]|bs58::encode(b).into_string();
        for stream in listener.incoming(){
            let Ok(stream)=stream else{break};let mut out=stream.try_clone().expect("a stream");let Some((head,body))=http_read(&mut BufReader::new(stream)) else{continue};
            let v:serde_json::Value=serde_json::from_slice(&body).expect("the service asks the indexer in JSON");let how=mode.load(Ordering::SeqCst);
            assert!(head.starts_with("POST /getNonInclusionProofs ")&&v["method"]=="getNonInclusionProofs"&&v["params"]["treeAccount"]==tree.to_string(),"the one question the service asks an indexer: {head}");
            let asked:Vec<[u8;32]>=v["params"]["leaves"].as_array().expect("nullifiers").iter().map(|x|bs58::decode(x.as_str().unwrap()).into_vec().unwrap().try_into().unwrap()).collect();
            let mut said=fs::OpenOptions::new().create(true).append(true).open(&transcript).expect("the indexer's record");
            writeln!(said,"{}\t{}",["honest","lies","silent"][how as usize],asked.iter().map(|n|hex(n)).collect::<Vec<_>>().join(" ")).unwrap();
            if how==SILENT{continue}
            let proofs:Vec<serde_json::Value>=asked.iter().map(|n|{
                let w=first.nf.get_non_inclusion_proof(&BigUint::from_bytes_be(n)).unwrap();let mut low=w.leaf_lower_range_value;if how==LIES{low[31]^=1;}
                serde_json::json!({"leaf":b58(n),"merkleContext":{"treeType":0,"tree":tree.to_string()},"path":w.merkle_proof.iter().map(|x|b58(x)).collect::<Vec<_>>(),"lowElement":b58(&low),"lowElementIndex":w.leaf_index,
                    "highElement":b58(&w.leaf_higher_range_value),"highElementIndex":0,"root":b58(&nf_root),"rootSeq":0,"rootIndex":0})}).collect();
            let answer=serde_json::json!({"jsonrpc":"2.0","id":v["id"],"result":{"context":{"blockTime":0,"slot":0},"proofs":proofs}}).to_string();
            let _=out.write_all(format!("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{answer}",answer.len()).as_bytes());
        }
    });
    port
}
/// The service as a process of this test. It is a process that runs until it is stopped, and it does not end with
/// the test by itself: whatever ends this test, a failed assertion among it, stops the process too.
struct Life(Child);
impl Life{fn end(&mut self){let _=self.0.kill();let _=self.0.wait();}}
impl Drop for Life{fn drop(&mut self){self.end()}}
/// One life of the service: its process, where its door is, the record of what was asked there and answered, what
/// it writes on its output, and what its relay saw.
struct Proc{name:String,child:Life,door:String,record:fs::File,asked:u64,rx:Receiver<String>,relayed:Receiver<Relayed>,held:Option<Answer>,wallet:Pubkey,hold:Arc<AtomicBool>,lapse:Arc<Lapse>,how:How,seen:usize}
/// What the test tells the relay of one life, and what the relay did of it. A name that is set here is left out of
/// every answer to the question which transactions named an address, for as long as it is set: a node may hold
/// less than the ledger does, and it may come to a name late. And the node of this life says so many times first
/// that it has not come as far as it was asked for.
#[derive(Default)]
struct Lapse{leaves_out:Mutex<Vec<String>>,behind:AtomicU8,left_out:AtomicU8,said_behind:AtomicU8}
/// How a life of the service is started: how often it looks at the ledger by itself (0: only when asked); the slots
/// of a step and the digits of what it shows the public (1 and 0: the market as it is, slot by slot); whether it
/// is given the indexer of this run; and where it begins if it finds no record of its own: at the first slot of
/// this run, with a tree that holds nothing, or with the tree as the ledger holds it at that moment.
#[derive(Clone,Copy,PartialEq)]
/// (V68A: `names`: it reads the ledger by names; `file`: the address of its node is given to it in a file.)
struct How{every:u64,step:u64,digits:u32,indexer:bool,now:bool,names:bool,file:bool}
const ASKED:How=How{every:0,step:1,digits:0,indexer:false,now:false,names:false,file:false};
impl How{fn text(&self)->String{format!("every={} step={} digits={} indexer={} from={}",self.every,self.step,self.digits,u8::from(self.indexer),if self.now{"now"}else{"first"})+if self.names{" reads=names"}else{""}+if self.file{" node=file"}else{""}}}
/// A question that is inside: its number in the record of its door, and where its answer will come.
struct Inside{n:u64,told:Receiver<Answer>}
/// What a door answered: the status and the body. Err: the door did not answer.
type Answer=Result<(u16,String),String>;
/// What a service's door answered, or what its relay saw.
enum Heard{Answer(Answer),Relayed(Relayed)}
/// One question at a door, and its answer. One connection, which the door closes.
fn at_door(door:&str,method:&str,path:&str,body:&str)->Answer{
    let mut s=TcpStream::connect(door).map_err(|e|format!("no door at {door}: {e}"))?;let _=s.set_nodelay(true);
    s.write_all(format!("{method} {path} HTTP/1.1\r\nHost: {door}\r\nContent-Type: application/json\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{body}",body.len()).as_bytes()).map_err(|e|e.to_string())?;
    let (first,answer)=http_read(&mut BufReader::new(s)).ok_or("the door closed and answered nothing")?;
    let status=first.split(' ').nth(1).and_then(|x|x.parse().ok()).ok_or(format!("the door answered {first}"))?;
    Ok((status,String::from_utf8(answer).map_err(|e|e.to_string())?))
}
/// A question as the scenario words it, which is how V53A's commands were worded, and as it is asked at the door:
/// how the door is knocked at, which door, and the JSON object that goes in. A part the scenario leaves out is a
/// member the object does not have.
fn question_of(line:&str)->(&'static str,&'static str,String){
    let p:Vec<&str>=line.split(' ').collect();let part=|i:usize|p.get(i).copied();
    let object=|members:&[(&str,Option<&str>)]|{let mut o=serde_json::Map::new();for (k,v) in members{if let Some(v)=v{o.insert(k.to_string(),serde_json::Value::String(v.to_string()));}}serde_json::Value::Object(o).to_string()};
    match p[0]{
        "STATUS"=>("GET","/status",String::new()),
        "MARKET"=>("POST","/market",object(&[("market",part(1))])),
        "TICK"=>("POST","/work","{}".to_string()),
        "REGISTER"=>("POST","/register",object(&[("address",part(1))])),
        "OPENING"=>("POST","/opening",object(&[("market",part(1))])),
        "CLAIM"=>("POST","/claim",object(&[("market",part(1)),("ledger",part(2))])),
        "QUOTE"=>("POST","/quote",object(&[("market",part(1)),("side",part(2).map(|s|match s{"1"=>"buy","2"=>"sell",x=>x})),("amount",part(3))])),
        other=>panic!("the scenario has no question {other}"),
    }
}
/// The members an answer of the door has beside `said`, by its word, in the order the service's own line has them.
const ANSWERS:[(&str,&[&str]);17]=[("STATUS",&["read","leaves","markets","open","orders","unread","addresses","asked","set_aside","pool_proofs","wallet"]),("QUOTE",&["out","fee","price","change","graduates"]),
    ("MARKET",&["slot","phase","valuation"]),("NO-MARKET",&["why"]),
    ("NO-QUOTE",&["why"]),("REGISTERED",&["orders_read"]),("NOT-AN-ADDRESS",&[]),("QUEUED",&[]),("ASKED-BEFORE",&[]),("NO-SUCH-LEDGER",&[]),("NO-SUCH-MARKET",&[]),("OPENING",&["instructions"]),("NOT-READY",&["why"]),
    ("WORKED",&["turn"]),("NO-SUCH-DOOR",&[]),("NOT-A-QUESTION",&[]),("NOT-NOW",&[])];
/// An answer of the door as the line the service means, and the instructions that came with it. The answer is a JSON
/// object: `said` is its word, and it has exactly the members its word has, each a text. In the line a member is
/// `name=value`; `why` is its value alone; a turn is its line; an opening is the number of its instructions, and each
/// instruction is an object of a program, its data and its accounts, each account a key and two flags.
fn line_of(status:u16,body:&str)->(String,Vec<Instruction>){
    let v:serde_json::Value=serde_json::from_str(body).unwrap_or_else(|e|panic!("the door answered something that is no JSON ({e}): {body}"));
    let o=v.as_object().unwrap_or_else(||panic!("the door answered something that is no object: {body}"));
    let said=o.get("said").and_then(|x|x.as_str()).unwrap_or_else(||panic!("an answer without its word: {body}"));
    let (_,members)=ANSWERS.iter().find(|(word,_)|*word==said).unwrap_or_else(||panic!("an answer this test does not know: {body}"));
    assert!(o.len()==members.len()+1&&members.iter().all(|m|o.contains_key(*m)),"the answer {said} has other members than its word has: {body}");
    assert_eq!(status,match said{"NO-SUCH-DOOR"=>404,"NOT-A-QUESTION"=>400,"NOT-NOW"=>503,_=>200},"the status of the answer {said}");
    if said=="OPENING"{
        let key=|x:&serde_json::Value|Pubkey::new_from_array(x.as_str().and_then(unhex32).unwrap_or_else(||panic!("a key that is not 32 bytes in hex: {body}")));
        let ixs:Vec<Instruction>=o["instructions"].as_array().unwrap_or_else(||panic!("an opening without its instructions: {body}")).iter().map(|i|{
            assert!(i.as_object().is_some_and(|x|x.len()==3),"an instruction is a program, its data and its accounts: {body}");
            let accounts=i["accounts"].as_array().unwrap_or_else(||panic!("an instruction without its accounts: {body}")).iter().map(|m|{
                assert!(m.as_object().is_some_and(|x|x.len()==3),"an account is a key and two flags: {body}");
                AccountMeta{pubkey:key(&m["key"]),is_signer:m["signer"].as_bool().expect("a flag"),is_writable:m["writable"].as_bool().expect("a flag")}}).collect();
            Instruction{program_id:key(&i["program"]),accounts,data:i["data"].as_str().and_then(unhex).unwrap_or_else(||panic!("data that is no hex: {body}"))}}).collect();
        return (format!("OPENING {}",ixs.len()),ixs)
    }
    let text=|m:&str|o[m].as_str().unwrap_or_else(||panic!("the member {m} of the answer {said} is no text: {body}"));
    if said=="WORKED"{return (text("turn").to_string(),vec![])}
    let mut line=said.to_string();for m in members.iter(){line.push(' ');if *m!="why"{line.push_str(m);line.push('=');}line.push_str(text(m));}
    (line,vec![])
}
/// What becomes of a delivery the service hands to its node: it lands; it is lost on the way; it is lost on the way
/// once, and lands when the service hands it in again; it reaches the ledger so many slots late, by another way,
/// while the service waits for it; the process is stopped with the delivery in its hands, before anything reached
/// the ledger; or the process is stopped when the delivery has landed and before it hears so. There is nothing in
/// between: a delivery is one transaction.
#[derive(Clone,Copy,PartialEq,Debug)]
enum Fate{Land,Lose,LoseOnce,Late(u64),StopBefore,StopAfter}
impl Proc{
    /// Asks at the door, on a thread of its own: the test goes on while the question is inside. What is asked is
    /// written into the record of this door at once, with its number: the answer to a turn may come after other
    /// questions were asked and answered.
    fn knock(&mut self,line:&str)->Inside{
        let (method,path,body)=question_of(line);let n=self.asked;self.asked+=1;writeln!(self.record,"> {n} {method} {path} {body}").unwrap();
        let (tell,told)=channel();let door=self.door.clone();
        std::thread::spawn(move||{let _=tell.send(at_door(&door,method,path,&body));});Inside{n,told}
    }
    /// What comes next while a question is inside: from the relay first, because the service answers nothing
    /// before its node gave it what it asked for.
    fn next(&mut self,inside:&Inside)->Heard{
        let began=Instant::now();
        loop{
            if let Ok(r)=self.relayed.try_recv(){return Heard::Relayed(r)}
            if let Some(a)=self.held.take(){return Heard::Answer(a)}
            match inside.told.recv_timeout(Duration::from_millis(5)){
                Ok(a)=>self.held=Some(a),
                Err(RecvTimeoutError::Disconnected)=>self.held=Some(Err("the question was lost".to_string())),
                Err(RecvTimeoutError::Timeout)=>assert!(began.elapsed()<Duration::from_secs(1800),"the service {} did not answer within half an hour",self.name)}
        }
    }
    /// Writes an answer into the record of this door, and gives it as the line the service means, with the
    /// instructions that came with it.
    fn answered(&mut self,inside:&Inside,status:u16,body:&str)->(String,Vec<Instruction>){writeln!(self.record,"< {} {status} {body}",inside.n).unwrap();line_of(status,body)}
    /// What the node said of the transaction the relay was just told to pass on.
    fn passed(&mut self)->Result<(),String>{
        loop{match self.relayed.recv_timeout(Duration::from_secs(120)).unwrap_or_else(|_|panic!("the relay of the service {} did not say what the validator answered",self.name)){Relayed::Passed(r)=>return r,Relayed::Slot(_)=>{}Relayed::Handed(..)|Relayed::Tree(_)=>panic!("the service {} handed in two transactions at once",self.name)}}
    }
    /// Stops the process at once, as a power cut would. That is the only way it is ever stopped. Up to then it has
    /// written one line on its output, when it was ready: what it has to say, it says at its door and in its journal.
    fn kill(&mut self){
        assert!(self.rx.try_recv().is_err(),"the service {} wrote something on its output after it was ready",self.name);
        self.child.end();
    }
    /// What the script says of the indexer in the line of a turn: what it did, if this life was given it.
    fn indexer_word(&self,w:&World)->String{if self.how.indexer{format!(" indexer={}",["honest","lies","silent"][w.indexer_does.load(Ordering::SeqCst) as usize])}else{String::new()}}
    /// Stops the process while a question is inside: the question gets no answer.
    fn cut(&mut self,inside:&Inside){self.kill();writeln!(self.record,"< {} -",inside.n).unwrap();}
}
/// Starts the service: the master secret file, the platform's shielded address, the circuit tool, the folder of
/// the market relation, a work folder of its own, the least fee, where its node is (the relay of this life), the
/// first slot it reads, how long it rests between two looks at a delivery or at its door, where its door shall be
/// (on this machine, at any free port), and how often it looks at the ledger by itself: never, unless `every` says
/// otherwise. It writes one line: where its door is, and who it is, and that is who the master makes it.
fn spawn(w:&mut World,c:&Path,name:&str)->Proc{spawn_as(w,c,name,ASKED)}
fn spawn_every(w:&mut World,c:&Path,name:&str,every:u64)->Proc{spawn_as(w,c,name,How{every,..ASKED})}
fn spawn_as(w:&mut World,c:&Path,name:&str,how:How)->Proc{
    let every=how.every;let work=c.join("work").join(format!("service-{name}"));fs::create_dir_all(&work).unwrap();
    // The master secret is in a file nobody but its owner can read: the service takes it from no other.
    {use std::os::unix::fs::PermissionsExt as _;fs::set_permissions(c.join("fixtures/master.txt"),fs::Permissions::from_mode(0o600)).unwrap();}
    let err=fs::OpenOptions::new().create(true).append(true).open(c.join("evidence").join(format!("service-{name}.stderr.txt"))).unwrap();
    let (events,relayed)=channel();let hold=Arc::new(AtomicBool::new(false));let lapse=Arc::new(Lapse::default());let port=relay(w.validator,events,c.join("evidence").join(format!("service-{name}.asked.txt")),w.e.tree,hold.clone(),w.e.spp,MARKETS.iter().map(|x|x.2).collect(),lapse.clone());
    let mut child=Life(Command::new(env!("CARGO_BIN_EXE_ghost-service")).arg(c.join("fixtures/master.txt")).arg(hex(&w.w[PLATFORM].address.to_bytes())).arg(c.join("tools/xark")).arg(c.join("circuit")).arg(&work).arg(LEAST_FEE.to_string())
        // (V68A) The address of its node: in the open, for it is of this machine; or, as a service is given the
        // address of a node that is paid for, in a file nobody else can read.
        .arg(if how.file{use std::os::unix::fs::PermissionsExt as _;let at=c.join("work").join(format!("service-{name}.node.txt"));fs::write(&at,format!("http://127.0.0.1:{port}\n")).unwrap();fs::set_permissions(&at,fs::Permissions::from_mode(0o600)).unwrap();format!("file:{}",at.display())}else{format!("http://127.0.0.1:{port}")})
        .arg(if how.now{"now".to_string()}else{w.first.to_string()}).arg(LOOK_MS.to_string()).arg("127.0.0.1:0").arg(every.to_string())
        .arg(how.step.to_string()).arg(how.digits.to_string()).arg(if how.indexer{format!("http://127.0.0.1:{}",w.indexer)}else{"-".to_string()}).arg(c.join("refund")).arg(if how.names{"names"}else{"blocks"})
        .stdin(Stdio::null()).stdout(Stdio::piped()).stderr(err).spawn().expect("the service starts"));
    // Whoever started this test is told which process the service is: should the test end without stopping it, that
    // is the process to stop.
    println!("GHOST V68A a copy of the service runs as process {}",child.0.id());
    let out=BufReader::new(child.0.stdout.take().unwrap());let (tx,rx)=channel();
    std::thread::spawn(move||{for l in out.lines(){let Ok(l)=l else{break};if tx.send(l).is_err(){break}}});
    let ready=rx.recv_timeout(Duration::from_secs(120)).unwrap_or_else(|_|panic!("the service {name} did not start; see evidence/service-{name}.stderr.txt"));
    let door=value(&ready,"door").to_string();assert!(door.starts_with("127.0.0.1:"),"the door of the service is on this machine");
    assert_eq!(ready,format!("READY door={door} wallet={} address={}",hex(w.w[SERVICE].solana.as_ref()),hex(&w.w[SERVICE].address.to_bytes())),"the service is the wallet and the address the master makes it");
    // The record of this copy's door: every life begins with a line of its own, and numbers its questions from 0.
    let mut record=fs::OpenOptions::new().create(true).append(true).open(c.join("evidence").join(format!("door-{name}.txt"))).unwrap();writeln!(record,"@ {}",how.text()).unwrap();
    let mut p=Proc{name:name.to_string(),child,door,record,asked:0,rx,relayed,held:None,wallet:w.w[SERVICE].solana,hold,lapse,how,seen:0};p.seen=journal_of(c,&p).len();
    w.count("service_starts");w.said("spawn",name,&format!("work=service-{name} {}",how.text()),"READY");p
}
/// One question at a service's door. The service asks its node whatever it needs, through its relay, and nothing
/// here answers for the node. `tick` names what the service hands in; `fate` says what becomes of it, and may let
/// something else happen first. Returns the answer and the instructions that came with it, or nothing if the
/// process was stopped.
fn command(w:&mut World,p:&mut Proc,tick:&str,line:&str,fate:&mut dyn FnMut(&mut World,&Instruction)->Fate)->Option<(String,Vec<Instruction>)>{
    // What this run saw succeed is what the validator's blocks hold, before the service reads the same blocks.
    w.read_blocks();w.told=None;w.heard.clear();w.window_end=None;let inside=p.knock(line);let mut handed=false;let mut once:Option<(Vec<u8>,Instant)>=None;
    loop{
        match p.next(&inside){
            Heard::Answer(a)=>{
                let (status,body)=a.unwrap_or_else(|why|panic!("the service {} did not answer {} ({why}); see evidence/service-{}.stderr.txt",p.name,line.split(' ').next().unwrap(),p.name));
                return Some(p.answered(&inside,status,&body))
            }
            // The slot the service works at is the first its node tells it in a command. Every slot it is told
            // after that, it is told while it waits for a delivery.
            Heard::Relayed(Relayed::Slot(s))=>{if w.told.is_none(){w.told=Some(s);}w.heard.push(s);}
            Heard::Relayed(Relayed::Passed(_))=>panic!("{tick}: the relay passed on a transaction the test had not let through"),
            // The service has decided and made its application proof, and asks for the pool's tree account. The
            // test had asked to be told: before the service sees the account, a stranger's leaf lands in the tree.
            Heard::Relayed(Relayed::Tree(go))=>{let (name,amount)=w.at_tree.take().unwrap_or_else(||panic!("{tick}: the relay held a question nobody asked it to hold"));w.outside(&name,amount);go.send(()).expect("the relay");}
            Heard::Relayed(Relayed::Handed(tx,checked,verdict))=>{
                // A delivery that was lost once. The service waits for it, and hands the same transaction in again,
                // as it is, when two seconds have passed and not before. This time it reaches the validator.
                if let Some((lost,at))=once.take(){
                    assert!(!checked&&tx==lost,"{tick}: what the service hands in again is the same transaction, as it is");
                    assert!(at.elapsed()>=Duration::from_secs(2),"{tick}: the service handed its transaction in again after {} ms",at.elapsed().as_millis());
                    let name=format!("{tick}.door");let s=w.sending(&name,&tx);let height=w.b.height();verdict.send(Verdict::Pass).expect("the relay");
                    p.passed().unwrap_or_else(|why|panic!("{tick}: the validator did not take a transaction that was handed in again: {why}"));
                    w.sent(s,height).unwrap_or_else(|why|panic!("{tick}: a delivery that was handed in again failed: {why}"));continue
                }
                // What the service hands in is what its own wallet signed and pays for, and that wallet signs two
                // things only: a market door of the GHOST program that carries its payload, or a refund door that
                // carries its payload. One in a command: that is a delivery. It asks its node to run the
                // transaction once before taking it. Nothing here signs for it.
                assert!(!handed&&checked,"{tick}: a delivery of the service is one transaction, which its node runs once before it takes it");handed=true;
                let (_,payer,_,_,ix)=unsigned(&tx).unwrap_or_else(||panic!("{tick}: the service handed in something that is no transaction of this run"));
                assert!(payer==p.wallet&&ix.program_id==w.e.app&&matches!(ix.data.first(),Some(&24)|Some(&25)),"{tick}: the service handed in something its wallet may not sign");
                // (The window of a delivery through the market door, as the door carries it: the last slot it may
                // land in. A refund door carries its first slot and no last one.)
                let name=format!("{tick}.door");w.window_end=(ix.data[0]==24).then(||n64(&ix.data[42..50]));
                match fate(w,&ix){
                    Fate::StopBefore=>{p.cut(&inside);let _=verdict.send(Verdict::Close);return None}
                    // A transaction that is lost never reaches the validator. It stays good until its blockhash runs
                    // out, and the service, which was told that its node took it, waits for it.
                    Fate::Lose=>{w.lost.push((name,tx));verdict.send(Verdict::Swallow).expect("the relay");}
                    // Lost once: the node says it took the transaction, and nothing reaches the validator. What
                    // the service hands in next is asked about again.
                    Fate::LoseOnce=>{once=Some((tx,Instant::now()));verdict.send(Verdict::SwallowOnce).expect("the relay");}
                    Fate::Late(slots)=>{
                        verdict.send(Verdict::Swallow).expect("the relay");let from=w.now();
                        // The delivery is on its way, and the turn is not over. What the scenario wants asked in
                        // the meantime is asked now, and answered now: the service does not stand still.
                        for (kind,line,detail) in std::mem::take(&mut w.meanwhile){
                            let between=p.knock(&line);
                            let (status,body)=loop{match p.next(&between){
                                Heard::Answer(a)=>break a.unwrap_or_else(|why|panic!("{tick}: the service did not answer {kind} while its delivery was on its way: {why}")),
                                Heard::Relayed(Relayed::Slot(s))=>w.heard.push(s),
                                Heard::Relayed(_)=>panic!("{tick}: the service handed in a second transaction while one was on its way")}};
                            let (said,_)=p.answered(&between,status,&body);w.said(kind,&p.name,format!("{detail} during={tick}").trim_start(),&said);w.asked_meanwhile.push(said);
                        }
                        w.wait(from+slots,"a delivery the service handed to its node reaches the ledger late");
                        w.send(&name,&tx).unwrap_or_else(|why|panic!("{tick}: a delivery that was only late failed: {why}"));
                    }
                    f@(Fate::Land|Fate::StopAfter)=>{
                        let s=w.sending(&name,&tx);let height=w.b.height();verdict.send(if f==Fate::StopAfter{Verdict::PassAndSayNothing}else{Verdict::Pass}).expect("the relay");
                        match p.passed(){
                            Ok(())=>{let landed=w.sent(s,height);
                                if f==Fate::StopAfter{assert!(landed.is_ok(),"{tick}: the delivery landed before the service was stopped: {landed:?}");p.cut(&inside);return None}}
                            // The node ran it against what the ledger has confirmed, and it could only fail.
                            Err(why)=>{assert!(f==Fate::Land&&!why.starts_with('!'),"{tick}: the validator did not take the service's transaction: {why}");w.unsent(s,&why);}
                        }
                    }
                }
            }
        }
    }
}
fn land(_:&mut World,_:&Instruction)->Fate{Fate::Land}
/// A question to the service that delivers nothing: its answer, written into the script.
fn ask(w:&mut World,p:&mut Proc,kind:&str,line:&str,detail:&str)->String{
    let (a,ixs)=command(w,p,"-",line,&mut land).unwrap();assert!(ixs.is_empty());w.said(kind,&p.name,detail,&a);a
}
/// Everything a caller writes at a door, and what comes back. `rest` is how long the caller waits between its last
/// byte and its first look at the answer: a door that lets go of a connection while something unread is in it has
/// the connection cut, and a caller who looks a moment later finds the cut and not the answer.
fn raw_at_door(door:&str,sent:&[u8],rest:Duration)->Answer{
    let mut s=TcpStream::connect(door).map_err(|e|format!("no door at {door}: {e}"))?;let _=s.set_nodelay(true);s.write_all(sent).map_err(|e|e.to_string())?;std::thread::sleep(rest);
    let (first,answer)=http_read(&mut BufReader::new(s)).ok_or("the door closed and answered nothing")?;
    let status=first.split(' ').nth(1).and_then(|x|x.parse().ok()).ok_or(format!("the door answered {first}"))?;
    Ok((status,String::from_utf8(answer).map_err(|e|e.to_string())?))
}
/// What is no question. `sent` is every byte the caller writes; the record of the door has the name of the case.
/// The door answers it by itself, with the status that says why. The service's own thread never hears of it: its
/// journal has no line for it.
fn wrong(w:&mut World,p:&mut Proc,name:&str,sent:&[u8],rest:Duration,status:u16,said:&str){
    let n=p.asked;p.asked+=1;writeln!(p.record,"> {n} ! {name} ").unwrap();
    let got=raw_at_door(&p.door,sent,rest).unwrap_or_else(|why|panic!("{name}: {why}"));
    writeln!(p.record,"< {n} {} {}",got.0,got.1).unwrap();
    assert_eq!(got,(status,format!(r#"{{"said":"{said}"}}"#)),"{name}: what the door answers to what is no question");
    w.said("wrong",&p.name,&format!("what={name}"),&format!("{status} {said}"));
}
/// The door lets so many callers in at once, and no more. As many come in and say nothing yet. One more asks how
/// the service stands: the door tells him to come back, and he has that answer although nobody read his question.
/// Then each of those inside says something that is no question, and is told so. After that there is room again:
/// the next question of the run is let in. (Each caller inside is gone when the test has read his answer; for the
/// door to be full again, none of them would have to be.)
fn house_full(w:&mut World,p:&mut Proc,inside_most:usize){
    let n=p.asked;p.asked+=1;writeln!(p.record,"> {n} ! house_full ").unwrap();
    let silent:Vec<TcpStream>=(0..inside_most).map(|_|TcpStream::connect(&p.door).expect("the door lets a caller in")).collect();
    let got=raw_at_door(&p.door,b"GET /status HTTP/1.1\r\nHost: door\r\n\r\n",Duration::from_millis(50)).unwrap_or_else(|why|panic!("house_full: {why}"));
    writeln!(p.record,"< {n} {} {}",got.0,got.1).unwrap();
    assert_eq!(got,(503,r#"{"said":"NOT-NOW"}"#.to_string()),"house_full: with {inside_most} callers inside, the next is told to come back");
    for mut s in silent{
        s.write_all(b"hello\r\n").expect("the door");let (first,answer)=http_read(&mut BufReader::new(s)).expect("a caller who was let in is answered");
        assert!(first.starts_with("HTTP/1.1 400 ")&&answer==br#"{"said":"NOT-A-QUESTION"}"#,"house_full: a caller who was inside and said something that is no question is told so: {first}");
    }
    w.said("wrong",&p.name,"what=house_full","503 NOT-NOW");
}
/// TICK: the service works once. `fate` is what becomes of its delivery, if it makes one. Returns the service's
/// answer, or nothing if it was stopped. The script says which slot the service worked at, and the time table how
/// long the turn took and how much of that was waiting for the ledger.
fn tick(w:&mut World,p:&mut Proc,name:&str,fate:Fate)->Option<String>{
    let text=match fate{Fate::Land=>"land".to_string(),Fate::Lose=>"lose".to_string(),Fate::LoseOnce=>"lose_once".to_string(),Fate::Late(n)=>format!("late_{n}"),Fate::StopBefore=>"stop_before".to_string(),Fate::StopAfter=>"stop_after".to_string()};
    tick_with(w,p,name,&text,&mut |_,_|fate)
}
/// A TICK whose delivery meets what `fate` decides at the moment the service hands it to its node: `fate` is given
/// the instruction the service signed, and may let something happen on the ledger before it answers.
fn tick_with(w:&mut World,p:&mut Proc,name:&str,text:&str,fate:&mut dyn FnMut(&mut World,&Instruction)->Fate)->Option<String>{
    w.landed=None;let (began,waited)=(Instant::now(),w.ledger_ms);
    w.inside=Some(name.to_string());let got=command(w,p,name,"TICK",fate);w.inside=None;let told=w.told.expect("a turn asks for the slot");
    // A delivery that never lands: the service waits until its node tells it a slot past the window of the
    // delivery, and stops there, at the first such slot. Then it reads the ledger again, and is told a slot once
    // more: two slots past the window, and no third. One that somebody else delivers in the meantime: the service
    // stops inside the window, and reads the ledger inside the window.
    if text=="lose"||text=="lose_and_copied"{
        let end=w.window_end.expect("a delivery");let past=w.heard.iter().filter(|s|**s>end).count();
        assert!(past==if text=="lose"{2}else{0},"{name}: the window of the delivery ends with slot {end}; the service's node told it a later slot {past} times before the turn was over");
    }
    writeln!(w.t.timing,"turn\t{name}\t{told}\t{}\t{}",began.elapsed().as_millis(),w.ledger_ms-waited).unwrap();
    // (The line of the script carries the newest slot the ledger had confirmed when the turn was over.)
    let answer=got.map(|(a,ixs)|{assert!(ixs.is_empty());a});w.count("ticks");w.now();let indexer=p.indexer_word(w);w.said("tick",name,&format!("by={} fate={text} told={told}{indexer}",p.name),answer.as_deref().unwrap_or("STOPPED"));answer
}
/// Two copies of the service work on the same ledger at once: `first` prepares its delivery and hands it to its
/// node, and before the node has it `second` works a whole TICK, a slot or more later, and its delivery lands.
/// (Told the same slot, the two would make the same instruction, and with the same blockhash the same transaction:
/// a ledger takes that once, and there would be nothing to race.) Then the first copy's node gets its transaction,
/// runs it against what the ledger has confirmed, and refuses it. Returns both answers.
fn race(w:&mut World,first:&mut Proc,second:&mut Proc,name:&str,inner:&str)->(String,String){
    w.landed=None;let mut other=None;let second_name=second.name.clone();let mut told_first=None;let (began,waited)=(Instant::now(),w.ledger_ms);
    let got=command(w,first,name,"TICK",&mut |w,_|{
        if other.is_none(){
            told_first=w.told;w.wait(told_first.unwrap()+1,"the second copy of the service is told a later slot than the first");let (began,waited)=(Instant::now(),w.ledger_ms);let (a,_)=command(w,second,inner,"TICK",&mut land).unwrap();let told=w.told.expect("a turn asks for the slot");
            writeln!(w.t.timing,"turn\t{inner}\t{told}\t{}\t{}",began.elapsed().as_millis(),w.ledger_ms-waited).unwrap();
            let indexer=second.indexer_word(w);w.count("ticks");w.said("tick",inner,&format!("by={second_name} fate=land told={told} inside={name}{indexer}"),&a);other=Some(a);}
        Fate::Land}).unwrap();
    let told=told_first.expect("the first copy made a delivery");writeln!(w.t.timing,"turn\t{name}\t{told}\t{}\t{}",began.elapsed().as_millis(),w.ledger_ms-waited).unwrap();
    w.count("ticks");w.said("tick",name,&format!("by={} fate=land told={told} raced={inner}",first.name),&got.0);(got.0,other.expect("the first copy made a delivery"))
}
/// OPENING: the service prepares the opening of a market for its creator. Returns its answer, the instruction,
/// and the slot the service was told: the opening is good for 32 slots from there.
fn opening(w:&mut World,p:&mut Proc,mi:usize)->(String,Vec<Instruction>,u64){
    let (a,ixs)=command(w,p,"-",&format!("OPENING {}",hex(&MARKETS[mi].2)),&mut land).unwrap();let told=w.told.expect("an opening asks for the slot");
    w.said("opening",&p.name,&format!("market={} told={told}",MARKETS[mi].0),&a);(a,ixs,told)
}
/// The lines of a copy's journal, as they stand now.
fn journal_of(c:&Path,p:&Proc)->Vec<String>{let text=fs::read_to_string(c.join("work").join(format!("service-{}",p.name)).join("journal.tsv")).unwrap_or_default();let whole=text.ends_with('\n');let mut l:Vec<String>=text.lines().map(str::to_string).collect();if !whole{l.pop();}l}
/// The next turn of its own the service writes into its journal, from the line `from` on: where it stands, the slot
/// it names and what it says. The test waits for it.
fn own_line(c:&Path,p:&Proc,name:&str,from:usize)->(usize,u64,String){
    let began=Instant::now();
    loop{
        let lines=journal_of(c,p);
        if let Some((i,l))=lines.iter().enumerate().skip(from).find(|(_,l)|l.starts_with("turn\t")){
            let f:Vec<&str>=l.split('\t').collect();assert!(f.len()==4&&f[2].starts_with("by=clock "),"{name}: the next turn in the journal is not one of the service's own: {l}");
            return (i,f[1].parse().expect("a slot"),f[3].to_string())
        }
        assert!(began.elapsed()<Duration::from_secs(180),"{name}: the service wrote down no turn of its own within three minutes");std::thread::sleep(Duration::from_millis(20));
    }
}
/// A turn the service works by itself and writes down, and in which it delivers nothing: it read something new,
/// and there was nothing for it to do. Nobody asked for it. Returns what the service says of the turn.
fn own_idle(w:&mut World,p:&mut Proc,name:&str,c:&Path)->String{
    w.read_blocks();let began=Instant::now();let (at,slot,said)=own_line(c,p,name,p.seen);p.seen=at+1;
    while let Ok(r)=p.relayed.try_recv(){assert!(matches!(r,Relayed::Slot(_)),"{name}: the service handed something in where nothing is to do");}
    assert!(!said.contains("handed_in="),"{name}: the service delivers where the scenario has nothing for it to do: {said}");
    writeln!(w.t.timing,"turn\t{name}\t{slot}\t{}\t0",began.elapsed().as_millis()).unwrap();
    let indexer=p.indexer_word(w);w.count("own_turns");w.now();w.said("clock",name,&format!("by={} fate=land told={slot}{indexer}",p.name),&said);said
}
/// A while in which nothing lands that concerns the service and nobody asks it anything: how often it looks at the
/// ledger by itself. Between two looks it lets `every` milliseconds pass. A look asks its node for the newest slot
/// once, and once more if the ledger has moved and it works a turn: so many questions for the slot at most, and
/// one at least, because it does look.
fn quiet(w:&mut World,p:&mut Proc,name:&str,ms:u64,every:u64){
    while let Ok(r)=p.relayed.try_recv(){assert!(matches!(r,Relayed::Slot(_)),"{name}: the service handed something in where nothing is to do");}
    let from=w.now();let began=Instant::now();let mut looks=0u64;
    while began.elapsed()<Duration::from_millis(ms){
        match p.relayed.recv_timeout(Duration::from_millis(20)){
            Ok(Relayed::Slot(_))=>looks+=1,
            Ok(_)=>panic!("{name}: the service handed something in where nothing is to do"),
            Err(_)=>{}}
    }
    let most=2*(ms/every+2);
    assert!((1..=most).contains(&looks),"{name}: in {ms} ms the service asked its node for the newest slot {looks} times; a service that looks every {every} ms asks {most} times at most, and once at least");
    writeln!(w.t.timing,"quiet\t{name}\t{looks}\t{ms}\t{every}").unwrap();
    // The while lasts eighteen slots at least, however slow the ledger is: a service that looks more often than a
    // slot passes has then worked turns of its own in which nothing was new, and counted them; and it has written
    // into its record that there was nothing, which it does when sixteen slots have passed without anything.
    w.wait(from+18,"a while in which nothing happens");
}
/// A delivery the service makes without being asked: this life of it looks at the ledger by itself. The test
/// waits until the service hands a transaction to its node, and `fate` says what becomes of it: it lands; or it
/// reaches the ledger so many slots late, by another way, and what the scenario wants asked in the meantime is
/// asked while it is on its way; or the process is stopped while it is on its way: the node had said it took the
/// transaction, and nothing had reached the ledger. If the test asked to be told when the service asks for the
/// pool's tree account, a stranger's leaf lands before the service sees the account. Returns what the service's
/// journal says became of the delivery, or nothing if the process was stopped. The slot the service worked at is
/// the first slot of the window its door carries.
fn own(w:&mut World,p:&mut Proc,name:&str,c:&Path,fate:Fate)->Option<String>{
    w.read_blocks();w.landed=None;let began=Instant::now();w.inside=Some(name.to_string());let mut past=false;
    let (tx,verdict)=loop{
        match p.relayed.recv_timeout(Duration::from_secs(180)).unwrap_or_else(|_|panic!("{name}: the service delivered nothing by itself within three minutes")){
            Relayed::Slot(_)=>{}
            Relayed::Tree(go)=>{let (leaf,amount)=w.at_tree.take().unwrap_or_else(||panic!("{name}: the relay held a question nobody asked it to hold"));w.outside(&leaf,amount);past=true;go.send(()).expect("the relay");}
            Relayed::Passed(_)=>panic!("{name}: the relay passed on a transaction the test had not let through"),
            Relayed::Handed(tx,checked,verdict)=>{assert!(checked,"{name}: a delivery of the service is one transaction, which its node runs once before it takes it");break (tx,verdict)}
        }
    };
    let (_,payer,_,_,ix)=unsigned(&tx).unwrap_or_else(||panic!("{name}: the service handed in something that is no transaction of this run"));
    assert!(payer==p.wallet&&ix.program_id==w.e.app&&ix.data.first()==Some(&24),"{name}: the service handed in something its wallet may not sign");
    let told=n64(&ix.data[34..42]);let door=format!("{name}.door");let indexer=p.indexer_word(w);
    if let Some(does)=w.indexer_next.take(){w.indexer_does.store(does,Ordering::SeqCst);}
    // The line of the turn is in the journal as soon as the service's node has said it took the transaction.
    fn turn_line(c:&Path,p:&mut Proc,name:&str){let (at,_,turn)=own_line(c,p,name,p.seen);p.seen=at+1;assert!(turn.split(' ').any(|x|x.starts_with("handed_in=")),"{name}: the turn the service wrote down hands nothing in: {turn}");}
    let text=match fate{
        Fate::Land=>{
            let s=w.sending(&door,&tx);let height=w.b.height();verdict.send(Verdict::Pass).expect("the relay");
            p.passed().unwrap_or_else(|why|panic!("{name}: the validator did not take the service's transaction: {why}"));
            w.sent(s,height).unwrap_or_else(|why|panic!("{name}: a delivery the service made by itself failed: {why}"));turn_line(c,p,name);if past{"land_past_a_deposit".to_string()}else{"land".to_string()}
        }
        Fate::Late(slots)=>{
            verdict.send(Verdict::Swallow).expect("the relay");turn_line(c,p,name);let from=w.now();
            for (kind,line,detail) in std::mem::take(&mut w.meanwhile){
                let between=p.knock(&line);
                let (status,body)=loop{match p.next(&between){
                    Heard::Answer(a)=>break a.unwrap_or_else(|why|panic!("{name}: the service did not answer {kind} while its delivery was on its way: {why}")),
                    Heard::Relayed(Relayed::Slot(_))=>{}
                    Heard::Relayed(_)=>panic!("{name}: the service handed in a second transaction while one was on its way")}};
                let (said,_)=p.answered(&between,status,&body);w.said(kind,&p.name,format!("{detail} during={name}").trim_start(),&said);w.asked_meanwhile.push(said);
            }
            w.wait(from+slots,"a delivery the service handed to its node reaches the ledger late");
            w.send(&door,&tx).unwrap_or_else(|why|panic!("{name}: a delivery that was only late failed: {why}"));format!("late_{slots}")
        }
        Fate::StopBefore=>{
            // The node said it took the transaction; nothing reached the ledger; the process is stopped. The
            // transaction is still a whole delivery, wherever it is.
            verdict.send(Verdict::Swallow).expect("the relay");turn_line(c,p,name);p.kill();w.lost.push((door,tx));w.inside=None;
            writeln!(w.t.timing,"turn\t{name}\t{told}\t{}\t0",began.elapsed().as_millis()).unwrap();
            w.count("own_turns");w.now();w.said("clock",name,&format!("by={} fate=stop_in_flight told={told}{indexer}",p.name),"STOPPED");return None
        }
        other=>panic!("{name}: no such fate for a delivery nobody asked for: {other:?}"),
    };
    // What the service itself says of it: the line its journal has for the end of this delivery.
    let said=loop{
        let lines=journal_of(c,p);
        if let Some((i,l))=lines.iter().enumerate().skip(p.seen).find(|(_,l)|l.starts_with("flight\t")){p.seen=i+1;break l.split('\t').nth(3).unwrap_or("").to_string()}
        assert!(began.elapsed()<Duration::from_secs(300),"{name}: the service did not write down what became of its delivery");std::thread::sleep(Duration::from_millis(20));
    };
    w.inside=None;writeln!(w.t.timing,"turn\t{name}\t{told}\t{}\t0",began.elapsed().as_millis()).unwrap();
    w.count("own_turns");w.count("by_itself");w.now();w.said("clock",name,&format!("by={} fate={text} told={told}{indexer}",p.name),&said);Some(said)
}
/// What a step of what the public is shown is, in slots, for the lives of this run that show it in steps; and the
/// digits they round it to.
const STEP:u64=96;const DIGITS:u32=3;
impl World{
    /// Waits until a step has ended: the next slot that is a multiple of the step.
    fn next_step(&mut self,step:u64,why:&str){let to=(self.now()/step+1)*step;self.wait(to,why);}
    /// Waits for the next step only if less than half of this one is left: what follows has half a step at least.
    fn early_in_a_step(&mut self,step:u64,why:&str){if self.now()%step>step/2{self.next_step(step,why);}}
}
/// The last line of a copy's record is cut off, as a stop in the middle of writing it would cut it: so many bytes
/// are missing at its end.
fn torn(w:&mut World,c:&Path,copy:&str,bytes:u64){
    let f=fs::OpenOptions::new().write(true).open(c.join("work").join(format!("service-{copy}")).join("record.bin")).expect("the record of a copy that ran");let whole=f.metadata().unwrap().len();
    f.set_len(whole-bytes).unwrap();w.said("torn",copy,&format!("bytes={bytes}"),"-");
}
/// A copy of the service is started on a record that is not this ledger's: the record of copy `of`, with one block
/// taken out of its middle, and every line after it chained anew, so that it is a record no reader can fault. The
/// copy reads it through and opens its door. The first time it looks at the ledger, it finds that the tree it read
/// is not the ledger's, says so, and stops: the question that made it look gets no answer.
fn wrong_record(w:&mut World,c:&Path,name:&str,of:&str){
    let mut lines=record_lines(&fs::read(c.join("work").join(format!("service-{of}")).join("record.bin")).unwrap());
    let blocks:Vec<usize>=lines.iter().enumerate().filter(|(_,l)|l[0]==1).map(|(i,_)|i).collect();assert!(blocks.len()>=2,"a record with blocks to take one from");
    let taken=lines.remove(blocks[blocks.len()-2]);let work=c.join("work").join(format!("service-{name}"));fs::create_dir_all(&work).unwrap();fs::write(work.join("record.bin"),record_of(&lines)).unwrap();
    w.said("forge",name,&format!("of={of} without_the_block_of_slot={}",n64(&taken[1..9])),"-");
    let mut p=spawn(w,c,name);w.read_blocks();let inside=p.knock("STATUS");
    loop{match p.next(&inside){
        Heard::Answer(a)=>{assert!(a.is_err(),"{name}: a service whose record is not this ledger's answered: {a:?}");break}
        Heard::Relayed(Relayed::Slot(_))=>{}
        Heard::Relayed(_)=>panic!("{name}: a service whose record is not this ledger's handed something in")}}
    writeln!(p.record,"< {} -",inside.n).unwrap();
    let code=p.child.0.wait().expect("the process").code();assert_eq!(code,Some(3),"{name}: it stops, and says with what");
    let said=fs::read_to_string(c.join("evidence").join(format!("service-{name}.stderr.txt"))).unwrap();assert!(said.contains("is not this ledger's; it stops"),"{name}: what it says when it stops: {said}");
    w.said("stop",name,"what=record","3");
}
/// The service is started with a master secret file that others than its owner can read. It does not take a secret
/// from such a file: it says so and ends, before it opens a door or reads anything.
fn open_master(w:&mut World,c:&Path){
    use std::os::unix::fs::PermissionsExt as _;
    let work=c.join("work/service-open");fs::create_dir_all(&work).unwrap();let master=work.join("master.txt");fs::copy(c.join("fixtures/master.txt"),&master).unwrap();fs::set_permissions(&master,fs::Permissions::from_mode(0o644)).unwrap();
    let out=Command::new(env!("CARGO_BIN_EXE_ghost-service")).arg(&master).arg(hex(&w.w[PLATFORM].address.to_bytes())).arg(c.join("tools/xark")).arg(c.join("circuit")).arg(&work).arg(LEAST_FEE.to_string())
        .arg("http://127.0.0.1:1").arg(w.first.to_string()).arg(LOOK_MS.to_string()).arg("127.0.0.1:0").arg("0").arg("1").arg("0").arg("-").arg(c.join("refund")).arg("blocks").stdin(Stdio::null()).output().expect("the service starts");
    let said=String::from_utf8_lossy(&out.stderr).to_string();fs::write(c.join("evidence/service-open.stderr.txt"),&said).unwrap();
    assert!(out.status.code()==Some(2)&&out.stdout.is_empty()&&said.contains("can be read by others than its owner (its mode is 644)"),"a master secret file others can read is not taken: {:?} {said}",out.status.code());
    assert!(fs::read_dir(&work).unwrap().count()==1,"it ended before it wrote anything");
    w.said("refused","open","what=a_master_secret_file_others_can_read","2");
}
/// (V68A) The address of a node may carry a key of whoever pays for the node. The service takes it in the open only
/// of a node on this machine, and otherwise from a file nobody but its owner can read. A file others can read is
/// not taken. An address of another machine given in the open is not taken either, and what the service says of
/// it does not repeat it.
fn open_node(w:&mut World,c:&Path){
    use std::os::unix::fs::PermissionsExt as _;
    let work=c.join("work/service-open");let at=work.join("node.txt");fs::write(&at,"http://127.0.0.1:1\n").unwrap();fs::set_permissions(&at,fs::Permissions::from_mode(0o640)).unwrap();
    let start=|node:String|Command::new(env!("CARGO_BIN_EXE_ghost-service")).arg(c.join("fixtures/master.txt")).arg(hex(&w.w[PLATFORM].address.to_bytes())).arg(c.join("tools/xark")).arg(c.join("circuit")).arg(&work).arg(LEAST_FEE.to_string())
        .arg(node).arg(w.first.to_string()).arg(LOOK_MS.to_string()).arg("127.0.0.1:0").arg("0").arg("1").arg("0").arg("-").arg(c.join("refund")).arg("names").stdin(Stdio::null()).output().expect("the service starts");
    let out=start(format!("file:{}",at.display()));let said=String::from_utf8_lossy(&out.stderr).to_string();
    assert!(out.status.code()==Some(2)&&out.stdout.is_empty()&&said.contains("can be read by others than its owner (its mode is 640)"),"a file with the address of a node that others can read is not taken: {:?} {said}",out.status.code());
    let other=start("https://node.example/?api-key=not-to-be-said".to_string());let said_other=String::from_utf8_lossy(&other.stderr).to_string();
    assert!(other.status.code()==Some(2)&&other.stdout.is_empty()&&said_other.contains("was given in the open, and it is not of this machine")&&!said_other.contains("example")&&!said_other.contains("not-to-be-said"),"an address of another machine in the open is not taken, and not said: {:?} {said_other}",other.status.code());
    fs::write(c.join("evidence/service-open-node.stderr.txt"),format!("{said}{said_other}")).unwrap();
    assert!(fs::read_dir(&work).unwrap().count()==2,"it ended both times before it wrote anything");
    w.said("refused","open","what=a_file_with_the_address_of_its_node_that_others_can_read","2");w.said("refused","open","what=an_address_of_another_machine_given_in_the_open","2");
}
/// The record of a copy as its lines: each a kind, a slot and what it holds, in the bytes it was written with.
fn record_lines(held:&[u8])->Vec<Vec<u8>>{
    let (mut at,mut chain,mut out)=(0usize,[0u8;32],Vec::new());
    while at+4<=held.len(){
        let n=u32::from_le_bytes(held[at..at+4].try_into().unwrap()) as usize;if at+36+n>held.len(){break}
        let line=&held[at+4..at+4+n];let hash=Sha256::hashv(&[&chain,line]).unwrap();if hash[..]!=held[at+4+n..at+36+n]{break}
        out.push(line.to_vec());chain=hash;at+=36+n;
    }
    assert_eq!(at,held.len(),"a record this test reads is whole");out
}
/// A record made of lines: each with its length before it and, behind it, the hash over it and the hash before.
fn record_of(lines:&[Vec<u8>])->Vec<u8>{
    let (mut chain,mut out)=([0u8;32],Vec::new());
    for l in lines{chain=Sha256::hashv(&[&chain,l]).unwrap();out.extend_from_slice(&u32::try_from(l.len()).unwrap().to_le_bytes());out.extend_from_slice(l);out.extend_from_slice(&chain);}
    out
}
/// Stops a service that is asked nothing at the moment. It has no word for going: its process is stopped.
fn quit(w:&mut World,mut p:Proc){p.kill();w.said("kill",&p.name,"","-");}
/// A question at the door of a service that ends instead of answering it. The question gets no answer, the process
/// is waited for, and the code it ended with is returned.
fn gone(w:&mut World,p:&mut Proc,line:&str)->Option<i32>{
    w.read_blocks();let inside=p.knock(line);
    let answer=loop{match p.next(&inside){Heard::Answer(a)=>break a,Heard::Relayed(Relayed::Slot(_))=>{}Heard::Relayed(_)=>panic!("the service {} handed something in where it was to end",p.name)}};
    assert!(answer.is_err(),"the service {} answered where it was to end: {answer:?}",p.name);writeln!(p.record,"< {} -",inside.n).unwrap();
    let code=p.child.0.wait().expect("the process ended").code();
    w.said("gone",&p.name,&format!("asked={} exit={}",line.split(' ').next().unwrap(),code.map_or("-".to_string(),|c|c.to_string())),"-");code
}

// ---------------------------------------------------------------------------------------------------------------
// The clients.
// ---------------------------------------------------------------------------------------------------------------
/// What a client needs beside her keys: the pool's prover, the circuit tool with the two relations, a work folder.
struct Tools{prover:ProverClient,xark:PathBuf,circuit:PathBuf,refund:PathBuf,work:PathBuf}
/// One entry of a ring deposit: it names an amount and an asset in public, and not its recipient: it carries the
/// hash of the owner with a blinding. The tag is whatever the depositor writes.
fn entry(to:&ShieldedAddress,view_tag:[u8;32],asset:DepositAsset,amount:u64,blinding:&[u8;32],ring_data_hash:[u8;32],encrypted:EncryptedRingDepositData)->RingAssetDeposit{
    RingAssetDeposit{asset,view_tag,owner_utxo_hash:owner_utxo_hash(&to.owner_hash().unwrap(),blinding).unwrap(),amount,ring_data_hash,encrypted}
}
/// An entry without a body: its recipient knows the blinding already.
fn no_body(n:u64)->EncryptedRingDepositData{let mut u=prf_bytes("deposit-ephemeral",n);u[31]&=0x7f;EncryptedRingDepositData{tx_viewing_pk:*X25519Pubkey::from_u(u).unwrap().as_bytes(),salt:[0;16],ciphertext:Vec::new()}}
fn salt16(label:&str,n:u64)->[u8;16]{prf_bytes(label,n)[16..].try_into().unwrap()}
/// Marks the body of an output slot as a note of the pool's default ring: the scheme byte the pool's own test
/// looks for, in the place of the ring's. With `fits` false the length the body states is one more than it has,
/// and the pool's test says it is no mark.
fn mark(body:&mut Option<Vec<u8>>,fits:bool){
    let b=body.as_mut().expect("an output of this run carries a body");assert!(ring_confidential_encrypted_output_body(b).is_some()&&!is_confidential_encrypted_output(b),"the body of a note of a ring");
    b[5]=CONFIDENTIAL_ENCRYPTED_SCHEME_TAG;
    if !fits{let n=u32::from_le_bytes(b[1..5].try_into().unwrap())+1;b[1..5].copy_from_slice(&n.to_le_bytes());}
    assert_eq!(is_confidential_encrypted_output(b),fits,"what the pool's own test says of the body");
}
impl World{
    /// A public wallet funds somebody's first shielded note: a plain note of the ring, hers.
    fn fund(&mut self,name:&str,to:usize,amount:u64){
        let n=self.count("deposits");let blinding=prf_bytes("funding-blinding",n);let leaf=self.tree.leaves;
        let (ix,made)={let w=&self.w[to];(deposit(&self.e,self.w[FUNDER].solana,vec![entry(&w.address,w.keys.get_sender_view_tag(0).unwrap(),DepositAsset::Sol,amount,&blinding,[0;32],no_body(n))]),note(&w.address,Some(&w.key),Mint::SOL,amount,leaf,blinding,None))};
        self.exec(name,&ix).unwrap();self.held[to].push(made.clone());self.noted(leaf,name,role_name(to).to_string(),made,"funding");self.said("fund",name,&format!("to={} amount={amount}",role_name(to)),"-");
    }
    /// The two notes a market is created for: the whole supply and one lamport, for the market's address, with
    /// blindings their creator draws.
    fn creation_notes(&self,mi:usize)->[WalletUtxo;2]{
        let k=&self.markets[mi];let key=market_key();
        [note(&k.address,Some(&key),k.mint,SUPPLY,0,prf_bytes("creation-blinding",2*mi as u64),None),note(&k.address,Some(&key),Mint::SOL,DUST,0,prf_bytes("creation-blinding",2*mi as u64+1),None)]
    }
    fn config(&self,mi:usize)->[Field;8]{config_of(&self.markets[mi],MARKETS[mi].1,field(&self.w[CREATOR].address.owner_hash().unwrap()),field(&self.w[PLATFORM].address.owner_hash().unwrap()))}
    /// The creator creates a market: its fee tier, her own shielded address as the one her share is paid to, the
    /// state anybody can open, and the two notes she is about to deposit.
    fn create(&mut self,mi:usize){
        let (label,bps,_,title,symbol,link)=MARKETS[mi];let k=self.markets[mi].clone();let [a,b]=self.creation_notes(mi);
        let ix={let creator=&self.w[CREATOR];create(&self.e,&k.solana,&creator.solana,&Pubkey::new_from_array(k.base),bps as u16,&le(field(&creator.address.owner_hash().unwrap())),&le(creation_state_hash(self.config(mi))),&[rev(&a.utxo_hash),rev(&b.utxo_hash)],title.as_bytes(),symbol.as_bytes(),link.as_bytes())};
        let name=format!("create_{label}");self.exec(&name,&ix).unwrap();self.said("create",&name,&format!("market={label}"),"-");
    }
    /// She deposits the two notes. The body of each entry is the blinding of its note, for the market's viewing
    /// key: with it the service can prove the opening, and she never holds a key of the market.
    fn supply(&mut self,mi:usize){
        let label=MARKETS[mi].0;let k=self.markets[mi].clone();let [mut a,mut b]=self.creation_notes(mi);let leaf=self.tree.leaves;a.leaf_index=leaf;b.leaf_index=leaf+1;let j=2*mi as u64;
        let ix={let creator=&self.w[CREATOR];let mint=Pubkey::new_from_array(k.base);
            let body=|n:&WalletUtxo,i:u64|deposit_body(&creator.keys,&prf_bytes("creation-context",j+i),&k.address,salt16("creation-salt",j+i),&creation_body(&n.utxo.blinding));
            deposit(&self.e,creator.solana,vec![entry(&k.address,prf_bytes("creation-tag",j),DepositAsset::Spl(DepositSplAccounts{mint,user_token:pda::associated_token_address(&creator.solana,&mint),token_program:self.e.token}),SUPPLY,&a.utxo.blinding,[0;32],body(&a,0)),
                entry(&k.address,prf_bytes("creation-tag",j+1),DepositAsset::Sol,DUST,&b.utxo.blinding,[0;32],body(&b,1))])};
        let name=format!("supply_{label}");self.exec(&name,&ix).unwrap();self.count("deposits");
        self.noted(leaf,&name,format!("market_{label}"),a,"supply");self.noted(leaf+1,&name,format!("market_{label}"),b,"lamport");self.said("supply",&name,&format!("market={label}"),"-");
    }
    fn order_text(&self,mi:usize,maker:usize,order:&Order,amount:u64,input:Option<u64>)->String{
        format!("market={} maker={} side={} limit={} expiry={} nonce={} amount={amount}{}",MARKETS[mi].0,role_name(maker),order.side,order.limit,order.expiry,order.nonce,input.map(|l|format!(" input={l}")).unwrap_or_default())
    }
    /// A public wallet's order: a deposit into an order note of the market, with a blinding its maker draws. The
    /// body, for the market's viewing key alone, holds the blinding, the terms and the address to pay.
    fn public(&mut self,name:&str,mi:usize,maker:usize,limit:u64,expiry:u64,amount:u64)->usize{
        let k=self.markets[mi].clone();let n=self.count("orders");
        let order=Order{side:SIDE_BUY,limit,expiry,nonce:prf64("order-nonce",n),pay:self.w[maker].address};let blinding=prf_bytes("public-order-blinding",n);let leaf=self.tree.leaves;let key=market_key();
        let made=note(&k.address,Some(&key),Mint::SOL,amount,leaf,blinding,Some(&order));
        let ix={let m=&self.w[maker];let body=deposit_body(&m.keys,&order.hash(),&k.address,salt16("public-order-salt",n),&order_body(&blinding,&order));
            deposit(&self.e,m.solana,vec![entry(&k.address,prf_bytes("public-order-tag",n),DepositAsset::Sol,amount,&blinding,order.hash(),body)])};
        self.exec(name,&ix).unwrap();self.count("deposits");self.count("public_orders");self.noted(leaf,name,format!("market_{}",MARKETS[mi].0),made.clone(),"order");
        let text=self.order_text(mi,maker,&order,amount,None);self.said("public",name,&text,"-");
        self.orders.push(Made{name:name.into(),market:mi,maker,way:"public",order,note:made,slot:self.slot,filled:None,refunded:None});self.orders.len()-1
    }
    /// An order from shielded notes: its maker spends one note of hers into an order note of the market and keeps
    /// the rest. One proof on the anonymous rail; a relayer signs the transaction and pays, so that nothing in it
    /// is hers in public. The order note carries the terms; the address it pays is only committed to.
    #[allow(clippy::too_many_arguments)]
    fn hidden(&mut self,t:&Tools,name:&str,mi:usize,maker:usize,side:u64,limit:u64,expiry:u64,input:&WalletUtxo,amount:u64)->usize{
        let k=self.markets[mi].clone();let n=self.count("orders");assert!(amount>=1&&amount<=input.utxo.amount);assert_eq!(input.utxo.asset,if side==SIDE_BUY{Mint::SOL}else{k.mint},"{name}: an order holds what it pays with");
        let at=self.held[maker].iter().position(|h|h.utxo_hash==input.utxo_hash).unwrap_or_else(||panic!("{name}: its maker holds the note she spends"));
        let order=Order{side,limit,expiry,nonce:prf64("order-nonce",n),pay:self.w[maker].address};let first=self.tree.leaves;let relayer=self.w[RELAYER].solana;
        let (built,d)={let m=&self.w[maker];let key=market_key();
            let mut outs=vec![Out{to:&k.address,key:Some(&key),asset:input.utxo.asset,amount,order:Some(order)}];let rest=input.utxo.amount-amount;
            if rest>0{outs.push(Out{to:&m.address,key:Some(&m.key),asset:input.utxo.asset,amount:rest,order:None});}
            let tags:Vec<[u8;32]>=(0..outs.len()).map(|j|prf_bytes("hidden-order-tag",2*n+j as u64)).collect();
            let built=ring_transaction(std::slice::from_ref(input),&relayer,&Sender{address:&m.address,viewing:&m.keys},&outs,tags,Shape::new(1,2),prf_bytes("transaction-seed",n),first);
            let d=prove_ring(&t.prover,&built.proof_inputs,&spend_proofs(std::slice::from_ref(input),&self.tree,self.history,self.nf_root),Some(m),&Keys(vec![&m.key]));(built,d)};
        assert_eq!(d.private_tx_hash,built.hash,"{name}: the prover's private transaction hash");assert!(matches!(d.circuit,CircuitId::AnonymousRingEddsa(1,2,_,_)));self.count("pool_proofs_of_clients");
        let ix=plain_door(&self.e,&relayer,vec![],&d);self.changed_copies(name,mi,maker,&ix,&d);self.exec(name,&ix).unwrap();self.held[maker].remove(at);self.count("hidden_orders");
        let made=built.opened[0].clone();self.noted(first,name,format!("market_{}",MARKETS[mi].0),made.clone(),"order");
        if let Some(rest)=built.opened.get(1){self.held[maker].push(rest.clone());self.noted(first+1,name,role_name(maker).to_string(),rest.clone(),"rest");}
        let text=self.order_text(mi,maker,&order,amount,Some(input.leaf_index));self.said("hidden",name,&text,"-");
        self.orders.push(Made{name:name.into(),market:mi,maker,way:"hidden",order,note:made,slot:self.slot,filled:None,refunded:None});self.orders.len()-1
    }
    /// What the door for a wallet's own notes lets through, and what it does not. Before two orders of this run
    /// are sent, changed copies of them are: the order's own instruction, signed and paid for by the same relayer,
    /// with one thing changed and the accounts the pool's SDK names for it added. The proof is the order's and
    /// proves nothing of a copy. Three copies move one unit of the token in the open: its withdrawal to a token
    /// account that exists, the creator's; its deposit from there, which the creator does not sign; and its
    /// withdrawal behind that of a lamport. Three mark an output for the pool's default ring: the one output of
    /// an order without a rest, and each of the two of an order with one. The program refuses these six before it
    /// asks the pool. Two it lets through, and the pool finds that their proof is none of
    /// them: a lamport that leaves in the open, to the public wallet of the order's maker, and a mark that is none.
    /// (What moves in the open is one unit and one lamport: a copy shows no amount an order hides.)
    fn changed_copies(&mut self,name:&str,mi:usize,maker:usize,ix:&Instruction,d:&TransactIxData){
        let which:&[&str]=match name{"t300_pool_sell_bob"=>&["tokens_out","tokens_in","lamports_and_tokens_out","marked","lamports_out","no_mark"],"t300_pool_buy_carol"=>&["first_marked","second_marked"],_=>return};
        let mint=Pubkey::new_from_array(MARKETS[mi].2);let (vault,bump)=pda::spl_interface_with_bump(&mint);let creator=self.w[CREATOR].solana;let theirs=pda::associated_token_address(&creator,&mint);
        let ro=|k:Pubkey|AccountMeta::new_readonly(k,false);let rw=|k:Pubkey|AccountMeta::new(k,false);
        let out=vec![ro(pda::shielded_pool_cpi_authority()),ro(mint),rw(vault),rw(theirs),ro(self.e.token)];let lamports=vec![rw(self.e.sol),rw(self.w[maker].solana)];
        for what in which{
            let mut x=d.clone();let mut more:Vec<AccountMeta>=vec![];
            let want=match *what{
                "tokens_out"=>{x.interface_transfers.push(InterfaceTransfer::SplWithdrawal{amount:1,spl_interface_bump:bump});more.extend(out.clone());TOKEN_IN_THE_OPEN}
                "tokens_in"=>{x.interface_transfers.push(InterfaceTransfer::SplDeposit{amount:1,spl_interface_bump:bump});more.extend([ro(mint),rw(vault),ro(creator),rw(theirs),ro(self.e.token)]);TOKEN_IN_THE_OPEN}
                "lamports_and_tokens_out"=>{x.interface_transfers.extend([InterfaceTransfer::SolWithdrawal{amount:1},InterfaceTransfer::SplWithdrawal{amount:1,spl_interface_bump:bump}]);more.extend(lamports.clone());more.extend(out.clone());TOKEN_IN_THE_OPEN}
                "marked"=>{mark(&mut x.outputs[0].data,true);MARKED}
                "first_marked"=>{assert_eq!(x.outputs.len(),2,"{name}: the order, and what is left of the note");mark(&mut x.outputs[0].data,true);MARKED}
                "second_marked"=>{assert_eq!(x.outputs.len(),2,"{name}: the order, and what is left of the note");mark(&mut x.outputs[1].data,true);MARKED}
                "lamports_out"=>{x.interface_transfers.push(InterfaceTransfer::SolWithdrawal{amount:1});more.extend(lamports.clone());NOT_PROVED}
                "no_mark"=>{mark(&mut x.outputs[0].data,false);NOT_PROVED}
                _=>unreachable!()};
            // The copy is the order's instruction in everything else: the door's byte, the pool's, the same accounts.
            let mut copy=ix.clone();copy.data.truncate(2);copy.data.extend_from_slice(&x.serialize().unwrap());copy.accounts.extend(more);assert_ne!(copy.data,ix.data,"{name}: a changed copy");
            let named=format!("{name}_{what}");let came=self.exec(&named,&copy);assert_eq!(came,Err(format!("Err(Custom({want}))")),"{named}: what came of it");
            self.said("changed",&named,&format!("of={name} what={what}"),&format!("refused Err(Custom({want}))"));
        }
    }
    /// The refund of an order nobody filled, good from the slot after its last. Its maker holds everything it needs:
    /// the order note she made, and the nullifier secret of a program address, which is the public constant zero.
    /// She builds the transaction and both proofs; the service is not asked. Returns the payload, the pool's
    /// accounts as the relayer who will pay names them, and what the door says in the clear: the mint, the first
    /// slot and the encrypted result.
    fn refund_parts(&mut self,t:&Tools,name:&str,o:usize)->(Vec<u8>,Vec<AccountMeta>,[u8;32],u64,Vec<u8>){
        let (mi,maker,order,spent)={let m=&self.orders[o];(m.market,m.maker,m.order,m.note.clone())};let k=self.markets[mi].clone();let relayer=self.w[RELAYER].solana;let first=self.tree.leaves;let n=self.count("refunds_built");
        let r=refund_of(&order,&spent,&k,&self.w[maker],Some(&self.w[maker].key),order.expiry+1,&relayer,prf_bytes("refund-seed",n),first);
        assert!(refund_accepted(&r.app),"{name}: the refund relation accepts a refund whose first slot is after the order's last");
        let wire=application_proof(&t.xark,&t.refund,&t.work,name,&r.app.to_json().unwrap(),"ghost-refund-verifier",REFUND_FIELDS).unwrap();assert_eq!(&wire[PROOF_BYTES..],&refund_statement(&r.app)[..],"{name}: the statement the circuit tool proved");
        let key=market_key();let d=prove_ring(&t.prover,&r.built.proof_inputs,&spend_proofs(std::slice::from_ref(&spent),&self.tree,self.history,self.nf_root),None,&Keys(vec![&key]));self.count("pool_proofs_of_clients");
        (payload(&wire[..PROOF_BYTES],&d.serialize().unwrap()),door_accounts(&self.e,&relayer,&k.solana,&d),k.base,r.not_before,wire[PROOF_BYTES+5*32..].to_vec())
    }
    /// The refund of a lapsed order as one instruction: the refund door with its payload, for a relayer to sign.
    fn refund_built(&mut self,t:&Tools,name:&str,o:usize)->Instruction{
        let (pay,pool,mint,not_before,result)=self.refund_parts(t,name,o);let relayer=self.w[RELAYER].solana;assert!(self.now()>self.orders[o].order.expiry,"{name}: an order is paid back after its last slot");
        refund_door_with(&self.e,&relayer,&mint,not_before,&result,&pay,&pool)
    }
    /// A relayer signs one transaction for it and pays.
    fn refund_sent(&mut self,name:&str,o:usize,ix:&Instruction)->Result<(),String>{
        let out=self.submit(name,std::slice::from_ref(ix));let text=format!("order={} way=door",self.orders[o].name);self.said("refund",name,&text,&out.as_ref().err().map(|e|format!("refused {e}")).unwrap_or("landed".to_string()));out
    }
    /// A maker builds the refund of an order the service has paid back already, and a relayer sends it: she does
    /// not know. Both her proofs are made as for any refund. The pool refuses the transaction: the order's note is
    /// spent.
    fn refund_second(&mut self,t:&Tools,name:&str,o:usize)->Result<u64,String>{
        let by=self.orders[o].refunded.clone().unwrap_or_else(||panic!("{name}: the order was paid back before"));
        let (pay,pool,mint,not_before,result)=self.refund_parts(t,name,o);let relayer=self.w[RELAYER].solana;
        let ix=refund_door_with(&self.e,&relayer,&mint,not_before,&result,&pay,&pool);
        let out=self.exec(&format!("{name}.door"),&ix);let text=format!("order={} after={by}",self.orders[o].name);self.said("second",name,&text,&out.as_ref().err().map(|e|format!("refused {e}")).unwrap_or("landed".to_string()));out
    }
    /// A maker is paid back: one transaction. Returns the instruction.
    fn refund(&mut self,t:&Tools,name:&str,o:usize)->Result<Instruction,String>{let ix=self.refund_built(t,name,o);self.refund_sent(name,o,&ix).map(|_|ix)}
    /// The same in the old way, as a relayer who knows only the old transactions does it: a stage for the payload,
    /// then the refund door that names the stage. Two transactions.
    fn refund_staged(&mut self,t:&Tools,name:&str,o:usize)->Result<(),String>{
        let (pay,pool,mint,not_before,result)=self.refund_parts(t,name,o);let relayer=self.w[RELAYER].solana;let slot=self.now();assert!(slot>self.orders[o].order.expiry,"{name}: an order is paid back after its last slot");
        let digest=digest_of(&pay);let mut ixs=staging(&self.e,&relayer,&pay,slot+32);ixs.push(refund_door(&self.e,&relayer,&digest,&mint,not_before,&result,&pool));
        let out=self.submit(name,&ixs);let text=format!("order={} way=stage",self.orders[o].name);self.said("refund",name,&text,&out.as_ref().err().map(|e|format!("refused {e}")).unwrap_or("landed".to_string()));out
    }
    /// A maker wants her order back before its last slot. She can build the refund: the relation asks only that
    /// its first slot comes after the order's last. The ledger does not take it before that slot.
    fn refund_early(&mut self,t:&Tools,name:&str,o:usize)->Result<u64,String>{
        let (pay,pool,mint,not_before,result)=self.refund_parts(t,name,o);let relayer=self.w[RELAYER].solana;assert!(self.now()+1000<not_before,"{name}: long before the order's last slot");
        let ix=refund_door_with(&self.e,&relayer,&mint,not_before,&result,&pay,&pool);
        let out=self.exec(&format!("{name}.door"),&ix);let text=format!("order={}",self.orders[o].name);self.said("early",name,&text,&out.as_ref().err().map(|e|format!("refused {e}")).unwrap_or("landed".to_string()));out
    }
    /// An instruction that landed is signed and sent once more, by the one who signed it before.
    fn again(&mut self,name:&str,of:&str,ix:&Instruction)->Result<u64,String>{
        let out=self.exec(&format!("{name}.door"),ix);self.said("again",name,&format!("of={of}"),&out.as_ref().err().map(|e|format!("refused {e}")).unwrap_or("landed".to_string()));out
    }
    /// What a creator's wallet checks before it signs what the service prepared: one instruction of the GHOST
    /// program and of nothing else, the door of her own market with its payload, signed by her and by nobody else.
    /// Then she signs one transaction and delivers it.
    fn deliver(&mut self,name:&str,mi:usize,ixs:&[Instruction])->Result<(),String>{
        let creator=self.w[CREATOR].solana;let market=self.markets[mi].solana;
        assert!(ixs.len()==1&&ixs[0].program_id==self.e.app&&ixs[0].accounts.iter().filter(|m|m.is_signer).map(|m|m.pubkey).collect::<Vec<_>>()==vec![creator],"{name}: one instruction of the GHOST program that she alone signs");
        assert!(ixs[0].data[0]==24&&ixs[0].accounts[0].pubkey==market,"{name}: the door of her own market, with its payload");
        let out=self.submit(name,ixs);self.said("deliver",name,&format!("market={}",MARKETS[mi].0),&out.as_ref().err().map(|e|format!("refused {e}")).unwrap_or("landed".to_string()));out
    }
    /// A stranger got hold of a door somebody else is about to deliver: an opening the service prepared for the
    /// creator, or a refund a relayer was given. He puts his own wallet where the signer's is, changes what `alter`
    /// changes, signs and sends it. It costs him a fee. `about` says whose door it is.
    fn stranger(&mut self,name:&str,about:&str,ix:&Instruction,what:&str,alter:impl FnOnce(&mut Instruction))->Result<u64,String>{
        let stranger=self.w[STRANGER].solana;let mut ix=ix.clone();let signer=ix.accounts.iter().find(|m|m.is_signer).expect("a signer").pubkey;
        let n=ix.accounts.iter_mut().filter(|m|m.pubkey==signer).map(|m|m.pubkey=stranger).count();assert_eq!(n,1,"{name}: the signer is named once, as the one who pays");
        alter(&mut ix);let out=self.exec(&format!("{name}.door"),&ix);
        self.said("stranger",name,&format!("{about} what={what}"),&out.as_ref().err().map(|e|format!("refused {e}")).unwrap_or("landed".to_string()));out
    }
    /// The creator opens a market without the service: with a pool key of her own, and both proofs made by her. The
    /// program lets her: it knows no service. The market is then hers to run. She delivers in the old way, with a
    /// stage and the door that names it: three transactions, each small enough for the old format. The program
    /// still takes them, and the service follows the tree through them.
    fn open_alone(&mut self,t:&Tools,name:&str,mi:usize){
        let k=self.markets[mi].clone();let [mut a,mut b]=self.creation_notes(mi);
        for n in [&mut a,&mut b]{n.leaf_index=self.notes.iter().find(|x|x.note.utxo_hash==n.utxo_hash).expect("her two notes are on the ledger").leaf;}
        let key=field(&prf_bytes("creator-own-pool-key",mi as u64));let creator=self.w[CREATOR].solana;let slot=self.now();let inputs=[a,b];
        let s=Secrets{salt:[f(0),field(&prf_bytes("creator-own-salt",mi as u64))],keys:[f(0),key],tags:[prf_bytes("creator-own-tag",0),prf_bytes("creator-own-tag",1),[0;32]],seed:prf_bytes("creator-own-seed",mi as u64)};
        let op=build(&open_row(MARKETS[mi].1,[slot,slot+32]),self.config(mi),&inputs,&k,&creator,&self.w[CREATOR].keys,None,&s,self.tree.leaves);assert!(accepted(&op.app),"{name}: the relation accepts her opening");
        let public=statement(&op.app);let wire=application_proof(&t.xark,&t.circuit,&t.work,name,&op.app.to_json().unwrap(),"ghost-market-verifier",FIELDS).unwrap();assert_eq!(&wire[PROOF_BYTES..],&public[..],"{name}: the statement the circuit tool proved");
        let mk=market_key();let d=prove_ring(&t.prover,&op.built.proof_inputs,&spend_proofs(&inputs,&self.tree,self.history,self.nf_root),None,&Keys(vec![&mk]));self.count("pool_proofs_of_clients");
        let pay=payload(&wire[..PROOF_BYTES],&d.serialize().unwrap());let digest=digest_of(&pay);
        let mut ixs=staging(&self.e,&creator,&pay,slot+32);ixs.push(market_door(&self.e,&k.solana,&creator,&digest,&fresh_of(&public),&door_accounts(&self.e,&creator,&k.solana,&d)));
        self.own_key[mi]=Some(key);self.submit(name,&ixs).unwrap();self.said("alone",name,&format!("market={}",MARKETS[mi].0),"landed");
    }
    /// A stranger's deposit for a market's address, with a body of his choosing for the market's viewing key and
    /// whatever he likes as the hash its ring data commits to.
    #[allow(clippy::too_many_arguments)]
    fn junk(&mut self,name:&str,mi:usize,amount:u64,ring_data_hash:[u8;32],body:&[u8],what:&'static str,said:&str){
        let k=self.markets[mi].clone();let n=self.count("deposits");let blinding:[u8;32]=body[..32].try_into().unwrap();let leaf=self.tree.leaves;
        let ix={let s=&self.w[STRANGER];deposit(&self.e,s.solana,vec![entry(&k.address,prf_bytes("stranger-tag",n),DepositAsset::Sol,amount,&blinding,ring_data_hash,deposit_body(&s.keys,&prf_bytes("stranger-context",n),&k.address,salt16("stranger-salt",n),body))])};
        self.exec(name,&ix).unwrap();let made=raw_note(&k.address,&market_key(),Mint::SOL,amount,leaf,blinding,ring_data_hash);self.noted(leaf,name,format!("market_{}",MARKETS[mi].0),made,what);
        self.said("junk",name,&format!("market={} amount={amount} what={said}",MARKETS[mi].0),"-");
    }
    /// A stranger deposits lamports into the shielded pool itself, in the default ring. No program of GHOST is
    /// asked, and the note is no note of GHOST's ring: it is a leaf of the same tree all the same, and whoever
    /// follows the tree has to count it.
    fn outside(&mut self,name:&str,amount:u64){
        let n=self.count("deposits_outside");let leaf=self.tree.leaves;
        let ix={let s=&self.w[STRANGER];Deposit{tree:self.e.tree,depositor:s.solana,deposits:vec![AssetDeposit{asset:DepositAsset::Sol,view_tag:prf_bytes("outside-tag",n),owner:s.address.owner_hash().unwrap(),amount,memo:None}]}.instruction().unwrap()};
        assert_eq!((ix.program_id,ix.data[0]),(self.e.spp,tag::DEPOSIT),"{name}: an instruction for the pool itself");
        self.exec(name,&ix).unwrap();assert_eq!(self.tree.leaves,leaf+1,"{name}: one leaf");
        // He finds his note by his owner hash, and opens it: its blinding is no secret.
        let made={let s=&self.w[STRANGER];outside_note(&s.address,&s.keys.nullifier_key,amount,leaf,deposit_blinding(&self.e.tree.to_bytes(),leaf).unwrap())};self.noted(leaf,name,"stranger".to_string(),made,"outside");
        // (If a turn of the service is under way, the line says which: this leaf lands inside it.)
        let inside=self.inside.as_ref().map(|t|format!(" inside={t}")).unwrap_or_default();self.said("outside",name,&format!("amount={amount} leaf={leaf}{inside}"),"landed");
    }
    /// A stranger sends the pool bytes that look like the pool's own record of a deposit into this tree, at the next
    /// leaf. The pool takes the instruction and does nothing with it. The pool records a change by invoking itself
    /// under the instruction that made the change; this is under nothing, and nobody who follows the tree counts it.
    fn forged(&mut self,name:&str){
        let stranger=self.w[STRANGER].solana;let leaf=self.tree.leaves;
        let event=GeneralEvent{inputs:vec![],outputs:vec![OutputUtxo{view_tag:prf_bytes("forged-tag",0),utxo_hash:prf_bytes("forged-leaf",0),data:vec![]}],messages:vec![],tx_viewing_pk:[0;33],salt:[0;16],
            first_output_leaf_index:leaf,output_tree:self.e.tree.to_bytes(),spl_transfers:vec![]};
        let ix=Instruction{program_id:self.e.spp,accounts:vec![AccountMeta::new_readonly(stranger,true)],data:encode_event_instruction(EventKind::Deposit,&event)};
        self.exec(name,&ix).unwrap();assert_eq!(self.tree.leaves,leaf,"{name}: the tree did not move");self.said("forged",name,&format!("leaf={leaf}"),"landed");
    }
    /// A transaction that was lost on its way turns up after all: whoever held it hands it to the validator. It is
    /// the service's own transaction, signed when the service made it; nobody signs anything now. It is a whole
    /// delivery: if the market has not moved and its window is not over, it lands.
    fn late(&mut self,name:&str)->Result<u64,String>{
        let at=self.lost.iter().position(|(n,_)|n==name).unwrap_or_else(||panic!("{name}: no transaction of that name was lost"));let (_,tx)=self.lost.remove(at);
        let out=self.send(name,&tx);self.said("late",name,"",&out.as_ref().err().map(|e|format!("refused {e}")).unwrap_or("landed".to_string()));out
    }
    /// A stranger sees a delivery of the service on its way, at the moment the service hands it to its node, and
    /// delivers it himself: the same instruction, with his wallet in the place of the service's, in a transaction
    /// he signs and pays for. The program knows no service: whoever pays may deliver a transition that is not an
    /// opening.
    fn copied(&mut self,name:&str,of:&str,seen:&Instruction)->Result<u64,String>{
        let (mut ix,service,stranger)=(seen.clone(),self.w[SERVICE].solana,self.w[STRANGER].solana);
        let n=ix.accounts.iter_mut().filter(|m|m.pubkey==service).map(|m|m.pubkey=stranger).count();assert_eq!(n,1,"{name}: the service is named once, as the one who pays");
        let out=self.exec(&format!("{name}.door"),&ix);self.said("copied",name,&format!("of={of}"),&out.as_ref().err().map(|e|format!("refused {e}")).unwrap_or("landed".to_string()));out
    }
    /// The note a fill paid the maker of an order.
    fn paid_by(&self,o:usize)->WalletUtxo{let by=self.orders[o].filled.as_ref().expect("the order was filled");self.notes.iter().find(|n|n.made_by==*by&&n.what=="paid").unwrap().note.clone()}
    /// The largest note of an asset somebody holds.
    fn largest(&self,who:usize,asset:Mint)->WalletUtxo{self.held[who].iter().filter(|n|n.utxo.asset==asset).max_by_key(|n|n.utxo.amount).cloned().expect("a note to spend")}
}

// ---------------------------------------------------------------------------------------------------------------
// The run.
// ---------------------------------------------------------------------------------------------------------------
fn quote(w:&mut World,p:&mut Proc,mi:usize,side:u64,amount:u64)->String{ask(w,p,"quote",&format!("QUOTE {} {side} {amount}",hex(&MARKETS[mi].2)),&format!("market={} side={side} amount={amount}",MARKETS[mi].0))}
fn register(w:&mut World,p:&mut Proc,who:usize)->String{let line=format!("REGISTER {}",hex(&w.w[who].address.to_bytes()));ask(w,p,"register",&line,&format!("who={}",role_name(who)))}
fn claim(w:&mut World,p:&mut Proc,mi:usize,who:&str)->String{ask(w,p,"claim",&format!("CLAIM {} {who}",hex(&MARKETS[mi].2)),&format!("market={} who={who}",MARKETS[mi].0))}
fn status(w:&mut World,p:&mut Proc)->String{ask(w,p,"status","STATUS","")}
fn market(w:&mut World,p:&mut Proc,mi:usize)->String{ask(w,p,"market",&format!("MARKET {}",hex(&MARKETS[mi].2)),&format!("market={}",MARKETS[mi].0))}
/// The largest payload a door takes, in a stage or with itself: the proof and the pool's transaction.
const LARGEST:usize=2048;
/// What the validator says of a transaction whose instruction the pool refused because a note it spends is spent.
const SPENT:&str="Err(Custom(7043))";
/// 99 bytes that parse as a shielded address and are none: the nullifier public key is no field element.
fn broken(a:&ShieldedAddress)->[u8;ADDRESS_BYTES]{let mut b=a.to_bytes();for x in &mut b[34..66]{*x=0xff;}assert!(ShieldedAddress::from_bytes(&b).is_ok_and(|x|!sound(&x)),"bytes that parse as an address and are none");b}
/// A shielded address with a viewing key no key exchange accepts: nothing can be encrypted to it.
fn dead_end(a:&ShieldedAddress)->ShieldedAddress{let mut b=a.to_bytes();for x in &mut b[67..]{*x=0;}let x=ShieldedAddress::from_bytes(&b).expect("bytes that parse as an address");assert!(sound(&x));x}

/// Who there is and where everything is: derived, and on no ledger.
struct Cast{wallets:Vec<Wallet>,e:Env,markets:Vec<Market>,mint_keys:Vec<Pubkey>,vaults:Vec<Pubkey>,creator_tokens:Vec<Pubkey>,auth:Pubkey}
fn cast()->Cast{
    let mut wallets:Vec<Wallet>=ROLES.iter().map(|r|wallet([r.1;32])).collect();wallets.push(wallet(service_identity(&master())));
    let e=env();let markets:Vec<Market>=MARKETS.iter().zip(NUMBERS).map(|(x,n)|market_at(&x.2,&wallets[SERVICE].address,n)).collect();
    let mint_keys:Vec<Pubkey>=MARKETS.iter().map(|x|Pubkey::new_from_array(x.2)).collect();let vaults:Vec<Pubkey>=mint_keys.iter().map(pda::spl_interface).collect();
    let creator_tokens:Vec<Pubkey>=mint_keys.iter().map(|k|pda::associated_token_address(&wallets[CREATOR].solana,k)).collect();
    Cast{wallets,e,markets,mint_keys,vaults,creator_tokens,auth:pda::shielded_pool_cpi_authority()}
}
/// The accounts the ledger starts with, beside the three programs: the shielded tree, empty, as the pool
/// initializes it; the pool's protocol config, custody and authority; the ten wallets; and the three tokens, six
/// decimals each, the whole supply minted to their creator, with the pool's vault for each, the pool's registry
/// record of each, and the pool's counter of the tokens it registered. The token accounts are
/// made by the token program itself, run here in a simulator before any ledger exists. Returns them with the root
/// of the empty nullifier tree.
fn starting_accounts(c:&Path,k:&Cast)->(Accounts,[u8;32]){
    let (e,creator,governance)=(&k.e,k.wallets[CREATOR].solana,k.wallets[GOVERNANCE].solana);let (spp,sys,tree,sol,token_pid)=(e.spp,e.sys,e.tree,e.sol,e.token);
    let token_elf=fs::read(c.join("token.so")).unwrap();let mut m=Mollusk::default();m.add_program_with_loader_and_elf(&token_pid,&LOADER_V2,&token_elf);
    let rent_sysvar=m.sysvars.rent.clone();let rent=move|n:usize|rent_sysvar.minimum_balance(n);let rent0=rent(0);
    let mut data=vec![0;tree_account_size()];let replica=Tree::new();
    let nf_root={let mut t=TreeAccount::init(&mut data,TREE_ACCOUNT_DISCRIMINATOR,STATE_HEIGHT as u8,tree.to_bytes(),0,nullifier_tree_params(),default_tree_fees()).unwrap();assert_eq!(t.utxo_tree().root(),replica.root());t.get_nullifier_tree_root(0).unwrap()};
    assert_eq!(replica.nf.root(),nf_root);
    // The pool's protocol config, as a pool whose governance decides which rings may work: ring activation is not
    // open to all, and the ring-activation authority is the synthetic governance key.
    let protocol={let mut d=vec![0u8;ProtocolConfig::SIZE];d[0]=PROTOCOL_CONFIG;for (i,x) in [[201u8;32],[202;32],[203;32],governance.to_bytes(),[204;32]].iter().enumerate(){d[1+32*i..33+32*i].copy_from_slice(x);}
        d[164..166].copy_from_slice(&1u16.to_le_bytes());let x=ProtocolConfig::from_account_bytes(&d).unwrap();assert!(!x.allows_permissionless_ring_activation()&&!x.allows_permissionless_spl_interface_creation());assert_eq!(x.ring_creation_authority.to_bytes(),governance.to_bytes());d};
    let mut a:Accounts=vec![(tree,acct(spp,data,rent(tree_account_size())+10_000_000_000)),(sol,acct(sys,vec![],rent0)),(k.auth,acct(sys,vec![],rent0)),(e.config,acct(spp,protocol,rent(ProtocolConfig::SIZE)))];
    for x in k.wallets.iter(){a.push((x.solana,acct(sys,vec![],WALLET)));}
    for i in 0..3{a.push((k.mint_keys[i],acct(token_pid,vec![0;82],rent(82))));a.push((k.vaults[i],acct(token_pid,vec![0;165],rent(165))));a.push((k.creator_tokens[i],acct(token_pid,vec![0;165],rent(165))));}
    // What the pool keeps of the tokens it registered: a record for each mint with its number, at the address the
    // pool derives for the mint, and a counter with the number the next token gets. The record is written by the
    // pool's own SDK and read back as the service reads it.
    for i in 0..3{let d=SplAssetRegistry::account_bytes(Address::new_from_array(MARKETS[i].2),NUMBERS[i]).to_vec();assert_eq!(number_in(&spp,&MARKETS[i].2,&spp,&d),Some(NUMBERS[i]));a.push((registry_of(&MARKETS[i].2),acct(spp,d,rent(SplAssetRegistry::SIZE))));}
    {let mut d=vec![0u8;SplAssetCounter::SIZE];d[0]=SPL_ASSET_COUNTER;d[8..16].copy_from_slice(&NEXT_NUMBER.to_le_bytes());a.push((pda::spl_asset_counter(),acct(spp,d,rent(SplAssetCounter::SIZE))));}
    assert!({let mut n=NUMBERS;n.sort();n==[2,3,4]}&&NEXT_NUMBER==5&&SplAssetCounter::FIRST_ASSET_ID==2&&(0..3).all(|i|NUMBERS[i]!=u64::from(MARKETS[i].2[0])),"the numbers of a pool that registered three tokens, none of them the first byte of its mint");
    assert_eq!(a.iter().map(|(x,_)|*x).collect::<HashSet<_>>().len(),a.len());
    let rw=|x|AccountMeta::new(x,false);let ro=|x|AccountMeta::new_readonly(x,false);
    let setup=|m:&Mollusk,a:&mut Accounts,ix:Instruction,label:&str|{let mut b=with(a,&ix);b.push((token_pid,create_program_account_loader_v2(&token_elf)));let r=m.process_instruction(&ix,&b);
        assert!(r.raw_result.is_ok()&&format!("{:?}",r.program_result)=="Success","{label}: {:?}",r.raw_result);for (x,v) in a.iter_mut(){if let Some(n)=r.get_account(x){*v=n.clone();}}};
    for i in 0..3{
        let tx=|accounts,data|Instruction{program_id:token_pid,accounts,data};let mut d=vec![20,6];d.extend_from_slice(creator.as_ref());d.push(0);setup(&m,&mut a,tx(vec![rw(k.mint_keys[i])],d),"initialize_mint");
        for (x,owner) in [(k.vaults[i],k.auth),(k.creator_tokens[i],creator)]{let mut d=vec![18];d.extend_from_slice(owner.as_ref());setup(&m,&mut a,tx(vec![rw(x),ro(k.mint_keys[i])],d),"initialize_token_account");}
        let mut d=vec![7];d.extend_from_slice(&SUPPLY.to_le_bytes());setup(&m,&mut a,tx(vec![rw(k.mint_keys[i]),rw(k.creator_tokens[i]),AccountMeta::new_readonly(creator,true)],d),"mint_the_supply");
    }
    for (x,v) in &a{assert!(v.lamports>=rent(v.data.len())&&!v.executable,"the account {} of the start is exempt from rent",hex(x.as_ref()));}
    (a,nf_root)
}
/// Before there is a ledger: writes what the run is given (the master secret of the test service, who there is,
/// where the markets are) and the accounts the ledger starts with, a line each: address, owner, lamports, data.
#[test]
fn genesis(){
    println!("V68A genesis");
    let c=PathBuf::from(std::env::var("GHOST_V68A_OUT").unwrap());let fx=c.join("fixtures");let g=c.join("genesis");for d in [&fx,&g]{fs::create_dir(d).unwrap();}
    let k=cast();let (a,_)=starting_accounts(&c,&k);
    fs::write(fx.join("master.txt"),format!("{}\n",hex(&master()))).unwrap();
    fs::write(fx.join("pools.txt"),k.markets.iter().enumerate().map(|(i,x)|format!("{} {} {} {} {}\n",MARKETS[i].0,MARKETS[i].1,hex(x.solana.as_ref()),hex(&x.base),x.bump)).collect::<String>()).unwrap();
    fs::write(fx.join("roles.txt"),k.wallets.iter().enumerate().map(|(i,x)|format!("{} {} {} {} {} {}\n",role_name(i),hex(x.solana.as_ref()),hex(&x.address.owner_hash().unwrap()),hex(x.address.viewing_pubkey.as_bytes()),hex(&x.address.nullifier_pubkey),hex(&x.keys.nullifier_key.secret()[..]))).collect::<String>()).unwrap();
    fs::write(fx.join("ring.txt"),format!("{} {}\n",hex(&RING),hex(&to_bytes(&ring())))).unwrap();
    fs::write(g.join("accounts.tsv"),a.iter().map(|(x,v)|format!("{}\t{}\t{}\t{}\n",hex(x.as_ref()),hex(v.owner.as_ref()),v.lamports,if v.data.is_empty(){"-".to_string()}else{hex(&v.data)})).collect::<String>()).unwrap();
    fs::write(g.join("programs.tsv"),[("pool",k.e.spp,"spp.so"),("token_program",k.e.token,"token.so"),("program",k.e.app,"sbf/ghost_atomic_cpi_gate.so")].iter().map(|(n,x,f)|format!("{n}\t{}\t{f}\n",hex(x.as_ref()))).collect::<String>()).unwrap();
    println!("GHOST V68A START WRITTEN accounts={} programs=3 wallets={} lamports={}",a.len(),k.wallets.len(),total(&a));
}

#[test]
fn signed_run(){
    println!("V68A signed_run");
    let c=PathBuf::from(std::env::var("GHOST_V68A_OUT").unwrap());let snap=c.join("snapshots");for d in [&snap,&c.join("work")]{fs::create_dir(d).unwrap();}
    let k=cast();let (start,nf_root)=starting_accounts(&c,&k);let e=k.e.clone();let (app,spp,sys,tree,sol,token_pid,auth)=(e.app,e.spp,e.sys,e.tree,e.sol,e.token,k.auth);
    let governance=k.wallets[GOVERNANCE].solana;
    let rent_sysvar=Mollusk::default().sysvars.rent.clone();let rent=move|n:usize|rent_sysvar.minimum_balance(n);let (rent0,nf_rent,ring_rent,market_rent)=(rent(0),rent(11),rent(RingConfig::SIZE),rent(P_LEN));let fee=default_tree_fees().fee_per_tree;
    // ---- the ledger: the pinned validator, started from the accounts this candidate wrote, running the three
    // program files of this candidate ----
    let mut b=Bridge::start(&std::env::var("GHOST_V68A_PYTHON").unwrap(),&c.join("bridge.py"),&std::env::var("GHOST_V68A_RPC").unwrap(),&c.join("evidence/ledger.txt"));
    let version=b.ask("VERSION");assert!(version.starts_with("4.3.2 "),"the ledger is the pinned validator: {version}");
    let sizes=[0,11,RingConfig::SIZE,P_LEN,tree_account_size(),82,165,ProtocolConfig::SIZE,ST_HEADER+LARGEST,SplAssetRegistry::SIZE,SplAssetCounter::SIZE];assert_eq!(b.rent(&sizes),sizes.iter().map(|n|rent(*n)).collect::<Vec<_>>(),"the validator's rent is the rent this run counts with");
    for (what,id,file) in [("the shielded pool",spp,"spp.so"),("the token program",token_pid,"token.so"),("the GHOST program",app,"sbf/ghost_atomic_cpi_gate.so")]{
        let p=b.accounts(&[id]).pop().unwrap();assert!(p.owner==LOADER_V3&&p.data.len()==36&&p.data[..4]==[2,0,0,0],"{what}: a program of the upgradeable loader");
        let d=b.accounts(&[Pubkey::new_from_array(p.data[4..].try_into().unwrap())]).pop().unwrap();
        assert!(d.owner==LOADER_V3&&d.data.len()>=45&&d.data[..4]==[3,0,0,0]&&d.data[45..]==fs::read(c.join(file)).unwrap()[..],"{what}: the ledger runs the file of this candidate");
        // The validator was told that nobody may replace the program: it names thirty-two zero bytes as the one who
        // may, an address no signature verifies for.
        assert!(d.data[4..12]==[0;8]&&d.data[12]==1&&d.data[13..45]==[0;32],"{what}: nobody holds a key that replaces it");
    }
    let keys:Vec<Pubkey>=start.iter().map(|(x,_)|*x).collect();
    for (x,v) in keys.iter().zip(b.accounts(&keys)){assert!(same(&v,get(&start,x)),"the ledger starts with the account {} as this candidate wrote it",hex(x.as_ref()));}
    // The ledger began from a snapshot, and the first block after a snapshot cannot be read back from the
    // validator. Nothing of this run is sent before that block is behind.
    let began_at=b.slot();while b.slot()<began_at+2{std::thread::sleep(Duration::from_millis(100));}
    let first_slot=b.slot();println!("GHOST V68A LEDGER READY validator={} first_slot={first_slot} accounts_at_the_start={}",version.split(' ').next().unwrap(),start.len());
    let roles:Vec<(String,Pubkey)>=k.wallets.iter().enumerate().map(|(i,x)|(role_name(i).to_string(),x.solana)).chain([("tree".to_string(),tree),("custody".to_string(),sol),("ring_account".to_string(),e.ring_auth)]).chain(k.markets.iter().enumerate().map(|(i,x)|(format!("market_{}",MARKETS[i].0),x.solana))).collect();
    let tokens:Vec<(String,Pubkey)>=(0..3).flat_map(|i|[(format!("creator_tokens_{}",MARKETS[i].0),k.creator_tokens[i]),(format!("vault_{}",MARKETS[i].0),k.vaults[i])]).collect();
    let mints:Vec<Mint>=std::iter::once(Mint::SOL).chain(k.markets.iter().map(|x|x.mint)).collect();let people=k.wallets.len();let (mint_keys,vaults,creator_tokens)=(k.mint_keys.clone(),k.vaults.clone(),k.creator_tokens.clone());
    // The service reads the ledger from the first slot this run could have sent anything in. Its node is the
    // validator, behind a relay of this file.
    let validator:u16=std::env::var("GHOST_V68A_RPC").unwrap().strip_prefix("http://127.0.0.1:").and_then(|p|p.parse().ok()).expect("the validator, on this machine");
    // The pool's indexer of this run: one of this file's own, which says where a nullifier is not.
    let indexer_does=Arc::new(AtomicU8::new(HONEST));let indexer=indexer(tree,nf_root,indexer_does.clone(),c.join("evidence/indexer.txt"));
    let mut w=World{b,e:e.clone(),a:start,slot:first_slot,told:None,heard:vec![],window_end:None,meanwhile:vec![],at_tree:None,asked_meanwhile:vec![],inside:None,log:vec![],feed:vec![],fed_to:first_slot,sent:vec![],lost:vec![],never:vec![],first:first_slot+1,validator,indexer,indexer_does:indexer_does.clone(),indexer_next:None,tree:Tree::new(),leaves:vec![],history:0,changed:None,nf_root,snap:snap.clone(),names:HashSet::new(),
        w:k.wallets,roles,tokens,markets:k.markets,mints,stage_order:vec![],notes:vec![],orders:vec![],held:vec![vec![];people],own_key:vec![None;3],landed:None,t:Tables::default(),events:0,counts:BTreeMap::new(),began:Instant::now(),ledger_ms:0,moves:vec![]};
    let t=Tools{prover:local_prover(),xark:c.join("tools/xark"),circuit:c.join("circuit"),refund:c.join("refund"),work:c.join("work/clients")};
    let rw=|x|AccountMeta::new(x,false);let ro=|x|AccountMeta::new_readonly(x,false);

    // ---- the program registers as a ring, and the pool's governance activates the ring ----
    let ring_bump=pda::ring_auth(&app).1;let ring_image=|active:bool|{let mut d=vec![0u8;RingConfig::SIZE];d[0]=RING_CONFIG;d[33..65].copy_from_slice(&RING);d[67]=active as u8;d[68]=ring_bump;d};
    w.exec("registration",&Instruction{program_id:app,accounts:vec![AccountMeta::new(w.w[PLATFORM].solana,true),ro(e.config),rw(e.ring_auth),ro(sys),ro(spp)],data:vec![1]}).unwrap();
    assert_eq!(get(&w.a,&e.ring_auth).data,ring_image(false));fs::write(snap.join("registration.ring.bin"),&get(&w.a,&e.ring_auth).data).unwrap();
    w.exec("activation",&Instruction{program_id:spp,accounts:vec![AccountMeta::new_readonly(governance,true),ro(e.config),rw(e.ring_auth)],data:vec![tag::SET_RING_ACTIVATION,1,0]}).unwrap();
    assert_eq!(get(&w.a,&e.ring_auth).data,ring_image(true));fs::write(snap.join("activation.ring.bin"),&get(&w.a,&e.ring_auth).data).unwrap();

    // ---- the service starts. It has read two instructions and knows one address: the platform's ----
    let mut sa=spawn(&mut w,&c,"a");
    let s=status(&mut w,&mut sa);assert_eq!((value(&s,"read"),value(&s,"markets"),value(&s,"addresses")),("2","0","1"));
    // ---- what is no question. The door answers it by itself, and the service never hears of it: a door there is
    // not; a door knocked at the wrong way; something that is no HTTP; a body that is no JSON, or no object, or
    // comes in pieces, or says it is longer than a question may be; a head longer than a head may be. Then two
    // cases in which the door answers a caller most of whose words nobody read, and who looks for the answer a
    // moment later: a body that is too long and is sent all the same, and a caller who comes when the door is full. A question that is one, with a member that makes no sense, reaches the service and is
    // answered there ----
    let head=|first:&str,more:&str|format!("{first} HTTP/1.1\r\nHost: door\r\n{more}\r\n").into_bytes();let at_once=Duration::ZERO;
    wrong(&mut w,&mut sa,"no_such_door",&head("GET /nothing",""),at_once,404,"NO-SUCH-DOOR");
    wrong(&mut w,&mut sa,"wrong_way_to_knock",&head("GET /quote",""),at_once,404,"NO-SUCH-DOOR");
    wrong(&mut w,&mut sa,"not_http",b"hello\r\n\r\n",at_once,400,"NOT-A-QUESTION");
    wrong(&mut w,&mut sa,"not_json",&[head("POST /quote","Content-Length: 8\r\n"),b"quote me".to_vec()].concat(),at_once,400,"NOT-A-QUESTION");
    wrong(&mut w,&mut sa,"not_an_object",&[head("POST /quote","Content-Length: 7\r\n"),b"[\"buy\"]".to_vec()].concat(),at_once,400,"NOT-A-QUESTION");
    wrong(&mut w,&mut sa,"body_in_pieces",&[head("POST /quote","Transfer-Encoding: chunked\r\n"),b"2\r\n{}\r\n0\r\n\r\n".to_vec()].concat(),at_once,400,"NOT-A-QUESTION");
    wrong(&mut w,&mut sa,"too_long",&head("POST /register","Content-Length: 16385\r\n"),at_once,413,"NOT-A-QUESTION");
    wrong(&mut w,&mut sa,"head_too_long",format!("GET /{}","a".repeat(8188)).as_bytes(),at_once,431,"NOT-A-QUESTION");
    // The same body that is too long, sent in full this time: the door answers when it has read the head, and nobody
    // reads the body. The caller looks for the answer a moment later, and has it.
    wrong(&mut w,&mut sa,"too_long_and_sent",&[head("POST /register","Content-Length: 16385\r\n"),vec![b'a';16385]].concat(),Duration::from_millis(50),413,"NOT-A-QUESTION");
    house_full(&mut w,&mut sa,64);
    assert_eq!(ask(&mut w,&mut sa,"quote",&format!("QUOTE {} up 1",hex(&MARKETS[T300].2)),"market=t300 side=up amount=1"),"NO-QUOTE not_a_question");
    assert!(w.told.is_none(),"what makes no sense makes the service ask its node nothing");
    // ---- three markets are created. No opening can be prepared before the creator has deposited ----
    for mi in [T300,T200,T400]{w.create(mi);}
    let (said,_,_)=opening(&mut w,&mut sa,T300);assert!(said.starts_with("NOT-READY the_two_notes_the_market_was_created_for"),"{said}");
    // ---- before the creator deposits, a stranger deposits a lamport for the address of t200 with a body like
    // hers: a blinding. The service keeps it among the notes of that address, and it changes nothing ----
    w.junk("t200_lamport_of_a_stranger",T200,DUST,[0;32],&creation_body(&prf_bytes("stranger-blinding",0)),"stray","a_lamport_whose_body_is_a_blinding");
    w.supply(T300);w.supply(T200);w.supply(T400);
    w.fund("fund_alice",ALICE,12*SOL9);w.fund("fund_carol",CAROL,2*SOL9);
    // ---- the service proves the opening of t300 and hands the creator one instruction. Before she delivers it, a
    // stranger who got hold of it tries four things with his own wallet in the place of hers: the opening as it
    // is, which only the wallet that created the market may deliver; the opening cut off after its proof; the
    // opening with a payload one byte longer than the largest; and the opening with six accounts, one fewer than
    // any market door has. Each fails on the ledger and costs him its fee. Then she delivers: one transaction she
    // signs. She has never held a key of the market. The opening of t200 is prepared too; she keeps it for later ----
    let (said,ixs,_)=opening(&mut w,&mut sa,T300);assert_eq!(said,"OPENING 1");let about=format!("market={}",MARKETS[T300].0);
    assert_eq!(w.stranger("t300_open_taken",&about,&ixs[0],"his_wallet_in_the_signer's_place",|_|{}),Err("Err(Custom(7433))".to_string()));
    assert_eq!(w.stranger("t300_open_cut",&about,&ixs[0],"cut_off_after_the_proof",|ix|ix.data.truncate(1+FRESH+PROOF_BYTES)),Err("Err(Custom(7430))".to_string()));
    assert_eq!(w.stranger("t300_open_padded",&about,&ixs[0],"a_payload_one_byte_longer_than_the_largest",|ix|ix.data.resize(1+FRESH+LARGEST+1,0)),Err("Err(Custom(7430))".to_string()));
    assert_eq!(w.stranger("t300_open_six_accounts",&about,&ixs[0],"one_account_fewer_than_a_door_has",|ix|ix.accounts.truncate(6)),Err("Err(Custom(7430))".to_string()));
    w.deliver("t300_open",T300,&ixs).unwrap();
    // A market is opened in the state anybody can name: the supply is worth 30 SOL at its price.
    let shown=market(&mut w,&mut sa,T300);assert!(shown.starts_with("MARKET slot=")&&shown.ends_with(" phase=curve valuation=30000000000"),"{shown}");
    let (said,_,_)=opening(&mut w,&mut sa,T300);assert_eq!(said,"NOT-READY the_market_is_open");
    let (said,late,asked)=opening(&mut w,&mut sa,T200);assert_eq!(said,"OPENING 1");
    assert_eq!(quote(&mut w,&mut sa,T200,SIDE_BUY,SOL9),"NO-QUOTE not_open");
    // ---- bob, a public wallet, buys with 2.5 SOL. The service finds his order in the blocks and fills it ----
    let bob_1=w.public("t300_buy_bob",T300,BOB,50_000_000,FAR,2_500_000_000);
    let said=tick(&mut w,&mut sa,"tick01",Fate::Land).unwrap();assert!(said.starts_with("delivered=fill-"),"{said}");assert_eq!(w.landed.as_ref().unwrap().order,Some(bob_1));
    // ---- alice asks for the price of 1 SOL and makes her order from a shielded note at exactly that price, good
    // for 60 slots. The service opens the note and cannot tell whom it pays, until she gives her address. It is
    // then told to work when 28 slots of her order are left: the fill's window ends where the order does, not 32
    // slots on ----
    let q=quote(&mut w,&mut sa,T300,SIDE_BUY,SOL9);let price:u64=value(&q,"price").parse().unwrap();
    let n=w.largest(ALICE,Mint::SOL);let last=w.now()+60;let alice_buy=w.hidden(&t,"t300_buy_alice",T300,ALICE,SIDE_BUY,price,last,&n,SOL9);
    assert_eq!(tick(&mut w,&mut sa,"tick02",Fate::Land).unwrap(),"idle");
    let s=status(&mut w,&mut sa);assert_eq!((value(&s,"orders"),value(&s,"unread")),("0","1"));
    assert_eq!(register(&mut w,&mut sa,ALICE),"REGISTERED orders_read=1");
    let bad=hex(&broken(&w.w[STRANGER].address));assert_eq!(ask(&mut w,&mut sa,"register",&format!("REGISTER {bad}"),"who=nobody"),"NOT-AN-ADDRESS");
    // ---- the tree is not GHOST's alone. A stranger deposits into the pool itself, in the default ring: a leaf no
    // instruction of GHOST made. Then he sends the pool bytes that look like its record of one more deposit, at
    // the next leaf: the pool does nothing with them, and the tree does not move. The service has to count the
    // first and not the second, or the proof of its next fill is a proof against a tree the ledger does not have ----
    w.outside("pool_deposit_by_a_stranger",123_456_789);w.forged("pool_record_forged");
    let s=status(&mut w,&mut sa);assert_eq!(value(&s,"leaves"),w.tree.leaves.to_string(),"the service counts the leaf the pool made and not the one a stranger claimed");
    w.wait(last-28,"alice's order has 28 slots left");let said=tick(&mut w,&mut sa,"tick03",Fate::Land).unwrap();assert!(said.starts_with("delivered=fill-"),"{said}");assert_eq!(w.landed.as_ref().unwrap().order,Some(alice_buy));
    assert!(w.told.unwrap()+32>last&&w.slot<=last,"the fill of alice's order was proven for a window that ends with the order, and landed in it");
    // ---- carol makes an order and never gives her address. A stranger deposits three orders: one names bytes that
    // are no address, and the service reads past it; one pays an address nothing can be encrypted to, which the
    // service finds out when it builds the fill, and sets the order aside instead of stopping; one is so small
    // that its fee is below the least the service works for ----
    let n=w.largest(CAROL,Mint::SOL);let last=w.now()+20;let carol_buy=w.hidden(&t,"t300_buy_carol",T300,CAROL,SIDE_BUY,100_000_000,last,&n,SOL9/2);
    let mut body=prf_bytes("stranger-blinding",1).to_vec();body.extend_from_slice(&Order{side:SIDE_BUY,limit:100_000_000,expiry:FAR,nonce:7,pay:w.w[STRANGER].address}.terms());body.extend_from_slice(&broken(&w.w[STRANGER].address));
    w.junk("t300_order_for_no_address",T300,5_000,prf_bytes("stranger-ring-data",1),&body,"stray","an_order_that_names_bytes_which_are_no_address");
    let nowhere=dead_end(&w.w[STRANGER].address);let o=Order{side:SIDE_BUY,limit:100_000_000,expiry:FAR,nonce:8,pay:nowhere};
    let mut body=prf_bytes("stranger-blinding",2).to_vec();body.extend_from_slice(&o.terms());body.extend_from_slice(&nowhere.to_bytes());
    w.junk("t300_order_for_a_dead_end",T300,SOL9,o.hash(),&body,"stray",&format!("an_order_that_pays_an_address_nothing_can_be_encrypted_to side=1 limit=100000000 expiry={FAR} nonce=8"));
    // (The small order is good for 60 slots: the service works idle turns before it lapses, and while it is good
    // the service leaves it alone. Further down the test waits for its last slot.)
    let last=w.now()+60;let dust=w.public("t300_dust_of_a_stranger",T300,STRANGER,100_000_000,last,100_000);
    let said=tick(&mut w,&mut sa,"tick04",Fate::Land).unwrap();assert!(said.starts_with("set_aside=")&&said.ends_with(" idle"),"{said}");
    let s=status(&mut w,&mut sa);assert_eq!((value(&s,"orders"),value(&s,"unread"),value(&s,"set_aside")),("2","1","1"));
    // ---- alice sells what she bought, for two percent more than the price now. Nobody fills that yet ----
    let tokens=w.paid_by(alice_buy);let q=quote(&mut w,&mut sa,T300,SIDE_SELL,tokens.utxo.amount);let p:u64=value(&q,"price").parse().unwrap();
    let alice_sell=w.hidden(&t,"t300_sell_alice",T300,ALICE,SIDE_SELL,p+p/50,FAR,&tokens,tokens.utxo.amount);
    assert_eq!(tick(&mut w,&mut sa,"tick05",Fate::Land).unwrap(),"idle");
    // ---- she would like her order back. She can build the refund, and a relayer sends it: the ledger does not
    // take a refund before the first slot after the order's last. An order cannot be taken back early ----
    assert_eq!(w.refund_early(&t,"t300_sell_alice_back",alice_sell),Err("Err(Custom(7442))".to_string()));
    // ---- bob buys with 20 SOL. A second copy of the service is running, with the same master, the same wallet and
    // a work folder of its own. Both prepare the fill of bob's order from the same state; the second copy's lands
    // first. The first copy's node runs its delivery against what the ledger has confirmed, and refuses it: the
    // market has moved on. It never reaches the ledger and costs nothing. At its next turn the first copy fills
    // alice's sale, which the new price now meets ----
    let bob_2=w.public("t300_buy_bob_more",T300,BOB,500_000_000,FAR,20*SOL9);let mut sb=spawn_as(&mut w,&c,"b",How{indexer:true,names:true,..ASKED});
    let (first,second)=race(&mut w,&mut sa,&mut sb,"tick06","tick06b");
    assert!(second.starts_with("set_aside=")&&second.contains(" delivered=fill-")&&first.starts_with("not_landed=fill-")&&first.ends_with(r#"why=refused_before_it_was_sent:_{"InstructionError":[0,{"Custom":7435}]}"#),"{first} / {second}");assert_eq!(w.orders[bob_2].filled.as_deref(),Some("tick06b.door"));
    assert_eq!(w.never.len(),1,"the first copy's delivery never reached the ledger");
    // The second copy was never given alice's or carol's address: it reads public orders, and those two not at all.
    // It met the order for the dead end as the first copy did, and set it aside too.
    let s=status(&mut w,&mut sb);assert_eq!((value(&s,"orders"),value(&s,"unread"),value(&s,"set_aside")),("2","3","1"));
    // (The second copy is not stopped here: it reads the ledger by names, and the run goes on to see it read.)
    // The tree is everybody's. While this delivery is in the hands of the service's node, a stranger deposits into
    // the pool itself: his leaf lands first. The service proved against the tree before that leaf, and its delivery
    // lands all the same: the pool knows its earlier roots, and nothing the service proved names a place in the tree.
    let said=tick_with(&mut w,&mut sa,"tick07","land_behind_a_deposit",&mut |w,_|{w.outside("pool_deposit_in_between",4_321);Fate::Land}).unwrap();
    assert!(said.starts_with("delivered=fill-"),"{said}");assert_eq!(w.landed.as_ref().unwrap().order,Some(alice_sell));
    // ---- the second copy is asked how things stand. It asks its node which transactions named the pool or the
    // GHOST program since it last looked, reads those -- the stranger's deposit and the first copy's delivery --
    // and no block, and holds its tree against the ledger's: it is the tree the first copy has from every block ----
    let one_ledger=|a:&str,b:&str|["leaves","markets","open"].iter().all(|k|value(a,k)==value(b,k));
    {let (a,b)=(status(&mut w,&mut sa),status(&mut w,&mut sb));assert!(one_ledger(&a,&b),"by blocks and by names, one ledger: {a} / {b}");}
    // ---- fee payments are made when somebody asks. The creator's share is paid to the address the market was
    // created with, which the service must have been given; a market that is not open pays nothing ----
    assert_eq!(claim(&mut w,&mut sa,T300,"creator"),"QUEUED");assert_eq!(claim(&mut w,&mut sa,T300,"creator"),"ASKED-BEFORE");assert_eq!(claim(&mut w,&mut sa,T200,"platform"),"QUEUED");
    assert_eq!(claim(&mut w,&mut sa,T300,"nobody"),"NO-SUCH-LEDGER");assert_eq!(ask(&mut w,&mut sa,"claim",&format!("CLAIM {} creator",hex(&[99;32])),"market=none who=creator"),"NO-SUCH-MARKET");
    assert_eq!(tick(&mut w,&mut sa,"tick08",Fate::Land).unwrap(),"no_address=creator not_open=platform idle");
    assert_eq!(register(&mut w,&mut sa,CREATOR),"REGISTERED orders_read=0");assert_eq!(claim(&mut w,&mut sa,T300,"creator"),"QUEUED");assert_eq!(claim(&mut w,&mut sa,T300,"platform"),"QUEUED");
    let said=tick(&mut w,&mut sa,"tick09",Fate::Land).unwrap();assert!(said.starts_with("delivered=claim-")&&said.contains("-creator-"),"{said}");let got=w.landed.clone().unwrap();assert!(got.order.is_none()&&got.paid.len()==1&&got.paid[0].0==CREATOR&&got.paid[0].2);
    // The platform's payout is lost once on its way: the service's node says it took the transaction, and nothing
    // reaches the ledger. The service hands it in again, and it lands.
    let said=tick(&mut w,&mut sa,"tick10",Fate::LoseOnce).unwrap();assert!(said.starts_with("delivered=claim-")&&said.contains("-platform-"),"{said}");let got=w.landed.clone().unwrap();assert!(got.order.is_none()&&got.paid.len()==1&&got.paid[0].0==PLATFORM&&got.paid[0].2);
    // ---- carol's order has lapsed. She is paid back by one instruction she builds herself; the service is not
    // asked. Before the relayer sends it, the stranger tries it from his own wallet in the three ways a refund
    // door refuses before it reads anything else: cut off after its proof, a payload one byte too long, and five
    // accounts where a refund door has six or more. (As it is, he could deliver it: anybody may pay for a refund,
    // and it pays its maker.) Then the relayer sends it, and once more: the door's proof still verifies, and the
    // pool refuses, because the order note is spent. A fee ledger that was just paid holds nothing ----
    let last=w.orders[carol_buy].order.expiry;w.wait(last+1,"carol's order lapses");let paid_back=w.refund_built(&t,"t300_refund_carol",carol_buy);let about=format!("order={}",w.orders[carol_buy].name);
    assert_eq!(w.stranger("t300_refund_carol_cut",&about,&paid_back,"cut_off_after_the_proof",|ix|ix.data.truncate(73+PROOF_BYTES)),Err("Err(Custom(7440))".to_string()));
    assert_eq!(w.stranger("t300_refund_carol_padded",&about,&paid_back,"a_payload_one_byte_longer_than_the_largest",|ix|ix.data.resize(73+LARGEST+1,0)),Err("Err(Custom(7440))".to_string()));
    assert_eq!(w.stranger("t300_refund_carol_five_accounts",&about,&paid_back,"one_account_fewer_than_a_door_has",|ix|ix.accounts.truncate(5)),Err("Err(Custom(7440))".to_string()));
    w.refund_sent("t300_refund_carol",carol_buy,&paid_back).unwrap();
    assert_eq!(w.again("t300_refund_carol_again","t300_refund_carol",&paid_back),Err(SPENT.to_string()));assert_eq!(claim(&mut w,&mut sa,T300,"creator"),"QUEUED");
    assert_eq!(tick(&mut w,&mut sa,"tick11",Fate::Land).unwrap(),"nothing_owed=creator idle");
    // ---- the second copy's node has not come as far as it is asked for, and says so three times. The copy asks
    // again until it has, and reads on ----
    sb.lapse.behind.store(3,Ordering::SeqCst);w.said("node","b","behind=3","-");
    {let b=status(&mut w,&mut sb);assert_eq!((sb.lapse.behind.load(Ordering::SeqCst),sb.lapse.said_behind.load(Ordering::SeqCst)),(0,3),"the node was behind three times");
        let a=status(&mut w,&mut sa);assert!(one_ledger(&a,&b),"after a node that was behind: {a} / {b}");}
    // ---- a stranger deposits into the pool, and the second copy's node leaves that transaction out of what it
    // names: a node may hold less than the ledger does. The copy reads what it is given, holds its tree against the
    // ledger's, and they differ. It cuts its record back to the last place at which they were the same, writes down
    // that every block from there is to be read, and ends with the code 4. Started again, it reads those blocks,
    // every one, before it asks for a name, and has the stranger's leaf: its tree is the ledger's ----
    w.outside("pool_deposit_a_node_leaves_out",2_468);let hidden=bs58::encode(&w.sent.last().unwrap().0[..]).into_string();
    sb.lapse.leaves_out.lock().unwrap().push(hidden);w.said("node","b","leaves_out=pool_deposit_a_node_leaves_out","-");
    let ended=gone(&mut w,&mut sb,"STATUS");assert_eq!(ended,Some(4),"a copy that was named less than the ledger holds ends with 4");assert_eq!(sb.lapse.left_out.load(Ordering::SeqCst),1,"one name was left out, once");
    let (was_behind,left_out)=(sb.lapse.said_behind.load(Ordering::SeqCst),sb.lapse.left_out.load(Ordering::SeqCst));
    let mut sb=spawn_as(&mut w,&c,"b",How{indexer:true,names:true,..ASKED});
    {let (a,b)=(status(&mut w,&mut sa),status(&mut w,&mut sb));assert!(one_ledger(&a,&b),"after every block of the gap was read: {a} / {b}");}
    // (The second copy is not stopped here either: the run goes on, and it is asked again further down.)
    // ---- the service is stopped without warning and started again. It knows what it knew: the ledger, the two
    // addresses it was given, and the payment somebody has just asked for (for a market that is not open: the next
    // turn drops it) ----
    assert_eq!(claim(&mut w,&mut sa,T200,"creator"),"QUEUED");let before=status(&mut w,&mut sa);assert_eq!(value(&before,"asked"),"1");sa.kill();w.said("kill","a","","-");
    let mut sa=spawn(&mut w,&c,"a");let after=status(&mut w,&mut sa);let known=|s:&str|s.rsplit_once(" set_aside=").unwrap().0.to_string();assert_eq!(known(&before),known(&after),"a restart loses nothing of the ledger or of what the service was told");
    assert_eq!((value(&before,"set_aside"),value(&after,"set_aside"),value(&after,"pool_proofs")),("1","0","0"),"what it set aside and what it counted it does not write down");
    // ---- bob buys with 100 SOL, more than the curve has left. The service is stopped with the delivery in its
    // hands: both proofs made, the transaction signed, nothing sent. Nothing of it is on the ledger. Started
    // again, it meets the order for the dead end once more (what it set aside it does not write down), and
    // delivers. The market graduates, and what the curve did not take goes back to bob ----
    let bob_3=w.public("t300_buy_bob_to_graduation",T300,BOB,1_000_000_000,FAR,100*SOL9);
    assert!(tick(&mut w,&mut sa,"tick12",Fate::StopBefore).is_none());
    // (It is started again in a later slot: told the same slot it would make the same delivery again, under the same name.)
    let told=w.told.unwrap();w.wait(told+1,"the service is started again in a later slot than the one it was stopped in");
    // (Before the next turn the test waits for the last slot of the stranger's small order. The turn finds an
    // order it can fill and one it could pay back: it fills. Filling comes first, however long the other waited.)
    let last=w.orders[dust].order.expiry;w.wait(last+1,"the stranger's small order lapses");
    let mut sa=spawn(&mut w,&c,"a");
    let said=tick(&mut w,&mut sa,"tick13",Fate::Land).unwrap();assert!(w.told.unwrap()>last,"the turn that fills came after the last slot of the small order");assert!(said.starts_with("set_aside=")&&said.contains(" delivered=fill-"),"{said}");let got=w.landed.clone().unwrap();
    assert!(got.order==Some(bob_3)&&got.paid.len()==2&&got.paid[1].2&&got.paid[1].1>10*SOL9,"the buy that completes the curve, and its change");assert_eq!(n64(&get(&w.a,&w.markets[T300].solana).data[P_PHASE..P_STATE]),POOL,"t300 graduated");
    let shown=market(&mut w,&mut sa,T300);assert!(value(&shown,"phase")=="pool"&&value(&shown,"valuation").parse::<u64>().unwrap()/10==42*SOL9-1,"the curve is complete: the supply is worth 420 SOL at the pool's price, less what a price rounded down leaves out: {shown}");
    // ---- bob's order for t200 arrives before the market is open. It waits ----
    let bob_t200=w.public("t200_buy_bob",T200,BOB,100_000_000,FAR,2_000_000);
    // ---- the stranger's small order was too small for the service to fill, and since its last slot nobody can
    // fill it. Now there is nothing to fill, and the service pays it back: both proofs of the refund, and the
    // refund door, signed and paid for by its own wallet. The whole note goes to the address the order names ----
    let said=tick(&mut w,&mut sa,"tick14",Fate::Land).unwrap();assert_eq!(said,format!("delivered=refund-{}-s{}",w.orders[dust].note.leaf_index,w.told.unwrap()));
    let got=w.landed.clone().unwrap();assert!(got.order==Some(dust)&&got.paid==vec![(STRANGER,100_000,true)]&&w.orders[dust].refunded.as_deref()==Some("tick14.door"),"the stranger was paid back what his order held, by the service");
    // ---- alice buys from the pool t300 now is. The delivery is lost on its way: the service's node took it, and
    // the validator never sees it. The service hands it in again every two seconds and waits, until the window of
    // the delivery has passed: after that it cannot land as it was meant. At its next turn the service delivers
    // again. In between the stranger sends a refund of his own, too late. Then the transaction that was lost
    // turns up: it is still a signed transaction with a blockhash the ledger accepts. The validator takes it into
    // a block, runs it, and it fails: its window is over. The service's wallet paid one more fee, and nothing else
    // happened ----
    let n=w.largest(ALICE,Mint::SOL);let alice_pool=w.hidden(&t,"t300_pool_buy_alice",T300,ALICE,SIDE_BUY,2_000_000_000,FAR,&n,5*SOL9);
    let said=tick(&mut w,&mut sa,"tick15",Fate::Lose).unwrap();assert!(said.starts_with("not_landed=fill-")&&said.ends_with("why=it_did_not_land_within_its_window"),"{said}");
    assert!(w.now()>w.told.unwrap()+32,"the service waited until the window of its delivery had passed");
    // (The stranger does not know that the service paid him back, and has his own refund built and sent: the
    // pool refuses it, because the note of his order is spent.)
    assert_eq!(w.refund_second(&t,"t300_refund_dust",dust),Err(SPENT.to_string()));
    let said=tick(&mut w,&mut sa,"tick16",Fate::Land).unwrap();assert!(said.starts_with("delivered=fill-"),"{said}");assert_eq!(w.landed.as_ref().unwrap().order,Some(alice_pool));
    assert_eq!(w.late("tick15.door"),Err("Err(Custom(7434))".to_string()));
    // ---- the creator delivers the opening of t200 she was given a while ago: too late, its 32 slots are over. Her
    // transaction fails on the ledger and she pays its fee. She asks again and delivers. Bob's order, which
    // waited, is filled ----
    w.wait(asked+33,"the opening of t200 that the creator kept is no longer good");assert_eq!(w.deliver("t200_open_late",T200,&late),Err("Err(Custom(7434))".to_string()));
    let (said,ixs,_)=opening(&mut w,&mut sa,T200);assert_eq!(said,"OPENING 1");
    w.deliver("t200_open",T200,&ixs).unwrap();
    let said=tick(&mut w,&mut sa,"tick17",Fate::Land).unwrap();assert!(said.starts_with("delivered=fill-"),"{said}");assert_eq!(w.landed.as_ref().unwrap().order,Some(bob_t200));
    // ---- the creator's share of that one small fee is less than the least the service works for ----
    assert_eq!(claim(&mut w,&mut sa,T200,"creator"),"QUEUED");
    assert_eq!(tick(&mut w,&mut sa,"tick18",Fate::Land).unwrap(),"too_little=creator idle");
    // ---- bob sells what his first order paid him, from the shielded note he found; right after him alice sells
    // what the pool paid her. Both orders can be filled: the older one is, and the other in the next turn. The
    // delivery of the older one does not reach the validator from the service's node; it reaches it three slots
    // later by another way, while the service waits for it. It is a whole delivery, and it lands: the service
    // sees its own transaction confirmed and says so ----
    let n=w.paid_by(bob_1);let bob_sell=w.hidden(&t,"t300_pool_sell_bob",T300,BOB,SIDE_SELL,0,FAR,&n,n.utxo.amount);
    let n=w.paid_by(alice_pool);let alice_sell_2=w.hidden(&t,"t300_pool_sell_alice",T300,ALICE,SIDE_SELL,0,FAR,&n,n.utxo.amount);
    const ONE_SOL:u64=1_000_000_000;
    // While that delivery is on its way, the service is asked how it stands and what a purchase would cost. It
    // answers both at once, from the ledger as it is: the order is still there, and the price is the old one.
    let before=quote(&mut w,&mut sa,T300,SIDE_BUY,ONE_SOL);let stood=status(&mut w,&mut sa);
    w.meanwhile=vec![("status","STATUS".to_string(),String::new()),("quote",format!("QUOTE {} {SIDE_BUY} {ONE_SOL}",hex(&MARKETS[T300].2)),format!("market={} side={SIDE_BUY} amount={ONE_SOL}",MARKETS[T300].0))];
    let said=tick(&mut w,&mut sa,"tick19",Fate::Late(3)).unwrap();assert!(said.starts_with("delivered=fill-"),"{said}");assert_eq!(w.landed.as_ref().unwrap().order,Some(bob_sell));
    let meanwhile=std::mem::take(&mut w.asked_meanwhile);assert!(meanwhile.len()==2&&value(&meanwhile[0],"orders")==value(&stood,"orders")&&value(&meanwhile[0],"leaves")==value(&stood,"leaves")&&meanwhile[1]==before,"what the service answered while its delivery was on its way: {meanwhile:?}");
    let after=quote(&mut w,&mut sa,T300,SIDE_BUY,ONE_SOL);assert!(after.starts_with("QUOTE ")&&after!=before,"a sale has landed: a purchase costs something else now ({before} / {after})");
    let stands=status(&mut w,&mut sa);assert_eq!(value(&stands,"orders").parse::<u64>().unwrap()+1,value(&stood,"orders").parse::<u64>().unwrap(),"the order that was filled is no longer in the book");
    // (V68A) The second copy, which reads by names, has not been asked since it read the blocks it had missed.
    // It reads what its node names of everything since, holds its tree against the ledger's, and stands where
    // the first copy stands.
    {let b=status(&mut w,&mut sb);assert!(one_ledger(&stands,&b),"a hundred slots on, by blocks and by names, one ledger: {stands} / {b}");}
    // ---- the creator opens t400 herself, with a pool key of her own, and in the old way: a stage, and the door
    // that names it. The program lets her; the service follows the tree through her stage, cannot open that
    // market's state, and leaves it alone: no opening, no quote, no fill, no payment. A payment that is dropped
    // does not end the turn: the service prepares the fill of alice's sale in it. A stranger sees that delivery on
    // its way and delivers it himself, from his own wallet: the program knows no service, and whoever pays may
    // deliver a fill. Alice is paid exactly what the service's delivery pays her; the stranger paid for it. The
    // service's own transaction is lost meanwhile; the service, waiting for it, sees that the market has moved on
    // and stops waiting. When its transaction arrives after all, it fails ----
    w.open_alone(&t,"t400_open_alone",T400);
    // ---- (V68A) the node of the second copy is late with a name. The first of the creator's three transactions
    // begins her stage: it makes no leaf and no market, so the tree says nothing about it. The copy's node leaves
    // its name out once. The copy reads the two transactions after it, its tree is the ledger's, and it answers.
    // The next time its node names all three: one of them is of a slot the copy has read past, and was not named
    // when it should have been. The copy cuts its record back to the last place before that slot at which its
    // tree was the ledger's, writes down that every block from there is to be read, and ends with the code 4.
    // Started again it reads those blocks, every one, and stands where the first copy stands ----
    let late=bs58::encode(&w.sent[w.sent.len()-3].0[..]).into_string();
    sb.lapse.leaves_out.lock().unwrap().push(late.clone());w.said("node","b","leaves_out=t400_open_alone.begin","-");
    {let b=status(&mut w,&mut sb);assert_eq!(value(&b,"leaves").parse::<u64>().unwrap(),w.tree.leaves,"the copy read on, past the name it was not given: {b}");}
    sb.lapse.leaves_out.lock().unwrap().retain(|n|*n!=late);w.said("node","b","names_after_all=t400_open_alone.begin","-");
    // (The copy asks for names when there is a slot it has not read: the next question comes a slot later.)
    let next=w.now()+1;w.wait(next,"the node of the second copy names, a slot later, the transaction it had left out");
    let ended_late=gone(&mut w,&mut sb,"STATUS");assert_eq!(ended_late,Some(4),"a copy whose node names a transaction late ends with 4");
    let left_out=left_out+sb.lapse.left_out.load(Ordering::SeqCst);
    let mut sb=spawn_as(&mut w,&c,"b",How{indexer:true,names:true,..ASKED});
    {let (a,b)=(status(&mut w,&mut sa),status(&mut w,&mut sb));assert!(one_ledger(&a,&b),"after a name that came late: {a} / {b}");}
    let (said,_,_)=opening(&mut w,&mut sa,T400);assert_eq!(said,"NOT-READY the_market_is_open");assert_eq!(quote(&mut w,&mut sa,T400,SIDE_BUY,SOL9),"NO-QUOTE not_open");
    let last=w.now()+40;let bob_t400=w.public("t400_buy_bob",T400,BOB,100_000_000,last,SOL9);assert_eq!(claim(&mut w,&mut sa,T400,"platform"),"QUEUED");
    let mut taken=None;
    let said=tick_with(&mut w,&mut sa,"tick20","lose_and_copied",&mut |w,seen|{w.copied("tick20_by_a_stranger","tick20.door",seen).unwrap();taken=w.landed.clone();Fate::Lose}).unwrap();
    assert!(said.starts_with("not_open=platform not_landed=fill-")&&said.ends_with("why=the_market_has_moved_on"),"{said}");
    let got=taken.unwrap();assert!(got.order==Some(alice_sell_2)&&got.paid.iter().all(|p|p.0==ALICE),"the stranger delivered the fill of alice's sale, and it paid her");
    assert_eq!(w.late("tick20.door"),Err("Err(Custom(7435))".to_string()));
    let s=status(&mut w,&mut sa);assert_eq!((value(&s,"markets"),value(&s,"open")),("3","2"));
    // ---- two orders good for two more slots. The older is a stranger's and pays the address nothing can be
    // encrypted to; the other is alice's. When the service is next told to work, the last slot of both has passed
    // and there is nothing to fill. The service finds out that the refund of the stranger's cannot be built, keeps
    // that order back for as long as it lives, and pays alice back in the same turn: an order nobody can be paid
    // for does not stand in the way of the next. An order of bob's at a price nobody sells at, good for 24 slots:
    // the service reads it while it is good, and leaves it. That one and the one for the market the service does
    // not run are paid back by their maker, the second of them in the old way: a stage, then the refund door ----
    let short=w.now()+2;let o=Order{side:SIDE_BUY,limit:100_000_000,expiry:short,nonce:9,pay:nowhere};
    let mut body=prf_bytes("stranger-blinding",3).to_vec();body.extend_from_slice(&o.terms());body.extend_from_slice(&nowhere.to_bytes());let kept=w.tree.leaves;
    w.junk("t300_short_order_for_a_dead_end",T300,SOL9/50,o.hash(),&body,"stray",&format!("an_order_that_pays_an_address_nothing_can_be_encrypted_to side=1 limit=100000000 expiry={short} nonce=9"));
    let n=w.largest(ALICE,Mint::SOL);let alice_late=w.hidden(&t,"t300_buy_alice_late",T300,ALICE,SIDE_BUY,2_000_000_000,short,&n,SOL9/2);
    let low=w.now()+24;let bob_low=w.public("t300_buy_bob_low",T300,BOB,1,low,SOL9);
    w.wait(short+1,"the two short orders lapse");
    let said=tick(&mut w,&mut sa,"tick21",Fate::Land).unwrap();assert_eq!(said,format!("kept_back={kept} delivered=refund-{}-s{}",w.orders[alice_late].note.leaf_index,w.told.unwrap()));
    assert!(w.told.unwrap()>short&&w.told.unwrap()<=low,"the turn came after the last slot of the one order and within the life of the other");
    let got=w.landed.clone().unwrap();assert!(got.order==Some(alice_late)&&got.paid==vec![(ALICE,SOL9/2,true)]&&w.orders[alice_late].refunded.as_deref()==Some("tick21.door"),"alice was paid back what her order held, by the service");
    assert_eq!(w.refund_second(&t,"t300_refund_alice",alice_late),Err(SPENT.to_string()));
    w.wait(low+1,"bob's order at a price nobody sells at lapses");w.refund(&t,"t300_refund_bob",bob_low).unwrap();
    let last=w.orders[bob_t400].order.expiry;w.wait(last+1,"bob's order for the market the service does not run lapses");w.refund_staged(&t,"t400_refund_bob",bob_t400).unwrap();
    // ---- carol makes a new order and gives her address at last. The service has not looked at the ledger for a
    // while; it looks before it answers: her old order was paid back and is not read, her new one is, and the next
    // turn fills it. Two questions the service answers with no price. The service is stopped when that delivery
    // has landed and before it hears so. Started again, it reads the ledger, finds the order filled and nothing
    // left to do ----
    let n=w.largest(CAROL,Mint::SOL);let carol_again=w.hidden(&t,"t300_pool_buy_carol",T300,CAROL,SIDE_BUY,2_000_000_000,FAR,&n,SOL9/2);
    assert_eq!(register(&mut w,&mut sa,CAROL),"REGISTERED orders_read=1");
    assert_eq!(quote(&mut w,&mut sa,T300,SIDE_BUY,100_000),"NO-QUOTE too_small");assert_eq!(quote(&mut w,&mut sa,T300,SIDE_SELL,1),"NO-QUOTE not_fillable");
    assert!(tick(&mut w,&mut sa,"tick22",Fate::StopAfter).is_none());assert_eq!(w.landed.as_ref().unwrap().order,Some(carol_again));
    let mut sa=spawn(&mut w,&c,"a");
    // (A life keeps to itself which orders it keeps back. This one finds out again, once, that the short order for
    // the dead end cannot be paid back.)
    let said=tick(&mut w,&mut sa,"tick23",Fate::Land).unwrap();assert_eq!(said,format!("kept_back={kept} idle"));let last=status(&mut w,&mut sa);assert_eq!((value(&last,"orders"),value(&last,"unread"),value(&last,"asked")),("2","0","0"));
    quit(&mut w,sa);

    // ---- the service left alone ----
    // This life is told to look at the ledger every 400 ms, and nobody asks it to work. It finds its record and
    // reads no block again. It shows the public each market as it stood when the last step ended, rounded to
    // three digits, and it is given the indexer of this run.
    let alone=How{every:400,step:STEP,digits:DIGITS,indexer:true,..ASKED};
    let mut sa=spawn_as(&mut w,&c,"a",alone);
    // Its first look at the ledger, which nobody asked for: it reads nothing new, and it writes the turn down all
    // the same, because it did something: it found out that the short order for the dead end cannot be paid back.
    assert_eq!(own_idle(&mut w,&mut sa,"free00",&c),format!("kept_back={kept} idle"));
    quiet(&mut w,&mut sa,"quiet00",2_000,400);
    // What the public is shown: a market on its curve, one that is a pool, one the service does not run, and none.
    let curve=market(&mut w,&mut sa,T200);assert!(curve.starts_with("MARKET ")&&value(&curve,"phase")=="curve","{curve}");
    let pool=market(&mut w,&mut sa,T300);assert!(pool.starts_with("MARKET ")&&value(&pool,"phase")=="pool","{pool}");
    assert_eq!(market(&mut w,&mut sa,T400),"NO-MARKET not_open");assert_eq!(ask(&mut w,&mut sa,"market",&format!("MARKET {}",hex(&[99;32])),"market=none"),"NO-MARKET no_such_market");
    let digits=|s:&str|value(s,"valuation").trim_end_matches('0').len();assert!(digits(&curve)<=3&&digits(&pool)<=3,"what is shown is rounded to three digits: {curve} / {pool}");
    // A quote on the pool is made from what is shown, too: from the state of the pool that has the rounded valuation.
    let (buys,sells)=(quote(&mut w,&mut sa,T300,SIDE_BUY,SOL9),quote(&mut w,&mut sa,T300,SIDE_SELL,1_000_000_000_000));assert!(buys.starts_with("QUOTE ")&&sells.starts_with("QUOTE "),"quotes on a pool that is shown in steps: {buys} / {sells}");
    // Bob buys with 2 SOL, and nobody asks the service to work. It fills the order. Its delivery reaches the ledger
    // three slots late, by another way, and while it is on its way the service is asked how it stands, what the
    // market is worth, and to pay the creator's fee ledger. When the delivery has landed the service pays that
    // ledger, unasked. This time the indexer says something the ledger does not bear out: the service does not
    // believe it, and proves from the first tree of spent notes, which is still the ledger's.
    w.early_in_a_step(STEP,"what follows fits into one step of what the public is shown");let before=market(&mut w,&mut sa,T200);let asked=quote(&mut w,&mut sa,T200,SIDE_BUY,SOL9);
    let bob_alone=w.public("t200_buy_bob_alone",T200,BOB,100_000_000,FAR,2*SOL9);
    w.meanwhile=vec![("status","STATUS".to_string(),String::new()),("market",format!("MARKET {}",hex(&MARKETS[T200].2)),format!("market={}",MARKETS[T200].0)),("claim",format!("CLAIM {} creator",hex(&MARKETS[T200].2)),format!("market={} who=creator",MARKETS[T200].0))];
    w.indexer_next=Some(LIES);
    let said=own(&mut w,&mut sa,"free01",&c,Fate::Late(3)).unwrap();assert!(said.split(' ').any(|x|x.starts_with("delivered=fill-"))&&!said.contains("indexer="),"{said}");assert_eq!(w.landed.as_ref().unwrap().order,Some(bob_alone));
    let meanwhile=std::mem::take(&mut w.asked_meanwhile);assert!(meanwhile.len()==3&&meanwhile[1]==before&&meanwhile[2]=="QUEUED","what the service answered while its delivery was on its way: {meanwhile:?}");
    // That payment, too, is three slots on its way, and the service is asked what the market is worth and what a
    // purchase would cost. The fill has landed, and the public is shown the market as before: the step has not
    // ended. A quote is made from what is shown, so it has not moved either. When the step ends, both have.
    w.indexer_next=Some(SILENT);
    w.meanwhile=vec![("market",format!("MARKET {}",hex(&MARKETS[T200].2)),format!("market={}",MARKETS[T200].0)),("quote",format!("QUOTE {} {SIDE_BUY} {SOL9}",hex(&MARKETS[T200].2)),format!("market={} side={SIDE_BUY} amount={SOL9}",MARKETS[T200].0))];
    let said=own(&mut w,&mut sa,"free02",&c,Fate::Late(3)).unwrap();assert!(said.starts_with("indexer=said_what_the_ledger_does_not_bear_out delivered=claim-")&&said.contains("-creator-"),"{said}");
    let meanwhile=std::mem::take(&mut w.asked_meanwhile);
    assert!(meanwhile.len()==2&&meanwhile[0]==before&&meanwhile[1]==asked,"a fill has landed and the step has not ended: the public is shown the market as before (if not, this machine took more than half a step, 19 seconds, for one delivery): {meanwhile:?}");
    w.next_step(STEP,"a step of what the public is shown ends");
    let now_shown=market(&mut w,&mut sa,T200);assert!(value(&now_shown,"valuation").parse::<u64>().unwrap()>value(&before,"valuation").parse::<u64>().unwrap(),"the step has ended: {before} / {now_shown}");assert_ne!(quote(&mut w,&mut sa,T200,SIDE_BUY,SOL9),asked);
    // Bob buys again. The service decides and makes its application proof; before it sees the pool's tree account
    // a stranger's leaf lands in the tree. The service proves against the tree it read, and names the place its
    // root has among the roots the ledger keeps: one before the newest. The indexer says nothing at all this time.
    sa.hold.store(true,Ordering::SeqCst);w.at_tree=Some(("pool_deposit_before_the_proof".to_string(),7_777));
    let bob_past=w.public("t200_buy_bob_past",T200,BOB,100_000_000,FAR,SOL9);
    w.indexer_next=Some(HONEST);
    let said=own(&mut w,&mut sa,"free03",&c,Fate::Land).unwrap();assert!(said.starts_with("indexer=did_not_answer delivered=fill-"),"{said}");assert_eq!(w.landed.as_ref().unwrap().order,Some(bob_past));assert!(w.at_tree.is_none(),"the stranger's leaf landed before the service saw the tree");
    // Bob buys once more, and the service is stopped while its delivery is on its way: its node had said it took
    // the transaction, and nothing had reached the ledger. The transaction turns up afterwards and lands: it is a
    // whole delivery. The last line of the service's record is cut off, as a stop in the middle of writing would
    // cut it. Started again, the service drops what is no whole line, reads those blocks again, finds bob's order
    // filled, and has nothing to do. Somebody asks it for a turn all the same, and it works one.
    let bob_cut=w.public("t200_buy_bob_cut",T200,BOB,100_000_000,FAR,SOL9/2);
    assert!(own(&mut w,&mut sa,"free04",&c,Fate::StopBefore).is_none());
    w.late("free04.door").unwrap();assert_eq!(w.landed.as_ref().unwrap().order,Some(bob_cut));
    torn(&mut w,&c,"a",7);
    let mut sa=spawn_as(&mut w,&c,"a",alone);
    assert_eq!(own_idle(&mut w,&mut sa,"free05",&c),format!("kept_back={kept} idle"));
    assert_eq!(tick(&mut w,&mut sa,"tick24",Fate::Land).unwrap(),"idle");
    let left=status(&mut w,&mut sa);assert_eq!((value(&left,"orders"),value(&left,"unread"),value(&left,"asked")),("2","0","0"));
    // (V68A) The second copy has not been asked for some hundred and fifty slots. It reads by names what the first
    // read block by block, and stands where the first stands. Of the names it was given, those of more than a
    // hundred slots ago leave what it keeps: the next time, it asks its node for nothing older than the newest
    // of them.
    {let b=status(&mut w,&mut sb);assert!(one_ledger(&left,&b),"at the end, by blocks and by names, one ledger: {left} / {b}");}
    quit(&mut w,sa);
    // ---- a record that is not this ledger's, and a secret that is none ----
    wrong_record(&mut w,&c,"x","a");
    open_master(&mut w,&c);
    open_node(&mut w,&c);
    // ---- a copy that begins with the tree as the ledger holds it ----
    // A ledger with a history cannot be read from its first slot. This copy has no record, and is told to begin
    // with the pool's tree as it stands now: how many leaves it has, its root, and what the pool itself keeps to go
    // on from. Nothing from before concerns it: it knows no market of this run and no order. A stranger deposits
    // into the pool once more, and the copy follows the tree from where it began. Stopped and started again, it
    // finds its record; the first time it looks at the ledger, the tree it holds is held against the ledger's, leaf
    // count and root: it is the same tree, or the copy would stop.
    // (V68A) And it reads by names, as a service on a ledger with a history has to, and is given the address of
    // its node in a file nobody else can read: the three together are how the service would be started on a
    // ledger that others write to, with a node that is paid for.
    let from_now=How{now:true,names:true,file:true,..ASKED};
    let mut sc=spawn_as(&mut w,&c,"c",from_now);
    let s=status(&mut w,&mut sc);assert_eq!((value(&s,"read"),value(&s,"leaves").parse::<u64>().unwrap(),value(&s,"markets"),value(&s,"orders")),("0",w.tree.leaves,"0","0"));
    assert_eq!(market(&mut w,&mut sc,T300),"NO-MARKET no_such_market");assert_eq!(quote(&mut w,&mut sc,T300,SIDE_BUY,SOL9),"NO-QUOTE not_open");assert_eq!(claim(&mut w,&mut sc,T300,"platform"),"NO-SUCH-MARKET");
    w.outside("pool_deposit_after_all",9_999);
    let s=status(&mut w,&mut sc);assert_eq!((value(&s,"read"),value(&s,"leaves").parse::<u64>().unwrap()),("1",w.tree.leaves));
    // (V68A) And the copy that reads by names follows it too: its node is asked for what is newer than a name
    // the copy gives it, and names the stranger's deposit and little else.
    {let b=status(&mut w,&mut sb);assert_eq!(value(&b,"leaves").parse::<u64>().unwrap(),w.tree.leaves,"the copy by names has the last leaf: {b}");}
    quit(&mut w,sb);
    println!("GHOST V68A A COPY OF THE SERVICE READ THE LEDGER BY NAMES its_node_was_behind={was_behind} answers_a_name_short={left_out} names_given_late=1 went_back_and_ended_with_4={} one_ledger_with_the_copy_by_blocks=6",[ended,ended_late].iter().filter(|e|**e==Some(4)).count());
    quit(&mut w,sc);
    let mut sc=spawn_as(&mut w,&c,"c",from_now);
    let again=status(&mut w,&mut sc);assert_eq!(again,s,"started again, it stands where it stood: it read its record, and its tree is the ledger's");
    assert_eq!(tick(&mut w,&mut sc,"tick25",Fate::Land).unwrap(),"idle");
    quit(&mut w,sc);

    // ---- what is left ----
    // Every order was filled or paid back, and none both; every leaf of the tree was opened by somebody of this run;
    // no stage is left on the ledger; nothing that was lost is still waiting.
    let filled=w.orders.iter().filter(|o|o.filled.is_some()).count();let back=w.orders.iter().filter(|o|o.refunded.is_some()).count();
    assert!(w.orders.iter().all(|o|o.filled.is_some()!=o.refunded.is_some())&&(w.orders.len(),filled,back)==(18,13,5),"eighteen orders: thirteen filled, five paid back");
    w.notes.sort_by_key(|n|n.leaf);assert!(w.notes.len() as u64==w.tree.leaves&&w.notes.iter().enumerate().all(|(i,n)|n.leaf==i as u64),"every leaf was opened");
    for s in &w.stage_order{assert!(same(&peek(&w.a,s),&Account::default()),"no stage is left behind");}
    assert!(w.lost.is_empty(),"every transaction that was lost turned up");
    // The validator's blocks hold what this run saw succeed, and no account this run watched changed behind its
    // back. Then the run waits until the validator has made its last block final, and asks once more what became
    // of every transaction it sent: each is in the final ledger, in the slot and with the outcome recorded here.
    w.read_blocks();w.audit();
    let last_slot=w.sent.last().unwrap().1;let (slots,ms)=(w.now()-first_slot,w.began.elapsed().as_millis());writeln!(w.t.timing,"run\tall\t{slots}\t{ms}\t{}",w.ledger_ms).unwrap();println!("GHOST V68A WAITING for the ledger to make slot {last_slot} final");
    // And of what the service's node refused: the final ledger does not know it.
    let q=format!("FINAL {last_slot} {}",w.sent.iter().map(|x|hex(&x.0)).chain(w.never.iter().map(|x|hex(x))).collect::<Vec<_>>().join(" "));let first=w.b.ask(&q);
    let mut finals:Vec<String>=std::iter::once(first).chain((1..w.sent.len()+w.never.len()).map(|_|w.b.line())).collect();let unknown=finals.split_off(w.sent.len());
    for (x,got) in w.sent.iter().zip(&finals){assert_eq!(*got,format!("{} {}",x.1,if x.2{"OK"}else{"ERR"}),"a transaction of this run is not in the final ledger as it was confirmed");}
    assert!(unknown.iter().all(|x|x=="NONE"),"a transaction the service's node refused is on the ledger");
    // ---- what a wallet finds of this run with the pool's SDK ----
    // An output of this ring does not name its recipient: where the pool's own encoding carries the recipient's
    // viewing key in the clear, this ring writes the transaction's key (src/core.rs, encode_slot), and the pool's
    // SDK passes over an output that does not carry a key of the wallet it reads for. So a wallet that knows this
    // ring tries each output: it writes its own viewing key where the ring left the recipient out. From there
    // everything is the pool's SDK, with the pool's registry as the ledger holds it, asked for now: it decrypts
    // the output with the wallet's key, resolves the number the note names through the registry, builds the note
    // again, keeps it if its commitment is the one the ledger holds, and derives its nullifier. What it finds for
    // a wallet is exactly what this file says a transaction of the ring paid that wallet -- what a door paid her,
    // what a door paid her back, and what was left of a note she made an order of --, each with its mint, its
    // number, its amount and its nullifier; and what it finds unspent is what this file still holds for her. A
    // note under a number the registry does not hold would be left out, and is counted: there is none.
    let registry={let keys:Vec<Pubkey>=MARKETS.iter().map(|x|registry_of(&x.2)).collect();let held=w.b.accounts(&keys);
        AssetRegistry::new(MARKETS.iter().zip(&held).zip(NUMBERS).map(|((x,a),n)|{assert_eq!(number_in(&spp,&x.2,&a.owner,&a.data),Some(n),"the ledger holds the pool's record of the mint of {}",x.0);(n,Address::new_from_array(x.2))})).unwrap()};
    let of_the_ring:HashSet<u64>=w.moves.iter().flat_map(|(_,_,first,x)|(0..x.outputs.len() as u64).map(move|j|first+j)).collect();
    let ring_read:Vec<ShieldedTransaction>=w.moves.iter().map(|(slot,signature,first,x)|ShieldedTransaction{slot:*slot,tx_signature:(*signature).into(),event_index:None,tx_viewing_pk:X25519Pubkey::from_bytes(x.tx_viewing_pk).ok(),salt:Some(x.salt),
        output_slots:x.outputs.iter().enumerate().map(|(j,o)|OutputSlot{view_tag:match &o.owner_tag{OwnerTag::Inline(t)=>*t,OwnerTag::Account(_)=>[0;32]},output_context:OutputContext{hash:o.utxo_hash,tree_id:0,leaf_index:first+j as u64},payload:o.data.clone().unwrap_or_default()}).collect(),
        messages:vec![],nullifiers:x.inputs.iter().map(|n|n.nullifier_hash).collect(),proofless:false,ring_config:None,ring_program_id:Some(Address::new_from_array(RING))}).collect();
    let mut scan_rows=String::new();let (mut found_notes,mut found_unspent)=(0,0);let mut noise=0usize;
    for i in 0..w.w.len(){
        let who=role_name(i);let own=w.w[i].address.viewing_pubkey;
        let tried:Vec<ShieldedTransaction>=ring_read.iter().cloned().map(|mut t|{for s in &mut t.output_slots{if s.payload.len()>=BODY_KEY.end&&s.payload[0]==1{s.payload[BODY_KEY].copy_from_slice(own.as_bytes());}}t}).collect();
        // (Left as the ring wrote them, the pool's SDK finds no note in them for anybody: no output carries a key of hers.)
        assert!(decrypt(&w.w[i].keys,&ring_read,&registry).is_ok_and(|x|x.utxos.is_empty()),"{who}: the pool's SDK passes over the outputs of this ring as they stand");
        let seen=decrypt(&w.w[i].keys,&tried,&registry).unwrap_or_else(|e|panic!("{who}: the pool's SDK cannot read the run: {e:?}"));
        // An output that is not hers opens under her key into bytes that mean nothing, and the SDK holds them
        // against nothing before it reads them as a note. Once in many thousand tries such bytes have the shape
        // of a note, of a number no registry holds: the SDK counts the number and leaves the output out, as it
        // says it does. So what is held here is that no output which IS hers names such a number: her key is
        // written into her own outputs alone, and those are read once more. (A run of 10 December met one.)
        assert!(seen.unknown_mints.is_empty(),"{who}: an output names a mint the pool's registry does not hold: {:?}",seen.unknown_mints);
        let own_leaves:HashSet<u64>=w.notes.iter().filter(|n|n.owner==who).map(|n|n.leaf).collect();
        let her_own:Vec<ShieldedTransaction>=ring_read.iter().cloned().map(|mut t|{for s in &mut t.output_slots{if own_leaves.contains(&s.output_context.leaf_index)&&s.payload.len()>=BODY_KEY.end&&s.payload[0]==1{s.payload[BODY_KEY].copy_from_slice(own.as_bytes());}}t}).collect();
        let hers_read=decrypt(&w.w[i].keys,&her_own,&registry).unwrap_or_else(|e|panic!("{who}: the pool's SDK cannot read her own outputs: {e:?}"));
        assert!(hers_read.unknown_asset_ids.is_empty()&&hers_read.unknown_mints.is_empty(),"{who}: a note of hers names a number the pool's registry does not hold: {:?}",hers_read.unknown_asset_ids);
        noise+=seen.unknown_asset_ids.len();
        let owned=verify_owned(&w.w[i].keys,&seen).unwrap_or_else(|e|panic!("{who}: the pool's SDK cannot verify what it read: {e:?}"));
        let mut hers:Vec<&Noted>=w.notes.iter().filter(|n|n.owner==who&&of_the_ring.contains(&n.leaf)).collect();hers.sort_by_key(|n|n.leaf);
        let mut got:Vec<&WalletUtxo>=owned.utxos.iter().collect();got.sort_by_key(|u|u.leaf_index);
        assert_eq!(got.iter().map(|u|u.leaf_index).collect::<Vec<_>>(),hers.iter().map(|n|n.leaf).collect::<Vec<_>>(),"{who}: the leaves at which the pool's SDK finds a note of hers, and the leaves at which this file says she was paid");
        for (g,n) in got.iter().zip(&hers){
            assert!(g.utxo_hash==n.note.utxo_hash&&g.utxo==n.note.utxo&&g.nullifier==n.note.nullifier,"{who}: the note at leaf {} as the pool's SDK reads it is the note this file says she was paid",n.leaf);
            let unspent=!owned.spent.contains(&g.nullifier);assert_eq!(unspent,w.held[i].iter().any(|h|h.utxo_hash==g.utxo_hash),"{who}: the note at leaf {} is unspent for the pool's SDK exactly if this file still holds it for her",n.leaf);
            writeln!(scan_rows,"{who}\t{}\t{}\t{}\t{}\t{}\t{}",n.leaf,w.asset_name(&g.utxo.asset),g.utxo.asset.asset_id,g.utxo.amount,hex(&g.utxo_hash),u8::from(unspent)).unwrap();found_notes+=1;found_unspent+=usize::from(unspent);
        }
    }
    assert!(found_notes>=20&&scan_rows.lines().any(|l|l.split('\t').nth(3)!=Some("1")),"wallets of this run were paid, and some of them in a token");
    if noise>0{println!("GHOST V68A (of the outputs that were no note of the wallet that tried them, {noise} opened into bytes with the shape of a note of a number no registry holds; the SDK left each out)");}
    println!("GHOST V68A EVERY WALLET READ THE RING WITH THE SDK OF THE POOL AND THE REGISTRY OF THE LEDGER, ITS OWN VIEWING KEY TRIED ON EVERY OUTPUT transactions={} wallets={} notes={found_notes} unspent={found_unspent} numbers={},{},{}",ring_read.len(),w.w.len(),NUMBERS[T300],NUMBERS[T200],NUMBERS[T400]);
    let mut note_rows=String::new();
    for n in &w.notes{let u=&n.note;writeln!(note_rows,"{}\t{}\t{}\t{}\t{}\t{}\t{}\t{}\t{}\t{}",n.leaf,n.made_by,n.owner,w.asset_name(&u.utxo.asset),u.utxo.amount,hex(&u.utxo.blinding),u.ring_data_hash.map(|h|hex(&h)).unwrap_or("-".to_string()),hex(&u.utxo_hash),hex(&u.nullifier),n.what).unwrap();}
    for (i,x) in w.markets.iter().enumerate(){fs::write(snap.join(format!("final-{}.market.bin",MARKETS[i].0)),&get(&w.a,&x.solana).data).unwrap();}
    fs::write(snap.join("final.tree.bin"),&get(&w.a,&tree).data).unwrap();
    for (name,rows) in [("instructions.tsv",&w.t.ix),("accounts.tsv",&w.t.accounts),("lamports.tsv",&w.t.lamports),("tokens.tsv",&w.t.tokens),("records.tsv",&w.t.records),("leaves.tsv",&w.t.leaves),("refusals.tsv",&w.t.refused),("unsent.tsv",&w.t.unsent),("script.tsv",&w.t.script),("notes.tsv",&note_rows),("timing.tsv",&w.t.timing),("wallet-scan.tsv",&scan_rows)]{fs::write(snap.join(name),rows).unwrap();}
    let mut address_rows=String::new();
    for (name,key) in [("program",app),("pool",spp),("tree",tree),("custody",sol),("protocol_config",e.config),("ring_account",e.ring_auth),("token_program",token_pid),("pool_authority",auth),("token_counter",pda::spl_asset_counter())]{writeln!(address_rows,"{name}\t{}",hex(key.as_ref())).unwrap();}
    for i in 0..3{for (what,key) in [("market",w.markets[i].solana),("mint",mint_keys[i]),("vault",vaults[i]),("creator_tokens",creator_tokens[i]),("registry",registry_of(&MARKETS[i].2))]{writeln!(address_rows,"{what}_{}\t{}",MARKETS[i].0,hex(key.as_ref())).unwrap();}}
    for (name,v) in [("rent_nullifier_record",nf_rent),("rent_ring_account",ring_rent),("rent_market",market_rent),("rent_empty",rent0),("tree_fee",fee),("wallet_start",WALLET),("ring_bump",u64::from(ring_bump)),("expiry",EXPIRY),("least_fee",LEAST_FEE),
        ("unit_price",PRICE),("first_slot",first_slot),("last_slot",last_slot),("far",FAR),("loaded",u64::from(LOADED)),("largest_payload",LARGEST as u64),("number_t300",NUMBERS[T300]),("number_t200",NUMBERS[T200]),("number_t400",NUMBERS[T400]),("next_number",NEXT_NUMBER)]{writeln!(address_rows,"{name}\t{v}").unwrap();}
    fs::write(snap.join("addresses.tsv"),address_rows).unwrap();
    let kind=|k:u8|w.log.iter().filter(|(_,ix)|ix.program_id==app&&ix.data[0]==k).count();let refused=w.t.refused.lines().count();let seconds=w.began.elapsed().as_secs();
    let largest=w.t.ix.lines().chain(w.t.refused.lines()).map(|l|l.split('\t').rev().nth(1).unwrap().parse::<usize>().unwrap()).max().unwrap();
    w.b.quit();
    let by_service:Vec<&Made>=w.orders.iter().filter(|o|o.refunded.as_deref().is_some_and(|n|n.starts_with("tick"))).collect();
    // What the service said of the orders it kept back: which, and how many of its lives found that out.
    let kept_said:Vec<String>=w.t.script.lines().filter(|l|matches!(l.split('\t').nth(2),Some("tick")|Some("clock"))).flat_map(|l|l.split('\t').nth(5).unwrap_or("").split(' ').filter(|x|x.starts_with("kept_back=")).map(str::to_string).collect::<Vec<_>>()).collect();
    let kept_orders:std::collections::BTreeSet<&String>=kept_said.iter().collect();assert!(kept_orders.len()==1&&kept_said[0]==format!("kept_back={kept}"),"one order was kept back: the short one for the dead end");
    println!("GHOST V68A THE SERVICE PAID BACK BY ITSELF THE ORDERS WHOSE LAST SLOT HAD PASSED, AND KEPT BACK THE ONE NOBODY CAN BE PAID FOR paid_back_by_the_service={} of_them_made_of_shielded_notes={} kept_back={} lives_that_found_that_out={} paid_back_by_their_makers={} refunds_of_makers_that_came_second={}",
        by_service.len(),by_service.iter().filter(|o|o.way=="hidden").count(),kept_orders.len(),kept_said.len(),back-by_service.len(),w.t.script.lines().filter(|l|l.split('\t').nth(2)==Some("second")).count());
    let changed:Vec<String>=w.t.script.lines().filter(|l|l.split('\t').nth(2)==Some("changed")).map(|l|l.split('\t').nth(5).unwrap_or("").to_string()).collect();let came=|code:u32|changed.iter().filter(|a|**a==format!("refused Err(Custom({code}))")).count();
    println!("GHOST V68A THE DOOR FOR A WALLET'S OWN NOTES LET NO TOKEN OUT changed_copies={} refused_for_a_token_in_the_open={} refused_for_an_output_marked_for_the_default_ring={} let_through_and_refused_by_the_pool={} orders_made_of_notes_that_went_through_as_they_were={}",changed.len(),came(TOKEN_IN_THE_OPEN),came(MARKED),came(NOT_PROVED),w.counts["hidden_orders"]);
    println!("GHOST V68A THE SUITE RAN markets=3 run_by_the_service=2 run_by_their_creator=1 service_starts={} turns={} turns_nobody_asked_for={} deliveries_nobody_asked_for={} orders={} filled={filled} paid_back={back} doors_with_their_payload={} refund_doors_with_their_payload={} doors_with_a_stage={} refund_doors_with_a_stage={} deposits={} deposits_at_the_pool_itself={} pool_proofs_of_the_clients={} failed_on_the_ledger={refused} refused_before_it_was_sent={} leaves={} history={} instructions={} transactions={} final={} largest_transaction={largest} first_slot={first_slot} last_slot={last_slot}",
        w.counts["service_starts"],w.counts["ticks"],w.counts["own_turns"],w.counts["by_itself"],w.orders.len(),kind(24),kind(25),kind(8),kind(9),w.counts["deposits"],w.counts["deposits_outside"],w.counts["pool_proofs_of_clients"],w.never.len(),w.tree.leaves,w.history,w.log.len(),w.sent.len(),finals.len());
    println!("GHOST V68A the run took {seconds} s on the ledger's clock of {} slots, {} ms of them waiting for the ledger to confirm a transaction",last_slot-first_slot,w.ledger_ms);
}
