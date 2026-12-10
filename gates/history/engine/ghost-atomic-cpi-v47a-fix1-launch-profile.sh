#!/usr/bin/env bash
# V47A FIX1: the launch profile of the launchpad itself (1,000,000,000 tokens, a curve from a valuation of 30 SOL to
# one of 420 SOL, a fee of 2%, 3% or 4%, 30% of every fee to the creator and 70% to the platform, all liquidity locked
# for good) as a relation of the private pool. It replaces V47A, which proved the profile of another program in the
# launchpad's archive (GHOST Markets V41) and must not be built on. Proof feasibility, as V46D2 was for the liquidity
# pool: this gate writes the relation with the numbers of the launchpad's three mainnet tier records (carried here
# byte for byte), proves three markets of 16 transitions and eight transitions exactly at a limit with a seeded
# test key, has the circuit tool refuse 151 bad witnesses at the rule each one breaks, and checks all of it again
# with a separate checker, which also prices every trade on a curve the way the launchpad's present rail does.
# LAUNCH.md says what is public, where the fees are, what a program must still do and who holds the pool key. No
# GHOST program exists for this relation, nothing signs for a pool address, no shielded pool proof is made and
# nothing is settled. Needs the sealed xark binary; no prover, no validator. Synthetic keys and a seeded verifying
# key. No real keys/funds, public RPC or deployment.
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
  py - "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" "$H" "$L" "$M" <<'V47AF1_BASELINE'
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
print('GHOST V47A FIX1 SEALED V46E1, V46D5, V46D4, V46D3, V46D2, V46D1, V46C3, V46C2, V46C1, V46B3 FIX1, B2, B1 AND V45 BASELINE MATCHED')
V47AF1_BASELINE
}
verify
# The circuit tool is the xark 0.3.1 binary V46C1 used and every gate since has sealed. Nothing is installed.
XARK="$M/tools/xark"
[[ -f "$XARK" && -x "$XARK" ]] || { echo "The sealed xark binary is missing or not executable: $XARK. No candidate created." >&2; exit 1; }
"$XARK" --version | grep -E '^xark 0\.3\.1([[:space:]]|$)' >/dev/null || { echo "This gate needs xark 0.3.1; $XARK reports: $("$XARK" --version 2>&1 | head -n 1). No candidate created." >&2; exit 1; }
C=$(mktemp -d "$W/launch-profile-v47a-fix1.XXXXXX")
trap 'rc=$?; echo "V47A FIX1 stopped at line $LINENO (exit $rc); candidate preserved: $C" >&2' ERR
printf '\nGHOST V47A FIX1 candidate: %s\n' "$C"
mkdir -p "$C"/{host/tests,circuit/src,launchpad/ops/records,reference,evidence/negative,proofs,export,refused,tools}
cp "$M/host/"{Cargo.toml,Cargo.lock} "$C/host/"
cp "$M/circuit/"{Cargo.toml,Cargo.lock,rust-toolchain.toml} "$C/circuit/"
cp -L "$XARK" "$C/tools/xark"; chmod 700 "$C/tools/xark"; XARK="$C/tools/xark"; "$XARK" --version > "$C/evidence/xark-version.txt"
printf '%s\n' "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" "$H" "$L" "$M" > "$C/evidence/prior-paths.txt"
cat > "$C/DO_NOT_DEPLOY.txt" <<'NOTICE'
TEST ONLY. The launch profile of the launchpad (1,000,000,000 tokens, a curve from a valuation of 30 SOL to one of 420 SOL, a fee of 2%, 3% or 4%, 30% of it to the creator and 70% to the platform, liquidity locked for good) written as a relation of the private pool, and proven with a seeded Groth16 key that anyone can forge, over synthetic notes of publicly known test keys and three synthetic mints. It replaces V47A, which proved the profile of another program; do not build on a V47A candidate. launchpad/ holds three records of the owner's own repository, byte for byte, from which the profile is read; reference/ holds a script this gate does not run. The pool keys of this candidate are in fixtures/pool-keys.txt and are derived from fixed labels: they hide nothing; fixtures/*.json are the private witnesses of this test. No program exists for this relation: nothing checks who signs, nothing mints, nothing was sent to a ledger, and no shielded pool proof was made. Reserves, fees and sizes are hidden from the public only, not from a holder of the pool key, and who acts is public (LAUNCH.md, section 4). No independent review has looked at this relation. Never deploy it, never use it with real keys or funds, and do not publish fixtures, witnesses or keys from this directory.
NOTICE
cat > "$C/LAUNCH.md" <<'V47AF1_NOTES'
# V47A FIX1: the launchpad's launch profile as a relation of the private pool

TEST ONLY. Synthetic keys and assets, a seeded verifying key. No program, no shielded pool proof, no ledger.
Read sections 4, 7 and 8 before quoting this.

This file describes a run that ended with the PASSED line and `evidence/v47a-fix1-results.sha256`. The gate writes
it before anything is proven: in a candidate of a stopped run it describes what was intended, not what happened.

**This replaces V47A.** V47A proved the profile of another program in your archive, GHOST Markets V41: a million
tokens, a virtual 3.5 SOL, a burn at graduation, a fifth for the creator. That was my misreading of "the same
mechanics", and you corrected it: 1 billion tokens, 30 SOL starting and 420 SOL graduation valuation, a fee of 2%,
3% or 4%, 30% to the creator and 70% to the platform, all launch liquidity locked for good. That is the profile
of your launchpad's main rail, and it is what this gate proves. Do not build on a V47A candidate.

## 1. What ran

- **The profile.** Read from the archive you uploaded: `shared/src/tiers.ts`, `shared/src/curve.ts`,
  `shared/src/constants.ts`, and the records of your three mainnet configurations under `ops/records`. The gate
  carries those three records byte for byte (`launchpad/ops/records` in the candidate, pinned by hash), and the
  checker takes the supply, both valuations, the amount raised, the tiers, the split and the lock from them.
- **The relation.** One relation with those numbers as its constants: the curve, the fee, the split, graduation,
  the lock, claims. Section 2 lists every rule and where it is from.
- **Three markets, one per fee tier, 16 transitions.** At 3%: open, two buys, a sell, a claim of the creator, the
  buy that completes the curve exactly and graduates the market, a buy and a sell in the pool after graduation, a
  claim of the platform, a claim of the creator. At 2% and at 4%: open, a buy of exactly half the supply, and the
  sale of all of it, which empties the quote reserve.
- **The stated rules, held separately.** Before a transition becomes a witness, the test holds it against the
  rules without the formulas: the trader gets the most that does not lower the product the price is taken from,
  the fee is the least that is not below the rate, the creator's part is the most that is not above 30%.
- **Proofs.** Each of the 16 is proven and verified by the circuit tool under a seeded test key, and exported as
  the 1,408 bytes a program would be given (256 of proof, 36 public fields). Eight more transitions, each exactly
  on the limit of a rule, are proven and verified as well (section 6).
- **Refusals.** 151 witnesses the relation must refuse, each aimed at one rule. For each, the native run records
  the line of the relation that refuses it, the test requires that line to be the rule that was broken, and the
  circuit tool, asked to prove it, refuses and names the same place (section 6).
- **A separate checker** (`check.py`, own integer arithmetic, own Poseidon) computes the three markets a third
  time, opens every checkpoint with the pool key, follows the supply and the lamports through every step, and
  prices every trade on the curve once more the way your present rail does (section 2).

Nothing was sent anywhere. No shielded pool proof was made; your prover is not needed for this gate.

## 2. The mechanics, and where each is from

| Rule of your launchpad | From | Here |
|---|---|---|
| 1,000,000,000 tokens, six decimals, fixed | `constants.ts`, tier records | the opening state |
| All of it in the market at launch, none for the creator | `curve.ts` | same |
| A curve from a valuation of 30 SOL to one of 420 SOL | `tiers.ts`, tier records | same; see below |
| Graduation when 88.576623265 SOL are raised | tier records | same number |
| A fee of 2%, 3% or 4%, fixed per token, no schedule | `tiers.ts`, tier records | same |
| ... in SOL: from the payment of a buy, the proceeds of a sell | `curve.ts` | same |
| ... rounded up to the lamport | Meteora's arithmetic | same |
| The same fee after graduation | tier records | same |
| 30% of a curve fee to the creator, the rest to the platform | `tiers.ts` | 30% / 70% of the whole fee |
| After graduation creators are paid 30% of the pool fees | `CREATOR_POOL_PAYOUT_PCT` | 30% / 70%, by the proof |
| All graduated liquidity locked for good | `tiers.ts`, tier records | no operation removes any |
| Nothing charged by the platform at graduation | `tiers.ts` | nothing charged |
| Nothing burned, nothing left over | `curve.ts` | same |
| The last buy completes the curve exactly | `closingBuy` in `meteora.ts` | an exact payment |
| A trade names the least it accepts | the site's slippage | at least 1; checked |
| Creator and platform claim what they are owed | Meteora's fee claims | same, whenever they like |
| Name, symbol, picture, description, links | the launch form | section 7 |

**The curve.** With R the base reserve and q the quote reserve, the price on the curve is that of the constant
product of 13 x R + supply and 13 x q + 420 SOL; 13 is 420 / 30 - 1. With nothing raised that price values the
supply at 30 SOL exactly. With 88.576623265 SOL raised it values the supply at 420 SOL less a fraction of a
lamport, and it is then also the plain price q / R of the two reserves. So nothing has to happen at graduation:
the buy that reaches that amount ends the curve, and the pool goes on with what it holds, 210,896,722 tokens and
88.576623265 SOL, as a plain constant product. 789,103,278 tokens (78.9% of the supply) are sold on the way.
The rounding is always the pool's: prices down, fees up.

One buy that takes a fresh market exactly to graduation:

| Fee | Paid | Fee taken | Raised | Tokens bought |
|---|---|---|---|---|
| 2% | 90.384309455 SOL | 1.807686190 SOL | 88.576623265 SOL | 789,103,277.940455 |
| 3% | 91.316106459 SOL | 2.739483194 SOL | 88.576623265 SOL | 789,103,277.940455 |
| 4% | 92.267315902 SOL | 3.690692637 SOL | 88.576623265 SOL | 789,103,277.940455 |

One lamport more is refused; one lamport less leaves the market on the curve.

**Against your present rail.** Your rail prices this curve with Meteora's program, in fixed point. The checker
writes that arithmetic out, takes the start and end price and the amount raised from your tier records, and first
shows that it reproduces 68 numbers computed with Meteora's own SDK (version 2.0.0, the one your `package.json`
pins; `reference/meteora-reference.cjs` made them, and the gate does not run it). Then it prices every trade on
a curve of this run there too, from the same amount raised: 11 trades. The margin it requires is one unit plus
one part in 100,000,000. The largest difference found is six parts in a thousand million: one SOL at 3% on a
fresh market buys 31,390,860.128059 tokens here and 31,390,859.941303 there. The reason is that Meteora's
configuration starts six parts in a thousand million above 30 SOL (at 30.00000018); this relation starts at
30 SOL exactly.

What differs from your present rail, in full:

- **Meteora's own charges are not taken over.** There Meteora keeps 20% of every curve fee and 0.2% of the
  liquidity at graduation. Here the whole fee is split 30 / 70 and graduation costs nothing.
- **After graduation.** There the liquidity moves into a second pool, the platform's locked position collects
  that pool's fees, and creators are paid their 30% in payout runs. Here the same pool goes on, the 30% is part
  of what is proven, and the creator claims it himself. If you want the pool fees to be the platform's alone,
  with payouts as today, say so: it is one line of the relation (section 10).
- **Where the numbers live.** Both reserves and both fee ledgers are private state. Every transition publishes
  them encrypted under the pool key, by the rule of CHECKPOINT.md (V46D2): same key schedule, same pad, same
  commitments. The assets are notes of the shielded pool: two reserve notes owned by the pool address, and the
  note the actor pays with or is paid.
- **One lamport.** Creation puts one lamport into the quote reserve note and it never leaves, so the note exists
  from the first state on and while the reserve and both ledgers are zero. It is nobody's.
- **No cap.** Nothing limits a market but what a note can hold (2^64 - 1 lamports). A buy that fills the quote
  reserve note to exactly that is proven in this run; one lamport more is refused.
- **The creator's first buy.** Your site lets a creator buy in the transaction that creates the pool. Here
  opening and the first buy are two transitions; whether one may follow the other at once is for the program.
- **SOL only.** Your rail also has configurations for other pair tokens. This relation prices in SOL.
- **Locked means: no way out.** The relation has five operations - open, buy, sell, and the two claims - and none
  of them takes anything out of a reserve except a trade at the pool's price. There are no LP shares. With the
  upgrade authority of a program this is a statement about the code, not a guarantee.

## 3. What a transition proves

One relation, five operations: open, buy, sell, claim of the platform, claim of the creator.
36 public fields:

- the market: pool address, base mint, application id, fee tier, creator, platform;
- the hash of the state before and of the state after (reserves, both ledgers, phase, version, a salt, the key);
- who acts, the phase before and after, the operation, the version and a slot window, a hash of the request;
- the two reserve notes spent and the two created, and the private transaction hash of the shielded pool
  transaction that moves them;
- the commitment of the pool key before and after, and seven encrypted elements: the state after and what a
  key holder needs to spend the new reserve notes.

It proves that the state after follows from the state before by the rules of section 2; that the notes moved are
exactly those amounts, owned by exactly those parties, plain token notes and nothing else; and that the
checkpoint holds the state the hash commits to. The note shapes are fixed: open 2 to 2, a trade 3 to 3, a claim
2 to 3. Your prover made all three proof shapes they need (2x2, 3x4, 2x4) in V46E1.

The quote reserve note always holds the reserve, both ledgers and the one lamport. Fees are owed out of that
note; they are never part of what the curve or the pool prices.

The application id is a new one. No state, proof or reserve note of the liquidity pool relation or of the V47A
relation satisfies this one; two of the refused witnesses try exactly that.

## 4. What is public, what is hidden, and from whom

Use the words of your own `docs/PRIVACY_MODEL.md`: confidential, not anonymous.

**To anybody.**
- That a market exists, and everything of its creation: mint, name, symbol, picture, description, links, creator,
  platform, fee tier, and the whole supply going to the pool address.
- Every transition: who acts, which operation it is, and when. So: who created, who bought, who sold, who claimed,
  how often. Not how much.
- The buy that graduates a market. At that moment its quote reserve is 88.576623265 SOL by rule, and with the
  profile its base reserve is known to within rounding. The fee ledgers are not.
- What wallets put into the shielded pool and take out of it, as V46E1 showed (FUNDING.md, section 3).

**To nobody without the pool key.** The size of any trade; the reserves at any other moment; the price; what fees
have accrued, and how much a claim took. A hidden size means a hidden price: nobody without the key can draw a
chart. Somebody has to publish one, and how fine it is decides how much of the sizes it gives back (section 8).

**To a holder of the pool key.** Both reserves and both ledgers after every transition, and so every size with
the wallet that signed it. A key opens its own state and every later one, never an earlier one.

**What can still be worked out.** The direction of every trade is public, so the number of buys and sells is. The
buy that graduates a market is known to have brought the reserve to the graduation amount. A wallet that takes
all it has out of the shielded pool shows its net result. A claim's amount shows when the claimant withdraws it.

The checker searches what the 16 transitions would publish for 251 values that must stay hidden (reserves,
ledgers, amounts, outputs, fees, salts, keys, blindings) and finds none in the clear. That is a search of bytes,
not a proof that nothing can be inferred.

## 5. Fees: the creator, the platform, and "taxes"

- **Who.** The creator and the platform's treasury are two addresses fixed when the market is created. They are
  public fields of every proof of that market and part of every state hash: no transition can name others.
- **How much.** The fee tier is fixed the same way. The relation refuses any other rate, a fee one lamport short
  or long, a creator's part one lamport more or less, a creator's part of a fifth or of nothing after graduation
  (the two rules of the profile V47A proved), and a fee that is kept in the reserve or owed to nobody.
- **Where.** In the quote reserve note, as two ledgers of the private state. A trade can only add to them, and a
  claim of one cannot take the other.
- **Claiming.** The one who is owed asks; a shielded note of the whole ledger is paid; the ledger is zero after.
  Refused: a claim by anybody else, of more, of less, of nothing, of the other ledger, in the base asset, to
  another wallet, or one that takes a lamport or a token of the locked liquidity with it. A claim of a single
  lamport is accepted.
- **In this run.** At 3%: 3.691930365 SOL of fees on six trades; 1.107579109 SOL to the creator, 2.584351256 SOL
  to the platform; all of it claimed, nothing left owed. Of that, 0.884564097 SOL came from the two trades after
  graduation, and 0.265369229 SOL of it was the creator's. At 2% and 4% the fees stay owed in the note after the
  reserve is empty: they do not leave with the last seller.
- **"Taxes".** The word does not occur in the archive, and the only charge on a trade of your launchpad is the
  fee tier with the split above. That is what is built. If you mean something else - different rates for buys
  and sells, a share for a third address - say what, and it becomes a field of the market. One limit you should
  know: a charge on transfers between wallets cannot be enforced. Notes in the shielded pool move without the
  pool's program. Only trades can be charged.

To claim, one must be able to read the pool: both the creator and the platform need the pool key, or somebody who
has it must prove for them (sections 7 and 8).

## 6. What is checked

- 16 transitions: held against the stated rules; accepted by the relation run natively; proven and verified by
  the circuit tool; equal to the checker's own computation, number by number.
- Every checkpoint decrypted twice (Rust, Python) with the key of its state, and accepted only if it opens the
  proven state hash and both reserve notes; four wrong keys refused for each. The reserve notes recovered that
  way are the ones the next transition spends.
- Every note commitment, private transaction hash, state hash and intent recomputed by the checker.
- The supply and the lamports after every step: reserve and notes held add up to the supply; payments equal
  reserve, ledgers, proceeds and claims.
- The profile: the relation's constants are the numbers of your tier records; the starting valuation is 30 SOL
  exactly; the graduation amount is the last lamport at which the valuation is not above 420 SOL; the price is
  the same before and after graduation to within one part in a million million.
- 151 refused witnesses. The relation states a constraint on 85 lines; 80 of them are the first line some
  refused witness fails. The other 5 can never be first, and `evidence/gate-status.json` says why for each. The
  circuit tool names the same line for the 96 refusals inside the body of the relation, and for the other 55
  the call of the helper they are in.
- Which of those lines the witnesses show to be needed. This was surveyed once on these sources before delivery
  and is not repeated by the gate (it takes 80 builds): with the constraints of one line taken out, does the
  relation accept a witness it refused there? For 73 of the 80 lines it does. For the other 7 - all of them
  range checks - a later line refuses the same witnesses, so these witnesses do not show that the line is needed.
- Limits, from both sides. Met exactly inside the three markets: a least output equal to the output; the
  graduation amount; the last lamport of a curve's quote reserve; a window that ends 32 slots after it starts.
  Met exactly by eight further transitions, proven too: a payment of two lamports; a sale that pays one lamport;
  a fee whose split leaves the largest remainder; a buy that stops one lamport before graduation; a pool buy
  that leaves one base unit; a pool sale that leaves one lamport; a buy that fills the quote reserve note to the
  last lamport a note can hold; a claim of one lamport. Each has a refused neighbour one unit further. Three of
  the eight start from a state no market of this run reaches; the witness names it, and nothing else is assumed
  of it.

## 7. What this gate does not do

There is no program for this relation. Until there is one, a proof binds numbers and notes; nothing on a ledger
checks who signed, in what order, or when. What the program (V47B) must do, beyond what revision 3 already does
for the liquidity pool (store the state hash, the reserve notes, the key commitment and the checkpoint; compare
them; check the window; sign for the pool address only with a valid proof):

1. **Creation.** Make the mint with the fixed supply and give up the mint authority; record name, symbol and
   metadata link; deposit the whole supply and one lamport into the shielded pool for the pool address; refuse a
   creator or a treasury that is the pool address itself. Creation and opening are two transactions: the opening
   proof needs the positions the deposits got.
2. **Who may open.** The relation does not say. Whoever opens chooses the first pool key. If anybody could, a
   stranger could open your market under a key only the stranger has. My proposal: the creator signs, and the
   platform signs too, after checking the key it was given against the commitment in the proof. Then the platform
   holds the key of every market from the first state on, which it needs anyway to claim its fees.
3. **The actor signs.** For a claim that is the creator or the treasury.
4. **The creator's first buy,** if you want it to come before anybody else's (section 2).
5. **A pause that never stops sells or claims** (V14A, finding R01).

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
- **The last buy of a curve.** It must pay exactly what the curve has left, and only somebody who can read the
  state knows that amount. With orders, the service fills such a buy up to the graduation amount and returns the
  rest, as your site's closing buy does today.
- **A revision of the relation at its edges** (the third input becomes an order note, the public actor goes, a
  way to cancel is added, a buy may return change), a program for it, and the service. The state machine, the
  curve, the fees and the checkpoint stay exactly as proven here.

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
2. **V47C** - a launch on a local ledger: creation, private funding as in V46E1, trades, graduation, trades in
   the pool, claims, every proof made during the run, your prover for the shielded pool proofs.
3. **V47D** - the key holder's side: orders, cancelling, the published price. After your decision on section 8.
4. **The launchpad itself**, last, when the protocol under it is final. In the tree you uploaded that means:
   creation goes to the private program (name, symbol, picture, description and links stay what they are: public
   metadata); the token page takes price, market value and progress to 420 SOL from the key holder's service
   instead of from an account anybody can read; buying and selling go through the wallet's shielded notes; the
   Meteora rail, the public native rail and every listing except $PRV are removed; fee pages show the creator's
   and the platform's ledgers to those who may read them; the documentation says what section 4 says. The wallet
   code there is on version 0.9.0-alpha of the shielded pool SDK; the gates pin 0.10.0.
5. **$PRV** stays what it is: a public token with a public pool on your present rail. Nothing here can make its
   history private. What "platform token" should mean inside the new system is yours to say (section 10).

The independent audit (V14F) and the ceremony come after the relations are frozen, and neither I nor a local test
can stand in for them. Every relation is its own object to audit: the liquidity pool (V46), this one, and the
order revision if you choose (c). Fewer is cheaper. Decide before the freeze which of them the product needs.

Do not deploy any of this. No real funds, no real keys.

## 10. Decisions for the project owner

1. **The creator's 30% after graduation**: proven and claimed by the creator, as built here; or the platform's
   alone, with payouts as today (section 2).
2. **Who holds the pool key in a public launch**: (a), (b) or (c) of section 8. Default: (b) now, (c) next.
3. **If (c)**: who runs the service; who else holds the keys for the day it stops; how coarse the published
   price is.
4. **Who may open a market**: the creator alone, or the creator and the platform together (my proposal).
5. **"Taxes"**: confirm the fee tier and its split as built, or say what else you mean (section 5).
6. **Other pair tokens**: SOL only, as built; or the pairs of your rail too. Each is its own set of constants.
7. **$PRV**: listed as it is and nothing more; or also what part of the platform's fees is spent on; or a pool of
   its own on the private side. None of these is built.
8. **Which relations go to audit** (section 9).
9. Still open from before: CHECKPOINT.md section 8 (V46D2), and FUNDING.md section 7 (V46E1).
V47AF1_NOTES
# Three files of the launchpad's own repository, byte for byte: the records of its mainnet tier configurations under
# ops/records. The pins below are their SHA-256 there. The profile this gate proves is read from them.
cat > "$C/launchpad/ops/records/mainnet-tier-200-9mfMTByQxFvbe3iTU3Gvq91MH9w6jL3cZnQewQXJsePr.json" <<'V47AF1_RECORD_200'
{
  "network": "mainnet",
  "config": "9mfMTByQxFvbe3iTU3Gvq91MH9w6jL3cZnQewQXJsePr",
  "signature": "2hyuzQeHpjMwSD7Bgj3Uqh4mLNdZKzgUCWyptD43zwqdp5KgZcheufMKuxNJx3HqLaeqqrrMNjAZUF6eBretw57b",
  "partner": "GHByn2iCdiHGxZmosDMQU2CgTNYYN94KG6j2McxPZkV",
  "createdAt": "2026-11-23T09:02:28.229Z",
  "plan": {
    "tierId": "tier-200",
    "feeBps": 200,
    "feeLabel": "2%",
    "envKey": "DBC_CONFIG_200",
    "economics": {
      "initialMarketCapSol": 30,
      "migrationMarketCapSol": 420,
      "creatorFeeSharePct": 30,
      "migrationFeePct": 0,
      "creatorMigrationFeeSharePct": 0
    },
    "feeTerms": {
      "curveFeeNumerator": "20000000",
      "curveFeeFirstFactor": 0,
      "curveFeeSecondFactor": "0",
      "curveFeeThirdFactor": "0",
      "curveBaseFeeMode": 0,
      "curveDynamicFeeInitialized": false,
      "collectFeeMode": 0,
      "migrationOption": 1,
      "migrationFeeOption": 6,
      "migratedPoolFeeBps": 200,
      "migratedDynamicFee": 0,
      "migratedCollectFeeMode": 0,
      "migratedPoolBaseFeeMode": 0,
      "migratedSchedulerConfigured": false
    },
    "summary": {
      "totalSupply": "1000000000",
      "tokenDecimals": 6,
      "initialMarketCapSol": "30",
      "migrationMarketCapSol": "420",
      "encodedMigrationMarketCapSol": "420.000000",
      "solRaisedAtGraduation": "88.576623265",
      "keeperGraduates": true,
      "solDepositedAsLiquidity": "88.399470019",
      "migrationFeeSol": "0",
      "meteoraGraduationFeeBps": 20,
      "meteoraGraduationFeeSol": "0.177153246",
      "creatorCurveFeeSharePct": 30,
      "platformCurveFeeSharePct": 70,
      "creatorLockedLpPct": 0,
      "platformLockedLpPct": 100,
      "lockedLpBpsAtDayOne": 10000,
      "sqrtStartPrice": "101036978723608847",
      "migrationSqrtPrice": "378045756631117546",
      "curvePoints": 1
    }
  }
}
V47AF1_RECORD_200
cat > "$C/launchpad/ops/records/mainnet-tier-300-ZpDzCGdYiW9U3u5gjKLMQgSfDEBKgEJ4q3Xz4m2o2AC.json" <<'V47AF1_RECORD_300'
{
  "network": "mainnet",
  "config": "ZpDzCGdYiW9U3u5gjKLMQgSfDEBKgEJ4q3Xz4m2o2AC",
  "signature": "4ThLCrWhgzY7rYtDACvTxRvUdmm5igfHrWpE8qzmyChmsVdDsjaC17qQ3NNxqFbNkqwac3Yi6yAfqXNVkJjpTaBV",
  "partner": "GHByn2iCdiHGxZmosDMQU2CgTNYYN94KG6j2McxPZkV",
  "createdAt": "2026-11-23T09:02:30.780Z",
  "plan": {
    "tierId": "tier-300",
    "feeBps": 300,
    "feeLabel": "3%",
    "envKey": "DBC_CONFIG_300",
    "economics": {
      "initialMarketCapSol": 30,
      "migrationMarketCapSol": 420,
      "creatorFeeSharePct": 30,
      "migrationFeePct": 0,
      "creatorMigrationFeeSharePct": 0
    },
    "feeTerms": {
      "curveFeeNumerator": "30000000",
      "curveFeeFirstFactor": 0,
      "curveFeeSecondFactor": "0",
      "curveFeeThirdFactor": "0",
      "curveBaseFeeMode": 0,
      "curveDynamicFeeInitialized": false,
      "collectFeeMode": 0,
      "migrationOption": 1,
      "migrationFeeOption": 6,
      "migratedPoolFeeBps": 300,
      "migratedDynamicFee": 0,
      "migratedCollectFeeMode": 0,
      "migratedPoolBaseFeeMode": 0,
      "migratedSchedulerConfigured": false
    },
    "summary": {
      "totalSupply": "1000000000",
      "tokenDecimals": 6,
      "initialMarketCapSol": "30",
      "migrationMarketCapSol": "420",
      "encodedMigrationMarketCapSol": "420.000000",
      "solRaisedAtGraduation": "88.576623265",
      "keeperGraduates": true,
      "solDepositedAsLiquidity": "88.399470019",
      "migrationFeeSol": "0",
      "meteoraGraduationFeeBps": 20,
      "meteoraGraduationFeeSol": "0.177153246",
      "creatorCurveFeeSharePct": 30,
      "platformCurveFeeSharePct": 70,
      "creatorLockedLpPct": 0,
      "platformLockedLpPct": 100,
      "lockedLpBpsAtDayOne": 10000,
      "sqrtStartPrice": "101036978723608847",
      "migrationSqrtPrice": "378045756631117546",
      "curvePoints": 1
    }
  }
}
V47AF1_RECORD_300
cat > "$C/launchpad/ops/records/mainnet-tier-400-Df1MFrFj9HB8sNPUyDJFL869t2QDuuTCP2ymimyCWTP8.json" <<'V47AF1_RECORD_400'
{
  "network": "mainnet",
  "config": "Df1MFrFj9HB8sNPUyDJFL869t2QDuuTCP2ymimyCWTP8",
  "signature": "3mtMqAXLRzfonmq8f2o5qnTdYkqhw4XYyUBQb2zJr6oaGhuVpwpynpFGJsZ6gAXgjveLrEqwnNfynLANsm6qV7fQ",
  "partner": "GHByn2iCdiHGxZmosDMQU2CgTNYYN94KG6j2McxPZkV",
  "createdAt": "2026-11-23T09:02:33.377Z",
  "plan": {
    "tierId": "tier-400",
    "feeBps": 400,
    "feeLabel": "4%",
    "envKey": "DBC_CONFIG_400",
    "economics": {
      "initialMarketCapSol": 30,
      "migrationMarketCapSol": 420,
      "creatorFeeSharePct": 30,
      "migrationFeePct": 0,
      "creatorMigrationFeeSharePct": 0
    },
    "feeTerms": {
      "curveFeeNumerator": "40000000",
      "curveFeeFirstFactor": 0,
      "curveFeeSecondFactor": "0",
      "curveFeeThirdFactor": "0",
      "curveBaseFeeMode": 0,
      "curveDynamicFeeInitialized": false,
      "collectFeeMode": 0,
      "migrationOption": 1,
      "migrationFeeOption": 6,
      "migratedPoolFeeBps": 400,
      "migratedDynamicFee": 0,
      "migratedCollectFeeMode": 0,
      "migratedPoolBaseFeeMode": 0,
      "migratedSchedulerConfigured": false
    },
    "summary": {
      "totalSupply": "1000000000",
      "tokenDecimals": 6,
      "initialMarketCapSol": "30",
      "migrationMarketCapSol": "420",
      "encodedMigrationMarketCapSol": "420.000000",
      "solRaisedAtGraduation": "88.576623265",
      "keeperGraduates": true,
      "solDepositedAsLiquidity": "88.399470019",
      "migrationFeeSol": "0",
      "meteoraGraduationFeeBps": 20,
      "meteoraGraduationFeeSol": "0.177153246",
      "creatorCurveFeeSharePct": 30,
      "platformCurveFeeSharePct": 70,
      "creatorLockedLpPct": 0,
      "platformLockedLpPct": 100,
      "lockedLpBpsAtDayOne": 10000,
      "sqrtStartPrice": "101036978723608847",
      "migrationSqrtPrice": "378045756631117546",
      "curvePoints": 1
    }
  }
}
V47AF1_RECORD_400
# Not run by this gate: the script that computed, with Meteora's own SDK, the reference numbers the checker carries.
cat > "$C/reference/meteora-reference.cjs" <<'V47AF1_REFERENCE'
// Not run by the gate. Reference numbers from Meteora's own SDK for the curve of the launchpad's mainnet tier
// configurations. It produced the table METEORA_SDK that the checker of this gate carries; run it to make them again:
//   npm install @meteora-ag/dynamic-bonding-curve-sdk@2.0.0 bn.js   (the version the launchpad's package.json pins)
//   node meteora-reference.cjs
// The parameters are the ones shared/src/curve.ts of the launchpad passes to buildCurveWithMarketCap. The output
// names the start price, the price and the amount raised at graduation -- the three numbers the tier records under
// ops/records hold as sqrtStartPrice, migrationSqrtPrice and solRaisedAtGraduation -- and the liquidity of the one
// curve segment, which the records do not hold.
const fs = require('fs'), path = require('path');
const sdk = require('@meteora-ag/dynamic-bonding-curve-sdk');
const BN = require('bn.js');
// The SDK's own curve functions (it exports the quote of a first buy, not the arithmetic of a later sale).
const dist = path.dirname(require.resolve('@meteora-ag/dynamic-bonding-curve-sdk'));
let math = null;
for (const name of fs.readdirSync(dist)) {
  if (!name.endsWith('.cjs')) continue;
  const m = require(path.join(dist, name));
  if (typeof m.calculateBaseToQuoteFromAmountIn === 'function' && typeof m.calculateQuoteToBaseFromAmountIn === 'function') math = m;
}
if (!math) throw new Error('the curve functions of the SDK were not found');
function build(feeBps) {
  return sdk.buildCurveWithMarketCap({
    initialMarketCap: 30, migrationMarketCap: 420,
    activationType: sdk.ActivationType.Timestamp,
    token: { tokenType: sdk.TokenType.SPLToken, tokenBaseDecimal: 6, tokenQuoteDecimal: 9,
      tokenAuthorityOption: sdk.TokenAuthorityOption.Immutable, totalTokenSupply: 1000000000, leftover: 0 },
    fee: { baseFeeParams: { baseFeeMode: sdk.BaseFeeMode.FeeSchedulerLinear,
        feeSchedulerParam: { startingFeeBps: feeBps, endingFeeBps: feeBps, numberOfPeriod: 0, totalDuration: 0 } },
      dynamicFeeEnabled: false, collectFeeMode: sdk.CollectFeeMode.QuoteToken, creatorTradingFeePercentage: 30,
      poolCreationFee: 0, enableFirstSwapWithMinFee: false },
    migration: { migrationOption: sdk.MigrationOption.MET_DAMM_V2, migrationFeeOption: sdk.MigrationFeeOption.Customizable,
      migrationFee: { feePercentage: 0, creatorFeePercentage: 0 },
      migratedPoolFee: { collectFeeMode: sdk.MigratedCollectFeeMode.QuoteToken, dynamicFee: sdk.DammV2DynamicFeeMode.Disabled, poolFeeBps: feeBps } },
    liquidityDistribution: { partnerLiquidityPercentage: 0, partnerPermanentLockedLiquidityPercentage: 100,
      creatorLiquidityPercentage: 0, creatorPermanentLockedLiquidityPercentage: 0 },
    lockedVesting: { totalLockedVestingAmount: 0, numberOfVestingPeriod: 0, cliffUnlockAmount: 0, totalVestingDuration: 0, cliffDurationFromMigrationTime: 0 },
  });
}
const PAID = ['2', '1000', '20000000', '1000000000', '2500000000', '10000000000', '30000000000', '60000000000', '90000000000', '91316106459', '95000000000'];
const NET = ['1', '970', '970000000', '2425000000', '29100000000', '58200000000', '88576623264'];
const out = { sdk: JSON.parse(fs.readFileSync(path.join(dist, '..', 'package.json'), 'utf8')).version, configurations: {}, first_buys: {}, sells: [] };
let curve = null;
for (const bps of [200, 300, 400]) {
  const c = build(bps);
  const end = sdk.getMigrationThresholdPrice(c.migrationQuoteThreshold, c.sqrtStartPrice, c.curve);
  out.configurations[bps] = { sqrtStartPrice: c.sqrtStartPrice.toString(), migrationSqrtPrice: end.toString(), migrationQuoteThreshold: c.migrationQuoteThreshold.toString(),
    curve: c.curve.map(p => [p.sqrtPrice.toString(), p.liquidity.toString()]), supplyBefore: c.tokenSupply.preMigrationTokenSupply.toString(), supplyAfter: c.tokenSupply.postMigrationTokenSupply.toString(),
    feeNumerator: c.poolFees.baseFee.cliffFeeNumerator.toString(), creatorTradingFeePercentage: c.creatorTradingFeePercentage };
  curve = { curve: c.curve, start: c.sqrtStartPrice, end };
  out.first_buys[bps] = PAID.map(paid => {
    try {
      const r = sdk.getQuoteFromInputAmount({ config: c, swapBaseForQuote: false, amountIn: new BN(paid), swapMode: sdk.SwapMode.ExactIn, hasReferral: false });
      if (!r.amountLeft.isZero()) throw new Error('amount left');
      return [paid, r.tradingFee.add(r.protocolFee).add(r.referralFee).toString(), r.outputAmount.toString(), r.nextSqrtPrice.toString()];
    } catch (e) { return [paid, String(e.message || e)]; }
  });
}
// A buy of `net` lamports after the fee, from the start; then sales of parts of what it bought, from where it left the price.
for (const net of NET) {
  const b = math.calculateQuoteToBaseFromAmountIn({ curve: curve.curve, sqrtStartPrice: curve.start }, curve.start, new BN(net), curve.end);
  const row = [net, b.outputAmount.toString(), b.nextSqrtPrice.toString(), []];
  for (const part of [1, 2, 3, 1000]) {
    const units = b.outputAmount.divn(part);
    if (units.isZero()) continue;
    const s = math.calculateBaseToQuoteFromAmountIn({ curve: curve.curve, sqrtStartPrice: curve.start }, b.nextSqrtPrice, units);
    row[3].push([units.toString(), s.outputAmount.toString(), s.nextSqrtPrice.toString()]);
  }
  out.sells.push(row);
}
console.log(JSON.stringify(out, null, 1));
V47AF1_REFERENCE
cat > "$C/circuit/src/lib.rs" <<'V47AF1_RELATION'
//! V47A FIX1 launch-profile relation of the private pool. Test keys only; never deploy.
//!
//! The mechanics are those of the launchpad's own launch profile, as its repository states them (shared/src/tiers.ts,
//! shared/src/curve.ts) and as the records of its three mainnet tier configurations hold them:
//!   - a fixed supply of 1,000,000,000 tokens (six decimals), all of it in the pool, none for the creator;
//!   - a curve that starts at a valuation of 30 SOL and ends at a valuation of 420 SOL: the constant product of
//!     13 * base reserve + supply and 13 * quote reserve + 420 SOL (13 is 420 / 30 - 1);
//!   - a fee of 2%, 3% or 4% in the quote asset, fixed for the life of the token and the same on the curve and after
//!     graduation: on a buy it is taken from the amount paid, on a sell from the amount paid out, rounded up to the
//!     lamport;
//!   - of every fee, on the curve and after graduation, the creator is owed 30%, rounded down, and the platform the
//!     rest;
//!   - no buy may take the quote reserve past 88.576623265 SOL, and the buy that reaches it exactly graduates the
//!     market: from then on the price is the plain constant product of the two reserves. Nothing is burned, nothing
//!     is charged for graduation and nothing leaves the pool;
//!   - the liquidity is locked for good: there are no LP shares, and no operation takes anything out of a reserve
//!     except a trade at the pool's price;
//!   - the creator and the platform claim what they are owed whenever they like.
//! Reserves and both fee ledgers are private state. Every transition publishes them encrypted under the pool key
//! (CHECKPOINT.md of V46D2: the same key schedule, pad and commitments), and moves real notes of the shielded pool:
//! the two reserve notes, and the note the actor pays with or is paid.
//! This relation replaces the one of V47A, which proved the profile of another program (GHOST Markets V41). It
//! binds its own application id, so no state or proof of that relation satisfies this one.
//!
//! 36 public fields:
//!   config     = [pool (2 limbs), base mint (2), application id (2), fee in basis points, creator (2), platform (2)]
//!   prior, successor state hash
//!   owner      = the actor (2 limbs): who trades, who claims, who opens the market
//!   phase      = [before, after]: 0 curve, 1 pool
//!   request    = [operation, version, first slot, last slot]
//!   intent
//!   anchors    = [prior base note, prior quote note, new base note, new quote note, private transaction hash]
//!   key        = [commitment of the prior pool key, commitment of the next pool key]
//!   checkpoint = 7 ciphertext elements: reserves (base, quote), fees owed (platform, creator), state salt, the
//!                blindings of the two new reserve notes
//! Operations: 0 open, 1 buy, 2 sell, 3 claim of the platform, 4 claim of the creator.
//! The owner field is a public claim; a program must authenticate the signer and the actual asset movement.
use xark::{circuit, Field, Private, Public, require_eq};
use spr_circuit::poseidon;

/// The launch profile. Amounts are base units (six decimals) and lamports.
pub const SUPPLY:u64=1_000_000_000_000_000;
pub const START_VALUATION:u64=30_000_000_000;
pub const GRADUATION_VALUATION:u64=420_000_000_000;
/// GRADUATION_VALUATION / START_VALUATION - 1. On the curve the price is taken from the constant product of
/// STEEPNESS * base + SUPPLY and STEEPNESS * quote + GRADUATION_VALUATION. With an empty quote reserve that price
/// values the supply at START_VALUATION. With a quote reserve of GRADUATION_QUOTE it values the supply at
/// GRADUATION_VALUATION, and it is then also the plain price quote / base of the two reserves: the pool goes on from
/// there with what it holds.
pub const STEEPNESS:u64=13;
/// The quote reserve at which the curve is complete: the last whole lamport at which the valuation is not above
/// GRADUATION_VALUATION. It is the amount raised that the launchpad's mainnet tier records name.
pub const GRADUATION_QUOTE:u64=88_576_623_265;
/// The creator's share of a fee: CREATOR_SHARE[0] / CREATOR_SHARE[1], rounded down.
pub const CREATOR_SHARE:[u64;2]=[3,10];
/// One lamport that enters the quote reserve note when the market is created and never leaves it: the note exists
/// from the first state on, also while the quote reserve and both fee ledgers are zero.
pub const DUST:u64=1;
pub const CURVE:u64=0;
pub const POOL:u64=1;
pub const OPEN:u64=0;
pub const BUY:u64=1;
pub const SELL:u64=2;
pub const CLAIM_PLATFORM:u64=3;
pub const CLAIM_CREATOR:u64=4;
/// The application id this relation binds: not the id of the LP relation (80) and not that of V47A (81), so no
/// state, proof or reserve note of one satisfies another.
pub const APPLICATION:[u8;32]=[82;32];
// The profile's numbers belong together: checked when this file is compiled.
const _:()=assert!(GRADUATION_VALUATION==START_VALUATION*(STEEPNESS+1));
const _:()=assert!((STEEPNESS as u128*GRADUATION_QUOTE as u128+GRADUATION_VALUATION as u128).pow(2)<=(STEEPNESS as u128+1)*(GRADUATION_VALUATION as u128).pow(2));
const _:()=assert!((STEEPNESS as u128*(GRADUATION_QUOTE as u128+1)+GRADUATION_VALUATION as u128).pow(2)>(STEEPNESS as u128+1)*(GRADUATION_VALUATION as u128).pow(2));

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
/// x = [base reserve, quote reserve, fees owed to the platform, fees owed to the creator].
pub fn state_hash(c:[Field;11],x:[Field;4],phase:Field,version:Field,salt:Field,key:Field)->Field {
    poseidon(&[f(0x47484f53544c5053),config_hash(c),x[0],x[1],x[2],x[3],phase,version,salt,key]).unwrap()
}
pub fn intent_hash(prior:Field,next:Field,owner:[Field;2],phase:[Field;2],request:[Field;4],amount:Field,limit:Field,delta:[Field;4],salt:Field)->Field {
    let req=poseidon(&[f(0x47484f53544c5052),request[0],request[1],request[2],request[3],amount,limit]).unwrap();
    let movement=poseidon(&[f(0x47484f53544c504d),delta[0],delta[1],delta[2],delta[3]]).unwrap();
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
// amount: open = the supply; buy = quote paid; sell = base sold; claim = quote claimed.
// limit:  the least output a trade accepts; 0 for everything else.
// delta = [output to the trader, fee, gross quote output of a sell (the output, for a buy), creator's part of the fee].
// aux   = [remainder of the price division, slack of the fee rounding, remainder of the fee split].
// flags = [open, buy, sell, claim of the platform, claim of the creator, pool phase before, graduating].
#[circuit]
pub fn launch_transition(
    config:Public<[Field;11]>, prior:Public<Field>, successor:Public<Field>,
    owner:Public<[Field;2]>, phase:Public<[Field;2]>,
    request:Public<[Field;4]>, intent:Public<Field>, anchors:Public<[Field;5]>,
    key:Public<[Field;2]>, checkpoint:Public<[Field;7]>,
    old:Private<[Field;4]>, new:Private<[Field;4]>, amount:Private<Field>, limit:Private<Field>,
    delta:Private<[Field;4]>, aux:Private<[Field;3]>, flags:Private<[Field;7]>,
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
    r64(amount);r64(limit);
    // Every operation moves something: nothing is bought, sold or claimed in an amount of zero.
    r64(amount-one);
    // What the quote reserve note holds fits in 64 bits, before and after. There is no other cap.
    r64(old[1]+old[2]+old[3]+f(DUST));r64(new[1]+new[2]+new[3]+f(DUST));
    r64(request[1]+one);r64(request[3]-request[2]);
    // The window is at most 32 slots after its first.
    r64(f(32)-(request[3]-request[2]));
    let o=flags[0];let b=flags[1];let t=flags[2];let cp=flags[3];let cc=flags[4];let pp=flags[5];let grad=flags[6];
    for i in 0..7 { bit(flags[i]); }
    // Exactly one operation, and it is the one the request names.
    require_eq(o+b+t+cp+cc,one);
    require_eq(request[0],b+f(2)*t+f(3)*cp+f(4)*cc);
    let trade=b+t;let claim=cp+cc;let curve=trade*(one-pp);
    // Phases. A market opens on the curve. A trade is priced by the phase it starts in. The one way from the curve
    // to the pool is the buy that completes the curve; nothing leads back. A claim leaves the phase alone.
    require_eq(trade*(phase[0]-pp),z);
    require_eq((one-trade)*pp,z);
    require_eq(grad*(one-b*(one-pp)),z);
    require_eq(o*phase[0],z);
    require_eq(o*phase[1],z);
    require_eq(trade*(phase[1]-phase[0]-grad),z);
    require_eq(claim*(phase[1]-phase[0]),z);
    require_eq(claim*phase[0]*(phase[0]-one),z);
    // Opening: nothing before, the whole supply after, version 0.
    for i in 0..4 { require_eq(o*old[i],z); }
    require_eq(o*request[1],z);
    require_eq(o*(amount-f(SUPPLY)),z);
    require_eq(o*(new[0]-f(SUPPLY)),z);
    for i in 1..4 { require_eq(o*new[i],z); }
    // Only a trade has a limit, an output, a fee and their roundings.
    require_eq((one-trade)*limit,z);
    for i in 0..4 { require_eq((one-trade)*delta[i],z); }
    for i in 0..3 { require_eq((one-trade)*aux[i],z); }
    // ---- trades
    let out=delta[0];let fee=delta[1];let gross=delta[2];let creator_part=delta[3];
    // The two sides of the product the price is taken from: on the curve STEEPNESS * reserve + its constant, in the
    // pool the reserve itself.
    let steps=one+curve*f(STEEPNESS-1);
    let x=steps*old[0]+curve*f(SUPPLY);
    let y=steps*old[1]+curve*f(GRADUATION_VALUATION);
    // The fee, rounded up: of the quote paid in (buy) or of the gross quote paid out (sell).
    let fee_base=b*amount+t*gross;
    require_eq(trade*(fee*f(10000)-fee_base*bps-aux[1]),z);
    r64(trade*(f(9999)-aux[1]));
    // What is left of a payment after the fee buys something.
    let net=amount-fee;
    r64(b*(net-one));
    // The price, rounded down: buy = x * net / (y + steps * net); sell = y * amount / (x + steps * amount).
    let den=b*(y+steps*net)+t*(x+steps*amount);
    let numerator=b*x*net+t*y*amount;
    r64(den);
    r64(trade*(den-one-aux[0]));
    require_eq(trade*(numerator-den*gross-aux[0]),z);
    require_eq(b*(out-gross),z);
    require_eq(t*(out+fee-gross),z);
    // Something is paid out; the trader names a least amount; and no less than that is paid.
    r64(trade*(out-one));
    r64(trade*(limit-one));
    r64(trade*(out-limit));
    // The split of the fee, on the curve and in the pool alike: the creator's share, rounded down; the rest is the
    // platform's.
    require_eq(trade*(fee*f(CREATOR_SHARE[0])-f(CREATOR_SHARE[1])*creator_part-aux[2]),z);
    r64(trade*(f(CREATOR_SHARE[1]-1)-aux[2]));
    // No trade empties the base reserve, and no trade in the pool empties the quote reserve. (On the curve a sell may
    // take the last of the quote reserve: the curve's constant remains to price against.)
    r64(trade*(new[0]-one));
    r64(trade*pp*(new[1]-one));
    // On the curve the quote reserve never passes the graduation amount, and the buy that reaches it exactly
    // graduates the market.
    require_eq(grad*(f(GRADUATION_QUOTE)-new[1]),z);
    r64(curve*(one-grad)*(f(GRADUATION_QUOTE)-one-new[1]));
    // ---- claims: the whole of one ledger, by the one it is owed to.
    for i in 0..2 { require_eq(cp*(owner[i]-config[9+i]),z); }
    for i in 0..2 { require_eq(cc*(owner[i]-config[7+i]),z); }
    require_eq(claim*(amount-cp*old[2]-cc*old[3]),z);
    // ---- the state after. (Opening is fixed above.) A reserve changes by a trade and by nothing else: there is no
    // operation that adds or removes liquidity.
    let moved=one-o;
    require_eq(moved*(new[0]-old[0]+b*out-t*amount),z);
    require_eq(moved*(new[1]-old[1]-b*net+t*gross),z);
    require_eq(moved*(new[2]-old[2]-trade*(fee-creator_part)+cp*old[2]),z);
    require_eq(moved*(new[3]-old[3]-trade*creator_part+cc*old[3]),z);
    // The product the price is taken from never decreases.
    r128(trade*((steps*new[0]+curve*f(SUPPLY))*(steps*new[1]+curve*f(GRADUATION_VALUATION))-x*y));
    require_eq(prior,state_hash(config,old,phase[0],request[1],salt[0],key[0]));
    require_eq(successor,state_hash(config,new,phase[1],request[1]+one,salt[1],key[1]));
    require_eq(intent,intent_hash(prior,successor,owner,phase,request,amount,limit,delta,salt[2]));
    seal_checkpoint(new,salt[1],o,key,checkpoint,anchors[4],pool_key,&outputs);
    bind_movement(config,owner,old,new,amount,out,flags,anchors,&inputs,&outputs,private_blinding);
}

// Exact note shapes:
// OPEN      [pool base, pool quote]            -> [pool base, pool quote]
// BUY       [pool base, pool quote, actor SOL] -> [pool base, pool quote, actor base]
// SELL      [pool base, pool quote, actor base]-> [pool base, pool quote, actor SOL]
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
fn bind_movement(config:[Field;11],owner:[Field;2],old:[Field;4],new:[Field;4],amount:Field,out:Field,flags:[Field;7],anchors:[Field;5],inputs:&[Utxo;3],outputs:&[Utxo;3],blinding:Field) {
    let o=flags[0];let b=flags[1];let t=flags[2];let claim=flags[3]+flags[4];let trade=b+t;let one=f(1);let z=f(0);
    let app=Field::from(u128::from_le_bytes([82u8;16]));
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
    // Outputs: the two reserve notes, then what the trader or the claimant is paid.
    let oh=[note_hash(&outputs[0],pool,base,new[0]),
            note_hash(&outputs[1],pool,sol,new[1]+new[2]+new[3]+f(DUST)),
            note_hash(&outputs[2],owner,[b*base[0],b*base[1]],trade*out+claim*amount)];
    // The reserve owner is the pool address with the public nullifier key Poseidon(0) of the pinned SDK: its
    // spend authority is the proof-constrained program address, not a secret.
    let pool_nk=Field::from(0x2a09a9fd93c590c26b91effbb2499f07u128)*Field::from(0x80000000000000000000000000000000u128)*f(2)+Field::from(0xe8f7aa12e2b4940a3aed2411cb65e11cu128);
    for i in 0..2 { require_eq(inputs[i].owner.nullifier_pk(),pool_nk); }
    for i in 0..2 { require_eq(outputs[i].owner.nullifier_pk(),pool_nk); }
    // A trader is paid to the key it pays from.
    require_eq(trade*(outputs[2].owner.nullifier_pk()-inputs[2].owner.nullifier_pk()),z);
    for i in 0..2 { require_eq(anchors[i],ih[i]); }
    for i in 0..2 { require_eq(anchors[2+i],oh[i]); }
    let i2=chain2(ih);let o2=chain2(oh);require(i2!=z);require(o2!=z);
    let i3=poseidon(&[i2,ih[2]]).unwrap();let o3=poseidon(&[o2,oh[2]]).unwrap();
    require(trade*i3+(one-trade)!=z);require((one-o)*o3+o!=z);
    let ic=trade*i3+(one-trade)*i2;let oc=o*o2+(one-o)*o3;
    require_eq(anchors[4],poseidon(&[ic,oc,z,blinding]).unwrap());
}
V47AF1_RELATION
cat > "$C/host/tests/launch_profile.rs" <<'V47AF1_HOST_RUST'
//! V47A FIX1: the launchpad's launch profile as a relation of the private pool. Proof feasibility only: there is no
//! GHOST program for this relation in this gate, nothing signs for a pool address and nothing is settled. Synthetic
//! keys and assets; never deploy.
//!   relation_and_fixtures: three markets, one per fee tier. Every transition is priced here with the remainders the
//!                          relation needs, and then held against the rules as they are stated, without the
//!                          formulas: the output is the largest that does not lower the product the price is taken
//!                          from, the fee the least that is not below the rate, the creator's part the largest that
//!                          is not above its share. Then it becomes exact notes, an SDK transaction and a relation
//!                          witness. Eight transitions exactly at a limit are accepted; the witnesses one unit
//!                          further, and every other witness the relation must refuse, are refused at the line
//!                          named for each. Every checkpoint is reopened from its statement and the pool key alone.
#![allow(dead_code)]
use ghost_amm_note_binding::{LaunchTransitionInputs,state_hash,intent_hash,movement_anchors,key_commitment,next_pool_key,checkpoint_pad,
    SUPPLY,START_VALUATION,GRADUATION_VALUATION,STEEPNESS,GRADUATION_QUOTE,CREATOR_SHARE,DUST,APPLICATION,CURVE,POOL,OPEN,BUY,SELL,CLAIM_PLATFORM,CLAIM_CREATOR};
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

fn f(n:u64)->Field{Field::from(n)}
fn limbs(b:&[u8;32])->[Field;2]{[Field::from(u128::from_le_bytes(b[..16].try_into().unwrap())),Field::from(u128::from_le_bytes(b[16..].try_into().unwrap()))]}
fn le(x:Field)->[u8;32]{let mut b=to_bytes(&x);b.reverse();b}
fn hex(b:&[u8])->String{b.iter().map(|x|format!("{x:02x}")).collect()}
fn mint_of(base:&[u8;32])->Mint{Mint::new(Address::new_from_array(*base),2)}
/// Salts, seeds and the first pool key must be unguessable in use. Here they are derived from fixed labels so that
/// every run produces the same fixtures; 31 bytes of SHA-256 are below the field modulus.
fn prf(label:&str,n:u64)->Field{let mut h=Sha256::hashv(&[b"GHOST V47A FIX1 fixture",label.as_bytes(),&n.to_le_bytes()]).unwrap();h[0]=0;from_bytes(&h).unwrap()}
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
    x.intent=intent_hash(x.prior,x.successor,x.owner,x.phase,x.request,x.amount,x.limit,x.delta,x.salt[2]);let k=x.pool_key[1];let m=plain(x);encrypt(x,k,m)
}

/// One transition in plain numbers: what the relation takes as its private inputs.
#[derive(Clone,Debug)]
struct Row{op:u64,who:usize,bps:u64,old:[u64;4],new:[u64;4],phase:[u64;2],version:u64,window:[u64;2],amount:u64,limit:u64,delta:[u64;4],aux:[u64;3],flags:[u64;7],salt:[u64;3]}
fn wide(v:u64)->u128{u128::from(v)}
fn narrow(v:u128)->u64{u64::try_from(v).unwrap()}
fn ceil_fee(v:u64,bps:u64)->u64{narrow((wide(v)*wide(bps)+9999)/10000)}
fn follow(prev:&Row,op:u64,who:usize)->Row{
    Row{op,who,bps:prev.bps,old:prev.new,new:prev.new,phase:[prev.phase[1],prev.phase[1]],version:prev.version+1,window:[prev.window[0]+40,prev.window[1]+40],amount:0,limit:0,delta:[0;4],aux:[0;3],flags:[0;7],salt:[prev.salt[1],prev.salt[1]+1,prev.salt[2]+1]}
}
fn open(market:usize,bps:u64)->Row{
    let s=10_000*(market as u64+1);
    Row{op:OPEN,who:0,bps,old:[0;4],new:[SUPPLY,0,0,0],phase:[CURVE,CURVE],version:0,window:[140,172],amount:SUPPLY,limit:0,delta:[0;4],aux:[0;3],flags:[1,0,0,0,0,0,0],salt:[s+1,s+2,s+3]}
}
/// The two sides of the product a state's price is taken from, and the factor a reserve counts with: on the curve
/// STEEPNESS * reserve + its constant, in the pool the reserve itself.
fn sides(base:u64,quote:u64,phase:u64)->(u128,u128,u128){
    if phase==CURVE{(wide(STEEPNESS)*wide(base)+wide(SUPPLY),wide(STEEPNESS)*wide(quote)+wide(GRADUATION_VALUATION),wide(STEEPNESS))}else{(wide(base),wide(quote),1)}
}
/// A buy of `amount` lamports or a sell of `amount` base units, priced here: floor price, fee rounded up, the
/// creator's share rounded down. Nothing is refused here: the stated rules and the relation do that.
fn trade(prev:&Row,who:usize,buy:bool,amount:u64,limit:u64)->Row{
    let mut r=follow(prev,if buy{BUY}else{SELL},who);let old=r.old;let pp=u64::from(r.phase[0]==POOL);let bps=r.bps;let (x,y,steps)=sides(old[0],old[1],r.phase[0]);
    let (out,fee,gross,rem,slack,base,quote)=if buy{
        let fee=ceil_fee(amount,bps);let net=amount-fee;let den=y+steps*wide(net);let n=x*wide(net);
        let q=narrow(n/den);(q,fee,q,narrow(n%den),narrow(wide(fee)*10000-wide(amount)*wide(bps)),old[0]-q,old[1]+net)
    }else{
        let den=x+steps*wide(amount);let n=y*wide(amount);
        let q=narrow(n/den);let fee=ceil_fee(q,bps);(q-fee,fee,q,narrow(n%den),narrow(wide(fee)*10000-wide(q)*wide(bps)),old[0]+amount,old[1]-q)
    };
    let share=wide(fee)*wide(CREATOR_SHARE[0]);let part=narrow(share/wide(CREATOR_SHARE[1]));let grad=u64::from(buy&&pp==0&&quote==GRADUATION_QUOTE);
    r.new=[base,quote,old[2]+fee-part,old[3]+part];r.phase[1]=r.phase[0]+grad;r.amount=amount;r.limit=limit;r.delta=[out,fee,gross,part];r.aux=[rem,slack,narrow(share%wide(CREATOR_SHARE[1]))];
    r.flags=[0,u64::from(buy),u64::from(!buy),0,0,pp,grad];r
}
/// The quote a buyer pays for the net amount `need` to enter the reserve: the fee is taken from what is paid.
fn gross_for(need:u64,bps:u64)->u64{
    let guess=narrow((wide(need)*10000+wide(10000-bps)-1)/wide(10000-bps));
    (guess.saturating_sub(3)..=guess+3).find(|g|g-ceil_fee(*g,bps)==need).expect("a payment whose net amount is exactly what the curve has left")
}
fn claim(prev:&Row,who:usize,platform:bool)->Row{
    let mut r=follow(prev,if platform{CLAIM_PLATFORM}else{CLAIM_CREATOR},who);let k=if platform{2}else{3};
    r.amount=r.old[k];r.new[k]=0;r.flags=if platform{[0,0,0,1,0,0,0]}else{[0,0,0,0,1,0,0]};r
}

/// The launch profile as the project owner states it: 1 billion tokens (six decimals here), a starting valuation of
/// 30 SOL and a graduation valuation of 420 SOL, a fee of 2%, 3% or 4%, 30% of a fee to the creator and 70% to the
/// platform, all launch liquidity locked for good. `by_the_stated_rules` uses these numbers and none of the
/// relation's constants.
const STATED_SUPPLY:u64=1_000_000_000*1_000_000;
const STATED_START:u64=30*1_000_000_000;
const STATED_END:u64=420*1_000_000_000;
const STATED_FEES:[u64;3]=[200,300,400];
const STATED_CREATOR_PERCENT:u64=30;
/// The two sides of the product the stated curve takes its price from: with k = 420 / 30 - 1, k * base + supply and
/// k * quote + 420 SOL. With nothing raised that price values the supply at 30 SOL. After graduation: the reserves.
fn stated_sides(base:u64,quote:u64,phase:u64)->(u128,u128,u128){
    let k=wide(STATED_END/STATED_START-1);assert_eq!(wide(STATED_END)*wide(STATED_SUPPLY),wide(STATED_START)*(k*wide(STATED_SUPPLY)+wide(STATED_SUPPLY)));
    if phase==CURVE{(k*wide(base)+wide(STATED_SUPPLY),k*wide(quote)+wide(STATED_END),k)}else{(wide(base),wide(quote),1)}
}
/// Whether the stated curve, with `quote` lamports raised, values the supply above 420 SOL.
fn above_the_graduation_valuation(quote:u64)->bool{let (_,y,k)=stated_sides(0,quote,CURVE);y*y>(k+1)*wide(STATED_END)*wide(STATED_END)}
/// The rules of the launch profile as they are stated, without the formulas the relation and `trade` use. A
/// transition this gate proves must satisfy them.
///   price: the trader gets the most that does not lower the product the price is taken from; one unit more would.
///   fee:   the least amount that is not below the rate of the tier; one lamport less would be below it.
///   split: the creator gets the most that is not above 30% of the fee; one lamport more would be above it.
///   curve: it never values the supply above 420 SOL; the buy that takes it to the last lamport before that ends it.
///   lock:  a reserve changes by a trade and by nothing else.
fn by_the_stated_rules(r:&Row,name:&str){
    let (old,new)=(r.old,r.new);let signed=|v:u128|i128::try_from(v).unwrap();
    assert!(STATED_FEES.contains(&r.bps),"{name}: fee tier");
    match r.op{
        OPEN=>assert_eq!((old,new,r.phase,r.version,r.amount),([0;4],[STATED_SUPPLY,0,0,0],[CURVE,CURVE],0,STATED_SUPPLY),"{name}: a market opens with the whole supply and nothing else"),
        BUY|SELL=>{
            let buy=r.op==BUY;let [out,fee,gross,part]=r.delta;let curve=r.phase[0]==CURVE;assert!(r.phase[0]==CURVE||r.phase[0]==POOL);
            // The product of a state, in the phase the trade starts in. `less` lamports are taken off the quote side
            // to ask what one lamport more to the trader would do.
            let product=|base:u64,quote:u64,less:u64|{let (x,y,steps)=stated_sides(base,quote,r.phase[0]);signed(x).checked_mul(signed(y)-signed(steps)*i128::from(less)).unwrap()};
            let before=product(old[0],old[1],0);
            let taxed=if buy{r.amount}else{gross};assert!(taxed>=1&&fee>=1,"{name}: something is charged");
            assert!(wide(fee)*10000>=wide(taxed)*wide(r.bps)&&wide(fee-1)*10000<wide(taxed)*wide(r.bps),"{name}: the fee is the least amount not below the rate");
            assert!(wide(part)*100<=wide(fee)*wide(STATED_CREATOR_PERCENT)&&wide(part+1)*100>wide(fee)*wide(STATED_CREATOR_PERCENT),"{name}: the creator's part is the most not above its share");
            assert_eq!((new[2],new[3]),(old[2]+(fee-part),old[3]+part),"{name}: the fee is owed to the platform and the creator, and to nobody else");
            assert!(new[0]>=1&&(curve||new[1]>=1),"{name}: a reserve is not emptied");
            if buy{
                assert_eq!((gross,new[0]+out,new[1]),(out,old[0],old[1]+(r.amount-fee)),"{name}: what a buy moves");
                assert!(product(new[0],new[1],0)>=before&&product(new[0]-1,new[1],0)<before,"{name}: a buy pays the most base that does not lower the product");
            }else{
                assert_eq!((out+fee,new[0],new[1]+gross),(gross,old[0]+r.amount,old[1]),"{name}: what a sell moves");
                assert!(product(new[0],new[1],0)>=before&&product(new[0],new[1],1)<before,"{name}: a sell is priced at the most quote that does not lower the product");
            }
            assert!(out>=1&&out>=r.limit&&r.limit>=1,"{name}: the trader is paid, and no less than the least it named");
            if curve{assert!(!above_the_graduation_valuation(new[1]),"{name}: the curve does not go on past a valuation of 420 SOL");}
            assert_eq!(r.phase[1],if curve&&buy&&above_the_graduation_valuation(new[1]+1){POOL}else{r.phase[0]},"{name}: the phase after");
        }
        CLAIM_PLATFORM|CLAIM_CREATOR=>{
            let k=if r.op==CLAIM_PLATFORM{2}else{3};assert_eq!(r.who,if r.op==CLAIM_PLATFORM{1}else{0},"{name}: the claimant");
            let mut after=old;after[k]=0;assert!(r.amount>=1);assert_eq!((r.amount,new,r.phase[1]),(old[k],after,r.phase[0]),"{name}: a claim takes one whole ledger and nothing else");
        }
        _=>unreachable!()
    }
    assert_eq!((r.old[0]==r.new[0]&&r.old[1]==r.new[1]),r.op==CLAIM_PLATFORM||r.op==CLAIM_CREATOR,"{name}: the reserves move with a trade or an opening only");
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
fn statement(x:&LaunchTransitionInputs)->Vec<u8>{x.config.into_iter().chain([x.prior,x.successor]).chain(x.owner).chain(x.phase).chain(x.request).chain([x.intent]).chain(x.anchors).chain(x.key).chain(x.checkpoint).flat_map(le).collect()}
fn write_fixture(root:&Path,name:&str,x:&LaunchTransitionInputs){let p=statement(x);assert_eq!(p.len(),36*32);fs::write(root.join(format!("{name}.json")),x.to_json().unwrap()).unwrap();fs::write(root.join(format!("{name}.public.le")),p).unwrap();}
/// The relation itself, evaluated natively over these inputs: the same function `xark build` compiles. It panics on
/// the first unsatisfied constraint and names its line. The Groth16 prover remains the authority; this is an early,
/// readable check.
fn relation(x:&LaunchTransitionInputs){
    ghost_amm_note_binding::__launch_transition_entry(x.config,x.prior,x.successor,x.owner,x.phase,x.request,x.intent,x.anchors,x.key,x.checkpoint,x.old,x.new,x.amount,x.limit,x.delta,x.aux,x.flags,x.salt,x.pool_key,x.inputs.clone(),x.outputs.clone(),x.private_blinding);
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
    match row.op{OPEN=>{},BUY=>v.push((actor,mint,row.delta[0])),SELL=>v.push((actor,Mint::SOL,row.delta[0])),_=>v.push((actor,Mint::SOL,row.amount))}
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
    let output_notes:[CircuitNote;3]=std::array::from_fn(|i|if i<2{circuit_note(&opened[i],&pool.party.address)}else if i<n_out{circuit_note(&opened[i],&actor.address)}else{placeholder(&actor.address)});
    let anchors=movement_anchors(&input_notes,&output_notes,row.op,private_blinding);
    assert_eq!(to_bytes(&anchors[4]),hash,"relation anchor and SDK private transaction hash");
    let mut x=LaunchTransitionInputs{config:config_of(p,pool),prior:f(0),successor:f(0),owner:limbs(p.address(row.who).as_array()),phase:row.phase.map(f),request:[f(row.op),f(row.version),f(row.window[0]),f(row.window[1])],intent:f(0),anchors,key:[f(0);2],checkpoint:[f(0);7],
        old:row.old.map(f),new:row.new.map(f),amount:f(row.amount),limit:f(row.limit),delta:row.delta.map(f),aux:row.aux.map(f),flags:row.flags.map(f),salt:[prf("state-salt",row.salt[0]),prf("state-salt",row.salt[1]),prf("intent-salt",row.salt[2])],pool_key:[f(0);2],inputs:input_notes,outputs:output_notes,private_blinding};
    seal(&mut x,pool.index,row.version);rehash(&mut x);
    (x,opened)
}
struct Op{name:String,market:usize,row:Row,seed:u64,inputs:Vec<SppProofInputUtxo>,opened:Vec<SppProofInputUtxo>,app:LaunchTransitionInputs,next_index:u64}
struct Plan{ops:Vec<Op>,funded:Vec<SppProofInputUtxo>}
/// Everything that is fixed before any proof exists: per market, the notes its creation and its traders deposit,
/// and its transitions, chained. Leaves are numbered in the order a ledger would append them.
fn plan(p:&Parties)->Plan{
    let tree=spr_interface::pda::tree(0);let mut ops:Vec<Op>=Vec::new();let mut funded:Vec<SppProofInputUtxo>=Vec::new();let mut next=0u64;
    for (m,(label,bps,_)) in MARKETS.iter().enumerate(){
        let pool=pool_of(m);let mint=mint_of(&pool.base);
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
            // trader_b buys exactly what the curve has left: the market graduates with this buy.
            let gross=gross_for(GRADUATION_QUOTE-r4.new[1],*bps);let pay=deposit(&b,Mint::SOL,gross);
            let r5=trade(&r4,3,true,gross,1);assert_eq!((r5.new[1],r5.phase,r5.flags[6]),(GRADUATION_QUOTE,[CURVE,POOL],1));steps.push(("buy_to_graduation".into(),r5.clone(),Some(pay)));
            // The pool goes on with what it holds: trader_a buys for five SOL at the plain price of the two reserves.
            let pay=deposit(&a,Mint::SOL,5_000_000_000);
            let r6=trade(&r5,2,true,5_000_000_000,1);assert_eq!((r6.phase,r6.flags[5]),([POOL,POOL],1));steps.push(("pool_buy".into(),r6.clone(),Some(pay)));
            // trader_b sells what its first buy paid it.
            let r7=trade(&r6,3,false,r2.delta[0],1);steps.push(("pool_sell".into(),r7.clone(),None));
            let r8=claim(&r7,1,true);steps.push(("claim_platform".into(),r8.clone(),None));
            let r9=claim(&r8,0,false);assert!(r9.amount>0);steps.push(("claim_creator_again".into(),r9,None));
        }else{
            // One buy whose amount after the fee is 28 SOL -- it buys exactly half the supply -- and the sale of all of
            // it: the curve pays back the whole quote it took, and the reserve is empty again.
            let paid=gross_for(28_000_000_000,*bps);let pay=deposit(&a,Mint::SOL,paid);
            let r1=trade(&o,2,true,paid,1);assert_eq!((r1.new[1],r1.delta[0],r1.aux[0]),(28_000_000_000,SUPPLY/2,0));steps.push(("buy".into(),r1.clone(),Some(pay)));
            let r2=trade(&r1,2,false,r1.delta[0],1);assert_eq!((r2.new[0],r2.new[1],r2.delta[2],r2.aux[0]),(SUPPLY,0,28_000_000_000,0),"the whole quote reserve leaves with the last sell");steps.push(("sell_all".into(),r2,None));
        }
        let first=ops.len();
        for (k,(name,row,pay)) in steps.into_iter().enumerate(){
            let full=format!("{label}_{name}");by_the_stated_rules(&row,&full);
            let mut inputs=if k==0{vec![supply.clone(),dust.clone()]}else{let prev=&ops[ops.len()-1];vec![prev.opened[0].clone(),prev.opened[1].clone()]};
            match (row.op,pay){
                (BUY,Some(n))=>inputs.push(n),
                // What a seller sells is the note an earlier buy paid it: the third output of that buy.
                (SELL,None)=>{let bought=ops[first..].iter().find(|o|o.row.op==BUY&&o.row.who==row.who&&o.row.delta[0]==row.amount).expect("the buy that paid this note");inputs.push(bought.opened[2].clone());}
                (BUY,None)|(SELL,Some(_))=>unreachable!(),_=>{}
            }
            let seed=47_100+100*m as u64+k as u64;let (app,opened)=build(&row,&inputs,p,&pool,seed,next);
            if k>0{let prev=&ops[ops.len()-1];assert_eq!(prev.app.successor,app.prior,"{full}: chained state");assert_eq!(prev.app.anchors[2..4],app.anchors[..2],"{full}: chained reserve notes");assert_eq!(prev.app.key[1],app.key[0],"{full}: chained key");assert_eq!(prev.row.new,row.old,"{full}: chained numbers");}
            ops.push(Op{name:full,market:m,row,seed,inputs,opened:opened.clone(),app,next_index:next});next+=opened.len() as u64;
        }
        funded.push(supply);funded.push(dust);
    }
    let mut seen=HashSet::new();for n in ops.iter().flat_map(|o|o.inputs.iter().chain(o.opened.iter())){seen.insert(n.utxo_hash);}
    let spent:Vec<[u8;32]>=ops.iter().flat_map(|o|o.inputs.iter()).map(|n|n.nullifier).collect();assert_eq!(spent.iter().collect::<HashSet<_>>().len(),spent.len(),"a note is spent once");
    Plan{ops,funded}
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
    let (b,t,pp)=(x.flags[1],x.flags[2],x.flags[5]);let trade=b+t;let curve=trade*(f(1)-pp);let steps=f(1)+curve*f(STEEPNESS-1);
    let xs=steps*x.old[0]+curve*f(SUPPLY);let ys=steps*x.old[1]+curve*f(GRADUATION_VALUATION);
    let (fee,gross,part)=(x.delta[1],x.delta[2],x.delta[3]);let net=x.amount-fee;
    let den=b*(ys+steps*net)+t*(xs+steps*x.amount);let numerator=b*xs*net+t*ys*x.amount;
    x.aux=[trade*(numerator-den*gross),trade*(fee*f(10000)-(b*x.amount+t*gross)*x.config[6]),trade*(fee*f(CREATOR_SHARE[0])-f(CREATOR_SHARE[1])*part)];
}
/// How a bent trade is priced: by the rule of the phase it starts in, by the rule of the other phase, or by the curve
/// of the superseded V47A profile (a virtual quote of 3.5 SOL and nothing on the base side).
#[derive(Clone,Copy,PartialEq)]
enum Pricing{OfItsPhase,OfTheOtherPhase,Superseded}
/// A trade priced off the rules by a unit: the fee, the gross output or the creator's part is moved, and everything
/// that follows from it is computed from the moved value. Its price remainder is the one of the division it made.
fn bent_trade(prev:&Row,who:usize,buy:bool,amount:u64,fee_shift:i64,gross_shift:i64,part_shift:i64)->Row{bent(prev,who,buy,amount,fee_shift,gross_shift,part_shift,Pricing::OfItsPhase)}
fn bent(prev:&Row,who:usize,buy:bool,amount:u64,fee_shift:i64,gross_shift:i64,part_shift:i64,pricing:Pricing)->Row{
    let mut r=follow(prev,if buy{BUY}else{SELL},who);let old=r.old;let pp=u64::from(r.phase[0]==POOL);let bps=r.bps;
    let (x,y,steps)=match pricing{Pricing::OfItsPhase=>sides(old[0],old[1],r.phase[0]),Pricing::OfTheOtherPhase=>sides(old[0],old[1],POOL-r.phase[0]),Pricing::Superseded=>(wide(old[0]),wide(old[1])+3_500_000_000,1)};
    let (out,fee,gross,rem,base,quote)=if buy{
        let fee=ceil_fee(amount,bps).wrapping_add_signed(fee_shift);let net=amount.wrapping_sub(fee);let den=y+steps*wide(net);let n=x*wide(net);
        let q=narrow(n/den).wrapping_add_signed(gross_shift);(q,fee,q,(n%den) as u64,old[0].wrapping_sub(q),old[1].wrapping_add(net))
    }else{
        let den=x+steps*wide(amount);let n=y*wide(amount);let q=narrow(n/den).wrapping_add_signed(gross_shift);
        let fee=ceil_fee(q,bps).wrapping_add_signed(fee_shift);(q.wrapping_sub(fee),fee,q,(n%den) as u64,old[0].wrapping_add(amount),old[1].wrapping_sub(q))
    };
    let part=narrow(wide(fee)*wide(CREATOR_SHARE[0])/wide(CREATOR_SHARE[1])).wrapping_add_signed(part_shift);let grad=u64::from(buy&&pp==0&&quote==GRADUATION_QUOTE);
    r.new=[base,quote,old[2].wrapping_add(fee).wrapping_sub(part),old[3].wrapping_add(part)];r.phase[1]=r.phase[0]+grad;r.amount=amount;r.limit=1;r.delta=[out,fee,gross,part];r.aux[0]=rem;
    r.flags=[0,u64::from(buy),u64::from(!buy),0,0,pp,grad];r
}

/// The notes of a transition with the numbers of another row for the same request: every amount follows the row,
/// the remainders are the ones those numbers imply, and anchors, hashes and checkpoint are computed again. The row
/// may start from another state than the transition did: that state is then what the witness claims as its prior.
fn renumbered(o:&Op,r:&Row)->LaunchTransitionInputs{
    assert_eq!((r.op,r.version),(o.row.op,o.row.version));let mut x=o.app.clone();
    x.old=r.old.map(f);x.inputs[0].amount=r.old[0];x.inputs[1].amount=r.old[1].wrapping_add(r.old[2]).wrapping_add(r.old[3]).wrapping_add(DUST);x.new=r.new.map(f);x.amount=f(r.amount);x.limit=f(r.limit);x.delta=r.delta.map(f);x.flags=r.flags.map(f);x.phase=r.phase.map(f);
    x.outputs[0].amount=r.new[0];x.outputs[1].amount=r.new[1].wrapping_add(r.new[2]).wrapping_add(r.new[3]).wrapping_add(DUST);
    if r.op==BUY||r.op==SELL{x.inputs[2].amount=r.amount;x.outputs[2].amount=r.delta[0];}else{x.outputs[2].amount=r.amount;}
    matched(&mut x);x.anchors=movement_anchors(&x.inputs,&x.outputs,r.op,x.private_blinding);rehash(&mut x);x
}
/// The least number of base units whose sale from the state after `prev` is priced at `gross` lamports.
fn units_priced_at(prev:&Row,gross:u64)->u64{
    let (x,y,steps)=sides(prev.new[0],prev.new[1],prev.phase[1]);
    (1..10_000_000u64).find(|k|y*wide(*k)/(x+steps*wide(*k))==wide(gross)).expect("a small sale at that price")
}
/// What trader_b must pay before the last buy of the curve for the reserve to end `short` lamports under graduation.
fn payment_short_of_graduation(before:&Row,short:u64)->u64{gross_for(GRADUATION_QUOTE-before.new[1]-short,before.bps)}
/// The state after `prev` with other numbers: a state no market of this gate reaches. A witness built on it claims
/// it as its prior, and nothing else is assumed of it.
fn state_of(prev:&Row,phase:u64,x:[u64;4])->Row{let mut r=prev.clone();r.new=x;r.phase[1]=phase;r}

/// Transitions exactly at the edge of a rule: the relation must accept each, and `negatives` holds its neighbour
/// one unit further, which it must refuse. None is part of a market's chain, and three start from a state no
/// market of this gate reaches (the witness claims that state as its prior; nothing else about it is assumed).
fn limits(plan:&Plan)->Vec<(&'static str,Row,LaunchTransitionInputs)>{
    let ops=&plan.ops;let by=|name:&str|ops.iter().find(|o|o.name==name).unwrap_or_else(||panic!("{name}"));
    let open=by("t300_open");let buy=by("t300_buy_a");let buy_b=by("t300_buy_b");let sell=by("t300_sell_a");let claim_c=by("t300_claim_creator");let last=by("t300_buy_to_graduation");
    let pool_buy=by("t300_pool_buy");let pool_sell=by("t300_pool_sell");
    let mut v:Vec<(&'static str,Row,LaunchTransitionInputs)>=Vec::new();
    let mut edge=|name:&'static str,o:&Op,row:Row|{let x=renumbered(o,&row);v.push((name,row,x));};
    // The fee takes one of two lamports; the other buys something.
    {let row=trade(&open.row,2,true,2,1);assert_eq!((row.delta[1],row.new[1]),(1,1));assert!(row.delta[0]>=1);edge("buy_of_two_lamports",buy,row);}
    // Two lamports of proceeds, one of them the fee: the seller is paid exactly one.
    {let row=trade(&buy_b.row,2,false,units_priced_at(&buy_b.row,2),1);assert_eq!((row.delta[2],row.delta[1],row.delta[0]),(2,1,1));edge("sell_that_pays_one_lamport",sell,row);}
    // A fee of 13 lamports: three for the creator, and the largest remainder a split can leave.
    {let row=trade(&open.row,2,true,433,1);assert_eq!((row.delta[1],row.delta[3],row.aux[2],CREATOR_SHARE[1]-1),(13,3,9,9));edge("buy_whose_fee_split_leaves_the_largest_remainder",buy,row);}
    // One lamport short of graduation: the market stays on the curve.
    {let row=trade(&claim_c.row,3,true,payment_short_of_graduation(&claim_c.row,1),1);assert_eq!((row.new[1],row.phase[1],row.flags[6]),(GRADUATION_QUOTE-1,CURVE,0));edge("buy_to_one_lamport_before_graduation",last,row);}
    // A pool of three base units and one lamport: a buy takes two of the three.
    {let row=trade(&state_of(&last.row,POOL,[3,1,0,0]),2,true,3,1);assert_eq!((row.delta[0],row.new[0],row.new[1]),(2,1,3));edge("pool_buy_that_leaves_one_base_unit",pool_buy,row);}
    // A pool of 1,000 base units and three lamports: a sale takes two of the three.
    {let row=trade(&state_of(&pool_buy.row,POOL,[1_000,3,0,0]),3,false,2_000,1);assert_eq!((row.delta[2],row.delta[0],row.new[1]),(2,1,1));edge("pool_sell_that_leaves_one_lamport",pool_sell,row);}
    // No cap: from the graduated pool of the first market, a buy so large that the quote reserve note holds the
    // largest amount a note can carry. Nothing larger can be written down as a note.
    {let held=last.row.new[1]+last.row.new[2]+last.row.new[3]+DUST;let row=trade(&last.row,2,true,u64::MAX-held,1);assert_eq!(wide(row.new[1])+wide(row.new[2])+wide(row.new[3])+wide(DUST),wide(u64::MAX));edge("pool_buy_that_fills_the_quote_note",pool_buy,row);}
    // One lamport owed to the creator, and claimed.
    {let mut prev=sell.row.clone();prev.new[3]=1;let row=claim(&prev,0,false);assert_eq!((row.amount,row.new[3]),(1,0));edge("claim_of_one_lamport",claim_c,row);}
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
    // A row's numbers on the notes of a transition, with the price remainder of the division the row made (and not
    // the one its numbers imply under the relation's rule).
    let with_its_own_remainder=|o:&Op,row:&Row|{let mut x=renumbered(o,row);x.aux[0]=f(row.aux[0]);x};
    let open=by("t300_open");let buy=by("t300_buy_a");let buy_b=by("t300_buy_b");let sell=by("t300_sell_a");let last=by("t300_buy_to_graduation");
    let pool_buy=by("t300_pool_buy");let pool_sell=by("t300_pool_sell");let claim_p=by("t300_claim_platform");let claim_c=by("t300_claim_creator");
    let ring=from_bytes(&spr_transaction::utxo::program_id_proof_input_hash(&Some(Address::new_from_array([76;32]))).unwrap()).unwrap();
    // ---- the price
    const PRICE:&str="require_eq(trade*(numerator-den*gross-aux[0]),z);";const NEVER_NEGATIVE:&str="for i in 0..3 { r64(aux[i]); }";const REMAINDER:&str="r64(trade*(den-one-aux[0]));";
    cases.push(("buy_pays_out_one_unit_more",PRICE,renoted(buy,&|x|{x.delta[0]=x.delta[0]+f(1);x.delta[2]=x.delta[2]+f(1);x.new[0]=x.new[0]-f(1);x.outputs[2].amount=x.outputs[2].amount+1;x.outputs[0].amount=x.outputs[0].amount-1;})));
    // One unit less than the price, the remainder left as it was: the reserve keeps what the trader was owed.
    cases.push(("buy_pays_out_one_unit_less",PRICE,with_its_own_remainder(buy,&bent_trade(&open.row,2,true,buy.row.amount,0,-1,0))));
    cases.push(("sell_priced_one_lamport_less",PRICE,with_its_own_remainder(sell,&bent_trade(&buy_b.row,2,false,sell.row.amount,0,-1,0))));
    cases.push(("buy_pays_out_one_unit_more_with_the_remainder_to_match",NEVER_NEGATIVE,renumbered(buy,&bent_trade(&open.row,2,true,buy.row.amount,0,1,0))));
    cases.push(("buy_pays_out_one_unit_less_with_the_remainder_to_match",REMAINDER,renumbered(buy,&bent_trade(&open.row,2,true,buy.row.amount,0,-1,0))));
    cases.push(("buy_output_differs_from_the_priced_amount","require_eq(b*(out-gross),z);",renoted(buy_b,&|x|{x.delta[0]=x.delta[0]+f(1);x.new[0]=x.new[0]-f(1);x.outputs[2].amount=x.outputs[2].amount+1;x.outputs[0].amount=x.outputs[0].amount-1;})));
    cases.push(("buy_output_one_unit_less_than_the_priced_amount","require_eq(b*(out-gross),z);",renoted(buy_b,&|x|{x.delta[0]=x.delta[0]-f(1);x.new[0]=x.new[0]+f(1);x.outputs[2].amount=x.outputs[2].amount-1;x.outputs[0].amount=x.outputs[0].amount+1;})));
    cases.push(("sell_pays_out_one_lamport_more","require_eq(t*(out+fee-gross),z);",renoted(sell,&|x|{x.delta[0]=x.delta[0]+f(1);x.outputs[2].amount=x.outputs[2].amount+1;})));
    cases.push(("sell_pays_out_one_lamport_more_with_the_remainder_to_match",NEVER_NEGATIVE,renumbered(sell,&bent_trade(&buy_b.row,2,false,sell.row.amount,0,1,0))));
    cases.push(("sell_pays_out_one_lamport_less_with_the_remainder_to_match",REMAINDER,renumbered(sell,&bent_trade(&buy_b.row,2,false,sell.row.amount,0,-1,0))));
    // A trade priced by another rule, with the phase stated truthfully: on the curve as the pool prices (the two
    // reserves alone), in the pool as the curve prices, and on the curve as the superseded V47A profile priced.
    {let row=bent(&buy.row,3,true,buy_b.row.amount,0,0,0,Pricing::OfTheOtherPhase);assert!(row.delta[0]>buy_b.row.delta[0]&&row.flags[5]==0);cases.push(("curve_buy_priced_without_the_constants_of_the_curve",PRICE,with_its_own_remainder(buy_b,&row)));}
    {let row=bent(&last.row,2,true,pool_buy.row.amount,0,0,0,Pricing::OfTheOtherPhase);assert!(row.delta[0]!=pool_buy.row.delta[0]&&row.flags[5]==1);let mut x=renumbered(pool_buy,&row);x.aux[0]=f(0);cases.push(("pool_buy_priced_with_the_constants_of_the_curve",PRICE,x));}
    {let row=bent(&buy.row,3,true,buy_b.row.amount,0,0,0,Pricing::Superseded);assert!(row.delta[0]!=buy_b.row.delta[0]);cases.push(("curve_buy_priced_by_the_superseded_profile",PRICE,with_its_own_remainder(buy_b,&row)));}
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
    const SPLIT:&str="require_eq(trade*(fee*f(CREATOR_SHARE[0])-f(CREATOR_SHARE[1])*creator_part-aux[2]),z);";const CREDITED:&str="require_eq(moved*(new[3]-old[3]-trade*creator_part+cc*old[3]),z);";
    cases.push(("fee_not_owed_to_anyone",PLATFORM,edited(buy,&|x|{x.new[2]=x.old[2];x.new[3]=x.old[3];})));
    cases.push(("platform_fee_one_lamport_short",PLATFORM,renoted(buy,&|x|{x.new[2]=x.new[2]-f(1);x.outputs[1].amount=x.outputs[1].amount-1;})));
    cases.push(("fee_kept_in_the_reserve",QUOTE,edited(buy,&|x|{x.new[1]=x.new[1]+x.delta[1];x.new[2]=x.old[2];x.new[3]=x.old[3];})));
    cases.push(("creator_part_one_lamport_more",SPLIT,edited(buy,&|x|{x.delta[3]=x.delta[3]+f(1);x.new[3]=x.new[3]+f(1);x.new[2]=x.new[2]-f(1);})));
    cases.push(("creator_part_one_lamport_more_with_the_remainder_to_match",NEVER_NEGATIVE,renumbered(buy,&bent_trade(&open.row,2,true,buy.row.amount,0,0,1))));
    cases.push(("creator_part_one_lamport_less_with_the_remainder_to_match","r64(trade*(f(CREATOR_SHARE[1]-1)-aux[2]));",renumbered(buy,&bent_trade(&open.row,2,true,buy.row.amount,0,0,-1))));
    cases.push(("creator_part_withheld",SPLIT,edited(buy,&|x|{x.new[2]=x.new[2]+x.delta[3];x.new[3]=x.old[3];x.delta[3]=f(0);x.aux[2]=f(0);})));
    // The shares of the superseded V47A profile: a fifth on the curve, and nothing after graduation.
    {let fifth=buy.row.delta[1]/5;assert!(fifth!=buy.row.delta[3]);cases.push(("creator_paid_a_fifth",SPLIT,edited(buy,&|x|{x.delta[3]=f(fifth);x.new[3]=x.old[3]+f(fifth);x.new[2]=x.old[2]+x.delta[1]-f(fifth);})));}
    {assert!(pool_buy.row.delta[3]>0);cases.push(("creator_unpaid_after_graduation",SPLIT,edited(pool_buy,&|x|{x.new[2]=x.new[2]+x.delta[3];x.new[3]=x.old[3];x.delta[3]=f(0);x.aux[2]=f(0);})));}
    cases.push(("creator_part_not_credited",CREDITED,renoted(buy_b,&|x|{x.new[3]=x.old[3];x.outputs[1].amount=x.outputs[1].amount-buy_b.row.delta[3];})));
    cases.push(("creator_part_of_a_pool_trade_not_credited",CREDITED,renoted(pool_sell,&|x|{x.new[3]=x.old[3];x.outputs[1].amount=x.outputs[1].amount-pool_sell.row.delta[3];})));
    // ---- what a trade must amount to
    cases.push(("less_than_the_trader_asked_for","r64(trade*(out-limit));",edited(buy,&|x|{x.limit=x.delta[0]+f(1);})));
    cases.push(("trade_without_a_minimum","r64(trade*(limit-one));",edited(sell,&|x|{x.limit=f(0);})));
    // One lamport: the fee, rounded up, is all of it.
    cases.push(("buy_of_a_single_lamport","r64(b*(net-one));",renumbered(buy,&bent_trade(&open.row,2,true,1,0,0,0))));
    // The proceeds are one lamport, and the fee, rounded up, is that lamport.
    {let row=bent_trade(&buy_b.row,2,false,units_priced_at(&buy_b.row,1),0,0,0);assert_eq!((row.delta[2],row.delta[1],row.delta[0]),(1,1,0));
     cases.push(("sell_that_pays_nothing","r64(trade*(out-one));",renumbered(sell,&row)));}
    // A sale of more base than was ever bought would be paid more than the quote the curve holds.
    // The reserve after it would be negative.
    const NOT_NEGATIVE:&str="for i in 0..4 { r64(old[i]);r64(new[i]);r64(request[i]);r64(delta[i]); }";
    {let more=buy.row.delta[0]+buy_b.row.delta[0]+1_000_000_000_000;let row=bent_trade(&buy_b.row,2,false,more,0,0,0);assert!(row.delta[2]>row.old[1]);
     let mut x=renumbered(sell,&row);x.new[1]=x.old[1]-x.delta[2];rehash(&mut x);cases.push(("sell_for_more_than_the_quote_reserve",NOT_NEGATIVE,x));}
    // Three states no market reaches, to show what would stop a trade against them: a curve with so little base left
    // that two lamports would buy all of it; a pool without quote, where a buy would be owed the whole base; and a
    // pool without base, where a sale would be owed the whole quote reserve.
    const BASE_LEFT:&str="r64(trade*(new[0]-one));";
    {let row=bent_trade(&state_of(&open.row,CURVE,[2_380,0,0,0]),2,true,2,0,0,0);assert_eq!((row.delta[0],row.new[0],row.new[1]),(2_380,0,1));cases.push(("buy_of_the_whole_base_reserve_of_a_curve",BASE_LEFT,renumbered(buy,&row)));}
    {let mut prev=last.row.clone();prev.new[1]=0;let row=bent_trade(&prev,2,true,1_000_000_000,0,0,0);assert_eq!((row.delta[0],row.new[0]),(row.old[0],0));cases.push(("buy_from_a_pool_without_quote",BASE_LEFT,renumbered(pool_buy,&row)));}
    {let mut prev=pool_buy.row.clone();prev.new[0]=0;let row=bent_trade(&prev,3,false,pool_sell.row.amount,0,0,0);assert_eq!((row.delta[2],row.new[1]),(row.old[1],0));
     cases.push(("sell_into_a_pool_without_base","r64(trade*pp*(new[1]-one));",renumbered(pool_sell,&row)));}
    // ---- the curve and its end
    const NOT_PAST:&str="r64(curve*(one-grad)*(f(GRADUATION_QUOTE)-one-new[1]));";const GRADUATES_AT:&str="require_eq(grad*(f(GRADUATION_QUOTE)-new[1]),z);";
    {let prev=by("t300_claim_creator");let over=gross_for(GRADUATION_QUOTE-prev.row.new[1]+1,300);let row=trade(&prev.row,3,true,over,1);assert_eq!((row.new[1],row.flags[6],row.phase[1]),(GRADUATION_QUOTE+1,0,CURVE));
     let mut inputs=last.inputs.clone();inputs[2]=note(&p.party(3).address,&p.party(3).key,Mint::SOL,over,inputs[2].leaf_index,to_bytes(&f(4711)));
     cases.push(("buy_one_lamport_past_graduation",NOT_PAST,rebuilt(last,&row,&inputs)));
     let mut graduating=row.clone();graduating.flags[6]=1;graduating.phase[1]=POOL;cases.push(("buy_past_graduation_declared_graduating",GRADUATES_AT,rebuilt(last,&graduating,&inputs)));}
    cases.push(("reaches_graduation_but_stays_on_the_curve",NOT_PAST,edited(last,&|x|{x.flags[6]=f(0);x.phase[1]=f(CURVE);})));
    cases.push(("graduation_declared_before_the_curve_is_complete",GRADUATES_AT,edited(buy,&|x|{x.flags[6]=f(1);x.phase[1]=f(POOL);})));
    {let before=by("t300_claim_creator");let mut row=bent_trade(&before.row,3,true,payment_short_of_graduation(&before.row,1),0,0,0);assert_eq!(row.new[1],GRADUATION_QUOTE-1);row.flags[6]=1;row.phase[1]=POOL;
     cases.push(("graduation_declared_one_lamport_early",GRADUATES_AT,renumbered(last,&row)));}
    // ---- phases
    const PRICED_BY_PHASE:&str="require_eq(trade*(phase[0]-pp),z);";const ONLY_THE_COMPLETING_BUY:&str="require_eq(grad*(one-b*(one-pp)),z);";const PHASE_AFTER:&str="require_eq(trade*(phase[1]-phase[0]-grad),z);";
    // A sale on the curve priced as the pool prices, and said to be priced so: the phase of the state says otherwise.
    {let mut row=bent_trade(&state_of(&buy_b.row,POOL,buy_b.row.new),2,false,sell.row.amount,0,0,0);row.phase=[CURVE,CURVE];assert_eq!(row.flags[5],1);
     cases.push(("pool_price_claimed_on_the_curve",PRICED_BY_PHASE,renumbered(sell,&row)));}
    cases.push(("curve_price_claimed_in_the_pool",PRICED_BY_PHASE,edited(pool_buy,&|x|{x.flags[5]=f(0);})));
    cases.push(("claim_at_the_pool_price","require_eq((one-trade)*pp,z);",edited(claim_p,&|x|{x.flags[5]=f(1);})));
    cases.push(("graduation_declared_by_a_claim",ONLY_THE_COMPLETING_BUY,edited(claim_c,&|x|{x.flags[6]=f(1);})));
    cases.push(("graduation_declared_by_a_sell",ONLY_THE_COMPLETING_BUY,edited(sell,&|x|{x.flags[6]=f(1);x.phase[1]=f(POOL);})));
    cases.push(("graduation_declared_by_a_buy_in_the_pool",ONLY_THE_COMPLETING_BUY,edited(pool_buy,&|x|{x.flags[6]=f(1);x.phase[1]=f(2);})));
    // In the pool the quote reserve may pass the graduation amount again, upwards or downwards. A trade that lands on
    // it exactly and calls itself graduating would leave the market in a phase that does not exist, for good. Two
    // pools no market of this gate reaches, each one trade away from that amount; everything but the flag is true.
    {let mut row=trade(&state_of(&last.row,POOL,[last.row.new[0],GRADUATION_QUOTE-970_000_000,0,0]),2,true,1_000_000_000,1);assert_eq!((row.new[1],row.flags[5],row.flags[6]),(GRADUATION_QUOTE,1,0));row.flags[6]=1;row.phase[1]=2;
     cases.push(("pool_buy_up_to_the_graduation_amount_declared_graduating",ONLY_THE_COMPLETING_BUY,renumbered(pool_buy,&row)));}
    {let mut row=trade(&state_of(&pool_buy.row,POOL,[1_000_000_000_000,2*GRADUATION_QUOTE,0,0]),3,false,1_000_000_000_000,1);assert_eq!((row.new[1],row.delta[2],row.flags[6]),(GRADUATION_QUOTE,GRADUATION_QUOTE,0));row.flags[6]=1;row.phase[1]=2;
     cases.push(("pool_sell_down_to_the_graduation_amount_declared_graduating",ONLY_THE_COMPLETING_BUY,renumbered(pool_sell,&row)));}
    cases.push(("trade_changes_the_phase_without_graduating",PHASE_AFTER,edited(buy,&|x|{x.phase[1]=f(POOL);})));
    cases.push(("completing_buy_leaves_the_market_on_the_curve",PHASE_AFTER,edited(last,&|x|{x.phase[1]=f(CURVE);})));
    cases.push(("pool_trade_leads_back_to_the_curve",PHASE_AFTER,edited(pool_sell,&|x|{x.phase[1]=f(CURVE);})));
    cases.push(("claim_changes_the_phase","require_eq(claim*(phase[1]-phase[0]),z);",edited(claim_p,&|x|{x.phase[1]=f(CURVE);})));
    cases.push(("claim_in_a_phase_that_does_not_exist","require_eq(claim*phase[0]*(phase[0]-one),z);",edited(claim_p,&|x|{x.phase=[f(2),f(2)];})));
    // ---- what only a trade has
    const NO_ROUNDINGS:&str="for i in 0..3 { require_eq((one-trade)*aux[i],z); }";
    cases.push(("claim_with_a_limit","require_eq((one-trade)*limit,z);",edited(claim_c,&|x|{x.limit=f(1);})));
    cases.push(("claim_with_a_fee","for i in 0..4 { require_eq((one-trade)*delta[i],z); }",edited(claim_c,&|x|{x.delta[1]=f(1);})));
    cases.push(("claim_with_a_price_remainder",NO_ROUNDINGS,edited(claim_c,&|x|{x.aux[0]=f(1);})));
    cases.push(("open_with_a_fee_slack",NO_ROUNDINGS,edited(open,&|x|{x.aux[1]=f(1);})));
    cases.push(("claim_with_a_split_remainder",NO_ROUNDINGS,edited(claim_c,&|x|{x.aux[2]=f(1);})));
    // ---- the request
    const ONE_OPERATION:&str="require_eq(o+b+t+cp+cc,one);";const NAMED:&str="require_eq(request[0],b+f(2)*t+f(3)*cp+f(4)*cc);";const BITS:&str="for i in 0..7 { bit(flags[i]); }";
    cases.push(("two_operations_at_once",ONE_OPERATION,edited(buy,&|x|{x.flags[2]=f(1);})));
    // No operation at all: nothing is paid and no ledger moves, but the market is in the pool phase afterwards.
    {let mut x=claim_c.app.clone();x.flags=[f(0);7];x.request[0]=f(0);x.amount=f(1);x.new=x.old;x.phase[1]=f(POOL);x.outputs[1].amount=x.inputs[1].amount;x.outputs[2].amount=0;
     x.anchors=movement_anchors(&x.inputs,&x.outputs,claim_c.row.op,x.private_blinding);rehash(&mut x);cases.push(("no_operation_moves_the_phase",ONE_OPERATION,x));}
    cases.push(("operation_code_of_another_operation",NAMED,edited(buy,&|x|{x.request[0]=f(SELL);})));
    // A sixth operation -- say, one that would take liquidity out -- has no code.
    cases.push(("operation_that_does_not_exist",NAMED,edited(claim_c,&|x|{x.request[0]=f(5);})));
    cases.push(("flag_that_is_not_a_bit",BITS,edited(buy,&|x|{x.flags[5]=f(2);})));
    // The buy that completes the curve with its graduating flag at two: the phase after would be one that does not exist.
    cases.push(("phase_moved_by_a_flag_of_two",BITS,edited(last,&|x|{x.flags[6]=f(2);x.phase[1]=f(2);})));
    cases.push(("window_of_34_slots","r64(f(32)-(request[3]-request[2]));",edited(buy,&|x|{x.request[3]=x.request[2]+f(33);})));
    cases.push(("window_that_ends_before_it_starts","r64(request[1]+one);r64(request[3]-request[2]);",edited(buy,&|x|{x.request[3]=x.request[2]-f(1);})));
    // ---- sizes
    let two64=Field::from(1u128<<64);let two128=Field::from(1u128<<127)*f(2);
    cases.push(("actor_limb_of_129_bits","r128(owner[0]);r128(owner[1]);",edited(buy,&|x|{x.owner[0]=x.owner[0]+two128;})));
    cases.push(("pool_address_limb_of_129_bits","for i in 0..6 { r128(config[i]); }",edited(buy,&|x|{x.config[0]=x.config[0]+two128;})));
    cases.push(("platform_limb_of_129_bits","for i in 7..11 { r128(config[i]); }",edited(buy,&|x|{x.config[9]=x.config[9]+two128;})));
    cases.push(("amount_of_65_bits","r64(amount);r64(limit);",edited(buy,&|x|{x.amount=x.amount+two64;})));
    // One lamport more than the buy that fills the quote reserve note: the note would have to hold 2^64 lamports.
    {let held=last.row.new[1]+last.row.new[2]+last.row.new[3]+DUST;let row=trade(&last.row,2,true,u64::MAX-held+1,1);assert_eq!(wide(row.new[1])+wide(row.new[2])+wide(row.new[3])+wide(DUST),wide(u64::MAX)+1);
     cases.push(("buy_one_lamport_more_than_a_note_can_hold","r64(old[1]+old[2]+old[3]+f(DUST));r64(new[1]+new[2]+new[3]+f(DUST));",renumbered(pool_buy,&row)));}
    // The least sale from the state after the second buy whose divisor does not fit in 64 bits.
    {let (x,_,steps)=sides(buy_b.row.new[0],buy_b.row.new[1],CURVE);let least=narrow(((1u128<<64)-x+steps-1)/steps);assert!(x+steps*wide(least)>=1u128<<64&&x+steps*wide(least-1)<1u128<<64);
     cases.push(("sell_whose_divisor_does_not_fit_in_64_bits","r64(den);",renumbered(sell,&bent_trade(&buy_b.row,2,false,least,0,0,0))));}
    // ---- claims
    const WHOLE:&str="require_eq(claim*(amount-cp*old[2]-cc*old[3]),z);";const BASE:&str="require_eq(moved*(new[0]-old[0]+b*out-t*amount),z);";
    // Somebody else asks, and is paid: the claim's note and the unused input slot are that wallet's.
    let impostor=|o:&Op,who:usize|{let mut x=o.app.clone();let a=p.party(who);x.owner=limbs(p.address(who).as_array());x.inputs[2]=placeholder(&a.address);
        let n=&o.opened[2];x.outputs[2]=circuit_note(&note(&a.address,&a.key,n.utxo.asset,n.utxo.amount,n.leaf_index,n.utxo.blinding),&a.address);
        x.anchors=movement_anchors(&x.inputs,&x.outputs,o.row.op,x.private_blinding);rehash(&mut x);x};
    cases.push(("claim_of_the_creator_by_a_trader","for i in 0..2 { require_eq(cc*(owner[i]-config[7+i]),z); }",impostor(claim_c,2)));
    cases.push(("claim_of_the_platform_by_the_creator","for i in 0..2 { require_eq(cp*(owner[i]-config[9+i]),z); }",impostor(claim_p,0)));
    // (the claimant's note and the quote reserve note carry the changed amounts; anchors and hashes follow)
    cases.push(("claim_of_one_lamport_more",WHOLE,renoted(claim_c,&|x|{x.amount=x.amount+f(1);x.outputs[2].amount=x.outputs[2].amount+1;})));
    cases.push(("claim_leaves_one_lamport_owed",WHOLE,renoted(claim_c,&|x|{x.amount=x.amount-f(1);x.new[3]=f(1);x.outputs[2].amount=x.outputs[2].amount-1;x.outputs[1].amount=x.outputs[1].amount+1;})));
    cases.push(("claim_of_the_creator_takes_the_platform_ledger",WHOLE,{assert!(claim_c.row.old[2]!=claim_c.row.old[3]);edited(claim_c,&|x|{x.amount=x.old[2];x.new[2]=f(0);x.new[3]=x.old[3];})}));
    // The liquidity is locked: a claim that takes a lamport of the quote reserve with it, or a unit of the base reserve.
    cases.push(("claim_takes_a_lamport_of_the_locked_liquidity",QUOTE,renoted(claim_p,&|x|{x.new[1]=x.new[1]-f(1);x.outputs[1].amount=x.outputs[1].amount-1;})));
    cases.push(("claim_takes_a_unit_of_the_locked_liquidity",BASE,renoted(claim_p,&|x|{x.new[0]=x.new[0]-f(1);x.outputs[0].amount=x.outputs[0].amount-1;})));
    // A buy that leaves the base it paid out in no reserve and no note of the pool: one unit more leaves the reserve than the trader is paid.
    cases.push(("buy_takes_one_unit_more_out_of_the_reserve_than_it_pays",BASE,renoted(buy,&|x|{x.new[0]=x.new[0]-f(1);x.outputs[0].amount=x.outputs[0].amount-1;})));
    cases.push(("platform_claim_clears_the_creator_ledger",CREDITED,{assert!(claim_p.row.old[3]>0);edited(claim_p,&|x|{x.new[3]=f(0);})}));
    // Nothing is owed and nothing is paid: every note and number agrees with that.
    cases.push(("claim_of_nothing","r64(amount-one);",renoted(claim_c,&|x|{x.old[3]=f(0);x.amount=f(0);x.inputs[1].amount=x.inputs[1].amount-x.outputs[2].amount;x.outputs[2].amount=0;})));
    // ---- opening
    cases.push(("open_with_one_unit_less","require_eq(o*(new[0]-f(SUPPLY)),z);",renoted(open,&|x|{x.new[0]=x.new[0]-f(1);x.outputs[0].amount=x.outputs[0].amount-1;})));
    cases.push(("open_with_fees_owed","for i in 1..4 { require_eq(o*new[i],z); }",renoted(open,&|x|{x.new[2]=f(1);x.outputs[1].amount=x.outputs[1].amount+1;})));
    cases.push(("open_over_an_existing_state","for i in 0..4 { require_eq(o*old[i],z); }",renoted(open,&|x|{x.old[1]=f(1);x.inputs[1].amount=x.inputs[1].amount+1;})));
    cases.push(("open_with_another_amount","require_eq(o*(amount-f(SUPPLY)),z);",edited(open,&|x|{x.amount=x.amount-f(1);})));
    cases.push(("open_from_the_pool_phase","require_eq(o*phase[0],z);",edited(open,&|x|{x.phase[0]=f(POOL);})));
    cases.push(("open_in_the_pool_phase","require_eq(o*phase[1],z);",edited(open,&|x|{x.phase[1]=f(POOL);})));
    cases.push(("open_at_a_later_version","require_eq(o*request[1],z);",edited(open,&|x|{x.request[1]=f(1);})));
    cases.push(("open_with_a_prior_pool_key","require_eq(open*key[0],z);",edited(open,&|x|{x.pool_key[0]=f(5);x.key[0]=key_commitment(f(5));})));
    // ---- state hashes and intent
    cases.push(("prior_state_hash_of_another_state","require_eq(prior,state_hash(config,old,phase[0],request[1],salt[0],key[0]));",{let mut x=buy_b.app.clone();
        x.prior=state_hash(x.config,[x.old[0],x.old[1]+f(1),x.old[2],x.old[3]],x.phase[0],x.request[1],x.salt[0],x.key[0]);x.intent=intent_hash(x.prior,x.successor,x.owner,x.phase,x.request,x.amount,x.limit,x.delta,x.salt[2]);x}));
    cases.push(("successor_keeps_the_version","require_eq(successor,state_hash(config,new,phase[1],request[1]+one,salt[1],key[1]));",{let mut x=buy_b.app.clone();
        x.successor=state_hash(x.config,x.new,x.phase[1],x.request[1],x.salt[1],x.key[1]);x.intent=intent_hash(x.prior,x.successor,x.owner,x.phase,x.request,x.amount,x.limit,x.delta,x.salt[2]);x}));
    cases.push(("intent_of_another_limit","require_eq(intent,intent_hash(prior,successor,owner,phase,request,amount,limit,delta,salt[2]));",{let mut x=buy_b.app.clone();
        x.intent=intent_hash(x.prior,x.successor,x.owner,x.phase,x.request,x.amount,x.limit+f(1),x.delta,x.salt[2]);x}));
    // ---- notes
    const AMOUNT:&str="require_eq(Field::from(note.amount),amount);";const OWNER:&str="for i in 0..2 { require_eq(owner[i],who[i]); }";const RING:&str="require_eq(note.ring_program_id,f(0));";
    const APP:&str="for i in 4..6 { require_eq(config[i],app); }";
    let lp_app=limbs(&[80;32]);let v47a_app=limbs(&[81;32]);
    cases.push(("application_id_of_the_lp_relation",APP,edited(buy,&|x|{x.config[4]=lp_app[0];x.config[5]=lp_app[1];})));
    cases.push(("application_id_of_the_superseded_relation",APP,edited(buy,&|x|{x.config[4]=v47a_app[0];x.config[5]=v47a_app[1];})));
    // A market whose base asset is the quote asset: both reserve notes and the buyer's note are lamports.
    cases.push(("base_asset_is_the_quote_asset","require(config[2]+config[3]!=z);",renoted(buy,&|x|{x.config[2]=f(0);x.config[3]=f(0);x.inputs[0].asset=[0;32];x.outputs[0].asset=[0;32];x.outputs[2].asset=[0;32];})));
    cases.push(("private_hash_without_a_blinding","require(blinding!=z);",renoted(buy,&|x|{x.private_blinding=f(0);})));
    // A market opened in the name of the pool address itself (its two unused note slots are then the pool's too).
    cases.push(("actor_is_the_pool_address","require((pool[0]!=owner[0]) || (pool[1]!=owner[1]));",renoted(open,&|x|{x.owner=[x.config[0],x.config[1]];x.inputs[2]=placeholder(&pool.party.address);x.outputs[2]=placeholder(&pool.party.address);})));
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
    // A reserve note of the pool after graduation that holds less than the state says: liquidity gone without a trade.
    cases.push(("pool_reserve_note_smaller_than_the_state",AMOUNT,renoted(pool_sell,&|x|{x.outputs[0].amount=x.outputs[0].amount-1;})));
    {let other=p.party(3);let mut x=buy.app.clone();let n=&buy.opened[2];let moved=note(&other.address,&other.key,n.utxo.asset,n.utxo.amount,n.leaf_index,n.utxo.blinding);x.outputs[2]=circuit_note(&moved,&other.address);
     x.anchors=movement_anchors(&x.inputs,&x.outputs,BUY,x.private_blinding);rehash(&mut x);cases.push(("trader_paid_to_another_wallet",OWNER,x));}
    // A note with the right amount and the wrong owner or asset; `swapped` puts it in place and recomputes what follows.
    let swapped=|o:&Op,input:bool,slot:usize,owner:&Party,asset:Mint|{let mut x=o.app.clone();let n=if input{&o.inputs[slot]}else{&o.opened[slot]};
        let moved=circuit_note(&note(&owner.address,&owner.key,asset,n.utxo.amount,n.leaf_index,n.utxo.blinding),&owner.address);if input{x.inputs[slot]=moved}else{x.outputs[slot]=moved}
        x.anchors=movement_anchors(&x.inputs,&x.outputs,o.row.op,x.private_blinding);rehash(&mut x);x};
    const ASSET:&str="for i in 0..2 { require_eq(mint[i],asset[i]); }";
    cases.push(("trader_spends_a_note_of_another_wallet",OWNER,swapped(buy,true,2,&p.party(3),Mint::SOL)));
    cases.push(("new_base_reserve_owned_by_the_trader",OWNER,swapped(buy,false,0,&p.party(2),mint_of(&pool.base))));
    cases.push(("new_quote_reserve_owned_by_the_seller",OWNER,swapped(sell,false,1,&p.party(2),Mint::SOL)));
    cases.push(("pool_reserve_after_graduation_owned_by_the_platform",OWNER,swapped(pool_buy,false,1,&p.party(1),Mint::SOL)));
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
    // A reserve note under a key somebody holds: the one a transition spends, and the one it creates.
    {let badkey=NullifierKey::from_secret([1;31]);let forged=ShieldedAddress::for_pda(&pool.address,badkey.pubkey().unwrap(),pool.party.address.viewing_pubkey);let mut x=buy.app.clone();let n=&buy.inputs[0];
     let moved=note(&forged,&badkey,n.utxo.asset,n.utxo.amount,n.leaf_index,n.utxo.blinding);x.inputs[0]=circuit_note(&moved,&forged);
     x.anchors=movement_anchors(&x.inputs,&x.outputs,BUY,x.private_blinding);rehash(&mut x);cases.push(("reserve_input_under_a_key_somebody_holds","for i in 0..2 { require_eq(inputs[i].owner.nullifier_pk(),pool_nk); }",x));}
    {let badkey=NullifierKey::from_secret([1;31]);let forged=ShieldedAddress::for_pda(&pool.address,badkey.pubkey().unwrap(),pool.party.address.viewing_pubkey);let mut x=buy.app.clone();let n=&buy.opened[0];
     let moved=note(&forged,&badkey,n.utxo.asset,n.utxo.amount,n.leaf_index,n.utxo.blinding);x.outputs[0]=circuit_note(&moved,&forged);
     x.anchors=movement_anchors(&x.inputs,&x.outputs,BUY,x.private_blinding);rehash(&mut x);cases.push(("reserve_output_under_a_key_somebody_holds","for i in 0..2 { require_eq(outputs[i].owner.nullifier_pk(),pool_nk); }",x));}
    // The locked liquidity under a key somebody holds: the quote reserve note of the graduated pool.
    {let badkey=NullifierKey::from_secret([1;31]);let forged=ShieldedAddress::for_pda(&pool.address,badkey.pubkey().unwrap(),pool.party.address.viewing_pubkey);let mut x=last.app.clone();let n=&last.opened[1];
     let moved=note(&forged,&badkey,n.utxo.asset,n.utxo.amount,n.leaf_index,n.utxo.blinding);x.outputs[1]=circuit_note(&moved,&forged);
     x.anchors=movement_anchors(&x.inputs,&x.outputs,BUY,x.private_blinding);rehash(&mut x);cases.push(("graduated_quote_reserve_under_a_key_somebody_holds","for i in 0..2 { require_eq(outputs[i].owner.nullifier_pk(),pool_nk); }",x));}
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
    println!("V47A FIX1 phase relation_and_fixtures");
    let out=PathBuf::from(std::env::var("GHOST_V47A_FIX1_OUT").unwrap()).join("fixtures");fs::create_dir(&out).unwrap();
    // The relation's constants are the stated profile.
    assert_eq!((SUPPLY,START_VALUATION,GRADUATION_VALUATION,STEEPNESS,CREATOR_SHARE[0]*100),(STATED_SUPPLY,STATED_START,STATED_END,STATED_END/STATED_START-1,STATED_CREATOR_PERCENT*CREATOR_SHARE[1]),"the relation's constants are not the stated profile");
    assert!(!above_the_graduation_valuation(GRADUATION_QUOTE)&&above_the_graduation_valuation(GRADUATION_QUOTE+1),"the relation's graduation amount is not the last lamport before a valuation above 420 SOL");
    assert_eq!(MARKETS.map(|m|m.1),[STATED_FEES[1],STATED_FEES[0],STATED_FEES[2]]);
    let p=Parties::new();let plan=plan(&p);let ops=&plan.ops;
    // One buy that takes a fresh market to graduation, per fee tier.
    for (_,bps,_) in MARKETS{
        let o=open(0,bps);let gross=gross_for(GRADUATION_QUOTE,bps);let b=trade(&o,2,true,gross,1);by_the_stated_rules(&o,"one buy to graduation");by_the_stated_rules(&b,"one buy to graduation");
        assert_eq!((b.new[1],b.phase,b.delta[0]+b.new[0]),(GRADUATION_QUOTE,[CURVE,POOL],SUPPLY));
        // The price there, as the curve states it and as the pool will: both value the supply at 420 SOL to the lamport.
        let (x,y,_)=sides(b.new[0],b.new[1],CURVE);let by_curve=y*wide(SUPPLY)/x;let by_pool=wide(b.new[1])*wide(SUPPLY)/wide(b.new[0]);
        assert!(by_curve==wide(GRADUATION_VALUATION)-1&&by_pool==wide(GRADUATION_VALUATION)-1,"valuation at graduation: {by_curve} {by_pool}");
        println!("GHOST V47A FIX1 CURVE COMPLETED BY ONE BUY fee_bps={bps} paid={gross} fee={} raised={} sold={} left_in_the_pool={} valuation_before={} valuation_after={}",b.delta[1],b.new[1],b.delta[0],b.new[0],START_VALUATION,by_pool);
    }
    let mut manifest=String::new();let mut econ=String::new();
    for o in ops{
        assert!(!refused(&o.app),"the relation refused {}",o.name);write_fixture(&out,&o.name,&o.app);let r=&o.row;
        let (n_in,n_out)=shape_of(r.op);let shape=canonical_shape(n_in,n_out).unwrap();let join=|v:Vec<String>|v.join(",");
        manifest.push_str(&format!("{} market={} op={} actor={} version={} phase={}>{} inputs={} outputs={} shape={}x{} first_leaf={} private_tx_hash={} nullifiers={} utxo_hashes={}\n",o.name,MARKETS[o.market].0,r.op,ROLES[r.who],r.version,r.phase[0],r.phase[1],n_in,n_out,shape.n_inputs(),shape.n_outputs(),o.next_index,
            hex(&to_bytes(&o.app.anchors[4])),join(o.inputs.iter().map(|n|hex(&n.nullifier)).collect()),join(o.opened.iter().map(|n|hex(&n.utxo_hash)).collect())));
        let vals=r.old.into_iter().chain(r.new).chain(r.phase).chain([r.op,r.version,r.window[0],r.window[1],r.amount,r.limit]).chain(r.delta).chain(r.aux).chain(r.flags).chain([r.bps,r.who as u64]);
        econ.push_str(&o.name);for v in vals{econ.push_str(&format!(" {v}"));}econ.push('\n');
        println!("GHOST V47A FIX1 RELATION ACCEPTED {} version={} phase={} shape={}x{} by_the_stated_rules=true",o.name,r.version+1,r.phase[1],shape.n_inputs(),shape.n_outputs());
    }
    fs::write(out.join("operations.txt"),manifest).unwrap();fs::write(out.join("economics.txt"),econ).unwrap();
    // Exactly at the edge of a rule the relation accepts; one unit further (among the refused witnesses below) it does not.
    let edges=limits(&plan);let mut list=String::new();
    for (name,row,x) in &edges{
        by_the_stated_rules(row,name);let mut y=x.clone();matched(&mut y);assert_eq!(y.aux,x.aux,"{name}: remainders");assert_eq!(x.aux,row.aux.map(f),"{name}: remainders of the row");
        assert!(!refused(x),"the relation refused the transition at a limit {name}");write_fixture(&out,&format!("limit_{name}"),x);list.push_str(&format!("{name}\n"));
        println!("GHOST V47A FIX1 RELATION ACCEPTED AT A LIMIT {name}");
    }
    fs::write(out.join("limits.txt"),list).unwrap();
    let mut roles=Vec::new();for m in 0..3{let pool=pool_of(m);roles.extend_from_slice(pool.address.as_array());roles.extend_from_slice(&pool.base);}for i in 0..4{roles.extend_from_slice(p.address(i).as_array());}roles.extend_from_slice(&APPLICATION);
    fs::write(out.join("roles.bin"),roles).unwrap();
    let mut leaves=Vec::new();for n in &plan.funded{leaves.extend_from_slice(&n.utxo_hash);}fs::write(out.join("creation-leaves.bin"),leaves).unwrap();
    // What the first market's fees came to: all of it was claimed.
    let end=&ops.iter().filter(|o|o.market==0).last().unwrap().row;assert_eq!((end.new[2],end.new[3]),(0,0));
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
        write_fixture(&out,name,x);names.push_str(&format!("{name} {line}\n"));println!("GHOST V47A FIX1 RELATION REFUSED {name} at line {line}: {text}");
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
        println!("GHOST V47A FIX1 CHECKPOINT REOPENED {} version={} reserve_notes=2 next_spends_them={} wrong_keys_refused=4",o.name,version,next.is_some());
    }
    fs::write(out.join("pool-keys.txt"),keys).unwrap();
    println!("GHOST V47A FIX1 RELATION AND FIXTURES EXPORTED markets=3 operations={} limits={} refused={} stated_rules=HELD checkpoints_reopened={}",ops.len(),edges.len(),cases.len(),ops.len());
}
V47AF1_HOST_RUST
cat > "$C/check.py" <<'V47AF1_CHECK_PY'
"""V47A FIX1 separate reconciliation of the launch-profile fixtures. Shares no code with the Rust test or the relation.

It reads the launch profile out of the three mainnet tier records of the launchpad that the gate carries; computes
the three markets again from that profile and a list of requests, in plain integers; prices every trade on the
curve once more the way the launchpad's present rail prices it (Meteora's curve arithmetic, written out here and
held against numbers of Meteora's own SDK) and requires the two to agree within a stated margin; decodes every
public statement and every witness; recomputes with its own Poseidon the state hashes, the intents, every note
commitment, the private transaction hashes and the pool key schedule; decrypts every checkpoint and accepts it only
if it opens the proven state and both reserve notes; follows the base supply and the lamports through every
transition; applies its own rules to eight transitions exactly at a limit and to the unit beyond each; searches
what a transition publishes for the numbers it must hide; and holds the circuit tool's refusal of every refused
witness against the line of the relation that the native run named.
It verifies no proof: the circuit tool did, and its verdicts are read from the evidence.
"""
import hashlib, json, re, sys
from pathlib import Path

c = Path(sys.argv[1]); e = c / 'evidence'; fx = c / 'fixtures'
sha = lambda b: hashlib.sha256(b).digest()

# ----- the launch profile, read from the launchpad's own records of its three mainnet configurations -----
RECORDS = {200: 'mainnet-tier-200-9mfMTByQxFvbe3iTU3Gvq91MH9w6jL3cZnQewQXJsePr.json', 300: 'mainnet-tier-300-ZpDzCGdYiW9U3u5gjKLMQgSfDEBKgEJ4q3Xz4m2o2AC.json',
           400: 'mainnet-tier-400-Df1MFrFj9HB8sNPUyDJFL869t2QDuuTCP2ymimyCWTP8.json'}
records = {bps: json.loads((c / 'launchpad/ops/records' / name).read_text()) for bps, name in RECORDS.items()}
def lamports(text):
    whole, _, part = text.partition('.'); assert whole.isdigit() and (part == '' or part.isdigit()) and len(part) <= 9, text; return int(whole) * 10**9 + int(part.ljust(9, '0'))
for bps, r in records.items():
    plan = r['plan']; terms = plan['feeTerms']; shown = plan['summary']
    assert (r['network'], r['config'], plan['tierId'], plan['feeBps']) == ('mainnet', RECORDS[bps].split('-')[3].split('.')[0], f'tier-{bps}', bps), f'record {bps}: which configuration it is'
    # The fee: this rate, in the quote asset, with no schedule and nothing dynamic, on the curve and after graduation.
    assert (int(terms['curveFeeNumerator']), terms['collectFeeMode'], terms['migratedPoolFeeBps'], terms['migratedCollectFeeMode']) == (bps * 10**5, 0, bps, 0), f'record {bps}: the fee'
    assert (terms['curveFeeFirstFactor'], terms['curveFeeSecondFactor'], terms['curveFeeThirdFactor'], terms['curveDynamicFeeInitialized'], terms['migratedDynamicFee'], terms['migratedSchedulerConfigured']) == (0, '0', '0', False, 0, False), f'record {bps}: no fee schedule'
    assert plan['economics'] == records[300]['plan']['economics'] and shown == records[300]['plan']['summary'], f'record {bps}: the three tiers differ in the fee only'
economics = records[300]['plan']['economics']; shown = records[300]['plan']['summary']
assert economics == {'initialMarketCapSol': 30, 'migrationMarketCapSol': 420, 'creatorFeeSharePct': 30, 'migrationFeePct': 0, 'creatorMigrationFeeSharePct': 0}, 'records: the economics'
assert (shown['totalSupply'], shown['tokenDecimals'], shown['initialMarketCapSol'], shown['migrationMarketCapSol'], shown['migrationFeeSol'], shown['curvePoints']) == ('1000000000', 6, '30', '420', '0', 1), 'records: supply and curve'
assert (shown['creatorCurveFeeSharePct'], shown['platformCurveFeeSharePct'], shown['creatorLockedLpPct'], shown['platformLockedLpPct'], shown['lockedLpBpsAtDayOne']) == (30, 70, 0, 100, 10000), 'records: the split and the lock'
SUPPLY = int(shown['totalSupply']) * 10**shown['tokenDecimals']; START = economics['initialMarketCapSol'] * 10**9; END = economics['migrationMarketCapSol'] * 10**9
GRADUATION = lamports(shown['solRaisedAtGraduation']); CREATOR_PERCENT = economics['creatorFeeSharePct']; TIERS = tuple(sorted(records)); DUST = 1
STEEPNESS = END // START - 1
# The same profile as plain numbers: what the relation's constants must be.
assert (SUPPLY, START, END, STEEPNESS, GRADUATION, CREATOR_PERCENT, TIERS) == (10**15, 30 * 10**9, 420 * 10**9, 13, 88_576_623_265, 30, (200, 300, 400)), 'the launch profile'
CURVE, POOL = 0, 1
OPEN, BUY, SELL, CLAIM_PLATFORM, CLAIM_CREATOR = range(5)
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
    part = fee * CREATOR_PERCENT // 100; left = fee * CREATOR_PERCENT - 100 * part; assert left % 10 == 0   # the relation states the share as 3 / 10
    return dict(s, platform=s['platform'] + fee - part, creator=s['creator'] + part), part, left // 10
def buy(s, bps, pay, least):
    """A buy for `pay` lamports: the fee comes out of the payment, the price is rounded down."""
    need(s['phase'] in (CURVE, POOL) and bps in TIERS and least >= 1 and pay >= 1, 'request')
    x, y, k = sides(s); fee = fee_of(pay, bps); net = pay - fee; need(net >= 1, 'the fee is all of the payment'); need(y + k * net < 2**64, 'a divisor of more than 64 bits')
    out, rem = divmod(x * net, y + k * net); need(out >= 1 and out >= least, 'less than asked for'); need(out < s['base'], 'the whole base reserve')
    n, part, left = split(dict(s, base=s['base'] - out, quote=s['quote'] + net), fee)
    need(n['quote'] + n['platform'] + n['creator'] + DUST < 2**64, 'more than a note can hold')
    if s['phase'] == CURVE:
        need(n['quote'] <= GRADUATION, 'past the graduation amount')
        if n['quote'] == GRADUATION: n['phase'] = POOL
    return n, dict(out=out, fee=fee, gross=out, part=part, aux=[rem, fee * 10000 - pay * bps, left])
def sell(s, bps, units, least):
    """A sale of `units` base units: the price is rounded down, the fee comes out of what is paid."""
    need(s['phase'] in (CURVE, POOL) and bps in TIERS and least >= 1 and units >= 1, 'request')
    x, y, k = sides(s); need(x + k * units < 2**64, 'a divisor of more than 64 bits')
    gross, rem = divmod(y * units, x + k * units); need(gross >= 1, 'worth nothing'); need(gross <= s['quote'], 'more than the quote reserve')
    need(s['phase'] == CURVE or gross < s['quote'], 'the whole quote reserve of a pool')
    fee = fee_of(gross, bps); out = gross - fee; need(out >= 1 and out >= least, 'less than asked for')
    n, part, left = split(dict(s, base=s['base'] + units, quote=s['quote'] - gross), fee)
    return n, dict(out=out, fee=fee, gross=gross, part=part, aux=[rem, fee * 10000 - gross * bps, left])
def payment_for(net, bps):
    """The payment whose amount after the fee is exactly `net`."""
    guess = -(-net * 10000 // (10000 - bps)); found = [p for p in range(guess - 3, guess + 4) if p - fee_of(p, bps) == net]
    assert found, 'no payment nets exactly that'; return found[0]
def refuses(attempt, why=None):
    try: attempt()
    except Refused as said: return why is None or str(said) == why
    return False
FRESH = dict(base=SUPPLY, quote=0, platform=0, creator=0, phase=CURVE)

# ----- the same curve as the launchpad's present rail prices it -----
# Meteora's curve arithmetic for one segment, written out here: a square-root price in 64.64 fixed point, and a
# liquidity. The two prices are the ones the tier records hold; the liquidity and the reference numbers below were
# computed with Meteora's own SDK (reference/meteora-reference.cjs in this candidate, which the gate does not run).
SQRT_START, SQRT_END = int(shown['sqrtStartPrice']), int(shown['migrationSqrtPrice'])
# Computed with Meteora's own SDK (@meteora-ag/dynamic-bonding-curve-sdk 2.0.0) by reference/meteora-reference.cjs,
# from the parameters shared/src/curve.ts of the launchpad passes to it. Not computed by this gate.
METEORA_SDK = '2.0.0'
# The liquidity of the one curve segment of the three configurations. The tier records do not hold it.
METEORA_LIQUIDITY = 108809053800245835589290351282740
# What the same run gives for the three numbers the tier records do hold: start, end, amount raised.
METEORA_BUILT = (101036978723608847, 378045756631117546, 88576623265)
# A first buy, per fee tier: (lamports paid, fee, base units out, sqrt price after). None: the SDK refuses the
# payment as larger than the whole curve.
METEORA_FIRST_BUYS = {
    200: [
        (2, 1, 33333, 101036978726736182), (1000, 20, 32666665, 101036981788397188),
        (20000000, 400000, 652937214125, 101098274490447280), (1000000000, 20000000, 31704949665828, 104101767065530502),
        (2500000000, 50000000, 75910146734112, 108698949578412986), (10000000000, 200000000, 250639384909460, 131684862142825406),
        (30000000000, 600000000, 513089003133627, 192980628981258526), (60000000000, 1200000000, 695035458631937, 284924279238908205),
        (90000000000, 1800000000, 788203750956198, 376867929496557884), (91316106459, None),
        (95000000000, None),
    ],
    300: [
        (2, 1, 33333, 101036978726736182), (1000, 30, 32333332, 101036981757123838),
        (20000000, 600000, 646278587838, 101097649023438724), (1000000000, 30000000, 31390859941303, 104070493715102730),
        (2500000000, 75000000, 75189634690741, 108620766202343556), (10000000000, 300000000, 248672403049916, 131372128638547686),
        (30000000000, 900000000, 510334458632952, 192042428468425366), (60000000000, 1800000000, 692503822220182, 283047878213241885),
        (90000000000, 2700000000, 786031253634352, 374053327958058404), (91316106459, 2739483194, 789103275545444, 378045756631117546),
        (95000000000, None),
    ],
    400: [
        (2, 1, 33333, 101036978726736182), (1000, 40, 31999998, 101036981725850488),
        (20000000, 800000, 639619879159, 101097023556430169), (1000000000, 40000000, 31076581391101, 104039220364674958),
        (2500000000, 100000000, 74468084675680, 108542582826274126), (10000000000, 400000000, 246696033978886, 131059395134269966),
        (30000000000, 1200000000, 507552868000532, 191104227955592206), (60000000000, 2400000000, 689938396000107, 281171477187575565),
        (90000000000, 3600000000, 783825814090322, 371238726419558924), (91316106459, 3652644259, 786912533652167, 375189996032843299),
        (95000000000, None),
    ],
}
# A buy from the start, then sales from where it left the price: (lamports after the fee, base units out, sqrt
# price after, [(base units sold, lamports before the fee, sqrt price after), ...]).
METEORA_SELLS = [
    (1, 33333, 101036978726736182, [
        (33333, 0, 101036978723608879), (16666, 0, 101036978725172578),
        (11111, 0, 101036978725693748), (33, 0, 101036978726733086),
    ]),
    (970, 32333332, 101036981757123838, [
        (32333332, 969, 101036978723608863), (16166666, 485, 101036980240366328),
        (10777777, 323, 101036980745952191), (32333, 0, 101036981754090355),
    ]),
    (970000000, 31390859941303, 104070493715102730, [
        (31390859941303, 969999999, 101036978723608849), (15695429970651, 492173092, 102531303557361117),
        (10463619980434, 329741004, 103039283116124611), (31390859941, 999093, 104067369216244710),
    ]),
    (2425000000, 75189634690741, 108620766202343556, [
        (75189634690741, 2424999999, 101036978723608861), (37594817345370, 1256358824, 104691711223016042),
        (25063211563580, 847794757, 105969427946644619), (75189634690, 2606823, 108612613791306521),
    ]),
    (29100000000, 510334458632952, 192042428468425366, [
        (510334458632952, 29099999999, 101036978723608904), (255167229316476, 19067988167, 132410440877415911),
        (170111486210984, 14179655726, 147697894220624365), (510334458632, 55261011, 191869608771526590),
    ]),
    (58200000000, 692503822220182, 283047878213241885, [
        (692503822220182, 58199999999, 101036978723608908), (346251911110091, 42889966148, 148916584094831668),
        (230834607406727, 33957215076, 176852289548208304), (692503822220, 162749959, 282538904560135451),
    ]),
    (88576623264, 789103275543064, 378045756627990213, [
        (789103275543064, 88576623263, 101036978723608852), (394551637771532, 69896103721, 159457222105657188),
        (263034425181021, 57722597162, 197527855762652091), (789103275543, 330517210, 377012118572495812),
    ]),
]
assert (SQRT_START, SQRT_END, GRADUATION) == METEORA_BUILT, 'the SDK run built the configurations the tier records describe'
up = lambda a, b: -(-a // b)
def meteora_room(cur): return up(METEORA_LIQUIDITY * (SQRT_END - cur), 2**128)   # what the curve still takes, after the fee
def meteora_buy(cur, net):
    """Lamports in, after the fee; base units out and the price after. None: more than the curve takes."""
    room = meteora_room(cur)
    if net > room: return None
    after = SQRT_END if net == room else cur + (net << 128) // METEORA_LIQUIDITY
    return METEORA_LIQUIDITY * (after - cur) // (cur * after), after
def meteora_sell(cur, units):
    """Base units in; lamports out before the fee, and the price after."""
    after = up(METEORA_LIQUIDITY * cur, METEORA_LIQUIDITY + units * cur); return METEORA_LIQUIDITY * (cur - after) >> 128, after
def meteora_price_after_raising(quote): return SQRT_START + (quote << 128) // METEORA_LIQUIDITY
assert meteora_room(SQRT_START) == GRADUATION, 'the segment raises the graduation amount of the records'
# The arithmetic written here gives what the SDK gave, number for number.
for bps, quotes in METEORA_FIRST_BUYS.items():
    for paid, *given in quotes:
        mine = meteora_buy(SQRT_START, paid - fee_of(paid, bps))
        assert (given == [None] and mine is None) or (given[0] == fee_of(paid, bps) and mine == tuple(given[1:])), f'Meteora reference: a first buy of {paid} lamports at {bps} basis points'
for net, out, after, sales in METEORA_SELLS:
    assert meteora_buy(SQRT_START, net) == (out, after), f'Meteora reference: a buy of {net} lamports after the fee'
    for units, gross, then in sales: assert meteora_sell(after, units) == (gross, then), f'Meteora reference: a sale of {units} base units'
METEORA_CHECKED = sum(len(q) for q in METEORA_FIRST_BUYS.values()) + sum(1 + len(r[3]) for r in METEORA_SELLS); assert METEORA_CHECKED == 68
# The margin: this gate's curve is the exact one for 30 and 420 SOL; Meteora's configuration is built in fixed point
# and its starting price is six parts in a thousand million above 30 SOL. One unit, plus one part in a hundred million.
close = lambda mine, theirs: abs(mine - theirs) <= 1 + theirs // 10**8
compared = []   # (what, here, on Meteora's curve)
def on_the_present_rail(name, s, op, amount, d):
    """The same trade from the same amount raised, on Meteora's curve; the fee is the same by rule."""
    cur = meteora_price_after_raising(s['quote'])
    if op == BUY:
        net = amount - d['fee']; room = meteora_room(cur); assert net <= room + 1, f'{name}: more than Meteora\'s curve takes'
        theirs = meteora_buy(cur, min(net, room))[0]
    else: theirs = meteora_sell(cur, amount)[0]
    assert close(d['gross'], theirs), f'{name}: {d["gross"]} here, {theirs} on the curve of the present rail'
    compared.append((name, d['gross'], theirs))
# Meteora's start price is the price of the opening state to within that margin, its end price the price at graduation.
assert close(END * 2**128, SQRT_START ** 2 * (STEEPNESS + 1) * SUPPLY) and close(END * 2**128, SQRT_END ** 2 * SUPPLY), 'the two prices of the records against 30 and 420 SOL'

# ----- one buy that takes a fresh market exactly to graduation, per fee tier -----
COMPLETE = {}
for bps in TIERS:
    paid = payment_for(GRADUATION, bps); n, d = buy(FRESH, bps, paid, 1); assert (n['quote'], n['phase'], d['out'] + n['base']) == (GRADUATION, POOL, SUPPLY), f'one buy to graduation at {bps}'
    assert refuses(lambda: buy(FRESH, bps, payment_for(GRADUATION + 1, bps), 1), 'past the graduation amount'), 'one lamport more was accepted'
    stays = buy(FRESH, bps, payment_for(GRADUATION - 1, bps), 1)[0]; assert (stays['quote'], stays['phase']) == (GRADUATION - 1, CURVE), 'one lamport less graduates'
    # The price there, as the curve states it and as the pool will from then on: both value the supply at 420 SOL
    # less a fraction of a lamport, and they differ by less than one part in a million million.
    x, y, _ = sides(dict(n, phase=CURVE)); by_curve = y * SUPPLY // x; by_pool = n['quote'] * SUPPLY // n['base']
    assert by_curve == by_pool == END - 1 and abs(y * n['base'] - n['quote'] * x) * 10**12 < n['quote'] * x, 'the price is the same before and after graduation'
    on_the_present_rail(f'one buy to graduation at {bps}', FRESH, BUY, paid, d)
    COMPLETE[bps] = (paid, d['fee'], n['quote'], d['out'], n['base'], by_pool)
# The whole curve sells the same share of the supply here and on Meteora's curve.
assert close(COMPLETE[300][3], METEORA_LIQUIDITY * (SQRT_END - SQRT_START) // (SQRT_START * SQRT_END)), 'base sold along the whole curve'

# ----- the three markets of this gate, computed here from their requests -----
MARKETS = [('t300', 300, 67), ('t200', 200, 68), ('t400', 400, 69)]   # label, fee tier, the byte of its synthetic mint
ROLES = ['creator', 'platform', 'trader_a', 'trader_b']
class Market:
    def __init__(self, label, bps):
        self.label, self.bps = label, bps; self.s = dict(base=0, quote=0, platform=0, creator=0, phase=CURVE); self.rows = []
        self.held = {}        # name of the buy that paid a base note -> (holder, units), until it is sold
        self.paid_in = self.paid_out = self.claimed = self.fees = 0
    vec = staticmethod(lambda s: [s['base'], s['quote'], s['platform'], s['creator']])
    def row(self, name, op, who, new, amount, limit=0, delta=(0, 0, 0, 0), aux=(0, 0, 0)):
        k = len(self.rows); old = self.s; trade = op in (BUY, SELL); pp = int(trade and old['phase'] == POOL); graduating = int(new['phase'] == POOL and old['phase'] == CURVE)
        assert not graduating or (op == BUY and new['quote'] == GRADUATION), f'{self.label}_{name}: only the buy that completes the curve graduates'
        flags = [int(op == o) for o in range(5)] + [pp, graduating]
        self.rows.append(dict(name=f'{self.label}_{name}', op=op, who=ROLES.index(who), old=self.vec(old), new=self.vec(new), phase=[old['phase'], new['phase']], version=k,
                              window=[140 + 40 * k, 172 + 40 * k], amount=amount, limit=limit, delta=list(delta), aux=list(aux), flags=flags, bps=self.bps))
        self.s = new
        # nothing is created or lost: the base supply and the lamports, after every transition
        assert new['base'] + sum(u for _, u in self.held.values()) == SUPPLY, f'{self.label}_{name}: base supply'
        assert self.paid_in == new['quote'] + new['platform'] + new['creator'] + self.paid_out + self.claimed, f'{self.label}_{name}: lamports'
        assert self.fees == new['platform'] + new['creator'] + self.claimed, f'{self.label}_{name}: fees'
    def open(self):
        assert not self.rows; self.row('open', OPEN, 'creator', dict(FRESH), SUPPLY)
    def buy(self, name, who, pay, exact=False):
        least = buy(self.s, self.bps, pay, 1)[1]['out'] if exact else 1
        new, d = buy(self.s, self.bps, pay, least)
        if self.s['phase'] == CURVE: on_the_present_rail(f'{self.label}_{name}', self.s, BUY, pay, d)
        self.held[name] = (who, d['out']); self.paid_in += pay; self.fees += d['fee']
        self.row(name, BUY, who, new, pay, least, (d['out'], d['fee'], d['gross'], d['part']), d['aux']); return name
    def sell(self, name, who, bought):
        holder, units = self.held.pop(bought); assert holder == who, 'a wallet sells the note it was paid'
        new, d = sell(self.s, self.bps, units, 1)
        if self.s['phase'] == CURVE: on_the_present_rail(f'{self.label}_{name}', self.s, SELL, units, d)
        self.paid_out += d['out']; self.fees += d['fee']
        self.row(name, SELL, who, new, units, 1, (d['out'], d['fee'], d['gross'], d['part']), d['aux'])
    def claim(self, name, who):
        assert who in ('platform', 'creator'); amount = self.s[who]; assert amount >= 1, 'nothing to claim'
        self.claimed += amount; self.row(name, CLAIM_PLATFORM if who == 'platform' else CLAIM_CREATOR, who, dict(self.s, **{who: 0}), amount)
def t300(m):
    m.open()
    a = m.buy('buy_a', 'trader_a', 1_000_000_000, exact=True)     # asks for no less than exactly what one SOL buys
    b = m.buy('buy_b', 'trader_b', 2_500_000_000)
    m.sell('sell_a', 'trader_a', a)
    m.claim('claim_creator', 'creator')
    last = payment_for(GRADUATION - m.s['quote'], m.bps)
    assert refuses(lambda: buy(m.s, m.bps, payment_for(GRADUATION - m.s['quote'] + 1, m.bps), 1), 'past the graduation amount'), 'a buy past graduation was accepted'
    m.buy('buy_to_graduation', 'trader_b', last); assert m.s['phase'] == POOL and m.s['quote'] == GRADUATION   # the market graduates with this buy
    m.buy('pool_buy', 'trader_a', 5_000_000_000)                    # the pool goes on with what it holds
    m.sell('pool_sell', 'trader_b', b)
    m.claim('claim_platform', 'platform')
    m.claim('claim_creator_again', 'creator'); assert m.s['platform'] == m.s['creator'] == 0 and m.s['phase'] == POOL
def round_trip(m):
    m.open()
    a = m.buy('buy', 'trader_a', payment_for(28 * 10**9, m.bps)); assert (m.rows[-1]['delta'][0], m.rows[-1]['aux'][0], m.s['quote']) == (SUPPLY // 2, 0, 28 * 10**9), '28 SOL after the fee buy half the supply'
    m.sell('sell_all', 'trader_a', a); assert (m.s['base'], m.s['quote'], m.s['phase']) == (SUPPLY, 0, CURVE), 'the curve pays back the whole quote it took'
markets = [Market(label, bps) for label, bps, _ in MARKETS]; t300(markets[0]); round_trip(markets[1]); round_trip(markets[2])
expected = [r for m in markets for r in m.rows]; NAMES = [r['name'] for r in expected]; assert len(NAMES) == 16
assert [n for n, _, _ in compared] == [f'one buy to graduation at {bps}' for bps in TIERS] + ['t300_buy_a', 't300_buy_b', 't300_sell_a', 't300_buy_to_graduation', 't200_buy', 't200_sell_all', 't400_buy', 't400_sell_all'], 'every trade on a curve was priced on the present rail too'
# Of every fee, on the curve and after graduation, the creator is owed 30% and the platform the rest.
for r in expected:
    if r['op'] in (BUY, SELL):
        fee, part = r['delta'][1], r['delta'][3]; assert part == fee * 30 // 100 > 0 and r['new'][3] == r['old'][3] + part and r['new'][2] == r['old'][2] + fee - part, f'{r["name"]}: the split of the fee'
assert sum(r['flags'][5] for r in expected) == 2 and sum(r['flags'][6] for r in expected) == 1, 'two trades in the pool, one graduation'
# The liquidity is locked: after graduation the reserves move with a trade and with nothing else.
for before, after in zip(markets[0].rows, markets[0].rows[1:]):
    if after['op'] in (CLAIM_PLATFORM, CLAIM_CREATOR): assert after['new'][:2] == before['new'][:2], f'{after["name"]}: a claim moved a reserve'
def flat(r): return r['old'] + r['new'] + r['phase'] + [r['op'], r['version']] + r['window'] + [r['amount'], r['limit']] + r['delta'] + r['aux'] + r['flags'] + [r['bps'], r['who']]
rows = [l.split(' ') for l in (fx / 'economics.txt').read_text().splitlines()]
assert [l[0] for l in rows] == NAMES, 'economics.txt: the sixteen transitions in order'
for l, want in zip(rows, expected): assert [int(v) for v in l[1:]] == flat(want), f'{want["name"]}: the numbers of the Rust test against the ones computed here'

# ----- addresses, derived here -----
APP = bytes([82]) * 32; POOL_SEED = b'ghost-v47-launch-pool'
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
def intent_hash(prior, successor, owner, phase, request, amount, limit, delta, salt):
    return poseidon(0x47484f53544c5049, prior, successor, *owner, *phase, poseidon(0x47484f53544c5052, *request, amount, limit), poseidon(0x47484f53544c504d, *delta), salt)
def key_commitment(k): return poseidon(0x47484f53544c504b, k)
def next_pool_key(k): return poseidon(0x47484f53544c504e, k)
def pad(k, nonce, i): return poseidon(0x47484f53544c5045, k, nonce, i)
def decrypt(k, nonce, ciphertext): return [(x - pad(k, nonce, i)) % R for i, x in enumerate(ciphertext)]
def commitment(owner_key, nullifier_pk, asset, amount, blinding):
    """A default-ring token note of tree 0 without data, owned by a Solana key."""
    owner = poseidon(hash_bytes(b'\x53' + owner_key), nullifier_pk)
    return poseidon(3, 0, hash_bytes(asset), amount, 0, poseidon(0, 0), poseidon(owner, blinding))
SOL = bytes(32)

# ----- public statements: 36 little-endian fields each; witnesses: the circuit tool's input files -----
num = lambda b: int.from_bytes(b, 'little'); le = lambda v: v.to_bytes(32, 'little')
def limbs(key): return [key[:16] + bytes(16), key[16:] + bytes(16)]
def fields(name):
    raw = (fx / f'{name}.public.le').read_bytes(); assert len(raw) == 36 * 32, f'{name}: a statement is 36 fields'
    return [raw[i:i + 32] for i in range(0, len(raw), 32)]
PUBLIC = [('config', 11), ('prior', 0), ('successor', 0), ('owner', 2), ('phase', 2), ('request', 4), ('intent', 0), ('anchors', 5), ('key', 2), ('checkpoint', 7)]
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
ops = (fx / 'operations.txt').read_text().splitlines(); assert [o.split(' ')[0] for o in ops] == NAMES, 'operations.txt: the sixteen transitions in order'
lines = [dict(x.split('=') for x in o.split(' ')[1:]) for o in ops]
# The key file is a test secret of this candidate. Only the first key of each market is taken on trust.
keyfile = [l.split(' ') for l in (fx / 'pool-keys.txt').read_text().splitlines()]; keys = {}
assert [(m, int(v)) for m, v, _ in keyfile] == [(m.label, r['version'] + 1) for m in markets for r in m.rows], 'pool key file: one key per state'
for label, version, h in keyfile:
    k = int(h, 16); assert 0 < k < R and (int(version) == 1 or k == next_pool_key(keys[label, int(version) - 1])), f'{label}: pool key {version} is not the successor of the one before'
    keys[label, int(version)] = k
assert len(set(keys.values())) == 16, 'pool keys repeat'
creation = (fx / 'creation-leaves.bin').read_bytes(); assert len(creation) == 192, 'creation-leaves.bin: two notes per market'
SHAPE = {OPEN: (2, 2, '2x2'), BUY: (3, 3, '3x4'), SELL: (3, 3, '3x4'), CLAIM_PLATFORM: (2, 3, '2x4'), CLAIM_CREATOR: (2, 3, '2x4')}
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
        assert [num(v) for v in w[15:17]] == r['phase'] and [num(v) for v in w[17:21]] == [op, version] + r['window'], f'{name}: phase and request'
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
        assert num(w[21]) == intent_hash(num(w[11]), num(w[12]), [num(v) for v in w[13:15]], r['phase'], [op, version] + r['window'], r['amount'], r['limit'], r['delta'], salt[2]), f'{name}: intent'
        if previous is None: assert op == OPEN and r['old'] == [0, 0, 0, 0]
        else: assert w[11] == previous['w'][12] and w[22:24] == previous['w'][24:26] and w[27] == previous['w'][28] and salt[0] == previous['salt'], f'{name}: not chained to the state before'
        # --- notes: who owns them, what they hold, and that they are the anchored and the hashed ones
        ins = [note(n) for n in x['inputs']]; outs = [note(n) for n in x['outputs']]; quote_before = sum(r['old'][1:]) + DUST; quote_after = sum(r['new'][1:]) + DUST
        for n, (asset, amount) in zip(ins[:2] + outs[:2], [(mint, r['old'][0] + (SUPPLY if op == OPEN else 0)), (SOL, quote_before), (mint, r['new'][0]), (SOL, quote_after)]):
            assert (n['key'], n['nk'], n['asset'], n['amount']) == (pool_address, ZERO_NULLIFIER_PUBKEY, asset, amount), f'{name}: a reserve note'
        third_in = {BUY: (who, SOL, r['amount']), SELL: (who, mint, r['amount'])}.get(op, (who, SOL, 0))
        third_out = {OPEN: (who, SOL, 0), BUY: (who, mint, r['delta'][0]), SELL: (who, SOL, r['delta'][0])}.get(op, (who, SOL, r['amount']))
        assert (ins[2]['key'], ins[2]['asset'], ins[2]['amount']) == third_in and (outs[2]['key'], outs[2]['asset'], outs[2]['amount']) == third_out, f'{name}: the third note'
        if trade: assert outs[2]['nk'] == ins[2]['nk'] != ZERO_NULLIFIER_PUBKEY, f'{name}: a trader is paid to the key it pays from'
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
        data = (fx / f'{name}.instruction.bin').read_bytes(); assert len(data) == 1408 and data[256:] == b''.join(w) and any(data[:256]), f'{name}: instruction data'
        export = c / 'export' / name
        assert (export / 'instruction_data.bin').read_bytes() == data and (export / 'public_inputs.solana.bin').read_bytes() == b''.join(w) and (export / 'proof.solana.bin').read_bytes() == data[:256], f'{name}: exported proof'
        verifier = (export / 'src/lib.rs').read_text(); assert 'pub const NUM_PUBLIC_INPUTS: usize = 36;' in verifier and 'pub const SETUP: &str = "seeded";' in verifier, f'{name}: exported verifier'
        assert 'Proof verified' in (e / f'verify-{name}.txt').read_text(), f'{name}: the circuit tool did not verify the proof'
        assert (c / 'proofs' / name / 'public_inputs.bin').read_bytes() == (36).to_bytes(8, 'little') + b''.join(w) and len((c / 'proofs' / name / 'proof.bin').read_bytes()) == 128, f'{name}: what the circuit tool verified is not this statement'
        state.append(dict(name=name, w=w, salt=salt[1], leaf=leaf, shape=shape)); previous = state[-1]; leaf += n_out
        # --- what this transition must not publish, and everything it would publish
        if op != OPEN:   # the state a market opens with is the profile's and public
            hidden = [('reserve', v) for v in r['new'][:2]] + [('ledger', v) for v in r['new'][2:]] + [('output', r['delta'][0]), ('fee', r['delta'][1]), ('gross output', r['delta'][2]), ('creator part', r['delta'][3]), ('limit', r['limit']), ('amount', r['amount'])]
            secrets += [(f'{name}: {what}', v, 8) for what, v in hidden]
        secrets += [(f'{name}: state salt', salt[1], 32), (f'{name}: intent salt', salt[2], 32), (f'{name}: pool key', k_next, 32), (f'{name}: private blinding', int(x['private_blinding']), 32)]
        secrets += [(f'{name}: blinding of an output', n['blinding'], 32) for n in outs[:n_out]] + [(f'{name}: blinding of an input', n['blinding'], 32) for n in ins[:n_in]]
        published += [(f'{name} statement', b''.join(w)), (f'{name} application proof', data)]

# ----- eight transitions exactly at a limit: accepted by the relation, proven by the circuit tool, and computed here -----
# Each starts from the state its witness names (three of them from a state no market of this gate reaches). The rules
# as written here must give the state it ends in, the limit must be met exactly, and one unit further must be refused.
LIMITS = ['buy_of_two_lamports', 'sell_that_pays_one_lamport', 'buy_whose_fee_split_leaves_the_largest_remainder', 'buy_to_one_lamport_before_graduation', 'pool_buy_that_leaves_one_base_unit',
          'pool_sell_that_leaves_one_lamport', 'pool_buy_that_fills_the_quote_note', 'claim_of_one_lamport']
assert (fx / 'limits.txt').read_text().split() == LIMITS and not set(LIMITS) & set(NAMES), 'limits.txt: the eight transitions at a limit'
def at_limit(name):
    x = witness(f'limit_{name}'); raw = b''.join(fields(f'limit_{name}'))
    old, new, phase, delta, aux = ([int(v) for v in x[k]] for k in ('old', 'new', 'phase', 'delta', 'aux')); op = int(x['request'][0]); bps = int(x['config'][6]); amount = int(x['amount'])
    s = dict(base=old[0], quote=old[1], platform=old[2], creator=old[3], phase=phase[0]); none = dict(out=0, fee=0, gross=0, part=0, aux=[0, 0, 0])
    if op == BUY: n, d = buy(s, bps, amount, int(x['limit']))
    elif op == SELL: n, d = sell(s, bps, amount, int(x['limit']))
    else: who = 'platform' if op == CLAIM_PLATFORM else 'creator'; assert op in (CLAIM_PLATFORM, CLAIM_CREATOR) and amount == s[who] >= 1, f'limit {name}: claim'; n = dict(s, **{who: 0}); d = none
    assert [n['base'], n['quote'], n['platform'], n['creator']] == new and n['phase'] == phase[1] and [d['out'], d['fee'], d['gross'], d['part']] == delta and d['aux'] == aux, f'limit {name}: not what the rules here give'
    assert [int(v) for v in x['flags']] == [int(op == o) for o in range(5)] + [int(op in (BUY, SELL) and s['phase'] == POOL), int(n['phase'] == POOL and s['phase'] == CURVE)], f'limit {name}: flags'
    proof = c / 'proofs' / f'limit_{name}'
    assert (proof / 'public_inputs.bin').read_bytes() == (36).to_bytes(8, 'little') + raw and len((proof / 'proof.bin').read_bytes()) == 128 and 'Proof verified' in (e / f'verify-limit_{name}.txt').read_text(), f'limit {name}: its proof'
    assert not (c / 'export' / f'limit_{name}').exists() and not (fx / f'limit_{name}.instruction.bin').exists(), f'limit {name}: not a transition of a market'
    return s, n, d, bps, amount
graduated = dict(zip(('base', 'quote', 'platform', 'creator'), markets[0].rows[5]['new']), phase=POOL); assert markets[0].rows[5]['name'] == 't300_buy_to_graduation'
s, n, d, bps, amount = at_limit('buy_of_two_lamports')
assert (amount, d['fee'], n['quote'] - s['quote']) == (2, 1, 1) and d['out'] >= 1 and refuses(lambda: buy(s, bps, 1, 1), 'the fee is all of the payment'), 'limit: the least payment that buys something'
s, n, d, bps, amount = at_limit('sell_that_pays_one_lamport')
assert (d['gross'], d['fee'], d['out']) == (2, 1, 1) and refuses(lambda: sell(s, bps, amount - 1, 1), 'less than asked for'), 'limit: the least sale that pays something'
s, n, d, bps, amount = at_limit('buy_whose_fee_split_leaves_the_largest_remainder')
assert (d['fee'], d['part'], d['aux'][2]) == (13, 3, 9) and 3 * d['fee'] == 10 * d['part'] + 9 and n['platform'] - s['platform'] == 10, 'limit: the largest remainder of a split'
s, n, d, bps, amount = at_limit('buy_to_one_lamport_before_graduation')
assert (n['quote'], n['phase']) == (GRADUATION - 1, CURVE) and buy(s, bps, payment_for(GRADUATION - s['quote'], bps), 1)[0]['phase'] == POOL, 'limit: one lamport before graduation'
assert refuses(lambda: buy(s, bps, payment_for(GRADUATION - s['quote'] + 1, bps), 1), 'past the graduation amount')
s, n, d, bps, amount = at_limit('pool_buy_that_leaves_one_base_unit')
assert (s['base'], s['quote'], s['phase'], n['base'], n['quote']) == (3, 1, POOL, 1, 3) and refuses(lambda: buy(dict(s, quote=0), bps, amount, 1), 'the whole base reserve'), 'limit: a buy leaves one base unit'
s, n, d, bps, amount = at_limit('pool_sell_that_leaves_one_lamport')
assert (s['base'], s['quote'], s['phase'], n['quote']) == (1_000, 3, POOL, 1) and refuses(lambda: sell(dict(s, base=0), bps, amount, 1), 'the whole quote reserve of a pool'), 'limit: a sale leaves one lamport'
s, n, d, bps, amount = at_limit('pool_buy_that_fills_the_quote_note')
assert s == graduated and n['quote'] + n['platform'] + n['creator'] + DUST == 2**64 - 1 and refuses(lambda: buy(s, bps, amount + 1, 1), 'more than a note can hold'), 'limit: no cap but what a note can hold'
s, n, d, bps, amount = at_limit('claim_of_one_lamport'); assert (amount, s['creator'], n['creator']) == (1, 1, 0), 'limit: the least claim'

# ----- what is left at the end -----
# Two base notes are still held when the first market ends (the buy that completed the curve and the buy in the
# pool); the other two markets end with the whole supply back in the pool.
assert sorted(paid_notes) == sorted(f'{m.label}_{k}' for m in markets for k in m.held) == ['t300_buy_to_graduation', 't300_pool_buy'], 'base notes still held'
assert all(paid_notes[f'{m.label}_{k}']['amount'] == units for m in markets for k, (_, units) in m.held.items())
vks = {sha((c / f'export/{n}/verifying_key.solana.bin').read_bytes()) for n in NAMES}; assert len(vks) == 1, 'the exports do not carry one verifying key'
assert len(made) == sum(SHAPE[r['op']][1] for r in expected) == 45 and leaf == 12 + 45, 'leaves: twelve deposits and the outputs of sixteen transitions'

# ----- nothing a transition publishes contains a hidden value in the clear -----
# Public by design and therefore not searched for: who acts, the operation, its version and slot window, the phase
# before and after, and the fee tier. Each hidden number is searched as 8 bytes, each field element as 32 bytes, in
# both byte orders. (At the moment of graduation the quote reserve is known by rule; it is searched for all the same.)
searched = 0
for label, value, width in secrets:
    if width == 8 and value < 2**16: continue
    for pattern in {value.to_bytes(width, 'little'), value.to_bytes(width, 'big')}:
        for where, data in published: assert pattern not in data, f'{label} appears in the clear in the {where}'
    searched += 1
assert searched == 251, f'{searched} hidden values were searched for, not 251'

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
     'checkpoint_of_the_prior_state checkpoint_with_the_two_ledgers_swapped '
     'checkpoint_with_the_fees_folded_into_the_reserve checkpoint_blindings_swapped'),
    ('for i in 0..6 { r128(config[i]); }',
     'pool_address_limb_of_129_bits'),
    ('for i in 7..11 { r128(config[i]); }',
     'platform_limb_of_129_bits'),
    ('r128(owner[0]);r128(owner[1]);',
     'actor_limb_of_129_bits'),
    ('let bps=config[6];require_eq((bps-f(200))*(bps-f(300))*(bps-f(400)),z);',
     'fee_tier_of_250_basis_points'),
    ('for i in 0..4 { r64(old[i]);r64(new[i]);r64(request[i]);r64(delta[i]); }',
     'sell_for_more_than_the_quote_reserve'),
    ('for i in 0..3 { r64(aux[i]); }',
     'buy_pays_out_one_unit_more_with_the_remainder_to_match '
     'sell_pays_out_one_lamport_more_with_the_remainder_to_match buy_fee_one_lamport_short_with_the_slack_to_match '
     'sell_fee_one_lamport_short_with_the_slack_to_match creator_part_one_lamport_more_with_the_remainder_to_match'),
    ('r64(amount);r64(limit);',
     'amount_of_65_bits'),
    ('r64(amount-one);',
     'claim_of_nothing'),
    ('r64(old[1]+old[2]+old[3]+f(DUST));r64(new[1]+new[2]+new[3]+f(DUST));',
     'buy_one_lamport_more_than_a_note_can_hold'),
    ('r64(request[1]+one);r64(request[3]-request[2]);',
     'window_that_ends_before_it_starts'),
    ('r64(f(32)-(request[3]-request[2]));',
     'window_of_34_slots'),
    ('for i in 0..7 { bit(flags[i]); }',
     'flag_that_is_not_a_bit phase_moved_by_a_flag_of_two'),
    ('require_eq(o+b+t+cp+cc,one);',
     'two_operations_at_once no_operation_moves_the_phase'),
    ('require_eq(request[0],b+f(2)*t+f(3)*cp+f(4)*cc);',
     'operation_code_of_another_operation operation_that_does_not_exist'),
    ('require_eq(trade*(phase[0]-pp),z);',
     'pool_price_claimed_on_the_curve curve_price_claimed_in_the_pool'),
    ('require_eq((one-trade)*pp,z);',
     'claim_at_the_pool_price'),
    ('require_eq(grad*(one-b*(one-pp)),z);',
     'graduation_declared_by_a_claim graduation_declared_by_a_sell graduation_declared_by_a_buy_in_the_pool '
     'pool_buy_up_to_the_graduation_amount_declared_graduating '
     'pool_sell_down_to_the_graduation_amount_declared_graduating'),
    ('require_eq(o*phase[0],z);',
     'open_from_the_pool_phase'),
    ('require_eq(o*phase[1],z);',
     'open_in_the_pool_phase'),
    ('require_eq(trade*(phase[1]-phase[0]-grad),z);',
     'trade_changes_the_phase_without_graduating completing_buy_leaves_the_market_on_the_curve '
     'pool_trade_leads_back_to_the_curve'),
    ('require_eq(claim*(phase[1]-phase[0]),z);',
     'claim_changes_the_phase'),
    ('require_eq(claim*phase[0]*(phase[0]-one),z);',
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
    ('for i in 0..3 { require_eq((one-trade)*aux[i],z); }',
     'claim_with_a_price_remainder open_with_a_fee_slack claim_with_a_split_remainder'),
    ('require_eq(trade*(fee*f(10000)-fee_base*bps-aux[1]),z);',
     'buy_fee_one_lamport_short sell_fee_one_lamport_short'),
    ('r64(trade*(f(9999)-aux[1]));',
     'buy_fee_one_lamport_more_with_the_slack_to_match sell_fee_one_lamport_more_with_the_slack_to_match'),
    ('r64(b*(net-one));',
     'buy_of_a_single_lamport'),
    ('r64(den);',
     'sell_whose_divisor_does_not_fit_in_64_bits'),
    ('r64(trade*(den-one-aux[0]));',
     'buy_pays_out_one_unit_less_with_the_remainder_to_match '
     'sell_pays_out_one_lamport_less_with_the_remainder_to_match'),
    ('require_eq(trade*(numerator-den*gross-aux[0]),z);',
     'buy_pays_out_one_unit_more buy_pays_out_one_unit_less sell_priced_one_lamport_less '
     'curve_buy_priced_without_the_constants_of_the_curve pool_buy_priced_with_the_constants_of_the_curve '
     'curve_buy_priced_by_the_superseded_profile'),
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
    ('require_eq(trade*(fee*f(CREATOR_SHARE[0])-f(CREATOR_SHARE[1])*creator_part-aux[2]),z);',
     'creator_part_one_lamport_more creator_part_withheld creator_paid_a_fifth creator_unpaid_after_graduation'),
    ('r64(trade*(f(CREATOR_SHARE[1]-1)-aux[2]));',
     'creator_part_one_lamport_less_with_the_remainder_to_match'),
    ('r64(trade*(new[0]-one));',
     'buy_of_the_whole_base_reserve_of_a_curve buy_from_a_pool_without_quote'),
    ('r64(trade*pp*(new[1]-one));',
     'sell_into_a_pool_without_base'),
    ('require_eq(grad*(f(GRADUATION_QUOTE)-new[1]),z);',
     'buy_past_graduation_declared_graduating graduation_declared_before_the_curve_is_complete '
     'graduation_declared_one_lamport_early'),
    ('r64(curve*(one-grad)*(f(GRADUATION_QUOTE)-one-new[1]));',
     'buy_one_lamport_past_graduation reaches_graduation_but_stays_on_the_curve'),
    ('for i in 0..2 { require_eq(cp*(owner[i]-config[9+i]),z); }',
     'claim_of_the_platform_by_the_creator'),
    ('for i in 0..2 { require_eq(cc*(owner[i]-config[7+i]),z); }',
     'claim_of_the_creator_by_a_trader'),
    ('require_eq(claim*(amount-cp*old[2]-cc*old[3]),z);',
     'claim_of_one_lamport_more claim_leaves_one_lamport_owed claim_of_the_creator_takes_the_platform_ledger'),
    ('require_eq(moved*(new[0]-old[0]+b*out-t*amount),z);',
     'claim_takes_a_unit_of_the_locked_liquidity buy_takes_one_unit_more_out_of_the_reserve_than_it_pays'),
    ('require_eq(moved*(new[1]-old[1]-b*net+t*gross),z);',
     'fee_kept_in_the_reserve claim_takes_a_lamport_of_the_locked_liquidity'),
    ('require_eq(moved*(new[2]-old[2]-trade*(fee-creator_part)+cp*old[2]),z);',
     'fee_not_owed_to_anyone platform_fee_one_lamport_short'),
    ('require_eq(moved*(new[3]-old[3]-trade*creator_part+cc*old[3]),z);',
     'creator_part_not_credited creator_part_of_a_pool_trade_not_credited platform_claim_clears_the_creator_ledger'),
    ('require_eq(prior,state_hash(config,old,phase[0],request[1],salt[0],key[0]));',
     'prior_state_hash_of_another_state'),
    ('require_eq(successor,state_hash(config,new,phase[1],request[1]+one,salt[1],key[1]));',
     'successor_keeps_the_version'),
    ('require_eq(intent,intent_hash(prior,successor,owner,phase,request,amount,limit,delta,salt[2]));',
     'intent_of_another_limit'),
    ('for i in 0..2 { require_eq(owner[i],who[i]); }',
     'trader_paid_to_another_wallet trader_spends_a_note_of_another_wallet new_base_reserve_owned_by_the_trader '
     'new_quote_reserve_owned_by_the_seller pool_reserve_after_graduation_owned_by_the_platform '
     'claim_paid_to_another_wallet'),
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
     'quote_note_without_the_fees_owed quote_note_without_the_lamport_of_creation '
     'trader_paid_one_unit_more_than_stated buyer_pays_with_a_smaller_note reserve_input_smaller_than_the_state '
     'open_from_a_note_smaller_than_the_supply pool_reserve_note_smaller_than_the_state'),
    ('for i in 4..6 { require_eq(config[i],app); }',
     'application_id_of_the_lp_relation application_id_of_the_superseded_relation'),
    ('require(config[2]+config[3]!=z);',
     'base_asset_is_the_quote_asset'),
    ('require(blinding!=z);',
     'private_hash_without_a_blinding'),
    ('require((pool[0]!=owner[0]) || (pool[1]!=owner[1]));',
     'actor_is_the_pool_address'),
    ('for i in 0..2 { require_eq(inputs[i].owner.nullifier_pk(),pool_nk); }',
     'reserve_input_under_a_key_somebody_holds'),
    ('for i in 0..2 { require_eq(outputs[i].owner.nullifier_pk(),pool_nk); }',
     'reserve_output_under_a_key_somebody_holds graduated_quote_reserve_under_a_key_somebody_holds'),
    ('require_eq(trade*(outputs[2].owner.nullifier_pk()-inputs[2].owner.nullifier_pk()),z);',
     'trader_paid_to_a_key_it_does_not_pay_from'),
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
assert len(refused) == len(set(refused)) == len(want) == 151 and set(want) == set(refused) and not set(refused) & set(NAMES + LIMITS), 'refused witnesses: 151 different names, the ones expected here'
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
    assert (fx / f'{name}.json').is_file() and len((fx / f'{name}.public.le').read_bytes()) == 36 * 32, f'{name}: the refused witness itself'
assert (same_line, in_helper) == (96, 55), 'refusals inside the body of the relation and inside its two helpers'
# Every line of the relation that states a constraint is the first one some refused witness fails -- except these,
# which can never be the first.
NEVER_FIRST = {
    'r128(trade*((steps*new[0]+curve*f(SUPPLY))*(steps*new[1]+curve*f(GRADUATION_VALUATION))-x*y));': 'follows from the price being rounded down: the line states the property the price rule is there for, a second time',
    'require_eq(Field::from(note.owner.key().tag()),f(0x53));': 'the circuit tool refuses a witness file with any other kind of key before the relation runs',
    'let h=note.hash().unwrap();require(h!=f(0));h': 'would take a Poseidon preimage of zero',
    'let i2=chain2(ih);let o2=chain2(oh);require(i2!=z);require(o2!=z);': 'would take a Poseidon preimage of zero',
    'require(trade*i3+(one-trade)!=z);require((one-o)*o3+o!=z);': 'would take a Poseidon preimage of zero',
}
first = next(i for i, l in enumerate(source) if l.startswith('fn seal_checkpoint('))
stated = [i + 1 for i, l in enumerate(source) if i > first and re.search(r'\b(require_eq|require|r64|r128|bit)\(', l) and not re.match(r'\s*(//|fn |pub fn |#)', l)]
assert len(stated) == 85 and set(hit) <= set(stated) and [source[i - 1].strip() for i in stated if i not in hit] == list(NEVER_FIRST), 'which lines of the relation a refused witness fails first'
# The relation's constants are the profile read from the records above, and it has no operation besides the five.
constant = lambda name: re.search(r'^pub const ' + name + r':[^=]+=(.+);$', '\n'.join(source), re.M).group(1).replace('_', '')
assert [constant(n) for n in ('SUPPLY', 'START_VALUATION', 'GRADUATION_VALUATION', 'STEEPNESS', 'GRADUATION_QUOTE', 'CREATOR_SHARE', 'DUST')] == [str(SUPPLY), str(START), str(END), str(STEEPNESS), str(GRADUATION), '[3,10]', str(DUST)], 'the constants of the relation'
assert CREATOR_PERCENT * 10 == 3 * 100 and [constant(n) for n in ('CURVE', 'POOL', 'OPEN', 'BUY', 'SELL', 'CLAIM_PLATFORM', 'CLAIM_CREATOR')] == ['0', '1', '0', '1', '2', '3', '4'] and constant('APPLICATION') == '[82;32]', 'phases, operations and application id of the relation'
assert len(re.findall(r'^pub const \w+:', '\n'.join(source), re.M)) == 15, 'the relation declares another constant'

# ----- the Rust phase and the circuit tool's logs -----
relation = (e / 'relation.txt').read_text()
assert 'test result: ok. 1 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out' in relation, 'the relation phase did not pass'
assert re.findall(r'^GHOST V47A FIX1 CURVE COMPLETED BY ONE BUY fee_bps=(\d+) paid=(\d+) fee=(\d+) raised=(\d+) sold=(\d+) left_in_the_pool=(\d+) valuation_before=(\d+) valuation_after=(\d+)$', relation, re.M) == \
       [(str(bps), *(str(v) for v in COMPLETE[bps][:5]), str(START), str(COMPLETE[bps][5])) for _, bps, _ in MARKETS], 'phase: one buy to graduation per fee tier'
assert re.findall(r'^GHOST V47A FIX1 RELATION ACCEPTED (\w+) version=(\d+) phase=(\d) shape=(\dx\d) by_the_stated_rules=true$', relation, re.M) == \
       [(r['name'], str(r['version'] + 1), str(r['phase'][1]), SHAPE[r['op']][2]) for r in expected], 'phase: accepted transitions'
assert re.findall(r'^GHOST V47A FIX1 RELATION ACCEPTED AT A LIMIT (\w+)$', relation, re.M) == LIMITS, 'phase: transitions accepted at a limit'
assert re.findall(r'^GHOST V47A FIX1 RELATION REFUSED (\w+) at line (\d+): (.*)$', relation, re.M) == [(n, l, want[n]) for n, l in negatives], 'phase: refused witnesses and their lines'
last = {m.label: m.rows[-1]['name'] for m in markets}
assert re.findall(r'^GHOST V47A FIX1 CHECKPOINT REOPENED (\w+) version=(\d+) reserve_notes=2 next_spends_them=(\w+) wrong_keys_refused=4$', relation, re.M) == \
       [(r['name'], str(r['version'] + 1), 'false' if r['name'] in last.values() else 'true') for r in expected], 'phase: every checkpoint reopened, four wrong keys refused each'
assert 'GHOST V47A FIX1 RELATION AND FIXTURES EXPORTED markets=3 operations=16 limits=8 refused=151 stated_rules=HELD checkpoints_reopened=16\n' in relation, 'phase: final line'
setup = (e / 'setup.txt').read_text(); assert 'seeded setup' in setup and '--deterministic-rng 4711' in setup, 'the key of this gate is the seeded test key'
inspect = (e / 'inspect.txt').read_text(); size = re.search(r'^Constraints:\s+(\d+)$', inspect, re.M); digest = re.search(r'^Circuit digest:\s+([0-9a-f]{32})\b', inspect, re.M)
assert '(36 leaves)' in inspect.split('private inputs:')[0] and size and digest, 'the circuit tool\'s description of the relation: 36 public fields'

# ----- summary -----
sol = lambda v: f'{v // 10**9}.{v % 10**9:09d}'
def money(m):
    trades = [r for r in m.rows if r['op'] in (BUY, SELL)]; fees = sum(r['delta'][1] for r in trades); creator = sum(r['delta'][3] for r in trades)
    claims = {who: sum(r['amount'] for r in m.rows if r['op'] == op) for who, op in (('platform', CLAIM_PLATFORM), ('creator', CLAIM_CREATOR))}
    assert fees == sum(claims.values()) + m.s['platform'] + m.s['creator'] == m.fees, f'{m.label}: every fee is owed or was claimed'
    after = [r for r in trades if r['flags'][5]]
    return {'fee_basis_points': m.bps, 'transitions': len(m.rows), 'trades': len(trades), 'of_which_after_graduation': len(after), 'fees_charged': fees, 'of_which_owed_to_the_creator': creator, 'of_which_owed_to_the_platform': fees - creator,
            'fees_charged_after_graduation': sum(r['delta'][1] for r in after), 'of_which_owed_to_the_creator_after_graduation': sum(r['delta'][3] for r in after),
            'claimed': claims, 'still_owed_at_the_end': {'platform': m.s['platform'], 'creator': m.s['creator']}, 'paid_in_by_buyers': m.paid_in, 'paid_out_to_sellers': m.paid_out,
            'base_reserve_at_the_end': m.s['base'], 'quote_reserve_at_the_end': m.s['quote'], 'phase_at_the_end': m.s['phase'], 'base_still_held_by_traders': sum(u for _, u in m.held.values())}
worst = max(compared, key=lambda v: abs(v[1] - v[2]) * 10**12 // v[2])
(e / 'gate-status.json').write_text(json.dumps({
    'release': 'BLOCKED', 'suite_revision': 'V47A FIX1', 'supersedes': 'V47A, which proved the profile of the GHOST Markets V41 native program and not the launchpad\'s',
    'scope': 'the launch profile of the launchpad (its mainnet tier records) as a relation of the private pool: three markets, one per fee tier, every transition held against the stated rules and proven with a seeded test key; synthetic keys and assets; no GHOST program, no shielded pool proof, no ledger',
    'launch_profile_relation': 'PASSED_LOCAL_SEEDED_KEY',
    'profile': {'read_from': sorted(RECORDS.values()), 'supply_tokens': int(shown['totalSupply']), 'decimals': shown['tokenDecimals'], 'supply_base_units': SUPPLY, 'starting_valuation_lamports': START, 'graduation_valuation_lamports': END,
                'raised_at_graduation_lamports': GRADUATION, 'fee_tiers_basis_points': list(TIERS), 'fee_taken_in': 'the quote asset: from the payment of a buy, from the proceeds of a sell; rounded up', 'fee_after_graduation': 'the same tier',
                'creator_share_of_every_fee_percent': CREATOR_PERCENT, 'platform_share_of_every_fee_percent': 100 - CREATOR_PERCENT, 'split_after_graduation': 'the same, by the relation',
                'locked_liquidity_percent': shown['platformLockedLpPct'] * shown['lockedLpBpsAtDayOne'] // 10000, 'operations_that_add_or_remove_liquidity': 0, 'burned_at_graduation': 0, 'charged_at_graduation': 0,
                'cap_on_the_quote_reserve': 'none; a note holds at most 2^64 - 1 lamports', 'lamport_kept_in_the_quote_reserve_note': DUST},
    'not_taken_over_from_the_present_rail': {'meteora_share_of_each_curve_fee_percent': 20, 'meteora_fee_on_the_liquidity_at_graduation_basis_points': shown['meteoraGraduationFeeBps'],
                                             'after_graduation': 'there the platform collects the pool fees and pays creators their share in payout runs; here the creator claims it'},
    'one_buy_to_graduation': {str(bps): {'paid': v[0], 'fee': v[1], 'raised': v[2], 'base_sold': v[3], 'base_left_in_the_pool': v[4], 'valuation_after_lamports': v[5]} for bps, v in COMPLETE.items()},
    'against_the_curve_of_the_present_rail': {'arithmetic': 'Meteora\'s, written out in the checker', 'held_against_numbers_of_meteora_sdk': METEORA_SDK, 'sdk_numbers_reproduced': METEORA_CHECKED,
                                             'margin': 'one unit plus one part in 100,000,000', 'trades_compared': len(compared), 'largest_difference': {'trade': worst[0], 'here': worst[1], 'there': worst[2]},
                                             'compared': {name: {'here': mine, 'there': theirs} for name, mine, theirs in compared}},
    'public_fields': 36, 'relation_constraints_reported_by_the_circuit_tool': int(size.group(1)), 'circuit_digest_reported_by_the_circuit_tool': digest.group(1),
    'markets': {m.label: money(m) for m in markets}, 'transitions_proven': len(NAMES), 'transitions_at_a_limit_proven': LIMITS, 'application_instruction_bytes': 1408, 'proof_shapes': {s['name']: s['shape'] for s in state},
    'refused_witnesses': len(refused), 'refused_where_the_circuit_tool_names_the_same_line': same_line, 'refused_inside_a_helper_whose_call_the_circuit_tool_names': in_helper,
    'lines_of_the_relation_that_state_a_constraint': len(stated), 'of_which_some_refused_witness_fails_first': len(hit), 'never_the_first_to_fail': NEVER_FIRST,
    'checkpoints_decrypted_here': len(state), 'wrong_keys_refused_per_checkpoint': 4, 'hidden_values_searched_in_published_bytes': searched, 'hidden_values_found_in_the_clear': 0,
    'public_by_design': ['who acts in every transition, and so who creates, buys, sells and claims', 'the operation: open, buy, sell, claim of the platform, claim of the creator',
                         'the fee tier, the creator and the platform of a market', 'the phase before and after, and so the buy that graduates a market',
                         'at that moment the quote reserve, which is the graduation amount by rule, and with the profile the base reserve to within rounding',
                         'the state a market opens with: the whole supply, no quote, nothing owed'],
    'readable_by_a_holder_of_the_pool_key': ['both reserves and both fee ledgers after every transition, and so the size of every trade and claim, together with who signed it'],
    'notes_planned': {'deposits_of_creation': 6, 'deposits_of_traders': 6, 'outputs_of_transitions': len(made), 'spent': len(spent)},
    'verifying_key_sha256': vks.pop().hex(), 'proofs_verified_by': 'the circuit tool; this checker verifies none',
    'program_for_this_relation': 'NOT_IMPLEMENTED', 'creation_with_name_symbol_and_metadata': 'NOT_IMPLEMENTED', 'shielded_pool_proofs': 'NOT_MADE_IN_THIS_GATE',
    'signed_ledger': 'NOT_EXECUTED', 'independent_audit': 'NOT_PERFORMED', 'production_ceremony': 'NOT_PERFORMED'}, indent=2) + '\n')
print('GHOST V47A FIX1 LAUNCH PROFILE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY')
V47AF1_CHECK_PY
RECORDS=(launchpad/ops/records/mainnet-tier-200-9mfMTByQxFvbe3iTU3Gvq91MH9w6jL3cZnQewQXJsePr.json launchpad/ops/records/mainnet-tier-300-ZpDzCGdYiW9U3u5gjKLMQgSfDEBKgEJ4q3Xz4m2o2AC.json launchpad/ops/records/mainnet-tier-400-Df1MFrFj9HB8sNPUyDJFL869t2QDuuTCP2ymimyCWTP8.json)
(cd "$C" && sha256sum LAUNCH.md check.py tools/xark "${RECORDS[@]}" reference/meteora-reference.cjs circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} host/{Cargo.toml,Cargo.lock,tests/launch_profile.rs} > evidence/sources.sha256)
for pin in "a0270904ebdbaf85245551669a02805d1790858a17d88833624bf8db374bc088  ${RECORDS[0]}" "b0fb4765181a5c6873a04d4d49be2b01b47c4ec501e85c91cf9a2791f2031dc2  ${RECORDS[1]}" "720f06300e8ddae50339f66409eb665303d82aabcae029d5417ac09d66f262d8  ${RECORDS[2]}" 'a958af7f610c86c38589ad32ea8105a54849e6414a8c70bb302a10b9e23ceda9  reference/meteora-reference.cjs' '9114d1fca1c58e5f4cd1a9972595fb51eedab73f284abb2182061cf824a49194  circuit/src/lib.rs' 'b8c311c6d754261db6edc9aefa2d29a322035e8183ecb819c4b0aef43f4c0b5d  host/tests/launch_profile.rs' '132c2acc0bc5b8a059865fdca238e7569f88ac76a501511ee38e33d17e40ca87  check.py' '4ff741cd6ba8373ce221994a7eb2c250c4471f6d593cfc215669e21ce1ed5447  LAUNCH.md'; do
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
# The complete log of the Rust phase goes to evidence/; the terminal gets it without the 151 refusal lines.
tests(){ (cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" GHOST_V47A_FIX1_OUT="$C" cargo test --release --locked --offline --test launch_profile "$@" --nocapture --test-threads=1 </dev/null) 2>&1; }
# Phase 2: three markets as exact notes, SDK transactions and relation witnesses. Every transition is held against
# the stated rules of the profile first; every checkpoint is reopened from its public statement and the pool key;
# eight transitions exactly at a limit are accepted; 151 witnesses are refused, each at the line of the relation it
# must fail.
tests relation_and_fixtures -- --exact | tee "$C/evidence/relation.txt" | sed -e '/^GHOST V47A FIX1 RELATION REFUSED /d'
grep -Fxq 'GHOST V47A FIX1 RELATION AND FIXTURES EXPORTED markets=3 operations=16 limits=8 refused=151 stated_rules=HELD checkpoints_reopened=16' "$C/evidence/relation.txt"
[[ $(grep -c '^GHOST V47A FIX1 RELATION REFUSED ' "$C/evidence/relation.txt") == 151 && $(wc -l < "$C/fixtures/negatives.txt") == 151 && $(wc -l < "$C/fixtures/operations.txt") == 16 && $(wc -l < "$C/fixtures/limits.txt") == 8 ]]
printf 'GHOST V47A FIX1 the relation refused 151 witnesses natively (evidence/relation.txt names the line for each)\n'
# Phase 3: a deliberately unsafe deterministic test key, then one application proof per transition.
xark setup --deterministic-rng 4711 --domain radix2 > "$C/evidence/setup.txt" 2>&1 || { tail -n 20 "$C/evidence/setup.txt" >&2; exit 1; }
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
  [[ $(wc -c < "$C/export/$op/instruction_data.bin") == 1408 ]]; cp "$C/export/$op/instruction_data.bin" "$C/fixtures/$op.instruction.bin"
  grep -Fq 'pub const NUM_PUBLIC_INPUTS: usize = 36;' "$C/export/$op/src/lib.rs"; grep -Fq 'pub const SETUP: &str = "seeded";' "$C/export/$op/src/lib.rs"
  cmp "$C/export/$op/verifying_key.solana.bin" "$C/export/${OPS[0]}/verifying_key.solana.bin"
  printf 'GHOST V47A FIX1 APPLICATION PROOF VERIFIED %s bytes=1408\n' "$op"
done
# The eight transitions exactly at a limit are proven and verified too. They belong to no market: nothing is exported.
mapfile -t EDGES < "$C/fixtures/limits.txt"
for edge in "${EDGES[@]}"; do
  [[ "$edge" =~ ^[a-z_]+$ ]]
  xark prove --inputs "$C/fixtures/limit_$edge.json" --out "$C/proofs/limit_$edge" > "$C/evidence/prove-limit_$edge.txt" 2>&1 || { echo "the circuit tool did not prove the transition at a limit $edge; see evidence/prove-limit_$edge.txt" >&2; tail -n 12 "$C/evidence/prove-limit_$edge.txt" >&2; exit 1; }
  xark verify --proof "$C/proofs/limit_$edge/proof.bin" --public-inputs "$C/proofs/limit_$edge/public_inputs.bin" > "$C/evidence/verify-limit_$edge.txt" 2>&1 || { echo "the circuit tool did not verify the proof of the transition at a limit $edge; see evidence/verify-limit_$edge.txt" >&2; exit 1; }
  grep -Fq 'Proof verified' "$C/evidence/verify-limit_$edge.txt"
  printf 'GHOST V47A FIX1 PROOF AT A LIMIT VERIFIED %s\n' "$edge"
done
(cd "$C" && sha256sum -c evidence/circuit.sha256 >/dev/null && sha256sum -c evidence/verifying-key.sha256 >/dev/null)
# Phase 4: the circuit tool itself must refuse every witness the relation refused natively, and write nothing for it.
# What it says for each is kept; the checker holds the line it names against the line the native run named.
n=0
while read -r bad line; do
  [[ "$bad" =~ ^[a-z0-9_]+$ && "$line" =~ ^[0-9]+$ ]]
  if xark prove --inputs "$C/fixtures/$bad.json" --out "$C/refused/$bad" > "$C/evidence/negative/$bad.txt" 2>&1; then echo "the circuit tool proved the refused witness $bad" >&2; exit 1; fi
  grep -Fq 'witness does not satisfy the circuit' "$C/evidence/negative/$bad.txt" || { echo "$bad was not refused as an unsatisfied witness; see evidence/negative/$bad.txt" >&2; tail -n 5 "$C/evidence/negative/$bad.txt" >&2; exit 1; }
  [[ -z $(find "$C/refused/$bad" -type f 2>/dev/null) ]]
  n=$((n+1)); if (( n % 50 == 0 || n == 151 )); then printf 'GHOST V47A FIX1 the circuit tool has refused %s of 151 witnesses\n' "$n"; fi
done < "$C/fixtures/negatives.txt"
[[ $n == 151 ]]
# Phase 5: separate reconciliation with its own arithmetic and its own Poseidon, then reseal the baselines.
py -u "$C/check.py" "$C" | tee "$C/evidence/postcheck.txt"
grep -Fxq 'GHOST V47A FIX1 LAUNCH PROFILE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' "$C/evidence/postcheck.txt"
verify
cmp "$C/tools/xark" "$M/tools/xark"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null && sha256sum -c evidence/circuit.sha256 >/dev/null && sha256sum -c evidence/verifying-key.sha256 >/dev/null)
(cd "$C" && { sha256sum DO_NOT_DEPLOY.txt LAUNCH.md check.py tools/xark "${RECORDS[@]}" reference/meteora-reference.cjs host/{Cargo.toml,Cargo.lock,tests/launch_profile.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} circuit/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin}; find fixtures proofs export evidence -type f ! -name v47a-fix1-results.sha256 -print0 | sort -z | xargs -0 sha256sum; } > evidence/v47a-fix1-results.sha256 && sha256sum -c evidence/v47a-fix1-results.sha256 >/dev/null)
# The build cache of the relation is large and can be made again. After a pass it is removed unless asked for.
if [[ "${GHOST_V47A_FIX1_KEEP_BUILD:-0}" != 1 && -n "$C" && -d "$C/circuit/target/xark-wasm" ]]; then
  BUILD_SIZE=$(du -sh "$C/circuit/target/xark-wasm" 2>/dev/null | cut -f1)
  rm -rf -- "$C/circuit/target/xark-wasm"
  printf 'GHOST V47A FIX1 removed the build cache of the relation (%s); the circuit, both keys and every proof stay in the candidate. GHOST_V47A_FIX1_KEEP_BUILD=1 keeps it.\n' "$BUILD_SIZE"
fi
printf '\nGHOST V47A FIX1 LAUNCH PROFILE RELATION PASSED -- SEEDED TEST KEY, NOTHING SETTLED.\nProfile: 1,000,000,000 tokens; 30 SOL to 420 SOL; fee 2%%, 3%% or 4%%; 30%% creator / 70%% platform; liquidity locked.\nCandidate: %s\nEvidence: %s/evidence/v47a-fix1-results.sha256\nRead %s/LAUNCH.md: section 2 says what the mechanics are and where each is from, section 4 what is public and to whom, section 5 where the fees are, section 8 who holds the pool key, section 10 what is yours to decide.\nThis candidate replaces the V47A candidate (launch-profile-v47a.XXXXXX); do not build on that one.\nThe program for this relation, the ledger run, the independent audit and the ceremony remain OPEN. Never deploy.\n' "$C" "$C" "$C"
