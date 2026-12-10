#!/usr/bin/env bash
# V46E1: private funding and withdrawals. The lifecycle of program revision 3 (the private checkpoint) on a fresh local
# ledger of the pinned Agave 4.3.2 validator, every proof made during the run from recovered data, as V46E1 did -- and
# now the wallets fund themselves. Each deposits a round amount once. Before an operation the actor makes, in a shielded
# transaction of its own, the note the operation takes; after the pool is closed the wallets take notes out. No amount
# of an operation can be read from a deposit any more. A separate checker opens every leaf of the tree and searches
# everything the run published for the amounts it must hide; FUNDING.md says what the ledger still shows, and to whom.
# The program is the ELF V46D3 built and sealed; the relation is compiled here again and must be the circuit V46D2
# sealed, under the same seeded key: nothing new is to be audited. Needs the local shielded pool prover on
# 127.0.0.1:3001 and the sealed xark binary.
# Nothing is built for SBF. Synthetic keys and a seeded verifying key. No real keys/funds, public RPC or deployment.
set -euo pipefail
umask 077
unset PYTHONOPTIMIZE PYTHONPATH PYTHONHOME
export LC_ALL=C
[[ $# == 2 ]] || { echo 'Usage: script <workspace> <passed V46D5>' >&2; exit 2; }
# Slot length of the local ledger: 160 ticks take one second. 256 ticks (1.6 s slots) by default; a slower machine can ask for longer slots.
TICKS=${GHOST_V46E1_TICKS_PER_SLOT:-256}
[[ "$TICKS" =~ ^(128|256|512|1024)$ ]] || { echo 'GHOST_V46E1_TICKS_PER_SLOT must be 128, 256, 512 or 1024. No candidate created.' >&2; exit 2; }
# Slots the driver leaves for the first proof pair, before it has measured one. Later ones are measured: twice the last.
ROOM=${GHOST_V46E1_FIRST_PROOF_SLOTS:-40}
[[ "$ROOM" =~ ^[0-9]{1,3}$ && "$ROOM" -ge 8 && "$ROOM" -le 400 ]] || { echo 'GHOST_V46E1_FIRST_PROOF_SLOTS must be a number of slots from 8 to 400. No candidate created.' >&2; exit 2; }
W=$(realpath -e "$1"); L=$(realpath -e "$2")
[[ "$W" == "$(realpath "$HOME")"/ghost-amm-atomic-cpi.* && "$(dirname "$L")" == "$W" && "$(basename "$L")" == live-proofs-v46d5.* ]] || { echo 'Arguments must be the atomic-CPI workspace and the passed V46D5 candidate inside it.' >&2; exit 2; }
for t in python3 cargo rustup sha256sum realpath diff cmp; do command -v "$t" >/dev/null || { echo "Missing required tool: $t" >&2; exit 1; }; done
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]]
[[ -s "$L/evidence/prior-paths.txt" ]] || { echo 'The V46D5 candidate has no evidence/prior-paths.txt.' >&2; exit 1; }
{ read -r P; read -r B; read -r S; read -r T; read -r U; read -r R; read -r G; read -r D; read -r E; read -r F; read -r H; } < "$L/evidence/prior-paths.txt"
P=$(realpath -e "$P"); B=$(realpath -e "$B"); S=$(realpath -e "$S"); T=$(realpath -e "$T"); U=$(realpath -e "$U"); R=$(realpath -e "$R"); G=$(realpath -e "$G"); D=$(realpath -e "$D"); E=$(realpath -e "$E"); F=$(realpath -e "$F"); H=$(realpath -e "$H")
[[ "$(dirname "$P")" == "$W" && "$(basename "$P")" == master-regression-v45-fix1.* && "$(dirname "$B")" == "$W" && "$(basename "$B")" == native-reserve-v46b1.* && "$(dirname "$S")" == "$W" && "$(basename "$S")" == native-reserve-v46b2.* && "$(dirname "$T")" == "$W" && "$(basename "$T")" == signed-settlement-v46b3-fix1.* && "$(dirname "$U")" == "$W" && "$(basename "$U")" == default-ring-proofs-v46c1.* && "$(dirname "$R")" == "$W" && "$(basename "$R")" == default-ring-program-v46c2.* && "$(dirname "$G")" == "$W" && "$(basename "$G")" == signed-lifecycle-v46c3.* && "$(dirname "$D")" == "$W" && "$(basename "$D")" == reserve-checkpoint-v46d1.* && "$(dirname "$E")" == "$W" && "$(basename "$E")" == private-checkpoint-v46d2.* && "$(dirname "$F")" == "$W" && "$(basename "$F")" == private-checkpoint-program-v46d3.* && "$(dirname "$H")" == "$W" && "$(basename "$H")" == signed-recovery-v46d4.* ]]
py(){ python3 -I -B "$@"; }
verify(){
  py - "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" "$H" "$L" <<'V46E1_BASELINE'
import hashlib,json,re,sys
from pathlib import Path
p,b,s,t,u,r,g,v46d1,v46d2,v46d3,v46d4,v46d5=map(Path,sys.argv[1:]); sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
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
print('GHOST V46E1 SEALED V46D5, V46D4, V46D3, V46D2, V46D1, V46C3, V46C2, V46C1, V46B3 FIX1, B2, B1 AND V45 BASELINE MATCHED')
V46E1_BASELINE
}
verify
for old in "$S/sbf/ghost_atomic_cpi_gate.so" "$R/sbf/ghost_atomic_cpi_gate.so" "$D/sbf/ghost_atomic_cpi_gate.so"; do
  if cmp -s "$F/sbf/ghost_atomic_cpi_gate.so" "$old"; then echo 'The V46D3 candidate holds an earlier ELF, not revision 3.' >&2; exit 1; fi
done
# The local validator is the project's pinned Agave 4.3.2 binary: the one the V45 FIX1 signed run recorded in its
# evidence, else the same relative location in another candidate of this workspace. A solana-test-validator on PATH
# is never used. Nothing is downloaded or installed. GHOST_TEST_VALIDATOR may name the binary; it must still be 4.3.2.
mapfile -t VINFO < <(py - "$P" "$W" "${GHOST_TEST_VALIDATOR:-}" <<'V46E1_VALIDATOR'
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
V46E1_VALIDATOR
)
if [[ ${#VINFO[@]} != 4 ]]; then
  cat >&2 <<'V46E1_NO_VALIDATOR'
The pinned Agave 4.3.2 solana-test-validator was not found. No candidate created.
V46E1 runs only on the validator the V45 FIX1 signed run used. It lives inside one of the workspace candidates as
  <candidate>/agave/solana-release/bin/solana-test-validator
A solana-test-validator on PATH is deliberately not used. To locate the pinned binary:
  find "$HOME" -maxdepth 6 -path '*/agave/solana-release/bin/solana-test-validator' 2>/dev/null
then put GHOST_TEST_VALIDATOR=<that path> in front of the same bash command and run it again.
V46E1_NO_VALIDATOR
  exit 1
fi
VALIDATOR=$(realpath -e "${VINFO[0]}"); VALIDATOR_SOURCE=${VINFO[1]}; VERSION_LINE=${VINFO[2]}; V45_VERSION_LINE=${VINFO[3]}
if [[ "$V45_VERSION_LINE" != - && "$V45_VERSION_LINE" != "$VERSION_LINE" ]]; then
  printf 'This validator reports:\n  %s\nThe V45 FIX1 signed run recorded:\n  %s\nThey must be the same build. No candidate created.\n' "$VERSION_LINE" "$V45_VERSION_LINE" >&2; exit 1
fi
printf 'GHOST V46E1 validator: %s\n  %s (%s)\n' "$VERSION_LINE" "$VALIDATOR" "$VALIDATOR_SOURCE"
# The circuit tool is the xark 0.3.1 binary V46C1 used and V46D2 sealed again. Nothing is installed.
XARK="$E/tools/xark"
[[ -f "$XARK" && -x "$XARK" ]] || { echo "The sealed xark binary is missing or not executable: $XARK. No candidate created." >&2; exit 1; }
"$XARK" --version | grep -E '^xark 0\.3\.1([[:space:]]|$)' >/dev/null || { echo "This gate needs xark 0.3.1; $XARK reports: $("$XARK" --version 2>&1 | head -n 1). No candidate created." >&2; exit 1; }
# The local shielded pool prover must already be running on loopback. This gate neither starts nor downloads one.
py - <<'V46E1_PROVER' || { echo 'The local SPP prover is not answering on http://127.0.0.1:3001/health. Start it, then run this command again. No candidate created.' >&2; exit 1; }
import urllib.request
with urllib.request.build_opener(urllib.request.ProxyHandler({})).open('http://127.0.0.1:3001/health',timeout=5) as r: assert r.status==200
V46E1_PROVER
C=$(mktemp -d "$W/private-funding-v46e1.XXXXXX")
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
trap 'rc=$?; echo "V46E1 stopped at line $LINENO (exit $rc); candidate preserved: $C" >&2; if [[ -s "$C/evidence/validator.stdout.txt" ]]; then echo "--- last validator output ---" >&2; tail -n 25 "$C/evidence/validator.stdout.txt" >&2; fi; if [[ -n "$VPID" && -e "$C/ledger/validator.log" ]] && ! kill -0 "$VPID" 2>/dev/null; then echo "--- validator exited; last lines of its log ---" >&2; tail -n 40 "$C/ledger/validator.log" | cut -c1-400 >&2; fi' ERR
printf '\nGHOST V46E1 candidate: %s\n' "$C"
mkdir -p "$C"/{host/tests,circuit/src,fixtures,mollusk-v46d3,sbf,evidence,ledger-state,tools}
cp "$F/host/"{Cargo.toml,Cargo.lock} "$C/host/"
cp "$F/circuit/"{Cargo.toml,Cargo.lock,rust-toolchain.toml} "$C/circuit/"; cp "$F/circuit/src/lib.rs" "$C/circuit/src/"
cp "$F/fixtures/"* "$C/fixtures/"; cp "$F/snapshots/"* "$C/mollusk-v46d3/"
cp "$F/sbf/ghost_atomic_cpi_gate.so" "$C/sbf/"
cp "$F/"{spp.so,token.so,AUTHORIZATION.md,CHECKPOINT.md,REVISION-3.md} "$C/"
cp "$F/evidence/program.sha256" "$C/evidence/prior-program.sha256"
cp -L "$XARK" "$C/tools/xark"; chmod 700 "$C/tools/xark"; XARK="$C/tools/xark"; "$XARK" --version > "$C/evidence/xark-version.txt"
printf '%s\n' "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" "$H" "$L" > "$C/evidence/prior-paths.txt"
"$VALIDATOR" --version > "$C/evidence/validator-version.txt"
py - "$VALIDATOR" "${VINFO[0]}" "$VALIDATOR_SOURCE" "$VERSION_LINE" "$V45_VERSION_LINE" "$C/evidence/validator.json" <<'V46E1_VALIDATOR_RECORD'
import hashlib,json,sys
real,found,source,line,v45,out=sys.argv[1:]
h=hashlib.sha256();size=0
with open(real,'rb') as f:
    for block in iter(lambda:f.read(1<<20),b''): h.update(block);size+=len(block)
with open(out,'w') as f:
    json.dump({'path':found,'realpath':real,'located':source,'version_line':line,'v45_fix1_version_line':None if v45=='-' else v45,'sha256':h.hexdigest(),'bytes':size},f,indent=1,sort_keys=True);f.write('\n')
V46E1_VALIDATOR_RECORD
cat > "$C/DO_NOT_DEPLOY.txt" <<'NOTICE'
TEST ONLY. Revision 3 of the GHOST AMM program (the ELF V46D3 built and sealed) on a fresh local ledger of the pinned Agave 4.3.2 solana-test-validator, with every proof made during the run and the wallets funding themselves: four deposits of round amounts, shielded transactions of the wallets' own that make the note an operation takes, withdrawals at the end. The program verifies application proofs with a seeded Groth16 key that anyone can forge; its id is a fixed byte pattern nobody holds a key for; the mint is synthetic; every transaction is signed by one of three publicly known test keys. The pool keys are in fixtures/pool-keys.txt and recovery/holders and are derived from fixed labels: they hide nothing. live/ holds the private witnesses of this test (the .json files) and reference/notes.tsv opens every note of the run: amounts and blindings of a lifecycle whose every value is known in advance. Who signs is public; amounts are hidden from the ledger, not from a holder of the pool key; at the end the trader's two remaining notes can be read from the custody accounts, because nobody else has notes in this local shielded pool (FUNDING.md, section 3). One validator, one ledger source, one machine and one disk for the validator, the recovery tool and both provers; no fork, no forester; reads at finalized commitment only. Every request this gate, the recovery tool and the prove command make goes to 127.0.0.1, but that validator version listens for RPC and faucet connections on all interfaces while it runs (twenty minutes or more), so run it only on a trusted machine and network; its faucet is capped at zero. No real funds, public RPC, deployment or migration. Never deploy this ELF and never reuse these keys. Do not upload the ledger directory, snapshots, recovery output, witnesses, proofs, fixtures, key files or ELF files.
NOTICE
cat > "$C/FUNDING.md" <<'V46E1_NOTES'
# V46E1: the wallets fund themselves

TEST ONLY. Synthetic keys, a seeded verifying key, one local validator. Read sections 3 and 6 before quoting this.

This file describes a run that ended with the PASSED line and `evidence/v46e1-results.sha256`. The gate writes it
before the ledger starts: in a candidate of a stopped run it describes what was intended, not what happened.
The rule is CHECKPOINT.md (V46D2), the program is revision 3 (V46D3, REVISION-3.md). Neither changes here, and
neither does the relation: nothing new is to be audited. What changes is what the wallets do around the pool.

V46D5 made every proof during the run, but each wallet had deposited exactly the amounts its operations would take.
Six amounts of the lifecycle could be read from those deposits. In this run none can.

## 1. What ran

- **Ledger, programs, relation, key.** As in V46D5: a fresh local ledger of the pinned Agave 4.3.2 validator; the
  shielded pool, the SPL token program and the revision 3 ELF V46D3 sealed, loaded at genesis; the relation compiled
  again and compared, byte for byte, with the circuit V46D2 sealed; the seeded test key.
- **Deposits.** Four, of round amounts: each wallet deposits 20,000,000,000 lamports and 15,000,000,000 base units,
  once. V46D5 had ten deposits, six of them of exactly an operation's amount.
- **The wallets' own transactions.** Ten shielded transactions that have nothing to do with the pool's program: the
  wallet spends notes of its own and makes notes for itself. Six of them make the note an operation is about to take,
  of exactly its amount, and a second note with the rest. Four take notes out after the pool is closed (section 2).
- **Operations.** The seven of the lifecycle, each proven during the run from what the recovery tool rebuilt, as in
  V46D5, with the same extras: a third wallet that deposits five times in between, a window that passes, two proofs
  for one version. The states are the states V46D2 sealed; the notes are other notes (section 4).
- **Transactions.** 93 signed legacy transactions: 75 accepted, 18 refused. 19 shielded pool proofs (nine with an
  application proof, ten for the wallets' own transactions), more if the machine was slow.
- **At the end.** The pool is closed. The founder has taken out everything it had. The trader has taken out round
  amounts and keeps two notes. The shielded pool's custody holds those two notes and the third wallet's five.

## 2. How a wallet funds an operation, and how it leaves

Before an operation that takes a note of the actor:

1. **Recover.** The tool rebuilds the pool state from finalized ledger data and the pool key, as before. Only now
   does the actor know what the operation will cost.
2. **Fund.** The actor proves and sends a transaction of its own: its notes in, a note of exactly the amount out, the
   rest as a second note. One proof of the shielded pool, no application proof. The wallet alone signs. The
   instruction goes to the shielded pool itself and names neither the pool's program nor the pool's address.
3. **Read the tree again.** The operation's proof needs a root that contains the new note. The tool reads the tree
   alone, at finalized commitment. The state is not recovered a second time: the driver requires the pool account at
   that slot to be, byte for byte, the one the state was recovered from. Had it moved, the actor would start again.
4. **Prove and settle** as in V46D5. The actor's note is found among the tool's leaves by its commitment.

| transaction | wallet | asset | notes in | notes out | paid out in public |
|---|---|---|---|---|---|
| fund_bootstrap_base, fund_bootstrap_sol | founder | base units, lamports | 1 | 2 | nothing |
| fund_add_base, fund_add_sol | trader | base units, lamports | 1 | 2 | nothing |
| fund_buy | trader | lamports | 2 | 2 | nothing |
| fund_sell | trader | base units | 2 | 2 | nothing |
| withdraw_founder_base, withdraw_founder_sol | founder | base units, lamports | 2 | 0 | everything it has |
| withdraw_trader_base | trader | base units | 3 | 1 | 15,000,000,000 |
| withdraw_trader_sol | trader | lamports | 3 | 1 | 19,000,000,000 |

`fund_buy` and `fund_sell` spend two notes: what was left over earlier, and what the pool paid the trader in
`remove`. So a wallet funds itself from notes the pool made as well as from its own. The withdrawals spend what was
left over and what the pool paid out. The proof shapes are the ones the operations use (2x2 and 3x4); unused slots
are compact padding.

One operation needs the latest state; a note needs to be exact. Given a larger note, the SDK would balance the
transaction with a change note of its own; the statement names every note an operation makes and has no place for
one. If another operation settles first, the proof is refused (7105, as V46D5 showed) and the state is recovered
again. A note made for a buy or a sell still fits: its amount was the trader's choice. A note made for an add does
not: what an add costs depends on the reserves, so the actor funds itself again. Section 7, decision 3.

## 3. What the ledger shows, and to whom

### 3.1 To anybody

| what | shown |
|---|---|
| who deposits, funds itself, adds, removes, trades, withdraws | yes: each transaction is signed by its wallet |
| the kind of every operation, its version, its slot window | yes: they are in the statement |
| share balances and the share supply before and after | yes: they are in the statement and in the position accounts |
| how many notes a transaction spends and makes | yes: unused proof slots are compact |
| that the notes a wallet's own transaction makes are its own | yes: they are marked as owned by the signer |
| deposits and withdrawals: wallet, asset, amount | yes |
| the reserves, before or after any operation | no |
| what an add costs, what a remove or an exit pays | no |
| the size of a trade, and so the price | no |
| the amount of any note: the one that funds, the rest, the payout | no |

So the ledger shows who does what and when, and hides how much. Nothing here hides who: no anonymity is claimed.

What can be worked out from what is shown:

- **Shares give fractions.** The trader's add minted 250,000,000 shares on a supply of 1,000,000,000: it added a
  quarter of each reserve. Its remove burned 100,000,003 of 1,250,000,000. The sizes of adds and removes relative to
  the pool are public; their amounts are not, as long as the reserves are not.
- **Deposits and withdrawals give a wallet's result, if it takes out everything.** The founder put in
  20,000,000,000 lamports and took out 20,111,805,269; it put in 15,000,000,000 base units and took out
  14,945,484,726. Its result over the whole lifecycle is public. Not how it came about: two equations, and four
  amounts nobody outside knows (both reserves at bootstrap, the buy, the sell).
- **Custody is public, and it is the sum of all notes.** The shielded pool's custody accounts show, at any moment,
  how much of each asset all unspent notes add up to. The trader took out round amounts and kept two notes. At the end
  of this run its base note is the only base note left, so the custody account shows its amount; its lamport note is
  the lamport custody less the third wallet's five public deposits. The checker asserts both. A note is hidden among
  the notes of others, and here there are no others. On a shielded pool that many wallets use, custody tells nothing
  about one of them. The same follows from the founder's result: what it gained the trader lost.
- **A wallet that does one thing and leaves shows it.** Deposit, one buy, withdraw everything: the difference is the
  trade. The amounts of single operations are hidden among several, not from an observer who sees only one.

### 3.2 To a holder of the pool key

A holder decrypts every checkpoint (CHECKPOINT.md). It sees the reserves after every operation, so the size of every
add, remove and trade, and it sees on the ledger who signed each. It does not see the wallets' other notes: what
a wallet has left over is hidden from it as well.

Every actor needs the pool key to prove. So in this design the amounts are hidden from the public, not from the
other users of the pool. Whoever may use the pool may read it. This is the open decision of V46D2 and V46D4: who
gets the key.

### 3.3 What changed since V46D5

V46D5's own status file listed six amounts that its deposits published: 4,000,000,007 and 7,000,000,011 (bootstrap),
1,000,000,002 and 1,750,000,003 (add), 350,000,003 (buy), 123,456,789 (sell). In this run they are the amounts of
six notes the wallets make for themselves, and the ledger shows none of them. The checker searches everything the
run published, deposits and withdrawals included, for every hidden amount and every blinding (section 4).

## 4. What is checked

By the Rust phase `prepare`, before the ledger starts: the plan. Every note of the run, with the SDK: the four
deposit notes, what each of the wallets' ten transactions spends and makes, what each operation spends and makes.
The six funding notes are of exactly what the oracle says the actor pays in. What goes into a transaction comes out
of it. The statements have the configuration, state hashes, owner, position, share supply, operation, version and
key commitments V46D2 sealed, and with the sealed windows the sealed intent hashes. Deposits need no proof, so the
four are run under Mollusk with the pinned program; the tree they leave is the reference for the ledger's.

By the Rust phase `final`, with the SDK: for every state what V46D5 checked; for each of the wallets' transactions
that it spends and makes the plan's notes, names the root of the read it was made from, and pays out the plan's
amount; and for every leaf of the final tree that it is the plan's next note or the third wallet's next deposit.

By `check.py`, which shares no code with anything else:

- every signature, message, account change, lamport and token unit of the 93 transactions, against its own script;
- for each of the wallets' ten transactions: the wallet alone signs; the instruction is the shielded pool's and
  names nothing of the pool; nullifiers and new notes are the plan's; the amount paid out is the one this checker's
  own oracle computes;
- **every leaf opened.** From owner, asset, amount and blinding it recomputes each of the 43 commitments with its
  own Poseidon and requires the leaf the ledger holds; each amount is the one its own oracle computes;
- **balance.** Every transaction that spends notes is balanced per asset; the notes unspent at the end are exactly
  what the custody accounts hold;
- every statement against the sealed one: equal, except the window and the intent, and exactly those fields that
  depend on which notes move (the reserve notes before and after, the transaction hash, the ciphertext);
- every pool account: configuration, version, share supply, state hash and key commitment are the bytes V46D3 got
  under Mollusk for the sealed proofs; every checkpoint is decrypted and holds the oracle's reserves;
- the recovery output and its 62 faults per state, and the six reads of the tree alone;
- **an observer's search** of everything the run published: every transaction, log and account, for every hidden
  amount and every blinding. The count is in `evidence/gate-status.json`.

## 5. Numbers

The run's own figures are in `evidence/gate-status.json`: `wallet_transactions[]`, `proofs[]`, `operations[]`.

- **Size.** A wallet's own transaction is one legacy transaction: 896 bytes for one note in and two out, 962 for two
  in and two out, 753 to 1,077 for the withdrawals. The limit is 1,232. Two notes of different assets in one
  transaction, with four notes out, would not fit; so each asset is funded separately.
- **Cost.** Per transaction of a wallet's own: the signature fee and the shielded pool's fee, 5,000 lamports each
  here. The record of each spent note (967,440 lamports of rent) is paid from the tree account, as for operations.
- **Compute.** Recorded per transaction in `wallet_transactions[].compute_units` and `operations[].compute_units`;
  `compute_units_max` is the largest operation. A wallet's own transaction verifies one proof of the shielded pool,
  an operation verifies that and the application proof. The limit is 1,400,000 units per transaction.
- **Time.** Funding adds one proof, one transaction and one wait for finality to an operation: the actor's own note
  must be finalized before the tree is read again. On mainnet that is some 13 seconds on top of the cycle of V46D5.
  A wallet that keeps suitable notes ready does not pay it; one that funds itself only once it knows the state does.
- **Root age.** A wallet's transaction names the root of the read it was proven from; other writes may come in
  between. The limits V46D5 measured apply: 500 roots, one per slot in which the tree is written.

## 6. What this run does not show

- **Who.** Every wallet signs and pays for its own transactions. A relayer, or the shielded pool's rail on which the
  owner does not sign, is not used. The pool's operations name their owner in any case: positions are public.
- **Hidden counts.** Unused proof slots are compact, so the number of notes spent and made is public. The SDK can
  pad with random notes instead; this test needs a plan that is the same in every run.
- **Notes from others.** Each wallet funds itself from its own deposit and from what the pool paid it. A wallet
  that is paid by another wallet first is not rehearsed.
- **Withdrawals over time,** to other accounts, or in several steps.
- **More users.** Two wallets use the pool, and besides them only the third wallet has notes in this shielded pool.
  That the trader's two notes can be read from custody (section 3.1) is a property of this run, not of the design.
- **A processed nullifier queue,** a second ledger source, a fork or reorganization, separate machines: as V46D5.
- **A client.** The driver is a test script. It never learns the amount of a note; the prove command knows all.
- **Production keys.** The verifying key is seeded. No independent audit, no ceremony, no release authorization.

## 7. Decisions for the project owner

Still open from V46D2, V46D4 and V46D5: the pool key is held by the people who use the pool and cannot be revoked;
who runs followers; how a newcomer gets the key; whether old keys are kept; finalized or confirmed reads; the
throughput of one pool; windows and retries. New, or sharper now:

1. **Who may read the pool.** Private funding hides amounts from the public. A holder of the pool key still sees
   every size, and every actor holds the key. If the pool is open to anyone, anyone can become a holder. Decide
   whether the pool is for a known group, or whether a service proves for users and what that service may learn.
2. **Share amounts.** They are public and give the size of every add and remove relative to the pool. With the
   deposits no longer telling amounts, this is the largest remaining leak to the public. Hiding them is a change
   of the relation and of the position accounts.
3. **Exact notes, or change.** The relation takes a note of exactly the amount. So the actor funds itself after it
   knows the state, and an add whose state moved needs a new note. A relation that takes a larger note and returns
   the rest would remove the step and the wait. It is a new relation: decide before the audit freezes this one.
4. **What the client does by default:** keep notes ready or fund on demand; take out round amounts or everything;
   compact or random padding; whether it warns a user whose single operation would be readable from its withdrawal.
5. **Who signs.** Whether showing who trades is acceptable for the launchpad. If not, that is a different design of
   the position accounts, not a client setting.
V46E1_NOTES
cat > "$C/host/tests/private_funding.rs" <<'V46E1_HOST_RUST'
//! V46E1: the wallets fund themselves. Deposits are round amounts; before an operation the wallet makes, in a shielded
//! transaction of its own, the note the operation takes; after the pool is closed it takes its notes out.
//!   prepare: the starting accounts and the four deposits under Mollusk (their tree is the reference for the ledger's),
//!            the deposit instructions of a third wallet, and the plan: every note of the run, checked against the
//!            oracle and against the states V46D2 sealed.
//!   funded:  authenticates the ledger's tree after the four signed deposits.
//!   move:    one request of the driver. Proves one transaction of a wallet's own -- a split that funds an operation,
//!            or a withdrawal -- from the tree the recovery tool read. No pool key and no pool state is involved.
//!   live:    one request of the driver, as in V46D5. Builds the relation witness and the shielded pool transaction
//!            of one operation for a slot window chosen now, the pool's side from the recovery tool's output. The
//!            actor's notes are the ones its own transaction made: they are found among the tool's leaves.
//!   final:   for every state, checks the recovery tool's output with the SDK; checks every transaction of the
//!            wallets against the plan; opens every leaf of the final tree.
//! Synthetic keys and a seeded verifying key; never deploy.
#![allow(dead_code,unused_imports)]
use ghost_amm_note_binding::{LpTransitionInputs,state_hash,intent_hash,movement_anchors,key_commitment,next_pool_key,checkpoint_pad};
use spr_circuit::{Field,SigningPubkey,UtxoOwner,to_bytes,from_bytes,poseidon};
use spr_circuit::protocol::{Utxo as CircuitNote,UtxoMeta};
use spr_instruction::{derive_output_blinding_seed,derive_private_tx_blinding,derive_transact_output_blinding};
use spr_keypair::{ShieldedKeypair,ShieldedAddress,NullifierKey,X25519Pubkey};
use spr_hasher::{Hasher,Sha256};
use spr_transaction::{Utxo,Data,Mint,utxo::SppProofInputUtxo,instructions::transact::{ConfidentialTransaction,SppProofOutputUtxo,SppProofInputs,shape::canonical_shape,BN254_MODULUS_DEC}};
use solana_address::Address;
use solana_keypair::Keypair;
use std::{collections::HashSet,fs,path::{Path,PathBuf}};
/// The application id the relation binds. No program with this id exists in this gate.
const APP:[u8;32]=[80;32];
const BASE:[u8;32]=[66;32];
const POOL_SEED:&[u8]=b"ghost-v46d-private-pool";
const EXPIRY:u64=1_900_000_000;
const NAMES:[&str;7]=["bootstrap","add","remove","buy","sell","founder_exit","trader_exit"];
/// Pool state after each operation in the V46C-P1 accounting oracle's canonical lifecycle:
/// base, net quote, fee quote, earned fees, shares.
const ORACLE:[[u64;5];7]=[[4_000_000_007,7_000_000_011,0,0,1_000_000_000],[5_000_000_009,8_750_000_014,0,0,1_250_000_000],[4_599_999_997,8_049_999_992,0,0,1_149_999_997],
    [4_413_850_643,8_389_499_994,10_500_001,10_500_001,1_149_999_997],[4_537_307_432,8_161_227_887,17_348_165,17_348_165,1_149_999_997],[591_822_699,1_064_507_967,2_262_805,17_348_165,149_999_997],[0,0,0,17_348_165,0]];
/// The four funding deposits, in leaf order: (role 0 founder / 1 trader, asset 0 SOL / 1 base, amount). Each role
/// deposits its 20_000_000_000 lamports and 15_000_000_000 base units once: no amount of an operation is in a deposit.
const DEPOSITS:[(usize,usize,u64);4]=[(0,0,20_000_000_000),(0,1,15_000_000_000),(1,0,20_000_000_000),(1,1,15_000_000_000)];
/// The wallets' own shielded transactions, in ledger order: name, role, asset (0 SOL / 1 base), proof shape, the notes
/// it creates for the wallet itself, the amount it withdraws to the wallet's public account. plan() names the inputs.
/// The first six fund an operation with a note of exactly its amount; the note that is left over comes second. The
/// last four take notes out after the pool is closed: the founder everything it has, the trader round amounts.
/// Shapes are the ones the operations use (2x2, 3x4): the prover that proves the lifecycle has their keys.
const MOVES:[(&str,usize,usize,(usize,usize),&[u64],u64);10]=[
    ("fund_bootstrap_base",0,1,(2,2),&[4_000_000_007,10_999_999_993],0),("fund_bootstrap_sol",0,0,(2,2),&[7_000_000_011,12_999_999_989],0),
    ("fund_add_base",1,1,(2,2),&[1_000_000_002,13_999_999_998],0),("fund_add_sol",1,0,(2,2),&[1_750_000_003,18_249_999_997],0),
    ("fund_buy",1,0,(2,2),&[350_000_003,18_600_000_016],0),("fund_sell",1,1,(2,2),&[123_456_789,14_276_543_221],0),
    ("withdraw_founder_base",0,1,(2,2),&[],14_945_484_726),("withdraw_founder_sol",0,0,(2,2),&[],20_111_805_269),
    ("withdraw_trader_base",1,1,(3,4),&[54_515_274],15_000_000_000),("withdraw_trader_sol",1,0,(3,4),&[888_194_731],19_000_000_000)];
fn f(n:u64)->Field{Field::from(n)}
fn limbs(b:&[u8;32])->[Field;2]{[Field::from(u128::from_le_bytes(b[..16].try_into().unwrap())),Field::from(u128::from_le_bytes(b[16..].try_into().unwrap()))]}
fn le(x:Field)->[u8;32]{let mut b=to_bytes(&x);b.reverse();b}
fn hex(b:&[u8])->String{b.iter().map(|x|format!("{x:02x}")).collect()}
fn base_mint()->Mint{Mint::new(Address::new_from_array(BASE),2)}
/// Salts, seeds and the first pool key must be unguessable in use. Here they are derived from fixed labels
/// so that every run produces the same fixtures; 31 bytes of SHA-256 are below the field modulus.
fn prf(label:&str,n:u64)->Field{let mut h=Sha256::hashv(&[b"GHOST V46D2 fixture",label.as_bytes(),&n.to_le_bytes()]).unwrap();h[0]=0;from_bytes(&h).unwrap()}
/// The pool key that opens the checkpoint of state `version` (1 is the state after bootstrap). The founder chooses
/// the first one; every later one is the successor of the one before.
fn pool_key(version:u64)->Field{assert!(version>=1);let mut k=prf("pool-key",1);for _ in 1..version{k=next_pool_key(k);}k}
fn plain(x:&LpTransitionInputs)->[Field;7]{let open=if x.closed==f(0){f(1)}else{f(0)};[x.new[0],x.new[1],x.new[2],x.new[3],x.salt[1],open*x.outputs[0].blinding,open*x.outputs[1].blinding]}
/// The nonce of a checkpoint is the private transaction hash of its own transition.
fn encrypt(x:&mut LpTransitionInputs,k:Field,m:[Field;7]){for i in 0..7{x.checkpoint[i]=m[i]+checkpoint_pad(k,x.anchors[4],i as u64);}}
/// Key commitments and ciphertext of the transition from `version`, as the relation demands them.
fn seal(x:&mut LpTransitionInputs,version:u64){
    let init=version==0;let kp=if init{f(0)}else{pool_key(version)};let kn=pool_key(version+1);
    x.pool_key=[kp,kn];x.key=[if init{f(0)}else{key_commitment(kp)},key_commitment(kn)];let m=plain(x);encrypt(x,kn,m);
}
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
fn statement(x:&LpTransitionInputs)->Vec<u8>{x.config.into_iter().chain([x.prior,x.successor]).chain(x.owner).chain(x.position).chain(x.supply).chain(x.request).chain([x.intent]).chain(x.anchors).chain(x.key).chain(x.checkpoint).flat_map(le).collect()}
fn write_fixture(root:&Path,name:&str,x:&LpTransitionInputs){let p=statement(x);assert_eq!(p.len(),1088);fs::write(root.join(format!("{name}.json")),x.to_json().unwrap()).unwrap();fs::write(root.join(format!("{name}.public.le")),p).unwrap();}
fn rehash(x:&mut LpTransitionInputs){x.prior=state_hash(x.config,x.old,x.supply[0],x.request[1],x.salt[0],x.key[0]);x.successor=state_hash(x.config,x.new,x.supply[1],x.request[1]+f(1),x.salt[1],x.key[1]);x.intent=intent_hash(x.prior,x.successor,x.owner,x.position,x.request,x.amount,x.limits,x.delta,x.salt[2]);let k=x.pool_key[1];let m=plain(x);encrypt(x,k,m);}
/// The relation itself, evaluated natively over these inputs: the same function `xark build` compiles. It panics on
/// the first unsatisfied constraint. The Groth16 prover remains the authority; this is an early, readable check.
fn relation(x:&LpTransitionInputs){
    ghost_amm_note_binding::__lp_transition_entry(x.config,x.prior,x.successor,x.owner,x.position,x.supply,x.request,x.intent,x.anchors,x.key,x.checkpoint,x.old,x.new,x.amount,x.limits,x.delta,x.aux,x.flags,x.closed,x.salt,x.pool_key,x.inputs.clone(),x.outputs.clone(),x.private_blinding);
}
struct Party{address:ShieldedAddress,key:NullifierKey}
struct Parties{pool:Address,pool_party:Party,founder:ShieldedKeypair,trader:ShieldedKeypair}
impl Parties{
    fn new()->Self{
        let founder=ShieldedKeypair::from_keypair(&Keypair::new_from_array([131;32])).unwrap();let trader=ShieldedKeypair::from_keypair(&Keypair::new_from_array([132;32])).unwrap();
        // The reserve's nullifier secret is the public constant zero, so only a signature of the program address
        // could authorize a spend. Its viewing point is a hash output nobody holds a secret for: the shielded
        // pool's own ciphertext of a reserve output opens for no one, and reserve notes are recovered from the
        // proven checkpoint instead.
        let mut u=Sha256::hashv(&[b"GHOST V46D pool viewing point: no secret exists"]).unwrap();u[31]&=0x7f;let viewing=X25519Pubkey::from_u(u).unwrap();
        let (pool,_)=Address::find_program_address(&[POOL_SEED,&BASE,&[0u8]],&Address::new_from_array(APP));
        let key=NullifierKey::from_secret([0;31]);assert_eq!(key.pubkey().unwrap(),spr_interface::ZERO_NULLIFIER_PUBKEY);
        let address=ShieldedAddress::for_pda(&pool,key.pubkey().unwrap(),viewing);assert_eq!(address.solana_address().unwrap(),pool);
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
    let seed=to_bytes(&prf("transaction-seed",seed));let output_seed=derive_output_blinding_seed(&first,&seed).unwrap();let private_blinding=from_bytes(&derive_private_tx_blinding(&first,&seed).unwrap()).unwrap();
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
/// A wallet's own shielded transaction: its notes in, notes to itself out, at most one public withdrawal to its own
/// account. Only the wallet signs. Unused slots of the proof shape are compact padding, as in the operations.
/// Returns the SDK transaction finalized and encrypted, the opened outputs, and the accounts of the withdrawal.
fn own(p:&Parties,k:usize,inputs:&[SppProofInputUtxo])->(SppProofInputs,Vec<SppProofInputUtxo>,Vec<TransactInterfaceTransferAccounts>){
    let (_,who,asset,(n_in,n_out),outs,withdraw)=MOVES[k];let mint=if asset==0{Mint::SOL}else{base_mint()};
    let actor=p.party(who);let actor_address=p.actor_address(who);let first=inputs[0].nullifier;let shape=Shape::new(n_in,n_out);
    assert!(shape.is_supported()&&!inputs.is_empty()&&inputs.len()<=n_in&&outs.len()<=n_out);
    assert!(inputs.iter().all(|n|n.utxo.ring_program_id.is_none()&&n.utxo.asset==mint&&n.utxo.owner==actor.address.signing_pubkey),"a wallet spends its own notes of one asset");
    assert_eq!(inputs.iter().map(|n|u128::from(n.utxo.amount)).sum::<u128>(),outs.iter().map(|x|u128::from(*x)).sum::<u128>()+u128::from(withdraw),"{}: what goes in comes out",MOVES[k].0);
    let seed=to_bytes(&prf("own-transaction-seed",46300+k as u64));let output_seed=derive_output_blinding_seed(&first,&seed).unwrap();
    let mut tx=ConfidentialTransaction::from_proof_inputs_compact(inputs.to_vec(),actor_address).unwrap().with_blinding_seed(seed).unwrap().with_output_tree_id(0).unwrap().with_transaction_signers(&[actor_address]);
    let mut opened=Vec::new();
    for (i,amount) in outs.iter().enumerate(){
        tx.add_output_utxo(SppProofOutputUtxo::new(mint,*amount,actor.address).unwrap()).unwrap();
        opened.push(note(&actor.address,&actor.key,mint,*amount,0,derive_transact_output_blinding(&first,&output_seed,i as u32).unwrap()));
    }
    let mut groups=Vec::new();
    if withdraw>0{groups.push(tx.withdraw_to(mint.asset,withdraw,actor_address,if asset==0{None}else{Some(Address::new_from_array(spr_interface::pda::spl_token_program_id().to_bytes()))}).unwrap());}
    tx.pad_utxos_with_empty_outputs(shape,&actor.address).unwrap();
    let finalized=tx.finalize(&actor.address).unwrap().with_expiry_unix_ts(EXPIRY);
    assert_eq!((finalized.input_utxos().len(),finalized.output_utxos().len()),(n_in,n_out));
    for (i,n) in inputs.iter().enumerate(){assert_eq!(finalized.input_utxos()[i].nullifier,n.nullifier);}
    for n in &finalized.input_utxos()[inputs.len()..]{assert!(n.is_dummy()&&n.is_compact());}
    for (i,n) in opened.iter().enumerate(){assert_eq!(finalized.output_utxos()[i].hash(0).unwrap(),n.utxo_hash,"SDK output opening {i}");}
    for o in &finalized.output_utxos()[outs.len()..]{assert!(o.is_dummy()&&o.compact);}
    let vk=p.actor(who).get_transaction_viewing_key(&first).unwrap();let proof_inputs=finalized.encrypt_with_viewing_key(&vk).unwrap();
    assert_eq!(proof_inputs.external_data.instruction_discriminator,spr_interface::instruction::tag::TRANSACT);
    assert_eq!(proof_inputs.owner_signer_pubkeys().unwrap(),vec![actor_address],"the wallet is the only owner that signs");
    (proof_inputs,opened,groups)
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
    let old=row.old.map(f);let new=row.new.map(f);let supply=row.supply.map(f);let position=row.position.map(f);let request=row.request.map(f);let amount=f(row.amount);let limits=row.limits.map(f);let delta=row.delta.map(f);let aux=row.aux.map(f);let flags=row.flags.map(f);let closed=f(u64::from(terminal));let salt=[prf("state-salt",row.salt[0]),prf("state-salt",row.salt[1]),prf("intent-salt",row.salt[2])];
    let mut x=LpTransitionInputs{config,prior:f(0),successor:f(0),owner,position,supply,request,intent:f(0),anchors,key:[f(0);2],checkpoint:[f(0);7],old,new,amount,limits,delta,aux,flags,closed,salt,pool_key:[f(0);2],inputs:input_notes,outputs:output_notes,private_blinding};
    seal(&mut x,row.request[1]);rehash(&mut x);
    (x,opened)
}
struct Op{name:&'static str,row:Row,who:usize,seed:u64,inputs:Vec<SppProofInputUtxo>,opened:Vec<SppProofInputUtxo>,app:LpTransitionInputs}
struct Move{name:&'static str,who:usize,inputs:Vec<SppProofInputUtxo>,opened:Vec<SppProofInputUtxo>}
/// Everything that is fixed before any proof exists: the four deposit notes, the ten transactions of the wallets and
/// the seven operations, chained. `order` lists what writes notes to the tree, in ledger order: 'd' deposits, 'm'
/// wallet transactions, 'o' operations, each with its index.
struct Plan{funded:Vec<SppProofInputUtxo>,moves:Vec<Move>,ops:Vec<Op>,order:Vec<(char,usize)>}
impl Plan{
    /// The notes one step appends to the tree, in order.
    fn appended(&self,step:(char,usize))->Vec<&SppProofInputUtxo>{match step{('d',i)=>vec![&self.funded[i]],('m',k)=>self.moves[k].opened.iter().collect(),('o',i)=>self.ops[i].opened.iter().collect(),_=>unreachable!()}}
    /// The planned leaves up to and including a step.
    fn leaves_through(&self,step:(char,usize))->Vec<[u8;32]>{let at=self.order.iter().position(|s|*s==step).expect("a step of the plan");self.order[..=at].iter().flat_map(|s|self.appended(*s)).map(|n|n.utxo_hash).collect()}
}
fn plan(p:&Parties)->Plan{
    let tree=spr_interface::pda::tree(0);
    let funded:Vec<SppProofInputUtxo>=DEPOSITS.iter().enumerate().map(|(i,(role,asset,amount))|{let party=p.party(*role);
        note(&party.address,&party.key,if *asset==0{Mint::SOL}else{base_mint()},*amount,i as u64,spr_interface::instruction::deposit_blinding(&tree.to_bytes(),i as u64).unwrap())}).collect();
    let rows=rows();let who=[0usize,1,1,1,1,0,1];let mut ops:Vec<Op>=Vec::new();let mut moves:Vec<Move>=Vec::new();let mut order:Vec<(char,usize)>=(0..4).map(|i|('d',i)).collect();
    fn mv(p:&Parties,moves:&mut Vec<Move>,order:&mut Vec<(char,usize)>,inputs:Vec<SppProofInputUtxo>){let k=moves.len();let (_,opened,_)=own(p,k,&inputs);order.push(('m',k));moves.push(Move{name:MOVES[k].0,who:MOVES[k].1,inputs,opened});}
    for (i,row) in rows.iter().enumerate(){
        // What a wallet does before this operation: it makes the note the operation will take, of exactly its amount.
        match i{
            0=>{mv(p,&mut moves,&mut order,vec![funded[1].clone()]);mv(p,&mut moves,&mut order,vec![funded[0].clone()]);}
            1=>{mv(p,&mut moves,&mut order,vec![funded[3].clone()]);mv(p,&mut moves,&mut order,vec![funded[2].clone()]);}
            // From here the trader also spends what the pool paid it: the SOL and the base units of remove.
            3=>{let v=vec![moves[3].opened[1].clone(),ops[2].opened[3].clone()];mv(p,&mut moves,&mut order,v);}
            4=>{let v=vec![moves[2].opened[1].clone(),ops[2].opened[2].clone()];mv(p,&mut moves,&mut order,v);}
            _=>{}
        }
        // That note is of exactly the amount the oracle says the actor pays in. Given any other note the SDK balances
        // the transaction with a change note of its own, and the relation knows no such note.
        let exact:Vec<(usize,u64)>=match i{0=>vec![(0,row.delta[0]),(1,row.delta[1]+row.delta[2])],1=>vec![(2,row.delta[0]),(3,row.delta[1]+row.delta[2])],3=>vec![(4,row.amount)],4=>vec![(5,row.amount)],_=>vec![]};
        for (k,amount) in exact{assert_eq!(moves[k].opened[0].utxo.amount,amount,"{}: the note for {} is not of exactly its amount",MOVES[k].0,NAMES[i]);}
        let reserve=|ops:&Vec<Op>|vec![ops[i-1].opened[0].clone(),ops[i-1].opened[1].clone()];
        // Base before SOL in every pair; the actor's notes follow the reserve pair.
        let inputs=match i{0=>vec![moves[0].opened[0].clone(),moves[1].opened[0].clone()],1=>{let mut v=reserve(&ops);v.push(moves[2].opened[0].clone());v.push(moves[3].opened[0].clone());v},
            3=>{let mut v=reserve(&ops);v.push(moves[4].opened[0].clone());v},4=>{let mut v=reserve(&ops);v.push(moves[5].opened[0].clone());v},_=>reserve(&ops)};
        let seed=46100+i as u64;let (app,opened)=build(row,&inputs,p,who[i],seed,0);
        if let Some(prev)=ops.last(){assert_eq!(prev.app.successor,app.prior);assert_eq!(prev.app.anchors[2..4],app.anchors[..2]);assert_eq!(prev.app.supply[1],app.supply[0]);}
        order.push(('o',i));ops.push(Op{name:NAMES[i],row:row.clone(),who:who[i],seed,inputs,opened:opened.clone(),app});
    }
    // After the pool is closed. The founder: what was left over at the start and what its exit paid. The trader: what
    // was left over, what buy or sell paid, what its exit paid.
    let v=vec![moves[0].opened[1].clone(),ops[5].opened[2].clone()];mv(p,&mut moves,&mut order,v);
    let v=vec![moves[1].opened[1].clone(),ops[5].opened[3].clone()];mv(p,&mut moves,&mut order,v);
    let v=vec![moves[5].opened[1].clone(),ops[3].opened[2].clone(),ops[6].opened[0].clone()];mv(p,&mut moves,&mut order,v);
    let v=vec![moves[4].opened[1].clone(),ops[4].opened[2].clone(),ops[6].opened[1].clone()];mv(p,&mut moves,&mut order,v);
    assert_eq!((moves.len(),ops.len(),order.len()),(10,7,21));
    // Each of the six notes that fund an operation is spent by that operation.
    for (k,i) in [(0usize,0usize),(1,0),(2,1),(3,1),(4,3),(5,4)]{assert!(ops[i].inputs.iter().any(|n|n.utxo_hash==moves[k].opened[0].utxo_hash),"{}: spent by {}",MOVES[k].0,NAMES[i]);}
    // Every note is created once and spent at most once; at the end only the trader's two leftover notes are unspent.
    let created:Vec<&SppProofInputUtxo>=funded.iter().chain(moves.iter().flat_map(|m|m.opened.iter())).chain(ops.iter().flat_map(|o|o.opened.iter())).collect();
    let spent:Vec<[u8;32]>=moves.iter().flat_map(|m|m.inputs.iter()).chain(ops.iter().flat_map(|o|o.inputs.iter())).map(|n|n.nullifier).collect();
    let mut seen=HashSet::new();for n in &created{assert!(seen.insert(n.utxo_hash)&&seen.insert(n.nullifier),"a note or a nullifier twice");}
    assert_eq!(spent.iter().collect::<HashSet<_>>().len(),spent.len(),"a note is spent once");assert_eq!((created.len(),spent.len()),(38,36));
    let unspent:Vec<&&SppProofInputUtxo>=created.iter().filter(|n|!spent.contains(&n.nullifier)).collect();
    assert_eq!(unspent.iter().map(|n|n.utxo_hash).collect::<Vec<_>>(),vec![moves[8].opened[0].utxo_hash,moves[9].opened[0].utxo_hash],"what is left in the shielded pool");
    for n in created.iter().filter(|n|spent.contains(&n.nullifier)){assert!(spent.iter().filter(|x|**x==n.nullifier).count()==1);}
    // Conservation, per asset, to the unit: deposits = withdrawals + the two notes the trader keeps.
    for asset in 0..2{let dep:u128=DEPOSITS.iter().filter(|d|d.1==asset).map(|d|u128::from(d.2)).sum();let out:u128=MOVES.iter().filter(|m|m.2==asset).map(|m|u128::from(m.5)).sum();
        let kept:u128=unspent.iter().filter(|n|(n.utxo.asset==Mint::SOL)==(asset==0)).map(|n|u128::from(n.utxo.amount)).sum();assert_eq!(dep,out+kept,"conservation of asset {asset}");}
    Plan{funded,moves,ops,order}
}
/// The seven plaintext elements of a checkpoint, from a transition's public statement and a pool key.
fn decrypt(public:&[u8],k:Field)->[Field;7]{
    let fe=|i:usize|{let mut b:[u8;32]=public[32*i..32*i+32].try_into().unwrap();b.reverse();from_bytes(&b).unwrap()};
    std::array::from_fn(|i|fe(27+i)-checkpoint_pad(k,fe(24),i as u64))
}
/// Accepts decrypted elements only if they reproduce what the statement proves: the successor state hash (which
/// also contains the commitment of the key that opens it) and, for an open pool, both reserve anchors. Returns the reserves, the state salt and the two reserve notes ready to spend.
fn opens(public:&[u8],m:[Field;7],p:&Parties,first_leaf:u64)->Option<([u64;4],Field,Vec<SppProofInputUtxo>)>{
    let fe=|i:usize|{let mut b:[u8;32]=public[32*i..32*i+32].try_into().unwrap();b.reverse();from_bytes(&b).unwrap()};
    let small=|v:&Field|{let b=to_bytes(v);if b[..24].iter().any(|z|*z!=0){None}else{Some(u64::from_be_bytes(b[24..].try_into().unwrap()))}};
    let x=[small(&m[0])?,small(&m[1])?,small(&m[2])?,small(&m[3])?];
    let config:[Field;7]=std::array::from_fn(|i|fe(i));
    if state_hash(config,x.map(f),fe(14),fe(16)+f(1),m[4],fe(26))!=fe(8){return None}
    if fe(14)==f(0){return if m[5]==f(0)&&m[6]==f(0)&&x[..3]==[0,0,0]&&fe(22)==f(0)&&fe(23)==f(0){Some((x,m[4],vec![]))}else{None}}
    let quote=x[1].checked_add(x[2])?;
    let notes:Vec<SppProofInputUtxo>=(0..2).map(|j|note(&p.pool_party.address,&p.pool_party.key,if j==0{base_mint()}else{Mint::SOL},if j==0{x[0]}else{quote},first_leaf+j as u64,to_bytes(&m[5+j]))).collect();
    if notes[0].utxo_hash!=to_bytes(&fe(22))||notes[1].utxo_hash!=to_bytes(&fe(23)){return None}
    Some((x,m[4],notes))
}
/// Cold start: the statement names the commitment of the key that opens it. A key that does not match is refused
/// before anything is decrypted.
fn reopen(public:&[u8],k:Field,p:&Parties,first_leaf:u64)->Option<([u64;4],Field,Vec<SppProofInputUtxo>)>{
    let mut c:[u8;32]=public[32*26..32*27].try_into().unwrap();c.reverse();
    if to_bytes(&key_commitment(k))!=c{return None}
    opens(public,decrypt(public,k),p,first_leaf)
}

// ---------- V46E1: the ledger run ----------
use std::fmt::Write as _;
use mollusk_svm::{Mollusk,program::{loader_keys::{LOADER_V2,LOADER_V3},create_program_account_loader_v2,create_program_account_loader_v3,keyed_account_for_system_program}};
use solana_account::Account;
use solana_instruction::{Instruction,AccountMeta};
use solana_pubkey::Pubkey;
use spr_client::{MerkleContext,MerkleProof,NonInclusionProof,ProverClient,ProverExt,SpendProof,ProofAuthority,TransferInput,ClientError,STATE_TREE_HEIGHT,NULLIFIER_TREE_HEIGHT};
use spr_merkle_tree::indexed::IndexedMerkleTree;
use num_bigint::BigUint;
use spr_hasher::Poseidon;
use spr_interface::{SHIELDED_POOL_PROGRAM_ID,pda,instruction::{tag,instruction_data::transact::{CircuitId,TransactIxData,TransactProof}},state::{default_tree_fees,discriminator::TREE_ACCOUNT_DISCRIMINATOR,nullifier_tree_params,tree_account_size,STATE_ROOT_HISTORY_CAPACITY,STATE_HEIGHT}};
use spr_instruction::instruction::{AssetDeposit,Deposit,DepositAsset,DepositSplAccounts,Transact,TransactInterfaceTransferAccounts};
use spr_interface::{shape::Shape,instruction::instruction_data::transact::InterfaceTransfer};
use spr_merkle_tree::MerkleTree;
use spr_tree::TreeAccount;
const POS_SEED:&[u8]=b"ghost-v46d-position";
const ST_SEED:&[u8]=b"ghost-v46d-stage";
/// Offsets in the 640-byte pool account of revision 3: the stored key commitment and the slot of the last operation.
const P_KEY:usize=344;
const P_SLOT:usize=632;
/// Per sealed operation: actor, inputs, outputs, owner signers.
const PLAN:[(usize,usize,usize,usize);7]=[(0,2,2,1),(1,4,2,2),(1,2,4,1),(1,3,3,2),(1,3,3,2),(0,2,4,1),(1,2,2,1)];
const CHUNK:usize=640;
const NOW:i64=1_800_000_000;
type Accounts=Vec<(Pubkey,Account)>;
fn acct(owner:Pubkey,data:Vec<u8>,lamports:u64)->Account{Account{owner,data,lamports,executable:false,rent_epoch:0}}
fn get<'a>(a:&'a Accounts,k:&Pubkey)->&'a Account{&a.iter().find(|(p,_)|p==k).unwrap().1}
fn peek(a:&Accounts,k:&Pubkey)->Account{a.iter().find(|(p,_)|p==k).map(|(_,v)|v.clone()).unwrap_or_default()}
fn token(a:&Account)->u64{assert_eq!(a.data.len(),165);u64::from_le_bytes(a.data[64..72].try_into().unwrap())}
fn total(a:&Accounts)->u128{a.iter().map(|(_,v)|v.lamports as u128).sum()}
fn key(a:&Address)->Pubkey{Pubkey::new_from_array(a.to_bytes())}
fn with(a:&Accounts,ix:&Instruction)->Accounts{let mut b=a.clone();for m in &ix.accounts{if !b.iter().any(|(k,_)|*k==m.pubkey){b.push((m.pubkey,Account::default()));}}b}
fn run(m:&Mollusk,ix:&Instruction,a:&Accounts,label:&str)->Accounts{
    let a=with(a,ix);let r=m.process_instruction(ix,&a);
    assert!(r.raw_result.is_ok()&&format!("{:?}",r.program_result)=="Success","{label}: {:?} / {:?}",r.raw_result,r.program_result);
    let b:Accounts=a.iter().map(|(k,v)|(*k,r.get_account(k).unwrap_or(v).clone())).collect();
    assert_eq!(total(&a),total(&b),"{label}: lamports are conserved");b
}
fn at(m:&mut Mollusk,slot:u64){m.warp_to_slot(slot);m.sysvars.clock.unix_timestamp=NOW;}
fn save_ix(root:&Path,name:&str,ix:&Instruction){
    let mut b=Vec::new();for x in &ix.accounts{b.extend_from_slice(x.pubkey.as_ref());b.push(u8::from(x.is_signer));b.push(u8::from(x.is_writable));}
    fs::write(root.join(format!("{name}.metas")),b).unwrap();fs::write(root.join(format!("{name}.data")),&ix.data).unwrap();fs::write(root.join(format!("{name}.program")),ix.program_id.as_ref()).unwrap();
}
#[derive(Debug,PartialEq,Eq)]
struct TreeView{leaves:u64,root_index:u64,root:[u8;32],history:Vec<[u8;32]>,nullifier_root:[u8;32],queue_next:u64}
fn tree_view(bytes:&[u8],tree:Pubkey)->TreeView{
    assert_eq!(bytes.len(),tree_account_size(),"tree account length");
    let mut b=bytes.to_vec();let mut t=TreeAccount::from_bytes(&mut b,tree.to_bytes()).unwrap();
    let (n,h,r)={let u=t.utxo_tree();(u.next_index(),u.current_root_index(),u.root())};
    let history=(0..=h).map(|i|t.get_utxo_tree_root(i).unwrap()).collect();let nullifier_root=t.get_nullifier_tree_root(0).unwrap();let queue_next=t.nullifier_tree().queue_next_index;
    TreeView{leaves:u64::try_from(n).unwrap(),root_index:u64::try_from(h).unwrap(),root:r,history,nullifier_root,queue_next}
}
fn diff_ranges(a:&[u8],b:&[u8])->Vec<(usize,usize)>{
    assert_eq!(a.len(),b.len());let mut out:Vec<(usize,usize)>=Vec::new();
    for i in 0..a.len(){if a[i]!=b[i]{match out.last_mut(){Some(last) if last.1+1==i=>last.1=i,_=>out.push((i,i))}}}
    out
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

/// The third wallet: it only deposits lamports, at moments of its own. Nobody in the pool knows its notes.
const STRANGER:[u64;5]=[1_000_003,2_000_005,3_000_007,4_000_009,5_000_011];
/// The witnesses of the unused input slots. Compact padding publishes no nullifier, but the proof still shows that
/// the nullifier it derives is in nobody's record.
fn padding(x:&SppProofInputs,nf:&IndexedMerkleTree<Poseidon,usize>,nf_root:[u8;32])->Vec<NonInclusionProof>{
    let context=MerkleContext{tree_type:0,tree:Address::new_from_array(pda::tree(0).to_bytes())};
    x.input_utxos.iter().filter(|u|!u.requires_inclusion()).map(|u|{assert!(u.is_dummy()&&u.is_compact());let w=nf.get_non_inclusion_proof(&BigUint::from_bytes_be(&u.nullifier)).unwrap();
        NonInclusionProof{leaf:u.nullifier,merkle_context:context.clone(),path:w.merkle_proof.to_vec(),low_element:w.leaf_lower_range_value,low_element_index:w.leaf_index as u64,high_element:w.leaf_higher_range_value,high_element_index:0,root:nf_root,root_seq:0,root_index:0}}).collect()
}
/// The leaves of one read of the recovery tool: of the tree alone (tree.txt) or together with a state (recovered.txt).
fn leaves_in(dir:&Path)->Vec<[u8;32]>{if dir.join("tree.txt").exists(){tree_leaves(&dir.join("tree.txt"))}else{recovered(&dir.join("recovered.txt")).leaves}}
/// Statement fields that do not depend on which notes move: configuration, prior and successor state hash, owner,
/// position, share supply, operation and version (0..=16), and both key commitments (25, 26).
fn same_state(public:&[u8],sealed:&[u8],name:&str){assert_eq!((public.len(),sealed.len()),(1088,1088));
    for k in (0..=16).chain(25..=26){assert_eq!(public[32*k..32*k+32],sealed[32*k..32*k+32],"{name}: field {k} of the statement against the one V46D2 sealed");}}
/// One request of the driver, `key value` per line.
fn request(path:&Path)->std::collections::HashMap<String,String>{fs::read_to_string(path).unwrap_or_else(|_|panic!("no request at {}",path.display())).lines().map(|l|{let (k,v)=l.split_once(' ').expect("key value");(k.to_string(),v.to_string())}).collect()}
/// The tree before any pool exists, as the recovery tool wrote it: recovery/<label>/tree.txt.
fn tree_leaves(path:&Path)->Vec<[u8;32]>{
    let text=fs::read_to_string(path).unwrap_or_else(|_|panic!("the recovery tool wrote no {}",path.display()));
    let line=text.lines().find_map(|l|l.strip_prefix("leaf_hashes ")).expect("leaf_hashes");line.split(',').map(unhex).collect()
}
/// What the recovery tool wrote for one state: recovery/<i>-<name>/recovered.txt, one item per line, field elements
/// and hashes as 32 big-endian bytes in hex.
#[derive(Default)]
struct Recovered{version:u64,supply:u64,count:u64,root:[u8;32],pool_key:[u8;32],salt:[u8;32],reserves:[u64;4],notes:Vec<(u64,u64,[u8;32],[u8;32],[u8;32])>,paths:Vec<Vec<[u8;32]>>,leaves:Vec<[u8;32]>}
fn unhex(s:&str)->[u8;32]{assert_eq!(s.len(),64,"a 32-byte hex value");let b:Vec<u8>=(0..32).map(|i|u8::from_str_radix(&s[2*i..2*i+2],16).unwrap()).collect();b.try_into().unwrap()}
fn recovered(path:&Path)->Recovered{
    let text=fs::read_to_string(path).unwrap_or_else(|_|panic!("the recovery tool wrote no {}",path.display()));let mut r=Recovered::default();
    for line in text.lines(){let w:Vec<&str>=line.split(' ').collect();match w[0]{
        "version"=>r.version=w[1].parse().unwrap(),"supply"=>r.supply=w[1].parse().unwrap(),"leaves"=>r.count=w[1].parse().unwrap(),
        "root"=>r.root=unhex(w[1]),"pool_key"=>r.pool_key=unhex(w[1]),"salt"=>r.salt=unhex(w[1]),
        "reserves"=>{assert_eq!(w.len(),5);r.reserves=std::array::from_fn(|i|w[1+i].parse().unwrap())},
        "note"=>{assert_eq!((w.len(),w[1].parse::<usize>().unwrap()),(7,r.notes.len()));r.notes.push((w[2].parse().unwrap(),w[3].parse().unwrap(),unhex(w[4]),unhex(w[5]),unhex(w[6])))},
        "path"=>{assert_eq!((w.len(),w[1].parse::<usize>().unwrap()),(3,r.paths.len()));r.paths.push(w[2].split(',').map(unhex).collect())},
        "leaf_hashes"=>{assert_eq!(w.len(),2);r.leaves=w[1].split(',').map(unhex).collect()},
        other=>panic!("unknown line in the recovery output: {other}")}}
    assert_eq!(r.count as usize,r.leaves.len(),"leaf count and leaf list of the recovery output");r
}

#[test]
fn private_funding(){
    let phase=std::env::var("GHOST_V46E1_PHASE").unwrap();println!("V46E1 phase {phase}");
    let c=PathBuf::from(std::env::var("GHOST_V46E1_OUT").unwrap());let fx=c.join("fixtures");let d3=c.join("mollusk-v46d3");
    let p=Parties::new();let app=Pubkey::new_from_array(APP);let spp=Pubkey::new_from_array(SHIELDED_POOL_PROGRAM_ID);let sys=Pubkey::default();let tree=pda::tree(0);let sol=pda::sol_interface();let mint=Pubkey::new_from_array(BASE);
    let token_pid=pda::spl_token_program_id();let vault=pda::spl_interface(&mint);let auth=pda::shielded_pool_cpi_authority();
    let actors=[key(&p.actor_address(0)),key(&p.actor_address(1))];let atas=actors.map(|o|pda::associated_token_address(&o,&mint));let pool=key(&p.pool);
    let positions=actors.map(|o|Pubkey::find_program_address(&[POS_SEED,pool.as_ref(),o.as_ref()],&app).0);
    // The plan is rebuilt here from the fixed labels. Its states are the states V46D2 sealed: every statement has the
    // sealed configuration, prior and successor state hash, owner, position, share supply, operation, version and key
    // commitments, and with the sealed window also the sealed intent. The notes are other notes, because the wallets
    // fund themselves: so the anchors, the nonce and the checkpoint ciphertext are new, and nothing V46D2 proved is sent.
    let pl=plan(&p);let (funded,ops,moves)=(&pl.funded,&pl.ops,&pl.moves);
    for i in 0..7{let sealed=fs::read(fx.join(format!("{}.public.le",NAMES[i]))).unwrap();let mine=statement(&ops[i].app);
        same_state(&mine,&sealed,NAMES[i]);assert_eq!(mine[32*17..32*20],sealed[32*17..32*20],"{}: sealed window and intent",NAMES[i]);
        assert_ne!(mine[32*24..32*25],sealed[32*24..32*25],"{}: another shielded pool transaction than the sealed one",NAMES[i]);assert_ne!(mine[32*27..],sealed[32*27..],"{}: another ciphertext",NAMES[i]);}
    if phase=="move"{
        // One transaction of a wallet's own, proven now: its notes, wherever the ledger put them, against the root the
        // recovery tool read. No pool key and no pool state is involved, and only the wallet signs.
        let q=request(&PathBuf::from(std::env::var("GHOST_V46E1_REQUEST").unwrap()));let need=|k:&str|q.get(k).unwrap_or_else(||panic!("the request lacks {k}")).clone();
        let name=need("name");let k:usize=need("move").parse().unwrap();let tdir=c.join(need("tree"));let live=c.join("live");fs::create_dir_all(&live).unwrap();
        assert!(k<10&&name==MOVES[k].0,"request");let mv=&moves[k];let (_,who,_,(n_in,n_out),outs,withdraw)=MOVES[k];
        let view=tree_view(&fs::read(tdir.join("tree-account.bin")).unwrap(),tree);let leaves=leaves_in(&tdir);
        let mut st=MerkleTree::<Poseidon>::new(STATE_TREE_HEIGHT,0);for l in &leaves{st.append(l).unwrap();}
        assert_eq!((view.leaves as usize,view.root),(leaves.len(),st.root()),"the SDK tree over the tool's leaves is the tree account the tool read");
        let nf=IndexedMerkleTree::<Poseidon,usize>::new_with_next_value(NULLIFIER_TREE_HEIGHT,0,BigUint::parse_bytes(BN254_MODULUS_DEC.as_bytes(),10).unwrap()-1u32).unwrap();
        assert_eq!(nf.root(),view.nullifier_root,"nobody has processed the nullifier queue of this ledger");
        let find=|h:&[u8;32]|->u64{let at:Vec<usize>=leaves.iter().enumerate().filter(|(_,l)|*l==h).map(|(j,_)|j).collect();assert_eq!(at.len(),1,"a note to spend is exactly one leaf of the tree");at[0] as u64};
        let mut inputs=mv.inputs.clone();for n in inputs.iter_mut(){n.leaf_index=find(&n.utxo_hash);}
        let (proof_inputs,opened,groups)=own(&p,k,&inputs);for (a,b) in opened.iter().zip(&mv.opened){assert_eq!((a.utxo_hash,a.nullifier),(b.utxo_hash,b.nullifier));}
        let pads=padding(&proof_inputs,&nf,view.nullifier_root);assert_eq!(pads.len(),n_in-inputs.len());let actor=p.party(who);
        let prover=ProverClient::local();prover.check_proving_keys().expect("pinned local prover keys");
        let proven:TransactIxData=prover.prove_transact(proof_inputs,&witnesses(&inputs,&st,view.root_index,&nf,view.nullifier_root),&pads,&actor.key).expect("a default-ring proof of the wallet's own transaction");
        assert_ne!(proven.proof,TransactProof::zeroed());assert_eq!(proven.expiry_unix_ts,EXPIRY);
        assert!(matches!(proven.circuit,CircuitId::ConfidentialSigner(a,b,3) if (usize::from(a),usize::from(b))==(n_in,n_out)),"{name}: unexpected proof rail {:?}",proven.circuit);
        assert_eq!((proven.inputs.len(),proven.outputs.len(),proven.tree_contexts.len(),proven.interface_transfers.len()),(inputs.len(),outs.len(),1,usize::from(withdraw>0)));assert!(proven.messages.is_empty()&&proven.data_hash.is_none()&&proven.ring_data_hash.is_none());
        assert_eq!((u64::from(proven.tree_contexts[0].utxo_tree_root_index),proven.tree_contexts[0].nullifier_tree_root_index),(view.root_index,0),"{name}: the proof names the root the tool read");
        for (j,n) in inputs.iter().enumerate(){assert_eq!(proven.inputs[j].nullifier_hash,n.nullifier);}
        for (j,n) in opened.iter().enumerate(){assert_eq!(proven.outputs[j].utxo_hash,n.utxo_hash);}
        let bytes=proven.serialize().unwrap();fs::write(live.join(format!("{name}.spp.bin")),&bytes).unwrap();
        // The instruction the wallet signs: the shielded pool itself, no other program.
        let ix=Transact{payer:actors[who],input_trees:vec![tree],output_tree:tree,owner_signers:vec![actors[who]],interface_transfer_accounts:groups,data:proven}.instruction();
        assert_eq!(ix.program_id,spp);assert_eq!(&ix.data[1..],&bytes[..]);assert_eq!(ix.accounts.iter().filter(|x|x.is_signer).map(|x|x.pubkey).collect::<HashSet<_>>(),HashSet::from([actors[who]]));
        save_ix(&live,&name,&ix);
        let mut tsv=String::new();for n in &inputs{writeln!(tsv,"{} {} {}",n.leaf_index,hex(&n.utxo_hash),hex(&n.nullifier)).unwrap();}fs::write(live.join(format!("{name}.inputs.tsv")),tsv).unwrap();
        let mut tsv=String::new();for n in &opened{writeln!(tsv,"{} {}",hex(&n.utxo_hash),hex(&n.nullifier)).unwrap();}fs::write(live.join(format!("{name}.outputs.tsv")),tsv).unwrap();
        println!("GHOST V46E1 WALLET PROOF MADE {name} move={k} leaves={} root_index={} input_leaves={} shape={n_in}x{n_out} real_inputs={} real_outputs={} withdrawal={withdraw} spp_bytes={}",leaves.len(),view.root_index,inputs.iter().map(|n|n.leaf_index.to_string()).collect::<Vec<_>>().join(","),inputs.len(),outs.len(),bytes.len());
        return;
    }
    if phase=="live"{
        // One proof pair, made now. The pool's side of the witness is what the recovery tool rebuilt from the ledger. The
        // tree and its root index come from the read the request names as `tree`: the same read, or a later one of
        // the tree alone if the actor has funded itself in between. The window is the one the driver just chose.
        let q=request(&PathBuf::from(std::env::var("GHOST_V46E1_REQUEST").unwrap()));let need=|k:&str|q.get(k).unwrap_or_else(||panic!("the request lacks {k}")).clone();
        let name=need("name");let i:usize=need("operation").parse().unwrap();let start:u64=need("window_start").parse().unwrap();let end:u64=need("window_end").parse().unwrap();let dir=c.join(need("recovery"));let tdir=c.join(need("tree"));let live=c.join("live");fs::create_dir_all(&live).unwrap();
        assert!(i<8&&!name.is_empty()&&name.chars().all(|x|x.is_ascii_lowercase()||x.is_ascii_digit()||x=='_'),"request");assert!(start<=end&&end-start<=32,"a window is at most 33 slots");
        // The tree as the tool read it: the leaves it collected, and the account that names the root and its index.
        let view=tree_view(&fs::read(tdir.join("tree-account.bin")).unwrap(),tree);
        let rec=if i==0{None}else{Some(recovered(&dir.join("recovered.txt")))};
        let leaves:Vec<[u8;32]>=leaves_in(&tdir);
        if let Some(r)=&rec{assert!(leaves.len()>=r.leaves.len()&&leaves[..r.leaves.len()]==r.leaves[..],"the tree has only grown since the state was recovered");}
        let mut st=MerkleTree::<Poseidon>::new(STATE_TREE_HEIGHT,0);for l in &leaves{st.append(l).unwrap();}
        assert_eq!((view.leaves as usize,view.root),(leaves.len(),st.root()),"the SDK tree over the tool's leaves is the tree account the tool read");
        let nf=IndexedMerkleTree::<Poseidon,usize>::new_with_next_value(NULLIFIER_TREE_HEIGHT,0,BigUint::parse_bytes(BN254_MODULUS_DEC.as_bytes(),10).unwrap()-1u32).unwrap();
        assert_eq!(nf.root(),view.nullifier_root,"nobody has processed the nullifier queue of this ledger");
        let find=|h:&[u8;32]|->u64{let at:Vec<usize>=leaves.iter().enumerate().filter(|(_,l)|*l==h).map(|(k,_)|k).collect();assert_eq!(at.len(),1,"a note to spend is exactly one leaf of the tree");at[0] as u64};
        // The actor's request: operation i of the lifecycle; or (7) the trader's exit, asked for at version 5.
        let like=&ops[if i<7{i}else{6}];let who=like.who;let seed=if i<7{like.seed}else{46190};
        let (mut row,mut inputs)=match &rec{
            None=>(like.row.clone(),like.inputs.clone()),
            Some(r)=>{
                assert_eq!(r.notes.len(),2,"an open pool has two reserve notes");
                // The state before this operation, as recovered: reserves, share supply, version. From it and the
                // actor's request the V45 FIX1 formulas give the movement. (The salts of this test are labels.)
                let prev=Row{old:[0;4],new:r.reserves,position:[0;2],supply:[0,r.supply],request:[0,r.version-1,0,0],amount:0,limits:[0;2],delta:[0;3],aux:[0;3],flags:[0;4],salt:[0,4601+r.version,4602+r.version]};
                let q=&like.row;let row=match q.request[0]{0=>contribute(&prev,q.amount),1=>redeem(&prev,q.position[0],q.amount),2=>trade(&prev,true,q.amount,q.position[0]),3=>trade(&prev,false,q.amount,q.position[0]),_=>unreachable!()};
                // The reserve notes as the SDK needs them, from the recovered amounts, blindings and leaf positions.
                let mut inputs:Vec<SppProofInputUtxo>=(0..2).map(|j|{let (leaf,amount,blinding,commitment,nullifier)=r.notes[j];
                    let n=note(&p.pool_party.address,&p.pool_party.key,if j==0{base_mint()}else{Mint::SOL},amount,leaf,blinding);
                    assert_eq!((n.utxo_hash,n.nullifier),(commitment,nullifier),"the SDK derives the recovered reserve note {j}");assert_eq!(leaves[leaf as usize],commitment,"reserve note {j} is the leaf at its index");n}).collect();
                if i<7{inputs.extend(like.inputs[2..].iter().cloned());}
                (row,inputs)
            }
        };
        // The actor's own notes -- made by its own transaction a moment ago -- where the ledger put them.
        for n in inputs.iter_mut().skip(if i==0{0}else{2}){n.leaf_index=find(&n.utxo_hash);}
        row.request[2]=start;row.request[3]=end;
        if i<7{let o=&like.row;assert_eq!((row.old,row.new,row.position,row.supply,row.amount,row.limits,row.delta,row.aux,row.flags,row.salt,row.request[0],row.request[1]),(o.old,o.new,o.position,o.supply,o.amount,o.limits,o.delta,o.aux,o.flags,o.salt,o.request[0],o.request[1]),"{name}: the movement computed from the recovered state is the oracle's");}
        let (mut x,opened)=build(&row,&inputs,&p,who,seed,0);
        if let Some(r)=&rec{
            // Secrets of the pool's side: the recovered ones. The checkpoint is encrypted again under the next key.
            let k=from_bytes(&r.pool_key).unwrap();let kn=next_pool_key(k);x.salt[0]=from_bytes(&r.salt).unwrap();x.pool_key=[k,kn];x.key=[key_commitment(k),key_commitment(kn)];rehash(&mut x);
            assert_eq!((x.old,x.supply[0],x.request[1]),(r.reserves.map(f),f(r.supply),f(r.version)),"{name}: prior reserves, supply and version are the recovered ones");
        }
        relation(&x);
        let public=statement(&x);
        if i<7{
            // The states are the ones V46D2 sealed for this operation: configuration, prior and successor state hash, owner,
            // position, supply, operation, version, key commitments. Window, intent, anchors and ciphertext are this run's.
            same_state(&public,&fs::read(fx.join(format!("{}.public.le",NAMES[i]))).unwrap(),&name);
            for (a,b) in opened.iter().zip(&like.opened){assert_eq!((a.utxo_hash,a.nullifier),(b.utxo_hash,b.nullifier),"{name}: the notes this operation creates are the plan's");}
        }
        assert_eq!((&public[32*17..32*17+8],&public[32*18..32*18+8]),(&start.to_le_bytes()[..],&end.to_le_bytes()[..]),"{name}: the window of the statement");
        write_fixture(&live,&name,&x);
        // The shielded pool transaction and its proof: Merkle paths from the SDK tree over the tool's leaves.
        let (proof_inputs,opened_again,hash,_)=transaction(&row,&inputs,&p,who,seed,0);assert_eq!(hash,to_bytes(&x.anchors[4]),"{name}: private transaction hash");
        for (a,b) in opened.iter().zip(&opened_again){assert_eq!(a.utxo_hash,b.utxo_hash);}
        let (n_in,n_out)=shape_of(&row);let shape=canonical_shape(n_in,n_out).unwrap();let actor=p.party(who);let authority=Keys{pool:&p.pool_party.key,actor:&actor.key};
        let prover=ProverClient::local();prover.check_proving_keys().expect("pinned local prover keys");
        let proven:TransactIxData=prover.prove_transact(proof_inputs,&witnesses(&inputs,&st,view.root_index,&nf,view.nullifier_root),&[],&authority).expect("a default-ring proof made from recovered data");
        assert_eq!(proven.private_tx_hash,hash);assert_ne!(proven.proof,TransactProof::zeroed());assert_eq!(proven.expiry_unix_ts,EXPIRY);
        assert!(matches!(proven.circuit,CircuitId::ConfidentialSigner(a,b,3) if usize::from(a)==shape.n_inputs()&&usize::from(b)==shape.n_outputs()),"{name}: unexpected proof rail {:?}",proven.circuit);
        assert_eq!((proven.inputs.len(),proven.outputs.len(),proven.tree_contexts.len()),(n_in,n_out,1));assert!(proven.interface_transfers.is_empty()&&proven.messages.is_empty()&&proven.data_hash.is_none()&&proven.ring_data_hash.is_none());
        assert_eq!((u64::from(proven.tree_contexts[0].utxo_tree_root_index),proven.tree_contexts[0].nullifier_tree_root_index),(view.root_index,0),"{name}: the proof names the root the tool read");
        for (j,n) in inputs.iter().enumerate(){assert_eq!(proven.inputs[j].nullifier_hash,n.nullifier);}
        for (j,n) in opened.iter().enumerate(){assert_eq!(proven.outputs[j].utxo_hash,n.utxo_hash);}
        let bytes=proven.serialize().unwrap();fs::write(live.join(format!("{name}.spp.bin")),&bytes).unwrap();
        let mut tsv=String::new();for n in &inputs{writeln!(tsv,"{} {} {}",n.leaf_index,hex(&n.utxo_hash),hex(&n.nullifier)).unwrap();}fs::write(live.join(format!("{name}.inputs.tsv")),tsv).unwrap();
        let mut tsv=String::new();for n in &opened{writeln!(tsv,"{} {}",hex(&n.utxo_hash),hex(&n.nullifier)).unwrap();}fs::write(live.join(format!("{name}.outputs.tsv")),tsv).unwrap();
        println!("GHOST V46E1 LIVE PROOF MADE {name} operation={i} prior_version={} window={start}..{end} leaves={} root_index={} input_leaves={} shape={}x{} spp_bytes={}",row.request[1],leaves.len(),view.root_index,inputs.iter().map(|n|n.leaf_index.to_string()).collect::<Vec<_>>().join(","),shape.n_inputs(),shape.n_outputs(),bytes.len());
        return;
    }
    if phase!="prepare"{
        // Authenticate tree bytes fetched from the signed ledger against the Mollusk references.
        let ledger=c.join("ledger-state");
        let check=|file:&str,reference:PathBuf,label:&str|{
            let l=fs::read(ledger.join(file)).unwrap();let r=fs::read(reference).unwrap();let (lv,rv)=(tree_view(&l,tree),tree_view(&r,tree));
            assert_eq!(lv,rv,"{label}: ledger and Mollusk tree views");let d=diff_ranges(&r,&l);
            println!("GHOST V46E1 LEDGER TREE AUTHENTICATED {label} leaves={} root_index={} queue_next={} root={} differing_bytes={} ranges={:?}",lv.leaves,lv.root_index,lv.queue_next,hex(&lv.root),d.iter().map(|x|x.1-x.0+1).sum::<usize>(),d.iter().take(6).collect::<Vec<_>>());lv
        };
        if phase=="funded"{let v=check("tree.funded.bin",c.join("reference/funded.tree.bin"),"funded");assert_eq!((v.leaves,v.root_index),(4,4),"each deposit must land in its own slot; rerun on a fresh ledger");return;}
        assert_eq!(phase,"final");
        // The ledger's tree after each operation, as the driver saved it. It holds the third wallet's leaves too, so
        // there is no Mollusk reference for it: it is authenticated below, leaf by leaf.
        let views:Vec<TreeView>=NAMES.iter().enumerate().map(|(i,name)|tree_view(&fs::read(ledger.join(format!("tree.{i}-{name}.bin"))).unwrap(),tree)).collect();
        let stranger_keys=ShieldedKeypair::from_keypair(&Keypair::new_from_array([133;32])).unwrap();let third=Party{address:stranger_keys.shielded_address().unwrap(),key:NullifierKey::from_secret(*stranger_keys.nullifier_key.secret())};
        let live=c.join("live");let mut foreign_total=0usize;
        // Which proof settled each operation: live/executed.tsv, written by the driver (operation, name of the proof).
        let settled:Vec<String>=fs::read_to_string(live.join("executed.tsv")).unwrap().lines().enumerate().map(|(i,l)|{let (a,b)=l.split_once(' ').expect("operation name");assert_eq!(a,i.to_string());b.to_string()}).collect();assert_eq!(settled.len(),7);
        for (i,name) in settled.iter().enumerate(){let q=request(&live.join(format!("{name}.request")));assert_eq!(q["operation"],i.to_string(),"{name}: the proof that settled operation {i} was asked for that operation");}
        // ---------- the recovery tool's output, checked with the SDK ----------
        // The tool had a pool key and the ledger, nothing else. Everything below is recomputed here from the plan and
        // the SDK's own tree and note code, and compared with what the tool wrote.
        for (i,name) in NAMES.iter().enumerate(){
            let rec=recovered(&c.join(format!("recovery/{i}-{name}/recovered.txt")));let o=&ops[i];
            // The tree: the plan's leaves in order and, between them, the third wallet's deposits: each is the note
            // the SDK derives for that wallet, that amount and the leaf it landed on. Then the ledger's root.
            let planned:Vec<[u8;32]>=pl.leaves_through(('o',i));let mut foreign=0usize;let mut at=0usize;
            for (k,l) in rec.leaves.iter().enumerate(){
                if at<planned.len()&&*l==planned[at]{at+=1;continue}
                assert!(foreign<STRANGER.len(),"{name}: leaf {k} is not the plan's next leaf and the third wallet has no deposit left");
                let n=note(&third.address,&third.key,Mint::SOL,STRANGER[foreign],k as u64,spr_interface::instruction::deposit_blinding(&tree.to_bytes(),k as u64).unwrap());
                assert_eq!(*l,n.utxo_hash,"{name}: leaf {k} is neither the plan's next leaf nor deposit {foreign} of the third wallet");foreign+=1;}
            assert_eq!(at,planned.len(),"{name}: every planned leaf is on the ledger, in order");assert_eq!(views[i].root_index,(pl.order.iter().position(|s|*s==('o',i)).unwrap()+1+foreign) as u64,"{name}: one root per deposit, per wallet transaction that makes a note, and per operation");foreign_total=foreign;
            let mut st=MerkleTree::<Poseidon>::new(STATE_TREE_HEIGHT,0);for l in &rec.leaves{st.append(l).unwrap();}
            assert_eq!((views[i].leaves as usize,views[i].root),(rec.leaves.len(),st.root()),"{name}: the SDK tree over the recovered leaves is the ledger's tree");assert_eq!(rec.root,st.root(),"{name}: recovered root");
            // The pool account on the ledger: configuration, version, share supply, state hash and key commitment are what
            // Mollusk wrote in V46D3 for the sealed proofs; the reserve notes it names are this run's.
            let account=fs::read(ledger.join(format!("pool.{i}-{name}.bin"))).unwrap();let reference=fs::read(d3.join(format!("{i}-{name}.pool.bin"))).unwrap();
            assert_eq!((account.len(),&account[..280],&account[P_KEY..P_KEY+32]),(640,&reference[..280],&reference[P_KEY..P_KEY+32]),"{name}: ledger pool account against V46D3");if i<6{assert_ne!(&account[280..P_KEY],&reference[280..P_KEY],"{name}: other reserve notes than the sealed ones");}
            let k=from_bytes(&rec.pool_key).unwrap();assert_eq!(le(key_commitment(k)).as_slice(),&account[P_KEY..P_KEY+32],"{name}: recovered key against the stored commitment");
            assert_eq!(k,pool_key(i as u64+1),"{name}: recovered pool key");assert_eq!(k,o.app.pool_key[1]);
            // The state: version, supply, reserves and salt are the successor state of the sealed witness.
            assert_eq!((rec.version,f(rec.supply)),(i as u64+1,o.app.supply[1]),"{name}: recovered version and supply");
            assert_eq!(rec.reserves.map(f),o.app.new,"{name}: recovered reserves");assert_eq!(rec.reserves[..],ORACLE[i][..4],"{name}: oracle reserves");
            let salt=from_bytes(&rec.salt).unwrap();assert_eq!(salt,o.app.salt[1],"{name}: recovered state salt");
            // The SDK's own reopening of the statement that settled gives the same reserves, salt and notes.
            let public=fs::read(live.join(format!("{}.public.le",settled[i]))).unwrap();same_state(&public,&fs::read(fx.join(format!("{name}.public.le"))).unwrap(),name);
            let (x,s,notes)=reopen(&public,k,&p,rec.notes.first().map_or(0,|n|n.0)).unwrap_or_else(||panic!("{name}: the SDK could not reopen the checkpoint with the recovered key"));
            assert_eq!((x,s,notes.len()),(rec.reserves,salt,rec.notes.len()),"{name}: SDK reopening");
            if i==6{assert!(rec.notes.is_empty()&&rec.paths.is_empty()&&rec.reserves[..3]==[0,0,0],"{name}: a closed pool has no reserve notes");
                println!("GHOST V46E1 RECOVERY VERIFIED WITH THE SDK {name} version=7 leaves={} foreign_leaves={foreign} reserve_notes=0 pool=closed",rec.leaves.len());continue;}
            // The two reserve notes, where they are in the tree, and the Merkle path of each.
            let next=&ops[i+1];assert_eq!((rec.notes.len(),rec.paths.len()),(2,2));
            for j in 0..2{
                let n=&next.inputs[j];let (leaf,amount,blinding,commitment,nullifier)=rec.notes[j];
                assert_eq!((amount,blinding,commitment,nullifier),(n.utxo.amount,n.utxo.blinding,n.utxo_hash,n.nullifier),"{name}: reserve note {j} is the one the next operation spends");
                assert_eq!((notes[j].utxo_hash,notes[j].nullifier,notes[j].leaf_index),(commitment,nullifier,leaf),"{name}: reserve note {j} as the SDK derives it");
                assert_eq!(rec.leaves[leaf as usize],commitment,"{name}: reserve note {j} is the leaf at its index");
                assert_eq!(rec.paths[j].len(),STATE_TREE_HEIGHT);assert_eq!(rec.paths[j],st.get_proof_of_leaf(leaf as usize,true).unwrap().to_vec(),"{name}: Merkle path of reserve note {j}");
            }
            // Everything the next witness of the plan takes from the pool's side is what was recovered. Its other private
            // inputs are the actor's own: its notes, its request, fresh salts and seeds.
            assert_eq!(next.app.old,rec.reserves.map(f),"{name}: prior reserves of the next witness");assert_eq!(next.app.salt[0],salt,"{name}: prior salt of the next witness");
            assert_eq!((next.app.pool_key[0],next.app.pool_key[1]),(k,next_pool_key(k)),"{name}: pool keys of the next witness");
            assert_eq!((next.app.supply[0],next.app.request[1]),(f(rec.supply),f(rec.version)),"{name}: supply and version of the next witness");
            // The transact data that settled next was made during the run: it spends those two nullifiers, and the
            // root it names is the one this tree had when the tool read it -- whatever was appended afterwards.
            let t=TransactIxData::deserialize(&fs::read(live.join(format!("{}.spp.bin",settled[i+1]))).unwrap()).unwrap();
            assert_eq!(request(&live.join(format!("{}.request",settled[i+1])))["recovery"],format!("recovery/{i}-{name}"),"{name}: the next proof was made from this recovery");
            assert_eq!([t.inputs[0].nullifier_hash,t.inputs[1].nullifier_hash],[rec.notes[0].4,rec.notes[1].4],"{name}: nullifiers of the next live transact data");
            let nq=request(&live.join(format!("{}.request",settled[i+1])));let ndir=c.join(&nq["tree"]);let nview=tree_view(&fs::read(ndir.join("tree-account.bin")).unwrap(),tree);let nleaves=leaves_in(&ndir);
            assert!(nleaves.len()>=rec.leaves.len()&&nleaves[..rec.leaves.len()]==rec.leaves[..]&&nview.root_index>=views[i].root_index,"{name}: the tree the next proof was made from is this one, grown");
            assert_eq!(u64::from(t.tree_contexts[0].utxo_tree_root_index),nview.root_index,"{name}: root index of the next live proof");
            println!("GHOST V46E1 RECOVERY VERIFIED WITH THE SDK {name} version={} leaves={} foreign_leaves={foreign} reserve_leaves={},{} paths=2x{} next_live_proof_spends_them=true root_index={}",rec.version,rec.leaves.len(),rec.notes[0].0,rec.notes[1].0,STATE_TREE_HEIGHT,views[i].root_index);
        }
        println!("GHOST V46E1 RECOVERY OUTPUT MATCHED THE SDK states=7 reserve_notes=12 merkle_paths=12 foreign_leaves={foreign_total}");
        // ---------- the wallets' own transactions, checked with the SDK ----------
        // Each was proven during the run from one read of the tool. It spends the notes the plan names -- nothing
        // else -- creates the notes the plan names, and takes out the amount the plan names. The root it names is the
        // one that read had, and its inputs are the leaves of that read.
        let mut out_sum=[0u64;2];
        for (k,mv) in moves.iter().enumerate(){
            let name=mv.name;let (_,_,asset,(n_in,n_out),outs,withdraw)=MOVES[k];let q=request(&live.join(format!("{name}.request")));assert_eq!((q["name"].as_str(),q["move"].as_str()),(name,k.to_string().as_str()),"{name}: its request");
            let tdir=c.join(&q["tree"]);let tview=tree_view(&fs::read(tdir.join("tree-account.bin")).unwrap(),tree);let tleaves=leaves_in(&tdir);
            let t=TransactIxData::deserialize(&fs::read(live.join(format!("{name}.spp.bin"))).unwrap()).unwrap();
            assert!(matches!(t.circuit,CircuitId::ConfidentialSigner(a,b,3) if (usize::from(a),usize::from(b))==(n_in,n_out)),"{name}: proof rail");
            assert_eq!(t.inputs.iter().map(|z|z.nullifier_hash).collect::<Vec<_>>(),mv.inputs.iter().map(|n|n.nullifier).collect::<Vec<_>>(),"{name}: it spends the plan's notes");
            assert_eq!(t.outputs.iter().map(|z|z.utxo_hash).collect::<Vec<_>>(),mv.opened.iter().map(|n|n.utxo_hash).collect::<Vec<_>>(),"{name}: it creates the plan's notes");
            assert_eq!((mv.opened.len(),t.tree_contexts.len(),u64::from(t.tree_contexts[0].utxo_tree_root_index)),(outs.len(),1,tview.root_index),"{name}: the root it names is the one the tool had read");
            for n in &mv.inputs{assert_eq!(tleaves.iter().filter(|l|**l==n.utxo_hash).count(),1,"{name}: a note it spends is one leaf of that read");}
            match (withdraw,t.interface_transfers.as_slice()){
                (0,[])=>{}
                (w,[InterfaceTransfer::SolWithdrawal{amount}]) if asset==0&&w>0=>{assert_eq!(*amount,w,"{name}: lamports taken out");out_sum[0]+=w;}
                (w,[InterfaceTransfer::SplWithdrawal{amount,..}]) if asset==1&&w>0=>{assert_eq!(*amount,w,"{name}: base units taken out");out_sum[1]+=w;}
                other=>panic!("{name}: unexpected public transfers {other:?}"),
            }
            println!("GHOST V46E1 WALLET TRANSACTION VERIFIED WITH THE SDK {name} inputs={} outputs={} withdrawal={withdraw} root_index={}",mv.inputs.len(),mv.opened.len(),tview.root_index);
        }
        // ---------- the tree at the end, and every note in it ----------
        let end=c.join("recovery/end");let end_leaves=leaves_in(&end);let end_view=tree_view(&fs::read(end.join("tree-account.bin")).unwrap(),tree);
        let final_view=tree_view(&fs::read(ledger.join("tree.final.bin")).unwrap(),tree);assert_eq!(end_view,final_view,"the last read of the tool is the tree the driver saw at the end");
        let mut st=MerkleTree::<Poseidon>::new(STATE_TREE_HEIGHT,0);for l in &end_leaves{st.append(l).unwrap();}assert_eq!((final_view.leaves as usize,final_view.root),(end_leaves.len(),st.root()),"the SDK tree over the last leaves is the ledger's tree");
        let all:Vec<(char,usize,usize,&SppProofInputUtxo)>=pl.order.iter().flat_map(|s|pl.appended(*s).into_iter().enumerate().map(move |(j,n)|(s.0,s.1,j,n))).collect();
        let mut at=0usize;let mut foreign=0usize;let mut rows_tsv=String::new();let spent:HashSet<[u8;32]>=moves.iter().flat_map(|m|m.inputs.iter()).chain(ops.iter().flat_map(|o|o.inputs.iter())).map(|n|n.nullifier).collect();
        for (leaf,l) in end_leaves.iter().enumerate(){
            if at<all.len()&&*l==all[at].3.utxo_hash{let (kind,index,j,n)=all[at];at+=1;
                let role=if n.utxo.owner==p.pool_party.address.signing_pubkey{"pool"}else if n.utxo.owner==p.party(0).address.signing_pubkey{"founder"}else{"trader"};
                writeln!(rows_tsv,"{leaf} {kind} {index} {j} {role} {} {} {} {} {} {}",if n.utxo.asset==Mint::SOL{"sol"}else{"base"},n.utxo.amount,hex(&n.utxo.blinding),hex(&n.utxo_hash),hex(&n.nullifier),if spent.contains(&n.nullifier){"spent"}else{"unspent"}).unwrap();continue}
            assert!(foreign<STRANGER.len(),"leaf {leaf} is not the plan's next leaf and the third wallet has no deposit left");
            let n=note(&third.address,&third.key,Mint::SOL,STRANGER[foreign],leaf as u64,spr_interface::instruction::deposit_blinding(&tree.to_bytes(),leaf as u64).unwrap());
            assert_eq!(*l,n.utxo_hash,"leaf {leaf} is neither the plan's next leaf nor deposit {foreign} of the third wallet");
            writeln!(rows_tsv,"{leaf} s {foreign} 0 stranger sol {} {} {} {} unspent",n.utxo.amount,hex(&n.utxo.blinding),hex(&n.utxo_hash),hex(&n.nullifier)).unwrap();foreign+=1;
        }
        assert_eq!((at,foreign,end_leaves.len()),(all.len(),STRANGER.len(),43),"every planned note and every deposit of the third wallet is a leaf, in order, and nothing else is");
        fs::write(c.join("reference/notes.tsv"),rows_tsv).unwrap();
        let mut w=String::new();for (role,party) in [("pool",&p.pool_party),("founder",&p.party(0)),("trader",&p.party(1)),("stranger",&third)]{writeln!(w,"{role} {} {}",hex(party.address.solana_address().unwrap().as_array()),hex(&party.address.nullifier_pubkey)).unwrap();}
        fs::write(c.join("reference/wallets.tsv"),w).unwrap();
        assert_eq!(out_sum,[20_111_805_269+19_000_000_000,14_945_484_726+15_000_000_000],"what the wallets took out");
        println!("GHOST V46E1 EVERY LEAF OPENED WITH THE SDK leaves={} planned={} third_wallet={} unspent_planned={} withdrawn_lamports={} withdrawn_base={}",end_leaves.len(),all.len(),foreign,all.iter().filter(|x|!spent.contains(&x.3.nullifier)).count(),out_sum[0],out_sum[1]);
        return;
    }
    // ---------- prepare ----------
    let app_elf=fs::read(c.join("sbf/ghost_atomic_cpi_gate.so")).unwrap();let token_elf=fs::read(c.join("token.so")).unwrap();
    let mut m=Mollusk::default();m.compute_budget.compute_unit_limit=1_400_000;at(&mut m,70);
    m.add_program_with_loader_and_elf(&spp,&LOADER_V3,&fs::read(c.join("spp.so")).unwrap());m.add_program_with_loader_and_elf(&token_pid,&LOADER_V2,&token_elf);m.add_program_with_loader_and_elf(&app,&LOADER_V3,&app_elf);
    let rent=|n:usize|m.sysvars.rent.minimum_balance(n);let rent0=rent(0);
    let mut data=vec![0;tree_account_size()];let tree_len=data.len();
    {TreeAccount::init(&mut data,TREE_ACCOUNT_DISCRIMINATOR,STATE_HEIGHT as u8,tree.to_bytes(),0,nullifier_tree_params(),default_tree_fees()).unwrap();}
    let mut a:Accounts=vec![(tree,acct(spp,data,rent(tree_len)+10_000_000_000)),(spp,create_program_account_loader_v3(&spp)),keyed_account_for_system_program(),(sol,acct(sys,vec![],rent0)),(auth,acct(sys,vec![],rent0)),
        (token_pid,create_program_account_loader_v2(&token_elf)),(mint,acct(token_pid,vec![0;82],rent(82))),(vault,acct(token_pid,vec![0;165],rent(165))),(app,create_program_account_loader_v3(&app))];
    for i in 0..2{a.push((actors[i],acct(sys,vec![],100_000_000_000)));a.push((atas[i],acct(token_pid,vec![0;165],rent(165))));}
    let stranger_keys=ShieldedKeypair::from_keypair(&Keypair::new_from_array([133;32])).unwrap();let stranger=key(&stranger_keys.shielded_address().unwrap().solana_address().unwrap());a.push((stranger,acct(sys,vec![],100_000_000_000)));
    for k in [pool,positions[0],positions[1]]{a.push((k,Account::default()));}
    assert_eq!(a.iter().map(|(k,_)|*k).collect::<HashSet<_>>().len(),a.len());
    let rw=|k|AccountMeta::new(k,false);let ro=|k|AccountMeta::new_readonly(k,false);let tx=|accounts,data|Instruction{program_id:token_pid,accounts,data};
    let mut d=vec![20,6];d.extend_from_slice(actors[0].as_ref());d.push(0);a=run(&m,&tx(vec![rw(mint)],d),&a,"initialize_mint");
    for (k,owner) in [(vault,auth),(atas[0],actors[0]),(atas[1],actors[1])]{let mut d=vec![18];d.extend_from_slice(owner.as_ref());a=run(&m,&tx(vec![rw(k),ro(mint)],d),&a,"initialize_token_account");}
    for dest in atas{let mut d=vec![7];d.extend_from_slice(&15_000_000_000u64.to_le_bytes());a=run(&m,&tx(vec![rw(mint),rw(dest),AccountMeta::new_readonly(actors[0],true)],d),&a,"mint_synthetic_supply");}
    // The starting accounts of the ledger: funded wallets and token accounts, an empty tree, empty custody.
    let genesis=c.join("genesis");let ixdir=genesis.join("ix");fs::create_dir_all(&ixdir).unwrap();fs::create_dir(genesis.join("accounts")).unwrap();
    let roles=[("founder",actors[0]),("trader",actors[1]),("tree",tree),("sol_vault",sol),("cpi_authority",auth),("spl_vault",vault),("mint",mint),("founder_token",atas[0]),("trader_token",atas[1]),("stranger",stranger)];
    let mut rows_tsv=String::new();for (name,k) in roles{let x=get(&a,&k);writeln!(rows_tsv,"{name} {k} {} {} {}",x.owner,x.lamports,x.executable).unwrap();fs::write(genesis.join(format!("accounts/{name}.bin")),&x.data).unwrap();}
    fs::write(genesis.join("accounts/accounts.tsv"),rows_tsv).unwrap();
    let mut rent_tsv=String::new();for n in [0usize,11,80,82,165,640,4212,tree_len]{writeln!(rent_tsv,"{n} {}",rent(n)).unwrap();}fs::write(genesis.join("rent.tsv"),rent_tsv).unwrap();
    let (rent_id,rent_account)=m.sysvars.keyed_account_for_rent_sysvar();assert_eq!(rent_id.to_string(),"SysvarRent111111111111111111111111111111111");assert_eq!(rent_account.data.len(),17);
    let per_byte=u64::from_le_bytes(rent_account.data[..8].try_into().unwrap());for n in [0usize,11,80,640,4212,tree_len]{assert_eq!(per_byte*(128+n as u64),rent(n),"rent sysvar first field");}
    fs::write(genesis.join("rent-sysvar.bin"),&rent_account.data).unwrap();
    // Four deposits of round amounts. A deposit needs no proof, so they are run here under Mollusk with the pinned
    // program: the tree they leave is the reference for the ledger's tree after the four signed deposits.
    for (i,(role,asset,amount)) in DEPOSITS.iter().enumerate(){
        at(&mut m,70+i as u64);let address=p.actor(*role).shielded_address().unwrap();
        let kind=if *asset==0{DepositAsset::Sol}else{DepositAsset::Spl(DepositSplAccounts{mint,user_token:atas[*role],token_program:token_pid})};
        let ix=Deposit{tree,depositor:actors[*role],deposits:vec![AssetDeposit{asset:kind,view_tag:address.confidential_view_tag().unwrap(),owner:address.owner_hash().unwrap(),amount:*amount,memo:None}]}.instruction().unwrap();
        assert_eq!(ix.program_id,spp);assert_eq!(ix.accounts.iter().filter(|x|x.is_signer).map(|x|x.pubkey).collect::<Vec<_>>(),vec![actors[*role]]);
        save_ix(&ixdir,&format!("deposit-{i}"),&ix);a=run(&m,&ix,&a,"default_ring_deposit");
    }
    let view=tree_view(&get(&a,&tree).data,tree);assert_eq!((view.leaves,view.root_index),(4,4));
    let mut st=MerkleTree::<Poseidon>::new(STATE_TREE_HEIGHT,0);for n in funded.iter(){st.append(&n.utxo_hash).unwrap();}
    assert_eq!(st.root(),view.root,"the four deposit notes as the SDK derives them are the tree the program built");
    assert_eq!((get(&a,&sol).lamports-rent0,token(get(&a,&vault)),token(get(&a,&atas[0])),token(get(&a,&atas[1]))),(40_000_000_000,30_000_000_000,0,0),"everything the two wallets have is deposited");
    let reference=c.join("reference");fs::create_dir(&reference).unwrap();fs::write(reference.join("funded.tree.bin"),&get(&a,&tree).data).unwrap();
    // The third wallet's deposits: exported for the ledger. The first is run here on a copy, which is thrown away.
    for (j,amount) in STRANGER.iter().enumerate(){let address=stranger_keys.shielded_address().unwrap();
        let ix=Deposit{tree,depositor:stranger,deposits:vec![AssetDeposit{asset:DepositAsset::Sol,view_tag:address.confidential_view_tag().unwrap(),owner:address.owner_hash().unwrap(),amount:*amount,memo:None}]}.instruction().unwrap();
        assert_eq!(ix.accounts.iter().filter(|x|x.is_signer).map(|x|x.pubkey).collect::<Vec<_>>(),vec![stranger]);save_ix(&ixdir,&format!("stranger-deposit-{j}"),&ix);
        if j==0{at(&mut m,81);let b=run(&m,&ix,&a,"stranger_deposit");assert_eq!((tree_view(&get(&b,&tree).data,tree).leaves,get(&b,&sol).lamports-get(&a,&sol).lamports),(5,*amount));}}
    // Addresses the driver follows: the programs, the pool, the positions, and the record of every note that will
    // be spent -- by an operation (record-<operation>-<input>) or by a wallet's own transaction (mrecord-<n>-<input>).
    let mut keys_tsv=String::new();
    for (name,k) in [("spp_program",spp),("token_program",token_pid),("amm_program",app),("system_program",sys),("pool",pool),("position0",positions[0]),("position1",positions[1])]{writeln!(keys_tsv,"{name} {k}").unwrap();}
    for (i,o) in ops.iter().enumerate(){assert_eq!(o.inputs.len(),PLAN[i].1);for (j,n) in o.inputs.iter().enumerate(){writeln!(keys_tsv,"record-{i}-{j} {}",pda::nullifier_pda(&tree,&n.nullifier).0).unwrap();}}
    for (k,mv) in moves.iter().enumerate(){for (j,n) in mv.inputs.iter().enumerate(){writeln!(keys_tsv,"mrecord-{k}-{j} {}",pda::nullifier_pda(&tree,&n.nullifier).0).unwrap();}}
    fs::write(genesis.join("keys.tsv"),keys_tsv).unwrap();
    // The plan for those who have no SDK: for every transaction that spends notes, the nullifiers it will publish and
    // the commitments of the notes it will make. Nothing in this file opens a note.
    let list=|v:Vec<String>|if v.is_empty(){"-".to_string()}else{v.join(",")};let mut plan_tsv=String::new();
    for (i,o) in ops.iter().enumerate(){writeln!(plan_tsv,"o {i} {} {} {}",o.name,list(o.inputs.iter().map(|n|hex(&n.nullifier)).collect()),list(o.opened.iter().map(|n|hex(&n.utxo_hash)).collect())).unwrap();}
    for (k,mv) in moves.iter().enumerate(){writeln!(plan_tsv,"m {k} {} {} {}",mv.name,list(mv.inputs.iter().map(|n|hex(&n.nullifier)).collect()),list(mv.opened.iter().map(|n|hex(&n.utxo_hash)).collect())).unwrap();}
    fs::write(reference.join("plan.tsv"),plan_tsv).unwrap();
    fs::write(reference.join("deposits.tsv"),DEPOSITS.iter().map(|d|format!("{} {} {}\n",d.0,d.1,d.2)).collect::<String>()).unwrap();fs::write(reference.join("stranger.tsv"),STRANGER.iter().map(|d|format!("{d}\n")).collect::<String>()).unwrap();
    // What the driver needs to know of the wallets' own transactions: name, wallet, asset, how many notes go in and
    // come out, and the one amount that will be public (a withdrawal). The amounts of the notes are not in this file.
    fs::write(reference.join("moves.tsv"),moves.iter().enumerate().map(|(k,mv)|format!("{} {} {} {} {} {}\n",mv.name,mv.who,MOVES[k].2,mv.inputs.len(),mv.opened.len(),MOVES[k].5)).collect::<String>()).unwrap();
    println!("GHOST V46E1 FIXTURES EXPORTED deposits=4 wallet_transactions=10 operations=7 genesis_accounts=10 custody_lamports=40000000000 custody_tokens=30000000000 tree_leaves=4");
}
V46E1_HOST_RUST
cat > "$C/driver.py" <<'V46E1_DRIVER_PY'
"""V46E1 local signed-ledger driver. Loopback RPC only; synthetic seeded keys only. Never deploy.

Runs the lifecycle of program revision 3 (the private checkpoint) as signed legacy transactions on a fresh local
ledger, with every proof made during the run, as V46E1 did. New here: the wallets fund themselves. Each deposits a
round amount once. Before an operation that takes a note of the actor, the actor makes that note in a transaction
of its own: proven by the gate's prove command from the recovery tool's read, signed by that wallet alone, sent to
the shielded pool itself. Then the tool reads the tree again and the operation is proven. After the pool is closed
the wallets take their notes out. This driver never learns the amount of a note: it sees what the ledger shows.
Standard library only: no wallet files, no CLI config, no proxy.
"""
import base64, hashlib, json, os, shutil, subprocess, sys, time, urllib.request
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

# ---------- Ed25519 (RFC 8032), for the two synthetic test wallets only ----------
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
VALIDATOR_VERSION = '4.3.2'
EXPIRY = 1_900_000_000
NAMES = ['bootstrap', 'add', 'remove', 'buy', 'sell', 'founder_exit', 'trader_exit']
ACTOR = ['founder', 'trader', 'trader', 'trader', 'trader', 'founder', 'trader']
INPUTS = [2, 4, 2, 3, 3, 2, 2]
SEEDS = {'founder': bytes([131]) * 32, 'trader': bytes([132]) * 32, 'stranger': bytes([133]) * 32}
APP = bytes([80]) * 32; BASE = bytes([66]) * 32
POOL_SEED = b'ghost-v46d-private-pool'; POS_SEED = b'ghost-v46d-position'; ST_SEED = b'ghost-v46d-stage'
WIRE = 1344   # application proof (256) and 34 public fields
P_ANCHORS, P_KEY, P_NONCE, P_CIPHER, P_SLOT, P_LEN = 280, 344, 376, 408, 632, 640   # the pool account: two reserve notes, then the checkpoint
FUNDED = {1: (2, 3), 3: (4,), 4: (5,)}   # operation -> the wallet transactions that make the notes it takes (bootstrap: 0 and 1, before any pool)
TREE_FEE = 5000; CHUNK = 640
BIG = {'tree'}  # stored by hash in step snapshots; raw bytes are kept at the checkpoints
T_NEXT, T_CURSOR = 72, 112   # in the tree account: the number of leaves, and the index of the current root in its history
# Slots. A stage lives at most 32 slots, so staging starts STAGE_AHEAD slots before a window opens; a proof that is
# not ready READY_AHEAD slots before its window is not used. A second payload staged for the same window needs SECOND more.
STAGE_AHEAD, READY_AHEAD, SECOND = 16, 10, 6
TICKS_ALLOWED = (128, 256, 512, 1024)   # ticks per slot the gate may start the ledger with; 160 ticks take one second

def on_curve(b):
    y = int.from_bytes(b, 'little') & ((1 << 255) - 1)
    return _recover_x(y, 0) is not None or _recover_x(y, 1) is not None
def pda(seeds, program):
    for bump in range(255, -1, -1):
        h = hashlib.sha256(b''.join(seeds) + bytes([bump]) + program + b'ProgramDerivedAddress').digest()
        if not on_curve(h): return h
    raise AssertionError('no program address')

class Gate:
    def __init__(self, candidate):
        self.c = Path(candidate); self.e = self.c / 'evidence'; self.g = self.c / 'genesis'; self.fx = self.c / 'fixtures'
        self.state_path = self.e / 'driver-state.json'
        self.state = json.loads(self.state_path.read_text()) if self.state_path.exists() else {'steps': [], 'stages': {}}
        self.genesis = {}
        for row in (self.g / 'accounts/accounts.tsv').read_text().splitlines():
            name, key, owner, lamports, executable = row.split(' ')
            assert name not in self.genesis and executable == 'false'
            self.genesis[name] = {'pubkey': key, 'owner': owner, 'lamports': int(lamports), 'executable': False, 'data': (self.g / f'accounts/{name}.bin').read_bytes()}
        self.keys = {n: a['pubkey'] for n, a in self.genesis.items()}; self.programs = {}
        for row in (self.g / 'keys.tsv').read_text().splitlines():
            name, key = row.split(' ')
            (self.programs if name.endswith('_program') else self.keys)[name] = key
        assert len(self.keys) == 10 + 3 + 18 + 18 and len(set(self.keys.values())) == len(self.keys), 'tracked account set'
        self.keys.update(self.state['stages'])
        self.rent = {int(a): int(b) for a, b in (r.split(' ') for r in (self.g / 'rent.tsv').read_text().splitlines())}
        ed_selftest(); self.seeds = {}
        for name, seed in SEEDS.items():
            pub = ed_public(seed); assert b58e(pub) == self.keys[name], f'synthetic {name} key does not match the fixture'
            self.seeds[pub] = seed
        self.app = b58d(self.programs['amm_program']); assert self.app == APP
        self.pool = pda([POOL_SEED, BASE, b'\0'], APP); assert b58e(self.pool) == self.keys['pool'], 'pool address'
        for r, who in enumerate(('founder', 'trader')):
            assert b58e(pda([POS_SEED, self.pool, b58d(self.keys[who])], APP)) == self.keys[f'position{r}'], 'position address'
        # The wallets' own transactions (name, wallet, asset, notes in, notes out, amount paid out) and, for every
        # operation, the nullifiers of the two reserve notes it will spend: from the plan the Rust test exported.
        self.moves = [(n, ('founder', 'trader')[int(w)], int(a), int(i), int(o), int(out)) for n, w, a, i, o, out in (l.split(' ') for l in (self.c / 'reference/moves.tsv').read_text().splitlines())]
        plan = [l.split(' ') for l in (self.c / 'reference/plan.tsv').read_text().splitlines()]
        assert len(self.moves) == 10 and [r[2] for r in plan] == NAMES + [m[0] for m in self.moves] and [r[0] + r[1] for r in plan] == [f'o{i}' for i in range(7)] + [f'm{k}' for k in range(10)], 'the plan'
        self.spends = [r[3].split(',')[:2] for r in plan[:7]]
        assert all(len(r[3].split(',')) == INPUTS[i] for i, r in enumerate(plan[:7])) and all(len(r[3].split(',')) == self.moves[k][3] for k, r in enumerate(plan[7:])), 'notes spent, by the plan'
        # The operations as V46D2 sealed them give the layout of the accounts V46D3 executed them with. Two things
        # differ in this run: the nullifier records, because the notes are other notes, and the stage, which is named
        # by the digest of the payload.
        self.payload = []; self.metas = []
        rows = [l.split('\t') for l in (self.c / 'mollusk-v46d3/execute-accounts.tsv').read_text().splitlines()]
        for i, name in enumerate(NAMES):
            ins = (self.fx / f'{name}.instruction.bin').read_bytes(); assert len(ins) == WIRE
            self.payload.append(b'\x02' + ins + (self.fx / f'{name}.spp.bin').read_bytes())
            metas = [(bytes.fromhex(r[3]), r[4] == '1', r[5] == '1') for r in rows if r[0] == str(i)]
            actor = b58d(self.keys[ACTOR[i]]); stage = self.stage_key(ACTOR[i], self.payload[i])
            assert metas[0][0] == self.pool and metas[2] == (actor, True, True) and metas[-1] == (stage, False, True) and len(metas) == 8 + INPUTS[i] + (2 if INPUTS[i] > 2 else 1), f'{name}: sealed execute accounts'
            assert all(not s for k, s, _ in metas if k == self.pool), 'the pool address never signs a transaction'
            assert all(metas[7 + j] not in metas[:7] and metas[7 + j][1:] == (False, True) for j in range(INPUTS[i])), f'{name}: where the nullifier records are'
            for j in range(INPUTS[i]): metas[7 + j] = (b58d(self.keys[f'record-{i}-{j}']), False, True)
            self.metas.append(metas)
        if 'rpc' in self.state: self.rpc = Rpc(self.state['rpc'])

    def save(self): jwrite(self.state_path, self.state)

    # ----- the recovery tool: another process, which is given the candidate directory, the RPC address and a slot -----
    def recover_start(self, label, slot):
        """Starts recover.py for the state the pool is in. `slot` is the last write to the tree so far, the pool's or the
        third wallet's; the tool waits for that slot to be finalized by itself. Nothing writes to the tree until the join."""
        assert getattr(self, 'recovery', None) is None, 'a recovery is still running'
        log = open(self.e / f'recovery-{label}.txt', 'w'); errors = open(self.e / f'recovery-{label}.stderr.txt', 'w')
        proc = subprocess.Popen([sys.executable, '-I', '-B', str(self.c / 'recover.py'), str(self.c), self.state['rpc'], label, str(slot)], stdin=subprocess.DEVNULL, stdout=log, stderr=errors, cwd=str(self.c))
        self.recovery = (label, slot, proc, (log, errors))
    def recover_join(self, spends, before_slot=None):
        """Waits for the running recovery and returns what it found. `spends` are the nullifiers the next operation
        spends first; the tool was not told them."""
        label, slot, proc, files = self.recovery; self.recovery = None
        while proc.poll() is None:
            if before_slot is not None and self.slot('processed') >= before_slot:
                proc.kill(); proc.wait(); [f.close() for f in files]
                raise SystemExit(f'{label}: the recovery tool had not finished by slot {before_slot}; see evidence/recovery-{label}.txt and .stderr.txt. {self.too_fast()}')
            time.sleep(0.2)
        [f.close() for f in files]; said = (self.e / f'recovery-{label}.txt').read_text()
        if proc.returncode != 0:
            for line in (said + (self.e / f'recovery-{label}.stderr.txt').read_text()).splitlines()[-12:]: print('  recovery tool: ' + line[:300], flush=True)
            raise SystemExit(f'{label}: the recovery tool stopped (exit {proc.returncode}); see evidence/recovery-{label}.txt and .stderr.txt')
        result = json.loads((self.c / f'recovery/{label}/recovered.json').read_text()); report = json.loads((self.c / f'recovery/{label}/report.json').read_text())
        # The tool says at which slot it read. This driver asks the ledger how far it is finalized now: a read at a
        # commitment weaker than finalized would be ahead of that.
        finalized = self.slot('finalized'); read_at = report['accounts_read_at_finalized_slot']
        assert report['finalized_slot_required'] == slot <= read_at <= finalized, f'{label}: the recovery tool read at slot {read_at}; the tree was last written at slot {slot} and the ledger is finalized up to slot {finalized}'
        report['ledger_finalized_at_the_join'] = finalized
        found = [n['nullifier'] for n in result['reserve_notes']]
        assert found == spends, f'{label}: the recovery tool found other reserve notes than the next operation spends'
        for line in said.splitlines():
            if line.startswith(('GHOST V46E1 RECOVERED ', 'GHOST V46E1 HOLDER ')): print(line, flush=True)
        return result, report
    def first_key(self):
        """The founder chose the first pool key. One holder gets it now, in a directory of its own, and is never told
        anything again: what it knows later, it reads from the ledger. (V46D4 rehearsed several holders and their loss.)"""
        home = self.c / 'recovery/holders/away'; home.mkdir(parents=True); (home / 'key').write_text((self.fx / 'pool-keys.txt').read_text().splitlines()[0] + '\n')
        print('GHOST V46E1 POOL KEY OF VERSION 1 HANDED TO ONE HOLDER: away (a test secret; from fixtures/pool-keys.txt)', flush=True)
    def tree_read(self, label, slot):
        """The recovery tool's read of the tree alone -- before any pool exists, or after a wallet made itself a note:
        at finalized commitment, like every read."""
        log = open(self.e / f'recovery-{label}.txt', 'w'); errors = open(self.e / f'recovery-{label}.stderr.txt', 'w')
        r = subprocess.run([sys.executable, '-I', '-B', str(self.c / 'recover.py'), str(self.c), self.state['rpc'], label, str(slot), 'tree'], stdin=subprocess.DEVNULL, stdout=log, stderr=errors, cwd=str(self.c)); log.close(); errors.close()
        said = (self.e / f'recovery-{label}.txt').read_text()
        if r.returncode != 0:
            for line in (said + (self.e / f'recovery-{label}.stderr.txt').read_text()).splitlines()[-12:]: print('  recovery tool: ' + line[:300], flush=True)
            raise SystemExit(f'{label}: the recovery tool stopped (exit {r.returncode}); see evidence/recovery-{label}.txt and .stderr.txt')
        report = json.loads((self.c / f'recovery/{label}/report.json').read_text()); finalized = self.slot('finalized'); read_at = report['accounts_read_at_finalized_slot']
        assert report['finalized_slot_required'] == slot <= read_at <= finalized, f'{label}: the recovery tool read at slot {read_at}; the tree was last written at slot {slot} and the ledger is finalized up to slot {finalized}'
        report['ledger_finalized_at_the_join'] = finalized
        for line in said.splitlines():
            if line.startswith('GHOST V46E1 TREE READ '): print(line, flush=True)
        return report
    def pool_unmoved(self, label, before):
        """After a read of the tree alone: the pool account, at finalized commitment and no earlier than that read, is
        byte for byte the one the state was recovered from. Otherwise the actor would have to start again."""
        report = json.loads((self.c / f'recovery/{label}/report.json').read_text())
        _, (pool,) = self.fetch([self.keys['pool']], 'finalized', report['accounts_read_at_finalized_slot'])
        assert pool is not None and pool['data'] == (self.c / f'recovery/{before}/pool-account.bin').read_bytes(), f'{label}: the pool moved while the actor funded itself'
    def move(self, k, tree):
        """One transaction of a wallet's own, proven now from the read `tree`. Returns the instruction that wallet signs."""
        name = self.moves[k][0]; live = self.c / 'live'; live.mkdir(exist_ok=True); assert not (live / f'{name}.request').exists(), f'{name}: asked for twice under one name'
        (live / f'{name}.request').write_text(f'name {name}\nmove {k}\ntree {tree}\n')
        began = time.time(); asked = self.slot('processed')
        r = subprocess.run(['bash', self.state['prove_command'], name, 'move'], stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, cwd=str(self.c), universal_newlines=True, errors='replace')
        if r.returncode != 0:
            log = self.e / f'move-{name}.txt'
            for line in ((log.read_text(errors='replace') if log.exists() else '') + r.stdout).splitlines()[-25:]: print('  prove: ' + line[:300], flush=True)
            raise SystemExit(f'{name}: the prove command stopped (exit {r.returncode}); see evidence/move-{name}.txt')
        program, metas, data = read_ix(live, name); spp = (live / f'{name}.spp.bin').read_bytes()
        assert b58e(program) == self.programs['spp_program'] and data == bytes([16]) + spp and [k_ for k_, s, _ in metas if s] == [b58d(self.keys[self.moves[k][1]])] * 2, f'{name}: the instruction is the proven transact, signed by that wallet alone'
        ready = self.slot('processed'); seconds = round(time.time() - began, 1)
        self.state['moves'].append({'name': name, 'move': k, 'tree': tree, 'asked_at_slot': asked, 'ready_at_slot': ready, 'seconds': seconds, 'slot': None}); self.save()
        print(f'GHOST V46E1 WALLET PROVED {name} from={tree} asked_at_slot={asked} ready_at_slot={ready} seconds={seconds}', flush=True)
        return program, metas, data
    # ----- proofs: made now, by the gate's prove command, from what the recovery tool wrote -----
    def lead(self, proofs):
        """How far ahead of now a window is put: room for the proofs (twice what the last one took; a fixed guess for
        the first) and for staging."""
        last = self.state.get('last_proof_slots'); room = self.state['first_room'] if last is None else 2 * last + 4
        return proofs * room + STAGE_AHEAD + SECOND * (proofs - 1) + 4
    def prove(self, name, operation, recovery, tree, start, end):
        """One proof pair for one operation and one slot window. Returns the payload: 2 | application proof | transact data."""
        live = self.c / 'live'; live.mkdir(exist_ok=True); assert not (live / f'{name}.request').exists(), f'{name}: asked for twice under one name'
        (live / f'{name}.request').write_text(f'name {name}\noperation {operation}\nwindow_start {start}\nwindow_end {end}\nrecovery {recovery}\ntree {tree}\n')
        began = time.time(); asked = self.slot('processed')
        r = subprocess.run(['bash', self.state['prove_command'], name], stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, cwd=str(self.c), universal_newlines=True, errors='replace')
        if r.returncode != 0:
            log = self.e / f'live-{name}.txt'
            for line in ((log.read_text(errors='replace') if log.exists() else '') + r.stdout).splitlines()[-25:]: print('  prove: ' + line[:300], flush=True)
            raise SystemExit(f'{name}: the prove command stopped (exit {r.returncode}); see evidence/live-{name}.txt')
        ins = (live / f'{name}.instruction.bin').read_bytes(); spp = (live / f'{name}.spp.bin').read_bytes(); public = (live / f'{name}.public.le').read_bytes()
        field = lambda n: int.from_bytes(public[32 * n:32 * n + 32], 'little')
        assert len(ins) == WIRE and ins[256:] == public and (field(17), field(18)) == (start, end), f'{name}: the proof is not for the window that was asked for'
        ready = self.slot('processed'); seconds = round(time.time() - began, 1)
        self.state['proofs'].append({'name': name, 'operation': operation, 'recovery': recovery, 'tree': tree, 'window': [start, end], 'asked_at_slot': asked, 'ready_at_slot': ready, 'seconds': seconds, 'fate': None})
        self.state['last_proof_slots'] = ready - asked; self.save()
        print(f'GHOST V46E1 PROVED {name} operation={operation} window={start}..{end} from={recovery} tree={tree} asked_at_slot={asked} ready_at_slot={ready} seconds={seconds}', flush=True)
        return b'\x02' + ins + spp
    def fate(self, name, fate):
        (row,) = [p for p in self.state['proofs'] if p['name'] == name]; assert row['fate'] is None, f'{name}: fate recorded twice'; row['fate'] = fate; self.save()
    def proofs_for(self, wanted, recovery, tree, width=32):
        """`wanted`: [(name, operation)]. Chooses one window for them now, has them proven and returns
        ([(proof name, payload)], first slot, last slot). Proofs that are not ready in time for their window are not
        used: all of them are made again for a later window, with more room."""
        need = READY_AHEAD + SECOND * (len(wanted) - 1)
        for again in range(3):
            lead = self.lead(len(wanted)); start = self.slot('processed') + lead; end = start + width
            names = [name if again == 0 else f'{name}_again{again}' for name, _ in wanted]
            made = [(n, self.prove(n, operation, recovery, tree, start, end)) for n, (_, operation) in zip(names, wanted)]
            now = self.state['proofs'][-1]['ready_at_slot']   # when the last of them was ready
            if now <= start - need: return made, start, end
            for n in names: self.fate(n, 'not used: ready too late')
            print(f'GHOST V46E1 PROOF NOT USED {",".join(names)}: ready at slot {now}, {start - now} slots before the window {start}..{end}; staging needs {need}. Proving again for a later window.', flush=True)
        raise SystemExit(f'{wanted[0][0]}: three times in a row the proofs were not ready in time for the window chosen for them; the last time {lead} slots ahead. {self.too_fast()}')
    def too_fast(self):
        ticks = self.state['ticks_per_slot']
        return f'The ledger moves too fast for this machine at {ticks} ticks per slot. Run the gate again with GHOST_V46E1_TICKS_PER_SLOT={min(1024, 2 * ticks)} in front of the same command.' if ticks < 1024 else 'This machine cannot keep up with the ledger even at 1024 ticks per slot; run the gate on an idle machine.'
    def stage_key(self, actor_name, payload): return pda([ST_SEED, self.pool, b58d(self.keys[actor_name]), hashlib.sha256(payload).digest()], APP)
    def stage_name(self, actor_name, payload): return 'stage-' + self.stage_key(actor_name, payload).hex()[:16]   # one name per address, however often it is reused
    def slot(self, commitment='confirmed'): return self.rpc.call('getSlot', [{'commitment': commitment}])

    def wait_slot(self, target, why):
        now = self.slot()
        if now < target: print(f'GHOST V46E1 waiting for slot {target} ({why}); now {now}, about {int((target - now) * self.state["ticks_per_slot"] / 160)} s', flush=True)
        deadline = time.time() + 900 + (target - now) * self.state['ticks_per_slot'] / 160   # a slow prover makes for windows far ahead
        while self.slot() < target:
            assert time.time() < deadline, f'slot {target} was not reached'
            time.sleep(0.4)

    # ----- account reads -----
    def fetch(self, keys, commitment='confirmed', min_slot=None):
        config = {'encoding': 'base64', 'commitment': commitment}
        if min_slot is not None: config['minContextSlot'] = min_slot
        deadline = time.time() + 90
        while True:
            try:
                r = self.rpc.call('getMultipleAccounts', [keys, config]); break
            except RpcError:
                if min_slot is None or time.time() > deadline: raise
                time.sleep(0.2)
        assert len(r['value']) == len(keys); out = []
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
            row = {'pubkey': self.keys[name], 'owner': v['owner'], 'lamports': v['lamports'], 'executable': v['executable'], 'space': len(v['data']), 'sha256': sha(v['data'])}
            if name not in BIG: row['data'] = base64.b64encode(v['data']).decode()
            accounts[name] = row
        return {'slot': slot, 'commitment': commitment, 'accounts': accounts}, {n: (None if v is None else v['data']) for n, v in zip(names, values)}

    def track(self, name, key):
        """Start tracking an address that does not exist yet (a stage). Its absence is checked by the next snapshot."""
        if name in self.keys: assert self.keys[name] == b58e(key); return
        self.keys[name] = b58e(key); self.state['stages'][name] = b58e(key); self.state['last_after'][name] = None

    # ----- one signed transaction -----
    def submit(self, label, instructions, payer_name, expected=None, extra_signers=()):
        """`expected` is None for a transaction that must succeed, else (instruction index, custom error)."""
        number = len(self.state['steps']) + 1; tag = f'{number:03d}-{label}'
        payer = b58d(self.keys[payer_name])
        before, _ = self.snapshot()
        assert before['accounts'] == self.state['last_after'], f'{label}: ledger state changed between transactions'
        jwrite(self.e / f'snapshots/{tag}.before.json', before)
        budget = (COMPUTE_BUDGET, [], bytes([2]) + CU_LIMIT.to_bytes(4, 'little'))
        used = set(self.state.setdefault('signatures', [])); deadline = time.time() + 60
        while True:   # a new blockhash only when the same bytes would otherwise be sent twice
            recent = self.rpc.call('getLatestBlockhash', [{'commitment': 'confirmed'}])['value']
            message, signers = compile_message(payer, [budget] + instructions, b58d(recent['blockhash']))
            raw, sigs = sign_transaction(message, signers, self.seeds); signature = b58e(sigs[0])
            if signature not in used: break
            assert time.time() < deadline, 'blockhash did not advance'; time.sleep(0.2)
        self.state['signatures'].append(signature)
        record = {'label': label, 'number': number, 'fee_payer': payer_name, 'expected': expected, 'signature': signature, 'signers': [b58e(k) for k in signers],
                  'bytes': len(raw), 'message_sha256': sha(message), 'raw_base64': base64.b64encode(raw).decode(), 'recent_blockhash': recent['blockhash'],
                  'instructions': [{'program': b58e(p), 'accounts': [[b58e(k), s, w] for k, s, w in m], 'data_hex': d.hex() if len(d) <= 64 else None, 'data_sha256': sha(d), 'data_len': len(d)} for p, m, d in instructions]}
        jwrite(self.e / f'tx/{tag}.json', record)
        sent = self.rpc.call('sendTransaction', [record['raw_base64'], {'encoding': 'base64', 'skipPreflight': True, 'maxRetries': 3}])
        assert sent == signature, f'{label}: RPC returned a different signature'
        status = self.confirm(label, record, recent)
        tx = self.transaction(signature, 'confirmed')
        record.update({'slot': tx['slot'], 'block_time': tx.get('blockTime'), 'fee': tx['meta']['fee'], 'err': tx['meta']['err'], 'status_err': status['err'],
                       'logs': tx['meta'].get('logMessages') or [], 'compute_units': tx['meta'].get('computeUnitsConsumed'), 'inner': inner_instructions(tx)})
        after, raw_accounts = self.snapshot(min_slot=tx['slot'])
        jwrite(self.e / f'snapshots/{tag}.after.json', after); jwrite(self.e / f'tx/{tag}.json', record)
        want = None if expected is None else {'InstructionError': [expected[0], {'Custom': expected[1]}]}
        if not (status['err'] == tx['meta']['err'] == want):
            jwrite(self.e / f'tx/{tag}.unexpected.json', {'expected': want, 'status_error': status['err'], 'transaction_error': tx['meta']['err'], 'slot': tx['slot'], 'fee': tx['meta']['fee'], 'logs': record['logs'][-40:]})
            for line in record['logs'][-30:]: print('  ledger log: ' + line, flush=True)
            raise AssertionError(f'{label}: expected {want}, ledger recorded {tx["meta"]["err"]}; see evidence/tx/{tag}.unexpected.json')
        assert tx['slot'] == status['slot'] and after['slot'] >= tx['slot']
        if expected is not None: unchanged_except_fee(label, before['accounts'], after['accounts'], payer_name, record['fee'])
        self.state['steps'].append({'label': label, 'tag': tag, 'signature': signature, 'slot': tx['slot'], 'fee': record['fee'], 'fee_payer': payer_name, 'expected': expected})
        self.state['last_after'] = after['accounts']; self.save()
        outcome = 'ACCEPTED' if expected is None else f'REJECTED custom={expected[1]} unchanged_except_fee=true'
        print(f'GHOST V46E1 SIGNED {outcome} {label} slot={tx["slot"]} fee={record["fee"]} cu={record["compute_units"]} bytes={len(raw)}', flush=True)
        return record, before['accounts'], after['accounts'], raw_accounts

    def confirm(self, label, record, recent):
        deadline = time.time() + 120
        while time.time() < deadline:
            value = self.rpc.call('getSignatureStatuses', [[record['signature']], {'searchTransactionHistory': True}])['value'][0]
            if value is not None and value.get('confirmationStatus') in ('confirmed', 'finalized'): return value
            time.sleep(0.15)
        diagnosis = {'label': label, 'signature': record['signature'], 'last_valid_block_height': recent['lastValidBlockHeight']}
        try:
            diagnosis['block_height'] = self.rpc.call('getBlockHeight', [{'commitment': 'confirmed'}])
            diagnosis['simulation'] = self.rpc.call('simulateTransaction', [record['raw_base64'], {'encoding': 'base64', 'sigVerify': True, 'commitment': 'confirmed'}])['value']
        except Exception as error:  # diagnostics only
            diagnosis['diagnostic_error'] = str(error)[:400]
        jwrite(self.e / f'tx/{record["number"]:03d}-{label}.dropped.json', diagnosis)
        raise AssertionError(f'{label}: transaction did not confirm within 120 seconds; see the .dropped.json evidence')

    def transaction(self, signature, commitment):
        deadline = time.time() + 60
        while True:
            tx = self.rpc.call('getTransaction', [signature, {'encoding': 'json', 'commitment': commitment, 'maxSupportedTransactionVersion': 0}])
            if tx is not None and tx.get('meta') is not None: return tx
            assert time.time() < deadline, 'transaction record unavailable'; time.sleep(0.2)

    # ----- the program's instructions -----
    def stage_accounts(self, actor_name, payload):
        return [(self.pool, False, False), (b58d(self.keys[actor_name]), True, True), (self.stage_key(actor_name, payload), False, True)]
    def stage(self, label, actor_name, payload, life=32):
        """Open a stage for the payload's digest, valid for `life` slots, and write the payload in 640-byte chunks."""
        digest = hashlib.sha256(payload).digest(); accounts = self.stage_accounts(actor_name, payload); name = self.stage_name(actor_name, payload); self.track(name, accounts[2][0])
        expiry = self.slot('processed') + life
        begin = bytes([7]) + digest + expiry.to_bytes(8, 'little') + len(payload).to_bytes(2, 'little')
        record, b, a, _ = self.submit(f'{label}-begin', [(APP, accounts + [(bytes(32), False, False)], begin)], actor_name)
        rent = self.rent[116 + 4096]; s = a[name]
        assert b[name] is None and s['owner'] == b58e(APP) and s['lamports'] == rent and s['space'] == 4212, f'{label}: stage account'
        assert b[actor_name]['lamports'] - a[actor_name]['lamports'] == rent + record['fee'], f'{label}: stage rent'
        only_changed(label, b, a, {actor_name, name})
        for n, offset in enumerate(range(0, len(payload), CHUNK)):
            chunk = payload[offset:offset + CHUNK]; now = self.slot('processed')
            if now >= expiry - 1: raise SystemExit(f'{label}: the stage expires at slot {expiry} and the ledger is already at slot {now} with {len(payload) - offset} bytes still to write. {self.too_fast()}')
            record, b, a, _ = self.submit(f'{label}-write{n}', [(APP, accounts, bytes([8]) + digest + offset.to_bytes(2, 'little') + chunk)], actor_name)
            assert b[actor_name]['lamports'] - a[actor_name]['lamports'] == record['fee']; only_changed(label, b, a, {actor_name, name})
        stored = base64.b64decode(a[name]['data'])
        assert stored[116:116 + len(payload)] == payload and stored[8:40] == accounts[1][0] and stored[72:104] == digest, f'{label}: staged bytes'
        return expiry
    def cancel(self, label, actor_name, payload):
        name = self.stage_name(actor_name, payload)
        record, b, a, _ = self.submit(f'{label}-cancel', [(APP, self.stage_accounts(actor_name, payload), bytes([9]) + hashlib.sha256(payload).digest())], actor_name)
        assert b[name] is not None and a[name] is None and a[actor_name]['lamports'] - b[actor_name]['lamports'] == self.rent[4212] - record['fee'], f'{label}: stage rent refund'
        only_changed(label, b, a, {actor_name, name})
    def execute(self, i, payload=None, metas=None, actor_name=None):
        """The `execute` instruction of operation i for a payload made during the run: the sealed accounts, and the stage
        this payload's digest names. `metas` and `actor_name` put another wallet in the actor's places."""
        metas = list(self.metas[i] if metas is None else metas)
        if payload is not None: metas[-1] = (self.stage_key(actor_name or ACTOR[i], payload), False, True)
        assert payload is not None, 'every payload of this run was made during the run'
        return (APP, metas, bytes([10]) + hashlib.sha256(payload).digest())

def inner_instructions(tx):
    keys = tx['transaction']['message']['accountKeys']; out = []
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

def only_changed(label, before, after, allowed):
    for name in before:
        if name not in allowed: assert before[name] == after[name], f'{label}: unexpected change in {name}'

def data_of(row): return b'' if row is None else base64.b64decode(row['data'])

# ---------- commands ----------
def cmd_accounts(gate):
    """Rust-exported starting accounts -> the JSON files a local validator loads at genesis."""
    out = gate.g / 'validator-accounts'; out.mkdir()
    for name, a in sorted(gate.genesis.items()):
        assert a['lamports'] >= gate.rent[len(a['data'])], f'{name} would not be rent exempt'
        jwrite(out / f'{name}.json', {'pubkey': a['pubkey'], 'account': {'lamports': a['lamports'], 'data': [base64.b64encode(a['data']).decode(), 'base64'], 'owner': a['owner'], 'executable': False, 'rentEpoch': 18446744073709551615}})
    print(f'GHOST V46E1 GENESIS ACCOUNT FILES WRITTEN count={len(gate.genesis)}')
    for name in ('spp_program', 'token_program', 'amm_program'): print(f'PROGRAM {name} {gate.programs[name]}')

def cmd_ready(gate, port, pid, ticks):
    rpc = Rpc(f'http://127.0.0.1:{int(port)}'); pid = int(pid); ticks = int(ticks); assert ticks in TICKS_ALLOWED; deadline = time.time() + 180
    while True:
        try: os.kill(pid, 0)
        except OSError: raise SystemExit('The local validator process exited during startup; see evidence/validator.stdout.txt and ledger/validator.log')
        try:
            if rpc.call('getHealth', timeout=5) == 'ok' and rpc.call('getSlot', [{'commitment': 'confirmed'}], timeout=5) >= 2: break
        except Exception as error: last = error
        if time.time() > deadline: raise SystemExit(f'Local validator RPC did not become healthy in 180 seconds: {last}')
        time.sleep(0.5)
    gate.rpc = rpc; gate.state.update({'rpc': rpc.url, 'validator_pid': pid, 'ticks_per_slot': ticks}); gate.save()
    identity = {'rpc': rpc.url, 'ticks_per_slot': ticks, 'version': rpc.call('getVersion'), 'genesis_hash': rpc.call('getGenesisHash'), 'validator_identity': rpc.call('getIdentity')['identity'], 'first_slot_seen': gate.slot()}
    core = identity['version'].get('solana-core')
    if core != VALIDATOR_VERSION: raise SystemExit(f'The ledger reports validator version {core}; this gate runs only on the pinned Agave {VALIDATOR_VERSION} validator.')
    if identity['first_slot_seen'] > 200: raise SystemExit(f'The ledger is already at slot {identity["first_slot_seen"]}; this run needs a fresh one.')
    identity['rent'] = {}
    for size, lamports in sorted(gate.rent.items()):
        got = rpc.call('getMinimumBalanceForRentExemption', [size]); identity['rent'][str(size)] = got
        assert got == lamports, f'validator rent for {size} bytes is {got}, fixture expects {lamports}'
    # Equal minimum balances are not enough: SPP 1.0.0 funds each nullifier record with (128 + size) x the FIRST field of
    # the rent sysvar. Read the sysvar itself (see V46B3 FIX1).
    mollusk = (gate.g / 'rent-sysvar.bin').read_bytes(); assert len(mollusk) == 17
    _, (sysvar,) = gate.fetch([RENT_SYSVAR])
    assert sysvar is not None and sysvar['owner'] == SYSVAR_OWNER and len(sysvar['data']) == 17, 'rent sysvar account is missing or malformed'
    per_byte = int.from_bytes(sysvar['data'][:8], 'little')
    identity['rent_sysvar'] = {'address': RENT_SYSVAR, 'hex': sysvar['data'].hex(), 'mollusk_hex': mollusk.hex(), 'first_field': per_byte, 'equals_mollusk': sysvar['data'] == mollusk}
    for size in [11] + sorted(set(gate.rent) - {11}):
        if per_byte * (128 + size) != gate.rent[size]:
            jwrite(gate.e / 'ledger.rejected.json', identity)
            raise SystemExit(f'This validator stores {per_byte} in the first field of the rent sysvar; SPP would fund a {size}-byte account with {per_byte * (128 + size)} lamports where the ledger requires {gate.rent[size]}. Use the pinned Agave {VALIDATOR_VERSION} validator; see evidence/ledger.rejected.json.')
    # The ledger must start from exactly the exported accounts, and nothing else of ours may exist yet.
    names = sorted(gate.genesis)
    _, values = gate.fetch([gate.genesis[n]['pubkey'] for n in names])
    for name, v in zip(names, values):
        g = gate.genesis[name]
        assert v is not None and (v['owner'], v['lamports'], v['executable'], v['data']) == (g['owner'], g['lamports'], False, g['data']), f'genesis account {name} differs on the ledger'
    later = sorted(set(gate.keys) - set(gate.genesis))
    _, absent = gate.fetch([gate.keys[n] for n in later])
    assert absent == [None] * len(later), 'pool, position and nullifier record addresses must not exist on a fresh ledger'
    identity['programs'] = {}; (gate.c / 'ledger-state/programs').mkdir(parents=True)
    for name, path in (('spp_program', 'spp.so'), ('token_program', 'token.so'), ('amm_program', 'sbf/ghost_atomic_cpi_gate.so')):
        elf = (gate.c / path).read_bytes()
        _, (account,) = gate.fetch([gate.programs[name]])
        assert account is not None and account['executable'] and account['owner'] == LOADER_V3 and account['data'][:4] == (2).to_bytes(4, 'little') and len(account['data']) == 36, f'{name}: not an upgradeable-loader program account'
        programdata = b58e(account['data'][4:]); _, (pd,) = gate.fetch([programdata])
        assert pd is not None and pd['owner'] == LOADER_V3 and not pd['executable'] and len(pd['data']) >= 45 and pd['data'][:4] == (3).to_bytes(4, 'little'), f'{name}: unexpected program data account'
        # Deployed at genesis with no usable upgrade authority (Agave 4.3.2 writes "none" as Some(all-zero address)).
        deployed, tag, authority = int.from_bytes(pd['data'][4:12], 'little'), pd['data'][12], pd['data'][13:45]
        assert deployed == 0 and tag in (0, 1) and authority == bytes(32), f'{name}: unexpected genesis deployment slot {deployed} or upgrade authority'
        loaded = pd['data'][45:]
        assert loaded[:len(elf)] == elf and not any(loaded[len(elf):]), f'{name}: ledger program bytes differ from the pinned ELF'
        (gate.c / f'ledger-state/programs/{name}.elf').write_bytes(loaded[:len(elf)])
        identity['programs'][name] = {'address': gate.programs[name], 'loader': account['owner'], 'programdata': programdata, 'upgrade_authority_tag': tag, 'elf_sha256': sha(elf), 'ledger_elf_sha256': sha(loaded[:len(elf)]), 'elf_bytes': len(elf)}
    first, _ = gate.snapshot()
    jwrite(gate.e / 'snapshots/000-genesis.json', first)
    gate.state['genesis_accounts'] = first['accounts']; gate.state['last_after'] = first['accounts']; gate.save()
    jwrite(gate.e / 'ledger.json', identity)
    print(f'GHOST V46E1 LEDGER READY genesis={identity["genesis_hash"]} validator={core} slot={identity["first_slot_seen"]} programs=3 genesis_accounts={len(names)} rent_sysvar_first_field={per_byte}')

def cmd_fund(gate):
    assert not gate.state['steps'], 'funding runs once on a fresh ledger'
    deposits = [l.split(' ') for l in (gate.c / 'reference/deposits.tsv').read_text().splitlines()]; slots = []
    for index, (role, asset, amount) in enumerate(deposits):
        who = ('founder', 'trader')[int(role)]; amount = int(amount)
        if slots:  # each deposit must be the first tree write of its own slot
            deadline = time.time() + 60
            while gate.slot('processed') <= slots[-1]:
                assert time.time() < deadline, 'slot did not advance'; time.sleep(0.1)
        record, b, a, raw = gate.submit(f'deposit-{index}', [read_ix(gate.g / 'ix', f'deposit-{index}')], who)
        slots.append(record['slot'])
        if asset == '0':
            assert a['sol_vault']['lamports'] - b['sol_vault']['lamports'] == amount and b[who]['lamports'] - a[who]['lamports'] == amount + record['fee'], f'deposit {index}: lamports'
            only_changed(f'deposit-{index}', b, a, {who, 'sol_vault', 'tree'})
        else:
            assert token_amount(a['spl_vault']) - token_amount(b['spl_vault']) == amount == token_amount(b[f'{who}_token']) - token_amount(a[f'{who}_token']) and b[who]['lamports'] - a[who]['lamports'] == record['fee'], f'deposit {index}: tokens'
            only_changed(f'deposit-{index}', b, a, {who, f'{who}_token', 'spl_vault', 'tree'})
        assert a['tree']['lamports'] == b['tree']['lamports'], 'a deposit does not pay a tree fee'
    assert len(set(slots)) == 4 and slots == sorted(slots), 'each deposit in its own slot'
    (gate.c / 'ledger-state/tree.funded.bin').write_bytes(raw['tree'])
    print(f'GHOST V46E1 FOUR SIGNED DEPOSITS OF ROUND AMOUNTS ACCEPTED slots={slots[0]}..{slots[-1]} custody_lamports=40000000000 custody_tokens=30000000000')

def cmd_lifecycle(gate, command, first_room):
    c2 = gate.c / 'mollusk-v46d3'; rent = gate.rent; app58 = b58e(APP); spp58 = gate.programs['spp_program']
    unknown = lambda tag: (APP, [], bytes([tag])); le = lambda b: int.from_bytes(b, 'little')
    count = lambda tree: le(tree[T_NEXT:T_NEXT + 8]); root_index = lambda tree: le(tree[T_CURSOR:T_CURSOR + 2])
    def refused(label, instructions, payer, code, index=1):
        record, _, _, _ = gate.submit(label, instructions, payer, (index, code)); return record
    def as_actor(i, actor_name):
        """Operation i's accounts with another wallet in the actor's places (and that wallet's position)."""
        old = b58d(gate.keys[ACTOR[i]]); new = b58d(gate.keys[actor_name]); position = b58d(gate.keys['position' + str(('founder', 'trader').index(actor_name))])
        return [(position, s, w) if n == 1 else ((new, s, w) if k == old else (k, s, w)) for n, (k, s, w) in enumerate(gate.metas[i])]
    amounts = [int(l) for l in (gate.c / 'reference/stranger.tsv').read_text().split()]
    assert len(amounts) == 5 and not (gate.c / 'recovery').exists() and not (gate.c / 'live').exists(), 'the recovery tool and the prover start with nothing'
    assert os.path.isfile(command) and 8 <= int(first_room) <= 400, 'prove command and the room for the first proof'
    gate.state.update({'prove_command': command, 'first_room': int(first_room), 'proofs': [], 'moves': [], 'third_wallet': []}); gate.save()
    # The last write to the tree so far -- the pool's or anybody's: its slot, and the tree account as this driver read it then.
    last = {'slot': gate.state['steps'][-1]['slot'], 'tree': (gate.c / 'ledger-state/tree.funded.bin').read_bytes()}
    # Every spent note leaves a record. The shielded pool numbers them in the order it accepts them.
    queued = [0]; record_data = lambda n: bytes([8]) + n.to_bytes(8, 'little') + bytes(2)
    def third_wallet(when):
        """A wallet that has nothing to do with the pool deposits lamports into the shielded pool: one more leaf and
        one more root in the tree the pool's notes are in. Nobody in the pool can open its note."""
        k = len(gate.state['third_wallet']); amount = amounts[k]
        record, b, a, raw = gate.submit(f'stranger-deposit-{k}', [read_ix(gate.g / 'ix', f'stranger-deposit-{k}')], 'stranger')
        assert a['sol_vault']['lamports'] - b['sol_vault']['lamports'] == amount and b['stranger']['lamports'] - a['stranger']['lamports'] == amount + record['fee'] and a['tree']['lamports'] == b['tree']['lamports'], f'stranger deposit {k}: lamports'
        only_changed(f'stranger-deposit-{k}', b, a, {'stranger', 'sol_vault', 'tree'})
        assert (count(raw['tree']), root_index(raw['tree'])) == (count(last['tree']) + 1, root_index(last['tree']) + 1), f'stranger deposit {k}: one leaf, one root'
        gate.state['third_wallet'].append({'slot': record['slot'], 'leaf': count(raw['tree']) - 1, 'root_index': root_index(raw['tree']), 'amount': amount, 'when': when}); gate.save()
        last.update(slot=record['slot'], tree=raw['tree'])
        print(f'GHOST V46E1 THIRD WALLET DEPOSITED {amount} lamports at slot {record["slot"]}: leaf {count(raw["tree"]) - 1}, root index {root_index(raw["tree"])} ({when})', flush=True)
    def own(k, source):
        """One transaction of a wallet's own: proven now from the read `source`, signed by that wallet alone and sent
        to the shielded pool itself. It spends the wallet's notes and makes notes for the same wallet; the last four
        also pay an amount out to the wallet's public account. No amount of a note is known to this driver."""
        name, who, asset, n_in, n_out, withdraw = gate.moves[k]
        ix = gate.move(k, source)
        named = root_index((gate.c / source / 'tree-account.bin').read_bytes()); now_root = root_index(last['tree'])
        record, b, a, raw = gate.submit(name, [ix], who)
        assert any(l.startswith(f'Program {spp58} invoke [1]') for l in record['logs']) and not any(l.startswith(f'Program {app58} ') for l in record['logs']), f'{name}: the shielded pool alone'
        for j in range(n_in):
            x = a[f'mrecord-{k}-{j}']
            assert b[f'mrecord-{k}-{j}'] is None and x['owner'] == spp58 and x['lamports'] == rent[11] and data_of(x) == record_data(queued[0] + 1 + j), f'{name}: nullifier record {j}'
        queued[0] += n_in
        assert a['tree']['lamports'] - b['tree']['lamports'] == TREE_FEE - n_in * rent[11], f'{name}: tree lamports'
        changed = {who, 'tree'} | {f'mrecord-{k}-{j}' for j in range(n_in)}
        if withdraw == 0:
            assert b[who]['lamports'] - a[who]['lamports'] == record['fee'] + TREE_FEE, f'{name}: wallet lamports'
        elif asset == 0:
            assert b['sol_vault']['lamports'] - a['sol_vault']['lamports'] == withdraw and a[who]['lamports'] - b[who]['lamports'] == withdraw - record['fee'] - TREE_FEE, f'{name}: lamports taken out'
            changed |= {'sol_vault'}
        else:
            assert token_amount(b['spl_vault']) - token_amount(a['spl_vault']) == withdraw == token_amount(a[f'{who}_token']) - token_amount(b[f'{who}_token']) and b[who]['lamports'] - a[who]['lamports'] == record['fee'] + TREE_FEE, f'{name}: tokens taken out'
            changed |= {'spl_vault', f'{who}_token'}
        only_changed(name, b, a, changed)
        assert (count(raw['tree']), root_index(raw['tree'])) == (count(last['tree']) + n_out, now_root + (1 if n_out else 0)), f'{name}: leaves and roots'
        first_leaf = count(last['tree']); last.update(slot=record['slot'], tree=raw['tree'])
        gate.state['moves'][-1]['slot'] = record['slot']; gate.save()
        leaves = f'{first_leaf}..{first_leaf + n_out - 1}' if n_out else 'none'
        print(f'GHOST V46E1 WALLET TRANSACTION EXECUTED {name} wallet={who} slot={record["slot"]} root_named={named} root_then={now_root} notes_spent={n_in} new_leaves={leaves} paid_out={withdraw} nullifier_records={n_in} cu={record["compute_units"]} bytes={record["bytes"]}', flush=True)
    def close_to(label, S):
        now = gate.slot('processed')
        if now > S - 4: raise SystemExit(f'{label}: staging finished at slot {now}, too close to the window that opens at slot {S}. Nothing was settled for this operation. {gate.too_fast()}')
    def tree_alone(label, why):
        """The recovery tool's read of the tree alone, after the last write to it is finalized."""
        report = gate.tree_read(label, last['slot'])
        assert (gate.c / f'recovery/{label}/tree-account.bin').read_bytes() == last['tree'], f'{label}: the tree account the recovery tool read'
        print(f'GHOST V46E1 TREE READ JOINED {why}: leaves={count(last["tree"])} read at finalized slot {report["accounts_read_at_finalized_slot"]} (ledger finalized to {report["ledger_finalized_at_the_join"]} at the join)', flush=True)
    # ---- before any pool exists: the founder makes the two notes bootstrap will take, then needs the tree again ----
    tree_alone('start', 'before the founder funds bootstrap')
    own(0, 'recovery/start'); own(1, 'recovery/start')
    tree_alone('funded', 'before bootstrap')
    settled = []; source = tree_source = 'recovery/funded'
    for i, name in enumerate(NAMES):
        who = ACTOR[i]; ni = INPUTS[i]
        if i:
            # Nothing of this operation is proven before the state it starts from was rebuilt, at finalized commitment,
            # by a process that holds a pool key and no file of the previous actor.
            before = f'{i - 1}-{NAMES[i - 1]}'
            result, report = gate.recover_join(gate.spends[i])
            assert result['version'] == i and len(result['reserve_notes']) == 2 and result['leaves'] == count(last['tree']), f'{name}: recovered state'
            # What the tool read at finalized commitment is what this driver read when the transactions confirmed.
            for kind in ('pool', 'tree'):
                assert (gate.c / f'recovery/{before}/{kind}-account.bin').read_bytes() == (gate.c / f'ledger-state/{kind}.{before}.bin').read_bytes(), f'{before}: the {kind} account the recovery tool read'
            print(f'GHOST V46E1 RECOVERY JOINED before {name}: state version={i} read at finalized slot {report["accounts_read_at_finalized_slot"]} (ledger finalized to {report["ledger_finalized_at_the_join"]} at the join); leaves={result["leaves"]} '
                  f'reserve_leaves={result["reserve_notes"][0]["leaf_index"]},{result["reserve_notes"][1]["leaf_index"]}; its two reserve notes are the ones {name} spends', flush=True)
            source = tree_source = f'recovery/{before}'
            if i in FUNDED:
                # The actor now knows the state. It makes the note this operation will take -- a transaction of its own,
                # proven from this read -- and then needs the tree as it is with that note in it. The state is not
                # recovered a second time: the pool account must be, byte for byte, the one it was recovered from.
                for k in FUNDED[i]: own(k, source)
                tree_alone(f'{before}-funded', f'after {who} funded {name}'); gate.pool_unmoved(f'{before}-funded', before)
                tree_source = f'recovery/{before}-funded'
        named = root_index((gate.c / tree_source / 'tree-account.bin').read_bytes())   # the root every proof made from this read names
        if name == 'remove': third_wallet('after the recovery of version 2, before the proofs of remove')
        if name == 'trader_exit': third_wallet('after the recovery of version 6, before the proof of trader_exit')
        if name == 'remove':
            # ---- a window that passes: the proof is good, the ledger clock refuses it before and after ----
            [(proof, missed)], S, E = gate.proofs_for([('remove_missed', i)], source, tree_source, width=6)
            gate.wait_slot(S - STAGE_AHEAD, 'staging remove_missed'); expiry = gate.stage('remove_missed', who, missed); close_to('remove_missed', S)
            early = refused('remove_missed_before_window', [gate.execute(i, missed)], who, 7106)
            assert early['slot'] < S, f'remove_missed: the before-window attempt landed at slot {early["slot"]}'
            gate.wait_slot(E + 1, 'the window of remove_missed to pass')
            late = refused('remove_missed_after_window', [gate.execute(i, missed)], who, 7106)
            assert E < late['slot'] < expiry, f'remove_missed: the after-window attempt landed at slot {late["slot"]}; the window ended at slot {E} and the stage expires at slot {expiry}'
            gate.cancel('remove_missed', who, missed); gate.fate(proof, 'not settled: its window passed')
            print(f'GHOST V46E1 WINDOW MISSED {proof} window={S}..{E}: refused at slot {early["slot"]} before it and at slot {late["slot"]} after it (custom 7106 both times); the stage was cancelled. The same request is proven again for a new window.', flush=True)
        # ---- the proofs, made now: witness from the recovery tool's output, window chosen now ----
        rival = None
        if name == 'founder_exit':
            # Two proofs for one version: the trader asks to leave at version 5 as well. Only one of them can settle.
            [(rival_proof, rival), (proof, payload)], S, E = gate.proofs_for([('trader_exit_early', 7), (name, i)], source, tree_source)
        else:
            [(proof, payload)], S, E = gate.proofs_for([(name, i)], source, tree_source)
        w = payload[1:1 + WIRE]; field = lambda n: w[256 + 32 * n:288 + 32 * n]
        assert (le(field(16)), le(field(17)), le(field(18))) == (i, S, E), f'{name}: version and window of the statement'
        # ---- before the window: stage what will run inside it ----
        gate.wait_slot(S - STAGE_AHEAD - (SECOND if rival else 0), f'staging {name}')
        expiry = gate.stage(name, who, payload)
        if rival: rival_expiry = gate.stage('trader_exit_early', 'trader', rival)
        close_to(name, S)
        # The payload is complete on the ledger, but its window has not opened: the ledger clock refuses it.
        early = refused(f'{name}_before_window', [gate.execute(i, payload)], who, 7106)
        assert early['slot'] < S, f'{name}: the before-window attempt landed at slot {early["slot"]}'
        if name == 'buy': third_wallet('while the staged proof of buy waits for its window')
        # ---- inside the window ----
        gate.wait_slot(S, f'the window of {name}')
        if rival:
            # The trader's proof is as good as the founder's while the pool is at version 5: its transaction runs the
            # whole operation and is rolled back only by the second instruction.
            twin = refused('trader_exit_early_rollback', [gate.execute(i, rival, as_actor(i, 'trader'), 'trader'), unknown(0)], 'trader', 7100, index=2)
            assert any('GHOST_V46D_CHECKPOINT_WRITTEN version=6 ' in l for l in twin['logs']) and any('GHOST_V46D_RENT_REFUNDED' in l for l in twin['logs']), 'trader_exit_early: the rolled-back transaction did run the operation'
        # The whole operation runs and then a second instruction fails: the transaction rolls back and nothing is kept.
        r = refused(f'{name}_rollback', [gate.execute(i, payload), unknown(0)], who, 7100, index=2)
        assert any(f'GHOST_V46D_CHECKPOINT_WRITTEN version={i + 1} ' in l for l in r['logs']) and any('GHOST_V46D_RENT_REFUNDED' in l for l in r['logs']), f'{name}: the rolled-back transaction did run the operation'
        now_root = root_index(last['tree'])
        record, b, a, raw = gate.submit(name, [gate.execute(i, payload)], who)
        logs = '\n'.join(record['logs'])
        assert S <= record['slot'] <= E and record['slot'] <= expiry, f'{name}: executed at slot {record["slot"]}, outside its window'
        assert all(x in logs for x in ('GHOST_V46D_APPLICATION_PROOF_ACCEPTED', 'GHOST_V46D_CPI_ENTER', 'GHOST_V46D_CPI_RETURNED', f'GHOST_V46D_CHECKPOINT_WRITTEN version={i + 1} ')), f'{name}: program log'
        # State: configuration, version, share supply, state hash and key commitment are what the sealed program wrote
        # under Mollusk in V46D3 for the sealed proofs of the same operation. The reserve notes are this run's.
        stored = data_of(a['pool']); reference = (c2 / f'{i}-{name}.pool.bin').read_bytes()
        assert a['pool']['owner'] == app58 and a['pool']['lamports'] == rent[P_LEN] and len(stored) == P_LEN and stored[:P_ANCHORS] == reference[:P_ANCHORS] and stored[P_KEY:P_NONCE] == reference[P_KEY:P_NONCE], f'{name}: pool state'
        # The checkpoint on the ledger is the one the live statement proves: reserve notes, next key commitment, nonce, ciphertext.
        assert stored[P_ANCHORS:P_KEY] == field(22) + field(23) and stored[P_KEY:P_NONCE] == field(26) and stored[P_NONCE:P_CIPHER] == field(24) and stored[P_CIPHER:P_SLOT] == w[256 + 27 * 32:256 + 34 * 32], f'{name}: checkpoint'
        assert le(stored[P_SLOT:]) == record['slot'], f'{name}: the checkpoint records the slot of its operation'
        for r_ in range(2): assert data_of(a[f'position{r_}']) == (c2 / f'{i}-{name}.position{r_}.bin').read_bytes(), f'{name}: position {r_}'
        created = b[f'position{("founder", "trader").index(who)}'] is None
        for j in range(ni):
            x = a[f'record-{i}-{j}']
            assert b[f'record-{i}-{j}'] is None and x['owner'] == spp58 and x['lamports'] == rent[11] and data_of(x) == record_data(queued[0] + 1 + j), f'{name}: nullifier record {j}'
        queued[0] += ni
        staged = gate.stage_name(who, payload)
        assert b[staged] is not None and a[staged] is None and a['tree']['lamports'] - b['tree']['lamports'] == TREE_FEE - ni * rent[11], f'{name}: stage and tree'
        paid = record['fee'] + TREE_FEE + (rent[P_LEN] if i == 0 else 0) + (rent[80] if created else 0) - rent[4212]
        assert b[who]['lamports'] - a[who]['lamports'] == paid, f'{name}: actor lamports'
        only_changed(name, b, a, {who, 'pool', f'position{("founder", "trader").index(who)}', 'tree', staged} | {f'record-{i}-{j}' for j in range(ni)})
        assert root_index(raw['tree']) == now_root + 1 and count(raw['tree']) > count(last['tree']), f'{name}: one new root'
        first_leaf = count(last['tree']); last.update(slot=record['slot'], tree=raw['tree'])
        (gate.c / f'ledger-state/pool.{i}-{name}.bin').write_bytes(stored)
        gate.fate(proof, 'settled'); settled.append(proof)
        print(f'GHOST V46E1 LEDGER EXECUTED {name} slot={record["slot"]} window={S}..{E} version={i + 1} proof={proof} root_named={named} root_then={now_root} new_leaves={first_leaf}..{count(raw["tree"]) - 1} nullifier_records={ni} cu={record["compute_units"]}', flush=True)
        if rival:
            # The pool is at version 6 now. The trader's proof is still inside its window and its stage is alive: it is
            # refused for the state it was made for, and for nothing else.
            stale = refused('trader_exit_early', [gate.execute(i, rival, as_actor(i, 'trader'), 'trader')], 'trader', 7105)
            assert S <= stale['slot'] <= E and stale['slot'] < rival_expiry, f'trader_exit_early: refused at slot {stale["slot"]}, outside its window or after its stage expired'
            gate.cancel('trader_exit_early', 'trader', rival); gate.fate(rival_proof, 'not settled: the pool had moved to version 6')
            print(f'GHOST V46E1 STALE PROOF REFUSED {rival_proof}: it ran against version 5 at slot {twin["slot"]} (rolled back), founder_exit settled at slot {record["slot"]}, and at slot {stale["slot"]}, inside its window {S}..{E}, it was refused (custom 7105). The trader recovers version 6 and proves again.', flush=True)
        if name == 'bootstrap':
            gate.first_key(); third_wallet('after bootstrap, before the recovery of its state')
        if name == 'sell': third_wallet('after sell, before the recovery of its state')
        # ---- the recovery of the state this operation left: started now, joined before the next proof ----
        (gate.c / f'ledger-state/tree.{i}-{name}.bin').write_bytes(last['tree'])
        gate.recover_start(f'{i}-{name}', last['slot'])
    # ---- the pool is closed ----
    close = lambda r, signer: (APP, [(gate.pool, False, False), (b58d(gate.keys[signer]), True, True), (b58d(gate.keys[f'position{r}']), False, True)], bytes([12]))
    for r_, who in enumerate(('founder', 'trader')):
        record, b, a, _ = gate.submit(f'close_position{r_}', [close(r_, who)], who)
        assert a[f'position{r_}'] is None and a[who]['lamports'] - b[who]['lamports'] == rent[80] - record['fee']; only_changed('close', b, a, {who, f'position{r_}'})
    final = gate.state['last_after']
    assert le(data_of(final['pool'])[232:240]) == 7 and le(data_of(final['pool'])[240:248]) == 0
    # The closed pool is recovered too: no reserve notes are left, and the fees it earned can still be read.
    print('GHOST V46E1 waiting for the last operation to be finalized and recovered', flush=True)
    result, report = gate.recover_join([])
    assert (result['version'], result['share_supply'], result['reserves'][:3], result['leaves']) == (7, 0, [0, 0, 0], count(last['tree'])), 'recovered closed pool'
    for kind in ('pool', 'tree'):
        assert (gate.c / f'recovery/6-trader_exit/{kind}-account.bin').read_bytes() == (gate.c / f'ledger-state/{kind}.6-trader_exit.bin').read_bytes(), f'6-trader_exit: the {kind} account the recovery tool read'
    print(f'GHOST V46E1 RECOVERY JOINED after the last operation: state version=7 read at finalized slot {report["accounts_read_at_finalized_slot"]} (ledger finalized to {report["ledger_finalized_at_the_join"]} at the join); leaves={result["leaves"]}; the pool is closed and has no reserve notes', flush=True)
    # ---- the wallets take their notes out: the founder everything, the trader round amounts ----
    for k in (6, 7, 8, 9): own(k, 'recovery/6-trader_exit')
    assert queued[0] == 36 and final['pool'] == gate.state['last_after']['pool'], 'thirty-six notes were spent, and the closed pool was not touched again'
    tree_alone('end', 'after the withdrawals')
    print('GHOST V46E1 RECOVERY READS MATCHED THE DRIVER states=7 accounts=14 tree_reads=6', flush=True)
    proofs = gate.state['proofs']; moves = gate.state['moves']
    assert len(settled) == 7 and all(p['fate'] is not None for p in proofs) and [p['name'] for p in proofs if p['fate'] == 'settled'] == settled, 'every proof has a fate, and seven settled'
    assert [m['name'] for m in moves] == [m[0] for m in gate.moves] and all(m['slot'] is not None for m in moves), 'the ten transactions of the wallets, in order'
    (gate.c / 'live/executed.tsv').write_text(''.join(f'{i} {n}\n' for i, n in enumerate(settled)))
    late = sum(1 for p in proofs if p['fate'] == 'not used: ready too late')
    print(f'GHOST V46E1 LIVE LIFECYCLE COMPLETE operations=7 pool_version=7 shares=0 proofs_made={len(proofs)} settled=7 window_passed=1 stale=1 ready_too_late={late} third_wallet_deposits={len(gate.state["third_wallet"])} wallet_transactions={len(moves)} transactions={len(gate.state["steps"])}')

def cmd_finalize(gate):
    steps = gate.state['steps']; last = max(s['slot'] for s in steps); deadline = time.time() + 600
    print(f'GHOST V46E1 waiting for slot {last} to be finalized', flush=True)
    while gate.slot('finalized') < last:
        assert time.time() < deadline, 'ledger did not finalize the last transaction in 600 seconds'; time.sleep(0.5)
    final, raw = gate.snapshot('finalized', last)
    assert final['accounts'] == gate.state['last_after'], 'finalized state differs from the confirmed state'
    jwrite(gate.e / 'snapshots/999-final.json', final); (gate.c / 'ledger-state/tree.final.bin').write_bytes(raw['tree'])
    finalized = []
    for s in steps:
        tx = gate.transaction(s['signature'], 'finalized')
        want = None if s['expected'] is None else {'InstructionError': [s['expected'][0], {'Custom': s['expected'][1]}]}
        assert (tx['slot'], tx['meta']['fee'], tx['meta']['err']) == (s['slot'], s['fee'], want), f'{s["label"]}: finalized record differs'
        assert tx.get('blockTime') is None or 1_700_000_000 < tx['blockTime'] < EXPIRY
        finalized.append({'label': s['label'], 'signature': s['signature'], 'slot': tx['slot'], 'fee': tx['meta']['fee'], 'err': tx['meta']['err'], 'block_time': tx.get('blockTime')})
    ledger = json.loads((gate.e / 'ledger.json').read_text())
    for name, p in ledger['programs'].items():
        _, (account,) = gate.fetch([p['programdata']], 'finalized')
        assert sha(account['data'][45:][:p['elf_bytes']]) == p['elf_sha256'], f'{name} changed during the run'
    g, a = gate.state['genesis_accounts'], final['accounts']; fees = sum(s['fee'] for s in steps)
    lamports = lambda rows: sum(r['lamports'] for r in rows.values() if r is not None)
    assert lamports(g) - lamports(a) == fees, 'lamports are not conserved after signature fees'
    assert all(a[n] is None for n in a if n.startswith('stage-')) and a['position0'] is None and a['position1'] is None
    jwrite(gate.e / 'finalized.json', {'finalized_slot_at_least': last, 'transactions': finalized, 'total_fees': fees, 'genesis_lamports': lamports(g), 'final_lamports': lamports(a)})
    print(f'GHOST V46E1 FINALIZED LEDGER MATCHED transactions={len(steps)} fees={fees}')

if __name__ == '__main__':
    gate = Gate(sys.argv[1]); command = sys.argv[2]
    {'accounts': cmd_accounts, 'ready': cmd_ready, 'fund': cmd_fund, 'lifecycle': cmd_lifecycle, 'finalize': cmd_finalize}[command](gate, *sys.argv[3:])
V46E1_DRIVER_PY
cat > "$C/recover.py" <<'V46E1_RECOVER_PY'
"""V46E1 recovery tool: rebuilds everything the next pool operation needs from the pool's side, starting with a pool
key and a ledger. TEST ONLY: loopback RPC, synthetic test keys. Never deploy.

It is a separate program. It shares no code with the driver, the checker or the Rust phases and reads none of the
sealed fixtures. It acts for every holder that has a directory under recovery/holders/, each from that directory
only:
  away       holds the key of version 1 and nothing else, and its directory is never written to: every run is a
             cold start, as after the loss of everything but one old key;
  any other  keeps its key current (the older key is overwritten) and a journal of the tree's leaves, and reads
             from the ledger only what its journal lacks.

What a recovery does, at finalized commitment:
  1. reads the pool account and the tree account in one request;
  2. moves a pool key forward to the pool's version and checks it against the commitment the account stores;
  3. decrypts the checkpoint and accepts it only if it opens the stored state hash and both reserve commitments;
  4. collects the tree's leaves from the ledger's transaction history: every event of the shielded pool whose
     direct parent is a deposit or a transact of the shielded pool, placed by the leaf index the event states;
  5. accepts the leaves only if they are contiguous, as many as the tree account counts, and hash to the root the
     tree account holds; then finds the two reserve notes among them, builds their Merkle paths, and checks that
     their nullifier records do not exist yet.
For the holder that was away it then rehearses the same recovery under one fault at a time (wrong, stale and
missing keys; damaged, forged and stale journals; a source that omits, repeats or reorders transactions; events
that are not the shielded pool's own; transactions that failed or are newer than the account read; stale or
altered accounts) and records which of them it refuses. Nothing is trusted because of where it came from: every
input is checked against the two accounts, and the accounts are checked against the key.

With a fifth argument `tree` it reads the tree alone: for a wallet that needs the leaves and the root before any
pool exists. The leaves are collected and authenticated in the same way; no key is used and nothing is rehearsed.

Usage: recover.py <candidate> <rpc url> <label> <slot that must be finalized first> [tree]
Standard library only. It is the tool of V46D4 with two changes: the tree-only read, and a rehearsal that puts its
faults into the pool's latest operation -- in this run other wallets write to the tree after it.
"""
import base64, hashlib, json, os, sys, time, urllib.request
from pathlib import Path

# ---------- this test deployment ----------
APP = bytes([80]) * 32; BASE = bytes([66]) * 32; SYSTEM = bytes(32)
POOL_SEED = b'ghost-v46d-private-pool'
ALPHABET = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz'
def b58e(b):
    n = int.from_bytes(b, 'big'); s = ''
    while n: n, r = divmod(n, 58); s = ALPHABET[r] + s
    return '1' * (len(b) - len(b.lstrip(b'\0'))) + s
def b58d(s):
    n = 0
    for ch in s: n = n * 58 + ALPHABET.index(ch)
    return b'\0' * (len(s) - len(s.lstrip('1'))) + n.to_bytes((n.bit_length() + 7) // 8, 'big')
SPP = b58d('ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW'); assert len(SPP) == 32
# Shielded pool instruction tags (pinned program): event self-CPI, deposit, transact, and the writers this tool cannot read.
EMIT_EVENT, DEPOSIT, TRANSACT = 14, 15, 16; OTHER_WRITERS = {17, 18, 19, 20, 21}
# Tree account of the pinned program: leaf count, current root, cursor and length of the root history, the history itself.
T_LEN, T_NEXT, T_ROOT, T_CURSOR, T_HISTORY_LEN, T_CAPACITY, T_HEIGHT, T_HISTORY = 40080, 72, 80, 112, 114, 116, 118, 1152
HEIGHT = 32; HISTORY = 500
# Pool account of revision 3.
P_LEN, P_KEY, P_NONCE, P_CIPHER, P_SLOT = 640, 344, 376, 408, 632

class Refused(Exception):
    """The recovery stops and returns nothing. The message says which check failed."""

# ---------- program addresses ----------
P25519 = 2 ** 255 - 19; D25519 = -121665 * pow(121666, P25519 - 2, P25519) % P25519
def on_curve(b):
    y = int.from_bytes(b, 'little') & ((1 << 255) - 1)
    if y >= P25519: return False
    x2 = (y * y - 1) * pow(D25519 * y * y + 1, P25519 - 2, P25519) % P25519
    if x2 == 0: return True
    x = pow(x2, (P25519 + 3) // 8, P25519)
    if (x * x - x2) % P25519: x = x * pow(2, (P25519 - 1) // 4, P25519) % P25519
    return (x * x - x2) % P25519 == 0
def pda(seeds, program):
    for bump in range(255, -1, -1):
        h = hashlib.sha256(b''.join(seeds) + bytes([bump]) + program + b'ProgramDerivedAddress').digest()
        if not on_curve(h): return h
    raise AssertionError('no program address')
POOL = pda([POOL_SEED, BASE, b'\0'], APP); TREE = pda([b'tree', (0).to_bytes(2, 'little')], SPP)

# ---------- Poseidon over BN254 (x^5, the parameters of circom) ----------
R = 21888242871839275222246405745257275088548364400416034343698204186575808495617
PARTIAL_ROUNDS = {2: 56, 3: 57, 4: 56, 5: 60, 6: 60, 7: 63, 8: 64, 9: 63, 10: 60, 11: 66}
_parameters = {}
def parameters(t):
    """Round constants and MDS matrix for width t from the Grain LFSR of the Poseidon reference generator."""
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
_hashed = {}
def poseidon(*inputs):
    if inputs in _hashed: return _hashed[inputs]
    t = len(inputs) + 1; full, partial, c, m = parameters(t)
    if not all(0 <= x < R for x in inputs): raise Refused('a value is not a field element')
    s = [0, *inputs]
    for r in range(full + partial):
        s = [(x + c[r * t + i]) % R for i, x in enumerate(s)]
        if r < full // 2 or r >= full // 2 + partial: s = [pow(x, 5, R) for x in s]
        else: s[0] = pow(s[0], 5, R)
        s = [sum(m[i][j] * s[j] for j in range(t)) % R for i in range(t)]
    _hashed[inputs] = s[0]; return s[0]
assert poseidon(1, 2) == 0x115cc0f5e7d690413df64c6b9662e9cf2a3617f2743245519e19607a4417189a, 'Poseidon self-test'
ZERO_NULLIFIER_PUBKEY = poseidon(0)
be = lambda b: int.from_bytes(b, 'big'); le = lambda b: int.from_bytes(b, 'little'); h32 = lambda v: v.to_bytes(32, 'big').hex()
def hash_bytes(b):
    chunks = [be(b[i:i + 31]) for i in range(0, len(b), 31)]; acc = chunks[0]
    for x in chunks[1:]: acc = poseidon(acc, x)
    return acc

# ---------- the rule of CHECKPOINT.md ----------
def key_commitment(k): return poseidon(0x47484f53544c504b, k)
def next_pool_key(k): return poseidon(0x47484f53544c504e, k)
def pad(k, nonce, i): return poseidon(0x47484f53544c5045, k, nonce, i)
def state_hash(config, x, supply, version, salt, key): return poseidon(0x47484f53544c5053, poseidon(0x47484f53544c5043, 47, *config), *x, supply, version, salt, key)
def reserve_note(mint, amount, blinding):
    """Commitment and nullifier of a default-ring note of the pool address: zero nullifier secret, tree 0, no data."""
    owner = poseidon(hash_bytes(b'\x53' + POOL), ZERO_NULLIFIER_PUBKEY)
    commitment = poseidon(3, 0, hash_bytes(mint), amount, 0, poseidon(0, 0), poseidon(owner, blinding))
    return commitment, poseidon(commitment, blinding, 0)

# ---------- the Merkle tree of the shielded pool: height 32, Poseidon of two children, zero leaves ----------
ZERO = [0]
for _ in range(HEIGHT): ZERO.append(poseidon(ZERO[-1], ZERO[-1]))
def node(a, b): return poseidon(a, b)
def levels(leaves):
    out = [list(leaves)]
    for h in range(HEIGHT):
        cur = out[-1]; out.append([node(cur[2 * k], cur[2 * k + 1] if 2 * k + 1 < len(cur) else ZERO[h]) for k in range((len(cur) + 1) // 2)])
    return out
def root_of(lv): return lv[HEIGHT][0] if lv[HEIGHT] else ZERO[HEIGHT]
def path_of(lv, index): return [lv[h][(index >> h) ^ 1] if (index >> h) ^ 1 < len(lv[h]) else ZERO[h] for h in range(HEIGHT)]
def climb(leaf, index, path):
    for h, sibling in enumerate(path): leaf = node(sibling, leaf) if (index >> h) & 1 else node(leaf, sibling)
    return leaf

# ---------- loopback JSON-RPC ----------
PAGE = 1000   # signatures per request; the most the source returns
READS = 12    # how often the accounts and the history are read until the two agree
class Rpc:
    def __init__(self, url):
        assert url.startswith('http://127.0.0.1:'), 'loopback only'
        self.url = url; self.n = 0; self.calls = {}; self.opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
    def call(self, method, params):
        self.n += 1; self.calls[method] = self.calls.get(method, 0) + 1
        body = json.dumps({'jsonrpc': '2.0', 'id': self.n, 'method': method, 'params': params}).encode()
        with self.opener.open(urllib.request.Request(self.url, data=body, headers={'Content-Type': 'application/json'}), timeout=60) as r: reply = json.loads(r.read())
        if reply.get('error') is not None: raise Refused(f'the ledger source answered {method} with an error: {json.dumps(reply["error"])[:200]}')
        return reply['result']
    def accounts(self, keys):
        r = self.call('getMultipleAccounts', [[b58e(k) for k in keys], {'encoding': 'base64', 'commitment': 'finalized'}])
        return r['context']['slot'], [None if v is None else {'owner': b58d(v['owner']), 'lamports': v['lamports'], 'data': base64.b64decode(v['data'][0])} for v in r['value']]
    def signatures(self, until=None):
        """Finalized signatures that name the tree, oldest first, newer than `until` when one is given. The source
        lists them newest first, a page at a time; a page that is not full is the last one."""
        out = []; before = None
        while True:
            config = {'commitment': 'finalized', 'limit': PAGE}
            if before: config['before'] = before
            if until: config['until'] = until
            page = self.call('getSignaturesForAddress', [b58e(TREE), config]); out += page
            if len(page) < PAGE: break
            before = page[-1]['signature']
        return list(reversed(out))
    def transaction(self, signature):
        tx = self.call('getTransaction', [signature, {'encoding': 'json', 'commitment': 'finalized', 'maxSupportedTransactionVersion': 0}])
        if tx is None or tx.get('meta') is None: raise Refused('the ledger source lists a transaction it cannot return')
        return tx

# ---------- leaves from one transaction ----------
def u32(d, p): return int.from_bytes(d[p:p + 4], 'little')
def transact_outputs(d):
    """Output commitments, in tree-append order, from the data of a shielded pool transact instruction (after its tag)."""
    p = 8 + 33 + 16; n = d[p]; p += 1
    for _ in range(n):
        kind = d[p]
        if kind > 3: raise Refused('transact data: unknown interface transfer')
        p += 9 + (1 if kind >= 2 else 0)
    for _ in range(2):
        if d[p] > 1: raise Refused('transact data: malformed option')
        p += 1 + 32 * d[p]
    n = d[p]; p += 1; out = []
    for _ in range(n):
        out.append(bytes(d[p:p + 32])); p += 32
        if d[p] > 1: raise Refused('transact data: unknown owner tag')
        p += 1 + (32 if d[p] == 0 else 1)
        if d[p] > 1: raise Refused('transact data: malformed option')
        p += 1 + ((2 + int.from_bytes(d[p + 1:p + 3], 'little')) if d[p] else 0)
    if p > len(d) or any(len(x) != 32 for x in out): raise Refused('transact data: truncated')
    return out
def deposit_event(d):
    """(output tree, first leaf index, commitments) from the event a deposit emits (after the two tag bytes)."""
    p = 4 + 72 * u32(d, 0); n = u32(d, p); p += 4; out = []
    for _ in range(n):
        out.append(bytes(d[p + 32:p + 64])); p += 68 + u32(d, p + 64)
    if u32(d, p) != 0: raise Refused('deposit event: messages are not read by this tool')
    p += 4 + 33 + 16; first = int.from_bytes(d[p:p + 8], 'little'); tree = bytes(d[p + 8:p + 40])
    if p + 40 > len(d) or any(len(x) != 32 for x in out): raise Refused('deposit event: truncated')
    return tree, first, out
def transact_event(d):
    """(output tree, first leaf index) from the event a transact emits (after the two tag bytes)."""
    p = 4 + 40 * u32(d, 0)
    if p + 40 > len(d): raise Refused('transact event: truncated')
    return bytes(d[p:p + 32]), int.from_bytes(d[p + 32:p + 40], 'little')
def entries_of(tx):
    """Leaf runs this finalized transaction appended to the tree: [(first leaf index, [commitment, ...])]. A failed
    transaction appended nothing. An event counts only if its direct parent is a deposit or a transact of the
    shielded pool itself. A record that cannot be read is refused: it is never skipped."""
    try: return read_entries(tx)
    except (IndexError, KeyError, TypeError, ValueError): raise Refused('a transaction record this tool cannot read')
def read_entries(tx):
    if tx['meta'].get('err') is not None: return []
    message = tx['transaction']['message']; keys = list(message['accountKeys'])
    loaded = tx['meta'].get('loadedAddresses') or {}; keys += list(loaded.get('writable', [])) + list(loaded.get('readonly', []))
    inner = {g['index']: g['instructions'] for g in tx['meta'].get('innerInstructions') or []}; spp = b58e(SPP); out = []
    for top, outer in enumerate(message['instructions']):
        flat = [(1, keys[outer['programIdIndex']], b58d(outer['data']))]
        for ix in inner.get(top, []):
            if ix.get('stackHeight') is None: raise Refused('the ledger source does not report stack heights')
            flat.append((ix['stackHeight'], keys[ix['programIdIndex']], b58d(ix['data'])))
        writers = [k for k, (_, program, data) in enumerate(flat) if program == spp and data and data[0] in {DEPOSIT, TRANSACT} | OTHER_WRITERS]
        events = {}
        for k, (height, program, data) in enumerate(flat):
            if program != spp or len(data) < 2 or data[0] != EMIT_EVENT: continue
            parent = next((j for j in range(k - 1, -1, -1) if flat[j][0] == height - 1), None)
            if parent in writers: events.setdefault(parent, []).append(data)
        for w in writers:
            tag = flat[w][2][0]
            if tag in OTHER_WRITERS: raise Refused(f'the tree was written by a shielded pool instruction this tool does not read (tag {tag})')
            if len(events.get(w, [])) != 1: raise Refused('a shielded pool instruction without exactly one event of its own')
            event = events[w][0]
            if tag == DEPOSIT and event[1] == 1: tree, first, leaves = deposit_event(event[2:])
            elif tag == TRANSACT and event[1] == 2: tree, first = transact_event(event[2:]); leaves = transact_outputs(flat[w][2][1:])
            else: raise Refused('an event of a kind its instruction does not emit')
            if tree == TREE and leaves: out.append((first, leaves))
    return out

# ---------- the leaf set, authenticated against the tree account ----------
def tree_view(account):
    if account is None or account['owner'] != SPP or len(account['data']) != T_LEN: raise Refused('the tree account is missing or is not the shielded pool tree')
    d = account['data']; cursor = int.from_bytes(d[T_CURSOR:T_CURSOR + 2], 'little')
    if int.from_bytes(d[T_CAPACITY:T_CAPACITY + 2], 'little') != HISTORY or d[T_HEIGHT] != HEIGHT or cursor >= HISTORY: raise Refused('the tree account does not have the layout of the pinned program')
    view = {'leaves': le(d[T_NEXT:T_NEXT + 8]), 'root': be(d[T_ROOT:T_ROOT + 32]), 'root_index': cursor}
    if d[T_HISTORY + 32 * cursor:T_HISTORY + 32 * cursor + 32] != d[T_ROOT:T_ROOT + 32]: raise Refused('the tree account root is not the current entry of its root history')
    return view
def assemble(entries, view):
    """Leaves in index order from (first, [leaf...]) runs. Exact repeats are harmless; anything else that does not
    add up to the tree account's count and root is refused."""
    placed = {}
    for first, leaves in entries:
        for offset, leaf in enumerate(leaves):
            if placed.setdefault(first + offset, leaf) != leaf: raise Refused('two different leaves claim one index')
    if sorted(placed) != list(range(len(placed))): raise Refused('the leaf indices are not contiguous from zero')
    if len(placed) != view['leaves']: raise Refused(f'{len(placed)} leaves were collected but the tree account counts {view["leaves"]}')
    leaves = [be(placed[i]) for i in range(len(placed))]
    if any(x >= R for x in leaves): raise Refused('a leaf is not a field element')
    lv = levels(leaves)
    if root_of(lv) != view['root']: raise Refused('the collected leaves do not hash to the root the tree account holds')
    return leaves, lv

# ---------- the pool account, a key, the checkpoint ----------
def pool_view(account):
    if account is None or account['owner'] != APP or len(account['data']) != P_LEN or account['data'][:8] != b'GDRPOOL3': raise Refused('the pool account is missing or is not a revision 3 pool')
    d = account['data']; f = lambda a: le(d[a:a + 32]); config = [f(8 + 32 * i) for i in range(7)]
    limbs = lambda a, b: a.to_bytes(32, 'little')[:16] + b.to_bytes(32, 'little')[:16]
    if any(c >= 2 ** 128 for c in config[:6]) or limbs(config[0], config[1]) != POOL or limbs(config[2], config[3]) != BASE or limbs(config[4], config[5]) != APP: raise Refused('the pool account names another pool, mint or program')
    return {'config': config, 'version': le(d[232:240]), 'supply': le(d[240:248]), 'state_hash': f(248), 'anchors': [f(280), f(312)], 'key_commitment': f(P_KEY), 'nonce': f(P_NONCE),
            'cipher': [f(P_CIPHER + 32 * i) for i in range(7)], 'slot': le(d[P_SLOT:P_LEN])}
def forward(pool, held):
    """Moves a held (version, key) to the pool's version. A key cannot be moved backwards, and one that does not
    arrive at the stored commitment after exactly the missing steps is not this pool's key."""
    if held is None: raise Refused('no pool key')
    version, k = held
    if not (1 <= version and 0 < k < R): raise Refused('the held pool key is malformed')
    if version > pool['version']: raise Refused('the held pool key is of a later version than the pool; a key cannot be moved backwards')
    for _ in range(pool['version'] - version): k = next_pool_key(k)
    if key_commitment(k) != pool['key_commitment']: raise Refused('the held pool key does not lead to the commitment the pool account stores')
    return k, pool['version'] - version
def open_checkpoint(pool, k):
    m = [(c - pad(k, pool['nonce'], i)) % R for i, c in enumerate(pool['cipher'])]; x = m[:4]
    if any(v >= 2 ** 64 for v in x) or x[1] + x[2] >= 2 ** 64: raise Refused('the checkpoint does not decrypt to reserves')
    if state_hash(pool['config'], x, pool['supply'], pool['version'], m[4], pool['key_commitment']) != pool['state_hash']: raise Refused('the decrypted checkpoint does not open the state hash the pool account stores')
    if pool['supply'] == 0:
        if m[5] or m[6] or x[:3] != [0, 0, 0] or pool['anchors'] != [0, 0]: raise Refused('a closed pool with reserves or reserve notes')
        return x, m[4], []
    notes = []
    for j, (mint, amount) in enumerate(((BASE, x[0]), (SYSTEM, x[1] + x[2]))):
        commitment, nullifier = reserve_note(mint, amount, m[5 + j])
        if commitment != pool['anchors'][j]: raise Refused('the decrypted checkpoint does not open a reserve commitment the pool account stores')
        notes.append({'asset': 'base' if j == 0 else 'SOL', 'amount': amount, 'blinding': m[5 + j], 'commitment': commitment, 'nullifier': nullifier})
    return x, m[4], notes

def recover(pool_account, tree_account, held, entries, spent=lambda nullifier: False):
    """The whole recovery from its four inputs. Returns the result or raises Refused."""
    pool = pool_view(pool_account); view = tree_view(tree_account)
    k, steps = forward(pool, held)
    reserves, salt, notes = open_checkpoint(pool, k)
    leaves, lv = assemble(entries, view)
    for n in notes:
        where = [i for i, leaf in enumerate(leaves) if leaf == n['commitment']]
        if len(where) != 1: raise Refused('a reserve note is not exactly one leaf of the tree')
        n['leaf_index'] = where[0]; n['path'] = path_of(lv, where[0])
        if climb(n['commitment'], where[0], n['path']) != view['root']: raise Refused('a Merkle path does not lead to the root')
        if spent(n['nullifier']): raise Refused('a reserve note of this checkpoint is already spent: the pool account read is stale')
    return {'pool': POOL.hex(), 'tree': TREE.hex(), 'version': pool['version'], 'share_supply': pool['supply'], 'state_hash': h32(pool['state_hash']),
            'key_commitment': h32(pool['key_commitment']), 'pool_key': h32(k), 'key_steps': steps, 'reserves': reserves, 'state_salt': h32(salt),
            'reserve_notes': [{'asset': n['asset'], 'amount': n['amount'], 'blinding': h32(n['blinding']), 'commitment': h32(n['commitment']), 'nullifier': h32(n['nullifier']),
                               'leaf_index': n['leaf_index'], 'path': [h32(x) for x in n['path']]} for n in notes],
            'leaves': len(leaves), 'root': h32(view['root']), 'root_index': view['root_index'], 'leaf_hashes': [h32(x) for x in leaves]}

# ---------- what a holder keeps: one key file, and (a follower) one leaf journal ----------
def read_key(path):
    """(version, key) from a key file, or None if there is no usable one."""
    try: version, text = path.read_text().split(); return int(version), int(text, 16)
    except (OSError, ValueError): return None
def replace(path, text):
    """The file is replaced in one step: after a crash it holds the old content or the new one, never half of it."""
    fresh = path.with_name(path.name + '.new'); fresh.write_text(text); os.replace(fresh, path)
JOURNAL_HEAD = 'GHOST-LEAF-JOURNAL 1 ' + TREE.hex()
def journal_text(rows): return '\n'.join([JOURNAL_HEAD] + [f'{first} {slot} {signature} ' + ','.join(leaf.hex() for leaf in leaves) for first, slot, signature, leaves in rows]) + '\n'
def parse_journal(text):
    """Rows (first leaf, slot, signature, [leaf...]) of a journal, or None if it is not one. Its content is not trusted."""
    lines = text.split('\n')
    if not lines or lines[0] != JOURNAL_HEAD or lines[-1] != '': return None
    rows = []
    try:
        for line in lines[1:-1]:
            first, slot, signature, leaves = line.split(' '); leaves = [bytes.fromhex(x) for x in leaves.split(',')]
            if any(len(x) != 32 for x in leaves): return None
            rows.append((int(first), int(slot), signature, leaves))
    except ValueError: return None
    return rows

def digest(result):
    """Of what was recovered, not of how: the number of key steps taken is left out."""
    return hashlib.sha256(json.dumps({k: v for k, v in result.items() if k != 'key_steps'}, sort_keys=True, separators=(',', ':')).encode()).hexdigest()
def attempt(f):
    try: r = f(); return {'outcome': 'recovered', 'sha256': digest(r)}, r
    except Refused as why: return {'outcome': 'refused', 'reason': str(why)}, None
def leaf_runs(fetched, context):
    """Journal rows (first leaf, slot, signature, [leaf...]) from finalized transactions [(slot, signature, record)].
    Only what the account read at slot `context` covers: a transaction after it is not part of that state."""
    return [(first, slot, signature, leaves) for slot, signature, tx in fetched if slot <= context for first, leaves in entries_of(tx)]
runs = lambda rows: [(first, leaves) for first, _, _, leaves in rows]

def rehearse(pool_account, tree_account, context, held, fetched, spent, previous_pool, previous_tree):
    """The recovery, and the same recovery with one fault at a time. Nothing here reads the ledger except `spent`.
    Returns the verdict, the result, and for every fault whether the result is the same or the recovery is refused."""
    verdict, result = attempt(lambda: recover(pool_account, tree_account, held, runs(leaf_runs(fetched, context)), spent))
    if result is None: return verdict, None, {}
    cold = leaf_runs(fetched, context); k = int(result['pool_key'], 16); version = result['version']
    wrong = k ^ (1 << 97)
    # The key of the version before this one, from the held key (which is that old or older).
    earlier = (version - 1, held[1]) if version - 1 >= held[0] else None
    for _ in range(version - 1 - held[0]): earlier = (earlier[0], next_pool_key(earlier[1]))
    # Altered accounts: one bit, one field, or another owner.
    put = lambda account, at, value: {**account, 'data': account['data'][:at] + value + account['data'][at + len(value):]}
    poke = lambda account, at: put(account, at, bytes([account['data'][at] ^ 1]))
    number = lambda account, at, change: put(account, at, (le(account['data'][at:at + 8]) + change).to_bytes(8, 'little'))
    changed_bit = poke(pool_account, P_CIPHER + 40)
    # The tree account one state earlier, and how many leaves it counts.
    stale_tree = {**tree_account, 'data': previous_tree} if previous_tree is not None else None
    older = None if previous_tree is None else le(previous_tree[T_NEXT:T_NEXT + 8])
    cursor = T_HISTORY + 32 * int.from_bytes(tree_account['data'][T_CURSOR:T_CURSOR + 2], 'little')
    # One leaf with its lowest bit changed: still a field element, no longer the leaf.
    forged = lambda rows, at: rows[:at] + [(rows[at][0], rows[at][1], rows[at][2], [rows[at][3][0][:31] + bytes([rows[at][3][0][31] ^ 1])] + rows[at][3][1:])] + rows[at + 1:]
    last = len(cold) - 1; mid = len(cold) // 2; count = sum(len(r[3]) for r in cold)
    plain = lambda key=held, entries=None, pool=pool_account, tree=tree_account: attempt(lambda: recover(pool, tree, key, runs(cold) if entries is None else entries))[0]
    def with_journal(rows):
        """A journal is tried first, completed with whatever the source lists after the journal's last signature
        (everything, if the source does not know that signature). If the result does not authenticate, the journal
        is thrown away and the source is read in full."""
        if rows is None: v, r = {'outcome': 'refused', 'reason': 'not a journal'}, None
        else:
            known = [s for _, _, s, _ in cold]; tail = rows[-1][2] if rows else None
            newer = cold[known.index(tail) + 1:] if tail in known else cold
            v, r = attempt(lambda: recover(pool_account, tree_account, held, runs(rows + newer)))
        if r is not None: return {'journal': 'accepted', **v}
        return {'journal': 'rejected', 'journal_refusal': v['reason'], **plain()}
    def first_good(stores):
        refusals = []
        for name, key in stores:
            v = plain(key)
            if v['outcome'] == 'recovered': return {'key_store_used': name, 'key_stores_refused': refusals, **v}
            refusals.append(name)
        return {'outcome': 'refused', 'reason': 'no key store holds a key of this pool', 'key_stores_refused': refusals}
    covered = [f for f in fetched if f[0] <= context]
    # The transaction the faults below are put into: the latest one in which the shielded pool spent notes, which is
    # the pool's latest operation. Other wallets may have written to the tree after it.
    def spends(tx):
        keys = tx['transaction']['message']['accountKeys']
        return any(keys[ix['programIdIndex']] == b58e(SPP) and b58d(ix['data'])[:1] == bytes([TRANSACT]) for g in tx['meta'].get('innerInstructions') or [] for ix in g['instructions'])
    at = max(n for n, f in enumerate(covered) if spends(f[2]))
    def with_transaction(change):
        """The source's history with the pool's latest operation altered by `change`, read again from the transactions."""
        slot, signature, tx = covered[at]; tx = json.loads(json.dumps(tx)); change(tx)
        return attempt(lambda: recover(pool_account, tree_account, held, runs(leaf_runs(covered[:at] + [(slot, signature, tx)] + covered[at + 1:], context))))[0]
    def one_more(slot, err):
        """The source's history and one more transaction at `slot`, ending with `err`: a copy of the pool's latest
        operation (its own leaves are exact repeats) to which a deposit is added that claims the next leaf."""
        tx = json.loads(json.dumps(covered[at][2])); tx['slot'] = slot; tx['meta']['err'] = err
        add_instruction(tx, SPP, bytes([DEPOSIT]), [(2, SPP, event)])
        return attempt(lambda: recover(pool_account, tree_account, held, runs(leaf_runs(covered + [(slot, 'one more', tx)], context))))[0]
    # ----- transactions with something added or changed -----
    # An event as the shielded pool emits it for a deposit of one leaf, claiming the next free index; and the same
    # event for another tree.
    event = bytes([EMIT_EVENT, 1]) + (0).to_bytes(4, 'little') + (1).to_bytes(4, 'little') + bytes(32) + bytes([5]) * 32 + (0).to_bytes(4, 'little') + (0).to_bytes(4, 'little') + bytes(33 + 16) + count.to_bytes(8, 'little') + TREE + (0).to_bytes(4, 'little')
    elsewhere = event[:-36] + bytes([TREE[0] ^ 1]) + TREE[1:] + event[-4:]
    def add_instruction(tx, program, data, inner):
        """Appends one top-level instruction of `program` and, under it, the inner instructions (stack height, program, data)."""
        message = tx['transaction']['message']; keys = message['accountKeys']
        def index(key):
            if b58e(key) not in keys: keys.append(b58e(key))
            return keys.index(b58e(key))
        message['instructions'].append({'programIdIndex': index(program), 'accounts': [], 'data': b58e(data), 'stackHeight': 1})
        tx['meta'].setdefault('innerInstructions', []); tx['meta']['innerInstructions'] = list(tx['meta']['innerInstructions'] or [])
        if inner: tx['meta']['innerInstructions'].append({'index': len(message['instructions']) - 1, 'instructions': [{'programIdIndex': index(pr), 'accounts': [], 'data': b58e(d), 'stackHeight': h} for h, pr, d in inner]})
    def beside_the_event(make):
        """Changes that transaction right after the event of its shielded pool instruction: `make` gets that
        event's inner instruction and returns the one to insert."""
        def change(tx):
            keys = tx['transaction']['message']['accountKeys']
            for g in tx['meta']['innerInstructions']:
                for at, ix in enumerate(g['instructions']):
                    if keys[ix['programIdIndex']] == b58e(SPP) and b58d(ix['data'])[:1] == bytes([EMIT_EVENT]): g['instructions'].insert(at + 1, make(dict(ix))); return
            raise AssertionError('no event in the latest operation')
        return change
    def in_the_shielded_pool(tag, change):
        """Changes, in that transaction, the data of the shielded pool's inner instruction with this tag."""
        def go(tx):
            keys = tx['transaction']['message']['accountKeys']
            for g in tx['meta']['innerInstructions']:
                for ix in g['instructions']:
                    d = b58d(ix['data'])
                    if keys[ix['programIdIndex']] == b58e(SPP) and d[:1] == bytes([tag]): ix['data'] = b58e(change(d)); return
            raise AssertionError('no such instruction in the latest operation')
        return go
    # The real event a second time under its instruction; a forged one a level up, beside that instruction; the
    # forged bytes under that instruction, but as an instruction of another program; and a record without levels.
    second_event = beside_the_event(lambda ix: ix)
    sibling_event = beside_the_event(lambda ix: {**ix, 'data': b58e(event), 'stackHeight': ix['stackHeight'] - 1})
    def foreign_event(tx):
        keys = tx['transaction']['message']['accountKeys']
        if b58e(APP) not in keys: keys.append(b58e(APP))
        beside_the_event(lambda ix: {**ix, 'data': b58e(event), 'programIdIndex': keys.index(b58e(APP))})(tx)
    def no_heights(tx):
        for g in tx['meta']['innerInstructions']:
            for ix in g['instructions']: ix.pop('stackHeight', None)
    scenarios = {
        # keys
        'key_this_holder_holds': plain(),
        'key_of_the_current_version': plain((version, k)),
        'key_of_the_previous_version': plain(earlier) if earlier else {'outcome': 'not_applicable'},
        'key_of_the_next_version': plain((version + 1, next_pool_key(k))),
        'next_key_labelled_as_current': plain((version, next_pool_key(k))),
        'key_labelled_one_version_too_old': plain((version - 1, k)) if version >= 2 else {'outcome': 'not_applicable'},
        'key_with_one_bit_changed': plain((version, wrong)),
        'key_outside_the_field': plain((version, R)),
        'no_key': plain(None),
        'damaged_key_store_then_a_replica': first_good([('damaged', (version, wrong)), ('replica', held)]),
        'two_damaged_key_stores': first_good([('damaged', (version, wrong)), ('also damaged', (1, held[1] ^ 2))]),
        # journals: tried first, discarded if they do not authenticate
        'journal_complete': with_journal(cold),
        'journal_one_entry_missing': with_journal(cold[:mid] + cold[mid + 1:]),
        'journal_last_entry_missing': with_journal(cold[:-1]),
        'journal_one_entry_repeated': with_journal(cold[:mid + 1] + cold[mid:]),
        'journal_entries_in_another_order': with_journal(list(reversed(cold))),
        'journal_one_leaf_forged': with_journal(forged(cold, mid)),
        'journal_entry_claims_a_taken_index': with_journal(cold + [(cold[mid][0], cold[mid][1], 'x', [bytes([7]) * 32])]),
        'journal_ahead_of_the_ledger': with_journal(cold + [(count, cold[last][1] + 1, 'x', [bytes([9]) * 32])]),
        'journal_not_a_journal': with_journal(parse_journal('some other file\n')),
        # the source itself misbehaves: nothing to fall back on, the recovery must stop
        'source_omits_a_transaction': plain(entries=runs(cold[:mid] + cold[mid + 1:])),
        'source_omits_the_latest_transaction': plain(entries=runs(cold[:-1])),
        'source_forges_a_leaf': plain(entries=runs(forged(cold, last))),
        'source_forges_a_leaf_outside_the_field': plain(entries=runs(cold[:-1] + [(cold[last][0], cold[last][1], cold[last][2], [bytes([255]) * 32] + cold[last][3][1:])])),
        'source_without_stack_heights': with_transaction(no_heights),
        'instruction_data_cut_short': with_transaction(in_the_shielded_pool(TRANSACT, lambda d: d[:60])),
        'source_repeats_a_transaction': plain(entries=runs(cold + [cold[mid]])),
        'source_delivers_in_another_order': plain(entries=runs(cold[mid:] + cold[:mid])),
        # events that are not the shielded pool's own: anyone can make the shielded pool log bytes
        'forged_event_under_another_program': with_transaction(lambda tx: add_instruction(tx, APP, bytes([10]) + bytes(32), [(2, SPP, event)])),
        'forged_event_sent_directly': with_transaction(lambda tx: add_instruction(tx, SPP, event, [])),
        'forged_event_under_an_event': with_transaction(lambda tx: add_instruction(tx, APP, bytes([10]), [(2, SPP, bytes([EMIT_EVENT, 9])), (3, SPP, event)])),
        'forged_event_beside_a_real_instruction': with_transaction(sibling_event),
        'event_bytes_of_another_program_under_a_real_instruction': with_transaction(foreign_event),
        'second_event_under_a_real_instruction': with_transaction(second_event),
        'event_of_another_kind_under_a_real_instruction': with_transaction(in_the_shielded_pool(EMIT_EVENT, lambda d: d[:1] + bytes([d[1] ^ 3]) + d[2:])),
        'tree_written_by_an_unread_instruction': with_transaction(lambda tx: add_instruction(tx, SPP, bytes([17]) + bytes(40), [(2, SPP, event)])),
        # a deposit that claims the next leaf: it counts only in a successful transaction the account read covers
        'deposit_in_a_transaction_newer_than_the_account_read': one_more(context + 1, None),
        'deposit_in_a_failed_transaction': one_more(covered[-1][0], {'InstructionError': [2, {'Custom': 7100}]}),
        'the_same_deposit_in_a_covered_successful_transaction': one_more(covered[-1][0], None),
        'a_deposit_into_another_tree': with_transaction(lambda tx: add_instruction(tx, SPP, bytes([DEPOSIT]), [(2, SPP, elsewhere)])),
        # the pool account: every field but the slot is bound by the key, the state hash or a reserve commitment
        'pool_account_missing': plain(pool=None),
        'pool_account_owned_by_another_program': plain(pool={**pool_account, 'owner': SPP}),
        'pool_account_of_another_revision': plain(pool=poke(pool_account, 7)),
        'pool_account_names_another_pool': plain(pool=poke(pool_account, 8)),
        'pool_account_version_one_higher': plain(pool=number(pool_account, 232, 1)),
        'pool_account_supply_one_higher': plain(pool=number(pool_account, 240, 1)),
        'pool_account_state_hash_bit_changed': plain(pool=poke(pool_account, 248)),
        'pool_account_reserve_commitment_bit_changed': plain(pool=poke(pool_account, 280)),
        'pool_account_key_commitment_bit_changed': plain(pool=poke(pool_account, P_KEY)),
        'pool_account_nonce_bit_changed': plain(pool=poke(pool_account, P_NONCE)),
        'pool_account_nonce_outside_the_field': plain(pool=put(pool_account, P_NONCE, bytes([255]) * 32)),
        'pool_account_one_ciphertext_bit_changed': plain(pool=changed_bit),
        'pool_account_slot_changed': plain(pool=number(pool_account, P_SLOT, 1)),
        # the tree account: the leaves must add up to its count and hash to its root
        'tree_account_missing': plain(tree=None),
        'tree_account_owned_by_another_program': plain(tree={**tree_account, 'owner': APP}),
        'tree_account_of_another_height': plain(tree=poke(tree_account, T_HEIGHT)),
        'tree_account_counts_one_leaf_more': plain(tree=number(tree_account, T_NEXT, 1)),
        'tree_account_root_differs_from_its_history': plain(tree=poke(tree_account, T_ROOT + 31)),
        'tree_account_with_another_root': plain(tree=poke(poke(tree_account, T_ROOT + 31), cursor + 31)),
        'tree_account_of_an_earlier_state': plain(tree=stale_tree) if stale_tree else {'outcome': 'not_applicable'},
        # An older tree with exactly its own history, under today's pool account: the reserve notes are not in it. A
        # closed pool has no reserve notes; no tree is bound to it and it needs none.
        'pool_account_newer_than_a_consistent_older_tree': plain(tree=stale_tree, entries=runs([r for r in cold if r[0] < older])) if stale_tree and result['reserve_notes'] else {'outcome': 'not_applicable'},
    }
    # A stale but once valid pool account: the previous checkpoint, with today's tree. Its notes are spent.
    if previous_pool is not None and version >= 2:
        scenarios['pool_account_of_the_previous_state'] = attempt(lambda: recover({**pool_account, 'data': previous_pool}, tree_account, held, runs(cold), spent))[0]
    else: scenarios['pool_account_of_the_previous_state'] = {'outcome': 'not_applicable'}
    return verdict, result, scenarios

def read_source(rpc, context, until=None):
    """The successful finalized transactions that name the tree and that the account read at `context` covers,
    oldest first, newer than the signature `until` when one is given: (listed, [(slot, signature, record)])."""
    listed = [s for s in rpc.signatures(until) if s['slot'] <= context]
    return listed, [(s['slot'], s['signature'], rpc.transaction(s['signature'])) for s in listed if s['err'] is None]

def follow(home, rpc, pool_account, tree_account, context, spent):
    """One holder that keeps its key current and a leaf journal: recovers with what its own directory holds, reads
    from the source only what its journal lacks, then keeps the key of this version and the journal. A journal that
    does not lead to the tree account's root is thrown away and the source is read in full."""
    held = read_key(home / 'key'); record = {'holder': home.name, 'key_version_held': None if held is None else held[0]}
    def tried(rows, until=None):
        """The recovery from journal rows plus what the source lists after `until`: (verdict, result, rows, read)."""
        read = 0
        try:
            _, records = read_source(rpc, context, until); read = len(records); kept = rows + leaf_runs(records, context)
            result = recover(pool_account, tree_account, held, runs(kept), spent)
            return {'outcome': 'recovered', 'sha256': digest(result)}, result, kept, read
        except Refused as why: return {'outcome': 'refused', 'reason': str(why)}, None, None, read
    try: text = (home / 'journal.txt').read_bytes().decode('utf-8', 'replace')
    except OSError: text = None
    rows = None if text is None else parse_journal(text); result = None
    if text is None: record['journal'] = 'absent'
    elif not rows: record.update(journal='rejected', journal_refusal='not a journal')
    else:
        verdict, result, kept, read = tried(rows, rows[-1][2])
        record.update(journal='accepted' if result is not None else 'rejected', journal_rows=len(rows), transactions_read_after_the_journal=read)
        if result is None: record['journal_refusal'] = verdict['reason']
    if result is None:
        verdict, result, kept, read = tried([]); record['transactions_read_in_full'] = read
    record.update(verdict)
    if result is not None:
        # One row per run of leaves, in tree order: what a journal that was behind, or repeated itself, becomes.
        rows = sorted({row[0]: row for row in kept}.values())
        replace(home / 'key', f'{result["version"]} {result["pool_key"]}\n'); replace(home / 'journal.txt', journal_text(rows))
        record.update(key_steps=result['key_steps'], key_version_kept=result['version'], journal_rows_kept=len(rows))
    return record

def main():
    candidate, url, label, after = Path(sys.argv[1]), sys.argv[2], sys.argv[3], int(sys.argv[4])
    home = candidate / 'recovery'; out = home / label; out.mkdir(parents=True); rpc = Rpc(url); started = time.time()
    # Nothing is read before the slot of interest is finalized.
    deadline = time.time() + 900
    while rpc.call('getSlot', [{'commitment': 'finalized'}]) < after:
        if time.time() > deadline: raise SystemExit(f'slot {after} was not finalized within 900 seconds')
        time.sleep(0.4)
    waited = time.time() - started
    # ----- the holder that was away since bootstrap: one key of version 1, nothing else, never written to -----
    held = read_key(home / 'holders/away/key')
    previous_pool = home / 'previous-pool-account.bin'; previous_tree = home / 'previous-tree-account.bin'
    # Both accounts at one finalized slot, and the source's history of the tree up to that slot. A source that has
    # finalized a slot may need a moment to list its transactions: read again until the two agree.
    refusal = 'the source was not read'
    for _ in range(READS):
        try:
            context, (pool_account, tree_account) = rpc.accounts([POOL, TREE])
            listed, fetched = read_source(rpc, context)
            collected = sum(len(r[3]) for r in leaf_runs(fetched, context)); refusal = None
            if tree_account is not None and collected == le(tree_account['data'][T_NEXT:T_NEXT + 8]): break
        except Refused as why: refusal = str(why)
        time.sleep(0.8)
    if refusal is not None: raise SystemExit(f'RECOVERY REFUSED: {refusal}')
    def spent(nullifier):
        _, (record,) = rpc.accounts([pda([b'nullifier', TREE, nullifier.to_bytes(32, 'big')], SPP)]); return record is not None
    # ----- its recovery, and the rehearsal of that recovery under one fault at a time -----
    verdict, result, scenarios = rehearse(pool_account, tree_account, context, held, fetched, spent,
                                          previous_pool.read_bytes() if previous_pool.exists() else None, previous_tree.read_bytes() if previous_tree.exists() else None)
    if result is None: raise SystemExit(f'RECOVERY REFUSED: {verdict["reason"]}')
    base = verdict['sha256']; cold = leaf_runs(fetched, context)
    for name, v in scenarios.items():
        if v['outcome'] == 'recovered' and v['sha256'] != base: raise SystemExit(f'RECOVERY UNDER {name} GAVE ANOTHER RESULT')
    # ----- every other holder, each from its own directory only -----
    holders = [{'holder': 'away', 'key_version_held': held[0], 'journal': 'not kept', 'transactions_read_in_full': len(fetched), **verdict, 'key_steps': result['key_steps']}]
    for directory in sorted((home / 'holders').iterdir()):
        if directory.name != 'away' and directory.is_dir(): holders.append(follow(directory, rpc, pool_account, tree_account, context, spent))
    for h in holders:
        if h['outcome'] == 'recovered' and h['sha256'] != base: raise SystemExit(f'HOLDER {h["holder"]} RECOVERED ANOTHER STATE')
    # ----- output -----
    (out / 'recovered.json').write_text(json.dumps(result, indent=1, sort_keys=True) + '\n')
    lines = [f'version {result["version"]}', f'supply {result["share_supply"]}', f'leaves {result["leaves"]}', f'root {result["root"]}', f'pool_key {result["pool_key"]}', f'salt {result["state_salt"]}',
             'reserves ' + ' '.join(str(v) for v in result['reserves'])]
    lines += [f'note {j} {n["leaf_index"]} {n["amount"]} {n["blinding"]} {n["commitment"]} {n["nullifier"]}' for j, n in enumerate(result['reserve_notes'])]
    lines += [f'path {j} ' + ','.join(n['path']) for j, n in enumerate(result['reserve_notes'])] + ['leaf_hashes ' + ','.join(result['leaf_hashes'])]
    (out / 'recovered.txt').write_text('\n'.join(lines) + '\n')
    (out / 'pool-account.bin').write_bytes(pool_account['data']); (out / 'tree-account.bin').write_bytes(tree_account['data'])
    (out / 'history.json').write_text(json.dumps([{'slot': slot, 'signature': signature, 'first_leaf': first, 'leaves': [x.hex() for x in leaves]} for first, slot, signature, leaves in cold], indent=1) + '\n')
    # The transaction records as the source returned them, once per signature; and the two accounts, for the next
    # run's rehearsal of a stale read.
    (home / 'transactions').mkdir(exist_ok=True)
    core = lambda tx: (tx['slot'], tx['transaction'], tx['meta'].get('err'), tx['meta'].get('innerInstructions'), tx['meta'].get('loadedAddresses'))
    for slot, signature, tx in fetched:
        f = home / 'transactions' / f'{signature}.json'
        if f.exists():
            if core(json.loads(f.read_text())) != core(tx): raise SystemExit('THE SOURCE RETURNED A FINALIZED TRANSACTION DIFFERENTLY THAN BEFORE')
        else: f.write_text(json.dumps(tx, sort_keys=True, separators=(',', ':')) + '\n')
    previous_pool.write_bytes(pool_account['data']); previous_tree.write_bytes(tree_account['data'])
    good = [s for s in listed if s['err'] is None]
    report = {'label': label, 'finalized_slot_required': after, 'accounts_read_at_finalized_slot': context, 'seconds_waiting_for_finality': round(waited, 1), 'seconds_working': round(time.time() - started - waited, 1),
              'signatures_listed_for_the_tree': len(listed), 'failed_transactions_skipped': len(listed) - len(good), 'transactions_read': len(good), 'leaf_runs': len(cold),
              'recovery': verdict, 'reserve_notes_unspent': len(result['reserve_notes']), 'holders': holders, 'rpc_calls': dict(sorted(rpc.calls.items())), 'scenarios': scenarios,
              # Written by the program and bound by no hash: reported, and relied on for nothing.
              'slot_stored_in_the_pool_account': le(pool_account['data'][P_SLOT:P_LEN])}
    (out / 'report.json').write_text(json.dumps(report, indent=1, sort_keys=True) + '\n')
    refused = sum(1 for v in scenarios.values() if v['outcome'] == 'refused'); same = sum(1 for v in scenarios.values() if v['outcome'] == 'recovered')
    print(f'GHOST V46E1 RECOVERED {label} version={result["version"]} finalized_slot={context} key_steps={result["key_steps"]} leaves={result["leaves"]} root_index={result["root_index"]} reserve_notes={len(result["reserve_notes"])} '
          f'transactions_read={len(good)} faults_same_result={same} faults_refused={refused}')
    for h in holders[1:]:
        read = f'{h.get("transactions_read_after_the_journal", 0)}+{h.get("transactions_read_in_full", 0)}'
        print(f'GHOST V46E1 HOLDER {h["holder"]} {h["outcome"].upper()} {label} key_version_held={h["key_version_held"]} journal={h["journal"].replace(" ", "_")} transactions_read={read}')

def main_tree():
    """The tree alone, at finalized commitment: its leaves, collected from the ledger's history and accepted only if
    they add up to the tree account's count and hash to its root."""
    candidate, url, label, after = Path(sys.argv[1]), sys.argv[2], sys.argv[3], int(sys.argv[4])
    home = candidate / 'recovery'; out = home / label; out.mkdir(parents=True); rpc = Rpc(url); started = time.time()
    deadline = time.time() + 900
    while rpc.call('getSlot', [{'commitment': 'finalized'}]) < after:
        if time.time() > deadline: raise SystemExit(f'slot {after} was not finalized within 900 seconds')
        time.sleep(0.4)
    waited = time.time() - started; refusal = 'the source was not read'
    for _ in range(READS):
        try:
            context, (tree_account,) = rpc.accounts([TREE])
            listed, fetched = read_source(rpc, context)
            collected = sum(len(r[3]) for r in leaf_runs(fetched, context)); refusal = None
            if tree_account is not None and collected == le(tree_account['data'][T_NEXT:T_NEXT + 8]): break
        except Refused as why: refusal = str(why)
        time.sleep(0.8)
    try:
        if refusal is not None: raise Refused(refusal)
        cold = leaf_runs(fetched, context); view = tree_view(tree_account); leaves, _ = assemble(runs(cold), view)
    except Refused as why: raise SystemExit(f'TREE READ REFUSED: {why}')
    (out / 'tree.txt').write_text(f'leaves {len(leaves)}\nroot {h32(view["root"])}\nroot_index {view["root_index"]}\nleaf_hashes ' + ','.join(h32(x) for x in leaves) + '\n')
    (out / 'tree-account.bin').write_bytes(tree_account['data'])
    (out / 'history.json').write_text(json.dumps([{'slot': slot, 'signature': signature, 'first_leaf': first, 'leaves': [x.hex() for x in rows]} for first, slot, signature, rows in cold], indent=1) + '\n')
    (home / 'transactions').mkdir(exist_ok=True)
    for slot, signature, tx in fetched: (home / 'transactions' / f'{signature}.json').write_text(json.dumps(tx, sort_keys=True, separators=(',', ':')) + '\n')
    (home / 'previous-tree-account.bin').write_bytes(tree_account['data'])
    good = [s for s in listed if s['err'] is None]
    (out / 'report.json').write_text(json.dumps({'label': label, 'finalized_slot_required': after, 'accounts_read_at_finalized_slot': context, 'seconds_waiting_for_finality': round(waited, 1), 'seconds_working': round(time.time() - started - waited, 1),
        'signatures_listed_for_the_tree': len(listed), 'failed_transactions_skipped': len(listed) - len(good), 'transactions_read': len(good), 'leaf_runs': len(cold), 'rpc_calls': dict(sorted(rpc.calls.items()))}, indent=1, sort_keys=True) + '\n')
    print(f'GHOST V46E1 TREE READ {label} finalized_slot={context} leaves={len(leaves)} root_index={view["root_index"]} transactions_read={len(good)}')

if __name__ == '__main__':
    if len(sys.argv) == 6 and sys.argv[5] == 'tree': main_tree()
    else: assert len(sys.argv) == 5, 'arguments'; main()
V46E1_RECOVER_PY
cat > "$C/check.py" <<'V46E1_CHECK_PY'
"""V46E1 separate reconciliation of the ledger run in which the wallets fund themselves. Shares no code with the
driver, the recovery tool, the Rust test or the program.

Ledger. It reads the signed transaction bytes, the ledger's transaction records and the account snapshots taken
around every transaction. It holds its own script of the run: which transactions, in which order, each with the
instruction it must carry and the error it must end with. It verifies every signature itself, decodes every
message, derives every program address, and checks each transaction's effect: what a refused transaction left
untouched, what an accepted one changed, the slots against the windows the proofs name, the lamports and the
token units to the unit.

Funding. The four deposits are round amounts. Before an operation that takes a note of the actor, the actor makes
that note in a transaction of its own, sent to the shielded pool directly; after the pool is closed the wallets take
notes out the same way. For each of these ten transactions this checker compares the request, the transact data and
the signed instruction: the wallet alone signs, the pool's program is not involved, the nullifiers and new notes
are the plan's, the root is the one the recovery tool had read, and what is paid out in public is the amount this
checker's own oracle computes.

Notes. Every leaf of the final tree is opened here with this checker's own Poseidon: owner, asset, amount and
blinding give the commitment the ledger holds. The amounts are the ones its own oracle computes: the deposits, the
notes that fund an operation, what is left over, the reserves, what the pool pays out. What goes into a transaction
comes out of it, per asset; what is unspent at the end is what the shielded pool's custody holds.

Proofs of the operations. As in V46E1: none existed before the ledger did. The states are the ones V46D2 sealed:
each statement has the sealed configuration, state hashes, owner, position, share supply, operation, version and
key commitments. It differs from the sealed statement in exactly the fields that depend on which notes move, and
those are checked against the plan and by decrypting the checkpoint.

Checkpoint and recovery. As in V46E1: the pool key schedule, the decryption of every checkpoint, the recovery
tool's output for every state, its leaves hashed to the ledger's root, both Merkle paths climbed, and this
checker's own table of what each fault of the rehearsal must lead to.

Observer. Everything the run put on the ledger -- every transaction, the deposits and withdrawals included, every
log, every account -- is searched for the values that must not be readable: the reserves, every amount an operation
moved, the amount and the blinding of every note the wallets made for themselves or were paid.

It cannot re-run a program or the ledger, and it does not verify a proof: the two programs did that on the ledger.
"""
import base64, hashlib, json, re, sys
from pathlib import Path

c = Path(sys.argv[1]); e = c / 'evidence'; fx = c / 'fixtures'; c2 = c / 'mollusk-v46d3'; rv = c / 'recovery'
sha = lambda b: hashlib.sha256(b).hexdigest(); digest_of = lambda b: hashlib.sha256(b).digest(); num = lambda b: int.from_bytes(b, 'little')
NAMES = ['bootstrap', 'add', 'remove', 'buy', 'sell', 'founder_exit', 'trader_exit']
WHO = [0, 1, 1, 1, 1, 0, 1]; INPUTS = [2, 4, 2, 3, 3, 2, 2]; OUTPUTS = [2, 2, 4, 3, 3, 4, 2]; OWNERS = [1, 2, 1, 2, 2, 1, 1]; WALLET = ['founder', 'trader']; PAYERS = WALLET + ['stranger']
STRANGER = [1_000_003, 2_000_005, 3_000_007, 4_000_009, 5_000_011]   # lamports the third wallet deposits, one leaf each
APP = bytes([80]) * 32; BASE = bytes([66]) * 32; SYSTEM = bytes(32); WIRE = 1344
POOL_SEED = b'ghost-v46d-private-pool'; POS_SEED = b'ghost-v46d-position'; ST_SEED = b'ghost-v46d-stage'
DEPOSITS = [(0, 0, 20_000_000_000), (0, 1, 15_000_000_000), (1, 0, 20_000_000_000), (1, 1, 15_000_000_000)]   # wallet, asset (0 lamports, 1 base units), amount: round, once per wallet and asset
FEE = 5000; TREE_FEE = 5000; CHUNK = 640; SPP_DEPOSIT = 15; SPP_TRANSACT = 16; SPP_EXPIRY = 1_900_000_000
rent = lambda size: (128 + size) * 6960
sealed_window = lambda i: (140 + 40 * i, 172 + 40 * i)   # the windows of the sealed statements: no transaction of this run uses them
A58 = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz'
def b58(b):
    n = int.from_bytes(b, 'big'); s = ''
    while n: n, d = divmod(n, 58); s = A58[d] + s
    return '1' * (len(b) - len(b.lstrip(b'\0'))) + s
def un58(s):
    n = 0
    for ch in s: n = n * 58 + A58.index(ch)
    return bytes(len(s) - len(s.lstrip('1'))) + n.to_bytes((n.bit_length() + 7) // 8, 'big')

# ----- Ed25519 verification and program addresses, written here -----
Q = 2**255 - 19; ORDER = 2**252 + 27742317777372353535851937790883648493; DD = -121665 * pow(121666, Q - 2, Q) % Q
def point(b):
    y = int.from_bytes(b, 'little'); sign = y >> 255; y &= (1 << 255) - 1
    if y >= Q: return None
    x2 = (y * y - 1) * pow(DD * y * y + 1, Q - 2, Q) % Q
    x = pow(x2, (Q + 3) // 8, Q)
    if (x * x - x2) % Q: x = x * pow(2, (Q - 1) // 4, Q) % Q
    if (x * x - x2) % Q or (x == 0 and sign): return None
    return (Q - x if x & 1 != sign else x, y)
def add(p, q):   # extended coordinates (X, Y, Z, T) on -x^2 + y^2 = 1 + d x^2 y^2
    (x1, y1, z1, t1), (x2, y2, z2, t2) = p, q
    a = (y1 - x1) * (y2 - x2) % Q; b = (y1 + x1) * (y2 + x2) % Q; cc = 2 * DD * t1 * t2 % Q; d = 2 * z1 * z2 % Q
    return ((b - a) * (d - cc) % Q, (d + cc) * (b + a) % Q, (d - cc) * (d + cc) % Q, (b - a) * (b + a) % Q)
def mul(n, p):
    r = (0, 1, 1, 0)
    while n:
        if n & 1: r = add(r, p)
        p = add(p, p); n >>= 1
    return r
wide = lambda xy: (xy[0], xy[1], 1, xy[0] * xy[1] % Q)
same = lambda p, q: (p[0] * q[2] - q[0] * p[2]) % Q == 0 and (p[1] * q[2] - q[1] * p[2]) % Q == 0
G = wide(point((4 * pow(5, Q - 2, Q) % Q).to_bytes(32, 'little')))
def verify(pub, msg, sig):
    a, r, s = point(pub), point(sig[:32]), int.from_bytes(sig[32:], 'little')
    if a is None or r is None or s >= ORDER: return False
    h = int.from_bytes(hashlib.sha512(sig[:32] + pub + msg).digest(), 'little') % ORDER
    return same(mul(s, G), add(wide(r), mul(h, wide(a))))
def public(seed):
    h = hashlib.sha512(seed).digest(); k = int.from_bytes(h[:32], 'little') & ((1 << 254) - 8) | (1 << 254)
    x, y, z, _ = mul(k, G); x, y = x * pow(z, Q - 2, Q) % Q, y * pow(z, Q - 2, Q) % Q; return (y | ((x & 1) << 255)).to_bytes(32, 'little')
def pda(seeds, program):
    for bump in range(255, -1, -1):
        h = hashlib.sha256(b''.join(seeds) + bytes([bump]) + program + b'ProgramDerivedAddress').digest()
        if point(h) is None: return h
    raise AssertionError('no program address')
# RFC 8032 test vector 1, and a signature that must not verify.
_pub = public(bytes.fromhex('9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60')); _sig = bytes.fromhex('e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b')
assert _pub.hex() == 'd75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a' and verify(_pub, b'', _sig) and not verify(_pub, b'x', _sig)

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
    t = len(inputs) + 1; full, partial, c, m = parameters(t); assert all(0 <= x < R for x in inputs), 'not a field element'
    s = [0, *inputs]
    for r in range(full + partial):
        s = [(x + c[r * t + i]) % R for i, x in enumerate(s)]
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
def config_hash(c): return poseidon(0x47484f53544c5043, 47, *c)
def state_hash(c, x, supply, version, salt, key): return poseidon(0x47484f53544c5053, config_hash(c), *x, supply, version, salt, key)
def reserve_note(pool_address, mint, amount, blinding):
    """Commitment and nullifier of a default-ring note of the pool address: zero nullifier secret, tree 0, no data."""
    owner = poseidon(hash_bytes(b'\x53' + pool_address), ZERO_NULLIFIER_PUBKEY)
    commitment = poseidon(3, 0, hash_bytes(mint), amount, 0, poseidon(0, 0), poseidon(owner, blinding))
    return commitment, poseidon(commitment, blinding, 0)

# The pool key schedule and the checkpoint cipher, as CHECKPOINT.md states them.
def key_commitment(k): return poseidon(0x47484f53544c504b, k)
def next_pool_key(k): return poseidon(0x47484f53544c504e, k)
def pad(k, nonce, i): return poseidon(0x47484f53544c5045, k, nonce, i)
P_KEY, P_NONCE, P_CIPHER, P_LEN = 344, 376, 408, 640   # the last eight bytes hold the slot of the last operation
def decrypt(account, k): return [(int.from_bytes(account[P_CIPHER + 32 * i:P_CIPHER + 32 * i + 32], 'little') - pad(k, int.from_bytes(account[P_NONCE:P_CIPHER], 'little'), i)) % R for i in range(7)]
def opens(account, m, pool_address):
    """True if the decrypted elements reproduce the state hash the account stores and, for an open pool, both reserve anchors."""
    n = lambda a, b: int.from_bytes(account[a:b], 'little'); supply = n(240, 248)
    if any(x >= 2**64 for x in m[:4]) or m[1] + m[2] >= 2**64: return False
    if state_hash([n(8 + 32 * i, 40 + 32 * i) for i in range(7)], m[:4], supply, n(232, 240), m[4], n(P_KEY, P_NONCE)) != n(248, 280): return False
    if supply == 0: return m[5] == m[6] == 0 and m[:3] == [0, 0, 0] and account[280:344] == bytes(64)
    return reserve_note(pool_address, BASE, m[0], m[5])[0] == n(280, 312) and reserve_note(pool_address, SYSTEM, m[1] + m[2], m[6])[0] == n(312, 344)

SPP = un58('ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW'); BUDGET = un58('ComputeBudget111111111111111111111111111111'); TOKEN = un58('TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA')
wallet = [public(bytes([131]) * 32), public(bytes([132]) * 32)]; stranger = public(bytes([133]) * 32)
pool = pda([POOL_SEED, BASE, b'\0'], APP); positions = [pda([POS_SEED, pool, w], APP) for w in wallet]; tree = pda([b'tree', bytes(2)], SPP)
assert (fx / 'roles.bin').read_bytes() == pool + wallet[0] + wallet[1] + APP, 'the wallets and pool address V46D2 sealed'

# ----- what V46D2 sealed: statements, payloads, nullifiers, the pool keys -----
sealed = [dict(x.split('=') for x in line.split(' ')[1:]) for line in (fx / 'operations.txt').read_text().splitlines()]
assert [line.split(' ')[0] for line in (fx / 'operations.txt').read_text().splitlines()] == NAMES
sealed_nulls = [[bytes.fromhex(x) for x in s['nullifiers'].split(',')] for s in sealed]; assert [len(n) for n in sealed_nulls] == INPUTS
# The plan of this run. The notes are other notes than V46D2 sealed, because the wallets fund themselves. Before the
# ledger started the Rust test wrote, for every transaction that spends notes, the nullifiers it will publish and the
# commitments of the notes it will make (reference/plan.tsv); nothing in that file opens a note. It is not taken on
# trust: every value is compared below with what the ledger recorded, and at the end every leaf is opened here.
MOVES = ['fund_bootstrap_base', 'fund_bootstrap_sol', 'fund_add_base', 'fund_add_sol', 'fund_buy', 'fund_sell', 'withdraw_founder_base', 'withdraw_founder_sol', 'withdraw_trader_base', 'withdraw_trader_sol']
MOVE_WHO = [0, 0, 1, 1, 1, 1, 0, 0, 1, 1]; MOVE_ASSET = [1, 0, 1, 0, 0, 1, 1, 0, 1, 0]   # the wallet; the asset: 0 lamports, 1 base units
MOVE_IN = [1, 1, 1, 1, 2, 2, 2, 2, 3, 3]; MOVE_OUT = [2, 2, 2, 2, 2, 2, 0, 0, 1, 1]; MOVE_SHAPE = [(2, 2)] * 8 + [(3, 4)] * 2   # notes spent, notes made, proof shape
plan = [l.split(' ') for l in (c / 'reference/plan.tsv').read_text().splitlines()]
assert all(len(r) == 5 for r in plan) and [(r[0], int(r[1]), r[2]) for r in plan] == [('o', i, n) for i, n in enumerate(NAMES)] + [('m', k, n) for k, n in enumerate(MOVES)], 'the plan: seven operations, ten transactions of the wallets'
cells = lambda s: [] if s == '-' else [bytes.fromhex(x) for x in s.split(',')]
nulls = [cells(r[3]) for r in plan[:7]]; COMMITS = [cells(r[4]) for r in plan[:7]]; mnulls = [cells(r[3]) for r in plan[7:]]; MCOMMITS = [cells(r[4]) for r in plan[7:]]
assert [len(n) for n in nulls] == INPUTS and [len(n) for n in COMMITS] == OUTPUTS and [len(n) for n in mnulls] == MOVE_IN and [len(n) for n in MCOMMITS] == MOVE_OUT, 'the plan: notes spent and notes made'
everything = [x for group in nulls + COMMITS + mnulls + MCOMMITS for x in group]
assert all(len(x) == 32 for x in everything) and len(set(everything)) == len(everything) == 36 + 34, 'the plan: thirty-six notes spent, thirty-four made, no value twice'
assert not set(everything) & {x for group in sealed_nulls + [[bytes.fromhex(v) for v in s['utxo_hashes'].split(',')] for s in sealed] for x in group}, 'no note of this run is a note V46D2 sealed'
records = [[pda([b'nullifier', tree, n], SPP) for n in ns] for ns in nulls]; mrecords = [[pda([b'nullifier', tree, n], SPP) for n in ns] for ns in mnulls]
spp_data = [(fx / f'{n}.spp.bin').read_bytes() for n in NAMES]
payloads = [b'\x02' + (fx / f'{n}.instruction.bin').read_bytes() + spp_data[i] for i, n in enumerate(NAMES)]
statements = [[(fx / f'{n}.public.le').read_bytes()[j:j + 32] for j in range(0, 1088, 32)] for n in NAMES]
for i, n in enumerate(NAMES):
    st = statements[i]; assert len((fx / f'{n}.public.le').read_bytes()) == 1088 and len(payloads[i]) > 1 + WIRE and payloads[i][257:1 + WIRE] == b''.join(st), f'{n}: the sealed payload carries the sealed statement'
    assert (num(st[16]), num(st[17]), num(st[18])) == (i, *sealed_window(i)) and st[9][:16] + st[10][:16] == wallet[WHO[i]] and st[0][:16] + st[1][:16] == pool and st[4][:16] + st[5][:16] == APP and st[2][:16] + st[3][:16] == BASE and num(st[6]) == 300, f'{n}: sealed statement'
stage_of = lambda role, payload: pda([ST_SEED, pool, wallet[role], digest_of(payload)], APP)
assert len({k for ks in records + mrecords for k in ks}) == 36, 'thirty-six distinct nullifier records'
# A key holder's copy of the pool keys (a test secret V46D2 wrote next to its proofs). Only the first line is taken
# on trust; the rest is recomputed here.
keyfile = [l.split(' ') for l in (fx / 'pool-keys.txt').read_text().splitlines()]; assert [int(v) for v, _ in keyfile] == list(range(1, 8)), 'pool key file: versions 1 to 7'
KEYS = [int(keyfile[0][1], 16)]
for _ in range(6): KEYS.append(next_pool_key(KEYS[-1]))
assert [int(h, 16) for _, h in keyfile] == KEYS and len(set(KEYS)) == 7 and all(0 < k < R for k in KEYS), 'pool key schedule'

# ----- the oracle lifecycle, recomputed here from the V45 FIX1 formulas -----
state = [0, 0, 0, 0]; supply = 0; lp = [0, 0]; flow = [[0, 0], [0, 0]]; shares_after = []; supply_after = []; payout = {}; oracle_rows = []
STEPS = [('bootstrap', 0, 4_000_000_007, 7_000_000_011), ('add', 1, 250_000_000), ('remove', 1, 100_000_003), ('buy', 1, 350_000_003), ('sell', 1, 123_456_789), ('remove', 0, 1_000_000_000), ('remove', 1, 149_999_997)]
for i, (op, who, *args) in enumerate(STEPS):
    assert who == WHO[i]
    if op == 'bootstrap': state = [args[0], args[1], 0, 0]; supply = lp[who] = 10**9; flow[who][0] -= args[0]; flow[who][1] -= args[1]
    elif op == 'add':
        d = [-(-v * args[0] // supply) for v in state[:3]]; state = [state[0] + d[0], state[1] + d[1], state[2] + d[2], state[3]]; supply += args[0]; lp[who] += args[0]; flow[who][0] -= d[0]; flow[who][1] -= d[1] + d[2]
    elif op == 'remove':
        d = [v * args[0] // supply for v in state[:3]]; state = [state[0] - d[0], state[1] - d[1], state[2] - d[2], state[3]]; supply -= args[0]; lp[who] -= args[0]
        flow[who][0] += d[0]; flow[who][1] += d[1] + d[2]; payout[i] = (who, d[0], d[1] + d[2])
    elif op == 'buy':
        fee = -(-args[0] * 300 // 10000); net = args[0] - fee; out_base = state[0] * net // (state[1] + net); state = [state[0] - out_base, state[1] + net, state[2] + fee, state[3] + fee]
        flow[who][0] += out_base; flow[who][1] -= args[0]; payout[i] = (who, out_base, 0)
    else:
        gross = state[1] * args[0] // (state[0] + args[0]); fee = -(-gross * 300 // 10000); state = [state[0] + args[0], state[1] - gross, state[2] + fee, state[3] + fee]
        flow[who][0] -= args[0]; flow[who][1] += gross - fee; payout[i] = (who, 0, gross - fee)
    shares_after.append(list(lp)); supply_after.append(supply); oracle_rows.append(list(state))
assert supply == 0 and state[:3] == [0, 0, 0] and lp == [0, 0] and [sum(x) for x in zip(*flow)] == [0, 0], 'the oracle lifecycle returns everything'
economics = [[int(x) for x in line.split(' ')[1:]] for line in (fx / 'economics.txt').read_text().splitlines()]
for i, row in enumerate(economics):
    assert row[4:8] == oracle_rows[i] and row[11] == supply_after[i] and row[9] == shares_after[i][WHO[i]] and row[19:] == [num(statements[i][15]), i, *sealed_window(i)], f'{NAMES[i]}: sealed economics differ from the oracle recomputed here'
    assert (num(statements[i][12]), num(statements[i][14])) == (shares_after[i][WHO[i]], supply_after[i]), f'{NAMES[i]}: statement shares and supply against the oracle'
# What the wallets do around the operations, in this checker's own numbers. Each deposits 20,000,000,000 lamports and
# 15,000,000,000 base units once. A note that funds an operation is of exactly what the oracle says the actor pays in;
# the note made with it is the rest. At the end the founder takes out everything it has; the trader takes out round
# amounts and keeps the rest as two notes.
HAVE = [20_000_000_000, 15_000_000_000]; ROUND = [19_000_000_000, 15_000_000_000]   # lamports, base units: what each wallet deposits; what the trader takes out
add_in = [oracle_rows[1][0] - oracle_rows[0][0], oracle_rows[1][1] + oracle_rows[1][2] - oracle_rows[0][1] - oracle_rows[0][2]]   # what add costs the trader: base units, lamports
FUND = [STEPS[0][2], STEPS[0][3], add_in[0], add_in[1], STEPS[3][2], STEPS[4][2]]       # the note each of the first six transactions makes for an operation
MOVE_INPUTS = [[HAVE[MOVE_ASSET[k]]] for k in range(4)]; MOVE_NOTES = [[FUND[k], HAVE[MOVE_ASSET[k]] - FUND[k]] for k in range(4)]
MOVE_INPUTS.append([MOVE_NOTES[3][1], payout[2][2]]); MOVE_NOTES.append([FUND[4], sum(MOVE_INPUTS[4]) - FUND[4]])   # buy: what was left of the lamports, and the lamports remove paid
MOVE_INPUTS.append([MOVE_NOTES[2][1], payout[2][1]]); MOVE_NOTES.append([FUND[5], sum(MOVE_INPUTS[5]) - FUND[5]])   # sell: what was left of the base units, and the base units remove paid
MOVE_INPUTS += [[MOVE_NOTES[0][1], payout[5][1]], [MOVE_NOTES[1][1], payout[5][2]], [MOVE_NOTES[5][1], payout[3][1], payout[6][1]], [MOVE_NOTES[4][1], payout[4][2], payout[6][2]]]
PAID_OUT = [0] * 6 + [sum(MOVE_INPUTS[6]), sum(MOVE_INPUTS[7]), ROUND[1], ROUND[0]]
MOVE_NOTES += [[], [], [sum(MOVE_INPUTS[8]) - ROUND[1]], [sum(MOVE_INPUTS[9]) - ROUND[0]]]
KEPT = [MOVE_NOTES[9][0], MOVE_NOTES[8][0]]   # what the trader leaves in the shielded pool: lamports, base units
assert all(v > 0 for row in MOVE_NOTES + MOVE_INPUTS for v in row) and [len(r) for r in MOVE_INPUTS] == MOVE_IN and [len(r) for r in MOVE_NOTES] == MOVE_OUT and all(sum(MOVE_INPUTS[k]) == sum(MOVE_NOTES[k]) + PAID_OUT[k] for k in range(10)), 'what goes into a wallet\'s transaction comes out of it'
assert PAID_OUT[6:8] == [HAVE[1] + flow[0][0], HAVE[0] + flow[0][1]] and KEPT == [HAVE[0] + flow[1][1] - ROUND[0], HAVE[1] + flow[1][0] - ROUND[1]] and min(KEPT) > 0, 'what the wallets take out is what the oracle says they have'
assert [l.split(' ') for l in (c / 'reference/moves.tsv').read_text().splitlines()] == [[MOVES[k], str(MOVE_WHO[k]), str(MOVE_ASSET[k]), str(MOVE_IN[k]), str(MOVE_OUT[k]), str(PAID_OUT[k])] for k in range(10)], 'the driver\'s table of the wallets\' transactions'
assert [l.split(' ') for l in (c / 'reference/deposits.tsv').read_text().splitlines()] == [[str(v) for v in d_] for d_ in DEPOSITS] and all(d_[2] == HAVE[d_[1]] for d_ in DEPOSITS), 'four deposits of round amounts'
# What the checkpoint is meant to hide, as numbers: the reserves after each operation and every amount an operation moved.
MOVED = [sorted(({abs(a - b) for a, b in zip(row, oracle_rows[i - 1] if i else [0, 0, 0, 0])} | ({STEPS[i][2]} if STEPS[i][0] in ('buy', 'sell') else set()) | set(payout.get(i, (0, 0, 0))[1:])) - {0}) for i, row in enumerate(oracle_rows)]

# ----- the proofs made during the run -----
# What V46D2 sealed stays the reference: nothing sealed is sent in this run.
sealed_statements = statements; sealed_spp = spp_data
def transact(d, n_in):
    """The shielded pool's transact data, as far as this checker compares it. From the front: expiry, viewing key,
    salt, the outputs (commitment, owner, ciphertext), the private transaction hash, the circuit. From the back:
    one tree context (two root indexes), the inputs (nullifier and tree index each), the proof (192 bytes)."""
    assert d[57:60] == bytes(3), 'transact data: no interface transfers and no data hashes'
    p = 60; n = d[p]; p += 1; outs = []
    for _ in range(n):
        h = d[p:p + 32]; p += 32; assert d[p] in (0, 1), 'transact data: owner tag'; owner = d[p:p + (33 if d[p] == 0 else 2)]; p += len(owner)
        assert d[p] in (0, 1), 'transact data: ciphertext option'; size = num(d[p + 1:p + 3]) if d[p] else None; p += 1 + (2 + size if size is not None else 0)
        outs.append((h, owner, size))   # commitment, owner tag with its hash, length of the ciphertext
    q = len(d) - 5 - 33 * n_in - 1
    assert d[p] == 0 and d[q] == n_in and d[-5] == 1 and all(d[q + 33 * j + 33] == 0 for j in range(n_in)) and p + 33 < q - 192, 'transact data: no messages, the inputs, one tree context'
    return {'expiry': num(d[:8]), 'view': d[8:41], 'salt': d[41:57], 'outputs': outs, 'hash': d[p + 1:p + 33], 'circuit': d[p + 33:q - 192], 'proof': d[q - 192:q],
            'nullifiers': [d[q + 1 + 33 * j:q + 33 + 33 * j] for j in range(n_in)], 'root_index': num(d[-4:-2]), 'nullifier_root_index': num(d[-2:])}
for i, n in enumerate(NAMES):
    x = transact(sealed_spp[i], INPUTS[i]); assert x['nullifiers'] == sealed_nulls[i] and [o[0].hex() for o in x['outputs']][:OUTPUTS[i]] == sealed[i]['utxo_hashes'].split(',') and x['hash'] == sealed_statements[i][24][::-1] and x['expiry'] == SPP_EXPIRY, f'{n}: sealed transact data'
run = json.loads((e / 'driver-state.json').read_text()); lv = c / 'live'; PROOFS = run['proofs']
SETTLED, PASSED, STALE, LATE = 'settled', 'not settled: its window passed', 'not settled: the pool had moved to version 6', 'not used: ready too late'
# The trader leaving at version 5, by the V45 FIX1 formula: what the proof that never settles asks for.
EARLY_OUT = [v * shares_after[4][1] // supply_after[4] for v in oracle_rows[4][:3]]
EARLY_ROW = [oracle_rows[4][j] - EARLY_OUT[j] for j in range(3)] + [oracle_rows[4][3]]; EARLY_SUPPLY = supply_after[4] - shares_after[4][1]
PROVEN = {}
for p in PROOFS:
    n = p['name']; i = p['operation']; like = 5 if i == 7 else i
    assert set(p) == {'name', 'operation', 'recovery', 'tree', 'window', 'asked_at_slot', 'ready_at_slot', 'seconds', 'fate'} and re.fullmatch(r'[a-z0-9_]+', n) and n not in PROVEN and i in range(8), f'{n}: the driver\'s record of this proof'
    S, E = p['window']; assert p['fate'] in (SETTLED, PASSED, STALE, LATE) and 0 <= E - S <= 32 and p['asked_at_slot'] <= p['ready_at_slot'], f'{n}: fate, window and slots'
    assert (lv / f'{n}.request').read_text() == f'name {n}\noperation {i}\nwindow_start {S}\nwindow_end {E}\nrecovery {p["recovery"]}\ntree {p["tree"]}\n', f'{n}: the request the driver wrote'
    ins = (lv / f'{n}.instruction.bin').read_bytes(); pub = (lv / f'{n}.public.le').read_bytes(); data = (lv / f'{n}.spp.bin').read_bytes()
    assert len(ins) == WIRE and len(pub) == 1088 and ins[256:] == pub, f'{n}: the application instruction carries the statement'
    st = [pub[j:j + 32] for j in range(0, 1088, 32)]; ref = sealed_statements[like]; x = transact(data, INPUTS[like])
    assert (num(st[17]), num(st[18])) == (S, E) and x['hash'] == st[24][::-1] and x['expiry'] == SPP_EXPIRY, f'{n}: the statement names the window asked for and the transaction the transact data carries'
    if i < 7:
        # The states are the ones V46D2 sealed. The statement differs from the sealed one in the window and the intent
        # that binds it, and in exactly the fields that depend on which notes move: the reserve notes before (none at
        # bootstrap) and after (none once the pool is closed), the transaction hash, and the ciphertext under it.
        differ = {k for k in range(34) if st[k] != ref[k]}; notes_ = {24} | set(range(27, 34)) | ({20, 21} if i else set()) | ({22, 23} if i < 6 else set())
        assert differ - {17, 18, 19} == notes_ and (19 in differ) == ((S, E) != sealed_window(i)), f'{n}: the statement differs from the sealed one in fields {sorted(differ)}'
        # The transact data: the plan's nullifiers and new notes; expiry and shape as sealed; as long as the sealed one.
        y = transact(sealed_spp[i], INPUTS[i]); assert len(data) == len(sealed_spp[i]) and x['expiry'] == y['expiry'] and x['circuit'] == y['circuit'] and x['nullifier_root_index'] == 0 and [o_[2] for o_ in x['outputs']] == [o_[2] for o_ in y['outputs']], f'{n}: transact data against the shape of the sealed one'
        assert x['nullifiers'] == nulls[i] and [o_[0] for o_ in x['outputs']][:OUTPUTS[i]] == COMMITS[i] and x['hash'] != y['hash'], f'{n}: the notes it spends and makes are the plan\'s'
        would = None
    else:
        # The trader's exit, asked for while the pool is at version 5. Same configuration, prior state, prior reserve
        # commitments and key commitments as the founder's exit; the trader as owner; all its shares.
        assert st[:8] == ref[:8] and st[25:27] == ref[25:27] and st[9][:16] + st[10][:16] == wallet[1] and st[9][16:] == st[10][16:] == bytes(16), f'{n}: prior state and owner'
        assert [num(st[k]) for k in (11, 12, 13, 14, 15, 16)] == [shares_after[4][1], 0, supply_after[4], EARLY_SUPPLY, 1, 5], f'{n}: shares, supply, operation and version'
        assert x['nullifiers'] == nulls[5][:2] and len(x['outputs']) >= 4 and [o[0] for o in x['outputs'][:2]] == [st[22][::-1], st[23][::-1]] and x['circuit'][-3:] == bytes([2, 4, 3]), f'{n}: it spends the reserve notes of version 5 and creates the new ones the statement names'
        # The pool account this statement would have written, decrypted here with the key of version 6.
        would = b'GDRPOOL3' + b''.join(st[:7]) + (6).to_bytes(8, 'little') + EARLY_SUPPLY.to_bytes(8, 'little') + st[8] + st[22] + st[23] + st[26] + st[24] + b''.join(st[27:34]) + bytes(8)
        plain = decrypt(would, KEYS[5]); assert plain[:4] == EARLY_ROW and opens(would, plain, pool), f'{n}: its checkpoint does not hold the reserves the oracle reaches when the trader leaves at version 5'
        assert [reserve_note(pool, BASE, plain[0], plain[5])[0], reserve_note(pool, SYSTEM, plain[1] + plain[2], plain[6])[0]] == [num(st[22]), num(st[23])], f'{n}: reserve commitments'
        would = plain
    PROVEN[n] = {**p, 'st': st, 'spp': data, 'payload': b'\x02' + ins + data, 'x': x, 'like': like, 'plain': would}
# Which proof stands behind which stage label of the script.
settled = [n for n in PROVEN if PROVEN[n]['fate'] == SETTLED]; passed = [n for n in PROVEN if PROVEN[n]['fate'] == PASSED]; stale = [n for n in PROVEN if PROVEN[n]['fate'] == STALE]; late = [n for n in PROVEN if PROVEN[n]['fate'] == LATE]
assert [PROVEN[n]['operation'] for n in settled] == list(range(7)) and (lv / 'executed.tsv').read_text() == ''.join(f'{i} {n}\n' for i, n in enumerate(settled)), 'seven proofs settled, one per operation, in order'
assert [PROVEN[n]['operation'] for n in passed] == [2] and [PROVEN[n]['operation'] for n in stale] == [7] and len(PROVEN) == 9 + len(late), 'one window passed, one proof went stale'
# A proof may be made more than once: the first try under its plain name, a later one as <name>_again<k>.
base = lambda n: re.sub(r'_again[12]$', '', n)
assert [base(n) for n in settled] == NAMES and [base(n) for n in passed] == ['remove_missed'] and [base(n) for n in stale] == ['trader_exit_early'], 'the names of the proofs'
for n in PROVEN:
    again = re.search(r'_again([12])$', n); k = int(again.group(1)) if again else 0
    assert base(n) in NAMES + ['remove_missed', 'trader_exit_early'] and all((base(n) if j == 0 else f'{base(n)}_again{j}') in late for j in range(k)), f'{n}: a later try exists only after an earlier one was ready too late'
    assert PROVEN[n]['fate'] == LATE or not any(m.startswith(base(n) + '_again') and list(PROVEN).index(m) > list(PROVEN).index(n) for m in PROVEN), f'{n}: tried again after it was used'
assert len({PROVEN[n]['payload'] for n in PROVEN}) == len(PROVEN), 'no two proofs gave the same payload'
# What the script and the pass below use: the payload, the transact data and the statement of each operation as settled.
payloads = [PROVEN[n]['payload'] for n in settled]; spp_data = [PROVEN[n]['spp'] for n in settled]; statements = [PROVEN[n]['st'] for n in settled]
WINDOW = {base(n): tuple(PROVEN[n]['window']) for n in settled + passed + stale}; window = lambda i: WINDOW[NAMES[i]]
MISSED = PROVEN[passed[0]]; EARLY = PROVEN[stale[0]]
assert EARLY['st'][20:22] == statements[5][20:22] != sealed_statements[5][20:22], 'the proof that went stale starts from the reserve notes the founder\'s exit starts from'
assert MISSED['st'][:17] == statements[2][:17] and MISSED['st'][20:] == statements[2][20:] and MISSED['window'][1] < WINDOW['remove'][0], 'the proof whose window passed asked for what the settled remove asks for, earlier'

# ----- this checker's script of the run -----
STAGED = {n: (WHO[i], payloads[i]) for i, n in enumerate(NAMES)}   # stage label -> (wallet that stages, payload)
STAGED.update({'remove_missed': (1, MISSED['payload']), 'trader_exit_early': (1, EARLY['payload'])})
staging = lambda label: [f'{label}-begin'] + [f'{label}-write{n}' for n in range(-(-len(STAGED[label][1]) // CHUNK))]
ordinary = lambda n: staging(n) + [f'{n}_before_window', f'{n}_rollback', n]
SCRIPT = [f'deposit-{k}' for k in range(4)] + MOVES[0:2]                               # four round deposits; the founder makes the two notes bootstrap takes
SCRIPT += ordinary('bootstrap') + ['stranger-deposit-0'] + MOVES[2:4]                  # the third wallet, before the recovery of version 1 reads; then the trader makes the two notes add takes
SCRIPT += ordinary('add')
SCRIPT += ['stranger-deposit-1'] + staging('remove_missed') + ['remove_missed_before_window', 'remove_missed_after_window', 'remove_missed-cancel'] + ordinary('remove')
SCRIPT += MOVES[4:5] + staging('buy') + ['buy_before_window', 'stranger-deposit-2', 'buy_rollback', 'buy']   # the note buy takes; the third wallet, between the proof of buy and its window
SCRIPT += MOVES[5:6] + ordinary('sell') + ['stranger-deposit-3']                       # the note sell takes; the third wallet, before the recovery of version 5 reads
SCRIPT += staging('founder_exit') + staging('trader_exit_early') + ['founder_exit_before_window', 'trader_exit_early_rollback', 'founder_exit_rollback', 'founder_exit', 'trader_exit_early', 'trader_exit_early-cancel']
SCRIPT += ['stranger-deposit-4'] + ordinary('trader_exit') + ['close_position0', 'close_position1'] + MOVES[6:]   # at the end the wallets take notes out
REFUSED = {f'{n}_before_window': (1, 7106) for n in NAMES}; REFUSED.update({f'{n}_rollback': (2, 7100) for n in NAMES})
REFUSED.update({'remove_missed_before_window': (1, 7106), 'remove_missed_after_window': (1, 7106), 'trader_exit_early_rollback': (2, 7100), 'trader_exit_early': (1, 7105)})
N = len(SCRIPT); assert N == len(set(SCRIPT)) == 93 and len(REFUSED) == 18 and set(REFUSED) < set(SCRIPT)
# What appends leaves to the tree, in ledger order, and how many: a deposit one, an operation its new notes, a wallet's
# own transaction the notes it makes for itself (the founder's two withdrawals make none).
grows = lambda l: 1 if 'deposit-' in l else OUTPUTS[NAMES.index(l)] if l in NAMES else MOVE_OUT[MOVES.index(l)] if l in MOVES else 0
APPENDS = [l for l in SCRIPT if grows(l)]; assert len(APPENDS) == 24 and [l for l in MOVES if not grows(l)] == MOVES[6:8]
first_leaf = lambda l: sum(grows(x) for x in APPENDS[:APPENDS.index(l)]); leaves_after = lambda n: sum(grows(x) for x in APPENDS[:n])
# Where the third wallet's five leaves fall. AHEAD: how many of them precede the new leaves of operation i (from the
# order of the script). TRAILING: the operations after which the third wallet deposits before the recovery tool reads,
# so that the state is recovered from a tree whose last leaf is a stranger's.
order = [l for l in SCRIPT if l in NAMES or l.startswith('stranger-deposit-')]
AHEAD = [sum(1 for l in order[:order.index(n)] if l.startswith('stranger')) for n in NAMES]; TRAILING = (0, 4)
assert AHEAD == [0, 1, 2, 3, 3, 4, 5] and all(order[order.index(NAMES[i]) + 1].startswith('stranger') for i in TRAILING), 'the third wallet\'s place in the script'
READ = [AHEAD[i] + (i in TRAILING) for i in range(7)]   # third-wallet leaves in the tree the recovery of state i reads
# COVER: the appends the recovery of state i has behind it; one root each. FIRST: the first new leaf of operation i.
COVER = [APPENDS.index(n) + 1 + (i in TRAILING) for i, n in enumerate(NAMES)]; FIRST = [first_leaf(n) for n in NAMES]; LEAVES = [leaves_after(COVER[i]) for i in range(7)]
STRANGER_LEAF = [first_leaf(f'stranger-deposit-{k}') for k in range(5)]
assert FIRST == [8, 15, 18, 25, 30, 34, 39] and LEAVES == [11, 17, 22, 28, 34, 38, 41] and COVER == [8, 11, 13, 16, 19, 20, 22] and STRANGER_LEAF == [10, 17, 24, 33, 38] and leaves_after(24) == 43, 'where the leaves fall'
# The recovery tool's reads of the tree alone: label, what the driver says of it, the appends behind it.
TREE_READS = [('start', 'before the founder funds bootstrap', 4), ('funded', 'before bootstrap', 6), ('0-bootstrap-funded', 'after trader funded add', APPENDS.index(MOVES[3]) + 1),
              ('2-remove-funded', 'after trader funded buy', APPENDS.index(MOVES[4]) + 1), ('3-buy-funded', 'after trader funded sell', APPENDS.index(MOVES[5]) + 1), ('end', 'after the withdrawals', 24)]
BEHIND = {label: n for label, _, n in TREE_READS}; BEHIND.update({f'{i}-{n}': COVER[i] for i, n in enumerate(NAMES)}); assert [BEHIND[l] for l, _, _ in TREE_READS] == [4, 6, 10, 14, 17, 24]
# Which read each proof is made from. The state: the recovery of the version before. The tree: the same read, or the
# read of the tree alone that followed the actor's own funding. A wallet's own transaction needs the tree only.
STATE_SOURCE = ['funded'] + [f'{v - 1}-{NAMES[v - 1]}' for v in range(1, 7)]; TREE_SOURCE = ['funded', '0-bootstrap-funded', '1-add', '2-remove-funded', '3-buy-funded', '4-sell', '5-founder_exit']
MOVE_SOURCE = ['start', 'start', '0-bootstrap', '0-bootstrap', '2-remove', '3-buy'] + ['6-trader_exit'] * 4
ROOT_READ = [BEHIND[l] for l in TREE_SOURCE]; LEAVES_READ = [leaves_after(BEHIND[l]) for l in TREE_SOURCE]; ROOT_THEN = [APPENDS.index(n) for n in NAMES]
assert ROOT_READ == [6, 10, 11, 14, 17, 19, 20] and ROOT_THEN == [6, 10, 12, 15, 17, 19, 21] and [BEHIND[l] for l in MOVE_SOURCE] == [4, 4, 8, 8, 13, 16, 22, 22, 22, 22], 'the roots the proofs name'
# ----- the wallets' own transactions: what the driver recorded, the request, the transact data -----
def transact_any(d):
    """The shielded pool's transact data as a wallet sends it itself, read from the front to the end: as transact()
    above, and also what it pays out in public (kind 1: lamports, kind 3: token units)."""
    p = 57; n = d[p]; p += 1; transfers = []
    for _ in range(n):
        kind = d[p]; assert kind in (1, 3), 'transact data: a public transfer that is not a withdrawal'; transfers.append((kind, num(d[p + 1:p + 9]))); p += 9 + (1 if kind == 3 else 0)
    assert d[p:p + 2] == bytes(2), 'transact data: no data hashes'; p += 2; n = d[p]; p += 1; outs = []
    for _ in range(n):
        h = d[p:p + 32]; p += 32; assert d[p] in (0, 1), 'transact data: owner tag'; owner = d[p:p + (33 if d[p] == 0 else 2)]; p += len(owner)
        assert d[p] in (0, 1), 'transact data: ciphertext option'; size = num(d[p + 1:p + 3]) if d[p] else None; p += 1 + (2 + size if size is not None else 0)
        outs.append((h, owner, size))
    assert d[p] == 0, 'transact data: no messages'; h = d[p + 1:p + 33]; circuit = d[p + 33:p + 38]; proof = d[p + 38:p + 230]; p += 230; n_in = d[p]
    nullifiers = [d[p + 1 + 33 * j:p + 33 + 33 * j] for j in range(n_in)]; assert all(d[p + 33 + 33 * j] == 0 for j in range(n_in)), 'transact data: inputs of tree 0'; p += 1 + 33 * n_in
    assert d[p] == 1 and p + 5 == len(d), 'transact data: one tree context, and nothing after it'
    return {'expiry': num(d[:8]), 'view': d[8:41], 'salt': d[41:57], 'transfers': transfers, 'outputs': outs, 'hash': h, 'circuit': circuit, 'proof': proof, 'nullifiers': nullifiers, 'root_index': num(d[p + 1:p + 3]), 'nullifier_root_index': num(d[p + 3:p + 5])}
for i, n in enumerate(NAMES):   # the two readers agree on the operations' transact data
    a_ = transact(spp_data[i], INPUTS[i]); b_ = transact_any(spp_data[i]); assert b_['transfers'] == [] and all(a_[k] == b_[k] for k in a_), f'{n}: transact data read from the front'
WALLET_TX = {}
assert [m_['name'] for m_ in run['moves']] == MOVES, 'the driver\'s record of the wallets\' transactions'
for k, m_ in enumerate(run['moves']):
    n = MOVES[k]; source = 'recovery/' + MOVE_SOURCE[k]
    assert set(m_) == {'name', 'move', 'tree', 'asked_at_slot', 'ready_at_slot', 'seconds', 'slot'} and (m_['move'], m_['tree']) == (k, source) and m_['asked_at_slot'] <= m_['ready_at_slot'] <= m_['slot'], f'{n}: the driver\'s record of it'
    assert (lv / f'{n}.request').read_text() == f'name {n}\nmove {k}\ntree {source}\n', f'{n}: the request the driver wrote'
    data = (lv / f'{n}.spp.bin').read_bytes(); x = transact_any(data)
    assert (lv / f'{n}.data').read_bytes() == bytes([SPP_TRANSACT]) + data and (lv / f'{n}.program').read_bytes() == SPP and len((lv / f'{n}.metas').read_bytes()) % 34 == 0, f'{n}: the instruction the prove command wrote'
    # The plan's nullifiers and notes; the shape; the root of the read it was made from; what it pays out.
    assert x['nullifiers'] == mnulls[k] and [o_[0] for o_ in x['outputs']] == MCOMMITS[k] and x['circuit'][-3:] == bytes([*MOVE_SHAPE[k], 3]) and x['expiry'] == SPP_EXPIRY and x['nullifier_root_index'] == 0, f'{n}: nullifiers, new notes and shape'
    assert x['transfers'] == ([(3 if MOVE_ASSET[k] else 1, PAID_OUT[k])] if PAID_OUT[k] else []) and x['root_index'] == BEHIND[MOVE_SOURCE[k]], f'{n}: what it pays out, and the root it names'
    assert all(o_[1] == bytes([1, 0]) and o_[2] for o_ in x['outputs']), f'{n}: every note it makes is marked as owned by the signer and has a ciphertext'
    WALLET_TX[n] = {**m_, 'spp': data, 'x': x}
assert len({w_['spp'] for w_ in WALLET_TX.values()}) == 10 and len({w_['x']['proof'] for w_ in WALLET_TX.values()} | {p_['x']['proof'] for p_ in PROVEN.values()}) == 10 + len(PROVEN), 'ten transact data, and no proof twice'
# ----- every transaction: bytes, signatures, message, ledger record, snapshots -----
def compact(b, p):
    n = shift = 0
    while True:
        x = b[p]; p += 1; n |= (x & 127) << shift; shift += 7
        if x < 128: return n, p
def decode(tx):
    n, p = compact(tx, 0); sigs = [tx[p + 64 * i:p + 64 * i + 64] for i in range(n)]; p += 64 * n; msg = tx[p:]
    assert msg[0] < 128, 'legacy message'
    required, ro_signed, ro_unsigned = msg[0], msg[1], msg[2]; k, q = compact(msg, 3); keys = [msg[q + 32 * i:q + 32 * i + 32] for i in range(k)]; q += 32 * k + 32
    assert n == required >= 1 and len(set(keys)) == k
    flags = lambda i: (i < required, i < required - ro_signed if i < required else i < k - ro_unsigned)
    count, q = compact(msg, q); out = []
    for _ in range(count):
        prog = keys[msg[q]]; m, q = compact(msg, q + 1); idx = list(msg[q:q + m]); q += m; d, q = compact(msg, q); data = msg[q:q + d]; q += d
        out.append((prog, [(keys[j], *flags(j)) for j in idx], data))
    assert q == len(msg)
    return sigs, msg, keys[:required], out
genesis = json.loads((e / 'snapshots/000-genesis.json').read_text())['accounts']
START = ['founder', 'trader', 'stranger', 'tree', 'sol_vault', 'cpi_authority', 'spl_vault', 'mint', 'founder_token', 'trader_token']
assert sorted(n for n, v in genesis.items() if v is not None) == sorted(START), 'starting accounts'
ATA = un58('ATokenGPvbdGVxr1b2hvZbsiqW5xWH25efTNsLJA8knL')
key_of = {'founder': wallet[0], 'trader': wallet[1], 'stranger': stranger, 'tree': tree, 'mint': BASE, 'sol_vault': pda([b'sol_interface', b'\0'], SPP), 'cpi_authority': pda([b'cpi_authority'], SPP), 'spl_vault': pda([b'spl_asset_vault', BASE], SPP),
          'founder_token': pda([wallet[0], TOKEN, BASE], ATA), 'trader_token': pda([wallet[1], TOKEN, BASE], ATA), 'pool': pool, 'position0': positions[0], 'position1': positions[1]}
key_of.update({f'record-{i}-{j}': k for i, ks in enumerate(records) for j, k in enumerate(ks)}); key_of.update({f'mrecord-{i}-{j}': k for i, ks in enumerate(mrecords) for j, k in enumerate(ks)})
assert len(set(key_of.values())) == len(key_of) == 49
raw = lambda row: b'' if row is None else base64.b64decode(row['data'])
tok = lambda row: num(raw(row)[64:72])
for n in START: assert genesis[n]['owner'] == b58({'founder': SYSTEM, 'trader': SYSTEM, 'stranger': SYSTEM, 'sol_vault': SYSTEM, 'cpi_authority': SYSTEM, 'tree': SPP}.get(n, TOKEN)) and not genesis[n]['executable'], f'{n}: owner at genesis'
assert genesis['founder']['lamports'] == genesis['trader']['lamports'] == genesis['stranger']['lamports'] == 100_000_000_000 and genesis['stranger']['space'] == 0 and genesis['sol_vault']['lamports'] == rent(0) and (genesis['sol_vault']['space'], genesis['tree']['space']) == (0, 40080)
for role, w in enumerate(WALLET):
    t_ = raw(genesis[w + '_token']); assert len(t_) == 165 and t_[:32] == BASE and t_[32:64] == wallet[role] and num(t_[64:72]) == 15_000_000_000 and t_[108] == 1, f'{w}: token account'
v_ = raw(genesis['spl_vault']); assert len(v_) == 165 and v_[:32] == BASE and v_[32:64] == key_of['cpi_authority'] and num(v_[64:72]) == 0, 'the custody token account belongs to the shielded pool'
mint_data = raw(genesis['mint']); assert len(mint_data) == 82 and num(mint_data[36:44]) == 30_000_000_000, 'synthetic mint supply'
def rows(snapshot, tag):
    for n, v in snapshot.items():
        if v is None: continue
        k = un58(v['pubkey']); assert key_of.setdefault(n, k) == k, f'{tag}: {n} is not at its address'
        if n.startswith('stage-'): assert n == 'stage-' + k.hex()[:16], f'{tag}: {n}'
        if 'data' in v: assert sha(raw(v)) == v['sha256'] and len(raw(v)) == v['space'], f'{tag}: {n} data hash'
        else: assert n == 'tree', f'{tag}: {n} has no data'
    return snapshot
rows(genesis, 'genesis')
steps = []
for f in sorted((e / 'tx').iterdir()):
    assert re.fullmatch(r'\d{3}-[a-z0-9_-]+\.json', f.name), f'unexpected evidence file {f.name}'
    steps.append(json.loads(f.read_text()))
assert [s['label'] for s in steps] == SCRIPT and [s['number'] for s in steps] == list(range(1, N + 1)), 'the run is not the scripted sequence of transactions'
assert sorted(f.name for f in (e / 'snapshots').iterdir()) == sorted(['000-genesis.json', '999-final.json'] + [f'{s["number"]:03d}-{s["label"]}.{x}.json' for s in steps for x in ('before', 'after')])
final_list = json.loads((e / 'finalized.json').read_text()); assert len(final_list['transactions']) == N
previous = genesis; fees = [0, 0, 0]; log = []; seen = set(); name_of = {}
for s, fin in zip(steps, final_list['transactions']):
    tag = f'{s["number"]:03d}-{s["label"]}'; tx = base64.b64decode(s['raw_base64']); sigs, msg, signers, ixs = decode(tx)
    assert len(tx) == s['bytes'] <= 1232 and sha(msg) == s['message_sha256'] and b58(sigs[0]) == s['signature'] == fin['signature'] and fin['label'] == s['label'] and s['signature'] not in seen, f'{tag}: bytes and signature'
    seen.add(s['signature'])
    assert all(verify(k, msg, g) for k, g in zip(signers, sigs)), f'{tag}: a signature does not verify'
    assert set(signers) <= set(wallet) | {stranger} and signers[0] == key_of[s['fee_payer']] and s['fee_payer'] in PAYERS, f'{tag}: signers'
    assert ixs[0] == (BUDGET, [], bytes([2]) + (1_400_000).to_bytes(4, 'little')) and all(p in (APP, SPP) for p, _, _ in ixs[1:]) and len(ixs) in (2, 3), f'{tag}: instructions'
    assert all(not signed for p, m, _ in ixs for k, signed, _ in m if k not in wallet + [stranger]), f'{tag}: an address without a key is marked as a signer'
    want = None if s['label'] not in REFUSED else {'InstructionError': [REFUSED[s['label']][0], {'Custom': REFUSED[s['label']][1]}]}
    assert s['err'] == s['status_err'] == fin['err'] == want and (s['slot'], s['fee']) == (fin['slot'], fin['fee']) and s['fee'] == FEE * len(sigs) and 0 < s['compute_units'] <= 1_400_000, f'{tag}: ledger record'
    b = json.loads((e / f'snapshots/{tag}.before.json').read_text()); a = json.loads((e / f'snapshots/{tag}.after.json').read_text())
    assert b['commitment'] == a['commitment'] == 'confirmed' and b['slot'] <= s['slot'] <= a['slot'], f'{tag}: snapshot slots'
    b, a = rows(b['accounts'], tag), rows(a['accounts'], tag); live = lambda x: {k: v for k, v in x.items() if v is not None}
    assert live(b) == live(previous) and set(b) == set(a) and set(previous) <= set(b), f'{tag}: state changed between transactions'
    payer = s['fee_payer']; fees[PAYERS.index(payer)] += s['fee']; changed = {n for n in b if b[n] != a[n]}
    if want is not None:
        assert changed == {payer} and {**b[payer], 'lamports': 0} == {**a[payer], 'lamports': 0} and b[payer]['lamports'] - a[payer]['lamports'] == s['fee'], f'{tag}: a refused transaction changed more than the fee'
    log.append({'tag': tag, 'label': s['label'], 'slot': s['slot'], 'payer': payer, 'signers': signers, 'ixs': ixs[1:], 'b': b, 'a': a, 'changed': changed, 'logs': s['logs'], 'fee': s['fee'], 'cu': s['compute_units'], 'inner': s['inner']})
    previous = a
last = json.loads((e / 'snapshots/999-final.json').read_text())
assert last['commitment'] == 'finalized' and rows(last['accounts'], 'final') == previous and last['slot'] >= log[-1]['slot'], 'finalized state'
name_of = {k: n for n, k in key_of.items()}; assert len(name_of) == len(key_of)
by = {t['label']: t for t in log}; end = last['accounts']

said = lambda t, text: any(text in l for l in t['logs'])
failed = lambda t, program, code: said(t, f'Program {b58(program)} failed: custom program error: {hex(code)}')
moved = lambda t, n: (0 if t['a'][n] is None else t['a'][n]['lamports']) - (0 if t['b'][n] is None else t['b'][n]['lamports'])
def only(t, *allowed): assert t['changed'] <= set(allowed), f'{t["tag"]}: unexpected change in {sorted(t["changed"] - set(allowed))}'
def flags(t, metas, signers, readonly):
    for k, sg, wr in metas: assert sg == (k in signers) and wr == (k not in readonly), f'{t["tag"]}: account flags of {name_of.get(k, k.hex())}'
def execute_keys(i, role=None, payload=None):
    role = WHO[i] if role is None else role; actor = wallet[role]
    owners = [actor] if i == 0 else [pool] + ([actor] if OWNERS[i] == 2 else [])
    return [pool, positions[role], actor, tree, SPP, SYSTEM, tree] + records[i] + owners + [stage_of(role, payloads[i] if payload is None else payload)]
def stage_row(row, role, payload, expiry=None):
    d = raw(row); assert row is not None and row['owner'] == b58(APP) and row['lamports'] == rent(4212) and len(d) == 4212, 'stage account'
    assert d[:104] == b'GDRSTAG1' + wallet[role] + pool + digest_of(payload) and num(d[114:116]) == len(payload) and (expiry is None or num(d[104:112]) == expiry), 'stage header'
    return num(d[104:112]), d[116:116 + num(d[112:114])], d[116 + num(d[112:114]):]
def executes(t, i, role=None, payload=None, keys=None, signers=None, readonly=()):
    """The transaction's first instruction is `execute` for operation i, from a complete stage holding `payload`."""
    role = WHO[i] if role is None else role; payload = payloads[i] if payload is None else payload; prog, metas, data = t['ixs'][0]
    keys = execute_keys(i, role, payload) if keys is None else keys
    assert prog == APP and data == bytes([10]) + digest_of(payload) and [m[0] for m in metas] == keys, f'{t["tag"]}: execute instruction'
    flags(t, metas, {wallet[role]} if signers is None else signers, {SPP, SYSTEM, *readonly})
    assert keys[-1] in name_of, f'{t["tag"]}: no stage account exists at the address of this payload'
    expiry, written, rest = stage_row(t['b'][name_of[keys[-1]]], role, payload); assert written == payload and not any(rest), f'{t["tag"]}: the stage does not hold the complete payload'
    return expiry
def cpi(t, data, keys):
    """The program handed the shielded pool exactly the transact data of the staged payload, on the accounts between actor and stage."""
    calls = [x for x in t['inner'] if x['program'] == b58(SPP) and x['stack_height'] == 2]
    assert len(calls) == 1 and calls[0]['outer_index'] == 1 and calls[0]['data_sha256'] == sha(bytes([SPP_TRANSACT]) + data) and calls[0]['accounts'] == [b58(k) for k in keys[2:-1]], f'{t["tag"]}: shielded pool CPI'
    assert said(t, 'GHOST_V46D_APPLICATION_PROOF_ACCEPTED') and said(t, 'GHOST_V46D_CPI_ENTER') and said(t, 'GHOST_V46D_CPI_RETURNED') and said(t, f'Program {b58(SPP)} success'), f'{t["tag"]}: program log'

# ----- one pass, in ledger order -----
open_stages = {}; queue = 0; pool_bytes = None; opened = []; hidden = []; shares = [None, None]; deposit_slots = []; foreign_slots = []; op_slots = []; move_slots = []; taken = [[0, 0], [0, 0]]; summary = []; cost = [0, 0]; out = [[0, 0], [0, 0]]; closed = 0
for position, t in enumerate(log):
    label = t['label']; w = t['payer']; role = WALLET.index(w) if w in WALLET else None; m = re.fullmatch(r'(\w+?)-(begin|write(\d+)|cancel)', label) if 'deposit-' not in label else None
    if label.startswith('deposit-'):
        k = int(label[8:]); r_, asset, amount = DEPOSITS[k]; (prog, metas, data), = t['ixs']
        assert role == r_ and t['signers'] == [wallet[role]] and prog == SPP and data[0] == SPP_DEPOSIT and not said(t, b58(APP)), f'{label}: instruction'
        if asset == 0: assert moved(t, 'sol_vault') == amount and moved(t, w) == -amount - t['fee'], f'{label}: lamports moved'; only(t, w, 'sol_vault', 'tree')
        else: assert tok(t['a']['spl_vault']) - tok(t['b']['spl_vault']) == amount == tok(t['b'][w + '_token']) - tok(t['a'][w + '_token']) and moved(t, w) == -t['fee'], f'{label}: tokens moved'; only(t, w, w + '_token', 'spl_vault', 'tree')
        assert moved(t, 'tree') == 0 and 'tree' in t['changed'], f'{label}: tree'; deposit_slots.append(t['slot'])
    elif m:
        stage_label, kind = m.group(1), m.group(2); r_, payload = STAGED[stage_label]; key = stage_of(r_, payload); assert key in name_of, f'{label}: no stage account exists at the address of this payload'; n = name_of[key]; (prog, metas, data), = t['ixs']
        assert role == r_ and t['signers'] == [wallet[role]] and prog == APP and [x[0] for x in metas] == [pool, wallet[role], key] + ([SYSTEM] if kind == 'begin' else []), f'{label}: accounts'
        flags(t, metas, {wallet[role]}, {pool, SYSTEM})
        if kind == 'begin':
            expiry = num(data[33:41])
            assert data == bytes([7]) + digest_of(payload) + data[33:41] + len(payload).to_bytes(2, 'little') and t['slot'] < expiry <= t['slot'] + 32 and n not in open_stages and t['b'][n] is None, f'{label}: begin'
            _, written, rest = stage_row(t['a'][n], r_, payload, expiry); assert written == b'' and not any(rest) and moved(t, w) == -rent(4212) - t['fee'], f'{label}: a new stage is empty and its rent is paid by the actor'; only(t, w, n); open_stages[n] = [stage_label, expiry, 0]
        elif kind == 'cancel':
            assert data == bytes([9]) + digest_of(payload) and open_stages.pop(n)[0] == stage_label and t['a'][n] is None and moved(t, w) == rent(4212) - t['fee'], f'{label}: cancel'; only(t, w, n)
        else:
            held = open_stages[n]; offset = CHUNK * int(m.group(3)); chunk = payload[offset:offset + CHUNK]
            assert held[0] == stage_label and held[2] == offset and data == bytes([8]) + digest_of(payload) + offset.to_bytes(2, 'little') + chunk and t['slot'] <= held[1], f'{label}: write'
            held[2] += len(chunk); _, written, rest = stage_row(t['a'][n], r_, payload, held[1]); assert written == payload[:held[2]] and not any(rest) and moved(t, w) == -t['fee'], f'{label}: staged bytes'; only(t, w, n)
    elif label.startswith('stranger-deposit-'):
        # The third wallet: a plain deposit into the shielded pool, signed by nobody of the pool, the program not involved.
        k = int(label[17:]); (prog, metas, data), = t['ixs']
        assert w == 'stranger' and t['signers'] == [stranger] and prog == SPP and data[0] == SPP_DEPOSIT and not said(t, b58(APP)) and k == len(foreign_slots), f'{label}: instruction'
        assert moved(t, 'sol_vault') == STRANGER[k] and moved(t, w) == -STRANGER[k] - t['fee'] and moved(t, 'tree') == 0 and 'tree' in t['changed'], f'{label}: lamports moved'; only(t, w, 'sol_vault', 'tree')
        foreign_slots.append(t['slot'])
    elif label in MOVES:
        # A wallet's own transaction: one instruction of the shielded pool itself, signed by that wallet alone. The pool's
        # program is not involved, and nothing in the instruction names the pool.
        k = MOVES.index(label); n_in = MOVE_IN[k]; paid = PAID_OUT[k]; (prog, metas, data), = t['ixs']; recs = [f'mrecord-{k}-{j}' for j in range(n_in)]
        assert role == MOVE_WHO[k] and t['signers'] == [wallet[role]] and prog == SPP and data == bytes([SPP_TRANSACT]) + WALLET_TX[label]['spp'] and not said(t, b58(APP)) and t['slot'] == WALLET_TX[label]['slot'], f'{label}: instruction'
        extra = [] if not paid else [key_of['sol_vault'], wallet[role]] if MOVE_ASSET[k] == 0 else [key_of['cpi_authority'], BASE, key_of['spl_vault'], key_of[w + '_token'], TOKEN]
        assert [x_[0] for x_ in metas] == [wallet[role], tree, SPP, SYSTEM, tree] + mrecords[k] + [wallet[role]] + extra and pool not in [x_[0] for x_ in metas], f'{label}: accounts'
        flags(t, metas, {wallet[role]}, {SPP, SYSTEM} | ({key_of['cpi_authority'], BASE, TOKEN} if paid and MOVE_ASSET[k] else set()))
        # The accounts the prove command handed the driver are these, in this order; no flag it asked for is missing.
        file_ = (lv / f'{label}.metas').read_bytes(); handed = [(file_[j:j + 32], file_[j + 32], file_[j + 33]) for j in range(0, len(file_), 34)]
        assert [h_[0] for h_ in handed] == [x_[0] for x_ in metas] and all(h_[1] in (0, 1) and h_[2] in (0, 1) and h_[1] <= x_[1] and h_[2] <= x_[2] for h_, x_ in zip(handed, metas)), f'{label}: the accounts the prove command handed over'
        assert all(x_['program'] in (b58(SYSTEM), b58(SPP), b58(TOKEN)) for x_ in t['inner']) and sum(1 for x_ in t['inner'] if x_['program'] == b58(TOKEN)) == (1 if paid and MOVE_ASSET[k] else 0), f'{label}: what the shielded pool called'
        for j in range(n_in):
            queue += 1; x = t['a'][recs[j]]
            assert t['b'][recs[j]] is None and x['owner'] == b58(SPP) and x['lamports'] == rent(11) and raw(x) == b'\x08' + queue.to_bytes(8, 'little') + bytes(2), f'{label}: nullifier record {j}'
        cost[role] += TREE_FEE; taken[role][MOVE_ASSET[k]] += paid
        assert moved(t, 'tree') == TREE_FEE - n_in * rent(11) and 'tree' in t['changed'] and t['b']['pool'] == t['a']['pool'], f'{label}: the tree is paid its fee and pays for the records; the pool account is not touched'
        if not paid: assert moved(t, w) == -t['fee'] - TREE_FEE and moved(t, 'sol_vault') == 0, f'{label}: lamports'; only(t, w, 'tree', *recs)
        elif MOVE_ASSET[k] == 0: assert moved(t, 'sol_vault') == -paid and moved(t, w) == paid - t['fee'] - TREE_FEE, f'{label}: lamports paid out to the wallet'; only(t, w, 'tree', 'sol_vault', *recs)
        else:
            assert tok(t['b']['spl_vault']) - tok(t['a']['spl_vault']) == paid == tok(t['a'][w + '_token']) - tok(t['b'][w + '_token']) and moved(t, w) == -t['fee'] - TREE_FEE and moved(t, 'sol_vault') == 0, f'{label}: base units paid out to the wallet'
            only(t, w, 'tree', 'spl_vault', w + '_token', *recs)
        move_slots.append(t['slot'])
    elif label in ('remove_missed_before_window', 'remove_missed_after_window'):
        # A complete, correct proof pair for remove whose window is not open: refused for the slot alone, both times.
        S, E = MISSED['window']; expiry = executes(t, 2, payload=MISSED['payload'])
        assert role == 1 and t['signers'] == [wallet[1]] and len(t['ixs']) == 1 and num(pool_bytes[232:240]) == 2 and not said(t, 'GHOST_V46D_') and t['slot'] <= expiry, f'{label}: the pool is at version 2 and the stage is alive'
        if label.endswith('before_window'): assert t['slot'] < S, f'{label}: slot {t["slot"]} is not before the window {S}..{E}'
        else: assert E < t['slot'] < by['remove-begin']['slot'] and t['ixs'] == by['remove_missed_before_window']['ixs'] and log[position + 1]['label'] == 'remove_missed-cancel', f'{label}: slot {t["slot"]} is not after the window {S}..{E}'
    elif label in ('trader_exit_early_rollback', 'trader_exit_early'):
        # The trader's proof for version 5, with the founder's accounts except the actor's own: its wallet, its position.
        S, E = EARLY['window']; keys = execute_keys(5, role=1, payload=EARLY['payload']); expiry = executes(t, 5, role=1, payload=EARLY['payload'], keys=keys)
        assert role == 1 and t['signers'] == [wallet[1]] and S <= t['slot'] <= E and t['slot'] <= expiry, f'{label}: inside its own window, with its stage alive'
        if label.endswith('_rollback'):
            # While the pool is at version 5 the whole operation runs: both proofs are accepted and version 6 is written.
            # Only the second instruction fails. Nothing is kept (checked above: fee only).
            assert t['ixs'][1:] == [(APP, [], bytes([0]))] and num(pool_bytes[232:240]) == 5 and t['slot'] < by['founder_exit']['slot'], f'{label}: before the founder settles'
            cpi(t, EARLY['spp'], keys); assert said(t, f'GHOST_V46D_CHECKPOINT_WRITTEN version=6 supply={EARLY_SUPPLY}') and said(t, f'GHOST_V46D_RENT_REFUNDED {rent(4212)}'), f'{label}: program log'
        else:
            # The founder has settled: the pool is at version 6. The same instruction is refused before any proof is looked at.
            assert t['ixs'] == by['trader_exit_early_rollback']['ixs'][:1] and num(pool_bytes[232:240]) == 6 and by['founder_exit']['slot'] < t['slot'] and not said(t, 'GHOST_V46D_'), f'{label}: after the founder settled'
            assert log[position + 1]['label'] == 'trader_exit_early-cancel', f'{label}: the stale stage is cancelled'
    elif label in NAMES or label.endswith(('_rollback', '_before_window')):
        name = label.rsplit('_', 2)[0] if label.endswith('_before_window') else label.rsplit('_', 1)[0] if label.endswith('_rollback') else label
        i = NAMES.index(name); S, E = window(i); st = statements[i]; keys = execute_keys(i); sn = name_of[keys[-1]]
        assert role == WHO[i] and t['signers'] == [wallet[role]] and open_stages[sn][0] == name, f'{label}: actor and stage'
        expiry = executes(t, i)
        if label.endswith('_before_window'):
            # Complete on the ledger and identical to the instruction that later settles; refused only because of the slot.
            assert len(t['ixs']) == 1 and t['slot'] < S and t['slot'] <= expiry and t['ixs'] == by[name]['ixs'] and not said(t, 'GHOST_V46D_'), f'{label}: before the window'
            continue
        assert S <= t['slot'] <= E and t['slot'] <= expiry, f'{label}: slot {t["slot"]} is outside the window {S}..{E} its proof names'
        cpi(t, spp_data[i], keys); assert said(t, f'GHOST_V46D_CHECKPOINT_WRITTEN version={i + 1} supply={supply_after[i]}') and said(t, f'GHOST_V46D_RENT_REFUNDED {rent(4212)}'), f'{label}: program log'
        if label.endswith('_rollback'):
            # The whole operation ran, the second instruction failed, and nothing was kept (checked above: fee only).
            assert t['ixs'][1:] == [(APP, [], bytes([0]))] and log[position + 1]['label'] == name and log[position + 1]['ixs'] == t['ixs'][:1], f'{label}: rollback twin'
            continue
        assert len(t['ixs']) == 1 and open_stages.pop(sn)[0] == name and t['a'][sn] is None, f'{name}: the stage is closed by its execution'
        # Pool state: the statement's successor, reached from its predecessor. Configuration, version, share supply, state
        # hash and key commitment are the bytes Mollusk produced in V46D3 for the sealed proofs of the same operation.
        p = raw(t['a']['pool']); reference = (c2 / f'{i}-{name}.pool.bin').read_bytes()
        assert t['a']['pool']['owner'] == b58(APP) and t['a']['pool']['lamports'] == rent(P_LEN) and len(p) == P_LEN and p[:280] == reference[:280] and p[P_KEY:P_NONCE] == reference[P_KEY:P_NONCE] and (p[280:P_KEY] != reference[280:P_KEY]) == (i < 6), f'{name}: pool against V46D3'
        assert p == b'GDRPOOL3' + b''.join(st[:7]) + (i + 1).to_bytes(8, 'little') + supply_after[i].to_bytes(8, 'little') + st[8] + st[22] + st[23] + st[26] + st[24] + b''.join(st[27:34]) + t['slot'].to_bytes(8, 'little'), f'{name}: pool state and checkpoint'
        assert p == (c / f'ledger-state/pool.{i}-{name}.bin').read_bytes(), f'{name}: the pool account file of the driver'
        # The checkpoint, decrypted here with this version's key; accepted only if it opens what the account stores.
        k = KEYS[i]; assert num(st[26]) == key_commitment(k) and num(st[25]) == (0 if i == 0 else key_commitment(KEYS[i - 1])), f'{name}: key commitments of the statement'
        plain = decrypt(p, k); assert plain[:4] == oracle_rows[i], f'{name}: the checkpoint does not hold the reserves the oracle reaches'
        assert opens(p, plain, pool), f'{name}: the decrypted checkpoint does not open the state hash and reserve commitments'
        for wrong in ((KEYS[i - 1] if i else 0), next_pool_key(k), (k + 1) % R): assert key_commitment(wrong) != num(p[P_KEY:P_NONCE]) and not opens(p, decrypt(p, wrong), pool), f'{name}: a wrong key opens the checkpoint'
        notes = [reserve_note(pool, BASE, plain[0], plain[5]), reserve_note(pool, SYSTEM, plain[1] + plain[2], plain[6])] if supply_after[i] else []
        if notes: assert [n_[1].to_bytes(32, 'big') for n_ in notes] == nulls[i + 1][:2], f'{name}: the reserve notes of the checkpoint are not the ones the next operation spends'
        else: assert plain[5:] == [0, 0] and i == 6, f'{name}: closed pool checkpoint'
        opened.append({'plain': plain, 'notes': notes, 'key': k})
        hidden += [(f'{name}: reserve {j}', v, 8) for j, v in enumerate(plain[:4]) if v] + [(f'{name}: amount moved', v, 8) for v in MOVED[i]]
        hidden += [(f'{name}: state salt', plain[4], 32), (f'{name}: pool key', k, 32)] + [(f'{name}: reserve blinding {j}', plain[5 + j], 32) for j in range(2) if plain[5 + j]]
        if pool_bytes is None: assert i == 0 and t['b']['pool'] is None and num(st[13]) == num(st[11]) == 0 and st[20] == st[21] == st[25] == bytes(32) and num(st[15]) == 4, 'bootstrap starts from no pool account, zero anchors and no prior key'
        else: assert raw(t['b']['pool']) == pool_bytes and (num(pool_bytes[232:240]), pool_bytes[240:248], pool_bytes[248:280], pool_bytes[280:312], pool_bytes[312:344]) == (i, st[13][:8], st[7], st[20], st[21]) and pool_bytes[P_KEY:P_NONCE] == st[25], f'{name}: predecessor'
        pool_bytes = p; created = shares[role] is None; assert num(st[11]) == (shares[role] or 0) and num(st[13]) == (supply_after[i - 1] if i else 0), f'{name}: prior shares and supply'
        shares[role] = shares_after[i][role]
        for r_ in range(2):
            row = t['a'][f'position{r_}']
            if shares[r_] is None: assert row is None, f'{name}: position {r_} exists before its owner acted'
            else: assert raw(row) == b'GDRPOSN1' + pool + wallet[r_] + shares[r_].to_bytes(8, 'little') == (c2 / f'{i}-{name}.position{r_}.bin').read_bytes() and row['lamports'] == rent(80) and row['owner'] == b58(APP), f'{name}: position {r_}'
        for j in range(INPUTS[i]):
            queue += 1; x = t['a'][f'record-{i}-{j}']
            assert t['b'][f'record-{i}-{j}'] is None and x['owner'] == b58(SPP) and x['lamports'] == rent(11) and raw(x) == b'\x08' + queue.to_bytes(8, 'little') + bytes(2), f'{name}: nullifier record {j}'
        paid = t['fee'] + TREE_FEE + (rent(P_LEN) if i == 0 else 0) + (rent(80) if created else 0) - rent(4212); cost[role] += TREE_FEE + (rent(P_LEN) if i == 0 else 0)
        assert moved(t, w) == -paid and moved(t, 'tree') == TREE_FEE - INPUTS[i] * rent(11) and moved(t, 'sol_vault') == 0, f'{name}: lamports'
        only(t, w, 'pool', f'position{role}', 'tree', sn, *[f'record-{i}-{j}' for j in range(INPUTS[i])])
        assert 'tree' in t['changed'], f'{name}: the tree'
        op_slots.append(t['slot']); summary.append({'name': name, 'wallet': w, 'slot': t['slot'], 'window_chosen_when_proving': [S, E], 'version': i + 1, 'share_supply': supply_after[i], 'compute_units': t['cu'], 'rollback_slot': log[position - 1]['slot'], 'refused_before_window_at_slot': by[f'{name}_before_window']['slot']})
    elif label in ('close_position0', 'close_position1'):
        r_ = int(label[14]); (prog, metas, data), = t['ixs']; assert (prog, data) == (APP, bytes([12])) and [x[0] for x in metas] == [pool, wallet[role], positions[r_]] and t['signers'] == [wallet[role]] and num(pool_bytes[240:248]) == 0, f'{label}: instruction'
        flags(t, metas, {wallet[role]}, {pool})
        assert role == r_ and shares[r_] == 0 and t['a'][f'position{r_}'] is None and moved(t, w) == rent(80) - t['fee'], f'{label}: rent returned to the owner'; only(t, w, f'position{r_}'); closed += 1
    else: raise AssertionError(f'{label}: not in the script')
assert not open_stages and queue == 36 and closed == 2 and len(op_slots) == 7 and len(deposit_slots) == 4 and len(foreign_slots) == 5 and len(move_slots) == 10 and len(opened) == 7, 'stages, records, positions and operations at the end'
# Who refused: the program, every time. The shielded pool was never asked to refuse anything in this run.
for label, (index, code) in REFUSED.items():
    assert failed(by[label], APP, code) and not failed(by[label], SPP, code), f'{label}: the refusing program'
slots = [by[l]['slot'] for l in APPENDS]
assert slots == sorted(set(slots)) and len(slots) == 24 and deposit_slots[-1] < by[MOVES[0]]['slot'] and [t['slot'] for t in log] == sorted(t['slot'] for t in log), 'every tree append in its own slot, the four deposits before anything else'
assert (num(pool_bytes[232:240]), num(pool_bytes[240:248]), pool_bytes[280:344]) == (7, 0, bytes(64)) and raw(end['pool']) == pool_bytes, 'the pool is closed at version 7'
funded_tree = (c / 'ledger-state/tree.funded.bin').read_bytes(); ref = (c / 'reference/funded.tree.bin').read_bytes()   # the tree the pinned program built under Mollusk from the same four deposits
assert funded_tree[:120] + funded_tree[128:] == ref[:120] + ref[128:] and num(funded_tree[120:128]) == deposit_slots[-1] and sha(funded_tree) == by['deposit-3']['a']['tree']['sha256'] and len(ref) == 40080 and ref != (fx / 'funded.tree.bin').read_bytes(), 'funded tree'
final_tree = (c / 'ledger-state/tree.final.bin').read_bytes()
assert (num(final_tree[72:80]), num(final_tree[112:114]), num(final_tree[120:128])) == (43, 24, move_slots[-1]) and sha(final_tree) == end['tree']['sha256'] and len(final_tree) == 40080, 'final tree: forty-three leaves, twenty-four roots after the empty one'

# ----- what is where at the end -----
# The pool is closed and holds no reserve. The founder has taken out everything it had: by the oracle, 15,000,000,000 +
# flow base units and 20,000,000,000 + flow lamports. The trader has taken out round amounts; the rest is two notes in
# the shielded pool. The third wallet's five notes are its five deposits. Every leaf is opened further below.
for role, w in enumerate(WALLET):
    assert taken[role] == ([PAID_OUT[7], PAID_OUT[6]] if role == 0 else ROUND) and tok(end[w + '_token']) == taken[role][1], f'{w}: what it took out'
    assert end[w]['lamports'] == 100_000_000_000 - HAVE[0] + taken[role][0] - fees[role] - cost[role], f'{w}: lamports after its deposit, its withdrawal, fees and rent'
assert end['stranger']['lamports'] == 100_000_000_000 - sum(STRANGER) - fees[2] and fees[2] == 5 * FEE, 'the third wallet: its deposits and their fees'
assert end['sol_vault']['lamports'] == rent(0) + sum(STRANGER) + KEPT[0] and tok(end['spl_vault']) == KEPT[1] and end['mint'] == genesis['mint'] and end['cpi_authority'] == genesis['cpi_authority'], 'custody holds the third wallet\'s deposits and what the trader kept, and nothing else'
assert opened[6]['plain'][:3] == [0, 0, 0] and sum(HAVE[1] + flow[r_][0] for r_ in range(2)) == 2 * HAVE[1] and sum(HAVE[0] + flow[r_][1] for r_ in range(2)) == 2 * HAVE[0], 'the closed pool holds nothing; what one wallet gained the other lost'
assert end['position0'] is None and end['position1'] is None and all(v is None for n, v in end.items() if n.startswith('stage-')) and sum(1 for n in end if 'record-' in n and end[n] is not None) == 36, 'positions and stages closed, thirty-six nullifier records'
total = lambda rows_: sum(v['lamports'] for v in rows_.values() if v is not None)
assert total(genesis) - total(end) == sum(fees) == final_list['total_fees'] == FEE * N, 'lamports are conserved after signature fees'
assert end['tree']['lamports'] - genesis['tree']['lamports'] == 17 * TREE_FEE - 36 * rent(11) and end['pool']['lamports'] == rent(P_LEN), 'tree fees and record funding'

# ----- the ledger itself, and the Rust phases -----
ledger = json.loads((e / 'ledger.json').read_text()); v = json.loads((e / 'validator.json').read_text())
assert ledger['version']['solana-core'] == '4.3.2' and re.match(r'solana-test-validator 4\.3\.2(\s|$)', v['version_line']), 'the pinned validator version'
assert ledger['rent_sysvar']['first_field'] == 6960 and ledger['first_slot_seen'] <= min(100, deposit_slots[0]) and ledger['ticks_per_slot'] in (128, 256, 512, 1024), 'rent sysvar, first slot and slot length'
for name, path, address in (('spp_program', 'spp.so', SPP), ('token_program', 'token.so', TOKEN), ('amm_program', 'sbf/ghost_atomic_cpi_gate.so', APP)):
    h = sha((c / path).read_bytes()); x = ledger['programs'][name]
    assert x['elf_sha256'] == x['ledger_elf_sha256'] == h == sha((c / f'ledger-state/programs/{name}.elf').read_bytes()) and un58(x['address']) == address and x['loader'] == 'BPFLoaderUpgradeab1e11111111111111111111111', name
assert (e / 'prior-program.sha256').read_text().split() == [sha((c / 'sbf/ghost_atomic_cpi_gate.so').read_bytes()), 'sbf/ghost_atomic_cpi_gate.so'], 'the program is the ELF V46D3 sealed'
prep, fund, fin = [(e / f'{n}.txt').read_text() for n in ('prepare', 'funded', 'final')]
for text in (prep, fund, fin): assert text.count('test result: ok. 1 passed; 0 failed') == 1 and 'test result: FAILED' not in text, 'a Rust phase did not pass'
assert prep.count('GHOST V46E1 FIXTURES EXPORTED deposits=4 wallet_transactions=10 operations=7 genesis_accounts=10 custody_lamports=40000000000 custody_tokens=30000000000 tree_leaves=4\n') == 1, 'the plan, checked by the Rust phase before the ledger started'
auth = re.findall(r'^GHOST V46E1 LEDGER TREE AUTHENTICATED (\w+) leaves=(\d+) root_index=(\d+) queue_next=(\d+) root=([0-9a-f]{64}) ', fund + fin, re.M)
# The ledger's tree after the four deposits is the tree the pinned program built under Mollusk from the same deposits.
assert auth == [('funded', '4', '4', '1', ref[80:112].hex())], 'the funded ledger tree authenticated against the Mollusk one'
assert final_tree[80:112] != (fx / 'trader_exit.root.bin').read_bytes(), 'the final tree is not the sealed one'

# ----- the recovery tool's output, state by state -----
# The tool had the ledger's RPC address and one holder's directory with the key of version 1. What it wrote is
# compared here with the driver's own snapshots, with the sealed operations, and with this checker's decryption
# above; the tree is hashed here.
sdk = re.findall(r'^GHOST V46E1 RECOVERY VERIFIED WITH THE SDK (\w+) version=(\d) leaves=(\d+) foreign_leaves=(\d+) ', fin, re.M)
assert [(a, int(b_), int(c_), int(f_)) for a, b_, c_, f_ in sdk] == [(n, i + 1, LEAVES[i], READ[i]) for i, n in enumerate(NAMES)] and 'GHOST V46E1 RECOVERY OUTPUT MATCHED THE SDK states=7 reserve_notes=12 merkle_paths=12 foreign_leaves=5' in fin, 'the Rust phase checked the recovery output with the SDK'
HEIGHT = 32; ZERO = [0]; _nodes = {}
for _ in range(HEIGHT): ZERO.append(poseidon(ZERO[-1], ZERO[-1]))
def node(a, b_):
    if (a, b_) not in _nodes: _nodes[(a, b_)] = poseidon(a, b_)
    return _nodes[(a, b_)]
def merkle_root(leaves):
    level = list(leaves)
    for h in range(HEIGHT): level = [node(level[2 * j], level[2 * j + 1] if 2 * j + 1 < len(level) else ZERO[h]) for j in range((len(level) + 1) // 2)]
    return level[0] if level else ZERO[HEIGHT]
def climb(leaf, index, path):
    for h, sibling in enumerate(path): leaf = node(sibling, leaf) if (index >> h) & 1 else node(leaf, sibling)
    return leaf
h32 = lambda value: value.to_bytes(32, 'big').hex()
canon = lambda result: sha(json.dumps({k_: v_ for k_, v_ in result.items() if k_ != 'key_steps'}, sort_keys=True, separators=(',', ':')).encode())
names_tree = lambda t_: any(k_ == tree for _, metas, _ in t_['ixs'] for k_, _, _ in metas)
signature_of = {s['label']: s['signature'] for s in steps}
KEY_MISS = 'the held pool key does not lead to the commitment the pool account stores'; ROOT_MISS = 'the collected leaves do not hash to the root the tree account holds'; HOLE = 'the leaf indices are not contiguous from zero'
HASH_MISS = 'the decrypted checkpoint does not open the state hash the pool account stores'; GARBAGE = 'the checkpoint does not decrypt to reserves'
NOT_POOL = 'the pool account is missing or is not a revision 3 pool'; NOT_TREE = 'the tree account is missing or is not the shielded pool tree'
driver_log = (e / 'driver.txt').read_text(); recovered_states = []; previous_leaves = None; scenario_counts = []
assert sorted(f.name for f in rv.iterdir()) == sorted([f'{i}-{n}' for i, n in enumerate(NAMES)] + [l_ for l_, _, _ in TREE_READS] + ['holders', 'previous-pool-account.bin', 'previous-tree-account.bin', 'transactions']), 'the recovery tool\'s directory'
# Every append to the tree, in ledger order: this checker's script says which transactions they are.
WRITES = APPENDS; assert sorted(WRITES, key=lambda l_: by[l_]['slot']) == WRITES, 'the appends in ledger order'
tree_of = lambda t_: (num(t_[72:80]), num(t_[112:114]), t_[80:112])   # leaf count, index of the current root in the history, root
# The reads of the tree alone: before any pool existed, after a wallet made itself a note, and at the end. Each waited
# for the last write to the tree to be finalized, listed every transaction that names the tree, and kept the leaves
# only if they hash to the root of the tree account it read.
TREE_AT = {}; TREE_LEAVES = {}
for label, why, behind in TREE_READS:
    d = rv / label; rep = json.loads((d / 'report.json').read_text()); F_ = rep['accounts_read_at_finalized_slot']; text = (d / 'tree.txt').read_text().split('\n'); covered = APPENDS[:behind]; count_ = leaves_after(behind)
    listed = [t_ for t_ in log if t_['slot'] <= F_ and names_tree(t_)]; read = [t_['label'] for t_ in listed if t_['label'] not in REFUSED]; account = (d / 'tree-account.bin').read_bytes()
    assert sorted(f.name for f in d.iterdir()) == ['history.json', 'report.json', 'tree-account.bin', 'tree.txt'] and len(account) == 40080 and sha(account) == by[read[-1]]['a']['tree']['sha256'], f'{label}: the files of the tree read, and the tree account it read'
    assert rep['label'] == label and rep['finalized_slot_required'] == by[read[-1]]['slot'] <= F_ and set(rep['rpc_calls']) == {'getSlot', 'getMultipleAccounts', 'getSignaturesForAddress', 'getTransaction'}, f'{label}: read at a finalized slot after the last write to the tree'
    assert [l_ for l_ in read if grows(l_)] == covered and (rep['signatures_listed_for_the_tree'], rep['failed_transactions_skipped'], rep['transactions_read'], rep['leaf_runs']) == (len(listed), len(listed) - len(read), len(read), behind), f'{label}: transactions listed, skipped and read'
    leaves_ = text[3][len('leaf_hashes '):].split(',')
    assert len(text) == 5 and text[4] == '' and text[0] == f'leaves {count_}' and text[2] == f'root_index {behind}' and text[3].startswith('leaf_hashes ') and len(leaves_) == count_ and all(re.fullmatch(r'[0-9a-f]{64}', v_) for v_ in leaves_), f'{label}: tree.txt'
    assert tree_of(account) == (count_, behind, merkle_root([int(v_, 16) for v_ in leaves_]).to_bytes(32, 'big')) and text[1] == 'root ' + account[80:112].hex(), f'{label}: the leaves the tool collected do not hash to the ledger\'s root'
    assert json.loads((d / 'history.json').read_text()) == [{'slot': by[l_]['slot'], 'signature': signature_of[l_], 'first_leaf': first_leaf(l_), 'leaves': leaves_[first_leaf(l_):first_leaf(l_) + grows(l_)]} for l_ in covered], f'{label}: the transactions the leaves were read from'
    assert (e / f'recovery-{label}.txt').read_text() == f'GHOST V46E1 TREE READ {label} finalized_slot={F_} leaves={count_} root_index={behind} transactions_read={len(read)}\n', f'{label}: what the tool printed'
    assert all(leaves_[:len(x_)] == x_ for x_ in TREE_LEAVES.values()), f'{label}: the tree only grows'
    TREE_AT[label] = F_; TREE_LEAVES[label] = leaves_
assert (rv / 'start/tree-account.bin').read_bytes() == funded_tree and (rv / 'end/tree-account.bin').read_bytes() == final_tree, 'the first and the last read against the driver\'s tree files'
funded_leaves = TREE_LEAVES['start']; END_LEAVES = [int(v_, 16) for v_ in TREE_LEAVES['end']]; F0 = TREE_AT['funded']
for i, name in enumerate(NAMES):
    d = rv / f'{i}-{name}'; t = by[name]; o = opened[i]; st = statements[i]; label = f'{i}-{name}'
    assert sorted(f.name for f in d.iterdir()) == ['history.json', 'pool-account.bin', 'recovered.json', 'recovered.txt', 'report.json', 'tree-account.bin'], f'{label}: files of the recovery'
    rec = json.loads((d / 'recovered.json').read_text()); rep = json.loads((d / 'report.json').read_text()); ledger_tree = (c / f'ledger-state/tree.{i}-{name}.bin').read_bytes()
    # The tool was told to wait for the last write to the tree so far: the operation, or the third wallet's deposit
    # right after it. What it then read at finalized commitment is what the ledger held when that write confirmed.
    F = rep['accounts_read_at_finalized_slot']; covered = [l_ for l_ in WRITES if by[l_]['slot'] <= F]; wrote = by[covered[-1]]
    assert covered == WRITES[:COVER[i]] and covered[-1] == (f'stranger-deposit-{READ[i] - 1}' if i in TRAILING else name), f'{label}: the writes to the tree its read covers'
    assert (d / 'pool-account.bin').read_bytes() == raw(t['a']['pool']) and (d / 'tree-account.bin').read_bytes() == ledger_tree and sha(ledger_tree) == wrote['a']['tree']['sha256'], f'{label}: the accounts the tool read'
    assert rep['label'] == label and rep['finalized_slot_required'] == wrote['slot'] <= F, f'{label}: read at a finalized slot after the last write to the tree'
    assert set(rep) == {'label', 'finalized_slot_required', 'accounts_read_at_finalized_slot', 'seconds_waiting_for_finality', 'seconds_working', 'signatures_listed_for_the_tree', 'failed_transactions_skipped', 'transactions_read', 'leaf_runs', 'recovery',
                        'reserve_notes_unspent', 'holders', 'rpc_calls', 'scenarios', 'slot_stored_in_the_pool_account'}, f'{label}: fields of the report'
    assert set(rep['rpc_calls']) == {'getSlot', 'getMultipleAccounts', 'getSignaturesForAddress', 'getTransaction'} and rep['slot_stored_in_the_pool_account'] == t['slot'], f'{label}: what the tool asked the ledger, and the slot the program stored'
    # The tree: the tool's leaves hash, here, to the root the ledger's tree account holds; the tree only grows.
    assert len(rec['leaf_hashes']) == LEAVES[i] and all(re.fullmatch(r'[0-9a-f]{64}', v_) for v_ in rec['leaf_hashes']), f'{label}: leaf count'
    leaves = [int(v_, 16) for v_ in rec['leaf_hashes']]; root = merkle_root(leaves); at_root = COVER[i]
    assert tree_of(ledger_tree) == (LEAVES[i], at_root, root.to_bytes(32, 'big')) and ledger_tree[1152 + 32 * at_root:1184 + 32 * at_root] == ledger_tree[80:112] and num(ledger_tree[120:128]) == wrote['slot'], f'{label}: the recovered leaves do not hash to the ledger\'s root, or the tree was last written at another slot'
    assert rec['leaf_hashes'][:4] == funded_leaves and rec['leaf_hashes'][FIRST[i]:FIRST[i] + OUTPUTS[i]] == [v_.hex() for v_ in COMMITS[i]] and (previous_leaves is None or rec['leaf_hashes'][:len(previous_leaves)] == previous_leaves), f'{label}: the leaves of this operation, after the earlier ones'
    # The third wallet's leaves are where this checker's script puts them, and they are nobody's of this lifecycle.
    strangers = [k_ for k_ in range(5) if STRANGER_LEAF[k_] < LEAVES[i]]; planned = set(funded_leaves) | {v_.hex() for group in COMMITS + MCOMMITS for v_ in group}
    assert strangers == list(range(READ[i])) and all(rec['leaf_hashes'][STRANGER_LEAF[k_]] not in planned for k_ in strangers) and sum(1 for v_ in rec['leaf_hashes'] if v_ not in planned) == READ[i] and len(set(rec['leaf_hashes'])) == LEAVES[i], f'{label}: the leaves of the third wallet'
    previous_leaves = rec['leaf_hashes']
    # The state: this checker's own decryption of the driver's snapshot.
    want = {'pool': pool.hex(), 'tree': tree.hex(), 'version': i + 1, 'share_supply': supply_after[i], 'state_hash': h32(num(st[8])), 'key_commitment': h32(num(st[26])), 'pool_key': h32(o['key']),
            'key_steps': i, 'reserves': oracle_rows[i], 'state_salt': h32(o['plain'][4]), 'leaves': LEAVES[i], 'root': h32(root), 'root_index': at_root}
    assert set(rec) == set(want) | {'reserve_notes', 'leaf_hashes'}, f'{label}: fields of the recovery output'
    for k_, v_ in want.items(): assert rec[k_] == v_, f'{label}: recovered {k_}'
    # The two reserve notes: opened here, at the leaves this operation created, each path climbed here.
    assert len(rec['reserve_notes']) == len(o['notes']) == (2 if i < 6 else 0), f'{label}: reserve notes'
    for j, (n_, (commitment, nullifier)) in enumerate(zip(rec['reserve_notes'], o['notes'])):
        at = FIRST[i] + j
        assert {k_: v_ for k_, v_ in n_.items() if k_ != 'path'} == {'asset': ('base', 'SOL')[j], 'amount': (o['plain'][0], o['plain'][1] + o['plain'][2])[j], 'blinding': h32(o['plain'][5 + j]), 'commitment': h32(commitment), 'nullifier': h32(nullifier), 'leaf_index': at}, f'{label}: reserve note {j}'
        assert leaves[at] == commitment == num(st[22 + j]) and len(n_['path']) == HEIGHT and climb(commitment, at, [int(v_, 16) for v_ in n_['path']]) == root, f'{label}: Merkle path of reserve note {j}'
        # It is the note the next operation spends, and its nullifier record did not exist yet.
        assert bytes.fromhex(n_['nullifier']) == nulls[i + 1][j] and pda([b'nullifier', tree, nullifier.to_bytes(32, 'big')], SPP) == records[i + 1][j] and wrote['a'][f'record-{i + 1}-{j}'] is None, f'{label}: reserve note {j} is unspent and is what {NAMES[i + 1]} spends'
    # The text the Rust phase read says the same as the JSON.
    lines = [f'version {rec["version"]}', f'supply {rec["share_supply"]}', f'leaves {rec["leaves"]}', f'root {rec["root"]}', f'pool_key {rec["pool_key"]}', f'salt {rec["state_salt"]}', 'reserves ' + ' '.join(str(v_) for v_ in rec['reserves'])]
    lines += [f'note {j} {n_["leaf_index"]} {n_["amount"]} {n_["blinding"]} {n_["commitment"]} {n_["nullifier"]}' for j, n_ in enumerate(rec['reserve_notes'])] + [f'path {j} ' + ','.join(n_['path']) for j, n_ in enumerate(rec['reserve_notes'])] + ['leaf_hashes ' + ','.join(rec['leaf_hashes'])]
    assert (d / 'recovered.txt').read_text() == '\n'.join(lines) + '\n', f'{label}: recovered.txt'
    # Where the leaves came from: every write to the tree so far, each by its own signature, in tree order.
    history = [{'slot': by[l_]['slot'], 'signature': signature_of[l_], 'first_leaf': first_leaf(l_), 'leaves': rec['leaf_hashes'][first_leaf(l_):first_leaf(l_) + grows(l_)]} for l_ in covered]
    assert [r_['first_leaf'] for r_ in history] == sorted(r_['first_leaf'] for r_ in history) and sum(len(r_['leaves']) for r_ in history) == LEAVES[i] and json.loads((d / 'history.json').read_text()) == history, f'{label}: the transactions the leaves were read from'
    # It listed every finalized transaction that names the tree up to its read, and skipped the refused ones.
    listed = [t_ for t_ in log if t_['slot'] <= F and names_tree(t_)]; read = len(covered)
    assert (rep['signatures_listed_for_the_tree'], rep['failed_transactions_skipped'], rep['transactions_read'], rep['leaf_runs']) == (len(listed), len(listed) - read, read, read) and [t_['label'] for t_ in listed if t_['label'] not in REFUSED] == covered, f'{label}: transactions listed, skipped and read'
    assert rep['recovery'] == {'outcome': 'recovered', 'sha256': canon(rec)} and rep['reserve_notes_unspent'] == len(o['notes']), f'{label}: verdict of the recovery'
    last_run = 1 if i in TRAILING else OUTPUTS[i]; earlier = LEAVES_READ[i]   # the leaves of the latest write; the leaf count at the tool's read before this one, which is the read operation i was proven from
    # The rehearsal: this table is the checker's own. A fault either changes nothing or stops the recovery with this reason.
    unchanged = {'outcome': 'recovered', 'sha256': canon(rec)}; no = lambda reason: {'outcome': 'refused', 'reason': reason}; na = {'outcome': 'not_applicable'}
    kept = lambda: {'journal': 'accepted', **unchanged}; dropped = lambda reason: {'journal': 'rejected', 'journal_refusal': reason, **unchanged}
    table = {
        'key_this_holder_holds': unchanged, 'key_of_the_current_version': unchanged, 'key_of_the_previous_version': unchanged if i else na,
        'key_of_the_next_version': no('the held pool key is of a later version than the pool; a key cannot be moved backwards'), 'next_key_labelled_as_current': no(KEY_MISS),
        'key_labelled_one_version_too_old': no(KEY_MISS) if i else na, 'key_with_one_bit_changed': no(KEY_MISS), 'key_outside_the_field': no('the held pool key is malformed'), 'no_key': no('no pool key'),
        'damaged_key_store_then_a_replica': {'key_store_used': 'replica', 'key_stores_refused': ['damaged'], **unchanged},
        'two_damaged_key_stores': {'key_stores_refused': ['damaged', 'also damaged'], **no('no key store holds a key of this pool')},
        'journal_complete': kept(), 'journal_one_entry_missing': dropped(HOLE), 'journal_last_entry_missing': kept(), 'journal_one_entry_repeated': kept(), 'journal_entries_in_another_order': kept(),
        'journal_one_leaf_forged': dropped(ROOT_MISS), 'journal_entry_claims_a_taken_index': dropped('two different leaves claim one index'),
        'journal_ahead_of_the_ledger': dropped(f'{LEAVES[i] + 1} leaves were collected but the tree account counts {LEAVES[i]}'), 'journal_not_a_journal': dropped('not a journal'),
        'source_omits_a_transaction': no(HOLE), 'source_omits_the_latest_transaction': no(f'{LEAVES[i] - last_run} leaves were collected but the tree account counts {LEAVES[i]}'), 'source_forges_a_leaf': no(ROOT_MISS),
        'source_repeats_a_transaction': unchanged, 'source_delivers_in_another_order': unchanged, 'source_forges_a_leaf_outside_the_field': no('a leaf is not a field element'),
        'source_without_stack_heights': no('the ledger source does not report stack heights'), 'instruction_data_cut_short': no('a transaction record this tool cannot read'),
        'event_of_another_kind_under_a_real_instruction': no('an event of a kind its instruction does not emit'),
        'forged_event_under_another_program': unchanged, 'forged_event_sent_directly': unchanged, 'forged_event_under_an_event': unchanged,
        'forged_event_beside_a_real_instruction': unchanged, 'event_bytes_of_another_program_under_a_real_instruction': unchanged, 'second_event_under_a_real_instruction': no('a shielded pool instruction without exactly one event of its own'),
        'tree_written_by_an_unread_instruction': no('the tree was written by a shielded pool instruction this tool does not read (tag 17)'),
        'deposit_in_a_transaction_newer_than_the_account_read': unchanged, 'deposit_in_a_failed_transaction': unchanged,
        'the_same_deposit_in_a_covered_successful_transaction': no(f'{LEAVES[i] + 1} leaves were collected but the tree account counts {LEAVES[i]}'), 'a_deposit_into_another_tree': unchanged,
        'pool_account_missing': no(NOT_POOL), 'pool_account_owned_by_another_program': no(NOT_POOL), 'pool_account_of_another_revision': no(NOT_POOL), 'pool_account_names_another_pool': no('the pool account names another pool, mint or program'),
        'pool_account_version_one_higher': no(KEY_MISS), 'pool_account_supply_one_higher': no(HASH_MISS), 'pool_account_state_hash_bit_changed': no(HASH_MISS),
        'pool_account_reserve_commitment_bit_changed': no('the decrypted checkpoint does not open a reserve commitment the pool account stores' if i < 6 else 'a closed pool with reserves or reserve notes'),
        'pool_account_key_commitment_bit_changed': no(KEY_MISS), 'pool_account_nonce_bit_changed': no(GARBAGE), 'pool_account_nonce_outside_the_field': no('a value is not a field element'), 'pool_account_one_ciphertext_bit_changed': no(GARBAGE), 'pool_account_slot_changed': unchanged,
        'tree_account_missing': no(NOT_TREE), 'tree_account_owned_by_another_program': no(NOT_TREE), 'tree_account_of_another_height': no('the tree account does not have the layout of the pinned program'),
        'tree_account_counts_one_leaf_more': no(f'{LEAVES[i]} leaves were collected but the tree account counts {LEAVES[i] + 1}'),
        'tree_account_root_differs_from_its_history': no('the tree account root is not the current entry of its root history'), 'tree_account_with_another_root': no(ROOT_MISS),
        'tree_account_of_an_earlier_state': no(f'{LEAVES[i]} leaves were collected but the tree account counts {earlier}'),
        'pool_account_newer_than_a_consistent_older_tree': no('a reserve note is not exactly one leaf of the tree') if i < 6 else na,
        'pool_account_of_the_previous_state': no('a reserve note of this checkpoint is already spent: the pool account read is stale') if i else na}
    assert rep['scenarios'] == table, f'{label}: rehearsal differs from the expected table in {sorted(k_ for k_ in set(table) | set(rep["scenarios"]) if table.get(k_) != rep["scenarios"].get(k_))}'
    counts = [sum(1 for v_ in table.values() if v_['outcome'] == x_) for x_ in ('recovered', 'refused', 'not_applicable')]; scenario_counts.append(counts)
    # The one holder of this run: away since bootstrap, with the key of version 1 and nothing else. It reads everything
    # from the ledger and steps its key forward. (Several holders, their journals and their loss: V46D4.)
    assert rep['holders'] == [{'holder': 'away', 'key_version_held': 1, 'journal': 'not kept', 'key_steps': i, 'transactions_read_in_full': read, **unchanged}], f'{label}: the holder'
    assert (e / f'recovery-{label}.txt').read_text() == f'GHOST V46E1 RECOVERED {label} version={i + 1} finalized_slot={F} key_steps={i} leaves={LEAVES[i]} root_index={at_root} reserve_notes={len(o["notes"])} transactions_read={read} faults_same_result={counts[0]} faults_refused={counts[1]}\n', f'{label}: what the tool printed'
    recovered_states.append({'name': name, 'version': i + 1, 'operation_slot': t['slot'], 'last_write_to_the_tree': covered[-1], 'slot_it_waited_for': wrote['slot'], 'read_at_finalized_slot': F, 'key_steps': i, 'leaves': LEAVES[i], 'third_wallet_leaves': READ[i],
                             'reserve_notes': len(o['notes']), 'transactions_listed': len(listed), 'refused_transactions_skipped': len(listed) - read, 'faults_with_the_same_result': counts[0], 'faults_refused': counts[1], 'faults_not_applicable': counts[2],
                             'seconds_waiting_for_finality': rep['seconds_waiting_for_finality'], 'seconds_working': rep['seconds_working']})

# ----- every leaf of the final tree, opened here -----
# reference/notes.tsv is what the Rust test says each leaf is: which step made it, whose it is, the asset, the amount,
# the blinding. It is not taken on trust. The commitment is recomputed here, with this checker's own Poseidon, from the
# owner's address and nullifier public key, and must be the leaf the ledger holds. The amount must be the one this
# checker's oracle computes for that note. Then every transaction that spends notes is balanced, per asset.
owners = {r_: (bytes.fromhex(a_), int(n_, 16)) for r_, a_, n_ in (l.split(' ') for l in (c / 'reference/wallets.tsv').read_text().splitlines())}
assert list(owners) == ['pool', 'founder', 'trader', 'stranger'] and [owners[r_][0] for r_ in owners] == [pool, wallet[0], wallet[1], stranger] and owners['pool'][1] == ZERO_NULLIFIER_PUBKEY and len({v_[1] for v_ in owners.values()}) == 4, 'the four owners of notes'
ASSET = ['sol', 'base']
def commitment_of(role_, asset_, amount_, blinding_):
    """A default-ring note: owner (address and nullifier public key), asset, amount, blinding; tree 0, no data."""
    address, nullifier_pubkey = owners[role_]; owner = poseidon(hash_bytes(b'\x53' + address), nullifier_pubkey)
    return poseidon(3, 0, hash_bytes(BASE if asset_ == 'base' else SYSTEM), amount_, 0, poseidon(0, 0), poseidon(owner, blinding_))
def expect(kind, index, j):
    """Owner, asset and amount of the j-th note a step makes, in this checker's own numbers."""
    if kind == 'd': return WALLET[DEPOSITS[index][0]], ASSET[DEPOSITS[index][1]], DEPOSITS[index][2]
    if kind == 's': return 'stranger', 'sol', STRANGER[index]
    if kind == 'm': return WALLET[MOVE_WHO[index]], ASSET[MOVE_ASSET[index]], MOVE_NOTES[index][j]
    row = oracle_rows[index]; reserve = [('pool', 'base', row[0]), ('pool', 'sol', row[1] + row[2])] if supply_after[index] else []
    who_, base_, sol_ = payout.get(index, (None, 0, 0))
    return (reserve + ([(WALLET[who_], a_, v_) for a_, v_ in (('base', base_), ('sol', sol_)) if v_] if who_ is not None else []))[j]
label_of = lambda kind, index: f'deposit-{index}' if kind == 'd' else f'stranger-deposit-{index}' if kind == 's' else MOVES[index] if kind == 'm' else NAMES[index]
spent_in = {n_: NAMES[i] for i, ns in enumerate(nulls) for n_ in ns}; spent_in.update({n_: MOVES[k] for k, ns in enumerate(mnulls) for n_ in ns}); assert len(spent_in) == 36
rows_ = [l.split(' ') for l in (c / 'reference/notes.tsv').read_text().splitlines()]; assert len(rows_) == len(END_LEAVES) == 43 and all(len(r_) == 11 for r_ in rows_), 'one line per leaf'
NOTE = {}
for leaf, (leaf_, kind, index, j, role_, asset_, amount_, blinding_, commitment_, nullifier_, state_) in enumerate(rows_):
    index, j, amount_, blinding_ = int(index), int(j), int(amount_), int(blinding_, 16); l_ = label_of(kind, index)
    assert int(leaf_) == leaf == first_leaf(l_) + j and j < grows(l_) and (role_, asset_, amount_) == expect(kind, index, j), f'leaf {leaf}: not the note this checker expects there'
    made = commitment_of(role_, asset_, amount_, blinding_)
    assert made == int(commitment_, 16) == END_LEAVES[leaf] and 0 < blinding_ < R, f'leaf {leaf}: this opening does not give the leaf the ledger holds'
    if kind in 'om': assert (COMMITS if kind == 'o' else MCOMMITS)[index][j] == made.to_bytes(32, 'big'), f'leaf {leaf}: not the note the transaction that made it names'
    n_ = bytes.fromhex(nullifier_); assert len(n_) == 32 and state_ == ('spent' if n_ in spent_in else 'unspent'), f'leaf {leaf}: spent or not'
    if role_ == 'pool': assert be(n_) == poseidon(made, blinding_, 0) and (asset_, blinding_) == (ASSET[1 - j], opened[index]['plain'][5 + j]), f'leaf {leaf}: a reserve note, as the checkpoint of its state opens it'
    NOTE[(l_, j)] = {'leaf': leaf, 'kind': kind, 'role': role_, 'asset': asset_, 'amount': amount_, 'blinding': blinding_, 'nullifier': n_, 'spent_in': spent_in.get(n_)}
by_null = {v_['nullifier']: v_ for v_ in NOTE.values()}; assert len(NOTE) == len(by_null) == 43 and set(spent_in) < set(by_null), 'every nullifier the run published is the nullifier of one of these notes'
three = lambda notes_: [(v_['role'], v_['asset'], v_['amount']) for v_ in notes_]
# An operation: the two reserve notes of the state before (none at bootstrap), then the actor's notes -- exactly what the
# oracle says it pays in. All of them were leaves of the read its proof was made from. Per asset, in equals out.
ACTOR_IN = {0: [('base', FUND[0]), ('sol', FUND[1])], 1: [('base', FUND[2]), ('sol', FUND[3])], 3: [('sol', FUND[4])], 4: [('base', FUND[5])]}
for i, n in enumerate(NAMES):
    ins = [by_null[x_] for x_ in nulls[i]]; outs = [NOTE[(n, j)] for j in range(OUTPUTS[i])]; before = oracle_rows[i - 1] if i else None
    assert three(ins[:2] if i else []) == ([('pool', 'base', before[0]), ('pool', 'sol', before[1] + before[2])] if i else []) and three(ins[2:] if i else ins) == [(WALLET[WHO[i]], a_, v_) for a_, v_ in ACTOR_IN.get(i, [])], f'{n}: the notes it spends'
    assert all(v_['leaf'] < LEAVES_READ[i] and v_['spent_in'] == n for v_ in ins) and all(sum(v_['amount'] for v_ in ins if v_['asset'] == a_) == sum(v_['amount'] for v_ in outs if v_['asset'] == a_) for a_ in ASSET), f'{n}: leaves of the read it was proven from; in equals out'
# A wallet's own transaction: its own notes of one asset, in the amounts this checker computed; in equals out plus what is paid out.
for k, n in enumerate(MOVES):
    ins = [by_null[x_] for x_ in mnulls[k]]; outs = [NOTE[(n, j)] for j in range(MOVE_OUT[k])]
    assert three(ins) == [(WALLET[MOVE_WHO[k]], ASSET[MOVE_ASSET[k]], v_) for v_ in MOVE_INPUTS[k]] and all(v_['leaf'] < leaves_after(BEHIND[MOVE_SOURCE[k]]) and v_['spent_in'] == n for v_ in ins), f'{n}: the notes it spends'
    assert sum(v_['amount'] for v_ in ins) == sum(v_['amount'] for v_ in outs) + PAID_OUT[k] and all(v_['role'] == WALLET[MOVE_WHO[k]] and v_['asset'] == ASSET[MOVE_ASSET[k]] for v_ in outs), f'{n}: in equals out plus what is paid out'
# What is unspent at the end is what the shielded pool's custody holds: the trader's two notes and the third wallet's five.
unspent = [v_ for v_ in NOTE.values() if v_['spent_in'] is None]
assert sorted(three(unspent)) == sorted([('trader', 'sol', KEPT[0]), ('trader', 'base', KEPT[1])] + [('stranger', 'sol', v_) for v_ in STRANGER]), 'the notes that are left'
assert sum(v_['amount'] for v_ in unspent if v_['asset'] == 'sol') == end['sol_vault']['lamports'] - rent(0) and sum(v_['amount'] for v_ in unspent if v_['asset'] == 'base') == tok(end['spl_vault']), 'custody is exactly the unspent notes'
opened_leaves = {'leaves': 43, 'deposits': 4, 'made_by_the_wallets_for_themselves': 14, 'made_by_operations': 20, 'third_wallet': 5, 'spent': 36, 'unspent': len(unspent)}

# ----- the order of the run on the driver's side -----
def position_of(text):
    assert driver_log.count(text) == 1, f'the driver log does not have exactly one line: {text}'
    return driver_log.index(text)
handed = 'GHOST V46E1 POOL KEY OF VERSION 1 HANDED TO ONE HOLDER: away '
assert position_of('GHOST V46E1 LEDGER EXECUTED bootstrap ') < position_of(handed) < position_of('GHOST V46E1 RECOVERED 0-bootstrap '), 'the pool key was handed over after bootstrap'
# The six reads of the tree alone and the seven recoveries: each joined once, in order, and none read ahead of what
# the driver saw finalized when the tool returned.
tree_joins = re.findall(r'^GHOST V46E1 TREE READ JOINED (.+?): leaves=(\d+) read at finalized slot (\d+) \(ledger finalized to (\d+) at the join\)$', driver_log, re.M)
assert [(a_, int(b_), int(c_)) for a_, b_, c_, _ in tree_joins] == [(why, leaves_after(behind), TREE_AT[label]) for label, why, behind in TREE_READS] and all(int(c_) <= int(d_) for _, _, c_, d_ in tree_joins), 'the joins of the reads of the tree alone'
joins = re.findall(r'^GHOST V46E1 RECOVERY JOINED (before \w+|after the last operation): state version=(\d) read at finalized slot (\d+) \(ledger finalized to (\d+) at the join\); (.*)$', driver_log, re.M)
assert [(a, int(v_)) for a, v_, _, _, _ in joins] == [(f'before {NAMES[i]}', i) for i in range(1, 7)] + [('after the last operation', 7)], 'the driver joined every recovery once, in order'
for i, (_, _, read_at, finalized_then, rest) in enumerate(joins):
    want_rest = f'leaves={LEAVES[i]} reserve_leaves={FIRST[i]},{FIRST[i] + 1}; its two reserve notes are the ones {NAMES[i + 1]} spends' if i < 6 else f'leaves={LEAVES[6]}; the pool is closed and has no reserve notes'
    assert int(read_at) == recovered_states[i]['read_at_finalized_slot'] <= int(finalized_then) and rest == want_rest, f'{NAMES[i]}: the join of its recovery'
    recovered_states[i]['ledger_finalized_at_the_join'] = int(finalized_then)
# Every proof: asked for after the read it was made from had been joined; made from the latest state there was;
# naming the root of that read; spending leaves of that read; ready in time for its window, or not used at all.
JOINED = ['GHOST V46E1 TREE READ JOINED before bootstrap: '] + [f'GHOST V46E1 RECOVERY JOINED before {NAMES[i]}: state version={i} ' for i in range(1, 7)]
READ_AT = [F0] + [r_['read_at_finalized_slot'] for r_ in recovered_states[:6]]; proofs_summary = []
# The wallets' own transactions: each proven after the read it names had been joined, from leaves of that read, naming
# its root; then sent, alone in its slot as far as the tree is concerned.
SOURCE_JOIN = {**{label: f'GHOST V46E1 TREE READ JOINED {why}: ' for label, why, _ in TREE_READS}, **{f'{v - 1}-{NAMES[v - 1]}': JOINED[v] for v in range(1, 7)}, '6-trader_exit': 'GHOST V46E1 RECOVERY JOINED after the last operation: '}
SOURCE_AT = {**TREE_AT, **{f'{i}-{n}': recovered_states[i]['read_at_finalized_slot'] for i, n in enumerate(NAMES)}}
SOURCE_LEAVES = lambda label: TREE_LEAVES[label] if label in TREE_LEAVES else json.loads((rv / label / 'recovered.json').read_text())['leaf_hashes']
# For an operation: the join of the read its tree comes from, and when that read was.
TREE_JOIN = [SOURCE_JOIN[l_] for l_ in TREE_SOURCE]; TREE_READ_AT = [SOURCE_AT[l_] for l_ in TREE_SOURCE]; raw_of = {s['label']: base64.b64decode(s['raw_base64']) for s in steps}
assert sorted(f.name for f in lv.iterdir()) == sorted(['executed.tsv', 'export', 'proofs'] + [f'{n}.{x_}' for n in PROVEN for x_ in ('request', 'json', 'public.le', 'spp.bin', 'inputs.tsv', 'outputs.tsv', 'instruction.bin')] + [f'{n}.{x_}' for n in MOVES for x_ in ('request', 'spp.bin', 'metas', 'data', 'program', 'inputs.tsv', 'outputs.tsv')]), 'the files of the proofs'
assert sorted(f.name for f in (lv / 'proofs').iterdir()) == sorted(f.name for f in (lv / 'export').iterdir()) == sorted(PROVEN) and sorted(f.name for f in e.iterdir() if f.name.startswith(('live-', 'move-'))) == sorted([f'live-{n}.txt' for n in PROVEN] + [f'move-{n}.txt' for n in MOVES]), 'one application proof and one log per proof; one log per transaction of a wallet'
for n, p in PROVEN.items():
    v = p['like']; source = 'recovery/' + STATE_SOURCE[v]; tsource = 'recovery/' + TREE_SOURCE[v]; S, E = p['window']; used = p['fate'] != LATE
    proved = f'GHOST V46E1 PROVED {n} operation={p["operation"]} window={S}..{E} from={source} tree={tsource} asked_at_slot={p["asked_at_slot"]} ready_at_slot={p["ready_at_slot"]} seconds={p["seconds"]}\n'
    assert p['recovery'] == source and p['tree'] == tsource and position_of(JOINED[v]) <= position_of(TREE_JOIN[v]) < position_of(proved) and READ_AT[v] <= TREE_READ_AT[v] < p['asked_at_slot'] <= p['ready_at_slot'] and p['asked_at_slot'] < S and (p['ready_at_slot'] < S or not used), f'{n}: asked for after the joins of {source} and {tsource}, and before its window'
    # The root it names is the root the recovery tool had read. The tree may have moved on since: the ledger keeps old roots.
    assert p['x']['root_index'] == ROOT_READ[v], f'{n}: the proof names root {p["x"]["root_index"]}; the tree account the tool had read was at root {ROOT_READ[v]}'
    # The notes it spends are leaves of that read, at the positions the prove command found them.
    rows_ = [l_.split(' ') for l_ in (lv / f'{n}.inputs.tsv').read_text().splitlines()]; read_leaves = SOURCE_LEAVES(TREE_SOURCE[v])
    assert len(rows_) == INPUTS[v] and all(len(r_) == 3 and read_leaves[int(r_[0])] == r_[1] for r_ in rows_) and [bytes.fromhex(r_[2]) for r_ in rows_] == p['x']['nullifiers'], f'{n}: the notes it spends are leaves of the tree the tool read'
    if v: assert [int(r_[0]) for r_ in rows_[:2]] == [FIRST[v - 1], FIRST[v - 1] + 1], f'{n}: its first two inputs are the reserve notes of version {v}'
    outs_ = [l_.split(' ') for l_ in (lv / f'{n}.outputs.tsv').read_text().splitlines()]
    assert len(outs_) == OUTPUTS[v] and [bytes.fromhex(r_[0]) for r_ in outs_] == [o_[0] for o_ in p['x']['outputs'][:len(outs_)]], f'{n}: the new notes'
    # The prove command's log: the Rust phase ran once, passed, and says the same; then the application proof.
    said_ = (e / f'live-{n}.txt').read_bytes().decode('utf-8', 'replace')
    made = f'GHOST V46E1 LIVE PROOF MADE {n} operation={p["operation"]} prior_version={v} window={S}..{E} leaves={LEAVES_READ[v]} root_index={ROOT_READ[v]} input_leaves={",".join(r_[0] for r_ in rows_)} shape={INPUTS[v]}x{p["x"]["circuit"][-2]} spp_bytes={len(p["spp"])}\n'
    assert p['x']['circuit'][-3] == INPUTS[v] and p['x']['circuit'][-2] >= len(p['x']['outputs']) >= OUTPUTS[v], f'{n}: the proof shape'
    assert said_.count('test result: ok. 1 passed; 0 failed') == 1 and 'test result: FAILED' not in said_ and said_.count(made) == 1 and said_.count(f'GHOST V46E1 PROOF PAIR READY {n}\n') == 1, f'{n}: the log of the prove command'
    ex = lv / 'export' / n; assert (ex / 'instruction_data.bin').read_bytes() == p['payload'][1:1 + WIRE] == (ex / 'proof.solana.bin').read_bytes() + (ex / 'public_inputs.solana.bin').read_bytes() and len((ex / 'proof.solana.bin').read_bytes()) == 256, f'{n}: the exported application proof and its statement'
    assert (ex / 'verifying_key.solana.bin').read_bytes() == (c / 'reference-verifying-key.solana.bin').read_bytes(), f'{n}: exported under another verifying key than the one V46D2 sealed'
    # In time: staging one payload needs ten slots before the window, two payloads sixteen. Proofs asked for together
    # share a window and are used or dropped together.
    together = [q for q in PROVEN.values() if q['window'] == p['window'] and q['recovery'] == p['recovery']]; need = 10 + 6 * (len(together) - 1)
    assert len(together) == (2 if base(n) in ('founder_exit', 'trader_exit_early') else 1) and (S - max(q['ready_at_slot'] for q in together) >= need) == used, f'{n}: ready {S - max(q["ready_at_slot"] for q in together)} slots before its window, counting what was asked for with it; staging needs {need}'
    assert sum(1 for _, payload_ in STAGED.values() if payload_ == p['payload']) == (1 if used else 0), f'{n}: on the ledger although it was not used, or used and not on the ledger'
    proofs_summary.append({'name': n, 'for': NAMES[v] if p['operation'] < 7 else 'the trader\'s exit, asked for at version 5', 'state_from': source, 'tree_from': tsource, 'that_read_of_the_tree_was_at_finalized_slot': TREE_READ_AT[v], 'asked_at_slot': p['asked_at_slot'], 'ready_at_slot': p['ready_at_slot'],
                           'seconds': p['seconds'], 'window': [S, E], 'root_named': ROOT_READ[v], 'fate': p['fate']})
assert driver_log.count('GHOST V46E1 PROOF NOT USED ') == len({(tuple(PROVEN[n]['window']), PROVEN[n]['recovery']) for n in late}) and driver_log.count('GHOST V46E1 PROVED ') == len(PROVEN), 'the proofs the driver made and dropped'
# The seven operations: the state before was joined, then the proof was made, then it was refused before its window,
# rolled back inside it, and settled. The root a proof names against the root the tree had when it settled.
for i, n in enumerate(NAMES):
    S, E = window(i); t = by[n]
    done = f'GHOST V46E1 LEDGER EXECUTED {n} slot={t["slot"]} window={S}..{E} version={i + 1} proof={settled[i]} root_named={ROOT_READ[i]} root_then={ROOT_THEN[i]} new_leaves={FIRST[i]}..{FIRST[i] + OUTPUTS[i] - 1} nullifier_records={INPUTS[i]} cu={t["cu"]}\n'
    assert position_of(TREE_JOIN[i]) < position_of(f'GHOST V46E1 PROVED {settled[i]} ') < position_of(f'unchanged_except_fee=true {n}_before_window ') < position_of(f'unchanged_except_fee=true {n}_rollback ') < position_of(done), f'{n}: settled only after the state before it was recovered and the proof was made from it'
    summary[i].update({'proof': settled[i], 'root_named_by_the_proof': ROOT_READ[i], 'root_of_the_tree_when_it_settled': ROOT_THEN[i], 'first_new_leaf': FIRST[i], 'state_from_a_read_at_finalized_slot': READ_AT[i], 'tree_from_a_read_at_finalized_slot': TREE_READ_AT[i], 'slots_from_the_read_of_the_state_to_settlement': t['slot'] - READ_AT[i]})
older = [n for i, n in enumerate(NAMES) if ROOT_READ[i] < ROOT_THEN[i]]; assert older == ['remove', 'buy', 'trader_exit'], 'the operations that settled against a root older than the tree\'s current one'
# How old a root may be was measured in V46D5: 500 entries, one per slot in which the tree is written. In this run no
# settled proof named a root more than one entry old.
ages = [s_['slots_from_the_read_of_the_state_to_settlement'] for s_ in summary]; behind = [ROOT_THEN[i] - ROOT_READ[i] for i in range(7)]
assert max(behind) == 1 and 0 < min(ages) and max(ages) < 500, 'every settled proof named one of the tree\'s last two roots'
moves_summary = []
for k, n in enumerate(MOVES):
    m_ = WALLET_TX[n]; source = MOVE_SOURCE[k]; w_ = WALLET[MOVE_WHO[k]]; t = by[n]; x = m_['x']
    proved = f'GHOST V46E1 WALLET PROVED {n} from=recovery/{source} asked_at_slot={m_["asked_at_slot"]} ready_at_slot={m_["ready_at_slot"]} seconds={m_["seconds"]}\n'
    span = f'{first_leaf(n)}..{first_leaf(n) + MOVE_OUT[k] - 1}' if MOVE_OUT[k] else 'none'; root_then = len([l_ for l_ in APPENDS if by[l_]['slot'] < t['slot']])
    done = f'GHOST V46E1 WALLET TRANSACTION EXECUTED {n} wallet={w_} slot={t["slot"]} root_named={BEHIND[source]} root_then={root_then} notes_spent={MOVE_IN[k]} new_leaves={span} paid_out={PAID_OUT[k]} nullifier_records={MOVE_IN[k]} cu={t["cu"]} bytes={len(raw_of[n])}\n'
    assert position_of(SOURCE_JOIN[source]) < position_of(proved) < position_of(done) and SOURCE_AT[source] < m_['asked_at_slot'] and 0 <= root_then - BEHIND[source] < 500, f'{n}: proven after the join of {source}, then sent'
    rows_ = [l_.split(' ') for l_ in (lv / f'{n}.inputs.tsv').read_text().splitlines()]; read_leaves = SOURCE_LEAVES(source)
    assert len(rows_) == MOVE_IN[k] and all(len(r_) == 3 and read_leaves[int(r_[0])] == r_[1] for r_ in rows_) and [bytes.fromhex(r_[2]) for r_ in rows_] == x['nullifiers'] and [int(r_[0]) for r_ in rows_] == [by_null[n_]['leaf'] for n_ in x['nullifiers']], f'{n}: the notes it spends are leaves of the tree the tool read'
    outs_ = [l_.split(' ') for l_ in (lv / f'{n}.outputs.tsv').read_text().splitlines()]
    assert len(outs_) == MOVE_OUT[k] and [bytes.fromhex(r_[0]) for r_ in outs_] == [o_[0] for o_ in x['outputs']], f'{n}: the new notes'
    said_ = (e / f'move-{n}.txt').read_bytes().decode('utf-8', 'replace')
    made = f'GHOST V46E1 WALLET PROOF MADE {n} move={k} leaves={len(read_leaves)} root_index={BEHIND[source]} input_leaves={",".join(r_[0] for r_ in rows_)} shape={MOVE_SHAPE[k][0]}x{MOVE_SHAPE[k][1]} real_inputs={MOVE_IN[k]} real_outputs={MOVE_OUT[k]} withdrawal={PAID_OUT[k]} spp_bytes={len(m_["spp"])}\n'
    assert said_.count('test result: ok. 1 passed; 0 failed') == 1 and 'test result: FAILED' not in said_ and said_.count(made) == 1 and said_.count(f'GHOST V46E1 WALLET PROOF READY {n}\n') == 1 and 'PROOF PAIR READY' not in said_, f'{n}: the log of the prove command'
    assert f'GHOST V46E1 WALLET TRANSACTION VERIFIED WITH THE SDK {n} inputs={MOVE_IN[k]} outputs={MOVE_OUT[k]} withdrawal={PAID_OUT[k]} root_index={BEHIND[source]}\n' in fin, f'{n}: checked with the SDK by the Rust phase'
    moves_summary.append({'name': n, 'wallet': w_, 'asset': ('lamports', 'base units')[MOVE_ASSET[k]], 'notes_spent': MOVE_IN[k], 'notes_made': MOVE_OUT[k], 'paid_out_in_public': PAID_OUT[k], 'proof_shape': list(MOVE_SHAPE[k]), 'made_from': f'recovery/{source}',
                          'that_read_was_at_finalized_slot': SOURCE_AT[source], 'asked_at_slot': m_['asked_at_slot'], 'ready_at_slot': m_['ready_at_slot'], 'seconds': m_['seconds'], 'slot': t['slot'], 'root_named': BEHIND[source], 'root_of_the_tree_when_it_landed': root_then,
                          'transaction_bytes': len(raw_of[n]), 'compute_units': t['cu']})
assert driver_log.count('GHOST V46E1 WALLET PROVED ') == driver_log.count('GHOST V46E1 WALLET TRANSACTION EXECUTED ') == 10 and fin.count('GHOST V46E1 WALLET TRANSACTION VERIFIED WITH THE SDK ') == 10, 'ten transactions of the wallets'
# The same Rust phase opened every leaf of the final tree with the SDK and the wallets' keys: 38 notes of the plan and
# the third wallet's five; the two that are left unspent; and what the four withdrawals paid out, in this checker's numbers.
assert f'GHOST V46E1 EVERY LEAF OPENED WITH THE SDK leaves=43 planned=38 third_wallet=5 unspent_planned=2 withdrawn_lamports={PAID_OUT[7] + PAID_OUT[9]} withdrawn_base={PAID_OUT[6] + PAID_OUT[8]}\n' in fin, 'the Rust phase opened every leaf with the SDK'
# Funding comes between the recovery of the state and the proof of the operation, and the tree is read again after it.
for i, ks in ((0, (0, 1)), (1, (2, 3)), (3, (4,)), (4, (5,))):
    for k in ks: assert position_of(f'GHOST V46E1 WALLET TRANSACTION EXECUTED {MOVES[k]} ') < position_of(SOURCE_JOIN[TREE_SOURCE[i]]) < position_of(f'GHOST V46E1 PROVED {settled[i]} ') and by[MOVES[k]]['slot'] <= TREE_AT[TREE_SOURCE[i]], f'{MOVES[k]}: before the read of the tree that {NAMES[i]} was proven from'
assert position_of('GHOST V46E1 RECOVERY JOINED after the last operation: ') < position_of(f'GHOST V46E1 WALLET PROVED {MOVES[6]} ') and by['close_position1']['slot'] < by[MOVES[6]]['slot'], 'the wallets took their notes out after the pool was closed and recovered'
# The window that passed, and the proof that went stale: what the driver says is what the ledger recorded.
S, E = MISSED['window']
assert position_of(f'GHOST V46E1 WINDOW MISSED {passed[0]} window={S}..{E}: refused at slot {by["remove_missed_before_window"]["slot"]} before it and at slot {by["remove_missed_after_window"]["slot"]} after it (custom 7106 both times); the stage was cancelled. The same request is proven again for a new window.\n') \
    < position_of(f'GHOST V46E1 PROVED {settled[2]} '), 'the window that passed'
S, E = EARLY['window']
assert position_of(f'GHOST V46E1 STALE PROOF REFUSED {stale[0]}: it ran against version 5 at slot {by["trader_exit_early_rollback"]["slot"]} (rolled back), founder_exit settled at slot {by["founder_exit"]["slot"]}, and at slot {by["trader_exit_early"]["slot"]}, inside its window {S}..{E}, it was refused (custom 7105). The trader recovers version 6 and proves again.\n') \
    < position_of('GHOST V46E1 RECOVERED 5-founder_exit '), 'the proof that went stale'
assert PROVEN[settled[6]]['recovery'] == 'recovery/5-founder_exit' and PROVEN[settled[6]]['asked_at_slot'] > by['trader_exit_early']['slot'], 'the trader proved again from the recovery of version 6'
# The third wallet, as the driver saw it: five deposits, one leaf and one root each, where this checker's script puts them.
WHEN = ['after bootstrap, before the recovery of its state', 'after the recovery of version 2, before the proofs of remove', 'while the staged proof of buy waits for its window', 'after sell, before the recovery of its state', 'after the recovery of version 6, before the proof of trader_exit']
ROOT_AFTER = [APPENDS.index(f'stranger-deposit-{k_}') + 1 for k_ in range(5)]; assert ROOT_AFTER == [8, 12, 15, 19, 21]
assert run['third_wallet'] == [{'slot': foreign_slots[k_], 'leaf': STRANGER_LEAF[k_], 'root_index': ROOT_AFTER[k_], 'amount': STRANGER[k_], 'when': WHEN[k_]} for k_ in range(5)], 'the driver\'s record of the third wallet'
third = [f'GHOST V46E1 THIRD WALLET DEPOSITED {STRANGER[k_]} lamports at slot {foreign_slots[k_]}: leaf {STRANGER_LEAF[k_]}, root index {ROOT_AFTER[k_]} ({WHEN[k_]})\n' for k_ in range(5)]
BETWEEN = [('GHOST V46E1 LEDGER EXECUTED bootstrap ', 'GHOST V46E1 RECOVERED 0-bootstrap '), (JOINED[2], 'GHOST V46E1 PROVED remove_missed '), ('unchanged_except_fee=true buy_before_window ', 'unchanged_except_fee=true buy_rollback '),
           ('GHOST V46E1 LEDGER EXECUTED sell ', 'GHOST V46E1 RECOVERED 4-sell '), (JOINED[6], 'GHOST V46E1 PROVED trader_exit ')]
for k_ in range(5): assert position_of(BETWEEN[k_][0]) < position_of(third[k_]) < position_of(BETWEEN[k_][1]), f'the third wallet\'s deposit {k_} was not sent {WHEN[k_]}'
assert position_of('GHOST V46E1 RECOVERED 6-trader_exit ') < position_of('GHOST V46E1 RECOVERY JOINED after the last operation') < position_of('GHOST V46E1 RECOVERY READS MATCHED THE DRIVER states=7 accounts=14 tree_reads=6\n'), 'the closed pool was recovered before the run ended'
assert f'GHOST V46E1 LIVE LIFECYCLE COMPLETE operations=7 pool_version=7 shares=0 proofs_made={len(PROVEN)} settled=7 window_passed=1 stale=1 ready_too_late={len(late)} third_wallet_deposits=5 wallet_transactions=10 transactions={N}\n' in driver_log, 'the driver\'s last line'
# What the holder holds at the end: the key of version 1, as it was handed over, and nothing else.
assert [f.name for f in (rv / 'holders').iterdir()] == ['away'] and [f.name for f in (rv / 'holders/away').iterdir()] == ['key'], 'the holder at the end'
assert (rv / 'holders/away/key').read_text() == f'1 {KEYS[0]:064x}\n' == (fx / 'pool-keys.txt').read_text().splitlines()[0] + '\n', 'the key of the holder that was away was never replaced'
assert (rv / 'previous-pool-account.bin').read_bytes() == pool_bytes and (rv / 'previous-tree-account.bin').read_bytes() == final_tree, 'the last accounts the tool kept'
# The transaction records it read from the source, one per signature: the twenty-six accepted transactions that name
# the tree -- every append, and the founder's two withdrawals -- each at the slot and with the bytes the driver signed.
KEPT_TX = APPENDS + MOVES[6:8]
assert len(KEPT_TX) == 26 and sorted(f.name for f in (rv / 'transactions').iterdir()) == sorted(signature_of[l_] + '.json' for l_ in KEPT_TX), 'the transaction records the tool kept'
for l_ in KEPT_TX:
    tx = json.loads((rv / 'transactions' / (signature_of[l_] + '.json')).read_text()); sigs_, msg_, _, _ = decode(raw_of[l_])
    assert tx['slot'] == by[l_]['slot'] and tx['meta']['err'] is None and tx['transaction']['signatures'] == [b58(x_) for x_ in sigs_], f'{l_}: the record the tool read'
    assert [un58(k_) for k_ in tx['transaction']['message']['accountKeys']] == [msg_[4 + 32 * j:36 + 32 * j] for j in range(msg_[3])] and len(tx['transaction']['message']['instructions']) == 2, f'{l_}: the message of the record the tool read'

# ----- an observer's view: nothing the run put on the ledger contains a hidden value in the clear -----
# Searched: the signed bytes and the logs of every transaction of the run -- the deposits, the wallets' own transactions,
# the staged payloads of all proofs, the withdrawals -- every account's data before and after each of them, the tree and
# pool accounts after each operation, and the tree account as each of the thirteen reads of the recovery tool kept it
# (so also after a wallet funded itself, and after the withdrawals). Hidden: the reserves after each operation; every
# amount an operation moved; what the statement that never settled would have paid; state salts, pool keys and reserve
# blindings; and, new in this run, the amount and the blinding of every note a wallet made for itself or was paid by
# the pool. Each hidden number as 8 bytes in both byte orders and as a decimal number in the logs; each field element
# as 32 bytes in both byte orders and as hex in the logs.
# Public by design and not searched for: addresses, operations, slots, share balances and the share supply, rents, fees,
# the four deposits, the four amounts taken out, the third wallet's deposits.
# Not shown as such, but readable in this run: the two notes the trader keeps. The custody accounts are public, and they
# hold the sum of all unspent notes of an asset. At the end nobody but the trader and the third wallet has notes in this
# shielded pool, and the third wallet's are its public deposits: so the trader's base note is the token custody's balance
# and its lamport note is the lamport custody less those deposits. A note is hidden among the notes of others.
PUBLIC_AMOUNTS = sorted({d_[2] for d_ in DEPOSITS} | set(PAID_OUT[6:]) | set(STRANGER))
assert tok(end['spl_vault']) == KEPT[1] and end['sol_vault']['lamports'] - rent(0) - sum(STRANGER) == KEPT[0] and not set(KEPT) & set(PUBLIC_AMOUNTS), 'what the trader keeps is what custody holds besides the deposits of the third wallet'
public_numbers = set(supply_after) | {s_ for pair in shares_after for s_ in pair if s_} | {rent(n_) for n_ in (0, 11, 80, 82, 165, P_LEN, 4212, 40080)} | {FEE, TREE_FEE} | set(PUBLIC_AMOUNTS)
hidden += [(f'trader_exit_early: reserve {j}', v_, 8) for j, v_ in enumerate(EARLY['plain'][:4]) if v_] + [('trader_exit_early: amount moved', v_, 8) for v_ in sorted(set(EARLY_OUT) | {EARLY_OUT[1] + EARLY_OUT[2]}) if v_]
hidden += [('trader_exit_early: state salt', EARLY['plain'][4], 32)] + [(f'trader_exit_early: reserve blinding {j}', EARLY['plain'][5 + j], 32) for j in range(2)]
for (l_, j), v_ in NOTE.items():
    if v_['kind'] in 'ds': continue   # a deposit's amount is public and its blinding is derived from the tree address and the leaf index
    if v_['spent_in'] is not None: hidden.append((f'{l_}: amount of note {j}', v_['amount'], 8))   # (the two notes the trader keeps: see above)
    if v_['role'] != 'pool': hidden.append((f'{l_}: blinding of note {j}', v_['blinding'], 32))
hidden += [(f'{MOVES[k]}: amount of a note it spends', v_, 8) for k in range(10) for v_ in MOVE_INPUTS[k] if v_ not in HAVE]
# No hidden amount happens to be one of the public ones: the search below skips nothing it should look for.
assert not {v_ for _, v_, w_ in hidden if w_ == 8} & set(PUBLIC_AMOUNTS), 'an amount this run must hide is the amount of a deposit or of a withdrawal'
observed = {}; log_text = []
for t_, s in zip(log, steps):
    observed.setdefault(base64.b64decode(s['raw_base64']), t_['tag'] + ': signed transaction'); log_text += t_['logs']
    for side in ('b', 'a'):
        for n_, row in t_[side].items():
            if row is not None and 'data' in row: observed.setdefault(raw(row), f'{t_["tag"]}: account {n_}')
for i, name in enumerate(NAMES):
    for kind in ('tree', 'pool'): observed.setdefault((c / f'ledger-state/{kind}.{i}-{name}.bin').read_bytes(), f'{name}: {kind} account')
for label in sorted(BEHIND): observed.setdefault((rv / label / 'tree-account.bin').read_bytes(), f'read {label}: tree account')
log_text = '\n'.join(log_text); assert log_text.count('GHOST_V46D_') >= 60 and len(observed) > 150 and any(EARLY['payload'][1 + WIRE:1 + WIRE + CHUNK // 2] in data_ for data_ in observed), 'the observer\'s material'
searched = 0
for what, value, width in hidden:
    if width == 8 and (value in public_numbers or value < 2 ** 16): continue
    for pattern in {value.to_bytes(width, 'little'), value.to_bytes(width, 'big')}:
        for data, where in observed.items(): assert pattern not in data, f'{what} appears in the clear in {where}'
    for text in ([str(value)] if width == 8 else [value.to_bytes(32, 'big').hex(), value.to_bytes(32, 'little').hex()]): assert not re.search(r'(?<![0-9a-f])' + text + r'(?![0-9a-f])', log_text), f'{what} appears in a log line'
    searched += 1
assert searched >= 120, f'only {searched} hidden values were searched for'
# What the ledger does show of the amounts: the four deposits and the four withdrawals. From them an observer computes,
# per wallet and asset, what was taken out minus what was put in. For the founder, who took out everything, that is its
# whole result. For the trader, who left two notes behind, it is a lower bound of nothing in particular.
SIX = sorted([FUND[k] for k in range(6)]); assert SIX == [123_456_789, 350_000_003, 1_000_000_002, 1_750_000_003, 4_000_000_007, 7_000_000_011] and not set(SIX) & set(PUBLIC_AMOUNTS), 'the six amounts V46D5 published through its deposits'
net = lambda role_, asset_: taken[role_][asset_] - HAVE[asset_]
status = {
    'release': 'BLOCKED', 'suite_revision': 'V46E1',
    'scope': 'revision 3 (private checkpoint) as signed transactions on a fresh local ledger of the pinned validator, every proof made during the run from recovered data as in V46D5, and the wallets funding themselves: four deposits of round amounts, six shielded transactions of the wallets\' own that make the note an operation takes, four withdrawals after the pool is closed; a third wallet wrote to the same tree in between; synthetic keys, seeded verifying key',
    'live_lifecycle': 'PASSED_LOCAL_SEEDED_KEY', 'proofs_from_recovered_data': 'PASSED_LOCAL', 'private_funding_and_withdrawals': 'PASSED_LOCAL', 'validator_version': ledger['version'], 'genesis_hash': ledger['genesis_hash'], 'ticks_per_slot': ledger['ticks_per_slot'],
    'signed_transactions': len(log), 'accepted': len(log) - len(REFUSED), 'refused_unchanged_except_fees': len(REFUSED), 'rollbacks_after_full_execution': 8, 'refused_before_window': 8, 'refused_after_window': 1, 'refused_for_a_stale_state': 1, 'refused_by_shielded_pool': 0,
    'operations': summary, 'deposits': 4, 'wallet_transactions': moves_summary, 'wallet_transactions_that_fund_an_operation': 6, 'wallet_withdrawals': 4, 'nullifier_records': 36,
    'proofs': proofs_summary, 'proofs_made': len(PROVEN), 'proofs_settled': 7, 'proofs_whose_window_passed': 1, 'proofs_gone_stale': 1, 'proofs_ready_too_late_and_made_again': len(late), 'shielded_pool_proofs_made_in_all': len(PROVEN) + 10,
    'operations_settled_against_a_root_older_than_the_current_one': older,
    'third_wallet': [{'deposit': k_, 'lamports': STRANGER[k_], 'slot': foreign_slots[k_], 'leaf': STRANGER_LEAF[k_], 'root_index': ROOT_AFTER[k_], 'when': WHEN[k_]} for k_ in range(5)],
    'amounts_the_ledger_shows': {'deposits': [{'wallet': WALLET[r_], 'asset': ('lamports', 'base units')[a_], 'amount': v_} for r_, a_, v_ in DEPOSITS],
                                 'taken_out': [{'wallet': WALLET[MOVE_WHO[k_]], 'asset': ('lamports', 'base units')[MOVE_ASSET[k_]], 'amount': PAID_OUT[k_]} for k_ in range(6, 10)],
                                 'taken_out_minus_deposited': {WALLET[r_]: {'lamports': net(r_, 0), 'base units': net(r_, 1)} for r_ in range(2)},
                                 'the_founder_took_out_everything_it_had': True,
                                 'the_trader_left_two_notes': 'not shown as such; readable in this run from the custody accounts, because nobody else but the third wallet, whose deposits are public, has notes in this shielded pool'},
    'amounts_of_operations_readable_from_deposits_or_withdrawals': [], 'amounts_v46d5_published_through_its_deposits_and_this_run_does_not': SIX,
    'final': {'pool_version': 7, 'share_supply': 0, 'custody_lamports': end['sol_vault']['lamports'] - rent(0), 'custody_tokens': tok(end['spl_vault']), 'custody_is': 'the third wallet\'s five deposits and the two notes the trader kept',
              'founder_lamports': end['founder']['lamports'], 'trader_lamports': end['trader']['lamports'], 'founder_tokens': tok(end['founder_token']), 'trader_tokens': tok(end['trader_token']), 'tree_leaves': 43, 'tree_roots': 24},
    'leaves_opened_here': opened_leaves,
    'checkpoints_decrypted_here': 8, 'wrong_keys_refused_per_checkpoint': 3,
    'reads_of_the_tree_alone': [{'label': label, 'when': why, 'read_at_finalized_slot': TREE_AT[label], 'leaves': leaves_after(behind), 'root_index': behind, 'ledger_finalized_at_the_join': int(tree_joins[k_][3])} for k_, (label, why, behind) in enumerate(TREE_READS)],
    'states_recovered_by_the_tool': recovered_states, 'recovered_before_the_next_proof_was_made': 6, 'reserve_notes_recovered': 12, 'merkle_paths_climbed_here': 12,
    'recovery_faults_rehearsed_per_state': len(table), 'recovery_faults_refused_in_all': sum(c_[1] for c_ in scenario_counts), 'recovery_faults_with_the_same_result_in_all': sum(c_[0] for c_ in scenario_counts),
    'recovery_faults_not_applicable_in_all': sum(c_[2] for c_ in scenario_counts),
    'holders': {'away': 'key of version 1, nothing else kept: 7 states'},
    'hidden_values_searched_in_everything_the_run_published': searched, 'hidden_values_found_in_the_clear': 0, 'ledger_items_searched': len(observed),
    'total_fees': sum(fees), 'finalized': True,
    'program_sha256': sha((c / 'sbf/ghost_atomic_cpi_gate.so').read_bytes()), 'compute_units_max': max(s['compute_units'] for s in summary), 'largest_transaction_bytes': max(len(v_) for v_ in raw_of.values()),
    'proofs_verified_by': 'the two programs on the ledger; this checker verifies none',
    'public_by_design': ['who signs every transaction, and so who funds, trades, adds, removes and withdraws', 'the kind of every operation, and when', 'share balances and the share supply', 'how many notes a transaction spends and makes (unused proof slots are compact)',
                         'that the notes a wallet\'s own transaction makes are its own', 'deposits and withdrawals: wallet, asset, amount'],
    'readable_by_a_holder_of_the_pool_key': ['the reserves after every operation, and so the size of every trade, add and remove, together with who signed it'],
    'not_rehearsed': ['a relayer or another fee payer: every wallet signs and pays for its own transactions', 'random padding of unused proof slots', 'a wallet that receives notes from another wallet before it funds itself', 'withdrawals spread over time or to other accounts',
                      'a processed nullifier queue', 'a second ledger source', 'a fork or reorganization', 'two machines: prover, recovery tool and validator run on one', 'more than one holder of the pool key (V46D4)'],
    'independent_audit': 'NOT_PERFORMED', 'production_ceremony': 'NOT_PERFORMED'}
(e / 'gate-status.json').write_text(json.dumps(status, indent=2) + '\n')
print('GHOST V46E1 LEDGER AND NOTE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY')
V46E1_CHECK_PY
cat > "$C/prove.sh" <<'V46E1_PROVE_SH'
#!/usr/bin/env bash
# V46E1 prove command: what the driver asks for during the ledger run. It does not talk to the ledger.
#   prove.sh <name>        one proof pair for one operation, as in V46D5: after the driver wrote live/<name>.request
#                          (operation, slot window, which recovery output and which read of the tree to prove from).
#                          Builds the witness, asks the local shielded pool prover for the transact proof and xark for
#                          the application proof; leaves live/<name>.{json,public.le,spp.bin,inputs.tsv,outputs.tsv,
#                          instruction.bin}. Everything it prints goes to evidence/live-<name>.txt.
#   prove.sh <name> move   one transaction of a wallet's own (a split that funds an operation, or a withdrawal): after
#                          the driver wrote live/<name>.request (which transaction, which read of the tree). Asks the
#                          local shielded pool prover for the transact proof; leaves live/<name>.{spp.bin,metas,data,
#                          program,inputs.tsv,outputs.tsv}. No application proof: the pool's program is not involved.
#                          Everything it prints goes to evidence/move-<name>.txt.
set -euo pipefail
name=${1:-}; mode=${2:-live}; [[ "$name" =~ ^[a-z0-9_]+$ && ( "$mode" == live || "$mode" == move ) ]] || { echo 'usage: prove.sh <name> [move]' >&2; exit 2; }
W=${GHOST_V46E1_W:?}; C=${GHOST_V46E1_C:?}; RUSTUP_DIR=${GHOST_V46E1_RUSTUP:?}
[[ -s "$C/live/$name.request" && ! -e "$C/evidence/$mode-$name.txt" ]] || { echo "prove.sh: no request for $name, or it was proven before" >&2; exit 2; }
exec > "$C/evidence/$mode-$name.txt" 2>&1
local_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb CARGO_NET_OFFLINE=true ZOLANA_PROVER_URL=http://127.0.0.1:3001 NO_PROXY=127.0.0.1,localhost "$@"; }
# The witness; for an operation the relation evaluated natively; the shielded pool proof from the prover.
(cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" GHOST_V46E1_OUT="$C" GHOST_V46E1_PHASE="$mode" GHOST_V46E1_REQUEST="$C/live/$name.request" cargo test --release --locked --offline --test private_funding private_funding -- --exact --nocapture --test-threads=1 </dev/null)
if [[ "$mode" == move ]]; then
  [[ -s "$C/live/$name.spp.bin" && -s "$C/live/$name.metas" && -s "$C/live/$name.data" ]]
  echo "GHOST V46E1 WALLET PROOF READY $name"; exit 0
fi
# The application proof, under the seeded key; exported in the form the program reads.
xark(){ (cd "$C/circuit" && local_run "$C/tools/xark" "$@" </dev/null); }
mkdir -p "$C/live/proofs" "$C/live/export"
xark prove --inputs "$C/live/$name.json" --out "$C/live/proofs/$name"
xark verify --proof "$C/live/proofs/$name/proof.bin" --public-inputs "$C/live/proofs/$name/public_inputs.bin"
xark export --proof "$C/live/proofs/$name/proof.bin" --public-inputs "$C/live/proofs/$name/public_inputs.bin" --out "$C/live/export/$name" --crate-name ghost-state-verifier
cmp "$C/live/export/$name/public_inputs.solana.bin" "$C/live/$name.public.le"
cmp "$C/live/export/$name/verifying_key.solana.bin" "$C/reference-verifying-key.solana.bin"
[[ $(wc -c < "$C/live/export/$name/instruction_data.bin") == 1344 ]]
cp "$C/live/export/$name/instruction_data.bin" "$C/live/$name.instruction.bin"
echo "GHOST V46E1 PROOF PAIR READY $name"
V46E1_PROVE_SH
(cd "$C" && sha256sum AUTHORIZATION.md CHECKPOINT.md REVISION-3.md FUNDING.md spp.so token.so tools/xark driver.py recover.py check.py prove.sh sbf/ghost_atomic_cpi_gate.so host/{Cargo.toml,Cargo.lock,tests/private_funding.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} fixtures/* mollusk-v46d3/* evidence/prior-program.sha256 > evidence/sources.sha256)
for pin in '09d6b83795b1599dc98ddc5b5139a1ae0123782d6355004dde3f3bcc6225f7b5  host/tests/private_funding.rs' 'f55f7e5bdfc0b96d07a091530de1e54740be06127e5058f2c5a9205cda4d4a22  driver.py' '7288dc35d6a498e4354815502321a635e66140331d5bd177836c49f812e207b9  recover.py' '39a8b9ab3b1d83362305fe73143d5af150c8a0500d3c6d5bdbb30c49e7505d23  check.py' '491edcd9312da56d5f822448d124971ec840fec9fc27b64e9168e3cfd59a6b12  prove.sh' '707ae31d926cd06e4c96fcb9e5009e65ce1ce5a9e72620f9f54ca44993940550  FUNDING.md'; do
  grep -Fxq "$pin" "$C/evidence/sources.sha256" || { echo "A source written by this script is not the one it pins (${pin##* }); the script file is damaged." >&2; exit 1; }
done
RUSTUP_DIR=$(realpath "${RUSTUP_HOME:-$HOME/.rustup}")
# Same build environment as the earlier gates, so their release build cache is reused. Host tests are offline; only the
# wasm build of the relation may fetch the crates its pinned lock names, as in V46D2.
local_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb CARGO_NET_OFFLINE=true ZOLANA_PROVER_URL=http://127.0.0.1:3001 NO_PROXY=127.0.0.1,localhost "$@"; }
online_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb NO_PROXY=127.0.0.1,localhost "$@"; }
local_run rustc --version | grep -E '^rustc 1\.98\.1([[:space:]]|$)'
# The complete log of each Rust phase, with the programs' own log lines, goes to evidence/<phase>.txt.
phase(){ (cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" GHOST_V46E1_OUT="$C" GHOST_V46E1_PHASE="$1" cargo test --release --locked --offline --test private_funding private_funding -- --exact --nocapture --test-threads=1 </dev/null) 2>&1 | tee "$C/evidence/$1.txt" | grep --line-buffered -Ev '^\[[^]]*(DEBUG|TRACE) '; }
# Phase 1 (no ledger): the plan. Every note of the run is derived with the SDK and checked against the oracle and
# against the states V46D2 sealed; the starting accounts are rebuilt; the four deposits are run under Mollusk with
# the pinned program, and the tree they leave is the reference for the ledger's. No proof is made here, and no
# sealed proof is ever sent.
phase prepare
grep -Eq '^GHOST V46E1 FIXTURES EXPORTED deposits=4 wallet_transactions=10 operations=7 genesis_accounts=10 custody_lamports=40000000000 custody_tokens=30000000000 tree_leaves=4$' "$C/evidence/prepare.txt"
py -u "$C/driver.py" "$C" accounts | tee "$C/evidence/driver.txt"
SPP_ID=ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW; TOKEN_ID=TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA; APP_ID=6QWeT6FpJrm8AF1btu6WH2k2Xhq6t5vbheKVfQavmeoZ
grep -Fxq "PROGRAM spp_program $SPP_ID" "$C/evidence/driver.txt"; grep -Fxq "PROGRAM token_program $TOKEN_ID" "$C/evidence/driver.txt"; grep -Fxq "PROGRAM amm_program $APP_ID" "$C/evidence/driver.txt"
[[ $(find "$C/genesis/validator-accounts" -maxdepth 1 -type f -name '*.json' | wc -l) == 10 && $(find "$C/fixtures" -type f | wc -l) == 33 ]]
# The relation, compiled here from the sealed source: it must be the circuit V46D2 sealed, byte for byte. Then the
# same deliberately unsafe seeded setup: it must give the verifying key V46D2 sealed, which is the key inside the
# sealed program. The proving key it gives is used for every application proof of this run.
K="$C/circuit/target/xark/ghost-amm-note-binding"; KE="$E/circuit/target/xark/ghost-amm-note-binding"
(cd "$C/circuit" && online_run "$XARK" build </dev/null) 2>&1 | tee "$C/evidence/build-circuit.txt"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null)
cmp "$K/circuit.xbc" "$KE/circuit.xbc" || { echo 'The relation compiled here is not the circuit V46D2 sealed.' >&2; exit 1; }
(cd "$C/circuit" && local_run "$XARK" setup --deterministic-rng 4701 --domain radix2 </dev/null) 2>&1 | tee "$C/evidence/setup.txt"
[[ -s "$K/pk.bin" ]]; cmp "$K/vk.bin" "$KE/vk.bin" || { echo 'The seeded setup did not give the verifying key V46D2 sealed.' >&2; exit 1; }
(cd "$C" && sha256sum circuit/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin} > evidence/circuit.sha256)
cp "$E/export/bootstrap/verifying_key.solana.bin" "$C/reference-verifying-key.solana.bin"
# Nothing may be compiled while the ledger runs: the test binary the prove command starts must be up to date now.
(cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" cargo test --release --locked --offline --test private_funding --no-run </dev/null) > "$C/evidence/build-test.txt" 2>&1 || { tail -n 20 "$C/evidence/build-test.txt" >&2; exit 1; }
# Phase 2: a fresh ledger. The genesis mint is a keyless synthetic address, so the validator never reads a wallet
# file; its own identity keys are generated inside the ledger directory. Its built-in faucet is capped at zero.
# The three programs are loaded from the ELF files with no upgrade authority. The ledger starts at slot 64 with
# long slots, so that one signed transaction and its two account snapshots fit into a slot.
# By default this validator keeps 10,000 shreds and prunes older slots every 512 slots. This run is longer than that,
# and a holder with nothing but a key rebuilds the tree from its first leaf: with the default, the history of the
# first deposits is gone before the last recovery reads it, and the tool refuses. So the limit is set out of reach.
read -r RPC_PORT FAUCET_PORT GOSSIP_PORT DYNAMIC_LO DYNAMIC_HI GENESIS_MINT < <(py - <<'V46E1_PORTS'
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
a='123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz';n=int.from_bytes(hashlib.sha256(b'ghost-v46e1-keyless-local-genesis-mint').digest(),'big');m=''
while n: n,d=divmod(n,58);m=a[d]+m
print(base,base+2,base+3,base+8,base+63,m)
V46E1_PORTS
)
[[ "$RPC_PORT" =~ ^[0-9]+$ && "$FAUCET_PORT" =~ ^[0-9]+$ && "$GOSSIP_PORT" =~ ^[0-9]+$ && "$DYNAMIC_LO" =~ ^[0-9]+$ && "$DYNAMIC_HI" =~ ^[0-9]+$ && -n "$GENESIS_MINT" ]]
printf 'GHOST V46E1 starting the pinned local validator; requests go to 127.0.0.1:%s only (ledger %s)\n' "$RPC_PORT" "$C/ledger"
printf 'GHOST V46E1 the ledger run takes about %s minutes: slots last %s.%s s (%s ticks). Before each proof it waits for the last write to the tree to be finalized and read (32 slots), twice where the actor funds itself first; each proof of an operation names a window some thirty slots ahead and waits for it.\n' "$(( (660 * TICKS / 160 + 59) / 60 ))" "$(( TICKS / 160 ))" "$(( TICKS * 10 / 160 % 10 ))" "$TICKS"
env -i HOME="$W/home" PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb NO_PROXY=127.0.0.1,localhost \
  "$VALIDATOR" --ledger "$C/ledger" --reset --quiet --bind-address 127.0.0.1 --rpc-port "$RPC_PORT" --faucet-port "$FAUCET_PORT" \
  --gossip-port "$GOSSIP_PORT" --dynamic-port-range "$DYNAMIC_LO-$DYNAMIC_HI" \
  --faucet-per-request-sol-cap 0 --faucet-per-time-sol-cap 0 --mint "$GENESIS_MINT" \
  --warp-slot 64 --ticks-per-slot "$TICKS" --limit-ledger-size 50000000 \
  --upgradeable-program "$SPP_ID" "$C/spp.so" none --upgradeable-program "$TOKEN_ID" "$C/token.so" none \
  --upgradeable-program "$APP_ID" "$C/sbf/ghost_atomic_cpi_gate.so" none \
  --account-dir "$C/genesis/validator-accounts" > "$C/evidence/validator.stdout.txt" 2>&1 &
VPID=$!
py -u "$C/driver.py" "$C" ready "$RPC_PORT" "$VPID" "$TICKS" | tee -a "$C/evidence/driver.txt"
# Phase 3: four signed deposits of round amounts, each in its own slot; then the ledger's tree is authenticated in
# Rust against the tree the pinned program built under Mollusk from the same deposits.
py -u "$C/driver.py" "$C" fund | tee -a "$C/evidence/driver.txt"
phase funded
grep -Eq '^GHOST V46E1 LEDGER TREE AUTHENTICATED funded leaves=4 root_index=4 queue_next=1 ' "$C/evidence/funded.txt"
# Phase 4: the seven operations, and around them the wallets' own transactions. Before bootstrap, add, buy and sell
# the actor makes the note the operation takes: the driver calls `prove.sh <name> move`, which asks the prover for one
# shielded pool proof, and sends the transaction to the shielded pool itself; then the tool reads the tree again. Then,
# as in V46D5: the driver chooses a window and calls prove.sh for the proof pair; the payload is staged, refused
# before its window, rolled back inside it, and settled. In between: the third wallet's five deposits, a window that
# passes, a proof that goes stale. After the pool is closed, four withdrawals.
# evidence/driver.txt has every line; the terminal omits the staging transactions.
export GHOST_V46E1_W="$W" GHOST_V46E1_C="$C" GHOST_V46E1_RUSTUP="$RUSTUP_DIR"
py -u "$C/driver.py" "$C" lifecycle "$C/prove.sh" "$ROOM" | tee -a "$C/evidence/driver.txt" | grep --line-buffered -Ev ' SIGNED ACCEPTED .*-(begin|write[0-9]+) slot='
py -u "$C/driver.py" "$C" finalize | tee -a "$C/evidence/driver.txt"
phase final
grep -Fxq 'GHOST V46E1 RECOVERY OUTPUT MATCHED THE SDK states=7 reserve_notes=12 merkle_paths=12 foreign_leaves=5' "$C/evidence/final.txt"
grep -Fxq 'GHOST V46E1 EVERY LEAF OPENED WITH THE SDK leaves=43 planned=38 third_wallet=5 unspent_planned=2 withdrawn_lamports=39111805269 withdrawn_base=29945484726' "$C/evidence/final.txt"
stop_validator
if [[ -s "$C/ledger/genesis.bin" ]]; then (cd "$C" && sha256sum ledger/genesis.bin > evidence/ledger-genesis.sha256); fi
LEDGER_SIZE=$(du -sh "$C/ledger" 2>/dev/null | cut -f1)
printf 'GHOST V46E1 local validator stopped; ledger at %s (%s, not part of the evidence manifest)\n' "$C/ledger" "$LEDGER_SIZE"
# Phase 5: separate reconciliation from the recorded evidence only -- the ledger run, the wallets' own transactions,
# every proof, every checkpoint, the recovery output and its rehearsal, the opening of every leaf, the balance of
# every transaction, and an observer's search of everything the run published -- then reseal the baselines and inputs.
py -u "$C/check.py" "$C" | tee "$C/evidence/postcheck.txt"
grep -Fxq 'GHOST V46E1 LEDGER AND NOTE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' "$C/evidence/postcheck.txt"
verify
cmp "$C/spp.so" "$P/spp.so"; cmp "$C/token.so" "$P/token.so"; cmp "$C/sbf/ghost_atomic_cpi_gate.so" "$F/sbf/ghost_atomic_cpi_gate.so"
diff -rq "$F/fixtures" "$C/fixtures"; diff -rq "$F/snapshots" "$C/mollusk-v46d3"; cmp "$C/CHECKPOINT.md" "$E/CHECKPOINT.md"
cmp "$C/tools/xark" "$E/tools/xark"; cmp "$K/circuit.xbc" "$KE/circuit.xbc"; cmp "$K/vk.bin" "$KE/vk.bin"; cmp "$C/reference-verifying-key.solana.bin" "$E/export/bootstrap/verifying_key.solana.bin"
(cd "$C" && sha256sum -c evidence/circuit.sha256 >/dev/null)
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null)
(cd "$C" && { sha256sum DO_NOT_DEPLOY.txt AUTHORIZATION.md CHECKPOINT.md REVISION-3.md FUNDING.md spp.so token.so tools/xark reference-verifying-key.solana.bin driver.py recover.py check.py prove.sh sbf/ghost_atomic_cpi_gate.so host/{Cargo.toml,Cargo.lock,tests/private_funding.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} circuit/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin}; find fixtures mollusk-v46d3 genesis reference ledger-state recovery live evidence -type f ! -name v46e1-results.sha256 -print0 | sort -z | xargs -0 sha256sum; } > evidence/v46e1-results.sha256 && sha256sum -c evidence/v46e1-results.sha256 >/dev/null)
# The block store is almost entirely empty ticks. After a pass it is removed unless asked for; a stopped run keeps everything.
if [[ "${GHOST_V46E1_KEEP_LEDGER:-0}" != 1 && -n "$C" && -d "$C/ledger/rocksdb" ]]; then
  rm -rf -- "$C/ledger/rocksdb"
  printf 'GHOST V46E1 removed the block store of the local ledger (most of %s); genesis, the validator log and its snapshots stay in %s. GHOST_V46E1_KEEP_LEDGER=1 keeps it.\n' "$LEDGER_SIZE" "$C/ledger"
fi
# So is the build cache of the relation: the circuit, both keys and every proof stay.
if [[ "${GHOST_V46E1_KEEP_LEDGER:-0}" != 1 && -n "$C" && -d "$C/circuit/target/xark-wasm" ]]; then
  BUILD_SIZE=$(du -sh "$C/circuit/target/xark-wasm" 2>/dev/null | cut -f1)
  rm -rf -- "$C/circuit/target/xark-wasm"
  printf 'GHOST V46E1 removed the build cache of the relation (%s); the circuit, both keys and every proof stay in the candidate. GHOST_V46E1_KEEP_LEDGER=1 keeps the cache too.\n' "$BUILD_SIZE"
fi
printf '\nGHOST V46E1 PRIVATE FUNDING AND WITHDRAWALS PASSED -- LOCAL VALIDATOR ONLY, SEEDED TEST KEY.\nCandidate: %s\nEvidence: %s/evidence/v46e1-results.sha256\nRead %s/FUNDING.md: section 3 says what the ledger shows and to whom, section 6 what this run does not show, section 7 what is yours to decide.\nThe independent audit and the ceremony remain OPEN. Never deploy.\n' "$C" "$C" "$C"
