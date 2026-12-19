// Isolated settlement candidate, staged over the archived service only for a reviewed build.
// The storage lock is local and advisory. The supervisor must fence other hosts and restores.
// V58A: the service. It lets anybody trade on a market of GHOST without holding a key of it. It is the service of
// V57A, with one thing added: an order whose last slot has passed, and that nobody filled, is paid back by this
// service, whole, to the address the order names. Up to V57A only whoever knew the order could do that, with two
// proofs of her own; she still can. The service needs no key of hers for it: the order's note is the market's,
// the GHOST program signs for the market, and the refund relation lets the note go nowhere but to that address.
// (Since V57A a note names its token by the number the pool gave it, taken from the pool's registry on the ledger.)
// As before, it runs by itself, is asked at a front door (src/door.rs) and asks a node itself (src/node.rs), and
// it is made for a ledger that has a history and that others write to:
//   - it keeps a record of what it read of the ledger (record.bin in its work folder), and reads no block twice;
//   - it can begin with the shielded tree as the ledger holds it now, without the leaves that came before;
//   - it proves against the tree it read, also when leaves of others have landed since: the pool keeps the roots
//     its tree had, and the service names the place of its own among them;
//   - it takes the proof that a note was never spent from an indexer, if it was given one, and checks it against
//     the ledger before it uses it;
//   - it shows the public one view of each market, which changes in steps of so many slots and is rounded to so
//     many digits; a price and a quote are made from that view and from nothing else.
// Since V68A it reads the ledger in one of two ways, as it is told when it is started. `blocks`: every block, as
// before. `names`: it asks its node which transactions named the pool or this program, and reads those and no
// others; a ledger that others write to makes two or three blocks a second, and nearly none of them holds anything
// for the service. What a node names is its word for what the ledger holds, so by names the service holds its
// tree against the ledger's at every look, not once in a life. If the two differ, the node named less than the
// ledger holds: the service cuts its record back to the last place at which the two were the same, writes down
// that every block from there is to be read, and ends that life (exit code 4). Started again, it reads them.
// It does the same when its node names a transaction late, one of a slot the service has read already: then the
// record is cut back to the last such place before that slot.
// One thread owns everything it knows.
//
// What it knows: one master secret, the program's id, the platform's shielded address, what the ledger tells it and
// what it is asked at its door. Nothing of any plan. From the master it derives its own key pair (the
// viewing key every market's notes are encrypted to, and the wallet that pays for what it delivers) and every pool
// key of every market it opened; everything else it reads from the ledger, once: what it read stands in its record,
// and a later life begins from there. (One thing it asks its node for again in every life: the pool's number of
// each market's token. That is one account a market, which the pool writes once and never changes.) It keeps two
// more things on disk, which no ledger holds: the shielded addresses traders gave it, and the fee payments asked
// for.
//
// What it does in a turn:
//   - reads every block the ledger has confirmed since it last looked: markets created, notes deposited, orders
//     made, doors passed, and every change of the shielded tree, leaf by leaf, as the pool recorded it;
//   - pays a fee ledger somebody asked for, if at least the least fee is owed; otherwise
//   - fills the oldest order on the ledger that it can read and that the rules accept now: the order's limit at the
//     pool's price, its last slot, the amounts, and a fee of at least the least fee the service works for. One
//     delivery per turn: the application proof from the circuit tool, the pool proof from the pool's prover, and
//     the market door that carries both: one transaction. The service signs it and hands it to the node. Then the
//     delivery is on its way, and the turn is over when the ledger has confirmed it, or its window has passed, or
//     the market has moved on without it. Until then the service looks at it again and again, and answers its
//     door in between; it starts no other turn. An order whose fill cannot be built at all is set aside for as
//     long as the process lives: one order must not stop the service.
// At its door it prepares the opening of a market for its creator (/opening), who alone can deliver it; quotes
// what an order would be filled at (/quote); takes a shielded address (/register), without which an order made
// from shielded notes cannot be read; takes the request to pay a fee ledger (/claim); says how it stands
// (/status); says what the public may see of a market (/market); and works a turn now for whoever asks (/work).
// Journal entries contain request kinds and outcomes. Never retain the body of a request or quote.
//
// What it cannot do is the relation's and the program's business, not this file's: fill beyond a limit or after a
// last slot, pay anybody but the address an order names, take liquidity out, stop a refund.
use spr_client::{Rpc,SprIndexer};
/// How many slots may pass without anything to read before the record says so: a later life reads no more blocks
/// again than these.
const MARK:u64=16;
/// The shielded tree as the service holds it. It knows every leaf since it began. Of what came before it knows what
/// the pool itself keeps to go on from: how many leaves there were, the root, and for each level the last whole
/// subtree to the left. That is enough to follow the tree, and to prove any leaf that came after.
struct Leaves{from:u64,leaves:u64,began:[u8;32],left:Vec<[u8;32]>,rows:Vec<Vec<[u8;32]>>}
impl Leaves{
    fn new(from:u64,began:[u8;32],left:Vec<[u8;32]>)->Self{assert_eq!(left.len(),STATE_TREE_HEIGHT);Leaves{from,leaves:from,began,left,rows:vec![vec![];STATE_TREE_HEIGHT+1]}}
    /// The tree with no leaf in it.
    fn empty()->Self{let z=Poseidon::zero_bytes();Leaves::new(0,z[STATE_TREE_HEIGHT],z[..STATE_TREE_HEIGHT].to_vec())}
    /// A node, by its level and its place in that level, if the service holds it: one it computed itself, or the
    /// one subtree the pool kept to the left of the first leaf the service read.
    fn node(&self,level:usize,index:u64)->Option<[u8;32]>{
        let first=self.from>>level;
        if index>=first{return self.rows[level].get(usize::try_from(index-first).ok()?).copied()}
        (index+1==first&&first%2==1).then(||self.left[level])
    }
    fn append(&mut self,leaf:&[u8;32]){
        let z=Poseidon::zero_bytes();let (mut index,mut hash)=(self.leaves,*leaf);
        for level in 0..=STATE_TREE_HEIGHT{
            let at=usize::try_from(index-(self.from>>level)).unwrap();
            if at<self.rows[level].len(){self.rows[level][at]=hash;}else{assert_eq!(at,self.rows[level].len());self.rows[level].push(hash);}
            if level==STATE_TREE_HEIGHT{break}
            hash=if index%2==0{Poseidon::hashv(&[&hash,&z[level]]).unwrap()}else{Poseidon::hashv(&[&self.node(level,index-1).expect("the subtree to the left of a leaf"),&hash]).unwrap()};
            index/=2;
        }
        self.leaves+=1;
    }
    fn root(&self)->[u8;32]{if self.leaves==self.from{self.began}else{self.rows[STATE_TREE_HEIGHT][0]}}
    /// The path of a leaf: its sibling at every level, from the bottom. None for a leaf from before the service
    /// began: it holds no path for it.
    fn path(&self,leaf:u64)->Option<Vec<[u8;32]>>{
        if leaf<self.from||leaf>=self.leaves{return None}let z=Poseidon::zero_bytes();
        (0..STATE_TREE_HEIGHT).map(|level|{let sibling=(leaf>>level)^1;if sibling>(self.leaves-1)>>level{Some(z[level])}else{self.node(level,sibling)}}).collect()
    }
}
/// The root a path leads to, from a leaf at its place.
fn climb(leaf:&[u8;32],index:u64,path:&[[u8;32]])->[u8;32]{
    let mut hash=*leaf;
    for (level,sibling) in path.iter().enumerate(){hash=if (index>>level)&1==0{Poseidon::hashv(&[&hash,sibling]).unwrap()}else{Poseidon::hashv(&[sibling,&hash]).unwrap()};}
    hash
}
/// What the tree account keeps to go on from: its leaves, its root, and the subtree to the left at every level.
fn frontier(data:&[u8],tree:&Pubkey)->(u64,[u8;32],Vec<[u8;32]>){
    let mut b=data.to_vec();let mut t=TreeAccount::from_bytes(&mut b,tree.to_bytes()).expect("the pool's tree account");let u=t.utxo_tree();(u.next_index(),u.root(),u.subtrees.to_vec())
}
/// The place a root has among the roots the tree account keeps, the newest first. The pool keeps one root for every
/// slot in which its tree changed, five hundred of them. None: this is no root the account keeps.
fn root_place(data:&[u8],tree:&Pubkey,root:&[u8;32])->Option<u64>{
    let mut b=data.to_vec();let mut t=TreeAccount::from_bytes(&mut b,tree.to_bytes()).ok()?;let u=t.utxo_tree();
    let (newest,kept,room)=(usize::from(u.current_root_index()),usize::from(u.root_history_len),u.root_history.len());
    (0..kept.min(room)).map(|back|(newest+room-back)%room).find(|i|u16::try_from(*i).is_ok_and(|i|u.root_by_index(i).is_ok_and(|r|r==*root))).map(|i|i as u64)
}
/// The newest root of the tree of spent notes, as the tree account keeps it, and its place among the roots kept.
fn second_tree(data:&[u8],tree:&Pubkey)->Option<([u8;32],u16)>{
    let mut b=data.to_vec();let mut t=TreeAccount::from_bytes(&mut b,tree.to_bytes()).ok()?;let n=t.nullifier_tree();Some((n.get_root()?,u16::try_from(n.get_root_index()).ok()?))
}
/// Whether what an indexer says of a nullifier holds against the ledger: the nullifier lies between two neighbours
/// in the tree of spent notes; the leaf of those two is in that tree by the path given; and the root the path leads
/// to is the one the tree account keeps at the place named. An indexer that says anything else is not believed.
fn holds(p:&NonInclusionProof,nullifier:&[u8;32],data:&[u8],tree:&Pubkey)->bool{
    let (low,n,high)=(BigUint::from_bytes_be(&p.low_element),BigUint::from_bytes_be(nullifier),BigUint::from_bytes_be(&p.high_element));
    if p.leaf!=*nullifier||low>=n||n>=high||p.path.len()!=NULLIFIER_TREE_HEIGHT||p.merkle_context.tree.to_bytes()!=tree.to_bytes(){return false}
    let Ok(leaf)=Poseidon::hashv(&[&p.low_element,&p.high_element]) else{return false};
    let mut b=data.to_vec();let Ok(mut t)=TreeAccount::from_bytes(&mut b,tree.to_bytes()) else{return false};
    t.nullifier_tree().root_by_index(p.root_index)==Some(p.root)&&climb(&leaf,p.low_element_index,&p.path)==p.root
}
/// What the public is shown of a market: its valuation in lamports, which is its price times the whole supply, and
/// the state a quote is made from. Started with no digits to round to, the service shows the state as it is. Started
/// with some, it shows the valuation rounded down to so many digits, and the state is the one on the curve, or in
/// the pool, that this valuation stands for: nothing of the true state is in an answer but those digits.
#[derive(Clone,Copy)]
struct Shown{state:State,valuation:u128}
fn shown_of(s:&State,digits:u32)->Shown{
    let (x,y,_)=sides(s.x[0],s.x[1],s.phase);let exact=if x==0{0}else{y*wide(SUPPLY)/x};
    if digits==0{return Shown{state:*s,valuation:exact}}
    let mut unit=1u128;while exact/unit>=10u128.pow(digits){unit*=10;}
    let valuation=exact-exact%unit;Shown{state:state_of(s.phase,valuation),valuation}
}
/// The state a valuation stands for. On the curve the two sides of its product are STEEPNESS * reserve + a constant,
/// and their product is the one the curve began with. In the pool the sides are the reserves, and their product is
/// the one the pool began with when the curve was complete. No fee ledger is in it, and nothing of any trade.
fn state_of(phase:u64,valuation:u128)->State{
    let big=|n:u64|BigUint::from(n);let small=|n:BigUint|u64::try_from(n).unwrap_or(u64::MAX);
    let (steps,supply,graduation)=(big(STEEPNESS),big(SUPPLY),big(GRADUATION_VALUATION));let product=(&steps+1u32)*&supply*&graduation;
    if phase==CURVE{
        let y=(BigUint::from(valuation)*(&steps+1u32)*&graduation).sqrt().max(graduation.clone());let x=(&product/&y).max(supply.clone());
        State{x:[small((x-&supply)/&steps),small((y-&graduation)/&steps),0,0],phase,version:1}
    }else{
        let complete=&steps*big(GRADUATION_QUOTE)+&graduation;let base=((&product/&complete).max(supply.clone())-&supply)/&steps;let pool=base*big(GRADUATION_QUOTE);
        let quote=(BigUint::from(valuation)*&pool/&supply).sqrt();let base=if quote==BigUint::ZERO{pool.clone()}else{&pool/&quote};
        State{x:[small(base),small(quote),0,0],phase,version:1}
    }
}
/// One instruction as it stands in the record: its program, how deep it ran, its accounts and its data.
fn put_ix(out:&mut Vec<u8>,i:&ParsedInstruction){
    out.extend_from_slice(i.program_id.as_ref());out.extend_from_slice(&i.stack_height.to_le_bytes());out.extend_from_slice(&u32::try_from(i.accounts.len()).unwrap().to_le_bytes());
    for k in &i.accounts{out.extend_from_slice(k.as_ref());}out.extend_from_slice(&u32::try_from(i.data.len()).unwrap().to_le_bytes());out.extend_from_slice(&i.data);
}
/// What a block held for the service, as it stands in the record: each instruction with everything it invoked.
fn groups_bytes(groups:&[InstructionGroup])->Vec<u8>{
    let mut out=u32::try_from(groups.len()).unwrap().to_le_bytes().to_vec();
    for g in groups{out.extend_from_slice(&u32::try_from(g.inner.len()).unwrap().to_le_bytes());put_ix(&mut out,&g.outer);for i in &g.inner{put_ix(&mut out,i);}}
    out
}
fn groups_of_bytes(mut b:&[u8])->Option<Vec<InstructionGroup>>{
    fn take<'a>(b:&mut &'a [u8],n:usize)->Option<&'a [u8]>{if b.len()<n{return None}let (head,rest)=b.split_at(n);*b=rest;Some(head)}
    fn count(b:&mut &[u8])->Option<usize>{Some(u32::from_le_bytes(take(b,4)?.try_into().ok()?) as usize)}
    fn ix(b:&mut &[u8])->Option<ParsedInstruction>{
        let program=Pubkey::new_from_array(take(b,32)?.try_into().ok()?);let height=u32::from_le_bytes(take(b,4)?.try_into().ok()?);
        let accounts=(0..count(b)?).map(|_|Some(Pubkey::new_from_array(take(b,32)?.try_into().ok()?))).collect::<Option<Vec<_>>>()?;let n=count(b)?;
        Some(ParsedInstruction::new(program,accounts,take(b,n)?.to_vec(),height))
    }
    let groups=(0..count(&mut b)?).map(|_|{let inner=count(&mut b)?;Some(InstructionGroup{outer:ix(&mut b)?,inner:(0..inner).map(|_|ix(&mut b)).collect::<Option<Vec<_>>>()?})}).collect::<Option<Vec<_>>>()?;
    b.is_empty().then_some(groups)
}
/// The record of what the service read of the ledger: a file it only ever adds to. One line for where it began;
/// one for every block that held something for it, whole; one for a while in which there was nothing; and, of a
/// service that reads by names, one for each place at which its tree was the ledger's (HELD: it holds one byte,
/// 0 if the tree was held against the tree account there, 1 if every block up to there was read) and one where it
/// went back (REREAD: it holds the slot up to which every block is to be read, and how often in a row). Each line
/// is its length, its kind, its slot, what it holds, and a hash over all of that and the hash of the line before:
/// a line that was not written to its end, or that somebody changed, is no line of the record, and neither is
/// anything behind it.
struct Record{file:fs::File,chain:[u8;32],slot:u64}
const BEGAN:u8=0;const BLOCK:u8=1;const NOTHING:u8=2;const HELD:u8=3;const REREAD:u8=4;
/// The line of the record that begins at `at`, if it is whole and follows `chain`: its kind, its slot, what it
/// holds, its hash, and where the next line begins.
fn line_at<'a>(held:&'a [u8],at:usize,chain:&[u8;32])->Option<(u8,u64,&'a [u8],[u8;32],usize)>{
    let n=u32::from_le_bytes(held.get(at..at+4)?.try_into().ok()?) as usize;if n<9{return None}
    let line=held.get(at+4..at+4+n)?;let hash:[u8;32]=held.get(at+4+n..at+36+n)?.try_into().ok()?;
    (Sha256::hashv(&[chain,line]).ok()?==hash).then(||(line[0],n64(&line[1..9]),&line[9..],hash,at+36+n))
}
/// Only an incomplete final append following a verified prefix may be
/// truncated. Never trim a complete frame that failed its checksum or decode.
fn incomplete_record_tail(held: &[u8], at: usize) -> bool {
    if at == 0 || at >= held.len() { return false }
    let tail = &held[at..];
    if tail.len() < 4 { return true }
    let n = u32::from_le_bytes(tail[..4].try_into().unwrap()) as usize;
    if n < 9 || n.saturating_add(36) <= tail.len() { return false }
    match tail.get(4).copied() {
        None => true,
        Some(BLOCK) => n >= 13,
        Some(NOTHING) => n == 9,
        Some(HELD) => n == 10,
        Some(REREAD) => n == 18,
        _ => false,
    }
}

/// Private Linux work directory. All paths below are fixed service-owned names.
/// A state read failure must stop the process before it opens its control socket.
mod durable_files {
    use std::{fs::{self, File, OpenOptions}, io::{self, BufRead, BufReader, Read, Write},
              os::unix::fs::{DirBuilderExt, MetadataExt, OpenOptionsExt}, path::{Path, PathBuf}};
    use super::{ShieldedAddress, address_of, sound, unhex32};

    const FILES: [&str; 4] = ["record.bin", "journal.tsv", "addresses.txt", "claims.txt"];
    fn invalid() -> io::Error {
        io::Error::new(io::ErrorKind::InvalidData, "service state requires reconciliation")
    }

    pub(super) struct Folder {
        directory: File, // Dropping this handle releases the exclusive writer lock.
        path: PathBuf,
        fresh: bool,
    }
    impl Folder {
        pub(super) fn lock(work: &Path) -> io::Result<Self> {
            fs::DirBuilder::new().recursive(true).mode(0o700).create(work)?;
            let metadata = fs::symlink_metadata(work)?;
            if !metadata.is_dir() { return Err(invalid()) }
            let directory = File::open(work)?;
            directory.try_lock().map_err(|_| io::Error::other("service directory unavailable"))?;
            let current = directory.metadata()?;
            if (current.dev(), current.ino()) != (metadata.dev(), metadata.ino()) { return Err(invalid()) }
            let mut found = 0;
            for name in FILES {
                match fs::symlink_metadata(work.join(name)) {
                    Ok(_) => found += 1,
                    Err(e) if e.kind() == io::ErrorKind::NotFound => (),
                    Err(e) => return Err(e),
                }
            }
            if found != 0 && found != FILES.len() { return Err(invalid()) }
            // A crash during replacement may leave the old snapshot intact with
            // the next one beside it. Never guess which is safe to consume.
            for stage in [".addresses.txt.next", ".claims.txt.next"] {
                match fs::symlink_metadata(work.join(stage)) {
                    Err(e) if e.kind() == io::ErrorKind::NotFound => (),
                    _ => return Err(invalid()),
                }
            }
            let folder = Self { directory, path: work.to_path_buf(), fresh: found == 0 };
            if !folder.fresh {
                folder.private()?;
                let mut journal = BufReader::new(folder.existing("journal.tsv", false, false)?);
                let mut line = String::new();
                let mut seen = false;
                while journal.read_line(&mut line)? > 0 {
                    if !line.ends_with('\n') || line.split('\t').count() != 4 { return Err(invalid()) }
                    line.clear();
                    seen = true;
                }
                if !seen { return Err(invalid()) }
            }
            Ok(folder)
        }

        fn private(&self) -> io::Result<()> {
            let named = fs::symlink_metadata(&self.path)?;
            let held = self.directory.metadata()?;
            if !named.is_dir() || held.mode() & 0o7777 != 0o700 ||
                (named.dev(), named.ino()) != (held.dev(), held.ino()) { return Err(invalid()) }
            Ok(())
        }

        fn existing(&self, name: &str, write: bool, append: bool) -> io::Result<File> {
            self.private()?;
            let path = self.path.join(name);
            let named = fs::symlink_metadata(&path)?;
            if !named.is_file() || named.nlink() != 1 || named.mode() & 0o7777 != 0o600 ||
                named.uid() != self.directory.metadata()?.uid() { return Err(invalid()) }
            let mut options = OpenOptions::new();
            // Linux x86_64 O_NOFOLLOW and O_NONBLOCK. Also check the opened inode.
            #[cfg(all(target_os = "linux", target_arch = "x86_64"))]
            options.custom_flags(0o400000 | 0o4000);
            let file = options.read(true).write(write).append(append).open(path)?;
            let opened = file.metadata()?;
            if (named.dev(), named.ino()) != (opened.dev(), opened.ino()) ||
                opened.nlink() != 1 || opened.mode() != named.mode() { return Err(invalid()) }
            Ok(file)
        }

        fn create(&self, name: &str, data: &[u8]) -> io::Result<File> {
            self.private()?;
            let mut file = OpenOptions::new().create_new(true).read(true).write(true)
                .mode(0o600).open(self.path.join(name))?;
            file.write_all(data)?;
            file.sync_all()?;
            Ok(file)
        }

        pub(super) fn record(&mut self) -> io::Result<(File, Vec<u8>)> {
            if self.fresh {
                // No partial initialization is treated as an empty market on restart.
                for name in &FILES[1..] { self.create(name, &[])?; }
                let file = self.create("record.bin", &[])?;
                self.directory.sync_all()?;
                let parent = self.path.parent().filter(|p| !p.as_os_str().is_empty()).unwrap_or(Path::new("."));
                File::open(parent)?.sync_all()?;
                self.fresh = false;
                return Ok((file, Vec::new()))
            }
            let mut file = self.existing("record.bin", true, false)?;
            let mut data = Vec::new();
            file.read_to_end(&mut data)?;
            if data.is_empty() || file.metadata()?.len() != data.len() as u64 { return Err(invalid()) }
            Ok((file, data))
        }

        pub(super) fn snapshot(&self, name: &str, data: &[u8]) -> io::Result<()> {
            if !matches!(name, "addresses.txt" | "claims.txt") { return Err(invalid()) }
            self.existing(name, false, false)?;
            let stage = format!(".{name}.next");
            self.create(&stage, data)?;
            fs::rename(self.path.join(stage), self.path.join(name))?;
            self.directory.sync_all()
        }

        fn lines(&self, name: &str) -> io::Result<String> {
            let mut text = String::new();
            if self.fresh { return Ok(text) }
            self.existing(name, false, false)?.read_to_string(&mut text)?;
            if !text.is_empty() && !text.ends_with('\n') { return Err(invalid()) }
            Ok(text)
        }

        pub(super) fn registrations(&self) -> io::Result<Vec<ShieldedAddress>> {
            let mut entries = Vec::new();
            for line in self.lines("addresses.txt")?.lines() {
                if !line.bytes().all(|c| c.is_ascii_hexdigit()) { return Err(invalid()) }
                let address = address_of(line).filter(sound).ok_or_else(invalid)?;
                if entries.contains(&address) { return Err(invalid()) }
                entries.push(address);
            }
            Ok(entries)
        }

        pub(super) fn claims(&self) -> io::Result<Vec<([u8; 32], bool)>> {
            let mut entries = Vec::new();
            for line in self.lines("claims.txt")?.lines() {
                let (mint, payee) = line.split_once(' ').ok_or_else(invalid)?;
                if !mint.bytes().all(|c| c.is_ascii_hexdigit()) { return Err(invalid()) }
                let platform = match payee { "platform" => true, "creator" => false, _ => return Err(invalid()) };
                let entry = (unhex32(mint).ok_or_else(invalid)?, platform);
                if entries.contains(&entry) { return Err(invalid()) }
                entries.push(entry);
            }
            Ok(entries)
        }

        pub(super) fn journal(&self, kind: &str, slot: u64, detail: &str, answer: &str) -> io::Result<()> {
            // Journal only the outcome of an HTTP request. A prover or upstream
            // RPC error may include sensitive context, so omit free-form reasons.
            let outcome = if kind == "asked" { answer.split_ascii_whitespace().next().unwrap_or("-") }
                          else { answer.split(" why=").next().unwrap_or("-") };
            if [kind, detail, outcome].iter().any(|s| s.chars().any(char::is_control)) { return Err(invalid()) }
            let line = format!("{kind}\t{slot}\t{detail}\t{outcome}\n");
            let mut file = self.existing("journal.tsv", false, true)?;
            file.write_all(line.as_bytes())?;
            file.sync_all()
        }
    }
}
#[cfg(test)]
mod durable_storage {
    use super::*;
    use std::{io::Write, os::unix::fs::{MetadataExt, PermissionsExt, symlink},
              sync::atomic::{AtomicUsize, Ordering}};
    use durable_files::Folder;

    struct Scratch(PathBuf);
    impl Scratch {
        fn new() -> Self {
            static NEXT: AtomicUsize = AtomicUsize::new(0);
            let dir = std::env::temp_dir().join(format!("storage-{}-{}", std::process::id(),
                NEXT.fetch_add(1, Ordering::Relaxed)));
            assert!(!dir.exists());
            Self(dir)
        }
        fn start(&self) -> Folder {
            let mut store = Folder::lock(&self.0).unwrap();
            let (mut file, bytes) = store.record().unwrap();
            assert!(bytes.is_empty());
            let frame = beginning();
            file.write_all(&frame).unwrap();
            file.sync_all().unwrap();
            store.journal("start", 0, "test", "-").unwrap();
            store
        }
    }
    impl Drop for Scratch {
        fn drop(&mut self) { fs::remove_dir_all(&self.0).unwrap(); }
    }
    fn beginning() -> Vec<u8> {
        let line = [0u8; 9];
        let mut frame = 9u32.to_le_bytes().to_vec();
        frame.extend_from_slice(&line);
        frame.extend_from_slice(&Sha256::hashv(&[&[0; 32], &line]).unwrap());
        frame
    }

    #[test]
    fn snapshots_survive_restart_and_exclude_a_second_writer() {
        let dir = Scratch::new();
        let store = dir.start();
        assert!(Folder::lock(&dir.0).is_err());
        let address = wallet([59; 32]).address;
        store.snapshot("addresses.txt", format!("{}\n", hex(&address.to_bytes())).as_bytes()).unwrap();
        store.snapshot("claims.txt", format!("{} creator\n{} platform\n", hex(&[8; 32]), hex(&[8; 32])).as_bytes()).unwrap();
        for entry in fs::read_dir(&dir.0).unwrap() {
            assert_eq!(entry.unwrap().metadata().unwrap().mode() & 0o777, 0o600);
        }
        drop(store);
        let mut restarted = Folder::lock(&dir.0).unwrap();
        assert_eq!(restarted.record().unwrap().1, beginning());
        assert!(restarted.registrations().unwrap() == vec![address]);
        assert_eq!(restarted.claims().unwrap(), vec![([8; 32], false), ([8; 32], true)]);
        restarted.snapshot("claims.txt", b"").unwrap();
        assert!(restarted.claims().unwrap().is_empty());
    }

    #[test]
    fn failed_replacement_preserves_old_state_and_stops() {
        let dir = Scratch::new();
        let store = dir.start();
        let previous = format!("{} creator\n", hex(&[1; 32]));
        store.snapshot("claims.txt",previous.as_bytes()).unwrap();
        fs::write(dir.0.join(".claims.txt.next"), b"unfinished").unwrap();
        assert!(store.snapshot("claims.txt",b"").is_err());
        assert_eq!(fs::read_to_string(dir.0.join("claims.txt")).unwrap(),previous);
        drop(store);
        assert!(Folder::lock(&dir.0).is_err());
    }

    #[test]
    fn reject_invalid_entries_and_partial_restore() {
        let dir = Scratch::new();
        let store = dir.start();
        let prefix = hex(&[4; 32]);
        for data in [format!("{prefix} other\n"), format!("{prefix} platform"),
                     format!("{prefix} creator\n{prefix} creator\n")] {
            store.snapshot("claims.txt",data.as_bytes()).unwrap();
            assert!(store.claims().is_err());
        }
        store.snapshot("addresses.txt",b"invalid\n").unwrap();
        assert!(store.registrations().is_err());
        drop(store);
        fs::remove_file(dir.0.join("record.bin")).unwrap();
        assert!(Folder::lock(&dir.0).is_err());
    }

    #[test]
    fn reject_linked_or_public_state() {
        let dir = Scratch::new();
        let store = dir.start();
        let claims = dir.0.join("claims.txt");
        fs::set_permissions(&claims,fs::Permissions::from_mode(0o644)).unwrap();
        assert!(store.claims().is_err());
        fs::remove_file(&claims).unwrap();
        symlink("addresses.txt",&claims).unwrap();
        assert!(store.claims().is_err());
        fs::remove_file(&claims).unwrap();
        fs::hard_link(dir.0.join("addresses.txt"),&claims).unwrap();
        assert!(store.claims().is_err());
        assert!(store.registrations().is_err());
    }

    #[test]
    fn journal_keeps_actions_and_omits_request_details() {
        let dir = Scratch::new();
        let store = dir.start();
        store.journal("asked",3,"/quote","QUOTE out=55 price=42").unwrap();
        store.journal("turn",4,"by=door","handed_in=fill-8-v2-s4").unwrap();
        store.journal("flight",4,"fill-8-v2-s4","not_landed=fill-8-v2-s4 why=private").unwrap();
        let path = dir.0.join("journal.tsv");
        let text = fs::read_to_string(&path).unwrap();
        assert!(text.contains("/quote\tQUOTE\n") && text.contains("handed_in=fill-8-v2-s4"));
        assert!(!text.contains("out=") && !text.contains("price=") && !text.contains("private"));
        drop(store);
        fs::write(path,b"unfinished").unwrap();
        assert!(Folder::lock(&dir.0).is_err());
    }

    #[test]
    fn distinguish_torn_tail_from_complete_corruption() {
        let mut bytes = beginning();
        let at = bytes.len();
        assert!(line_at(&bytes,0,&[0;32]).is_some());
        bytes.extend_from_slice(&[9,0,0]);
        assert!(incomplete_record_tail(&bytes,at));
        bytes.extend_from_slice(&[0,NOTHING]);
        assert!(incomplete_record_tail(&bytes,at));
        bytes.extend_from_slice(&[0;40]);
        assert!(!incomplete_record_tail(&bytes,at));
        assert!(!incomplete_record_tail(&bytes,0));
    }
}

/// A delivery that is on its way: the transaction as the node took it, the market it is for as the ledger held it
/// when the transaction was handed in, and the last slot it can land in as it was meant.
struct Flying{flight:Flight,market:Pubkey,before:Option<(Pubkey,u64,Vec<u8>)>,last:u64}
/// What a turn came to: it is over, with its answer; or a delivery is on its way, with what the turn has said so
/// far, the delivery's name, and whether it pays the fee ledger that was asked for first.
enum Turn{Over(String),Flying{said:Vec<String>,name:String,flying:Flying,claim:bool}}
struct Link{node:Node}
impl Link{
    /// The newest slot the ledger has confirmed.
    fn slot(&mut self)->u64{self.node.slot()}
    /// An account as the ledger holds it: owner, lamports, data. None for an address nothing was ever sent to.
    fn account(&mut self,key:&Pubkey)->Option<(Pubkey,u64,Vec<u8>)>{self.node.account(key)}
    /// The number the pool's registry holds for a mint, as the ledger held it at `slot` or later. None for a mint
    /// the pool has not registered. A node that stays behind that slot for a minute gives no answer the service
    /// can work with, and ends the process as any such node does.
    fn number(&mut self,pool:&Pubkey,mint:&[u8;32],slot:u64)->Option<u64>{
        let key=registry_of(mint);
        for _ in 0..600{
            let (seen,account)=self.node.account_at(&key);
            if seen<slot{std::thread::sleep(Duration::from_millis(100));continue}
            let (owner,_,data)=account?;return number_in(pool,mint,&owner,&data)
        }
        panic!("the node stayed behind slot {slot} for a minute")
    }
    /// Persist the exact signed intent before submission. No retry on uncertainty.
    fn hand_in(&mut self,signer:&[u8;32],ix:&Instruction,market:&Pubkey,last:u64)->Result<Flying,String>{
        let before=self.node.account(market);
        let head=self.node.must("getLatestBlockhash",json!([{"commitment":"confirmed"}]));
        let recent=b58_32(&head["value"]["blockhash"]).expect("recent blockhash");
        let height=head["value"]["lastValidBlockHeight"].as_u64().expect("last valid block height");
        let flight=self.node.hand_in_guarded(&signed(signer,ix,&recent),market,last,height)?;
        Ok(Flying{flight,market:*market,before,last})
    }
    fn look(&mut self,f:&mut Flying)->Option<Result<u64,String>>{
        self.node.look(&mut f.flight)
    }
}
/// A market as the service follows it: where on the ledger it was created, every note deposited for its address
/// whose body is a blinding (its creator's two are among them), and the leaf of its first reserve note; its fee
/// tier and its config as its account holds them; how many doors have passed for it; the state the last of them
/// left it in, if the master's key opens what that door published; and what the public is shown of it.
struct Listing{market:Market,creator_wallet:Pubkey,created:usize,creation:Vec<WalletUtxo>,reserve_leaf:Option<u64>,bps:u64,config:Vec<u8>,doors:u64,state:Option<State>,shown:Option<Shown>}
/// What a listing's account says now, and what the service's key opens of it.
struct Opened{config:[Field;8],bps:u64,state:State,salt:Field,notes:Vec<WalletUtxo>}
/// An order the service can read: where it stands on the ledger, whose market it is for, its note and its terms.
struct Booked{seq:(usize,usize),listing:usize,note:WalletUtxo,order:Order}
/// A note the service's key opens, that carries terms, and that commits to an address the service does not know.
struct Unread{seq:(usize,usize),index:u64,slot:Slot,commitment:[u8;32]}
/// Why a transition was not prepared: the relation refuses it, which is the transition's own fault and will not
/// change; or something the service depends on failed, which may.
enum Fault{Refused,Failed(String)}
/// (`refund` is the folder of the refund relation, as `circuit` is that of the market relation; `kept_back` holds
/// the lapsed orders whose refund the relation refuses: this service does not try them again.)
struct Service{master:[u8;32],me:Wallet,platform:ShieldedAddress,xark:PathBuf,circuit:PathBuf,refund:PathBuf,work:PathBuf,least_fee:u64,e:Env,prover:ProverClient,
    files:durable_files::Folder,registered:Vec<ShieldedAddress>,
    tree:Leaves,first:Tree,record:Option<Record>,checked:bool,names:bool,exact:u64,backs:u8,place:Option<(u64,[u8;32],u64)>,places:Vec<(u64,[u8;32],u64)>,indexer:Option<SprIndexer>,doubt:Option<&'static str>,step:u64,digits:u32,stepped:u64,cursor:usize,listings:Vec<Listing>,book:Vec<Booked>,unread:Vec<Unread>,known:Vec<ShieldedAddress>,claims:Vec<([u8;32],bool)>,numbers:BTreeMap<[u8;32],u64>,
    spent:HashSet<[u8;32]>,set_aside:HashSet<[u8;32]>,kept_back:HashSet<[u8;32]>,proofs:u64,at:u64,turned:u64,idle:u64}
impl Service{
    #[allow(clippy::too_many_arguments)]
    fn new(master:[u8;32],platform:ShieldedAddress,xark:PathBuf,circuit:PathBuf,refund:PathBuf,work:PathBuf,least_fee:u64,step:u64,digits:u32,indexer:Option<SprIndexer>,names:bool)->Self{
        let files=durable_files::Folder::lock(&work).expect("cannot acquire intact service state");
        let registered=files.registrations().expect("invalid address inventory");
        let claims=files.claims().expect("invalid claim inventory");
        let me=wallet(service_identity(&master));
        let mut s=Service{master,me,platform,xark,circuit,refund,work,least_fee,e:env(),prover:local_prover(),tree:Leaves::empty(),first:Tree::new(),record:None,checked:false,names,exact:0,backs:0,place:None,places:Vec::new(),indexer,doubt:None,step,digits,stepped:0,cursor:0,listings:vec![],book:vec![],unread:vec![],known:vec![platform],claims:vec![],numbers:BTreeMap::new(),
            files,registered,spent:HashSet::new(),set_aside:HashSet::new(),kept_back:HashSet::new(),proofs:0,at:0,turned:0,idle:0};
        // What no ledger holds: the addresses given to the service, and the payments asked for.
        for &address in &s.registered { if !s.known.contains(&address) { s.known.push(address); } }
        s.claims=claims;
        s
    }
    /// The record of what the service read of the ledger. A life that finds one reads it through, line by line, as
    /// it would read the blocks themselves, and asks its node only for what came after. A life that finds none
    /// begins one: at the slot it is told, with a tree that holds nothing, which is right for a ledger whose pool
    /// was empty before that slot; or, told `now`, with the tree as the ledger holds it at this moment. Then
    /// nothing from before concerns it: no market, no order, no note.
    fn begin(&mut self,link:&mut Link,first:&str){
        let (mut file,held)=self.files.record().expect("invalid ledger record");
        let (mut at,mut chain,mut slot)=(0,[0u8;32],0);
        while let Some((kind,of,holds,hash,next))=line_at(&held,at,&chain){
            match (kind,at){
                (BEGAN,0)=>if !holds.is_empty(){
                    if holds.len()!=40+32*STATE_TREE_HEIGHT { break }
                    let leaves=n64(&holds[..8]);let root:[u8;32]=holds[8..40].try_into().unwrap();
                    self.tree=Leaves::new(leaves,root,holds[40..].chunks(32).map(|c|c.try_into().unwrap()).collect());
                },
                (BLOCK,1..)=>{let Some(groups)=groups_of_bytes(holds) else{break};self.number(link,of,&groups);self.block(of,&groups);}
                (NOTHING,1..) if holds.is_empty()=>{}
                (HELD,1..)=>{if holds==[0]{self.backs=0;}else if holds!=[1]{break}}
                (REREAD,1..)=>{if holds.len()!=9{break}self.exact=n64(&holds[..8]);self.backs=holds[8];}
                _=>break,
            }
            // A place the record can be cut back to: where it began, and wherever its tree was the ledger's.
            if kind==BEGAN||kind==HELD{self.place_at((next as u64,hash,of));}
            (at,chain,slot)=(next,hash,of);
        }
        if at < held.len() {
            if !incomplete_record_tail(&held,at) {
                eprintln!("invalid complete ledger record, reconciliation required");std::process::exit(3);
            }
            file.set_len(at as u64).and_then(|_|file.sync_all()).expect("record repair");
        }
        {use std::io::Seek as _;file.seek(std::io::SeekFrom::End(0)).expect("the record");}
        self.record=Some(Record{file,chain,slot});
        if at==0{
            if first=="now"{
                let (seen,account)=link.node.account_at(&self.e.tree);let (leaves,root,left)=frontier(&account.expect("the pool's tree account").2,&self.e.tree);
                let mut holds=leaves.to_le_bytes().to_vec();holds.extend_from_slice(&root);for l in &left{holds.extend_from_slice(l);}
                self.tree=Leaves::new(leaves,root,left);self.keep(BEGAN,seen,&holds);
            }else{self.keep(BEGAN,first.parse::<u64>().expect("the first slot to read, or `now`").saturating_sub(1),&[]);}
        }
        if self.place.is_none(){self.mark();}
        link.node.next=self.record.as_ref().unwrap().slot+1;
    }
    /// The end of the record as it stands is a place it can be cut back to.
    fn mark(&mut self){let r=self.record.as_ref().expect("the record");self.place_at((r.file.metadata().expect("the record").len(),r.chain,r.slot));}
    /// A place the record can be cut back to: how long the record is there, what its lines chain to, and its slot.
    /// The last one is where a tree that is not the ledger's is cut back to. The last one before a slot is where
    /// the record is cut back to when the node names a transaction of that slot late. A node is found out if it
    /// is late by WINDOW slots or less, so the places of that many slots are kept, and one that is older.
    fn place_at(&mut self,p:(u64,[u8;32],u64)){
        self.place=Some(p);self.places.push(p);
        while self.places.len()>2&&self.places[1].2+WINDOW<p.2{self.places.remove(0);}
    }
    /// (By names.) What the node named is not what the ledger holds: less, so that the tree read is not the
    /// ledger's; or late, a transaction of a slot the service had read already (`late`: that slot). The record
    /// is cut back to the last place at which the tree read was the ledger's -- to the last such place before
    /// the slot of a late transaction --, a line says that every block from there up to this look is to be read,
    /// and this life ends: the next one reads them.
    fn back(&mut self,late:Option<u64>)->!{
        let (len,chain,slot)=match late{
            Some(of)=>*self.places.iter().rev().find(|p|p.2<of).unwrap_or(&self.places[0]),
            None=>self.place.expect("where the record began"),
        };
        let (now,backs)=(self.at,self.backs+1);
        {use std::io::Seek as _;let r=self.record.as_mut().expect("the record");r.file.set_len(len).expect("the record");r.file.seek(std::io::SeekFrom::End(0)).expect("the record");(r.chain,r.slot)=(chain,slot);}
        let mut holds=now.to_le_bytes().to_vec();holds.push(backs);self.keep(REREAD,slot,&holds);
        match late{
            Some(of)=>{
                self.note("back",now,&format!("to={slot} every_block_to={now} in_a_row={backs} late={of}"),"the_node_named_a_transaction_late");
                eprintln!("the node of this service named a transaction of slot {of} only after the service had read that slot: it goes back to slot {slot} and ends; started again, it reads every block from there to slot {now}");
            }
            None=>{
                self.note("back",now,&format!("to={slot} every_block_to={now} in_a_row={backs}"),"the_node_named_less_than_the_ledger_holds");
                eprintln!("the tree this service read by what its node named is not the ledger's: it goes back to slot {slot} and ends; started again, it reads every block from there to slot {now}");
            }
        }
        std::process::exit(4);
    }
    /// One more line of the record, written to its end before anything is done with what it holds.
    fn keep(&mut self,kind:u8,slot:u64,holds:&[u8]){
        use std::io::Write as _;let r=self.record.as_mut().expect("the record");
        let mut line=vec![kind];line.extend_from_slice(&slot.to_le_bytes());line.extend_from_slice(holds);let hash=Sha256::hashv(&[&r.chain,&line]).unwrap();
        let mut whole=u32::try_from(line.len()).unwrap().to_le_bytes().to_vec();whole.extend_from_slice(&line);whole.extend_from_slice(&hash);
        r.file.write_all(&whole).and_then(|_|r.file.sync_all()).expect("the record");(r.chain,r.slot)=(hash,slot);
    }
    /// The pool's number for the token of every market a block creates, before the block is read. The service
    /// asks its node for the pool's registry account of the mint when it reads that a market was created, from
    /// its node or from its record, and once more if it reads that the pool was asked to register the mint of a
    /// market that had no number. What the node says must be of the slot of that block or later: the pool writes
    /// a registry account once and never again, so nothing later takes a number away or changes it. A mint the
    /// pool has not registered has no account in the pool: nothing of it can be deposited, its market cannot be
    /// opened, and no note names it.
    fn number(&mut self,link:&mut Link,slot:u64,groups:&[InstructionGroup]){
        let mut wanted:Vec<[u8;32]>=vec![];
        for ix in groups.iter().flat_map(|g|std::iter::once(&g.outer).chain(&g.inner)){
            let mint=if ix.program_id==self.e.app&&ix.data.first()==Some(&4)&&ix.accounts.len()==5{ix.accounts[2].to_bytes()}
                else if ix.program_id==self.e.spp&&ix.data.first()==Some(&tag::CREATE_SPL_INTERFACE)&&ix.accounts.len()==8&&self.listing_of(&ix.accounts[4].to_bytes()).is_some(){ix.accounts[4].to_bytes()}
                else{continue};
            if !self.numbers.contains_key(&mint)&&!wanted.contains(&mint){wanted.push(mint);}
        }
        for mint in wanted{
            let Some(n)=link.number(&self.e.spp,&mint,slot) else{continue};self.numbers.insert(mint,n);
            if let Some(l)=self.listing_of(&mint){self.listings[l].market.mint=token_of(&mint,n);}
        }
    }
    /// What a block held for the service: each instruction in which the pool or the GHOST program ran takes the
    /// next place in the service's order of things. What the public is shown is fixed before the block is read,
    /// if a step has ended since the block before it.
    fn block(&mut self,slot:u64,groups:&[InstructionGroup]){
        self.show(slot.saturating_sub(1)/self.step);
        for g in groups{let seq=self.cursor;self.cursor+=1;self.read(seq,g);}
    }
    /// The public is shown each market as it stood when the last step ended. A step is so many slots, counted from
    /// the first slot of the ledger: whoever follows the ledger with the same step shows the same.
    fn show(&mut self,step:u64){
        if step<=self.stepped{return}self.stepped=step;let digits=self.digits;
        for l in &mut self.listings{if let Some(s)=&l.state{l.shown=Some(shown_of(s,digits));}}
    }
    /// A market door passed. The state it left the market in is opened from what the door published, laid out as
    /// the market's account publishes it and opened the same way: with the pool key the master gives for that
    /// version, and accepted only if it recomputes the state hash and both reserve notes. A market's first view is
    /// the state it is opened in, which anybody can name.
    fn passed(&mut self,l:usize,door:&ParsedInstruction,pool:&ParsedInstruction,first:u64){
        let li=&mut self.listings[l];li.doors+=1;li.state=None;
        let fresh=match door.data.first(){Some(24)=>door.data.get(1..1+FRESH),Some(8)=>door.data.get(33..33+FRESH),_=>None};
        let (Some(fresh),Ok(x))=(fresh,TransactIxData::deserialize(&pool.data[1..])) else{return};if li.config.len()!=256||x.outputs.len()<2{return}
        let mut s=vec![0u8;FIELDS*32];let at=|i:usize|32*i..32*i+32;
        s[..256].copy_from_slice(&li.config);s[at(AT_SUCCESSOR)].copy_from_slice(&fresh[..32]);s[32*(AT_PHASE+1)]=fresh[32];s[at(AT_VERSION)][..8].copy_from_slice(&(li.doors-1).to_le_bytes());
        s[at(AT_ANCHORS+2)].copy_from_slice(&rev(&x.outputs[0].utxo_hash));s[at(AT_ANCHORS+3)].copy_from_slice(&rev(&x.outputs[1].utxo_hash));s[at(AT_TX)].copy_from_slice(&rev(&x.private_tx_hash));
        s[at(AT_KEY+1)].copy_from_slice(&fresh[49..81]);s[32*AT_CHECKPOINT..32*(AT_CHECKPOINT+7)].copy_from_slice(&fresh[81..305]);
        let key=service_pool_key(&self.master,&li.market.solana.to_bytes(),li.doors);let market=li.market.clone();
        let Some((reserves,_,_))=guarded(||reopen(&s,key,&market,first)) else{return};
        let state=State{x:reserves,phase:u64::from(fresh[32]),version:li.doors};li.state=Some(state);if li.doors==1{li.shown=Some(shown_of(&state,self.digits));}
    }
    /// Sync each event before handing a response back to the caller.
    fn note(&self,kind:&str,slot:u64,detail:&str,answer:&str){
        self.files.journal(kind,slot,detail,answer).expect("unable to sync journal");
    }
    fn keep_claims(&self){let data=self.claims.iter().map(|(m,p)|format!("{} {}\n",hex(m),if *p{"platform"}else{"creator"})).collect::<String>();self.files.snapshot("claims.txt",data.as_bytes()).expect("unable to sync claims");}
    /// The assets a note the service reads can name: SOL, and the token of every market whose mint the pool numbered.
    fn mints(&self)->Vec<Mint>{std::iter::once(Mint::SOL).chain(self.listings.iter().map(|l|l.market.mint).filter(|m|m.asset_id!=0)).collect()}
    fn listing_of(&self,mint:&[u8;32])->Option<usize>{self.listings.iter().position(|l|l.market.base==*mint)}
    /// An opened note that carries terms is an order of the market whose address owns it, for the first address the
    /// service knows that the note commits to. Only a market created before the note counts: what the service reads
    /// depends on the ledger and on the addresses it was given, and on nothing else.
    fn recognise(&self,slot:&Slot,commitment:&[u8;32],index:u64,seq:usize)->Option<(usize,WalletUtxo,Order)>{
        let terms=slot.terms.as_ref()?;let key=market_key();
        for (i,l) in self.listings.iter().enumerate(){if l.created>=seq{continue}
            for a in &self.known{
                let found=guarded(||{let order=Order::read(terms,a)?;let n=note(&l.market.address,Some(&key),slot.mint,slot.amount,index,slot.blinding,Some(&order));(n.utxo_hash==*commitment).then_some((n,order))});
                if let Some((n,order))=found{return Some((i,n,order))}
            }
        }
        None
    }
    /// An order is kept if its note is unspent and holds the asset its side pays with: lamports for a buy, the
    /// market's token for a sale. Any other order note can only be paid back.
    fn book_order(&mut self,seq:(usize,usize),listing:usize,note:WalletUtxo,order:Order)->bool{
        let pays_with=if order.side==SIDE_BUY{Mint::SOL}else{self.listings[listing].market.mint};
        let keep=note.utxo.asset==pays_with&&!self.spent.contains(&note.nullifier)&&!self.book.iter().any(|b|b.note.utxo_hash==note.utxo_hash);
        if keep{self.book.push(Booked{seq,listing,note,order});}keep
    }
    /// A shielded address the service did not know: orders that were waiting for it can be read now. Returns how
    /// many were.
    fn learn(&mut self,a:ShieldedAddress)->usize{
        if !self.known.contains(&a){self.known.push(a);}
        let waiting=std::mem::take(&mut self.unread);let mut read=0;
        for u in waiting{match self.recognise(&u.slot,&u.commitment,u.index,u.seq.0){Some((l,n,order))=>{if self.book_order(u.seq,l,n,order){read+=1;}}None=>self.unread.push(u)}}
        read
    }
    /// One instruction of a transaction that succeeded, with everything it invoked. The tree is followed from what
    /// the pool recorded of each change, whoever asked the pool for it. What is read beyond that is the ring's own
    /// business and somebody else's bytes, and a reading that fails found nothing.
    fn read(&mut self,seq:usize,g:&InstructionGroup){
        // A market is created: the service follows every market whose address is the program address of its mint.
        for ix in std::iter::once(&g.outer).chain(&g.inner){
            if ix.program_id!=self.e.app||ix.data.first()!=Some(&4)||ix.accounts.len()!=5{continue}
            let mint=ix.accounts[2].to_bytes();let m=market_at(&mint,&self.me.address,self.numbers.get(&mint).copied().unwrap_or(0));
            if m.solana!=ix.accounts[0]||self.listing_of(&mint).is_some(){continue}
            // Its fee tier and its config, as the program writes them into its account: the creator's owner hash is
            // in the instruction, the platform's is the one this service was started with.
            let bps=ix.data.get(1..3).map_or(0,|b|u64::from(u16::from_le_bytes([b[0],b[1]])));
            let config=guarded(||Some(config_of(&m,bps,fe_of(ix.data.get(3..35)?,0),field(&self.platform.owner_hash().ok()?)).into_iter().flat_map(le).collect::<Vec<u8>>())).unwrap_or_default();
            self.listings.push(Listing{market:m,creator_wallet:ix.accounts[1],created:seq,creation:vec![],reserve_leaf:None,bps,config,doors:0,state:None,shown:None});
        }
        // A change this service cannot read is a change it cannot follow: the tree it holds stays behind the
        // ledger's, and it prepares nothing until somebody looks.
        let Some(changes)=changes_of(&self.e.spp,g) else{return};let tree=self.e.tree.to_bytes();
        for c in &changes{
            // Notes of this tree that were spent, whoever spent them.
            for i in &c.event.inputs{if i.tree==tree{self.spent.insert(i.nullifier);self.book.retain(|b|b.note.nullifier!=i.nullifier);}}
            if c.event.output_tree!=tree||c.event.first_output_leaf_index!=self.tree.leaves{continue}
            let first=self.tree.leaves;for o in &c.event.outputs{self.tree.append(&o.utxo_hash);}
            match c.pool.data[0]{
                // A deposit into the ring of GHOST: an entry whose body the service's key opens is a note of a
                // creation or an order. The pool's record names the ring of each note.
                tag::RING_DEPOSIT=>for (j,o) in c.event.outputs.iter().enumerate(){
                    let Ok(en)=decode_encrypted_ring_deposit_output_data(&o.data) else{continue};if en.ring_program_id!=RING{continue}
                    let index=first+j as u64;let entry=Entry{amount:en.amount,ring_data_hash:&en.ring_data_hash,owner_utxo:&en.owner_utxo_hash,body:&en.encrypted};
                    let mint=if en.asset==[0;32]{Mint::SOL}else{token_of(&en.asset,self.numbers.get(&en.asset).copied().unwrap_or(0))};
                    let Some(plain)=guarded(||open_entry(&self.me.keys,&entry)) else{continue};
                    for l in 0..self.listings.len(){
                        if self.listings[l].created>=seq{continue}let address=self.listings[l].market.address;
                        if let Some(n)=guarded(||scan_creation(&plain,&address,mint,&entry,index)){self.listings[l].creation.push(n);}
                        else if let Some((n,order))=guarded(||scan_deposit(&plain,&address,mint,&entry,index)){self.book_order((seq,j),l,n,order);self.learn(order.pay);}
                    }
                },
                // A pool transaction the GHOST program asked for. What the program was asked says which:
                tag::RING_TRANSACT=>{let Some(by)=c.by.filter(|p|p.program_id==self.e.app) else{continue};
                    match by.data.first(){
                        // owners moved their notes: one of the outputs may be an order;
                        Some(3)=>{let Ok(x)=TransactIxData::deserialize(&c.pool.data[1..]) else{continue};let mints=self.mints();
                            for (j,o) in x.outputs.iter().enumerate(){
                                let index=first+j as u64;let Some(slot)=guarded(||open_slot(&self.me.keys,&mints,&x,j)) else{continue};
                                match self.recognise(&slot,&o.utxo_hash,index,seq){Some((l,n,order))=>{self.book_order((seq,j),l,n,order);}None=>if slot.terms.is_some(){self.unread.push(Unread{seq:(seq,j),index,slot,commitment:o.utxo_hash});}}
                            }}
                        // a market door passed, with its payload or with a stage: the first two outputs are the
                        // market's new reserve notes.
                        Some(8|24)=>{let market=by.accounts.first().copied();if let Some(l)=self.listings.iter().position(|l|Some(l.market.solana)==market){self.listings[l].reserve_leaf=Some(first);self.passed(l,by,c.pool,first);}}
                        _=>{}
                    }}
                _=>{}
            }
        }
    }
    /// Reads the blocks the ledger has confirmed since the last look, and says which slot is the newest of them:
    /// that is the slot the service works at. An instruction counts if the pool or the GHOST program ran in it.
    /// What a block holds of such instructions is written into the record, whole, and then read: a life that ends
    /// between the two finds it in the record.
    /// Once in a life the tree it has read is held against the ledger's: the tree account is asked for before the
    /// blocks are, and when every block up to the slot of that answer is read, the service's tree must be the tree
    /// the account held: as many leaves, under the same root.
    /// By names the tree is held against the ledger's at every look, not once in a life; an answer for the tree
    /// account from before the slot the record stands at says nothing, and is not used. And by names there are
    /// two readings in a look: every block up to the slot a life that went back wrote down, if there is one; then
    /// what the node names of the pool and of the GHOST program. If it names, among them, a transaction of a slot
    /// this life has read by names already, the node was late with it: back, as for a tree that is not the
    /// ledger's, but to a place before that slot.
    fn sync(&mut self,link:&mut Link)->u64{
        if self.names{self.checked=false;}
        let held=if self.checked{None}else{let (seen,account)=link.node.account_at(&self.e.tree);account.filter(|_|!self.names||seen>=self.record.as_ref().unwrap().slot).map(|a|(seen,frontier(&a.2,&self.e.tree)))};
        let now=link.slot();self.at=now;let again=self.names&&link.node.next<=self.exact;
        for reading in 0..2{
            let read=match (reading,self.names){
                (0,false)=>link.node.blocks(now),
                (0,true) if again=>link.node.blocks(now.min(self.exact)),
                (1,true) if link.node.next<=now=>link.node.named_blocks(now,&[self.e.spp,self.e.app]),
                _=>vec![],
            };
            // (By names.) A transaction of a slot read already, named only now: nothing of this look is read.
            if let Some(of)=link.node.late.take(){
                if self.backs<2{self.back(Some(of))}
                self.note("stop",now,"record","its_node_named_a_transaction_late_the_third_time_in_a_row");
                eprintln!("the node of this service named a transaction of slot {of} only after the service had read that slot, the third time in a row; its record in {} cannot follow this node; it stops",self.work.display());std::process::exit(3);
            }
            let mut read=read.into_iter().peekable();
            while let Some((slot,mut groups))=read.next(){
                while read.peek().is_some_and(|(next,_)|*next==slot){groups.extend(read.next().unwrap().1);}
                groups.retain(|g|std::iter::once(&g.outer).chain(&g.inner).any(|i|i.program_id==self.e.app||i.program_id==self.e.spp));
                if groups.is_empty(){continue}
                if let Some((seen,tree))=&held{if slot>*seen{self.check(*seen,tree);}}
                self.keep(BLOCK,slot,&groups_bytes(&groups));self.number(link,slot,&groups);self.block(slot,&groups);
            }
            // Every block a life that went back was to read is read: that is a place to go back to.
            if reading==0&&again&&link.node.next>self.exact{let to=self.exact;self.keep(HELD,to,&[1]);self.mark();self.exact=0;}
        }
        if let Some((seen,tree))=&held{if now>=*seen{self.check(*seen,tree);}}
        if self.record.as_ref().is_some_and(|r|now>=r.slot+if self.names{MARK*256}else{MARK}){self.keep(NOTHING,now,&[]);}
        self.show(now/self.step);now
    }
    /// The tree the service has read, up to a slot, against the tree the ledger held at that slot. If they are not
    /// the same, what it read, from its record or from its node, is not what the ledger holds, and nothing it
    /// would prove could land. It says so and stops: whoever runs it decides where it reads from.
    /// (By names: if they are the same, this is a place to go back to, written down when the record has grown
    /// since the last one. If they are not, and not every block since that place was read, the node named less
    /// than the ledger holds: back, and the next life reads every block. The third time in a row it stops.)
    fn check(&mut self,seen:u64,ledger:&(u64,[u8;32],Vec<[u8;32]>)){
        if self.checked{return}self.checked=true;
        if (ledger.0,ledger.1)==(self.tree.leaves,self.tree.root()){
            if self.names&&self.place.is_none_or(|p|p.0!=self.record.as_ref().unwrap().file.metadata().expect("the record").len()){self.keep(HELD,seen,&[0]);self.mark();self.backs=0;}
            return
        }
        if self.names&&seen>self.exact&&self.backs<2{self.back(None)}
        self.note("stop",self.at,"record","the_tree_read_is_not_the_tree_of_the_ledger");
        eprintln!("the tree this service read has {} leaves, the ledger's had {} at that slot, or another root: its record in {} is not this ledger's; it stops",self.tree.leaves,ledger.0,self.work.display());std::process::exit(3);
    }
    /// That the nullifiers of these notes are in no tree of spent notes the ledger has. From the indexer, if the
    /// service was given one and what it says holds against the ledger. Otherwise from the first tree of spent
    /// notes, which holds none: that is right for as long as the ledger's is still that tree, and for no longer.
    fn absent(&mut self,inputs:&[WalletUtxo],tree_data:&[u8])->Result<Vec<NonInclusionProof>,Fault>{
        let tree=Address::new_from_array(self.e.tree.to_bytes());let asked:Vec<[u8;32]>=inputs.iter().map(|n|n.nullifier).collect();self.doubt=None;
        if let Some(indexer)=&self.indexer{
            match indexer.get_non_inclusion_proofs(tree,asked.clone(),None){
                Ok(told) if told.proofs.len()==asked.len()&&told.proofs.iter().zip(&asked).all(|(p,n)|holds(p,n,tree_data,&self.e.tree))=>return Ok(told.proofs),
                Ok(_)=>self.doubt=Some("said_what_the_ledger_does_not_bear_out"),
                Err(_)=>self.doubt=Some("did_not_answer"),
            }
        }
        let (newest,place)=second_tree(tree_data,&self.e.tree).ok_or(Fault::Failed("the tree account holds no tree of spent notes".to_string()))?;
        if newest!=self.first.nf.root(){return Err(Fault::Failed("the ledger's tree of spent notes has moved on, and no indexer the service believes says where a note is not".to_string()))}
        let context=MerkleContext{tree_type:0,tree};
        Ok(asked.iter().map(|n|{let w=self.first.nf.get_non_inclusion_proof(&BigUint::from_bytes_be(n)).unwrap();
            NonInclusionProof{leaf:*n,merkle_context:context.clone(),path:w.merkle_proof.to_vec(),low_element:w.leaf_lower_range_value,low_element_index:w.leaf_index as u64,high_element:w.leaf_higher_range_value,high_element_index:0,root:newest,root_seq:0,root_index:place}}).collect())
    }
    /// Membership of every input in the tree the service read, whose root stands at `history` among the roots the
    /// ledger keeps, with what `absent` says of its nullifier. What is handed to the prover is checked here first:
    /// each path leads from its note to that root. None: an input from before the service began.
    fn spends(&self,inputs:&[WalletUtxo],history:u64,absent:Vec<NonInclusionProof>)->Option<Vec<SpendProof>>{
        let context=MerkleContext{tree_type:0,tree:Address::new_from_array(self.e.tree.to_bytes())};let root=self.tree.root();let root_index=u16::try_from(history).ok()?;
        inputs.iter().zip(absent).map(|(n,nullifier)|{
            let path=self.tree.path(n.leaf_index)?;if climb(&n.utxo_hash,n.leaf_index,&path)!=root{return None}
            Some(SpendProof{state:MerkleProof{leaf:n.utxo_hash,merkle_context:context.clone(),path,leaf_index:n.leaf_index,root,root_seq:0,root_index},nullifier})
        }).collect()
    }
    /// A market's account, opened with the pool key the master gives for its version. None for a market that is not
    /// open, or that somebody opened with a key of her own: then it is hers to run, and the service leaves it alone.
    fn opened(&self,link:&mut Link,l:usize)->Option<Opened>{
        let li=&self.listings[l];let (owner,_,data)=link.account(&li.market.solana)?;if owner!=self.e.app{return None}
        let public=published(&data)?;let version=n64(&data[P_VERSION..P_PHASE]);
        let (x,salt,notes)=reopen(&public,service_pool_key(&self.master,&li.market.solana.to_bytes(),version),&li.market,li.reserve_leaf?)?;
        let config:[Field;8]=std::array::from_fn(|i|fe_of(&public,i));
        Some(Opened{config,bps:n64(&data[P_CONFIG+160..P_CONFIG+168]),state:State{x,phase:n64(&data[P_PHASE..P_STATE]),version},salt,notes})
    }
    /// The shielded address whose owner hash a config names, if the service was given it.
    fn address_with(&self,owner_hash:Field)->Option<ShieldedAddress>{self.known.iter().copied().find(|a|a.owner_hash().is_ok_and(|h|field(&h)==owner_hash))}
    /// Both proofs of one transition and the one instruction that delivers it: the door, with its payload.
    /// `subject` is what the transition is about: the order note of a fill, or which fee ledger a claim pays.
    #[allow(clippy::too_many_arguments)]
    fn prepare(&mut self,link:&mut Link,l:usize,row:&Row,config:[Field;8],inputs:&[WalletUtxo],salt:Field,payer:&Pubkey,payee:Option<&ShieldedAddress>,slot:u64,subject:&[u8;32],name:&str)->Result<Vec<Instruction>,Fault>{
        let market=self.listings[l].market.clone();let at=market.solana.to_bytes();let v=row.version;
        let s=Secrets{salt:[salt,service_salt(&self.master,&at,v+1)],keys:[if v==0{f(0)}else{service_pool_key(&self.master,&at,v)},service_pool_key(&self.master,&at,v+1)],
            tags:[service_tag(&self.master,&at,v,0),service_tag(&self.master,&at,v,1),service_tag(&self.master,&at,v,2)],seed:service_seed(&self.master,&at,v,slot,subject)};
        // The witness, and the relation run here before anybody is asked for a proof. Whatever fails in them is
        // this transition's own fault.
        let (viewing,leaves)=(&self.me.keys,self.tree.leaves);
        let op=std::panic::catch_unwind(std::panic::AssertUnwindSafe(||{let op=build(row,config,inputs,&market,payer,viewing,payee,&s,leaves);accepted(&op.app).then_some(op)})).ok().flatten().ok_or(Fault::Refused)?;
        let public=statement(&op.app);let json=op.app.to_json().map_err(|e|Fault::Failed(e.to_string()))?;
        let wire=application_proof(&self.xark,&self.circuit,&proof_scratch(&self.work),name,&json,"ghost-market-verifier",FIELDS).map_err(Fault::Failed)?;
        if wire[PROOF_BYTES..]!=public[..]{return Err(Fault::Failed(format!("{name}: the circuit tool proved another statement")))}
        // The pool keeps the roots its tree had. The service proves against the tree it read, and names the place
        // of that tree's root among them. It need not be the newest: leaves of others may have landed since.
        let (_,_,tree_data)=link.account(&self.e.tree).ok_or(Fault::Failed("no tree account".to_string()))?;
        let history=root_place(&tree_data,&self.e.tree,&self.tree.root()).ok_or(Fault::Failed("the tree read from the ledger is not a tree the ledger keeps a root of".to_string()))?;
        let absent=self.absent(inputs,&tree_data)?;let spends=self.spends(inputs,history,absent).ok_or(Fault::Failed("a note from before this service began: it holds no path for it".to_string()))?;
        let key=market_key();let d=prove_ring(&self.prover,&op.built.proof_inputs,&spends,None,&Keys(vec![&key]));self.proofs+=1;
        let pay=payload(&wire[..PROOF_BYTES],&d.serialize().map_err(|e|Fault::Failed(format!("{e:?}")))?);
        Ok(vec![market_door_with(&self.e,&market.solana,payer,&fresh_of(&public),&pay,&door_accounts(&self.e,payer,&market.solana,&d))])
    }
    /// Both proofs of a refund and the one instruction that delivers it: the refund door, with its payload. One
    /// note of the market goes in, the order's; one note comes out, for the address the order names, of the same
    /// asset and the same amount. The refund relation accepts nothing else, and it accepts it only from the slot
    /// after the order's last. No market account is read or written: a refund is no transition of a market.
    fn pay_back(&mut self,link:&mut Link,i:usize,payer:&Pubkey,slot:u64,name:&str)->Result<Instruction,Fault>{
        let (order,spent,market)=(self.book[i].order,self.book[i].note.clone(),self.listings[self.book[i].listing].market.clone());
        // What the note paid back is blinded with: this service's secret, the market, the slot and the order's note.
        // No market version has the number this seed is made with.
        let seed=service_seed(&self.master,&market.solana.to_bytes(),u64::MAX,slot,&spent.utxo_hash);let (me,leaves)=(&self.me,self.tree.leaves);
        let r=std::panic::catch_unwind(std::panic::AssertUnwindSafe(||{let r=refund_of(&order,&spent,&market,me,None,order.expiry+1,payer,seed,leaves);refund_accepted(&r.app).then_some(r)})).ok().flatten().ok_or(Fault::Refused)?;
        let public=refund_statement(&r.app);let json=r.app.to_json().map_err(|e|Fault::Failed(e.to_string()))?;
        let wire=application_proof(&self.xark,&self.refund,&proof_scratch(&self.work),name,&json,"ghost-refund-verifier",REFUND_FIELDS).map_err(Fault::Failed)?;
        if wire[PROOF_BYTES..]!=public[..]{return Err(Fault::Failed(format!("{name}: the circuit tool proved another statement")))}
        let (_,_,tree_data)=link.account(&self.e.tree).ok_or(Fault::Failed("no tree account".to_string()))?;
        let history=root_place(&tree_data,&self.e.tree,&self.tree.root()).ok_or(Fault::Failed("the tree read from the ledger is not a tree the ledger keeps a root of".to_string()))?;
        let inputs=[spent];let absent=self.absent(&inputs,&tree_data)?;let spends=self.spends(&inputs,history,absent).ok_or(Fault::Failed("a note from before this service began: it holds no path for it".to_string()))?;
        let key=market_key();let d=prove_ring(&self.prover,&r.built.proof_inputs,&spends,None,&Keys(vec![&key]));self.proofs+=1;
        let pay=payload(&wire[..PROOF_BYTES],&d.serialize().map_err(|e|Fault::Failed(format!("{e:?}")))?);
        Ok(refund_door_with(&self.e,payer,&market.base,r.not_before,&wire[PROOF_BYTES+5*32..],&pay,&door_accounts(&self.e,payer,&market.solana,&d)))
    }
    /// A turn: read the ledger, and deliver at most one thing: a payment that was asked for, a fill, or the refund
    /// of an order that has lapsed, in that order. A delivery is one transaction: it lands whole or not at all, and
    /// nothing of it is left on the ledger to clear. The turn is over at once if it delivers nothing or the node
    /// refuses what it hands in; otherwise its delivery is on its way when this returns.
    fn turn(&mut self,link:&mut Link)->Turn{
        let slot=self.sync(link);self.turned=slot;let me=self.me.solana;let mut said=Vec::new();
        // Payments asked for come first, in the order they were asked.
        while let Some((mint,platform))=self.claims.first().copied(){
            let who=if platform{"platform"}else{"creator"};let mut drop=|s:&mut Self,why:&str|{s.claims.remove(0);s.keep_claims();said.push(format!("{why}={who}"));};
            let Some(l)=self.listing_of(&mint) else{drop(self,"no_market");continue};
            let Some(o)=self.opened(link,l) else{drop(self,"not_open");continue};
            let Some(row)=claim_row(&o.state,o.bps,platform,[slot,slot+32]) else{drop(self,"nothing_owed");continue};
            if row.amount<self.least_fee{drop(self,"too_little");continue}
            // A fee ledger is paid to the one address the market was created with. The service must have been given it.
            let Some(payee)=self.address_with(o.config[if platform{7}else{6}]) else{drop(self,"no_address");continue};
            let name=format!("claim-{}-{who}-v{}-s{slot}",hex(&mint[..4]),row.version);let subject=[if platform{3}else{4};32];
            return match self.prepare(link,l,&row,o.config,&o.notes,o.salt,&me,Some(&payee),slot,&subject,&name){
                Err(Fault::Refused)=>{self.claims.remove(0);self.keep_claims();said.push(format!("refused={name}"));Turn::Over(said.join(" "))}
                Err(Fault::Failed(why))=>{said.push(format!("not_prepared={name} why={}",why.replace(' ',"_")));Turn::Over(said.join(" "))}
                Ok(ixs)=>{if let Some(why)=self.doubt.take(){said.push(format!("indexer={why}"));}let market=self.listings[l].market.solana;self.leave(link,said,name,&ixs[0],&market,slot+32,true)}
            }
        }
        // Then the oldest order that can be read and that the rules accept now.
        let mut order_of:Vec<usize>=(0..self.book.len()).collect();order_of.sort_by_key(|i|self.book[*i].seq);let mut open:BTreeMap<usize,Option<Opened>>=BTreeMap::new();
        for i in order_of{
            let l=self.book[i].listing;if self.set_aside.contains(&self.book[i].note.utxo_hash){continue}
            if !open.contains_key(&l){let o=self.opened(link,l);open.insert(l,o);}
            let Some(o)=open.get(&l).unwrap() else{continue};let b=&self.book[i];
            let Some(row)=trade_row(&o.state,o.bps,&b.order,b.note.utxo.amount,[slot,(slot+32).min(b.order.expiry)]) else{continue};
            // The service works for a fee, and not for less than its least.
            if row.delta[1]<self.least_fee{continue}
            let mut inputs=o.notes.clone();inputs.push(b.note.clone());let (config,salt,leaf,subject,last)=(o.config,o.salt,b.note.leaf_index,b.note.utxo_hash,(slot+32).min(b.order.expiry));let name=format!("fill-{leaf}-v{}-s{slot}",row.version);
            match self.prepare(link,l,&row,config,&inputs,salt,&me,None,slot,&subject,&name){
                // An order the relation refuses although the numbers accept it is set aside: it can be paid back.
                Err(Fault::Refused)=>{self.set_aside.insert(subject);said.push(format!("set_aside={leaf}"));continue}
                Err(Fault::Failed(why))=>{said.push(format!("not_prepared={name} why={}",why.replace(' ',"_")));return Turn::Over(said.join(" "))}
                Ok(ixs)=>{if let Some(why)=self.doubt.take(){said.push(format!("indexer={why}"));}let market=self.listings[l].market.solana;return self.leave(link,said,name,&ixs[0],&market,last,false)}
            }
        }
        // Then the oldest order whose last slot has passed. Nobody can fill it any more, in any market, whoever runs
        // the market: it is paid back, whole, to the address it names. Its maker may do the same herself; whoever
        // comes second finds the note spent. The refund is bound to the order's own market even though it does
        // not change reserves.
        let mut lapsed:Vec<usize>=(0..self.book.len()).filter(|i|self.book[*i].order.expiry<slot&&!self.kept_back.contains(&self.book[*i].note.utxo_hash)).collect();lapsed.sort_by_key(|i|self.book[*i].seq);
        for i in lapsed{
            let (leaf,subject)=(self.book[i].note.leaf_index,self.book[i].note.utxo_hash);let name=format!("refund-{leaf}-s{slot}");
            match self.pay_back(link,i,&me,slot,&name){
                // A refund the relation refuses is the order's own fault, and will not change: it is kept back.
                Err(Fault::Refused)=>{self.kept_back.insert(subject);said.push(format!("kept_back={leaf}"));continue}
                Err(Fault::Failed(why))=>{said.push(format!("not_prepared={name} why={}",why.replace(' ',"_")));return Turn::Over(said.join(" "))}
                Ok(ix)=>{if let Some(why)=self.doubt.take(){said.push(format!("indexer={why}"));}let market=self.listings[self.book[i].listing].market.solana;return self.leave(link,said,name,&ix,&market,slot+32,false)}
            }
        }
        said.push("idle".to_string());Turn::Over(said.join(" "))
    }
    /// Hands a prepared delivery to the node, signed by the service's wallet. If the node takes it, it is on its
    /// way; if not, the turn is over.
    #[allow(clippy::too_many_arguments)]
    fn leave(&mut self,link:&mut Link,said:Vec<String>,name:String,ix:&Instruction,market:&Pubkey,last:u64,claim:bool)->Turn{
        match link.hand_in(&self.me.seed,ix,market,last){
            Ok(flying)=>Turn::Flying{said,name,flying,claim},
            Err(why)=>Turn::Over(self.report(said,&name,Err(why),claim))}
    }
    /// What a delivery came to. The ledger is read again either way: what landed is what counts. A fee ledger that
    /// was paid is no longer asked for.
    fn report(&mut self,mut said:Vec<String>,name:&str,result:Result<u64,String>,claim:bool)->String{
        match result{
            Ok(_)=>{if claim{self.claims.remove(0);self.keep_claims();}said.push(format!("delivered={name}"))}
            Err(why)=>said.push(format!("not_landed={name} why={}",why.replace(' ',"_")))}
        said.join(" ")
    }
    /// OPENING: both proofs of a market's opening, and the instructions its creator must deliver herself. The
    /// service needs the two notes she deposited, which it reads from her deposit, and nothing else of hers.
    fn opening(&mut self,link:&mut Link,mint:&[u8;32])->Result<Vec<Instruction>,String>{
        let slot=self.sync(link);let l=self.listing_of(mint).ok_or("no such market")?;let li=&self.listings[l];
        let (owner,_,data)=link.account(&li.market.solana).ok_or("no market account")?;if owner!=self.e.app||data.len()!=P_LEN||&data[..8]!=b"GHOSTMK5"{return Err("no market account".to_string())}
        if n64(&data[P_VERSION..P_PHASE])!=0{return Err("the market is open".to_string())}
        // The two notes the market was created for, among everything deposited for its address: nobody can put
        // another note in their place.
        let find=|at:usize|li.creation.iter().find(|n|data[at..at+32]==rev(&n.utxo_hash)).cloned();
        let (Some(a),Some(b))=(find(P_ANCHORS),find(P_ANCHORS+32)) else{return Err("the two notes the market was created for are not on the ledger, or not readable".to_string())};
        let bps=n64(&data[P_CONFIG+160..P_CONFIG+168]);let config:[Field;8]=std::array::from_fn(|i|fe_of(&data[P_CONFIG..P_VERSION],i));
        if data[P_STATE..P_ANCHORS]!=le(creation_state_hash(config)){return Err("the market was not created in the state anybody can open".to_string())}
        let creator=li.creator_wallet;let name=format!("open-{}-s{slot}",hex(&mint[..4]));
        self.prepare(link,l,&open_row(bps,[slot,slot+32]),config,&[a,b],f(0),&creator,None,slot,&[0;32],&name).map_err(|e|match e{Fault::Refused=>"the relation refuses this opening".to_string(),Fault::Failed(why)=>why})
    }
    fn quote(&mut self,link:&mut Link,mint:&[u8;32],side:u64,amount:u64)->String{
        let slot=self.sync(link);let Some((shown,bps))=self.listing_of(mint).and_then(|l|self.listings[l].shown.map(|s|(s,self.listings[l].bps))) else{return "NO-QUOTE not_open".to_string()};
        match trade_row(&shown.state,bps,&any_order(side,&self.platform),amount,[slot,slot]){
            Some(r) if r.delta[1]<self.least_fee=>"NO-QUOTE too_small".to_string(),
            Some(r)=>format!("QUOTE out={} fee={} price={} change={} graduates={}",r.delta[0],r.delta[1],price_of(&r),r.change,r.flags[6]),None=>"NO-QUOTE not_fillable".to_string()}
    }
    /// MARKET: what the public may see of a market: its phase, and what the whole supply is worth at its price, in
    /// lamports. It is the market as it stood when the last step ended, which was at the slot the answer names.
    fn market(&mut self,link:&mut Link,mint:&[u8;32])->String{
        self.sync(link);let Some(l)=self.listing_of(mint) else{return "NO-MARKET no_such_market".to_string()};
        match &self.listings[l].shown{
            Some(v)=>format!("MARKET slot={} phase={} valuation={}",self.stepped*self.step,if v.state.phase==CURVE{"curve"}else{"pool"},v.valuation),
            None=>"NO-MARKET not_open".to_string()}
    }
    fn register(&mut self,link:&mut Link,line:&str)->String{
        self.sync(link);let Some(a)=address_of(line).filter(sound) else{return "NOT-AN-ADDRESS".to_string()};
        if a!=self.platform && !self.registered.contains(&a){
            self.registered.push(a);
            let data=self.registered.iter().map(|v|format!("{}\n",hex(&v.to_bytes()))).collect::<String>();
            self.files.snapshot("addresses.txt",data.as_bytes()).expect("unable to sync addresses");
        }
        format!("REGISTERED orders_read={}",self.learn(a))
    }
    fn claim(&mut self,link:&mut Link,mint:&[u8;32],who:&str)->String{
        self.sync(link);let platform=match who{"platform"=>true,"creator"=>false,_=>return "NO-SUCH-LEDGER".to_string()};
        if self.listing_of(mint).is_none(){return "NO-SUCH-MARKET".to_string()}
        if self.claims.contains(&(*mint,platform)){return "ASKED-BEFORE".to_string()}
        self.claims.push((*mint,platform));self.keep_claims();"QUEUED".to_string()
    }
    fn status(&mut self,link:&mut Link)->String{
        self.sync(link);let open=(0..self.listings.len()).filter(|l|self.opened(link,*l).is_some()).count();
        let wallet=link.account(&self.me.solana).map_or(0,|a|a.1);
        format!("STATUS read={} leaves={} markets={} open={open} orders={} unread={} addresses={} asked={} set_aside={} pool_proofs={} wallet={wallet}",self.cursor,self.tree.leaves,self.listings.len(),self.book.len(),self.unread.len(),self.known.len(),self.claims.len(),self.set_aside.len(),self.proofs)
    }
    /// The journal keeps the route and outcome only, with the slot the service looked at.
    fn answer(&mut self,link:&mut Link,door:&str,q:&Value)->Value{
        let market=q["market"].as_str().and_then(unhex32);
        let line=match door{
            "/status"=>self.status(link),
            "/market"=>match market {None=>"NO-MARKET no_such_market".to_string(),Some(m)=>self.market(link,&m)},
            "/register"=>self.register(link,q["address"].as_str().unwrap_or("")),
            "/claim"=>match market{None=>"NO-SUCH-MARKET".to_string(),Some(m)=>self.claim(link,&m,q["ledger"].as_str().unwrap_or(""))},
            "/quote"=>match (market,match q["side"].as_str(){Some("buy")=>Some(SIDE_BUY),Some("sell")=>Some(SIDE_SELL),_=>None},q["amount"].as_str().and_then(|x|x.parse().ok())){
                    (Some(m),Some(side),Some(amount))=>self.quote(link,&m,side,amount),_=>"NO-QUOTE not_a_question".to_string()},
            "/opening"=>match market{None=>"NOT-READY no_such_market".to_string(),Some(m)=>match self.opening(link,&m){
                    // The instructions its creator must deliver herself: each with its program, its accounts and its data.
                    Ok(ixs)=>{self.note("asked",self.at,"/opening","OPENING");
                        return json!({"said":"OPENING","instructions":ixs.iter().map(|ix|json!({"program":hex(ix.program_id.as_ref()),"data":hex(&ix.data),
                            "accounts":ix.accounts.iter().map(|m|json!({"key":hex(m.pubkey.as_ref()),"signer":m.is_signer,"writable":m.is_writable})).collect::<Vec<_>>()})).collect::<Vec<_>>()})}
                    Err(why)=>format!("NOT-READY {}",why.replace(' ',"_"))}},
            _=>"NO-SUCH-DOOR".to_string(),
        };
        self.note("asked",self.at,door,&line);object_of(&line)
    }
}
/// An answer of the service as the door gives it: a JSON object. Its member `said` is the answer's first word. What
/// follows the word in the answer, `name=value` by `name=value`, is given member by member, every value as text: an
/// amount does not fit the numbers of every language. Anything else that follows the word is given as `why`.
fn object_of(line:&str)->Value{
    let mut p=line.split(' ');let mut o=serde_json::Map::new();o.insert("said".to_string(),json!(p.next().unwrap_or("")));
    for part in p{match part.split_once('='){Some((k,v))=>{o.insert(k.to_string(),json!(v));}None=>{o.insert("why".to_string(),json!(part));}}}
    Value::Object(o)
}
fn address_of(line:&str)->Option<ShieldedAddress>{let b:[u8;ADDRESS_BYTES]=unhex(line)?.try_into().ok()?;ShieldedAddress::from_bytes(&b).ok()}
/// (V68A) Where the service's node is, or the pool's indexer: an address that may carry a key of whoever pays for
/// it. Given as `file:<path>`, it is the first line of a file nobody but its owner can read; a file others can read
/// is not taken, as with the master secret. Given in the open, it is taken only if it is of this machine: what
/// stands on a command line, whoever can list the processes of the machine can read. Nothing the service says, at
/// its start or later, holds the address.
fn given(what:&str,value:&str)->String{
    let Some(path)=value.strip_prefix("file:") else{
        let host=value.strip_prefix("http://").unwrap_or("").split(['/','?']).next().unwrap_or("");
        let of_this_machine=["127.0.0.1","localhost","[::1]"].iter().any(|h|host==*h||host.strip_prefix(h).is_some_and(|p|p.len()>1&&p.starts_with(':')&&p[1..].bytes().all(|b|b.is_ascii_digit())));
        if !of_this_machine{refuse(format!("the address of the {what} was given in the open, and it is not of this machine: this service takes such an address as file:<path>, the first line of a file nobody but its owner can read"))}
        return value.to_string()
    };
    #[cfg(unix)]{use std::os::unix::fs::PermissionsExt as _;
        let mode=fs::metadata(path).unwrap_or_else(|e|refuse(format!("the file {path}, which is to hold the address of the {what}, cannot be read: {e}"))).permissions().mode()&0o777;
        if mode&0o077!=0{refuse(format!("the file {path}, which holds the address of the {what}, can be read by others than its owner (its mode is {mode:o}): this service does not take an address from it"))}}
    let text=fs::read_to_string(path).unwrap_or_else(|e|refuse(format!("the file {path}, which is to hold the address of the {what}, cannot be read: {e}")));
    let line=text.lines().next().unwrap_or("").trim();
    if !(line.starts_with("http://")||line.starts_with("https://")){refuse(format!("the first line of the file {path} is not the address of the {what}, as http://... or https://..."))}
    line.to_string()
}
fn refuse(why:String)->!{eprintln!("{why}");std::process::exit(2)}
/// The service's process. It opens its door, says where, and then one thread does everything, again and again:
/// it answers what is asked at the door; it looks at the delivery that is on its way, if there is one; and if there
/// is none, it works a turn when somebody asked for one, or by itself, when its time to look has come and the
/// ledger has moved since its last turn. It is stopped by stopping the process: it holds nothing that is not on
/// the ledger or in its work folder.
fn serve(){
    let a:Vec<String>=std::env::args().collect();
    if a.len()!=17{eprintln!("usage: ghost-service <master secret file> <platform address> <circuit tool> <market relation folder> <work folder> <least fee in lamports> <node: as http://host:port if it is on this machine, else as file:<path>, the first line of a file only its owner can read> <first slot to read, or `now`: begin with the tree as the ledger holds it> <milliseconds between two looks at a delivery and at the door> <door, as address:port> <milliseconds between two looks at the ledger by itself, 0: only when asked> <slots of a step of what the public is shown> <digits what is shown is rounded to, 0: as it is> <indexer of the pool, given as the node is, or -: none> <refund relation folder> <how the ledger is read: `blocks`, every block; or `names`, what the node names of the pool and of this program>");std::process::exit(2);}
    let names=match a[16].as_str(){"blocks"=>false,"names"=>true,other=>{eprintln!("the ledger is read by `blocks` or by `names`, not by `{other}`");std::process::exit(2)}};
    let _writer = durable_validate_start(&PathBuf::from(&a[5]));
    // The master secret is in a file nobody but its owner can read. A file others can read is not taken.
    #[cfg(unix)]{use std::os::unix::fs::PermissionsExt as _;let mode=fs::metadata(&a[1]).expect("the master secret file").permissions().mode()&0o777;
        if mode&0o077!=0{eprintln!("the master secret file {} can be read by others than its owner (its mode is {mode:o}): this service does not take a secret from it",a[1]);std::process::exit(2);}}
    let master:[u8;32]=unhex32(fs::read_to_string(&a[1]).expect("the master secret file").trim()).expect("32 bytes in hex");
    let (step,digits):(u64,u32)=(a[12].parse().ok().filter(|n|*n>0).expect("the slots of a step: one at least"),a[13].parse().ok().filter(|n|*n<=18).expect("the digits: eighteen at most"));
    let (node_at,indexer_at)=(given("node",&a[7]),(a[14]!="-").then(||given("indexer of the pool",&a[14])));
    let indexer=indexer_at.as_deref().map(|at|SprIndexer::new(at));let asks=indexer.is_some();
    let mut s=Service::new(master,address_of(&a[2]).filter(sound).expect("the platform's shielded address"),PathBuf::from(&a[3]),PathBuf::from(&a[4]),PathBuf::from(&a[15]),PathBuf::from(&a[5]),a[6].parse().expect("the least fee"),step,digits,indexer,names);
    assert!(indexer_at.is_none(),"isolated ledger does not use a remote indexer");
    let mut link=Link{node:Node::new(&node_at,0)};link.node.check_ledger();s.begin(&mut link,&a[8]);
    let pause=Duration::from_millis(a[9].parse().expect("milliseconds"));let every=Duration::from_millis(a[11].parse().expect("milliseconds"));
    let (door,asked)=open_door(&a[10]);
    s.note("start",0,&format!("door={door} every={} step={step} digits={digits} indexer={} record={} leaves={}{}",every.as_millis(),u8::from(asks),s.record.as_ref().unwrap().slot,s.tree.leaves,if names{" reads=names"}else{""}),"-");
    println!("READY door={door} wallet={} address={}",hex(s.me.solana.as_ref()),hex(&s.me.address.to_bytes()));
    // One delivery is on its way at most: what its turn has said so far, its name, the delivery, and whether it
    // pays a fee ledger. Whoever asked for a turn waits for the end of the one that is being worked.
    let mut flying:Option<(Vec<String>,String,Flying,bool)>=None;let mut waiting:Vec<Teller<Value>>=Vec::new();let mut looked=Instant::now();
    loop{
        // The door: what is waiting there, and at most a moment's wait for more. Everything but a turn is answered
        // at once, also while a delivery is on its way.
        let mut next=asked.recv_timeout(pause);
        loop{
            match next{
                Ok(q) if q.door=="/work"=>waiting.push(q.tell),
                Ok(q)=>{let answer=s.answer(&mut link,&q.door,&q.body);let _=q.tell.send(answer);}
                Err(RecvTimeoutError::Timeout)=>break,
                Err(RecvTimeoutError::Disconnected)=>panic!("the door is gone"),
            }
            next=asked.try_recv().map_err(|_|RecvTimeoutError::Timeout);
        }
        let over=match flying.take(){
            // The delivery that is on its way: one look. When it has ended, the ledger is read again before anything
            // else is done: what the service knows from here on includes what its own delivery did.
            Some((said,name,mut f,claim))=>match link.look(&mut f){
                Some(result)=>{s.sync(&mut link);let line=s.report(said,&name,result,claim);s.note("flight",s.at,&name,&line);Some(line)}
                None=>{flying=Some((said,name,f,claim));None}},
            // No delivery is on its way. A turn, if somebody asked for one; or by itself, if its time to look has
            // come and the ledger has moved since its last turn.
            None=>{
                let asked_for=!waiting.is_empty();
                let by_itself=!asked_for&&!every.is_zero()&&looked.elapsed()>=every&&{looked=Instant::now();link.slot()>s.turned};
                if !asked_for&&!by_itself{None}else{
                    let read=s.cursor;let turn=s.turn(&mut link);let head=format!("by={} idle_before={}",if asked_for{"door"}else{"clock"},s.idle);
                    match turn{
                        // A turn of its own that read nothing new and did nothing is counted, not written down.
                        Turn::Over(line) if by_itself&&line=="idle"&&s.cursor==read=>{s.idle+=1;None}
                        Turn::Over(line)=>{s.note("turn",s.at,&head,&line);s.idle=0;Some(line)}
                        Turn::Flying{said,name,flying:f,claim}=>{
                            s.note("turn",s.at,&head,&said.iter().cloned().chain([format!("handed_in={name}")]).collect::<Vec<_>>().join(" "));s.idle=0;
                            flying=Some((said,name,f,claim));None}
                    }
                }
            }
        };
        if let Some(line)=over{for t in waiting.drain(..){let _=t.send(json!({"said":"WORKED","turn":line}));}}
    }
}

/// The proof tool receives scratch paths only. Keep the durable state separate.
fn proof_scratch(work: &Path) -> PathBuf {
    use std::os::unix::fs::MetadataExt;
    let path=PathBuf::from(std::env::var_os("GHOST_PROOF_SCRATCH").expect("private proof scratch"));
    let meta=fs::symlink_metadata(&path).expect("scratch directory");
    assert!(meta.is_dir() && meta.mode() & 0o7777==0o700
        && meta.uid()==fs::metadata("/proc/self").unwrap().uid()
        && path.starts_with("/tmp") && path.canonicalize().ok().as_ref()==Some(&path)
        && !path.starts_with(work) && !work.starts_with(&path), "separate temporary proof directory required");
    path
}
