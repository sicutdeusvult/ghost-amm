#!/usr/bin/env bash
# V46B3 FIX1: the sealed one-use B2 fixture, replayed as signed transactions on a fresh local validator ledger.
# No new proofs, real keys/funds, public RPC, deployment, or dynamic AMM authorization.
# FIX1 changes which validator runs, not what is asserted: the first V46B3 run took solana-test-validator from PATH
# (2.3.0), whose rent sysvar predates the layout SPP 1.0.0 reads. This revision runs only on the pinned Agave 4.3.2
# binary of the V45 FIX1 signed run, and reads the ledger's rent sysvar before sending anything.
set -euo pipefail
umask 077
unset PYTHONOPTIMIZE PYTHONPATH PYTHONHOME
export LC_ALL=C
[[ $# == 2 ]] || { echo 'Usage: script <workspace> <passed V46B2>' >&2; exit 2; }
W=$(realpath -e "$1"); S=$(realpath -e "$2")
[[ "$W" == "$(realpath "$HOME")"/ghost-amm-atomic-cpi.* && "$(dirname "$S")" == "$W" && "$(basename "$S")" == native-reserve-v46b2.* ]] || { echo 'Arguments must be the atomic-CPI workspace and the passed V46B2 candidate inside it.' >&2; exit 2; }
for t in python3 cargo rustup sha256sum realpath; do command -v "$t" >/dev/null || { echo "Missing required tool: $t" >&2; exit 1; }; done
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]]
[[ -s "$S/evidence/prior-paths.txt" ]] || { echo 'The V46B2 candidate has no evidence/prior-paths.txt.' >&2; exit 1; }
{ read -r P; read -r B; } < "$S/evidence/prior-paths.txt"
P=$(realpath -e "$P"); B=$(realpath -e "$B")
[[ "$(dirname "$P")" == "$W" && "$(basename "$P")" == master-regression-v45-fix1.* && "$(dirname "$B")" == "$W" && "$(basename "$B")" == native-reserve-v46b1.* ]]
py(){ python3 -I -B "$@"; }
verify(){
  py - "$P" "$B" "$S" <<'V46B3_BASELINE'
import hashlib,json,re,sys
from pathlib import Path
p,b,s=map(Path,sys.argv[1:]); sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
def manifest(root,name,required,exact):
    out={}
    for line in (root/'evidence'/name).read_text().splitlines():
        m=re.fullmatch(r'([0-9a-f]{64})  (.+)',line);assert m,line
        h,n=m.groups();assert n not in out,n;f=root/n
        assert f.is_file() and not f.is_symlink() and f.resolve().is_relative_to(root),n
        assert sha(f)==h,n;out[n]=h
    assert required<=set(out) and (not exact or set(out)==required),sorted(required-set(out))
    return out
COMMON='host/Cargo.toml host/Cargo.lock circuit/Cargo.toml circuit/Cargo.lock circuit/rust-toolchain.toml circuit/src/lib.rs spp.so'.split()
# V45 FIX1: the same pins B1 and B2 were run against.
V45={'host/Cargo.toml':'46e923ac24a4de04554bd330c58efdeb998f8fe741fd92ef46fde0c351d8bd87','host/Cargo.lock':'3cbd99dfbcc361decdc88130c5f00c550f9ac847aad4e42b277c1b81d4a07bb4',
'circuit/Cargo.toml':'cedfe9c383e4e325752b5d1aa51af3459ff387311e32fbc9e29aebd3746ca70d','circuit/Cargo.lock':'471861156a3e58e272844394ceffdaa0adcf6cd47e64ee4857653d98abe684f6',
'circuit/rust-toolchain.toml':'dbc9ef41d801c3173680ffbadb5b0afbd818eb8b06fee6ed6d88cc8f375984dd','circuit/src/lib.rs':'62e0dc485c3351273e08f34dd1b8653ab73e15faa637643733149cd771bec33b',
'host/tests/default_custody.rs':'d06f39c55c26d5b23716147da74409902084ee21d2125362c1dfb5bf78e66d98','spp.so':'dc68dd2793403f3aa23102cfbaba580eb612def73c05685a7ef99787d08030a2',
'ghost-v45-fix1-source-review-only.zip':'5bfba7afcc176342a27f46b39b45e01632032c5ff9ec63c2c645e0887ec57509'}
for n,h in V45.items(): assert sha(p/n)==h,n
lines=(p/'evidence/v45-fix1-results.sha256').read_text().splitlines()
for n in ['token.so','evidence/gate-status.json']:
    hit=[l for l in lines if re.fullmatch(r'[0-9a-f]{64}  '+re.escape(n),l)];assert len(hit)==1 and hit[0][:64]==sha(p/n),n
v=json.loads((p/'evidence/gate-status.json').read_text())
assert v['suite_revision']=='V45 FIX1' and v['release']=='BLOCKED' and v['signed_default_custody']=='PASSED_LOCAL'
# V46B1, as B2 sealed it.
b1=manifest(b,'v46b1-results.sha256',set(COMMON+'DO_NOT_DEPLOY.txt token.so host/tests/native_reserve.rs evidence/runtime.txt evidence/gate-status.json'.split()),True)
assert b1['host/tests/native_reserve.rs']=='6ad3877f7a72c8f43e98481766171e28faf505276d0e56a467ff01b4e7e85039'
x=json.loads((b/'evidence/gate-status.json').read_text())
assert x['release']=='BLOCKED' and x['funding_and_native_proof_feasibility']=='PASSED_LOCAL' and x['reserve_spent'] is False and x['actual_pda_authorization']=='NOT_EXECUTED'
# V46B2: every sealed file, the exact sources that produced it, and its passed status.
need=set(COMMON+'''DO_NOT_DEPLOY.txt token.so seal.py check.py sbf/ghost_atomic_cpi_gate.so host/tests/native_fixture.rs program/Cargo.toml program/Cargo.lock
program/src/lib.rs program/src/permit.rs program/src/permit.bin verifier/Cargo.toml verifier/src/lib.rs verifier/verifying_key.solana.bin
fixture/roles.bin fixture/funded.tree.bin fixture/permit.data fixture/permit.metas fixture/ordinary.data fixture/ordinary.metas
snapshots/before/accounts.tsv snapshots/after/accounts.tsv snapshots/before/tree.bin snapshots/after/tree.bin
evidence/prior-paths.txt evidence/prepare.txt evidence/runtime.txt evidence/seal.txt evidence/build-sbf.txt evidence/fixture.sha256 evidence/permit.json evidence/postcheck.txt evidence/gate-status.json'''.split())
b2=manifest(s,'v46b2-results.sha256',need,False)
for n,h in {'host/tests/native_fixture.rs':'0fdb2492487ec9988880408b822d21c02b4b3ec52622578837da45ca28df0577','program/src/lib.rs':'a2569ccbe4e293c7ccbefabaf32332ee964cad6927ec0d9eeca50f4aa3ebad74',
            'seal.py':'937f25d48d25bfb64b51ac01162a15625ff8fc658c42b7416d3b8688eb09ad91','check.py':'5a6617d309a65c3e94fa6d877252a3447c48e361e01d93332b6bfffb353b8229'}.items(): assert b2[n]==h,n
for n in COMMON+['token.so']: assert b2[n]==b1[n]==sha(p/n),n
assert (s/'evidence/prior-paths.txt').read_text().splitlines()==[str(p),str(b)]
names='marker reserve payer other tree sol_vault spl_vault mint payer_token other_token reserve_nf_0 reserve_nf_1 ordinary_nf_0 ordinary_nf_1'.split()
for d in ('before','after'):
    assert {n for n in b2 if n.startswith(f'snapshots/{d}/')}=={f'snapshots/{d}/accounts.tsv'}|{f'snapshots/{d}/{n}.bin' for n in names}
perm=json.loads((s/'evidence/permit.json').read_text())
assert perm['payload_sha256']==b2['fixture/permit.data']==b2['program/src/permit.bin'] and perm['metas_sha256']==b2['fixture/permit.metas'] and perm['roles_sha256']==b2['fixture/roles.bin']
y=json.loads((s/'evidence/gate-status.json').read_text());log=(s/'evidence/runtime.txt').read_text()
assert y['release']=='BLOCKED' and y['local_runtime_pda_authorization']=='PASSED_FIXTURE_ONLY' and y['ordinary_exit_with_reserve_present']=='PASSED_LOCAL'
assert y['rejections_unchanged']==4 and y['remaining_fixture_liabilities']==0 and y['independent_snapshot_reconciliation']=='PASSED_LOCAL_CHECKER' and y['signed_validator_reserve_settlement']=='NOT_EXECUTED'
assert 'GHOST V46B2 ONE USE FIXTURE AUTHORIZATION PASSED -- MOLLUSK ONLY' in log and 'test result: ok. 1 passed; 0 failed' in log
assert 'GHOST V46B2 SNAPSHOT RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (s/'evidence/postcheck.txt').read_text()
print('GHOST V46B3 SEALED B2, B1 AND V45 BASELINE MATCHED')
V46B3_BASELINE
}
verify
# The local validator is the project's pinned Agave 4.3.2 binary: the one the V45 FIX1 signed run recorded in its
# evidence, else the same relative location in another candidate of this workspace. A solana-test-validator on PATH
# is never used. Nothing is downloaded or installed. GHOST_TEST_VALIDATOR may name the binary; it must still be 4.3.2.
mapfile -t VINFO < <(py - "$P" "$W" "${GHOST_TEST_VALIDATOR:-}" <<'V46B3_VALIDATOR'
import json,os,re,subprocess,sys
from pathlib import Path
p,w,override=Path(sys.argv[1]),Path(sys.argv[2]),sys.argv[3]
TAIL=('agave','solana-release','bin','solana-test-validator')
WANT=re.compile(r'^solana-test-validator 4\.3\.2(\s|$)')
def version(f):
    try:
        r=subprocess.run([str(f),'--version'],stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True,errors='replace',timeout=120,
                         env={'PATH':os.environ.get('PATH',''),'HOME':os.environ.get('HOME','/'),'LANG':'C.UTF-8'})
    except (OSError,subprocess.SubprocessError) as error: return f'could not run: {error}'
    lines=r.stdout.strip().splitlines() or [f'no version output (exit {r.returncode}): '+' '.join(r.stderr.split())[:200]]
    return lines[0]
recorded='-';candidates=[];ev=p/'signed-run/evidence'
try:
    a=json.loads((ev/'validator-argv.json').read_text())
    if isinstance(a,list) and a and isinstance(a[0],str): candidates.append((Path(a[0]),'recorded by the V45 FIX1 signed run'))
except (OSError,ValueError): pass
try:
    v=json.loads((ev/'rpc-listener.json').read_text())['version']
    if isinstance(v,str) and v.strip(): recorded=v.strip().splitlines()[0]
except (OSError,ValueError,KeyError,TypeError): pass
if override: candidates=[(Path(override),'named by GHOST_TEST_VALIDATOR')]
else: candidates+=[(f,'found in another candidate of this workspace') for f in sorted(w.glob('*/'+'/'.join(TAIL)))+[w.joinpath(*TAIL)]]
tried=[];chosen=None
for f,source in candidates:
    if not (f.is_absolute() and f.is_file() and os.access(f,os.X_OK)): tried.append(f'{f}: not an executable file');continue
    if not override and f.parts[-4:]!=TAIL: tried.append(f'{f}: unexpected location');continue
    line=version(f)
    if WANT.match(line): chosen=(f,source,line);break
    tried.append(f'{f}: {line}')
if chosen is None:
    for t in dict.fromkeys(tried): print('  tried '+t,file=sys.stderr)
    sys.exit(1)
for value in (*chosen,recorded): print(value)
V46B3_VALIDATOR
)
if [[ ${#VINFO[@]} != 4 ]]; then
  cat >&2 <<'V46B3_NO_VALIDATOR'
The pinned Agave 4.3.2 solana-test-validator was not found. No candidate created.
V46B3 runs only on the validator the V45 FIX1 signed run used. It lives inside one of the workspace candidates as
  <candidate>/agave/solana-release/bin/solana-test-validator
A solana-test-validator on PATH is deliberately not used. To locate the pinned binary:
  find "$HOME" -maxdepth 6 -path '*/agave/solana-release/bin/solana-test-validator' 2>/dev/null
then put GHOST_TEST_VALIDATOR=<that path> in front of the same bash command and run it again.
V46B3_NO_VALIDATOR
  exit 1
fi
VALIDATOR=$(realpath -e "${VINFO[0]}"); VALIDATOR_SOURCE=${VINFO[1]}; VERSION_LINE=${VINFO[2]}; V45_VERSION_LINE=${VINFO[3]}
if [[ "$V45_VERSION_LINE" != - && "$V45_VERSION_LINE" != "$VERSION_LINE" ]]; then
  printf 'This validator reports:\n  %s\nThe V45 FIX1 signed run recorded:\n  %s\nThey must be the same build. No candidate created.\n' "$VERSION_LINE" "$V45_VERSION_LINE" >&2; exit 1
fi
printf 'GHOST V46B3 validator: %s\n  %s (%s)\n' "$VERSION_LINE" "$VALIDATOR" "$VALIDATOR_SOURCE"
C=$(mktemp -d "$W/signed-settlement-v46b3-fix1.XXXXXX")
VPID=''
# The validator is stopped by its own process id only; no process is ever matched by name or port.
stop_validator(){
  if [[ -n "$VPID" ]]; then
    kill "$VPID" 2>/dev/null || true
    for _ in $(seq 1 150); do kill -0 "$VPID" 2>/dev/null || break; sleep 0.2; done
    kill -9 "$VPID" 2>/dev/null || true; wait "$VPID" 2>/dev/null || true; VPID=''
  fi
}
trap stop_validator EXIT
trap 'rc=$?; echo "V46B3 stopped at line $LINENO (exit $rc); candidate preserved: $C" >&2; if [[ -s "$C/evidence/validator.stdout.txt" ]]; then echo "--- last validator output ---" >&2; tail -n 25 "$C/evidence/validator.stdout.txt" >&2; fi; if [[ -n "$VPID" && -e "$C/ledger/validator.log" ]] && ! kill -0 "$VPID" 2>/dev/null; then echo "--- validator exited; last lines of its log ---" >&2; tail -n 40 "$C/ledger/validator.log" | cut -c1-400 >&2; fi' ERR
printf '\nGHOST V46B3 candidate: %s\n' "$C"
mkdir -p "$C"/{host/tests,circuit/src,fixture,sbf,genesis,evidence/prior,ledger-state}
cp "$S/host/"{Cargo.toml,Cargo.lock} "$C/host/"
cp "$S/circuit/"{Cargo.toml,Cargo.lock,rust-toolchain.toml} "$C/circuit/"
cp "$S/circuit/src/lib.rs" "$C/circuit/src/"
cp "$S/"{spp.so,token.so} "$C/"
cp "$S/sbf/ghost_atomic_cpi_gate.so" "$C/sbf/"
cp "$S/fixture/"{roles.bin,funded.tree.bin,permit.data,permit.metas,ordinary.data,ordinary.metas} "$C/fixture/"
cp -R "$S/snapshots/before" "$C/fixture/b2-before"
cp -R "$S/snapshots/after" "$C/fixture/b2-after"
cp "$S/evidence/"{v46b2-results.sha256,gate-status.json,permit.json} "$C/evidence/prior/"
printf '%s\n' "$P" "$B" "$S" > "$C/evidence/prior-paths.txt"
"$VALIDATOR" --version > "$C/evidence/validator-version.txt"
py - "$VALIDATOR" "${VINFO[0]}" "$VALIDATOR_SOURCE" "$VERSION_LINE" "$V45_VERSION_LINE" "$C/evidence/validator.json" <<'V46B3_VALIDATOR_RECORD'
import hashlib,json,sys
real,found,source,line,v45,out=sys.argv[1:]
h=hashlib.sha256();size=0
with open(real,'rb') as f:
    for block in iter(lambda:f.read(1<<20),b''): h.update(block);size+=len(block)
with open(out,'w') as f:
    json.dump({'path':found,'realpath':real,'located':source,'version_line':line,'v45_fix1_version_line':None if v45=='-' else v45,'sha256':h.hexdigest(),'bytes':size},f,indent=1,sort_keys=True);f.write('\n')
V46B3_VALIDATOR_RECORD
cat > "$C/DO_NOT_DEPLOY.txt" <<'NOTICE'
TEST ONLY. The sealed one-use V46B2 fixture (same two proofs, same adapter ELF) replayed as signed legacy transactions on a fresh local ledger of the pinned Agave 4.3.2 solana-test-validator. Every request this gate makes goes to 127.0.0.1, but that validator version listens for RPC and faucet connections on all interfaces for the few minutes it runs, so run it only on a trusted machine and network; its faucet is capped at zero. Starting accounts are injected at genesis from a Mollusk export; they are not created by protocol instructions. The three programs are loaded by the validator from the pinned ELF files. Publicly known seeded test keys sign every transaction. The adapter still executes only one immutable preapproved proof: it is not a proof-constrained AMM, not a general signing relay and not a custody architecture. A sealed proof that settles again on any ledger with the same state is one more reason this fixture can never be a production authorization. No real funds, public RPC, deployment or migration. Never deploy and never reuse these keys. Do not upload the ledger directory, raw snapshots, fixture data or ELF files.
NOTICE
cat > "$C/host/tests/signed_fixture.rs" <<'V46B3_HOST_RUST'
//! V46B3 signed local settlement support. Synthetic fixtures only; never deploy.
//! genesis: rebuild the exact B2 starting state under Mollusk and export it for a local validator.
//! funded / final: authenticate tree account bytes read back from that validator.
use std::{collections::HashSet,fs,path::{Path,PathBuf}};
use mollusk_svm::{Mollusk,program::{loader_keys::{LOADER_V2,LOADER_V3},create_program_account_loader_v2,create_program_account_loader_v3,keyed_account_for_system_program}};
use solana_account::Account;
use solana_address::Address;
use solana_instruction::{Instruction,AccountMeta};
use solana_keypair::Keypair;
use solana_pubkey::Pubkey;
use spr_client::{STATE_TREE_HEIGHT,NULLIFIER_TREE_HEIGHT};
use spr_hasher::Poseidon;
use spr_interface::{SHIELDED_POOL_PROGRAM_ID,pda,instruction::{tag,deposit_blinding,DepositIxData,instruction_data::transact::{CircuitId,InterfaceTransfer,TransactIxData}},state::{default_tree_fees,discriminator::TREE_ACCOUNT_DISCRIMINATOR,nullifier_tree_params,tree_account_size,STATE_HEIGHT}};
use spr_instruction::instruction::{AssetDeposit,Deposit,DepositAsset,DepositSplAccounts};
use spr_keypair::{ShieldedKeypair,ShieldedAddress};
use spr_merkle_tree::{indexed::IndexedMerkleTree,MerkleTree};
use spr_transaction::{Utxo,Data,Mint,utxo::SppProofInputUtxo,instructions::transact::BN254_MODULUS_DEC};
use spr_tree::TreeAccount;
use num_bigint::BigUint;
const BASE:[u8;32]=[66;32];
const SOL:u64=100_000_000;
const SPL:u64=1000;
const MINTED:u64=100_000;
const EXPIRY:u64=1_900_000_000;
type Accounts=Vec<(Pubkey,Account)>;
fn acct(owner:Pubkey,data:Vec<u8>,lamports:u64)->Account{Account{owner,data,lamports,executable:false,rent_epoch:0}}
fn get<'a>(a:&'a Accounts,k:&Pubkey)->&'a Account{&a.iter().find(|(p,_)|p==k).unwrap().1}
fn token(a:&Account)->u64{assert_eq!(a.data.len(),165);u64::from_le_bytes(a.data[64..72].try_into().unwrap())}
fn total(a:&Accounts)->u128{a.iter().map(|(_,v)|v.lamports as u128).sum()}
fn actor(k:&ShieldedKeypair)->Pubkey{Pubkey::new_from_array(k.shielded_address().unwrap().solana_address().unwrap().to_bytes())}
fn hex(b:&[u8])->String{b.iter().map(|x|format!("{x:02x}")).collect()}
fn run(m:&Mollusk,ix:&Instruction,a:&Accounts,label:&str)->Accounts{
    let r=m.process_instruction(ix,a);assert!(r.raw_result.is_ok(),"{label}: {:?}",r.raw_result);
    for meta in &ix.accounts{assert!(r.get_account(&meta.pubkey).is_some(),"missing account {label}");}
    let b:Accounts=a.iter().map(|(k,v)|(*k,r.get_account(k).unwrap_or(v).clone())).collect();
    assert_eq!(total(a),total(&b));b
}
fn save_ix(root:&Path,name:&str,ix:&Instruction){
    let mut b=Vec::new();for x in &ix.accounts{b.extend_from_slice(x.pubkey.as_ref());b.push(u8::from(x.is_signer));b.push(u8::from(x.is_writable));}
    fs::write(root.join(format!("{name}.metas")),b).unwrap();fs::write(root.join(format!("{name}.data")),&ix.data).unwrap();
    fs::write(root.join(format!("{name}.program")),ix.program_id.as_ref()).unwrap();
}
fn load_ix(root:&Path,name:&str,program_id:Pubkey)->Instruction{
    let b=fs::read(root.join(format!("{name}.metas"))).unwrap();assert_eq!(b.len()%34,0);
    let accounts=b.chunks_exact(34).map(|x|{assert!(x[32]<=1&&x[33]<=1);AccountMeta{pubkey:Pubkey::new_from_array(x[..32].try_into().unwrap()),is_signer:x[32]==1,is_writable:x[33]==1}}).collect();
    Instruction{program_id,accounts,data:fs::read(root.join(format!("{name}.data"))).unwrap()}
}
fn snapshot(root:&Path,a:&Accounts,roles:&[(&str,Pubkey)]){
    fs::create_dir(root).unwrap();let mut rows=String::new();for (name,key) in roles{let x=get(a,key);rows.push_str(&format!("{name} {key} {} {} {}\n",x.owner,x.lamports,x.executable));fs::write(root.join(format!("{name}.bin")),&x.data).unwrap();}fs::write(root.join("accounts.tsv"),rows).unwrap();
}
fn note(k:&ShieldedKeypair,a:&ShieldedAddress,asset:Mint,amount:u64,index:u64,tree:Pubkey)->SppProofInputUtxo{
    assert_eq!(k.nullifier_key.pubkey().unwrap(),a.nullifier_pubkey);let blinding=deposit_blinding(&tree.to_bytes(),index).unwrap();
    let u=Utxo{owner:a.signing_pubkey,asset,amount,blinding,ring_program_id:None,data:Data::default()};
    let h=u.hash(&a.nullifier_pubkey,&[0;32],&[0;32],0).unwrap();
    // Ring identity is part of the commitment: these are NEW default-ring notes.
    let mut other=u.clone();other.ring_program_id=Some(Address::new_from_array([76;32]));
    assert_ne!(other.hash(&a.nullifier_pubkey,&[0;32],&[0;32],0).unwrap(),h);
    let nf=k.nullifier(&h,&blinding).unwrap();assert_ne!(nf,[0;32]);
    SppProofInputUtxo{address:false,utxo:u,nullifier_pubkey:a.nullifier_pubkey,utxo_hash:h,nullifier:nf,data_hash:None,ring_data_hash:None,tree_id:0,leaf_index:index,cache_slot:None,compact:false}
}
fn deposit(tree:Pubkey,k:&ShieldedKeypair,a:&ShieldedAddress,asset:DepositAsset,amount:u64)->Instruction{
    let payer=actor(k);
    let d=Deposit{tree,depositor:payer,deposits:vec![AssetDeposit{asset,view_tag:a.confidential_view_tag().unwrap(),owner:a.owner_hash().unwrap(),amount,memo:None}]}.instruction().unwrap();
    assert_eq!(d.program_id,Pubkey::new_from_array(SHIELDED_POOL_PROGRAM_ID));assert_eq!(d.data[0],tag::DEPOSIT);
    let data=DepositIxData::deserialize(&d.data[1..]).unwrap();assert_eq!(data.serialize().unwrap(),d.data[1..]);assert_eq!(data.deposits.len(),1);assert_eq!(data.deposits[0].amount,amount);assert_eq!(data.deposits[0].owner,a.owner_hash().unwrap());
    assert_eq!(d.accounts.iter().filter(|m|m.is_signer).map(|m|m.pubkey).collect::<Vec<_>>(),vec![payer]);d
}
/// What this gate reads from a serialized tree account, through the pinned SDK accessors only.
#[derive(Debug,PartialEq,Eq)]
struct TreeView{leaves:u64,root_index:u64,root:[u8;32],history:Vec<[u8;32]>,nullifier_root:[u8;32],queue_next:u64}
fn tree_view(bytes:&[u8],tree:Pubkey)->TreeView{
    assert_eq!(bytes.len(),tree_account_size(),"tree account length");
    let mut b=bytes.to_vec();let mut t=TreeAccount::from_bytes(&mut b,tree.to_bytes()).unwrap();
    let (n,h,r)={let u=t.utxo_tree();(u.next_index(),u.current_root_index(),u.root())};
    let history=(0..=h).map(|i|t.get_utxo_tree_root(i).unwrap()).collect();
    let nullifier_root=t.get_nullifier_tree_root(0).unwrap();
    let queue_next=t.nullifier_tree().queue_next_index;
    TreeView{leaves:u64::try_from(n).unwrap(),root_index:u64::try_from(h).unwrap(),root:r,history,nullifier_root,queue_next}
}
/// Byte offsets where two equally long tree accounts differ, as first..last ranges.
fn diff_ranges(a:&[u8],b:&[u8])->Vec<(usize,usize)>{
    assert_eq!(a.len(),b.len());let mut out:Vec<(usize,usize)>=Vec::new();
    for i in 0..a.len(){if a[i]!=b[i]{match out.last_mut(){Some(last) if last.1+1==i=>last.1=i,_=>out.push((i,i))}}}
    out
}
#[test]
fn signed_fixture(){
    let out=PathBuf::from(std::env::var("GHOST_V46B3_OUT").unwrap());
    let phase=std::env::var("GHOST_V46B3_PHASE").unwrap();
    assert!(matches!(phase.as_str(),"genesis"|"funded"|"final"),"invalid test phase");
    // libtest prints its "test <name> ... " prefix without a newline; keep every marker on its own line.
    println!("V46B3 signed fixture phase {phase}");
    // Same synthetic identities as the sealed B2 fixture: its proofs are reused unchanged.
    let keys=[ShieldedKeypair::from_keypair(&Keypair::new_from_array([125;32])).unwrap(),ShieldedKeypair::from_keypair(&Keypair::new_from_array([126;32])).unwrap()];
    let owners=[actor(&keys[0]),actor(&keys[1])];assert_ne!(owners[0],owners[1]);
    let reserve_fixture=ShieldedKeypair::from_keypair(&Keypair::new_from_array([127;32])).unwrap();
    let fixture_program=Pubkey::new_from_array([78;32]);
    let reserve=Pubkey::find_program_address(&[b"v46b2-local-reserve-fixture"],&fixture_program).0;
    let marker=Pubkey::find_program_address(&[b"v46b2-local-permit-state"],&fixture_program).0;
    let reserve_address=ShieldedAddress::for_pda(&Address::new_from_array(reserve.to_bytes()),reserve_fixture.nullifier_key.pubkey().unwrap(),reserve_fixture.viewing_pubkey());
    assert_eq!(reserve_address.solana_address().unwrap().to_bytes(),reserve.to_bytes());
    assert_ne!(reserve,owners[0]);assert_ne!(reserve,owners[1]);
    let addresses=[reserve_address,keys[1].shielded_address().unwrap()];
    let role_keys=[&reserve_fixture,&keys[1]];
    let spp=Pubkey::new_from_array(SHIELDED_POOL_PROGRAM_ID);let sys=Pubkey::default();let tree=pda::tree(0);let sol=pda::sol_interface();let mint=Pubkey::new_from_array(BASE);let token_pid=pda::spl_token_program_id();let vault=pda::spl_interface(&mint);let auth=pda::shielded_pool_cpi_authority();let atas=owners.map(|o|pda::associated_token_address(&o,&mint));
    let fixtures=out.join("fixture");
    assert_eq!(fs::read(fixtures.join("roles.bin")).unwrap(),[owners[0],reserve,marker,spp,fixture_program].iter().flat_map(|k|k.to_bytes()).collect::<Vec<_>>(),"sealed B2 roles");
    // Fresh tree bytes and an independent host Merkle tree, exactly as in B2.
    let mut data=vec![0;tree_account_size()];let mut st=MerkleTree::<Poseidon>::new(STATE_TREE_HEIGHT,0);
    let (nf_root,queue_start)={let mut t=TreeAccount::init(&mut data,TREE_ACCOUNT_DISCRIMINATOR,STATE_HEIGHT as u8,tree.to_bytes(),0,nullifier_tree_params(),default_tree_fees()).unwrap();assert_eq!(t.utxo_tree().root(),st.root());(t.get_nullifier_tree_root(0).unwrap(),t.nullifier_tree().queue_next_index)};
    let nf=IndexedMerkleTree::<Poseidon,usize>::new_with_next_value(NULLIFIER_TREE_HEIGHT,0,BigUint::parse_bytes(BN254_MODULUS_DEC.as_bytes(),10).unwrap()-1u32).unwrap();assert_eq!(nf.root(),nf_root);
    let fresh=tree_view(&data,tree);
    assert_eq!(fresh,TreeView{leaves:0,root_index:0,root:st.root(),history:vec![st.root()],nullifier_root:nf_root,queue_next:queue_start});
    // The four notes the deposits create, and the root after each of them.
    let mut notes=Vec::new();let mut all_nfs=HashSet::new();let mut all_cm=HashSet::new();let mut roots=vec![st.root()];
    for i in 0..2{for j in 0..2{
        let (asset,amount)=if j==0{(Mint::SOL,SOL)}else{(Mint::new(Address::new_from_array(BASE),2),SPL)};
        let n=note(role_keys[i],&addresses[i],asset,amount,(i*2+j) as u64,tree);
        assert!(all_nfs.insert(n.nullifier));assert!(all_cm.insert(n.utxo_hash));
        st.append(&n.utxo_hash).unwrap();roots.push(st.root());notes.push(n);
    }}
    assert_eq!(roots.iter().collect::<HashSet<_>>().len(),5);
    // The sealed Mollusk-funded tree of B2 must describe the same statement.
    let sealed=tree_view(&fs::read(fixtures.join("funded.tree.bin")).unwrap(),tree);
    assert_eq!(sealed,TreeView{leaves:4,root_index:4,root:roots[4],history:roots.clone(),nullifier_root:nf_root,queue_next:queue_start},"sealed B2 funded tree");
    // Reload the two sealed instructions and re-derive what they spend.
    let h=4u64;let mut exits=Vec::new();let mut nullifier_accounts=Vec::new();
    for i in 0..2{
        let owner=Pubkey::new_from_array(addresses[i].solana_address().unwrap().to_bytes());
        let name=if i==0{"permit"}else{"ordinary"};
        let ix=load_ix(&fixtures,name,spp);
        let t=TransactIxData::deserialize(&ix.data[1..]).unwrap();
        assert_eq!(t.serialize().unwrap(),ix.data[1..]);
        assert!(matches!(t.circuit,CircuitId::ConfidentialSigner(2,2,3)));
        assert_eq!(t.expiry_unix_ts,EXPIRY);
        assert_eq!(t.tree_contexts.len(),1);assert_eq!(u64::from(t.tree_contexts[0].utxo_tree_root_index),h);
        assert_eq!(t.tree_contexts[0].nullifier_tree_root_index,0);
        assert_eq!(t.inputs.len(),2);assert!(t.outputs.is_empty());
        assert_eq!(t.inputs[0].nullifier_hash,notes[i*2+1].nullifier);assert_eq!(t.inputs[1].nullifier_hash,notes[i*2].nullifier);
        assert_eq!(t.interface_transfers.len(),2);
        assert!(matches!(t.interface_transfers[0],InterfaceTransfer::SolWithdrawal{amount} if amount==SOL));assert!(matches!(t.interface_transfers[1],InterfaceTransfer::SplWithdrawal{amount,..} if amount==SPL));
        assert_eq!(ix.program_id,spp);assert_eq!(ix.data[0],tag::TRANSACT);
        let mut expected=HashSet::new();expected.insert(owners[i]);expected.insert(owner);
        let actual:HashSet<_>=ix.accounts.iter().filter(|m|m.is_signer).map(|m|m.pubkey).collect();assert_eq!(actual,expected);
        assert!(!ix.accounts.iter().any(|x|x.pubkey==fixture_program));
        let mut nfs=Vec::new();for n in &notes[i*2..i*2+2]{let k=pda::nullifier_pda(&tree,&n.nullifier).0;assert!(ix.accounts.iter().any(|x|x.pubkey==k&&x.is_writable&&!x.is_signer));nfs.push(k);}
        nullifier_accounts.push(nfs);exits.push(ix);
    }
    if phase!="genesis" {
        // Authenticate account bytes fetched from the signed local ledger.
        let name=if phase=="funded"{"tree.funded.bin"}else{"tree.final.bin"};
        let ledger_bytes=fs::read(out.join("ledger-state").join(name)).unwrap();
        let ledger=tree_view(&ledger_bytes,tree);
        assert_eq!(ledger.leaves,4,"ledger leaf count");
        assert_eq!(ledger.root_index,h,"each deposit must land in its own slot; rerun on a fresh ledger");
        assert_eq!(ledger.history,roots,"ledger root history");
        assert_eq!(ledger.root,roots[4]);assert_eq!(ledger.nullifier_root,nf_root);
        let spent:u64=if phase=="funded"{0}else{4};
        assert_eq!(ledger.queue_next,queue_start+spent,"ledger nullifier queue");
        let reference=if phase=="funded"{"funded.tree.bin"}else{"b2-after/tree.bin"};
        let mollusk_bytes=fs::read(fixtures.join(reference)).unwrap();
        assert_eq!(tree_view(&mollusk_bytes,tree),ledger,"ledger and B2 Mollusk tree views");
        // Informational only: where the raw bytes differ from the Mollusk run (slot bookkeeping is expected).
        let ranges=diff_ranges(&mollusk_bytes,&ledger_bytes);
        println!("GHOST V46B3 LEDGER TREE BYTE DIFF phase={phase} ranges={} bytes={} detail={:?}",ranges.len(),ranges.iter().map(|r|r.1-r.0+1).sum::<usize>(),ranges.iter().take(8).collect::<Vec<_>>());
        println!("GHOST V46B3 LEDGER ROOT HISTORY AUTHENTICATED phase={phase} leaves=4 root_index={h} queue_advance={spent} root={}",hex(&ledger.root));
        return;
    }
    // genesis: rebuild the B2 starting accounts under Mollusk with the pinned token ELF.
    let mut m=Mollusk::default();m.compute_budget.compute_unit_limit=1_400_000;m.warp_to_slot(70);m.sysvars.clock.unix_timestamp=1_800_000_000;
    m.add_program_with_loader_and_elf(&spp,&LOADER_V3,&fs::read(out.join("spp.so")).unwrap());let token_elf=fs::read(out.join("token.so")).unwrap();m.add_program_with_loader_and_elf(&token_pid,&LOADER_V2,&token_elf);
    m.add_program_with_loader_and_elf(&fixture_program,&LOADER_V3,&fs::read(out.join("sbf/ghost_atomic_cpi_gate.so")).unwrap());
    let rent=m.sysvars.rent.minimum_balance(0);let mint_rent=m.sysvars.rent.minimum_balance(82);let token_rent=m.sysvars.rent.minimum_balance(165);let tree_rent=m.sysvars.rent.minimum_balance(data.len());let marker_rent=m.sysvars.rent.minimum_balance(1);
    let tree_len=data.len();
    let mut a=vec![(tree,acct(spp,data,tree_rent+10_000_000_000)),(spp,create_program_account_loader_v3(&spp)),keyed_account_for_system_program(),(sol,acct(sys,vec![],rent)),(auth,acct(sys,vec![],rent)),(token_pid,create_program_account_loader_v2(&token_elf)),(mint,acct(token_pid,vec![0;82],mint_rent)),(vault,acct(token_pid,vec![0;165],token_rent))];
    for i in 0..2{a.push((owners[i],acct(sys,vec![],10_000_000_000)));a.push((atas[i],acct(token_pid,vec![0;165],token_rent)));}
    a.push((reserve,acct(sys,vec![],rent)));
    a.push((fixture_program,create_program_account_loader_v3(&fixture_program)));
    a.push((marker,acct(fixture_program,vec![0],marker_rent)));
    assert_eq!(a.iter().map(|(k,_)|*k).collect::<HashSet<_>>().len(),a.len());
    let rw=|k|AccountMeta::new(k,false);let ro=|k|AccountMeta::new_readonly(k,false);let tx=|accounts,data|Instruction{program_id:token_pid,accounts,data};
    let mut d=vec![20,6];d.extend_from_slice(owners[0].as_ref());d.push(0);a=run(&m,&tx(vec![rw(mint)],d),&a,"initialize_mint");
    for (key,owner) in [(vault,auth),(atas[0],owners[0]),(atas[1],owners[1])]{let mut d=vec![18];d.extend_from_slice(owner.as_ref());a=run(&m,&tx(vec![rw(key),ro(mint)],d),&a,"initialize_token_account");}
    for dest in atas{let mut d=vec![7];d.extend_from_slice(&MINTED.to_le_bytes());a=run(&m,&tx(vec![rw(mint),rw(dest),AccountMeta::new_readonly(owners[0],true)],d),&a,"mint_synthetic_supply");}
    assert_eq!(get(&a,&sol).lamports,rent);assert_eq!(token(get(&a,&vault)),0);
    for i in 0..2{assert_eq!(token(get(&a,&atas[i])),MINTED);assert_eq!(get(&a,&owners[i]).lamports,10_000_000_000);}
    assert_eq!(tree_view(&get(&a,&tree).data,tree),fresh);
    // Unchanged accounts of the sealed B2 run must equal this recreated starting state.
    let b2=out.join("fixture/b2-before");let rows=fs::read_to_string(b2.join("accounts.tsv")).unwrap();
    for (name,key) in [("mint",mint),("reserve",reserve),("marker",marker)]{
        let row=rows.lines().find(|l|l.split(' ').next()==Some(name)).unwrap();let x=get(&a,&key);
        assert_eq!(row,format!("{name} {key} {} {} {}",x.owner,x.lamports,x.executable),"B2 {name} row");
        assert_eq!(fs::read(b2.join(format!("{name}.bin"))).unwrap(),x.data,"B2 {name} data");
    }
    // Export the starting accounts for the validator's genesis.
    let genesis=out.join("genesis");
    let roles=[("marker",marker),("reserve",reserve),("payer",owners[0]),("other",owners[1]),("tree",tree),("sol_vault",sol),("cpi_authority",auth),("spl_vault",vault),("mint",mint),("payer_token",atas[0]),("other_token",atas[1])];
    snapshot(&genesis.join("accounts"),&a,&roles);
    let mut keys_tsv=String::new();
    for (name,key) in [("reserve_nf_0",nullifier_accounts[0][0]),("reserve_nf_1",nullifier_accounts[0][1]),("ordinary_nf_0",nullifier_accounts[1][0]),("ordinary_nf_1",nullifier_accounts[1][1]),("spp_program",spp),("token_program",token_pid),("fixture_program",fixture_program),("system_program",sys)]{keys_tsv.push_str(&format!("{name} {key}\n"));}
    fs::write(genesis.join("keys.tsv"),keys_tsv).unwrap();
    let mut rent_tsv=String::new();for n in [0usize,1,11,82,165,tree_len]{rent_tsv.push_str(&format!("{n} {}\n",m.sysvars.rent.minimum_balance(n)));}
    fs::write(genesis.join("rent.tsv"),rent_tsv).unwrap();
    // The rent sysvar exactly as programs read it in this Mollusk runtime. SPP funds each nullifier record with
    // (128 + size) x its first field, so the signed ledger must expose the same first field.
    let (rent_id,rent_account)=m.sysvars.keyed_account_for_rent_sysvar();
    assert_eq!(rent_id.to_string(),"SysvarRent111111111111111111111111111111111");assert_eq!(rent_account.data.len(),17);
    let per_byte=u64::from_le_bytes(rent_account.data[..8].try_into().unwrap());
    for n in [0usize,1,11,82,165,tree_len]{assert_eq!(per_byte*(128+n as u64),m.sysvars.rent.minimum_balance(n),"rent sysvar first field");}
    fs::write(genesis.join("rent-sysvar.bin"),&rent_account.data).unwrap();
    println!("GHOST V46B3 MOLLUSK RENT SYSVAR lamports_per_byte={per_byte} hex={}",hex(&rent_account.data));
    fs::write(genesis.join("expected-roots.bin"),roots.concat()).unwrap();
    // Instructions for the signed ledger. Everything is built here; the driver only signs and submits.
    let ixdir=genesis.join("ix");fs::create_dir(&ixdir).unwrap();
    for i in 0..2{for j in 0..2{
        let (kind,amount)=if j==0{(DepositAsset::Sol,SOL)}else{(DepositAsset::Spl(DepositSplAccounts{mint,user_token:atas[i],token_program:token_pid}),SPL)};
        let ix=deposit(tree,&keys[i],&addresses[i],kind,amount);
        assert_eq!(ix.accounts[0].pubkey,tree);assert_eq!(ix.accounts[1].pubkey,owners[i]);
        save_ix(&ixdir,&format!("deposit-{}",i*2+j),&ix);
    }}
    save_ix(&ixdir,"ordinary",&exits[1]);
    // No top-level PDA signature: only the adapter can produce it, by CPI.
    let mut metas=vec![AccountMeta::new(marker,false)];
    metas.extend(exits[0].accounts.iter().map(|x|{let mut v=x.clone();if v.pubkey==reserve{v.is_signer=false;}v}));
    let outer=Instruction{program_id:fixture_program,accounts:metas,data:vec![0]};
    assert_eq!(outer.accounts.iter().filter(|x|x.is_signer).map(|x|x.pubkey).collect::<HashSet<_>>(),HashSet::from([owners[0]]));
    assert!(outer.accounts.iter().any(|x|x.pubkey==reserve&&!x.is_signer));
    save_ix(&ixdir,"outer",&outer);
    let mut wrong=outer.clone();wrong.data=vec![1];save_ix(&ixdir,"wrong_command",&wrong);
    let mut wrong=outer.clone();for x in &mut wrong.accounts{if x.pubkey==owners[0]{x.is_signer=false;}}
    assert!(!wrong.accounts.iter().any(|x|x.is_signer));save_ix(&ixdir,"missing_owner_authorization",&wrong);
    let mut wrong=outer.clone();for x in &mut wrong.accounts{if x.pubkey==atas[0]{x.pubkey=atas[1];}}
    assert_ne!(wrong.accounts,outer.accounts);save_ix(&ixdir,"wrong_fixed_account",&wrong);
    // Direct native attempts on the reserve notes, without the adapter.
    let mut direct=exits[0].clone();let mut changed=0;for x in &mut direct.accounts{if x.pubkey==reserve{x.is_signer=false;changed+=1;}}
    assert_eq!(changed,1);assert_eq!(direct.accounts.iter().filter(|x|x.is_signer).map(|x|x.pubkey).collect::<HashSet<_>>(),HashSet::from([owners[0]]));
    save_ix(&ixdir,"reserve_unsigned_top_level",&direct);
    let mut direct=exits[0].clone();let mut changed=0;for x in &mut direct.accounts{if x.pubkey==reserve{*x=AccountMeta::new_readonly(owners[0],true);changed+=1;}}
    assert_eq!(changed,1);assert!(!direct.accounts.iter().any(|x|x.pubkey==reserve));
    save_ix(&ixdir,"payer_substituted_as_owner",&direct);
    println!("GHOST V46B3 GENESIS EXPORTED accounts={} instructions=11 tree_bytes={tree_len} root={}",roles.len(),hex(&roots[4]));
}
V46B3_HOST_RUST
cat > "$C/driver.py" <<'V46B3_DRIVER_PY'
"""V46B3 local signed-ledger driver. Loopback RPC only; synthetic seeded keys only. Never deploy.

Builds, signs and submits legacy Solana transactions for instructions that the Rust
genesis phase exported. Standard library only: no wallet files, no CLI config, no proxy.
"""
import base64, hashlib, json, os, sys, time, urllib.request
from pathlib import Path

# ---------- base58 ----------
ALPHABET = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz'

def b58e(b):
    n = int.from_bytes(b, 'big'); out = ''
    while n: n, r = divmod(n, 58); out = ALPHABET[r] + out
    return '1' * (len(b) - len(b.lstrip(b'\0'))) + out

def b58d(s):
    n = 0
    for c in s: n = n * 58 + ALPHABET.index(c)
    return b'\0' * (len(s) - len(s.lstrip('1'))) + n.to_bytes((n.bit_length() + 7) // 8, 'big')

# ---------- Ed25519 (RFC 8032), for the two synthetic test payers only ----------
P = 2 ** 255 - 19
L = 2 ** 252 + 27742317777372353535851937790883648493
D = -121665 * pow(121666, P - 2, P) % P
SQRT_M1 = pow(2, (P - 1) // 4, P)

def _add(p, q):
    x1, y1, z1, t1 = p; x2, y2, z2, t2 = q
    a = (y1 - x1) * (y2 - x2) % P; b = (y1 + x1) * (y2 + x2) % P
    c = 2 * t1 * t2 * D % P; d = 2 * z1 * z2 % P
    e, f, g, h = b - a, d - c, d + c, b + a
    return (e * f % P, g * h % P, f * g % P, e * h % P)

def _mul(s, p):
    q = (0, 1, 1, 0)
    while s:
        if s & 1: q = _add(q, p)
        p = _add(p, p); s >>= 1
    return q

def _recover_x(y, sign):
    if y >= P: return None
    x2 = (y * y - 1) * pow(D * y * y + 1, P - 2, P) % P
    if x2 == 0: return None if sign else 0
    x = pow(x2, (P + 3) // 8, P)
    if (x * x - x2) % P: x = x * SQRT_M1 % P
    if (x * x - x2) % P: return None
    return P - x if (x & 1) != sign else x

_GY = 4 * pow(5, P - 2, P) % P
_GX = _recover_x(_GY, 0)
G = (_GX, _GY, 1, _GX * _GY % P)

def _compress(p):
    x, y, z, _ = p; zi = pow(z, P - 2, P); x = x * zi % P; y = y * zi % P
    return (y | ((x & 1) << 255)).to_bytes(32, 'little')

def _decompress(b):
    if len(b) != 32: return None
    y = int.from_bytes(b, 'little'); sign = y >> 255; y &= (1 << 255) - 1
    x = _recover_x(y, sign)
    return None if x is None else (x, y, 1, x * y % P)

def _expand(seed):
    h = hashlib.sha512(seed).digest()
    a = int.from_bytes(h[:32], 'little'); a &= (1 << 254) - 8; a |= 1 << 254
    return a, h[32:]

def ed_public(seed):
    return _compress(_mul(_expand(seed)[0], G))

def ed_sign(seed, msg):
    a, prefix = _expand(seed); pub = _compress(_mul(a, G))
    r = int.from_bytes(hashlib.sha512(prefix + msg).digest(), 'little') % L
    rb = _compress(_mul(r, G))
    h = int.from_bytes(hashlib.sha512(rb + pub + msg).digest(), 'little') % L
    return rb + ((r + h * a) % L).to_bytes(32, 'little')

def ed_verify(pub, msg, sig):
    if len(sig) != 64: return False
    a = _decompress(pub); r = _decompress(sig[:32]); s = int.from_bytes(sig[32:], 'little')
    if a is None or r is None or s >= L: return False
    h = int.from_bytes(hashlib.sha512(sig[:32] + pub + msg).digest(), 'little') % L
    return _compress(_mul(s, G)) == _compress(_add(r, _mul(h, a)))

def ed_selftest():
    for seed, pub, msg, sig in [
        ('9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60', 'd75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a', '',
         'e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b'),
        ('4ccd089b28ff96da9db6c346ec114e0f5b8a319f35aba624da8cf6ed4fb8a6fb', '3d4017c3e843895a92b70aa74d1b7ebc9c982ccf2ec4968cc0cd55f12af4660c', '72',
         '92a009a9f0d4cab8720e820b5f642540a2b27b5416503f8fb3762223ebdb69da085ac1e43e15996e458f3613d0f11d8c387b2eaeb4302aeeb00d291612bb0c00')]:
        s, m = bytes.fromhex(seed), bytes.fromhex(msg)
        assert ed_public(s).hex() == pub and ed_sign(s, m).hex() == sig and ed_verify(bytes.fromhex(pub), m, bytes.fromhex(sig))
        assert not ed_verify(bytes.fromhex(pub), m + b'x', bytes.fromhex(sig))

# ---------- legacy transaction wire format ----------
COMPUTE_BUDGET = b58d('ComputeBudget111111111111111111111111111111')
CU_LIMIT = 1_400_000
PACKET = 1232

def cu16(n):
    out = b''
    while True:
        b = n & 0x7f; n >>= 7
        if n: out += bytes([b | 0x80])
        else: return out + bytes([b])

def read_ix(root, name):
    raw = (root / f'{name}.metas').read_bytes(); assert raw and len(raw) % 34 == 0, name
    metas = [(raw[i:i + 32], raw[i + 32], raw[i + 33]) for i in range(0, len(raw), 34)]
    assert all(s in (0, 1) and w in (0, 1) for _, s, w in metas), name
    program = (root / f'{name}.program').read_bytes(); assert len(program) == 32, name
    return program, [(k, bool(s), bool(w)) for k, s, w in metas], (root / f'{name}.data').read_bytes()

def compile_message(payer, instructions, blockhash):
    """Legacy message. Key order follows the Solana SDK: payer, then each privilege class sorted by key."""
    flags = {payer: [True, True]}
    for program, metas, _ in instructions:
        flags.setdefault(program, [False, False])
        for key, signer, writable in metas:
            f = flags.setdefault(key, [False, False]); f[0] |= signer; f[1] |= writable
    rest = sorted(k for k in flags if k != payer)
    ws = [payer] + [k for k in rest if flags[k][0] and flags[k][1]]
    rs = [k for k in rest if flags[k][0] and not flags[k][1]]
    wn = [k for k in rest if not flags[k][0] and flags[k][1]]
    rn = [k for k in rest if not flags[k][0] and not flags[k][1]]
    keys = ws + rs + wn + rn; assert len(keys) <= 64 and len(blockhash) == 32
    index = {k: i for i, k in enumerate(keys)}
    out = bytes([len(ws) + len(rs), len(rs), len(rn)]) + cu16(len(keys)) + b''.join(keys) + blockhash + cu16(len(instructions))
    for program, metas, data in instructions:
        out += bytes([index[program]]) + cu16(len(metas)) + bytes(index[k] for k, _, _ in metas) + cu16(len(data)) + data
    return out, keys[:len(ws) + len(rs)]

def sign_transaction(message, signers, seeds):
    sigs = []
    for key in signers:
        assert key in seeds, 'no synthetic key for required signer ' + b58e(key)
        sigs.append(ed_sign(seeds[key], message))
    raw = cu16(len(sigs)) + b''.join(sigs) + message
    assert len(raw) <= PACKET, f'transaction is {len(raw)} bytes; the legacy packet limit is {PACKET}'
    return raw, sigs

# ---------- loopback JSON-RPC ----------
class RpcError(Exception):
    pass

class Rpc:
    def __init__(self, url):
        assert url.startswith('http://127.0.0.1:'), 'loopback only'
        self.url = url; self.n = 0
        self.opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))

    def call(self, method, params=None, timeout=60):
        self.n += 1
        body = json.dumps({'jsonrpc': '2.0', 'id': self.n, 'method': method, 'params': params or []}).encode()
        req = urllib.request.Request(self.url, data=body, headers={'Content-Type': 'application/json'})
        with self.opener.open(req, timeout=timeout) as r:
            reply = json.loads(r.read())
        if reply.get('error') is not None:
            raise RpcError(f'{method}: {json.dumps(reply["error"])[:600]}')
        return reply['result']

def jwrite(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, indent=1, sort_keys=True) + '\n')

def sha(b):
    return hashlib.sha256(b).hexdigest()

SYSTEM = '11111111111111111111111111111111'
LOADER_V3 = 'BPFLoaderUpgradeab1e11111111111111111111111'
SYSVAR_OWNER = 'Sysvar1111111111111111111111111111111111111'
RENT_SYSVAR = 'SysvarRent111111111111111111111111111111111'
VALIDATOR_VERSION = '4.3.2'  # the Agave line of the Mollusk runtime B2 ran on, and the validator V45 FIX1 pinned
SOL, SPL, MINTED, EXPIRY = 100_000_000, 1000, 100_000, 1_900_000_000
SEEDS = {'payer': bytes([125]) * 32, 'other': bytes([126]) * 32}
BIG = {'tree'}  # stored by hash in step snapshots; raw bytes are kept at the checkpoints
# label, instruction file, fee payer, expected custom error of the main instruction (None = must succeed)
FUND = [('deposit-0', 'deposit-0', 'payer', None), ('deposit-1', 'deposit-1', 'payer', None),
        ('deposit-2', 'deposit-2', 'other', None), ('deposit-3', 'deposit-3', 'other', None)]
SETTLE = [('ordinary_exit', 'ordinary', 'other', None),
          ('ordinary_exit_replay', 'ordinary', 'other', 7043),
          ('reserve_unsigned_top_level', 'reserve_unsigned_top_level', 'payer', 7009),
          ('payer_substituted_as_owner', 'payer_substituted_as_owner', 'payer', 7008),
          ('wrong_command', 'wrong_command', 'payer', 7460),
          ('missing_owner_authorization', 'missing_owner_authorization', 'other', 7462),
          ('wrong_fixed_account', 'wrong_fixed_account', 'payer', 7462),
          ('reserve_settlement', 'outer', 'payer', None),
          ('consumed_permit', 'outer', 'payer', 7461)]

class Gate:
    def __init__(self, candidate):
        self.c = Path(candidate); self.e = self.c / 'evidence'; self.g = self.c / 'genesis'
        self.state_path = self.e / 'driver-state.json'
        self.state = json.loads(self.state_path.read_text()) if self.state_path.exists() else {'steps': []}
        self.genesis = {}
        for row in (self.g / 'accounts/accounts.tsv').read_text().splitlines():
            name, key, owner, lamports, executable = row.split(' ')
            assert name not in self.genesis and executable == 'false'
            self.genesis[name] = {'pubkey': key, 'owner': owner, 'lamports': int(lamports), 'executable': False,
                                  'data': (self.g / f'accounts/{name}.bin').read_bytes()}
        self.keys = {n: a['pubkey'] for n, a in self.genesis.items()}
        self.programs = {}
        for row in (self.g / 'keys.tsv').read_text().splitlines():
            name, key = row.split(' ')
            (self.programs if name.endswith('_program') else self.keys)[name] = key
        assert len(self.keys) == 15 and len(set(self.keys.values())) == 15, 'tracked account set'
        self.rent = {int(a): int(b) for a, b in (r.split(' ') for r in (self.g / 'rent.tsv').read_text().splitlines())}
        ed_selftest()
        self.seeds = {}
        for name, seed in SEEDS.items():
            pub = ed_public(seed); assert b58e(pub) == self.keys[name], f'synthetic {name} key does not match the fixture'
            self.seeds[pub] = seed
        if 'rpc' in self.state: self.rpc = Rpc(self.state['rpc'])

    def save(self):
        jwrite(self.state_path, self.state)

    def log(self, text):
        print(text, flush=True)

    # ----- account reads -----
    def fetch(self, keys, commitment='confirmed', min_slot=None):
        config = {'encoding': 'base64', 'commitment': commitment}
        if min_slot is not None: config['minContextSlot'] = min_slot
        deadline = time.time() + 90
        while True:
            try:
                r = self.rpc.call('getMultipleAccounts', [keys, config]); break
            except RpcError as error:
                if min_slot is None or time.time() > deadline: raise
                last = str(error); time.sleep(0.2)
        assert len(r['value']) == len(keys)
        out = []
        for v in r['value']:
            if v is None: out.append(None); continue
            assert v['data'][1] == 'base64'
            out.append({'owner': v['owner'], 'lamports': v['lamports'], 'executable': v['executable'], 'data': base64.b64decode(v['data'][0])})
        return r['context']['slot'], out

    def snapshot(self, commitment='confirmed', min_slot=None):
        names = sorted(self.keys)
        slot, values = self.fetch([self.keys[n] for n in names], commitment, min_slot)
        accounts = {}
        for name, v in zip(names, values):
            if v is None: accounts[name] = None; continue
            row = {'pubkey': self.keys[name], 'owner': v['owner'], 'lamports': v['lamports'], 'executable': v['executable'],
                   'space': len(v['data']), 'sha256': sha(v['data'])}
            if name not in BIG: row['data'] = base64.b64encode(v['data']).decode()
            accounts[name] = row
        raw = {n: (None if v is None else v['data']) for n, v in zip(names, values)}
        return {'slot': slot, 'commitment': commitment, 'accounts': accounts}, raw

    # ----- one signed transaction -----
    def fresh_blockhash(self):
        used = self.state.get('last_blockhash')
        deadline = time.time() + 30
        while True:
            r = self.rpc.call('getLatestBlockhash', [{'commitment': 'confirmed'}])['value']
            if r['blockhash'] != used: break
            assert time.time() < deadline, 'blockhash did not advance'
            time.sleep(0.1)
        self.state['last_blockhash'] = r['blockhash']
        return r

    def submit(self, label, ix_name, payer_name, expected):
        number = len(self.state['steps']) + 1; tag = f'{number:02d}-{label}'
        program, metas, data = read_ix(self.g / 'ix', ix_name)
        payer = b58d(self.keys[payer_name])
        before, _ = self.snapshot()
        previous = self.state.get('last_after')
        if previous is not None:
            assert before['accounts'] == previous, f'{label}: ledger state changed between transactions'
        jwrite(self.e / f'snapshots/{tag}.before.json', before)
        recent = self.fresh_blockhash()
        budget = (COMPUTE_BUDGET, [], bytes([2]) + CU_LIMIT.to_bytes(4, 'little'))
        message, signers = compile_message(payer, [budget, (program, metas, data)], b58d(recent['blockhash']))
        raw, sigs = sign_transaction(message, signers, self.seeds)
        signature = b58e(sigs[0])
        record = {'label': label, 'number': number, 'instruction': ix_name, 'fee_payer': payer_name, 'expected_custom_error': expected,
                  'signature': signature, 'signers': [b58e(k) for k in signers], 'bytes': len(raw), 'message_sha256': sha(message),
                  'raw_base64': base64.b64encode(raw).decode(), 'recent_blockhash': recent['blockhash']}
        jwrite(self.e / f'tx/{tag}.json', record)
        sent = self.rpc.call('sendTransaction', [record['raw_base64'], {'encoding': 'base64', 'skipPreflight': True}])
        assert sent == signature, f'{label}: RPC returned a different signature'
        status = self.confirm(label, record, recent)
        tx = self.transaction(signature, 'confirmed')
        record.update({'slot': tx['slot'], 'block_time': tx.get('blockTime'), 'fee': tx['meta']['fee'], 'err': tx['meta']['err'],
                       'status_err': status['err'], 'logs': tx['meta'].get('logMessages') or [],
                       'compute_units': tx['meta'].get('computeUnitsConsumed'), 'inner': inner_instructions(tx)})
        after, raw_accounts = self.snapshot(min_slot=tx['slot'])
        jwrite(self.e / f'snapshots/{tag}.after.json', after)
        jwrite(self.e / f'tx/{tag}.json', record)
        want = None if expected is None else {'InstructionError': [1, {'Custom': expected}]}
        if not (status['err'] == tx['meta']['err'] == want):
            jwrite(self.e / f'tx/{tag}.unexpected.json', {'expected': want, 'status_error': status['err'], 'transaction_error': tx['meta']['err'],
                                                          'slot': tx['slot'], 'fee': tx['meta']['fee'], 'logs': record['logs'][-40:]})
            for line in record['logs'][-30:]: print('  ledger log: ' + line, flush=True)
            raise AssertionError(f'{label}: expected {want}, ledger recorded {tx["meta"]["err"]}; see evidence/tx/{tag}.unexpected.json')
        assert tx['slot'] == status['slot'] and after['slot'] >= tx['slot']
        if expected is not None:
            unchanged_except_fee(label, before['accounts'], after['accounts'], payer_name, record['fee'])
        self.state['steps'].append({'label': label, 'tag': tag, 'signature': signature, 'slot': tx['slot'], 'fee': record['fee'],
                                    'fee_payer': payer_name, 'expected_custom_error': expected})
        self.state['last_after'] = after['accounts']
        self.save()
        outcome = 'ACCEPTED' if expected is None else f'REJECTED custom={expected} unchanged_except_fee=true'
        self.log(f'GHOST V46B3 SIGNED {outcome} {label} slot={tx["slot"]} fee={record["fee"]} cu={record["compute_units"]} bytes={len(raw)}')
        return record, before['accounts'], after['accounts'], raw_accounts

    def confirm(self, label, record, recent):
        deadline = time.time() + 90
        while time.time() < deadline:
            value = self.rpc.call('getSignatureStatuses', [[record['signature']], {'searchTransactionHistory': True}])['value'][0]
            if value is not None and value.get('confirmationStatus') in ('confirmed', 'finalized'):
                return value
            time.sleep(0.2)
        # Never landed: record why, without resending anything.
        diagnosis = {'label': label, 'signature': record['signature'], 'last_valid_block_height': recent['lastValidBlockHeight']}
        try:
            diagnosis['block_height'] = self.rpc.call('getBlockHeight', [{'commitment': 'confirmed'}])
            diagnosis['simulation'] = self.rpc.call('simulateTransaction', [record['raw_base64'], {'encoding': 'base64', 'sigVerify': True, 'commitment': 'confirmed'}])['value']
        except Exception as error:  # diagnostics only
            diagnosis['diagnostic_error'] = str(error)[:400]
        jwrite(self.e / f'tx/{record["number"]:02d}-{label}.dropped.json', diagnosis)
        raise AssertionError(f'{label}: transaction did not confirm within 90 seconds; see the .dropped.json evidence')

    def transaction(self, signature, commitment):
        deadline = time.time() + 60
        while True:
            tx = self.rpc.call('getTransaction', [signature, {'encoding': 'json', 'commitment': commitment, 'maxSupportedTransactionVersion': 0}])
            if tx is not None and tx.get('meta') is not None: return tx
            assert time.time() < deadline, 'transaction record unavailable'
            time.sleep(0.2)

def inner_instructions(tx):
    keys = tx['transaction']['message']['accountKeys']
    out = []
    for group in tx['meta'].get('innerInstructions') or []:
        for ix in group['instructions']:
            out.append({'outer_index': group['index'], 'program': keys[ix['programIdIndex']], 'stack_height': ix.get('stackHeight'),
                        'accounts': [keys[i] for i in ix['accounts']], 'data_sha256': sha(b58d(ix['data'])), 'data_len': len(b58d(ix['data']))})
    return out

def unchanged_except_fee(label, before, after, payer, fee):
    assert set(before) == set(after)
    for name in before:
        if name == payer:
            b, a = dict(before[name]), dict(after[name]); assert b.pop('lamports') - a.pop('lamports') == fee and b == a, f'{label}: fee payer changed beyond the fee'
        else:
            assert before[name] == after[name], f'{label}: {name} changed in a rejected transaction'

def token_amount(row):
    data = base64.b64decode(row['data']); assert len(data) == 165
    return int.from_bytes(data[64:72], 'little')

def same_token_account_except_amount(b, a):
    db, da = base64.b64decode(b['data']), base64.b64decode(a['data'])
    return {k: v for k, v in b.items() if k not in ('data', 'sha256')} == {k: v for k, v in a.items() if k not in ('data', 'sha256')} and db[:64] + db[72:] == da[:64] + da[72:]

def only_changed(label, before, after, allowed):
    for name in before:
        if name not in allowed: assert before[name] == after[name], f'{label}: unexpected change in {name}'

# ---------- commands ----------
def cmd_accounts(gate):
    """Rust-exported starting accounts -> the JSON files a local validator loads at genesis."""
    out = gate.g / 'validator-accounts'; out.mkdir()
    for name, a in sorted(gate.genesis.items()):
        assert a['lamports'] >= gate.rent[len(a['data'])], f'{name} would not be rent exempt'
        jwrite(out / f'{name}.json', {'pubkey': a['pubkey'], 'account': {'lamports': a['lamports'], 'data': [base64.b64encode(a['data']).decode(), 'base64'],
               'owner': a['owner'], 'executable': False, 'rentEpoch': 18446744073709551615}})
    # The three programs are not genesis account files: the validator loads the pinned ELFs itself
    # (--upgradeable-program ... none), as the V45 FIX1 signed runs did.
    print(f'GHOST V46B3 GENESIS ACCOUNT FILES WRITTEN count={len(gate.genesis)}')
    for name in ('spp_program', 'token_program', 'fixture_program'):
        print(f'PROGRAM {name} {gate.programs[name]}')

def cmd_ready(gate, port, pid):
    rpc = Rpc(f'http://127.0.0.1:{int(port)}'); pid = int(pid)
    deadline = time.time() + 180
    while True:
        try:
            os.kill(pid, 0)
        except OSError:
            raise SystemExit('The local validator process exited during startup; see evidence/validator.stdout.txt and ledger/validator.log')
        try:
            if rpc.call('getHealth', timeout=5) == 'ok' and rpc.call('getSlot', [{'commitment': 'confirmed'}], timeout=5) >= 2: break
        except Exception as error:
            last = error
        if time.time() > deadline: raise SystemExit(f'Local validator RPC did not become healthy in 180 seconds: {last}')
        time.sleep(0.5)
    gate.rpc = rpc; gate.state.update({'rpc': rpc.url, 'validator_pid': pid}); gate.save()
    identity = {'rpc': rpc.url, 'version': rpc.call('getVersion'), 'genesis_hash': rpc.call('getGenesisHash'),
                'validator_identity': rpc.call('getIdentity')['identity'], 'first_slot_seen': rpc.call('getSlot', [{'commitment': 'confirmed'}])}
    core = identity['version'].get('solana-core')
    if core != VALIDATOR_VERSION:
        raise SystemExit(f'The ledger reports validator version {core}; this gate runs only on the pinned Agave {VALIDATOR_VERSION} validator.')
    # Rent must equal the Mollusk rent the fixture was built with, or exact lamport reconciliation is meaningless.
    identity['rent'] = {}
    for size, lamports in sorted(gate.rent.items()):
        got = rpc.call('getMinimumBalanceForRentExemption', [size]); identity['rent'][str(size)] = got
        assert got == lamports, f'validator rent for {size} bytes is {got}, fixture expects {lamports}'
    # Equal minimum balances are not enough. SPP 1.0.0 funds each nullifier record with (128 + size) x the FIRST
    # field of the rent sysvar. A validator that still stores lamports-per-byte-year with a 2.0 threshold reports the
    # same minimum balances over RPC, yet SPP would fund the records at half of them and every spend would be
    # refused as InsufficientFundsForRent. Read the sysvar itself.
    mollusk = (gate.g / 'rent-sysvar.bin').read_bytes(); assert len(mollusk) == 17
    _, (sysvar,) = gate.fetch([RENT_SYSVAR])
    assert sysvar is not None and sysvar['owner'] == SYSVAR_OWNER and len(sysvar['data']) == 17, 'rent sysvar account is missing or malformed'
    per_byte = int.from_bytes(sysvar['data'][:8], 'little')
    identity['rent_sysvar'] = {'address': RENT_SYSVAR, 'hex': sysvar['data'].hex(), 'mollusk_hex': mollusk.hex(), 'first_field': per_byte,
                               'equals_mollusk': sysvar['data'] == mollusk}
    for size in [11] + sorted(set(gate.rent) - {11}):   # 11 bytes: the nullifier record
        if per_byte * (128 + size) != gate.rent[size]:
            jwrite(gate.e / 'ledger.rejected.json', identity)
            raise SystemExit(f'This validator stores {per_byte} in the first field of the rent sysvar, so SPP would fund a {size}-byte account with '
                             f'{per_byte * (128 + size)} lamports where the ledger requires {gate.rent[size]}. Mollusk (B2) exposed {int.from_bytes(mollusk[:8], "little")}. '
                             f'Use the pinned Agave {VALIDATOR_VERSION} validator; see evidence/ledger.rejected.json.')
    # The ledger must start from exactly the exported accounts.
    names = sorted(gate.genesis)
    _, values = gate.fetch([gate.genesis[n]['pubkey'] for n in names])
    for name, v in zip(names, values):
        g = gate.genesis[name]
        assert v is not None, f'genesis account {name} is missing from the ledger'
        assert (v['owner'], v['lamports'], v['executable'], v['data']) == (g['owner'], g['lamports'], False, g['data']), f'genesis account {name} differs on the ledger'
    _, absent = gate.fetch([gate.keys[n] for n in ('reserve_nf_0', 'reserve_nf_1', 'ordinary_nf_0', 'ordinary_nf_1')])
    assert absent == [None] * 4, 'nullifier records must not exist on a fresh ledger'
    # The ledger must execute exactly the pinned program bytes.
    identity['programs'] = {}
    (gate.c / 'ledger-state/programs').mkdir(parents=True)
    for name, path in (('spp_program', 'spp.so'), ('token_program', 'token.so'), ('fixture_program', 'sbf/ghost_atomic_cpi_gate.so')):
        elf = (gate.c / path).read_bytes()
        _, (account,) = gate.fetch([gate.programs[name]])
        assert account is not None and account['executable'], f'{name} is not an executable account on the ledger'
        assert account['owner'] == LOADER_V3 and account['data'][:4] == (2).to_bytes(4, 'little') and len(account['data']) == 36, f'{name}: not an upgradeable-loader program account'
        programdata = b58e(account['data'][4:])
        _, (pd,) = gate.fetch([programdata])
        assert pd is not None and pd['owner'] == LOADER_V3 and not pd['executable'] and len(pd['data']) >= 45 and pd['data'][:4] == (3).to_bytes(4, 'little'), f'{name}: unexpected program data account'
        # Deployed at genesis with no usable upgrade authority. Agave 4.3.2 writes "none" as Some(all-zero address);
        # an all-zero address has no usable key, and both encodings are accepted only with zero authority bytes.
        deployed, tag, authority = int.from_bytes(pd['data'][4:12], 'little'), pd['data'][12], pd['data'][13:45]
        assert deployed == 0 and tag in (0, 1) and authority == bytes(32), f'{name}: unexpected genesis deployment slot {deployed} or upgrade authority'
        loaded = pd['data'][45:]
        assert loaded[:len(elf)] == elf and not any(loaded[len(elf):]), f'{name}: ledger program bytes differ from the pinned ELF'
        (gate.c / f'ledger-state/programs/{name}.elf').write_bytes(loaded[:len(elf)])
        identity['programs'][name] = {'address': gate.programs[name], 'loader': account['owner'], 'programdata': programdata, 'upgrade_authority_tag': tag,
                                      'elf_sha256': sha(elf), 'ledger_elf_sha256': sha(loaded[:len(elf)]), 'elf_bytes': len(elf)}
    first, _ = gate.snapshot()
    jwrite(gate.e / 'snapshots/00-genesis.json', first)
    gate.state['genesis_accounts'] = first['accounts']; gate.state['last_after'] = first['accounts']; gate.save()
    jwrite(gate.e / 'ledger.json', identity)
    print(f'GHOST V46B3 LEDGER READY genesis={identity["genesis_hash"]} validator={core} programs=3 genesis_accounts={len(names)} '
          f'rent_sysvar_first_field={per_byte} rent_sysvar_equals_mollusk={str(sysvar["data"] == mollusk).lower()}')

def cmd_fund(gate):
    assert not gate.state['steps'], 'funding runs once on a fresh ledger'
    slots = []
    for index, (label, ix, payer, expected) in enumerate(FUND):
        if slots:  # each deposit must be the first tree write of its own slot
            deadline = time.time() + 30
            while gate.rpc.call('getSlot', [{'commitment': 'processed'}]) <= slots[-1]:
                assert time.time() < deadline, 'slot did not advance'
                time.sleep(0.1)
        record, b, a, raw = gate.submit(label, ix, payer, expected)
        slots.append(record['slot'])
        token = f'{payer}_token'
        tree_cost = a['tree']['lamports'] - b['tree']['lamports']; assert tree_cost >= 0
        if index % 2 == 0:
            only_changed(label, b, a, {payer, 'sol_vault', 'tree'})
            assert a['sol_vault']['lamports'] - b['sol_vault']['lamports'] == SOL
            assert b[payer]['lamports'] - a[payer]['lamports'] == SOL + tree_cost + record['fee']
        else:
            only_changed(label, b, a, {payer, token, 'spl_vault', 'tree'})
            assert token_amount(a['spl_vault']) - token_amount(b['spl_vault']) == SPL == token_amount(b[token]) - token_amount(a[token])
            assert same_token_account_except_amount(b['spl_vault'], a['spl_vault']) and same_token_account_except_amount(b[token], a[token])
            assert b[payer]['lamports'] - a[payer]['lamports'] == tree_cost + record['fee']
        assert a['tree']['sha256'] != b['tree']['sha256'] and a['tree']['space'] == b['tree']['space']
        if index == 3:
            (gate.c / 'ledger-state/tree.funded.bin').write_bytes(raw['tree'])
    assert all(x < y for x, y in zip(slots, slots[1:])), f'deposits must land in four distinct increasing slots: {slots}'
    g, a = gate.state['genesis_accounts'], gate.state['last_after']
    assert a['sol_vault']['lamports'] - g['sol_vault']['lamports'] == 2 * SOL and token_amount(a['spl_vault']) == 2 * SPL
    print(f'GHOST V46B3 SIGNED FUNDING MATCHED deposits=4 slots={",".join(map(str, slots))} reserve_sol={SOL} reserve_spl={SPL}')

def created_nullifiers(label, b, a, names, spp, rent):
    total = 0
    for name in names:
        assert b[name] is None, f'{label}: {name} already existed'
        row = a[name]; assert row is not None and row['owner'] == spp and row['space'] == 11 and not row['executable'], f'{label}: {name} is not a nullifier record'
        assert row['lamports'] == rent, f'{label}: {name} holds {row["lamports"]} lamports; the rent-exempt minimum for 11 bytes is {rent}'
        total += row['lamports']
    return total

def cmd_settle(gate):
    assert [s['label'] for s in gate.state['steps']] == [s[0] for s in FUND], 'run funding first, once'
    spp = gate.programs['spp_program']; permit = (gate.c / 'fixture/permit.data').read_bytes()
    for label, ix, payer, expected in SETTLE:
        record, b, a, _ = gate.submit(label, ix, payer, expected)
        if label == 'ordinary_exit':
            only_changed(label, b, a, {'other', 'other_token', 'sol_vault', 'spl_vault', 'tree', 'ordinary_nf_0', 'ordinary_nf_1'})
            cost = created_nullifiers(label, b, a, ('ordinary_nf_0', 'ordinary_nf_1'), spp, gate.rent[11]) + a['tree']['lamports'] - b['tree']['lamports']
            assert cost >= 0 and a['other']['lamports'] - b['other']['lamports'] == SOL - cost - record['fee']
            assert b['sol_vault']['lamports'] - a['sol_vault']['lamports'] == SOL
            assert token_amount(b['spl_vault']) - token_amount(a['spl_vault']) == SPL == token_amount(a['other_token']) - token_amount(b['other_token'])
            assert a['reserve_nf_0'] is None and a['reserve_nf_1'] is None
            print('GHOST V46B3 SIGNED ORDINARY EXIT MATCHED WITH RESERVE PRESENT user_nullifiers=2 reserve_spent=0')
        if label == 'reserve_settlement':
            only_changed(label, b, a, {'payer', 'payer_token', 'sol_vault', 'spl_vault', 'tree', 'reserve_nf_0', 'reserve_nf_1', 'marker'})
            cost = created_nullifiers(label, b, a, ('reserve_nf_0', 'reserve_nf_1'), spp, gate.rent[11]) + a['tree']['lamports'] - b['tree']['lamports']
            assert cost >= 0 and a['payer']['lamports'] - b['payer']['lamports'] == SOL - cost - record['fee']
            assert base64.b64decode(b['marker']['data']) == b'\0' and base64.b64decode(a['marker']['data']) == b'\1'
            assert {k: v for k, v in b['marker'].items() if k not in ('data', 'sha256')} == {k: v for k, v in a['marker'].items() if k not in ('data', 'sha256')}
            assert b['sol_vault']['lamports'] - a['sol_vault']['lamports'] == SOL and a['sol_vault']['lamports'] == a['reserve']['lamports'] == gate.rent[0]
            assert token_amount(b['spl_vault']) == SPL and token_amount(a['spl_vault']) == 0
            assert token_amount(a['payer_token']) == token_amount(a['other_token']) == MINTED
            # No top-level signature exists for the reserve PDA; the sealed payload ran as a CPI from the adapter.
            assert record['signers'] == [gate.keys['payer']] and gate.keys['reserve'] not in record['signers']
            cpi = [x for x in record['inner'] if x['program'] == spp and x['data_sha256'] == sha(permit) and x['data_len'] == len(permit)]
            assert len(cpi) == 1 and cpi[0]['outer_index'] == 1 and gate.keys['reserve'] in cpi[0]['accounts'], 'sealed native payload was not invoked exactly once by CPI'
            logs = '\n'.join(record['logs'])
            assert 'GHOST V46B2 EXACT FIXTURE AUTHORIZED' in logs and 'GHOST V46B2 NATIVE CPI ACCEPTED' in logs
            print('GHOST V46B3 SIGNED RESERVE SETTLEMENT MATCHED reserve_nullifiers=2 ordinary_nullifiers=2 liabilities=0 top_level_pda_signature=false')
    print(f'GHOST V46B3 SIGNED SETTLEMENT SEQUENCE COMPLETE transactions={len(gate.state["steps"])}')

def cmd_finalize(gate):
    steps = gate.state['steps']; assert [s['label'] for s in steps] == [s[0] for s in FUND + SETTLE]
    last = max(s['slot'] for s in steps); deadline = time.time() + 240
    while gate.rpc.call('getSlot', [{'commitment': 'finalized'}]) < last:
        assert time.time() < deadline, 'ledger did not finalize the last transaction in 240 seconds'
        time.sleep(0.5)
    final, raw = gate.snapshot('finalized', last)
    assert final['accounts'] == gate.state['last_after'], 'finalized state differs from the confirmed state'
    jwrite(gate.e / 'snapshots/99-final.json', final)
    (gate.c / 'ledger-state/tree.final.bin').write_bytes(raw['tree'])
    finalized = []
    for s in steps:
        tx = gate.transaction(s['signature'], 'finalized')
        want = None if s['expected_custom_error'] is None else {'InstructionError': [1, {'Custom': s['expected_custom_error']}]}
        assert (tx['slot'], tx['meta']['fee'], tx['meta']['err']) == (s['slot'], s['fee'], want), f'{s["label"]}: finalized record differs'
        finalized.append({'label': s['label'], 'signature': s['signature'], 'slot': tx['slot'], 'fee': tx['meta']['fee'], 'err': tx['meta']['err'], 'block_time': tx.get('blockTime')})
        assert tx.get('blockTime') is None or 1_700_000_000 < tx['blockTime'] < EXPIRY
    # Programs must still be the pinned bytes.
    ledger = json.loads((gate.e / 'ledger.json').read_text())
    for name, p in ledger['programs'].items():
        _, (account,) = gate.fetch([p['programdata']], 'finalized')
        loaded = account['data'][45:]
        assert sha(loaded[:p['elf_bytes']]) == p['elf_sha256'], f'{name} changed during the run'
    g, a = gate.state['genesis_accounts'], final['accounts']
    fees = sum(s['fee'] for s in steps)
    lamports = lambda rows: sum(r['lamports'] for r in rows.values() if r is not None)
    assert lamports(g) - lamports(a) == fees, 'lamports are not conserved after signature fees'
    assert token_amount(a['payer_token']) == token_amount(a['other_token']) == MINTED and token_amount(a['spl_vault']) == 0
    assert a['sol_vault'] == g['sol_vault'] and a['reserve'] == g['reserve'] and a['mint'] == g['mint'] and a['cpi_authority'] == g['cpi_authority']
    jwrite(gate.e / 'finalized.json', {'finalized_slot_at_least': last, 'transactions': finalized, 'total_fees': fees,
                                       'genesis_lamports': lamports(g), 'final_lamports': lamports(a)})
    print(f'GHOST V46B3 FINALIZED LEDGER MATCHED transactions={len(steps)} fees={fees} liabilities=0')

if __name__ == '__main__':
    gate = Gate(sys.argv[1]); command = sys.argv[2]
    {'accounts': cmd_accounts, 'ready': cmd_ready, 'fund': cmd_fund, 'settle': cmd_settle, 'finalize': cmd_finalize}[command](gate, *sys.argv[3:])
V46B3_DRIVER_PY
cat > "$C/check.py" <<'V46B3_CHECK_PY'
"""V46B3 separate reconciliation of the signed-ledger evidence. Shares no code with the driver.

Reads only files in the candidate: the exported instructions, the sealed B2 fixture and
snapshots, the recorded transactions and account snapshots. Never contacts the ledger.
"""
import base64, hashlib, json, re, sys
from pathlib import Path

c = Path(sys.argv[1]); e = c / 'evidence'; g = c / 'genesis'; fx = c / 'fixture'
sha = lambda b: hashlib.sha256(b).hexdigest()
load = lambda p: json.loads(p.read_text())
A58 = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz'

def enc58(b):
    n = int.from_bytes(b, 'big'); s = ''
    while n: n, r = divmod(n, 58); s = A58[r] + s
    return '1' * (len(b) - len(b.lstrip(b'\0'))) + s

SOL, SPL, MINTED = 100_000_000, 1000, 100_000
SYS = '11111111111111111111111111111111'; SPP = 'ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW'; TOKEN = 'TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA'
BUDGET = 'ComputeBudget111111111111111111111111111111'; FIXTURE = enc58(bytes([78]) * 32)
SPP_ELF = 'dc68dd2793403f3aa23102cfbaba580eb612def73c05685a7ef99787d08030a2'
# label, exported instruction, fee payer, required custom error (None = accepted)
PLAN = [('deposit-0', 'deposit-0', 'payer', None), ('deposit-1', 'deposit-1', 'payer', None), ('deposit-2', 'deposit-2', 'other', None),
        ('deposit-3', 'deposit-3', 'other', None), ('ordinary_exit', 'ordinary', 'other', None), ('ordinary_exit_replay', 'ordinary', 'other', 7043),
        ('reserve_unsigned_top_level', 'reserve_unsigned_top_level', 'payer', 7009), ('payer_substituted_as_owner', 'payer_substituted_as_owner', 'payer', 7008),
        ('wrong_command', 'wrong_command', 'payer', 7460), ('missing_owner_authorization', 'missing_owner_authorization', 'other', 7462),
        ('wrong_fixed_account', 'wrong_fixed_account', 'payer', 7462), ('reserve_settlement', 'outer', 'payer', None), ('consumed_permit', 'outer', 'payer', 7461)]
NAMES = set('marker reserve payer other tree sol_vault cpi_authority spl_vault mint payer_token other_token reserve_nf_0 reserve_nf_1 ordinary_nf_0 ordinary_nf_1'.split())

# ----- the three Rust phases -----
logs = {p: (e / f'{p}.txt').read_text() for p in ('genesis', 'funded', 'final')}
for text in logs.values(): assert 'test result: ok. 1 passed; 0 failed' in text
roots = (g / 'expected-roots.bin').read_bytes(); assert len(roots) == 160 and len({roots[i:i + 32] for i in range(0, 160, 32)}) == 5
root = roots[128:].hex()
m = re.findall(r'^GHOST V46B3 GENESIS EXPORTED accounts=11 instructions=11 tree_bytes=(\d+) root=([0-9a-f]{64})$', logs['genesis'], re.M)
assert len(m) == 1 and m[0][1] == root; tree_bytes = int(m[0][0])
for phase, advance in (('funded', 0), ('final', 4)):
    assert re.findall(r'^GHOST V46B3 LEDGER ROOT HISTORY AUTHENTICATED phase=(\w+) leaves=4 root_index=4 queue_advance=(\d) root=([0-9a-f]{64})$', logs[phase], re.M) == [(phase, str(advance), root)]
for name in ('tree.funded.bin', 'tree.final.bin'): assert len((c / 'ledger-state' / name).read_bytes()) == tree_bytes == len((fx / 'funded.tree.bin').read_bytes())

# ----- exported accounts and keys -----
genesis = {}
for row in (g / 'accounts/accounts.tsv').read_text().splitlines():
    name, key, owner, lamports, executable = row.split(' '); assert name not in genesis and executable == 'false'
    genesis[name] = (key, owner, int(lamports), (g / f'accounts/{name}.bin').read_bytes())
key = {n: v[0] for n, v in genesis.items()}
for row in (g / 'keys.tsv').read_text().splitlines():
    name, k = row.split(' '); key[name] = k
assert (key.pop('spp_program'), key.pop('token_program'), key.pop('fixture_program'), key.pop('system_program')) == (SPP, TOKEN, FIXTURE, SYS)
assert set(key) == NAMES and len(set(key.values())) == 15
roles = (fx / 'roles.bin').read_bytes(); assert len(roles) == 160
assert [enc58(roles[i:i + 32]) for i in range(0, 160, 32)] == [key['payer'], key['reserve'], key['marker'], SPP, FIXTURE]
rent = dict(map(int, r.split(' ')) for r in (g / 'rent.tsv').read_text().splitlines())

def ix(name):
    raw = (g / f'ix/{name}.metas').read_bytes(); assert len(raw) % 34 == 0
    return enc58((g / f'ix/{name}.program').read_bytes()), [(enc58(raw[i:i + 32]), raw[i + 32], raw[i + 33]) for i in range(0, len(raw), 34)], (g / f'ix/{name}.data').read_bytes()

# The exported instructions are the sealed B2 ones, apart from the changes each test names.
permit_metas = (fx / 'permit.metas').read_bytes(); permit_data = (fx / 'permit.data').read_bytes()
sealed = [(enc58(permit_metas[i:i + 32]), permit_metas[i + 32], permit_metas[i + 33]) for i in range(0, len(permit_metas), 34)]
assert (g / 'ix/ordinary.metas').read_bytes() == (fx / 'ordinary.metas').read_bytes() and (g / 'ix/ordinary.data').read_bytes() == (fx / 'ordinary.data').read_bytes()
assert sum(k == key['reserve'] and s == 1 and w == 0 for k, s, w in sealed) == 1 and {k for k, s, w in sealed if s} == {key['payer'], key['reserve']}
unsign = lambda rows: [(k, 0 if k == key['reserve'] else s, w) for k, s, w in rows]
outer = ix('outer')
assert outer == (FIXTURE, [(key['marker'], 0, 1)] + unsign(sealed), b'\0')
assert ix('wrong_command') == (FIXTURE, outer[1], b'\1')
assert ix('missing_owner_authorization') == (FIXTURE, [(k, 0, w) for k, s, w in outer[1]], b'\0')
assert ix('wrong_fixed_account') == (FIXTURE, [(key['other_token'] if k == key['payer_token'] else k, s, w) for k, s, w in outer[1]], b'\0')
assert ix('reserve_unsigned_top_level') == (SPP, unsign(sealed), permit_data)
assert ix('payer_substituted_as_owner') == (SPP, [(key['payer'], 1, 0) if k == key['reserve'] else (k, s, w) for k, s, w in sealed], permit_data)
assert ix('ordinary')[0] == SPP and all(ix(f'deposit-{i}')[0] == SPP for i in range(4))

# ----- ledger identity -----
ledger = load(e / 'ledger.json')
for name, path in (('spp_program', 'spp.so'), ('token_program', 'token.so'), ('fixture_program', 'sbf/ghost_atomic_cpi_gate.so')):
    p = ledger['programs'][name]; digest = sha((c / path).read_bytes())
    assert p['elf_sha256'] == p['ledger_elf_sha256'] == digest == sha((c / f'ledger-state/programs/{name}.elf').read_bytes())
assert ledger['programs']['spp_program']['elf_sha256'] == SPP_ELF
assert all(p['loader'] == 'BPFLoaderUpgradeab1e11111111111111111111111' and p['programdata'] and p['upgrade_authority_tag'] in (0, 1) for p in ledger['programs'].values()) and len(ledger['programs']) == 3
assert (ledger['programs']['spp_program']['address'], ledger['programs']['token_program']['address'], ledger['programs']['fixture_program']['address']) == (SPP, TOKEN, FIXTURE)
assert {int(k): v for k, v in ledger['rent'].items()} == rent and ledger['rpc'].startswith('http://127.0.0.1:')
# The validator: the pinned Agave line, by its own binary and by the ledger it served.
binary = load(e / 'validator.json')
assert re.match(r'^solana-test-validator 4\.3\.2(\s|$)', binary['version_line']) and ledger['version']['solana-core'] == '4.3.2' and re.fullmatch(r'[0-9a-f]{64}', binary['sha256'])
assert binary['v45_fix1_version_line'] in (None, binary['version_line'])
# SPP funds a nullifier record with (128 + size) x the first field of the rent sysvar; the ledger must agree for every size used.
sysvar = bytes.fromhex(ledger['rent_sysvar']['hex']); mollusk = (g / 'rent-sysvar.bin').read_bytes()
assert len(sysvar) == len(mollusk) == 17 and mollusk.hex() == ledger['rent_sysvar']['mollusk_hex'] and ledger['rent_sysvar']['equals_mollusk'] == (sysvar == mollusk)
per_byte = int.from_bytes(sysvar[:8], 'little'); assert per_byte == ledger['rent_sysvar']['first_field'] == int.from_bytes(mollusk[:8], 'little')
assert all(per_byte * (128 + size) == lamports for size, lamports in rent.items()) and 11 in rent
assert re.findall(r'^GHOST V46B3 MOLLUSK RENT SYSVAR lamports_per_byte=(\d+) hex=([0-9a-f]{34})$', logs['genesis'], re.M) == [(str(per_byte), mollusk.hex())]
assert not (e / 'ledger.rejected.json').exists()

# ----- snapshots -----
def snap(name):
    s = load(e / f'snapshots/{name}.json'); rows = s['accounts']; assert set(rows) == NAMES
    for n, r in rows.items():
        if r is None: continue
        assert r['pubkey'] == key[n] and r['lamports'] > 0 and (n == 'tree') == ('data' not in r)
        if 'data' in r: assert sha(base64.b64decode(r['data'])) == r['sha256'] and len(base64.b64decode(r['data'])) == r['space']
    return rows

data = lambda r: base64.b64decode(r['data'])
def tok(r):
    assert r['owner'] == TOKEN and r['space'] == 165
    return int.from_bytes(data(r)[64:72], 'little')
start = snap('00-genesis')
for n in NAMES:
    if n.endswith(('_nf_0', '_nf_1')): assert start[n] is None; continue
    k, owner, lamports, raw = genesis[n]
    assert (start[n]['owner'], start[n]['lamports'], start[n]['executable'], start[n]['sha256'], start[n]['space']) == (owner, lamports, False, sha(raw), len(raw))
assert start['tree']['space'] == tree_bytes and start['marker']['owner'] == FIXTURE and data(start['marker']) == b'\0'

def parse(raw):
    """Minimal legacy transaction reader: (signature count, signer keys, all keys, instructions)."""
    def cu(i):
        n = shift = 0
        while True:
            b = raw[i]; i += 1; n |= (b & 127) << shift; shift += 7
            if not b & 128: return n, i
    nsig, i = cu(0); body = i + 64 * nsig; i = body
    required, ro_signed, ro_unsigned = raw[i:i + 3]; assert required == nsig and raw[i] < 128; i += 3
    count, i = cu(i); keys = [enc58(raw[i + 32 * j:i + 32 * j + 32]) for j in range(count)]; i += 32 * count + 32
    n, i = cu(i); out = []
    for _ in range(n):
        program = keys[raw[i]]; i += 1; k, i = cu(i); accounts = list(raw[i:i + k]); i += k; d, i = cu(i); out.append((program, accounts, raw[i:i + d])); i += d
    assert i == len(raw)
    writable = lambda j: j < required - ro_signed or required <= j < count - ro_unsigned
    return nsig, keys[:required], keys, [(p, [(keys[j], int(j < required), int(writable(j))) for j in a], d) for p, a, d in out], sha(raw[body:])

def unchanged(b, a, payer, fee):
    for n in NAMES:
        if n == payer:
            assert b[n]['lamports'] - a[n]['lamports'] == fee and {k: v for k, v in b[n].items() if k != 'lamports'} == {k: v for k, v in a[n].items() if k != 'lamports'}
        else: assert b[n] == a[n], n

def only(b, a, allowed):
    for n in NAMES - set(allowed): assert b[n] == a[n], n

def same_but_amount(b, a):
    return {k: v for k, v in b.items() if k not in ('data', 'sha256')} == {k: v for k, v in a.items() if k not in ('data', 'sha256')} and data(b)[:64] + data(b)[72:] == data(a)[:64] + data(a)[72:]

def spent(b, a, names):
    for n in names:
        assert b[n] is None and (a[n]['owner'], a[n]['space'], a[n]['lamports'], a[n]['executable']) == (SPP, 11, rent[11], False)
    return 2 * rent[11]

state = start; records = []; fees = {'payer': 0, 'other': 0}; signatures = set(); slots = []
for number, (label, name, payer, code) in enumerate(PLAN, 1):
    tag = f'{number:02d}-{label}'; r = load(e / f'tx/{tag}.json'); b = snap(f'{tag}.before'); a = snap(f'{tag}.after')
    assert not (e / f'tx/{tag}.unexpected.json').exists() and not (e / f'tx/{tag}.dropped.json').exists()
    assert b == state, f'{label}: state changed between transactions'
    raw = base64.b64decode(r['raw_base64']); nsig, signers, keys, instructions, digest = parse(raw)
    assert len(raw) == r['bytes'] <= 1232 and digest == r['message_sha256'] and r['signature'] not in signatures; signatures.add(r['signature'])
    assert enc58(raw[1:65]) == r['signature'] and signers[0] == key[payer] and set(signers) <= {key['payer'], key['other']} and key['reserve'] not in signers
    assert len(instructions) == 2 and instructions[0] == (BUDGET, [], bytes([2]) + (1_400_000).to_bytes(4, 'little'))
    program, metas, payload = ix(name)
    # In a transaction an account's privileges are the union over the message. Nothing may gain a
    # signature or write access beyond the exported instruction and the fee payer.
    assert instructions[1][0] == program and instructions[1][2] == payload and [k for k, _, _ in instructions[1][1]] == [k for k, _, _ in metas]
    signs = {key[payer]: 1}; writes = {key[payer]: 1}
    for k, s, w in metas: signs[k] = signs.get(k, 0) | s; writes[k] = writes.get(k, 0) | w
    assert all((s, w) == (signs[k], writes[k]) for k, s, w in instructions[1][1]) and {k for k, s in signs.items() if s} == set(signers)
    want = None if code is None else {'InstructionError': [1, {'Custom': code}]}
    assert r['err'] == r['status_err'] == want, (label, r['err'])
    fee = r['fee']; assert fee > 0 and fee % nsig == 0; fees[payer] += fee; slots.append(r['slot'])
    if code is not None: unchanged(b, a, payer, fee)
    elif label.startswith('deposit-'):
        i = number - 1; t = f'{payer}_token'; cost = a['tree']['lamports'] - b['tree']['lamports']; assert cost >= 0 and a['tree']['sha256'] != b['tree']['sha256']
        if i % 2 == 0:
            only(b, a, (payer, 'sol_vault', 'tree')); assert a['sol_vault']['lamports'] - b['sol_vault']['lamports'] == SOL == b[payer]['lamports'] - a[payer]['lamports'] - cost - fee
        else:
            only(b, a, (payer, t, 'spl_vault', 'tree')); assert tok(a['spl_vault']) - tok(b['spl_vault']) == SPL == tok(b[t]) - tok(a[t]) and b[payer]['lamports'] - a[payer]['lamports'] == cost + fee
            assert same_but_amount(b['spl_vault'], a['spl_vault']) and same_but_amount(b[t], a[t])
    else:
        who, t, nf = ('other', 'other_token', ('ordinary_nf_0', 'ordinary_nf_1')) if label == 'ordinary_exit' else ('payer', 'payer_token', ('reserve_nf_0', 'reserve_nf_1'))
        only(b, a, (who, t, 'sol_vault', 'spl_vault', 'tree') + nf + (('marker',) if who == 'payer' else ()))
        cost = spent(b, a, nf) + a['tree']['lamports'] - b['tree']['lamports']
        assert cost >= 0 and a[who]['lamports'] - b[who]['lamports'] == SOL - cost - fee and b['sol_vault']['lamports'] - a['sol_vault']['lamports'] == SOL
        assert tok(b['spl_vault']) - tok(a['spl_vault']) == SPL == tok(a[t]) - tok(b[t]) and same_but_amount(b['spl_vault'], a['spl_vault']) and same_but_amount(b[t], a[t])
        assert a['tree']['sha256'] != b['tree']['sha256']
    if label == 'ordinary_exit': assert a['reserve_nf_0'] is None and a['reserve_nf_1'] is None and a['marker'] == b['marker']
    if label == 'reserve_settlement':
        assert data(b['marker']) == b'\0' and data(a['marker']) == b'\1' and {k: v for k, v in b['marker'].items() if k not in ('data', 'sha256')} == {k: v for k, v in a['marker'].items() if k not in ('data', 'sha256')}
        cpi = [x for x in r['inner'] if x['program'] == SPP and x['data_sha256'] == sha(permit_data) and x['data_len'] == len(permit_data)]
        assert len(cpi) == 1 and cpi[0]['outer_index'] == 1 and cpi[0]['accounts'] == [k for k, _, _ in sealed] and cpi[0]['stack_height'] in (2, None)
        text = '\n'.join(r['logs']); assert 'GHOST V46B2 EXACT FIXTURE AUTHORIZED' in text and 'GHOST V46B2 NATIVE CPI ACCEPTED' in text
        settlement = (b, a)
    state = a; records.append(r)
assert slots == sorted(slots) and all(x < y for x, y in zip(slots[:4], slots[1:4])), slots

# ----- nullifier records: discriminator, queue index in spend order, tree id -----
queue = [int.from_bytes(data(state[n])[1:9], 'little') for n in ('ordinary_nf_1', 'ordinary_nf_0', 'reserve_nf_1', 'reserve_nf_0')]
assert queue == list(range(queue[0], queue[0] + 4)) and queue[0] >= 1
assert all(data(state[n])[0] == 8 and data(state[n])[9:] == b'\0\0' for n in NAMES if n.endswith(('_nf_0', '_nf_1')))

# ----- the signed ledger against the sealed Mollusk run of B2: equal, apart from signature fees -----
def b2(d):
    out = {}
    for row in (fx / d / 'accounts.tsv').read_text().splitlines():
        name, k, owner, lamports, executable = row.split(' '); assert executable == 'false' and k == key[name]
        out[name] = (owner, int(lamports), (fx / d / f'{name}.bin').read_bytes())
    assert set(out) == NAMES - {'cpi_authority'}; return out
paid = lambda who, upto: sum(r['fee'] for r, p in zip(records[:upto], PLAN) if p[2] == who)
for side, d, upto in ((settlement[0], 'b2-before', 11), (settlement[1], 'b2-after', 12)):
    for name, (owner, lamports, raw) in b2(d).items():
        row = side[name]; fee = paid(name, upto) if name in ('payer', 'other') else 0
        if lamports == 0 and not raw: assert row is None, name; continue
        assert (row['owner'], row['lamports'] + fee, row['space']) == (owner, lamports, len(raw)), name
        if name != 'tree': assert row['sha256'] == sha(raw), name

# ----- finality and conservation -----
final = snap('99-final'); assert final == state
fin = load(e / 'finalized.json'); total = sum(fees.values())
assert [(t['label'], t['signature'], t['slot'], t['fee'], t['err']) for t in fin['transactions']] == [(r['label'], r['signature'], r['slot'], r['fee'], r['err']) for r in records]
lam = lambda rows: sum(r['lamports'] for r in rows.values() if r is not None)
assert fin['total_fees'] == total == lam(start) - lam(final) and fin['genesis_lamports'] == lam(start)
assert tok(final['payer_token']) == tok(final['other_token']) == MINTED and tok(final['spl_vault']) == 0
assert final['sol_vault']['lamports'] == final['reserve']['lamports'] == rent[0] and all(final[n] == start[n] for n in ('sol_vault', 'reserve', 'mint', 'cpi_authority'))
assert final['tree']['sha256'] == sha((c / 'ledger-state/tree.final.bin').read_bytes()) and settlement[0]['tree']['sha256'] != final['tree']['sha256']
assert sha((c / 'ledger-state/tree.funded.bin').read_bytes()) == load(e / 'snapshots/04-deposit-3.after.json')['accounts']['tree']['sha256']
(e / 'gate-status.json').write_text(json.dumps({
    'release': 'BLOCKED',
    'scope': 'sealed one-use B2 fixture replayed as signed legacy transactions on a fresh local test validator; synthetic keys and assets; no new proofs',
    'signed_local_reserve_settlement': 'PASSED_LOCAL_FIXTURE_ONLY', 'signed_ordinary_exit_with_reserve_present': 'PASSED_LOCAL',
    'signed_transactions': 13, 'accepted': 6, 'rejected_unchanged_except_fees': 7, 'top_level_reserve_signature': False,
    'ledger_root_history': 'AUTHENTICATED_LOCAL', 'ledger_program_bytes': 'MATCHED_PINNED_ELF', 'finalized': True,
    'mollusk_ledger_state_equivalence': 'MATCHED_EXCEPT_SIGNATURE_FEES', 'total_signature_fees_lamports': total,
    'settlement_sol_lamports': SOL, 'settlement_spl_raw': SPL, 'remaining_fixture_liabilities': 0,
    'compute_units': {r['label']: r['compute_units'] for r in records}, 'transaction_bytes': {r['label']: r['bytes'] for r in records},
    'suite_revision': 'V46B3 FIX1', 'validator_version': ledger['version'], 'validator_binary_sha256': binary['sha256'], 'validator_version_line': binary['version_line'],
    'validator_matches_v45_fix1_record': binary['v45_fix1_version_line'] == binary['version_line'], 'genesis_hash': ledger['genesis_hash'],
    'rent_sysvar_first_field': per_byte, 'rent_sysvar_equals_mollusk': sysvar == mollusk, 'nullifier_record_lamports': rent[11],
    'independent_snapshot_reconciliation': 'PASSED_LOCAL_CHECKER', 'dynamic_amm_proof_authorization': 'OPEN',
    'integrated_amm_lifecycle': 'OPEN', 'production_recovery': 'OPEN', 'independent_audit': 'NOT_PERFORMED'}, indent=2) + '\n')
print('GHOST V46B3 EVIDENCE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY')
V46B3_CHECK_PY
RUSTUP_DIR=$(realpath "${RUSTUP_HOME:-$HOME/.rustup}")
# Same build environment as B2, so its release build cache is reused. This gate creates no proofs and never contacts a prover.
local_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb CARGO_NET_OFFLINE=true ZOLANA_PROVER_URL=http://127.0.0.1:3001 NO_PROXY=127.0.0.1,localhost "$@"; }
local_run rustc --version | grep -E '^rustc 1\.98\.1([[:space:]]|$)'
phase(){ (cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" GHOST_V46B3_OUT="$C" GHOST_V46B3_PHASE="$1" cargo test --release --locked --offline --test signed_fixture signed_fixture -- --exact --nocapture --test-threads=1) 2>&1 | tee "$C/evidence/$1.txt"; }
# Phase 1: rebuild the exact B2 starting state under Mollusk and export accounts and instructions. No prover is used.
phase genesis
grep -Eq '^GHOST V46B3 GENESIS EXPORTED accounts=11 instructions=11 ' "$C/evidence/genesis.txt"
py -u "$C/driver.py" "$C" accounts | tee "$C/evidence/driver.txt"
SPP_ID=ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW; TOKEN_ID=TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA; FIXTURE_ID=6Gg4AVKo8GAft4Wb2JSfhHCW3PQhXxYxapzBYeVjGzA9
grep -Fxq "PROGRAM spp_program $SPP_ID" "$C/evidence/driver.txt"; grep -Fxq "PROGRAM token_program $TOKEN_ID" "$C/evidence/driver.txt"; grep -Fxq "PROGRAM fixture_program $FIXTURE_ID" "$C/evidence/driver.txt"
[[ $(find "$C/genesis/validator-accounts" -maxdepth 1 -type f -name '*.json' | wc -l) == 11 ]]
# Phase 2: a fresh ledger. The genesis mint is a keyless synthetic address, so the validator never reads a wallet
# file; its own identity keys are generated inside the ledger directory. Its built-in faucet is capped at zero.
# SPP, the token program and the adapter are loaded from the pinned ELFs with no upgrade authority, and the port
# block is chosen the way the V45 FIX1 signed runs chose theirs: 64 consecutive ports that are free for TCP and UDP.
read -r RPC_PORT FAUCET_PORT GOSSIP_PORT DYNAMIC_LO DYNAMIC_HI GENESIS_MINT < <(py - <<'V46B3_PORTS'
import hashlib,random,socket
def block_free(base):
    held=[]
    try:
        for port in range(base,base+64):
            for kind in (socket.SOCK_STREAM,socket.SOCK_DGRAM):
                s=socket.socket(socket.AF_INET,kind);held.append(s);s.bind(('0.0.0.0',port))
        return True
    except OSError: return False
    finally:
        for s in held: s.close()
bases=list(range(20000,32000,64));random.SystemRandom().shuffle(bases)
base=next(b for b in bases if block_free(b))
a='123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz';n=int.from_bytes(hashlib.sha256(b'ghost-v46b3-keyless-local-genesis-mint').digest(),'big');m=''
while n: n,d=divmod(n,58);m=a[d]+m
print(base,base+2,base+3,base+8,base+63,m)
V46B3_PORTS
)
[[ "$RPC_PORT" =~ ^[0-9]+$ && "$FAUCET_PORT" =~ ^[0-9]+$ && "$GOSSIP_PORT" =~ ^[0-9]+$ && "$DYNAMIC_LO" =~ ^[0-9]+$ && "$DYNAMIC_HI" =~ ^[0-9]+$ && -n "$GENESIS_MINT" ]]
printf 'GHOST V46B3 starting the pinned local validator; requests go to 127.0.0.1:%s only (ledger %s)\n' "$RPC_PORT" "$C/ledger"
env -i HOME="$W/home" PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb NO_PROXY=127.0.0.1,localhost \
  "$VALIDATOR" --ledger "$C/ledger" --reset --quiet --bind-address 127.0.0.1 --rpc-port "$RPC_PORT" --faucet-port "$FAUCET_PORT" \
  --gossip-port "$GOSSIP_PORT" --dynamic-port-range "$DYNAMIC_LO-$DYNAMIC_HI" \
  --faucet-per-request-sol-cap 0 --faucet-per-time-sol-cap 0 --mint "$GENESIS_MINT" \
  --upgradeable-program "$SPP_ID" "$C/spp.so" none --upgradeable-program "$TOKEN_ID" "$C/token.so" none \
  --upgradeable-program "$FIXTURE_ID" "$C/sbf/ghost_atomic_cpi_gate.so" none \
  --account-dir "$C/genesis/validator-accounts" > "$C/evidence/validator.stdout.txt" 2>&1 &
VPID=$!
py -u "$C/driver.py" "$C" ready "$RPC_PORT" "$VPID" | tee -a "$C/evidence/driver.txt"
# Phase 3: four signed deposits, each in its own slot; then authenticate the ledger's root history in Rust.
py -u "$C/driver.py" "$C" fund | tee -a "$C/evidence/driver.txt"
phase funded
grep -Eq '^GHOST V46B3 LEDGER ROOT HISTORY AUTHENTICATED phase=funded leaves=4 root_index=4 queue_advance=0 ' "$C/evidence/funded.txt"
# Phase 4: signed ordinary exit, seven signed rejections, the signed adapter settlement, then finality.
py -u "$C/driver.py" "$C" settle | tee -a "$C/evidence/driver.txt"
py -u "$C/driver.py" "$C" finalize | tee -a "$C/evidence/driver.txt"
phase final
grep -Eq '^GHOST V46B3 LEDGER ROOT HISTORY AUTHENTICATED phase=final leaves=4 root_index=4 queue_advance=4 ' "$C/evidence/final.txt"
stop_validator
if [[ -s "$C/ledger/genesis.bin" ]]; then (cd "$C" && sha256sum ledger/genesis.bin > evidence/ledger-genesis.sha256); fi
printf 'GHOST V46B3 local validator stopped; ledger kept at %s (%s, not part of the evidence manifest)\n' "$C/ledger" "$(du -sh "$C/ledger" 2>/dev/null | cut -f1)"
# Phase 5: separate reconciliation from the recorded evidence only, then reseal the baselines.
py -u "$C/check.py" "$C" | tee "$C/evidence/postcheck.txt"
grep -Fxq 'GHOST V46B3 EVIDENCE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' "$C/evidence/postcheck.txt"
verify
cmp "$C/spp.so" "$P/spp.so"; cmp "$C/token.so" "$P/token.so"; cmp "$C/sbf/ghost_atomic_cpi_gate.so" "$S/sbf/ghost_atomic_cpi_gate.so"
(cd "$C" && { sha256sum DO_NOT_DEPLOY.txt spp.so token.so driver.py check.py sbf/ghost_atomic_cpi_gate.so host/{Cargo.toml,Cargo.lock,tests/signed_fixture.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs}; find fixture genesis ledger-state evidence -type f ! -name v46b3-results.sha256 -print0 | sort -z | xargs -0 sha256sum; } > evidence/v46b3-results.sha256 && sha256sum -c evidence/v46b3-results.sha256 >/dev/null)
printf '\nGHOST V46B3 FIX1 SIGNED LOCAL RESERVE SETTLEMENT PASSED -- SEALED B2 FIXTURE, LOCAL VALIDATOR ONLY.\nCandidate: %s\nEvidence: %s/evidence/v46b3-results.sha256\nDynamic AMM proof authorization, the integrated lifecycle and production remain OPEN. Never deploy.\n' "$C" "$C"
