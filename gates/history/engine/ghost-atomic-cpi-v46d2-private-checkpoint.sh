#!/usr/bin/env bash
# V46D2: proof feasibility for the PRIVATE CHECKPOINT revision of the V46C1 default-ring relation.
# Every transition publishes the opening of its successor state and of its two new reserve notes encrypted under
# the pool key, and the relation proves that ciphertext (CHECKPOINT.md). This gate derives the relation from the
# sealed V46C1 source, proves the seven operations of the canonical lifecycle with a seeded test key, has the prover
# refuse 32 bad witnesses, makes real shielded pool proofs for the new pool address, and reopens every checkpoint
# from its public statement and the pool key. No GHOST program exists for this rule yet, nothing signs for the pool
# address, and no pool operation is settled. No validator, real keys/funds, public RPC or deployment.
set -euo pipefail
umask 077
unset PYTHONOPTIMIZE PYTHONPATH PYTHONHOME
export LC_ALL=C
[[ $# == 2 ]] || { echo 'Usage: script <workspace> <passed V46D1>' >&2; exit 2; }
W=$(realpath -e "$1"); D=$(realpath -e "$2")
[[ "$W" == "$(realpath "$HOME")"/ghost-amm-atomic-cpi.* && "$(dirname "$D")" == "$W" && "$(basename "$D")" == reserve-checkpoint-v46d1.* ]] || { echo 'Arguments must be the atomic-CPI workspace and the passed V46D1 candidate inside it.' >&2; exit 2; }
for t in python3 cargo rustup sha256sum realpath cmp; do command -v "$t" >/dev/null || { echo "Missing required tool: $t" >&2; exit 1; }; done
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]]
[[ -s "$D/evidence/prior-paths.txt" ]] || { echo 'The V46D1 candidate has no evidence/prior-paths.txt.' >&2; exit 1; }
{ read -r P; read -r B; read -r S; read -r T; read -r U; read -r R; read -r G; } < "$D/evidence/prior-paths.txt"
P=$(realpath -e "$P"); B=$(realpath -e "$B"); S=$(realpath -e "$S"); T=$(realpath -e "$T"); U=$(realpath -e "$U"); R=$(realpath -e "$R"); G=$(realpath -e "$G")
[[ "$(dirname "$P")" == "$W" && "$(basename "$P")" == master-regression-v45-fix1.* && "$(dirname "$B")" == "$W" && "$(basename "$B")" == native-reserve-v46b1.* && "$(dirname "$S")" == "$W" && "$(basename "$S")" == native-reserve-v46b2.* && "$(dirname "$T")" == "$W" && "$(basename "$T")" == signed-settlement-v46b3-fix1.* && "$(dirname "$U")" == "$W" && "$(basename "$U")" == default-ring-proofs-v46c1.* && "$(dirname "$R")" == "$W" && "$(basename "$R")" == default-ring-program-v46c2.* && "$(dirname "$G")" == "$W" && "$(basename "$G")" == signed-lifecycle-v46c3.* ]]
py(){ python3 -I -B "$@"; }
verify(){
  py - "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" <<'V46D2_BASELINE'
import hashlib,json,re,sys
from pathlib import Path
p,b,s,t,u,r,g,v46d1=map(Path,sys.argv[1:]); sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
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
print('GHOST V46D2 SEALED V46D1, V46C3, V46C2, V46C1, V46B3 FIX1, B2, B1 AND V45 BASELINE MATCHED')
V46D2_BASELINE
}
verify
# The circuit tool is the xark 0.3.1 binary V46C1 used and sealed. Nothing is installed.
XARK="$U/tools/xark"
[[ -f "$XARK" && -x "$XARK" ]] || { echo "The sealed xark binary is missing or not executable: $XARK. No candidate created." >&2; exit 1; }
"$XARK" --version | grep -E '^xark 0\.3\.1([[:space:]]|$)' >/dev/null || { echo "This gate needs xark 0.3.1; $XARK reports: $("$XARK" --version 2>&1 | head -n 1). No candidate created." >&2; exit 1; }
# The local SPP prover must already be running on loopback. This gate neither starts nor downloads one.
py - <<'V46D2_PROVER' || { echo 'The local SPP prover is not answering on http://127.0.0.1:3001/health. Start it, then run this command again. No candidate created.' >&2; exit 1; }
import urllib.request
with urllib.request.build_opener(urllib.request.ProxyHandler({})).open('http://127.0.0.1:3001/health',timeout=5) as r: assert r.status==200
V46D2_PROVER
C=$(mktemp -d "$W/private-checkpoint-v46d2.XXXXXX")
trap 'rc=$?; echo "V46D2 stopped at line $LINENO (exit $rc); candidate preserved: $C" >&2' ERR
printf '\nGHOST V46D2 candidate: %s\n' "$C"
mkdir -p "$C"/{host/tests,circuit/src,evidence/negative,proofs,export,refused,tools}
cp "$U/host/"{Cargo.toml,Cargo.lock} "$C/host/"
cp "$U/circuit/"{Cargo.toml,Cargo.lock,rust-toolchain.toml} "$C/circuit/"
cp "$U/"{spp.so,token.so} "$C/"
cp -L "$XARK" "$C/tools/xark"; chmod 700 "$C/tools/xark"; XARK="$C/tools/xark"
printf '%s\n' "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" > "$C/evidence/prior-paths.txt"
"$XARK" --version > "$C/evidence/xark-version.txt"
cat > "$C/DO_NOT_DEPLOY.txt" <<'NOTICE'
TEST ONLY. A new revision of the V46C1 relation that publishes each successor state encrypted under a pool key, proven with a seeded Groth16 key that anyone can forge, over synthetic notes of publicly known test keys. The pool keys of this candidate are in fixtures/pool-keys.txt and are derived from fixed labels: they hide nothing. The SPP proofs here were produced by the local prover for transactions that were never sent. The pinned shielded pool program ran only in-process under Mollusk, for ten funding deposits and one bootstrap transfer on a scratch copy, all discarded. No program exists for the application id and nothing can sign for the pool address. This gate shows that the checkpoint can be proven and read back by a key holder. It does not show custody, authorization, a working pool, or privacy against anyone who holds a pool key or can see prices. No real funds, public RPC or deployment. Never reuse these keys. Do not upload fixtures, proofs, witness JSON, key files or ELF files.
NOTICE
cat > "$C/CHECKPOINT.md" <<'V46D2_RULE'
# V46D private checkpoint -- for review before the program is written

Status: a definition, with its relation proven in V46D2 under a seeded test key. No program enforces it yet.
It replaces the public opening of V46D1, which the project owner set aside on 2026-11-30 because it publishes the
pool's reserves and the size of every operation. Test keys only; never deploy.

## 1. The gap, and why V46D1's answer is not used

To build the next operation an actor needs the opening of the pool's current state and of its two reserve notes:
the four reserve numbers, the state salt and the two note blindings. The previous actor chose the salt and the
blindings privately. In V46C none of this is on the ledger, so an actor who disappears leaves a pool that nobody
else can use. V46D1 fixed that by publishing the opening in the clear. That keeps the pool usable by anyone, and
it shows everyone the reserves after every operation and therefore the size of every operation. The V45
architecture note already said: "Do not publish raw openings."

## 2. The rule

Every pool has a **pool key**, a secret field element. The founder chooses the first one at bootstrap.

| | |
|---|---|
| commitment of a key | `K = Poseidon("GHOSTLPK", k)` |
| the next key | `k' = Poseidon("GHOSTLPN", k)`, once per operation |
| pad | `pad_i = Poseidon("GHOSTLPE", k', h, i)`, `h` = the operation's private transaction hash |
| ciphertext | `c_i = m_i + pad_i` in the field, `i = 0..6` |
| plaintext `m` | base, net quote, fee quote, earned fees, successor state salt, base blinding, SOL blinding |

The relation gains nine public fields after the 25 of V46C1: the commitment of the prior key, the commitment of
the next key, and the seven ciphertext elements. It proves that

1. the prover knows the key behind the stored commitment (at bootstrap there is none and the field is 0);
2. the next key is the successor of that key (at bootstrap it is the founder's free choice);
3. the published commitment is the commitment of the next key;
4. the ciphertext is the encryption, under the next key, of exactly the successor state the proof transitions
   to and of the blindings of exactly the two reserve notes it creates (0 and 0 when the pool closes).

The state hash itself now also contains the commitment of the key that opens that state, so the key schedule
is part of the proven state. Nobody can publish a checkpoint that key holders cannot read, and nobody can
replace the key schedule.
The pad uses the private transaction hash as its nonce: two different transactions never share a pad, and the
prover has no nonce to choose badly. The cipher is the counter-mode construction the pinned shielded pool uses
for its own verifiable merge outputs (`PoseidonCtrV1`); like that one it has no authentication tag. A reader
accepts decrypted values only if they reproduce the proven state hash and both reserve commitments.

The program of the next gate will require the prior commitment to equal the one it stored. After the shielded
pool returns it will store the next commitment, the nonce and the ciphertext exactly as they were proven. It
will store nothing else about the state and print no amounts. The relation also gets its own identity:
application id `[80;32]`, config domain 47, new pool seeds. No V46C state, proof or reserve note satisfies it.

## 3. What continuing needs

1. The pool key of any version up to the current one. A holder moves an old key forward with public data only
   and checks it against the commitment in the pool account.
2. One read of the pool account at finalized commitment: version, share supply, state hash, reserve
   commitments, key commitment, nonce, ciphertext. With the key this gives the reserves, the salt and both
   reserve notes completely: owner, asset, amount, blinding, hence commitment and nullifier.
3. The position of the two reserve notes in the shielded pool tree and their Merkle paths, from the tree's leaf
   history, as for every shielded pool note.
4. The actor's own notes and keys.

No message from the previous actor and no service. A service can hand out the key; it is not needed by anyone
who already holds one.

## 4. What is public, and what is not

**Still public, by design of this relation and of the shielded pool's default ring:**
- the address that acts: it signs, it is in the statement, and its output notes carry it as owner tag;
- the kind of operation, its slot window, the pool's version;
- the actor's share balance and the share supply, before and after: the size of every add and remove **in
  shares**, that is, as a fraction of the pool;
- how many notes an operation spends and creates;
- deposits into and withdrawals from the shielded pool: address, asset and amount.

**Not on the ledger in the clear under this rule:** the reserves, hence the price; the token amounts of every
add, remove, buy and sell; the fees earned; state salts and reserve note blindings.

**Limits. No anonymity claim, and no claim that sizes are hidden from everyone:**
- Every holder of the pool key reads the pool from its version on. Whoever can trade holds the key.
- Whoever sees prices can estimate sizes. An application that shows a chart publishes that information.
- A wallet that deposits or withdraws exactly the amount it trades shows that amount. This lifecycle does so:
  its ten deposits are the exact amounts later used. A wallet must fund operations from notes whose amounts
  are not public (a shielded transfer to itself); that flow is not exercised here.
- Bootstrap spends two notes of the founder. If they come straight from public deposits, the first reserves
  are known.
- The shielded pool attaches its own ciphertext to every output. For reserve outputs this lifecycle addresses
  it to a viewing point nobody holds a secret for, so it opens for no one. A client that addressed it to a key
  it knows could read reserve amounts from it; that would be that client's leak, and it holds the pool key anyway.

## 5. Keys and roles

- **Who holds the pool key:** everyone who is to add liquidity or trade. A wallet keeps (pool, version, key),
  32 bytes. Anyone can verify a key it is given against the commitment in the pool account.
- **Dedicated viewing and recovery role:** any party that keeps the key, follows the chain and hands the
  current key or opening to newcomers. Several independent ones can exist. Such a party cannot move funds and
  cannot stop a holder from continuing or leaving.
- **Rotation:** by rule, at every operation, forwards. A later key does not open an earlier checkpoint, so
  someone who joins at version 40 cannot read versions 1 to 39. A holder who was away catches up by hashing.
- **No revocation.** A holder cannot be cut off, and a leaked key exposes the pool from its version on. The
  remedy is a new pool. Letting some authority choose the next key would allow revocation and would also let
  that authority lock every liquidity provider out; this rule has no such authority.
- **Loss.** If every holder loses every version of the key, the pool cannot continue and its liquidity cannot
  be withdrawn. Each liquidity provider keeping its own copy is the protection.
- Not keys of this rule, still open for release: who may upgrade the program (assumed nobody) and the
  production verifying key (ceremony).

## 6. What recovery still depends on

- **The tree's leaf history**, for Merkle paths; the cost of a rebuild grows with all shielded pool traffic.
- **The nullifier tree.** On a local ledger nobody updates it. In production the shielded pool's forester does,
  and a client then needs its current state for the non-inclusion part of a proof.
- **The root window, finalized reads, a pause of the tree by its authority, contention** (a second operation
  against the same state fails and is proven again) -- as stated for V46D1; none of it changes here.

## 7. Alternatives that were not chosen

- **The public opening (V46D1).** No key at all, and no privacy of reserves or sizes. Set aside by the owner.
- **Encrypting to a public key whose secret only a service holds.** A trader would need no secret to write a
  checkpoint, but nobody could continue or withdraw liquidity once the service is gone (V14A finding R01), and
  the relation would need elliptic-curve arithmetic that neither it nor the shielded pool contains today.
- **Rotation by an authority.** See section 5.

## 8. Decisions for the project owner, and points for the independent reviewer

1. **The key is held by participants and cannot be revoked** (this rule), or a service holds it (section 7).
2. **Share amounts stay public.** Hiding them needs private positions, a larger change to the relation.
3. The cipher and the key schedule are new cryptographic code in the relation: about 2,800 of 30,300
   constraints. They need the reviewer's attention before any freeze.
4. Decided 2026-11-30: pool state stays at the pool address. Still as designed: a closed pool is final.
V46D2_RULE
# The relation is the sealed V46C1 source with the stated edits; the result is pinned as well.
py - "$U/circuit/src/lib.rs" "$C/circuit/src/lib.rs" <<'V46D2_DERIVE' | tee "$C/evidence/relation-source.txt"
"""V46D2 relation = the sealed V46C1 relation with exactly the edits below. Nothing else changes."""
import hashlib, sys
from pathlib import Path
src, dst = Path(sys.argv[1]), Path(sys.argv[2])
text = src.read_text()
assert hashlib.sha256(text.encode()).hexdigest() == '0d9e3dfb4e1351db64cfb1c913005cbef8b6809d4e55e02c26fe1f8322614980', 'not the sealed V46C1 circuit source'
EDITS = [
    # 1. Header: a new relation revision with its own identity.
    ('//! V46C1 default-ring revision of the V45 FIX1 LP and swap relation. Test keys only; never deploy.\n'
     '//! Differences from V45 FIX1: notes must be default-ring notes (ring_program_id == 0) instead of\n'
     '//! Custom Ring [76;32] notes, the application id bound in the config is [79;32], and the config\n'
     '//! domain is 46, so no V45 state, proof or note satisfies this relation.\n',
     '//! V46D2 private-checkpoint revision of the V46C1 default-ring LP and swap relation. Test keys only; never deploy.\n'
     '//! Differences from V46C1: the application id bound in the config is [80;32] and the config domain is 47,\n'
     '//! so no V46C state, proof or reserve note satisfies this relation; and every transition publishes the\n'
     '//! opening of its successor state and of its two new reserve notes encrypted under the pool key\n'
     '//! (CHECKPOINT.md). Nine more public fields follow the 25 of V46C1:\n'
     '//!   key        = [commitment of the prior pool key, commitment of the next pool key]\n'
     '//!   checkpoint = 7 ciphertext elements\n'
     '//! Each state hash also contains the commitment of the key that opens that state.\n'),
    # 2. Config domain: separates every V46D state hash from every V46C state hash.
    ('    poseidon(&[f(0x47484f53544c5043),f(46),c[0],c[1],c[2],c[3],c[4],c[5],c[6]]).unwrap()\n',
     '    poseidon(&[f(0x47484f53544c5043),f(47),c[0],c[1],c[2],c[3],c[4],c[5],c[6]]).unwrap()\n'),
    # 2b. A state is (config, reserves, share supply, version, salt, commitment of the key that opens it).
    ('pub fn state_hash(c:[Field;7],x:[Field;4],s:Field,v:Field,salt:Field)->Field {\n'
     '    poseidon(&[f(0x47484f53544c5053),config_hash(c),x[0],x[1],x[2],x[3],s,v,salt]).unwrap()\n',
     'pub fn state_hash(c:[Field;7],x:[Field;4],s:Field,v:Field,salt:Field,key:Field)->Field {\n'
     '    poseidon(&[f(0x47484f53544c5053),config_hash(c),x[0],x[1],x[2],x[3],s,v,salt,key]).unwrap()\n'),
    ('    require_eq(prior,state_hash(config,old,supply[0],request[1],salt[0]));\n'
     '    require_eq(successor,state_hash(config,new,supply[1],request[1]+one,salt[1]));\n',
     '    require_eq(prior,state_hash(config,old,supply[0],request[1],salt[0],key[0]));\n'
     '    require_eq(successor,state_hash(config,new,supply[1],request[1]+one,salt[1],key[1]));\n'),
    # 3. The pool key schedule and the checkpoint cipher. Three new domain tags: "GHOSTLPK", "GHOSTLPN", "GHOSTLPE".
    ('fn lp_round(a:Field,r:Field,x:Field,m:Field,s:Field,add:Field,remove:Field) {\n',
     '// V46D availability. A holder of the pool key can always reopen the pool; nobody else can read the checkpoint.\n'
     '// The key moves forward once per transition, so a later key does not open an earlier checkpoint.\n'
     'pub fn key_commitment(k:Field)->Field { poseidon(&[f(0x47484f53544c504b),k]).unwrap() }\n'
     'pub fn next_pool_key(k:Field)->Field { poseidon(&[f(0x47484f53544c504e),k]).unwrap() }\n'
     'pub fn checkpoint_pad(k:Field,nonce:Field,i:u64)->Field { poseidon(&[f(0x47484f53544c5045),k,nonce,f(i)]).unwrap() }\n'
     '// pool_key = [prior key, next key]. Bootstrap has no prior key: its commitment is 0 and the next key is free.\n'
     '// Afterwards the prior key must open the stored commitment and the next key is its successor.\n'
     '// plaintext = new reserves (4), successor state salt, base reserve blinding, SOL reserve blinding; a closed\n'
     '// pool has no reserve notes and publishes 0 for both blindings. The nonce is the private transaction hash\n'
     '// (anchors[4]): two different transactions never share a pad, and the prover cannot choose it freely.\n'
     'fn seal_checkpoint(new:[Field;4],salt:Field,closed:Field,init:Field,key:[Field;2],checkpoint:[Field;7],nonce:Field,pool_key:[Field;2],outputs:&[Utxo;4]) {\n'
     '    let one=f(1);let z=f(0);\n'
     '    require_eq(init*key[0],z);\n'
     '    require_eq((one-init)*(key[0]-key_commitment(pool_key[0])),z);\n'
     '    require_eq((one-init)*(pool_key[1]-next_pool_key(pool_key[0])),z);\n'
     '    require_eq(key[1],key_commitment(pool_key[1]));\n'
     '    let open=one-closed;\n'
     '    let plain=[new[0],new[1],new[2],new[3],salt,open*outputs[0].blinding,open*outputs[1].blinding];\n'
     '    for i in 0..7 { require_eq(checkpoint[i],plain[i]+checkpoint_pad(pool_key[1],nonce,i as u64)); }\n'
     '}\n'
     'fn lp_round(a:Field,r:Field,x:Field,m:Field,s:Field,add:Field,remove:Field) {\n'),
    # 4. The statement: 35 public fields.
    ('// 25 public fields. config as V10; old/new = [base, net_quote, fee_quote, earned_fees].\n',
     '// 34 public fields: the 25 of V46C1, then key (2) and checkpoint (7).\n'
     '// config as V10; old/new = [base, net_quote, fee_quote, earned_fees].\n'),
    ('    request:Public<[Field;4]>, intent:Public<Field>, anchors:Public<[Field;5]>,\n',
     '    request:Public<[Field;4]>, intent:Public<Field>, anchors:Public<[Field;5]>,\n'
     '    key:Public<[Field;2]>, checkpoint:Public<[Field;7]>,\n'),
    ('    flags:Private<[Field;4]>, closed:Private<Field>, salt:Private<[Field;3]>,\n',
     '    flags:Private<[Field;4]>, closed:Private<Field>, salt:Private<[Field;3]>, pool_key:Private<[Field;2]>,\n'),
    # 5. The transition seals its checkpoint.
    ('    bind_movement(config,owner,old,new,amount,delta,flags,closed,anchors,&inputs,&outputs,private_blinding);\n}\n',
     '    seal_checkpoint(new,salt[1],closed,init,key,checkpoint,anchors[4],pool_key,&outputs);\n'
     '    bind_movement(config,owner,old,new,amount,delta,flags,closed,anchors,&inputs,&outputs,private_blinding);\n}\n'),
    # 6. The application id bound in the config.
    ('    require_eq(config[4],Field::from(u128::from_le_bytes([79u8;16])));require_eq(config[5],Field::from(u128::from_le_bytes([79u8;16])));\n',
     '    require_eq(config[4],Field::from(u128::from_le_bytes([80u8;16])));require_eq(config[5],Field::from(u128::from_le_bytes([80u8;16])));\n'),
]
for old, new in EDITS:
    assert text.count(old) == 1, old[:60]
    text = text.replace(old, new)
dst.write_text(text)
print(hashlib.sha256(text.encode()).hexdigest())
V46D2_DERIVE
grep -Fxq '684a93af919aa9d257d379438fddd555388233417c7a6efd190bee62a7afd2fc' "$C/evidence/relation-source.txt"
cat > "$C/host/tests/private_checkpoint.rs" <<'V46D2_HOST_RUST'
//! V46D2: the V46C1 default-ring LP and swap relation with a PRIVATE CHECKPOINT. Every transition publishes the
//! opening of its successor state and of its two new reserve notes encrypted under the pool key, and the relation
//! proves that ciphertext (CHECKPOINT.md). Proof feasibility only: there is no GHOST program in this gate, nothing
//! signs for the pool and no pool operation is settled. Synthetic keys and assets; never deploy.
//!   relation_and_fixtures: the oracle lifecycle as exact notes, SDK transactions and relation witnesses; every
//!                          checkpoint is reopened from its public statement and the pool key alone.
//!   funded_proofs: real default-ring deposits under Mollusk, then one real SPP proof per pool operation.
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
/// The ten funded deposits, in leaf order: (role 0 founder / 1 trader, asset 0 SOL / 1 base, amount). Each role
/// deposits 20_000_000_000 lamports and 15_000_000_000 base units in total, as in the oracle.
const DEPOSITS:[(usize,usize,u64);10]=[(0,0,7_000_000_011),(0,1,4_000_000_007),(0,0,12_999_999_989),(0,1,10_999_999_993),
    (1,0,1_750_000_003),(1,1,1_000_000_002),(1,0,350_000_003),(1,1,123_456_789),(1,0,17_899_999_994),(1,1,13_876_543_209)];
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
fn refused(x:&LpTransitionInputs)->bool{std::panic::catch_unwind(std::panic::AssertUnwindSafe(||relation(x))).is_err()}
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
    let old_app=limbs(&[76;32]);let c_app=limbs(&[79;32]);let other=limbs(p.actor_address(1).as_array());
    let badkey=NullifierKey::from_secret([1;31]);let mut bad_pool=Parties::new();bad_pool.pool_party=Party{address:ShieldedAddress::for_pda(&p.pool,badkey.pubkey().unwrap(),p.pool_party.address.viewing_pubkey),key:badkey};
    let mut cases:Vec<(&'static str,LpTransitionInputs)>=Vec::new();
    for name in ["custom_ring_input_note","custom_ring_output_note","v45_application_id","v46c_application_id","nonzero_ring_data","inflated_initial_supply","unbacked_initial_reserves","wrong_founder","initial_fee","nonzero_prior_anchor"]{
        let mut bad=boot.app.clone();
        match name{"custom_ring_input_note"=>bad.inputs[0].ring_program_id=ring,"custom_ring_output_note"=>bad.outputs[0].ring_program_id=ring,"v45_application_id"=>{bad.config[4]=old_app[0];bad.config[5]=old_app[1];},"v46c_application_id"=>{bad.config[4]=c_app[0];bad.config[5]=c_app[1];},
            "nonzero_ring_data"=>bad.inputs[0].ring_data_hash=f(1),"inflated_initial_supply"=>{bad.amount=bad.amount+f(1);bad.supply[1]=bad.supply[1]+f(1);bad.position[1]=bad.position[1]+f(1);},
            "unbacked_initial_reserves"=>bad.new[0]=bad.new[0]+f(1),"wrong_founder"=>bad.owner=other,"initial_fee"=>bad.new[2]=f(1),"nonzero_prior_anchor"=>bad.anchors[0]=f(1),_=>unreachable!()}
        rehash(&mut bad);cases.push((name,bad));
    }
    cases.push(("foreign_reserve_key",build(&boot.row,&boot.inputs,&bad_pool,0,boot.seed,boot.next_index).0));
    // An add whose base reserve input has the anchored owner, asset and amount but is a different note.
    let mut other_note=ops[1].app.clone();other_note.inputs[0].blinding=other_note.inputs[0].blinding+f(1);cases.push(("reserve_input_not_the_anchored_note",other_note));
    // A buy that pays out one unit more than the price allows.
    let mut over=ops[3].app.clone();over.delta[0]=over.delta[0]+f(1);over.limits[0]=over.limits[0]+f(1);rehash(&mut over);cases.push(("buy_output_above_price",over));
    // The same transition with both state hashes computed under the V46C config domain, 46. Nothing else differs.
    let c46=|c:[Field;7],x:[Field;4],s:Field,v:Field,salt:Field,key:Field|poseidon(&[f(0x47484f53544c5053),poseidon(&[f(0x47484f53544c5043),f(46),c[0],c[1],c[2],c[3],c[4],c[5],c[6]]).unwrap(),x[0],x[1],x[2],x[3],s,v,salt,key]).unwrap();
    let mut stale=ops[1].app.clone();stale.prior=c46(stale.config,stale.old,stale.supply[0],stale.request[1],stale.salt[0],stale.key[0]);stale.successor=c46(stale.config,stale.new,stale.supply[1],stale.request[1]+f(1),stale.salt[1],stale.key[1]);
    stale.intent=intent_hash(stale.prior,stale.successor,stale.owner,stale.position,stale.request,stale.amount,stale.limits,stale.delta,stale.salt[2]);cases.push(("v46c_config_domain",stale));
    // ---- the pool key and the checkpoint. `add` is the base case; everything except the named defect is consistent.
    let add=&ops[1].app;let kn=add.pool_key[1];
    let other_key=add.pool_key[0]+f(1);
    let mut bad=add.clone();bad.pool_key=[other_key,next_pool_key(other_key)];bad.key[1]=key_commitment(bad.pool_key[1]);rehash(&mut bad);cases.push(("prior_pool_key_not_the_committed_one",bad));
    let mut bad=add.clone();bad.pool_key[1]=kn+f(1);bad.key[1]=key_commitment(bad.pool_key[1]);rehash(&mut bad);cases.push(("next_pool_key_not_the_successor",bad));
    let mut bad=add.clone();bad.pool_key[1]=bad.pool_key[0];bad.key[1]=bad.key[0];rehash(&mut bad);cases.push(("pool_key_not_moved_forward",bad));
    let mut bad=add.clone();bad.key[1]=bad.key[1]+f(1);rehash(&mut bad);cases.push(("next_key_commitment_wrong",bad));
    let mut bad=boot.app.clone();bad.pool_key[0]=f(5);bad.key[0]=key_commitment(f(5));rehash(&mut bad);cases.push(("bootstrap_with_a_prior_pool_key",bad));
    for (i,name) in ["checkpoint_base_reserve_altered","checkpoint_net_quote_altered","checkpoint_fee_quote_altered","checkpoint_earned_fees_altered","checkpoint_state_salt_altered","checkpoint_base_blinding_altered","checkpoint_sol_blinding_altered"].into_iter().enumerate(){let mut bad=add.clone();bad.checkpoint[i]=bad.checkpoint[i]+f(1);cases.push((name,bad));}
    // Correctly encrypted, but with the pad of some other transaction.
    let mut bad=add.clone();let m=plain(&bad);for i in 0..7{bad.checkpoint[i]=m[i]+checkpoint_pad(kn,bad.anchors[4]+f(1),i as u64);}cases.push(("checkpoint_sealed_for_another_transaction",bad));
    let mut bad=add.clone();let kp=bad.pool_key[0];let m=plain(&bad);encrypt(&mut bad,kp,m);cases.push(("checkpoint_under_the_prior_key",bad));
    let mut bad=add.clone();let m=[bad.old[0],bad.old[1],bad.old[2],bad.old[3],bad.salt[0],bad.inputs[0].blinding,bad.inputs[1].blinding];encrypt(&mut bad,kn,m);cases.push(("checkpoint_of_the_prior_state",bad));
    let mut bad=add.clone();let mut m=plain(&bad);m.swap(5,6);encrypt(&mut bad,kn,m);cases.push(("checkpoint_blindings_swapped",bad));
    // After a buy the SOL note holds net quote plus fee quote. A checkpoint that reports the same total with the fee
    // folded into the net quote describes a different state.
    let mut bad=ops[3].app.clone();let k=bad.pool_key[1];let mut m=plain(&bad);m[1]=m[1]+m[2];m[2]=f(0);encrypt(&mut bad,k,m);cases.push(("checkpoint_fee_folded_into_net_quote",bad));
    // A closed pool has no reserve notes; its checkpoint must not carry the blinding of a placeholder.
    let mut bad=ops[6].app.clone();let k=bad.pool_key[1];let mut m=plain(&bad);m[5]=bad.outputs[0].blinding;assert!(m[5]!=f(0));encrypt(&mut bad,k,m);cases.push(("closed_pool_checkpoint_keeps_a_blinding",bad));
    cases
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
fn econ(out:&Path,ops:&[Op]){
    let mut text=String::new();for o in ops{let r=&o.row;let vals=r.old.into_iter().chain(r.new).chain(r.position).chain(r.supply).chain([r.amount]).chain(r.delta).chain(r.aux).chain(r.request);text.push_str(o.name);for v in vals{text.push_str(&format!(" {v}"));}text.push('\n');}
    fs::write(out.join("economics.txt"),text).unwrap();
}

#[test]
fn relation_and_fixtures(){
    // libtest prints its "test <name> ... " prefix without a newline; keep every marker on its own line.
    println!("V46D2 phase relation_and_fixtures");
    let out=PathBuf::from(std::env::var("GHOST_V46D2_OUT").unwrap()).join("fixtures");fs::create_dir(&out).unwrap();
    let p=Parties::new();let (funded,ops)=plan(&p);
    let mut manifest=String::new();
    for o in &ops{
        relation(&o.app);write_fixture(&out,o.name,&o.app);
        let (n_in,n_out)=shape_of(&o.row);let shape=canonical_shape(n_in,n_out).unwrap();
        let join=|v:Vec<String>|v.join(",");
        manifest.push_str(&format!("{} op={} actor={} version={} inputs={} outputs={} shape={}x{} first_leaf={} private_tx_hash={} nullifiers={} utxo_hashes={}\n",o.name,o.row.request[0],o.who,o.row.request[1],n_in,n_out,shape.n_inputs(),shape.n_outputs(),o.next_index,hex(&to_bytes(&o.app.anchors[4])),
            join(o.inputs.iter().map(|n|hex(&n.nullifier)).collect()),join(o.opened.iter().map(|n|hex(&n.utxo_hash)).collect())));
        println!("GHOST V46D2 RELATION ACCEPTED {} version={} supply={} shape={}x{}",o.name,o.row.request[1]+1,o.row.supply[1],shape.n_inputs(),shape.n_outputs());
    }
    fs::write(out.join("operations.txt"),manifest).unwrap();econ(&out,&ops);
    let mut leaves=Vec::new();for n in &funded{leaves.extend_from_slice(&n.utxo_hash);}fs::write(out.join("funded-leaves.bin"),leaves).unwrap();
    fs::write(out.join("roles.bin"),[p.pool.to_bytes(),p.actor_address(0).to_bytes(),p.actor_address(1).to_bytes(),APP].concat()).unwrap();
    let cases=negatives(&p,&ops);
    let hook=std::panic::take_hook();std::panic::set_hook(Box::new(|_|{}));
    let results:Vec<bool>=cases.iter().map(|(_,x)|refused(x)).collect();std::panic::set_hook(hook);
    let mut names=String::new();
    for ((name,x),ok) in cases.iter().zip(results){assert!(ok,"the relation accepted {name}");write_fixture(&out,name,x);names.push_str(name);names.push('\n');println!("GHOST V46D2 RELATION REFUSED {name}");}
    fs::write(out.join("negatives.txt"),names).unwrap();
    // Recovery. For each transition: the statement and the key of its successor state give back the reserves, the
    // state salt and both reserve notes, and those notes are exactly what the next transition spends. The key is
    // reached by moving the first key forward. A key that is one step behind, one step ahead or simply wrong opens
    // nothing, and elements decrypted with a wrong key never pass the commitment checks.
    let mut keys=String::new();let mut k=pool_key(1);
    for (i,o) in ops.iter().enumerate(){
        let public=statement(&o.app);if i>0{k=next_pool_key(k);}
        assert_eq!(k,pool_key(i as u64+1));keys.push_str(&format!("{} {}\n",i+1,hex(&to_bytes(&k))));
        let (x,salt,notes)=reopen(&public,k,&p,o.next_index).unwrap_or_else(||panic!("{}: the checkpoint does not reopen",o.name));
        assert_eq!([x[0],x[1],x[2],x[3],o.row.supply[1]],ORACLE[i],"{}: reopened reserves",o.name);assert_eq!(salt,o.app.salt[1]);
        if let Some(next)=ops.get(i+1){
            assert_eq!(notes.len(),2);assert_eq!(salt,next.app.salt[0]);
            for j in 0..2{assert_eq!(notes[j].nullifier,next.inputs[j].nullifier,"{}: reopened reserve note {j} is what {} spends",o.name,next.name);assert_eq!(notes[j].utxo_hash,next.inputs[j].utxo_hash);assert_eq!(notes[j].leaf_index,next.inputs[j].leaf_index);}
            assert_eq!(key_commitment(k),next.app.key[0],"{}: the next transition proves knowledge of this key",o.name);
        }else{assert!(notes.is_empty());}
        for (label,wrong) in [("previous",if i==0{f(0)}else{pool_key(i as u64)}),("next",next_pool_key(k)),("other",k+f(1))]{
            assert!(reopen(&public,wrong,&p,o.next_index).is_none(),"{}: the {label} key reopened the checkpoint",o.name);
            assert!(opens(&public,decrypt(&public,wrong),&p,o.next_index).is_none(),"{}: elements decrypted with the {label} key passed the commitment checks",o.name);
        }
        println!("GHOST V46D2 CHECKPOINT REOPENED {} version={} reserve_notes={} next_spends_them={} wrong_keys_refused=3",o.name,i+1,notes.len(),i+1<ops.len());
    }
    fs::write(out.join("pool-keys.txt"),keys).unwrap();
    println!("GHOST V46D2 RELATION AND FIXTURES EXPORTED operations={} refused={} oracle=MATCHED funded_notes={} checkpoints_reopened={}",ops.len(),cases.len(),funded.len(),ops.len());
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
    println!("V46D2 phase funded_proofs");
    let c=PathBuf::from(std::env::var("GHOST_V46D2_OUT").unwrap());let out=c.join("fixtures");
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
        println!("GHOST V46D2 FUNDED ROOT MATCHED leaf={i} role={role} asset={asset} history={history}");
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
        println!("GHOST V46D2 SPP PROOF EXPORTED {} rail=ConfidentialSigner shape={}x{} owner_signers={} history={history} bytes={}",o.name,shape.n_inputs(),shape.n_outputs(),signers.len(),bytes.len());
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
    println!("GHOST V46D2 SCRATCH BOOTSTRAP VERIFIED BY SPP leaves=12 history=11 custody_unchanged=true");
    println!("GHOST V46D2 SHIELDED POOL PROOFS EXPORTED operations={} deposits=10 funded_history={h}",ops.len());
}
V46D2_HOST_RUST
cat > "$C/check.py" <<'V46D2_CHECK_PY'
"""V46D2 separate reconciliation of the exported fixtures. Shares no code with the Rust test or the circuit.

Recomputes the lifecycle economics from the oracle's requests with its own integer arithmetic, decodes every
public statement, and checks the chain, the application-proof files and the SPP proof files. With its own
Poseidon it recomputes the pool key schedule, decrypts every checkpoint, and accepts it only if it opens the
proven state hash and both reserve notes. It then searches everything an operation would publish for the values
the checkpoint is meant to hide.
"""
import hashlib, json, re, sys
from pathlib import Path

c = Path(sys.argv[1]); e = c / 'evidence'; fx = c / 'fixtures'
sha = lambda b: hashlib.sha256(b).digest()
NAMES = ['bootstrap', 'add', 'remove', 'buy', 'sell', 'founder_exit', 'trader_exit']
APP = bytes([80]) * 32; BASE = bytes([66]) * 32; POOL_SEED = b'ghost-v46d-private-pool'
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

# ----- the pool address, derived here -----
SYSTEM = bytes(32)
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
def decrypt(k, nonce, ciphertext): return [(x - pad(k, nonce, i)) % R for i, x in enumerate(ciphertext)]
def opens(w, m, supply, version, pool_address):
    """True if the decrypted elements reproduce the successor state hash and, for an open pool, both reserve anchors."""
    if any(x >= 2**64 for x in m[:4]) or m[1] + m[2] >= 2**64: return False
    if state_hash([num(x) for x in w[0:7]], m[:4], supply, version, m[4], num(w[26])) != num(w[8]): return False
    if supply == 0: return m[5] == m[6] == 0 and m[:3] == [0, 0, 0] and w[22] == w[23] == bytes(32)
    return reserve_note(pool_address, BASE, m[0], m[5])[0] == num(w[22]) and reserve_note(pool_address, bytes(32), m[1] + m[2], m[6])[0] == num(w[23])

# ----- public statements: 34 little-endian fields each -----
roles = (fx / 'roles.bin').read_bytes(); assert len(roles) == 128 and roles[96:] == APP, 'roles.bin: pool, two actors, application id'
pool_address, actors = roles[:32], [roles[32:64], roles[64:96]]; assert len({pool_address, *actors}) == 3, 'roles.bin: three different addresses'
assert pool_address == pda([POOL_SEED, BASE, bytes(1)], APP), 'the pool address is not the program address of the V46D seeds'
def fields(name):
    raw = (fx / f'{name}.public.le').read_bytes(); assert len(raw) == 1088, f'{name}: a statement is 34 fields'
    return [raw[i:i + 32] for i in range(0, 1088, 32)]
num = lambda b: int.from_bytes(b, 'little')
def limbs(key): return [key[:16] + bytes(16), key[16:] + bytes(16)]
ops = (fx / 'operations.txt').read_text().splitlines(); assert len(ops) == 7 and [o.split(' ')[0] for o in ops] == NAMES, 'operations.txt: the seven operations in order'
lines = [dict(x.split('=') for x in o.split(' ')[1:]) for o in ops]
# The key file is a test secret of this candidate. Only its first line is taken on trust; the rest is recomputed.
keyfile = [l.split(' ') for l in (fx / 'pool-keys.txt').read_text().splitlines()]; assert [int(v) for v, _ in keyfile] == list(range(1, 8)), 'pool key file: versions 1 to 7'
keys = [int(keyfile[0][1], 16)]
for _ in range(6): keys.append(next_pool_key(keys[-1]))
assert [int(h, 16) for _, h in keyfile] == keys and len(set(keys)) == 7 and all(0 < k < R for k in keys), 'pool key schedule'
state = []; previous = None; secrets = []; published = []; nonces = set()
for i, name in enumerate(NAMES):
    w = fields(name); r = rows[name]; want = expected[i]
    assert all(num(x) < R for x in w), f'{name}: a public field is not a field element'
    assert w[0:2] == limbs(pool_address) and w[2:4] == limbs(BASE) and w[4:6] == limbs(APP) and num(w[6]) == 300, f'{name}: config'
    assert w[9:11] == limbs(actors[want['who']]), f'{name}: actor'
    assert [num(x) for x in w[11:13]] == r['position'] and [num(x) for x in w[13:15]] == r['supply'] and [num(x) for x in w[15:19]] == r['request'], name
    if previous is None: assert w[20] == w[21] == bytes(32)
    else: assert w[7] == previous[8] and w[20:22] == previous[22:24] and num(w[13]) == num(previous[14]), f'{name}: not chained to the previous state'
    assert (w[22] == w[23] == bytes(32)) == (r['supply'][1] == 0), f'{name}: reserve anchors'
    assert len({w[7], w[8], w[19], w[24]}) == 4 and all(any(x) for x in (w[7], w[8], w[19], w[24])), name
    # --- the pool key: bootstrap names no prior key; afterwards the prior commitment is the one stored before
    k = keys[i]; assert num(w[26]) == key_commitment(k), f'{name}: commitment of the next pool key'
    assert num(w[25]) == (0 if i == 0 else key_commitment(keys[i - 1])), f'{name}: commitment of the prior pool key'
    if previous is not None: assert w[25] == previous[26], f'{name}: the key commitments are not chained'
    # --- the checkpoint: decrypted here, accepted only if it opens what the statement proves
    # the nonce is the private transaction hash of the same statement
    nonce = num(w[24]); ciphertext = [num(x) for x in w[27:34]]; assert nonce not in nonces and nonce > 2**200; nonces.add(nonce)
    assert len(set(ciphertext)) == 7 and all(x > 2**200 for x in ciphertext), f'{name}: ciphertext elements'
    m = decrypt(k, nonce, ciphertext); supply = r['supply'][1]
    assert m[:4] == want['new'], f'{name}: the checkpoint does not hold the reserves the oracle reaches'
    assert opens(w, m, supply, i + 1, pool_address), f'{name}: the decrypted checkpoint does not open the state hash and reserve anchors'
    assert (m[5] == 0 and m[6] == 0) == (supply == 0) and (supply == 0 or m[5] != m[6]) and m[4] > 2**200, f'{name}: salt and blindings'
    for label, other in (('previous', keys[i - 1] if i else 0), ('next', next_pool_key(k)), ('other', (k + 1) % R)):
        assert key_commitment(other) != num(w[26]) and not opens(w, decrypt(other, nonce, ciphertext), supply, i + 1, pool_address), f'{name}: the {label} key opens the checkpoint'
    if state: assert state[-1]['salt'] != m[4] and state[-1]['m'][5:] != m[5:]
    # the application proof: 256 proof bytes, then exactly this statement
    ins = (fx / f'{name}.instruction.bin').read_bytes(); assert len(ins) == 1344 and ins[256:] == b''.join(w) and any(ins[:256]), f'{name}: instruction data'
    # the SPP proof: commits to the same private transaction hash and reserve outputs (big-endian on the SPP wire)
    spp = (fx / f'{name}.spp.bin').read_bytes(); line = lines[i]; assert ops[i].split(' ')[0] == name
    assert bytes.fromhex(line['private_tx_hash']) == w[24][::-1] and spp.count(w[24][::-1]) == 1, f'{name}: private transaction hash'
    nulls = [bytes.fromhex(x) for x in line['nullifiers'].split(',')]; outs = [bytes.fromhex(x) for x in line['utxo_hashes'].split(',')]
    assert len(nulls) == int(line['inputs']) and len(outs) == int(line['outputs']) and all(spp.count(x) == 1 for x in nulls + outs), f'{name}: nullifiers and outputs on the SPP wire'
    if supply: assert outs[0] == w[22][::-1] and outs[1] == w[23][::-1], f'{name}: reserve outputs'
    if previous is not None:
        assert nulls[0] != nulls[1] and len(set(nulls)) == len(nulls)
        # the two notes recovered from the previous checkpoint are the ones this operation spends
        p = state[-1]; notes = [reserve_note(pool_address, BASE, p['m'][0], p['m'][5]), reserve_note(pool_address, bytes(32), p['m'][1] + p['m'][2], p['m'][6])]
        assert [n[1].to_bytes(32, 'big') for n in notes] == nulls[:2], f'{name}: does not spend the reserve notes recovered from the previous checkpoint'
        assert [n[0].to_bytes(32, 'little') for n in notes] == w[20:22]
    assert (int(line['op']), int(line['actor']), int(line['version'])) == (want['op'], want['who'], i)
    state.append({'name': name, 'shape': line['shape'], 'spp_bytes': len(spp), 'private_tx_hash': line['private_tx_hash'], 'salt': m[4], 'm': m}); previous = w
    # what this operation must not publish, and everything it would publish
    secrets += [(f'{name}: reserve {j}', v, 8) for j, v in enumerate(want['new']) if v] + [(f'{name}: movement {j}', v, 8) for j, v in enumerate(want['delta']) if v]
    if want['op'] in (2, 3): secrets.append((f'{name}: traded amount', want['amount'], 8))
    secrets += [(f'{name}: state salt', m[4], 32), (f'{name}: pool key', k, 32)] + [(f'{name}: reserve blinding {j}', m[5 + j], 32) for j in range(2) if m[5 + j]]
    published += [(f'{name} statement', b''.join(w)), (f'{name} application proof', ins), (f'{name} shielded pool data', spp)]
assert len({s['private_tx_hash'] for s in state}) == 7, 'private transaction hashes repeat'
assert [s['shape'] for s in state] == ['2x2', '4x2', '2x4', '3x4', '3x4', '2x4', '2x2'], 'proof shapes of the seven operations'
vks = {sha((c / f'export/{n}/verifying_key.solana.bin').read_bytes()) for n in NAMES}; assert len(vks) == 1, 'the seven exports do not carry one verifying key'

# ----- nothing an operation publishes contains a hidden value in the clear -----
# Public by design and therefore not searched for: the actor, the operation, its slot window, the share balance and
# the share supply. Each hidden number is searched as 8 bytes, each field element as 32 bytes, in both byte orders.
public_numbers = {v for r in rows.values() for v in r['position'] + r['supply']}
searched = 0
for label, value, width in secrets:
    if width == 8 and (value in public_numbers or value < 2**16): continue
    for pattern in {value.to_bytes(width, 'little'), value.to_bytes(width, 'big')}:
        for where, data in published: assert pattern not in data, f'{label} appears in the clear in the {where}'
    searched += 1
assert searched >= 60, f'only {searched} hidden values were searched for'

# ----- refused witnesses -----
negatives = (fx / 'negatives.txt').read_text().split(); assert len(negatives) == len(set(negatives)) == 32, 'refused witnesses: 32 different names'
for n in negatives:
    text = (e / f'negative/{n}.txt').read_text(); assert 'witness does not satisfy the circuit' in text, n
    assert not list((c / 'refused' / n).glob('*')), f'{n}: the prover wrote output for a refused witness'
    assert not (fx / f'{n}.instruction.bin').exists() and not (fx / f'{n}.spp.bin').exists(), f'{n}: a proof file exists for a refused witness'
CHECKPOINT_REFUSALS = ['prior_pool_key_not_the_committed_one', 'next_pool_key_not_the_successor', 'pool_key_not_moved_forward', 'next_key_commitment_wrong', 'bootstrap_with_a_prior_pool_key',
    'checkpoint_base_reserve_altered', 'checkpoint_net_quote_altered', 'checkpoint_fee_quote_altered', 'checkpoint_earned_fees_altered', 'checkpoint_state_salt_altered',
    'checkpoint_base_blinding_altered', 'checkpoint_sol_blinding_altered', 'checkpoint_sealed_for_another_transaction', 'checkpoint_under_the_prior_key',
    'checkpoint_of_the_prior_state', 'checkpoint_blindings_swapped', 'checkpoint_fee_folded_into_net_quote', 'closed_pool_checkpoint_keeps_a_blinding']
assert len(CHECKPOINT_REFUSALS) == 18 and negatives[-18:] == CHECKPOINT_REFUSALS and {'v46c_application_id', 'v46c_config_domain', 'v45_application_id', 'custom_ring_input_note'} <= set(negatives), 'refused witnesses: the key and checkpoint cases, in order'

# ----- the two Rust phases -----
relation = (e / 'relation.txt').read_text(); funded = (e / 'funded.txt').read_text()
for text in (relation, funded): assert 'test result: ok. 1 passed; 0 failed' in text, 'a Rust phase did not pass'
assert re.findall(r'^GHOST V46D2 RELATION ACCEPTED (\w+) ', relation, re.M) == NAMES and re.findall(r'^GHOST V46D2 RELATION REFUSED (\w+)$', relation, re.M) == negatives, 'phase 1: accepted and refused witnesses'
assert re.findall(r'^GHOST V46D2 CHECKPOINT REOPENED (\w+) version=(\d) reserve_notes=(\d) next_spends_them=(\w+) wrong_keys_refused=3$', relation, re.M) == [(n, str(i + 1), '2' if i < 6 else '0', 'true' if i < 6 else 'false') for i, n in enumerate(NAMES)], 'phase 1: every checkpoint reopened, three wrong keys refused each'
assert 'GHOST V46D2 RELATION AND FIXTURES EXPORTED operations=7 refused=32 oracle=MATCHED funded_notes=10 checkpoints_reopened=7' in relation, 'phase 1: final line'
assert re.findall(r'^GHOST V46D2 FUNDED ROOT MATCHED leaf=(\d+) role=\d asset=\d history=(\d+)$', funded, re.M) == [(str(i), str(i + 1)) for i in range(10)], 'phase 2: ten funded roots'
proved = re.findall(r'^GHOST V46D2 SPP PROOF EXPORTED (\w+) rail=ConfidentialSigner shape=(\dx\d) owner_signers=(\d) history=(\d+) bytes=(\d+)$', funded, re.M)
assert [(p[0], p[1], int(p[3]), int(p[4])) for p in proved] == [(s['name'], s['shape'], 10 + i, s['spp_bytes']) for i, s in enumerate(state)], 'phase 2: the seven shielded pool proofs'
assert [int(p[2]) for p in proved] == [1, 2, 1, 2, 2, 1, 1], 'owner signers: founder alone at bootstrap, the pool address afterwards, plus the actor when it spends'
assert 'GHOST V46D2 SCRATCH BOOTSTRAP VERIFIED BY SPP leaves=12 history=11 custody_unchanged=true' in funded, 'phase 2: scratch bootstrap'
# Recorded, not asserted: the size the circuit tool reported for the relation (V46C1's was 27,474 constraints).
size = re.search(r'\b(\d+) constraints\b', (e / 'build-circuit.txt').read_text())
(e / 'gate-status.json').write_text(json.dumps({
    'release': 'BLOCKED', 'suite_revision': 'V46D2',
    'scope': 'proof feasibility for the private-checkpoint revision of the V46C1 relation; synthetic keys, seeded test key; no GHOST program',
    'private_checkpoint_relation': 'PASSED_LOCAL_SEEDED_KEY', 'public_fields': 34, 'relation_constraints_reported_by_the_circuit_tool': int(size.group(1)) if size else None, 'application_proofs': 7, 'refused_witnesses': len(negatives),
    'refused_for_the_checkpoint': len(CHECKPOINT_REFUSALS), 'checkpoints_decrypted_here': 7, 'wrong_keys_refused_per_checkpoint': 3,
    'hidden_values_searched_in_published_bytes': searched, 'hidden_values_found_in_the_clear': 0,
    'default_ring_spp_proofs': 'PROVEN_LOCAL_NOT_SETTLED', 'spp_proofs': 7, 'spp_proof_shapes': {s['name']: s['shape'] for s in state},
    'spp_instruction_bytes': {s['name']: s['spp_bytes'] for s in state}, 'application_instruction_bytes': 1344,
    'oracle_canonical_lifecycle': 'MATCHED', 'funded_deposits': 10, 'scratch_bootstrap_transfer': 'VERIFIED_BY_SPP_ELF_NOT_KEPT',
    'verifying_key_sha256': vks.pop().hex(), 'pool_operations_settled': 0, 'program_authorization': 'NOT_IMPLEMENTED',
    'public_reserve_checkpoint_of_v46d1': 'SUPERSEDED', 'key_holder_recovery_on_a_ledger': 'NOT_EXECUTED',
    'reserve_spend_executed': False, 'signed_ledger': 'NOT_EXECUTED', 'independent_audit': 'NOT_PERFORMED'}, indent=2) + '\n')
print('GHOST V46D2 FIXTURE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY')
V46D2_CHECK_PY
(cd "$C" && sha256sum CHECKPOINT.md check.py circuit/Cargo.toml circuit/Cargo.lock circuit/rust-toolchain.toml circuit/src/lib.rs host/Cargo.toml host/Cargo.lock host/tests/private_checkpoint.rs > evidence/sources.sha256)
for pin in '684a93af919aa9d257d379438fddd555388233417c7a6efd190bee62a7afd2fc  circuit/src/lib.rs' 'e812cb3bfafa8fa500c514147dc287bb8ee41bfb1fef9c46e27f990e7816868c  host/tests/private_checkpoint.rs' '7217a1c72dbf972ca9c69d1f81fb40da0ded7f8a8b7df479d0f19a1e2200c73c  check.py' '828580368caa866bb7efb3496156eb659cdc20a20791b27a08c816572c7ab05b  CHECKPOINT.md'; do
  grep -Fxq "$pin" "$C/evidence/sources.sha256" || { echo "A source written by this script is not the one it pins (${pin##* }); the script file is damaged." >&2; exit 1; }
done
RUSTUP_DIR=$(realpath "${RUSTUP_HOME:-$HOME/.rustup}")
# Same build environment as V46C1. Host tests are offline; only the circuit's wasm build may fetch the crates its
# pinned lock names (the lock is the one V46C1 sealed), and the lock is checked again afterwards.
local_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb CARGO_NET_OFFLINE=true ZOLANA_PROVER_URL=http://127.0.0.1:3001 NO_PROXY=127.0.0.1,localhost "$@"; }
online_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb NO_PROXY=127.0.0.1,localhost "$@"; }
local_run rustc --version | grep -E '^rustc 1\.98\.1([[:space:]]|$)'
xark(){ (cd "$C/circuit" && local_run "$XARK" "$@" </dev/null); }
K="$C/circuit/target/xark/ghost-amm-note-binding"
# Phase 1: compile the relation.
(cd "$C/circuit" && online_run "$XARK" build </dev/null) 2>&1 | tee "$C/evidence/build-circuit.txt"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null)
[[ -s "$K/circuit.xbc" ]]; (cd "$C" && sha256sum circuit/target/xark/ghost-amm-note-binding/circuit.xbc > evidence/circuit.sha256)
phase(){ (cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" GHOST_V46D2_OUT="$C" cargo test --release --locked --offline --test private_checkpoint "$1" -- --exact --nocapture --test-threads=1 </dev/null) 2>&1 | tee "$C/evidence/$2.txt"; }
# Phase 2: the oracle lifecycle as exact notes, SDK transactions and relation witnesses, each checkpoint reopened
# from its public statement and the pool key; no prover and no SPP yet.
phase relation_and_fixtures relation
grep -Eq '^GHOST V46D2 RELATION AND FIXTURES EXPORTED operations=7 refused=32 oracle=MATCHED funded_notes=10 checkpoints_reopened=7$' "$C/evidence/relation.txt"
# Phase 3: a deliberately unsafe deterministic test key, then one application proof per operation.
xark setup --deterministic-rng 4701 --domain radix2 2>&1 | tee "$C/evidence/setup.txt"
[[ -s "$K/pk.bin" && -s "$K/vk.bin" ]]; (cd "$C" && sha256sum circuit/target/xark/ghost-amm-note-binding/vk.bin > evidence/verifying-key.sha256)
if cmp -s "$K/vk.bin" "$U/circuit/target/xark/ghost-amm-note-binding/vk.bin"; then echo 'The setup produced the V46C1 verifying key, not one for this relation.' >&2; exit 1; fi
for op in bootstrap add remove buy sell founder_exit trader_exit; do
  xark prove --inputs "$C/fixtures/$op.json" --out "$C/proofs/$op" 2>&1 | tee "$C/evidence/prove-$op.txt"
  xark verify --proof "$C/proofs/$op/proof.bin" --public-inputs "$C/proofs/$op/public_inputs.bin" 2>&1 | tee "$C/evidence/verify-$op.txt"
  xark export --proof "$C/proofs/$op/proof.bin" --public-inputs "$C/proofs/$op/public_inputs.bin" --out "$C/export/$op" --crate-name ghost-state-verifier > "$C/evidence/export-$op.txt" 2>&1
  cmp "$C/export/$op/public_inputs.solana.bin" "$C/fixtures/$op.public.le"
  [[ $(wc -c < "$C/export/$op/instruction_data.bin") == 1344 ]]; cp "$C/export/$op/instruction_data.bin" "$C/fixtures/$op.instruction.bin"
  grep -Fq 'pub const NUM_PUBLIC_INPUTS: usize = 34;' "$C/export/$op/src/lib.rs"; grep -Fq 'pub const SETUP: &str = "seeded";' "$C/export/$op/src/lib.rs"
  cmp "$C/export/$op/verifying_key.solana.bin" "$C/export/bootstrap/verifying_key.solana.bin"
  printf 'GHOST V46D2 APPLICATION PROOF VERIFIED %s bytes=1344\n' "$op"
done
(cd "$C" && sha256sum -c evidence/circuit.sha256 >/dev/null && sha256sum -c evidence/verifying-key.sha256 >/dev/null)
# The prover itself must refuse every witness the relation refused natively, and write nothing for it.
while read -r bad; do
  [[ "$bad" =~ ^[a-z0-9_]+$ ]]
  if xark prove --inputs "$C/fixtures/$bad.json" --out "$C/refused/$bad" > "$C/evidence/negative/$bad.txt" 2>&1; then echo "the prover accepted the refused witness $bad" >&2; exit 1; fi
  grep -Fq 'witness does not satisfy the circuit' "$C/evidence/negative/$bad.txt" || { echo "$bad was not refused as an unsatisfied witness; see evidence/negative/$bad.txt" >&2; tail -n 5 "$C/evidence/negative/$bad.txt" >&2; exit 1; }
  [[ -z $(find "$C/refused/$bad" -type f 2>/dev/null) ]]
  printf 'GHOST V46D2 PROVER REFUSED %s\n' "$bad"
done < "$C/fixtures/negatives.txt"
[[ $(wc -l < "$C/fixtures/negatives.txt") == 32 ]]
# Phase 4: ten real default-ring deposits under Mollusk with the pinned SPP ELF, then one real SPP proof per operation
# from the local prover, with the new pool address as an owner. One bootstrap transfer is executed on a scratch copy.
phase funded_proofs funded
grep -Eq '^GHOST V46D2 SHIELDED POOL PROOFS EXPORTED operations=7 deposits=10 funded_history=10$' "$C/evidence/funded.txt"
# Phase 5: separate reconciliation with its own Poseidon and its own decryption, then reseal the baselines.
py -u "$C/check.py" "$C" | tee "$C/evidence/postcheck.txt"
grep -Fxq 'GHOST V46D2 FIXTURE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' "$C/evidence/postcheck.txt"
verify
cmp "$C/spp.so" "$P/spp.so"; cmp "$C/token.so" "$P/token.so"; cmp "$C/tools/xark" "$U/tools/xark"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null && sha256sum -c evidence/circuit.sha256 >/dev/null && sha256sum -c evidence/verifying-key.sha256 >/dev/null)
(cd "$C" && { sha256sum DO_NOT_DEPLOY.txt CHECKPOINT.md spp.so token.so check.py tools/xark host/{Cargo.toml,Cargo.lock,tests/private_checkpoint.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} circuit/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin}; find fixtures proofs export evidence -type f ! -name v46d2-results.sha256 -print0 | sort -z | xargs -0 sha256sum; } > evidence/v46d2-results.sha256 && sha256sum -c evidence/v46d2-results.sha256 >/dev/null)
printf '\nGHOST V46D2 PRIVATE CHECKPOINT PROOF FEASIBILITY PASSED -- SEEDED TEST KEY, NOTHING SETTLED.\nCandidate: %s\nEvidence: %s/evidence/v46d2-results.sha256\nRead %s/CHECKPOINT.md: section 4 says what stays public, section 5 who holds the key, section 8 what is yours to decide.\nThe program for this rule, the signed ledger, the recovery rehearsal and production remain OPEN. Never deploy.\n' "$C" "$C" "$C"
