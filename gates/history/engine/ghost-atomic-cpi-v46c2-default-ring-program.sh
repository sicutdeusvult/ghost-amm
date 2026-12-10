#!/usr/bin/env bash
# V46C2: the GHOST AMM program for default-ring reserve notes, under Mollusk with the pinned shielded pool ELF.
# The program implements the authorization rule V46C1 sealed. It stages and executes the seven operations V46C1
# proved; in each the shielded pool verifies its own proof and the pool address signs only through the program.
# No prover, validator, real keys/funds, public RPC or deployment. Mollusk does not check signatures or roll back.
set -euo pipefail
umask 077
unset PYTHONOPTIMIZE PYTHONPATH PYTHONHOME
export LC_ALL=C
[[ $# == 2 ]] || { echo 'Usage: script <workspace> <passed V46C1>' >&2; exit 2; }
W=$(realpath -e "$1"); U=$(realpath -e "$2")
[[ "$W" == "$(realpath "$HOME")"/ghost-amm-atomic-cpi.* && "$(dirname "$U")" == "$W" && "$(basename "$U")" == default-ring-proofs-v46c1.* ]] || { echo 'Arguments must be the atomic-CPI workspace and the passed V46C1 candidate inside it.' >&2; exit 2; }
for t in python3 cargo cargo-build-sbf rustup sha256sum realpath; do command -v "$t" >/dev/null || { echo "Missing required tool: $t" >&2; exit 1; }; done
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]]
[[ -s "$U/evidence/prior-paths.txt" ]] || { echo 'The V46C1 candidate has no evidence/prior-paths.txt.' >&2; exit 1; }
{ read -r P; read -r B; read -r S; read -r T; } < "$U/evidence/prior-paths.txt"
P=$(realpath -e "$P"); B=$(realpath -e "$B"); S=$(realpath -e "$S"); T=$(realpath -e "$T")
[[ "$(dirname "$P")" == "$W" && "$(basename "$P")" == master-regression-v45-fix1.* && "$(dirname "$B")" == "$W" && "$(basename "$B")" == native-reserve-v46b1.* && "$(dirname "$S")" == "$W" && "$(basename "$S")" == native-reserve-v46b2.* && "$(dirname "$T")" == "$W" && "$(basename "$T")" == signed-settlement-v46b3-fix1.* ]]
py(){ python3 -I -B "$@"; }
verify(){
  py - "$P" "$B" "$S" "$T" "$U" <<'V46C2_BASELINE'
import hashlib,json,re,sys
from pathlib import Path
p,b,s,t,u=map(Path,sys.argv[1:]); sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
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
# V46C1: the proofs, statements, funded tree, verifying key and rule this gate consumes, from the delivered sources.
NAMES='bootstrap add remove buy sell founder_exit trader_exit'.split()
need=set('''DO_NOT_DEPLOY.txt AUTHORIZATION.md spp.so token.so check.py host/Cargo.toml host/Cargo.lock host/tests/default_ring.rs
circuit/Cargo.toml circuit/Cargo.lock circuit/rust-toolchain.toml circuit/src/lib.rs
circuit/target/xark/ghost-amm-note-binding/circuit.xbc circuit/target/xark/ghost-amm-note-binding/vk.bin
fixtures/roles.bin fixtures/funded.tree.bin fixtures/funded-leaves.bin fixtures/operations.txt fixtures/economics.txt fixtures/negatives.txt
evidence/prior-paths.txt evidence/gate-status.json evidence/postcheck.txt evidence/relation.txt evidence/funded.txt evidence/sources.sha256'''.split())
for n in NAMES: need|={f'fixtures/{n}.{x}' for x in ('instruction.bin','spp.bin','root.bin','public.le','json')}|{f'export/{n}/{x}' for x in ('Cargo.toml','src/lib.rs','verifying_key.solana.bin','instruction_data.bin')}
c1=manifest(u,'v46c1-results.sha256',need,False)
for n,h in {'host/tests/default_ring.rs':'44b6c0d894e2e5142a16ed902b644957f6dc7e70f67918b49220eac5b7447fe2','check.py':'2117bfa0f13ff6bcde409d9e608a783787580698b6e9e7079d0cead265e9a5b8',
            'circuit/src/lib.rs':'0d9e3dfb4e1351db64cfb1c913005cbef8b6809d4e55e02c26fe1f8322614980','AUTHORIZATION.md':'5e37de9917afca863c9d953f26d82e4f3550e590c4e08067223e0882dae80d49'}.items(): assert c1[n]==h,n
for n in ['host/Cargo.toml','host/Cargo.lock','circuit/Cargo.toml','circuit/Cargo.lock','circuit/rust-toolchain.toml','spp.so','token.so']: assert c1[n]==b2[n],n
# The program is built with B2's pinned manifests and the verifier crate xark exported for the V46C1 key.
for n,h in {'program/Cargo.toml':'93ec78f001ea741de2d11153e7af10d7407653cafdf9532bb1b8ee35cc7648d4','program/Cargo.lock':'2a00ed52408ded7428fd99de8aafe10ca03cdbd8cb8418ec8c4120cd2679ab3c',
            'verifier/Cargo.toml':'4e12c40fc1e6bffe79c06c971cdfab5817042ebf3c1d41d13b1a6d8fdf4fdbf2','verifier/src/lib.rs':'d368d315481eecf52f7f9a0f22838f9ac19e1a8b021559c3b66d2558c09d8f4f'}.items(): assert b2[n]==h,n
z=json.loads((u/'evidence/gate-status.json').read_text())
for n in NAMES:
    assert c1[f'export/{n}/Cargo.toml']==b2['verifier/Cargo.toml'] and c1[f'export/{n}/src/lib.rs']==b2['verifier/src/lib.rs'],f'{n}: exported verifier crate source'
    assert c1[f'export/{n}/verifying_key.solana.bin']==z['verifying_key_sha256'] and c1[f'export/{n}/instruction_data.bin']==c1[f'fixtures/{n}.instruction.bin'],f'{n}: exported key and proof'
assert (u/'evidence/prior-paths.txt').read_text().splitlines()==[str(p),str(b),str(s),str(t)],'V46C1 prior paths'
assert z['release']=='BLOCKED' and z['suite_revision']=='V46C1' and z['default_ring_relation']=='PASSED_LOCAL_SEEDED_KEY' and z['default_ring_spp_proofs']=='PROVEN_LOCAL_NOT_SETTLED','V46C1 status'
assert (z['application_proofs'],z['spp_proofs'],z['refused_witnesses'],z['funded_deposits'],z['pool_operations_settled'])==(7,7,12,10,0) and z['program_authorization']=='NOT_IMPLEMENTED' and z['oracle_canonical_lifecycle']=='MATCHED','V46C1 status counts'
assert 'GHOST V46C1 FIXTURE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (u/'evidence/postcheck.txt').read_text(),'V46C1 checker verdict'
f=(u/'evidence/funded.txt').read_text()
assert 'GHOST V46C1 DEFAULT RING PROOFS EXPORTED operations=7 deposits=10 funded_history=10' in f and 'GHOST V46C1 SCRATCH BOOTSTRAP VERIFIED BY SPP leaves=12 history=11 custody_unchanged=true' in f,'V46C1 funded log'
print('GHOST V46C2 SEALED V46C1, V46B3 FIX1, B2, B1 AND V45 BASELINE MATCHED')
V46C2_BASELINE
}
verify
C=$(mktemp -d "$W/default-ring-program-v46c2.XXXXXX")
trap 'rc=$?; echo "V46C2 stopped at line $LINENO (exit $rc); candidate preserved: $C" >&2' ERR
printf '\nGHOST V46C2 candidate: %s\n' "$C"
mkdir -p "$C"/{host/tests,circuit/src,program/src,verifier/src,fixtures,evidence,sbf}
cp "$S/host/"{Cargo.toml,Cargo.lock} "$C/host/"
cp "$U/circuit/"{Cargo.toml,Cargo.lock,rust-toolchain.toml} "$C/circuit/"; cp "$U/circuit/src/lib.rs" "$C/circuit/src/"
cp "$S/program/"{Cargo.toml,Cargo.lock} "$C/program/"
cp "$U/export/bootstrap/"{Cargo.toml,verifying_key.solana.bin} "$C/verifier/"; cp "$U/export/bootstrap/src/lib.rs" "$C/verifier/src/"
for op in bootstrap add remove buy sell founder_exit trader_exit; do cp "$U/fixtures/$op."{instruction.bin,spp.bin,root.bin,public.le} "$C/fixtures/"; done
cp "$U/fixtures/"{roles.bin,funded.tree.bin,operations.txt,economics.txt} "$C/fixtures/"
cp "$U/"{spp.so,token.so,AUTHORIZATION.md} "$C/"
printf '%s\n' "$P" "$B" "$S" "$T" "$U" > "$C/evidence/prior-paths.txt"
cat > "$C/DO_NOT_DEPLOY.txt" <<'NOTICE'
TEST ONLY. The V46C2 AMM program for default-ring reserve notes, built with a seeded Groth16 verifying key that anyone can forge, one fixed synthetic base mint and a program id nobody holds a key for. It ran in-process under Mollusk with the pinned shielded pool ELF, on synthetic notes of publicly known test keys. Mollusk takes signer flags at face value, charges no fees and returns the prior accounts when an instruction fails: this gate shows what the two programs accept and refuse, and does not show signatures or rollback on a ledger. No validator, real funds, public RPC or deployment. Never reuse these keys or this ELF. Do not upload fixtures, snapshots, proofs or ELF files.
NOTICE
cat > "$C/IMPLEMENTATION.md" <<'V46C2_NOTES'
# V46C2: how the program implements the V46C authorization rule

AUTHORIZATION.md is the rule, sealed by V46C1 and copied here unchanged. program/src/lib.rs is the program.
This file maps one to the other, names the refusals this gate exercised for each step, and states where the
program does something the rule's text did not spell out. Read that second section before relying on the rule.

## Rule steps, program errors, refusals exercised

1. The actor signs; pool, position and stage are the canonical addresses.          errors 7101 7102 7103 7121
   pool_not_writable, add_foreign_system_program, bootstrap_by_wrong_actor, add_by_wrong_actor,
   add_position_of_another_actor, execute_without_actor_signature, pool_marked_signer, stage_of_another_actor
2. The statement equals stored pool state; bootstrap needs an empty pool.          errors 7102 7104 7105 7120
   add_before_bootstrap, bootstrap_other_pool_address, bootstrap_other_mint, bootstrap_other_application,
   bootstrap_nonzero_prior_anchor, add_fee_changed, add_version_changed, add_prior_supply_changed,
   add_prior_state_changed, add_prior_base_anchor_changed, add_prior_quote_anchor_changed,
   replay of each of the seven operations, add_on_closed_pool, bootstrap_on_closed_pool
3. The slot is inside a window at most 32 slots wide.                              error 7106
   add_before_window, add_after_window, add_window_too_wide, add_unknown_operation
4. Position and share arithmetic of the operation.                                 error 7107
   add_shares_not_matching_supply, add_prior_shares_changed
5. The application proof verifies under the embedded key.                          error 7108
   bootstrap_tampered_proof, add_tampered_proof, add_inflated_shares
6. The transact data is exactly what the operation allows.                         error 7111
   add_transact_hash_changed, add_reserve_outputs_swapped, add_public_withdrawal_smuggled, add_data_hash_set,
   add_ring_data_hash_set, add_message_smuggled, add_wrong_proof_shape, add_custom_ring_rail, add_output_dropped,
   add_input_dropped, add_duplicate_nullifier, add_input_tree_index_changed
7. CPI with accounts fixed by position; the shielded pool checks the rest.         error 7112; shielded pool 7008 7046
   add_extra_account, add_owner_signers_swapped, add_foreign_tree, add_second_tree_differs,
   add_foreign_shielded_pool_program, add_duplicate_nullifier_record, add_record_is_the_position;
   add_expiry_changed (7008), add_foreign_nullifier_record (7046)
8. State is written only after the CPI returns.                                    error 7113, not reachable here
   The program's own log shows seven state writes, one per version, and none in a refused attempt.

Staging, which is how a payload reaches `execute`: errors 7121 to 7125
   stage_begin_twice, stage_cancelled, stage_expired, stage_write_out_of_order, stage_write_past_length,
   stage_incomplete, stage_content_mismatch, stage_expiry_too_far, stage_cancel_by_other_actor,
   stage_write_by_other_actor
Position rent: error 7127
   close_position_with_shares, close_position0/1_by_other_actor, close_position0/1_twice
Instructions of the V45 test program that no longer exist: error 7100 for tags 0, 11, 13, 18, 30, 31, 32
Reserve notes spent by going to the shielded pool directly, without the program: shielded pool 7009 7008
   direct_spend_pool_unsigned (the pool address does not sign), direct_spend_actor_as_owner (the actor signs instead)

## Where the program goes beyond the rule's text

- At bootstrap the pool address also signs two System Program instructions, allocate and assign, which create
  its own 344-byte state account and hand it to this program. A program address has to sign its own allocation.
  No lamports leave it and the shielded pool is not involved. The rule says the address signs only when an
  operation has pool inputs; that sentence is true of the shielded pool CPI only. This is the one other use of
  the pool address's seeds.
- A closed pool is final. After the last share is redeemed the state keeps its version and a zero supply, and
  neither a new bootstrap nor any other operation is accepted for this mint again. This is V45 FIX1 behaviour.
- The base mint is the one synthetic mint of this test build, fixed in the program. Which assets a pool may
  admit is not decided here.
- A trader without a position may swap, and a swap never creates a position account. This gate does not exercise
  that case: its trader holds shares when it swaps.
- This build runs only with a verifying key marked `seeded`. It is a test program by construction; a production
  key cannot be dropped into it.
- The statement does not carry the transact expiry. The shielded pool's own proof does, and the shielded pool
  enforces it.

## What this gate does not show

Mollusk takes signer flags at face value, charges no fees and returns the prior accounts when an instruction
fails. This gate therefore shows what the two programs accept and refuse. It does not show signature checks or
rollback on a ledger; that takes signed transactions on the pinned validator. It does not withdraw to a wallet
the notes the pool paid out. The verifying key is seeded and forgeable. Nothing here has been audited.
V46C2_NOTES
cat > "$C/program/src/lib.rs" <<'V46C2_PROGRAM_RUST'
//! GHOST V46C2: the AMM program for DEFAULT-RING reserve notes. LOCAL TEST BUILD ONLY -- never deploy.
//!
//! It implements the V46C authorization rule sealed by V46C1 (AUTHORIZATION.md) and nothing else. The embedded
//! verifying key is a seeded test key that anyone can forge, the base mint and every key are synthetic, and the
//! program id is a byte pattern nobody holds a key for. It is the V45 FIX1 program with the Custom Ring parts
//! removed: no ring account, no ring registration, no fixture deposits, no forced-failure test instructions.
//!
//! Instructions, by first data byte:
//!    7  stage begin    [pool, actor (signer), stage, system]           digest[32] expiry slot[8] length[2]
//!    8  stage write    [pool, actor (signer), stage]                   digest[32] offset[2] bytes[1..=640]
//!    9  stage cancel   [pool, actor (signer), stage]                   digest[32]
//!   10  execute        [pool, position, actor (signer), tree, shielded pool, system, tree,
//!                       one nullifier record per input, owner signers, stage]   digest[32]
//!   12  close position [pool, actor (signer), position]                the position must hold no shares
//!
//! The pool address P signs in `execute` only: toward the shielded pool when the operation spends reserve notes,
//! and once, at bootstrap, toward the System Program to allocate and assign P's own state account.
//! There is no administrator, pause, upgrade hook, fee switch or fallback path.
// The entrypoint macro tests two cargo features that this crate does not define.
#![allow(unexpected_cfgs)]
#[cfg(not(feature="local-insecure-test-only"))]
compile_error!("TEST ONLY: seeded verifying key and synthetic keys; never deploy");
use solana_program::{account_info::AccountInfo,clock::Clock,entrypoint::ProgramResult,instruction::{AccountMeta,Instruction},program::invoke_signed,program_error::ProgramError,pubkey::Pubkey,rent::Rent,sysvar::Sysvar};
use ghost_state_verifier::{NUM_PUBLIC_INPUTS,SETUP,verify_instruction_data_strict};
use spr_interface::{SHIELDED_POOL_PROGRAM_ID,N_PUBLIC_SLOTS,instruction::{tag,instruction_data::transact::{TransactIxDataRef,CircuitId}}};
solana_program::entrypoint!(process_instruction);

const ID:Pubkey=Pubkey::new_from_array([79;32]);
const SYS:Pubkey=Pubkey::new_from_array([0;32]);
/// The one synthetic base mint this test build serves.
const BASE:[u8;32]=[66;32];
const POOL_SEED:&[u8]=b"ghost-v46c-default-ring-pool";
const POS_SEED:&[u8]=b"ghost-v46c-position";
const ST_SEED:&[u8]=b"ghost-v46c-stage";
/// Pool state: magic | config, 7 fields | version | share supply | state hash | reserve anchors, 2 fields.
const PM:&[u8;8]=b"GDRPOOL1";
const PLEN:usize=344;
/// Position: magic | pool | owner | share balance.
const OM:&[u8;8]=b"GDRPOSN1";
const OLEN:usize=80;
/// Application proof on the wire: 256 proof bytes, then 25 public fields of 32 little-endian bytes.
const WIRE:usize=1056;
/// Stage: magic | owner | pool | digest | expiry slot | written | length, then the payload.
const ST_MAGIC:&[u8;8]=b"GDRSTAG1";
const ST_HEADER:usize=116;
const ST_MAX:usize=4096;
const ST_LEN:usize=ST_HEADER+ST_MAX;
const ST_CHUNK:usize=640;

fn err(n:u32)->ProgramError{ProgramError::Custom(n)}
fn field(w:&[u8],i:usize)->&[u8]{&w[256+i*32..256+(i+1)*32]}
fn be_field(w:&[u8],i:usize)->[u8;32]{let mut b:[u8;32]=field(w,i).try_into().unwrap();b.reverse();b}
fn u64field(x:&[u8])->Result<u64,ProgramError>{if x.len()!=32||x[8..].iter().any(|v|*v!=0){return Err(err(7106))}Ok(u64::from_le_bytes(x[..8].try_into().unwrap()))}
/// A 32-byte key carried as two 16-byte limbs.
fn pair(a:&[u8],b:&[u8])->Result<[u8;32],ProgramError>{if a.len()!=32||b.len()!=32||a[16..].iter().chain(b[16..].iter()).any(|x|*x!=0){return Err(err(7106))}let mut out=[0;32];out[..16].copy_from_slice(&a[..16]);out[16..].copy_from_slice(&b[..16]);Ok(out)}
fn num(x:&[u8])->u64{u64::from_le_bytes(x.try_into().unwrap())}
fn auth_actor(a:&AccountInfo)->bool{a.is_signer&&a.is_writable&&!a.executable&&a.owner==&SYS&&a.data_len()==0}
fn check_pool(pid:&Pubkey,pool:&AccountInfo)->ProgramResult{
    let key=Pubkey::find_program_address(&[POOL_SEED,&BASE,&[0]],pid).0;
    if *pool.key!=key||pool.executable||pool.is_signer{return Err(err(7121))}Ok(())
}
/// Turns an empty system account at a program address into a zeroed account of `size` bytes owned by this program.
/// The payer tops it up to rent exemption; the address signs only its own allocation and assignment.
#[inline(never)]
fn alloc_raw<'a>(pid:&Pubkey,payer:&AccountInfo<'a>,target:&AccountInfo<'a>,system:&AccountInfo<'a>,size:usize,seeds:&[&[u8]])->ProgramResult{
    if !auth_actor(payer)||!target.is_writable||target.is_signer||target.executable||target.owner!=&SYS||target.data_len()!=0||target.key==payer.key||system.key!=&SYS||!system.executable{return Err(err(7122))}
    let before=target.lamports();let topup=Rent::get()?.minimum_balance(size).saturating_sub(before);if payer.lamports()<topup{return Err(err(7109))}
    if topup>0{let mut data=2u32.to_le_bytes().to_vec();data.extend_from_slice(&topup.to_le_bytes());let ix=Instruction{program_id:SYS,accounts:vec![AccountMeta::new(*payer.key,true),AccountMeta::new(*target.key,false)],data};invoke_signed(&ix,&[payer.clone(),target.clone(),system.clone()],&[])?;}
    let mut data=8u32.to_le_bytes().to_vec();data.extend_from_slice(&(size as u64).to_le_bytes());let ix=Instruction{program_id:SYS,accounts:vec![AccountMeta::new(*target.key,true)],data};invoke_signed(&ix,&[target.clone(),system.clone()],&[seeds])?;
    let mut data=1u32.to_le_bytes().to_vec();data.extend_from_slice(pid.as_ref());let ix=Instruction{program_id:SYS,accounts:vec![AccountMeta::new(*target.key,true)],data};invoke_signed(&ix,&[target.clone(),system.clone()],&[seeds])?;
    if target.owner!=pid||target.data_len()!=size||target.lamports()!=before.checked_add(topup).ok_or_else(||err(7109))?||target.try_borrow_data()?.iter().any(|v|*v!=0){return Err(err(7122))}Ok(())
}
/// Closes a program account and returns all its lamports to the actor.
#[inline(never)]
fn refund(owner:&AccountInfo,target:&AccountInfo)->ProgramResult{
    let amount=target.lamports();let total=owner.lamports().checked_add(amount).ok_or_else(||err(7109))?;
    target.try_borrow_mut_data()?.fill(0);target.resize(0)?;**owner.try_borrow_mut_lamports()?=total;**target.try_borrow_mut_lamports()?=0;target.assign(&SYS);
    solana_program::msg!("GHOST_V46C_RENT_REFUNDED {}",amount);Ok(())
}

/// The authorization rule, steps 1 to 8. Reached only from `stage_execute`, with the payload it authenticated:
/// a zero byte, the application proof and the shielded pool `transact` data.
#[inline(never)]
fn settle(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if *pid!=ID||NUM_PUBLIC_INPUTS!=25||SETUP!="seeded"||data.len()<=WIRE+1||data.len()>ST_MAX||data[0]!=0||accounts.len()<10{return Err(err(7100))}
    let w=&data[1..1+WIRE];let spp_bytes=&data[1+WIRE..];let pool=&accounts[0];let pos=&accounts[1];let owner=&accounts[2];let tree=&accounts[3];let executable=&accounts[4];let system=&accounts[5];let itree=&accounts[6];
    // 1. The actor signs. Pool and position are the canonical addresses for (application, mint, actor).
    if !owner.is_signer||!owner.is_writable||owner.executable||owner.owner!=&SYS||owner.data_len()!=0||!pool.is_writable||pool.executable||pool.is_signer||!pos.is_writable||pos.executable||pos.is_signer||pool.key==owner.key||pool.key==pos.key||owner.key==pos.key||system.key!=&SYS||!system.executable{return Err(err(7101))}
    let base=pair(field(w,2),field(w,3))?;let canonical=pair(field(w,0),field(w,1))?;
    let (pool_key,pool_bump)=Pubkey::find_program_address(&[POOL_SEED,&base,&[0]],pid);
    if pool_key!=*pool.key||canonical!=pool.key.to_bytes()||base!=BASE||pair(field(w,4),field(w,5))?!=pid.to_bytes(){return Err(err(7102))}
    if pair(field(w,9),field(w,10))?!=owner.key.to_bytes(){return Err(err(7103))}
    let (key,bump)=Pubkey::find_program_address(&[POS_SEED,pool.key.as_ref(),owner.key.as_ref()],pid);if key!=*pos.key{return Err(err(7103))}
    // 2. The statement equals stored pool state. Bootstrap requires an empty pool and zero anchors.
    let op=u64field(field(w,15))?;let boot=op==4;let start=u64field(field(w,17))?;let end=u64field(field(w,18))?;let now=Clock::get()?.slot;
    let version;let supply;let snapshot:[u8;PLEN];
    if boot {
        if pool.owner!=&SYS||pool.data_len()!=0||u64field(field(w,16))?!=0||u64field(field(w,13))?!=0||u64field(field(w,11))?!=0||field(w,20)!=[0;32]||field(w,21)!=[0;32]{return Err(err(7120))}
        version=0;supply=0;snapshot=[0;PLEN];
    } else {
        if pool.owner!=pid||pool.data_len()!=PLEN{return Err(err(7102))}
        let p=pool.try_borrow_data()?;if &p[..8]!=PM||&p[8..232]!=&w[256..480]{return Err(err(7102))}
        version=num(&p[232..240]);supply=num(&p[240..248]);if supply==0{return Err(err(7104))}
        if u64field(field(w,16))?!=version||u64field(field(w,13))?!=supply||field(w,7)!=&p[248..280]||field(w,20)!=&p[280..312]||field(w,21)!=&p[312..344]{return Err(err(7105))}
        snapshot=(&p[..]).try_into().map_err(|_|err(7102))?;
    }
    let next_version=version.checked_add(1).ok_or_else(||err(7106))?;
    // 3. The clock slot is inside the statement's window, at most 32 slots wide.
    if op>4||now<start||now>end||end.checked_sub(start).is_none_or(|n|n>32){return Err(err(7106))}
    // 4. Position and share arithmetic of the operation, as in V45 FIX1.
    let vacant=pos.owner==&SYS&&pos.data_len()==0;let balance=if vacant{0}else{if pos.owner!=pid||pos.data_len()!=OLEN{return Err(err(7107))}let p=pos.try_borrow_data()?;if &p[..8]!=OM||&p[8..40]!=pool.key.as_ref()||&p[40..72]!=owner.key.as_ref(){return Err(err(7107))}num(&p[72..80])};
    let old_balance=u64field(field(w,11))?;let new_balance=u64field(field(w,12))?;let new_supply=u64field(field(w,14))?;
    if (boot&&!vacant)||balance!=old_balance||balance>supply||new_balance>new_supply{return Err(err(7107))}
    let ok=match op{0=>new_balance>balance&&new_supply.checked_sub(supply)==new_balance.checked_sub(balance),1=>new_balance<balance&&supply.checked_sub(new_supply)==balance.checked_sub(new_balance),2|3=>new_balance==balance&&new_supply==supply,4=>vacant&&new_supply==1_000_000_000&&new_balance==new_supply,_=>false};if !ok{return Err(err(7107))}
    let terminal=new_supply==0;
    if terminal&&(op!=1||balance!=supply||new_balance!=0){return Err(err(7107))}
    // 5. The application proof verifies under the embedded key.
    if !verify_instruction_data_strict(w){return Err(err(7108))}
    solana_program::msg!("GHOST_V46C_APPLICATION_PROOF_ACCEPTED");
    // 6. The transact data is exactly what the operation allows.
    let tx=TransactIxDataRef::from_bytes(spp_bytes).map_err(|_|err(7111))?;
    // (inputs, real outputs, proof shape inputs x outputs, owner signers)
    let (ni,no,shape,ns)=if boot{(2usize,2usize,(2u8,2u8),1usize)}else if op==0{(4,2,(4,2),2)}else if op>=2{(3,3,(3,4),2)}else if terminal{(2,2,(2,2),1)}else{(2,4,(2,4),1)};
    let shape_ok=matches!(tx.circuit,CircuitId::ConfidentialSigner(i,o,n) if usize::from(n)==N_PUBLIC_SLOTS as usize&&(i,o)==shape);
    if !shape_ok||tx.inputs.len()!=ni||tx.outputs.len()!=no||tx.tree_contexts.len()!=1||!tx.interface_transfers.is_empty()||tx.data_hash.is_some()||tx.ring_data_hash.is_some()||!tx.messages.is_empty(){return Err(err(7111))}
    if be_field(w,24)!=*tx.private_tx_hash{return Err(err(7111))}
    if terminal{if be_field(w,22)!=[0;32]||be_field(w,23)!=[0;32]{return Err(err(7111))}}
    else if be_field(w,22)!=*tx.outputs[0].utxo_hash||be_field(w,23)!=*tx.outputs[1].utxo_hash{return Err(err(7111))}
    for(i,o)in tx.outputs.iter().enumerate(){if *o.utxo_hash==[0;32]||tx.outputs[..i].iter().any(|p|p.utxo_hash==o.utxo_hash){return Err(err(7111))}}
    for(i,x)in tx.inputs.iter().enumerate(){if x.tree_index!=0||x.nullifier_hash==[0;32]||tx.inputs[..i].iter().any(|p|p.nullifier_hash==x.nullifier_hash){return Err(err(7111))}}
    // 7. CPI to the shielded pool, accounts fixed by position: payer, tree, shielded pool, system, tree, one
    //    nullifier record per input, then the owner signers -- the actor alone at bootstrap, otherwise the pool
    //    address, followed by the actor when the actor spends notes too.
    let spp=Pubkey::new_from_array(SHIELDED_POOL_PROGRAM_ID);let canonical_tree=Pubkey::new_from_array(spr_interface::pda::tree(0).to_bytes());let signer_start=7+ni;
    if accounts.len()!=signer_start+ns||tree.key!=&canonical_tree||tree.key!=itree.key||tree.owner!=&spp||!tree.is_writable||!itree.is_writable||executable.key!=&spp||!executable.executable||accounts[signer_start].key!=(if boot{owner.key}else{pool.key})||(ns==2&&accounts[signer_start+1].key!=owner.key){return Err(err(7112))}
    for i in 0..ni{let nf=&accounts[7+i];if !nf.is_writable||nf.is_signer||[pool.key,pos.key,owner.key,tree.key,executable.key,system.key].contains(&nf.key)||accounts[7..7+i].iter().any(|x|x.key==nf.key){return Err(err(7112))}}
    let bb=[pool_bump];let pool_seeds:&[&[u8]]=&[POOL_SEED,&base,&[0],&bb];
    if boot{alloc_raw(pid,owner,pool,system,PLEN,pool_seeds)?;}
    if vacant&&(op==0||boot){let pb=[bump];alloc_raw(pid,owner,pos,system,OLEN,&[POS_SEED,pool.key.as_ref(),owner.key.as_ref(),&pb])?;let mut s=pos.try_borrow_mut_data()?;s[..8].copy_from_slice(OM);s[8..40].copy_from_slice(pool.key.as_ref());s[40..72].copy_from_slice(owner.key.as_ref());}
    let mut ix_data=Vec::with_capacity(spp_bytes.len()+1);ix_data.push(tag::TRANSACT);ix_data.extend_from_slice(spp_bytes);
    let metas=accounts[2..].iter().enumerate().map(|(i,x)|{let writable=i==0||i==1||(i>=4&&i<5+ni);let signer=i==0||i>=5+ni;if writable{AccountMeta::new(*x.key,signer)}else{AccountMeta::new_readonly(*x.key,signer)}}).collect();
    let ix=Instruction{program_id:spp,accounts:metas,data:ix_data};
    solana_program::msg!("GHOST_V46C_CPI_ENTER");
    // Signer seeds for the pool address are passed only when the operation spends reserve notes.
    if boot{invoke_signed(&ix,&accounts[2..],&[])?;}else{invoke_signed(&ix,&accounts[2..],&[pool_seeds])?;}
    solana_program::msg!("GHOST_V46C_CPI_RETURNED");
    // 8. Only now: version + 1, supply, state hash, new anchors and the position balance.
    if (op<2||boot)&&(pos.owner!=pid||pos.data_len()!=OLEN){return Err(err(7113))}
    {let mut p=pool.try_borrow_mut_data()?;if p.len()!=PLEN||&p[..]!=snapshot.as_slice(){return Err(err(7113))}if boot{p[..8].copy_from_slice(PM);p[8..232].copy_from_slice(&w[256..480]);}p[232..240].copy_from_slice(&next_version.to_le_bytes());p[240..248].copy_from_slice(&new_supply.to_le_bytes());p[248..280].copy_from_slice(field(w,8));p[280..312].copy_from_slice(field(w,22));p[312..344].copy_from_slice(field(w,23));}
    if op<2||boot{let mut p=pos.try_borrow_mut_data()?;if num(&p[72..80])!=balance{return Err(err(7113))}p[72..80].copy_from_slice(&new_balance.to_le_bytes());}
    solana_program::msg!("GHOST_V46C_STATE_WRITTEN version={} supply={}",next_version,new_supply);Ok(())
}

fn stage_identity(pid:&Pubkey,pool:&AccountInfo,owner:&AccountInfo,stage:&AccountInfo,digest:&[u8])->Result<u8,ProgramError>{
    check_pool(pid,pool)?;if !auth_actor(owner)||!stage.is_writable||stage.is_signer||stage.executable||stage.key==owner.key||stage.key==pool.key||owner.key==pool.key||digest.len()!=32{return Err(err(7121))}
    let (key,b)=Pubkey::find_program_address(&[ST_SEED,pool.key.as_ref(),owner.key.as_ref(),digest],pid);if *stage.key!=key{return Err(err(7121))}Ok(b)
}
fn stage_header(pid:&Pubkey,pool:&AccountInfo,owner:&AccountInfo,stage:&AccountInfo,digest:&[u8],s:&[u8])->ProgramResult{
    if stage.owner!=pid||s.len()!=ST_LEN||&s[..8]!=ST_MAGIC||&s[8..40]!=owner.key.as_ref()||&s[40..72]!=pool.key.as_ref()||&s[72..104]!=digest{return Err(err(7122))}Ok(())
}
fn stage_len(s:&[u8])->usize{u16::from_le_bytes(s[114..116].try_into().unwrap()) as usize}
fn stage_written(s:&[u8])->usize{u16::from_le_bytes(s[112..114].try_into().unwrap()) as usize}
/// Opens a staging account for one payload, named by the payload's SHA-256 digest. It expires within 32 slots.
#[inline(never)]
fn stage_begin(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if accounts.len()!=4||data.len()!=43{return Err(err(7123))}let pool=&accounts[0];let owner=&accounts[1];let stage=&accounts[2];let system=&accounts[3];let digest=&data[1..33];
    let b=stage_identity(pid,pool,owner,stage,digest)?;let expiry=num(&data[33..41]);let now=Clock::get()?.slot;let len=u16::from_le_bytes(data[41..43].try_into().unwrap()) as usize;
    if expiry<=now||expiry-now>32||len<=WIRE+1||len>ST_MAX{return Err(err(7123))}
    let bb=[b];alloc_raw(pid,owner,stage,system,ST_LEN,&[ST_SEED,pool.key.as_ref(),owner.key.as_ref(),digest,&bb])?;
    let mut s=stage.try_borrow_mut_data()?;s[..8].copy_from_slice(ST_MAGIC);s[8..40].copy_from_slice(owner.key.as_ref());s[40..72].copy_from_slice(pool.key.as_ref());s[72..104].copy_from_slice(digest);s[104..112].copy_from_slice(&expiry.to_le_bytes());s[114..116].copy_from_slice(&(len as u16).to_le_bytes());Ok(())
}
/// Appends the next chunk in order (8), or cancels the stage and refunds its rent to the actor (9).
#[inline(never)]
fn stage_write(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if accounts.len()!=3||data.len()<33{return Err(err(7123))}let pool=&accounts[0];let owner=&accounts[1];let stage=&accounts[2];let digest=&data[1..33];stage_identity(pid,pool,owner,stage,digest)?;
    let mut s=stage.try_borrow_mut_data()?;stage_header(pid,pool,owner,stage,digest,&s)?;
    if data[0]==9{if data.len()!=33{return Err(err(7123))}drop(s);return refund(owner,stage)}
    if data.len()<=35||data.len()>35+ST_CHUNK||Clock::get()?.slot>num(&s[104..112]){return Err(err(7123))}
    let offset=u16::from_le_bytes(data[33..35].try_into().unwrap()) as usize;let end=offset+data.len()-35;
    if offset!=stage_written(&s)||end>stage_len(&s)||end>ST_MAX{return Err(err(7124))}
    s[ST_HEADER+offset..ST_HEADER+end].copy_from_slice(&data[35..]);s[112..114].copy_from_slice(&(end as u16).to_le_bytes());Ok(())
}
/// Runs the rule on a complete, unexpired staged payload whose SHA-256 digest is the stage's name, then refunds
/// the stage's rent. If any step fails the whole transaction fails and nothing is kept.
#[inline(never)]
fn stage_execute(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if accounts.len()<11||data.len()!=33{return Err(err(7123))}let last=accounts.len()-1;let pool=&accounts[0];let owner=&accounts[2];let stage=&accounts[last];let digest=&data[1..33];stage_identity(pid,pool,owner,stage,digest)?;
    if accounts[..last].iter().any(|a|a.key==stage.key){return Err(err(7121))}
    let payload={let s=stage.try_borrow_data()?;stage_header(pid,pool,owner,stage,digest,&s)?;let len=stage_len(&s);if Clock::get()?.slot>num(&s[104..112])||len<=WIRE+1||len>ST_MAX||stage_written(&s)!=len{return Err(err(7124))}let d=&s[ST_HEADER..ST_HEADER+len];if d[0]!=0||solana_program::hash::hash(d).to_bytes().as_slice()!=digest{return Err(err(7125))}d.to_vec()};
    settle(pid,&accounts[..last],&payload)?;refund(owner,stage)
}
/// Returns the rent of a position that holds no shares.
#[inline(never)]
fn close_position(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if accounts.len()!=3||data.len()!=1{return Err(err(7127))}let pool=&accounts[0];let owner=&accounts[1];let pos=&accounts[2];check_pool(pid,pool)?;
    if !auth_actor(owner)||!pos.is_writable||pos.is_signer||pos.executable||pos.owner!=pid||pos.key==owner.key||pos.key==pool.key||pool.owner!=pid||pool.data_len()!=PLEN{return Err(err(7127))}
    if Pubkey::find_program_address(&[POS_SEED,pool.key.as_ref(),owner.key.as_ref()],pid).0!=*pos.key{return Err(err(7127))}
    {let p=pool.try_borrow_data()?;if &p[..8]!=PM{return Err(err(7127))}}
    {let p=pos.try_borrow_data()?;if p.len()!=OLEN||&p[..8]!=OM||&p[8..40]!=pool.key.as_ref()||&p[40..72]!=owner.key.as_ref()||num(&p[72..80])!=0{return Err(err(7127))}}
    refund(owner,pos)
}
pub fn process_instruction(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if *pid!=ID||data.is_empty(){return Err(err(7100))}
    match data[0]{7=>stage_begin(pid,accounts,data),8|9=>stage_write(pid,accounts,data),10=>stage_execute(pid,accounts,data),12=>close_position(pid,accounts,data),_=>Err(err(7100))}
}
V46C2_PROGRAM_RUST
cat > "$C/host/tests/amm_lifecycle.rs" <<'V46C2_HOST_RUST'
//! V46C2: the default-ring AMM program under Mollusk, with the pinned shielded pool ELF.
//! Ten real deposits rebuild the funded tree sealed by V46C1. The program then stages and executes the seven sealed
//! operations: in each, the program checks its rule and makes one CPI in which the shielded pool verifies its own
//! proof and, when reserve notes are spent, the pool address signs by program seeds. Refusals are exercised at the
//! state where each one matters.
//! Limits of this harness: Mollusk takes signer flags at face value and hands back the prior accounts when an
//! instruction fails. This test shows what the two programs accept and refuse. It does not show signatures, fees or
//! ledger rollback. Synthetic keys and a seeded verifying key; never deploy.
use mollusk_svm::{Mollusk,program::{loader_keys::{LOADER_V2,LOADER_V3},create_program_account_loader_v2,create_program_account_loader_v3,keyed_account_for_system_program}};
use solana_account::Account;
use solana_address::Address;
use solana_instruction::{AccountMeta,Instruction};
use solana_keypair::Keypair;
use solana_pubkey::Pubkey;
use spr_hasher::{Hasher,Sha256};
use spr_instruction::instruction::{AssetDeposit,Deposit,DepositAsset,DepositSplAccounts,Transact};
use spr_interface::{SHIELDED_POOL_PROGRAM_ID,pda,instruction::{tag,DepositIxData,InterfaceTransfer,MessageData,instruction_data::transact::{CircuitId,OwnerTag,TransactIxData}},state::{default_tree_fees,discriminator::TREE_ACCOUNT_DISCRIMINATOR,nullifier_tree_params,tree_account_size,STATE_HEIGHT}};
use spr_keypair::ShieldedKeypair;
use spr_tree::TreeAccount;
use std::{collections::HashSet,fmt::Write as _,fs,path::PathBuf};
const APP:[u8;32]=[79;32];
const BASE:[u8;32]=[66;32];
const POOL_SEED:&[u8]=b"ghost-v46c-default-ring-pool";
const POS_SEED:&[u8]=b"ghost-v46c-position";
const ST_SEED:&[u8]=b"ghost-v46c-stage";
const NAMES:[&str;7]=["bootstrap","add","remove","buy","sell","founder_exit","trader_exit"];
/// Per sealed operation: actor (0 founder, 1 trader), inputs, outputs, owner signers.
const PLAN:[(usize,usize,usize,usize);7]=[(0,2,2,1),(1,4,2,2),(1,2,4,1),(1,3,3,2),(1,3,3,2),(0,2,4,1),(1,2,2,1)];
/// The ten funded deposits of V46C1, in leaf order: (role, asset 0 SOL / 1 base, amount).
const DEPOSITS:[(usize,usize,u64);10]=[(0,0,7_000_000_011),(0,1,4_000_000_007),(0,0,12_999_999_989),(0,1,10_999_999_993),
    (1,0,1_750_000_003),(1,1,1_000_000_002),(1,0,350_000_003),(1,1,123_456_789),(1,0,17_899_999_994),(1,1,13_876_543_209)];
const CHUNK:usize=640;
const NOW:i64=1_800_000_000;
type Accounts=Vec<(Pubkey,Account)>;
fn acct(owner:Pubkey,data:Vec<u8>,lamports:u64)->Account{Account{owner,data,lamports,executable:false,rent_epoch:0}}
fn get<'a>(a:&'a Accounts,k:&Pubkey)->&'a Account{&a.iter().find(|(p,_)|p==k).unwrap().1}
/// An address nobody has funded is an empty system account with no lamports.
fn peek(a:&Accounts,k:&Pubkey)->Account{a.iter().find(|(p,_)|p==k).map(|(_,v)|v.clone()).unwrap_or_default()}
fn token(a:&Account)->u64{assert_eq!(a.data.len(),165);u64::from_le_bytes(a.data[64..72].try_into().unwrap())}
fn total(a:&Accounts)->u128{a.iter().map(|(_,v)|v.lamports as u128).sum()}
fn key(a:&Address)->Pubkey{Pubkey::new_from_array(a.to_bytes())}
fn hex(b:&[u8])->String{b.iter().map(|x|format!("{x:02x}")).collect()}
fn le(b:&[u8])->u64{u64::from_le_bytes(b.try_into().unwrap())}
fn field(w:&[u8],i:usize)->&[u8]{&w[256+32*i..288+32*i]}
fn num(x:&[u8])->u64{assert!(x[8..].iter().all(|v|*v==0));le(&x[..8])}
fn with(a:&Accounts,ix:&Instruction)->Accounts{let mut b=a.clone();for m in &ix.accounts{if !b.iter().any(|(k,_)|*k==m.pubkey){b.push((m.pubkey,Account::default()));}}b}
/// An instruction that must succeed. Returns the new world and the compute units it used.
fn run(m:&Mollusk,ix:&Instruction,a:&Accounts,label:&str)->(Accounts,u64){
    let a=with(a,ix);let r=m.process_instruction(ix,&a);
    assert!(r.raw_result.is_ok()&&format!("{:?}",r.program_result)=="Success","{label}: {:?} / {:?}",r.raw_result,r.program_result);
    let b:Accounts=a.iter().map(|(k,v)|(*k,r.get_account(k).unwrap_or(v).clone())).collect();
    assert_eq!(total(&a),total(&b),"{label}: lamports are conserved");(b,r.compute_units_consumed)
}
/// An instruction that must fail with exactly this program error. Nothing it did is kept.
fn refuse(m:&Mollusk,ix:&Instruction,a:&Accounts,code:u32)->Result<u64,String>{
    let a=with(a,ix);let r=m.process_instruction(ix,&a);let got=format!("{:?}",r.raw_result);
    if got==format!("Err(Custom({code}))"){Ok(r.compute_units_consumed)}else{Err(got)}
}
struct Env{app:Pubkey,spp:Pubkey,tree:Pubkey,pool:Pubkey,actors:[Pubkey;2],positions:[Pubkey;2]}
fn at(m:&mut Mollusk,slot:u64){m.warp_to_slot(slot);m.sysvars.clock.unix_timestamp=NOW;}
fn stage_key(e:&Env,actor:&Pubkey,digest:&[u8;32])->Pubkey{Pubkey::find_program_address(&[ST_SEED,e.pool.as_ref(),actor.as_ref(),digest],&e.app).0}
fn stage_accounts(e:&Env,actor:&Pubkey,digest:&[u8;32])->Vec<AccountMeta>{vec![AccountMeta::new_readonly(e.pool,false),AccountMeta::new(*actor,true),AccountMeta::new(stage_key(e,actor,digest),false)]}
fn begin(e:&Env,actor:&Pubkey,digest:&[u8;32],expiry:u64,len:usize)->Instruction{
    let mut data=vec![7];data.extend_from_slice(digest);data.extend_from_slice(&expiry.to_le_bytes());data.extend_from_slice(&u16::try_from(len).unwrap().to_le_bytes());
    let mut accounts=stage_accounts(e,actor,digest);accounts.push(AccountMeta::new_readonly(Pubkey::default(),false));Instruction{program_id:e.app,accounts,data}
}
fn write(e:&Env,actor:&Pubkey,digest:&[u8;32],offset:usize,chunk:&[u8])->Instruction{
    let mut data=vec![8];data.extend_from_slice(digest);data.extend_from_slice(&u16::try_from(offset).unwrap().to_le_bytes());data.extend_from_slice(chunk);
    Instruction{program_id:e.app,accounts:stage_accounts(e,actor,digest),data}
}
fn cancel(e:&Env,actor:&Pubkey,digest:&[u8;32])->Instruction{let mut data=vec![9];data.extend_from_slice(digest);Instruction{program_id:e.app,accounts:stage_accounts(e,actor,digest),data}}
fn digest_of(payload:&[u8])->[u8;32]{Sha256::hash(payload).unwrap()}
/// Stages a payload in full: one `begin`, then one `write` per 640-byte chunk. Returns the world, digest and writes.
fn stage(m:&Mollusk,e:&Env,a:&Accounts,actor:&Pubkey,payload:&[u8],expiry:u64)->(Accounts,[u8;32],usize){
    let digest=digest_of(payload);let mut b=run(m,&begin(e,actor,&digest,expiry,payload.len()),a,"stage begin").0;let mut writes=0;
    for (i,chunk) in payload.chunks(CHUNK).enumerate(){b=run(m,&write(e,actor,&digest,i*CHUNK,chunk),&b,"stage write").0;writes+=1;}
    (b,digest,writes)
}
/// A zero byte, the 1056-byte application proof, then the shielded pool transact data.
fn payload(wire:&[u8],spp:&[u8])->Vec<u8>{assert_eq!(wire.len(),1056);let mut p=vec![0u8];p.extend_from_slice(wire);p.extend_from_slice(spp);p}
/// The account list the pinned SDK builds for a transact with these owner signers.
fn sdk_accounts(e:&Env,payer:&Pubkey,owner_signers:Vec<Pubkey>,data:&TransactIxData)->Vec<AccountMeta>{
    let ix=Transact{payer:*payer,input_trees:vec![e.tree],output_tree:e.tree,owner_signers,interface_transfer_accounts:vec![],data:data.clone()}.instruction();
    assert_eq!(ix.program_id,e.spp);assert_eq!(ix.data[0],tag::TRANSACT);ix.accounts
}
/// The transact accounts of sealed operation `i`, checked position by position against the layout the program
/// hands to the shielded pool: payer, tree, shielded pool, system, tree, nullifier records, owner signers.
fn transact_accounts(e:&Env,i:usize,actor:&Pubkey,data:&TransactIxData)->Vec<AccountMeta>{
    let (_,ni,_,ns)=PLAN[i];let owners=if i==0{vec![*actor]}else if ns==1{vec![e.pool]}else{vec![e.pool,*actor]};
    let metas=sdk_accounts(e,actor,owners.clone(),data);
    let mut want=vec![(*actor,true,true),(e.tree,false,true),(e.spp,false,false),(Pubkey::default(),false,false),(e.tree,false,true)];
    for input in &data.inputs{want.push((pda::nullifier_pda(&e.tree,&input.nullifier_hash).0,false,true));}
    for owner in owners{want.push((owner,true,false));}
    assert_eq!(metas.iter().map(|x|(x.pubkey,x.is_signer,x.is_writable)).collect::<Vec<_>>(),want,"{}: SDK transact layout",NAMES[i]);assert_eq!(metas.len(),5+ni+ns);metas
}
/// `execute`: pool, position, the transact accounts, stage. A program address cannot sign a transaction, so the
/// pool address is passed unsigned; the program signs for it inside the CPI.
fn execute(e:&Env,who:usize,digest:&[u8;32],transact:&[AccountMeta])->Instruction{
    let mut accounts=vec![AccountMeta::new(e.pool,false),AccountMeta::new(e.positions[who],false)];
    accounts.extend(transact.iter().map(|x|if x.pubkey==e.pool{AccountMeta::new_readonly(e.pool,false)}else{x.clone()}));
    accounts.push(AccountMeta::new(stage_key(e,&e.actors[who],digest),false));
    let mut data=vec![10];data.extend_from_slice(digest);Instruction{program_id:e.app,accounts,data}
}
/// Stages `payload` for actor `who` on a copy of the world and returns how `execute` with these accounts is refused.
fn attempt(m:&Mollusk,e:&Env,a:&Accounts,who:usize,payload:&[u8],transact:&[AccountMeta],expiry:u64,code:u32)->Result<u64,String>{
    let (b,digest,_)=stage(m,e,a,&e.actors[who],payload,expiry);refuse(m,&execute(e,who,&digest,transact),&b,code)
}
fn tree_state(a:&Accounts,tree:Pubkey)->(u64,u64,[u8;32],[u8;32]){
    let mut b=get(a,&tree).data.clone();let mut t=TreeAccount::from_bytes(&mut b,tree.to_bytes()).unwrap();
    let (n,h,r)={let u=t.utxo_tree();(u.next_index(),u.current_root_index(),u.root())};
    (u64::try_from(n).unwrap(),u64::try_from(h).unwrap(),r,t.get_nullifier_tree_root(0).unwrap())
}
struct Refusals{rows:String,count:usize}
impl Refusals{
    fn add(&mut self,name:&str,code:u32,state:u64,slot:u64,result:Result<u64,String>){
        let cu=result.unwrap_or_else(|got|panic!("{name}: expected Custom({code}), got {got}"));
        writeln!(self.rows,"{name}\t{code}\t{state}\t{slot}\t{cu}").unwrap();self.count+=1;println!("GHOST V46C2 REFUSED {name} code={code} pool_version={state} slot={slot}");
    }
}

#[test]
fn settled_lifecycle(){
    // libtest prints its "test <name> ... " prefix without a newline; keep every marker on its own line.
    println!("V46C2 phase settled_lifecycle");
    let c=PathBuf::from(std::env::var("GHOST_V46C2_OUT").unwrap());let fx=c.join("fixtures");let snap=c.join("snapshots");fs::create_dir(&snap).unwrap();
    let app=Pubkey::new_from_array(APP);let spp=Pubkey::new_from_array(SHIELDED_POOL_PROGRAM_ID);let sys=Pubkey::default();let tree=pda::tree(0);let sol=pda::sol_interface();let mint=Pubkey::new_from_array(BASE);
    let token_pid=pda::spl_token_program_id();let vault=pda::spl_interface(&mint);let auth=pda::shielded_pool_cpi_authority();
    let keys=[ShieldedKeypair::from_keypair(&Keypair::new_from_array([131;32])).unwrap(),ShieldedKeypair::from_keypair(&Keypair::new_from_array([132;32])).unwrap()];
    let actors=[0,1].map(|i:usize|key(&keys[i].shielded_address().unwrap().solana_address().unwrap()));let atas=actors.map(|o|pda::associated_token_address(&o,&mint));
    let pool=Pubkey::find_program_address(&[POOL_SEED,&BASE,&[0u8]],&app).0;
    let positions=actors.map(|o|Pubkey::find_program_address(&[POS_SEED,pool.as_ref(),o.as_ref()],&app).0);
    let e=Env{app,spp,tree,pool,actors,positions};
    // The addresses are the ones V46C1 sealed its proofs for.
    let roles=fs::read(fx.join("roles.bin")).unwrap();assert_eq!(roles,[pool.to_bytes(),actors[0].to_bytes(),actors[1].to_bytes(),APP].concat(),"V46C1 roles");
    let app_elf=fs::read(c.join("sbf/ghost_atomic_cpi_gate.so")).unwrap();let token_elf=fs::read(c.join("token.so")).unwrap();
    let mut m=Mollusk::default();m.compute_budget.compute_unit_limit=1_400_000;at(&mut m,70);
    m.add_program_with_loader_and_elf(&spp,&LOADER_V3,&fs::read(c.join("spp.so")).unwrap());m.add_program_with_loader_and_elf(&token_pid,&LOADER_V2,&token_elf);m.add_program_with_loader_and_elf(&app,&LOADER_V3,&app_elf);
    let rent=|n:usize|m.sysvars.rent.minimum_balance(n);let (rent0,nf_rent,pool_rent,pos_rent,stage_rent)=(rent(0),rent(11),rent(344),rent(80),rent(116+4096));let fee=default_tree_fees().fee_per_tree;
    let mut data=vec![0;tree_account_size()];
    let nf_root={let t=TreeAccount::init(&mut data,TREE_ACCOUNT_DISCRIMINATOR,STATE_HEIGHT as u8,tree.to_bytes(),0,nullifier_tree_params(),default_tree_fees()).unwrap();t.get_nullifier_tree_root(0).unwrap()};
    let mut a:Accounts=vec![(tree,acct(spp,data,rent(tree_account_size())+10_000_000_000)),(spp,create_program_account_loader_v3(&spp)),keyed_account_for_system_program(),(sol,acct(sys,vec![],rent0)),(auth,acct(sys,vec![],rent0)),
        (token_pid,create_program_account_loader_v2(&token_elf)),(mint,acct(token_pid,vec![0;82],rent(82))),(vault,acct(token_pid,vec![0;165],rent(165))),(app,create_program_account_loader_v3(&app))];
    for i in 0..2{a.push((actors[i],acct(sys,vec![],100_000_000_000)));a.push((atas[i],acct(token_pid,vec![0;165],rent(165))));}
    // The pool, position, stage and nullifier record addresses start as what they are on a ledger: nothing at all.
    for k in [pool,positions[0],positions[1]]{a.push((k,Account::default()));}
    assert_eq!(a.iter().map(|(k,_)|*k).collect::<HashSet<_>>().len(),a.len());
    let rw=|k|AccountMeta::new(k,false);let ro=|k|AccountMeta::new_readonly(k,false);let tx=|accounts,data|Instruction{program_id:token_pid,accounts,data};
    let mut d=vec![20,6];d.extend_from_slice(actors[0].as_ref());d.push(0);a=run(&m,&tx(vec![rw(mint)],d),&a,"initialize_mint").0;
    for (k,owner) in [(vault,auth),(atas[0],actors[0]),(atas[1],actors[1])]{let mut d=vec![18];d.extend_from_slice(owner.as_ref());a=run(&m,&tx(vec![rw(k),ro(mint)],d),&a,"initialize_token_account").0;}
    for dest in atas{let mut d=vec![7];d.extend_from_slice(&15_000_000_000u64.to_le_bytes());a=run(&m,&tx(vec![rw(mint),rw(dest),AccountMeta::new_readonly(actors[0],true)],d),&a,"mint_synthetic_supply").0;}
    // Ten real default-ring deposits by the two actors, each the first tree write of its own slot, as in V46C1.
    for (i,(role,asset,amount)) in DEPOSITS.iter().enumerate(){
        at(&mut m,70+i as u64);let address=keys[*role].shielded_address().unwrap();
        let kind=if *asset==0{DepositAsset::Sol}else{DepositAsset::Spl(DepositSplAccounts{mint,user_token:atas[*role],token_program:token_pid})};
        let ix=Deposit{tree,depositor:actors[*role],deposits:vec![AssetDeposit{asset:kind,view_tag:address.confidential_view_tag().unwrap(),owner:address.owner_hash().unwrap(),amount:*amount,memo:None}]}.instruction().unwrap();
        assert_eq!(ix.program_id,spp);assert_eq!(ix.data[0],tag::DEPOSIT);assert_eq!(DepositIxData::deserialize(&ix.data[1..]).unwrap().deposits[0].amount,*amount);
        assert_eq!(ix.accounts.iter().filter(|x|x.is_signer).map(|x|x.pubkey).collect::<Vec<_>>(),vec![actors[*role]]);
        a=run(&m,&ix,&a,"default_ring_deposit").0;
    }
    assert_eq!(get(&a,&sol).lamports-rent0,40_000_000_000);assert_eq!(token(get(&a,&vault)),30_000_000_000);
    // The sealed proofs name root history entries of exactly this tree.
    let funded=fs::read(fx.join("funded.tree.bin")).unwrap();
    if get(&a,&tree).data!=funded{let d=&get(&a,&tree).data;let n=d.iter().zip(&funded).filter(|(x,y)|x!=y).count();panic!("the rebuilt funded tree differs from the V46C1 tree in {n} bytes (lengths {} and {})",d.len(),funded.len());}
    let (leaves,history,_,root_nf)=tree_state(&a,tree);assert_eq!((leaves,history,root_nf),(10,10,nf_root));
    println!("GHOST V46C2 FUNDED TREE MATCHED V46C1 bytes={} leaves=10 history=10",funded.len());
    let custody=(get(&a,&sol).lamports,token(get(&a,&vault)));let funded_lamports=actors.map(|k|get(&a,&k).lamports);
    // The sealed operations.
    let wires:Vec<Vec<u8>>=NAMES.iter().map(|n|fs::read(fx.join(format!("{n}.instruction.bin"))).unwrap()).collect();
    let spps:Vec<Vec<u8>>=NAMES.iter().map(|n|fs::read(fx.join(format!("{n}.spp.bin"))).unwrap()).collect();
    let txs:Vec<TransactIxData>=spps.iter().map(|b|{let t=TransactIxData::deserialize(b).unwrap();assert_eq!(&t.serialize().unwrap(),b,"sealed transact data is canonical");t}).collect();
    let metas:Vec<Vec<AccountMeta>>=(0..7).map(|i|transact_accounts(&e,i,&actors[PLAN[i].0],&txs[i])).collect();
    for i in 0..7{let (who,ni,no,_)=PLAN[i];let w=&wires[i];
        assert_eq!(txs[i].inputs.len(),ni);assert_eq!(txs[i].outputs.len(),no);assert_eq!((num(field(w,16)),num(field(w,17)),num(field(w,18))),(i as u64,140+40*i as u64,172+40*i as u64),"{}: version and window",NAMES[i]);
        assert_eq!([&field(w,9)[..16],&field(w,10)[..16]].concat(),actors[who].to_bytes(),"{}: actor",NAMES[i]);
    }
    let mut refusals=Refusals{rows:String::new(),count:0};
    let flip=|bytes:&[u8],byte:usize|{let mut v=bytes.to_vec();v[byte]^=1;v};
    let set=|w:&[u8],i:usize,x:u64|{let mut v=w.to_vec();v[256+32*i..264+32*i].copy_from_slice(&x.to_le_bytes());v};
    let bump=|w:&[u8],i:usize|set(w,i,num(field(w,i))+1);
    let reserialize=|i:usize,f:&dyn Fn(&mut TransactIxData)|{let mut t=txs[i].clone();f(&mut t);let b=t.serialize().unwrap();assert_ne!(b,spps[i]);b};

    // ---------- before bootstrap: the pool does not exist ----------
    at(&mut m,140);
    for t in [0u8,11,13,18,30,31,32]{refusals.add(&format!("unknown_instruction_{t}"),7100,0,140,refuse(&m,&Instruction{program_id:app,accounts:vec![AccountMeta::new(pool,false),AccountMeta::new(actors[0],true)],data:vec![t]},&a,7100));}
    refusals.add("add_before_bootstrap",7102,0,140,attempt(&m,&e,&a,1,&payload(&wires[1],&spps[1]),&metas[1],172,7102));
    refusals.add("bootstrap_by_wrong_actor",7103,0,140,attempt(&m,&e,&a,1,&payload(&wires[0],&spps[0]),&sdk_accounts(&e,&actors[1],vec![actors[1]],&txs[0]),172,7103));
    refusals.add("bootstrap_other_pool_address",7102,0,140,attempt(&m,&e,&a,0,&payload(&flip(&wires[0],256),&spps[0]),&metas[0],172,7102));
    refusals.add("bootstrap_other_mint",7102,0,140,attempt(&m,&e,&a,0,&payload(&flip(&wires[0],256+32*2),&spps[0]),&metas[0],172,7102));
    refusals.add("bootstrap_other_application",7102,0,140,attempt(&m,&e,&a,0,&payload(&flip(&wires[0],256+32*4),&spps[0]),&metas[0],172,7102));
    refusals.add("bootstrap_nonzero_prior_anchor",7120,0,140,attempt(&m,&e,&a,0,&payload(&flip(&wires[0],256+32*20),&spps[0]),&metas[0],172,7120));
    refusals.add("bootstrap_tampered_proof",7108,0,140,attempt(&m,&e,&a,0,&payload(&flip(&wires[0],40),&spps[0]),&metas[0],172,7108));

    let mut ops=String::new();let mut lamport_rows=String::new();let mut record_rows=String::new();let mut layout_rows=String::new();let mut leaves_expected=10u64;let mut queue=Vec::new();
    for i in 0..7{
        let name=NAMES[i];let (who,ni,no,ns)=PLAN[i];let actor=actors[who];let slot=140+40*i as u64;let w=&wires[i];let pay=payload(w,&spps[i]);
        if i==1{
            // ---------- the pool holds reserve notes; the next valid operation is the trader's add ----------
            let good=|m:&Mollusk,p:&[u8],t:&[AccountMeta],code:u32|attempt(m,&e,&a,1,p,t,slot+32,code);
            at(&mut m,slot);
            refusals.add("add_tampered_proof",7108,1,slot,good(&m,&payload(&flip(w,200),&spps[1]),&metas[1],7108));
            // Shares and supply both one higher: the arithmetic is consistent, the proof is for other numbers.
            refusals.add("add_inflated_shares",7108,1,slot,good(&m,&payload(&bump(&bump(w,12),14),&spps[1]),&metas[1],7108));
            refusals.add("add_shares_not_matching_supply",7107,1,slot,good(&m,&payload(&bump(w,12),&spps[1]),&metas[1],7107));
            refusals.add("add_window_too_wide",7106,1,slot,good(&m,&payload(&bump(w,18),&spps[1]),&metas[1],7106));
            refusals.add("add_unknown_operation",7106,1,slot,good(&m,&payload(&set(w,15,5),&spps[1]),&metas[1],7106));
            refusals.add("add_fee_changed",7102,1,slot,good(&m,&payload(&bump(w,6),&spps[1]),&metas[1],7102));
            // Each stored value the statement must equal, changed one at a time.
            refusals.add("add_version_changed",7105,1,slot,good(&m,&payload(&bump(w,16),&spps[1]),&metas[1],7105));
            refusals.add("add_prior_supply_changed",7105,1,slot,good(&m,&payload(&bump(w,13),&spps[1]),&metas[1],7105));
            refusals.add("add_prior_state_changed",7105,1,slot,good(&m,&payload(&flip(w,256+32*7),&spps[1]),&metas[1],7105));
            refusals.add("add_prior_base_anchor_changed",7105,1,slot,good(&m,&payload(&flip(w,256+32*20),&spps[1]),&metas[1],7105));
            refusals.add("add_prior_quote_anchor_changed",7105,1,slot,good(&m,&payload(&flip(w,256+32*21),&spps[1]),&metas[1],7105));
            refusals.add("add_prior_shares_changed",7107,1,slot,good(&m,&payload(&bump(w,11),&spps[1]),&metas[1],7107));
            refusals.add("add_transact_hash_changed",7111,1,slot,good(&m,&payload(w,&reserialize(1,&|t|t.private_tx_hash[31]^=1)),&metas[1],7111));
            refusals.add("add_reserve_outputs_swapped",7111,1,slot,good(&m,&payload(w,&reserialize(1,&|t|t.outputs.swap(0,1))),&metas[1],7111));
            refusals.add("add_public_withdrawal_smuggled",7111,1,slot,good(&m,&payload(w,&reserialize(1,&|t|t.interface_transfers.push(InterfaceTransfer::SolWithdrawal{amount:1}))),&metas[1],7111));
            refusals.add("add_data_hash_set",7111,1,slot,good(&m,&payload(w,&reserialize(1,&|t|t.data_hash=Some([1;32]))),&metas[1],7111));
            refusals.add("add_message_smuggled",7111,1,slot,good(&m,&payload(w,&reserialize(1,&|t|t.messages.push(MessageData{view_tag:[7;32],data:vec![1,2,3]}))),&metas[1],7111));
            refusals.add("add_ring_data_hash_set",7111,1,slot,good(&m,&payload(w,&reserialize(1,&|t|t.ring_data_hash=Some([1;32]))),&metas[1],7111));
            refusals.add("add_output_dropped",7111,1,slot,good(&m,&payload(w,&reserialize(1,&|t|{t.outputs.pop();})),&metas[1],7111));
            refusals.add("add_input_dropped",7111,1,slot,good(&m,&payload(w,&reserialize(1,&|t|{t.inputs.pop();})),&metas[1],7111));
            refusals.add("add_duplicate_nullifier",7111,1,slot,good(&m,&payload(w,&reserialize(1,&|t|t.inputs[1].nullifier_hash=t.inputs[0].nullifier_hash)),&metas[1],7111));
            refusals.add("add_input_tree_index_changed",7111,1,slot,good(&m,&payload(w,&reserialize(1,&|t|t.inputs[0].tree_index=1)),&metas[1],7111));
            refusals.add("add_wrong_proof_shape",7111,1,slot,good(&m,&payload(w,&reserialize(1,&|t|t.circuit=CircuitId::ConfidentialSigner(2,2,3))),&metas[1],7111));
            refusals.add("add_custom_ring_rail",7111,1,slot,good(&m,&payload(w,&reserialize(1,&|t|t.circuit=CircuitId::ConfidentialRingEddsa(4,2,3))),&metas[1],7111));
            // The application statement does not carry the expiry; the shielded pool's own proof does.
            refusals.add("add_expiry_changed",7008,1,slot,good(&m,&payload(w,&reserialize(1,&|t|t.expiry_unix_ts+=1)),&metas[1],7008));
            let mut extra=metas[1].clone();extra.push(AccountMeta::new_readonly(sol,false));refusals.add("add_extra_account",7112,1,slot,good(&m,&pay,&extra,7112));
            let mut swapped=metas[1].clone();let n=swapped.len();swapped.swap(n-2,n-1);refusals.add("add_owner_signers_swapped",7112,1,slot,good(&m,&pay,&swapped,7112));
            let mut other=metas[1].clone();other[1].pubkey=Pubkey::new_from_array([202;32]);other[4].pubkey=other[1].pubkey;refusals.add("add_foreign_tree",7112,1,slot,good(&m,&pay,&other,7112));
            let mut other=metas[1].clone();other[4].pubkey=Pubkey::new_from_array([202;32]);refusals.add("add_second_tree_differs",7112,1,slot,good(&m,&pay,&other,7112));
            let mut other=metas[1].clone();other[2].pubkey=token_pid;refusals.add("add_foreign_shielded_pool_program",7112,1,slot,good(&m,&pay,&other,7112));
            let mut other=metas[1].clone();other[3].pubkey=token_pid;refusals.add("add_foreign_system_program",7101,1,slot,good(&m,&pay,&other,7101));
            let mut other=metas[1].clone();other[5].pubkey=positions[1];refusals.add("add_record_is_the_position",7112,1,slot,good(&m,&pay,&other,7112));
            let mut other=metas[1].clone();other[6].pubkey=other[5].pubkey;refusals.add("add_duplicate_nullifier_record",7112,1,slot,good(&m,&pay,&other,7112));
            let mut foreign=metas[1].clone();foreign[5].pubkey=Pubkey::new_from_array([201;32]);refusals.add("add_foreign_nullifier_record",7046,1,slot,good(&m,&pay,&foreign,7046));
            refusals.add("add_by_wrong_actor",7103,1,slot,attempt(&m,&e,&a,0,&pay,&sdk_accounts(&e,&actors[0],vec![pool,actors[0]],&txs[1]),slot+32,7103));
            {let (b,digest,_)=stage(&m,&e,&a,&actor,&pay,slot+32);let good_ix=execute(&e,1,&digest,&metas[1]);
                let mut ix=good_ix.clone();ix.accounts[1]=AccountMeta::new(positions[0],false);refusals.add("add_position_of_another_actor",7103,1,slot,refuse(&m,&ix,&b,7103));
                let mut ix=good_ix.clone();for x in ix.accounts.iter_mut().filter(|x|x.pubkey==actor){x.is_signer=false;}refusals.add("execute_without_actor_signature",7121,1,slot,refuse(&m,&ix,&b,7121));
                let mut ix=good_ix.clone();ix.accounts[0]=AccountMeta::new(pool,true);refusals.add("pool_marked_signer",7121,1,slot,refuse(&m,&ix,&b,7121));
                let mut ix=good_ix.clone();ix.accounts[0]=AccountMeta::new_readonly(pool,false);refusals.add("pool_not_writable",7101,1,slot,refuse(&m,&ix,&b,7101));
                // Another actor cannot run this stage: the stage address is derived from its owner.
                let mut ix=execute(&e,0,&digest,&sdk_accounts(&e,&actors[0],vec![pool,actors[0]],&txs[1]));*ix.accounts.last_mut().unwrap()=AccountMeta::new(stage_key(&e,&actor,&digest),false);refusals.add("stage_of_another_actor",7121,1,slot,refuse(&m,&ix,&b,7121));
                refusals.add("stage_begin_twice",7122,1,slot,refuse(&m,&begin(&e,&actor,&digest,slot+32,pay.len()),&b,7122));
                refusals.add("stage_write_past_length",7124,1,slot,refuse(&m,&write(&e,&actor,&digest,pay.len(),&[0]),&b,7124));
                // Only its owner can write to a stage or cancel it and collect the rent.
                let mut ix=cancel(&e,&actors[0],&digest);ix.accounts[2]=AccountMeta::new(stage_key(&e,&actor,&digest),false);refusals.add("stage_cancel_by_other_actor",7121,1,slot,refuse(&m,&ix,&b,7121));
                let mut ix=write(&e,&actors[0],&digest,pay.len(),&[0]);ix.accounts[2]=AccountMeta::new(stage_key(&e,&actor,&digest),false);refusals.add("stage_write_by_other_actor",7121,1,slot,refuse(&m,&ix,&b,7121));
                // Cancelling returns exactly the stage rent; the cancelled stage cannot be executed.
                let (cancelled,_)=run(&m,&cancel(&e,&actor,&digest),&b,"stage cancel");let k=stage_key(&e,&actor,&digest);
                assert_eq!(get(&b,&k).lamports,stage_rent);assert_eq!(get(&cancelled,&k),&Account::default());assert_eq!(get(&cancelled,&actor).lamports,get(&a,&actor).lamports);
                println!("GHOST V46C2 STAGE CANCELLED refund={stage_rent} bytes={}",pay.len());
                refusals.add("stage_cancelled",7122,1,slot,refuse(&m,&good_ix,&cancelled,7122));
                at(&mut m,slot+33);refusals.add("stage_expired",7124,1,slot+33,refuse(&m,&good_ix,&b,7124));at(&mut m,slot);
            }
            {let digest=digest_of(&pay);let opened=run(&m,&begin(&e,&actor,&digest,slot+32,pay.len()),&a,"stage begin").0;
                refusals.add("stage_write_out_of_order",7124,1,slot,refuse(&m,&write(&e,&actor,&digest,CHUNK,&pay[CHUNK..2*CHUNK]),&opened,7124));
                let partial=run(&m,&write(&e,&actor,&digest,0,&pay[..CHUNK]),&opened,"stage write").0;refusals.add("stage_incomplete",7124,1,slot,refuse(&m,&execute(&e,1,&digest,&metas[1]),&partial,7124));
                let mut other=opened.clone();let last=pay.len()-1;let altered=flip(&pay,last);for (j,chunk) in altered.chunks(CHUNK).enumerate(){other=run(&m,&write(&e,&actor,&digest,j*CHUNK,chunk),&other,"stage write").0;}
                refusals.add("stage_content_mismatch",7125,1,slot,refuse(&m,&execute(&e,1,&digest,&metas[1]),&other,7125));
                refusals.add("stage_expiry_too_far",7123,1,slot,refuse(&m,&begin(&e,&actor,&digest,slot+33,pay.len()),&a,7123));
            }
            at(&mut m,slot-1);refusals.add("add_before_window",7106,1,slot-1,attempt(&m,&e,&a,1,&pay,&metas[1],slot+31,7106));
            at(&mut m,slot+33);refusals.add("add_after_window",7106,1,slot+33,attempt(&m,&e,&a,1,&pay,&metas[1],slot+65,7106));
            refusals.add("close_position_with_shares",7127,1,slot+33,refuse(&m,&Instruction{program_id:app,accounts:vec![AccountMeta::new_readonly(pool,false),AccountMeta::new(actors[0],true),AccountMeta::new(positions[0],false)],data:vec![12]},&a,7127));
        }
        if i==2{
            // ---------- nobody can spend the reserve notes by going to the shielded pool directly ----------
            at(&mut m,slot);let direct=|accounts:Vec<AccountMeta>|Instruction{program_id:spp,accounts,data:[vec![tag::TRANSACT],spps[2].clone()].concat()};
            // The valid proof and the right accounts, but the pool address does not sign: a transaction never can.
            let unsigned:Vec<AccountMeta>=metas[2].iter().map(|x|if x.pubkey==pool{AccountMeta::new_readonly(pool,false)}else{x.clone()}).collect();
            refusals.add("direct_spend_pool_unsigned",7009,2,slot,refuse(&m,&direct(unsigned),&a,7009));
            // The actor signs in the owner's place: the proof was made for the pool address.
            refusals.add("direct_spend_actor_as_owner",7008,2,slot,refuse(&m,&direct(sdk_accounts(&e,&actor,vec![actor],&txs[2])),&a,7008));
        }
        at(&mut m,slot);
        let before=a.clone();let (staged,digest,writes)=stage(&m,&e,&a,&actor,&pay,slot+32);let stage_k=stage_key(&e,&actor,&digest);
        assert_eq!(get(&staged,&stage_k).lamports,stage_rent);assert_eq!(get(&staged,&stage_k).owner,app);assert_eq!(&get(&staged,&stage_k).data[116..116+pay.len()],&pay[..]);
        let ix=execute(&e,who,&digest,&metas[i]);let staged=with(&staged,&ix);
        for (j,x) in ix.accounts.iter().enumerate(){writeln!(layout_rows,"{i}\t{name}\t{j}\t{}\t{}\t{}",hex(x.pubkey.as_ref()),x.is_signer as u8,x.is_writable as u8).unwrap();}
        assert!(!ix.accounts.iter().any(|x|x.pubkey==pool&&x.is_signer),"the pool address never signs the transaction");
        let records:Vec<Pubkey>=txs[i].inputs.iter().map(|x|pda::nullifier_pda(&tree,&x.nullifier_hash).0).collect();
        for k in &records{assert_eq!(peek(&staged,k),Account::default(),"{name}: nullifier record addresses are not pre-funded");}
        let (after,cu)=run(&m,&ix,&staged,name);a=after;
        // Pool state: exactly the sealed statement's successor.
        let p=get(&a,&pool);assert_eq!(p.owner,app);assert_eq!(p.data.len(),344);assert_eq!(&p.data[..8],b"GDRPOOL1");assert_eq!(&p.data[8..232],&w[256..480],"{name}: config");
        assert_eq!(le(&p.data[232..240]),i as u64+1,"{name}: version");assert_eq!(le(&p.data[240..248]),num(field(w,14)),"{name}: supply");
        assert_eq!(&p.data[248..280],field(w,8),"{name}: state hash");assert_eq!(&p.data[280..312],field(w,22));assert_eq!(&p.data[312..344],field(w,23));assert_eq!(p.lamports,pool_rent);
        if i>0{let old=get(&before,&pool);assert_eq!(le(&old.data[232..240]),num(field(w,16)));assert_eq!(le(&old.data[240..248]),num(field(w,13)));assert_eq!(&old.data[248..280],field(w,7));assert_eq!(&old.data[280..312],field(w,20));assert_eq!(&old.data[312..344],field(w,21));}
        // Position: the actor's share balance, and nobody else's.
        let q=get(&a,&positions[who]);assert_eq!(q.owner,app);assert_eq!(q.data.len(),80);assert_eq!(&q.data[..8],b"GDRPOSN1");assert_eq!(&q.data[8..40],pool.as_ref());assert_eq!(&q.data[40..72],actor.as_ref());
        assert_eq!(le(&q.data[72..80]),num(field(w,12)),"{name}: share balance");assert_eq!(peek(&a,&positions[1-who]),peek(&before,&positions[1-who]));
        let created=peek(&before,&positions[who])==Account::default();if !created{assert_eq!(le(&peek(&before,&positions[who]).data[72..80]),num(field(w,11)));}
        // Shielded pool: one nullifier record per input, the outputs appended, one new root, custody untouched.
        for (j,k) in records.iter().enumerate(){let r=get(&a,k);assert_eq!(r.owner,spp);assert_eq!(r.data.len(),11);assert_eq!(r.lamports,nf_rent);queue.push(le(&r.data[1..9]));
            writeln!(record_rows,"{i}\t{name}\t{j}\t{}\t{}\t{}\t{}",hex(k.as_ref()),hex(&txs[i].inputs[j].nullifier_hash),r.lamports,hex(&r.data)).unwrap();}
        leaves_expected+=no as u64;let (leaves,history,root,root_nf)=tree_state(&a,tree);
        assert_eq!((leaves,history,root_nf),(leaves_expected,11+i as u64,nf_root),"{name}: one root per operation");assert_eq!(root.to_vec(),fs::read(fx.join(format!("{name}.root.bin"))).unwrap(),"{name}: root sealed by V46C1");
        assert_eq!((get(&a,&sol).lamports,token(get(&a,&vault))),custody,"{name}: custody is untouched by a pool operation");
        // Each output's owner as the shielded pool resolves it: the pool address for the reserve pair, the actor otherwise.
        let owners:Vec<[u8;32]>=txs[i].outputs.iter().map(|o|match o.owner_tag{OwnerTag::Inline(t)=>t,OwnerTag::Account(n)=>metas[i][usize::from(n)].pubkey.to_bytes()}).collect();
        let terminal=num(field(w,14))==0;for (j,o) in owners.iter().enumerate(){assert_eq!(*o,if j<2&&!terminal{pool.to_bytes()}else{actor.to_bytes()},"{name}: owner of output {j}");}
        let tags:Vec<String>=txs[i].outputs.iter().map(|o|match o.owner_tag{OwnerTag::Inline(_)=>"inline".to_string(),OwnerTag::Account(n)=>format!("account{n}")}).collect();
        // Lamports, to the unit: the actor pays the tree fee and the rent of what it creates; the tree funds the records.
        let paid=fee+if i==0{pool_rent}else{0}+if created{pos_rent}else{0};
        assert_eq!(get(&before,&actor).lamports-get(&a,&actor).lamports,paid,"{name}: actor");assert_eq!(get(&a,&actors[1-who]).lamports,get(&before,&actors[1-who]).lamports);
        assert_eq!(get(&a,&tree).lamports as i128-get(&before,&tree).lamports as i128,fee as i128-(ni as u64*nf_rent) as i128,"{name}: tree");
        assert_eq!(get(&a,&stage_k),&Account::default(),"{name}: stage closed and refunded");assert_eq!(get(&a,&positions[who]).lamports,pos_rent);
        // Nothing else moved.
        let allowed:HashSet<Pubkey>=[pool,positions[who],actor,tree,stage_k].into_iter().chain(records.iter().copied()).collect();
        for (k,v) in &a{assert!(allowed.contains(k)||peek(&before,k)==*v,"{name}: unexpected change to {k}");}
        for (label,k) in [("founder",actors[0]),("trader",actors[1]),("pool",pool),("position0",positions[0]),("position1",positions[1]),("tree",tree),("sol_interface",sol),("stage",stage_k)]{writeln!(lamport_rows,"{i}\t{name}\t{label}\t{}\t{}",peek(&before,&k).lamports,peek(&a,&k).lamports).unwrap();}
        writeln!(lamport_rows,"{i}\t{name}\tvault_tokens\t{}\t{}",token(get(&before,&vault)),token(get(&a,&vault))).unwrap();
        fs::write(snap.join(format!("{i}-{name}.pool.bin")),&get(&a,&pool).data).unwrap();fs::write(snap.join(format!("{i}-{name}.tree.bin")),&get(&a,&tree).data).unwrap();
        for r in 0..2{fs::write(snap.join(format!("{i}-{name}.position{r}.bin")),&peek(&a,&positions[r]).data).unwrap();}
        writeln!(ops,"{i}\t{name}\t{who}\t{slot}\t{}\t{}\t{}\t{leaves}\t{history}\t{}\t{}\t{}\t{}\t{writes}\t{cu}\t{}",i+1,num(field(w,14)),num(field(w,12)),hex(&root),hex(&digest),hex(stage_k.as_ref()),pay.len(),tags.join(",")).unwrap();
        println!("GHOST V46C2 EXECUTED {name} actor={who} slot={slot} version={} supply={} shares={} leaves={leaves} history={history} nullifier_records={ni} owner_signers={ns} staged_bytes={} writes={writes} compute_units={cu}",i+1,num(field(w,14)),num(field(w,12)),pay.len());
        // The same payload again, one slot later and still inside its window.
        at(&mut m,slot+1);let code=if i==0{7120}else if i==6{7104}else{7105};
        refusals.add(&format!("replay_{name}"),code,i as u64+1,slot+1,attempt(&m,&e,&a,who,&pay,&metas[i],slot+33,code));
    }
    assert_eq!(leaves_expected,30);assert_eq!(queue.len(),18);
    // ---------- the pool is closed: shares are zero and the state is final ----------
    let end=382;at(&mut m,end);let p=get(&a,&pool);assert_eq!((le(&p.data[232..240]),le(&p.data[240..248])),(7,0));assert_eq!(&p.data[280..344],&[0u8;64][..]);
    refusals.add("add_on_closed_pool",7104,7,end,attempt(&m,&e,&a,1,&payload(&wires[1],&spps[1]),&metas[1],end+32,7104));
    refusals.add("bootstrap_on_closed_pool",7120,7,end,attempt(&m,&e,&a,0,&payload(&wires[0],&spps[0]),&metas[0],end+32,7120));
    let close=|r:usize|Instruction{program_id:app,accounts:vec![AccountMeta::new_readonly(pool,false),AccountMeta::new(actors[r],true),AccountMeta::new(positions[r],false)],data:vec![12]};
    let mut closed=String::new();
    for r in 0..2{
        assert_eq!(le(&get(&a,&positions[r]).data[72..80]),0);let before=get(&a,&actors[r]).lamports;
        // Somebody else cannot collect the rent of this position.
        let mut theft=close(1-r);theft.accounts[2]=AccountMeta::new(positions[r],false);refusals.add(&format!("close_position{r}_by_other_actor"),7127,7,end,refuse(&m,&theft,&a,7127));
        a=run(&m,&close(r),&a,"close position").0;assert_eq!(get(&a,&positions[r]),&Account::default());assert_eq!(get(&a,&actors[r]).lamports-before,pos_rent);
        writeln!(closed,"{r}\t{pos_rent}").unwrap();println!("GHOST V46C2 POSITION CLOSED role={r} refund={pos_rent}");
        refusals.add(&format!("close_position{r}_twice"),7127,7,end,refuse(&m,&close(r),&a,7127));
    }
    // What the whole lifecycle cost each actor in lamports, apart from the notes: tree fees and the pool's state rent.
    let spent=[0,1].map(|r:usize|funded_lamports[r]-get(&a,&actors[r]).lamports);
    assert_eq!(spent,[2*fee+pool_rent,5*fee]);assert_eq!((get(&a,&sol).lamports,token(get(&a,&vault))),custody);
    let mut out=String::new();
    for (k,v) in [("app",app),("spp",spp),("tree",tree),("pool",pool),("founder",actors[0]),("trader",actors[1]),("position0",positions[0]),("position1",positions[1]),("sol_interface",sol),("vault",vault)]{writeln!(out,"{k}\t{}",hex(v.as_ref())).unwrap();}
    for (k,v) in [("rent_nullifier_record",nf_rent),("rent_pool",pool_rent),("rent_position",pos_rent),("rent_stage",stage_rent),("tree_fee",fee),("lifecycle_cost_founder",spent[0]),("lifecycle_cost_trader",spent[1])]{writeln!(out,"{k}\t{v}").unwrap();}
    fs::write(snap.join("roles.tsv"),out).unwrap();fs::write(snap.join("operations.tsv"),ops).unwrap();fs::write(snap.join("lamports.tsv"),lamport_rows).unwrap();fs::write(snap.join("records.tsv"),record_rows).unwrap();
    fs::write(snap.join("execute-accounts.tsv"),layout_rows).unwrap();fs::write(snap.join("refusals.tsv"),&refusals.rows).unwrap();fs::write(snap.join("closed-positions.tsv"),closed).unwrap();
    fs::write(snap.join("queue.txt"),queue.iter().map(|q|q.to_string()).collect::<Vec<_>>().join(" ")+"\n").unwrap();
    println!("GHOST V46C2 LIFECYCLE SETTLED operations=7 refused={} deposits=10 leaves=30 history=17 nullifier_records=18 pool_version=7 shares=0",refusals.count);
}
V46C2_HOST_RUST
cat > "$C/check.py" <<'V46C2_CHECK_PY'
"""V46C2 separate reconciliation of the settled lifecycle. Shares no code with the Rust test or the program.

It re-derives every program address, the staged payload digests, the account list of each `execute`, the pool
state after each operation from the statements V46C1 sealed, the share balances from the oracle's requests, the
nullifier records, and every lamport that moved. It also holds its own table of what must be refused, and with
which error. It reads account snapshots written by the test; it cannot re-run a program.
"""
import hashlib, json, re, sys
from pathlib import Path

c = Path(sys.argv[1]); e = c / 'evidence'; fx = c / 'fixtures'; sn = c / 'snapshots'
sha = lambda b: hashlib.sha256(b).digest()
NAMES = ['bootstrap', 'add', 'remove', 'buy', 'sell', 'founder_exit', 'trader_exit']
APP = bytes([79]) * 32; BASE = bytes([66]) * 32; SYSTEM = bytes(32)
POOL_SEED = b'ghost-v46c-default-ring-pool'; POS_SEED = b'ghost-v46c-position'; ST_SEED = b'ghost-v46c-stage'
WHO = [0, 1, 1, 1, 1, 0, 1]; INPUTS = [2, 4, 2, 3, 3, 2, 2]; OUTPUTS = [2, 2, 4, 3, 3, 4, 2]; SIGNERS = [1, 2, 1, 2, 2, 1, 1]
# Share supply and the two balances after each operation, from the V46C-P1 oracle's canonical requests.
SUPPLY = [10**9, 1_250_000_000, 1_149_999_997, 1_149_999_997, 1_149_999_997, 149_999_997, 0]
SHARES = [(10**9, None), (10**9, 250_000_000), (10**9, 149_999_997), (10**9, 149_999_997), (10**9, 149_999_997), (0, 149_999_997), (0, 0)]

# ----- program addresses, derived here -----
P = 2**255 - 19; D = -121665 * pow(121666, P - 2, P) % P
def on_curve(b):
    y = int.from_bytes(b, 'little') & ((1 << 255) - 1)
    if y >= P: return False
    x2 = (y * y - 1) * pow(D * y * y + 1, P - 2, P) % P
    if x2 == 0: return True
    x = pow(x2, (P + 3) // 8, P)
    if (x * x - x2) % P: x = x * pow(2, (P - 1) // 4, P) % P
    return (x * x - x2) % P == 0
def pda(seeds, program):
    for bump in range(255, -1, -1):
        h = sha(b''.join(seeds) + bytes([bump]) + program + b'ProgramDerivedAddress')
        if not on_curve(h): return h
    raise AssertionError('no program address')
def b58(s):
    n = 0
    for ch in s: n = n * 58 + '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz'.index(ch)
    return n.to_bytes(32, 'big')
# Sanity only: the Ed25519 base point is on the curve and a derived address is not. The real cross-check follows:
# every address derived here must equal the one the SDK (V46C1 roles) and the Rust test derived.
SPP = b58('ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW')
assert pda([b'x'], SYSTEM) != pda([b'y'], SYSTEM) and not on_curve(pda([b'x'], SYSTEM)) and on_curve(bytes.fromhex('5866666666666666666666666666666666666666666666666666666666666666'))
rent = lambda size: (128 + size) * 6960
FEE = 5000; RECORD_RENT = rent(11); POOL_RENT = rent(344); POSITION_RENT = rent(80); STAGE_RENT = rent(116 + 4096)

def table(name, width):
    rows = [line.split('\t') for line in (sn / name).read_text().splitlines()]
    assert rows and all(len(r) == width for r in rows), name
    return rows
roles = dict(table('roles.tsv', 2))
fixed = (fx / 'roles.bin').read_bytes(); assert len(fixed) == 128 and fixed[96:] == APP, 'V46C1 roles'
pool, actors = fixed[:32], [fixed[32:64], fixed[64:96]]
assert pool == pda([POOL_SEED, BASE, b'\0'], APP), 'pool address'
positions = [pda([POS_SEED, pool, a], APP) for a in actors]
tree = pda([b'tree', (0).to_bytes(2, 'little')], SPP)
want = {'app': APP, 'spp': SPP, 'tree': tree, 'pool': pool, 'founder': actors[0], 'trader': actors[1], 'position0': positions[0], 'position1': positions[1]}
for k, v in want.items(): assert roles[k] == v.hex(), k
assert len({*want.values(), bytes.fromhex(roles['sol_interface']), bytes.fromhex(roles['vault'])}) == 10, 'role addresses are not distinct'
assert [int(roles[k]) for k in ('rent_nullifier_record', 'rent_pool', 'rent_position', 'rent_stage', 'tree_fee')] == [RECORD_RENT, POOL_RENT, POSITION_RENT, STAGE_RENT, FEE], 'rent and fee values'

# ----- what V46C1 sealed -----
num = lambda b: int.from_bytes(b, 'little')
def statement(name):
    raw = (fx / f'{name}.public.le').read_bytes(); ins = (fx / f'{name}.instruction.bin').read_bytes()
    assert len(raw) == 800 and len(ins) == 1056 and ins[256:] == raw, f'{name}: sealed statement and application instruction'
    return [raw[i:i + 32] for i in range(0, 800, 32)], ins
sealed = [dict(x.split('=') for x in line.split(' ')[1:]) for line in (fx / 'operations.txt').read_text().splitlines()]
assert len(sealed) == 7, 'sealed operations'

ops = table('operations.tsv', 16); layout = table('execute-accounts.tsv', 6); lam = table('lamports.tsv', 5); rec = table('records.tsv', 7)
assert [r[1] for r in ops] == NAMES, 'operation rows'
queue = 0; leaves = 10; previous = None; cost = [0, 0]; cu_total = 0; summary = []
for i, name in enumerate(NAMES):
    w, ins = statement(name); spp_data = (fx / f'{name}.spp.bin').read_bytes(); who = WHO[i]; actor = actors[who]; ni = INPUTS[i]; r = ops[i]
    assert w[9][:16] + w[10][:16] == actor and (num(w[15]), num(w[16]), num(w[17]), num(w[18])) == ([4, 0, 1, 2, 3, 1, 1][i], i, 140 + 40 * i, 172 + 40 * i), name
    # the staged payload and where it was staged
    payload = b'\0' + ins + spp_data; digest = sha(payload); stage = pda([ST_SEED, pool, actor, digest], APP)
    leaves += OUTPUTS[i]
    assert r[:2] == [str(i), name] and (int(r[2]), int(r[3]), int(r[4]), int(r[5]), int(r[6])) == (who, 140 + 40 * i, i + 1, SUPPLY[i], SHARES[i][who]), f'{name}: operation row'
    assert (int(r[7]), int(r[8])) == (leaves, 11 + i) and bytes.fromhex(r[9]) == (fx / f'{name}.root.bin').read_bytes(), f'{name}: tree'
    assert (r[10], r[11], int(r[12]), int(r[13])) == (digest.hex(), stage.hex(), len(payload), -(-len(payload) // 640)) and len(payload) <= 4096, f'{name}: staging'
    cu = int(r[14]); assert 0 < cu < 1_400_000, f'{name}: compute units'; cu_total += cu
    # pool state: exactly the sealed statement's successor, reached from exactly its predecessor
    p = (sn / f'{i}-{name}.pool.bin').read_bytes(); assert len(p) == 344 and p[:8] == b'GDRPOOL1' and p[8:232] == b''.join(w[:7]), f'{name}: pool config'
    assert w[0][:16] + w[1][:16] == pool and w[2][:16] + w[3][:16] == BASE and w[4][:16] + w[5][:16] == APP and num(w[6]) == 300, f'{name}: statement config'
    assert (num(p[232:240]), num(p[240:248]), p[248:280], p[280:312], p[312:344]) == (i + 1, SUPPLY[i], w[8], w[22], w[23]) and num(w[14]) == SUPPLY[i], f'{name}: pool state'
    if previous is None: assert (num(w[13]), w[20], w[21]) == (0, bytes(32), bytes(32)), f'{name}: bootstrap statement'
    else: assert (num(previous[232:240]), num(previous[240:248]), previous[248:280], previous[280:312], previous[312:344]) == (num(w[16]), num(w[13]), w[7], w[20], w[21]), f'{name}: not the successor of the stored state'
    assert (w[22] == w[23] == bytes(32)) == (SUPPLY[i] == 0), f'{name}: reserve anchors and closure'
    before = (None, None) if i == 0 else SHARES[i - 1]
    for role in range(2):
        q = (sn / f'{i}-{name}.position{role}.bin').read_bytes(); bal = SHARES[i][role]
        if bal is None: assert q == b'', f'{name}: position {role} exists before its first add'
        else: assert len(q) == 80 and q[:8] == b'GDRPOSN1' and q[8:40] == pool and q[40:72] == actors[role] and num(q[72:80]) == bal, f'{name}: position {role}'
    assert (num(w[11]), num(w[12])) == (before[who] or 0, SHARES[i][who]), f'{name}: statement share balances'
    # the transact data commits to the same private transaction hash and reserve outputs (big-endian on that wire)
    nulls = [bytes.fromhex(x) for x in sealed[i]['nullifiers'].split(',')]; outs = [bytes.fromhex(x) for x in sealed[i]['utxo_hashes'].split(',')]
    assert len(nulls) == ni and len(outs) == OUTPUTS[i] and spp_data.count(w[24][::-1]) == 1 and all(spp_data.count(x) == 1 for x in nulls + outs), f'{name}: sealed transact data'
    if SUPPLY[i]: assert outs[:2] == [w[22][::-1], w[23][::-1]], f'{name}: reserve outputs'
    # accounts of `execute`: pool, position, payer, tree, shielded pool, system, tree, records, owner signers, stage
    records = [pda([b'nullifier', tree, n], SPP) for n in nulls]
    owners = [(actor, 1, 0)] if i == 0 else [(pool, 0, 0)] + ([(actor, 1, 0)] if SIGNERS[i] == 2 else [])
    expect = [(pool, 0, 1), (positions[who], 0, 1), (actor, 1, 1), (tree, 0, 1), (SPP, 0, 0), (SYSTEM, 0, 0), (tree, 0, 1)] + [(k, 0, 1) for k in records] + owners + [(stage, 0, 1)]
    got = [(bytes.fromhex(x[3]), int(x[4]), int(x[5])) for x in layout if x[0] == str(i)]
    assert got == expect and [int(x[2]) for x in layout if x[0] == str(i)] == list(range(len(expect))), f'{name}: execute accounts'
    assert all(not s for k, s, _ in got if k == pool), 'the pool address never signs the transaction'
    assert len(set(records)) == ni and not set(records) & {pool, stage, tree, actor, *positions}, f'{name}: nullifier record addresses'
    # one nullifier record per input, created by the shielded pool, numbered in spend order
    rows = [x for x in rec if x[0] == str(i)]; assert len(rows) == ni, f'{name}: one nullifier record per input'
    for j, x in enumerate(rows):
        queue += 1
        assert x[1:3] == [name, str(j)] and (bytes.fromhex(x[3]), bytes.fromhex(x[4]), int(x[5])) == (records[j], nulls[j], RECORD_RENT), f'{name}: nullifier record {j}'
        assert bytes.fromhex(x[6]) == b'\x08' + queue.to_bytes(8, 'little') + bytes(2), f'{name}: nullifier record {j} contents'
    # lamports, to the unit
    m = {x[2]: (int(x[3]), int(x[4])) for x in lam if x[0] == str(i)}; assert len(m) == 9, f'{name}: lamport rows'
    created = before[who] is None; paid = FEE + (POOL_RENT if i == 0 else 0) + (POSITION_RENT if created else 0); cost[who] += paid
    me, other = ('founder', 'trader') if who == 0 else ('trader', 'founder')
    assert m[me][0] - m[me][1] == paid and m[other][0] == m[other][1], f'{name}: actors'
    assert m['pool'] == ((0, POOL_RENT) if i == 0 else (POOL_RENT, POOL_RENT)), f'{name}: pool rent'
    for role in range(2):
        held = lambda s: 0 if s is None else POSITION_RENT
        assert m[f'position{role}'] == (held(before[role]), held(SHARES[i][role])), f'{name}: position rent'
    assert m['tree'][1] - m['tree'][0] == FEE - ni * RECORD_RENT, f'{name}: tree'
    assert m['stage'] == (0, 0), f'{name}: stage rent not refunded'
    assert m['sol_interface'] == (40_000_000_000 + rent(0),) * 2 and m['vault_tokens'] == (30_000_000_000,) * 2, f'{name}: custody moved'
    summary.append({'name': name, 'actor': who, 'slot': 140 + 40 * i, 'version': i + 1, 'supply': SUPPLY[i], 'leaves': leaves, 'history': 11 + i, 'compute_units': cu, 'staged_bytes': len(payload)})
    previous = p
assert queue == 18 == len(rec) and leaves == 30 and (sn / 'queue.txt').read_text().split() == [str(n) for n in range(1, 19)], 'nullifier queue numbers'
assert len(lam) == 63 and len(layout) == sum(8 + INPUTS[i] + SIGNERS[i] for i in range(7)), 'row counts'
closed = table('closed-positions.tsv', 2); assert closed == [['0', str(POSITION_RENT)], ['1', str(POSITION_RENT)]], 'closed positions'
# after both positions are closed, what remains spent is the tree fees and the pool's state rent
assert cost == [2 * FEE + POOL_RENT + POSITION_RENT, 5 * FEE + POSITION_RENT], 'lifecycle cost'
assert [int(roles['lifecycle_cost_founder']), int(roles['lifecycle_cost_trader'])] == [cost[0] - POSITION_RENT, cost[1] - POSITION_RENT], 'lifecycle cost recorded by the test'

# ----- refusals: this table is the checker's own -----
REFUSED = [(f'unknown_instruction_{t}', 7100, 0) for t in (0, 11, 13, 18, 30, 31, 32)] + [
    ('add_before_bootstrap', 7102, 0), ('bootstrap_by_wrong_actor', 7103, 0), ('bootstrap_other_pool_address', 7102, 0), ('bootstrap_other_mint', 7102, 0), ('bootstrap_other_application', 7102, 0), ('bootstrap_nonzero_prior_anchor', 7120, 0), ('bootstrap_tampered_proof', 7108, 0),
    ('replay_bootstrap', 7120, 1),
    ('add_tampered_proof', 7108, 1), ('add_inflated_shares', 7108, 1), ('add_shares_not_matching_supply', 7107, 1), ('add_window_too_wide', 7106, 1), ('add_unknown_operation', 7106, 1), ('add_fee_changed', 7102, 1), ('add_version_changed', 7105, 1), ('add_prior_supply_changed', 7105, 1),
    ('add_prior_state_changed', 7105, 1), ('add_prior_base_anchor_changed', 7105, 1), ('add_prior_quote_anchor_changed', 7105, 1), ('add_prior_shares_changed', 7107, 1),
    ('add_message_smuggled', 7111, 1), ('add_ring_data_hash_set', 7111, 1), ('add_output_dropped', 7111, 1), ('add_input_dropped', 7111, 1), ('add_duplicate_nullifier', 7111, 1), ('add_input_tree_index_changed', 7111, 1),
    ('add_second_tree_differs', 7112, 1), ('add_foreign_system_program', 7101, 1), ('add_record_is_the_position', 7112, 1),
    ('add_foreign_tree', 7112, 1), ('add_foreign_shielded_pool_program', 7112, 1), ('add_duplicate_nullifier_record', 7112, 1), ('add_transact_hash_changed', 7111, 1), ('add_reserve_outputs_swapped', 7111, 1),
    ('add_public_withdrawal_smuggled', 7111, 1), ('add_data_hash_set', 7111, 1), ('add_wrong_proof_shape', 7111, 1), ('add_custom_ring_rail', 7111, 1),
    ('add_expiry_changed', 7008, 1), ('add_extra_account', 7112, 1), ('add_owner_signers_swapped', 7112, 1), ('add_foreign_nullifier_record', 7046, 1),
    ('add_by_wrong_actor', 7103, 1), ('add_position_of_another_actor', 7103, 1), ('execute_without_actor_signature', 7121, 1), ('pool_marked_signer', 7121, 1), ('pool_not_writable', 7101, 1),
    ('stage_of_another_actor', 7121, 1), ('stage_begin_twice', 7122, 1), ('stage_write_past_length', 7124, 1),
    ('stage_cancel_by_other_actor', 7121, 1), ('stage_write_by_other_actor', 7121, 1), ('stage_cancelled', 7122, 1), ('stage_expired', 7124, 1), ('stage_write_out_of_order', 7124, 1),
    ('stage_incomplete', 7124, 1), ('stage_content_mismatch', 7125, 1), ('stage_expiry_too_far', 7123, 1), ('add_before_window', 7106, 1), ('add_after_window', 7106, 1),
    ('close_position_with_shares', 7127, 1), ('replay_add', 7105, 2), ('direct_spend_pool_unsigned', 7009, 2), ('direct_spend_actor_as_owner', 7008, 2),
    ('replay_remove', 7105, 3), ('replay_buy', 7105, 4), ('replay_sell', 7105, 5), ('replay_founder_exit', 7105, 6), ('replay_trader_exit', 7104, 7),
    ('add_on_closed_pool', 7104, 7), ('bootstrap_on_closed_pool', 7120, 7),
    ('close_position0_by_other_actor', 7127, 7), ('close_position0_twice', 7127, 7), ('close_position1_by_other_actor', 7127, 7), ('close_position1_twice', 7127, 7)]
ref = table('refusals.tsv', 5)
assert sorted((r[0], int(r[1]), int(r[2])) for r in ref) == sorted(REFUSED) and len({r[0] for r in ref}) == len(REFUSED) == 82, 'refusals differ from the expected table'
assert all(0 < int(r[4]) < 1_400_000 for r in ref), 'compute units of a refusal'

# ----- the test's own log and the two programs' logs -----
run = (e / 'runtime.txt').read_text()
assert 'test result: ok. 1 passed; 0 failed' in run, 'the test did not pass'
assert 'GHOST V46C2 FUNDED TREE MATCHED V46C1 bytes=40080 leaves=10 history=10' in run, 'funded tree line'
done = re.findall(r'^GHOST V46C2 EXECUTED (\w+) actor=(\d) slot=(\d+) version=(\d+) supply=(\d+) shares=(\d+) leaves=(\d+) history=(\d+) nullifier_records=(\d) owner_signers=(\d) staged_bytes=(\d+) writes=(\d+) compute_units=(\d+)$', run, re.M)
assert [tuple(d) for d in done] == [(n, str(WHO[i]), str(140 + 40 * i), str(i + 1), str(SUPPLY[i]), str(SHARES[i][WHO[i]]), ops[i][7], str(11 + i), str(INPUTS[i]), str(SIGNERS[i]), ops[i][12], ops[i][13], ops[i][14]) for i, n in enumerate(NAMES)], 'executed lines and operation rows differ'
said = re.findall(r'^GHOST V46C2 REFUSED (\w+) code=(\d+) pool_version=(\d+) slot=(\d+)$', run, re.M)
assert [(a, b, c2, d) for a, b, c2, d in said] == [(r[0], r[1], r[2], r[3]) for r in ref], 'refusal lines and table differ'
assert f'GHOST V46C2 STAGE CANCELLED refund={STAGE_RENT} bytes=' in run and re.findall(r'^GHOST V46C2 POSITION CLOSED role=(\d) refund=(\d+)$', run, re.M) == [('0', str(POSITION_RENT)), ('1', str(POSITION_RENT))], 'stage cancel and position close lines'
assert 'GHOST V46C2 LIFECYCLE SETTLED operations=7 refused=82 deposits=10 leaves=30 history=17 nullifier_records=18 pool_version=7 shares=0' in run, 'final line of the test'
# What the programs themselves logged. State is written seven times, once per version, and never in a refused attempt.
logged = lambda text: len(re.findall(r'Program log: ' + re.escape(text), run))
written = re.findall(r'Program log: GHOST_V46C_STATE_WRITTEN version=(\d+) supply=(\d+)', run)
assert written == [(str(i + 1), str(SUPPLY[i])) for i in range(7)], 'state writes logged by the program'
# The application proof is accepted in the seven executed operations and in every attempt that is refused only later:
# by the transact data rule (7111), by the account rule (7112), or by the shielded pool inside the CPI. The CPI is
# entered in the seven operations and in those two attempts, and returns seven times.
later = sum(1 for _, code, _ in REFUSED if code in (7111, 7112)); in_cpi = sum(1 for n, _, _ in REFUSED if n in ('add_expiry_changed', 'add_foreign_nullifier_record'))
assert (later, in_cpi) == (19, 2), 'refusal table'
assert (logged('GHOST_V46C_APPLICATION_PROOF_ACCEPTED'), logged('GHOST_V46C_CPI_ENTER'), logged('GHOST_V46C_CPI_RETURNED')) == (7 + later + in_cpi, 7 + in_cpi, 7), 'program log counts'
# In the program's log a state write always follows a returned CPI, and an entered CPI either returns or ends the attempt.
order = ''.join({'CPI_ENTER': 'E', 'CPI_RETURNED': 'R', 'STATE_WRITTEN': 'W'}[x] for x in re.findall(r'Program log: GHOST_V46C_(CPI_ENTER|CPI_RETURNED|STATE_WRITTEN)', run))
assert re.fullmatch(r'(E(RW)?)*', order) and order.count('ERW') == 7, 'order of the program log'
failed = lambda program, code: len(re.findall(r'Program ' + program + r' failed: custom program error: ' + hex(code) + r'\b', run))
SPP58 = 'ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW'
# These three errors are the shielded pool's own: a proof that does not cover the data or signer, a record that is not
# the nullifier's, and a reserve owner that did not sign.
assert (failed(SPP58, 7008), failed(SPP58, 7046), failed(SPP58, 7009)) == (2, 1, 1), 'refusals by the shielded pool'
build = (e / 'build-sbf.txt').read_text()
assert not re.search(r'overflows the maximum allowed frame space|overwrites values in the frame', build) and not re.search(r'^error', build, re.M), 'SBF build log'

status = {
    'release': 'BLOCKED', 'suite_revision': 'V46C2',
    'scope': 'the default-ring AMM program executing the seven sealed V46C1 operations under Mollusk with the pinned shielded pool ELF; synthetic keys, seeded verifying key; no validator, no signatures, no fees',
    'program_authorization': 'PASSED_LOCAL_MOLLUSK_ONLY', 'authorization_rule': 'AUTHORIZATION.md sealed by V46C1',
    'operations_settled': 7, 'operations': summary, 'refused': len(REFUSED), 'refused_by_shielded_pool': 4,
    'pool_final': {'version': 7, 'share_supply': 0, 'reserve_anchors': 'zero'}, 'leaves': 30, 'root_history': 17, 'nullifier_records': 18,
    'custody_unchanged_by_pool_operations': True, 'nullifier_addresses_prefunded': False,
    'lamports_spent': {'founder': cost[0] - POSITION_RENT, 'trader': cost[1] - POSITION_RENT, 'tree_fee_per_operation': FEE, 'pool_state_rent': POOL_RENT},
    'compute_units_max': max(s['compute_units'] for s in summary), 'compute_unit_limit': 1_400_000,
    'program_sha256': hashlib.sha256((c / 'sbf/ghost_atomic_cpi_gate.so').read_bytes()).hexdigest(),
    'program_source_sha256': hashlib.sha256((c / 'program/src/lib.rs').read_bytes()).hexdigest(),
    'verifying_key_sha256': hashlib.sha256((c / 'verifier/verifying_key.solana.bin').read_bytes()).hexdigest(), 'verifying_key_setup': 'seeded',
    'failed_instruction_rollback': 'NOT_SHOWN_BY_MOLLUSK', 'signatures': 'NOT_VERIFIED_BY_MOLLUSK',
    'signed_ledger': 'NOT_EXECUTED', 'wallet_withdrawals_of_pool_outputs': 'NOT_EXECUTED', 'independent_audit': 'NOT_PERFORMED'}
(e / 'gate-status.json').write_text(json.dumps(status, indent=2) + '\n')
print('GHOST V46C2 SNAPSHOT RECONCILIATION MATCHED -- LOCAL CHECKER ONLY')
V46C2_CHECK_PY
(cd "$C" && sha256sum AUTHORIZATION.md IMPLEMENTATION.md spp.so token.so check.py program/{Cargo.toml,Cargo.lock,src/lib.rs} verifier/{Cargo.toml,src/lib.rs,verifying_key.solana.bin} host/{Cargo.toml,Cargo.lock,tests/amm_lifecycle.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} fixtures/* > evidence/sources.sha256)
grep -Fxq 'b49b912c6bf3d6c75a236443f394bfdd3bfbf1545da91ff54c025b5070aa8cb0  program/src/lib.rs' "$C/evidence/sources.sha256" || { echo 'The program source written by this script is not the one it pins; the script file is damaged.' >&2; exit 1; }
RUSTUP_DIR=$(realpath "${RUSTUP_HOME:-$HOME/.rustup}")
# Same build environment as the earlier gates; everything is offline.
local_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb CARGO_NET_OFFLINE=true "$@"; }
local_run rustc --version | grep -E '^rustc 1\.98\.1([[:space:]]|$)'
# Phase 1: build the program for SBF, exactly as V46B2 built its fixture. The build tool exits 0 on a stack frame
# overflow, so its log is checked for one.
(cd "$C/program" && local_run env CARGO_TARGET_DIR="$W/program/target" cargo build-sbf --tools-version v1.54 --sbf-out-dir "$C/sbf" -- --locked --offline --features local-insecure-test-only </dev/null) 2>&1 | tee "$C/evidence/build-sbf.txt"
[[ -s "$C/sbf/ghost_atomic_cpi_gate.so" ]]
if grep -Eq 'overflows the maximum allowed frame space|overwrites values in the frame' "$C/evidence/build-sbf.txt"; then echo 'The SBF build reports a stack frame overflow; see evidence/build-sbf.txt.' >&2; exit 1; fi
# The build tool also writes a random keypair file. The program id is a fixed byte pattern, never that key.
rm -f "$C/sbf/"*-keypair.json
grep -aFq 'GHOST_V46C_STATE_WRITTEN' "$C/sbf/ghost_atomic_cpi_gate.so"
if cmp -s "$C/sbf/ghost_atomic_cpi_gate.so" "$S/sbf/ghost_atomic_cpi_gate.so"; then echo 'The build produced the V46B2 fixture ELF, not this program.' >&2; exit 1; fi
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null && sha256sum sbf/ghost_atomic_cpi_gate.so > evidence/program.sha256)
# Phase 2: deposits, the seven staged operations and every refusal, under Mollusk. The complete log, with both
# programs' own log lines, goes to evidence/runtime.txt; the terminal shows it without the per-instruction lines.
(cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" GHOST_V46C2_OUT="$C" cargo test --release --locked --offline --test amm_lifecycle settled_lifecycle -- --exact --nocapture --test-threads=1 </dev/null) 2>&1 | tee "$C/evidence/runtime.txt" | grep --line-buffered -Ev '^\[[^]]*(DEBUG|TRACE) '
grep -Eq '^GHOST V46C2 LIFECYCLE SETTLED operations=7 refused=82 deposits=10 leaves=30 history=17 nullifier_records=18 pool_version=7 shares=0$' "$C/evidence/runtime.txt"
# Phase 3: separate reconciliation, then reseal the baselines.
py -u "$C/check.py" "$C" | tee "$C/evidence/postcheck.txt"
grep -Fxq 'GHOST V46C2 SNAPSHOT RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' "$C/evidence/postcheck.txt"
verify
cmp "$C/spp.so" "$P/spp.so"; cmp "$C/token.so" "$P/token.so"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null && sha256sum -c evidence/program.sha256 >/dev/null)
(cd "$C" && { sha256sum DO_NOT_DEPLOY.txt AUTHORIZATION.md IMPLEMENTATION.md spp.so token.so check.py sbf/ghost_atomic_cpi_gate.so program/{Cargo.toml,Cargo.lock,src/lib.rs} verifier/{Cargo.toml,src/lib.rs,verifying_key.solana.bin} host/{Cargo.toml,Cargo.lock,tests/amm_lifecycle.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs}; find fixtures snapshots evidence -type f ! -name v46c2-results.sha256 -print0 | sort -z | xargs -0 sha256sum; } > evidence/v46c2-results.sha256 && sha256sum -c evidence/v46c2-results.sha256 >/dev/null)
printf '\nGHOST V46C2 DEFAULT RING PROGRAM AUTHORIZATION PASSED -- MOLLUSK ONLY, SEEDED TEST KEY.\nCandidate: %s\nEvidence: %s/evidence/v46c2-results.sha256\nRead %s/IMPLEMENTATION.md: it states where the program goes beyond the rule.\nSignatures, ledger rollback, wallet withdrawal of pool outputs and production remain OPEN. Never deploy.\n' "$C" "$C" "$C"
