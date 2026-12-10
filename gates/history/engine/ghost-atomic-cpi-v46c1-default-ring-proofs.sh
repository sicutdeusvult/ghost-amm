#!/usr/bin/env bash
# V46C1: proof feasibility for the V45 FIX1 LP relation on DEFAULT-RING notes whose reserve owner is a program address.
# Builds a new relation revision with a seeded test key, real SDK transactions and real SPP proofs for the seven
# operations of the V46C-P1 oracle's canonical lifecycle. No GHOST program exists in this gate, nothing signs for the
# pool address, and no pool operation is settled. No validator, real keys/funds, public RPC or deployment.
set -euo pipefail
umask 077
unset PYTHONOPTIMIZE PYTHONPATH PYTHONHOME
export LC_ALL=C
[[ $# == 2 ]] || { echo 'Usage: script <workspace> <passed V46B3 FIX1>' >&2; exit 2; }
W=$(realpath -e "$1"); T=$(realpath -e "$2")
[[ "$W" == "$(realpath "$HOME")"/ghost-amm-atomic-cpi.* && "$(dirname "$T")" == "$W" && "$(basename "$T")" == signed-settlement-v46b3-fix1.* ]] || { echo 'Arguments must be the atomic-CPI workspace and the passed V46B3 FIX1 candidate inside it.' >&2; exit 2; }
for t in python3 cargo rustup sha256sum realpath; do command -v "$t" >/dev/null || { echo "Missing required tool: $t" >&2; exit 1; }; done
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]]
[[ -s "$T/evidence/prior-paths.txt" ]] || { echo 'The V46B3 candidate has no evidence/prior-paths.txt.' >&2; exit 1; }
{ read -r P; read -r B; read -r S; } < "$T/evidence/prior-paths.txt"
P=$(realpath -e "$P"); B=$(realpath -e "$B"); S=$(realpath -e "$S")
[[ "$(dirname "$P")" == "$W" && "$(basename "$P")" == master-regression-v45-fix1.* && "$(dirname "$B")" == "$W" && "$(basename "$B")" == native-reserve-v46b1.* && "$(dirname "$S")" == "$W" && "$(basename "$S")" == native-reserve-v46b2.* ]]
py(){ python3 -I -B "$@"; }
verify(){
  py - "$P" "$B" "$S" "$T" <<'V46C1_BASELINE'
import hashlib,json,re,sys
from pathlib import Path
p,b,s,t=map(Path,sys.argv[1:]); sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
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
# V46B3 FIX1: the signed settlement must have passed, from the delivered sources, on the pinned validator.
need=set(COMMON+'''DO_NOT_DEPLOY.txt token.so driver.py check.py sbf/ghost_atomic_cpi_gate.so host/tests/signed_fixture.rs genesis/rent-sysvar.bin ledger-state/tree.final.bin
evidence/prior-paths.txt evidence/gate-status.json evidence/ledger.json evidence/validator.json evidence/finalized.json evidence/postcheck.txt'''.split())
b3=manifest(t,'v46b3-results.sha256',need,False)
for n,h in {'host/tests/signed_fixture.rs':'51db52007054ac4aecebad8b1fc4b5e7f7b0e33d6f8397d3daa237238e53ecd2','driver.py':'14fb2b6fd16b8f4ad682e819ee6818ad7d53dcbb377403d205f0374d896c4783',
            'check.py':'af37220e2ff360b56ca1bc7b48553d8fa57d951265f4cbaafd1fa70fde3b1f87'}.items(): assert b3[n]==h,n
for n in COMMON+['token.so','sbf/ghost_atomic_cpi_gate.so']: assert b3[n]==b2[n],n
assert (t/'evidence/prior-paths.txt').read_text().splitlines()==[str(p),str(b),str(s)]
z=json.loads((t/'evidence/gate-status.json').read_text())
assert z['release']=='BLOCKED' and z['suite_revision']=='V46B3 FIX1' and z['signed_local_reserve_settlement']=='PASSED_LOCAL_FIXTURE_ONLY' and z['finalized'] is True
assert (z['signed_transactions'],z['accepted'],z['rejected_unchanged_except_fees'])==(13,6,7) and z['validator_version']['solana-core']=='4.3.2' and z['dynamic_amm_proof_authorization']=='OPEN'
assert 'GHOST V46B3 EVIDENCE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (t/'evidence/postcheck.txt').read_text()
print('GHOST V46C1 SEALED V46B3 FIX1, B2, B1 AND V45 BASELINE MATCHED')
V46C1_BASELINE
}
verify
# The circuit toolchain is the workspace's own xark 0.3.1, the one the V45 relation was built with. Nothing is installed.
XARK=${GHOST_XARK_CLI:-$W/tools/xark}
[[ -f "$XARK" && -x "$XARK" ]] || { echo "xark CLI not found at $XARK. Put GHOST_XARK_CLI=<path to xark 0.3.1> in front of the command. No candidate created." >&2; exit 1; }
XARK=$(realpath -e "$XARK")
"$XARK" --version | grep -E '^xark 0\.3\.1([[:space:]]|$)' >/dev/null || { echo "This gate needs xark 0.3.1; $XARK reports: $("$XARK" --version 2>&1 | head -n 1). No candidate created." >&2; exit 1; }
# The local SPP prover must already be running on loopback. This gate neither starts nor downloads one.
py - <<'V46C1_PROVER' || { echo 'The local SPP prover is not answering on http://127.0.0.1:3001/health. Start it, then run this command again. No candidate created.' >&2; exit 1; }
import urllib.request
with urllib.request.build_opener(urllib.request.ProxyHandler({})).open('http://127.0.0.1:3001/health',timeout=5) as r: assert r.status==200
V46C1_PROVER
C=$(mktemp -d "$W/default-ring-proofs-v46c1.XXXXXX")
trap 'rc=$?; echo "V46C1 stopped at line $LINENO (exit $rc); candidate preserved: $C" >&2' ERR
printf '\nGHOST V46C1 candidate: %s\n' "$C"
mkdir -p "$C"/{host/tests,circuit/src,evidence/negative,proofs,export,refused,tools}
cp "$S/host/"{Cargo.toml,Cargo.lock} "$C/host/"
cp "$S/circuit/"{Cargo.toml,Cargo.lock,rust-toolchain.toml} "$C/circuit/"
cp "$S/"{spp.so,token.so} "$C/"
cp -L "$XARK" "$C/tools/xark"; chmod 700 "$C/tools/xark"; XARK="$C/tools/xark"
printf '%s\n' "$P" "$B" "$S" "$T" > "$C/evidence/prior-paths.txt"
"$XARK" --version > "$C/evidence/xark-version.txt"
cat > "$C/DO_NOT_DEPLOY.txt" <<'NOTICE'
TEST ONLY. A new revision of the V45 FIX1 LP relation for default-ring notes, proven with a seeded Groth16 key that anyone can forge, over synthetic notes of publicly known test keys. The SPP proofs here were produced by the local prover for transactions that were never sent. The pinned shielded pool program ran only in-process under Mollusk, for ten funding deposits and one bootstrap transfer on a scratch copy, all discarded; it verified no pool operation after bootstrap. No program exists for the application id and nothing can sign for the pool address. This gate shows that the proofs can be made. It does not show custody, authorization or a working pool. No real funds, public RPC or deployment. Never reuse these keys. Do not upload fixtures, proofs, witness JSON or ELF files.
NOTICE
cat > "$C/AUTHORIZATION.md" <<'V46C1_RULE'
# V46C authorization rule -- for review before any program is written

Status: a definition. V46C1 implements none of it. No program exists for the application id and nothing can
sign for the pool address. The next gate (the program under Mollusk) implements exactly this rule and nothing more.

## What is held where

- Pool reserves are two default-ring notes, base and SOL, owned by the pool address
  P = PDA(application, ["ghost-v46c-default-ring-pool", base mint, 0]) with nullifier secret 0.
  The shielded pool program spends a note only when its owner signs the transaction. Only the application
  program can sign for P, and only by CPI. The nullifier secret gives no spending power.
- User notes are ordinary default-ring notes owned by the user's own key. Depositing and withdrawing them
  never involves the application program (shown on a signed ledger by V46B3 FIX1).

## The one instruction that signs for P

`execute` takes the pool, the actor's position, the actor, and a staged payload: the application proof
(1056 bytes: 256 proof, 25 public fields) followed by the shielded pool `transact` data. It proceeds only if
every step holds, in this order:

1. The actor signs. Pool, position and staging accounts are the canonical addresses for (application, mint, actor).
2. The proof's public statement equals stored pool state: config (pool, mint, application id, fee), version,
   share supply, state hash, and the two reserve-note anchors. Bootstrap requires an empty pool and zero anchors.
3. The clock slot is inside the statement's window, which is at most 32 slots wide.
4. The position and share arithmetic of the operation holds (bootstrap, add, remove, buy, sell), as in V45 FIX1.
5. The application proof verifies under the embedded key.
6. The `transact` data is exactly what the operation allows: rail ConfidentialSigner with the operation's shape
   (2x2, 4x2, 2x4 or 3x4), one input tree, no public transfer, no message, no data hash; its private
   transaction hash equals the statement's; its first two outputs are the statement's new reserve anchors
   (none at the terminal exit); its nullifiers are nonzero and distinct.
7. CPI to the shielded pool with accounts fixed by position. Signer seeds for P are passed only when the
   operation has pool inputs. The shielded pool verifies its own proof, the owner signatures (P, and the actor
   when the actor spends), the root history and the nullifiers.
8. Only after the CPI returns: version + 1, supply, state hash, new anchors and the position balance are
   written. Any failure reverts everything, including the staging refund.

No other instruction passes signer seeds for P. The rule has no administrator, pause, upgrade hook,
fee switch or fallback path.

## What the two proofs bind together

- The application proof fixes the reserve inputs to the anchored notes, every note's owner, asset and amount,
  the economics, and one value: the private transaction hash over all input and output notes.
- The shielded pool proof binds that same hash to the nullifiers, outputs, signers and root it publishes.
  Substituting a note, amount, recipient or owner changes the hash and fails one of the two proofs.

## Not covered by this rule

The upstream tree pause (protocol authority), the 500-root history window, prover and witness availability,
loss of the reserve viewing key, public metadata (who transacts and each pool operation are public; amounts
are not), production keys and ceremony, independent audit. Each stays an open release gate.
V46C1_RULE
# The relation is the pinned V45 FIX1 source with four stated edits; the result is pinned as well.
py - "$S/circuit/src/lib.rs" "$C/circuit/src/lib.rs" <<'V46C1_DERIVE' | tee "$C/evidence/relation-source.txt"
"""V46C1 relation = the pinned V45 FIX1 relation with exactly the edits below. Nothing else changes."""
import hashlib, sys
from pathlib import Path
src, dst = Path(sys.argv[1]), Path(sys.argv[2])
text = src.read_text()
assert hashlib.sha256(text.encode()).hexdigest() == '62e0dc485c3351273e08f34dd1b8653ab73e15faa637643733149cd771bec33b', 'not the pinned V45 FIX1 circuit source'
EDITS = [
    # 1. Header: this is a new relation revision, not V45.
    ('//! V11E1 unified LP and swap prototype only. Never deploy test keys.\n',
     '//! V46C1 default-ring revision of the V45 FIX1 LP and swap relation. Test keys only; never deploy.\n'
     '//! Differences from V45 FIX1: notes must be default-ring notes (ring_program_id == 0) instead of\n'
     '//! Custom Ring [76;32] notes, the application id bound in the config is [79;32], and the config\n'
     '//! domain is 46, so no V45 state, proof or note satisfies this relation.\n'),
    # 2. Config domain: separates every V46 state hash from every V45 state hash.
    ('    poseidon(&[f(0x47484f53544c5043),f(6),c[0],c[1],c[2],c[3],c[4],c[5],c[6]]).unwrap()\n',
     '    poseidon(&[f(0x47484f53544c5043),f(46),c[0],c[1],c[2],c[3],c[4],c[5],c[6]]).unwrap()\n'),
    # 3. Every note is a default-ring note. A Custom Ring note has a nonzero ring_program_id and is refused.
    ('require_eq(note.ring_program_id,spr_circuit::hash_bytes(&[76u8;32]).unwrap());',
     'require_eq(note.ring_program_id,f(0));'),
    # 4. The application id bound in the config.
    ('    require_eq(config[4],Field::from(u128::from_le_bytes([76u8;16])));require_eq(config[5],Field::from(u128::from_le_bytes([76u8;16])));\n',
     '    require_eq(config[4],Field::from(u128::from_le_bytes([79u8;16])));require_eq(config[5],Field::from(u128::from_le_bytes([79u8;16])));\n'),
]
for old, new in EDITS:
    assert text.count(old) == 1, old[:60]
    text = text.replace(old, new)
dst.write_text(text)
print(hashlib.sha256(text.encode()).hexdigest())
V46C1_DERIVE
grep -Fxq '0d9e3dfb4e1351db64cfb1c913005cbef8b6809d4e55e02c26fe1f8322614980' "$C/evidence/relation-source.txt"
cat > "$C/host/tests/default_ring.rs" <<'V46C1_HOST_RUST'
//! V46C1: the V45 FIX1 LP and swap relation moved to DEFAULT-RING notes, with the pool's reserve notes owned by a
//! program address. Proof feasibility only: there is no GHOST program in this gate, nothing signs for the pool and no
//! pool operation is settled. Synthetic keys and assets; never deploy.
//!   relation_and_fixtures: the oracle lifecycle as exact notes, SDK transactions and relation witnesses.
//!   funded_proofs: real default-ring deposits under Mollusk, then one real SPP proof per pool operation.
use ghost_amm_note_binding::{LpTransitionInputs,state_hash,intent_hash,movement_anchors};
use spr_circuit::{Field,SigningPubkey,UtxoOwner,to_bytes,from_bytes};
use spr_circuit::protocol::{Utxo as CircuitNote,UtxoMeta};
use spr_instruction::{derive_output_blinding_seed,derive_private_tx_blinding,derive_transact_output_blinding};
use spr_keypair::{ShieldedKeypair,ShieldedAddress,NullifierKey};
use spr_transaction::{Utxo,Data,Mint,utxo::SppProofInputUtxo,instructions::transact::{ConfidentialTransaction,SppProofOutputUtxo,SppProofInputs,shape::canonical_shape,BN254_MODULUS_DEC}};
use solana_address::Address;
use solana_keypair::Keypair;
use std::{collections::HashSet,fs,path::{Path,PathBuf}};
/// The application id the relation binds. No program with this id exists in this gate.
const APP:[u8;32]=[79;32];
const BASE:[u8;32]=[66;32];
const POOL_SEED:&[u8]=b"ghost-v46c-default-ring-pool";
const EXPIRY:u64=1_900_000_000;
const NAMES:[&str;7]=["bootstrap","add","remove","buy","sell","founder_exit","trader_exit"];
/// Pool state after each operation in the V46C-P1 accounting oracle's canonical lifecycle:
/// base, net quote, fee quote, earned fees, shares.
const ORACLE:[[u64;5];7]=[[4_000_000_007,7_000_000_011,0,0,1_000_000_000],[5_000_000_009,8_750_000_014,0,0,1_250_000_000],[4_599_999_997,8_049_999_992,0,0,1_149_999_997],
    [4_413_850_643,8_389_499_994,10_500_001,10_500_001,1_149_999_997],[4_537_307_432,8_161_227_887,17_348_165,17_348_165,1_149_999_997],[591_822_699,1_064_507_967,2_262_805,17_348_165,149_999_997],[0,0,0,17_348_165,0]];
/// The ten funded deposits, in leaf order: (role 0 founder / 1 trader, asset 0 SOL / 1 base, amount). Each role
/// deposits 20_000_000_000 lamports and 15_000_000_000 base units in total, as in the oracle.
const DEPOSITS:[(usize,usize,u64);10]=[(0,0,7_000_000_011),(0,1,4_000_000_007),(0,0,12_999_999_989),(0,1,10_999_999_993),
    (1,0,1_750_000_003),(1,1,1_000_000_002),(1,0,350_000_003),(1,1,123_456_789),(1,0,17_899_999_994),(1,1,13_876_543_209)];
fn f(n:u64)->Field{Field::from(n)}
fn limbs(b:&[u8;32])->[Field;2]{[Field::from(u128::from_le_bytes(b[..16].try_into().unwrap())),Field::from(u128::from_le_bytes(b[16..].try_into().unwrap()))]}
fn le(x:Field)->[u8;32]{let mut b=to_bytes(&x);b.reverse();b}
fn hex(b:&[u8])->String{b.iter().map(|x|format!("{x:02x}")).collect()}
fn base_mint()->Mint{Mint::new(Address::new_from_array(BASE),2)}
#[derive(Clone)]
struct Row{old:[u64;4],new:[u64;4],position:[u64;2],supply:[u64;2],request:[u64;4],amount:u64,limits:[u64;2],delta:[u64;3],aux:[u64;3],flags:[u64;4],salt:[u64;3]}
// Economics: the V45 FIX1 formulas, unchanged. Add rounds each component up, remove rounds down, the fee is 300 bps rounded up.
fn contribute(a:&Row,amount:u64)->Row{
    let old=a.new;let s=a.supply[1];
    let p:[u128;3]=std::array::from_fn(|i|u128::from(old[i])*u128::from(amount));let delta=p.map(|x|u64::try_from((x+u128::from(s)-1)/u128::from(s)).unwrap());let aux=std::array::from_fn(|i|u64::try_from(u128::from(delta[i])*u128::from(s)-p[i]).unwrap());
    Row{old,new:[old[0]+delta[0],old[1]+delta[1],old[2]+delta[2],old[3]],position:[0,amount],supply:[s,s+amount],request:[0,a.request[1]+1,0,0],amount,limits:[delta[0],delta[1]+delta[2]],delta,aux,flags:[1,0,0,0],salt:[a.salt[1],a.salt[1]+1,a.salt[2]+1]}
}
fn redeem(a:&Row,balance:u64,amount:u64)->Row{
    let old=a.new;let s=a.supply[1];assert!(amount>0&&amount<=balance&&balance<=s);
    let products:[u128;3]=std::array::from_fn(|i|u128::from(old[i])*u128::from(amount));
    let delta=products.map(|p|u64::try_from(p/u128::from(s)).unwrap());let aux=products.map(|p|u64::try_from(p%u128::from(s)).unwrap());
    let new=[old[0]-delta[0],old[1]-delta[1],old[2]-delta[2],old[3]];
    assert!(delta[0]>0&&delta[1]>0);if s==amount{assert_eq!(new[..3],[0,0,0]);}else{assert!(new[0]>0&&new[1]>0);}
    Row{old,new,position:[balance,balance-amount],supply:[s,s-amount],request:[1,a.request[1]+1,0,0],amount,limits:[delta[0],delta[1]+delta[2]],delta,aux,flags:[0,1,0,0],salt:[a.salt[1],a.salt[1]+1,a.salt[2]+1]}
}
fn trade(a:&Row,buy:bool,amount:u64,balance:u64)->Row{
    let old=a.new;let s=a.supply[1];assert!(amount>0&&balance<=s);
    let ceil_fee=|v:u64|u64::try_from((u128::from(v)*300+9999)/10000).unwrap();
    let (gross,fee,output,remainder,slack,new)=if buy{
        let fee=ceil_fee(amount);let net=amount-fee;let den=old[1]+net;let n=u128::from(old[0])*u128::from(net);
        let q=u64::try_from(n/u128::from(den)).unwrap();let r=u64::try_from(n%u128::from(den)).unwrap();
        (q,fee,q,r,fee*10000-amount*300,[old[0]-q,den,old[2]+fee,old[3]+fee])
    }else{
        let den=old[0]+amount;let n=u128::from(old[1])*u128::from(amount);
        let q=u64::try_from(n/u128::from(den)).unwrap();let r=u64::try_from(n%u128::from(den)).unwrap();let fee=ceil_fee(q);
        (q,fee,q-fee,r,fee*10000-q*300,[den,old[1]-q,old[2]+fee,old[3]+fee])
    };
    assert!(output>0&&new[0]>0&&new[1]>0&&fee>0);
    Row{old,new,position:[balance,balance],supply:[s,s],request:[if buy{2}else{3},a.request[1]+1,0,0],amount,limits:[output,0],delta:[output,fee,gross],aux:[remainder,slack,0],flags:if buy{[0,0,1,0]}else{[0,0,0,1]},salt:[a.salt[1],a.salt[1]+1,a.salt[2]+1]}
}
/// The oracle's canonical lifecycle, each operation with its own 32-slot validity window.
fn rows()->Vec<Row>{
    let o=ORACLE[0];
    let boot=Row{old:[0;4],new:[o[0],o[1],0,0],position:[0,1_000_000_000],supply:[0,1_000_000_000],request:[4,0,0,0],amount:1_000_000_000,limits:[o[0],o[1]],delta:[o[0],o[1],0],aux:[0;3],flags:[0;4],salt:[4601,4602,4603]};
    let add=contribute(&boot,250_000_000);let rem=redeem(&add,250_000_000,100_000_003);let buy=trade(&rem,true,350_000_003,149_999_997);let sell=trade(&buy,false,123_456_789,149_999_997);
    let founder=redeem(&sell,1_000_000_000,1_000_000_000);let last=redeem(&founder,149_999_997,149_999_997);
    let mut all=vec![boot,add,rem,buy,sell,founder,last];
    for (i,r) in all.iter_mut().enumerate(){
        assert_eq!(r.request[1],i as u64,"operation version");r.request[2]=140+40*i as u64;r.request[3]=r.request[2]+32;
        assert_eq!([r.new[0],r.new[1],r.new[2],r.new[3],r.supply[1]],ORACLE[i],"oracle pool state after {}",NAMES[i]);
    }
    all
}
// A default-ring note: no ring program id. Its commitment differs from the Custom Ring note with the same opening.
fn note(owner:&ShieldedAddress,key:&NullifierKey,mint:Mint,amount:u64,index:u64,blinding:[u8;32])->SppProofInputUtxo{
    assert_eq!(key.pubkey().unwrap(),owner.nullifier_pubkey);
    let utxo=Utxo{owner:owner.signing_pubkey,asset:mint,amount,blinding,ring_program_id:None,data:Data::default()};
    let hash=utxo.hash(&owner.nullifier_pubkey,&[0;32],&[0;32],0).unwrap();
    let mut ring=utxo.clone();ring.ring_program_id=Some(Address::new_from_array([76;32]));assert_ne!(ring.hash(&owner.nullifier_pubkey,&[0;32],&[0;32],0).unwrap(),hash);
    let nullifier=key.nullifier(&hash,&blinding).unwrap();assert_ne!(nullifier,[0;32]);
    SppProofInputUtxo{address:false,utxo,nullifier_pubkey:owner.nullifier_pubkey,utxo_hash:hash,nullifier,data_hash:None,ring_data_hash:None,tree_id:0,leaf_index:index,cache_slot:None,compact:false}
}
fn default_ring()->Field{let r=from_bytes(&spr_transaction::utxo::program_id_proof_input_hash(&None).unwrap()).unwrap();assert_eq!(to_bytes(&r),[0;32]);r}
fn circuit_note(n:&SppProofInputUtxo,owner:&ShieldedAddress)->CircuitNote{
    let c=CircuitNote{owner:UtxoOwner::new(SigningPubkey::new(0x53,*owner.solana_address().unwrap().as_array()),from_bytes(&n.nullifier_pubkey).unwrap()),asset:*n.utxo.asset.asset.as_array(),amount:n.utxo.amount,blinding:from_bytes(&n.utxo.blinding).unwrap(),ring_program_id:default_ring(),tree_id:0,meta:UtxoMeta{nullifier:from_bytes(&n.nullifier).unwrap(),..Default::default()},..Default::default()};
    assert_eq!(to_bytes(&c.hash().unwrap()),n.utxo_hash,"relation and SDK commitments");c
}
fn placeholder(owner:&ShieldedAddress,mint:Mint)->CircuitNote{
    CircuitNote{owner:UtxoOwner::new(SigningPubkey::new(0x53,*owner.solana_address().unwrap().as_array()),from_bytes(&owner.nullifier_pubkey).unwrap()),asset:*mint.asset.as_array(),amount:0,blinding:f(777),ring_program_id:default_ring(),tree_id:0,..Default::default()}
}
fn statement(x:&LpTransitionInputs)->Vec<u8>{x.config.into_iter().chain([x.prior,x.successor]).chain(x.owner).chain(x.position).chain(x.supply).chain(x.request).chain([x.intent]).chain(x.anchors).flat_map(le).collect()}
fn write_fixture(root:&Path,name:&str,x:&LpTransitionInputs){let p=statement(x);assert_eq!(p.len(),800);fs::write(root.join(format!("{name}.json")),x.to_json().unwrap()).unwrap();fs::write(root.join(format!("{name}.public.le")),p).unwrap();}
fn rehash(x:&mut LpTransitionInputs){x.prior=state_hash(x.config,x.old,x.supply[0],x.request[1],x.salt[0]);x.successor=state_hash(x.config,x.new,x.supply[1],x.request[1]+f(1),x.salt[1]);x.intent=intent_hash(x.prior,x.successor,x.owner,x.position,x.request,x.amount,x.limits,x.delta,x.salt[2]);}
/// The relation itself, evaluated natively over these inputs: the same function `xark build` compiles. It panics on
/// the first unsatisfied constraint. The Groth16 prover remains the authority; this is an early, readable check.
fn relation(x:&LpTransitionInputs){
    ghost_amm_note_binding::__lp_transition_entry(x.config,x.prior,x.successor,x.owner,x.position,x.supply,x.request,x.intent,x.anchors,x.old,x.new,x.amount,x.limits,x.delta,x.aux,x.flags,x.closed,x.salt,x.inputs.clone(),x.outputs.clone(),x.private_blinding);
}
fn refused(x:&LpTransitionInputs)->bool{std::panic::catch_unwind(std::panic::AssertUnwindSafe(||relation(x))).is_err()}
struct Party{address:ShieldedAddress,key:NullifierKey}
struct Parties{pool:Address,pool_party:Party,founder:ShieldedKeypair,trader:ShieldedKeypair}
impl Parties{
    fn new()->Self{
        let founder=ShieldedKeypair::from_keypair(&Keypair::new_from_array([131;32])).unwrap();let trader=ShieldedKeypair::from_keypair(&Keypair::new_from_array([132;32])).unwrap();
        // The reserve's viewing key is a separate synthetic role; its nullifier secret is the public constant zero,
        // so only a signature of the program address could authorize a spend.
        let viewer=ShieldedKeypair::from_keypair(&Keypair::new_from_array([133;32])).unwrap();
        let (pool,_)=Address::find_program_address(&[POOL_SEED,&BASE,&[0u8]],&Address::new_from_array(APP));
        let key=NullifierKey::from_secret([0;31]);assert_eq!(key.pubkey().unwrap(),spr_interface::ZERO_NULLIFIER_PUBKEY);
        let address=ShieldedAddress::for_pda(&pool,key.pubkey().unwrap(),viewer.viewing_pubkey());assert_eq!(address.solana_address().unwrap(),pool);
        let p=Parties{pool,pool_party:Party{address,key},founder,trader};
        let a=[p.pool,p.actor_address(0),p.actor_address(1)];assert_eq!(a.iter().collect::<HashSet<_>>().len(),3);p
    }
    fn actor(&self,i:usize)->&ShieldedKeypair{if i==0{&self.founder}else{&self.trader}}
    fn actor_address(&self,i:usize)->Address{self.actor(i).shielded_address().unwrap().solana_address().unwrap()}
    fn party(&self,i:usize)->Party{let k=self.actor(i);Party{address:k.shielded_address().unwrap(),key:NullifierKey::from_secret(*k.nullifier_key.secret())}}
}
fn shape_of(row:&Row)->(usize,usize){let op=row.request[0];let terminal=row.supply[1]==0;(if op==0{4}else if op==2||op==3{3}else{2},if op==4||op==0||terminal{2}else if op==2||op==3{3}else{4})}
/// The SDK transaction of one operation: the given inputs, then pool base, pool SOL, actor outputs in the relation's
/// order, padded to the canonical proof shape. Returns it finalized, with the opened real outputs.
fn transaction(row:&Row,inputs:&[SppProofInputUtxo],p:&Parties,who:usize,seed:u64,next_index:u64)->(SppProofInputs,Vec<SppProofInputUtxo>,[u8;32],Field){
    let op=row.request[0];let init=op==4;let swap=op==2||op==3;let terminal=row.supply[1]==0;let mint=base_mint();let actor=p.party(who);let actor_address=p.actor_address(who);let first=inputs[0].nullifier;
    let (n_in,n_out)=shape_of(row);assert_eq!(inputs.len(),n_in);assert!(inputs.iter().all(|n|n.utxo.ring_program_id.is_none()));
    let seed=to_bytes(&f(seed));let output_seed=derive_output_blinding_seed(&first,&seed).unwrap();let private_blinding=from_bytes(&derive_private_tx_blinding(&first,&seed).unwrap()).unwrap();
    // Every owner of an input signs the Solana transaction: the actor directly, the pool address only through a program.
    let signers=if init{vec![actor_address]}else{vec![actor_address,p.pool]};
    let mut tx=ConfidentialTransaction::from_proof_inputs_compact(inputs.to_vec(),actor_address).unwrap().with_blinding_seed(seed).unwrap().with_output_tree_id(0).unwrap().with_transaction_signers(&signers);
    let out_amounts=[row.new[0],row.new[1]+row.new[2],row.delta[0],if swap{0}else{row.delta[1]+row.delta[2]}];let mut opened=Vec::new();
    for i in 0..n_out{
        let j=if terminal{i+2}else{i};let party=if j<2{&p.pool_party}else{&actor};let asset=if j==2&&op==3{Mint::SOL}else if j%2==0{mint}else{Mint::SOL};
        tx.add_output_utxo(SppProofOutputUtxo::new(asset,out_amounts[j],party.address).unwrap()).unwrap();
        opened.push(note(&party.address,&party.key,asset,out_amounts[j],next_index+i as u64,derive_transact_output_blinding(&first,&output_seed,i as u32).unwrap()));
    }
    let shape=canonical_shape(n_in,n_out).unwrap();tx.pad_utxos_with_empty_outputs(shape,&actor.address).unwrap();
    let finalized=tx.finalize(&actor.address).unwrap().with_expiry_unix_ts(EXPIRY);
    assert_eq!(finalized.input_utxos().len(),n_in);
    for (i,n) in opened.iter().enumerate(){assert_eq!(finalized.output_utxos()[i].hash(0).unwrap(),n.utxo_hash,"SDK output opening {i}");}
    for o in &finalized.output_utxos()[n_out..]{assert!(o.is_dummy()&&o.compact);}
    let hash=finalized.padding_independent_private_tx_hash().unwrap();
    let vk=p.actor(who).get_transaction_viewing_key(&first).unwrap();let proof_inputs=finalized.encrypt_with_viewing_key(&vk).unwrap();
    assert_eq!(proof_inputs.external_data.instruction_discriminator,spr_interface::instruction::tag::TRANSACT);assert_eq!(proof_inputs.padding_independent_private_tx_hash().unwrap(),hash);
    // Owner signers in input order: the pool address first whenever it owns inputs, then the actor.
    let expected:Vec<Address>=if init{vec![actor_address]}else if n_in==2{vec![p.pool]}else{vec![p.pool,actor_address]};assert_eq!(proof_inputs.owner_signer_pubkeys().unwrap(),expected,"owner signers");
    (proof_inputs,opened,hash,private_blinding)
}
/// The relation witness of one operation, bound to that exact SDK transaction.
fn build(row:&Row,inputs:&[SppProofInputUtxo],p:&Parties,who:usize,seed:u64,next_index:u64)->(LpTransitionInputs,Vec<SppProofInputUtxo>){
    let op=row.request[0];let init=op==4;let terminal=row.supply[1]==0;let mint=base_mint();let actor=p.party(who);let pool=&p.pool_party.address;
    let (n_in,n_out)=shape_of(row);let (_,opened,hash,private_blinding)=transaction(row,inputs,p,who,seed,next_index);
    let input_notes=std::array::from_fn(|i|if i<n_in{circuit_note(&inputs[i],if i<2&&!init{pool}else{&actor.address})}else{placeholder(&actor.address,if i%2==0{mint}else{Mint::SOL})});
    let output_notes=std::array::from_fn(|i|if terminal{if i<2{placeholder(pool,if i%2==0{mint}else{Mint::SOL})}else{circuit_note(&opened[i-2],&actor.address)}}else if i<n_out{circuit_note(&opened[i],if i<2{pool}else{&actor.address})}else{placeholder(&actor.address,if i%2==0{mint}else{Mint::SOL})});
    let anchors=movement_anchors(&input_notes,&output_notes,op,terminal,private_blinding);
    assert_eq!(to_bytes(&anchors[4]),hash,"relation anchor and SDK private transaction hash");
    let pl=limbs(p.pool.as_array());let ml=limbs(&BASE);let app=limbs(&APP);let config=[pl[0],pl[1],ml[0],ml[1],app[0],app[1],f(300)];let owner=limbs(p.actor_address(who).as_array());
    let old=row.old.map(f);let new=row.new.map(f);let supply=row.supply.map(f);let position=row.position.map(f);let request=row.request.map(f);let amount=f(row.amount);let limits=row.limits.map(f);let delta=row.delta.map(f);let aux=row.aux.map(f);let flags=row.flags.map(f);let closed=f(u64::from(terminal));let salt=row.salt.map(f);
    let mut x=LpTransitionInputs{config,prior:f(0),successor:f(0),owner,position,supply,request,intent:f(0),anchors,old,new,amount,limits,delta,aux,flags,closed,salt,inputs:input_notes,outputs:output_notes,private_blinding};rehash(&mut x);
    (x,opened)
}
struct Op{name:&'static str,row:Row,who:usize,seed:u64,inputs:Vec<SppProofInputUtxo>,opened:Vec<SppProofInputUtxo>,app:LpTransitionInputs,next_index:u64}
/// Everything that is fixed before any proof exists: the funded notes and the seven operations, chained.
fn plan(p:&Parties)->(Vec<SppProofInputUtxo>,Vec<Op>){
    let tree=spr_interface::pda::tree(0);
    let funded:Vec<SppProofInputUtxo>=DEPOSITS.iter().enumerate().map(|(i,(role,asset,amount))|{let party=p.party(*role);
        note(&party.address,&party.key,if *asset==0{Mint::SOL}else{base_mint()},*amount,i as u64,spr_interface::instruction::deposit_blinding(&tree.to_bytes(),i as u64).unwrap())}).collect();
    for role in 0..2{for asset in 0..2{assert_eq!(DEPOSITS.iter().filter(|d|d.0==role&&d.1==asset).map(|d|d.2).sum::<u64>(),if asset==0{20_000_000_000}else{15_000_000_000});}}
    let rows=rows();let who=[0usize,1,1,1,1,0,1];let mut ops:Vec<Op>=Vec::new();let mut next=funded.len() as u64;
    for (i,row) in rows.iter().enumerate(){
        let reserve=|ops:&Vec<Op>|vec![ops[i-1].opened[0].clone(),ops[i-1].opened[1].clone()];
        // Base before SOL in every pair; the actor's notes follow the reserve pair.
        let inputs=match i{0=>vec![funded[1].clone(),funded[0].clone()],1=>{let mut v=reserve(&ops);v.push(funded[5].clone());v.push(funded[4].clone());v},
            3=>{let mut v=reserve(&ops);v.push(funded[6].clone());v},4=>{let mut v=reserve(&ops);v.push(funded[7].clone());v},_=>reserve(&ops)};
        let seed=46100+i as u64;let (app,opened)=build(row,&inputs,p,who[i],seed,next);
        if let Some(prev)=ops.last(){assert_eq!(prev.app.successor,app.prior);assert_eq!(prev.app.anchors[2..4],app.anchors[..2]);assert_eq!(prev.app.supply[1],app.supply[0]);}
        ops.push(Op{name:NAMES[i],row:row.clone(),who:who[i],seed,inputs,opened:opened.clone(),app,next_index:next});next+=opened.len() as u64;
    }
    assert_eq!(next,30);
    // Conservation in notes: what the actors paid in equals what they are paid out, per asset, to the unit.
    let paid=|asset:usize|[1usize,0,5,4,6,7].iter().filter(|i|DEPOSITS[**i].1==asset).map(|i|u128::from(DEPOSITS[*i].2)).sum::<u128>();
    let out=|sol:bool|ops.iter().flat_map(|o|o.opened.iter()).filter(|n|n.utxo.owner!=p.pool_party.address.signing_pubkey&&(n.utxo.asset==Mint::SOL)==sol).map(|n|u128::from(n.utxo.amount)).sum::<u128>();
    assert_eq!(paid(1),out(false),"base conservation");assert_eq!(paid(0),out(true),"SOL conservation");
    let mut seen=HashSet::new();for n in funded.iter().chain(ops.iter().flat_map(|o|o.opened.iter())){assert!(seen.insert(n.utxo_hash)&&seen.insert(n.nullifier));}
    (funded,ops)
}
/// Witnesses the relation must refuse. Each differs from an accepted one in a single respect; the state and intent
/// hashes are recomputed so that nothing but the named defect can be the reason.
fn negatives(p:&Parties,ops:&[Op])->Vec<(&'static str,LpTransitionInputs)>{
    let boot=&ops[0];let ring=from_bytes(&spr_transaction::utxo::program_id_proof_input_hash(&Some(Address::new_from_array([76;32]))).unwrap()).unwrap();
    let old_app=limbs(&[76;32]);let other=limbs(p.actor_address(1).as_array());
    let badkey=NullifierKey::from_secret([1;31]);let mut bad_pool=Parties::new();bad_pool.pool_party=Party{address:ShieldedAddress::for_pda(&p.pool,badkey.pubkey().unwrap(),p.pool_party.address.viewing_pubkey),key:badkey};
    let mut cases:Vec<(&'static str,LpTransitionInputs)>=Vec::new();
    for name in ["custom_ring_input_note","custom_ring_output_note","v45_application_id","nonzero_ring_data","inflated_initial_supply","unbacked_initial_reserves","wrong_founder","initial_fee","nonzero_prior_anchor"]{
        let mut bad=boot.app.clone();
        match name{"custom_ring_input_note"=>bad.inputs[0].ring_program_id=ring,"custom_ring_output_note"=>bad.outputs[0].ring_program_id=ring,"v45_application_id"=>{bad.config[4]=old_app[0];bad.config[5]=old_app[1];},
            "nonzero_ring_data"=>bad.inputs[0].ring_data_hash=f(1),"inflated_initial_supply"=>{bad.amount=bad.amount+f(1);bad.supply[1]=bad.supply[1]+f(1);bad.position[1]=bad.position[1]+f(1);},
            "unbacked_initial_reserves"=>bad.new[0]=bad.new[0]+f(1),"wrong_founder"=>bad.owner=other,"initial_fee"=>bad.new[2]=f(1),"nonzero_prior_anchor"=>bad.anchors[0]=f(1),_=>unreachable!()}
        rehash(&mut bad);cases.push((name,bad));
    }
    cases.push(("foreign_reserve_key",build(&boot.row,&boot.inputs,&bad_pool,0,boot.seed,boot.next_index).0));
    // An add whose base reserve input has the anchored owner, asset and amount but is a different note.
    let mut other_note=ops[1].app.clone();other_note.inputs[0].blinding=other_note.inputs[0].blinding+f(1);cases.push(("reserve_input_not_the_anchored_note",other_note));
    // A buy that pays out one unit more than the price allows.
    let mut over=ops[3].app.clone();over.delta[0]=over.delta[0]+f(1);over.limits[0]=over.limits[0]+f(1);rehash(&mut over);cases.push(("buy_output_above_price",over));
    cases
}
fn econ(out:&Path,ops:&[Op]){
    let mut text=String::new();for o in ops{let r=&o.row;let vals=r.old.into_iter().chain(r.new).chain(r.position).chain(r.supply).chain([r.amount]).chain(r.delta).chain(r.aux).chain(r.request);text.push_str(o.name);for v in vals{text.push_str(&format!(" {v}"));}text.push('\n');}
    fs::write(out.join("economics.txt"),text).unwrap();
}

#[test]
fn relation_and_fixtures(){
    // libtest prints its "test <name> ... " prefix without a newline; keep every marker on its own line.
    println!("V46C1 phase relation_and_fixtures");
    let out=PathBuf::from(std::env::var("GHOST_V46C1_OUT").unwrap()).join("fixtures");fs::create_dir(&out).unwrap();
    let p=Parties::new();let (funded,ops)=plan(&p);
    let mut manifest=String::new();
    for o in &ops{
        relation(&o.app);write_fixture(&out,o.name,&o.app);
        let (n_in,n_out)=shape_of(&o.row);let shape=canonical_shape(n_in,n_out).unwrap();
        let join=|v:Vec<String>|v.join(",");
        manifest.push_str(&format!("{} op={} actor={} version={} inputs={} outputs={} shape={}x{} first_leaf={} private_tx_hash={} nullifiers={} utxo_hashes={}\n",o.name,o.row.request[0],o.who,o.row.request[1],n_in,n_out,shape.n_inputs(),shape.n_outputs(),o.next_index,hex(&to_bytes(&o.app.anchors[4])),
            join(o.inputs.iter().map(|n|hex(&n.nullifier)).collect()),join(o.opened.iter().map(|n|hex(&n.utxo_hash)).collect())));
        println!("GHOST V46C1 RELATION ACCEPTED {} version={} supply={} shape={}x{}",o.name,o.row.request[1]+1,o.row.supply[1],shape.n_inputs(),shape.n_outputs());
    }
    fs::write(out.join("operations.txt"),manifest).unwrap();econ(&out,&ops);
    let mut leaves=Vec::new();for n in &funded{leaves.extend_from_slice(&n.utxo_hash);}fs::write(out.join("funded-leaves.bin"),leaves).unwrap();
    fs::write(out.join("roles.bin"),[p.pool.to_bytes(),p.actor_address(0).to_bytes(),p.actor_address(1).to_bytes(),APP].concat()).unwrap();
    let cases=negatives(&p,&ops);
    let hook=std::panic::take_hook();std::panic::set_hook(Box::new(|_|{}));
    let results:Vec<bool>=cases.iter().map(|(_,x)|refused(x)).collect();std::panic::set_hook(hook);
    let mut names=String::new();
    for ((name,x),ok) in cases.iter().zip(results){assert!(ok,"the relation accepted {name}");write_fixture(&out,name,x);names.push_str(name);names.push('\n');println!("GHOST V46C1 RELATION REFUSED {name}");}
    fs::write(out.join("negatives.txt"),names).unwrap();
    println!("GHOST V46C1 RELATION AND FIXTURES EXPORTED operations={} refused={} oracle=MATCHED funded_notes={}",ops.len(),cases.len(),funded.len());
}

use mollusk_svm::{Mollusk,program::{loader_keys::{LOADER_V2,LOADER_V3},create_program_account_loader_v2,create_program_account_loader_v3,keyed_account_for_system_program}};
use solana_account::Account;
use solana_instruction::{Instruction,AccountMeta};
use solana_pubkey::Pubkey;
use spr_client::{MerkleContext,MerkleProof,NonInclusionProof,ProverClient,ProverExt,SpendProof,ProofAuthority,TransferInput,ClientError,STATE_TREE_HEIGHT,NULLIFIER_TREE_HEIGHT};
use spr_hasher::Poseidon;
use spr_interface::{SHIELDED_POOL_PROGRAM_ID,pda,instruction::{tag,DepositIxData,instruction_data::transact::{CircuitId,TransactIxData,TransactProof}},state::{default_tree_fees,discriminator::TREE_ACCOUNT_DISCRIMINATOR,nullifier_tree_params,tree_account_size,STATE_HEIGHT}};
use spr_instruction::instruction::{AssetDeposit,Deposit,DepositAsset,DepositSplAccounts,Transact};
use spr_merkle_tree::{indexed::IndexedMerkleTree,MerkleTree};
use spr_tree::TreeAccount;
use num_bigint::BigUint;
type Accounts=Vec<(Pubkey,Account)>;
fn acct(owner:Pubkey,data:Vec<u8>,lamports:u64)->Account{Account{owner,data,lamports,executable:false,rent_epoch:0}}
fn get<'a>(a:&'a Accounts,k:&Pubkey)->&'a Account{&a.iter().find(|(p,_)|p==k).unwrap().1}
fn token(a:&Account)->u64{assert_eq!(a.data.len(),165);u64::from_le_bytes(a.data[64..72].try_into().unwrap())}
fn total(a:&Accounts)->u128{a.iter().map(|(_,v)|v.lamports as u128).sum()}
fn key(a:&Address)->Pubkey{Pubkey::new_from_array(a.to_bytes())}
fn run(m:&Mollusk,ix:&Instruction,a:&Accounts,label:&str)->Accounts{
    let r=m.process_instruction(ix,a);assert!(r.raw_result.is_ok(),"{label}: {:?}",r.raw_result);
    for meta in &ix.accounts{assert!(r.get_account(&meta.pubkey).is_some(),"missing account {label}");}
    let b:Accounts=a.iter().map(|(k,v)|(*k,r.get_account(k).unwrap_or(v).clone())).collect();
    assert_eq!(total(a),total(&b));b
}
fn root_check(a:&Accounts,tree:Pubkey,st:&MerkleTree<Poseidon>,count:u64)->(u64,[u8;32]){
    let mut b=get(a,&tree).data.clone();let mut t=TreeAccount::from_bytes(&mut b,tree.to_bytes()).unwrap();
    let (n,h,r)={let u=t.utxo_tree();(u.next_index(),u.current_root_index(),u.root())};
    assert_eq!(u64::try_from(n).unwrap(),count);assert_eq!(r,st.root());
    (u64::try_from(h).unwrap(),t.get_nullifier_tree_root(0).unwrap())
}
/// Both owners' nullifier secrets: each input is completed by the key that reproduces its nullifier.
struct Keys<'a>{pool:&'a NullifierKey,actor:&'a NullifierKey}
impl ProofAuthority for Keys<'_>{
    fn complete_inputs(&self,inputs:&mut [TransferInput])->Result<(),ClientError>{
        for (index,input) in inputs.iter_mut().enumerate(){if input.nullifier_secret.is_some(){continue}
            let h=input.utxo.hash()?;
            let key=[self.pool,self.actor].into_iter().find(|k|k.nullifier(&h,&input.utxo.blinding).is_ok_and(|n|BigUint::from_bytes_be(&n)==input.nullifier)).ok_or(ClientError::InputNullifierMismatch{index})?;
            key.complete_inputs(std::slice::from_mut(input))?;
        }Ok(())
    }
}
fn witnesses(inputs:&[SppProofInputUtxo],st:&MerkleTree<Poseidon>,history:u64,nf:&IndexedMerkleTree<Poseidon,usize>,nf_root:[u8;32])->Vec<SpendProof>{
    let context=MerkleContext{tree_type:0,tree:Address::new_from_array(pda::tree(0).to_bytes())};
    inputs.iter().map(|n|{let i=n.leaf_index as usize;let w=nf.get_non_inclusion_proof(&BigUint::from_bytes_be(&n.nullifier)).unwrap();
        SpendProof{state:MerkleProof{leaf:n.utxo_hash,merkle_context:context.clone(),path:st.get_proof_of_leaf(i,true).unwrap().to_vec(),leaf_index:i as u64,root:st.root(),root_seq:0,root_index:history.try_into().unwrap()},
            nullifier:NonInclusionProof{leaf:n.nullifier,merkle_context:context.clone(),path:w.merkle_proof.to_vec(),low_element:w.leaf_lower_range_value,low_element_index:w.leaf_index as u64,high_element:w.leaf_higher_range_value,high_element_index:0,root:nf_root,root_seq:0,root_index:0}}}).collect()
}

#[test]
fn funded_proofs(){
    println!("V46C1 phase funded_proofs");
    let c=PathBuf::from(std::env::var("GHOST_V46C1_OUT").unwrap());let out=c.join("fixtures");
    let p=Parties::new();let (funded,ops)=plan(&p);
    // The witnesses proven below are the ones the first phase exported and the Groth16 prover accepted.
    for o in &ops{assert_eq!(fs::read(out.join(format!("{}.public.le",o.name))).unwrap(),statement(&o.app),"{} statement",o.name);}
    let spp=Pubkey::new_from_array(SHIELDED_POOL_PROGRAM_ID);let sys=Pubkey::default();let tree=pda::tree(0);let sol=pda::sol_interface();let mint=Pubkey::new_from_array(BASE);let token_pid=pda::spl_token_program_id();let vault=pda::spl_interface(&mint);let auth=pda::shielded_pool_cpi_authority();
    let owners=[key(&p.actor_address(0)),key(&p.actor_address(1))];let atas=owners.map(|o|pda::associated_token_address(&o,&mint));let pool=key(&p.pool);
    let mut m=Mollusk::default();m.compute_budget.compute_unit_limit=1_400_000;m.warp_to_slot(70);m.sysvars.clock.unix_timestamp=1_800_000_000;
    m.add_program_with_loader_and_elf(&spp,&LOADER_V3,&fs::read(c.join("spp.so")).unwrap());let token_elf=fs::read(c.join("token.so")).unwrap();m.add_program_with_loader_and_elf(&token_pid,&LOADER_V2,&token_elf);
    let mut data=vec![0;tree_account_size()];let mut st=MerkleTree::<Poseidon>::new(STATE_TREE_HEIGHT,0);
    let nf_root={let mut t=TreeAccount::init(&mut data,TREE_ACCOUNT_DISCRIMINATOR,STATE_HEIGHT as u8,tree.to_bytes(),0,nullifier_tree_params(),default_tree_fees()).unwrap();assert_eq!(t.utxo_tree().root(),st.root());t.get_nullifier_tree_root(0).unwrap()};
    let rent=m.sysvars.rent.minimum_balance(0);let mint_rent=m.sysvars.rent.minimum_balance(82);let token_rent=m.sysvars.rent.minimum_balance(165);let tree_rent=m.sysvars.rent.minimum_balance(data.len());
    let mut a=vec![(tree,acct(spp,data,tree_rent+10_000_000_000)),(spp,create_program_account_loader_v3(&spp)),keyed_account_for_system_program(),(sol,acct(sys,vec![],rent)),(auth,acct(sys,vec![],rent)),(token_pid,create_program_account_loader_v2(&token_elf)),(mint,acct(token_pid,vec![0;82],mint_rent)),(vault,acct(token_pid,vec![0;165],token_rent))];
    for i in 0..2{a.push((owners[i],acct(sys,vec![],100_000_000_000)));a.push((atas[i],acct(token_pid,vec![0;165],token_rent)));}
    // The pool address is an ordinary empty system account here. No program owns it and nothing can sign for it.
    a.push((pool,acct(sys,vec![],rent)));
    assert_eq!(a.iter().map(|(k,_)|*k).collect::<HashSet<_>>().len(),a.len());
    let rw=|k|AccountMeta::new(k,false);let ro=|k|AccountMeta::new_readonly(k,false);let tx=|accounts,data|Instruction{program_id:token_pid,accounts,data};
    let mut d=vec![20,6];d.extend_from_slice(owners[0].as_ref());d.push(0);a=run(&m,&tx(vec![rw(mint)],d),&a,"initialize_mint");
    for (k,owner) in [(vault,auth),(atas[0],owners[0]),(atas[1],owners[1])]{let mut d=vec![18];d.extend_from_slice(owner.as_ref());a=run(&m,&tx(vec![rw(k),ro(mint)],d),&a,"initialize_token_account");}
    for dest in atas{let mut d=vec![7];d.extend_from_slice(&15_000_000_000u64.to_le_bytes());a=run(&m,&tx(vec![rw(mint),rw(dest),AccountMeta::new_readonly(owners[0],true)],d),&a,"mint_synthetic_supply");}
    let initial=a.clone();assert_eq!(root_check(&a,tree,&st,0).1,nf_root);
    // Ten real default-ring deposits by the two actors, each the first tree write of its own slot.
    for (i,(role,asset,amount)) in DEPOSITS.iter().enumerate(){
        m.warp_to_slot(70+i as u64);m.sysvars.clock.unix_timestamp=1_800_000_000;
        let address=p.actor(*role).shielded_address().unwrap();
        let kind=if *asset==0{DepositAsset::Sol}else{DepositAsset::Spl(DepositSplAccounts{mint,user_token:atas[*role],token_program:token_pid})};
        let ix=Deposit{tree,depositor:owners[*role],deposits:vec![AssetDeposit{asset:kind,view_tag:address.confidential_view_tag().unwrap(),owner:address.owner_hash().unwrap(),amount:*amount,memo:None}]}.instruction().unwrap();
        assert_eq!(ix.program_id,spp);assert_eq!(ix.data[0],tag::DEPOSIT);assert_eq!(DepositIxData::deserialize(&ix.data[1..]).unwrap().deposits[0].amount,*amount);
        assert_eq!(ix.accounts.iter().filter(|x|x.is_signer).map(|x|x.pubkey).collect::<Vec<_>>(),vec![owners[*role]]);
        let before=a.clone();a=run(&m,&ix,&a,"default_ring_deposit");
        if *asset==0{assert_eq!(get(&a,&sol).lamports-get(&before,&sol).lamports,*amount);}else{assert_eq!(token(get(&a,&vault))-token(get(&before,&vault)),*amount);assert_eq!(token(get(&before,&atas[*role]))-token(get(&a,&atas[*role])),*amount);}
        st.append(&funded[i].utxo_hash).unwrap();let (history,root_nf)=root_check(&a,tree,&st,i as u64+1);assert_eq!(history,i as u64+1);assert_eq!(root_nf,nf_root);
        println!("GHOST V46C1 FUNDED ROOT MATCHED leaf={i} role={role} asset={asset} history={history}");
    }
    assert_eq!(get(&a,&sol).lamports-rent,40_000_000_000);assert_eq!(token(get(&a,&vault)),30_000_000_000);assert_eq!(token(get(&a,&atas[0])),0);assert_eq!(token(get(&a,&atas[1])),0);
    let (h,_)=root_check(&a,tree,&st,10);assert_eq!(h,10);fs::write(out.join("funded.tree.bin"),&get(&a,&tree).data).unwrap();
    let nf=IndexedMerkleTree::<Poseidon,usize>::new_with_next_value(NULLIFIER_TREE_HEIGHT,0,BigUint::parse_bytes(BN254_MODULUS_DEC.as_bytes(),10).unwrap()-1u32).unwrap();assert_eq!(nf.root(),nf_root);
    let prover=ProverClient::local();prover.check_proving_keys().expect("pinned local prover keys");
    let mut scratch=None;
    for (i,o) in ops.iter().enumerate(){
        let history=h+i as u64;let (proof_inputs,opened,hash,_)=transaction(&o.row,&o.inputs,&p,o.who,o.seed,o.next_index);
        assert_eq!(hash,to_bytes(&o.app.anchors[4]));for (x,y) in opened.iter().zip(&o.opened){assert_eq!(x.utxo_hash,y.utxo_hash);}
        let (n_in,n_out)=shape_of(&o.row);let shape=canonical_shape(n_in,n_out).unwrap();let signers=proof_inputs.owner_signer_pubkeys().unwrap();
        let actor=p.party(o.who);let authority=Keys{pool:&p.pool_party.key,actor:&actor.key};
        let proven:TransactIxData=prover.prove_transact(proof_inputs,&witnesses(&o.inputs,&st,history,&nf,nf_root),&[],&authority).expect("actual default-ring proof with a program-address owner");
        assert_eq!(proven.private_tx_hash,hash);assert_ne!(proven.proof,TransactProof::zeroed());assert_eq!(proven.expiry_unix_ts,EXPIRY);
        assert!(matches!(proven.circuit,CircuitId::ConfidentialSigner(x,y,3) if usize::from(x)==shape.n_inputs()&&usize::from(y)==shape.n_outputs()),"{}: unexpected proof rail {:?}",o.name,proven.circuit);
        assert_eq!(proven.inputs.len(),n_in);assert_eq!(proven.outputs.len(),n_out);assert!(proven.interface_transfers.is_empty());assert!(proven.messages.is_empty());assert!(proven.data_hash.is_none()&&proven.ring_data_hash.is_none());
        assert_eq!(proven.tree_contexts.len(),1);assert_eq!(u64::from(proven.tree_contexts[0].utxo_tree_root_index),history);assert_eq!(proven.tree_contexts[0].nullifier_tree_root_index,0);
        for (j,n) in o.inputs.iter().enumerate(){assert_eq!(proven.inputs[j].nullifier_hash,n.nullifier);assert_eq!(proven.inputs[j].tree_index,0);}
        for (j,n) in o.opened.iter().enumerate(){assert_eq!(proven.outputs[j].utxo_hash,n.utxo_hash);}
        if !matches!(o.row.supply[1],0){assert_eq!(to_bytes(&o.app.anchors[2]),proven.outputs[0].utxo_hash);assert_eq!(to_bytes(&o.app.anchors[3]),proven.outputs[1].utxo_hash);}
        let bytes=proven.serialize().unwrap();fs::write(out.join(format!("{}.spp.bin",o.name)),&bytes).unwrap();
        println!("GHOST V46C1 SPP PROOF EXPORTED {} rail=ConfidentialSigner shape={}x{} owner_signers={} history={history} bytes={}",o.name,shape.n_inputs(),shape.n_outputs(),signers.len(),bytes.len());
        if i==0{scratch=Some((proven,signers));}
        for n in &o.opened{st.append(&n.utxo_hash).unwrap();}fs::write(out.join(format!("{}.root.bin",o.name)),st.root()).unwrap();
    }
    // One real execution, on a scratch copy: the bootstrap transfer has no pool input, so the founder alone signs it.
    // The pinned SPP ELF verifies its proof and appends two notes owned by the pool address. Nothing is kept.
    let (proven,signers)=scratch.unwrap();assert_eq!(signers,vec![p.actor_address(0)]);let boot=&ops[0];
    let ix=Transact{payer:owners[0],input_trees:vec![tree],output_tree:tree,owner_signers:vec![owners[0]],interface_transfer_accounts:vec![],data:proven}.instruction();
    assert_eq!(ix.program_id,spp);assert_eq!(ix.data[0],tag::TRANSACT);assert_eq!(ix.accounts.iter().filter(|x|x.is_signer).map(|x|x.pubkey).collect::<HashSet<_>>(),HashSet::from([owners[0]]));assert!(!ix.accounts.iter().any(|x|x.pubkey==pool));
    let mut b=a.clone();let mut records=Vec::new();for n in &boot.inputs{let k=pda::nullifier_pda(&tree,&n.nullifier).0;assert!(ix.accounts.iter().any(|x|x.pubkey==k&&x.is_writable&&!x.is_signer));b.push((k,acct(sys,vec![],0)));records.push(k);}
    m.warp_to_slot(140);m.sysvars.clock.unix_timestamp=1_800_000_000;
    let after=run(&m,&ix,&b,"scratch_bootstrap_transfer");
    let mut mirror=MerkleTree::<Poseidon>::new(STATE_TREE_HEIGHT,0);for n in funded.iter().chain(boot.opened.iter()){mirror.append(&n.utxo_hash).unwrap();}
    let (history,root_nf)=root_check(&after,tree,&mirror,12);assert_eq!(history,11,"one root per operation; compact padding appends nothing");assert_eq!(root_nf,nf_root);
    assert_eq!(mirror.root().to_vec(),fs::read(out.join("bootstrap.root.bin")).unwrap());
    for k in &records{assert_eq!(get(&after,k).owner,spp);assert_eq!(get(&after,k).data.len(),11);assert_eq!(get(&after,k).lamports,m.sysvars.rent.minimum_balance(11));}
    assert_eq!(get(&after,&sol).lamports,get(&a,&sol).lamports);assert_eq!(token(get(&after,&vault)),token(get(&a,&vault)));assert_eq!(get(&after,&pool),get(&initial,&pool));
    println!("GHOST V46C1 SCRATCH BOOTSTRAP VERIFIED BY SPP leaves=12 history=11 custody_unchanged=true");
    println!("GHOST V46C1 DEFAULT RING PROOFS EXPORTED operations={} deposits=10 funded_history={h}",ops.len());
}
V46C1_HOST_RUST
cat > "$C/check.py" <<'V46C1_CHECK_PY'
"""V46C1 separate reconciliation of the exported fixtures. Shares no code with the Rust test.

Recomputes the lifecycle economics from the oracle's requests with its own integer arithmetic, decodes
every public statement, and checks the chain, the application-proof files and the SPP proof files.
"""
import hashlib, json, re, sys
from pathlib import Path

c = Path(sys.argv[1]); e = c / 'evidence'; fx = c / 'fixtures'
sha = lambda b: hashlib.sha256(b).hexdigest()
NAMES = ['bootstrap', 'add', 'remove', 'buy', 'sell', 'founder_exit', 'trader_exit']
APP = bytes([79]) * 32; BASE = bytes([66]) * 32
# The V46C-P1 oracle's canonical requests and the pool state it reaches after each one.
REQUESTS = [('bootstrap', 0, 4_000_000_007, 7_000_000_011), ('add', 1, 250_000_000), ('remove', 1, 100_000_003), ('buy', 1, 350_000_003),
            ('sell', 1, 123_456_789), ('remove', 0, 1_000_000_000), ('remove', 1, 149_999_997)]
ORACLE = [(4_000_000_007, 7_000_000_011, 0, 0, 1_000_000_000), (5_000_000_009, 8_750_000_014, 0, 0, 1_250_000_000), (4_599_999_997, 8_049_999_992, 0, 0, 1_149_999_997),
          (4_413_850_643, 8_389_499_994, 10_500_001, 10_500_001, 1_149_999_997), (4_537_307_432, 8_161_227_887, 17_348_165, 17_348_165, 1_149_999_997),
          (591_822_699, 1_064_507_967, 2_262_805, 17_348_165, 149_999_997), (0, 0, 0, 17_348_165, 0)]
OPCODE = {'add': 0, 'remove': 1, 'buy': 2, 'sell': 3, 'bootstrap': 4}

# ----- economics, recomputed -----
pool = [0, 0, 0, 0]; shares = 0; lp = [0, 0]; expected = []
for (op, who, *args), want in zip(REQUESTS, ORACLE):
    old = list(pool); s0 = shares; b0 = lp[who]
    if op == 'bootstrap':
        base, quote = args; assert shares == 0 and base >= 10**9 and quote >= 10**9
        pool = [base, quote, 0, 0]; shares = 10**9; lp[who] = 10**9; amount = 10**9; delta = [base, quote, 0]; aux = [0, 0, 0]
    else:
        amount = args[0]; assert amount > 0 and shares > 0
        if op == 'add':
            delta = [-(-v * amount // shares) for v in pool[:3]]; aux = [d * shares - v * amount for d, v in zip(delta, pool[:3])]
            pool = [pool[0] + delta[0], pool[1] + delta[1], pool[2] + delta[2], pool[3]]; shares += amount; lp[who] += amount
        elif op == 'remove':
            assert amount <= lp[who]; delta = [v * amount // shares for v in pool[:3]]; aux = [v * amount % shares for v in pool[:3]]
            pool = [pool[0] - delta[0], pool[1] - delta[1], pool[2] - delta[2], pool[3]]; shares -= amount; lp[who] -= amount
        elif op == 'buy':
            fee = -(-amount * 300 // 10000); net = amount - fee; den = pool[1] + net; out = pool[0] * net // den
            delta = [out, fee, out]; aux = [pool[0] * net % den, fee * 10000 - amount * 300, 0]
            pool = [pool[0] - out, den, pool[2] + fee, pool[3] + fee]
        else:
            den = pool[0] + amount; gross = pool[1] * amount // den; fee = -(-gross * 300 // 10000)
            delta = [gross - fee, fee, gross]; aux = [pool[1] * amount % den, fee * 10000 - gross * 300, 0]
            pool = [den, pool[1] - gross, pool[2] + fee, pool[3] + fee]
        if op in ('buy', 'sell'): assert pool[0] * pool[1] >= old[0] * old[1] and 0 <= aux[1] <= 9999
    assert (pool[0], pool[1], pool[2], pool[3], shares) == want, (op, pool, shares)
    assert pool[0] >= shares and pool[1] >= shares, 'reserve floor'
    expected.append({'op': OPCODE[op], 'who': who, 'old': old, 'new': list(pool), 'position': [b0, lp[who]], 'supply': [s0, shares], 'amount': amount, 'delta': delta, 'aux': aux})
assert shares == 0 and lp == [0, 0] and pool[:3] == [0, 0, 0]

rows = {}
for line in (fx / 'economics.txt').read_text().splitlines():
    name, *v = line.split(' '); v = list(map(int, v)); assert name not in rows and len(v) == 23
    rows[name] = {'old': v[0:4], 'new': v[4:8], 'position': v[8:10], 'supply': v[10:12], 'amount': v[12], 'delta': v[13:16], 'aux': v[16:19], 'request': v[19:23]}
assert list(rows) == NAMES
for i, (name, want) in enumerate(zip(NAMES, expected)):
    r = rows[name]
    assert all(r[k] == want[k] for k in ('old', 'new', 'position', 'supply', 'amount', 'delta', 'aux')), (name, r, want)
    assert r['request'] == [want['op'], i, 140 + 40 * i, 172 + 40 * i], name

# ----- public statements: 25 little-endian fields each -----
roles = (fx / 'roles.bin').read_bytes(); assert len(roles) == 128 and roles[96:] == APP
pool_key, actors = roles[:32], [roles[32:64], roles[64:96]]; assert len({pool_key, *actors}) == 3
def fields(name):
    raw = (fx / f'{name}.public.le').read_bytes(); assert len(raw) == 800
    return [raw[i:i + 32] for i in range(0, 800, 32)]
num = lambda b: int.from_bytes(b, 'little')
def limbs(key): return [key[:16] + bytes(16), key[16:] + bytes(16)]
ops = (fx / 'operations.txt').read_text().splitlines(); assert len(ops) == 7
state = []; previous = None
for i, name in enumerate(NAMES):
    w = fields(name); r = rows[name]; want = expected[i]
    assert w[0:2] == limbs(pool_key) and w[2:4] == limbs(BASE) and w[4:6] == limbs(APP) and num(w[6]) == 300, f'{name}: config'
    assert w[9:11] == limbs(actors[want['who']]), f'{name}: actor'
    assert [num(x) for x in w[11:13]] == r['position'] and [num(x) for x in w[13:15]] == r['supply'] and [num(x) for x in w[15:19]] == r['request'], name
    if previous is None: assert w[20] == w[21] == bytes(32)
    else: assert w[7] == previous[8] and w[20:22] == previous[22:24] and num(w[13]) == num(previous[14]), f'{name}: not chained to the previous state'
    assert (w[22] == w[23] == bytes(32)) == (r['supply'][1] == 0), f'{name}: reserve anchors'
    assert len({w[7], w[8], w[19], w[24]}) == 4 and all(any(x) for x in (w[7], w[8], w[19], w[24])), name
    # the application proof: 256 proof bytes, then exactly this statement
    ins = (fx / f'{name}.instruction.bin').read_bytes(); assert len(ins) == 1056 and ins[256:] == b''.join(w) and any(ins[:256]), f'{name}: instruction data'
    # the SPP proof: commits to the same private transaction hash and reserve outputs (big-endian on the SPP wire)
    spp = (fx / f'{name}.spp.bin').read_bytes(); line = dict(x.split('=') for x in ops[i].split(' ')[1:]); assert ops[i].split(' ')[0] == name
    assert bytes.fromhex(line['private_tx_hash']) == w[24][::-1] and spp.count(w[24][::-1]) == 1, f'{name}: private transaction hash'
    nulls = [bytes.fromhex(x) for x in line['nullifiers'].split(',')]; outs = [bytes.fromhex(x) for x in line['utxo_hashes'].split(',')]
    assert len(nulls) == int(line['inputs']) and len(outs) == int(line['outputs']) and all(spp.count(x) == 1 for x in nulls + outs), f'{name}: nullifiers and outputs on the SPP wire'
    if r['supply'][1]: assert outs[0] == w[22][::-1] and outs[1] == w[23][::-1], f'{name}: reserve outputs'
    if previous is not None: assert nulls[0] != nulls[1] and len(set(nulls)) == len(nulls)
    assert (int(line['op']), int(line['actor']), int(line['version'])) == (want['op'], want['who'], i)
    state.append({'name': name, 'shape': line['shape'], 'spp_bytes': len(spp), 'private_tx_hash': line['private_tx_hash']}); previous = w
assert len({s['private_tx_hash'] for s in state}) == 7
assert [s['shape'] for s in state] == ['2x2', '4x2', '2x4', '3x4', '3x4', '2x4', '2x2']
keys = {sha((c / f'export/{n}/verifying_key.solana.bin').read_bytes()) for n in NAMES}; assert len(keys) == 1

# ----- refused witnesses -----
negatives = (fx / 'negatives.txt').read_text().split(); assert len(negatives) == len(set(negatives)) == 12
for n in negatives:
    text = (e / f'negative/{n}.txt').read_text(); assert 'witness does not satisfy the circuit' in text, n
    assert not list((c / 'refused' / n).glob('*')), f'{n}: the prover wrote output for a refused witness'
    assert not (fx / f'{n}.instruction.bin').exists() and not (fx / f'{n}.spp.bin').exists()

# ----- the two Rust phases -----
relation = (e / 'relation.txt').read_text(); funded = (e / 'funded.txt').read_text()
for text in (relation, funded): assert 'test result: ok. 1 passed; 0 failed' in text
assert re.findall(r'^GHOST V46C1 RELATION ACCEPTED (\w+) ', relation, re.M) == NAMES and re.findall(r'^GHOST V46C1 RELATION REFUSED (\w+)$', relation, re.M) == negatives
assert re.findall(r'^GHOST V46C1 FUNDED ROOT MATCHED leaf=(\d+) role=\d asset=\d history=(\d+)$', funded, re.M) == [(str(i), str(i + 1)) for i in range(10)]
proved = re.findall(r'^GHOST V46C1 SPP PROOF EXPORTED (\w+) rail=ConfidentialSigner shape=(\dx\d) owner_signers=(\d) history=(\d+) bytes=(\d+)$', funded, re.M)
assert [(p[0], p[1], int(p[3]), int(p[4])) for p in proved] == [(s['name'], s['shape'], 10 + i, s['spp_bytes']) for i, s in enumerate(state)]
assert [int(p[2]) for p in proved] == [1, 2, 1, 2, 2, 1, 1], 'owner signers: founder alone at bootstrap, the pool address afterwards, plus the actor when it spends'
assert 'GHOST V46C1 SCRATCH BOOTSTRAP VERIFIED BY SPP leaves=12 history=11 custody_unchanged=true' in funded
(e / 'gate-status.json').write_text(json.dumps({
    'release': 'BLOCKED', 'suite_revision': 'V46C1',
    'scope': 'proof feasibility for the V45 FIX1 LP relation on default-ring notes with a program-address reserve owner; synthetic keys, seeded test key; no GHOST program',
    'default_ring_relation': 'PASSED_LOCAL_SEEDED_KEY', 'application_proofs': 7, 'refused_witnesses': len(negatives),
    'default_ring_spp_proofs': 'PROVEN_LOCAL_NOT_SETTLED', 'spp_proofs': 7, 'spp_proof_shapes': {s['name']: s['shape'] for s in state},
    'spp_instruction_bytes': {s['name']: s['spp_bytes'] for s in state}, 'application_instruction_bytes': 1056,
    'oracle_canonical_lifecycle': 'MATCHED', 'funded_deposits': 10, 'scratch_bootstrap_transfer': 'VERIFIED_BY_SPP_ELF_NOT_KEPT',
    'verifying_key_sha256': keys.pop(), 'pool_operations_settled': 0, 'program_authorization': 'NOT_IMPLEMENTED',
    'reserve_spend_executed': False, 'signed_ledger': 'NOT_EXECUTED', 'independent_audit': 'NOT_PERFORMED'}, indent=2) + '\n')
print('GHOST V46C1 FIXTURE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY')
V46C1_CHECK_PY
(cd "$C" && sha256sum circuit/Cargo.toml circuit/Cargo.lock circuit/rust-toolchain.toml circuit/src/lib.rs host/Cargo.toml host/Cargo.lock host/tests/default_ring.rs > evidence/sources.sha256)
RUSTUP_DIR=$(realpath "${RUSTUP_HOME:-$HOME/.rustup}")
# Same build environment as the earlier gates. Host tests are offline; only the circuit's wasm build may fetch the
# crates its pinned lock names, and the lock is checked again afterwards.
local_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb CARGO_NET_OFFLINE=true ZOLANA_PROVER_URL=http://127.0.0.1:3001 NO_PROXY=127.0.0.1,localhost "$@"; }
online_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb NO_PROXY=127.0.0.1,localhost "$@"; }
local_run rustc --version | grep -E '^rustc 1\.98\.1([[:space:]]|$)'
xark(){ (cd "$C/circuit" && local_run "$XARK" "$@" </dev/null); }
K="$C/circuit/target/xark/ghost-amm-note-binding"
# Phase 1: compile the relation.
(cd "$C/circuit" && online_run "$XARK" build </dev/null) 2>&1 | tee "$C/evidence/build-circuit.txt"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null)
[[ -s "$K/circuit.xbc" ]]; (cd "$C" && sha256sum circuit/target/xark/ghost-amm-note-binding/circuit.xbc > evidence/circuit.sha256)
phase(){ (cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" GHOST_V46C1_OUT="$C" cargo test --release --locked --offline --test default_ring "$1" -- --exact --nocapture --test-threads=1 </dev/null) 2>&1 | tee "$C/evidence/$2.txt"; }
# Phase 2: the oracle lifecycle as exact notes, SDK transactions and relation witnesses; no prover and no SPP yet.
phase relation_and_fixtures relation
grep -Eq '^GHOST V46C1 RELATION AND FIXTURES EXPORTED operations=7 refused=12 oracle=MATCHED funded_notes=10$' "$C/evidence/relation.txt"
# Phase 3: a deliberately unsafe deterministic test key, then one application proof per operation.
xark setup --deterministic-rng 4601 --domain radix2 2>&1 | tee "$C/evidence/setup.txt"
[[ -s "$K/pk.bin" && -s "$K/vk.bin" ]]; (cd "$C" && sha256sum circuit/target/xark/ghost-amm-note-binding/vk.bin > evidence/verifying-key.sha256)
for op in bootstrap add remove buy sell founder_exit trader_exit; do
  xark prove --inputs "$C/fixtures/$op.json" --out "$C/proofs/$op" 2>&1 | tee "$C/evidence/prove-$op.txt"
  xark verify --proof "$C/proofs/$op/proof.bin" --public-inputs "$C/proofs/$op/public_inputs.bin" 2>&1 | tee "$C/evidence/verify-$op.txt"
  xark export --proof "$C/proofs/$op/proof.bin" --public-inputs "$C/proofs/$op/public_inputs.bin" --out "$C/export/$op" --crate-name ghost-state-verifier > "$C/evidence/export-$op.txt" 2>&1
  cmp "$C/export/$op/public_inputs.solana.bin" "$C/fixtures/$op.public.le"
  [[ $(wc -c < "$C/export/$op/instruction_data.bin") == 1056 ]]; cp "$C/export/$op/instruction_data.bin" "$C/fixtures/$op.instruction.bin"
  grep -Fq 'pub const NUM_PUBLIC_INPUTS: usize = 25;' "$C/export/$op/src/lib.rs"; grep -Fq 'pub const SETUP: &str = "seeded";' "$C/export/$op/src/lib.rs"
  cmp "$C/export/$op/verifying_key.solana.bin" "$C/export/bootstrap/verifying_key.solana.bin"
  printf 'GHOST V46C1 APPLICATION PROOF VERIFIED %s bytes=1056\n' "$op"
done
(cd "$C" && sha256sum -c evidence/circuit.sha256 >/dev/null && sha256sum -c evidence/verifying-key.sha256 >/dev/null)
# The prover itself must refuse every witness the relation refused natively, and write nothing for it.
while read -r bad; do
  [[ "$bad" =~ ^[a-z0-9_]+$ ]]
  if xark prove --inputs "$C/fixtures/$bad.json" --out "$C/refused/$bad" > "$C/evidence/negative/$bad.txt" 2>&1; then echo "the prover accepted the refused witness $bad" >&2; exit 1; fi
  grep -Fq 'witness does not satisfy the circuit' "$C/evidence/negative/$bad.txt" || { echo "$bad was not refused as an unsatisfied witness; see evidence/negative/$bad.txt" >&2; tail -n 5 "$C/evidence/negative/$bad.txt" >&2; exit 1; }
  [[ -z $(find "$C/refused/$bad" -type f 2>/dev/null) ]]
  printf 'GHOST V46C1 PROVER REFUSED %s\n' "$bad"
done < "$C/fixtures/negatives.txt"
[[ $(wc -l < "$C/fixtures/negatives.txt") == 12 ]]
# Phase 4: ten real default-ring deposits under Mollusk with the pinned SPP ELF, then one real SPP proof per operation
# from the local prover, with the pool address as an owner. One bootstrap transfer is executed on a scratch copy.
phase funded_proofs funded
grep -Eq '^GHOST V46C1 DEFAULT RING PROOFS EXPORTED operations=7 deposits=10 funded_history=10$' "$C/evidence/funded.txt"
# Phase 5: separate reconciliation, then reseal the baselines.
py -u "$C/check.py" "$C" | tee "$C/evidence/postcheck.txt"
grep -Fxq 'GHOST V46C1 FIXTURE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' "$C/evidence/postcheck.txt"
verify
cmp "$C/spp.so" "$P/spp.so"; cmp "$C/token.so" "$P/token.so"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null && sha256sum -c evidence/circuit.sha256 >/dev/null)
(cd "$C" && { sha256sum DO_NOT_DEPLOY.txt AUTHORIZATION.md spp.so token.so check.py tools/xark host/{Cargo.toml,Cargo.lock,tests/default_ring.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} circuit/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin}; find fixtures proofs export evidence -type f ! -name v46c1-results.sha256 -print0 | sort -z | xargs -0 sha256sum; } > evidence/v46c1-results.sha256 && sha256sum -c evidence/v46c1-results.sha256 >/dev/null)
printf '\nGHOST V46C1 DEFAULT RING PROOF FEASIBILITY PASSED -- SEEDED TEST KEY, NOTHING SETTLED.\nCandidate: %s\nEvidence: %s/evidence/v46c1-results.sha256\nRead %s/AUTHORIZATION.md before the program is written.\nProgram authorization, the settled lifecycle, the signed ledger and production remain OPEN. Never deploy.\n' "$C" "$C" "$C"
