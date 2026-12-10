#!/usr/bin/env bash
# GHOST NODE CHECK. READING ONLY. It asks the node you pay for what your service will ask it once it reads the
# ledger by names (the gate V68A), with the service's own client, and says what the node told it.
#
# What it does. It takes the sources of the service from your passed V68A candidate, adds one small program
# that this file holds, builds that program on this machine (offline: nothing is downloaded), and runs it once
# against your node. The program:
#   1. asks for the newest slot;
#   2. reads the tree account of the pool, as the service reads it;
#   3. asks for names "as of" a slot the ledger cannot have reached, to see whether your node honours that;
#   4. asks for the newest transactions that named the pool and your program, and reads three of each as the
#      service would;
#   5. follows the ledger for three minutes as a service that begins now would: a look a second, each look the
#      four questions of the service, every new transaction read by its name, the pool's tree built from them
#      and held against the pool's tree account;
#   6. follows the names of one busy address of the network beside that (the stake program, unless you name
#      another), to see how often your node is late with a name. Nothing of that address is read.
# Then it prints about twenty lines. Those are what I need.
#
# What it never does. It hands in no transaction and signs nothing. The program this file adds names no call
# that could, and this file looks for one in it before it builds. (The service's own sources, which the program
# is built with, do hold such calls: the program uses none of them.) It is given no key and no secret but the
# address of your node. That address it takes only from a file nobody but you can read, and never prints; and
# this file searches everything the program wrote for any part of that address before a line of it is shown.
#
# What it costs you. About five questions a second for three minutes, and one for each new transaction of the
# pool: roughly a thousand questions to your node, three thousand at the very most. Your provider counts them
# against your plan.
#
# Usage:  bash ghost-node-check.sh <workspace> <passed V68A candidate> <file with the address of your node> [seconds]
#   <file with the address of your node>: one line, the address exactly as your provider gives it
#   (https://...), in a file with mode 600. Make it with an editor, not with echo: what you type after echo
#   stays in the history of your shell.
#   [seconds]: how long to follow the ledger, 30 to 900. 180 if you give none.
#   GHOST_PROGRAM=<address> names another program than yours on mainnet. GHOST_OTHER_ADDRESS=<address> names
#   another busy address, GHOST_OTHER_ADDRESS=- none.
# LOCAL TEST SOURCES, SEEDED KEYS IN THEM: what this builds is a reader and nothing else. Never deploy.
set -euo pipefail
umask 077
export LC_ALL=C
[[ $# == 3 || $# == 4 ]] || { echo 'Usage: bash ghost-node-check.sh <workspace> <passed V68A candidate> <file with the address of your node> [seconds]' >&2; exit 2; }
stop(){ echo "GHOST NODE CHECK stopped: $1" >&2; exit 1; }
W=$(realpath -e "$1") || stop 'the first argument is not a folder that exists'
N=$(realpath -e "$2") || stop 'the second argument is not a folder that exists'
F=$(realpath -e "$3") || stop 'the third argument is not a file that exists. Make it first: one line, the address of your node, mode 600.'
SECS=${4:-180}
[[ "$W" == "$(realpath "$HOME")"/ghost-amm-atomic-cpi.* && "$(dirname "$N")" == "$W" && "$(basename "$N")" == ledger-by-names-v68a.* ]] || { echo 'The first two arguments must be the atomic-CPI workspace and the passed V68A candidate inside it (ledger-by-names-v68a.XXXXXX).' >&2; exit 2; }
[[ "$SECS" =~ ^[0-9]{2,3}$ ]] && (( SECS >= 30 && SECS <= 900 )) || { echo 'The fourth argument is a number of seconds, 30 to 900.' >&2; exit 2; }
PROGRAM=${GHOST_PROGRAM:-DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp}; OTHER=${GHOST_OTHER_ADDRESS:-Stake11111111111111111111111111111111111111}
[[ "$PROGRAM" =~ ^[1-9A-HJ-NP-Za-km-z]{32,44}$ ]] || { echo 'GHOST_PROGRAM is not an address.' >&2; exit 2; }
[[ "$OTHER" == - || "$OTHER" =~ ^[1-9A-HJ-NP-Za-km-z]{32,44}$ ]] || { echo 'GHOST_OTHER_ADDRESS is not an address, and not -.' >&2; exit 2; }
for t in cargo rustup sha256sum realpath mktemp stat tar; do command -v "$t" >/dev/null || stop "this machine lacks the tool $t"; done
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]] || stop 'this is not the kind of machine the gates run on'
# ---- the file with the address: a file of yours alone, one address in its first line. Nothing of it is shown.
[[ -f "$F" && ! -L "$F" ]] || stop 'the third argument is not a plain file'
MODE=$(stat -c %a "$F")
[[ "$MODE" == 600 || "$MODE" == 400 ]] || stop "the file with the address of your node can be read by others than you (its mode is $MODE). Run: chmod 600 \"$3\"   and then this command again. Keep the file in your Linux home folder, not under /mnt/c: a Windows folder does not keep a mode."
ADDRESS=''; IFS= read -r ADDRESS < "$F" || true; ADDRESS=${ADDRESS%$'\r'}
[[ "$ADDRESS" == https://?* || "$ADDRESS" == http://?* ]] || stop 'the first line of that file is not an address: it does not begin with https:// (nothing of it is shown here). Put the address of your node there, as your provider gives it, and nothing else.'
[[ "$ADDRESS" != *[[:space:]]* ]] || stop 'the first line of that file holds a space or a tab: an address has none (nothing of it is shown here)'
# ---- the candidate: as its gate sealed it, with the sources this check was written against
[[ -s "$N/evidence/v68a-results.sha256" && -s "$N/evidence/gate-status.json" ]] || stop 'the second argument is not a candidate the gate V68A finished: run that gate first, and give this check the folder it names at its end'
(cd "$N" && sha256sum --quiet -c evidence/v68a-results.sha256 >/dev/null 2>&1) || stop 'a file of the V68A candidate is not as its gate sealed it'
for pin in '44b169d383a22162a09ea15102b4d27bd9052ef9fb70c8cc9aa347e1cf6bd042  host/Cargo.toml' 'eab76246f505ac16c066d88249376bb12bfd47c3cb7e43849c4b265177c7581a  host/Cargo.lock' 'b6aefb4f261b0aced8b7db214c7d779c17b0373587f389356ddcd1cc92dc91aa  host/src/core.rs' '5accd8ca16546442a4eabff7696469390370b3329df280bb55011cb30026a940  host/src/node.rs' '69f14f9c607193c9ceef3a49a81b01b6f994f1e31a30030eab3942e09c8ded66  host/src/door.rs' '3859130c7e2f0faab9412386db3387d1e8bc97e607b1564f08e0b76c2bd24249  host/src/service.rs' '43e732af3177d31bbc0125049da992cc00d74a7f702b3158b046a009b548ee1c  host/src/bin/ghost-service.rs' 'cedfe9c383e4e325752b5d1aa51af3459ff387311e32fbc9e29aebd3746ca70d  circuit/Cargo.toml' '7b827651ccf83ff26f1679e49bbb3c34fff21c88553091971eb9626ecc20a006  circuit/src/lib.rs' '7d6b83eb5b197d3123e0d7b4255f4febf52ca590848024a9843415aac2e053e3  refund/src/lib.rs'; do
  printf '%s\n' "$pin" | (cd "$N" && sha256sum --quiet -c - >/dev/null 2>&1) || stop "the V68A candidate holds another ${pin#*  } than the one this check was written against"
done
D=$(mktemp -d "$W/node-check.XXXXXX")
(cd "$N" && tar cf - host/Cargo.toml host/Cargo.lock host/src circuit/Cargo.toml circuit/src refund/src) | (cd "$D" && tar xf -) || stop 'the sources of the service could not be copied from the candidate'
cat > "$D/host/src/bin/ghost-node-check.rs" <<'GHOST_NODE_CHECK_RUST'
//! GHOST node check. It asks a node of the ledger what the service of V68A asks one when it reads the ledger by
//! names, with the service's own client and the service's own reading of a transaction and of the pool's tree, and
//! says what it was told. READING ONLY: it hands in nothing, signs nothing, and is given no secret but the address
//! of the node, which it takes as the service does and never repeats. Synthetic test sources; never deploy.
#![allow(dead_code,unused_imports)]
include!("../core.rs");
include!("../node.rs");
include!("../door.rs");
include!("../service.rs");

/// What a part of the client said when it could not go on: the client ends its process there, and the service
/// with it. Here it is caught, so that the rest can still be asked.
static NC_SAID:std::sync::Mutex<Option<String>>=std::sync::Mutex::new(None);
fn nc_try<T>(f:impl FnOnce()->T)->Result<T,String>{
    std::panic::catch_unwind(std::panic::AssertUnwindSafe(f)).map_err(|_|NC_SAID.lock().unwrap_or_else(|p|p.into_inner()).take().unwrap_or_else(||"it ended without a word".to_string()))
}
/// Nothing this prints holds a part of the node's address: whatever a node or the client says is searched for
/// every part of it first.
fn nc_clean(text:&str,node_at:&str)->String{
    let mut out=text.replace(node_at,"<the address of the node>");
    let mut parts:Vec<&str>=node_at.split(['/','?','&','=',':','@','#']).filter(|p|p.len()>=6).collect();parts.sort_by_key(|p|std::cmp::Reverse(p.len()));
    for p in parts{if !["127.0.0.1","localhost"].contains(&p){out=out.replace(p,"<a part of the address of the node>");}}
    out.replace('\n'," ").chars().take(400).collect()
}
/// Why a node could not be reached at all: the client says only that it did not answer, so one question more is
/// put here, and what stood in its way is said, cause by cause. (No cause holds the address; each is searched.)
fn nc_why(node_at:&str)->String{
    let client=match reqwest::blocking::Client::builder().timeout(Duration::from_secs(20)).build(){Ok(c)=>c,Err(e)=>return format!("no HTTP client could be made: {}",e.without_url())};
    match client.post(node_at).header("Content-Type","application/json").body(r#"{"jsonrpc":"2.0","id":1,"method":"getSlot","params":[{"commitment":"confirmed"}]}"#).send(){
        Ok(r)=>format!("asked once more, it answered with the status {}",r.status().as_u16()),
        Err(e)=>{
            let e=e.without_url();let mut said=vec![e.to_string()];let mut cause=std::error::Error::source(&e);
            while let Some(c)=cause{said.push(c.to_string());cause=c.source();}
            said.join(" <- ")
        }
    }
}
fn nc_middle(v:&mut [u128])->u128{if v.is_empty(){return 0}v.sort_unstable();v[v.len()/2]}
struct NcCount{looks:u64,quiet:u64,names_read:u64,events:u64,appended:u64,out_of_place:u64,unreadable:Vec<(u64,String)>,same:u64,differs:Vec<(u64,u64,u64)>,late:Vec<(u64,u64)>,ended:Vec<String>,asked:u64,look_ms:Vec<u128>,look_asked:Vec<u128>,first:u64,last:u64}

fn main(){
    std::panic::set_hook(Box::new(|info|{
        let said=info.payload().downcast_ref::<String>().cloned().or_else(||info.payload().downcast_ref::<&str>().map(|s|s.to_string())).unwrap_or_else(||"it ended without a word".to_string());
        *NC_SAID.lock().unwrap_or_else(|p|p.into_inner())=Some(format!("{said}{}",info.location().map_or(String::new(),|l|format!(" (line {} of {})",l.line(),l.file().rsplit('/').next().unwrap_or("")))));
    }));
    // A fault of this check itself is said as one, and is no finding about the node.
    if let Err(why)=nc_try(nc_run){println!("GHOST NODE CHECK ENDED BY A FAULT OF THE CHECK ITSELF, which says nothing about the node: {}",why.chars().take(300).collect::<String>());std::process::exit(1);}
}
fn nc_run(){
    let a:Vec<String>=std::env::args().collect();
    if a.len()!=6{eprintln!("usage: ghost-node-check <node: as http://host:port if it is on this machine, else as file:<path>, the first line of a file only its owner can read> <the address of the GHOST program> <seconds to follow the ledger> <the most questions to ask while following it> <another address, of which only the names are followed, or -: none>");std::process::exit(2);}
    let node_at=given("node",&a[1]);
    let app=Pubkey::from_str(&a[2]).unwrap_or_else(|_|refuse("the second argument is not an address of the ledger".to_string()));
    let seconds:u64=a[3].parse().ok().filter(|s|(1..=3600).contains(s)).unwrap_or_else(||refuse("the third argument is a number of seconds, 1 to 3600".to_string()));
    let most:u64=a[4].parse().ok().filter(|m|(10..=100_000).contains(m)).unwrap_or_else(||refuse("the fourth argument is a number of questions, 10 to 100000".to_string()));
    let other=(a[5]!="-").then(||Pubkey::from_str(&a[5]).unwrap_or_else(|_|refuse("the fifth argument is an address of the ledger, or -".to_string())));
    let e=env();let (pool,tree_key)=(e.spp,e.tree);let tree_bytes=tree_key.to_bytes();
    let say=|line:String|println!("GHOST NODE CHECK {}",nc_clean(&line,&node_at));
    say(format!("begins. It only asks: nothing is handed in, nothing is signed. the_pool={pool} its_tree_account={tree_key} the_program={app}"));
    let mut n=Node::new(&node_at,0);
    // ---- 1. the newest slot ----
    let began=Instant::now();
    let first=match nc_try(||n.slot()){Ok(s)=>s,Err(why)=>{say(format!("1 the newest slot: NOT ANSWERED: {why}"));say(format!("1 what stood in the way: {}",nc_why(&node_at)));say("ENDED EARLY: without the newest slot nothing else can be asked".to_string());std::process::exit(1)}};
    say(format!("1 the newest slot: {first} (answered in {} ms)",began.elapsed().as_millis()));
    // ---- 2. the pool's tree account, read as the service reads it ----
    let tree_now=nc_try(||{let (seen,account)=n.account_at(&tree_key);account.map(|acc|(seen,acc.0,acc.2.len(),frontier(&acc.2,&tree_key)))});
    let has_tree=match &tree_now{
        Ok(Some((seen,owner,bytes,(leaves,root,_))))=>{say(format!("2 the tree account of the pool: there, as of slot {seen}: owner={owner} bytes={bytes} leaves={leaves} root={} owned_by_the_pool={}",hex(root),*owner==pool));*owner==pool}
        Ok(None)=>{say("2 the tree account of the pool: NOT ON THIS LEDGER. The service cannot begin on a ledger without it.".to_string());false}
        Err(why)=>{say(format!("2 the tree account of the pool: COULD NOT BE READ as the pool's SDK lays it out: {why}"));false}
    };
    // ---- 3. is "as of this slot" honoured for names? A slot a million ahead cannot have been reached ----
    match n.call("getSignaturesForAddress",json!([pool.to_string(),{"limit":1,"commitment":"confirmed","minContextSlot":first+1_000_000}])){
        Err(e) if e.code==-32016=>say("3 names as of a slot: HONOURED. Asked for names as of a slot a million ahead, the node said it has not come that far.".to_string()),
        Ok(v)=>say(format!("3 names as of a slot: NOT HONOURED. Asked for names as of a slot a million ahead, the node answered all the same, with {} name(s). The service then cannot know how far the node had come when it named them.",v.as_array().map_or(0,|l|l.len()))),
        Err(e)=>say(format!("3 names as of a slot: the node answered neither way: code={} {}",e.code,e.text)),
    }
    // ---- 4. the newest transactions that named the pool, and the program: each read as the service reads one ----
    for (what,address) in [("the pool",pool),("the program",app)]{
        let listed=n.call("getSignaturesForAddress",json!([address.to_string(),{"limit":25,"commitment":"confirmed"}]));
        let list=match listed{Ok(v)=>v.as_array().cloned().unwrap_or_default(),Err(e)=>{say(format!("4 the newest names of {what}: NOT ANSWERED: code={} {}",e.code,e.text));continue}};
        let landed:Vec<(u64,String)>=list.iter().filter(|x|x["err"].is_null()).filter_map(|x|Some((x["slot"].as_u64()?,x["signature"].as_str()?.to_string()))).collect();
        say(format!("4 the newest names of {what}: {} given, {} of them of transactions that succeeded{}",list.len(),landed.len(),landed.first().map_or(String::new(),|(slot,_)|format!("; the newest of those is {} slot(s) old",first.saturating_sub(*slot)))));
        for (slot,name) in landed.iter().take(3){
            let read=nc_try(||{
                let t=n.transaction(name);let same=t["slot"].as_u64()==Some(*slot)&&t["meta"]["err"].is_null();
                let groups=groups_of(&t);let version=compact(&t["version"]);
                let (mut events,mut leaves,mut unread)=(0u64,0u64,0u64);
                if let Some(groups)=&groups{for g in groups{
                    if !std::iter::once(&g.outer).chain(&g.inner).any(|i|i.program_id==pool){continue}
                    match changes_of(&pool,g){Some(changes)=>for c in &changes{events+=1;if c.event.output_tree==tree_bytes{leaves+=c.event.outputs.len() as u64;}},None=>unread+=1}
                }}
                (same,groups.as_ref().map(|g|g.len()),version,events,leaves,unread)
            });
            match read{
                Ok((same,Some(groups),version,events,leaves,0))=>say(format!("4   a transaction of slot {slot}: read. handed_out_as_named={same} version={version} instructions={groups} changes_of_the_pool={events} leaves_for_this_tree={leaves}")),
                Ok((same,Some(groups),version,events,leaves,unread))=>say(format!("4   a transaction of slot {slot}: handed out, and {unread} of its instructions of the pool COULD NOT BE READ as the pool's SDK reads them. handed_out_as_named={same} version={version} instructions={groups} changes_of_the_pool={events} leaves_for_this_tree={leaves} name={name}")),
                Ok((same,None,version,..))=>say(format!("4   a transaction of slot {slot}: handed out, and this client CANNOT READ IT: an instruction without what it invoked, or an account it cannot place. handed_out_as_named={same} version={version} name={name}")),
                Err(why)=>say(format!("4   a transaction of slot {slot}: NOT HANDED OUT as the client asks for it: {why}")),
            }
        }
        if let Some((slot,name))=landed.first(){
            match nc_try(||n.order(*slot)){
                Ok(order)=>say(format!("4   the names of the block of slot {slot}: {} given; the transaction named for that slot is {}",order.len(),order.iter().position(|o|o==name).map_or("NOT AMONG THEM".to_string(),|p|format!("among them, at place {p}")))),
                Err(why)=>say(format!("4   the names of the block of slot {slot}: NOT HANDED OUT: {why}")),
            }
        }
    }
    let asked_before=n.asked;
    // ---- 5. the ledger followed by names for a while, as a life of the service that begins now follows it ----
    let mut c=NcCount{looks:0,quiet:0,names_read:0,events:0,appended:0,out_of_place:0,unreadable:vec![],same:0,differs:vec![],late:vec![],ended:vec![],asked:0,look_ms:vec![],look_asked:vec![],first:0,last:0};
    if !has_tree{
        say("5 following the ledger by names: NOT DONE, for want of the pool's tree account".to_string());
    }else{
        say(format!("5 following the ledger by names for {seconds} s, or until {most} questions were asked: a look a second"));
        let started=Instant::now();
        // Where a life that begins now begins: the tree as the ledger holds it, and the slot it was held at.
        let anchor=|n:&mut Node|->Result<(Leaves,u64),String>{nc_try(||{let (seen,account)=n.account_at(&tree_key);let (leaves,root,left)=frontier(&account.expect("the pool's tree account").2,&tree_key);n.next=seen+1;(Leaves::new(leaves,root,left),seen)})};
        let mut state=anchor(&mut n);
        if let Ok((_,seen))=&state{c.first=*seen+1;}
        // Another address, one that many write to: only its names are followed, with a client of its own, to see
        // how often this node is late with a name. (looks, names, questions, late, why it was given up)
        let mut wn=Node::new(&node_at,0);let (mut w_next,mut w_looks,mut w_names,mut w_late,mut w_over)=(c.first,0u64,0u64,Vec::<(u64,u64)>::new(),None::<String>);
        while started.elapsed()<Duration::from_secs(seconds)&&c.asked+n.asked-asked_before+wn.asked<most&&c.ended.len()<3{
            let look=Instant::now();let asked0=n.asked;
            let Ok((tree,last_read))=&mut state else{
                // What a look ended with is said; the next begins anew, with another client, as a new life would.
                c.ended.push(state.as_ref().err().cloned().unwrap_or_default());c.asked+=n.asked-asked_before;n=Node::new(&node_at,0);n.asked=asked_before;state=anchor(&mut n);
                std::thread::sleep(Duration::from_secs(1));continue
            };
            let got=nc_try(||{
                let (seen,account)=n.account_at(&tree_key);
                let held=account.filter(|_|seen>=*last_read).map(|acc|{let f=frontier(&acc.2,&tree_key);(seen,f.0,f.1)});
                let now=n.slot();
                let read=if n.next<=now{n.named_blocks(now,&[pool,app])}else{vec![]};
                (held,now,read)
            });
            c.looks+=1;
            match got{
                Err(why)=>{state=Err(why);}
                Ok((held,now,read))=>{
                    c.last=now;
                    if let Some(of)=n.late.take(){
                        // The service goes back here and ends with 4. This check begins anew where the ledger stands.
                        c.late.push((of,now));c.asked+=n.asked-asked_before;n=Node::new(&node_at,0);n.asked=asked_before;state=anchor(&mut n);
                    }else{
                        if read.is_empty(){c.quiet+=1;}
                        let mut checked=false;let mut other=false;
                        let compare=|tree:&Leaves,c:&mut NcCount,h:&(u64,u64,[u8;32])|{if (h.1,h.2)==(tree.leaves,tree.root()){c.same+=1;false}else{c.differs.push((h.0,tree.leaves,h.1));true}};
                        for (slot,groups) in &read{
                            if let Some(h)=&held{if *slot>h.0&&!checked{checked=true;other|=compare(tree,&mut c,h);}}
                            c.names_read+=1;
                            for g in groups{
                                if !std::iter::once(&g.outer).chain(&g.inner).any(|i|i.program_id==pool){continue}
                                match changes_of(&pool,g){
                                    Some(changes)=>for ch in &changes{
                                        c.events+=1;if ch.event.output_tree!=tree_bytes{continue}
                                        if ch.event.first_output_leaf_index!=tree.leaves{c.out_of_place+=1;continue}
                                        for o in &ch.event.outputs{tree.append(&o.utxo_hash);c.appended+=1;}
                                    },
                                    None=>c.unreadable.push((*slot,format!("{}",g.outer.program_id))),
                                }
                            }
                        }
                        if let Some(h)=&held{if now>=h.0&&!checked{other|=compare(tree,&mut c,h);}}
                        *last_read=(*last_read).max(n.next.saturating_sub(1));
                        // A tree that is not the ledger's: the service goes back and ends with 4. This check begins anew.
                        if other{c.asked+=n.asked-asked_before;n=Node::new(&node_at,0);n.asked=asked_before;state=anchor(&mut n);}
                    }
                }
            }
            c.look_ms.push(look.elapsed().as_millis());c.look_asked.push(u128::from(n.asked.saturating_sub(asked0)));
            if let (Some(address),None,true)=(&other,&w_over,c.last>=w_next){
                let (now,before)=(c.last,wn.asked);
                match nc_try(||wn.named(address,w_next,now)){
                    Ok(names)=>{
                        w_looks+=1;w_names+=names.len() as u64;w_next=now+1;
                        // (A late name stays unknown to the client that found it: a new one goes on from here.)
                        if let Some(of)=wn.late.take(){w_late.push((of,now));let asked=wn.asked;wn=Node::new(&node_at,0);wn.asked=asked;}
                        else if wn.asked-before>5{w_over=Some(format!("a look took {} questions: too many write to this address to follow it cheaply",wn.asked-before));}
                    }
                    Err(why)=>w_over=Some(why),
                }
            }
            if let Some(rest)=Duration::from_secs(1).checked_sub(look.elapsed()){std::thread::sleep(rest);}
        }
        c.asked+=n.asked-asked_before;
        if let Err(why)=&state{if c.ended.len()<3{c.ended.push(why.clone());}}
        let slowest=c.look_ms.iter().copied().max().unwrap_or(0);let most_asked=c.look_asked.iter().copied().max().unwrap_or(0);
        say(format!("5 looks={} of_them_with_nothing_new={} slots={}..{} seconds={} questions={} a_look_took_ms_middle={} slowest={} a_look_asked_middle={} most={}",c.looks,c.quiet,c.first,c.last,started.elapsed().as_secs(),c.asked,nc_middle(&mut c.look_ms),slowest,nc_middle(&mut c.look_asked),most_asked));
        say(format!("5 transactions_read_by_their_names={} changes_of_the_pool_in_them={} leaves_appended={} changes_for_another_place_of_the_tree={}",c.names_read,c.events,c.appended,c.out_of_place));
        say(format!("5 the tree held against the ledger's: the_same={} ANOTHER={}{}",c.same,c.differs.len(),c.differs.iter().take(3).map(|(slot,ours,theirs)|format!(" [as of slot {slot}: {ours} leaves read, the ledger had {theirs}]")).collect::<String>()));
        say(format!("5 names that came late: {}{}",c.late.len(),c.late.iter().take(5).map(|(of,now)|format!(" [a transaction of slot {of}, named when slot {now} was read: {} slot(s) late at least]",now.saturating_sub(*of))).collect::<String>()));
        say(format!("5 instructions of the pool this client could not read: {}{}",c.unreadable.len(),c.unreadable.iter().take(3).map(|(slot,by)|format!(" [slot {slot}, an instruction of {by}]")).collect::<String>()));
        say(format!("5 looks that ended the client: {}{}",c.ended.len(),c.ended.iter().take(3).map(|why|format!(" [{why}]")).collect::<String>()));
        if let Some(address)=&other{
            let by=|lo:u64,hi:u64|w_late.iter().filter(|(of,now)|(lo..=hi).contains(&now.saturating_sub(*of))).count();
            say(format!("6 the names of another address, {address}, followed alone: looks={w_looks} names_of_transactions_that_succeeded={w_names} questions={} looks_in_which_a_name_came_late={} of_them_late_by_1_to_3_slots={} by_4_to_10={} by_more={}{}{}",wn.asked,w_late.len(),by(0,3),by(4,10),by(11,u64::MAX),
                w_late.iter().take(5).map(|(of,now)|format!(" [slot {of}, named when slot {now} was read]")).collect::<String>(),w_over.as_ref().map_or(String::new(),|why|format!(" GIVEN UP: {why}"))));
        }
        c.asked+=wn.asked;
    }
    say(format!("questions asked in all: {}",asked_before+c.asked));
    let clean=has_tree&&c.ended.is_empty()&&c.differs.is_empty()&&c.late.is_empty()&&c.unreadable.is_empty()&&c.out_of_place==0&&c.looks>0;
    say(if clean{format!("ENDED: in {} look(s) this node gave the client nothing the service would have gone back or stopped for",c.looks)}else{"ENDED: the lines above name what the service would have gone back or stopped for".to_string()});
}
GHOST_NODE_CHECK_RUST
printf '%s\n' '06a0e04a124f5a330be74217bf3930eb0a13ba8096757658364f59b00e5b5ac9  host/src/bin/ghost-node-check.rs' | (cd "$D" && sha256sum --quiet -c - >/dev/null 2>&1) || stop 'the program this file writes is not the one it pins: the file is damaged. Download it again.'
# Reading only: the program names nothing that hands a transaction in, and nothing that signs.
if grep -Eq 'hand_in|sendTransaction|\.look\(|\.became\(|Keypair|\.sign|master' "$D/host/src/bin/ghost-node-check.rs"; then stop 'the program this file writes names something that could send or sign. It must not. Nothing was built.'; fi
RUSTUP_DIR=$(realpath "${RUSTUP_HOME:-$HOME/.rustup}")
local_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb CARGO_NET_OFFLINE=true NO_PROXY=127.0.0.1,localhost "$@"; }
local_run rustc --version | grep -Eq '^rustc 1\.98\.1([[:space:]]|$)' || stop 'the Rust toolchain 1.98.1 of the gates is not on this machine'
echo 'GHOST NODE CHECK building the reader from the sources of your V68A candidate (offline; about a minute)'
(cd "$D/host" && local_run env CARGO_TARGET_DIR="$W/host/target" cargo build --release --locked --offline --bin ghost-node-check </dev/null) > "$D/build.txt" 2>&1 || { tail -n 30 "$D/build.txt" >&2; stop "the reader did not build ($D/build.txt)"; }
grep -Fq "Compiling ghost-atomic-cpi-host v0.1.0 ($D/host)" "$D/build.txt" || stop 'cargo did not say that it compiled the reader from the sources in this folder'
[[ -x "$W/host/target/release/ghost-node-check" ]] || stop 'the build left no reader'
cp "$W/host/target/release/ghost-node-check" "$D/ghost-node-check" || stop 'the reader could not be copied into its folder'
echo "GHOST NODE CHECK asking your node for $SECS seconds, three thousand questions at the very most. It only asks."
RC=0
"$D/ghost-node-check" "file:$F" "$PROGRAM" "$SECS" 3000 "$OTHER" > "$D/said.txt" 2> "$D/said-more.txt" || RC=$?
# ---- nothing that is shown holds a part of the address. The program takes care of that itself; this looks again.
SAID=$(cat "$D/said.txt" "$D/said-more.txt")
OLD_IFS=$IFS; IFS='/?&=:@#'; set -f; PARTS=($ADDRESS); set +f; IFS=$OLD_IFS
for part in "${PARTS[@]}"; do
  [[ ${#part} -ge 6 && "$part" != 127.0.0.1 && "$part" != localhost ]] || continue
  if [[ "$SAID" == *"$part"* ]]; then
    rm -f "$D/said.txt" "$D/said-more.txt"
    echo 'GHOST NODE CHECK: what the reader wrote held a part of the address of your node. It was deleted and none of it is shown. Tell me that this happened, and paste nothing.' >&2
    exit 1
  fi
done
unset ADDRESS PARTS SAID
cat "$D/said.txt"; cat "$D/said-more.txt" >&2
if [[ $RC == 0 ]]; then
  printf '\nGHOST NODE CHECK is done. Paste me every line above that begins with GHOST NODE CHECK: none of them holds the address of your node.\nThe same lines are in %s/said.txt\n' "$D"
else
  printf '\nGHOST NODE CHECK: the reader ended with status %s. Paste me the lines above all the same: none of them holds the address of your node.\nThey are in %s/said.txt and %s/said-more.txt\n' "$RC" "$D" "$D"
fi
exit "$RC"
