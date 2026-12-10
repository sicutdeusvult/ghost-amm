#!/usr/bin/env bash
# V47A: the launch profile of the launchpad (GHOST Markets V41: fixed supply, a curve with a virtual quote, fee tiers,
# the creator's fifth, graduation with a burn, fee claims) as a relation of the private pool. Proof feasibility, as
# V46D2 was for the liquidity pool: this gate writes the relation, runs the launchpad's own arithmetic next to it
# (two files of the launchpad's repository, byte for byte, with their own tests), proves three markets of 17
# transitions and six transitions exactly at a limit with a seeded test key, has the circuit tool refuse 154 bad
# witnesses at the rule each one breaks, and checks all of it again with a separate checker. LAUNCH.md says what is public, where the fees are, what a program
# must still do and who holds the pool key. No GHOST program exists for this relation, nothing signs for a pool
# address, no shielded pool proof is made and nothing is settled. Needs the sealed xark binary; no prover, no
# validator. Synthetic keys and a seeded verifying key. No real keys/funds, public RPC or deployment.
set -euo pipefail
umask 077
unset PYTHONOPTIMIZE PYTHONPATH PYTHONHOME
export LC_ALL=C
[[ $# == 2 ]] || { echo 'Usage: script <workspace> <passed V46E1>' >&2; exit 2; }
W=$(realpath -e "$1"); M=$(realpath -e "$2")
[[ "$W" == "$(realpath "$HOME")"/ghost-amm-atomic-cpi.* && "$(dirname "$M")" == "$W" && "$(basename "$M")" == private-funding-v46e1.* ]] || { echo 'Arguments must be the atomic-CPI workspace and the passed V46E1 candidate inside it.' >&2; exit 2; }
for t in python3 cargo rustup sha256sum realpath cmp; do command -v "$t" >/dev/null || { echo "Missing required tool: $t" >&2; exit 1; }; done
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]]
[[ -s "$M/evidence/prior-paths.txt" ]] || { echo 'The V46E1 candidate has no evidence/prior-paths.txt.' >&2; exit 1; }
{ read -r P && read -r B && read -r S && read -r T && read -r U && read -r R && read -r G && read -r D && read -r E && read -r F && read -r H && read -r L; } < "$M/evidence/prior-paths.txt" || { echo 'evidence/prior-paths.txt of the V46E1 candidate does not list twelve earlier candidates. No candidate created.' >&2; exit 1; }
P=$(realpath -e "$P"); B=$(realpath -e "$B"); S=$(realpath -e "$S"); T=$(realpath -e "$T"); U=$(realpath -e "$U"); R=$(realpath -e "$R"); G=$(realpath -e "$G"); D=$(realpath -e "$D"); E=$(realpath -e "$E"); F=$(realpath -e "$F"); H=$(realpath -e "$H"); L=$(realpath -e "$L")
[[ "$(dirname "$P")" == "$W" && "$(basename "$P")" == master-regression-v45-fix1.* && "$(dirname "$B")" == "$W" && "$(basename "$B")" == native-reserve-v46b1.* && "$(dirname "$S")" == "$W" && "$(basename "$S")" == native-reserve-v46b2.* && "$(dirname "$T")" == "$W" && "$(basename "$T")" == signed-settlement-v46b3-fix1.* && "$(dirname "$U")" == "$W" && "$(basename "$U")" == default-ring-proofs-v46c1.* && "$(dirname "$R")" == "$W" && "$(basename "$R")" == default-ring-program-v46c2.* && "$(dirname "$G")" == "$W" && "$(basename "$G")" == signed-lifecycle-v46c3.* && "$(dirname "$D")" == "$W" && "$(basename "$D")" == reserve-checkpoint-v46d1.* && "$(dirname "$E")" == "$W" && "$(basename "$E")" == private-checkpoint-v46d2.* && "$(dirname "$F")" == "$W" && "$(basename "$F")" == private-checkpoint-program-v46d3.* && "$(dirname "$H")" == "$W" && "$(basename "$H")" == signed-recovery-v46d4.* && "$(dirname "$L")" == "$W" && "$(basename "$L")" == live-proofs-v46d5.* ]] || { echo 'evidence/prior-paths.txt of the V46E1 candidate does not name the twelve earlier candidates of this workspace. No candidate created.' >&2; exit 1; }
py(){ python3 -I -B "$@"; }
verify(){
  py - "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" "$H" "$L" "$M" <<'V47A_BASELINE'
import hashlib,json,re,sys
from pathlib import Path
p,b,s,t,u,r,g,v46d1,v46d2,v46d3,v46d4,v46d5,v46e1=map(Path,sys.argv[1:]); sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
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
print('GHOST V47A SEALED V46E1, V46D5, V46D4, V46D3, V46D2, V46D1, V46C3, V46C2, V46C1, V46B3 FIX1, B2, B1 AND V45 BASELINE MATCHED')
V47A_BASELINE
}
verify
# The circuit tool is the xark 0.3.1 binary V46C1 used and every gate since has sealed. Nothing is installed.
XARK="$M/tools/xark"
[[ -f "$XARK" && -x "$XARK" ]] || { echo "The sealed xark binary is missing or not executable: $XARK. No candidate created." >&2; exit 1; }
"$XARK" --version | grep -E '^xark 0\.3\.1([[:space:]]|$)' >/dev/null || { echo "This gate needs xark 0.3.1; $XARK reports: $("$XARK" --version 2>&1 | head -n 1). No candidate created." >&2; exit 1; }
C=$(mktemp -d "$W/launch-profile-v47a.XXXXXX")
trap 'rc=$?; echo "V47A stopped at line $LINENO (exit $rc); candidate preserved: $C" >&2' ERR
printf '\nGHOST V47A candidate: %s\n' "$C"
mkdir -p "$C"/{host/tests,circuit/src,launchpad/crates/market-math/src,launchpad/reference,evidence/negative,proofs,export,refused,tools}
cp "$M/host/"{Cargo.toml,Cargo.lock} "$C/host/"
cp "$M/circuit/"{Cargo.toml,Cargo.lock,rust-toolchain.toml} "$C/circuit/"
cp -L "$XARK" "$C/tools/xark"; chmod 700 "$C/tools/xark"; XARK="$C/tools/xark"; "$XARK" --version > "$C/evidence/xark-version.txt"
printf '%s\n' "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" "$H" "$L" "$M" > "$C/evidence/prior-paths.txt"
cat > "$C/DO_NOT_DEPLOY.txt" <<'NOTICE'
TEST ONLY. The launch profile of the launchpad's public program (GHOST Markets V41) written as a relation of the private pool, and proven with a seeded Groth16 key that anyone can forge, over synthetic notes of publicly known test keys and three synthetic mints. launchpad/ holds two files of the owner's own repository, byte for byte, used to compare the arithmetic. The pool keys of this candidate are in fixtures/pool-keys.txt and are derived from fixed labels: they hide nothing; fixtures/*.json are the private witnesses of this test. No program exists for this relation: nothing checks who signs, nothing mints or burns, nothing was sent to a ledger, and no shielded pool proof was made. Reserves, fees and sizes are hidden from the public only, not from a holder of the pool key, and who acts is public (LAUNCH.md, section 4). No independent review has looked at this relation. Never deploy it, never use it with real keys or funds, and do not publish fixtures, witnesses or keys from this directory.
NOTICE
cat > "$C/LAUNCH.md" <<'V47A_NOTES'
# V47A: the launchpad's mechanics as a relation of the private pool

TEST ONLY. Synthetic keys and assets, a seeded verifying key. No program, no shielded pool proof, no ledger.
Read sections 4, 7 and 8 before quoting this.

This file describes a run that ended with the PASSED line and `evidence/v47a-results.sha256`. The gate writes it
before anything is proven: in a candidate of a stopped run it describes what was intended, not what happened.

You asked that the launchpad launch tokens on the private pool "on the same mechanics", with the fees of the
creator and of the platform always in it. This gate takes those mechanics from your own program, GHOST Markets
V41, and proves them as a relation of the private pool: the same numbers to the unit, with the reserves and both
fee ledgers as private state. It is the step V46D2 was for the liquidity pool: proof feasibility, before a program.

## 1. What ran

- **The profile.** Read from `protocol/ghost-markets-v41` of the archive you uploaded: the arithmetic from
  `crates/market-math/src/lib.rs`, the rules the program adds from `programs/ghost-markets/src/lib.rs`, the
  published numbers from `docs/GHOST-V41-release-review.md`. Section 2 lists every rule and where it is from.
- **Your arithmetic, unchanged.** The gate carries `market-math/src/lib.rs` and its `lifecycle-vectors.csv` byte for
  byte (`launchpad/` in the candidate, pinned by hash) and compiles them next to the relation. Their own 13 tests
  run first. Then every transition of this gate is computed by `swap_native`, `graduate` and `native_fee_split`
  and must come out the same as what the relation is given.
- **Three markets, one per fee tier, 17 transitions.** At 3%: open, two buys, a sell, a claim of the creator, the
  buy that completes the curve exactly, graduation, a buy in the pool that takes reserve and unpaid fees to the
  25 SOL cap exactly, a sell in the pool, a claim of the platform, a claim of the creator. At 2% and at 4%: open, a
  buy of exactly half the supply, and the sale of all of it, which empties the real quote reserve.
- **Proofs.** Each of the 17 is proven and verified by the circuit tool under a seeded test key, and exported as
  the 1,440 bytes a program would be given (256 of proof, 37 public fields). Six more transitions, each exactly
  on the limit of a rule, are proven and verified as well (section 6).
- **Refusals.** 154 witnesses the relation must refuse, each aimed at one rule. For each,
  the native run records the line of the relation that refuses it, the test requires that line to be the rule
  that was broken, and the circuit tool, asked to prove it, refuses and names the same place (section 6).
- **A separate checker** (`check.py`, own integer arithmetic, own Poseidon) computes the three markets a third
  time, opens every checkpoint with the pool key, and follows the supply and the lamports through every step.

Nothing was sent anywhere. No shielded pool proof was made; your prover is not needed for this gate.

## 2. The mechanics, and where each is from

| Rule of V41 | From | Here |
|---|---|---|
| 1,000,000 tokens, six decimals, all in the market, none for the creator | `create_market` | the opening state |
| Constant product over the real quote plus 3.5 SOL virtual, rounded down | `swap_native` | same |
| Fee of 2%, 3% or 4%, fixed per token, in SOL, rounded up | `swap_native` | same |
| ... taken from the payment on a buy, from the proceeds on a sell | `swap_native` | same |
| On the curve a fifth of each fee, rounded down, is the creator's | `native_fee_split` | same |
| ... and the rest is the platform's; after graduation all of it is | `native_fee_split` | same |
| No buy takes the reserve past 12.040270268 SOL; reaching it makes ready | `swap` | same |
| Nothing trades while a market is ready | `swap_native` | same |
| No buy takes reserve plus unpaid fees above 25 SOL | `swap` | same |
| The curve keeps at least 1,000 base units | `swap_native` | same |
| A sell may take the last real quote on the curve, never in the pool | `swap_native` | same |
| A trade names the least it accepts, at least 1 | `swap_native` | same |
| Graduation, by anybody: the pool keeps base x quote / (quote + 3.5 SOL) | `graduate` | same |
| ... and the rest of the base is burned | `graduate` | set aside; amount public |
| Liquidity is locked for good | the LP lock | no LP shares exist |
| Creator and platform claim all they are owed, whenever they like | `claim_fees` | same |
| A request names the version it expects and a deadline | `guard` | version; slot window |
| Name (32), symbol (10, A-Z 0-9), metadata link (200) | `create_market` | section 7 |
| A pause stops entries, never sells, graduation or claims | the program | section 7 |

"Same" means the same rule; for the 17 transitions of this run the results are equal to the unit (section 6).
"Slot window": a transition names a first and a last slot, at most 32 apart. "No LP shares": the relation has no
operation that removes liquidity.

What differs, in full:

- **Where the numbers live.** Both reserves and both fee ledgers are private state. Every transition publishes
  them encrypted under the pool key, by the rule of CHECKPOINT.md (V46D2): same key schedule, same pad, same
  commitments. The assets are notes of the shielded pool: two reserve notes owned by the pool address, and the
  note the actor pays with or is paid.
- **One lamport.** Creation puts one lamport into the quote reserve note and it never leaves, so the note exists
  from the first state on and while the reserve and both ledgers are zero. It is nobody's.
- **Versions.** Here every transition moves the version, claims too, because the checkpoint and the key move.
- **The same wallet as creator and platform** claims both ledgers in one call in V41, in two operations here.
- **The number V41 calls locked LP** (the square root at graduation) has no counterpart: nothing could redeem it.
  With the upgrade authority of a program this is a statement about the code, not a guarantee, as your own
  release review says of V41.

The numbers your release review publishes for one buy that takes a fresh market exactly to graduation come out of
the relation's arithmetic, of your crate and of the checker alike:

| Fee | Paid | Fee taken | Reserve |
|---|---|---|---|
| 2% | 12.285990070 SOL | 0.245719802 SOL | 12.040270268 SOL |
| 3% | 12.412649761 SOL | 0.372379493 SOL | 12.040270268 SOL |
| 4% | 12.541948196 SOL | 0.501677928 SOL | 12.040270268 SOL |

Graduation then burns 50,724.637681 tokens and 949,275.362319 remain. One lamport more is refused. (In the 3%
market of this run, which has a sell on the way, the burn is ten base units larger: rounding, as your review notes.)

## 3. What a transition proves

One relation, six operations: open, buy, sell, graduate, claim of the platform, claim of the creator.
37 public fields:

- the market: pool address, base mint, application id, fee tier, creator, platform;
- the hash of the state before and of the state after (reserves, both ledgers, phase, version, a salt, the key);
- who acts, the phase before and after, the operation, the version and a slot window, a hash of the request;
- the two reserve notes spent and the two created, and the private transaction hash of the shielded pool
  transaction that moves them;
- the commitment of the pool key before and after, and seven encrypted elements: the state after and what a
  key holder needs to spend the new reserve notes;
- what graduation sets aside to burn (zero otherwise).

It proves that the state after follows from the state before by the rules of section 2; that the notes moved are
exactly those amounts, owned by exactly those parties, plain token notes and nothing else; and that the
checkpoint holds the state the hash commits to. The note shapes are fixed: open 2 to 2, a trade 3 to 3, graduation
and claims 2 to 3. Your prover made all three proof shapes they need (2x2, 3x4, 2x4) in V46E1.

The quote reserve note always holds the reserve, both ledgers and the one lamport. Fees are owed out of that
note; they are never part of what the curve prices.

## 4. What is public, what is hidden, and from whom

Use the words of your own `docs/PRIVACY_MODEL.md`: confidential, not anonymous.

**To anybody.**
- That a market exists, and everything of its creation: mint, name, symbol, picture, description, links, creator,
  platform, fee tier, and the whole supply going to the pool address.
- Every transition: who acts, which operation it is, and when. So: who created, who bought, who sold, who claimed,
  how often. Not how much.
- The moment a market is ready: its reserve is then 12.040270268 SOL exactly. The moment it graduates, and what
  is burned; with the profile that gives the base reserve too. At those two moments both reserves are known
  (the base to within rounding); the fee ledgers are not.
- What wallets put into the shielded pool and take out of it, as V46E1 showed (FUNDING.md, section 3).

**To nobody without the pool key.** The size of any trade; the reserves in between; the price; what fees have
accrued, and how much a claim took. A hidden size means a hidden price: nobody without the key can draw a chart.
Somebody has to publish one, and how fine it is decides how much of the sizes it gives back (section 8).

**To a holder of the pool key.** Both reserves and both ledgers after every transition, and so every size with
the wallet that signed it. A key opens its own state and every later one, never an earlier one.

**What can still be worked out.** The direction of every trade is public, so the number of buys and sells is. The
buy that makes a market ready is known to have brought the reserve to the graduation amount. A wallet that takes
all it has out of the shielded pool shows its net result. A claim's amount shows when the claimant withdraws it.

The checker searches what the 17 transitions would publish for 262 values that must stay hidden (reserves,
ledgers, amounts, outputs, fees, salts, keys, blindings) and finds none in the clear. That is a search of bytes,
not a proof that nothing can be inferred.

## 5. Fees: the creator, the platform, and "taxes"

- **Who.** The creator and the platform's treasury are two addresses fixed when the market is created. They are
  public fields of every proof of that market and part of every state hash: no transition can name others.
- **How much.** The fee tier is fixed the same way. The relation refuses any other rate, a fee one lamport short
  or long, a creator's part one lamport more or less, and a fee that is kept in the reserve or owed to nobody.
- **Where.** In the quote reserve note, as two ledgers of the private state. A trade can only add to them,
  graduation cannot touch them, and a claim of one cannot take the other.
- **Claiming.** The one who is owed asks; a shielded note of the whole ledger is paid; the ledger is zero after.
  Refused: a claim by anybody else, of more, of less, of nothing, of the other ledger, in the base asset, to
  another wallet, or one that moves a reserve. A claim of a single lamport is accepted.
- **In this run.** At 3%: 1.423895629 SOL of fees on six trades; 0.099637370 SOL to the creator (a fifth of the
  fees of the four trades on the curve), 1.324258259 SOL to the platform; all of it claimed, nothing left owed.
  At 2% and 4% the fees stay owed in the note after the reserve is empty: they do not leave with the last seller.
- **"Taxes".** Your V41 has none: the word does not occur in the archive, and the only charge on a trade is the
  fee tier with the split above. That is what is built. If you mean something else - another split, different
  rates for buys and sells, a share for a third address - say what, and it becomes a field of the market. One
  limit you should know: a charge on transfers between wallets cannot be enforced. Notes in the shielded pool
  move without the pool's program. Only trades can be charged.

To claim, one must be able to read the pool: both the creator and the platform need the pool key, or somebody who
has it must prove for them (sections 7 and 8).

## 6. What is checked

- Your crate's own 13 tests, in this build.
- 17 transitions: equal to your crate's result; accepted by the relation run natively; proven and verified by
  the circuit tool; equal to the checker's own computation, number by number.
- Every checkpoint decrypted twice (Rust, Python) with the key of its state, and accepted only if it opens the
  proven state hash and both reserve notes; four wrong keys refused for each. The reserve notes recovered that
  way are the ones the next transition spends.
- Every note commitment, private transaction hash, state hash and intent recomputed by the checker.
- The supply and the lamports after every step: reserve, notes held and base set aside add up to the supply;
  payments equal reserve, ledgers, proceeds and claims.
- 154 refused witnesses. The relation states a constraint on 104 lines; 96 of them are the first line some
  refused witness fails. The other 8 can never be first, and `evidence/gate-status.json` says why for each. The
  circuit tool names the same line for the 100 refusals inside the body of the relation, and for the other 54
  the call of the helper they are in.
- Which of those lines the witnesses show to be needed. This was surveyed once on these sources before delivery
  and is not repeated by the gate (it takes 96 builds): with the constraints of one line taken out, does the
  relation accept a witness it refused there? For 86 of the 96 lines it does. For the other 10 - all of them
  range checks - a later line refuses the same witnesses, so these witnesses do not show that the line is needed.
- Limits, from both sides. Met exactly inside the three markets: a least output equal to the output; the
  graduation reserve; the cap; the last lamport of a curve's real reserve; a window that ends 32 slots after it
  starts. Met exactly by six further transitions, proven too: a payment of two lamports; a sale that pays one
  lamport; a buy that leaves the curve its floor of 1,000 units; a buy that stops one lamport before graduation;
  graduation from that floor; a claim of one lamport. Each has a refused neighbour one unit further. Three of the
  six start from a state no market of this run reaches; the witness names it, and nothing else is assumed of it.

## 7. What this gate does not do

There is no program for this relation. Until there is one, a proof binds numbers and notes; nothing on a ledger
checks who signed, in what order, or when. What the program (V47B) must do, beyond what revision 3 already does
for the liquidity pool (store the state hash, the reserve notes, the key commitment and the checkpoint; compare
them; check the window; sign for the pool address only with a valid proof):

1. **Creation.** Make the mint with the fixed supply and give up the mint authority; record name, symbol and
   metadata link; deposit the whole supply and one lamport into the shielded pool for the pool address. Creation
   and opening are two transactions: the opening proof needs the positions the deposits got.
2. **Who may open.** The relation does not say. Whoever opens chooses the first pool key. If anybody could, a
   stranger could open your market under a key only the stranger has. My proposal: the creator signs, and the
   platform signs too, after checking the key it was given against the commitment in the proof. Then the platform
   holds the key of every market from the first state on, which it needs anyway to claim its fees.
3. **The actor signs.** For a claim that is the creator or the treasury.
4. **The burn.** Take the note graduation set aside out of the shielded pool and burn it; record the amount.
5. **A pause that never stops sells, graduation or claims** (V14A, finding R01).

Also not here: shielded pool proofs and a ledger run for this relation (V47C); the recovery tool, which reads the
checkpoint of the liquidity pool and must learn this one; any market data; any front end. The verifying key is
seeded and anyone can forge proofs under it. No independent review has looked at this relation.

## 8. Who holds the pool key when anybody may trade

To prove a transition one must know the state, and that takes the pool key. V46 rehearsed a pool whose users hold
the key. A launchpad where anybody creates and anybody trades has three ways to go:

- **(a) Everybody has the key.** Published at creation. Simple, needs nobody's permission - and the state is then
  public to whoever looks. That is not the private pool state you chose.
- **(b) A known group has it.** What V46 and this gate rehearse. Members prove their own trades and see every
  size; a newcomer must be given the key; nobody can be removed. A private launch among invited wallets.
- **(c) A service has it and proves for everybody.** Users hold no key. The public and other users learn no size.
  The service sees everything. The platform is the natural one: it needs every market's key anyway, to claim.

For "anybody launches, anybody trades" with private pool state, (c) is the one that fits. What it takes:

- **Orders instead of proofs.** A wallet makes a shielded transaction of its own, which needs no pool key: a note
  owned by the pool address that carries the order - buy or sell, the least it accepts, where to pay, until when.
  The service spends that note in a transition, and the relation checks the terms. If the service does not, the
  wallet takes the note back after the deadline, by a path that needs no pool key.
- **What that hides, and what it does not.** On the Default Ring a transfer shows its sender and its recipient
  (the visibility table in your `docs/PRIVACY_MODEL.md`). An order is a transfer to the pool address of a market,
  so which wallet trades on which market stays public. Whether it buys or sells can become hidden, because the
  asset and the amount of the order note are. Hiding who takes a Ring that does; your document says none was
  open for general use on mainnet when it was written.
- **A revision of the relation at its edges** (the third input becomes an order note, the public actor goes, a
  way to cancel is added), a program for it, and the service. The state machine, the curve, the fees and the
  checkpoint stay exactly as proven here.

Its costs, plainly:

- **The service sees every size, with the address that is paid.** Confidential toward the public, not toward
  the platform.
- **The service orders the trades.** It cannot misprice one: the relation prices every transition from the
  committed state. It can put a trade of its own before yours and another after. The fee does not deter the
  platform from that: most of every fee is paid to the platform. What bounds your loss is the least you said
  you accept, and nothing else.
- **If the service stops, nobody trades and nobody sells.** Orders come back. Tokens already bought have no price
  without the state. Finding R01 says exits must not depend on administration. Every way to meet it means
  somebody else can open the pool: independent holders of the keys, arranged in advance. A silent holder cannot
  be forced. This is a trust assumption and has to be written down as one.
- **One proof after another per market.** A transition needs the state before it. How many trades a minute a
  market takes is what your prover's seconds per proof allow (V46E1 recorded them: `proofs[].seconds`), unless
  several orders go into one transition - a further relation.
- **The price is what the service publishes.** A price after every trade gives the sizes back to anybody who
  knows the curve. A price every so many seconds or trades hides single sizes whenever several trades fall into
  one step, and shows the net. Your sentence - nobody will understand how much was bought and sold, but the
  state at the end - describes this kind of publication. How coarse it is, is a product decision.

What I do unless you say otherwise: go on with (b) on the launch profile - the program, then the ledger -
because every part of it is also a part of (c); and build (c) as the next revision once you confirm it.

## 9. From here to the launchpad

1. **V47B** - the program for this relation, under Mollusk: section 7, points 1 to 5.
2. **V47C** - a launch on a local ledger: creation, private funding as in V46E1, trades, graduation with the real
   burn, claims, every proof made during the run, your prover for the shielded pool proofs.
3. **V47D** - the key holder's side: orders, cancelling, the published price. After your decision on section 8.
4. **The launchpad itself**, last, when the protocol under it is final. In the tree you uploaded that means:
   creation goes to the private program (name, symbol, picture, description and links stay what they are: public
   metadata); the token page takes price, market value and progress from the key holder's service instead of
   from an account anybody can read; buying and selling go through the wallet's shielded notes; the Meteora and
   public native rails and every listing except $PRV are removed; fee pages show the creator's and the platform's
   ledgers to those who may read them; the documentation says what section 4 says. The wallet code there is on
   version 0.9.0-alpha of the shielded pool SDK; the gates pin 0.10.0.
5. **$PRV** stays what it is: a public token with a public pool. Nothing here can make its history private.
   What "platform token" should mean inside the new system is yours to say (section 10).

The independent audit (V14F) and the ceremony come after the relations are frozen, and neither I nor a local test
can stand in for them. Every relation is its own object to audit: the liquidity pool (V46), this one, and the
order revision if you choose (c). Fewer is cheaper. Decide before the freeze which of them the product needs.

Do not deploy any of this. No real funds, no real keys.

## 10. Decisions for the project owner

1. **Who holds the pool key in a public launch**: (a), (b) or (c) of section 8. Default: (b) now, (c) next.
2. **If (c)**: who runs the service; who else holds the keys for the day it stops; how coarse the published
   price is.
3. **Who may open a market**: the creator alone, or the creator and the platform together (my proposal).
4. **"Taxes"**: confirm the fee tier and its split as built, or say what else you mean (section 5).
5. **The profile**: 3.5 SOL virtual, 12.040270268 SOL to graduate, the 25 SOL cap, three tiers - all taken from
   V41 as they are. Your program calls the cap a proposed bound for new markets. Keep it?
6. **$PRV**: listed as it is and nothing more; or also what part of the platform's fees is spent on; or a pool of
   its own on the private side. None of these is built.
7. **Which relations go to audit** (section 9).
8. Still open from before: CHECKPOINT.md section 8 (V46D2), and FUNDING.md section 7 (V46E1).
V47A_NOTES
# Two files of the launchpad's own repository, byte for byte: protocol/ghost-markets-v41/crates/market-math/src/lib.rs
# and protocol/ghost-markets-v41/reference/lifecycle-vectors.csv. The pins below are their SHA-256 there.
cat > "$C/launchpad/crates/market-math/src/lib.rs" <<'V47A_LAUNCHPAD_MATH'
//! Public market quote arithmetic. No Solana instruction processor or fund movement.
//! Fee is rounded up and retained in the input reserve; output is rounded down.
#![forbid(unsafe_code)]

const BPS: u128 = 10_000;

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct QuoteInput {
    pub reserve_in: u64,
    pub reserve_out: u64,
    pub virtual_in: u64,
    pub virtual_out: u64,
    pub amount_in: u64,
    pub fee_bps: u64,
    pub minimum_out: u64,
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Quote {
    pub amount_in: u64,
    pub fee: u64,
    pub net: u64,
    pub amount_out: u64,
    pub next_reserve_in: u64,
    pub next_reserve_out: u64,
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum QuoteError {
    InvalidInput,
    InvalidFee,
    Overflow,
    FeeConsumesInput,
    MinimumOutput,
    InsufficientRealReserve,
    Invariant,
}

pub fn quote_exact_in(i: QuoteInput) -> Result<Quote, QuoteError> {
    quote_exact_in_inner(i, false)
}

fn quote_exact_in_inner(i: QuoteInput, allow_empty_real_out: bool) -> Result<Quote, QuoteError> {
    if i.amount_in == 0 || i.reserve_out == 0 || i.minimum_out == 0 {
        return Err(QuoteError::InvalidInput);
    }
    if u128::from(i.fee_bps) >= BPS {
        return Err(QuoteError::InvalidFee);
    }
    let x = i.reserve_in.checked_add(i.virtual_in).ok_or(QuoteError::Overflow)?;
    let y = i.reserve_out.checked_add(i.virtual_out).ok_or(QuoteError::Overflow)?;
    if x == 0 {
        return Err(QuoteError::InvalidInput);
    }
    // u64 * fee_bps < u128::MAX. Products of two u64 values fit in u128.
    let fee = u64::try_from((u128::from(i.amount_in) * u128::from(i.fee_bps) + BPS - 1) / BPS)
        .map_err(|_| QuoteError::Overflow)?;
    let net = i.amount_in.checked_sub(fee).ok_or(QuoteError::Overflow)?;
    if net == 0 {
        return Err(QuoteError::FeeConsumesInput);
    }
    let denominator = x.checked_add(net).ok_or(QuoteError::Overflow)?;
    let amount_out = u64::try_from(u128::from(y) * u128::from(net) / u128::from(denominator))
        .map_err(|_| QuoteError::Overflow)?;
    if amount_out == 0 || amount_out < i.minimum_out {
        return Err(QuoteError::MinimumOutput);
    }
    if amount_out > i.reserve_out || (amount_out == i.reserve_out && !allow_empty_real_out) {
        return Err(QuoteError::InsufficientRealReserve);
    }
    let next_reserve_in = i.reserve_in.checked_add(i.amount_in).ok_or(QuoteError::Overflow)?;
    let next_reserve_out = i.reserve_out - amount_out;
    let next_x = next_reserve_in.checked_add(i.virtual_in).ok_or(QuoteError::Overflow)?;
    let next_y = next_reserve_out.checked_add(i.virtual_out).ok_or(QuoteError::Overflow)?;
    if u128::from(next_x) * u128::from(next_y) < u128::from(x) * u128::from(y) {
        return Err(QuoteError::Invariant);
    }
    Ok(Quote { amount_in: i.amount_in, fee, net, amount_out, next_reserve_in, next_reserve_out })
}

#[cfg(test)]
mod tests {
    use super::*;
    fn base() -> QuoteInput {
        QuoteInput { reserve_in: 1000, reserve_out: 1000, virtual_in: 0, virtual_out: 0, amount_in: 100, fee_bps: 0, minimum_out: 1 }
    }
    #[test]
    fn exact_input() {
        assert_eq!(quote_exact_in(base()), Ok(Quote { amount_in: 100, fee: 0, net: 100, amount_out: 90, next_reserve_in: 1100, next_reserve_out: 910 }));
    }
    #[test]
    fn fee_rounding() {
        assert_eq!(quote_exact_in(QuoteInput { fee_bps: 30, ..base() }), Ok(Quote { amount_in: 100, fee: 1, net: 99, amount_out: 90, next_reserve_in: 1100, next_reserve_out: 910 }));
    }
    #[test]
    fn reject_invalid_amounts_and_fee() {
        assert_eq!(quote_exact_in(QuoteInput { amount_in: 0, ..base() }), Err(QuoteError::InvalidInput));
        assert_eq!(quote_exact_in(QuoteInput { minimum_out: 0, ..base() }), Err(QuoteError::InvalidInput));
        assert_eq!(quote_exact_in(QuoteInput { fee_bps: 10_000, ..base() }), Err(QuoteError::InvalidFee));
        assert_eq!(quote_exact_in(QuoteInput { amount_in: 1, fee_bps: 1, ..base() }), Err(QuoteError::FeeConsumesInput));
    }
    #[test]
    fn reject_dust_and_slippage() {
        assert_eq!(quote_exact_in(QuoteInput { reserve_out: 1, amount_in: 1, ..base() }), Err(QuoteError::MinimumOutput));
        assert_eq!(quote_exact_in(QuoteInput { minimum_out: 91, ..base() }), Err(QuoteError::MinimumOutput));
    }
    #[test]
    fn virtual_reserves() {
        assert_eq!(quote_exact_in(QuoteInput { reserve_in: 100, reserve_out: 10, virtual_out: 1000, ..base() }), Err(QuoteError::InsufficientRealReserve));
        assert_eq!(quote_exact_in(QuoteInput { reserve_in: 0, ..base() }), Err(QuoteError::InvalidInput));
        assert_eq!(quote_exact_in(QuoteInput { reserve_in: 0, virtual_in: 1000, ..base() }).unwrap().amount_out, 90);
    }
    #[test]
    fn overflow() {
        assert_eq!(quote_exact_in(QuoteInput { reserve_in: u64::MAX, virtual_in: 1, ..base() }), Err(QuoteError::Overflow));
        assert_eq!(quote_exact_in(QuoteInput { reserve_in: u64::MAX-2, reserve_out: u64::MAX, amount_in: 3, fee_bps: 3334, ..base() }), Err(QuoteError::Overflow));
    }
    #[test]
    fn deterministic_properties() {
        let mut seed = 42u64;
        let mut rand = || { seed = (1664525 * seed + 1013904223) & 0xffffffff; seed };
        for _ in 0..10_000 {
            let x = 10_000 + rand() % 1_000_000;
            let y = 10_000 + rand() % 1_000_000;
            let input = 100 + rand() % 100_000;
            let fee_bps = rand() % 101;
            let q = quote_exact_in(QuoteInput { reserve_in: x, reserve_out: y, amount_in: input, fee_bps, ..base() }).unwrap();
            assert!(q.amount_out > 0 && q.amount_out < y);
            assert_eq!(q.net + q.fee, input);
            assert_eq!(q.next_reserve_in, x + input);
            assert_eq!(q.next_reserve_out, y - q.amount_out);
            assert!(u128::from(q.next_reserve_in) * u128::from(q.next_reserve_out) >= u128::from(x) * u128::from(y));
            assert_eq!(u128::from(q.amount_out), u128::from(y) * u128::from(q.net) / u128::from(x + q.net));
        }
    }
}

/// Candidate protocol constants. Amounts are integer token base units.
pub const MIN_CURVE_BASE: u64 = 1_000;
pub const MIN_VIRTUAL_QUOTE: u64 = 1_000;
pub const MAX_FEE_BPS: u16 = 100; // legacy generic reference
pub const NATIVE_FEE_TIERS: [u16; 3] = [200, 300, 400];
/// Curve: creator gets floor(20%); platform gets remainder. Graduated locked-only pool: platform gets all.
pub fn native_fee_split(phase: u8, fee: u64) -> Result<(u64,u64), MarketError> {
    let creator = match phase { CURVE => fee / 5, POOL => 0, _ => return Err(MarketError::WrongPhase) };
    Ok((fee - creator, creator))
}
pub const CURVE: u8 = 0;
pub const READY: u8 = 1;
pub const POOL: u8 = 2;

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum MarketError { InvalidConfig, WrongPhase, Overflow, InvalidAmount, Slippage, ReserveFloor, Stale, Expired, InvalidLiquidity, Quote(QuoteError) }
impl From<QuoteError> for MarketError { fn from(v: QuoteError) -> Self { Self::Quote(v) } }

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct MarketState {
    pub phase: u8,
    pub version: u64,
    pub base: u64,
    pub quote: u64,
    pub virtual_quote: u64,
    pub graduation_quote: u64,
    pub fee_bps: u16,
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct SwapResult { pub next: MarketState, pub amount_out: u64, pub fee: u64 }
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Graduation { pub next: MarketState, pub base_to_burn: u64, pub locked_lp: u64 }
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Liquidity { pub next: MarketState, pub base_amount: u64, pub quote_amount: u64, pub shares: u64 }

fn narrow(v: u128) -> Result<u64, MarketError> { u64::try_from(v).map_err(|_| MarketError::Overflow) }
fn mul_div(a: u64, b: u64, d: u64) -> Result<u64, MarketError> {
    if d == 0 { return Err(MarketError::InvalidAmount); }
    narrow(u128::from(a)*u128::from(b)/u128::from(d))
}
fn mul_div_ceil(a: u64, b: u64, d: u64) -> Result<u64, MarketError> {
    if d == 0 { return Err(MarketError::InvalidAmount); }
    let n = u128::from(a)*u128::from(b);
    let d = u128::from(d);
    narrow(n/d + if n%d == 0 { 0 } else { 1 })
}
/// floor sqrt via binary search with no overflowing multiply.
pub fn sqrt_u128(n: u128) -> u64 {
    let mut lo = 0u64;
    let mut hi = u64::MAX;
    while lo < hi {
        let mid = lo + (hi-lo)/2 + 1;
        if u128::from(mid)*u128::from(mid) <= n { lo = mid; } else { hi = mid-1; }
    }
    lo
}
impl MarketState {
    pub fn new(supply: u64, virtual_quote: u64, graduation_quote: u64, fee_bps: u16) -> Result<Self, MarketError> {
        if supply < MIN_CURVE_BASE*2 || virtual_quote < MIN_VIRTUAL_QUOTE || graduation_quote < virtual_quote || fee_bps > MAX_FEE_BPS || graduation_quote.checked_add(virtual_quote).is_none() { return Err(MarketError::InvalidConfig); }
        // Exclude configurations whose virtual-reserve ratio makes the graduation floor mathematically unreachable even before rounding/fees.
        let effective_at_target = u128::from(graduation_quote) + u128::from(virtual_quote);
        if u128::from(supply)*u128::from(virtual_quote) < u128::from(MIN_CURVE_BASE)*effective_at_target { return Err(MarketError::InvalidConfig); }
        Ok(Self { phase: CURVE, version: 0, base: supply, quote: 0, virtual_quote, graduation_quote, fee_bps })
    }
    pub fn new_native(supply: u64, virtual_quote: u64, graduation_quote: u64, fee_bps: u16) -> Result<Self, MarketError> {
        if !NATIVE_FEE_TIERS.contains(&fee_bps) { return Err(MarketError::InvalidConfig); }
        let mut s = Self::new(supply, virtual_quote, graduation_quote, 0)?;
        s.fee_bps = fee_bps; Ok(s)
    }
    /// WSOL-only fees. Buy fee is taken from gross quote input; sell fee is taken
    /// from gross quote output. Fees are liabilities, not AMM/curve principal.
    pub fn swap_native(&self, buy: bool, amount_in: u64, minimum_out: u64) -> Result<SwapResult, MarketError> {
        if self.phase != CURVE && self.phase != POOL { return Err(MarketError::WrongPhase); }
        if !NATIVE_FEE_TIERS.contains(&self.fee_bps) || minimum_out == 0 { return Err(MarketError::InvalidConfig); }
        let v = if self.phase == CURVE { self.virtual_quote } else { 0 };
        let mut next = *self;
        let (amount_out, fee) = if buy {
            let q = quote_exact_in(QuoteInput { reserve_in:self.quote, reserve_out:self.base, virtual_in:v, virtual_out:0, amount_in, fee_bps:u64::from(self.fee_bps), minimum_out })?;
            next.quote = self.quote.checked_add(q.net).ok_or(MarketError::Overflow)?;
            next.base = q.next_reserve_out;
            (q.amount_out,q.fee)
        } else {
            // A final curve sell may exhaust real quote principal: virtual quote remains nonspendable.
            // The invariant, positive output, real reserve bound and fee accounting still apply.
            let q = quote_exact_in_inner(QuoteInput { reserve_in:self.base, reserve_out:self.quote, virtual_in:0, virtual_out:v, amount_in, fee_bps:0, minimum_out:1 }, self.phase == CURVE)?;
            let fee = mul_div_ceil(q.amount_out,u64::from(self.fee_bps),10_000)?;
            let out = q.amount_out.checked_sub(fee).ok_or(MarketError::Overflow)?;
            if out == 0 || out < minimum_out { return Err(MarketError::Slippage); }
            next.base = q.next_reserve_in;
            next.quote = q.next_reserve_out;
            (out,fee)
        };
        if next.phase == CURVE {
            if next.base < MIN_CURVE_BASE { return Err(MarketError::ReserveFloor); }
            if next.quote >= next.graduation_quote { next.phase = READY; }
        }
        next.bump()?;
        Ok(SwapResult {next, amount_out, fee})
    }
    pub fn guard(&self, expected_version: u64, deadline_slot: u64, current_slot: u64) -> Result<(), MarketError> {
        if expected_version != self.version { return Err(MarketError::Stale); }
        if deadline_slot < current_slot { return Err(MarketError::Expired); }
        Ok(())
    }
    fn bump(&mut self) -> Result<(), MarketError> { self.version = self.version.checked_add(1).ok_or(MarketError::Overflow)?; Ok(()) }
    pub fn swap(&self, buy: bool, amount_in: u64, minimum_out: u64) -> Result<SwapResult, MarketError> {
        if self.phase != CURVE && self.phase != POOL { return Err(MarketError::WrongPhase); }
        let v = if self.phase == CURVE { self.virtual_quote } else { 0 };
        let (reserve_in,reserve_out,virtual_in,virtual_out) = if buy {(self.quote,self.base,v,0)}else{(self.base,self.quote,0,v)};
        let q = quote_exact_in(QuoteInput { reserve_in,reserve_out,virtual_in,virtual_out,amount_in,fee_bps:u64::from(self.fee_bps),minimum_out })?;
        let mut next = *self;
        if buy { next.quote = q.next_reserve_in; next.base = q.next_reserve_out; }
        else { next.base = q.next_reserve_in; next.quote = q.next_reserve_out; }
        if next.phase == CURVE {
            if next.base < MIN_CURVE_BASE { return Err(MarketError::ReserveFloor); }
            if next.quote >= next.graduation_quote { next.phase = READY; }
        }
        next.bump()?;
        Ok(SwapResult {next,amount_out:q.amount_out,fee:q.fee})
    }
    /// Drop the virtual quote reserve while approximately preserving the terminal marginal price.
    /// All surplus *unsold* base inventory is burned, never allocated to an issuer.
    pub fn graduate(&self) -> Result<Graduation, MarketError> {
        if self.phase != READY { return Err(MarketError::WrongPhase); }
        if self.base < MIN_CURVE_BASE || self.quote < self.graduation_quote || self.quote < self.virtual_quote { return Err(MarketError::InvalidConfig); }
        let effective = self.quote.checked_add(self.virtual_quote).ok_or(MarketError::Overflow)?;
        let pool_base = mul_div(self.base,self.quote,effective)?;
        if pool_base == 0 || pool_base > self.base { return Err(MarketError::ReserveFloor); }
        let locked_lp = sqrt_u128(u128::from(pool_base)*u128::from(self.quote));
        if locked_lp == 0 { return Err(MarketError::InvalidLiquidity); }
        let mut next = *self; next.phase = POOL; next.base = pool_base; next.bump()?;
        Ok(Graduation {next,base_to_burn:self.base-pool_base,locked_lp})
    }
    pub fn add_liquidity(&self, supply: u64, max_base: u64, max_quote: u64, min_shares: u64) -> Result<Liquidity, MarketError> {
        if self.phase != POOL { return Err(MarketError::WrongPhase); }
        if supply == 0 || self.base == 0 || self.quote == 0 || max_base == 0 || max_quote == 0 || min_shares == 0 { return Err(MarketError::InvalidLiquidity); }
        // Calculate in u128 before taking the smaller side, to avoid rejecting a valid smaller side.
        let by_base = u128::from(max_base)*u128::from(supply)/u128::from(self.base);
        let by_quote = u128::from(max_quote)*u128::from(supply)/u128::from(self.quote);
        let shares = narrow(by_base.min(by_quote))?;
        if shares < min_shares || shares == 0 { return Err(MarketError::Slippage); }
        supply.checked_add(shares).ok_or(MarketError::Overflow)?;
        let base_amount = mul_div_ceil(shares,self.base,supply)?;
        let quote_amount = mul_div_ceil(shares,self.quote,supply)?;
        if base_amount > max_base || quote_amount > max_quote { return Err(MarketError::Slippage); }
        let mut next = *self;
        next.base = next.base.checked_add(base_amount).ok_or(MarketError::Overflow)?;
        next.quote = next.quote.checked_add(quote_amount).ok_or(MarketError::Overflow)?;
        next.bump()?;
        Ok(Liquidity {next,base_amount,quote_amount,shares})
    }
    pub fn remove_liquidity(&self, supply: u64, locked: u64, shares: u64, min_base: u64, min_quote: u64) -> Result<Liquidity, MarketError> {
        if self.phase != POOL { return Err(MarketError::WrongPhase); }
        if locked == 0 || supply < locked || shares == 0 || shares > supply-locked || min_base == 0 || min_quote == 0 { return Err(MarketError::InvalidLiquidity); }
        let base_amount = mul_div(shares,self.base,supply)?;
        let quote_amount = mul_div(shares,self.quote,supply)?;
        if base_amount < min_base || quote_amount < min_quote { return Err(MarketError::Slippage); }
        let mut next = *self;
        next.base = next.base.checked_sub(base_amount).ok_or(MarketError::Overflow)?;
        next.quote = next.quote.checked_sub(quote_amount).ok_or(MarketError::Overflow)?;
        if next.base == 0 || next.quote == 0 { return Err(MarketError::ReserveFloor); }
        next.bump()?;
        Ok(Liquidity {next,base_amount,quote_amount,shares})
    }
}

#[cfg(test)]
mod lifecycle_tests {
    use super::*;
    fn initial() -> MarketState { MarketState::new(1_000_000,100_000,200_000,30).unwrap() }
    #[test] fn lifecycle_and_rounding() {
        let a = initial();
        let b = a.swap(true,50_000,1).unwrap();
        assert_eq!(b.amount_out,332_665);
        assert_eq!(b.next.phase,CURVE);
        let c = b.next.swap(true,150_000,1).unwrap().next;
        assert_eq!(c.phase,READY);
        assert!(c.swap(true,100,1).is_err());
        let d = c.graduate().unwrap();
        assert_eq!(d.next.phase,POOL);
        assert_eq!(d.next.base+d.base_to_burn,c.base);
        assert!(d.next.graduate().is_err());
        let add = d.next.add_liquidity(d.locked_lp,50_000,50_000,1).unwrap();
        let rem = add.next.remove_liquidity(d.locked_lp+add.shares,d.locked_lp,add.shares,1,1).unwrap();
        assert!(rem.base_amount<=add.base_amount && rem.quote_amount<=add.quote_amount);
        assert!(rem.next.base>=d.next.base && rem.next.quote>=d.next.quote);
    }
    #[test] fn reject_stale_expired_and_early_graduation() {
        let a=initial();
        assert_eq!(a.guard(1,100,90),Err(MarketError::Stale));
        assert_eq!(a.guard(0,89,90),Err(MarketError::Expired));
        assert!(a.graduate().is_err());
        assert!(a.swap(false,100,1).is_err());
        assert!(MarketState::new(2_000,100_000,200_000,0).is_err());
    }
    #[test] fn sqrt_bounds() {
        for x in [0u128,1,2,3,4,9,10,u128::MAX] { let y=sqrt_u128(x); assert!(u128::from(y)*u128::from(y)<=x); if y<u64::MAX {assert!(u128::from(y+1)*u128::from(y+1)>x);} }
    }
    #[test] fn fixture_vectors() {
        // Generated by the independent BigInt implementation and checked into the source tree.
        let data=include_str!("../../../reference/lifecycle-vectors.csv");
        for line in data.lines().skip(1).filter(|l| !l.is_empty()) {
            let v:Vec<u64>=line.split(',').map(|x|x.parse().unwrap()).collect();
            let a=MarketState::new(v[0],v[1],v[2],v[3] as u16).unwrap();
            let s=a.swap(true,v[4],1).unwrap();
            assert_eq!((s.amount_out,s.fee,s.next.base,s.next.quote,u64::from(s.next.phase)),(v[5],v[6],v[7],v[8],v[9]));
            let g=s.next.graduate().unwrap();
            assert_eq!((g.next.base,g.base_to_burn,g.locked_lp),(v[10],v[11],v[12]));
            let l=g.next.add_liquidity(g.locked_lp,v[13],v[14],1).unwrap();
            assert_eq!((l.shares,l.base_amount,l.quote_amount),(v[15],v[16],v[17]));
            let r=l.next.remove_liquidity(g.locked_lp+l.shares,g.locked_lp,l.shares,1,1).unwrap();
            assert_eq!((r.base_amount,r.quote_amount,r.next.base,r.next.quote),(v[18],v[19],v[20],v[21]));
        }
    }
}

#[cfg(test)]
mod native_fee_tests {
    use super::*;
    #[test] fn native_tiers_and_quote_fee_conservation() {
        for bps in NATIVE_FEE_TIERS {
            let s=MarketState::new_native(1_000_000_000_000,100_000_000,200_000_000,bps).unwrap();
            let b=s.swap_native(true,50_000_000,1).unwrap();
            assert_eq!(b.fee,50_000_000*u64::from(bps)/10_000);
            assert_eq!(b.next.quote+b.fee,50_000_000);
            let (p,c)=native_fee_split(CURVE,b.fee).unwrap(); assert_eq!(p+c,b.fee);assert_eq!(c,b.fee/5);
            let a=b.next.swap_native(false,10_000_000_000,1).unwrap();
            assert_eq!(b.next.quote-a.next.quote,a.amount_out+a.fee);
            assert_eq!(a.next.base-b.next.base,10_000_000_000);
            let need=a.next.graduation_quote-a.next.quote;
            let gross=mul_div_ceil(need,10_000,10_000-u64::from(bps)).unwrap();
            let ready=a.next.swap_native(true,gross,1).unwrap().next; assert_eq!(ready.phase,READY);
            let pool=ready.graduate().unwrap().next;
            let q=pool.swap_native(true,10_000_000,1).unwrap();assert_eq!(native_fee_split(POOL,q.fee).unwrap(),(q.fee,0));
            assert!(pool.swap_native(true,10_000_000,q.amount_out+1).is_err());
        }
        assert!(MarketState::new_native(1_000_000_000_000,100_000_000,200_000_000,30).is_err());
        assert_eq!(native_fee_split(CURVE,4).unwrap(),(4,0));
    }
}

#[cfg(test)]
mod native_exit_regression {
    use super::*;
    #[test]
    fn full_curve_round_trip_returns_all_real_principal_less_fees() {
        for (tier, input) in [(200u16,25_510_205u64),(300,25_773_196),(400,26_041_667)] {
            let state=MarketState::new_native(1_000_000_000_000,100_000_000,200_000_000,tier).unwrap();
            let buy=state.swap_native(true,input,1).unwrap();
            assert_eq!(buy.next.quote,25_000_000);
            assert_eq!(buy.amount_out,200_000_000_000);
            let sell=buy.next.swap_native(false,buy.amount_out,1).unwrap();
            assert_eq!(sell.next.base,state.base);
            assert_eq!(sell.next.quote,0);
            assert_eq!(sell.amount_out+sell.fee,buy.next.quote);
            assert_eq!(sell.next.phase,CURVE);
            assert!(buy.next.swap_native(false,buy.amount_out+1_000_000_000,1).is_err());
            assert!(sell.next.swap_native(true,input,1).is_ok());
        }
    }
}
V47A_LAUNCHPAD_MATH
cat > "$C/launchpad/reference/lifecycle-vectors.csv" <<'V47A_LAUNCHPAD_VECTORS'
supply,virtual_quote,graduation_quote,fee_bps,buy_input,buy_output,buy_fee,ready_base,ready_quote,ready_phase,pool_base,burned_base,locked_lp,max_base,max_quote,minted_lp,deposit_base,deposit_quote,withdraw_base,withdraw_quote,final_base,final_quote
6307926,698973,1416522,40,1819625,4552247,7279,1755679,1819625,1,1268434,487245,1519234,72273,101884,85064,71022,101884,71021,101883,1268435,1819626
1626651,150302,413043,75,418176,1194188,3137,432463,418176,1,318122,114341,364734,196514,96793,84423,73634,96793,73633,96792,318123,418177
3917396,570563,1132621,0,1404215,2785561,0,1131835,1404215,1,804819,327016,1063079,158167,203850,154327,116836,203850,116835,203849,804820,1404216
8348881,268892,743635,73,914000,6440267,6673,1908614,914000,1,1474752,433862,1161001,27264,27999,21463,27264,16897,27263,16896,1474753,914001
7604386,379193,597282,43,617537,4703666,2656,2900720,617537,1,1797178,1103542,1053481,149677,169064,87738,149676,51431,149675,51430,1797179,617538
3535639,1068714,4226569,34,4372398,2839285,14867,696354,4372398,1,559579,136775,1564193,204142,60149,21517,7698,60147,7697,60146,559580,4372399
3173952,800319,1871647,36,1883372,2225031,6781,948921,1883372,1,665937,282984,1119913,113363,178134,105924,62986,178134,62985,178133,665938,1883373
6248813,313288,1008839,53,1081456,4839409,5732,1409404,1081456,1,1092823,316581,1087124,18668,124699,18570,18668,18474,18667,18473,1092824,1081457
6411694,187925,592705,54,638595,4947764,3449,1463930,638595,1,1131077,332853,849882,74761,95060,56174,74760,42209,74759,42208,1131078,638596
6614995,652726,1335469,68,1726982,4791580,11744,1823415,1726982,1,1323273,500142,1511710,44666,85905,51026,44666,58293,44665,58292,1323274,1726983
8123500,1047163,3438229,72,4299746,6523291,30959,1600209,4299746,1,1286816,313393,2352229,157071,52642,28798,15755,52642,15754,52641,1286817,4299747
1590089,455476,513659,12,821132,1022328,986,567761,821132,1,365191,202570,547603,157208,52183,34800,23208,52183,23207,52182,365192,821133
10691322,547057,2044793,7,2447131,8736831,1713,1954491,2447131,1,1597393,357098,1977126,124517,108672,87800,70937,108672,70936,108671,1597394,2447132
1706063,527170,2063267,22,2142468,1368572,4714,337491,2142468,1,270847,66644,761761,173446,78253,27823,9893,78253,9892,78252,270848,2142469
2500568,875511,2703794,96,2775656,1896550,26647,604018,2775656,1,459180,144838,1128948,120971,199214,81026,32956,199213,32955,199212,459181,2775657
7168869,440416,874911,35,1105448,5121335,3870,2047534,1105448,1,1464192,583342,1272237,11332,151251,9846,11332,8556,11331,8555,1464193,1105449
8942598,614093,1655630,41,1727640,6590387,7084,2352211,1727640,1,1735370,616841,1731500,209345,169516,169894,170274,169516,170273,169515,1735371,1727641
4977675,971470,1484273,93,1992932,3336167,18535,1641508,1992932,1,1103566,537942,1483014,18258,19657,14627,10885,19657,10884,19656,1103567,1992933
5640580,866675,2291378,83,2571356,4209793,21343,1430787,2571356,1,1070107,360680,1658802,205511,92986,59986,38698,92986,38697,92985,1070108,2571357
5176513,1004556,3531383,47,4496204,4227525,21133,948988,4496204,1,775682,173306,1867518,119664,65103,27040,11232,65102,11231,65101,775683,4496205
3596626,638121,869557,4,1477042,2511260,591,1085366,1477042,1,757923,327443,1058056,140381,138200,98997,70916,138200,70915,138199,757924,1477043
7829127,600730,2139837,77,2409996,6257293,18557,1571834,2409996,1,1258206,313628,1741341,130334,120933,87380,63137,120933,63136,120932,1258207,2409997
8405104,327727,1137735,69,1273083,6674867,8785,1730237,1273083,1,1376012,354225,1323547,52163,168326,50174,52163,48261,52162,48260,1376013,1273084
9622749,615352,1326751,99,1779192,7131560,17615,2491189,1779192,1,1851001,640188,1814741,199324,73419,74885,76382,73419,76381,73418,1851002,1779193
9875934,536965,1497060,79,1498435,7255292,11838,2620642,1498435,1,1929282,691360,1700265,135673,176708,119567,135673,105374,135672,105373,1929283,1498436
10785219,1048678,3427337,64,4296614,8658355,27499,2126864,4296614,1,1709600,417264,2710256,106730,32001,20185,12733,32000,12732,31999,1709601,4296615
10560540,242859,489173,69,620468,7574989,4282,2985551,620468,1,2145697,839854,1153835,59647,131282,32074,59646,17248,59645,17247,2145698,620469
3687865,752868,1876319,80,2045188,2689740,16362,998125,2045188,1,729561,268564,1221511,67848,102599,61278,36599,102599,36598,102598,729562,2045189
9370666,977377,1572460,6,1896038,6182020,1138,3188646,1896038,1,2104044,1084602,1997335,47381,30896,32546,34285,30896,34284,30895,2104045,1896039
4732351,433458,1661683,71,1693094,3762265,12021,970086,1693094,1,772352,197734,1143531,145846,121885,82322,55602,121885,55601,121884,772353,1693095
6647688,940135,3571453,84,4167623,5415668,35009,1232020,4167623,1,1005254,226766,2046831,111675,120542,59201,29076,120542,29075,120541,1005255,4167624
4282325,385360,1363935,66,1467816,3387154,9688,895171,1467816,1,709024,186147,1020155,127156,38211,26557,18458,38211,18457,38210,709025,1467817
8188086,785725,1984739,12,2712147,6347087,3255,1840999,2712147,1,1427456,413543,1967605,97521,32860,23839,17295,32860,17294,32859,1427457,2712148
10114811,442302,1465097,63,1612480,7926729,10159,2188082,1612480,1,1717086,470996,1663961,30914,52601,29957,30914,29031,30913,29030,1717087,1612481
1383092,590243,1726485,46,1891720,1053017,8702,330075,1891720,1,251578,78497,689866,196663,200426,73090,26655,200425,26654,200424,251579,1891721
5128369,934460,3496695,35,4306240,4211301,15072,917068,4306240,1,753547,163521,1801375,196064,125119,52339,21895,125118,21894,125117,753548,4306241
6344450,1029529,3888013,9,4145853,5081449,3732,1263001,4145853,1,1011754,251247,2048068,51597,49288,24348,12029,49288,12028,49287,1011755,4145854
5708791,528650,1525855,44,1739134,4373491,7653,1335300,1739134,1,1024024,311276,1334509,127182,208341,159868,122674,208341,122673,208340,1024025,1739135
8328352,166751,303522,79,437715,6017632,3458,2310720,437715,1,1673273,637447,855813,93875,38902,48013,93875,24557,93874,24556,1673274,437716
2635085,440360,1176279,8,1519336,2042591,1216,592494,1519336,1,459355,133139,835412,154252,19067,10484,5765,19067,5764,19066,459356,1519337
5347214,244469,803515,70,818138,4110339,5727,1236875,818138,1,952312,284563,882679,159145,173940,147508,159145,136723,159144,136722,952313,818139
5076915,901142,2227565,84,2317444,3646827,19467,1430088,2317444,1,1029690,400398,1544748,173146,142321,94867,63236,142321,63235,142320,1029691,2317445
10875212,860571,1818568,50,2179724,7785852,10899,3089360,2179724,1,2214900,874460,2197241,155503,112642,113547,114460,112642,114459,112641,2214901,2179725
3626793,608148,1237627,69,1536600,2593298,10603,1033495,1536600,1,740445,293050,1066661,71608,72055,50018,34722,72055,34721,72054,740446,1536601
3807066,598161,1421467,100,1692780,2805647,16928,1001419,1692780,1,739950,261469,1119183,56581,74016,48935,32354,74015,32353,74014,739951,1692781
4117679,954658,2332647,99,3081630,3136352,30509,981327,3081630,1,749224,232103,1519483,87398,203341,100262,49438,203340,49437,203339,749225,3081631
1864376,421527,588859,44,836114,1237654,3679,626722,836114,1,416661,210061,590233,184939,81422,57477,40575,81421,40574,81420,416662,836115
1581765,419904,1373695,78,1585544,1248517,12368,333248,1585544,1,263471,69777,646331,75172,62451,25457,10378,62450,10377,62449,263472,1585545
4726502,981677,1387681,15,1668739,2974216,2504,1752286,1668739,1,1103263,649023,1356855,62625,53324,43357,35254,53323,35253,53322,1103264,1668740
1375467,306478,586991,51,592672,905053,3023,470414,592672,1,310071,160343,428684,37490,209449,51831,37490,71659,37489,71658,310072,592673
2944356,824147,838891,13,1242244,1769128,1615,1175228,1242244,1,706507,468721,936831,178471,175130,132073,99603,175130,99602,175129,706508,1242245
3088289,640876,1606927,30,1903528,2308671,5711,779618,1903528,1,583250,196368,1053675,99920,155311,85970,47588,155311,47587,155310,583251,1903529
7474866,205641,462369,35,548846,5432335,1921,2042531,548846,1,1485824,556707,903044,87485,52088,53171,87485,32316,87484,32315,1485825,548847
6191591,734906,2097225,29,2113298,4590564,6129,1601027,2113298,1,1187923,413104,1584435,170366,181701,136229,102138,181701,102137,181700,1187924,2113299
2635472,326159,1186375,77,1235846,2081791,9517,553681,1235846,1,438068,115613,735788,94819,101734,60569,36062,101734,36061,101733,438069,1235847
3691453,374168,1460999,77,1664624,3009695,12818,681758,1664624,1,556638,125120,962596,26556,140971,45923,26556,79415,26555,79414,556639,1664625
10482110,135269,528261,20,612256,8582197,1225,1899913,612256,1,1556112,343801,976083,102425,12964,20667,32949,12964,32948,12963,1556113,612257
9140003,634374,1593173,26,1878946,6828528,4886,2311475,1878946,1,1728047,583428,1801917,163338,23649,22679,21750,23649,21749,23648,1728048,1878947
2015996,211787,336903,27,418263,1337115,1130,678881,418263,1,450679,228202,434168,88287,28274,29349,30466,28274,30465,28273,450680,418264
1863449,555140,1049763,93,1242636,1284306,11557,579143,1242636,1,400307,178836,705291,145640,78887,44774,25413,78887,25412,78886,400308,1242637
4556170,1065089,3119735,2,3444893,3480008,689,1076162,3444893,1,822012,254150,1682778,132405,182160,88982,43467,182160,43466,182159,822013,3444894
7507999,735314,2791805,82,2846768,5956680,23344,1551319,2846768,1,1232871,318448,1873418,13398,177789,20359,13398,30937,13397,30936,1232872,2846769
9315688,1000903,3595476,45,4084510,7475537,18381,1840151,4084510,1,1477975,362176,2456990,195739,59582,35840,21560,59581,21559,59580,1477976,4084511
8539317,729264,771519,80,848664,4575682,6790,3963635,848664,1,2131779,1831856,1345051,160020,34403,54525,86417,34403,86416,34402,2131780,848665
6353686,782173,2197839,10,2262306,4720113,2263,1633573,2262306,1,1213883,419690,1657158,17169,37500,23438,17169,31997,17168,31996,1213884,2262307
2324059,349982,386341,15,444404,1299289,667,1024770,444404,1,573287,451483,504748,111266,32025,36373,41313,32025,41312,32024,573288,444405
4392212,1030595,1533244,81,2361293,3050109,19127,1342103,2361293,1,934316,407787,1485326,33303,50442,31729,19959,50442,19958,50441,934317,2361294
8042129,1095836,2729483,80,3259980,6006703,26080,2035426,3259980,1,1523353,512073,2228474,152320,137951,94301,64463,137951,64462,137950,1523354,3259981
3509602,265785,1020273,89,1075967,2809394,9577,700208,1075967,1,561505,138703,777277,37421,80872,51800,37421,71706,37420,71705,561506,1075968
7765463,179946,248713,3,308168,4902135,93,2863328,308168,1,1807745,1055583,746384,195950,143221,80904,195950,33404,195949,33403,1807746,308169
2775040,1052479,2301999,2,2908902,2037645,582,737395,2908902,1,541480,195915,1255034,194259,63318,27318,11787,63318,11786,63317,541481,2908903
9963437,397128,1516543,61,1718976,8084292,10486,1879145,1718976,1,1526486,352659,1619874,169068,53723,50625,47707,53723,47706,53722,1526487,1718977
3929582,726997,1266815,29,1960104,2864176,5685,1065406,1960104,1,777159,288247,1234225,73481,81876,51555,32463,81876,32462,81875,777160,1960105
1440915,626294,1403235,1,1638176,1042366,164,398549,1638176,1,288320,110229,687254,94714,11281,4732,1986,11280,1985,11279,288321,1638177
6885676,446011,631555,79,690163,4169632,5453,2716044,690163,1,1649846,1066198,1067081,39247,52642,25384,39247,16418,39246,16417,1649847,690164
6091529,236020,758987,18,802776,4705573,1445,1385956,802776,1,1071059,314897,927265,81560,80407,70610,81560,61131,81559,61130,1071060,802777
8430650,746865,2825250,34,3097942,6788472,10534,1642178,3097942,1,1323180,318998,2024632,153445,155392,101555,66371,155392,66370,155391,1323181,3097943
4060687,991106,1377927,61,1909996,2667837,11651,1392850,1909996,1,917009,475841,1323436,149254,125549,86992,60277,125548,60276,125547,917010,1909997
2060312,801207,2226671,78,2792573,1598179,21783,462133,2792573,1,359103,103030,1001409,206091,36846,13212,4738,36844,4737,36843,359104,2792574
9109925,931872,3463775,45,4356424,7498655,19604,1611270,4356424,1,1327341,283929,2404674,116548,58451,32263,17809,58450,17808,58449,1327342,4356425
10834630,242509,644780,42,753675,8188660,3166,2645970,753675,1,2001840,644130,1228306,24897,208940,15276,24897,9374,24896,9373,2001841,753676
9767499,223822,338677,43,351814,5959636,1513,3807863,351814,1,2327268,1480595,904856,153106,89289,59528,153105,23145,153104,23144,2327269,351815
2598212,1099315,3124848,5,3609201,1991365,1805,606847,3609201,1,465164,141683,1295712,156167,99514,35725,12826,99512,12825,99511,465165,3609202
4249857,196428,297523,90,457084,2964372,4114,1285485,457084,1,899103,386382,641065,58352,138511,41605,58352,29665,58351,29664,899104,457085
8393490,222825,225566,59,383731,5298492,2265,3094998,383731,1,1958016,1136982,866805,134877,58904,59709,134876,26433,134875,26432,1958017,383732
2601031,757658,1634121,17,1974680,1878896,3357,722135,1974680,1,521892,200243,1015169,28766,166053,55954,28766,108841,28765,108840,521893,1974681
2422320,1074415,2657237,80,3229250,1813932,25834,608388,3229250,1,456503,151885,1214150,197187,47494,17857,6714,47494,6713,47493,456504,3229251
3789597,190456,577847,53,660848,2938275,3503,851322,660848,1,660861,190461,660854,148828,153483,148826,148828,148825,148827,148824,660862,660849
3349918,761925,2353288,93,2849096,2637860,26497,712058,2849096,1,561813,150245,1265171,99321,206212,91570,40663,206211,40662,206210,561814,2849097
3147267,998502,2029493,68,2479886,2239414,16864,907853,2479886,1,647245,260608,1266922,72682,166273,84945,43397,166273,43396,166272,647246,2479887
8811228,729771,1990699,70,2461105,6785112,17228,2026116,2461105,1,1562732,463384,1961134,146495,195026,155406,123836,195026,123835,195025,1562733,2461106
7773689,773092,2498987,6,2772188,6077744,1664,1695945,2772188,1,1326123,369822,1917358,159112,194055,134216,92830,194055,92829,194054,1326124,2772189
6126698,191649,647101,75,724468,4837362,5434,1289336,724468,1,1019610,269726,859461,159253,17712,21012,24928,17712,24927,17711,1019611,724469
8721663,266162,495197,75,517310,5743983,3880,2977680,517310,1,1966099,1011581,1008505,14838,80157,7611,14838,3905,14837,3904,1966100,517311
5651272,337191,345591,44,434746,3176598,1913,2474674,434746,1,1393707,1080967,778401,198651,58334,104445,187007,58334,187006,58333,1393708,434747
8263189,680080,2674735,83,2796936,6636103,23215,1627086,2796936,1,1308839,318247,1913305,179700,10051,6875,4703,10051,4702,10050,1308840,2796937
8824310,424893,1675384,63,2083845,7321916,13129,1502394,2083845,1,1247940,254454,1612610,65329,147228,84419,65329,109088,65328,109087,1247941,2083846
2868795,168638,528943,24,691422,2305202,1660,563593,691422,1,453085,110508,559707,44994,76473,55582,44994,68663,44993,68662,453086,691423
7315060,526563,852373,60,1241494,5127270,7449,2187790,1241494,1,1536222,651568,1381017,172087,58026,64547,71802,58026,71801,58025,1536223,1241495
3202545,809532,940775,59,1045548,1800334,6169,1402211,1045548,1,790304,611907,909010,148064,51967,45180,39281,51967,39280,51966,790305,1045549
1578818,600409,2362326,72,2745418,1293815,19768,285003,2745418,1,233859,51144,801274,193037,172104,50230,14661,172104,14660,172103,233860,2745419
10567095,1019978,1145361,75,1275952,5852962,9570,4714133,1275952,1,2619856,2094277,1828335,201358,128021,140522,201357,98067,201356,98066,2619857,1275953
7622112,422111,1087509,0,1388934,5845581,0,1776531,1388934,1,1362464,414067,1375635,18739,148982,18920,18739,19103,18738,19102,1362465,1388935
4436237,573416,2066871,14,2171960,3508629,3041,927608,2171960,1,733862,193746,1262505,188044,98875,57473,33408,98875,33407,98874,733863,2171961
8008526,738805,2762996,91,3214050,6500541,29248,1507985,3214050,1,1226136,281849,1985160,54057,89908,55531,34299,89907,34298,89906,1226137,3214051
7372275,373590,1487953,4,1687672,6035660,676,1336615,1687672,1,1094362,242253,1359015,146074,141873,114244,91997,141873,91996,141872,1094363,1687673
6653964,392923,1481204,78,1633834,5355811,12744,1298153,1633834,1,1046482,251671,1307584,51311,191426,64113,51311,80110,51310,80109,1046483,1633835
3640681,944340,3041683,82,3209988,2807823,26322,832858,3209988,1,643537,189321,1437270,85240,72631,32520,14561,72630,14560,72629,643538,3209989
10177562,789713,910213,51,1150968,6023485,5870,4154077,1150968,1,2463676,1690401,1683927,151365,159904,103458,151365,70714,151364,70713,2463677,1150969
1077359,157666,493767,34,611964,856053,2081,221306,611964,1,175969,45337,328156,152870,29389,15759,8451,29389,8450,29388,175970,611965
3049848,530903,1878820,76,2248995,2463786,17093,586062,2248995,1,474136,111926,1032632,59499,185998,85401,39213,185997,39212,185996,474137,2248996
8580613,704896,2775999,10,2914312,6908060,2915,1672553,2914312,1,1346797,325756,1981157,92772,151219,102799,69884,151219,69883,151218,1346798,2914313
1559590,930285,2885517,86,3012382,1189165,25907,370425,3012382,1,283022,87403,923347,198305,196236,60149,18437,196234,18436,196233,283023,3012383
2129835,1000942,3070185,53,4019610,1703402,21304,426433,4019610,1,341415,85018,1171475,43826,77737,22655,6603,77735,6602,77734,341416,4019611
1711908,365203,1162298,54,1425621,1361291,7699,350617,1425621,1,279115,71502,630802,184295,81498,36060,15956,81497,15955,81496,279116,1425622
9892577,274412,585887,22,689768,7072644,1518,2819933,689768,1,2017361,802572,1179623,115536,50991,67558,115536,39504,115535,39503,2017362,689769
10684530,1062921,4226842,42,5198901,8864524,21836,1820006,5198901,1,1511066,308940,2802834,100157,142712,76938,41479,142711,41478,142710,1511067,5198902
8344231,195834,581371,36,614946,6323265,2214,2020966,614946,1,1532826,488140,970878,13182,108869,8349,13182,5289,13181,5288,1532827,614947
2225936,704271,2581650,50,3066642,1808513,15334,417423,3066642,1,339463,77960,1020299,168867,27174,9041,3009,27174,3008,27173,339464,3066643
9400317,711576,863015,16,1445328,6295764,2313,3104553,1445328,1,2080341,1024212,1734005,70460,193771,58729,70460,48952,70459,48951,2080342,1445329
6794878,477413,907240,40,1314680,4979397,5259,1815481,1314680,1,1331837,483644,1323230,158041,185188,157019,158041,156005,158040,156004,1331838,1314681
8092131,795974,2239773,47,2635506,6208261,12387,1883870,2635506,1,1446883,436987,1952759,199050,78881,58446,43306,78881,43305,78880,1446884,2635507
10377532,780619,2960566,74,3503748,8475215,25928,1902317,3503748,1,1555711,346606,2334698,146335,188914,125881,83880,188914,83879,188913,1555712,3503749
2419417,653316,2423607,70,2767528,1954722,19373,464695,2767528,1,375947,88748,1020021,100456,87079,32094,11829,87078,11828,87077,375948,2767529
2776266,337985,656267,58,722286,1887758,4190,888508,722286,1,605276,283232,661197,21365,78608,23338,21365,25495,21364,25494,605277,722287
4599135,302098,510393,91,523176,2905816,4761,1693319,523176,1,1073466,619853,749407,82454,145213,57562,82453,40186,82452,40185,1073467,523177
5291688,825287,2463823,90,3053374,4157707,27481,1133981,3053374,1,892696,241285,1650979,91739,154046,83293,45038,154045,45037,154044,892697,3053375
6722037,383984,528975,20,788056,4516794,1577,2205243,788056,1,1482760,722483,1080970,148372,80611,108166,148371,78856,148370,78855,1482761,788057
V47A_LAUNCHPAD_VECTORS
cat > "$C/circuit/src/lib.rs" <<'V47A_RELATION'
//! V47A launch-profile relation of the private pool. Test keys only; never deploy.
//!
//! The mechanics are those of the public GHOST Markets V41 native launch, to the unit (the gate's test compiles
//! that program's market-math crate next to this relation and compares every transition it proves with it):
//!   - a fixed supply of 1,000,000 tokens (six decimals), all of it in the pool, none for the creator;
//!   - a constant-product curve over the real quote reserve plus a virtual quote of 3.5 SOL;
//!   - a fee of 2%, 3% or 4% in the quote asset, fixed for the life of the token: on a buy it is taken from the
//!     amount paid, on a sell from the amount paid out, rounded up to the lamport;
//!   - on the curve the creator is owed a fifth of every fee, rounded down, and the platform the rest; after
//!     graduation the platform is owed all of it;
//!   - no buy may take the real quote reserve past 12.040270268 SOL; a buy that reaches it exactly ends the curve;
//!   - graduation drops the virtual quote at the price reached, and what the pool no longer needs of the unsold
//!     supply is set aside to be burned; the liquidity stays in the pool for good (there are no LP shares);
//!   - the creator and the platform claim what they are owed whenever they like.
//! What differs from the public program is where the numbers live: reserves and both fee ledgers are private state.
//! Every transition publishes them encrypted under the pool key (CHECKPOINT.md of V46D2: the same key schedule, pad
//! and commitments), and moves real notes of the shielded pool: the two reserve notes, and the note the actor pays
//! with or is paid.
//!
//! 37 public fields:
//!   config     = [pool (2 limbs), base mint (2), application id (2), fee in basis points, creator (2), platform (2)]
//!   prior, successor state hash
//!   owner      = the actor (2 limbs): who trades, who claims, who opens the market, who asks for graduation
//!   phase      = [before, after]: 0 curve, 1 ready to graduate, 2 pool
//!   request    = [operation, version, first slot, last slot]
//!   intent
//!   anchors    = [prior base note, prior quote note, new base note, new quote note, private transaction hash]
//!   key        = [commitment of the prior pool key, commitment of the next pool key]
//!   checkpoint = 7 ciphertext elements: reserves (base, quote), fees owed (platform, creator), state salt, the
//!                blindings of the two new reserve notes
//!   burned     = base units set aside for burning (graduation only, else 0)
//! Operations: 0 open, 1 buy, 2 sell, 3 graduate, 4 claim of the platform, 5 claim of the creator.
//! The owner field is a public claim; a program must authenticate the signer and the actual asset movement.
use xark::{circuit, Field, Private, Public, require_eq};
use spr_circuit::poseidon;

/// The V41 launch profile. Amounts are base units (six decimals) and lamports.
pub const SUPPLY:u64=1_000_000_000_000;
pub const VIRTUAL_QUOTE:u64=3_500_000_000;
pub const GRADUATION_QUOTE:u64=12_040_270_268;
pub const QUOTE_CAP:u64=25_000_000_000;
pub const MIN_CURVE_BASE:u64=1_000;
/// One lamport that enters the quote reserve note when the market is created and never leaves it: the note exists
/// from the first state on, also while the real quote reserve and both fee ledgers are zero.
pub const DUST:u64=1;
pub const CURVE:u64=0;
pub const READY:u64=1;
pub const POOL:u64=2;
pub const OPEN:u64=0;
pub const BUY:u64=1;
pub const SELL:u64=2;
pub const GRADUATE:u64=3;
pub const CLAIM_PLATFORM:u64=4;
pub const CLAIM_CREATOR:u64=5;
/// The application id this relation binds: not the id of the LP relation (80), so no state, proof or reserve note
/// of one satisfies the other.
pub const APPLICATION:[u8;32]=[81;32];

fn f(x:u64)->Field { Field::from(x) }
// Range checks. Run natively (a client, a test), a value out of range is reported at the line that states the
// bound, and never with the value: it may be private. The circuit build does not contain that report.
#[cfg(not(xark))]
#[track_caller]
fn fits(x:Field,bits:usize) { assert!(spr_circuit::to_bytes(&x)[..32-bits/8].iter().all(|b|*b==0),"range check failed (the circuit rejects these values)"); }
#[cfg_attr(not(xark),track_caller)]
fn r64(x:Field) {
    #[cfg(not(xark))]
    fits(x,64);
    require_eq(Field::from_bits::<64>(x.to_bits::<64>()),x);
}
#[cfg_attr(not(xark),track_caller)]
fn r128(x:Field) {
    #[cfg(not(xark))]
    fits(x,128);
    require_eq(Field::from_bits::<128>(x.to_bits::<128>()),x);
}
#[cfg_attr(not(xark),track_caller)]
fn bit(x:Field) { require_eq(x*(x-f(1)),f(0)); }

pub fn config_hash(c:[Field;11])->Field {
    let roles=poseidon(&[f(0x47484f53544c5046),c[6],c[7],c[8],c[9],c[10]]).unwrap();
    poseidon(&[f(0x47484f53544c5043),f(48),c[0],c[1],c[2],c[3],c[4],c[5],roles]).unwrap()
}
/// x = [base reserve, real quote reserve, fees owed to the platform, fees owed to the creator].
pub fn state_hash(c:[Field;11],x:[Field;4],phase:Field,version:Field,salt:Field,key:Field)->Field {
    poseidon(&[f(0x47484f53544c5053),config_hash(c),x[0],x[1],x[2],x[3],phase,version,salt,key]).unwrap()
}
pub fn intent_hash(prior:Field,next:Field,owner:[Field;2],phase:[Field;2],request:[Field;4],amount:Field,limit:Field,delta:[Field;4],burned:Field,salt:Field)->Field {
    let req=poseidon(&[f(0x47484f53544c5052),request[0],request[1],request[2],request[3],amount,limit]).unwrap();
    let movement=poseidon(&[f(0x47484f53544c504d),delta[0],delta[1],delta[2],delta[3],burned]).unwrap();
    poseidon(&[f(0x47484f53544c5049),prior,next,owner[0],owner[1],phase[0],phase[1],req,movement,salt]).unwrap()
}
// The pool key of V46D2: a holder can always reopen the pool, nobody else can read a checkpoint, and the key moves
// forward once per transition.
pub fn key_commitment(k:Field)->Field { poseidon(&[f(0x47484f53544c504b),k]).unwrap() }
pub fn next_pool_key(k:Field)->Field { poseidon(&[f(0x47484f53544c504e),k]).unwrap() }
pub fn checkpoint_pad(k:Field,nonce:Field,i:u64)->Field { poseidon(&[f(0x47484f53544c5045),k,nonce,f(i)]).unwrap() }
// pool_key = [prior key, next key]. Opening a market has no prior key: its commitment is 0 and the next key is free.
// Afterwards the prior key must open the stored commitment and the next key is its successor. The nonce is the
// private transaction hash: two transactions never share a pad, and the prover cannot choose it.
fn seal_checkpoint(new:[Field;4],salt:Field,open:Field,key:[Field;2],checkpoint:[Field;7],nonce:Field,pool_key:[Field;2],outputs:&[Utxo;3]) {
    let one=f(1);let z=f(0);
    require_eq(open*key[0],z);
    require_eq((one-open)*(key[0]-key_commitment(pool_key[0])),z);
    require_eq((one-open)*(pool_key[1]-next_pool_key(pool_key[0])),z);
    require_eq(key[1],key_commitment(pool_key[1]));
    let plain=[new[0],new[1],new[2],new[3],salt,outputs[0].blinding,outputs[1].blinding];
    for i in 0..7 { require_eq(checkpoint[i],plain[i]+checkpoint_pad(pool_key[1],nonce,i as u64)); }
}

// old/new = [base, quote, platform fees, creator fees].
// amount: open = the supply; buy = quote paid; sell = base sold; graduate = base to burn; claim = quote claimed.
// limit:  the least output a trade accepts; 0 for everything else.
// delta = [output to the trader, fee, gross quote output of a sell (the output, for a buy), creator's part of the fee].
// aux   = [remainder of the price division, slack of the fee rounding, remainder of the fee split].
// flags = [open, buy, sell, graduate, claim of the platform, claim of the creator, pool phase before, ready after].
#[circuit]
pub fn launch_transition(
    config:Public<[Field;11]>, prior:Public<Field>, successor:Public<Field>,
    owner:Public<[Field;2]>, phase:Public<[Field;2]>,
    request:Public<[Field;4]>, intent:Public<Field>, anchors:Public<[Field;5]>,
    key:Public<[Field;2]>, checkpoint:Public<[Field;7]>, burned:Public<Field>,
    old:Private<[Field;4]>, new:Private<[Field;4]>, amount:Private<Field>, limit:Private<Field>,
    delta:Private<[Field;4]>, aux:Private<[Field;3]>, flags:Private<[Field;8]>,
    salt:Private<[Field;3]>, pool_key:Private<[Field;2]>,
    inputs:Private<[Utxo;3]>, outputs:Private<[Utxo;3]>, private_blinding:Private<Field>
) {
    let z=f(0); let one=f(1);
    for i in 0..6 { r128(config[i]); }
    for i in 7..11 { r128(config[i]); }
    r128(owner[0]);r128(owner[1]);
    // The fee is one of the three tiers.
    let bps=config[6];require_eq((bps-f(200))*(bps-f(300))*(bps-f(400)),z);
    for i in 0..4 { r64(old[i]);r64(new[i]);r64(request[i]);r64(delta[i]); }
    // A remainder or a slack is never negative.
    for i in 0..3 { r64(aux[i]); }
    r64(amount);r64(limit);r64(burned);
    // Every operation moves something: nothing is bought, sold, burned or claimed in an amount of zero.
    r64(amount-one);
    // What the quote reserve note holds fits in 64 bits, before and after.
    r64(old[1]+old[2]+old[3]+f(DUST));r64(new[1]+new[2]+new[3]+f(DUST));
    r64(request[1]+one);r64(request[3]-request[2]);
    // The window is at most 32 slots after its first.
    r64(f(32)-(request[3]-request[2]));
    let o=flags[0];let b=flags[1];let t=flags[2];let g=flags[3];let cp=flags[4];let cc=flags[5];let pp=flags[6];let ready=flags[7];
    for i in 0..8 { bit(flags[i]); }
    // Exactly one operation, and it is the one the request names.
    require_eq(o+b+t+g+cp+cc,one);
    require_eq(request[0],b+f(2)*t+f(3)*g+f(4)*cp+f(5)*cc);
    let trade=b+t;let claim=cp+cc;let curve=trade*(one-pp);
    // Phases. A market opens on the curve. A trade starts on the curve or in the pool, never while the market waits
    // for graduation. Graduation is the one way from ready to pool. A claim leaves the phase alone.
    require_eq((trade+g)*(one-pp)*(phase[0]-g),z);
    require_eq((trade+g)*pp*(phase[0]-f(POOL)),z);
    require_eq(g*pp,z);
    require_eq((one-trade-g)*pp,z);
    require_eq((one-curve)*ready,z);
    require_eq(o*phase[0],z);
    require_eq(o*phase[1],z);
    require_eq(trade*(phase[1]-phase[0]-ready),z);
    require_eq(g*(phase[1]-f(POOL)),z);
    require_eq(claim*(phase[1]-phase[0]),z);
    require_eq(claim*phase[0]*(phase[0]-one)*(phase[0]-f(POOL)),z);
    // Opening: nothing before, the whole supply after, version 0.
    for i in 0..4 { require_eq(o*old[i],z); }
    require_eq(o*request[1],z);
    require_eq(o*(amount-f(SUPPLY)),z);
    require_eq(o*(new[0]-f(SUPPLY)),z);
    for i in 1..4 { require_eq(o*new[i],z); }
    // Only a trade has a limit, an output, a fee and their roundings.
    require_eq((one-trade)*limit,z);
    for i in 0..4 { require_eq((one-trade)*delta[i],z); }
    require_eq((one-trade-g)*aux[0],z);
    require_eq((one-trade)*aux[1],z);
    require_eq((one-trade)*aux[2],z);
    // ---- trades: market-math `swap_native`.
    let out=delta[0];let fee=delta[1];let gross=delta[2];let creator_part=delta[3];
    let veff=curve*f(VIRTUAL_QUOTE);
    // The fee, rounded up: of the quote paid in (buy) or of the gross quote paid out (sell).
    let fee_base=b*amount+t*gross;
    require_eq(trade*(fee*f(10000)-fee_base*bps-aux[1]),z);
    r64(trade*(f(9999)-aux[1]));
    // What is left of a payment after the fee buys something.
    let net=amount-fee;
    r64(b*(net-one));
    // The price, rounded down: buy = base * net / (quote + virtual + net); sell = (quote + virtual) * amount / (base + amount).
    let den=b*(old[1]+veff+net)+t*(old[0]+amount);
    let numerator=b*old[0]*net+t*(old[1]+veff)*amount;
    r64(den);
    r64(trade*(den-one-aux[0]));
    require_eq(trade*(numerator-den*gross-aux[0]),z);
    require_eq(b*(out-gross),z);
    require_eq(t*(out+fee-gross),z);
    // Something is paid out; the trader names a least amount; and no less than that is paid.
    r64(trade*(out-one));
    r64(trade*(limit-one));
    r64(trade*(out-limit));
    // A buy never empties the base reserve. A sell may take the last of the real quote on the curve, where the
    // virtual quote remains; in the pool it may not.
    r64(b*(old[0]-one-gross));
    r64(t*(old[1]-gross-pp));
    r64(t*(old[0]-one));
    // A buy in the pool needs a quote reserve to price against.
    r64(b*pp*(old[1]-one));
    // The split of the fee: on the curve a fifth, rounded down, is the creator's; in the pool nothing is.
    require_eq(curve*(fee-f(5)*creator_part-aux[2]),z);
    r64(curve*(f(4)-aux[2]));
    require_eq(trade*pp*creator_part,z);
    require_eq(trade*pp*aux[2],z);
    // On the curve: the base reserve keeps its floor, the quote reserve never passes the graduation amount, and
    // reaching it exactly makes the market ready.
    r64(curve*(new[0]-f(MIN_CURVE_BASE)));
    require_eq(curve*ready*(f(GRADUATION_QUOTE)-new[1]),z);
    r64(curve*(one-ready)*(f(GRADUATION_QUOTE)-one-new[1]));
    // A buy may not take the accounted quote (reserve and unpaid fees) above the cap.
    r64(b*(f(QUOTE_CAP)-new[1]-new[2]-new[3]));
    // ---- graduation: market-math `graduate`. The virtual quote is dropped at the price reached:
    // new base = old base * quote / (quote + virtual), rounded down. The rest of the base is set aside to be burned.
    r64(g*(old[0]-f(MIN_CURVE_BASE)));
    r64(g*(old[1]-f(GRADUATION_QUOTE)));
    let effective=old[1]+f(VIRTUAL_QUOTE);
    require_eq(g*(old[0]*old[1]-new[0]*effective-aux[0]),z);
    r64(g*(effective-one-aux[0]));
    r64(g*(new[0]-one));
    require_eq(g*(old[0]-new[0]-amount),z);
    require_eq(burned,g*amount);
    // ---- claims: the whole of one ledger, by the one it is owed to.
    for i in 0..2 { require_eq(cp*(owner[i]-config[9+i]),z); }
    for i in 0..2 { require_eq(cc*(owner[i]-config[7+i]),z); }
    require_eq(claim*(amount-cp*old[2]-cc*old[3]),z);
    // ---- the state after. (Opening is fixed above.)
    let moved=one-o;
    require_eq((trade+claim)*(new[0]-old[0]+b*out-t*amount),z);
    require_eq(moved*(new[1]-old[1]-b*net+t*gross),z);
    require_eq(moved*(new[2]-old[2]-trade*(fee-creator_part)+cp*old[2]),z);
    require_eq(moved*(new[3]-old[3]-trade*creator_part+cc*old[3]),z);
    r128(trade*((new[1]+veff)*new[0]-(old[1]+veff)*old[0]));
    require_eq(prior,state_hash(config,old,phase[0],request[1],salt[0],key[0]));
    require_eq(successor,state_hash(config,new,phase[1],request[1]+one,salt[1],key[1]));
    require_eq(intent,intent_hash(prior,successor,owner,phase,request,amount,limit,delta,burned,salt[2]));
    seal_checkpoint(new,salt[1],o,key,checkpoint,anchors[4],pool_key,&outputs);
    bind_movement(config,owner,old,new,amount,out,flags,anchors,&inputs,&outputs,private_blinding);
}

// Exact note shapes:
// OPEN      [pool base, pool quote]            -> [pool base, pool quote]
// BUY       [pool base, pool quote, actor SOL] -> [pool base, pool quote, actor base]
// SELL      [pool base, pool quote, actor base]-> [pool base, pool quote, actor SOL]
// GRADUATE  [pool base, pool quote]            -> [pool base, pool quote, pool base set aside for burning]
// CLAIM     [pool base, pool quote]            -> [pool base, pool quote, claimant SOL]
// An inactive slot is a zero amount and is left out of the private hash; no public transfers, address creations,
// data notes, cross-ring outputs or change notes.
use spr_circuit::protocol::Utxo;
use spr_circuit::require;
fn key_limbs(bytes:&[u8;32])->[Field;2] {
    let mut out=[f(0);2];
    for i in 0..16 { out[0]=out[0]*f(256)+Field::from(bytes[15-i]);out[1]=out[1]*f(256)+Field::from(bytes[31-i]); }
    out
}
fn note_hash(note:&Utxo,who:[Field;2],asset:[Field;2],amount:Field)->Field {
    let owner=key_limbs(note.owner.key().bytes());let mint=key_limbs(&note.asset);
    for i in 0..2 { require_eq(owner[i],who[i]); }
    for i in 0..2 { require_eq(mint[i],asset[i]); }
    require_eq(Field::from(note.domain),Field::from(Utxo::default().domain));
    require_eq(Field::from(note.tree_id),f(0));
    require_eq(note.data_hash,f(0));
    require_eq(note.ring_data_hash,f(0));
    require_eq(note.ring_program_id,f(0));
    require_eq(Field::from(note.amount),amount);
    require_eq(Field::from(note.owner.key().tag()),f(0x53));
    let h=note.hash().unwrap();require(h!=f(0));h
}
// The pinned SDK's chain over the real notes of a transaction: two, or three.
fn chain2(h:[Field;3])->Field { poseidon(&[h[0],h[1]]).unwrap() }
#[cfg(not(xark))]
fn chain3(h:[Field;3])->Field { poseidon(&[chain2(h),h[2]]).unwrap() }
#[cfg(not(xark))]
pub fn movement_anchors(inputs:&[Utxo;3],outputs:&[Utxo;3],op:u64,blinding:Field)->[Field;5] {
    let ih:[Field;3]=core::array::from_fn(|i|inputs[i].hash().unwrap());let oh:[Field;3]=core::array::from_fn(|i|outputs[i].hash().unwrap());
    let ic=if op==BUY||op==SELL{chain3(ih)}else{chain2(ih)};let oc=if op==OPEN{chain2(oh)}else{chain3(oh)};
    [ih[0],ih[1],oh[0],oh[1],poseidon(&[ic,oc,f(0),blinding]).unwrap()]
}
fn bind_movement(config:[Field;11],owner:[Field;2],old:[Field;4],new:[Field;4],amount:Field,out:Field,flags:[Field;8],anchors:[Field;5],inputs:&[Utxo;3],outputs:&[Utxo;3],blinding:Field) {
    let o=flags[0];let b=flags[1];let t=flags[2];let g=flags[3];let claim=flags[4]+flags[5];let trade=b+t;let one=f(1);let z=f(0);
    let app=Field::from(u128::from_le_bytes([81u8;16]));
    for i in 4..6 { require_eq(config[i],app); }
    // The base asset is not the quote asset (whose mint is zero), and the private hash is blinded.
    require(config[2]+config[3]!=z);
    require(blinding!=z);
    let pool=[config[0],config[1]];let base=[config[2],config[3]];let sol=[z,z];
    // The public actor is never the pool address.
    require((pool[0]!=owner[0]) || (pool[1]!=owner[1]));
    // Inputs: the two reserve notes -- at opening, the two notes the creation deposited for the pool address: the
    // whole supply and the one lamport -- then what a trader pays with.
    let ih=[note_hash(&inputs[0],pool,base,old[0]+o*f(SUPPLY)),
            note_hash(&inputs[1],pool,sol,old[1]+old[2]+old[3]+f(DUST)),
            note_hash(&inputs[2],owner,[t*base[0],t*base[1]],trade*amount)];
    // Outputs: the two reserve notes, then what the trader or the claimant is paid; at graduation, the base set
    // aside, which stays with the pool address until a program burns it.
    let third=[g*pool[0]+(one-g)*owner[0],g*pool[1]+(one-g)*owner[1]];let third_base=b+g;
    let oh=[note_hash(&outputs[0],pool,base,new[0]),
            note_hash(&outputs[1],pool,sol,new[1]+new[2]+new[3]+f(DUST)),
            note_hash(&outputs[2],third,[third_base*base[0],third_base*base[1]],trade*out+(g+claim)*amount)];
    // The reserve owner is the pool address with the public nullifier key Poseidon(0) of the pinned SDK: its
    // spend authority is the proof-constrained program address, not a secret.
    let pool_nk=Field::from(0x2a09a9fd93c590c26b91effbb2499f07u128)*Field::from(0x80000000000000000000000000000000u128)*f(2)+Field::from(0xe8f7aa12e2b4940a3aed2411cb65e11cu128);
    for i in 0..2 { require_eq(inputs[i].owner.nullifier_pk(),pool_nk); }
    for i in 0..2 { require_eq(outputs[i].owner.nullifier_pk(),pool_nk); }
    // A trader is paid to the key it pays from. The base set aside at graduation carries the pool's key.
    require_eq(trade*(outputs[2].owner.nullifier_pk()-inputs[2].owner.nullifier_pk()),z);
    require_eq(g*(outputs[2].owner.nullifier_pk()-pool_nk),z);
    for i in 0..2 { require_eq(anchors[i],ih[i]); }
    for i in 0..2 { require_eq(anchors[2+i],oh[i]); }
    let i2=chain2(ih);let o2=chain2(oh);require(i2!=z);require(o2!=z);
    let i3=poseidon(&[i2,ih[2]]).unwrap();let o3=poseidon(&[o2,oh[2]]).unwrap();
    require(trade*i3+(one-trade)!=z);require((one-o)*o3+o!=z);
    let ic=trade*i3+(one-trade)*i2;let oc=o*o2+(one-o)*o3;
    require_eq(anchors[4],poseidon(&[ic,oc,z,blinding]).unwrap());
}
V47A_RELATION
cat > "$C/host/tests/launch_profile.rs" <<'V47A_HOST_RUST'
//! V47A: the launchpad's mechanics as a relation of the private pool. Proof feasibility only: there is no GHOST
//! program for this relation in this gate, nothing signs for a pool address and nothing is settled. Synthetic keys
//! and assets; never deploy.
//!   market_math::*:        the tests of the launchpad's own market-math crate, compiled into this binary.
//!   relation_and_fixtures: three markets, one per fee tier. Every transition is computed twice: here, with the
//!                          remainders the relation needs, and by the launchpad's `swap_native`, `graduate` and
//!                          `native_fee_split`; then it becomes exact notes, an SDK transaction and a relation
//!                          witness. Six transitions exactly at a limit are accepted; the witnesses one unit
//!                          further, and every other witness the relation must refuse, are refused at the line
//!                          named for each. Every checkpoint is reopened from its statement and the pool key alone.
// The launchpad's module is included whole; this gate uses only part of it.
#![allow(dead_code)]
#[path="../../launchpad/crates/market-math/src/lib.rs"]
mod market_math;
use market_math::{MarketState,native_fee_split,NATIVE_FEE_TIERS};
use ghost_amm_note_binding::{LaunchTransitionInputs,state_hash,intent_hash,movement_anchors,key_commitment,next_pool_key,checkpoint_pad,
    SUPPLY,VIRTUAL_QUOTE,GRADUATION_QUOTE,QUOTE_CAP,MIN_CURVE_BASE,DUST,APPLICATION,CURVE,READY,POOL,OPEN,BUY,SELL,GRADUATE,CLAIM_PLATFORM,CLAIM_CREATOR};
use spr_circuit::{Field,SigningPubkey,UtxoOwner,to_bytes,from_bytes};
use spr_circuit::protocol::{Utxo as CircuitNote,UtxoMeta};
use spr_instruction::{derive_output_blinding_seed,derive_private_tx_blinding,derive_transact_output_blinding};
use spr_keypair::{ShieldedKeypair,ShieldedAddress,NullifierKey,X25519Pubkey};
use spr_hasher::{Hasher,Sha256};
use spr_transaction::{Utxo,Data,Mint,utxo::SppProofInputUtxo,instructions::transact::{ConfidentialTransaction,SppProofOutputUtxo,shape::canonical_shape}};
use solana_address::Address;
use solana_keypair::Keypair;
use std::{collections::HashSet,fs,path::{Path,PathBuf}};

const POOL_SEED:&[u8]=b"ghost-v47-launch-pool";
const EXPIRY:u64=1_900_000_000;
/// The three markets of this gate: (label, fee in basis points, base mint). The mints are synthetic addresses.
const MARKETS:[(&str,u64,[u8;32]);3]=[("t300",300,[67;32]),("t200",200,[68;32]),("t400",400,[69;32])];
/// Who acts: 0 the creator, 1 the platform's treasury, 2 and 3 two traders.
const ROLES:[&str;4]=["creator","platform","trader_a","trader_b"];
/// Published by the launchpad's V41 release review for a single buy that takes a fresh market exactly to
/// graduation: (fee tier, SOL paid, fee), then what graduation burns and what remains outstanding.
const PUBLISHED:[(u64,u64,u64);3]=[(200,12_285_990_070,245_719_802),(300,12_412_649_761,372_379_493),(400,12_541_948_196,501_677_928)];
const PUBLISHED_BURN:u64=50_724_637_681;
const PUBLISHED_OUTSTANDING:u64=949_275_362_319;

fn f(n:u64)->Field{Field::from(n)}
fn limbs(b:&[u8;32])->[Field;2]{[Field::from(u128::from_le_bytes(b[..16].try_into().unwrap())),Field::from(u128::from_le_bytes(b[16..].try_into().unwrap()))]}
fn le(x:Field)->[u8;32]{let mut b=to_bytes(&x);b.reverse();b}
fn hex(b:&[u8])->String{b.iter().map(|x|format!("{x:02x}")).collect()}
fn mint_of(base:&[u8;32])->Mint{Mint::new(Address::new_from_array(*base),2)}
/// Salts, seeds and the first pool key must be unguessable in use. Here they are derived from fixed labels so that
/// every run produces the same fixtures; 31 bytes of SHA-256 are below the field modulus.
fn prf(label:&str,n:u64)->Field{let mut h=Sha256::hashv(&[b"GHOST V47A fixture",label.as_bytes(),&n.to_le_bytes()]).unwrap();h[0]=0;from_bytes(&h).unwrap()}
/// The pool key that opens the checkpoint of state `version` of market `m` (1 is the state after opening). Whoever
/// opens the market chooses the first one; every later one is the successor of the one before.
fn pool_key(m:usize,version:u64)->Field{assert!(version>=1);let mut k=prf("pool-key",m as u64);for _ in 1..version{k=next_pool_key(k);}k}
fn plain(x:&LaunchTransitionInputs)->[Field;7]{[x.new[0],x.new[1],x.new[2],x.new[3],x.salt[1],x.outputs[0].blinding,x.outputs[1].blinding]}
/// The nonce of a checkpoint is the private transaction hash of its own transition.
fn encrypt(x:&mut LaunchTransitionInputs,k:Field,m:[Field;7]){for i in 0..7{x.checkpoint[i]=m[i]+checkpoint_pad(k,x.anchors[4],i as u64);}}
fn seal(x:&mut LaunchTransitionInputs,market:usize,version:u64){
    let open=version==0;let kp=if open{f(0)}else{pool_key(market,version)};let kn=pool_key(market,version+1);
    x.pool_key=[kp,kn];x.key=[if open{f(0)}else{key_commitment(kp)},key_commitment(kn)];let m=plain(x);encrypt(x,kn,m);
}
fn rehash(x:&mut LaunchTransitionInputs){
    x.prior=state_hash(x.config,x.old,x.phase[0],x.request[1],x.salt[0],x.key[0]);x.successor=state_hash(x.config,x.new,x.phase[1],x.request[1]+f(1),x.salt[1],x.key[1]);
    x.intent=intent_hash(x.prior,x.successor,x.owner,x.phase,x.request,x.amount,x.limit,x.delta,x.burned,x.salt[2]);let k=x.pool_key[1];let m=plain(x);encrypt(x,k,m)
}

/// One transition in plain numbers: what the relation takes as its private inputs.
#[derive(Clone,Debug)]
struct Row{op:u64,who:usize,bps:u64,old:[u64;4],new:[u64;4],phase:[u64;2],version:u64,window:[u64;2],amount:u64,limit:u64,delta:[u64;4],aux:[u64;3],flags:[u64;8],burned:u64,salt:[u64;3]}
fn ceil_fee(v:u64,bps:u64)->u64{u64::try_from((u128::from(v)*u128::from(bps)+9999)/10000).unwrap()}
fn follow(prev:&Row,op:u64,who:usize)->Row{
    Row{op,who,bps:prev.bps,old:prev.new,new:prev.new,phase:[prev.phase[1],prev.phase[1]],version:prev.version+1,window:[prev.window[0]+40,prev.window[1]+40],amount:0,limit:0,delta:[0;4],aux:[0;3],flags:[0;8],burned:0,salt:[prev.salt[1],prev.salt[1]+1,prev.salt[2]+1]}
}
fn open(market:usize,bps:u64)->Row{
    let s=10_000*(market as u64+1);
    Row{op:OPEN,who:0,bps,old:[0;4],new:[SUPPLY,0,0,0],phase:[CURVE,CURVE],version:0,window:[140,172],amount:SUPPLY,limit:0,delta:[0;4],aux:[0;3],flags:[1,0,0,0,0,0,0,0],burned:0,salt:[s+1,s+2,s+3]}
}
/// A buy of `amount` lamports or a sell of `amount` base units, priced here: floor price, fee rounded up, the
/// creator's fifth rounded down. Nothing is refused here: the launchpad's arithmetic and the relation do that.
fn trade(prev:&Row,who:usize,buy:bool,amount:u64,limit:u64)->Row{
    let mut r=follow(prev,if buy{BUY}else{SELL},who);let old=r.old;let pp=u64::from(r.phase[0]==POOL);let v=if pp==0{VIRTUAL_QUOTE}else{0};let bps=r.bps;
    let (out,fee,gross,rem,slack,base,quote)=if buy{
        let fee=ceil_fee(amount,bps);let net=amount-fee;let den=u128::from(old[1])+u128::from(v)+u128::from(net);let n=u128::from(old[0])*u128::from(net);
        let q=u64::try_from(n/den).unwrap();(q,fee,q,u64::try_from(n%den).unwrap(),fee*10000-amount*bps,old[0]-q,old[1]+net)
    }else{
        let den=u128::from(old[0])+u128::from(amount);let n=(u128::from(old[1])+u128::from(v))*u128::from(amount);
        let q=u64::try_from(n/den).unwrap();let fee=ceil_fee(q,bps);(q-fee,fee,q,u64::try_from(n%den).unwrap(),fee*10000-q*bps,old[0]+amount,old[1]-q)
    };
    let (part,r5)=if pp==0{(fee/5,fee%5)}else{(0,0)};let ready=u64::from(pp==0&&quote==GRADUATION_QUOTE);
    r.new=[base,quote,old[2]+fee-part,old[3]+part];r.phase[1]=r.phase[0]+ready;r.amount=amount;r.limit=limit;r.delta=[out,fee,gross,part];r.aux=[rem,slack,r5];
    r.flags=[0,u64::from(buy),u64::from(!buy),0,0,0,pp,ready];r
}
/// The quote a buyer pays for the net amount `need` to enter the reserve: the fee is taken from what is paid.
fn gross_for(need:u64,bps:u64)->u64{
    let guess=u64::try_from((u128::from(need)*10000+u128::from(10000-bps)-1)/u128::from(10000-bps)).unwrap();
    (guess.saturating_sub(3)..=guess+3).find(|g|g-ceil_fee(*g,bps)==need).expect("a payment whose net amount is exactly what the curve has left")
}
fn graduate(prev:&Row,who:usize)->Row{
    let mut r=follow(prev,GRADUATE,who);let old=r.old;let effective=u128::from(old[1])+u128::from(VIRTUAL_QUOTE);let n=u128::from(old[0])*u128::from(old[1]);
    let base=u64::try_from(n/effective).unwrap();r.new[0]=base;r.amount=old[0]-base;r.burned=r.amount;r.aux[0]=u64::try_from(n%effective).unwrap();r.phase[1]=POOL;r.flags=[0,0,0,1,0,0,0,0];r
}
fn claim(prev:&Row,who:usize,platform:bool)->Row{
    let mut r=follow(prev,if platform{CLAIM_PLATFORM}else{CLAIM_CREATOR},who);let k=if platform{2}else{3};
    r.amount=r.old[k];r.new[k]=0;r.flags=if platform{[0,0,0,0,1,0,0,0]}else{[0,0,0,0,0,1,0,0]};r
}

/// The launchpad's own state for the same market: its `MarketState` and the two fee ledgers its program keeps.
#[derive(Clone,Copy)]
struct Theirs{m:MarketState,platform:u64,creator:u64}
impl Theirs{
    fn new(bps:u64)->Self{Theirs{m:MarketState::new_native(SUPPLY,VIRTUAL_QUOTE,GRADUATION_QUOTE,u16::try_from(bps).unwrap()).unwrap(),platform:0,creator:0}}
    /// Applies the row with the launchpad's arithmetic and the rules its V41 program adds, and requires the same result.
    fn apply(&mut self,r:&Row,name:&str){
        let before=self.m;
        match r.op{
            OPEN=>{assert_eq!((before.base,before.quote,u64::from(before.phase),before.version),(r.new[0],r.new[1],r.phase[1],0),"{name}: a new market");}
            BUY|SELL=>{
                let buy=r.op==BUY;let q=before.swap_native(buy,r.amount,r.limit).unwrap_or_else(|e|panic!("{name}: the launchpad's swap_native refuses: {e:?}"));
                let (platform,creator)=native_fee_split(before.phase,q.fee).unwrap();
                assert_eq!((q.amount_out,q.fee,creator),(r.delta[0],r.delta[1],r.delta[3]),"{name}: output, fee and the creator's part");
                self.platform+=platform;self.creator+=creator;self.m=q.next;
                if buy{
                    // What the V41 program adds to the arithmetic for a buy: no overshoot of the graduation reserve, and the cap.
                    if before.phase==market_math::CURVE{assert!(q.next.quote<=GRADUATION_QUOTE,"{name}: overshoot");}
                    assert!(q.next.quote+self.platform+self.creator<=QUOTE_CAP,"{name}: cap");
                }
            }
            GRADUATE=>{let g=before.graduate().unwrap_or_else(|e|panic!("{name}: the launchpad's graduate refuses: {e:?}"));assert_eq!((g.next.base,g.base_to_burn),(r.new[0],r.amount),"{name}: pool base and burn");assert!(g.locked_lp>0);self.m=g.next;}
            CLAIM_PLATFORM=>{assert!(self.platform>0);assert_eq!(self.platform,r.amount,"{name}: platform ledger");self.platform=0;}
            CLAIM_CREATOR=>{assert!(self.creator>0);assert_eq!(self.creator,r.amount,"{name}: creator ledger");self.creator=0;}
            _=>unreachable!()
        }
        assert_eq!([self.m.base,self.m.quote,self.platform,self.creator,u64::from(self.m.phase)],[r.new[0],r.new[1],r.new[2],r.new[3],r.phase[1]],"{name}: state after, against the launchpad's arithmetic");
        // The launchpad counts a version per swap and graduation; a claim does not move its market version, and
        // opening is version 0 there. Here every transition moves the version: the checkpoint and the key move too.
    }
}

// A default-ring note: no ring program id. Its commitment differs from the Custom Ring note with the same opening.
fn note(owner:&ShieldedAddress,key:&NullifierKey,mint:Mint,amount:u64,index:u64,blinding:[u8;32])->SppProofInputUtxo{
    assert_eq!(key.pubkey().unwrap(),owner.nullifier_pubkey);
    let utxo=Utxo{owner:owner.signing_pubkey,asset:mint,amount,blinding,ring_program_id:None,data:Data::default()};
    let hash=utxo.hash(&owner.nullifier_pubkey,&[0;32],&[0;32],0).unwrap();
    let nullifier=key.nullifier(&hash,&blinding).unwrap();assert_ne!(nullifier,[0;32]);
    SppProofInputUtxo{address:false,utxo,nullifier_pubkey:owner.nullifier_pubkey,utxo_hash:hash,nullifier,data_hash:None,ring_data_hash:None,tree_id:0,leaf_index:index,cache_slot:None,compact:false}
}
fn default_ring()->Field{let r=from_bytes(&spr_transaction::utxo::program_id_proof_input_hash(&None).unwrap()).unwrap();assert_eq!(to_bytes(&r),[0;32]);r}
fn circuit_note(n:&SppProofInputUtxo,owner:&ShieldedAddress)->CircuitNote{
    let c=CircuitNote{owner:UtxoOwner::new(SigningPubkey::new(0x53,*owner.solana_address().unwrap().as_array()),from_bytes(&n.nullifier_pubkey).unwrap()),asset:*n.utxo.asset.asset.as_array(),amount:n.utxo.amount,blinding:from_bytes(&n.utxo.blinding).unwrap(),ring_program_id:default_ring(),tree_id:0,meta:UtxoMeta{nullifier:from_bytes(&n.nullifier).unwrap(),..Default::default()},..Default::default()};
    assert_eq!(to_bytes(&c.hash().unwrap()),n.utxo_hash,"relation and SDK commitments");c
}
fn placeholder(owner:&ShieldedAddress)->CircuitNote{
    CircuitNote{owner:UtxoOwner::new(SigningPubkey::new(0x53,*owner.solana_address().unwrap().as_array()),from_bytes(&owner.nullifier_pubkey).unwrap()),asset:*Mint::SOL.asset.as_array(),amount:0,blinding:f(777),ring_program_id:default_ring(),tree_id:0,..Default::default()}
}
fn statement(x:&LaunchTransitionInputs)->Vec<u8>{x.config.into_iter().chain([x.prior,x.successor]).chain(x.owner).chain(x.phase).chain(x.request).chain([x.intent]).chain(x.anchors).chain(x.key).chain(x.checkpoint).chain([x.burned]).flat_map(le).collect()}
fn write_fixture(root:&Path,name:&str,x:&LaunchTransitionInputs){let p=statement(x);assert_eq!(p.len(),37*32);fs::write(root.join(format!("{name}.json")),x.to_json().unwrap()).unwrap();fs::write(root.join(format!("{name}.public.le")),p).unwrap();}
/// The relation itself, evaluated natively over these inputs: the same function `xark build` compiles. It panics on
/// the first unsatisfied constraint and names its line. The Groth16 prover remains the authority; this is an early,
/// readable check.
fn relation(x:&LaunchTransitionInputs){
    ghost_amm_note_binding::__launch_transition_entry(x.config,x.prior,x.successor,x.owner,x.phase,x.request,x.intent,x.anchors,x.key,x.checkpoint,x.burned,x.old,x.new,x.amount,x.limit,x.delta,x.aux,x.flags,x.salt,x.pool_key,x.inputs.clone(),x.outputs.clone(),x.private_blinding);
}
fn refused(x:&LaunchTransitionInputs)->bool{std::panic::catch_unwind(std::panic::AssertUnwindSafe(||relation(x))).is_err()}

struct Party{address:ShieldedAddress,key:NullifierKey}
struct Parties{actors:Vec<ShieldedKeypair>}
impl Parties{
    fn new()->Self{Parties{actors:(0..4u8).map(|i|ShieldedKeypair::from_keypair(&Keypair::new_from_array([141+i;32])).unwrap()).collect()}}
    fn address(&self,i:usize)->Address{self.actors[i].shielded_address().unwrap().solana_address().unwrap()}
    fn party(&self,i:usize)->Party{let k=&self.actors[i];Party{address:k.shielded_address().unwrap(),key:NullifierKey::from_secret(*k.nullifier_key.secret())}}
}
/// A market's pool address and the party that owns its reserve notes. The reserve's nullifier secret is the public
/// constant zero, so only a signature of the program address could authorize a spend; its viewing point is a hash
/// output nobody holds a secret for, and reserve notes are recovered from the proven checkpoint instead.
struct Pool{address:Address,party:Party,base:[u8;32],bps:u64,index:usize}
fn pool_of(index:usize)->Pool{
    let (_,bps,base)=MARKETS[index];
    let mut u=Sha256::hashv(&[b"GHOST V47 launch pool viewing point: no secret exists"]).unwrap();u[31]&=0x7f;let viewing=X25519Pubkey::from_u(u).unwrap();
    let (address,_)=Address::find_program_address(&[POOL_SEED,&base],&Address::new_from_array(APPLICATION));
    let key=NullifierKey::from_secret([0;31]);assert_eq!(key.pubkey().unwrap(),spr_interface::ZERO_NULLIFIER_PUBKEY);
    let party=Party{address:ShieldedAddress::for_pda(&address,key.pubkey().unwrap(),viewing),key};assert_eq!(party.address.solana_address().unwrap(),address);
    Pool{address,party,base,bps,index}
}
fn shape_of(op:u64)->(usize,usize){match op{OPEN=>(2,2),BUY|SELL=>(3,3),_=>(2,3)}}
/// Owner, asset and amount of the real outputs of a transition, in the relation's order.
fn outputs_of<'a>(row:&Row,pool:&'a Pool,actor:&'a Party)->Vec<(&'a Party,Mint,u64)>{
    let mint=mint_of(&pool.base);let mut v=vec![(&pool.party,mint,row.new[0]),(&pool.party,Mint::SOL,row.new[1]+row.new[2]+row.new[3]+DUST)];
    match row.op{OPEN=>{},BUY=>v.push((actor,mint,row.delta[0])),SELL=>v.push((actor,Mint::SOL,row.delta[0])),GRADUATE=>v.push((&pool.party,mint,row.amount)),_=>v.push((actor,Mint::SOL,row.amount))}
    v
}
/// The SDK transaction of one transition: the given inputs, then the outputs in the relation's order, padded to the
/// canonical proof shape. Returns the opened real outputs, the private transaction hash and its blinding.
fn transaction(row:&Row,inputs:&[SppProofInputUtxo],p:&Parties,pool:&Pool,seed:u64,next_index:u64)->(Vec<SppProofInputUtxo>,[u8;32],Field){
    let actor=p.party(row.who);let actor_address=p.address(row.who);let first=inputs[0].nullifier;
    let (n_in,n_out)=shape_of(row.op);assert_eq!(inputs.len(),n_in);assert!(inputs.iter().all(|n|n.utxo.ring_program_id.is_none()));
    let seed=to_bytes(&prf("transaction-seed",seed));let output_seed=derive_output_blinding_seed(&first,&seed).unwrap();let private_blinding=from_bytes(&derive_private_tx_blinding(&first,&seed).unwrap()).unwrap();
    // Every owner of an input signs the Solana transaction: a trader directly, the pool address only through a program.
    let mut tx=ConfidentialTransaction::from_proof_inputs_compact(inputs.to_vec(),actor_address).unwrap().with_blinding_seed(seed).unwrap().with_output_tree_id(0).unwrap().with_transaction_signers(&[actor_address,pool.address]);
    let wanted=outputs_of(row,pool,&actor);assert_eq!(wanted.len(),n_out);let mut opened=Vec::new();
    for (i,(party,asset,amount)) in wanted.iter().enumerate(){
        tx.add_output_utxo(SppProofOutputUtxo::new(*asset,*amount,party.address).unwrap()).unwrap();
        opened.push(note(&party.address,&party.key,*asset,*amount,next_index+i as u64,derive_transact_output_blinding(&first,&output_seed,i as u32).unwrap()));
    }
    let shape=canonical_shape(n_in,n_out).unwrap();tx.pad_utxos_with_empty_outputs(shape,&actor.address).unwrap();
    let finalized=tx.finalize(&actor.address).unwrap().with_expiry_unix_ts(EXPIRY);
    assert_eq!(finalized.input_utxos().len(),n_in);
    for (i,n) in opened.iter().enumerate(){assert_eq!(finalized.output_utxos()[i].hash(0).unwrap(),n.utxo_hash,"SDK output opening {i}");}
    for o in &finalized.output_utxos()[n_out..]{assert!(o.is_dummy()&&o.compact);}
    let hash=finalized.padding_independent_private_tx_hash().unwrap();
    let vk=p.actors[row.who].get_transaction_viewing_key(&first).unwrap();let proof_inputs=finalized.encrypt_with_viewing_key(&vk).unwrap();
    assert_eq!(proof_inputs.external_data.instruction_discriminator,spr_interface::instruction::tag::TRANSACT);assert_eq!(proof_inputs.padding_independent_private_tx_hash().unwrap(),hash);
    // Owner signers in input order: the pool address, then a trader.
    let expected:Vec<Address>=if n_in==2{vec![pool.address]}else{vec![pool.address,actor_address]};assert_eq!(proof_inputs.owner_signer_pubkeys().unwrap(),expected,"owner signers");
    (opened,hash,private_blinding)
}
fn config_of(p:&Parties,pool:&Pool)->[Field;11]{
    let pl=limbs(pool.address.as_array());let ml=limbs(&pool.base);let app=limbs(&APPLICATION);let c=limbs(p.address(0).as_array());let t=limbs(p.address(1).as_array());
    [pl[0],pl[1],ml[0],ml[1],app[0],app[1],f(pool.bps),c[0],c[1],t[0],t[1]]
}
/// The relation witness of one transition, bound to that exact SDK transaction.
fn build(row:&Row,inputs:&[SppProofInputUtxo],p:&Parties,pool:&Pool,seed:u64,next_index:u64)->(LaunchTransitionInputs,Vec<SppProofInputUtxo>){
    let actor=p.party(row.who);let (n_in,n_out)=shape_of(row.op);let (opened,hash,private_blinding)=transaction(row,inputs,p,pool,seed,next_index);
    let input_notes:[CircuitNote;3]=std::array::from_fn(|i|if i<2{circuit_note(&inputs[i],&pool.party.address)}else if i<n_in{circuit_note(&inputs[i],&actor.address)}else{placeholder(&actor.address)});
    let output_notes:[CircuitNote;3]=std::array::from_fn(|i|if i<2||(i<n_out&&row.op==GRADUATE){circuit_note(&opened[i],&pool.party.address)}else if i<n_out{circuit_note(&opened[i],&actor.address)}else{placeholder(&actor.address)});
    let anchors=movement_anchors(&input_notes,&output_notes,row.op,private_blinding);
    assert_eq!(to_bytes(&anchors[4]),hash,"relation anchor and SDK private transaction hash");
    let mut x=LaunchTransitionInputs{config:config_of(p,pool),prior:f(0),successor:f(0),owner:limbs(p.address(row.who).as_array()),phase:row.phase.map(f),request:[f(row.op),f(row.version),f(row.window[0]),f(row.window[1])],intent:f(0),anchors,key:[f(0);2],checkpoint:[f(0);7],burned:f(row.burned),
        old:row.old.map(f),new:row.new.map(f),amount:f(row.amount),limit:f(row.limit),delta:row.delta.map(f),aux:row.aux.map(f),flags:row.flags.map(f),salt:[prf("state-salt",row.salt[0]),prf("state-salt",row.salt[1]),prf("intent-salt",row.salt[2])],pool_key:[f(0);2],inputs:input_notes,outputs:output_notes,private_blinding};
    seal(&mut x,pool.index,row.version);rehash(&mut x);
    (x,opened)
}
struct Op{name:String,market:usize,row:Row,seed:u64,inputs:Vec<SppProofInputUtxo>,opened:Vec<SppProofInputUtxo>,app:LaunchTransitionInputs,next_index:u64}
struct Plan{ops:Vec<Op>,funded:Vec<SppProofInputUtxo>,theirs:Vec<Theirs>,locked_lp:u64}
/// Everything that is fixed before any proof exists: per market, the notes its creation and its traders deposit,
/// and its transitions, chained. Leaves are numbered in the order a ledger would append them.
fn plan(p:&Parties)->Plan{
    let tree=spr_interface::pda::tree(0);let mut ops:Vec<Op>=Vec::new();let mut funded:Vec<SppProofInputUtxo>=Vec::new();let mut next=0u64;let mut theirs=Vec::new();let mut locked_lp=0;
    for (m,(label,bps,_)) in MARKETS.iter().enumerate(){
        let pool=pool_of(m);let mint=mint_of(&pool.base);let mut their=Theirs::new(*bps);
        let mut deposit=|party:&Party,asset:Mint,amount:u64|->SppProofInputUtxo{let n=note(&party.address,&party.key,asset,amount,next,spr_interface::instruction::deposit_blinding(&tree.to_bytes(),next).unwrap());next+=1;n};
        // Creation: the whole supply and one lamport, deposited for the pool address. Then what the traders bring.
        let supply=deposit(&pool.party,mint,SUPPLY);let dust=deposit(&pool.party,Mint::SOL,DUST);
        let a=p.party(2);let b=p.party(3);
        // (name, row, the actor's input note if any)
        let mut steps:Vec<(String,Row,Option<SppProofInputUtxo>)>=Vec::new();
        let o=open(m,*bps);steps.push(("open".into(),o.clone(),None));
        if m==0{
            let pay_a=deposit(&a,Mint::SOL,1_000_000_000);let pay_b=deposit(&b,Mint::SOL,2_500_000_000);
            // trader_a asks for no less than exactly what the curve pays for one SOL.
            let least=trade(&o,2,true,1_000_000_000,1).delta[0];
            let r1=trade(&o,2,true,1_000_000_000,least);assert_eq!(r1.delta[0],r1.limit);steps.push(("buy_a".into(),r1.clone(),Some(pay_a)));
            let r2=trade(&r1,3,true,2_500_000_000,1);steps.push(("buy_b".into(),r2.clone(),Some(pay_b)));
            // trader_a sells everything it bought: the note the first buy paid it. (The note itself is taken below.)
            let r3=trade(&r2,2,false,r1.delta[0],1);steps.push(("sell_a".into(),r3.clone(),None));
            let r4=claim(&r3,0,false);steps.push(("claim_creator".into(),r4.clone(),None));
            // trader_b buys exactly what the curve has left: the market is ready.
            let gross=gross_for(GRADUATION_QUOTE-r4.new[1],*bps);let pay=deposit(&b,Mint::SOL,gross);
            let r5=trade(&r4,3,true,gross,1);assert_eq!((r5.new[1],r5.phase[1]),(GRADUATION_QUOTE,READY));steps.push(("buy_to_graduation".into(),r5.clone(),Some(pay)));
            // Anybody may ask for graduation: here trader_a does.
            let r6=graduate(&r5,2);steps.push(("graduate".into(),r6.clone(),None));
            // trader_a buys with all the room the cap leaves: reserve and unpaid fees are then 25 SOL exactly.
            let room=QUOTE_CAP-(r6.new[1]+r6.new[2]+r6.new[3]);let pay=deposit(&a,Mint::SOL,room);
            let r7=trade(&r6,2,true,room,1);assert_eq!(r7.new[1]+r7.new[2]+r7.new[3],QUOTE_CAP);steps.push(("pool_buy".into(),r7.clone(),Some(pay)));
            // trader_b sells what its first buy paid it.
            let r8=trade(&r7,3,false,r2.delta[0],1);steps.push(("pool_sell".into(),r8.clone(),None));
            let r9=claim(&r8,1,true);steps.push(("claim_platform".into(),r9.clone(),None));
            let r10=claim(&r9,0,false);steps.push(("claim_creator_again".into(),r10,None));
        }else{
            // One buy whose net amount equals the virtual quote -- it buys exactly half the supply -- and the sale of
            // all of it: the curve pays back the whole real quote it took, and the reserve is empty again.
            let paid=gross_for(VIRTUAL_QUOTE,*bps);let pay=deposit(&a,Mint::SOL,paid);
            let r1=trade(&o,2,true,paid,1);assert_eq!((r1.new[1],r1.delta[0],r1.aux[0]),(VIRTUAL_QUOTE,SUPPLY/2,0));steps.push(("buy".into(),r1.clone(),Some(pay)));
            let r2=trade(&r1,2,false,r1.delta[0],1);assert_eq!((r2.new[0],r2.new[1],r2.delta[2]),(SUPPLY,0,VIRTUAL_QUOTE),"the whole real quote reserve leaves with the last sell");steps.push(("sell_all".into(),r2,None));
        }
        let first=ops.len();
        for (k,(name,row,pay)) in steps.into_iter().enumerate(){
            let full=format!("{label}_{name}");their.apply(&row,&full);
            if row.op==GRADUATE{locked_lp=market_math::sqrt_u128(u128::from(row.new[0])*u128::from(row.new[1]));}
            let mut inputs=if k==0{vec![supply.clone(),dust.clone()]}else{let prev=&ops[ops.len()-1];vec![prev.opened[0].clone(),prev.opened[1].clone()]};
            match (row.op,pay){
                (BUY,Some(n))=>inputs.push(n),
                // What a seller sells is the note an earlier buy paid it: the third output of that buy.
                (SELL,None)=>{let bought=ops[first..].iter().find(|o|o.row.op==BUY&&o.row.who==row.who&&o.row.delta[0]==row.amount).expect("the buy that paid this note");inputs.push(bought.opened[2].clone());}
                (BUY,None)|(SELL,Some(_))=>unreachable!(),_=>{}
            }
            let seed=47_000+100*m as u64+k as u64;let (app,opened)=build(&row,&inputs,p,&pool,seed,next);
            if k>0{let prev=&ops[ops.len()-1];assert_eq!(prev.app.successor,app.prior,"{full}: chained state");assert_eq!(prev.app.anchors[2..4],app.anchors[..2],"{full}: chained reserve notes");assert_eq!(prev.app.key[1],app.key[0],"{full}: chained key");}
            ops.push(Op{name:full,market:m,row,seed,inputs,opened:opened.clone(),app,next_index:next});next+=opened.len() as u64;
        }
        funded.push(supply);funded.push(dust);theirs.push(their);
    }
    let mut seen=HashSet::new();for n in ops.iter().flat_map(|o|o.inputs.iter().chain(o.opened.iter())){seen.insert(n.utxo_hash);}
    let spent:Vec<[u8;32]>=ops.iter().flat_map(|o|o.inputs.iter()).map(|n|n.nullifier).collect();assert_eq!(spent.iter().collect::<HashSet<_>>().len(),spent.len(),"a note is spent once");
    Plan{ops,funded,theirs,locked_lp}
}

/// The seven plaintext elements of a checkpoint, from a transition's public statement and a pool key.
fn fe(public:&[u8],i:usize)->Field{let mut b:[u8;32]=public[32*i..32*i+32].try_into().unwrap();b.reverse();from_bytes(&b).unwrap()}
fn decrypt(public:&[u8],k:Field)->[Field;7]{std::array::from_fn(|i|fe(public,29+i)-checkpoint_pad(k,fe(public,26),i as u64))}
/// Accepts decrypted elements only if they reproduce what the statement proves: the successor state hash (which
/// contains the commitment of the key that opens it) and both reserve anchors. Returns the reserves and ledgers,
/// the state salt and the two reserve notes ready to spend.
fn opens(public:&[u8],m:[Field;7],pool:&Pool,first_leaf:u64)->Option<([u64;4],Field,Vec<SppProofInputUtxo>)>{
    let small=|v:&Field|{let b=to_bytes(v);if b[..24].iter().any(|z|*z!=0){None}else{Some(u64::from_be_bytes(b[24..].try_into().unwrap()))}};
    let x=[small(&m[0])?,small(&m[1])?,small(&m[2])?,small(&m[3])?];
    let config:[Field;11]=std::array::from_fn(|i|fe(public,i));
    if state_hash(config,x.map(f),fe(public,16),fe(public,18)+f(1),m[4],fe(public,28))!=fe(public,12){return None}
    let quote=x[1].checked_add(x[2])?.checked_add(x[3])?.checked_add(DUST)?;
    let notes:Vec<SppProofInputUtxo>=(0..2).map(|j|note(&pool.party.address,&pool.party.key,if j==0{mint_of(&pool.base)}else{Mint::SOL},if j==0{x[0]}else{quote},first_leaf+j as u64,to_bytes(&m[5+j]))).collect();
    if notes[0].utxo_hash!=to_bytes(&fe(public,24))||notes[1].utxo_hash!=to_bytes(&fe(public,25)){return None}
    Some((x,m[4],notes))
}
/// Cold start: the statement names the commitment of the key that opens it. A key that does not match is refused
/// before anything is decrypted.
fn reopen(public:&[u8],k:Field,pool:&Pool,first_leaf:u64)->Option<([u64;4],Field,Vec<SppProofInputUtxo>)>{
    if key_commitment(k)!=fe(public,28){return None}
    opens(public,decrypt(public,k),pool,first_leaf)
}

/// The remainders and the fee slack that a witness's own numbers imply, computed in the field. For an accepted
/// transition they are the ones it carries; for a bent one they come out negative or too large, and the relation
/// must refuse them as such.
fn matched(x:&mut LaunchTransitionInputs){
    let (b,t,g,pp)=(x.flags[1],x.flags[2],x.flags[3],x.flags[6]);let trade=b+t;let curve=trade*(f(1)-pp);let veff=curve*f(VIRTUAL_QUOTE);
    let (fee,gross,part)=(x.delta[1],x.delta[2],x.delta[3]);let net=x.amount-fee;
    let den=b*(x.old[1]+veff+net)+t*(x.old[0]+x.amount);let numerator=b*x.old[0]*net+t*(x.old[1]+veff)*x.amount;
    x.aux=[trade*(numerator-den*gross)+g*(x.old[0]*x.old[1]-x.new[0]*(x.old[1]+f(VIRTUAL_QUOTE))),trade*(fee*f(10000)-(b*x.amount+t*gross)*x.config[6]),curve*(fee-f(5)*part)];
}
/// A trade priced off the launchpad's arithmetic by a unit: the fee, the gross output or the creator's part is
/// moved, and everything that follows from it is computed from the moved value.
fn bent_trade(prev:&Row,who:usize,buy:bool,amount:u64,fee_shift:i64,gross_shift:i64,part_shift:i64)->Row{
    let mut r=follow(prev,if buy{BUY}else{SELL},who);let old=r.old;let pp=u64::from(r.phase[0]==POOL);let v=if pp==0{VIRTUAL_QUOTE}else{0};let bps=r.bps;
    let (out,fee,gross,base,quote)=if buy{
        let fee=ceil_fee(amount,bps).wrapping_add_signed(fee_shift);let net=amount.wrapping_sub(fee);
        let q=u64::try_from(u128::from(old[0])*u128::from(net)/(u128::from(old[1])+u128::from(v)+u128::from(net))).unwrap().wrapping_add_signed(gross_shift);(q,fee,q,old[0].wrapping_sub(q),old[1].wrapping_add(net))
    }else{
        let q=u64::try_from((u128::from(old[1])+u128::from(v))*u128::from(amount)/(u128::from(old[0])+u128::from(amount))).unwrap().wrapping_add_signed(gross_shift);
        let fee=ceil_fee(q,bps).wrapping_add_signed(fee_shift);(q.wrapping_sub(fee),fee,q,old[0].wrapping_add(amount),old[1].wrapping_sub(q))
    };
    let part=if pp==0{(fee/5).wrapping_add_signed(part_shift)}else{0};let ready=u64::from(pp==0&&quote==GRADUATION_QUOTE);
    r.new=[base,quote,old[2].wrapping_add(fee).wrapping_sub(part),old[3].wrapping_add(part)];r.phase[1]=r.phase[0]+ready;r.amount=amount;r.limit=1;r.delta=[out,fee,gross,part];
    r.flags=[0,u64::from(buy),u64::from(!buy),0,0,0,pp,ready];r
}

/// The notes of a transition with the numbers of another row for the same request: every amount follows the row,
/// the remainders are the ones those numbers imply, and anchors, hashes and checkpoint are computed again. The row
/// may start from another state than the transition did: that state is then what the witness claims as its prior.
fn renumbered(o:&Op,r:&Row)->LaunchTransitionInputs{
    assert_eq!((r.op,r.version),(o.row.op,o.row.version));let mut x=o.app.clone();
    x.old=r.old.map(f);x.inputs[0].amount=r.old[0];x.inputs[1].amount=r.old[1]+r.old[2]+r.old[3]+DUST;x.new=r.new.map(f);x.amount=f(r.amount);x.limit=f(r.limit);x.delta=r.delta.map(f);x.flags=r.flags.map(f);x.phase=r.phase.map(f);x.burned=f(r.burned);
    x.outputs[0].amount=r.new[0];x.outputs[1].amount=r.new[1].wrapping_add(r.new[2]).wrapping_add(r.new[3]).wrapping_add(DUST);
    if r.op==BUY||r.op==SELL{x.inputs[2].amount=r.amount;x.outputs[2].amount=r.delta[0];}else{x.outputs[2].amount=r.amount;}
    matched(&mut x);x.anchors=movement_anchors(&x.inputs,&x.outputs,r.op,x.private_blinding);rehash(&mut x);x
}
/// The least number of base units whose sale from the state after `prev` is priced at `gross` lamports.
fn units_priced_at(prev:&Row,gross:u64)->u64{
    let (b,q)=(u128::from(prev.new[0]),u128::from(prev.new[1])+u128::from(if prev.phase[1]==POOL{0}else{VIRTUAL_QUOTE}));
    (1..1_000_000u64).find(|k|q*u128::from(*k)/(b+u128::from(*k))==u128::from(gross)).expect("a small sale at that price")
}
/// A curve with 2,000 base units left and nothing else: a state no market of this gate reaches, used to meet the
/// floor of the curve from both sides.
fn nearly_sold_out(open:&Op)->Row{let mut prev=open.row.clone();prev.new[0]=2*MIN_CURVE_BASE;prev}
/// What trader_b must pay before the last buy of the curve for the reserve to end `short` lamports under graduation.
fn payment_short_of_graduation(before:&Row,short:u64)->u64{gross_for(GRADUATION_QUOTE-before.new[1]-short,before.bps)}

/// Transitions exactly at the edge of a rule: the relation must accept each, and `negatives` holds its neighbour
/// one unit further, which it must refuse. None is part of a market's chain, and three start from a state no
/// market of this gate reaches (the witness claims that state as its prior; nothing else about it is assumed).
fn limits(plan:&Plan)->Vec<(&'static str,LaunchTransitionInputs)>{
    let ops=&plan.ops;let by=|name:&str|ops.iter().find(|o|o.name==name).unwrap_or_else(||panic!("{name}"));
    let open=by("t300_open");let buy=by("t300_buy_a");let buy_b=by("t300_buy_b");let sell=by("t300_sell_a");let claim_c=by("t300_claim_creator");let last=by("t300_buy_to_graduation");let grad=by("t300_graduate");
    let mut v:Vec<(&'static str,LaunchTransitionInputs)>=Vec::new();
    // The fee takes one of two lamports; the other buys something.
    {let row=bent_trade(&open.row,2,true,2,0,0,0);assert_eq!((row.delta[1],row.new[1]),(1,1));assert!(row.delta[0]>=1);v.push(("buy_of_two_lamports",renumbered(buy,&row)));}
    // Two lamports of proceeds, one of them the fee: the seller is paid exactly one.
    {let row=bent_trade(&buy_b.row,2,false,units_priced_at(&buy_b.row,2),0,0,0);assert_eq!((row.delta[2],row.delta[1],row.delta[0]),(2,1,1));v.push(("sell_that_pays_one_lamport",renumbered(sell,&row)));}
    // The buy takes exactly half of the 2,000 units: the curve is left with its floor.
    {let row=bent_trade(&nearly_sold_out(open),2,true,gross_for(VIRTUAL_QUOTE,300),0,0,0);assert_eq!((row.delta[0],row.new[0]),(MIN_CURVE_BASE,MIN_CURVE_BASE));v.push(("buy_down_to_the_curve_floor",renumbered(buy,&row)));}
    // One lamport short of graduation: the market stays on the curve.
    {let row=bent_trade(&claim_c.row,3,true,payment_short_of_graduation(&claim_c.row,1),0,0,0);assert_eq!((row.new[1],row.phase[1],row.flags[7]),(GRADUATION_QUOTE-1,CURVE,0));v.push(("buy_to_one_lamport_before_graduation",renumbered(last,&row)));}
    // Ready with exactly the floor of the curve left.
    {let mut prev=last.row.clone();prev.new[0]=MIN_CURVE_BASE;let row=graduate(&prev,2);assert!(row.new[0]>=1&&row.amount>=1);v.push(("graduation_at_the_curve_floor",renumbered(grad,&row)));}
    // One lamport owed to the creator, and claimed.
    {let mut prev=sell.row.clone();prev.new[3]=1;let row=claim(&prev,0,false);assert_eq!((row.amount,row.new[3]),(1,0));v.push(("claim_of_one_lamport",renumbered(claim_c,&row)));}
    v
}

/// Witnesses the relation must refuse, each with the constraint that must be the first it does not satisfy (a
/// piece of that line of the relation source). Each differs from an accepted transition in one respect; whatever
/// follows from the changed value -- notes, anchors, state hashes, intent, checkpoint -- is recomputed, so that
/// nothing but the named defect can be the reason.
fn negatives(p:&Parties,plan:&Plan)->Vec<(&'static str,&'static str,LaunchTransitionInputs)>{
    let ops=&plan.ops;let by=|name:&str|ops.iter().find(|o|o.name==name).unwrap_or_else(||panic!("{name}"));
    let pool=pool_of(0);let mut cases:Vec<(&'static str,&'static str,LaunchTransitionInputs)>=Vec::new();
    // A transition with other numbers, rebuilt as a whole: notes, SDK transaction, hashes and checkpoint all follow.
    let rebuilt=|o:&Op,row:&Row,inputs:&[SppProofInputUtxo]|build(row,inputs,p,&pool,o.seed,o.next_index).0;
    // The same transition with one value of its witness changed and everything derived from the witness recomputed.
    let edited=|o:&Op,edit:&dyn Fn(&mut LaunchTransitionInputs)|{let mut x=o.app.clone();edit(&mut x);rehash(&mut x);x};
    // The same, where the change reaches into a note: anchors and private hash are recomputed over the notes as they are.
    let renoted=|o:&Op,edit:&dyn Fn(&mut LaunchTransitionInputs)|{let mut x=o.app.clone();edit(&mut x);x.anchors=movement_anchors(&x.inputs,&x.outputs,o.row.op,x.private_blinding);rehash(&mut x);x};
    let open=by("t300_open");let buy=by("t300_buy_a");let buy_b=by("t300_buy_b");let sell=by("t300_sell_a");let last=by("t300_buy_to_graduation");let grad=by("t300_graduate");
    let pool_buy=by("t300_pool_buy");let pool_sell=by("t300_pool_sell");let claim_p=by("t300_claim_platform");let claim_c=by("t300_claim_creator");
    let ring=from_bytes(&spr_transaction::utxo::program_id_proof_input_hash(&Some(Address::new_from_array([76;32]))).unwrap()).unwrap();
    // ---- the price
    const PRICE:&str="require_eq(trade*(numerator-den*gross-aux[0]),z);";const NEVER_NEGATIVE:&str="for i in 0..3 { r64(aux[i]); }";const REMAINDER:&str="r64(trade*(den-one-aux[0]));";
    cases.push(("buy_pays_out_one_unit_more",PRICE,renoted(buy,&|x|{x.delta[0]=x.delta[0]+f(1);x.delta[2]=x.delta[2]+f(1);x.new[0]=x.new[0]-f(1);x.outputs[2].amount=x.outputs[2].amount+1;x.outputs[0].amount=x.outputs[0].amount-1;})));
    // One unit less than the price, the remainder left as it was: the reserve keeps what the trader was owed.
    {let mut x=renumbered(buy,&bent_trade(&open.row,2,true,buy.row.amount,0,-1,0));x.aux[0]=buy.app.aux[0];cases.push(("buy_pays_out_one_unit_less",PRICE,x));}
    {let mut x=renumbered(sell,&bent_trade(&buy_b.row,2,false,sell.row.amount,0,-1,0));x.aux[0]=sell.app.aux[0];cases.push(("sell_priced_one_lamport_less",PRICE,x));}
    cases.push(("buy_pays_out_one_unit_more_with_the_remainder_to_match",NEVER_NEGATIVE,renumbered(buy,&bent_trade(&open.row,2,true,buy.row.amount,0,1,0))));
    cases.push(("buy_pays_out_one_unit_less_with_the_remainder_to_match",REMAINDER,renumbered(buy,&bent_trade(&open.row,2,true,buy.row.amount,0,-1,0))));
    cases.push(("buy_output_differs_from_the_priced_amount","require_eq(b*(out-gross),z);",renoted(buy_b,&|x|{x.delta[0]=x.delta[0]+f(1);x.new[0]=x.new[0]-f(1);x.outputs[2].amount=x.outputs[2].amount+1;x.outputs[0].amount=x.outputs[0].amount-1;})));
    cases.push(("buy_output_one_unit_less_than_the_priced_amount","require_eq(b*(out-gross),z);",renoted(buy_b,&|x|{x.delta[0]=x.delta[0]-f(1);x.new[0]=x.new[0]+f(1);x.outputs[2].amount=x.outputs[2].amount-1;x.outputs[0].amount=x.outputs[0].amount+1;})));
    cases.push(("sell_pays_out_one_lamport_more","require_eq(t*(out+fee-gross),z);",renoted(sell,&|x|{x.delta[0]=x.delta[0]+f(1);x.outputs[2].amount=x.outputs[2].amount+1;})));
    cases.push(("sell_pays_out_one_lamport_more_with_the_remainder_to_match",NEVER_NEGATIVE,renumbered(sell,&bent_trade(&buy_b.row,2,false,sell.row.amount,0,1,0))));
    cases.push(("sell_pays_out_one_lamport_less_with_the_remainder_to_match",REMAINDER,renumbered(sell,&bent_trade(&buy_b.row,2,false,sell.row.amount,0,-1,0))));
    // ---- the fee
    const FEE:&str="require_eq(trade*(fee*f(10000)-fee_base*bps-aux[1]),z);";const SLACK:&str="r64(trade*(f(9999)-aux[1]));";
    // The fee one lamport short and everything after it computed from that fee; only the slack is the honest one.
    {let mut x=renumbered(buy,&bent_trade(&open.row,2,true,buy.row.amount,-1,0,0));x.aux[1]=buy.app.aux[1];cases.push(("buy_fee_one_lamport_short",FEE,x));}
    cases.push(("buy_fee_one_lamport_short_with_the_slack_to_match",NEVER_NEGATIVE,renumbered(buy,&bent_trade(&open.row,2,true,buy.row.amount,-1,0,0))));
    cases.push(("buy_fee_one_lamport_more_with_the_slack_to_match",SLACK,renumbered(buy,&bent_trade(&open.row,2,true,buy.row.amount,1,0,0))));
    {let mut x=renumbered(sell,&bent_trade(&buy_b.row,2,false,sell.row.amount,-1,0,0));x.aux[1]=sell.app.aux[1];cases.push(("sell_fee_one_lamport_short",FEE,x));}
    cases.push(("sell_fee_one_lamport_short_with_the_slack_to_match",NEVER_NEGATIVE,renumbered(sell,&bent_trade(&buy_b.row,2,false,sell.row.amount,-1,0,0))));
    cases.push(("sell_fee_one_lamport_more_with_the_slack_to_match",SLACK,renumbered(sell,&bent_trade(&buy_b.row,2,false,sell.row.amount,1,0,0))));
    // A whole trade at 2.5%: fee, price, split and state all follow that rate.
    {let mut prev=open.row.clone();prev.bps=250;let mut x=renumbered(buy,&bent_trade(&prev,2,true,buy.row.amount,0,0,0));x.config[6]=f(250);matched(&mut x);rehash(&mut x);
     cases.push(("fee_tier_of_250_basis_points","require_eq((bps-f(200))*(bps-f(300))*(bps-f(400)),z);",x));}
    // ---- who is owed the fee
    const PLATFORM:&str="require_eq(moved*(new[2]-old[2]-trade*(fee-creator_part)+cp*old[2]),z);";const QUOTE:&str="require_eq(moved*(new[1]-old[1]-b*net+t*gross),z);";
    const SPLIT:&str="require_eq(curve*(fee-f(5)*creator_part-aux[2]),z);";
    cases.push(("fee_not_owed_to_anyone",PLATFORM,edited(buy,&|x|{x.new[2]=x.old[2];x.new[3]=x.old[3];})));
    cases.push(("platform_fee_one_lamport_short",PLATFORM,renoted(buy,&|x|{x.new[2]=x.new[2]-f(1);x.outputs[1].amount=x.outputs[1].amount-1;})));
    cases.push(("fee_kept_in_the_reserve",QUOTE,edited(buy,&|x|{x.new[1]=x.new[1]+x.delta[1];x.new[2]=x.old[2];x.new[3]=x.old[3];})));
    cases.push(("creator_part_one_lamport_more",SPLIT,edited(buy,&|x|{x.delta[3]=x.delta[3]+f(1);x.new[3]=x.new[3]+f(1);x.new[2]=x.new[2]-f(1);})));
    cases.push(("creator_part_one_lamport_more_with_the_remainder_to_match",NEVER_NEGATIVE,renumbered(buy,&bent_trade(&open.row,2,true,buy.row.amount,0,0,1))));
    cases.push(("creator_part_one_lamport_less_with_the_remainder_to_match","r64(curve*(f(4)-aux[2]));",renumbered(buy,&bent_trade(&open.row,2,true,buy.row.amount,0,0,-1))));
    cases.push(("creator_part_withheld",SPLIT,edited(buy,&|x|{x.new[2]=x.new[2]+x.delta[3];x.new[3]=x.old[3];x.delta[3]=f(0);x.aux[2]=f(0);})));
    cases.push(("creator_part_not_credited","require_eq(moved*(new[3]-old[3]-trade*creator_part+cc*old[3]),z);",renoted(buy_b,&|x|{x.new[3]=x.old[3];x.outputs[1].amount=x.outputs[1].amount-buy_b.row.delta[3];})));
    cases.push(("creator_paid_after_graduation","require_eq(trade*pp*creator_part,z);",edited(pool_buy,&|x|{x.delta[3]=f(1);x.new[3]=x.new[3]+f(1);x.new[2]=x.new[2]-f(1);})));
    // ---- what a trade must amount to
    cases.push(("less_than_the_trader_asked_for","r64(trade*(out-limit));",edited(buy,&|x|{x.limit=x.delta[0]+f(1);})));
    cases.push(("trade_without_a_minimum","r64(trade*(limit-one));",edited(sell,&|x|{x.limit=f(0);})));
    // One lamport: the fee, rounded up, is all of it.
    cases.push(("buy_of_a_single_lamport","r64(b*(net-one));",renumbered(buy,&bent_trade(&open.row,2,true,1,0,0,0))));
    // The proceeds are one lamport, and the fee, rounded up, is that lamport.
    {let row=bent_trade(&buy_b.row,2,false,units_priced_at(&buy_b.row,1),0,0,0);assert_eq!((row.delta[2],row.delta[1],row.delta[0]),(1,1,0));
     cases.push(("sell_that_pays_nothing","r64(trade*(out-one));",renumbered(sell,&row)));}
    // A sale of more base than was ever bought would be paid more than the real quote the curve holds.
    // The reserve after it would be negative.
    const NOT_NEGATIVE:&str="for i in 0..4 { r64(old[i]);r64(new[i]);r64(request[i]);r64(delta[i]); }";
    {let more=sell.row.amount+buy_b.row.delta[0]+1_000_000_000;let row=bent_trade(&buy_b.row,2,false,more,0,0,0);assert!(row.delta[2]>row.old[1]);
     let mut x=renumbered(sell,&row);x.new[1]=x.old[1]-x.delta[2];rehash(&mut x);cases.push(("sell_for_more_than_the_real_quote",NOT_NEGATIVE,x));}
    // Two states no market reaches, to show what would stop a trade against them: a pool without base, where a
    // sale would be owed the whole quote reserve, and a pool without quote, where a buy would be owed the whole base.
    {let mut prev=pool_buy.row.clone();prev.new[0]=0;let row=bent_trade(&prev,3,false,pool_sell.row.amount,0,0,0);assert_eq!((row.delta[2],row.new[1]),(row.old[1],0));
     cases.push(("sell_into_a_pool_without_base","r64(t*(old[1]-gross-pp));",renumbered(pool_sell,&row)));}
    {let mut prev=grad.row.clone();prev.new[1]=0;let row=bent_trade(&prev,2,true,1_000_000_000,0,0,0);assert_eq!((row.delta[0],row.new[0]),(row.old[0],0));
     cases.push(("buy_from_a_pool_without_quote","r64(b*(old[0]-one-gross));",renumbered(pool_buy,&row)));}
    // ---- the curve and its end
    // From a curve with 2,000 base units left: the least payment that buys 1,001 of them.
    {let prev=nearly_sold_out(open);let net=(u128::from(MIN_CURVE_BASE+1)*u128::from(VIRTUAL_QUOTE)+u128::from(MIN_CURVE_BASE-2))/u128::from(MIN_CURVE_BASE-1);
     let row=bent_trade(&prev,2,true,gross_for(u64::try_from(net).unwrap(),300),0,0,0);assert_eq!((row.delta[0],row.new[0]),(MIN_CURVE_BASE+1,MIN_CURVE_BASE-1));
     cases.push(("buy_leaves_less_than_the_curve_floor","r64(curve*(new[0]-f(MIN_CURVE_BASE)));",renumbered(buy,&row)));}
    const NOT_PAST:&str="r64(curve*(one-ready)*(f(GRADUATION_QUOTE)-one-new[1]));";const READY_AT:&str="require_eq(curve*ready*(f(GRADUATION_QUOTE)-new[1]),z);";
    {let prev=by("t300_claim_creator");let over=gross_for(GRADUATION_QUOTE-prev.row.new[1]+1,300);let mut row=trade(&prev.row,3,true,over,1);assert_eq!(row.new[1],GRADUATION_QUOTE+1);row.flags[7]=0;row.phase[1]=CURVE;
     let mut inputs=last.inputs.clone();inputs[2]=note(&p.party(3).address,&p.party(3).key,Mint::SOL,over,inputs[2].leaf_index,to_bytes(&f(4711)));
     cases.push(("buy_one_lamport_past_graduation",NOT_PAST,rebuilt(last,&row,&inputs)));
     let mut ready=row.clone();ready.flags[7]=1;ready.phase[1]=READY;cases.push(("buy_past_graduation_declared_ready",READY_AT,rebuilt(last,&ready,&inputs)));}
    cases.push(("reaches_graduation_but_stays_on_the_curve",NOT_PAST,edited(last,&|x|{x.flags[7]=f(0);x.phase[1]=f(CURVE);})));
    cases.push(("declared_ready_before_graduation",READY_AT,edited(buy,&|x|{x.flags[7]=f(1);x.phase[1]=f(READY);})));
    {let before=by("t300_claim_creator");let mut row=bent_trade(&before.row,3,true,payment_short_of_graduation(&before.row,1),0,0,0);assert_eq!(row.new[1],GRADUATION_QUOTE-1);row.flags[7]=1;row.phase[1]=READY;
     cases.push(("declared_ready_one_lamport_before_graduation",READY_AT,renumbered(last,&row)));}
    // One lamport more than the room the cap leaves (the accepted pool buy uses all of it).
    {let paid=pool_buy.row.amount+1;let row=trade(&grad.row,2,true,paid,1);assert_eq!(row.new[1]+row.new[2]+row.new[3],QUOTE_CAP+1);
     let big=note(&p.party(2).address,&p.party(2).key,Mint::SOL,paid,pool_buy.inputs[2].leaf_index,to_bytes(&f(4712)));
     cases.push(("buy_above_the_cap","r64(b*(f(QUOTE_CAP)-new[1]-new[2]-new[3]));",rebuilt(pool_buy,&row,&[pool_buy.inputs[0].clone(),pool_buy.inputs[1].clone(),big])));}
    // ---- phases
    const FROM_CURVE:&str="require_eq((trade+g)*(one-pp)*(phase[0]-g),z);";const FROM_POOL:&str="require_eq((trade+g)*pp*(phase[0]-f(POOL)),z);";
    // A sale on the curve priced as the pool prices: without the virtual quote, and nothing for the creator.
    {let mut prev=buy_b.row.clone();prev.phase[1]=POOL;let mut row=bent_trade(&prev,2,false,sell.row.amount,0,0,0);row.phase=[CURVE,CURVE];assert_eq!((row.flags[6],row.delta[3]),(1,0));
     cases.push(("pool_price_claimed_on_the_curve",FROM_POOL,renumbered(sell,&row)));}
    cases.push(("curve_price_claimed_in_the_pool",FROM_CURVE,edited(pool_buy,&|x|{x.flags[6]=f(0);})));
    // trader_b sells while the market waits for graduation: the reserve notes are those graduation would spend.
    {let row=trade(&last.row,3,false,pool_sell.row.amount,1);assert_eq!(row.phase,[READY,READY]);
     cases.push(("trade_while_ready_to_graduate",FROM_CURVE,rebuilt(pool_sell,&row,&[grad.inputs[0].clone(),grad.inputs[1].clone(),pool_sell.inputs[2].clone()])));}
    // Graduation asked for after the second buy, with the reserve notes of that state.
    {let row=graduate(&buy_b.row,2);assert_eq!(row.phase,[CURVE,POOL]);cases.push(("graduation_before_the_curve_is_complete",FROM_CURVE,rebuilt(grad,&row,&[sell.inputs[0].clone(),sell.inputs[1].clone()])));}
    cases.push(("graduation_from_the_pool_phase",FROM_CURVE,edited(grad,&|x|{x.phase[0]=f(POOL);})));
    cases.push(("graduation_at_the_pool_price","require_eq(g*pp,z);",edited(grad,&|x|{x.phase[0]=f(POOL);x.flags[6]=f(1);})));
    cases.push(("graduation_stays_ready","require_eq(g*(phase[1]-f(POOL)),z);",edited(grad,&|x|{x.phase[1]=f(READY);})));
    cases.push(("trade_changes_the_phase_without_reaching_graduation","require_eq(trade*(phase[1]-phase[0]-ready),z);",edited(buy,&|x|{x.phase[1]=f(POOL);})));
    cases.push(("claim_changes_the_phase","require_eq(claim*(phase[1]-phase[0]),z);",edited(claim_p,&|x|{x.phase[1]=f(CURVE);})));
    cases.push(("claim_in_a_phase_that_does_not_exist","require_eq(claim*phase[0]*(phase[0]-one)*(phase[0]-f(POOL)),z);",edited(claim_p,&|x|{x.phase=[f(3),f(3)];})));
    cases.push(("claim_at_the_pool_price","require_eq((one-trade-g)*pp,z);",edited(claim_p,&|x|{x.flags[6]=f(1);})));
    cases.push(("ready_declared_by_a_claim","require_eq((one-curve)*ready,z);",edited(claim_c,&|x|{x.flags[7]=f(1);})));
    // ---- what only a trade has
    cases.push(("claim_with_a_limit","require_eq((one-trade)*limit,z);",edited(claim_c,&|x|{x.limit=f(1);})));
    cases.push(("claim_with_a_fee","for i in 0..4 { require_eq((one-trade)*delta[i],z); }",edited(claim_c,&|x|{x.delta[1]=f(1);})));
    cases.push(("claim_with_a_price_remainder","require_eq((one-trade-g)*aux[0],z);",edited(claim_c,&|x|{x.aux[0]=f(1);})));
    cases.push(("graduation_with_a_fee_slack","require_eq((one-trade)*aux[1],z);",edited(grad,&|x|{x.aux[1]=f(1);})));
    cases.push(("claim_with_a_split_remainder","require_eq((one-trade)*aux[2],z);",edited(claim_c,&|x|{x.aux[2]=f(1);})));
    cases.push(("split_remainder_in_the_pool","require_eq(trade*pp*aux[2],z);",edited(pool_buy,&|x|{x.aux[2]=f(1);})));
    // ---- the request
    cases.push(("two_operations_at_once","require_eq(o+b+t+g+cp+cc,one);",edited(buy,&|x|{x.flags[2]=f(1);})));
    // No operation at all: nothing is paid and no ledger moves, but the market is in the pool phase afterwards.
    {let mut x=claim_c.app.clone();x.flags=[f(0);8];x.request[0]=f(0);x.amount=f(1);x.new=x.old;x.phase[1]=f(POOL);x.outputs[1].amount=x.inputs[1].amount;x.outputs[2].amount=0;
     x.anchors=movement_anchors(&x.inputs,&x.outputs,claim_c.row.op,x.private_blinding);rehash(&mut x);cases.push(("no_operation_moves_the_phase","require_eq(o+b+t+g+cp+cc,one);",x));}
    // The buy that completes the curve with its ready flag at two: the market would be in the pool phase without graduation.
    cases.push(("graduation_skipped_by_a_flag_of_two","for i in 0..8 { bit(flags[i]); }",edited(last,&|x|{x.flags[7]=f(2);x.phase[1]=f(POOL);})));
    cases.push(("operation_code_of_another_operation","require_eq(request[0],b+f(2)*t+f(3)*g+f(4)*cp+f(5)*cc);",edited(buy,&|x|{x.request[0]=f(SELL);})));
    cases.push(("flag_that_is_not_a_bit","for i in 0..8 { bit(flags[i]); }",edited(buy,&|x|{x.flags[7]=f(2);})));
    cases.push(("window_of_34_slots","r64(f(32)-(request[3]-request[2]));",edited(buy,&|x|{x.request[3]=x.request[2]+f(33);})));
    cases.push(("window_that_ends_before_it_starts","r64(request[1]+one);r64(request[3]-request[2]);",edited(buy,&|x|{x.request[3]=x.request[2]-f(1);})));
    // ---- sizes
    let two64=Field::from(1u128<<64);let two128=Field::from(1u128<<127)*f(2);
    cases.push(("actor_limb_of_129_bits","r128(owner[0]);r128(owner[1]);",edited(buy,&|x|{x.owner[0]=x.owner[0]+two128;})));
    cases.push(("pool_address_limb_of_129_bits","for i in 0..6 { r128(config[i]); }",edited(buy,&|x|{x.config[0]=x.config[0]+two128;})));
    cases.push(("platform_limb_of_129_bits","for i in 7..11 { r128(config[i]); }",edited(buy,&|x|{x.config[9]=x.config[9]+two128;})));
    cases.push(("amount_of_65_bits","r64(amount);r64(limit);r64(burned);",edited(buy,&|x|{x.amount=x.amount+two64;})));
    cases.push(("quote_note_of_more_than_64_bits","r64(old[1]+old[2]+old[3]+f(DUST));r64(new[1]+new[2]+new[3]+f(DUST));",edited(buy,&|x|{x.new[1]=two64-f(1);})));
    cases.push(("sell_of_the_largest_64_bit_amount","r64(den);",renumbered(sell,&bent_trade(&buy_b.row,2,false,u64::MAX,0,0,0))));
    // ---- graduation
    const POOL_BASE:&str="require_eq(g*(old[0]*old[1]-new[0]*effective-aux[0]),z);";
    let bent_graduation=|shift:i64|{let mut r=graduate(&last.row,2);r.new[0]=r.new[0].wrapping_add_signed(shift);r.amount=r.old[0]-r.new[0];r.burned=r.amount;renumbered(grad,&r)};
    cases.push(("graduation_keeps_one_unit_more",POOL_BASE,renoted(grad,&|x|{x.new[0]=x.new[0]+f(1);x.amount=x.amount-f(1);x.burned=x.burned-f(1);x.outputs[0].amount=x.outputs[0].amount+1;x.outputs[2].amount=x.outputs[2].amount-1;})));
    cases.push(("graduation_keeps_one_unit_more_with_the_remainder_to_match",NEVER_NEGATIVE,bent_graduation(1)));
    cases.push(("graduation_keeps_one_unit_less_with_the_remainder_to_match","r64(g*(effective-one-aux[0]));",bent_graduation(-1)));
    cases.push(("graduation_burns_less_than_it_removes","require_eq(g*(old[0]-new[0]-amount),z);",renoted(grad,&|x|{x.amount=x.amount-f(1);x.burned=x.burned-f(1);x.outputs[2].amount=x.outputs[2].amount-1;})));
    // Two states no market reaches: ready to graduate below the curve's floor, and ready with a lamport missing.
    {let mut prev=last.row.clone();prev.new[0]=MIN_CURVE_BASE-1;cases.push(("graduation_of_a_curve_below_its_floor","r64(g*(old[0]-f(MIN_CURVE_BASE)));",renumbered(grad,&graduate(&prev,2))));}
    {let mut prev=last.row.clone();prev.new[1]=GRADUATION_QUOTE-1;cases.push(("graduation_with_less_than_the_graduation_reserve","r64(g*(old[1]-f(GRADUATION_QUOTE)));",renumbered(grad,&graduate(&prev,2))));}
    cases.push(("burn_reported_by_a_trade","require_eq(burned,g*amount);",edited(buy,&|x|{x.burned=f(1);})));
    cases.push(("graduation_burn_misreported","require_eq(burned,g*amount);",edited(grad,&|x|{x.burned=x.burned-f(1);})));
    cases.push(("graduation_takes_the_fees",PLATFORM,edited(grad,&|x|{x.new[2]=f(0);})));
    cases.push(("graduation_takes_from_the_reserve",QUOTE,edited(grad,&|x|{x.new[1]=x.new[1]-f(1);})));
    // ---- claims
    const WHOLE:&str="require_eq(claim*(amount-cp*old[2]-cc*old[3]),z);";
    // Somebody else asks, and is paid: the claim's note and the unused input slot are that wallet's.
    let impostor=|o:&Op,who:usize|{let mut x=o.app.clone();let a=p.party(who);x.owner=limbs(p.address(who).as_array());x.inputs[2]=placeholder(&a.address);
        let n=&o.opened[2];x.outputs[2]=circuit_note(&note(&a.address,&a.key,n.utxo.asset,n.utxo.amount,n.leaf_index,n.utxo.blinding),&a.address);
        x.anchors=movement_anchors(&x.inputs,&x.outputs,o.row.op,x.private_blinding);rehash(&mut x);x};
    cases.push(("claim_of_the_creator_by_a_trader","for i in 0..2 { require_eq(cc*(owner[i]-config[7+i]),z); }",impostor(claim_c,2)));
    cases.push(("claim_of_the_platform_by_the_creator","for i in 0..2 { require_eq(cp*(owner[i]-config[9+i]),z); }",impostor(claim_p,0)));
    // (the claimant's note and the quote reserve note carry the changed amounts; anchors and hashes follow)
    cases.push(("claim_of_one_lamport_more",WHOLE,renoted(claim_c,&|x|{x.amount=x.amount+f(1);x.outputs[2].amount=x.outputs[2].amount+1;})));
    cases.push(("claim_leaves_one_lamport_owed",WHOLE,renoted(claim_c,&|x|{x.amount=x.amount-f(1);x.new[3]=f(1);x.outputs[2].amount=x.outputs[2].amount-1;x.outputs[1].amount=x.outputs[1].amount+1;})));
    cases.push(("claim_of_the_creator_takes_the_platform_ledger",WHOLE,edited(claim_c,&|x|{x.amount=x.old[2];x.new[2]=f(0);x.new[3]=x.old[3];})));
    cases.push(("claim_touches_the_reserve",QUOTE,renoted(claim_p,&|x|{x.new[1]=x.new[1]-f(1);x.outputs[1].amount=x.outputs[1].amount-1;})));
    cases.push(("claim_touches_the_base_reserve","require_eq((trade+claim)*(new[0]-old[0]+b*out-t*amount),z);",renoted(claim_p,&|x|{x.new[0]=x.new[0]-f(1);x.outputs[0].amount=x.outputs[0].amount-1;})));
    cases.push(("platform_claim_clears_the_creator_ledger","require_eq(moved*(new[3]-old[3]-trade*creator_part+cc*old[3]),z);",{assert!(claim_p.row.old[3]>0);edited(claim_p,&|x|{x.new[3]=f(0);})}));
    // Nothing is owed and nothing is paid: every note and number agrees with that.
    cases.push(("claim_of_nothing","r64(amount-one);",renoted(claim_c,&|x|{x.old[3]=f(0);x.amount=f(0);x.inputs[1].amount=x.inputs[1].amount-x.outputs[2].amount;x.outputs[2].amount=0;})));
    // ---- opening
    cases.push(("open_with_one_unit_less","require_eq(o*(new[0]-f(SUPPLY)),z);",renoted(open,&|x|{x.new[0]=x.new[0]-f(1);x.outputs[0].amount=x.outputs[0].amount-1;})));
    cases.push(("open_with_fees_owed","for i in 1..4 { require_eq(o*new[i],z); }",renoted(open,&|x|{x.new[2]=f(1);x.outputs[1].amount=x.outputs[1].amount+1;})));
    cases.push(("open_over_an_existing_state","for i in 0..4 { require_eq(o*old[i],z); }",renoted(open,&|x|{x.old[1]=f(1);x.inputs[1].amount=x.inputs[1].amount+1;})));
    cases.push(("open_with_another_amount","require_eq(o*(amount-f(SUPPLY)),z);",edited(open,&|x|{x.amount=x.amount-f(1);})));
    cases.push(("open_from_the_ready_phase","require_eq(o*phase[0],z);",edited(open,&|x|{x.phase[0]=f(READY);})));
    cases.push(("open_in_the_pool_phase","require_eq(o*phase[1],z);",edited(open,&|x|{x.phase[1]=f(POOL);})));
    cases.push(("open_at_a_later_version","require_eq(o*request[1],z);",edited(open,&|x|{x.request[1]=f(1);})));
    cases.push(("open_with_a_prior_pool_key","require_eq(open*key[0],z);",edited(open,&|x|{x.pool_key[0]=f(5);x.key[0]=key_commitment(f(5));})));
    // ---- state hashes and intent
    cases.push(("prior_state_hash_of_another_state","require_eq(prior,state_hash(config,old,phase[0],request[1],salt[0],key[0]));",{let mut x=buy_b.app.clone();
        x.prior=state_hash(x.config,[x.old[0],x.old[1]+f(1),x.old[2],x.old[3]],x.phase[0],x.request[1],x.salt[0],x.key[0]);x.intent=intent_hash(x.prior,x.successor,x.owner,x.phase,x.request,x.amount,x.limit,x.delta,x.burned,x.salt[2]);x}));
    cases.push(("successor_keeps_the_version","require_eq(successor,state_hash(config,new,phase[1],request[1]+one,salt[1],key[1]));",{let mut x=buy_b.app.clone();
        x.successor=state_hash(x.config,x.new,x.phase[1],x.request[1],x.salt[1],x.key[1]);x.intent=intent_hash(x.prior,x.successor,x.owner,x.phase,x.request,x.amount,x.limit,x.delta,x.burned,x.salt[2]);x}));
    cases.push(("intent_of_another_limit","require_eq(intent,intent_hash(prior,successor,owner,phase,request,amount,limit,delta,burned,salt[2]));",{let mut x=buy_b.app.clone();
        x.intent=intent_hash(x.prior,x.successor,x.owner,x.phase,x.request,x.amount,x.limit+f(1),x.delta,x.burned,x.salt[2]);x}));
    // ---- notes
    const AMOUNT:&str="require_eq(Field::from(note.amount),amount);";const OWNER:&str="for i in 0..2 { require_eq(owner[i],who[i]); }";const RING:&str="require_eq(note.ring_program_id,f(0));";
    let lp_app=limbs(&[80;32]);
    cases.push(("application_id_of_the_lp_relation","for i in 4..6 { require_eq(config[i],app); }",edited(buy,&|x|{x.config[4]=lp_app[0];x.config[5]=lp_app[1];})));
    // A market whose base asset is the quote asset: both reserve notes and the buyer's note are lamports.
    cases.push(("base_asset_is_the_quote_asset","require(config[2]+config[3]!=z);",renoted(buy,&|x|{x.config[2]=f(0);x.config[3]=f(0);x.inputs[0].asset=[0;32];x.outputs[0].asset=[0;32];x.outputs[2].asset=[0;32];})));
    cases.push(("private_hash_without_a_blinding","require(blinding!=z);",renoted(buy,&|x|{x.private_blinding=f(0);})));
    // Graduation asked for in the name of the pool address itself (its unused input slot is then the pool's too).
    cases.push(("actor_is_the_pool_address","require((pool[0]!=owner[0]) || (pool[1]!=owner[1]));",renoted(grad,&|x|{x.owner=[x.config[0],x.config[1]];x.inputs[2]=placeholder(&pool.party.address);})));
    {let mut x=buy.app.clone();x.inputs[0].ring_program_id=ring;cases.push(("custom_ring_input_note",RING,x));}
    cases.push(("custom_ring_output_note",RING,renoted(buy,&|x|{x.outputs[2].ring_program_id=ring;})));
    {let mut x=buy.app.clone();x.inputs[0].blinding=x.inputs[0].blinding+f(1);cases.push(("reserve_input_not_the_anchored_note","for i in 0..2 { require_eq(anchors[i],ih[i]); }",x));}
    {let mut x=buy.app.clone();x.outputs[1].blinding=x.outputs[1].blinding+f(1);rehash(&mut x);cases.push(("reserve_output_not_the_anchored_note","for i in 0..2 { require_eq(anchors[2+i],oh[i]); }",x));}
    {let mut x=buy.app.clone();x.private_blinding=x.private_blinding+f(1);cases.push(("private_hash_of_another_transaction","require_eq(anchors[4],poseidon(&[ic,oc,z,blinding]).unwrap());",x));}
    // The statement names another note as the reserve it spends, or as the reserve it creates; the notes are untouched.
    {let mut x=buy.app.clone();x.anchors[0]=x.anchors[0]+f(1);cases.push(("anchor_of_another_reserve_input","for i in 0..2 { require_eq(anchors[i],ih[i]); }",x));}
    {let mut x=buy.app.clone();x.anchors[3]=x.anchors[3]+f(1);cases.push(("anchor_of_another_reserve_output","for i in 0..2 { require_eq(anchors[2+i],oh[i]); }",x));}
    // A note that is not a plain token note of tree 0 owned by a Solana key, with everything recomputed over it.
    cases.push(("trader_paid_with_a_padding_note","require_eq(Field::from(note.domain),Field::from(Utxo::default().domain));",renoted(buy,&|x|{x.outputs[2].domain=spr_interface::DUMMY_DOMAIN;})));
    cases.push(("note_of_another_tree","require_eq(Field::from(note.tree_id),f(0));",renoted(buy,&|x|{x.outputs[2].tree_id=1;})));
    cases.push(("note_with_data","require_eq(note.data_hash,f(0));",renoted(buy,&|x|{x.outputs[2].data_hash=f(1);})));
    cases.push(("note_with_ring_data","require_eq(note.ring_data_hash,f(0));",renoted(buy,&|x|{x.outputs[2].ring_data_hash=f(1);})));
    // A note that differs in its amount, with anchors and private hash recomputed over the notes as they are.
    cases.push(("quote_note_without_the_fees_owed",AMOUNT,renoted(buy_b,&|x|{x.outputs[1].amount=x.outputs[1].amount-1;})));
    cases.push(("quote_note_without_the_lamport_of_creation",AMOUNT,renoted(open,&|x|{x.outputs[1].amount=0;})));
    cases.push(("trader_paid_one_unit_more_than_stated",AMOUNT,renoted(buy,&|x|{x.outputs[2].amount=x.outputs[2].amount+1;})));
    cases.push(("buyer_pays_with_a_smaller_note",AMOUNT,renoted(buy,&|x|{x.inputs[2].amount=x.inputs[2].amount-1;})));
    cases.push(("reserve_input_smaller_than_the_state",AMOUNT,renoted(buy_b,&|x|{x.inputs[1].amount=x.inputs[1].amount-1;})));
    cases.push(("open_from_a_note_smaller_than_the_supply",AMOUNT,renoted(open,&|x|{x.inputs[0].amount=x.inputs[0].amount-1;})));
    cases.push(("base_set_aside_smaller_than_stated",AMOUNT,renoted(grad,&|x|{x.outputs[2].amount=x.outputs[2].amount-1;})));
    {let other=p.party(3);let mut x=buy.app.clone();let n=&buy.opened[2];let moved=note(&other.address,&other.key,n.utxo.asset,n.utxo.amount,n.leaf_index,n.utxo.blinding);x.outputs[2]=circuit_note(&moved,&other.address);
     x.anchors=movement_anchors(&x.inputs,&x.outputs,BUY,x.private_blinding);rehash(&mut x);cases.push(("trader_paid_to_another_wallet",OWNER,x));}
    {let actor=p.party(2);let mut x=grad.app.clone();let n=&grad.opened[2];let moved=note(&actor.address,&actor.key,n.utxo.asset,n.utxo.amount,n.leaf_index,n.utxo.blinding);x.outputs[2]=circuit_note(&moved,&actor.address);
     x.anchors=movement_anchors(&x.inputs,&x.outputs,GRADUATE,x.private_blinding);rehash(&mut x);cases.push(("base_set_aside_goes_to_whoever_asked",OWNER,x));}
    // A note with the right amount and the wrong owner or asset; `swapped` puts it in place and recomputes what follows.
    let swapped=|o:&Op,input:bool,slot:usize,owner:&Party,asset:Mint|{let mut x=o.app.clone();let n=if input{&o.inputs[slot]}else{&o.opened[slot]};
        let moved=circuit_note(&note(&owner.address,&owner.key,asset,n.utxo.amount,n.leaf_index,n.utxo.blinding),&owner.address);if input{x.inputs[slot]=moved}else{x.outputs[slot]=moved}
        x.anchors=movement_anchors(&x.inputs,&x.outputs,o.row.op,x.private_blinding);rehash(&mut x);x};
    const ASSET:&str="for i in 0..2 { require_eq(mint[i],asset[i]); }";
    cases.push(("trader_spends_a_note_of_another_wallet",OWNER,swapped(buy,true,2,&p.party(3),Mint::SOL)));
    cases.push(("new_base_reserve_owned_by_the_trader",OWNER,swapped(buy,false,0,&p.party(2),mint_of(&pool.base))));
    cases.push(("new_quote_reserve_owned_by_the_seller",OWNER,swapped(sell,false,1,&p.party(2),Mint::SOL)));
    cases.push(("claim_paid_to_another_wallet",OWNER,swapped(claim_c,false,2,&p.party(2),Mint::SOL)));
    cases.push(("claim_paid_in_the_base_asset",ASSET,swapped(claim_c,false,2,&p.party(0),mint_of(&pool.base))));
    cases.push(("seller_sells_a_note_of_the_quote_asset",ASSET,swapped(sell,true,2,&p.party(2),Mint::SOL)));
    cases.push(("buyer_pays_with_a_note_of_the_base_asset",ASSET,swapped(buy,true,2,&p.party(2),mint_of(&pool.base))));
    // The trader is paid in the quote asset for a buy: the note has the right owner and amount, the wrong asset.
    {let a=p.party(2);let mut x=buy.app.clone();let n=&buy.opened[2];let moved=note(&a.address,&a.key,Mint::SOL,n.utxo.amount,n.leaf_index,n.utxo.blinding);x.outputs[2]=circuit_note(&moved,&a.address);
     x.anchors=movement_anchors(&x.inputs,&x.outputs,BUY,x.private_blinding);rehash(&mut x);cases.push(("buyer_paid_in_the_quote_asset","for i in 0..2 { require_eq(mint[i],asset[i]); }",x));}
    {let badkey=NullifierKey::from_secret([1;31]);let a=p.party(2);let forged=ShieldedAddress::for_pda(&p.address(2),badkey.pubkey().unwrap(),a.address.viewing_pubkey);let mut x=buy.app.clone();let n=&buy.opened[2];
     let moved=note(&forged,&badkey,n.utxo.asset,n.utxo.amount,n.leaf_index,n.utxo.blinding);x.outputs[2]=circuit_note(&moved,&forged);
     x.anchors=movement_anchors(&x.inputs,&x.outputs,BUY,x.private_blinding);rehash(&mut x);cases.push(("trader_paid_to_a_key_it_does_not_pay_from","require_eq(trade*(outputs[2].owner.nullifier_pk()-inputs[2].owner.nullifier_pk()),z);",x));}
    // The base set aside at graduation under a key somebody holds: it could be spent without the program.
    {let badkey=NullifierKey::from_secret([1;31]);let forged=ShieldedAddress::for_pda(&pool.address,badkey.pubkey().unwrap(),pool.party.address.viewing_pubkey);let mut x=grad.app.clone();let n=&grad.opened[2];
     let moved=note(&forged,&badkey,n.utxo.asset,n.utxo.amount,n.leaf_index,n.utxo.blinding);x.outputs[2]=circuit_note(&moved,&forged);
     x.anchors=movement_anchors(&x.inputs,&x.outputs,GRADUATE,x.private_blinding);rehash(&mut x);cases.push(("base_set_aside_under_a_key_somebody_holds","require_eq(g*(outputs[2].owner.nullifier_pk()-pool_nk),z);",x));}
    // A reserve note under a key somebody holds: the one a transition spends, and the one it creates.
    {let badkey=NullifierKey::from_secret([1;31]);let forged=ShieldedAddress::for_pda(&pool.address,badkey.pubkey().unwrap(),pool.party.address.viewing_pubkey);let mut x=buy.app.clone();let n=&buy.inputs[0];
     let moved=note(&forged,&badkey,n.utxo.asset,n.utxo.amount,n.leaf_index,n.utxo.blinding);x.inputs[0]=circuit_note(&moved,&forged);
     x.anchors=movement_anchors(&x.inputs,&x.outputs,BUY,x.private_blinding);rehash(&mut x);cases.push(("reserve_input_under_a_key_somebody_holds","for i in 0..2 { require_eq(inputs[i].owner.nullifier_pk(),pool_nk); }",x));}
    {let badkey=NullifierKey::from_secret([1;31]);let forged=ShieldedAddress::for_pda(&pool.address,badkey.pubkey().unwrap(),pool.party.address.viewing_pubkey);let mut x=buy.app.clone();let n=&buy.opened[0];
     let moved=note(&forged,&badkey,n.utxo.asset,n.utxo.amount,n.leaf_index,n.utxo.blinding);x.outputs[0]=circuit_note(&moved,&forged);
     x.anchors=movement_anchors(&x.inputs,&x.outputs,BUY,x.private_blinding);rehash(&mut x);cases.push(("reserve_output_under_a_key_somebody_holds","for i in 0..2 { require_eq(outputs[i].owner.nullifier_pk(),pool_nk); }",x));}
    // ---- the pool key and the checkpoint. `buy_b` is the base case; everything except the named defect is consistent.
    const SEALED:&str="for i in 0..7 { require_eq(checkpoint[i],plain[i]+checkpoint_pad(pool_key[1],nonce,i as u64)); }";
    let add=&buy_b.app;let kn=add.pool_key[1];let other_key=add.pool_key[0]+f(1);
    let mut bad=add.clone();bad.pool_key=[other_key,next_pool_key(other_key)];bad.key[1]=key_commitment(bad.pool_key[1]);rehash(&mut bad);cases.push(("prior_pool_key_not_the_committed_one","require_eq((one-open)*(key[0]-key_commitment(pool_key[0])),z);",bad));
    let mut bad=add.clone();bad.pool_key[1]=kn+f(1);bad.key[1]=key_commitment(bad.pool_key[1]);rehash(&mut bad);cases.push(("next_pool_key_not_the_successor","require_eq((one-open)*(pool_key[1]-next_pool_key(pool_key[0])),z);",bad));
    let mut bad=add.clone();bad.pool_key[1]=bad.pool_key[0];bad.key[1]=bad.key[0];rehash(&mut bad);cases.push(("pool_key_not_moved_forward","require_eq((one-open)*(pool_key[1]-next_pool_key(pool_key[0])),z);",bad));
    let mut bad=add.clone();bad.key[1]=bad.key[1]+f(1);rehash(&mut bad);cases.push(("next_key_commitment_wrong","require_eq(key[1],key_commitment(pool_key[1]));",bad));
    for (i,name) in ["checkpoint_base_reserve_altered","checkpoint_quote_reserve_altered","checkpoint_platform_fees_altered","checkpoint_creator_fees_altered","checkpoint_state_salt_altered","checkpoint_base_blinding_altered","checkpoint_quote_blinding_altered"].into_iter().enumerate(){let mut bad=add.clone();bad.checkpoint[i]=bad.checkpoint[i]+f(1);cases.push((name,SEALED,bad));}
    let mut bad=add.clone();let m=plain(&bad);for i in 0..7{bad.checkpoint[i]=m[i]+checkpoint_pad(kn,bad.anchors[4]+f(1),i as u64);}cases.push(("checkpoint_sealed_for_another_transaction",SEALED,bad));
    let mut bad=add.clone();let kp=bad.pool_key[0];let m=plain(&bad);encrypt(&mut bad,kp,m);cases.push(("checkpoint_under_the_prior_key",SEALED,bad));
    let mut bad=add.clone();let m=[bad.old[0],bad.old[1],bad.old[2],bad.old[3],bad.salt[0],bad.inputs[0].blinding,bad.inputs[1].blinding];encrypt(&mut bad,kn,m);cases.push(("checkpoint_of_the_prior_state",SEALED,bad));
    let mut bad=add.clone();let mut m=plain(&bad);m.swap(2,3);encrypt(&mut bad,kn,m);cases.push(("checkpoint_with_the_two_ledgers_swapped",SEALED,bad));
    let mut bad=add.clone();let mut m=plain(&bad);m[1]=m[1]+m[2]+m[3];m[2]=f(0);m[3]=f(0);encrypt(&mut bad,kn,m);cases.push(("checkpoint_with_the_fees_folded_into_the_reserve",SEALED,bad));
    let mut bad=add.clone();let mut m=plain(&bad);m.swap(5,6);encrypt(&mut bad,kn,m);cases.push(("checkpoint_blindings_swapped",SEALED,bad));
    cases
}

#[test]
fn relation_and_fixtures(){
    // libtest prints its "test <name> ... " prefix without a newline; keep every marker on its own line.
    println!("V47A phase relation_and_fixtures");
    let out=PathBuf::from(std::env::var("GHOST_V47A_OUT").unwrap()).join("fixtures");fs::create_dir(&out).unwrap();
    let p=Parties::new();let plan=plan(&p);let ops=&plan.ops;
    // The launch profile is the launchpad's own, and its published numbers come out of the arithmetic used here.
    assert_eq!(NATIVE_FEE_TIERS,[200,300,400]);assert_eq!(market_math::MIN_CURVE_BASE,MIN_CURVE_BASE);
    for (bps,paid,fee) in PUBLISHED{
        let o=open(0,bps);let gross=gross_for(GRADUATION_QUOTE,bps);let b=trade(&o,2,true,gross,1);let g=graduate(&b,2);
        let mut their=Theirs::new(bps);their.apply(&o,"published");their.apply(&b,"published");their.apply(&g,"published");
        assert_eq!((gross,b.delta[1],b.new[1],b.phase[1]),(paid,fee,GRADUATION_QUOTE,READY),"the published payment and fee at {bps} basis points");
        assert_eq!((g.amount,SUPPLY-g.amount),(PUBLISHED_BURN,PUBLISHED_OUTSTANDING),"the published burn at {bps} basis points");
        println!("GHOST V47A PUBLISHED LAUNCH NUMBERS REPRODUCED fee_bps={bps} paid={paid} fee={fee} reserve={} burned={} outstanding={}",b.new[1],g.amount,SUPPLY-g.amount);
    }
    let mut manifest=String::new();let mut econ=String::new();
    for o in ops{
        assert!(!refused(&o.app),"the relation refused {}",o.name);write_fixture(&out,&o.name,&o.app);let r=&o.row;
        let (n_in,n_out)=shape_of(r.op);let shape=canonical_shape(n_in,n_out).unwrap();let join=|v:Vec<String>|v.join(",");
        manifest.push_str(&format!("{} market={} op={} actor={} version={} phase={}>{} inputs={} outputs={} shape={}x{} first_leaf={} private_tx_hash={} nullifiers={} utxo_hashes={}\n",o.name,MARKETS[o.market].0,r.op,ROLES[r.who],r.version,r.phase[0],r.phase[1],n_in,n_out,shape.n_inputs(),shape.n_outputs(),o.next_index,
            hex(&to_bytes(&o.app.anchors[4])),join(o.inputs.iter().map(|n|hex(&n.nullifier)).collect()),join(o.opened.iter().map(|n|hex(&n.utxo_hash)).collect())));
        let vals=r.old.into_iter().chain(r.new).chain(r.phase).chain([r.op,r.version,r.window[0],r.window[1],r.amount,r.limit]).chain(r.delta).chain(r.aux).chain(r.flags).chain([r.burned,r.bps,r.who as u64]);
        econ.push_str(&o.name);for v in vals{econ.push_str(&format!(" {v}"));}econ.push('\n');
        println!("GHOST V47A RELATION ACCEPTED {} version={} phase={} shape={}x{} same_as_launchpad_math=true",o.name,r.version+1,r.phase[1],shape.n_inputs(),shape.n_outputs());
    }
    fs::write(out.join("operations.txt"),manifest).unwrap();fs::write(out.join("economics.txt"),econ).unwrap();
    // Exactly at the edge of a rule the relation accepts; one unit further (among the refused witnesses below) it does not.
    let edges=limits(&plan);let mut list=String::new();
    for (name,x) in &edges{
        let mut y=x.clone();matched(&mut y);assert_eq!(y.aux,x.aux,"{name}: remainders");
        assert!(!refused(x),"the relation refused the transition at a limit {name}");write_fixture(&out,&format!("limit_{name}"),x);list.push_str(&format!("{name}\n"));
        println!("GHOST V47A RELATION ACCEPTED AT A LIMIT {name}");
    }
    fs::write(out.join("limits.txt"),list).unwrap();
    let mut roles=Vec::new();for m in 0..3{let pool=pool_of(m);roles.extend_from_slice(pool.address.as_array());roles.extend_from_slice(&pool.base);}for i in 0..4{roles.extend_from_slice(p.address(i).as_array());}roles.extend_from_slice(&APPLICATION);
    fs::write(out.join("roles.bin"),roles).unwrap();
    let mut leaves=Vec::new();for n in &plan.funded{leaves.extend_from_slice(&n.utxo_hash);}fs::write(out.join("creation-leaves.bin"),leaves).unwrap();
    // What the first market's fees came to, per the launchpad's ledgers: all of it was claimed.
    let t=&plan.theirs[0];assert_eq!((t.platform,t.creator),(0,0));
    // An accepted transition carries the remainders its own numbers imply.
    for o in ops{let mut x=o.app.clone();matched(&mut x);assert_eq!(x.aux,o.app.aux,"{}: remainders",o.name);}
    let cases=negatives(&p,&plan);
    // Each is refused at one line of the relation source: the first constraint it does not satisfy. The relation's
    // own checks report the line; `require` of the SDK's circuit library reports it in its message.
    let at:std::sync::Arc<std::sync::Mutex<Vec<(String,u32)>>>=Default::default();let sink=at.clone();
    let hook=std::panic::take_hook();std::panic::set_hook(Box::new(move |info|{
        let l=info.location().unwrap();let (mut file,mut line)=(l.file().to_string(),l.line());
        let said=info.payload().downcast_ref::<String>().cloned().or_else(||info.payload().downcast_ref::<&str>().map(|s|s.to_string())).unwrap_or_default();
        if let Some(rest)=said.strip_prefix("requirement failed at "){let mut parts=rest.split(' ').next().unwrap().rsplitn(3,':');parts.next();line=parts.next().unwrap().parse().unwrap();file=parts.next().unwrap().to_string();}
        sink.lock().unwrap().push((file,line));}));
    let results:Vec<bool>=cases.iter().map(|(_,_,x)|refused(x)).collect();std::panic::set_hook(hook);
    for ((name,_,_),ok) in cases.iter().zip(&results){assert!(*ok,"the relation accepted {name}");}
    let at=at.lock().unwrap().clone();assert_eq!(at.len(),cases.len(),"one refusal per witness");
    let source=fs::read_to_string(Path::new(env!("CARGO_MANIFEST_DIR")).join("../circuit/src/lib.rs")).unwrap();let source:Vec<&str>=source.lines().collect();
    let mut names=String::new();let mut seen=HashSet::new();
    for (((name,constraint,x),ok),(file,line)) in cases.iter().zip(results).zip(&at){
        assert!(ok);assert!(seen.insert(*name),"{name} twice");
        assert!(file.ends_with("circuit/src/lib.rs"),"{name}: refused outside the relation source, at {file}:{line}");
        let text=source[*line as usize-1].trim();assert!(text.contains(constraint),"{name}: refused at line {line}, `{text}`, and not at `{constraint}`");
        write_fixture(&out,name,x);names.push_str(&format!("{name} {line}\n"));println!("GHOST V47A RELATION REFUSED {name} at line {line}: {text}");
    }
    fs::write(out.join("negatives.txt"),names).unwrap();
    // Recovery. For each transition: the statement and the key of its successor state give back the reserves, both
    // fee ledgers, the state salt and both reserve notes, and those notes are exactly what the next transition of
    // that market spends. A key that is one step behind, one step ahead or simply wrong opens nothing.
    let mut keys=String::new();
    for (i,o) in ops.iter().enumerate(){
        let pool=pool_of(o.market);let public=statement(&o.app);let version=o.row.version+1;let k=pool_key(o.market,version);
        keys.push_str(&format!("{} {} {}\n",MARKETS[o.market].0,version,hex(&to_bytes(&k))));
        let (x,salt,notes)=reopen(&public,k,&pool,o.next_index).unwrap_or_else(||panic!("{}: the checkpoint does not reopen",o.name));
        assert_eq!(x,o.row.new,"{}: reopened state",o.name);assert_eq!(salt,o.app.salt[1]);assert_eq!(notes.len(),2);
        let next=ops.get(i+1).filter(|n|n.market==o.market);
        if let Some(next)=next{
            for j in 0..2{assert_eq!(notes[j].nullifier,next.inputs[j].nullifier,"{}: reopened reserve note {j} is what {} spends",o.name,next.name);assert_eq!(notes[j].utxo_hash,next.inputs[j].utxo_hash);assert_eq!(notes[j].leaf_index,next.inputs[j].leaf_index);}
            assert_eq!(key_commitment(k),next.app.key[0],"{}: the next transition proves knowledge of this key",o.name);
        }
        for (label,wrong) in [("previous",if version==1{f(0)}else{pool_key(o.market,version-1)}),("next",next_pool_key(k)),("other",k+f(1)),("of another market",pool_key((o.market+1)%3,version))]{
            assert!(reopen(&public,wrong,&pool,o.next_index).is_none(),"{}: the {label} key reopened the checkpoint",o.name);
            assert!(opens(&public,decrypt(&public,wrong),&pool,o.next_index).is_none(),"{}: elements decrypted with the {label} key passed the commitment checks",o.name);
        }
        println!("GHOST V47A CHECKPOINT REOPENED {} version={} reserve_notes=2 next_spends_them={} wrong_keys_refused=4",o.name,version,next.is_some());
    }
    fs::write(out.join("pool-keys.txt"),keys).unwrap();
    println!("GHOST V47A RELATION AND FIXTURES EXPORTED markets=3 operations={} limits={} refused={} launchpad_math=MATCHED published_numbers=MATCHED checkpoints_reopened={} locked_lp_of_the_launchpad={}",ops.len(),edges.len(),cases.len(),ops.len(),plan.locked_lp);
}
V47A_HOST_RUST
cat > "$C/check.py" <<'V47A_CHECK_PY'
"""V47A separate reconciliation of the launch-profile fixtures. Shares no code with the Rust test, the relation or
the launchpad's market-math crate.

It computes the three markets again from the launch profile and a list of requests, in plain integers; decodes
every public statement and every witness; recomputes with its own Poseidon the state hashes, the intents, every
note commitment, the private transaction hashes and the pool key schedule; decrypts every checkpoint and accepts
it only if it opens the proven state and both reserve notes; follows the base supply and the lamports through
every transition; applies its own rules to six transitions exactly at a limit and to the unit beyond each;
searches what a transition publishes for the numbers it must hide; and holds the circuit tool's refusal of every
refused witness against the line of the relation that the native run named.
It verifies no proof: the circuit tool did, and its verdicts are read from the evidence.
"""
import hashlib, json, math, re, sys
from pathlib import Path

c = Path(sys.argv[1]); e = c / 'evidence'; fx = c / 'fixtures'
sha = lambda b: hashlib.sha256(b).digest()

# ----- the launch profile of GHOST Markets V41 (docs/GHOST-V41-release-review.md of the launchpad) -----
SUPPLY, VIRTUAL, GRADUATION, CAP, FLOOR, DUST = 10**12, 3_500_000_000, 12_040_270_268, 25_000_000_000, 1_000, 1
TIERS = (200, 300, 400); CURVE, READY, POOL = 0, 1, 2
OPEN, BUY, SELL, GRADUATE, CLAIM_PLATFORM, CLAIM_CREATOR = range(6)
# The graduation reserve is the least real reserve at which the price of the curve values the original supply at 69 SOL.
assert (VIRTUAL + GRADUATION) ** 2 // VIRTUAL == 69 * 10**9 > (VIRTUAL + GRADUATION - 1) ** 2 // VIRTUAL, 'the graduation reserve of the profile'

class Refused(Exception): pass
def need(ok, why):
    if not ok: raise Refused(why)
fee_of = lambda v, bps: -(-v * bps // 10000)   # rounded up to the lamport
def buy(s, bps, pay, least):
    """A buy for `pay` lamports: the fee comes out of the payment, the price is rounded down."""
    need(s['phase'] in (CURVE, POOL), 'no trade while the market waits for graduation'); need(bps in TIERS and least >= 1 and pay >= 1 and s['base'] >= 1, 'request')
    curve = s['phase'] == CURVE; x = s['quote'] + (VIRTUAL if curve else 0); need(x >= 1, 'nothing to price against')
    fee = fee_of(pay, bps); net = pay - fee; need(net >= 1, 'the fee is all of the payment')
    out, rem = divmod(s['base'] * net, x + net); need(out >= 1 and out >= least, 'less than asked for'); need(out < s['base'], 'the whole base reserve')
    part = fee // 5 if curve else 0
    n = dict(s, base=s['base'] - out, quote=s['quote'] + net, platform=s['platform'] + fee - part, creator=s['creator'] + part)
    if curve:
        need(n['base'] >= FLOOR, 'the floor of the curve'); need(n['quote'] <= GRADUATION, 'past the graduation reserve')
        if n['quote'] == GRADUATION: n['phase'] = READY
    need(n['quote'] + n['platform'] + n['creator'] <= CAP, 'above the cap')
    return n, dict(out=out, fee=fee, gross=out, part=part, aux=[rem, fee * 10000 - pay * bps, fee % 5 if curve else 0])
def sell(s, bps, units, least):
    """A sale of `units` base units: the price is rounded down, the fee comes out of what is paid."""
    need(s['phase'] in (CURVE, POOL), 'no trade while the market waits for graduation'); need(bps in TIERS and least >= 1 and units >= 1 and s['base'] >= 1 and s['quote'] >= 1, 'request')
    curve = s['phase'] == CURVE
    gross, rem = divmod((s['quote'] + (VIRTUAL if curve else 0)) * units, s['base'] + units); need(gross >= 1, 'worth nothing')
    need(gross <= s['quote'] and (curve or gross < s['quote']), 'more than the real quote reserve')
    fee = fee_of(gross, bps); out = gross - fee; need(out >= 1 and out >= least, 'less than asked for')
    part = fee // 5 if curve else 0
    n = dict(s, base=s['base'] + units, quote=s['quote'] - gross, platform=s['platform'] + fee - part, creator=s['creator'] + part)
    if curve: need(n['base'] >= FLOOR, 'the floor of the curve')
    return n, dict(out=out, fee=fee, gross=gross, part=part, aux=[rem, fee * 10000 - gross * bps, fee % 5 if curve else 0])
def graduate(s):
    """The virtual quote is dropped at the price reached; the base the pool no longer needs is to be burned."""
    need(s['phase'] == READY and s['base'] >= FLOOR and s['quote'] >= GRADUATION, 'not ready')
    kept, rem = divmod(s['base'] * s['quote'], s['quote'] + VIRTUAL); need(1 <= kept <= s['base'], 'nothing left for the pool')
    return dict(s, base=kept, phase=POOL), s['base'] - kept, rem
def payment_for(net, bps):
    """The payment whose amount after the fee is exactly `net`."""
    guess = -(-net * 10000 // (10000 - bps)); found = [p for p in range(guess - 3, guess + 4) if p - fee_of(p, bps) == net]
    assert found, 'no payment nets exactly that'; return found[0]

# What the launchpad publishes for one buy that takes a fresh market exactly to graduation, per fee tier.
PUBLISHED = {200: (12_285_990_070, 245_719_802), 300: (12_412_649_761, 372_379_493), 400: (12_541_948_196, 501_677_928)}
for bps, (paid, fee) in PUBLISHED.items():
    fresh = dict(base=SUPPLY, quote=0, platform=0, creator=0, phase=CURVE); assert payment_for(GRADUATION, bps) == paid, f'published payment at {bps}'
    ready, d = buy(fresh, bps, paid, 1); assert (d['fee'], ready['quote'], ready['phase']) == (fee, GRADUATION, READY), f'published fee at {bps}'
    pool, burned, _ = graduate(ready); assert (burned, SUPPLY - burned) == (50_724_637_681, 949_275_362_319), f'published burn at {bps}'
    try: buy(fresh, bps, paid + 1, 1); raise AssertionError('one lamport more was accepted')
    except Refused as why: assert str(why) == 'past the graduation reserve'

# ----- the three markets of this gate, computed here from their requests -----
MARKETS = [('t300', 300, 67), ('t200', 200, 68), ('t400', 400, 69)]   # label, fee tier, the byte of its synthetic mint
ROLES = ['creator', 'platform', 'trader_a', 'trader_b']
class Market:
    def __init__(self, label, bps):
        self.label, self.bps = label, bps; self.s = dict(base=0, quote=0, platform=0, creator=0, phase=CURVE); self.rows = []
        self.held = {}        # name of the buy that paid a base note -> (holder, units), until it is sold
        self.paid_in = self.paid_out = self.claimed = self.fees = self.set_aside = 0
    vec = staticmethod(lambda s: [s['base'], s['quote'], s['platform'], s['creator']])
    def row(self, name, op, who, new, amount, limit=0, delta=(0, 0, 0, 0), aux=(0, 0, 0), burned=0):
        k = len(self.rows); old = self.s; trade = op in (BUY, SELL); pp = int(trade and old['phase'] == POOL); ready = int(new['phase'] == READY and old['phase'] == CURVE)
        flags = [int(op == o) for o in range(6)] + [pp, ready]
        self.rows.append(dict(name=f'{self.label}_{name}', op=op, who=ROLES.index(who), old=self.vec(old), new=self.vec(new), phase=[old['phase'], new['phase']], version=k,
                              window=[140 + 40 * k, 172 + 40 * k], amount=amount, limit=limit, delta=list(delta), aux=list(aux), flags=flags, burned=burned, bps=self.bps))
        self.s = new
        # nothing is created or lost: the base supply and the lamports, after every transition
        assert new['base'] + sum(u for _, u in self.held.values()) + self.set_aside == SUPPLY, f'{self.label}_{name}: base supply'
        assert self.paid_in == new['quote'] + new['platform'] + new['creator'] + self.paid_out + self.claimed, f'{self.label}_{name}: lamports'
        assert self.fees == new['platform'] + new['creator'] + self.claimed, f'{self.label}_{name}: fees'
    def open(self):
        assert not self.rows; self.row('open', OPEN, 'creator', dict(base=SUPPLY, quote=0, platform=0, creator=0, phase=CURVE), SUPPLY)
    def buy(self, name, who, pay, exact=False):
        least = buy(self.s, self.bps, pay, 1)[1]['out'] if exact else 1
        new, d = buy(self.s, self.bps, pay, least); self.held[name] = (who, d['out']); self.paid_in += pay; self.fees += d['fee']
        self.row(name, BUY, who, new, pay, least, (d['out'], d['fee'], d['gross'], d['part']), d['aux']); return name
    def sell(self, name, who, bought):
        holder, units = self.held.pop(bought); assert holder == who, 'a wallet sells the note it was paid'
        new, d = sell(self.s, self.bps, units, 1); self.paid_out += d['out']; self.fees += d['fee']
        self.row(name, SELL, who, new, units, 1, (d['out'], d['fee'], d['gross'], d['part']), d['aux'])
    def graduate(self, name, who):
        new, burned, rem = graduate(self.s); self.set_aside += burned; self.row(name, GRADUATE, who, new, burned, aux=(rem, 0, 0), burned=burned)
    def claim(self, name, who):
        assert who in ('platform', 'creator'); amount = self.s[who]; assert amount >= 1, 'nothing to claim'
        self.claimed += amount; self.row(name, CLAIM_PLATFORM if who == 'platform' else CLAIM_CREATOR, who, dict(self.s, **{who: 0}), amount)
def t300(m):
    m.open()
    a = m.buy('buy_a', 'trader_a', 1_000_000_000, exact=True)     # asks for no less than exactly what one SOL buys
    b = m.buy('buy_b', 'trader_b', 2_500_000_000)
    m.sell('sell_a', 'trader_a', a)
    m.claim('claim_creator', 'creator')
    m.buy('buy_to_graduation', 'trader_b', payment_for(GRADUATION - m.s['quote'], m.bps)); assert m.s['phase'] == READY and m.s['quote'] == GRADUATION
    for attempt in (lambda: buy(m.s, m.bps, 10**9, 1), lambda: sell(m.s, m.bps, 10**9, 1)):   # nothing trades while it waits
        try: attempt(); raise AssertionError('a trade was accepted while the market waited for graduation')
        except Refused: pass
    m.graduate('graduate', 'trader_a')                              # anybody may ask
    room = CAP - (m.s['quote'] + m.s['platform'] + m.s['creator'])
    try: buy(m.s, m.bps, room + 1, 1); raise AssertionError('a buy above the cap was accepted')
    except Refused as why: assert str(why) == 'above the cap'
    m.buy('pool_buy', 'trader_a', room); assert m.s['quote'] + m.s['platform'] + m.s['creator'] == CAP
    m.sell('pool_sell', 'trader_b', b)
    m.claim('claim_platform', 'platform')
    m.claim('claim_creator_again', 'creator'); assert m.s['platform'] == m.s['creator'] == 0
def round_trip(m):
    m.open()
    a = m.buy('buy', 'trader_a', payment_for(VIRTUAL, m.bps)); assert m.rows[-1]['delta'][0] == SUPPLY // 2 and m.s['quote'] == VIRTUAL
    m.sell('sell_all', 'trader_a', a); assert (m.s['base'], m.s['quote']) == (SUPPLY, 0), 'the curve pays back the whole real quote it took'
markets = [Market(label, bps) for label, bps, _ in MARKETS]; t300(markets[0]); round_trip(markets[1]); round_trip(markets[2])
expected = [r for m in markets for r in m.rows]; NAMES = [r['name'] for r in expected]; assert len(NAMES) == 17
# After graduation nothing is owed to the creator any more: both pool trades credit the platform alone.
for r in markets[0].rows:
    if r['flags'][6]: assert r['delta'][3] == 0 and r['new'][3] == r['old'][3]
    elif r['op'] in (BUY, SELL): assert r['delta'][3] == r['delta'][1] // 5 and r['delta'][3] > 0
def flat(r): return r['old'] + r['new'] + r['phase'] + [r['op'], r['version']] + r['window'] + [r['amount'], r['limit']] + r['delta'] + r['aux'] + r['flags'] + [r['burned'], r['bps'], r['who']]
rows = [l.split(' ') for l in (fx / 'economics.txt').read_text().splitlines()]
assert [l[0] for l in rows] == NAMES, 'economics.txt: the seventeen transitions in order'
for l, want in zip(rows, expected): assert [int(v) for v in l[1:]] == flat(want), f'{want["name"]}: the numbers of the Rust test against the ones computed here'

# ----- addresses, derived here -----
APP = bytes([81]) * 32; POOL_SEED = b'ghost-v47-launch-pool'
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
roles = (fx / 'roles.bin').read_bytes(); assert len(roles) == 352 and roles[320:] == APP, 'roles.bin: three pools with their mints, four actors, the application id'
pools = [roles[64 * i:64 * i + 32] for i in range(3)]; mints = [roles[64 * i + 32:64 * i + 64] for i in range(3)]; actors = [roles[192 + 32 * i:224 + 32 * i] for i in range(4)]
assert mints == [bytes([b]) * 32 for _, _, b in MARKETS] and len(set(pools + actors)) == 7, 'roles.bin: mints and seven different addresses'
for pool_address, mint in zip(pools, mints): assert pool_address == pda([POOL_SEED, mint], APP), 'a pool address is not the program address of its mint under the application id'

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
# The relation's own hashes, as LAUNCH.md states them.
def config_hash(k): return poseidon(0x47484f53544c5043, 48, *k[:6], poseidon(0x47484f53544c5046, *k[6:]))
def state_hash(k, x, phase, version, salt, key): return poseidon(0x47484f53544c5053, config_hash(k), *x, phase, version, salt, key)
def intent_hash(prior, successor, owner, phase, request, amount, limit, delta, burned, salt):
    return poseidon(0x47484f53544c5049, prior, successor, *owner, *phase, poseidon(0x47484f53544c5052, *request, amount, limit), poseidon(0x47484f53544c504d, *delta, burned), salt)
def key_commitment(k): return poseidon(0x47484f53544c504b, k)
def next_pool_key(k): return poseidon(0x47484f53544c504e, k)
def pad(k, nonce, i): return poseidon(0x47484f53544c5045, k, nonce, i)
def decrypt(k, nonce, ciphertext): return [(x - pad(k, nonce, i)) % R for i, x in enumerate(ciphertext)]
def commitment(owner_key, nullifier_pk, asset, amount, blinding):
    """A default-ring token note of tree 0 without data, owned by a Solana key."""
    owner = poseidon(hash_bytes(b'\x53' + owner_key), nullifier_pk)
    return poseidon(3, 0, hash_bytes(asset), amount, 0, poseidon(0, 0), poseidon(owner, blinding))
SOL = bytes(32)

# ----- public statements: 37 little-endian fields each; witnesses: the circuit tool's input files -----
num = lambda b: int.from_bytes(b, 'little'); le = lambda v: v.to_bytes(32, 'little')
def limbs(key): return [key[:16] + bytes(16), key[16:] + bytes(16)]
def fields(name):
    raw = (fx / f'{name}.public.le').read_bytes(); assert len(raw) == 37 * 32, f'{name}: a statement is 37 fields'
    return [raw[i:i + 32] for i in range(0, len(raw), 32)]
PUBLIC = [('config', 11), ('prior', 0), ('successor', 0), ('owner', 2), ('phase', 2), ('request', 4), ('intent', 0), ('anchors', 5), ('key', 2), ('checkpoint', 7), ('burned', 0)]
PRIVATE = ['old', 'new', 'amount', 'limit', 'delta', 'aux', 'flags', 'salt', 'pool_key', 'inputs', 'outputs', 'private_blinding']
def witness(name):
    """The witness file, with its public part required to be the statement."""
    w = json.loads((fx / f'{name}.json').read_text()); assert list(w) == [k for k, _ in PUBLIC] + PRIVATE, f'{name}: witness fields'
    flat_public = [int(v) for k, n in PUBLIC for v in (w[k] if n else [w[k]])]
    assert all(len(w[k]) == n for k, n in PUBLIC if n) and [le(v) for v in flat_public] == fields(name), f'{name}: the public part of the witness is not the statement'
    return w
def note(n):
    """(owner key, nullifier public key, asset, amount, blinding, commitment) of a note of a witness; plain token notes only."""
    assert (n['domain'], n['tree_id'], n['owner']['key']['tag'], int(n['data_hash']), int(n['ring_data_hash']), int(n['ring_program_id'])) == (3, 0, 0x53, 0, 0, 0), 'not a plain default-ring token note'
    key = bytes.fromhex(n['owner']['key']['bytes'][2:]); asset = bytes.fromhex(n['asset'][2:]); assert len(key) == len(asset) == 32
    nk = int(n['owner']['nullifier_pk']); amount = int(n['amount']); blinding = int(n['blinding']); assert 0 <= amount < 2**64 and 0 < blinding < R
    return dict(key=key, nk=nk, asset=asset, amount=amount, blinding=blinding, hash=commitment(key, nk, asset, amount, blinding), nullifier=int(n['meta']['nullifier']))
ops = (fx / 'operations.txt').read_text().splitlines(); assert [o.split(' ')[0] for o in ops] == NAMES, 'operations.txt: the seventeen transitions in order'
lines = [dict(x.split('=') for x in o.split(' ')[1:]) for o in ops]
# The key file is a test secret of this candidate. Only the first key of each market is taken on trust.
keyfile = [l.split(' ') for l in (fx / 'pool-keys.txt').read_text().splitlines()]; keys = {}
assert [(m, int(v)) for m, v, _ in keyfile] == [(m.label, r['version'] + 1) for m in markets for r in m.rows], 'pool key file: one key per state'
for label, version, h in keyfile:
    k = int(h, 16); assert 0 < k < R and (int(version) == 1 or k == next_pool_key(keys[label, int(version) - 1])), f'{label}: pool key {version} is not the successor of the one before'
    keys[label, int(version)] = k
assert len(set(keys.values())) == 17, 'pool keys repeat'
creation = (fx / 'creation-leaves.bin').read_bytes(); assert len(creation) == 192, 'creation-leaves.bin: two notes per market'
SHAPE = {OPEN: (2, 2, '2x2'), BUY: (3, 3, '3x4'), SELL: (3, 3, '3x4'), GRADUATE: (2, 3, '2x4'), CLAIM_PLATFORM: (2, 3, '2x4'), CLAIM_CREATOR: (2, 3, '2x4')}
state = []; secrets = []; published = []; nonces = set(); spent = set(); made = {}; leaf = 0; paid_notes = {}
for index, (label, bps, _) in enumerate(MARKETS):
    m = markets[index]; pool_address, mint = pools[index], mints[index]; previous = None
    config = limbs(pool_address) + limbs(mint) + limbs(APP) + [le(bps)] + limbs(actors[0]) + limbs(actors[1])
    # Leaves, in the order a ledger would append them: what creation deposits for the pool address, what the traders
    # deposit to pay with, then the outputs of every transition.
    leaf += 2 + sum(1 for r in m.rows if r['op'] == BUY)
    for r in m.rows:
        name = r['name']; i = NAMES.index(name); line = lines[i]; w = fields(name); x = witness(name); op = r['op']; who = actors[r['who']]; version = r['version']
        trade = op in (BUY, SELL); n_in, n_out, shape = SHAPE[op]
        assert all(num(v) < R for v in w), f'{name}: a public field is not a field element'
        # --- the statement against the requests
        assert w[0:11] == config, f'{name}: config'
        assert w[13:15] == limbs(who), f'{name}: actor'
        assert [num(v) for v in w[15:17]] == r['phase'] and [num(v) for v in w[17:21]] == [op, version] + r['window'] and num(w[36]) == r['burned'], f'{name}: phase, request and burn'
        assert (line['market'], int(line['op']), line['actor'], int(line['version']), line['phase'], int(line['inputs']), int(line['outputs']), line['shape']) == \
               (label, op, ROLES[r['who']], version, f'{r["phase"][0]}>{r["phase"][1]}', n_in, n_out, shape), f'{name}: operations.txt'
        assert int(line['first_leaf']) == leaf, f'{name}: its outputs are not the next leaves'
        # --- the witness against the numbers computed here
        got = {k: [int(v) for v in x[k]] for k in ('old', 'new', 'delta', 'aux', 'flags')}
        assert all(got[k] == r[k] for k in got) and (int(x['amount']), int(x['limit'])) == (r['amount'], r['limit']), f'{name}: the witness does not carry the numbers computed here'
        salt = [int(v) for v in x['salt']]; assert len(set(salt)) == 3 and all(v > 2**200 for v in salt), f'{name}: salts'
        # --- hashes of the state before and after, and the intent
        k_prior = 0 if op == OPEN else keys[label, version]; k_next = keys[label, version + 1]
        assert [int(v) for v in x['pool_key']] == [k_prior, k_next], f'{name}: the pool keys of the witness'
        assert (num(w[27]), num(w[28])) == (0 if op == OPEN else key_commitment(k_prior), key_commitment(k_next)), f'{name}: key commitments'
        cfg = [num(v) for v in config]
        assert num(w[11]) == state_hash(cfg, r['old'], r['phase'][0], version, salt[0], num(w[27])), f'{name}: prior state hash'
        assert num(w[12]) == state_hash(cfg, r['new'], r['phase'][1], version + 1, salt[1], num(w[28])), f'{name}: successor state hash'
        assert num(w[21]) == intent_hash(num(w[11]), num(w[12]), [num(v) for v in w[13:15]], r['phase'], [op, version] + r['window'], r['amount'], r['limit'], r['delta'], r['burned'], salt[2]), f'{name}: intent'
        if previous is None: assert op == OPEN and r['old'] == [0, 0, 0, 0]
        else: assert w[11] == previous['w'][12] and w[22:24] == previous['w'][24:26] and w[27] == previous['w'][28] and salt[0] == previous['salt'], f'{name}: not chained to the state before'
        # --- notes: who owns them, what they hold, and that they are the anchored and the hashed ones
        ins = [note(n) for n in x['inputs']]; outs = [note(n) for n in x['outputs']]; quote_before = sum(r['old'][1:]) + DUST; quote_after = sum(r['new'][1:]) + DUST
        for n, (asset, amount) in zip(ins[:2] + outs[:2], [(mint, r['old'][0] + (SUPPLY if op == OPEN else 0)), (SOL, quote_before), (mint, r['new'][0]), (SOL, quote_after)]):
            assert (n['key'], n['nk'], n['asset'], n['amount']) == (pool_address, ZERO_NULLIFIER_PUBKEY, asset, amount), f'{name}: a reserve note'
        third_in = {BUY: (who, SOL, r['amount']), SELL: (who, mint, r['amount'])}.get(op, (who, SOL, 0))
        third_out = {OPEN: (who, SOL, 0), BUY: (who, mint, r['delta'][0]), SELL: (who, SOL, r['delta'][0]), GRADUATE: (pool_address, mint, r['burned'])}.get(op, (who, SOL, r['amount']))
        assert (ins[2]['key'], ins[2]['asset'], ins[2]['amount']) == third_in and (outs[2]['key'], outs[2]['asset'], outs[2]['amount']) == third_out, f'{name}: the third note'
        if trade: assert outs[2]['nk'] == ins[2]['nk'] != ZERO_NULLIFIER_PUBKEY, f'{name}: a trader is paid to the key it pays from'
        if op == GRADUATE: assert outs[2]['nk'] == ZERO_NULLIFIER_PUBKEY, f'{name}: the base set aside stays under the pool address'
        if op in (CLAIM_PLATFORM, CLAIM_CREATOR): assert who == actors[1 if op == CLAIM_PLATFORM else 0] and outs[2]['nk'] != ZERO_NULLIFIER_PUBKEY, f'{name}: the claimant'
        ih = [n['hash'] for n in ins]; oh = [n['hash'] for n in outs]
        assert [num(v) for v in w[22:26]] == ih[:2] + oh[:2], f'{name}: reserve anchors'
        ic = poseidon(poseidon(ih[0], ih[1]), ih[2]) if trade else poseidon(ih[0], ih[1]); oc = poseidon(oh[0], oh[1]) if op == OPEN else poseidon(poseidon(oh[0], oh[1]), oh[2])
        nonce = num(w[26]); assert nonce == poseidon(ic, oc, 0, int(x['private_blinding'])) and int(x['private_blinding']) > 2**200, f'{name}: private transaction hash'
        assert bytes.fromhex(line['private_tx_hash']) == w[26][::-1] and nonce not in nonces, f'{name}: private transaction hash in operations.txt'; nonces.add(nonce)
        # --- what the ledger would see of the notes: nullifiers of the inputs, commitments of the outputs
        nulls = [int(v, 16) for v in line['nullifiers'].split(',')]; hashes = [int(v, 16) for v in line['utxo_hashes'].split(',')]
        assert hashes == oh[:n_out] and nulls[:2] == [poseidon(n['hash'], n['blinding'], 0) for n in ins[:2]] and nulls == [n['nullifier'] for n in ins[:n_in]], f'{name}: nullifiers and output commitments'
        assert not spent & set(nulls) and len(set(nulls)) == n_in, f'{name}: a note is spent twice'; spent |= set(nulls)
        for j, h in enumerate(hashes): assert h not in made, f'{name}: an output commitment repeats'; made[h] = leaf + j
        if op == OPEN: assert [le(h)[::-1] for h in ih[:2]] == [creation[64 * index:64 * index + 32], creation[64 * index + 32:64 * index + 64]], f'{name}: does not spend the two notes of creation'
        else: assert [made[h] for h in ih[:2]] == [previous['leaf'], previous['leaf'] + 1], f'{name}: does not spend the reserve notes of the state before'
        if op == BUY: assert ih[2] not in made, f'{name}: a buyer pays with a note it deposited'; paid_notes[name] = outs[2]
        if op == SELL:
            bought = [b for b, n in paid_notes.items() if n['hash'] == ih[2]]; assert len(bought) == 1 and paid_notes.pop(bought[0])['amount'] == r['amount'], f'{name}: the note sold is not one a buy of this market paid'
        # --- the checkpoint: decrypted here, accepted only if it opens what the statement proves
        ciphertext = [num(v) for v in w[29:36]]; assert len(set(ciphertext)) == 7 and all(v > 2**200 for v in ciphertext), f'{name}: ciphertext elements'
        def opens(key):
            plain = decrypt(key, nonce, ciphertext)
            if any(v >= 2**64 for v in plain[:4]) or key_commitment(key) != num(w[28]): return None
            if state_hash(cfg, plain[:4], r['phase'][1], version + 1, plain[4], num(w[28])) != num(w[12]): return None
            notes = [commitment(pool_address, ZERO_NULLIFIER_PUBKEY, mint, plain[0], plain[5]), commitment(pool_address, ZERO_NULLIFIER_PUBKEY, SOL, sum(plain[1:4]) + DUST, plain[6])]
            return plain if notes == [num(v) for v in w[24:26]] else None
        plain = opens(k_next); assert plain is not None, f'{name}: the checkpoint does not open with the key of its state'
        assert plain == r['new'] + [salt[1], outs[0]['blinding'], outs[1]['blinding']], f'{name}: the checkpoint does not hold the state computed here'
        others = [k_prior, next_pool_key(k_next), (k_next + 1) % R, keys[MARKETS[(index + 1) % 3][0], min(version + 1, 3)]]
        for other in others: assert other != k_next and opens(other) is None, f'{name}: another key opens the checkpoint'
        # --- the application proof: 256 proof bytes, then exactly this statement, under one verifying key
        data = (fx / f'{name}.instruction.bin').read_bytes(); assert len(data) == 1440 and data[256:] == b''.join(w) and any(data[:256]), f'{name}: instruction data'
        export = c / 'export' / name
        assert (export / 'instruction_data.bin').read_bytes() == data and (export / 'public_inputs.solana.bin').read_bytes() == b''.join(w) and (export / 'proof.solana.bin').read_bytes() == data[:256], f'{name}: exported proof'
        verifier = (export / 'src/lib.rs').read_text(); assert 'pub const NUM_PUBLIC_INPUTS: usize = 37;' in verifier and 'pub const SETUP: &str = "seeded";' in verifier, f'{name}: exported verifier'
        assert 'Proof verified' in (e / f'verify-{name}.txt').read_text(), f'{name}: the circuit tool did not verify the proof'
        assert (c / 'proofs' / name / 'public_inputs.bin').read_bytes() == (37).to_bytes(8, 'little') + b''.join(w) and len((c / 'proofs' / name / 'proof.bin').read_bytes()) == 128, f'{name}: what the circuit tool verified is not this statement'
        state.append(dict(name=name, w=w, salt=salt[1], leaf=leaf, shape=shape)); previous = state[-1]; leaf += n_out
        # --- what this transition must not publish, and everything it would publish
        if op != OPEN:   # the state a market opens with is the profile's and public
            hidden = [('reserve', v) for v in r['new'][:2]] + [('ledger', v) for v in r['new'][2:]] + [('output', r['delta'][0]), ('fee', r['delta'][1]), ('gross output', r['delta'][2]), ('creator part', r['delta'][3]), ('limit', r['limit'])]
            if op != GRADUATE: hidden.append(('amount', r['amount']))   # what graduation sets aside to burn is public
            secrets += [(f'{name}: {what}', v, 8) for what, v in hidden]
        secrets += [(f'{name}: state salt', salt[1], 32), (f'{name}: intent salt', salt[2], 32), (f'{name}: pool key', k_next, 32), (f'{name}: private blinding', int(x['private_blinding']), 32)]
        secrets += [(f'{name}: blinding of an output', n['blinding'], 32) for n in outs[:n_out]] + [(f'{name}: blinding of an input', n['blinding'], 32) for n in ins[:n_in]]
        published += [(f'{name} statement', b''.join(w)), (f'{name} application proof', data)]

# ----- six transitions exactly at a limit: accepted by the relation, proven by the circuit tool, and computed here -----
# Each starts from the state its witness names (three of them from a state no market of this gate reaches). The rules
# as written here must give the state it ends in, the limit must be met exactly, and one unit further must be refused.
LIMITS = ['buy_of_two_lamports', 'sell_that_pays_one_lamport', 'buy_down_to_the_curve_floor', 'buy_to_one_lamport_before_graduation', 'graduation_at_the_curve_floor', 'claim_of_one_lamport']
assert (fx / 'limits.txt').read_text().split() == LIMITS and not set(LIMITS) & set(NAMES), 'limits.txt: the six transitions at a limit'
def refuses(attempt, why=None):
    try: attempt()
    except Refused as said: return why is None or str(said) == why
    return False
def at_limit(name):
    x = witness(f'limit_{name}'); raw = b''.join(fields(f'limit_{name}'))
    old, new, phase, delta, aux = ([int(v) for v in x[k]] for k in ('old', 'new', 'phase', 'delta', 'aux')); op = int(x['request'][0]); bps = int(x['config'][6]); amount = int(x['amount'])
    s = dict(base=old[0], quote=old[1], platform=old[2], creator=old[3], phase=phase[0]); none = dict(out=0, fee=0, gross=0, part=0, aux=[0, 0, 0])
    if op == BUY: n, d = buy(s, bps, amount, int(x['limit']))
    elif op == SELL: n, d = sell(s, bps, amount, int(x['limit']))
    elif op == GRADUATE: n, burned, rem = graduate(s); d = dict(none, aux=[rem, 0, 0]); assert burned == amount == int(x['burned']), f'limit {name}: burn'
    else: who = 'platform' if op == CLAIM_PLATFORM else 'creator'; assert op in (CLAIM_PLATFORM, CLAIM_CREATOR) and amount == s[who] >= 1, f'limit {name}: claim'; n = dict(s, **{who: 0}); d = none
    assert [n['base'], n['quote'], n['platform'], n['creator']] == new and n['phase'] == phase[1] and [d['out'], d['fee'], d['gross'], d['part']] == delta and d['aux'] == aux, f'limit {name}: not what the rules here give'
    assert int(x['flags'][7]) == int(n['phase'] == READY and s['phase'] == CURVE) and (op == GRADUATE or int(x['burned']) == 0), f'limit {name}: flags'
    proof = c / 'proofs' / f'limit_{name}'
    assert (proof / 'public_inputs.bin').read_bytes() == (37).to_bytes(8, 'little') + raw and len((proof / 'proof.bin').read_bytes()) == 128 and 'Proof verified' in (e / f'verify-limit_{name}.txt').read_text(), f'limit {name}: its proof'
    assert not (c / 'export' / f'limit_{name}').exists() and not (fx / f'limit_{name}.instruction.bin').exists(), f'limit {name}: not a transition of a market'
    return s, n, d, bps, amount
s, n, d, bps, amount = at_limit('buy_of_two_lamports')
assert (amount, d['fee'], n['quote'] - s['quote']) == (2, 1, 1) and d['out'] >= 1 and refuses(lambda: buy(s, bps, 1, 1), 'the fee is all of the payment'), 'limit: the least payment that buys something'
s, n, d, bps, amount = at_limit('sell_that_pays_one_lamport')
assert (d['gross'], d['fee'], d['out']) == (2, 1, 1) and refuses(lambda: sell(s, bps, amount - 1, 1)), 'limit: the least sale that pays something'
s, n, d, bps, amount = at_limit('buy_down_to_the_curve_floor'); more = payment_for(-(-(FLOOR + 1) * VIRTUAL // (FLOOR - 1)), bps)
assert (s['base'], s['quote'], n['base'], d['out']) == (2 * FLOOR, 0, FLOOR, FLOOR) and more > amount and refuses(lambda: buy(s, bps, more, 1), 'the floor of the curve'), 'limit: the floor of the curve'
s, n, d, bps, amount = at_limit('buy_to_one_lamport_before_graduation')
assert (n['quote'], n['phase']) == (GRADUATION - 1, CURVE) and buy(s, bps, payment_for(GRADUATION - s['quote'], bps), 1)[0]['phase'] == READY, 'limit: one lamport before graduation'
assert refuses(lambda: buy(s, bps, payment_for(GRADUATION - s['quote'] + 1, bps), 1), 'past the graduation reserve')
s, n, d, bps, amount = at_limit('graduation_at_the_curve_floor')
assert (s['base'], s['quote'], s['phase']) == (FLOOR, GRADUATION, READY) and n['base'] >= 1 and refuses(lambda: graduate(dict(s, base=FLOOR - 1)), 'not ready') and refuses(lambda: graduate(dict(s, quote=GRADUATION - 1)), 'not ready'), 'limit: graduation at the floor'
s, n, d, bps, amount = at_limit('claim_of_one_lamport'); assert (amount, s['creator'], n['creator']) == (1, 1, 0), 'limit: the least claim'

# ----- what is left at the end -----
# Two base notes are still held when the first market ends (the buy that completed the curve and the pool buy); the
# other two markets end with the whole supply back in the pool.
assert sorted(paid_notes) == sorted(f'{m.label}_{k}' for m in markets for k in m.held) == ['t300_buy_to_graduation', 't300_pool_buy'], 'base notes still held'
assert all(paid_notes[f'{m.label}_{k}']['amount'] == units for m in markets for k, (_, units) in m.held.items())
vks = {sha((c / f'export/{n}/verifying_key.solana.bin').read_bytes()) for n in NAMES}; assert len(vks) == 1, 'the exports do not carry one verifying key'
assert len(made) == sum(SHAPE[r['op']][1] for r in expected) == 48 and leaf == 12 + 48, 'leaves: twelve deposits and the outputs of seventeen transitions'

# ----- nothing a transition publishes contains a hidden value in the clear -----
# Public by design and therefore not searched for: who acts, the operation, its version and slot window, the phase
# before and after, the fee tier, and what graduation sets aside to burn. Each hidden number is searched as 8
# bytes, each field element as 32 bytes, in both byte orders.
searched = 0
for label, value, width in secrets:
    if width == 8 and value < 2**16: continue
    for pattern in {value.to_bytes(width, 'little'), value.to_bytes(width, 'big')}:
        for where, data in published: assert pattern not in data, f'{label} appears in the clear in the {where}'
    searched += 1
assert searched == 262, f'{searched} hidden values were searched for, not 262'

# The constraint each refused witness must be the first to fail: a line of the relation, then the witnesses.
REFUSED_AT = [
    ('require_eq(open*key[0],z);',
     'open_with_a_prior_pool_key'),
    ('require_eq((one-open)*(key[0]-key_commitment(pool_key[0])),z);',
     'prior_pool_key_not_the_committed_one'),
    ('require_eq((one-open)*(pool_key[1]-next_pool_key(pool_key[0])),z);',
     'next_pool_key_not_the_successor pool_key_not_moved_forward'),
    ('require_eq(key[1],key_commitment(pool_key[1]));',
     'next_key_commitment_wrong'),
    ('for i in 0..7 { require_eq(checkpoint[i],plain[i]+checkpoint_pad(pool_key[1],nonce,i as u64)); }',
     'checkpoint_base_reserve_altered checkpoint_quote_reserve_altered checkpoint_platform_fees_altered '
     'checkpoint_creator_fees_altered checkpoint_state_salt_altered checkpoint_base_blinding_altered '
     'checkpoint_quote_blinding_altered checkpoint_sealed_for_another_transaction checkpoint_under_the_prior_key '
     'checkpoint_of_the_prior_state checkpoint_with_the_two_ledgers_swapped checkpoint_with_the_fees_folded_into_the_reserve '
     'checkpoint_blindings_swapped'),
    ('for i in 0..6 { r128(config[i]); }',
     'pool_address_limb_of_129_bits'),
    ('for i in 7..11 { r128(config[i]); }',
     'platform_limb_of_129_bits'),
    ('r128(owner[0]);r128(owner[1]);',
     'actor_limb_of_129_bits'),
    ('let bps=config[6];require_eq((bps-f(200))*(bps-f(300))*(bps-f(400)),z);',
     'fee_tier_of_250_basis_points'),
    ('for i in 0..4 { r64(old[i]);r64(new[i]);r64(request[i]);r64(delta[i]); }',
     'sell_for_more_than_the_real_quote'),
    ('for i in 0..3 { r64(aux[i]); }',
     'buy_pays_out_one_unit_more_with_the_remainder_to_match sell_pays_out_one_lamport_more_with_the_remainder_to_match '
     'buy_fee_one_lamport_short_with_the_slack_to_match sell_fee_one_lamport_short_with_the_slack_to_match '
     'creator_part_one_lamport_more_with_the_remainder_to_match graduation_keeps_one_unit_more_with_the_remainder_to_match'),
    ('r64(amount);r64(limit);r64(burned);',
     'amount_of_65_bits'),
    ('r64(amount-one);',
     'claim_of_nothing'),
    ('r64(old[1]+old[2]+old[3]+f(DUST));r64(new[1]+new[2]+new[3]+f(DUST));',
     'quote_note_of_more_than_64_bits'),
    ('r64(request[1]+one);r64(request[3]-request[2]);',
     'window_that_ends_before_it_starts'),
    ('r64(f(32)-(request[3]-request[2]));',
     'window_of_34_slots'),
    ('for i in 0..8 { bit(flags[i]); }',
     'graduation_skipped_by_a_flag_of_two flag_that_is_not_a_bit'),
    ('require_eq(o+b+t+g+cp+cc,one);',
     'two_operations_at_once no_operation_moves_the_phase'),
    ('require_eq(request[0],b+f(2)*t+f(3)*g+f(4)*cp+f(5)*cc);',
     'operation_code_of_another_operation'),
    ('require_eq((trade+g)*(one-pp)*(phase[0]-g),z);',
     'curve_price_claimed_in_the_pool trade_while_ready_to_graduate graduation_before_the_curve_is_complete '
     'graduation_from_the_pool_phase'),
    ('require_eq((trade+g)*pp*(phase[0]-f(POOL)),z);',
     'pool_price_claimed_on_the_curve'),
    ('require_eq(g*pp,z);',
     'graduation_at_the_pool_price'),
    ('require_eq((one-trade-g)*pp,z);',
     'claim_at_the_pool_price'),
    ('require_eq((one-curve)*ready,z);',
     'ready_declared_by_a_claim'),
    ('require_eq(o*phase[0],z);',
     'open_from_the_ready_phase'),
    ('require_eq(o*phase[1],z);',
     'open_in_the_pool_phase'),
    ('require_eq(trade*(phase[1]-phase[0]-ready),z);',
     'trade_changes_the_phase_without_reaching_graduation'),
    ('require_eq(g*(phase[1]-f(POOL)),z);',
     'graduation_stays_ready'),
    ('require_eq(claim*(phase[1]-phase[0]),z);',
     'claim_changes_the_phase'),
    ('require_eq(claim*phase[0]*(phase[0]-one)*(phase[0]-f(POOL)),z);',
     'claim_in_a_phase_that_does_not_exist'),
    ('for i in 0..4 { require_eq(o*old[i],z); }',
     'open_over_an_existing_state'),
    ('require_eq(o*request[1],z);',
     'open_at_a_later_version'),
    ('require_eq(o*(amount-f(SUPPLY)),z);',
     'open_with_another_amount'),
    ('require_eq(o*(new[0]-f(SUPPLY)),z);',
     'open_with_one_unit_less'),
    ('for i in 1..4 { require_eq(o*new[i],z); }',
     'open_with_fees_owed'),
    ('require_eq((one-trade)*limit,z);',
     'claim_with_a_limit'),
    ('for i in 0..4 { require_eq((one-trade)*delta[i],z); }',
     'claim_with_a_fee'),
    ('require_eq((one-trade-g)*aux[0],z);',
     'claim_with_a_price_remainder'),
    ('require_eq((one-trade)*aux[1],z);',
     'graduation_with_a_fee_slack'),
    ('require_eq((one-trade)*aux[2],z);',
     'claim_with_a_split_remainder'),
    ('require_eq(trade*(fee*f(10000)-fee_base*bps-aux[1]),z);',
     'buy_fee_one_lamport_short sell_fee_one_lamport_short'),
    ('r64(trade*(f(9999)-aux[1]));',
     'buy_fee_one_lamport_more_with_the_slack_to_match sell_fee_one_lamport_more_with_the_slack_to_match'),
    ('r64(b*(net-one));',
     'buy_of_a_single_lamport'),
    ('r64(den);',
     'sell_of_the_largest_64_bit_amount'),
    ('r64(trade*(den-one-aux[0]));',
     'buy_pays_out_one_unit_less_with_the_remainder_to_match sell_pays_out_one_lamport_less_with_the_remainder_to_match'),
    ('require_eq(trade*(numerator-den*gross-aux[0]),z);',
     'buy_pays_out_one_unit_more buy_pays_out_one_unit_less sell_priced_one_lamport_less'),
    ('require_eq(b*(out-gross),z);',
     'buy_output_differs_from_the_priced_amount buy_output_one_unit_less_than_the_priced_amount'),
    ('require_eq(t*(out+fee-gross),z);',
     'sell_pays_out_one_lamport_more'),
    ('r64(trade*(out-one));',
     'sell_that_pays_nothing'),
    ('r64(trade*(limit-one));',
     'trade_without_a_minimum'),
    ('r64(trade*(out-limit));',
     'less_than_the_trader_asked_for'),
    ('r64(b*(old[0]-one-gross));',
     'buy_from_a_pool_without_quote'),
    ('r64(t*(old[1]-gross-pp));',
     'sell_into_a_pool_without_base'),
    ('require_eq(curve*(fee-f(5)*creator_part-aux[2]),z);',
     'creator_part_one_lamport_more creator_part_withheld'),
    ('r64(curve*(f(4)-aux[2]));',
     'creator_part_one_lamport_less_with_the_remainder_to_match'),
    ('require_eq(trade*pp*creator_part,z);',
     'creator_paid_after_graduation'),
    ('require_eq(trade*pp*aux[2],z);',
     'split_remainder_in_the_pool'),
    ('r64(curve*(new[0]-f(MIN_CURVE_BASE)));',
     'buy_leaves_less_than_the_curve_floor'),
    ('require_eq(curve*ready*(f(GRADUATION_QUOTE)-new[1]),z);',
     'buy_past_graduation_declared_ready declared_ready_before_graduation declared_ready_one_lamport_before_graduation'),
    ('r64(curve*(one-ready)*(f(GRADUATION_QUOTE)-one-new[1]));',
     'buy_one_lamport_past_graduation reaches_graduation_but_stays_on_the_curve'),
    ('r64(b*(f(QUOTE_CAP)-new[1]-new[2]-new[3]));',
     'buy_above_the_cap'),
    ('r64(g*(old[0]-f(MIN_CURVE_BASE)));',
     'graduation_of_a_curve_below_its_floor'),
    ('r64(g*(old[1]-f(GRADUATION_QUOTE)));',
     'graduation_with_less_than_the_graduation_reserve'),
    ('require_eq(g*(old[0]*old[1]-new[0]*effective-aux[0]),z);',
     'graduation_keeps_one_unit_more'),
    ('r64(g*(effective-one-aux[0]));',
     'graduation_keeps_one_unit_less_with_the_remainder_to_match'),
    ('require_eq(g*(old[0]-new[0]-amount),z);',
     'graduation_burns_less_than_it_removes'),
    ('require_eq(burned,g*amount);',
     'burn_reported_by_a_trade graduation_burn_misreported'),
    ('for i in 0..2 { require_eq(cp*(owner[i]-config[9+i]),z); }',
     'claim_of_the_platform_by_the_creator'),
    ('for i in 0..2 { require_eq(cc*(owner[i]-config[7+i]),z); }',
     'claim_of_the_creator_by_a_trader'),
    ('require_eq(claim*(amount-cp*old[2]-cc*old[3]),z);',
     'claim_of_one_lamport_more claim_leaves_one_lamport_owed claim_of_the_creator_takes_the_platform_ledger'),
    ('require_eq((trade+claim)*(new[0]-old[0]+b*out-t*amount),z);',
     'claim_touches_the_base_reserve'),
    ('require_eq(moved*(new[1]-old[1]-b*net+t*gross),z);',
     'fee_kept_in_the_reserve graduation_takes_from_the_reserve claim_touches_the_reserve'),
    ('require_eq(moved*(new[2]-old[2]-trade*(fee-creator_part)+cp*old[2]),z);',
     'fee_not_owed_to_anyone platform_fee_one_lamport_short graduation_takes_the_fees'),
    ('require_eq(moved*(new[3]-old[3]-trade*creator_part+cc*old[3]),z);',
     'creator_part_not_credited platform_claim_clears_the_creator_ledger'),
    ('require_eq(prior,state_hash(config,old,phase[0],request[1],salt[0],key[0]));',
     'prior_state_hash_of_another_state'),
    ('require_eq(successor,state_hash(config,new,phase[1],request[1]+one,salt[1],key[1]));',
     'successor_keeps_the_version'),
    ('require_eq(intent,intent_hash(prior,successor,owner,phase,request,amount,limit,delta,burned,salt[2]));',
     'intent_of_another_limit'),
    ('for i in 0..2 { require_eq(owner[i],who[i]); }',
     'trader_paid_to_another_wallet base_set_aside_goes_to_whoever_asked trader_spends_a_note_of_another_wallet '
     'new_base_reserve_owned_by_the_trader new_quote_reserve_owned_by_the_seller claim_paid_to_another_wallet'),
    ('for i in 0..2 { require_eq(mint[i],asset[i]); }',
     'claim_paid_in_the_base_asset seller_sells_a_note_of_the_quote_asset buyer_pays_with_a_note_of_the_base_asset '
     'buyer_paid_in_the_quote_asset'),
    ('require_eq(Field::from(note.domain),Field::from(Utxo::default().domain));',
     'trader_paid_with_a_padding_note'),
    ('require_eq(Field::from(note.tree_id),f(0));',
     'note_of_another_tree'),
    ('require_eq(note.data_hash,f(0));',
     'note_with_data'),
    ('require_eq(note.ring_data_hash,f(0));',
     'note_with_ring_data'),
    ('require_eq(note.ring_program_id,f(0));',
     'custom_ring_input_note custom_ring_output_note'),
    ('require_eq(Field::from(note.amount),amount);',
     'quote_note_without_the_fees_owed quote_note_without_the_lamport_of_creation trader_paid_one_unit_more_than_stated '
     'buyer_pays_with_a_smaller_note reserve_input_smaller_than_the_state open_from_a_note_smaller_than_the_supply '
     'base_set_aside_smaller_than_stated'),
    ('for i in 4..6 { require_eq(config[i],app); }',
     'application_id_of_the_lp_relation'),
    ('require(config[2]+config[3]!=z);',
     'base_asset_is_the_quote_asset'),
    ('require(blinding!=z);',
     'private_hash_without_a_blinding'),
    ('require((pool[0]!=owner[0]) || (pool[1]!=owner[1]));',
     'actor_is_the_pool_address'),
    ('for i in 0..2 { require_eq(inputs[i].owner.nullifier_pk(),pool_nk); }',
     'reserve_input_under_a_key_somebody_holds'),
    ('for i in 0..2 { require_eq(outputs[i].owner.nullifier_pk(),pool_nk); }',
     'reserve_output_under_a_key_somebody_holds'),
    ('require_eq(trade*(outputs[2].owner.nullifier_pk()-inputs[2].owner.nullifier_pk()),z);',
     'trader_paid_to_a_key_it_does_not_pay_from'),
    ('require_eq(g*(outputs[2].owner.nullifier_pk()-pool_nk),z);',
     'base_set_aside_under_a_key_somebody_holds'),
    ('for i in 0..2 { require_eq(anchors[i],ih[i]); }',
     'reserve_input_not_the_anchored_note anchor_of_another_reserve_input'),
    ('for i in 0..2 { require_eq(anchors[2+i],oh[i]); }',
     'reserve_output_not_the_anchored_note anchor_of_another_reserve_output'),
    ('require_eq(anchors[4],poseidon(&[ic,oc,z,blinding]).unwrap());',
     'private_hash_of_another_transaction'),
]

# ----- refused witnesses: the line the native run named, the constraint expected there, and the circuit tool's own report -----
source = (c / 'circuit/src/lib.rs').read_text().split('\n')
negatives = [l.split(' ') for l in (fx / 'negatives.txt').read_text().splitlines()]; refused = [n for n, _ in negatives]
want = {n: text for text, group in REFUSED_AT for n in group.split()}
assert len(refused) == len(set(refused)) == len(want) == 154 and set(want) == set(refused) and not set(refused) & set(NAMES + LIMITS), 'refused witnesses: 154 different names, the ones expected here'
def function_of(line):
    for i in range(line - 1, -1, -1):
        found = re.match(r'(?:pub )?fn (\w+)', source[i])
        if found: return found.group(1)
called = {f: [i + 1 for i, l in enumerate(source) if l.startswith(f'    {f}(')] for f in ('seal_checkpoint', 'bind_movement')}
assert all(len(v) == 1 for v in called.values()), 'the relation calls each of its two helpers once'
hit = {}; same_line = in_helper = 0
for name, line in negatives:
    line = int(line); text = source[line - 1].strip(); assert text == want[name], f'{name}: refused at line {line}, `{text}`, and not at `{want[name]}`'
    hit.setdefault(line, []).append(name)
    said = (e / f'negative/{name}.txt').read_text(); assert 'error: witness does not satisfy the circuit' in said, f'{name}: not refused by the circuit tool as an unsatisfied witness'
    at = re.findall(r'^  src/lib\.rs:(\d+):\d+  (.*)$', said, re.M); assert len(at) == 1, f'{name}: the circuit tool names no line of the relation'
    named = int(at[0][0]); assert at[0][1].strip() == source[named - 1].strip(), f'{name}: the line the circuit tool quotes is not that line of the pinned relation'
    where = function_of(line)
    if where == 'launch_transition': assert named == line, f'{name}: the circuit tool names line {named}, the native run line {line}'; same_line += 1
    else:
        helper = 'bind_movement' if where == 'note_hash' else where; assert named == called[helper][0], f'{name}: the circuit tool names line {named}, not the call of {helper}'; in_helper += 1
        chain = re.findall(r'^  in (.+)$', said, re.M); assert not chain or chain[0].startswith(helper) and (where != 'note_hash' or 'note_hash' in chain[0]), f'{name}: {chain}'
    assert not list((c / 'refused' / name).glob('*')), f'{name}: the circuit tool wrote output for a refused witness'
    assert not (fx / f'{name}.instruction.bin').exists() and not (c / 'proofs' / name).exists() and not (c / 'export' / name).exists(), f'{name}: a proof exists for a refused witness'
    assert (fx / f'{name}.json').is_file() and len((fx / f'{name}.public.le').read_bytes()) == 37 * 32, f'{name}: the refused witness itself'
assert (same_line, in_helper) == (100, 54), 'refusals inside the body of the relation and inside its two helpers'
# Every line of the relation that states a constraint is the first one some refused witness fails -- except these,
# which can never be the first.
NEVER_FIRST = {
    'r64(t*(old[0]-one));': 'a sale into an empty base reserve is refused before this line: in the pool by the line above, on the curve because the quote reserve after it would be negative',
    'r64(b*pp*(old[1]-one));': 'a buy from a pool without quote is refused before this line: it would be owed the whole base reserve',
    'r64(g*(new[0]-one));': 'follows from the two bounds on the state before graduation',
    'r128(trade*((new[1]+veff)*new[0]-(old[1]+veff)*old[0]));': 'follows from the price being rounded down',
    'require_eq(Field::from(note.owner.key().tag()),f(0x53));': 'the circuit tool refuses a witness file with any other kind of key before the relation runs',
    'let h=note.hash().unwrap();require(h!=f(0));h': 'would take a Poseidon preimage of zero',
    'let i2=chain2(ih);let o2=chain2(oh);require(i2!=z);require(o2!=z);': 'would take a Poseidon preimage of zero',
    'require(trade*i3+(one-trade)!=z);require((one-o)*o3+o!=z);': 'would take a Poseidon preimage of zero',
}
first = next(i for i, l in enumerate(source) if l.startswith('fn seal_checkpoint('))
stated = [i + 1 for i, l in enumerate(source) if i > first and re.search(r'\b(require_eq|require|r64|r128|bit)\(', l) and not re.match(r'\s*(//|fn |pub fn |#)', l)]
assert len(stated) == 104 and set(hit) <= set(stated) and [source[i - 1].strip() for i in stated if i not in hit] == list(NEVER_FIRST), 'which lines of the relation a refused witness fails first'

# ----- the two Rust phases, the launchpad's own tests and the circuit tool's logs -----
relation = (e / 'relation.txt').read_text(); theirs = (e / 'launchpad-tests.txt').read_text()
assert 'test result: ok. 1 passed; 0 failed; 0 ignored; 0 measured; 13 filtered out' in relation, 'the relation phase did not pass'
assert 'test result: ok. 13 passed; 0 failed; 0 ignored; 0 measured; 1 filtered out' in theirs, 'the launchpad\'s own tests did not pass'
THEIR_TESTS = '''lifecycle_tests::fixture_vectors lifecycle_tests::lifecycle_and_rounding lifecycle_tests::reject_stale_expired_and_early_graduation lifecycle_tests::sqrt_bounds
native_exit_regression::full_curve_round_trip_returns_all_real_principal_less_fees native_fee_tests::native_tiers_and_quote_fee_conservation tests::deterministic_properties tests::exact_input
tests::fee_rounding tests::overflow tests::reject_dust_and_slippage tests::reject_invalid_amounts_and_fee tests::virtual_reserves'''.split()
assert re.findall(r'^test market_math::(\S+) \.\.\. ok$', theirs, re.M) == THEIR_TESTS, 'the thirteen tests of the launchpad\'s market-math, by name'
assert re.findall(r'^GHOST V47A PUBLISHED LAUNCH NUMBERS REPRODUCED fee_bps=(\d+) paid=(\d+) fee=(\d+) reserve=(\d+) burned=(\d+) outstanding=(\d+)$', relation, re.M) == \
       [(str(bps), str(paid), str(fee), str(GRADUATION), '50724637681', '949275362319') for bps, (paid, fee) in PUBLISHED.items()], 'phase: the published numbers'
assert re.findall(r'^GHOST V47A RELATION ACCEPTED (\w+) version=(\d+) phase=(\d) shape=(\dx\d) same_as_launchpad_math=true$', relation, re.M) == \
       [(r['name'], str(r['version'] + 1), str(r['phase'][1]), SHAPE[r['op']][2]) for r in expected], 'phase: accepted transitions'
assert re.findall(r'^GHOST V47A RELATION ACCEPTED AT A LIMIT (\w+)$', relation, re.M) == LIMITS, 'phase: transitions accepted at a limit'
assert re.findall(r'^GHOST V47A RELATION REFUSED (\w+) at line (\d+): (.*)$', relation, re.M) == [(n, l, want[n]) for n, l in negatives], 'phase: refused witnesses and their lines'
last = {m.label: m.rows[-1]['name'] for m in markets}
assert re.findall(r'^GHOST V47A CHECKPOINT REOPENED (\w+) version=(\d+) reserve_notes=2 next_spends_them=(\w+) wrong_keys_refused=4$', relation, re.M) == \
       [(r['name'], str(r['version'] + 1), 'false' if r['name'] in last.values() else 'true') for r in expected], 'phase: every checkpoint reopened, four wrong keys refused each'
pool_state = markets[0].rows[6]; assert pool_state['op'] == GRADUATE
locked = math.isqrt(pool_state['new'][0] * pool_state['new'][1]); assert locked * locked <= pool_state['new'][0] * pool_state['new'][1] < (locked + 1) ** 2
assert f'GHOST V47A RELATION AND FIXTURES EXPORTED markets=3 operations=17 limits=6 refused=154 launchpad_math=MATCHED published_numbers=MATCHED checkpoints_reopened=17 locked_lp_of_the_launchpad={locked}\n' in relation, 'phase: final line'
setup = (e / 'setup.txt').read_text(); assert 'seeded setup' in setup and '--deterministic-rng 4701' in setup, 'the key of this gate is the seeded test key'
inspect = (e / 'inspect.txt').read_text(); size = re.search(r'^Constraints:\s+(\d+)$', inspect, re.M); digest = re.search(r'^Circuit digest:\s+([0-9a-f]{32})\b', inspect, re.M)
assert '(37 leaves)' in inspect.split('private inputs:')[0] and size and digest, 'the circuit tool\'s description of the relation: 37 public fields'

# ----- summary -----
def money(m):
    trades = [r for r in m.rows if r['op'] in (BUY, SELL)]; fees = sum(r['delta'][1] for r in trades); creator = sum(r['delta'][3] for r in trades)
    claims = {who: sum(r['amount'] for r in m.rows if r['op'] == op) for who, op in (('platform', CLAIM_PLATFORM), ('creator', CLAIM_CREATOR))}
    assert fees == sum(claims.values()) + m.s['platform'] + m.s['creator'] == m.fees, f'{m.label}: every fee is owed or was claimed'
    return {'fee_basis_points': m.bps, 'transitions': len(m.rows), 'trades': len(trades), 'fees_charged': fees, 'of_which_owed_to_the_creator': creator, 'of_which_owed_to_the_platform': fees - creator,
            'claimed': claims, 'still_owed_at_the_end': {'platform': m.s['platform'], 'creator': m.s['creator']}, 'paid_in_by_buyers': m.paid_in, 'paid_out_to_sellers': m.paid_out,
            'base_reserve_at_the_end': m.s['base'], 'quote_reserve_at_the_end': m.s['quote'], 'phase_at_the_end': m.s['phase'], 'base_set_aside_to_burn': m.set_aside,
            'base_still_held_by_traders': sum(u for _, u in m.held.values())}
(e / 'gate-status.json').write_text(json.dumps({
    'release': 'BLOCKED', 'suite_revision': 'V47A',
    'scope': 'the launch profile of GHOST Markets V41 as a relation of the private pool: three markets, one per fee tier, every transition compared with the launchpad\'s own arithmetic and proven with a seeded test key; synthetic keys and assets; no GHOST program, no shielded pool proof, no ledger',
    'launch_profile_relation': 'PASSED_LOCAL_SEEDED_KEY', 'launchpad_arithmetic': 'MATCHED', 'tests_of_the_launchpad_run_in_this_build': len(THEIR_TESTS), 'published_launch_numbers': 'REPRODUCED',
    'profile': {'supply_base_units': SUPPLY, 'decimals': 6, 'virtual_quote_lamports': VIRTUAL, 'graduation_quote_lamports': GRADUATION, 'cap_on_reserve_and_unpaid_fees_lamports': CAP, 'curve_floor_base_units': FLOOR,
                'fee_tiers_basis_points': list(TIERS), 'creator_share_of_a_fee_on_the_curve': 'one fifth, rounded down', 'creator_share_after_graduation': 0, 'lamport_kept_in_the_quote_reserve_note': DUST},
    'public_fields': 37, 'relation_constraints_reported_by_the_circuit_tool': int(size.group(1)), 'circuit_digest_reported_by_the_circuit_tool': digest.group(1),
    'markets': {m.label: money(m) for m in markets}, 'transitions_proven': len(NAMES), 'transitions_at_a_limit_proven': LIMITS, 'application_instruction_bytes': 1440, 'proof_shapes': {s['name']: s['shape'] for s in state},
    'refused_witnesses': len(refused), 'refused_where_the_circuit_tool_names_the_same_line': same_line, 'refused_inside_a_helper_whose_call_the_circuit_tool_names': in_helper,
    'lines_of_the_relation_that_state_a_constraint': len(stated), 'of_which_some_refused_witness_fails_first': len(hit), 'never_the_first_to_fail': NEVER_FIRST,
    'checkpoints_decrypted_here': len(state), 'wrong_keys_refused_per_checkpoint': 4, 'hidden_values_searched_in_published_bytes': searched, 'hidden_values_found_in_the_clear': 0,
    'public_by_design': ['who acts in every transition, and so who creates, buys, sells, claims and asks for graduation', 'the operation: open, buy, sell, graduate, claim of the platform, claim of the creator',
                         'the fee tier, the creator and the platform of a market', 'the phase before and after, and so the moment a market is ready and the moment it graduates',
                         'what graduation sets aside to burn; with the profile it gives the base reserve at that moment, and the quote reserve then is the graduation amount by rule',
                         'the state a market opens with: the whole supply, no quote, nothing owed'],
    'readable_by_a_holder_of_the_pool_key': ['both reserves and both fee ledgers after every transition, and so the size of every trade and claim, together with who signed it'],
    'notes_planned': {'deposits_of_creation': 6, 'deposits_of_traders': 6, 'outputs_of_transitions': len(made), 'spent': len(spent)},
    'verifying_key_sha256': vks.pop().hex(), 'proofs_verified_by': 'the circuit tool; this checker verifies none',
    'program_for_this_relation': 'NOT_IMPLEMENTED', 'creation_with_name_symbol_and_metadata': 'NOT_IMPLEMENTED', 'burn_of_the_base_set_aside': 'NOT_IMPLEMENTED', 'shielded_pool_proofs': 'NOT_MADE_IN_THIS_GATE',
    'signed_ledger': 'NOT_EXECUTED', 'independent_audit': 'NOT_PERFORMED', 'production_ceremony': 'NOT_PERFORMED'}, indent=2) + '\n')
print('GHOST V47A LAUNCH PROFILE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY')
V47A_CHECK_PY
(cd "$C" && sha256sum LAUNCH.md check.py tools/xark launchpad/crates/market-math/src/lib.rs launchpad/reference/lifecycle-vectors.csv circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} host/{Cargo.toml,Cargo.lock,tests/launch_profile.rs} > evidence/sources.sha256)
for pin in '9852a825361f54f54c5a5af41015d40d8956523712c61e2e8a7b447e7a311ec6  launchpad/crates/market-math/src/lib.rs' '2e55326bb340d7c8e8dbe383d066e4f20f97b9e2575697f9d40c38236f00f881  launchpad/reference/lifecycle-vectors.csv' '42a951a07bcf9b06390041c133c6b918b72e815a777872131cf7789eabc432d8  circuit/src/lib.rs' '53c729f99b11ec9f3c6fd1db0d6165283d0b5fbe241ac5feb337068eb8c89c87  host/tests/launch_profile.rs' '76728d6c33c07a0a30775d2d15bf9c7e5bfe73c94f81772aab8eda06d9c3ae3f  check.py' '1d6eab416aeac538a6ecf399dcc119decd1262c6f357550a1e0102099eb63244  LAUNCH.md'; do
  grep -Fxq "$pin" "$C/evidence/sources.sha256" || { echo "A source written by this script is not the one it pins (${pin##* }); the script file is damaged." >&2; exit 1; }
done
RUSTUP_DIR=$(realpath "${RUSTUP_HOME:-$HOME/.rustup}")
# Same build environment as the earlier gates, so their release build cache is reused. Host tests are offline; only
# the wasm build of the relation may fetch the crates its pinned lock names, as in V46D2 (the lock is the same one).
local_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb CARGO_NET_OFFLINE=true NO_PROXY=127.0.0.1,localhost "$@"; }
online_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb NO_PROXY=127.0.0.1,localhost "$@"; }
local_run rustc --version | grep -E '^rustc 1\.98\.1([[:space:]]|$)'
xark(){ (cd "$C/circuit" && local_run "$XARK" "$@" </dev/null); }
K="$C/circuit/target/xark/ghost-amm-note-binding"; KM="$M/circuit/target/xark/ghost-amm-note-binding"
# Phase 1: compile the relation. It is a new one: it must not be the circuit of the liquidity pool.
(cd "$C/circuit" && online_run "$XARK" build </dev/null) 2>&1 | tee "$C/evidence/build-circuit.txt"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null)
[[ -s "$K/circuit.xbc" ]]; (cd "$C" && sha256sum circuit/target/xark/ghost-amm-note-binding/circuit.xbc > evidence/circuit.sha256)
if cmp -s "$K/circuit.xbc" "$KM/circuit.xbc"; then echo 'The build produced the circuit V46D2 sealed, not one for this relation.' >&2; exit 1; fi
xark inspect > "$C/evidence/inspect.txt" 2>&1 || { tail -n 20 "$C/evidence/inspect.txt" >&2; exit 1; }
grep -E '^(Constraints|Circuit digest):' "$C/evidence/inspect.txt"
# The complete log of each Rust phase goes to evidence/; the terminal gets it without the 154 refusal lines.
tests(){ (cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" GHOST_V47A_OUT="$C" cargo test --release --locked --offline --test launch_profile "$@" --nocapture --test-threads=1 </dev/null) 2>&1; }
# Phase 2: the launchpad's own market-math, compiled into this test, runs its own 13 tests (its vectors included).
tests market_math:: -- | tee "$C/evidence/launchpad-tests.txt"
grep -Eq '^test result: ok\. 13 passed; 0 failed; 0 ignored; 0 measured; 1 filtered out;' "$C/evidence/launchpad-tests.txt"
# Phase 3: three markets as exact notes, SDK transactions and relation witnesses. Every transition is computed by the
# launchpad's swap_native, graduate and native_fee_split too and must be equal; every checkpoint is reopened from its
# public statement and the pool key; six transitions exactly at a limit are accepted; 154 witnesses are refused, each
# at the line of the relation it must fail.
tests relation_and_fixtures -- --exact | tee "$C/evidence/relation.txt" | sed -e '/^GHOST V47A RELATION REFUSED /d'
grep -Eq '^GHOST V47A RELATION AND FIXTURES EXPORTED markets=3 operations=17 limits=6 refused=154 launchpad_math=MATCHED published_numbers=MATCHED checkpoints_reopened=17 locked_lp_of_the_launchpad=[0-9]+$' "$C/evidence/relation.txt"
[[ $(grep -c '^GHOST V47A RELATION REFUSED ' "$C/evidence/relation.txt") == 154 && $(wc -l < "$C/fixtures/negatives.txt") == 154 && $(wc -l < "$C/fixtures/operations.txt") == 17 && $(wc -l < "$C/fixtures/limits.txt") == 6 ]]
printf 'GHOST V47A the relation refused 154 witnesses natively (evidence/relation.txt names the line for each)\n'
# Phase 4: a deliberately unsafe deterministic test key, then one application proof per transition.
xark setup --deterministic-rng 4701 --domain radix2 > "$C/evidence/setup.txt" 2>&1 || { tail -n 20 "$C/evidence/setup.txt" >&2; exit 1; }
grep -F 'seeded setup' "$C/evidence/setup.txt"
[[ -s "$K/pk.bin" && -s "$K/vk.bin" ]]; (cd "$C" && sha256sum circuit/target/xark/ghost-amm-note-binding/vk.bin > evidence/verifying-key.sha256)
if cmp -s "$K/vk.bin" "$KM/vk.bin"; then echo 'The setup produced the verifying key V46D2 sealed, not one for this relation.' >&2; exit 1; fi
mapfile -t OPS < <(cut -d' ' -f1 "$C/fixtures/operations.txt")
for op in "${OPS[@]}"; do
  [[ "$op" =~ ^t[234]00_[a-z_]+$ ]]
  xark prove --inputs "$C/fixtures/$op.json" --out "$C/proofs/$op" > "$C/evidence/prove-$op.txt" 2>&1 || { echo "the circuit tool did not prove $op; see evidence/prove-$op.txt" >&2; tail -n 12 "$C/evidence/prove-$op.txt" >&2; exit 1; }
  xark verify --proof "$C/proofs/$op/proof.bin" --public-inputs "$C/proofs/$op/public_inputs.bin" > "$C/evidence/verify-$op.txt" 2>&1 || { echo "the circuit tool did not verify the proof of $op; see evidence/verify-$op.txt" >&2; exit 1; }
  grep -Fq 'Proof verified' "$C/evidence/verify-$op.txt"
  xark export --proof "$C/proofs/$op/proof.bin" --public-inputs "$C/proofs/$op/public_inputs.bin" --out "$C/export/$op" --crate-name ghost-state-verifier > "$C/evidence/export-$op.txt" 2>&1
  cmp "$C/export/$op/public_inputs.solana.bin" "$C/fixtures/$op.public.le"
  [[ $(wc -c < "$C/export/$op/instruction_data.bin") == 1440 ]]; cp "$C/export/$op/instruction_data.bin" "$C/fixtures/$op.instruction.bin"
  grep -Fq 'pub const NUM_PUBLIC_INPUTS: usize = 37;' "$C/export/$op/src/lib.rs"; grep -Fq 'pub const SETUP: &str = "seeded";' "$C/export/$op/src/lib.rs"
  cmp "$C/export/$op/verifying_key.solana.bin" "$C/export/${OPS[0]}/verifying_key.solana.bin"
  printf 'GHOST V47A APPLICATION PROOF VERIFIED %s bytes=1440\n' "$op"
done
# The six transitions exactly at a limit are proven and verified too. They belong to no market: nothing is exported.
mapfile -t EDGES < "$C/fixtures/limits.txt"
for edge in "${EDGES[@]}"; do
  [[ "$edge" =~ ^[a-z_]+$ ]]
  xark prove --inputs "$C/fixtures/limit_$edge.json" --out "$C/proofs/limit_$edge" > "$C/evidence/prove-limit_$edge.txt" 2>&1 || { echo "the circuit tool did not prove the transition at a limit $edge; see evidence/prove-limit_$edge.txt" >&2; tail -n 12 "$C/evidence/prove-limit_$edge.txt" >&2; exit 1; }
  xark verify --proof "$C/proofs/limit_$edge/proof.bin" --public-inputs "$C/proofs/limit_$edge/public_inputs.bin" > "$C/evidence/verify-limit_$edge.txt" 2>&1 || { echo "the circuit tool did not verify the proof of the transition at a limit $edge; see evidence/verify-limit_$edge.txt" >&2; exit 1; }
  grep -Fq 'Proof verified' "$C/evidence/verify-limit_$edge.txt"
  printf 'GHOST V47A PROOF AT A LIMIT VERIFIED %s\n' "$edge"
done
(cd "$C" && sha256sum -c evidence/circuit.sha256 >/dev/null && sha256sum -c evidence/verifying-key.sha256 >/dev/null)
# Phase 5: the circuit tool itself must refuse every witness the relation refused natively, and write nothing for it.
# What it says for each is kept; the checker holds the line it names against the line the native run named.
n=0
while read -r bad line; do
  [[ "$bad" =~ ^[a-z0-9_]+$ && "$line" =~ ^[0-9]+$ ]]
  if xark prove --inputs "$C/fixtures/$bad.json" --out "$C/refused/$bad" > "$C/evidence/negative/$bad.txt" 2>&1; then echo "the circuit tool proved the refused witness $bad" >&2; exit 1; fi
  grep -Fq 'witness does not satisfy the circuit' "$C/evidence/negative/$bad.txt" || { echo "$bad was not refused as an unsatisfied witness; see evidence/negative/$bad.txt" >&2; tail -n 5 "$C/evidence/negative/$bad.txt" >&2; exit 1; }
  [[ -z $(find "$C/refused/$bad" -type f 2>/dev/null) ]]
  n=$((n+1)); if (( n % 77 == 0 )); then printf 'GHOST V47A the circuit tool has refused %s of 154 witnesses\n' "$n"; fi
done < "$C/fixtures/negatives.txt"
[[ $n == 154 ]]
# Phase 6: separate reconciliation with its own arithmetic and its own Poseidon, then reseal the baselines.
py -u "$C/check.py" "$C" | tee "$C/evidence/postcheck.txt"
grep -Fxq 'GHOST V47A LAUNCH PROFILE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' "$C/evidence/postcheck.txt"
verify
cmp "$C/tools/xark" "$M/tools/xark"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null && sha256sum -c evidence/circuit.sha256 >/dev/null && sha256sum -c evidence/verifying-key.sha256 >/dev/null)
(cd "$C" && { sha256sum DO_NOT_DEPLOY.txt LAUNCH.md check.py tools/xark launchpad/crates/market-math/src/lib.rs launchpad/reference/lifecycle-vectors.csv host/{Cargo.toml,Cargo.lock,tests/launch_profile.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} circuit/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin}; find fixtures proofs export evidence -type f ! -name v47a-results.sha256 -print0 | sort -z | xargs -0 sha256sum; } > evidence/v47a-results.sha256 && sha256sum -c evidence/v47a-results.sha256 >/dev/null)
# The build cache of the relation is large and can be made again. After a pass it is removed unless asked for.
if [[ "${GHOST_V47A_KEEP_BUILD:-0}" != 1 && -n "$C" && -d "$C/circuit/target/xark-wasm" ]]; then
  BUILD_SIZE=$(du -sh "$C/circuit/target/xark-wasm" 2>/dev/null | cut -f1)
  rm -rf -- "$C/circuit/target/xark-wasm"
  printf 'GHOST V47A removed the build cache of the relation (%s); the circuit, both keys and every proof stay in the candidate. GHOST_V47A_KEEP_BUILD=1 keeps it.\n' "$BUILD_SIZE"
fi
printf '\nGHOST V47A LAUNCH PROFILE RELATION PASSED -- SEEDED TEST KEY, NOTHING SETTLED.\nCandidate: %s\nEvidence: %s/evidence/v47a-results.sha256\nRead %s/LAUNCH.md: section 4 says what is public and to whom, section 5 where the fees are, section 8 who holds the pool key, section 10 what is yours to decide.\nThe program for this relation, the ledger run, the independent audit and the ceremony remain OPEN. Never deploy.\n' "$C" "$C" "$C"
