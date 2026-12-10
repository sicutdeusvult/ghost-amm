#!/usr/bin/env bash
# V46D3: revision 3 of the GHOST AMM program, under Mollusk with the pinned shielded pool ELF.
# It serves the private-checkpoint relation V46D2 sealed (CHECKPOINT.md): the application proof of every operation
# proves an encryption of its successor state and reserve notes under the pool key; the program checks the prior key
# commitment against the one it stored and stores the next commitment, the nonce and the ciphertext as proven.
# It publishes no reserve, amount, salt or blinding, in accounts or in logs. After every operation the pool is
# reopened from the pool account and the pool key of that version.
# No prover, validator, real keys/funds, public RPC or deployment. Mollusk does not check signatures or roll back.
set -euo pipefail
umask 077
unset PYTHONOPTIMIZE PYTHONPATH PYTHONHOME
export LC_ALL=C
[[ $# == 2 ]] || { echo 'Usage: script <workspace> <passed V46D2>' >&2; exit 2; }
W=$(realpath -e "$1"); E=$(realpath -e "$2")
[[ "$W" == "$(realpath "$HOME")"/ghost-amm-atomic-cpi.* && "$(dirname "$E")" == "$W" && "$(basename "$E")" == private-checkpoint-v46d2.* ]] || { echo 'Arguments must be the atomic-CPI workspace and the passed V46D2 candidate inside it.' >&2; exit 2; }
for t in python3 cargo cargo-build-sbf rustup sha256sum realpath cmp; do command -v "$t" >/dev/null || { echo "Missing required tool: $t" >&2; exit 1; }; done
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]]
[[ -s "$E/evidence/prior-paths.txt" ]] || { echo 'The V46D2 candidate has no evidence/prior-paths.txt.' >&2; exit 1; }
{ read -r P; read -r B; read -r S; read -r T; read -r U; read -r R; read -r G; read -r D; } < "$E/evidence/prior-paths.txt"
P=$(realpath -e "$P"); B=$(realpath -e "$B"); S=$(realpath -e "$S"); T=$(realpath -e "$T"); U=$(realpath -e "$U"); R=$(realpath -e "$R"); G=$(realpath -e "$G"); D=$(realpath -e "$D")
[[ "$(dirname "$P")" == "$W" && "$(basename "$P")" == master-regression-v45-fix1.* && "$(dirname "$B")" == "$W" && "$(basename "$B")" == native-reserve-v46b1.* && "$(dirname "$S")" == "$W" && "$(basename "$S")" == native-reserve-v46b2.* && "$(dirname "$T")" == "$W" && "$(basename "$T")" == signed-settlement-v46b3-fix1.* && "$(dirname "$U")" == "$W" && "$(basename "$U")" == default-ring-proofs-v46c1.* && "$(dirname "$R")" == "$W" && "$(basename "$R")" == default-ring-program-v46c2.* && "$(dirname "$G")" == "$W" && "$(basename "$G")" == signed-lifecycle-v46c3.* && "$(dirname "$D")" == "$W" && "$(basename "$D")" == reserve-checkpoint-v46d1.* ]]
py(){ python3 -I -B "$@"; }
verify(){
  py - "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" <<'V46D3_BASELINE'
import hashlib,json,re,sys
from pathlib import Path
p,b,s,t,u,r,g,v46d1,v46d2=map(Path,sys.argv[1:]); sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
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
print('GHOST V46D3 SEALED V46D2, V46D1, V46C3, V46C2, V46C1, V46B3 FIX1, B2, B1 AND V45 BASELINE MATCHED')
V46D3_BASELINE
}
verify
C=$(mktemp -d "$W/private-checkpoint-program-v46d3.XXXXXX")
trap 'rc=$?; echo "V46D3 stopped at line $LINENO (exit $rc); candidate preserved: $C" >&2' ERR
printf '\nGHOST V46D3 candidate: %s\n' "$C"
mkdir -p "$C"/{host/tests,circuit/src,program/src,verifier/src,fixtures,evidence,sbf}
cp "$E/host/"{Cargo.toml,Cargo.lock} "$C/host/"
cp "$E/circuit/"{Cargo.toml,Cargo.lock,rust-toolchain.toml} "$C/circuit/"; cp "$E/circuit/src/lib.rs" "$C/circuit/src/"
# The program is built with B2's pinned manifests, as V46C2 was, and the verifier crate xark exported for the V46D2 key.
cp "$R/program/"{Cargo.toml,Cargo.lock} "$C/program/"
cp "$E/export/bootstrap/"{Cargo.toml,verifying_key.solana.bin} "$C/verifier/"; cp "$E/export/bootstrap/src/lib.rs" "$C/verifier/src/"
for n in bootstrap add remove buy sell founder_exit trader_exit; do cp "$E/fixtures/$n."{instruction.bin,spp.bin,root.bin,public.le} "$C/fixtures/"; done
cp "$E/fixtures/"{roles.bin,funded.tree.bin,operations.txt,economics.txt,pool-keys.txt} "$C/fixtures/"
cp "$E/"{spp.so,token.so,CHECKPOINT.md} "$C/"; cp "$R/AUTHORIZATION.md" "$C/"
printf '%s\n' "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" > "$C/evidence/prior-paths.txt"
cat > "$C/DO_NOT_DEPLOY.txt" <<'NOTICE'
TEST ONLY. Revision 3 of the GHOST AMM program for default-ring reserve notes: the V46C2 authorization rule with the private checkpoint of V46D2, built with a seeded Groth16 verifying key that anyone can forge, one fixed synthetic base mint and a program id nobody holds a key for. It ran in-process under Mollusk with the pinned shielded pool ELF, on the seven operations V46D2 sealed, with synthetic notes of publicly known test keys. The pool keys used to reopen the pool are in fixtures/pool-keys.txt and are derived from fixed labels: they hide nothing. Mollusk takes signer flags at face value, charges no fees and returns the prior accounts when an instruction fails: this gate shows what the two programs accept and refuse, that the program stores the checkpoint as proven and publishes no hidden value, and that the pool account with a pool key reopens the pool. It does not show signatures or rollback for this revision, nor recovery of Merkle paths from a ledger, nor privacy against anyone who holds a pool key or can see prices. No validator, real funds, public RPC or deployment. Never reuse these keys or this ELF. Do not upload fixtures, snapshots, proofs, key files or ELF files.
NOTICE
cat > "$C/REVISION-3.md" <<'V46D3_NOTES'
# V46D3: how revision 3 implements the private checkpoint

TEST ONLY: seeded verifying key, synthetic keys, Mollusk. Never deploy.

CHECKPOINT.md is the rule. V46D2 sealed it before this program existed, and it is copied here unchanged, so its
first lines still say that no program enforces it. AUTHORIZATION.md is the V46C authorization rule, unchanged.
program/src/lib.rs is the program. V46C2's IMPLEMENTATION.md still describes rule steps 1 to 8; this file states
only what revision 3 changes.

## 1. What changed from revision 1 (V46C2)

| | revision 1 | revision 3 |
|---|---|---|
| identity | program id [79;32], seeds `ghost-v46c-*` | program id [80;32], seeds `ghost-v46d-*` |
| statement | 25 fields, 1056 bytes with the proof | 34 fields, 1344 bytes with the proof |
| staged payload | format byte 0, proof, transact data | format byte 2, proof, transact data |
| pool account | 344 bytes, magic `GDRPOOL1` | 640 bytes, magic `GDRPOOL3` |
| build | B2's pinned manifests | the same manifests; no hash function added to the program |

Revision 2 (V46D1) stored the opening in the clear. It is not used and its format byte 1 is refused.

Pool account, 640 bytes: magic 0..8, config 8..232, version 232..240, share supply 240..248, state hash 248..280,
two reserve commitments 280..344, key commitment 344..376, nonce 376..408, ciphertext 408..632, slot 632..640.

## 2. The checkpoint in the program

- Step 2 also requires statement field 25, the prior key commitment, to equal the stored one (error 7114) and to
  be zero at bootstrap (7120). The state hash already contains the commitment, so a proof for another commitment
  could not pass step 5; the comparison gives the refusal its own error.
- Step 8 stores, after the shielded pool has returned: field 26 (the next key commitment), field 24 (the private
  transaction hash, which is the nonce), fields 27 to 33 (the ciphertext) and the slot.
- The program holds no key, never decrypts and computes no hash for the checkpoint. That the ciphertext opens the
  successor state is proven in step 5 and nowhere else.
- It writes five forms of log line: proof accepted, CPI entered, CPI returned, checkpoint written (version and
  share supply), rent refunded (the amount). The checker attributes every log line to the program that wrote it
  and refuses any other line from this program.

Refusals exercised: 97. The 82 of V46C2 are repeated, and for the checkpoint:
`bootstrap_with_prior_key_commitment` (7120); `add_prior_key_commitment_changed` and
`trader_exit_prior_key_commitment_changed` (7114); `add_next_key_commitment_changed`,
`add_ciphertext_element_0_changed` to `_6_changed` and `buy_ciphertext_changed` (7108, refused at the proof);
`add_payload_format_0` and `add_payload_format_1` (7125); `stage_too_short_for_transact_data` (7123).

## 3. What this gate shows

Under Mollusk, with the pinned shielded pool ELF and the seven operations V46D2 sealed:
- every operation settles and stores its checkpoint exactly as proven;
- after each operation, the pool account and the pool key of that version give back the reserves, the state salt
  and both reserve notes, and the next sealed proof spends exactly those two notes;
- three wrong keys (the previous one, the next one, and the right one plus 1) open nothing;
- no reserve, traded amount, salt, pool key or blinding appears in an account, a staged payload or a log line.

## 4. What it does not show

- Signatures, fees and rollback for this revision. That takes signed transactions on the pinned validator.
- Merkle paths from ledger history, and a key holder continuing the pool with a proof of its own.
- Any privacy against a holder of the pool key or against someone who sees prices (CHECKPOINT.md section 4).
- A staged payload is public from the moment it is written, whether it is executed or not. It holds the proof,
  the statement and the transact data, and no hidden value. A key holder can decrypt the checkpoint of an operation
  that was staged and then abandoned.
- The verifying key is seeded and forgeable. Nothing here has been audited.

## 5. Decisions carried forward

Pool state stays at the pool address (decided 2026-11-30). A closed pool is final. The pool key is held by
participants and cannot be revoked, and share amounts are public (CHECKPOINT.md section 8).
V46D3_NOTES
cat > "$C/program/src/lib.rs" <<'V46D3_PROGRAM_RUST'
//! GHOST V46D3: revision 3 of the AMM program for DEFAULT-RING reserve notes. LOCAL TEST BUILD ONLY -- never deploy.
//!
//! It serves the private-checkpoint relation of V46D2 (CHECKPOINT.md). Every operation proves, inside the
//! application proof, an encryption of its successor state and of its two new reserve notes under the pool key.
//! The program checks that the prior key commitment in the statement is the one it stored, and after the shielded
//! pool returns it stores the next key commitment, the nonce and the ciphertext exactly as they were proven.
//! It never sees a reserve, an amount, a salt or a blinding, and it logs none. Every step of the V46C
//! authorization rule (AUTHORIZATION.md) is unchanged. This revision has its own identity: program id [80;32]
//! and new seeds, so no V46C or V46D1 pool, position, stage or reserve note belongs to it. The embedded verifying
//! key is a seeded test key that anyone can forge; the base mint and every key are synthetic.
//!
//! Instructions, by first data byte:
//!    7  stage begin    [pool, actor (signer), stage, system]           digest[32] expiry slot[8] length[2]
//!    8  stage write    [pool, actor (signer), stage]                   digest[32] offset[2] bytes[1..=640]
//!    9  stage cancel   [pool, actor (signer), stage]                   digest[32]
//!   10  execute        [pool, position, actor (signer), tree, shielded pool, system, tree,
//!                       one nullifier record per input, owner signers, stage]   digest[32]
//!   12  close position [pool, actor (signer), position]                the position must hold no shares
//!
//! Staged payload: 2 | application proof (1344) | shielded pool transact data.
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

const ID:Pubkey=Pubkey::new_from_array([80;32]);
const SYS:Pubkey=Pubkey::new_from_array([0;32]);
/// The one synthetic base mint this test build serves.
const BASE:[u8;32]=[66;32];
const POOL_SEED:&[u8]=b"ghost-v46d-private-pool";
const POS_SEED:&[u8]=b"ghost-v46d-position";
const ST_SEED:&[u8]=b"ghost-v46d-stage";
/// Pool state: magic | config, 7 fields | version | share supply | state hash | reserve anchors, 2 fields |
/// commitment of the pool key that opens this state | nonce | ciphertext, 7 fields | slot of the last operation.
/// The last three groups are the private checkpoint: fields 26, 24 and 27..33 of the proven statement.
const PM:&[u8;8]=b"GDRPOOL3";
const PLEN:usize=640;
/// Offsets of the key commitment, the nonce, the ciphertext and the slot.
const P_KEY:usize=344;
const P_NONCE:usize=376;
const P_CIPHER:usize=408;
const P_SLOT:usize=632;
/// Position: magic | pool | owner | share balance.
const OM:&[u8;8]=b"GDRPOSN1";
const OLEN:usize=80;
/// Application proof on the wire: 256 proof bytes, then 34 public fields of 32 little-endian bytes: the 25 of
/// V46C1, the prior and next key commitments (25, 26) and the seven ciphertext elements (27..33).
const WIRE:usize=1344;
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
    solana_program::msg!("GHOST_V46D_RENT_REFUNDED {}",amount);Ok(())
}

/// The authorization rule, steps 1 to 8. Reached only from `stage_execute`, with the payload it authenticated:
/// the format byte 2, the application proof and the shielded pool `transact` data.
#[inline(never)]
fn settle(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if *pid!=ID||NUM_PUBLIC_INPUTS!=34||SETUP!="seeded"||data.len()<=WIRE+1||data.len()>ST_MAX||data[0]!=2||accounts.len()<10{return Err(err(7100))}
    let w=&data[1..1+WIRE];let spp_bytes=&data[1+WIRE..];let pool=&accounts[0];let pos=&accounts[1];let owner=&accounts[2];let tree=&accounts[3];let executable=&accounts[4];let system=&accounts[5];let itree=&accounts[6];
    // 1. The actor signs. Pool and position are the canonical addresses for (application, mint, actor).
    if !owner.is_signer||!owner.is_writable||owner.executable||owner.owner!=&SYS||owner.data_len()!=0||!pool.is_writable||pool.executable||pool.is_signer||!pos.is_writable||pos.executable||pos.is_signer||pool.key==owner.key||pool.key==pos.key||owner.key==pos.key||system.key!=&SYS||!system.executable{return Err(err(7101))}
    let base=pair(field(w,2),field(w,3))?;let canonical=pair(field(w,0),field(w,1))?;
    let (pool_key,pool_bump)=Pubkey::find_program_address(&[POOL_SEED,&base,&[0]],pid);
    if pool_key!=*pool.key||canonical!=pool.key.to_bytes()||base!=BASE||pair(field(w,4),field(w,5))?!=pid.to_bytes(){return Err(err(7102))}
    if pair(field(w,9),field(w,10))?!=owner.key.to_bytes(){return Err(err(7103))}
    let (key,bump)=Pubkey::find_program_address(&[POS_SEED,pool.key.as_ref(),owner.key.as_ref()],pid);if key!=*pos.key{return Err(err(7103))}
    // 2. The statement equals stored pool state, including the commitment of the pool key that opens it.
    //    Bootstrap requires an empty pool, zero anchors and no prior key.
    let op=u64field(field(w,15))?;let boot=op==4;let start=u64field(field(w,17))?;let end=u64field(field(w,18))?;let now=Clock::get()?.slot;
    let version;let supply;let snapshot:[u8;PLEN];
    if boot {
        if pool.owner!=&SYS||pool.data_len()!=0||u64field(field(w,16))?!=0||u64field(field(w,13))?!=0||u64field(field(w,11))?!=0||field(w,20)!=[0;32]||field(w,21)!=[0;32]||field(w,25)!=[0;32]{return Err(err(7120))}
        version=0;supply=0;snapshot=[0;PLEN];
    } else {
        if pool.owner!=pid||pool.data_len()!=PLEN{return Err(err(7102))}
        let p=pool.try_borrow_data()?;if &p[..8]!=PM||&p[8..232]!=&w[256..480]{return Err(err(7102))}
        version=num(&p[232..240]);supply=num(&p[240..248]);if supply==0{return Err(err(7104))}
        if u64field(field(w,16))?!=version||u64field(field(w,13))?!=supply||field(w,7)!=&p[248..280]||field(w,20)!=&p[280..312]||field(w,21)!=&p[312..344]{return Err(err(7105))}
        if field(w,25)!=&p[P_KEY..P_NONCE]{return Err(err(7114))}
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
    // 5. The application proof verifies under the embedded key. It also proves the checkpoint (CHECKPOINT.md).
    if !verify_instruction_data_strict(w){return Err(err(7108))}
    solana_program::msg!("GHOST_V46D_APPLICATION_PROOF_ACCEPTED");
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
    solana_program::msg!("GHOST_V46D_CPI_ENTER");
    // Signer seeds for the pool address are passed only when the operation spends reserve notes.
    if boot{invoke_signed(&ix,&accounts[2..],&[])?;}else{invoke_signed(&ix,&accounts[2..],&[pool_seeds])?;}
    solana_program::msg!("GHOST_V46D_CPI_RETURNED");
    // 8. Only now: version + 1, supply, state hash, new anchors, the checkpoint as proven, the slot and the
    //    position balance.
    if (op<2||boot)&&(pos.owner!=pid||pos.data_len()!=OLEN){return Err(err(7113))}
    {let mut p=pool.try_borrow_mut_data()?;if p.len()!=PLEN||&p[..]!=snapshot.as_slice(){return Err(err(7113))}if boot{p[..8].copy_from_slice(PM);p[8..232].copy_from_slice(&w[256..480]);}p[232..240].copy_from_slice(&next_version.to_le_bytes());p[240..248].copy_from_slice(&new_supply.to_le_bytes());p[248..280].copy_from_slice(field(w,8));p[280..312].copy_from_slice(field(w,22));p[312..344].copy_from_slice(field(w,23));p[P_KEY..P_NONCE].copy_from_slice(field(w,26));p[P_NONCE..P_CIPHER].copy_from_slice(field(w,24));p[P_CIPHER..P_SLOT].copy_from_slice(&w[256+27*32..256+34*32]);p[P_SLOT..PLEN].copy_from_slice(&now.to_le_bytes());}
    if op<2||boot{let mut p=pos.try_borrow_mut_data()?;if num(&p[72..80])!=balance{return Err(err(7113))}p[72..80].copy_from_slice(&new_balance.to_le_bytes());}
    solana_program::msg!("GHOST_V46D_CHECKPOINT_WRITTEN version={} supply={}",next_version,new_supply);Ok(())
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
    let payload={let s=stage.try_borrow_data()?;stage_header(pid,pool,owner,stage,digest,&s)?;let len=stage_len(&s);if Clock::get()?.slot>num(&s[104..112])||len<=WIRE+1||len>ST_MAX||stage_written(&s)!=len{return Err(err(7124))}let d=&s[ST_HEADER..ST_HEADER+len];if d[0]!=2||solana_program::hash::hash(d).to_bytes().as_slice()!=digest{return Err(err(7125))}d.to_vec()};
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
V46D3_PROGRAM_RUST
cat > "$C/host/tests/amm_lifecycle.rs" <<'V46D3_HOST_RUST'
//! V46D3: revision 3 of the default-ring AMM program under Mollusk, with the pinned shielded pool ELF.
//! The seven operations are the proofs V46D2 sealed for the private-checkpoint relation (CHECKPOINT.md). The staged
//! payload carries no opening: the application proof itself proves the encrypted checkpoint, and the program stores
//! it as proven. After every operation this test reopens the pool from the pool account and the pool key of that
//! version, derives the two notes the next sealed proof spends, and checks that three wrong keys open nothing.
//! Every refusal of V46C2 is repeated; the new ones exercise the key commitment, the ciphertext and the format.
//! Limits of this harness: Mollusk takes signer flags at face value and hands back the prior accounts when an
//! instruction fails. Signatures, fees and ledger rollback are not shown for this revision here.
//! Synthetic keys and a seeded verifying key; never deploy.
#![allow(dead_code)]
use mollusk_svm::{Mollusk,program::{loader_keys::{LOADER_V2,LOADER_V3},create_program_account_loader_v2,create_program_account_loader_v3,keyed_account_for_system_program}};
use solana_account::Account;
use solana_address::Address;
use solana_instruction::{AccountMeta,Instruction};
use solana_keypair::Keypair;
use solana_pubkey::Pubkey;
use spr_hasher::{Hasher,Sha256};
use spr_instruction::instruction::{AssetDeposit,Deposit,DepositAsset,DepositSplAccounts,Transact};
use spr_interface::{SHIELDED_POOL_PROGRAM_ID,pda,instruction::{tag,DepositIxData,InterfaceTransfer,MessageData,instruction_data::transact::{CircuitId,OwnerTag,TransactIxData}},state::{default_tree_fees,discriminator::TREE_ACCOUNT_DISCRIMINATOR,nullifier_tree_params,tree_account_size,STATE_HEIGHT}};
use spr_keypair::{ShieldedKeypair,ShieldedAddress,NullifierKey,X25519Pubkey};
use spr_circuit::{Field,to_bytes,from_bytes};
use spr_transaction::{Utxo,Data,Mint,utxo::SppProofInputUtxo};
use ghost_amm_note_binding::{state_hash,key_commitment,next_pool_key,checkpoint_pad};
use spr_tree::TreeAccount;
use std::{collections::HashSet,fmt::Write as _,fs,path::PathBuf};
const APP:[u8;32]=[80;32];
const BASE:[u8;32]=[66;32];
const POOL_SEED:&[u8]=b"ghost-v46d-private-pool";
const POS_SEED:&[u8]=b"ghost-v46d-position";
const ST_SEED:&[u8]=b"ghost-v46d-stage";
const NAMES:[&str;7]=["bootstrap","add","remove","buy","sell","founder_exit","trader_exit"];
/// Per sealed operation: actor (0 founder, 1 trader), inputs, outputs, owner signers.
const PLAN:[(usize,usize,usize,usize);7]=[(0,2,2,1),(1,4,2,2),(1,2,4,1),(1,3,3,2),(1,3,3,2),(0,2,4,1),(1,2,2,1)];
/// The ten funded deposits of V46D2, in leaf order: (role, asset 0 SOL / 1 base, amount).
const DEPOSITS:[(usize,usize,u64);10]=[(0,0,7_000_000_011),(0,1,4_000_000_007),(0,0,12_999_999_989),(0,1,10_999_999_993),
    (1,0,1_750_000_003),(1,1,1_000_000_002),(1,0,350_000_003),(1,1,123_456_789),(1,0,17_899_999_994),(1,1,13_876_543_209)];
const CHUNK:usize=640;
const EXPIRY:u64=1_900_000_000;
/// Pool state after each operation in the V46C-P1 accounting oracle's canonical lifecycle:
/// base, net quote, fee quote, earned fees, shares.
const ORACLE:[[u64;5];7]=[[4_000_000_007,7_000_000_011,0,0,1_000_000_000],[5_000_000_009,8_750_000_014,0,0,1_250_000_000],[4_599_999_997,8_049_999_992,0,0,1_149_999_997],
    [4_413_850_643,8_389_499_994,10_500_001,10_500_001,1_149_999_997],[4_537_307_432,8_161_227_887,17_348_165,17_348_165,1_149_999_997],[591_822_699,1_064_507_967,2_262_805,17_348_165,149_999_997],[0,0,0,17_348_165,0]];
// ---------- what a holder of the pool key does with the pool account ----------
fn f(n:u64)->Field{Field::from(n)}
fn base_mint()->Mint{Mint::new(Address::new_from_array(BASE),2)}
// A default-ring note: no ring program id. Its commitment differs from the Custom Ring note with the same opening.
fn note(owner:&ShieldedAddress,key:&NullifierKey,mint:Mint,amount:u64,index:u64,blinding:[u8;32])->SppProofInputUtxo{
    assert_eq!(key.pubkey().unwrap(),owner.nullifier_pubkey);
    let utxo=Utxo{owner:owner.signing_pubkey,asset:mint,amount,blinding,ring_program_id:None,data:Data::default()};
    let hash=utxo.hash(&owner.nullifier_pubkey,&[0;32],&[0;32],0).unwrap();
    let mut ring=utxo.clone();ring.ring_program_id=Some(Address::new_from_array([76;32]));assert_ne!(ring.hash(&owner.nullifier_pubkey,&[0;32],&[0;32],0).unwrap(),hash);
    let nullifier=key.nullifier(&hash,&blinding).unwrap();assert_ne!(nullifier,[0;32]);
    SppProofInputUtxo{address:false,utxo,nullifier_pubkey:owner.nullifier_pubkey,utxo_hash:hash,nullifier,data_hash:None,ring_data_hash:None,tree_id:0,leaf_index:index,cache_slot:None,compact:false}
}
struct Party{address:ShieldedAddress,key:NullifierKey}
/// The pool as an owner of notes: the program address, the zero nullifier secret, and the viewing point nobody
/// holds a secret for (V46D2).
fn pool_party(pool:&Address)->Party{
    let key=NullifierKey::from_secret([0;31]);assert_eq!(key.pubkey().unwrap(),spr_interface::ZERO_NULLIFIER_PUBKEY);
    let mut u=Sha256::hashv(&[b"GHOST V46D pool viewing point: no secret exists"]).unwrap();u[31]&=0x7f;let viewing=X25519Pubkey::from_u(u).unwrap();
    let address=ShieldedAddress::for_pda(pool,key.pubkey().unwrap(),viewing);assert_eq!(address.solana_address().unwrap(),*pool);Party{address,key}
}
/// Pool account layout of revision 3.
const P_STATE:usize=248;const P_ANCHORS:usize=280;const P_KEY:usize=344;const P_NONCE:usize=376;const P_CIPHER:usize=408;const P_SLOT:usize=632;const P_LEN:usize=640;
fn fe(x:&[u8])->Field{let mut b:[u8;32]=x.try_into().unwrap();b.reverse();from_bytes(&b).unwrap()}
/// The seven plaintext elements of the stored checkpoint under a pool key.
fn decrypt(d:&[u8],k:Field)->[Field;7]{let nonce=fe(&d[P_NONCE..P_CIPHER]);std::array::from_fn(|i|fe(&d[P_CIPHER+32*i..P_CIPHER+32*i+32])-checkpoint_pad(k,nonce,i as u64))}
/// Accepts decrypted elements only if they reproduce what the account stores as proven: the state hash (which also
/// contains the key commitment) and, for an open pool, both reserve anchors. Returns the reserves, the state salt
/// and the two reserve notes ready to spend.
fn opens(d:&[u8],m:[Field;7],p:&Party,first_leaf:u64)->Option<([u64;4],Field,Vec<SppProofInputUtxo>)>{
    let small=|v:&Field|{let b=to_bytes(v);if b[..24].iter().any(|z|*z!=0){None}else{Some(u64::from_be_bytes(b[24..].try_into().unwrap()))}};
    let x=[small(&m[0])?,small(&m[1])?,small(&m[2])?,small(&m[3])?];
    let config:[Field;7]=core::array::from_fn(|i|fe(&d[8+32*i..40+32*i]));let version=le(&d[232..240]);let supply=le(&d[240..248]);
    if state_hash(config,x.map(f),f(supply),f(version),m[4],fe(&d[P_KEY..P_NONCE]))!=fe(&d[P_STATE..P_ANCHORS]){return None}
    if supply==0{return if m[5]==f(0)&&m[6]==f(0)&&x[..3]==[0,0,0]&&d[P_ANCHORS..P_KEY]==[0u8;64]{Some((x,m[4],vec![]))}else{None}}
    let quote=x[1].checked_add(x[2])?;
    let notes:Vec<SppProofInputUtxo>=(0..2).map(|j|note(&p.address,&p.key,if j==0{base_mint()}else{Mint::SOL},if j==0{x[0]}else{quote},first_leaf+j as u64,to_bytes(&m[5+j]))).collect();
    for j in 0..2{let mut anchor:[u8;32]=d[P_ANCHORS+32*j..P_ANCHORS+32*j+32].try_into().unwrap();anchor.reverse();if notes[j].utxo_hash!=anchor{return None}}
    Some((x,m[4],notes))
}
/// Cold start from the pool account: a key that does not match the stored commitment is refused before anything
/// is decrypted.
fn reopen(d:&[u8],k:Field,p:&Party,first_leaf:u64)->Option<([u64;4],Field,Vec<SppProofInputUtxo>)>{
    assert_eq!(d.len(),P_LEN);assert_eq!(&d[..8],b"GDRPOOL3");
    if key_commitment(k)!=fe(&d[P_KEY..P_NONCE]){return None}
    opens(d,decrypt(d,k),p,first_leaf)
}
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
/// The format byte 2, the 1344-byte application proof, then the shielded pool transact data.
fn payload(wire:&[u8],spp:&[u8])->Vec<u8>{assert_eq!(wire.len(),1344);let mut p=vec![2u8];p.extend_from_slice(wire);p.extend_from_slice(spp);p}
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
        writeln!(self.rows,"{name}\t{code}\t{state}\t{slot}\t{cu}").unwrap();self.count+=1;println!("GHOST V46D3 REFUSED {name} code={code} pool_version={state} slot={slot}");
    }
}

#[test]
fn settled_lifecycle(){
    // libtest prints its "test <name> ... " prefix without a newline; keep every marker on its own line.
    println!("V46D3 phase settled_lifecycle");
    let c=PathBuf::from(std::env::var("GHOST_V46D3_OUT").unwrap());let fx=c.join("fixtures");let snap=c.join("snapshots");fs::create_dir(&snap).unwrap();
    let app=Pubkey::new_from_array(APP);let spp=Pubkey::new_from_array(SHIELDED_POOL_PROGRAM_ID);let sys=Pubkey::default();let tree=pda::tree(0);let sol=pda::sol_interface();let mint=Pubkey::new_from_array(BASE);
    let token_pid=pda::spl_token_program_id();let vault=pda::spl_interface(&mint);let auth=pda::shielded_pool_cpi_authority();
    let keys=[ShieldedKeypair::from_keypair(&Keypair::new_from_array([131;32])).unwrap(),ShieldedKeypair::from_keypair(&Keypair::new_from_array([132;32])).unwrap()];
    let actors=[0,1].map(|i:usize|key(&keys[i].shielded_address().unwrap().solana_address().unwrap()));let atas=actors.map(|o|pda::associated_token_address(&o,&mint));
    let pool=Pubkey::find_program_address(&[POOL_SEED,&BASE,&[0u8]],&app).0;
    let positions=actors.map(|o|Pubkey::find_program_address(&[POS_SEED,pool.as_ref(),o.as_ref()],&app).0);
    let e=Env{app,spp,tree,pool,actors,positions};
    // The addresses are the ones V46D2 sealed its proofs for.
    let roles=fs::read(fx.join("roles.bin")).unwrap();assert_eq!(roles,[pool.to_bytes(),actors[0].to_bytes(),actors[1].to_bytes(),APP].concat(),"V46D2 roles");
    let app_elf=fs::read(c.join("sbf/ghost_atomic_cpi_gate.so")).unwrap();let token_elf=fs::read(c.join("token.so")).unwrap();
    let mut m=Mollusk::default();m.compute_budget.compute_unit_limit=1_400_000;at(&mut m,70);
    m.add_program_with_loader_and_elf(&spp,&LOADER_V3,&fs::read(c.join("spp.so")).unwrap());m.add_program_with_loader_and_elf(&token_pid,&LOADER_V2,&token_elf);m.add_program_with_loader_and_elf(&app,&LOADER_V3,&app_elf);
    let rent=|n:usize|m.sysvars.rent.minimum_balance(n);let (rent0,nf_rent,pool_rent,pos_rent,stage_rent)=(rent(0),rent(11),rent(640),rent(80),rent(116+4096));let fee=default_tree_fees().fee_per_tree;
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
    // Ten real default-ring deposits by the two actors, each the first tree write of its own slot, as in V46D2.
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
    if get(&a,&tree).data!=funded{let d=&get(&a,&tree).data;let n=d.iter().zip(&funded).filter(|(x,y)|x!=y).count();panic!("the rebuilt funded tree differs from the V46D2 tree in {n} bytes (lengths {} and {})",d.len(),funded.len());}
    let (leaves,history,_,root_nf)=tree_state(&a,tree);assert_eq!((leaves,history,root_nf),(10,10,nf_root));
    println!("GHOST V46D3 FUNDED TREE MATCHED V46D2 bytes={} leaves=10 history=10",funded.len());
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
    // A key holder's copy of the pool keys, one per state version (a test secret that V46D2 wrote next to its proofs).
    let pool_keys:Vec<Field>=fs::read_to_string(fx.join("pool-keys.txt")).unwrap().lines().enumerate().map(|(i,l)|{let (v,h)=l.split_once(' ').unwrap();assert_eq!(v.parse::<usize>().unwrap(),i+1);
        let b:Vec<u8>=(0..32).map(|j|u8::from_str_radix(&h[2*j..2*j+2],16).unwrap()).collect();from_bytes(&b.try_into().unwrap()).unwrap()}).collect();
    assert_eq!(pool_keys.len(),7);let party=pool_party(&Address::new_from_array(pool.to_bytes()));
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
    // Bootstrap has no prior pool key.
    refusals.add("bootstrap_with_prior_key_commitment",7120,0,140,attempt(&m,&e,&a,0,&payload(&flip(&wires[0],256+32*25),&spps[0]),&metas[0],172,7120));

    let mut ops=String::new();let mut lamport_rows=String::new();let mut record_rows=String::new();let mut layout_rows=String::new();let mut leaves_expected=10u64;let mut queue=Vec::new();
    for i in 0..7{
        let name=NAMES[i];let (who,ni,no,ns)=PLAN[i];let actor=actors[who];let slot=140+40*i as u64;let w=&wires[i];let pay=payload(w,&spps[i]);
        if i==1{
            // ---------- the pool holds reserve notes; the next valid operation is the trader's add ----------
            let good=|m:&Mollusk,p:&[u8],t:&[AccountMeta],code:u32|attempt(m,&e,&a,1,p,t,slot+32,code);
            at(&mut m,slot);
            refusals.add("add_tampered_proof",7108,1,slot,good(&m,&payload(&flip(w,200),&spps[1]),&metas[1],7108));
            // Shares and supply both one higher: the arithmetic is consistent, so only the proof can refuse it.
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
            // ---------- the private checkpoint ----------
            // The prior key commitment is stored state: a statement that names another one is refused before the proof.
            refusals.add("add_prior_key_commitment_changed",7114,1,slot,good(&m,&payload(&flip(w,256+32*25),&spps[1]),&metas[1],7114));
            // The next key commitment and every ciphertext element are public inputs: the proof no longer verifies.
            refusals.add("add_next_key_commitment_changed",7108,1,slot,good(&m,&payload(&flip(w,256+32*26),&spps[1]),&metas[1],7108));
            for j in 0..7{refusals.add(&format!("add_ciphertext_element_{j}_changed"),7108,1,slot,good(&m,&payload(&flip(w,256+32*(27+j)),&spps[1]),&metas[1],7108));}
            // Only format byte 2 is accepted: not the byte of V46C2 (0) and not the byte of V46D1 (1).
            for b in [0u8,1]{let mut old=pay.clone();old[0]=b;refusals.add(&format!("add_payload_format_{b}"),7125,1,slot,good(&m,&old,&metas[1],7125));}
            refusals.add("stage_too_short_for_transact_data",7123,1,slot,refuse(&m,&begin(&e,&actor,&digest_of(&pay),slot+32,1+1344),&a,7123));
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
                println!("GHOST V46D3 STAGE CANCELLED refund={stage_rent} bytes={}",pay.len());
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
        if i==3{
            // ---------- the ciphertext is bound by the proof at every operation, not only at the first ----------
            at(&mut m,slot);refusals.add("buy_ciphertext_changed",7108,3,slot,attempt(&m,&e,&a,1,&payload(&flip(w,256+32*29),&spps[3]),&metas[3],slot+32,7108));
        }
        if i==6{
            // ---------- the terminal exit is held to the stored key commitment like every other operation ----------
            at(&mut m,slot);refusals.add("trader_exit_prior_key_commitment_changed",7114,6,slot,attempt(&m,&e,&a,1,&payload(&flip(w,256+32*25),&spps[6]),&metas[6],slot+32,7114));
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
        let p=get(&a,&pool);assert_eq!(p.owner,app);assert_eq!(p.data.len(),640);assert_eq!(&p.data[..8],b"GDRPOOL3");assert_eq!(&p.data[8..232],&w[256..480],"{name}: config");
        assert_eq!(le(&p.data[232..240]),i as u64+1,"{name}: version");assert_eq!(le(&p.data[240..248]),num(field(w,14)),"{name}: supply");
        assert_eq!(&p.data[248..280],field(w,8),"{name}: state hash");assert_eq!(&p.data[280..312],field(w,22));assert_eq!(&p.data[312..344],field(w,23));assert_eq!(p.lamports,pool_rent);
        // The checkpoint: the next key commitment, the nonce and the ciphertext, exactly as the statement proves them.
        assert_eq!(&p.data[P_KEY..P_NONCE],field(w,26),"{name}: key commitment");assert_eq!(&p.data[P_NONCE..P_CIPHER],field(w,24),"{name}: nonce");
        assert_eq!(&p.data[P_CIPHER..P_SLOT],&w[256+27*32..256+34*32],"{name}: ciphertext as proven");assert_eq!(le(&p.data[P_SLOT..P_LEN]),slot,"{name}: checkpoint slot");
        if i>0{let old=get(&before,&pool);assert_eq!(&old.data[P_KEY..P_NONCE],field(w,25),"{name}: the statement names the stored key commitment");assert_eq!(le(&old.data[232..240]),num(field(w,16)));assert_eq!(le(&old.data[240..248]),num(field(w,13)));assert_eq!(&old.data[248..280],field(w,7));assert_eq!(&old.data[280..312],field(w,20));assert_eq!(&old.data[312..344],field(w,21));}
        // Cold start: the pool account and the pool key of this version reopen the pool and give the two notes the
        // next sealed proof spends. The key is also reached by moving the first key forward, as a holder who was
        // away since bootstrap would. A key that is one step behind, one step ahead or simply wrong opens nothing.
        let k=pool_keys[i];let mut moved=pool_keys[0];for _ in 0..i{moved=next_pool_key(moved);}assert_eq!(moved,k,"{name}: key schedule");
        let d=get(&a,&pool).data.clone();
        let (x,_salt,reserve)=reopen(&d,k,&party,leaves_expected).unwrap_or_else(||panic!("{name}: the checkpoint does not reopen"));
        assert_eq!([x[0],x[1],x[2],x[3],num(field(w,14))],ORACLE[i],"{name}: reopened reserves");
        if i<6{assert_eq!(reserve.len(),2);for j in 0..2{assert_eq!(reserve[j].nullifier,txs[i+1].inputs[j].nullifier_hash,"{name}: nullifier of reserve note {j}");
            let mut c=reserve[j].utxo_hash;c.reverse();assert_eq!(&c[..],field(&wires[i+1],20+j),"{name}: the next statement anchors reserve note {j}");}
            assert_eq!(to_bytes(&key_commitment(k)),{let mut c:[u8;32]=field(&wires[i+1],25).try_into().unwrap();c.reverse();c},"{name}: the next statement proves knowledge of this key");}
        else{assert!(reserve.is_empty());}
        for (label,wrong) in [("previous",if i==0{f(0)}else{pool_keys[i-1]}),("next",next_pool_key(k)),("other",k+f(1))]{
            assert!(reopen(&d,wrong,&party,leaves_expected).is_none(),"{name}: the {label} key reopened the checkpoint");
            assert!(opens(&d,decrypt(&d,wrong),&party,leaves_expected).is_none(),"{name}: elements decrypted with the {label} key passed the commitment checks");
        }
        println!("GHOST V46D3 CHECKPOINT REOPENED {name} version={} reserve_notes={} next_proof_spends_them={} wrong_keys_refused=3",i+1,reserve.len(),i<6);
        // Position: the actor's share balance, and nobody else's.
        let q=get(&a,&positions[who]);assert_eq!(q.owner,app);assert_eq!(q.data.len(),80);assert_eq!(&q.data[..8],b"GDRPOSN1");assert_eq!(&q.data[8..40],pool.as_ref());assert_eq!(&q.data[40..72],actor.as_ref());
        assert_eq!(le(&q.data[72..80]),num(field(w,12)),"{name}: share balance");assert_eq!(peek(&a,&positions[1-who]),peek(&before,&positions[1-who]));
        let created=peek(&before,&positions[who])==Account::default();if !created{assert_eq!(le(&peek(&before,&positions[who]).data[72..80]),num(field(w,11)));}
        // Shielded pool: one nullifier record per input, the outputs appended, one new root, custody untouched.
        for (j,k) in records.iter().enumerate(){let r=get(&a,k);assert_eq!(r.owner,spp);assert_eq!(r.data.len(),11);assert_eq!(r.lamports,nf_rent);queue.push(le(&r.data[1..9]));
            writeln!(record_rows,"{i}\t{name}\t{j}\t{}\t{}\t{}\t{}",hex(k.as_ref()),hex(&txs[i].inputs[j].nullifier_hash),r.lamports,hex(&r.data)).unwrap();}
        leaves_expected+=no as u64;let (leaves,history,root,root_nf)=tree_state(&a,tree);
        assert_eq!((leaves,history,root_nf),(leaves_expected,11+i as u64,nf_root),"{name}: one root per operation");assert_eq!(root.to_vec(),fs::read(fx.join(format!("{name}.root.bin"))).unwrap(),"{name}: root sealed by V46D2");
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
        println!("GHOST V46D3 EXECUTED {name} actor={who} slot={slot} version={} supply={} shares={} leaves={leaves} history={history} nullifier_records={ni} owner_signers={ns} staged_bytes={} writes={writes} compute_units={cu}",i+1,num(field(w,14)),num(field(w,12)),pay.len());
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
        writeln!(closed,"{r}\t{pos_rent}").unwrap();println!("GHOST V46D3 POSITION CLOSED role={r} refund={pos_rent}");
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
    println!("GHOST V46D3 LIFECYCLE SETTLED operations=7 refused={} deposits=10 leaves=30 history=17 nullifier_records=18 pool_version=7 shares=0 checkpoints_reopened=7",refusals.count);
}
V46D3_HOST_RUST
cat > "$C/check.py" <<'V46D3_CHECK_PY'
"""V46D3 separate reconciliation of the settled lifecycle. Shares no code with the Rust test or the program.

As for V46C2 it re-derives every program address, the staged payload digests, the account list of each `execute`,
the pool state after each operation from the statements V46D2 sealed, the share balances, the nullifier records and
every lamport that moved, and holds its own table of what must be refused, and with which error.

For the private checkpoint it has its own Poseidon (constants generated here from the Grain generator of the
Poseidon paper), recomputes the pool key schedule, decrypts the checkpoint in every pool account snapshot, and
accepts it only if it opens the stored state hash and both reserve anchors and equals its own recomputation of the
oracle lifecycle. From each checkpoint it derives the two nullifiers that the next sealed proof spends. It then
searches everything the lifecycle put on the simulated chain -- account snapshots, staged payloads and the two
programs' log lines -- for the values the checkpoint is meant to hide.
It reads account snapshots written by the test; it cannot re-run a program.
"""
import hashlib, json, re, sys
from pathlib import Path

c = Path(sys.argv[1]); e = c / 'evidence'; fx = c / 'fixtures'; sn = c / 'snapshots'
sha = lambda b: hashlib.sha256(b).digest()
NAMES = ['bootstrap', 'add', 'remove', 'buy', 'sell', 'founder_exit', 'trader_exit']
APP = bytes([80]) * 32; BASE = bytes([66]) * 32; SYSTEM = bytes(32)
POOL_SEED = b'ghost-v46d-private-pool'; POS_SEED = b'ghost-v46d-position'; ST_SEED = b'ghost-v46d-stage'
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
# every address derived here must equal the one the SDK (V46D2 roles) and the Rust test derived.
SPP = b58('ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW')
assert pda([b'x'], SYSTEM) != pda([b'y'], SYSTEM) and not on_curve(pda([b'x'], SYSTEM)) and on_curve(bytes.fromhex('5866666666666666666666666666666666666666666666666666666666666666'))
rent = lambda size: (128 + size) * 6960
FEE = 5000; RECORD_RENT = rent(11); POOL_RENT = rent(640); POSITION_RENT = rent(80); STAGE_RENT = rent(116 + 4096)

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
P_KEY, P_NONCE, P_CIPHER, P_SLOT, P_LEN = 344, 376, 408, 632, 640
def decrypt(account, k): return [(int.from_bytes(account[P_CIPHER + 32 * i:P_CIPHER + 32 * i + 32], 'little') - pad(k, int.from_bytes(account[P_NONCE:P_CIPHER], 'little'), i)) % R for i in range(7)]
def opens(account, m, pool_address):
    """True if the decrypted elements reproduce the state hash the account stores and, for an open pool, both reserve anchors."""
    n = lambda a, b: int.from_bytes(account[a:b], 'little'); supply = n(240, 248)
    if any(x >= 2**64 for x in m[:4]) or m[1] + m[2] >= 2**64: return False
    if state_hash([n(8 + 32 * i, 40 + 32 * i) for i in range(7)], m[:4], supply, n(232, 240), m[4], n(P_KEY, P_NONCE)) != n(248, 280): return False
    if supply == 0: return m[5] == m[6] == 0 and m[:3] == [0, 0, 0] and account[280:344] == bytes(64)
    return reserve_note(pool_address, BASE, m[0], m[5])[0] == n(280, 312) and reserve_note(pool_address, SYSTEM, m[1] + m[2], m[6])[0] == n(312, 344)
def table(name, width):
    rows = [line.split('\t') for line in (sn / name).read_text().splitlines()]
    assert rows and all(len(r) == width for r in rows), name
    return rows
roles = dict(table('roles.tsv', 2))
fixed = (fx / 'roles.bin').read_bytes(); assert len(fixed) == 128 and fixed[96:] == APP, 'V46D2 roles'
pool, actors = fixed[:32], [fixed[32:64], fixed[64:96]]
assert pool == pda([POOL_SEED, BASE, b'\0'], APP), 'pool address'
positions = [pda([POS_SEED, pool, a], APP) for a in actors]
tree = pda([b'tree', (0).to_bytes(2, 'little')], SPP)
want = {'app': APP, 'spp': SPP, 'tree': tree, 'pool': pool, 'founder': actors[0], 'trader': actors[1], 'position0': positions[0], 'position1': positions[1]}
for k, v in want.items(): assert roles[k] == v.hex(), k
assert len({*want.values(), bytes.fromhex(roles['sol_interface']), bytes.fromhex(roles['vault'])}) == 10, 'role addresses are not distinct'
assert [int(roles[k]) for k in ('rent_nullifier_record', 'rent_pool', 'rent_position', 'rent_stage', 'tree_fee')] == [RECORD_RENT, POOL_RENT, POSITION_RENT, STAGE_RENT, FEE], 'rent and fee values'

# ----- what V46D2 sealed -----
num = lambda b: int.from_bytes(b, 'little')
def statement(name):
    raw = (fx / f'{name}.public.le').read_bytes(); ins = (fx / f'{name}.instruction.bin').read_bytes()
    assert len(raw) == 1088 and len(ins) == 1344 and ins[256:] == raw, f'{name}: sealed statement and application instruction'
    return [raw[i:i + 32] for i in range(0, 1088, 32)], ins
sealed = [dict(x.split('=') for x in line.split(' ')[1:]) for line in (fx / 'operations.txt').read_text().splitlines()]
assert len(sealed) == 7, 'sealed operations'

ops = table('operations.tsv', 16); layout = table('execute-accounts.tsv', 6); lam = table('lamports.tsv', 5); rec = table('records.tsv', 7)
# A key holder's copy of the pool keys (a test secret V46D2 wrote next to its proofs). Only the first line is taken
# on trust; the rest is recomputed here.
keyfile = [l.split(' ') for l in (fx / 'pool-keys.txt').read_text().splitlines()]; assert [int(v) for v, _ in keyfile] == list(range(1, 8)), 'pool key file: versions 1 to 7'
KEYS = [int(keyfile[0][1], 16)]
for _ in range(6): KEYS.append(next_pool_key(KEYS[-1]))
assert [int(h, 16) for _, h in keyfile] == KEYS and len(set(KEYS)) == 7 and all(0 < k < R for k in KEYS), 'pool key schedule'
# ----- the oracle lifecycle, recomputed here: reserves [base, net quote, fee quote, earned fees] after each operation -----
state = [0, 0, 0, 0]; shares = 0; ORACLE = []; MOVED = []
for op, amount in (('bootstrap', None), ('add', 250_000_000), ('remove', 100_000_003), ('buy', 350_000_003), ('sell', 123_456_789), ('remove', 1_000_000_000), ('remove', 149_999_997)):
    if op == 'bootstrap': state = [4_000_000_007, 7_000_000_011, 0, 0]; shares = 10**9
    elif op == 'add': state = [v + -(-v * amount // shares) for v in state[:3]] + state[3:]; shares += amount
    elif op == 'remove': state = [v - v * amount // shares for v in state[:3]] + state[3:]; shares -= amount
    elif op == 'buy':
        fee = -(-amount * 300 // 10000); net = amount - fee; out = state[0] * net // (state[1] + net); state = [state[0] - out, state[1] + net, state[2] + fee, state[3] + fee]
    else:
        gross = state[1] * amount // (state[0] + amount); fee = -(-gross * 300 // 10000); state = [state[0] + amount, state[1] - gross, state[2] + fee, state[3] + fee]
    MOVED.append(sorted({abs(a - b) for a, b in zip(state, ORACLE[-1] if ORACLE else [0, 0, 0, 0])} | ({amount} if op in ('buy', 'sell') else set()) - {0}))
    ORACLE.append(list(state)); assert shares == SUPPLY[len(ORACLE) - 1], 'oracle share supply'
assert ORACLE[-1][:3] == [0, 0, 0] and len(MOVED) == 7, 'oracle lifecycle'
assert [r[1] for r in ops] == NAMES, 'operation rows'
queue = 0; leaves = 10; previous = None; cost = [0, 0]; cu_total = 0; summary = []; hidden = []; published = []
for i, name in enumerate(NAMES):
    w, ins = statement(name); spp_data = (fx / f'{name}.spp.bin').read_bytes(); who = WHO[i]; actor = actors[who]; ni = INPUTS[i]; r = ops[i]
    assert w[9][:16] + w[10][:16] == actor and (num(w[15]), num(w[16]), num(w[17]), num(w[18])) == ([4, 0, 1, 2, 3, 1, 1][i], i, 140 + 40 * i, 172 + 40 * i), name
    # the staged payload and where it was staged
    # The checkpoint: what the program stored after this operation, exactly as the statement proves it.
    p = (sn / f'{i}-{name}.pool.bin').read_bytes(); assert len(p) == P_LEN and p[:8] == b'GDRPOOL3', f'{name}: pool account'
    k = KEYS[i]
    assert p[P_KEY:P_NONCE] == w[26] and num(w[26]) == key_commitment(k), f'{name}: the stored key commitment is not the commitment of the pool key of this version'
    assert p[P_NONCE:P_CIPHER] == w[24] and p[P_CIPHER:P_SLOT] == b''.join(w[27:34]) and num(p[P_SLOT:P_LEN]) == 140 + 40 * i, f'{name}: nonce, ciphertext and slot of the checkpoint'
    assert num(w[25]) == (0 if i == 0 else key_commitment(KEYS[i - 1])), f'{name}: commitment of the prior pool key'
    # Decrypted here with this version's key, and accepted only if it opens what the account stores.
    m = decrypt(p, k); x = m[:4]
    assert x == ORACLE[i], f'{name}: the checkpoint does not hold the reserves the oracle reaches'
    assert opens(p, m, pool) and num(p[248:280]) == num(w[8]), f'{name}: the decrypted checkpoint does not open the state hash and reserve anchors'
    for label, other in (('previous', KEYS[i - 1] if i else 0), ('next', next_pool_key(k)), ('other', (k + 1) % R)):
        assert key_commitment(other) != num(p[P_KEY:P_NONCE]) and not opens(p, decrypt(p, other), pool), f'{name}: the {label} key opens the checkpoint'
    if SUPPLY[i]:
        notes = [reserve_note(pool, BASE, x[0], m[5]), reserve_note(pool, SYSTEM, x[1] + x[2], m[6])]
        assert [n[0] for n in notes] == [num(w[22]), num(w[23])], f'{name}: the checkpoint does not open the reserve notes'
        # Cold start: from this account and the key, the two nullifiers the next sealed proof spends.
        following = [int(v, 16) for v in sealed[i + 1]['nullifiers'].split(',')[:2]]
        assert [n[1] for n in notes] == following, f'{name}: nullifiers derived from the checkpoint are not the ones the next operation spends'
    else: assert m[5:] == [0, 0] and x[:3] == [0, 0, 0] and p[280:344] == bytes(64), f'{name}: closed pool checkpoint'
    payload = b'\x02' + ins + spp_data; digest = sha(payload); stage = pda([ST_SEED, pool, actor, digest], APP)
    hidden += [(f'{name}: reserve {j}', v, 8) for j, v in enumerate(x) if v] + [(f'{name}: amount moved', v, 8) for v in MOVED[i]]
    hidden += [(f'{name}: state salt', m[4], 32), (f'{name}: pool key', k, 32)] + [(f'{name}: reserve blinding {j}', m[5 + j], 32) for j in range(2) if m[5 + j]]
    published += [(f'{name} pool account', p), (f'{name} staged payload', payload), (f'{name} tree account', (sn / f'{i}-{name}.tree.bin').read_bytes())] + [(f'{name} position {role}', (sn / f'{i}-{name}.position{role}.bin').read_bytes()) for role in range(2)]
    leaves += OUTPUTS[i]
    assert r[:2] == [str(i), name] and (int(r[2]), int(r[3]), int(r[4]), int(r[5]), int(r[6])) == (who, 140 + 40 * i, i + 1, SUPPLY[i], SHARES[i][who]), f'{name}: operation row'
    assert (int(r[7]), int(r[8])) == (leaves, 11 + i) and bytes.fromhex(r[9]) == (fx / f'{name}.root.bin').read_bytes(), f'{name}: tree'
    assert (r[10], r[11], int(r[12]), int(r[13])) == (digest.hex(), stage.hex(), len(payload), -(-len(payload) // 640)) and len(payload) <= 4096, f'{name}: staging'
    cu = int(r[14]); assert 0 < cu < 1_400_000, f'{name}: compute units'; cu_total += cu
    # pool state: exactly the sealed statement's successor, reached from exactly its predecessor
    assert p[8:232] == b''.join(w[:7]), f'{name}: pool config'
    assert w[0][:16] + w[1][:16] == pool and w[2][:16] + w[3][:16] == BASE and w[4][:16] + w[5][:16] == APP and num(w[6]) == 300, f'{name}: statement config'
    assert (num(p[232:240]), num(p[240:248]), p[248:280], p[280:312], p[312:344]) == (i + 1, SUPPLY[i], w[8], w[22], w[23]) and num(w[14]) == SUPPLY[i], f'{name}: pool state'
    if previous is None: assert (num(w[13]), w[20], w[21]) == (0, bytes(32), bytes(32)), f'{name}: bootstrap statement'
    else: assert (num(previous[232:240]), num(previous[240:248]), previous[248:280], previous[280:312], previous[312:344]) == (num(w[16]), num(w[13]), w[7], w[20], w[21]), f'{name}: not the successor of the stored state'
    if previous is not None: assert previous[P_KEY:P_NONCE] == w[25] and num(previous[248:280]) == num(w[7]) and opens(previous, decrypt(previous, KEYS[i - 1]), pool), f'{name}: the previous checkpoint does not open this operation\'s prior state'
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
    ('close_position0_by_other_actor', 7127, 7), ('close_position0_twice', 7127, 7), ('close_position1_by_other_actor', 7127, 7), ('close_position1_twice', 7127, 7),
    # the private checkpoint: 7114 the statement does not name the stored key commitment; the next commitment and
    # every ciphertext element are public inputs, so changing one is refused at the proof (7108)
    ('bootstrap_with_prior_key_commitment', 7120, 0), ('add_prior_key_commitment_changed', 7114, 1), ('add_next_key_commitment_changed', 7108, 1)] + [
    (f'add_ciphertext_element_{j}_changed', 7108, 1) for j in range(7)] + [
    ('add_payload_format_0', 7125, 1), ('add_payload_format_1', 7125, 1), ('stage_too_short_for_transact_data', 7123, 1),
    ('buy_ciphertext_changed', 7108, 3), ('trader_exit_prior_key_commitment_changed', 7114, 6)]
ref = table('refusals.tsv', 5)
assert sorted((r[0], int(r[1]), int(r[2])) for r in ref) == sorted(REFUSED) and len({r[0] for r in ref}) == len(REFUSED) == 97, 'refusals differ from the expected table'
assert all(0 < int(r[4]) < 1_400_000 for r in ref), 'compute units of a refusal'

# ----- the test's own log and the two programs' logs -----
run = (e / 'runtime.txt').read_text()
assert 'test result: ok. 1 passed; 0 failed' in run, 'the test did not pass'
assert 'GHOST V46D3 FUNDED TREE MATCHED V46D2 bytes=40080 leaves=10 history=10' in run, 'funded tree line'
done = re.findall(r'^GHOST V46D3 EXECUTED (\w+) actor=(\d) slot=(\d+) version=(\d+) supply=(\d+) shares=(\d+) leaves=(\d+) history=(\d+) nullifier_records=(\d) owner_signers=(\d) staged_bytes=(\d+) writes=(\d+) compute_units=(\d+)$', run, re.M)
assert [tuple(d) for d in done] == [(n, str(WHO[i]), str(140 + 40 * i), str(i + 1), str(SUPPLY[i]), str(SHARES[i][WHO[i]]), ops[i][7], str(11 + i), str(INPUTS[i]), str(SIGNERS[i]), ops[i][12], ops[i][13], ops[i][14]) for i, n in enumerate(NAMES)], 'executed lines and operation rows differ'
said = re.findall(r'^GHOST V46D3 REFUSED (\w+) code=(\d+) pool_version=(\d+) slot=(\d+)$', run, re.M)
assert [(a, b, c2, d) for a, b, c2, d in said] == [(r[0], r[1], r[2], r[3]) for r in ref], 'refusal lines and table differ'
assert f'GHOST V46D3 STAGE CANCELLED refund={STAGE_RENT} bytes=' in run and re.findall(r'^GHOST V46D3 POSITION CLOSED role=(\d) refund=(\d+)$', run, re.M) == [('0', str(POSITION_RENT)), ('1', str(POSITION_RENT))], 'stage cancel and position close lines'
assert 'GHOST V46D3 LIFECYCLE SETTLED operations=7 refused=97 deposits=10 leaves=30 history=17 nullifier_records=18 pool_version=7 shares=0 checkpoints_reopened=7' in run, 'final line of the test'
reopened = re.findall(r'^GHOST V46D3 CHECKPOINT REOPENED (\w+) version=(\d+) reserve_notes=(\d) next_proof_spends_them=(\w+) wrong_keys_refused=3$', run, re.M)
assert reopened == [(n, str(i + 1), '2' if SUPPLY[i] else '0', 'true' if i < 6 else 'false') for i, n in enumerate(NAMES)], 'checkpoints reopened by the test, three wrong keys refused each'
# What the programs themselves logged. The checkpoint is written seven times, once per version, and never in a refused attempt.
logged = lambda text: len(re.findall(r'Program log: ' + re.escape(text), run))
written = re.findall(r'Program log: GHOST_V46D_CHECKPOINT_WRITTEN version=(\d+) supply=(\d+)$', run, re.M)
assert written == [(str(i + 1), str(SUPPLY[i])) for i in range(7)], 'checkpoint writes logged by the program'
# The application proof is accepted in the seven operations and in every attempt refused after it: by the transact
# data rule (7111), by the account rule (7112), or by the shielded pool inside the CPI. The CPI is entered in the
# seven operations and in those two attempts, and returns seven times. Twelve attempts are refused at the proof,
# ten of them because a key commitment or a ciphertext element was changed; two are refused before it because the
# statement does not name the stored key commitment.
proof = sum(1 for _, code, _ in REFUSED if code == 7108); later = sum(1 for _, code, _ in REFUSED if code in (7111, 7112)); in_cpi = sum(1 for n, _, _ in REFUSED if n in ('add_expiry_changed', 'add_foreign_nullifier_record'))
stale_key = sum(1 for _, code, _ in REFUSED if code == 7114)
assert (proof, later, in_cpi, stale_key) == (12, 19, 2, 2), 'refusal table'
assert (logged('GHOST_V46D_APPLICATION_PROOF_ACCEPTED'), logged('GHOST_V46D_CPI_ENTER'), logged('GHOST_V46D_CPI_RETURNED')) == (7 + later + in_cpi, 7 + in_cpi, 7), 'program log counts'
assert 'GHOST_V46D_OPENING_ACCEPTED' not in run, 'a revision 2 log line'
assert 'GHOST_V46C_' not in run, 'a revision 1 log line'
# In the program's log a state write always follows a returned CPI, and an entered CPI either returns or ends the attempt.
order = ''.join({'CPI_ENTER': 'E', 'CPI_RETURNED': 'R', 'CHECKPOINT_WRITTEN': 'W'}[x] for x in re.findall(r'Program log: GHOST_V46D_(CPI_ENTER|CPI_RETURNED|CHECKPOINT_WRITTEN)', run))
assert re.fullmatch(r'(E(RW)?)*', order) and order.count('ERW') == 7, 'order of the program log'
failed = lambda program, code: len(re.findall(r'Program ' + program + r' failed: custom program error: ' + hex(code) + r'\b', run))
SPP58 = 'ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW'
# These three errors are the shielded pool's own: a proof that does not cover the data or signer, a record that is not
# the nullifier's, and a reserve owner that did not sign.
assert (failed(SPP58, 7008), failed(SPP58, 7046), failed(SPP58, 7009)) == (2, 1, 1), 'refusals by the shielded pool'
# ----- revision 3 writes five forms of log line and nothing else -----
# Each log line is attributed to the program that was running when it was written, from the runtime's own invoke,
# success and failed lines. The only numbers revision 3 may log are the version, the share supply and a refunded rent.
FORMS = [r'GHOST_V46D_APPLICATION_PROOF_ACCEPTED', r'GHOST_V46D_CPI_ENTER', r'GHOST_V46D_CPI_RETURNED', r'GHOST_V46D_CHECKPOINT_WRITTEN version=\d+ supply=\d+', r'GHOST_V46D_RENT_REFUNDED (\d+)']
ids = {}
def program(text):
    if text not in ids:
        try: ids[text] = b58(text)
        except (ValueError, OverflowError): ids[text] = None
    return ids[text]
stack = []; own = []
for line in run.splitlines():
    m = re.search(r'Program (\w+) invoke \[(\d+)\]$', line)
    if m: del stack[int(m.group(2)) - 1:]; stack.append(program(m.group(1))); continue
    m = re.search(r'Program (\w+) (?:success$|failed: )', line)
    if m:
        if stack and stack[-1] == program(m.group(1)): stack.pop()
        continue
    m = re.search(r'Program (log|data): (.*)$', line)
    if m and stack and stack[-1] == APP: own.append(m.groups())
for kind, text in own: assert kind == 'log' and any(re.fullmatch(form, text) for form in FORMS), f'revision 3 wrote a line that is not one of its five forms: {text[:60]!r}'
assert len(own) == len(re.findall(r'Program log: GHOST_V46D_', run)) >= 60, 'a GHOST log line was not written by revision 3 itself'
refunds = sorted(int(re.fullmatch(FORMS[4], text).group(1)) for _, text in own if text.startswith('GHOST_V46D_RENT_REFUNDED'))
assert refunds == [POSITION_RENT] * 2 + [STAGE_RENT] * 8, 'rent refunds logged by the program: two positions, seven executed stages and one cancelled'
# ----- nothing the lifecycle put on the simulated chain contains a hidden value in the clear -----
# Public by design and therefore not searched for: addresses, operations, slots, share balances and the share supply,
# rents and fees. Each hidden number is searched as 8 bytes in both byte orders in every account snapshot and staged
# payload, and as a decimal number in every log line of the two programs; each field element as 32 bytes in both
# byte orders and as hex in the log lines.
public_numbers = set(SUPPLY) | {s for pair in SHARES for s in pair if s} | {RECORD_RENT, POOL_RENT, POSITION_RENT, STAGE_RENT, FEE}
program_lines = '\n'.join(l for l in run.splitlines() if re.search(r'Program (log|data|return): |Program \w+ (invoke|success|failed|consumed)', l))
assert program_lines.count('Program log: GHOST_V46D_') >= 60, 'the program log lines are not in the runtime log'
searched = 0
for label, value, width in hidden:
    if width == 8 and (value in public_numbers or value < 2**16): continue
    for pattern in {value.to_bytes(width, 'little'), value.to_bytes(width, 'big')}:
        for where, data in published: assert pattern not in data, f'{label} appears in the clear in the {where}'
    texts = [str(value)] if width == 8 else [value.to_bytes(32, 'big').hex(), value.to_bytes(32, 'little').hex()]
    for text in texts: assert not re.search(r'(?<![0-9a-f])' + text + r'(?![0-9a-f])', program_lines), f'{label} appears in a program log line'
    searched += 1
assert searched >= 60, f'only {searched} hidden values were searched for'
build = (e / 'build-sbf.txt').read_text()
assert not re.search(r'overflows the maximum allowed frame space|overwrites values in the frame', build) and not re.search(r'^error', build, re.M), 'SBF build log'

status = {
    'release': 'BLOCKED', 'suite_revision': 'V46D3',
    'scope': 'revision 3 of the default-ring AMM program under Mollusk with the pinned shielded pool ELF: the seven sealed V46D2 operations, each storing its proven encrypted checkpoint; synthetic keys, seeded verifying key; no validator, no signatures, no fees',
    'private_checkpoint_program': 'PASSED_LOCAL_MOLLUSK_ONLY', 'checkpoint_rule': 'CHECKPOINT.md sealed by V46D2', 'authorization_rule': 'AUTHORIZATION.md sealed by V46C1, unchanged',
    'relation_and_verifying_key': 'V46D2 private-checkpoint relation, 34 public fields',
    'operations_settled': 7, 'operations': summary, 'checkpoints_decrypted_here': 7, 'wrong_keys_refused_per_checkpoint': 3, 'refused': len(REFUSED),
    'refused_for_the_key_commitment': stale_key + 1, 'refused_at_the_proof_for_the_checkpoint': 10, 'refused_by_shielded_pool': 4,
    'hidden_values_searched_in_accounts_payloads_and_program_logs': searched, 'hidden_values_found_in_the_clear': 0,
    'program_log_forms': len(FORMS), 'program_log_lines_of_revision_3': len(own), 'program_log_lines_outside_those_forms': 0,
    'public_after_each_operation': 'actor, operation, slot, version, share balance, share supply, key commitment, nonce, ciphertext',
    'pool_final': {'version': 7, 'share_supply': 0, 'reserve_anchors': 'zero'}, 'leaves': 30, 'root_history': 17, 'nullifier_records': 18,
    'pool_account_bytes': P_LEN, 'custody_unchanged_by_pool_operations': True, 'nullifier_addresses_prefunded': False,
    'lamports_spent': {'founder': cost[0] - POSITION_RENT, 'trader': cost[1] - POSITION_RENT, 'tree_fee_per_operation': FEE, 'pool_state_rent': POOL_RENT},
    'compute_units_max': max(s['compute_units'] for s in summary), 'compute_unit_limit': 1_400_000,
    'program_sha256': hashlib.sha256((c / 'sbf/ghost_atomic_cpi_gate.so').read_bytes()).hexdigest(),
    'program_source_sha256': hashlib.sha256((c / 'program/src/lib.rs').read_bytes()).hexdigest(),
    'verifying_key_sha256': hashlib.sha256((c / 'verifier/verifying_key.solana.bin').read_bytes()).hexdigest(), 'verifying_key_setup': 'seeded',
    'failed_instruction_rollback': 'NOT_SHOWN_BY_MOLLUSK', 'signatures': 'NOT_VERIFIED_BY_MOLLUSK',
    'signed_ledger_for_revision_3': 'NOT_EXECUTED', 'key_holder_recovery_on_a_ledger': 'NOT_EXECUTED', 'independent_audit': 'NOT_PERFORMED'}
(e / 'gate-status.json').write_text(json.dumps(status, indent=2) + '\n')
print('GHOST V46D3 SNAPSHOT RECONCILIATION MATCHED -- LOCAL CHECKER ONLY')
V46D3_CHECK_PY
(cd "$C" && sha256sum AUTHORIZATION.md CHECKPOINT.md REVISION-3.md spp.so token.so check.py program/{Cargo.toml,Cargo.lock,src/lib.rs} verifier/{Cargo.toml,src/lib.rs,verifying_key.solana.bin} host/{Cargo.toml,Cargo.lock,tests/amm_lifecycle.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} fixtures/* > evidence/sources.sha256)
for pin in '7784646aeacf8922be819c7321a3173f4d5e72da3a8fb6ce3df4a3056c418e55  program/src/lib.rs' 'aec7bbf4a8e28116ebb1e4d69b0b2b3a0b55c36b9328b705c0b5c08c8a2a86bc  host/tests/amm_lifecycle.rs' '09cc71cd9e57dbd0765e09a16fd53e0193e46f080637a578107059fc65b7bb10  check.py' 'b4697b624903d34a373a860fc2bb0f25b7ef60502e9e6f24072bfbb3526a7ad0  verifier/src/lib.rs' '4e12c40fc1e6bffe79c06c971cdfab5817042ebf3c1d41d13b1a6d8fdf4fdbf2  verifier/Cargo.toml' '93ec78f001ea741de2d11153e7af10d7407653cafdf9532bb1b8ee35cc7648d4  program/Cargo.toml' '2a00ed52408ded7428fd99de8aafe10ca03cdbd8cb8418ec8c4120cd2679ab3c  program/Cargo.lock' '828580368caa866bb7efb3496156eb659cdc20a20791b27a08c816572c7ab05b  CHECKPOINT.md' 'af348c16c4e2f40ed462977f50e2e491dabf6376e0f7d2f76d62a843328dcab5  REVISION-3.md'; do
  grep -Fxq "$pin" "$C/evidence/sources.sha256" || { echo "A source in the candidate is not the one this script pins (${pin##* }); the script file is damaged, or the exported verifier crate or the V46C2 program manifests differ." >&2; exit 1; }
done
[[ $(find "$C/fixtures" -type f | wc -l) == 33 ]]
RUSTUP_DIR=$(realpath "${RUSTUP_HOME:-$HOME/.rustup}")
# Same build environment as the earlier gates; everything is offline.
local_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb CARGO_NET_OFFLINE=true "$@"; }
local_run rustc --version | grep -E '^rustc 1\.98\.1([[:space:]]|$)'
# Phase 1: build revision 3 for SBF, exactly as V46C2 built revision 1. The build tool exits 0 on a stack frame
# overflow, so its log is checked for one.
(cd "$C/program" && local_run env CARGO_TARGET_DIR="$W/program/target" cargo build-sbf --tools-version v1.54 --sbf-out-dir "$C/sbf" -- --locked --offline --features local-insecure-test-only </dev/null) 2>&1 | tee "$C/evidence/build-sbf.txt"
[[ -s "$C/sbf/ghost_atomic_cpi_gate.so" ]]
if grep -Eq 'overflows the maximum allowed frame space|overwrites values in the frame' "$C/evidence/build-sbf.txt"; then echo 'The SBF build reports a stack frame overflow; see evidence/build-sbf.txt.' >&2; exit 1; fi
# The build tool also writes a random keypair file. The program id is a fixed byte pattern, never that key.
rm -f "$C/sbf/"*-keypair.json
grep -aFq 'GHOST_V46D_CHECKPOINT_WRITTEN' "$C/sbf/ghost_atomic_cpi_gate.so"
if grep -aFq 'GHOST_V46D_OPENING_ACCEPTED' "$C/sbf/ghost_atomic_cpi_gate.so"; then echo 'The ELF contains the public-opening step of revision 2.' >&2; exit 1; fi
for old in "$S/sbf/ghost_atomic_cpi_gate.so" "$R/sbf/ghost_atomic_cpi_gate.so" "$D/sbf/ghost_atomic_cpi_gate.so"; do
  if cmp -s "$C/sbf/ghost_atomic_cpi_gate.so" "$old"; then echo 'The build produced an earlier ELF, not revision 3.' >&2; exit 1; fi
done
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null && sha256sum sbf/ghost_atomic_cpi_gate.so > evidence/program.sha256)
# Phase 2: deposits, the seven staged operations, the reopening of the pool after each with the pool key, and every
# refusal, under Mollusk. The complete log, with both programs' own log lines, goes to evidence/runtime.txt; the
# terminal shows it without the per-instruction lines.
(cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" GHOST_V46D3_OUT="$C" cargo test --release --locked --offline --test amm_lifecycle settled_lifecycle -- --exact --nocapture --test-threads=1 </dev/null) 2>&1 | tee "$C/evidence/runtime.txt" | grep --line-buffered -Ev '^\[[^]]*(DEBUG|TRACE) '
grep -Eq '^GHOST V46D3 LIFECYCLE SETTLED operations=7 refused=97 deposits=10 leaves=30 history=17 nullifier_records=18 pool_version=7 shares=0 checkpoints_reopened=7$' "$C/evidence/runtime.txt"
# Phase 3: separate reconciliation with its own Poseidon, its own decryption and its own search for hidden values,
# then reseal the baselines.
py -u "$C/check.py" "$C" | tee "$C/evidence/postcheck.txt"
grep -Fxq 'GHOST V46D3 SNAPSHOT RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' "$C/evidence/postcheck.txt"
verify
cmp "$C/spp.so" "$P/spp.so"; cmp "$C/token.so" "$P/token.so"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null && sha256sum -c evidence/program.sha256 >/dev/null)
(cd "$C" && { sha256sum DO_NOT_DEPLOY.txt AUTHORIZATION.md CHECKPOINT.md REVISION-3.md spp.so token.so check.py sbf/ghost_atomic_cpi_gate.so program/{Cargo.toml,Cargo.lock,src/lib.rs} verifier/{Cargo.toml,src/lib.rs,verifying_key.solana.bin} host/{Cargo.toml,Cargo.lock,tests/amm_lifecycle.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs}; find fixtures snapshots evidence -type f ! -name v46d3-results.sha256 -print0 | sort -z | xargs -0 sha256sum; } > evidence/v46d3-results.sha256 && sha256sum -c evidence/v46d3-results.sha256 >/dev/null)
printf '\nGHOST V46D3 PRIVATE CHECKPOINT PROGRAM PASSED -- MOLLUSK ONLY, SEEDED TEST KEY.\nCandidate: %s\nEvidence: %s/evidence/v46d3-results.sha256\nRead %s/REVISION-3.md: section 3 says what this run shows, section 4 what it does not. The rule is CHECKPOINT.md, unchanged from V46D2.\nRevision 3 on a signed ledger, key-holder recovery from ledger history and production remain OPEN. Never deploy.\n' "$C" "$C" "$C"
