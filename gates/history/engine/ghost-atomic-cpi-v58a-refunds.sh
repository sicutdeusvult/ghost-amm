#!/usr/bin/env bash
# V58A: the service pays back what nobody can fill any more. An order has a last slot. Up to V57A an order whose
# last slot had passed stayed where it was until whoever knew it built its refund herself: two proofs of her own,
# and a relayer to send them. A buyer who made her order on a page has, for now, no way to do that. In this gate
#   - the service, when it has no payment to make and no order to fill, pays back the oldest order it can read
#     whose last slot is before the slot it was told: the whole note, to the address the order names, through the
#     refund door, with both proofs of its own making and its own wallet paying. The refund is the one the common
#     code builds for a maker; it needs no key of anybody and no key of a market, so it does not matter whose
#     market the order is of. The service earns nothing by it;
#   - an order whose refund cannot be built -- anybody can put an order on the ledger that pays an address nothing
#     can be encrypted to -- is kept back for as long as the process lives, and the turn goes on to the next order:
#     one such order does not stand in the way of any other;
#   - a maker can still pay herself back. Whoever comes second, she or the service, finds the note spent: the pool
#     refuses the second refund, and nothing is paid twice.
# The run is the run of V57A with three transactions more: 78 transactions, 14 of which fail on the ledger, each
# for its reason, and one the service's node refuses. The stranger's small order and an order of alice's, made of
# shielded notes, are paid back by the service; each of the two then sends a refund of their own, which the pool
# refuses. A second order for the dead end lapses and is kept back, in the turn that pays alice back, and by every
# life after it, once. Three orders are paid back by their makers as before.
# The program is revision 6 as V52A built it: its file and its source are taken from the sealed V57A candidate, and
# nothing is built for SBF here. No relation changed. The common code, the service's client for a node, its front
# door and the lines that put its binary together are V57A's. The service is held against V57A's by the changes
# the checker writes out: ten. The checker states the new part of the service's policy as it states the rest, says
# for every turn whether an order must be paid back or kept back, reads the refund door the service signed from
# its bytes, and takes its cost from the service's wallet. REFUNDS.md says what changed, what the run shows and
# does not show, what a refund costs you and how that can be used against you, and what is yours to decide.
# Needs the sealed xark binary, the pinned Agave 4.3.2 solana-test-validator of this workspace, and the local
# shielded pool prover on 127.0.0.1:3001 with four ring proving keys (transfer_eddsa_ring_1_2, transfer_ring_1_2,
# transfer_ring_2_4, transfer_ring_3_4). The validator, the relay and the door listen on loopback only; the
# validator is stopped at the end. Synthetic keys and two seeded verifying keys. No real keys/funds, public RPC or deployment.
# GHOST_V58A_TICKS_PER_SLOT=128 (or 256, 512) makes slots two (four, eight) times as long as the real network's.
set -euo pipefail
umask 077
unset PYTHONOPTIMIZE PYTHONPATH PYTHONHOME
export LC_ALL=C
[[ $# == 2 ]] || { echo 'Usage: script <workspace> <passed V57A>' >&2; exit 2; }
TICKS=${GHOST_V58A_TICKS_PER_SLOT:-64}
[[ "$TICKS" =~ ^(64|128|256|512)$ ]] || { echo 'GHOST_V58A_TICKS_PER_SLOT must be 64, 128, 256 or 512. No candidate created.' >&2; exit 2; }
W=$(realpath -e "$1"); N=$(realpath -e "$2")
[[ "$W" == "$(realpath "$HOME")"/ghost-amm-atomic-cpi.* && "$(dirname "$N")" == "$W" && "$(basename "$N")" == pool-numbers-v57a.* ]] || { echo 'Arguments must be the atomic-CPI workspace and the passed V57A candidate inside it (pool-numbers-v57a.XXXXXX).' >&2; exit 2; }
for t in python3 cargo rustup sha256sum realpath cmp; do command -v "$t" >/dev/null || { echo "Missing required tool: $t" >&2; exit 1; }; done
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]]
[[ -s "$N/evidence/prior-paths.txt" ]] || { echo 'The V57A candidate has no evidence/prior-paths.txt.' >&2; exit 1; }
{ read -r P && read -r B && read -r S && read -r T && read -r U && read -r R && read -r G && read -r D && read -r E && read -r F && read -r H && read -r L && read -r M && read -r A && read -r Q && read -r O && read -r V && read -r J && read -r Z && read -r Y && read -r X && read -r I; } < "$N/evidence/prior-paths.txt" || { echo 'evidence/prior-paths.txt of the V57A candidate does not list twenty-two earlier candidates. No candidate created.' >&2; exit 1; }
P=$(realpath -e "$P"); B=$(realpath -e "$B"); S=$(realpath -e "$S"); T=$(realpath -e "$T"); U=$(realpath -e "$U"); R=$(realpath -e "$R"); G=$(realpath -e "$G"); D=$(realpath -e "$D"); E=$(realpath -e "$E"); F=$(realpath -e "$F"); H=$(realpath -e "$H"); L=$(realpath -e "$L"); M=$(realpath -e "$M"); A=$(realpath -e "$A"); Q=$(realpath -e "$Q"); O=$(realpath -e "$O"); V=$(realpath -e "$V"); J=$(realpath -e "$J"); Z=$(realpath -e "$Z"); Y=$(realpath -e "$Y"); X=$(realpath -e "$X"); I=$(realpath -e "$I")
[[ "$(dirname "$P")" == "$W" && "$(basename "$P")" == master-regression-v45-fix1.* && "$(dirname "$B")" == "$W" && "$(basename "$B")" == native-reserve-v46b1.* && "$(dirname "$S")" == "$W" && "$(basename "$S")" == native-reserve-v46b2.* && "$(dirname "$T")" == "$W" && "$(basename "$T")" == signed-settlement-v46b3-fix1.* && "$(dirname "$U")" == "$W" && "$(basename "$U")" == default-ring-proofs-v46c1.* && "$(dirname "$R")" == "$W" && "$(basename "$R")" == default-ring-program-v46c2.* && "$(dirname "$G")" == "$W" && "$(basename "$G")" == signed-lifecycle-v46c3.* && "$(dirname "$D")" == "$W" && "$(basename "$D")" == reserve-checkpoint-v46d1.* && "$(dirname "$E")" == "$W" && "$(basename "$E")" == private-checkpoint-v46d2.* && "$(dirname "$F")" == "$W" && "$(basename "$F")" == private-checkpoint-program-v46d3.* && "$(dirname "$H")" == "$W" && "$(basename "$H")" == signed-recovery-v46d4.* && "$(dirname "$L")" == "$W" && "$(basename "$L")" == live-proofs-v46d5.* && "$(dirname "$M")" == "$W" && "$(basename "$M")" == private-funding-v46e1.* && "$(dirname "$A")" == "$W" && "$(basename "$A")" == launch-profile-v47a-fix1.* && "$(dirname "$Q")" == "$W" && "$(basename "$Q")" == market-door-v49a.* && "$(dirname "$O")" == "$W" && "$(basename "$O")" == market-program-v49b.* && "$(dirname "$V")" == "$W" && "$(basename "$V")" == market-service-v50a.* && "$(dirname "$J")" == "$W" && "$(basename "$J")" == signed-service-v51a.* && "$(dirname "$Z")" == "$W" && "$(basename "$Z")" == one-transaction-v52a.* && "$(dirname "$Y")" == "$W" && "$(basename "$Y")" == node-ledger-v53a.* && "$(dirname "$X")" == "$W" && "$(basename "$X")" == front-door-v54a.* && "$(dirname "$I")" == "$W" && "$(basename "$I")" == suite-v54b.* ]] || { echo 'evidence/prior-paths.txt of the V57A candidate does not name the twenty-two earlier candidates of this workspace. No candidate created.' >&2; exit 1; }
py(){ python3 -I -B "$@"; }
PYTHON=$(command -v python3)
verify(){
  py - "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" "$H" "$L" "$M" "$A" "$Q" "$O" "$V" "$J" "$Z" "$Y" "$X" "$I" "$N" <<'V58A_BASELINE'
import hashlib,json,re,sys
from pathlib import Path
p,b,s,t,u,r,g,v46d1,v46d2,v46d3,v46d4,v46d5,v46e1,v47a,v49a,v49b,v50a,v51a,v52a,v53a,v54a,v54b,v57a=map(Path,sys.argv[1:]); sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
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
# V46C2: the program source, its ELF, the Mollusk snapshots and the fixtures this gate replays, from the delivered sources.
need=set('''DO_NOT_DEPLOY.txt AUTHORIZATION.md IMPLEMENTATION.md spp.so token.so check.py sbf/ghost_atomic_cpi_gate.so
program/Cargo.toml program/Cargo.lock program/src/lib.rs verifier/Cargo.toml verifier/src/lib.rs verifier/verifying_key.solana.bin
host/Cargo.toml host/Cargo.lock host/tests/amm_lifecycle.rs circuit/Cargo.toml circuit/Cargo.lock circuit/rust-toolchain.toml circuit/src/lib.rs
fixtures/roles.bin fixtures/funded.tree.bin fixtures/operations.txt fixtures/economics.txt
snapshots/roles.tsv snapshots/operations.tsv snapshots/lamports.tsv snapshots/records.tsv snapshots/execute-accounts.tsv snapshots/refusals.tsv snapshots/closed-positions.tsv snapshots/queue.txt
evidence/build-sbf.txt evidence/runtime.txt evidence/postcheck.txt evidence/gate-status.json evidence/sources.sha256 evidence/program.sha256 evidence/prior-paths.txt'''.split())
SEALED=['roles.bin','funded.tree.bin','operations.txt','economics.txt']+[f'{n}.{x}' for n in NAMES for x in ('instruction.bin','spp.bin','root.bin','public.le')]
need|={f'fixtures/{n}' for n in SEALED}|{f'snapshots/{i}-{n}.{x}.bin' for i,n in enumerate(NAMES) for x in ('pool','position0','position1','tree')}
c2=manifest(r,'v46c2-results.sha256',need,True)
for n,h in {'program/src/lib.rs':'b49b912c6bf3d6c75a236443f394bfdd3bfbf1545da91ff54c025b5070aa8cb0','host/tests/amm_lifecycle.rs':'c6c919bd1a8a71dbc82366f98ed7e05df591c1bec74907403fb3cf4bc241996f',
            'check.py':'7a8bf056551a0157af9e785059b529ebb3b7f472e0446b2a23ec4595ecae37b6','IMPLEMENTATION.md':'b45147aa597ca0076a6c55e71f75bef8daad2835f2a900d0ba1a028df2f87a1e'}.items(): assert c2[n]==h,n
for n in ['host/Cargo.toml','host/Cargo.lock','program/Cargo.toml','program/Cargo.lock','verifier/Cargo.toml','verifier/src/lib.rs','spp.so','token.so']: assert c2[n]==b2[n],n
for n in ['circuit/Cargo.toml','circuit/Cargo.lock','circuit/rust-toolchain.toml','circuit/src/lib.rs','AUTHORIZATION.md']+[f'fixtures/{n}' for n in SEALED]: assert c2[n]==c1[n],n
q=json.loads((r/'evidence/gate-status.json').read_text());elf=c2['sbf/ghost_atomic_cpi_gate.so']
assert c2['verifier/verifying_key.solana.bin']==z['verifying_key_sha256']==q['verifying_key_sha256'] and q['verifying_key_setup']=='seeded','V46C2 verifying key'
assert (r/'evidence/program.sha256').read_text()==f'{elf}  sbf/ghost_atomic_cpi_gate.so\n' and q['program_sha256']==elf and q['program_source_sha256']==c2['program/src/lib.rs'],'V46C2 sealed program'
assert (r/'evidence/prior-paths.txt').read_text().splitlines()==[str(p),str(b),str(s),str(t),str(u)],'V46C2 prior paths'
assert q['release']=='BLOCKED' and q['suite_revision']=='V46C2' and q['program_authorization']=='PASSED_LOCAL_MOLLUSK_ONLY' and q['signed_ledger']=='NOT_EXECUTED' and q['signatures']=='NOT_VERIFIED_BY_MOLLUSK','V46C2 status'
assert (q['operations_settled'],q['refused'],q['refused_by_shielded_pool'],q['leaves'],q['root_history'],q['nullifier_records'],q['compute_unit_limit'])==(7,82,4,30,17,18,1400000) and 0<q['compute_units_max']<=1400000,'V46C2 status counts'
assert [(o['name'],o['version'],o['slot']) for o in q['operations']]==[(n,i+1,140+40*i) for i,n in enumerate(NAMES)] and q['pool_final']=={'version':7,'share_supply':0,'reserve_anchors':'zero'},'V46C2 operations'
assert 'GHOST V46C2 SNAPSHOT RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (r/'evidence/postcheck.txt').read_text(),'V46C2 checker verdict'
f=(r/'evidence/runtime.txt').read_text()
assert 'GHOST V46C2 LIFECYCLE SETTLED operations=7 refused=82 deposits=10 leaves=30 history=17 nullifier_records=18 pool_version=7 shares=0' in f and 'test result: ok. 1 passed; 0 failed' in f,'V46C2 runtime log'
# V46C3: the signed ledger lifecycle of revision 1 must have passed, from the delivered sources, with the V46C2 ELF.
need=set('''DO_NOT_DEPLOY.txt AUTHORIZATION.md IMPLEMENTATION.md LEDGER-RUN.md spp.so token.so driver.py check.py sbf/ghost_atomic_cpi_gate.so
host/Cargo.toml host/Cargo.lock host/tests/signed_lifecycle.rs circuit/Cargo.toml circuit/Cargo.lock circuit/rust-toolchain.toml circuit/src/lib.rs
genesis/rent-sysvar.bin genesis/keys.tsv reference/withdrawals.tsv reference/tree.final.bin ledger-state/tree.funded.bin ledger-state/tree.final.bin
ledger-state/programs/amm_program.elf ledger-state/programs/spp_program.elf ledger-state/programs/token_program.elf
evidence/prior-paths.txt evidence/prior-program.sha256 evidence/sources.sha256 evidence/gate-status.json evidence/ledger.json evidence/validator.json evidence/finalized.json
evidence/postcheck.txt evidence/prepare.txt evidence/funded.txt evidence/final.txt evidence/driver.txt evidence/snapshots/000-genesis.json evidence/snapshots/999-final.json'''.split())
need|={f'fixtures/{n}' for n in SEALED}|{n.replace('snapshots/','mollusk-v46c2/',1) for n in c2 if n.startswith('snapshots/')}|{f'ledger-state/tree.{i}-{n}.bin' for i,n in enumerate(NAMES)}
c3=manifest(g,'v46c3-results.sha256',need,False)
for n,h in {'host/tests/signed_lifecycle.rs':'56c26f66d9e381099ffe797775fdbd899b31148a5eec71e37ea4aef49cab5305','driver.py':'0abcb691eba968c4c514e2df97f5253705e23d69fcbc43f5eb6855b490011fa3',
            'check.py':'a31f5e199fb1de3e1ea952c668fdedc739ab9115e67b4fbc64f4cef19707a6b0','LEDGER-RUN.md':'97f47605a4ce654f2d83617de9db22380e62c668100fd214cf32b4f2b4400e06'}.items(): assert c3[n]==h,n
for n in ['AUTHORIZATION.md','IMPLEMENTATION.md','spp.so','token.so','sbf/ghost_atomic_cpi_gate.so','host/Cargo.toml','host/Cargo.lock','circuit/Cargo.toml','circuit/Cargo.lock','circuit/rust-toolchain.toml','circuit/src/lib.rs']+[f'fixtures/{n}' for n in SEALED]: assert c3[n]==c2[n],n
for n in c2:
    if n.startswith('snapshots/'): assert c3[n.replace('snapshots/','mollusk-v46c2/',1)]==c2[n],n
assert len([n for n in c3 if n.startswith('evidence/tx/')])==115 and len([n for n in c3 if n.startswith('evidence/snapshots/')])==232,'V46C3 evidence files'
assert c3['ledger-state/programs/amm_program.elf']==elf and c3['ledger-state/programs/spp_program.elf']==c3['spp.so'] and (g/'evidence/prior-program.sha256').read_text()==(r/'evidence/program.sha256').read_text(),'V46C3 ran the V46C2 program'
assert (g/'evidence/prior-paths.txt').read_text().splitlines()==[str(p),str(b),str(s),str(t),str(u),str(r)],'V46C3 prior paths'
k=json.loads((g/'evidence/gate-status.json').read_text())
assert k['release']=='BLOCKED' and k['suite_revision']=='V46C3' and k['signed_local_lifecycle']=='PASSED_LOCAL_SEEDED_KEY' and k['finalized'] is True and k['oracle_final_balances']=='MATCHED' and k['program_sha256']==elf,'V46C3 status'
assert (k['signed_transactions'],k['accepted'],k['refused_unchanged_except_fees'],k['rollbacks_after_full_execution'],k['refused_before_window'],k['refused_by_shielded_pool'],k['deposits'],k['wallet_withdrawals'],k['nullifier_records'],k['total_fees'])==(115,87,28,7,7,5,10,6,30,575000),'V46C3 status counts'
assert k['validator_version']['solana-core']=='4.3.2' and k['ticks_per_slot'] in (128,256,512,1024) and k['production_reserve_availability']=='OPEN','V46C3 ledger'
assert (k['final']['pool_version'],k['final']['share_supply'],k['final']['custody_lamports'],k['final']['custody_tokens'],k['final']['founder_tokens'],k['final']['trader_tokens'])==(7,0,0,0,14945484726,15054515274),'V46C3 final state'
assert 'GHOST V46C3 LEDGER RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (g/'evidence/postcheck.txt').read_text(),'V46C3 checker verdict'
f=(g/'evidence/driver.txt').read_text()
assert 'GHOST V46C3 FINALIZED LEDGER MATCHED transactions=115 fees=575000' in f and 'GHOST V46C3 CUSTODY EMPTY AFTER WITHDRAWALS founder_tokens=14945484726 trader_tokens=15054515274' in f,'V46C3 driver log'
# V46D1: revision 2 with the public opening must have passed under Mollusk, from the delivered sources. Its rule is
# superseded by CHECKPOINT.md; its evidence stays part of the chain.
need=set('''DO_NOT_DEPLOY.txt AUTHORIZATION.md AVAILABILITY.md spp.so token.so check.py sbf/ghost_atomic_cpi_gate.so program/Cargo.toml program/Cargo.lock program/src/lib.rs
verifier/Cargo.toml verifier/src/lib.rs verifier/verifying_key.solana.bin host/Cargo.toml host/Cargo.lock host/tests/amm_lifecycle.rs
circuit/Cargo.toml circuit/Cargo.lock circuit/rust-toolchain.toml circuit/src/lib.rs evidence/build-sbf.txt evidence/gate-status.json evidence/postcheck.txt
evidence/prior-paths.txt evidence/program.sha256 evidence/runtime.txt evidence/sources.sha256 snapshots/openings.tsv snapshots/refusals.tsv'''.split())
need|={f'fixtures/{n}' for n in SEALED}|{f'snapshots/{i}-{n}.{x}.bin' for i,n in enumerate(NAMES) for x in ('pool','position0','position1','tree')}
d1=manifest(v46d1,'v46d1-results.sha256',need,False)
for n,h in {'program/src/lib.rs':'add4792f4a9d0c55280298bf0ca509063ace4c7c2995d186469325bc07c497b0','host/tests/amm_lifecycle.rs':'cd0edaa3d5e91e250eec2c66b32f0ea40fc3988d028b64cf8206a07bf8890a17',
            'check.py':'f2c8aa6336b4015d744abbecbeac7d1f4c7566705018da71d1eed8aa380c70b8','AVAILABILITY.md':'97ab2f4491bb61a36192be082e2965f3e40aab984c1e67caa45d9a5d141e7946',
            'program/Cargo.toml':'e063c8f18dec7fdc0a569068c83314364066ab7159080edd916867eade727844','program/Cargo.lock':'7ff0cbe5dfbea0d2d76606ac5e15b54f9e6cf1a669fdba02e08e38aae5cac6ca'}.items(): assert d1[n]==h,n
for n in ['AUTHORIZATION.md','spp.so','token.so','verifier/Cargo.toml','verifier/src/lib.rs','verifier/verifying_key.solana.bin','host/Cargo.toml','host/Cargo.lock','circuit/Cargo.toml','circuit/Cargo.lock','circuit/rust-toolchain.toml','circuit/src/lib.rs']+[f'fixtures/{n}' for n in SEALED]: assert d1[n]==c2[n],n
assert d1['sbf/ghost_atomic_cpi_gate.so']!=elf and (v46d1/'evidence/program.sha256').read_text().split()[0]==d1['sbf/ghost_atomic_cpi_gate.so'],'V46D1 program'
assert (v46d1/'evidence/prior-paths.txt').read_text().splitlines()==[str(p),str(b),str(s),str(t),str(u),str(r),str(g)],'V46D1 prior paths'
k=json.loads((v46d1/'evidence/gate-status.json').read_text())
assert k['release']=='BLOCKED' and k['suite_revision']=='V46D1' and k['reserve_checkpoint']=='PASSED_LOCAL_MOLLUSK_ONLY' and k['program_sha256']==d1['sbf/ghost_atomic_cpi_gate.so'] and k['program_source_sha256']==d1['program/src/lib.rs'],'V46D1 status'
assert (k['operations_settled'],k['checkpoints_reopened'],k['refused'],k['refused_for_the_opening'],k['leaves'],k['nullifier_records'],k['checkpoint_account_bytes'])==(7,7,100,17,30,18,480) and k['signed_ledger_for_revision_2']=='NOT_EXECUTED','V46D1 status counts'
assert 'GHOST V46D1 SNAPSHOT RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (v46d1/'evidence/postcheck.txt').read_text(),'V46D1 checker verdict'
assert 'GHOST V46D1 LIFECYCLE SETTLED operations=7 refused=100 deposits=10 leaves=30 history=17 nullifier_records=18 pool_version=7 shares=0 checkpoints_reopened=7' in (v46d1/'evidence/runtime.txt').read_text(),'V46D1 runtime log'
# What this gate takes from V46C1: the sealed relation source it derives from, and the circuit tool that built it.
assert {'tools/xark','circuit/src/lib.rs','circuit/Cargo.toml','circuit/Cargo.lock','circuit/rust-toolchain.toml','host/Cargo.toml','host/Cargo.lock','spp.so','token.so'}<=set(c1),'V46C1 files this gate uses'
# V46D2: the private-checkpoint relation must have been proven from the delivered sources, with the sealed circuit
# tool, and its fixtures are the ones this gate settles.
need=set('''DO_NOT_DEPLOY.txt CHECKPOINT.md spp.so token.so check.py tools/xark host/Cargo.toml host/Cargo.lock host/tests/private_checkpoint.rs
circuit/Cargo.toml circuit/Cargo.lock circuit/rust-toolchain.toml circuit/src/lib.rs circuit/target/xark/ghost-amm-note-binding/circuit.xbc circuit/target/xark/ghost-amm-note-binding/vk.bin
fixtures/roles.bin fixtures/funded.tree.bin fixtures/funded-leaves.bin fixtures/operations.txt fixtures/economics.txt fixtures/negatives.txt fixtures/pool-keys.txt
evidence/prior-paths.txt evidence/sources.sha256 evidence/circuit.sha256 evidence/verifying-key.sha256 evidence/relation-source.txt evidence/gate-status.json
evidence/postcheck.txt evidence/relation.txt evidence/funded.txt evidence/setup.txt evidence/build-circuit.txt evidence/xark-version.txt'''.split())
for n in NAMES: need|={f'fixtures/{n}.{x}' for x in ('instruction.bin','spp.bin','root.bin','public.le','json')}|{f'export/{n}/{x}' for x in ('Cargo.toml','src/lib.rs','verifying_key.solana.bin','instruction_data.bin')}
d2=manifest(v46d2,'v46d2-results.sha256',need,False)
for n,h in {'circuit/src/lib.rs':'684a93af919aa9d257d379438fddd555388233417c7a6efd190bee62a7afd2fc','host/tests/private_checkpoint.rs':'e812cb3bfafa8fa500c514147dc287bb8ee41bfb1fef9c46e27f990e7816868c',
            'check.py':'7217a1c72dbf972ca9c69d1f81fb40da0ded7f8a8b7df479d0f19a1e2200c73c','CHECKPOINT.md':'828580368caa866bb7efb3496156eb659cdc20a20791b27a08c816572c7ab05b'}.items(): assert d2[n]==h,n
for n in ['tools/xark','circuit/Cargo.toml','circuit/Cargo.lock','circuit/rust-toolchain.toml','host/Cargo.toml','host/Cargo.lock','spp.so','token.so']: assert d2[n]==c1[n],n
assert (v46d2/'evidence/prior-paths.txt').read_text().splitlines()==[str(p),str(b),str(s),str(t),str(u),str(r),str(g),str(v46d1)],'V46D2 prior paths'
k=json.loads((v46d2/'evidence/gate-status.json').read_text())
assert k['release']=='BLOCKED' and k['suite_revision']=='V46D2' and k['private_checkpoint_relation']=='PASSED_LOCAL_SEEDED_KEY' and k['default_ring_spp_proofs']=='PROVEN_LOCAL_NOT_SETTLED','V46D2 status'
assert (k['public_fields'],k['application_proofs'],k['refused_witnesses'],k['refused_for_the_checkpoint'],k['checkpoints_decrypted_here'],k['hidden_values_found_in_the_clear'],k['spp_proofs'],k['funded_deposits'],k['pool_operations_settled'],k['application_instruction_bytes'])==(34,7,32,18,7,0,7,10,0,1344) and k['program_authorization']=='NOT_IMPLEMENTED','V46D2 status counts'
# The verifier crate xark exported for the V46D2 key: one key for all seven proofs, the crate source for 34 fields.
for n in NAMES:
    assert d2[f'export/{n}/Cargo.toml']=='4e12c40fc1e6bffe79c06c971cdfab5817042ebf3c1d41d13b1a6d8fdf4fdbf2' and d2[f'export/{n}/src/lib.rs']=='b4697b624903d34a373a860fc2bb0f25b7ef60502e9e6f24072bfbb3526a7ad0',f'{n}: exported verifier crate source'
    assert d2[f'export/{n}/verifying_key.solana.bin']==k['verifying_key_sha256'] and d2[f'export/{n}/instruction_data.bin']==d2[f'fixtures/{n}.instruction.bin'],f'{n}: exported key and proof'
assert d2['circuit/target/xark/ghost-amm-note-binding/vk.bin']!=c1['circuit/target/xark/ghost-amm-note-binding/vk.bin'] and k['verifying_key_sha256']!=d1['verifier/verifying_key.solana.bin'],'V46D2 has its own verifying key'
assert 'GHOST V46D2 FIXTURE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (v46d2/'evidence/postcheck.txt').read_text(),'V46D2 checker verdict'
assert 'GHOST V46D2 RELATION AND FIXTURES EXPORTED operations=7 refused=32 oracle=MATCHED funded_notes=10 checkpoints_reopened=7' in (v46d2/'evidence/relation.txt').read_text(),'V46D2 relation log'
f=(v46d2/'evidence/funded.txt').read_text()
assert 'GHOST V46D2 SHIELDED POOL PROOFS EXPORTED operations=7 deposits=10 funded_history=10' in f and 'GHOST V46D2 SCRATCH BOOTSTRAP VERIFIED BY SPP leaves=12 history=11 custody_unchanged=true' in f,'V46D2 funded log'
# V46D3: revision 3 must have been built from the delivered source with the program manifests of V46C2, and must
# have settled the seven sealed V46D2 operations under Mollusk. Its ELF, its fixtures and its snapshots are what
# this gate signs, replays and recovers; its manifest holds exactly these files.
need=set('''DO_NOT_DEPLOY.txt AUTHORIZATION.md CHECKPOINT.md REVISION-3.md spp.so token.so check.py sbf/ghost_atomic_cpi_gate.so program/Cargo.toml program/Cargo.lock program/src/lib.rs
verifier/Cargo.toml verifier/src/lib.rs verifier/verifying_key.solana.bin host/Cargo.toml host/Cargo.lock host/tests/amm_lifecycle.rs circuit/Cargo.toml circuit/Cargo.lock circuit/rust-toolchain.toml circuit/src/lib.rs
evidence/build-sbf.txt evidence/gate-status.json evidence/postcheck.txt evidence/prior-paths.txt evidence/program.sha256 evidence/runtime.txt evidence/sources.sha256
fixtures/roles.bin fixtures/funded.tree.bin fixtures/operations.txt fixtures/economics.txt fixtures/pool-keys.txt
snapshots/closed-positions.tsv snapshots/execute-accounts.tsv snapshots/lamports.tsv snapshots/operations.tsv snapshots/queue.txt snapshots/records.tsv snapshots/refusals.tsv snapshots/roles.tsv'''.split())
for i,n in enumerate(NAMES): need|={f'fixtures/{n}.{x}' for x in ('instruction.bin','spp.bin','root.bin','public.le')}|{f'snapshots/{i}-{n}.{x}.bin' for x in ('pool','position0','position1','tree')}
assert len(need)==97
d3=manifest(v46d3,'v46d3-results.sha256',need,True)
for n,h in {'program/src/lib.rs':'7784646aeacf8922be819c7321a3173f4d5e72da3a8fb6ce3df4a3056c418e55','host/tests/amm_lifecycle.rs':'aec7bbf4a8e28116ebb1e4d69b0b2b3a0b55c36b9328b705c0b5c08c8a2a86bc',
            'check.py':'09cc71cd9e57dbd0765e09a16fd53e0193e46f080637a578107059fc65b7bb10','REVISION-3.md':'af348c16c4e2f40ed462977f50e2e491dabf6376e0f7d2f76d62a843328dcab5',
            'verifier/Cargo.toml':'4e12c40fc1e6bffe79c06c971cdfab5817042ebf3c1d41d13b1a6d8fdf4fdbf2','verifier/src/lib.rs':'b4697b624903d34a373a860fc2bb0f25b7ef60502e9e6f24072bfbb3526a7ad0'}.items(): assert d3[n]==h,n
for n in ['AUTHORIZATION.md','program/Cargo.toml','program/Cargo.lock']: assert d3[n]==c2[n],n
for n in ['CHECKPOINT.md','spp.so','token.so','host/Cargo.toml','host/Cargo.lock','circuit/Cargo.toml','circuit/Cargo.lock','circuit/rust-toolchain.toml','circuit/src/lib.rs']+[f'fixtures/{x}' for x in 'roles.bin funded.tree.bin operations.txt economics.txt pool-keys.txt'.split()]+[f'fixtures/{n}.{x}' for n in NAMES for x in ('instruction.bin','spp.bin','root.bin','public.le')]: assert d3[n]==d2[n],n
assert (v46d3/'evidence/prior-paths.txt').read_text().splitlines()==[str(p),str(b),str(s),str(t),str(u),str(r),str(g),str(v46d1),str(v46d2)],'V46D3 prior paths'
q3=json.loads((v46d3/'evidence/gate-status.json').read_text());elf3=d3['sbf/ghost_atomic_cpi_gate.so']
assert q3['release']=='BLOCKED' and q3['suite_revision']=='V46D3' and q3['private_checkpoint_program']=='PASSED_LOCAL_MOLLUSK_ONLY' and q3['program_sha256']==elf3 and q3['program_source_sha256']==d3['program/src/lib.rs'],'V46D3 status'
assert q3['verifying_key_sha256']==d3['verifier/verifying_key.solana.bin']==k['verifying_key_sha256'] and q3['verifying_key_setup']=='seeded','V46D3 verifies with the key V46D2 exported'
assert (q3['operations_settled'],q3['checkpoints_decrypted_here'],q3['refused'],q3['refused_for_the_key_commitment'],q3['refused_at_the_proof_for_the_checkpoint'],q3['refused_by_shielded_pool'],q3['hidden_values_found_in_the_clear'],q3['program_log_forms'],q3['program_log_lines_outside_those_forms'],q3['leaves'],q3['root_history'],q3['nullifier_records'],q3['pool_account_bytes'])==(7,7,97,3,10,4,0,5,0,30,17,18,640),'V46D3 status counts'
assert q3['signed_ledger_for_revision_3']=='NOT_EXECUTED' and q3['key_holder_recovery_on_a_ledger']=='NOT_EXECUTED' and [(o['name'],o['version'],o['leaves'],o['history']) for o in q3['operations']]==[(n,i+1,x,11+i) for i,(n,x) in enumerate(zip(NAMES,(12,14,18,21,24,28,30)))],'V46D3 operations'
assert (v46d3/'evidence/program.sha256').read_text()==f'{elf3}  sbf/ghost_atomic_cpi_gate.so\n' and elf3 not in (b2['sbf/ghost_atomic_cpi_gate.so'],elf,d1['sbf/ghost_atomic_cpi_gate.so']),'V46D3 sealed program: revision 3, not an earlier ELF'
assert 'GHOST V46D3 SNAPSHOT RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (v46d3/'evidence/postcheck.txt').read_text(),'V46D3 checker verdict'
assert 'GHOST V46D3 LIFECYCLE SETTLED operations=7 refused=97 deposits=10 leaves=30 history=17 nullifier_records=18 pool_version=7 shares=0 checkpoints_reopened=7' in (v46d3/'evidence/runtime.txt').read_text(),'V46D3 runtime log'
# V46D4: revision 3 ran as signed transactions on a local ledger, and a separate tool recovered the pool from that
# ledger after every operation, for several holders and under 62 faults per state. Its driver, recovery tool and
# checker must be the delivered ones: this gate's recovery tool is that tool with two changes, and this gate's
# driver and checker are derived from them. What it signed and replayed is what V46D3 sealed.
need=set('''DO_NOT_DEPLOY.txt AUTHORIZATION.md CHECKPOINT.md REVISION-3.md RECOVERY.md spp.so token.so driver.py recover.py check.py sbf/ghost_atomic_cpi_gate.so
host/Cargo.toml host/Cargo.lock host/tests/signed_lifecycle.rs circuit/Cargo.toml circuit/Cargo.lock circuit/rust-toolchain.toml circuit/src/lib.rs
evidence/driver-state.json evidence/driver.txt evidence/final.txt evidence/finalized.json evidence/funded.txt evidence/gate-status.json evidence/ledger.json evidence/postcheck.txt evidence/prepare.txt
evidence/prior-paths.txt evidence/prior-program.sha256 evidence/sources.sha256 evidence/validator-version.txt evidence/validator.json evidence/validator.stdout.txt
evidence/injected/3-buy.follower-2.journal.txt evidence/injected/5-founder_exit.newcomer.key evidence/injected/6-trader_exit.follower-2.journal.txt
genesis/keys.tsv genesis/rent-sysvar.bin genesis/rent.tsv reference/deposits.tsv reference/tree.final.bin ledger-state/tree.funded.bin ledger-state/tree.final.bin
ledger-state/programs/amm_program.elf ledger-state/programs/spp_program.elf ledger-state/programs/token_program.elf
recovery/holders/away/key recovery/holders/follower-2/key recovery/holders/follower-2/journal.txt recovery/holders/newcomer/key recovery/holders/newcomer/journal.txt
recovery/previous-pool-account.bin recovery/previous-tree-account.bin'''.split())
for i,n in enumerate(NAMES):
    need|={f'evidence/recovery-{i}-{n}.txt',f'evidence/recovery-{i}-{n}.stderr.txt',f'ledger-state/pool.{i}-{n}.bin',f'ledger-state/tree.{i}-{n}.bin'}|{f'recovery/{i}-{n}/{x}' for x in ('history.json','pool-account.bin','recovered.json','recovered.txt','report.json','tree-account.bin')}
need|={x for x in d3 if x.startswith('fixtures/')}|{'mollusk-v46d3/'+x[len('snapshots/'):] for x in d3 if x.startswith('snapshots/')}
assert len(need)==53+7*10+33+36
d4=manifest(v46d4,'v46d4-results.sha256',need,False)
rest=sorted(set(d4)-need-{'evidence/ledger-genesis.sha256'});count=lambda prefix,pattern:sum(1 for x in rest if x.startswith(prefix) and re.fullmatch(pattern,x[len(prefix):]))
assert (count('evidence/tx/',r'\d{3}-[a-z0-9_-]+\.json'),count('evidence/snapshots/',r'\d{3}-[a-z0-9_-]+\.(before|after)\.json|000-genesis\.json|999-final\.json'),count('recovery/transactions/',r'[1-9A-HJ-NP-Za-km-z]{64,88}\.json'),
        count('genesis/ix/',r'(deposit-\d|direct-actor|direct-unsigned)\.(data|metas|program)'),count('genesis/accounts/',r'[a-z_]+\.bin|accounts\.tsv'),count('genesis/validator-accounts/',r'[a-z_]+\.json'),len(rest))==(117,236,17,36,10,9,425),'V46D4 evidence files'
for n,h in {'host/tests/signed_lifecycle.rs':'cbac966bc5b25555622919bfc7c009026730bb2936f3bcc0840487109fb74e9d','driver.py':'2279b7e2cd71e34523dbdacc4f41ff3ca78a9641d7e42ded40a07f5693dd8520','recover.py':'5f917188cae40fd0d686cf278f65fb0f83bd24674da809ccbc4ad8c08ccb88fb','check.py':'dd30b5fa6101705d3e19c3a38c9a2e3227064a479a511d6edaec2ba63a9056de','RECOVERY.md':'6385fd64f38b0c8fa38f74eeb3bb42cc6d114937d75fb0156427bea0c9ab2c63'}.items(): assert d4[n]==h,n
for n in ['AUTHORIZATION.md','CHECKPOINT.md','REVISION-3.md','spp.so','token.so','sbf/ghost_atomic_cpi_gate.so','host/Cargo.toml','host/Cargo.lock','circuit/Cargo.toml','circuit/Cargo.lock','circuit/rust-toolchain.toml','circuit/src/lib.rs']+[x for x in d3 if x.startswith('fixtures/')]: assert d4[n]==d3[n],n
for x in d3:
    if x.startswith('snapshots/'): assert d4['mollusk-v46d3/'+x[len('snapshots/'):]]==d3[x],x
assert (v46d4/'evidence/prior-paths.txt').read_text().splitlines()==[str(p),str(b),str(s),str(t),str(u),str(r),str(g),str(v46d1),str(v46d2),str(v46d3)],'V46D4 prior paths'
q4=json.loads((v46d4/'evidence/gate-status.json').read_text())
assert q4['release']=='BLOCKED' and q4['suite_revision']=='V46D4' and q4['signed_local_lifecycle']=='PASSED_LOCAL_SEEDED_KEY' and q4['recovery_from_the_ledger']=='PASSED_LOCAL_SEALED_PROOFS' and q4['program_sha256']==elf3 and q4['finalized'] is True and q4['ticks_per_slot'] in (128,256,512,1024),'V46D4 status'
assert (q4['signed_transactions'],q4['accepted'],q4['refused_unchanged_except_fees'],q4['rollbacks_after_full_execution'],q4['refused_before_window'],q4['refused_by_shielded_pool'],q4['deposits'],q4['nullifier_records'],q4['checkpoints_decrypted_here'],
        q4['recovered_before_the_next_operation_executed'],q4['reserve_notes_recovered'],q4['merkle_paths_climbed_here'],q4['recovery_faults_rehearsed_per_state'],q4['recovery_faults_refused_in_all'],q4['recovery_faults_with_the_same_result_in_all'],
        q4['recovery_faults_not_applicable_in_all'],q4['holder_recoveries'],q4['holders_lost'],q4['journals_damaged_or_lost'],q4['keys_handed_over'],q4['hidden_values_found_in_the_clear'],q4['total_fees'])==(117,90,27,7,7,4,10,18,7,6,12,12,62,261,167,6,18,1,3,1,0,585000),'V46D4 status counts'
assert [(o['name'],o['version']) for o in q4['states_recovered_by_the_tool']]==[(n,i+1) for i,n in enumerate(NAMES)] and q4['independent_audit']=='NOT_PERFORMED' and q4['production_ceremony']=='NOT_PERFORMED','V46D4 states'
assert (v46d4/'evidence/prior-program.sha256').read_text()==f'{elf3}  sbf/ghost_atomic_cpi_gate.so\n','V46D4 ran the sealed revision 3 ELF'
assert 'GHOST V46D4 LEDGER RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (v46d4/'evidence/postcheck.txt').read_text(),'V46D4 checker verdict'
log4=(v46d4/'evidence/driver.txt').read_text()
assert 'GHOST V46D4 SIGNED LIFECYCLE COMPLETE operations=7 pool_version=7 shares=0 transactions=117' in log4 and 'GHOST V46D4 FINALIZED LEDGER MATCHED transactions=117 fees=585000' in log4 and 'GHOST V46D4 RECOVERY READS MATCHED THE DRIVER states=7 accounts=14' in log4,'V46D4 driver log'
assert 'GHOST V46D4 RECOVERY OUTPUT MATCHED THE SDK states=7 reserve_notes=12 merkle_paths=12' in (v46d4/'evidence/final.txt').read_text(),'V46D4 recovery output checked with the SDK'
# V46D5: revision 3 ran as signed transactions on a local ledger with every proof made during the run, from what a
# separate tool had rebuilt from the ledger. Its test, driver, recovery tool, checker and prove command must be the
# delivered ones: this gate's are derived from them. What it ran and compiled is what V46D3 and V46D2 sealed.
NAMES5=NAMES+['remove_missed','trader_exit_early']
proof_files=lambda n:{f'evidence/live-{n}.txt'}|{f'live/{n}.{x}' for x in ('request','json','public.le','spp.bin','inputs.tsv','outputs.tsv','instruction.bin')}|{f'live/proofs/{n}/{x}' for x in ('proof.bin','public_inputs.bin')}|{f'live/export/{n}/{x}' for x in ('Cargo.toml','README.md','instruction_data.bin','proof.solana.bin','public_inputs.solana.bin','src/lib.rs','verifying_key.solana.bin')}
need=set('''DO_NOT_DEPLOY.txt AUTHORIZATION.md CHECKPOINT.md REVISION-3.md LIVE.md spp.so token.so tools/xark reference-verifying-key.solana.bin driver.py recover.py check.py prove.sh sbf/ghost_atomic_cpi_gate.so
host/Cargo.toml host/Cargo.lock host/tests/live_lifecycle.rs circuit/Cargo.toml circuit/Cargo.lock circuit/rust-toolchain.toml circuit/src/lib.rs
circuit/target/xark/ghost-amm-note-binding/circuit.xbc circuit/target/xark/ghost-amm-note-binding/vk.bin
evidence/build-circuit.txt evidence/build-test.txt evidence/circuit.sha256 evidence/driver-state.json evidence/driver.txt evidence/final.txt evidence/finalized.json evidence/funded.txt evidence/gate-status.json evidence/ledger.json
evidence/postcheck.txt evidence/prepare.txt evidence/prior-paths.txt evidence/prior-program.sha256 evidence/setup.txt evidence/sources.sha256 evidence/validator-version.txt evidence/validator.json evidence/validator.stdout.txt evidence/xark-version.txt
evidence/recovery-funded.txt evidence/recovery-funded.stderr.txt genesis/keys.tsv genesis/rent-sysvar.bin genesis/rent.tsv reference/deposits.tsv reference/stranger.tsv ledger-state/tree.funded.bin ledger-state/tree.final.bin
ledger-state/programs/amm_program.elf ledger-state/programs/spp_program.elf ledger-state/programs/token_program.elf live/executed.tsv
recovery/holders/away/key recovery/previous-pool-account.bin recovery/previous-tree-account.bin recovery/funded/history.json recovery/funded/report.json recovery/funded/tree-account.bin recovery/funded/tree.txt'''.split())
for i,n in enumerate(NAMES):
    need|={f'evidence/recovery-{i}-{n}.txt',f'evidence/recovery-{i}-{n}.stderr.txt',f'ledger-state/pool.{i}-{n}.bin',f'ledger-state/tree.{i}-{n}.bin'}|{f'recovery/{i}-{n}/{x}' for x in ('history.json','pool-account.bin','recovered.json','recovered.txt','report.json','tree-account.bin')}
for n in NAMES5: need|=proof_files(n)
need|={x for x in d3 if x.startswith('fixtures/')}|{'mollusk-v46d3/'+x[len('snapshots/'):] for x in d3 if x.startswith('snapshots/')}
assert len(need)==63+7*10+9*17+33+36
d5=manifest(v46d5,'v46d5-results.sha256',need,False)
rest=set(d5)-need-{'evidence/ledger-genesis.sha256'}
# A proof that was not ready in time for its window was made again under <name>_again<k>: seventeen more files each.
retried=sorted(m.group(1) for x in rest for m in [re.fullmatch(r'evidence/live-((?:'+'|'.join(NAMES5)+r')_again[12])\.txt',x)] if m)
for n in retried: assert proof_files(n)<=rest,n;rest-=proof_files(n)
rest=sorted(rest);count=lambda prefix,pattern:sum(1 for x in rest if x.startswith(prefix) and re.fullmatch(pattern,x[len(prefix):]))
assert (count('evidence/tx/',r'\d{3}-[a-z0-9_-]+\.json'),count('evidence/snapshots/',r'\d{3}-[a-z0-9_-]+\.(before|after)\.json|000-genesis\.json|999-final\.json'),count('recovery/transactions/',r'[1-9A-HJ-NP-Za-km-z]{64,88}\.json'),
        count('genesis/ix/',r'(stranger-)?deposit-\d\.(data|metas|program)'),count('genesis/accounts/',r'[a-z_]+\.bin|accounts\.tsv'),count('genesis/validator-accounts/',r'[a-z_]+\.json'),len(rest))==(89,180,22,45,11,10,357),'V46D5 evidence files'
for n,h in {'host/tests/live_lifecycle.rs':'ea40f236ca134328f06461f5a0caaabc2fc96a842606892dcca775f111fe61ac','driver.py':'9e4c2134fa5f6b5ca4b271966ad548bc080a380a2f8ff0eb8efa507ad11e2943','recover.py':'50e08735ed7b54589a652f8f03d2d764aea6f19a7dc8bdb5137916e7494774ef','check.py':'bae7fd77f89ff33a019e54ff178dfc1d53e1a3b080a4c8b55b0f36564faa38f4','prove.sh':'0ebe3f723e8d8acc1840ddd4c2143a72a9d35a0a98dac813305b5391a5df8e2b','LIVE.md':'31083a853c326e3ba7d1215d786b24f4e07719deb7307117f95f8c1a04b6b92c'}.items(): assert d5[n]==h,n
for n in ['AUTHORIZATION.md','CHECKPOINT.md','REVISION-3.md','spp.so','token.so','sbf/ghost_atomic_cpi_gate.so','host/Cargo.toml','host/Cargo.lock','circuit/Cargo.toml','circuit/Cargo.lock','circuit/rust-toolchain.toml','circuit/src/lib.rs']+[x for x in d3 if x.startswith('fixtures/')]: assert d5[n]==d3[n]==d4[n],n
for x in d3:
    if x.startswith('snapshots/'): assert d5['mollusk-v46d3/'+x[len('snapshots/'):]]==d3[x],x
for n in ['tools/xark','circuit/target/xark/ghost-amm-note-binding/circuit.xbc','circuit/target/xark/ghost-amm-note-binding/vk.bin']: assert d5[n]==d2[n],n
assert d5['reference-verifying-key.solana.bin']==d2['export/bootstrap/verifying_key.solana.bin'],'V46D5 proved under the verifying key V46D2 sealed'
for n in NAMES5+retried: assert d5[f'live/export/{n}/verifying_key.solana.bin']==d5['reference-verifying-key.solana.bin'],n
assert (v46d5/'evidence/prior-paths.txt').read_text().splitlines()==[str(p),str(b),str(s),str(t),str(u),str(r),str(g),str(v46d1),str(v46d2),str(v46d3),str(v46d4)],'V46D5 prior paths'
q5=json.loads((v46d5/'evidence/gate-status.json').read_text())
assert q5['release']=='BLOCKED' and q5['suite_revision']=='V46D5' and q5['live_lifecycle']=='PASSED_LOCAL_SEEDED_KEY' and q5['proofs_from_recovered_data']=='PASSED_LOCAL' and q5['program_sha256']==elf3 and q5['finalized'] is True and q5['ticks_per_slot'] in (128,256,512,1024),'V46D5 status'
assert (q5['signed_transactions'],q5['accepted'],q5['refused_unchanged_except_fees'],q5['rollbacks_after_full_execution'],q5['refused_before_window'],q5['refused_after_window'],q5['refused_for_a_stale_state'],q5['refused_by_shielded_pool'],q5['deposits'],
        q5['wallet_withdrawals'],q5['nullifier_records'],q5['proofs_settled'],q5['proofs_whose_window_passed'],q5['proofs_gone_stale'],q5['checkpoints_decrypted_here'],q5['recovered_before_the_next_proof_was_made'],q5['reserve_notes_recovered'],
        q5['merkle_paths_climbed_here'],q5['recovery_faults_rehearsed_per_state'],q5['recovery_faults_refused_in_all'],q5['recovery_faults_with_the_same_result_in_all'],q5['recovery_faults_not_applicable_in_all'],q5['hidden_values_found_in_the_clear'],
        q5['total_fees'])==(89,71,18,8,8,1,1,0,10,0,18,7,1,1,8,6,12,12,62,263,167,4,0,445000),'V46D5 status counts'
assert q5['proofs_made']==9+len(retried)==9+q5['proofs_ready_too_late_and_made_again'] and sorted(x['name'] for x in q5['proofs'])==sorted(NAMES5+retried),'V46D5 proofs'
assert [(o['name'],o['version']) for o in q5['states_recovered_by_the_tool']]==[(n,i+1) for i,n in enumerate(NAMES)] and q5['independent_audit']=='NOT_PERFORMED' and q5['production_ceremony']=='NOT_PERFORMED','V46D5 states'
assert (v46d5/'evidence/prior-program.sha256').read_text()==f'{elf3}  sbf/ghost_atomic_cpi_gate.so\n','V46D5 ran the sealed revision 3 ELF'
assert 'GHOST V46D5 LIVE LEDGER RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (v46d5/'evidence/postcheck.txt').read_text(),'V46D5 checker verdict'
log5=(v46d5/'evidence/driver.txt').read_text()
assert f'GHOST V46D5 LIVE LIFECYCLE COMPLETE operations=7 pool_version=7 shares=0 proofs_made={9+len(retried)} settled=7 window_passed=1 stale=1 ready_too_late={len(retried)} third_wallet_deposits=5 transactions=89' in log5 and 'GHOST V46D5 FINALIZED LEDGER MATCHED transactions=89 fees=445000' in log5 and 'GHOST V46D5 RECOVERY READS MATCHED THE DRIVER states=7 accounts=14 tree_reads=1' in log5,'V46D5 driver log'
assert 'GHOST V46D5 RECOVERY OUTPUT MATCHED THE SDK states=7 reserve_notes=12 merkle_paths=12 foreign_leaves=5' in (v46d5/'evidence/final.txt').read_text(),'V46D5 recovery output checked with the SDK'
assert 'GHOST V46D5 ROOT HISTORY MEASURED entries=500 one_entry_per_written_slot=true accepted_after_newer_entries=499 refused_after_newer_entries=500 refusal=7008' in (v46d5/'evidence/prepare.txt').read_text(),'V46D5 root history'
# V46E1: revision 3 on a local ledger with every proof made during the run, the wallets funding themselves and taking
# notes out at the end. Its test, driver, recovery tool, checker and prove command must be the delivered ones. What
# it ran and compiled is what V46D3 and V46D2 sealed. This gate takes from it the circuit tool and the build
# manifests of the host test and of the relation.
MOVES='fund_bootstrap_base fund_bootstrap_sol fund_add_base fund_add_sol fund_buy fund_sell withdraw_founder_base withdraw_founder_sol withdraw_trader_base withdraw_trader_sol'.split()
READS='start funded 0-bootstrap-funded 2-remove-funded 3-buy-funded end'.split()
need=set('''DO_NOT_DEPLOY.txt AUTHORIZATION.md CHECKPOINT.md REVISION-3.md FUNDING.md spp.so token.so tools/xark reference-verifying-key.solana.bin driver.py recover.py check.py prove.sh sbf/ghost_atomic_cpi_gate.so
host/Cargo.toml host/Cargo.lock host/tests/private_funding.rs circuit/Cargo.toml circuit/Cargo.lock circuit/rust-toolchain.toml circuit/src/lib.rs
circuit/target/xark/ghost-amm-note-binding/circuit.xbc circuit/target/xark/ghost-amm-note-binding/vk.bin
evidence/build-circuit.txt evidence/build-test.txt evidence/circuit.sha256 evidence/driver-state.json evidence/driver.txt evidence/final.txt evidence/finalized.json evidence/funded.txt evidence/gate-status.json evidence/ledger.json
evidence/postcheck.txt evidence/prepare.txt evidence/prior-paths.txt evidence/prior-program.sha256 evidence/setup.txt evidence/sources.sha256 evidence/validator-version.txt evidence/validator.json evidence/validator.stdout.txt evidence/xark-version.txt
genesis/keys.tsv genesis/rent-sysvar.bin genesis/rent.tsv reference/deposits.tsv reference/funded.tree.bin reference/moves.tsv reference/notes.tsv reference/plan.tsv reference/stranger.tsv reference/wallets.tsv
ledger-state/tree.funded.bin ledger-state/tree.final.bin ledger-state/programs/amm_program.elf ledger-state/programs/spp_program.elf ledger-state/programs/token_program.elf live/executed.tsv
recovery/holders/away/key recovery/previous-pool-account.bin recovery/previous-tree-account.bin'''.split())
for i,n in enumerate(NAMES):
    need|={f'evidence/recovery-{i}-{n}.txt',f'evidence/recovery-{i}-{n}.stderr.txt',f'ledger-state/pool.{i}-{n}.bin',f'ledger-state/tree.{i}-{n}.bin'}|{f'recovery/{i}-{n}/{x}' for x in ('history.json','pool-account.bin','recovered.json','recovered.txt','report.json','tree-account.bin')}
for n in READS: need|={f'evidence/recovery-{n}.txt',f'evidence/recovery-{n}.stderr.txt'}|{f'recovery/{n}/{x}' for x in ('history.json','report.json','tree-account.bin','tree.txt')}
for n in NAMES5: need|=proof_files(n)
for n in MOVES: need|={f'evidence/move-{n}.txt'}|{f'live/{n}.{x}' for x in ('request','data','metas','program','spp.bin','inputs.tsv','outputs.tsv')}
need|={x for x in d3 if x.startswith('fixtures/')}|{'mollusk-v46d3/'+x[len('snapshots/'):] for x in d3 if x.startswith('snapshots/')}
assert len(need)==62+7*10+6*6+9*17+10*8+33+36
e1=manifest(v46e1,'v46e1-results.sha256',need,False)
rest=set(e1)-need-{'evidence/ledger-genesis.sha256'}
# A proof that was not ready in time for its window was made again under <name>_again<k>: seventeen more files each.
retried=sorted(m.group(1) for x in rest for m in [re.fullmatch(r'evidence/live-((?:'+'|'.join(NAMES5)+r')_again[12])\.txt',x)] if m)
for n in retried: assert proof_files(n)<=rest,n;rest-=proof_files(n)
rest=sorted(rest);count=lambda prefix,pattern:sum(1 for x in rest if x.startswith(prefix) and re.fullmatch(pattern,x[len(prefix):]))
assert (count('evidence/tx/',r'\d{3}-[a-z0-9_-]+\.json'),count('evidence/snapshots/',r'\d{3}-[a-z0-9_-]+\.(before|after)\.json|000-genesis\.json|999-final\.json'),count('recovery/transactions/',r'[1-9A-HJ-NP-Za-km-z]{64,88}\.json'),
        count('genesis/ix/',r'(stranger-)?deposit-\d\.(data|metas|program)'),count('genesis/accounts/',r'[a-z_]+\.bin|accounts\.tsv'),count('genesis/validator-accounts/',r'[a-z_]+\.json'),len(rest))==(93,188,26,27,11,10,355),'V46E1 evidence files'
for n,h in {'host/tests/private_funding.rs':'09d6b83795b1599dc98ddc5b5139a1ae0123782d6355004dde3f3bcc6225f7b5','driver.py':'f55f7e5bdfc0b96d07a091530de1e54740be06127e5058f2c5a9205cda4d4a22','recover.py':'7288dc35d6a498e4354815502321a635e66140331d5bd177836c49f812e207b9','check.py':'39a8b9ab3b1d83362305fe73143d5af150c8a0500d3c6d5bdbb30c49e7505d23','prove.sh':'491edcd9312da56d5f822448d124971ec840fec9fc27b64e9168e3cfd59a6b12','FUNDING.md':'707ae31d926cd06e4c96fcb9e5009e65ce1ce5a9e72620f9f54ca44993940550'}.items(): assert e1[n]==h,n
for n in ['AUTHORIZATION.md','CHECKPOINT.md','REVISION-3.md','spp.so','token.so','sbf/ghost_atomic_cpi_gate.so','host/Cargo.toml','host/Cargo.lock','circuit/Cargo.toml','circuit/Cargo.lock','circuit/rust-toolchain.toml','circuit/src/lib.rs']+[x for x in d3 if x.startswith('fixtures/')]: assert e1[n]==d3[n]==d5[n],n
for x in d3:
    if x.startswith('snapshots/'): assert e1['mollusk-v46d3/'+x[len('snapshots/'):]]==d3[x],x
for n in ['tools/xark','circuit/target/xark/ghost-amm-note-binding/circuit.xbc','circuit/target/xark/ghost-amm-note-binding/vk.bin']: assert e1[n]==d2[n],n
assert e1['reference-verifying-key.solana.bin']==d2['export/bootstrap/verifying_key.solana.bin'],'V46E1 proved under the verifying key V46D2 sealed'
for n in NAMES5+retried: assert e1[f'live/export/{n}/verifying_key.solana.bin']==e1['reference-verifying-key.solana.bin'],n
assert (v46e1/'evidence/prior-paths.txt').read_text().splitlines()==[str(p),str(b),str(s),str(t),str(u),str(r),str(g),str(v46d1),str(v46d2),str(v46d3),str(v46d4),str(v46d5)],'V46E1 prior paths'
qe=json.loads((v46e1/'evidence/gate-status.json').read_text())
assert qe['release']=='BLOCKED' and qe['suite_revision']=='V46E1' and qe['live_lifecycle']=='PASSED_LOCAL_SEEDED_KEY' and qe['proofs_from_recovered_data']=='PASSED_LOCAL' and qe['private_funding_and_withdrawals']=='PASSED_LOCAL' and qe['program_sha256']==elf3 and qe['finalized'] is True and qe['ticks_per_slot'] in (128,256,512,1024),'V46E1 status'
assert (qe['signed_transactions'],qe['accepted'],qe['refused_unchanged_except_fees'],qe['rollbacks_after_full_execution'],qe['refused_before_window'],qe['refused_after_window'],qe['refused_for_a_stale_state'],qe['refused_by_shielded_pool'],qe['deposits'],
        len(qe['wallet_transactions']),qe['wallet_transactions_that_fund_an_operation'],qe['wallet_withdrawals'],qe['nullifier_records'],qe['proofs_settled'],qe['proofs_whose_window_passed'],qe['proofs_gone_stale'],qe['checkpoints_decrypted_here'],
        qe['recovered_before_the_next_proof_was_made'],qe['reserve_notes_recovered'],qe['merkle_paths_climbed_here'],qe['hidden_values_found_in_the_clear'],len(qe['amounts_of_operations_readable_from_deposits_or_withdrawals']),qe['leaves_opened_here']['leaves'],
        qe['total_fees'])==(93,75,18,8,8,1,1,0,4,10,6,4,36,7,1,1,8,6,12,12,0,0,43,465000),'V46E1 status counts'
assert qe['proofs_made']==9+len(retried)==9+qe['proofs_ready_too_late_and_made_again'] and qe['shielded_pool_proofs_made_in_all']==19+len(retried) and sorted(x['name'] for x in qe['proofs'])==sorted(NAMES5+retried),'V46E1 proofs'
assert [x['name'] for x in qe['wallet_transactions']]==MOVES and [(o['name'],o['version']) for o in qe['states_recovered_by_the_tool']]==[(n,i+1) for i,n in enumerate(NAMES)] and qe['independent_audit']=='NOT_PERFORMED' and qe['production_ceremony']=='NOT_PERFORMED','V46E1 states'
assert (v46e1/'evidence/prior-program.sha256').read_text()==f'{elf3}  sbf/ghost_atomic_cpi_gate.so\n','V46E1 ran the sealed revision 3 ELF'
assert 'GHOST V46E1 LEDGER AND NOTE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (v46e1/'evidence/postcheck.txt').read_text(),'V46E1 checker verdict'
loge=(v46e1/'evidence/driver.txt').read_text()
assert f'GHOST V46E1 LIVE LIFECYCLE COMPLETE operations=7 pool_version=7 shares=0 proofs_made={9+len(retried)} settled=7 window_passed=1 stale=1 ready_too_late={len(retried)} third_wallet_deposits=5 wallet_transactions=10 transactions=93' in loge,'V46E1 driver log'
final=(v46e1/'evidence/final.txt').read_text()
assert 'GHOST V46E1 RECOVERY OUTPUT MATCHED THE SDK states=7 reserve_notes=12 merkle_paths=12 foreign_leaves=5' in final and 'GHOST V46E1 EVERY LEAF OPENED WITH THE SDK leaves=43 planned=38 third_wallet=5 unspent_planned=2 withdrawn_lamports=39111805269 withdrawn_base=29945484726' in final,'V46E1 recovery output and leaves checked with the SDK'
# V47A FIX1: the launch-profile relation, proven from the delivered sources with the sealed circuit tool. This gate
# takes nothing from it directly: V49A took its circuit tool, its build manifests and the numbers of its sixteen
# transitions, and is held against them below. Its candidate holds exactly the files that gate writes: no more, no
# fewer.
OPS47=['t300_open','t300_buy_a','t300_buy_b','t300_sell_a','t300_claim_creator','t300_buy_to_graduation','t300_pool_buy','t300_pool_sell','t300_claim_platform','t300_claim_creator_again','t200_open','t200_buy','t200_sell_all','t400_open','t400_buy','t400_sell_all']
RECORDS47=['launchpad/ops/records/mainnet-tier-200-9mfMTByQxFvbe3iTU3Gvq91MH9w6jL3cZnQewQXJsePr.json','launchpad/ops/records/mainnet-tier-300-ZpDzCGdYiW9U3u5gjKLMQgSfDEBKgEJ4q3Xz4m2o2AC.json','launchpad/ops/records/mainnet-tier-400-Df1MFrFj9HB8sNPUyDJFL869t2QDuuTCP2ymimyCWTP8.json']
limits=(v47a/'fixtures/limits.txt').read_text().split();refused=[l.split(' ')[0] for l in (v47a/'fixtures/negatives.txt').read_text().splitlines()]
assert len(limits)==len(set(limits))==8 and len(refused)==len(set(refused))==151 and all(re.fullmatch(r'[a-z0-9_]+',n) for n in limits+refused),'V47A FIX1 limits and refused witnesses'
need=set('''DO_NOT_DEPLOY.txt LAUNCH.md check.py tools/xark reference/meteora-reference.cjs host/Cargo.toml host/Cargo.lock host/tests/launch_profile.rs
circuit/Cargo.toml circuit/Cargo.lock circuit/rust-toolchain.toml circuit/src/lib.rs circuit/target/xark/ghost-amm-note-binding/circuit.xbc circuit/target/xark/ghost-amm-note-binding/vk.bin
evidence/build-circuit.txt evidence/circuit.sha256 evidence/gate-status.json evidence/inspect.txt evidence/postcheck.txt evidence/prior-paths.txt evidence/relation.txt evidence/setup.txt evidence/sources.sha256
evidence/verifying-key.sha256 evidence/xark-version.txt fixtures/operations.txt fixtures/economics.txt fixtures/roles.bin fixtures/creation-leaves.bin fixtures/limits.txt fixtures/negatives.txt fixtures/pool-keys.txt'''.split())|set(RECORDS47)
for n in OPS47: need|={f'fixtures/{n}.{x}' for x in ('json','public.le','instruction.bin')}|{f'export/{n}/{x}' for x in ('Cargo.toml','README.md','instruction_data.bin','proof.solana.bin','public_inputs.solana.bin','src/lib.rs','verifying_key.solana.bin')}|{f'proofs/{n}/{x}' for x in ('proof.bin','public_inputs.bin')}|{f'evidence/{x}-{n}.txt' for x in ('prove','verify','export')}
for n in limits: need|={f'fixtures/limit_{n}.json',f'fixtures/limit_{n}.public.le',f'proofs/limit_{n}/proof.bin',f'proofs/limit_{n}/public_inputs.bin',f'evidence/prove-limit_{n}.txt',f'evidence/verify-limit_{n}.txt'}
for n in refused: need|={f'fixtures/{n}.json',f'fixtures/{n}.public.le',f'evidence/negative/{n}.txt'}
assert len(need)==776
a1=manifest(v47a,'v47a-fix1-results.sha256',need,True)
for n,h in {'circuit/src/lib.rs':'9114d1fca1c58e5f4cd1a9972595fb51eedab73f284abb2182061cf824a49194','host/tests/launch_profile.rs':'b8c311c6d754261db6edc9aefa2d29a322035e8183ecb819c4b0aef43f4c0b5d','check.py':'132c2acc0bc5b8a059865fdca238e7569f88ac76a501511ee38e33d17e40ca87','LAUNCH.md':'4ff741cd6ba8373ce221994a7eb2c250c4471f6d593cfc215669e21ce1ed5447',
            'reference/meteora-reference.cjs':'a958af7f610c86c38589ad32ea8105a54849e6414a8c70bb302a10b9e23ceda9',RECORDS47[0]:'a0270904ebdbaf85245551669a02805d1790858a17d88833624bf8db374bc088',RECORDS47[1]:'b0fb4765181a5c6873a04d4d49be2b01b47c4ec501e85c91cf9a2791f2031dc2',RECORDS47[2]:'720f06300e8ddae50339f66409eb665303d82aabcae029d5417ac09d66f262d8'}.items(): assert a1[n]==h,n
for n in ['host/Cargo.toml','host/Cargo.lock','circuit/Cargo.toml','circuit/Cargo.lock','circuit/rust-toolchain.toml','tools/xark']: assert a1[n]==e1[n],n
K47='circuit/target/xark/ghost-amm-note-binding/'
assert a1[K47+'circuit.xbc']!=e1[K47+'circuit.xbc'] and a1[K47+'vk.bin']!=e1[K47+'vk.bin'],'V47A FIX1 has its own circuit and verifying key'
assert (v47a/'evidence/circuit.sha256').read_text()==f"{a1[K47+'circuit.xbc']}  {K47}circuit.xbc\n" and (v47a/'evidence/verifying-key.sha256').read_text()==f"{a1[K47+'vk.bin']}  {K47}vk.bin\n",'V47A FIX1 circuit and key records'
assert (v47a/'evidence/prior-paths.txt').read_text().splitlines()==[str(x) for x in (p,b,s,t,u,r,g,v46d1,v46d2,v46d3,v46d4,v46d5,v46e1)],'V47A FIX1 prior paths'
qa=json.loads((v47a/'evidence/gate-status.json').read_text())
assert qa['release']=='BLOCKED' and qa['suite_revision']=='V47A FIX1' and qa['launch_profile_relation']=='PASSED_LOCAL_SEEDED_KEY' and qa['program_for_this_relation']=='NOT_IMPLEMENTED' and qa['independent_audit']=='NOT_PERFORMED','V47A FIX1 status'
assert (qa['public_fields'],qa['transitions_proven'],qa['transitions_at_a_limit_proven'],qa['application_instruction_bytes'],qa['refused_witnesses'],qa['checkpoints_decrypted_here'],qa['hidden_values_found_in_the_clear'],
        qa['lines_of_the_relation_that_state_a_constraint'],sorted(qa['proof_shapes']))==(36,16,limits,1408,151,16,0,85,sorted(OPS47)),'V47A FIX1 status counts'
# The verifier crate the circuit tool exported for the V47A FIX1 key: one key for all sixteen proofs, the crate
# source for 36 fields. The program of this gate does not use it: it holds the two keys of V49A.
for n in OPS47:
    assert a1[f'export/{n}/Cargo.toml']=='4e12c40fc1e6bffe79c06c971cdfab5817042ebf3c1d41d13b1a6d8fdf4fdbf2' and a1[f'export/{n}/src/lib.rs']=='98f60a3d5ca83f4863f1d71cc379a24d084fd72f80539c1dcb357398d1419ffc',f'{n}: exported verifier crate source'
    assert a1[f'export/{n}/verifying_key.solana.bin']==qa['verifying_key_sha256'] and a1[f'export/{n}/instruction_data.bin']==a1[f'fixtures/{n}.instruction.bin'],f'{n}: exported key and proof'
assert 'GHOST V47A FIX1 LAUNCH PROFILE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (v47a/'evidence/postcheck.txt').read_text(),'V47A FIX1 checker verdict'
assert 'GHOST V47A FIX1 RELATION AND FIXTURES EXPORTED markets=3 operations=16 limits=8 refused=151 stated_rules=HELD checkpoints_reopened=16' in (v47a/'evidence/relation.txt').read_text(),'V47A FIX1 relation log'
# V49A: the two relations of the market door, proven from the delivered sources with the sealed circuit tool. This
# gate takes from it the two relation sources and their notes, the two circuits and the two verifying keys it sealed
# (the builds of this gate must give them again), the two keys it exported, which are the keys inside the program of
# this gate, the circuit tool, the build manifests of the host test and of the two relation crates, and the numbers of
# its sixteen transitions. Its candidate holds exactly the files that gate writes: no more, no fewer.
OPS49=['t300_open','t300_buy_a','t300_buy_b','t300_sell_a','t300_claim_creator','t300_buy_to_graduation','t300_pool_buy','t300_pool_sell','t300_claim_platform','t300_claim_creator_again','t200_open','t200_buy','t200_sell_all','t400_open','t400_buy','t400_sell_all']
BACK49=['t300_refund_buy','t300_refund_sell']
names49=lambda f:[l.split(' ')[0] for l in (v49a/'fixtures'/f).read_text().splitlines()]
assert names49('operations.txt')==OPS49 and names49('refunds.txt')==BACK49,'V49A transitions and refunds'
limits49=names49('limits.txt')+names49('refund-limits.txt');refused49=names49('negatives.txt')+names49('refund-negatives.txt')
assert (len(limits49),len(refused49),len(set(limits49+refused49)))==(16,259,275) and all(re.fullmatch(r'[a-z0-9_]+',n) for n in limits49+refused49),'V49A limits and refused witnesses'
need=set('''DO_NOT_DEPLOY.txt MARKET-DOOR.md check.py tools/xark reference/v47a-fix1-economics.txt host/Cargo.toml host/Cargo.lock host/tests/market_door.rs
circuit/Cargo.toml circuit/Cargo.lock circuit/rust-toolchain.toml circuit/src/lib.rs refund/Cargo.toml refund/Cargo.lock refund/rust-toolchain.toml refund/src/lib.rs
circuit/target/xark/ghost-amm-note-binding/circuit.xbc circuit/target/xark/ghost-amm-note-binding/vk.bin refund/target/xark/ghost-amm-note-binding/circuit.xbc refund/target/xark/ghost-amm-note-binding/vk.bin
evidence/build-circuit.txt evidence/build-refund.txt evidence/circuit.sha256 evidence/gate-status.json evidence/inspect.txt evidence/inspect-refund.txt evidence/postcheck.txt evidence/prior-paths.txt evidence/relations.txt
evidence/setup.txt evidence/setup-refund.txt evidence/sources.sha256 evidence/verifying-key.sha256 evidence/xark-version.txt
fixtures/operations.txt fixtures/economics.txt fixtures/refunds.txt fixtures/limits.txt fixtures/refund-limits.txt fixtures/negatives.txt fixtures/refund-negatives.txt fixtures/pools.txt fixtures/roles.txt fixtures/ring.txt
fixtures/creation-leaves.bin fixtures/pool-keys.txt'''.split())
for n in OPS49+BACK49: need|={f'fixtures/{n}.{x}' for x in ('json','public.le','instruction.bin')}|{f'export/{n}/{x}' for x in ('Cargo.toml','README.md','instruction_data.bin','proof.solana.bin','public_inputs.solana.bin','src/lib.rs','verifying_key.solana.bin')}|{f'proofs/{n}/{x}' for x in ('proof.bin','public_inputs.bin')}|{f'evidence/{x}-{n}.txt' for x in ('prove','verify','export')}
for n in limits49: need|={f'fixtures/limit_{n}.json',f'fixtures/limit_{n}.public.le',f'proofs/limit_{n}/proof.bin',f'proofs/limit_{n}/public_inputs.bin',f'evidence/prove-limit_{n}.txt',f'evidence/verify-limit_{n}.txt'}
for n in refused49: need|={f'fixtures/{n}.json',f'fixtures/{n}.public.le',f'evidence/negative/{n}.txt'}
assert len(need)==1189
n1=manifest(v49a,'v49a-results.sha256',need,True)
for n,h in {'circuit/src/lib.rs':'7b827651ccf83ff26f1679e49bbb3c34fff21c88553091971eb9626ecc20a006','refund/src/lib.rs':'7d6b83eb5b197d3123e0d7b4255f4febf52ca590848024a9843415aac2e053e3','host/tests/market_door.rs':'8a5f64938f6f10eaa0ff5513f79d216f6359aad2b118d43c601517ee7d7cefc1',
            'check.py':'012e0bc703eb1db99e108d050ef1104237be17f9f2aedb739f1c8edf7c519024','MARKET-DOOR.md':'c756f788b7a88cb026a3a4ce08a72e8e1f07fad1b512661ffe9948a1a302b161','fixtures/economics.txt':'ff2ed8ebb304410fcd15d5bb0aad0ab83b104c3db77f2e8ab7264714e1f9e45e'}.items(): assert n1[n]==h,n
for n in ['host/Cargo.toml','host/Cargo.lock','circuit/Cargo.toml','circuit/Cargo.lock','circuit/rust-toolchain.toml','tools/xark']: assert n1[n]==a1[n],n
for n in ['Cargo.toml','Cargo.lock','rust-toolchain.toml']: assert n1['refund/'+n]==a1['circuit/'+n],'refund/'+n
assert n1['reference/v47a-fix1-economics.txt']==a1['fixtures/economics.txt'],'V49A priced the trades V47A FIX1 proved'
K49='circuit/target/xark/ghost-amm-note-binding/';R49='refund/target/xark/ghost-amm-note-binding/'
assert len({n1[K49+'circuit.xbc'],n1[R49+'circuit.xbc'],a1[K47+'circuit.xbc']})==3 and len({n1[K49+'vk.bin'],n1[R49+'vk.bin'],a1[K47+'vk.bin']})==3,'V49A has two circuits and two verifying keys of its own'
assert (v49a/'evidence/circuit.sha256').read_text()==f"{n1[K49+'circuit.xbc']}  {K49}circuit.xbc\n{n1[R49+'circuit.xbc']}  {R49}circuit.xbc\n" and (v49a/'evidence/verifying-key.sha256').read_text()==f"{n1[K49+'vk.bin']}  {K49}vk.bin\n{n1[R49+'vk.bin']}  {R49}vk.bin\n",'V49A circuit and key records'
assert (v49a/'evidence/prior-paths.txt').read_text().splitlines()==[str(x) for x in (p,b,s,t,u,r,g,v46d1,v46d2,v46d3,v46d4,v46d5,v46e1,v47a)],'V49A prior paths'
qn=json.loads((v49a/'evidence/gate-status.json').read_text())
assert qn['release']=='BLOCKED' and qn['suite_revision']=='V49A' and qn['market_relation']==qn['refund_relation']=='PASSED_LOCAL_SEEDED_KEY' and qn['program_for_these_relations']=='NOT_IMPLEMENTED' and qn['independent_audit']=='NOT_PERFORMED','V49A status'
assert (qn['market_relation_public_fields'],qn['refund_relation_public_fields'],qn['transitions_proven'],qn['refunds_proven'],qn['transitions_at_a_limit_proven']+qn['refunds_at_a_limit_proven'],qn['application_instruction_bytes'],qn['refused_witnesses']['market']['witnesses'],
        qn['refused_witnesses']['refund']['witnesses'],qn['checkpoints_decrypted_here'],qn['payments_opened_here_by_the_one_paid'],qn['hidden_values_found_in_the_clear'],sorted(qn['proof_shapes']))==(33,6,16,BACK49,limits49,{'market':1312,'refund':448},223,36,16,15,0,sorted(OPS49+BACK49)),'V49A status counts'
# The verifier crates the circuit tool exported for the two V49A keys: one key for the sixteen transitions and one
# for the two refunds, each crate source for the fields of its relation and each made by a seeded setup. The program
# of this gate holds these two keys.
for n,toml,lib,which in [(x,'b02d6a666950dee60f07017c8047bdfaae7a0a48bd425fce1be9630e2e8768e4','8ac6e965b314636c2c5c541829cb115745a0f0530b13f56c32128c3d28c9faf9','market') for x in OPS49]+[(x,'b2f1fdc4dc07cd4f806ecb6fcefa44f51e815a63aa70ffa99b16517093c235e3','64925e3c35be47e91390e78df38edce5993789b4f9ed01b09a36efc23f18f3d6','refund') for x in BACK49]:
    assert n1[f'export/{n}/Cargo.toml']==toml and n1[f'export/{n}/src/lib.rs']==lib,f'{n}: exported verifier crate source'
    assert n1[f'export/{n}/verifying_key.solana.bin']==qn['verifying_key_sha256'][which] and n1[f'export/{n}/instruction_data.bin']==n1[f'fixtures/{n}.instruction.bin'],f'{n}: exported key and proof'
assert qn['verifying_key_sha256']['market']!=qn['verifying_key_sha256']['refund'] and 'pub const SETUP: &str = "seeded";' in (v49a/'export/t300_open/src/lib.rs').read_text() and 'pub const SETUP: &str = "seeded";' in (v49a/'export/t300_refund_buy/src/lib.rs').read_text(),'V49A exported two seeded keys'
assert 'GHOST V49A MARKET DOOR RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (v49a/'evidence/postcheck.txt').read_text(),'V49A checker verdict'
assert 'GHOST V49A RELATIONS AND FIXTURES EXPORTED markets=3 transitions=16 refunds=2 limits=14 refund_limits=2 refused=223 refunds_refused=36 stated_rules=HELD checkpoints_reopened=16 payments_reopened=15 leaves=66' in (v49a/'evidence/relations.txt').read_text(),'V49A relation log'
# V49B: the program that is the ring, built for SBF and run under Mollusk against the released pool program with 172
# refusals. This gate takes from it the program as built, with its source and its notes; the verifier crate and the
# two keys inside the program; the two relation sources and their notes, the two circuits and the two verifying
# keys it sealed (the builds of this gate must give them again); the pool and token programs; the circuit tool; and
# the build manifests. Its candidate holds exactly the files that gate writes: no more, no fewer.
need=set('''
DO_NOT_DEPLOY.txt MARKET-DOOR.md MARKET-PROGRAM.md check.py circuit/Cargo.lock circuit/Cargo.toml circuit/rust-toolchain.toml circuit/src/lib.rs circuit/target/xark/ghost-amm-note-binding/circuit.xbc circuit/target/xark/ghost-amm-note-binding/vk.bin evidence/build-circuit.txt evidence/build-refund.txt evidence/build-sbf.txt evidence/circuit.sha256 evidence/export-t200_buy.txt evidence/export-t200_open.txt evidence/export-t200_sell_all.txt evidence/export-t300_buy_a.txt evidence/export-t300_buy_b.txt evidence/export-t300_buy_to_graduation.txt evidence/export-t300_claim_creator.txt evidence/export-t300_claim_creator_again.txt evidence/export-t300_claim_platform.txt evidence/export-t300_open.txt evidence/export-t300_pool_buy.txt evidence/export-t300_pool_sell.txt evidence/export-t300_refund_buy.txt evidence/export-t300_refund_of_a_filled_order.txt evidence/export-t300_refund_sell.txt evidence/export-t300_sell_a.txt evidence/export-t400_buy.txt evidence/export-t400_open.txt evidence/export-t400_sell_all.txt evidence/gate-status.json evidence/ledger-run.txt evidence/plan.txt evidence/postcheck.txt evidence/prior-paths.txt evidence/program.sha256 evidence/prove-t200_buy.txt evidence/prove-t200_open.txt evidence/prove-t200_sell_all.txt evidence/prove-t300_buy_a.txt evidence/prove-t300_buy_b.txt evidence/prove-t300_buy_to_graduation.txt evidence/prove-t300_claim_creator.txt evidence/prove-t300_claim_creator_again.txt evidence/prove-t300_claim_platform.txt evidence/prove-t300_open.txt evidence/prove-t300_pool_buy.txt evidence/prove-t300_pool_sell.txt evidence/prove-t300_refund_buy.txt evidence/prove-t300_refund_of_a_filled_order.txt evidence/prove-t300_refund_sell.txt evidence/prove-t300_sell_a.txt evidence/prove-t400_buy.txt evidence/prove-t400_open.txt evidence/prove-t400_sell_all.txt evidence/setup-refund.txt evidence/setup.txt evidence/sources.sha256 evidence/verify-t200_buy.txt evidence/verify-t200_open.txt evidence/verify-t200_sell_all.txt evidence/verify-t300_buy_a.txt evidence/verify-t300_buy_b.txt evidence/verify-t300_buy_to_graduation.txt evidence/verify-t300_claim_creator.txt evidence/verify-t300_claim_creator_again.txt evidence/verify-t300_claim_platform.txt evidence/verify-t300_open.txt evidence/verify-t300_pool_buy.txt evidence/verify-t300_pool_sell.txt evidence/verify-t300_refund_buy.txt evidence/verify-t300_refund_of_a_filled_order.txt evidence/verify-t300_refund_sell.txt evidence/verify-t300_sell_a.txt evidence/verify-t400_buy.txt evidence/verify-t400_open.txt evidence/verify-t400_sell_all.txt evidence/xark-version.txt export/t200_buy/Cargo.toml export/t200_buy/README.md export/t200_buy/instruction_data.bin export/t200_buy/proof.solana.bin export/t200_buy/public_inputs.solana.bin export/t200_buy/src/lib.rs export/t200_buy/verifying_key.solana.bin export/t200_open/Cargo.toml export/t200_open/README.md export/t200_open/instruction_data.bin export/t200_open/proof.solana.bin export/t200_open/public_inputs.solana.bin export/t200_open/src/lib.rs export/t200_open/verifying_key.solana.bin export/t200_sell_all/Cargo.toml export/t200_sell_all/README.md export/t200_sell_all/instruction_data.bin export/t200_sell_all/proof.solana.bin export/t200_sell_all/public_inputs.solana.bin export/t200_sell_all/src/lib.rs export/t200_sell_all/verifying_key.solana.bin export/t300_buy_a/Cargo.toml export/t300_buy_a/README.md export/t300_buy_a/instruction_data.bin export/t300_buy_a/proof.solana.bin export/t300_buy_a/public_inputs.solana.bin export/t300_buy_a/src/lib.rs export/t300_buy_a/verifying_key.solana.bin export/t300_buy_b/Cargo.toml export/t300_buy_b/README.md export/t300_buy_b/instruction_data.bin export/t300_buy_b/proof.solana.bin export/t300_buy_b/public_inputs.solana.bin export/t300_buy_b/src/lib.rs export/t300_buy_b/verifying_key.solana.bin export/t300_buy_to_graduation/Cargo.toml export/t300_buy_to_graduation/README.md export/t300_buy_to_graduation/instruction_data.bin export/t300_buy_to_graduation/proof.solana.bin
export/t300_buy_to_graduation/public_inputs.solana.bin export/t300_buy_to_graduation/src/lib.rs export/t300_buy_to_graduation/verifying_key.solana.bin export/t300_claim_creator/Cargo.toml export/t300_claim_creator/README.md export/t300_claim_creator/instruction_data.bin export/t300_claim_creator/proof.solana.bin export/t300_claim_creator/public_inputs.solana.bin export/t300_claim_creator/src/lib.rs export/t300_claim_creator/verifying_key.solana.bin export/t300_claim_creator_again/Cargo.toml export/t300_claim_creator_again/README.md export/t300_claim_creator_again/instruction_data.bin export/t300_claim_creator_again/proof.solana.bin export/t300_claim_creator_again/public_inputs.solana.bin export/t300_claim_creator_again/src/lib.rs export/t300_claim_creator_again/verifying_key.solana.bin export/t300_claim_platform/Cargo.toml export/t300_claim_platform/README.md export/t300_claim_platform/instruction_data.bin export/t300_claim_platform/proof.solana.bin export/t300_claim_platform/public_inputs.solana.bin export/t300_claim_platform/src/lib.rs export/t300_claim_platform/verifying_key.solana.bin export/t300_open/Cargo.toml export/t300_open/README.md export/t300_open/instruction_data.bin export/t300_open/proof.solana.bin export/t300_open/public_inputs.solana.bin export/t300_open/src/lib.rs export/t300_open/verifying_key.solana.bin export/t300_pool_buy/Cargo.toml export/t300_pool_buy/README.md export/t300_pool_buy/instruction_data.bin export/t300_pool_buy/proof.solana.bin export/t300_pool_buy/public_inputs.solana.bin export/t300_pool_buy/src/lib.rs export/t300_pool_buy/verifying_key.solana.bin export/t300_pool_sell/Cargo.toml export/t300_pool_sell/README.md export/t300_pool_sell/instruction_data.bin export/t300_pool_sell/proof.solana.bin export/t300_pool_sell/public_inputs.solana.bin export/t300_pool_sell/src/lib.rs export/t300_pool_sell/verifying_key.solana.bin export/t300_refund_buy/Cargo.toml export/t300_refund_buy/README.md export/t300_refund_buy/instruction_data.bin export/t300_refund_buy/proof.solana.bin export/t300_refund_buy/public_inputs.solana.bin export/t300_refund_buy/src/lib.rs export/t300_refund_buy/verifying_key.solana.bin export/t300_refund_of_a_filled_order/Cargo.toml export/t300_refund_of_a_filled_order/README.md export/t300_refund_of_a_filled_order/instruction_data.bin export/t300_refund_of_a_filled_order/proof.solana.bin export/t300_refund_of_a_filled_order/public_inputs.solana.bin export/t300_refund_of_a_filled_order/src/lib.rs export/t300_refund_of_a_filled_order/verifying_key.solana.bin export/t300_refund_sell/Cargo.toml export/t300_refund_sell/README.md export/t300_refund_sell/instruction_data.bin export/t300_refund_sell/proof.solana.bin export/t300_refund_sell/public_inputs.solana.bin export/t300_refund_sell/src/lib.rs export/t300_refund_sell/verifying_key.solana.bin export/t300_sell_a/Cargo.toml export/t300_sell_a/README.md export/t300_sell_a/instruction_data.bin export/t300_sell_a/proof.solana.bin export/t300_sell_a/public_inputs.solana.bin export/t300_sell_a/src/lib.rs export/t300_sell_a/verifying_key.solana.bin export/t400_buy/Cargo.toml export/t400_buy/README.md export/t400_buy/instruction_data.bin export/t400_buy/proof.solana.bin export/t400_buy/public_inputs.solana.bin export/t400_buy/src/lib.rs export/t400_buy/verifying_key.solana.bin export/t400_open/Cargo.toml export/t400_open/README.md export/t400_open/instruction_data.bin export/t400_open/proof.solana.bin export/t400_open/public_inputs.solana.bin export/t400_open/src/lib.rs export/t400_open/verifying_key.solana.bin export/t400_sell_all/Cargo.toml export/t400_sell_all/README.md export/t400_sell_all/instruction_data.bin export/t400_sell_all/proof.solana.bin export/t400_sell_all/public_inputs.solana.bin export/t400_sell_all/src/lib.rs export/t400_sell_all/verifying_key.solana.bin fixtures/economics.txt fixtures/extra.txt fixtures/operations.txt fixtures/orders.txt fixtures/pool-keys.txt fixtures/pools.txt fixtures/refunds.txt fixtures/ring.txt
fixtures/roles.txt fixtures/schedule.txt fixtures/t200_buy.json fixtures/t200_buy.public.le fixtures/t200_open.json fixtures/t200_open.public.le fixtures/t200_sell_all.json fixtures/t200_sell_all.public.le fixtures/t300_buy_a.json fixtures/t300_buy_a.public.le fixtures/t300_buy_b.json fixtures/t300_buy_b.public.le fixtures/t300_buy_to_graduation.json fixtures/t300_buy_to_graduation.public.le fixtures/t300_claim_creator.json fixtures/t300_claim_creator.public.le fixtures/t300_claim_creator_again.json fixtures/t300_claim_creator_again.public.le fixtures/t300_claim_platform.json fixtures/t300_claim_platform.public.le fixtures/t300_open.json fixtures/t300_open.public.le fixtures/t300_pool_buy.json fixtures/t300_pool_buy.public.le fixtures/t300_pool_sell.json fixtures/t300_pool_sell.public.le fixtures/t300_refund_buy.json fixtures/t300_refund_buy.public.le fixtures/t300_refund_of_a_filled_order.json fixtures/t300_refund_of_a_filled_order.public.le fixtures/t300_refund_sell.json fixtures/t300_refund_sell.public.le fixtures/t300_sell_a.json fixtures/t300_sell_a.public.le fixtures/t400_buy.json fixtures/t400_buy.public.le fixtures/t400_open.json fixtures/t400_open.public.le fixtures/t400_sell_all.json fixtures/t400_sell_all.public.le host/Cargo.lock host/Cargo.toml host/tests/market_ring.rs program/Cargo.lock program/Cargo.toml program/src/lib.rs proofs/t200_buy/proof.bin proofs/t200_buy/public_inputs.bin proofs/t200_open/proof.bin proofs/t200_open/public_inputs.bin proofs/t200_sell_all/proof.bin proofs/t200_sell_all/public_inputs.bin proofs/t300_buy_a/proof.bin proofs/t300_buy_a/public_inputs.bin proofs/t300_buy_b/proof.bin proofs/t300_buy_b/public_inputs.bin proofs/t300_buy_to_graduation/proof.bin proofs/t300_buy_to_graduation/public_inputs.bin proofs/t300_claim_creator/proof.bin proofs/t300_claim_creator/public_inputs.bin proofs/t300_claim_creator_again/proof.bin proofs/t300_claim_creator_again/public_inputs.bin proofs/t300_claim_platform/proof.bin proofs/t300_claim_platform/public_inputs.bin proofs/t300_open/proof.bin proofs/t300_open/public_inputs.bin proofs/t300_pool_buy/proof.bin proofs/t300_pool_buy/public_inputs.bin proofs/t300_pool_sell/proof.bin proofs/t300_pool_sell/public_inputs.bin proofs/t300_refund_buy/proof.bin proofs/t300_refund_buy/public_inputs.bin proofs/t300_refund_of_a_filled_order/proof.bin proofs/t300_refund_of_a_filled_order/public_inputs.bin proofs/t300_refund_sell/proof.bin proofs/t300_refund_sell/public_inputs.bin proofs/t300_sell_a/proof.bin proofs/t300_sell_a/public_inputs.bin proofs/t400_buy/proof.bin proofs/t400_buy/public_inputs.bin proofs/t400_open/proof.bin proofs/t400_open/public_inputs.bin proofs/t400_sell_all/proof.bin proofs/t400_sell_all/public_inputs.bin reference/v49a-economics.txt refund/Cargo.lock refund/Cargo.toml refund/rust-toolchain.toml refund/src/lib.rs refund/target/xark/ghost-amm-note-binding/circuit.xbc refund/target/xark/ghost-amm-note-binding/vk.bin sbf/ghost_atomic_cpi_gate.so snapshots/000-registration.ix.bin snapshots/001-activation.ix.bin snapshots/002-create_t300.ix.bin snapshots/002-create_t300.market.bin snapshots/003-create_t200.ix.bin snapshots/003-create_t200.market.bin snapshots/004-create_t400.ix.bin snapshots/004-create_t400.market.bin snapshots/005-supply_t300.ix.bin snapshots/005-supply_t300.tree.bin snapshots/006-supply_t200.ix.bin snapshots/006-supply_t200.tree.bin snapshots/007-supply_t400.ix.bin snapshots/007-supply_t400.tree.bin snapshots/008-fund_alice.ix.bin snapshots/008-fund_alice.tree.bin snapshots/009-t300_open.begin.ix.bin snapshots/010-t300_open.write0.ix.bin snapshots/011-t300_open.ix.bin snapshots/011-t300_open.market.bin snapshots/011-t300_open.payload.bin snapshots/011-t300_open.tree.bin snapshots/012-t200_open.begin.ix.bin snapshots/013-t200_open.write0.ix.bin snapshots/014-t200_open.ix.bin snapshots/014-t200_open.market.bin snapshots/014-t200_open.payload.bin snapshots/014-t200_open.tree.bin snapshots/015-t400_open.begin.ix.bin
snapshots/016-t400_open.write0.ix.bin snapshots/017-t400_open.ix.bin snapshots/017-t400_open.market.bin snapshots/017-t400_open.payload.bin snapshots/017-t400_open.tree.bin snapshots/018-t300_order_buy_a.ix.bin snapshots/018-t300_order_buy_a.tree.bin snapshots/019-t300_buy_a.begin.ix.bin snapshots/020-t300_buy_a.write0.ix.bin snapshots/021-t300_buy_a.ix.bin snapshots/021-t300_buy_a.market.bin snapshots/021-t300_buy_a.payload.bin snapshots/021-t300_buy_a.tree.bin snapshots/022-t300_order_buy_b.ix.bin snapshots/022-t300_order_buy_b.tree.bin snapshots/023-t300_buy_b.begin.ix.bin snapshots/024-t300_buy_b.write0.ix.bin snapshots/025-t300_buy_b.ix.bin snapshots/025-t300_buy_b.market.bin snapshots/025-t300_buy_b.payload.bin snapshots/025-t300_buy_b.tree.bin snapshots/026-t200_order_buy.ix.bin snapshots/026-t200_order_buy.tree.bin snapshots/027-t200_buy.begin.ix.bin snapshots/028-t200_buy.write0.ix.bin snapshots/029-t200_buy.ix.bin snapshots/029-t200_buy.market.bin snapshots/029-t200_buy.payload.bin snapshots/029-t200_buy.tree.bin snapshots/030-t300_order_sell_a.ix.bin snapshots/030-t300_order_sell_a.tree.bin snapshots/031-t300_sell_a.begin.ix.bin snapshots/032-t300_sell_a.write0.ix.bin snapshots/033-t300_sell_a.ix.bin snapshots/033-t300_sell_a.market.bin snapshots/033-t300_sell_a.payload.bin snapshots/033-t300_sell_a.tree.bin snapshots/034-t300_claim_creator.begin.ix.bin snapshots/035-t300_claim_creator.write0.ix.bin snapshots/036-t300_claim_creator.ix.bin snapshots/036-t300_claim_creator.market.bin snapshots/036-t300_claim_creator.payload.bin snapshots/036-t300_claim_creator.tree.bin snapshots/037-t400_order_buy.ix.bin snapshots/037-t400_order_buy.tree.bin snapshots/038-t400_buy.begin.ix.bin snapshots/039-t400_buy.write0.ix.bin snapshots/040-t400_buy.ix.bin snapshots/040-t400_buy.market.bin snapshots/040-t400_buy.payload.bin snapshots/040-t400_buy.tree.bin snapshots/041-t300_order_refund_buy.ix.bin snapshots/041-t300_order_refund_buy.tree.bin snapshots/042-t300_order_buy_to_graduation.ix.bin snapshots/042-t300_order_buy_to_graduation.tree.bin snapshots/043-t300_buy_to_graduation.begin.ix.bin snapshots/044-t300_buy_to_graduation.write0.ix.bin snapshots/045-t300_buy_to_graduation.ix.bin snapshots/045-t300_buy_to_graduation.market.bin snapshots/045-t300_buy_to_graduation.payload.bin snapshots/045-t300_buy_to_graduation.tree.bin snapshots/046-t200_order_sell_all.ix.bin snapshots/046-t200_order_sell_all.tree.bin snapshots/047-t200_sell_all.begin.ix.bin snapshots/048-t200_sell_all.write0.ix.bin snapshots/049-t200_sell_all.ix.bin snapshots/049-t200_sell_all.market.bin snapshots/049-t200_sell_all.payload.bin snapshots/049-t200_sell_all.tree.bin snapshots/050-t300_order_pool_buy.ix.bin snapshots/050-t300_order_pool_buy.tree.bin snapshots/051-t300_pool_buy.begin.ix.bin snapshots/052-t300_pool_buy.write0.ix.bin snapshots/053-t300_pool_buy.ix.bin snapshots/053-t300_pool_buy.market.bin snapshots/053-t300_pool_buy.payload.bin snapshots/053-t300_pool_buy.tree.bin snapshots/054-t400_order_sell_all.ix.bin snapshots/054-t400_order_sell_all.tree.bin snapshots/055-t400_sell_all.begin.ix.bin snapshots/056-t400_sell_all.write0.ix.bin snapshots/057-t400_sell_all.ix.bin snapshots/057-t400_sell_all.market.bin snapshots/057-t400_sell_all.payload.bin snapshots/057-t400_sell_all.tree.bin snapshots/058-t300_refund_buy.begin.ix.bin snapshots/059-t300_refund_buy.ix.bin snapshots/059-t300_refund_buy.payload.bin snapshots/059-t300_refund_buy.tree.bin snapshots/060-t300_order_pool_sell.ix.bin snapshots/060-t300_order_pool_sell.tree.bin snapshots/061-t300_pool_sell.begin.ix.bin snapshots/062-t300_pool_sell.write0.ix.bin snapshots/063-t300_pool_sell.ix.bin snapshots/063-t300_pool_sell.market.bin snapshots/063-t300_pool_sell.payload.bin snapshots/063-t300_pool_sell.tree.bin snapshots/064-t300_claim_platform.begin.ix.bin snapshots/065-t300_claim_platform.write0.ix.bin snapshots/066-t300_claim_platform.ix.bin snapshots/066-t300_claim_platform.market.bin
snapshots/066-t300_claim_platform.payload.bin snapshots/066-t300_claim_platform.tree.bin snapshots/067-t300_claim_creator_again.begin.ix.bin snapshots/068-t300_claim_creator_again.write0.ix.bin snapshots/069-t300_claim_creator_again.ix.bin snapshots/069-t300_claim_creator_again.market.bin snapshots/069-t300_claim_creator_again.payload.bin snapshots/069-t300_claim_creator_again.tree.bin snapshots/070-t300_order_refund_sell.ix.bin snapshots/070-t300_order_refund_sell.tree.bin snapshots/071-t300_refund_sell.begin.ix.bin snapshots/072-t300_refund_sell.ix.bin snapshots/072-t300_refund_sell.payload.bin snapshots/072-t300_refund_sell.tree.bin snapshots/accounts.tsv snapshots/activation.ring.bin snapshots/addresses.tsv snapshots/deposits.tsv snapshots/final-t200.market.bin snapshots/final-t300.market.bin snapshots/final-t400.market.bin snapshots/final.tree.bin snapshots/instructions.tsv snapshots/lamports.tsv snapshots/leaves.tsv snapshots/markets.tsv snapshots/measures.tsv snapshots/notes.tsv snapshots/operations.tsv snapshots/records.tsv snapshots/refusals.tsv snapshots/registration.ring.bin snapshots/scans.tsv snapshots/stages.tsv snapshots/tokens.tsv spp.so token.so tools/xark verifier/Cargo.toml verifier/market.verifying_key.solana.bin verifier/refund.verifying_key.solana.bin verifier/src/lib.rs
'''.split())
assert len(need)==486 and hashlib.sha256('\n'.join(sorted(need)).encode()).hexdigest()=='0ac126bf27e249a56c8a9bfb6af1a75a3773f24e7726a9c3a3d927d9d8538fa5','the files the V49B gate writes'
m1=manifest(v49b,'v49b-results.sha256',need,True)
for n,h in {'program/src/lib.rs':'2b3b2c891054f57081fa91a468303fb673f5742f10ff2e86e094862581eb74dc','verifier/src/lib.rs':'065ba480a3b0f633eb81c7e8e380eae59ddd7c316bace39ef269fa1d5a0a74d8','verifier/Cargo.toml':'89bf25000643e0e3adc435db855f4f64a2ffa1e822d7176a8b54266d61c3affd','host/tests/market_ring.rs':'1a6a8e20219f3b15bf3362f1caf48088ad31029099dc9beb790e3c1e0fc01894','check.py':'248a2d12d5e7daccacc2fc6603dbc7b54102163fce13a2cab0cb0c4b30f75412','MARKET-PROGRAM.md':'b280577426b4a1803fb9b49142708e27863c49676ccc6d598b0ed4834b3a615e'}.items(): assert m1[n]==h,n
for n in ['circuit/Cargo.toml','circuit/Cargo.lock','circuit/rust-toolchain.toml','circuit/src/lib.rs','refund/Cargo.toml','refund/Cargo.lock','refund/rust-toolchain.toml','refund/src/lib.rs','MARKET-DOOR.md','host/Cargo.toml','host/Cargo.lock','tools/xark',
          K49+'circuit.xbc',K49+'vk.bin',R49+'circuit.xbc',R49+'vk.bin']: assert m1[n]==n1[n],n
assert m1['verifier/market.verifying_key.solana.bin']==n1['export/t300_open/verifying_key.solana.bin']==qn['verifying_key_sha256']['market'] and m1['verifier/refund.verifying_key.solana.bin']==n1['export/t300_refund_buy/verifying_key.solana.bin']==qn['verifying_key_sha256']['refund'],'the two keys inside the program are the two keys V49A exported'
assert m1['reference/v49a-economics.txt']==n1['fixtures/economics.txt'],'V49B ran the trades V49A proved'
assert m1['spp.so']==sha(p/'spp.so') and m1['token.so']==sha(p/'token.so'),'V49B ran against the pool program and the token program of the V45 baseline'
assert (v49b/'evidence/program.sha256').read_text()==f"{m1['sbf/ghost_atomic_cpi_gate.so']}  sbf/ghost_atomic_cpi_gate.so\n",'V49B record of the program it built'
assert (v49b/'evidence/circuit.sha256').read_text()==''.join(f"{m1[x]}  {x}\n" for x in (K49+'circuit.xbc',K49+'vk.bin',R49+'circuit.xbc',R49+'vk.bin')),'V49B circuit and key records'
assert (v49b/'evidence/prior-paths.txt').read_text().splitlines()==[str(x) for x in (p,b,s,t,u,r,g,v46d1,v46d2,v46d3,v46d4,v46d5,v46e1,v47a,v49a)],'V49B prior paths'
qm=json.loads((v49b/'evidence/gate-status.json').read_text())
assert qm['release']=='BLOCKED' and qm['suite_revision']=='V49B' and qm['ring_program_under_mollusk']=='PASSED_LOCAL_SEEDED_KEYS' and qm['service']=='NOT_IMPLEMENTED' and qm['signed_ledger_run']==qm['independent_audit']==qm['production_ceremony']=='NOT_PERFORMED','V49B status'
assert (qm['program_sha256'],qm['market_verifying_key_sha256'],qm['refund_verifying_key_sha256'])==(m1['sbf/ghost_atomic_cpi_gate.so'],m1['verifier/market.verifying_key.solana.bin'],m1['verifier/refund.verifying_key.solana.bin']),'V49B status: the program and its two keys'
assert (qm['markets'],qm['transitions_through_the_market_door'],qm['refunds_through_the_refund_door'],qm['refused'],qm['instructions'],qm['leaves'],qm['hidden_values_found_in_the_clear'],qm['numbers_are_the_ones_v49a_proved'])==(3,16,2,172,73,70,0,True),'V49B status counts'
assert 'GHOST V49B MARKET PROGRAM RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (v49b/'evidence/postcheck.txt').read_text(),'V49B checker verdict'
assert 'GHOST V49B MARKET PROGRAM RAN markets=3 transitions=16 refunds=2 hidden_orders=8 public_orders=4 deposits=8 pool_proofs=27 refused=172 leaves=70 history=34 instructions=73 markets_reopened_from_their_account=13 markets_handed_over_by_their_creator=3 payments_opened_from_what_a_door_published=15' in (v49b/'evidence/ledger-run.txt').read_text(),'V49B run log'
# V50A: the service as a program of its own, run under Mollusk against the released pool program through a stop
# without warning, a stop in the middle of a delivery, a lost door and a race between two copies of itself. This
# gate takes from it everything it runs but the changes it lists: the service and the common code (kept beside the
# changed files, so that the checker can say what changed), the program as V49B built it with its source and its
# notes, the verifier crate and the two keys inside the program, the two relation sources with their notes, the two
# circuits and the two verifying keys (the builds of this gate must give them again), the pool and token programs,
# the circuit tool and the build manifests. Its candidate holds exactly the files that gate writes: no more, no
# fewer.
need=set('''
DO_NOT_DEPLOY.txt MARKET-DOOR.md MARKET-PROGRAM.md MARKET-SERVICE.md check.py circuit/Cargo.lock circuit/Cargo.toml circuit/rust-toolchain.toml circuit/src/lib.rs circuit/target/xark/ghost-amm-note-binding/circuit.xbc circuit/target/xark/ghost-amm-note-binding/vk.bin evidence/build-circuit.txt evidence/build-refund.txt evidence/circuit.sha256 evidence/gate-status.json evidence/postcheck.txt evidence/prior-paths.txt evidence/program.sha256 evidence/service-a.stderr.txt evidence/service-b.stderr.txt evidence/service-run.txt evidence/setup-refund.txt evidence/setup.txt evidence/sources.sha256 evidence/verify-clients-t300_refund_alice.txt evidence/verify-clients-t300_refund_bob.txt evidence/verify-clients-t300_refund_carol.txt evidence/verify-clients-t300_refund_dust.txt evidence/verify-clients-t400_open_alone.txt evidence/verify-clients-t400_refund_bob.txt evidence/verify-service-a-claim-47474747-creator-v5-s138.txt evidence/verify-service-a-claim-47474747-platform-v6-s140.txt evidence/verify-service-a-fill-11-v1-s122.txt evidence/verify-service-a-fill-15-v2-s126.txt evidence/verify-service-a-fill-25-v4-s134.txt evidence/verify-service-a-fill-26-v3-s132.txt evidence/verify-service-a-fill-40-v7-s144.txt evidence/verify-service-a-fill-40-v7-s146.txt evidence/verify-service-a-fill-45-v1-s156.txt evidence/verify-service-a-fill-46-v8-s150.txt evidence/verify-service-a-fill-46-v8-s152.txt evidence/verify-service-a-fill-57-v9-s160.txt evidence/verify-service-a-fill-58-v10-s162.txt evidence/verify-service-a-fill-74-v11-s174.txt evidence/verify-service-a-open-47474747-s118.txt evidence/verify-service-a-open-48484848-s120.txt evidence/verify-service-a-open-48484848-s153.txt evidence/verify-service-b-fill-26-v3-s132.txt evidence/xark-version.txt fixtures/master.txt fixtures/pools.txt fixtures/ring.txt fixtures/roles.txt host/Cargo.lock host/Cargo.toml host/src/bin/ghost-service.rs host/src/core.rs host/src/service.rs host/tests/market_service.rs program/Cargo.lock program/Cargo.toml program/src/lib.rs refund/Cargo.lock refund/Cargo.toml refund/rust-toolchain.toml refund/src/lib.rs refund/target/xark/ghost-amm-note-binding/circuit.xbc refund/target/xark/ghost-amm-note-binding/vk.bin sbf/ghost_atomic_cpi_gate.so snapshots/000-registration.ix.bin snapshots/001-activation.ix.bin snapshots/002-create_t300.ix.bin snapshots/002-create_t300.market.bin snapshots/003-create_t200.ix.bin snapshots/003-create_t200.market.bin snapshots/004-create_t400.ix.bin snapshots/004-create_t400.market.bin snapshots/005-t200_lamport_of_a_stranger.ix.bin snapshots/005-t200_lamport_of_a_stranger.tree.bin snapshots/006-supply_t300.ix.bin snapshots/006-supply_t300.tree.bin snapshots/007-supply_t200.ix.bin snapshots/007-supply_t200.tree.bin snapshots/008-supply_t400.ix.bin snapshots/008-supply_t400.tree.bin snapshots/009-fund_alice.ix.bin snapshots/009-fund_alice.tree.bin snapshots/010-fund_carol.ix.bin snapshots/010-fund_carol.tree.bin snapshots/011-t300_open.begin.ix.bin snapshots/012-t300_open.write0.ix.bin snapshots/013-t300_open.door.ix.bin snapshots/013-t300_open.door.market.bin snapshots/013-t300_open.door.payload.bin snapshots/013-t300_open.door.tree.bin snapshots/014-t300_buy_bob.ix.bin snapshots/014-t300_buy_bob.tree.bin snapshots/015-tick01.begin.ix.bin snapshots/016-tick01.write0.ix.bin snapshots/017-tick01.door.ix.bin snapshots/017-tick01.door.market.bin snapshots/017-tick01.door.payload.bin snapshots/017-tick01.door.tree.bin snapshots/018-t300_buy_alice.ix.bin snapshots/018-t300_buy_alice.tree.bin snapshots/019-tick03.begin.ix.bin snapshots/020-tick03.write0.ix.bin snapshots/021-tick03.door.ix.bin snapshots/021-tick03.door.market.bin snapshots/021-tick03.door.payload.bin snapshots/021-tick03.door.tree.bin snapshots/022-t300_buy_carol.ix.bin snapshots/022-t300_buy_carol.tree.bin snapshots/023-t300_order_for_no_address.ix.bin snapshots/023-t300_order_for_no_address.tree.bin snapshots/024-t300_order_for_a_dead_end.ix.bin
snapshots/024-t300_order_for_a_dead_end.tree.bin snapshots/025-t300_dust_of_a_stranger.ix.bin snapshots/025-t300_dust_of_a_stranger.tree.bin snapshots/026-t300_sell_alice.ix.bin snapshots/026-t300_sell_alice.tree.bin snapshots/027-t300_buy_bob_more.ix.bin snapshots/027-t300_buy_bob_more.tree.bin snapshots/028-tick06b.begin.ix.bin snapshots/029-tick06b.write0.ix.bin snapshots/030-tick06b.door.ix.bin snapshots/030-tick06b.door.market.bin snapshots/030-tick06b.door.payload.bin snapshots/030-tick06b.door.tree.bin snapshots/031-tick06.begin.ix.bin snapshots/032-tick06.write0.ix.bin snapshots/033-tick07.cancel0.ix.bin snapshots/034-tick07.begin.ix.bin snapshots/035-tick07.write0.ix.bin snapshots/036-tick07.door.ix.bin snapshots/036-tick07.door.market.bin snapshots/036-tick07.door.payload.bin snapshots/036-tick07.door.tree.bin snapshots/037-tick09.begin.ix.bin snapshots/038-tick09.write0.ix.bin snapshots/039-tick09.door.ix.bin snapshots/039-tick09.door.market.bin snapshots/039-tick09.door.payload.bin snapshots/039-tick09.door.tree.bin snapshots/040-tick10.begin.ix.bin snapshots/041-tick10.write0.ix.bin snapshots/042-tick10.door.ix.bin snapshots/042-tick10.door.market.bin snapshots/042-tick10.door.payload.bin snapshots/042-tick10.door.tree.bin snapshots/043-t300_refund_carol.begin.ix.bin snapshots/044-t300_refund_carol.door.ix.bin snapshots/044-t300_refund_carol.door.payload.bin snapshots/044-t300_refund_carol.door.tree.bin snapshots/045-t300_buy_bob_to_graduation.ix.bin snapshots/045-t300_buy_bob_to_graduation.tree.bin snapshots/046-tick12.begin.ix.bin snapshots/047-tick13.cancel0.ix.bin snapshots/048-tick13.begin.ix.bin snapshots/049-tick13.write0.ix.bin snapshots/050-tick13.door.ix.bin snapshots/050-tick13.door.market.bin snapshots/050-tick13.door.payload.bin snapshots/050-tick13.door.tree.bin snapshots/051-t200_buy_bob.ix.bin snapshots/051-t200_buy_bob.tree.bin snapshots/052-t300_pool_buy_alice.ix.bin snapshots/052-t300_pool_buy_alice.tree.bin snapshots/053-tick15.begin.ix.bin snapshots/054-tick15.write0.ix.bin snapshots/055-t300_refund_dust.begin.ix.bin snapshots/056-t300_refund_dust.door.ix.bin snapshots/056-t300_refund_dust.door.payload.bin snapshots/056-t300_refund_dust.door.tree.bin snapshots/057-tick16.cancel0.ix.bin snapshots/058-tick16.begin.ix.bin snapshots/059-tick16.write0.ix.bin snapshots/060-tick16.door.ix.bin snapshots/060-tick16.door.market.bin snapshots/060-tick16.door.payload.bin snapshots/060-tick16.door.tree.bin snapshots/061-t200_open.begin.ix.bin snapshots/062-t200_open.write0.ix.bin snapshots/063-t200_open.door.ix.bin snapshots/063-t200_open.door.market.bin snapshots/063-t200_open.door.payload.bin snapshots/063-t200_open.door.tree.bin snapshots/064-tick17.begin.ix.bin snapshots/065-tick17.write0.ix.bin snapshots/066-tick17.door.ix.bin snapshots/066-tick17.door.market.bin snapshots/066-tick17.door.payload.bin snapshots/066-tick17.door.tree.bin snapshots/067-t300_pool_sell_bob.ix.bin snapshots/067-t300_pool_sell_bob.tree.bin snapshots/068-t300_pool_sell_alice.ix.bin snapshots/068-t300_pool_sell_alice.tree.bin snapshots/069-tick19.begin.ix.bin snapshots/070-tick19.write0.ix.bin snapshots/071-tick19.door.ix.bin snapshots/071-tick19.door.market.bin snapshots/071-tick19.door.payload.bin snapshots/071-tick19.door.tree.bin snapshots/072-t400_open_alone.begin.ix.bin snapshots/073-t400_open_alone.write0.ix.bin snapshots/074-t400_open_alone.door.ix.bin snapshots/074-t400_open_alone.door.market.bin snapshots/074-t400_open_alone.door.payload.bin snapshots/074-t400_open_alone.door.tree.bin snapshots/075-t400_buy_bob.ix.bin snapshots/075-t400_buy_bob.tree.bin snapshots/076-tick20.begin.ix.bin snapshots/077-tick20.write0.ix.bin snapshots/078-tick20.door.ix.bin snapshots/078-tick20.door.market.bin snapshots/078-tick20.door.payload.bin snapshots/078-tick20.door.tree.bin snapshots/079-t300_buy_alice_late.ix.bin snapshots/079-t300_buy_alice_late.tree.bin snapshots/080-t300_buy_bob_low.ix.bin
snapshots/080-t300_buy_bob_low.tree.bin snapshots/081-t300_refund_alice.begin.ix.bin snapshots/082-t300_refund_alice.door.ix.bin snapshots/082-t300_refund_alice.door.payload.bin snapshots/082-t300_refund_alice.door.tree.bin snapshots/083-t300_refund_bob.begin.ix.bin snapshots/084-t300_refund_bob.door.ix.bin snapshots/084-t300_refund_bob.door.payload.bin snapshots/084-t300_refund_bob.door.tree.bin snapshots/085-t400_refund_bob.begin.ix.bin snapshots/086-t400_refund_bob.door.ix.bin snapshots/086-t400_refund_bob.door.payload.bin snapshots/086-t400_refund_bob.door.tree.bin snapshots/087-t300_pool_buy_carol.ix.bin snapshots/087-t300_pool_buy_carol.tree.bin snapshots/088-tick22.begin.ix.bin snapshots/089-tick22.write0.ix.bin snapshots/090-tick22.door.ix.bin snapshots/090-tick22.door.market.bin snapshots/090-tick22.door.payload.bin snapshots/090-tick22.door.tree.bin snapshots/accounts.tsv snapshots/activation.ring.bin snapshots/addresses.tsv snapshots/final-t200.market.bin snapshots/final-t300.market.bin snapshots/final-t400.market.bin snapshots/final.tree.bin snapshots/instructions.tsv snapshots/lamports.tsv snapshots/leaves.tsv snapshots/notes.tsv snapshots/records.tsv snapshots/refusals.tsv snapshots/refused-t200_open_late.begin.ix.bin snapshots/refused-tick06.door.ix.bin snapshots/registration.ring.bin snapshots/script.tsv snapshots/tokens.tsv spp.so token.so tools/xark verifier/Cargo.toml verifier/market.verifying_key.solana.bin verifier/refund.verifying_key.solana.bin verifier/src/lib.rs work/clients/t300_refund_alice.export/Cargo.toml work/clients/t300_refund_alice.export/README.md work/clients/t300_refund_alice.export/instruction_data.bin work/clients/t300_refund_alice.export/proof.solana.bin work/clients/t300_refund_alice.export/public_inputs.solana.bin work/clients/t300_refund_alice.export/src/lib.rs work/clients/t300_refund_alice.export/verifying_key.solana.bin work/clients/t300_refund_alice.proof/proof.bin work/clients/t300_refund_alice.proof/public_inputs.bin work/clients/t300_refund_bob.export/Cargo.toml work/clients/t300_refund_bob.export/README.md work/clients/t300_refund_bob.export/instruction_data.bin work/clients/t300_refund_bob.export/proof.solana.bin work/clients/t300_refund_bob.export/public_inputs.solana.bin work/clients/t300_refund_bob.export/src/lib.rs work/clients/t300_refund_bob.export/verifying_key.solana.bin work/clients/t300_refund_bob.proof/proof.bin work/clients/t300_refund_bob.proof/public_inputs.bin work/clients/t300_refund_carol.export/Cargo.toml work/clients/t300_refund_carol.export/README.md work/clients/t300_refund_carol.export/instruction_data.bin work/clients/t300_refund_carol.export/proof.solana.bin work/clients/t300_refund_carol.export/public_inputs.solana.bin work/clients/t300_refund_carol.export/src/lib.rs work/clients/t300_refund_carol.export/verifying_key.solana.bin work/clients/t300_refund_carol.proof/proof.bin work/clients/t300_refund_carol.proof/public_inputs.bin work/clients/t300_refund_dust.export/Cargo.toml work/clients/t300_refund_dust.export/README.md work/clients/t300_refund_dust.export/instruction_data.bin work/clients/t300_refund_dust.export/proof.solana.bin work/clients/t300_refund_dust.export/public_inputs.solana.bin work/clients/t300_refund_dust.export/src/lib.rs work/clients/t300_refund_dust.export/verifying_key.solana.bin work/clients/t300_refund_dust.proof/proof.bin work/clients/t300_refund_dust.proof/public_inputs.bin work/clients/t400_open_alone.export/Cargo.toml work/clients/t400_open_alone.export/README.md work/clients/t400_open_alone.export/instruction_data.bin work/clients/t400_open_alone.export/proof.solana.bin work/clients/t400_open_alone.export/public_inputs.solana.bin work/clients/t400_open_alone.export/src/lib.rs work/clients/t400_open_alone.export/verifying_key.solana.bin work/clients/t400_open_alone.proof/proof.bin work/clients/t400_open_alone.proof/public_inputs.bin work/clients/t400_refund_bob.export/Cargo.toml work/clients/t400_refund_bob.export/README.md
work/clients/t400_refund_bob.export/instruction_data.bin work/clients/t400_refund_bob.export/proof.solana.bin work/clients/t400_refund_bob.export/public_inputs.solana.bin work/clients/t400_refund_bob.export/src/lib.rs work/clients/t400_refund_bob.export/verifying_key.solana.bin work/clients/t400_refund_bob.proof/proof.bin work/clients/t400_refund_bob.proof/public_inputs.bin work/service-a/addresses.txt work/service-a/claim-47474747-creator-v5-s138.export/Cargo.toml work/service-a/claim-47474747-creator-v5-s138.export/README.md work/service-a/claim-47474747-creator-v5-s138.export/instruction_data.bin work/service-a/claim-47474747-creator-v5-s138.export/proof.solana.bin work/service-a/claim-47474747-creator-v5-s138.export/public_inputs.solana.bin work/service-a/claim-47474747-creator-v5-s138.export/src/lib.rs work/service-a/claim-47474747-creator-v5-s138.export/verifying_key.solana.bin work/service-a/claim-47474747-creator-v5-s138.proof/proof.bin work/service-a/claim-47474747-creator-v5-s138.proof/public_inputs.bin work/service-a/claim-47474747-platform-v6-s140.export/Cargo.toml work/service-a/claim-47474747-platform-v6-s140.export/README.md work/service-a/claim-47474747-platform-v6-s140.export/instruction_data.bin work/service-a/claim-47474747-platform-v6-s140.export/proof.solana.bin work/service-a/claim-47474747-platform-v6-s140.export/public_inputs.solana.bin work/service-a/claim-47474747-platform-v6-s140.export/src/lib.rs work/service-a/claim-47474747-platform-v6-s140.export/verifying_key.solana.bin work/service-a/claim-47474747-platform-v6-s140.proof/proof.bin work/service-a/claim-47474747-platform-v6-s140.proof/public_inputs.bin work/service-a/claims.txt work/service-a/fill-11-v1-s122.export/Cargo.toml work/service-a/fill-11-v1-s122.export/README.md work/service-a/fill-11-v1-s122.export/instruction_data.bin work/service-a/fill-11-v1-s122.export/proof.solana.bin work/service-a/fill-11-v1-s122.export/public_inputs.solana.bin work/service-a/fill-11-v1-s122.export/src/lib.rs work/service-a/fill-11-v1-s122.export/verifying_key.solana.bin work/service-a/fill-11-v1-s122.proof/proof.bin work/service-a/fill-11-v1-s122.proof/public_inputs.bin work/service-a/fill-15-v2-s126.export/Cargo.toml work/service-a/fill-15-v2-s126.export/README.md work/service-a/fill-15-v2-s126.export/instruction_data.bin work/service-a/fill-15-v2-s126.export/proof.solana.bin work/service-a/fill-15-v2-s126.export/public_inputs.solana.bin work/service-a/fill-15-v2-s126.export/src/lib.rs work/service-a/fill-15-v2-s126.export/verifying_key.solana.bin work/service-a/fill-15-v2-s126.proof/proof.bin work/service-a/fill-15-v2-s126.proof/public_inputs.bin work/service-a/fill-25-v4-s134.export/Cargo.toml work/service-a/fill-25-v4-s134.export/README.md work/service-a/fill-25-v4-s134.export/instruction_data.bin work/service-a/fill-25-v4-s134.export/proof.solana.bin work/service-a/fill-25-v4-s134.export/public_inputs.solana.bin work/service-a/fill-25-v4-s134.export/src/lib.rs work/service-a/fill-25-v4-s134.export/verifying_key.solana.bin work/service-a/fill-25-v4-s134.proof/proof.bin work/service-a/fill-25-v4-s134.proof/public_inputs.bin work/service-a/fill-26-v3-s132.export/Cargo.toml work/service-a/fill-26-v3-s132.export/README.md work/service-a/fill-26-v3-s132.export/instruction_data.bin work/service-a/fill-26-v3-s132.export/proof.solana.bin work/service-a/fill-26-v3-s132.export/public_inputs.solana.bin work/service-a/fill-26-v3-s132.export/src/lib.rs work/service-a/fill-26-v3-s132.export/verifying_key.solana.bin work/service-a/fill-26-v3-s132.proof/proof.bin work/service-a/fill-26-v3-s132.proof/public_inputs.bin work/service-a/fill-40-v7-s144.export/Cargo.toml work/service-a/fill-40-v7-s144.export/README.md work/service-a/fill-40-v7-s144.export/instruction_data.bin work/service-a/fill-40-v7-s144.export/proof.solana.bin work/service-a/fill-40-v7-s144.export/public_inputs.solana.bin work/service-a/fill-40-v7-s144.export/src/lib.rs
work/service-a/fill-40-v7-s144.export/verifying_key.solana.bin work/service-a/fill-40-v7-s144.proof/proof.bin work/service-a/fill-40-v7-s144.proof/public_inputs.bin work/service-a/fill-40-v7-s146.export/Cargo.toml work/service-a/fill-40-v7-s146.export/README.md work/service-a/fill-40-v7-s146.export/instruction_data.bin work/service-a/fill-40-v7-s146.export/proof.solana.bin work/service-a/fill-40-v7-s146.export/public_inputs.solana.bin work/service-a/fill-40-v7-s146.export/src/lib.rs work/service-a/fill-40-v7-s146.export/verifying_key.solana.bin work/service-a/fill-40-v7-s146.proof/proof.bin work/service-a/fill-40-v7-s146.proof/public_inputs.bin work/service-a/fill-45-v1-s156.export/Cargo.toml work/service-a/fill-45-v1-s156.export/README.md work/service-a/fill-45-v1-s156.export/instruction_data.bin work/service-a/fill-45-v1-s156.export/proof.solana.bin work/service-a/fill-45-v1-s156.export/public_inputs.solana.bin work/service-a/fill-45-v1-s156.export/src/lib.rs work/service-a/fill-45-v1-s156.export/verifying_key.solana.bin work/service-a/fill-45-v1-s156.proof/proof.bin work/service-a/fill-45-v1-s156.proof/public_inputs.bin work/service-a/fill-46-v8-s150.export/Cargo.toml work/service-a/fill-46-v8-s150.export/README.md work/service-a/fill-46-v8-s150.export/instruction_data.bin work/service-a/fill-46-v8-s150.export/proof.solana.bin work/service-a/fill-46-v8-s150.export/public_inputs.solana.bin work/service-a/fill-46-v8-s150.export/src/lib.rs work/service-a/fill-46-v8-s150.export/verifying_key.solana.bin work/service-a/fill-46-v8-s150.proof/proof.bin work/service-a/fill-46-v8-s150.proof/public_inputs.bin work/service-a/fill-46-v8-s152.export/Cargo.toml work/service-a/fill-46-v8-s152.export/README.md work/service-a/fill-46-v8-s152.export/instruction_data.bin work/service-a/fill-46-v8-s152.export/proof.solana.bin work/service-a/fill-46-v8-s152.export/public_inputs.solana.bin work/service-a/fill-46-v8-s152.export/src/lib.rs work/service-a/fill-46-v8-s152.export/verifying_key.solana.bin work/service-a/fill-46-v8-s152.proof/proof.bin work/service-a/fill-46-v8-s152.proof/public_inputs.bin work/service-a/fill-57-v9-s160.export/Cargo.toml work/service-a/fill-57-v9-s160.export/README.md work/service-a/fill-57-v9-s160.export/instruction_data.bin work/service-a/fill-57-v9-s160.export/proof.solana.bin work/service-a/fill-57-v9-s160.export/public_inputs.solana.bin work/service-a/fill-57-v9-s160.export/src/lib.rs work/service-a/fill-57-v9-s160.export/verifying_key.solana.bin work/service-a/fill-57-v9-s160.proof/proof.bin work/service-a/fill-57-v9-s160.proof/public_inputs.bin work/service-a/fill-58-v10-s162.export/Cargo.toml work/service-a/fill-58-v10-s162.export/README.md work/service-a/fill-58-v10-s162.export/instruction_data.bin work/service-a/fill-58-v10-s162.export/proof.solana.bin work/service-a/fill-58-v10-s162.export/public_inputs.solana.bin work/service-a/fill-58-v10-s162.export/src/lib.rs work/service-a/fill-58-v10-s162.export/verifying_key.solana.bin work/service-a/fill-58-v10-s162.proof/proof.bin work/service-a/fill-58-v10-s162.proof/public_inputs.bin work/service-a/fill-74-v11-s174.export/Cargo.toml work/service-a/fill-74-v11-s174.export/README.md work/service-a/fill-74-v11-s174.export/instruction_data.bin work/service-a/fill-74-v11-s174.export/proof.solana.bin work/service-a/fill-74-v11-s174.export/public_inputs.solana.bin work/service-a/fill-74-v11-s174.export/src/lib.rs work/service-a/fill-74-v11-s174.export/verifying_key.solana.bin work/service-a/fill-74-v11-s174.proof/proof.bin work/service-a/fill-74-v11-s174.proof/public_inputs.bin work/service-a/open-47474747-s118.export/Cargo.toml work/service-a/open-47474747-s118.export/README.md work/service-a/open-47474747-s118.export/instruction_data.bin work/service-a/open-47474747-s118.export/proof.solana.bin work/service-a/open-47474747-s118.export/public_inputs.solana.bin work/service-a/open-47474747-s118.export/src/lib.rs
work/service-a/open-47474747-s118.export/verifying_key.solana.bin work/service-a/open-47474747-s118.proof/proof.bin work/service-a/open-47474747-s118.proof/public_inputs.bin work/service-a/open-48484848-s120.export/Cargo.toml work/service-a/open-48484848-s120.export/README.md work/service-a/open-48484848-s120.export/instruction_data.bin work/service-a/open-48484848-s120.export/proof.solana.bin work/service-a/open-48484848-s120.export/public_inputs.solana.bin work/service-a/open-48484848-s120.export/src/lib.rs work/service-a/open-48484848-s120.export/verifying_key.solana.bin work/service-a/open-48484848-s120.proof/proof.bin work/service-a/open-48484848-s120.proof/public_inputs.bin work/service-a/open-48484848-s153.export/Cargo.toml work/service-a/open-48484848-s153.export/README.md work/service-a/open-48484848-s153.export/instruction_data.bin work/service-a/open-48484848-s153.export/proof.solana.bin work/service-a/open-48484848-s153.export/public_inputs.solana.bin work/service-a/open-48484848-s153.export/src/lib.rs work/service-a/open-48484848-s153.export/verifying_key.solana.bin work/service-a/open-48484848-s153.proof/proof.bin work/service-a/open-48484848-s153.proof/public_inputs.bin work/service-b/fill-26-v3-s132.export/Cargo.toml work/service-b/fill-26-v3-s132.export/README.md work/service-b/fill-26-v3-s132.export/instruction_data.bin work/service-b/fill-26-v3-s132.export/proof.solana.bin work/service-b/fill-26-v3-s132.export/public_inputs.solana.bin work/service-b/fill-26-v3-s132.export/src/lib.rs work/service-b/fill-26-v3-s132.export/verifying_key.solana.bin work/service-b/fill-26-v3-s132.proof/proof.bin work/service-b/fill-26-v3-s132.proof/public_inputs.bin
'''.split())
assert len(need)==484 and hashlib.sha256('\n'.join(sorted(need)).encode()).hexdigest()=='0b98295961735e8ed0ecf3d3d2c27e2319add08980282466d20f8a37e2d229f3','the files the V50A gate writes'
s1=manifest(v50a,'v50a-results.sha256',need,True)
for n,h in {'host/src/core.rs':'bb892c20549562e22de502fc27982db6c750342428516375ccbb96e563a6ac18','host/src/service.rs':'cf364360cb9f45590c262382c402a8f769c7b2eade861ed86b8fb258c598adef','host/src/bin/ghost-service.rs':'b3b248d2020aa9e8ab5b3f7ff714755b7bce97394b3c6718b4f9c66ee0215c44','host/tests/market_service.rs':'ae96d0edc02fb66830b1a1b0d712806b06136f06f06c9c09e0e8119e47506f5e','check.py':'84c9b81220605533139f1f5068110d923f43a6caccecd4d4de1092efbb4bc2bd','MARKET-SERVICE.md':'3d96ed8bc183739e976c206113f0b21f2427f4bfe3dd6a50def26be963fe5347'}.items(): assert s1[n]==h,n
for n in ['circuit/Cargo.toml','circuit/Cargo.lock','circuit/rust-toolchain.toml','circuit/src/lib.rs','refund/Cargo.toml','refund/Cargo.lock','refund/rust-toolchain.toml','refund/src/lib.rs','MARKET-DOOR.md','MARKET-PROGRAM.md','host/Cargo.toml','host/Cargo.lock',
          'program/Cargo.toml','program/Cargo.lock','program/src/lib.rs','verifier/Cargo.toml','verifier/src/lib.rs','verifier/market.verifying_key.solana.bin','verifier/refund.verifying_key.solana.bin','sbf/ghost_atomic_cpi_gate.so','spp.so','token.so','tools/xark',
          K49+'circuit.xbc',K49+'vk.bin',R49+'circuit.xbc',R49+'vk.bin']: assert s1[n]==m1[n],n
assert (v50a/'evidence/program.sha256').read_text()==f"{s1['sbf/ghost_atomic_cpi_gate.so']}  sbf/ghost_atomic_cpi_gate.so\n",'V50A record of the program it ran: the one V49B built'
assert (v50a/'evidence/circuit.sha256').read_text()==''.join(f"{s1[x]}  {x}\n" for x in (K49+'circuit.xbc',K49+'vk.bin',R49+'circuit.xbc',R49+'vk.bin')),'V50A circuit and key records'
assert (v50a/'evidence/prior-paths.txt').read_text().splitlines()==[str(x) for x in (p,b,s,t,u,r,g,v46d1,v46d2,v46d3,v46d4,v46d5,v46e1,v47a,v49a,v49b)],'V50A prior paths'
qs=json.loads((v50a/'evidence/gate-status.json').read_text())
assert qs['release']=='BLOCKED' and qs['suite_revision']=='V50A' and qs['service_as_a_process_under_mollusk']=='PASSED_LOCAL_SEEDED_KEYS' and qs['signed_ledger_run']==qs['independent_audit']==qs['production_ceremony']=='NOT_PERFORMED','V50A status'
assert qs['program_sha256']==s1['sbf/ghost_atomic_cpi_gate.so'] and qs['program']=='the one V49B sealed, unchanged','V50A status: the program'
assert (qs['markets'],qs['turns'],qs['service_starts'],qs['answers_predicted_here'],qs['refused'],qs['instructions'],qs['leaves'],qs['roots'],qs['hidden_values_found_in_the_clear'])==(3,24,4,101,2,91,79,37,0),'V50A status counts'
assert 'GHOST V50A MARKET SERVICE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (v50a/'evidence/postcheck.txt').read_text(),'V50A checker verdict'
assert 'GHOST V50A MARKET SERVICE RAN markets=3 run_by_the_service=2 run_by_their_creator=1 service_starts=4 turns=24 orders=15 filled=10 paid_back=5 market_doors=15 deposits=15 pool_proofs_of_the_clients=14 refused=2 leaves=79 history=37 instructions=91' in (v50a/'evidence/service-run.txt').read_text(),'V50A run log'
# V51A: the service on the project's pinned local validator, at the slot speed of the real network: it signed its
# own transactions, paid their fees and read the validator's blocks, through a stop without warning, a stop in the
# middle of a delivery, a lost door that turned up later, and a race between two copies of itself. This gate takes
# from it everything it runs but the changes it lists: the service and the common code (kept beside the changed
# files, so that the checker can say what changed), the source of the program as V49B built it (kept beside the
# source of this revision, for the same reason), the verifier crate and the two keys inside the program, the two
# relation sources with their notes, the two circuits and the two verifying keys (the builds of this gate must give
# them again), the pool and token programs, the circuit tool and the build manifests. Its candidate holds exactly
# the files that gate writes: no more, no fewer. Most have the same name on every machine.
fixed=set('''
DO_NOT_DEPLOY.txt MARKET-DOOR.md MARKET-PROGRAM.md MARKET-SERVICE.md SIGNED-SERVICE.md bridge.py check.py circuit/Cargo.lock circuit/Cargo.toml circuit/rust-toolchain.toml circuit/src/lib.rs circuit/target/xark/ghost-amm-note-binding/circuit.xbc circuit/target/xark/ghost-amm-note-binding/vk.bin evidence/bridge.txt evidence/build-circuit.txt evidence/build-refund.txt evidence/circuit.sha256 evidence/gate-status.json evidence/genesis.txt evidence/ledger-genesis.sha256 evidence/ledger.txt evidence/postcheck.txt evidence/prior-paths.txt evidence/program.sha256 evidence/service-a.stderr.txt evidence/service-b.stderr.txt evidence/service-run.txt evidence/setup-refund.txt evidence/setup.txt evidence/sources.sha256 evidence/validator-version.txt evidence/validator.json evidence/validator.stdout.txt evidence/validator.txt evidence/verify-clients-t300_refund_alice.txt evidence/verify-clients-t300_refund_bob.txt evidence/verify-clients-t300_refund_carol.txt evidence/verify-clients-t300_refund_dust.txt evidence/verify-clients-t400_open_alone.txt evidence/verify-clients-t400_refund_bob.txt evidence/xark-version.txt fixtures/master.txt fixtures/pools.txt fixtures/ring.txt fixtures/roles.txt genesis/accounts.tsv genesis/programs.tsv genesis/validator-accounts/3TeRu8UfgdkNi3D8c9o6QntCtuEpoPMb2WDu1d7tmptw.json genesis/validator-accounts/3hwNJ1qc2xSaMeHtmE8L7MhYdRuUMkBpjbZRdiJFArQd.json genesis/validator-accounts/5nfm4XZA9V88fZmQ218AzM4kanToFX5Z7QGrXvTZqX33.json genesis/validator-accounts/5oEzAP4izB65uRm2yDAEf9oALGwHpWkDfyKb8zBY3euC.json genesis/validator-accounts/5sAHJgXjaUPK3X1YQWV9x2ZvaS9VVaS3ENzFCNE8nzDu.json genesis/validator-accounts/5w5aSyzkAmgYBcG3qop5EuLgpbMhAe7rnneuFkGjYKYc.json genesis/validator-accounts/6ZySCUmY6AVtwNwXSroAdcUAPCsbsoRYz8RQSvcusZQL.json genesis/validator-accounts/6j8W37jZH14euYAPdhDxkPyJWWjJY6LrQ87azHcNVDQJ.json genesis/validator-accounts/6zhxgpAn7bnvR4vgWHZK36Z75vH8zXZDdV7w9dRHqf4C.json genesis/validator-accounts/777pvSGe5LaBd9nCczvE2FXEauiwtfGJ5XRpjKyniGor.json genesis/validator-accounts/7momTbbWXDQkFjhxGcQMpDUHUfDr3jhvMq9JVefv42f3.json genesis/validator-accounts/7oSLkSMK7HoMoij4oj6hFLbrbJQ79RryHdjJqpc6YULs.json genesis/validator-accounts/8ZfKtzK7ZX8rtGhAqUDS4MVPT143o1FwKjw2aBwta8bE.json genesis/validator-accounts/AUwdNcUwqUeHScttGYKw9dEGboU6Lc8Ha2ij5VzZ6n2V.json genesis/validator-accounts/BSKUxf5FgrAbq27jtnyP2VBBVVDiNCHDi7zsdELDnEWK.json genesis/validator-accounts/CaM8DbtJ2mSecgaHYo9xeT7VSKq7AnaqEUm5p7e5LW4a.json genesis/validator-accounts/CiNmas621VuyofiDSrEPfTXHKrdZuB6jMKECyNiMpLXE.json genesis/validator-accounts/DKe1zpauK5NTSyrfeJGA4mA88iVRzRY7dv879TTFLTeB.json genesis/validator-accounts/EMhx6UQHJ8AXUtpCQNNtqpJNEsudPhv24QoeuKMRkNtU.json genesis/validator-accounts/EienwBSpsbAetT3RAAMzVA9rB5RHgCF7yTH7FFST6AK5.json genesis/validator-accounts/Ft3NfQqJASxPxAWeLhWb38v4Xie7Yw8kkMewhcR2hPKK.json genesis/validator-accounts/HimLMe3QvhmJeWxR8uaBx9Ca6B7CiyoNb5pTB5bevJHN.json genesis/validator-accounts/HojugfzQZNNZVX7Ln5JWTSVu6Z6VhyJTLsiJ7vV1a2HD.json host/Cargo.lock host/Cargo.toml host/src/bin/ghost-service.rs host/src/core.rs host/src/service.rs host/tests/signed_service.rs ledger/genesis.bin program/Cargo.lock program/Cargo.toml program/src/lib.rs reference/v50a/core.rs reference/v50a/ghost-service.rs reference/v50a/service.rs refund/Cargo.lock refund/Cargo.toml refund/rust-toolchain.toml refund/src/lib.rs refund/target/xark/ghost-amm-note-binding/circuit.xbc refund/target/xark/ghost-amm-note-binding/vk.bin sbf/ghost_atomic_cpi_gate.so snapshots/000-registration.ix.bin snapshots/000-registration.tx.bin snapshots/001-activation.ix.bin snapshots/001-activation.tx.bin snapshots/002-create_t300.ix.bin snapshots/002-create_t300.market.bin snapshots/002-create_t300.tx.bin snapshots/003-create_t200.ix.bin snapshots/003-create_t200.market.bin snapshots/003-create_t200.tx.bin snapshots/004-create_t400.ix.bin snapshots/004-create_t400.market.bin snapshots/004-create_t400.tx.bin snapshots/005-t200_lamport_of_a_stranger.ix.bin
snapshots/005-t200_lamport_of_a_stranger.tree.bin snapshots/005-t200_lamport_of_a_stranger.tx.bin snapshots/006-supply_t300.ix.bin snapshots/006-supply_t300.tree.bin snapshots/006-supply_t300.tx.bin snapshots/007-supply_t200.ix.bin snapshots/007-supply_t200.tree.bin snapshots/007-supply_t200.tx.bin snapshots/008-supply_t400.ix.bin snapshots/008-supply_t400.tree.bin snapshots/008-supply_t400.tx.bin snapshots/009-fund_alice.ix.bin snapshots/009-fund_alice.tree.bin snapshots/009-fund_alice.tx.bin snapshots/010-fund_carol.ix.bin snapshots/010-fund_carol.tree.bin snapshots/010-fund_carol.tx.bin snapshots/011-t300_open.begin.ix.bin snapshots/011-t300_open.begin.tx.bin snapshots/012-t300_open.write0.ix.bin snapshots/012-t300_open.write0.tx.bin snapshots/013-t300_open.door.ix.bin snapshots/013-t300_open.door.market.bin snapshots/013-t300_open.door.payload.bin snapshots/013-t300_open.door.tree.bin snapshots/013-t300_open.door.tx.bin snapshots/014-t300_buy_bob.ix.bin snapshots/014-t300_buy_bob.tree.bin snapshots/014-t300_buy_bob.tx.bin snapshots/015-tick01.begin.ix.bin snapshots/015-tick01.begin.tx.bin snapshots/016-tick01.write0.ix.bin snapshots/016-tick01.write0.tx.bin snapshots/017-tick01.door.ix.bin snapshots/017-tick01.door.market.bin snapshots/017-tick01.door.payload.bin snapshots/017-tick01.door.tree.bin snapshots/017-tick01.door.tx.bin snapshots/018-t300_buy_alice.ix.bin snapshots/018-t300_buy_alice.tree.bin snapshots/018-t300_buy_alice.tx.bin snapshots/019-tick03.begin.ix.bin snapshots/019-tick03.begin.tx.bin snapshots/020-tick03.write0.ix.bin snapshots/020-tick03.write0.tx.bin snapshots/021-tick03.door.ix.bin snapshots/021-tick03.door.market.bin snapshots/021-tick03.door.payload.bin snapshots/021-tick03.door.tree.bin snapshots/021-tick03.door.tx.bin snapshots/022-t300_buy_carol.ix.bin snapshots/022-t300_buy_carol.tree.bin snapshots/022-t300_buy_carol.tx.bin snapshots/023-t300_order_for_no_address.ix.bin snapshots/023-t300_order_for_no_address.tree.bin snapshots/023-t300_order_for_no_address.tx.bin snapshots/024-t300_order_for_a_dead_end.ix.bin snapshots/024-t300_order_for_a_dead_end.tree.bin snapshots/024-t300_order_for_a_dead_end.tx.bin snapshots/025-t300_dust_of_a_stranger.ix.bin snapshots/025-t300_dust_of_a_stranger.tree.bin snapshots/025-t300_dust_of_a_stranger.tx.bin snapshots/026-t300_sell_alice.ix.bin snapshots/026-t300_sell_alice.tree.bin snapshots/026-t300_sell_alice.tx.bin snapshots/027-t300_buy_bob_more.ix.bin snapshots/027-t300_buy_bob_more.tree.bin snapshots/027-t300_buy_bob_more.tx.bin snapshots/028-tick06b.begin.ix.bin snapshots/028-tick06b.begin.tx.bin snapshots/029-tick06b.write0.ix.bin snapshots/029-tick06b.write0.tx.bin snapshots/030-tick06b.door.ix.bin snapshots/030-tick06b.door.market.bin snapshots/030-tick06b.door.payload.bin snapshots/030-tick06b.door.tree.bin snapshots/030-tick06b.door.tx.bin snapshots/031-tick06.begin.ix.bin snapshots/031-tick06.begin.tx.bin snapshots/032-tick06.write0.ix.bin snapshots/032-tick06.write0.tx.bin snapshots/033-tick07.cancel0.ix.bin snapshots/033-tick07.cancel0.tx.bin snapshots/034-tick07.begin.ix.bin snapshots/034-tick07.begin.tx.bin snapshots/035-tick07.write0.ix.bin snapshots/035-tick07.write0.tx.bin snapshots/036-tick07.door.ix.bin snapshots/036-tick07.door.market.bin snapshots/036-tick07.door.payload.bin snapshots/036-tick07.door.tree.bin snapshots/036-tick07.door.tx.bin snapshots/037-tick09.begin.ix.bin snapshots/037-tick09.begin.tx.bin snapshots/038-tick09.write0.ix.bin snapshots/038-tick09.write0.tx.bin snapshots/039-tick09.door.ix.bin snapshots/039-tick09.door.market.bin snapshots/039-tick09.door.payload.bin snapshots/039-tick09.door.tree.bin snapshots/039-tick09.door.tx.bin snapshots/040-tick10.begin.ix.bin snapshots/040-tick10.begin.tx.bin snapshots/041-tick10.write0.ix.bin snapshots/041-tick10.write0.tx.bin snapshots/042-tick10.door.ix.bin snapshots/042-tick10.door.market.bin snapshots/042-tick10.door.payload.bin snapshots/042-tick10.door.tree.bin
snapshots/042-tick10.door.tx.bin snapshots/043-t300_refund_carol.begin.ix.bin snapshots/043-t300_refund_carol.begin.tx.bin snapshots/044-t300_refund_carol.door.ix.bin snapshots/044-t300_refund_carol.door.payload.bin snapshots/044-t300_refund_carol.door.tree.bin snapshots/044-t300_refund_carol.door.tx.bin snapshots/045-t300_buy_bob_to_graduation.ix.bin snapshots/045-t300_buy_bob_to_graduation.tree.bin snapshots/045-t300_buy_bob_to_graduation.tx.bin snapshots/046-tick12.begin.ix.bin snapshots/046-tick12.begin.tx.bin snapshots/047-tick13.cancel0.ix.bin snapshots/047-tick13.cancel0.tx.bin snapshots/048-tick13.begin.ix.bin snapshots/048-tick13.begin.tx.bin snapshots/049-tick13.write0.ix.bin snapshots/049-tick13.write0.tx.bin snapshots/050-tick13.door.ix.bin snapshots/050-tick13.door.market.bin snapshots/050-tick13.door.payload.bin snapshots/050-tick13.door.tree.bin snapshots/050-tick13.door.tx.bin snapshots/051-t200_buy_bob.ix.bin snapshots/051-t200_buy_bob.tree.bin snapshots/051-t200_buy_bob.tx.bin snapshots/052-t300_pool_buy_alice.ix.bin snapshots/052-t300_pool_buy_alice.tree.bin snapshots/052-t300_pool_buy_alice.tx.bin snapshots/053-tick15.begin.ix.bin snapshots/053-tick15.begin.tx.bin snapshots/054-tick15.write0.ix.bin snapshots/054-tick15.write0.tx.bin snapshots/055-t300_refund_dust.begin.ix.bin snapshots/055-t300_refund_dust.begin.tx.bin snapshots/056-t300_refund_dust.door.ix.bin snapshots/056-t300_refund_dust.door.payload.bin snapshots/056-t300_refund_dust.door.tree.bin snapshots/056-t300_refund_dust.door.tx.bin snapshots/057-tick16.cancel0.ix.bin snapshots/057-tick16.cancel0.tx.bin snapshots/058-tick16.begin.ix.bin snapshots/058-tick16.begin.tx.bin snapshots/059-tick16.write0.ix.bin snapshots/059-tick16.write0.tx.bin snapshots/060-tick16.door.ix.bin snapshots/060-tick16.door.market.bin snapshots/060-tick16.door.payload.bin snapshots/060-tick16.door.tree.bin snapshots/060-tick16.door.tx.bin snapshots/061-t200_open.begin.ix.bin snapshots/061-t200_open.begin.tx.bin snapshots/062-t200_open.write0.ix.bin snapshots/062-t200_open.write0.tx.bin snapshots/063-t200_open.door.ix.bin snapshots/063-t200_open.door.market.bin snapshots/063-t200_open.door.payload.bin snapshots/063-t200_open.door.tree.bin snapshots/063-t200_open.door.tx.bin snapshots/064-tick17.begin.ix.bin snapshots/064-tick17.begin.tx.bin snapshots/065-tick17.write0.ix.bin snapshots/065-tick17.write0.tx.bin snapshots/066-tick17.door.ix.bin snapshots/066-tick17.door.market.bin snapshots/066-tick17.door.payload.bin snapshots/066-tick17.door.tree.bin snapshots/066-tick17.door.tx.bin snapshots/067-t300_pool_sell_bob.ix.bin snapshots/067-t300_pool_sell_bob.tree.bin snapshots/067-t300_pool_sell_bob.tx.bin snapshots/068-t300_pool_sell_alice.ix.bin snapshots/068-t300_pool_sell_alice.tree.bin snapshots/068-t300_pool_sell_alice.tx.bin snapshots/069-tick19.begin.ix.bin snapshots/069-tick19.begin.tx.bin snapshots/070-tick19.write0.ix.bin snapshots/070-tick19.write0.tx.bin snapshots/071-tick19.door.ix.bin snapshots/071-tick19.door.market.bin snapshots/071-tick19.door.payload.bin snapshots/071-tick19.door.tree.bin snapshots/071-tick19.door.tx.bin snapshots/072-t400_open_alone.begin.ix.bin snapshots/072-t400_open_alone.begin.tx.bin snapshots/073-t400_open_alone.write0.ix.bin snapshots/073-t400_open_alone.write0.tx.bin snapshots/074-t400_open_alone.door.ix.bin snapshots/074-t400_open_alone.door.market.bin snapshots/074-t400_open_alone.door.payload.bin snapshots/074-t400_open_alone.door.tree.bin snapshots/074-t400_open_alone.door.tx.bin snapshots/075-t400_buy_bob.ix.bin snapshots/075-t400_buy_bob.tree.bin snapshots/075-t400_buy_bob.tx.bin snapshots/076-tick20.begin.ix.bin snapshots/076-tick20.begin.tx.bin snapshots/077-tick20.write0.ix.bin snapshots/077-tick20.write0.tx.bin snapshots/078-tick20.door.ix.bin snapshots/078-tick20.door.market.bin snapshots/078-tick20.door.payload.bin snapshots/078-tick20.door.tree.bin snapshots/078-tick20.door.tx.bin snapshots/079-t300_buy_alice_late.ix.bin
snapshots/079-t300_buy_alice_late.tree.bin snapshots/079-t300_buy_alice_late.tx.bin snapshots/080-t300_buy_bob_low.ix.bin snapshots/080-t300_buy_bob_low.tree.bin snapshots/080-t300_buy_bob_low.tx.bin snapshots/081-t300_refund_alice.begin.ix.bin snapshots/081-t300_refund_alice.begin.tx.bin snapshots/082-t300_refund_alice.door.ix.bin snapshots/082-t300_refund_alice.door.payload.bin snapshots/082-t300_refund_alice.door.tree.bin snapshots/082-t300_refund_alice.door.tx.bin snapshots/083-t300_refund_bob.begin.ix.bin snapshots/083-t300_refund_bob.begin.tx.bin snapshots/084-t300_refund_bob.door.ix.bin snapshots/084-t300_refund_bob.door.payload.bin snapshots/084-t300_refund_bob.door.tree.bin snapshots/084-t300_refund_bob.door.tx.bin snapshots/085-t400_refund_bob.begin.ix.bin snapshots/085-t400_refund_bob.begin.tx.bin snapshots/086-t400_refund_bob.door.ix.bin snapshots/086-t400_refund_bob.door.payload.bin snapshots/086-t400_refund_bob.door.tree.bin snapshots/086-t400_refund_bob.door.tx.bin snapshots/087-t300_pool_buy_carol.ix.bin snapshots/087-t300_pool_buy_carol.tree.bin snapshots/087-t300_pool_buy_carol.tx.bin snapshots/088-tick22.begin.ix.bin snapshots/088-tick22.begin.tx.bin snapshots/089-tick22.write0.ix.bin snapshots/089-tick22.write0.tx.bin snapshots/090-tick22.door.ix.bin snapshots/090-tick22.door.market.bin snapshots/090-tick22.door.payload.bin snapshots/090-tick22.door.tree.bin snapshots/090-tick22.door.tx.bin snapshots/accounts.tsv snapshots/activation.ring.bin snapshots/addresses.tsv snapshots/final-t200.market.bin snapshots/final-t300.market.bin snapshots/final-t400.market.bin snapshots/final.tree.bin snapshots/instructions.tsv snapshots/lamports.tsv snapshots/leaves.tsv snapshots/notes.tsv snapshots/records.tsv snapshots/refusals.tsv snapshots/refused-t200_open_late.begin.ix.bin snapshots/refused-t200_open_late.begin.tx.bin snapshots/refused-tick06.door.ix.bin snapshots/refused-tick06.door.tx.bin snapshots/refused-tick15.door.ix.bin snapshots/refused-tick15.door.tx.bin snapshots/registration.ring.bin snapshots/script.tsv snapshots/timing.tsv snapshots/tokens.tsv spp.so token.so tools/xark verifier/Cargo.toml verifier/market.verifying_key.solana.bin verifier/refund.verifying_key.solana.bin verifier/src/lib.rs work/clients/t300_refund_alice.export/Cargo.toml work/clients/t300_refund_alice.export/README.md work/clients/t300_refund_alice.export/instruction_data.bin work/clients/t300_refund_alice.export/proof.solana.bin work/clients/t300_refund_alice.export/public_inputs.solana.bin work/clients/t300_refund_alice.export/src/lib.rs work/clients/t300_refund_alice.export/verifying_key.solana.bin work/clients/t300_refund_alice.proof/proof.bin work/clients/t300_refund_alice.proof/public_inputs.bin work/clients/t300_refund_bob.export/Cargo.toml work/clients/t300_refund_bob.export/README.md work/clients/t300_refund_bob.export/instruction_data.bin work/clients/t300_refund_bob.export/proof.solana.bin work/clients/t300_refund_bob.export/public_inputs.solana.bin work/clients/t300_refund_bob.export/src/lib.rs work/clients/t300_refund_bob.export/verifying_key.solana.bin work/clients/t300_refund_bob.proof/proof.bin work/clients/t300_refund_bob.proof/public_inputs.bin work/clients/t300_refund_carol.export/Cargo.toml work/clients/t300_refund_carol.export/README.md work/clients/t300_refund_carol.export/instruction_data.bin work/clients/t300_refund_carol.export/proof.solana.bin work/clients/t300_refund_carol.export/public_inputs.solana.bin work/clients/t300_refund_carol.export/src/lib.rs work/clients/t300_refund_carol.export/verifying_key.solana.bin work/clients/t300_refund_carol.proof/proof.bin work/clients/t300_refund_carol.proof/public_inputs.bin work/clients/t300_refund_dust.export/Cargo.toml work/clients/t300_refund_dust.export/README.md work/clients/t300_refund_dust.export/instruction_data.bin work/clients/t300_refund_dust.export/proof.solana.bin work/clients/t300_refund_dust.export/public_inputs.solana.bin
work/clients/t300_refund_dust.export/src/lib.rs work/clients/t300_refund_dust.export/verifying_key.solana.bin work/clients/t300_refund_dust.proof/proof.bin work/clients/t300_refund_dust.proof/public_inputs.bin work/clients/t400_open_alone.export/Cargo.toml work/clients/t400_open_alone.export/README.md work/clients/t400_open_alone.export/instruction_data.bin work/clients/t400_open_alone.export/proof.solana.bin work/clients/t400_open_alone.export/public_inputs.solana.bin work/clients/t400_open_alone.export/src/lib.rs work/clients/t400_open_alone.export/verifying_key.solana.bin work/clients/t400_open_alone.proof/proof.bin work/clients/t400_open_alone.proof/public_inputs.bin work/clients/t400_refund_bob.export/Cargo.toml work/clients/t400_refund_bob.export/README.md work/clients/t400_refund_bob.export/instruction_data.bin work/clients/t400_refund_bob.export/proof.solana.bin work/clients/t400_refund_bob.export/public_inputs.solana.bin work/clients/t400_refund_bob.export/src/lib.rs work/clients/t400_refund_bob.export/verifying_key.solana.bin work/clients/t400_refund_bob.proof/proof.bin work/clients/t400_refund_bob.proof/public_inputs.bin work/service-a/addresses.txt work/service-a/claims.txt
'''.split())
assert len(fixed)==439 and hashlib.sha256('\n'.join(sorted(fixed)).encode()).hexdigest()=='0e963db472f42362d6382bc68a5d01bfa82f7d49f4693b23205661b550706445','the files the V51A gate writes under names that are the same on every machine'
# Every application proof the service made in that run is kept under a name that ends with the slot the service
# was told when it made it. The slots are the validator's and differ from run to run. Without the slot, the names
# and how many there are of each do not: eighteen proofs, each as nine files in the work folder of the copy that
# made it and the line of the circuit tool that verified it again. Three were made twice, for another slot: a
# delivery that was stopped, one whose door was lost, and an opening that came too late.
PROVED={'service-a':{'claim-47474747-creator-v5':1,'claim-47474747-platform-v6':1,'fill-11-v1':1,'fill-15-v2':1,'fill-25-v4':1,'fill-26-v3':1,'fill-40-v7':2,'fill-45-v1':1,'fill-46-v8':2,'fill-57-v9':1,'fill-58-v10':1,'fill-74-v11':1,'open-47474747':1,'open-48484848':2},'service-b':{'fill-26-v3':1}}
PARTS=['.export/Cargo.toml','.export/README.md','.export/instruction_data.bin','.export/proof.solana.bin','.export/public_inputs.solana.bin','.export/src/lib.rs','.export/verifying_key.solana.bin','.proof/proof.bin','.proof/public_inputs.bin']
t1=manifest(v51a,'v51a-results.sha256',fixed,False);met={}
for n in sorted(set(t1)-fixed):
    m=re.fullmatch(r'evidence/verify-(service-[ab])-([a-z0-9-]+)-s(\d+)\.txt',n) or re.fullmatch(r'work/(service-[ab])/([a-z0-9-]+)-s(\d+)(\.(?:export|proof)/.+)',n);assert m,n
    met.setdefault(m.group(1),{}).setdefault(m.group(2),{}).setdefault(m.group(3),set()).add(m.group(4) if m.lastindex==4 else 'verify')
assert {w:{b:len(v) for b,v in x.items()} for w,x in met.items()}==PROVED and all(parts==set(PARTS)|{'verify'} for x in met.values() for v in x.values() for parts in v.values()),'the proofs the service of V51A made: which, how many, and each whole'
assert len(t1)==439+10*18,'V51A: 619 files'
for n,h in {'host/src/core.rs':'1929751252319c25191fd127d1afdb1ff51f030684a199dd2d49eb7147bfeefb','host/src/service.rs':'683f672c4a45b6433e04505e9f50e725fceb07bd80e551791196b34a3abdd847','host/src/bin/ghost-service.rs':'b3b248d2020aa9e8ab5b3f7ff714755b7bce97394b3c6718b4f9c66ee0215c44','host/tests/signed_service.rs':'d14c94990e6da68bebd7cce03391e7902be8cc80da86cfd3999f5cabcddca1d3','bridge.py':'b8c7c4ae4d63e97dd3d3c48f5d384fbd741346f88b42c8ebbb942cc078eb2144','check.py':'478d8e3ebbcf31682169ce601a5cf91a45fd811e627d224923ce7aaf3b576cb8','SIGNED-SERVICE.md':'dbe3c36ffa5dec0026c0869cec7cb290e2c94036b595dee10f462bebd597d5d9'}.items(): assert t1[n]==h,n
for n in ['circuit/Cargo.toml','circuit/Cargo.lock','circuit/rust-toolchain.toml','circuit/src/lib.rs','refund/Cargo.toml','refund/Cargo.lock','refund/rust-toolchain.toml','refund/src/lib.rs','MARKET-DOOR.md','MARKET-PROGRAM.md','MARKET-SERVICE.md','host/Cargo.toml','host/Cargo.lock',
          'program/Cargo.toml','program/Cargo.lock','program/src/lib.rs','verifier/Cargo.toml','verifier/src/lib.rs','verifier/market.verifying_key.solana.bin','verifier/refund.verifying_key.solana.bin','sbf/ghost_atomic_cpi_gate.so','spp.so','token.so','tools/xark',
          K49+'circuit.xbc',K49+'vk.bin',R49+'circuit.xbc',R49+'vk.bin']: assert t1[n]==s1[n],n
for n,o in (('reference/v50a/core.rs','host/src/core.rs'),('reference/v50a/service.rs','host/src/service.rs'),('reference/v50a/ghost-service.rs','host/src/bin/ghost-service.rs')): assert t1[n]==s1[o],n
assert t1['host/src/bin/ghost-service.rs']==s1['host/src/bin/ghost-service.rs'],'V51A: the service binary of V50A'
assert (v51a/'evidence/program.sha256').read_text()==f"{t1['sbf/ghost_atomic_cpi_gate.so']}  sbf/ghost_atomic_cpi_gate.so\n",'V51A record of the program it ran: the one V49B built'
assert (v51a/'evidence/circuit.sha256').read_text()==''.join(f"{t1[x]}  {x}\n" for x in (K49+'circuit.xbc',K49+'vk.bin',R49+'circuit.xbc',R49+'vk.bin')),'V51A circuit and key records'
assert (v51a/'evidence/ledger-genesis.sha256').read_text()==f"{t1['ledger/genesis.bin']}  ledger/genesis.bin\n",'V51A record of the genesis of its ledger'
assert (v51a/'evidence/prior-paths.txt').read_text().splitlines()==[str(x) for x in (p,b,s,t,u,r,g,v46d1,v46d2,v46d3,v46d4,v46d5,v46e1,v47a,v49a,v49b,v50a)],'V51A prior paths'
qt=json.loads((v51a/'evidence/gate-status.json').read_text())
assert qt['release']=='BLOCKED' and qt['suite_revision']=='V51A' and qt['signed_ledger_run']=='PASSED_LOCAL_VALIDATOR_SEEDED_KEYS' and qt['independent_audit']==qt['production_ceremony']=='NOT_PERFORMED','V51A status'
assert qt['program_sha256']==t1['sbf/ghost_atomic_cpi_gate.so'] and qt['program']=='the one V49B sealed, unchanged' and qt['validator_version']=='4.3.2' and qt['genesis_hash']==t1['ledger/genesis.bin'] and qt['ticks_per_slot'] in (64,128,256,512) and qt['all_final'] is True,'V51A status: the program and the ledger'
assert tuple(qt[k] for k in ('markets','turns','service_starts','answers_predicted_here','transactions','transactions_that_succeeded','leaves','roots','hidden_values_found_in_the_clear'))==(3,24,4,102,94,91,79,43,0),'V51A status counts'
assert sorted(qt['transactions_that_failed_on_the_ledger'].items())==[('t200_open_late.begin','Err(Custom(7422))'),('tick06.door','Err(Custom(7435))'),('tick15.door','Err(Custom(7421))')],'V51A status: what failed on the ledger'
assert 'GHOST V51A SIGNED SERVICE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (v51a/'evidence/postcheck.txt').read_text(),'V51A checker verdict'
assert re.search(r'^GHOST V51A SIGNED SERVICE RAN markets=3 run_by_the_service=2 run_by_their_creator=1 service_starts=4 turns=24 orders=15 filled=10 paid_back=5 market_doors=15 deposits=15 pool_proofs_of_the_clients=14 failed_on_the_ledger=3 leaves=79 history=43 instructions=91 transactions=94 final=94 first_slot=\d+ last_slot=\d+$',(v51a/'evidence/service-run.txt').read_text(),re.M),'V51A run log'
# V52A: one transaction a delivery. Revision 6 of the program, built on this machine: revision 5 and two doors that
# carry their payload; the test and the checker V49B sealed, passed again on it; and the run of V51A with every
# transaction in version 1. This gate takes from it everything it runs but the changes it lists: the program -- the
# file V52A built, with its source and its build manifests --, the service and the common code (kept beside the
# changed files, so that the checker can say what changed), the verifier crate and the two keys inside the program,
# the two relation sources with their notes, the two circuits and the two verifying keys (the builds of this gate
# must give them again), the pool and token programs, the circuit tool and the build manifests. Its candidate holds
# exactly the files that gate writes: no more, no fewer. Most have the same name on every machine.
fixed=set('''
DO_NOT_DEPLOY.txt MARKET-DOOR.md MARKET-PROGRAM.md MARKET-SERVICE.md ONE-TRANSACTION.md SIGNED-SERVICE.md bridge.py check.py circuit/Cargo.lock circuit/Cargo.toml circuit/rust-toolchain.toml circuit/src/lib.rs circuit/target/xark/ghost-amm-note-binding/circuit.xbc circuit/target/xark/ghost-amm-note-binding/vk.bin evidence/bridge.txt evidence/build-circuit.txt evidence/build-refund.txt evidence/build-sbf.txt evidence/circuit.sha256 evidence/gate-status.json evidence/genesis.txt evidence/ledger-genesis.sha256 evidence/ledger.txt evidence/postcheck.txt evidence/prior-paths.txt evidence/program.sha256 evidence/service-a.stderr.txt evidence/service-b.stderr.txt evidence/service-run.txt evidence/setup-refund.txt evidence/setup.txt evidence/sources.sha256 evidence/validator-version.txt evidence/validator.json evidence/validator.stdout.txt evidence/validator.txt evidence/verify-clients-t300_refund_alice.txt evidence/verify-clients-t300_refund_bob.txt evidence/verify-clients-t300_refund_carol.txt evidence/verify-clients-t300_refund_dust.txt evidence/verify-clients-t300_sell_alice_back.txt evidence/verify-clients-t400_open_alone.txt evidence/verify-clients-t400_refund_bob.txt evidence/xark-version.txt fixtures/master.txt fixtures/pools.txt fixtures/ring.txt fixtures/roles.txt genesis/accounts.tsv genesis/programs.tsv genesis/validator-accounts/3TeRu8UfgdkNi3D8c9o6QntCtuEpoPMb2WDu1d7tmptw.json genesis/validator-accounts/3hwNJ1qc2xSaMeHtmE8L7MhYdRuUMkBpjbZRdiJFArQd.json genesis/validator-accounts/5nfm4XZA9V88fZmQ218AzM4kanToFX5Z7QGrXvTZqX33.json genesis/validator-accounts/5oEzAP4izB65uRm2yDAEf9oALGwHpWkDfyKb8zBY3euC.json genesis/validator-accounts/5sAHJgXjaUPK3X1YQWV9x2ZvaS9VVaS3ENzFCNE8nzDu.json genesis/validator-accounts/5w5aSyzkAmgYBcG3qop5EuLgpbMhAe7rnneuFkGjYKYc.json genesis/validator-accounts/6ZySCUmY6AVtwNwXSroAdcUAPCsbsoRYz8RQSvcusZQL.json genesis/validator-accounts/6j8W37jZH14euYAPdhDxkPyJWWjJY6LrQ87azHcNVDQJ.json genesis/validator-accounts/6zhxgpAn7bnvR4vgWHZK36Z75vH8zXZDdV7w9dRHqf4C.json genesis/validator-accounts/777pvSGe5LaBd9nCczvE2FXEauiwtfGJ5XRpjKyniGor.json genesis/validator-accounts/7momTbbWXDQkFjhxGcQMpDUHUfDr3jhvMq9JVefv42f3.json genesis/validator-accounts/7oSLkSMK7HoMoij4oj6hFLbrbJQ79RryHdjJqpc6YULs.json genesis/validator-accounts/8ZfKtzK7ZX8rtGhAqUDS4MVPT143o1FwKjw2aBwta8bE.json genesis/validator-accounts/AUwdNcUwqUeHScttGYKw9dEGboU6Lc8Ha2ij5VzZ6n2V.json genesis/validator-accounts/BSKUxf5FgrAbq27jtnyP2VBBVVDiNCHDi7zsdELDnEWK.json genesis/validator-accounts/CaM8DbtJ2mSecgaHYo9xeT7VSKq7AnaqEUm5p7e5LW4a.json genesis/validator-accounts/CiNmas621VuyofiDSrEPfTXHKrdZuB6jMKECyNiMpLXE.json genesis/validator-accounts/DKe1zpauK5NTSyrfeJGA4mA88iVRzRY7dv879TTFLTeB.json genesis/validator-accounts/EMhx6UQHJ8AXUtpCQNNtqpJNEsudPhv24QoeuKMRkNtU.json genesis/validator-accounts/EienwBSpsbAetT3RAAMzVA9rB5RHgCF7yTH7FFST6AK5.json genesis/validator-accounts/Ft3NfQqJASxPxAWeLhWb38v4Xie7Yw8kkMewhcR2hPKK.json genesis/validator-accounts/HimLMe3QvhmJeWxR8uaBx9Ca6B7CiyoNb5pTB5bevJHN.json genesis/validator-accounts/HojugfzQZNNZVX7Ln5JWTSVu6Z6VhyJTLsiJ7vV1a2HD.json host/Cargo.lock host/Cargo.toml host/src/bin/ghost-service.rs host/src/core.rs host/src/service.rs host/tests/market_ring.rs host/tests/signed_service.rs ledger/genesis.bin program/Cargo.lock program/Cargo.toml program/src/lib.rs reference/v49b/lib.rs reference/v51a/core.rs reference/v51a/ghost-service.rs reference/v51a/service.rs refund/Cargo.lock refund/Cargo.toml refund/rust-toolchain.toml refund/src/lib.rs refund/target/xark/ghost-amm-note-binding/circuit.xbc refund/target/xark/ghost-amm-note-binding/vk.bin regression/check.py regression/evidence/export-t200_buy.txt regression/evidence/export-t200_open.txt regression/evidence/export-t200_sell_all.txt regression/evidence/export-t300_buy_a.txt regression/evidence/export-t300_buy_b.txt regression/evidence/export-t300_buy_to_graduation.txt regression/evidence/export-t300_claim_creator.txt
regression/evidence/export-t300_claim_creator_again.txt regression/evidence/export-t300_claim_platform.txt regression/evidence/export-t300_open.txt regression/evidence/export-t300_pool_buy.txt regression/evidence/export-t300_pool_sell.txt regression/evidence/export-t300_refund_buy.txt regression/evidence/export-t300_refund_of_a_filled_order.txt regression/evidence/export-t300_refund_sell.txt regression/evidence/export-t300_sell_a.txt regression/evidence/export-t400_buy.txt regression/evidence/export-t400_open.txt regression/evidence/export-t400_sell_all.txt regression/evidence/gate-status.json regression/evidence/ledger-run.txt regression/evidence/plan.txt regression/evidence/postcheck.txt regression/evidence/prove-t200_buy.txt regression/evidence/prove-t200_open.txt regression/evidence/prove-t200_sell_all.txt regression/evidence/prove-t300_buy_a.txt regression/evidence/prove-t300_buy_b.txt regression/evidence/prove-t300_buy_to_graduation.txt regression/evidence/prove-t300_claim_creator.txt regression/evidence/prove-t300_claim_creator_again.txt regression/evidence/prove-t300_claim_platform.txt regression/evidence/prove-t300_open.txt regression/evidence/prove-t300_pool_buy.txt regression/evidence/prove-t300_pool_sell.txt regression/evidence/prove-t300_refund_buy.txt regression/evidence/prove-t300_refund_of_a_filled_order.txt regression/evidence/prove-t300_refund_sell.txt regression/evidence/prove-t300_sell_a.txt regression/evidence/prove-t400_buy.txt regression/evidence/prove-t400_open.txt regression/evidence/prove-t400_sell_all.txt regression/evidence/verify-t200_buy.txt regression/evidence/verify-t200_open.txt regression/evidence/verify-t200_sell_all.txt regression/evidence/verify-t300_buy_a.txt regression/evidence/verify-t300_buy_b.txt regression/evidence/verify-t300_buy_to_graduation.txt regression/evidence/verify-t300_claim_creator.txt regression/evidence/verify-t300_claim_creator_again.txt regression/evidence/verify-t300_claim_platform.txt regression/evidence/verify-t300_open.txt regression/evidence/verify-t300_pool_buy.txt regression/evidence/verify-t300_pool_sell.txt regression/evidence/verify-t300_refund_buy.txt regression/evidence/verify-t300_refund_of_a_filled_order.txt regression/evidence/verify-t300_refund_sell.txt regression/evidence/verify-t300_sell_a.txt regression/evidence/verify-t400_buy.txt regression/evidence/verify-t400_open.txt regression/evidence/verify-t400_sell_all.txt regression/export/t200_buy/Cargo.toml regression/export/t200_buy/README.md regression/export/t200_buy/instruction_data.bin regression/export/t200_buy/proof.solana.bin regression/export/t200_buy/public_inputs.solana.bin regression/export/t200_buy/src/lib.rs regression/export/t200_buy/verifying_key.solana.bin regression/export/t200_open/Cargo.toml regression/export/t200_open/README.md regression/export/t200_open/instruction_data.bin regression/export/t200_open/proof.solana.bin regression/export/t200_open/public_inputs.solana.bin regression/export/t200_open/src/lib.rs regression/export/t200_open/verifying_key.solana.bin regression/export/t200_sell_all/Cargo.toml regression/export/t200_sell_all/README.md regression/export/t200_sell_all/instruction_data.bin regression/export/t200_sell_all/proof.solana.bin regression/export/t200_sell_all/public_inputs.solana.bin regression/export/t200_sell_all/src/lib.rs regression/export/t200_sell_all/verifying_key.solana.bin regression/export/t300_buy_a/Cargo.toml regression/export/t300_buy_a/README.md regression/export/t300_buy_a/instruction_data.bin regression/export/t300_buy_a/proof.solana.bin regression/export/t300_buy_a/public_inputs.solana.bin regression/export/t300_buy_a/src/lib.rs regression/export/t300_buy_a/verifying_key.solana.bin regression/export/t300_buy_b/Cargo.toml regression/export/t300_buy_b/README.md regression/export/t300_buy_b/instruction_data.bin regression/export/t300_buy_b/proof.solana.bin regression/export/t300_buy_b/public_inputs.solana.bin regression/export/t300_buy_b/src/lib.rs
regression/export/t300_buy_b/verifying_key.solana.bin regression/export/t300_buy_to_graduation/Cargo.toml regression/export/t300_buy_to_graduation/README.md regression/export/t300_buy_to_graduation/instruction_data.bin regression/export/t300_buy_to_graduation/proof.solana.bin regression/export/t300_buy_to_graduation/public_inputs.solana.bin regression/export/t300_buy_to_graduation/src/lib.rs regression/export/t300_buy_to_graduation/verifying_key.solana.bin regression/export/t300_claim_creator/Cargo.toml regression/export/t300_claim_creator/README.md regression/export/t300_claim_creator/instruction_data.bin regression/export/t300_claim_creator/proof.solana.bin regression/export/t300_claim_creator/public_inputs.solana.bin regression/export/t300_claim_creator/src/lib.rs regression/export/t300_claim_creator/verifying_key.solana.bin regression/export/t300_claim_creator_again/Cargo.toml regression/export/t300_claim_creator_again/README.md regression/export/t300_claim_creator_again/instruction_data.bin regression/export/t300_claim_creator_again/proof.solana.bin regression/export/t300_claim_creator_again/public_inputs.solana.bin regression/export/t300_claim_creator_again/src/lib.rs regression/export/t300_claim_creator_again/verifying_key.solana.bin regression/export/t300_claim_platform/Cargo.toml regression/export/t300_claim_platform/README.md regression/export/t300_claim_platform/instruction_data.bin regression/export/t300_claim_platform/proof.solana.bin regression/export/t300_claim_platform/public_inputs.solana.bin regression/export/t300_claim_platform/src/lib.rs regression/export/t300_claim_platform/verifying_key.solana.bin regression/export/t300_open/Cargo.toml regression/export/t300_open/README.md regression/export/t300_open/instruction_data.bin regression/export/t300_open/proof.solana.bin regression/export/t300_open/public_inputs.solana.bin regression/export/t300_open/src/lib.rs regression/export/t300_open/verifying_key.solana.bin regression/export/t300_pool_buy/Cargo.toml regression/export/t300_pool_buy/README.md regression/export/t300_pool_buy/instruction_data.bin regression/export/t300_pool_buy/proof.solana.bin regression/export/t300_pool_buy/public_inputs.solana.bin regression/export/t300_pool_buy/src/lib.rs regression/export/t300_pool_buy/verifying_key.solana.bin regression/export/t300_pool_sell/Cargo.toml regression/export/t300_pool_sell/README.md regression/export/t300_pool_sell/instruction_data.bin regression/export/t300_pool_sell/proof.solana.bin regression/export/t300_pool_sell/public_inputs.solana.bin regression/export/t300_pool_sell/src/lib.rs regression/export/t300_pool_sell/verifying_key.solana.bin regression/export/t300_refund_buy/Cargo.toml regression/export/t300_refund_buy/README.md regression/export/t300_refund_buy/instruction_data.bin regression/export/t300_refund_buy/proof.solana.bin regression/export/t300_refund_buy/public_inputs.solana.bin regression/export/t300_refund_buy/src/lib.rs regression/export/t300_refund_buy/verifying_key.solana.bin regression/export/t300_refund_of_a_filled_order/Cargo.toml regression/export/t300_refund_of_a_filled_order/README.md regression/export/t300_refund_of_a_filled_order/instruction_data.bin regression/export/t300_refund_of_a_filled_order/proof.solana.bin regression/export/t300_refund_of_a_filled_order/public_inputs.solana.bin regression/export/t300_refund_of_a_filled_order/src/lib.rs regression/export/t300_refund_of_a_filled_order/verifying_key.solana.bin regression/export/t300_refund_sell/Cargo.toml regression/export/t300_refund_sell/README.md regression/export/t300_refund_sell/instruction_data.bin regression/export/t300_refund_sell/proof.solana.bin regression/export/t300_refund_sell/public_inputs.solana.bin regression/export/t300_refund_sell/src/lib.rs regression/export/t300_refund_sell/verifying_key.solana.bin regression/export/t300_sell_a/Cargo.toml regression/export/t300_sell_a/README.md regression/export/t300_sell_a/instruction_data.bin
regression/export/t300_sell_a/proof.solana.bin regression/export/t300_sell_a/public_inputs.solana.bin regression/export/t300_sell_a/src/lib.rs regression/export/t300_sell_a/verifying_key.solana.bin regression/export/t400_buy/Cargo.toml regression/export/t400_buy/README.md regression/export/t400_buy/instruction_data.bin regression/export/t400_buy/proof.solana.bin regression/export/t400_buy/public_inputs.solana.bin regression/export/t400_buy/src/lib.rs regression/export/t400_buy/verifying_key.solana.bin regression/export/t400_open/Cargo.toml regression/export/t400_open/README.md regression/export/t400_open/instruction_data.bin regression/export/t400_open/proof.solana.bin regression/export/t400_open/public_inputs.solana.bin regression/export/t400_open/src/lib.rs regression/export/t400_open/verifying_key.solana.bin regression/export/t400_sell_all/Cargo.toml regression/export/t400_sell_all/README.md regression/export/t400_sell_all/instruction_data.bin regression/export/t400_sell_all/proof.solana.bin regression/export/t400_sell_all/public_inputs.solana.bin regression/export/t400_sell_all/src/lib.rs regression/export/t400_sell_all/verifying_key.solana.bin regression/fixtures/economics.txt regression/fixtures/extra.txt regression/fixtures/operations.txt regression/fixtures/orders.txt regression/fixtures/pool-keys.txt regression/fixtures/pools.txt regression/fixtures/refunds.txt regression/fixtures/ring.txt regression/fixtures/roles.txt regression/fixtures/schedule.txt regression/fixtures/t200_buy.json regression/fixtures/t200_buy.public.le regression/fixtures/t200_open.json regression/fixtures/t200_open.public.le regression/fixtures/t200_sell_all.json regression/fixtures/t200_sell_all.public.le regression/fixtures/t300_buy_a.json regression/fixtures/t300_buy_a.public.le regression/fixtures/t300_buy_b.json regression/fixtures/t300_buy_b.public.le regression/fixtures/t300_buy_to_graduation.json regression/fixtures/t300_buy_to_graduation.public.le regression/fixtures/t300_claim_creator.json regression/fixtures/t300_claim_creator.public.le regression/fixtures/t300_claim_creator_again.json regression/fixtures/t300_claim_creator_again.public.le regression/fixtures/t300_claim_platform.json regression/fixtures/t300_claim_platform.public.le regression/fixtures/t300_open.json regression/fixtures/t300_open.public.le regression/fixtures/t300_pool_buy.json regression/fixtures/t300_pool_buy.public.le regression/fixtures/t300_pool_sell.json regression/fixtures/t300_pool_sell.public.le regression/fixtures/t300_refund_buy.json regression/fixtures/t300_refund_buy.public.le regression/fixtures/t300_refund_of_a_filled_order.json regression/fixtures/t300_refund_of_a_filled_order.public.le regression/fixtures/t300_refund_sell.json regression/fixtures/t300_refund_sell.public.le regression/fixtures/t300_sell_a.json regression/fixtures/t300_sell_a.public.le regression/fixtures/t400_buy.json regression/fixtures/t400_buy.public.le regression/fixtures/t400_open.json regression/fixtures/t400_open.public.le regression/fixtures/t400_sell_all.json regression/fixtures/t400_sell_all.public.le regression/program/src/lib.rs regression/proofs/t200_buy/proof.bin regression/proofs/t200_buy/public_inputs.bin regression/proofs/t200_open/proof.bin regression/proofs/t200_open/public_inputs.bin regression/proofs/t200_sell_all/proof.bin regression/proofs/t200_sell_all/public_inputs.bin regression/proofs/t300_buy_a/proof.bin regression/proofs/t300_buy_a/public_inputs.bin regression/proofs/t300_buy_b/proof.bin regression/proofs/t300_buy_b/public_inputs.bin regression/proofs/t300_buy_to_graduation/proof.bin regression/proofs/t300_buy_to_graduation/public_inputs.bin regression/proofs/t300_claim_creator/proof.bin regression/proofs/t300_claim_creator/public_inputs.bin regression/proofs/t300_claim_creator_again/proof.bin regression/proofs/t300_claim_creator_again/public_inputs.bin regression/proofs/t300_claim_platform/proof.bin regression/proofs/t300_claim_platform/public_inputs.bin
regression/proofs/t300_open/proof.bin regression/proofs/t300_open/public_inputs.bin regression/proofs/t300_pool_buy/proof.bin regression/proofs/t300_pool_buy/public_inputs.bin regression/proofs/t300_pool_sell/proof.bin regression/proofs/t300_pool_sell/public_inputs.bin regression/proofs/t300_refund_buy/proof.bin regression/proofs/t300_refund_buy/public_inputs.bin regression/proofs/t300_refund_of_a_filled_order/proof.bin regression/proofs/t300_refund_of_a_filled_order/public_inputs.bin regression/proofs/t300_refund_sell/proof.bin regression/proofs/t300_refund_sell/public_inputs.bin regression/proofs/t300_sell_a/proof.bin regression/proofs/t300_sell_a/public_inputs.bin regression/proofs/t400_buy/proof.bin regression/proofs/t400_buy/public_inputs.bin regression/proofs/t400_open/proof.bin regression/proofs/t400_open/public_inputs.bin regression/proofs/t400_sell_all/proof.bin regression/proofs/t400_sell_all/public_inputs.bin regression/reference/v49a-economics.txt regression/sbf/ghost_atomic_cpi_gate.so regression/snapshots/000-registration.ix.bin regression/snapshots/001-activation.ix.bin regression/snapshots/002-create_t300.ix.bin regression/snapshots/002-create_t300.market.bin regression/snapshots/003-create_t200.ix.bin regression/snapshots/003-create_t200.market.bin regression/snapshots/004-create_t400.ix.bin regression/snapshots/004-create_t400.market.bin regression/snapshots/005-supply_t300.ix.bin regression/snapshots/005-supply_t300.tree.bin regression/snapshots/006-supply_t200.ix.bin regression/snapshots/006-supply_t200.tree.bin regression/snapshots/007-supply_t400.ix.bin regression/snapshots/007-supply_t400.tree.bin regression/snapshots/008-fund_alice.ix.bin regression/snapshots/008-fund_alice.tree.bin regression/snapshots/009-t300_open.begin.ix.bin regression/snapshots/010-t300_open.write0.ix.bin regression/snapshots/011-t300_open.ix.bin regression/snapshots/011-t300_open.market.bin regression/snapshots/011-t300_open.payload.bin regression/snapshots/011-t300_open.tree.bin regression/snapshots/012-t200_open.begin.ix.bin regression/snapshots/013-t200_open.write0.ix.bin regression/snapshots/014-t200_open.ix.bin regression/snapshots/014-t200_open.market.bin regression/snapshots/014-t200_open.payload.bin regression/snapshots/014-t200_open.tree.bin regression/snapshots/015-t400_open.begin.ix.bin regression/snapshots/016-t400_open.write0.ix.bin regression/snapshots/017-t400_open.ix.bin regression/snapshots/017-t400_open.market.bin regression/snapshots/017-t400_open.payload.bin regression/snapshots/017-t400_open.tree.bin regression/snapshots/018-t300_order_buy_a.ix.bin regression/snapshots/018-t300_order_buy_a.tree.bin regression/snapshots/019-t300_buy_a.begin.ix.bin regression/snapshots/020-t300_buy_a.write0.ix.bin regression/snapshots/021-t300_buy_a.ix.bin regression/snapshots/021-t300_buy_a.market.bin regression/snapshots/021-t300_buy_a.payload.bin regression/snapshots/021-t300_buy_a.tree.bin regression/snapshots/022-t300_order_buy_b.ix.bin regression/snapshots/022-t300_order_buy_b.tree.bin regression/snapshots/023-t300_buy_b.begin.ix.bin regression/snapshots/024-t300_buy_b.write0.ix.bin regression/snapshots/025-t300_buy_b.ix.bin regression/snapshots/025-t300_buy_b.market.bin regression/snapshots/025-t300_buy_b.payload.bin regression/snapshots/025-t300_buy_b.tree.bin regression/snapshots/026-t200_order_buy.ix.bin regression/snapshots/026-t200_order_buy.tree.bin regression/snapshots/027-t200_buy.begin.ix.bin regression/snapshots/028-t200_buy.write0.ix.bin regression/snapshots/029-t200_buy.ix.bin regression/snapshots/029-t200_buy.market.bin regression/snapshots/029-t200_buy.payload.bin regression/snapshots/029-t200_buy.tree.bin regression/snapshots/030-t300_order_sell_a.ix.bin regression/snapshots/030-t300_order_sell_a.tree.bin regression/snapshots/031-t300_sell_a.begin.ix.bin regression/snapshots/032-t300_sell_a.write0.ix.bin regression/snapshots/033-t300_sell_a.ix.bin regression/snapshots/033-t300_sell_a.market.bin
regression/snapshots/033-t300_sell_a.payload.bin regression/snapshots/033-t300_sell_a.tree.bin regression/snapshots/034-t300_claim_creator.begin.ix.bin regression/snapshots/035-t300_claim_creator.write0.ix.bin regression/snapshots/036-t300_claim_creator.ix.bin regression/snapshots/036-t300_claim_creator.market.bin regression/snapshots/036-t300_claim_creator.payload.bin regression/snapshots/036-t300_claim_creator.tree.bin regression/snapshots/037-t400_order_buy.ix.bin regression/snapshots/037-t400_order_buy.tree.bin regression/snapshots/038-t400_buy.begin.ix.bin regression/snapshots/039-t400_buy.write0.ix.bin regression/snapshots/040-t400_buy.ix.bin regression/snapshots/040-t400_buy.market.bin regression/snapshots/040-t400_buy.payload.bin regression/snapshots/040-t400_buy.tree.bin regression/snapshots/041-t300_order_refund_buy.ix.bin regression/snapshots/041-t300_order_refund_buy.tree.bin regression/snapshots/042-t300_order_buy_to_graduation.ix.bin regression/snapshots/042-t300_order_buy_to_graduation.tree.bin regression/snapshots/043-t300_buy_to_graduation.begin.ix.bin regression/snapshots/044-t300_buy_to_graduation.write0.ix.bin regression/snapshots/045-t300_buy_to_graduation.ix.bin regression/snapshots/045-t300_buy_to_graduation.market.bin regression/snapshots/045-t300_buy_to_graduation.payload.bin regression/snapshots/045-t300_buy_to_graduation.tree.bin regression/snapshots/046-t200_order_sell_all.ix.bin regression/snapshots/046-t200_order_sell_all.tree.bin regression/snapshots/047-t200_sell_all.begin.ix.bin regression/snapshots/048-t200_sell_all.write0.ix.bin regression/snapshots/049-t200_sell_all.ix.bin regression/snapshots/049-t200_sell_all.market.bin regression/snapshots/049-t200_sell_all.payload.bin regression/snapshots/049-t200_sell_all.tree.bin regression/snapshots/050-t300_order_pool_buy.ix.bin regression/snapshots/050-t300_order_pool_buy.tree.bin regression/snapshots/051-t300_pool_buy.begin.ix.bin regression/snapshots/052-t300_pool_buy.write0.ix.bin regression/snapshots/053-t300_pool_buy.ix.bin regression/snapshots/053-t300_pool_buy.market.bin regression/snapshots/053-t300_pool_buy.payload.bin regression/snapshots/053-t300_pool_buy.tree.bin regression/snapshots/054-t400_order_sell_all.ix.bin regression/snapshots/054-t400_order_sell_all.tree.bin regression/snapshots/055-t400_sell_all.begin.ix.bin regression/snapshots/056-t400_sell_all.write0.ix.bin regression/snapshots/057-t400_sell_all.ix.bin regression/snapshots/057-t400_sell_all.market.bin regression/snapshots/057-t400_sell_all.payload.bin regression/snapshots/057-t400_sell_all.tree.bin regression/snapshots/058-t300_refund_buy.begin.ix.bin regression/snapshots/059-t300_refund_buy.ix.bin regression/snapshots/059-t300_refund_buy.payload.bin regression/snapshots/059-t300_refund_buy.tree.bin regression/snapshots/060-t300_order_pool_sell.ix.bin regression/snapshots/060-t300_order_pool_sell.tree.bin regression/snapshots/061-t300_pool_sell.begin.ix.bin regression/snapshots/062-t300_pool_sell.write0.ix.bin regression/snapshots/063-t300_pool_sell.ix.bin regression/snapshots/063-t300_pool_sell.market.bin regression/snapshots/063-t300_pool_sell.payload.bin regression/snapshots/063-t300_pool_sell.tree.bin regression/snapshots/064-t300_claim_platform.begin.ix.bin regression/snapshots/065-t300_claim_platform.write0.ix.bin regression/snapshots/066-t300_claim_platform.ix.bin regression/snapshots/066-t300_claim_platform.market.bin regression/snapshots/066-t300_claim_platform.payload.bin regression/snapshots/066-t300_claim_platform.tree.bin regression/snapshots/067-t300_claim_creator_again.begin.ix.bin regression/snapshots/068-t300_claim_creator_again.write0.ix.bin regression/snapshots/069-t300_claim_creator_again.ix.bin regression/snapshots/069-t300_claim_creator_again.market.bin regression/snapshots/069-t300_claim_creator_again.payload.bin regression/snapshots/069-t300_claim_creator_again.tree.bin regression/snapshots/070-t300_order_refund_sell.ix.bin
regression/snapshots/070-t300_order_refund_sell.tree.bin regression/snapshots/071-t300_refund_sell.begin.ix.bin regression/snapshots/072-t300_refund_sell.ix.bin regression/snapshots/072-t300_refund_sell.payload.bin regression/snapshots/072-t300_refund_sell.tree.bin regression/snapshots/accounts.tsv regression/snapshots/activation.ring.bin regression/snapshots/addresses.tsv regression/snapshots/deposits.tsv regression/snapshots/final-t200.market.bin regression/snapshots/final-t300.market.bin regression/snapshots/final-t400.market.bin regression/snapshots/final.tree.bin regression/snapshots/instructions.tsv regression/snapshots/lamports.tsv regression/snapshots/leaves.tsv regression/snapshots/markets.tsv regression/snapshots/measures.tsv regression/snapshots/notes.tsv regression/snapshots/operations.tsv regression/snapshots/records.tsv regression/snapshots/refusals.tsv regression/snapshots/registration.ring.bin regression/snapshots/scans.tsv regression/snapshots/stages.tsv regression/snapshots/tokens.tsv regression/spp.so regression/token.so regression/verifier/market.verifying_key.solana.bin regression/verifier/refund.verifying_key.solana.bin sbf/ghost_atomic_cpi_gate.so snapshots/000-registration.ix.bin snapshots/000-registration.tx.bin snapshots/001-activation.ix.bin snapshots/001-activation.tx.bin snapshots/002-create_t300.ix.bin snapshots/002-create_t300.market.bin snapshots/002-create_t300.tx.bin snapshots/003-create_t200.ix.bin snapshots/003-create_t200.market.bin snapshots/003-create_t200.tx.bin snapshots/004-create_t400.ix.bin snapshots/004-create_t400.market.bin snapshots/004-create_t400.tx.bin snapshots/005-t200_lamport_of_a_stranger.ix.bin snapshots/005-t200_lamport_of_a_stranger.tree.bin snapshots/005-t200_lamport_of_a_stranger.tx.bin snapshots/006-supply_t300.ix.bin snapshots/006-supply_t300.tree.bin snapshots/006-supply_t300.tx.bin snapshots/007-supply_t200.ix.bin snapshots/007-supply_t200.tree.bin snapshots/007-supply_t200.tx.bin snapshots/008-supply_t400.ix.bin snapshots/008-supply_t400.tree.bin snapshots/008-supply_t400.tx.bin snapshots/009-fund_alice.ix.bin snapshots/009-fund_alice.tree.bin snapshots/009-fund_alice.tx.bin snapshots/010-fund_carol.ix.bin snapshots/010-fund_carol.tree.bin snapshots/010-fund_carol.tx.bin snapshots/011-t300_open.door.ix.bin snapshots/011-t300_open.door.market.bin snapshots/011-t300_open.door.payload.bin snapshots/011-t300_open.door.tree.bin snapshots/011-t300_open.door.tx.bin snapshots/012-t300_buy_bob.ix.bin snapshots/012-t300_buy_bob.tree.bin snapshots/012-t300_buy_bob.tx.bin snapshots/013-tick01.door.ix.bin snapshots/013-tick01.door.market.bin snapshots/013-tick01.door.payload.bin snapshots/013-tick01.door.tree.bin snapshots/013-tick01.door.tx.bin snapshots/014-t300_buy_alice.ix.bin snapshots/014-t300_buy_alice.tree.bin snapshots/014-t300_buy_alice.tx.bin snapshots/015-tick03.door.ix.bin snapshots/015-tick03.door.market.bin snapshots/015-tick03.door.payload.bin snapshots/015-tick03.door.tree.bin snapshots/015-tick03.door.tx.bin snapshots/016-t300_buy_carol.ix.bin snapshots/016-t300_buy_carol.tree.bin snapshots/016-t300_buy_carol.tx.bin snapshots/017-t300_order_for_no_address.ix.bin snapshots/017-t300_order_for_no_address.tree.bin snapshots/017-t300_order_for_no_address.tx.bin snapshots/018-t300_order_for_a_dead_end.ix.bin snapshots/018-t300_order_for_a_dead_end.tree.bin snapshots/018-t300_order_for_a_dead_end.tx.bin snapshots/019-t300_dust_of_a_stranger.ix.bin snapshots/019-t300_dust_of_a_stranger.tree.bin snapshots/019-t300_dust_of_a_stranger.tx.bin snapshots/020-t300_sell_alice.ix.bin snapshots/020-t300_sell_alice.tree.bin snapshots/020-t300_sell_alice.tx.bin snapshots/021-t300_buy_bob_more.ix.bin snapshots/021-t300_buy_bob_more.tree.bin snapshots/021-t300_buy_bob_more.tx.bin snapshots/022-tick06b.door.ix.bin snapshots/022-tick06b.door.market.bin snapshots/022-tick06b.door.payload.bin snapshots/022-tick06b.door.tree.bin snapshots/022-tick06b.door.tx.bin
snapshots/023-tick07.door.ix.bin snapshots/023-tick07.door.market.bin snapshots/023-tick07.door.payload.bin snapshots/023-tick07.door.tree.bin snapshots/023-tick07.door.tx.bin snapshots/024-tick09.door.ix.bin snapshots/024-tick09.door.market.bin snapshots/024-tick09.door.payload.bin snapshots/024-tick09.door.tree.bin snapshots/024-tick09.door.tx.bin snapshots/025-tick10.door.ix.bin snapshots/025-tick10.door.market.bin snapshots/025-tick10.door.payload.bin snapshots/025-tick10.door.tree.bin snapshots/025-tick10.door.tx.bin snapshots/026-t300_refund_carol.door.ix.bin snapshots/026-t300_refund_carol.door.payload.bin snapshots/026-t300_refund_carol.door.tree.bin snapshots/026-t300_refund_carol.door.tx.bin snapshots/027-t300_buy_bob_to_graduation.ix.bin snapshots/027-t300_buy_bob_to_graduation.tree.bin snapshots/027-t300_buy_bob_to_graduation.tx.bin snapshots/028-tick13.door.ix.bin snapshots/028-tick13.door.market.bin snapshots/028-tick13.door.payload.bin snapshots/028-tick13.door.tree.bin snapshots/028-tick13.door.tx.bin snapshots/029-t200_buy_bob.ix.bin snapshots/029-t200_buy_bob.tree.bin snapshots/029-t200_buy_bob.tx.bin snapshots/030-t300_pool_buy_alice.ix.bin snapshots/030-t300_pool_buy_alice.tree.bin snapshots/030-t300_pool_buy_alice.tx.bin snapshots/031-t300_refund_dust.door.ix.bin snapshots/031-t300_refund_dust.door.payload.bin snapshots/031-t300_refund_dust.door.tree.bin snapshots/031-t300_refund_dust.door.tx.bin snapshots/032-tick16.door.ix.bin snapshots/032-tick16.door.market.bin snapshots/032-tick16.door.payload.bin snapshots/032-tick16.door.tree.bin snapshots/032-tick16.door.tx.bin snapshots/033-t200_open.door.ix.bin snapshots/033-t200_open.door.market.bin snapshots/033-t200_open.door.payload.bin snapshots/033-t200_open.door.tree.bin snapshots/033-t200_open.door.tx.bin snapshots/034-tick17.door.ix.bin snapshots/034-tick17.door.market.bin snapshots/034-tick17.door.payload.bin snapshots/034-tick17.door.tree.bin snapshots/034-tick17.door.tx.bin snapshots/035-t300_pool_sell_bob.ix.bin snapshots/035-t300_pool_sell_bob.tree.bin snapshots/035-t300_pool_sell_bob.tx.bin snapshots/036-t300_pool_sell_alice.ix.bin snapshots/036-t300_pool_sell_alice.tree.bin snapshots/036-t300_pool_sell_alice.tx.bin snapshots/037-tick19.door.ix.bin snapshots/037-tick19.door.market.bin snapshots/037-tick19.door.payload.bin snapshots/037-tick19.door.tree.bin snapshots/037-tick19.door.tx.bin snapshots/038-t400_open_alone.begin.ix.bin snapshots/038-t400_open_alone.begin.tx.bin snapshots/039-t400_open_alone.write0.ix.bin snapshots/039-t400_open_alone.write0.tx.bin snapshots/040-t400_open_alone.door.ix.bin snapshots/040-t400_open_alone.door.market.bin snapshots/040-t400_open_alone.door.payload.bin snapshots/040-t400_open_alone.door.tree.bin snapshots/040-t400_open_alone.door.tx.bin snapshots/041-t400_buy_bob.ix.bin snapshots/041-t400_buy_bob.tree.bin snapshots/041-t400_buy_bob.tx.bin snapshots/042-tick20_by_a_stranger.door.ix.bin snapshots/042-tick20_by_a_stranger.door.market.bin snapshots/042-tick20_by_a_stranger.door.payload.bin snapshots/042-tick20_by_a_stranger.door.tree.bin snapshots/042-tick20_by_a_stranger.door.tx.bin snapshots/043-t300_buy_alice_late.ix.bin snapshots/043-t300_buy_alice_late.tree.bin snapshots/043-t300_buy_alice_late.tx.bin snapshots/044-t300_buy_bob_low.ix.bin snapshots/044-t300_buy_bob_low.tree.bin snapshots/044-t300_buy_bob_low.tx.bin snapshots/045-t300_refund_alice.door.ix.bin snapshots/045-t300_refund_alice.door.payload.bin snapshots/045-t300_refund_alice.door.tree.bin snapshots/045-t300_refund_alice.door.tx.bin snapshots/046-t300_refund_bob.door.ix.bin snapshots/046-t300_refund_bob.door.payload.bin snapshots/046-t300_refund_bob.door.tree.bin snapshots/046-t300_refund_bob.door.tx.bin snapshots/047-t400_refund_bob.begin.ix.bin snapshots/047-t400_refund_bob.begin.tx.bin snapshots/048-t400_refund_bob.door.ix.bin snapshots/048-t400_refund_bob.door.payload.bin snapshots/048-t400_refund_bob.door.tree.bin
snapshots/048-t400_refund_bob.door.tx.bin snapshots/049-t300_pool_buy_carol.ix.bin snapshots/049-t300_pool_buy_carol.tree.bin snapshots/049-t300_pool_buy_carol.tx.bin snapshots/050-tick22.door.ix.bin snapshots/050-tick22.door.market.bin snapshots/050-tick22.door.payload.bin snapshots/050-tick22.door.tree.bin snapshots/050-tick22.door.tx.bin snapshots/accounts.tsv snapshots/activation.ring.bin snapshots/addresses.tsv snapshots/final-t200.market.bin snapshots/final-t300.market.bin snapshots/final-t400.market.bin snapshots/final.tree.bin snapshots/instructions.tsv snapshots/lamports.tsv snapshots/leaves.tsv snapshots/notes.tsv snapshots/records.tsv snapshots/refusals.tsv snapshots/refused-t200_open_late.door.ix.bin snapshots/refused-t200_open_late.door.tx.bin snapshots/refused-t300_open_cut.door.ix.bin snapshots/refused-t300_open_cut.door.tx.bin snapshots/refused-t300_open_padded.door.ix.bin snapshots/refused-t300_open_padded.door.tx.bin snapshots/refused-t300_open_six_accounts.door.ix.bin snapshots/refused-t300_open_six_accounts.door.tx.bin snapshots/refused-t300_open_taken.door.ix.bin snapshots/refused-t300_open_taken.door.tx.bin snapshots/refused-t300_refund_carol_again.door.ix.bin snapshots/refused-t300_refund_carol_again.door.tx.bin snapshots/refused-t300_refund_carol_cut.door.ix.bin snapshots/refused-t300_refund_carol_cut.door.tx.bin snapshots/refused-t300_refund_carol_five_accounts.door.ix.bin snapshots/refused-t300_refund_carol_five_accounts.door.tx.bin snapshots/refused-t300_refund_carol_padded.door.ix.bin snapshots/refused-t300_refund_carol_padded.door.tx.bin snapshots/refused-t300_sell_alice_back.door.ix.bin snapshots/refused-t300_sell_alice_back.door.tx.bin snapshots/refused-tick06.door.ix.bin snapshots/refused-tick06.door.tx.bin snapshots/refused-tick15.door.ix.bin snapshots/refused-tick15.door.tx.bin snapshots/refused-tick20.door.ix.bin snapshots/refused-tick20.door.tx.bin snapshots/registration.ring.bin snapshots/script.tsv snapshots/timing.tsv snapshots/tokens.tsv spp.so token.so tools/xark verifier/Cargo.toml verifier/market.verifying_key.solana.bin verifier/refund.verifying_key.solana.bin verifier/src/lib.rs work/clients/t300_refund_alice.export/Cargo.toml work/clients/t300_refund_alice.export/README.md work/clients/t300_refund_alice.export/instruction_data.bin work/clients/t300_refund_alice.export/proof.solana.bin work/clients/t300_refund_alice.export/public_inputs.solana.bin work/clients/t300_refund_alice.export/src/lib.rs work/clients/t300_refund_alice.export/verifying_key.solana.bin work/clients/t300_refund_alice.proof/proof.bin work/clients/t300_refund_alice.proof/public_inputs.bin work/clients/t300_refund_bob.export/Cargo.toml work/clients/t300_refund_bob.export/README.md work/clients/t300_refund_bob.export/instruction_data.bin work/clients/t300_refund_bob.export/proof.solana.bin work/clients/t300_refund_bob.export/public_inputs.solana.bin work/clients/t300_refund_bob.export/src/lib.rs work/clients/t300_refund_bob.export/verifying_key.solana.bin work/clients/t300_refund_bob.proof/proof.bin work/clients/t300_refund_bob.proof/public_inputs.bin work/clients/t300_refund_carol.export/Cargo.toml work/clients/t300_refund_carol.export/README.md work/clients/t300_refund_carol.export/instruction_data.bin work/clients/t300_refund_carol.export/proof.solana.bin work/clients/t300_refund_carol.export/public_inputs.solana.bin work/clients/t300_refund_carol.export/src/lib.rs work/clients/t300_refund_carol.export/verifying_key.solana.bin work/clients/t300_refund_carol.proof/proof.bin work/clients/t300_refund_carol.proof/public_inputs.bin work/clients/t300_refund_dust.export/Cargo.toml work/clients/t300_refund_dust.export/README.md work/clients/t300_refund_dust.export/instruction_data.bin work/clients/t300_refund_dust.export/proof.solana.bin work/clients/t300_refund_dust.export/public_inputs.solana.bin work/clients/t300_refund_dust.export/src/lib.rs work/clients/t300_refund_dust.export/verifying_key.solana.bin
work/clients/t300_refund_dust.proof/proof.bin work/clients/t300_refund_dust.proof/public_inputs.bin work/clients/t300_sell_alice_back.export/Cargo.toml work/clients/t300_sell_alice_back.export/README.md work/clients/t300_sell_alice_back.export/instruction_data.bin work/clients/t300_sell_alice_back.export/proof.solana.bin work/clients/t300_sell_alice_back.export/public_inputs.solana.bin work/clients/t300_sell_alice_back.export/src/lib.rs work/clients/t300_sell_alice_back.export/verifying_key.solana.bin work/clients/t300_sell_alice_back.proof/proof.bin work/clients/t300_sell_alice_back.proof/public_inputs.bin work/clients/t400_open_alone.export/Cargo.toml work/clients/t400_open_alone.export/README.md work/clients/t400_open_alone.export/instruction_data.bin work/clients/t400_open_alone.export/proof.solana.bin work/clients/t400_open_alone.export/public_inputs.solana.bin work/clients/t400_open_alone.export/src/lib.rs work/clients/t400_open_alone.export/verifying_key.solana.bin work/clients/t400_open_alone.proof/proof.bin work/clients/t400_open_alone.proof/public_inputs.bin work/clients/t400_refund_bob.export/Cargo.toml work/clients/t400_refund_bob.export/README.md work/clients/t400_refund_bob.export/instruction_data.bin work/clients/t400_refund_bob.export/proof.solana.bin work/clients/t400_refund_bob.export/public_inputs.solana.bin work/clients/t400_refund_bob.export/src/lib.rs work/clients/t400_refund_bob.export/verifying_key.solana.bin work/clients/t400_refund_bob.proof/proof.bin work/clients/t400_refund_bob.proof/public_inputs.bin work/service-a/addresses.txt work/service-a/claims.txt
'''.split())
assert len(fixed)==846 and hashlib.sha256('\n'.join(sorted(fixed)).encode()).hexdigest()=='c66d253edb3bd14d9ea84a00ce95553ff817374bbe5015cac30aecefb1e61b64','the files the V52A gate writes under names that are the same on every machine'
# Every application proof the service made in that run is kept under a name that ends with the slot the service
# was told when it made it. The slots are the validator's and differ from run to run. Without the slot, the names
# and how many there are of each do not: eighteen proofs, each as nine files in the work folder of the copy that
# made it and the line of the circuit tool that verified it again. Three were made twice, for another slot: a
# delivery that was stopped, one that was lost, and an opening that came too late.
PROVED={'service-a':{'claim-47474747-creator-v5':1,'claim-47474747-platform-v6':1,'fill-11-v1':1,'fill-15-v2':1,'fill-25-v4':1,'fill-26-v3':1,'fill-40-v7':2,'fill-45-v1':1,'fill-46-v8':2,'fill-57-v9':1,'fill-58-v10':1,'fill-74-v11':1,'open-47474747':1,'open-48484848':2},'service-b':{'fill-26-v3':1}}
PARTS=['.export/Cargo.toml','.export/README.md','.export/instruction_data.bin','.export/proof.solana.bin','.export/public_inputs.solana.bin','.export/src/lib.rs','.export/verifying_key.solana.bin','.proof/proof.bin','.proof/public_inputs.bin']
u1=manifest(v52a,'v52a-results.sha256',fixed,False);met={}
for n in sorted(set(u1)-fixed):
    m=re.fullmatch(r'evidence/verify-(service-[ab])-([a-z0-9-]+)-s(\d+)\.txt',n) or re.fullmatch(r'work/(service-[ab])/([a-z0-9-]+)-s(\d+)(\.(?:export|proof)/.+)',n);assert m,n
    met.setdefault(m.group(1),{}).setdefault(m.group(2),{}).setdefault(m.group(3),set()).add(m.group(4) if m.lastindex==4 else 'verify')
assert {w:{b:len(v) for b,v in x.items()} for w,x in met.items()}==PROVED and all(parts==set(PARTS)|{'verify'} for x in met.values() for v in x.values() for parts in v.values()),'the proofs the service of V52A made: which, how many, and each whole'
assert len(u1)==846+10*18,'V52A: 1026 files'
for n,h in {'program/src/lib.rs':'192370175e80a2632a073bde2922bd41d102e23b657afe2cfd6145cb1aba228e','host/src/core.rs':'3950c02772d2034f90f740a9dd607919d7c379245c62819ec167f2344952c2d3','host/src/service.rs':'4205b24a2655b4936b2ff0b215c6bcbd540c3fc6b6b35de1f5a8f1517c214ff2','host/src/bin/ghost-service.rs':'b3b248d2020aa9e8ab5b3f7ff714755b7bce97394b3c6718b4f9c66ee0215c44','host/tests/signed_service.rs':'d60fd79e2d748ac28d20646dc67b4a9785e9b1707cb6f2f517057cf2aa44ff5c','bridge.py':'555f311f5178187083c266684c2e5b9dcf1499052d2ccede70a07a842cbd5f4c','check.py':'74980c4c811f7b36100f2e06f2c2669da60bf8542779f0fdb0eada4ce1e2cf0f','ONE-TRANSACTION.md':'c7f616abcb93e9db77a8c16e6e7b883b39e290fc47368b353c03dc4ca4f146f8','reference/v51a/core.rs':'1929751252319c25191fd127d1afdb1ff51f030684a199dd2d49eb7147bfeefb','host/tests/market_ring.rs':'1a6a8e20219f3b15bf3362f1caf48088ad31029099dc9beb790e3c1e0fc01894','regression/check.py':'248a2d12d5e7daccacc2fc6603dbc7b54102163fce13a2cab0cb0c4b30f75412'}.items(): assert u1[n]==h,n
for n in ['circuit/Cargo.toml','circuit/Cargo.lock','circuit/rust-toolchain.toml','circuit/src/lib.rs','refund/Cargo.toml','refund/Cargo.lock','refund/rust-toolchain.toml','refund/src/lib.rs','MARKET-DOOR.md','MARKET-PROGRAM.md','MARKET-SERVICE.md','SIGNED-SERVICE.md','host/Cargo.toml','host/Cargo.lock',
          'program/Cargo.toml','program/Cargo.lock','verifier/Cargo.toml','verifier/src/lib.rs','verifier/market.verifying_key.solana.bin','verifier/refund.verifying_key.solana.bin','spp.so','token.so','tools/xark','host/src/bin/ghost-service.rs',
          K49+'circuit.xbc',K49+'vk.bin',R49+'circuit.xbc',R49+'vk.bin']: assert u1[n]==t1[n],n
for n,o in (('reference/v51a/core.rs','host/src/core.rs'),('reference/v51a/service.rs','host/src/service.rs'),('reference/v51a/ghost-service.rs','host/src/bin/ghost-service.rs'),('reference/v49b/lib.rs','program/src/lib.rs')): assert u1[n]==t1[o],n
# The program V52A built is not the one V49B built; it is the one V52A ran its test of V49B against and loaded into
# its validator, and its record of it says so.
assert u1['sbf/ghost_atomic_cpi_gate.so']!=t1['sbf/ghost_atomic_cpi_gate.so'] and u1['regression/sbf/ghost_atomic_cpi_gate.so']==u1['sbf/ghost_atomic_cpi_gate.so'] and u1['regression/program/src/lib.rs']==u1['program/src/lib.rs'],'V52A: one program, built once'
assert (v52a/'evidence/program.sha256').read_text()==f"{u1['sbf/ghost_atomic_cpi_gate.so']}  sbf/ghost_atomic_cpi_gate.so\n",'V52A record of the program it built'
assert (v52a/'evidence/circuit.sha256').read_text()==''.join(f"{u1[x]}  {x}\n" for x in (K49+'circuit.xbc',K49+'vk.bin',R49+'circuit.xbc',R49+'vk.bin')),'V52A circuit and key records'
assert (v52a/'evidence/ledger-genesis.sha256').read_text()==f"{u1['ledger/genesis.bin']}  ledger/genesis.bin\n",'V52A record of the genesis of its ledger'
assert (v52a/'evidence/prior-paths.txt').read_text().splitlines()==[str(x) for x in (p,b,s,t,u,r,g,v46d1,v46d2,v46d3,v46d4,v46d5,v46e1,v47a,v49a,v49b,v50a,v51a)],'V52A prior paths'
qu=json.loads((v52a/'evidence/gate-status.json').read_text())
assert qu['release']=='BLOCKED' and qu['suite_revision']=='V52A' and qu['one_transaction_a_delivery']=='PASSED_LOCAL_VALIDATOR_SEEDED_KEYS' and qu['signed_ledger_run']=='PASSED_LOCAL_VALIDATOR_SEEDED_KEYS' and qu['independent_audit']==qu['production_ceremony']=='NOT_PERFORMED','V52A status'
assert qu['program_sha256']==u1['sbf/ghost_atomic_cpi_gate.so'] and qu['validator_version']=='4.3.2' and qu['genesis_hash']==u1['ledger/genesis.bin'] and qu['ticks_per_slot'] in (64,128,256,512) and qu['all_final'] is True,'V52A status: the program and the ledger'
assert tuple(qu[k] for k in ('markets','turns','service_starts','answers_predicted_here','transactions','transactions_that_succeeded','leaves','roots','program_source_changes','service_source_changes','hidden_values_found_in_the_clear'))==(3,24,5,115,64,51,79,43,10,9,0),'V52A status counts'
assert sorted(qu['transactions_that_failed_on_the_ledger'].items())==[('t200_open_late.door','Err(Custom(7434))'),('t300_open_cut.door','Err(Custom(7430))'),('t300_open_padded.door','Err(Custom(7430))'),('t300_open_six_accounts.door','Err(Custom(7430))'),('t300_open_taken.door','Err(Custom(7433))'),('t300_refund_carol_again.door','Err(Custom(7043))'),('t300_refund_carol_cut.door','Err(Custom(7440))'),('t300_refund_carol_five_accounts.door','Err(Custom(7440))'),('t300_refund_carol_padded.door','Err(Custom(7440))'),('t300_sell_alice_back.door','Err(Custom(7442))'),('tick06.door','Err(Custom(7435))'),('tick15.door','Err(Custom(7435))'),('tick20.door','Err(Custom(7435))')],'V52A status: what failed on the ledger'
assert 'GHOST V52A ONE TRANSACTION A DELIVERY RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (v52a/'evidence/postcheck.txt').read_text(),'V52A checker verdict'
assert re.search(r'^GHOST V52A ONE TRANSACTION A DELIVERY RAN markets=3 run_by_the_service=2 run_by_their_creator=1 service_starts=5 turns=24 orders=15 filled=10 paid_back=5 doors_with_their_payload=14 refund_doors_with_their_payload=4 doors_with_a_stage=1 refund_doors_with_a_stage=1 deposits=15 pool_proofs_of_the_clients=15 failed_on_the_ledger=13 leaves=79 history=43 instructions=51 transactions=64 final=64 largest_transaction=2907 first_slot=\d+ last_slot=\d+$',(v52a/'evidence/service-run.txt').read_text(),re.M),'V52A run log'
# The test of V49B, as V52A ran it again on the program it had built: its line, and the verdict of V49B's checker.
assert re.search(r'^GHOST V49B MARKET PROGRAM RAN markets=3 transitions=16 refunds=2 hidden_orders=8 public_orders=4 deposits=8 pool_proofs=27 refused=172 leaves=70 history=34 instructions=73 markets_reopened_from_their_account=13 markets_handed_over_by_their_creator=3 payments_opened_from_what_a_door_published=15$',(v52a/'regression/evidence/ledger-run.txt').read_text(),re.M),'V52A: the test of V49B on revision 6'
assert 'GHOST V49B MARKET PROGRAM RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (v52a/'regression/evidence/postcheck.txt').read_text(),'V52A: the checker of V49B on revision 6'
# V53A: the ledger as a node tells it. The service with its own client for a node, on the program V52A built. This
# gate takes from it everything it runs but the changes it lists: the program -- the file V52A built, with its
# source and its build manifests --, the common code, the build manifest and the lock file of the service, the
# service and its client (kept beside the changed files, so that the checker can say what changed), the verifier
# crate and the two keys inside the program, the two relation sources with their notes, the two circuits and the
# two verifying keys (the builds of this gate must give them again), the pool and token programs and the circuit
# tool. Its candidate holds exactly the files that gate writes: no more, no fewer. Most have the same name on every
# machine.
fixed=set('''
DO_NOT_DEPLOY.txt MARKET-DOOR.md MARKET-PROGRAM.md MARKET-SERVICE.md NODE-LEDGER.md ONE-TRANSACTION.md SIGNED-SERVICE.md bridge.py check.py circuit/Cargo.lock circuit/Cargo.toml circuit/rust-toolchain.toml circuit/src/lib.rs circuit/target/xark/ghost-amm-note-binding/circuit.xbc circuit/target/xark/ghost-amm-note-binding/vk.bin evidence/bridge.txt evidence/build-circuit.txt evidence/build-refund.txt evidence/circuit.sha256 evidence/gate-status.json evidence/genesis.txt evidence/ledger-genesis.sha256 evidence/ledger.txt evidence/postcheck.txt evidence/prior-paths.txt evidence/program.sha256 evidence/service-a.asked.txt evidence/service-a.stderr.txt evidence/service-b.asked.txt evidence/service-b.stderr.txt evidence/service-run.txt evidence/setup-refund.txt evidence/setup.txt evidence/sources.sha256 evidence/validator-version.txt evidence/validator.json evidence/validator.stdout.txt evidence/validator.txt evidence/verify-clients-t300_refund_alice.txt evidence/verify-clients-t300_refund_bob.txt evidence/verify-clients-t300_refund_carol.txt evidence/verify-clients-t300_refund_dust.txt evidence/verify-clients-t300_sell_alice_back.txt evidence/verify-clients-t400_open_alone.txt evidence/verify-clients-t400_refund_bob.txt evidence/xark-version.txt fixtures/master.txt fixtures/pools.txt fixtures/ring.txt fixtures/roles.txt genesis/accounts.tsv genesis/programs.tsv genesis/validator-accounts/3TeRu8UfgdkNi3D8c9o6QntCtuEpoPMb2WDu1d7tmptw.json genesis/validator-accounts/3hwNJ1qc2xSaMeHtmE8L7MhYdRuUMkBpjbZRdiJFArQd.json genesis/validator-accounts/5nfm4XZA9V88fZmQ218AzM4kanToFX5Z7QGrXvTZqX33.json genesis/validator-accounts/5oEzAP4izB65uRm2yDAEf9oALGwHpWkDfyKb8zBY3euC.json genesis/validator-accounts/5sAHJgXjaUPK3X1YQWV9x2ZvaS9VVaS3ENzFCNE8nzDu.json genesis/validator-accounts/5w5aSyzkAmgYBcG3qop5EuLgpbMhAe7rnneuFkGjYKYc.json genesis/validator-accounts/6ZySCUmY6AVtwNwXSroAdcUAPCsbsoRYz8RQSvcusZQL.json genesis/validator-accounts/6j8W37jZH14euYAPdhDxkPyJWWjJY6LrQ87azHcNVDQJ.json genesis/validator-accounts/6zhxgpAn7bnvR4vgWHZK36Z75vH8zXZDdV7w9dRHqf4C.json genesis/validator-accounts/777pvSGe5LaBd9nCczvE2FXEauiwtfGJ5XRpjKyniGor.json genesis/validator-accounts/7momTbbWXDQkFjhxGcQMpDUHUfDr3jhvMq9JVefv42f3.json genesis/validator-accounts/7oSLkSMK7HoMoij4oj6hFLbrbJQ79RryHdjJqpc6YULs.json genesis/validator-accounts/8ZfKtzK7ZX8rtGhAqUDS4MVPT143o1FwKjw2aBwta8bE.json genesis/validator-accounts/AUwdNcUwqUeHScttGYKw9dEGboU6Lc8Ha2ij5VzZ6n2V.json genesis/validator-accounts/BSKUxf5FgrAbq27jtnyP2VBBVVDiNCHDi7zsdELDnEWK.json genesis/validator-accounts/CaM8DbtJ2mSecgaHYo9xeT7VSKq7AnaqEUm5p7e5LW4a.json genesis/validator-accounts/CiNmas621VuyofiDSrEPfTXHKrdZuB6jMKECyNiMpLXE.json genesis/validator-accounts/DKe1zpauK5NTSyrfeJGA4mA88iVRzRY7dv879TTFLTeB.json genesis/validator-accounts/EMhx6UQHJ8AXUtpCQNNtqpJNEsudPhv24QoeuKMRkNtU.json genesis/validator-accounts/EienwBSpsbAetT3RAAMzVA9rB5RHgCF7yTH7FFST6AK5.json genesis/validator-accounts/Ft3NfQqJASxPxAWeLhWb38v4Xie7Yw8kkMewhcR2hPKK.json genesis/validator-accounts/HimLMe3QvhmJeWxR8uaBx9Ca6B7CiyoNb5pTB5bevJHN.json genesis/validator-accounts/HojugfzQZNNZVX7Ln5JWTSVu6Z6VhyJTLsiJ7vV1a2HD.json host/Cargo.lock host/Cargo.toml host/src/bin/ghost-service.rs host/src/core.rs host/src/node.rs host/src/service.rs host/tests/signed_service.rs ledger/genesis.bin program/Cargo.lock program/Cargo.toml program/src/lib.rs reference/v52a/core.rs reference/v52a/ghost-service.rs reference/v52a/service.rs refund/Cargo.lock refund/Cargo.toml refund/rust-toolchain.toml refund/src/lib.rs refund/target/xark/ghost-amm-note-binding/circuit.xbc refund/target/xark/ghost-amm-note-binding/vk.bin sbf/ghost_atomic_cpi_gate.so snapshots/000-registration.ix.bin snapshots/000-registration.tx.bin snapshots/001-activation.ix.bin snapshots/001-activation.tx.bin snapshots/002-create_t300.ix.bin snapshots/002-create_t300.market.bin snapshots/002-create_t300.tx.bin snapshots/003-create_t200.ix.bin snapshots/003-create_t200.market.bin
snapshots/003-create_t200.tx.bin snapshots/004-create_t400.ix.bin snapshots/004-create_t400.market.bin snapshots/004-create_t400.tx.bin snapshots/005-t200_lamport_of_a_stranger.ix.bin snapshots/005-t200_lamport_of_a_stranger.tree.bin snapshots/005-t200_lamport_of_a_stranger.tx.bin snapshots/006-supply_t300.ix.bin snapshots/006-supply_t300.tree.bin snapshots/006-supply_t300.tx.bin snapshots/007-supply_t200.ix.bin snapshots/007-supply_t200.tree.bin snapshots/007-supply_t200.tx.bin snapshots/008-supply_t400.ix.bin snapshots/008-supply_t400.tree.bin snapshots/008-supply_t400.tx.bin snapshots/009-fund_alice.ix.bin snapshots/009-fund_alice.tree.bin snapshots/009-fund_alice.tx.bin snapshots/010-fund_carol.ix.bin snapshots/010-fund_carol.tree.bin snapshots/010-fund_carol.tx.bin snapshots/011-t300_open.door.ix.bin snapshots/011-t300_open.door.market.bin snapshots/011-t300_open.door.payload.bin snapshots/011-t300_open.door.tree.bin snapshots/011-t300_open.door.tx.bin snapshots/012-t300_buy_bob.ix.bin snapshots/012-t300_buy_bob.tree.bin snapshots/012-t300_buy_bob.tx.bin snapshots/013-tick01.door.ix.bin snapshots/013-tick01.door.market.bin snapshots/013-tick01.door.payload.bin snapshots/013-tick01.door.tree.bin snapshots/013-tick01.door.tx.bin snapshots/014-t300_buy_alice.ix.bin snapshots/014-t300_buy_alice.tree.bin snapshots/014-t300_buy_alice.tx.bin snapshots/015-pool_deposit_by_a_stranger.ix.bin snapshots/015-pool_deposit_by_a_stranger.tree.bin snapshots/015-pool_deposit_by_a_stranger.tx.bin snapshots/016-pool_record_forged.ix.bin snapshots/016-pool_record_forged.tx.bin snapshots/017-tick03.door.ix.bin snapshots/017-tick03.door.market.bin snapshots/017-tick03.door.payload.bin snapshots/017-tick03.door.tree.bin snapshots/017-tick03.door.tx.bin snapshots/018-t300_buy_carol.ix.bin snapshots/018-t300_buy_carol.tree.bin snapshots/018-t300_buy_carol.tx.bin snapshots/019-t300_order_for_no_address.ix.bin snapshots/019-t300_order_for_no_address.tree.bin snapshots/019-t300_order_for_no_address.tx.bin snapshots/020-t300_order_for_a_dead_end.ix.bin snapshots/020-t300_order_for_a_dead_end.tree.bin snapshots/020-t300_order_for_a_dead_end.tx.bin snapshots/021-t300_dust_of_a_stranger.ix.bin snapshots/021-t300_dust_of_a_stranger.tree.bin snapshots/021-t300_dust_of_a_stranger.tx.bin snapshots/022-t300_sell_alice.ix.bin snapshots/022-t300_sell_alice.tree.bin snapshots/022-t300_sell_alice.tx.bin snapshots/023-t300_buy_bob_more.ix.bin snapshots/023-t300_buy_bob_more.tree.bin snapshots/023-t300_buy_bob_more.tx.bin snapshots/024-tick06b.door.ix.bin snapshots/024-tick06b.door.market.bin snapshots/024-tick06b.door.payload.bin snapshots/024-tick06b.door.tree.bin snapshots/024-tick06b.door.tx.bin snapshots/025-tick07.door.ix.bin snapshots/025-tick07.door.market.bin snapshots/025-tick07.door.payload.bin snapshots/025-tick07.door.tree.bin snapshots/025-tick07.door.tx.bin snapshots/026-tick09.door.ix.bin snapshots/026-tick09.door.market.bin snapshots/026-tick09.door.payload.bin snapshots/026-tick09.door.tree.bin snapshots/026-tick09.door.tx.bin snapshots/027-tick10.door.ix.bin snapshots/027-tick10.door.market.bin snapshots/027-tick10.door.payload.bin snapshots/027-tick10.door.tree.bin snapshots/027-tick10.door.tx.bin snapshots/028-t300_refund_carol.door.ix.bin snapshots/028-t300_refund_carol.door.payload.bin snapshots/028-t300_refund_carol.door.tree.bin snapshots/028-t300_refund_carol.door.tx.bin snapshots/029-t300_buy_bob_to_graduation.ix.bin snapshots/029-t300_buy_bob_to_graduation.tree.bin snapshots/029-t300_buy_bob_to_graduation.tx.bin snapshots/030-tick13.door.ix.bin snapshots/030-tick13.door.market.bin snapshots/030-tick13.door.payload.bin snapshots/030-tick13.door.tree.bin snapshots/030-tick13.door.tx.bin snapshots/031-t200_buy_bob.ix.bin snapshots/031-t200_buy_bob.tree.bin snapshots/031-t200_buy_bob.tx.bin snapshots/032-t300_pool_buy_alice.ix.bin snapshots/032-t300_pool_buy_alice.tree.bin snapshots/032-t300_pool_buy_alice.tx.bin
snapshots/033-t300_refund_dust.door.ix.bin snapshots/033-t300_refund_dust.door.payload.bin snapshots/033-t300_refund_dust.door.tree.bin snapshots/033-t300_refund_dust.door.tx.bin snapshots/034-tick16.door.ix.bin snapshots/034-tick16.door.market.bin snapshots/034-tick16.door.payload.bin snapshots/034-tick16.door.tree.bin snapshots/034-tick16.door.tx.bin snapshots/035-t200_open.door.ix.bin snapshots/035-t200_open.door.market.bin snapshots/035-t200_open.door.payload.bin snapshots/035-t200_open.door.tree.bin snapshots/035-t200_open.door.tx.bin snapshots/036-tick17.door.ix.bin snapshots/036-tick17.door.market.bin snapshots/036-tick17.door.payload.bin snapshots/036-tick17.door.tree.bin snapshots/036-tick17.door.tx.bin snapshots/037-t300_pool_sell_bob.ix.bin snapshots/037-t300_pool_sell_bob.tree.bin snapshots/037-t300_pool_sell_bob.tx.bin snapshots/038-t300_pool_sell_alice.ix.bin snapshots/038-t300_pool_sell_alice.tree.bin snapshots/038-t300_pool_sell_alice.tx.bin snapshots/039-tick19.door.ix.bin snapshots/039-tick19.door.market.bin snapshots/039-tick19.door.payload.bin snapshots/039-tick19.door.tree.bin snapshots/039-tick19.door.tx.bin snapshots/040-t400_open_alone.begin.ix.bin snapshots/040-t400_open_alone.begin.tx.bin snapshots/041-t400_open_alone.write0.ix.bin snapshots/041-t400_open_alone.write0.tx.bin snapshots/042-t400_open_alone.door.ix.bin snapshots/042-t400_open_alone.door.market.bin snapshots/042-t400_open_alone.door.payload.bin snapshots/042-t400_open_alone.door.tree.bin snapshots/042-t400_open_alone.door.tx.bin snapshots/043-t400_buy_bob.ix.bin snapshots/043-t400_buy_bob.tree.bin snapshots/043-t400_buy_bob.tx.bin snapshots/044-tick20_by_a_stranger.door.ix.bin snapshots/044-tick20_by_a_stranger.door.market.bin snapshots/044-tick20_by_a_stranger.door.payload.bin snapshots/044-tick20_by_a_stranger.door.tree.bin snapshots/044-tick20_by_a_stranger.door.tx.bin snapshots/045-t300_buy_alice_late.ix.bin snapshots/045-t300_buy_alice_late.tree.bin snapshots/045-t300_buy_alice_late.tx.bin snapshots/046-t300_buy_bob_low.ix.bin snapshots/046-t300_buy_bob_low.tree.bin snapshots/046-t300_buy_bob_low.tx.bin snapshots/047-t300_refund_alice.door.ix.bin snapshots/047-t300_refund_alice.door.payload.bin snapshots/047-t300_refund_alice.door.tree.bin snapshots/047-t300_refund_alice.door.tx.bin snapshots/048-t300_refund_bob.door.ix.bin snapshots/048-t300_refund_bob.door.payload.bin snapshots/048-t300_refund_bob.door.tree.bin snapshots/048-t300_refund_bob.door.tx.bin snapshots/049-t400_refund_bob.begin.ix.bin snapshots/049-t400_refund_bob.begin.tx.bin snapshots/050-t400_refund_bob.door.ix.bin snapshots/050-t400_refund_bob.door.payload.bin snapshots/050-t400_refund_bob.door.tree.bin snapshots/050-t400_refund_bob.door.tx.bin snapshots/051-t300_pool_buy_carol.ix.bin snapshots/051-t300_pool_buy_carol.tree.bin snapshots/051-t300_pool_buy_carol.tx.bin snapshots/052-tick22.door.ix.bin snapshots/052-tick22.door.market.bin snapshots/052-tick22.door.payload.bin snapshots/052-tick22.door.tree.bin snapshots/052-tick22.door.tx.bin snapshots/accounts.tsv snapshots/activation.ring.bin snapshots/addresses.tsv snapshots/final-t200.market.bin snapshots/final-t300.market.bin snapshots/final-t400.market.bin snapshots/final.tree.bin snapshots/instructions.tsv snapshots/lamports.tsv snapshots/leaves.tsv snapshots/notes.tsv snapshots/records.tsv snapshots/refusals.tsv snapshots/refused-t200_open_late.door.ix.bin snapshots/refused-t200_open_late.door.tx.bin snapshots/refused-t300_open_cut.door.ix.bin snapshots/refused-t300_open_cut.door.tx.bin snapshots/refused-t300_open_padded.door.ix.bin snapshots/refused-t300_open_padded.door.tx.bin snapshots/refused-t300_open_six_accounts.door.ix.bin snapshots/refused-t300_open_six_accounts.door.tx.bin snapshots/refused-t300_open_taken.door.ix.bin snapshots/refused-t300_open_taken.door.tx.bin snapshots/refused-t300_refund_carol_again.door.ix.bin snapshots/refused-t300_refund_carol_again.door.tx.bin
snapshots/refused-t300_refund_carol_cut.door.ix.bin snapshots/refused-t300_refund_carol_cut.door.tx.bin snapshots/refused-t300_refund_carol_five_accounts.door.ix.bin snapshots/refused-t300_refund_carol_five_accounts.door.tx.bin snapshots/refused-t300_refund_carol_padded.door.ix.bin snapshots/refused-t300_refund_carol_padded.door.tx.bin snapshots/refused-t300_sell_alice_back.door.ix.bin snapshots/refused-t300_sell_alice_back.door.tx.bin snapshots/refused-tick15.door.ix.bin snapshots/refused-tick15.door.tx.bin snapshots/refused-tick20.door.ix.bin snapshots/refused-tick20.door.tx.bin snapshots/registration.ring.bin snapshots/script.tsv snapshots/timing.tsv snapshots/tokens.tsv snapshots/unsent-tick06.door.ix.bin snapshots/unsent-tick06.door.tx.bin snapshots/unsent.tsv spp.so token.so tools/xark verifier/Cargo.toml verifier/market.verifying_key.solana.bin verifier/refund.verifying_key.solana.bin verifier/src/lib.rs work/clients/t300_refund_alice.export/Cargo.toml work/clients/t300_refund_alice.export/README.md work/clients/t300_refund_alice.export/instruction_data.bin work/clients/t300_refund_alice.export/proof.solana.bin work/clients/t300_refund_alice.export/public_inputs.solana.bin work/clients/t300_refund_alice.export/src/lib.rs work/clients/t300_refund_alice.export/verifying_key.solana.bin work/clients/t300_refund_alice.proof/proof.bin work/clients/t300_refund_alice.proof/public_inputs.bin work/clients/t300_refund_bob.export/Cargo.toml work/clients/t300_refund_bob.export/README.md work/clients/t300_refund_bob.export/instruction_data.bin work/clients/t300_refund_bob.export/proof.solana.bin work/clients/t300_refund_bob.export/public_inputs.solana.bin work/clients/t300_refund_bob.export/src/lib.rs work/clients/t300_refund_bob.export/verifying_key.solana.bin work/clients/t300_refund_bob.proof/proof.bin work/clients/t300_refund_bob.proof/public_inputs.bin work/clients/t300_refund_carol.export/Cargo.toml work/clients/t300_refund_carol.export/README.md work/clients/t300_refund_carol.export/instruction_data.bin work/clients/t300_refund_carol.export/proof.solana.bin work/clients/t300_refund_carol.export/public_inputs.solana.bin work/clients/t300_refund_carol.export/src/lib.rs work/clients/t300_refund_carol.export/verifying_key.solana.bin work/clients/t300_refund_carol.proof/proof.bin work/clients/t300_refund_carol.proof/public_inputs.bin work/clients/t300_refund_dust.export/Cargo.toml work/clients/t300_refund_dust.export/README.md work/clients/t300_refund_dust.export/instruction_data.bin work/clients/t300_refund_dust.export/proof.solana.bin work/clients/t300_refund_dust.export/public_inputs.solana.bin work/clients/t300_refund_dust.export/src/lib.rs work/clients/t300_refund_dust.export/verifying_key.solana.bin work/clients/t300_refund_dust.proof/proof.bin work/clients/t300_refund_dust.proof/public_inputs.bin work/clients/t300_sell_alice_back.export/Cargo.toml work/clients/t300_sell_alice_back.export/README.md work/clients/t300_sell_alice_back.export/instruction_data.bin work/clients/t300_sell_alice_back.export/proof.solana.bin work/clients/t300_sell_alice_back.export/public_inputs.solana.bin work/clients/t300_sell_alice_back.export/src/lib.rs work/clients/t300_sell_alice_back.export/verifying_key.solana.bin work/clients/t300_sell_alice_back.proof/proof.bin work/clients/t300_sell_alice_back.proof/public_inputs.bin work/clients/t400_open_alone.export/Cargo.toml work/clients/t400_open_alone.export/README.md work/clients/t400_open_alone.export/instruction_data.bin work/clients/t400_open_alone.export/proof.solana.bin work/clients/t400_open_alone.export/public_inputs.solana.bin work/clients/t400_open_alone.export/src/lib.rs work/clients/t400_open_alone.export/verifying_key.solana.bin work/clients/t400_open_alone.proof/proof.bin work/clients/t400_open_alone.proof/public_inputs.bin work/clients/t400_refund_bob.export/Cargo.toml work/clients/t400_refund_bob.export/README.md work/clients/t400_refund_bob.export/instruction_data.bin
work/clients/t400_refund_bob.export/proof.solana.bin work/clients/t400_refund_bob.export/public_inputs.solana.bin work/clients/t400_refund_bob.export/src/lib.rs work/clients/t400_refund_bob.export/verifying_key.solana.bin work/clients/t400_refund_bob.proof/proof.bin work/clients/t400_refund_bob.proof/public_inputs.bin work/service-a/addresses.txt work/service-a/claims.txt
'''.split())
assert len(fixed)==400 and hashlib.sha256('\n'.join(sorted(fixed)).encode()).hexdigest()=='defc2ab69ea520d8823a0d2566a9c142795103b02db65a19170bb2fc44961007','the files the V53A gate writes under names that are the same on every machine'
# Every application proof the service made in that run is kept under a name that ends with the slot the service
# was told when it made it. The slots are the validator's and differ from run to run. Without the slot, the names
# and how many there are of each do not: eighteen proofs, each as nine files in the work folder of the copy that
# made it and the line of the circuit tool that verified it again.
PROVED={'service-a':{'claim-47474747-creator-v5':1,'claim-47474747-platform-v6':1,'fill-11-v1':1,'fill-15-v2':1,'fill-26-v4':1,'fill-27-v3':1,'fill-41-v7':2,'fill-46-v1':1,'fill-47-v8':2,'fill-58-v9':1,'fill-59-v10':1,'fill-75-v11':1,'open-47474747':1,'open-48484848':2},'service-b':{'fill-27-v3':1}}
PARTS=['.export/Cargo.toml','.export/README.md','.export/instruction_data.bin','.export/proof.solana.bin','.export/public_inputs.solana.bin','.export/src/lib.rs','.export/verifying_key.solana.bin','.proof/proof.bin','.proof/public_inputs.bin']
w1=manifest(v53a,'v53a-results.sha256',fixed,False);met={}
for n in sorted(set(w1)-fixed):
    m=re.fullmatch(r'evidence/verify-(service-[ab])-([a-z0-9-]+)-s(\d+)\.txt',n) or re.fullmatch(r'work/(service-[ab])/([a-z0-9-]+)-s(\d+)(\.(?:export|proof)/.+)',n);assert m,n
    met.setdefault(m.group(1),{}).setdefault(m.group(2),{}).setdefault(m.group(3),set()).add(m.group(4) if m.lastindex==4 else 'verify')
assert {w:{b:len(v) for b,v in x.items()} for w,x in met.items()}==PROVED and all(parts==set(PARTS)|{'verify'} for x in met.values() for v in x.values() for parts in v.values()),'the proofs the service of V53A made: which, how many, and each whole'
assert len(w1)==400+10*18,'V53A: 580 files'
for n,h in {'program/src/lib.rs':'192370175e80a2632a073bde2922bd41d102e23b657afe2cfd6145cb1aba228e','host/src/core.rs':'f7593ab0212076553675538625ef17ca5946e021d41126e07a850eabefe5d50a','host/src/node.rs':'c4c9a1564422cf6008a4cc7e2175dbd484849e6dc2665b3d63a3a9e85ef454f7','host/src/service.rs':'560e9a0dc384f9766e939c489db76d1979980b43feaa3db8077d50187e954b41','host/src/bin/ghost-service.rs':'72b972fea6bd1db0c03eed2555b5ab9499ae0426692e759b03a3e0c1cfb48bab','host/tests/signed_service.rs':'15f25942ff9124f820f9b15b5c7eb3aa0051a48637b50ab341958fe96dafe3bc','host/Cargo.toml':'44b169d383a22162a09ea15102b4d27bd9052ef9fb70c8cc9aa347e1cf6bd042','host/Cargo.lock':'eab76246f505ac16c066d88249376bb12bfd47c3cb7e43849c4b265177c7581a','bridge.py':'09e68bab4c30237237c319548dd1b82966a73ea523a6158a5e8b9f912174e748','check.py':'49430583bc57d34a4697ef1a1b8430d5c927d2a4c767a186d638f9c61d0939f7','NODE-LEDGER.md':'b61d4d1216565a0d48d20f87657d2a8f6391872324027fe24ac7f1f1be025231','reference/v52a/core.rs':'3950c02772d2034f90f740a9dd607919d7c379245c62819ec167f2344952c2d3'}.items(): assert w1[n]==h,n
# What V53A took from V52A is what V52A sealed: the program it built among it.
for n in ['circuit/Cargo.toml','circuit/Cargo.lock','circuit/rust-toolchain.toml','circuit/src/lib.rs','refund/Cargo.toml','refund/Cargo.lock','refund/rust-toolchain.toml','refund/src/lib.rs','MARKET-DOOR.md','MARKET-PROGRAM.md','MARKET-SERVICE.md','SIGNED-SERVICE.md','ONE-TRANSACTION.md',
          'program/Cargo.toml','program/Cargo.lock','program/src/lib.rs','sbf/ghost_atomic_cpi_gate.so','verifier/Cargo.toml','verifier/src/lib.rs','verifier/market.verifying_key.solana.bin','verifier/refund.verifying_key.solana.bin','spp.so','token.so','tools/xark',
          K49+'circuit.xbc',K49+'vk.bin',R49+'circuit.xbc',R49+'vk.bin']: assert w1[n]==u1[n],n
for n,o in (('reference/v52a/core.rs','host/src/core.rs'),('reference/v52a/service.rs','host/src/service.rs'),('reference/v52a/ghost-service.rs','host/src/bin/ghost-service.rs')): assert w1[n]==u1[o],n
assert (v53a/'evidence/program.sha256').read_text()==f"{w1['sbf/ghost_atomic_cpi_gate.so']}  sbf/ghost_atomic_cpi_gate.so\n"==(v52a/'evidence/program.sha256').read_text(),'V53A record of the program: the one V52A built'
assert (v53a/'evidence/circuit.sha256').read_text()==''.join(f"{w1[x]}  {x}\n" for x in (K49+'circuit.xbc',K49+'vk.bin',R49+'circuit.xbc',R49+'vk.bin')),'V53A circuit and key records'
assert (v53a/'evidence/ledger-genesis.sha256').read_text()==f"{w1['ledger/genesis.bin']}  ledger/genesis.bin\n",'V53A record of the genesis of its ledger'
assert (v53a/'evidence/prior-paths.txt').read_text().splitlines()==[str(x) for x in (p,b,s,t,u,r,g,v46d1,v46d2,v46d3,v46d4,v46d5,v46e1,v47a,v49a,v49b,v50a,v51a,v52a)],'V53A prior paths'
qw=json.loads((v53a/'evidence/gate-status.json').read_text())
assert qw['release']=='BLOCKED' and qw['suite_revision']=='V53A' and qw['the_ledger_as_a_node_tells_it']=='PASSED_LOCAL_VALIDATOR_SEEDED_KEYS' and qw['signed_ledger_run']=='PASSED_LOCAL_VALIDATOR_SEEDED_KEYS' and qw['independent_audit']==qw['production_ceremony']=='NOT_PERFORMED','V53A status'
assert qw['program_sha256']==w1['sbf/ghost_atomic_cpi_gate.so'] and qw['client_source_sha256']==w1['host/src/node.rs'] and qw['validator_version']=='4.3.2' and qw['genesis_hash']==w1['ledger/genesis.bin'] and qw['ticks_per_slot'] in (64,128,256,512) and qw['all_final'] is True,'V53A status: the program, the client and the ledger'
assert tuple(qw[k] for k in ('markets','turns','service_starts','answers_predicted_here','transactions','transactions_that_succeeded','leaves','roots','service_source_changes','common_code_changes','hidden_values_found_in_the_clear'))==(3,24,5,117,65,53,80,44,17,1,0),'V53A status counts'
assert sorted(qw['transactions_that_failed_on_the_ledger'].items())==[('t200_open_late.door','Err(Custom(7434))'),('t300_open_cut.door','Err(Custom(7430))'),('t300_open_padded.door','Err(Custom(7430))'),('t300_open_six_accounts.door','Err(Custom(7430))'),('t300_open_taken.door','Err(Custom(7433))'),('t300_refund_carol_again.door','Err(Custom(7043))'),('t300_refund_carol_cut.door','Err(Custom(7440))'),('t300_refund_carol_five_accounts.door','Err(Custom(7440))'),('t300_refund_carol_padded.door','Err(Custom(7440))'),('t300_sell_alice_back.door','Err(Custom(7442))'),('tick15.door','Err(Custom(7434))'),('tick20.door','Err(Custom(7435))')] and qw['transactions_refused_before_they_were_sent']=={'tick06.door':'Err(Custom(7435))'},'V53A status: what failed on the ledger, and what was refused before it was sent'
assert 'GHOST V53A THE LEDGER AS A NODE TELLS IT RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (v53a/'evidence/postcheck.txt').read_text(),'V53A checker verdict'
assert re.search(r'^GHOST V53A THE LEDGER AS A NODE TELLS IT RAN markets=3 run_by_the_service=2 run_by_their_creator=1 service_starts=5 turns=24 orders=15 filled=10 paid_back=5 doors_with_their_payload=14 refund_doors_with_their_payload=4 doors_with_a_stage=1 refund_doors_with_a_stage=1 deposits=15 deposits_at_the_pool_itself=1 pool_proofs_of_the_clients=15 failed_on_the_ledger=12 refused_before_it_was_sent=1 leaves=80 history=44 instructions=53 transactions=65 final=65 largest_transaction=2907 first_slot=\d+ last_slot=\d+$',(v53a/'evidence/service-run.txt').read_text(),re.M),'V53A: the line its run ended with'
# V54A: the service by itself. The service as a process with a front door, a clock of its own and a journal, on the
# program V52A built. This gate takes from it everything it runs but the changes it lists: the program -- the file
# V52A built, with its source and its build manifests --, the common code, the build manifest and the lock file of
# the service, the service, its client and its front door (kept beside the changed files, so that the checker can
# say what changed), the verifier crate and the two keys inside the program, the two relation sources with their
# notes, the two circuits and the two verifying keys (the builds of this gate must give them again), the pool and
# token programs and the circuit tool. Its candidate holds exactly the files that gate writes: no more, no fewer.
# Most have the same name on every machine.
fixed54=set('''
DO_NOT_DEPLOY.txt FRONT-DOOR.md MARKET-DOOR.md MARKET-PROGRAM.md MARKET-SERVICE.md NODE-LEDGER.md ONE-TRANSACTION.md SIGNED-SERVICE.md bridge.py check.py circuit/Cargo.lock circuit/Cargo.toml circuit/rust-toolchain.toml circuit/src/lib.rs circuit/target/xark/ghost-amm-note-binding/circuit.xbc circuit/target/xark/ghost-amm-note-binding/vk.bin evidence/bridge.txt evidence/build-circuit.txt evidence/build-refund.txt evidence/circuit.sha256 evidence/door-a.txt evidence/door-b.txt evidence/gate-status.json evidence/genesis.txt evidence/ledger-genesis.sha256 evidence/ledger.txt evidence/postcheck.txt evidence/prior-paths.txt evidence/program.sha256 evidence/service-a.asked.txt evidence/service-a.stderr.txt evidence/service-b.asked.txt evidence/service-b.stderr.txt evidence/service-run.txt evidence/setup-refund.txt evidence/setup.txt evidence/sources.sha256 evidence/validator-version.txt evidence/validator.json evidence/validator.stdout.txt evidence/validator.txt evidence/verify-clients-t300_refund_alice.txt evidence/verify-clients-t300_refund_bob.txt evidence/verify-clients-t300_refund_carol.txt evidence/verify-clients-t300_refund_dust.txt evidence/verify-clients-t300_sell_alice_back.txt evidence/verify-clients-t400_open_alone.txt evidence/verify-clients-t400_refund_bob.txt evidence/xark-version.txt fixtures/master.txt fixtures/pools.txt fixtures/ring.txt fixtures/roles.txt genesis/accounts.tsv genesis/programs.tsv genesis/validator-accounts/3TeRu8UfgdkNi3D8c9o6QntCtuEpoPMb2WDu1d7tmptw.json genesis/validator-accounts/3hwNJ1qc2xSaMeHtmE8L7MhYdRuUMkBpjbZRdiJFArQd.json genesis/validator-accounts/5nfm4XZA9V88fZmQ218AzM4kanToFX5Z7QGrXvTZqX33.json genesis/validator-accounts/5oEzAP4izB65uRm2yDAEf9oALGwHpWkDfyKb8zBY3euC.json genesis/validator-accounts/5sAHJgXjaUPK3X1YQWV9x2ZvaS9VVaS3ENzFCNE8nzDu.json genesis/validator-accounts/5w5aSyzkAmgYBcG3qop5EuLgpbMhAe7rnneuFkGjYKYc.json genesis/validator-accounts/6ZySCUmY6AVtwNwXSroAdcUAPCsbsoRYz8RQSvcusZQL.json genesis/validator-accounts/6j8W37jZH14euYAPdhDxkPyJWWjJY6LrQ87azHcNVDQJ.json genesis/validator-accounts/6zhxgpAn7bnvR4vgWHZK36Z75vH8zXZDdV7w9dRHqf4C.json genesis/validator-accounts/777pvSGe5LaBd9nCczvE2FXEauiwtfGJ5XRpjKyniGor.json genesis/validator-accounts/7momTbbWXDQkFjhxGcQMpDUHUfDr3jhvMq9JVefv42f3.json genesis/validator-accounts/7oSLkSMK7HoMoij4oj6hFLbrbJQ79RryHdjJqpc6YULs.json genesis/validator-accounts/8ZfKtzK7ZX8rtGhAqUDS4MVPT143o1FwKjw2aBwta8bE.json genesis/validator-accounts/AUwdNcUwqUeHScttGYKw9dEGboU6Lc8Ha2ij5VzZ6n2V.json genesis/validator-accounts/BSKUxf5FgrAbq27jtnyP2VBBVVDiNCHDi7zsdELDnEWK.json genesis/validator-accounts/CaM8DbtJ2mSecgaHYo9xeT7VSKq7AnaqEUm5p7e5LW4a.json genesis/validator-accounts/CiNmas621VuyofiDSrEPfTXHKrdZuB6jMKECyNiMpLXE.json genesis/validator-accounts/DKe1zpauK5NTSyrfeJGA4mA88iVRzRY7dv879TTFLTeB.json genesis/validator-accounts/EMhx6UQHJ8AXUtpCQNNtqpJNEsudPhv24QoeuKMRkNtU.json genesis/validator-accounts/EienwBSpsbAetT3RAAMzVA9rB5RHgCF7yTH7FFST6AK5.json genesis/validator-accounts/Ft3NfQqJASxPxAWeLhWb38v4Xie7Yw8kkMewhcR2hPKK.json genesis/validator-accounts/HimLMe3QvhmJeWxR8uaBx9Ca6B7CiyoNb5pTB5bevJHN.json genesis/validator-accounts/HojugfzQZNNZVX7Ln5JWTSVu6Z6VhyJTLsiJ7vV1a2HD.json host/Cargo.lock host/Cargo.toml host/src/bin/ghost-service.rs host/src/core.rs host/src/door.rs host/src/node.rs host/src/service.rs host/tests/signed_service.rs ledger/genesis.bin program/Cargo.lock program/Cargo.toml program/src/lib.rs reference/v53a/core.rs reference/v53a/ghost-service.rs reference/v53a/node.rs reference/v53a/service.rs refund/Cargo.lock refund/Cargo.toml refund/rust-toolchain.toml refund/src/lib.rs refund/target/xark/ghost-amm-note-binding/circuit.xbc refund/target/xark/ghost-amm-note-binding/vk.bin sbf/ghost_atomic_cpi_gate.so snapshots/000-registration.ix.bin snapshots/000-registration.tx.bin snapshots/001-activation.ix.bin snapshots/001-activation.tx.bin snapshots/002-create_t300.ix.bin snapshots/002-create_t300.market.bin snapshots/002-create_t300.tx.bin
snapshots/003-create_t200.ix.bin snapshots/003-create_t200.market.bin snapshots/003-create_t200.tx.bin snapshots/004-create_t400.ix.bin snapshots/004-create_t400.market.bin snapshots/004-create_t400.tx.bin snapshots/005-t200_lamport_of_a_stranger.ix.bin snapshots/005-t200_lamport_of_a_stranger.tree.bin snapshots/005-t200_lamport_of_a_stranger.tx.bin snapshots/006-supply_t300.ix.bin snapshots/006-supply_t300.tree.bin snapshots/006-supply_t300.tx.bin snapshots/007-supply_t200.ix.bin snapshots/007-supply_t200.tree.bin snapshots/007-supply_t200.tx.bin snapshots/008-supply_t400.ix.bin snapshots/008-supply_t400.tree.bin snapshots/008-supply_t400.tx.bin snapshots/009-fund_alice.ix.bin snapshots/009-fund_alice.tree.bin snapshots/009-fund_alice.tx.bin snapshots/010-fund_carol.ix.bin snapshots/010-fund_carol.tree.bin snapshots/010-fund_carol.tx.bin snapshots/011-t300_open.door.ix.bin snapshots/011-t300_open.door.market.bin snapshots/011-t300_open.door.payload.bin snapshots/011-t300_open.door.tree.bin snapshots/011-t300_open.door.tx.bin snapshots/012-t300_buy_bob.ix.bin snapshots/012-t300_buy_bob.tree.bin snapshots/012-t300_buy_bob.tx.bin snapshots/013-tick01.door.ix.bin snapshots/013-tick01.door.market.bin snapshots/013-tick01.door.payload.bin snapshots/013-tick01.door.tree.bin snapshots/013-tick01.door.tx.bin snapshots/014-t300_buy_alice.ix.bin snapshots/014-t300_buy_alice.tree.bin snapshots/014-t300_buy_alice.tx.bin snapshots/015-pool_deposit_by_a_stranger.ix.bin snapshots/015-pool_deposit_by_a_stranger.tree.bin snapshots/015-pool_deposit_by_a_stranger.tx.bin snapshots/016-pool_record_forged.ix.bin snapshots/016-pool_record_forged.tx.bin snapshots/017-tick03.door.ix.bin snapshots/017-tick03.door.market.bin snapshots/017-tick03.door.payload.bin snapshots/017-tick03.door.tree.bin snapshots/017-tick03.door.tx.bin snapshots/018-t300_buy_carol.ix.bin snapshots/018-t300_buy_carol.tree.bin snapshots/018-t300_buy_carol.tx.bin snapshots/019-t300_order_for_no_address.ix.bin snapshots/019-t300_order_for_no_address.tree.bin snapshots/019-t300_order_for_no_address.tx.bin snapshots/020-t300_order_for_a_dead_end.ix.bin snapshots/020-t300_order_for_a_dead_end.tree.bin snapshots/020-t300_order_for_a_dead_end.tx.bin snapshots/021-t300_dust_of_a_stranger.ix.bin snapshots/021-t300_dust_of_a_stranger.tree.bin snapshots/021-t300_dust_of_a_stranger.tx.bin snapshots/022-t300_sell_alice.ix.bin snapshots/022-t300_sell_alice.tree.bin snapshots/022-t300_sell_alice.tx.bin snapshots/023-t300_buy_bob_more.ix.bin snapshots/023-t300_buy_bob_more.tree.bin snapshots/023-t300_buy_bob_more.tx.bin snapshots/024-tick06b.door.ix.bin snapshots/024-tick06b.door.market.bin snapshots/024-tick06b.door.payload.bin snapshots/024-tick06b.door.tree.bin snapshots/024-tick06b.door.tx.bin snapshots/025-pool_deposit_in_between.ix.bin snapshots/025-pool_deposit_in_between.tree.bin snapshots/025-pool_deposit_in_between.tx.bin snapshots/026-tick07.door.ix.bin snapshots/026-tick07.door.market.bin snapshots/026-tick07.door.payload.bin snapshots/026-tick07.door.tree.bin snapshots/026-tick07.door.tx.bin snapshots/027-tick09.door.ix.bin snapshots/027-tick09.door.market.bin snapshots/027-tick09.door.payload.bin snapshots/027-tick09.door.tree.bin snapshots/027-tick09.door.tx.bin snapshots/028-tick10.door.ix.bin snapshots/028-tick10.door.market.bin snapshots/028-tick10.door.payload.bin snapshots/028-tick10.door.tree.bin snapshots/028-tick10.door.tx.bin snapshots/029-t300_refund_carol.door.ix.bin snapshots/029-t300_refund_carol.door.payload.bin snapshots/029-t300_refund_carol.door.tree.bin snapshots/029-t300_refund_carol.door.tx.bin snapshots/030-t300_buy_bob_to_graduation.ix.bin snapshots/030-t300_buy_bob_to_graduation.tree.bin snapshots/030-t300_buy_bob_to_graduation.tx.bin snapshots/031-tick13.door.ix.bin snapshots/031-tick13.door.market.bin snapshots/031-tick13.door.payload.bin snapshots/031-tick13.door.tree.bin snapshots/031-tick13.door.tx.bin snapshots/032-t200_buy_bob.ix.bin
snapshots/032-t200_buy_bob.tree.bin snapshots/032-t200_buy_bob.tx.bin snapshots/033-t300_pool_buy_alice.ix.bin snapshots/033-t300_pool_buy_alice.tree.bin snapshots/033-t300_pool_buy_alice.tx.bin snapshots/034-t300_refund_dust.door.ix.bin snapshots/034-t300_refund_dust.door.payload.bin snapshots/034-t300_refund_dust.door.tree.bin snapshots/034-t300_refund_dust.door.tx.bin snapshots/035-tick16.door.ix.bin snapshots/035-tick16.door.market.bin snapshots/035-tick16.door.payload.bin snapshots/035-tick16.door.tree.bin snapshots/035-tick16.door.tx.bin snapshots/036-t200_open.door.ix.bin snapshots/036-t200_open.door.market.bin snapshots/036-t200_open.door.payload.bin snapshots/036-t200_open.door.tree.bin snapshots/036-t200_open.door.tx.bin snapshots/037-tick17.door.ix.bin snapshots/037-tick17.door.market.bin snapshots/037-tick17.door.payload.bin snapshots/037-tick17.door.tree.bin snapshots/037-tick17.door.tx.bin snapshots/038-t300_pool_sell_bob.ix.bin snapshots/038-t300_pool_sell_bob.tree.bin snapshots/038-t300_pool_sell_bob.tx.bin snapshots/039-t300_pool_sell_alice.ix.bin snapshots/039-t300_pool_sell_alice.tree.bin snapshots/039-t300_pool_sell_alice.tx.bin snapshots/040-tick19.door.ix.bin snapshots/040-tick19.door.market.bin snapshots/040-tick19.door.payload.bin snapshots/040-tick19.door.tree.bin snapshots/040-tick19.door.tx.bin snapshots/041-t400_open_alone.begin.ix.bin snapshots/041-t400_open_alone.begin.tx.bin snapshots/042-t400_open_alone.write0.ix.bin snapshots/042-t400_open_alone.write0.tx.bin snapshots/043-t400_open_alone.door.ix.bin snapshots/043-t400_open_alone.door.market.bin snapshots/043-t400_open_alone.door.payload.bin snapshots/043-t400_open_alone.door.tree.bin snapshots/043-t400_open_alone.door.tx.bin snapshots/044-t400_buy_bob.ix.bin snapshots/044-t400_buy_bob.tree.bin snapshots/044-t400_buy_bob.tx.bin snapshots/045-tick20_by_a_stranger.door.ix.bin snapshots/045-tick20_by_a_stranger.door.market.bin snapshots/045-tick20_by_a_stranger.door.payload.bin snapshots/045-tick20_by_a_stranger.door.tree.bin snapshots/045-tick20_by_a_stranger.door.tx.bin snapshots/046-t300_buy_alice_late.ix.bin snapshots/046-t300_buy_alice_late.tree.bin snapshots/046-t300_buy_alice_late.tx.bin snapshots/047-t300_buy_bob_low.ix.bin snapshots/047-t300_buy_bob_low.tree.bin snapshots/047-t300_buy_bob_low.tx.bin snapshots/048-t300_refund_alice.door.ix.bin snapshots/048-t300_refund_alice.door.payload.bin snapshots/048-t300_refund_alice.door.tree.bin snapshots/048-t300_refund_alice.door.tx.bin snapshots/049-t300_refund_bob.door.ix.bin snapshots/049-t300_refund_bob.door.payload.bin snapshots/049-t300_refund_bob.door.tree.bin snapshots/049-t300_refund_bob.door.tx.bin snapshots/050-t400_refund_bob.begin.ix.bin snapshots/050-t400_refund_bob.begin.tx.bin snapshots/051-t400_refund_bob.door.ix.bin snapshots/051-t400_refund_bob.door.payload.bin snapshots/051-t400_refund_bob.door.tree.bin snapshots/051-t400_refund_bob.door.tx.bin snapshots/052-t300_pool_buy_carol.ix.bin snapshots/052-t300_pool_buy_carol.tree.bin snapshots/052-t300_pool_buy_carol.tx.bin snapshots/053-tick22.door.ix.bin snapshots/053-tick22.door.market.bin snapshots/053-tick22.door.payload.bin snapshots/053-tick22.door.tree.bin snapshots/053-tick22.door.tx.bin snapshots/054-t200_buy_bob_unasked.ix.bin snapshots/054-t200_buy_bob_unasked.tree.bin snapshots/054-t200_buy_bob_unasked.tx.bin snapshots/055-free01.door.ix.bin snapshots/055-free01.door.market.bin snapshots/055-free01.door.payload.bin snapshots/055-free01.door.tree.bin snapshots/055-free01.door.tx.bin snapshots/accounts.tsv snapshots/activation.ring.bin snapshots/addresses.tsv snapshots/final-t200.market.bin snapshots/final-t300.market.bin snapshots/final-t400.market.bin snapshots/final.tree.bin snapshots/instructions.tsv snapshots/lamports.tsv snapshots/leaves.tsv snapshots/notes.tsv snapshots/records.tsv snapshots/refusals.tsv snapshots/refused-t200_open_late.door.ix.bin snapshots/refused-t200_open_late.door.tx.bin
snapshots/refused-t300_open_cut.door.ix.bin snapshots/refused-t300_open_cut.door.tx.bin snapshots/refused-t300_open_padded.door.ix.bin snapshots/refused-t300_open_padded.door.tx.bin snapshots/refused-t300_open_six_accounts.door.ix.bin snapshots/refused-t300_open_six_accounts.door.tx.bin snapshots/refused-t300_open_taken.door.ix.bin snapshots/refused-t300_open_taken.door.tx.bin snapshots/refused-t300_refund_carol_again.door.ix.bin snapshots/refused-t300_refund_carol_again.door.tx.bin snapshots/refused-t300_refund_carol_cut.door.ix.bin snapshots/refused-t300_refund_carol_cut.door.tx.bin snapshots/refused-t300_refund_carol_five_accounts.door.ix.bin snapshots/refused-t300_refund_carol_five_accounts.door.tx.bin snapshots/refused-t300_refund_carol_padded.door.ix.bin snapshots/refused-t300_refund_carol_padded.door.tx.bin snapshots/refused-t300_sell_alice_back.door.ix.bin snapshots/refused-t300_sell_alice_back.door.tx.bin snapshots/refused-tick15.door.ix.bin snapshots/refused-tick15.door.tx.bin snapshots/refused-tick20.door.ix.bin snapshots/refused-tick20.door.tx.bin snapshots/registration.ring.bin snapshots/script.tsv snapshots/timing.tsv snapshots/tokens.tsv snapshots/unsent-tick06.door.ix.bin snapshots/unsent-tick06.door.tx.bin snapshots/unsent.tsv spp.so token.so tools/xark verifier/Cargo.toml verifier/market.verifying_key.solana.bin verifier/refund.verifying_key.solana.bin verifier/src/lib.rs work/clients/t300_refund_alice.export/Cargo.toml work/clients/t300_refund_alice.export/README.md work/clients/t300_refund_alice.export/instruction_data.bin work/clients/t300_refund_alice.export/proof.solana.bin work/clients/t300_refund_alice.export/public_inputs.solana.bin work/clients/t300_refund_alice.export/src/lib.rs work/clients/t300_refund_alice.export/verifying_key.solana.bin work/clients/t300_refund_alice.proof/proof.bin work/clients/t300_refund_alice.proof/public_inputs.bin work/clients/t300_refund_bob.export/Cargo.toml work/clients/t300_refund_bob.export/README.md work/clients/t300_refund_bob.export/instruction_data.bin work/clients/t300_refund_bob.export/proof.solana.bin work/clients/t300_refund_bob.export/public_inputs.solana.bin work/clients/t300_refund_bob.export/src/lib.rs work/clients/t300_refund_bob.export/verifying_key.solana.bin work/clients/t300_refund_bob.proof/proof.bin work/clients/t300_refund_bob.proof/public_inputs.bin work/clients/t300_refund_carol.export/Cargo.toml work/clients/t300_refund_carol.export/README.md work/clients/t300_refund_carol.export/instruction_data.bin work/clients/t300_refund_carol.export/proof.solana.bin work/clients/t300_refund_carol.export/public_inputs.solana.bin work/clients/t300_refund_carol.export/src/lib.rs work/clients/t300_refund_carol.export/verifying_key.solana.bin work/clients/t300_refund_carol.proof/proof.bin work/clients/t300_refund_carol.proof/public_inputs.bin work/clients/t300_refund_dust.export/Cargo.toml work/clients/t300_refund_dust.export/README.md work/clients/t300_refund_dust.export/instruction_data.bin work/clients/t300_refund_dust.export/proof.solana.bin work/clients/t300_refund_dust.export/public_inputs.solana.bin work/clients/t300_refund_dust.export/src/lib.rs work/clients/t300_refund_dust.export/verifying_key.solana.bin work/clients/t300_refund_dust.proof/proof.bin work/clients/t300_refund_dust.proof/public_inputs.bin work/clients/t300_sell_alice_back.export/Cargo.toml work/clients/t300_sell_alice_back.export/README.md work/clients/t300_sell_alice_back.export/instruction_data.bin work/clients/t300_sell_alice_back.export/proof.solana.bin work/clients/t300_sell_alice_back.export/public_inputs.solana.bin work/clients/t300_sell_alice_back.export/src/lib.rs work/clients/t300_sell_alice_back.export/verifying_key.solana.bin work/clients/t300_sell_alice_back.proof/proof.bin work/clients/t300_sell_alice_back.proof/public_inputs.bin work/clients/t400_open_alone.export/Cargo.toml work/clients/t400_open_alone.export/README.md
work/clients/t400_open_alone.export/instruction_data.bin work/clients/t400_open_alone.export/proof.solana.bin work/clients/t400_open_alone.export/public_inputs.solana.bin work/clients/t400_open_alone.export/src/lib.rs work/clients/t400_open_alone.export/verifying_key.solana.bin work/clients/t400_open_alone.proof/proof.bin work/clients/t400_open_alone.proof/public_inputs.bin work/clients/t400_refund_bob.export/Cargo.toml work/clients/t400_refund_bob.export/README.md work/clients/t400_refund_bob.export/instruction_data.bin work/clients/t400_refund_bob.export/proof.solana.bin work/clients/t400_refund_bob.export/public_inputs.solana.bin work/clients/t400_refund_bob.export/src/lib.rs work/clients/t400_refund_bob.export/verifying_key.solana.bin work/clients/t400_refund_bob.proof/proof.bin work/clients/t400_refund_bob.proof/public_inputs.bin work/service-a/addresses.txt work/service-a/claims.txt work/service-a/journal.tsv work/service-b/journal.tsv
'''.split())
assert len(fixed54)==418 and hashlib.sha256('\n'.join(sorted(fixed54)).encode()).hexdigest()=='043184ae7a62919436968194bb3edbb13b5e3bedba443be7338805054d8d746c','the files the V54A gate writes under names that are the same on every machine'
# Every application proof the service made in that run is kept under a name that ends with the slot the service
# was told when it made it. The slots are the validator's and differ from run to run. Without the slot, the names
# and how many there are of each do not: nineteen proofs, each as nine files in the work folder of the copy that
# made it and the line of the circuit tool that verified it again.
PROVED54={'service-a':{'claim-47474747-creator-v5':1,'claim-47474747-platform-v6':1,'fill-11-v1':1,'fill-15-v2':1,'fill-26-v4':1,'fill-27-v3':1,'fill-42-v7':2,'fill-47-v1':1,'fill-48-v8':2,'fill-59-v9':1,'fill-60-v10':1,'fill-76-v11':1,'fill-81-v2':1,'open-47474747':1,'open-48484848':2},'service-b':{'fill-27-v3':1}}
x1=manifest(v54a,'v54a-results.sha256',fixed54,False);met54={}
for n in sorted(set(x1)-fixed54):
    m=re.fullmatch(r'evidence/verify-(service-[ab])-([a-z0-9-]+)-s(\d+)\.txt',n) or re.fullmatch(r'work/(service-[ab])/([a-z0-9-]+)-s(\d+)(\.(?:export|proof)/.+)',n);assert m,n
    met54.setdefault(m.group(1),{}).setdefault(m.group(2),{}).setdefault(m.group(3),set()).add(m.group(4) if m.lastindex==4 else 'verify')
assert {w:{b:len(v) for b,v in x.items()} for w,x in met54.items()}==PROVED54 and all(parts==set(PARTS)|{'verify'} for x in met54.values() for v in x.values() for parts in v.values()),'the proofs the service of V54A made: which, how many, and each whole'
assert len(x1)==418+10*19,'V54A: 608 files'
for n,h in {'program/src/lib.rs':'192370175e80a2632a073bde2922bd41d102e23b657afe2cfd6145cb1aba228e','host/src/core.rs':'f7593ab0212076553675538625ef17ca5946e021d41126e07a850eabefe5d50a','host/src/node.rs':'86ef0e4a6cf78cdc2076cf23f7a8db5a7d203cdb95c7ec023af42ad34d98ff88','host/src/door.rs':'5fcb456490d69dea1027af408074f81e160870a6cf40174a0206b058ec7e6404','host/src/service.rs':'a7d440b4ed542f28bc7818e1c63db8ebf916c348714397ec78c147db24f5cf80','host/src/bin/ghost-service.rs':'6b26603e28cb414b38fead16b9a4849ce72cf79b497cf3f216da1a8829a157e2','host/tests/signed_service.rs':'609d9b939f23f96d2e1203ef79e23675b588d0b8a25c6244bfbe1c17d60c3c96','host/Cargo.toml':'44b169d383a22162a09ea15102b4d27bd9052ef9fb70c8cc9aa347e1cf6bd042','host/Cargo.lock':'eab76246f505ac16c066d88249376bb12bfd47c3cb7e43849c4b265177c7581a','bridge.py':'3f82e090f9726d53daa5bfde4b1b4acc176e6a5792b7dda61bf2b2e25045c17c','check.py':'4775ac2f49fe77ff34b688f06aa97ed1bb4160df62dfd20b2ff2c7727ba051c3','FRONT-DOOR.md':'cbc15eaca7d07499d476f44611e0d372b821ba2a354a2cfc355203b2d2f53da8','reference/v53a/core.rs':'f7593ab0212076553675538625ef17ca5946e021d41126e07a850eabefe5d50a'}.items(): assert x1[n]==h,n
# What V54A took from V53A is what V53A sealed: the program V52A built among it, and the common code.
for n in ['circuit/Cargo.toml','circuit/Cargo.lock','circuit/rust-toolchain.toml','circuit/src/lib.rs','refund/Cargo.toml','refund/Cargo.lock','refund/rust-toolchain.toml','refund/src/lib.rs','MARKET-DOOR.md','MARKET-PROGRAM.md','MARKET-SERVICE.md','SIGNED-SERVICE.md','ONE-TRANSACTION.md','NODE-LEDGER.md',
          'program/Cargo.toml','program/Cargo.lock','program/src/lib.rs','sbf/ghost_atomic_cpi_gate.so','verifier/Cargo.toml','verifier/src/lib.rs','verifier/market.verifying_key.solana.bin','verifier/refund.verifying_key.solana.bin','spp.so','token.so','tools/xark',
          'host/Cargo.toml','host/Cargo.lock','host/src/core.rs',K49+'circuit.xbc',K49+'vk.bin',R49+'circuit.xbc',R49+'vk.bin']: assert x1[n]==w1[n],n
for n,o in (('reference/v53a/core.rs','host/src/core.rs'),('reference/v53a/node.rs','host/src/node.rs'),('reference/v53a/service.rs','host/src/service.rs'),('reference/v53a/ghost-service.rs','host/src/bin/ghost-service.rs')): assert x1[n]==w1[o],n
assert (v54a/'evidence/program.sha256').read_text()==f"{x1['sbf/ghost_atomic_cpi_gate.so']}  sbf/ghost_atomic_cpi_gate.so\n"==(v53a/'evidence/program.sha256').read_text(),'V54A record of the program: the one V52A built'
assert (v54a/'evidence/circuit.sha256').read_text()==''.join(f"{x1[x]}  {x}\n" for x in (K49+'circuit.xbc',K49+'vk.bin',R49+'circuit.xbc',R49+'vk.bin')),'V54A circuit and key records'
assert (v54a/'evidence/ledger-genesis.sha256').read_text()==f"{x1['ledger/genesis.bin']}  ledger/genesis.bin\n",'V54A record of the genesis of its ledger'
assert (v54a/'evidence/prior-paths.txt').read_text().splitlines()==[str(x) for x in (p,b,s,t,u,r,g,v46d1,v46d2,v46d3,v46d4,v46d5,v46e1,v47a,v49a,v49b,v50a,v51a,v52a,v53a)],'V54A prior paths'
qx=json.loads((v54a/'evidence/gate-status.json').read_text())
assert qx['release']=='BLOCKED' and qx['suite_revision']=='V54A' and qx['the_service_by_itself']=='PASSED_LOCAL_VALIDATOR_SEEDED_KEYS' and qx['signed_ledger_run']=='PASSED_LOCAL_VALIDATOR_SEEDED_KEYS' and qx['independent_audit']==qx['production_ceremony']=='NOT_PERFORMED','V54A status'
assert qx['program_sha256']==x1['sbf/ghost_atomic_cpi_gate.so'] and qx['front_door_source_sha256']==x1['host/src/door.rs'] and qx['validator_version']=='4.3.2' and qx['genesis_hash']==x1['ledger/genesis.bin'] and qx['ticks_per_slot'] in (64,128,256,512) and qx['all_final'] is True,'V54A status: the program, the front door and the ledger'
assert tuple(qx[k] for k in ('markets','turns','service_starts','answers_predicted_here','transactions','transactions_that_succeeded','leaves','roots','service_source_changes','client_source_changes','common_code_changes','questions_at_the_doors','journal_lines_accounted_for','hidden_values_found_in_the_clear'))==(3,24,6,141,68,56,85,47,17,5,0,68,87,0),'V54A status counts'
assert sorted(qx['transactions_that_failed_on_the_ledger'].items())==[('t200_open_late.door','Err(Custom(7434))'),('t300_open_cut.door','Err(Custom(7430))'),('t300_open_padded.door','Err(Custom(7430))'),('t300_open_six_accounts.door','Err(Custom(7430))'),('t300_open_taken.door','Err(Custom(7433))'),('t300_refund_carol_again.door','Err(Custom(7043))'),('t300_refund_carol_cut.door','Err(Custom(7440))'),('t300_refund_carol_five_accounts.door','Err(Custom(7440))'),('t300_refund_carol_padded.door','Err(Custom(7440))'),('t300_sell_alice_back.door','Err(Custom(7442))'),('tick15.door','Err(Custom(7434))'),('tick20.door','Err(Custom(7435))')] and qx['transactions_refused_before_they_were_sent']=={'tick06.door':'Err(Custom(7435))'},'V54A status: what failed on the ledger, and what was refused before it was sent'
assert 'GHOST V54A THE SERVICE BY ITSELF RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (v54a/'evidence/postcheck.txt').read_text(),'V54A checker verdict'
assert re.search(r'^GHOST V54A THE SERVICE BY ITSELF RAN markets=3 run_by_the_service=2 run_by_their_creator=1 service_starts=6 turns=24 turns_nobody_asked_for=2 deliveries_nobody_asked_for=1 orders=16 filled=11 paid_back=5 doors_with_their_payload=15 refund_doors_with_their_payload=4 doors_with_a_stage=1 refund_doors_with_a_stage=1 deposits=16 deposits_at_the_pool_itself=2 pool_proofs_of_the_clients=15 failed_on_the_ledger=12 refused_before_it_was_sent=1 leaves=85 history=47 instructions=56 transactions=68 final=68 largest_transaction=2907 first_slot=\d+ last_slot=\d+$',(v54a/'evidence/service-run.txt').read_text(),re.M),'V54A: the line its run ended with'
# V54B: the suite. The service with a record of the ledger, a beginning from the tree as the ledger holds it, an
# indexer whose word it checks and one view of a market for the public, on the program V52A built. This gate
# takes from it everything it runs but the changes it lists: the program -- the file V52A built, with its source
# and its build manifests --, the build manifest and the lock file of the service, its client for a node, its front
# door and the lines that put its binary together, the service and the common code (kept beside the changed
# files, so that the checker can say what changed), the verifier crate and the two keys inside the program, the
# two relation sources with their notes, the two circuits and the two verifying keys (the builds of this gate
# must give them again), the pool and token programs and the circuit tool. Its candidate holds exactly the files
# that gate writes: no more, no fewer. Most have the same name on every machine.
fixed54b=set('''
DO_NOT_DEPLOY.txt FRONT-DOOR.md MARKET-DOOR.md MARKET-PROGRAM.md MARKET-SERVICE.md NODE-LEDGER.md ONE-TRANSACTION.md SIGNED-SERVICE.md SUITE.md bridge.py check.py circuit/Cargo.lock circuit/Cargo.toml circuit/rust-toolchain.toml circuit/src/lib.rs circuit/target/xark/ghost-amm-note-binding/circuit.xbc circuit/target/xark/ghost-amm-note-binding/vk.bin evidence/bridge.txt evidence/build-circuit.txt evidence/build-refund.txt evidence/circuit.sha256 evidence/door-a.txt evidence/door-b.txt evidence/door-c.txt evidence/door-x.txt evidence/gate-status.json evidence/genesis.txt evidence/indexer.txt evidence/ledger-genesis.sha256 evidence/ledger.txt evidence/postcheck.txt evidence/prior-paths.txt evidence/program.sha256 evidence/service-a.asked.txt evidence/service-a.stderr.txt evidence/service-b.asked.txt evidence/service-b.stderr.txt evidence/service-c.asked.txt evidence/service-c.stderr.txt evidence/service-open.stderr.txt evidence/service-run.txt evidence/service-x.asked.txt evidence/service-x.stderr.txt evidence/setup-refund.txt evidence/setup.txt evidence/sources.sha256 evidence/validator-version.txt evidence/validator.json evidence/validator.stdout.txt evidence/validator.txt evidence/verify-clients-t300_refund_alice.txt evidence/verify-clients-t300_refund_bob.txt evidence/verify-clients-t300_refund_carol.txt evidence/verify-clients-t300_refund_dust.txt evidence/verify-clients-t300_sell_alice_back.txt evidence/verify-clients-t400_open_alone.txt evidence/verify-clients-t400_refund_bob.txt evidence/xark-version.txt fixtures/master.txt fixtures/pools.txt fixtures/ring.txt fixtures/roles.txt genesis/accounts.tsv genesis/programs.tsv genesis/validator-accounts/3TeRu8UfgdkNi3D8c9o6QntCtuEpoPMb2WDu1d7tmptw.json genesis/validator-accounts/3hwNJ1qc2xSaMeHtmE8L7MhYdRuUMkBpjbZRdiJFArQd.json genesis/validator-accounts/5nfm4XZA9V88fZmQ218AzM4kanToFX5Z7QGrXvTZqX33.json genesis/validator-accounts/5oEzAP4izB65uRm2yDAEf9oALGwHpWkDfyKb8zBY3euC.json genesis/validator-accounts/5sAHJgXjaUPK3X1YQWV9x2ZvaS9VVaS3ENzFCNE8nzDu.json genesis/validator-accounts/5w5aSyzkAmgYBcG3qop5EuLgpbMhAe7rnneuFkGjYKYc.json genesis/validator-accounts/6ZySCUmY6AVtwNwXSroAdcUAPCsbsoRYz8RQSvcusZQL.json genesis/validator-accounts/6j8W37jZH14euYAPdhDxkPyJWWjJY6LrQ87azHcNVDQJ.json genesis/validator-accounts/6zhxgpAn7bnvR4vgWHZK36Z75vH8zXZDdV7w9dRHqf4C.json genesis/validator-accounts/777pvSGe5LaBd9nCczvE2FXEauiwtfGJ5XRpjKyniGor.json genesis/validator-accounts/7momTbbWXDQkFjhxGcQMpDUHUfDr3jhvMq9JVefv42f3.json genesis/validator-accounts/7oSLkSMK7HoMoij4oj6hFLbrbJQ79RryHdjJqpc6YULs.json genesis/validator-accounts/8ZfKtzK7ZX8rtGhAqUDS4MVPT143o1FwKjw2aBwta8bE.json genesis/validator-accounts/AUwdNcUwqUeHScttGYKw9dEGboU6Lc8Ha2ij5VzZ6n2V.json genesis/validator-accounts/BSKUxf5FgrAbq27jtnyP2VBBVVDiNCHDi7zsdELDnEWK.json genesis/validator-accounts/CaM8DbtJ2mSecgaHYo9xeT7VSKq7AnaqEUm5p7e5LW4a.json genesis/validator-accounts/CiNmas621VuyofiDSrEPfTXHKrdZuB6jMKECyNiMpLXE.json genesis/validator-accounts/DKe1zpauK5NTSyrfeJGA4mA88iVRzRY7dv879TTFLTeB.json genesis/validator-accounts/EMhx6UQHJ8AXUtpCQNNtqpJNEsudPhv24QoeuKMRkNtU.json genesis/validator-accounts/EienwBSpsbAetT3RAAMzVA9rB5RHgCF7yTH7FFST6AK5.json genesis/validator-accounts/Ft3NfQqJASxPxAWeLhWb38v4Xie7Yw8kkMewhcR2hPKK.json genesis/validator-accounts/HimLMe3QvhmJeWxR8uaBx9Ca6B7CiyoNb5pTB5bevJHN.json genesis/validator-accounts/HojugfzQZNNZVX7Ln5JWTSVu6Z6VhyJTLsiJ7vV1a2HD.json host/Cargo.lock host/Cargo.toml host/src/bin/ghost-service.rs host/src/core.rs host/src/door.rs host/src/node.rs host/src/service.rs host/tests/signed_service.rs ledger/genesis.bin program/Cargo.lock program/Cargo.toml program/src/lib.rs reference/v54a/core.rs reference/v54a/door.rs reference/v54a/ghost-service.rs reference/v54a/node.rs reference/v54a/service.rs refund/Cargo.lock refund/Cargo.toml refund/rust-toolchain.toml refund/src/lib.rs refund/target/xark/ghost-amm-note-binding/circuit.xbc refund/target/xark/ghost-amm-note-binding/vk.bin
sbf/ghost_atomic_cpi_gate.so snapshots/000-registration.ix.bin snapshots/000-registration.tx.bin snapshots/001-activation.ix.bin snapshots/001-activation.tx.bin snapshots/002-create_t300.ix.bin snapshots/002-create_t300.market.bin snapshots/002-create_t300.tx.bin snapshots/003-create_t200.ix.bin snapshots/003-create_t200.market.bin snapshots/003-create_t200.tx.bin snapshots/004-create_t400.ix.bin snapshots/004-create_t400.market.bin snapshots/004-create_t400.tx.bin snapshots/005-t200_lamport_of_a_stranger.ix.bin snapshots/005-t200_lamport_of_a_stranger.tree.bin snapshots/005-t200_lamport_of_a_stranger.tx.bin snapshots/006-supply_t300.ix.bin snapshots/006-supply_t300.tree.bin snapshots/006-supply_t300.tx.bin snapshots/007-supply_t200.ix.bin snapshots/007-supply_t200.tree.bin snapshots/007-supply_t200.tx.bin snapshots/008-supply_t400.ix.bin snapshots/008-supply_t400.tree.bin snapshots/008-supply_t400.tx.bin snapshots/009-fund_alice.ix.bin snapshots/009-fund_alice.tree.bin snapshots/009-fund_alice.tx.bin snapshots/010-fund_carol.ix.bin snapshots/010-fund_carol.tree.bin snapshots/010-fund_carol.tx.bin snapshots/011-t300_open.door.ix.bin snapshots/011-t300_open.door.market.bin snapshots/011-t300_open.door.payload.bin snapshots/011-t300_open.door.tree.bin snapshots/011-t300_open.door.tx.bin snapshots/012-t300_buy_bob.ix.bin snapshots/012-t300_buy_bob.tree.bin snapshots/012-t300_buy_bob.tx.bin snapshots/013-tick01.door.ix.bin snapshots/013-tick01.door.market.bin snapshots/013-tick01.door.payload.bin snapshots/013-tick01.door.tree.bin snapshots/013-tick01.door.tx.bin snapshots/014-t300_buy_alice.ix.bin snapshots/014-t300_buy_alice.tree.bin snapshots/014-t300_buy_alice.tx.bin snapshots/015-pool_deposit_by_a_stranger.ix.bin snapshots/015-pool_deposit_by_a_stranger.tree.bin snapshots/015-pool_deposit_by_a_stranger.tx.bin snapshots/016-pool_record_forged.ix.bin snapshots/016-pool_record_forged.tx.bin snapshots/017-tick03.door.ix.bin snapshots/017-tick03.door.market.bin snapshots/017-tick03.door.payload.bin snapshots/017-tick03.door.tree.bin snapshots/017-tick03.door.tx.bin snapshots/018-t300_buy_carol.ix.bin snapshots/018-t300_buy_carol.tree.bin snapshots/018-t300_buy_carol.tx.bin snapshots/019-t300_order_for_no_address.ix.bin snapshots/019-t300_order_for_no_address.tree.bin snapshots/019-t300_order_for_no_address.tx.bin snapshots/020-t300_order_for_a_dead_end.ix.bin snapshots/020-t300_order_for_a_dead_end.tree.bin snapshots/020-t300_order_for_a_dead_end.tx.bin snapshots/021-t300_dust_of_a_stranger.ix.bin snapshots/021-t300_dust_of_a_stranger.tree.bin snapshots/021-t300_dust_of_a_stranger.tx.bin snapshots/022-t300_sell_alice.ix.bin snapshots/022-t300_sell_alice.tree.bin snapshots/022-t300_sell_alice.tx.bin snapshots/023-t300_buy_bob_more.ix.bin snapshots/023-t300_buy_bob_more.tree.bin snapshots/023-t300_buy_bob_more.tx.bin snapshots/024-tick06b.door.ix.bin snapshots/024-tick06b.door.market.bin snapshots/024-tick06b.door.payload.bin snapshots/024-tick06b.door.tree.bin snapshots/024-tick06b.door.tx.bin snapshots/025-pool_deposit_in_between.ix.bin snapshots/025-pool_deposit_in_between.tree.bin snapshots/025-pool_deposit_in_between.tx.bin snapshots/026-tick07.door.ix.bin snapshots/026-tick07.door.market.bin snapshots/026-tick07.door.payload.bin snapshots/026-tick07.door.tree.bin snapshots/026-tick07.door.tx.bin snapshots/027-tick09.door.ix.bin snapshots/027-tick09.door.market.bin snapshots/027-tick09.door.payload.bin snapshots/027-tick09.door.tree.bin snapshots/027-tick09.door.tx.bin snapshots/028-tick10.door.ix.bin snapshots/028-tick10.door.market.bin snapshots/028-tick10.door.payload.bin snapshots/028-tick10.door.tree.bin snapshots/028-tick10.door.tx.bin snapshots/029-t300_refund_carol.door.ix.bin snapshots/029-t300_refund_carol.door.payload.bin snapshots/029-t300_refund_carol.door.tree.bin snapshots/029-t300_refund_carol.door.tx.bin snapshots/030-t300_buy_bob_to_graduation.ix.bin snapshots/030-t300_buy_bob_to_graduation.tree.bin
snapshots/030-t300_buy_bob_to_graduation.tx.bin snapshots/031-tick13.door.ix.bin snapshots/031-tick13.door.market.bin snapshots/031-tick13.door.payload.bin snapshots/031-tick13.door.tree.bin snapshots/031-tick13.door.tx.bin snapshots/032-t200_buy_bob.ix.bin snapshots/032-t200_buy_bob.tree.bin snapshots/032-t200_buy_bob.tx.bin snapshots/033-t300_pool_buy_alice.ix.bin snapshots/033-t300_pool_buy_alice.tree.bin snapshots/033-t300_pool_buy_alice.tx.bin snapshots/034-t300_refund_dust.door.ix.bin snapshots/034-t300_refund_dust.door.payload.bin snapshots/034-t300_refund_dust.door.tree.bin snapshots/034-t300_refund_dust.door.tx.bin snapshots/035-tick16.door.ix.bin snapshots/035-tick16.door.market.bin snapshots/035-tick16.door.payload.bin snapshots/035-tick16.door.tree.bin snapshots/035-tick16.door.tx.bin snapshots/036-t200_open.door.ix.bin snapshots/036-t200_open.door.market.bin snapshots/036-t200_open.door.payload.bin snapshots/036-t200_open.door.tree.bin snapshots/036-t200_open.door.tx.bin snapshots/037-tick17.door.ix.bin snapshots/037-tick17.door.market.bin snapshots/037-tick17.door.payload.bin snapshots/037-tick17.door.tree.bin snapshots/037-tick17.door.tx.bin snapshots/038-t300_pool_sell_bob.ix.bin snapshots/038-t300_pool_sell_bob.tree.bin snapshots/038-t300_pool_sell_bob.tx.bin snapshots/039-t300_pool_sell_alice.ix.bin snapshots/039-t300_pool_sell_alice.tree.bin snapshots/039-t300_pool_sell_alice.tx.bin snapshots/040-tick19.door.ix.bin snapshots/040-tick19.door.market.bin snapshots/040-tick19.door.payload.bin snapshots/040-tick19.door.tree.bin snapshots/040-tick19.door.tx.bin snapshots/041-t400_open_alone.begin.ix.bin snapshots/041-t400_open_alone.begin.tx.bin snapshots/042-t400_open_alone.write0.ix.bin snapshots/042-t400_open_alone.write0.tx.bin snapshots/043-t400_open_alone.door.ix.bin snapshots/043-t400_open_alone.door.market.bin snapshots/043-t400_open_alone.door.payload.bin snapshots/043-t400_open_alone.door.tree.bin snapshots/043-t400_open_alone.door.tx.bin snapshots/044-t400_buy_bob.ix.bin snapshots/044-t400_buy_bob.tree.bin snapshots/044-t400_buy_bob.tx.bin snapshots/045-tick20_by_a_stranger.door.ix.bin snapshots/045-tick20_by_a_stranger.door.market.bin snapshots/045-tick20_by_a_stranger.door.payload.bin snapshots/045-tick20_by_a_stranger.door.tree.bin snapshots/045-tick20_by_a_stranger.door.tx.bin snapshots/046-t300_buy_alice_late.ix.bin snapshots/046-t300_buy_alice_late.tree.bin snapshots/046-t300_buy_alice_late.tx.bin snapshots/047-t300_buy_bob_low.ix.bin snapshots/047-t300_buy_bob_low.tree.bin snapshots/047-t300_buy_bob_low.tx.bin snapshots/048-t300_refund_alice.door.ix.bin snapshots/048-t300_refund_alice.door.payload.bin snapshots/048-t300_refund_alice.door.tree.bin snapshots/048-t300_refund_alice.door.tx.bin snapshots/049-t300_refund_bob.door.ix.bin snapshots/049-t300_refund_bob.door.payload.bin snapshots/049-t300_refund_bob.door.tree.bin snapshots/049-t300_refund_bob.door.tx.bin snapshots/050-t400_refund_bob.begin.ix.bin snapshots/050-t400_refund_bob.begin.tx.bin snapshots/051-t400_refund_bob.door.ix.bin snapshots/051-t400_refund_bob.door.payload.bin snapshots/051-t400_refund_bob.door.tree.bin snapshots/051-t400_refund_bob.door.tx.bin snapshots/052-t300_pool_buy_carol.ix.bin snapshots/052-t300_pool_buy_carol.tree.bin snapshots/052-t300_pool_buy_carol.tx.bin snapshots/053-tick22.door.ix.bin snapshots/053-tick22.door.market.bin snapshots/053-tick22.door.payload.bin snapshots/053-tick22.door.tree.bin snapshots/053-tick22.door.tx.bin snapshots/054-t200_buy_bob_alone.ix.bin snapshots/054-t200_buy_bob_alone.tree.bin snapshots/054-t200_buy_bob_alone.tx.bin snapshots/055-free01.door.ix.bin snapshots/055-free01.door.market.bin snapshots/055-free01.door.payload.bin snapshots/055-free01.door.tree.bin snapshots/055-free01.door.tx.bin snapshots/056-free02.door.ix.bin snapshots/056-free02.door.market.bin snapshots/056-free02.door.payload.bin snapshots/056-free02.door.tree.bin snapshots/056-free02.door.tx.bin
snapshots/057-t200_buy_bob_past.ix.bin snapshots/057-t200_buy_bob_past.tree.bin snapshots/057-t200_buy_bob_past.tx.bin snapshots/058-pool_deposit_before_the_proof.ix.bin snapshots/058-pool_deposit_before_the_proof.tree.bin snapshots/058-pool_deposit_before_the_proof.tx.bin snapshots/059-free03.door.ix.bin snapshots/059-free03.door.market.bin snapshots/059-free03.door.payload.bin snapshots/059-free03.door.tree.bin snapshots/059-free03.door.tx.bin snapshots/060-t200_buy_bob_cut.ix.bin snapshots/060-t200_buy_bob_cut.tree.bin snapshots/060-t200_buy_bob_cut.tx.bin snapshots/061-free04.door.ix.bin snapshots/061-free04.door.market.bin snapshots/061-free04.door.payload.bin snapshots/061-free04.door.tree.bin snapshots/061-free04.door.tx.bin snapshots/062-pool_deposit_after_all.ix.bin snapshots/062-pool_deposit_after_all.tree.bin snapshots/062-pool_deposit_after_all.tx.bin snapshots/accounts.tsv snapshots/activation.ring.bin snapshots/addresses.tsv snapshots/final-t200.market.bin snapshots/final-t300.market.bin snapshots/final-t400.market.bin snapshots/final.tree.bin snapshots/instructions.tsv snapshots/lamports.tsv snapshots/leaves.tsv snapshots/notes.tsv snapshots/records.tsv snapshots/refusals.tsv snapshots/refused-t200_open_late.door.ix.bin snapshots/refused-t200_open_late.door.tx.bin snapshots/refused-t300_open_cut.door.ix.bin snapshots/refused-t300_open_cut.door.tx.bin snapshots/refused-t300_open_padded.door.ix.bin snapshots/refused-t300_open_padded.door.tx.bin snapshots/refused-t300_open_six_accounts.door.ix.bin snapshots/refused-t300_open_six_accounts.door.tx.bin snapshots/refused-t300_open_taken.door.ix.bin snapshots/refused-t300_open_taken.door.tx.bin snapshots/refused-t300_refund_carol_again.door.ix.bin snapshots/refused-t300_refund_carol_again.door.tx.bin snapshots/refused-t300_refund_carol_cut.door.ix.bin snapshots/refused-t300_refund_carol_cut.door.tx.bin snapshots/refused-t300_refund_carol_five_accounts.door.ix.bin snapshots/refused-t300_refund_carol_five_accounts.door.tx.bin snapshots/refused-t300_refund_carol_padded.door.ix.bin snapshots/refused-t300_refund_carol_padded.door.tx.bin snapshots/refused-t300_sell_alice_back.door.ix.bin snapshots/refused-t300_sell_alice_back.door.tx.bin snapshots/refused-tick15.door.ix.bin snapshots/refused-tick15.door.tx.bin snapshots/refused-tick20.door.ix.bin snapshots/refused-tick20.door.tx.bin snapshots/registration.ring.bin snapshots/script.tsv snapshots/timing.tsv snapshots/tokens.tsv snapshots/unsent-tick06.door.ix.bin snapshots/unsent-tick06.door.tx.bin snapshots/unsent.tsv spp.so token.so tools/xark verifier/Cargo.toml verifier/market.verifying_key.solana.bin verifier/refund.verifying_key.solana.bin verifier/src/lib.rs work/clients/t300_refund_alice.export/Cargo.toml work/clients/t300_refund_alice.export/README.md work/clients/t300_refund_alice.export/instruction_data.bin work/clients/t300_refund_alice.export/proof.solana.bin work/clients/t300_refund_alice.export/public_inputs.solana.bin work/clients/t300_refund_alice.export/src/lib.rs work/clients/t300_refund_alice.export/verifying_key.solana.bin work/clients/t300_refund_alice.proof/proof.bin work/clients/t300_refund_alice.proof/public_inputs.bin work/clients/t300_refund_bob.export/Cargo.toml work/clients/t300_refund_bob.export/README.md work/clients/t300_refund_bob.export/instruction_data.bin work/clients/t300_refund_bob.export/proof.solana.bin work/clients/t300_refund_bob.export/public_inputs.solana.bin work/clients/t300_refund_bob.export/src/lib.rs work/clients/t300_refund_bob.export/verifying_key.solana.bin work/clients/t300_refund_bob.proof/proof.bin work/clients/t300_refund_bob.proof/public_inputs.bin work/clients/t300_refund_carol.export/Cargo.toml work/clients/t300_refund_carol.export/README.md work/clients/t300_refund_carol.export/instruction_data.bin work/clients/t300_refund_carol.export/proof.solana.bin work/clients/t300_refund_carol.export/public_inputs.solana.bin work/clients/t300_refund_carol.export/src/lib.rs
work/clients/t300_refund_carol.export/verifying_key.solana.bin work/clients/t300_refund_carol.proof/proof.bin work/clients/t300_refund_carol.proof/public_inputs.bin work/clients/t300_refund_dust.export/Cargo.toml work/clients/t300_refund_dust.export/README.md work/clients/t300_refund_dust.export/instruction_data.bin work/clients/t300_refund_dust.export/proof.solana.bin work/clients/t300_refund_dust.export/public_inputs.solana.bin work/clients/t300_refund_dust.export/src/lib.rs work/clients/t300_refund_dust.export/verifying_key.solana.bin work/clients/t300_refund_dust.proof/proof.bin work/clients/t300_refund_dust.proof/public_inputs.bin work/clients/t300_sell_alice_back.export/Cargo.toml work/clients/t300_sell_alice_back.export/README.md work/clients/t300_sell_alice_back.export/instruction_data.bin work/clients/t300_sell_alice_back.export/proof.solana.bin work/clients/t300_sell_alice_back.export/public_inputs.solana.bin work/clients/t300_sell_alice_back.export/src/lib.rs work/clients/t300_sell_alice_back.export/verifying_key.solana.bin work/clients/t300_sell_alice_back.proof/proof.bin work/clients/t300_sell_alice_back.proof/public_inputs.bin work/clients/t400_open_alone.export/Cargo.toml work/clients/t400_open_alone.export/README.md work/clients/t400_open_alone.export/instruction_data.bin work/clients/t400_open_alone.export/proof.solana.bin work/clients/t400_open_alone.export/public_inputs.solana.bin work/clients/t400_open_alone.export/src/lib.rs work/clients/t400_open_alone.export/verifying_key.solana.bin work/clients/t400_open_alone.proof/proof.bin work/clients/t400_open_alone.proof/public_inputs.bin work/clients/t400_refund_bob.export/Cargo.toml work/clients/t400_refund_bob.export/README.md work/clients/t400_refund_bob.export/instruction_data.bin work/clients/t400_refund_bob.export/proof.solana.bin work/clients/t400_refund_bob.export/public_inputs.solana.bin work/clients/t400_refund_bob.export/src/lib.rs work/clients/t400_refund_bob.export/verifying_key.solana.bin work/clients/t400_refund_bob.proof/proof.bin work/clients/t400_refund_bob.proof/public_inputs.bin work/service-a/addresses.txt work/service-a/claims.txt work/service-a/journal.tsv work/service-a/record.bin work/service-b/journal.tsv work/service-b/record.bin work/service-c/journal.tsv work/service-c/record.bin work/service-open/master.txt work/service-x/journal.tsv work/service-x/record.bin
'''.split())
assert len(fixed54b)==462 and hashlib.sha256('\n'.join(sorted(fixed54b)).encode()).hexdigest()=='cb34ae765d9a60fc3d2329ec7059665c72cba3e2085a86c7fcacb787e9902698','the files the V54B gate writes under names that are the same on every machine'
# Every application proof the service made in that run is kept under a name that ends with the slot the service
# was told when it made it. The slots are the validator's and differ from run to run. Without the slot, the names
# and how many there are of each do not: twenty-two proofs, each as nine files in the work folder of the copy
# that made it and the line of the circuit tool that verified it again.
PROVED54B={'service-a':{'claim-47474747-creator-v5':1,'claim-47474747-platform-v6':1,'claim-48484848-creator-v3':1,'fill-11-v1':1,'fill-15-v2':1,'fill-26-v4':1,'fill-27-v3':1,'fill-42-v7':2,'fill-47-v1':1,'fill-48-v8':2,'fill-59-v9':1,'fill-60-v10':1,'fill-76-v11':1,'fill-81-v2':1,'fill-88-v4':1,'fill-93-v5':1,'open-47474747':1,'open-48484848':2},'service-b':{'fill-27-v3':1}}
y1=manifest(v54b,'v54b-results.sha256',fixed54b,False);met54b={}
for n in sorted(set(y1)-fixed54b):
    m=re.fullmatch(r'evidence/verify-(service-[ab])-([a-z0-9-]+)-s(\d+)\.txt',n) or re.fullmatch(r'work/(service-[ab])/([a-z0-9-]+)-s(\d+)(\.(?:export|proof)/.+)',n);assert m,n
    met54b.setdefault(m.group(1),{}).setdefault(m.group(2),{}).setdefault(m.group(3),set()).add(m.group(4) if m.lastindex==4 else 'verify')
assert {w:{b:len(v) for b,v in x.items()} for w,x in met54b.items()}==PROVED54B and all(parts==set(PARTS)|{'verify'} for x in met54b.values() for v in x.values() for parts in v.values()),'the proofs the service of V54B made: which, how many, and each whole'
assert len(y1)==462+10*22,'V54B: 682 files'
for n,h in {'program/src/lib.rs':'192370175e80a2632a073bde2922bd41d102e23b657afe2cfd6145cb1aba228e','host/src/core.rs':'f7593ab0212076553675538625ef17ca5946e021d41126e07a850eabefe5d50a','host/src/node.rs':'00d170ec55064533e42fdb7cb046ad71ad6a9a5a12f1ec28037df952b23a830b','host/src/door.rs':'69f14f9c607193c9ceef3a49a81b01b6f994f1e31a30030eab3942e09c8ded66','host/src/service.rs':'243949e75fb5164343832f1d658169f9498c6bf4d45e7baa7b482c26c4b4bb28','host/src/bin/ghost-service.rs':'43e732af3177d31bbc0125049da992cc00d74a7f702b3158b046a009b548ee1c','host/tests/signed_service.rs':'170de2814e771afbbb5b3d7f949bac83498adbcdce359e0c118941e083645088','host/Cargo.toml':'44b169d383a22162a09ea15102b4d27bd9052ef9fb70c8cc9aa347e1cf6bd042','host/Cargo.lock':'eab76246f505ac16c066d88249376bb12bfd47c3cb7e43849c4b265177c7581a','bridge.py':'76cc2e30c8ffd4451fca59853938755c3c1f11d46aa49a7ead5983770885c1a9','check.py':'14f1ce47b5bcb72ace13088882de47a28c60a7389918f2ae7c82ddbbe3e2a0c9','FRONT-DOOR.md':'cbc15eaca7d07499d476f44611e0d372b821ba2a354a2cfc355203b2d2f53da8','SUITE.md':'dde11dfa3da4d4f943cf7471f213a043af9e812e717bafb164d3b0c8fbfb55c0','reference/v54a/core.rs':'f7593ab0212076553675538625ef17ca5946e021d41126e07a850eabefe5d50a','reference/v54a/node.rs':'86ef0e4a6cf78cdc2076cf23f7a8db5a7d203cdb95c7ec023af42ad34d98ff88','reference/v54a/door.rs':'5fcb456490d69dea1027af408074f81e160870a6cf40174a0206b058ec7e6404','reference/v54a/service.rs':'a7d440b4ed542f28bc7818e1c63db8ebf916c348714397ec78c147db24f5cf80','reference/v54a/ghost-service.rs':'6b26603e28cb414b38fead16b9a4849ce72cf79b497cf3f216da1a8829a157e2'}.items(): assert y1[n]==h,n
# What V54B took from V54A is what V54A sealed: the program V52A built among it, and the common code.
for n in ['circuit/Cargo.toml','circuit/Cargo.lock','circuit/rust-toolchain.toml','circuit/src/lib.rs','refund/Cargo.toml','refund/Cargo.lock','refund/rust-toolchain.toml','refund/src/lib.rs','MARKET-DOOR.md','MARKET-PROGRAM.md','MARKET-SERVICE.md','SIGNED-SERVICE.md','ONE-TRANSACTION.md','NODE-LEDGER.md','FRONT-DOOR.md',
          'program/Cargo.toml','program/Cargo.lock','program/src/lib.rs','sbf/ghost_atomic_cpi_gate.so','verifier/Cargo.toml','verifier/src/lib.rs','verifier/market.verifying_key.solana.bin','verifier/refund.verifying_key.solana.bin','spp.so','token.so','tools/xark',
          'host/Cargo.toml','host/Cargo.lock','host/src/core.rs',K49+'circuit.xbc',K49+'vk.bin',R49+'circuit.xbc',R49+'vk.bin']: assert y1[n]==x1[n],n
for n,o in (('reference/v54a/core.rs','host/src/core.rs'),('reference/v54a/node.rs','host/src/node.rs'),('reference/v54a/door.rs','host/src/door.rs'),('reference/v54a/service.rs','host/src/service.rs'),('reference/v54a/ghost-service.rs','host/src/bin/ghost-service.rs')): assert y1[n]==x1[o],n
assert (v54b/'evidence/program.sha256').read_text()==f"{y1['sbf/ghost_atomic_cpi_gate.so']}  sbf/ghost_atomic_cpi_gate.so\n"==(v54a/'evidence/program.sha256').read_text(),'V54B record of the program: the one V52A built'
assert (v54b/'evidence/circuit.sha256').read_text()==''.join(f"{y1[x]}  {x}\n" for x in (K49+'circuit.xbc',K49+'vk.bin',R49+'circuit.xbc',R49+'vk.bin')),'V54B circuit and key records'
assert (v54b/'evidence/ledger-genesis.sha256').read_text()==f"{y1['ledger/genesis.bin']}  ledger/genesis.bin\n",'V54B record of the genesis of its ledger'
assert (v54b/'evidence/prior-paths.txt').read_text().splitlines()==[str(x) for x in (p,b,s,t,u,r,g,v46d1,v46d2,v46d3,v46d4,v46d5,v46e1,v47a,v49a,v49b,v50a,v51a,v52a,v53a,v54a)],'V54B prior paths'
qy=json.loads((v54b/'evidence/gate-status.json').read_text())
assert qy['release']=='BLOCKED' and qy['suite_revision']=='V54B' and qy['the_suite']=='PASSED_LOCAL_VALIDATOR_SEEDED_KEYS' and qy['the_service_by_itself']=='PASSED_LOCAL_VALIDATOR_SEEDED_KEYS' and qy['signed_ledger_run']=='PASSED_LOCAL_VALIDATOR_SEEDED_KEYS' and qy['independent_audit']==qy['production_ceremony']=='NOT_PERFORMED','V54B status'
assert qy['program_sha256']==y1['sbf/ghost_atomic_cpi_gate.so'] and qy['validator_version']=='4.3.2' and qy['genesis_hash']==y1['ledger/genesis.bin'] and qy['ticks_per_slot'] in (64,128,256,512) and qy['all_final'] is True,'V54B status: the program and the ledger'
assert tuple(qy[k] for k in ('markets','turns','service_starts','answers_predicted_here','transactions','transactions_that_succeeded','leaves','roots','service_source_changes','client_source_changes','common_code_changes','questions_at_the_doors','journal_lines_accounted_for','hidden_values_found_in_the_clear'))==(3,26,10,184,75,63,98,54,21,2,0,94,122,0),'V54B status counts'
assert sorted(qy['transactions_that_failed_on_the_ledger'].items())==[('t200_open_late.door','Err(Custom(7434))'),('t300_open_cut.door','Err(Custom(7430))'),('t300_open_padded.door','Err(Custom(7430))'),('t300_open_six_accounts.door','Err(Custom(7430))'),('t300_open_taken.door','Err(Custom(7433))'),('t300_refund_carol_again.door','Err(Custom(7043))'),('t300_refund_carol_cut.door','Err(Custom(7440))'),('t300_refund_carol_five_accounts.door','Err(Custom(7440))'),('t300_refund_carol_padded.door','Err(Custom(7440))'),('t300_sell_alice_back.door','Err(Custom(7442))'),('tick15.door','Err(Custom(7434))'),('tick20.door','Err(Custom(7435))')] and qy['transactions_refused_before_they_were_sent']=={'tick06.door':'Err(Custom(7435))'},'V54B status: what failed on the ledger, and what was refused before it was sent'
assert 'GHOST V54B THE SUITE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (v54b/'evidence/postcheck.txt').read_text(),'V54B checker verdict'
assert re.search(r'^GHOST V54B THE SUITE RAN markets=3 run_by_the_service=2 run_by_their_creator=1 service_starts=10 turns=26 turns_nobody_asked_for=5 deliveries_nobody_asked_for=3 orders=18 filled=13 paid_back=5 doors_with_their_payload=18 refund_doors_with_their_payload=4 doors_with_a_stage=1 refund_doors_with_a_stage=1 deposits=18 deposits_at_the_pool_itself=4 pool_proofs_of_the_clients=15 failed_on_the_ledger=12 refused_before_it_was_sent=1 leaves=98 history=54 instructions=63 transactions=75 final=75 largest_transaction=2907 first_slot=\d+ last_slot=\d+$',(v54b/'evidence/service-run.txt').read_text(),re.M),'V54B: the line its run ended with'
# V57A: the numbers of the pool. The service that takes the number of a token from the pool's registry on the
# ledger, and the wallets that read the ring with the pool's SDK, on the program V52A built. This gate takes from
# it everything it runs but the service: the program -- the file V52A built, with its source and its build
# manifests --, the build manifest and the lock file of the service, the common code, its client for a node, its
# front door and the lines that put its binary together, the service (kept beside the changed file, so that the
# checker can say what changed), the verifier crate and the two keys inside the program, the two relation sources
# with their notes, the two circuits and the two verifying keys (the builds of this gate must give them again),
# the pool and token programs and the circuit tool. Its candidate holds exactly the files that gate writes: no
# more, no fewer. Most have the same name on every machine.
fixed57a=set('''
DO_NOT_DEPLOY.txt FRONT-DOOR.md MARKET-DOOR.md MARKET-PROGRAM.md MARKET-SERVICE.md NODE-LEDGER.md ONE-TRANSACTION.md POOL-NUMBERS.md SIGNED-SERVICE.md SUITE.md bridge.py check.py circuit/Cargo.lock circuit/Cargo.toml circuit/rust-toolchain.toml circuit/src/lib.rs circuit/target/xark/ghost-amm-note-binding/circuit.xbc circuit/target/xark/ghost-amm-note-binding/vk.bin evidence/bridge.txt evidence/build-circuit.txt evidence/build-refund.txt evidence/circuit.sha256 evidence/door-a.txt evidence/door-b.txt evidence/door-c.txt evidence/door-x.txt evidence/gate-status.json evidence/genesis.txt evidence/indexer.txt evidence/ledger-genesis.sha256 evidence/ledger.txt evidence/postcheck.txt evidence/prior-paths.txt evidence/program.sha256 evidence/service-a.asked.txt evidence/service-a.stderr.txt evidence/service-b.asked.txt evidence/service-b.stderr.txt evidence/service-c.asked.txt evidence/service-c.stderr.txt evidence/service-open.stderr.txt evidence/service-run.txt evidence/service-x.asked.txt evidence/service-x.stderr.txt evidence/setup-refund.txt evidence/setup.txt evidence/sources.sha256 evidence/validator-version.txt evidence/validator.json evidence/validator.stdout.txt evidence/validator.txt evidence/verify-clients-t300_refund_alice.txt evidence/verify-clients-t300_refund_bob.txt evidence/verify-clients-t300_refund_carol.txt evidence/verify-clients-t300_refund_dust.txt evidence/verify-clients-t300_sell_alice_back.txt evidence/verify-clients-t400_open_alone.txt evidence/verify-clients-t400_refund_bob.txt evidence/xark-version.txt fixtures/master.txt fixtures/pools.txt fixtures/ring.txt fixtures/roles.txt genesis/accounts.tsv genesis/programs.tsv genesis/validator-accounts/3TeRu8UfgdkNi3D8c9o6QntCtuEpoPMb2WDu1d7tmptw.json genesis/validator-accounts/3hwNJ1qc2xSaMeHtmE8L7MhYdRuUMkBpjbZRdiJFArQd.json genesis/validator-accounts/4Kz8Ky9cAwcFTKQu9c7BMWCeByk38gjW5vapcuz54TFs.json genesis/validator-accounts/5Nr5ghJqrQwXZqsQvLTSL23kMsH3kQp2JsUUtiN1DF17.json genesis/validator-accounts/5nfm4XZA9V88fZmQ218AzM4kanToFX5Z7QGrXvTZqX33.json genesis/validator-accounts/5oEzAP4izB65uRm2yDAEf9oALGwHpWkDfyKb8zBY3euC.json genesis/validator-accounts/5sAHJgXjaUPK3X1YQWV9x2ZvaS9VVaS3ENzFCNE8nzDu.json genesis/validator-accounts/5w5aSyzkAmgYBcG3qop5EuLgpbMhAe7rnneuFkGjYKYc.json genesis/validator-accounts/6YJ5sPYAjyKkJsGXm9dQwdEDKeqKgqpRtAXWrKhNN7Xy.json genesis/validator-accounts/6ZySCUmY6AVtwNwXSroAdcUAPCsbsoRYz8RQSvcusZQL.json genesis/validator-accounts/6j8W37jZH14euYAPdhDxkPyJWWjJY6LrQ87azHcNVDQJ.json genesis/validator-accounts/6zhxgpAn7bnvR4vgWHZK36Z75vH8zXZDdV7w9dRHqf4C.json genesis/validator-accounts/777pvSGe5LaBd9nCczvE2FXEauiwtfGJ5XRpjKyniGor.json genesis/validator-accounts/7momTbbWXDQkFjhxGcQMpDUHUfDr3jhvMq9JVefv42f3.json genesis/validator-accounts/7oSLkSMK7HoMoij4oj6hFLbrbJQ79RryHdjJqpc6YULs.json genesis/validator-accounts/8ZfKtzK7ZX8rtGhAqUDS4MVPT143o1FwKjw2aBwta8bE.json genesis/validator-accounts/A4wkK7bGwAC1Zc3dfWN11Cz9p8XvVFyTeejCSF3wS7b.json genesis/validator-accounts/AUwdNcUwqUeHScttGYKw9dEGboU6Lc8Ha2ij5VzZ6n2V.json genesis/validator-accounts/BSKUxf5FgrAbq27jtnyP2VBBVVDiNCHDi7zsdELDnEWK.json genesis/validator-accounts/CaM8DbtJ2mSecgaHYo9xeT7VSKq7AnaqEUm5p7e5LW4a.json genesis/validator-accounts/CiNmas621VuyofiDSrEPfTXHKrdZuB6jMKECyNiMpLXE.json genesis/validator-accounts/DKe1zpauK5NTSyrfeJGA4mA88iVRzRY7dv879TTFLTeB.json genesis/validator-accounts/EMhx6UQHJ8AXUtpCQNNtqpJNEsudPhv24QoeuKMRkNtU.json genesis/validator-accounts/EienwBSpsbAetT3RAAMzVA9rB5RHgCF7yTH7FFST6AK5.json genesis/validator-accounts/Ft3NfQqJASxPxAWeLhWb38v4Xie7Yw8kkMewhcR2hPKK.json genesis/validator-accounts/HimLMe3QvhmJeWxR8uaBx9Ca6B7CiyoNb5pTB5bevJHN.json genesis/validator-accounts/HojugfzQZNNZVX7Ln5JWTSVu6Z6VhyJTLsiJ7vV1a2HD.json host/Cargo.lock host/Cargo.toml host/src/bin/ghost-service.rs host/src/core.rs host/src/door.rs host/src/node.rs host/src/service.rs host/tests/signed_service.rs ledger/genesis.bin program/Cargo.lock program/Cargo.toml program/src/lib.rs
reference/v54b/core.rs reference/v54b/door.rs reference/v54b/ghost-service.rs reference/v54b/node.rs reference/v54b/service.rs refund/Cargo.lock refund/Cargo.toml refund/rust-toolchain.toml refund/src/lib.rs refund/target/xark/ghost-amm-note-binding/circuit.xbc refund/target/xark/ghost-amm-note-binding/vk.bin sbf/ghost_atomic_cpi_gate.so snapshots/000-registration.ix.bin snapshots/000-registration.tx.bin snapshots/001-activation.ix.bin snapshots/001-activation.tx.bin snapshots/002-create_t300.ix.bin snapshots/002-create_t300.market.bin snapshots/002-create_t300.tx.bin snapshots/003-create_t200.ix.bin snapshots/003-create_t200.market.bin snapshots/003-create_t200.tx.bin snapshots/004-create_t400.ix.bin snapshots/004-create_t400.market.bin snapshots/004-create_t400.tx.bin snapshots/005-t200_lamport_of_a_stranger.ix.bin snapshots/005-t200_lamport_of_a_stranger.tree.bin snapshots/005-t200_lamport_of_a_stranger.tx.bin snapshots/006-supply_t300.ix.bin snapshots/006-supply_t300.tree.bin snapshots/006-supply_t300.tx.bin snapshots/007-supply_t200.ix.bin snapshots/007-supply_t200.tree.bin snapshots/007-supply_t200.tx.bin snapshots/008-supply_t400.ix.bin snapshots/008-supply_t400.tree.bin snapshots/008-supply_t400.tx.bin snapshots/009-fund_alice.ix.bin snapshots/009-fund_alice.tree.bin snapshots/009-fund_alice.tx.bin snapshots/010-fund_carol.ix.bin snapshots/010-fund_carol.tree.bin snapshots/010-fund_carol.tx.bin snapshots/011-t300_open.door.ix.bin snapshots/011-t300_open.door.market.bin snapshots/011-t300_open.door.payload.bin snapshots/011-t300_open.door.tree.bin snapshots/011-t300_open.door.tx.bin snapshots/012-t300_buy_bob.ix.bin snapshots/012-t300_buy_bob.tree.bin snapshots/012-t300_buy_bob.tx.bin snapshots/013-tick01.door.ix.bin snapshots/013-tick01.door.market.bin snapshots/013-tick01.door.payload.bin snapshots/013-tick01.door.tree.bin snapshots/013-tick01.door.tx.bin snapshots/014-t300_buy_alice.ix.bin snapshots/014-t300_buy_alice.tree.bin snapshots/014-t300_buy_alice.tx.bin snapshots/015-pool_deposit_by_a_stranger.ix.bin snapshots/015-pool_deposit_by_a_stranger.tree.bin snapshots/015-pool_deposit_by_a_stranger.tx.bin snapshots/016-pool_record_forged.ix.bin snapshots/016-pool_record_forged.tx.bin snapshots/017-tick03.door.ix.bin snapshots/017-tick03.door.market.bin snapshots/017-tick03.door.payload.bin snapshots/017-tick03.door.tree.bin snapshots/017-tick03.door.tx.bin snapshots/018-t300_buy_carol.ix.bin snapshots/018-t300_buy_carol.tree.bin snapshots/018-t300_buy_carol.tx.bin snapshots/019-t300_order_for_no_address.ix.bin snapshots/019-t300_order_for_no_address.tree.bin snapshots/019-t300_order_for_no_address.tx.bin snapshots/020-t300_order_for_a_dead_end.ix.bin snapshots/020-t300_order_for_a_dead_end.tree.bin snapshots/020-t300_order_for_a_dead_end.tx.bin snapshots/021-t300_dust_of_a_stranger.ix.bin snapshots/021-t300_dust_of_a_stranger.tree.bin snapshots/021-t300_dust_of_a_stranger.tx.bin snapshots/022-t300_sell_alice.ix.bin snapshots/022-t300_sell_alice.tree.bin snapshots/022-t300_sell_alice.tx.bin snapshots/023-t300_buy_bob_more.ix.bin snapshots/023-t300_buy_bob_more.tree.bin snapshots/023-t300_buy_bob_more.tx.bin snapshots/024-tick06b.door.ix.bin snapshots/024-tick06b.door.market.bin snapshots/024-tick06b.door.payload.bin snapshots/024-tick06b.door.tree.bin snapshots/024-tick06b.door.tx.bin snapshots/025-pool_deposit_in_between.ix.bin snapshots/025-pool_deposit_in_between.tree.bin snapshots/025-pool_deposit_in_between.tx.bin snapshots/026-tick07.door.ix.bin snapshots/026-tick07.door.market.bin snapshots/026-tick07.door.payload.bin snapshots/026-tick07.door.tree.bin snapshots/026-tick07.door.tx.bin snapshots/027-tick09.door.ix.bin snapshots/027-tick09.door.market.bin snapshots/027-tick09.door.payload.bin snapshots/027-tick09.door.tree.bin snapshots/027-tick09.door.tx.bin snapshots/028-tick10.door.ix.bin snapshots/028-tick10.door.market.bin snapshots/028-tick10.door.payload.bin snapshots/028-tick10.door.tree.bin
snapshots/028-tick10.door.tx.bin snapshots/029-t300_refund_carol.door.ix.bin snapshots/029-t300_refund_carol.door.payload.bin snapshots/029-t300_refund_carol.door.tree.bin snapshots/029-t300_refund_carol.door.tx.bin snapshots/030-t300_buy_bob_to_graduation.ix.bin snapshots/030-t300_buy_bob_to_graduation.tree.bin snapshots/030-t300_buy_bob_to_graduation.tx.bin snapshots/031-tick13.door.ix.bin snapshots/031-tick13.door.market.bin snapshots/031-tick13.door.payload.bin snapshots/031-tick13.door.tree.bin snapshots/031-tick13.door.tx.bin snapshots/032-t200_buy_bob.ix.bin snapshots/032-t200_buy_bob.tree.bin snapshots/032-t200_buy_bob.tx.bin snapshots/033-t300_pool_buy_alice.ix.bin snapshots/033-t300_pool_buy_alice.tree.bin snapshots/033-t300_pool_buy_alice.tx.bin snapshots/034-t300_refund_dust.door.ix.bin snapshots/034-t300_refund_dust.door.payload.bin snapshots/034-t300_refund_dust.door.tree.bin snapshots/034-t300_refund_dust.door.tx.bin snapshots/035-tick16.door.ix.bin snapshots/035-tick16.door.market.bin snapshots/035-tick16.door.payload.bin snapshots/035-tick16.door.tree.bin snapshots/035-tick16.door.tx.bin snapshots/036-t200_open.door.ix.bin snapshots/036-t200_open.door.market.bin snapshots/036-t200_open.door.payload.bin snapshots/036-t200_open.door.tree.bin snapshots/036-t200_open.door.tx.bin snapshots/037-tick17.door.ix.bin snapshots/037-tick17.door.market.bin snapshots/037-tick17.door.payload.bin snapshots/037-tick17.door.tree.bin snapshots/037-tick17.door.tx.bin snapshots/038-t300_pool_sell_bob.ix.bin snapshots/038-t300_pool_sell_bob.tree.bin snapshots/038-t300_pool_sell_bob.tx.bin snapshots/039-t300_pool_sell_alice.ix.bin snapshots/039-t300_pool_sell_alice.tree.bin snapshots/039-t300_pool_sell_alice.tx.bin snapshots/040-tick19.door.ix.bin snapshots/040-tick19.door.market.bin snapshots/040-tick19.door.payload.bin snapshots/040-tick19.door.tree.bin snapshots/040-tick19.door.tx.bin snapshots/041-t400_open_alone.begin.ix.bin snapshots/041-t400_open_alone.begin.tx.bin snapshots/042-t400_open_alone.write0.ix.bin snapshots/042-t400_open_alone.write0.tx.bin snapshots/043-t400_open_alone.door.ix.bin snapshots/043-t400_open_alone.door.market.bin snapshots/043-t400_open_alone.door.payload.bin snapshots/043-t400_open_alone.door.tree.bin snapshots/043-t400_open_alone.door.tx.bin snapshots/044-t400_buy_bob.ix.bin snapshots/044-t400_buy_bob.tree.bin snapshots/044-t400_buy_bob.tx.bin snapshots/045-tick20_by_a_stranger.door.ix.bin snapshots/045-tick20_by_a_stranger.door.market.bin snapshots/045-tick20_by_a_stranger.door.payload.bin snapshots/045-tick20_by_a_stranger.door.tree.bin snapshots/045-tick20_by_a_stranger.door.tx.bin snapshots/046-t300_buy_alice_late.ix.bin snapshots/046-t300_buy_alice_late.tree.bin snapshots/046-t300_buy_alice_late.tx.bin snapshots/047-t300_buy_bob_low.ix.bin snapshots/047-t300_buy_bob_low.tree.bin snapshots/047-t300_buy_bob_low.tx.bin snapshots/048-t300_refund_alice.door.ix.bin snapshots/048-t300_refund_alice.door.payload.bin snapshots/048-t300_refund_alice.door.tree.bin snapshots/048-t300_refund_alice.door.tx.bin snapshots/049-t300_refund_bob.door.ix.bin snapshots/049-t300_refund_bob.door.payload.bin snapshots/049-t300_refund_bob.door.tree.bin snapshots/049-t300_refund_bob.door.tx.bin snapshots/050-t400_refund_bob.begin.ix.bin snapshots/050-t400_refund_bob.begin.tx.bin snapshots/051-t400_refund_bob.door.ix.bin snapshots/051-t400_refund_bob.door.payload.bin snapshots/051-t400_refund_bob.door.tree.bin snapshots/051-t400_refund_bob.door.tx.bin snapshots/052-t300_pool_buy_carol.ix.bin snapshots/052-t300_pool_buy_carol.tree.bin snapshots/052-t300_pool_buy_carol.tx.bin snapshots/053-tick22.door.ix.bin snapshots/053-tick22.door.market.bin snapshots/053-tick22.door.payload.bin snapshots/053-tick22.door.tree.bin snapshots/053-tick22.door.tx.bin snapshots/054-t200_buy_bob_alone.ix.bin snapshots/054-t200_buy_bob_alone.tree.bin snapshots/054-t200_buy_bob_alone.tx.bin snapshots/055-free01.door.ix.bin
snapshots/055-free01.door.market.bin snapshots/055-free01.door.payload.bin snapshots/055-free01.door.tree.bin snapshots/055-free01.door.tx.bin snapshots/056-free02.door.ix.bin snapshots/056-free02.door.market.bin snapshots/056-free02.door.payload.bin snapshots/056-free02.door.tree.bin snapshots/056-free02.door.tx.bin snapshots/057-t200_buy_bob_past.ix.bin snapshots/057-t200_buy_bob_past.tree.bin snapshots/057-t200_buy_bob_past.tx.bin snapshots/058-pool_deposit_before_the_proof.ix.bin snapshots/058-pool_deposit_before_the_proof.tree.bin snapshots/058-pool_deposit_before_the_proof.tx.bin snapshots/059-free03.door.ix.bin snapshots/059-free03.door.market.bin snapshots/059-free03.door.payload.bin snapshots/059-free03.door.tree.bin snapshots/059-free03.door.tx.bin snapshots/060-t200_buy_bob_cut.ix.bin snapshots/060-t200_buy_bob_cut.tree.bin snapshots/060-t200_buy_bob_cut.tx.bin snapshots/061-free04.door.ix.bin snapshots/061-free04.door.market.bin snapshots/061-free04.door.payload.bin snapshots/061-free04.door.tree.bin snapshots/061-free04.door.tx.bin snapshots/062-pool_deposit_after_all.ix.bin snapshots/062-pool_deposit_after_all.tree.bin snapshots/062-pool_deposit_after_all.tx.bin snapshots/accounts.tsv snapshots/activation.ring.bin snapshots/addresses.tsv snapshots/final-t200.market.bin snapshots/final-t300.market.bin snapshots/final-t400.market.bin snapshots/final.tree.bin snapshots/instructions.tsv snapshots/lamports.tsv snapshots/leaves.tsv snapshots/notes.tsv snapshots/records.tsv snapshots/refusals.tsv snapshots/refused-t200_open_late.door.ix.bin snapshots/refused-t200_open_late.door.tx.bin snapshots/refused-t300_open_cut.door.ix.bin snapshots/refused-t300_open_cut.door.tx.bin snapshots/refused-t300_open_padded.door.ix.bin snapshots/refused-t300_open_padded.door.tx.bin snapshots/refused-t300_open_six_accounts.door.ix.bin snapshots/refused-t300_open_six_accounts.door.tx.bin snapshots/refused-t300_open_taken.door.ix.bin snapshots/refused-t300_open_taken.door.tx.bin snapshots/refused-t300_refund_carol_again.door.ix.bin snapshots/refused-t300_refund_carol_again.door.tx.bin snapshots/refused-t300_refund_carol_cut.door.ix.bin snapshots/refused-t300_refund_carol_cut.door.tx.bin snapshots/refused-t300_refund_carol_five_accounts.door.ix.bin snapshots/refused-t300_refund_carol_five_accounts.door.tx.bin snapshots/refused-t300_refund_carol_padded.door.ix.bin snapshots/refused-t300_refund_carol_padded.door.tx.bin snapshots/refused-t300_sell_alice_back.door.ix.bin snapshots/refused-t300_sell_alice_back.door.tx.bin snapshots/refused-tick15.door.ix.bin snapshots/refused-tick15.door.tx.bin snapshots/refused-tick20.door.ix.bin snapshots/refused-tick20.door.tx.bin snapshots/registration.ring.bin snapshots/script.tsv snapshots/timing.tsv snapshots/tokens.tsv snapshots/unsent-tick06.door.ix.bin snapshots/unsent-tick06.door.tx.bin snapshots/unsent.tsv snapshots/wallet-scan.tsv spp.so token.so tools/xark verifier/Cargo.toml verifier/market.verifying_key.solana.bin verifier/refund.verifying_key.solana.bin verifier/src/lib.rs work/clients/t300_refund_alice.export/Cargo.toml work/clients/t300_refund_alice.export/README.md work/clients/t300_refund_alice.export/instruction_data.bin work/clients/t300_refund_alice.export/proof.solana.bin work/clients/t300_refund_alice.export/public_inputs.solana.bin work/clients/t300_refund_alice.export/src/lib.rs work/clients/t300_refund_alice.export/verifying_key.solana.bin work/clients/t300_refund_alice.proof/proof.bin work/clients/t300_refund_alice.proof/public_inputs.bin work/clients/t300_refund_bob.export/Cargo.toml work/clients/t300_refund_bob.export/README.md work/clients/t300_refund_bob.export/instruction_data.bin work/clients/t300_refund_bob.export/proof.solana.bin work/clients/t300_refund_bob.export/public_inputs.solana.bin work/clients/t300_refund_bob.export/src/lib.rs work/clients/t300_refund_bob.export/verifying_key.solana.bin work/clients/t300_refund_bob.proof/proof.bin
work/clients/t300_refund_bob.proof/public_inputs.bin work/clients/t300_refund_carol.export/Cargo.toml work/clients/t300_refund_carol.export/README.md work/clients/t300_refund_carol.export/instruction_data.bin work/clients/t300_refund_carol.export/proof.solana.bin work/clients/t300_refund_carol.export/public_inputs.solana.bin work/clients/t300_refund_carol.export/src/lib.rs work/clients/t300_refund_carol.export/verifying_key.solana.bin work/clients/t300_refund_carol.proof/proof.bin work/clients/t300_refund_carol.proof/public_inputs.bin work/clients/t300_refund_dust.export/Cargo.toml work/clients/t300_refund_dust.export/README.md work/clients/t300_refund_dust.export/instruction_data.bin work/clients/t300_refund_dust.export/proof.solana.bin work/clients/t300_refund_dust.export/public_inputs.solana.bin work/clients/t300_refund_dust.export/src/lib.rs work/clients/t300_refund_dust.export/verifying_key.solana.bin work/clients/t300_refund_dust.proof/proof.bin work/clients/t300_refund_dust.proof/public_inputs.bin work/clients/t300_sell_alice_back.export/Cargo.toml work/clients/t300_sell_alice_back.export/README.md work/clients/t300_sell_alice_back.export/instruction_data.bin work/clients/t300_sell_alice_back.export/proof.solana.bin work/clients/t300_sell_alice_back.export/public_inputs.solana.bin work/clients/t300_sell_alice_back.export/src/lib.rs work/clients/t300_sell_alice_back.export/verifying_key.solana.bin work/clients/t300_sell_alice_back.proof/proof.bin work/clients/t300_sell_alice_back.proof/public_inputs.bin work/clients/t400_open_alone.export/Cargo.toml work/clients/t400_open_alone.export/README.md work/clients/t400_open_alone.export/instruction_data.bin work/clients/t400_open_alone.export/proof.solana.bin work/clients/t400_open_alone.export/public_inputs.solana.bin work/clients/t400_open_alone.export/src/lib.rs work/clients/t400_open_alone.export/verifying_key.solana.bin work/clients/t400_open_alone.proof/proof.bin work/clients/t400_open_alone.proof/public_inputs.bin work/clients/t400_refund_bob.export/Cargo.toml work/clients/t400_refund_bob.export/README.md work/clients/t400_refund_bob.export/instruction_data.bin work/clients/t400_refund_bob.export/proof.solana.bin work/clients/t400_refund_bob.export/public_inputs.solana.bin work/clients/t400_refund_bob.export/src/lib.rs work/clients/t400_refund_bob.export/verifying_key.solana.bin work/clients/t400_refund_bob.proof/proof.bin work/clients/t400_refund_bob.proof/public_inputs.bin work/service-a/addresses.txt work/service-a/claims.txt work/service-a/journal.tsv work/service-a/record.bin work/service-b/journal.tsv work/service-b/record.bin work/service-c/journal.tsv work/service-c/record.bin work/service-open/master.txt work/service-x/journal.tsv work/service-x/record.bin
'''.split())
assert len(fixed57a)==468 and hashlib.sha256('\n'.join(sorted(fixed57a)).encode()).hexdigest()=='2c0d494861019b7704e2f0845294d822b521b9102f40bfc2aabeab4bff5fa0e3','the files the V57A gate writes under names that are the same on every machine'
# Every application proof the service made in that run is kept under a name that ends with the slot the service
# was told when it made it. The slots are the validator's and differ from run to run. Without the slot, the names
# and how many there are of each do not: twenty-two proofs, each as nine files in the work folder of the copy
# that made it and the line of the circuit tool that verified it again.
PROVED57A={'service-a':{'claim-47474747-creator-v5':1,'claim-47474747-platform-v6':1,'claim-48484848-creator-v3':1,'fill-11-v1':1,'fill-15-v2':1,'fill-26-v4':1,'fill-27-v3':1,'fill-42-v7':2,'fill-47-v1':1,'fill-48-v8':2,'fill-59-v9':1,'fill-60-v10':1,'fill-76-v11':1,'fill-81-v2':1,'fill-88-v4':1,'fill-93-v5':1,'open-47474747':1,'open-48484848':2},'service-b':{'fill-27-v3':1}}
z1=manifest(v57a,'v57a-results.sha256',fixed57a,False);met57a={}
for n in sorted(set(z1)-fixed57a):
    m=re.fullmatch(r'evidence/verify-(service-[ab])-([a-z0-9-]+)-s(\d+)\.txt',n) or re.fullmatch(r'work/(service-[ab])/([a-z0-9-]+)-s(\d+)(\.(?:export|proof)/.+)',n);assert m,n
    met57a.setdefault(m.group(1),{}).setdefault(m.group(2),{}).setdefault(m.group(3),set()).add(m.group(4) if m.lastindex==4 else 'verify')
assert {w:{b:len(v) for b,v in x.items()} for w,x in met57a.items()}==PROVED57A and all(parts==set(PARTS)|{'verify'} for x in met57a.values() for v in x.values() for parts in v.values()),'the proofs the service of V57A made: which, how many, and each whole'
assert len(z1)==468+10*22,'V57A: 688 files'
for n,h in {'program/src/lib.rs':'192370175e80a2632a073bde2922bd41d102e23b657afe2cfd6145cb1aba228e','host/src/core.rs':'b6aefb4f261b0aced8b7db214c7d779c17b0373587f389356ddcd1cc92dc91aa','host/src/node.rs':'00d170ec55064533e42fdb7cb046ad71ad6a9a5a12f1ec28037df952b23a830b','host/src/door.rs':'69f14f9c607193c9ceef3a49a81b01b6f994f1e31a30030eab3942e09c8ded66','host/src/service.rs':'43d98ec6d37246d761e49d41ce8e796f6f2b3ad63ba8c9132a9da7f39f4985fd','host/src/bin/ghost-service.rs':'43e732af3177d31bbc0125049da992cc00d74a7f702b3158b046a009b548ee1c','host/tests/signed_service.rs':'0fd1650b986662c821cab70a89deeb55cf2e89825582f9a64c697f0a2563effd','host/Cargo.toml':'44b169d383a22162a09ea15102b4d27bd9052ef9fb70c8cc9aa347e1cf6bd042','host/Cargo.lock':'eab76246f505ac16c066d88249376bb12bfd47c3cb7e43849c4b265177c7581a','bridge.py':'77133b191354b108fd8e68f6f46035d228bc31eb22967cc9bbcba587d77941ac','check.py':'81023acb3c23b925dd305d981a3193b826a05800175d8020a3df11ca13da8b8b','FRONT-DOOR.md':'cbc15eaca7d07499d476f44611e0d372b821ba2a354a2cfc355203b2d2f53da8','SUITE.md':'dde11dfa3da4d4f943cf7471f213a043af9e812e717bafb164d3b0c8fbfb55c0','POOL-NUMBERS.md':'f51164023dddc7d7994040bf6786cb57a8c339a8ad1f7f673daeb7fc7a2839a3','reference/v54b/core.rs':'f7593ab0212076553675538625ef17ca5946e021d41126e07a850eabefe5d50a','reference/v54b/node.rs':'00d170ec55064533e42fdb7cb046ad71ad6a9a5a12f1ec28037df952b23a830b','reference/v54b/door.rs':'69f14f9c607193c9ceef3a49a81b01b6f994f1e31a30030eab3942e09c8ded66','reference/v54b/service.rs':'243949e75fb5164343832f1d658169f9498c6bf4d45e7baa7b482c26c4b4bb28','reference/v54b/ghost-service.rs':'43e732af3177d31bbc0125049da992cc00d74a7f702b3158b046a009b548ee1c'}.items(): assert z1[n]==h,n
# What V57A took from V54B is what V54B sealed: the program V52A built among it.
for n in ['circuit/Cargo.toml','circuit/Cargo.lock','circuit/rust-toolchain.toml','circuit/src/lib.rs','refund/Cargo.toml','refund/Cargo.lock','refund/rust-toolchain.toml','refund/src/lib.rs','MARKET-DOOR.md','MARKET-PROGRAM.md','MARKET-SERVICE.md','SIGNED-SERVICE.md','ONE-TRANSACTION.md','NODE-LEDGER.md','FRONT-DOOR.md','SUITE.md',
          'program/Cargo.toml','program/Cargo.lock','program/src/lib.rs','sbf/ghost_atomic_cpi_gate.so','verifier/Cargo.toml','verifier/src/lib.rs','verifier/market.verifying_key.solana.bin','verifier/refund.verifying_key.solana.bin','spp.so','token.so','tools/xark',
          'host/Cargo.toml','host/Cargo.lock','host/src/node.rs','host/src/door.rs','host/src/bin/ghost-service.rs',K49+'circuit.xbc',K49+'vk.bin',R49+'circuit.xbc',R49+'vk.bin']: assert z1[n]==y1[n],n
for n,o in (('reference/v54b/core.rs','host/src/core.rs'),('reference/v54b/node.rs','host/src/node.rs'),('reference/v54b/door.rs','host/src/door.rs'),('reference/v54b/service.rs','host/src/service.rs'),('reference/v54b/ghost-service.rs','host/src/bin/ghost-service.rs')): assert z1[n]==y1[o],n
assert (v57a/'evidence/program.sha256').read_text()==f"{z1['sbf/ghost_atomic_cpi_gate.so']}  sbf/ghost_atomic_cpi_gate.so\n"==(v54b/'evidence/program.sha256').read_text(),'V57A record of the program: the one V52A built'
assert (v57a/'evidence/circuit.sha256').read_text()==''.join(f"{z1[x]}  {x}\n" for x in (K49+'circuit.xbc',K49+'vk.bin',R49+'circuit.xbc',R49+'vk.bin')),'V57A circuit and key records'
assert (v57a/'evidence/ledger-genesis.sha256').read_text()==f"{z1['ledger/genesis.bin']}  ledger/genesis.bin\n",'V57A record of the genesis of its ledger'
assert (v57a/'evidence/prior-paths.txt').read_text().splitlines()==[str(x) for x in (p,b,s,t,u,r,g,v46d1,v46d2,v46d3,v46d4,v46d5,v46e1,v47a,v49a,v49b,v50a,v51a,v52a,v53a,v54a,v54b)],'V57A prior paths'
qz=json.loads((v57a/'evidence/gate-status.json').read_text())
assert qz['release']=='BLOCKED' and qz['suite_revision']=='V57A' and qz['the_numbers_of_the_pool']=='PASSED_LOCAL_VALIDATOR_SEEDED_KEYS' and qz['the_suite']=='PASSED_LOCAL_VALIDATOR_SEEDED_KEYS' and qz['the_service_by_itself']=='PASSED_LOCAL_VALIDATOR_SEEDED_KEYS' and qz['signed_ledger_run']=='PASSED_LOCAL_VALIDATOR_SEEDED_KEYS' and qz['independent_audit']==qz['production_ceremony']=='NOT_PERFORMED','V57A status'
assert qz['program_sha256']==z1['sbf/ghost_atomic_cpi_gate.so'] and qz['validator_version']=='4.3.2' and qz['genesis_hash']==z1['ledger/genesis.bin'] and qz['ticks_per_slot'] in (64,128,256,512) and qz['all_final'] is True,'V57A status: the program and the ledger'
assert tuple(qz[k] for k in ('markets','turns','service_starts','answers_predicted_here','transactions','transactions_that_succeeded','leaves','roots','service_source_changes','client_source_changes','common_code_changes','questions_at_the_doors','journal_lines_accounted_for','hidden_values_found_in_the_clear','questions_for_the_record_of_a_mint','the_next_number_of_the_pool'))==(3,26,10,184,75,63,98,54,11,0,2,94,122,0,24,5),'V57A status counts'
assert sorted(qz['transactions_that_failed_on_the_ledger'].items())==[('t200_open_late.door','Err(Custom(7434))'),('t300_open_cut.door','Err(Custom(7430))'),('t300_open_padded.door','Err(Custom(7430))'),('t300_open_six_accounts.door','Err(Custom(7430))'),('t300_open_taken.door','Err(Custom(7433))'),('t300_refund_carol_again.door','Err(Custom(7043))'),('t300_refund_carol_cut.door','Err(Custom(7440))'),('t300_refund_carol_five_accounts.door','Err(Custom(7440))'),('t300_refund_carol_padded.door','Err(Custom(7440))'),('t300_sell_alice_back.door','Err(Custom(7442))'),('tick15.door','Err(Custom(7434))'),('tick20.door','Err(Custom(7435))')] and qz['transactions_refused_before_they_were_sent']=={'tick06.door':'Err(Custom(7435))'},'V57A status: what failed on the ledger, and what was refused before it was sent'
assert qz['what_every_wallet_found_with_the_sdk_of_the_pool']=={'by_asset':{'sol':17,'t200':4,'t300':6},'notes':27,'transactions_of_the_ring':32,'unspent':21} and qz['the_registry_of_the_pool_at_the_start']=={'t200':4,'t300':3,'t400':2},'V57A status: the registry the ledger began with, and what the wallets found'
assert 'GHOST V57A THE NUMBERS OF THE POOL RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (v57a/'evidence/postcheck.txt').read_text(),'V57A checker verdict'
log57a=(v57a/'evidence/service-run.txt').read_text()
assert re.search(r'^GHOST V57A THE SUITE RAN markets=3 run_by_the_service=2 run_by_their_creator=1 service_starts=10 turns=26 turns_nobody_asked_for=5 deliveries_nobody_asked_for=3 orders=18 filled=13 paid_back=5 doors_with_their_payload=18 refund_doors_with_their_payload=4 doors_with_a_stage=1 refund_doors_with_a_stage=1 deposits=18 deposits_at_the_pool_itself=4 pool_proofs_of_the_clients=15 failed_on_the_ledger=12 refused_before_it_was_sent=1 leaves=98 history=54 instructions=63 transactions=75 final=75 largest_transaction=2907 first_slot=\d+ last_slot=\d+$',log57a,re.M),'V57A run summary'
assert re.search(r'^GHOST V57A EVERY WALLET READ THE RING WITH THE SDK OF THE POOL AND THE REGISTRY OF THE LEDGER, ITS OWN VIEWING KEY TRIED ON EVERY OUTPUT transactions=32 wallets=10 notes=27 unspent=21 numbers=3,4,2$',log57a,re.M),'V57A: what the wallets read'
print('GHOST V58A SEALED V57A, V54B, V54A, V53A, V52A, V51A, V50A, V49B, V49A, V47A FIX1, V46E1, V46D5, V46D4, V46D3, V46D2, V46D1, V46C3, V46C2, V46C1, V46B3 FIX1, B2, B1 AND V45 BASELINE MATCHED')
V58A_BASELINE
}
verify
# The circuit tool is the xark 0.3.1 binary V46C1 used and every gate since has sealed. Nothing is installed.
XARK="$N/tools/xark"
[[ -f "$XARK" && -x "$XARK" ]] || { echo "The sealed xark binary is missing or not executable: $XARK. No candidate created." >&2; exit 1; }
"$XARK" --version | grep -E '^xark 0\.3\.1([[:space:]]|$)' >/dev/null || { echo "This gate needs xark 0.3.1; $XARK reports: $("$XARK" --version 2>&1 | head -n 1). No candidate created." >&2; exit 1; }
# The local validator is the project's pinned Agave 4.3.2 binary: the one the V45 FIX1 signed run recorded in its
# evidence, else the same relative location in another candidate of this workspace. A solana-test-validator on PATH
# is never used. Nothing is downloaded or installed. GHOST_TEST_VALIDATOR may name the binary; it must still be 4.3.2.
mapfile -t VINFO < <(py - "$P" "$W" "${GHOST_TEST_VALIDATOR:-}" <<'V58A_VALIDATOR'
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
V58A_VALIDATOR
)
if [[ ${#VINFO[@]} != 4 ]]; then
  cat >&2 <<'V58A_NO_VALIDATOR'
The pinned Agave 4.3.2 solana-test-validator was not found. No candidate created.
V58A runs only on the validator the V45 FIX1 signed run and V46D4 used. It lives inside one of the workspace candidates as
  <candidate>/agave/solana-release/bin/solana-test-validator
A solana-test-validator on PATH is deliberately not used. To locate the pinned binary:
  find "$HOME" -maxdepth 6 -path '*/agave/solana-release/bin/solana-test-validator' 2>/dev/null
then put GHOST_TEST_VALIDATOR=<that path> in front of the same bash command and run it again.
V58A_NO_VALIDATOR
  exit 1
fi
VALIDATOR=$(realpath -e "${VINFO[0]}"); VALIDATOR_SOURCE=${VINFO[1]}; VERSION_LINE=${VINFO[2]}; V45_VERSION_LINE=${VINFO[3]}
if [[ "$V45_VERSION_LINE" != - && "$V45_VERSION_LINE" != "$VERSION_LINE" ]]; then
  printf 'This validator reports:\n  %s\nThe V45 FIX1 signed run recorded:\n  %s\nThey must be the same build. No candidate created.\n' "$VERSION_LINE" "$V45_VERSION_LINE" >&2; exit 1
fi
printf 'GHOST V58A validator: %s\n  %s (%s)\n' "$VERSION_LINE" "$VALIDATOR" "$VALIDATOR_SOURCE"
# The local shielded pool prover must already be running on loopback, and it must list the four ring proving keys
# this run needs with the digests the published SDK 0.10.0 pins. This gate neither starts a prover nor downloads a
# key. Whether the key files are in the prover's folder shows when the first ring proof is asked for.
py - <<'V58A_PROVER' || exit 1
import json,sys,urllib.request
opener=urllib.request.build_opener(urllib.request.ProxyHandler({}))
try:
    with opener.open('http://127.0.0.1:3001/health',timeout=5) as r: assert r.status==200
except Exception:
    sys.exit('The local shielded pool prover is not answering on http://127.0.0.1:3001/health. Start it, then run this command again. No candidate created.')
WANT={'transfer_eddsa_ring_1_2.key':'be870f661af275e750811807628d07117a6ff353d6dd69695e16940bbea4f016',
      'transfer_ring_1_2.key':'22437f8f22194cb10bf8938a4c66c634d75f6d2abf4c8ed0b1f4c4e3ba9a09fe',
      'transfer_ring_2_4.key':'4695b1c2e454fd05c6a50f1deb35bb93df2951caa948a8ce187379d149892b21',
      'transfer_ring_3_4.key':'f24e44410cb5d321676da222f7c29d3d2f018f89ad8f94fc0ae4a678930574dd'}
try:
    with opener.open('http://127.0.0.1:3001/proving-keys',timeout=30) as r: listed={k.get('name'):k for k in json.load(r).get('keys',[])}
except Exception:
    sys.exit('The local prover answers, but not with a list of its proving keys on /proving-keys. No candidate created.')
bad=[n for n,h in WANT.items() if [a.get('sha256') for a in listed.get(n,{}).get('artifacts',[]) if a.get('format')=='gnark']!=[h]]
if bad: sys.exit('The local prover does not list these ring proving keys with the digest SDK 0.10.0 pins: '+', '.join(bad)+'. No candidate created.')
print('GHOST V58A the prover lists the four ring proving keys with the pinned digests')
V58A_PROVER
C=$(mktemp -d "$W/refunds-v58a.XXXXXX")
VPID=''
# The validator is stopped by its own process id only; no process is ever matched by name or port.
stop_validator(){
  if [[ -n "$VPID" ]]; then
    kill "$VPID" 2>/dev/null || true
    for _ in $(seq 1 150); do kill -0 "$VPID" 2>/dev/null || break; sleep 0.2; done
    kill -9 "$VPID" 2>/dev/null || true; wait "$VPID" 2>/dev/null || true; VPID=''
  fi
}
# A copy of the service is a process that runs until it is stopped. The test stops every copy it starts, also when it
# fails. Should the test itself be stopped from outside, a copy would outlive it: it is stopped here, by the process
# id the test said it has, and only if what that process runs is the very file this workspace built as the service
# (the same file, by whatever path it is reached).
stop_services(){
  local pid
  if [[ -n "${C:-}" && -s "$C/evidence/service-run.txt" ]]; then
    for pid in $(sed -n 's/^GHOST V58A a copy of the service runs as process \([0-9][0-9]*\)$/\1/p' "$C/evidence/service-run.txt"); do
      if [[ "/proc/$pid/exe" -ef "$W/host/target/release/ghost-service" ]]; then kill -9 "$pid" 2>/dev/null || true; fi
    done
  fi
}
trap 'stop_services; stop_validator' EXIT
trap 'rc=$?; echo "V58A stopped at line $LINENO (exit $rc); candidate preserved: $C" >&2; if [[ -s "$C/evidence/validator.stdout.txt" ]]; then echo "--- last validator output ---" >&2; tail -n 25 "$C/evidence/validator.stdout.txt" >&2; fi; if [[ -n "$VPID" && -e "$C/ledger/validator.log" ]] && ! kill -0 "$VPID" 2>/dev/null; then echo "--- validator exited; last lines of its log ---" >&2; tail -n 40 "$C/ledger/validator.log" | cut -c1-400 >&2; fi' ERR
printf '\nGHOST V58A candidate: %s\n' "$C"
mkdir -p "$C"/{host/src/bin,host/tests,circuit/src,refund/src,program/src,verifier/src,reference/v57a,evidence,sbf,tools}
# Everything but the service is what V57A sealed, copied and not written here: the program -- its source, its build
# manifests and the file V52A built from them --, the verifier crate with its two keys, the two relations with
# their notes, the pool and token programs, the circuit tool, the notes of the gates before, and what the service
# is built with: the build manifest and the lock file, its client for a node, its front door and the lines that
# put its binary together. The common code is written below and is V57A's, byte for byte: one digest pins it here
# and beside it. The service, which this gate changes, is kept beside the file that takes its place, as it was
# sealed by V57A's gate, and so are the four files this gate does not change.
cp "$N/circuit/"{Cargo.toml,Cargo.lock,rust-toolchain.toml} "$C/circuit/"; cp "$N/circuit/src/lib.rs" "$C/circuit/src/"
cp "$N/refund/"{Cargo.toml,Cargo.lock,rust-toolchain.toml} "$C/refund/"; cp "$N/refund/src/lib.rs" "$C/refund/src/"; cp "$N/"{MARKET-DOOR.md,MARKET-PROGRAM.md,MARKET-SERVICE.md,SIGNED-SERVICE.md,ONE-TRANSACTION.md,NODE-LEDGER.md,FRONT-DOOR.md,SUITE.md,POOL-NUMBERS.md} "$C/"
cp "$N/program/"{Cargo.toml,Cargo.lock} "$C/program/"; cp "$N/program/src/lib.rs" "$C/program/src/"; cp "$N/sbf/ghost_atomic_cpi_gate.so" "$C/sbf/"
cp "$N/verifier/"{Cargo.toml,market.verifying_key.solana.bin,refund.verifying_key.solana.bin} "$C/verifier/"; cp "$N/verifier/src/lib.rs" "$C/verifier/src/"
cp "$N/"{spp.so,token.so} "$C/"; cp "$N/host/"{Cargo.toml,Cargo.lock} "$C/host/"; cp "$N/host/src/"{node.rs,door.rs} "$C/host/src/"; cp "$N/host/src/bin/ghost-service.rs" "$C/host/src/bin/"
cp "$N/host/src/"{core.rs,node.rs,door.rs,service.rs} "$N/host/src/bin/ghost-service.rs" "$C/reference/v57a/"
cp -L "$XARK" "$C/tools/xark"; chmod 700 "$C/tools/xark"; XARK="$C/tools/xark"; "$XARK" --version > "$C/evidence/xark-version.txt"
printf '%s\n' "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" "$H" "$L" "$M" "$A" "$Q" "$O" "$V" "$J" "$Z" "$Y" "$X" "$I" "$N" > "$C/evidence/prior-paths.txt"
"$VALIDATOR" --version > "$C/evidence/validator-version.txt"
py - "$VALIDATOR" "${VINFO[0]}" "$VALIDATOR_SOURCE" "$VERSION_LINE" "$V45_VERSION_LINE" "$C/evidence/validator.json" <<'V58A_VALIDATOR_RECORD'
import hashlib,json,sys
real,found,source,line,v45,out=sys.argv[1:]
h=hashlib.sha256();size=0
with open(real,'rb') as f:
    for block in iter(lambda:f.read(1<<20),b''): h.update(block);size+=len(block)
with open(out,'w') as f:
    json.dump({'path':found,'realpath':real,'located':source,'version_line':line,'v45_fix1_version_line':None if v45=='-' else v45,'sha256':h.hexdigest(),'bytes':size},f,indent=1,sort_keys=True);f.write('\n')
V58A_VALIDATOR_RECORD
cat > "$C/DO_NOT_DEPLOY.txt" <<'NOTICE'
TEST ONLY. The refunds of the service: the service of GHOST pays back, by itself, an order whose last slot has passed, on a local ledger of the pinned Agave 4.3.2 solana-test-validator, with revision 6 of the GHOST program as V52A built it, taken from the sealed V57A candidate and not built again. The program holds two seeded Groth16 verifying keys that anyone can forge, a synthetic platform address and a program id nobody holds a key for. The ledger of this run was made for it and is gone when the gate ends: its genesis holds synthetic accounts only, three synthetic tokens, a pool config with a synthetic governance key, the pool's registry records of the three tokens and its counter as the pool's SDK lays them out and not as any instruction of the pool made them, and the three program files with thirty-two zero bytes as the one who may replace them. Every wallet of the run is a publicly known test key, the service's wallet included: the master secret of the service is in fixtures/master.txt and is derived from a fixed label. It hides nothing: with it every pool key, every order and every market state of this run can be read, and every transaction of the service signed again; fixtures/roles.txt holds the nullifier secrets of the synthetic wallets, and snapshots/notes.tsv opens every note. The shielded pool proofs were made by the local prover during the run. This gate shows that the service, when it has no payment to make and no order to fill, pays back the oldest order it can read whose last slot has passed: the whole note, to the address the order names, through the refund door, with both proofs of its own making and its own wallet paying; that it fills before it pays back; that an order whose refund cannot be built is kept back and does not stand in the way of the next; and that the pool refuses the refund a maker sends after the service's, so that nothing is paid twice. A refund earns the service nothing and costs it the fee of its transaction and the pool's tree fee, and nothing in this gate limits how many it makes: anybody can make orders that cannot be filled, for the service to pay back. No refund of the service was lost, late, stopped or raced by its maker in this run, and none was for a market the service does not run. As V57A did, this gate shows that the service asks its node for the pool's registry account of the mint of every market it reads of and writes and reads the number it finds there; that with the pool's SDK and that registry every wallet of the run finds the notes the run paid it, once it has tried its own viewing key on every output of the ring, and nothing before; and, as V54B and V57A did, that the service keeps a record of what it read of the ledger and reads no block twice; that a record whose last line was cut off is read up to there, and that a record which is not this ledger's is found out and stops the service; that a service can begin with the pool's tree as the ledger holds it; that it proves against the tree it read when a leaf of somebody else has landed since; that it uses what an indexer says of a nullifier only if it holds against the ledger; that it shows the public a market in steps and rounded, and makes its quotes from that view; and that it takes no master secret from a file others can read. The indexer of this run is the test's own and no indexer of anybody's network: it speaks the words the pool's client expects and answers for the first tree of spent notes, because nobody tends that tree here; on a network a forester moves spent notes into it in batches, and no answer for a tree that has moved was ever checked. The record grows without end and is read through at every start. A service that begins with the ledger's tree knows nothing from before, and one that loses its record cannot begin again for the markets it ran. A view in steps hides small trades inside a step; it does not hide a trade that moves its digits, a trader learns the true price of his own fill, and the service sees everything. The door of this run listens on this machine only and knows nobody. The node of this run is one validator on one machine, reached through a relay of the test: it never forks, never takes a confirmed block back, never drops a transaction it was handed and is never busy, and every transaction of the run was sent when the one before it was confirmed, so no two changes of the tree share a slot. It does not show a busy or a public network, a node that lies, a fork, a blockhash that ran out, load, key backup or a change of keys, nor any privacy against whoever holds the master secret or against the node or the indexer the service asks. An order by public deposit is public in its maker and its amount; a deposit of the default ring names its owner; a transaction that fails is public too, with everything it carried, and one the node refuses is seen by that node. An output of this ring does not name its recipient: no wallet of the pool's own making and no indexer that serves such wallets shows a note of it, and the reading shown here was made with the Rust SDK, not in a browser. No instruction of the pool registered a token in this run, and no market was created before its mint was registered. No independent review has looked at the relations, the program or the service. No real funds, public RPC or deployment. Never reuse these keys, this master secret or this ELF. Do not upload fixtures, snapshots, work folders, the ledger folder, proofs, key files or ELF files.
NOTICE
cat > "$C/REFUNDS.md" <<'V58A_NOTES'
# V58A: the service pays back what nobody can fill any more

LOCAL TEST ONLY. Synthetic keys, two seeded verifying keys, a local validator made for this run. Never deploy.

## 1. What this gate is

An order has a last slot. After it nobody can fill the order, and what the order holds stays with the market's
address until somebody builds its refund. Up to V57A only its maker did that: two proofs of her own, and
somebody to send the transaction. A buyer who made her order on your page cannot do that yet. Her money would
sit there.

In this gate the service pays such an order back by itself.

It is an engine gate. It runs the whole run of V57A again with the changed service, three transactions longer.
Its candidate takes the place of V57A's as the engine the launchpad's gates start from.

## 2. What changed

**One thing the service does when it has nothing else to do.** A turn of the service delivers one transaction
or none. First a payment of fees somebody asked for; then the oldest order it can fill. That is V57A. New: if
there is neither, it looks for the oldest order it can read whose last slot is before the slot it was told, and
pays it back.

| What | Before | Now |
|---|---|---|
| An order whose last slot has passed | stays until its maker pays herself back | the service pays it back |
| What the service's wallet signs | market doors | market doors and refund doors |
| How the service is started | 14 things it is told | 15: the folder of the refund relation is the last |
| The service's source | V57A's | V57A's with 10 changed places, each written out in the checker |

**What a refund of the service is.** The refund a maker builds, unchanged, by the same lines of the common code:
one note of the market in, one note of the address the order names out, the whole amount, good from the slot
after the order's last. It needs no key of anybody. The program signs for the market's address, as it does for
a maker. So it does not matter whose market the order is of, or whether the service runs that market.

**What the service checks before it proves.** That the relation's own rules accept the refund. An order whose
refund cannot be built is kept back for as long as the process lives, and the turn goes on to the next order.
That matters: anybody can put an order on the ledger that pays an address nothing can be encrypted to. Such an
order must not stand in the way of any other.

**How it waits.** As for any delivery: its node runs the transaction once before it sends it, and the service
waits until the ledger has confirmed it, at most 32 slots from the slot it was told.

**A maker can still pay herself back.** Whoever comes second, she or the service, finds the note spent. The
pool refuses the second refund. Nothing is paid twice.

**What did not change.** The program, both relations, the common code, the service's client for a node, its
front door, the lines that put its binary together, its record of the ledger, its doors and what they answer.
The words of STATUS are the same: an order that was kept back still counts among `orders`, and the turn that
kept it back says `kept_back=<leaf>`.

**What the launchpad has to change.** One thing: it starts the service with one more argument. The next
launchpad gate does that.

## 3. What the run shows

Everything V57A showed, again: three markets, 18 orders of which 13 are filled and 5 paid back, the service
stopped and started ten times, its record cut off, a false record refused, an indexer that lies, every wallet
reading its 27 notes with the pool's SDK. Now 78 transactions, 14 of which fail on the ledger as they must.
The checker predicts the 186 answers and 26 turns.

New:

- **The service paid back two orders.** A small order of a public wallet, which it had never filled because its
  fee was below the least the service works for; and an order made of shielded notes that was good for two
  slots. Each note went whole to the address its order names. Each maker opened what she was paid with the
  blinding of her order note, as after any refund.
- **Filling comes first.** The turn before the first refund was told a slot after the small order's last, too.
  It found an order it could fill, filled it, and left the small one where it was.
- **Each of the two makers then sent a refund of their own**, not knowing. The pool refused both: the note was
  spent. Their relayer lost the fee of a failed transaction, 5350 lamports, and nothing else happened.
- **An order nobody can be paid for did not stop anything.** A stranger made a second order that pays the
  address nothing can be encrypted to, good for two slots, just before the order made of shielded notes. Both
  lapsed. The service met the stranger's first, found out that its refund cannot be built, kept it back, and
  paid the other back in the same turn. Each later life of the service found that out again, once: four lives.
- **Three orders were paid back by their makers, as before:** one the service cannot read, one whose maker came
  before the service's next turn, and one of the market the service does not run, in the old way with a stage.
- **What a refund costs.** 10350 lamports from the service's wallet: 5000 for the pool's tree and 5350 for the
  transaction. A fill costs it 10500 and earns it a fee of at least 30000. A refund earns it nothing.
- **The checker holds all of it against its own statement of the policy.** It says for every turn whether an
  order must be paid back, which one, and which must be kept back. It reads the two refund doors the service
  signed from their bytes, rebuilds the statement the program wrote, opens the note that was paid back, and
  takes the cost from the service's wallet to the lamport.

## 4. What it does not show

- **A refund of an order of a market the service does not run.** The one such order of the run is still good
  when the service last looks, and its maker pays herself back. Nothing in a refund depends on who runs the
  market; no run shows it.
- **A refund that is lost on its way, late, or stopped with the service.** Every refund of the service in this
  run lands, and the service hears so. If one were lost, the service would give up after 32 slots and build
  another at its next idle turn. A refund has no last slot on the ledger: should the lost one turn up later,
  one of the two fails and costs its fee.
- **A maker and the service sending at the same moment.** Here the service is always first by many slots. If
  both are on their way, one fails on the ledger and costs its sender the fee of a transaction.
- **A turn that is told the very last slot of an order.** The test always waits for the slot after.
- **A life that works by itself paying an order back.** The two refunds are in turns the test asked for. The
  life that works by itself meets only the order it keeps back.
- **An indexer asked about a refund.** The two refunds are made by lives that were given none.
- **The mutants and the faults of V54B, again.** As in V57A: for this gate I ran what section 7 lists.
- **Anything in a browser, a real network, an indexer of the pool, real funds.** As before.

## 5. What a refund costs you, and how that can be used against you

A refund earns the service nothing and costs it 10350 lamports. The relation pays the note back whole: there
is no place in it for a fee, and I did not change the relation.

So anybody can make the service spend. He makes an order that cannot be filled, good for a few slots: a limit
nobody sells at is enough. It costs him the fee of his deposit, about 5200 lamports, and his money comes back
whole, paid for by you. For every lamport he spends, your service spends about two.

What bounds it: the service delivers one transaction a turn, and only when it has nothing to fill. At one
refund every two seconds that is about 0.45 SOL a day, for as long as somebody keeps it up, at about half that
cost to him. Orders of honest people wait behind his in the same line: oldest first.

Nothing in this gate limits it. There is no least amount, no budget and no switch. Section 6 asks you.

What it does not put at risk: nobody's money but the service's own wallet. A maker can always be paid back by
her own refund, whatever the service does.

## 6. What is yours to decide

1. **Whether refunds by the service should have a limit, and which.** The choices I see:
   - a budget: so many lamports a day for refunds, and after that makers pay themselves back;
   - only orders the service was told of: an order made through your page is known to your server, and it could
     tell the service which orders are its users';
   - a pause between two refunds;
   - nothing, and you watch the wallet.
   A least amount does not help: his money comes back whatever the amount is.
2. **Whether a refund should cost its maker something.** Then the relation has to change: a new circuit, a new
   verifying key in the program, a new revision of the program. That is the one clean answer to point 1, and
   it is the most work.
3. **How long an order from your page is good for.** Still open from FLOWS.md. It now also says how long a
   buyer waits for her money when her order is not filled: its life, and then the service's next idle turn.

Still open: the other points of section 6 of FLOWS.md, the two of POOL-NUMBERS.md and the two of PAID.md.

## 7. What is in the candidate, and what was run against this gate

- `host/src/service.rs`: the changed source. `reference/v57a/` holds V57A's, and the checker writes out every
  change between them. `host/src/core.rs` is V57A's, byte for byte.
- `host/src/node.rs`, `host/src/door.rs`, `host/src/bin/ghost-service.rs`: V57A's, taken and pinned.
- `host/tests/signed_service.rs`: the test. `check.py`: the checker. `bridge.py`: the bridge, V57A's lines.
- `work/service-a/refund-*`: the two refunds the service proved. `snapshots/script.tsv`: every turn.
- `evidence/gate-status.json`, `evidence/postcheck.txt`: the checker's status and what it said.
- `evidence/v58a-results.sha256`: seals the candidate.
- Everything else is as in V57A's candidate, and `POOL-NUMBERS.md` and `SUITE.md` still say what that is.

Run against this gate in my sandbox, where the pool's proofs are stand-ins:

- **Eight changes to the new lines of the service**, each put into the service and taken through the whole run
  and the checker. Seven must be noticed, and were, by the test: the service paying back an order that is still
  good (its node refused the refund before sending it: the ledger's clock had not reached the order's last slot);
  paying back before it fills; ending its turn when a refund cannot be built; forgetting which order it kept
  back; paying back the newest first; building a refund that is good from the last slot of its order instead of
  the slot after; and naming another first slot in the door than the one it proved.
- **One of the eight this run cannot notice**, and did not: the service paying back in the very last slot of an
  order. No turn of the run is told that slot, as section 4 says.
- **39 altered candidates.** The checker was given a passed candidate with one thing altered, thirty for what
  this gate added and nine of V57A's again. For this gate: the script saying a turn was idle that paid back, or
  paid back without keeping the older order back, or kept it back twice in a life, or not again in a later one;
  the refund that came second said to have landed, or to have failed for another reason; the journal saying
  otherwise than the script; the refund door of the service with another first slot, another mint or another
  result; a relayer as its signer, another fee, a lamport less from the service's wallet; the note paid back
  with another amount or another owner; one caught failure less in what the service said; the run's own line
  with other counts; and the sources changed. It stopped at each.
- **The gate itself** in five kinds of shell, and made to stop on purpose: without a prover, with a prover that
  lists another key, with V54B's candidate in place of V57A's, with a V57A candidate that lost its list of
  earlier candidates or one line of it, that has a sealed file changed, or that holds another service; with a
  number of ticks it does not take; and with each of the six sources it writes edited by one character.
V58A_NOTES
cat > "$C/host/src/core.rs" <<'V58A_CORE_RUST'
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
V58A_CORE_RUST
cat > "$C/host/src/service.rs" <<'V58A_SERVICE_RUST'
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
// It keeps a journal (journal.tsv in its work folder): what it was asked and what it did, in the order it happened.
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
/// one for every block that held something for it, whole; one for a while in which there was nothing. Each line
/// is its length, its kind, its slot, what it holds, and a hash over all of that and the hash of the line before:
/// a line that was not written to its end, or that somebody changed, is no line of the record, and neither is
/// anything behind it.
struct Record{file:fs::File,chain:[u8;32],slot:u64}
const BEGAN:u8=0;const BLOCK:u8=1;const NOTHING:u8=2;
/// The line of the record that begins at `at`, if it is whole and follows `chain`: its kind, its slot, what it
/// holds, its hash, and where the next line begins.
fn line_at<'a>(held:&'a [u8],at:usize,chain:&[u8;32])->Option<(u8,u64,&'a [u8],[u8;32],usize)>{
    let n=u32::from_le_bytes(held.get(at..at+4)?.try_into().ok()?) as usize;if n<9{return None}
    let line=held.get(at+4..at+4+n)?;let hash:[u8;32]=held.get(at+4+n..at+36+n)?.try_into().ok()?;
    (Sha256::hashv(&[chain,line]).ok()?==hash).then(||(line[0],n64(&line[1..9]),&line[9..],hash,at+36+n))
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
    /// Signs one instruction as a transaction of the service's wallet and hands it to the node. Err: the node did
    /// not take it. Ok: it is on its way.
    fn hand_in(&mut self,signer:&[u8;32],ix:&Instruction,market:&Pubkey,last:u64)->Result<Flying,String>{
        let before=self.node.account(market);let recent=self.node.blockhash();
        let flight=self.node.hand_in(&signed(signer,ix,&recent))?;Ok(Flying{flight,market:*market,before,last})
    }
    /// Looks once at a delivery that is on its way. Some: the ledger has confirmed it, or it can no longer land as
    /// it was meant: the slot `last` has passed, or the account at `market` is no longer what it was when the
    /// transaction was handed in. Ok is the slot it landed in. None: it is still on its way.
    fn look(&mut self,f:&mut Flying)->Option<Result<u64,String>>{
        let (market,last,before)=(f.market,f.last,&f.before);
        self.node.look(&mut f.flight,|node|{
            if node.slot()>last{return Some("it did not land within its window".to_string())}
            (node.account(&market)!=*before).then(||"the market has moved on".to_string())
        })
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
    tree:Leaves,first:Tree,record:Option<Record>,checked:bool,indexer:Option<SprIndexer>,doubt:Option<&'static str>,step:u64,digits:u32,stepped:u64,cursor:usize,listings:Vec<Listing>,book:Vec<Booked>,unread:Vec<Unread>,known:Vec<ShieldedAddress>,claims:Vec<([u8;32],bool)>,numbers:BTreeMap<[u8;32],u64>,
    spent:HashSet<[u8;32]>,set_aside:HashSet<[u8;32]>,kept_back:HashSet<[u8;32]>,proofs:u64,at:u64,turned:u64,idle:u64}
impl Service{
    #[allow(clippy::too_many_arguments)]
    fn new(master:[u8;32],platform:ShieldedAddress,xark:PathBuf,circuit:PathBuf,refund:PathBuf,work:PathBuf,least_fee:u64,step:u64,digits:u32,indexer:Option<SprIndexer>)->Self{
        fs::create_dir_all(&work).expect("the work folder");let me=wallet(service_identity(&master));
        let mut s=Service{master,me,platform,xark,circuit,refund,work,least_fee,e:env(),prover:local_prover(),tree:Leaves::empty(),first:Tree::new(),record:None,checked:false,indexer,doubt:None,step,digits,stepped:0,cursor:0,listings:vec![],book:vec![],unread:vec![],known:vec![platform],claims:vec![],numbers:BTreeMap::new(),
            spent:HashSet::new(),set_aside:HashSet::new(),kept_back:HashSet::new(),proofs:0,at:0,turned:0,idle:0};
        // What no ledger holds: the addresses given to the service, and the payments asked for.
        for l in fs::read_to_string(s.work.join("addresses.txt")).unwrap_or_default().lines(){if let Some(a)=address_of(l){if !s.known.contains(&a){s.known.push(a);}}}
        for l in fs::read_to_string(s.work.join("claims.txt")).unwrap_or_default().lines(){if let Some((m,w))=l.split_once(' '){if let Some(m)=unhex32(m){s.claims.push((m,w=="platform"));}}}
        s
    }
    /// The record of what the service read of the ledger. A life that finds one reads it through, line by line, as
    /// it would read the blocks themselves, and asks its node only for what came after. A life that finds none
    /// begins one: at the slot it is told, with a tree that holds nothing, which is right for a ledger whose pool
    /// was empty before that slot; or, told `now`, with the tree as the ledger holds it at this moment. Then
    /// nothing from before concerns it: no market, no order, no note.
    fn begin(&mut self,link:&mut Link,first:&str){
        let path=self.work.join("record.bin");let held=fs::read(&path).unwrap_or_default();let (mut at,mut chain,mut slot)=(0,[0u8;32],0);
        while let Some((kind,of,holds,hash,next))=line_at(&held,at,&chain){
            match (kind,at){
                (BEGAN,0)=>if !holds.is_empty(){
                    let leaves=n64(&holds[..8]);let root:[u8;32]=holds[8..40].try_into().unwrap();
                    self.tree=Leaves::new(leaves,root,holds[40..].chunks(32).map(|c|c.try_into().unwrap()).collect());
                },
                (BLOCK,1..)=>{let Some(groups)=groups_of_bytes(holds) else{break};self.number(link,of,&groups);self.block(of,&groups);}
                (NOTHING,1..)=>{}
                _=>break,
            }
            (at,chain,slot)=(next,hash,of);
        }
        if at==0&&!held.is_empty(){eprintln!("the record of the ledger in {} does not begin as a record does; this service does not guess where to read from",path.display());std::process::exit(3);}
        let mut file=fs::OpenOptions::new().create(true).read(true).write(true).truncate(false).open(&path).expect("the work folder");
        // What stands behind the last whole line was never a line: it is cut off, and those blocks are read again.
        file.set_len(at as u64).expect("the record");{use std::io::Seek as _;file.seek(std::io::SeekFrom::End(0)).expect("the record");}
        self.record=Some(Record{file,chain,slot});
        if at==0{
            if first=="now"{
                let (seen,account)=link.node.account_at(&self.e.tree);let (leaves,root,left)=frontier(&account.expect("the pool's tree account").2,&self.e.tree);
                let mut holds=leaves.to_le_bytes().to_vec();holds.extend_from_slice(&root);for l in &left{holds.extend_from_slice(l);}
                self.tree=Leaves::new(leaves,root,left);self.keep(BEGAN,seen,&holds);
            }else{self.keep(BEGAN,first.parse::<u64>().expect("the first slot to read, or `now`").saturating_sub(1),&[]);}
        }
        link.node.next=self.record.as_ref().unwrap().slot+1;
    }
    /// One more line of the record, written to its end before anything is done with what it holds.
    fn keep(&mut self,kind:u8,slot:u64,holds:&[u8]){
        use std::io::Write as _;let r=self.record.as_mut().expect("the record");
        let mut line=vec![kind];line.extend_from_slice(&slot.to_le_bytes());line.extend_from_slice(holds);let hash=Sha256::hashv(&[&r.chain,&line]).unwrap();
        let mut whole=u32::try_from(line.len()).unwrap().to_le_bytes().to_vec();whole.extend_from_slice(&line);whole.extend_from_slice(&hash);
        r.file.write_all(&whole).and_then(|_|r.file.sync_data()).expect("the record");(r.chain,r.slot)=(hash,slot);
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
    /// One line of the journal: what kind of thing happened, the slot the service stood at, what it was about, and
    /// what came of it. The journal is written to and never read here.
    fn note(&self,kind:&str,slot:u64,detail:&str,answer:&str){
        use std::io::Write;let mut f=fs::OpenOptions::new().create(true).append(true).open(self.work.join("journal.tsv")).expect("the work folder");
        writeln!(f,"{kind}\t{slot}\t{detail}\t{answer}").expect("the journal");
    }
    fn keep_claims(&self){fs::write(self.work.join("claims.txt"),self.claims.iter().map(|(m,p)|format!("{} {}\n",hex(m),if *p{"platform"}else{"creator"})).collect::<String>()).expect("the work folder");}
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
    fn sync(&mut self,link:&mut Link)->u64{
        let held=if self.checked{None}else{let (seen,account)=link.node.account_at(&self.e.tree);account.map(|a|(seen,frontier(&a.2,&self.e.tree)))};
        let now=link.slot();self.at=now;let mut read=link.node.blocks(now).into_iter().peekable();
        while let Some((slot,mut groups))=read.next(){
            while read.peek().is_some_and(|(next,_)|*next==slot){groups.extend(read.next().unwrap().1);}
            groups.retain(|g|std::iter::once(&g.outer).chain(&g.inner).any(|i|i.program_id==self.e.app||i.program_id==self.e.spp));
            if groups.is_empty(){continue}
            if let Some((seen,tree))=&held{if slot>*seen{self.check(tree);}}
            self.keep(BLOCK,slot,&groups_bytes(&groups));self.number(link,slot,&groups);self.block(slot,&groups);
        }
        if let Some((seen,tree))=&held{if now>=*seen{self.check(tree);}}
        if self.record.as_ref().is_some_and(|r|now>=r.slot+MARK){self.keep(NOTHING,now,&[]);}
        self.show(now/self.step);now
    }
    /// The tree the service has read, up to a slot, against the tree the ledger held at that slot. If they are not
    /// the same, what it read, from its record or from its node, is not what the ledger holds, and nothing it
    /// would prove could land. It says so and stops: whoever runs it decides where it reads from.
    fn check(&mut self,ledger:&(u64,[u8;32],Vec<[u8;32]>)){
        if self.checked{return}self.checked=true;if (ledger.0,ledger.1)==(self.tree.leaves,self.tree.root()){return}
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
        let wire=application_proof(&self.xark,&self.circuit,&self.work,name,&json,"ghost-market-verifier",FIELDS).map_err(Fault::Failed)?;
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
        let wire=application_proof(&self.xark,&self.refund,&self.work,name,&json,"ghost-refund-verifier",REFUND_FIELDS).map_err(Fault::Failed)?;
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
        // comes second finds the note spent. While the refund is on its way the service watches the program's own
        // account, which never changes: a refund does not depend on what a market has become meanwhile.
        let mut lapsed:Vec<usize>=(0..self.book.len()).filter(|i|self.book[*i].order.expiry<slot&&!self.kept_back.contains(&self.book[*i].note.utxo_hash)).collect();lapsed.sort_by_key(|i|self.book[*i].seq);
        for i in lapsed{
            let (leaf,subject)=(self.book[i].note.leaf_index,self.book[i].note.utxo_hash);let name=format!("refund-{leaf}-s{slot}");
            match self.pay_back(link,i,&me,slot,&name){
                // A refund the relation refuses is the order's own fault, and will not change: it is kept back.
                Err(Fault::Refused)=>{self.kept_back.insert(subject);said.push(format!("kept_back={leaf}"));continue}
                Err(Fault::Failed(why))=>{said.push(format!("not_prepared={name} why={}",why.replace(' ',"_")));return Turn::Over(said.join(" "))}
                Ok(ix)=>{if let Some(why)=self.doubt.take(){said.push(format!("indexer={why}"));}let program=self.e.app;return self.leave(link,said,name,&ix,&program,slot+32,false)}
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
        if !self.known.contains(&a){use std::io::Write;let mut f=fs::OpenOptions::new().create(true).append(true).open(self.work.join("addresses.txt")).expect("the work folder");writeln!(f,"{line}").unwrap();}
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
    /// One question asked at the door, any but for a turn: the answer, as the door gives it. What was asked and
    /// what was answered goes into the journal, with the slot the service looked at the ledger for it.
    fn answer(&mut self,link:&mut Link,door:&str,q:&Value)->Value{
        let text=|k:&str|plain(q[k].as_str().unwrap_or(""));let mint=|k:&str|q[k].as_str().and_then(unhex32);
        let (detail,line)=match door{
            "/status"=>(String::new(),self.status(link)),
            "/market"=>(format!(" market={}",text("market")),match mint("market"){None=>"NO-MARKET no_such_market".to_string(),Some(m)=>self.market(link,&m)}),
            "/register"=>(format!(" address={}",text("address")),self.register(link,q["address"].as_str().unwrap_or(""))),
            "/claim"=>(format!(" market={} ledger={}",text("market"),text("ledger")),match mint("market"){None=>"NO-SUCH-MARKET".to_string(),Some(m)=>self.claim(link,&m,q["ledger"].as_str().unwrap_or(""))}),
            "/quote"=>(format!(" market={} side={} amount={}",text("market"),text("side"),text("amount")),
                match (mint("market"),match q["side"].as_str(){Some("buy")=>Some(SIDE_BUY),Some("sell")=>Some(SIDE_SELL),_=>None},q["amount"].as_str().and_then(|x|x.parse().ok())){
                    (Some(m),Some(side),Some(amount))=>self.quote(link,&m,side,amount),_=>"NO-QUOTE not_a_question".to_string()}),
            "/opening"=>{let detail=format!(" market={}",text("market"));
                match mint("market"){None=>(detail,"NOT-READY no_such_market".to_string()),Some(m)=>match self.opening(link,&m){
                    // The instructions its creator must deliver herself: each with its program, its accounts and its data.
                    Ok(ixs)=>{self.note("asked",self.at,&format!("/opening{detail}"),&format!("OPENING {}",ixs.len()));
                        return json!({"said":"OPENING","instructions":ixs.iter().map(|ix|json!({"program":hex(ix.program_id.as_ref()),"data":hex(&ix.data),
                            "accounts":ix.accounts.iter().map(|m|json!({"key":hex(m.pubkey.as_ref()),"signer":m.is_signer,"writable":m.is_writable})).collect::<Vec<_>>()})).collect::<Vec<_>>()})}
                    Err(why)=>(detail,format!("NOT-READY {}",why.replace(' ',"_")))}}}
            _=>(String::new(),"NO-SUCH-DOOR".to_string()),
        };
        self.note("asked",self.at,&format!("{door}{detail}"),&line);object_of(&line)
    }
}
/// What somebody else wrote, as it may stand in a line of the journal: at most 300 characters, none of them a
/// space or anything that is not plain.
fn plain(s:&str)->String{s.chars().take(300).map(|c|if c.is_ascii_graphic(){c}else{'?'}).collect()}
/// An answer of the service as the door gives it: a JSON object. Its member `said` is the answer's first word. What
/// follows the word in the answer, `name=value` by `name=value`, is given member by member, every value as text: an
/// amount does not fit the numbers of every language. Anything else that follows the word is given as `why`.
fn object_of(line:&str)->Value{
    let mut p=line.split(' ');let mut o=serde_json::Map::new();o.insert("said".to_string(),json!(p.next().unwrap_or("")));
    for part in p{match part.split_once('='){Some((k,v))=>{o.insert(k.to_string(),json!(v));}None=>{o.insert("why".to_string(),json!(part));}}}
    Value::Object(o)
}
fn address_of(line:&str)->Option<ShieldedAddress>{let b:[u8;ADDRESS_BYTES]=unhex(line)?.try_into().ok()?;ShieldedAddress::from_bytes(&b).ok()}
/// The service's process. It opens its door, says where, and then one thread does everything, again and again:
/// it answers what is asked at the door; it looks at the delivery that is on its way, if there is one; and if there
/// is none, it works a turn when somebody asked for one, or by itself, when its time to look has come and the
/// ledger has moved since its last turn. It is stopped by stopping the process: it holds nothing that is not on
/// the ledger or in its work folder.
fn serve(){
    let a:Vec<String>=std::env::args().collect();
    if a.len()!=16{eprintln!("usage: ghost-service <master secret file> <platform address> <circuit tool> <market relation folder> <work folder> <least fee in lamports> <node, as http://host:port> <first slot to read, or `now`: begin with the tree as the ledger holds it> <milliseconds between two looks at a delivery and at the door> <door, as address:port> <milliseconds between two looks at the ledger by itself, 0: only when asked> <slots of a step of what the public is shown> <digits what is shown is rounded to, 0: as it is> <indexer of the pool, as http://host:port, or -: none> <refund relation folder>");std::process::exit(2);}
    // The master secret is in a file nobody but its owner can read. A file others can read is not taken.
    #[cfg(unix)]{use std::os::unix::fs::PermissionsExt as _;let mode=fs::metadata(&a[1]).expect("the master secret file").permissions().mode()&0o777;
        if mode&0o077!=0{eprintln!("the master secret file {} can be read by others than its owner (its mode is {mode:o}): this service does not take a secret from it",a[1]);std::process::exit(2);}}
    let master:[u8;32]=unhex32(fs::read_to_string(&a[1]).expect("the master secret file").trim()).expect("32 bytes in hex");
    let (step,digits):(u64,u32)=(a[12].parse().ok().filter(|n|*n>0).expect("the slots of a step: one at least"),a[13].parse().ok().filter(|n|*n<=18).expect("the digits: eighteen at most"));
    let indexer=(a[14]!="-").then(||SprIndexer::new(&a[14]));let asks=indexer.is_some();
    let mut s=Service::new(master,address_of(&a[2]).filter(sound).expect("the platform's shielded address"),PathBuf::from(&a[3]),PathBuf::from(&a[4]),PathBuf::from(&a[15]),PathBuf::from(&a[5]),a[6].parse().expect("the least fee"),step,digits,indexer);
    let mut link=Link{node:Node::new(&a[7],0)};s.begin(&mut link,&a[8]);
    let pause=Duration::from_millis(a[9].parse().expect("milliseconds"));let every=Duration::from_millis(a[11].parse().expect("milliseconds"));
    let (door,asked)=open_door(&a[10]);
    s.note("start",0,&format!("door={door} every={} step={step} digits={digits} indexer={} record={} leaves={}",every.as_millis(),u8::from(asks),s.record.as_ref().unwrap().slot,s.tree.leaves),"-");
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
V58A_SERVICE_RUST
cat > "$C/host/tests/signed_service.rs" <<'V58A_HOST_RUST'
//! V58A: the service pays back what nobody can fill any more. The service of GHOST on the project's pinned local
//! validator, with the
//! released shielded pool program and revision 6 of the GHOST program, as V52A built it. Synthetic keys and
//! assets; never deploy.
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
//! What V57A could not show, and this run does. An order whose last slot has passed is paid back by the service,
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
        println!("GHOST V58A WAITING for slot {slot}: {why}; the ledger is at {}",self.slot);
        while self.now()<slot{std::thread::sleep(Duration::from_millis(100));}
    }
    fn count(&mut self,what:&'static str)->u64{let n=self.counts.entry(what).or_default();*n+=1;*n}
    fn asset_name(&self,m:&Mint)->String{if *m==Mint::SOL{"sol".to_string()}else{MARKETS[self.markets.iter().position(|k|k.mint==*m).unwrap()].0.to_string()}}
    /// One line of the script: what somebody did or asked, and what came of it, with the newest slot the ledger had
    /// confirmed when the line was written. It is asked for here, after the thing the line tells of: whatever slot
    /// the service was told while it answered is no newer.
    fn said(&mut self,kind:&str,name:&str,detail:&str,answer:&str){
        self.now();
        writeln!(self.t.script,"{}\t{}\t{kind}\t{name}\t{detail}\t{answer}",self.events,self.slot).unwrap();self.events+=1;println!("GHOST V58A {} slot={} {name} {detail} -> {answer}",kind.to_uppercase(),self.slot);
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
            println!("GHOST V58A FAILED ON THE LEDGER {name} slot={} by={by} fee={} {why}",l.slot,l.fee);return Err(why)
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
        self.never.push(s.signature);println!("GHOST V58A REFUSED BEFORE IT WAS SENT {} by={} {why}",s.name,s.by);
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
/// a byte of what the service or the validator said.
fn relay(validator:u16,events:Teller<Relayed>,transcript:PathBuf,tree:Pubkey,hold:Arc<AtomicBool>,pool:Pubkey,tokens:Vec<[u8;32]>)->u16{
    let listener=TcpListener::bind("127.0.0.1:0").expect("a port for the relay");let port=listener.local_addr().unwrap().port();
    let said=Arc::new(Mutex::new((fs::OpenOptions::new().create(true).append(true).open(transcript).expect("the relay's record"),HashMap::<Vec<u8>,Verdict>::new())));
    writeln!(said.lock().unwrap().0,"@").unwrap();
    std::thread::spawn(move||{for stream in listener.incoming(){
        let Ok(stream)=stream else{break};let (events,said,hold,tokens)=(events.clone(),said.clone(),hold.clone(),tokens.clone());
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
                    let a=upstream(validator,&body);
                    // (Of a question for the slot, the slot that was answered is written down beside it; of one for
                    // the tree account, how many leaves the tree had in the answer and where its newest root stood;
                    // of one for the pool's registry account of a mint of this run, the mint and the number the
                    // answer held, or that it held none.)
                    let heard=serde_json::from_slice::<serde_json::Value>(&a).ok();
                    let slot=if method=="getSlot"{heard.as_ref().and_then(|x|x["result"].as_u64())}else if method=="getBlock"{v["params"][0].as_u64()}else{None};
                    let shown=if of_the_tree{use base64::Engine as _;heard.as_ref().and_then(|x|x["result"]["value"]["data"][0].as_str().map(str::to_string)).and_then(|d|base64::engine::general_purpose::STANDARD.decode(d).ok()).map(|d|tree_state(&d,&tree))}else{None};
                    let asked_for=if method=="getAccountInfo"{tokens.iter().find(|m|v["params"][0].as_str()==Some(registry_of(m).to_string().as_str())).copied()}else{None};
                    let number=asked_for.map(|m|{use base64::Engine as _;let held=heard.as_ref().map(|x|&x["result"]["value"]).filter(|a|!a.is_null()&&a["owner"].as_str()==Some(pool.to_string().as_str()));
                        (m,held.and_then(|a|base64::engine::general_purpose::STANDARD.decode(a["data"][0].as_str()?).ok()).and_then(|d|number_in(&pool,&m,&pool,&d)))});
                    match (slot,shown,number){(Some(s),_,_)=>writeln!(said.lock().unwrap().0,"{method}\t{s}").unwrap(),(_,Some((leaves,newest,_,_)),_)=>writeln!(said.lock().unwrap().0,"{method}\ttree\t{leaves}\t{newest}").unwrap(),
                        (_,_,Some((m,n)))=>writeln!(said.lock().unwrap().0,"{method}\tnumber\t{}\t{}",hex(&m),n.map_or("-".to_string(),|n|n.to_string())).unwrap(),_=>writeln!(said.lock().unwrap().0,"{method}").unwrap()}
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
struct Proc{name:String,child:Life,door:String,record:fs::File,asked:u64,rx:Receiver<String>,relayed:Receiver<Relayed>,held:Option<Answer>,wallet:Pubkey,hold:Arc<AtomicBool>,how:How,seen:usize}
/// How a life of the service is started: how often it looks at the ledger by itself (0: only when asked); the slots
/// of a step and the digits of what it shows the public (1 and 0: the market as it is, slot by slot); whether it
/// is given the indexer of this run; and where it begins if it finds no record of its own: at the first slot of
/// this run, with a tree that holds nothing, or with the tree as the ledger holds it at that moment.
#[derive(Clone,Copy,PartialEq)]
struct How{every:u64,step:u64,digits:u32,indexer:bool,now:bool}
const ASKED:How=How{every:0,step:1,digits:0,indexer:false,now:false};
impl How{fn text(&self)->String{format!("every={} step={} digits={} indexer={} from={}",self.every,self.step,self.digits,u8::from(self.indexer),if self.now{"now"}else{"first"})}}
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
    let (events,relayed)=channel();let hold=Arc::new(AtomicBool::new(false));let port=relay(w.validator,events,c.join("evidence").join(format!("service-{name}.asked.txt")),w.e.tree,hold.clone(),w.e.spp,MARKETS.iter().map(|x|x.2).collect());
    let mut child=Life(Command::new(env!("CARGO_BIN_EXE_ghost-service")).arg(c.join("fixtures/master.txt")).arg(hex(&w.w[PLATFORM].address.to_bytes())).arg(c.join("tools/xark")).arg(c.join("circuit")).arg(&work).arg(LEAST_FEE.to_string())
        .arg(format!("http://127.0.0.1:{port}")).arg(if how.now{"now".to_string()}else{w.first.to_string()}).arg(LOOK_MS.to_string()).arg("127.0.0.1:0").arg(every.to_string())
        .arg(how.step.to_string()).arg(how.digits.to_string()).arg(if how.indexer{format!("http://127.0.0.1:{}",w.indexer)}else{"-".to_string()}).arg(c.join("refund"))
        .stdin(Stdio::null()).stdout(Stdio::piped()).stderr(err).spawn().expect("the service starts"));
    // Whoever started this test is told which process the service is: should the test end without stopping it, that
    // is the process to stop.
    println!("GHOST V58A a copy of the service runs as process {}",child.0.id());
    let out=BufReader::new(child.0.stdout.take().unwrap());let (tx,rx)=channel();
    std::thread::spawn(move||{for l in out.lines(){let Ok(l)=l else{break};if tx.send(l).is_err(){break}}});
    let ready=rx.recv_timeout(Duration::from_secs(120)).unwrap_or_else(|_|panic!("the service {name} did not start; see evidence/service-{name}.stderr.txt"));
    let door=value(&ready,"door").to_string();assert!(door.starts_with("127.0.0.1:"),"the door of the service is on this machine");
    assert_eq!(ready,format!("READY door={door} wallet={} address={}",hex(w.w[SERVICE].solana.as_ref()),hex(&w.w[SERVICE].address.to_bytes())),"the service is the wallet and the address the master makes it");
    // The record of this copy's door: every life begins with a line of its own, and numbers its questions from 0.
    let mut record=fs::OpenOptions::new().create(true).append(true).open(c.join("evidence").join(format!("door-{name}.txt"))).unwrap();writeln!(record,"@ {}",how.text()).unwrap();
    let mut p=Proc{name:name.to_string(),child,door,record,asked:0,rx,relayed,held:None,wallet:w.w[SERVICE].solana,hold,how,seen:0};p.seen=journal_of(c,&p).len();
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
        .arg("http://127.0.0.1:1").arg(w.first.to_string()).arg(LOOK_MS.to_string()).arg("127.0.0.1:0").arg("0").arg("1").arg("0").arg("-").arg(c.join("refund")).stdin(Stdio::null()).output().expect("the service starts");
    let said=String::from_utf8_lossy(&out.stderr).to_string();fs::write(c.join("evidence/service-open.stderr.txt"),&said).unwrap();
    assert!(out.status.code()==Some(2)&&out.stdout.is_empty()&&said.contains("can be read by others than its owner (its mode is 644)"),"a master secret file others can read is not taken: {:?} {said}",out.status.code());
    assert!(fs::read_dir(&work).unwrap().count()==1,"it ended before it wrote anything");
    w.said("refused","open","what=a_master_secret_file_others_can_read","2");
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
        let ix=plain_door(&self.e,&relayer,vec![],&d);self.exec(name,&ix).unwrap();self.held[maker].remove(at);self.count("hidden_orders");
        let made=built.opened[0].clone();self.noted(first,name,format!("market_{}",MARKETS[mi].0),made.clone(),"order");
        if let Some(rest)=built.opened.get(1){self.held[maker].push(rest.clone());self.noted(first+1,name,role_name(maker).to_string(),rest.clone(),"rest");}
        let text=self.order_text(mi,maker,&order,amount,Some(input.leaf_index));self.said("hidden",name,&text,"-");
        self.orders.push(Made{name:name.into(),market:mi,maker,way:"hidden",order,note:made,slot:self.slot,filled:None,refunded:None});self.orders.len()-1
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
    println!("V58A genesis");
    let c=PathBuf::from(std::env::var("GHOST_V58A_OUT").unwrap());let fx=c.join("fixtures");let g=c.join("genesis");for d in [&fx,&g]{fs::create_dir(d).unwrap();}
    let k=cast();let (a,_)=starting_accounts(&c,&k);
    fs::write(fx.join("master.txt"),format!("{}\n",hex(&master()))).unwrap();
    fs::write(fx.join("pools.txt"),k.markets.iter().enumerate().map(|(i,x)|format!("{} {} {} {} {}\n",MARKETS[i].0,MARKETS[i].1,hex(x.solana.as_ref()),hex(&x.base),x.bump)).collect::<String>()).unwrap();
    fs::write(fx.join("roles.txt"),k.wallets.iter().enumerate().map(|(i,x)|format!("{} {} {} {} {} {}\n",role_name(i),hex(x.solana.as_ref()),hex(&x.address.owner_hash().unwrap()),hex(x.address.viewing_pubkey.as_bytes()),hex(&x.address.nullifier_pubkey),hex(&x.keys.nullifier_key.secret()[..]))).collect::<String>()).unwrap();
    fs::write(fx.join("ring.txt"),format!("{} {}\n",hex(&RING),hex(&to_bytes(&ring())))).unwrap();
    fs::write(g.join("accounts.tsv"),a.iter().map(|(x,v)|format!("{}\t{}\t{}\t{}\n",hex(x.as_ref()),hex(v.owner.as_ref()),v.lamports,if v.data.is_empty(){"-".to_string()}else{hex(&v.data)})).collect::<String>()).unwrap();
    fs::write(g.join("programs.tsv"),[("pool",k.e.spp,"spp.so"),("token_program",k.e.token,"token.so"),("program",k.e.app,"sbf/ghost_atomic_cpi_gate.so")].iter().map(|(n,x,f)|format!("{n}\t{}\t{f}\n",hex(x.as_ref()))).collect::<String>()).unwrap();
    println!("GHOST V58A START WRITTEN accounts={} programs=3 wallets={} lamports={}",a.len(),k.wallets.len(),total(&a));
}

#[test]
fn signed_run(){
    println!("V58A signed_run");
    let c=PathBuf::from(std::env::var("GHOST_V58A_OUT").unwrap());let snap=c.join("snapshots");for d in [&snap,&c.join("work")]{fs::create_dir(d).unwrap();}
    let k=cast();let (start,nf_root)=starting_accounts(&c,&k);let e=k.e.clone();let (app,spp,sys,tree,sol,token_pid,auth)=(e.app,e.spp,e.sys,e.tree,e.sol,e.token,k.auth);
    let governance=k.wallets[GOVERNANCE].solana;
    let rent_sysvar=Mollusk::default().sysvars.rent.clone();let rent=move|n:usize|rent_sysvar.minimum_balance(n);let (rent0,nf_rent,ring_rent,market_rent)=(rent(0),rent(11),rent(RingConfig::SIZE),rent(P_LEN));let fee=default_tree_fees().fee_per_tree;
    // ---- the ledger: the pinned validator, started from the accounts this candidate wrote, running the three
    // program files of this candidate ----
    let mut b=Bridge::start(&std::env::var("GHOST_V58A_PYTHON").unwrap(),&c.join("bridge.py"),&std::env::var("GHOST_V58A_RPC").unwrap(),&c.join("evidence/ledger.txt"));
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
    let first_slot=b.slot();println!("GHOST V58A LEDGER READY validator={} first_slot={first_slot} accounts_at_the_start={}",version.split(' ').next().unwrap(),start.len());
    let roles:Vec<(String,Pubkey)>=k.wallets.iter().enumerate().map(|(i,x)|(role_name(i).to_string(),x.solana)).chain([("tree".to_string(),tree),("custody".to_string(),sol),("ring_account".to_string(),e.ring_auth)]).chain(k.markets.iter().enumerate().map(|(i,x)|(format!("market_{}",MARKETS[i].0),x.solana))).collect();
    let tokens:Vec<(String,Pubkey)>=(0..3).flat_map(|i|[(format!("creator_tokens_{}",MARKETS[i].0),k.creator_tokens[i]),(format!("vault_{}",MARKETS[i].0),k.vaults[i])]).collect();
    let mints:Vec<Mint>=std::iter::once(Mint::SOL).chain(k.markets.iter().map(|x|x.mint)).collect();let people=k.wallets.len();let (mint_keys,vaults,creator_tokens)=(k.mint_keys.clone(),k.vaults.clone(),k.creator_tokens.clone());
    // The service reads the ledger from the first slot this run could have sent anything in. Its node is the
    // validator, behind a relay of this file.
    let validator:u16=std::env::var("GHOST_V58A_RPC").unwrap().strip_prefix("http://127.0.0.1:").and_then(|p|p.parse().ok()).expect("the validator, on this machine");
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
    let bob_2=w.public("t300_buy_bob_more",T300,BOB,500_000_000,FAR,20*SOL9);let mut sb=spawn_as(&mut w,&c,"b",How{indexer:true,..ASKED});
    let (first,second)=race(&mut w,&mut sa,&mut sb,"tick06","tick06b");
    assert!(second.starts_with("set_aside=")&&second.contains(" delivered=fill-")&&first.starts_with("not_landed=fill-")&&first.ends_with(r#"why=refused_before_it_was_sent:_{"InstructionError":[0,{"Custom":7435}]}"#),"{first} / {second}");assert_eq!(w.orders[bob_2].filled.as_deref(),Some("tick06b.door"));
    assert_eq!(w.never.len(),1,"the first copy's delivery never reached the ledger");
    // The second copy was never given alice's or carol's address: it reads public orders, and those two not at all.
    // It met the order for the dead end as the first copy did, and set it aside too.
    let s=status(&mut w,&mut sb);assert_eq!((value(&s,"orders"),value(&s,"unread"),value(&s,"set_aside")),("2","3","1"));quit(&mut w,sb);
    // The tree is everybody's. While this delivery is in the hands of the service's node, a stranger deposits into
    // the pool itself: his leaf lands first. The service proved against the tree before that leaf, and its delivery
    // lands all the same: the pool knows its earlier roots, and nothing the service proved names a place in the tree.
    let said=tick_with(&mut w,&mut sa,"tick07","land_behind_a_deposit",&mut |w,_|{w.outside("pool_deposit_in_between",4_321);Fate::Land}).unwrap();
    assert!(said.starts_with("delivered=fill-"),"{said}");assert_eq!(w.landed.as_ref().unwrap().order,Some(alice_sell));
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
    // ---- the creator opens t400 herself, with a pool key of her own, and in the old way: a stage, and the door
    // that names it. The program lets her; the service follows the tree through her stage, cannot open that
    // market's state, and leaves it alone: no opening, no quote, no fill, no payment. A payment that is dropped
    // does not end the turn: the service prepares the fill of alice's sale in it. A stranger sees that delivery on
    // its way and delivers it himself, from his own wallet: the program knows no service, and whoever pays may
    // deliver a fill. Alice is paid exactly what the service's delivery pays her; the stranger paid for it. The
    // service's own transaction is lost meanwhile; the service, waiting for it, sees that the market has moved on
    // and stops waiting. When its transaction arrives after all, it fails ----
    w.open_alone(&t,"t400_open_alone",T400);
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
    let alone=How{every:400,step:STEP,digits:DIGITS,indexer:true,now:false};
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
    quit(&mut w,sa);
    // ---- a record that is not this ledger's, and a secret that is none ----
    wrong_record(&mut w,&c,"x","a");
    open_master(&mut w,&c);
    // ---- a copy that begins with the tree as the ledger holds it ----
    // A ledger with a history cannot be read from its first slot. This copy has no record, and is told to begin
    // with the pool's tree as it stands now: how many leaves it has, its root, and what the pool itself keeps to go
    // on from. Nothing from before concerns it: it knows no market of this run and no order. A stranger deposits
    // into the pool once more, and the copy follows the tree from where it began. Stopped and started again, it
    // finds its record; the first time it looks at the ledger, the tree it holds is held against the ledger's, leaf
    // count and root: it is the same tree, or the copy would stop.
    let from_now=How{now:true,..ASKED};
    let mut sc=spawn_as(&mut w,&c,"c",from_now);
    let s=status(&mut w,&mut sc);assert_eq!((value(&s,"read"),value(&s,"leaves").parse::<u64>().unwrap(),value(&s,"markets"),value(&s,"orders")),("0",w.tree.leaves,"0","0"));
    assert_eq!(market(&mut w,&mut sc,T300),"NO-MARKET no_such_market");assert_eq!(quote(&mut w,&mut sc,T300,SIDE_BUY,SOL9),"NO-QUOTE not_open");assert_eq!(claim(&mut w,&mut sc,T300,"platform"),"NO-SUCH-MARKET");
    w.outside("pool_deposit_after_all",9_999);
    let s=status(&mut w,&mut sc);assert_eq!((value(&s,"read"),value(&s,"leaves").parse::<u64>().unwrap()),("1",w.tree.leaves));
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
    let last_slot=w.sent.last().unwrap().1;let (slots,ms)=(w.now()-first_slot,w.began.elapsed().as_millis());writeln!(w.t.timing,"run\tall\t{slots}\t{ms}\t{}",w.ledger_ms).unwrap();println!("GHOST V58A WAITING for the ledger to make slot {last_slot} final");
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
    let mut scan_rows=String::new();let (mut found_notes,mut found_unspent)=(0,0);
    for i in 0..w.w.len(){
        let who=role_name(i);let own=w.w[i].address.viewing_pubkey;
        let tried:Vec<ShieldedTransaction>=ring_read.iter().cloned().map(|mut t|{for s in &mut t.output_slots{if s.payload.len()>=BODY_KEY.end&&s.payload[0]==1{s.payload[BODY_KEY].copy_from_slice(own.as_bytes());}}t}).collect();
        // (Left as the ring wrote them, the pool's SDK finds no note in them for anybody: no output carries a key of hers.)
        assert!(decrypt(&w.w[i].keys,&ring_read,&registry).is_ok_and(|x|x.utxos.is_empty()),"{who}: the pool's SDK passes over the outputs of this ring as they stand");
        let seen=decrypt(&w.w[i].keys,&tried,&registry).unwrap_or_else(|e|panic!("{who}: the pool's SDK cannot read the run: {e:?}"));
        assert!(seen.unknown_asset_ids.is_empty()&&seen.unknown_mints.is_empty(),"{who}: a note names a number the pool's registry does not hold: {:?}",seen.unknown_asset_ids);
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
    println!("GHOST V58A EVERY WALLET READ THE RING WITH THE SDK OF THE POOL AND THE REGISTRY OF THE LEDGER, ITS OWN VIEWING KEY TRIED ON EVERY OUTPUT transactions={} wallets={} notes={found_notes} unspent={found_unspent} numbers={},{},{}",ring_read.len(),w.w.len(),NUMBERS[T300],NUMBERS[T200],NUMBERS[T400]);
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
    println!("GHOST V58A THE SERVICE PAID BACK BY ITSELF THE ORDERS WHOSE LAST SLOT HAD PASSED, AND KEPT BACK THE ONE NOBODY CAN BE PAID FOR paid_back_by_the_service={} of_them_made_of_shielded_notes={} kept_back={} lives_that_found_that_out={} paid_back_by_their_makers={} refunds_of_makers_that_came_second={}",
        by_service.len(),by_service.iter().filter(|o|o.way=="hidden").count(),kept_orders.len(),kept_said.len(),back-by_service.len(),w.t.script.lines().filter(|l|l.split('\t').nth(2)==Some("second")).count());
    println!("GHOST V58A THE SUITE RAN markets=3 run_by_the_service=2 run_by_their_creator=1 service_starts={} turns={} turns_nobody_asked_for={} deliveries_nobody_asked_for={} orders={} filled={filled} paid_back={back} doors_with_their_payload={} refund_doors_with_their_payload={} doors_with_a_stage={} refund_doors_with_a_stage={} deposits={} deposits_at_the_pool_itself={} pool_proofs_of_the_clients={} failed_on_the_ledger={refused} refused_before_it_was_sent={} leaves={} history={} instructions={} transactions={} final={} largest_transaction={largest} first_slot={first_slot} last_slot={last_slot}",
        w.counts["service_starts"],w.counts["ticks"],w.counts["own_turns"],w.counts["by_itself"],w.orders.len(),kind(24),kind(25),kind(8),kind(9),w.counts["deposits"],w.counts["deposits_outside"],w.counts["pool_proofs_of_clients"],w.never.len(),w.tree.leaves,w.history,w.log.len(),w.sent.len(),finals.len());
    println!("GHOST V58A the run took {seconds} s on the ledger's clock of {} slots, {} ms of them waiting for the ledger to confirm a transaction",last_slot-first_slot,w.ledger_ms);
}
V58A_HOST_RUST
cat > "$C/bridge.py" <<'V58A_BRIDGE_PY'
"""V58A: the bridge between the harness and the local validator. LOCAL TEST ONLY.

The harness speaks in lines of hex; a validator speaks JSON-RPC with base58 and base64. This program translates,
and does nothing else: it holds no key, builds no transaction, signs nothing and decides nothing. It talks to one
loopback address only. The transactions it passes on are of version 1: one byte 0x81, the message, and the
signatures after it. The service does not talk through this program any more: it asks the validator itself.

  bridge.py genesis <accounts.tsv> <folder>        writes the starting accounts as the validator reads them
  bridge.py ready <http://127.0.0.1:port> <pid>    waits until the validator answers, and says what it is
  bridge.py serve <http://127.0.0.1:port> <file>   answers the commands below, one a line, until QUIT

  SLOT                        the newest confirmed slot
  ACCOUNTS <key> ...          one line an account: NONE, or <owner> <lamports> <data|->
  RENT <size> ...             the lamports that exempt an account of each size from rent
  BLOCKHASH                   a recent blockhash
  HEIGHT                      the last block height a transaction signed now is good for
  SEND <transaction>          hands a signed transaction to the validator as it is, without a trial run first:
                              OK and the last block height the transaction is good for, or !<why not>
  WAIT <signature> <height>   LANDED <slot> <fee> <units> <OK | the error>, or EXPIRED once the height has passed
  FEED <from> <to>            every instruction of every transaction that succeeded in those slots, in the order
                              of the blocks, the validator's own votes left out: a count, then
                              <slot> <program> <data|-> <key>:<signer><writable>,... a line, and after it, for
                              each instruction that one invoked, in the order they ran,
                              + <how deep> <program> <data|-> <key>,...|-
  FINAL <slot> <signature> .. waits until the slot is final, then says of each signature what the final ledger
                              holds: <slot> OK, <slot> ERR or NONE
  VERSION                     the validator's version and the hash of its genesis

What the validator said to SEND, WAIT, FEED, FINAL and VERSION is also written to <file>, as this program heard
it: a record of the ledger that neither the harness nor the service wrote.
"""
import base64, json, os, sys, time, urllib.request
from pathlib import Path

ALPHABET = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz'
def b58(b):
    n = int.from_bytes(b, 'big'); out = ''
    while n: n, d = divmod(n, 58); out = ALPHABET[d] + out
    return '1' * (len(b) - len(b.lstrip(b'\x00'))) + out
def unb58(s, size=None):
    n = 0
    for ch in s: n = n * 58 + ALPHABET.index(ch)
    out = b'\x00' * (len(s) - len(s.lstrip('1'))) + n.to_bytes((n.bit_length() + 7) // 8, 'big')
    assert size is None or len(out) == size, f'{s}: {len(out)} bytes, not {size}'
    return out
VOTE = 'Vote111111111111111111111111111111111111111'
VALIDATOR = '4.3.2'

def genesis(table, folder):
    """Each starting account as a file the validator's --account-dir reads."""
    folder = Path(folder); folder.mkdir(parents=True); n = 0
    for line in Path(table).read_text().splitlines():
        key, owner, lamports, data = line.split('\t'); data = b'' if data == '-' else bytes.fromhex(data); address = b58(bytes.fromhex(key))
        account = {'lamports': int(lamports), 'data': [base64.b64encode(data).decode(), 'base64'], 'owner': b58(bytes.fromhex(owner)), 'executable': False, 'rentEpoch': 18446744073709551615}
        (folder / f'{address}.json').write_text(json.dumps({'pubkey': address, 'account': account}, indent=1, sort_keys=True) + '\n'); n += 1
    print(f'GHOST V58A START ACCOUNT FILES WRITTEN count={n}')

class RpcError(Exception):
    def __init__(self, method, error): super().__init__(f'{method}: {json.dumps(error)[:400]}'); self.code = error.get('code')
class Rpc:
    def __init__(self, url):
        assert url.startswith('http://127.0.0.1:'), 'loopback only'
        self.url = url; self.n = 0; self.opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
    def call(self, method, params=None, timeout=60):
        self.n += 1; body = json.dumps({'jsonrpc': '2.0', 'id': self.n, 'method': method, 'params': params or []}).encode()
        with self.opener.open(urllib.request.Request(self.url, data=body, headers={'Content-Type': 'application/json'}), timeout=timeout) as r: reply = json.loads(r.read())
        if reply.get('error') is not None: raise RpcError(method, reply['error'])
        return reply['result']

def ready(url, pid):
    """Waits for the validator this gate started, by its process id, and says what answers: it must be the pinned one."""
    rpc = Rpc(url); pid = int(pid); deadline = time.time() + 180; last = None
    while True:
        try: os.kill(pid, 0)
        except OSError: raise SystemExit('The local validator process exited during startup; see evidence/validator.stdout.txt and ledger/validator.log')
        try:
            if rpc.call('getHealth', timeout=5) == 'ok' and rpc.call('getSlot', [{'commitment': 'confirmed'}], timeout=5) >= 2: break
        except Exception as error: last = error
        if time.time() > deadline: raise SystemExit(f'The local validator did not become healthy in 180 seconds: {last}')
        time.sleep(0.5)
    core = rpc.call('getVersion').get('solana-core')
    if core != VALIDATOR: raise SystemExit(f'The ledger reports validator version {core}; this gate runs only on the pinned Agave {VALIDATOR} validator.')
    print(f"GHOST V58A VALIDATOR READY version={core} genesis={unb58(rpc.call('getGenesisHash'), 32).hex()} slot={rpc.call('getSlot', [{'commitment': 'confirmed'}])}")

def account_line(a):
    if a is None: return 'NONE'
    data = base64.b64decode(a['data'][0]); return f"{unb58(a['owner'], 32).hex()} {a['lamports']} {data.hex() or '-'}"
def error_text(err):
    """What the ledger says of a transaction that failed, without a space in it."""
    return json.dumps(err, separators=(',', ':'), sort_keys=True).replace(' ', '_')
def feed(rpc, first, last):
    """The ledger's own record of slots first..last: what succeeded, in the order of the blocks."""
    lines = []
    for slot in range(first, last + 1):
        for attempt in range(600):
            try:
                block = rpc.call('getBlock', [slot, {'encoding': 'json', 'transactionDetails': 'full', 'rewards': False, 'commitment': 'confirmed', 'maxSupportedTransactionVersion': 1}])
                if block is not None: break
                # No block and no reason: the validator cannot read this block back (the first after a snapshot is one).
                assert attempt < 100, f'the validator does not hand out the block of slot {slot}'
            except RpcError as e:
                if e.code in (-32007, -32009): block = {}; break                  # a slot that was skipped holds nothing
                if e.code not in (-32004, -32014) or attempt == 599: raise        # not there yet: the block is still being stored
            time.sleep(0.1)
        for t in block.get('transactions', []):
            if t['meta']['err'] is not None: continue
            m = t['transaction']['message']; keys = m['accountKeys']; h = m['header']; n = len(keys)
            # The validator's own votes are of the old format. Everything else in these blocks is of version 1,
            # which knows no lookup table: every address a transaction names is in its message.
            if t.get('version') == 'legacy' and all(keys[ix['programIdIndex']] == VOTE for ix in m['instructions']): continue
            assert t.get('version') == 1 and not m.get('addressTableLookups'), f"slot {slot}: a transaction that is neither a vote nor of version 1"
            signers = h['numRequiredSignatures']; writable = lambda j: j < signers - h['numReadonlySignedAccounts'] or signers <= j < n - h['numReadonlyUnsignedAccounts']
            invoked = {g['index']: g['instructions'] for g in t['meta'].get('innerInstructions') or []}
            for at, ix in enumerate(m['instructions']):
                program = keys[ix['programIdIndex']]
                metas = ','.join(f"{unb58(keys[j], 32).hex()}:{int(j < signers)}{int(writable(j))}" for j in ix['accounts'])
                lines.append(f"{slot} {unb58(program, 32).hex()} {unb58(ix['data']).hex() or '-'} {metas}")
                # What that instruction invoked, in the order it ran, each with how deep: the validator's own record.
                for inner in invoked.get(at, []):
                    names = ','.join(unb58(keys[j], 32).hex() for j in inner['accounts'])
                    lines.append(f"+ {inner['stackHeight']} {unb58(keys[inner['programIdIndex']], 32).hex()} {unb58(inner['data']).hex() or '-'} {names or '-'}")
    return lines
def serve(url, transcript):
    rpc = Rpc(url); out = sys.stdout; heard = open(transcript, 'x'); confirmed = {'commitment': 'confirmed'}
    def say(text, keep=False):
        out.write(text + '\n'); out.flush()
        if keep: heard.write(text + '\n'); heard.flush()
    def note(text): heard.write(text + '\n'); heard.flush()
    for line in sys.stdin:
        p = line.split(); cmd = p[0] if p else ''
        if cmd == 'QUIT': say('BYE'); heard.close(); return
        elif cmd == 'SLOT': say(str(rpc.call('getSlot', [confirmed])))
        elif cmd == 'ACCOUNTS':
            for i in range(1, len(p), 50):
                for a in rpc.call('getMultipleAccounts', [[b58(bytes.fromhex(k)) for k in p[i:i + 50]], {'encoding': 'base64', **confirmed}])['value']: say(account_line(a))
        elif cmd == 'RENT': say(' '.join(str(rpc.call('getMinimumBalanceForRentExemption', [int(n)])) for n in p[1:]))
        elif cmd == 'BLOCKHASH': say(unb58(rpc.call('getLatestBlockhash', [confirmed])['value']['blockhash'], 32).hex())
        elif cmd == 'HEIGHT': say(str(rpc.call('getLatestBlockhash', [confirmed])['value']['lastValidBlockHeight']))
        elif cmd == 'SEND':
            raw = bytes.fromhex(p[1]); signature = raw[-64:]
            try:
                height = rpc.call('getLatestBlockhash', [confirmed])['value']['lastValidBlockHeight']
                sent = rpc.call('sendTransaction', [base64.b64encode(raw).decode(), {'encoding': 'base64', 'skipPreflight': True, 'maxRetries': 3}])
                assert sent == b58(signature), 'the validator names another signature than the transaction carries'
                note(f'SEND {signature.hex()} {len(raw)}'); say(f'OK {height}')
            except (RpcError, AssertionError) as e: note(f'SEND {signature.hex()} {len(raw)} REFUSED'); say('!' + ' '.join(str(e).split()))
        elif cmd == 'WAIT':
            signature = bytes.fromhex(p[1]); name = b58(signature); height = int(p[2]); deadline = time.time() + 300
            while True:
                status = rpc.call('getSignatureStatuses', [[name], {'searchTransactionHistory': True}])['value'][0]
                if status is not None and status.get('confirmationStatus') in ('confirmed', 'finalized'):
                    tx = None
                    while tx is None or tx.get('meta') is None:
                        tx = rpc.call('getTransaction', [name, {'encoding': 'json', 'maxSupportedTransactionVersion': 1, **confirmed}])
                        if tx is None or tx.get('meta') is None: time.sleep(0.1)
                    meta = tx['meta']; assert tx['slot'] == status['slot'] and (meta['err'] is None) == (status['err'] is None), 'the validator says two things of one transaction'
                    answer = f"LANDED {tx['slot']} {meta['fee']} {meta.get('computeUnitsConsumed', 0)} {'OK' if meta['err'] is None else error_text(meta['err'])}"
                    note(f'WAIT {signature.hex()} {answer}'); say(answer); break
                if rpc.call('getBlockHeight', [confirmed]) > height + 5 or time.time() > deadline: note(f'WAIT {signature.hex()} EXPIRED'); say('EXPIRED'); break
                time.sleep(0.1)
        elif cmd == 'FEED':
            lines = feed(rpc, int(p[1]), int(p[2])); note(f'FEED {p[1]} {p[2]}'); say(str(len(lines)), True)
            for l in lines: say(l, True)
        elif cmd == 'FINAL':
            while rpc.call('getSlot', [{'commitment': 'finalized'}]) < int(p[1]): time.sleep(0.2)
            note(f'FINAL {p[1]} {len(p) - 2}')
            for i in range(2, len(p), 200):
                names = [b58(bytes.fromhex(s)) for s in p[i:i + 200]]
                for s, status in zip(p[i:i + 200], rpc.call('getSignatureStatuses', [names, {'searchTransactionHistory': True}])['value']):
                    answer = 'NONE' if status is None or status.get('confirmationStatus') != 'finalized' else f"{status['slot']} {'OK' if status['err'] is None else 'ERR'}"
                    note(f'{s} {answer}'); say(answer)
        elif cmd == 'VERSION': say(f"{rpc.call('getVersion')['solana-core']} {unb58(rpc.call('getGenesisHash'), 32).hex()}", True)
        else: say('!not a command')

if __name__ == '__main__':
    if len(sys.argv) == 4 and sys.argv[1] == 'genesis': genesis(sys.argv[2], sys.argv[3])
    elif len(sys.argv) == 4 and sys.argv[1] == 'ready': ready(sys.argv[2], sys.argv[3])
    elif len(sys.argv) == 4 and sys.argv[1] == 'serve': serve(sys.argv[2], sys.argv[3])
    else: sys.exit('usage: bridge.py genesis <accounts.tsv> <folder> | ready <http://127.0.0.1:port> <pid> | serve <http://127.0.0.1:port> <transcript>')
V58A_BRIDGE_PY
cat > "$C/check.py" <<'V58A_CHECK_PY'
"""V58A separate check of what the run left. Shares no code with the Rust harness, the service, its client for a
node, its front door, the bridge, the relations or the program.

It is the check of V57A, for a run in which the service pays back, by itself, an order whose last slot has
passed. It states that part of the service's policy as it states the rest; it says for every turn whether the
service must pay an order back, which one, and which order it must keep back because no refund can be built for
it; it reads the refund door the service's wallet signed from its bytes as it reads a maker's, holds the note
that was paid back against the order, and takes the fee and the tree fee from the service's wallet; and it holds
the refund a maker sent after the service's against the pool's refusal: nothing is paid twice.
As V57A's did, it checks a run in which a note names its token by the number the pool gave it. It derives
the addresses of the pool's registry itself and holds the registry the ledger starts with to the pool's layout,
byte for byte; it says for every life of the service which registry accounts that life must have asked its node
for, and holds what the relay wrote down against that; and it holds what every wallet found at the end, reading
the ring with the pool's SDK, against the notes it computed itself, each under the pool's number.
As V54B's did, it checks a run in which the service keeps a record of the ledger, can begin with the tree as
the ledger holds it, proves against the tree it read wherever its root stands, takes the word of an indexer only
when it holds, and shows the public a market in steps. It states the service's policy in plain words and numbers
and plays the whole run again from the script: who
did or asked what, and which slot the service's node told it when it was asked. For every question it says what the
service must answer, and for every turn what the service must do. It computes every market's state from the orders
with its own arithmetic, derives every address and every pool key from the master secret with its own SHA-256 and
Poseidon, and recomputes every note of the tree and every nullifier, the note a stranger deposited into the pool
itself, in the default ring, among them. Then it holds the ledger against that, transaction by transaction, from
the bytes: it builds each transaction's message of version 1 again from the instruction it must carry, compares it
with the bytes that were sent, and verifies the signature with its own Ed25519; it takes the fee from the wallet
that paid, also for the transactions that failed; it writes each statement as the program does and holds it against
the statement the circuit tool proved; decrypts each checkpoint; opens what was paid; and rebuilds each market
account that must follow, byte for byte, with the slots the validator's clock showed. It holds the run against the
rules of time: a window is at most 32 slots and ends with its order, an order is paid back only after its last
slot, and a door that comes after its window, or for a state the market has left, fails. It says of each
transaction that failed what it was and why the ledger refused it, and of the one the service's node refused
before sending what it was and that the ledger never saw it.
It reads what the validator recorded of what each instruction invoked, as the bridge heard it, and holds the pool's
own record of every change of the tree against the leaves and the spent notes computed here: the place of the first
leaf, the leaves of a deposit, the place of each spent note in the pool's queue. Bytes that look like such a record
and that the pool did not write under one of its own instructions are no record.
It reads what the service asked its node, as the relay between them wrote it down: six questions and no other, each
transaction handed in once with a trial run and after that as it is, and exactly the transactions of this run.
It reads what was asked at the doors and what was answered, as the test wrote it down: each question is the one the
script's line means, each answer is the script's line as the door words it, and what was asked while a delivery was
on its way was answered before that delivery landed. It reads the journal of every life of the service and accounts
for every line: a life that works when it is asked wrote what the script says; a life that works by itself wrote
turns nobody asked for, and each of those is held against the policy at the slot it names.
It reads the record each copy of the service kept of the ledger, from its first byte, and holds every line against
the validator's blocks; it holds what each life says of its record against the record and against the blocks that
life asked its node for; it holds every time the tree account was shown to the service against the script, and
what the indexer of the run was asked against the notes each delivery spends; and it computes every view of a
market, and every quote, from the slot the service's journal names.
It holds the program's source to the digest of the source V52A built, the service and the common code against
those of V57A by the changes written out below -- the common code has none -- and its client for a node, its front
door and the lines that put its binary together against V57A's, unchanged.
It reads what the bridge heard from the validator -- every transaction's slot, fee and outcome, the blocks, and
what the final ledger holds -- and holds it against the run's own tables; and it ties the ledger to this
candidate: the genesis file whose hash the validator reported holds the three program files and the starting
accounts. It searches everything the run published, the transactions that failed among it, for whoever it names
and for every number it must hide.
It verifies no proof: the circuit tool and the programs did, and their verdicts are read from the evidence. It
does not open the encrypted bodies of the notes: the run did, with the SDK, and what it found is recomputed here.
"""
import hashlib, json, math, re, struct, sys
from pathlib import Path

c = Path(sys.argv[1]); e = c / 'evidence'; fx = c / 'fixtures'; sn = c / 'snapshots'; wk = c / 'work'; gn = c / 'genesis'; ld = c / 'ledger'
sha = lambda b: hashlib.sha256(b).digest()

# ----- the run, as this checker states it -----
RING_ID = bytes([84]) * 32; MARKET_SEED = b'ghost-v49-market'; STAGE_SEED = b'ghost-v49-stage'; SYSTEM = bytes(32); SOL = bytes(32); EXPIRY = 1_900_000_000
MARKETS = [('t300', 300, 71, 'Ghost Three', 'GHTHREE', 'https://example.invalid/ghost-three.json'), ('t200', 200, 72, 'Ghost Two', 'GHTWO', 'https://example.invalid/ghost-two.json'),
           ('t400', 400, 73, 'Ghost Four', 'GH400', '')]   # label, fee tier, the byte of its synthetic mint, name, symbol, metadata link
LABELS = [m[0] for m in MARKETS]; BPS = {m[0]: m[1] for m in MARKETS}; MINT = {m[0]: bytes([m[2]]) * 32 for m in MARKETS}
PEOPLE = ['creator', 'platform', 'alice', 'bob', 'carol', 'relayer', 'funder', 'governance', 'stranger']; ROLES = PEOPLE + ['service']
SOL9 = 10**9
LEAST_FEE = 30_000      # the least fee the service of this run works for, in lamports
FAR = 1_000_000         # the last slot of an order that is good for as long as the run lasts
SIGNATURE_FEE = 5000    # what the ledger takes for the one signature of a transaction, in lamports
UNIT_PRICE = 1000       # what every transaction of this run offers for a compute unit, in millionths of a lamport
LOADED = 64 * 1024 * 1024   # the account data a transaction may load, as every transaction of this run says: the runtime's ceiling
LARGEST = 2048          # the largest payload a door takes, in a stage or with itself: a proof and a pool transaction
SPENT = 7043            # what the pool says of a transaction that spends a note that is spent: its nullifier is recorded
# The doors of the program, by their first byte: a door whose payload is in a stage, and the same door with sixteen
# added, which carries its payload.
MARKET_DOOR, REFUND_DOOR, WITH_PAYLOAD = 8, 9, 16
# The compute units a transaction asks for, by the one instruction it carries: an instruction of the GHOST program
# by its first byte; a deposit sent to the pool itself; anything else.
UNITS = {8: 500_000, 24: 500_000, 9: 350_000, 25: 350_000, 3: 280_000, 2: 200_000}; UNITS_AT_THE_POOL = {15: 200_000}; UNITS_OTHERWISE = 60_000
# What failed on the ledger, and why, in the order of the ledger: four things a stranger tried with the opening
# the creator was given (his wallet in the place of hers, the payload cut off after its proof, a payload one byte
# longer than the largest, one account fewer than a door has); a refund before the last slot of its order; three
# things the stranger tried with a refund (cut off, too long, one account too few); that refund sent a second time,
# which the pool refused because the order note was spent; the refund the stranger sent for his small order
# after the service had paid it back, which the pool refused for the same reason; the delivery that was lost and
# turned up after its window, when the service had delivered again; an opening delivered too late; the service's
# delivery of a fill that a stranger had delivered before it; and the refund alice sent for her short order after
# the service had paid it back.
FAILED = {'t300_open_taken.door': 'Err(Custom(7433))', 't300_open_cut.door': 'Err(Custom(7430))', 't300_open_padded.door': 'Err(Custom(7430))', 't300_open_six_accounts.door': 'Err(Custom(7430))', 't300_sell_alice_back.door': 'Err(Custom(7442))',
          't300_refund_carol_cut.door': 'Err(Custom(7440))', 't300_refund_carol_padded.door': 'Err(Custom(7440))', 't300_refund_carol_five_accounts.door': 'Err(Custom(7440))',
          't300_refund_carol_again.door': 'Err(Custom(7043))', 't300_refund_dust.door': 'Err(Custom(7043))', 'tick15.door': 'Err(Custom(7434))', 't200_open_late.door': 'Err(Custom(7434))', 'tick20.door': 'Err(Custom(7435))',
          't300_refund_alice.door': 'Err(Custom(7043))'}
# What the service's node refused when it ran it before taking it, and why: the delivery of the copy of the service
# that lost the race. It is on no ledger and cost nothing.
UNSENT = {'tick06.door': 'Err(Custom(7435))'}
# What every turn of the service came to, as the story of this run has it. The checker computes each of them from
# the policy below; this table says that the run is the run it claims to be.
STORY = {'tick01': 'fills t300_buy_bob', 'tick02': 'idle', 'tick03': 'fills t300_buy_alice', 'tick04': 'idle', 'tick05': 'idle', 'tick06b': 'fills t300_buy_bob_more',
         'tick06': 'fills t300_buy_bob_more, raced', 'tick07': 'fills t300_sell_alice, behind a deposit', 'tick08': 'idle', 'tick09': 'pays creator of t300', 'tick10': 'pays platform of t300, lost once', 'tick11': 'idle',
         'tick12': 'fills t300_buy_bob_to_graduation, stopped before', 'tick13': 'fills t300_buy_bob_to_graduation', 'tick14': 'pays back t300_dust_of_a_stranger', 'tick15': 'fills t300_pool_buy_alice, lost', 'tick16': 'fills t300_pool_buy_alice',
         'tick17': 'fills t200_buy_bob', 'tick18': 'idle', 'tick19': 'fills t300_pool_sell_bob, late', 'tick20': 'fills t300_pool_sell_alice, lost and taken', 'tick21': 'pays back t300_buy_alice_late', 'tick22': 'fills t300_pool_buy_carol, stopped after', 'tick23': 'idle', 'tick24': 'idle', 'tick25': 'idle',
         'free00': 'idle, by itself', 'free01': 'fills t200_buy_bob_alone, late, by itself', 'free02': 'pays creator of t200, late, by itself', 'free03': 'fills t200_buy_bob_past, past a deposit, by itself', 'free04': 'fills t200_buy_bob_cut, stopped on its way, by itself', 'free05': 'idle, by itself'}
# What became of every order.
FATE = {'t300_buy_bob': 'filled tick01', 't300_buy_alice': 'filled tick03', 't300_buy_carol': 'paid back t300_refund_carol', 't300_dust_of_a_stranger': 'paid back tick14', 't300_sell_alice': 'filled tick07',
        't300_buy_bob_more': 'filled tick06b', 't300_buy_bob_to_graduation': 'filled tick13', 't200_buy_bob': 'filled tick17', 't300_pool_buy_alice': 'filled tick16', 't300_pool_sell_bob': 'filled tick19',
        't300_pool_sell_alice': 'filled tick20_by_a_stranger', 't400_buy_bob': 'paid back t400_refund_bob', 't300_buy_alice_late': 'paid back tick21', 't300_buy_bob_low': 'paid back t300_refund_bob', 't300_pool_buy_carol': 'filled tick22', 't300_order_for_a_dead_end': 'left', 't300_short_order_for_a_dead_end': 'left', 't200_buy_bob_alone': 'filled free01', 't200_buy_bob_past': 'filled free03', 't200_buy_bob_cut': 'filled free04'}

def table(name, width, where=None):
    text = ((where or sn) / name).read_text(); rows = [line.split('\t') for line in text.splitlines()]
    assert rows and all(len(r) == width for r in rows), f'{name}: rows of {width} fields'
    return rows
f32 = lambda x: x.to_bytes(32, 'big'); num = lambda b: int.from_bytes(b, 'little'); le32 = lambda v: v.to_bytes(32, 'little')
def prf_bytes(label, n): return b'\x00' + sha(b'GHOST V50A fixture' + label.encode() + n.to_bytes(8, 'little'))[1:]
def prf(label, n): return int.from_bytes(prf_bytes(label, n), 'big')
def prf64(label, n): return int.from_bytes(prf_bytes(label, n)[24:], 'big')
def tagged(label, *parts):
    """31 bytes of SHA-256 over a label and its parts, as a number: what the service derives its secrets with."""
    return int.from_bytes(b'\x00' + sha(b'GHOST V50A' + label.encode() + b''.join(parts))[1:], 'big')
def fields(text): return dict(p.split('=', 1) for p in text.split(' ') if p)

# ----- the launch profile and the rules of an order, as plain numbers -----
SUPPLY = 1_000_000_000 * 10**6            # a thousand million tokens of six decimals
START, END = 30 * 10**9, 420 * 10**9      # the valuation the curve starts at and the one it ends at, in lamports
TIERS = (200, 300, 400)                   # the fee, in basis points
CREATOR_PERCENT = 30                      # of every fee; the rest is the platform's
GRADUATION = 88_576_623_265               # the quote reserve at which the curve is complete
DUST = 1                                  # the lamport that keeps the quote reserve note alive
PRICE_UNIT = 10**6 * 10**6                # an order's limit is in lamports for a million tokens
STEEPNESS = END // START - 1
assert (SUPPLY, STEEPNESS) == (10**15, 13), 'the launch profile'
CURVE, POOL = 0, 1
OPEN, BUY, SELL, CLAIM_PLATFORM, CLAIM_CREATOR = range(5)
SIDE_BUY, SIDE_SELL = 1, 2
# The curve is the constant product of STEEPNESS * base + SUPPLY and STEEPNESS * quote + END. Its price values the
# supply at START while nothing is raised, exactly; and GRADUATION is the last whole lamport at which it does not
# value the supply above END.
assert END == START * (STEEPNESS + 1) and END * SUPPLY == START * (STEEPNESS * SUPPLY + SUPPLY), 'the starting valuation'
assert (STEEPNESS * GRADUATION + END) ** 2 <= (STEEPNESS + 1) * END ** 2 < (STEEPNESS * (GRADUATION + 1) + END) ** 2, 'the graduation amount of the profile'

class Refused(Exception): pass
def need(ok, why):
    if not ok: raise Refused(why)
fee_of = lambda v, bps: -(-v * bps // 10000)   # rounded up to the lamport
def sides(s):
    """The two sides of the product the price of a state is taken from, and the factor a reserve counts with."""
    k = STEEPNESS if s['phase'] == CURVE else 1; own = int(s['phase'] == CURVE); return k * s['base'] + own * SUPPLY, k * s['quote'] + own * END, k
def split(s, fee):
    part = fee * CREATOR_PERCENT // 100; left = fee * CREATOR_PERCENT - 100 * part; assert left % 10 == 0, 'the share of the creator is a number of tenths'   # the relation states the share as 3 / 10
    return dict(s, platform=s['platform'] + fee - part, creator=s['creator'] + part), part, left // 10
def payment_for(net, bps):
    """The least payment whose amount after the fee is exactly `net`."""
    guess = -(-net * 10000 // (10000 - bps)); found = [p for p in range(guess - 3, guess + 4) if p - fee_of(p, bps) == net]
    assert found and found[0] - 1 - fee_of(found[0] - 1, bps) < net, 'no least payment nets exactly that'; return found[0]
def buy(s, bps, held, limit=2**64 - 1, last_slot=2**64 - 1, lands=0):
    """The fill of a buy order that holds `held` lamports: the fee comes out of what is used, the price is rounded
    down, and on the curve no more is used than completes it."""
    need(s['phase'] in (CURVE, POOL) and bps in TIERS and held >= 1, 'request'); need(0 <= limit < 2**64 and 0 <= last_slot < 2**64, 'an order whose limit or last slot is no 64-bit number')
    need(lands <= last_slot, 'the order has lapsed')
    x, y, k = sides(s); used = held
    if s['phase'] == CURVE and held - fee_of(held, bps) >= GRADUATION - s['quote']: used = payment_for(GRADUATION - s['quote'], bps)
    fee = fee_of(used, bps); net = used - fee; need(net >= 1, 'the fee is all of the payment'); need(y + k * net < 2**64, 'a divisor of more than 64 bits')
    out, rem = divmod(x * net, y + k * net); need(out >= 1, 'buys nothing'); need(out < s['base'], 'the whole base reserve')
    need(used * PRICE_UNIT <= limit * out, 'above the limit of the order')
    n, part, left = split(dict(s, base=s['base'] - out, quote=s['quote'] + net), fee)
    need(n['quote'] + n['platform'] + n['creator'] + DUST < 2**64, 'more than a note can hold')
    if s['phase'] == CURVE:
        need(n['quote'] <= GRADUATION, 'past the graduation amount')
        if n['quote'] == GRADUATION: n['phase'] = POOL
    return n, dict(out=out, fee=fee, gross=out, part=part, aux=[rem, fee * 10000 - used * bps, left], change=held - used)
def sell(s, bps, units, limit=0, last_slot=2**64 - 1, lands=0):
    """The fill of a sell order that holds `units` base units: the price is rounded down, the fee comes out of what
    is paid. A sale is always filled whole."""
    need(s['phase'] in (CURVE, POOL) and bps in TIERS and units >= 1, 'request'); need(0 <= limit < 2**64 and 0 <= last_slot < 2**64, 'an order whose limit or last slot is no 64-bit number')
    need(lands <= last_slot, 'the order has lapsed')
    x, y, k = sides(s); need(x + k * units < 2**64, 'a divisor of more than 64 bits')
    gross, rem = divmod(y * units, x + k * units); need(gross >= 1, 'worth nothing'); need(gross <= s['quote'], 'more than the quote reserve')
    need(s['phase'] == CURVE or gross < s['quote'], 'the whole quote reserve of a pool')
    fee = fee_of(gross, bps); out = gross - fee; need(out >= 1, 'pays nothing'); need(out * PRICE_UNIT >= limit * units, 'below the limit of the order')
    n, part, left = split(dict(s, base=s['base'] + units, quote=s['quote'] - gross), fee)
    return n, dict(out=out, fee=fee, gross=gross, part=part, aux=[rem, fee * 10000 - gross * bps, left], change=0)
def refuses(attempt, why=None):
    try: attempt()
    except Refused as said: return why is None or str(said) == why
    return False
FRESH = dict(base=SUPPLY, quote=0, platform=0, creator=0, phase=CURVE)
# ----- Poseidon over BN254 (x^5, the parameters of circom), written here -----
R = 21888242871839275222246405745257275088548364400416034343698204186575808495617
PARTIAL_ROUNDS = {2: 56, 3: 57, 4: 56, 5: 60, 6: 60, 7: 63, 8: 64, 9: 63, 10: 60, 11: 66}
_parameters = {}
def parameters(t):
    """Round constants and MDS matrix for width t from the Grain LFSR, as in the reference generator."""
    if t not in _parameters:
        full, partial = 8, PARTIAL_ROUNDS[t]
        bits = [int(ch) for ch in format(1, '02b') + format(0, '04b') + format(254, '012b') + format(t, '012b') + format(full, '010b') + format(partial, '010b') + '1' * 30]
        def step():
            b = bits[62] ^ bits[51] ^ bits[38] ^ bits[23] ^ bits[13] ^ bits[0]; bits.pop(0); bits.append(b); return b
        for _ in range(160): step()
        def bit():
            while step() == 0: step()
            return step()
        number = lambda: int(''.join(str(bit()) for _ in range(254)), 2)
        constants = []
        while len(constants) < (full + partial) * t:
            x = number()
            if x < R: constants.append(x)
        while True:
            xs = [number() % R for _ in range(2 * t)]
            if len(set(xs)) == 2 * t and all((xs[i] + xs[t + j]) % R for i in range(t) for j in range(t)): break
        _parameters[t] = (full, partial, constants, [[pow(xs[i] + xs[t + j], R - 2, R) for j in range(t)] for i in range(t)])
    return _parameters[t]
def poseidon(*inputs):
    t = len(inputs) + 1; full, partial, k, m = parameters(t); assert all(0 <= x < R for x in inputs), 'not a field element'
    s = [0, *inputs]
    for r in range(full + partial):
        s = [(x + k[r * t + i]) % R for i, x in enumerate(s)]
        if r < full // 2 or r >= full // 2 + partial: s = [pow(x, 5, R) for x in s]
        else: s[0] = pow(s[0], 5, R)
        s = [sum(m[i][j] * s[j] for j in range(t)) % R for i in range(t)]
    return s[0]
# Known answers: the circomlib vector for (1, 2), and the shielded pool's zero nullifier public key, Poseidon(0).
assert poseidon(1, 2) == 0x115cc0f5e7d690413df64c6b9662e9cf2a3617f2743245519e19607a4417189a, 'Poseidon self-test'
ZERO_NULLIFIER_PUBKEY = poseidon(0); assert ZERO_NULLIFIER_PUBKEY == 0x2a09a9fd93c590c26b91effbb2499f07e8f7aa12e2b4940a3aed2411cb65e11c, 'zero nullifier public key'
be = lambda b: int.from_bytes(b, 'big')
def hash_bytes(b):
    """The shielded pool's commitment to a byte string: 31-byte big-endian chunks folded with Poseidon."""
    chunks = [be(b[i:i + 31]) for i in range(0, len(b), 31)]; acc = chunks[0]
    for x in chunks[1:]: acc = poseidon(acc, x)
    return acc
# ----- addresses -----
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
ALPHABET = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz'
def b58(s):
    n = 0
    for ch in s: n = n * 58 + ALPHABET.index(ch)
    return n.to_bytes(32, 'big')
def bump_of(seeds, program):
    for bump in range(255, -1, -1):
        if not on_curve(sha(b''.join(seeds) + bytes([bump]) + program + b'ProgramDerivedAddress')): return bump
def public_key(seed):
    """The Ed25519 public key of a 32-byte seed."""
    h = hashlib.sha512(seed).digest(); a = (int.from_bytes(h[:32], 'little') & ((1 << 254) - 8)) | (1 << 254)
    by = 4 * pow(5, P - 2, P) % P; bx2 = (by * by - 1) * pow(D * by * by + 1, P - 2, P) % P; bx = pow(bx2, (P + 3) // 8, P)
    if (bx * bx - bx2) % P: bx = bx * pow(2, (P - 1) // 4, P) % P
    if bx % 2: bx = P - bx
    def add(p1, p2):
        (x1, y1), (x2, y2) = p1, p2; k = D * x1 * x2 * y1 * y2 % P
        return ((x1 * y2 + x2 * y1) * pow(1 + k, P - 2, P) % P, (y1 * y2 + x1 * x2) * pow(1 - k, P - 2, P) % P)
    acc = (0, 1); base = (bx, by)
    while a:
        if a & 1: acc = add(acc, base)
        base = add(base, base); a >>= 1
    return (acc[1] | ((acc[0] & 1) << 255)).to_bytes(32, 'little')
SPP = b58('ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW'); TOKEN = b58('TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA'); ATA = b58('ATokenGPvbdGVxr1b2hvZbsiqW5xWH25efTNsLJA8knL')
ring_account = pda([b'ring_auth'], RING_ID); RING_BUMP = bump_of([b'ring_auth'], RING_ID); tree = pda([b'tree', (0).to_bytes(2, 'little')], SPP); custody = pda([b'sol_interface', b'\x00'], SPP); protocol_config = pda([b'protocol_config'], SPP)
market_address = {m: pda([MARKET_SEED, MINT[m]], RING_ID) for m in LABELS}; market_bump = {m: bump_of([MARKET_SEED, MINT[m]], RING_ID) for m in LABELS}; vault = {m: pda([b'spl_asset_vault', MINT[m]], SPP) for m in LABELS}
rent = lambda size: (128 + size) * 6960          # lamports that exempt an account of `size` bytes from rent
# What the pool keeps of the tokens it registered: a record for each mint, at an address it derives for the mint,
# with the number it gave the mint; and a counter with the number the next token gets. The pool numbers SOL 1 and
# its tokens from 2, in the order it registered them: this ledger starts as a pool does that registered t400,
# t300 and t200. No number is the byte its mint is made of, which was the number of the runs up to V54B.
NUMBER = {'t300': 3, 't200': 4, 't400': 2}; NEXT_NUMBER = 5; SOL_NUMBER = 1
registry = {m: pda([b'spl_asset_registry', MINT[m]], SPP) for m in LABELS}; token_counter = pda([b'spl_asset_counter'], SPP)
assert sorted(NUMBER.values()) == [2, 3, 4] and NEXT_NUMBER == 5 and all(NUMBER[m] != MINT[m][0] for m in LABELS), 'the numbers of a pool that registered three tokens'
RECORD_RENT, RING_RENT, MARKET_RENT, FEE, WALLET = rent(11), rent(69), rent(1008), 5000, 400 * SOL9
info = {r[0]: r[1] for r in table('addresses.tsv', 2)}; assert len(info) == 43, 'addresses.tsv: the addresses and the amounts of the run'
pools = [l.split(' ') for l in (fx / 'pools.txt').read_text().splitlines()]
assert pools == [[m, str(BPS[m]), market_address[m].hex(), MINT[m].hex(), str(market_bump[m])] for m in LABELS], 'pools.txt: each market at the program address of its mint'
# The master secret is a fixture of this candidate. Everything the service holds comes from it.
master = bytes.fromhex((fx / 'master.txt').read_text().strip()); assert master == sha(b'GHOST V50A fixture: the master secret of the test service') and len(master) == 32, 'master.txt: the test master'
roles = {l.split(' ')[0]: l.split(' ') for l in (fx / 'roles.txt').read_text().splitlines()}
assert list(roles) == ROLES and all(len(r) == 6 for r in roles.values()), 'roles.txt: the nine people and the service'
SEEDS = dict(creator=171, platform=172, alice=173, bob=174, carol=180, relayer=176, funder=177, governance=178, stranger=179)
wallets = {}
for r, (_, key, owner, viewing, nk, secret) in roles.items():
    w = dict(key=bytes.fromhex(key), owner=int(owner, 16), viewing=bytes.fromhex(viewing), nk=int(nk, 16), secret=be(bytes.fromhex(secret)))
    assert len(w['key']) == 32 and len(w['viewing']) == 33 and len(secret) == 62 and on_curve(w['key']), f'{r}: a wallet key'
    # A wallet's key is the public key of its seed: a fixed byte for each of the people, and for the service what
    # the master gives.
    assert w['key'] == public_key(sha(b'GHOST V50A service identity' + master) if r == 'service' else bytes([SEEDS[r]]) * 32), f'{r}: the key of its seed'
    # What a note commits to of its owner: the kind of key and the key, with the nullifier public key.
    assert w['nk'] == poseidon(w['secret']) and w['owner'] == poseidon(hash_bytes(b'\x53' + w['key']), w['nk']), f'{r}: nullifier key and owner hash'
    w['view'] = hash_bytes(w['viewing']); w['address'] = poseidon(w['owner'], w['view']); wallets[r] = w
# A market's address owns its notes under the nullifier key nobody holds a secret for; what is sent to it is
# encrypted to the service's viewing key.
for m in LABELS:
    assert not on_curve(market_address[m]), f'{m}: a market address is no key'
    wallets[f'market_{m}'] = dict(key=market_address[m], owner=poseidon(hash_bytes(b'\x53' + market_address[m]), ZERO_NULLIFIER_PUBKEY), viewing=wallets['service']['viewing'], nk=ZERO_NULLIFIER_PUBKEY, secret=0)
# The address one of the stranger's orders pays: his keys, with a viewing key of zeros. Nothing can be encrypted
# to it. It is nobody's wallet; it is here because the service learns it from the ledger.
dead_end = dict(wallets['stranger']); dead_end['viewing'] = dead_end['viewing'][:1] + bytes(32); dead_end['view'] = hash_bytes(dead_end['viewing']); dead_end['address'] = poseidon(dead_end['owner'], dead_end['view'])
key = {r: w['key'] for r, w in wallets.items()}; assert len(set(key.values())) == 13, 'the wallets and the markets are distinct'
creator_tokens = {m: pda([key['creator'], TOKEN, MINT[m]], ATA) for m in LABELS}
want = {'program': RING_ID, 'pool': SPP, 'tree': tree, 'custody': custody, 'protocol_config': protocol_config, 'ring_account': ring_account, 'token_program': TOKEN, 'token_counter': token_counter}
for m in LABELS: want.update({f'market_{m}': market_address[m], f'mint_{m}': MINT[m], f'vault_{m}': vault[m], f'creator_tokens_{m}': creator_tokens[m], f'registry_{m}': registry[m]})
for k, v in want.items(): assert info.get(k) == v.hex(), f'addresses.tsv: {k}'
assert [int(info.get(k, -1)) for k in ('rent_nullifier_record', 'rent_ring_account', 'rent_market', 'rent_empty', 'tree_fee', 'wallet_start', 'ring_bump', 'expiry', 'least_fee', 'unit_price', 'far', 'loaded', 'largest_payload', 'number_t300', 'number_t200', 'number_t400', 'next_number')] == [RECORD_RENT, RING_RENT, MARKET_RENT, rent(0), FEE, WALLET, RING_BUMP, EXPIRY, LEAST_FEE, UNIT_PRICE, FAR, LOADED, LARGEST, NUMBER['t300'], NUMBER['t200'], NUMBER['t400'], NEXT_NUMBER], 'rents, fees, wallets, the least fee, the unit price, the two limits and the pool\'s numbers'
first_slot, last_slot = int(info['first_slot']), int(info['last_slot']); assert 64 < first_slot < last_slot < FAR - 100_000, 'the slots of the run'
# The ring as every note of it carries it: the commitment to the program id. The run says the same.
RING = hash_bytes(RING_ID); assert (fx / 'ring.txt').read_text() == f'{RING_ID.hex()} {RING:064x}\n' and RING != 0, 'ring.txt: the program id and what a note carries of it'

# ----- the program: revision 6, as V52A built it -----
# This gate builds no program. The candidate holds the source V52A wrote and the file V52A built from it, both
# taken from the sealed V52A candidate; the source is held to its digest here, and the ledger to the file below.
def edited(old, edits, what):
    for a, b in edits: assert old.count(a) == 1, f'{what}: {a[:60]!r} is in it {old.count(a)} times'; old = old.replace(a, b)
    return old
source = (c / 'program/src/lib.rs').read_text()
assert hashlib.sha256(source.encode()).hexdigest() == '192370175e80a2632a073bde2922bd41d102e23b657afe2cfd6145cb1aba228e', 'the program source is not the source of revision 6 that V52A built'
def constant(name):
    m = re.search(r'^const ' + name + r':\[u8;32\]=\[([0-9,]+)\];$', source, re.M); assert m, f'the program source does not state {name}'; return bytes(int(v) for v in m.group(1).split(','))
for text in ('const ID:Pubkey=Pubkey::new_from_array([84;32]);', 'const POOL_SEED:&[u8]=b"ghost-v49-market";', 'const ST_SEED:&[u8]=b"ghost-v49-stage";', 'const SUPPLY:u64=1_000_000_000_000_000;', 'const TIERS:[u64;3]=[200,300,400];',
             'compile_error!("TEST ONLY: seeded verifying keys and synthetic keys; never deploy");', 'const PLEN:usize=1008;', 'const ST_CHUNK:usize=900;', f'const ST_MAX:usize={LARGEST};',
             f'        {MARKET_DOOR}|{MARKET_DOOR + WITH_PAYLOAD}=>market_door(pid,accounts,data),', f'        {REFUND_DOOR}|{REFUND_DOOR + WITH_PAYLOAD}=>refund_door(pid,accounts,data),',
             f'    let carried=data[0]=={MARKET_DOOR + WITH_PAYLOAD};', f'    let carried=data[0]=={REFUND_DOOR + WITH_PAYLOAD};', 'const FRESH:usize=32+1+8+8+32+7*32+4*32;'):
    assert source.count(text) == 1, f'the program source does not state {text}'
assert (c / 'verifier/src/lib.rs').read_text().count('pub const PROOF_BYTES: usize = 256;') == 1 and 32 + 1 + 8 + 8 + 32 + 7 * 32 + 4 * 32 == 433, 'a proof is 256 bytes; what is new of a statement is 433'
# A door that carries its payload takes no more and no less of it than a stage holds: more than a proof, at most
# the largest. The source says both bounds in one line for each door, before anything else is read.
assert source.count('if carried{if data.len()<=1+FRESH+PROOF_BYTES||data.len()>1+FRESH+ST_MAX||accounts.len()<7{return Err(err(7430))}}') == 1 and source.count('if carried{if data.len()<=73+PROOF_BYTES||data.len()>73+ST_MAX||accounts.len()<6{return Err(err(7440))}}') == 1, 'the bounds of a payload that comes with its door'
assert constant('RING_FIELD') == le32(RING) and constant('PLATFORM') == le32(wallets['platform']['owner']) and constant('MODULUS') == le32(R), 'the ring, the platform and the field order in the program source'
market_vk = (c / 'verifier/market.verifying_key.solana.bin').read_bytes(); refund_vk = (c / 'verifier/refund.verifying_key.solana.bin').read_bytes()
assert (len(market_vk), len(refund_vk)) == (448 + 34 * 64, 448 + 7 * 64), 'the two verifying keys: 33 and 6 public fields'
# The service's own source: it is a program of its own, and the harness holds none of it.
service_source = (c / 'host/src/service.rs').read_text(); harness_source = (c / 'host/tests/signed_service.rs').read_text(); binary_source = (c / 'host/src/bin/ghost-service.rs').read_text(); core_source = (c / 'host/src/core.rs').read_text()
node_source = (c / 'host/src/node.rs').read_text(); door_source = (c / 'host/src/door.rs').read_text()
assert harness_source.count('include!(') == 1 and 'include!("../src/core.rs");' in harness_source and '#[path' not in harness_source and not re.search(r'^\s*(pub )?mod ', harness_source, re.M), 'the harness includes the common code and nothing of the service'
assert [l for l in binary_source.splitlines() if l and not l.startswith('//')] == ['#![allow(dead_code,unused_imports)]', 'include!("../core.rs");', 'include!("../node.rs");', 'include!("../door.rs");', 'include!("../service.rs");', 'fn main(){serve()}'], 'the service binary: the common code, the client for a node, the front door, the service, and nothing else'
assert 'Mollusk' not in service_source + node_source + door_source and 'mollusk' not in core_source.lower(), 'the service knows no simulated ledger'
# The service is the service of V57A. The candidate holds the service, its client for a node, its front door and
# the common code of the sealed V57A run. What runs here is the client, the door and the common code of V57A,
# unchanged, and the service with the changes written out below and no other. What the service decides about a
# payment of fees and about a fill is the text that passed V50A to V57A: which order it fills, at what price, for
# which window, with which keys, from which record, under which number. What is new is one thing it does when it
# has nothing else to deliver: it pays back an order whose last slot has passed. The refund is the one the common
# code builds for a maker, with no key of anybody; the service proves it and signs its door.
SERVICE_EDITS = [
    ("// V57A: the service. It lets anybody trade on a market of GHOST without holding a key of it. It is the service of\n// V54B, with one thing changed: a note names its token to whoever reads it by a number, and this service now\n// writes and reads the number the pool gave the token, which it takes from the pool's registry on the ledger. Up\n// to V54B it wrote a number of its own, and no wallet of the pool's own making could have read such a note.\n",
     "// V58A: the service. It lets anybody trade on a market of GHOST without holding a key of it. It is the service of\n// V57A, with one thing added: an order whose last slot has passed, and that nobody filled, is paid back by this\n// service, whole, to the address the order names. Up to V57A only whoever knew the order could do that, with two\n// proofs of her own; she still can. The service needs no key of hers for it: the order's note is the market's,\n// the GHOST program signs for the market, and the refund relation lets the note go nowhere but to that address.\n// (Since V57A a note names its token by the number the pool gave it, taken from the pool's registry on the ledger.)\n"),
    ('enum Fault{Refused,Failed(String)}\nstruct Service{master:[u8;32],me:Wallet,platform:ShieldedAddress,xark:PathBuf,circuit:PathBuf,work:PathBuf,least_fee:u64,e:Env,prover:ProverClient,\n',
     'enum Fault{Refused,Failed(String)}\n/// (`refund` is the folder of the refund relation, as `circuit` is that of the market relation; `kept_back` holds\n/// the lapsed orders whose refund the relation refuses: this service does not try them again.)\nstruct Service{master:[u8;32],me:Wallet,platform:ShieldedAddress,xark:PathBuf,circuit:PathBuf,refund:PathBuf,work:PathBuf,least_fee:u64,e:Env,prover:ProverClient,\n'),
    ('    spent:HashSet<[u8;32]>,set_aside:HashSet<[u8;32]>,proofs:u64,at:u64,turned:u64,idle:u64}\nimpl Service{\n    #[allow(clippy::too_many_arguments)]\n    fn new(master:[u8;32],platform:ShieldedAddress,xark:PathBuf,circuit:PathBuf,work:PathBuf,least_fee:u64,step:u64,digits:u32,indexer:Option<SprIndexer>)->Self{\n',
     '    spent:HashSet<[u8;32]>,set_aside:HashSet<[u8;32]>,kept_back:HashSet<[u8;32]>,proofs:u64,at:u64,turned:u64,idle:u64}\nimpl Service{\n    #[allow(clippy::too_many_arguments)]\n    fn new(master:[u8;32],platform:ShieldedAddress,xark:PathBuf,circuit:PathBuf,refund:PathBuf,work:PathBuf,least_fee:u64,step:u64,digits:u32,indexer:Option<SprIndexer>)->Self{\n'),
    ('        let mut s=Service{master,me,platform,xark,circuit,work,least_fee,e:env(),prover:local_prover(),',
     '        let mut s=Service{master,me,platform,xark,circuit,refund,work,least_fee,e:env(),prover:local_prover(),'),
    ('            spent:HashSet::new(),set_aside:HashSet::new(),proofs:0,at:0,turned:0,idle:0};\n',
     '            spent:HashSet::new(),set_aside:HashSet::new(),kept_back:HashSet::new(),proofs:0,at:0,turned:0,idle:0};\n'),
    ('        Ok(vec![market_door_with(&self.e,&market.solana,payer,&fresh_of(&public),&pay,&door_accounts(&self.e,payer,&market.solana,&d))])\n    }\n',
     '        Ok(vec![market_door_with(&self.e,&market.solana,payer,&fresh_of(&public),&pay,&door_accounts(&self.e,payer,&market.solana,&d))])\n    }\n    /// Both proofs of a refund and the one instruction that delivers it: the refund door, with its payload. One\n    /// note of the market goes in, the order\'s; one note comes out, for the address the order names, of the same\n    /// asset and the same amount. The refund relation accepts nothing else, and it accepts it only from the slot\n    /// after the order\'s last. No market account is read or written: a refund is no transition of a market.\n    fn pay_back(&mut self,link:&mut Link,i:usize,payer:&Pubkey,slot:u64,name:&str)->Result<Instruction,Fault>{\n        let (order,spent,market)=(self.book[i].order,self.book[i].note.clone(),self.listings[self.book[i].listing].market.clone());\n        // What the note paid back is blinded with: this service\'s secret, the market, the slot and the order\'s note.\n        // No market version has the number this seed is made with.\n        let seed=service_seed(&self.master,&market.solana.to_bytes(),u64::MAX,slot,&spent.utxo_hash);let (me,leaves)=(&self.me,self.tree.leaves);\n        let r=std::panic::catch_unwind(std::panic::AssertUnwindSafe(||{let r=refund_of(&order,&spent,&market,me,None,order.expiry+1,payer,seed,leaves);refund_accepted(&r.app).then_some(r)})).ok().flatten().ok_or(Fault::Refused)?;\n        let public=refund_statement(&r.app);let json=r.app.to_json().map_err(|e|Fault::Failed(e.to_string()))?;\n        let wire=application_proof(&self.xark,&self.refund,&self.work,name,&json,"ghost-refund-verifier",REFUND_FIELDS).map_err(Fault::Failed)?;\n        if wire[PROOF_BYTES..]!=public[..]{return Err(Fault::Failed(format!("{name}: the circuit tool proved another statement")))}\n        let (_,_,tree_data)=link.account(&self.e.tree).ok_or(Fault::Failed("no tree account".to_string()))?;\n        let history=root_place(&tree_data,&self.e.tree,&self.tree.root()).ok_or(Fault::Failed("the tree read from the ledger is not a tree the ledger keeps a root of".to_string()))?;\n        let inputs=[spent];let absent=self.absent(&inputs,&tree_data)?;let spends=self.spends(&inputs,history,absent).ok_or(Fault::Failed("a note from before this service began: it holds no path for it".to_string()))?;\n        let key=market_key();let d=prove_ring(&self.prover,&r.built.proof_inputs,&spends,None,&Keys(vec![&key]));self.proofs+=1;\n        let pay=payload(&wire[..PROOF_BYTES],&d.serialize().map_err(|e|Fault::Failed(format!("{e:?}")))?);\n        Ok(refund_door_with(&self.e,payer,&market.base,r.not_before,&wire[PROOF_BYTES+5*32..],&pay,&door_accounts(&self.e,payer,&market.solana,&d)))\n    }\n'),
    ('    /// A turn: read the ledger, and deliver at most one transition. A delivery is one transaction: it lands whole\n    /// or not at all, and nothing of it is left on the ledger to clear. The turn is over at once if it delivers\n    /// nothing or the node refuses what it hands in; otherwise its delivery is on its way when this returns.\n',
     '    /// A turn: read the ledger, and deliver at most one thing: a payment that was asked for, a fill, or the refund\n    /// of an order that has lapsed, in that order. A delivery is one transaction: it lands whole or not at all, and\n    /// nothing of it is left on the ledger to clear. The turn is over at once if it delivers nothing or the node\n    /// refuses what it hands in; otherwise its delivery is on its way when this returns.\n'),
    ('        said.push("idle".to_string());Turn::Over(said.join(" "))\n    }\n',
     '        // Then the oldest order whose last slot has passed. Nobody can fill it any more, in any market, whoever runs\n        // the market: it is paid back, whole, to the address it names. Its maker may do the same herself; whoever\n        // comes second finds the note spent. While the refund is on its way the service watches the program\'s own\n        // account, which never changes: a refund does not depend on what a market has become meanwhile.\n        let mut lapsed:Vec<usize>=(0..self.book.len()).filter(|i|self.book[*i].order.expiry<slot&&!self.kept_back.contains(&self.book[*i].note.utxo_hash)).collect();lapsed.sort_by_key(|i|self.book[*i].seq);\n        for i in lapsed{\n            let (leaf,subject)=(self.book[i].note.leaf_index,self.book[i].note.utxo_hash);let name=format!("refund-{leaf}-s{slot}");\n            match self.pay_back(link,i,&me,slot,&name){\n                // A refund the relation refuses is the order\'s own fault, and will not change: it is kept back.\n                Err(Fault::Refused)=>{self.kept_back.insert(subject);said.push(format!("kept_back={leaf}"));continue}\n                Err(Fault::Failed(why))=>{said.push(format!("not_prepared={name} why={}",why.replace(\' \',"_")));return Turn::Over(said.join(" "))}\n                Ok(ix)=>{if let Some(why)=self.doubt.take(){said.push(format!("indexer={why}"));}let program=self.e.app;return self.leave(link,said,name,&ix,&program,slot+32,false)}\n            }\n        }\n        said.push("idle".to_string());Turn::Over(said.join(" "))\n    }\n'),
    ('    if a.len()!=15{eprintln!("usage: ghost-service <master secret file> <platform address> <circuit tool> <market relation folder> <work folder> <least fee in lamports> <node, as http://host:port> <first slot to read, or `now`: begin with the tree as the ledger holds it> <milliseconds between two looks at a delivery and at the door> <door, as address:port> <milliseconds between two looks at the ledger by itself, 0: only when asked> <slots of a step of what the public is shown> <digits what is shown is rounded to, 0: as it is> <indexer of the pool, as http://host:port, or -: none>");std::process::exit(2);}',
     '    if a.len()!=16{eprintln!("usage: ghost-service <master secret file> <platform address> <circuit tool> <market relation folder> <work folder> <least fee in lamports> <node, as http://host:port> <first slot to read, or `now`: begin with the tree as the ledger holds it> <milliseconds between two looks at a delivery and at the door> <door, as address:port> <milliseconds between two looks at the ledger by itself, 0: only when asked> <slots of a step of what the public is shown> <digits what is shown is rounded to, 0: as it is> <indexer of the pool, as http://host:port, or -: none> <refund relation folder>");std::process::exit(2);}'),
    ('PathBuf::from(&a[3]),PathBuf::from(&a[4]),PathBuf::from(&a[5]),a[6].parse().expect("the least fee"),step,digits,indexer);',
     'PathBuf::from(&a[3]),PathBuf::from(&a[4]),PathBuf::from(&a[15]),PathBuf::from(&a[5]),a[6].parse().expect("the least fee"),step,digits,indexer);'),
]
CORE_EDITS = [

]
assert service_source == edited((c / 'reference/v57a/service.rs').read_text(), SERVICE_EDITS, 'the service of V57A'), 'the service is not the service of V57A with the changes this check lists'
assert core_source == edited((c / 'reference/v57a/core.rs').read_text(), CORE_EDITS, 'the common code of V57A'), 'the common code is not the common code of V57A with the changes this check lists'
assert CORE_EDITS == [] and len(SERVICE_EDITS) == 10, 'the common code is unchanged; the service has ten changed places'
assert node_source == (c / 'reference/v57a/node.rs').read_text(), 'the client for a node is not the client of V57A'
assert door_source == (c / 'reference/v57a/door.rs').read_text(), 'the front door is not the front door of V57A'
# The service, the client and the door of V57A are the files its gate pinned. (The common code kept for reference is
# held by this gate's own pins and by the sealed V57A candidate, not here.)
for kept, pinned in (('service.rs', '43d98ec6d37246d761e49d41ce8e796f6f2b3ad63ba8c9132a9da7f39f4985fd'), ('node.rs', '00d170ec55064533e42fdb7cb046ad71ad6a9a5a12f1ec28037df952b23a830b'), ('door.rs', '69f14f9c607193c9ceef3a49a81b01b6f994f1e31a30030eab3942e09c8ded66')):
    assert hashlib.sha256((c / 'reference/v57a' / kept).read_bytes()).hexdigest() == pinned, f'{kept} kept for reference is not the one the V57A gate pinned'
assert binary_source == (c / 'reference/v57a/ghost-service.rs').read_text() and hashlib.sha256(binary_source.encode()).hexdigest() == '43e732af3177d31bbc0125049da992cc00d74a7f702b3158b046a009b548ee1c', 'the lines that put the service binary together are not those of V57A'
# Where the number of a token comes from, and where it goes: the common code takes it as it is given; the service
# takes it from the pool's registry account of the mint, which it asks its node for in one place, and gives it to
# every market it reads of and to every deposit it opens; no first byte of a mint is taken for a number anywhere.
assert 'mint_of' not in service_source + core_source + harness_source and 'u64::from(base[0])' not in core_source and core_source.count('fn token_of(base:&[u8;32],number:u64)->Mint{Mint::new(Address::new_from_array(*base),number)}') == 1 and core_source.count('token_of(') == 2, 'the common code takes the number of a token as it is given'
assert service_source.count('link.number(&self.e.spp,&mint,slot)') == 1 and service_source.count('self.number(link,') == 2 and service_source.count('self.node.account_at(&key)') == 1 and service_source.count('number_in(pool,mint,&owner,&data)') == 1 and service_source.count('self.numbers.insert(') == 1 and service_source.count('self.numbers.get(') == 2 and service_source.count('token_of(') == 2 and service_source.count('market_at(') == 1, 'the service takes the number of a token from the pool\'s registry on the ledger, and from nowhere else'
# One place signs: the common code, with the seed it is handed. The service hands it the seed the master gives; the
# harness hands it the seed of the client whose instruction it is, and never the service's. The client for a node
# signs nothing: it is handed a transaction that is signed.
calls = lambda text: len(re.findall(r'(?<![a-z_])signed\(', text))
assert core_source.count('sign_message') == 1 and 'sign_message' not in harness_source + service_source + node_source + door_source and (calls(service_source), calls(harness_source), calls(node_source), calls(door_source)) == (1, 1, 0, 0), 'who signs: the common code alone, called once by the service and once by the harness'
assert 'self.node.hand_in(&signed(signer,ix,&recent))' in service_source and service_source.count('&self.me.seed') == 1 and service_source.count('link.hand_in(') == 1, 'the service signs with its own seed, in one place'
assert 'let who=(0..SERVICE).find(|i|self.w[*i].solana==signers[0])' in harness_source and 'let tx=signed(&self.w[who].seed,ix,&recent)' in harness_source, 'the harness signs for the clients, and never for the service'
# The service builds two kinds of instruction and no other: the market door and the refund door, each carrying its
# payload.
assert service_source.count('market_door_with(') == 1 and service_source.count('refund_door_with(') == 1 and not re.search(r'(?<![a-z_])(staging|begin|write|cancel|market_door|refund_door|plain_door|deposit|create)\(&self\.e,', service_source), 'what the service builds'
# What is new in the service of V58A, each in one place. A refund is the one the common code builds for whoever
# knows the order: with no key of anybody, good from the slot after the order's last, paid to the address the
# order names. It is accepted by the relation's own rules before anything is proven; it is proven by the refund
# relation, and the statement the tool proved is the one built here; its door is the refund door with its payload,
# for the mint of the order's market, paid for by the service's wallet. An order is paid back only if its last
# slot is before the slot the service was told. A refund that cannot be built is the order's own fault: the order
# is kept back, and the turn goes on. The folder of the refund relation is the fifteenth thing the service is told,
# and the last.
assert service_source.count('refund_of(&order,&spent,&market,me,None,order.expiry+1,payer,seed,leaves)') == 1 and service_source.count('refund_accepted(&r.app).then_some(r)') == 1 and service_source.count('refund_of(') == 1, 'the refund the service builds'
assert service_source.count('application_proof(&self.xark,&self.refund,&self.work,name,&json,"ghost-refund-verifier",REFUND_FIELDS)') == 1 and service_source.count('if wire[PROOF_BYTES..]!=public[..]{') == 2 and service_source.count('refund_door_with(&self.e,payer,&market.base,r.not_before,') == 1, 'how the service proves a refund, and the door it builds for it'
assert service_source.count('self.book[*i].order.expiry<slot&&!self.kept_back.contains(&self.book[*i].note.utxo_hash)') == 1 and service_source.count('self.kept_back.insert(subject)') == 1 and service_source.count('self.kept_back') == 2 and service_source.count('self.pay_back(link,i,&me,slot,&name)') == 1 and service_source.count('fn pay_back(') == 1, 'which orders the service pays back, and which it keeps back'
assert service_source.count('PathBuf::from(&a[15])') == 1 and service_source.count('a.len()!=16') == 1 and service_source.count('self.refund') == 1, 'where the service is told the folder of the refund relation'
# What the service asks a node: six things, by the names every node of the network knows them by. It asks them
# through one function; a transaction is handed in with a trial run first, against what the ledger has confirmed,
# and again as it is while the service waits for it.
ASKED = ['getAccountInfo', 'getBlock', 'getLatestBlockhash', 'getSignatureStatuses', 'getSlot', 'sendTransaction']
assert sorted(set(re.findall(r'"((?:get|send|simulate|request)[A-Za-z]+)"', node_source))) == ASKED and node_source.count('self.http.post(') == 1 and 'Node' not in harness_source and not re.search(r'\b(Asked|open_door|DOORS)\b', harness_source) and 'reqwest' not in harness_source + service_source + core_source + door_source, 'what the service asks a node, and through what'
assert node_source.count('"preflightCommitment":"confirmed"') == 1 and node_source.count('"skipPreflight":true') == 1 and service_source.count('link.node.blocks(') == 1 and '?LOG' not in service_source + node_source, 'how the service hands a transaction in, and that it reads the blocks itself'
# The tree is followed from the pool's own record of a change, and a record counts where the pool's SDK says it
# does: the service asks the SDK's own functions for the parent of a record and for the record itself.
assert node_source.count('event_parent(g,') == 2 and node_source.count('reconstruct_general_event(parent,&ix.data)') == 1 and node_source.count('indexed_events_from_instruction_groups(*pool,') == 1 and service_source.count('changes_of(&self.e.spp,g)') == 1 and 'deposit_leaf(' not in service_source, 'how the service follows the tree'
# The front door is the door of V54A with one door more. It holds no state of the service and decides nothing: it
# knows the seven doors by name, takes one question a connection, and hands it to the service's one thread. The
# service opens it where it is told to, starts no other thread, and reads no line from anybody.
DOORS = [('GET', '/status'), ('POST', '/quote'), ('POST', '/market'), ('POST', '/register'), ('POST', '/claim'), ('POST', '/opening'), ('POST', '/work')]
assert re.findall(r'\("(GET|POST)","(/[a-z]+)"\)', door_source) == DOORS and sorted(set(re.findall(r'"(/[a-z]+)"', service_source))) == sorted(p for _, p in DOORS), 'the doors there are'
assert not re.search(r'\bService\b(?! Unavailable)', door_source) and 'std::thread::spawn' not in service_source + node_source and door_source.count('std::thread::spawn') == 2 and 'stdin' not in service_source + node_source + door_source, 'one thread owns the service; the door hands it questions and nothing else'
assert service_source.count('open_door(&a[10])') == 1 and len(re.findall(r'(?<![a-z])println!\(', service_source + node_source + door_source)) == 1 and 'TcpListener::bind(at)' in door_source, 'the service opens one door, where it is told to, and says so once'
# What is new in the service, each in one place. It asks an indexer one thing, through the pool's own client for
# one, and uses what it is told only if `holds` says it holds against the tree account. It proves against the tree
# it read, at the place `root_place` finds its root among the ledger's, and checks every path itself before a
# prover sees it. It writes its record through one function, which ends by making the file durable. It takes no
# master secret from a file others can read. And a quote is made from what is shown, never from a market's account.
assert service_source.count('.get_non_inclusion_proofs(') == 1 and service_source.count('SprIndexer::new(&a[14])') == 1 and service_source.count('holds(p,n,tree_data,&self.e.tree)') == 1 and 'get_merkle_proofs' not in service_source, 'what the service asks an indexer, and that it checks the answer'
assert service_source.count('root_place(&tree_data,&self.e.tree,&self.tree.root())') == 2 and service_source.count('if climb(&n.utxo_hash,n.leaf_index,&path)!=root{return None}') == 1 and 'spend_proofs(' not in service_source, 'the tree the service proves against, and that it checks its own paths'
assert service_source.count('r.file.write_all(&whole).and_then(|_|r.file.sync_data())') == 1 and service_source.count('record.bin') == 2 and service_source.count('fn keep(') == 1, 'how the service writes its record'
assert service_source.count('if mode&0o077!=0{') == 1 and service_source.count('std::process::exit(2)') == 2 and service_source.count('std::process::exit(3)') == 2, 'a master secret file others can read is not taken; and when the service ends itself'
assert service_source.count('trade_row(&shown.state,bps,') == 1 and service_source.count('self.opened(link,') == 3, 'a quote is made from what the public is shown'

# ----- hashes of the two relations, as V49A fixed them. The tags are ASCII: GHOSTORD, GHOSTMKC, ... -----
tag = lambda text: int.from_bytes(text.encode(), 'big')
ORDER_DOMAIN = tag('GHOSTORD'); assert ORDER_DOMAIN == 0x47484f53544f5244, 'the domain of an order hash'
def order_hash(o, w): return poseidon(ORDER_DOMAIN, o['side'], o['limit'], o['last_slot'], o['nonce'], poseidon(w['owner'], w['view']))
def config_hash(k): return poseidon(tag('GHOSTMKC'), *k)
def state_hash(k, x, phase, version, salt, kc): return poseidon(tag('GHOSTMKS'), config_hash(k), *x, phase, version, salt, kc)
def key_commitment(k): return poseidon(tag('GHOSTMKK'), k)
def next_pool_key(k): return poseidon(tag('GHOSTMKN'), k)
def pad(k, nonce, i): return poseidon(tag('GHOSTMKE'), k, nonce, i)
def result_pad(secret, nonce, i): return poseidon(tag('GHOSTMKR'), secret, nonce, i)
def commitment(owner, asset, amount, blinding, ring_data=0):
    """A note of the ring in tree 0, without application data: `owner` is the hash of its owner."""
    return poseidon(3, 0, hash_bytes(asset), amount, 0, poseidon(ring_data, RING), poseidon(owner, blinding))
def limbs(k): return [k[:16] + bytes(16), k[16:] + bytes(16)]
def config_of(m): return limbs(market_address[m]) + limbs(MINT[m]) + [le32(RING), le32(BPS[m]), le32(wallets['creator']['owner']), le32(wallets['platform']['owner'])]
# What the service derives from the master for a market: the pool key of each state. The first comes from the
# master and the market's address; every later one is the successor of the one before.
def service_key(m, version):
    k = tagged('pool key', master, market_address[m])
    for _ in range(1, version): k = next_pool_key(k)
    return k
OWN_KEY = {'t400': prf('creator-own-pool-key', 2)}      # the key its creator opens t400 with: hers, not the service's

# ----- the notes: every leaf of the tree, opened -----
# The run wrote the opening of each note somebody of it found on the ledger. Each is recomputed here: its
# commitment, and its nullifier under the nullifier secret of its owner (zero for a market's address).
note_rows = table('notes.tsv', 10); by_leaf = {}; N = len(note_rows); assert [r[0] for r in note_rows] == [str(i) for i in range(N)], 'notes.tsv: the notes in the order of their leaves'
for leaf, made_by, owner, asset, amount, blinding, carried, h, nullifier, what in note_rows:
    leaf = int(leaf); amount = int(amount); blinding = int(blinding, 16); assert leaf not in by_leaf and owner in wallets and 0 < blinding < R and 0 <= amount < 2**64, f'leaf {leaf}: notes.tsv'
    asset_bytes = SOL if asset == 'sol' else MINT[asset]; ring_data = 0 if carried == '-' else int(carried, 16); assert ring_data < R and (ring_data != 0) == (what in ('order', 'stray') and carried != '-'), f'leaf {leaf}: only an order note carries ring data'
    if what == 'outside':
        # A note of the default ring, made by a deposit sent to the pool itself: no ring is in it (where a ring's
        # note has the hash of its ring data and its ring, this has the hash of two zeros), and its blinding is no
        # secret: the pool derives it from the tree and the place of the leaf, with SHA-256, the first byte dropped.
        assert (asset, carried) == ('sol', '-') and blinding == be(b'\x00' + sha(b'Deposit' + tree + leaf.to_bytes(8, 'big'))[1:]), f'leaf {leaf}: the blinding the pool gives a deposit at this leaf'
        value = poseidon(3, 0, hash_bytes(SOL), amount, 0, poseidon(0, 0), poseidon(wallets[owner]['owner'], blinding))
    else: value = commitment(wallets[owner]['owner'], asset_bytes, amount, blinding, ring_data)
    assert f32(value).hex() == h, f'leaf {leaf} ({made_by}): the commitment of the opening'
    n = poseidon(value, blinding, wallets[owner]['secret']); assert f32(n).hex() == nullifier, f'leaf {leaf} ({made_by}): the nullifier'
    by_leaf[leaf] = dict(leaf=leaf, made_by=made_by, owner=owner, asset=asset, asset_bytes=asset_bytes, amount=amount, blinding=blinding, ring_data=ring_data, hash=value, nullifier=n, what=what)
assert sorted(by_leaf) == list(range(N)) and len({n['hash'] for n in by_leaf.values()}) == len({n['nullifier'] for n in by_leaf.values()}) == len({n['blinding'] for n in by_leaf.values()}) == N, 'every note has its own commitment, nullifier and blinding'
leaf_rows = table('leaves.tsv', 4); assert [(int(r[0]), r[3]) for r in leaf_rows] == [(i, f32(by_leaf[i]['hash']).hex()) for i in range(N)], 'leaves.tsv: the notes in the order of their leaves'
made = {}
for i in range(N): made.setdefault(by_leaf[i]['made_by'], []).append(by_leaf[i])
by_nullifier = {f32(n['nullifier']): n for n in by_leaf.values()}

# ----- the pool's wire formats, read byte by byte -----
class Reader:
    def __init__(self, data, what): self.d = data; self.i = 0; self.what = what
    def take(self, n):
        assert self.i + n <= len(self.d), f'{self.what}: the data ends early'
        self.i += n; return self.d[self.i - n:self.i]
    def u(self, n): return int.from_bytes(self.take(n), 'little')
    def option32(self):
        flag = self.u(1); assert flag in (0, 1), f'{self.what}: an option flag'
        return self.take(32) if flag else None
    def end(self): assert self.i == len(self.d), f'{self.what}: {len(self.d) - self.i} bytes nobody accounts for'
def read_deposit(data, what):
    """ring_deposit: the asset kinds, then per output the asset, a tag, the hidden owner's hash, the amount, the
    ring data hash, and a key, a salt and a ciphertext for the recipient."""
    r = Reader(data, what); kinds = []
    for _ in range(r.u(1)):
        k = r.u(1); assert k in (0, 1), f'{what}: asset kind'
        kinds.append(('token', r.u(1)) if k else ('sol', None))
    entries = []
    for _ in range(r.u(1)):
        asset = r.u(1); assert asset < len(kinds), f'{what}: asset index'
        entries.append({'asset': kinds[asset][0], 'tag': r.take(32), 'owner_utxo_hash': r.take(32), 'amount': r.u(8), 'ring_data_hash': r.take(32), 'key': r.take(33), 'salt': r.take(16), 'ciphertext': r.take(r.u(2))})
    r.end(); return kinds, entries
VARIANTS = {1: 'owner_signed', 3: 'anonymous'}
def read_transact(data, what):
    """ring_transact: what the proof commits to through the external data hash (expiry, the transaction's viewing
    key and salt, public transfers, the outputs with their tags and bodies, messages), then the private transaction
    hash, the circuit, the proof, the nullifiers and the roots."""
    r = Reader(data, what); t = {'expiry': r.u(8), 'viewing_key': r.take(33), 'salt': r.take(16)}
    assert r.u(1) == 0, f'{what}: no public transfer in this run'
    t['data_hash'] = r.option32(); t['ring_data_hash'] = r.option32(); t['outputs'] = []
    for _ in range(r.u(1)):
        o = {'hash': r.take(32)}; kind = r.u(1); assert kind == 0, f'{what}: every tag of this run is written out, none points at an account'
        o['tag'] = r.take(32); assert r.u(1) == 1, f'{what}: every output of this run carries a body'
        body = Reader(r.take(r.u(2)), what + ' body'); assert body.u(1) == 1 and body.u(4) == len(body.d) - 5, f'{what}: an encrypted body and its length'
        o['scheme'] = body.u(1); o['key'] = body.take(33); o['ciphertext'] = body.take(len(body.d) - body.i); t['outputs'].append(o)
    assert r.u(1) == 0, f'{what}: no message beside the outputs'
    t['private_tx_hash'] = r.take(32); variant = r.u(2); assert variant in VARIANTS, f'{what}: the circuit is one of the two ring circuits'
    t['rail'] = VARIANTS[variant]; t['shape'] = (r.u(1), r.u(1), r.u(1))
    if variant == 3: t['commitment'] = r.take(64); t['default_owner'] = (r.u(1), r.take(32))
    t['proof'] = r.take(192); t['inputs'] = [(r.take(32), r.u(1)) for _ in range(r.u(1))]; t['roots'] = [(r.u(2), r.u(2)) for _ in range(r.u(1))]
    r.end(); return t
HEIGHT = 32; ZEROS = [0]
for _ in range(HEIGHT): ZEROS.append(poseidon(ZEROS[-1], ZEROS[-1]))
class Tree:
    def __init__(self): self.leaves = []; self.frontier = [0] * HEIGHT; self.root = ZEROS[HEIGHT]
    def append(self, leaf):
        index = len(self.leaves); self.leaves.append(leaf); node = leaf
        for level in range(HEIGHT):
            if index % 2 == 0: self.frontier[level] = node; node = poseidon(node, ZEROS[level])
            else: node = poseidon(self.frontier[level], node)
            index //= 2
        self.root = node

# ----- the ledger, instruction by instruction -----
# ----- signatures: Ed25519 as RFC 8032 has it, written here -----
ORDER = 2**252 + 27742317777372353535851937790883648493
def ed_point(b):
    y = int.from_bytes(b, 'little'); sign = y >> 255; y &= (1 << 255) - 1
    if y >= P: return None
    x2 = (y * y - 1) * pow(D * y * y + 1, P - 2, P) % P; x = pow(x2, (P + 3) // 8, P)
    if (x * x - x2) % P: x = x * pow(2, (P - 1) // 4, P) % P
    if (x * x - x2) % P or (x == 0 and sign): return None
    if (x & 1) != sign: x = P - x
    return (x, y, 1, x * y % P)
def ed_add(a, b):
    A = (a[1] - a[0]) * (b[1] - b[0]) % P; B = (a[1] + a[0]) * (b[1] + b[0]) % P; C = 2 * a[3] * b[3] * D % P; Z = 2 * a[2] * b[2] % P
    return ((B - A) * (Z - C) % P, (Z + C) * (B + A) % P, (Z - C) * (Z + C) % P, (B - A) * (B + A) % P)
def ed_mul(k, point):
    out = (0, 1, 1, 0)
    while k:
        if k & 1: out = ed_add(out, point)
        point = ed_add(point, point); k >>= 1
    return out
ED_BASE = ed_point((4 * pow(5, P - 2, P) % P).to_bytes(32, 'little'))
def ed_verify(public, message, signature):
    """Is this the signature of the key over the message? [s]B = R + [h]A, with h the hash of R, A and the message."""
    a, r, s_ = ed_point(public), ed_point(signature[:32]), int.from_bytes(signature[32:], 'little')
    if a is None or r is None or s_ >= ORDER: return False
    h = int.from_bytes(hashlib.sha512(signature[:32] + public + message).digest(), 'little') % ORDER
    left, right = ed_mul(s_, ED_BASE), ed_add(r, ed_mul(h, a))
    return (left[0] * right[2] - right[0] * left[2]) % P == 0 and (left[1] * right[2] - right[1] * left[2]) % P == 0
# A signature made here with a known seed verifies, and stops verifying when one bit of the message changes.
_seed = bytes(range(32)); _h = hashlib.sha512(_seed).digest(); _a = (int.from_bytes(_h[:32], 'little') & ((1 << 254) - 8)) | (1 << 254)
def ed_bytes(point): zi = pow(point[2], P - 2, P); return ((point[1] * zi % P) | ((point[0] * zi % P & 1) << 255)).to_bytes(32, 'little')
_pub = ed_bytes(ed_mul(_a, ED_BASE)); _r = int.from_bytes(hashlib.sha512(_h[32:] + b'ghost').digest(), 'little') % ORDER; _R = ed_bytes(ed_mul(_r, ED_BASE))
_sig = _R + ((_r + int.from_bytes(hashlib.sha512(_R + _pub + b'ghost').digest(), 'little') % ORDER * _a) % ORDER).to_bytes(32, 'little')
assert _pub == public_key(_seed) and ed_verify(_pub, b'ghost', _sig) and not ed_verify(_pub, b'ghosu', _sig) and not ed_verify(public_key(bytes(32)), b'ghost', _sig), 'the signature check of this checker'

# ----- a transaction of version 1, built here -----
def message_of(payer, blockhash, units, offered, program, metas, data):
    """The message one wallet signs, in the format of version 1: one byte that says so; a header (one signature, no
    other signer, so many addresses that are only read); what the header configures (four bits: the lamports
    offered above the fee of the signature, the compute unit limit, and the limit on the account data that may be
    loaded); a recent blockhash; the number of instructions (one) and of addresses; the addresses -- who pays
    first, then what is written to, then what is only read, each group in the order of the addresses themselves
    --; the three configured values; and the instruction: its program, the number of its accounts and the length
    of its data, then its accounts by their place in that list, then its data."""
    named = {k for k, _ in metas} | {program}; written = {k for k, w in metas if w} | {payer}; assert program not in written, 'a program is not written to'
    order = [payer] + sorted(k for k in named if k in written and k != payer) + sorted(k for k in named if k not in written)
    at = {k: i for i, k in enumerate(order)}; assert len(order) <= 64 and len(metas) < 256 and len(data) < 65536, 'a transaction of version 1 names at most 64 addresses'
    return (bytes([0x81, 1, 0, sum(1 for k in order if k not in written)]) + (0b1111).to_bytes(4, 'little') + blockhash + bytes([1, len(order)]) + b''.join(order)
            + offered.to_bytes(8, 'little') + units.to_bytes(4, 'little') + LOADED.to_bytes(4, 'little') + bytes([at[program], len(metas)]) + len(data).to_bytes(2, 'little') + bytes(at[k] for k, _ in metas) + data)
ix_rows = table('instructions.tsv', 12); acc = table('accounts.tsv', 5); lam = table('lamports.tsv', 4); tok = table('tokens.tsv', 4); rec = table('records.tsv', 6)
script = table('script.tsv', 6); refusal_rows = table('refusals.tsv', 11); refusals = {r[0]: r for r in refusal_rows}; refusals_met = []
assert list(refusals) == list(FAILED) and [r[3] for r in refusal_rows] == list(FAILED.values()), 'refusals.tsv: the fourteen transactions that failed on the ledger, each for its reason'
unsent_rows = table('unsent.tsv', 8); unsent = {r[0]: r for r in unsent_rows}; unsent_met = []
assert list(unsent) == list(UNSENT) and [r[3] for r in unsent_rows] == list(UNSENT.values()), "unsent.tsv: the one transaction the service's node refused before it sent it, and why"
WATCHED = ROLES + ['tree', 'custody', 'ring_account'] + [f'market_{m}' for m in LABELS]
TOKENS = [x for m in LABELS for x in (f'creator_tokens_{m}', f'vault_{m}')]
accounts_of = {}; lamports_of = {}; tokens_of = {}
for r in acc: accounts_of.setdefault(r[0], []).append(r)
for r in lam: lamports_of.setdefault(r[0], []).append(r)
for r in tok: tokens_of.setdefault(r[0], []).append(r)
assert len({r[2] for r in ix_rows}) == len(ix_rows) and not {r[2] for r in ix_rows} & set(refusals) and not ({r[2] for r in ix_rows} | set(refusals)) & set(unsent), 'every instruction of the run has a name of its own'
def meta(k, signer, writable): return [k.hex(), str(int(signer)), str(int(writable))]
def on_the_wire(metas):
    """An account list as a transaction carries it. A transaction says once for each account whether it may be
    written to: an account an instruction names twice, once to be written and once to be read, is written to."""
    written = {m[0] for m in metas if m[2] == '1'}; return [[m[0], m[1], str(int(m[0] in written))] for m in metas]
def bytes_of(metas, data, program=RING_ID):
    """The size of a transaction of version 1 that carries this one instruction and that one wallet signs: a byte
    for the version, three of the header, four for what is configured, the blockhash, two counts, 32 bytes an
    address, sixteen of configured values, four of the instruction's header, a byte an account, the data, and the
    signature."""
    return 1 + 3 + 4 + 32 + 2 + 32 * len({m[0] for m in metas} | {program.hex()}) + 16 + 4 + len(metas) + len(data) + 64
def old_format_bytes(metas, data, program=RING_ID):
    """What the same instruction weighs as a transaction of the old format, with the two instructions that set the
    unit limit and the unit price: the transactions V51A sent. That format holds 1232 bytes."""
    keys_ = {m[0] for m in metas} | {program.hex()}; signers = {m[0] for m in metas if m[1] == '1'}
    return 1 + 64 * len(signers) + 3 + 1 + 32 * len(keys_) + 32 + 1 + 1 + 1 + len(metas) + (2 if len(data) >= 128 else 1) + len(data) + 32 + 3 + 5 + 3 + 9
balance = {w: None for w in WATCHED}; tokens = {x: (SUPPLY if x.startswith('creator') else 0) for x in TOKENS}
cursor = 0; published = []; summary = []
landing = first_slot     # the slot of the transaction before: every transaction of the run lands in a later slot than the one before it
sent = []                # every transaction the ledger took into a block, in the order of the blocks
fees = {r: 0 for r in ROLES}; failed_by = {r: [] for r in ROLES}
def transaction(name, file, slot, by, program, data, metas, cu, fee, limit, size, signature, ok):
    """One transaction as it was sent, from its bytes. The message is built here again from what it must carry --
    the units this run asks for, what it offers for them, and the one instruction with its accounts -- around the
    blockhash it names, and compared; the one signature, which follows the message, is the signature of the wallet
    that pays, verified here; and the fee is the fee of one signature and what was offered, whatever came of the
    transaction."""
    global landing
    assert slot > landing, f'{name}: lands in slot {slot}, not after the transaction before it (slot {landing})'; landing = slot
    raw = (sn / file).read_bytes(); want_limit = UNITS.get(data[0], UNITS_OTHERWISE) if program == RING_ID else UNITS_AT_THE_POOL.get(data[0], UNITS_OTHERWISE) if program == SPP else UNITS_OTHERWISE; offered = -(-want_limit * UNIT_PRICE // 10**6); want_fee = SIGNATURE_FEE + offered
    assert (limit, fee, size) == (want_limit, want_fee, len(raw)) and 0 < cu <= limit, f'{name}: asks for {limit} units, paid {fee}, weighs {size}, took {cu}; expected {want_limit}, {want_fee}, {len(raw)}'
    assert len(raw) <= 4096 and len(raw) == bytes_of(metas, data, program), f'{name}: {len(raw)} bytes; counted here {bytes_of(metas, data, program)}; a transaction of version 1 holds 4096'
    message, signed_by = raw[:-64], raw[-64:]; assert message[0] == 0x81 and signed_by.hex() == signature and signature not in {t['signature'] for t in sent}, f'{name}: a transaction of version 1 with one signature, its own'
    blockhash = message[8:40]; want = message_of(key[by], blockhash, want_limit, offered, program, [(bytes.fromhex(m[0]), m[2] == '1') for m in metas], data)
    assert message == want, f'{name}: the transaction is not this instruction, with the units and the offer of this run, paid for by {by}'
    assert ed_verify(key[by], message, signed_by), f'{name}: the signature is not the signature of {by}'
    sent.append(dict(name=name, slot=slot, by=by, ok=ok, fee=fee, cu=cu, bytes=len(raw), old_bytes=old_format_bytes(metas, data, program), signature=signature, blockhash=blockhash, program=program, data=data, metas=metas)); fees[by] += fee
def take(name, by, program=RING_ID):
    """The next instruction of the ledger that succeeded: its name, who signed and paid, its bytes and its accounts
    as its transaction has them, the slot it landed in, and what it did to every balance this run watches. Every
    balance starts where the transaction before left it. The fee is the ledger's: what is left of the change of the
    payer's balance is the instruction's doing."""
    global cursor
    assert cursor < len(ix_rows), f'{name}: the ledger ends before it'
    seq, s, n, who, p, size, count, cu, fee, limit, weight, signature = ix_rows[cursor]; slot = int(s); assert (int(seq), n, who, p) == (cursor, name, by, program.hex()), f'instructions.tsv: {name} by {by} expected as instruction {cursor}, found {n} by {who}'
    data = (sn / f'{cursor:03}-{name}.ix.bin').read_bytes(); mine = accounts_of.get(name, []); metas = [r[2:] for r in mine]
    assert len(data) == int(size) and len(metas) == int(count) and [int(r[1]) for r in mine] == list(range(len(metas))), f'{name}: its bytes and accounts'
    assert [m[0] for m in metas if m[1] == '1'] == [key[by].hex()], f'{name}: signed by {by} and by nobody else'
    transaction(name, f'{cursor:03}-{name}.tx.bin', slot, by, program, data, metas, int(cu), int(fee), int(limit), int(weight), signature, True)
    l = lamports_of.get(name, []); assert [r[1] for r in l] == WATCHED, f'{name}: lamports.tsv'
    before = {r[1]: int(r[2]) for r in l}; after = {r[1]: int(r[3]) for r in l}
    for w in WATCHED:
        assert balance[w] is None or before[w] == balance[w], f'{name}: {w} did not start where the transaction before left it'
        balance[w] = after[w]
    tk = tokens_of.get(name, []); assert [r[1] for r in tk] == TOKENS and {r[1]: int(r[2]) for r in tk} == tokens, f'{name}: tokens.tsv'
    published.append((name, data, [bytes.fromhex(m[0]) for m in metas])); cursor += 1
    delta = {w: after[w] - before[w] for w in WATCHED}; delta[by] += int(fee)
    return dict(name=name, slot=slot, seq=int(seq), by=by, program=program, data=data, metas=metas, cu=int(cu), fee=int(fee), limit=int(limit), bytes=int(weight), delta=delta, tokens={r[1]: int(r[3]) for r in tk})
def settled(x, lamports, token_change=None):
    """What an instruction did to the balances is exactly this, and nothing else."""
    global tokens
    want = {w: 0 for w in WATCHED}; want.update(lamports); assert x['delta'] == want, f"{x['name']}: lamports: {({w: (x['delta'][w], want[w]) for w in WATCHED if x['delta'][w] != want[w]})}"
    wt = dict(tokens); wt.update(token_change or {}); assert x['tokens'] == wt, f"{x['name']}: tokens"; tokens = wt
def size_of(x, kind, extra, **more):
    """What the instruction weighed as the transaction it travelled in, what it asked for and what it took."""
    summary.append(dict(name=x['name'], slot=x['slot'], kind=kind, instruction_bytes=len(x['data']), accounts=len(x['metas']), transaction_bytes=x['bytes'], needs_a_compute_unit_limit=bool(extra), compute_units=x['cu'], units_asked=x['limit'], fee=x['fee'], **more))
def refused(name, by, why):
    """A transaction that failed on the ledger. It is in a block all the same: its fee is gone from the wallet that
    pays, nothing else changed, and what it carried is public. The run says so, with the reason it must have."""
    assert name in refusals and refusals[name][2:4] == [by, why] and FAILED.get(name) == why, f'{name}: expected to fail on the ledger with {why}; refusals.tsv has {refusals.get(name)}'
    _, s, _, _, size, count, cu, fee, limit, weight, signature = refusals[name]; data = (sn / f'refused-{name}.ix.bin').read_bytes(); mine = accounts_of.get(name, []); metas = [r[2:] for r in mine]
    assert len(data) == int(size) and len(metas) == int(count) and [int(r[1]) for r in mine] == list(range(len(metas))) and [m[0] for m in metas if m[1] == '1'] == [key[by].hex()], f'{name}: its bytes and accounts'
    transaction(name, f'refused-{name}.tx.bin', int(s), by, RING_ID, data, metas, int(cu), int(fee), int(limit), int(weight), signature, False)
    l = lamports_of.get(name, []); assert [r[1] for r in l] == WATCHED and name not in tokens_of, f'{name}: lamports.tsv'
    for _, w, before, after in l:
        assert balance[w] is None or int(before) == balance[w], f'{name}: {w} did not start where the transaction before left it'
        assert int(after) == int(before) - (int(fee) if w == by else 0), f'{name}: a transaction that failed took its fee from {by} and changed nothing else; {w} changed'; balance[w] = int(after)
    published.append((name, data, [bytes.fromhex(m[0]) for m in metas])); failed_by[by].append(name); refusals_met.append(name)
    return dict(name=name, slot=int(s), data=data, metas=metas)
never_sent = []          # what the service's node refused: transactions that are on no ledger
def refused_before_sending(name, by, why):
    """A transaction the service's node refused when it ran it, before it sent it. The transaction exists: it is
    this instruction, signed by the wallet that would have paid. It is on no ledger: no slot, no fee, no change of
    any balance, and the validator knows no transaction with its signature."""
    assert name in unsent and unsent[name][2:4] == [by, why] and UNSENT.get(name) == why, f'{name}: expected to be refused before it was sent, with {why}; unsent.tsv has {unsent.get(name)}'
    _, s, _, _, size, count, weight, signature = unsent[name]; data = (sn / f'unsent-{name}.ix.bin').read_bytes(); raw = (sn / f'unsent-{name}.tx.bin').read_bytes(); mine = accounts_of.get(name, []); metas = [r[2:] for r in mine]
    assert len(data) == int(size) and len(metas) == int(count) and [int(r[1]) for r in mine] == list(range(len(metas))) and [m[0] for m in metas if m[1] == '1'] == [key[by].hex()], f'{name}: its bytes and accounts'
    limit = UNITS.get(data[0], UNITS_OTHERWISE); offered = -(-limit * UNIT_PRICE // 10**6); message, signed_by = raw[:-64], raw[-64:]
    assert len(raw) == int(weight) == bytes_of(metas, data) and message[0] == 0x81 and signed_by.hex() == signature and signature not in {t['signature'] for t in sent}, f'{name}: a transaction of version 1 with one signature, which the ledger never took'
    assert message == message_of(key[by], message[8:40], limit, offered, RING_ID, [(bytes.fromhex(m[0]), m[2] == '1') for m in metas], data) and ed_verify(key[by], message, signed_by), f'{name}: the transaction is not this instruction, signed by {by}'
    assert name not in lamports_of and name not in tokens_of and int(s) >= landing, f'{name}: a transaction that was never sent changed no balance'
    # (It is not among what the run published: no ledger holds it. The node that refused it saw all of it.)
    unsent_met.append(name); never_sent.append(dict(name=name, by=by, signature=signature, bytes=len(raw), blockhash=message[8:40], data=data, metas=metas))
    return dict(name=name, slot=int(s), data=data, metas=metas)
def deposit_at_the_pool(x, by, n):
    """A deposit sent to the pool itself, in the default ring: the asset kinds, then per entry the asset, a tag, the
    hash of the owner in the clear, the amount, and no memo. The pool makes the leaf: the owner's hash under a
    blinding anybody can derive, and no ring. No program of GHOST ran."""
    name = x['name']; assert x['program'] == SPP and x['data'][0] == 15, f'{name}: the deposit instruction of the pool itself'
    r = Reader(x['data'][1:], name); assert (r.u(1), r.u(1)) == (1, 0) and r.u(1) == 1 and r.u(1) == 0, f'{name}: one entry, of lamports'
    tag_, owner, amount, memo = r.take(32), r.take(32), r.u(8), r.u(1); r.end(); assert memo == 0 and be(owner) == wallets[n['owner']]['owner'] and amount == n['amount'] and n['what'] == 'outside', f'{name}: the owner and the amount of the note'
    assert n['leaf'] == len(t.leaves) and be(tag_) < R and tag_ not in key.values(), f'{name}: the next leaf, under a tag that names nobody'; t.append(n['hash']); tags_seen.append(tag_)
    assert x['metas'][:2] == [meta(tree, 0, 1), meta(key[by], 1, 1)] and custody.hex() in {m[0] for m in x['metas'][2:]} and RING_ID.hex() not in {m[0] for m in x['metas']} and ring_account.hex() not in {m[0] for m in x['metas']}, f'{name}: the tree, the depositor as only signer, custody; nothing of GHOST'
    tree_changed(x); settled(x, {by: -amount, 'custody': amount}); size_of(x, 'deposit at the pool itself', 0, payer=by)
def record_forged(x, by):
    """Bytes that look like the pool's record of a deposit into this tree at the next leaf, sent to the pool as an
    instruction of their own. The pool takes them and does nothing: no leaf, no balance but the fee. What the pool
    records, it records by invoking itself under the instruction that made the change; this stands under nothing."""
    name = x['name']; d = x['data']; assert x['program'] == SPP and d[:2] == bytes([14, 1]), f'{name}: the pool, its tag for a record, and the kind of a deposit'
    r = Reader(d[2:], name); assert r.u(4) == 0 and r.u(4) == 1, f'{name}: no input, one output'; r.take(32); claimed = r.take(32); assert r.u(4) == 0 and r.u(4) == 0, f'{name}: no body, no message'
    r.take(33 + 16); index = r.u(8); into = r.take(32); assert r.u(4) == 0, f'{name}: no transfer'; r.end()
    # (He names himself as the signer; as the one who pays he is written to, like the pool's governance above.)
    assert (index, into) == (len(t.leaves), tree) and be(claimed) not in {n['hash'] for n in by_leaf.values()} and x['metas'] == [meta(key[by], 1, 1)], f'{name}: it claims the next leaf of this tree, with a leaf that is in no tree'
    settled(x, {}); size_of(x, 'record forged', 0, payer=by); return claimed
def ring_image(active): return b'\x04' + bytes(32) + RING_ID + b'\x00\x00' + bytes([active, RING_BUMP])
# (root_lag: how many roots the pool has made since the one a transaction names. None, but for a delivery that
# lands behind somebody else's leaf: the pool knows its earlier roots.)
root_lag = 0
t = Tree(); history = 0; changed = None; queue = 0; records_seen = []; roots = []; spent = {}; tags_seen = []; image = {}; reserve = {}; stage_rents = 0; opened_results = 0; checkpoints = 0; statements = 0
def tree_changed(x):
    """The pool keeps one root for each slot: a second change of the tree in a slot takes the place of the first."""
    global history, changed
    if changed != x['slot']: history += 1; changed = x['slot']
    roots.append(f32(t.root)); snapshot = (sn / f"{x['seq']:03}-{x['name']}.tree.bin").read_bytes(); assert len(snapshot) == 40080 and f32(t.root) in snapshot, f"{x['name']}: the tree account does not hold the root computed here"
# A market account, laid out as the program source states it.
AT = dict(config=8, version=264, phase=272, state=280, anchors=312, key=376, nonce=408, cipher=440, slot=664, created=672, opened=680, graduated=688, bump=696, lengths=697, creator=700, mint=732, name=764, symbol=796, link=806, end=1008)
for k, v in AT.items():
    if k != 'end': assert source.count(f'const P_{k.upper()}:usize={v};') == 1, f'the program source does not put {k} at {v}'
def put(img, at, value): img[at:at + len(value)] = value
def deposit_step(x, by, entries_want, bodies, token_market=None):
    """One ring deposit, read from its bytes alone: each entry names an asset, an amount, a hash of its owner and the
    hash its ring data commits to. Those and the ring are the leaf. `entries_want` are the notes it must make, and
    `bodies` the length of what each carries for its recipient."""
    name = x['name']; assert x['data'][:2] == bytes([2, 18]), f'{name}: the deposit door and the pool\'s ring_deposit'
    kinds, entries = read_deposit(x['data'][2:], name); assert len(entries) == len(entries_want) == len(bodies), f'{name}: one entry per note'
    for en, n, body in zip(entries, entries_want, bodies):
        assert (en['asset'], en['amount'], be(en['ring_data_hash'])) == ('sol' if n['asset'] == 'sol' else 'token', n['amount'], n['ring_data']), f'{name}: an entry'
        assert be(en['owner_utxo_hash']) == poseidon(wallets[n['owner']]['owner'], n['blinding']), f'{name}: the hidden owner of an entry'
        leaf = poseidon(3, 0, hash_bytes(n['asset_bytes']), en['amount'], 0, poseidon(be(en['ring_data_hash']), RING), be(en['owner_utxo_hash'])); assert leaf == n['hash'] and n['leaf'] == len(t.leaves), f'{name}: the leaf an entry makes'
        t.append(leaf); tags_seen.append(en['tag']); assert be(en['tag']) < R and en['tag'] not in key.values(), f'{name}: a tag that names nobody'
        if body: assert en['key'][0] == 4 and en['key'] not in [w['viewing'] for w in wallets.values()] and len(en['ciphertext']) == body, f'{name}: a body of {body} bytes under a key of this deposit alone'
        else: assert (en['ciphertext'], en['salt']) == (b'', bytes(16)), f'{name}: no body'
    lamports = sum(n['amount'] for n in entries_want if n['asset'] == 'sol'); units = sum(n['amount'] for n in entries_want if n['asset'] != 'sol')
    head = [meta(tree, 0, 1), meta(key[by], 1, 1), meta(ring_account, 0, 0), meta(SPP, 0, 0)]; rest = {m[0] for m in x['metas'][4:]}
    assert x['metas'][:4] == head and custody.hex() in rest, f'{name}: the tree, the depositor as only signer, the ring\'s address unsigned, the pool, custody'
    if units: assert token_market and {MINT[token_market].hex(), creator_tokens[token_market].hex(), vault[token_market].hex(), TOKEN.hex()} <= rest and kinds == [('sol', None), ('token', bump_of([b'spl_asset_vault', MINT[token_market]], SPP))], f'{name}: the token accounts'
    else: assert kinds == [('sol', None)], f'{name}: lamports only'
    tree_changed(x)
    settled(x, {by: -lamports, 'custody': lamports}, {f'creator_tokens_{token_market}': tokens[f'creator_tokens_{token_market}'] - units, f'vault_{token_market}': tokens[f'vault_{token_market}'] + units} if units else None)
    size_of(x, 'public order' if entries_want[0]['what'] == 'order' else 'deposit', 0, payer=by)
def transact_step(x, door, payer, transact, spent_notes, made_notes, head_before, tail_after, stage_rent=0):
    """One ring transaction, read from its bytes: the nullifiers of the notes it spends against a root of the pool, the
    notes it makes, one nullifier record per input, the outputs appended. `head_before` and `tail_after` are the
    accounts a door adds around the pool's own."""
    global queue
    name = x['name']; rail = 'anonymous' if door == 'plain' else 'owner_signed'
    assert (transact['expiry'], transact['rail'], transact['data_hash'], transact['ring_data_hash']) == (EXPIRY, rail, None, None), f'{name}: expiry and rail; no data of the transaction as a whole'
    assert transact['shape'][0] == len(spent_notes) and transact['shape'][1] >= len(made_notes) and transact['shape'] in ((1, 2, 3), (2, 4, 3), (3, 4, 3)), f'{name}: the shape of the proof'
    assert rail != 'anonymous' or transact['default_owner'] == (0, bytes(32)), f'{name}: an anonymous spend of ring notes publishes no owner'
    assert [i for i, _ in transact['inputs']] == [f32(n['nullifier']) for n in spent_notes] and all(j == 0 for _, j in transact['inputs']) and transact['roots'] == [(history - root_lag, 0)], f'{name}: the nullifiers of the notes it spends, against the newest root, or the root so many before it'
    assert [o['hash'] for o in transact['outputs']] == [f32(n['hash']) for n in made_notes] and [n['leaf'] for n in made_notes] == list(range(len(t.leaves), len(t.leaves) + len(made_notes))), f'{name}: the notes it makes, as the next leaves'
    assert transact['viewing_key'][0] == 4 and transact['viewing_key'] not in [w['viewing'] for w in wallets.values()], f'{name}: a viewing key of the transaction alone'
    for o, n in zip(transact['outputs'], made_notes):
        # A plain note travels as 82 bytes; an order note as 82 and one record: its tag, its length and the 25 bytes of the terms.
        assert o['scheme'] == 4 and len(o['ciphertext']) == (82 + 3 + 25 if n['what'] == 'order' else 82), f'{name}: a body of the ring scheme, of the length of what it carries'
        assert o['key'] == transact['viewing_key'] and o['tag'] not in key.values() and be(o['tag']) < R, f'{name}: a tag and a body that do not name the owner'
        tags_seen.append(o['tag'])
    for n in spent_notes: assert n['leaf'] < len(t.leaves) and n['leaf'] not in spent, f"{name}: spends a note that is in the tree and unspent (leaf {n['leaf']})"; spent[n['leaf']] = name
    records = [pda([b'nullifier', tree, f32(n['nullifier'])], SPP) for n in spent_notes]
    pool = [meta(key[payer], 1, 1), meta(tree, 0, 1), meta(SPP, 0, 0), meta(SYSTEM, 0, 0), meta(ring_account, 0, 0), meta(tree, 0, 1)] + [meta(k, 0, 1) for k in records]
    assert x['metas'] == on_the_wire(head_before + pool + tail_after), f'{name}: the account list'
    mine = [r for r in rec if r[0] == name]; assert len(mine) == len(spent_notes), f'{name}: one nullifier record per input'
    for j, r in enumerate(mine):
        queue += 1; records_seen.append([name, str(j)])
        assert r[1:5] == [str(j), records[j].hex(), f32(spent_notes[j]['nullifier']).hex(), str(RECORD_RENT)] and bytes.fromhex(r[5]) == b'\x08' + queue.to_bytes(8, 'little') + bytes(2), f'{name}: nullifier record {j}'
    for n in made_notes: t.append(n['hash'])
    tree_changed(x); settled(x, {payer: stage_rent - FEE, 'tree': FEE - len(spent_notes) * RECORD_RENT})

# ----- stages -----
stages = []       # the stages that are open, in the order they were opened
never_made = {}   # the doors that failed with their payload on them, each with the notes its pool transaction would have made
def stage_begin(prefix, owner, last=None):
    """A stage is opened with the first chunk of its payload, at the program address of its owner and the SHA-256
    digest of the whole, and its owner pays its rent. `last` is the last slot it may be used in: 32 slots after the
    slot its owner knew of when she made it. The program takes it only while that slot is ahead, and at most 32
    slots ahead."""
    global stage_rents
    x = take(f'{prefix}.begin', owner); d = x['data']; slot = x['slot']; assert d[0] == 5 and len(d) >= 43, f'{prefix}: stage begin'
    digest = d[1:33]; expiry = num(d[33:41]); length = num(d[41:43]); stage = pda([STAGE_SEED, key[owner], digest], RING_ID)
    assert last in (None, expiry) and slot < expiry <= slot + 32 and 256 < length <= LARGEST and len(d) - 43 == min(900, length), f'{prefix}: a stage of at most 32 slots, opened with its first chunk while its last slot is ahead'
    assert x['metas'] == [meta(key[owner], 1, 1), meta(stage, 0, 1), meta(SYSTEM, 0, 0)], f'{prefix}: the stage is at the address of its owner and its digest'
    settled(x, {owner: -rent(84 + length)}); size_of(x, 'stage begin', 0, payer=owner); stage_rents += rent(84 + length)
    s = dict(prefix=prefix, key=stage, owner=owner, digest=digest, length=length, payload=d[43:], rent=rent(84 + length), metas=x['metas'][:2], instructions=1, last=expiry, begun=slot); stages.append(s); return s
def stage_writes(s):
    writes = 0
    while len(s['payload']) < s['length']:
        y = take(f"{s['prefix']}.write{writes}", s['owner']); w = y['data']
        assert w[0] == 6 and w[1:33] == s['digest'] and num(w[33:35]) == len(s['payload']) and 1 <= len(w) - 35 <= 900 and y['metas'] == s['metas'], f"{s['prefix']}: the next chunk, in order"
        s['payload'] += w[35:]; settled(y, {}); size_of(y, 'stage write', 0, payer=s['owner']); writes += 1; s['instructions'] += 1
    assert len(s['payload']) == s['length'] and sha(s['payload']) == s['digest'], f"{s['prefix']}: what is staged is what the stage is named for"
def exported(work, name, count):
    """A proof the circuit tool made in a work folder: 256 bytes and the statement, as exported for the program; the
    exported key is the key inside the program, and the tool reported the proof as verified."""
    folder = wk / work / f'{name}.export'; assert (folder / 'instruction_data.bin').is_file() and (e / f'verify-{work}-{name}.txt').is_file(), f'{work}/{name}: no proof of that name was left in that work folder'; w = (folder / 'instruction_data.bin').read_bytes(); assert len(w) == 256 + 32 * count, f'{work}/{name}: a proof and {count} fields'
    assert (folder / 'verifying_key.solana.bin').read_bytes() == (market_vk if count == 33 else refund_vk), f'{work}/{name}: the exported key is not the key inside the program'
    assert 'Proof verified' in (e / f'verify-{work}-{name}.txt').read_text(), f'{work}/{name}: the circuit tool did not report its proof as verified'
    assert not (wk / work / f'{name}.json').exists(), f'{work}/{name}: the witness was kept'
    return w[:256], [w[256 + 32 * i:288 + 32 * i] for i in range(count)]

# ----- the service's policy, as this checker states it -----
# The service holds the master secret and what it was told: the shielded addresses given to it and the payments
# asked for, both kept in its work folder. Everything else it reads from the ledger whenever it works.
#   It knows an address if it is the platform's, if somebody gave it, or if a public order on the ledger names it.
#   It can read an order if the order's note is unspent, the order's market was created before the order was made,
#   and it knows the address the order pays.
#   It runs a market if the pool key the master gives for the market's state opens the market's account.
#   A turn: it is told the newest slot the ledger has confirmed. First the payments asked for, in the order they
#   were asked: one is dropped if its market is not one the service runs, if nothing is owed, if less than the
#   least fee is owed, or if the service does not know the address to pay; the first that is not dropped is
#   delivered, and the turn ends. Otherwise the orders it can read, oldest first: the first one of a market it
#   runs that the rules accept now, in the window from the slot it was told to 32 slots on or to the order's last
#   slot, with a fee of at least the least fee, is filled, and the turn ends. An order whose fill cannot be built
#   is set aside for as long as the process lives. Otherwise the orders it can read whose last slot is before the
#   slot it was told, oldest first, of whatever market and whoever runs that market: the first whose refund can be
#   built is paid back, whole, to the address it names, and the turn ends. An order whose refund cannot be built is
#   kept back for as long as the process lives, and the turn goes on to the next. A turn that delivers nothing is
#   idle.
#   A delivery is one transaction the service signs with its own wallet: the market door or the refund door, with
#   its payload. It lands whole or not at all. The service opens no stage and has none to take back.
#   It hands the transaction to its node, which runs it once against what the ledger has confirmed: if it fails
#   there, it is not sent, and the turn ends with that. If the node takes it, the service waits: until the ledger
#   has confirmed the transaction; or until the newest confirmed slot is past the window of the delivery; or until
#   the market's account is no longer what it was when the transaction was handed in.
#   (A refund has no window of its own on the ledger. The service waits for it 32 slots from the slot it was told,
#   and watches no account: a refund does not depend on what a market has become.)
#   The tree it proves against is the tree the pool recorded: every change, whoever asked the pool for it. It names
#   the place the root of that tree has among the roots the ledger keeps: the newest, unless a leaf of somebody else
#   has landed since it read the ledger.
#   That a note was never spent it takes from an indexer, if it was given one and what the indexer says holds
#   against the ledger; otherwise from the first tree of spent notes, and it says in its turn that it did.
#   It keeps a record of every block that held something for it, and a later life reads the ledger from there.
#   What it shows the public of a market it runs is the market as it stood at the last slot that is a multiple of
#   its step, or as it was opened if that was later; rounded down to its digits, if it has any. A quote is the fill
#   of an order without a limit against what is shown, by the rules of the launch profile.
vec = lambda s: [s['base'], s['quote'], s['platform'], s['creator']]
def price_of(side, d, held):
    """The least limit a buy accepts and the greatest a sale accepts: the price it is filled at, rounded to the unit."""
    return -(-(held - d['change']) * PRICE_UNIT // d['out']) if side == SIDE_BUY else d['out'] * PRICE_UNIT // held
state = {}; version = {}; created_at = {}; supplied = set(); orders = {}; order_count = 0; files = {}; procs = {}; prepared = {}; outcome = {}; pending = {}; lost_once = []; behind = []; proofs_counted = set(); answers = 0; set_asides = {}; left = {}; lost = {}; deliveries = []
kept_backs = {}           # by copy: the orders it kept back, once for every life that found out
refunds_by_service = []   # the refund doors the service's wallet signed: the order, the slot it was told, the slot it landed in
tried = {}   # what a stranger tried with somebody's door before it was delivered: by market for an opening, by order for a refund
outside = []; forged = {}   # what a stranger did at the pool itself: the deposits that made a leaf, and the leaves he only claimed
def as_tried(door, about, kind, signer):
    """What the stranger sent is the door that was then delivered, with his wallet in the place of its signer's and
    one thing changed. Unchanged, an opening fails because he did not create the market. Cut off after the proof,
    padded beyond the largest payload, or with one account fewer than the smallest door has, a door fails for its
    shape, before the program reads anything else: 7430 for a market door, 7440 for a refund door. Each was sent
    before the door it was made from."""
    head, least, shape = (1 + 433, 7, 7430) if kind == 'market' else (73, 6, 7440)
    his = [[key['stranger'].hex() if k == key[signer].hex() else k, sg, w] for k, sg, w in door['metas']]; assert his != door['metas'] and len(door['metas']) >= least, f"{door['name']}: the door of {signer}"
    for what, r in tried.pop(about, []):
        data, metas, code = {"his_wallet_in_the_signer's_place": (door['data'], his, 7433), 'cut_off_after_the_proof': (door['data'][:head + 256], his, shape),
                             'a_payload_one_byte_longer_than_the_largest': (door['data'] + bytes(head + LARGEST + 1 - len(door['data'])), his, shape), 'one_account_fewer_than_a_door_has': (door['data'], his[:least - 1], shape)}[what]
        assert r['data'] == data and r['metas'] == metas and r['slot'] < door['slot'] and FAILED[r['name']] == f'Err(Custom({code}))', f"{r['name']}: the door of {about} as it was delivered, {what}, from the stranger's wallet, before it was delivered"
        assert (head + 256 < len(data) <= head + LARGEST and len(metas) >= least) == (code == 7433) and (code != 7433 or kind == 'market'), f"{r['name']}: why the program refused it"
copies = {}  # the deliveries of the service that somebody else delivered, by the turn they were made in
# A copy that began with the tree as the ledger held it knows nothing of what came before: `since` is how many
# instructions of the run had counted when it began. A copy that read the ledger from the first slot of the run
# began at none.
def since(p): return files[procs[p]['work']].get('since', 0)
def listed(p, m): return m in created_at and created_at[m] >= since(p)
def known(p): return {'platform'} | set(files[procs[p]['work']]['addresses']) | {o['maker'] for o in orders.values() if o['way'] == 'public' and o['seq'] >= since(p) and listed(p, o['market'])}
def book(p):
    k = known(p); return sorted((o for o in orders.values() if o['spent_by'] is None and o['maker'] in k and o['seq'] >= since(p) and listed(p, o['market']) and created_at[o['market']] < o['seq']), key=lambda o: o['seq'])
def unread(p): return [o for o in orders.values() if o['way'] == 'hidden' and o['maker'] not in known(p) and o['seq'] >= since(p)]
def serves(m): return version.get(m, 0) >= 1 and num(image[m][AT['key']:AT['nonce']]) == key_commitment(service_key(m, version[m]))
def fill_of(o, slot):
    """What filling an order in this slot comes to by the rules of the launch profile, if they accept it; and if
    they do not, whether the order has lapsed or the rules refuse it."""
    last = min(slot + 32, o['last_slot'])
    if slot > o['last_slot']: return 'lapsed'
    try: n, d = (buy if o['side'] == SIDE_BUY else sell)(state[o['market']], BPS[o['market']], o['held'], o['limit'], o['last_slot'], last)
    except Refused: return 'refused by the rules'
    return n, d, [slot, last]
def keys_of(m): return dict(key=service_key(m, version[m] + 1), key_before=service_key(m, version[m]) if version[m] else None)
def decide(p, slot, turn):
    """One turn: what the service drops, and the one thing it delivers, with the state of the market it saw when
    it decided."""
    proc = procs[p]; f = files[proc['work']]; parts = []; left[turn] = {}
    assert not any(s['owner'] == 'service' for s in stages), f'{turn}: the service owns a stage'
    while f['claims']:
        m, who = f['claims'][0]
        why = 'not_open' if not serves(m) else 'nothing_owed' if state[m][who] == 0 else 'too_little' if state[m][who] < LEAST_FEE else 'no_address' if who not in known(p) else None
        if why is None:
            return parts, dict(kind='claim', m=m, leaves=len(t.leaves), spends=[f32(n['nullifier']).hex() for n in reserve[m]], tells=f'pays {who} of {m}', delivery=f'claim-{MINT[m][:4].hex()}-{who}-v{version[m]}-s{slot}', seen=image[m][AT['state']:AT['anchors']],
                               row=dict(op=CLAIM_PLATFORM if who == 'platform' else CLAIM_CREATOR, old=state[m], new=dict(state[m], **{who: 0}), version=version[m], window=[slot, slot + 32], paid=state[m][who], change=0, payee=who, order=None, **keys_of(m)))
        f['claims'].pop(0); parts.append(f'{why}={who}')
    for o in book(p):
        m = o['market']
        if o['name'] in proc['set_aside'] or not serves(m): left[turn][o['name']] = 'set aside' if o['name'] in proc['set_aside'] else 'a market it does not run'; continue
        got = fill_of(o, slot)
        if isinstance(got, str) or got[1]['fee'] < LEAST_FEE: left[turn][o['name']] = got if isinstance(got, str) else 'a fee below the least'; continue
        # Nothing can be encrypted to the address this order pays: its fill cannot be built.
        if o['maker'] == 'dead_end': proc['set_aside'].add(o['name']); set_asides[p] = set_asides.get(p, 0) + 1; parts.append(f"set_aside={o['leaf']}"); left[turn][o['name']] = 'set aside'; continue
        n, dd, window = got
        return parts, dict(kind='fill', m=m, leaves=len(t.leaves), spends=[f32(n['nullifier']).hex() for n in reserve[m] + [by_leaf[o['leaf']]]], tells=f"fills {o['name']}", delivery=f"fill-{o['leaf']}-v{version[m]}-s{slot}", seen=image[m][AT['state']:AT['anchors']],
                           row=dict(op=BUY if o['side'] == SIDE_BUY else SELL, old=state[m], new=n, version=version[m], window=window, paid=dd['out'], change=dd['change'], payee=o['maker'], order=o, **keys_of(m)))
    # Nothing to pay and nothing to fill: the orders it can read whose last slot has passed, oldest first. No key
    # of a market is needed for a refund, so it does not matter whose market it is.
    for o in book(p):
        if slot <= o['last_slot']: continue
        if o['name'] in proc['kept_back']: left[turn][o['name']] = 'kept back'; continue
        # Nothing can be encrypted to the address this order pays: its refund cannot be built.
        if o['maker'] == 'dead_end': proc['kept_back'].add(o['name']); kept_backs.setdefault(p, []).append(o['name']); parts.append(f"kept_back={o['leaf']}"); left[turn][o['name']] = 'kept back'; continue
        del left[turn][o['name']]
        return parts, dict(kind='refund', m=o['market'], leaves=len(t.leaves), spends=[f32(by_leaf[o['leaf']]['nullifier']).hex()], tells=f"pays back {o['name']}", delivery=f"refund-{o['leaf']}-s{slot}", row=dict(window=[slot, slot + 32], order=o))
    return parts + ['idle'], None
def status_of(p):
    proc = procs[p]
    return (f"STATUS read={cursor - since(p)} leaves={len(t.leaves)} markets={sum(listed(p, m) for m in created_at)} open={sum(serves(m) for m in created_at if listed(p, m))} orders={len(book(p))} unread={len(unread(p))} addresses={len(known(p))} "
            f"asked={len(files[proc['work']]['claims'])} set_aside={len(proc['set_aside'])} pool_proofs={proc['proofs']} wallet={balance['service']}")
# ----- what the public is shown -----
shown_log = {}   # by market: the slot and the state after every door that passed for it, its opening first
views_asked = []  # every question about what is shown that was answered with a view: the life, the market, the slot, the view, and whether the ledger had moved past it
def shown_state(phase, valuation):
    """The state a valuation stands for: on the curve, the point of the curve's product at which the price values the
    supply so; in the pool, the point of the product the pool began with. No fee ledger is in it."""
    product = (STEEPNESS + 1) * SUPPLY * END; most = 2**64 - 1
    if phase == CURVE:
        y = max(math.isqrt(valuation * (STEEPNESS + 1) * END), END); x = max(product // y, SUPPLY)
        return dict(base=min((x - SUPPLY) // STEEPNESS, most), quote=min((y - END) // STEEPNESS, most), platform=0, creator=0, phase=CURVE)
    base = (max(product // (STEEPNESS * GRADUATION + END), SUPPLY) - SUPPLY) // STEEPNESS; pool = base * GRADUATION
    quote = math.isqrt(valuation * pool // SUPPLY); return dict(base=min(pool if quote == 0 else pool // quote, most), quote=min(quote, most), platform=0, creator=0, phase=POOL)
def view_of(p, m, at):
    """What a life shows of a market when it stands at a slot: the state a quote is made from, and the valuation. The
    market as it stood at the last slot that is a multiple of the life's step, or as it was opened if that was
    later; as it is, if the life rounds to no digits, and otherwise the valuation rounded down to its digits and the
    state that valuation stands for. Nothing, for a market the service does not run."""
    proc = procs[p]; log = shown_log.get(m, [])
    if not listed(p, m) or not serves(m) or not log: return None
    edge = max(at // proc['step'] * proc['step'], log[0][0]); s = [st for sl, st in log if sl <= edge][-1]; x, y, _ = sides(s); exact = y * SUPPLY // x if x else 0
    behind = s != state[m]
    if proc['digits'] == 0: return dict(s), exact, behind
    unit = 1
    while exact // unit >= 10 ** proc['digits']: unit *= 10
    return shown_state(s['phase'], exact - exact % unit), exact - exact % unit, behind
def quote_of(p, m, side, amount, at):
    # A side that is neither, or an amount that is no number: no question, whatever the market. The ledger is not read for it.
    if side not in ('1', '2') or not amount.isdigit() or int(amount) >= 1 << 64: return 'NO-QUOTE not_a_question'
    side = int(side); amount = int(amount); v = view_of(p, m, at)
    if v is None: return 'NO-QUOTE not_open'
    try: n, d = (buy if side == SIDE_BUY else sell)(v[0], BPS[m], amount)
    except Refused: return 'NO-QUOTE not_fillable'
    if d['fee'] < LEAST_FEE: return 'NO-QUOTE too_small'
    return f"QUOTE out={d['out']} fee={d['fee']} price={price_of(side, d, amount)} change={d['change']} graduates={int(n['phase'] != v[0]['phase'])}"
def market_of(p, m, at):
    if not listed(p, m): return 'NO-MARKET no_such_market'
    v = view_of(p, m, at)
    if v is None: return 'NO-MARKET not_open'
    views_asked.append((p, m, at, v[1], v[2]))
    return f"MARKET slot={at // procs[p]['step'] * procs[p]['step']} phase={'curve' if v[0]['phase'] == CURVE else 'pool'} valuation={v[1]}"
def register_of(p, who):
    if who not in PEOPLE: return 'NOT-AN-ADDRESS'
    before = known(p); waiting = [o for o in orders.values() if o['way'] == 'hidden' and o['maker'] == who and who not in before]
    if who not in before: files[procs[p]['work']]['addresses'].append(who)
    return f"REGISTERED orders_read={sum(1 for o in waiting if o['spent_by'] is None and created_at[o['market']] < o['seq'])}"
def claim_of(p, m, who):
    if who not in ('platform', 'creator'): return 'NO-SUCH-LEDGER'
    if not listed(p, m): return 'NO-SUCH-MARKET'
    f = files[procs[p]['work']]
    if (m, who) in f['claims']: return 'ASKED-BEFORE'
    f['claims'].append((m, who)); return 'QUEUED'
def opening_of(p, m, slot):
    if not listed(p, m): return 'NOT-READY no_such_market'
    if version[m] != 0: return 'NOT-READY the_market_is_open'
    if m not in supplied: return 'NOT-READY the_two_notes_the_market_was_created_for_are_not_on_the_ledger,_or_not_readable'
    procs[p]['proofs'] += 1; procs[p]['life']['trees'].append(len(t.leaves)); prepared.setdefault(m, {})[slot] = procs[p]['work']; return 'OPENING 1'

# ----- a transition through the market door -----
def statement_of(img, fresh, tr):
    """The statement as the program writes it: what the account holds, what the pool transaction is, what is new."""
    stored_version = num(img[AT['version']:AT['phase']]); stored_phase = num(img[AT['phase']:AT['state']])
    return ([img[AT['config'] + 32 * i:AT['config'] + 32 * i + 32] for i in range(8)] + [img[AT['state']:AT['anchors']], fresh[:32], le32(stored_phase), le32(fresh[32]), le32(stored_version), le32(num(fresh[33:41])), le32(num(fresh[41:49])),
             img[AT['anchors']:AT['anchors'] + 32], img[AT['anchors'] + 32:AT['key']], tr['outputs'][0]['hash'][::-1], tr['outputs'][1]['hash'][::-1], tr['private_tx_hash'][::-1], img[AT['key']:AT['nonce']], fresh[49:81]] + [fresh[81 + 32 * i:113 + 32 * i] for i in range(11)])
def pool_metas(payer, tr):
    """The pool's accounts of a ring transaction as its SDK lists them: whoever pays, the tree the notes go to, the
    pool, the system program, the ring's address, the tree the notes come from, and one nullifier record an input."""
    return [meta(key[payer], 1, 1), meta(tree, 0, 1), meta(SPP, 0, 0), meta(SYSTEM, 0, 0), meta(ring_account, 0, 0), meta(tree, 0, 1)] + [meta(pda([b'nullifier', tree, i], SPP), 0, 1) for i, _ in tr['inputs']]
def failed_door(r, m, payer, window, proof):
    """A market door that failed on the ledger with its payload on it. What it carried is public all the same: it
    is the door of this market, paid for by `payer`, with this proof and this window. Returns what is new of its
    statement and its pool transaction."""
    d = r['data']; assert d[0] == MARKET_DOOR + WITH_PAYLOAD and 1 + 433 + 256 < len(d) <= 1 + 433 + LARGEST, f"{r['name']}: a market door with its payload"
    fresh = d[1:434]; payload = d[434:]; tr = read_transact(payload[256:], r['name'])
    assert payload[:256] == proof and [num(fresh[33:41]), num(fresh[41:49])] == window, f"{r['name']}: the proof the circuit tool made, for the window it was made for"
    assert r['metas'] == on_the_wire([meta(market_address[m], 0, 1)] + pool_metas(payer, tr) + [meta(market_address[m], 0, 0)]), f"{r['name']}: for this market, paid by {payer}"
    never_made[r['name']] = [o['hash'] for o in tr['outputs']]; return fresh, tr
def market_door(name, payer, m, s, row, proven):
    """The market door, read from its bytes: the statement the program writes, the pool transaction, the checkpoint,
    what was paid, and the market account that follows. `s` is the stage its payload is in, or nothing for a door
    that carries its payload. The slot is the one its transaction landed in: the clock the program read."""
    global checkpoints, statements, opened_results
    x = take(name, payer); slot = x['slot']; d = x['data']
    if s is None:
        assert d[0] == MARKET_DOOR + WITH_PAYLOAD and 1 + 433 + 256 < len(d) <= 1 + 433 + LARGEST, f'{name}: the market door, with its payload: more than a proof, at most the largest'; fresh = d[1:434]; payload = d[434:]
    else:
        assert d[0] == MARKET_DOOR and d[1:33] == s['digest'] and len(d) == 33 + 433, f'{name}: the market door, for this stage'; assert slot <= s['last'], f'{name}: lands while its stage is good'; fresh = d[33:]; payload = s['payload']
    proof, public = proven; assert payload[:256] == proof, f'{name}: the proof it comes with is the one the circuit tool made'
    assert (sn / f"{x['seq']:03}-{name}.payload.bin").read_bytes() == payload, f'{name}: the payload file is not what the door came with'
    tr = read_transact(payload[256:], name); img = image[m]; stored_version = num(img[AT['version']:AT['phase']]); stored_phase = num(img[AT['phase']:AT['state']])
    assert statement_of(img, fresh, tr) == public, f'{name}: the statement the program writes from its account, the pool transaction and the instruction is not the one that was proven'; statements += 1
    # The program's own rules: the opening is its creator's, the clock is inside the window, the phase is one of two.
    first, last = num(fresh[33:41]), num(fresh[41:49]); assert stored_version == row['version'] == version[m] and [first, last] == row['window'] and first <= slot <= last and last - first <= 32 and fresh[32] in (0, 1), f'{name}: version and window'
    assert stored_version > 0 or img[AT['creator']:AT['mint']] == key[payer], f'{name}: an opening delivered by somebody else'
    # What the transaction spends and makes: the market's two reserve notes and, for a fill, the order.
    ins = list(reserve[m]); outs = made[name]; o = row['order']
    if o: ins.append(by_leaf[o['leaf']]); assert slot <= last <= o['last_slot'] and o['spent_by'] is None, f'{name}: lands no later than the last slot of its order'
    transact_step(x, 'market', payer, tr, ins, outs, [meta(market_address[m], 0, 1)], [meta(market_address[m], 0, 0)] + ([meta(s['key'], 0, 1)] if s else []), s['rent'] if s else 0)
    if s: stages.remove(s)
    # The checkpoint: the key that opens it is the one the statement commits to; what it opens to is accepted only
    # because it recomputes the state hash and both reserve notes; and it is the state computed here.
    k = row['key']; nonce = num(public[19]); cfg = [num(v) for v in public[:8]]; assert key_commitment(k) == num(public[21]), f'{name}: the pool key is not the one the statement commits to'
    assert num(public[20]) == (key_commitment(row['key_before']) if row['version'] else 0), f'{name}: the key commitment before'
    plain = [(num(v) - pad(k, nonce, i)) % R for i, v in enumerate(public[22:29])]; new = plain[:4]; assert new == vec(row['new']), f'{name}: the reserves and ledgers the checkpoint opens to are not the ones computed here: {new} / {vec(row["new"])}'
    assert state_hash(cfg, new, num(public[11]), row['version'] + 1, plain[4], num(public[21])) == num(public[9]) and [num(public[10]), num(public[11])] == [row['old']['phase'], row['new']['phase']], f'{name}: the state hash of what the checkpoint opens to'
    owner = wallets[f'market_{m}']['owner']; want = [commitment(owner, MINT[m], new[0], plain[5]), commitment(owner, SOL, new[1] + new[2] + new[3] + DUST, plain[6])]
    assert want == [num(public[17]), num(public[18])] == [outs[0]['hash'], outs[1]['hash']] and [n['blinding'] for n in outs[:2]] == plain[5:7] and [(n['what'], n['owner']) for n in outs[:2]] == [('reserve', f'market_{m}')] * 2, f'{name}: the two reserve notes the checkpoint opens to'
    assert [num(public[15]), num(public[16])] == [reserve[m][0]['hash'], reserve[m][1]['hash']], f'{name}: the reserve notes before'
    wrong = [(num(v) - pad(k + 1, nonce, i)) % R for i, v in enumerate(public[22:29])]; assert wrong[:4] != new, f'{name}: another key opens the same numbers'; checkpoints += 1
    # What was paid, for the one who was paid: the amount and the blinding of the note, sealed with the blinding of
    # the order note for a fill and with the next pool key for a payment of fees. An opening pays nobody.
    sealed = [num(v) for v in public[29:33]]
    if row['op'] == OPEN: assert sealed == [0] * 4 and len(outs) == 2, f'{name}: an opening pays nobody'
    else:
        secret = by_leaf[o['leaf']]['blinding'] if o else k; payee = wallets[row['payee']]; asset = MINT[m] if row['op'] == BUY else SOL
        got = [(v - result_pad(secret, nonce, i)) % R for i, v in enumerate(sealed)]
        assert got[0] == row['paid'] and got[2] == row['change'] and (got[3] == 0) == (row['change'] == 0), f'{name}: what the result opens to'
        notes_paid = [commitment(payee['owner'], asset, got[0], got[1])] + ([commitment(payee['owner'], SOL, got[2], got[3])] if got[2] else [])
        assert notes_paid == [n['hash'] for n in outs[2:]] and [n['owner'] for n in outs[2:]] == [row['payee']] * len(notes_paid) and [n['blinding'] for n in outs[2:]] == [got[1]] + ([got[3]] if got[2] else []), f'{name}: the note paid, from what the door published'
        assert [n['what'] for n in outs[2:]] == ['paid', 'change'][:len(notes_paid)], f'{name}: what the notes paid are'
        other = [(v - result_pad(secret + 1, nonce, i)) % R for i, v in enumerate(sealed)]; assert other[0] != row['paid'], f'{name}: another secret opens the same amount'; opened_results += 1
    # The account after: version + 1, the phase, the state hash, the new reserve notes, the key commitment, the
    # nonce, the ciphertext, the slot.
    after = bytearray(img); put(after, AT['version'], (stored_version + 1).to_bytes(8, 'little')); put(after, AT['phase'], fresh[32].to_bytes(8, 'little')); put(after, AT['state'], public[9]); put(after, AT['anchors'], public[17] + public[18])
    put(after, AT['key'], public[21]); put(after, AT['nonce'], public[19]); put(after, AT['cipher'], b''.join(public[22:29])); put(after, AT['slot'], slot.to_bytes(8, 'little'))
    if stored_version == 0: put(after, AT['opened'], slot.to_bytes(8, 'little'))
    if fresh[32] != stored_phase: put(after, AT['graduated'], slot.to_bytes(8, 'little'))
    image[m] = bytes(after); assert (sn / f"{x['seq']:03}-{name}.market.bin").read_bytes() == image[m], f'{name}: the market account after'
    reserve[m] = outs[:2]; state[m] = dict(row['new']); version[m] += 1; shown_log.setdefault(m, []).append((slot, dict(state[m])))
    if o: o['spent_by'] = name
    size_of(x, 'market door, staged' if s else 'market door', 1, payer=payer, inputs=len(ins), outputs=len(outs), payload_bytes=len(payload), transactions=s['instructions'] + 1 if s else 1)
    deliveries.append(dict(name=name, by=payer, from_slot=row['window'][0], landed=slot, last=row['window'][1], staged=bool(s)))
def refund_statement(m, head, tr):
    """The statement of a refund as the program writes it: the address it would sign for, its own ring, the first
    slot, the pool transaction, and the encrypted result. `head` is the mint, the first slot and the result."""
    return limbs(market_address[m]) + [le32(RING), le32(num(head[32:40])), tr['private_tx_hash'][::-1], head[40:72]]
def refund_door(name, m, o, s, proven, payer='relayer'):
    """The refund door, read from its bytes. No market account is involved. `s` is the stage its payload is in, or
    nothing for a door that carries its payload. `payer` signs and pays: a relayer, for a maker who built the
    refund herself; or the service's own wallet, for a refund the service built."""
    global statements, opened_results
    x = take(name, payer); dd = x['data']; proof, public = proven
    if s is None:
        assert dd[0] == REFUND_DOOR + WITH_PAYLOAD and 73 + 256 < len(dd) <= 73 + LARGEST, f'{name}: the refund door, with its payload'; head = dd[1:73]; payload = dd[73:]
    else:
        assert dd[0] == REFUND_DOOR and dd[1:33] == s['digest'] and len(dd) == 105 and x['slot'] <= s['last'], f'{name}: the refund door, for this stage, while the stage is good'; head = dd[33:105]; payload = s['payload']
    # The order had lapsed when the door landed: the program's clock. (And when its maker staged it, if she did.)
    not_before = num(head[32:40]); assert head[:32] == MINT[m] and payload[:256] == proof and not_before == o['last_slot'] + 1 <= x['slot'], f'{name}: the mint of its market, the proof the circuit tool made, and the order has lapsed'
    assert s is None or not_before <= s['last'] - 32 <= s['begun'] < x['slot'], f'{name}: staged after the order had lapsed'
    assert (sn / f"{x['seq']:03}-{name}.payload.bin").read_bytes() == payload, f'{name}: the payload file is not what the door came with'
    tr = read_transact(payload[256:], name); assert refund_statement(m, head, tr) == public, f'{name}: the statement the program writes is not the one that was proven'; statements += 1
    spent_note = by_leaf[o['leaf']]; back, = made[name]; nonce = num(public[4])
    transact_step(x, 'refund', payer, tr, [spent_note], [back], [], [meta(market_address[m], 0, 0)] + ([meta(s['key'], 0, 1)] if s else []), s['rent'] if s else 0)
    if s: stages.remove(s)
    # Paid back whole, in the asset the order holds, to the address the order names; and its maker opens what was
    # paid with the blinding of her order note.
    blinding = (num(public[5]) - result_pad(spent_note['blinding'], nonce, 0)) % R
    assert (back['owner'], back['asset'], back['amount'], back['what'], back['blinding']) == (o['maker'], spent_note['asset'], spent_note['amount'], 'refund', blinding) and commitment(wallets[o['maker']]['owner'], spent_note['asset_bytes'], spent_note['amount'], blinding) == back['hash'], f'{name}: the note paid back'
    opened_results += 1; size_of(x, 'refund door, staged' if s else 'refund door', 1, payer=payer, payload_bytes=len(payload), transactions=s['instructions'] + 1 if s else 1)
def opening_row(m, window, k): return dict(op=OPEN, old=dict(base=0, quote=0, platform=0, creator=0, phase=CURVE), new=dict(FRESH), version=0, window=window, paid=0, change=0, payee=None, order=None, key=k, key_before=None)

# ----- the run, played again from the script -----
# Before anybody else moves: the program registers as a ring; the pool's governance activates the ring.
x = take('registration', 'platform'); assert x['data'] == b'\x01' and x['metas'] == [meta(key['platform'], 1, 1), meta(protocol_config, 0, 0), meta(ring_account, 0, 1), meta(SYSTEM, 0, 0), meta(SPP, 0, 0)], 'registration: the first instruction and its five accounts'
settled(x, {'platform': -RING_RENT, 'ring_account': RING_RENT}); size_of(x, 'registration', 0, payer='platform'); assert (sn / 'registration.ring.bin').read_bytes() == ring_image(0), 'the ring\'s account as registered: no authority, not active'
# The governance key signs and changes nothing of its own; as the one signer of its transaction it also pays for it,
# and whoever pays is written to.
x = take('activation', 'governance', SPP); assert x['data'] == bytes([11, 1, 0]) and x['metas'] == [meta(key['governance'], 1, 1), meta(protocol_config, 0, 0), meta(ring_account, 0, 1)], 'activation: the pool\'s own instruction, signed by its governance, the authority rail left off'
settled(x, {}); size_of(x, 'activation', 0, payer='governance'); assert (sn / 'activation.ring.bin').read_bytes() == ring_image(1), 'the ring\'s account once activated'
assert all(balance[w] + (RING_RENT if w == 'platform' else 0) + fees[w] == WALLET for w in ROLES) and fees['platform'] == fees['governance'] == SIGNATURE_FEE + 60 and sum(fees.values()) == 2 * (SIGNATURE_FEE + 60), 'every wallet starts with the same lamports'
assert [int(r[0]) for r in script] == list(range(len(script))) and [int(r[1]) for r in script] == sorted(int(r[1]) for r in script), 'script.tsv: in order'
by_name = {r[3]: r for r in script if r[2] in ('tick', 'clock')}
def said(row, want):
    global answers
    assert row[5] == want, f'script line {row[0]} ({row[2]} {row[3]} {row[4]}): the answer is {row[5]!r}; by the policy stated here it is {want!r}'; answers += 1
def told_of(row, d):
    """The slot a copy of the service was told when it was asked something that depends on the clock: the newest the
    ledger had confirmed. It is no older than anything that had landed, and no newer than what this run knew of
    when the line was written."""
    assert d.get('told', '').isdigit(), f'script line {row[0]}: it does not say which slot the service was told'
    told = int(d['told']); assert landing <= told <= int(row[1]), f'script line {row[0]}: the service was told slot {told}; the ledger was at {landing} or later'; return told
# ----- the door and the journal of each life of the service -----
# The service is asked at its door, and it keeps a journal: what it was asked and what it did, in the order it
# happened. For a life that works only when it is asked, the journal follows from the script, line by line, and
# is held to it here as the script is walked. A life that works by itself has turns nobody asked for. The test
# waits for each that the service writes down, and the script has a line for it where it happened: each is held
# against the policy at the slot it names, with what had landed by then. A turn of its own in which the service
# read nothing new and did nothing is not written down: the next turn that is says how many there were.
ASKED_AT = {'status': '/status', 'quote': '/quote', 'market': '/market', 'register': '/register', 'claim': '/claim', 'opening': '/opening'}; SIDE_WORD = {'1': 'buy', '2': 'sell'}
came_second = []    # the refunds makers sent after the service had paid their orders back
life_of = {}; door_lives = {}; door_how = {}; journal_slots = {}; own_turns = []; own_names = set(); quiet_turns = 0; journal_lines = 0; wrongs = []
lives = {}          # by copy: each life as it was started, with what its journal says of its record, and what is expected of its node's record
indexer_asked = []  # what the indexer of the run was asked, in order: what it did, and the nullifiers
past = []           # the deliveries proven against a tree that was no longer the ledger's newest when the service saw the ledger's
stopped_on_the_way = []; torn = {}; false_records = {}
# What is no question, and what the door answers to it: the status, and the one word.
WRONG = {'no_such_door': '404 NO-SUCH-DOOR', 'wrong_way_to_knock': '404 NO-SUCH-DOOR', 'not_http': '400 NOT-A-QUESTION', 'not_json': '400 NOT-A-QUESTION', 'not_an_object': '400 NOT-A-QUESTION',
         'body_in_pieces': '400 NOT-A-QUESTION', 'too_long': '413 NOT-A-QUESTION', 'head_too_long': '431 NOT-A-QUESTION', 'too_long_and_sent': '413 NOT-A-QUESTION', 'house_full': '503 NOT-NOW'}
def start_life(name, d):
    """A life begins: its part of the journal of its work folder, from its first line, which says where its door
    is, how it was started, how far its record reached and how many leaves the tree it read from it had."""
    global journal_lines
    assert set(d) == {'work', 'every', 'step', 'digits', 'indexer', 'from'} and all(d[k].isdigit() for k in ('every', 'step', 'digits', 'indexer')) and d['from'] in ('first', 'now') and int(d['step']) >= 1 and d['indexer'] in '01', f'{name}: how a life is started'
    n = life_of.get(name, 0); life_of[name] = n + 1; kept = c / 'work' / d['work'] / 'journal.tsv'; assert kept.is_file(), f"{d['work']}: this copy of the service left no journal"
    text = kept.read_text(); assert text.endswith('\n'), f"{d['work']}: the journal does not end with the end of a line"
    rows = [l.split('\t') for l in text.splitlines()]; assert all(len(r) == 4 and r[0] in ('start', 'asked', 'turn', 'flight', 'stop') and r[1].isdigit() for r in rows), f"{d['work']}: the lines of the journal"
    starts = [i for i, r in enumerate(rows) if r[0] == 'start']; assert starts[:1] == [0] and n < len(starts), f"{d['work']}: the journal has no life {n}"
    mine = rows[starts[n]:starts[n + 1] if n + 1 < len(starts) else len(rows)]; every, step, digits, indexer = (int(d[k]) for k in ('every', 'step', 'digits', 'indexer')); journal_lines += len(mine)
    first = re.fullmatch(r'door=127\.0\.0\.1:\d+ every=%d step=%d digits=%d indexer=%d record=(\d+) leaves=(\d+)' % (every, step, digits, indexer), mine[0][2]); assert first and mine[0][1] == '0' and mine[0][3] == '-', f'{name}: the first line of its journal: {mine[0]}'
    door_lives.setdefault(name, []).append([]); door_how.setdefault(name, []).append(' '.join(f'{k}={d[k]}' for k in ('every', 'step', 'digits', 'indexer', 'from'))); journal_slots.setdefault(name, []).extend(int(r[1]) for r in mine[1:])
    life = dict(n=n, record=int(first.group(1)), leaves=int(first.group(2)), torn=torn.pop(name, 0), trees=[], now=d['from'] == 'now'); lives.setdefault(name, []).append(life)
    # A copy that is told to begin with the tree as the ledger holds it, and has no record yet: what the ledger's tree
    # keeps to go on from, as this check has it at this moment, and how much of the run had counted.
    if life['now'] and n == 0: files[d['work']]['since'] = cursor; life['began'] = (len(t.leaves), f32(t.root), [f32(v) for v in t.frontier])
    return dict(work=d['work'], set_aside=set(), kept_back=set(), proofs=0, every=every, step=step, digits=digits, indexer=indexer, life=life, journal=mine, at=1, held=[], door=door_lives[name][-1], turned=None, born=None)
def journal_next(p, kind, slots, detail, answer, what):
    """The next line of a life's journal is this one, and the slot it names is one of `slots`: the first and the last
    it may be."""
    proc = procs[p]; assert proc['at'] < len(proc['journal']), f'{what}: the journal of {p} ends before it'
    k, s, dt, an = proc['journal'][proc['at']]; proc['at'] += 1; first, last = slots
    assert k == kind and an == answer and (dt == detail if isinstance(detail, str) else detail.fullmatch(dt) is not None) and first <= int(s) <= last, (f'{what}: the journal of {p} has {k} {s} {dt!r} {an!r}; '
        f'expected {kind} {detail if isinstance(detail, str) else detail.pattern!r} {answer!r} at ' + (f'slot {first}' if first == last else f'a slot from {first} to {last}'))
    return dt
def end_life(p, what):
    """A life ends: the script has accounted for every line of its journal."""
    proc = procs.pop(p); assert proc['at'] == len(proc['journal']) and not proc['held'], f"{what}: the journal of {p} holds lines the script does not account for: {proc['journal'][proc['at']:][:2]}"
def asked_at_door(row, p, kind, d, answer):
    """A question at the door that asks for no turn: what the door was asked, and the line the journal has for it.
    A question that was asked while a delivery was on its way stands in the journal behind that turn."""
    proc = procs[p]; told = int(d['told']) if 'told' in d else None
    if kind == 'status': members = {}; text = '/status'
    elif kind == 'quote': members = {'market': MINT[d['market']].hex(), 'side': SIDE_WORD.get(d['side'], d['side']), 'amount': d['amount']}; text = f"/quote market={members['market']} side={members['side']} amount={members['amount']}"
    elif kind == 'claim':
        # (A market the script does not know by name is 32 bytes that are no mint of this run: read from the journal.)
        members = {'market': MINT[d['market']].hex() if d['market'] in MINT else None, 'ledger': d['who']}
        text = f"/claim market={members['market']} ledger={members['ledger']}" if members['market'] else re.compile(r'/claim market=[0-9a-f]{64} ledger=' + re.escape(d['who']))
    elif kind == 'opening': members = {'market': MINT[d['market']].hex()}; text = f"/opening market={members['market']}"
    elif kind == 'market':
        members = {'market': MINT[d['market']].hex() if d['market'] in MINT else None}; text = f"/market market={members['market']}" if members['market'] else re.compile(r'/market market=[0-9a-f]{64}')
    else: members = None; text = re.compile(r'/register address=[0-9a-f]+')      # an address: read from the journal, and held to the keys of the role the script names where the door's record is read
    entry = dict(method='GET' if kind == 'status' else 'POST', path=ASKED_AT[kind], members=members, answer=answer, during=d.get('during'), who=d.get('who') if kind == 'register' else None, line=row[0])
    proc['door'].append(entry); expected = ((told, told) if told is not None else (landing, int(row[1])), text, answer, entry, f'script line {row[0]}')
    if 'during' in d: proc['held'].append(expected)
    else: journal_asked(p, expected)
def journal_asked(p, expected):
    slots, text, answer, entry, what = expected; entry['journal'] = journal_next(p, 'asked', slots, text, answer, what)
def stood(p, d):
    """The slot a life stood at when it answered the question that is accounted for next: the slot the line of its
    journal names. (A question asked during a delivery stands behind the line of that turn and behind what was
    asked before it.)"""
    proc = procs[p]; i = proc['at'] + (1 + len(proc['held']) if 'during' in d else 0); assert i < len(proc['journal']), f'the journal of {p} ends before a question the script has'; return int(proc['journal'][i][1])
def under_way(p, d):
    """A question that was asked while the delivery of a turn was on its way. The turn had decided before, and made
    its proofs: what the service knows when it answers is what it knew then, and the ledger as it is."""
    turn = by_name.get(d['during']); assert turn is not None, f"there is no turn {d['during']} for a question to be asked during"
    td = fields(turn[4]); assert td.get('by') == p and re.fullmatch(r'late_[1-9]', td.get('fate', '')) and td.get('told', '').isdigit() and landing <= int(td['told']), f"{d['during']}: a turn whose delivery was on its way for a while"
    if d['during'] not in pending:
        pending[d['during']] = (int(td['told']), decide(p, int(td['told']), d['during'])); assert pending[d['during']][1][1] is not None, f"{d['during']}: a turn that delivers"
        procs[p]['proofs'] += 1; proofs_counted.add(d['during'])
def asked_for_a_turn(p, name, answer):
    """A turn that was asked for at the door: the question stands in the door's record before whatever was asked
    while its delivery was on its way."""
    door = procs[p]['door']; at = next((i for i, x in enumerate(door) if x['during'] == name), len(door)); assert all(x['during'] == name for x in door[at:]), f'{name}: what was asked during it'
    door.insert(at, dict(method='POST', path='/work', members={}, answer=answer, during=None, who=None, line=name))
def journal_turn(p, name, told, parts, delivery, answer, hi, by='door'):
    """The lines a turn leaves in the journal. One, if it delivered nothing or its node refused what it handed in:
    the answer. Otherwise the line of the hand-in, then whatever was asked while the delivery was on its way, then
    the line of what became of it."""
    proc = procs[p]
    def turn_line(want):
        global quiet_turns
        assert proc['at'] < len(proc['journal']), f'{name}: the journal of {p} ends before it'; k, s, dt, an = proc['journal'][proc['at']]; proc['at'] += 1
        head = re.fullmatch(r'by=(door|clock) idle_before=(\d+)', dt)
        assert k == 'turn' and int(s) == told and head and head.group(1) == by and an == want, f'{name}: the journal of {p} has {k} {s} {dt!r} {an!r}; expected a turn at slot {told}, by the {by}, that says {want!r}'
        # The turns of its own the service did not write down: it works one only when the ledger has moved since
        # its last turn, so there is at most one for every slot between its last turn and this one. A life that
        # works only when it is asked has none; the first turn of a life has none before it.
        # A life that finds its record reads nothing new in its first turns: they are counted from the slot it was started at.
        quiet = int(head.group(2)); most = 0 if not proc['every'] else max(0, told - proc['born']) if proc['turned'] is None else max(0, told - proc['turned'] - 1)
        assert quiet <= most and (proc['turned'] is None or told >= proc['turned']), f"{name}: the journal of {p} says {quiet} turns of its own went before this one without anything to write down; between slot {proc['turned']} and slot {told} there is room for {most}"
        # And one at least, where three slots or more passed since its last turn: a life of this run that works by
        # itself looks at the ledger every 400 ms, and three slots take longer than that, however they are set.
        # (While a delivery is on its way it works no turn: the slots count from the one it heard the end of its last delivery in.)
        free = most if proc.get('flown') is None else min(most, max(0, told - proc['flown'] - 1))
        assert quiet >= 1 or free < 3 or proc['every'] > 400, f"{name}: the journal of {p} says no turn of its own went before this one; {free} slots passed since its last turn or the end of its last delivery, and it looks every {proc['every']} ms"
        quiet_turns += quiet; proc['turned'] = told
    if delivery is None: turn_line(answer); assert not proc['held'], f'{name}: something was asked during a turn that delivered nothing'; return
    turn_line(' '.join(parts + [f'handed_in={delivery}']))
    for expected in proc['held']: journal_asked(p, expected)
    # (A life that was stopped while its delivery was on its way wrote nothing after that.)
    if answer is None: proc['held'] = []; return
    # The line of what became of the delivery has the slot at which the service read the ledger again: if the
    # delivery landed, no slot before the one it landed in. (A service that took a transaction for landed when its
    # node had only processed it would read a ledger that has not confirmed it, and name an earlier slot.)
    lo = sent[-1]['slot'] if answer.endswith(f'delivered={delivery}') else told
    proc['held'] = []; journal_next(p, 'flight', (lo, hi), delivery, answer, name); proc['flown'] = int(proc['journal'][proc['at'] - 1][1])
for row in script:
    _, slot, kind, name, detail, answer = row; slot = int(slot); d = fields(detail); assert slot >= landing, f'script line {row[0]}: written at slot {slot}, before what had landed by then'
    if kind in ('kill', 'status', 'quote', 'market', 'register', 'claim', 'opening', 'tick', 'clock', 'wrong', 'stop'): assert (d.get('by') if kind in ('tick', 'clock') else name) in procs, f'script line {row[0]}: no such copy of the service is running'
    if kind == 'spawn':
        assert name not in procs and d.get('work') == f'service-{name}', f'{name}: started while it runs, or not as a copy is started'; files.setdefault(d['work'], dict(addresses=[], claims=[])); procs[name] = start_life(name, d); procs[name]['born'] = slot; said(row, 'READY')
    elif kind == 'kill': end_life(name, f'script line {row[0]}'); said(row, '-')
    elif kind == 'wrong':
        # ---- what is no question: the door answers it by itself, with the status that says why. The service's own
        # thread never hears of it, so its journal has no line for it: every line of the journal is accounted for
        # by another line of the script.
        assert set(d) == {'what'} and d['what'] in WRONG and d['what'] not in wrongs, f'script line {row[0]}: something that is no question, once'; wrongs.append(d['what']); said(row, WRONG[d['what']])
        procs[name]['door'].append(dict(method='!', path=d['what'], members=None, answer=WRONG[d['what']], during=None, who=None, line=row[0], wrong=True))
    elif kind == 'status': under_way(name, d) if 'during' in d else None; said(row, status_of(name)); asked_at_door(row, name, kind, d, answer)
    elif kind == 'quote': under_way(name, d) if 'during' in d else None; said(row, quote_of(name, d['market'], d['side'], d['amount'], stood(name, d))); asked_at_door(row, name, kind, d, answer)
    elif kind == 'market': under_way(name, d) if 'during' in d else None; said(row, market_of(name, d['market'], stood(name, d))); asked_at_door(row, name, kind, d, answer)
    elif kind == 'torn':
        # ---- the last line of a copy's record is cut off while the copy does not run: its next life finds a record
        # that ends in something which is no whole line.
        assert name not in procs and name in lives and name not in torn and d.get('bytes', '').isdigit() and 0 < int(d['bytes']) < 36, f'script line {row[0]}: a record is cut while its copy does not run'; torn[name] = 1; said(row, '-')
    elif kind == 'forge':
        # ---- a record is made that is not this ledger's: the record of a copy that ran, without one of its blocks.
        assert name not in procs and name not in lives and d.get('of') in lives and d.get('of') not in procs and d.get('without_the_block_of_slot', '').isdigit(), f'script line {row[0]}: a record made of the record of a copy that ran'
        false_records[name] = (d['of'], int(d['without_the_block_of_slot'])); said(row, '-')
    elif kind == 'stop':
        # ---- a copy started on a record that is not this ledger's is asked how it stands. It reads the ledger,
        # finds that the tree it read is not the ledger's, writes that into its journal and ends with 3. The
        # question gets no answer.
        proc = procs[name]; assert name in false_records and d == {'what': 'record'} and proc['at'] == 1, f'script line {row[0]}: the first question to a copy whose record is not this ledger\'s'
        proc['door'].append(dict(method='GET', path='/status', members={}, answer=None, during=None, who=None, line=row[0]))
        journal_next(name, 'stop', (landing, slot), 'record', 'the_tree_read_is_not_the_tree_of_the_ledger', f'script line {row[0]}'); end_life(name, f'script line {row[0]}'); said(row, '3')
    elif kind == 'refused':
        # ---- the service is started with a master secret file others can read: it ends with 2 before it does anything.
        assert name == 'open' and d == {'what': 'a_master_secret_file_others_can_read'}, f'script line {row[0]}: a start that is refused'
        assert (e / 'service-open.stderr.txt').is_file() and (c / 'work/service-open').is_dir(), f'script line {row[0]}: the start that was refused left nothing of what it said'
        assert 'can be read by others than its owner (its mode is 644)' in (e / 'service-open.stderr.txt').read_text() and [x.name for x in (c / 'work/service-open').iterdir()] == ['master.txt'], 'what the service says of a master secret file others can read, and that it wrote nothing'; said(row, '2')
    elif kind == 'register': said(row, register_of(name, d['who'])); asked_at_door(row, name, kind, d, answer)
    elif kind == 'claim': said(row, claim_of(name, d['market'], d['who'])); asked_at_door(row, name, kind, d, answer)
    elif kind == 'opening': said(row, opening_of(name, d['market'], told_of(row, d))); asked_at_door(row, name, kind, d, answer)
    elif kind == 'create':
        # ---- a market is created: the data is the fee tier, the creator's owner hash, the state the market will be
        # opened from and the two notes its creator deposits, then the name, the symbol and the link.
        m = d['market']; x = take(name, 'creator'); slot = x['slot']; assert name == f'create_{m}' and m in LABELS and m not in created_at, f'{name}: a market of this run, created once'; _, bps, _, title, symbol, link = MARKETS[LABELS.index(m)]; supply, lamport = made[f'supply_{m}']
        assert (supply['what'], lamport['what'], supply['amount'], lamport['amount'], supply['asset'], lamport['asset'], supply['owner'], lamport['owner']) == ('supply', 'lamport', SUPPLY, DUST, m, 'sol', f'market_{m}', f'market_{m}'), f'{m}: the whole supply and one lamport, for the market\'s address'
        # The state a market is created in is the one anybody can name: nothing in it, no key, and a salt of zero.
        nothing = le32(state_hash([num(v) for v in config_of(m)], [0] * 4, CURVE, 0, 0, 0))
        want_data = bytes([4]) + bps.to_bytes(2, 'little') + le32(wallets['creator']['owner']) + nothing + le32(supply['hash']) + le32(lamport['hash']) + bytes([len(title), len(symbol), len(link)]) + title.encode() + symbol.encode() + link.encode()
        assert x['data'] == want_data and x['metas'] == [meta(market_address[m], 0, 1), meta(key['creator'], 1, 1), meta(MINT[m], 0, 1), meta(TOKEN, 0, 0), meta(SYSTEM, 0, 0)], f'{m}: the create instruction'
        img = bytearray(1008); put(img, 0, b'GHOSTMK5'); put(img, AT['config'], b''.join(config_of(m))); put(img, AT['state'], nothing); put(img, AT['anchors'], le32(supply['hash']) + le32(lamport['hash']))
        put(img, AT['created'], slot.to_bytes(8, 'little')); img[AT['bump']] = market_bump[m]; put(img, AT['lengths'], bytes([len(title), len(symbol), len(link)])); put(img, AT['creator'], key['creator']); put(img, AT['mint'], MINT[m])
        put(img, AT['name'], title.encode()); put(img, AT['symbol'], symbol.encode()); put(img, AT['link'], link.encode()); image[m] = bytes(img)
        assert (sn / f"{x['seq']:03}-{name}.market.bin").read_bytes() == image[m], f'{m}: the market account as created'
        settled(x, {'creator': -MARKET_RENT, f'market_{m}': MARKET_RENT}); size_of(x, 'create market', 0, payer='creator'); reserve[m] = [supply, lamport]; created_at[m] = x['seq']; version[m] = 0; said(row, '-')
    elif kind == 'supply':
        m = d['market']; assert m in created_at and m not in supplied, f'{name}: after the creation, once'; deposit_step(take(name, 'creator'), 'creator', made[name], [32, 32], m); supplied.add(m); said(row, '-')
    elif kind == 'fund':
        n, = made[name]; assert (n['owner'], n['amount'], n['asset'], n['what']) == (d['to'], int(d['amount']), 'sol', 'funding'), f'{name}: a first note'; deposit_step(take(name, 'funder'), 'funder', [n], [0]); said(row, '-')
    elif kind == 'outside':
        # ---- a stranger deposits into the pool itself, in the default ring. It is a leaf of the tree GHOST's notes
        # are in, and no instruction of GHOST made it.
        if 'inside' in d:
            # It lands while a turn of the service is under way: the service was told its slot and decided before,
            # and its delivery has not reached the ledger yet. What it decided is what the policy says without this leaf.
            turn = by_name.get(d['inside']); assert turn is not None, f"{name}: there is no turn {d['inside']} for it to be inside of"
            td = fields(turn[4]); assert td.get('fate') in ('land_behind_a_deposit', 'land_past_a_deposit') and td.get('by') in procs and td.get('told', '').isdigit() and landing <= int(td['told']) < slot, f'{name}: the turn it lands inside of'
            pending[d['inside']] = (int(td['told']), decide(td['by'], int(td['told']), d['inside']))
        n, = made[name]; assert (n['owner'], n['amount'], n['asset'], n['what'], n['leaf']) == ('stranger', int(d['amount']), 'sol', 'outside', int(d['leaf'])), f'{name}: the stranger\'s note of the default ring'
        deposit_at_the_pool(take(name, 'stranger', SPP), 'stranger', n); outside.append(name); said(row, 'landed')
    elif kind == 'forged':
        # ---- he sends the pool bytes that look like its record of one more deposit, at the next leaf. The tree
        # does not move, and whoever follows the tree from the pool's records must not count it.
        assert int(d['leaf']) == len(t.leaves) and name not in made, f'{name}: it claims the next leaf, and no note of this run was made by it'
        forged[name] = record_forged(take(name, 'stranger', SPP), 'stranger'); said(row, 'landed')
    elif kind == 'junk':
        # ---- what a stranger deposits for a market's address: a note that is the market's and that nobody can use.
        n, = made[name]; m = d['market']; assert (n['owner'], n['amount'], n['asset'], n['what']) == (f'market_{m}', int(d['amount']), 'sol', 'stray'), f'{name}: a stray note of the market'
        x = take(name, 'stranger')
        if d['what'] == 'a_lamport_whose_body_is_a_blinding': assert n['ring_data'] == 0 and m not in supplied; deposit_step(x, 'stranger', [n], [32])
        elif d['what'] == 'an_order_that_names_bytes_which_are_no_address': assert n['ring_data'] == prf('stranger-ring-data', 1); deposit_step(x, 'stranger', [n], [156])
        else:
            # An order by its form: the service reads it, learns the address it pays, and finds out that nothing can
            # be encrypted to that address only when it builds the fill.
            assert d['what'] == 'an_order_that_pays_an_address_nothing_can_be_encrypted_to'
            o = dict(name=name, market=m, maker='dead_end', way='public', side=int(d['side']), limit=int(d['limit']), last_slot=int(d['expiry']), nonce=int(d['nonce']), held=n['amount'], seq=x['seq'], leaf=n['leaf'], spent_by=None)
            assert n['ring_data'] == order_hash(o, dead_end) and o['side'] == SIDE_BUY, f'{name}: the order it commits to'; deposit_step(x, 'stranger', [n], [156]); orders[name] = o
        said(row, '-')
    elif kind in ('public', 'hidden'):
        order_count += 1; m = d['market']; who = d['maker']
        o = dict(name=name, market=m, maker=who, way=kind, side=int(d['side']), limit=int(d['limit']), last_slot=int(d['expiry']), nonce=int(d['nonce']), held=int(d['amount']), spent_by=None)
        assert o['nonce'] == prf64('order-nonce', order_count) and first_slot < o['last_slot'] <= FAR and m in created_at, f'{name}: the number drawn for it; a last slot of this run, or one far beyond it; a market that exists'
        n = made[name][0]; o['leaf'] = n['leaf']; assert (n['what'], n['ring_data'], n['owner'], n['amount'], n['asset']) == ('order', order_hash(o, wallets[who]), f'market_{m}', o['held'], 'sol' if o['side'] == SIDE_BUY else m), f'{name}: the order note'
        if kind == 'public':
            # A public wallet's order: a deposit, with a blinding its maker draws and a body for the market's viewing key.
            assert o['side'] == SIDE_BUY and n['blinding'] == prf('public-order-blinding', order_count) and len(made[name]) == 1, f'{name}: a public wallet holds lamports'; x = take(name, who); deposit_step(x, who, [n], [156])
        else:
            # An order from shielded notes: the plain door, the anonymous rail, a relayer pays. Its maker spends one
            # note of hers; which one, the instruction says only by its nullifier.
            x = take(name, 'relayer'); assert x['data'][:2] == bytes([3, 19]), f'{name}: the plain transact door and the pool\'s ring_transact'
            tr = read_transact(x['data'][2:], name); assert len(tr['inputs']) == 1 and tr['inputs'][0][0] in by_nullifier, f'{name}: one note in'
            note_in = by_nullifier[tr['inputs'][0][0]]; outs = made[name]; assert (note_in['owner'], note_in['asset'], note_in['leaf']) == (who, 'sol' if o['side'] == SIDE_BUY else m, int(d['input'])) and note_in['amount'] >= o['held'], f'{name}: its maker pays with a note of her own, in the asset the order holds'
            assert [k['what'] for k in outs] == ['order'] + (['rest'] if note_in['amount'] > o['held'] else []) and sum(k['amount'] for k in outs) == note_in['amount'] and all(k['owner'] == who and k['asset'] == note_in['asset'] for k in outs[1:]), f'{name}: the order note, and the rest back to its maker'
            transact_step(x, 'plain', 'relayer', tr, [note_in], outs, [], []); size_of(x, 'hidden order', 1, payer='relayer', outputs=len(outs))
        o['seq'] = x['seq']; o['landed'] = x['slot']; orders[name] = o; said(row, '-')
    elif kind == 'stranger':
        # ---- a stranger got hold of a door before it was delivered: an opening the service prepared for the creator,
        # or a refund its maker gave a relayer. He sends it from his own wallet, as it is or with one thing
        # changed. Each fails; what he sent is held against the door when it is delivered.
        if 'market' in d: about = d['market']; assert version.get(about) == 0 and prepared.get(about), f'{name}: an opening that was prepared and not yet delivered'
        else: about = d['order']; assert about in orders and orders[about]['spent_by'] is None and d['what'] != "his_wallet_in_the_signer's_place", f'{name}: the refund of an order that was made and that nobody filled'
        why = FAILED.get(f'{name}.door'); assert why, f'{name}: what the stranger tried is among what failed'
        tried.setdefault(about, []).append((d['what'], refused(f'{name}.door', 'stranger', why))); said(row, f'refused {why}')
    elif kind == 'deliver':
        # ---- the creator delivers an opening the service prepared for her: one transaction, the market door with its
        # payload, signed by her alone. Which preparation it is, the door says by the first slot of its window.
        m = d['market']; file = (sn / f'refused-{name}.door.ix.bin') if f'{name}.door' in refusals else (sn / f'{cursor:03}-{name}.door.ix.bin'); assert file.is_file(), f'{name}: its transaction neither landed nor was refused'; asked = num(file.read_bytes()[34:42])
        assert asked in prepared.get(m, {}), f'{name}: no opening was prepared for a window that begins at slot {asked}'; proven = exported(prepared[m][asked], f'open-{MINT[m][:4].hex()}-s{asked}', 33)
        if f'{name}.door' in refusals:
            # Too late: the 32 slots of the preparation were over when her transaction landed. What she sent was
            # still true of the market, which nobody had opened: it is the clock that failed it. The validator
            # rolled it back and kept her fee.
            r = refused(f'{name}.door', 'creator', 'Err(Custom(7434))'); fresh, tr = failed_door(r, m, 'creator', [asked, asked + 32], proven[0])
            assert statement_of(image[m], fresh, tr) == proven[1] and version[m] == 0 and r['slot'] > asked + 32, f'{name}: the opening she was given, delivered when its window was over'; said(row, 'refused Err(Custom(7434))')
        else:
            market_door(f'{name}.door', 'creator', m, None, opening_row(m, [asked, asked + 32], service_key(m, 1)), proven)
            # What the stranger sent before her landed inside the window too: it is not the clock that failed it.
            assert all(asked <= r['slot'] for _, r in tried.get(m, [])) and image[m][AT['creator']:AT['mint']] == key['creator']; as_tried(sent[-1], m, 'market', 'creator'); said(row, 'landed')
    elif kind == 'alone':
        # ---- the creator opens a market with a pool key of her own and proofs she made herself, in the old way: a
        # stage, the rest of the stage, and the door that names it.
        m = d['market']; assert m in OWN_KEY and m in supplied and version[m] == 0, f'{name}: the market its creator opens herself'; before = landing; s = stage_begin(name, 'creator'); stage_writes(s)
        seen_at = s['last'] - 32; assert before <= seen_at, f'{name}: she proved for a window that begins at the slot she knew of'
        market_door(f'{name}.door', 'creator', m, s, opening_row(m, [seen_at, seen_at + 32], OWN_KEY[m]), exported('clients', name, 33)); assert not serves(m), f'{m}: the service\'s key opens a market its creator opened with her own'; said(row, 'landed')
    elif kind == 'refund':
        # ---- a refund: its maker built it; a relayer delivers it through the refund door, with its payload in one
        # transaction, or in the old way with a stage.
        assert d.get('order') in orders and d.get('way') in ('door', 'stage'), f'{name}: the refund of an order of this run, with a door or with a stage'; o = orders[d['order']]; m = o['market']; assert o['spent_by'] is None, f'{name}: an order nobody filled'; proven = exported('clients', name, 6); s = None
        if d['way'] == 'stage': s = stage_begin(name, 'relayer'); stage_writes(s)
        refund_door(f'{name}.door', m, o, s, proven); o['spent_by'] = name; o['paid_back'] = True; as_tried(sent[-1], o['name'], 'refund', 'relayer'); said(row, 'landed')
    elif kind == 'early':
        # ---- a maker wants her order back before its last slot. The refund she builds is a true statement with a
        # proof that verifies: the relation asks only that its first slot comes after the order's last. The clock
        # of the ledger had not reached that slot, and the program refused before it read the payload.
        assert d.get('order') in orders, f'{name}: an order of this run'; o = orders[d['order']]; m = o['market']; assert o['spent_by'] is None, f'{name}: an order nobody filled'; proof, public = exported('clients', name, 6)
        r = refused(f'{name}.door', 'relayer', 'Err(Custom(7442))'); dd = r['data']; assert dd[0] == REFUND_DOOR + WITH_PAYLOAD and 73 + 256 < len(dd) <= 73 + LARGEST and dd[1:33] == MINT[m] and dd[73:329] == proof, f'{name}: a refund door with its payload'
        tr = read_transact(dd[329:], name); never_made[r['name']] = [out['hash'] for out in tr['outputs']]
        assert refund_statement(m, dd[1:73], tr) == public and num(dd[33:41]) == o['last_slot'] + 1 > r['slot'] and [i for i, _ in tr['inputs']] == [f32(by_leaf[o['leaf']]['nullifier'])], f'{name}: the refund of this order, good from the slot after its last, sent before that slot'
        assert r['metas'] == on_the_wire(pool_metas('relayer', tr) + [meta(market_address[m], 0, 0)]), f'{name}: the account list'; said(row, 'refused Err(Custom(7442))')
    elif kind == 'again':
        # ---- a refund that landed is signed and sent once more, by the relayer who sent it before: the same
        # instruction under a new blockhash. The program's proof verifies as it did; the pool refuses, because the
        # order note is spent: its nullifier is recorded.
        first = next((x for x in sent if x['name'] == d.get('of', '') + '.door'), None); assert first and first['ok'] and first['data'][0] == REFUND_DOOR + WITH_PAYLOAD and first['by'] == 'relayer', f"{name}: {d['of']} is a refund that landed"
        r = refused(f'{name}.door', 'relayer', f'Err(Custom({SPENT}))'); assert r['data'] == first['data'] and r['metas'] == first['metas'] and r['slot'] > first['slot'], f'{name}: the same instruction, after the first'; said(row, f'refused Err(Custom({SPENT}))')
    elif kind == 'second':
        # ---- a maker does not know that the service paid her back, and has her own refund built and sent as she
        # would have: a true statement with a proof that verifies, good from the slot after her order's last, sent
        # after that slot by a relayer. The program's proof verifies as any refund's does; the pool refuses,
        # because the order note is spent: the service's refund recorded its nullifier. Nothing is paid twice.
        assert d.get('order') in orders and set(d) == {'order', 'after'}, f'{name}: an order of this run, and the door that paid it back'; o = orders[d['order']]; m = o['market']
        first = next((x for x in sent if x['name'] == d['after']), None)
        assert first and first['ok'] and first['by'] == 'service' and first['data'][0] == REFUND_DOOR + WITH_PAYLOAD and o['spent_by'] == d['after'] and o.get('paid_back'), f"{name}: {d['after']} is the refund door of the service that paid this order back"
        proof, public = exported('clients', name, 6); r = refused(f'{name}.door', 'relayer', f'Err(Custom({SPENT}))'); dd = r['data']
        assert dd[0] == REFUND_DOOR + WITH_PAYLOAD and 73 + 256 < len(dd) <= 73 + LARGEST and dd[1:33] == MINT[m] and dd[73:329] == proof and r['slot'] > first['slot'], f'{name}: a refund door with its payload, after the door of the service'
        tr = read_transact(dd[329:], name); never_made[r['name']] = [out['hash'] for out in tr['outputs']]
        assert refund_statement(m, dd[1:73], tr) == public and num(dd[33:41]) == o['last_slot'] + 1 <= r['slot'] and [i for i, _ in tr['inputs']] == [f32(by_leaf[o['leaf']]['nullifier'])], f'{name}: the refund of this order, good from the slot after its last, sent after that slot'
        assert r['metas'] == on_the_wire(pool_metas('relayer', tr) + [meta(market_address[m], 0, 0)]) and dd != first['data'] and dd[73:329] != first['data'][73:329], f'{name}: the account list of a refund a relayer pays for; and another refund than the service\'s, with a proof of its own'
        came_second.append(name); said(row, f'refused Err(Custom({SPENT}))')
    elif kind in ('tick', 'clock'):
        # ---- one turn of a copy of the service: one somebody asked for at its door, or one of its own, which only a
        # life that looks at the ledger by itself works. The script has the slot the service worked at; for a turn
        # of its own that is the slot its journal names, or the first slot of the window its door carries. The
        # policy, at that slot, does the same.
        own = kind == 'clock'; who = 'clock' if own else 'door'; p = d['by']; fate = d['fate']
        assert fate in ('land', 'land_behind_a_deposit', 'land_past_a_deposit', 'lose', 'lose_once', 'lose_and_copied', 'stop_before', 'stop_after', 'stop_in_flight') or re.fullmatch(r'late_[1-9]', fate), f'{name}: what became of its delivery'
        assert set(d) <= {'by', 'fate', 'told', 'inside', 'raced', 'indexer'} and (d.get('indexer') in ('honest', 'lies', 'silent')) == bool(procs[p]['indexer']), f'{name}: what the line of a turn says'
        if own: assert procs[p]['every'] and fate in ('land', 'land_past_a_deposit', 'stop_in_flight') + tuple(f'late_{i}' for i in range(1, 10)), f'{name}: a turn nobody asked for, by a life that works by itself'; own_names.add(name)
        else: asked_for_a_turn(p, name, None if fate in ('stop_before', 'stop_after') else answer)
        if 'inside' in d:
            # Another copy is in the middle of its turn: it was told its slot and decided before this one began, and
            # its delivery has not reached the ledger yet. This copy is told a later slot.
            assert d['inside'] in by_name, f"{name}: there is no turn {d['inside']} for it to be inside of"
            first = by_name[d['inside']]; fd = fields(first[4]); assert fd.get('raced') == name and fd.get('by') in procs and fd.get('told', '').isdigit() and d.get('told', '').isdigit() and landing <= int(fd['told']) < int(d['told']), f'{name}: the copy it races was told an earlier slot'
            pending[d['inside']] = (int(fd['told']), decide(fd['by'], int(fd['told']), d['inside']))
        if name in pending or 'raced' in d or fate in ('lose_and_copied', 'land_behind_a_deposit', 'land_past_a_deposit'): assert name in pending, f'{name}: nothing happened inside this turn'; told, (parts, plan) = pending.pop(name); assert d.get('told') == str(told), f'{name}: the slot it was told'
        else: told = told_of(row, d); parts, plan = decide(p, told, name)
        if plan is None:
            assert fate == 'land', f'{name}: a turn that delivers nothing has no delivery to lose'; outcome[name] = 'idle'; said(row, ' '.join(parts)); journal_turn(p, name, told, parts, None, answer, slot, who)
            if own: own_turns.append((p, told, answer))
            continue
        proc = procs[p]; proc['proofs'] += name not in proofs_counted; m = plan['m']; delivery = plan['delivery']; tells = plan['tells']; window = plan['row']['window']; back = plan['kind'] == 'refund'
        # (Every refund of the service in this run lands, and the service hears so: none is lost, late, raced
        # or stopped.)
        assert not back or (fate == 'land' and name not in pending and 'inside' not in d and not own), f'{name}: a refund of the service that did not simply land'
        # What the service was shown of the tree when it proved: as many leaves as it had read, or one more, if a
        # stranger's leaf landed before it saw the ledger's tree. And what it asked the indexer, if it was given
        # one: where the nullifiers of the notes it spends are not. An indexer that lied or said nothing is named in
        # the turn, and the turn goes on without it.
        proc['life']['trees'].append(plan['leaves'] + (fate == 'land_past_a_deposit'))
        if proc['indexer']: indexer_asked.append((d['indexer'], plan['spends'])); parts = parts + {'lies': ['indexer=said_what_the_ledger_does_not_bear_out'], 'silent': ['indexer=did_not_answer']}.get(d['indexer'], [])
        proven = exported(proc['work'], delivery, 6 if back else 33); assert back or proven[1][8] == plan['seen'], f'{name}: the service proved from the state it saw when it decided'
        if fate == 'stop_before':
            # The process is stopped with the delivery in its hands: both proofs made, the transaction signed,
            # nothing sent. Nothing of it is on the ledger: no transaction, no stage, no fee.
            end_life(p, name); outcome[name] = tells + ', stopped before'; said(row, 'STOPPED')
        elif fate == 'stop_in_flight':
            # The service's node said it took the transaction, and nothing reached the ledger; then the process was
            # stopped. The line of the turn is in its journal, and nothing after it. The transaction is still a
            # whole delivery, wherever it is.
            journal_turn(p, name, told, parts, delivery, None, slot, who); end_life(p, name); lost[name] = (plan, proven); stopped_on_the_way.append(name); outcome[name] = tells + ', stopped on its way'; said(row, 'STOPPED')
        elif fate == 'lose':
            # The service's node took the transaction, and it never reaches the validator. It stays a signed
            # transaction that the ledger would still take: a whole delivery. The service waited for it until the
            # ledger had confirmed a slot past the window of the delivery, and no longer.
            assert slot > window[1], f'{name}: the turn ended at slot {slot}; the window of its delivery ends with slot {window[1]}'
            lost[name] = (plan, proven); outcome[name] = tells + ', lost'; said(row, ' '.join(parts + [f'not_landed={delivery} why=it_did_not_land_within_its_window'])); journal_turn(p, name, told, parts, delivery, answer, slot, who)
        elif fate == 'lose_and_copied':
            # The same, and a stranger delivered the same fill from his own wallet while it was on its way: the
            # market's account changed, the service saw that, and stopped waiting inside the window.
            assert name in copies and copies[name]['slot'] <= slot <= window[1] and plan['seen'] != image[m][AT['state']:AT['anchors']], f'{name}: the market moved while the service waited, inside the window of its delivery'
            lost[name] = (plan, proven); outcome[name] = tells + ', lost and taken'; said(row, ' '.join(parts + [f'not_landed={delivery} why=the_market_has_moved_on'])); journal_turn(p, name, told, parts, delivery, answer, slot, who)
        elif 'raced' in d:
            # The other copy's delivery landed first. This copy's node ran its transaction against what the ledger
            # had confirmed: the program writes another statement than the one proven, and refuses. The node did
            # not send it. It is on no ledger and cost nothing; what it carried was seen by the node alone.
            r = refused_before_sending(f'{name}.door', 'service', 'Err(Custom(7435))'); failed_door(r, m, 'service', window, proven[0])
            assert plan['seen'] != image[m][AT['state']:AT['anchors']] and window[0] <= landing <= window[1], f'{name}: a door for a state the market has left, refused inside its window'
            # A transaction that was never sent has no slot of its own. The run wrote down where the ledger stood
            # when the node refused it: not before the delivery that won, not after the line that tells of the turn.
            assert landing <= r['slot'] <= slot, f"{name}: refused at slot {r['slot']}; the delivery that won landed in {landing}, and the turn was written down at {slot}"
            outcome[name] = tells + ', raced'; said(row, ' '.join(parts + [f'not_landed={delivery} why=refused_before_it_was_sent:_' + '{"InstructionError":[0,{"Custom":7435}]}'])); journal_turn(p, name, told, parts, None, answer, slot, who)
        else:
            # (A delivery that lands behind a stranger's leaf was proven against the root before that leaf.)
            root_lag = 1 if fate in ('land_behind_a_deposit', 'land_past_a_deposit') else 0
            if back:
                # A refund the service built: the refund door, signed and paid for by the service's wallet. Its order
                # had lapsed when the service was told its slot, and the door landed within the 32 slots the service
                # waits for it.
                o = plan['row']['order']; refund_door(f'{name}.door', m, o, None, proven, 'service'); o['spent_by'] = f'{name}.door'; o['paid_back'] = True
                assert o['last_slot'] < told < sent[-1]['slot'] <= window[1] == told + 32, f'{name}: the refund of an order that had lapsed when the service was told its slot, landed within 32 slots'
                refunds_by_service.append(dict(name=f'{name}.door', order=o['name'], way=o['way'], told=told, landed=sent[-1]['slot']))
            else: market_door(f'{name}.door', 'service', m, None, plan['row'], proven)
            root_lag = 0
            if fate == 'stop_after':
                # The process is stopped when its delivery has landed and before it hears so. The delivery is
                # whole; whatever the service would have written down afterwards, it did not.
                end_life(p, name); outcome[name] = tells + ', stopped after'; said(row, 'STOPPED')
            else:
                if plan['kind'] == 'claim': files[proc['work']]['claims'].pop(0)
                if fate == 'lose_once':
                    # The service's node said it took the transaction, and nothing reached the validator. The
                    # service waited, handed the same transaction in again, and that one landed inside its window.
                    # (What the relay wrote down of the two times is held against this further down.)
                    assert told < sent[-1]['slot'] <= window[1], f'{name}: a delivery that was handed in again, and landed inside its window'; lost_once.append(f'{name}.door')
                elif fate in ('land_behind_a_deposit', 'land_past_a_deposit'):
                    # A stranger deposited into the pool itself after the slot the service had decided at, and his
                    # leaf landed first: while the delivery was in the hands of the service's node, or before the
                    # service had seen the ledger's tree at all. The delivery was proven against the tree before
                    # that leaf, and landed behind it.
                    before = sent[-2]; assert before['name'] in outside and told < before['slot'] < sent[-1]['slot'] <= window[1], f'{name}: a leaf of a stranger between the decision and the landing'; (behind if fate == 'land_behind_a_deposit' else past).append(name)
                elif fate != 'land':
                    # The service's node took the transaction; it reached the validator so many slots later, by
                    # another way. The service waited, saw its own transaction confirmed, and said so.
                    assert sent[-1]['slot'] >= told + int(fate[5:]) and sent[-1]['slot'] <= window[1], f'{name}: a delivery that was late, and inside its window'
                outcome[name] = tells + {'lose_once': ', lost once', 'land': '', 'land_behind_a_deposit': ', behind a deposit', 'land_past_a_deposit': ', past a deposit'}.get(fate, ', late'); said(row, ' '.join(parts + [f'delivered={delivery}'])); journal_turn(p, name, told, parts, delivery, answer, slot, who)
    elif kind == 'copied':
        # ---- a stranger saw a delivery of the service on its way and delivers it himself: the same instruction with
        # his wallet in the place of the service's. The program knows no service: the statement names no payer,
        # and whoever pays may deliver a transition that is not an opening. If the market has not moved and the
        # window is open, it lands, and it is the transition the service proved: the same notes, to the same
        # owners. The stranger paid its fee and the tree's.
        turn = d.get('of', '').split('.')[0]; assert d.get('of') == f'{turn}.door' and turn in by_name and turn not in copies and turn not in pending, f'{name}: a delivery that is on its way, taken once'
        # The delivery is the one the service made in that turn, which is still going on: the service was told its
        # slot and decided before the stranger moved. (The line of that turn comes when the turn is over.)
        td = fields(by_name[turn][4]); assert td.get('fate') == 'lose_and_copied' and td.get('by') in procs and td.get('told', '').isdigit() and landing <= int(td['told']) <= slot, f'{name}: the turn it was taken from'
        parts_plan = decide(td['by'], int(td['told']), turn); plan = parts_plan[1]; assert plan is not None and plan['kind'] == 'fill', f'{name}: the service delivers a fill in that turn'
        m = plan['m']; proven = exported(procs[td['by']]['work'], plan['delivery'], 33); assert plan['seen'] == image[m][AT['state']:AT['anchors']] == proven[1][8], f'{name}: the fill of a market that has not moved'
        pending[turn] = (int(td['told']), parts_plan); market_door(f'{name}.door', 'stranger', m, None, plan['row'], proven); copies[turn] = sent[-1]; said(row, 'landed')
    elif kind == 'late':
        # ---- a delivery that was lost on its way turns up. Nobody signs anything now: it is the transaction the
        # service signed in that turn. The validator takes it into a block and runs it. If its window is over, the
        # program refuses it for that; if the market has moved on since the service decided, because the statement
        # the program writes is no longer the one proven; otherwise it is a whole delivery, and it lands.
        turn = name.split('.')[0]; assert name == f'{turn}.door' and turn in lost, f'{name}: the delivery of a turn that was lost'
        plan, proven = lost.pop(turn); m = plan['m']; window = plan['row']['window']; moved = plan['seen'] != image[m][AT['state']:AT['anchors']]
        at = int(refusals[name][1]) if name in refusals else int(ix_rows[cursor][1]) if cursor < len(ix_rows) else None; assert at is not None, f'{name}: the ledger ends before it'
        why = 7434 if at > window[1] else 7435 if moved else None
        if why is None: market_door(name, 'service', m, None, plan['row'], proven); said(row, 'landed')
        else:
            r = refused(name, 'service', f'Err(Custom({why}))'); failed_door(r, m, 'service', window, proven[0])
            assert plan['kind'] != 'fill' or why == 7434 or orders[plan['row']['order']['name']]['spent_by'] not in (None, name), f'{name}: its order was filled by another delivery'
            if turn in copies:
                # The delivery a stranger took: what the service sent is what he sent, but for who pays, and the
                # notes it would have made are the ones his made.
                his = copies.pop(turn); mine = [[key['stranger'].hex() if k == key['service'].hex() else k, signer, writable] for k, signer, writable in r['metas']]
                assert r['data'] == his['data'] and mine == his['metas'] and his['slot'] < r['slot'] and never_made.pop(name) == [f32(n['hash']) for n in made[his['name']]], f'{name}: the delivery the stranger delivered before it'
            said(row, f'refused Err(Custom({why}))')
    else: raise AssertionError(f'script line {row[0]}: {kind}?')
assert cursor == len(ix_rows) and answers == len(script) and not procs and not pending and not lost and not tried and not copies, 'the ledger and the script end together, no copy of the service is left running, and nothing that was lost is still on its way'
assert refusals_met == [r[0] for r in refusal_rows], f'refusals.tsv: exactly the refusals this run must have, in order: {refusals_met}'
told_as = {k: v + (', by itself' if k in own_names else '') for k, v in outcome.items()}
assert told_as == STORY, f'the turns of the service: {({k: (told_as.get(k), STORY.get(k)) for k in set(told_as) | set(STORY) if told_as.get(k) != STORY.get(k)})}'
fate_of = {n: ('left' if o['spent_by'] is None else ('paid back ' if o.get('paid_back') else 'filled ') + o['spent_by'].split('.')[0]) for n, o in orders.items()}
assert fate_of == FATE, f'what became of the orders: {({k: (fate_of.get(k), FATE.get(k)) for k in set(fate_of) | set(FATE) if fate_of.get(k) != FATE.get(k)})}'
assert not stages, 'a stage is left on the ledger'

# ----- what is left at the end -----
for m in LABELS:
    assert (sn / f'final-{m}.market.bin').read_bytes() == image[m], f'{m}: the market account at the end'
    assert num(image[m][AT['version']:AT['phase']]) == version[m] and num(image[m][AT['phase']:AT['state']]) == state[m]['phase'], f'{m}: version and phase at the end'
final_tree = (sn / 'final.tree.bin').read_bytes(); assert len(final_tree) == 40080 and f32(t.root) in final_tree, 'the tree account at the end holds the last root computed here'
assert len(t.leaves) == N and queue == len(rec) == len(spent) and history == len({int(r[1]) for r in leaf_rows}), 'leaves, roots and nullifier records of the run: one root for each slot in which the tree changed'
# Every transaction of this run landed in a slot of its own, so every change of the tree has a root of its own.
assert history == sum(1 for x in summary if x['kind'] in ('deposit', 'deposit at the pool itself', 'public order', 'hidden order', 'market door', 'refund door', 'market door, staged', 'refund door, staged')), 'one root for each transaction that changed the tree'
assert [r[:2] for r in rec] == records_seen, 'records.tsv: the nullifier records in ledger order'
assert len(set(tags_seen)) == len(tags_seen) == N, 'one tag a note, and none is used twice'
# The notes nobody spent say what the pool holds: custody in lamports, each vault in tokens, each supply whole.
unspent = [n for n in by_leaf.values() if n['leaf'] not in spent]; held = {}; stray = {m: sum(n['amount'] for n in unspent if n['what'] == 'stray' and n['owner'] == f'market_{m}') for m in LABELS}
for n in unspent: held[n['owner'], n['asset']] = held.get((n['owner'], n['asset']), 0) + n['amount']
assert sum(v for (_, a), v in held.items() if a == 'sol') == balance['custody'] - rent(0), 'custody is what the unspent notes hold in lamports'
for m in LABELS:
    assert sum(v for (_, a), v in held.items() if a == m) == SUPPLY == tokens[f'vault_{m}'] and tokens[f'creator_tokens_{m}'] == 0, f'{m}: the supply is whole, in the pool\'s vault, and its creator holds none of it in public'
    s = state[m]; assert held[f'market_{m}', m] == s['base'] and held[f'market_{m}', 'sol'] == s['quote'] + s['platform'] + s['creator'] + DUST + stray[m], f'{m}: the two reserve notes hold the reserves, what is owed in fees and the lamport; the rest of what its address owns is what strangers left there'
assert all(n['what'] != 'order' for n in unspent) and sorted(n['amount'] for n in unspent if n['what'] == 'stray') == [1, 5000, SOL9 // 50, SOL9], 'no order note is left; what the stranger deposited for nobody stays where it is'
# The notes the stranger deposited at the pool itself are his, in the default ring, and unspent: leaves of the tree
# that are no notes of GHOST's ring. What he only claimed is no leaf.
theirs = [n for n in by_leaf.values() if n['what'] == 'outside']
assert [(n['owner'], n['amount'], n['made_by']) for n in theirs] == [('stranger', 123_456_789, 'pool_deposit_by_a_stranger'), ('stranger', 4_321, 'pool_deposit_in_between'), ('stranger', 7_777, 'pool_deposit_before_the_proof'), ('stranger', 9_999, 'pool_deposit_after_all')] == [(n['owner'], n['amount'], n['made_by']) for n in unspent if n['what'] == 'outside'] and outside == ['pool_deposit_by_a_stranger', 'pool_deposit_in_between', 'pool_deposit_before_the_proof', 'pool_deposit_after_all'] and behind == ['tick07'] and past == ['free03'], 'the four leaves of this tree that no instruction of GHOST made'
assert list(forged) == ['pool_record_forged'] and all(be(v) not in t.leaves for v in forged.values()), 'a leaf that was only claimed is in the tree'
# The three markets at the end: one graduated and run by the service, one on its curve and run by the service, one
# opened by its creator and run by nobody.
assert (state['t300']['phase'], state['t200']['phase'], version['t400'], serves('t300'), serves('t200'), serves('t400')) == (POOL, CURVE, 1, True, True, False) and state['t400'] == FRESH, 'the three markets at the end'
# What the run cost each wallet in public: what it deposited or paid in rent and tree fees, and the fee of every
# transaction it signed, also of those that failed. The wallets of the two hidden traders never moved: they signed
# nothing, and paid for nothing.
DOORS = ('market door', 'refund door', 'market door, staged', 'refund door, staged')
landed = [(x['name'], x['kind'], x.get('payer')) for x in summary]; doors = lambda who: sum(1 for _, k, p in landed if k in DOORS and p == who)
publicly = {r: sum(o['held'] for o in orders.values() if o['way'] == 'public' and o['maker'] == r) for r in ROLES}
spent_public = {r: WALLET - balance[r] for r in ROLES}; hidden_orders = sum(1 for o in orders.values() if o['way'] == 'hidden')
want_spent = {'creator': 3 * MARKET_RENT + 3 * DUST + 3 * FEE, 'platform': RING_RENT, 'alice': 0, 'bob': publicly['bob'], 'carol': 0, 'relayer': (hidden_orders + doors('relayer')) * FEE, 'funder': 14 * SOL9, 'governance': 0,
              'stranger': publicly['stranger'] + sum(stray.values()) + sum(n['amount'] for n in theirs) + doors('stranger') * FEE, 'service': doors('service') * FEE}
fee_of = lambda units: SIGNATURE_FEE + -(-units * UNIT_PRICE // 10**6); small, door, back, hidden, deposit = fee_of(UNITS_OTHERWISE), fee_of(UNITS[24]), fee_of(UNITS[25]), fee_of(UNITS[3]), fee_of(UNITS[2])
# The creator: three creations, three deposits, the two openings she delivers with one transaction each and the
# one that came too late, and the opening she makes alone in the old way (a stage, the rest of it, the door). The
# relayer: eight hidden orders, two refunds with one transaction each, the refund that came too early, the one
# sent twice and the two that came after the service's, and one refund in the old way (a stage and its door). The
# stranger: five deposits through GHOST and four at the pool itself, the bytes he sent the pool as a record, four
# market doors and three refund doors that failed, and the delivery of the service he delivered himself. The
# service: fifteen deliveries through the market door that landed, four of them nobody asked it for, and two that
# failed on the ledger; two refunds through the refund door; the one its node refused cost nothing.
want_fees = {'creator': 3 * small + 3 * deposit + 3 * door + (2 * small + door), 'platform': small, 'alice': 0, 'bob': 9 * deposit, 'carol': 0, 'relayer': hidden_orders * hidden + (2 + 4) * back + (small + back),
             'funder': 2 * deposit, 'governance': small, 'stranger': 5 * deposit + 4 * fee_of(UNITS_AT_THE_POOL[15]) + small + (4 + 1) * door + 3 * back, 'service': (15 + 2) * door + 2 * back}
assert fees == want_fees and sum(fees.values()) == sum(x['fee'] for x in sent), f'the fees each wallet paid: {fees} / {want_fees}'
want_spent = {r: v + fees[r] for r, v in want_spent.items()}
assert spent_public == want_spent and (doors('service'), doors('relayer'), doors('creator'), doors('stranger'), hidden_orders) == (15 + 2, 3, 3, 1, 8), f'what the run cost each wallet: {spent_public} / {want_spent}'
# What a delivery costs the service: the tree fee of the pool and the fee of its one transaction. The least fee it
# works for covers that almost three times. A delivery that fails on the ledger costs it the fee of the transaction
# and nothing else; one that its node refuses, or that never reaches the ledger, costs nothing. The fill a stranger
# delivered cost the service the fee of its own transaction, which failed; it cost the stranger a whole delivery.
# A refund costs the service the tree fee of the pool and the fee of its one transaction, which asks for fewer
# units than a market door; and it earns the service nothing: the note is paid back whole.
delivery_cost = FEE + door; refund_cost = FEE + back
assert delivery_cost == 10500 and refund_cost == 10350 and 2 * delivery_cost < LEAST_FEE and WALLET - balance['service'] == 15 * delivery_cost + 2 * door + 2 * refund_cost and door < delivery_cost, 'what the run cost the service'
assert balance['ring_account'] == RING_RENT and all(balance[f'market_{m}'] == MARKET_RENT for m in LABELS), 'the ring\'s account and the market accounts'
# The service's wallet opened no stage. The two stages of the run are the creator's, for the market she opens
# alone, and the relayer's, for the one refund in the old way; each was closed by its door.
begun = [(n, p) for n, k, p in landed if k == 'stage begin']; assert begun == [('t400_open_alone.begin', 'creator'), ('t400_refund_bob.begin', 'relayer')] and stage_rents == rent(84 + 1431 - 434) + rent(84 + 848 - 73), 'the stages of the run, and their rent'
# The doors that failed with their payload on them published the notes of a transition that did not happen; the
# one the service's node refused showed them to that node. A delivery made again makes other notes than the one
# that failed: what a copy of the service draws for a delivery comes from the master, the market's state and the
# slot the copy was told, and the two copies that raced were told different slots. Nothing ties a delivery that
# failed to the one that landed but the notes they spend. The refund that came too early would have made a note
# that nobody has: its order was filled later.
every_leaf = {f32(n['hash']) for n in by_leaf.values()}; raced_at = [int(fields(by_name[n][4])['told']) for n in ('tick06', 'tick06b')]
assert sorted(never_made) == ['t200_open_late.door', 't300_refund_alice.door', 't300_refund_dust.door', 't300_sell_alice_back.door', 'tick06.door', 'tick15.door'] and raced_at[0] < raced_at[1], 'the doors that failed with a whole payload, but for the one whose transition somebody else delivered'
assert [len(never_made[n]) for n in ('tick06.door', 'tick15.door', 't300_sell_alice_back.door', 't200_open_late.door', 't300_refund_dust.door', 't300_refund_alice.door')] == [3, 3, 1, 2, 1, 1] and not any(set(v) & every_leaf for v in never_made.values()), 'a note of a transition that did not happen is in the tree'

# ----- what the ledger saw -----
# Everything the run published: every instruction's bytes and accounts (the staged payloads are among them), every
# state of every market account. Each wallet is searched for by everything that could name it: its Solana address,
# its owner hash, its nullifier key, its viewing key and the hash of its shielded address.
def marks(w): return {'address': w['key'], 'owner hash': f32(w['owner']), 'owner hash, reversed': le32(w['owner']), 'nullifier key': f32(w['nk']), 'nullifier key, reversed': le32(w['nk']), 'viewing key': w['viewing'][1:],
                      'shielded address': f32(poseidon(w['owner'], hash_bytes(w['viewing']))), 'shielded address, reversed': le32(poseidon(w['owner'], hash_bytes(w['viewing'])))}
states = sorted((p.name, p.read_bytes()) for p in sn.iterdir() if p.name.endswith('.market.bin')); assert len(states) == 3 + 19 + 3, 'every state of every market account: three creations, nineteen doors, three at the end'
assert len(published) == len(sent) == len(ix_rows) + len(refusal_rows) and unsent_met == list(UNSENT) and [x['name'] for x in never_sent] == list(UNSENT), 'what the run published: every transaction the ledger took, those that failed among them; what a node refused is not among it'
# The tables of the run are in the order of the ledger: the accounts and the balances of each transaction, then
# those of the next; the tokens after each transaction that succeeded; each leaf in the slot its transaction landed in.
# (The accounts of the transaction a node refused are written down where it was made; no balance has a line for it.)
assert [r[0] for r in acc if r[0] not in unsent] == [x['name'] for x in sent for _ in x['metas']] and [r[0] for r in acc if r[0] in unsent] == [x['name'] for x in never_sent for _ in x['metas']] and [r[0] for r in lam] == [x['name'] for x in sent for _ in WATCHED] and [r[0] for r in tok] == [x['name'] for x in sent if x['ok'] for _ in TOKENS], 'accounts.tsv, lamports.tsv and tokens.tsv: in the order of the ledger'
slot_of = {x['name']: x['slot'] for x in sent}; assert all(slot_of.get(r[2]) == int(r[1]) for r in leaf_rows), 'leaves.tsv: each leaf in the slot its transaction landed in'
signed = {r: [] for r in ROLES}
for x in sent: signed[x['by']].append(x['name'])
assert [x['name'] for x in sent if not x['ok']] == list(FAILED) and {r: v for r, v in failed_by.items() if v} == {'stranger': ['t300_open_taken.door', 't300_open_cut.door', 't300_open_padded.door', 't300_open_six_accounts.door', 't300_refund_carol_cut.door', 't300_refund_carol_padded.door', 't300_refund_carol_five_accounts.door'], 'relayer': ['t300_sell_alice_back.door', 't300_refund_carol_again.door', 't300_refund_dust.door', 't300_refund_alice.door'],
                                                                                                   'service': ['tick15.door', 'tick20.door'], 'creator': ['t200_open_late.door']}, 'what failed on the ledger, and who had signed it'
def named(role):
    """Which instructions name a wallet, by what; and how many states of a market account do."""
    out = {}; mk = marks(wallets[role])
    if role == 'service': del mk['viewing key']     # the service's viewing key is searched for on its own, below
    for name, data, keys_ in published:
        for what, v in mk.items():
            if v in data or (what == 'address' and v in keys_): out.setdefault(name, set()).add(what + (' (account)' if v in keys_ and v not in data else ''))
    return out, sum(1 for _, img in states if any(v in img for v in mk.values()))
seen = {r: named(r) for r in ROLES}
assert seen['alice'] == ({}, 0) and seen['carol'] == ({}, 0) and signed['alice'] == signed['carol'] == [], 'a hidden trader is named by something the run published'
for r in ('bob', 'funder', 'governance', 'relayer', 'service'):
    assert seen[r] == ({n: {'address (account)'} for n in signed[r]}, 0), f'{r}: named by what its wallet signed, as the signer, and by nothing else'
# The stranger is named the same way, and once more: a deposit of the default ring says in the open whose note it
# makes. That is the default ring: it hides what and how much, and never who. No note of GHOST's ring says so.
want_stranger = {n: {'address (account)'} for n in signed['stranger']}; want_stranger['pool_deposit_by_a_stranger'] = want_stranger['pool_deposit_in_between'] = want_stranger['pool_deposit_before_the_proof'] = want_stranger['pool_deposit_after_all'] = {'address (account)', 'owner hash'}
assert seen['stranger'] == (want_stranger, 0), 'the stranger: named by what his wallet signed, and by the deposit he made at the pool itself'
assert signed['bob'] == [n for n, o in orders.items() if o['way'] == 'public' and o['maker'] == 'bob'] and len(signed['stranger']) == 5 + 5 + 7 + 1 and signed['funder'] == ['fund_alice', 'fund_carol'] and signed['governance'] == ['activation'], 'what the public wallets signed: their deposits; the stranger also what he did at the pool itself, his seven attempts and the delivery he took'
assert all(re.fullmatch(r'(tick\d\db?|free\d\d)\.door', n) for n in signed['service']) and len(signed['service']) == 15 + 2 + 2 and all(x['data'][0] in (MARKET_DOOR + WITH_PAYLOAD, REFUND_DOOR + WITH_PAYLOAD) for x in sent if x['by'] == 'service') and [x['name'] for x in sent if x['by'] == 'service' and x['data'][0] == REFUND_DOOR + WITH_PAYLOAD] == ['tick14.door', 'tick21.door'], 'the service\'s wallet signed its deliveries, one transaction each, and nothing else: market doors, and two refund doors'
assert all(x['by'] == 'service' and x['data'][0] == MARKET_DOOR + WITH_PAYLOAD for x in never_sent), 'what a node refused was a delivery of the service'
want_creator = {n: {'address (account)'} for n in signed['creator']}; want_creator.update({f'create_{m}': {'address (account)', 'owner hash, reversed'} for m in LABELS})
assert seen['creator'] == (want_creator, len(states)), 'the creator: her wallet creates, deposits and delivers the openings; her owner hash is in what she creates and in every market account'
assert seen['platform'] == ({'registration': {'address (account)'}}, len(states)), 'the platform: its wallet registers the ring; its owner hash is in every market account, and no instruction carries it'
# The viewing key the markets' notes are encrypted to is published nowhere; neither is the master, nor anything the
# service derives from it.
secrets = {'the viewing key of the markets': wallets['service']['viewing'][1:], 'the master': master, 'the seed of the service': sha(b'GHOST V50A service identity' + master)}
for what, v in secrets.items(): assert not any(v in data for _, data, _ in published) and not any(v in img for _, img in states), f'{what} is published'
# A market is named by its creation and by the doors that open for it. No order names its market: not a deposit,
# and not a transaction of its maker.
for m in LABELS:
    where = {name for name, data, keys_ in published if market_address[m] in keys_ or market_address[m] in data}
    want_where = {f'create_{m}'} | {x['name'] for x in summary if x['kind'] in DOORS and market_address[m].hex() in [r[2] for r in accounts_of[x['name']]]}
    # The doors that failed are on the ledger, and name their market: twelve of t300, one of t200. (The thirteenth
    # of t300 is the refund the stranger sent with five accounts: the market's address would have been the sixth.)
    failed_here = {x['name'] for x in sent if not x['ok'] and market_address[m].hex() in [k for k, _, _ in x['metas']]}; assert len(failed_here) == {'t300': 12, 't200': 1, 't400': 0}[m], f'{m}: the doors that failed'; want_where |= failed_here
    assert where == want_where and all(n.startswith('create_') or n.endswith('.door') for n in where), f'{m}: named by its creation and its doors only'
# Nothing the run published holds a hidden number in the clear: not a reserve, a fee, an amount paid, a hidden
# order's amount, a blinding or a pool key. What a deposit shows by its nature is public and is not searched for.
deposits_made = {x['name'] for x in summary if x['kind'] in ('deposit', 'deposit at the pool itself', 'public order')}
public_numbers = {SUPPLY, 0} | {n['amount'] for name in deposits_made for n in made[name]}
hidden_numbers = set(); pool_keys = {service_key(m, v) for m in ('t300', 't200') for v in range(1, version[m] + 1)} | set(OWN_KEY.values())
for m in LABELS: hidden_numbers |= set(vec(state[m]))
hidden_numbers |= {n['amount'] for n in by_leaf.values()} | {o['held'] for o in orders.values() if o['way'] == 'hidden'}
hidden_numbers = {v for v in hidden_numbers - public_numbers if v >= 2**24}
blindings = {n['blinding'] for n in by_leaf.values()} | pool_keys
searched = [v.to_bytes(8, 'little') for v in hidden_numbers] + [f32(v) for v in blindings] + [le32(v) for v in blindings]
found_in_the_clear = [(name, v.hex()) for name, data, _ in published if name not in deposits_made for v in searched if v in data] + [(name, v.hex()) for name, img in states for v in searched if v in img]
assert not found_in_the_clear and len(hidden_numbers) >= 30 and len(pool_keys) == version['t300'] + version['t200'] + 1, f'a hidden value in the clear: {found_in_the_clear[:3]}'

# ----- what the service asked its node -----
# Between each copy of the service and the validator stood a relay that passed every question and every answer on
# and wrote down what was asked: the name of each question, and of a transaction that was handed in its signature,
# whether the node was asked to run it first, and what the relay did with it.
# Each life begins with a line of its own. Of a question for a block the slot is written down, and of one for the
# pool's tree account how many leaves the tree had in the answer, and where its newest root stood; and of one for
# the pool's registry account of a mint of this run, the mint and the number the answer held.
handed_in = {}; questions = {}; slots_told = {}; node_lives = {}
assert sorted(lives) == ['a', 'b', 'c', 'x'], 'the copies of the service that ran'
for copy in sorted(lives):
    slots_told[copy] = []; node_lives[copy] = []
    for l in (e / f'service-{copy}.asked.txt').read_text().splitlines():
        l = l.split('\t')
        if l == ['@']: node_lives[copy].append(dict(slots=[], blocks=[], trees=[], numbers=[])); continue
        assert node_lives[copy], f'service {copy}: its relay wrote something down before its first life began'; of_life = node_lives[copy][-1]; questions[l[0]] = questions.get(l[0], 0) + 1
        if l[0] == 'sendTransaction': assert len(l) == 4 and len(l[1]) == 128 and l[2] in ('run_first', 'as_it_is') and l[3] in ('passed_on', 'lost', 'line_closed'), f'service {copy}: a transaction handed in: {l}'; handed_in.setdefault(l[1], []).append((copy, l[2], l[3]))
        elif l[0] == 'getSlot': assert len(l) == 2 and l[1].isdigit(), f'service {copy}: a question for the slot, and the slot it was told: {l}'; slots_told[copy].append(int(l[1])); of_life['slots'].append(int(l[1]))
        elif l[0] == 'getBlock': assert len(l) == 2 and l[1].isdigit(), f'service {copy}: a question for a block, and its slot: {l}'; of_life['blocks'].append(int(l[1]))
        elif l[0] == 'getAccountInfo' and len(l) > 1 and l[1] == 'number':
            # The registry held the number of the mint, and no other: what the service was told is what the ledger starts with.
            assert len(l) == 4 and l[2] in [MINT[m].hex() for m in LABELS] and l[3] == str(NUMBER[LABELS[[MINT[m].hex() for m in LABELS].index(l[2])]]), f'service {copy}: a question for the pool\'s record of a mint, and the number it was told: {l}'; of_life['numbers'].append(LABELS[[MINT[m].hex() for m in LABELS].index(l[2])])
        elif l[0] == 'getAccountInfo' and len(l) > 1: assert len(l) == 4 and l[1] == 'tree' and l[2].isdigit() and l[3].isdigit(), f'service {copy}: a question for the tree account: {l}'; of_life['trees'].append((int(l[2]), int(l[3])))
        else: assert len(l) == 1 and l[0] in ASKED, f'service {copy} asked its node something this check does not know: {l[0][:40]!r}'
    assert len(node_lives[copy]) == len(lives[copy]), f'service {copy}: one part of its relay\'s record for each of its lives'
assert sorted(questions) == ASKED, f'what the service asked its node: {sorted(questions)}'
# A transaction is handed in once with a trial run, by one copy, and after that as it is. What became of it the
# first time is what became of it every time, but for the one that was lost once: that was lost the first time, and
# passed on every time after, and there was a time after.
signature_of = {x['name']: x['signature'] for x in sent}; signature_of.update({x['name']: x['signature'] for x in never_sent})
assert lost_once == ['tick10.door'], 'the one delivery that was lost once'; again = [signature_of[n] for n in lost_once]
for sig, tries in handed_in.items():
    assert tries[0][1] == 'run_first' and all(x[1] == 'as_it_is' for x in tries[1:]) and len({x[0] for x in tries}) == 1, f'the transaction {sig[:16]}: handed in once with a trial run, and after that as it is'
    assert [x[2] for x in tries] == (['lost'] + ['passed_on'] * (len(tries) - 1) if sig in again else [tries[0][2]] * len(tries)) and (sig not in again or len(tries) >= 2), f'the transaction {sig[:16]}: what became of it each time it was handed in'
became = lambda what: [sig for sig, tries in handed_in.items() if tries[0][2] == what]
# What reached the validator through the relay, the first time or a later one.
through_the_relay = [sig for sig, tries in handed_in.items() if tries[-1][2] == 'passed_on']
# Passed on to the validator: the deliveries that landed from the service's own node, and the one the node refused.
# Lost: the six the test took off the wire for good, each of which reached the ledger later by another way, and
# the one it took off the wire once. Line closed: the one the service held when it was stopped; no ledger and no
# table of this run has its signature.
late = ['tick15.door', 'tick19.door', 'tick20.door', 'free01.door', 'free02.door', 'free04.door']; direct = [x['name'] for x in sent if x['by'] == 'service' and x['name'] not in late + lost_once]
# Every slot a copy was told is one the validator had reached, no slot before an earlier one; and every slot the
# script or a journal says a copy worked at is a slot that copy was told.
for copy, told_slots in slots_told.items(): assert told_slots == sorted(told_slots) and first_slot <= told_slots[0] and told_slots[-1] <= last_slot + 64, f'service {copy}: the slots its node told it'
worked_at = [(fields(r[4])['by'], int(fields(r[4])['told'])) for r in script if r[2] in ('tick', 'clock') and 'told' in fields(r[4])] + [(r[3], int(fields(r[4])['told'])) for r in script if r[2] == 'opening']
assert all(s in slots_told[p] for p, s in worked_at) and len(worked_at) >= 30, 'a slot the service worked at is a slot its node told it'
# And every slot a line of a journal names is one: the service writes down the slot it last read the ledger at.
assert all(x in set(slots_told[p]) for p, named in journal_slots.items() for x in named) and sum(len(v) for v in journal_slots.values()) == journal_lines - sum(life_of.values()), 'a slot a journal names is a slot the node of that copy told it'
assert sorted(became('passed_on')) == sorted(signature_of[n] for n in direct + list(UNSENT)) and sorted(became('lost')) == sorted(signature_of[n] for n in late + lost_once), "what the relay passed on, and what was lost on the way"
assert sorted(through_the_relay) == sorted(signature_of[n] for n in direct + lost_once + list(UNSENT)), 'what reached the validator from the service itself'
stopped_with = became('line_closed'); assert len(stopped_with) == 1 and stopped_with[0] not in signature_of.values() and len(handed_in) == len(signed['service']) + len(never_sent) + 1, 'the delivery the service was stopped with is on no ledger'
assert [tries[0][0] for sig, tries in handed_in.items() if sig == signature_of['tick06b.door']] == ['b'] and all(tries[0][0] == 'a' for sig, tries in handed_in.items() if sig != signature_of['tick06b.door']), 'which copy handed in what'

# ----- what was asked at the doors -----
# The test wrote down, for each copy of the service, every question it asked at the door and every answer that came:
# `@` begins a life, `> n` is question n of that life, `< n` its answer, or `-` if the process was stopped before
# it answered. Each question is the one the script's line means. Each answer is the line the script has, as the
# door words it: a JSON object whose `said` is the answer's word and whose other members are the ones that word
# has, every value a text. A question asked while a delivery was on its way stands, with its answer, between the
# question for that turn and the turn's answer.
ANSWERS = {'STATUS': ['read', 'leaves', 'markets', 'open', 'orders', 'unread', 'addresses', 'asked', 'set_aside', 'pool_proofs', 'wallet'], 'QUOTE': ['out', 'fee', 'price', 'change', 'graduates'], 'NO-QUOTE': ['why'],
           'MARKET': ['slot', 'phase', 'valuation'], 'NO-MARKET': ['why'],
           'REGISTERED': ['orders_read'], 'NOT-AN-ADDRESS': [], 'QUEUED': [], 'ASKED-BEFORE': [], 'NO-SUCH-LEDGER': [], 'NO-SUCH-MARKET': [], 'OPENING': ['instructions'], 'NOT-READY': ['why'], 'WORKED': ['turn']}
def line_of(body, what):
    """An answer of the door as the line the service means, and the instructions that came with an opening."""
    o = json.loads(body); assert isinstance(o, dict) and isinstance(o.get('said'), str) and o['said'] in ANSWERS, f'{what}: an answer this check does not know: {body[:80]}'
    members = ANSWERS[o['said']]; assert sorted(o) == sorted(['said'] + members), f"{what}: the members of the answer {o['said']}"
    if o['said'] == 'OPENING':
        ixs = o['instructions']; assert isinstance(ixs, list) and all(isinstance(i, dict) and sorted(i) == ['accounts', 'data', 'program'] and isinstance(i['accounts'], list) for i in ixs), f'{what}: the instructions of an opening'
        assert all(isinstance(a, dict) and sorted(a) == ['key', 'signer', 'writable'] and isinstance(a['signer'], bool) and isinstance(a['writable'], bool) for i in ixs for a in i['accounts']), f'{what}: the accounts of an instruction'
        return f'OPENING {len(ixs)}', ixs
    assert all(isinstance(o[m], str) for m in members), f'{what}: every value of an answer is a text'
    return (o['turn'] if o['said'] == 'WORKED' else ' '.join([o['said']] + [o[m] if m == 'why' else f'{m}={o[m]}' for m in members])), None
door_questions = 0; asked_meanwhile = 0; cut_short = 0; openings_given = []; not_questions = 0
for copy, lives_of_door in sorted(door_lives.items()):
    assert (e / f'door-{copy}.txt').is_file(), f'door-{copy}.txt: there is no record of what was asked at the door of this copy'
    text = (e / f'door-{copy}.txt').read_text(); assert text.endswith('\n'), f'door-{copy}.txt: the record does not end with the end of a line'; lines = text.splitlines(); starts = [i for i, l in enumerate(lines) if l.startswith('@ ')]
    assert starts[:1] == [0] and len(starts) == len(lives_of_door) == life_of[copy], f'door-{copy}.txt: one part for each life of the copy'
    for n, expected in enumerate(lives_of_door):
        what = f'door-{copy}.txt, life {n}'; part = lines[starts[n] + 1:starts[n + 1] if n + 1 < len(starts) else len(lines)]
        assert lines[starts[n]] == f'@ {door_how[copy][n]}' and all(l[:2] in ('> ', '< ') for l in part), f'{what}: the line it begins with says how the life was started, and every other line is a question or an answer'
        asked = [(i, l.split(' ', 4)) for i, l in enumerate(part) if l[0] == '>']; got = [(i, l.split(' ', 2)) for i, l in enumerate(part) if l[0] == '<']
        assert [q[1] for _, q in asked] == [str(i) for i in range(len(expected))] and sorted(int(a[1]) for _, a in got) == list(range(len(expected))), f'{what}: {len(expected)} questions, each with a number, each answered once or cut short'
        where_asked = [i for i, _ in asked]; where_answered = {int(a[1]): i for i, a in got}
        for k, ((_, q), x) in enumerate(zip(asked, expected)):
            assert len(q) == 5 and (q[2], q[3]) == (x['method'], x['path']), f"{what}: question {k} is {q[2:4]}; the script's line {x['line']} asks {x['method']} {x['path']}"; body = q[4]
            if x.get('wrong'):
                # What was no question: the door's own answer, a status and one word, at once.
                status, _, answer = part[where_answered[k]].split(' ', 2)[2].partition(' ')
                assert body == '' and f"{status} {json.loads(answer)['said']}" == x['answer'] and sorted(json.loads(answer)) == ['said'] and where_answered[k] == where_asked[k] + 1, f"{what}: question {k} was no question, and the door answers {x['answer']}"
                not_questions += 1; continue
            if x['path'] == '/register':
                # An address, as the script's role has it: a byte for its kind, the role's key, a zero, its second key and its
                # viewing key. Nobody's is no role's.
                o = json.loads(body); assert sorted(o) == ['address'] and x['journal'] == '/register address=' + o['address'], f'{what}: question {k}: the address that was given'
                shielded = {r: '01' + f[1] + '00' + f[4] + f[3] for r, f in roles.items()}; assert (o['address'] == shielded[x['who']] if x['who'] in shielded else o['address'] not in shielded.values()), f"{what}: question {k}: the address of {x['who']}"
            elif x['members'].get('market', '') is None and x['path'] == '/market':
                o = json.loads(body); assert sorted(o) == ['market'] and x['journal'] == f"/market market={o['market']}" and bytes.fromhex(o['market']) not in MINT.values(), f'{what}: question {k}: a market that is none of this run'
            elif x['members'].get('market', '') is None:
                o = json.loads(body); assert sorted(o) == ['ledger', 'market'] and o['ledger'] == x['members']['ledger'] and x['journal'] == f"/claim market={o['market']} ledger={o['ledger']}" and bytes.fromhex(o['market']) not in MINT.values(), f'{what}: question {k}: a market that is none of this run'
            else: assert (body == '' if x['path'] == '/status' else json.loads(body) == x['members']), f'{what}: question {k} asks {body[:120]}'
            status, _, answer = part[where_answered[k]].split(' ', 2)[2].partition(' ')
            if x['answer'] is None: assert (status, answer) == ('-', '') and (x['path'] == '/work' or copy in false_records), f'{what}: question {k} was cut short by the stop of the process'; cut_short += 1
            else:
                assert status == '200', f'{what}: question {k} was answered with status {status}'; line, ixs = line_of(answer, f'{what}, question {k}'); assert line == x['answer'], f"{what}: question {k} was answered {line!r}; the script has {x['answer']!r}"
                if ixs is not None: openings_given.append(ixs)
            # Where it stands: answered before anything else is asked, but for a turn that was asked other things during.
            inside = [j for j, y in enumerate(expected) if y['during'] is not None and y['during'] == x['line'] and x['path'] == '/work']
            if x['during'] is not None and x['during'] in own_names:
                # (Nobody asked for the turn it was asked during: no question for that turn stands around it.)
                asked_meanwhile += 1; assert where_answered[k] == where_asked[k] + 1, f'{what}: question {k} was answered before the next was asked'
            elif x['during'] is not None:
                turn = max(j for j, y in enumerate(expected[:k]) if y['path'] == '/work' and y['line'] == x['during']); asked_meanwhile += 1
                assert where_asked[turn] < where_asked[k] < where_answered[k] < where_answered[turn], f"{what}: question {k} was asked and answered while the delivery of {x['during']} was on its way"
            elif not inside: assert where_answered[k] == where_asked[k] + 1, f'{what}: question {k} was answered before the next was asked'
            door_questions += 1
# An opening the door gave is the instruction its creator handed to the ledger, or tried to: byte for byte, account
# for account, as a transaction carries them.
for ixs in openings_given:
    assert len(ixs) == 1 and any(x['by'] == 'creator' and x['data'].hex() == ixs[0]['data'] and x['program'].hex() == ixs[0]['program'] and x['metas'] == on_the_wire([meta(bytes.fromhex(a['key']), a['signer'], a['writable']) for a in ixs[0]['accounts']]) for x in sent), 'an opening the door gave is the instruction the creator delivered'
assert asked_meanwhile == 7 and cut_short == 3 and len(openings_given) == 3 and door_questions == sum(1 for r in script if r[2] in ('status', 'quote', 'market', 'register', 'claim', 'opening', 'tick', 'stop')), 'what was asked at the doors'

assert sorted(wrongs) == sorted(WRONG) and not_questions == len(WRONG), 'what was no question: each case once, each answered by the door alone'

# ----- the ledger, as the bridge heard the validator -----
# The bridge wrote down what the validator answered: for every transaction it handed in, that the validator took
# it; for every transaction of the run, where it landed, what it cost and what came of it; the blocks, with what
# each instruction invoked; and at the end what the final ledger holds. Neither the harness nor the service wrote
# that file. It says what the tables of the run say.
heard = (e / 'ledger.txt').read_text().splitlines(); version_line = heard[0].split(' '); at = 1; fed = []; fed_to = first_slot; finals = None; handed = []; waited = []
assert len(version_line) == 2 and version_line[0] == '4.3.2' and len(version_line[1]) == 64, 'ledger.txt: the pinned validator and the hash of its genesis'
while at < len(heard):
    part = heard[at].split(' '); at += 1
    if part[0] == 'SEND': assert len(part) == 3, f'ledger.txt: the validator did not take a transaction: {" ".join(part)[:160]}'; handed.append([part[1], int(part[2])])
    elif part[0] == 'WAIT': assert part[2] == 'LANDED' and len(part) == 7, f'ledger.txt: a transaction that was waited for and did not land: {" ".join(part)[:160]}'; waited.append([part[1], int(part[3]), int(part[4]), int(part[5]), part[6]])
    elif part[0] == 'FEED':
        assert finals is None and int(part[1]) == fed_to + 1 <= int(part[2]), 'ledger.txt: the blocks were read in order, each slot once'; fed_to = int(part[2]); count = int(heard[at]); fed += [l.split(' ') for l in heard[at + 1:at + 1 + count]]; at += 1 + count
    elif part[0] == 'FINAL':
        assert finals is None and int(part[1]) == last_slot and at + int(part[2]) == len(heard), 'ledger.txt: what is final is asked once, at the end, for the last slot of the run'; finals = [l.split(' ') for l in heard[at:]]; at = len(heard)
    else: raise AssertionError(f'ledger.txt: {" ".join(part)[:80]}?')
# The validator names the instruction that failed by its place in its transaction: the first, and only one.
error_of = lambda why: 'OK' if why is None else '{"InstructionError":[0,{"Custom":%d}]}' % int(re.fullmatch(r'Err\(Custom\((\d+)\)\)', why).group(1))
assert waited == [[x['signature'], x['slot'], x['fee'], x['cu'], error_of(None if x['ok'] else FAILED[x['name']])] for x in sent], 'ledger.txt: every transaction of the run, as the validator took it: its slot, its fee, its units and what came of it'
# The bridge handed in every transaction but those the service's own node passed on.
assert handed == [[x['signature'], x['bytes']] for x in sent if x['signature'] not in through_the_relay] and len(handed) == len(sent) - len(direct) - len(lost_once), 'ledger.txt: what reached the validator through the bridge, and what through the service\'s node'
# The blocks hold the instructions that succeeded, in the order of the run, each in its slot, with the accounts as
# the transaction's message has them; no instruction of a transaction that failed, and nothing of anybody else.
# After each comes what it invoked, as the validator recorded it: a line that begins with a plus.
blocks = []
for l in fed:
    if l[0] == '+': assert blocks and len(l) == 5 and l[1].isdigit() and int(l[1]) >= 2, 'ledger.txt: something an instruction invoked'; blocks[-1][1].append((int(l[1]), bytes.fromhex(l[2]), b'' if l[3] == '-' else bytes.fromhex(l[3])))
    else: blocks.append((l, []))
assert [b[0] for b in blocks] == [[str(x['slot']), x['program'].hex(), x['data'].hex(), ','.join(f'{m[0]}:{m[1]}{m[2]}' for m in x['metas'])] for x in sent if x['ok']] and fed_to >= last_slot == sent[-1]['slot'], 'ledger.txt: the blocks of the validator hold what succeeded, and only that'
assert finals == [[x['signature'], str(x['slot']), 'OK' if x['ok'] else 'ERR'] for x in sent] + [[x['signature'], 'NONE'] for x in never_sent], 'ledger.txt: the final ledger holds every transaction of the run as it was confirmed, and knows nothing of the one a node refused'
# Every transaction named a blockhash of the ledger it was sent to; the validator took none that did not.
assert len({x['signature'] for x in sent + never_sent}) == len(sent) + len(never_sent) and all(len(x['blockhash']) == 32 and x['blockhash'] != bytes(32) for x in sent + never_sent), 'signatures and blockhashes'

# ----- the pool's own record of every change of the tree -----
# The pool records a change by invoking itself with its tag 14 and the record; so a record is something an
# instruction invoked. Anybody can send the pool the same bytes. A record counts only directly under an instruction
# of the pool that changes its state: a deposit or a transaction, of the default ring or of a ring. This is what
# the service follows the tree by; here it is held against the leaves and the spent notes this checker computed
# from the instructions themselves.
RECORD = 14; CHANGES = {15: 'deposit', 16: 'transact', 17: 'merge', 18: 'ring deposit', 19: 'ring transact', 20: 'ring merge', 21: 'ring authority transact'}
def records_under(x, invoked):
    """The records that count, of what one instruction invoked: each with the tag of the instruction of the pool it
    stands under. The instruction itself ran at depth 1; what stands under something is the nearest thing before
    it that ran one level up."""
    out = []
    for i, (depth, program, data) in enumerate(invoked):
        if program != SPP or data[:1] != bytes([RECORD]): continue
        above = next(((q, d2) for h, q, d2 in reversed(invoked[:i]) if h == depth - 1), (x['program'], x['data']) if depth == 2 else None)
        if above is not None and above[0] == SPP and above[1][:1] and above[1][0] in CHANGES: out.append((above[1][0], data[1], data[2:]))
    return out
spent_by = {}
for leaf, who in spent.items(): spent_by[who] = spent_by.get(who, 0) + 1
next_leaf = 0; next_in_queue = 1; records_read = {'deposit': 0, 'ring deposit': 0, 'ring transact': 0}; looked_like_one = 0
for x, (_, invoked) in zip([x for x in sent if x['ok']], blocks):
    name = x['name']; looked_like_one += sum(1 for _, q, d2 in [(1, x['program'], x['data'])] + invoked if q == SPP and d2[:1] == bytes([RECORD]))
    found = records_under(x, invoked); mine = made.get(name, []); inputs = spent_by.get(name, 0)
    if not mine: assert not found and not inputs, f'{name}: the pool recorded a change of the tree where this check computes none'; continue
    assert len(found) == 1 and [n['leaf'] for n in mine] == list(range(next_leaf, next_leaf + len(mine))), f'{name}: one record of the pool, for the next leaves'
    under, kind, body = found[0]; r = Reader(body, f'{name}: the record of the pool'); records_read[CHANGES[under]] += 1
    if kind == 1:
        # A deposit: the pool writes the whole record. No note is spent; each output is a leaf with its tag and
        # what the pool publishes of it; then the place of the first leaf, the tree, and the lamports or tokens
        # that moved.
        assert under in (15, 18) and inputs == 0 and r.u(4) == 0, f'{name}: a deposit spends nothing'; leaves_ = []
        for _ in range(r.u(4)): r.take(32); leaves_.append(r.take(32)); r.take(r.u(4))
        assert r.u(4) == 0, f'{name}: no message'; r.take(33 + 16); first = r.u(8); into = r.take(32)
        moved = [(r.u(1), r.u(8), r.option32()) for _ in range(r.u(4))]; r.end()
        assert leaves_ == [f32(n['hash']) for n in mine] and all(flag == 1 for flag, _, _ in moved) and sum(v for _, v, _ in moved) == sum(n['amount'] for n in mine), f'{name}: the leaves and the amounts the pool recorded are the ones computed here'
    else:
        # A transaction: the pool writes the places it assigned -- where the first spent note stands in the queue
        # of this tree, and where the first new leaf stands in the tree. The rest is in the instruction.
        assert kind == 2 and under == 19 and inputs >= 1, f'{name}: a transaction of the ring'
        queues = [(r.take(32), r.u(8)) for _ in range(r.u(4))]; into = r.take(32); first = r.u(8); r.end()
        assert queues == [(tree, next_in_queue)], f'{name}: its spent notes take the next places in the queue of this tree'
    assert (first, into) == (next_leaf, tree), f'{name}: the pool recorded leaf {first} as the first; computed here: {next_leaf}'; next_leaf += len(mine); next_in_queue += inputs
assert next_leaf == N and next_in_queue == 1 + len(spent) == 1 + queue and sum(records_read.values()) == history and records_read['deposit'] == len(outside) == 4, 'the pool recorded every change of the tree, and no other'
# What looked like a record and was none: the bytes the stranger sent the pool.
assert looked_like_one == sum(records_read.values()) + len(forged), 'bytes that look like a record of the pool: its own, and the ones a stranger sent'

# ----- the ledger is this candidate's -----
# The validator reported the hash of its genesis. The genesis file of the ledger folder has that hash, and it holds
# the three program files of this candidate and every starting account this candidate wrote, each whole: address,
# lamports, data, owner. It also says how long a slot is.
genesis_bin = (ld / 'genesis.bin').read_bytes(); assert sha(genesis_bin).hex() == version_line[1], 'the genesis file of the ledger is not the genesis the validator reported'
LOADER = b58('BPFLoaderUpgradeab1e11111111111111111111111'); EVER = (2**64 - 1).to_bytes(8, 'little')
def record(address, lamports, data, owner, executable): return address + lamports.to_bytes(8, 'little') + len(data).to_bytes(8, 'little') + data + owner + bytes([executable])
starting = [l.split('\t') for l in (gn / 'accounts.tsv').read_text().splitlines()]; assert len(starting) == 4 + 10 + 9 + 4 and all(len(r) == 4 for r in starting), 'accounts.tsv: the tree, the pool\'s three accounts, ten wallets, three tokens with their vaults and their creator\'s accounts, the pool\'s record of each token and its counter'
for address, owner, lamports, data in starting:
    data = b'' if data == '-' else bytes.fromhex(data); assert genesis_bin.count(record(bytes.fromhex(address), int(lamports), data, bytes.fromhex(owner), 0) + EVER) == 1, f'the genesis of the ledger does not hold the starting account {address}'
begun = {r[0]: (r[1], int(r[2]), r[3]) for r in starting}
assert all(begun[key[r].hex()] == (SYSTEM.hex(), WALLET, '-') for r in ROLES) and begun[tree.hex()][0] == SPP.hex() and len(begun[tree.hex()][2]) == 2 * 40080 and begun[custody.hex()] == (SYSTEM.hex(), rent(0), '-'), 'the wallets, the tree and custody at the start'
for m in LABELS:
    mint_data = bytes.fromhex(begun[MINT[m].hex()][2]); vault_data = bytes.fromhex(begun[vault[m].hex()][2]); held_data = bytes.fromhex(begun[creator_tokens[m].hex()][2])
    assert len(mint_data) == 82 and num(mint_data[36:44]) == SUPPLY and mint_data[44] == 6 and mint_data[4:36] == key['creator'], f'{m}: the mint at the start: the whole supply, six decimals'
    assert (vault_data[:32], num(vault_data[64:72]), held_data[:32], held_data[32:64], num(held_data[64:72])) == (MINT[m], 0, MINT[m], key['creator'], SUPPLY), f'{m}: the vault is empty and its creator holds the supply at the start'
# The pool's registry at the start, byte for byte: a record is one byte that says what it is (5), seven that are
# nothing, the mint, and the number; the counter is one byte (6), seven that are nothing, and the next number.
for m in LABELS:
    assert begun[registry[m].hex()] == (SPP.hex(), rent(48), (b'\x05' + bytes(7) + MINT[m] + NUMBER[m].to_bytes(8, 'little')).hex()) and not on_curve(registry[m]), f'{m}: the pool\'s record of the mint at the start, with its number'
assert begun[token_counter.hex()] == (SPP.hex(), rent(16), (b'\x06' + bytes(7) + NEXT_NUMBER.to_bytes(8, 'little')).hex()), 'the pool\'s counter of its tokens at the start'
programs = [l.split('\t') for l in (gn / 'programs.tsv').read_text().splitlines()]
assert [(r[0], r[1]) for r in programs] == [('pool', SPP.hex()), ('token_program', TOKEN.hex()), ('program', RING_ID.hex())] and [r[2] for r in programs] == ['spp.so', 'token.so', 'sbf/ghost_atomic_cpi_gate.so'], 'programs.tsv: the three programs and their files'
for what, address, file in programs:
    # A program of the upgradeable loader is two accounts: one that names the other, and the other with the file
    # after 45 bytes that say since when it is there and who may replace it: here, thirty-two zero bytes, an
    # address no signature verifies for.
    elf = (c / file).read_bytes(); data_address = pda([bytes.fromhex(address)], LOADER); body = b'\x03\x00\x00\x00' + bytes(8) + b'\x01' + bytes(32) + elf
    assert genesis_bin.count(bytes.fromhex(address) + rent(36).to_bytes(8, 'little') + (36).to_bytes(8, 'little') + b'\x02\x00\x00\x00' + data_address + LOADER + b'\x01') == 1, f'the genesis of the ledger does not hold the program {what}'
    assert genesis_bin.count(data_address + rent(len(body)).to_bytes(8, 'little') + len(body).to_bytes(8, 'little') + body + LOADER + b'\x00') == 1, f'the genesis of the ledger does not run the file {file} as {what}, or somebody may replace it'
# The end of a genesis file: the ticks a slot, an unused number, the length of a tick (6.25 ms, no tick count, no
# hash count), then fees, rent, inflation, the epoch schedule and the kind of cluster (3: development).
tail = genesis_bin[-173:]; ticks_per_slot = num(tail[:8]); tick_seconds, tick_nanos = struct.unpack('<QI', tail[16:28])
assert tail[28:30] == b'\x00\x00' and (tick_seconds, tick_nanos) == (0, 6_250_000) and num(tail[-4:]) == 3 and ticks_per_slot in (64, 128, 256, 512), 'the genesis file: its clock and its kind'
assert struct.unpack('<QdB', tail[-(4 + 33 + 48 + 17):-(4 + 33 + 48)]) == (6960, 1.0, 50), 'the genesis file: its rent'
slot_seconds = ticks_per_slot * tick_nanos / 1e9

# ----- how long things took -----
# The run measured itself: how long each transaction took to be confirmed, and each turn of the service, with how
# much of the turn was waiting for the ledger. Nothing is concluded from the seconds here; the slots are the
# ledger's. A delivery must land within its window, which begins at the slot the service was told and is at most
# 32 slots long: how much of that each delivery used is counted here.
timing = [l.split('\t') for l in (sn / 'timing.tsv').read_text().splitlines()]; assert all(len(r) == 5 for r in timing), 'timing.tsv'
confirmed_ms = {r[1]: int(r[3]) for r in timing if r[0] == 'transaction'}; turn_ms = {r[1]: (int(r[2]), int(r[3]), int(r[4])) for r in timing if r[0] == 'turn'}
assert list(confirmed_ms) == [x['name'] for x in sent] and all(int(r[2]) == x['slot'] for r, x in zip((r for r in timing if r[0] == 'transaction'), sent)), 'timing.tsv: one line for every transaction, in order'
assert set(turn_ms) == set(STORY) and all(turn_ms[r[3]][0] == int(fields(r[4])['told']) for r in script if r[2] in ('tick', 'clock')), 'timing.tsv: one line for every turn, with the slot the service was told'
whole_run = [r for r in timing if r[0] == 'run']; assert len(whole_run) == 1 and len(timing) == len(sent) + len(STORY) + 2 and int(whole_run[0][2]) >= last_slot - first_slot > 0, 'timing.tsv: one line for the run as a whole'
# The while in which nothing happened and the life that works by itself was asked nothing: how often it asked its
# node for the newest slot. It looks every so many milliseconds, and a look asks once, or twice if it works a turn.
quiet = [r for r in timing if r[0] == 'quiet']; assert len(quiet) == 1 and quiet[0][1] == 'quiet00' and (int(quiet[0][3]), int(quiet[0][4])) == (2000, 400) and 1 <= int(quiet[0][2]) <= 2 * (2000 // 400 + 2), f'timing.tsv: the quiet while: {quiet}'
quiet_looks = int(quiet[0][2])
slot_ms_measured = round(int(whole_run[0][3]) / int(whole_run[0][2]))    # how long a slot really lasted on this machine
by_service = [d for d in deliveries if d['by'] == 'service']; by_creator = [d for d in deliveries if d['by'] == 'creator']
by_others = [d for d in deliveries if d['by'] not in ('service', 'creator')]; assert [(d['name'], d['by']) for d in by_others] == [('tick20_by_a_stranger.door', 'stranger')], 'one delivery of the service was delivered by a stranger'
assert len(by_service) == 15 and len(by_creator) == 3 and all(d['from_slot'] <= d['landed'] <= d['last'] <= d['from_slot'] + 32 for d in deliveries), 'every delivery landed inside its window'
assert [d['name'] for d in deliveries if d['staged']] == ['t400_open_alone.door'] and all(d['from_slot'] < d['landed'] for d in deliveries), 'one delivery went the old way; none landed in the slot it was decided in'
used = lambda ds: [min(d['landed'] - d['from_slot'] for d in ds), max(d['landed'] - d['from_slot'] for d in ds)]
# How long a delivery took, for the turns that delivered and heard so: from the command to the answer.
delivered_turns = [n for n, v in outcome.items() if v != 'idle' and ',' not in v and n not in own_names]; prepare = [turn_ms[n][1] - turn_ms[n][2] for n in delivered_turns]; whole = [turn_ms[n][1] for n in delivered_turns]; assert len(delivered_turns) == 7 + 2, 'the turns that delivered and heard so: seven through the market door, two through the refund door'
# The fill of alice's first order was proven for a window that ends with her order, not 32 slots on; the turn after
# her short order came after its last slot, and within the life of bob's order at a price nobody sells at.
clamped = next(d for d in by_service if d['name'] == 'tick03.door'); assert clamped['last'] == orders['t300_buy_alice']['last_slot'] < clamped['from_slot'] + 32, 'tick03: a window that ends where the order does'
assert all(d['last'] == d['from_slot'] + 32 for d in deliveries if d['name'] != 'tick03.door'), 'every other window is 32 slots long'
# The delivery that was only late landed three slots or more after the slot its turn was told, and still inside its
# window. So did the one that was lost once: how long the service waited before it handed it in again is measured in
# seconds, by the test, and not in slots. The one the service was stopped after landed like any other.
found = next(d for d in by_service if d['name'] == 'tick19.door'); assert found['landed'] - found['from_slot'] >= 3 and found['landed'] <= found['last'], 'tick19: late, and inside its window'
found = next(d for d in by_service if d['name'] == 'tick10.door'); assert found['from_slot'] < found['landed'] <= found['last'], 'tick10: handed in again, and inside its window'
assert left['tick21'] == {'t300_order_for_a_dead_end': 'set aside', 't400_buy_bob': 'a market it does not run', 't300_short_order_for_a_dead_end': 'kept back', 't300_buy_bob_low': 'refused by the rules'} and orders['t300_buy_alice_late']['last_slot'] < turn_ms['tick21'][0] <= orders['t300_buy_bob_low']['last_slot'], 'tick21: what the service left alone, and why'
# The refunds of the service. Two orders were paid back by it: the stranger's small one, a public deposit, and
# alice's short one, made of shielded notes. Each had lapsed when the service was told its slot; each door landed
# after that slot and within 32 slots of it; each was the oldest order the service could pay back in a turn that
# had nothing to pay and nothing to fill. The order paid back in tick21 was not the oldest that had lapsed: the
# short order for the dead end is older, and the service kept that back in the same turn. In the turn the
# stranger's small order was paid back, the order for the market the service does not run was still good, and so
# was the first order for the dead end, which is set aside and never lapses.
assert [(r['name'], r['order'], r['way']) for r in refunds_by_service] == [('tick14.door', 't300_dust_of_a_stranger', 'public'), ('tick21.door', 't300_buy_alice_late', 'hidden')] and all(orders[r['order']]['last_slot'] < r['told'] < r['landed'] <= r['told'] + 32 for r in refunds_by_service), f'the refunds of the service: {refunds_by_service}'
assert orders['t300_short_order_for_a_dead_end']['seq'] < orders['t300_buy_alice_late']['seq'] and orders['t300_short_order_for_a_dead_end']['last_slot'] < turn_ms['tick21'][0] and orders['t300_short_order_for_a_dead_end']['spent_by'] is None, 'tick21: the order kept back is older than the one paid back, had lapsed, and is left'
assert left['tick14'] == {'t300_order_for_a_dead_end': 'set aside', 't200_buy_bob': 'a market it does not run'} and orders['t400_buy_bob']['last_slot'] >= turn_ms['tick21'][0], 'tick14: what the service left alone; tick21: the order for the market it does not run was still good'
# Filling comes before paying back. The turn before the one that paid the stranger's small order back was told a
# slot after that order's last, too: it found an order it could fill, filled it, and left the small one where it
# was.
assert left['tick13'] == {'t300_order_for_a_dead_end': 'set aside', 't300_dust_of_a_stranger': 'lapsed'} and orders['t300_dust_of_a_stranger']['last_slot'] < turn_ms['tick13'][0] < turn_ms['tick14'][0] and STORY['tick13'] == 'fills t300_buy_bob_to_graduation', 'tick13: an order that could be paid back waited while another was filled'
# Every life after that one met the short order for the dead end, and found out once that it cannot be paid back:
# the turn says so, and no later turn of the same life does.
assert kept_backs == {'a': ['t300_short_order_for_a_dead_end'] * 4} and [r[3] for r in script if r[2] in ('tick', 'clock') and 'kept_back=' in r[5]] == ['tick21', 'tick23', 'free00', 'free05'] and left['tick24'].get('t300_short_order_for_a_dead_end') == 'kept back', f'the orders kept back: {kept_backs}'
# The refunds makers sent after the service's: one for each order the service paid back, each refused by the pool.
assert came_second == ['t300_refund_dust', 't300_refund_alice'], f'the refunds that came second: {came_second}'
assert left['tick04'] == {'t300_order_for_a_dead_end': 'set aside', 't300_dust_of_a_stranger': 'a fee below the least'} and left['tick03'] == {} and left['tick05'].get('t300_sell_alice') == 'refused by the rules', 'what the service left alone in other turns, and why'

# ----- the record each copy kept of the ledger -----
# A copy writes every block that held something for it into a file in its work folder, and a later life reads the
# ledger from there. The file is read here from its first byte: every line is whole and follows the line before it.
# What it holds is what the validator's blocks hold, as the bridge heard them: every transaction of this run that
# succeeded, in its slot, with what it named and what it invoked, and nothing else. A life begins where the record
# of the life before it ended, or one line earlier if that line was cut off; it asks its node for no block before
# that, and for every block after it, once.
def record_of(copy):
    kept = c / 'work' / f'service-{copy}' / 'record.bin'; assert kept.is_file(), f'service {copy}: this copy of the service left no record of the ledger'
    held = kept.read_bytes(); at = 0; chain = bytes(32); out = []
    while at < len(held):
        n = int.from_bytes(held[at:at + 4], 'little'); line = held[at + 4:at + 4 + n]; link = held[at + 4 + n:at + 36 + n]
        assert n >= 9 and len(link) == 32 and sha(chain + line) == link, f'the record of {copy}: a line that is not whole, or does not follow the line before it'
        out.append((line[0], int.from_bytes(line[1:9], 'little'), line[9:])); chain = link; at += 36 + n
    return out
def groups_in(holds, what):
    at = 0
    def take(n):
        nonlocal at
        assert at + n <= len(holds), f'{what}: it ends in the middle of something'; at += n; return holds[at - n:at]
    def one():
        program = take(32); height = int.from_bytes(take(4), 'little'); accounts = [take(32) for _ in range(int.from_bytes(take(4), 'little'))]; return program, height, accounts, take(int.from_bytes(take(4), 'little'))
    groups = []
    for _ in range(int.from_bytes(take(4), 'little')): inner = int.from_bytes(take(4), 'little'); groups.append((one(), [one() for _ in range(inner)]))
    assert at == len(holds), f'{what}: something is left behind its last instruction'; return groups
in_block = {x['slot']: (x, invoked) for x, (_, invoked) in zip([x for x in sent if x['ok']], blocks)}; leaf_slot = [int(r[1]) for r in leaf_rows]
BEGAN, BLOCK, NOTHING = 0, 1, 2; MARK = 16; records = {}; blocks_read_again = 0; number_questions = 0
created_slot = {m: next(x['slot'] for x in sent if x['name'] == f'create_{m}') for m in LABELS}
for copy in sorted(lives):
    lines = record_of(copy); slots = [sl for _, sl, _ in lines]; without = false_records[copy][1] if copy in false_records else None
    began = lives[copy][0].get('began'); begun = first_slot if began is None else lives[copy][0]['record']
    if began is None: assert lines[0] == (BEGAN, first_slot, b''), f'the record of {copy}: it begins where the run began, with a tree that holds nothing'
    else:
        # A copy that began with the tree as the ledger held it: the first line of its record has that tree, as the
        # tree account keeps it: its leaves, its root, and for every level the subtree to the left. What it will
        # ever need of those is the level at which the next leaf stands to the right, and those are the ones
        # computed here; the others the pool leaves as they were.
        leaves_then, root_then, left_then = began; held = lines[0][2]; assert lines[0][:2] == (BEGAN, begun) and len(held) == 40 + 32 * HEIGHT and int.from_bytes(held[:8], 'little') == leaves_then and held[8:40] == root_then, f'the record of {copy}: it begins with the tree as the ledger held it'
        assert all(held[40 + 32 * level:72 + 32 * level] == left_then[level] for level in range(HEIGHT) if leaves_then >> level & 1) and sum(leaves_then >> level & 1 for level in range(HEIGHT)) >= 2, f'the record of {copy}: what the pool keeps to go on from'
    assert all(k in (BLOCK, NOTHING) for k, _, _ in lines[1:]) and slots == sorted(set(slots)), f'the record of {copy}: it goes on slot by slot'
    assert [sl for k, sl, _ in lines if k == BLOCK] == [sl for sl in sorted(in_block) if begun < sl <= slots[-1] and sl != without] and (without is None or without in in_block), f'the record of {copy}: one line for every block that held something, from where it began up to its last'
    for i, (k, sl, holds) in enumerate(lines[1:], 1):
        if k == NOTHING: assert holds == b'' and sl >= slots[i - 1] + MARK, f'the record of {copy}: a line for a while in which there was nothing, {MARK} slots at least'; continue
        x, invoked = in_block[sl]; groups = groups_in(holds, f'the record of {copy}, slot {sl}'); assert len(groups) == 1, f'the record of {copy}, slot {sl}: one instruction, as its transaction had'
        outer, inner = groups[0]; assert outer == (x['program'], 1, [bytes.fromhex(m[0]) for m in x['metas']], x['data']) and [(h, q, dd) for q, h, _, dd in inner] == invoked, f"the record of {copy}, slot {sl}: {x['name']} as the validator's block has it, with what it invoked"
    for n, (life, node) in enumerate(zip(lives[copy], node_lives[copy])):
        what = f'service {copy}, life {n}'; before = node_lives[copy][n - 1] if n else None
        if copy in false_records: reached = slots[-1]; leaves_read = sum(1 for sl in leaf_slot if sl < without)
        else:
            # Where the life before it stopped reading: the last slot its node told it. Its record reached the last
            # line at or before that; one line earlier, if that line was cut off before this life began.
            reached = begun if before is None else [sl for sl in slots if sl <= max(before['slots'] + [lives[copy][n - 1]['record']])][-1 - life['torn']]
            leaves_read = sum(1 for sl in leaf_slot if sl <= reached) if began is None else began[0] + sum(1 for sl in leaf_slot if begun < sl <= reached)
        assert (life['record'], life['leaves']) == (reached, leaves_read), f"{what}: its journal says its record reached slot {life['record']} with {life['leaves']} leaves; this check finds slot {reached} and {leaves_read} leaves"
        # The pool's record of a mint: a life asks its node for it once for every market it reads of, in the order
        # the creations stand on the ledger: first those in its record, then those in the blocks it asks its node
        # for. (A copy that began with the tree as the ledger held it knows no market that was created before; a
        # copy on a record with a block taken out does not read that block.)
        read_up_to = max(node['blocks'] + [reached]); want_numbers = [m for m in sorted(created_slot, key=created_slot.get) if begun < created_slot[m] <= read_up_to and created_slot[m] != without]
        assert node['numbers'] == want_numbers, f"{what}: the pool's records it asked its node for: {node['numbers']}; this check expects {want_numbers}"; number_questions += len(want_numbers)
        if node['blocks']:
            assert sorted(set(node['blocks'])) == list(range(reached + 1, max(node['blocks']) + 1)) and max(node['blocks']) <= max(node['slots']), f'{what}: it asks its node for every block behind its record up to the slot it was told, and for none before'
        if life['torn']: blocks_read_again += sum(1 for sl in in_block if reached < sl <= max(before['slots']))
        # The tree account: once for the tree it has read, when it first looks; then once for every proof it makes.
        # What it was shown then is what the script accounts for: as many leaves as it had read, or one more.
        if began is not None and n == 0:
            # (A copy that begins with the tree as the ledger holds it asks for the tree account once more, first of all.)
            assert node['trees'] and node['trees'][0][0] == began[0], f'{what}: the tree it began with'; node = dict(node, trees=node['trees'][1:])
        if node['slots']:
            assert node['trees'] and node['trees'][0][0] == sum(1 for sl in leaf_slot if sl <= node['slots'][0]) and [seen for seen, _ in node['trees'][1:]] == life['trees'], f"{what}: the tree account as it was shown to it: {node['trees']} / {life['trees']}"
        else: assert not node['trees'] and not life['trees'], f'{what}: a life that never looked at the ledger'
    # The end of a record: the last block that held something at or before the last slot the copy's node told it.
    # (What its lives before the last left out, the life after each would have asked for again: see above.)
    if copy not in false_records:
        told_last = max(node_lives[copy][-1]['slots'] + [lives[copy][-1]['record']])
        assert [sl for k, sl, _ in lines if k == BLOCK][-1:] == [sl for sl in sorted(in_block) if begun < sl <= told_last][-1:], f'the record of {copy}: it ends with the last block that held something before the copy was stopped'
    records[copy] = dict(lines=len(lines), blocks=sum(1 for k, _, _ in lines if k == BLOCK), whiles_with_nothing=sum(1 for k, _, _ in lines if k == NOTHING), last_slot=slots[-1])
# Where the newest root of the tree account stood each time it was shown: the pool makes one root for every slot in
# which the tree changed, so its place follows from how many leaves the account held.
assert all(index == len({leaf_slot[i] for i in range(seen)}) for v in node_lives.values() for of_life in v for seen, index in of_life['trees']), 'the tree account as it was shown to the service: the place of its newest root'
assert records['a']['whiles_with_nothing'] >= 1 and blocks_read_again >= 1 and sum(l['torn'] for v in lives.values() for l in v) == 1 and not torn, 'one record was cut off once, and the blocks behind the cut were read again'
# The record that was not this ledger's is the record of another copy without one of its blocks; the copy that was
# started on it read a tree with fewer leaves than the ledger's, and stopped.
assert list(false_records) == ['x'] and records['x']['blocks'] == sum(1 for sl in in_block if sl <= records['x']['last_slot']) - 1 and lives['x'][0]['leaves'] < sum(1 for sl in leaf_slot if sl <= records['x']['last_slot']), 'the record that was not this ledger\'s'
assert record_of('x') == [l for l in record_of(false_records['x'][0]) if l[:2] != (BLOCK, false_records['x'][1])] and len(record_of('x')) == len(record_of(false_records['x'][0])) - 1, 'the record that was not this ledger\'s is the record of the copy it was made of, without the line of one block'
assert (e / 'service-x.stderr.txt').is_file() and 'is not this ledger\'s; it stops' in (e / 'service-x.stderr.txt').read_text(), 'what a copy says when the tree it read is not the ledger\'s'

# ----- what the indexer of the run was asked -----
# The test's indexer wrote down every question: what it did with it, and the nullifiers that were asked about. Each
# is a proof a copy that was given the indexer made, in order: the nullifiers of the notes that delivery spends.
assert (e / 'indexer.txt').is_file(), 'the indexer of the run left no record of what it was asked'
said_by_the_indexer = [l.split('\t') for l in (e / 'indexer.txt').read_text().splitlines()]
assert [(l[0], l[1].split(' ')) for l in said_by_the_indexer] == indexer_asked and all(len(l) == 2 for l in said_by_the_indexer), f'what the indexer was asked: {len(said_by_the_indexer)} questions; the script accounts for {len(indexer_asked)}'
indexer_did = {how: sum(1 for l in said_by_the_indexer if l[0] == how) for how in ('honest', 'lies', 'silent')}; assert all(indexer_did.values()), f'the indexer answered, lied and said nothing, each once at least: {indexer_did}'
# What the public was shown: every answer is the view computed here. Some were behind the ledger: a door had
# passed for that market since the view was fixed.
assert len(views_asked) >= 6 and sum(1 for v in views_asked if v[4]) >= 1, f'what the public was shown: {views_asked}'

# ----- the run, as its log says -----
log = (e / 'service-run.txt').read_text().splitlines(); turns = sum(1 for r in script if r[2] == 'tick'); starts = sum(1 for r in script if r[2] == 'spawn')
count = lambda kind: sum(1 for x in summary if x['kind'] == kind)
own_deliveries = [r[3] for r in script if r[2] == 'clock' and 'delivered=' in r[5]]; assert len(own_deliveries) + len(own_turns) + len(stopped_on_the_way) == sum(1 for r in script if r[2] == 'clock') == len(own_names), 'the turns nobody asked for'
# The orders of the run: how each was made, and what became of it. (Two more deposits looked like orders and paid an
# address nothing can be encrypted to: the service set the one aside and kept the other back, and both are left.)
orders_by = {'from_shielded_notes': hidden_orders, 'by_public_deposit': sum(1 for n, o in orders.items() if o['way'] != 'hidden' and fate_of[n] != 'left'),
             'filled': sum(1 for v in fate_of.values() if v.startswith('filled ')), 'paid_back': sum(1 for v in fate_of.values() if v.startswith('paid back '))}
assert orders_by == {'from_shielded_notes': 8, 'by_public_deposit': 10, 'filled': 13, 'paid_back': 5} and sum(1 for v in fate_of.values() if v == 'left') == 2, f'the orders of the run: {orders_by}'
# ----- what every wallet finds with the pool's SDK -----
# At the end of the run every wallet read the transactions of the ring with the pool's SDK and with the pool's
# registry as the ledger held it, its own viewing key tried on every output: an output of this ring does not name
# its recipient, and left as it stands the SDK passes over it. What the SDK found is written down, a line a note:
# whose it is, its leaf, its asset and the number the note names the asset by, its amount, its commitment, and
# whether the SDK holds it unspent. Here that is held against the notes this check computed itself: every note a
# transaction of the ring paid to one of the people -- by a door, by a refund door, or as what was left of a note
# an order was made of -- stands in it once, under the pool's number for its asset, and nothing else does; and a
# note is unspent exactly if no transaction of the run spent its nullifier. The file does this with the SDK's
# own two calls, on transactions it changed in nothing but the one key.
scan = table('wallet-scan.tsv', 7); spent_in_the_run = {r[3] for r in rec}; paid_by_the_ring = [r for r in note_rows if r[9] in ('paid', 'change', 'refund', 'rest')]
assert all(r[2] in PEOPLE for r in paid_by_the_ring) and all(r[9] not in ('paid', 'change', 'refund', 'rest') for r in note_rows if r not in paid_by_the_ring), 'the notes a transaction of the ring paid to one of the people'
want_scan = [row for _, row in sorted(((PEOPLE.index(r[2]), int(r[0])), [r[2], r[0], r[3], str(SOL_NUMBER if r[3] == 'sol' else NUMBER[r[3]]), r[4], r[7], str(int(r[8] not in spent_in_the_run))]) for r in paid_by_the_ring)]
assert scan == want_scan and len(scan) == 27 and sum(1 for r in scan if r[2] != 'sol') == 10 and {r[3] for r in scan} == {'1', '3', '4'}, f'wallet-scan.tsv: what every wallet found with the pool\'s SDK is the notes computed here, each under the pool\'s number: {len(scan)} lines, {len(want_scan)} expected'
ring_transactions = hidden_orders + count('market door') + count('refund door') + count('market door, staged') + count('refund door, staged')
read_line = f"GHOST V58A EVERY WALLET READ THE RING WITH THE SDK OF THE POOL AND THE REGISTRY OF THE LEDGER, ITS OWN VIEWING KEY TRIED ON EVERY OUTPUT transactions={ring_transactions} wallets={len(ROLES)} notes={len(scan)} unspent={sum(1 for r in scan if r[6] == '1')} numbers={NUMBER['t300']},{NUMBER['t200']},{NUMBER['t400']}"
assert read_line in log and ring_transactions == 32, f'the reading of the ring: {read_line}'
assert harness_source.count('decrypt(&w.w[i].keys,&tried,&registry)') == 1 and harness_source.count('verify_owned(&w.w[i].keys,&seen)') == 1 and harness_source.count('AssetRegistry::new(') == 1 and harness_source.count('s.payload[BODY_KEY].copy_from_slice(own.as_bytes())') == 1 and harness_source.count('assert!(decrypt(&w.w[i].keys,&ring_read,&registry).is_ok_and(|x|x.utxos.is_empty()),"{who}: the pool\'s SDK passes over the outputs of this ring as they stand");') == 1, 'how the wallets read the ring: the SDK\'s two calls, the ledger\'s registry, and the one key'
# The registry of the pool is asked for by nobody but the service and, at the end, this reading: no transaction of
# the run names a registry account or the counter, so both are at the end what they were at the start.
assert not any(r[2] in {registry[m].hex() for m in LABELS} | {token_counter.hex()} for r in acc), 'no transaction of the run names the pool\'s registry or its counter'
assert number_questions == sum(len(n['numbers']) for copy in node_lives for n in node_lives[copy]) and number_questions >= 3 * 6, 'the questions for the pool\'s records of the mints, over all lives'
ran = (f"GHOST V58A THE SUITE RAN markets=3 run_by_the_service=2 run_by_their_creator=1 service_starts={starts} turns={turns} turns_nobody_asked_for={len(own_names)} deliveries_nobody_asked_for={len(own_deliveries)} orders=18 filled=13 paid_back=5 doors_with_their_payload={count('market door')} "
       f"refund_doors_with_their_payload={count('refund door')} doors_with_a_stage={count('market door, staged')} refund_doors_with_a_stage={count('refund door, staged')} deposits=19 deposits_at_the_pool_itself={count('deposit at the pool itself')} pool_proofs_of_the_clients=15 "
       f"failed_on_the_ledger={len(refusal_rows)} refused_before_it_was_sent={len(unsent_rows)} leaves={N} history={history} instructions={len(ix_rows)} transactions={len(sent)} final={len(sent)} largest_transaction={max(x['bytes'] for x in sent)} first_slot={first_slot} last_slot={last_slot}")
assert ran in log and (starts, turns, N, history, len(ix_rows), len(refusal_rows), len(unsent_rows), len(script), len(sent), count('market door'), count('refund door'), count('market door, staged'), count('refund door, staged')) == (10, 26, 99, 55, 64, 14, 1, 186, 78, 18, 4, 1, 1) and (len(own_turns), len(own_deliveries), len(stopped_on_the_way)) == (2, 3, 1), f'the run: {ran}'
# What the run says of the refunds, said again here from what this check computed.
back_line = (f"GHOST V58A THE SERVICE PAID BACK BY ITSELF THE ORDERS WHOSE LAST SLOT HAD PASSED, AND KEPT BACK THE ONE NOBODY CAN BE PAID FOR paid_back_by_the_service={len(refunds_by_service)} of_them_made_of_shielded_notes={sum(1 for r in refunds_by_service if r['way'] == 'hidden')} "
             f"kept_back={len({n for v in kept_backs.values() for n in v})} lives_that_found_that_out={sum(len(v) for v in kept_backs.values())} paid_back_by_their_makers={orders_by['paid_back'] - len(refunds_by_service)} refunds_of_makers_that_came_second={len(came_second)}")
assert back_line in log and orders_by['paid_back'] - len(refunds_by_service) == 3, f'the refunds of the run: {back_line}'
assert 'test result: ok. 1 passed; 0 failed' in ' '.join(log), 'the harness passed'
for p in ('a', 'b'):
    err = (e / f'service-{p}.stderr.txt').read_text()
    # Each time a copy of the service met an order for the dead end -- when it built the fill of the one, or the
    # refund of the other -- the failure it caught is in its error stream.
    caught = set_asides[p] + len(kept_backs.get(p, [])); assert err.count('NonContributoryKey') == caught and set_asides[p] >= 1, f'service {p}: the failures it caught, and set an order aside or kept one back for: {err.count("NonContributoryKey")} / {caught}'

# ----- summary -----
by_kind = {}
for srow in summary: by_kind.setdefault(srow['kind'], []).append(srow)
# The largest transaction of each kind, in bytes. They are the same on every machine: nothing in a transaction of
# this run has a length that depends on what it hides.
SIZES = {'registration': 324, 'activation': 260, 'create market': 515, 'deposit': 871, 'market door': 2299, 'public order': 673, 'hidden order': 1192, 'refund door': 1238, 'stage begin': 1200, 'stage write': 356, 'market door, staged': 923, 'refund door, staged': 528,
         'deposit at the pool itself': 369, 'record forged': 366}
sizes = {k: max(x['transaction_bytes'] for x in v) for k, v in by_kind.items()}; units = {k: [min(x['compute_units'] for x in v), max(x['compute_units'] for x in v)] for k, v in by_kind.items()}; asked = {k: v[0]['units_asked'] for k, v in by_kind.items()}
# What the new format is for: no door that landed with its payload would fit a transaction of the old format,
# with its 1232 bytes; everything else that landed would, the two doors that went the old way among it. The
# largest transaction of the run is the stranger's, with a payload one byte too long; the largest that landed is a
# fill.
with_payload = [x for x in sent if x['program'] == RING_ID and x['data'][0] in (MARKET_DOOR + WITH_PAYLOAD, REFUND_DOOR + WITH_PAYLOAD)]
assert len(with_payload) == 18 + 4 + 14 and all(x['old_bytes'] > 1232 for x in with_payload if x['ok']) and all(x['old_bytes'] <= 1232 for x in sent if x['ok'] and x not in with_payload), 'what fits the old format, and what does not'
largest = max(sent, key=lambda x: x['bytes']); assert (largest['name'], largest['bytes'], len(largest['data'])) == ('t300_open_padded.door', 2907, 1 + 433 + LARGEST + 1) and all(x['bytes'] <= 4096 for x in sent), 'the largest transaction of the run'
assert sizes == SIZES, f'sizes: {sizes}'
assert all(len({x['units_asked'] for x in v}) == 1 for v in by_kind.values()) and all(units[k][1] < asked[k] for k in by_kind), 'every transaction asked for more units than it took'
assert {x['transactions'] for x in by_kind['market door']} == {1} and {x['transactions'] for x in by_kind['refund door']} == {1} and [x['transactions'] for x in by_kind['market door, staged']] == [3] and [x['transactions'] for x in by_kind['refund door, staged']] == [2], 'transactions a transition and a refund take: one, or in the old way three and two'
elf = (c / 'sbf/ghost_atomic_cpi_gate.so').read_bytes()
seconds = lambda ms: round(ms / 1000, 1)
old = lambda kind: max(x['old_bytes'] for x in sent if x['ok'] and x['name'] in {y['name'] for y in by_kind[kind]})
ended = lambda how: sum(1 for v in outcome.values() if v.endswith(how))      # the turns whose delivery ended this way
status = {
    'suite_revision': 'V58A', 'release': 'BLOCKED', 'the_refunds_of_the_service': 'PASSED_LOCAL_VALIDATOR_SEEDED_KEYS', 'the_numbers_of_the_pool': 'PASSED_LOCAL_VALIDATOR_SEEDED_KEYS', 'the_suite': 'PASSED_LOCAL_VALIDATOR_SEEDED_KEYS', 'the_service_by_itself': 'PASSED_LOCAL_VALIDATOR_SEEDED_KEYS', 'the_ledger_as_a_node_tells_it': 'PASSED_LOCAL_VALIDATOR_SEEDED_KEYS', 'signed_ledger_run': 'PASSED_LOCAL_VALIDATOR_SEEDED_KEYS', 'independent_audit': 'NOT_PERFORMED', 'production_ceremony': 'NOT_PERFORMED',
    'validator_version': version_line[0], 'genesis_hash': version_line[1], 'ticks_per_slot': ticks_per_slot, 'slot_seconds': slot_seconds, 'slot_milliseconds_as_measured': slot_ms_measured, 'first_slot': first_slot, 'last_slot': last_slot,
    'program_sha256': hashlib.sha256(elf).hexdigest(), 'program_bytes': len(elf), 'program': 'revision 6, as V52A built it: its source and its file are taken from the sealed V57A candidate, to which they came unchanged from the sealed V52A candidate',
    'service': 'the service of V57A with the changes the checker lists: when it has nothing to pay and nothing to fill, it pays back an order whose last slot has passed', 'service_source_changes': len(SERVICE_EDITS),
    'client_source_changes': 0, 'front_door_source_changes': 0, 'common_code_changes': len(CORE_EDITS),
    'the_registry_of_the_pool_at_the_start': {m: NUMBER[m] for m in LABELS}, 'the_next_number_of_the_pool': NEXT_NUMBER, 'questions_for_the_record_of_a_mint': number_questions,
    'what_every_wallet_found_with_the_sdk_of_the_pool': {'transactions_of_the_ring': ring_transactions, 'notes': len(scan), 'unspent': sum(1 for r in scan if r[6] == '1'), 'by_asset': {a: sum(1 for r in scan if r[2] == a) for a in sorted({r[2] for r in scan})}},
    'records_of_the_ledger': records, 'blocks_read_again_after_a_record_was_cut_off': blocks_read_again, 'lives_that_found_a_record_when_they_started': sum(1 for k, v in lives.items() for l in v if l['n'] > 0 or k in false_records),
    'copies_that_began_with_the_tree_as_the_ledger_held_it': sum(1 for v in lives.values() if 'began' in v[0]), 'what_the_indexer_did_when_it_was_asked': indexer_did, 'deliveries_proven_against_a_tree_the_ledger_had_moved_past': len(past),
    'what_the_public_was_shown': {'answers': len(views_asked), 'of_them_behind_the_ledger': sum(1 for v in views_asked if v[4]), 'markets': len({v[1] for v in views_asked})}, 'transaction_format': 'version 1: at most 4096 bytes and 64 addresses',
    'what_the_service_asked_its_node': dict(sorted(questions.items())), 'transactions_the_service_handed_to_its_node': len(handed_in),
    'questions_at_the_doors': door_questions, 'what_was_no_question_and_was_answered_by_the_door_alone': not_questions, 'questions_answered_while_a_delivery_was_on_its_way': asked_meanwhile, 'journal_lines_accounted_for': journal_lines,
    'turns_nobody_asked_for': {'that_delivered': len(own_deliveries), 'that_delivered_nothing': len(own_turns), 'that_were_not_written_down': quiet_turns}, 'questions_for_the_newest_slot_in_two_quiet_seconds': quiet_looks, 'deliveries_that_landed_behind_a_leaf_of_somebody_else': len(behind),
    'records_of_the_pool_read_here': records_read, 'bytes_that_looked_like_a_record_and_were_none': len(forged), 'leaves_no_instruction_of_ghost_made': len(outside),
    'transactions': len(sent), 'transactions_that_succeeded': len(ix_rows), 'transactions_that_failed_on_the_ledger': dict(FAILED), 'transactions_refused_before_they_were_sent': dict(UNSENT), 'signatures_verified_here': len(sent) + len(never_sent),
    'messages_rebuilt_here': len(sent) + len(never_sent), 'all_final': True,
    'fees_paid_lamports': dict(fees), 'fees_paid_in_all': sum(fees.values()), 'unit_price_micro_lamports': UNIT_PRICE, 'what_a_delivery_costs_the_service_lamports': delivery_cost, 'what_a_refund_costs_the_service_lamports': refund_cost, 'what_a_refund_earns_the_service_lamports': 0, 'least_fee_lamports': LEAST_FEE,
    'markets': 3, 'markets_run_by_the_service': 2, 'markets_run_by_their_creator': 1, 'service_starts': starts, 'turns': turns, 'turns_by_outcome': {k: sum(1 for v in outcome.values() if (' '.join(v.split(' ')[:2]) if v.startswith('pays back ') else v.split(' ')[0]) == k and ',' not in v) for k in ('fills', 'pays', 'pays back', 'idle')},
    'deliveries_of_the_service': {'landed_and_heard_so': sum(1 for v in outcome.values() if v != 'idle' and ',' not in v), 'lost_once_and_landed_when_the_service_handed_it_in_again': ended(', lost once'),
                                  'landed_late_while_the_service_waited_for_it': ended(', late'), 'landed_and_the_service_was_stopped_before_it_heard': ended(', stopped after'), 'never_sent_because_the_service_was_stopped': ended(', stopped before'),
                                  'lost_a_race_to_another_copy_and_was_refused_by_its_node_before_it_was_sent': ended(', raced'), 'lost_and_failed_when_it_turned_up_after_its_window': ended(', lost'),
                                  'delivered_by_a_stranger_who_saw_it_and_failed_when_it_turned_up': ended(', lost and taken'),
                                  'landed_behind_a_leaf_of_somebody_else': ended(', behind a deposit'), 'proven_after_a_leaf_of_somebody_else_had_landed': ended(', past a deposit'),
                                  'stopped_on_its_way_and_landed_when_it_turned_up': ended(', stopped on its way')},
    'deliveries_made_without_anybody_asking': len(own_deliveries) + len(stopped_on_the_way),
    'stages_of_the_service': 0, 'stages_of_others': 2, 'orders': orders_by,
    'orders_the_service_left_alone': {'pays_an_address_it_was_never_given': 1, 'limit_never_met': 1, 'market_it_does_not_run': 1, 'fill_cannot_be_built': 1, 'refund_cannot_be_built': 1},
    'orders_the_service_paid_back': [dict(order=r['order'], made=('of shielded notes' if r['way'] == 'hidden' else 'by a public deposit'), last_slot=orders[r['order']]['last_slot'], told=r['told'], landed=r['landed']) for r in refunds_by_service],
    'orders_the_service_kept_back': sorted({n for v in kept_backs.values() for n in v}), 'lives_that_found_out_an_order_cannot_be_paid_back': sum(len(v) for v in kept_backs.values()), 'refunds_of_makers_that_came_after_the_service': list(came_second),
    'slots_from_the_slot_the_service_was_told_to_its_refund_door': [min(r['landed'] - r['told'] for r in refunds_by_service), max(r['landed'] - r['told'] for r in refunds_by_service)], 'slots_the_service_waits_for_a_refund': 32,
    'answers_predicted_here': answers, 'instructions': len(ix_rows), 'leaves': N, 'nullifier_records': len(rec), 'roots': history, 'notes_unspent': len(unspent),
    'statements_rebuilt_here_from_the_ledger': statements, 'checkpoints_decrypted_here': checkpoints, 'payments_opened_here': opened_results,
    'largest_transaction_bytes': sizes, 'largest_transaction_of_the_run_bytes': largest['bytes'], 'compute_units_asked': asked, 'compute_units_taken_with_the_pool_as_run': units,
    'slots_from_the_slot_the_service_was_told_to_its_door': used(by_service), 'slots_from_the_slot_an_opening_was_asked_for_to_its_door': used(by_creator), 'slots_a_delivery_has': 32,
    'seconds_a_delivery_took': [seconds(min(whole)), seconds(max(whole))], 'seconds_of_that_before_the_transaction_was_confirmed_or_waited_for': [seconds(min(prepare)), seconds(max(prepare))],
    'milliseconds_until_a_transaction_was_confirmed': [min(confirmed_ms.values()), max(confirmed_ms.values())],
    'named_by_instructions': {r: len(seen[r][0]) for r in ROLES}, 'hidden_numbers_searched': len(hidden_numbers), 'blindings_and_keys_searched': len(blindings), 'hidden_values_found_in_the_clear': 0,
}
assert sum(status['deliveries_of_the_service'].values()) == len(handed_in), f"every delivery the service handed to its node ended one way: {status['deliveries_of_the_service']}"
(e / 'gate-status.json').write_text(json.dumps(status, indent=1, sort_keys=True) + '\n')
for k in ('market door', 'refund door', 'hidden order', 'public order', 'deposit at the pool itself', 'record forged', 'create market', 'market door, staged', 'refund door, staged'):
    print(f"GHOST V58A {k}: {len(by_kind[k])} transactions, largest {sizes[k]} bytes, fee {by_kind[k][0]['fee']} lamports, compute units {units[k][0]}..{units[k][1]} of {asked[k]} asked for")
print(f"GHOST V58A {len(sent)} transactions of version 1 on the ledger of a validator {version_line[0]} with slots of {round(slot_seconds * 1000)} ms ({slot_ms_measured} ms as measured on this machine): {len(ix_rows)} succeeded, {len(refusal_rows)} failed and cost their fee; every one is final; fees in all {sum(fees.values())} lamports")
for n, w in FAILED.items(): print(f"GHOST V58A failed as it must: {n} {w}")
for n, w in UNSENT.items(): print(f"GHOST V58A refused by the service's node before it was sent, as it must be: {n} {w}; it is on no ledger and cost nothing")
print(f"GHOST V58A the service asked its node {sum(questions.values())} times, six kinds of question and no other: " + ', '.join(f'{k} {v}' for k, v in sorted(questions.items())) + f"; it handed in {len(handed_in)} transactions, each once with a trial run")
print(f"GHOST V58A the service was asked {door_questions} questions at its doors, each the one the script means and each answered as the script has it; {not_questions} more things were no question, and the door answered each by itself; {asked_meanwhile} were asked and answered while a delivery was on its way, {cut_short} were cut short by a stop of the process; its journals hold {journal_lines} lines, each accounted for; turns nobody asked for: {len(own_deliveries)} that delivered and heard so, {len(stopped_on_the_way)} that was stopped with its delivery on its way, {len(own_turns)} that delivered nothing and was written down, {quiet_turns} that read nothing new and were only counted; in two quiet seconds it asked its node for the newest slot {quiet_looks} times")
print(f"GHOST V58A each copy kept a record of the ledger: " + ', '.join(f"{k} {v['blocks']} blocks and {v['whiles_with_nothing']} whiles with nothing up to slot {v['last_slot']}" for k, v in sorted(records.items())) + f"; every line is whole and is what the validator's blocks hold; {sum(1 for k, v in lives.items() for l in v if l['n'] > 0 or k in false_records)} lives found a record when they started and asked their node for no block before it; one record was cut off and {blocks_read_again} block was read again; one was not this ledger's, and the copy started on it stopped")
print(f"GHOST V58A the tree account was shown to the service {sum(len(n['trees']) for v in node_lives.values() for n in v)} times: once a life for the tree it had read, once for every proof; {len(behind)} delivery landed behind a stranger's leaf, {len(past)} was proven after a stranger's leaf had landed, against the root before it; one copy began with the tree as the ledger held it, {lives['c'][0]['began'][0]} leaves, and followed it from there")
print(f"GHOST V58A the indexer of the run was asked {len(said_by_the_indexer)} times, each time for the nullifiers of the notes a delivery spends: it answered {indexer_did['honest']}, lied {indexer_did['lies']} and said nothing {indexer_did['silent']}; what it said was used only when it held against the ledger")
print(f"GHOST V58A the public was shown a market {len(views_asked)} times, each time the view computed here; {sum(1 for v in views_asked if v[4])} of them were behind the ledger, as a view that changes in steps must be; every quote was made from what is shown")
print(f"GHOST V58A the pool recorded {sum(records_read.values())} changes of the tree, {len(outside)} of them deposits no instruction of GHOST made; each is the change computed here from the instructions: {N} leaves, {len(spent)} spent notes in the order of the pool's queue; bytes that looked like a record and were none: {len(forged)}")
print(f"GHOST V58A every message was built again here and every signature verified here; the genesis the validator reported holds this candidate's three program files and {len(starting)} starting accounts; the blocks hold what succeeded and nothing else")
print(f"GHOST V58A a delivery landed {used(by_service)[0]}..{used(by_service)[1]} slots after the slot the service's node told it (it has 32), an opening {used(by_creator)[0]}..{used(by_creator)[1]} slots after it was asked for; a delivery took {seconds(min(whole))}..{seconds(max(whole))} s, a transaction {min(confirmed_ms.values())}..{max(confirmed_ms.values())} ms to be confirmed; a delivery costs the service {delivery_cost} lamports, a refund {refund_cost}")
print(f"GHOST V58A the program is the one V52A built; the service is the service of V57A with {len(SERVICE_EDITS)} changes, each written out in the checker; the common code, the client for a node and the front door are V57A's, unchanged; the service's wallet signed {len(signed['service'])} transactions that reached the ledger, each a market door or a refund door with its payload")
print(f"GHOST V58A the refunds of the service: with nothing to pay and nothing to fill it paid back {len(refunds_by_service)} orders whose last slot had passed, " + ' and '.join(f"{r['order']} (last slot {orders[r['order']]['last_slot']}, told slot {r['told']}, landed in {r['landed']})" for r in refunds_by_service)
      + f"; each note went whole to the address its order names, and its maker opens it with the blinding of her order note; a refund cost the service {refund_cost} lamports and earned it nothing; {len(came_second)} makers sent a refund of their own afterwards and the pool refused each, because the note was spent; "
      + f"{len({n for v in kept_backs.values() for n in v})} order whose refund cannot be built was kept back, by {sum(len(v) for v in kept_backs.values())} lives, once each, and in the turn it was first kept back the next order was paid back")
print(f"GHOST V58A the numbers of the pool: the ledger starts with the pool's record of the three mints, numbered {NUMBER['t300']}, {NUMBER['t200']} and {NUMBER['t400']}, and its counter at {NEXT_NUMBER}; the service asked its node for such a record {number_questions} times, once in a life for every market it read of, and was told those numbers; every wallet read the {ring_transactions} transactions of the ring with the pool's SDK, its own viewing key tried on every output, and found the {len(scan)} notes computed here, each under the pool's number, {sum(1 for r in scan if r[6] == '1')} of them unspent")
print(f"GHOST V58A the checker predicted {answers} answers and {turns} turns of the service from its stated policy, rebuilt {statements} statements from the ledger, decrypted {checkpoints} checkpoints and opened {opened_results} payments; hidden values in the clear: 0")
print('GHOST V58A THE REFUNDS OF THE SERVICE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY')
V58A_CHECK_PY
SEALED='DO_NOT_DEPLOY.txt MARKET-DOOR.md MARKET-PROGRAM.md MARKET-SERVICE.md SIGNED-SERVICE.md ONE-TRANSACTION.md NODE-LEDGER.md FRONT-DOOR.md SUITE.md POOL-NUMBERS.md REFUNDS.md spp.so token.so check.py bridge.py tools/xark program/Cargo.toml program/Cargo.lock program/src/lib.rs verifier/Cargo.toml verifier/src/lib.rs verifier/market.verifying_key.solana.bin verifier/refund.verifying_key.solana.bin host/Cargo.toml host/Cargo.lock host/src/core.rs host/src/node.rs host/src/door.rs host/src/service.rs host/src/bin/ghost-service.rs host/tests/signed_service.rs reference/v57a/core.rs reference/v57a/node.rs reference/v57a/door.rs reference/v57a/service.rs reference/v57a/ghost-service.rs circuit/Cargo.toml circuit/Cargo.lock circuit/rust-toolchain.toml circuit/src/lib.rs refund/Cargo.toml refund/Cargo.lock refund/rust-toolchain.toml refund/src/lib.rs'
(cd "$C" && sha256sum $SEALED > evidence/sources.sha256)
for pin in 'b6aefb4f261b0aced8b7db214c7d779c17b0373587f389356ddcd1cc92dc91aa  host/src/core.rs' 'f7cc049d31a5393e2a8559599948536f6558b063e27d02157bdaacee3e937e50  host/src/service.rs' 'a566608d26c0c3b6105ca5b0980e17e86c7f031f615d9f7355a1bb807f167693  host/tests/signed_service.rs' 'c167895910fa54952feaf8700ce211083705bb9c8369d99f6b7cbd5e329bda5c  bridge.py' 'f7937daa4475faf160d22021934aa05f29041ca7187bb1a09b7a2c6da7b219f1  check.py' '59be0d96b802018e7005979f134c1eff8d3157f21dc01490f7f2dd5b71e98f88  REFUNDS.md'; do
  grep -Fxq "$pin" "$C/evidence/sources.sha256" || { echo "A source written by this script is not the one it pins (${pin##* }); the script file is damaged." >&2; exit 1; }
done
for pin in '192370175e80a2632a073bde2922bd41d102e23b657afe2cfd6145cb1aba228e  program/src/lib.rs' '065ba480a3b0f633eb81c7e8e380eae59ddd7c316bace39ef269fa1d5a0a74d8  verifier/src/lib.rs' '89bf25000643e0e3adc435db855f4f64a2ffa1e822d7176a8b54266d61c3affd  verifier/Cargo.toml' 'b280577426b4a1803fb9b49142708e27863c49676ccc6d598b0ed4834b3a615e  MARKET-PROGRAM.md' '7b827651ccf83ff26f1679e49bbb3c34fff21c88553091971eb9626ecc20a006  circuit/src/lib.rs' '7d6b83eb5b197d3123e0d7b4255f4febf52ca590848024a9843415aac2e053e3  refund/src/lib.rs' 'c756f788b7a88cb026a3a4ce08a72e8e1f07fad1b512661ffe9948a1a302b161  MARKET-DOOR.md' 'cedfe9c383e4e325752b5d1aa51af3459ff387311e32fbc9e29aebd3746ca70d  circuit/Cargo.toml' '471861156a3e58e272844394ceffdaa0adcf6cd47e64ee4857653d98abe684f6  circuit/Cargo.lock' 'cedfe9c383e4e325752b5d1aa51af3459ff387311e32fbc9e29aebd3746ca70d  refund/Cargo.toml' '471861156a3e58e272844394ceffdaa0adcf6cd47e64ee4857653d98abe684f6  refund/Cargo.lock' '93ec78f001ea741de2d11153e7af10d7407653cafdf9532bb1b8ee35cc7648d4  program/Cargo.toml' '2a00ed52408ded7428fd99de8aafe10ca03cdbd8cb8418ec8c4120cd2679ab3c  program/Cargo.lock' '3d96ed8bc183739e976c206113f0b21f2427f4bfe3dd6a50def26be963fe5347  MARKET-SERVICE.md' 'dbe3c36ffa5dec0026c0869cec7cb290e2c94036b595dee10f462bebd597d5d9  SIGNED-SERVICE.md' 'c7f616abcb93e9db77a8c16e6e7b883b39e290fc47368b353c03dc4ca4f146f8  ONE-TRANSACTION.md' 'b61d4d1216565a0d48d20f87657d2a8f6391872324027fe24ac7f1f1be025231  NODE-LEDGER.md' '44b169d383a22162a09ea15102b4d27bd9052ef9fb70c8cc9aa347e1cf6bd042  host/Cargo.toml' 'eab76246f505ac16c066d88249376bb12bfd47c3cb7e43849c4b265177c7581a  host/Cargo.lock' 'cbc15eaca7d07499d476f44611e0d372b821ba2a354a2cfc355203b2d2f53da8  FRONT-DOOR.md' 'dde11dfa3da4d4f943cf7471f213a043af9e812e717bafb164d3b0c8fbfb55c0  SUITE.md' 'f51164023dddc7d7994040bf6786cb57a8c339a8ad1f7f673daeb7fc7a2839a3  POOL-NUMBERS.md' '00d170ec55064533e42fdb7cb046ad71ad6a9a5a12f1ec28037df952b23a830b  host/src/node.rs' '69f14f9c607193c9ceef3a49a81b01b6f994f1e31a30030eab3942e09c8ded66  host/src/door.rs' '43e732af3177d31bbc0125049da992cc00d74a7f702b3158b046a009b548ee1c  host/src/bin/ghost-service.rs' 'b6aefb4f261b0aced8b7db214c7d779c17b0373587f389356ddcd1cc92dc91aa  reference/v57a/core.rs' '00d170ec55064533e42fdb7cb046ad71ad6a9a5a12f1ec28037df952b23a830b  reference/v57a/node.rs' '69f14f9c607193c9ceef3a49a81b01b6f994f1e31a30030eab3942e09c8ded66  reference/v57a/door.rs' '43d98ec6d37246d761e49d41ce8e796f6f2b3ad63ba8c9132a9da7f39f4985fd  reference/v57a/service.rs' '43e732af3177d31bbc0125049da992cc00d74a7f702b3158b046a009b548ee1c  reference/v57a/ghost-service.rs'; do
  grep -Fxq "$pin" "$C/evidence/sources.sha256" || { echo "A file this gate takes from the V57A candidate is not the one it pins (${pin##* }). Nothing was built." >&2; exit 1; }
done
RUSTUP_DIR=$(realpath "${RUSTUP_HOME:-$HOME/.rustup}")
# Same build environment as the earlier gates, so their release build cache is reused. Everything is offline except
# the wasm builds of the two relations, which may fetch the crates their pinned lock names, as in the gates before.
local_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb CARGO_NET_OFFLINE=true ZOLANA_PROVER_URL=http://127.0.0.1:3001 NO_PROXY=127.0.0.1,localhost "$@"; }
online_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb NO_PROXY=127.0.0.1,localhost "$@"; }
local_run rustc --version | grep -E '^rustc 1\.98\.1([[:space:]]|$)'
# Phase 1: the two relations, compiled here from the sealed sources: they must be the circuits every gate since V49A sealed,
# byte for byte. Then the same two deliberately unsafe seeded setups: they must give the verifying keys inside the
# program. The proving keys they give are the ones the service and the clients prove with in this run.
xark(){ (cd "$C/circuit" && local_run "$XARK" "$@" </dev/null); }
rxark(){ (cd "$C/refund" && local_run "$XARK" "$@" </dev/null); }
K="$C/circuit/target/xark/ghost-amm-note-binding"; KR="$C/refund/target/xark/ghost-amm-note-binding"; KN="$N/circuit/target/xark/ghost-amm-note-binding"; KRN="$N/refund/target/xark/ghost-amm-note-binding"
printf 'GHOST V58A building the market relation, then the refund relation (two builds from the sealed sources)\n'
(cd "$C/circuit" && online_run "$XARK" build </dev/null) 2>&1 | tee "$C/evidence/build-circuit.txt"
(cd "$C/refund" && online_run "$XARK" build </dev/null) 2>&1 | tee "$C/evidence/build-refund.txt"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null)
[[ -s "$K/circuit.xbc" && -s "$KR/circuit.xbc" ]]
cmp "$K/circuit.xbc" "$KN/circuit.xbc" || { echo 'The market relation compiled here is not the circuit every gate since V49A sealed.' >&2; exit 1; }
cmp "$KR/circuit.xbc" "$KRN/circuit.xbc" || { echo 'The refund relation compiled here is not the circuit every gate since V49A sealed.' >&2; exit 1; }
xark setup --deterministic-rng 4711 --domain radix2 > "$C/evidence/setup.txt" 2>&1 || { tail -n 20 "$C/evidence/setup.txt" >&2; exit 1; }
rxark setup --deterministic-rng 4712 --domain radix2 > "$C/evidence/setup-refund.txt" 2>&1 || { tail -n 20 "$C/evidence/setup-refund.txt" >&2; exit 1; }
grep -F 'seeded setup' "$C/evidence/setup.txt"; grep -F 'seeded setup' "$C/evidence/setup-refund.txt"
[[ -s "$K/pk.bin" && -s "$K/vk.bin" && -s "$KR/pk.bin" && -s "$KR/vk.bin" ]]
cmp "$K/vk.bin" "$KN/vk.bin" || { echo 'The seeded setup of the market relation did not give the verifying key every gate since V49A sealed.' >&2; exit 1; }
cmp "$KR/vk.bin" "$KRN/vk.bin" || { echo 'The seeded setup of the refund relation did not give the verifying key every gate since V49A sealed.' >&2; exit 1; }
(cd "$C" && sha256sum circuit/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin} refund/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin} > evidence/circuit.sha256)
# Phase 2: the program. This gate builds none. Revision 6 is the file V52A built on this machine from the source
# beside it, ran the test of V49B against, loaded into its validator and sealed; V53A took both from V52A's sealed
# candidate, V54A from V53A's, V54B from V54A's, V57A from V54B's, and this gate takes both from V57A's. The baseline
# above read the digest from the sealed candidates. It is the file this gate's validator loads and the genesis of
# its ledger holds.
cmp "$C/sbf/ghost_atomic_cpi_gate.so" "$N/sbf/ghost_atomic_cpi_gate.so" || { echo 'The program file in this candidate is not the file of the V57A candidate.' >&2; exit 1; }
cmp "$C/sbf/ghost_atomic_cpi_gate.so" "$Z/sbf/ghost_atomic_cpi_gate.so" || { echo 'The program file in this candidate is not the file V52A built.' >&2; exit 1; }
cmp "$C/program/src/lib.rs" "$N/program/src/lib.rs" || { echo 'The program source in this candidate is not the source of the V57A candidate.' >&2; exit 1; }
grep -aFq 'GHOST_V49_STATE_WRITTEN' "$C/sbf/ghost_atomic_cpi_gate.so" || { echo 'The program file does not contain the log line of the market door.' >&2; exit 1; }
grep -aFq 'GHOST_V49_REFUND_SETTLED' "$C/sbf/ghost_atomic_cpi_gate.so" || { echo 'The program file does not contain the log line of the refund door.' >&2; exit 1; }
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null && sha256sum sbf/ghost_atomic_cpi_gate.so > evidence/program.sha256)
cmp "$C/evidence/program.sha256" "$N/evidence/program.sha256" || { echo 'The program file is not the one the V57A candidate recorded.' >&2; exit 1; }
cmp "$C/evidence/program.sha256" "$Z/evidence/program.sha256" || { echo 'The program file is not the one the V52A candidate recorded as built.' >&2; exit 1; }
printf 'GHOST V58A the program is revision 6 as V52A built it here: %s\n' "$(cut -c1-64 "$C/evidence/program.sha256")"
# Phase 3: the start. Before there is a ledger, the harness writes what the run is given -- the master secret of the
# test service, who there is, where the markets are -- and the accounts the ledger starts with: the pool's tree,
# config, custody and authority, ten wallets, and three tokens with the whole supply at their creator and an empty
# vault each. The bridge turns them into the files a validator loads.
phase(){ (cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" GHOST_V58A_OUT="$C" GHOST_V58A_RPC="http://127.0.0.1:${RPC_PORT:-0}" GHOST_V58A_PYTHON="$PYTHON" cargo test --release --locked --offline --test signed_service "$1" -- --exact --nocapture --test-threads=1 </dev/null) 2>&1; }
printf 'GHOST V58A building the service and the harness\n'
phase genesis > "$C/evidence/genesis.txt" || { grep -Ev '^\[[^]]*(DEBUG|TRACE) ' "$C/evidence/genesis.txt" | tail -n 30 >&2; echo "V58A stopped: the service or the harness did not build, or the start was not written (evidence/genesis.txt); candidate preserved: $C" >&2; exit 1; }
grep -Fxq 'GHOST V58A START WRITTEN accounts=27 programs=3 wallets=10 lamports=4010304973280' "$C/evidence/genesis.txt"
py "$C/bridge.py" genesis "$C/genesis/accounts.tsv" "$C/genesis/validator-accounts" | tee "$C/evidence/bridge.txt"
[[ $(find "$C/genesis/validator-accounts" -maxdepth 1 -type f -name '*.json' | wc -l) == 27 ]]
# Phase 4: a fresh ledger. The genesis mint is a keyless synthetic address, so the validator never reads a wallet
# file; its own identity keys are generated inside the ledger directory. Its built-in faucet is capped at zero. The
# three programs are loaded from the files of this candidate with nobody who may replace them.
SPP_ID=ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW; TOKEN_ID=TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA; APP_ID=6gBq2J7rg3x2ic1de6QBSXq5WLfuaLfswGz7tvmKkz6P
read -r RPC_PORT FAUCET_PORT GOSSIP_PORT DYNAMIC_LO DYNAMIC_HI GENESIS_MINT PROGRAM_IDS < <(py - "$C/genesis/programs.tsv" <<'V58A_PORTS'
import hashlib,random,socket,sys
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
a='123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz'
def b58(raw):
    n=int.from_bytes(raw,'big');m=''
    while n: n,d=divmod(n,58);m=a[d]+m
    return '1'*(len(raw)-len(raw.lstrip(b'\x00')))+m
rows=[l.split('\t') for l in open(sys.argv[1]).read().splitlines()];assert [r[0] for r in rows]==['pool','token_program','program']
print(base,base+2,base+3,base+8,base+63,b58(hashlib.sha256(b'ghost-v58a-keyless-local-genesis-mint').digest()),','.join(b58(bytes.fromhex(r[1])) for r in rows))
V58A_PORTS
)
[[ "$RPC_PORT" =~ ^[0-9]+$ && "$FAUCET_PORT" =~ ^[0-9]+$ && "$GOSSIP_PORT" =~ ^[0-9]+$ && "$DYNAMIC_LO" =~ ^[0-9]+$ && "$DYNAMIC_HI" =~ ^[0-9]+$ && -n "$GENESIS_MINT" ]]
[[ "$PROGRAM_IDS" == "$SPP_ID,$TOKEN_ID,$APP_ID" ]] || { echo 'The addresses of the three programs the harness wrote are not the ones this gate loads them at.' >&2; exit 1; }
printf 'GHOST V58A starting the pinned local validator; requests go to 127.0.0.1:%s only (ledger %s)\n' "$RPC_PORT" "$C/ledger"
printf 'GHOST V58A slots last %s ms (%s ticks; the real network has 64). The run takes about %s minutes: 78 transactions, each sent when the one before it is confirmed, and waits for six orders to lapse, for the window of a lost delivery to pass, for a step of what the public is shown to end, and for the last block to be final.\n' "$(( TICKS * 25 / 4 ))" "$TICKS" "$(( 3 + TICKS / 40 ))"
env -i HOME="$W/home" PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb NO_PROXY=127.0.0.1,localhost \
  "$VALIDATOR" --ledger "$C/ledger" --reset --quiet --bind-address 127.0.0.1 --rpc-port "$RPC_PORT" --faucet-port "$FAUCET_PORT" \
  --gossip-port "$GOSSIP_PORT" --dynamic-port-range "$DYNAMIC_LO-$DYNAMIC_HI" \
  --faucet-per-request-sol-cap 0 --faucet-per-time-sol-cap 0 --mint "$GENESIS_MINT" \
  --warp-slot 64 --ticks-per-slot "$TICKS" \
  --upgradeable-program "$SPP_ID" "$C/spp.so" none --upgradeable-program "$TOKEN_ID" "$C/token.so" none \
  --upgradeable-program "$APP_ID" "$C/sbf/ghost_atomic_cpi_gate.so" none \
  --account-dir "$C/genesis/validator-accounts" > "$C/evidence/validator.stdout.txt" 2>&1 &
VPID=$!
py "$C/bridge.py" ready "http://127.0.0.1:$RPC_PORT" "$VPID" | tee -a "$C/evidence/bridge.txt"
printf '%s\n%s\nticks_per_slot=%s\n' "$VERSION_LINE" "$(grep -E '^GHOST V58A VALIDATOR READY ' "$C/evidence/bridge.txt")" "$TICKS" > "$C/evidence/validator.txt"
# Phase 5: the run. The harness is the clients; it starts the service as a process of its own, with a relay of its
# own between the service and the validator, and the bridge as another process for the clients. Nothing answers for
# the validator: the service asks it. The complete log goes to evidence/service-run.txt; the terminal gets it
# without the simulator's lines from the making of the start.
if ! phase signed_run | tee "$C/evidence/service-run.txt" | grep --line-buffered -Ev '^\[[^]]*(DEBUG|TRACE) '; then
  if grep -q 'the local prover returned no ring proof' "$C/evidence/service-run.txt" "$C"/evidence/service-*.stderr.txt 2>/dev/null; then
    echo 'The local prover returned no ring proof: the line that says so names the proof and gives the prover'"'"'s answer (evidence/service-run.txt for a client, evidence/service-a.stderr.txt or service-b.stderr.txt for the service). If the answer is about a missing key file, the prover needs transfer_eddsa_ring_1_2.key, transfer_ring_1_2.key, transfer_ring_2_4.key and transfer_ring_3_4.key in its key folder, or to be started with --auto-download=true. Any other answer is a finding: keep the candidate and report the lines.' >&2
  fi
  for f in "$C"/evidence/service-*.stderr.txt; do [[ -s "$f" ]] && { echo "--- the last lines of ${f##*/}:" >&2; tail -n 6 "$f" >&2; }; done
  if (( TICKS < 512 )); then echo "If what stopped the run is something that came too late -- a window that was over, an order that had lapsed, a turn that came after a last slot -- the ledger was too fast for this machine at $TICKS ticks a slot: put GHOST_V58A_TICKS_PER_SLOT=$(( 2 * TICKS )) in front of the same command and run it again. The run then says so in its notes." >&2; fi
  echo "V58A stopped: the run on the ledger failed (evidence/service-run.txt); candidate preserved: $C" >&2; exit 1
fi
stop_validator
grep -Eq '^GHOST V58A THE SUITE RAN markets=3 run_by_the_service=2 run_by_their_creator=1 service_starts=10 turns=26 turns_nobody_asked_for=6 deliveries_nobody_asked_for=3 orders=18 filled=13 paid_back=5 doors_with_their_payload=18 refund_doors_with_their_payload=4 doors_with_a_stage=1 refund_doors_with_a_stage=1 deposits=19 deposits_at_the_pool_itself=4 pool_proofs_of_the_clients=15 failed_on_the_ledger=14 refused_before_it_was_sent=1 leaves=99 history=55 instructions=64 transactions=78 final=78 largest_transaction=2907 first_slot=[0-9]+ last_slot=[0-9]+$' "$C/evidence/service-run.txt" || { echo 'The run did not end with the line expected of it: three markets, eighteen orders, 78 transactions of which fourteen failed on the ledger, one more that the node of the service refused, 99 notes.' >&2; exit 1; }
grep -Fxq 'GHOST V58A THE SERVICE PAID BACK BY ITSELF THE ORDERS WHOSE LAST SLOT HAD PASSED, AND KEPT BACK THE ONE NOBODY CAN BE PAID FOR paid_back_by_the_service=2 of_them_made_of_shielded_notes=1 kept_back=1 lives_that_found_that_out=4 paid_back_by_their_makers=3 refunds_of_makers_that_came_second=2' "$C/evidence/service-run.txt" || { echo 'The run did not say that the service paid back two orders by itself, kept back the one nobody can be paid for, and that the two refunds their makers sent afterwards were refused.' >&2; exit 1; }
grep -Fxq 'GHOST V58A EVERY WALLET READ THE RING WITH THE SDK OF THE POOL AND THE REGISTRY OF THE LEDGER, ITS OWN VIEWING KEY TRIED ON EVERY OUTPUT transactions=32 wallets=10 notes=27 unspent=21 numbers=3,4,2' "$C/evidence/service-run.txt" || { echo 'The run did not say that every wallet read the ring with the SDK of the pool and found the 27 notes it was paid, under the numbers 3, 4 and 2.' >&2; exit 1; }
[[ -s "$C/snapshots/wallet-scan.tsv" ]] || { echo 'The run left no table of what the wallets found.' >&2; exit 1; }
for copy in a b x; do
  grep -q -P '^getAccountInfo\tnumber\t' "$C/evidence/service-$copy.asked.txt" || { echo "The relay of copy $copy wrote down no question for the registry account of a mint." >&2; exit 1; }
done
for copy in a b c x; do
  [[ -s "$C/evidence/service-$copy.asked.txt" ]] || { echo "The relay of copy $copy left no record of what the service asked its node." >&2; exit 1; }
  [[ -s "$C/evidence/door-$copy.txt" ]] || { echo "The test left no record of what was asked at the door of copy $copy." >&2; exit 1; }
  [[ -s "$C/work/service-$copy/journal.tsv" ]] || { echo "Copy $copy of the service left no journal." >&2; exit 1; }
  [[ -s "$C/work/service-$copy/record.bin" ]] || { echo "Copy $copy of the service left no record of the ledger." >&2; exit 1; }
done
[[ -s "$C/evidence/indexer.txt" ]] || { echo 'The indexer of the test left no record of what it was asked.' >&2; exit 1; }
[[ -s "$C/evidence/service-open.stderr.txt" ]] || { echo 'The start with a master secret file others can read left nothing it said.' >&2; exit 1; }
[[ -s "$C/ledger/genesis.bin" && -s "$C/evidence/ledger.txt" ]] || { echo 'The ledger left no genesis file, or the bridge no record.' >&2; exit 1; }
(cd "$C" && sha256sum ledger/genesis.bin > evidence/ledger-genesis.sha256)
LEDGER_SIZE=$(du -sh "$C/ledger" 2>/dev/null | cut -f1)
printf 'GHOST V58A local validator stopped; ledger at %s (%s)\n' "$C/ledger" "$LEDGER_SIZE"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null && sha256sum -c evidence/circuit.sha256 >/dev/null && sha256sum -c evidence/program.sha256 >/dev/null)
# Phase 6: every application proof the service and the clients made is still in their work folders, with the
# statement it proves. The circuit tool verifies each one again, under the key of its relation.
PROOFS=0
for p in "$C"/work/*/*.proof; do
  work=$(basename "$(dirname "$p")"); name=$(basename "$p" .proof); size=$(wc -c < "$p/public_inputs.bin")
  [[ "$work" =~ ^(service-[ab]|clients)$ && "$name" =~ ^[a-z0-9_-]+$ ]]
  case $size in 1064) v=xark;; 200) v=rxark;; *) echo "The statement of $work/$name has $size bytes: it is of neither relation." >&2; exit 1;; esac
  $v verify --proof "$p/proof.bin" --public-inputs "$p/public_inputs.bin" > "$C/evidence/verify-$work-$name.txt" 2>&1 || { echo "the circuit tool did not verify the proof of $work/$name; see evidence/verify-$work-$name.txt" >&2; exit 1; }
  grep -Fq 'Proof verified' "$C/evidence/verify-$work-$name.txt" || { echo "the circuit tool did not report the proof of $work/$name as verified" >&2; exit 1; }
  PROOFS=$((PROOFS + 1))
done
[[ $PROOFS == 31 ]] || { echo "The run left $PROOFS application proofs, not the 31 expected: 24 of the two copies of the service that deliver, two of them refunds; 1 of the creator; and 6 refunds of makers, one of them for an order that was filled later and two for orders the service had paid back." >&2; exit 1; }
[[ -z $(find "$C/work" -name '*.json' -print -quit) ]] || { echo 'A witness was left in a work folder.' >&2; exit 1; }
printf 'GHOST V58A the circuit tool verified again the 31 application proofs the service and the clients made in the run\n'
# Phase 7: separate check from what the run left: its own statement of the service's policy, its own arithmetic,
# Poseidon and tree, its own building of every transaction and its own Ed25519; the pool's own records of the tree;
# what the service asked its node; the service's source against its predecessor; what the bridge heard from the
# validator; the genesis file. Then reseal the baselines.
py -u "$C/check.py" "$C" | tee "$C/evidence/postcheck.txt"
grep -Fxq 'GHOST V58A THE REFUNDS OF THE SERVICE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' "$C/evidence/postcheck.txt"
verify
for f in spp.so token.so tools/xark verifier/src/lib.rs verifier/market.verifying_key.solana.bin verifier/refund.verifying_key.solana.bin circuit/src/lib.rs refund/src/lib.rs program/src/lib.rs sbf/ghost_atomic_cpi_gate.so MARKET-DOOR.md MARKET-PROGRAM.md MARKET-SERVICE.md SIGNED-SERVICE.md ONE-TRANSACTION.md NODE-LEDGER.md FRONT-DOOR.md SUITE.md POOL-NUMBERS.md host/Cargo.toml host/Cargo.lock host/src/core.rs host/src/node.rs host/src/door.rs host/src/bin/ghost-service.rs; do
  cmp -s "$C/$f" "$N/$f" || { echo "A file this gate took from the V57A candidate, or wrote as V57A sealed it, is not that file after the run: $f" >&2; exit 1; }
done
cmp "$C/reference/v57a/core.rs" "$N/host/src/core.rs"; cmp "$C/reference/v57a/node.rs" "$N/host/src/node.rs"; cmp "$C/reference/v57a/door.rs" "$N/host/src/door.rs"; cmp "$C/reference/v57a/service.rs" "$N/host/src/service.rs"; cmp "$C/reference/v57a/ghost-service.rs" "$N/host/src/bin/ghost-service.rs"
cmp "$K/circuit.xbc" "$KN/circuit.xbc"; cmp "$K/vk.bin" "$KN/vk.bin"; cmp "$KR/circuit.xbc" "$KRN/circuit.xbc"; cmp "$KR/vk.bin" "$KRN/vk.bin"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null 2>&1 && sha256sum -c evidence/program.sha256 >/dev/null 2>&1 && sha256sum -c evidence/circuit.sha256 >/dev/null 2>&1 && sha256sum -c evidence/ledger-genesis.sha256 >/dev/null 2>&1) || { echo 'A source, the program, a circuit, a verifying key or the genesis file in the candidate changed during the run.' >&2; exit 1; }
(cd "$C" && { sha256sum $SEALED sbf/ghost_atomic_cpi_gate.so circuit/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin} refund/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin} ledger/genesis.bin; find fixtures genesis snapshots work evidence -type f ! -name v58a-results.sha256 -print0 | sort -z | xargs -0 sha256sum; } > evidence/v58a-results.sha256 && sha256sum -c evidence/v58a-results.sha256 >/dev/null)
# The build caches of the two relations are large and can be made again, and the block store of the local ledger is
# almost all empty ticks. After a pass they are removed unless asked for; a stopped run keeps everything.
if [[ "${GHOST_V58A_KEEP_BUILD:-0}" != 1 && -n "$C" && -d "$C/circuit/target/xark-wasm" && -d "$C/refund/target/xark-wasm" ]]; then
  BUILD_SIZE=$(du -shc "$C/circuit/target/xark-wasm" "$C/refund/target/xark-wasm" 2>/dev/null | tail -n 1 | cut -f1)
  rm -rf -- "$C/circuit/target/xark-wasm" "$C/refund/target/xark-wasm"
  printf 'GHOST V58A removed the build caches of the two relations (%s); both circuits, all four keys and every proof stay in the candidate. GHOST_V58A_KEEP_BUILD=1 keeps them.\n' "$BUILD_SIZE"
fi
if [[ "${GHOST_V58A_KEEP_LEDGER:-0}" != 1 && -n "$C" && -d "$C/ledger/rocksdb" ]]; then
  rm -rf -- "$C/ledger/rocksdb"
  printf 'GHOST V58A removed the block store of the local ledger (most of %s); its genesis file, the validator log and what the bridge heard stay in the candidate. GHOST_V58A_KEEP_LEDGER=1 keeps it.\n' "$LEDGER_SIZE"
fi
printf '\nGHOST V58A THE REFUNDS OF THE SERVICE PASSED -- LOCAL VALIDATOR ONLY, SEEDED TEST KEYS.\nThe service ran at slots of %s ms. With nothing to pay and nothing to fill, it paid back two orders whose last slot had passed: a small order of a public wallet that it had never filled, and an order made of shielded notes that was good for two slots. Each note went whole to the address its order names, through the refund door, with both proofs made by the service and its own wallet paying: 10350 lamports a refund, and nothing earned. Each of the two makers then sent a refund of their own, and the pool refused both: the note was spent. An order that pays an address nothing can be encrypted to lapsed too: the service kept it back and paid back the next order in the same turn, and every later life found that out again, once. Three orders were paid back by their makers, as before. The rest is the run of V57A: fourteen transactions failed on the ledger as the run meant them to.\nCandidate: %s\nEvidence: %s/evidence/v58a-results.sha256\nRead %s/REFUNDS.md: section 2 says what changed, section 3 what the run shows, section 4 what it does not show, section 5 what a refund costs you and how that can be used against you, section 6 what is yours to decide.\nThe independent audit, the ceremony and a rehearsal on a real network remain OPEN. Never deploy.\n' "$(( TICKS * 25 / 4 ))" "$C" "$C" "$C"
