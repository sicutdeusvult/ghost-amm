//! V68A: the service's client for a node, asked by names. A node of this file answers it: a list of transactions
//! this file made up, each with its slot, its name, the addresses it names and whether it failed. Nothing here
//! is a ledger, and no key or program of anybody is used: what is held is the order in which the client hands
//! back what a node names, and what it asks to find that order.
//!
//! The run of this gate cannot show two transactions in one slot: its harness sends each transaction when the one
//! before it is confirmed. A ledger that others write to has many in a slot, and a node lists the names of an
//! address newest first, with nothing that says which of two in one slot ran first. The client asks the block.
#![allow(dead_code,unused_imports)]
include!("../src/core.rs");
include!("../src/node.rs");
use std::io::{BufRead as _,BufReader,Read as _,Write as _};
use std::net::TcpListener;
use std::sync::{Arc,Mutex};

/// One transaction of the made-up ledger: its slot, where it stands in its block, its name, the addresses it
/// names, whether it failed, and one byte that is all its one instruction says.
#[derive(Clone)]
struct Made{slot:u64,place:u32,name:String,names:Vec<Pubkey>,failed:bool,says:u8}
/// What the node of this file is, and what it was asked: how often it says first that it is behind; whether it
/// knows what `until` means (a node that does not answers as if it had not been said); a name it lists and whose
/// block does not hold it; a name whose transaction it hands out under another slot; and how often it says first
/// that it was asked too often, by the status of its answer or in words of its own, or is not there for a moment.
#[derive(Default)]
struct Canned{made:Vec<Made>,behind:u32,deaf_to_until:bool,not_in_its_block:Option<String>,another_slot:Option<String>,asked:Vec<String>,too_often:u32,too_often_in_words:u32,away:u32}
fn name_of(n:u32)->String{bs58::encode([[7u8;60].as_slice(),&n.to_be_bytes()].concat()).into_string()}
fn address(n:u8)->Pubkey{Pubkey::new_from_array([n;32])}
const MADE_UP_PROGRAM:u8=200;
impl Canned{
    /// The names of an address, newest first; within a slot in the order opposite to the block's, which is one of
    /// the orders a node may give them in.
    fn listed(&self,a:&Pubkey)->Vec<&Made>{let mut l:Vec<&Made>=self.made.iter().filter(|m|m.names.contains(a)).collect();l.sort_by_key(|m|(std::cmp::Reverse(m.slot),std::cmp::Reverse(m.place)));l}
    /// The status and the body of the answer to one question.
    fn answer(&mut self,v:&Value)->(u16,String){
        let method=v["method"].as_str().unwrap().to_string();
        if self.too_often>0{self.too_often-=1;self.asked.push(format!("{method} too often"));return (429,"Too Many Requests".to_string())}
        if self.away>0{self.away-=1;self.asked.push(format!("{method} away"));return (503,"<html>Service Unavailable</html>".to_string())}
        if self.too_often_in_words>0{self.too_often_in_words-=1;self.asked.push(format!("{method} too often, in words"));return (200,json!({"jsonrpc":"2.0","id":v["id"],"error":{"code":-32429,"message":"rate limited"}}).to_string())}
        (200,self.said(v).to_string())
    }
    fn said(&mut self,v:&Value)->Value{
        let (method,p)=(v["method"].as_str().unwrap().to_string(),&v["params"]);
        let ok=|r:Value|json!({"jsonrpc":"2.0","id":v["id"],"result":r});
        match method.as_str(){
            "getSlot"=>{self.asked.push("slot".to_string());ok(json!(77))}
            "sendTransaction"=>{self.asked.push("handed in".to_string());ok(json!(name_of(9)))}
            "getSignaturesForAddress"=>{
                let a=Pubkey::from_str(p[0].as_str().unwrap()).unwrap();let how=&p[1];
                assert_eq!(how["commitment"],"confirmed");assert!(how["minContextSlot"].is_u64(),"asked as of a slot");
                self.asked.push(format!("names {} before={} until={}",a.to_bytes()[0],how["before"].as_str().map_or("-".to_string(),|n|short(n)),how["until"].as_str().map_or("-".to_string(),|n|short(n))));
                if self.behind>0{self.behind-=1;return json!({"jsonrpc":"2.0","id":v["id"],"error":{"code":-32016,"message":"Minimum context slot has not been reached"}})}
                let limit=usize::try_from(how["limit"].as_u64().unwrap()).unwrap();let all=self.listed(&a);
                let from=how["before"].as_str().map_or(0,|b|all.iter().position(|m|m.name==b).map_or(all.len(),|i|i+1));
                let to=how["until"].as_str().filter(|_|!self.deaf_to_until).and_then(|u|all.iter().position(|m|m.name==u)).unwrap_or(all.len());
                ok(Value::Array(all[from.min(to)..to].iter().take(limit).map(|m|json!({"signature":m.name,"slot":m.slot,"err":if m.failed{json!({"InstructionError":[0,"Custom"]})}else{Value::Null},"memo":null,"blockTime":null,"confirmationStatus":"confirmed"})).collect()))
            }
            "getBlock"=>{
                let slot=p[0].as_u64().unwrap();assert_eq!(p[1]["transactionDetails"],"signatures","only the names of a block are asked for");self.asked.push(format!("block {slot}"));
                let mut of:Vec<&Made>=self.made.iter().filter(|m|m.slot==slot&&self.not_in_its_block.as_deref()!=Some(m.name.as_str())).collect();of.sort_by_key(|m|m.place);
                ok(json!({"blockhash":"-","parentSlot":slot-1,"signatures":of.iter().map(|m|m.name.clone()).collect::<Vec<_>>()}))
            }
            "getTransaction"=>{
                let name=p[0].as_str().unwrap();self.asked.push(format!("transaction {}",short(name)));let m=self.made.iter().find(|m|m.name==name).expect("a name this node listed");
                let slot=if self.another_slot.as_deref()==Some(name){m.slot+1}else{m.slot};
                // One instruction to the made-up program, of one byte, signed by the first address it names.
                let mut keys:Vec<String>=m.names.iter().map(|k|k.to_string()).collect();let program=keys.iter().position(|k|*k==address(MADE_UP_PROGRAM).to_string()).unwrap_or_else(||{keys.push(address(MADE_UP_PROGRAM).to_string());keys.len()-1});
                ok(json!({"slot":slot,"transaction":{"signatures":[m.name],"message":{"accountKeys":keys,"instructions":[{"programIdIndex":program,"accounts":[0],"data":bs58::encode([m.says]).into_string(),"stackHeight":null}]}},
                    "meta":{"err":if m.failed{json!({"InstructionError":[0,"Custom"]})}else{Value::Null},"innerInstructions":[],"loadedAddresses":{"writable":[],"readonly":[]}}}))
            }
            other=>panic!("the client asked the node of this file for {other}"),
        }
    }
}
fn short(name:&str)->String{let b=bs58::decode(name).into_vec().unwrap();u32::from_be_bytes(b[60..].try_into().unwrap()).to_string()}
/// The node of this file listens on this machine and answers one question a connection.
fn node(c:Arc<Mutex<Canned>>)->String{
    let l=TcpListener::bind("127.0.0.1:0").expect("a port");let port=l.local_addr().unwrap().port();
    std::thread::spawn(move||{for s in l.incoming(){
        let Ok(s)=s else{break};let mut out=s.try_clone().unwrap();let mut r=BufReader::new(s);let mut length=0usize;
        loop{let mut h=String::new();if r.read_line(&mut h).unwrap_or(0)==0||h=="\r\n"{break}if let Some(n)=h.to_ascii_lowercase().strip_prefix("content-length:"){length=n.trim().parse().unwrap();}}
        let mut body=vec![0;length];if r.read_exact(&mut body).is_err(){continue}
        let (status,answer)=c.lock().unwrap().answer(&serde_json::from_slice(&body).expect("JSON"));
        let _=out.write_all(format!("HTTP/1.1 {status} {}\r\nContent-Type: application/json\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{answer}",if status==200{"OK"}else{"NO"},answer.len()).as_bytes());
    }});
    format!("http://127.0.0.1:{port}")
}
fn made(slot:u64,place:u32,n:u32,names:&[u8])->Made{Made{slot,place,name:name_of(n),names:names.iter().map(|a|address(*a)).collect(),failed:false,says:(n%251) as u8}}
/// What the client read, as the byte each transaction says, slot by slot.
fn said(read:&[(u64,Vec<InstructionGroup>)])->Vec<(u64,u8)>{read.iter().map(|(slot,groups)|{assert_eq!(groups.len(),1,"one transaction, one group");(*slot,groups[0].outer.data[0])}).collect()}
const ADDR_POOL:u8=1;const ADDR_APP:u8=2;

/// Two transactions in one slot are handed back in the order of the block, whatever order the node lists them in,
/// and the block is asked for that slot alone. One that names both addresses is read once. One that failed is not
/// read at all.
#[test]
fn two_in_one_slot_come_in_the_order_of_the_block(){
    let mut c=Canned::default();
    // slot 10: three, the second names both addresses; slot 11: one that failed; slot 12: one.
    c.made=vec![made(10,0,1,&[ADDR_POOL]),made(10,1,2,&[ADDR_POOL,ADDR_APP]),made(10,2,3,&[ADDR_APP]),Made{failed:true,..made(11,0,4,&[ADDR_POOL])},made(12,0,5,&[ADDR_POOL])];
    let c=Arc::new(Mutex::new(c));let mut n=Node::new(&node(c.clone()),10);
    let read=n.named_blocks(12,&[address(ADDR_POOL),address(ADDR_APP)]);
    assert_eq!(said(&read),vec![(10,1),(10,2),(10,3),(12,5)]);assert_eq!(n.next,13);
    let asked=c.lock().unwrap().asked.clone();
    assert_eq!(asked.iter().filter(|a|a.starts_with("block ")).collect::<Vec<_>>(),vec!["block 10"],"the block of the slot that holds more than one, and no other: {asked:?}");
    assert_eq!(asked.iter().filter(|a|a.starts_with("transaction ")).count(),4,"each transaction once, the failed one never: {asked:?}");
    // The node lists the names of a slot in the order opposite to the block's: the client did not take that order.
    assert_eq!(c.lock().unwrap().listed(&address(ADDR_POOL)).iter().filter(|m|m.slot==10).map(|m|m.says).collect::<Vec<_>>(),vec![2,1]);
}
/// At every look the names of the last WINDOW slots read are asked for again, address by address, and nothing
/// older: the newest name that has left the window is where the node may stop. A node that does not know what
/// that means answers with everything, and the slots decide. What was read is not read again. A name of a
/// transaction that failed is a place in the list as good as any.
#[test]
fn the_next_look_asks_for_the_last_slots_again_and_for_nothing_older(){
    for deaf in [false,true]{
        let mut c=Canned::default();c.deaf_to_until=deaf;
        c.made=vec![made(20,0,1,&[ADDR_POOL]),made(21,0,2,&[ADDR_APP,ADDR_POOL]),Made{failed:true,..made(22,0,3,&[ADDR_POOL])}];
        let c=Arc::new(Mutex::new(c));let mut n=Node::new(&node(c.clone()),20);
        assert_eq!(said(&n.named_blocks(22,&[address(ADDR_POOL),address(ADDR_APP)])),vec![(20,1),(21,2)]);
        // A second look, a few slots on: the node is asked for everything again, and only what is new is read.
        c.lock().unwrap().made.extend([made(23,0,4,&[ADDR_APP]),made(25,0,5,&[ADDR_POOL])]);c.lock().unwrap().asked.clear();
        assert_eq!(said(&n.named_blocks(25,&[address(ADDR_POOL),address(ADDR_APP)])),vec![(23,4),(25,5)],"deaf={deaf}");
        let asked=c.lock().unwrap().asked.clone();
        assert_eq!(asked.iter().filter(|a|a.starts_with("names ")).collect::<Vec<_>>(),vec!["names 1 before=- until=-","names 2 before=- until=-"],"{asked:?}");
        assert_eq!(asked.iter().filter(|a|a.starts_with("transaction ")).count(),2,"deaf={deaf}: only what is new is read: {asked:?}");assert_eq!(n.late,None);
        // A look in which the node names nothing new reads nothing.
        c.lock().unwrap().asked.clear();assert!(n.named_blocks(30,&[address(ADDR_POOL)]).is_empty());assert_eq!(c.lock().unwrap().asked,vec!["names 1 before=- until=-"]);
        // A name that is listed and lies after the slot asked up to is not read, and is read the next time.
        c.lock().unwrap().made.push(made(40,0,6,&[ADDR_POOL]));c.lock().unwrap().asked.clear();
        assert!(n.named_blocks(35,&[address(ADDR_POOL)]).is_empty());assert_eq!(said(&n.named_blocks(40,&[address(ADDR_POOL)])),vec![(40,6)]);
        // More than WINDOW slots on. Of the pool, the names of the slots 20 to 22 have left the window after this
        // look, and the newest of them is that of slot 22, of a transaction that failed. The name of slot 25 is
        // still in the window, by one slot. Of the program, the newest that has left is that of slot 23.
        c.lock().unwrap().made.push(made(40+WINDOW-16,0,7,&[ADDR_POOL,ADDR_APP]));c.lock().unwrap().asked.clear();
        assert_eq!(said(&n.named_blocks(40+WINDOW-16,&[address(ADDR_POOL),address(ADDR_APP)])),vec![(40+WINDOW-16,7)]);
        assert_eq!(c.lock().unwrap().asked.iter().filter(|a|a.starts_with("names ")).collect::<Vec<_>>(),vec!["names 1 before=- until=-","names 2 before=- until=-"]);
        c.lock().unwrap().made.push(made(40+WINDOW,0,8,&[ADDR_POOL]));c.lock().unwrap().asked.clear();
        assert_eq!(said(&n.named_blocks(40+WINDOW,&[address(ADDR_POOL),address(ADDR_APP)])),vec![(40+WINDOW,8)],"deaf={deaf}");
        let asked=c.lock().unwrap().asked.clone();
        assert_eq!(asked.iter().filter(|a|a.starts_with("names ")).collect::<Vec<_>>(),vec!["names 1 before=- until=3","names 2 before=- until=4"],"{asked:?}");
        assert_eq!(asked.iter().filter(|a|a.starts_with("transaction ")).count(),1,"deaf={deaf}: {asked:?}");assert_eq!(n.late,None,"deaf={deaf}");
    }
}
/// A node that names a transaction only when the client has read past its slot: the client keeps that slot, for
/// whoever uses it has not read that transaction and must go back. A transaction that failed changed nothing, and
/// is passed over. What lies before the first slot this client read by names is not its to judge. And a node
/// that is later than WINDOW slots is not found out this way: nothing that old is asked for.
#[test]
fn a_name_that_comes_late_is_found_out(){
    for deaf in [false,true]{
        let mut c=Canned::default();c.deaf_to_until=deaf;
        c.made=vec![made(5,0,9,&[ADDR_POOL]),made(20,0,1,&[ADDR_POOL]),made(24,0,2,&[ADDR_POOL,ADDR_APP])];
        let c=Arc::new(Mutex::new(c));let mut n=Node::new(&node(c.clone()),20);let both=[address(ADDR_POOL),address(ADDR_APP)];
        assert_eq!(said(&n.named_blocks(24,&both)),vec![(20,1),(24,2)]);assert_eq!(n.late,None);
        // Late, and it failed; and one of before the first slot read, which the node had not named either.
        c.lock().unwrap().made.extend([Made{failed:true,..made(21,0,3,&[ADDR_POOL])},made(7,0,10,&[ADDR_POOL])]);
        assert!(n.named_blocks(26,&both).is_empty());assert_eq!(n.late,None,"deaf={deaf}");
        // Late, and it landed: two of them, and the older slot is the one that is kept. Neither is read.
        c.lock().unwrap().made.extend([made(23,0,4,&[ADDR_APP]),made(22,0,5,&[ADDR_POOL]),made(28,0,6,&[ADDR_POOL])]);c.lock().unwrap().asked.clear();
        assert_eq!(said(&n.named_blocks(28,&both)),vec![(28,6)],"deaf={deaf}");assert_eq!(n.late,Some(22),"deaf={deaf}");
        assert_eq!(c.lock().unwrap().asked.iter().filter(|a|a.starts_with("transaction ")).count(),1,"what came late is not read: whoever uses the client goes back");
        // Later than the window: not asked for, and not found out. (The look that takes the client that far
        // meets the two again, for it was never given them in time; the look after it asks for nothing that old.)
        n.late=None;assert!(n.named_blocks(28+2*WINDOW,&both).is_empty());assert_eq!(n.late,Some(22),"deaf={deaf}");
        n.late=None;c.lock().unwrap().made.push(made(30,0,7,&[ADDR_POOL]));
        assert!(n.named_blocks(29+2*WINDOW,&both).is_empty());assert_eq!(n.late,None,"deaf={deaf}");
    }
}
/// More names than one answer holds: the next thousand are asked for from where the answer ended, down to the first
/// slot that is to be read and no further.
#[test]
fn more_than_a_thousand_names_are_asked_for_in_parts(){
    let mut c=Canned::default();
    // 2,500 transactions, three a slot from slot 100 on; the client is to read from slot 400.
    c.made=(0..2500u32).map(|i|made(100+u64::from(i/3),i%3,i,&[ADDR_POOL])).collect();
    let want:Vec<(u64,u8)>=c.made.iter().filter(|m|m.slot>=400).map(|m|(m.slot,m.says)).collect();assert_eq!(want.len(),2500-900);
    let c=Arc::new(Mutex::new(c));let mut n=Node::new(&node(c.clone()),400);
    assert_eq!(said(&n.named_blocks(100+2499/3,&[address(ADDR_POOL)])),want);
    let asked=c.lock().unwrap().asked.clone();
    assert_eq!(asked.iter().filter(|a|a.starts_with("names ")).collect::<Vec<_>>(),vec!["names 1 before=- until=-","names 1 before=1500 until=-"],"two answers of a thousand reach below slot 400: {asked:?}");
    assert_eq!(asked.iter().filter(|a|a.starts_with("block ")).count(),want.len()/3+usize::from(want.len()%3>1),"every slot that holds more than one, once");
}
/// A node that has not come as far as it is asked for says so, and is asked again.
#[test]
fn a_node_that_is_behind_is_asked_again(){
    let mut c=Canned::default();c.behind=3;c.made=vec![made(50,0,1,&[ADDR_POOL])];
    let c=Arc::new(Mutex::new(c));let mut n=Node::new(&node(c.clone()),50);
    assert_eq!(said(&n.named_blocks(50,&[address(ADDR_POOL)])),vec![(50,1)]);
    assert_eq!(c.lock().unwrap().asked.iter().filter(|a|a.starts_with("names ")).count(),4);
}
/// A node that lists a name whose block does not hold it, or hands a transaction out under another slot than it
/// listed it under, is no node to follow a tree by: the client ends, and with it the process.
#[test]
#[should_panic(expected="the node named a transaction that the block it hands out does not hold")]
fn a_name_its_block_does_not_hold_ends_the_client(){
    let mut c=Canned::default();c.made=vec![made(60,0,1,&[ADDR_POOL]),made(60,1,2,&[ADDR_POOL])];c.not_in_its_block=Some(name_of(2));
    let mut n=Node::new(&node(Arc::new(Mutex::new(c))),60);n.named_blocks(60,&[address(ADDR_POOL)]);
}
#[test]
#[should_panic(expected="as another than the one it named")]
fn a_transaction_under_another_slot_ends_the_client(){
    let mut c=Canned::default();c.made=vec![made(70,0,1,&[ADDR_POOL])];c.another_slot=Some(name_of(1));
    let mut n=Node::new(&node(Arc::new(Mutex::new(c))),70);n.named_blocks(70,&[address(ADDR_POOL)]);
}
/// A node that says it was asked too often, by the status of its answer or in words of its own, or that is not
/// there for a moment, is asked the same question again, and what it then says is taken. Reading by names goes on
/// through it: nothing is read twice and nothing is left out.
#[test]
fn a_node_that_was_asked_too_often_is_asked_again(){
    let mut c=Canned::default();c.too_often=2;c.too_often_in_words=1;c.away=1;c.made=vec![made(80,0,1,&[ADDR_POOL]),made(81,0,2,&[ADDR_POOL])];
    let c=Arc::new(Mutex::new(c));let mut n=Node::new(&node(c.clone()),80);
    assert_eq!(said(&n.named_blocks(81,&[address(ADDR_POOL)])),vec![(80,1),(81,2)]);
    let asked=c.lock().unwrap().asked.clone();
    assert_eq!(asked.iter().take(5).collect::<Vec<_>>(),vec!["getSignaturesForAddress too often","getSignaturesForAddress too often","getSignaturesForAddress away","getSignaturesForAddress too often, in words","names 1 before=- until=-"],"{asked:?}");
    assert_eq!(asked.iter().filter(|a|a.starts_with("transaction ")).count(),2);
}
/// After six times it is unanswered, and says what the node said last. A transaction is handed in once, whatever
/// the node says to it: the service decides whether to hand it in again.
#[test]
fn a_node_that_stays_away_is_not_asked_for_ever_and_a_transaction_is_handed_in_once(){
    let mut c=Canned::default();c.too_often=100;
    let c=Arc::new(Mutex::new(c));let mut n=Node::new(&node(c.clone()),1);
    let e=n.call("getSlot",json!([{"commitment":"confirmed"}])).err().expect("no answer");
    assert_eq!((e.code,e.text.as_str()),(0,"getSlot: the node answered with the status 429"));assert_eq!(c.lock().unwrap().asked.len(),6);
    c.lock().unwrap().asked.clear();
    assert!(n.call("sendTransaction",json!(["AA==",{"encoding":"base64"}])).is_err());assert_eq!(c.lock().unwrap().asked,vec!["sendTransaction too often"]);
    // In words of its own, six times: the same end, with the node's words.
    {let mut c=c.lock().unwrap();c.too_often=0;c.too_often_in_words=100;c.asked.clear();}
    let e=n.call("getSlot",json!([{"commitment":"confirmed"}])).err().expect("no answer");assert_eq!((e.code,e.text.as_str()),(-32429,"getSlot: rate limited"));assert_eq!(c.lock().unwrap().asked.len(),6);
    // And a node that answers at once is asked once.
    {let mut c=c.lock().unwrap();c.too_often_in_words=0;c.asked.clear();}
    assert_eq!(n.slot(),77);assert_eq!(c.lock().unwrap().asked,vec!["slot"]);
}
/// What the client says when its node does not answer does not hold the address of the node: the address of a node
/// that is paid for carries a key, and what a service says is read by many.
#[test]
fn what_the_client_says_does_not_hold_the_address_of_its_node(){
    // Nothing listens on port 1 of this machine. A transaction is handed in once, so this takes no time.
    let mut n=Node::new("http://127.0.0.1:1/?api-key=not-to-be-said",1);
    let e=n.call("sendTransaction",json!(["AA==",{"encoding":"base64"}])).err().expect("no answer");
    assert!(e.text.starts_with("sendTransaction: the node did not answer")&&!e.text.contains("not-to-be-said")&&!e.text.contains("127.0.0.1"),"{}",e.text);
}
