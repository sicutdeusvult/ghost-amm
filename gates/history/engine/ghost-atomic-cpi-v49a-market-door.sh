#!/usr/bin/env bash
# V49A: the proof that holds the market door. Two relations of the circuit tool, proven with a seeded test key and no
# program around them. The market relation is the launch profile V47A FIX1 proved (1,000,000,000 tokens, a curve
# from a valuation of 30 SOL to one of 420 SOL, a fee of 2%, 3% or 4%, 30% of every fee to the creator and 70% to the
# platform, all liquidity locked for good), rewritten so that nobody trades with a pool directly: a trader makes an
# order, a note of the ring that belongs to the market's address and commits to her side, her price limit, the last
# slot it is good for and the shielded address to pay, as V48B FIX1 measured it on the pinned shielded pool; the
# relation fills it at the pool's price, within its limit, no later than its last slot, and pays the address it
# names and no other. The refund relation pays an order nobody filled back to that address, and needs no key of
# the market. This gate writes both relations, proves three markets of 16 transitions, two refunds, and 14
# transitions and two refunds exactly at a limit, has the circuit tool refuse 259 bad witnesses at the rule each one
# breaks, reopens every checkpoint with its pool key and everything paid with the secret of the one who was paid,
# and checks all of it again with a separate checker, which also prices the ten trades V47A FIX1 proved and must get
# that gate's numbers. MARKET-DOOR.md says how a trade works, what the service can and cannot do, who reads what,
# what a program must still do and what is yours to decide. No GHOST program exists for these relations, nothing
# signs for a market's address, no shielded pool proof is made and nothing is settled. Needs the sealed xark
# binary; no prover, no validator, no SBF build. Synthetic keys and two seeded verifying keys. No real keys/funds,
# public RPC or deployment.
set -euo pipefail
umask 077
unset PYTHONOPTIMIZE PYTHONPATH PYTHONHOME
export LC_ALL=C
[[ $# == 2 ]] || { echo 'Usage: script <workspace> <passed V47A FIX1>' >&2; exit 2; }
W=$(realpath -e "$1"); A=$(realpath -e "$2")
[[ "$W" == "$(realpath "$HOME")"/ghost-amm-atomic-cpi.* && "$(dirname "$A")" == "$W" && "$(basename "$A")" == launch-profile-v47a-fix1.* ]] || { echo 'Arguments must be the atomic-CPI workspace and the passed V47A FIX1 candidate inside it (launch-profile-v47a-fix1.XXXXXX). This gate takes the same input as V47B, V48A and V48B FIX1, not their candidates.' >&2; exit 2; }
for t in python3 cargo rustup sha256sum realpath cmp; do command -v "$t" >/dev/null || { echo "Missing required tool: $t" >&2; exit 1; }; done
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]]
[[ -s "$A/evidence/prior-paths.txt" ]] || { echo 'The V47A FIX1 candidate has no evidence/prior-paths.txt.' >&2; exit 1; }
{ read -r P && read -r B && read -r S && read -r T && read -r U && read -r R && read -r G && read -r D && read -r E && read -r F && read -r H && read -r L && read -r M; } < "$A/evidence/prior-paths.txt" || { echo 'evidence/prior-paths.txt of the V47A FIX1 candidate does not list thirteen earlier candidates. No candidate created.' >&2; exit 1; }
P=$(realpath -e "$P"); B=$(realpath -e "$B"); S=$(realpath -e "$S"); T=$(realpath -e "$T"); U=$(realpath -e "$U"); R=$(realpath -e "$R"); G=$(realpath -e "$G"); D=$(realpath -e "$D"); E=$(realpath -e "$E"); F=$(realpath -e "$F"); H=$(realpath -e "$H"); L=$(realpath -e "$L"); M=$(realpath -e "$M")
[[ "$(dirname "$P")" == "$W" && "$(basename "$P")" == master-regression-v45-fix1.* && "$(dirname "$B")" == "$W" && "$(basename "$B")" == native-reserve-v46b1.* && "$(dirname "$S")" == "$W" && "$(basename "$S")" == native-reserve-v46b2.* && "$(dirname "$T")" == "$W" && "$(basename "$T")" == signed-settlement-v46b3-fix1.* && "$(dirname "$U")" == "$W" && "$(basename "$U")" == default-ring-proofs-v46c1.* && "$(dirname "$R")" == "$W" && "$(basename "$R")" == default-ring-program-v46c2.* && "$(dirname "$G")" == "$W" && "$(basename "$G")" == signed-lifecycle-v46c3.* && "$(dirname "$D")" == "$W" && "$(basename "$D")" == reserve-checkpoint-v46d1.* && "$(dirname "$E")" == "$W" && "$(basename "$E")" == private-checkpoint-v46d2.* && "$(dirname "$F")" == "$W" && "$(basename "$F")" == private-checkpoint-program-v46d3.* && "$(dirname "$H")" == "$W" && "$(basename "$H")" == signed-recovery-v46d4.* && "$(dirname "$L")" == "$W" && "$(basename "$L")" == live-proofs-v46d5.* && "$(dirname "$M")" == "$W" && "$(basename "$M")" == private-funding-v46e1.* ]] || { echo 'evidence/prior-paths.txt of the V47A FIX1 candidate does not name the thirteen earlier candidates of this workspace. No candidate created.' >&2; exit 1; }
py(){ python3 -I -B "$@"; }
verify(){
  py - "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" "$H" "$L" "$M" "$A" <<'V49A_BASELINE'
import hashlib,json,re,sys
from pathlib import Path
p,b,s,t,u,r,g,v46d1,v46d2,v46d3,v46d4,v46d5,v46e1,v47a=map(Path,sys.argv[1:]); sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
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
# takes from it the circuit tool, the build manifests of the host test and of the relation crate, the numbers of its
# sixteen transitions, and the circuit and the verifying key it sealed, which neither build of this gate may give
# again. Its candidate holds exactly the files that gate writes: no more, no fewer.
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
# source for 36 fields. This gate builds no program and does not use it.
for n in OPS47:
    assert a1[f'export/{n}/Cargo.toml']=='4e12c40fc1e6bffe79c06c971cdfab5817042ebf3c1d41d13b1a6d8fdf4fdbf2' and a1[f'export/{n}/src/lib.rs']=='98f60a3d5ca83f4863f1d71cc379a24d084fd72f80539c1dcb357398d1419ffc',f'{n}: exported verifier crate source'
    assert a1[f'export/{n}/verifying_key.solana.bin']==qa['verifying_key_sha256'] and a1[f'export/{n}/instruction_data.bin']==a1[f'fixtures/{n}.instruction.bin'],f'{n}: exported key and proof'
assert 'GHOST V47A FIX1 LAUNCH PROFILE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (v47a/'evidence/postcheck.txt').read_text(),'V47A FIX1 checker verdict'
assert 'GHOST V47A FIX1 RELATION AND FIXTURES EXPORTED markets=3 operations=16 limits=8 refused=151 stated_rules=HELD checkpoints_reopened=16' in (v47a/'evidence/relation.txt').read_text(),'V47A FIX1 relation log'
print('GHOST V49A SEALED V47A FIX1, V46E1, V46D5, V46D4, V46D3, V46D2, V46D1, V46C3, V46C2, V46C1, V46B3 FIX1, B2, B1 AND V45 BASELINE MATCHED')
V49A_BASELINE
}
verify
# The circuit tool is the xark 0.3.1 binary V46C1 used and every gate since has sealed. Nothing is installed.
XARK="$A/tools/xark"
[[ -f "$XARK" && -x "$XARK" ]] || { echo "The sealed xark binary is missing or not executable: $XARK. No candidate created." >&2; exit 1; }
"$XARK" --version | grep -E '^xark 0\.3\.1([[:space:]]|$)' >/dev/null || { echo "This gate needs xark 0.3.1; $XARK reports: $("$XARK" --version 2>&1 | head -n 1). No candidate created." >&2; exit 1; }
C=$(mktemp -d "$W/market-door-v49a.XXXXXX")
trap 'rc=$?; echo "V49A stopped at line $LINENO (exit $rc); candidate preserved: $C" >&2' ERR
printf '\nGHOST V49A candidate: %s\n' "$C"
mkdir -p "$C"/{host/tests,circuit/src,refund/src,reference,evidence/negative,proofs,export,refused,tools}
# The build manifests are the ones every gate since V46C2 has used, so that nothing new is fetched: the host test's,
# and the relation crate's, which both relations of this gate are built with. A crate holds one circuit, so the
# refund relation is a second crate with the same manifest, lock and toolchain file.
cp "$A/host/"{Cargo.toml,Cargo.lock} "$C/host/"
cp "$A/circuit/"{Cargo.toml,Cargo.lock,rust-toolchain.toml} "$C/circuit/"
cp "$A/circuit/"{Cargo.toml,Cargo.lock,rust-toolchain.toml} "$C/refund/"
cp -L "$XARK" "$C/tools/xark"; chmod 700 "$C/tools/xark"; XARK="$C/tools/xark"; "$XARK" --version > "$C/evidence/xark-version.txt"
# The numbers of the sixteen transitions V47A FIX1 proved, which the baseline above has just held against that
# gate's manifest: the checker of this gate prices its trades again.
cp "$A/fixtures/economics.txt" "$C/reference/v47a-fix1-economics.txt"
printf '%s\n' "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" "$H" "$L" "$M" "$A" > "$C/evidence/prior-paths.txt"
cat > "$C/DO_NOT_DEPLOY.txt" <<'NOTICE'
TEST ONLY. Two relations of the private launchpad, proven with two seeded Groth16 keys that anyone can forge, over synthetic notes of publicly known test keys, three synthetic mints and a ring program id nobody holds a key for: the market relation (the launch profile of V47A FIX1 -- 1,000,000,000 tokens, a curve from a valuation of 30 SOL to one of 420 SOL, a fee of 2%, 3% or 4%, 30% of it to the creator and 70% to the platform, liquidity locked for good -- as a relation that fills orders) and the refund relation (an order nobody filled is paid back to the address it names). reference/ holds the numbers of the sixteen transitions V47A FIX1 proved, byte for byte, which the checker prices again. The pool keys of this candidate are in fixtures/pool-keys.txt and are derived from fixed labels: they hide nothing; fixtures/*.json are the private witnesses of this test, with every order, address and blinding in the clear. No program exists for these relations: nothing checks who signs, when, or against which stored state; nothing was sent to a ledger; no shielded pool proof was made; no service reads or fills an order. Reserves, fees, sizes, sides and addresses are hidden from the public only, not from a holder of the pool key (MARKET-DOOR.md, section 6). No independent review has looked at either relation. Never deploy them, never use them with real keys or funds, and do not publish fixtures, witnesses or keys from this directory.
NOTICE
cat > "$C/MARKET-DOOR.md" <<'V49A_NOTES'
# V49A: the proof that holds the market door

Two relations, proven here with a seeded test key and no program around them. Read sections 1, 2 and 11 first.

## 1. What this gate is

V47A FIX1 proved your launch profile as a relation: 1,000,000,000 tokens, a curve from a valuation of 30 SOL
to one of 420 SOL, a fee of 2%, 3% or 4%, 30% of every fee to the creator and 70% to the platform, all
liquidity locked. It left one question open: who holds the key of a pool when anybody may trade.

V48B FIX1 measured the answer on the pinned shielded pool: a trader does not touch the pool. She makes an
**order**, a note that belongs to the market's address, and the market fills it.

This gate is the rule the market's address must obey before it may spend anything. It is written as two
relations of the circuit tool this project has used since V46C1:

- the **market relation**: your launch profile, unchanged, as a relation that fills orders;
- the **refund relation**: an order nobody fills goes back to the address it names.

A program that lets the market's address sign only when one of these two proofs verifies is what makes the
service unable to do anything else with a market. That program is the next gate. Nothing here is deployed,
signed or settled, the keys are test keys anyone can forge, and no independent review has seen either relation.

## 2. How a trade works

1. **The order.** A trader sends lamports (to buy) or tokens (to sell) to the market's address, as a note
   that commits to her terms: which way, the worst price she accepts, the last slot the order is good for,
   and the shielded address to pay. V48B FIX1 measured both ways of making one: from shielded notes, with
   one proof, through a relayer, naming nobody; or by a plain deposit from a public wallet, with no proof.
2. **The fill.** The service reads the order with the market's viewing key, proves the market relation, and
   the market's address spends three notes -- its two reserves and the order -- and makes the two new
   reserves and the note that pays the trader.
3. **Or the refund.** If the order's last slot passes and nobody filled it, anybody who knows the order --
   its maker always does -- proves the refund relation, and the market's address pays the whole note back.

The trader holds no key of the market. The service holds no key of the trader. What the service can and
cannot do is section 6.

## 3. What the market relation allows

Five things, and no sixth:

| | spends | makes |
|---|---|---|
| open a market | the supply note, the one-lamport note | base reserve, quote reserve |
| fill a buy order | base reserve, quote reserve, the order | both reserves, tokens to the order's address |
| fill a sell order | base reserve, quote reserve, the order | both reserves, lamports to the order's address |
| pay the platform its fees | base reserve, quote reserve | both reserves, lamports to the platform's address |
| pay the creator her fees | base reserve, quote reserve | both reserves, lamports to the creator's address |

The price, the fee, the split, the end of the curve and the lock are the rules of V47A FIX1: the same
constraints, with what a buy uses of its order in the place of what a buyer paid. As a check on that,
the checker of this gate prices the ten trades that gate proved again and gets the same numbers. What an
order adds:

- **Whole or not at all.** A fill takes everything the order holds. The one exception is the buy that
  completes the curve: it takes the least payment that completes it, and the rest of the order goes back to
  the order's address as a fourth note. (In this run: an order that held three SOL too many got three SOL
  back, in the same transaction that graduated the market.)
- **The limit.** A price in lamports for a million tokens. A buy pays no more, fee included. A sale is paid
  no less, fee taken off. V48B FIX1 stated its study's limit for one token; on your curve a token costs
  between 30 and 420 lamports, so that unit could not say "one percent". This one can.
- **The last slot.** The window a fill may land in ends no later than the order's last slot.
- **Who is paid.** The note a fill pays belongs to the address the order commits to. The note a claim pays
  belongs to the creator's or the platform's address, which are fixed when the market is opened. Nothing in
  a witness can redirect either.
- **No charge.** There is no fee for making an order and none for a refund. I had proposed a small fixed
  charge per order and dropped it: the service reads an order before it relays or fills it, and can decline.

There is no operation that adds liquidity, removes liquidity, pauses a market, changes a fee, changes who is
paid, or cancels an order.

## 4. The order

An order note is a note of the ring whose owner is the market's address and whose ring data hash is

    Poseidon("GHOSTORD", side, limit, last slot, nonce, Poseidon(owner hash, viewing key hash))

- side: 1 buy, 2 sell. A buy order holds lamports, a sell order holds the market's token.
- limit: lamports for 1,000,000 tokens (1,000,000,000,000 base units).
- last slot: the last slot a fill may land in. A refund may land in any later slot.
- nonce: 64 random bits of the maker's.
- the last element is the shielded address to pay, exactly as the pinned SDK hashes an address.

The 25 bytes of terms travel as V48B FIX1 carried them. Only the unit of the limit differs from that study.

A wallet must get five things right, because no relation can repair them afterwards: the last slot must be a
slot (an order that says "never" is never paid back); the address must be one its owner can spend from; the
order must be sent to the market of the right token; the service must be given the address the order commits
to (a deposit carries it; a hidden order hands it over with the transaction); and the blinding of the order
note must be random, because it is the key to what the trader is paid.

An order cannot be cancelled before its last slot. Until then only a fill can spend it, afterwards only a
refund: the two never race. A wallet that wants "now or never" writes a last slot a minute away.

## 5. The refund relation

Six public fields: the market's address, the ring, the first slot the refund may land in, the private hash
of the shielded pool transaction, and the blinding of the note paid back, sealed.

It proves: the note spent is an order of this market; its last slot is before that first slot; the one note
made holds the same amount of the same asset and belongs to the address the order names. It needs no pool
key, no state of the market and no reserve note. It asks nothing of the order's side, limit or nonce, so an
order no fill could ever take still comes back.

It cannot reach a reserve: a reserve note carries no ring data, and the market relation refuses to make a
reserve note, a payment or a change that carries any.

## 6. Who can read what, and what the service can do

**Public, in the statement of every move:** which market; its ring, fee tier and the two addresses its fees
go to (as owner hashes); that it moved, its version, and the slots the move may land in; the phase before
and after, and so the buy that graduates it. At graduation the reserves are known by rule; at opening too.

**Not in a statement:** whether a move is a buy, a sale or a claim; who made the order; who is paid; how
much; the limit; whether change was paid. (V47A FIX1 published who acted and what the operation was. This
relation publishes neither.) What the shielded pool transaction around it shows -- three notes spent by a
fill, two by a claim, as V48B FIX1 measured -- is for the gate that runs a ledger to state.

**A holder of the pool key (the service) reads:** both reserves and both fee ledgers after every move, and
so the size of every fill and claim. With the market's viewing key it reads every order. It does not learn
who made a hidden order.

**Whoever opened a market reads:** the state it opened with, which is public. The first move after the
opening may choose the next pool key freely; every later key is the successor of the one before. So a
creator can open her market alone, as you decided, and hand the first key to the service; once the service's
first fill has chosen a key of its own, she can read nothing more. (Under V47A FIX1's schedule whoever chose
the first key could compute every later one.)

**The maker of an order reads:** what its fill or its refund paid her -- amount and blinding of the note,
and of the change -- from the statement alone, with the blinding of the order note she made. The service
cannot leave her with a payment she cannot open by writing a bad ciphertext.

**The service can:** choose which orders to fill, in what sequence, and when; decline an order (it then
lapses and is paid back); decide when fees are paid out.

**The service cannot:** take anything out of a reserve except by a fill at the pool's price; pay a fill,
change or claim to another address; fill past a limit or after a last slot; change a fee or the split; stop
or redirect a refund; replace the pool key after the first move.

## 7. Fees

On the curve and after graduation alike: 2%, 3% or 4% in lamports, taken from what a buy uses of its order
and from what a sale is paid, rounded up; 30% of it, rounded down, owed to the creator and the rest to the
platform. Both ledgers are private state inside the quote reserve note. A claim pays one whole ledger to
its address as a note, so a payout does not show the volume it came from.

In this run the first market charged fees on six fills, on the curve and in the pool, and both ledgers were
claimed to zero. evidence/gate-status.json has every amount.

## 8. What changed from V47A FIX1, and what did not

Not changed: supply, both valuations, the graduation amount, the three tiers, the split, rounding, the lock,
the checkpoint and its seven elements.

Changed:

- every note is a note of a ring (the config names it), not of the default ring;
- the third note in is an order, not a note of a trader who signs;
- the public actor, the intent and the operation code are gone from the statement (36 fields became 33);
- a trader's least output became the order's price limit and last slot;
- the buy that completes the curve may leave change;
- claims pay fixed addresses instead of whoever asks with the right key;
- four elements seal what was paid, for the one who was paid;
- the first move may choose its pool key;
- the relation no longer names a tree. V47A FIX1 required tree 0 for every note. The pinned SDK numbers its
  trees and puts a transaction's new notes in the tree the transaction names; a market that can only write
  to tree 0 would stop for good if the shielded pool ever moved on to a second one;
- every hash has a new tag: no state, proof or note of V47A FIX1 satisfies this relation.

## 9. What a program must do

A relation proves a statement. A program must tie the statement to the chain:

- config: the market's address is its own program address for that mint; the ring is its own id; the fee
  tier, the creator's and the platform's address are the ones stored when the market was opened, and the
  platform's is the platform's;
- prior state hash, version, both prior reserve anchors, prior key commitment: the ones it stored; then it
  stores the new ones. With no market stored, the version is 0, which only an opening satisfies;
- the slot window (for a refund, the first slot) against the clock;
- the private transaction hash: the one of the shielded pool transaction it lets the market's address sign;
- and it must sign for nothing else. No operator key, no authority, no pause.

It must also publish the statement, because the checkpoint and the result are how the service and the
trader find their notes.

## 10. What this run shows

- **3 markets, 16 transitions**, one per fee tier: openings, fills on the curve, the buy that graduates the
  first market and returns change, fills in the pool, three claims. Each is priced by the test, held
  against the rules as you state them, built as exact notes and as an SDK transaction whose only signer is
  the market's address, accepted by the relation, proven, verified and exported.
- **2 refunds**: a buy order and a sell order nobody filled.
- **14 transitions and 2 refunds exactly at a limit**, proven: the least buy, the least sale, a fill at
  exactly its limit, the curve completed to the lamport and with one lamport of change, a pool left with one
  unit, a quote note filled to the last lamport, new notes in another tree, an order no fill could take.
- **223 witnesses refused by the market relation and 36 by the refund relation**, each at the one line it
  must fail first, natively and then by the circuit tool: one unit past every limit above, a fill paid to
  another wallet, an order of the other side, a fill after the last slot, change that is kept, a claim paid
  to the service, a reserve note made into an order, a refund of a reserve, a refund one slot early, a
  result the trader could not open, a pool key replaced after graduation.
- Every checkpoint reopened with its key, and not with the key before it, the key after it, a neighbouring
  key, another market's key or the key the opener could compute. Everything paid reopened by the one it
  was paid to, and not with another secret or by another wallet.
- Sizes: a proof is 256 bytes; with its statement 1,312 bytes for a move and 448 for a refund. A program
  rebuilds most of a statement from what it stores, so less than that travels.

## 11. What it does not show

- No program exists. Nothing checks a signature, a slot or a stored state. Section 9 is a list, not a test.
- No shielded pool proof is made here. V48B FIX1 made them for these shapes with a stand-in signature
  where this proof belongs; the two have not yet run together.
- The service does not exist: nothing here reads an order from a ledger, sequences fills or publishes a
  price. How the first pool key of a market reaches the service is not built either.
- **Sequence.** The relation fixes the price given the state. It does not fix the order of fills. Whoever
  sequences them can place its own orders around another's, inside that order's limit. The limit is the
  trader's protection; a rule on sequence is not written.
- **Fees wait for the service.** A claim needs the pool key. If the service stops, fees stay owed in the
  pool: not lost, not payable. Traders are not in that position: a refund needs no key.
- **A lost pool key stops a market for good.** Every key after the first move follows from that move's key,
  so there is one secret per market to keep. How it is kept is not decided.
- A claim's note is delivered like any shielded transfer; its sealed copy is for a holder of the pool key,
  not for the creator.
- The key is seeded. The relation is not reviewed. Neither I nor this test can stand in for an audit or a
  ceremony.

## 12. Yours to decide

1. **Who runs the service and keeps the pool keys and the viewing key**, and how they are backed up. Still
   open from V48B FIX1; section 11 says what depends on it.
2. **Cancelling.** Built: an order cannot be cancelled before its last slot. Letting its maker cancel at
   any time is a small change to the refund relation; it lets anybody waste the service's fills by
   withdrawing an order as it is filled. I am keeping it as built unless you say otherwise.
3. **Sequence of fills.** Do you want "first made, first filled" as a rule the proof enforces? It costs a
   larger relation and a public order book position. Not built.
4. **"Taxes".** I read it as the three trading-fee tiers. If you mean anything else, say so.
5. Open from before: how coarse the published price is; other pair tokens than SOL; which relations go to
   the audit; the three questions for Helius.

Next: the program that is the ring -- a deposit door, an order door, and a market door that opens for
these two proofs and for nothing else -- then the service and a ledger run where both proofs meet.
V49A_NOTES
cat > "$C/circuit/src/lib.rs" <<'V49A_RELATION'
//! V49A market relation: the proof that holds the market door. Test keys only; never deploy.
//!
//! A market is one token of the launchpad and its pool. Nobody trades with the pool directly. A trader makes an
//! order: a note of the shielded pool that belongs to the market's address and commits, in its ring data, to which
//! way she trades, the worst price she accepts, the last slot the order may be filled in and the shielded address
//! to pay. This relation is what must be proven before the market's address may spend anything. It allows five
//! things and nothing else:
//!   - opening the market: the whole supply and one lamport become the two reserve notes;
//!   - filling a buy order: the order's lamports enter the quote reserve, and base at the pool's price is paid to
//!     the address the order names;
//!   - filling a sell order: the order's base enters the base reserve, and lamports at the pool's price are paid to
//!     the address the order names;
//!   - paying the platform the fees it is owed, to the one address the market was opened with;
//!   - paying the creator the fees she is owed, to the one address the market was opened with.
//! An order that is not filled is paid back by the refund relation (refund/src/lib.rs), which needs none of this.
//!
//! The mechanics are the launch profile V47A FIX1 proved, unchanged:
//!   - a fixed supply of 1,000,000,000 tokens (six decimals), all of it in the pool, none for the creator;
//!   - a curve that starts at a valuation of 30 SOL and ends at a valuation of 420 SOL: the constant product of
//!     13 * base reserve + supply and 13 * quote reserve + 420 SOL (13 is 420 / 30 - 1);
//!   - a fee of 2%, 3% or 4% in the quote asset, fixed for the life of the token and the same on the curve and after
//!     graduation: on a buy it is taken from what the buy uses of its order, on a sell from the amount paid out,
//!     rounded up to the lamport;
//!   - of every fee, on the curve and after graduation, the creator is owed 30%, rounded down, and the platform the
//!     rest;
//!   - no buy may take the quote reserve past 88.576623265 SOL, and the buy that reaches it exactly graduates the
//!     market: from then on the price is the plain constant product of the two reserves. Nothing is burned, nothing
//!     is charged for graduation and nothing leaves the pool;
//!   - the liquidity is locked for good: there are no LP shares, and no operation takes anything out of a reserve
//!     except a trade at the pool's price.
//! What an order adds to them:
//!   - an order is filled whole. The one exception is the buy that completes the curve: it takes the least payment
//!     that completes it, and what the order holds beyond that goes back to the address the order names;
//!   - a buy pays at most the order's limit, in lamports for a million tokens, fee included; a sale is paid at
//!     least the order's limit, fee taken off;
//!   - a fill may land no later than the order's last slot;
//!   - what a fill pays, it pays to the address the order names, and what a claim pays, to the address of the config.
//! Reserves and both fee ledgers are private state. Every transition publishes them encrypted under the pool key
//! (the key schedule, pad and commitments of V46D2 and V47A FIX1, with one change: the first move after the opening
//! may choose its next key freely, so that whoever opened a market need not be able to read it afterwards). Every
//! transition that pays somebody also publishes the amount and the blinding of what it paid, sealed for the one who
//! is paid: a trader opens them with the blinding of her own order note, a holder of the pool key those of a claim.
//! Hashes carry their own domain tags and the config carries the ring, so no state, proof or note of V47A FIX1 or
//! of the liquidity-pool relation satisfies this relation.
//!
//! 33 public fields:
//!   config     = [pool address (2 limbs), base mint (2 limbs), ring, fee in basis points, creator, platform]
//!                ring: the ring program id as every note of the ring carries it; creator, platform: the owner
//!                hashes of the two shielded addresses that fees are paid to
//!   prior, successor state hash
//!   phase      = [before, after]: 0 curve, 1 pool
//!   request    = [version, first slot, last slot]
//!   anchors    = [prior base note, prior quote note, new base note, new quote note, private transaction hash]
//!   key        = [commitment of the prior pool key, commitment of the next pool key]
//!   checkpoint = 7 ciphertext elements: reserves (base, quote), fees owed (platform, creator), state salt, the
//!                blindings of the two new reserve notes
//!   result     = 4 ciphertext elements: amount and blinding of the note paid, amount and blinding of the change
//! The statement does not say whether a move is a buy, a sale or a claim: version 0 is the opening and every later
//! version is a move. A program must hold the config, the prior state hash, the version, both prior anchors and the
//! prior key commitment against what it stored, the slot window against the clock, and the private transaction hash
//! against the shielded pool transaction it lets the market's address sign.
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
/// A million whole tokens in base units: an order's limit is a price in lamports for this many units. On the curve
/// one token costs between 30 and 420 lamports, so a price in lamports for one token could say little.
pub const PRICE_UNIT:u64=1_000_000_000_000;
pub const CURVE:u64=0;
pub const POOL:u64=1;
/// What a transition is. The witness says it with its flags; the statement does not.
pub const OPEN:u64=0;
pub const BUY:u64=1;
pub const SELL:u64=2;
pub const CLAIM_PLATFORM:u64=3;
pub const CLAIM_CREATOR:u64=4;
/// "GHOSTORD": the tag of an order's commitment, as V48B FIX1 measured it on the ring rails.
pub const ORDER_DOMAIN:u64=0x47484f53544f5244;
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

// "GHOSTMKC", "GHOSTMKS": config and state.
pub fn config_hash(c:[Field;8])->Field { poseidon(&[f(0x47484f53544d4b43),c[0],c[1],c[2],c[3],c[4],c[5],c[6],c[7]]).unwrap() }
/// x = [base reserve, quote reserve, fees owed to the platform, fees owed to the creator].
pub fn state_hash(c:[Field;8],x:[Field;4],phase:Field,version:Field,salt:Field,key:Field)->Field {
    poseidon(&[f(0x47484f53544d4b53),config_hash(c),x[0],x[1],x[2],x[3],phase,version,salt,key]).unwrap()
}
/// order = [side (1 buy, 2 sell), limit, last slot, nonce, owner hash of the address to pay, hash of its viewing key].
/// The last two are the two halves of the shielded address as the pinned SDK hashes it.
pub fn order_hash(order:[Field;6])->Field {
    poseidon(&[f(ORDER_DOMAIN),order[0],order[1],order[2],order[3],poseidon(&[order[4],order[5]]).unwrap()]).unwrap()
}
// The pool key: a holder can always reopen the pool, nobody else can read a checkpoint, and the key moves forward
// once per transition. "GHOSTMKK", "GHOSTMKN", "GHOSTMKE".
pub fn key_commitment(k:Field)->Field { poseidon(&[f(0x47484f53544d4b4b),k]).unwrap() }
pub fn next_pool_key(k:Field)->Field { poseidon(&[f(0x47484f53544d4b4e),k]).unwrap() }
pub fn checkpoint_pad(k:Field,nonce:Field,i:u64)->Field { poseidon(&[f(0x47484f53544d4b45),k,nonce,f(i)]).unwrap() }
/// "GHOSTMKR": the pad of what a transition pays. `secret` is the blinding of the order note for a fill and for a
/// refund, and the next pool key for a claim.
pub fn result_pad(secret:Field,nonce:Field,i:u64)->Field { poseidon(&[f(0x47484f53544d4b52),secret,nonce,f(i)]).unwrap() }
// pool_key = [prior key, next key]. Opening a market has no prior key: its commitment is 0 and the next key is free.
// Afterwards the prior key must open the stored commitment. The next key is its successor, except in the first move
// after the opening, which may choose it: whoever opened the market knows the first key, and need not know another.
// The nonce is the private transaction hash: two transactions never share a pad, and the prover cannot choose it.
fn seal_checkpoint(new:[Field;4],salt:Field,open:Field,first:Field,key:[Field;2],checkpoint:[Field;7],nonce:Field,pool_key:[Field;2],outputs:&[Utxo;4]) {
    let one=f(1);let z=f(0);
    require_eq(open*key[0],z);
    require_eq((one-open)*(key[0]-key_commitment(pool_key[0])),z);
    require_eq((one-open-first)*(pool_key[1]-next_pool_key(pool_key[0])),z);
    require_eq(key[1],key_commitment(pool_key[1]));
    let plain=[new[0],new[1],new[2],new[3],salt,outputs[0].blinding,outputs[1].blinding];
    for i in 0..7 { require_eq(checkpoint[i],plain[i]+checkpoint_pad(pool_key[1],nonce,i as u64)); }
}

// old/new = [base, quote, platform fees, creator fees].
// amount: open = the supply; buy = the lamports the order holds; sell = the base the order holds; claim = the
//         lamports claimed.
// change: what the buy that completes the curve leaves of its order; 0 for everything else.
// order = [side, limit, last slot, nonce, owner hash of the address to pay, hash of its viewing key]; a trade only.
// delta = [output to the trader, fee, gross quote output of a sell (the output, for a buy), creator's part of the fee].
// aux   = [remainder of the price division, slack of the fee rounding, remainder of the fee split].
// flags = [open, buy, sell, claim of the platform, claim of the creator, pool phase before, graduating,
//          first move after the opening, change is paid].
#[circuit]
pub fn market_transition(
    config:Public<[Field;8]>, prior:Public<Field>, successor:Public<Field>,
    phase:Public<[Field;2]>, request:Public<[Field;3]>, anchors:Public<[Field;5]>,
    key:Public<[Field;2]>, checkpoint:Public<[Field;7]>, result:Public<[Field;4]>,
    old:Private<[Field;4]>, new:Private<[Field;4]>, amount:Private<Field>, change:Private<Field>,
    order:Private<[Field;6]>, delta:Private<[Field;4]>, aux:Private<[Field;3]>, flags:Private<[Field;9]>,
    salt:Private<[Field;2]>, pool_key:Private<[Field;2]>,
    inputs:Private<[Utxo;3]>, outputs:Private<[Utxo;4]>, private_blinding:Private<Field>
) {
    let z=f(0); let one=f(1);
    for i in 0..4 { r128(config[i]); }
    // The fee is one of the three tiers.
    let bps=config[5];require_eq((bps-f(200))*(bps-f(300))*(bps-f(400)),z);
    for i in 0..4 { r64(old[i]);r64(new[i]);r64(delta[i]); }
    // A remainder or a slack is never negative.
    for i in 0..3 { r64(aux[i]); }
    for i in 0..3 { r64(request[i]); }
    r64(amount);r64(change);
    // Every transition moves something: nothing is bought, sold or claimed in an amount of zero.
    r64(amount-one);
    // Change is a part of what the order holds.
    r64(amount-change);
    // What the quote reserve note holds fits in 64 bits, before and after. There is no other cap.
    r64(old[1]+old[2]+old[3]+f(DUST));r64(new[1]+new[2]+new[3]+f(DUST));
    r64(request[0]+one);r64(request[2]-request[1]);
    // The window is at most 32 slots after its first.
    r64(f(32)-(request[2]-request[1]));
    let o=flags[0];let b=flags[1];let t=flags[2];let cp=flags[3];let cc=flags[4];let pp=flags[5];let grad=flags[6];let first=flags[7];let ch=flags[8];
    for i in 0..9 { bit(flags[i]); }
    // Exactly one operation.
    require_eq(o+b+t+cp+cc,one);
    let trade=b+t;let claim=cp+cc;let curve=trade*(one-pp);let moved=one-o;
    // A market is opened once, by its first transition: version 0 is the opening and nothing else is.
    require_eq(o*request[0],z);
    r64(moved*(request[0]-one));
    // The first move is the one of version 1.
    require_eq(first*(request[0]-one),z);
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
    // Opening: nothing before, the whole supply after.
    for i in 0..4 { require_eq(o*old[i],z); }
    require_eq(o*(amount-f(SUPPLY)),z);
    require_eq(o*(new[0]-f(SUPPLY)),z);
    for i in 1..4 { require_eq(o*new[i],z); }
    // Only a trade has an order, an output, a fee and their roundings.
    for i in 0..6 { require_eq((one-trade)*order[i],z); }
    for i in 0..4 { require_eq((one-trade)*delta[i],z); }
    for i in 0..3 { require_eq((one-trade)*aux[i],z); }
    // An order is filled whole. Only the buy that completes the curve leaves change, and change is paid exactly
    // when there is some.
    require_eq((one-grad)*change,z);
    require_eq((one-ch)*change,z);
    r64(ch*(change-one));
    // ---- trades
    let out=delta[0];let fee=delta[1];let gross=delta[2];let creator_part=delta[3];
    // What a buy takes of its order.
    let used=amount-change;
    // The order is of the side that is filled.
    require_eq(trade*(order[0]-b-f(2)*t),z);
    let limit=order[1];let last_slot=order[2];
    r64(limit);r64(last_slot);
    // The two sides of the product the price is taken from: on the curve STEEPNESS * reserve + its constant, in the
    // pool the reserve itself.
    let steps=one+curve*f(STEEPNESS-1);
    let x=steps*old[0]+curve*f(SUPPLY);
    let y=steps*old[1]+curve*f(GRADUATION_VALUATION);
    // The fee, rounded up: of the quote paid in (buy) or of the gross quote paid out (sell).
    let fee_base=b*used+t*gross;
    require_eq(trade*(fee*f(10000)-fee_base*bps-aux[1]),z);
    r64(trade*(f(9999)-aux[1]));
    // The buy that completes the curve takes the least payment that completes it: one lamport less would pay the
    // same fee and leave the curve one lamport short.
    r64(grad*(f(9999)-bps-aux[1]));
    // What is left of a payment after the fee buys something.
    let net=used-fee;
    r64(b*(net-one));
    // The price, rounded down: buy = x * net / (y + steps * net); sell = y * amount / (x + steps * amount).
    let den=b*(y+steps*net)+t*(x+steps*amount);
    let numerator=b*x*net+t*y*amount;
    r64(den);
    r64(trade*(den-one-aux[0]));
    require_eq(trade*(numerator-den*gross-aux[0]),z);
    require_eq(b*(out-gross),z);
    require_eq(t*(out+fee-gross),z);
    // Something is paid out.
    r64(trade*(out-one));
    // The order's limit, in lamports for a million tokens: a buy pays no more, fee included; a sale is paid no
    // less, fee taken off.
    r128(b*(limit*out-used*f(PRICE_UNIT)));
    r128(t*(out*f(PRICE_UNIT)-limit*amount));
    // A fill may land no later than the order's last slot.
    r64(trade*(last_slot-request[2]));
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
    // ---- claims: the whole of one ledger.
    require_eq(claim*(amount-cp*old[2]-cc*old[3]),z);
    // ---- the state after. (Opening is fixed above.) A reserve changes by a trade and by nothing else: there is no
    // operation that adds or removes liquidity.
    require_eq(moved*(new[0]-old[0]+b*out-t*amount),z);
    require_eq(moved*(new[1]-old[1]-b*net+t*gross),z);
    require_eq(moved*(new[2]-old[2]-trade*(fee-creator_part)+cp*old[2]),z);
    require_eq(moved*(new[3]-old[3]-trade*creator_part+cc*old[3]),z);
    // The product the price is taken from never decreases.
    r128(trade*((steps*new[0]+curve*f(SUPPLY))*(steps*new[1]+curve*f(GRADUATION_VALUATION))-x*y));
    require_eq(prior,state_hash(config,old,phase[0],request[0],salt[0],key[0]));
    require_eq(successor,state_hash(config,new,phase[1],request[0]+one,salt[1],key[1]));
    seal_checkpoint(new,salt[1],o,first,key,checkpoint,anchors[4],pool_key,&outputs);
    bind_movement(config,order,old,new,amount,out,change,flags,anchors,&inputs,&outputs,private_blinding);
    // What was paid, for the one who was paid: a trader opens it with the blinding of her order note, a holder of the
    // pool key opens that of a claim. An opening pays nobody.
    let secret=trade*inputs[2].blinding+claim*pool_key[1];
    let paid=[trade*out+claim*amount,moved*outputs[2].blinding,change,ch*outputs[3].blinding];
    for i in 0..4 { require_eq(result[i],moved*(paid[i]+result_pad(secret,anchors[4],i as u64))); }
}

// Exact note shapes. Every note is a note of the ring the config names, without application data; only an order
// carries ring data.
// OPEN      [pool base, pool quote]         -> [pool base, pool quote]
// BUY       [pool base, pool quote, order]  -> [pool base, pool quote, base to the order's address, change to it]
// SELL      [pool base, pool quote, order]  -> [pool base, pool quote, lamports to the order's address]
// CLAIM     [pool base, pool quote]         -> [pool base, pool quote, lamports to the address of the config]
// An inactive slot is a zero amount and is left out of the private hash; no public transfers and no address
// creations. The relation does not name a tree: a note is in the tree the shielded pool put it in.
use spr_circuit::protocol::Utxo;
use spr_circuit::require;
fn key_limbs(bytes:&[u8;32])->[Field;2] {
    let mut out=[f(0);2];
    for i in 0..16 { out[0]=out[0]*f(256)+Field::from(bytes[15-i]);out[1]=out[1]*f(256)+Field::from(bytes[31-i]); }
    out
}
// The commitment of a note that must be exactly this, and the hash of its owner.
fn note_hash(note:&Utxo,asset:[Field;2],amount:Field,ring:Field,ring_data:Field)->[Field;2] {
    let mint=key_limbs(&note.asset);
    for i in 0..2 { require_eq(mint[i],asset[i]); }
    require_eq(Field::from(note.domain),Field::from(Utxo::default().domain));
    require_eq(note.data_hash,f(0));
    require_eq(note.ring_data_hash,ring_data);
    require_eq(note.ring_program_id,ring);
    require_eq(Field::from(note.amount),amount);
    let owner=note.owner.hash().unwrap();
    let h=note.hash_with(&owner,&spr_circuit::hash_bytes(&note.asset).unwrap()).unwrap();require(h!=f(0));[h,owner]
}
// A note of the market: its address owns it with the public nullifier key Poseidon(0) of the pinned SDK, so its
// spend authority is the proof-constrained program address and not a secret.
fn pool_note(note:&Utxo,pool:[Field;2],asset:[Field;2],amount:Field,ring:Field,ring_data:Field)->Field {
    let owner=key_limbs(note.owner.key().bytes());
    for i in 0..2 { require_eq(owner[i],pool[i]); }
    let pool_nk=Field::from(0x2a09a9fd93c590c26b91effbb2499f07u128)*Field::from(0x80000000000000000000000000000000u128)*f(2)+Field::from(0xe8f7aa12e2b4940a3aed2411cb65e11cu128);
    require_eq(note.owner.nullifier_pk(),pool_nk);
    note_hash(note,asset,amount,ring,ring_data)[0]
}
// The pinned SDK's chain over the real notes of a transaction.
fn chain2(h:[Field;2])->Field { poseidon(&[h[0],h[1]]).unwrap() }
#[cfg(not(xark))]
pub fn movement_anchors(inputs:&[Utxo;3],outputs:&[Utxo;4],n_in:usize,n_out:usize,blinding:Field)->[Field;5] {
    let ih:[Field;3]=core::array::from_fn(|i|inputs[i].hash().unwrap());let oh:[Field;4]=core::array::from_fn(|i|outputs[i].hash().unwrap());
    let fold=|h:&[Field]|h[1..].iter().fold(h[0],|c,v|poseidon(&[c,*v]).unwrap());
    [ih[0],ih[1],oh[0],oh[1],poseidon(&[fold(&ih[..n_in]),fold(&oh[..n_out]),f(0),blinding]).unwrap()]
}
fn bind_movement(config:[Field;8],order:[Field;6],old:[Field;4],new:[Field;4],amount:Field,out:Field,change:Field,flags:[Field;9],anchors:[Field;5],inputs:&[Utxo;3],outputs:&[Utxo;4],blinding:Field) {
    let o=flags[0];let b=flags[1];let t=flags[2];let cp=flags[3];let cc=flags[4];let ch=flags[8];let claim=cp+cc;let trade=b+t;let one=f(1);let z=f(0);
    let pool=[config[0],config[1]];let base=[config[2],config[3]];let sol=[z,z];let ring=config[4];
    // The notes are notes of a ring, the base asset is not the quote asset (whose mint is zero), and the private
    // hash is blinded.
    require(ring!=z);
    require(config[2]+config[3]!=z);
    require(blinding!=z);
    // Inputs: the two reserve notes -- at opening, the two notes the creation deposited for the pool address: the
    // whole supply and the one lamport -- then the order: a note of the market that commits to its terms.
    let ih=[pool_note(&inputs[0],pool,base,old[0]+o*f(SUPPLY),ring,z),
            pool_note(&inputs[1],pool,sol,old[1]+old[2]+old[3]+f(DUST),ring,z),
            pool_note(&inputs[2],pool,[t*base[0],t*base[1]],trade*amount,ring,trade*order_hash(order))];
    // Outputs: the two reserve notes, then what is paid, then the change of the buy that completes the curve.
    let paid=note_hash(&outputs[2],[b*base[0],b*base[1]],trade*out+claim*amount,ring,z);
    let rest=note_hash(&outputs[3],sol,change,ring,z);
    let oh=[pool_note(&outputs[0],pool,base,new[0],ring,z),
            pool_note(&outputs[1],pool,sol,new[1]+new[2]+new[3]+f(DUST),ring,z),
            paid[0],rest[0]];
    // A fill pays the address its order names; a claim pays the address the market was opened with.
    require_eq((one-o)*(paid[1]-trade*order[4]-cp*config[7]-cc*config[6]),z);
    require_eq(ch*(rest[1]-order[4]),z);
    for i in 0..2 { require_eq(anchors[i],ih[i]); }
    for i in 0..2 { require_eq(anchors[2+i],oh[i]); }
    let i2=chain2([ih[0],ih[1]]);let o2=chain2([oh[0],oh[1]]);require(i2!=z);require(o2!=z);
    let i3=chain2([i2,ih[2]]);let o3=chain2([o2,oh[2]]);let o4=chain2([o3,oh[3]]);
    require(trade*i3+(one-trade)!=z);require((one-o)*o3+o!=z);require(ch*o4+(one-ch)!=z);
    let ic=trade*i3+(one-trade)*i2;let oc=o*o2+(one-o)*((one-ch)*o3+ch*o4);
    require_eq(anchors[4],poseidon(&[ic,oc,z,blinding]).unwrap());
}

/// The refund relation, for native use only: a test or a client runs both relations from this crate. The circuit
/// tool builds each from its own crate and never sees this line.
#[cfg(not(xark))]
#[path = "../../refund/src/lib.rs"]
pub mod refund;
V49A_RELATION
cat > "$C/refund/src/lib.rs" <<'V49A_REFUND'
//! V49A refund relation: the way out of a market that needs nobody's key. Test keys only; never deploy.
//!
//! An order is a note of the shielded pool that belongs to a market's address and commits, in its ring data, to its
//! terms and to the shielded address to pay. The market relation (circuit/src/lib.rs) fills it. If nobody fills it
//! by its last slot, this relation pays it back: the whole note, in the asset it holds, to the address the order
//! names, and to nobody else. Whoever knows what the order commits to can prove it: its maker always does. No pool
//! key, no state of the market and no reserve note is involved, so a refund does not depend on whoever runs the
//! market, and it cannot touch a reserve: a reserve note carries no ring data, and an order's ring data is a hash.
//!
//! 6 public fields:
//!   pool                 = the market's address (2 limbs)
//!   ring                 = the ring program id as every note of the ring carries it
//!   not_before           = the first slot this refund may land in; the order's last slot is before it
//!   private_tx_hash      = the private hash of the shielded pool transaction: one note spent, one note made
//!   result               = the blinding of the note paid, sealed with the blinding of the order note
//! A program must hold the pool address against the address it signs for, the ring against its own id, not_before
//! against the clock, and the private transaction hash against the shielded pool transaction it lets that address
//! sign.
use xark::{circuit, Field, Private, Public, require_eq};
use spr_circuit::{poseidon, require};
use spr_circuit::protocol::Utxo;

/// "GHOSTORD": the tag of an order's commitment, the one the market relation fills.
pub const ORDER_DOMAIN:u64=0x47484f53544f5244;
/// "GHOSTMKR": the pad of what is paid, the one the market relation seals a fill with.
pub const RESULT_DOMAIN:u64=0x47484f53544d4b52;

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
fn key_limbs(bytes:&[u8;32])->[Field;2] {
    let mut out=[f(0);2];
    for i in 0..16 { out[0]=out[0]*f(256)+Field::from(bytes[15-i]);out[1]=out[1]*f(256)+Field::from(bytes[31-i]); }
    out
}

// order = [side, limit, last slot, nonce, owner hash of the address to pay, hash of its viewing key]. This relation
// reads the last slot and the address. It asks nothing of the side, the limit or the nonce, so that no order a
// maker can write is left without a way back, as long as its last slot is a slot.
#[circuit]
pub fn order_refund(
    pool:Public<[Field;2]>, ring:Public<Field>, not_before:Public<Field>, private_tx_hash:Public<Field>, result:Public<Field>,
    order:Private<[Field;6]>, spent:Private<Utxo>, paid:Private<Utxo>, private_blinding:Private<Field>
) {
    let z=f(0);
    r128(pool[0]);r128(pool[1]);
    // The notes are notes of a ring, and the private hash is blinded.
    require(ring!=z);
    require(private_blinding!=z);
    // The note spent is one of this market's: its address owns it with the public nullifier key Poseidon(0) of the
    // pinned SDK, so only the program address can let it be spent.
    let owner=key_limbs(spent.owner.key().bytes());
    for i in 0..2 { require_eq(owner[i],pool[i]); }
    let pool_nk=Field::from(0x2a09a9fd93c590c26b91effbb2499f07u128)*Field::from(0x80000000000000000000000000000000u128)*f(2)+Field::from(0xe8f7aa12e2b4940a3aed2411cb65e11cu128);
    require_eq(spent.owner.nullifier_pk(),pool_nk);
    require_eq(Field::from(spent.domain),Field::from(Utxo::default().domain));
    require_eq(spent.ring_program_id,ring);
    require_eq(spent.data_hash,z);
    // It is an order: its ring data is the commitment to these terms and this address.
    require_eq(spent.ring_data_hash,poseidon(&[f(ORDER_DOMAIN),order[0],order[1],order[2],order[3],poseidon(&[order[4],order[5]]).unwrap()]).unwrap());
    // It holds something.
    r64(Field::from(spent.amount)-f(1));
    // It has lapsed: its last slot is before the first slot this refund may land in.
    r64(order[2]);r64(not_before);
    r64(not_before-order[2]-f(1));
    // It is paid back whole, in the asset it holds, to the address the order names, as a plain note of the ring.
    require_eq(Field::from(paid.domain),Field::from(Utxo::default().domain));
    require_eq(paid.ring_program_id,ring);
    require_eq(paid.data_hash,z);
    require_eq(paid.ring_data_hash,z);
    let held=key_limbs(&spent.asset);let back=key_limbs(&paid.asset);
    for i in 0..2 { require_eq(back[i],held[i]); }
    require_eq(Field::from(paid.amount),Field::from(spent.amount));
    require_eq(paid.owner.hash().unwrap(),order[4]);
    // Both notes are the ones of the shielded pool transaction with this private hash, and its only ones.
    let ih=spent.hash().unwrap();let oh=paid.hash().unwrap();require(ih!=z);require(oh!=z);
    require_eq(private_tx_hash,poseidon(&[ih,oh,z,private_blinding]).unwrap());
    // Whoever knows the order note can open what was paid.
    require_eq(result,paid.blinding+poseidon(&[f(RESULT_DOMAIN),spent.blinding,private_tx_hash,z]).unwrap());
}
V49A_REFUND
cat > "$C/host/tests/market_door.rs" <<'V49A_HOST_RUST'
//! V49A: the two relations of the market door, held against the launch profile, the order rules and the pinned SDK.
//! Proof feasibility only: there is no GHOST program in this gate, nothing signs for a market's address, no shielded
//! pool proof is made and nothing is settled. Synthetic keys and assets; never deploy.
//!   relations_and_fixtures: three markets, one per fee tier, driven by orders. Every transition is priced here with
//!                           the remainders the relation needs, and then held against the rules as they are stated,
//!                           without the formulas: the output is the largest that does not lower the product the
//!                           price is taken from, the fee the least that is not below the rate, the creator's part
//!                           the largest that is not above its share, a buy pays no more and a sale is paid no less
//!                           than the order's limit, a fill lands no later than the order's last slot, and the buy
//!                           that completes the curve takes the least payment that completes it. Then it becomes
//!                           exact notes of a ring, an SDK transaction whose only signer is the market's address,
//!                           and a relation witness. Two orders nobody fills are paid back through the refund
//!                           relation. Transitions and refunds exactly at a limit are accepted; the witnesses one
//!                           unit further, and every other witness a relation must refuse, are refused at the line
//!                           named for each. Every checkpoint is reopened from its statement and the pool key
//!                           alone, and everything paid is reopened by the one it was paid to and by nobody else.
#![allow(dead_code)]
use ghost_amm_note_binding::{MarketTransitionInputs,state_hash,order_hash,movement_anchors,key_commitment,next_pool_key,checkpoint_pad,result_pad,
    SUPPLY,START_VALUATION,GRADUATION_VALUATION,STEEPNESS,GRADUATION_QUOTE,CREATOR_SHARE,DUST,PRICE_UNIT,ORDER_DOMAIN,CURVE,POOL,OPEN,BUY,SELL,CLAIM_PLATFORM,CLAIM_CREATOR};
use ghost_amm_note_binding::refund::{self,OrderRefundInputs};
use spr_circuit::{Field,SigningPubkey,UtxoOwner,to_bytes,from_bytes};
use spr_circuit::protocol::{Utxo as CircuitNote,UtxoMeta};
use spr_instruction::{derive_output_blinding_seed,derive_private_tx_blinding,derive_transact_output_blinding};
use spr_keypair::{ShieldedKeypair,ShieldedAddress,NullifierKey};
use spr_hasher::{Hasher,Sha256,Poseidon};
use spr_transaction::{Utxo,Data,DataRecord,Mint,WalletUtxo,SppProofOutputUtxo,instructions::transact::ConfidentialTransaction};
use spr_client::Shape;
use solana_address::Address;
use solana_keypair::Keypair;
use std::{collections::HashSet,fs,path::{Path,PathBuf}};

/// The program id the notes of this gate name as their ring: a byte pattern nobody holds a key for. A market's
/// address is a program address of it.
const RING:[u8;32]=[84;32];
const POOL_SEED:&[u8]=b"ghost-v49-market";
/// When the shielded pool transactions of this gate expire (a Unix time; not an order's last slot).
const EXPIRY:u64=1_900_000_000;
/// The three markets of this gate: (label, fee in basis points, base mint). The mints are synthetic addresses.
const MARKETS:[(&str,u64,[u8;32]);3]=[("t300",300,[71;32]),("t200",200,[72;32]),("t400",400,[73;32])];
/// Who there is, each a synthetic key anyone can derive: the creator of the three tokens and the platform, whose
/// shielded addresses the fees are paid to; two traders; and the service, whose viewing key a market's address
/// carries and who would pay for the market's transactions. No relation knows the service.
const ROLES:[(&str,u8);5]=[("creator",171),("platform",172),("alice",173),("bob",174),("service",175)];
const CREATOR:usize=0;const PLATFORM:usize=1;const ALICE:usize=2;const BOB:usize=3;const SERVICE:usize=4;
const SIDE_BUY:u64=1;const SIDE_SELL:u64=2;

fn f(n:u64)->Field{Field::from(n)}
fn limbs(b:&[u8;32])->[Field;2]{[Field::from(u128::from_le_bytes(b[..16].try_into().unwrap())),Field::from(u128::from_le_bytes(b[16..].try_into().unwrap()))]}
fn le(x:Field)->[u8;32]{let mut b=to_bytes(&x);b.reverse();b}
fn hex(b:&[u8])->String{b.iter().map(|x|format!("{x:02x}")).collect()}
fn fe(n:u64)->[u8;32]{let mut b=[0u8;32];b[24..].copy_from_slice(&n.to_be_bytes());b}
fn field(b:&[u8;32])->Field{from_bytes(b).unwrap()}
fn mint_of(base:&[u8;32])->Mint{Mint::new(Address::new_from_array(*base),2)}
/// Salts, seeds, blindings, nonces and pool keys must be unguessable in use. Here they are derived from fixed labels
/// so that every run produces the same fixtures; 31 bytes of SHA-256 are below the field modulus.
fn prf(label:&str,n:u64)->Field{let mut h=Sha256::hashv(&[b"GHOST V49A fixture",label.as_bytes(),&n.to_le_bytes()]).unwrap();h[0]=0;from_bytes(&h).unwrap()}
fn prf64(label:&str,n:u64)->u64{u64::from_be_bytes(to_bytes(&prf(label,n))[24..].try_into().unwrap())}
/// The ring as a note carries it.
fn ring()->Field{field(&spr_transaction::utxo::program_id_proof_input_hash(&Some(Address::new_from_array(RING))).unwrap())}
/// The pool key that opens the checkpoint of state `version` of market `m` (1 is the state after opening). Whoever
/// opens the market chooses the first one. The first move chooses the second, and whoever opened the market cannot
/// compute it; every later one is the successor of the one before.
fn pool_key(m:usize,version:u64)->Field{assert!(version>=1);if version==1{return prf("pool-key-of-the-opening",m as u64)}let mut k=prf("pool-key-of-the-service",m as u64);for _ in 2..version{k=next_pool_key(k);}k}
fn sealed(x:&MarketTransitionInputs)->[Field;7]{[x.new[0],x.new[1],x.new[2],x.new[3],x.salt[1],x.outputs[0].blinding,x.outputs[1].blinding]}
/// What a transition pays, in the clear: amount and blinding of the note paid, amount and blinding of the change.
fn paid(x:&MarketTransitionInputs)->[Field;4]{let (o,trade,claim,ch)=(x.flags[0],x.flags[1]+x.flags[2],x.flags[3]+x.flags[4],x.flags[8]);let moved=f(1)-o;
    [trade*x.delta[0]+claim*x.amount,moved*x.outputs[2].blinding,x.change,ch*x.outputs[3].blinding]}
/// The secret a result is sealed with: the blinding of the order note for a fill, the next pool key for a claim.
fn result_secret(x:&MarketTransitionInputs)->Field{(x.flags[1]+x.flags[2])*x.inputs[2].blinding+(x.flags[3]+x.flags[4])*x.pool_key[1]}
/// The nonce of a checkpoint and of a result is the private transaction hash of its own transition.
fn encrypt(x:&mut MarketTransitionInputs,k:Field,m:[Field;7]){for i in 0..7{x.checkpoint[i]=m[i]+checkpoint_pad(k,x.anchors[4],i as u64);}}
fn seal_result(x:&mut MarketTransitionInputs,secret:Field,m:[Field;4]){let moved=f(1)-x.flags[0];for i in 0..4{x.result[i]=moved*(m[i]+result_pad(secret,x.anchors[4],i as u64));}}
fn seal(x:&mut MarketTransitionInputs,market:usize,version:u64){
    let open=version==0;let kp=if open{f(0)}else{pool_key(market,version)};let kn=pool_key(market,version+1);
    x.pool_key=[kp,kn];x.key=[if open{f(0)}else{key_commitment(kp)},key_commitment(kn)];
}
/// Everything a witness derives from its own private values, computed again: both state hashes, the checkpoint under
/// the next pool key and the result under its secret.
fn rehash(x:&mut MarketTransitionInputs){
    x.prior=state_hash(x.config,x.old,x.phase[0],x.request[0],x.salt[0],x.key[0]);x.successor=state_hash(x.config,x.new,x.phase[1],x.request[0]+f(1),x.salt[1],x.key[1]);
    let k=x.pool_key[1];let m=sealed(x);encrypt(x,k,m);let s=result_secret(x);let m=paid(x);seal_result(x,s,m);
}

/// What an order says: which way, the worst price its maker accepts in lamports for a million tokens, the last slot
/// it may be filled in, a number its maker draws at random, and who is to be paid (a role of this gate).
#[derive(Clone,Copy,Debug,PartialEq)]
struct Order{side:u64,limit:u64,expiry:u64,nonce:u64,who:usize}
impl Order{
    /// The 25 bytes of the terms as V48B FIX1 carried them in an order note: side, then limit, last slot and nonce,
    /// little-endian.
    fn terms(&self)->Vec<u8>{let mut b=vec![u8::try_from(self.side).unwrap()];for n in [self.limit,self.expiry,self.nonce]{b.extend_from_slice(&n.to_le_bytes());}assert_eq!(b.len(),25);b}
    /// The six elements the relations take: the terms and the two halves of the address.
    fn fields(&self,p:&Parties)->[Field;6]{[f(self.side),f(self.limit),f(self.expiry),f(self.nonce),p.owner_hash(self.who),p.viewing_hash(self.who)]}
    /// What the order note commits to as its ring data hash, computed with the SDK's hasher from the shielded
    /// address as the SDK hashes it. The relations compute the same from the six elements.
    fn hash(&self,p:&Parties)->[u8;32]{
        let address=p.party(self.who).address;
        let h=Poseidon::hashv(&[&fe(ORDER_DOMAIN),&fe(self.side),&fe(self.limit),&fe(self.expiry),&fe(self.nonce),&address.address_hash().unwrap()]).unwrap();
        assert_eq!(h,to_bytes(&order_hash(self.fields(p))),"the order commitment of the relation and of the SDK's hasher");h
    }
}

/// One transition in plain numbers: what the relation takes as its private inputs.
#[derive(Clone,Debug)]
struct Row{op:u64,bps:u64,old:[u64;4],new:[u64;4],phase:[u64;2],version:u64,window:[u64;2],amount:u64,change:u64,order:Option<Order>,payee:usize,delta:[u64;4],aux:[u64;3],flags:[u64;9],salt:[u64;2]}
fn wide(v:u64)->u128{u128::from(v)}
fn narrow(v:u128)->u64{u64::try_from(v).unwrap()}
fn ceil_fee(v:u64,bps:u64)->u64{narrow((wide(v)*wide(bps)+9999)/10000)}
fn follow(prev:&Row,op:u64)->Row{
    Row{op,bps:prev.bps,old:prev.new,new:prev.new,phase:[prev.phase[1],prev.phase[1]],version:prev.version+1,window:[prev.window[0]+40,prev.window[1]+40],amount:0,change:0,order:None,payee:0,delta:[0;4],aux:[0;3],flags:[0;9],salt:[prev.salt[1],prev.salt[1]+1]}
}
fn open(market:usize,bps:u64)->Row{
    let s=10_000*(market as u64+1);
    Row{op:OPEN,bps,old:[0;4],new:[SUPPLY,0,0,0],phase:[CURVE,CURVE],version:0,window:[140,172],amount:SUPPLY,change:0,order:None,payee:CREATOR,delta:[0;4],aux:[0;3],flags:[1,0,0,0,0,0,0,0,0],salt:[s+1,s+2]}
}
/// The two sides of the product a state's price is taken from, and the factor a reserve counts with: on the curve
/// STEEPNESS * reserve + its constant, in the pool the reserve itself.
fn sides(base:u64,quote:u64,phase:u64)->(u128,u128,u128){
    if phase==CURVE{(wide(STEEPNESS)*wide(base)+wide(SUPPLY),wide(STEEPNESS)*wide(quote)+wide(GRADUATION_VALUATION),wide(STEEPNESS))}else{(wide(base),wide(quote),1)}
}
/// The quote a buyer pays for the net amount `need` to enter the reserve: the fee is taken from what is paid. The
/// least such payment.
fn gross_for(need:u64,bps:u64)->u64{
    let guess=narrow((wide(need)*10000+wide(10000-bps)-1)/wide(10000-bps));
    (guess.saturating_sub(3)..=guess+3).find(|g|g-ceil_fee(*g,bps)==need).expect("a payment whose net amount is exactly what the curve has left")
}
/// The fill of an order that holds `amount` (lamports for a buy, base units for a sale), priced here: floor price,
/// fee rounded up, the creator's share rounded down. A buy on the curve takes no more of its order than completes
/// the curve. Nothing is refused here: the stated rules and the relation do that.
fn trade(prev:&Row,order:Order,amount:u64)->Row{
    let buy=order.side==SIDE_BUY;let mut r=follow(prev,if buy{BUY}else{SELL});let old=r.old;let pp=u64::from(r.phase[0]==POOL);let bps=r.bps;let (x,y,steps)=sides(old[0],old[1],r.phase[0]);
    let (out,fee,gross,rem,slack,base,quote,change)=if buy{
        let used=if pp==0&&amount-ceil_fee(amount,bps)>=GRADUATION_QUOTE-old[1]{gross_for(GRADUATION_QUOTE-old[1],bps)}else{amount};
        let fee=ceil_fee(used,bps);let net=used-fee;let den=y+steps*wide(net);let n=x*wide(net);
        let q=narrow(n/den);(q,fee,q,narrow(n%den),narrow(wide(fee)*10000-wide(used)*wide(bps)),old[0]-q,old[1]+net,amount-used)
    }else{
        let den=x+steps*wide(amount);let n=y*wide(amount);
        let q=narrow(n/den);let fee=ceil_fee(q,bps);(q-fee,fee,q,narrow(n%den),narrow(wide(fee)*10000-wide(q)*wide(bps)),old[0]+amount,old[1]-q,0)
    };
    let share=wide(fee)*wide(CREATOR_SHARE[0]);let part=narrow(share/wide(CREATOR_SHARE[1]));let grad=u64::from(buy&&pp==0&&quote==GRADUATION_QUOTE);
    r.new=[base,quote,old[2]+fee-part,old[3]+part];r.phase[1]=r.phase[0]+grad;r.amount=amount;r.change=change;r.order=Some(order);r.payee=order.who;r.delta=[out,fee,gross,part];r.aux=[rem,slack,narrow(share%wide(CREATOR_SHARE[1]))];
    r.flags=[0,u64::from(buy),u64::from(!buy),0,0,pp,grad,u64::from(r.version==1),u64::from(change>0)];r
}
fn claim(prev:&Row,platform:bool)->Row{
    let mut r=follow(prev,if platform{CLAIM_PLATFORM}else{CLAIM_CREATOR});let k=if platform{2}else{3};
    r.amount=r.old[k];r.new[k]=0;r.payee=if platform{PLATFORM}else{CREATOR};r.flags=if platform{[0,0,0,1,0,0,0,0,0]}else{[0,0,0,0,1,0,0,0,0]};r.flags[7]=u64::from(r.version==1);r
}
/// The least limit a buy accepts and the greatest a sale accepts: the price it was filled at, rounded to the unit.
fn price_of(r:&Row)->u64{
    let (out,used)=(wide(r.delta[0]),wide(r.amount-r.change));
    if r.op==BUY{narrow((used*wide(PRICE_UNIT)+out-1)/out)}else{narrow(out*wide(PRICE_UNIT)/wide(r.amount))}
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
/// An order's limit is a price in lamports for a million tokens of six decimals.
const STATED_PRICE_UNIT:u128=1_000_000*1_000_000;
/// The two sides of the product the stated curve takes its price from: with k = 420 / 30 - 1, k * base + supply and
/// k * quote + 420 SOL. With nothing raised that price values the supply at 30 SOL. After graduation: the reserves.
fn stated_sides(base:u64,quote:u64,phase:u64)->(u128,u128,u128){
    let k=wide(STATED_END/STATED_START-1);assert_eq!(wide(STATED_END)*wide(STATED_SUPPLY),wide(STATED_START)*(k*wide(STATED_SUPPLY)+wide(STATED_SUPPLY)));
    if phase==CURVE{(k*wide(base)+wide(STATED_SUPPLY),k*wide(quote)+wide(STATED_END),k)}else{(wide(base),wide(quote),1)}
}
/// Whether the stated curve, with `quote` lamports raised, values the supply above 420 SOL.
fn above_the_graduation_valuation(quote:u64)->bool{let (_,y,k)=stated_sides(0,quote,CURVE);y*y>(k+1)*wide(STATED_END)*wide(STATED_END)}
/// The rules of the launch profile and of an order as they are stated, without the formulas the relation and
/// `trade` use. A transition this gate proves must satisfy them.
///   price: the trader gets the most that does not lower the product the price is taken from; one unit more would.
///   fee:   the least amount that is not below the rate of the tier; one lamport less would be below it.
///   split: the creator gets the most that is not above 30% of the fee; one lamport more would be above it.
///   curve: it never values the supply above 420 SOL; the buy that takes it to the last lamport before that ends it.
///   lock:  a reserve changes by a trade and by nothing else.
///   order: it is filled whole, at a price within its limit, no later than its last slot. The buy that ends the
///          curve is the one exception to "whole": it takes the least payment that ends it, and the rest is change.
fn by_the_stated_rules(r:&Row,name:&str){
    let (old,new)=(r.old,r.new);let signed=|v:u128|i128::try_from(v).unwrap();
    assert!(STATED_FEES.contains(&r.bps),"{name}: fee tier");
    match r.op{
        OPEN=>assert_eq!((old,new,r.phase,r.version,r.amount,r.change,r.order),([0;4],[STATED_SUPPLY,0,0,0],[CURVE,CURVE],0,STATED_SUPPLY,0,None),"{name}: a market opens with the whole supply and nothing else"),
        BUY|SELL=>{
            let buy=r.op==BUY;let [out,fee,gross,part]=r.delta;let curve=r.phase[0]==CURVE;assert!(r.phase[0]==CURVE||r.phase[0]==POOL);assert!(r.version>=1,"{name}: a market is opened before it is traded");
            let order=r.order.unwrap_or_else(||panic!("{name}: a trade fills an order"));assert_eq!(order.side,if buy{SIDE_BUY}else{SIDE_SELL},"{name}: the order is of the side that is filled");
            assert!(r.change<r.amount,"{name}: something of the order is used");let used=r.amount-r.change;
            // The product of a state, in the phase the trade starts in. `less` lamports are taken off the quote side
            // to ask what one lamport more to the trader would do.
            let product=|base:u64,quote:u64,less:u64|{let (x,y,steps)=stated_sides(base,quote,r.phase[0]);signed(x).checked_mul(signed(y)-signed(steps)*i128::from(less)).unwrap()};
            let before=product(old[0],old[1],0);
            let taxed=if buy{used}else{gross};assert!(taxed>=1&&fee>=1,"{name}: something is charged");
            assert!(wide(fee)*10000>=wide(taxed)*wide(r.bps)&&wide(fee-1)*10000<wide(taxed)*wide(r.bps),"{name}: the fee is the least amount not below the rate");
            assert!(wide(part)*100<=wide(fee)*wide(STATED_CREATOR_PERCENT)&&wide(part+1)*100>wide(fee)*wide(STATED_CREATOR_PERCENT),"{name}: the creator's part is the most not above its share");
            assert_eq!((new[2],new[3]),(old[2]+(fee-part),old[3]+part),"{name}: the fee is owed to the platform and the creator, and to nobody else");
            assert!(new[0]>=1&&(curve||new[1]>=1),"{name}: a reserve is not emptied");
            if buy{
                assert_eq!((gross,new[0]+out,new[1]),(out,old[0],old[1]+(used-fee)),"{name}: what a buy moves");
                assert!(product(new[0],new[1],0)>=before&&product(new[0]-1,new[1],0)<before,"{name}: a buy pays the most base that does not lower the product");
                assert!(wide(used)*STATED_PRICE_UNIT<=wide(order.limit)*wide(out),"{name}: a buy pays no more than its limit");
            }else{
                assert_eq!((out+fee,new[0],new[1]+gross,r.change),(gross,old[0]+r.amount,old[1],0),"{name}: what a sell moves");
                assert!(product(new[0],new[1],0)>=before&&product(new[0],new[1],1)<before,"{name}: a sell is priced at the most quote that does not lower the product");
                assert!(wide(out)*STATED_PRICE_UNIT>=wide(order.limit)*wide(r.amount),"{name}: a sale is paid no less than its limit");
            }
            assert!(out>=1,"{name}: the trader is paid");
            assert!(r.window[1]<=order.expiry,"{name}: a fill lands no later than the last slot of its order");
            if curve{assert!(!above_the_graduation_valuation(new[1]),"{name}: the curve does not go on past a valuation of 420 SOL");}
            let ends=curve&&buy&&above_the_graduation_valuation(new[1]+1);
            assert_eq!(r.phase[1],if ends{POOL}else{r.phase[0]},"{name}: the phase after");
            // Whole, unless this buy ends the curve; then the least payment that does: one lamport less would
            // leave the curve a lamport short.
            if ends{let short=used-1;assert!(short-narrow((wide(short)*wide(r.bps)+9999)/10000)<used-fee,"{name}: the buy that ends the curve takes the least payment that ends it");}
            else{assert_eq!(r.change,0,"{name}: an order is filled whole");}
        }
        CLAIM_PLATFORM|CLAIM_CREATOR=>{
            let k=if r.op==CLAIM_PLATFORM{2}else{3};assert_eq!(r.payee,if r.op==CLAIM_PLATFORM{PLATFORM}else{CREATOR},"{name}: who a claim pays");
            let mut after=old;after[k]=0;assert!(r.amount>=1);assert_eq!((r.amount,new,r.phase[1],r.change,r.order),(old[k],after,r.phase[0],0,None),"{name}: a claim takes one whole ledger and nothing else");
        }
        _=>unreachable!()
    }
    assert_eq!((r.old[0]==r.new[0]&&r.old[1]==r.new[1]),r.op==CLAIM_PLATFORM||r.op==CLAIM_CREATOR,"{name}: the reserves move with a trade or an opening only");
}

struct Party{address:ShieldedAddress,key:NullifierKey}
struct Parties{actors:Vec<ShieldedKeypair>}
impl Parties{
    fn new()->Self{Parties{actors:ROLES.iter().map(|(_,seed)|ShieldedKeypair::from_keypair(&Keypair::new_from_array([*seed;32])).unwrap()).collect()}}
    fn address(&self,i:usize)->Address{self.actors[i].shielded_address().unwrap().solana_address().unwrap()}
    fn party(&self,i:usize)->Party{let k=&self.actors[i];Party{address:k.shielded_address().unwrap(),key:NullifierKey::from_secret(*k.nullifier_key.secret())}}
    /// The two halves of a shielded address as the SDK hashes it: the owner (signing key and nullifier key) and the
    /// viewing key.
    fn owner_hash(&self,i:usize)->Field{field(&self.party(i).address.owner_hash().unwrap())}
    fn viewing_hash(&self,i:usize)->Field{let a=self.party(i).address;let h=spr_circuit::hash_bytes(a.viewing_pubkey.as_bytes()).unwrap();
        assert_eq!(Poseidon::hashv(&[&to_bytes(&self.owner_hash(i)),&to_bytes(&h)]).unwrap(),a.address_hash().unwrap(),"the two halves of a shielded address");h}
}
/// A market's address and the party that owns its notes. The nullifier secret is the public constant zero, so only
/// a signature of the program address could authorize a spend. Its viewing key is the service's: what is sent to a
/// market is encrypted to it. The relations know neither that key nor the service.
struct Pool{address:Address,party:Party,base:[u8;32],bps:u64,index:usize}
fn pool_of(index:usize,p:&Parties)->Pool{
    let (_,bps,base)=MARKETS[index];
    let (address,_)=Address::find_program_address(&[POOL_SEED,&base],&Address::new_from_array(RING));
    let key=NullifierKey::from_secret([0;31]);assert_eq!(key.pubkey().unwrap(),spr_interface::ZERO_NULLIFIER_PUBKEY);
    let party=Party{address:ShieldedAddress::for_pda(&address,key.pubkey().unwrap(),p.party(SERVICE).address.viewing_pubkey),key};assert_eq!(party.address.solana_address().unwrap(),address);
    Pool{address,party,base,bps,index}
}
/// A note of the ring: it carries the ring's program id, and its commitment differs from the default-ring note with
/// the same opening. An order note also commits to its order as ring data, and is another note again.
fn note(owner:&ShieldedAddress,key:&NullifierKey,mint:Mint,amount:u64,index:u64,blinding:[u8;32],order:Option<(&Order,&Parties)>)->WalletUtxo{
    assert_eq!(key.pubkey().unwrap(),owner.nullifier_pubkey);
    let (data,ring_data)=match order{Some((o,p))=>(Data::new(vec![DataRecord::RingData(o.terms())]),o.hash(p)),None=>(Data::default(),[0;32])};
    let utxo=Utxo{owner:owner.signing_pubkey,asset:mint,amount,blinding,ring_program_id:Some(Address::new_from_array(RING)),data};
    let hash=utxo.hash(&owner.nullifier_pubkey,&[0;32],&ring_data,0).unwrap();
    let plain=Utxo{ring_program_id:None,data:Data::default(),..utxo.clone()}.hash(&owner.nullifier_pubkey,&[0;32],&[0;32],0).unwrap();assert_ne!(hash,plain,"a ring note is not the default-ring note with the same opening");
    if order.is_some(){assert_ne!(hash,utxo.hash(&owner.nullifier_pubkey,&[0;32],&[0;32],0).unwrap(),"an order note is not the plain ring note with the same opening");}
    let nullifier=key.nullifier(&hash,&blinding).unwrap();assert_ne!(nullifier,[0;32]);
    WalletUtxo{utxo,nullifier_pubkey:owner.nullifier_pubkey,utxo_hash:hash,nullifier,tx_viewing_key:None,data_hash:None,ring_data_hash:order.map(|(o,p)|o.hash(p)),tree_id:0,leaf_index:index,latest_tree_id:None,slot:0,tx_signature:Default::default(),slot_index:0}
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
/// One real output of a shielded pool transaction: who owns it, which asset and how much.
struct Out<'a>{to:&'a Party,asset:Mint,amount:u64}
/// The SDK transaction of a ring: the given notes in, the given outputs in this order, compact padding to the
/// proof shape. `sender` lends its address to the padding. Returns the opened real outputs, the private transaction
/// hash, its blinding and the Solana signers the shielded pool would ask for.
fn transaction(inputs:&[WalletUtxo],outs:&[Out],shape:(usize,usize),seed:u64,next_index:u64,sender:&ShieldedAddress,viewer:&ShieldedKeypair,payer:Address)->(Vec<WalletUtxo>,[u8;32],Field,Vec<Address>){
    let ring=Address::new_from_array(RING);let first=inputs[0].nullifier;assert!(inputs.len()<=shape.0&&outs.len()<=shape.1);
    let seed=to_bytes(&prf("transaction-seed",seed));let output_seed=derive_output_blinding_seed(&first,&seed).unwrap();let private_blinding=field(&derive_private_tx_blinding(&first,&seed).unwrap());
    let mut tx=ConfidentialTransaction::new_compact_with_ring(inputs.to_vec(),payer,ring).unwrap().with_blinding_seed(seed).unwrap().with_output_tree_id(0).unwrap();
    let mut opened=Vec::new();
    for (i,o) in outs.iter().enumerate(){
        tx.add_output_utxo(SppProofOutputUtxo::new(o.asset,o.amount,o.to.address).unwrap().with_ring_program_id(ring)).unwrap();
        opened.push(note(&o.to.address,&o.to.key,o.asset,o.amount,next_index+i as u64,derive_transact_output_blinding(&first,&output_seed,i as u32).unwrap(),None));
    }
    tx.pad_utxos_with_empty_outputs(Shape::new(shape.0,shape.1),sender).unwrap();
    let finalized=tx.finalize(sender).unwrap().with_expiry_unix_ts(EXPIRY);
    assert_eq!(finalized.output_utxos().len(),shape.1);
    for (i,n) in opened.iter().enumerate(){assert_eq!(finalized.output_utxos()[i].hash(0).unwrap(),n.utxo_hash,"SDK output opening {i}");}
    for o in &finalized.output_utxos()[outs.len()..]{assert!(o.is_dummy()&&o.compact);}
    let hash=finalized.padding_independent_private_tx_hash().unwrap();
    let vk=viewer.get_transaction_viewing_key(&first).unwrap();let proof_inputs=finalized.encrypt_with_viewing_key(&vk).unwrap();
    assert_eq!(proof_inputs.padding_independent_private_tx_hash().unwrap(),hash);
    let signers=proof_inputs.owner_signer_pubkeys().unwrap();
    (opened,hash,private_blinding,signers)
}
fn config_of(p:&Parties,pool:&Pool)->[Field;8]{
    let pl=limbs(pool.address.as_array());let ml=limbs(&pool.base);
    [pl[0],pl[1],ml[0],ml[1],ring(),f(pool.bps),p.owner_hash(CREATOR),p.owner_hash(PLATFORM)]
}
/// Real inputs, real outputs and the proof shape of a transition. The shapes are the ones V48B FIX1 proved on the
/// ring rails: three notes in and up to four out for a fill, two in and up to four out for everything else.
fn shape_of(row:&Row)->(usize,usize,(usize,usize)){match row.op{OPEN=>(2,2,(2,4)),BUY=>(3,if row.change>0{4}else{3},(3,4)),SELL=>(3,3,(3,4)),_=>(2,3,(2,4))}}
/// Owner, asset and amount of the real outputs of a transition, in the relation's order.
fn outputs_of<'a>(row:&Row,pool:&'a Pool,payee:&'a Party)->Vec<Out<'a>>{
    let mint=mint_of(&pool.base);let mut v=vec![Out{to:&pool.party,asset:mint,amount:row.new[0]},Out{to:&pool.party,asset:Mint::SOL,amount:row.new[1]+row.new[2]+row.new[3]+DUST}];
    match row.op{
        OPEN=>{}
        BUY=>{v.push(Out{to:payee,asset:mint,amount:row.delta[0]});if row.change>0{v.push(Out{to:payee,asset:Mint::SOL,amount:row.change});}}
        SELL=>v.push(Out{to:payee,asset:Mint::SOL,amount:row.delta[0]}),
        _=>v.push(Out{to:payee,asset:Mint::SOL,amount:row.amount})
    }
    v
}
/// The relation witness of one transition, bound to that exact SDK transaction. Every note a market's transaction
/// spends is the market's, so its address is the only signer the shielded pool asks for. The service would pay.
fn build(row:&Row,inputs:&[WalletUtxo],p:&Parties,pool:&Pool,seed:u64,next_index:u64)->(MarketTransitionInputs,Vec<WalletUtxo>){
    let payee=p.party(row.payee);let (n_in,n_out,shape)=shape_of(row);assert_eq!(inputs.len(),n_in);
    let outs=outputs_of(row,pool,&payee);assert_eq!(outs.len(),n_out);
    let (opened,hash,private_blinding,signers)=transaction(inputs,&outs,shape,seed,next_index,&pool.party.address,&p.actors[SERVICE],p.address(SERVICE));
    assert_eq!(signers,vec![pool.address],"owner signers");
    let input_notes:[CircuitNote;3]=std::array::from_fn(|i|if i<n_in{circuit_note(&inputs[i],&pool.party.address)}else{placeholder(&pool.party.address)});
    let output_notes:[CircuitNote;4]=std::array::from_fn(|i|if i<2{circuit_note(&opened[i],&pool.party.address)}else if i<n_out{circuit_note(&opened[i],&payee.address)}else{placeholder(&payee.address)});
    let anchors=movement_anchors(&input_notes,&output_notes,n_in,n_out,private_blinding);
    assert_eq!(to_bytes(&anchors[4]),hash,"relation anchor and SDK private transaction hash");
    let mut x=MarketTransitionInputs{config:config_of(p,pool),prior:f(0),successor:f(0),phase:row.phase.map(f),request:[f(row.version),f(row.window[0]),f(row.window[1])],anchors,key:[f(0);2],checkpoint:[f(0);7],result:[f(0);4],
        old:row.old.map(f),new:row.new.map(f),amount:f(row.amount),change:f(row.change),order:row.order.map(|o|o.fields(p)).unwrap_or([f(0);6]),delta:row.delta.map(f),aux:row.aux.map(f),flags:row.flags.map(f),
        salt:[prf("state-salt",row.salt[0]),prf("state-salt",row.salt[1])],pool_key:[f(0);2],inputs:input_notes,outputs:output_notes,private_blinding};
    seal(&mut x,pool.index,row.version);rehash(&mut x);
    (x,opened)
}
/// The witness of a refund, bound to the SDK transaction its maker would build: one note of the market in, one note
/// of hers out. She lends her address to the padding and pays; the market's address is still the only signer the
/// shielded pool asks for, which is why a refund needs the program and this proof, and nothing else.
fn refund_of(order:&Order,spent:&WalletUtxo,p:&Parties,pool:&Pool,not_before:u64,seed:u64,next_index:u64)->(OrderRefundInputs,WalletUtxo){
    let maker=p.party(order.who);
    let (opened,hash,private_blinding,signers)=transaction(std::slice::from_ref(spent),&[Out{to:&maker,asset:spent.utxo.asset,amount:spent.utxo.amount}],(1,2),seed,next_index,&maker.address,&p.actors[order.who],p.address(order.who));
    assert_eq!(signers,vec![pool.address],"owner signers of a refund");
    let s=circuit_note(spent,&pool.party.address);let o=circuit_note(&opened[0],&maker.address);let tx=field(&hash);
    let x=OrderRefundInputs{pool:limbs(pool.address.as_array()),ring:ring(),not_before:f(not_before),private_tx_hash:tx,result:o.blinding+result_pad(s.blinding,tx,0),order:order.fields(p),spent:s,paid:o,private_blinding};
    (x,opened.into_iter().next().unwrap())
}
struct Op{name:String,market:usize,row:Row,seed:u64,inputs:Vec<WalletUtxo>,opened:Vec<WalletUtxo>,app:MarketTransitionInputs,next_index:u64}
struct Refund{name:String,market:usize,order:Order,spent:WalletUtxo,opened:WalletUtxo,not_before:u64,seed:u64,app:OrderRefundInputs,next_index:u64}
struct Plan{ops:Vec<Op>,refunds:Vec<Refund>,funded:Vec<WalletUtxo>,leaves:u64}
/// What a market does next: a transition, or an order that nobody fills and that is paid back (its name, the order,
/// what it holds in lamports or in base units, and the first slot the refund may land in).
enum Step{Move(String,Row),Lapse(String,Order,u64,u64)}
/// Everything that is fixed before any proof exists: per market, the notes its creation deposits, its orders, its
/// transitions, chained, and its refunds. Leaves are numbered in the order a ledger would append them: an order
/// note when it is made, by either of the two ways V48B FIX1 measured, then the outputs of what spends it.
fn plan(p:&Parties)->Plan{
    let mut ops:Vec<Op>=Vec::new();let mut refunds:Vec<Refund>=Vec::new();let mut funded:Vec<WalletUtxo>=Vec::new();let mut next=0u64;let mut made=0u64;
    for (m,(label,bps,_)) in MARKETS.iter().enumerate(){
        let pool=pool_of(m,p);let mint=mint_of(&pool.base);
        // Creation: the whole supply and one lamport, deposited for the market's address.
        let supply=note(&pool.party.address,&pool.party.key,mint,SUPPLY,next,to_bytes(&prf("creation-blinding",2*m as u64)),None);
        let dust=note(&pool.party.address,&pool.party.key,Mint::SOL,DUST,next+1,to_bytes(&prf("creation-blinding",2*m as u64+1)),None);next+=2;
        let mut nonce=0u64;let mut order=|side:u64,limit:u64,expiry:u64,who:usize|{nonce+=1;Order{side,limit,expiry,nonce:prf64("order-nonce",1000*m as u64+nonce),who}};
        let mut steps:Vec<Step>=Vec::new();
        let o=open(m,*bps);steps.push(Step::Move("open".into(),o.clone()));
        if m==0{
            // alice buys for one SOL, at no more than exactly the price the curve asks, with an order whose last slot
            // is the last slot of the window it is filled in.
            let probe=trade(&o,any(SIDE_BUY,ALICE),1_000_000_000);
            let r1=trade(&o,order(SIDE_BUY,price_of(&probe),probe.window[1],ALICE),1_000_000_000);assert_eq!(r1.delta,probe.delta);steps.push(Step::Move("buy_a".into(),r1.clone()));
            // bob buys for two and a half SOL at up to 50 lamports a token.
            let r2=trade(&r1,order(SIDE_BUY,50*1_000_000,1_000,BOB),2_500_000_000);steps.push(Step::Move("buy_b".into(),r2.clone()));
            // alice sells everything the first buy paid her, for no less than exactly the price the curve pays.
            let probe=trade(&r2,any(SIDE_SELL,ALICE),r1.delta[0]);
            let r3=trade(&r2,order(SIDE_SELL,price_of(&probe),1_000,ALICE),r1.delta[0]);assert_eq!(r3.delta,probe.delta);steps.push(Step::Move("sell_a".into(),r3.clone()));
            let r4=claim(&r3,false);steps.push(Step::Move("claim_creator".into(),r4.clone()));
            // alice asks for tokens at a lamport for a million of them. Nobody sells at that price: the order lapses
            // after slot 330 and is paid back in the first slot after it.
            steps.push(Step::Lapse("refund_buy".into(),order(SIDE_BUY,1,330,ALICE),500_000_000,331));
            // bob's order holds three SOL more than the curve has left: the market graduates with this buy, and the
            // three SOL go back to him.
            let room=gross_for(GRADUATION_QUOTE-r4.new[1],*bps);
            let r5=trade(&r4,order(SIDE_BUY,500*1_000_000,1_000,BOB),room+3_000_000_000);assert_eq!((r5.new[1],r5.phase,r5.flags[6],r5.change),(GRADUATION_QUOTE,[CURVE,POOL],1,3_000_000_000));steps.push(Step::Move("buy_to_graduation".into(),r5.clone()));
            // The pool goes on with what it holds: alice buys for five SOL at the plain price of the two reserves.
            let r6=trade(&r5,order(SIDE_BUY,1_000*1_000_000,1_000,ALICE),5_000_000_000);assert_eq!((r6.phase,r6.flags[5],r6.change),([POOL,POOL],1,0));steps.push(Step::Move("pool_buy".into(),r6.clone()));
            // bob sells what his first buy paid him, at any price.
            let r7=trade(&r6,order(SIDE_SELL,0,1_000,BOB),r2.delta[0]);steps.push(Step::Move("pool_sell".into(),r7.clone()));
            let r8=claim(&r7,true);steps.push(Step::Move("claim_platform".into(),r8.clone()));
            let r9=claim(&r8,false);assert!(r9.amount>0);steps.push(Step::Move("claim_creator_again".into(),r9));
            // alice offers what the pool sold her at a whole SOL a token. Nobody pays that: the order lapses after
            // slot 600 and the tokens go back to her.
            steps.push(Step::Lapse("refund_sell".into(),order(SIDE_SELL,1_000_000_000*1_000_000,600,ALICE),r6.delta[0],601));
        }else{
            // One buy whose amount after the fee is 28 SOL -- it buys exactly half the supply -- and the sale of all of
            // it: the curve pays back the whole quote it took, and the reserve is empty again.
            let r1=trade(&o,order(SIDE_BUY,100*1_000_000,1_000,BOB),gross_for(28_000_000_000,*bps));assert_eq!((r1.new[1],r1.delta[0],r1.aux[0],r1.change),(28_000_000_000,SUPPLY/2,0,0));steps.push(Step::Move("buy".into(),r1.clone()));
            let r2=trade(&r1,order(SIDE_SELL,1,1_000,BOB),r1.delta[0]);assert_eq!((r2.new[0],r2.new[1],r2.delta[2],r2.aux[0]),(SUPPLY,0,28_000_000_000,0),"the whole quote reserve leaves with the last sell");steps.push(Step::Move("sell_all".into(),r2));
        }
        let first=ops.len();let mut k=0u64;
        for step in steps{
            match step{
                Step::Move(name,row)=>{
                    let full=format!("{label}_{name}");by_the_stated_rules(&row,&full);
                    let mut inputs=if row.op==OPEN{vec![supply.clone(),dust.clone()]}else{let prev=&ops[ops.len()-1];vec![prev.opened[0].clone(),prev.opened[1].clone()]};
                    if let Some(order)=&row.order{
                        // What a seller offers she was paid by an earlier buy of this market.
                        if row.op==SELL{assert!(ops[first..].iter().any(|o|o.row.op==BUY&&o.row.payee==order.who&&o.row.delta[0]==row.amount),"{full}: the buy that paid what is sold");}
                        inputs.push(note(&pool.party.address,&pool.party.key,if row.op==BUY{Mint::SOL}else{mint},row.amount,next,to_bytes(&prf("order-blinding",made)),Some((order,p))));next+=1;made+=1;
                    }
                    let seed=49_100+100*m as u64+k;k+=1;let (app,opened)=build(&row,&inputs,p,&pool,seed,next);
                    if row.op!=OPEN{let prev=&ops[ops.len()-1];assert_eq!(prev.app.successor,app.prior,"{full}: chained state");assert_eq!(prev.app.anchors[2..4],app.anchors[..2],"{full}: chained reserve notes");assert_eq!(prev.app.key[1],app.key[0],"{full}: chained key");assert_eq!(prev.row.new,row.old,"{full}: chained numbers");}
                    ops.push(Op{name:full,market:m,row,seed,inputs,opened:opened.clone(),app,next_index:next});next+=opened.len() as u64;
                }
                Step::Lapse(name,order,amount,not_before)=>{
                    let full=format!("{label}_{name}");
                    let spent=note(&pool.party.address,&pool.party.key,if order.side==SIDE_BUY{Mint::SOL}else{mint},amount,next,to_bytes(&prf("order-blinding",made)),Some((&order,p)));next+=1;made+=1;
                    let seed=49_900+10*m as u64+refunds.len() as u64;let (app,opened)=refund_of(&order,&spent,p,&pool,not_before,seed,next);
                    refunds.push(Refund{name:full,market:m,order,spent,opened,not_before,seed,app,next_index:next});next+=1;
                }
            }
        }
        funded.push(supply);funded.push(dust);
    }
    let all:Vec<[u8;32]>=funded.iter().map(|n|n.utxo_hash).chain(ops.iter().flat_map(|o|o.inputs.iter().skip(2).chain(o.opened.iter())).map(|n|n.utxo_hash)).chain(refunds.iter().flat_map(|r|[r.spent.utxo_hash,r.opened.utxo_hash])).collect();
    assert_eq!(all.iter().collect::<HashSet<_>>().len(),all.len(),"a commitment is made once");assert_eq!(all.len() as u64,next,"every leaf is one of these notes");
    let spent:Vec<[u8;32]>=ops.iter().flat_map(|o|o.inputs.iter()).map(|n|n.nullifier).chain(refunds.iter().map(|r|r.spent.nullifier)).collect();assert_eq!(spent.iter().collect::<HashSet<_>>().len(),spent.len(),"a note is spent once");
    Plan{ops,refunds,funded,leaves:next}
}

fn statement(x:&MarketTransitionInputs)->Vec<u8>{x.config.into_iter().chain([x.prior,x.successor]).chain(x.phase).chain(x.request).chain(x.anchors).chain(x.key).chain(x.checkpoint).chain(x.result).flat_map(le).collect()}
fn refund_statement(x:&OrderRefundInputs)->Vec<u8>{x.pool.into_iter().chain([x.ring,x.not_before,x.private_tx_hash,x.result]).flat_map(le).collect()}
const FIELDS:usize=33;const REFUND_FIELDS:usize=6;
fn write_fixture(root:&Path,name:&str,x:&MarketTransitionInputs){let p=statement(x);assert_eq!(p.len(),FIELDS*32);fs::write(root.join(format!("{name}.json")),x.to_json().unwrap()).unwrap();fs::write(root.join(format!("{name}.public.le")),p).unwrap();}
fn write_refund(root:&Path,name:&str,x:&OrderRefundInputs){let p=refund_statement(x);assert_eq!(p.len(),REFUND_FIELDS*32);fs::write(root.join(format!("{name}.json")),x.to_json().unwrap()).unwrap();fs::write(root.join(format!("{name}.public.le")),p).unwrap();}
/// The relations themselves, evaluated natively over these inputs: the same functions `xark build` compiles. Each
/// panics on the first unsatisfied constraint and names its line. The Groth16 prover remains the authority; this is
/// an early, readable check.
fn relation(x:&MarketTransitionInputs){
    ghost_amm_note_binding::__market_transition_entry(x.config,x.prior,x.successor,x.phase,x.request,x.anchors,x.key,x.checkpoint,x.result,x.old,x.new,x.amount,x.change,x.order,x.delta,x.aux,x.flags,x.salt,x.pool_key,x.inputs.clone(),x.outputs.clone(),x.private_blinding);
}
fn refund_relation(x:&OrderRefundInputs){refund::__order_refund_entry(x.pool,x.ring,x.not_before,x.private_tx_hash,x.result,x.order,x.spent.clone(),x.paid.clone(),x.private_blinding);}
fn refused(x:&MarketTransitionInputs)->bool{std::panic::catch_unwind(std::panic::AssertUnwindSafe(||relation(x))).is_err()}
fn refund_refused(x:&OrderRefundInputs)->bool{std::panic::catch_unwind(std::panic::AssertUnwindSafe(||refund_relation(x))).is_err()}

/// A field element of a statement, and the plaintext of a checkpoint under a pool key.
fn fe_of(public:&[u8],i:usize)->Field{let mut b:[u8;32]=public[32*i..32*i+32].try_into().unwrap();b.reverse();from_bytes(&b).unwrap()}
const AT_PRIOR:usize=8;const AT_SUCCESSOR:usize=9;const AT_PHASE:usize=10;const AT_VERSION:usize=12;const AT_ANCHORS:usize=15;const AT_TX:usize=19;const AT_KEY:usize=20;const AT_CHECKPOINT:usize=22;const AT_RESULT:usize=29;
fn decrypt(public:&[u8],k:Field)->[Field;7]{std::array::from_fn(|i|fe_of(public,AT_CHECKPOINT+i)-checkpoint_pad(k,fe_of(public,AT_TX),i as u64))}
fn small(v:&Field)->Option<u64>{let b=to_bytes(v);if b[..24].iter().any(|z|*z!=0){None}else{Some(u64::from_be_bytes(b[24..].try_into().unwrap()))}}
/// Accepts decrypted elements only if they reproduce what the statement proves: the successor state hash (which
/// contains the commitment of the key that opens it) and both reserve anchors. Returns the reserves and ledgers,
/// the state salt and the two reserve notes ready to spend.
fn opens(public:&[u8],m:[Field;7],pool:&Pool,first_leaf:u64)->Option<([u64;4],Field,Vec<WalletUtxo>)>{
    let x=[small(&m[0])?,small(&m[1])?,small(&m[2])?,small(&m[3])?];
    let config:[Field;8]=std::array::from_fn(|i|fe_of(public,i));
    if state_hash(config,x.map(f),fe_of(public,AT_PHASE+1),fe_of(public,AT_VERSION)+f(1),m[4],fe_of(public,AT_KEY+1))!=fe_of(public,AT_SUCCESSOR){return None}
    let quote=x[1].checked_add(x[2])?.checked_add(x[3])?.checked_add(DUST)?;
    let notes:Vec<WalletUtxo>=(0..2).map(|j|note(&pool.party.address,&pool.party.key,if j==0{mint_of(&pool.base)}else{Mint::SOL},if j==0{x[0]}else{quote},first_leaf+j as u64,to_bytes(&m[5+j]),None)).collect();
    if notes[0].utxo_hash!=to_bytes(&fe_of(public,AT_ANCHORS+2))||notes[1].utxo_hash!=to_bytes(&fe_of(public,AT_ANCHORS+3)){return None}
    Some((x,m[4],notes))
}
/// Cold start: the statement names the commitment of the key that opens it. A key that does not match is refused
/// before anything is decrypted.
fn reopen(public:&[u8],k:Field,pool:&Pool,first_leaf:u64)->Option<([u64;4],Field,Vec<WalletUtxo>)>{
    if key_commitment(k)!=fe_of(public,AT_KEY+1){return None}
    opens(public,decrypt(public,k),pool,first_leaf)
}
/// What a statement's result opens to under a secret: the note paid and the change, as notes of `to` ready to
/// spend, if they are the outputs the ledger shows at `leaf` and after it. A wrong secret gives amounts that are no
/// amounts or notes that are not there.
fn paid_notes(public:&[u8],secret:Field,to:&Party,asset:Mint,outputs:&[[u8;32]],leaf:u64)->Option<Vec<WalletUtxo>>{
    let m:[Field;4]=std::array::from_fn(|i|fe_of(public,AT_RESULT+i)-result_pad(secret,fe_of(public,AT_TX),i as u64));
    let (amount,change)=(small(&m[0])?,small(&m[2])?);if amount==0{return None}
    let mut notes=vec![note(&to.address,&to.key,asset,amount,leaf,to_bytes(&m[1]),None)];
    if change>0{notes.push(note(&to.address,&to.key,Mint::SOL,change,leaf+1,to_bytes(&m[3]),None));}else if m[3]!=f(0){return None}
    if notes.len()!=outputs.len()||notes.iter().zip(outputs).any(|(n,h)|n.utxo_hash!=*h){return None}
    Some(notes)
}

/// The remainders and the fee slack that a witness's own numbers imply, computed in the field. For an accepted
/// transition they are the ones it carries; for a bent one they come out negative or too large, and the relation
/// must refuse them as such.
fn matched(x:&mut MarketTransitionInputs){
    let (b,t,pp)=(x.flags[1],x.flags[2],x.flags[5]);let trade=b+t;let curve=trade*(f(1)-pp);let steps=f(1)+curve*f(STEEPNESS-1);
    let xs=steps*x.old[0]+curve*f(SUPPLY);let ys=steps*x.old[1]+curve*f(GRADUATION_VALUATION);
    let (fee,gross,part)=(x.delta[1],x.delta[2],x.delta[3]);let used=x.amount-x.change;let net=used-fee;
    let den=b*(ys+steps*net)+t*(xs+steps*x.amount);let numerator=b*xs*net+t*ys*x.amount;
    x.aux=[trade*(numerator-den*gross),trade*(fee*f(10000)-(b*used+t*gross)*x.config[5]),trade*(fee*f(CREATOR_SHARE[0])-f(CREATOR_SHARE[1])*part)];
}
/// Anchors and private transaction hash over the notes of a witness as they are, in the shape its flags say.
fn anchors_of(x:&MarketTransitionInputs)->[Field;5]{
    let n_in=if x.flags[1]+x.flags[2]==f(0){2}else{3};let n_out=if x.flags[0]==f(1){2}else if x.flags[8]==f(1){4}else{3};
    movement_anchors(&x.inputs,&x.outputs,n_in,n_out,x.private_blinding)
}
/// How a bent trade is priced: by the rule of the phase it starts in, by the rule of the other phase, or by the curve
/// of the superseded V47A profile (a virtual quote of 3.5 SOL and nothing on the base side).
#[derive(Clone,Copy,PartialEq)]
enum Pricing{OfItsPhase,OfTheOtherPhase,Superseded}
/// A fill priced off the rules by a unit: the fee, the gross output or the creator's part is moved, and everything
/// that follows from it is computed from the moved value. Its price remainder is the one of the division it made.
/// It uses the whole order, whatever the curve has left.
fn bent_trade(prev:&Row,order:Order,amount:u64,fee_shift:i64,gross_shift:i64,part_shift:i64)->Row{bent(prev,order,amount,fee_shift,gross_shift,part_shift,Pricing::OfItsPhase)}
fn bent(prev:&Row,order:Order,amount:u64,fee_shift:i64,gross_shift:i64,part_shift:i64,pricing:Pricing)->Row{
    let buy=order.side==SIDE_BUY;let mut r=follow(prev,if buy{BUY}else{SELL});let old=r.old;let pp=u64::from(r.phase[0]==POOL);let bps=r.bps;
    let (x,y,steps)=match pricing{Pricing::OfItsPhase=>sides(old[0],old[1],r.phase[0]),Pricing::OfTheOtherPhase=>sides(old[0],old[1],POOL-r.phase[0]),Pricing::Superseded=>(wide(old[0]),wide(old[1])+3_500_000_000,1)};
    let (out,fee,gross,rem,base,quote)=if buy{
        let fee=ceil_fee(amount,bps).wrapping_add_signed(fee_shift);let net=amount.wrapping_sub(fee);let den=y+steps*wide(net);let n=x*wide(net);
        let q=narrow(n/den).wrapping_add_signed(gross_shift);(q,fee,q,(n%den) as u64,old[0].wrapping_sub(q),old[1].wrapping_add(net))
    }else{
        let den=x+steps*wide(amount);let n=y*wide(amount);let q=narrow(n/den).wrapping_add_signed(gross_shift);
        let fee=ceil_fee(q,bps).wrapping_add_signed(fee_shift);(q.wrapping_sub(fee),fee,q,(n%den) as u64,old[0].wrapping_add(amount),old[1].wrapping_sub(q))
    };
    let part=narrow(wide(fee)*wide(CREATOR_SHARE[0])/wide(CREATOR_SHARE[1])).wrapping_add_signed(part_shift);let grad=u64::from(buy&&pp==0&&quote==GRADUATION_QUOTE);
    r.new=[base,quote,old[2].wrapping_add(fee).wrapping_sub(part),old[3].wrapping_add(part)];r.phase[1]=r.phase[0]+grad;r.amount=amount;r.order=Some(order);r.payee=order.who;r.delta=[out,fee,gross,part];r.aux[0]=rem;
    r.flags=[0,u64::from(buy),u64::from(!buy),0,0,pp,grad,u64::from(r.version==1),0];r
}

/// The notes of a transition with the numbers of another row for the same version: every amount follows the row,
/// the order note commits to the row's order, the remainders are the ones those numbers imply, and anchors, hashes,
/// checkpoint and result are computed again. The row may start from another state than the transition did: that
/// state is then what the witness claims as its prior.
fn renumbered(o:&Op,r:&Row,p:&Parties)->MarketTransitionInputs{
    assert_eq!((r.op,r.version),(o.row.op,o.row.version));let mut x=o.app.clone();
    x.old=r.old.map(f);x.inputs[0].amount=r.old[0];x.inputs[1].amount=r.old[1].wrapping_add(r.old[2]).wrapping_add(r.old[3]).wrapping_add(DUST);x.new=r.new.map(f);x.amount=f(r.amount);x.change=f(r.change);x.delta=r.delta.map(f);x.flags=r.flags.map(f);x.phase=r.phase.map(f);
    x.outputs[0].amount=r.new[0];x.outputs[1].amount=r.new[1].wrapping_add(r.new[2]).wrapping_add(r.new[3]).wrapping_add(DUST);
    if r.op==BUY||r.op==SELL{
        let order=r.order.unwrap();assert_eq!(order.who,o.row.payee,"the notes of {} are paid to another role",o.name);
        x.order=order.fields(p);x.inputs[2].ring_data_hash=order_hash(x.order);x.inputs[2].amount=r.amount;x.outputs[2].amount=r.delta[0];x.outputs[3].amount=r.change;
    }else{x.outputs[2].amount=r.amount;}
    matched(&mut x);x.anchors=anchors_of(&x);rehash(&mut x);x
}
/// The least number of base units whose sale from the state after `prev` is priced at `gross` lamports.
fn units_priced_at(prev:&Row,gross:u64)->u64{
    let (x,y,steps)=sides(prev.new[0],prev.new[1],prev.phase[1]);
    (1..10_000_000u64).find(|k|y*wide(*k)/(x+steps*wide(*k))==wide(gross)).expect("a small sale at that price")
}
/// What must be paid before the last buy of the curve for the reserve to end `short` lamports under graduation.
fn payment_short_of_graduation(before:&Row,short:u64)->u64{gross_for(GRADUATION_QUOTE-before.new[1]-short,before.bps)}
/// The state after `prev` with other numbers: a state no market of this gate reaches. A witness built on it claims
/// it as its prior, and nothing else is assumed of it.
fn state_of(prev:&Row,phase:u64,x:[u64;4])->Row{let mut r=prev.clone();r.new=x;r.phase[1]=phase;r}
/// An order of a role at any price, good for any slot.
fn any(side:u64,who:usize)->Order{Order{side,limit:if side==SIDE_BUY{u64::MAX}else{0},expiry:u64::MAX,nonce:7,who}}

/// Transitions exactly at the edge of a rule: the relation must accept each, and `negatives` holds its neighbour
/// one unit further, which it must refuse. None is part of a market's chain, and several start from a state no
/// market of this gate reaches (the witness claims that state as its prior; nothing else about it is assumed).
fn limits(plan:&Plan,p:&Parties)->Vec<(&'static str,Option<Row>,MarketTransitionInputs)>{
    let ops=&plan.ops;let by=|name:&str|ops.iter().find(|o|o.name==name).unwrap_or_else(||panic!("{name}"));
    let open=by("t300_open");let buy=by("t300_buy_a");let buy_b=by("t300_buy_b");let sell=by("t300_sell_a");let claim_c=by("t300_claim_creator");let last=by("t300_buy_to_graduation");
    let pool_buy=by("t300_pool_buy");let pool_sell=by("t300_pool_sell");
    let mut v:Vec<(&'static str,Option<Row>,MarketTransitionInputs)>=Vec::new();
    let mut edge=|name:&'static str,o:&Op,row:Row|{let x=renumbered(o,&row,p);v.push((name,Some(row),x));};
    // The fee takes one of two lamports; the other buys something.
    {let row=trade(&open.row,any(SIDE_BUY,ALICE),2);assert_eq!((row.delta[1],row.new[1]),(1,1));assert!(row.delta[0]>=1);edge("buy_of_two_lamports",buy,row);}
    // Two lamports of proceeds, one of them the fee: the seller is paid exactly one.
    {let row=trade(&buy_b.row,any(SIDE_SELL,ALICE),units_priced_at(&buy_b.row,2));assert_eq!((row.delta[2],row.delta[1],row.delta[0]),(2,1,1));edge("sell_that_pays_one_lamport",sell,row);}
    // A fee of 13 lamports: three for the creator, and the largest remainder a split can leave.
    {let row=trade(&open.row,any(SIDE_BUY,ALICE),433);assert_eq!((row.delta[1],row.delta[3],row.aux[2],CREATOR_SHARE[1]-1),(13,3,9,9));edge("buy_whose_fee_split_leaves_the_largest_remainder",buy,row);}
    // One lamport short of graduation: the market stays on the curve, and the order is used whole.
    {let row=trade(&claim_c.row,any(SIDE_BUY,BOB),payment_short_of_graduation(&claim_c.row,1));assert_eq!((row.new[1],row.phase[1],row.flags[6],row.change),(GRADUATION_QUOTE-1,CURVE,0,0));edge("buy_to_one_lamport_before_graduation",last,row);}
    // A curve that has 97 lamports left. An order of 100 lamports at 3% completes it to the lamport: nothing is left
    // of the order. An order of 101 lamports would pay one lamport more fee for the same 97: the buy takes 100 of
    // them and one lamport is change.
    let nearly=state_of(&claim_c.row,CURVE,[claim_c.row.new[0],GRADUATION_QUOTE-97,0,0]);
    {let row=trade(&nearly,any(SIDE_BUY,BOB),100);assert_eq!((row.new[1],row.phase[1],row.flags[6],row.change,row.delta[1],row.aux[1]),(GRADUATION_QUOTE,POOL,1,0,3,0));edge("buy_that_completes_the_curve_to_the_lamport",last,row);}
    {let row=trade(&nearly,any(SIDE_BUY,BOB),101);assert_eq!((row.new[1],row.phase[1],row.flags[6],row.change,row.delta[1],row.flags[8]),(GRADUATION_QUOTE,POOL,1,1,3,1));edge("buy_that_completes_the_curve_and_leaves_one_lamport",last,row);}
    // A pool of three base units and one lamport: a buy takes two of the three.
    {let row=trade(&state_of(&last.row,POOL,[3,1,0,0]),any(SIDE_BUY,ALICE),3);assert_eq!((row.delta[0],row.new[0],row.new[1]),(2,1,3));edge("pool_buy_that_leaves_one_base_unit",pool_buy,row);}
    // A pool of 1,000 base units and three lamports: a sale takes two of the three.
    {let row=trade(&state_of(&pool_buy.row,POOL,[1_000,3,0,0]),any(SIDE_SELL,BOB),2_000);assert_eq!((row.delta[2],row.delta[0],row.new[1]),(2,1,1));edge("pool_sell_that_leaves_one_lamport",pool_sell,row);}
    // No cap: from the graduated pool of the first market, a buy so large that the quote reserve note holds the
    // largest amount a note can carry. Nothing larger can be written down as a note.
    {let held=last.row.new[1]+last.row.new[2]+last.row.new[3]+DUST;let row=trade(&last.row,any(SIDE_BUY,ALICE),u64::MAX-held);assert_eq!(wide(row.new[1])+wide(row.new[2])+wide(row.new[3])+wide(DUST),wide(u64::MAX));edge("pool_buy_that_fills_the_quote_note",pool_buy,row);}
    // One lamport owed to the creator, and claimed.
    {let mut prev=sell.row.clone();prev.new[3]=1;let row=claim(&prev,false);assert_eq!((row.amount,row.new[3]),(1,0));edge("claim_of_one_lamport",claim_c,row);}
    // A pool of two million tokens and 97 lamports. A hundred lamports buy exactly a million tokens, and the order's
    // limit is a hundred lamports for a million tokens: the price paid is the limit, to the unit.
    {let prev=state_of(&last.row,POOL,[2*PRICE_UNIT,97,0,0]);let row=trade(&prev,Order{limit:100,..any(SIDE_BUY,ALICE)},100);
     assert_eq!((row.delta[0],row.aux[0]),(PRICE_UNIT,0));assert_eq!(wide(row.amount)*wide(PRICE_UNIT),wide(row.order.unwrap().limit)*wide(row.delta[0]));edge("buy_that_pays_exactly_its_limit",pool_buy,row);}
    // A sale of a million tokens whose limit is exactly what the seller is paid for them.
    {let probe=trade(&buy_b.row,any(SIDE_SELL,ALICE),PRICE_UNIT);let row=trade(&buy_b.row,Order{limit:probe.delta[0],..any(SIDE_SELL,ALICE)},PRICE_UNIT);
     assert_eq!(wide(row.delta[0])*wide(PRICE_UNIT),wide(row.order.unwrap().limit)*wide(row.amount));edge("sale_that_is_paid_exactly_its_limit",sell,row);}
    // The first move after the opening may choose its key. It need not: here it keeps the successor of the first.
    {let mut x=buy.app.clone();x.flags[7]=f(0);x.pool_key[1]=next_pool_key(x.pool_key[0]);x.key[1]=key_commitment(x.pool_key[1]);rehash(&mut x);v.push(("first_move_that_keeps_the_successor_key",None,x));}
    // The relation does not name a tree: the same fill with its four new notes in the pool's next tree.
    {let mut x=buy_b.app.clone();for n in x.outputs.iter_mut(){n.tree_id=1;}x.anchors=anchors_of(&x);rehash(&mut x);assert_ne!(x.anchors,buy_b.app.anchors);v.push(("fill_whose_new_notes_are_in_another_tree",None,x));}
    v
}
/// Refunds at the edge of the refund relation, which it must accept.
fn refund_limits(plan:&Plan)->Vec<(&'static str,OrderRefundInputs)>{
    let r=plan.refunds.iter().find(|r|r.name=="t300_refund_buy").unwrap();let mut v=Vec::new();
    // An order no fill could take -- a side that does not exist, a limit and a nonce that are no 64-bit numbers --
    // still has its way back: the refund relation reads the last slot and the address, and nothing else.
    {let mut x=r.app.clone();x.order[0]=f(7);x.order[1]=prf("an-odd-limit",0);x.order[3]=prf("an-odd-nonce",0);x.spent.ring_data_hash=order_hash(x.order);reseal_refund(&mut x);v.push(("refund_of_an_order_no_fill_could_take",x));}
    // A note of one lamport.
    {let mut x=r.app.clone();x.spent.amount=1;x.paid.amount=1;reseal_refund(&mut x);v.push(("refund_of_one_lamport",x));}
    v
}
/// The private transaction hash and the result of a refund witness, computed again over its notes as they are.
fn reseal_refund(x:&mut OrderRefundInputs){
    x.private_tx_hash=spr_circuit::poseidon(&[x.spent.hash().unwrap(),x.paid.hash().unwrap(),f(0),x.private_blinding]).unwrap();
    x.result=x.paid.blinding+result_pad(x.spent.blinding,x.private_tx_hash,0);
}

/// Witnesses the market relation must refuse, each with the constraint that must be the first it does not satisfy (a
/// piece of that line of the relation source). Each differs from an accepted transition in one respect; whatever
/// follows from the changed value -- notes, anchors, state hashes, checkpoint, result -- is recomputed, so that
/// nothing but the named defect can be the reason.
fn negatives(p:&Parties,plan:&Plan,edges:&[(&'static str,Option<Row>,MarketTransitionInputs)])->Vec<(&'static str,&'static str,MarketTransitionInputs)>{
    let ops=&plan.ops;let by=|name:&str|ops.iter().find(|o|o.name==name).unwrap_or_else(||panic!("{name}"));
    let at_edge=|name:&str|edges.iter().find(|e|e.0==name).unwrap_or_else(||panic!("{name}"));
    let pool=pool_of(0,p);let mut cases:Vec<(&'static str,&'static str,MarketTransitionInputs)>=Vec::new();
    // The same transition with one value of its witness changed and everything derived from the witness recomputed.
    let edited=|o:&Op,edit:&dyn Fn(&mut MarketTransitionInputs)|{let mut x=o.app.clone();edit(&mut x);rehash(&mut x);x};
    // The same, where the change reaches into a note: anchors and private hash are recomputed over the notes as they are.
    let renoted=|o:&Op,edit:&dyn Fn(&mut MarketTransitionInputs)|{let mut x=o.app.clone();edit(&mut x);x.anchors=anchors_of(&x);rehash(&mut x);x};
    // The same fill of an order with other terms: the order note commits to them, and everything follows.
    let reordered=|o:&Op,edit:&dyn Fn(&mut [Field;6])|{let mut x=o.app.clone();edit(&mut x.order);x.inputs[2].ring_data_hash=order_hash(x.order);x.anchors=anchors_of(&x);rehash(&mut x);x};
    // A row's numbers on the notes of a transition, with the price remainder of the division the row made (and not
    // the one its numbers imply under the relation's rule).
    let with_its_own_remainder=|o:&Op,row:&Row|{let mut x=renumbered(o,row,p);x.aux[0]=f(row.aux[0]);x};
    let order_of=|o:&Op|o.row.order.unwrap();
    let open=by("t300_open");let buy=by("t300_buy_a");let buy_b=by("t300_buy_b");let sell=by("t300_sell_a");let last=by("t300_buy_to_graduation");
    let pool_buy=by("t300_pool_buy");let pool_sell=by("t300_pool_sell");let claim_p=by("t300_claim_platform");let claim_c=by("t300_claim_creator");
    let exact=&at_edge("buy_that_completes_the_curve_to_the_lamport").2;
    let other_ring=field(&spr_transaction::utxo::program_id_proof_input_hash(&Some(Address::new_from_array([76;32]))).unwrap());
    // ---- the price
    const PRICE:&str="require_eq(trade*(numerator-den*gross-aux[0]),z);";const NEVER_NEGATIVE:&str="for i in 0..3 { r64(aux[i]); }";const REMAINDER:&str="r64(trade*(den-one-aux[0]));";
    cases.push(("buy_pays_out_one_unit_more",PRICE,renoted(buy,&|x|{x.delta[0]=x.delta[0]+f(1);x.delta[2]=x.delta[2]+f(1);x.new[0]=x.new[0]-f(1);x.outputs[2].amount=x.outputs[2].amount+1;x.outputs[0].amount=x.outputs[0].amount-1;})));
    // One unit less than the price, the remainder left as it was: the reserve keeps what the trader was owed.
    cases.push(("buy_pays_out_one_unit_less",PRICE,with_its_own_remainder(buy,&bent_trade(&open.row,any(SIDE_BUY,ALICE),buy.row.amount,0,-1,0))));
    cases.push(("sell_priced_one_lamport_less",PRICE,with_its_own_remainder(sell,&bent_trade(&buy_b.row,any(SIDE_SELL,ALICE),sell.row.amount,0,-1,0))));
    cases.push(("buy_pays_out_one_unit_more_with_the_remainder_to_match",NEVER_NEGATIVE,renumbered(buy,&bent_trade(&open.row,any(SIDE_BUY,ALICE),buy.row.amount,0,1,0),p)));
    cases.push(("buy_pays_out_one_unit_less_with_the_remainder_to_match",REMAINDER,renumbered(buy,&bent_trade(&open.row,any(SIDE_BUY,ALICE),buy.row.amount,0,-1,0),p)));
    cases.push(("buy_output_differs_from_the_priced_amount","require_eq(b*(out-gross),z);",renoted(buy_b,&|x|{x.delta[0]=x.delta[0]+f(1);x.new[0]=x.new[0]-f(1);x.outputs[2].amount=x.outputs[2].amount+1;x.outputs[0].amount=x.outputs[0].amount-1;})));
    cases.push(("buy_output_one_unit_less_than_the_priced_amount","require_eq(b*(out-gross),z);",renoted(buy_b,&|x|{x.delta[0]=x.delta[0]-f(1);x.new[0]=x.new[0]+f(1);x.outputs[2].amount=x.outputs[2].amount-1;x.outputs[0].amount=x.outputs[0].amount+1;})));
    cases.push(("sell_pays_out_one_lamport_more","require_eq(t*(out+fee-gross),z);",renoted(sell,&|x|{x.delta[0]=x.delta[0]+f(1);x.outputs[2].amount=x.outputs[2].amount+1;})));
    cases.push(("sell_pays_out_one_lamport_more_with_the_remainder_to_match",NEVER_NEGATIVE,renumbered(sell,&bent_trade(&buy_b.row,any(SIDE_SELL,ALICE),sell.row.amount,0,1,0),p)));
    cases.push(("sell_pays_out_one_lamport_less_with_the_remainder_to_match",REMAINDER,renumbered(sell,&bent_trade(&buy_b.row,any(SIDE_SELL,ALICE),sell.row.amount,0,-1,0),p)));
    // A trade priced by another rule, with the phase stated truthfully: on the curve as the pool prices (the two
    // reserves alone), in the pool as the curve prices, and on the curve as the superseded V47A profile priced.
    {let row=bent(&buy.row,any(SIDE_BUY,BOB),buy_b.row.amount,0,0,0,Pricing::OfTheOtherPhase);assert!(row.delta[0]>buy_b.row.delta[0]&&row.flags[5]==0);cases.push(("curve_buy_priced_without_the_constants_of_the_curve",PRICE,with_its_own_remainder(buy_b,&row)));}
    {let row=bent(&last.row,any(SIDE_BUY,ALICE),pool_buy.row.amount,0,0,0,Pricing::OfTheOtherPhase);assert!(row.delta[0]!=pool_buy.row.delta[0]&&row.flags[5]==1);let mut x=renumbered(pool_buy,&row,p);x.aux[0]=f(0);cases.push(("pool_buy_priced_with_the_constants_of_the_curve",PRICE,x));}
    {let row=bent(&buy.row,any(SIDE_BUY,BOB),buy_b.row.amount,0,0,0,Pricing::Superseded);assert!(row.delta[0]!=buy_b.row.delta[0]);cases.push(("curve_buy_priced_by_the_superseded_profile",PRICE,with_its_own_remainder(buy_b,&row)));}
    // ---- the fee
    const FEE:&str="require_eq(trade*(fee*f(10000)-fee_base*bps-aux[1]),z);";const SLACK:&str="r64(trade*(f(9999)-aux[1]));";
    // The fee one lamport short and everything after it computed from that fee; only the slack is the honest one.
    {let mut x=renumbered(buy,&bent_trade(&open.row,any(SIDE_BUY,ALICE),buy.row.amount,-1,0,0),p);x.aux[1]=buy.app.aux[1];cases.push(("buy_fee_one_lamport_short",FEE,x));}
    cases.push(("buy_fee_one_lamport_short_with_the_slack_to_match",NEVER_NEGATIVE,renumbered(buy,&bent_trade(&open.row,any(SIDE_BUY,ALICE),buy.row.amount,-1,0,0),p)));
    cases.push(("buy_fee_one_lamport_more_with_the_slack_to_match",SLACK,renumbered(buy,&bent_trade(&open.row,any(SIDE_BUY,ALICE),buy.row.amount,1,0,0),p)));
    {let mut x=renumbered(sell,&bent_trade(&buy_b.row,any(SIDE_SELL,ALICE),sell.row.amount,-1,0,0),p);x.aux[1]=sell.app.aux[1];cases.push(("sell_fee_one_lamport_short",FEE,x));}
    cases.push(("sell_fee_one_lamport_short_with_the_slack_to_match",NEVER_NEGATIVE,renumbered(sell,&bent_trade(&buy_b.row,any(SIDE_SELL,ALICE),sell.row.amount,-1,0,0),p)));
    cases.push(("sell_fee_one_lamport_more_with_the_slack_to_match",SLACK,renumbered(sell,&bent_trade(&buy_b.row,any(SIDE_SELL,ALICE),sell.row.amount,1,0,0),p)));
    // A whole trade at 2.5%: fee, price, split and state all follow that rate.
    {let mut prev=open.row.clone();prev.bps=250;let mut x=renumbered(buy,&bent_trade(&prev,any(SIDE_BUY,ALICE),buy.row.amount,0,0,0),p);x.config[5]=f(250);matched(&mut x);rehash(&mut x);
     cases.push(("fee_tier_of_250_basis_points","require_eq((bps-f(200))*(bps-f(300))*(bps-f(400)),z);",x));}
    // ---- who is owed the fee
    const PLATFORM_OWED:&str="require_eq(moved*(new[2]-old[2]-trade*(fee-creator_part)+cp*old[2]),z);";const QUOTE:&str="require_eq(moved*(new[1]-old[1]-b*net+t*gross),z);";
    const SPLIT:&str="require_eq(trade*(fee*f(CREATOR_SHARE[0])-f(CREATOR_SHARE[1])*creator_part-aux[2]),z);";const CREDITED:&str="require_eq(moved*(new[3]-old[3]-trade*creator_part+cc*old[3]),z);";
    cases.push(("fee_not_owed_to_anyone",PLATFORM_OWED,edited(buy,&|x|{x.new[2]=x.old[2];x.new[3]=x.old[3];})));
    cases.push(("platform_fee_one_lamport_short",PLATFORM_OWED,renoted(buy,&|x|{x.new[2]=x.new[2]-f(1);x.outputs[1].amount=x.outputs[1].amount-1;})));
    cases.push(("fee_kept_in_the_reserve",QUOTE,edited(buy,&|x|{x.new[1]=x.new[1]+x.delta[1];x.new[2]=x.old[2];x.new[3]=x.old[3];})));
    cases.push(("creator_part_one_lamport_more",SPLIT,edited(buy,&|x|{x.delta[3]=x.delta[3]+f(1);x.new[3]=x.new[3]+f(1);x.new[2]=x.new[2]-f(1);})));
    cases.push(("creator_part_one_lamport_more_with_the_remainder_to_match",NEVER_NEGATIVE,renumbered(buy,&bent_trade(&open.row,any(SIDE_BUY,ALICE),buy.row.amount,0,0,1),p)));
    cases.push(("creator_part_one_lamport_less_with_the_remainder_to_match","r64(trade*(f(CREATOR_SHARE[1]-1)-aux[2]));",renumbered(buy,&bent_trade(&open.row,any(SIDE_BUY,ALICE),buy.row.amount,0,0,-1),p)));
    cases.push(("creator_part_withheld",SPLIT,edited(buy,&|x|{x.new[2]=x.new[2]+x.delta[3];x.new[3]=x.old[3];x.delta[3]=f(0);x.aux[2]=f(0);})));
    // The shares of the superseded V47A profile: a fifth on the curve, and nothing after graduation.
    {let fifth=buy.row.delta[1]/5;assert!(fifth!=buy.row.delta[3]);cases.push(("creator_paid_a_fifth",SPLIT,edited(buy,&|x|{x.delta[3]=f(fifth);x.new[3]=x.old[3]+f(fifth);x.new[2]=x.old[2]+x.delta[1]-f(fifth);})));}
    {assert!(pool_buy.row.delta[3]>0);cases.push(("creator_unpaid_after_graduation",SPLIT,edited(pool_buy,&|x|{x.new[2]=x.new[2]+x.delta[3];x.new[3]=x.old[3];x.delta[3]=f(0);x.aux[2]=f(0);})));}
    cases.push(("creator_part_not_credited",CREDITED,renoted(buy_b,&|x|{x.new[3]=x.old[3];x.outputs[1].amount=x.outputs[1].amount-buy_b.row.delta[3];})));
    cases.push(("creator_part_of_a_pool_trade_not_credited",CREDITED,renoted(pool_sell,&|x|{x.new[3]=x.old[3];x.outputs[1].amount=x.outputs[1].amount-pool_sell.row.delta[3];})));
    // ---- the order: its side, its limit and its last slot
    const SIDE:&str="require_eq(trade*(order[0]-b-f(2)*t),z);";const BUY_LIMIT:&str="r128(b*(limit*out-used*f(PRICE_UNIT)));";const SELL_LIMIT:&str="r128(t*(out*f(PRICE_UNIT)-limit*amount));";
    const LAST_SLOT:&str="r64(trade*(last_slot-request[2]));";
    // The first buy was filled at exactly its limit, the first sale too: one unit of price further is past it.
    cases.push(("buy_at_one_unit_above_its_limit",BUY_LIMIT,reordered(buy,&|o|{o[1]=o[1]-f(1);})));
    cases.push(("sale_at_one_unit_below_its_limit",SELL_LIMIT,reordered(sell,&|o|{o[1]=o[1]+f(1);})));
    {let e=at_edge("buy_that_pays_exactly_its_limit");let mut x=e.2.clone();x.order[1]=x.order[1]-f(1);x.inputs[2].ring_data_hash=order_hash(x.order);x.anchors=anchors_of(&x);rehash(&mut x);cases.push(("buy_that_pays_a_unit_of_price_more_than_its_limit",BUY_LIMIT,x));}
    {let e=at_edge("sale_that_is_paid_exactly_its_limit");let mut x=e.2.clone();x.order[1]=x.order[1]+f(1);x.inputs[2].ring_data_hash=order_hash(x.order);x.anchors=anchors_of(&x);rehash(&mut x);cases.push(("sale_that_is_paid_a_unit_of_price_less_than_its_limit",SELL_LIMIT,x));}
    // A buy order whose limit is zero accepts no price at all.
    cases.push(("buy_order_that_accepts_no_price",BUY_LIMIT,reordered(buy_b,&|o|{o[1]=f(0);})));
    // The first buy lands in the last slot of its order. One slot later it has lapsed.
    cases.push(("fill_one_slot_after_the_order_lapsed",LAST_SLOT,reordered(buy,&|o|{o[2]=o[2]-f(1);})));
    cases.push(("fill_of_an_order_that_lapsed_long_ago",LAST_SLOT,reordered(pool_sell,&|o|{o[2]=f(1);})));
    cases.push(("sale_that_fills_a_buy_order",SIDE,reordered(sell,&|o|{o[0]=f(SIDE_BUY);})));
    cases.push(("buy_that_fills_a_sell_order",SIDE,reordered(buy,&|o|{o[0]=f(SIDE_SELL);})));
    cases.push(("order_of_a_side_that_does_not_exist",SIDE,reordered(buy,&|o|{o[0]=f(3);})));
    cases.push(("order_without_a_side",SIDE,reordered(pool_buy,&|o|{o[0]=f(0);})));
    // ---- what a trade must amount to
    // One lamport: the fee, rounded up, is all of it.
    cases.push(("buy_of_a_single_lamport","r64(b*(net-one));",renumbered(buy,&bent_trade(&open.row,any(SIDE_BUY,ALICE),1,0,0,0),p)));
    // The proceeds are one lamport, and the fee, rounded up, is that lamport.
    {let row=bent_trade(&buy_b.row,any(SIDE_SELL,ALICE),units_priced_at(&buy_b.row,1),0,0,0);assert_eq!((row.delta[2],row.delta[1],row.delta[0]),(1,1,0));
     cases.push(("sell_that_pays_nothing","r64(trade*(out-one));",renumbered(sell,&row,p)));}
    // A sale of more base than was ever bought would be paid more than the quote the curve holds.
    // The reserve after it would be negative.
    const NOT_NEGATIVE:&str="for i in 0..4 { r64(old[i]);r64(new[i]);r64(delta[i]); }";
    {let more=buy.row.delta[0]+buy_b.row.delta[0]+1_000_000_000_000;let row=bent_trade(&buy_b.row,any(SIDE_SELL,ALICE),more,0,0,0);assert!(row.delta[2]>row.old[1]);
     let mut x=renumbered(sell,&row,p);x.new[1]=x.old[1]-x.delta[2];rehash(&mut x);cases.push(("sell_for_more_than_the_quote_reserve",NOT_NEGATIVE,x));}
    // Three states no market reaches, to show what would stop a trade against them: a curve with so little base left
    // that two lamports would buy all of it; a pool without quote, where a buy would be owed the whole base; and a
    // pool without base, where a sale would be owed the whole quote reserve.
    const BASE_LEFT:&str="r64(trade*(new[0]-one));";
    {let row=bent_trade(&state_of(&open.row,CURVE,[2_380,0,0,0]),any(SIDE_BUY,ALICE),2,0,0,0);assert_eq!((row.delta[0],row.new[0],row.new[1]),(2_380,0,1));cases.push(("buy_of_the_whole_base_reserve_of_a_curve",BASE_LEFT,renumbered(buy,&row,p)));}
    {let mut prev=last.row.clone();prev.new[1]=0;let row=bent_trade(&prev,any(SIDE_BUY,ALICE),1_000_000_000,0,0,0);assert_eq!((row.delta[0],row.new[0]),(row.old[0],0));cases.push(("buy_from_a_pool_without_quote",BASE_LEFT,renumbered(pool_buy,&row,p)));}
    {let mut prev=pool_buy.row.clone();prev.new[0]=0;let row=bent_trade(&prev,any(SIDE_SELL,BOB),pool_sell.row.amount,0,0,0);assert_eq!((row.delta[2],row.new[1]),(row.old[1],0));
     cases.push(("sell_into_a_pool_without_base","r64(trade*pp*(new[1]-one));",renumbered(pool_sell,&row,p)));}
    // ---- the curve, its end, and the change of the buy that ends it
    const NOT_PAST:&str="r64(curve*(one-grad)*(f(GRADUATION_QUOTE)-one-new[1]));";const GRADUATES_AT:&str="require_eq(grad*(f(GRADUATION_QUOTE)-new[1]),z);";
    const LEAST:&str="r64(grad*(f(9999)-bps-aux[1]));";const WHOLE_ORDER:&str="require_eq((one-grad)*change,z);";
    // An order that holds exactly the payment that takes the curve one lamport too far, used whole.
    {let over=gross_for(GRADUATION_QUOTE-claim_c.row.new[1]+1,300);let row=bent_trade(&claim_c.row,any(SIDE_BUY,BOB),over,0,0,0);assert_eq!((row.new[1],row.flags[6],row.phase[1]),(GRADUATION_QUOTE+1,0,CURVE));
     cases.push(("buy_one_lamport_past_graduation",NOT_PAST,renumbered(last,&row,p)));
     let mut graduating=row.clone();graduating.flags[6]=1;graduating.phase[1]=POOL;cases.push(("buy_past_graduation_declared_graduating",GRADUATES_AT,renumbered(last,&graduating,p)));}
    // The order of the buy that ended the curve, used whole instead: the three SOL it held beyond the curve enter the reserve.
    {let row=bent_trade(&claim_c.row,order_of(last),last.row.amount,0,0,0);assert!(row.new[1]>GRADUATION_QUOTE&&row.flags[6]==0);cases.push(("order_used_whole_past_the_end_of_the_curve",NOT_PAST,renumbered(last,&row,p)));}
    {let mut x=exact.clone();x.flags[6]=f(0);x.phase[1]=f(CURVE);rehash(&mut x);cases.push(("reaches_graduation_but_stays_on_the_curve",NOT_PAST,x));}
    cases.push(("graduation_declared_before_the_curve_is_complete",GRADUATES_AT,edited(buy,&|x|{x.flags[6]=f(1);x.phase[1]=f(POOL);})));
    {let mut row=bent_trade(&claim_c.row,any(SIDE_BUY,BOB),payment_short_of_graduation(&claim_c.row,1),0,0,0);assert_eq!(row.new[1],GRADUATION_QUOTE-1);row.flags[6]=1;row.phase[1]=POOL;
     cases.push(("graduation_declared_one_lamport_early",GRADUATES_AT,renumbered(last,&row,p)));}
    // The curve has 97 lamports left. 101 lamports complete it as 100 do, and pay one lamport more fee: the buy that
    // takes all 101 is refused. So is the one that takes 100 of an order of 101, says so, and leaves the lamport in
    // the quote reserve note instead of paying it back.
    {let nearly=state_of(&claim_c.row,CURVE,[claim_c.row.new[0],GRADUATION_QUOTE-97,0,0]);let mut row=bent_trade(&nearly,any(SIDE_BUY,BOB),101,0,0,0);assert_eq!((row.new[1],row.flags[6],row.delta[1]),(GRADUATION_QUOTE,1,4));row.phase[1]=POOL;
     cases.push(("curve_completed_with_a_lamport_more_than_it_takes",LEAST,renumbered(last,&row,p)));}
    {let e=at_edge("buy_that_completes_the_curve_and_leaves_one_lamport");cases.push(("change_kept_in_the_reserve_note",AMOUNT,{let mut x=e.2.clone();x.outputs[3].amount=0;x.outputs[1].amount+=1;x.flags[8]=f(1);x.anchors=anchors_of(&x);rehash(&mut x);x}));}
    // Change from a fill that does not end the curve: an order is filled whole or not at all.
    cases.push(("buy_on_the_curve_filled_in_part",WHOLE_ORDER,renoted(buy_b,&|x|{x.change=f(1);x.flags[8]=f(1);x.outputs[3].amount=1;})));
    cases.push(("sale_filled_in_part",WHOLE_ORDER,renoted(sell,&|x|{x.change=f(1);x.flags[8]=f(1);x.outputs[3].amount=1;})));
    cases.push(("buy_in_the_pool_filled_in_part",WHOLE_ORDER,renoted(pool_buy,&|x|{x.change=f(1);x.flags[8]=f(1);x.outputs[3].amount=1;})));
    cases.push(("claim_with_change",WHOLE_ORDER,renoted(claim_c,&|x|{x.change=f(1);x.flags[8]=f(1);x.outputs[3].amount=1;})));
    cases.push(("change_that_is_not_paid","require_eq((one-ch)*change,z);",renoted(last,&|x|{x.flags[8]=f(0);})));
    {let mut x=exact.clone();x.flags[8]=f(1);x.anchors=anchors_of(&x);rehash(&mut x);cases.push(("change_note_without_change","r64(ch*(change-one));",x));}
    cases.push(("change_of_more_than_the_order_holds","r64(amount-change);",renoted(last,&|x|{x.change=x.amount+f(1);})));
    // ---- phases
    const PRICED_BY_PHASE:&str="require_eq(trade*(phase[0]-pp),z);";const ONLY_THE_COMPLETING_BUY:&str="require_eq(grad*(one-b*(one-pp)),z);";const PHASE_AFTER:&str="require_eq(trade*(phase[1]-phase[0]-grad),z);";
    // A sale on the curve priced as the pool prices, and said to be priced so: the phase of the state says otherwise.
    {let mut row=bent_trade(&state_of(&buy_b.row,POOL,buy_b.row.new),any(SIDE_SELL,ALICE),sell.row.amount,0,0,0);row.phase=[CURVE,CURVE];assert_eq!(row.flags[5],1);
     cases.push(("pool_price_claimed_on_the_curve",PRICED_BY_PHASE,renumbered(sell,&row,p)));}
    cases.push(("curve_price_claimed_in_the_pool",PRICED_BY_PHASE,edited(pool_buy,&|x|{x.flags[5]=f(0);})));
    cases.push(("claim_at_the_pool_price","require_eq((one-trade)*pp,z);",edited(claim_p,&|x|{x.flags[5]=f(1);})));
    cases.push(("graduation_declared_by_a_claim",ONLY_THE_COMPLETING_BUY,edited(claim_c,&|x|{x.flags[6]=f(1);})));
    cases.push(("graduation_declared_by_a_sell",ONLY_THE_COMPLETING_BUY,edited(sell,&|x|{x.flags[6]=f(1);x.phase[1]=f(POOL);})));
    cases.push(("graduation_declared_by_a_buy_in_the_pool",ONLY_THE_COMPLETING_BUY,edited(pool_buy,&|x|{x.flags[6]=f(1);x.phase[1]=f(2);})));
    // In the pool the quote reserve may pass the graduation amount again, upwards or downwards. A trade that lands on
    // it exactly and calls itself graduating would leave the market in a phase that does not exist, for good. Two
    // pools no market of this gate reaches, each one trade away from that amount; everything but the flag is true.
    {let mut row=trade(&state_of(&last.row,POOL,[last.row.new[0],GRADUATION_QUOTE-970_000_000,0,0]),any(SIDE_BUY,ALICE),1_000_000_000);assert_eq!((row.new[1],row.flags[5],row.flags[6]),(GRADUATION_QUOTE,1,0));row.flags[6]=1;row.phase[1]=2;
     cases.push(("pool_buy_up_to_the_graduation_amount_declared_graduating",ONLY_THE_COMPLETING_BUY,renumbered(pool_buy,&row,p)));}
    {let mut row=trade(&state_of(&pool_buy.row,POOL,[1_000_000_000_000,2*GRADUATION_QUOTE,0,0]),any(SIDE_SELL,BOB),1_000_000_000_000);assert_eq!((row.new[1],row.delta[2],row.flags[6]),(GRADUATION_QUOTE,GRADUATION_QUOTE,0));row.flags[6]=1;row.phase[1]=2;
     cases.push(("pool_sell_down_to_the_graduation_amount_declared_graduating",ONLY_THE_COMPLETING_BUY,renumbered(pool_sell,&row,p)));}
    cases.push(("trade_changes_the_phase_without_graduating",PHASE_AFTER,edited(buy,&|x|{x.phase[1]=f(POOL);})));
    cases.push(("completing_buy_leaves_the_market_on_the_curve",PHASE_AFTER,edited(last,&|x|{x.phase[1]=f(CURVE);})));
    cases.push(("pool_trade_leads_back_to_the_curve",PHASE_AFTER,edited(pool_sell,&|x|{x.phase[1]=f(CURVE);})));
    cases.push(("claim_changes_the_phase","require_eq(claim*(phase[1]-phase[0]),z);",edited(claim_p,&|x|{x.phase[1]=f(CURVE);})));
    cases.push(("claim_in_a_phase_that_does_not_exist","require_eq(claim*phase[0]*(phase[0]-one),z);",edited(claim_p,&|x|{x.phase=[f(2),f(2)];})));
    // ---- what only a trade has
    const NO_ROUNDINGS:&str="for i in 0..3 { require_eq((one-trade)*aux[i],z); }";const NO_ORDER:&str="for i in 0..6 { require_eq((one-trade)*order[i],z); }";
    cases.push(("claim_with_a_limit",NO_ORDER,edited(claim_c,&|x|{x.order[1]=f(1);})));
    cases.push(("claim_that_names_an_address",NO_ORDER,edited(claim_c,&|x|{x.order[4]=x.config[6];})));
    cases.push(("open_with_an_order",NO_ORDER,edited(open,&|x|{x.order[0]=f(SIDE_BUY);})));
    cases.push(("claim_with_a_fee","for i in 0..4 { require_eq((one-trade)*delta[i],z); }",edited(claim_c,&|x|{x.delta[1]=f(1);})));
    cases.push(("claim_with_a_price_remainder",NO_ROUNDINGS,edited(claim_c,&|x|{x.aux[0]=f(1);})));
    cases.push(("open_with_a_fee_slack",NO_ROUNDINGS,edited(open,&|x|{x.aux[1]=f(1);})));
    cases.push(("claim_with_a_split_remainder",NO_ROUNDINGS,edited(claim_c,&|x|{x.aux[2]=f(1);})));
    // ---- what a transition is, and when
    const ONE_OPERATION:&str="require_eq(o+b+t+cp+cc,one);";const BITS:&str="for i in 0..9 { bit(flags[i]); }";const A_MOVE:&str="r64(moved*(request[0]-one));";
    cases.push(("two_operations_at_once",ONE_OPERATION,edited(buy,&|x|{x.flags[2]=f(1);})));
    // No operation at all: nothing is paid and no ledger moves, but the market is in the pool phase afterwards.
    {let mut x=claim_c.app.clone();x.flags=[f(0);9];x.amount=f(1);x.new=x.old;x.phase[1]=f(POOL);x.outputs[1].amount=x.inputs[1].amount;x.outputs[2].amount=0;
     x.anchors=movement_anchors(&x.inputs,&x.outputs,2,3,x.private_blinding);rehash(&mut x);cases.push(("no_operation_moves_the_phase",ONE_OPERATION,x));}
    cases.push(("flag_that_is_not_a_bit",BITS,edited(buy,&|x|{x.flags[5]=f(2);})));
    // The buy that completes the curve with its graduating flag at two: the phase after would be one that does not exist.
    cases.push(("phase_moved_by_a_flag_of_two",BITS,edited(last,&|x|{x.flags[6]=f(2);x.phase[1]=f(2);})));
    // A statement does not say what a move is; it must still say that it is not an opening. A buy that claims
    // version 0 would be taken for one.
    cases.push(("buy_at_the_version_of_an_opening",A_MOVE,edited(buy,&|x|{x.request[0]=f(0);})));
    cases.push(("claim_at_the_version_of_an_opening",A_MOVE,edited(claim_c,&|x|{x.request[0]=f(0);})));
    cases.push(("window_of_34_slots","r64(f(32)-(request[2]-request[1]));",edited(buy,&|x|{x.request[2]=x.request[1]+f(33);})));
    cases.push(("window_that_ends_before_it_starts","r64(request[0]+one);r64(request[2]-request[1]);",edited(buy,&|x|{x.request[2]=x.request[1]-f(1);})));
    // ---- sizes
    let two64=Field::from(1u128<<64);let two128=Field::from(1u128<<127)*f(2);
    cases.push(("pool_address_limb_of_129_bits","for i in 0..4 { r128(config[i]); }",edited(buy,&|x|{x.config[0]=x.config[0]+two128;})));
    cases.push(("base_mint_limb_of_129_bits","for i in 0..4 { r128(config[i]); }",edited(buy,&|x|{x.config[3]=x.config[3]+two128;})));
    cases.push(("amount_of_65_bits","r64(amount);r64(change);",edited(buy,&|x|{x.amount=x.amount+two64;})));
    cases.push(("version_of_65_bits","for i in 0..3 { r64(request[i]); }",edited(buy,&|x|{x.request[0]=x.request[0]+two64;})));
    cases.push(("limit_of_65_bits","r64(limit);r64(last_slot);",reordered(buy,&|o|{o[1]=o[1]+two64;})));
    cases.push(("last_slot_of_65_bits","r64(limit);r64(last_slot);",reordered(buy,&|o|{o[2]=o[2]+two64;})));
    // One lamport more than the buy that fills the quote reserve note: the note would have to hold 2^64 lamports.
    {let held=last.row.new[1]+last.row.new[2]+last.row.new[3]+DUST;let row=trade(&last.row,any(SIDE_BUY,ALICE),u64::MAX-held+1);assert_eq!(wide(row.new[1])+wide(row.new[2])+wide(row.new[3])+wide(DUST),wide(u64::MAX)+1);
     cases.push(("buy_one_lamport_more_than_a_note_can_hold","r64(old[1]+old[2]+old[3]+f(DUST));r64(new[1]+new[2]+new[3]+f(DUST));",renumbered(pool_buy,&row,p)));}
    // The least sale from the state after the second buy whose divisor does not fit in 64 bits.
    {let (x,_,steps)=sides(buy_b.row.new[0],buy_b.row.new[1],CURVE);let least=narrow(((1u128<<64)-x+steps-1)/steps);assert!(x+steps*wide(least)>=1u128<<64&&x+steps*wide(least-1)<1u128<<64);
     cases.push(("sell_whose_divisor_does_not_fit_in_64_bits","r64(den);",renumbered(sell,&bent_trade(&buy_b.row,any(SIDE_SELL,ALICE),least,0,0,0),p)));}
    // ---- claims
    const WHOLE:&str="require_eq(claim*(amount-cp*old[2]-cc*old[3]),z);";const BASE:&str="require_eq(moved*(new[0]-old[0]+b*out-t*amount),z);";
    const PAYEE:&str="require_eq((one-o)*(paid[1]-trade*order[4]-cp*config[7]-cc*config[6]),z);";
    // A note with the right amount and the wrong owner or asset; `swapped` puts it in place and recomputes what follows.
    // An order note keeps its order.
    let swapped=|o:&Op,input:bool,slot:usize,owner:&Party,asset:Mint|{let mut x=o.app.clone();let n=if input{&o.inputs[slot]}else{&o.opened[slot]};
        let moved=circuit_note(&note(&owner.address,&owner.key,asset,n.utxo.amount,n.leaf_index,n.utxo.blinding,if input&&slot==2{o.row.order.as_ref().map(|r|(r,p))}else{None}),&owner.address);if input{x.inputs[slot]=moved}else{x.outputs[slot]=moved}
        x.anchors=anchors_of(&x);rehash(&mut x);x};
    // The fees of the creator paid to a trader, to the platform, and those of the platform to the creator: a claim
    // pays the address of the config and no other, whoever builds it.
    cases.push(("claim_of_the_creator_paid_to_a_trader",PAYEE,swapped(claim_c,false,2,&p.party(ALICE),Mint::SOL)));
    cases.push(("claim_of_the_creator_paid_to_the_platform",PAYEE,swapped(claim_c,false,2,&p.party(PLATFORM),Mint::SOL)));
    cases.push(("claim_of_the_platform_paid_to_the_creator",PAYEE,swapped(claim_p,false,2,&p.party(CREATOR),Mint::SOL)));
    cases.push(("claim_of_the_platform_paid_to_the_service",PAYEE,swapped(claim_p,false,2,&p.party(SERVICE),Mint::SOL)));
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
    // A second opening of a market that is open: its version is not 0.
    cases.push(("open_at_a_later_version","require_eq(o*request[0],z);",edited(open,&|x|{x.request[0]=f(1);})));
    cases.push(("open_with_a_prior_pool_key","require_eq(open*key[0],z);",edited(open,&|x|{x.pool_key[0]=f(5);x.key[0]=key_commitment(f(5));})));
    // ---- state hashes
    cases.push(("prior_state_hash_of_another_state","require_eq(prior,state_hash(config,old,phase[0],request[0],salt[0],key[0]));",{let mut x=buy_b.app.clone();
        x.prior=state_hash(x.config,[x.old[0],x.old[1]+f(1),x.old[2],x.old[3]],x.phase[0],x.request[0],x.salt[0],x.key[0]);x}));
    cases.push(("successor_keeps_the_version","require_eq(successor,state_hash(config,new,phase[1],request[0]+one,salt[1],key[1]));",{let mut x=buy_b.app.clone();
        x.successor=state_hash(x.config,x.new,x.phase[1],x.request[0],x.salt[1],x.key[1]);x}));
    // The state of a market under another config: here, one whose creator is somebody else.
    cases.push(("prior_state_of_a_market_with_another_creator","require_eq(prior,state_hash(config,old,phase[0],request[0],salt[0],key[0]));",{let mut x=buy_b.app.clone();let mut c=x.config;c[6]=p.owner_hash(ALICE);
        x.prior=state_hash(c,x.old,x.phase[0],x.request[0],x.salt[0],x.key[0]);x}));
    // ---- notes
    const AMOUNT:&str="require_eq(Field::from(note.amount),amount);";const OWNER:&str="for i in 0..2 { require_eq(owner[i],pool[i]); }";const RING:&str="require_eq(note.ring_program_id,ring);";
    const RING_DATA:&str="require_eq(note.ring_data_hash,ring_data);";const POOL_KEY:&str="require_eq(note.owner.nullifier_pk(),pool_nk);";
    // A market of the default ring: its config names no ring, and all its notes are default-ring notes.
    cases.push(("market_of_the_default_ring","require(ring!=z);",renoted(buy,&|x|{x.config[4]=f(0);for n in x.inputs.iter_mut().chain(x.outputs.iter_mut()){n.ring_program_id=f(0);}})));
    // A market whose config names another ring than its notes carry, and single notes of another ring or of none.
    cases.push(("config_of_another_ring",RING,edited(buy,&|x|{x.config[4]=other_ring;})));
    cases.push(("reserve_input_of_the_default_ring",RING,renoted(buy,&|x|{x.inputs[0].ring_program_id=f(0);})));
    cases.push(("order_note_of_another_ring",RING,renoted(buy,&|x|{x.inputs[2].ring_program_id=other_ring;})));
    cases.push(("payment_note_of_another_ring",RING,renoted(buy,&|x|{x.outputs[2].ring_program_id=other_ring;})));
    cases.push(("payment_note_of_the_default_ring",RING,renoted(sell,&|x|{x.outputs[2].ring_program_id=f(0);})));
    cases.push(("change_note_of_the_default_ring",RING,renoted(last,&|x|{x.outputs[3].ring_program_id=f(0);})));
    cases.push(("new_reserve_note_of_the_default_ring",RING,renoted(buy,&|x|{x.outputs[1].ring_program_id=f(0);})));
    // A market whose base asset is the quote asset: both reserve notes and the buyer's note are lamports.
    cases.push(("base_asset_is_the_quote_asset","require(config[2]+config[3]!=z);",renoted(buy,&|x|{x.config[2]=f(0);x.config[3]=f(0);x.inputs[0].asset=[0;32];x.outputs[0].asset=[0;32];x.outputs[2].asset=[0;32];})));
    cases.push(("private_hash_without_a_blinding","require(blinding!=z);",renoted(buy,&|x|{x.private_blinding=f(0);})));
    {let mut x=buy.app.clone();x.inputs[0].blinding=x.inputs[0].blinding+f(1);cases.push(("reserve_input_not_the_anchored_note","for i in 0..2 { require_eq(anchors[i],ih[i]); }",x));}
    {let mut x=buy.app.clone();x.outputs[1].blinding=x.outputs[1].blinding+f(1);rehash(&mut x);cases.push(("reserve_output_not_the_anchored_note","for i in 0..2 { require_eq(anchors[2+i],oh[i]); }",x));}
    {let mut x=buy.app.clone();x.private_blinding=x.private_blinding+f(1);cases.push(("private_hash_of_another_transaction","require_eq(anchors[4],poseidon(&[ic,oc,z,blinding]).unwrap());",x));}
    // The statement names another note as the reserve it spends, or as the reserve it creates; the notes are untouched.
    {let mut x=buy.app.clone();x.anchors[0]=x.anchors[0]+f(1);cases.push(("anchor_of_another_reserve_input","for i in 0..2 { require_eq(anchors[i],ih[i]); }",x));}
    {let mut x=buy.app.clone();x.anchors[3]=x.anchors[3]+f(1);cases.push(("anchor_of_another_reserve_output","for i in 0..2 { require_eq(anchors[2+i],oh[i]); }",x));}
    // The private hash of a transaction that spends the two reserves and not the order, or that leaves the change out.
    {let mut x=buy.app.clone();x.anchors=movement_anchors(&x.inputs,&x.outputs,2,3,x.private_blinding);rehash(&mut x);cases.push(("private_hash_that_leaves_the_order_out","require_eq(anchors[4],poseidon(&[ic,oc,z,blinding]).unwrap());",x));}
    {let mut x=last.app.clone();x.anchors=movement_anchors(&x.inputs,&x.outputs,3,3,x.private_blinding);rehash(&mut x);cases.push(("private_hash_that_leaves_the_change_out","require_eq(anchors[4],poseidon(&[ic,oc,z,blinding]).unwrap());",x));}
    // A note that is not a plain note of the ring, with everything recomputed over it.
    cases.push(("trader_paid_with_a_padding_note","require_eq(Field::from(note.domain),Field::from(Utxo::default().domain));",renoted(buy,&|x|{x.outputs[2].domain=spr_interface::DUMMY_DOMAIN;})));
    cases.push(("payment_note_with_data","require_eq(note.data_hash,f(0));",renoted(buy,&|x|{x.outputs[2].data_hash=f(1);})));
    cases.push(("reserve_note_with_data","require_eq(note.data_hash,f(0));",renoted(buy,&|x|{x.outputs[0].data_hash=f(1);})));
    cases.push(("order_note_with_data","require_eq(note.data_hash,f(0));",renoted(buy,&|x|{x.inputs[2].data_hash=f(1);})));
    // Ring data is what makes a note an order, and what the refund relation pays back. A fill may not make one: a
    // new reserve note that carries the commitment of an order would be paid out to that order's address once it
    // "lapsed". Nor may a payment or a change carry any.
    {let mine=order_hash(any(SIDE_SELL,ALICE).fields(p));cases.push(("new_base_reserve_made_an_order",RING_DATA,renoted(buy,&|x|{x.outputs[0].ring_data_hash=mine;})));
     cases.push(("new_quote_reserve_made_an_order",RING_DATA,renoted(pool_sell,&|x|{x.outputs[1].ring_data_hash=mine;})));}
    cases.push(("payment_note_with_ring_data",RING_DATA,renoted(buy,&|x|{x.outputs[2].ring_data_hash=f(1);})));
    cases.push(("change_note_with_ring_data",RING_DATA,renoted(last,&|x|{x.outputs[3].ring_data_hash=f(1);})));
    cases.push(("spent_reserve_note_with_ring_data",RING_DATA,renoted(buy,&|x|{x.inputs[1].ring_data_hash=f(1);})));
    // What is filled is the order its note commits to: other terms, another address, or no order at all.
    cases.push(("order_note_that_commits_to_another_limit",RING_DATA,renoted(buy,&|x|{x.order[1]=x.order[1]+f(1);})));
    cases.push(("order_note_that_commits_to_a_later_last_slot",RING_DATA,renoted(buy,&|x|{x.order[2]=x.order[2]+f(100);})));
    cases.push(("order_note_that_commits_to_another_nonce",RING_DATA,renoted(buy,&|x|{x.order[3]=x.order[3]+f(1);})));
    cases.push(("order_note_that_commits_to_another_viewing_key",RING_DATA,renoted(buy,&|x|{x.order[5]=p.viewing_hash(BOB);})));
    cases.push(("order_note_that_is_a_plain_note",RING_DATA,renoted(buy,&|x|{x.inputs[2].ring_data_hash=f(0);})));
    // The payment follows the address of another order than the note commits to: bob is paid for alice's order.
    cases.push(("order_note_that_commits_to_another_address",RING_DATA,{let mut x=swapped(buy,false,2,&p.party(BOB),mint_of(&pool.base));x.order[4]=p.owner_hash(BOB);x.order[5]=p.viewing_hash(BOB);rehash(&mut x);x}));
    // A note that differs in its amount, with anchors and private hash recomputed over the notes as they are.
    cases.push(("quote_note_without_the_fees_owed",AMOUNT,renoted(buy_b,&|x|{x.outputs[1].amount=x.outputs[1].amount-1;})));
    cases.push(("quote_note_without_the_lamport_of_creation",AMOUNT,renoted(open,&|x|{x.outputs[1].amount=0;})));
    cases.push(("trader_paid_one_unit_more_than_stated",AMOUNT,renoted(buy,&|x|{x.outputs[2].amount=x.outputs[2].amount+1;})));
    cases.push(("order_note_holds_less_than_the_fill_takes",AMOUNT,renoted(buy,&|x|{x.inputs[2].amount=x.inputs[2].amount-1;})));
    cases.push(("order_note_holds_more_than_the_fill_takes",AMOUNT,renoted(sell,&|x|{x.inputs[2].amount=x.inputs[2].amount+1;})));
    cases.push(("reserve_input_smaller_than_the_state",AMOUNT,renoted(buy_b,&|x|{x.inputs[1].amount=x.inputs[1].amount-1;})));
    cases.push(("open_from_a_note_smaller_than_the_supply",AMOUNT,renoted(open,&|x|{x.inputs[0].amount=x.inputs[0].amount-1;})));
    cases.push(("change_note_of_one_lamport_more",AMOUNT,renoted(last,&|x|{x.outputs[3].amount=x.outputs[3].amount+1;})));
    cases.push(("change_note_of_one_lamport_less",AMOUNT,renoted(last,&|x|{x.outputs[3].amount=x.outputs[3].amount-1;})));
    cases.push(("unused_change_slot_that_holds_a_lamport",AMOUNT,renoted(buy,&|x|{x.outputs[3].amount=1;})));
    // A reserve note of the pool after graduation that holds less than the state says: liquidity gone without a trade.
    cases.push(("pool_reserve_note_smaller_than_the_state",AMOUNT,renoted(pool_sell,&|x|{x.outputs[0].amount=x.outputs[0].amount-1;})));
    // Who is paid: the address the order names, under its nullifier key, and nobody else.
    cases.push(("buyer_paid_to_another_wallet",PAYEE,swapped(buy,false,2,&p.party(BOB),mint_of(&pool.base))));
    cases.push(("seller_paid_to_the_service",PAYEE,swapped(sell,false,2,&p.party(SERVICE),Mint::SOL)));
    cases.push(("pool_seller_paid_to_the_platform",PAYEE,swapped(pool_sell,false,2,&p.party(PLATFORM),Mint::SOL)));
    {let badkey=NullifierKey::from_secret([1;31]);let a=p.party(ALICE);let forged=ShieldedAddress::for_pda(&p.address(ALICE),badkey.pubkey().unwrap(),a.address.viewing_pubkey);let mut x=buy.app.clone();let n=&buy.opened[2];
     let moved=note(&forged,&badkey,n.utxo.asset,n.utxo.amount,n.leaf_index,n.utxo.blinding,None);x.outputs[2]=circuit_note(&moved,&forged);
     x.anchors=anchors_of(&x);rehash(&mut x);cases.push(("buyer_paid_under_another_nullifier_key",PAYEE,x));}
    cases.push(("payment_kept_by_the_market",PAYEE,swapped(buy,false,2,&pool.party,mint_of(&pool.base))));
    const CHANGE_PAYEE:&str="require_eq(ch*(rest[1]-order[4]),z);";
    cases.push(("change_paid_to_another_wallet",CHANGE_PAYEE,swapped(last,false,3,&p.party(ALICE),Mint::SOL)));
    cases.push(("change_paid_to_the_platform",CHANGE_PAYEE,swapped(last,false,3,&p.party(PLATFORM),Mint::SOL)));
    cases.push(("change_kept_by_the_market",CHANGE_PAYEE,swapped(last,false,3,&pool.party,Mint::SOL)));
    const ASSET:&str="for i in 0..2 { require_eq(mint[i],asset[i]); }";
    cases.push(("change_paid_in_the_base_asset",ASSET,swapped(last,false,3,&p.party(BOB),mint_of(&pool.base))));
    cases.push(("claim_paid_in_the_base_asset",ASSET,swapped(claim_c,false,2,&p.party(CREATOR),mint_of(&pool.base))));
    cases.push(("sell_order_that_holds_lamports",ASSET,swapped(sell,true,2,&pool.party,Mint::SOL)));
    cases.push(("buy_order_that_holds_base",ASSET,swapped(buy,true,2,&pool.party,mint_of(&pool.base))));
    cases.push(("buyer_paid_in_the_quote_asset",ASSET,swapped(buy,false,2,&p.party(ALICE),Mint::SOL)));
    cases.push(("seller_paid_in_the_base_asset",ASSET,swapped(sell,false,2,&p.party(ALICE),mint_of(&pool.base))));
    cases.push(("order_note_of_the_base_asset_of_another_market",ASSET,swapped(sell,true,2,&pool.party,mint_of(&MARKETS[1].2))));
    // Whose notes a market's transaction spends and makes: its own. An order somebody keeps under her own address
    // is not an order of the market, and a reserve is not anybody's.
    cases.push(("order_note_owned_by_its_maker",OWNER,swapped(buy,true,2,&p.party(ALICE),Mint::SOL)));
    cases.push(("order_note_of_another_market",OWNER,swapped(buy,true,2,&pool_of(1,p).party,Mint::SOL)));
    cases.push(("new_base_reserve_owned_by_the_trader",OWNER,swapped(buy,false,0,&p.party(ALICE),mint_of(&pool.base))));
    cases.push(("new_quote_reserve_owned_by_the_seller",OWNER,swapped(sell,false,1,&p.party(ALICE),Mint::SOL)));
    cases.push(("new_quote_reserve_owned_by_the_service",OWNER,swapped(buy_b,false,1,&p.party(SERVICE),Mint::SOL)));
    cases.push(("pool_reserve_after_graduation_owned_by_the_platform",OWNER,swapped(pool_buy,false,1,&p.party(PLATFORM),Mint::SOL)));
    // A note of the market under a key somebody holds: a reserve it spends, a reserve it creates, an order.
    let held=|o:&Op,input:bool,slot:usize|{let badkey=NullifierKey::from_secret([1;31]);let forged=ShieldedAddress::for_pda(&pool.address,badkey.pubkey().unwrap(),pool.party.address.viewing_pubkey);let mut x=o.app.clone();let n=if input{&o.inputs[slot]}else{&o.opened[slot]};
        let moved=circuit_note(&note(&forged,&badkey,n.utxo.asset,n.utxo.amount,n.leaf_index,n.utxo.blinding,if input&&slot==2{o.row.order.as_ref().map(|r|(r,p))}else{None}),&forged);if input{x.inputs[slot]=moved}else{x.outputs[slot]=moved}
        x.anchors=anchors_of(&x);rehash(&mut x);x};
    cases.push(("reserve_input_under_a_key_somebody_holds",POOL_KEY,held(buy,true,0)));
    cases.push(("reserve_output_under_a_key_somebody_holds",POOL_KEY,held(buy,false,0)));
    cases.push(("order_note_under_a_key_somebody_holds",POOL_KEY,held(buy,true,2)));
    // The locked liquidity under a key somebody holds: the quote reserve note of the graduated pool.
    cases.push(("graduated_quote_reserve_under_a_key_somebody_holds",POOL_KEY,held(last,false,1)));
    // ---- the pool key and the checkpoint. `buy_b` is the base case; everything except the named defect is consistent.
    const SEALED:&str="for i in 0..7 { require_eq(checkpoint[i],plain[i]+checkpoint_pad(pool_key[1],nonce,i as u64)); }";const SUCCESSOR:&str="require_eq((one-open-first)*(pool_key[1]-next_pool_key(pool_key[0])),z);";
    let add=&buy_b.app;let kn=add.pool_key[1];let other_key=add.pool_key[0]+f(1);
    let mut bad=add.clone();bad.pool_key=[other_key,next_pool_key(other_key)];bad.key[1]=key_commitment(bad.pool_key[1]);rehash(&mut bad);cases.push(("prior_pool_key_not_the_committed_one","require_eq((one-open)*(key[0]-key_commitment(pool_key[0])),z);",bad));
    // After the first move the next key is the successor of the prior one and no other: nobody who holds a key can
    // lock the others out, and nobody can be handed a key that reads backwards.
    let mut bad=add.clone();bad.pool_key[1]=kn+f(1);bad.key[1]=key_commitment(bad.pool_key[1]);rehash(&mut bad);cases.push(("next_pool_key_chosen_after_the_first_move",SUCCESSOR,bad));
    let mut bad=add.clone();bad.pool_key[1]=bad.pool_key[0];bad.key[1]=bad.key[0];rehash(&mut bad);cases.push(("pool_key_not_moved_forward",SUCCESSOR,bad));
    let mut bad=pool_buy.app.clone();bad.pool_key[1]=prf("a-key-of-somebody-else",0);bad.key[1]=key_commitment(bad.pool_key[1]);rehash(&mut bad);cases.push(("pool_key_replaced_after_graduation",SUCCESSOR,bad));
    // The freedom of the first move is the first move's: the second trade claims it.
    cases.push(("second_move_claims_to_be_the_first","require_eq(first*(request[0]-one),z);",{let mut x=add.clone();x.flags[7]=f(1);x.pool_key[1]=kn+f(1);x.key[1]=key_commitment(x.pool_key[1]);rehash(&mut x);x}));
    let mut bad=add.clone();bad.key[1]=bad.key[1]+f(1);rehash(&mut bad);cases.push(("next_key_commitment_wrong","require_eq(key[1],key_commitment(pool_key[1]));",bad));
    for (i,name) in ["checkpoint_base_reserve_altered","checkpoint_quote_reserve_altered","checkpoint_platform_fees_altered","checkpoint_creator_fees_altered","checkpoint_state_salt_altered","checkpoint_base_blinding_altered","checkpoint_quote_blinding_altered"].into_iter().enumerate(){let mut bad=add.clone();bad.checkpoint[i]=bad.checkpoint[i]+f(1);cases.push((name,SEALED,bad));}
    let mut bad=add.clone();let m=sealed(&bad);for i in 0..7{bad.checkpoint[i]=m[i]+checkpoint_pad(kn,bad.anchors[4]+f(1),i as u64);}cases.push(("checkpoint_sealed_for_another_transaction",SEALED,bad));
    let mut bad=add.clone();let kp=bad.pool_key[0];let m=sealed(&bad);encrypt(&mut bad,kp,m);cases.push(("checkpoint_under_the_prior_key",SEALED,bad));
    let mut bad=add.clone();let m=[bad.old[0],bad.old[1],bad.old[2],bad.old[3],bad.salt[0],bad.inputs[0].blinding,bad.inputs[1].blinding];encrypt(&mut bad,kn,m);cases.push(("checkpoint_of_the_prior_state",SEALED,bad));
    let mut bad=add.clone();let mut m=sealed(&bad);m.swap(2,3);encrypt(&mut bad,kn,m);cases.push(("checkpoint_with_the_two_ledgers_swapped",SEALED,bad));
    let mut bad=add.clone();let mut m=sealed(&bad);m[1]=m[1]+m[2]+m[3];m[2]=f(0);m[3]=f(0);encrypt(&mut bad,kn,m);cases.push(("checkpoint_with_the_fees_folded_into_the_reserve",SEALED,bad));
    let mut bad=add.clone();let mut m=sealed(&bad);m.swap(5,6);encrypt(&mut bad,kn,m);cases.push(("checkpoint_blindings_swapped",SEALED,bad));
    // The checkpoint of the first move under the successor of the opening key, which whoever opened the market can
    // compute, while the statement commits to the key the move chose.
    {let mut bad=buy.app.clone();let k=next_pool_key(bad.pool_key[0]);let m=sealed(&bad);encrypt(&mut bad,k,m);cases.push(("checkpoint_of_the_first_move_under_a_key_the_opener_knows",SEALED,bad));}
    // ---- what was paid, sealed for the one who was paid
    const RESULT:&str="for i in 0..4 { require_eq(result[i],moved*(paid[i]+result_pad(secret,anchors[4],i as u64))); }";
    for (i,name) in ["result_amount_altered","result_blinding_altered","result_change_altered","result_change_blinding_altered"].into_iter().enumerate(){let mut bad=last.app.clone();bad.result[i]=bad.result[i]+f(1);cases.push((name,RESULT,bad));}
    // A fill whose result only a holder of the pool key could open, one sealed with a secret nobody was given, one
    // sealed for another transaction, and one that tells the trader another amount than she was paid.
    {let mut bad=buy.app.clone();let m=paid(&bad);let k=bad.pool_key[1];seal_result(&mut bad,k,m);cases.push(("result_of_a_fill_sealed_with_the_pool_key",RESULT,bad));}
    {let mut bad=buy.app.clone();let m=paid(&bad);seal_result(&mut bad,prf("a-secret-nobody-was-given",0),m);cases.push(("result_of_a_fill_sealed_with_a_secret_nobody_was_given",RESULT,bad));}
    {let mut bad=sell.app.clone();let m=paid(&bad);let s=result_secret(&bad);for i in 0..4{bad.result[i]=m[i]+result_pad(s,bad.anchors[4]+f(1),i as u64);}cases.push(("result_sealed_for_another_transaction",RESULT,bad));}
    {let mut bad=sell.app.clone();let mut m=paid(&bad);m[0]=m[0]+f(1);let s=result_secret(&bad);seal_result(&mut bad,s,m);cases.push(("result_that_tells_the_seller_another_amount",RESULT,bad));}
    {let mut bad=last.app.clone();let mut m=paid(&bad);m[2]=f(0);m[3]=f(0);let s=result_secret(&bad);seal_result(&mut bad,s,m);cases.push(("result_that_hides_the_change",RESULT,bad));}
    {let mut bad=buy.app.clone();let mut m=paid(&bad);m[1]=bad.outputs[0].blinding;let s=result_secret(&bad);seal_result(&mut bad,s,m);cases.push(("result_with_the_blinding_of_another_note",RESULT,bad));}
    // A claim's result is for a holder of the pool key, under the key of the state it leads to.
    {let mut bad=claim_c.app.clone();let m=paid(&bad);let k=bad.pool_key[0];seal_result(&mut bad,k,m);cases.push(("result_of_a_claim_under_the_prior_key",RESULT,bad));}
    {let mut bad=claim_p.app.clone();bad.result=[f(0);4];cases.push(("claim_without_a_result",RESULT,bad));}
    {let mut bad=open.app.clone();bad.result[0]=f(1);cases.push(("opening_with_a_result",RESULT,bad));}
    cases
}

/// Witnesses the refund relation must refuse, each with the constraint that must be the first it does not satisfy.
fn refund_negatives(p:&Parties,plan:&Plan)->Vec<(&'static str,&'static str,OrderRefundInputs)>{
    let by=|name:&str|plan.refunds.iter().find(|r|r.name==name).unwrap_or_else(||panic!("{name}"));
    let lamports=by("t300_refund_buy");let tokens=by("t300_refund_sell");let pool=pool_of(0,p);let mut cases:Vec<(&'static str,&'static str,OrderRefundInputs)>=Vec::new();
    // The same refund with one value changed, and the private hash and the result computed again over what is there.
    let edited=|r:&Refund,edit:&dyn Fn(&mut OrderRefundInputs)|{let mut x=r.app.clone();edit(&mut x);reseal_refund(&mut x);x};
    // The same refund of an order with other terms: the note spent commits to them.
    let reordered=|r:&Refund,edit:&dyn Fn(&mut [Field;6])|{let mut x=r.app.clone();edit(&mut x.order);x.spent.ring_data_hash=order_hash(x.order);reseal_refund(&mut x);x};
    let other_ring=field(&spr_transaction::utxo::program_id_proof_input_hash(&Some(Address::new_from_array([76;32]))).unwrap());
    let two64=Field::from(1u128<<64);let two128=Field::from(1u128<<127)*f(2);
    // ---- when
    const LAPSED:&str="r64(not_before-order[2]-f(1));";const SLOTS:&str="r64(order[2]);r64(not_before);";
    // The order's last slot is 330. A refund that may land in slot 330 could land while the order can still be filled.
    cases.push(("refund_in_the_last_slot_of_the_order",LAPSED,edited(lamports,&|x|{x.not_before=x.order[2];})));
    cases.push(("refund_long_before_the_order_lapses",LAPSED,edited(lamports,&|x|{x.not_before=f(1);})));
    cases.push(("refund_whose_first_slot_is_no_slot",SLOTS,edited(lamports,&|x|{x.not_before=x.not_before+two64;})));
    // An order whose last slot is no slot never lapses: its maker wrote that, and nobody can unwrite it.
    cases.push(("refund_of_an_order_whose_last_slot_is_no_slot",SLOTS,reordered(lamports,&|o|{o[2]=o[2]+two64;})));
    // ---- what is paid back
    const IS_AN_ORDER:&str="require_eq(spent.ring_data_hash,poseidon(&[f(ORDER_DOMAIN),order[0],order[1],order[2],order[3],poseidon(&[order[4],order[5]]).unwrap()]).unwrap());";
    // The terms a refund states are the ones the note commits to: not an earlier last slot, so that it could be paid
    // back while it can still be filled, and not another address.
    cases.push(("refund_that_states_an_earlier_last_slot",IS_AN_ORDER,edited(lamports,&|x|{x.order[2]=f(100);x.not_before=f(101);})));
    cases.push(("refund_that_states_another_address",IS_AN_ORDER,{let mut x=lamports.app.clone();x.order[4]=p.owner_hash(BOB);x.order[5]=p.viewing_hash(BOB);
        let b=p.party(BOB);x.paid=circuit_note(&note(&b.address,&b.key,Mint::SOL,lamports.opened.utxo.amount,lamports.opened.leaf_index,lamports.opened.utxo.blinding,None),&b.address);reseal_refund(&mut x);x}));
    cases.push(("refund_that_states_another_nonce",IS_AN_ORDER,edited(lamports,&|x|{x.order[3]=x.order[3]+f(1);})));
    // A reserve note carries no ring data. No terms hash to nothing: the liquidity cannot be "paid back" to anybody.
    {let reserve=&plan.ops.iter().find(|o|o.name=="t300_pool_sell").unwrap().opened[1];let a=p.party(ALICE);let mut x=lamports.app.clone();x.spent=circuit_note(reserve,&pool.party.address);
     x.paid=circuit_note(&note(&a.address,&a.key,Mint::SOL,reserve.utxo.amount,lamports.opened.leaf_index,lamports.opened.utxo.blinding,None),&a.address);reseal_refund(&mut x);cases.push(("refund_of_the_quote_reserve",IS_AN_ORDER,x));}
    {let reserve=&plan.ops.iter().find(|o|o.name=="t300_pool_sell").unwrap().opened[0];let a=p.party(ALICE);let mut x=tokens.app.clone();x.spent=circuit_note(reserve,&pool.party.address);
     x.paid=circuit_note(&note(&a.address,&a.key,reserve.utxo.asset,reserve.utxo.amount,tokens.opened.leaf_index,tokens.opened.utxo.blinding,None),&a.address);reseal_refund(&mut x);cases.push(("refund_of_the_base_reserve",IS_AN_ORDER,x));}
    cases.push(("refund_to_another_wallet","require_eq(paid.owner.hash().unwrap(),order[4]);",{let mut x=lamports.app.clone();let b=p.party(BOB);
        x.paid=circuit_note(&note(&b.address,&b.key,Mint::SOL,lamports.opened.utxo.amount,lamports.opened.leaf_index,lamports.opened.utxo.blinding,None),&b.address);reseal_refund(&mut x);x}));
    cases.push(("refund_to_the_service","require_eq(paid.owner.hash().unwrap(),order[4]);",{let mut x=tokens.app.clone();let b=p.party(SERVICE);
        x.paid=circuit_note(&note(&b.address,&b.key,tokens.opened.utxo.asset,tokens.opened.utxo.amount,tokens.opened.leaf_index,tokens.opened.utxo.blinding,None),&b.address);reseal_refund(&mut x);x}));
    const SAME_AMOUNT:&str="require_eq(Field::from(paid.amount),Field::from(spent.amount));";const SAME_ASSET:&str="for i in 0..2 { require_eq(back[i],held[i]); }";
    cases.push(("refund_of_one_lamport_less",SAME_AMOUNT,edited(lamports,&|x|{x.paid.amount-=1;})));
    cases.push(("refund_of_one_unit_more",SAME_AMOUNT,edited(tokens,&|x|{x.paid.amount+=1;})));
    cases.push(("refund_of_lamports_paid_in_tokens",SAME_ASSET,edited(lamports,&|x|{x.paid.asset=pool.base;})));
    cases.push(("refund_of_tokens_paid_in_lamports",SAME_ASSET,edited(tokens,&|x|{x.paid.asset=[0;32];})));
    cases.push(("refund_of_a_note_that_holds_nothing","r64(Field::from(spent.amount)-f(1));",edited(lamports,&|x|{x.spent.amount=0;x.paid.amount=0;})));
    // ---- whose note, in which ring
    {let a=p.party(ALICE);let mut x=lamports.app.clone();x.spent=circuit_note(&note(&a.address,&a.key,Mint::SOL,lamports.spent.utxo.amount,lamports.spent.leaf_index,lamports.spent.utxo.blinding,Some((&lamports.order,p))),&a.address);reseal_refund(&mut x);
     cases.push(("refund_of_a_note_that_is_not_the_markets","for i in 0..2 { require_eq(owner[i],pool[i]); }",x));}
    cases.push(("refund_from_another_market","for i in 0..2 { require_eq(owner[i],pool[i]); }",edited(lamports,&|x|{x.pool=limbs(pool_of(1,p).address.as_array());})));
    {let badkey=NullifierKey::from_secret([1;31]);let forged=ShieldedAddress::for_pda(&pool.address,badkey.pubkey().unwrap(),pool.party.address.viewing_pubkey);let mut x=lamports.app.clone();
     x.spent=circuit_note(&note(&forged,&badkey,Mint::SOL,lamports.spent.utxo.amount,lamports.spent.leaf_index,lamports.spent.utxo.blinding,Some((&lamports.order,p))),&forged);reseal_refund(&mut x);
     cases.push(("refund_of_a_note_under_a_key_somebody_holds","require_eq(spent.owner.nullifier_pk(),pool_nk);",x));}
    cases.push(("refund_market_limb_of_129_bits","r128(pool[0]);r128(pool[1]);",edited(lamports,&|x|{x.pool[1]=x.pool[1]+two128;})));
    cases.push(("refund_in_the_default_ring","require(ring!=z);",edited(lamports,&|x|{x.ring=f(0);x.spent.ring_program_id=f(0);x.paid.ring_program_id=f(0);})));
    cases.push(("refund_stated_for_another_ring","require_eq(spent.ring_program_id,ring);",edited(lamports,&|x|{x.ring=other_ring;})));
    cases.push(("refund_paid_into_another_ring","require_eq(paid.ring_program_id,ring);",edited(lamports,&|x|{x.paid.ring_program_id=other_ring;})));
    cases.push(("refund_paid_into_the_default_ring","require_eq(paid.ring_program_id,ring);",edited(tokens,&|x|{x.paid.ring_program_id=f(0);})));
    // ---- what kind of notes
    cases.push(("refund_of_a_note_with_data","require_eq(spent.data_hash,z);",edited(lamports,&|x|{x.spent.data_hash=f(1);})));
    cases.push(("refund_paid_as_a_note_with_data","require_eq(paid.data_hash,z);",edited(lamports,&|x|{x.paid.data_hash=f(1);})));
    // What is paid back is a plain note: not an order again, which would wait in the market under terms nobody chose.
    cases.push(("refund_paid_as_an_order","require_eq(paid.ring_data_hash,z);",edited(lamports,&|x|{x.paid.ring_data_hash=x.spent.ring_data_hash;})));
    cases.push(("refund_of_a_padding_note","require_eq(Field::from(spent.domain),Field::from(Utxo::default().domain));",edited(lamports,&|x|{x.spent.domain=spr_interface::DUMMY_DOMAIN;})));
    cases.push(("refund_paid_as_a_padding_note","require_eq(Field::from(paid.domain),Field::from(Utxo::default().domain));",edited(lamports,&|x|{x.paid.domain=spr_interface::DUMMY_DOMAIN;})));
    // ---- the transaction and the result
    const TX:&str="require_eq(private_tx_hash,poseidon(&[ih,oh,z,private_blinding]).unwrap());";const RESULT:&str="require_eq(result,paid.blinding+poseidon(&[f(RESULT_DOMAIN),spent.blinding,private_tx_hash,z]).unwrap());";
    {let mut x=lamports.app.clone();x.private_blinding=x.private_blinding+f(1);cases.push(("refund_private_hash_of_another_transaction",TX,x));}
    {let mut x=lamports.app.clone();x.private_tx_hash=tokens.app.private_tx_hash;x.result=x.paid.blinding+result_pad(x.spent.blinding,x.private_tx_hash,0);cases.push(("refund_stated_for_another_transaction",TX,x));}
    {let mut x=lamports.app.clone();x.spent.blinding=x.spent.blinding+f(1);x.result=x.paid.blinding+result_pad(x.spent.blinding,x.private_tx_hash,0);cases.push(("refund_of_another_note_than_the_transaction_spends",TX,x));}
    cases.push(("refund_private_hash_without_a_blinding","require(private_blinding!=z);",edited(lamports,&|x|{x.private_blinding=f(0);})));
    {let mut x=lamports.app.clone();x.result=x.result+f(1);cases.push(("refund_result_altered",RESULT,x));}
    {let mut x=lamports.app.clone();x.result=x.paid.blinding+result_pad(prf("a-secret-nobody-was-given",1),x.private_tx_hash,0);cases.push(("refund_result_sealed_with_a_secret_its_maker_does_not_have",RESULT,x));}
    {let mut x=tokens.app.clone();x.result=x.spent.blinding+result_pad(x.spent.blinding,x.private_tx_hash,0);cases.push(("refund_result_with_the_blinding_of_another_note",RESULT,x));}
    cases
}

#[test]
fn relations_and_fixtures(){
    // libtest prints its "test <name> ... " prefix without a newline; keep every marker on its own line.
    println!("V49A phase relations_and_fixtures");
    let out=PathBuf::from(std::env::var("GHOST_V49A_OUT").unwrap()).join("fixtures");fs::create_dir(&out).unwrap();
    // The relation's constants are the stated profile, and the two relations read an order and seal a result alike.
    assert_eq!((SUPPLY,START_VALUATION,GRADUATION_VALUATION,STEEPNESS,CREATOR_SHARE[0]*100,wide(PRICE_UNIT)),(STATED_SUPPLY,STATED_START,STATED_END,STATED_END/STATED_START-1,STATED_CREATOR_PERCENT*CREATOR_SHARE[1],STATED_PRICE_UNIT),"the relation's constants are not the stated profile");
    assert!(!above_the_graduation_valuation(GRADUATION_QUOTE)&&above_the_graduation_valuation(GRADUATION_QUOTE+1),"the relation's graduation amount is not the last lamport before a valuation above 420 SOL");
    assert_eq!(MARKETS.map(|m|m.1),[STATED_FEES[1],STATED_FEES[0],STATED_FEES[2]]);
    assert_eq!(refund::ORDER_DOMAIN,ORDER_DOMAIN,"the two relations read one kind of order");
    assert_eq!(spr_circuit::poseidon(&[f(refund::RESULT_DOMAIN),f(11),f(12),f(0)]).unwrap(),result_pad(f(11),f(12),0),"the two relations seal what they pay alike");
    let p=Parties::new();let plan=plan(&p);let ops=&plan.ops;
    // One buy that takes a fresh market to graduation, per fee tier: an order that holds exactly what completes the
    // curve is used whole, and an order that holds one SOL more gets that SOL back.
    for (_,bps,_) in MARKETS{
        let o=open(0,bps);let gross=gross_for(GRADUATION_QUOTE,bps);let b=trade(&o,any(SIDE_BUY,ALICE),gross);by_the_stated_rules(&o,"one buy to graduation");by_the_stated_rules(&b,"one buy to graduation");
        assert_eq!((b.new[1],b.phase,b.delta[0]+b.new[0],b.change),(GRADUATION_QUOTE,[CURVE,POOL],SUPPLY,0));
        let more=trade(&o,any(SIDE_BUY,ALICE),gross+1_000_000_000);by_the_stated_rules(&more,"one buy to graduation with change");assert_eq!((more.new,more.delta,more.change),(b.new,b.delta,1_000_000_000));
        // The price there, as the curve states it and as the pool will: both value the supply at 420 SOL to the lamport.
        let (x,y,_)=sides(b.new[0],b.new[1],CURVE);let by_curve=y*wide(SUPPLY)/x;let by_pool=wide(b.new[1])*wide(SUPPLY)/wide(b.new[0]);
        assert!(by_curve==wide(GRADUATION_VALUATION)-1&&by_pool==wide(GRADUATION_VALUATION)-1,"valuation at graduation: {by_curve} {by_pool}");
        println!("GHOST V49A CURVE COMPLETED BY ONE BUY fee_bps={bps} paid={gross} fee={} raised={} sold={} left_in_the_pool={} valuation_before={} valuation_after={}",b.delta[1],b.new[1],b.delta[0],b.new[0],START_VALUATION,by_pool);
    }
    let join=|v:Vec<String>|v.join(",");let terms=|o:&Option<Order>|o.map(|o|[o.side,o.limit,o.expiry,o.nonce,o.who as u64]).unwrap_or([0;5]);
    let mut manifest=String::new();let mut econ=String::new();
    for o in ops{
        assert!(!refused(&o.app),"the market relation refused {}",o.name);write_fixture(&out,&o.name,&o.app);let r=&o.row;let (n_in,n_out,shape)=shape_of(r);
        manifest.push_str(&format!("{} market={} op={} payee={} version={} phase={}>{} inputs={} outputs={} shape={}x{} order_leaf={} first_leaf={} private_tx_hash={} nullifiers={} utxo_hashes={}\n",o.name,MARKETS[o.market].0,r.op,ROLES[r.payee].0,r.version,r.phase[0],r.phase[1],n_in,n_out,shape.0,shape.1,
            o.inputs.get(2).map(|n|n.leaf_index.to_string()).unwrap_or("-".into()),o.next_index,hex(&to_bytes(&o.app.anchors[4])),join(o.inputs.iter().map(|n|hex(&n.nullifier)).collect()),join(o.opened.iter().map(|n|hex(&n.utxo_hash)).collect())));
        let vals=r.old.into_iter().chain(r.new).chain(r.phase).chain([r.op,r.version,r.window[0],r.window[1],r.amount,r.change]).chain(r.delta).chain(r.aux).chain(r.flags).chain([r.bps,r.payee as u64]).chain(terms(&r.order));
        econ.push_str(&o.name);for v in vals{econ.push_str(&format!(" {v}"));}econ.push('\n');
        println!("GHOST V49A MARKET RELATION ACCEPTED {} version={} phase={} notes={}>{} shape={}x{} by_the_stated_rules=true",o.name,r.version+1,r.phase[1],n_in,n_out,shape.0,shape.1);
    }
    fs::write(out.join("operations.txt"),manifest).unwrap();fs::write(out.join("economics.txt"),econ).unwrap();
    // The two orders nobody filled, paid back.
    let mut list=String::new();
    for r in &plan.refunds{
        assert!(!refund_refused(&r.app),"the refund relation refused {}",r.name);write_refund(&out,&r.name,&r.app);let o=&r.order;assert!(r.not_before>o.expiry);
        list.push_str(&format!("{} market={} maker={} side={} limit={} last_slot={} nonce={} amount={} not_before={} order_leaf={} first_leaf={} private_tx_hash={} nullifier={} utxo_hash={}\n",r.name,MARKETS[r.market].0,ROLES[o.who].0,o.side,o.limit,o.expiry,o.nonce,r.spent.utxo.amount,r.not_before,
            r.spent.leaf_index,r.next_index,hex(&to_bytes(&r.app.private_tx_hash)),hex(&r.spent.nullifier),hex(&r.opened.utxo_hash)));
        println!("GHOST V49A REFUND RELATION ACCEPTED {} last_slot={} not_before={} notes=1>1 shape=1x2",r.name,o.expiry,r.not_before);
    }
    fs::write(out.join("refunds.txt"),list).unwrap();
    // Exactly at the edge of a rule a relation accepts; one unit further (among the refused witnesses below) it does not.
    let edges=limits(&plan,&p);let mut list=String::new();
    for (name,row,x) in &edges{
        if let Some(row)=row{by_the_stated_rules(row,name);assert_eq!(x.aux,row.aux.map(f),"{name}: remainders of the row");}
        let mut y=x.clone();matched(&mut y);assert_eq!(y.aux,x.aux,"{name}: remainders");
        assert!(!refused(x),"the market relation refused the transition at a limit {name}");write_fixture(&out,&format!("limit_{name}"),x);list.push_str(&format!("{name}\n"));
        println!("GHOST V49A MARKET RELATION ACCEPTED AT A LIMIT {name}");
    }
    fs::write(out.join("limits.txt"),list).unwrap();
    let refund_edges=refund_limits(&plan);let mut list=String::new();
    for (name,x) in &refund_edges{
        assert!(!refund_refused(x),"the refund relation refused the refund at a limit {name}");write_refund(&out,&format!("limit_{name}"),x);list.push_str(&format!("{name}\n"));
        println!("GHOST V49A REFUND RELATION ACCEPTED AT A LIMIT {name}");
    }
    fs::write(out.join("refund-limits.txt"),list).unwrap();
    // Who there is: the three markets with their mints, and every role's Solana address, nullifier key and viewing key.
    let mut pools=String::new();for m in 0..3{let pool=pool_of(m,&p);pools.push_str(&format!("{} {} {} {}\n",MARKETS[m].0,pool.bps,hex(pool.address.as_array()),hex(&pool.base)));}fs::write(out.join("pools.txt"),pools).unwrap();
    let mut roles=String::new();for (i,(role,_)) in ROLES.iter().enumerate(){let a=p.party(i).address;roles.push_str(&format!("{role} {} {} {}\n",hex(p.address(i).as_array()),hex(&a.nullifier_pubkey),hex(a.viewing_pubkey.as_bytes())));}fs::write(out.join("roles.txt"),roles).unwrap();
    fs::write(out.join("ring.txt"),format!("{} {}\n",hex(&RING),hex(&to_bytes(&ring())))).unwrap();
    let mut leaves=Vec::new();for n in &plan.funded{leaves.extend_from_slice(&n.utxo_hash);}fs::write(out.join("creation-leaves.bin"),leaves).unwrap();
    // What the first market's fees came to: all of it was claimed.
    let end=&ops.iter().filter(|o|o.market==0).last().unwrap().row;assert_eq!((end.new[2],end.new[3]),(0,0));
    // An accepted transition carries the remainders its own numbers imply.
    for o in ops{let mut x=o.app.clone();matched(&mut x);assert_eq!(x.aux,o.app.aux,"{}: remainders",o.name);}
    let cases=negatives(&p,&plan,&edges);let refund_cases=refund_negatives(&p,&plan);
    // Each is refused at one line of a relation source: the first constraint it does not satisfy. The relations' own
    // checks report the line; `require` of the SDK's circuit library reports it in its message.
    let at:std::sync::Arc<std::sync::Mutex<Vec<(String,u32)>>>=Default::default();let sink=at.clone();
    let hook=std::panic::take_hook();std::panic::set_hook(Box::new(move |info|{
        let l=info.location().unwrap();let (mut file,mut line)=(l.file().to_string(),l.line());
        let said=info.payload().downcast_ref::<String>().cloned().or_else(||info.payload().downcast_ref::<&str>().map(|s|s.to_string())).unwrap_or_default();
        if let Some(rest)=said.strip_prefix("requirement failed at "){let mut parts=rest.split(' ').next().unwrap().rsplitn(3,':');parts.next();line=parts.next().unwrap().parse().unwrap();file=parts.next().unwrap().to_string();}
        sink.lock().unwrap().push((file,line));}));
    let results:Vec<bool>=cases.iter().map(|(_,_,x)|refused(x)).collect();let refund_results:Vec<bool>=refund_cases.iter().map(|(_,_,x)|refund_refused(x)).collect();std::panic::set_hook(hook);
    for ((name,_,_),ok) in cases.iter().zip(&results){assert!(*ok,"the market relation accepted {name}");}
    for ((name,_,_),ok) in refund_cases.iter().zip(&refund_results){assert!(*ok,"the refund relation accepted {name}");}
    let at=at.lock().unwrap().clone();assert_eq!(at.len(),cases.len()+refund_cases.len(),"one refusal per witness");
    let read=|file:&str|fs::read_to_string(Path::new(env!("CARGO_MANIFEST_DIR")).join(file)).unwrap();
    let source=read("../circuit/src/lib.rs");let source:Vec<&str>=source.lines().collect();let refund_source=read("../refund/src/lib.rs");let refund_source:Vec<&str>=refund_source.lines().collect();
    let mut names=String::new();let mut seen=HashSet::new();
    for ((name,constraint,x),(file,line)) in cases.iter().zip(&at){
        assert!(seen.insert(*name),"{name} twice");
        assert!(file.ends_with("circuit/src/lib.rs"),"{name}: refused outside the market relation source, at {file}:{line}");
        let text=source[*line as usize-1].trim();assert!(text.contains(constraint),"{name}: refused at line {line}, `{text}`, and not at `{constraint}`");
        write_fixture(&out,name,x);names.push_str(&format!("{name} {line}\n"));println!("GHOST V49A MARKET RELATION REFUSED {name} at line {line}: {text}");
    }
    fs::write(out.join("negatives.txt"),names).unwrap();
    let mut names=String::new();
    for ((name,constraint,x),(file,line)) in refund_cases.iter().zip(&at[cases.len()..]){
        assert!(seen.insert(*name)&&name.starts_with("refund_"),"{name} twice, or not named as a refund");
        assert!(file.ends_with("refund/src/lib.rs"),"{name}: refused outside the refund relation source, at {file}:{line}");
        let text=refund_source[*line as usize-1].trim();assert!(text.contains(constraint),"{name}: refused at line {line}, `{text}`, and not at `{constraint}`");
        write_refund(&out,name,x);names.push_str(&format!("{name} {line}\n"));println!("GHOST V49A REFUND RELATION REFUSED {name} at line {line}: {text}");
    }
    fs::write(out.join("refund-negatives.txt"),names).unwrap();
    // Recovery. For each transition: the statement and the key of its successor state give back the reserves, both
    // fee ledgers, the state salt and both reserve notes, and those notes are exactly what the next transition of
    // that market spends. A key that is one step behind, one step ahead or simply wrong opens nothing; nor does the
    // key that whoever opened the market could compute for the state after the first move.
    let mut keys=String::new();let mut reopened=0;
    for (i,o) in ops.iter().enumerate(){
        let pool=pool_of(o.market,&p);let public=statement(&o.app);let version=o.row.version+1;let k=pool_key(o.market,version);
        keys.push_str(&format!("{} {} {}\n",MARKETS[o.market].0,version,hex(&to_bytes(&k))));
        let (x,salt,notes)=reopen(&public,k,&pool,o.next_index).unwrap_or_else(||panic!("{}: the checkpoint does not reopen",o.name));
        assert_eq!(x,o.row.new,"{}: reopened state",o.name);assert_eq!(salt,o.app.salt[1]);assert_eq!(notes.len(),2);
        let next=ops.get(i+1).filter(|n|n.market==o.market);
        if let Some(next)=next{
            for j in 0..2{assert_eq!(notes[j].nullifier,next.inputs[j].nullifier,"{}: reopened reserve note {j} is what {} spends",o.name,next.name);assert_eq!(notes[j].utxo_hash,next.inputs[j].utxo_hash);assert_eq!(notes[j].leaf_index,next.inputs[j].leaf_index);}
            assert_eq!(key_commitment(k),next.app.key[0],"{}: the next transition proves knowledge of this key",o.name);
        }
        let wrong=[("previous",if version==1{f(0)}else{pool_key(o.market,version-1)}),("next",next_pool_key(k)),("other",k+f(1)),("of another market",pool_key((o.market+1)%3,version)),("the opener could compute",(1..version).fold(pool_key(o.market,1),|key,_|next_pool_key(key)))];
        for (label,wrong) in wrong{
            if version==1&&label=="the opener could compute"{assert_eq!(wrong,k);continue}
            assert!(reopen(&public,wrong,&pool,o.next_index).is_none(),"{}: the key {label} reopened the checkpoint",o.name);
            assert!(opens(&public,decrypt(&public,wrong),&pool,o.next_index).is_none(),"{}: elements decrypted with the key {label} passed the commitment checks",o.name);
        }
        println!("GHOST V49A CHECKPOINT REOPENED {} version={} reserve_notes=2 next_spends_them={} wrong_keys_refused={}",o.name,version,next.is_some(),if version==1{4}else{5});
        // What it paid: the one who was paid opens the note and the change from the statement alone, ready to spend,
        // whatever the body of the shielded pool transaction says. Nobody else does.
        let outputs:Vec<[u8;32]>=o.opened[2..].iter().map(|n|n.utxo_hash).collect();let payee=p.party(o.row.payee);let leaf=o.next_index+2;
        match o.row.op{
            OPEN=>assert!((0..4).all(|j|fe_of(&public,AT_RESULT+j)==f(0)),"{}: an opening pays nobody",o.name),
            BUY|SELL=>{
                let secret=field(&o.inputs[2].utxo.blinding);let asset=if o.row.op==BUY{mint_of(&pool.base)}else{Mint::SOL};
                let notes=paid_notes(&public,secret,&payee,asset,&outputs,leaf).unwrap_or_else(||panic!("{}: its maker does not reopen what the fill paid her",o.name));
                assert_eq!(notes.len(),if o.row.change>0{2}else{1});for (n,made) in notes.iter().zip(&o.opened[2..]){assert_eq!((n.nullifier,n.utxo.amount,n.leaf_index),(made.nullifier,made.utxo.amount,made.leaf_index),"{}: a reopened note is the one that was made",o.name);}
                assert_eq!((notes[0].utxo.amount,notes.get(1).map(|n|n.utxo.amount).unwrap_or(0)),(o.row.delta[0],o.row.change));
                // The pool key, the blinding of another order note and a neighbour of the right secret open nothing; and
                // the right secret opens nothing for another wallet.
                let other=p.party(if o.row.payee==ALICE{BOB}else{ALICE});
                for wrong in [k,field(&ops.iter().filter(|x|x.inputs.len()==3&&x.name!=o.name).next().unwrap().inputs[2].utxo.blinding),secret+f(1)]{assert!(paid_notes(&public,wrong,&payee,asset,&outputs,leaf).is_none(),"{}: another secret reopened what was paid",o.name);}
                assert!(paid_notes(&public,secret,&other,asset,&outputs,leaf).is_none(),"{}: another wallet reopened what was paid",o.name);
                println!("GHOST V49A PAYMENT REOPENED {} by={} with=the_blinding_of_its_order_note notes={} wrong_secrets_refused=3",o.name,ROLES[o.row.payee].0,notes.len());reopened+=1;
            }
            _=>{
                let notes=paid_notes(&public,k,&payee,Mint::SOL,&outputs,leaf).unwrap_or_else(||panic!("{}: a holder of the pool key does not reopen what the claim paid",o.name));
                assert_eq!((notes.len(),notes[0].nullifier,notes[0].utxo.amount),(1,o.opened[2].nullifier,o.row.amount));
                for wrong in [pool_key(o.market,version-1),next_pool_key(k),k+f(1)]{assert!(paid_notes(&public,wrong,&payee,Mint::SOL,&outputs,leaf).is_none(),"{}: another key reopened what the claim paid",o.name);}
                println!("GHOST V49A PAYMENT REOPENED {} by={} with=the_pool_key notes=1 wrong_secrets_refused=3",o.name,ROLES[o.row.payee].0);reopened+=1;
            }
        }
    }
    fs::write(out.join("pool-keys.txt"),keys).unwrap();
    // A refund: its maker opens the note paid back with the blinding of the order note she made.
    for r in &plan.refunds{
        let public=refund_statement(&r.app);let maker=p.party(r.order.who);let open=|secret:Field|{let b=fe_of(&public,5)-result_pad(secret,fe_of(&public,4),0);note(&maker.address,&maker.key,r.spent.utxo.asset,r.spent.utxo.amount,r.next_index,to_bytes(&b),None)};
        let n=open(field(&r.spent.utxo.blinding));assert_eq!((n.utxo_hash,n.nullifier),(r.opened.utxo_hash,r.opened.nullifier),"{}: its maker does not reopen what was paid back",r.name);
        assert_ne!(open(field(&r.spent.utxo.blinding)+f(1)).utxo_hash,r.opened.utxo_hash);
        println!("GHOST V49A PAYMENT REOPENED {} by={} with=the_blinding_of_its_order_note notes=1 wrong_secrets_refused=1",r.name,ROLES[r.order.who].0);reopened+=1;
    }
    println!("GHOST V49A RELATIONS AND FIXTURES EXPORTED markets=3 transitions={} refunds={} limits={} refund_limits={} refused={} refunds_refused={} stated_rules=HELD checkpoints_reopened={} payments_reopened={} leaves={}",ops.len(),plan.refunds.len(),edges.len(),refund_edges.len(),cases.len(),refund_cases.len(),ops.len(),reopened,plan.leaves);
}
V49A_HOST_RUST
cat > "$C/check.py" <<'V49A_CHECK_PY'
"""V49A separate reconciliation of the market-door fixtures. Shares no code with the Rust test or the relations.

It states the launch profile and the rules of an order in plain numbers; holds its pricing against every trade
V47A FIX1 proved (the gate carries that gate's numbers); computes the three markets again from a list of orders,
in plain integers; decodes every public statement and every witness; recomputes with its own Poseidon the order
commitments, the state hashes, every note commitment and nullifier of the market, the private transaction hashes
and the pool key schedule; decrypts every checkpoint and accepts it only if it opens the proven state and both
reserve notes; opens what every transition and every refund paid with the secret of the one who was paid, and
with no other; follows the base supply and the lamports through every transition and refund; applies its own
rules to the transitions exactly at a limit and to the unit beyond each; searches what a transition publishes for
the numbers it must hide; and holds the circuit tool's refusal of every refused witness against the line of the
relation that the native run named.
It verifies no proof: the circuit tool did, and its verdicts are read from the evidence.
"""
import hashlib, json, re, sys
from pathlib import Path

c = Path(sys.argv[1]); e = c / 'evidence'; fx = c / 'fixtures'
sha = lambda b: hashlib.sha256(b).digest()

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
    part = fee * CREATOR_PERCENT // 100; left = fee * CREATOR_PERCENT - 100 * part; assert left % 10 == 0   # the relation states the share as 3 / 10
    return dict(s, platform=s['platform'] + fee - part, creator=s['creator'] + part), part, left // 10
def payment_for(net, bps):
    """The least payment whose amount after the fee is exactly `net`."""
    guess = -(-net * 10000 // (10000 - bps)); found = [p for p in range(guess - 3, guess + 4) if p - fee_of(p, bps) == net]
    assert found and found[0] - 1 - fee_of(found[0] - 1, bps) < net, 'no least payment nets exactly that'; return found[0]
def buy(s, bps, held, limit=2**64 - 1, last_slot=2**64 - 1, lands=0, whole=False):
    """The fill of a buy order that holds `held` lamports: the fee comes out of what is used, the price is rounded
    down, and on the curve no more is used than completes it. `whole` uses the whole order regardless (what V47A
    FIX1's buyers, who named their own amount, did; this gate refuses it past the end of the curve)."""
    need(s['phase'] in (CURVE, POOL) and bps in TIERS and held >= 1, 'request'); need(0 <= limit < 2**64 and 0 <= last_slot < 2**64, 'an order whose limit or last slot is no 64-bit number')
    need(lands <= last_slot, 'the order has lapsed')
    x, y, k = sides(s); used = held
    if s['phase'] == CURVE and not whole and held - fee_of(held, bps) >= GRADUATION - s['quote']: used = payment_for(GRADUATION - s['quote'], bps)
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

# ----- the pricing above is the pricing V47A FIX1 proved -----
# The gate carries the numbers of the sixteen transitions that gate proved with the launchpad's own records beside
# them. Every trade among them is priced here again, from the state it started in: the same output, fee, creator's
# part, remainders and state after. (Their buyers named their own amounts and none passed the end of the curve.)
v47 = [l.split(' ') for l in (c / 'reference/v47a-fix1-economics.txt').read_text().splitlines()]; assert len(v47) == 16, 'the numbers of V47A FIX1: sixteen transitions'
V47_TRADES = 0
for name, *v in v47:
    v = [int(x) for x in v]; old, new, phase, op, amount, least, delta, aux, bps = v[0:4], v[4:8], v[8:10], v[10], v[14], v[15], v[16:20], v[20:23], v[30]
    if op not in (BUY, SELL): continue
    s = dict(base=old[0], quote=old[1], platform=old[2], creator=old[3], phase=phase[0])
    n, d = buy(s, bps, amount, whole=True) if op == BUY else sell(s, bps, amount)
    assert [n['base'], n['quote'], n['platform'], n['creator'], n['phase']] == new + [phase[1]] and [d['out'], d['fee'], d['gross'], d['part']] == delta and d['aux'] == aux and d['out'] >= least, f'{name} of V47A FIX1 is not priced here as it was proven there'
    V47_TRADES += 1
assert V47_TRADES == 10, 'the trades of V47A FIX1'

# ----- one buy that takes a fresh market exactly to graduation, per fee tier -----
COMPLETE = {}
for bps in TIERS:
    paid = payment_for(GRADUATION, bps); n, d = buy(FRESH, bps, paid); assert (n['quote'], n['phase'], d['out'] + n['base'], d['change']) == (GRADUATION, POOL, SUPPLY, 0), f'one buy to graduation at {bps}'
    # An order that holds more is not used past the end of the curve: the rest is change.
    more, dm = buy(FRESH, bps, paid + 10**9); assert more == n and (dm['out'], dm['fee'], dm['change']) == (d['out'], d['fee'], 10**9), 'an order that holds one SOL more gets that SOL back'
    assert refuses(lambda: buy(FRESH, bps, payment_for(GRADUATION + 1, bps), whole=True), 'past the graduation amount'), 'one lamport more was accepted'
    stays = buy(FRESH, bps, payment_for(GRADUATION - 1, bps))[0]; assert (stays['quote'], stays['phase']) == (GRADUATION - 1, CURVE), 'one lamport less graduates'
    # The price there, as the curve states it and as the pool will from then on: both value the supply at 420 SOL
    # less a fraction of a lamport, and they differ by less than one part in a million million.
    x, y, _ = sides(dict(n, phase=CURVE)); by_curve = y * SUPPLY // x; by_pool = n['quote'] * SUPPLY // n['base']
    assert by_curve == by_pool == END - 1 and abs(y * n['base'] - n['quote'] * x) * 10**12 < n['quote'] * x, 'the price is the same before and after graduation'
    COMPLETE[bps] = (paid, d['fee'], n['quote'], d['out'], n['base'], by_pool)

# ----- the fixture values the Rust test derives from fixed labels, derived here -----
R = 21888242871839275222246405745257275088548364400416034343698204186575808495617
def prf(label, n): return int.from_bytes(b'\x00' + sha(b'GHOST V49A fixture' + label.encode() + n.to_bytes(8, 'little'))[1:], 'big')
def prf64(label, n): return prf(label, n) % 2**64

# ----- the three markets of this gate, computed here from their orders -----
MARKETS = [('t300', 300, 71), ('t200', 200, 72), ('t400', 400, 73)]   # label, fee tier, the byte of its synthetic mint
ROLES = ['creator', 'platform', 'alice', 'bob', 'service']
ANY = 2**64 - 1
def price_of(op, d, held):
    """The least limit a buy accepts and the greatest a sale accepts: the price it was filled at, rounded to the unit."""
    return -(-(held - d['change']) * PRICE_UNIT // d['out']) if op == BUY else d['out'] * PRICE_UNIT // held
class Market:
    def __init__(self, index, label, bps):
        self.index, self.label, self.bps = index, label, bps; self.s = dict(base=0, quote=0, platform=0, creator=0, phase=CURVE); self.rows = []; self.refunds = []; self.nonces = 0
        self.held = {}        # name of the buy that paid a base note -> (holder, units), until it is offered for sale
        self.paid_in = self.paid_out = self.claimed = self.fees = self.changed = 0
    vec = staticmethod(lambda s: [s['base'], s['quote'], s['platform'], s['creator']])
    def order(self, side, limit, last_slot, who):
        self.nonces += 1; return dict(side=side, limit=limit, last_slot=last_slot, nonce=prf64('order-nonce', 1000 * self.index + self.nonces), who=who)
    def row(self, name, op, payee, new, amount, change=0, order=None, delta=(0, 0, 0, 0), aux=(0, 0, 0)):
        k = len(self.rows); old = self.s; trade = op in (BUY, SELL); pp = int(trade and old['phase'] == POOL); graduating = int(new['phase'] == POOL and old['phase'] == CURVE)
        assert not graduating or (op == BUY and new['quote'] == GRADUATION), f'{self.label}_{name}: only the buy that completes the curve graduates'
        assert change == 0 or graduating, f'{self.label}_{name}: only the buy that completes the curve leaves change'
        flags = [int(op == o) for o in range(5)] + [pp, graduating, int(k == 1), int(change > 0)]
        self.rows.append(dict(name=f'{self.label}_{name}', op=op, payee=ROLES.index(payee), old=self.vec(old), new=self.vec(new), phase=[old['phase'], new['phase']], version=k,
                              window=[140 + 40 * k, 172 + 40 * k], amount=amount, change=change, order=order, delta=list(delta), aux=list(aux), flags=flags, bps=self.bps))
        self.s = new
        # nothing is created or lost: the base supply and the lamports, after every transition
        assert new['base'] + sum(u for _, u in self.held.values()) == SUPPLY, f'{self.label}_{name}: base supply'
        assert self.paid_in == new['quote'] + new['platform'] + new['creator'] + self.paid_out + self.claimed + self.changed, f'{self.label}_{name}: lamports'
        assert self.fees == new['platform'] + new['creator'] + self.claimed, f'{self.label}_{name}: fees'
    def window(self): k = len(self.rows); return [140 + 40 * k, 172 + 40 * k]
    def open(self):
        assert not self.rows; self.row('open', OPEN, 'creator', dict(FRESH), SUPPLY)
    def buy(self, name, who, held, limit, last_slot=1_000, exact=False):
        if exact:   # at no more than exactly the price paid, with an order whose last slot is the last slot it lands in
            limit = price_of(BUY, buy(self.s, self.bps, held)[1], held); last_slot = self.window()[1]
        order = self.order(SIDE_BUY, limit, last_slot, who); new, d = buy(self.s, self.bps, held, limit, last_slot, self.window()[1])
        self.held[name] = (who, d['out']); self.paid_in += held; self.fees += d['fee']; self.changed += d['change']
        self.row(name, BUY, who, new, held, d['change'], order, (d['out'], d['fee'], d['gross'], d['part']), d['aux']); return name
    def sell(self, name, who, bought, limit, last_slot=1_000, exact=False):
        holder, units = self.held.pop(bought); assert holder == who, 'a wallet offers the note it was paid'
        if exact: limit = price_of(SELL, sell(self.s, self.bps, units)[1], units)
        order = self.order(SIDE_SELL, limit, last_slot, who); new, d = sell(self.s, self.bps, units, limit, last_slot, self.window()[1])
        self.paid_out += d['out']; self.fees += d['fee']
        self.row(name, SELL, who, new, units, 0, order, (d['out'], d['fee'], d['gross'], d['part']), d['aux'])
    def claim(self, name, who):
        assert who in ('platform', 'creator'); amount = self.s[who]; assert amount >= 1, 'nothing to claim'
        self.claimed += amount; self.row(name, CLAIM_PLATFORM if who == 'platform' else CLAIM_CREATOR, who, dict(self.s, **{who: 0}), amount)
    def lapse(self, name, who, side, limit, last_slot, amount, not_before, bought=None):
        """An order nobody fills: no fill of it is possible at the state it meets, and it is paid back once it lapsed."""
        order = self.order(side, limit, last_slot, who)
        if side == SIDE_BUY: assert refuses(lambda: buy(self.s, self.bps, amount, limit, last_slot, last_slot), 'above the limit of the order'), f'{name}: the order could be filled'
        else:
            holder, units = self.held[bought]; assert (holder, units) == (who, amount), 'a wallet offers the note it was paid'
            assert refuses(lambda: sell(self.s, self.bps, amount, limit, last_slot, last_slot), 'below the limit of the order'), f'{name}: the order could be filled'
        assert not_before > last_slot, f'{name}: paid back before it lapsed'
        self.refunds.append(dict(name=f'{self.label}_{name}', order=order, amount=amount, not_before=not_before, after=len(self.rows)))
def t300(m):
    m.open()
    a = m.buy('buy_a', 'alice', 1_000_000_000, None, exact=True)        # one SOL, at no more than exactly the price the curve asks
    b = m.buy('buy_b', 'bob', 2_500_000_000, 50 * 10**6)                # at up to 50 lamports a token
    m.sell('sell_a', 'alice', a, None, exact=True)                      # for no less than exactly what the curve pays
    m.claim('claim_creator', 'creator')
    m.lapse('refund_buy', 'alice', SIDE_BUY, 1, 330, 500_000_000, 331)  # a lamport for a million tokens: nobody sells at that
    room = payment_for(GRADUATION - m.s['quote'], m.bps)
    m.buy('buy_to_graduation', 'bob', room + 3_000_000_000, 500 * 10**6); assert m.s['phase'] == POOL and m.s['quote'] == GRADUATION and m.rows[-1]['change'] == 3_000_000_000   # the market graduates, three SOL go back
    c = m.buy('pool_buy', 'alice', 5_000_000_000, 1_000 * 10**6)        # the pool goes on with what it holds
    m.sell('pool_sell', 'bob', b, 0)                                    # at any price
    m.claim('claim_platform', 'platform')
    m.claim('claim_creator_again', 'creator'); assert m.s['platform'] == m.s['creator'] == 0 and m.s['phase'] == POOL
    m.lapse('refund_sell', 'alice', SIDE_SELL, 10**9 * 10**6, 600, m.held[c][1], 601, bought=c)   # a whole SOL a token: nobody pays that
def round_trip(m):
    m.open()
    a = m.buy('buy', 'bob', payment_for(28 * 10**9, m.bps), 100 * 10**6); assert (m.rows[-1]['delta'][0], m.rows[-1]['aux'][0], m.s['quote']) == (SUPPLY // 2, 0, 28 * 10**9), '28 SOL after the fee buy half the supply'
    m.sell('sell_all', 'bob', a, 1); assert (m.s['base'], m.s['quote'], m.s['phase']) == (SUPPLY, 0, CURVE), 'the curve pays back the whole quote it took'
markets = [Market(i, label, bps) for i, (label, bps, _) in enumerate(MARKETS)]; t300(markets[0]); round_trip(markets[1]); round_trip(markets[2])
expected = [r for m in markets for r in m.rows]; NAMES = [r['name'] for r in expected]; assert len(NAMES) == 16
REFUNDS = [r for m in markets for r in m.refunds]; REFUND_NAMES = [r['name'] for r in REFUNDS]; assert REFUND_NAMES == ['t300_refund_buy', 't300_refund_sell']
# Of every fee, on the curve and after graduation, the creator is owed 30% and the platform the rest.
for r in expected:
    if r['op'] in (BUY, SELL):
        fee, part = r['delta'][1], r['delta'][3]; assert part == fee * 30 // 100 > 0 and r['new'][3] == r['old'][3] + part and r['new'][2] == r['old'][2] + fee - part, f'{r["name"]}: the split of the fee'
assert sum(r['flags'][5] for r in expected) == 2 and sum(r['flags'][6] for r in expected) == 1 and sum(r['flags'][8] for r in expected) == 1 and sum(r['flags'][7] for r in expected) == 3, 'two trades in the pool, one graduation with change, three first moves'
# The liquidity is locked: after graduation the reserves move with a trade and with nothing else.
for before, after in zip(markets[0].rows, markets[0].rows[1:]):
    if after['op'] in (CLAIM_PLATFORM, CLAIM_CREATOR): assert after['new'][:2] == before['new'][:2], f'{after["name"]}: a claim moved a reserve'
def terms(o): return [o['side'], o['limit'], o['last_slot'], o['nonce'], ROLES.index(o['who'])] if o else [0] * 5
def flat(r): return r['old'] + r['new'] + r['phase'] + [r['op'], r['version']] + r['window'] + [r['amount'], r['change']] + r['delta'] + r['aux'] + r['flags'] + [r['bps'], r['payee']] + terms(r['order'])
rows = [l.split(' ') for l in (fx / 'economics.txt').read_text().splitlines()]
assert [l[0] for l in rows] == NAMES, 'economics.txt: the sixteen transitions in order'
for l, want in zip(rows, expected): assert [int(v) for v in l[1:]] == flat(want), f'{want["name"]}: the numbers of the Rust test against the ones computed here'

# ----- addresses, derived here -----
RING_ID = bytes([84]) * 32; POOL_SEED = b'ghost-v49-market'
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
listed = [l.split(' ') for l in (fx / 'pools.txt').read_text().splitlines()]
assert [(l[0], int(l[1])) for l in listed] == [(label, bps) for label, bps, _ in MARKETS], 'pools.txt: the three markets'
pools = [bytes.fromhex(l[2]) for l in listed]; mints = [bytes.fromhex(l[3]) for l in listed]
assert mints == [bytes([b]) * 32 for _, _, b in MARKETS], 'pools.txt: the synthetic mints'
for pool_address, mint in zip(pools, mints): assert pool_address == pda([POOL_SEED, mint], RING_ID), 'a market address is not the program address of its mint under the ring program'
listed = [l.split(' ') for l in (fx / 'roles.txt').read_text().splitlines()]; assert [l[0] for l in listed] == ROLES, 'roles.txt: the five roles'
wallets = {l[0]: dict(key=bytes.fromhex(l[1]), nk=int(l[2], 16), viewing=bytes.fromhex(l[3])) for l in listed}
assert all(len(w['key']) == 32 and on_curve(w['key']) and 0 < w['nk'] < R and len(w['viewing']) == 33 and w['viewing'][0] == 4 for w in wallets.values()), 'roles.txt: a Solana key, a nullifier key and a viewing key each'
assert len({w['key'] for w in wallets.values()} | set(pools)) == 8 and len({w['nk'] for w in wallets.values()}) == 5 and len({w['viewing'] for w in wallets.values()}) == 5, 'roles.txt: eight different addresses, five different keys of each kind'

# ----- Poseidon over BN254 (x^5, the parameters of circom), written here -----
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
# The ring as every note of it carries it: the commitment to the ring program id. The run says the same.
RING = hash_bytes(RING_ID); assert (fx / 'ring.txt').read_text() == f'{RING_ID.hex()} {RING:064x}\n' and RING != 0, 'ring.txt: the ring program id and what a note carries of it'
def owner_hash(key, nk): return poseidon(hash_bytes(b'\x53' + key), nk)
# The two halves of a shielded address, and the address as the pinned SDK hashes it.
for w in wallets.values(): w['owner'] = owner_hash(w['key'], w['nk']); w['view'] = hash_bytes(w['viewing']); w['address'] = poseidon(w['owner'], w['view'])
# The hashes of the two relations, as MARKET-DOOR.md states them. The tags are ASCII: GHOSTORD, GHOSTMKC, ...
tag = lambda text: int.from_bytes(text.encode(), 'big')
ORDER_DOMAIN = tag('GHOSTORD'); assert ORDER_DOMAIN == 0x47484f53544f5244
def order_fields(o): w = wallets[o['who']]; return [o['side'], o['limit'], o['last_slot'], o['nonce'], w['owner'], w['view']]
def order_hash(f): return poseidon(ORDER_DOMAIN, f[0], f[1], f[2], f[3], poseidon(f[4], f[5]))
def config_hash(k): return poseidon(tag('GHOSTMKC'), *k)
def state_hash(k, x, phase, version, salt, key): return poseidon(tag('GHOSTMKS'), config_hash(k), *x, phase, version, salt, key)
def key_commitment(k): return poseidon(tag('GHOSTMKK'), k)
def next_pool_key(k): return poseidon(tag('GHOSTMKN'), k)
def pad(k, nonce, i): return poseidon(tag('GHOSTMKE'), k, nonce, i)
def result_pad(secret, nonce, i): return poseidon(tag('GHOSTMKR'), secret, nonce, i)
def decrypt(k, nonce, ciphertext): return [(x - pad(k, nonce, i)) % R for i, x in enumerate(ciphertext)]
def commitment(owner, asset, amount, blinding, ring_data=0, tree=0, ring=None):
    """A note of the ring without application data: `owner` is the hash of its owner."""
    return poseidon(3, tree, hash_bytes(asset), amount, 0, poseidon(ring_data, RING if ring is None else ring), poseidon(owner, blinding))
SOL = bytes(32)
# ----- public statements (33 little-endian fields; 6 for a refund) and witnesses (the circuit tool's input files) -----
num = lambda b: int.from_bytes(b, 'little'); le = lambda v: v.to_bytes(32, 'little')
def limbs(key): return [key[:16] + bytes(16), key[16:] + bytes(16)]
FIELDS, REFUND_FIELDS = 33, 6
PUBLIC = [('config', 8), ('prior', 0), ('successor', 0), ('phase', 2), ('request', 3), ('anchors', 5), ('key', 2), ('checkpoint', 7), ('result', 4)]
PRIVATE = ['old', 'new', 'amount', 'change', 'order', 'delta', 'aux', 'flags', 'salt', 'pool_key', 'inputs', 'outputs', 'private_blinding']
REFUND_PUBLIC = [('pool', 2), ('ring', 0), ('not_before', 0), ('private_tx_hash', 0), ('result', 0)]
REFUND_PRIVATE = ['order', 'spent', 'paid', 'private_blinding']
def fields(name, count=FIELDS):
    raw = (fx / f'{name}.public.le').read_bytes(); assert len(raw) == count * 32, f'{name}: a statement is {count} fields'
    return [raw[i:i + 32] for i in range(0, len(raw), 32)]
def witness(name, public=PUBLIC, private=PRIVATE):
    """The witness file, with its public part required to be the statement."""
    w = json.loads((fx / f'{name}.json').read_text()); assert list(w) == [k for k, _ in public] + private, f'{name}: witness fields'
    flat_public = [int(v) for k, n in public for v in (w[k] if n else [w[k]])]
    assert all(len(w[k]) == n for k, n in public if n) and [le(v) for v in flat_public] == fields(name, len(flat_public)), f'{name}: the public part of the witness is not the statement'
    return w
def note(n, tree=0):
    """A note of a witness: who owns it, what it holds, its commitment and what the ledger would see when it is spent.
    Notes of the ring only, without application data."""
    assert (n['domain'], n['tree_id'], n['owner']['key']['tag'], int(n['data_hash']), int(n['ring_program_id'])) == (3, tree, 0x53, 0, RING), 'not a note of the ring'
    key = bytes.fromhex(n['owner']['key']['bytes'][2:]); asset = bytes.fromhex(n['asset'][2:]); assert len(key) == len(asset) == 32
    nk = int(n['owner']['nullifier_pk']); amount = int(n['amount']); blinding = int(n['blinding']); ring_data = int(n['ring_data_hash']); assert 0 <= amount < 2**64 and 0 < blinding < R
    return dict(key=key, nk=nk, asset=asset, amount=amount, blinding=blinding, ring_data=ring_data, owner=owner_hash(key, nk), hash=commitment(owner_hash(key, nk), asset, amount, blinding, ring_data, tree), nullifier=int(n['meta']['nullifier']))
def is_pool_note(n, pool_address, asset, amount, ring_data=0):
    """A note of the market: its address owns it under the nullifier key nobody holds a secret for."""
    return (n['key'], n['nk'], n['asset'], n['amount'], n['ring_data']) == (pool_address, ZERO_NULLIFIER_PUBKEY, asset, amount, ring_data)
def spent_by_the_market(n): return poseidon(n['hash'], n['blinding'], 0)   # the nullifier under the secret zero
ops = (fx / 'operations.txt').read_text().splitlines(); assert [o.split(' ')[0] for o in ops] == NAMES, 'operations.txt: the sixteen transitions in order'
lines = [dict(x.split('=') for x in o.split(' ')[1:]) for o in ops]
paid_back = (fx / 'refunds.txt').read_text().splitlines(); assert [o.split(' ')[0] for o in paid_back] == REFUND_NAMES, 'refunds.txt: the two refunds in order'
refund_lines = [dict(x.split('=') for x in o.split(' ')[1:]) for o in paid_back]
# The key file is a test secret of this candidate. Two keys of each market are taken on trust: the one its opening
# chose and the one its first move chose. Every later one is the successor of the one before.
keyfile = [l.split(' ') for l in (fx / 'pool-keys.txt').read_text().splitlines()]; keys = {}
assert [(m, int(v)) for m, v, _ in keyfile] == [(m.label, r['version'] + 1) for m in markets for r in m.rows], 'pool key file: one key per state'
for label, version, h in keyfile:
    k = int(h, 16); version = int(version); assert 0 < k < R, f'{label}: pool key {version}'
    if version >= 3: assert k == next_pool_key(keys[label, version - 1]), f'{label}: pool key {version} is not the successor of the one before'
    if version == 2: assert k != next_pool_key(keys[label, 1]), f'{label}: the first move kept a key the opener can compute'
    keys[label, version] = k
assert len(set(keys.values())) == 16, 'pool keys repeat'
creation = (fx / 'creation-leaves.bin').read_bytes(); assert len(creation) == 192, 'creation-leaves.bin: two notes per market'
SHAPE = {OPEN: (2, 2, '2x4'), BUY: (3, 3, '3x4'), SELL: (3, 3, '3x4'), CLAIM_PLATFORM: (2, 3, '2x4'), CLAIM_CREATOR: (2, 3, '2x4')}
def opens_result(ciphertext, secret, nonce, payee, asset, outputs):
    """What a result opens to under a secret, if it is the notes the ledger shows: [(amount, blinding)] of the note
    paid and of the change. None for a secret that is not the one it was sealed with, or a wallet it was not paid to."""
    plain = [(x - result_pad(secret, nonce, i)) % R for i, x in enumerate(ciphertext)]
    if plain[0] >= 2**64 or plain[2] >= 2**64 or plain[0] == 0 or (plain[2] == 0) != (plain[3] == 0): return None
    notes = [(plain[0], plain[1], asset)] + ([(plain[2], plain[3], SOL)] if plain[2] else [])
    return plain if [commitment(payee['owner'], a, amount, blinding) for amount, blinding, a in notes] == outputs else None
state = []; secrets = []; published = []; nonces = set(); spent = set(); made = {}; leaf = 0; order_secrets = []; results_opened = 0
for index, (label, bps, _) in enumerate(MARKETS):
    m = markets[index]; pool_address, mint = pools[index], mints[index]; previous = None
    config = limbs(pool_address) + limbs(mint) + [le(RING), le(bps), le(wallets['creator']['owner']), le(wallets['platform']['owner'])]
    cfg = [num(v) for v in config]
    # Leaves, in the order a ledger would append them: what creation deposits for the market's address, then each
    # order note when it is made and the outputs of what spends it.
    creation_notes = [made.setdefault(be(creation[64 * index + 32 * j:64 * index + 32 * j + 32]), leaf + j) for j in range(2)]; assert creation_notes == [leaf, leaf + 1], f'{label}: a creation note repeats'; leaf += 2
    outstanding = 0   # base held by traders, by the sums of the notes
    todo = [(r, None) for r in m.rows]
    for refund in m.refunds: todo.insert(next(i for i, (r, _) in enumerate(todo) if r is not None and r['version'] == refund['after']) if refund['after'] < len(m.rows) else len(todo), (None, refund))
    for r, refund in todo:
        if refund is not None:
            # ----- a refund: one order note of the market in, one note of its maker out -----
            name = refund['name']; line = refund_lines[REFUND_NAMES.index(name)]; w = fields(name, REFUND_FIELDS); x = witness(name, REFUND_PUBLIC, REFUND_PRIVATE); order = refund['order']; maker = wallets[order['who']]
            assert all(num(v) < R for v in w) and w[0:2] == limbs(pool_address) and num(w[2]) == RING and num(w[3]) == refund['not_before'], f'{name}: market, ring and first slot'
            assert (line['market'], line['maker'], int(line['side']), int(line['limit']), int(line['last_slot']), int(line['nonce']), int(line['amount']), int(line['not_before'])) == \
                   (label, order['who'], order['side'], order['limit'], order['last_slot'], order['nonce'], refund['amount'], refund['not_before']), f'{name}: refunds.txt'
            assert (int(line['order_leaf']), int(line['first_leaf'])) == (leaf, leaf + 1), f'{name}: the order note and the note paid back are not the next leaves'
            f = order_fields(order); assert [int(v) for v in x['order']] == f and refund['not_before'] > order['last_slot'], f'{name}: the terms of the witness, and the order has lapsed'
            asset = SOL if order['side'] == SIDE_BUY else mint; gone = note(x['spent']); back = note(x['paid'])
            assert is_pool_note(gone, pool_address, asset, refund['amount'], order_hash(f)), f'{name}: what is spent is the order note of the market'
            assert (back['key'], back['nk'], back['asset'], back['amount'], back['ring_data']) == (maker['key'], maker['nk'], asset, refund['amount'], 0), f'{name}: what is paid back: the whole note, in its asset, to the address the order names'
            nonce = num(w[4]); blinding = int(x['private_blinding']); assert nonce == poseidon(gone['hash'], back['hash'], 0, blinding) and blinding > 2**200 and nonce not in nonces, f'{name}: private transaction hash'; nonces.add(nonce)
            assert bytes.fromhex(line['private_tx_hash']) == w[4][::-1] and int(line['nullifier'], 16) == gone['nullifier'] == spent_by_the_market(gone) and int(line['utxo_hash'], 16) == back['hash'], f'{name}: what the ledger would see'
            assert gone['nullifier'] not in spent and gone['hash'] not in made and back['hash'] not in made, f'{name}: a note repeats'; spent.add(gone['nullifier']); made[gone['hash']] = leaf; made[back['hash']] = leaf + 1; leaf += 2
            # its maker opens the note paid back with the blinding of the order note she made; nobody else does
            opened = (num(w[5]) - result_pad(gone['blinding'], nonce, 0)) % R; assert opened == back['blinding'], f'{name}: the result does not open what was paid back'
            for other in (gone['blinding'] + 1, keys[label, 2], back['blinding']): assert commitment(maker['owner'], asset, refund['amount'], (num(w[5]) - result_pad(other % R, nonce, 0)) % R) != back['hash'], f'{name}: another secret opens the result'
            results_opened += 1
            data = (fx / f'{name}.instruction.bin').read_bytes(); assert len(data) == 256 + 32 * REFUND_FIELDS and data[256:] == b''.join(w) and any(data[:256]), f'{name}: instruction data'
            export = c / 'export' / name
            assert (export / 'instruction_data.bin').read_bytes() == data and (export / 'public_inputs.solana.bin').read_bytes() == b''.join(w) and (export / 'proof.solana.bin').read_bytes() == data[:256], f'{name}: exported proof'
            verifier = (export / 'src/lib.rs').read_text(); assert f'pub const NUM_PUBLIC_INPUTS: usize = {REFUND_FIELDS};' in verifier and 'pub const SETUP: &str = "seeded";' in verifier, f'{name}: exported verifier'
            assert 'Proof verified' in (e / f'verify-{name}.txt').read_text(), f'{name}: the circuit tool did not verify the proof'
            assert (c / 'proofs' / name / 'public_inputs.bin').read_bytes() == REFUND_FIELDS.to_bytes(8, 'little') + b''.join(w) and len((c / 'proofs' / name / 'proof.bin').read_bytes()) == 128, f'{name}: what the circuit tool verified is not this statement'
            # hidden: the terms, who is paid, how much. Public by rule: the market, the ring, the first slot it may land in.
            secrets += [(f'{name}: limit', order['limit'], 8), (f'{name}: last slot', order['last_slot'], 8), (f'{name}: nonce', order['nonce'], 8), (f'{name}: amount', refund['amount'], 8), (f'{name}: owner hash of the address paid', maker['owner'], 32),
                        (f'{name}: viewing key hash of the address paid', maker['view'], 32), (f'{name}: order commitment', order_hash(f), 32), (f'{name}: blinding of the order note', gone['blinding'], 32), (f'{name}: blinding of the note paid back', back['blinding'], 32),
                        (f'{name}: private blinding', blinding, 32), (f'{name}: Solana key of the maker', be(maker['key']), 32)]
            published += [(f'{name} statement', b''.join(w)), (f'{name} application proof', data)]
            continue
        name = r['name']; i = NAMES.index(name); line = lines[i]; w = fields(name); x = witness(name); op = r['op']; payee = wallets[ROLES[r['payee']]]; version = r['version']; order = r['order']
        trade = op in (BUY, SELL); n_in, n_out, shape = SHAPE[op]; n_out += int(r['change'] > 0)
        assert all(num(v) < R for v in w), f'{name}: a public field is not a field element'
        # --- the statement against the orders. It says which market, which version, when, and the phase before and
        # after; it does not say whether a move is a buy, a sale or a claim.
        assert w[0:8] == config, f'{name}: config'
        assert [num(v) for v in w[10:12]] == r['phase'] and [num(v) for v in w[12:15]] == [version] + r['window'], f'{name}: phase and request'
        assert (line['market'], int(line['op']), line['payee'], int(line['version']), line['phase'], int(line['inputs']), int(line['outputs']), line['shape']) == \
               (label, op, ROLES[r['payee']], version, f'{r["phase"][0]}>{r["phase"][1]}', n_in, n_out, shape), f'{name}: operations.txt'
        # --- the witness against the numbers computed here
        got = {k: [int(v) for v in x[k]] for k in ('old', 'new', 'delta', 'aux', 'flags')}
        assert all(got[k] == r[k] for k in got) and (int(x['amount']), int(x['change'])) == (r['amount'], r['change']), f'{name}: the witness does not carry the numbers computed here'
        f = order_fields(order) if trade else [0] * 6; assert [int(v) for v in x['order']] == f, f'{name}: the order of the witness'
        if trade: assert r['window'][1] <= order['last_slot'] and order['side'] == (SIDE_BUY if op == BUY else SIDE_SELL), f'{name}: side and last slot of the order'
        salt = [int(v) for v in x['salt']]; assert len(set(salt)) == 2 and all(v > 2**200 for v in salt), f'{name}: salts'
        # --- hashes of the state before and after
        k_prior = 0 if op == OPEN else keys[label, version]; k_next = keys[label, version + 1]
        assert [int(v) for v in x['pool_key']] == [k_prior, k_next], f'{name}: the pool keys of the witness'
        assert (num(w[20]), num(w[21])) == (0 if op == OPEN else key_commitment(k_prior), key_commitment(k_next)), f'{name}: key commitments'
        assert num(w[8]) == state_hash(cfg, r['old'], r['phase'][0], version, salt[0], num(w[20])), f'{name}: prior state hash'
        assert num(w[9]) == state_hash(cfg, r['new'], r['phase'][1], version + 1, salt[1], num(w[21])), f'{name}: successor state hash'
        if previous is None: assert op == OPEN and r['old'] == [0, 0, 0, 0]
        else: assert w[8] == previous['w'][9] and w[15:17] == previous['w'][17:19] and w[20] == previous['w'][21] and salt[0] == previous['salt'], f'{name}: not chained to the state before'
        # --- notes: who owns them, what they hold, and that they are the anchored and the hashed ones
        ins = [note(n) for n in x['inputs']]; outs = [note(n) for n in x['outputs']]; quote_before = sum(r['old'][1:]) + DUST; quote_after = sum(r['new'][1:]) + DUST
        for n, (asset, amount) in zip(ins[:2] + outs[:2], [(mint, r['old'][0] + (SUPPLY if op == OPEN else 0)), (SOL, quote_before), (mint, r['new'][0]), (SOL, quote_after)]):
            assert is_pool_note(n, pool_address, asset, amount), f'{name}: a reserve note'
        # the third note in: the order, a note of the market that commits to its terms and to the address to pay
        if trade:
            assert int(line['order_leaf']) == leaf, f'{name}: the order note is not the next leaf'; assert ins[2]['hash'] not in made, f'{name}: an order note repeats'; made[ins[2]['hash']] = leaf; leaf += 1
            assert is_pool_note(ins[2], pool_address, SOL if op == BUY else mint, r['amount'], order_hash(f)), f'{name}: the order note'
        else: assert line['order_leaf'] == '-' and is_pool_note(ins[2], pool_address, SOL, 0), f'{name}: the unused third input'
        assert int(line['first_leaf']) == leaf, f'{name}: its outputs are not the next leaves'
        # the third note out: what is paid, to the address the order names or the address the config names; the fourth: change
        third = {OPEN: (SOL, 0), BUY: (mint, r['delta'][0]), SELL: (SOL, r['delta'][0])}.get(op, (SOL, r['amount']))
        assert (outs[2]['asset'], outs[2]['amount'], outs[2]['ring_data']) == (*third, 0) and (outs[3]['asset'], outs[3]['amount'], outs[3]['ring_data']) == (SOL, r['change'], 0), f'{name}: the third and the fourth note'
        if op != OPEN: assert (outs[2]['key'], outs[2]['nk'], outs[2]['owner']) == (payee['key'], payee['nk'], payee['owner']) and payee['nk'] != ZERO_NULLIFIER_PUBKEY, f'{name}: who is paid'
        if r['change']: assert (outs[3]['key'], outs[3]['nk']) == (payee['key'], payee['nk']), f'{name}: who the change is paid to'
        if op in (CLAIM_PLATFORM, CLAIM_CREATOR): assert ROLES[r['payee']] == ('platform' if op == CLAIM_PLATFORM else 'creator') and payee['owner'] == cfg[7 if op == CLAIM_PLATFORM else 6], f'{name}: a claim pays the address of the config'
        ih = [n['hash'] for n in ins]; oh = [n['hash'] for n in outs]
        assert [num(v) for v in w[15:19]] == ih[:2] + oh[:2], f'{name}: reserve anchors'
        chain = lambda hashes: hashes[0] if len(hashes) == 1 else poseidon(chain(hashes[:-1]), hashes[-1])
        nonce = num(w[19]); assert nonce == poseidon(chain(ih[:n_in]), chain(oh[:n_out]), 0, int(x['private_blinding'])) and int(x['private_blinding']) > 2**200, f'{name}: private transaction hash'
        assert bytes.fromhex(line['private_tx_hash']) == w[19][::-1] and nonce not in nonces, f'{name}: private transaction hash in operations.txt'; nonces.add(nonce)
        # --- what the ledger would see of the notes: nullifiers of the inputs, commitments of the outputs. Every note
        # spent is the market's, so every nullifier follows from the note alone.
        nulls = [int(v, 16) for v in line['nullifiers'].split(',')]; hashes = [int(v, 16) for v in line['utxo_hashes'].split(',')]
        assert hashes == oh[:n_out] and nulls == [spent_by_the_market(n) for n in ins[:n_in]] == [n['nullifier'] for n in ins[:n_in]], f'{name}: nullifiers and output commitments'
        assert not spent & set(nulls) and len(set(nulls)) == n_in, f'{name}: a note is spent twice'; spent |= set(nulls)
        for j, h in enumerate(hashes): assert h not in made, f'{name}: an output commitment repeats'; made[h] = leaf + j
        if op == OPEN: assert [made.get(h) for h in ih[:2]] == creation_notes, f'{name}: does not spend the two notes of creation'
        else: assert [made.get(h) for h in ih[:2]] == [previous['leaf'], previous['leaf'] + 1], f'{name}: does not spend the reserve notes of the state before'
        if op == BUY: outstanding += r['delta'][0]
        if op == SELL: outstanding -= r['amount']; assert outstanding >= 0, f'{name}: more base is sold than was ever paid out'
        # --- the checkpoint: decrypted here, accepted only if it opens what the statement proves
        ciphertext = [num(v) for v in w[22:29]]; assert len(set(ciphertext)) == 7 and all(v > 2**200 for v in ciphertext), f'{name}: ciphertext elements'
        def opens(key):
            plain = decrypt(key, nonce, ciphertext)
            if any(v >= 2**64 for v in plain[:4]) or key_commitment(key) != num(w[21]): return None
            if state_hash(cfg, plain[:4], r['phase'][1], version + 1, plain[4], num(w[21])) != num(w[9]): return None
            notes = [commitment(owner_hash(pool_address, ZERO_NULLIFIER_PUBKEY), mint, plain[0], plain[5]), commitment(owner_hash(pool_address, ZERO_NULLIFIER_PUBKEY), SOL, sum(plain[1:4]) + DUST, plain[6])]
            return plain if notes == [num(v) for v in w[17:19]] else None
        plain = opens(k_next); assert plain is not None, f'{name}: the checkpoint does not open with the key of its state'
        assert plain == r['new'] + [salt[1], outs[0]['blinding'], outs[1]['blinding']], f'{name}: the checkpoint does not hold the state computed here'
        others = [k_prior, next_pool_key(k_next), (k_next + 1) % R, keys[MARKETS[(index + 1) % 3][0], min(version + 1, 3)]] + ([next_pool_key(keys[label, 1])] if version == 1 else [])
        for other in others: assert other != k_next and opens(other) is None, f'{name}: another key opens the checkpoint'
        # --- what it paid, sealed for the one who was paid: a fill with the blinding of its order note, a claim with
        # the pool key of the state it leads to. Opened here from the statement, and by no other secret or wallet.
        sealed = [num(v) for v in w[29:33]]
        if op == OPEN: assert sealed == [0, 0, 0, 0], f'{name}: an opening pays nobody'
        else:
            secret = ins[2]['blinding'] if trade else k_next; asset = mint if op == BUY else SOL
            opened = opens_result(sealed, secret, nonce, payee, asset, oh[2:n_out]); assert opened == [r['delta'][0] if trade else r['amount'], outs[2]['blinding'], r['change'], outs[3]['blinding'] if r['change'] else 0], f'{name}: the result does not open what was paid'
            wrong = [(secret + 1) % R, k_prior, next_pool_key(k_next)] + ([k_next] + [s for s in order_secrets[-1:]] if trade else [ins[1]['blinding']])
            for other in wrong: assert other != secret and opens_result(sealed, other, nonce, payee, asset, oh[2:n_out]) is None, f'{name}: another secret opens the result'
            for other in ROLES: assert wallets[other] is payee or opens_result(sealed, secret, nonce, wallets[other], asset, oh[2:n_out]) is None, f'{name}: another wallet opens the result'
            assert len(set(sealed)) == 4 and all(v > 2**200 for v in sealed), f'{name}: result elements'; results_opened += 1
            if trade: order_secrets.append(secret)
        # --- the application proof: 256 proof bytes, then exactly this statement, under one verifying key
        data = (fx / f'{name}.instruction.bin').read_bytes(); assert len(data) == 256 + 32 * FIELDS and data[256:] == b''.join(w) and any(data[:256]), f'{name}: instruction data'
        export = c / 'export' / name
        assert (export / 'instruction_data.bin').read_bytes() == data and (export / 'public_inputs.solana.bin').read_bytes() == b''.join(w) and (export / 'proof.solana.bin').read_bytes() == data[:256], f'{name}: exported proof'
        verifier = (export / 'src/lib.rs').read_text(); assert f'pub const NUM_PUBLIC_INPUTS: usize = {FIELDS};' in verifier and 'pub const SETUP: &str = "seeded";' in verifier, f'{name}: exported verifier'
        assert 'Proof verified' in (e / f'verify-{name}.txt').read_text(), f'{name}: the circuit tool did not verify the proof'
        assert (c / 'proofs' / name / 'public_inputs.bin').read_bytes() == FIELDS.to_bytes(8, 'little') + b''.join(w) and len((c / 'proofs' / name / 'proof.bin').read_bytes()) == 128, f'{name}: what the circuit tool verified is not this statement'
        state.append(dict(name=name, w=w, salt=salt[1], leaf=leaf, shape=shape)); previous = state[-1]; leaf += n_out
        # --- what this transition must not publish, and everything it would publish
        if op != OPEN:   # the state a market opens with is the profile's and public
            hidden = [('reserve', v) for v in r['new'][:2]] + [('ledger', v) for v in r['new'][2:]] + [('output', r['delta'][0]), ('fee', r['delta'][1]), ('gross output', r['delta'][2]), ('creator part', r['delta'][3]), ('amount', r['amount']), ('change', r['change'])]
            secrets += [(f'{name}: {what}', v, 8) for what, v in hidden]
        if trade:
            secrets += [(f'{name}: limit', order['limit'], 8), (f'{name}: last slot of the order', order['last_slot'], 8), (f'{name}: nonce', order['nonce'], 8), (f'{name}: order commitment', order_hash(f), 32), (f'{name}: owner hash of the address paid', payee['owner'], 32),
                        (f'{name}: viewing key hash of the address paid', payee['view'], 32), (f'{name}: Solana key of the trader', be(payee['key']), 32), (f'{name}: nullifier key of the trader', payee['nk'], 32)]
        secrets += [(f'{name}: state salt', salt[1], 32), (f'{name}: pool key', k_next, 32), (f'{name}: private blinding', int(x['private_blinding']), 32)]
        secrets += [(f'{name}: blinding of an output', n['blinding'], 32) for n in outs[:n_out]] + [(f'{name}: blinding of an input', n['blinding'], 32) for n in ins[:n_in]]
        published += [(f'{name} statement', b''.join(w)), (f'{name} application proof', data)]
    assert outstanding == sum(u for _, u in m.held.values()), f'{label}: base held by traders at the end'

# ----- transitions exactly at a limit: accepted by the relation, proven by the circuit tool, and computed here -----
# Each starts from the state its witness names (several from a state no market of this gate reaches). The rules as
# written here must give the state it ends in, the limit must be met exactly, and one unit further must be refused.
LIMITS = ['buy_of_two_lamports', 'sell_that_pays_one_lamport', 'buy_whose_fee_split_leaves_the_largest_remainder', 'buy_to_one_lamport_before_graduation', 'buy_that_completes_the_curve_to_the_lamport',
          'buy_that_completes_the_curve_and_leaves_one_lamport', 'pool_buy_that_leaves_one_base_unit', 'pool_sell_that_leaves_one_lamport', 'pool_buy_that_fills_the_quote_note', 'claim_of_one_lamport',
          'buy_that_pays_exactly_its_limit', 'sale_that_is_paid_exactly_its_limit', 'first_move_that_keeps_the_successor_key', 'fill_whose_new_notes_are_in_another_tree']
assert (fx / 'limits.txt').read_text().split() == LIMITS and not set(LIMITS) & set(NAMES), 'limits.txt: the transitions at a limit'
def at_limit(name, tree=0):
    x = witness(f'limit_{name}'); raw = b''.join(fields(f'limit_{name}'))
    old, new, phase, delta, aux, flags, order = ([int(v) for v in x[k]] for k in ('old', 'new', 'phase', 'delta', 'aux', 'flags', 'order')); bps = int(x['config'][5]); amount = int(x['amount']); change = int(x['change'])
    version, first_slot, last_slot = (int(v) for v in x['request'])
    assert sum(flags[:5]) == 1 and set(flags) <= {0, 1}, f'limit {name}: flags'; op = flags[:5].index(1)
    s = dict(base=old[0], quote=old[1], platform=old[2], creator=old[3], phase=phase[0]); none = dict(out=0, fee=0, gross=0, part=0, aux=[0, 0, 0], change=0)
    if op == BUY: assert order[0] == SIDE_BUY; n, d = buy(s, bps, amount, order[1], order[2], last_slot)
    elif op == SELL: assert order[0] == SIDE_SELL; n, d = sell(s, bps, amount, order[1], order[2], last_slot)
    else: who = 'platform' if op == CLAIM_PLATFORM else 'creator'; assert op in (CLAIM_PLATFORM, CLAIM_CREATOR) and amount == s[who] >= 1 and order == [0] * 6, f'limit {name}: claim'; n = dict(s, **{who: 0}); d = none
    assert [n['base'], n['quote'], n['platform'], n['creator']] == new and n['phase'] == phase[1] and [d['out'], d['fee'], d['gross'], d['part']] == delta and d['aux'] == aux and d['change'] == change, f'limit {name}: not what the rules here give'
    assert flags[5:7] == [int(op in (BUY, SELL) and s['phase'] == POOL), int(n['phase'] == POOL and s['phase'] == CURVE)] and flags[8] == int(change > 0) and flags[7] <= int(version == 1) and version >= 1, f'limit {name}: flags'
    # its notes are notes of the ring that hold what the numbers say, and its statement is the one of those notes
    ins = [note(v) for v in x['inputs']]; outs = [note(v, tree) for v in x['outputs']]; pool_address = b''.join(v.to_bytes(16, 'little') for v in (int(x['config'][0]), int(x['config'][1])))
    mint = b''.join(v.to_bytes(16, 'little') for v in (int(x['config'][2]), int(x['config'][3]))); assert pool_address == pools[0] and mint == mints[0] and int(x['config'][4]) == RING, f'limit {name}: market and ring'
    assert is_pool_note(ins[0], pool_address, mint, old[0]) and is_pool_note(ins[1], pool_address, SOL, sum(old[1:]) + DUST) and is_pool_note(outs[0], pool_address, mint, new[0]) and is_pool_note(outs[1], pool_address, SOL, sum(new[1:]) + DUST), f'limit {name}: reserve notes'
    if op in (BUY, SELL):
        assert is_pool_note(ins[2], pool_address, SOL if op == BUY else mint, amount, order_hash(order)), f'limit {name}: the order note'
        assert (outs[2]['asset'], outs[2]['amount'], outs[2]['owner'], outs[2]['ring_data']) == (mint if op == BUY else SOL, d['out'], order[4], 0) and (outs[3]['asset'], outs[3]['amount'], outs[3]['ring_data']) == (SOL, change, 0), f'limit {name}: what is paid'
        if change: assert outs[3]['owner'] == order[4], f'limit {name}: who the change is paid to'
    else: assert (outs[2]['asset'], outs[2]['amount'], outs[2]['owner']) == (SOL, amount, int(x['config'][7 if op == CLAIM_PLATFORM else 6])), f'limit {name}: what a claim pays'
    n_in = 3 if op in (BUY, SELL) else 2; n_out = 3 + int(change > 0); chain = lambda hashes: hashes[0] if len(hashes) == 1 else poseidon(chain(hashes[:-1]), hashes[-1])
    assert [int(v) for v in x['anchors']] == [ins[0]['hash'], ins[1]['hash'], outs[0]['hash'], outs[1]['hash'], poseidon(chain([v['hash'] for v in ins[:n_in]]), chain([v['hash'] for v in outs[:n_out]]), 0, int(x['private_blinding']))], f'limit {name}: anchors and private hash'
    proof = c / 'proofs' / f'limit_{name}'
    assert (proof / 'public_inputs.bin').read_bytes() == FIELDS.to_bytes(8, 'little') + raw and len((proof / 'proof.bin').read_bytes()) == 128 and 'Proof verified' in (e / f'verify-limit_{name}.txt').read_text(), f'limit {name}: its proof'
    assert not (c / 'export' / f'limit_{name}').exists() and not (fx / f'limit_{name}.instruction.bin').exists(), f'limit {name}: not a transition of a market'
    return dict(s=s, n=n, d=d, bps=bps, amount=amount, limit=order[1], last=order[2], lands=last_slot, x=x, outs=outs)
graduated = dict(zip(('base', 'quote', 'platform', 'creator'), markets[0].rows[5]['new']), phase=POOL); assert markets[0].rows[5]['name'] == 't300_buy_to_graduation'
L = at_limit('buy_of_two_lamports'); s, n, d, bps = L['s'], L['n'], L['d'], L['bps']
assert (L['amount'], d['fee'], n['quote'] - s['quote']) == (2, 1, 1) and d['out'] >= 1 and refuses(lambda: buy(s, bps, 1), 'the fee is all of the payment'), 'limit: the least payment that buys something'
L = at_limit('sell_that_pays_one_lamport'); s, n, d, bps = L['s'], L['n'], L['d'], L['bps']
assert (d['gross'], d['fee'], d['out']) == (2, 1, 1) and refuses(lambda: sell(s, bps, L['amount'] - 1), 'pays nothing'), 'limit: the least sale that pays something'
L = at_limit('buy_whose_fee_split_leaves_the_largest_remainder'); s, n, d = L['s'], L['n'], L['d']
assert (d['fee'], d['part'], d['aux'][2]) == (13, 3, 9) and 3 * d['fee'] == 10 * d['part'] + 9 and n['platform'] - s['platform'] == 10, 'limit: the largest remainder of a split'
L = at_limit('buy_to_one_lamport_before_graduation'); s, n, d, bps = L['s'], L['n'], L['d'], L['bps']
assert (n['quote'], n['phase'], d['change']) == (GRADUATION - 1, CURVE, 0) and buy(s, bps, payment_for(GRADUATION - s['quote'], bps))[0]['phase'] == POOL, 'limit: one lamport before graduation'
assert refuses(lambda: buy(s, bps, payment_for(GRADUATION - s['quote'] + 1, bps), whole=True), 'past the graduation amount')
# A curve that has 97 lamports left, at 3%: 100 lamports complete it and nothing is left of the order; of 101 lamports,
# which would pay a lamport more fee for the same 97, the fill takes 100 and gives one back.
L = at_limit('buy_that_completes_the_curve_to_the_lamport'); s, n, d, bps = L['s'], L['n'], L['d'], L['bps']
assert (GRADUATION - s['quote'], bps, L['amount'], d['fee'], d['change'], d['aux'][1], n['quote'], n['phase']) == (97, 300, 100, 3, 0, 0, GRADUATION, POOL) and payment_for(97, 300) == 100, 'limit: an order that completes the curve to the lamport'
assert 101 - fee_of(101, 300) == 97 and fee_of(101, 300) == 4 and fee_of(101, 300) * 10000 - 101 * 300 > 9999 - 300, 'limit: 101 lamports complete it too, with a lamport more fee: not the least payment'
L2 = at_limit('buy_that_completes_the_curve_and_leaves_one_lamport')
assert (L2['s'], L2['n'], L2['amount'], L2['d']['fee'], L2['d']['change'], L2['d']['out']) == (s, n, 101, 3, 1, d['out']), 'limit: an order of one lamport more gets that lamport back'
L = at_limit('pool_buy_that_leaves_one_base_unit'); s, n, d, bps = L['s'], L['n'], L['d'], L['bps']
assert (s['base'], s['quote'], s['phase'], n['base'], n['quote']) == (3, 1, POOL, 1, 3) and refuses(lambda: buy(dict(s, quote=0), bps, L['amount']), 'the whole base reserve'), 'limit: a buy leaves one base unit'
L = at_limit('pool_sell_that_leaves_one_lamport'); s, n, d, bps = L['s'], L['n'], L['d'], L['bps']
assert (s['base'], s['quote'], s['phase'], n['quote']) == (1_000, 3, POOL, 1) and refuses(lambda: sell(dict(s, base=0), bps, L['amount']), 'the whole quote reserve of a pool'), 'limit: a sale leaves one lamport'
L = at_limit('pool_buy_that_fills_the_quote_note'); s, n, d, bps = L['s'], L['n'], L['d'], L['bps']
assert s == graduated and n['quote'] + n['platform'] + n['creator'] + DUST == 2**64 - 1 and refuses(lambda: buy(s, bps, L['amount'] + 1), 'more than a note can hold'), 'limit: no cap but what a note can hold'
L = at_limit('claim_of_one_lamport'); assert (L['amount'], L['s']['creator'], L['n']['creator']) == (1, 1, 0), 'limit: the least claim'
# The price paid is the limit, to the unit: a hundred lamports for a million tokens; and a sale of a million tokens
# whose limit is exactly what it is paid. One unit of price further, each is refused.
L = at_limit('buy_that_pays_exactly_its_limit'); s, d, bps = L['s'], L['d'], L['bps']
assert (L['amount'], d['out'], L['limit']) == (100, PRICE_UNIT, 100) and L['amount'] * PRICE_UNIT == L['limit'] * d['out'] and refuses(lambda: buy(s, bps, L['amount'], L['limit'] - 1), 'above the limit of the order'), 'limit: a buy at exactly its limit'
L = at_limit('sale_that_is_paid_exactly_its_limit'); s, d, bps = L['s'], L['d'], L['bps']
assert (L['amount'], L['limit']) == (PRICE_UNIT, d['out']) and d['out'] * PRICE_UNIT == L['limit'] * L['amount'] and refuses(lambda: sell(s, bps, L['amount'], L['limit'] + 1), 'below the limit of the order'), 'limit: a sale at exactly its limit'
# In the chain: the first buy and the first sale of the first market were filled at the nearest price to their limit
# that a limit can state, and the first buy landed in the last slot of its order.
first_buy, first_sale = markets[0].rows[1], markets[0].rows[3]; assert (first_buy['name'], first_sale['name']) == ('t300_buy_a', 't300_sell_a')
before = lambda r: dict(zip(('base', 'quote', 'platform', 'creator'), r['old']), phase=r['phase'][0])
assert refuses(lambda: buy(before(first_buy), 300, first_buy['amount'], first_buy['order']['limit'] - 1), 'above the limit of the order') and refuses(lambda: sell(before(first_sale), 300, first_sale['amount'], first_sale['order']['limit'] + 1), 'below the limit of the order'), 'the limits of the first buy and the first sale are the nearest that accept'
assert first_buy['order']['last_slot'] == first_buy['window'][1] and refuses(lambda: buy(before(first_buy), 300, first_buy['amount'], first_buy['order']['limit'], first_buy['order']['last_slot'], first_buy['window'][1] + 1), 'the order has lapsed'), 'the first buy lands in the last slot of its order'
# The first move may choose its key, and need not: the same buy under the successor of the opening key.
L = at_limit('first_move_that_keeps_the_successor_key'); x = L['x']; kept = next_pool_key(keys['t300', 1])
assert (L['s'], L['n'], L['d']) == (before(first_buy), dict(zip(('base', 'quote', 'platform', 'creator'), first_buy['new']), phase=CURVE), dict(out=first_buy['delta'][0], fee=first_buy['delta'][1], gross=first_buy['delta'][2], part=first_buy['delta'][3], aux=first_buy['aux'], change=0)), 'limit: the first move, again'
assert [int(v) for v in x['pool_key']] == [keys['t300', 1], kept] and int(x['key'][1]) == key_commitment(kept) != key_commitment(keys['t300', 2]) and int(x['flags'][7]) == 0 and int(x['request'][0]) == 1, 'limit: the first move under the successor key'
assert decrypt(kept, int(x['anchors'][4]), [int(v) for v in x['checkpoint']])[:4] == first_buy['new'], 'limit: its checkpoint opens with the successor key'
# The relation does not name a tree: the second buy with its new notes in the pool's next tree.
L = at_limit('fill_whose_new_notes_are_in_another_tree', tree=1); second = markets[0].rows[2]; assert second['name'] == 't300_buy_b' and L['n'] == dict(zip(('base', 'quote', 'platform', 'creator'), second['new']), phase=CURVE), 'limit: the second buy, again'
assert all(v['tree_id'] == 1 for v in L['x']['outputs']) and all(v['tree_id'] == 0 for v in L['x']['inputs']) and [int(v) for v in L['x']['anchors'][2:4]] != [num(v) for v in state[NAMES.index('t300_buy_b')]['w'][17:19]], 'limit: new notes in another tree are other notes'

# ----- refunds at a limit -----
REFUND_LIMITS = ['refund_of_an_order_no_fill_could_take', 'refund_of_one_lamport']
assert (fx / 'refund-limits.txt').read_text().split() == REFUND_LIMITS, 'refund-limits.txt: the refunds at a limit'
def refund_at_limit(name):
    x = witness(f'limit_{name}', REFUND_PUBLIC, REFUND_PRIVATE); raw = b''.join(fields(f'limit_{name}', REFUND_FIELDS)); f = [int(v) for v in x['order']]; gone = note(x['spent']); back = note(x['paid'])
    assert [int(v) for v in x['pool']] == [num(v) for v in limbs(pools[0])] and int(x['ring']) == RING and int(x['not_before']) > f[2] and f[2] < 2**64, f'limit {name}: market, ring and slots'
    assert is_pool_note(gone, pools[0], gone['asset'], gone['amount'], order_hash(f)) and gone['amount'] >= 1 and (back['asset'], back['amount'], back['owner'], back['ring_data']) == (gone['asset'], gone['amount'], f[4], 0), f'limit {name}: the order note, paid back whole to the address it names'
    assert int(x['private_tx_hash']) == poseidon(gone['hash'], back['hash'], 0, int(x['private_blinding'])) and (int(x['result']) - result_pad(gone['blinding'], int(x['private_tx_hash']), 0)) % R == back['blinding'], f'limit {name}: private hash and result'
    proof = c / 'proofs' / f'limit_{name}'
    assert (proof / 'public_inputs.bin').read_bytes() == REFUND_FIELDS.to_bytes(8, 'little') + raw and len((proof / 'proof.bin').read_bytes()) == 128 and 'Proof verified' in (e / f'verify-limit_{name}.txt').read_text(), f'limit {name}: its proof'
    assert not (c / 'export' / f'limit_{name}').exists() and not (fx / f'limit_{name}.instruction.bin').exists(), f'limit {name}: not a refund of a market'
    return f, gone, back
# An order no fill could take still has its way back: the refund relation reads its last slot and its address only.
f, gone, back = refund_at_limit('refund_of_an_order_no_fill_could_take')
assert (f[0], f[1], f[3]) == (7, prf('an-odd-limit', 0), prf('an-odd-nonce', 0)) and f[1] >= 2**64 and f[3] >= 2**64 and f[4] == wallets['alice']['owner'], 'limit: a side that does not exist, a limit and a nonce that are no 64-bit numbers'
assert refuses(lambda: buy(FRESH, 300, gone['amount'], f[1], f[2]), 'an order whose limit or last slot is no 64-bit number'), 'limit: no fill takes such an order'
f, gone, back = refund_at_limit('refund_of_one_lamport'); assert gone['amount'] == back['amount'] == 1, 'limit: the least refund'

# ----- what is left at the end -----
# Two base notes are still held when the first market ends (the buy that completed the curve and the buy in the
# pool, which was offered for sale and paid back); the other two markets end with the whole supply back in the pool.
assert sorted(f'{m.label}_{k}' for m in markets for k in m.held) == ['t300_buy_to_graduation', 't300_pool_buy'], 'base notes still held'
vks = {sha((c / f'export/{n}/verifying_key.solana.bin').read_bytes()) for n in NAMES}; refund_vks = {sha((c / f'export/{n}/verifying_key.solana.bin').read_bytes()) for n in REFUND_NAMES}
assert len(vks) == 1 and len(refund_vks) == 1 and vks != refund_vks, 'the exports carry one verifying key per relation, and the two differ'
outputs_made = sum(SHAPE[r['op']][1] + int(r['change'] > 0) for r in expected); orders_made = sum(1 for r in expected if r['order']) + len(REFUNDS)
assert (outputs_made, orders_made) == (46, 12) and len(made) == leaf == 6 + orders_made + outputs_made + len(REFUNDS) == 66 and len(spent) == sum(SHAPE[r['op']][0] for r in expected) + len(REFUNDS) == 44, 'leaves: six notes of creation, twelve order notes, the outputs of sixteen transitions and of two refunds'
assert results_opened == 15, 'what was paid was opened for ten fills, three claims and two refunds'

# ----- nothing a transition or a refund publishes contains a hidden value in the clear -----
# Public by design and therefore not searched for: the market, its ring, its fee tier and the two addresses its fees
# are paid to; the version and the slot window; the phase before and after; for a refund the first slot it may land
# in. Each hidden number is searched as 8 bytes, each field element as 32 bytes, in both byte orders. (At the moment
# of graduation the quote reserve is known by rule; it is searched for all the same.)
SEARCHED = 322
searched = 0
for label, value, width in secrets:
    if width == 8 and value < 2**16: continue
    for pattern in {value.to_bytes(width, 'little'), value.to_bytes(width, 'big')}:
        for where, data in published: assert pattern not in data, f'{label} appears in the clear in the {where}'
    searched += 1
assert searched == SEARCHED, f'{searched} hidden values were searched for, not {SEARCHED}'

# The constraint each refused witness must be the first to fail: a line of its relation, then the witnesses.
REFUSED_AT = [
    ('require_eq(open*key[0],z);',
     'open_with_a_prior_pool_key'),
    ('require_eq((one-open)*(key[0]-key_commitment(pool_key[0])),z);',
     'prior_pool_key_not_the_committed_one'),
    ('require_eq((one-open-first)*(pool_key[1]-next_pool_key(pool_key[0])),z);',
     'next_pool_key_chosen_after_the_first_move pool_key_not_moved_forward pool_key_replaced_after_graduation'),
    ('require_eq(key[1],key_commitment(pool_key[1]));',
     'next_key_commitment_wrong'),
    ('for i in 0..7 { require_eq(checkpoint[i],plain[i]+checkpoint_pad(pool_key[1],nonce,i as u64)); }',
     'checkpoint_base_reserve_altered checkpoint_quote_reserve_altered checkpoint_platform_fees_altered '
     'checkpoint_creator_fees_altered checkpoint_state_salt_altered checkpoint_base_blinding_altered '
     'checkpoint_quote_blinding_altered checkpoint_sealed_for_another_transaction checkpoint_under_the_prior_key '
     'checkpoint_of_the_prior_state checkpoint_with_the_two_ledgers_swapped '
     'checkpoint_with_the_fees_folded_into_the_reserve checkpoint_blindings_swapped '
     'checkpoint_of_the_first_move_under_a_key_the_opener_knows'),
    ('for i in 0..4 { r128(config[i]); }',
     'pool_address_limb_of_129_bits base_mint_limb_of_129_bits'),
    ('let bps=config[5];require_eq((bps-f(200))*(bps-f(300))*(bps-f(400)),z);',
     'fee_tier_of_250_basis_points'),
    ('for i in 0..4 { r64(old[i]);r64(new[i]);r64(delta[i]); }',
     'sell_for_more_than_the_quote_reserve'),
    ('for i in 0..3 { r64(aux[i]); }',
     'buy_pays_out_one_unit_more_with_the_remainder_to_match '
     'sell_pays_out_one_lamport_more_with_the_remainder_to_match buy_fee_one_lamport_short_with_the_slack_to_match '
     'sell_fee_one_lamport_short_with_the_slack_to_match creator_part_one_lamport_more_with_the_remainder_to_match'),
    ('for i in 0..3 { r64(request[i]); }',
     'version_of_65_bits'),
    ('r64(amount);r64(change);',
     'amount_of_65_bits'),
    ('r64(amount-one);',
     'claim_of_nothing'),
    ('r64(amount-change);',
     'change_of_more_than_the_order_holds'),
    ('r64(old[1]+old[2]+old[3]+f(DUST));r64(new[1]+new[2]+new[3]+f(DUST));',
     'buy_one_lamport_more_than_a_note_can_hold'),
    ('r64(request[0]+one);r64(request[2]-request[1]);',
     'window_that_ends_before_it_starts'),
    ('r64(f(32)-(request[2]-request[1]));',
     'window_of_34_slots'),
    ('for i in 0..9 { bit(flags[i]); }',
     'flag_that_is_not_a_bit phase_moved_by_a_flag_of_two'),
    ('require_eq(o+b+t+cp+cc,one);',
     'two_operations_at_once no_operation_moves_the_phase'),
    ('require_eq(o*request[0],z);',
     'open_at_a_later_version'),
    ('r64(moved*(request[0]-one));',
     'buy_at_the_version_of_an_opening claim_at_the_version_of_an_opening'),
    ('require_eq(first*(request[0]-one),z);',
     'second_move_claims_to_be_the_first'),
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
    ('require_eq(o*(amount-f(SUPPLY)),z);',
     'open_with_another_amount'),
    ('require_eq(o*(new[0]-f(SUPPLY)),z);',
     'open_with_one_unit_less'),
    ('for i in 1..4 { require_eq(o*new[i],z); }',
     'open_with_fees_owed'),
    ('for i in 0..6 { require_eq((one-trade)*order[i],z); }',
     'claim_with_a_limit claim_that_names_an_address open_with_an_order'),
    ('for i in 0..4 { require_eq((one-trade)*delta[i],z); }',
     'claim_with_a_fee'),
    ('for i in 0..3 { require_eq((one-trade)*aux[i],z); }',
     'claim_with_a_price_remainder open_with_a_fee_slack claim_with_a_split_remainder'),
    ('require_eq((one-grad)*change,z);',
     'buy_on_the_curve_filled_in_part sale_filled_in_part buy_in_the_pool_filled_in_part claim_with_change'),
    ('require_eq((one-ch)*change,z);',
     'change_that_is_not_paid'),
    ('r64(ch*(change-one));',
     'change_note_without_change'),
    ('require_eq(trade*(order[0]-b-f(2)*t),z);',
     'sale_that_fills_a_buy_order buy_that_fills_a_sell_order order_of_a_side_that_does_not_exist order_without_a_side'),
    ('r64(limit);r64(last_slot);',
     'limit_of_65_bits last_slot_of_65_bits'),
    ('require_eq(trade*(fee*f(10000)-fee_base*bps-aux[1]),z);',
     'buy_fee_one_lamport_short sell_fee_one_lamport_short'),
    ('r64(trade*(f(9999)-aux[1]));',
     'buy_fee_one_lamport_more_with_the_slack_to_match sell_fee_one_lamport_more_with_the_slack_to_match'),
    ('r64(grad*(f(9999)-bps-aux[1]));',
     'curve_completed_with_a_lamport_more_than_it_takes'),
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
    ('r128(b*(limit*out-used*f(PRICE_UNIT)));',
     'buy_at_one_unit_above_its_limit buy_that_pays_a_unit_of_price_more_than_its_limit '
     'buy_order_that_accepts_no_price'),
    ('r128(t*(out*f(PRICE_UNIT)-limit*amount));',
     'sale_at_one_unit_below_its_limit sale_that_is_paid_a_unit_of_price_less_than_its_limit'),
    ('r64(trade*(last_slot-request[2]));',
     'fill_one_slot_after_the_order_lapsed fill_of_an_order_that_lapsed_long_ago'),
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
     'buy_one_lamport_past_graduation order_used_whole_past_the_end_of_the_curve '
     'reaches_graduation_but_stays_on_the_curve'),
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
    ('require_eq(prior,state_hash(config,old,phase[0],request[0],salt[0],key[0]));',
     'prior_state_hash_of_another_state prior_state_of_a_market_with_another_creator'),
    ('require_eq(successor,state_hash(config,new,phase[1],request[0]+one,salt[1],key[1]));',
     'successor_keeps_the_version'),
    ('for i in 0..4 { require_eq(result[i],moved*(paid[i]+result_pad(secret,anchors[4],i as u64))); }',
     'result_amount_altered result_blinding_altered result_change_altered result_change_blinding_altered '
     'result_of_a_fill_sealed_with_the_pool_key result_of_a_fill_sealed_with_a_secret_nobody_was_given '
     'result_sealed_for_another_transaction result_that_tells_the_seller_another_amount result_that_hides_the_change '
     'result_with_the_blinding_of_another_note result_of_a_claim_under_the_prior_key claim_without_a_result '
     'opening_with_a_result'),
    ('for i in 0..2 { require_eq(mint[i],asset[i]); }',
     'change_paid_in_the_base_asset claim_paid_in_the_base_asset sell_order_that_holds_lamports '
     'buy_order_that_holds_base buyer_paid_in_the_quote_asset seller_paid_in_the_base_asset '
     'order_note_of_the_base_asset_of_another_market'),
    ('require_eq(Field::from(note.domain),Field::from(Utxo::default().domain));',
     'trader_paid_with_a_padding_note'),
    ('require_eq(note.data_hash,f(0));',
     'payment_note_with_data reserve_note_with_data order_note_with_data'),
    ('require_eq(note.ring_data_hash,ring_data);',
     'new_base_reserve_made_an_order new_quote_reserve_made_an_order payment_note_with_ring_data '
     'change_note_with_ring_data spent_reserve_note_with_ring_data order_note_that_commits_to_another_limit '
     'order_note_that_commits_to_a_later_last_slot order_note_that_commits_to_another_nonce '
     'order_note_that_commits_to_another_viewing_key order_note_that_is_a_plain_note '
     'order_note_that_commits_to_another_address'),
    ('require_eq(note.ring_program_id,ring);',
     'config_of_another_ring reserve_input_of_the_default_ring order_note_of_another_ring payment_note_of_another_ring '
     'payment_note_of_the_default_ring change_note_of_the_default_ring new_reserve_note_of_the_default_ring'),
    ('require_eq(Field::from(note.amount),amount);',
     'change_kept_in_the_reserve_note quote_note_without_the_fees_owed quote_note_without_the_lamport_of_creation '
     'trader_paid_one_unit_more_than_stated order_note_holds_less_than_the_fill_takes '
     'order_note_holds_more_than_the_fill_takes reserve_input_smaller_than_the_state '
     'open_from_a_note_smaller_than_the_supply change_note_of_one_lamport_more change_note_of_one_lamport_less '
     'unused_change_slot_that_holds_a_lamport pool_reserve_note_smaller_than_the_state'),
    ('for i in 0..2 { require_eq(owner[i],pool[i]); }',
     'order_note_owned_by_its_maker order_note_of_another_market new_base_reserve_owned_by_the_trader '
     'new_quote_reserve_owned_by_the_seller new_quote_reserve_owned_by_the_service '
     'pool_reserve_after_graduation_owned_by_the_platform'),
    ('require_eq(note.owner.nullifier_pk(),pool_nk);',
     'reserve_input_under_a_key_somebody_holds reserve_output_under_a_key_somebody_holds '
     'order_note_under_a_key_somebody_holds graduated_quote_reserve_under_a_key_somebody_holds'),
    ('require(ring!=z);',
     'market_of_the_default_ring'),
    ('require(config[2]+config[3]!=z);',
     'base_asset_is_the_quote_asset'),
    ('require(blinding!=z);',
     'private_hash_without_a_blinding'),
    ('require_eq((one-o)*(paid[1]-trade*order[4]-cp*config[7]-cc*config[6]),z);',
     'claim_of_the_creator_paid_to_a_trader claim_of_the_creator_paid_to_the_platform '
     'claim_of_the_platform_paid_to_the_creator claim_of_the_platform_paid_to_the_service buyer_paid_to_another_wallet '
     'seller_paid_to_the_service pool_seller_paid_to_the_platform buyer_paid_under_another_nullifier_key '
     'payment_kept_by_the_market'),
    ('require_eq(ch*(rest[1]-order[4]),z);',
     'change_paid_to_another_wallet change_paid_to_the_platform change_kept_by_the_market'),
    ('for i in 0..2 { require_eq(anchors[i],ih[i]); }',
     'reserve_input_not_the_anchored_note anchor_of_another_reserve_input'),
    ('for i in 0..2 { require_eq(anchors[2+i],oh[i]); }',
     'reserve_output_not_the_anchored_note anchor_of_another_reserve_output'),
    ('require_eq(anchors[4],poseidon(&[ic,oc,z,blinding]).unwrap());',
     'private_hash_of_another_transaction private_hash_that_leaves_the_order_out '
     'private_hash_that_leaves_the_change_out'),
]
REFUND_REFUSED_AT = [
    ('r128(pool[0]);r128(pool[1]);',
     'refund_market_limb_of_129_bits'),
    ('require(ring!=z);',
     'refund_in_the_default_ring'),
    ('require(private_blinding!=z);',
     'refund_private_hash_without_a_blinding'),
    ('for i in 0..2 { require_eq(owner[i],pool[i]); }',
     'refund_of_a_note_that_is_not_the_markets refund_from_another_market'),
    ('require_eq(spent.owner.nullifier_pk(),pool_nk);',
     'refund_of_a_note_under_a_key_somebody_holds'),
    ('require_eq(Field::from(spent.domain),Field::from(Utxo::default().domain));',
     'refund_of_a_padding_note'),
    ('require_eq(spent.ring_program_id,ring);',
     'refund_stated_for_another_ring'),
    ('require_eq(spent.data_hash,z);',
     'refund_of_a_note_with_data'),
    ('require_eq(spent.ring_data_hash,poseidon(&[f(ORDER_DOMAIN),order[0],order[1],order[2],order[3],poseidon(&[order[4],order[5]]).unwrap()]).unwrap());',
     'refund_that_states_an_earlier_last_slot refund_that_states_another_address refund_that_states_another_nonce '
     'refund_of_the_quote_reserve refund_of_the_base_reserve'),
    ('r64(Field::from(spent.amount)-f(1));',
     'refund_of_a_note_that_holds_nothing'),
    ('r64(order[2]);r64(not_before);',
     'refund_whose_first_slot_is_no_slot refund_of_an_order_whose_last_slot_is_no_slot'),
    ('r64(not_before-order[2]-f(1));',
     'refund_in_the_last_slot_of_the_order refund_long_before_the_order_lapses'),
    ('require_eq(Field::from(paid.domain),Field::from(Utxo::default().domain));',
     'refund_paid_as_a_padding_note'),
    ('require_eq(paid.ring_program_id,ring);',
     'refund_paid_into_another_ring refund_paid_into_the_default_ring'),
    ('require_eq(paid.data_hash,z);',
     'refund_paid_as_a_note_with_data'),
    ('require_eq(paid.ring_data_hash,z);',
     'refund_paid_as_an_order'),
    ('for i in 0..2 { require_eq(back[i],held[i]); }',
     'refund_of_lamports_paid_in_tokens refund_of_tokens_paid_in_lamports'),
    ('require_eq(Field::from(paid.amount),Field::from(spent.amount));',
     'refund_of_one_lamport_less refund_of_one_unit_more'),
    ('require_eq(paid.owner.hash().unwrap(),order[4]);',
     'refund_to_another_wallet refund_to_the_service'),
    ('require_eq(private_tx_hash,poseidon(&[ih,oh,z,private_blinding]).unwrap());',
     'refund_private_hash_of_another_transaction refund_stated_for_another_transaction '
     'refund_of_another_note_than_the_transaction_spends'),
    ('require_eq(result,paid.blinding+poseidon(&[f(RESULT_DOMAIN),spent.blinding,private_tx_hash,z]).unwrap());',
     'refund_result_altered refund_result_sealed_with_a_secret_its_maker_does_not_have '
     'refund_result_with_the_blinding_of_another_note'),
]

# ----- refused witnesses: the line the native run named, the constraint expected there, and the circuit tool's own report -----
def refusals(source_file, listing, table, entry, helpers, in_body, in_helpers, stated_count, never_first, shown):
    """Every refused witness of one relation: refused natively at the line expected, refused by the circuit tool at
    the same line (or, inside a helper, at the helper's call), and nothing written for it."""
    source = (c / source_file).read_text().split('\n'); count = FIELDS if entry == 'market_transition' else REFUND_FIELDS
    negatives = [l.split(' ') for l in (fx / listing).read_text().splitlines()]; refused = [n for n, _ in negatives]
    want = {n: text for text, group in table for n in group.split()}
    assert len(refused) == len(set(refused)) == len(want) and set(want) == set(refused) and not set(refused) & set(NAMES + LIMITS + REFUND_NAMES + REFUND_LIMITS), f'{listing}: {len(want)} different names, the ones expected here'
    def function_of(line):
        for i in range(line - 1, -1, -1):
            found = re.match(r'(?:pub )?fn (\w+)', source[i])
            if found: return found.group(1)
    called = {f: [i + 1 for i, l in enumerate(source) if l.startswith(f'    {f}(')] for f in helpers}
    assert all(len(v) == 1 for v in called.values()), f'{entry} calls each of its helpers once'
    hit = {}; same_line = in_helper = 0
    for name, line in negatives:
        line = int(line); text = source[line - 1].strip(); assert text == want[name], f'{name}: refused at line {line}, `{text}`, and not at `{want[name]}`'
        hit.setdefault(line, []).append(name)
        said = (e / f'negative/{name}.txt').read_text(); assert 'error: witness does not satisfy the circuit' in said, f'{name}: not refused by the circuit tool as an unsatisfied witness'
        at = re.findall(r'^  src/lib\.rs:(\d+):\d+  (.*)$', said, re.M); assert len(at) == 1, f'{name}: the circuit tool names no line of the relation'
        named = int(at[0][0]); assert at[0][1].strip() == source[named - 1].strip(), f'{name}: the line the circuit tool quotes is not that line of the pinned relation'
        where = function_of(line)
        if where == entry: assert named == line, f'{name}: the circuit tool names line {named}, the native run line {line}'; same_line += 1
        else:
            helper = 'bind_movement' if where in ('note_hash', 'pool_note') else where; assert helper in called and named == called[helper][0], f'{name}: the circuit tool names line {named}, not the call of {helper}'; in_helper += 1
            chain = re.findall(r'^  in (.+)$', said, re.M); assert not chain or chain[0].startswith(helper) and (where not in ('note_hash', 'pool_note') or where in chain[0]), f'{name}: {chain}'
        assert not list((c / 'refused' / name).glob('*')), f'{name}: the circuit tool wrote output for a refused witness'
        assert not (fx / f'{name}.instruction.bin').exists() and not (c / 'proofs' / name).exists() and not (c / 'export' / name).exists(), f'{name}: a proof exists for a refused witness'
        assert (fx / f'{name}.json').is_file() and len((fx / f'{name}.public.le').read_bytes()) == count * 32, f'{name}: the refused witness itself'
    assert (same_line, in_helper) == (in_body, in_helpers), f'{listing}: refusals inside the body of the relation and inside its helpers: {same_line}, {in_helper}'
    # Every line of the relation that states a constraint is the first one some refused witness fails -- except
    # these, which can never be the first.
    first = next(i for i, l in enumerate(source) if l.startswith(shown))
    stated = [i + 1 for i, l in enumerate(source) if i > first and re.search(r'\b(require_eq|require|r64|r128|bit)\(', l) and not re.match(r'\s*(//|fn |pub fn |#)', l)]
    assert len(stated) == stated_count and set(hit) <= set(stated) and [source[i - 1].strip() for i in stated if i not in hit] == list(never_first), f'{source_file}: which lines a refused witness fails first'
    return source, negatives, want, dict(witnesses=len(refused), where_the_circuit_tool_names_the_same_line=same_line, inside_a_helper_whose_call_the_circuit_tool_names=in_helper, lines_that_state_a_constraint=len(stated), of_which_some_refused_witness_fails_first=len(hit), never_the_first_to_fail=never_first)
NEVER_FIRST = {
    'r128(trade*((steps*new[0]+curve*f(SUPPLY))*(steps*new[1]+curve*f(GRADUATION_VALUATION))-x*y));': 'follows from the price being rounded down: the line states the property the price rule is there for, a second time',
    'let h=note.hash_with(&owner,&spr_circuit::hash_bytes(&note.asset).unwrap()).unwrap();require(h!=f(0));[h,owner]': 'would take a Poseidon preimage of zero',
    'let i2=chain2([ih[0],ih[1]]);let o2=chain2([oh[0],oh[1]]);require(i2!=z);require(o2!=z);': 'would take a Poseidon preimage of zero',
    'require(trade*i3+(one-trade)!=z);require((one-o)*o3+o!=z);require(ch*o4+(one-ch)!=z);': 'would take a Poseidon preimage of zero',
}
REFUND_NEVER_FIRST = {'let ih=spent.hash().unwrap();let oh=paid.hash().unwrap();require(ih!=z);require(oh!=z);': 'would take a Poseidon preimage of zero'}
source, negatives, want, market_refusals = refusals('circuit/src/lib.rs', 'negatives.txt', REFUSED_AT, 'market_transition', ('seal_checkpoint', 'bind_movement'), 130, 93, 88, NEVER_FIRST, 'fn seal_checkpoint(')
refund_source, refund_negatives, refund_want, refund_refusals = refusals('refund/src/lib.rs', 'refund-negatives.txt', REFUND_REFUSED_AT, 'order_refund', (), 36, 0, 22, REFUND_NEVER_FIRST, 'pub fn order_refund(')
assert (len(negatives), len(refund_negatives)) == (223, 36) and all(n.startswith('refund_') for n, _ in refund_negatives) and not any(n.startswith('refund_') for n, _ in negatives), 'refused witnesses: 223 of the market relation, 36 of the refund relation'
# The market relation's constants are the profile stated above, the two relations read one kind of order and seal a
# result alike, and the market relation has no operation besides the five.
constant = lambda text, name: re.search(r'^pub const ' + name + r':[^=]+=(.+);$', '\n'.join(text), re.M).group(1).replace('_', '')
assert [constant(source, n) for n in ('SUPPLY', 'START_VALUATION', 'GRADUATION_VALUATION', 'STEEPNESS', 'GRADUATION_QUOTE', 'CREATOR_SHARE', 'DUST', 'PRICE_UNIT')] == [str(SUPPLY), str(START), str(END), str(STEEPNESS), str(GRADUATION), '[3,10]', str(DUST), str(PRICE_UNIT)], 'the constants of the market relation'
assert CREATOR_PERCENT * 10 == 3 * 100 and [constant(source, n) for n in ('CURVE', 'POOL', 'OPEN', 'BUY', 'SELL', 'CLAIM_PLATFORM', 'CLAIM_CREATOR')] == ['0', '1', '0', '1', '2', '3', '4'], 'phases and operations of the market relation'
assert int(constant(source, 'ORDER_DOMAIN'), 16) == int(constant(refund_source, 'ORDER_DOMAIN'), 16) == ORDER_DOMAIN and int(constant(refund_source, 'RESULT_DOMAIN'), 16) == tag('GHOSTMKR'), 'the two relations read one kind of order and seal what they pay alike'
assert len(re.findall(r'^pub const \w+:', '\n'.join(source), re.M)) == 16 and len(re.findall(r'^pub const \w+:', '\n'.join(refund_source), re.M)) == 2, 'a relation declares another constant'
assert source[-4:] == ['#[cfg(not(xark))]', '#[path = "../../refund/src/lib.rs"]', 'pub mod refund;', ''] and sum('#[circuit]' in l for l in source) == sum('#[circuit]' in l for l in refund_source) == 1, 'one circuit per crate; the market crate sees the refund relation natively only'

# ----- the Rust phase and the circuit tool's logs -----
relation = (e / 'relations.txt').read_text()
assert 'test result: ok. 1 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out' in relation, 'the relation phase did not pass'
assert re.findall(r'^GHOST V49A CURVE COMPLETED BY ONE BUY fee_bps=(\d+) paid=(\d+) fee=(\d+) raised=(\d+) sold=(\d+) left_in_the_pool=(\d+) valuation_before=(\d+) valuation_after=(\d+)$', relation, re.M) == \
       [(str(bps), *(str(v) for v in COMPLETE[bps][:5]), str(START), str(COMPLETE[bps][5])) for _, bps, _ in MARKETS], 'phase: one buy to graduation per fee tier'
assert re.findall(r'^GHOST V49A MARKET RELATION ACCEPTED (\w+) version=(\d+) phase=(\d) notes=(\d)>(\d) shape=(\dx\d) by_the_stated_rules=true$', relation, re.M) == \
       [(r['name'], str(r['version'] + 1), str(r['phase'][1]), str(SHAPE[r['op']][0]), str(SHAPE[r['op']][1] + int(r['change'] > 0)), SHAPE[r['op']][2]) for r in expected], 'phase: accepted transitions'
assert re.findall(r'^GHOST V49A REFUND RELATION ACCEPTED (\w+) last_slot=(\d+) not_before=(\d+) notes=1>1 shape=1x2$', relation, re.M) == [(r['name'], str(r['order']['last_slot']), str(r['not_before'])) for r in REFUNDS], 'phase: accepted refunds'
assert re.findall(r'^GHOST V49A MARKET RELATION ACCEPTED AT A LIMIT (\w+)$', relation, re.M) == LIMITS and re.findall(r'^GHOST V49A REFUND RELATION ACCEPTED AT A LIMIT (\w+)$', relation, re.M) == REFUND_LIMITS, 'phase: transitions and refunds accepted at a limit'
assert re.findall(r'^GHOST V49A MARKET RELATION REFUSED (\w+) at line (\d+): (.*)$', relation, re.M) == [(n, l, want[n]) for n, l in negatives], 'phase: refused witnesses of the market relation and their lines'
assert re.findall(r'^GHOST V49A REFUND RELATION REFUSED (\w+) at line (\d+): (.*)$', relation, re.M) == [(n, l, refund_want[n]) for n, l in refund_negatives], 'phase: refused witnesses of the refund relation and their lines'
last = {m.label: m.rows[-1]['name'] for m in markets}
assert re.findall(r'^GHOST V49A CHECKPOINT REOPENED (\w+) version=(\d+) reserve_notes=2 next_spends_them=(\w+) wrong_keys_refused=(\d)$', relation, re.M) == \
       [(r['name'], str(r['version'] + 1), 'false' if r['name'] in last.values() else 'true', '4' if r['version'] == 0 else '5') for r in expected], 'phase: every checkpoint reopened, wrong keys refused'
by = lambda r: 'the_pool_key' if r['op'] in (CLAIM_PLATFORM, CLAIM_CREATOR) else 'the_blinding_of_its_order_note'
assert re.findall(r'^GHOST V49A PAYMENT REOPENED (\w+) by=(\w+) with=(\w+) notes=(\d) wrong_secrets_refused=(\d)$', relation, re.M) == \
       [(r['name'], ROLES[r['payee']], by(r), str(1 + int(r['change'] > 0)), '3') for r in expected if r['op'] != OPEN] + [(r['name'], r['order']['who'], 'the_blinding_of_its_order_note', '1', '1') for r in REFUNDS], 'phase: every payment reopened by the one it was paid to'
assert f'GHOST V49A RELATIONS AND FIXTURES EXPORTED markets=3 transitions=16 refunds=2 limits={len(LIMITS)} refund_limits={len(REFUND_LIMITS)} refused=223 refunds_refused=36 stated_rules=HELD checkpoints_reopened=16 payments_reopened={results_opened} leaves={leaf}\n' in relation, 'phase: final line'
def tool(setup_file, inspect_file, seed, leaves):
    setup = (e / setup_file).read_text(); assert 'seeded setup' in setup and f'--deterministic-rng {seed}' in setup, f'{setup_file}: the key of this gate is the seeded test key'
    inspect = (e / inspect_file).read_text(); size = re.search(r'^Constraints:\s+(\d+)$', inspect, re.M); digest = re.search(r'^Circuit digest:\s+([0-9a-f]{32})\b', inspect, re.M)
    assert f'({leaves} leaves)' in inspect.split('private inputs:')[0] and size and digest, f'{inspect_file}: the circuit tool\'s description of the relation: {leaves} public fields'
    return int(size.group(1)), digest.group(1)
market_size, market_digest = tool('setup.txt', 'inspect.txt', 4711, FIELDS); refund_size, refund_digest = tool('setup-refund.txt', 'inspect-refund.txt', 4712, REFUND_FIELDS)
assert market_digest != refund_digest and refund_size * 3 < market_size, 'two relations: the refund relation is the small one'

# ----- summary -----
def money(m):
    trades = [r for r in m.rows if r['op'] in (BUY, SELL)]; fees = sum(r['delta'][1] for r in trades); creator = sum(r['delta'][3] for r in trades)
    claims = {who: sum(r['amount'] for r in m.rows if r['op'] == op) for who, op in (('platform', CLAIM_PLATFORM), ('creator', CLAIM_CREATOR))}
    assert fees == sum(claims.values()) + m.s['platform'] + m.s['creator'] == m.fees, f'{m.label}: every fee is owed or was claimed'
    after = [r for r in trades if r['flags'][5]]
    return {'fee_basis_points': m.bps, 'transitions': len(m.rows), 'orders_filled': len(trades), 'of_which_after_graduation': len(after), 'orders_paid_back': len(m.refunds), 'fees_charged': fees, 'of_which_owed_to_the_creator': creator, 'of_which_owed_to_the_platform': fees - creator,
            'fees_charged_after_graduation': sum(r['delta'][1] for r in after), 'of_which_owed_to_the_creator_after_graduation': sum(r['delta'][3] for r in after),
            'claimed': claims, 'still_owed_at_the_end': {'platform': m.s['platform'], 'creator': m.s['creator']}, 'held_by_buy_orders_that_were_filled': m.paid_in, 'of_which_returned_as_change': m.changed, 'paid_out_to_sellers': m.paid_out,
            'base_reserve_at_the_end': m.s['base'], 'quote_reserve_at_the_end': m.s['quote'], 'phase_at_the_end': m.s['phase'], 'base_still_held_by_traders': sum(u for _, u in m.held.values())}
(e / 'gate-status.json').write_text(json.dumps({
    'release': 'BLOCKED', 'suite_revision': 'V49A',
    'scope': 'the two relations of the market door -- the launch profile of V47A FIX1 as a relation over notes of a ring that fills orders, and the refund of an order nobody filled: three markets, one per fee tier, every transition held against the stated rules and proven with a seeded test key; synthetic keys and assets; no GHOST program, no shielded pool proof, no ledger',
    'market_relation': 'PASSED_LOCAL_SEEDED_KEY', 'refund_relation': 'PASSED_LOCAL_SEEDED_KEY',
    'profile': {'supply_base_units': SUPPLY, 'starting_valuation_lamports': START, 'graduation_valuation_lamports': END, 'raised_at_graduation_lamports': GRADUATION, 'fee_tiers_basis_points': list(TIERS),
                'fee_taken_in': 'the quote asset: from what a buy uses of its order, from the proceeds of a sell; rounded up', 'fee_after_graduation': 'the same tier', 'creator_share_of_every_fee_percent': CREATOR_PERCENT,
                'platform_share_of_every_fee_percent': 100 - CREATOR_PERCENT, 'split_after_graduation': 'the same, by the relation', 'operations_that_add_or_remove_liquidity': 0, 'burned_at_graduation': 0, 'charged_at_graduation': 0,
                'charged_for_an_order_or_a_refund': 0, 'cap_on_the_quote_reserve': 'none; a note holds at most 2^64 - 1 lamports', 'lamport_kept_in_the_quote_reserve_note': DUST,
                'held_against': 'the ten trades V47A FIX1 proved, priced here again to the same numbers', 'trades_of_v47a_fix1_repriced': V47_TRADES},
    'order': {'commitment': 'Poseidon(GHOSTORD, side, limit, last slot, nonce, Poseidon(owner hash, viewing key hash)): the ring data hash of a note the market\'s address owns', 'side': {'buy': SIDE_BUY, 'sell': SIDE_SELL},
              'limit': 'lamports for a million tokens: a buy pays no more, fee included; a sale is paid no less, fee taken off', 'price_unit_base_units': PRICE_UNIT, 'last_slot': 'a fill lands no later; a refund lands later',
              'filled': 'whole; the buy that completes the curve takes the least payment that completes it and returns the rest', 'paid_to': 'the address the order names, and no other', 'cancelled_before_its_last_slot': 'not possible'},
    'one_buy_to_graduation': {str(bps): {'paid': v[0], 'fee': v[1], 'raised': v[2], 'base_sold': v[3], 'base_left_in_the_pool': v[4], 'valuation_after_lamports': v[5]} for bps, v in COMPLETE.items()},
    'market_relation_public_fields': FIELDS, 'refund_relation_public_fields': REFUND_FIELDS, 'constraints_reported_by_the_circuit_tool': {'market': market_size, 'refund': refund_size},
    'circuit_digests_reported_by_the_circuit_tool': {'market': market_digest, 'refund': refund_digest},
    'markets': {m.label: money(m) for m in markets}, 'transitions_proven': len(NAMES), 'refunds_proven': REFUND_NAMES, 'transitions_at_a_limit_proven': LIMITS, 'refunds_at_a_limit_proven': REFUND_LIMITS,
    'application_proof_bytes': 256, 'application_instruction_bytes': {'market': 256 + 32 * FIELDS, 'refund': 256 + 32 * REFUND_FIELDS}, 'proof_shapes': dict({s['name']: s['shape'] for s in state}, **{n: '1x2' for n in REFUND_NAMES}),
    'refused_witnesses': {'market': market_refusals, 'refund': refund_refusals},
    'checkpoints_decrypted_here': len(state), 'payments_opened_here_by_the_one_paid': results_opened, 'hidden_values_searched_in_published_bytes': searched, 'hidden_values_found_in_the_clear': 0,
    'public_by_design': ['the market, its ring, its fee tier and the owner hashes of the two addresses its fees are paid to', 'that a market moved, its version, and the window of slots the move may land in',
                         'the phase before and after, and so the buy that graduates a market',
                         'at that moment the quote reserve, which is the graduation amount by rule, and with the profile the base reserve to within rounding',
                         'the state a market opens with: the whole supply, no quote, nothing owed', 'for a refund: the market, and a slot after the last slot of the order'],
    'not_in_a_statement': ['whether a move is a buy, a sale or a claim', 'who made an order and who is paid', 'what an order holds, its limit and its last slot', 'what was paid, and whether change was'],
    'readable_by_a_holder_of_the_pool_key': ['both reserves and both fee ledgers after every transition, and so the size of every fill and claim', 'the amount and the blinding of what a claim paid'],
    'readable_by_whoever_opened_a_market': ['the state it opened with, which is public; nothing after the first move, which chooses a key the opener cannot compute'],
    'readable_by_the_maker_of_an_order': ['the amount and the blinding of what its fill or its refund paid her, from the statement alone'],
    'notes_planned': {'deposits_of_creation': 6, 'order_notes': orders_made, 'outputs_of_transitions': outputs_made, 'outputs_of_refunds': len(REFUNDS), 'spent': len(spent)},
    'verifying_key_sha256': {'market': vks.pop().hex(), 'refund': refund_vks.pop().hex()}, 'proofs_verified_by': 'the circuit tool; this checker verifies none',
    'program_for_these_relations': 'NOT_IMPLEMENTED', 'service_that_reads_and_fills_orders': 'NOT_IMPLEMENTED', 'shielded_pool_proofs': 'NOT_MADE_IN_THIS_GATE',
    'signed_ledger': 'NOT_EXECUTED', 'independent_audit': 'NOT_PERFORMED', 'production_ceremony': 'NOT_PERFORMED'}, indent=2) + '\n')
print('GHOST V49A MARKET DOOR RECONCILIATION MATCHED -- LOCAL CHECKER ONLY')
V49A_CHECK_PY
(cd "$C" && sha256sum MARKET-DOOR.md check.py tools/xark reference/v47a-fix1-economics.txt circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} refund/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} host/{Cargo.toml,Cargo.lock,tests/market_door.rs} > evidence/sources.sha256)
for pin in '7b827651ccf83ff26f1679e49bbb3c34fff21c88553091971eb9626ecc20a006  circuit/src/lib.rs' '7d6b83eb5b197d3123e0d7b4255f4febf52ca590848024a9843415aac2e053e3  refund/src/lib.rs' '8a5f64938f6f10eaa0ff5513f79d216f6359aad2b118d43c601517ee7d7cefc1  host/tests/market_door.rs' '012e0bc703eb1db99e108d050ef1104237be17f9f2aedb739f1c8edf7c519024  check.py' 'c756f788b7a88cb026a3a4ce08a72e8e1f07fad1b512661ffe9948a1a302b161  MARKET-DOOR.md'; do
  grep -Fxq "$pin" "$C/evidence/sources.sha256" || { echo "A source written by this script is not the one it pins (${pin##* }); the script file is damaged." >&2; exit 1; }
done
for pin in 'cedfe9c383e4e325752b5d1aa51af3459ff387311e32fbc9e29aebd3746ca70d  circuit/Cargo.toml' '471861156a3e58e272844394ceffdaa0adcf6cd47e64ee4857653d98abe684f6  circuit/Cargo.lock' 'cedfe9c383e4e325752b5d1aa51af3459ff387311e32fbc9e29aebd3746ca70d  refund/Cargo.toml' '471861156a3e58e272844394ceffdaa0adcf6cd47e64ee4857653d98abe684f6  refund/Cargo.lock' '46e923ac24a4de04554bd330c58efdeb998f8fe741fd92ef46fde0c351d8bd87  host/Cargo.toml' '3cbd99dfbcc361decdc88130c5f00c550f9ac847aad4e42b277c1b81d4a07bb4  host/Cargo.lock'; do
  grep -Fxq "$pin" "$C/evidence/sources.sha256" || { echo "A file this gate takes from the V47A FIX1 candidate is not the one it pins (${pin##* }). No relation was built." >&2; exit 1; }
done
RUSTUP_DIR=$(realpath "${RUSTUP_HOME:-$HOME/.rustup}")
# Same build environment as the earlier gates, so their release build cache is reused. Host tests are offline; only
# the wasm builds of the two relations may fetch the crates their pinned lock names, as in V46D2 and V47A FIX1 (the
# lock is the same one).
local_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb CARGO_NET_OFFLINE=true NO_PROXY=127.0.0.1,localhost "$@"; }
online_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb NO_PROXY=127.0.0.1,localhost "$@"; }
local_run rustc --version | grep -E '^rustc 1\.98\.1([[:space:]]|$)'
# The circuit tool, run in the crate of the market relation and in the crate of the refund relation.
xark(){ (cd "$C/circuit" && local_run "$XARK" "$@" </dev/null); }
rxark(){ (cd "$C/refund" && local_run "$XARK" "$@" </dev/null); }
K="$C/circuit/target/xark/ghost-amm-note-binding"; KR="$C/refund/target/xark/ghost-amm-note-binding"; KA="$A/circuit/target/xark/ghost-amm-note-binding"
# Phase 1: compile the two relations. Each is a new one: neither may be the circuit V47A FIX1 sealed, nor the other.
printf 'GHOST V49A building the market relation, then the refund relation (two builds; the second starts from nothing, as the first does)\n'
(cd "$C/circuit" && online_run "$XARK" build </dev/null) 2>&1 | tee "$C/evidence/build-circuit.txt"
(cd "$C/refund" && online_run "$XARK" build </dev/null) 2>&1 | tee "$C/evidence/build-refund.txt"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null)
[[ -s "$K/circuit.xbc" && -s "$KR/circuit.xbc" ]]; (cd "$C" && sha256sum circuit/target/xark/ghost-amm-note-binding/circuit.xbc refund/target/xark/ghost-amm-note-binding/circuit.xbc > evidence/circuit.sha256)
if cmp -s "$K/circuit.xbc" "$KA/circuit.xbc" || cmp -s "$KR/circuit.xbc" "$KA/circuit.xbc"; then echo 'A build produced the circuit V47A FIX1 sealed, not one for a relation of this gate.' >&2; exit 1; fi
if cmp -s "$K/circuit.xbc" "$KR/circuit.xbc"; then echo 'The two builds produced one circuit: the refund relation is not a relation of its own.' >&2; exit 1; fi
xark inspect > "$C/evidence/inspect.txt" 2>&1 || { tail -n 20 "$C/evidence/inspect.txt" >&2; exit 1; }
rxark inspect > "$C/evidence/inspect-refund.txt" 2>&1 || { tail -n 20 "$C/evidence/inspect-refund.txt" >&2; exit 1; }
printf 'market relation  '; grep -E '^Constraints:' "$C/evidence/inspect.txt"; printf 'refund relation  '; grep -E '^Constraints:' "$C/evidence/inspect-refund.txt"
# The complete log of the Rust phase goes to evidence/; the terminal gets it without the 259 refusal lines.
tests(){ (cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" GHOST_V49A_OUT="$C" cargo test --release --locked --offline --test market_door "$@" --nocapture --test-threads=1 </dev/null) 2>&1; }
# Phase 2: three markets as orders, exact notes of a ring, SDK transactions and relation witnesses. Every transition
# is held against the stated rules of the profile and of an order first; every checkpoint is reopened from its public
# statement and the pool key; everything paid is reopened by the one it was paid to; the transitions and refunds
# exactly at a limit are accepted; 223 and 36 witnesses are refused, each at the line of its relation it must fail.
tests relations_and_fixtures -- --exact | tee "$C/evidence/relations.txt" | sed -e '/^GHOST V49A MARKET RELATION REFUSED /d' -e '/^GHOST V49A REFUND RELATION REFUSED /d'
grep -Fxq 'GHOST V49A RELATIONS AND FIXTURES EXPORTED markets=3 transitions=16 refunds=2 limits=14 refund_limits=2 refused=223 refunds_refused=36 stated_rules=HELD checkpoints_reopened=16 payments_reopened=15 leaves=66' "$C/evidence/relations.txt"
[[ $(grep -c '^GHOST V49A MARKET RELATION REFUSED ' "$C/evidence/relations.txt") == 223 && $(wc -l < "$C/fixtures/negatives.txt") == 223 && $(grep -c '^GHOST V49A REFUND RELATION REFUSED ' "$C/evidence/relations.txt") == 36 && $(wc -l < "$C/fixtures/refund-negatives.txt") == 36 ]]
[[ $(wc -l < "$C/fixtures/operations.txt") == 16 && $(wc -l < "$C/fixtures/refunds.txt") == 2 && $(wc -l < "$C/fixtures/limits.txt") == 14 && $(wc -l < "$C/fixtures/refund-limits.txt") == 2 ]]
printf 'GHOST V49A the two relations refused 259 witnesses natively (evidence/relations.txt names the line for each)\n'
# Phase 3: two deliberately unsafe deterministic test keys, then one application proof per transition and per refund.
xark setup --deterministic-rng 4711 --domain radix2 > "$C/evidence/setup.txt" 2>&1 || { tail -n 20 "$C/evidence/setup.txt" >&2; exit 1; }
rxark setup --deterministic-rng 4712 --domain radix2 > "$C/evidence/setup-refund.txt" 2>&1 || { tail -n 20 "$C/evidence/setup-refund.txt" >&2; exit 1; }
grep -F 'seeded setup' "$C/evidence/setup.txt"; grep -F 'seeded setup' "$C/evidence/setup-refund.txt"
[[ -s "$K/pk.bin" && -s "$K/vk.bin" && -s "$KR/pk.bin" && -s "$KR/vk.bin" ]]; (cd "$C" && sha256sum circuit/target/xark/ghost-amm-note-binding/vk.bin refund/target/xark/ghost-amm-note-binding/vk.bin > evidence/verifying-key.sha256)
if cmp -s "$K/vk.bin" "$KA/vk.bin" || cmp -s "$KR/vk.bin" "$KA/vk.bin" || cmp -s "$K/vk.bin" "$KR/vk.bin"; then echo 'A setup produced a verifying key that is not the own key of its relation.' >&2; exit 1; fi
# One witness at a time. proven: the tool in its crate, the name. exported: the tool, the name, the public fields,
# the name of the verifier crate, and the first export of that relation, whose verifying key every other must carry.
proven(){
  "$1" prove --inputs "$C/fixtures/$2.json" --out "$C/proofs/$2" > "$C/evidence/prove-$2.txt" 2>&1 || { echo "the circuit tool did not prove $2; see evidence/prove-$2.txt" >&2; tail -n 12 "$C/evidence/prove-$2.txt" >&2; exit 1; }
  "$1" verify --proof "$C/proofs/$2/proof.bin" --public-inputs "$C/proofs/$2/public_inputs.bin" > "$C/evidence/verify-$2.txt" 2>&1 || { echo "the circuit tool did not verify the proof of $2; see evidence/verify-$2.txt" >&2; exit 1; }
  grep -Fq 'Proof verified' "$C/evidence/verify-$2.txt"
}
exported(){
  "$1" export --proof "$C/proofs/$2/proof.bin" --public-inputs "$C/proofs/$2/public_inputs.bin" --out "$C/export/$2" --crate-name "$4" > "$C/evidence/export-$2.txt" 2>&1
  cmp "$C/export/$2/public_inputs.solana.bin" "$C/fixtures/$2.public.le"
  [[ $(wc -c < "$C/export/$2/instruction_data.bin") == $((256 + 32 * $3)) ]]; cp "$C/export/$2/instruction_data.bin" "$C/fixtures/$2.instruction.bin"
  grep -Fq "pub const NUM_PUBLIC_INPUTS: usize = $3;" "$C/export/$2/src/lib.rs"; grep -Fq 'pub const SETUP: &str = "seeded";' "$C/export/$2/src/lib.rs"
  cmp "$C/export/$2/verifying_key.solana.bin" "$C/export/$5/verifying_key.solana.bin"
  printf 'GHOST V49A APPLICATION PROOF VERIFIED %s bytes=%s\n' "$2" "$((256 + 32 * $3))"
}
mapfile -t OPS < <(cut -d' ' -f1 "$C/fixtures/operations.txt")
for op in "${OPS[@]}"; do [[ "$op" =~ ^t[234]00_[a-z_]+$ ]]; proven xark "$op"; exported xark "$op" 33 ghost-market-verifier "${OPS[0]}"; done
mapfile -t BACK < <(cut -d' ' -f1 "$C/fixtures/refunds.txt")
for op in "${BACK[@]}"; do [[ "$op" =~ ^t[234]00_refund_[a-z_]+$ ]]; proven rxark "$op"; exported rxark "$op" 6 ghost-refund-verifier "${BACK[0]}"; done
# The transitions and refunds exactly at a limit are proven and verified too. They belong to no market: nothing is
# exported.
mapfile -t EDGES < "$C/fixtures/limits.txt"
for edge in "${EDGES[@]}"; do [[ "$edge" =~ ^[a-z_]+$ ]]; proven xark "limit_$edge"; printf 'GHOST V49A PROOF AT A LIMIT VERIFIED %s\n' "$edge"; done
mapfile -t EDGES < "$C/fixtures/refund-limits.txt"
for edge in "${EDGES[@]}"; do [[ "$edge" =~ ^refund_[a-z_]+$ ]]; proven rxark "limit_$edge"; printf 'GHOST V49A PROOF AT A LIMIT VERIFIED %s\n' "$edge"; done
(cd "$C" && sha256sum -c evidence/circuit.sha256 >/dev/null && sha256sum -c evidence/verifying-key.sha256 >/dev/null)
# Phase 4: the circuit tool itself must refuse every witness a relation refused natively, and write nothing for it.
# What it says for each is kept; the checker holds the line it names against the line the native run named.
n=0
unproven(){
  if "$1" prove --inputs "$C/fixtures/$2.json" --out "$C/refused/$2" > "$C/evidence/negative/$2.txt" 2>&1; then echo "the circuit tool proved the refused witness $2" >&2; exit 1; fi
  grep -Fq 'witness does not satisfy the circuit' "$C/evidence/negative/$2.txt" || { echo "$2 was not refused as an unsatisfied witness; see evidence/negative/$2.txt" >&2; tail -n 5 "$C/evidence/negative/$2.txt" >&2; exit 1; }
  [[ -z $(find "$C/refused/$2" -type f 2>/dev/null) ]]
  n=$((n+1)); if (( n % 50 == 0 || n == 259 )); then printf 'GHOST V49A the circuit tool has refused %s of 259 witnesses\n' "$n"; fi
}
while read -r bad line; do [[ "$bad" =~ ^[a-z0-9_]+$ && ! "$bad" =~ ^refund_ && "$line" =~ ^[0-9]+$ ]]; unproven xark "$bad"; done < "$C/fixtures/negatives.txt"
while read -r bad line; do [[ "$bad" =~ ^refund_[a-z0-9_]+$ && "$line" =~ ^[0-9]+$ ]]; unproven rxark "$bad"; done < "$C/fixtures/refund-negatives.txt"
[[ $n == 259 ]]
# Phase 5: separate reconciliation with its own arithmetic and its own Poseidon, then reseal the baselines.
py -u "$C/check.py" "$C" | tee "$C/evidence/postcheck.txt"
grep -Fxq 'GHOST V49A MARKET DOOR RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' "$C/evidence/postcheck.txt"
verify
cmp "$C/tools/xark" "$A/tools/xark"; cmp "$C/reference/v47a-fix1-economics.txt" "$A/fixtures/economics.txt"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null && sha256sum -c evidence/circuit.sha256 >/dev/null && sha256sum -c evidence/verifying-key.sha256 >/dev/null)
(cd "$C" && { sha256sum DO_NOT_DEPLOY.txt MARKET-DOOR.md check.py tools/xark reference/v47a-fix1-economics.txt host/{Cargo.toml,Cargo.lock,tests/market_door.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} refund/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} circuit/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin} refund/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin}; find fixtures proofs export evidence -type f ! -name v49a-results.sha256 -print0 | sort -z | xargs -0 sha256sum; } > evidence/v49a-results.sha256 && sha256sum -c evidence/v49a-results.sha256 >/dev/null)
# The build caches of the two relations are large and can be made again. After a pass they are removed unless asked for.
if [[ "${GHOST_V49A_KEEP_BUILD:-0}" != 1 && -n "$C" && -d "$C/circuit/target/xark-wasm" && -d "$C/refund/target/xark-wasm" ]]; then
  BUILD_SIZE=$(du -shc "$C/circuit/target/xark-wasm" "$C/refund/target/xark-wasm" 2>/dev/null | tail -n 1 | cut -f1)
  rm -rf -- "$C/circuit/target/xark-wasm" "$C/refund/target/xark-wasm"
  printf 'GHOST V49A removed the build caches of the two relations (%s); both circuits, all four keys and every proof stay in the candidate. GHOST_V49A_KEEP_BUILD=1 keeps them.\n' "$BUILD_SIZE"
fi
printf '\nGHOST V49A MARKET DOOR RELATIONS PASSED -- SEEDED TEST KEYS, NOTHING SETTLED.\nAn order is filled at the price of the pool, within its limit, by its last slot, to the address it names; or it is paid back. 16 transitions, 2 refunds, 259 refusals.\nCandidate: %s\nEvidence: %s/evidence/v49a-results.sha256\nRead %s/MARKET-DOOR.md: section 2 says how a trade works, section 6 who reads what and what the service can and cannot do, section 11 what this run does not show, section 12 what is yours to decide.\nThe program that opens the market door for these two proofs, the service, the ledger run, the independent audit and the ceremony remain OPEN. Never deploy.\n' "$C" "$C" "$C"
