// V68A: the service's own client for a node of the ledger. It speaks the JSON-RPC any node of the network answers,
// over HTTP, and nothing else: no indexer, no service of the pool's maker. It asks eight things: the newest slot the
// ledger has confirmed, an account, the block of a slot, a recent blockhash, that a transaction be taken, and what
// became of one; and, since V68A, which transactions named an address, and one transaction by its name. With the
// last two it can read what concerns the service without reading every block: a ledger that others write to makes
// two or three blocks a second, and nearly none of them holds anything for the service. Everything it is told is
// somebody else's word: the service proves against it, and a proof against a ledger that is not the real one is
// refused by the real one.
use serde_json::{json,Value};
use spr_event::GeneralEvent;
use spr_event_parser::{decode_encrypted_ring_deposit_output_data,event_parent,indexed_events_from_instruction_groups,reconstruct_general_event,InstructionGroup,ParsedInstruction};
use std::str::FromStr;
use std::time::{Duration,Instant};

/// What a node said that is no answer: the code and the text of its error, and what it added. Code 0: no node
/// answered at all.
struct Unheard{code:i64,text:String,data:Value}
/// JSON without a space in it, as the service says it in a line.
fn compact(v:&Value)->String{serde_json::to_string(v).unwrap_or_default().replace(' ',"_")}
fn b58_32(v:&Value)->Option<[u8;32]>{bs58::decode(v.as_str()?).into_vec().ok()?.try_into().ok()}

/// A transaction the node has taken and the ledger has not confirmed yet: as it goes over the wire, the name the
/// ledger knows it by, and when it was last handed in.
struct Flight{wire:String,name:String,handed:Instant}
/// (By names. `seen`: of each address it asked about, the names it was given in the last WINDOW slots it read, and
/// the newest name older than those: the next question for that address asks for nothing older than that one, for
/// an address many write to has thousands of names a day. `floor`: the first slot this client read by names.
/// `late`: the slot of a transaction that succeeded and that the node named only after this client had read past
/// its slot, if there is one: whoever uses the client has not read it, and has to go back.)
struct Node{url:String,http:reqwest::blocking::Client,asked:u64,next:u64,seen:Vec<(Pubkey,Vec<(u64,String)>,Option<String>)>,floor:Option<u64>,late:Option<u64>}
/// For how many slots back the client asks, at every look, for names it has been given already: a node that names
/// a transaction that much late, or less, is found out.
const WINDOW:u64=100;
impl Node{
    /// `first` is the first slot whose block this client reads: nothing of the ledger before it concerns the service.
    fn new(url:&str,first:u64)->Node{
        let b=reqwest::blocking::Client::builder().timeout(Duration::from_secs(60));
        // A node on this machine is reached directly, whatever proxy the environment names.
        let b=if url.starts_with("http://127.0.0.1:"){b.no_proxy()}else{b};
        Node{url:url.to_string(),http:b.build().expect("an HTTP client"),asked:0,next:first,seen:Vec::new(),floor:None,late:None}
    }
    /// One question, and its answer or what was no answer. A node that many ask says at times that it was asked
    /// too often, or is not there for a moment. Such a question is asked again, up to five times and for twenty
    /// seconds at most, each time after a longer wait, before it counts as unanswered: by names the service asks
    /// for many transactions in a row, and a node that counts its questions would end it at the first it refuses.
    /// A transaction is handed in once: whether to hand it in again is the service's to decide, and it does.
    fn call(&mut self,method:&str,params:Value)->Result<Value,Unheard>{
        self.asked+=1;let body=json!({"jsonrpc":"2.0","id":self.asked,"method":method,"params":params}).to_string();
        let silent=|why:String|Unheard{code:0,text:format!("{method}: {why}"),data:Value::Null};
        let (tries,began)=(if method=="sendTransaction"{1}else{6},Instant::now());let mut last=silent("it was not asked".to_string());
        for n in 0..tries{
            if n>0{if began.elapsed()>Duration::from_secs(20){break}std::thread::sleep(Duration::from_millis(100<<n));}
            let (status,text)=match self.http.post(&self.url).header("Content-Type","application/json").body(body.clone()).send().and_then(|r|{let s=r.status().as_u16();r.text().map(|t|(s,t))}){
                Ok(heard)=>heard,
                // (Without the address it was sent to: the address of a node that is paid for carries a key.)
                Err(e)=>{last=silent(format!("the node did not answer: {}",e.without_url()));continue}
            };
            let parsed=serde_json::from_str::<Value>(&text);
            // Asked too often, or not there for a moment, by the status of the answer.
            if status==429||((500..600).contains(&status)&&parsed.is_err()){last=silent(format!("the node answered with the status {status}"));continue}
            let mut v=match parsed{Ok(v)=>v,Err(e)=>return Err(silent(format!("the node answered something that is no JSON: {e}")))};
            if let Some(e)=v.get("error").filter(|e|!e.is_null()){
                let code=e["code"].as_i64().unwrap_or(0);
                last=Unheard{code,text:format!("{method}: {}",e["message"].as_str().unwrap_or("an error without a text")),data:e["data"].clone()};
                // Asked too often, in the node's own words for it.
                if code==-32429||code==429{continue}
                return Err(last)
            }
            return Ok(v["result"].take())
        }
        Err(last)
    }
    /// An answer the service cannot work without. A node that does not give it ends the process: whoever runs the
    /// service starts it again, and it reads the ledger again.
    fn must(&mut self,method:&str,params:Value)->Value{self.call(method,params).unwrap_or_else(|e|panic!("{}",e.text))}
    fn slot(&mut self)->u64{self.must("getSlot",json!([{"commitment":"confirmed"}])).as_u64().expect("a slot")}
    /// An account as the ledger holds it: owner, lamports, data. None for an address nothing was ever sent to.
    fn account(&mut self,key:&Pubkey)->Option<(Pubkey,u64,Vec<u8>)>{self.account_at(key).1}
    /// The same, with the slot at which the ledger held it so: what the blocks after that slot did is not in it.
    fn account_at(&mut self,key:&Pubkey)->(u64,Option<(Pubkey,u64,Vec<u8>)>){
        use base64::Engine as _;
        let v=self.must("getAccountInfo",json!([key.to_string(),{"encoding":"base64","commitment":"confirmed"}]));let a=&v["value"];let at=v["context"]["slot"].as_u64().expect("the slot of an answer");if a.is_null(){return (at,None)}
        let data=base64::engine::general_purpose::STANDARD.decode(a["data"][0].as_str().expect("account data")).expect("base64");
        (at,Some((Pubkey::from_str(a["owner"].as_str().expect("an owner")).expect("an address"),a["lamports"].as_u64().expect("lamports"),data)))
    }
    /// A recent blockhash of the ledger: a transaction is good for a while after the block it names, and no longer.
    fn blockhash(&mut self)->[u8;32]{b58_32(&self.must("getLatestBlockhash",json!([{"commitment":"confirmed"}]))["value"]["blockhash"]).expect("a blockhash")}
    /// The block of a slot the ledger has confirmed. None for a slot that was skipped: it holds nothing.
    fn block(&mut self,slot:u64)->Option<Value>{
        for attempt in 0..600{
            match self.call("getBlock",json!([slot,{"encoding":"json","transactionDetails":"full","rewards":false,"commitment":"confirmed","maxSupportedTransactionVersion":1}])){
                // No block and no reason: the node cannot read this block back.
                Ok(Value::Null)=>assert!(attempt<100,"the node does not hand out the block of slot {slot}"),
                Ok(b)=>return Some(b),
                Err(e) if e.code==-32007||e.code==-32009=>return None,
                // Not there yet: the block is still being stored.
                Err(e) if e.code==-32004||e.code==-32014=>{}
                Err(e)=>panic!("{}",e.text),
            }
            std::thread::sleep(Duration::from_millis(100));
        }
        panic!("the node did not have the block of slot {slot} within a minute")
    }
    /// Every transaction that succeeded in the blocks not read yet, up to slot `upto`, in the order of the ledger:
    /// the slot, and each of its instructions with everything that instruction invoked.
    fn blocks(&mut self,upto:u64)->Vec<(u64,Vec<InstructionGroup>)>{
        let mut out=Vec::new();
        while self.next<=upto{
            let slot=self.next;
            if let Some(b)=self.block(slot){
                for t in b["transactions"].as_array().unwrap_or_else(||panic!("slot {slot}: a block without its transactions")){
                    if !t["meta"]["err"].is_null(){continue}
                    out.push((slot,groups_of(t).unwrap_or_else(||panic!("slot {slot}: a transaction this client cannot read, so it cannot follow the tree past it"))));
                }
            }
            self.next+=1;
        }
        out
    }
    /// The names of the transactions that succeeded and that named `address`, in the slots `from` to `upto`, each
    /// with its slot. The node is asked as of slot `upto` or later: one that has not come that far says so and is
    /// asked again, and one that stays behind for a minute ends the process, as any node does that gives no
    /// answer. An answer holds a thousand names at most, the newest first: the next is asked for from where the
    /// one before ended.
    /// A node can be late with a name: it says it has come as far as a slot, and names a transaction of that slot
    /// only when it is asked the next time. So the client asks again, at every look, for the names of the last
    /// WINDOW slots it has read, and holds what it is given against what it was given before. A transaction that
    /// succeeded, in a slot it had read, with a name it was not given: its slot is kept in `late`. (One that
    /// failed changed nothing, and is passed over.) Nothing older than the window is asked for: the newest name
    /// that has left it is where the node may stop, and a node that does not know that name answers as if it had
    /// not been said, and the slots decide. What a life read before it read by names it is not asked for.
    fn named(&mut self,address:&Pubkey,from:u64,upto:u64)->Vec<(u64,String)>{
        let floor=*self.floor.get_or_insert(from);let stop=floor.max(from.saturating_sub(WINDOW));
        let at=self.seen.iter().position(|s|s.0==*address).unwrap_or_else(||{self.seen.push((*address,Vec::new(),None));self.seen.len()-1});
        let until=self.seen[at].2.clone();let (mut met,mut before)=(Vec::new(),None::<String>);
        loop{
            let mut how=json!({"limit":1000,"commitment":"confirmed","minContextSlot":upto});
            if let Some(b)=&before{how["before"]=json!(b);}
            if let Some(u)=&until{how["until"]=json!(u);}
            let mut behind=0;
            let page=loop{match self.call("getSignaturesForAddress",json!([address.to_string(),how.clone()])){
                Ok(p)=>break p,
                // Not that far yet.
                Err(e) if e.code==-32016&&behind<600=>{behind+=1;std::thread::sleep(Duration::from_millis(100));}
                Err(e)=>panic!("{}",e.text),
            }};
            let page=page.as_array().unwrap_or_else(||panic!("getSignaturesForAddress: an answer that is no list")).clone();
            let mut done=page.len()<1000;
            for e in &page{
                let (slot,name)=(e["slot"].as_u64().expect("the slot of a name"),e["signature"].as_str().expect("a name"));
                if slot<stop{done=true;break}
                if slot<=upto{met.push((slot,name.to_string(),e["err"].is_null()));}
            }
            if done{break}
            before=page.last().and_then(|e|e["signature"].as_str()).map(str::to_string);
        }
        // The oldest first: what is new is kept as seen, and what is of a slot read before must have been seen.
        let mut out=Vec::new();
        for (slot,name,landed) in met.into_iter().rev(){
            if slot>=from{if landed{out.push((slot,name.clone()));}self.seen[at].1.push((slot,name));}
            else if landed&&!self.seen[at].1.iter().any(|s|s.1==name){self.late=Some(self.late.map_or(slot,|l|l.min(slot)));}
        }
        // What has left the window: the newest of it is the name the node may stop at, the next time.
        let old=self.seen[at].1.iter().take_while(|s|s.0+WINDOW<=upto).count();
        if old>0{self.seen[at].2=Some(self.seen[at].1[old-1].1.clone());self.seen[at].1.drain(..old);}
        out
    }
    /// One transaction the ledger has confirmed, as a node hands it out: what a block holds of it.
    fn transaction(&mut self,name:&str)->Value{
        for _ in 0..600{
            match self.call("getTransaction",json!([name,{"encoding":"json","commitment":"confirmed","maxSupportedTransactionVersion":1}])){
                // Named, and not to be had yet: the node is still storing it.
                Ok(Value::Null)=>{}
                Ok(t)=>return t,
                Err(e)=>panic!("{}",e.text),
            }
            std::thread::sleep(Duration::from_millis(100));
        }
        panic!("the node named the transaction {name} and did not hand it out within a minute")
    }
    /// The names of the transactions in the block of a slot, in the order the ledger ran them.
    fn order(&mut self,slot:u64)->Vec<String>{
        for _ in 0..600{
            match self.call("getBlock",json!([slot,{"encoding":"json","transactionDetails":"signatures","rewards":false,"commitment":"confirmed","maxSupportedTransactionVersion":1}])){
                Ok(Value::Null)=>{}
                Ok(b)=>return b["signatures"].as_array().unwrap_or_else(||panic!("slot {slot}: a block without the names of its transactions")).iter().filter_map(|n|n.as_str().map(str::to_string)).collect(),
                // Not there yet: the block is still being stored.
                Err(e) if e.code==-32004||e.code==-32014=>{}
                Err(e)=>panic!("{}",e.text),
            }
            std::thread::sleep(Duration::from_millis(100));
        }
        panic!("the node did not have the block of slot {slot} within a minute")
    }
    /// What `blocks` gives, asked for another way: of the blocks not read yet, up to slot `upto`, the transactions
    /// that named one of `addresses`, in the order of the ledger. A transaction in which a program ran names that
    /// program, so a node whose answers are whole leaves out nothing that a reader of whole blocks would keep of
    /// these programs. Whether its answers are whole this client cannot know: whoever uses it holds what it read
    /// against the ledger, and looks at `late` after every reading.
    fn named_blocks(&mut self,upto:u64,addresses:&[Pubkey])->Vec<(u64,Vec<InstructionGroup>)>{
        let mut names=std::collections::BTreeSet::new();
        for a in addresses{let from=self.next;names.extend(self.named(a,from,upto));}
        let names:Vec<(u64,String)>=names.into_iter().collect();let (mut out,mut i)=(Vec::new(),0);
        while i<names.len(){
            let slot=names[i].0;let mut of_slot:Vec<&String>=names[i..].iter().take_while(|n|n.0==slot).map(|n|&n.1).collect();i+=of_slot.len();
            // Two in one slot: the block says which ran first.
            if of_slot.len()>1{
                let order=self.order(slot);
                of_slot.sort_by_key(|n|order.iter().position(|o|o==*n).unwrap_or_else(||panic!("slot {slot}: the node named a transaction that the block it hands out does not hold")));
            }
            for name in of_slot{
                let t=self.transaction(name);
                assert!(t["slot"].as_u64()==Some(slot)&&t["meta"]["err"].is_null(),"the node hands out the transaction {name} as another than the one it named");
                out.push((slot,groups_of(&t).unwrap_or_else(||panic!("slot {slot}: a transaction this client cannot read, so it cannot follow the tree past it"))));
            }
        }
        self.next=self.next.max(upto+1);out
    }
    /// Hands one signed transaction to the node. The node runs it once before it takes it, against what the ledger
    /// has confirmed: a transaction that could only fail is refused there, never reaches the ledger and costs
    /// nothing. Once taken it is on its way, and this returns: nobody waits here.
    fn hand_in(&mut self,tx:&[u8])->Result<Flight,String>{
        use base64::Engine as _;
        let wire=base64::engine::general_purpose::STANDARD.encode(tx);let name=bs58::encode(&tx[tx.len()-64..]).into_string();
        match self.call("sendTransaction",json!([wire,{"encoding":"base64","preflightCommitment":"confirmed","maxRetries":0}])){
            Ok(v)=>if v.as_str()!=Some(name.as_str()){return Err("the node names another signature than the transaction carries".to_string())},
            Err(e) if e.code==-32002=>return Err(format!("refused before it was sent: {}",compact(&e.data["err"]))),
            Err(e)=>return Err(format!("not taken by the node: {}",e.text)),
        }
        Ok(Flight{wire,name,handed:Instant::now()})
    }
    /// Looks once at a transaction that is on its way. Some: the ledger has confirmed it (Ok is the slot it landed
    /// in), or `over` says it can no longer land as it was meant. None: it is still on its way; if two seconds have
    /// passed since it was last handed in, it is handed in again, as it is.
    fn look(&mut self,f:&mut Flight,over:impl FnOnce(&mut Node)->Option<String>)->Option<Result<u64,String>>{
        if let Some(end)=self.became(&f.name){return Some(end)}
        if let Some(why)=over(self){
            // What ended the wait may be this transaction itself: the ledger is asked once more.
            return Some(self.became(&f.name).unwrap_or(Err(why)))
        }
        if f.handed.elapsed()>=Duration::from_secs(2){let _=self.call("sendTransaction",json!([f.wire,{"encoding":"base64","skipPreflight":true,"maxRetries":0}]));f.handed=Instant::now();}
        None
    }
    /// What the ledger has confirmed of a transaction: the slot it succeeded in, or why it failed. None: nothing yet.
    fn became(&mut self,name:&str)->Option<Result<u64,String>>{
        let v=self.must("getSignatureStatuses",json!([[name]]));let s=&v["value"][0];
        if !matches!(s["confirmationStatus"].as_str(),Some("confirmed"|"finalized")){return None}
        Some(if s["err"].is_null(){Ok(s["slot"].as_u64().expect("a slot"))}else{Err(compact(&s["err"]))})
    }
}
/// A transaction as a node hands it out, as its instructions in the order they ran: each instruction the
/// transaction names, with everything it invoked and how deep. The addresses are the ones the message names and,
/// for a message that uses lookup tables, the ones the ledger loaded for it. None for anything this cannot read,
/// and for a node that does not say what an instruction invoked.
fn groups_of(t:&Value)->Option<Vec<InstructionGroup>>{
    let (m,meta)=(&t["transaction"]["message"],&t["meta"]);
    let mut keys:Vec<Pubkey>=m["accountKeys"].as_array()?.iter().map(|k|Pubkey::from_str(k.as_str()?).ok()).collect::<Option<_>>()?;
    for part in ["writable","readonly"]{if let Some(more)=meta["loadedAddresses"][part].as_array(){for k in more{keys.push(Pubkey::from_str(k.as_str()?).ok()?);}}}
    let ran=|v:&Value,height:u32|->Option<ParsedInstruction>{
        let accounts:Vec<Pubkey>=v["accounts"].as_array()?.iter().map(|i|keys.get(usize::try_from(i.as_u64()?).ok()?).copied()).collect::<Option<_>>()?;
        Some(ParsedInstruction::new(*keys.get(usize::try_from(v["programIdIndex"].as_u64()?).ok()?)?,accounts,bs58::decode(v["data"].as_str()?).into_vec().ok()?,height))
    };
    let mut groups:Vec<InstructionGroup>=m["instructions"].as_array()?.iter().map(|v|Some(InstructionGroup{outer:ran(v,1)?,inner:vec![]})).collect::<Option<_>>()?;
    for g in meta["innerInstructions"].as_array()?{
        let at=usize::try_from(g["index"].as_u64()?).ok()?;
        for v in g["instructions"].as_array()?{let height=u32::try_from(v["stackHeight"].as_u64()?).ok()?;groups.get_mut(at)?.inner.push(ran(v,height)?);}
    }
    Some(groups)
}
/// One change of the shielded pool that a transaction made, as the pool itself recorded it: the instruction of the
/// pool that made it, the program that invoked that instruction (None: the transaction named it itself), and the
/// pool's event. The pool records an event by invoking itself; anybody can invoke the pool with bytes that look
/// like an event, so one counts only where the pool's SDK says it does: directly under an instruction of the pool
/// that changes its state.
struct Change<'a>{by:Option<&'a ParsedInstruction>,pool:&'a ParsedInstruction,event:GeneralEvent}
const EVENT_SOURCES:[u8;7]=[tag::DEPOSIT,tag::TRANSACT,tag::MERGE_TRANSACT,tag::RING_DEPOSIT,tag::RING_TRANSACT,tag::RING_MERGE_TRANSACT,tag::RING_AUTHORITY_TRANSACT];
/// The changes one instruction of a transaction made, in the order they happened. None if the pool's own parser
/// counts another number of events than this reading, or cannot rebuild one: then the tree cannot be followed.
fn changes_of<'a>(pool:&Pubkey,g:&'a InstructionGroup)->Option<Vec<Change<'a>>>{
    let mut out=Vec::new();
    let at=|x:&ParsedInstruction|g.inner.iter().position(|i|std::ptr::eq(i,x));
    for (i,ix) in g.inner.iter().enumerate(){
        if ix.program_id!=*pool||ix.data.first()!=Some(&tag::EMIT_EVENT){continue}
        let Some(parent)=event_parent(g,i) else{continue};
        if parent.program_id!=*pool||!parent.data.first().is_some_and(|t|EVENT_SOURCES.contains(t)){continue}
        let by=match at(parent){Some(p)=>event_parent(g,p),None=>None};
        out.push(Change{by,pool:parent,event:reconstruct_general_event(parent,&ix.data).ok()?});
    }
    (indexed_events_from_instruction_groups(*pool,std::slice::from_ref(g)).len()==out.len()).then_some(out)
}
