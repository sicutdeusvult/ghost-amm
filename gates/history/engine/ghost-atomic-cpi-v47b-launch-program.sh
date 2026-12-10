#!/usr/bin/env bash
# V47B: revision 4 of the GHOST program, the launch program, under Mollusk with the pinned shielded pool ELF.
# It holds markets under the launch-profile relation V47A FIX1 sealed (1,000,000,000 tokens, a curve from a valuation
# of 30 SOL to one of 420 SOL, a fee of 2%, 3% or 4%, 30% of every fee to the creator and 70% to the platform, all
# liquidity locked). One market per mint: whoever holds the mint authority creates it and gives the authority up in
# the same instruction; the creator alone opens it; every operation is an application proof and a shielded pool
# proof staged together. This gate builds the program, compiles the sealed relation again and requires the circuit
# and the verifying key V47A FIX1 sealed, proves three markets of sixteen transitions interleaved on one shielded
# tree (the numbers V47A FIX1 proved), settles every one of them under Mollusk with a shielded pool proof made during
# the run, reopens each market from its account and the pool key after every operation, checks 215 refusals by their
# error codes, and reconciles all of it with a separate checker. LAUNCH-PROGRAM.md says what the program does, what
# is public, what the run does not show and what a launch needs from outside this program.
# Needs cargo-build-sbf, the sealed xark binary and the local shielded pool prover on 127.0.0.1:3001. Mollusk does
# not check signatures or roll back. Synthetic keys and a seeded verifying key. No validator, real keys/funds,
# public RPC or deployment.
set -euo pipefail
umask 077
unset PYTHONOPTIMIZE PYTHONPATH PYTHONHOME
export LC_ALL=C
[[ $# == 2 ]] || { echo 'Usage: script <workspace> <passed V47A FIX1>' >&2; exit 2; }
W=$(realpath -e "$1"); A=$(realpath -e "$2")
[[ "$W" == "$(realpath "$HOME")"/ghost-amm-atomic-cpi.* && "$(dirname "$A")" == "$W" && "$(basename "$A")" == launch-profile-v47a-fix1.* ]] || { echo 'Arguments must be the atomic-CPI workspace and the passed V47A FIX1 candidate inside it (launch-profile-v47a-fix1.XXXXXX, not the superseded launch-profile-v47a.XXXXXX).' >&2; exit 2; }
for t in python3 cargo cargo-build-sbf rustup sha256sum realpath cmp; do command -v "$t" >/dev/null || { echo "Missing required tool: $t" >&2; exit 1; }; done
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]]
[[ -s "$A/evidence/prior-paths.txt" ]] || { echo 'The V47A FIX1 candidate has no evidence/prior-paths.txt.' >&2; exit 1; }
{ read -r P && read -r B && read -r S && read -r T && read -r U && read -r R && read -r G && read -r D && read -r E && read -r F && read -r H && read -r L && read -r M; } < "$A/evidence/prior-paths.txt" || { echo 'evidence/prior-paths.txt of the V47A FIX1 candidate does not list thirteen earlier candidates. No candidate created.' >&2; exit 1; }
P=$(realpath -e "$P"); B=$(realpath -e "$B"); S=$(realpath -e "$S"); T=$(realpath -e "$T"); U=$(realpath -e "$U"); R=$(realpath -e "$R"); G=$(realpath -e "$G"); D=$(realpath -e "$D"); E=$(realpath -e "$E"); F=$(realpath -e "$F"); H=$(realpath -e "$H"); L=$(realpath -e "$L"); M=$(realpath -e "$M")
[[ "$(dirname "$P")" == "$W" && "$(basename "$P")" == master-regression-v45-fix1.* && "$(dirname "$B")" == "$W" && "$(basename "$B")" == native-reserve-v46b1.* && "$(dirname "$S")" == "$W" && "$(basename "$S")" == native-reserve-v46b2.* && "$(dirname "$T")" == "$W" && "$(basename "$T")" == signed-settlement-v46b3-fix1.* && "$(dirname "$U")" == "$W" && "$(basename "$U")" == default-ring-proofs-v46c1.* && "$(dirname "$R")" == "$W" && "$(basename "$R")" == default-ring-program-v46c2.* && "$(dirname "$G")" == "$W" && "$(basename "$G")" == signed-lifecycle-v46c3.* && "$(dirname "$D")" == "$W" && "$(basename "$D")" == reserve-checkpoint-v46d1.* && "$(dirname "$E")" == "$W" && "$(basename "$E")" == private-checkpoint-v46d2.* && "$(dirname "$F")" == "$W" && "$(basename "$F")" == private-checkpoint-program-v46d3.* && "$(dirname "$H")" == "$W" && "$(basename "$H")" == signed-recovery-v46d4.* && "$(dirname "$L")" == "$W" && "$(basename "$L")" == live-proofs-v46d5.* && "$(dirname "$M")" == "$W" && "$(basename "$M")" == private-funding-v46e1.* ]] || { echo 'evidence/prior-paths.txt of the V47A FIX1 candidate does not name the thirteen earlier candidates of this workspace. No candidate created.' >&2; exit 1; }
py(){ python3 -I -B "$@"; }
verify(){
  py - "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" "$H" "$L" "$M" "$A" <<'V47B_BASELINE'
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
# takes from it the relation source and its notes, the circuit and the verifying key it sealed, the circuit tool, the
# build manifests of the host test and of the relation, the verifier crate it exported, and the numbers of its
# sixteen transitions. Its candidate holds exactly the files that gate writes: no more, no fewer.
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
# source for 36 fields. The program of this gate is built with it.
for n in OPS47:
    assert a1[f'export/{n}/Cargo.toml']=='4e12c40fc1e6bffe79c06c971cdfab5817042ebf3c1d41d13b1a6d8fdf4fdbf2' and a1[f'export/{n}/src/lib.rs']=='98f60a3d5ca83f4863f1d71cc379a24d084fd72f80539c1dcb357398d1419ffc',f'{n}: exported verifier crate source'
    assert a1[f'export/{n}/verifying_key.solana.bin']==qa['verifying_key_sha256'] and a1[f'export/{n}/instruction_data.bin']==a1[f'fixtures/{n}.instruction.bin'],f'{n}: exported key and proof'
assert 'GHOST V47A FIX1 LAUNCH PROFILE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (v47a/'evidence/postcheck.txt').read_text(),'V47A FIX1 checker verdict'
assert 'GHOST V47A FIX1 RELATION AND FIXTURES EXPORTED markets=3 operations=16 limits=8 refused=151 stated_rules=HELD checkpoints_reopened=16' in (v47a/'evidence/relation.txt').read_text(),'V47A FIX1 relation log'
print('GHOST V47B SEALED V47A FIX1, V46E1, V46D5, V46D4, V46D3, V46D2, V46D1, V46C3, V46C2, V46C1, V46B3 FIX1, B2, B1 AND V45 BASELINE MATCHED')
V47B_BASELINE
}
verify
# The circuit tool is the xark 0.3.1 binary V46C1 used and every gate since has sealed. Nothing is installed.
XARK="$A/tools/xark"
[[ -f "$XARK" && -x "$XARK" ]] || { echo "The sealed xark binary is missing or not executable: $XARK. No candidate created." >&2; exit 1; }
"$XARK" --version | grep -E '^xark 0\.3\.1([[:space:]]|$)' >/dev/null || { echo "This gate needs xark 0.3.1; $XARK reports: $("$XARK" --version 2>&1 | head -n 1). No candidate created." >&2; exit 1; }
# The local shielded pool prover must already be running on loopback. This gate neither starts nor downloads one.
py - <<'V47B_PROVER' || { echo 'The local shielded pool prover is not answering on http://127.0.0.1:3001/health. Start it, then run this command again. No candidate created.' >&2; exit 1; }
import urllib.request
with urllib.request.build_opener(urllib.request.ProxyHandler({})).open('http://127.0.0.1:3001/health',timeout=5) as r: assert r.status==200
V47B_PROVER
C=$(mktemp -d "$W/launch-program-v47b.XXXXXX")
trap 'rc=$?; echo "V47B stopped at line $LINENO (exit $rc); candidate preserved: $C" >&2' ERR
printf '\nGHOST V47B candidate: %s\n' "$C"
mkdir -p "$C"/{host/tests,circuit/src,program/src,verifier/src,evidence,proofs,export,sbf,tools}
cp "$A/host/"{Cargo.toml,Cargo.lock} "$C/host/"
# The relation is the one V47A FIX1 sealed: its source, with its notes, is copied and not written here.
cp "$A/circuit/"{Cargo.toml,Cargo.lock,rust-toolchain.toml} "$C/circuit/"; cp "$A/circuit/src/lib.rs" "$C/circuit/src/"; cp "$A/LAUNCH.md" "$C/"
# The program is built with B2's pinned manifests, as every revision was, and the verifier crate the circuit tool
# exported for the V47A FIX1 key.
cp "$R/program/"{Cargo.toml,Cargo.lock} "$C/program/"
cp "$A/export/t300_open/"{Cargo.toml,verifying_key.solana.bin} "$C/verifier/"; cp "$A/export/t300_open/src/lib.rs" "$C/verifier/src/"
cp "$P/"{spp.so,token.so} "$C/"
cp -L "$XARK" "$C/tools/xark"; chmod 700 "$C/tools/xark"; XARK="$C/tools/xark"; "$XARK" --version > "$C/evidence/xark-version.txt"
printf '%s\n' "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" "$H" "$L" "$M" "$A" > "$C/evidence/prior-paths.txt"
cat > "$C/DO_NOT_DEPLOY.txt" <<'NOTICE'
TEST ONLY. Revision 4 of the GHOST program, the launch program for the launch-profile relation of V47A FIX1, built with a seeded Groth16 verifying key that anyone can forge, a synthetic platform address and a program id nobody holds a key for. It ran in-process under Mollusk with the pinned shielded pool ELF: three synthetic tokens, three markets, sixteen operations, with synthetic notes of publicly known test keys. The pool keys used to reopen the markets are in fixtures/pool-keys.txt and are derived from fixed labels: they hide nothing. The shielded pool proofs were made by the local prover during the run. Mollusk takes signer flags at face value, charges no transaction fee and returns the prior accounts when an instruction fails: this gate shows what the two programs accept and refuse, that the program stores each checkpoint as proven and publishes no hidden value, and that a market account with a pool key reopens the market. It does not show signatures or rollback for this revision, the shielded pool's registration of a new token, token metadata as wallets read it, recovery from a ledger, orders or a proving service, nor privacy against anyone who holds a pool key or can see prices. In this run a buyer deposits exactly what it pays, in public. No validator, real funds, public RPC or deployment. Never reuse these keys or this ELF. Do not upload fixtures, snapshots, proofs, key files or ELF files.
NOTICE
cat > "$C/LAUNCH-PROGRAM.md" <<'V47B_NOTES'
# V47B: the launch program

TEST ONLY. Synthetic keys and tokens, a seeded verifying key, an in-process harness. No ledger, no signatures.
Read sections 4, 6 and 7 before quoting this.

This file describes a run that ended with the PASSED line and `evidence/v47b-results.sha256`. The gate writes it
before anything is built: in a candidate of a stopped run it describes what was intended, not what happened.

## 1. What ran

- **A program for the launch relation.** V47A FIX1 proved your launch profile as a relation: 1,000,000,000
  tokens, a curve from a valuation of 30 SOL to one of 420 SOL, a fee of 2%, 3% or 4%, 30% of every fee to the
  creator and 70% to the platform, graduation by the buy that completes the curve, liquidity that nothing takes
  out. This gate is the program that holds markets under that relation (`program/src/lib.rs`, revision 4 of the
  GHOST program). The relation is unchanged, byte for byte, and so is its verifying key.
- **Three markets on one shielded tree, at the same time.** One per fee tier, created one after the other while
  the earlier ones trade. Their 16 operations are interleaved, as they would be on a ledger. The numbers are the
  ones V47A FIX1 proved, number for number; only the slots differ (section 5 says why).
- **Every operation settled.** Each one is an application proof (the circuit tool, seeded key) and a shielded pool
  proof (your prover, made during the run for the tree as it then was), staged together and executed by the
  program, which hands the transaction to the shielded pool and signs for the market address.
- **After every operation the market account alone reopens the pool.** With the pool key of that version, the
  account gives back both reserves, both fee ledgers and the two reserve notes; those notes are the ones the
  market's next proof spends. Four wrong keys open nothing.
- **215 refusals**, each checked by its error code: every field of a statement, every part of the shielded pool
  transaction, every account, the stage, the window, replays, one market's statement given to another, and a
  stranger opening somebody's market with proofs that are otherwise valid.
- **A separate checker** (`check.py`) computes the markets a third time, rebuilds the tree, builds byte for byte
  the account the program must hold after each step, decrypts each account, and follows every lamport.

The harness is Mollusk: the real program build and the pinned shielded pool program, run in process. It takes
signer flags at face value and has no blocks. Section 6 says what that leaves open.

## 2. The program

**One market per token, any number of markets.** A market is the account at the program address made from the
token's mint. That address owns the market's two reserve notes in the shielded pool, and the program signs for it
only at the end of the rule below.

**Instructions.**

| | Who signs | What it does |
|---|---|---|
| create market | the creator | registers the market of a mint; gives up the mint authority |
| stage begin, write, cancel | the actor | holds one payload (proof and transaction) until it is run |
| execute | the actor | runs the rule on a staged payload |

A payload is about 2,200 bytes, more than one transaction carries; so it is staged - begun, then written in four
pieces - and executed in an instruction of its own. The stage account's rent comes back when the payload runs or
is cancelled. How many transactions that is on a ledger is for V47C to show.

**Creating a market.** The mint must be the launch profile's: the classic token program, six decimals, exactly
1,000,000,000 tokens minted, nobody able to freeze. The signer must hold the mint authority, and the program
gives it up in the same instruction. Two things follow. Nobody can register a market for somebody else's token,
because nobody else can mint it. And nobody can ever mint again. The creator names the fee tier (2%, 3% or 4%),
the name (1 to 32 bytes), the symbol (1 to 10 capital letters or digits) and a metadata link (up to 200 bytes) -
the limits of your own launch form. The platform's address is not named by anybody: it is a constant of the
program build, the same for every market.

The program does not ask where the supply is. It does not need to: a market can only be opened with one note of
the whole supply owned by the market address, and the supply can no longer grow.

**The rule, for every operation.** Open, buy, sell, claim of the platform, claim of the creator:

1. The actor signs, and is the one the statement names.
2. The statement is about this market: its address, mint, fee, creator and platform are the stored ones.
3. The operation is one of the five, and the current slot is inside the statement's window (32 slots at most).
4. A market that was never opened accepts an opening and nothing else, and only from its creator. An open market
   accepts no second opening, and the statement must name the stored state: its hash, the two reserve notes it
   left, the version, the phase, and the commitment of the pool key that opens it.
5. The application proof verifies. It proves the price, the fee, the split, graduation, the notes that move, and
   the encrypted checkpoint (LAUNCH.md, section 3).
6. The shielded pool transaction is exactly the one the proof names: the two reserve notes in, the two new ones
   out, one note of the actor's as the operation has it. No public transfer, no message, nothing else.
7. The program calls the shielded pool and signs for the market address.
8. Only then it stores the new state: version, phase, state hash, the two new reserve notes, the next key
   commitment and the ciphertext, exactly as proven.

It never sees a reserve, an amount, a fee or a key, and it logs none.

**There is no administrator.** No pause, no fee switch, no way to move a reserve except a proven trade, no
instruction that closes a market. Finding R01 (exits must not depend on administration) is met by there being
no administration. If you want a pause for buys, it needs somebody who holds it; say so and it becomes a
decision of its own.

That sentence is about this code. On a ledger a deployed program has an upgrade authority unless it is given
up, and whoever holds it can replace the code - and with it sign for every market address. The same is true of
the shielded pool program, which is Helius's and not yours. Section 8, point 5.

**Error codes** are in the table at the end of this file.

## 3. Your four answers, as built

1. **The creator's 30% after graduation: yes, as built.** Unchanged from V47A FIX1: proven in every trade, on
   the curve and after it, claimed by the creator. In this run the creator claims twice and the platform once.
2. **The creator alone opens a market.** The program refuses an opening that does not name the market's creator,
   and the one named must sign. The run includes a stranger's opening with a valid application proof and a valid
   shielded pool proof; it is refused for who it is from, and for nothing else.
   What follows from "alone": whoever makes the opening proof chooses the market's first pool key. With your
   proposal the platform would have checked that key before co-signing. Now nothing on the ledger makes the
   creator hand it over. A creator who keeps it has a market only he can trade on - and no platform fee can be
   claimed from it, because claiming needs the key too. So the hand-over belongs in your launch page: the page
   makes the opening proof in the creator's browser and sends the key to the service before it asks for the
   signature. A creator who goes around your page gets a market your site does not show. And a creator who
   opens through your page still knows the first key, so he can read every size in his own market, for good.
3. **"Everyone."** I read this as: anybody trades without holding a key, and a service of the platform makes the
   proofs for them. That keeps sizes hidden from the public. The other reading - the key itself is given to
   everybody - makes every size public to whoever looks; say so if you meant that. Under my reading, this
   program is the settlement layer the service will use, and the path where a trader proves for himself (what
   this run does) remains for whoever holds a key: the creator, the platform, and anybody they give it to. The
   order flow that lets everybody else trade is the next relation (V47D); section 9.
4. **$PRV stays listed as it is.** Nothing here touches it.

## 4. What is public, what is hidden

Still the words of your `docs/PRIVACY_MODEL.md`: confidential, not anonymous. LAUNCH.md section 4 holds; what
this gate adds is where things are stored.

**In the market account, readable by anybody:** mint, creator, platform, fee tier, name, symbol, link; the
version (how many operations there were); the phase (curve or pool); the slots of creation, opening, graduation
and of the last operation; a hash of the state; the commitments of the two reserve notes; a commitment of the
pool key; the ciphertext.

**In every transaction, readable by anybody:** which market, who acts, which operation.

**Not readable without the pool key:** reserves, price, fees owed, the size of any trade or claim. The checker
searches the 16 market accounts, the 16 staged payloads, 25 copies of the tree account and every log line of the
programs for 236 values that must stay hidden, and finds none in the clear. That is a search of bytes, not a
proof that nothing can be inferred.

**One thing is public in this run that need not be:** a buyer here deposits exactly what he is about to pay,
in the open, so the size of each buy can be read from his deposit. That is this test's shortcut. V46E1 showed
how wallets fund themselves so that deposits say nothing; V47C will do it for launches.

**A new point, and it is about buyers, not about the program.** On a public launchpad everybody sees how much the
creator bought at the start. Here they see that the creator bought, and not how much. A creator can take a
large share of the supply at the lowest price and nobody can tell. Whatever your service publishes as price
tells the size back, if it publishes after the creator's buy and before the next one. Decide what a token page
says about this before launch; it is the first thing a careful buyer will ask.

## 5. What the run shows

- **The numbers.** The checker computes the three markets from the profile and requires every one of the 32
  numbers of each of the 16 transitions to be the number V47A FIX1 proved, except the two slots of the window.
- **Why the slots differ.** V47A FIX1 gave each market windows from slot 140. The shielded pool refuses a write
  in a slot earlier than its last one, so three markets on one tree cannot each start at 140. Here the schedule
  is one line of time, and every proof is made again under the same key from the same relation. The gate
  compiles the relation again and requires the circuit and the verifying key V47A FIX1 sealed, byte for byte.
- **Creation.** Three markets created by their creator. 46 creations refused: other fees, bad names, symbols
  and links, a mint with a unit too few or too many, other decimals, a freeze authority, another token program,
  an authority already given up, and somebody who cannot mint. One market's address held lamports beforehand
  (somebody can always send some); it is created all the same and the creator pays the difference.
- **Opening.** Only the creator, only once, only from the two notes of creation.
- **Graduation.** The buy that completes the curve of the 3% market flips the phase; the program records the slot.
  Trades after it are priced as a pool. A statement that hides the graduation, or prices a pool trade on the
  curve, is refused.
- **Three markets do not touch each other.** After every operation the test requires that no account changed but
  that market, the actor, the tree, the stage and the nullifier records. A statement of one market given to
  another is refused, also between two markets with the same shape at the same version.
- **Custody.** Every lamport and token deposited is still in the shielded pool at the end; operations move notes,
  never custody. Nobody can spend a reserve note by going to the shielded pool directly: tried, refused.
- **Cost.** An operation costs its actor the shielded pool's fee of 5,000 lamports. A market account's rent
  (about 0.0081 SOL) is paid once by the creator. `evidence/gate-status.json` has every number, and the compute
  units of each operation as your machine measured them with the real shielded pool program.
- **Which lines of the program the run depends on.** Surveyed once before delivery, not repeated by the gate:
  each of 172 changes to the program - a condition removed, a write dropped, a field mixed up - was built and
  run. 165 make the test or the checker fail. The other 7 are checks that repeat an earlier one or guard
  against the token program or the shielded pool misbehaving; the list is in section 10.

## 6. What this gate does not show

- **Signatures and blocks.** Mollusk does not verify a signature, charges no transaction fee and does not roll
  anything back. V46D4, D5 and E1 showed those on a local ledger for revision 3. For this program that is V47C.
- **The shielded pool accepting a new token.** See section 7, point 1. Here the vault of each token is put in
  place by the test.
- **Names in wallets.** The program records name, symbol and link in the market account. Wallets and explorers
  read them from a Metaplex metadata account instead. Section 7, point 2.
- **Private funding** for launches (section 4), **recovery from a ledger** for this account layout (the V46D4
  tool reads the liquidity pool's), **any market data**, **any front end**.
- **Orders, and the service that proves for everybody** (section 9).
- **A real key.** The verifying key is seeded; anybody can forge proofs under it. No independent review has
  looked at this program or at the relation.

## 7. Three things outside this program that a launch needs

1. **The shielded pool must accept the new token.** A token can be deposited only after its vault exists there,
   and the instruction that makes it (`create_spl_interface` in the pinned source) is open to anybody only if
   the pool's configuration says so (`spl_interface_creation_is_permissionless`); otherwise only the pool's
   own authority can. That configuration belongs to Helius and can be changed by them. Their public pages say
   Rings support any SPL token; I could not read the setting on mainnet from here. **Check this first.** If it
   is closed, nobody launches without them, and no part of this design changes that.
2. **Metadata the way wallets read it** must be made while the mint authority still exists, so before the
   market: create the mint, write the metadata, mint the supply, create the market (which ends the authority),
   deposit. Every step is the creator's own, so the order is safe across several transactions; whether it fits
   one is for V47C to show. Whether the program should refuse a mint without such metadata is open (section 8).
3. **The first pool key** must reach the service (section 3, point 2).

## 8. Decisions for the project owner

1. **"Everyone"** - confirm the reading in section 3, point 3.
2. **If a service: who runs it, who else holds the keys for the day it stops, and how coarse the published price
   is.** Unanswered from LAUNCH.md. The second is finding R01 again: with one key holder, nobody sells while
   it is down.
3. **What a token page says about the creator's own buys** (section 4).
4. **The platform address.** Fixed in the build: one address for every market, for good. It should be an
   address whose signers can change without the address changing (a multisig), because no market's platform
   can be changed afterwards. Name it before the real build.
5. **Who can replace the program.** Nobody (the upgrade authority given up, and then no fix either), or a named
   group. It is the one authority this design still has, and it decides what "no administrator" is worth on a
   ledger (section 2).
6. **Should creation require metadata** in the form wallets read (section 7, point 2)?
7. **A pause for buys** - none is built (section 2).
8. Still open from before: "taxes" (the fee tier and split are all that is built), other pair tokens (SOL
   only), which relations go to audit, and CHECKPOINT.md section 8, FUNDING.md section 7.

## 9. From here

1. **V47C** - a launch on a local ledger: signatures, fees, rollback, the shielded pool's own registration of a
   new token, metadata, private funding, recovery of a market from ledger history.
2. **V47D** - the order flow for "everyone": a wallet places an order as a shielded note for the market address;
   the service fills it in a transition; a path to take the order back if the service does not; the published
   price. A revision of the relation at its edges, a program for it, and the service.
3. **The launchpad itself**: creation through this program, the token page from the service, buying and selling
   through shielded notes, every rail and listing but $PRV removed, the documentation.

The independent audit (V14F) and the ceremony come after the relations are frozen. Neither I nor a local test can
stand in for them.

Do not deploy any of this. No real funds, no real keys.

## 10. Reference

**Error codes of the program.**

| Code | Refused because |
|---|---|
| 7200 | not an instruction of this program, or a payload that is not one |
| 7201 | the actor is not a signing wallet, or the market account cannot be written |
| 7202 | not a market of this program, or the statement is about another market |
| 7203 | the one the statement names did not sign |
| 7204 | the market was never opened, and this is not an opening |
| 7205 | the statement does not name the stored state (hash, reserve notes, version or phase) |
| 7206 | unknown operation or phase, or the slot is outside the window, or the window is too wide |
| 7207 | an opening that is not the creator's |
| 7208 | the application proof does not verify |
| 7209 | the payer cannot pay the rent |
| 7211 | the shielded pool transaction is not the one the proof names, or carries something more |
| 7212 | the accounts for the shielded pool are not the fixed ones |
| 7213 | the market account changed during the call to the shielded pool |
| 7214 | the statement does not name the stored key commitment |
| 7220 | an opening of a market that is open |
| 7221 | the stage is not this actor's stage for this market and payload, or the market is none |
| 7222 | the stage account is not what its address says, or there is one already |
| 7223 | a staging request out of bounds: expiry, length, chunk size |
| 7224 | a stage written out of order, incomplete, or expired |
| 7225 | the staged bytes are not the payload the stage is named for, or not this revision's format |
| 7230 | a creation request out of bounds: fee, name, symbol, link, length |
| 7231 | creation: the creator did not sign, or the token program or mint account is not usable |
| 7232 | creation: the mint is not the launch profile's |
| 7233 | creation: the signer does not hold the mint authority |
| 7234 | creation: not the address of this mint's market, or the market exists |
| 7236 | creation: the mint authority is still there after it was given up |

Codes 7008, 7009 and 7046 in the run are the shielded pool's own.

**The seven changes to the program that the run does not notice,** and why each line is still there:

- the mint is read again after the token program gave up the authority (7236): guards against a token program
  that does not do what it says;
- the market account is compared before and after the call to the shielded pool (7213): the shielded pool cannot
  write to it, and this says so in code;
- the market address is derived again from the stored mint before the program signs for it: if it were wrong the
  shielded pool would refuse the signature anyway;
- the payload format, the actor and the market account are each checked a second time inside the rule: the
  rule is reached only through the stage, which checked them first;
- a verifier for another number of public fields is refused: this build links the one for 36.
V47B_NOTES
cat > "$C/program/src/lib.rs" <<'V47B_PROGRAM_RUST'
//! GHOST V47B: revision 4, the launch program of the private pool. LOCAL TEST BUILD ONLY -- never deploy.
//!
//! It serves the launch-profile relation V47A FIX1 sealed (LAUNCH.md): a fixed supply of 1,000,000,000 tokens, a
//! curve from a valuation of 30 SOL to one of 420 SOL, a fee of 2%, 3% or 4%, 30% of every fee owed to the creator
//! and 70% to the platform, graduation by the buy that completes the curve, and liquidity that no operation takes
//! out. Reserves, fee ledgers and trade sizes are private state: every operation proves, inside the application
//! proof, an encryption of its successor state and of its two new reserve notes under the pool key. The program
//! checks the statement against what it stored, and after the shielded pool returns it stores the next state
//! hash, the reserve anchors, the next key commitment, the nonce and the ciphertext exactly as they were proven.
//! It never sees a reserve, an amount, a salt or a blinding, and it logs none.
//!
//! One market per mint, any number of markets. A market is the account at the program address
//! [b"ghost-v47-launch-pool", mint]. That address owns the market's reserve notes in the shielded pool and signs
//! for them only inside `execute`, after every step of the rule below has passed.
//!
//! Who decides what:
//!   - Whoever holds the mint authority of a mint with the whole fixed supply creates its market, and gives the
//!     authority up in the same instruction: nobody can register a market for somebody else's mint, and nobody
//!     can ever mint again. The creator names the fee tier, the name (1 to 32 bytes of text), the symbol (1 to 10
//!     capital letters or digits) and the metadata link (up to 200 bytes of text): the limits of the launch form.
//!   - The platform's address is fixed in this build. It is the same for every market and cannot be chosen.
//!   - The creator alone opens the market (the project owner's decision): the opening must carry the creator's
//!     signature, and whoever makes the opening proof chooses the first pool key.
//!   - After that, the actor of an operation signs it: a trader for a trade, the creator or the platform for the
//!     claim of what the relation proves they are owed.
//! There is no administrator, pause, upgrade hook, fee switch or fallback path: nothing here can stop a sell or a
//! claim, and nothing can move a reserve except a proven trade.
//!
//! Instructions, by first data byte:
//!    1  create market  [market, creator (signer), mint, token program, system]
//!                      fee in basis points[2] name length[1] symbol length[1] link length[1] name symbol link
//!    2  stage begin    [market, actor (signer), stage, system]         digest[32] expiry slot[8] length[2]
//!    3  stage write    [market, actor (signer), stage]                 digest[32] offset[2] bytes[1..=640]
//!    4  stage cancel   [market, actor (signer), stage]                 digest[32]
//!    5  execute        [market, actor (signer), tree, shielded pool, system, tree,
//!                       one nullifier record per input, owner signers, stage]   digest[32]
//!
//! Staged payload: 4 | application proof (1408) | shielded pool transact data.
//! This revision has its own identity: program id [82;32], the application id the relation binds, and new seeds,
//! so no pool, stage, proof or reserve note of an earlier revision belongs to it. The embedded verifying key is a
//! seeded test key that anyone can forge; the platform address and every key are synthetic.
// The entrypoint macro tests two cargo features that this crate does not define.
#![allow(unexpected_cfgs)]
#[cfg(not(feature="local-insecure-test-only"))]
compile_error!("TEST ONLY: seeded verifying key and synthetic keys; never deploy");
use solana_program::{account_info::AccountInfo,clock::Clock,entrypoint::ProgramResult,instruction::{AccountMeta,Instruction},program::invoke_signed,program_error::ProgramError,pubkey::Pubkey,rent::Rent,sysvar::Sysvar};
use ghost_state_verifier::{NUM_PUBLIC_INPUTS,SETUP,verify_instruction_data_strict};
use spr_interface::{SHIELDED_POOL_PROGRAM_ID,SPL_TOKEN_PROGRAM_ID,N_PUBLIC_SLOTS,instruction::{tag,instruction_data::transact::{TransactIxDataRef,CircuitId}}};
solana_program::entrypoint!(process_instruction);

const ID:Pubkey=Pubkey::new_from_array([82;32]);
const SYS:Pubkey=Pubkey::new_from_array([0;32]);
const TOKEN:Pubkey=Pubkey::new_from_array(SPL_TOKEN_PROGRAM_ID);
/// The platform's address, to which 70% of every fee is owed. Fixed in the build: a creator cannot name another.
/// In this test build it is the address of a synthetic key anyone can derive.
const PLATFORM:[u8;32]=[171,63,162,253,171,119,249,135,6,199,102,151,180,43,201,157,123,95,150,124,173,205,89,193,150,51,234,80,47,209,220,243];
/// The launch profile's supply, in base units of six decimals. The relation opens a market with exactly this.
const SUPPLY:u64=1_000_000_000_000_000;
const DECIMALS:u8=6;
const TIERS:[u64;3]=[200,300,400];
const POOL_SEED:&[u8]=b"ghost-v47-launch-pool";
const ST_SEED:&[u8]=b"ghost-v47-launch-stage";
/// Market: magic | config, the 11 fields every statement of this market carries (market address, mint,
/// application id, fee, creator, platform) | version | phase | state hash | reserve anchors, 2 fields |
/// commitment of the pool key that opens this state | nonce | ciphertext, 7 fields | slot of the last operation |
/// slots of creation, opening and graduation | bump | lengths of name, symbol and link | name | symbol | link.
/// Key commitment, nonce and ciphertext are the private checkpoint: fields 28, 26 and 29..35 of the statement.
const PM:&[u8;8]=b"GLMARKT4";
const PLEN:usize=1040;
const P_CONFIG:usize=8;
const P_VERSION:usize=360;
const P_PHASE:usize=368;
const P_STATE:usize=376;
const P_ANCHORS:usize=408;
const P_KEY:usize=472;
const P_NONCE:usize=504;
const P_CIPHER:usize=536;
const P_SLOT:usize=760;
const P_CREATED:usize=768;
const P_OPENED:usize=776;
const P_GRADUATED:usize=784;
const P_BUMP:usize=792;
const P_LENGTHS:usize=793;
const P_NAME:usize=796;
const P_SYMBOL:usize=828;
const P_LINK:usize=838;
const NAME_MAX:usize=32;
const SYMBOL_MAX:usize=10;
const LINK_MAX:usize=200;
/// Application proof on the wire: 256 proof bytes, then the 36 public fields of the relation, 32 little-endian
/// bytes each: config 0..10, prior 11, successor 12, actor 13..14, phase 15..16, operation 17, version 18, slot
/// window 19..20, intent 21, prior reserve notes 22..23, new reserve notes 24..25, private transaction hash 26,
/// prior and next key commitment 27..28, ciphertext 29..35.
const WIRE:usize=1408;
const FORMAT:u8=4;
/// Stage: magic | owner | market | digest | expiry slot | written | length, then the payload.
const ST_MAGIC:&[u8;8]=b"GLSTAGE4";
const ST_HEADER:usize=116;
const ST_MAX:usize=4096;
const ST_LEN:usize=ST_HEADER+ST_MAX;
const ST_CHUNK:usize=640;

fn err(n:u32)->ProgramError{ProgramError::Custom(n)}
fn field(w:&[u8],i:usize)->&[u8]{&w[256+i*32..256+(i+1)*32]}
fn be_field(w:&[u8],i:usize)->[u8;32]{let mut b:[u8;32]=field(w,i).try_into().unwrap();b.reverse();b}
fn u64field(x:&[u8])->Result<u64,ProgramError>{if x.len()!=32||x[8..].iter().any(|v|*v!=0){return Err(err(7206))}Ok(u64::from_le_bytes(x[..8].try_into().unwrap()))}
/// A 32-byte key as the two 16-byte limbs a statement carries it in.
fn limbs(key:&[u8;32])->[u8;64]{let mut out=[0;64];out[..16].copy_from_slice(&key[..16]);out[32..48].copy_from_slice(&key[16..]);out}
fn num(x:&[u8])->u64{u64::from_le_bytes(x.try_into().unwrap())}
fn auth_actor(a:&AccountInfo)->bool{a.is_signer&&a.is_writable&&!a.executable&&a.owner==&SYS&&a.data_len()==0}
/// Text as the launch form takes it: valid UTF-8 without control characters.
fn text(b:&[u8])->bool{core::str::from_utf8(b).is_ok_and(|s|!s.chars().any(char::is_control))}
/// A symbol as the launch form takes it: capital letters and digits.
fn ticker(b:&[u8])->bool{b.iter().all(|c|c.is_ascii_uppercase()||c.is_ascii_digit())}
/// A market account of this program. Only `create_market` makes one, and only at the address of its mint.
fn check_market(pid:&Pubkey,market:&AccountInfo)->ProgramResult{
    if market.owner!=pid||market.data_len()!=PLEN||market.executable||market.is_signer{return Err(err(7221))}
    if &market.try_borrow_data()?[..8]!=PM{return Err(err(7221))}Ok(())
}
/// Turns an empty system account at a program address into a zeroed account of `size` bytes owned by this program.
/// The payer tops it up to rent exemption; the address signs only its own allocation and assignment.
#[inline(never)]
fn alloc_raw<'a>(pid:&Pubkey,payer:&AccountInfo<'a>,target:&AccountInfo<'a>,system:&AccountInfo<'a>,size:usize,seeds:&[&[u8]])->ProgramResult{
    if !auth_actor(payer)||!target.is_writable||target.is_signer||target.executable||target.owner!=&SYS||target.data_len()!=0||target.key==payer.key||system.key!=&SYS||!system.executable{return Err(err(7222))}
    let before=target.lamports();let topup=Rent::get()?.minimum_balance(size).saturating_sub(before);if payer.lamports()<topup{return Err(err(7209))}
    if topup>0{let mut data=2u32.to_le_bytes().to_vec();data.extend_from_slice(&topup.to_le_bytes());let ix=Instruction{program_id:SYS,accounts:vec![AccountMeta::new(*payer.key,true),AccountMeta::new(*target.key,false)],data};invoke_signed(&ix,&[payer.clone(),target.clone(),system.clone()],&[])?;}
    let mut data=8u32.to_le_bytes().to_vec();data.extend_from_slice(&(size as u64).to_le_bytes());let ix=Instruction{program_id:SYS,accounts:vec![AccountMeta::new(*target.key,true)],data};invoke_signed(&ix,&[target.clone(),system.clone()],&[seeds])?;
    let mut data=1u32.to_le_bytes().to_vec();data.extend_from_slice(pid.as_ref());let ix=Instruction{program_id:SYS,accounts:vec![AccountMeta::new(*target.key,true)],data};invoke_signed(&ix,&[target.clone(),system.clone()],&[seeds])?;
    if target.owner!=pid||target.data_len()!=size||target.lamports()!=before.checked_add(topup).ok_or_else(||err(7209))?||target.try_borrow_data()?.iter().any(|v|*v!=0){return Err(err(7222))}Ok(())
}
/// Closes a program account and returns all its lamports to the actor.
#[inline(never)]
fn refund(owner:&AccountInfo,target:&AccountInfo)->ProgramResult{
    let amount=target.lamports();let total=owner.lamports().checked_add(amount).ok_or_else(||err(7209))?;
    target.try_borrow_mut_data()?.fill(0);target.resize(0)?;**owner.try_borrow_mut_lamports()?=total;**target.try_borrow_mut_lamports()?=0;target.assign(&SYS);
    solana_program::msg!("GHOST_V47_RENT_REFUNDED {}",amount);Ok(())
}
/// The mint of a launch: the classic token program's, initialized, six decimals, the whole supply minted, nobody
/// able to freeze an account. Returns the mint authority, if there still is one.
fn launch_mint(mint:&AccountInfo)->Result<Option<[u8;32]>,ProgramError>{
    if mint.owner!=&TOKEN||mint.executable{return Err(err(7232))}
    let m=mint.try_borrow_data()?;
    if m.len()!=82||m[45]!=1||m[44]!=DECIMALS||num(&m[36..44])!=SUPPLY||m[46..50]!=[0;4]{return Err(err(7232))}
    match num4(&m[..4]){0=>Ok(None),1=>Ok(Some(m[4..36].try_into().unwrap())),_=>Err(err(7232))}
}
fn num4(x:&[u8])->u32{u32::from_le_bytes(x.try_into().unwrap())}

/// Creates the market of a mint. The signer must hold the mint authority, and it is given up here: the supply is
/// final from this instruction on, and the market's creator is the one who could have minted. The whole supply
/// exists already; where it is held is not this program's concern, because a market can only be opened with one
/// note of the whole supply owned by the market address. The creator signs and the market address must not, so the
/// two are never the same address; the relation refuses an actor who is the market address in any case.
#[inline(never)]
fn create_market(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if accounts.len()!=5||data.len()<6{return Err(err(7230))}
    let market=&accounts[0];let creator=&accounts[1];let mint=&accounts[2];let token=&accounts[3];let system=&accounts[4];
    let bps=u64::from(u16::from_le_bytes(data[1..3].try_into().unwrap()));let (nl,sl,ll)=(usize::from(data[3]),usize::from(data[4]),usize::from(data[5]));
    if !TIERS.contains(&bps)||nl==0||nl>NAME_MAX||sl==0||sl>SYMBOL_MAX||ll>LINK_MAX||data.len()!=6+nl+sl+ll||!text(&data[6..6+nl])||!ticker(&data[6+nl..6+nl+sl])||!text(&data[6+nl+sl..]){return Err(err(7230))}
    if !auth_actor(creator)||token.key!=&TOKEN||!token.executable||!mint.is_writable||mint.key==creator.key||system.key!=&SYS||!system.executable{return Err(err(7231))}
    let (key,bump)=Pubkey::find_program_address(&[POOL_SEED,mint.key.as_ref()],pid);
    if *market.key!=key||market.is_signer||market.executable||market.owner!=&SYS||market.data_len()!=0{return Err(err(7234))}
    // The mint as it must be, with the creator still able to mint. That ability ends in the next line.
    if launch_mint(mint)?!=Some(creator.key.to_bytes()){return Err(err(7233))}
    let ix=Instruction{program_id:TOKEN,accounts:vec![AccountMeta::new(*mint.key,false),AccountMeta::new_readonly(*creator.key,true)],data:vec![6,0,0]};
    invoke_signed(&ix,&[mint.clone(),creator.clone(),token.clone()],&[])?;
    if launch_mint(mint)?.is_some(){return Err(err(7236))}
    let bb=[bump];alloc_raw(pid,creator,market,system,PLEN,&[POOL_SEED,mint.key.as_ref(),&bb])?;
    let now=Clock::get()?.slot;let mut p=market.try_borrow_mut_data()?;
    p[..8].copy_from_slice(PM);
    p[P_CONFIG..P_CONFIG+64].copy_from_slice(&limbs(&market.key.to_bytes()));p[P_CONFIG+64..P_CONFIG+128].copy_from_slice(&limbs(&mint.key.to_bytes()));p[P_CONFIG+128..P_CONFIG+192].copy_from_slice(&limbs(&pid.to_bytes()));
    p[P_CONFIG+192..P_CONFIG+200].copy_from_slice(&bps.to_le_bytes());p[P_CONFIG+224..P_CONFIG+288].copy_from_slice(&limbs(&creator.key.to_bytes()));p[P_CONFIG+288..P_CONFIG+352].copy_from_slice(&limbs(&PLATFORM));
    p[P_CREATED..P_CREATED+8].copy_from_slice(&now.to_le_bytes());p[P_BUMP]=bump;p[P_LENGTHS..P_LENGTHS+3].copy_from_slice(&data[3..6]);
    p[P_NAME..P_NAME+nl].copy_from_slice(&data[6..6+nl]);p[P_SYMBOL..P_SYMBOL+sl].copy_from_slice(&data[6+nl..6+nl+sl]);p[P_LINK..P_LINK+ll].copy_from_slice(&data[6+nl+sl..]);
    solana_program::msg!("GHOST_V47_MARKET_CREATED fee_bps={}",bps);Ok(())
}

/// The rule, steps 1 to 8. Reached only from `stage_execute`, with the payload it authenticated: the format byte,
/// the application proof and the shielded pool `transact` data.
#[inline(never)]
fn settle(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if *pid!=ID||NUM_PUBLIC_INPUTS!=36||SETUP!="seeded"||data.len()<=WIRE+1||data.len()>ST_MAX||data[0]!=FORMAT||accounts.len()<9{return Err(err(7200))}
    let w=&data[1..1+WIRE];let spp_bytes=&data[1+WIRE..];let market=&accounts[0];let actor=&accounts[1];let tree=&accounts[2];let executable=&accounts[3];let system=&accounts[4];let itree=&accounts[5];
    // 1. The actor signs, and is the one the statement names.
    if !auth_actor(actor)||!market.is_writable||market.executable||market.is_signer||market.key==actor.key||system.key!=&SYS||!system.executable{return Err(err(7201))}
    // 2. The market is an account of this program at the address of its mint, and the statement is about this
    //    market: address, mint, application id, fee, creator and platform are the stored ones.
    if market.owner!=pid||market.data_len()!=PLEN{return Err(err(7202))}
    let (version,phase,bump,before)={
        let p=market.try_borrow_data()?;if &p[..8]!=PM||p[P_CONFIG..P_VERSION]!=w[256..608]{return Err(err(7202))}
        (num(&p[P_VERSION..P_PHASE]),num(&p[P_PHASE..P_STATE]),p[P_BUMP],solana_program::hash::hash(&p[..]).to_bytes())
    };
    if limbs(&actor.key.to_bytes())!=w[256+13*32..256+15*32]{return Err(err(7203))}
    // 3. The operation is one of the five, the phase after is curve or pool, and the clock slot is inside the
    //    statement's window, at most 32 slots wide. (The phase before must be the stored one: step 4.)
    let op=u64field(field(w,17))?;let phase_before=u64field(field(w,15))?;let phase_after=u64field(field(w,16))?;let start=u64field(field(w,19))?;let end=u64field(field(w,20))?;let now=Clock::get()?.slot;
    if op>4||phase_after>1||now<start||now>end||end.checked_sub(start).is_none_or(|n|n>32){return Err(err(7206))}
    // 4. Opening: only a market that was never opened, and only by its creator. Everything else: only an open
    //    market, and the statement names the stored state: its hash and the two reserve notes it left.
    if version==0{
        if op!=0{return Err(err(7204))}
        if w[256+13*32..256+15*32]!=w[256+7*32..256+9*32]{return Err(err(7207))}
    }else{
        if op==0{return Err(err(7220))}
        let p=market.try_borrow_data()?;if field(w,11)!=&p[P_STATE..P_ANCHORS]||w[256+22*32..256+24*32]!=p[P_ANCHORS..P_KEY]{return Err(err(7205))}
    }
    //    Always: the version, the phase and the commitment of the pool key that opens the stored state.
    if u64field(field(w,18))?!=version||phase_before!=phase{return Err(err(7205))}
    {let p=market.try_borrow_data()?;if field(w,27)!=&p[P_KEY..P_NONCE]{return Err(err(7214))}}
    let next_version=version.checked_add(1).ok_or_else(||err(7206))?;
    // 5. The application proof verifies under the embedded key. It proves the transition by the launch profile's
    //    rules, the notes that move, and the checkpoint.
    if !verify_instruction_data_strict(w){return Err(err(7208))}
    solana_program::msg!("GHOST_V47_APPLICATION_PROOF_ACCEPTED");
    // 6. The transact data is exactly what the operation allows: the two reserve notes in, the two new ones out,
    //    and one note of the actor's on either side as the operation has it. No public transfer, no data, no
    //    message, no other ring. (inputs, outputs, proof shape inputs x outputs, owner signers)
    let tx=TransactIxDataRef::from_bytes(spp_bytes).map_err(|_|err(7211))?;
    let (ni,no,shape,ns)=match op{0=>(2usize,2usize,(2u8,2u8),1usize),1|2=>(3,3,(3,4),2),_=>(2,3,(2,4),1)};
    let shape_ok=matches!(tx.circuit,CircuitId::ConfidentialSigner(i,o,n) if usize::from(n)==N_PUBLIC_SLOTS as usize&&(i,o)==shape);
    if !shape_ok||tx.inputs.len()!=ni||tx.outputs.len()!=no||tx.tree_contexts.len()!=1||!tx.interface_transfers.is_empty()||tx.data_hash.is_some()||tx.ring_data_hash.is_some()||!tx.messages.is_empty(){return Err(err(7211))}
    if be_field(w,26)!=*tx.private_tx_hash||be_field(w,24)!=*tx.outputs[0].utxo_hash||be_field(w,25)!=*tx.outputs[1].utxo_hash{return Err(err(7211))}
    for(i,o)in tx.outputs.iter().enumerate(){if *o.utxo_hash==[0;32]||tx.outputs[..i].iter().any(|p|p.utxo_hash==o.utxo_hash){return Err(err(7211))}}
    for(i,x)in tx.inputs.iter().enumerate(){if x.tree_index!=0||x.nullifier_hash==[0;32]||tx.inputs[..i].iter().any(|p|p.nullifier_hash==x.nullifier_hash){return Err(err(7211))}}
    // 7. CPI to the shielded pool, accounts fixed by position: payer, tree, shielded pool, system, tree, one
    //    nullifier record per input, then the owner signers: the market address, followed by the actor when the
    //    actor spends a note too.
    let spp=Pubkey::new_from_array(SHIELDED_POOL_PROGRAM_ID);let canonical_tree=Pubkey::new_from_array(spr_interface::pda::tree(0).to_bytes());let signer_start=6+ni;
    if accounts.len()!=signer_start+ns||tree.key!=&canonical_tree||tree.key!=itree.key||tree.owner!=&spp||!tree.is_writable||!itree.is_writable||executable.key!=&spp||!executable.executable||accounts[signer_start].key!=market.key||(ns==2&&accounts[signer_start+1].key!=actor.key){return Err(err(7212))}
    for i in 0..ni{let nf=&accounts[6+i];if !nf.is_writable||nf.is_signer||[market.key,actor.key,tree.key,executable.key,system.key].contains(&nf.key)||accounts[6..6+i].iter().any(|x|x.key==nf.key){return Err(err(7212))}}
    let mint:[u8;32]={let p=market.try_borrow_data()?;let mut m=[0;32];m[..16].copy_from_slice(&p[P_CONFIG+64..P_CONFIG+80]);m[16..].copy_from_slice(&p[P_CONFIG+96..P_CONFIG+112]);m};
    let bb=[bump];let seeds:&[&[u8]]=&[POOL_SEED,&mint,&bb];
    if Pubkey::create_program_address(seeds,pid).map_err(|_|err(7202))?!=*market.key{return Err(err(7202))}
    let mut ix_data=Vec::with_capacity(spp_bytes.len()+1);ix_data.push(tag::TRANSACT);ix_data.extend_from_slice(spp_bytes);
    let metas=accounts[1..].iter().enumerate().map(|(i,x)|{let writable=i==0||i==1||(i>=4&&i<5+ni);let signer=i==0||i>=5+ni;if writable{AccountMeta::new(*x.key,signer)}else{AccountMeta::new_readonly(*x.key,signer)}}).collect();
    let ix=Instruction{program_id:spp,accounts:metas,data:ix_data};
    solana_program::msg!("GHOST_V47_CPI_ENTER");
    invoke_signed(&ix,&accounts[1..],&[seeds])?;
    solana_program::msg!("GHOST_V47_CPI_RETURNED");
    // 8. Only now: version + 1, the phase, the state hash, the new anchors, the checkpoint as proven, and the slot.
    let mut p=market.try_borrow_mut_data()?;if p.len()!=PLEN||solana_program::hash::hash(&p[..]).to_bytes()!=before{return Err(err(7213))}
    p[P_VERSION..P_PHASE].copy_from_slice(&next_version.to_le_bytes());p[P_PHASE..P_STATE].copy_from_slice(&phase_after.to_le_bytes());p[P_STATE..P_ANCHORS].copy_from_slice(field(w,12));p[P_ANCHORS..P_KEY].copy_from_slice(&w[256+24*32..256+26*32]);
    p[P_KEY..P_NONCE].copy_from_slice(field(w,28));p[P_NONCE..P_CIPHER].copy_from_slice(field(w,26));p[P_CIPHER..P_SLOT].copy_from_slice(&w[256+29*32..256+36*32]);p[P_SLOT..P_CREATED].copy_from_slice(&now.to_le_bytes());
    if version==0{p[P_OPENED..P_GRADUATED].copy_from_slice(&now.to_le_bytes());}
    if phase_after!=phase{p[P_GRADUATED..P_BUMP].copy_from_slice(&now.to_le_bytes());solana_program::msg!("GHOST_V47_GRADUATED");}
    solana_program::msg!("GHOST_V47_CHECKPOINT_WRITTEN operation={} version={} phase={}",op,next_version,phase_after);Ok(())
}

fn stage_identity(pid:&Pubkey,market:&AccountInfo,owner:&AccountInfo,stage:&AccountInfo,digest:&[u8])->Result<u8,ProgramError>{
    check_market(pid,market)?;if !auth_actor(owner)||!stage.is_writable||stage.is_signer||stage.executable||stage.key==owner.key||stage.key==market.key||owner.key==market.key||digest.len()!=32{return Err(err(7221))}
    let (key,b)=Pubkey::find_program_address(&[ST_SEED,market.key.as_ref(),owner.key.as_ref(),digest],pid);if *stage.key!=key{return Err(err(7221))}Ok(b)
}
fn stage_header(pid:&Pubkey,market:&AccountInfo,owner:&AccountInfo,stage:&AccountInfo,digest:&[u8],s:&[u8])->ProgramResult{
    if stage.owner!=pid||s.len()!=ST_LEN||&s[..8]!=ST_MAGIC||&s[8..40]!=owner.key.as_ref()||&s[40..72]!=market.key.as_ref()||&s[72..104]!=digest{return Err(err(7222))}Ok(())
}
fn stage_len(s:&[u8])->usize{u16::from_le_bytes(s[114..116].try_into().unwrap()) as usize}
fn stage_written(s:&[u8])->usize{u16::from_le_bytes(s[112..114].try_into().unwrap()) as usize}
/// Opens a staging account for one payload, named by the payload's SHA-256 digest. It expires within 32 slots.
#[inline(never)]
fn stage_begin(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if accounts.len()!=4||data.len()!=43{return Err(err(7223))}let market=&accounts[0];let owner=&accounts[1];let stage=&accounts[2];let system=&accounts[3];let digest=&data[1..33];
    let b=stage_identity(pid,market,owner,stage,digest)?;let expiry=num(&data[33..41]);let now=Clock::get()?.slot;let len=u16::from_le_bytes(data[41..43].try_into().unwrap()) as usize;
    if expiry<=now||expiry-now>32||len<=WIRE+1||len>ST_MAX{return Err(err(7223))}
    let bb=[b];alloc_raw(pid,owner,stage,system,ST_LEN,&[ST_SEED,market.key.as_ref(),owner.key.as_ref(),digest,&bb])?;
    let mut s=stage.try_borrow_mut_data()?;s[..8].copy_from_slice(ST_MAGIC);s[8..40].copy_from_slice(owner.key.as_ref());s[40..72].copy_from_slice(market.key.as_ref());s[72..104].copy_from_slice(digest);s[104..112].copy_from_slice(&expiry.to_le_bytes());s[114..116].copy_from_slice(&(len as u16).to_le_bytes());Ok(())
}
/// Appends the next chunk in order (3), or cancels the stage and refunds its rent to the actor (4).
#[inline(never)]
fn stage_write(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if accounts.len()!=3||data.len()<33{return Err(err(7223))}let market=&accounts[0];let owner=&accounts[1];let stage=&accounts[2];let digest=&data[1..33];stage_identity(pid,market,owner,stage,digest)?;
    let mut s=stage.try_borrow_mut_data()?;stage_header(pid,market,owner,stage,digest,&s)?;
    if data[0]==4{if data.len()!=33{return Err(err(7223))}drop(s);return refund(owner,stage)}
    if data.len()<=35||data.len()>35+ST_CHUNK||Clock::get()?.slot>num(&s[104..112]){return Err(err(7223))}
    let offset=u16::from_le_bytes(data[33..35].try_into().unwrap()) as usize;let end=offset+data.len()-35;
    if offset!=stage_written(&s)||end>stage_len(&s)||end>ST_MAX{return Err(err(7224))}
    s[ST_HEADER+offset..ST_HEADER+end].copy_from_slice(&data[35..]);s[112..114].copy_from_slice(&(end as u16).to_le_bytes());Ok(())
}
/// Runs the rule on a complete, unexpired staged payload whose SHA-256 digest is the stage's name, then refunds
/// the stage's rent. If any step fails the whole transaction fails and nothing is kept.
#[inline(never)]
fn stage_execute(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if accounts.len()<10||data.len()!=33{return Err(err(7223))}let last=accounts.len()-1;let market=&accounts[0];let owner=&accounts[1];let stage=&accounts[last];let digest=&data[1..33];stage_identity(pid,market,owner,stage,digest)?;
    if accounts[..last].iter().any(|a|a.key==stage.key){return Err(err(7221))}
    let payload={let s=stage.try_borrow_data()?;stage_header(pid,market,owner,stage,digest,&s)?;let len=stage_len(&s);if Clock::get()?.slot>num(&s[104..112])||len<=WIRE+1||len>ST_MAX||stage_written(&s)!=len{return Err(err(7224))}let d=&s[ST_HEADER..ST_HEADER+len];if d[0]!=FORMAT||solana_program::hash::hash(d).to_bytes().as_slice()!=digest{return Err(err(7225))}d.to_vec()};
    settle(pid,&accounts[..last],&payload)?;refund(owner,stage)
}
pub fn process_instruction(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if *pid!=ID||data.is_empty(){return Err(err(7200))}
    match data[0]{1=>create_market(pid,accounts,data),2=>stage_begin(pid,accounts,data),3|4=>stage_write(pid,accounts,data),5=>stage_execute(pid,accounts,data),_=>Err(err(7200))}
}
V47B_PROGRAM_RUST
cat > "$C/host/tests/launch_lifecycle.rs" <<'V47B_HOST_RUST'
//! V47B: revision 4, the launch program of the private pool, under Mollusk with the pinned shielded pool ELF.
//! The relation is the one V47A FIX1 sealed; the numbers of the three markets are the ones it proved. New here:
//! a program holds the markets, three of them live on one shielded tree with their operations interleaved, and
//! every operation is settled: application proof and shielded pool proof in one staged instruction.
//!   witnesses:         the three markets as exact notes, SDK transactions and relation witnesses, in the order a
//!                      ledger would see them. Every transition is held against the launch profile as stated and
//!                      accepted by the relation run natively; every checkpoint is reopened from its statement.
//!                      One more witness is valid and must never settle: a stranger opening somebody's market.
//!   settled_lifecycle: creation of each market by its creator (the mint authority is given up inside the
//!                      program), the deposits, and the sixteen operations, each with a shielded pool proof made
//!                      now, for the tree as it is. After every operation the market account alone, with the pool
//!                      key of that version, reopens the pool; the notes found are the ones the next proof spends.
//!                      Every refusal is checked by its error code.
//! Limits of this harness: Mollusk takes signer flags at face value, charges no transaction fee and hands back the
//! prior accounts when an instruction fails. Signatures and ledger rollback are not shown for this revision here.
//! Synthetic keys and a seeded verifying key; never deploy.
#![allow(dead_code)]
use ghost_amm_note_binding::{LaunchTransitionInputs,state_hash,intent_hash,movement_anchors,key_commitment,next_pool_key,checkpoint_pad,
    SUPPLY,START_VALUATION,GRADUATION_VALUATION,STEEPNESS,GRADUATION_QUOTE,CREATOR_SHARE,DUST,APPLICATION,CURVE,POOL,OPEN,BUY,SELL,CLAIM_PLATFORM,CLAIM_CREATOR};
use spr_circuit::{Field,SigningPubkey,UtxoOwner,to_bytes,from_bytes};
use spr_circuit::protocol::{Utxo as CircuitNote,UtxoMeta};
use spr_instruction::{derive_output_blinding_seed,derive_private_tx_blinding,derive_transact_output_blinding};
use spr_keypair::{ShieldedKeypair,ShieldedAddress,NullifierKey,X25519Pubkey};
use spr_hasher::{Hasher,Sha256};
use spr_transaction::{Utxo,Data,Mint,utxo::SppProofInputUtxo,instructions::transact::{ConfidentialTransaction,SppProofOutputUtxo,SppProofInputs,shape::canonical_shape,BN254_MODULUS_DEC}};
use solana_address::Address;
use solana_keypair::Keypair;
use std::{collections::HashSet,fmt::Write as _,fs,path::{Path,PathBuf}};

const POOL_SEED:&[u8]=b"ghost-v47-launch-pool";
const ST_SEED:&[u8]=b"ghost-v47-launch-stage";
const EXPIRY:u64=1_900_000_000;
/// The three markets of this gate: (label, fee in basis points, base mint, name, symbol, metadata link). The mints
/// are synthetic addresses. The third market has a name that is not ASCII and no link.
const MARKETS:[(&str,u64,[u8;32],&str,&str,&str);3]=[("t300",300,[67;32],"Synthetic Launch Three","SYN3","https://example.invalid/synthetic-three.json"),
    ("t200",200,[68;32],"Synthetic Launch Two","SYN2","https://example.invalid/synthetic-two.json"),("t400",400,[69;32],"Synth\u{e9}tique Quatre","SYN4","")];
/// Who acts: 0 the creator of all three markets, 1 the platform's treasury, 2 and 3 two traders.
const ROLES:[&str;4]=["creator","platform","trader_a","trader_b"];
/// The platform address the program build carries.
const PLATFORM:[u8;32]=[171,63,162,253,171,119,249,135,6,199,102,151,180,43,201,157,123,95,150,124,173,205,89,193,150,51,234,80,47,209,220,243];

fn f(n:u64)->Field{Field::from(n)}
fn limbs(b:&[u8;32])->[Field;2]{[Field::from(u128::from_le_bytes(b[..16].try_into().unwrap())),Field::from(u128::from_le_bytes(b[16..].try_into().unwrap()))]}
fn le(x:Field)->[u8;32]{let mut b=to_bytes(&x);b.reverse();b}
fn hex(b:&[u8])->String{b.iter().map(|x|format!("{x:02x}")).collect()}
fn mint_of(base:&[u8;32])->Mint{Mint::new(Address::new_from_array(*base),6)}
/// Salts, seeds and the first pool key must be unguessable in use. Here they are derived from fixed labels so that
/// every run produces the same fixtures; 31 bytes of SHA-256 are below the field modulus.
fn prf(label:&str,n:u64)->Field{let mut h=Sha256::hashv(&[b"GHOST V47B fixture",label.as_bytes(),&n.to_le_bytes()]).unwrap();h[0]=0;from_bytes(&h).unwrap()}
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
    let (_,bps,base,..)=MARKETS[index];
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
/// canonical proof shape. Returns what the prover needs, the opened real outputs, the private transaction hash and
/// its blinding.
fn transaction(row:&Row,inputs:&[SppProofInputUtxo],p:&Parties,pool:&Pool,seed:u64,next_index:u64)->(SppProofInputs,Vec<SppProofInputUtxo>,[u8;32],Field){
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
    (proof_inputs,opened,hash,private_blinding)
}
fn config_of(p:&Parties,pool:&Pool)->[Field;11]{
    let pl=limbs(pool.address.as_array());let ml=limbs(&pool.base);let app=limbs(&APPLICATION);let c=limbs(p.address(0).as_array());let t=limbs(p.address(1).as_array());
    [pl[0],pl[1],ml[0],ml[1],app[0],app[1],f(pool.bps),c[0],c[1],t[0],t[1]]
}
/// The relation witness of one transition, bound to that exact SDK transaction.
fn build(row:&Row,inputs:&[SppProofInputUtxo],p:&Parties,pool:&Pool,seed:u64,next_index:u64)->(LaunchTransitionInputs,Vec<SppProofInputUtxo>){
    let actor=p.party(row.who);let (n_in,n_out)=shape_of(row.op);let (_,opened,hash,private_blinding)=transaction(row,inputs,p,pool,seed,next_index);
    let input_notes:[CircuitNote;3]=std::array::from_fn(|i|if i<2{circuit_note(&inputs[i],&pool.party.address)}else if i<n_in{circuit_note(&inputs[i],&actor.address)}else{placeholder(&actor.address)});
    let output_notes:[CircuitNote;3]=std::array::from_fn(|i|if i<2{circuit_note(&opened[i],&pool.party.address)}else if i<n_out{circuit_note(&opened[i],&actor.address)}else{placeholder(&actor.address)});
    let anchors=movement_anchors(&input_notes,&output_notes,row.op,private_blinding);
    assert_eq!(to_bytes(&anchors[4]),hash,"relation anchor and SDK private transaction hash");
    let mut x=LaunchTransitionInputs{config:config_of(p,pool),prior:f(0),successor:f(0),owner:limbs(p.address(row.who).as_array()),phase:row.phase.map(f),request:[f(row.op),f(row.version),f(row.window[0]),f(row.window[1])],intent:f(0),anchors,key:[f(0);2],checkpoint:[f(0);7],
        old:row.old.map(f),new:row.new.map(f),amount:f(row.amount),limit:f(row.limit),delta:row.delta.map(f),aux:row.aux.map(f),flags:row.flags.map(f),salt:[prf("state-salt",row.salt[0]),prf("state-salt",row.salt[1]),prf("intent-salt",row.salt[2])],pool_key:[f(0);2],inputs:input_notes,outputs:output_notes,private_blinding};
    seal(&mut x,pool.index,row.version);rehash(&mut x);
    (x,opened)
}

/// One step of a market: its name, its numbers, and what its buyer deposits beforehand to pay with: (role, lamports).
struct Step{name:&'static str,row:Row,pay:Option<(usize,u64)>}
/// The three markets as V47A FIX1 proved them: the same requests and so the same numbers. Only the slots differ.
fn market_steps(m:usize)->Vec<Step>{
    let bps=MARKETS[m].1;let o=open(m,bps);let mut v=vec![Step{name:"open",row:o.clone(),pay:None}];
    let mut add=|name:&'static str,row:&Row,pay:Option<(usize,u64)>|v.push(Step{name,row:row.clone(),pay});
    if m==0{
        // trader_a asks for no less than exactly what the curve pays for one SOL.
        let least=trade(&o,2,true,1_000_000_000,1).delta[0];
        let r1=trade(&o,2,true,1_000_000_000,least);assert_eq!(r1.delta[0],r1.limit);add("buy_a",&r1,Some((2,1_000_000_000)));
        let r2=trade(&r1,3,true,2_500_000_000,1);add("buy_b",&r2,Some((3,2_500_000_000)));
        // trader_a sells everything it bought: the note the first buy paid it.
        let r3=trade(&r2,2,false,r1.delta[0],1);add("sell_a",&r3,None);
        let r4=claim(&r3,0,false);add("claim_creator",&r4,None);
        // trader_b buys exactly what the curve has left: the market graduates with this buy.
        let gross=gross_for(GRADUATION_QUOTE-r4.new[1],bps);
        let r5=trade(&r4,3,true,gross,1);assert_eq!((r5.new[1],r5.phase,r5.flags[6]),(GRADUATION_QUOTE,[CURVE,POOL],1));add("buy_to_graduation",&r5,Some((3,gross)));
        // The pool goes on with what it holds: trader_a buys for five SOL at the plain price of the two reserves.
        let r6=trade(&r5,2,true,5_000_000_000,1);assert_eq!((r6.phase,r6.flags[5]),([POOL,POOL],1));add("pool_buy",&r6,Some((2,5_000_000_000)));
        // trader_b sells what its first buy paid it.
        let r7=trade(&r6,3,false,r2.delta[0],1);add("pool_sell",&r7,None);
        let r8=claim(&r7,1,true);add("claim_platform",&r8,None);
        let r9=claim(&r8,0,false);assert!(r9.amount>0);add("claim_creator_again",&r9,None);
    }else{
        // One buy whose amount after the fee is 28 SOL -- it buys exactly half the supply -- and the sale of all of
        // it: the curve pays back the whole quote it took, and the reserve is empty again.
        let paid=gross_for(28_000_000_000,bps);
        let r1=trade(&o,2,true,paid,1);assert_eq!((r1.new[1],r1.delta[0],r1.aux[0]),(28_000_000_000,SUPPLY/2,0));add("buy",&r1,Some((2,paid)));
        let r2=trade(&r1,2,false,r1.delta[0],1);assert_eq!((r2.new[0],r2.new[1],r2.delta[2],r2.aux[0]),(SUPPLY,0,28_000_000_000,0),"the whole quote reserve leaves with the last sell");add("sell_all",&r2,None);
    }
    v
}
/// What a ledger sees, in order. Every entry writes the shielded tree once, in a slot of its own; the shielded pool
/// refuses a write in a slot earlier than its last one, so the three markets cannot each be run from slot 140.
///   Create(market)      the market is created; its creator deposits the whole supply and one lamport for its address
///   Fund(market, step)  the buyer of that step deposits what it will pay with
///   Run(market, step)   the operation; the window of its statement starts at this slot and is 32 slots wide
#[derive(Clone,Copy,Debug,PartialEq)]
enum Ev{Create(usize),Fund(usize,usize),Run(usize,usize)}
const SCHEDULE:[(u64,Ev);25]=[(70,Ev::Create(0)),(72,Ev::Fund(0,1)),(74,Ev::Fund(0,2)),(140,Ev::Run(0,0)),(150,Ev::Create(1)),(180,Ev::Run(0,1)),(190,Ev::Fund(1,1)),(220,Ev::Run(1,0)),(230,Ev::Run(0,2)),
    (240,Ev::Create(2)),(250,Ev::Run(1,1)),(260,Ev::Run(0,3)),(270,Ev::Fund(2,1)),(280,Ev::Run(2,0)),(290,Ev::Run(0,4)),(300,Ev::Fund(0,5)),(310,Ev::Run(2,1)),(320,Ev::Run(0,5)),(330,Ev::Run(1,2)),
    (340,Ev::Fund(0,6)),(350,Ev::Run(0,6)),(360,Ev::Run(2,2)),(370,Ev::Run(0,7)),(380,Ev::Run(0,8)),(390,Ev::Run(0,9))];
struct Op{name:String,market:usize,step:usize,slot:u64,run_slot:u64,row:Row,seed:u64,inputs:Vec<SppProofInputUtxo>,opened:Vec<SppProofInputUtxo>,app:LaunchTransitionInputs,next_index:u64}
/// A deposit: its slot, the market and step it is for (no step: the creation), who makes it, and the notes it makes.
struct Funding{slot:u64,market:usize,step:Option<usize>,role:usize,notes:Vec<SppProofInputUtxo>}
/// `order` gives, for every entry of the schedule, the index of its deposit or of its operation.
struct Plan{ops:Vec<Op>,fundings:Vec<Funding>,order:Vec<usize>,stranger:Op,leaves:u64}
/// Everything that is fixed before any proof exists: the notes every deposit makes and every transition, chained
/// per market. Leaves are numbered in the order of the schedule.
fn plan(p:&Parties)->Plan{
    let tree=spr_interface::pda::tree(0).to_bytes();let pools:Vec<Pool>=(0..3).map(pool_of).collect();let steps:Vec<Vec<Step>>=(0..3).map(market_steps).collect();
    let deposit=|party:&Party,asset:Mint,amount:u64,next:&mut u64|->SppProofInputUtxo{let n=note(&party.address,&party.key,asset,amount,*next,spr_interface::instruction::deposit_blinding(&tree,*next).unwrap());*next+=1;n};
    let mut ops:Vec<Op>=Vec::new();let mut fundings:Vec<Funding>=Vec::new();let mut order=Vec::new();let mut next=0u64;let mut last=0u64;let mut stranger=None;
    for (slot,ev) in SCHEDULE{
        assert!(slot>last,"every write of the tree has a slot of its own, later than the one before");last=slot;
        match ev{
            Ev::Create(m)=>{
                // Creation: the whole supply and one lamport, deposited for the market address in one instruction.
                assert!(!fundings.iter().any(|f|f.market==m&&f.step.is_none()));let pool=&pools[m];
                let supply=deposit(&pool.party,mint_of(&pool.base),SUPPLY,&mut next);let dust=deposit(&pool.party,Mint::SOL,DUST,&mut next);
                order.push(fundings.len());fundings.push(Funding{slot,market:m,step:None,role:0,notes:vec![supply,dust]});
            }
            Ev::Fund(m,k)=>{
                let (role,amount)=steps[m][k].pay.expect("a step that is paid for");assert_eq!(role,steps[m][k].row.who);assert!(!fundings.iter().any(|f|f.market==m&&f.step==Some(k)));
                let n=deposit(&p.party(role),Mint::SOL,amount,&mut next);order.push(fundings.len());fundings.push(Funding{slot,market:m,step:Some(k),role,notes:vec![n]});
            }
            Ev::Run(m,k)=>{
                let pool=&pools[m];let step=&steps[m][k];let mut row=step.row.clone();row.window=[slot,slot+32];let full=format!("{}_{}",MARKETS[m].0,step.name);by_the_stated_rules(&row,&full);
                let before:Vec<usize>=(0..ops.len()).filter(|i|ops[*i].market==m).collect();assert_eq!(before.len(),k,"{full}: the steps of a market run in order");
                let mut inputs=if k==0{fundings.iter().find(|f|f.market==m&&f.step.is_none()).expect("the market was created").notes.clone()}else{let prev=&ops[before[k-1]];vec![prev.opened[0].clone(),prev.opened[1].clone()]};
                match row.op{
                    BUY=>inputs.push(fundings.iter().find(|f|f.market==m&&f.step==Some(k)).expect("the buyer's deposit").notes[0].clone()),
                    // What a seller sells is the note an earlier buy paid it: the third output of that buy.
                    SELL=>inputs.push(before.iter().map(|i|&ops[*i]).find(|o|o.row.op==BUY&&o.row.who==row.who&&o.row.delta[0]==row.amount).expect("the buy that paid this note").opened[2].clone()),
                    _=>assert!(step.pay.is_none())
                }
                let seed=47_100+100*m as u64+k as u64;let (app,opened)=build(&row,&inputs,p,pool,seed,next);
                if k>0{let prev=&ops[before[k-1]];assert_eq!(prev.app.successor,app.prior,"{full}: chained state");assert_eq!(prev.app.anchors[2..4],app.anchors[..2],"{full}: chained reserve notes");assert_eq!(prev.app.key[1],app.key[0],"{full}: chained key");assert_eq!(prev.row.new,row.old,"{full}: chained numbers");}
                if (m,k)==(1,0){
                    // The same opening by somebody who is not the creator: trader_a, with a first pool key of its own.
                    // The relation has no rule against it, so this witness is valid; the program must refuse it.
                    let mut r=row.clone();r.who=2;let (mut theirs,made)=build(&r,&inputs,p,pool,47_900,next);let own=stranger_key();theirs.pool_key=[f(0),own];theirs.key=[f(0),key_commitment(own)];rehash(&mut theirs);
                    assert_eq!(theirs.config,app.config);assert_ne!(theirs.owner,app.owner);assert_ne!(theirs.key[1],app.key[1]);assert_ne!(theirs.anchors[4],app.anchors[4]);
                    stranger=Some(Op{name:"stranger_open".into(),market:m,step:k,slot,run_slot:slot,row:r,seed:47_900,inputs:inputs.clone(),opened:made,app:theirs,next_index:next});
                }
                order.push(ops.len());let first=next;next+=opened.len() as u64;// The last operation of the schedule is run in the last slot of its window; every other one in the first.
                let run_slot=if slot==SCHEDULE[SCHEDULE.len()-1].0{slot+32}else{slot};ops.push(Op{name:full,market:m,step:k,slot,run_slot,row,seed,inputs,opened,app,next_index:first});
            }
        }
    }
    for m in 0..3{assert_eq!(ops.iter().filter(|o|o.market==m).count(),steps[m].len(),"every step of {} ran",MARKETS[m].0);}
    assert_eq!(fundings.iter().filter(|f|f.step.is_some()).count(),steps.iter().flatten().filter(|s|s.pay.is_some()).count(),"every payment was deposited");
    let spent:Vec<[u8;32]>=ops.iter().flat_map(|o|o.inputs.iter()).map(|n|n.nullifier).collect();assert_eq!(spent.iter().collect::<HashSet<_>>().len(),spent.len(),"a note is spent once");
    let made:Vec<[u8;32]>=fundings.iter().flat_map(|f|f.notes.iter()).chain(ops.iter().flat_map(|o|o.opened.iter())).map(|n|n.utxo_hash).collect();assert_eq!(made.len() as u64,next);assert_eq!(made.iter().collect::<HashSet<_>>().len(),made.len(),"a note is made once");
    Plan{ops,fundings,order,stranger:stranger.unwrap(),leaves:next}
}
/// The pool key of the stranger's opening: its own first key, which nobody else was given.
fn stranger_key()->Field{prf("pool-key",47_900)}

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
/// Market account layout of revision 4.
const P_CONFIG:usize=8;const P_VERSION:usize=360;const P_PHASE:usize=368;const P_STATE:usize=376;const P_ANCHORS:usize=408;const P_KEY:usize=472;const P_NONCE:usize=504;const P_CIPHER:usize=536;const P_SLOT:usize=760;
const P_CREATED:usize=768;const P_OPENED:usize=776;const P_GRADUATED:usize=784;const P_BUMP:usize=792;const P_LENGTHS:usize=793;const P_NAME:usize=796;const P_SYMBOL:usize=828;const P_LINK:usize=838;const P_LEN:usize=1040;
/// What the market account of an open market publishes, laid out as the statement that proved it: the config, the
/// state hash, the phase, the version, the two reserve anchors, the nonce, the key commitment and the ciphertext.
/// A key holder needs nothing else of the market to reopen the pool.
fn view_of(d:&[u8])->Vec<u8>{
    assert_eq!(d.len(),P_LEN);assert_eq!(&d[..8],b"GLMARKT4");let version=u64::from_le_bytes(d[P_VERSION..P_PHASE].try_into().unwrap());assert!(version>=1,"the market is open");
    let mut v=vec![0u8;36*32];v[..352].copy_from_slice(&d[P_CONFIG..P_VERSION]);v[12*32..13*32].copy_from_slice(&d[P_STATE..P_ANCHORS]);v[16*32..16*32+8].copy_from_slice(&d[P_PHASE..P_STATE]);
    v[18*32..18*32+8].copy_from_slice(&(version-1).to_le_bytes());v[24*32..26*32].copy_from_slice(&d[P_ANCHORS..P_KEY]);v[26*32..27*32].copy_from_slice(&d[P_NONCE..P_CIPHER]);v[28*32..29*32].copy_from_slice(&d[P_KEY..P_NONCE]);
    v[29*32..36*32].copy_from_slice(&d[P_CIPHER..P_SLOT]);v
}
/// The numbers of a transition in the order V47A FIX1 wrote them.
fn numbers(r:&Row)->Vec<u64>{r.old.into_iter().chain(r.new).chain(r.phase).chain([r.op,r.version,r.window[0],r.window[1],r.amount,r.limit]).chain(r.delta).chain(r.aux).chain(r.flags).chain([r.bps,r.who as u64]).collect()}

#[test]
fn witnesses(){
    // libtest prints its "test <name> ... " prefix without a newline; keep every marker on its own line.
    println!("V47B phase witnesses");
    let out=PathBuf::from(std::env::var("GHOST_V47B_OUT").unwrap()).join("fixtures");fs::create_dir(&out).unwrap();
    // The relation's constants are the stated profile.
    assert_eq!((SUPPLY,START_VALUATION,GRADUATION_VALUATION,STEEPNESS,CREATOR_SHARE[0]*100),(STATED_SUPPLY,STATED_START,STATED_END,STATED_END/STATED_START-1,STATED_CREATOR_PERCENT*CREATOR_SHARE[1]),"the relation's constants are not the stated profile");
    assert!(!above_the_graduation_valuation(GRADUATION_QUOTE)&&above_the_graduation_valuation(GRADUATION_QUOTE+1),"the relation's graduation amount is not the last lamport before a valuation above 420 SOL");
    assert_eq!(MARKETS.map(|m|m.1),[STATED_FEES[1],STATED_FEES[0],STATED_FEES[2]]);
    let p=Parties::new();assert_eq!(*p.address(1).as_array(),PLATFORM,"the platform address of the program build is the treasury of this run");
    let plan=plan(&p);let ops=&plan.ops;assert_eq!((ops.len(),plan.fundings.len(),plan.leaves),(16,9,57));
    let mut manifest=String::new();let mut econ=String::new();
    for o in ops.iter().chain([&plan.stranger]){
        assert!(!refused(&o.app),"the relation refused {}",o.name);write_fixture(&out,&o.name,&o.app);let r=&o.row;
        let (n_in,n_out)=shape_of(r.op);let shape=canonical_shape(n_in,n_out).unwrap();let join=|v:Vec<String>|v.join(",");
        let line=format!("{} market={} op={} actor={} version={} phase={}>{} slot={} inputs={} outputs={} shape={}x{} first_leaf={} private_tx_hash={} nullifiers={} utxo_hashes={}\n",o.name,MARKETS[o.market].0,r.op,ROLES[r.who],r.version,r.phase[0],r.phase[1],o.slot,n_in,n_out,shape.n_inputs(),shape.n_outputs(),o.next_index,
            hex(&to_bytes(&o.app.anchors[4])),join(o.inputs.iter().map(|n|hex(&n.nullifier)).collect()),join(o.opened.iter().map(|n|hex(&n.utxo_hash)).collect()));
        if o.name=="stranger_open"{fs::write(out.join("extra.txt"),line).unwrap();println!("GHOST V47B RELATION ACCEPTED {} -- valid, and never to be settled",o.name);continue}
        manifest.push_str(&line);econ.push_str(&o.name);for v in numbers(r){econ.push_str(&format!(" {v}"));}econ.push('\n');
        println!("GHOST V47B RELATION ACCEPTED {} version={} phase={} slot={} shape={}x{} by_the_stated_rules=true",o.name,r.version+1,r.phase[1],o.slot,shape.n_inputs(),shape.n_outputs());
    }
    fs::write(out.join("operations.txt"),manifest).unwrap();fs::write(out.join("economics.txt"),econ).unwrap();
    // The schedule and the deposits, in leaf order.
    let mut sched=String::new();let mut deposits=String::new();let mut leaf=0u64;
    for ((slot,ev),index) in SCHEDULE.iter().zip(&plan.order){
        match ev{
            Ev::Run(m,k)=>{let o=&ops[*index];assert_eq!((o.market,o.step,o.slot,o.next_index),(*m,*k,*slot,leaf));sched.push_str(&format!("{slot} run {} at {}\n",o.name,o.run_slot));leaf+=o.opened.len() as u64;}
            _=>{let d=&plan.fundings[*index];assert_eq!(d.slot,*slot);let what=match d.step{None=>"creation".to_string(),Some(k)=>format!("payment_for_{}_{}",MARKETS[d.market].0,market_steps(d.market)[k].name)};
                sched.push_str(&format!("{slot} {} {}\n",if d.step.is_none(){"create"}else{"fund"},MARKETS[d.market].0));
                for n in &d.notes{assert_eq!(n.leaf_index,leaf);deposits.push_str(&format!("{leaf} slot={slot} market={} for={what} by={} asset={} amount={} utxo_hash={}\n",MARKETS[d.market].0,ROLES[d.role],if n.utxo.asset==Mint::SOL{"sol"}else{"base"},n.utxo.amount,hex(&n.utxo_hash)));leaf+=1;}}
        }
    }
    assert_eq!(leaf,plan.leaves);fs::write(out.join("schedule.txt"),sched).unwrap();fs::write(out.join("deposits.txt"),deposits).unwrap();
    let mut roles=Vec::new();for m in 0..3{let pool=pool_of(m);roles.extend_from_slice(pool.address.as_array());roles.extend_from_slice(&pool.base);}for i in 0..4{roles.extend_from_slice(p.address(i).as_array());}roles.extend_from_slice(&APPLICATION);
    fs::write(out.join("roles.bin"),roles).unwrap();
    // An accepted transition carries the remainders its own numbers imply.
    for o in ops{let r=&o.row;assert_eq!(o.app.aux,r.aux.map(f),"{}: remainders",o.name);}
    // Recovery from the statement alone, as in V47A FIX1: the key of the successor state gives back the reserves, both
    // fee ledgers, the state salt and both reserve notes, and those notes are what the next transition of that market
    // spends. The second phase does the same from the market account, after the program has stored it.
    let mut keys=String::new();
    for o in ops{
        let pool=pool_of(o.market);let public=statement(&o.app);let version=o.row.version+1;let k=pool_key(o.market,version);
        keys.push_str(&format!("{} {} {}\n",MARKETS[o.market].0,version,hex(&to_bytes(&k))));
        let (x,salt,notes)=reopen(&public,k,&pool,o.next_index).unwrap_or_else(||panic!("{}: the checkpoint does not reopen",o.name));
        assert_eq!(x,o.row.new,"{}: reopened state",o.name);assert_eq!(salt,o.app.salt[1]);assert_eq!(notes.len(),2);
        let next=ops.iter().find(|n|n.market==o.market&&n.step==o.step+1);
        if let Some(next)=next{
            for j in 0..2{assert_eq!(notes[j].nullifier,next.inputs[j].nullifier,"{}: reopened reserve note {j} is what {} spends",o.name,next.name);assert_eq!(notes[j].utxo_hash,next.inputs[j].utxo_hash);assert_eq!(notes[j].leaf_index,next.inputs[j].leaf_index);}
            assert_eq!(key_commitment(k),next.app.key[0],"{}: the next transition proves knowledge of this key",o.name);
        }
        for (label,wrong) in [("previous",if version==1{f(0)}else{pool_key(o.market,version-1)}),("next",next_pool_key(k)),("other",k+f(1)),("of another market",pool_key((o.market+1)%3,version))]{
            assert!(reopen(&public,wrong,&pool,o.next_index).is_none(),"{}: the {label} key reopened the checkpoint",o.name);
            assert!(opens(&public,decrypt(&public,wrong),&pool,o.next_index).is_none(),"{}: elements decrypted with the {label} key passed the commitment checks",o.name);
        }
        println!("GHOST V47B CHECKPOINT REOPENED FROM ITS STATEMENT {} version={} reserve_notes=2 next_spends_them={} wrong_keys_refused=4",o.name,version,next.is_some());
    }
    // The stranger's opening can be read with the stranger's key and with no key of the market's own schedule.
    {let o=&plan.stranger;let pool=pool_of(o.market);let public=statement(&o.app);assert!(reopen(&public,stranger_key(),&pool,o.next_index).is_some());assert!(reopen(&public,pool_key(o.market,1),&pool,o.next_index).is_none());}
    fs::write(out.join("pool-keys.txt"),keys).unwrap();
    println!("GHOST V47B WITNESSES EXPORTED markets=3 operations={} valid_but_never_settled=1 deposits={} leaves={} stated_rules=HELD checkpoints_reopened={}",ops.len(),plan.fundings.len(),plan.leaves,ops.len());
}

use mollusk_svm::{Mollusk,program::{loader_keys::{LOADER_V2,LOADER_V3},create_program_account_loader_v2,create_program_account_loader_v3,keyed_account_for_system_program}};
use solana_account::Account;
use solana_instruction::{AccountMeta,Instruction};
use solana_pubkey::Pubkey;
use spr_client::{MerkleContext,MerkleProof,NonInclusionProof,ProverClient,ProverExt,SpendProof,ProofAuthority,TransferInput,ClientError,STATE_TREE_HEIGHT,NULLIFIER_TREE_HEIGHT};
use spr_hasher::Poseidon;
use spr_interface::{SHIELDED_POOL_PROGRAM_ID,pda,instruction::{tag,DepositIxData,InterfaceTransfer,MessageData,instruction_data::transact::{CircuitId,OwnerTag,TransactIxData,TransactProof}},state::{default_tree_fees,discriminator::TREE_ACCOUNT_DISCRIMINATOR,nullifier_tree_params,tree_account_size,STATE_HEIGHT}};
use spr_instruction::instruction::{AssetDeposit,Deposit,DepositAsset,DepositSplAccounts,Transact};
use spr_merkle_tree::{indexed::IndexedMerkleTree,MerkleTree};
use spr_tree::TreeAccount;
use num_bigint::BigUint;
const NOW:i64=1_800_000_000;
const CHUNK:usize=640;
type Accounts=Vec<(Pubkey,Account)>;
fn acct(owner:Pubkey,data:Vec<u8>,lamports:u64)->Account{Account{owner,data,lamports,executable:false,rent_epoch:0}}
fn get<'a>(a:&'a Accounts,k:&Pubkey)->&'a Account{&a.iter().find(|(p,_)|p==k).unwrap().1}
/// An address nobody has funded is an empty system account with no lamports.
fn peek(a:&Accounts,k:&Pubkey)->Account{a.iter().find(|(p,_)|p==k).map(|(_,v)|v.clone()).unwrap_or_default()}
fn token(a:&Account)->u64{assert_eq!(a.data.len(),165);u64::from_le_bytes(a.data[64..72].try_into().unwrap())}
fn total(a:&Accounts)->u128{a.iter().map(|(_,v)|v.lamports as u128).sum()}
fn key(a:&Address)->Pubkey{Pubkey::new_from_array(a.to_bytes())}
fn n64(b:&[u8])->u64{u64::from_le_bytes(b.try_into().unwrap())}
fn wfield(w:&[u8],i:usize)->&[u8]{&w[256+32*i..288+32*i]}
fn num(x:&[u8])->u64{assert!(x[8..].iter().all(|v|*v==0));n64(&x[..8])}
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
/// Both owners' nullifier secrets: each input is completed by the key that reproduces its nullifier. The market
/// address owns its notes with the public zero secret; what protects them is that only the program signs for it.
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
/// Membership of every input in the tree as it is now, and absence of its nullifier from the nullifier tree.
fn spend_proofs(inputs:&[SppProofInputUtxo],st:&MerkleTree<Poseidon>,history:u64,nf:&IndexedMerkleTree<Poseidon,usize>,nf_root:[u8;32])->Vec<SpendProof>{
    let context=MerkleContext{tree_type:0,tree:Address::new_from_array(pda::tree(0).to_bytes())};
    inputs.iter().map(|n|{let i=n.leaf_index as usize;let w=nf.get_non_inclusion_proof(&BigUint::from_bytes_be(&n.nullifier)).unwrap();
        SpendProof{state:MerkleProof{leaf:n.utxo_hash,merkle_context:context.clone(),path:st.get_proof_of_leaf(i,true).unwrap().to_vec(),leaf_index:i as u64,root:st.root(),root_seq:0,root_index:history.try_into().unwrap()},
            nullifier:NonInclusionProof{leaf:n.nullifier,merkle_context:context.clone(),path:w.merkle_proof.to_vec(),low_element:w.leaf_lower_range_value,low_element_index:w.leaf_index as u64,high_element:w.leaf_higher_range_value,high_element_index:0,root:nf_root,root_seq:0,root_index:0}}}).collect()
}
/// The local shielded pool prover: it must hold the pinned proving keys.
fn local_prover()->ProverClient{
    let prover=ProverClient::local();prover.check_proving_keys().expect("pinned local prover keys");prover
}
/// One shielded pool proof, made now, for the tree as it is.
fn prove(prover:&ProverClient,proof_inputs:SppProofInputs,spends:&[SpendProof],authority:&Keys)->TransactIxData{
    prover.prove_transact(proof_inputs,spends,&[],authority).expect("a default-ring proof with the market address as an owner")
}
struct Env{app:Pubkey,spp:Pubkey,tree:Pubkey,token:Pubkey,actors:[Pubkey;4],markets:[Pubkey;3],mints:[Pubkey;3]}
fn at(m:&mut Mollusk,slot:u64){m.warp_to_slot(slot);m.sysvars.clock.unix_timestamp=NOW;}
fn stage_key(e:&Env,market:&Pubkey,actor:&Pubkey,digest:&[u8;32])->Pubkey{Pubkey::find_program_address(&[ST_SEED,market.as_ref(),actor.as_ref(),digest],&e.app).0}
fn stage_accounts(e:&Env,market:&Pubkey,actor:&Pubkey,digest:&[u8;32])->Vec<AccountMeta>{vec![AccountMeta::new_readonly(*market,false),AccountMeta::new(*actor,true),AccountMeta::new(stage_key(e,market,actor,digest),false)]}
fn begin(e:&Env,market:&Pubkey,actor:&Pubkey,digest:&[u8;32],expiry:u64,len:usize)->Instruction{
    let mut data=vec![2];data.extend_from_slice(digest);data.extend_from_slice(&expiry.to_le_bytes());data.extend_from_slice(&u16::try_from(len).unwrap().to_le_bytes());
    let mut accounts=stage_accounts(e,market,actor,digest);accounts.push(AccountMeta::new_readonly(Pubkey::default(),false));Instruction{program_id:e.app,accounts,data}
}
fn write(e:&Env,market:&Pubkey,actor:&Pubkey,digest:&[u8;32],offset:usize,chunk:&[u8])->Instruction{
    let mut data=vec![3];data.extend_from_slice(digest);data.extend_from_slice(&u16::try_from(offset).unwrap().to_le_bytes());data.extend_from_slice(chunk);
    Instruction{program_id:e.app,accounts:stage_accounts(e,market,actor,digest),data}
}
fn cancel(e:&Env,market:&Pubkey,actor:&Pubkey,digest:&[u8;32])->Instruction{let mut data=vec![4];data.extend_from_slice(digest);Instruction{program_id:e.app,accounts:stage_accounts(e,market,actor,digest),data}}
fn digest_of(payload:&[u8])->[u8;32]{Sha256::hash(payload).unwrap()}
/// Stages a payload in full: one `begin`, then one `write` per 640-byte chunk. Returns the world, digest and writes.
fn stage(m:&Mollusk,e:&Env,a:&Accounts,market:&Pubkey,actor:&Pubkey,payload:&[u8],expiry:u64)->(Accounts,[u8;32],usize){
    let digest=digest_of(payload);let mut b=run(m,&begin(e,market,actor,&digest,expiry,payload.len()),a,"stage begin").0;let mut writes=0;
    for (i,chunk) in payload.chunks(CHUNK).enumerate(){b=run(m,&write(e,market,actor,&digest,i*CHUNK,chunk),&b,"stage write").0;writes+=1;}
    (b,digest,writes)
}
/// The format byte 4, the 1408-byte application proof, then the shielded pool transact data.
fn payload(wire:&[u8],spp:&[u8])->Vec<u8>{assert_eq!(wire.len(),1408);let mut p=vec![4u8];p.extend_from_slice(wire);p.extend_from_slice(spp);p}
/// The account list the pinned SDK builds for a transact with these owner signers.
fn sdk_accounts(e:&Env,payer:&Pubkey,owner_signers:Vec<Pubkey>,data:&TransactIxData)->Vec<AccountMeta>{
    let ix=Transact{payer:*payer,input_trees:vec![e.tree],output_tree:e.tree,owner_signers,interface_transfer_accounts:vec![],data:data.clone()}.instruction();
    assert_eq!(ix.program_id,e.spp);assert_eq!(ix.data[0],tag::TRANSACT);ix.accounts
}
/// The transact accounts of an operation, checked position by position against the layout the program hands to the
/// shielded pool: payer, tree, shielded pool, system, tree, nullifier records, owner signers (the market address,
/// then the actor when the actor spends a note too).
fn transact_accounts(e:&Env,market:&Pubkey,actor:&Pubkey,op:u64,name:&str,data:&TransactIxData)->Vec<AccountMeta>{
    let (ni,_)=shape_of(op);let owners=if ni==2{vec![*market]}else{vec![*market,*actor]};
    let metas=sdk_accounts(e,actor,owners.clone(),data);
    let mut want=vec![(*actor,true,true),(e.tree,false,true),(e.spp,false,false),(Pubkey::default(),false,false),(e.tree,false,true)];
    for input in &data.inputs{want.push((pda::nullifier_pda(&e.tree,&input.nullifier_hash).0,false,true));}
    for owner in &owners{want.push((*owner,true,false));}
    assert_eq!(metas.iter().map(|x|(x.pubkey,x.is_signer,x.is_writable)).collect::<Vec<_>>(),want,"{name}: SDK transact layout");assert_eq!(metas.len(),5+ni+owners.len());metas
}
/// `execute`: the market, the transact accounts, the stage. A program address cannot sign a transaction, so the
/// market address is passed unsigned; the program signs for it inside the CPI.
fn execute(e:&Env,market:&Pubkey,actor:&Pubkey,digest:&[u8;32],transact:&[AccountMeta])->Instruction{
    let mut accounts=vec![AccountMeta::new(*market,false)];
    accounts.extend(transact.iter().map(|x|if e.markets.contains(&x.pubkey){AccountMeta::new_readonly(x.pubkey,false)}else{x.clone()}));
    accounts.push(AccountMeta::new(stage_key(e,market,actor,digest),false));
    let mut data=vec![5];data.extend_from_slice(digest);Instruction{program_id:e.app,accounts,data}
}
/// Stages `payload` for `actor` on a copy of the world and returns how `execute` with these accounts is refused.
fn attempt(m:&Mollusk,e:&Env,a:&Accounts,market:&Pubkey,actor:&Pubkey,payload:&[u8],transact:&[AccountMeta],expiry:u64,code:u32)->Result<u64,String>{
    let (b,digest,_)=stage(m,e,a,market,actor,payload,expiry);refuse(m,&execute(e,market,actor,&digest,transact),&b,code)
}
fn tree_state(a:&Accounts,tree:Pubkey)->(u64,u64,[u8;32],[u8;32]){
    let mut b=get(a,&tree).data.clone();let mut t=TreeAccount::from_bytes(&mut b,tree.to_bytes()).unwrap();
    let (n,h,r)={let u=t.utxo_tree();(u.next_index(),u.current_root_index(),u.root())};
    (u64::try_from(n).unwrap(),u64::try_from(h).unwrap(),r,t.get_nullifier_tree_root(0).unwrap())
}
struct Refusals{rows:String,count:usize}
impl Refusals{
    /// `state` says what the refused instruction met: a market label and its version, or the stage of the run.
    fn add(&mut self,name:&str,code:u32,state:&str,slot:u64,result:Result<u64,String>){
        let cu=result.unwrap_or_else(|got|panic!("{name}: expected Custom({code}), got {got}"));assert!(!self.rows.lines().any(|l|l.split('\t').next()==Some(name)),"{name} twice");
        writeln!(self.rows,"{name}\t{code}\t{state}\t{slot}\t{cu}").unwrap();self.count+=1;println!("GHOST V47B REFUSED {name} code={code} at={state} slot={slot}");
    }
}
fn create(e:&Env,market:&Pubkey,creator:&Pubkey,mint:&Pubkey,bps:u16,name:&[u8],symbol:&[u8],link:&[u8])->Instruction{
    let mut data=vec![1];data.extend_from_slice(&bps.to_le_bytes());data.extend_from_slice(&[name.len() as u8,symbol.len() as u8,link.len() as u8]);data.extend_from_slice(name);data.extend_from_slice(symbol);data.extend_from_slice(link);
    Instruction{program_id:e.app,accounts:vec![AccountMeta::new(*market,false),AccountMeta::new(*creator,true),AccountMeta::new(*mint,false),AccountMeta::new_readonly(e.token,false),AccountMeta::new_readonly(Pubkey::default(),false)],data}
}
/// A 32-byte key as the two 16-byte limbs a statement carries it in.
fn limb_bytes(k:&[u8])->[u8;64]{let mut o=[0u8;64];o[..16].copy_from_slice(&k[..16]);o[32..48].copy_from_slice(&k[16..]);o}
/// The market account `create market` must leave.
fn created_image(market:&Pubkey,mint:&Pubkey,creator:&Pubkey,bps:u64,slot:u64,bump:u8,name:&[u8],symbol:&[u8],link:&[u8])->Vec<u8>{
    let mut d=vec![0u8;P_LEN];d[..8].copy_from_slice(b"GLMARKT4");
    d[P_CONFIG..P_CONFIG+64].copy_from_slice(&limb_bytes(market.as_ref()));d[P_CONFIG+64..P_CONFIG+128].copy_from_slice(&limb_bytes(mint.as_ref()));d[P_CONFIG+128..P_CONFIG+192].copy_from_slice(&limb_bytes(&APPLICATION));
    d[P_CONFIG+192..P_CONFIG+200].copy_from_slice(&bps.to_le_bytes());d[P_CONFIG+224..P_CONFIG+288].copy_from_slice(&limb_bytes(creator.as_ref()));d[P_CONFIG+288..P_CONFIG+352].copy_from_slice(&limb_bytes(&PLATFORM));
    d[P_CREATED..P_OPENED].copy_from_slice(&slot.to_le_bytes());d[P_BUMP]=bump;d[P_LENGTHS..P_LENGTHS+3].copy_from_slice(&[name.len() as u8,symbol.len() as u8,link.len() as u8]);
    d[P_NAME..P_NAME+name.len()].copy_from_slice(name);d[P_SYMBOL..P_SYMBOL+symbol.len()].copy_from_slice(symbol);d[P_LINK..P_LINK+link.len()].copy_from_slice(link);d
}
/// The market account an operation must leave: the account before it, with exactly the fields the rule writes.
fn expected_after(before:&[u8],w:&[u8],slot:u64)->Vec<u8>{
    let mut d=before.to_vec();let version=n64(&d[P_VERSION..P_PHASE]);let phase=n64(&d[P_PHASE..P_STATE]);
    d[P_VERSION..P_PHASE].copy_from_slice(&(version+1).to_le_bytes());d[P_PHASE..P_STATE].copy_from_slice(&wfield(w,16)[..8]);d[P_STATE..P_ANCHORS].copy_from_slice(wfield(w,12));
    d[P_ANCHORS..P_KEY].copy_from_slice(&w[256+24*32..256+26*32]);d[P_KEY..P_NONCE].copy_from_slice(wfield(w,28));d[P_NONCE..P_CIPHER].copy_from_slice(wfield(w,26));d[P_CIPHER..P_SLOT].copy_from_slice(&w[256+29*32..256+36*32]);
    d[P_SLOT..P_CREATED].copy_from_slice(&slot.to_le_bytes());if version==0{d[P_OPENED..P_GRADUATED].copy_from_slice(&slot.to_le_bytes());}
    if num(wfield(w,16))!=phase{d[P_GRADUATED..P_BUMP].copy_from_slice(&slot.to_le_bytes());}d
}
/// What the prover returned is the transaction the plan fixed: same notes in and out, the proof shape of the
/// operation, one tree, the root it was proven against, and nothing public.
fn check_proven(proven:&TransactIxData,o:&Op,hash:[u8;32],history:u64){
    let (n_in,n_out)=shape_of(o.row.op);let shape=canonical_shape(n_in,n_out).unwrap();let name=&o.name;
    assert_eq!(proven.private_tx_hash,hash,"{name}: private transaction hash");assert_ne!(proven.proof,TransactProof::zeroed());assert_eq!(proven.expiry_unix_ts,EXPIRY);
    assert!(matches!(proven.circuit,CircuitId::ConfidentialSigner(x,y,3) if usize::from(x)==shape.n_inputs()&&usize::from(y)==shape.n_outputs()),"{name}: unexpected proof rail {:?}",proven.circuit);
    assert_eq!(proven.inputs.len(),n_in);assert_eq!(proven.outputs.len(),n_out);assert!(proven.interface_transfers.is_empty());assert!(proven.messages.is_empty());assert!(proven.data_hash.is_none()&&proven.ring_data_hash.is_none());
    assert_eq!(proven.tree_contexts.len(),1);assert_eq!(u64::from(proven.tree_contexts[0].utxo_tree_root_index),history,"{name}: proven against the newest root");assert_eq!(proven.tree_contexts[0].nullifier_tree_root_index,0);
    for (j,n) in o.inputs.iter().enumerate(){assert_eq!(proven.inputs[j].nullifier_hash,n.nullifier);assert_eq!(proven.inputs[j].tree_index,0);}
    for (j,n) in o.opened.iter().enumerate(){assert_eq!(proven.outputs[j].utxo_hash,n.utxo_hash);}
    assert_eq!(to_bytes(&o.app.anchors[2]),proven.outputs[0].utxo_hash);assert_eq!(to_bytes(&o.app.anchors[3]),proven.outputs[1].utxo_hash);
}

#[test]
fn settled_lifecycle(){
    println!("V47B phase settled_lifecycle");
    let c=PathBuf::from(std::env::var("GHOST_V47B_OUT").unwrap());let fx=c.join("fixtures");let snap=c.join("snapshots");fs::create_dir(&snap).unwrap();
    let p=Parties::new();let plan=plan(&p);let ops=&plan.ops;let pools:Vec<Pool>=(0..3).map(pool_of).collect();
    // The witnesses settled below are the ones the first phase exported and the circuit tool proved.
    for o in ops.iter().chain([&plan.stranger]){assert_eq!(fs::read(fx.join(format!("{}.public.le",o.name))).unwrap(),statement(&o.app),"{}: statement",o.name);}
    let wire_of=|name:&str|{let w=fs::read(fx.join(format!("{name}.instruction.bin"))).unwrap();assert_eq!(w.len(),1408);w};
    // A key holder's copy of the pool keys, one per market and state version (test secrets the first phase wrote).
    let key_file=fs::read_to_string(fx.join("pool-keys.txt")).unwrap();
    let held=|label:&str,version:u64|->Field{let l=key_file.lines().find(|l|{let mut t=l.split(' ');t.next()==Some(label)&&t.next()==Some(version.to_string().as_str())}).unwrap_or_else(||panic!("no key for {label} version {version}"));
        let h=l.split(' ').nth(2).unwrap();let b:Vec<u8>=(0..32).map(|j|u8::from_str_radix(&h[2*j..2*j+2],16).unwrap()).collect();from_bytes(&b.try_into().unwrap()).unwrap()};
    let app=Pubkey::new_from_array(APPLICATION);let spp=Pubkey::new_from_array(SHIELDED_POOL_PROGRAM_ID);let sys=Pubkey::default();let tree=pda::tree(0);let sol=pda::sol_interface();let token_pid=pda::spl_token_program_id();let auth=pda::shielded_pool_cpi_authority();
    let actors:[Pubkey;4]=std::array::from_fn(|i|key(&p.address(i)));let mints=MARKETS.map(|x|Pubkey::new_from_array(x.2));let markets:[Pubkey;3]=std::array::from_fn(|i|key(&pools[i].address));
    let bumps:[u8;3]=std::array::from_fn(|i|{let (k,b)=Pubkey::find_program_address(&[POOL_SEED,mints[i].as_ref()],&app);assert_eq!(k,markets[i]);b});
    let vaults=mints.map(|x|pda::spl_interface(&x));let atas=mints.map(|x|pda::associated_token_address(&actors[0],&x));
    let e=Env{app,spp,tree,token:token_pid,actors,markets,mints};
    // The addresses are the ones the first phase made its witnesses for, and the platform is the one in the program.
    {let mut want=Vec::new();for i in 0..3{want.extend_from_slice(markets[i].as_ref());want.extend_from_slice(mints[i].as_ref());}for k in actors{want.extend_from_slice(k.as_ref());}want.extend_from_slice(&APPLICATION);assert_eq!(fs::read(fx.join("roles.bin")).unwrap(),want,"roles of the first phase");}
    assert_eq!(actors[1].to_bytes(),PLATFORM);assert!(!markets.iter().any(|k|k.to_bytes()==PLATFORM||actors.contains(k)));
    let app_elf=fs::read(c.join("sbf/ghost_atomic_cpi_gate.so")).unwrap();let token_elf=fs::read(c.join("token.so")).unwrap();
    let mut m=Mollusk::default();m.compute_budget.compute_unit_limit=1_400_000;at(&mut m,SCHEDULE[0].0);
    m.add_program_with_loader_and_elf(&spp,&LOADER_V3,&fs::read(c.join("spp.so")).unwrap());m.add_program_with_loader_and_elf(&token_pid,&LOADER_V2,&token_elf);m.add_program_with_loader_and_elf(&app,&LOADER_V3,&app_elf);
    let rent=|n:usize|m.sysvars.rent.minimum_balance(n);let (rent0,nf_rent,market_rent,stage_rent,tree_rent)=(rent(0),rent(11),rent(P_LEN),rent(116+4096),rent(tree_account_size()));let fee=default_tree_fees().fee_per_tree;
    let mut data=vec![0;tree_account_size()];let mut st=MerkleTree::<Poseidon>::new(STATE_TREE_HEIGHT,0);
    let nf_root={let mut t=TreeAccount::init(&mut data,TREE_ACCOUNT_DISCRIMINATOR,STATE_HEIGHT as u8,tree.to_bytes(),0,nullifier_tree_params(),default_tree_fees()).unwrap();assert_eq!(t.utxo_tree().root(),st.root());t.get_nullifier_tree_root(0).unwrap()};
    let nf=IndexedMerkleTree::<Poseidon,usize>::new_with_next_value(NULLIFIER_TREE_HEIGHT,0,BigUint::parse_bytes(BN254_MODULUS_DEC.as_bytes(),10).unwrap()-1u32).unwrap();assert_eq!(nf.root(),nf_root);
    const WALLET:u64=200_000_000_000;const PREFUNDED:u64=1_000;
    let mut a:Accounts=vec![(tree,acct(spp,data,tree_rent+10_000_000_000)),(spp,create_program_account_loader_v3(&spp)),keyed_account_for_system_program(),(sol,acct(sys,vec![],rent0)),(auth,acct(sys,vec![],rent0)),
        (token_pid,create_program_account_loader_v2(&token_elf)),(app,create_program_account_loader_v3(&app))];
    for k in actors{a.push((k,acct(sys,vec![],WALLET)));}
    {let (mint_rent,token_rent)=(rent(82),rent(165));for i in 0..3{a.push((mints[i],acct(token_pid,vec![0;82],mint_rent)));a.push((vaults[i],acct(token_pid,vec![0;165],token_rent)));a.push((atas[i],acct(token_pid,vec![0;165],token_rent)));}}
    // The addresses of markets, stages and nullifier records start as what they are on a ledger: nothing at all.
    // Except one: somebody sent lamports to the address of the third market beforehand. That must not stop its creation.
    a.push((markets[2],acct(sys,vec![],PREFUNDED)));
    assert_eq!(a.iter().map(|(k,_)|*k).collect::<HashSet<_>>().len(),a.len());
    let rw=|k|AccountMeta::new(k,false);let ro=|k|AccountMeta::new_readonly(k,false);let tx=|accounts,data|Instruction{program_id:token_pid,accounts,data};
    let prover=local_prover();
    let mut refusals=Refusals{rows:String::new(),count:0};
    let flip=|bytes:&[u8],byte:usize|{let mut v=bytes.to_vec();v[byte]^=1;v};
    let set=|w:&[u8],i:usize,x:u64|{let mut v=w.to_vec();v[256+32*i..264+32*i].copy_from_slice(&x.to_le_bytes());v};
    let bump=|w:&[u8],i:usize|set(w,i,num(wfield(w,i))+1);
    // The statement with another actor in the place of the one it was proven for.
    let owned=|w:&[u8],k:&Pubkey|{let mut v=w.to_vec();v[256+13*32..256+15*32].copy_from_slice(&limb_bytes(k.as_ref()));v};
    let mut leaves_expected=0u64;let mut history_expected=0u64;let mut all_leaves:Vec<[u8;32]>=Vec::new();let mut queue=Vec::new();
    let mut done:Vec<Option<(Vec<u8>,Vec<AccountMeta>)>>=(0..ops.len()).map(|_|None).collect();
    let mut op_rows=String::new();let mut lamport_rows=String::new();let mut record_rows=String::new();let mut layout_rows=String::new();let mut deposit_rows=String::new();let mut created_rows=String::new();let mut leaf_rows=String::new();
    let funded=actors.map(|k|get(&a,&k).lamports);

    // ---------- before any market exists ----------
    for t in [0u8,6,7,8,9,10,12,255]{refusals.add(&format!("unknown_instruction_{t}"),7200,"nothing",70,refuse(&m,&Instruction{program_id:app,accounts:vec![AccountMeta::new(markets[0],false),AccountMeta::new(actors[0],true)],data:vec![t]},&a,7200));}
    refusals.add("instruction_without_data",7200,"nothing",70,refuse(&m,&Instruction{program_id:app,accounts:vec![AccountMeta::new(markets[0],false),AccountMeta::new(actors[0],true)],data:vec![]},&a,7200));
    // Nothing can be staged for an address that is not a market of this program.
    refusals.add("stage_for_a_market_that_does_not_exist",7221,"nothing",70,refuse(&m,&begin(&e,&markets[0],&actors[0],&[7;32],102,3000),&a,7221));

    for ((slot,ev),index) in SCHEDULE.iter().zip(&plan.order){
        let slot=*slot;at(&mut m,slot);
        match *ev{
            Ev::Create(mk)=>{
                let (label,bps,_,name,symbol,link)=MARKETS[mk];let (market,mint,creator)=(markets[mk],mints[mk],actors[0]);let funding=&plan.fundings[*index];let state=format!("{label}@creation");
                // The token: six decimals, the whole supply minted to the creator, who still holds the mint authority.
                let mut d=vec![20,6];d.extend_from_slice(creator.as_ref());d.push(0);a=run(&m,&tx(vec![rw(mint)],d),&a,"initialize_mint").0;
                for (k,owner) in [(vaults[mk],auth),(atas[mk],creator)]{let mut d=vec![18];d.extend_from_slice(owner.as_ref());a=run(&m,&tx(vec![rw(k),ro(mint)],d),&a,"initialize_token_account").0;}
                let mut d=vec![7];d.extend_from_slice(&SUPPLY.to_le_bytes());a=run(&m,&tx(vec![rw(mint),rw(atas[mk]),AccountMeta::new_readonly(creator,true)],d),&a,"mint_the_supply").0;
                let good=create(&e,&market,&creator,&mint,bps as u16,name.as_bytes(),symbol.as_bytes(),link.as_bytes());
                if mk==0{
                    // ---------- what a creation must be ----------
                    let made=|bps:u16,name:&[u8],symbol:&[u8],link:&[u8]|create(&e,&market,&creator,&mint,bps,name,symbol,link);let (n,s,l)=(name.as_bytes(),symbol.as_bytes(),link.as_bytes());
                    let mut no=|what:&str,code:u32,ix:&Instruction,world:&Accounts|refusals.add(&format!("create_{what}"),code,&state,slot,refuse(&m,ix,world,code));
                    for t in [0u16,100,250,299,301,500,10_000]{no(&format!("with_a_fee_of_{t}_basis_points"),7230,&made(t,n,s,l),&a);}
                    no("without_a_name",7230,&made(300,b"",s,l),&a);no("with_a_name_of_33_bytes",7230,&made(300,&[b'a';33],s,l),&a);
                    no("without_a_symbol",7230,&made(300,n,b"",l),&a);no("with_a_symbol_of_11_bytes",7230,&made(300,n,&[b'A';11],l),&a);no("with_a_link_of_201_bytes",7230,&made(300,n,s,&[b'a';201]),&a);
                    no("with_a_name_that_is_not_text",7230,&made(300,&[0xff,0xfe,0x41],s,l),&a);no("with_a_line_break_in_the_name",7230,&made(300,b"two\nlines",s,l),&a);no("with_a_delete_character_in_the_name",7230,&made(300,b"de\x7flete",s,l),&a);
                    no("with_a_control_character_above_ascii_in_the_name",7230,&made(300,"next\u{85}line".as_bytes(),s,l),&a);
                    // A symbol is capital letters and digits, as on the launch form.
                    no("with_small_letters_in_the_symbol",7230,&made(300,n,b"syn3",l),&a);no("with_a_space_in_the_symbol",7230,&made(300,n,b"SY N",l),&a);no("with_a_dollar_sign_in_the_symbol",7230,&made(300,n,b"$SYN",l),&a);
                    no("with_a_letter_above_ascii_in_the_symbol",7230,&made(300,n,"SYN\u{c9}".as_bytes(),l),&a);
                    no("with_a_link_that_is_not_text",7230,&made(300,n,s,&[b'h',0x80]),&a);no("with_a_control_character_in_the_link",7230,&made(300,n,s,b"https://example.invalid/\x00"),&a);
                    {let mut ix=good.clone();ix.data.push(b'x');no("with_a_byte_after_the_link",7230,&ix,&a);let mut ix=good.clone();ix.data.pop();no("with_a_byte_missing",7230,&ix,&a);let mut ix=good.clone();ix.data.truncate(5);no("with_no_lengths",7230,&ix,&a);}
                    {let mut ix=good.clone();ix.accounts[1].is_signer=false;no("without_the_creators_signature",7231,&ix,&a);}
                    {let mut ix=good.clone();ix.accounts[3].pubkey=spp;no("with_another_token_program",7231,&ix,&a);}
                    {let mut ix=good.clone();ix.accounts[2].is_writable=false;no("with_a_mint_that_cannot_be_written",7231,&ix,&a);}
                    {let mut ix=good.clone();ix.accounts.pop();no("with_an_account_missing",7230,&ix,&a);}
                    // The market of a mint is at one address only.
                    {let mut ix=good.clone();ix.accounts[0].pubkey=markets[1];no("at_the_address_of_another_mint",7234,&ix,&a);}
                    {let mut ix=good.clone();ix.accounts[0].is_signer=true;no("with_the_market_address_marked_as_signer",7234,&ix,&a);}
                    // Somebody who cannot mint cannot register the market: not a stranger, and not the platform.
                    for (who,r) in [("a_trader",2),("the_platform",1)]{no(&format!("by_{who}_who_cannot_mint"),7233,&create(&e,&market,&actors[r],&mint,300,n,s,l),&a);}
                    // The mint must be exactly the launch profile's: the classic token program, six decimals, the whole
                    // supply, nobody able to freeze. Each world below differs from the real one in one field of the mint.
                    let with_mint=|f:&dyn Fn(&mut Account)|{let mut b=a.clone();f(&mut b.iter_mut().find(|(k,_)|*k==mint).unwrap().1);b};
                    no("with_one_unit_less_than_the_supply",7232,&good,&with_mint(&|x|x.data[36..44].copy_from_slice(&(SUPPLY-1).to_le_bytes())));
                    no("with_one_unit_more_than_the_supply",7232,&good,&with_mint(&|x|x.data[36..44].copy_from_slice(&(SUPPLY+1).to_le_bytes())));
                    no("with_five_decimals",7232,&good,&with_mint(&|x|x.data[44]=5));no("with_nine_decimals",7232,&good,&with_mint(&|x|x.data[44]=9));
                    no("with_a_freeze_authority",7232,&good,&with_mint(&|x|{x.data[46]=1;x.data[50..82].copy_from_slice(creator.as_ref());}));
                    no("with_a_mint_that_is_not_initialized",7232,&good,&with_mint(&|x|x.data[45]=0));
                    no("with_a_mint_of_another_program",7232,&good,&with_mint(&|x|x.owner=app));
                    no("with_a_mint_account_of_another_size",7232,&good,&with_mint(&|x|x.data.push(0)));
                    // The authority must still be there to be given up: a mint whose authority is gone was not launched here.
                    no("after_the_mint_authority_was_given_up",7233,&good,&run(&m,&tx(vec![rw(mint),AccountMeta::new_readonly(creator,true)],vec![6,0,0]),&a,"set_authority").0);
                    no("with_the_mint_authority_of_somebody_else",7233,&good,&with_mint(&|x|x.data[4..36].copy_from_slice(actors[2].as_ref())));
                }
                let before=a.clone();let (after,cu)=run(&m,&good,&a,"create market");a=after;
                let d=get(&a,&market).data.clone();let image=created_image(&market,&mint,&creator,bps,slot,bumps[mk],name.as_bytes(),symbol.as_bytes(),link.as_bytes());
                assert_eq!(get(&a,&market).owner,app);assert_eq!(d,image,"{label}: the market account as created");
                // The config the program wrote is the config every proof of this market carries.
                let open=ops.iter().find(|o|o.market==mk&&o.step==0).unwrap();assert_eq!(&d[P_CONFIG..P_VERSION],&statement(&open.app)[..352],"{label}: the stored config is the one in the statements");
                // The mint authority is gone for good, and nothing else of the mint changed.
                let (was,is)=(&get(&before,&mint).data,&get(&a,&mint).data);assert_eq!((&was[..4],&is[..4]),(&[1u8,0,0,0][..],&[0u8;4][..]),"{label}: the mint authority was not given up");assert_eq!(&was[4..],&is[4..],"{label}: something else of the mint changed");assert_eq!(n64(&is[36..44]),SUPPLY);
                // The creator paid the rent the address did not have yet; nothing else moved.
                let had=peek(&before,&market).lamports;assert_eq!(had,if mk==2{PREFUNDED}else{0});let paid=get(&before,&creator).lamports-get(&a,&creator).lamports;assert_eq!(paid,market_rent-had);assert_eq!(get(&a,&market).lamports,market_rent);
                for (k,v) in &a{assert!([market,creator,mint].contains(k)||peek(&before,k)==*v,"{label}: creation changed {k}");}
                fs::write(snap.join(format!("created-{label}.market.bin")),&d).unwrap();
                writeln!(created_rows,"{label}\t{slot}\t{}\t{}\t{}\t{bps}\t{}\t{}\t{}\t{}\t{had}\t{paid}\t{cu}",hex(market.as_ref()),hex(mint.as_ref()),hex(creator.as_ref()),bumps[mk],hex(name.as_bytes()),hex(symbol.as_bytes()),hex(link.as_bytes())).unwrap();
                println!("GHOST V47B MARKET CREATED {label} fee_bps={bps} slot={slot} account_bytes={} rent_paid_by_creator={paid} mint_authority=given_up compute_units={cu}",d.len());
                refusals.add(&format!("create_{label}_twice"),7234,&format!("{label}@0"),slot,refuse(&m,&good,&a,7234));
                // The creator deposits the whole supply and one lamport for the market address: one instruction, two notes.
                let address=&pools[mk].party.address;let entry=|asset:DepositAsset,amount:u64|AssetDeposit{asset,view_tag:address.confidential_view_tag().unwrap(),owner:address.owner_hash().unwrap(),amount,memo:None};
                let ix=Deposit{tree,depositor:creator,deposits:vec![entry(DepositAsset::Spl(DepositSplAccounts{mint,user_token:atas[mk],token_program:token_pid}),SUPPLY),entry(DepositAsset::Sol,DUST)]}.instruction().unwrap();
                assert_eq!(ix.program_id,spp);assert_eq!(ix.data[0],tag::DEPOSIT);assert_eq!(ix.accounts.iter().filter(|x|x.is_signer).map(|x|x.pubkey).collect::<Vec<_>>(),vec![creator]);assert!(!ix.accounts.iter().any(|x|x.pubkey==market),"the market address takes no part in a deposit for it");
                let before=a.clone();a=run(&m,&ix,&a,"creation deposit").0;
                assert_eq!(token(get(&a,&vaults[mk])),SUPPLY);assert_eq!(token(get(&a,&atas[mk])),0);assert_eq!(get(&a,&sol).lamports-get(&before,&sol).lamports,DUST);
                for n in &funding.notes{assert_eq!(n.leaf_index,leaves_expected);st.append(&n.utxo_hash).unwrap();all_leaves.push(n.utxo_hash);writeln!(leaf_rows,"{leaves_expected}\t{slot}\tcreation_of_{label}\t{}",hex(&n.utxo_hash)).unwrap();leaves_expected+=1;}history_expected+=1;
                let (leaves,history,root,root_nf)=tree_state(&a,tree);assert_eq!((leaves,history,root,root_nf),(leaves_expected,history_expected,st.root(),nf_root),"{label}: the creation deposit made exactly the two planned notes");
                let paid=get(&before,&creator).lamports-get(&a,&creator).lamports;let to_tree=get(&a,&tree).lamports-get(&before,&tree).lamports;assert_eq!((paid,to_tree),(DUST,0),"{label}: a deposit costs what it deposits");
                writeln!(deposit_rows,"{slot}\tcreation_of_{label}\t0\t{SUPPLY}\t{DUST}\t{paid}\t{to_tree}\t{leaves}\t{history}\t{}",hex(&root)).unwrap();
                fs::write(snap.join(format!("{slot}-create-{label}.tree.bin")),&get(&a,&tree).data).unwrap();
                println!("GHOST V47B CREATION DEPOSITED {label} supply_in_the_vault={SUPPLY} lamports={DUST} leaves={leaves} history={history}");
            }
            Ev::Fund(mk,k)=>{
                let funding=&plan.fundings[*index];assert_eq!((funding.market,funding.step),(mk,Some(k)));let role=funding.role;let n=&funding.notes[0];let address=p.actors[role].shielded_address().unwrap();let what=format!("payment_for_{}_{}",MARKETS[mk].0,market_steps(mk)[k].name);
                let ix=Deposit{tree,depositor:actors[role],deposits:vec![AssetDeposit{asset:DepositAsset::Sol,view_tag:address.confidential_view_tag().unwrap(),owner:address.owner_hash().unwrap(),amount:n.utxo.amount,memo:None}]}.instruction().unwrap();
                assert_eq!(DepositIxData::deserialize(&ix.data[1..]).unwrap().deposits[0].amount,n.utxo.amount);assert_eq!(ix.accounts.iter().filter(|x|x.is_signer).map(|x|x.pubkey).collect::<Vec<_>>(),vec![actors[role]]);
                let before=a.clone();a=run(&m,&ix,&a,"payment deposit").0;assert_eq!(get(&a,&sol).lamports-get(&before,&sol).lamports,n.utxo.amount);
                assert_eq!(n.leaf_index,leaves_expected);st.append(&n.utxo_hash).unwrap();all_leaves.push(n.utxo_hash);writeln!(leaf_rows,"{leaves_expected}\t{slot}\t{what}\t{}",hex(&n.utxo_hash)).unwrap();leaves_expected+=1;history_expected+=1;
                let (leaves,history,root,root_nf)=tree_state(&a,tree);assert_eq!((leaves,history,root,root_nf),(leaves_expected,history_expected,st.root(),nf_root),"{what}: the deposit made exactly the planned note");
                let paid=get(&before,&actors[role]).lamports-get(&a,&actors[role]).lamports;let to_tree=get(&a,&tree).lamports-get(&before,&tree).lamports;assert_eq!((paid,to_tree),(n.utxo.amount,0),"{what}: a deposit costs what it deposits");
                writeln!(deposit_rows,"{slot}\t{what}\t{role}\t0\t{}\t{paid}\t{to_tree}\t{leaves}\t{history}\t{}",n.utxo.amount,hex(&root)).unwrap();
                fs::write(snap.join(format!("{slot}-fund-{}.tree.bin",MARKETS[mk].0)),&get(&a,&tree).data).unwrap();
                println!("GHOST V47B PAYMENT DEPOSITED {what} by={} lamports={} leaf={} history={history}",ROLES[role],n.utxo.amount,n.leaf_index);
            }
            Ev::Run(mk,k)=>{
                let i=*index;let o=&ops[i];assert_eq!((o.market,o.step,o.slot),(mk,k,slot));let name=o.name.as_str();let label=MARKETS[mk].0;let pool=&pools[mk];let market=markets[mk];let who=o.row.who;let actor=actors[who];let op=o.row.op;
                let (ni,no)=shape_of(op);let ns=if ni==2{1}else{2};let version=o.row.version;let state=format!("{label}@{version}");
                // The shielded pool proof is made now: membership in the tree as it stands, for the transaction the
                // application proof names.
                let (leaves,history,_,_)=tree_state(&a,tree);assert_eq!((leaves,history,o.next_index),(leaves_expected,history_expected,leaves_expected));
                let (proof_inputs,opened,hash,_)=transaction(&o.row,&o.inputs,&p,pool,o.seed,o.next_index);assert_eq!(hash,to_bytes(&o.app.anchors[4]));for (x,y) in opened.iter().zip(&o.opened){assert_eq!(x.utxo_hash,y.utxo_hash);}
                for n in &o.inputs{assert_eq!(all_leaves[n.leaf_index as usize],n.utxo_hash,"{name}: an input is the leaf the plan says");}
                let party=p.party(who);let authority=Keys{pool:&pool.party.key,actor:&party.key};
                let proven=prove(&prover,proof_inputs,&spend_proofs(&o.inputs,&st,history,&nf,nf_root),&authority);check_proven(&proven,o,hash,history);
                let spp_bytes=proven.serialize().unwrap();assert_eq!(TransactIxData::deserialize(&spp_bytes).unwrap().serialize().unwrap(),spp_bytes,"{name}: canonical transact data");
                let w=wire_of(name);assert_eq!(&w[256..],&statement(&o.app)[..],"{name}: the application proof is for this statement");
                assert_eq!((num(wfield(&w,17)),num(wfield(&w,18)),num(wfield(&w,19)),num(wfield(&w,20))),(op,version,slot,slot+32),"{name}: operation, version and window");assert_eq!(&w[256+13*32..256+15*32],&limb_bytes(actor.as_ref())[..],"{name}: actor");
                let pay=payload(&w,&spp_bytes);let metas=transact_accounts(&e,&market,&actor,op,name,&proven);
                println!("GHOST V47B SHIELDED POOL PROOF MADE {name} rail=ConfidentialSigner inputs={ni} outputs={no} owner_signers={ns} history={history} bytes={}",spp_bytes.len());
                let reserialize=|f:&dyn Fn(&mut TransactIxData)|{let mut t=proven.clone();f(&mut t);let b=t.serialize().unwrap();assert_ne!(b,spp_bytes);b};
                if (mk,k)==(0,0){
                    // ---------- the market exists and was never opened ----------
                    {let mut no=|m:&Mollusk,what:&str,code:u32,pl:&[u8]|refusals.add(what,code,&state,slot,attempt(m,&e,&a,&market,&actor,pl,&metas,slot+32,code));
                    // Nothing but an opening is accepted, whatever the statement says about itself.
                    for (x,what) in [(1u64,"a_buy"),(2,"a_sell"),(3,"a_claim_of_the_platform"),(4,"a_claim_of_the_creator")]{no(&m,&format!("unopened_market_given_{what}"),7204,&payload(&set(&w,17,x),&spp_bytes));}
                    no(&m,"open_unknown_operation",7206,&payload(&set(&w,17,5),&spp_bytes));
                    // The statement must be about this market: its address, mint, application, fee, creator and platform.
                    no(&m,"open_other_market_address",7202,&payload(&flip(&w,256),&spp_bytes));no(&m,"open_other_mint",7202,&payload(&flip(&w,256+32*2),&spp_bytes));no(&m,"open_other_application",7202,&payload(&flip(&w,256+32*4),&spp_bytes));
                    for t in [200u64,400]{no(&m,&format!("open_with_the_fee_of_tier_{t}"),7202,&payload(&set(&w,6,t),&spp_bytes));}
                    no(&m,"open_other_creator",7202,&payload(&flip(&w,256+32*7),&spp_bytes));no(&m,"open_other_platform",7202,&payload(&flip(&w,256+32*9),&spp_bytes));
                    no(&m,"open_at_version_one",7205,&payload(&set(&w,18,1),&spp_bytes));no(&m,"open_from_the_pool_phase",7205,&payload(&set(&w,15,1),&spp_bytes));
                    no(&m,"open_into_the_pool_phase",7208,&payload(&set(&w,16,1),&spp_bytes));no(&m,"open_into_a_phase_that_does_not_exist",7206,&payload(&set(&w,16,2),&spp_bytes));
                    // An opening has no prior pool key.
                    no(&m,"open_with_a_prior_key_commitment",7214,&payload(&flip(&w,256+32*27),&spp_bytes));
                    no(&m,"open_tampered_proof",7208,&payload(&flip(&w,40),&spp_bytes));no(&m,"open_window_too_wide",7206,&payload(&bump(&w,20),&spp_bytes));}
                    // Only the creator opens: the statement must name the creator, and the one it names must sign.
                    for (them,r) in [("the_platform",1usize),("a_trader",2)]{
                        let other=actors[r];let t=transact_accounts(&e,&market,&other,op,name,&proven);
                        refusals.add(&format!("open_statement_naming_{them}"),7207,&state,slot,attempt(&m,&e,&a,&market,&other,&payload(&owned(&w,&other),&spp_bytes),&t,slot+32,7207));
                        refusals.add(&format!("open_signed_by_{them}"),7203,&state,slot,attempt(&m,&e,&a,&market,&other,&pay,&t,slot+32,7203));
                    }
                    at(&mut m,slot-1);refusals.add("open_before_window",7206,&state,slot-1,attempt(&m,&e,&a,&market,&actor,&pay,&metas,slot+31,7206));
                    at(&mut m,slot+33);refusals.add("open_after_window",7206,&state,slot+33,attempt(&m,&e,&a,&market,&actor,&pay,&metas,slot+65,7206));
                }
                if (mk,k)==(0,1){
                    // ---------- an open market; the next valid operation is trader_a's buy ----------
                    {let mut no=|m:&Mollusk,what:&str,code:u32,pl:&[u8],t:&[AccountMeta]|refusals.add(what,code,&state,slot,attempt(m,&e,&a,&market,&actor,pl,t,slot+32,code));
                    no(&m,"buy_tampered_proof",7208,&payload(&flip(&w,200),&spp_bytes),&metas);
                    no(&m,"buy_window_too_wide",7206,&payload(&bump(&w,20),&spp_bytes),&metas);no(&m,"buy_unknown_operation",7206,&payload(&set(&w,17,5),&spp_bytes),&metas);
                    no(&m,"buy_into_a_phase_that_does_not_exist",7206,&payload(&set(&w,16,2),&spp_bytes),&metas);
                    // An open market is not opened again.
                    no(&m,"opened_market_given_an_opening",7220,&payload(&set(&w,17,0),&spp_bytes),&metas);
                    no(&m,"buy_with_the_fee_of_tier_200",7202,&payload(&set(&w,6,200),&spp_bytes),&metas);
                    // Each stored value the statement must equal, changed one at a time.
                    no(&m,"buy_version_changed",7205,&payload(&bump(&w,18),&spp_bytes),&metas);no(&m,"buy_prior_state_changed",7205,&payload(&flip(&w,256+32*11),&spp_bytes),&metas);
                    no(&m,"buy_prior_base_anchor_changed",7205,&payload(&flip(&w,256+32*22),&spp_bytes),&metas);no(&m,"buy_prior_quote_anchor_changed",7205,&payload(&flip(&w,256+32*23),&spp_bytes),&metas);
                    no(&m,"buy_from_the_pool_phase",7205,&payload(&set(&w,15,1),&spp_bytes),&metas);
                    // The prior key commitment is stored state: a statement that names another one is refused before the proof.
                    no(&m,"buy_prior_key_commitment_changed",7214,&payload(&flip(&w,256+32*27),&spp_bytes),&metas);
                    // Everything else in the statement is held by the proof: the operation, the successor, the phase after,
                    // the intent, the new reserve notes, the transaction, the next key commitment and every ciphertext element.
                    no(&m,"buy_statement_that_is_a_sell",7208,&payload(&set(&w,17,2),&spp_bytes),&metas);no(&m,"buy_successor_changed",7208,&payload(&flip(&w,256+32*12),&spp_bytes),&metas);
                    no(&m,"buy_claiming_a_graduation",7208,&payload(&set(&w,16,1),&spp_bytes),&metas);no(&m,"buy_intent_changed",7208,&payload(&flip(&w,256+32*21),&spp_bytes),&metas);
                    no(&m,"buy_new_base_anchor_changed",7208,&payload(&flip(&w,256+32*24),&spp_bytes),&metas);no(&m,"buy_new_quote_anchor_changed",7208,&payload(&flip(&w,256+32*25),&spp_bytes),&metas);
                    no(&m,"buy_private_transaction_hash_changed",7208,&payload(&flip(&w,256+32*26),&spp_bytes),&metas);no(&m,"buy_next_key_commitment_changed",7208,&payload(&flip(&w,256+32*28),&spp_bytes),&metas);
                    for j in 0..7{no(&m,&format!("buy_ciphertext_element_{j}_changed"),7208,&payload(&flip(&w,256+32*(29+j)),&spp_bytes),&metas);}
                    // Only format byte 4 is accepted: not a byte of an earlier revision.
                    for b in [0u8,1,2,3,5]{let mut old=pay.clone();old[0]=b;no(&m,&format!("buy_payload_format_{b}"),7225,&old,&metas);}
                    // The transact data must be the transaction the proof names, and nothing more.
                    no(&m,"buy_transact_hash_changed",7211,&payload(&w,&reserialize(&|t|t.private_tx_hash[31]^=1)),&metas);
                    no(&m,"buy_reserve_outputs_swapped",7211,&payload(&w,&reserialize(&|t|t.outputs.swap(0,1))),&metas);
                    no(&m,"buy_public_withdrawal_smuggled",7211,&payload(&w,&reserialize(&|t|t.interface_transfers.push(InterfaceTransfer::SolWithdrawal{amount:1}))),&metas);
                    no(&m,"buy_data_hash_set",7211,&payload(&w,&reserialize(&|t|t.data_hash=Some([1;32]))),&metas);
                    no(&m,"buy_message_smuggled",7211,&payload(&w,&reserialize(&|t|t.messages.push(MessageData{view_tag:[7;32],data:vec![1,2,3]}))),&metas);
                    no(&m,"buy_ring_data_hash_set",7211,&payload(&w,&reserialize(&|t|t.ring_data_hash=Some([1;32]))),&metas);
                    no(&m,"buy_output_dropped",7211,&payload(&w,&reserialize(&|t|{t.outputs.pop();})),&metas);no(&m,"buy_input_dropped",7211,&payload(&w,&reserialize(&|t|{t.inputs.pop();})),&metas);
                    no(&m,"buy_duplicate_nullifier",7211,&payload(&w,&reserialize(&|t|t.inputs[1].nullifier_hash=t.inputs[0].nullifier_hash)),&metas);
                    no(&m,"buy_nullifier_of_zero",7211,&payload(&w,&reserialize(&|t|t.inputs[2].nullifier_hash=[0;32])),&metas);
                    // The two new reserve notes are the ones the statement anchors, each of them; the third output is the
                    // actor's, and the shielded pool's own proof holds it.
                    no(&m,"buy_first_reserve_output_changed",7211,&payload(&w,&reserialize(&|t|t.outputs[0].utxo_hash[31]^=1)),&metas);
                    no(&m,"buy_second_reserve_output_changed",7211,&payload(&w,&reserialize(&|t|t.outputs[1].utxo_hash[31]^=1)),&metas);
                    no(&m,"buy_actor_output_changed",7008,&payload(&w,&reserialize(&|t|t.outputs[2].utxo_hash[31]^=1)),&metas);
                    no(&m,"buy_actor_output_of_zero",7211,&payload(&w,&reserialize(&|t|t.outputs[2].utxo_hash=[0;32])),&metas);
                    no(&m,"buy_actor_output_repeats_a_reserve_note",7211,&payload(&w,&reserialize(&|t|t.outputs[2].utxo_hash=t.outputs[0].utxo_hash)),&metas);
                    no(&m,"buy_second_tree_context",7211,&payload(&w,&reserialize(&|t|{let c=t.tree_contexts[0].clone();t.tree_contexts.push(c);})),&metas);
                    no(&m,"buy_input_tree_index_changed",7211,&payload(&w,&reserialize(&|t|t.inputs[0].tree_index=1)),&metas);
                    no(&m,"buy_proof_shape_of_an_opening",7211,&payload(&w,&reserialize(&|t|t.circuit=CircuitId::ConfidentialSigner(2,2,3))),&metas);
                    no(&m,"buy_custom_ring_rail",7211,&payload(&w,&reserialize(&|t|t.circuit=CircuitId::ConfidentialRingEddsa(3,4,3))),&metas);
                    // The application statement does not carry the expiry; the shielded pool's own proof does.
                    no(&m,"buy_expiry_changed",7008,&payload(&w,&reserialize(&|t|t.expiry_unix_ts+=1)),&metas);
                    // The accounts handed to the shielded pool are fixed by position.
                    let mut extra=metas.clone();extra.push(AccountMeta::new_readonly(sol,false));no(&m,"buy_extra_account",7212,&pay,&extra);
                    let mut swapped=metas.clone();let n=swapped.len();swapped.swap(n-2,n-1);no(&m,"buy_owner_signers_swapped",7212,&pay,&swapped);
                    let mut other=metas.clone();other[1].pubkey=Pubkey::new_from_array([202;32]);other[4].pubkey=other[1].pubkey;no(&m,"buy_foreign_tree",7212,&pay,&other);
                    let mut other=metas.clone();other[4].pubkey=Pubkey::new_from_array([202;32]);no(&m,"buy_second_tree_differs",7212,&pay,&other);
                    let mut other=metas.clone();other[2].pubkey=token_pid;no(&m,"buy_foreign_shielded_pool_program",7212,&pay,&other);
                    let mut other=metas.clone();other[3].pubkey=token_pid;no(&m,"buy_foreign_system_program",7201,&pay,&other);
                    let mut other=metas.clone();other[1].is_writable=false;other[4].is_writable=false;no(&m,"buy_tree_not_writable",7212,&pay,&other);
                    let mut other=metas.clone();other[8].pubkey=markets[1];no(&m,"buy_first_owner_signer_is_another_market",7212,&pay,&other);
                    let mut other=metas.clone();other[9].pubkey=actors[3];no(&m,"buy_second_owner_signer_is_another_wallet",7212,&pay,&other);
                    let mut other=metas.clone();other[5].pubkey=market;no(&m,"buy_record_is_the_market_itself",7212,&pay,&other);
                    let mut other=metas.clone();other[5].pubkey=tree;no(&m,"buy_record_is_the_tree",7212,&pay,&other);
                    let mut other=metas.clone();other[5].pubkey=markets[1];no(&m,"buy_record_is_another_market",7212,&pay,&other);
                    let mut other=metas.clone();other[5].pubkey=actors[3];no(&m,"buy_record_is_a_wallet",7046,&pay,&other);
                    let mut other=metas.clone();other[6].is_writable=false;no(&m,"buy_record_not_writable",7212,&pay,&other);
                    let mut other=metas.clone();other[7].is_signer=true;no(&m,"buy_record_marked_signer",7212,&pay,&other);
                    let mut other=metas.clone();other[6].pubkey=other[5].pubkey;no(&m,"buy_duplicate_nullifier_record",7212,&pay,&other);
                    let mut foreign=metas.clone();foreign[5].pubkey=Pubkey::new_from_array([201;32]);no(&m,"buy_foreign_nullifier_record",7046,&pay,&foreign);}
                    // The tree is the shielded pool's first tree, and an account of the shielded pool: not its second tree, and
                    // not the first tree's address in other hands.
                    {let tree1=pda::tree(1);let mut d1=vec![0;tree_account_size()];TreeAccount::init(&mut d1,TREE_ACCOUNT_DISCRIMINATOR,STATE_HEIGHT as u8,tree1.to_bytes(),1,nullifier_tree_params(),default_tree_fees()).unwrap();
                        let mut b=a.clone();b.push((tree1,acct(spp,d1,tree_rent)));let mut other=metas.clone();other[1].pubkey=tree1;other[4].pubkey=tree1;
                        refusals.add("buy_second_tree_of_the_shielded_pool",7212,&state,slot,attempt(&m,&e,&b,&market,&actor,&pay,&other,slot+32,7212));
                        let mut b=a.clone();b.iter_mut().find(|(k,_)|*k==tree).unwrap().1.owner=token_pid;
                        refusals.add("buy_tree_in_other_hands",7212,&state,slot,attempt(&m,&e,&b,&market,&actor,&pay,&metas,slot+32,7212));}
                    refusals.add("stage_too_short_for_transact_data",7223,&state,slot,refuse(&m,&begin(&e,&market,&actor,&digest_of(&pay),slot+32,1+1408),&a,7223));
                    // A stage is for a market: not for another account of this program's, whatever its size.
                    {let fake=Pubkey::new_from_array([203;32]);let mut b=a.clone();b.push((fake,acct(app,vec![0;P_LEN],market_rent)));
                        refusals.add("stage_for_a_program_account_that_is_not_a_market",7221,&state,slot,refuse(&m,&begin(&e,&fake,&actor,&digest_of(&pay),slot+32,pay.len()),&b,7221));
                        let mut b=a.clone();let mut short=b"GLMARKT4".to_vec();short.resize(640,0);b.push((fake,acct(app,short,market_rent)));
                        refusals.add("stage_for_a_program_account_of_another_size",7221,&state,slot,refuse(&m,&begin(&e,&fake,&actor,&digest_of(&pay),slot+32,pay.len()),&b,7221));}
                    // The one the statement names must sign; somebody else cannot stand in, and cannot be named instead.
                    let other=actors[3];let theirs=transact_accounts(&e,&market,&other,op,name,&proven);
                    refusals.add("buy_signed_by_another_trader",7203,&state,slot,attempt(&m,&e,&a,&market,&other,&pay,&theirs,slot+32,7203));
                    refusals.add("buy_statement_naming_another_trader",7208,&state,slot,attempt(&m,&e,&a,&market,&other,&payload(&owned(&w,&other),&spp_bytes),&theirs,slot+32,7208));
                    {let (b,digest,_)=stage(&m,&e,&a,&market,&actor,&pay,slot+32);let good_ix=execute(&e,&market,&actor,&digest,&metas);
                        let mut ix=good_ix.clone();for x in ix.accounts.iter_mut().filter(|x|x.pubkey==actor){x.is_signer=false;}refusals.add("execute_without_actor_signature",7221,&state,slot,refuse(&m,&ix,&b,7221));
                        let mut ix=good_ix.clone();ix.accounts[0]=AccountMeta::new(market,true);refusals.add("market_marked_signer",7221,&state,slot,refuse(&m,&ix,&b,7221));
                        let mut ix=good_ix.clone();for x in ix.accounts.iter_mut().filter(|x|x.pubkey==market){x.is_writable=false;}refusals.add("market_not_writable",7201,&state,slot,refuse(&m,&ix,&b,7201));
                        // Another actor cannot run this stage: the stage address is derived from its owner.
                        let mut ix=execute(&e,&market,&other,&digest,&theirs);*ix.accounts.last_mut().unwrap()=AccountMeta::new(stage_key(&e,&market,&actor,&digest),false);refusals.add("stage_of_another_actor",7221,&state,slot,refuse(&m,&ix,&b,7221));
                        refusals.add("stage_begin_twice",7222,&state,slot,refuse(&m,&begin(&e,&market,&actor,&digest,slot+32,pay.len()),&b,7222));
                        // The stage account says whose it is, for which market and for which payload; each must be what its address says.
                        let sk=stage_key(&e,&market,&actor,&digest);let bent=|at:usize|{let mut x=b.clone();x.iter_mut().find(|(k,_)|*k==sk).unwrap().1.data[at]^=1;x};
                        for (what,at) in [("magic",0usize),("owner",8),("market",40),("digest",72)]{refusals.add(&format!("stage_with_another_{what}_in_its_header"),7222,&state,slot,refuse(&m,&good_ix,&bent(at),7222));}
                        refusals.add("stage_write_past_length",7224,&state,slot,refuse(&m,&write(&e,&market,&actor,&digest,pay.len(),&[0]),&b,7224));
                        // Only its owner can write to a stage or cancel it and collect the rent.
                        let mut ix=cancel(&e,&market,&other,&digest);ix.accounts[2]=AccountMeta::new(stage_key(&e,&market,&actor,&digest),false);refusals.add("stage_cancel_by_other_actor",7221,&state,slot,refuse(&m,&ix,&b,7221));
                        let mut ix=write(&e,&market,&other,&digest,pay.len(),&[0]);ix.accounts[2]=AccountMeta::new(stage_key(&e,&market,&actor,&digest),false);refusals.add("stage_write_by_other_actor",7221,&state,slot,refuse(&m,&ix,&b,7221));
                        // Cancelling returns exactly the stage rent; the cancelled stage cannot be executed.
                        let (cancelled,_)=run(&m,&cancel(&e,&market,&actor,&digest),&b,"stage cancel");let sk=stage_key(&e,&market,&actor,&digest);
                        assert_eq!(get(&b,&sk).lamports,stage_rent);assert_eq!(get(&cancelled,&sk),&Account::default());assert_eq!(get(&cancelled,&actor).lamports,get(&a,&actor).lamports);
                        println!("GHOST V47B STAGE CANCELLED refund={stage_rent} bytes={}",pay.len());
                        refusals.add("stage_cancelled",7222,&state,slot,refuse(&m,&good_ix,&cancelled,7222));
                        at(&mut m,slot+33);refusals.add("stage_expired",7224,&state,slot+33,refuse(&m,&good_ix,&b,7224));at(&mut m,slot);
                    }
                    {let digest=digest_of(&pay);let opened=run(&m,&begin(&e,&market,&actor,&digest,slot+32,pay.len()),&a,"stage begin").0;
                        refusals.add("stage_write_out_of_order",7224,&state,slot,refuse(&m,&write(&e,&market,&actor,&digest,CHUNK,&pay[CHUNK..2*CHUNK]),&opened,7224));
                        let partial=run(&m,&write(&e,&market,&actor,&digest,0,&pay[..CHUNK]),&opened,"stage write").0;refusals.add("stage_incomplete",7224,&state,slot,refuse(&m,&execute(&e,&market,&actor,&digest,&metas),&partial,7224));
                        let mut other=opened.clone();let last=pay.len()-1;let altered=flip(&pay,last);for (j,chunk) in altered.chunks(CHUNK).enumerate(){other=run(&m,&write(&e,&market,&actor,&digest,j*CHUNK,chunk),&other,"stage write").0;}
                        refusals.add("stage_content_mismatch",7225,&state,slot,refuse(&m,&execute(&e,&market,&actor,&digest,&metas),&other,7225));
                        refusals.add("stage_expiry_too_far",7223,&state,slot,refuse(&m,&begin(&e,&market,&actor,&digest,slot+33,pay.len()),&a,7223));
                        refusals.add("stage_expiry_not_in_the_future",7223,&state,slot,refuse(&m,&begin(&e,&market,&actor,&digest,slot,pay.len()),&a,7223));
                        refusals.add("stage_longer_than_the_maximum",7223,&state,slot,refuse(&m,&begin(&e,&market,&actor,&digest,slot+32,4097),&a,7223));
                        refusals.add("stage_write_of_641_bytes",7223,&state,slot,refuse(&m,&write(&e,&market,&actor,&digest,0,&[0;641]),&opened,7223));
                        refusals.add("stage_write_of_no_bytes",7223,&state,slot,refuse(&m,&write(&e,&market,&actor,&digest,0,&[]),&opened,7223));
                        at(&mut m,slot+33);refusals.add("stage_write_after_expiry",7223,&state,slot+33,refuse(&m,&write(&e,&market,&actor,&digest,0,&pay[..CHUNK]),&opened,7223));at(&mut m,slot);
                    }
                    at(&mut m,slot-1);refusals.add("buy_before_window",7206,&state,slot-1,attempt(&m,&e,&a,&market,&actor,&pay,&metas,slot+31,7206));
                    at(&mut m,slot+33);refusals.add("buy_after_window",7206,&state,slot+33,attempt(&m,&e,&a,&market,&actor,&pay,&metas,slot+65,7206));
                }
                if (mk,k)==(1,0){
                    // ---------- only the creator opens ----------
                    // A stranger's opening that is complete and valid: an application proof the circuit tool verified, for a
                    // statement that names the stranger, and a shielded pool proof of the stranger's own transaction, made
                    // now. The stranger signs. Nothing is wrong with it but who it is from.
                    let s=&plan.stranger;let stranger=actors[s.row.who];assert_eq!((s.market,s.row.op,s.next_index),(mk,OPEN,o.next_index));
                    let (their_inputs,_,their_hash,_)=transaction(&s.row,&s.inputs,&p,pool,s.seed,s.next_index);let sparty=p.party(s.row.who);let their_authority=Keys{pool:&pool.party.key,actor:&sparty.key};
                    let their_proof=prove(&prover,their_inputs,&spend_proofs(&s.inputs,&st,history,&nf,nf_root),&their_authority);check_proven(&their_proof,s,their_hash,history);
                    let their_wire=wire_of("stranger_open");assert_eq!(&their_wire[256..],&statement(&s.app)[..]);assert_eq!(&their_wire[256+13*32..256+15*32],&limb_bytes(stranger.as_ref())[..]);
                    let their_pay=payload(&their_wire,&their_proof.serialize().unwrap());let their_metas=transact_accounts(&e,&market,&stranger,OPEN,"stranger_open",&their_proof);
                    refusals.add("open_by_a_stranger_with_valid_proofs",7207,&state,slot,attempt(&m,&e,&a,&market,&stranger,&their_pay,&their_metas,slot+32,7207));
                    fs::write(snap.join("stranger_open.payload.bin"),&their_pay).unwrap();
                    // ---------- a statement of one market is nothing to another ----------
                    let (old_pay,old_metas)=done[ops.iter().position(|x|x.name=="t300_buy_a").unwrap()].as_ref().unwrap();
                    refusals.add("t300_buy_given_to_the_t200_market",7202,&state,slot,attempt(&m,&e,&a,&market,&actors[2],old_pay,old_metas,slot+32,7202));
                    let (old_pay,old_metas)=done[ops.iter().position(|x|x.name=="t300_open").unwrap()].as_ref().unwrap();
                    refusals.add("t300_opening_given_to_the_t200_market",7202,&state,slot,attempt(&m,&e,&a,&market,&actors[0],old_pay,old_metas,slot+32,7202));
                }
                if (mk,k)==(0,2){
                    // ---------- nobody can spend the reserve notes by going to the shielded pool directly ----------
                    let direct=|accounts:Vec<AccountMeta>|Instruction{program_id:spp,accounts,data:[vec![tag::TRANSACT],spp_bytes.clone()].concat()};
                    // The valid proof and the right accounts, but the market address does not sign: a transaction never can.
                    let unsigned:Vec<AccountMeta>=metas.iter().map(|x|if x.pubkey==market{AccountMeta::new_readonly(market,false)}else{x.clone()}).collect();
                    refusals.add("direct_spend_market_unsigned",7009,&state,slot,refuse(&m,&direct(unsigned),&a,7009));
                    // The actor signs in the owner's place: the proof was made for the market address.
                    refusals.add("direct_spend_actor_as_owner",7008,&state,slot,refuse(&m,&direct(sdk_accounts(&e,&actor,vec![actor,actor],&proven)),&a,7008));
                }
                if (mk,k)==(0,4){
                    // ---------- a claim is the claimant's: the one the relation proves is owed must sign ----------
                    for (them,r) in [("a_trader",2usize),("the_platform",1)]{
                        let other=actors[r];let t=transact_accounts(&e,&market,&other,op,name,&proven);
                        refusals.add(&format!("creator_claim_signed_by_{them}"),7203,&state,slot,attempt(&m,&e,&a,&market,&other,&pay,&t,slot+32,7203));
                        refusals.add(&format!("creator_claim_statement_naming_{them}"),7208,&state,slot,attempt(&m,&e,&a,&market,&other,&payload(&owned(&w,&other),&spp_bytes),&t,slot+32,7208));
                    }
                    refusals.add("creator_claim_statement_that_is_the_platforms",7208,&state,slot,attempt(&m,&e,&a,&market,&actor,&payload(&set(&w,17,3),&spp_bytes),&metas,slot+32,7208));
                }
                if (mk,k)==(0,5){
                    // ---------- graduation is what the proof says, and the checkpoint is bound at every operation ----------
                    refusals.add("graduation_hidden_by_the_statement",7208,&state,slot,attempt(&m,&e,&a,&market,&actor,&payload(&set(&w,16,0),&spp_bytes),&metas,slot+32,7208));
                    refusals.add("graduation_ciphertext_changed",7208,&state,slot,attempt(&m,&e,&a,&market,&actor,&payload(&flip(&w,256+32*31),&spp_bytes),&metas,slot+32,7208));
                }
                if (mk,k)==(0,6){
                    // ---------- after graduation no statement is priced on the curve ----------
                    refusals.add("pool_buy_from_the_curve_phase",7205,&state,slot,attempt(&m,&e,&a,&market,&actor,&payload(&set(&w,15,0),&spp_bytes),&metas,slot+32,7205));
                    refusals.add("pool_buy_back_into_the_curve_phase",7208,&state,slot,attempt(&m,&e,&a,&market,&actor,&payload(&set(&w,16,0),&spp_bytes),&metas,slot+32,7208));
                }
                if (mk,k)==(2,1){
                    // ---------- two markets of the same shape, at the same version: still nothing to each other ----------
                    let (old_pay,old_metas)=done[ops.iter().position(|x|x.name=="t200_buy").unwrap()].as_ref().unwrap();
                    refusals.add("t200_buy_given_to_the_t400_market",7202,&state,slot,attempt(&m,&e,&a,&market,&actor,old_pay,old_metas,slot+32,7202));
                    // A stage belongs to one market: this payload, staged for t200, cannot be executed on t400.
                    let (b,digest,_)=stage(&m,&e,&a,&markets[1],&actor,&pay,slot+32);let mut ix=execute(&e,&market,&actor,&digest,&metas);*ix.accounts.last_mut().unwrap()=AccountMeta::new(stage_key(&e,&markets[1],&actor,&digest),false);
                    refusals.add("stage_of_another_market",7221,&state,slot,refuse(&m,&ix,&b,7221));
                }
                if (mk,k)==(0,8){
                    refusals.add("platform_claim_signed_by_the_creator",7203,&state,slot,attempt(&m,&e,&a,&market,&actors[0],&pay,&transact_accounts(&e,&market,&actors[0],op,name,&proven),slot+32,7203));
                }
                // ---------- the operation ----------
                // The payload is staged in the first slot of its window and executed there too; the last operation of the
                // run is executed in the last slot of its window instead, which is also the last slot of its stage.
                at(&mut m,slot);
                let before=a.clone();let (staged,digest,writes)=stage(&m,&e,&a,&market,&actor,&pay,slot+32);let stage_k=stage_key(&e,&market,&actor,&digest);
                assert_eq!(get(&staged,&stage_k).lamports,stage_rent);assert_eq!(get(&staged,&stage_k).owner,app);assert_eq!(&get(&staged,&stage_k).data[116..116+pay.len()],&pay[..]);
                let ix=execute(&e,&market,&actor,&digest,&metas);let staged=with(&staged,&ix);
                for (j,x) in ix.accounts.iter().enumerate(){writeln!(layout_rows,"{i}\t{name}\t{j}\t{}\t{}\t{}",hex(x.pubkey.as_ref()),x.is_signer as u8,x.is_writable as u8).unwrap();}
                assert!(!ix.accounts.iter().any(|x|markets.contains(&x.pubkey)&&x.is_signer),"a market address never signs the transaction");assert_eq!(ix.accounts.iter().filter(|x|x.is_signer).map(|x|x.pubkey).collect::<HashSet<_>>(),HashSet::from([actor]),"{name}: the actor alone signs");
                let records:Vec<Pubkey>=proven.inputs.iter().map(|x|pda::nullifier_pda(&tree,&x.nullifier_hash).0).collect();
                for r in &records{assert_eq!(peek(&staged,r),Account::default(),"{name}: nullifier record addresses are not pre-funded");}
                let slot=o.run_slot;at(&mut m,slot);
                let (after,cu)=run(&m,&ix,&staged,name);a=after;
                // The market account: exactly the account before, with the fields the rule writes, as the statement proves them.
                let was=get(&before,&market).data.clone();let d=get(&a,&market).data.clone();assert_eq!(get(&a,&market).owner,app);assert_eq!(d,expected_after(&was,&w,slot),"{name}: the market account after the operation");assert_eq!(get(&a,&market).lamports,market_rent);
                assert_eq!((n64(&d[P_VERSION..P_PHASE]),n64(&d[P_PHASE..P_STATE])),(version+1,o.row.phase[1]),"{name}: version and phase");
                // What the statement had to name before: the stored state, its reserve notes and its key commitment.
                if version>0{assert_eq!((wfield(&w,11),&w[256+22*32..256+24*32],wfield(&w,27)),(&was[P_STATE..P_ANCHORS],&was[P_ANCHORS..P_KEY],&was[P_KEY..P_NONCE]),"{name}: the statement names the stored state");}
                // Cold start: the market account and the pool key of this version reopen the pool and give the two reserve
                // notes, which are the leaves this transaction appended and the notes the market's next proof spends. A key
                // that is one step behind, one step ahead, simply wrong or of another market opens nothing.
                let pk=held(label,version+1);assert_eq!(pk,pool_key(mk,version+1));let mut moved=held(label,1);for _ in 0..version{moved=next_pool_key(moved);}assert_eq!(moved,pk,"{name}: the key schedule from the first key");
                let view=view_of(&d);let (x,salt,reserve)=reopen(&view,pk,pool,o.next_index).unwrap_or_else(||panic!("{name}: the market account does not reopen"));
                assert_eq!(x,o.row.new,"{name}: reopened reserves and ledgers");assert_eq!(salt,o.app.salt[1]);assert_eq!(reserve.len(),2);
                let next=ops.iter().find(|n|n.market==mk&&n.step==k+1);
                if let Some(next)=next{for j in 0..2{assert_eq!((reserve[j].nullifier,reserve[j].utxo_hash,reserve[j].leaf_index),(next.inputs[j].nullifier,next.inputs[j].utxo_hash,next.inputs[j].leaf_index),"{name}: reopened reserve note {j} is what {} spends",next.name);}
                    assert_eq!(key_commitment(pk),next.app.key[0],"{name}: the next statement proves knowledge of this key");}
                for (which,wrong) in [("previous",if version==0{f(0)}else{held(label,version)}),("next",next_pool_key(pk)),("other",pk+f(1)),("of another market",pool_key((mk+1)%3,version+1))]{
                    assert!(reopen(&view,wrong,pool,o.next_index).is_none(),"{name}: the {which} key reopened the market account");
                    assert!(opens(&view,decrypt(&view,wrong),pool,o.next_index).is_none(),"{name}: elements decrypted with the {which} key passed the commitment checks");
                }
                println!("GHOST V47B MARKET ACCOUNT REOPENED {name} version={} phase={} reserve_notes=2 next_proof_spends_them={} wrong_keys_refused=4",version+1,o.row.phase[1],next.is_some());
                // Shielded pool: one nullifier record per input, the outputs appended, one new root, custody untouched.
                for (j,r) in records.iter().enumerate(){let x=get(&a,r);assert_eq!(x.owner,spp);assert_eq!(x.data.len(),11);assert_eq!(x.lamports,nf_rent);queue.push(n64(&x.data[1..9]));
                    writeln!(record_rows,"{i}\t{name}\t{j}\t{}\t{}\t{}\t{}",hex(r.as_ref()),hex(&proven.inputs[j].nullifier_hash),x.lamports,hex(&x.data)).unwrap();}
                for n in &o.opened{assert_eq!(n.leaf_index,leaves_expected);st.append(&n.utxo_hash).unwrap();all_leaves.push(n.utxo_hash);writeln!(leaf_rows,"{leaves_expected}\t{slot}\t{name}\t{}",hex(&n.utxo_hash)).unwrap();leaves_expected+=1;}history_expected+=1;
                let (leaves,history,root,root_nf)=tree_state(&a,tree);assert_eq!((leaves,history,root,root_nf),(leaves_expected,history_expected,st.root(),nf_root),"{name}: the outputs appended, one root per operation");
                for j in 0..2{assert_eq!(all_leaves[(o.next_index+j) as usize],reserve[j as usize].utxo_hash,"{name}: the reopened reserve notes are the leaves this transaction appended");}
                assert_eq!(get(&a,&sol).lamports,get(&before,&sol).lamports,"{name}: custody is untouched by a market operation");for v in vaults{assert_eq!(peek(&a,&v),peek(&before,&v));}
                // Each output's owner as the shielded pool resolves it: the market address for the reserve pair, the actor otherwise.
                let owners:Vec<[u8;32]>=proven.outputs.iter().map(|x|match x.owner_tag{OwnerTag::Inline(t)=>t,OwnerTag::Account(n)=>metas[usize::from(n)].pubkey.to_bytes()}).collect();
                for (j,x) in owners.iter().enumerate(){assert_eq!(*x,if j<2{market.to_bytes()}else{actor.to_bytes()},"{name}: owner of output {j}");}
                let tags:Vec<String>=proven.outputs.iter().map(|x|match x.owner_tag{OwnerTag::Inline(_)=>"inline".to_string(),OwnerTag::Account(n)=>format!("account{n}")}).collect();
                // Lamports, to the unit: the actor pays the tree fee and gets the stage rent back; the tree funds the records.
                assert_eq!(get(&before,&actor).lamports-get(&a,&actor).lamports,fee,"{name}: actor");for r in 0..4{if actors[r]!=actor{assert_eq!(get(&a,&actors[r]).lamports,get(&before,&actors[r]).lamports);}}
                assert_eq!(get(&a,&tree).lamports as i128-get(&before,&tree).lamports as i128,fee as i128-(ni as u64*nf_rent) as i128,"{name}: tree");
                assert_eq!(get(&a,&stage_k),&Account::default(),"{name}: stage closed and refunded");
                // Nothing else moved: no other market, no other wallet, no token account.
                let allowed:HashSet<Pubkey>=[market,actor,tree,stage_k].into_iter().chain(records.iter().copied()).collect();
                for (key,v) in &a{assert!(allowed.contains(key)||peek(&before,key)==*v,"{name}: unexpected change to {key}");}
                for (what,key) in [("creator",actors[0]),("platform",actors[1]),("trader_a",actors[2]),("trader_b",actors[3]),("market",market),("tree",tree),("sol_interface",sol),("stage",stage_k)]{writeln!(lamport_rows,"{i}\t{name}\t{what}\t{}\t{}",peek(&before,&key).lamports,peek(&a,&key).lamports).unwrap();}
                fs::write(snap.join(format!("{slot}-{name}.market.bin")),&d).unwrap();fs::write(snap.join(format!("{slot}-{name}.tree.bin")),&get(&a,&tree).data).unwrap();fs::write(snap.join(format!("{slot}-{name}.payload.bin")),&pay).unwrap();
                writeln!(op_rows,"{i}\t{name}\t{label}\t{who}\t{slot}\t{op}\t{}\t{}\t{leaves}\t{history}\t{}\t{}\t{}\t{}\t{writes}\t{cu}\t{}",version+1,o.row.phase[1],hex(&root),hex(&digest),hex(stage_k.as_ref()),pay.len(),tags.join(",")).unwrap();
                println!("GHOST V47B EXECUTED {name} actor={} slot={slot} version={} phase={} leaves={leaves} history={history} nullifier_records={ni} owner_signers={ns} staged_bytes={} writes={writes} compute_units={cu}",ROLES[who],version+1,o.row.phase[1],pay.len());
                if o.row.phase!=[o.row.phase[0];2]{assert_eq!(n64(&d[P_GRADUATED..P_BUMP]),slot);println!("GHOST V47B GRADUATED {label} slot={slot} version={}",version+1);}
                // The same payload again, one slot later and still inside its window.
                let again=if slot==o.slot{slot+1}else{slot};at(&mut m,again);let code=if op==OPEN{7220}else{7205};
                refusals.add(&format!("replay_{name}"),code,&format!("{label}@{}",version+1),again,attempt(&m,&e,&a,&market,&actor,&pay,&metas,again+32,code));
                done[i]=Some((pay,metas));
            }
        }
    }
    assert_eq!((leaves_expected,history_expected,queue.len(),all_leaves.len()),(57,25,42,57));assert!(done.iter().all(|x|x.is_some()));
    // ---------- the end: three markets, each where its own statements left it ----------
    let end=SCHEDULE[SCHEDULE.len()-1].0+40;at(&mut m,end);let mut market_rows=String::new();
    for mk in 0..3{
        let label=MARKETS[mk].0;let d=&get(&a,&markets[mk]).data;let own:Vec<&Op>=ops.iter().filter(|o|o.market==mk).collect();let last=own[own.len()-1];let graduated=own.iter().find(|o|o.row.phase==[CURVE,POOL]).map(|o|o.slot).unwrap_or(0);
        assert_eq!((n64(&d[P_VERSION..P_PHASE]),n64(&d[P_PHASE..P_STATE]),n64(&d[P_SLOT..P_CREATED]),n64(&d[P_OPENED..P_GRADUATED]),n64(&d[P_GRADUATED..P_BUMP])),(own.len() as u64,last.row.phase[1],last.run_slot,own[0].slot,graduated),"{label}: where the market ended");
        assert_eq!(&d[P_STATE..P_ANCHORS],&statement(&last.app)[12*32..13*32]);
        writeln!(market_rows,"{label}\t{}\t{}\t{}\t{}\t{}\t{}\t{}",hex(markets[mk].as_ref()),own.len(),last.row.phase[1],n64(&d[P_CREATED..P_OPENED]),own[0].slot,graduated,last.run_slot).unwrap();
        fs::write(snap.join(format!("final-{label}.market.bin")),d).unwrap();
    }
    assert_eq!(ops.iter().filter(|o|o.row.phase==[CURVE,POOL]).count(),1);
    // Custody: every lamport and every token the wallets deposited is still in the shielded pool. The supply of each
    // token is in its vault; the notes say whose it is.
    let deposited:u64=plan.fundings.iter().flat_map(|f|f.notes.iter()).filter(|n|n.utxo.asset==Mint::SOL).map(|n|n.utxo.amount).sum();assert_eq!(get(&a,&sol).lamports-rent0,deposited);
    for mk in 0..3{assert_eq!(token(get(&a,&vaults[mk])),SUPPLY);assert_eq!(token(get(&a,&atas[mk])),0);assert_eq!(&get(&a,&mints[mk]).data[..4],&[0u8;4]);}
    // What the run cost each wallet apart from what it deposited: the tree fee of every operation of its own (a deposit
    // pays none), and for the creator the rent of three market accounts, less what was at the third address already.
    let spent:[u64;4]=std::array::from_fn(|r|funded[r]-get(&a,&actors[r]).lamports);
    let paid_in:[u64;4]=std::array::from_fn(|r|plan.fundings.iter().filter(|f|f.role==r).flat_map(|f|f.notes.iter()).filter(|n|n.utxo.asset==Mint::SOL).map(|n|n.utxo.amount).sum());
    let fees:[u64;4]=std::array::from_fn(|r|fee*ops.iter().filter(|o|o.row.who==r).count() as u64);
    for r in 0..4{assert_eq!(spent[r],paid_in[r]+fees[r]+if r==0{3*market_rent-PREFUNDED}else{0},"what the run cost {}",ROLES[r]);}
    let mut out=String::new();
    for (k,v) in [("app",app),("spp",spp),("tree",tree),("token_program",token_pid),("sol_interface",sol),("creator",actors[0]),("platform",actors[1]),("trader_a",actors[2]),("trader_b",actors[3])]{writeln!(out,"{k}\t{}",hex(v.as_ref())).unwrap();}
    for mk in 0..3{let l=MARKETS[mk].0;writeln!(out,"market_{l}\t{}",hex(markets[mk].as_ref())).unwrap();writeln!(out,"mint_{l}\t{}",hex(mints[mk].as_ref())).unwrap();writeln!(out,"vault_{l}\t{}",hex(vaults[mk].as_ref())).unwrap();}
    for (k,v) in [("rent_nullifier_record",nf_rent),("rent_market",market_rent),("rent_stage",stage_rent),("tree_fee",fee),("prefunded_third_market_address",PREFUNDED),("wallet_start",WALLET),("custody_lamports",deposited)]{writeln!(out,"{k}\t{v}").unwrap();}
    for r in 0..4{writeln!(out,"cost_{}\t{}\t{}\t{}",ROLES[r],spent[r],paid_in[r],fees[r]).unwrap();}
    fs::write(snap.join("roles.tsv"),out).unwrap();fs::write(snap.join("operations.tsv"),op_rows).unwrap();fs::write(snap.join("lamports.tsv"),lamport_rows).unwrap();fs::write(snap.join("records.tsv"),record_rows).unwrap();
    fs::write(snap.join("execute-accounts.tsv"),layout_rows).unwrap();fs::write(snap.join("refusals.tsv"),&refusals.rows).unwrap();fs::write(snap.join("deposits.tsv"),deposit_rows).unwrap();fs::write(snap.join("created.tsv"),created_rows).unwrap();
    fs::write(snap.join("leaves.tsv"),leaf_rows).unwrap();fs::write(snap.join("markets.tsv"),market_rows).unwrap();fs::write(snap.join("queue.txt"),queue.iter().map(|q|q.to_string()).collect::<Vec<_>>().join(" ")+"\n").unwrap();
    println!("GHOST V47B LIFECYCLE SETTLED markets=3 operations={} refused={} deposits={} leaves={leaves_expected} history={history_expected} nullifier_records={} graduated=1 market_accounts_reopened={}",ops.len(),refusals.count,plan.fundings.len(),queue.len(),ops.len());
}
V47B_HOST_RUST
cat > "$C/check.py" <<'V47B_CHECK_PY'
"""V47B separate reconciliation of the launch program's run. Shares no code with the program, the Rust test or the relation.

It computes the three markets again in plain integers from the launch profile and holds them against the numbers
V47A FIX1 proved; lays out the schedule of the run and numbers every leaf of the shielded tree; derives every
program address; decodes every public statement and every witness and recomputes with its own Poseidon the state
hashes, the intents, every note commitment, the deposit blindings, the private transaction hashes and the pool key
schedule; rebuilds the Merkle root after every write of the tree; builds, byte for byte, the market account the
program must hold after each creation and each operation; decrypts the checkpoint each market account stores and
accepts it only if it opens the stored state hash and both reserve notes; checks the staged payloads, the account
lists, the nullifier records and every lamport; holds the refusals against its own table; attributes every log
line to the program that wrote it; and searches everything the run put on the simulated chain for the numbers it
must hide.
It verifies no proof: the circuit tool and the two programs did, and their verdicts are read from the evidence.
"""
import hashlib, json, re, sys
from pathlib import Path

c = Path(sys.argv[1]); e = c / 'evidence'; fx = c / 'fixtures'; sn = c / 'snapshots'
sha = lambda b: hashlib.sha256(b).digest()

# ----- the launch profile, as the project owner states it and as V47A FIX1 read it from the launchpad's records -----
SUPPLY = 1_000_000_000 * 10**6; DECIMALS = 6; START = 30 * 10**9; END = 420 * 10**9; GRADUATION = 88_576_623_265; CREATOR_PERCENT = 30; TIERS = (200, 300, 400); DUST = 1
STEEPNESS = END // START - 1
CURVE, POOL = 0, 1
OPEN, BUY, SELL, CLAIM_PLATFORM, CLAIM_CREATOR = range(5)
# The curve is the constant product of STEEPNESS * base + SUPPLY and STEEPNESS * quote + END. Its price values the
# supply at START while nothing is raised, exactly; and GRADUATION is the last whole lamport at which it does not
# value the supply above END.
assert STEEPNESS == 13 and END == START * (STEEPNESS + 1) and END * SUPPLY == START * (STEEPNESS * SUPPLY + SUPPLY), 'the starting valuation'
assert (STEEPNESS * GRADUATION + END) ** 2 <= (STEEPNESS + 1) * END ** 2 < (STEEPNESS * (GRADUATION + 1) + END) ** 2, 'the graduation amount of the profile'

class Refused(Exception): pass
def need(ok, why):
    if not ok: raise Refused(why)
fee_of = lambda v, bps: -(-v * bps // 10000)   # rounded up to the lamport
def sides(s):
    """The two sides of the product the price of a state is taken from, and the factor a reserve counts with."""
    k = STEEPNESS if s['phase'] == CURVE else 1; own = int(s['phase'] == CURVE); return k * s['base'] + own * SUPPLY, k * s['quote'] + own * END, k
def split(s, fee):
    part = fee * CREATOR_PERCENT // 100; left = fee * CREATOR_PERCENT - 100 * part; assert left % 10 == 0, 'the creator share is not a number of tenths'   # the relation states the share as 3 / 10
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


# ----- the schedule of this run: what a ledger sees, in order; every entry writes the shielded tree once -----
MARKETS = [('t300', 300, 67, 'Synthetic Launch Three', 'SYN3', 'https://example.invalid/synthetic-three.json'), ('t200', 200, 68, 'Synthetic Launch Two', 'SYN2', 'https://example.invalid/synthetic-two.json'),
           ('t400', 400, 69, 'Synth\xe9tique Quatre', 'SYN4', '')]   # label, fee tier, the byte of its synthetic mint, name, symbol, metadata link
LABELS = [m[0] for m in MARKETS]; ROLES = ['creator', 'platform', 'trader_a', 'trader_b']
SCHEDULE = [(70, 'create', 't300'), (72, 'fund', 't300_buy_a'), (74, 'fund', 't300_buy_b'), (140, 'run', 't300_open'), (150, 'create', 't200'), (180, 'run', 't300_buy_a'), (190, 'fund', 't200_buy'), (220, 'run', 't200_open'),
            (230, 'run', 't300_buy_b'), (240, 'create', 't400'), (250, 'run', 't200_buy'), (260, 'run', 't300_sell_a'), (270, 'fund', 't400_buy'), (280, 'run', 't400_open'), (290, 'run', 't300_claim_creator'),
            (300, 'fund', 't300_buy_to_graduation'), (310, 'run', 't400_buy'), (320, 'run', 't300_buy_to_graduation'), (330, 'run', 't200_sell_all'), (340, 'fund', 't300_pool_buy'), (350, 'run', 't300_pool_buy'),
            (360, 'run', 't400_sell_all'), (370, 'run', 't300_pool_sell'), (380, 'run', 't300_claim_platform'), (390, 'run', 't300_claim_creator_again')]
assert all(a[0] < b[0] for a, b in zip(SCHEDULE, SCHEDULE[1:])), 'every write of the tree has a slot of its own, later than the one before'
NAMES = [what for _, kind, what in SCHEDULE if kind == 'run']; assert len(NAMES) == len(set(NAMES)) == 16, 'the schedule runs sixteen different operations'
WINDOW = {what: [slot, slot + 32] for slot, kind, what in SCHEDULE if kind == 'run'}
# Every operation runs in the first slot of its window; the last one of the run in the last slot of its window.
RUN_SLOT = {name: WINDOW[name][0] for name in NAMES}; RUN_SLOT[NAMES[-1]] = WINDOW[NAMES[-1]][1]

# ----- the three markets, computed here from their requests: the requests of V47A FIX1 -----
class Market:
    def __init__(self, label, bps):
        self.label, self.bps = label, bps; self.s = dict(base=0, quote=0, platform=0, creator=0, phase=CURVE); self.rows = []
        self.held = {}        # name of the buy that paid a base note -> (holder, units), until it is sold
        self.paid_in = self.paid_out = self.claimed = self.fees = 0
    vec = staticmethod(lambda s: [s['base'], s['quote'], s['platform'], s['creator']])
    def row(self, name, op, who, new, amount, limit=0, delta=(0, 0, 0, 0), aux=(0, 0, 0)):
        k = len(self.rows); old = self.s; trade = op in (BUY, SELL); pp = int(trade and old['phase'] == POOL); graduating = int(new['phase'] == POOL and old['phase'] == CURVE)
        assert not graduating or (op == BUY and new['quote'] == GRADUATION), f'{self.label}_{name}: only the buy that completes the curve graduates'
        flags = [int(op == o) for o in range(5)] + [pp, graduating]; full = f'{self.label}_{name}'
        self.rows.append(dict(name=full, label=self.label, op=op, who=ROLES.index(who), old=self.vec(old), new=self.vec(new), phase=[old['phase'], new['phase']], version=k,
                              window=WINDOW[full], amount=amount, limit=limit, delta=list(delta), aux=list(aux), flags=flags, bps=self.bps))
        self.s = new
        # nothing is created or lost: the base supply and the lamports, after every transition
        assert new['base'] + sum(u for _, u in self.held.values()) == SUPPLY, f'{full}: base supply'
        assert self.paid_in == new['quote'] + new['platform'] + new['creator'] + self.paid_out + self.claimed, f'{full}: lamports'
        assert self.fees == new['platform'] + new['creator'] + self.claimed, f'{full}: fees'
    def open(self):
        assert not self.rows, f'{self.label}: a market opens once, before anything else'; self.row('open', OPEN, 'creator', dict(FRESH), SUPPLY)
    def buy(self, name, who, pay, exact=False):
        least = buy(self.s, self.bps, pay, 1)[1]['out'] if exact else 1
        new, d = buy(self.s, self.bps, pay, least)
        self.held[name] = (who, d['out']); self.paid_in += pay; self.fees += d['fee']
        self.row(name, BUY, who, new, pay, least, (d['out'], d['fee'], d['gross'], d['part']), d['aux']); return name
    def sell(self, name, who, bought):
        holder, units = self.held.pop(bought); assert holder == who, 'a wallet sells the note it was paid'
        new, d = sell(self.s, self.bps, units, 1)
        self.paid_out += d['out']; self.fees += d['fee']
        self.row(name, SELL, who, new, units, 1, (d['out'], d['fee'], d['gross'], d['part']), d['aux'])
    def claim(self, name, who):
        assert who in ('platform', 'creator'), 'a claim is the platform\'s or the creator\'s'; amount = self.s[who]; assert amount >= 1, 'nothing to claim'
        self.claimed += amount; self.row(name, CLAIM_PLATFORM if who == 'platform' else CLAIM_CREATOR, who, dict(self.s, **{who: 0}), amount)
def t300(m):
    m.open()
    a = m.buy('buy_a', 'trader_a', 1_000_000_000, exact=True)     # asks for no less than exactly what one SOL buys
    b = m.buy('buy_b', 'trader_b', 2_500_000_000)
    m.sell('sell_a', 'trader_a', a)
    m.claim('claim_creator', 'creator')
    last = payment_for(GRADUATION - m.s['quote'], m.bps)
    assert refuses(lambda: buy(m.s, m.bps, payment_for(GRADUATION - m.s['quote'] + 1, m.bps), 1), 'past the graduation amount'), 'a buy past graduation was accepted'
    m.buy('buy_to_graduation', 'trader_b', last); assert m.s['phase'] == POOL and m.s['quote'] == GRADUATION, 'the first market graduates with exactly the graduation amount'   # the market graduates with this buy
    m.buy('pool_buy', 'trader_a', 5_000_000_000)                    # the pool goes on with what it holds
    m.sell('pool_sell', 'trader_b', b)
    m.claim('claim_platform', 'platform')
    m.claim('claim_creator_again', 'creator'); assert m.s['platform'] == m.s['creator'] == 0 and m.s['phase'] == POOL, 'the first market ends in the pool phase with every fee claimed'
def round_trip(m):
    m.open()
    a = m.buy('buy', 'trader_a', payment_for(28 * 10**9, m.bps)); assert (m.rows[-1]['delta'][0], m.rows[-1]['aux'][0], m.s['quote']) == (SUPPLY // 2, 0, 28 * 10**9), '28 SOL after the fee buy half the supply'
    m.sell('sell_all', 'trader_a', a); assert (m.s['base'], m.s['quote'], m.s['phase']) == (SUPPLY, 0, CURVE), 'the curve pays back the whole quote it took'
markets = [Market(label, bps) for label, bps, *_ in MARKETS]; t300(markets[0]); round_trip(markets[1]); round_trip(markets[2])
ROW = {r['name']: r for m in markets for r in m.rows}; assert sorted(ROW) == sorted(NAMES), 'the schedule runs every transition of the three markets, and nothing else'
STEPS = {m.label: [r['name'] for r in m.rows] for m in markets}
for label, names in STEPS.items(): assert [n for n in NAMES if ROW[n]['label'] == label] == names, f'{label}: the steps of a market run in order'
FUNDED = [what for _, kind, what in SCHEDULE if kind == 'fund']; assert sorted(FUNDED) == sorted(n for n in NAMES if ROW[n]['op'] == BUY), 'every buy is paid for by one deposit of its buyer'
for slot, kind, what in SCHEDULE:
    if kind == 'fund': assert slot < WINDOW[what][0], f'{what}: paid for before it runs'
    if kind == 'create': assert slot < WINDOW[what + '_open'][0], f'{what}: created before it is opened'
# Of every fee, on the curve and after graduation, the creator is owed 30% and the platform the rest.
for r in ROW.values():
    if r['op'] in (BUY, SELL):
        fee, part = r['delta'][1], r['delta'][3]; assert part == fee * 30 // 100 > 0 and r['new'][3] == r['old'][3] + part and r['new'][2] == r['old'][2] + fee - part, f'{r["name"]}: the split of the fee'
assert sum(r['flags'][5] for r in ROW.values()) == 2 and [n for n in NAMES if ROW[n]['flags'][6]] == ['t300_buy_to_graduation'], 'two trades in the pool, one graduation'
def flat(r): return r['old'] + r['new'] + r['phase'] + [r['op'], r['version']] + r['window'] + [r['amount'], r['limit']] + r['delta'] + r['aux'] + r['flags'] + [r['bps'], r['who']]
rows = [l.split(' ') for l in (fx / 'economics.txt').read_text().splitlines()]
assert [l[0] for l in rows] == NAMES, 'economics.txt: the sixteen transitions in the order of the schedule'
for l in rows: assert [int(v) for v in l[1:]] == flat(ROW[l[0]]), f'{l[0]}: the numbers of the Rust test against the ones computed here'
# The numbers this run settles are the numbers V47A FIX1 proved: every one of the 32 per transition but the two
# slots of the window, which belong to the schedule.
prior = (e / 'prior-paths.txt').read_text().splitlines(); assert len(prior) == 14, 'prior-paths.txt: fourteen earlier candidates'
sealed = {l.split(' ')[0]: [int(v) for v in l.split(' ')[1:]] for l in (Path(prior[-1]) / 'fixtures/economics.txt').read_text().splitlines()}
assert sorted(sealed) == sorted(NAMES), 'the transitions V47A FIX1 proved'
for name in NAMES: got = flat(ROW[name]); assert got[:12] + got[14:] == sealed[name][:12] + sealed[name][14:] and len(got) == len(sealed[name]) == 32, f'{name}: not the numbers V47A FIX1 proved'

# ----- addresses, derived here -----
APP = bytes([82]) * 32; SYSTEM = bytes(32); POOL_SEED = b'ghost-v47-launch-pool'; ST_SEED = b'ghost-v47-launch-stage'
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
SPP = b58('ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW'); TOKEN = b58('TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA')
assert pda([b'x'], SYSTEM) != pda([b'y'], SYSTEM) and not on_curve(pda([b'x'], SYSTEM)) and on_curve(bytes.fromhex('5866666666666666666666666666666666666666666666666666666666666666')), 'program addresses: self-test of the curve check'
roles = (fx / 'roles.bin').read_bytes(); assert len(roles) == 352 and roles[320:] == APP, 'roles.bin: three markets with their mints, four actors, the application id'
pools = [roles[64 * i:64 * i + 32] for i in range(3)]; mints = [roles[64 * i + 32:64 * i + 64] for i in range(3)]; actors = [roles[192 + 32 * i:224 + 32 * i] for i in range(4)]
assert mints == [bytes([m[2]]) * 32 for m in MARKETS] and len(set(pools + actors)) == 7, 'roles.bin: mints and seven different addresses'
def bumped(seeds, program):
    for bump in range(255, -1, -1):
        if not on_curve(sha(b''.join(seeds) + bytes([bump]) + program + b'ProgramDerivedAddress')): return bump
BUMPS = [bumped([POOL_SEED, mint], APP) for mint in mints]
for pool_address, mint in zip(pools, mints): assert pool_address == pda([POOL_SEED, mint], APP), 'a market address is not the program address of its mint under the application id'
tree = pda([b'tree', (0).to_bytes(2, 'little')], SPP)
rent = lambda size: (128 + size) * 6960
FEE = 5000; RECORD_RENT = rent(11); MARKET_RENT = rent(1040); STAGE_RENT = rent(116 + 4096); PREFUNDED = 1000; WALLET = 200 * 10**9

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
def deposit_blinding(leaf):
    """The blinding the shielded pool gives a deposited note: public, a hash of the tree address and the leaf index."""
    return int.from_bytes(b'\x00' + sha(b'Deposit' + tree + leaf.to_bytes(8, 'big'))[1:], 'big')
# The shielded tree: an append-only Merkle tree of height 32 over Poseidon, empty leaves zero.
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
    key = bytes.fromhex(n['owner']['key']['bytes'][2:]); asset = bytes.fromhex(n['asset'][2:]); assert len(key) == len(asset) == 32, 'a note has an owner key and an asset of 32 bytes'
    nk = int(n['owner']['nullifier_pk']); amount = int(n['amount']); blinding = int(n['blinding']); assert 0 <= amount < 2**64 and 0 < blinding < R, 'a note amount or blinding out of range'
    return dict(key=key, nk=nk, asset=asset, amount=amount, blinding=blinding, hash=commitment(key, nk, asset, amount, blinding), nullifier=int(n['meta']['nullifier']))
ops = (fx / 'operations.txt').read_text().splitlines(); assert [o.split(' ')[0] for o in ops] == NAMES, 'operations.txt: the sixteen transitions in the order of the schedule'
LINE = {o.split(' ')[0]: dict(x.split('=') for x in o.split(' ')[1:]) for o in ops}
extra = (fx / 'extra.txt').read_text().splitlines(); assert len(extra) == 1 and extra[0].split(' ')[0] == 'stranger_open', 'extra.txt: the one witness that is valid and never settled'
LINE['stranger_open'] = dict(x.split('=') for x in extra[0].split(' ')[1:])
# The key file is a test secret of this candidate. Only the first key of each market is taken on trust.
keyfile = [l.split(' ') for l in (fx / 'pool-keys.txt').read_text().splitlines()]; keys = {}
assert [(m, int(v)) for m, v, _ in keyfile] == [(ROW[n]['label'], ROW[n]['version'] + 1) for n in NAMES], 'pool key file: one key per state, in the order of the schedule'
for label, version, h in keyfile:
    k = int(h, 16); assert 0 < k < R and (int(version) == 1 or k == next_pool_key(keys[label, int(version) - 1])), f'{label}: pool key {version} is not the successor of the one before'
    keys[label, int(version)] = k
assert len(set(keys.values())) == 16, 'pool keys repeat'
SHAPE = {OPEN: (2, 2, '2x2'), BUY: (3, 3, '3x4'), SELL: (3, 3, '3x4'), CLAIM_PLATFORM: (2, 3, '2x4'), CLAIM_CREATOR: (2, 3, '2x4')}
secrets = []; published = []; nonces = set(); spent = set(); made = {}; paid_notes = {}
def transition(name, r, k_prior, k_next, previous, leaf, reserve_inputs, paid_with=None, settled=True):
    """One transition, statement and witness, against the numbers computed here. `previous` is the state of its market
    before it, `leaf` the index its first output gets, `reserve_inputs` the two commitments it must spend, `paid_with`
    the commitment and leaf of the note a buyer deposited. Returns what the market is after it."""
    label = r['label']; index = LABELS.index(label); pool_address, mint, bps = pools[index], mints[index], MARKETS[index][1]
    line = LINE[name]; w = fields(name); x = witness(name); op = r['op']; who = actors[r['who']]; version = r['version']
    trade = op in (BUY, SELL); n_in, n_out, shape = SHAPE[op]
    config = limbs(pool_address) + limbs(mint) + limbs(APP) + [le(bps)] + limbs(actors[0]) + limbs(actors[1])
    assert all(num(v) < R for v in w), f'{name}: a public field is not a field element'
    # --- the statement against the requests and the schedule
    assert w[0:11] == config, f'{name}: config'
    assert w[13:15] == limbs(who), f'{name}: actor'
    assert [num(v) for v in w[15:17]] == r['phase'] and [num(v) for v in w[17:21]] == [op, version] + r['window'] and r['window'][1] - r['window'][0] == 32, f'{name}: phase and request'
    assert (line['market'], int(line['op']), line['actor'], int(line['version']), line['phase'], int(line['slot']), int(line['inputs']), int(line['outputs']), line['shape']) == \
           (label, op, ROLES[r['who']], version, f'{r["phase"][0]}>{r["phase"][1]}', r['window'][0], n_in, n_out, shape), f'{name}: its line in operations.txt'
    assert int(line['first_leaf']) == leaf, f'{name}: its outputs are not the next leaves'
    # --- the witness against the numbers computed here
    got = {k: [int(v) for v in x[k]] for k in ('old', 'new', 'delta', 'aux', 'flags')}
    assert all(got[k] == r[k] for k in got) and (int(x['amount']), int(x['limit'])) == (r['amount'], r['limit']), f'{name}: the witness does not carry the numbers computed here'
    salt = [int(v) for v in x['salt']]; assert len(set(salt)) == 3 and all(v > 2**200 for v in salt), f'{name}: salts'
    # --- hashes of the state before and after, and the intent
    assert [int(v) for v in x['pool_key']] == [k_prior, k_next], f'{name}: the pool keys of the witness'
    assert (num(w[27]), num(w[28])) == (0 if op == OPEN else key_commitment(k_prior), key_commitment(k_next)), f'{name}: key commitments'
    cfg = [num(v) for v in config]
    assert num(w[11]) == state_hash(cfg, r['old'], r['phase'][0], version, salt[0], num(w[27])), f'{name}: prior state hash'
    assert num(w[12]) == state_hash(cfg, r['new'], r['phase'][1], version + 1, salt[1], num(w[28])), f'{name}: successor state hash'
    assert num(w[21]) == intent_hash(num(w[11]), num(w[12]), [num(v) for v in w[13:15]], r['phase'], [op, version] + r['window'], r['amount'], r['limit'], r['delta'], salt[2]), f'{name}: intent'
    if previous is None: assert op == OPEN and r['old'] == [0, 0, 0, 0], f'{name}: only an opening has no state before it'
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
    assert ih[:2] == reserve_inputs, f'{name}: does not spend the two reserve notes of the state before (at opening: the two notes of creation)'
    ic = poseidon(poseidon(ih[0], ih[1]), ih[2]) if trade else poseidon(ih[0], ih[1]); oc = poseidon(oh[0], oh[1]) if op == OPEN else poseidon(poseidon(oh[0], oh[1]), oh[2])
    nonce = num(w[26]); assert nonce == poseidon(ic, oc, 0, int(x['private_blinding'])) and int(x['private_blinding']) > 2**200, f'{name}: private transaction hash'
    assert bytes.fromhex(line['private_tx_hash']) == w[26][::-1] and nonce not in nonces, f'{name}: private transaction hash in operations.txt'; nonces.add(nonce)
    # --- what the ledger sees of the notes: nullifiers of the inputs, commitments of the outputs
    nulls = [int(v, 16) for v in line['nullifiers'].split(',')]; hashes = [int(v, 16) for v in line['utxo_hashes'].split(',')]
    assert hashes == oh[:n_out] and nulls[:2] == [poseidon(n['hash'], n['blinding'], 0) for n in ins[:2]] and nulls == [n['nullifier'] for n in ins[:n_in]], f'{name}: nullifiers and output commitments'
    if op == BUY: assert paid_with is not None and (ih[2], ins[2]['blinding']) == paid_with[:2], f'{name}: a buyer pays with the note it deposited for this buy'
    if settled:
        assert not spent & set(nulls) and len(set(nulls)) == n_in, f'{name}: a note is spent twice'; spent.update(nulls)
        for j, h in enumerate(hashes): assert h not in made, f'{name}: an output commitment repeats'; made[h] = leaf + j
        if op == BUY: paid_notes[name] = outs[2]
        if op == SELL:
            bought = [b for b, n in paid_notes.items() if n['hash'] == ih[2]]; assert len(bought) == 1 and ROW[bought[0]]['label'] == label and paid_notes.pop(bought[0])['amount'] == r['amount'], f'{name}: the note sold is not one a buy of this market paid'
        for h in ih[:n_in]: assert h in made, f'{name}: an input is not a leaf of the tree'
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
    others = [k_prior, next_pool_key(k_next), (k_next + 1) % R, keys[LABELS[(index + 1) % 3], min(version + 1, 3)]]
    for other in others: assert other != k_next and opens(other) is None, f'{name}: another key opens the checkpoint'
    # --- the application proof: 256 proof bytes, then exactly this statement, under the one verifying key
    data = (fx / f'{name}.instruction.bin').read_bytes(); assert len(data) == 1408 and data[256:] == b''.join(w) and any(data[:256]), f'{name}: instruction data'
    export = c / 'export' / name
    assert (export / 'instruction_data.bin').read_bytes() == data and (export / 'public_inputs.solana.bin').read_bytes() == b''.join(w) and (export / 'proof.solana.bin').read_bytes() == data[:256], f'{name}: exported proof'
    assert (export / 'verifying_key.solana.bin').read_bytes() == VERIFYING_KEY and (export / 'src/lib.rs').read_bytes() == VERIFIER_SOURCE, f'{name}: not proven under the verifying key inside the program'
    assert 'Proof verified' in (e / f'verify-{name}.txt').read_text(), f'{name}: the circuit tool did not verify the proof'
    assert (c / 'proofs' / name / 'public_inputs.bin').read_bytes() == (36).to_bytes(8, 'little') + b''.join(w) and len((c / 'proofs' / name / 'proof.bin').read_bytes()) == 128, f'{name}: what the circuit tool verified is not this statement'
    # --- what this transition must not publish, and what it publishes
    if op != OPEN:   # the state a market opens with is the profile's and public
        hidden = [('reserve', v) for v in r['new'][:2]] + [('ledger', v) for v in r['new'][2:]] + [('output', r['delta'][0]), ('fee', r['delta'][1]), ('gross output', r['delta'][2]), ('creator part', r['delta'][3]), ('limit', r['limit'])]
        if op in (SELL, CLAIM_PLATFORM, CLAIM_CREATOR): hidden.append(('amount', r['amount']))   # what a buyer pays with it deposited in public, in this run
        secrets.extend((f'{name}: {what}', v, 8) for what, v in hidden)
    secrets.extend([(f'{name}: state salt', salt[1], 32), (f'{name}: intent salt', salt[2], 32), (f'{name}: pool key', k_next, 32), (f'{name}: private blinding', int(x['private_blinding']), 32)])
    secrets.extend((f'{name}: blinding of an output', n['blinding'], 32) for n in outs[:n_out])
    secrets.extend((f'{name}: blinding of an input', n['blinding'], 32) for j, n in enumerate(ins[:n_in]) if not (op == OPEN or (op == BUY and j == 2)))   # a deposited note's blinding is public
    published.extend([(f'{name} statement', b''.join(w)), (f'{name} application proof', data)])
    return dict(name=name, w=w, salt=salt[1], leaf=leaf, shape=shape, outs=oh[:n_out], nulls=nulls, reserve=oh[:2], plain=plain, data=data, n_in=n_in, n_out=n_out, key=k_next, actor_nk=outs[2]['nk'])

# The verifying key inside the program is the one V47A FIX1 sealed with its proofs, and so is the verifier crate.
VERIFYING_KEY = (c / 'verifier/verifying_key.solana.bin').read_bytes(); VERIFIER_SOURCE = (c / 'verifier/src/lib.rs').read_bytes()
assert VERIFYING_KEY == (Path(prior[-1]) / 'export/t300_open/verifying_key.solana.bin').read_bytes() and VERIFIER_SOURCE == (Path(prior[-1]) / 'export/t300_open/src/lib.rs').read_bytes(), 'the verifier crate of the program is not the one V47A FIX1 exported'
assert b'pub const NUM_PUBLIC_INPUTS: usize = 36;' in VERIFIER_SOURCE and b'pub const SETUP: &str = "seeded";' in VERIFIER_SOURCE, 'the verifier crate: 36 public fields, seeded setup'

# ----- the run, in the order of the schedule: deposits and transitions, every leaf numbered -----
schedule_text = (fx / 'schedule.txt').read_text().splitlines(); deposit_lines = [dict([('leaf', l.split(' ')[0])] + [x.split('=') for x in l.split(' ')[1:]]) for l in (fx / 'deposits.txt').read_text().splitlines()]
assert len(schedule_text) == len(SCHEDULE) and len(deposit_lines) == 12, 'schedule.txt and deposits.txt: 25 entries, 12 deposited notes'
tree_model = Tree(); LEAVES = []      # (leaf, slot, what, commitment)
EVENTS = []                           # per schedule entry: what the tree is after it
state = {label: None for label in LABELS}; creation = {}; funded = {}; STATE = {}; deposit_at = 0
def leaf_out(slot, what, h): LEAVES.append((len(tree_model.leaves), slot, what, h)); tree_model.append(h)
for (slot, kind, what), text in zip(SCHEDULE, schedule_text):
    first = len(tree_model.leaves)
    if kind == 'create':
        index = LABELS.index(what); assert text == f'{slot} create {what}', 'schedule.txt'
        # Creation: the whole supply and one lamport, deposited by the creator for the market address in one instruction.
        notes = [commitment(pools[index], ZERO_NULLIFIER_PUBKEY, mints[index], SUPPLY, deposit_blinding(first)), commitment(pools[index], ZERO_NULLIFIER_PUBKEY, SOL, DUST, deposit_blinding(first + 1))]
        for j, (h, asset, amount) in enumerate(zip(notes, ('base', 'sol'), (SUPPLY, DUST))):
            d = deposit_lines[deposit_at]; deposit_at += 1
            assert (int(d['leaf']), int(d['slot']), d['market'], d['for'], d['by'], d['asset'], int(d['amount']), int(d['utxo_hash'], 16)) == (first + j, slot, what, 'creation', 'creator', asset, amount, h), f'{what}: creation deposit {j}'
            leaf_out(slot, f'creation_of_{what}', h)
        creation[what] = notes
    elif kind == 'fund':
        r = ROW[what]; label = r['label']; assert text == f'{slot} fund {label}' and r['op'] == BUY, 'schedule.txt'
        # What the buyer deposits to pay with: a note of exactly the payment, owned by the key the buy will be paid to.
        x = witness(what); n = note(x['inputs'][2]); h = commitment(actors[r['who']], n['nk'], SOL, r['amount'], deposit_blinding(first))
        d = deposit_lines[deposit_at]; deposit_at += 1
        assert (int(d['leaf']), int(d['slot']), d['market'], d['for'], d['by'], d['asset'], int(d['amount']), int(d['utxo_hash'], 16)) == (first, slot, label, f'payment_for_{what}', ROLES[r['who']], 'sol', r['amount'], h), f'{what}: payment deposit'
        funded[what] = (h, deposit_blinding(first), first); made[h] = first; leaf_out(slot, f'payment_for_{what}', h)
    else:
        r = ROW[what]; label = r['label']; version = r['version']; assert text == f'{slot} run {what} at {RUN_SLOT[what]}', 'schedule.txt'
        previous = state[label]
        if previous is None:
            for j, h in enumerate(creation[label]): made[h] = [l for l, _, _, x in LEAVES if x == h][0]
        s = transition(what, r, 0 if previous is None else keys[label, version], keys[label, version + 1], previous, first, creation[label] if previous is None else previous['reserve'], funded.get(what))
        for h in s['outs']: leaf_out(RUN_SLOT[what], what, h)
        state[label] = STATE[what] = s
    EVENTS.append(dict(slot=slot, kind=kind, what=what, leaves=len(tree_model.leaves), root=tree_model.root))
assert deposit_at == 12 and len(tree_model.leaves) == 57 and len(set(h for _, _, _, h in LEAVES)) == 57, 'the run makes 57 different notes'
assert sorted(paid_notes) == ['t300_buy_to_graduation', 't300_pool_buy'], 'the base notes still held at the end: what the graduating buy and the buy in the pool paid'
# The whole supply of each token is in notes: the base reserve and what a trader still holds.
for m in markets: assert m.s['base'] + sum(u for _, u in m.held.values()) == SUPPLY, f'{m.label}: the reserve and what the traders hold are the supply'
# The stranger's opening of the second market: the creator's opening in everything the relation prices, but named for
# trader_a, paid from trader_a's wallet, and sealed under a first pool key of trader_a's own. The relation has no
# rule against it. It spends the same two creation notes, so at most one of the two openings can ever settle.
stranger_row = dict(ROW['t200_open'], who=2); stranger_key = int(witness('stranger_open')['pool_key'][1]); assert stranger_key not in keys.values() and 0 < stranger_key < R, 'the stranger opens with a key of its own'
STRANGER = transition('stranger_open', stranger_row, 0, stranger_key, None, STATE['t200_open']['leaf'], creation['t200'], settled=False)
assert STRANGER['w'][0:11] == STATE['t200_open']['w'][0:11] and STRANGER['w'][13:15] == limbs(actors[2]) != STATE['t200_open']['w'][13:15] and STRANGER['nulls'] == STATE['t200_open']['nulls'], 'the stranger opens the same market from the same two notes'
assert STRANGER['w'][26] != STATE['t200_open']['w'][26] and STRANGER['w'][28] != STATE['t200_open']['w'][28] and not set(STRANGER['outs']) & set(made), 'the stranger\'s opening is a transaction and a key of its own'
# ----- what the run left on the simulated chain -----
def table(name, width):
    rows = [line.split('\t') for line in (sn / name).read_text().splitlines()]
    assert rows and all(len(r) == width for r in rows), name
    return rows
info = {r[0]: r[1:] for r in (line.split('\t') for line in (sn / 'roles.tsv').read_text().splitlines())}
vaults = [pda([b'spl_asset_vault', mint], SPP) for mint in mints]; sol_interface = bytes.fromhex(info['sol_interface'][0])
want = {'app': APP, 'spp': SPP, 'tree': tree, 'token_program': TOKEN, 'creator': actors[0], 'platform': actors[1], 'trader_a': actors[2], 'trader_b': actors[3]}
for i, label in enumerate(LABELS): want.update({f'market_{label}': pools[i], f'mint_{label}': mints[i], f'vault_{label}': vaults[i]})
for k, v in want.items(): assert info[k] == [v.hex()], f'roles.tsv: {k}'
assert len({*want.values(), sol_interface}) == len(want) + 1, 'role addresses are not distinct'
CUSTODY = 3 * DUST + sum(ROW[n]['amount'] for n in FUNDED)
assert [int(info[k][0]) for k in ('rent_nullifier_record', 'rent_market', 'rent_stage', 'tree_fee', 'prefunded_third_market_address', 'wallet_start', 'custody_lamports')] == [RECORD_RENT, MARKET_RENT, STAGE_RENT, FEE, PREFUNDED, WALLET, CUSTODY], 'rents, fee and custody'
# The platform address is a constant of the program build, and it is the treasury of this run.
program_source = (c / 'program/src/lib.rs').read_text()
m = re.search(r'^const PLATFORM:\[u8;32\]=\[([0-9,]+)\];$', program_source, re.M); assert m and bytes(int(v) for v in m.group(1).split(',')) == actors[1], 'the platform address in the program source'
for text in ('const ID:Pubkey=Pubkey::new_from_array([82;32]);', 'const SUPPLY:u64=1_000_000_000_000_000;', 'const DECIMALS:u8=6;', 'const TIERS:[u64;3]=[200,300,400];', 'const POOL_SEED:&[u8]=b"ghost-v47-launch-pool";',
             'const ST_SEED:&[u8]=b"ghost-v47-launch-stage";', 'const PLEN:usize=1040;', 'const WIRE:usize=1408;', 'const FORMAT:u8=4;'):
    assert program_source.count(text) == 1, f'the program source does not state {text}'
assert (SUPPLY, DECIMALS, TIERS) == (1_000_000_000_000_000, 6, (200, 300, 400)), 'the profile constants the program source is held against'

# The market account of revision 4.
P_CONFIG, P_VERSION, P_PHASE, P_STATE, P_ANCHORS, P_KEY, P_NONCE, P_CIPHER, P_SLOT, P_CREATED, P_OPENED, P_GRADUATED, P_BUMP, P_LENGTHS, P_NAME, P_SYMBOL, P_LINK, P_LEN = 8, 360, 368, 376, 408, 472, 504, 536, 760, 768, 776, 784, 792, 793, 796, 828, 838, 1040
u64 = lambda v: v.to_bytes(8, 'little')
def created_image(index, slot):
    """The market account `create market` must leave: the config every statement of the market carries, and what the creator named."""
    label, bps, _, name, symbol, link = MARKETS[index]; n, s, l = name.encode(), symbol.encode(), link.encode(); assert 1 <= len(n) <= 32 and 1 <= len(s) <= 10 and len(l) <= 200, 'name, symbol and link within the lengths the program takes'
    d = bytearray(P_LEN); d[:8] = b'GLMARKT4'
    d[P_CONFIG:P_VERSION] = b''.join(limbs(pools[index]) + limbs(mints[index]) + limbs(APP) + [le(bps)] + limbs(actors[0]) + limbs(actors[1]))
    d[P_CREATED:P_OPENED] = u64(slot); d[P_BUMP] = BUMPS[index]; d[P_LENGTHS:P_LENGTHS + 3] = bytes([len(n), len(s), len(l)])
    d[P_NAME:P_NAME + len(n)] = n; d[P_SYMBOL:P_SYMBOL + len(s)] = s; d[P_LINK:P_LINK + len(l)] = l
    return bytes(d)
def after_image(before, s, slot):
    """The market account an operation must leave: the account before it, with exactly the fields the rule writes."""
    w = s['w']; d = bytearray(before); version = num(before[P_VERSION:P_PHASE]); phase = num(before[P_PHASE:P_STATE])
    d[P_VERSION:P_PHASE] = u64(version + 1); d[P_PHASE:P_STATE] = w[16][:8]; d[P_STATE:P_ANCHORS] = w[12]; d[P_ANCHORS:P_KEY] = w[24] + w[25]
    d[P_KEY:P_NONCE] = w[28]; d[P_NONCE:P_CIPHER] = w[26]; d[P_CIPHER:P_SLOT] = b''.join(w[29:36]); d[P_SLOT:P_CREATED] = u64(slot)
    if version == 0: d[P_OPENED:P_GRADUATED] = u64(slot)
    if num(w[16]) != phase: d[P_GRADUATED:P_BUMP] = u64(slot)
    return bytes(d)
def reopened(account, key, index):
    """What a holder of `key` reads out of a market account: reserves and ledgers, the state salt and the blindings of the
    two reserve notes -- or nothing, unless they open the stored state hash and both stored anchors."""
    n = lambda a, b: num(account[a:b])
    if key_commitment(key) != n(P_KEY, P_NONCE): return None
    plain = decrypt(key, n(P_NONCE, P_CIPHER), [n(P_CIPHER + 32 * i, P_CIPHER + 32 * i + 32) for i in range(7)])
    if any(v >= 2**64 for v in plain[:4]): return None
    if state_hash([n(P_CONFIG + 32 * i, P_CONFIG + 32 * i + 32) for i in range(11)], plain[:4], n(P_PHASE, P_STATE), n(P_VERSION, P_PHASE), plain[4], n(P_KEY, P_NONCE)) != n(P_STATE, P_ANCHORS): return None
    notes = [commitment(pools[index], ZERO_NULLIFIER_PUBKEY, mints[index], plain[0], plain[5]), commitment(pools[index], ZERO_NULLIFIER_PUBKEY, SOL, sum(plain[1:4]) + DUST, plain[6])]
    return plain if notes == [n(P_ANCHORS, P_ANCHORS + 32), n(P_ANCHORS + 32, P_KEY)] else None

ops_t = table('operations.tsv', 17); layout = table('execute-accounts.tsv', 6); lam = table('lamports.tsv', 5); rec = table('records.tsv', 7); dep = table('deposits.tsv', 10); created = table('created.tsv', 13)
leaf_t = table('leaves.tsv', 4); market_t = table('markets.tsv', 8)
# Every leaf of the tree, in order: the commitment computed here, the slot it was appended in, and what made it.
assert [(int(a), int(b), x, int(h, 16)) for a, b, x, h in leaf_t] == LEAVES, 'leaves.tsv: the 57 notes of the run, in order'
account = {}; history = 0; deposit_row = 0; create_row = 0; queue = 0; cost = [0, 0, 0, 0]; cu_total = 0; summary = []; roots = []
for event in EVENTS:
    slot, kind, what = event['slot'], event['kind'], event['what']; history += 1; roots.append(le(event['root'])[::-1])
    if kind == 'create':
        index = LABELS.index(what); label, bps, _, name, symbol, link = MARKETS[index]; r = created[create_row]; create_row += 1; had = PREFUNDED if index == 2 else 0
        assert r[:10] == [label, str(slot), pools[index].hex(), mints[index].hex(), actors[0].hex(), str(bps), str(BUMPS[index]), name.encode().hex(), symbol.encode().hex(), link.encode().hex()], f'{label}: created.tsv'
        assert (int(r[10]), int(r[11])) == (had, MARKET_RENT - had) and 0 < int(r[12]) < 1_400_000, f'{label}: the creator pays the rent the address does not hold yet'
        cost[0] += MARKET_RENT - had
        image = (sn / f'created-{label}.market.bin').read_bytes(); assert image == created_image(index, slot), f'{label}: the market account as created'
        account[label] = image; published.append((f'{label} market account as created', image))
        d = dep[deposit_row]; deposit_row += 1; tree_file = sn / f'{slot}-create-{label}.tree.bin'
        assert d[:7] == [str(slot), f'creation_of_{label}', '0', str(SUPPLY), str(DUST), str(DUST), '0'], f'{label}: the creation deposit'
    elif kind == 'fund':
        r = ROW[what]; d = dep[deposit_row]; deposit_row += 1; tree_file = sn / f'{slot}-fund-{r["label"]}.tree.bin'
        assert d[:7] == [str(slot), f'payment_for_{what}', str(r['who']), '0', str(r['amount']), str(r['amount']), '0'], f'{what}: the payment deposit'
    else:
        r = ROW[what]; label = r['label']; index = LABELS.index(label); s = STATE[what]; run_slot = RUN_SLOT[what]; i = NAMES.index(what); who = r['who']; actor = actors[who]; op = r['op']; row = ops_t[i]
        ni, no = s['n_in'], s['n_out']; trade = op in (BUY, SELL)
        # the market account: exactly the account before, with the fields the rule writes, as the statement proves them
        before = account[label]; image = (sn / f'{run_slot}-{what}.market.bin').read_bytes()
        assert image == after_image(before, s, run_slot), f'{what}: the market account after the operation'
        assert (num(image[P_VERSION:P_PHASE]), num(image[P_PHASE:P_STATE])) == (r['version'] + 1, r['phase'][1]), f'{what}: version and phase'
        w = s['w']
        if r['version'] > 0: assert (before[P_STATE:P_ANCHORS], before[P_ANCHORS:P_KEY], before[P_KEY:P_NONCE], num(before[P_VERSION:P_PHASE]), num(before[P_PHASE:P_STATE])) == (w[11], w[22] + w[23], w[27], r['version'], r['phase'][0]), f'{what}: the statement does not name the stored state'
        else: assert before[P_VERSION:P_CREATED] == bytes(P_CREATED - P_VERSION) and w[27] == bytes(32), f'{what}: an opening meets a market that was never opened'
        # Cold start from the account alone: decrypted here with the key of this version.
        plain = reopened(image, s['key'], index); assert plain is not None and plain == s['plain'] and plain[:4] == r['new'], f'{what}: the market account does not reopen to the state computed here'
        for other in (0 if r['version'] == 0 else keys[label, r['version']], next_pool_key(s['key']), (s['key'] + 1) % R, keys[LABELS[(index + 1) % 3], min(r['version'] + 1, 3)]):
            assert reopened(image, other, index) is None, f'{what}: another key reopens the market account'
        following = [n for n in STEPS[label] if ROW[n]['version'] == r['version'] + 1]
        if following:   # from this account and the key: the two nullifiers the market's next proof spends
            mine = [poseidon(commitment(pools[index], ZERO_NULLIFIER_PUBKEY, asset, amount, b), b, 0) for asset, amount, b in ((mints[index], plain[0], plain[5]), (SOL, sum(plain[1:4]) + DUST, plain[6]))]
            assert mine == STATE[following[0]]['nulls'][:2], f'{what}: the nullifiers derived from the market account are not the ones {following[0]} spends'
        account[label] = image; published.append((f'{what} market account', image))
        # the staged payload: format byte, application proof, shielded pool transact data; and where it was staged
        payload = (sn / f'{run_slot}-{what}.payload.bin').read_bytes(); spp_data = payload[1409:]; digest = sha(payload); stage = pda([ST_SEED, pools[index], actor, digest], APP)
        assert payload[:1] == b'\x04' and payload[1:1409] == s['data'] and 1409 < len(payload) <= 4096, f'{what}: the staged payload'
        nulls = [le(v)[::-1] for v in s['nulls']]; outs = [le(v)[::-1] for v in s['outs']]
        assert spp_data.count(w[26][::-1]) == 1 and all(spp_data.count(x) == 1 for x in nulls + outs), f'{what}: the transact data does not carry the transaction the statement names'
        published.append((f'{what} staged payload', payload))
        assert row[:8] == [str(i), what, label, str(who), str(run_slot), str(op), str(r['version'] + 1), str(r['phase'][1])], f'{what}: operation row'
        assert (int(row[8]), int(row[9]), bytes.fromhex(row[10])) == (event['leaves'], history, roots[-1]), f'{what}: leaves, history and root'
        assert (row[11], row[12], int(row[13]), int(row[14])) == (digest.hex(), stage.hex(), len(payload), -(-len(payload) // 640)), f'{what}: staging'
        cu = int(row[15]); assert 0 < cu < 1_400_000, f'{what}: compute units'; cu_total += cu
        assert row[16] == ','.join(['inline', 'inline'] + ['account0'] * (no - 2)), f'{what}: who owns the outputs'
        # accounts of `execute`: market, payer, tree, shielded pool, system, tree, records, owner signers, stage
        records = [pda([b'nullifier', tree, n], SPP) for n in nulls]
        expect = [(pools[index], 0, 1), (actor, 1, 1), (tree, 0, 1), (SPP, 0, 0), (SYSTEM, 0, 0), (tree, 0, 1)] + [(k, 0, 1) for k in records] + [(pools[index], 0, 0)] + ([(actor, 1, 0)] if trade else []) + [(stage, 0, 1)]
        got = [(bytes.fromhex(x[3]), int(x[4]), int(x[5])) for x in layout if x[0] == str(i)]
        assert got == expect and [int(x[2]) for x in layout if x[0] == str(i)] == list(range(len(expect))) and all(x[1] == what for x in layout if x[0] == str(i)), f'{what}: execute accounts'
        assert all(not signer for k, signer, _ in got if k in pools) and {k for k, signer, _ in got if signer} == {actor}, f'{what}: the actor alone signs, a market address never'
        assert len(set(records)) == ni and not set(records) & {*pools, stage, tree, *actors}, f'{what}: nullifier record addresses'
        # one nullifier record per input, created by the shielded pool, numbered in spend order
        mine = [x for x in rec if x[0] == str(i)]; assert len(mine) == ni, f'{what}: one nullifier record per input'
        for j, x in enumerate(mine):
            queue += 1
            assert x[1:3] == [what, str(j)] and (bytes.fromhex(x[3]), bytes.fromhex(x[4]), int(x[5])) == (records[j], nulls[j], RECORD_RENT), f'{what}: nullifier record {j}'
            assert bytes.fromhex(x[6]) == b'\x08' + queue.to_bytes(8, 'little') + bytes(2), f'{what}: nullifier record {j} contents'
        # lamports, to the unit: the actor pays the tree fee; the tree funds the records; nothing else moves
        m = {x[2]: (int(x[3]), int(x[4])) for x in lam if x[0] == str(i)}; assert len(m) == 8 and all(x[1] == what for x in lam if x[0] == str(i)), f'{what}: lamport rows'
        for role, name in enumerate(ROLES): assert m[name][0] - m[name][1] == (FEE if role == who else 0), f'{what}: what {name} paid'
        cost[who] += FEE
        assert m['market'] == (MARKET_RENT, MARKET_RENT) and m['stage'] == (0, 0) and m['tree'][1] - m['tree'][0] == FEE - ni * RECORD_RENT and m['sol_interface'][0] == m['sol_interface'][1], f'{what}: market rent, stage refund, tree, custody'
        summary.append({'name': what, 'market': label, 'actor': ROLES[who], 'operation': op, 'slot': run_slot, 'window': r['window'], 'version': r['version'] + 1, 'phase': r['phase'][1], 'leaves': event['leaves'], 'history': history, 'compute_units': cu, 'staged_bytes': len(payload)})
        tree_file = sn / f'{run_slot}-{what}.tree.bin'
    if kind != 'run': assert (int(d[7]), int(d[8]), bytes.fromhex(d[9])) == (event['leaves'], history, roots[-1]), f'{what}: leaves, history and root after the deposit'
    # the tree account after this write holds the root computed here, and every root before it
    data = tree_file.read_bytes(); assert len(data) == 40080 and all(data.count(x) >= 1 for x in roots), f'{what}: the tree account does not hold the roots computed here'
    published.append((f'{kind} {what} tree account', data))
assert (deposit_row, create_row, queue, history) == (9, 3, 42, 25) and len(rec) == 42 and (sn / 'queue.txt').read_text().split() == [str(n) for n in range(1, 43)], 'deposits, creations, nullifier queue numbers and roots'
assert len(lam) == 16 * 8 and len(layout) == sum(8 + STATE[n]['n_in'] + (1 if ROW[n]['op'] in (BUY, SELL) else 0) for n in NAMES) and len(ops_t) == 16, 'row counts'
# where each market ended, and that no market account was touched by an operation of another market
for i, label in enumerate(LABELS):
    last = STEPS[label][-1]; final = (sn / f'final-{label}.market.bin').read_bytes(); assert final == account[label], f'{label}: the market account at the end is not what its last operation left'
    graduated = [RUN_SLOT[n] for n in STEPS[label] if ROW[n]['flags'][6]]; created_slot = [s for s, k, x in SCHEDULE if k == 'create' and x == label][0]
    assert market_t[i] == [label, pools[i].hex(), str(len(STEPS[label])), str(ROW[last]['phase'][1]), str(created_slot), str(RUN_SLOT[STEPS[label][0]]), str(graduated[0] if graduated else 0), str(RUN_SLOT[last])], f'{label}: markets.tsv'
    assert (num(final[P_VERSION:P_PHASE]), num(final[P_CREATED:P_OPENED]), num(final[P_OPENED:P_GRADUATED]), num(final[P_GRADUATED:P_BUMP]), num(final[P_SLOT:P_CREATED])) == (len(STEPS[label]), created_slot, RUN_SLOT[STEPS[label][0]], graduated[0] if graduated else 0, RUN_SLOT[last]), f'{label}: where the market ended'
assert [num(account[l][P_VERSION:P_PHASE]) for l in LABELS] == [10, 3, 3] and [num(account[l][P_PHASE:P_STATE]) for l in LABELS] == [1, 0, 0], 'versions and phases at the end'
# what the run cost each wallet: what it deposited, the tree fee of each of its operations, and for the creator the rent
for role, name in enumerate(ROLES):
    paid_in = sum(ROW[n]['amount'] for n in FUNDED if ROW[n]['who'] == role) + (3 * DUST if role == 0 else 0); fees = FEE * sum(1 for n in NAMES if ROW[n]['who'] == role)
    assert [int(v) for v in info[f'cost_{name}']] == [paid_in + cost[role], paid_in, fees] and cost[role] == fees + (3 * MARKET_RENT - PREFUNDED if role == 0 else 0), f'what the run cost {name}'
# the stranger's payload: the valid application proof and a transact for the stranger's own transaction
stranger_payload = (sn / 'stranger_open.payload.bin').read_bytes(); assert stranger_payload[:1] == b'\x04' and stranger_payload[1:1409] == STRANGER['data'] and stranger_payload[1409:].count(STRANGER['w'][26][::-1]) == 1, 'the stranger\'s payload'
published.append(('stranger payload', stranger_payload))
# ----- refusals: this table is the checker's own -----
# (name, error code, what it met: a market at a version or the stage of the run, slot)
REFUSED = [
    ('unknown_instruction_0', 7200, 'nothing', 70),
    ('unknown_instruction_6', 7200, 'nothing', 70),
    ('unknown_instruction_7', 7200, 'nothing', 70),
    ('unknown_instruction_8', 7200, 'nothing', 70),
    ('unknown_instruction_9', 7200, 'nothing', 70),
    ('unknown_instruction_10', 7200, 'nothing', 70),
    ('unknown_instruction_12', 7200, 'nothing', 70),
    ('unknown_instruction_255', 7200, 'nothing', 70),
    ('instruction_without_data', 7200, 'nothing', 70),
    ('stage_for_a_market_that_does_not_exist', 7221, 'nothing', 70),
    ('create_with_a_fee_of_0_basis_points', 7230, 't300@creation', 70),
    ('create_with_a_fee_of_100_basis_points', 7230, 't300@creation', 70),
    ('create_with_a_fee_of_250_basis_points', 7230, 't300@creation', 70),
    ('create_with_a_fee_of_299_basis_points', 7230, 't300@creation', 70),
    ('create_with_a_fee_of_301_basis_points', 7230, 't300@creation', 70),
    ('create_with_a_fee_of_500_basis_points', 7230, 't300@creation', 70),
    ('create_with_a_fee_of_10000_basis_points', 7230, 't300@creation', 70),
    ('create_without_a_name', 7230, 't300@creation', 70),
    ('create_with_a_name_of_33_bytes', 7230, 't300@creation', 70),
    ('create_without_a_symbol', 7230, 't300@creation', 70),
    ('create_with_a_symbol_of_11_bytes', 7230, 't300@creation', 70),
    ('create_with_a_link_of_201_bytes', 7230, 't300@creation', 70),
    ('create_with_a_name_that_is_not_text', 7230, 't300@creation', 70),
    ('create_with_a_line_break_in_the_name', 7230, 't300@creation', 70),
    ('create_with_a_delete_character_in_the_name', 7230, 't300@creation', 70),
    ('create_with_a_control_character_above_ascii_in_the_name', 7230, 't300@creation', 70),
    ('create_with_small_letters_in_the_symbol', 7230, 't300@creation', 70),
    ('create_with_a_space_in_the_symbol', 7230, 't300@creation', 70),
    ('create_with_a_dollar_sign_in_the_symbol', 7230, 't300@creation', 70),
    ('create_with_a_letter_above_ascii_in_the_symbol', 7230, 't300@creation', 70),
    ('create_with_a_link_that_is_not_text', 7230, 't300@creation', 70),
    ('create_with_a_control_character_in_the_link', 7230, 't300@creation', 70),
    ('create_with_a_byte_after_the_link', 7230, 't300@creation', 70),
    ('create_with_a_byte_missing', 7230, 't300@creation', 70),
    ('create_with_no_lengths', 7230, 't300@creation', 70),
    ('create_without_the_creators_signature', 7231, 't300@creation', 70),
    ('create_with_another_token_program', 7231, 't300@creation', 70),
    ('create_with_a_mint_that_cannot_be_written', 7231, 't300@creation', 70),
    ('create_with_an_account_missing', 7230, 't300@creation', 70),
    ('create_at_the_address_of_another_mint', 7234, 't300@creation', 70),
    ('create_with_the_market_address_marked_as_signer', 7234, 't300@creation', 70),
    ('create_by_a_trader_who_cannot_mint', 7233, 't300@creation', 70),
    ('create_by_the_platform_who_cannot_mint', 7233, 't300@creation', 70),
    ('create_with_one_unit_less_than_the_supply', 7232, 't300@creation', 70),
    ('create_with_one_unit_more_than_the_supply', 7232, 't300@creation', 70),
    ('create_with_five_decimals', 7232, 't300@creation', 70),
    ('create_with_nine_decimals', 7232, 't300@creation', 70),
    ('create_with_a_freeze_authority', 7232, 't300@creation', 70),
    ('create_with_a_mint_that_is_not_initialized', 7232, 't300@creation', 70),
    ('create_with_a_mint_of_another_program', 7232, 't300@creation', 70),
    ('create_with_a_mint_account_of_another_size', 7232, 't300@creation', 70),
    ('create_after_the_mint_authority_was_given_up', 7233, 't300@creation', 70),
    ('create_with_the_mint_authority_of_somebody_else', 7233, 't300@creation', 70),
    ('create_t300_twice', 7234, 't300@0', 70),
    ('unopened_market_given_a_buy', 7204, 't300@0', 140),
    ('unopened_market_given_a_sell', 7204, 't300@0', 140),
    ('unopened_market_given_a_claim_of_the_platform', 7204, 't300@0', 140),
    ('unopened_market_given_a_claim_of_the_creator', 7204, 't300@0', 140),
    ('open_unknown_operation', 7206, 't300@0', 140),
    ('open_other_market_address', 7202, 't300@0', 140),
    ('open_other_mint', 7202, 't300@0', 140),
    ('open_other_application', 7202, 't300@0', 140),
    ('open_with_the_fee_of_tier_200', 7202, 't300@0', 140),
    ('open_with_the_fee_of_tier_400', 7202, 't300@0', 140),
    ('open_other_creator', 7202, 't300@0', 140),
    ('open_other_platform', 7202, 't300@0', 140),
    ('open_at_version_one', 7205, 't300@0', 140),
    ('open_from_the_pool_phase', 7205, 't300@0', 140),
    ('open_into_the_pool_phase', 7208, 't300@0', 140),
    ('open_into_a_phase_that_does_not_exist', 7206, 't300@0', 140),
    ('open_with_a_prior_key_commitment', 7214, 't300@0', 140),
    ('open_tampered_proof', 7208, 't300@0', 140),
    ('open_window_too_wide', 7206, 't300@0', 140),
    ('open_statement_naming_the_platform', 7207, 't300@0', 140),
    ('open_signed_by_the_platform', 7203, 't300@0', 140),
    ('open_statement_naming_a_trader', 7207, 't300@0', 140),
    ('open_signed_by_a_trader', 7203, 't300@0', 140),
    ('open_before_window', 7206, 't300@0', 139),
    ('open_after_window', 7206, 't300@0', 173),
    ('replay_t300_open', 7220, 't300@1', 141),
    ('create_t200_twice', 7234, 't200@0', 150),
    ('buy_tampered_proof', 7208, 't300@1', 180),
    ('buy_window_too_wide', 7206, 't300@1', 180),
    ('buy_unknown_operation', 7206, 't300@1', 180),
    ('buy_into_a_phase_that_does_not_exist', 7206, 't300@1', 180),
    ('opened_market_given_an_opening', 7220, 't300@1', 180),
    ('buy_with_the_fee_of_tier_200', 7202, 't300@1', 180),
    ('buy_version_changed', 7205, 't300@1', 180),
    ('buy_prior_state_changed', 7205, 't300@1', 180),
    ('buy_prior_base_anchor_changed', 7205, 't300@1', 180),
    ('buy_prior_quote_anchor_changed', 7205, 't300@1', 180),
    ('buy_from_the_pool_phase', 7205, 't300@1', 180),
    ('buy_prior_key_commitment_changed', 7214, 't300@1', 180),
    ('buy_statement_that_is_a_sell', 7208, 't300@1', 180),
    ('buy_successor_changed', 7208, 't300@1', 180),
    ('buy_claiming_a_graduation', 7208, 't300@1', 180),
    ('buy_intent_changed', 7208, 't300@1', 180),
    ('buy_new_base_anchor_changed', 7208, 't300@1', 180),
    ('buy_new_quote_anchor_changed', 7208, 't300@1', 180),
    ('buy_private_transaction_hash_changed', 7208, 't300@1', 180),
    ('buy_next_key_commitment_changed', 7208, 't300@1', 180),
    ('buy_ciphertext_element_0_changed', 7208, 't300@1', 180),
    ('buy_ciphertext_element_1_changed', 7208, 't300@1', 180),
    ('buy_ciphertext_element_2_changed', 7208, 't300@1', 180),
    ('buy_ciphertext_element_3_changed', 7208, 't300@1', 180),
    ('buy_ciphertext_element_4_changed', 7208, 't300@1', 180),
    ('buy_ciphertext_element_5_changed', 7208, 't300@1', 180),
    ('buy_ciphertext_element_6_changed', 7208, 't300@1', 180),
    ('buy_payload_format_0', 7225, 't300@1', 180),
    ('buy_payload_format_1', 7225, 't300@1', 180),
    ('buy_payload_format_2', 7225, 't300@1', 180),
    ('buy_payload_format_3', 7225, 't300@1', 180),
    ('buy_payload_format_5', 7225, 't300@1', 180),
    ('buy_transact_hash_changed', 7211, 't300@1', 180),
    ('buy_reserve_outputs_swapped', 7211, 't300@1', 180),
    ('buy_public_withdrawal_smuggled', 7211, 't300@1', 180),
    ('buy_data_hash_set', 7211, 't300@1', 180),
    ('buy_message_smuggled', 7211, 't300@1', 180),
    ('buy_ring_data_hash_set', 7211, 't300@1', 180),
    ('buy_output_dropped', 7211, 't300@1', 180),
    ('buy_input_dropped', 7211, 't300@1', 180),
    ('buy_duplicate_nullifier', 7211, 't300@1', 180),
    ('buy_nullifier_of_zero', 7211, 't300@1', 180),
    ('buy_first_reserve_output_changed', 7211, 't300@1', 180),
    ('buy_second_reserve_output_changed', 7211, 't300@1', 180),
    ('buy_actor_output_changed', 7008, 't300@1', 180),
    ('buy_actor_output_of_zero', 7211, 't300@1', 180),
    ('buy_actor_output_repeats_a_reserve_note', 7211, 't300@1', 180),
    ('buy_second_tree_context', 7211, 't300@1', 180),
    ('buy_input_tree_index_changed', 7211, 't300@1', 180),
    ('buy_proof_shape_of_an_opening', 7211, 't300@1', 180),
    ('buy_custom_ring_rail', 7211, 't300@1', 180),
    ('buy_expiry_changed', 7008, 't300@1', 180),
    ('buy_extra_account', 7212, 't300@1', 180),
    ('buy_owner_signers_swapped', 7212, 't300@1', 180),
    ('buy_foreign_tree', 7212, 't300@1', 180),
    ('buy_second_tree_differs', 7212, 't300@1', 180),
    ('buy_foreign_shielded_pool_program', 7212, 't300@1', 180),
    ('buy_foreign_system_program', 7201, 't300@1', 180),
    ('buy_tree_not_writable', 7212, 't300@1', 180),
    ('buy_first_owner_signer_is_another_market', 7212, 't300@1', 180),
    ('buy_second_owner_signer_is_another_wallet', 7212, 't300@1', 180),
    ('buy_record_is_the_market_itself', 7212, 't300@1', 180),
    ('buy_record_is_the_tree', 7212, 't300@1', 180),
    ('buy_record_is_another_market', 7212, 't300@1', 180),
    ('buy_record_is_a_wallet', 7046, 't300@1', 180),
    ('buy_record_not_writable', 7212, 't300@1', 180),
    ('buy_record_marked_signer', 7212, 't300@1', 180),
    ('buy_duplicate_nullifier_record', 7212, 't300@1', 180),
    ('buy_foreign_nullifier_record', 7046, 't300@1', 180),
    ('buy_second_tree_of_the_shielded_pool', 7212, 't300@1', 180),
    ('buy_tree_in_other_hands', 7212, 't300@1', 180),
    ('stage_too_short_for_transact_data', 7223, 't300@1', 180),
    ('stage_for_a_program_account_that_is_not_a_market', 7221, 't300@1', 180),
    ('stage_for_a_program_account_of_another_size', 7221, 't300@1', 180),
    ('buy_signed_by_another_trader', 7203, 't300@1', 180),
    ('buy_statement_naming_another_trader', 7208, 't300@1', 180),
    ('execute_without_actor_signature', 7221, 't300@1', 180),
    ('market_marked_signer', 7221, 't300@1', 180),
    ('market_not_writable', 7201, 't300@1', 180),
    ('stage_of_another_actor', 7221, 't300@1', 180),
    ('stage_begin_twice', 7222, 't300@1', 180),
    ('stage_with_another_magic_in_its_header', 7222, 't300@1', 180),
    ('stage_with_another_owner_in_its_header', 7222, 't300@1', 180),
    ('stage_with_another_market_in_its_header', 7222, 't300@1', 180),
    ('stage_with_another_digest_in_its_header', 7222, 't300@1', 180),
    ('stage_write_past_length', 7224, 't300@1', 180),
    ('stage_cancel_by_other_actor', 7221, 't300@1', 180),
    ('stage_write_by_other_actor', 7221, 't300@1', 180),
    ('stage_cancelled', 7222, 't300@1', 180),
    ('stage_expired', 7224, 't300@1', 213),
    ('stage_write_out_of_order', 7224, 't300@1', 180),
    ('stage_incomplete', 7224, 't300@1', 180),
    ('stage_content_mismatch', 7225, 't300@1', 180),
    ('stage_expiry_too_far', 7223, 't300@1', 180),
    ('stage_expiry_not_in_the_future', 7223, 't300@1', 180),
    ('stage_longer_than_the_maximum', 7223, 't300@1', 180),
    ('stage_write_of_641_bytes', 7223, 't300@1', 180),
    ('stage_write_of_no_bytes', 7223, 't300@1', 180),
    ('stage_write_after_expiry', 7223, 't300@1', 213),
    ('buy_before_window', 7206, 't300@1', 179),
    ('buy_after_window', 7206, 't300@1', 213),
    ('replay_t300_buy_a', 7205, 't300@2', 181),
    ('open_by_a_stranger_with_valid_proofs', 7207, 't200@0', 220),
    ('t300_buy_given_to_the_t200_market', 7202, 't200@0', 220),
    ('t300_opening_given_to_the_t200_market', 7202, 't200@0', 220),
    ('replay_t200_open', 7220, 't200@1', 221),
    ('direct_spend_market_unsigned', 7009, 't300@2', 230),
    ('direct_spend_actor_as_owner', 7008, 't300@2', 230),
    ('replay_t300_buy_b', 7205, 't300@3', 231),
    ('create_t400_twice', 7234, 't400@0', 240),
    ('replay_t200_buy', 7205, 't200@2', 251),
    ('replay_t300_sell_a', 7205, 't300@4', 261),
    ('replay_t400_open', 7220, 't400@1', 281),
    ('creator_claim_signed_by_a_trader', 7203, 't300@4', 290),
    ('creator_claim_statement_naming_a_trader', 7208, 't300@4', 290),
    ('creator_claim_signed_by_the_platform', 7203, 't300@4', 290),
    ('creator_claim_statement_naming_the_platform', 7208, 't300@4', 290),
    ('creator_claim_statement_that_is_the_platforms', 7208, 't300@4', 290),
    ('replay_t300_claim_creator', 7205, 't300@5', 291),
    ('t200_buy_given_to_the_t400_market', 7202, 't400@1', 310),
    ('stage_of_another_market', 7221, 't400@1', 310),
    ('replay_t400_buy', 7205, 't400@2', 311),
    ('graduation_hidden_by_the_statement', 7208, 't300@5', 320),
    ('graduation_ciphertext_changed', 7208, 't300@5', 320),
    ('replay_t300_buy_to_graduation', 7205, 't300@6', 321),
    ('replay_t200_sell_all', 7205, 't200@3', 331),
    ('pool_buy_from_the_curve_phase', 7205, 't300@6', 350),
    ('pool_buy_back_into_the_curve_phase', 7208, 't300@6', 350),
    ('replay_t300_pool_buy', 7205, 't300@7', 351),
    ('replay_t400_sell_all', 7205, 't400@3', 361),
    ('replay_t300_pool_sell', 7205, 't300@8', 371),
    ('platform_claim_signed_by_the_creator', 7203, 't300@8', 380),
    ('replay_t300_claim_platform', 7205, 't300@9', 381),
    ('replay_t300_claim_creator_again', 7205, 't300@10', 422),
]
ref = table('refusals.tsv', 5)
assert [(r[0], int(r[1]), r[2], int(r[3])) for r in ref] == REFUSED and len({r[0] for r in ref}) == len(REFUSED), 'refusals differ from the expected table'
assert all(0 < int(r[4]) < 1_400_000 for r in ref), 'compute units of a refusal'
CODE = {name: code for name, code, _, _ in REFUSED}; MET = {name: state for name, _, state, _ in REFUSED}
# Its shape, by rule. A replayed payload meets the market one version on: an opening is refused as such, anything else as stale.
for name in NAMES:
    r = ROW[name]; assert (CODE[f'replay_{name}'], MET[f'replay_{name}']) == (7220 if r['op'] == OPEN else 7205, f'{r["label"]}@{r["version"] + 1}'), f'replay_{name}'
# Nothing but the creator's opening is accepted by a market that was never opened, and the valid opening of a stranger is refused for who it is from.
assert [n for n, c2, *_ in REFUSED if c2 == 7204] == [f'unopened_market_given_{x}' for x in ('a_buy', 'a_sell', 'a_claim_of_the_platform', 'a_claim_of_the_creator')], 'refusals of an unopened market'
assert [n for n, c2, *_ in REFUSED if c2 == 7207] == ['open_statement_naming_the_platform', 'open_statement_naming_a_trader', 'open_by_a_stranger_with_valid_proofs'] and MET['open_by_a_stranger_with_valid_proofs'] == 't200@0', 'refusals of an opening that is not the creator\'s'
# A statement of one market is refused by another as not being about it.
for name in ('t300_buy_given_to_the_t200_market', 't300_opening_given_to_the_t200_market', 't200_buy_given_to_the_t400_market'): assert CODE[name] == 7202, name
# Whoever is named must sign: an opening, a trade and both claims were each tried with another signer.
assert [n for n, c2, *_ in REFUSED if c2 == 7203] == ['open_signed_by_the_platform', 'open_signed_by_a_trader', 'buy_signed_by_another_trader', 'creator_claim_signed_by_a_trader', 'creator_claim_signed_by_the_platform', 'platform_claim_signed_by_the_creator'], 'refusals of a signer who is not the one named'
BY_CODE = {}
for _, code, _, _ in REFUSED: BY_CODE[code] = BY_CODE.get(code, 0) + 1
# 70xx are the shielded pool's own: 7008 a proof that does not cover the data or the signer, 7009 a reserve owner that
# did not sign, 7046 a record that is not the nullifier's.
IN_CPI = ['buy_expiry_changed', 'buy_actor_output_changed', 'buy_foreign_nullifier_record', 'buy_record_is_a_wallet']; DIRECT = ['direct_spend_market_unsigned', 'direct_spend_actor_as_owner']
assert sorted(n for n, c2, *_ in REFUSED if 7000 <= c2 < 7100) == sorted(IN_CPI + DIRECT) and (BY_CODE[7008], BY_CODE[7009], BY_CODE[7046]) == (3, 1, 2), 'refusals by the shielded pool'
assert all(7200 <= c2 <= 7236 for c2 in BY_CODE if c2 >= 7100), 'error codes of revision 4'

# ----- the test's own log and the programs' logs -----
run = (e / 'runtime.txt').read_text()
assert 'test result: ok. 1 passed; 0 failed' in run, 'the test did not pass'
made_lines = re.findall(r'^GHOST V47B MARKET CREATED (\w+) fee_bps=(\d+) slot=(\d+) account_bytes=1040 rent_paid_by_creator=(\d+) mint_authority=given_up compute_units=(\d+)$', run, re.M)
assert [x[:4] for x in made_lines] == [(r[0], r[5], r[1], r[11]) for r in created] and [x[4] for x in made_lines] == [r[12] for r in created], 'market created lines'
done = re.findall(r'^GHOST V47B EXECUTED (\w+) actor=(\w+) slot=(\d+) version=(\d+) phase=(\d) leaves=(\d+) history=(\d+) nullifier_records=(\d) owner_signers=(\d) staged_bytes=(\d+) writes=(\d+) compute_units=(\d+)$', run, re.M)
assert [tuple(d) for d in done] == [(s['name'], s['actor'], str(s['slot']), str(s['version']), str(s['phase']), str(s['leaves']), str(s['history']), str(STATE[s['name']]['n_in']), '2' if s['operation'] in (BUY, SELL) else '1',
                                     str(s['staged_bytes']), str(-(-s['staged_bytes'] // 640)), str(s['compute_units'])) for s in summary], 'executed lines and operation rows differ'
said = re.findall(r'^GHOST V47B REFUSED (\w+) code=(\d+) at=(\S+) slot=(\d+)$', run, re.M)
assert [(a, int(b), c2, int(d)) for a, b, c2, d in said] == REFUSED, 'refusal lines and table differ'
proved = re.findall(r'^GHOST V47B SHIELDED POOL PROOF MADE (\w+) rail=ConfidentialSigner inputs=(\d) outputs=(\d) owner_signers=(\d) history=(\d+) bytes=(\d+)$', run, re.M)
assert [(a, int(b), int(c2), int(f)) for a, b, c2, _, _, f in proved] == [(n, STATE[n]['n_in'], STATE[n]['n_out'], s['staged_bytes'] - 1409) for n, s in zip(NAMES, summary)], 'shielded pool proofs made, one per operation, each for the tree as it was'
assert [int(h) for *_, h, _ in proved] == [s['history'] - 1 for s in summary], 'every shielded pool proof was made against the newest root'
assert f'GHOST V47B STAGE CANCELLED refund={STAGE_RENT} bytes=' in run and re.findall(r'^GHOST V47B GRADUATED (\w+) slot=(\d+) version=(\d+)$', run, re.M) == [('t300', '320', '6')], 'stage cancel and graduation lines'
reopened_lines = re.findall(r'^GHOST V47B MARKET ACCOUNT REOPENED (\w+) version=(\d+) phase=(\d) reserve_notes=2 next_proof_spends_them=(\w+) wrong_keys_refused=4$', run, re.M)
assert reopened_lines == [(n, str(ROW[n]['version'] + 1), str(ROW[n]['phase'][1]), 'true' if n != STEPS[ROW[n]['label']][-1] else 'false') for n in NAMES], 'market accounts reopened by the test, four wrong keys refused each'
assert f'GHOST V47B LIFECYCLE SETTLED markets=3 operations=16 refused={len(REFUSED)} deposits=9 leaves=57 history=25 nullifier_records=42 graduated=1 market_accounts_reopened=16' in run, 'final line of the test'
# What the programs themselves logged. A market is created three times and a checkpoint written sixteen times, in the
# order of the schedule, and never in a refused attempt.
logged = lambda text: len(re.findall(r'Program log: ' + re.escape(text), run))
assert re.findall(r'Program log: GHOST_V47_MARKET_CREATED fee_bps=(\d+)$', run, re.M) == ['300', '200', '400'], 'markets created, as the program logged them'
written = re.findall(r'Program log: GHOST_V47_CHECKPOINT_WRITTEN operation=(\d) version=(\d+) phase=(\d)$', run, re.M)
assert written == [(str(ROW[n]['op']), str(ROW[n]['version'] + 1), str(ROW[n]['phase'][1])) for n in NAMES], 'checkpoint writes logged by the program'
# The application proof is accepted in the sixteen operations and in every attempt refused after it: by the transact
# data rule (7211), by the account rule (7212), or by the shielded pool inside the CPI. The CPI is entered in the
# sixteen operations and in those attempts, and returns sixteen times.
later = BY_CODE[7211] + BY_CODE[7212]
assert (logged('GHOST_V47_APPLICATION_PROOF_ACCEPTED'), logged('GHOST_V47_CPI_ENTER'), logged('GHOST_V47_CPI_RETURNED'), logged('GHOST_V47_GRADUATED')) == (16 + later + len(IN_CPI), 16 + len(IN_CPI), 16, 1), 'program log counts'
assert 'GHOST_V46' not in run and 'GHOST_V47A' not in run, 'a log line of an earlier revision'
# In the program's log a state write always follows a returned CPI, a graduation is logged between the two, and an
# entered CPI either returns or ends the attempt.
order = ''.join({'CPI_ENTER': 'E', 'CPI_RETURNED': 'R', 'GRADUATED': 'G', 'CHECKPOINT_WRITTEN': 'W'}[x] for x in re.findall(r'Program log: GHOST_V47_(CPI_ENTER|CPI_RETURNED|GRADUATED|CHECKPOINT_WRITTEN)', run))
assert re.fullmatch(r'(E(RG?W)?)*', order) and order.count('ERW') == 15 and order.count('ERGW') == 1, 'order of the program log'
failed = lambda program, code: len(re.findall(r'Program ' + program + r' failed: custom program error: ' + hex(code) + r'\b', run))
SPP58 = 'ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW'; APP58 = '6YMEjhBqVTMaSRWcmVkLrnHZ22FWEDJEpTeonAg8GKSy'; assert b58(APP58) == APP, 'the program id as the runtime prints it'
assert (failed(SPP58, 7008), failed(SPP58, 7046), failed(SPP58, 7009)) == (3, 2, 1), 'refusals by the shielded pool, as it logged them'
# Every refusal of revision 4 itself is in the runtime's log with its code, as often as the table has it; the staging
# steps of refused attempts add none.
for code, count in sorted(BY_CODE.items()):
    inside = sum(1 for n in IN_CPI if CODE[n] == code)
    if 7200 <= code: assert failed(APP58, code) == count, f'error {code}: {failed(APP58, code)} in the log, {count} in the table'
    elif inside: assert failed(APP58, code) == inside, f'error {code} of the shielded pool passed on by revision 4'
# ----- revision 4 writes seven forms of log line and nothing else -----
# Each log line is attributed to the program that was running when it was written, from the runtime's own invoke,
# success and failed lines. The only numbers revision 4 may log are a fee tier, an operation, a version, a phase and a
# refunded rent: all public.
FORMS = [r'GHOST_V47_MARKET_CREATED fee_bps=(?:200|300|400)', r'GHOST_V47_APPLICATION_PROOF_ACCEPTED', r'GHOST_V47_CPI_ENTER', r'GHOST_V47_CPI_RETURNED', r'GHOST_V47_GRADUATED',
         r'GHOST_V47_CHECKPOINT_WRITTEN operation=[0-4] version=\d+ phase=[01]', r'GHOST_V47_RENT_REFUNDED (\d+)']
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
for kind, text in own: assert kind == 'log' and any(re.fullmatch(form, text) for form in FORMS), f'revision 4 wrote a line that is not one of its seven forms: {text[:60]!r}'
assert len(own) == len(re.findall(r'Program log: GHOST_V47_', run)) == 3 + 16 * 5 + 1 + 1 + later + 2 * len(IN_CPI), 'a GHOST log line was not written by revision 4 itself, or one is missing'
refunds = sorted(int(re.fullmatch(FORMS[6], text).group(1)) for _, text in own if text.startswith('GHOST_V47_RENT_REFUNDED'))
assert refunds == [STAGE_RENT] * 17, 'rent refunds logged by the program: sixteen executed stages and one cancelled'
# ----- nothing the run put on the simulated chain contains a hidden value in the clear -----
# Public by design and therefore not searched for: addresses, operations, slots, versions, phases, names, rents and
# fees, the state a market opens with, the amount at which a curve graduates, and what a buyer deposited to pay with
# (in this run a buyer deposits exactly its payment, in public; V46E1 showed how a wallet funds itself without that).
# Each hidden number is searched as 8 bytes in both byte orders in every market account, staged payload and tree
# account, and as a decimal number in every log line of the programs; each field element as 32 bytes in both byte
# orders and as hex in the log lines.
public_numbers = {SUPPLY, GRADUATION, RECORD_RENT, MARKET_RENT, STAGE_RENT, FEE, PREFUNDED, WALLET}
program_lines = '\n'.join(l for l in run.splitlines() if re.search(r'Program (log|data|return): |Program \w+ (invoke|success|failed|consumed)', l))
assert program_lines.count('Program log: GHOST_V47_') == len(own), 'the program log lines are not in the runtime log'
searched = 0
for label, value, width in secrets:
    if width == 8 and (value in public_numbers or value < 2**16): continue
    for pattern in {value.to_bytes(width, 'little'), value.to_bytes(width, 'big')}:
        for where, data in published: assert pattern not in data, f'{label} appears in the clear in the {where}'
    texts = [str(value)] if width == 8 else [value.to_bytes(32, 'big').hex(), value.to_bytes(32, 'little').hex()]
    for text in texts: assert not re.search(r'(?<![0-9a-f])' + text + r'(?![0-9a-f])', program_lines), f'{label} appears in a program log line'
    searched += 1
assert searched >= 230 and len(published) == 3 + 16 * 4 + 25 + 1 + 2, f'{searched} hidden values searched for in {len(published)} published objects'
# ----- the program that ran -----
build = (e / 'build-sbf.txt').read_text()
assert not re.search(r'overflows the maximum allowed frame space|overwrites values in the frame', build) and not re.search(r'^error', build, re.M), 'SBF build log'
elf = (c / 'sbf/ghost_atomic_cpi_gate.so').read_bytes(); elf_sha = hashlib.sha256(elf).hexdigest()
assert (e / 'program.sha256').read_text().split() == [elf_sha, 'sbf/ghost_atomic_cpi_gate.so'], 'the program that ran is the one that was built'
# Log texts, seeds and the verifying key are in the ELF as they are; an 8-byte tag and the platform address are loaded
# as 32-bit immediates, so their four-byte pieces are.
for marker in (b'GHOST_V47_CHECKPOINT_WRITTEN', b'GHOST_V47_MARKET_CREATED', b'ghost-v47-launch-pool', b'ghost-v47-launch-stage', VERIFYING_KEY[:64], b'GLMA', b'RKT4', b'GLST', b'AGE4', *(actors[1][i:i + 4] for i in range(0, 32, 4))):
    assert marker in elf, 'the ELF does not carry a marker of revision 4'
for marker in (b'GHOST_V46', b'GDRPOOL', b'ghost-v46'): assert marker not in elf, 'the ELF carries a marker of an earlier revision'

status = {
    'release': 'BLOCKED', 'suite_revision': 'V47B',
    'scope': 'revision 4, the launch program, under Mollusk with the pinned shielded pool ELF: three markets created, opened by their creator and run interleaved on one shielded tree, sixteen operations each settled with its application proof and a shielded pool proof made during the run; synthetic keys, seeded verifying key; no validator, no signatures, no transaction fees',
    'launch_program': 'PASSED_LOCAL_MOLLUSK_ONLY', 'relation_and_verifying_key': 'V47A FIX1 launch-profile relation, 36 public fields, seeded test key',
    'numbers_settled': 'the sixteen transitions V47A FIX1 proved, number for number; only the slots differ',
    'owner_decisions_built_in': {'who_opens_a_market': 'the creator alone', 'creator_share_after_graduation': '30 percent, proven and claimed by the creator', 'platform_address': 'a constant of the program build'},
    'markets': [{'label': label, 'fee_bps': bps, 'operations': len(STEPS[label]), 'phase': int(num(account[label][P_PHASE:P_STATE])), 'graduated': bool(num(account[label][P_GRADUATED:P_BUMP]))} for label, bps, *_ in MARKETS],
    'operations_settled': 16, 'operations': summary, 'market_accounts_decrypted_here': 16, 'wrong_keys_refused_per_market_account': 4,
    'refused': len(REFUSED), 'refused_by_error_code': {str(k): v for k, v in sorted(BY_CODE.items())}, 'refused_by_shielded_pool': len(IN_CPI) + len(DIRECT),
    'valid_proofs_refused_for_who_they_are_from': 1, 'application_proofs': 17, 'shielded_pool_proofs_made_during_the_run': 17,
    'hidden_values_searched_in_accounts_payloads_and_program_logs': searched, 'hidden_values_found_in_the_clear': 0,
    'program_log_forms': len(FORMS), 'program_log_lines_of_revision_4': len(own), 'program_log_lines_outside_those_forms': 0,
    'public_after_each_operation': 'market, actor, operation, slot, version, phase, key commitment, nonce, ciphertext',
    'public_in_this_run_only': 'what a buyer deposits to pay with (exact public deposits; private funding is V46E1)',
    'leaves': 57, 'root_history': 25, 'nullifier_records': 42, 'market_account_bytes': P_LEN, 'custody_lamports': CUSTODY, 'custody_unchanged_by_market_operations': True, 'nullifier_addresses_prefunded': False,
    'lamports_spent': {name: {'in_all': int(info[f'cost_{name}'][0]), 'deposited': int(info[f'cost_{name}'][1]), 'tree_fees': int(info[f'cost_{name}'][2])} for name in ROLES},
    'rents': {'market_account': MARKET_RENT, 'stage_account_refunded': STAGE_RENT, 'nullifier_record_paid_by_the_tree': RECORD_RENT}, 'tree_fee_per_operation': FEE,
    'compute_units_max': max(s['compute_units'] for s in summary), 'compute_units_total': cu_total, 'compute_unit_limit': 1_400_000,
    'program_sha256': elf_sha, 'program_source_sha256': hashlib.sha256((c / 'program/src/lib.rs').read_bytes()).hexdigest(),
    'verifying_key_sha256': hashlib.sha256(VERIFYING_KEY).hexdigest(), 'verifying_key_setup': 'seeded',
    'failed_instruction_rollback': 'NOT_SHOWN_BY_MOLLUSK', 'signatures': 'NOT_VERIFIED_BY_MOLLUSK', 'shielded_pool_registration_of_a_new_mint': 'NOT_EXECUTED',
    'signed_ledger_for_revision_4': 'NOT_EXECUTED', 'orders_and_the_service_that_proves_for_everybody': 'NOT_BUILT', 'independent_audit': 'NOT_PERFORMED'}
(e / 'gate-status.json').write_text(json.dumps(status, indent=2) + '\n')
print(f'GHOST V47B the checker decrypted 16 market accounts, rebuilt 25 roots, matched {len(REFUSED)} refusals and searched {searched} hidden values in {len(published)} objects')
print('GHOST V47B SNAPSHOT RECONCILIATION MATCHED -- LOCAL CHECKER ONLY')
V47B_CHECK_PY
(cd "$C" && sha256sum LAUNCH.md LAUNCH-PROGRAM.md spp.so token.so check.py tools/xark program/{Cargo.toml,Cargo.lock,src/lib.rs} verifier/{Cargo.toml,src/lib.rs,verifying_key.solana.bin} host/{Cargo.toml,Cargo.lock,tests/launch_lifecycle.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} > evidence/sources.sha256)
for pin in '5657618822a2caf1150ea3bdb5dbc9bbbddbdacfaa2fc8f707ed89e36dfb132c  program/src/lib.rs' 'eea0a80c6c54e71c8255cb78dfefcff196ce62916630e1ad6294249f6316c08a  host/tests/launch_lifecycle.rs' 'd041b90764e65fbde7da7975f7de5f65183277943ffef1ee85b0cce015204d68  check.py' '707154b480903189adc742c7c3304d58433a88762239e6827f4cbb4faac1c381  LAUNCH-PROGRAM.md' '9114d1fca1c58e5f4cd1a9972595fb51eedab73f284abb2182061cf824a49194  circuit/src/lib.rs' '4ff741cd6ba8373ce221994a7eb2c250c4471f6d593cfc215669e21ce1ed5447  LAUNCH.md' '98f60a3d5ca83f4863f1d71cc379a24d084fd72f80539c1dcb357398d1419ffc  verifier/src/lib.rs' '4e12c40fc1e6bffe79c06c971cdfab5817042ebf3c1d41d13b1a6d8fdf4fdbf2  verifier/Cargo.toml' '93ec78f001ea741de2d11153e7af10d7407653cafdf9532bb1b8ee35cc7648d4  program/Cargo.toml' '2a00ed52408ded7428fd99de8aafe10ca03cdbd8cb8418ec8c4120cd2679ab3c  program/Cargo.lock'; do
  grep -Fxq "$pin" "$C/evidence/sources.sha256" || { echo "A source in the candidate is not the one this script pins (${pin##* }); the script file is damaged, or the V47A FIX1 relation, the exported verifier crate or the V46C2 program manifests differ." >&2; exit 1; }
done
RUSTUP_DIR=$(realpath "${RUSTUP_HOME:-$HOME/.rustup}")
# Same build environment as the earlier gates, so their release build cache is reused. Everything is offline except
# the wasm build of the relation, which may fetch the crates its pinned lock names, as in V47A FIX1 (the same lock).
local_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb CARGO_NET_OFFLINE=true ZOLANA_PROVER_URL=http://127.0.0.1:3001 NO_PROXY=127.0.0.1,localhost "$@"; }
online_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb NO_PROXY=127.0.0.1,localhost "$@"; }
local_run rustc --version | grep -E '^rustc 1\.98\.1([[:space:]]|$)'
# Phase 1: build revision 4 for SBF, exactly as every revision was built. The build tool exits 0 on a stack frame
# overflow, so its log is checked for one.
(cd "$C/program" && local_run env CARGO_TARGET_DIR="$W/program/target" cargo build-sbf --tools-version v1.54 --sbf-out-dir "$C/sbf" -- --locked --offline --features local-insecure-test-only </dev/null) 2>&1 | tee "$C/evidence/build-sbf.txt"
[[ -s "$C/sbf/ghost_atomic_cpi_gate.so" ]] || { echo 'The SBF build produced no program; see evidence/build-sbf.txt.' >&2; exit 1; }
if grep -Eq 'overflows the maximum allowed frame space|overwrites values in the frame' "$C/evidence/build-sbf.txt"; then echo 'The SBF build reports a stack frame overflow; see evidence/build-sbf.txt.' >&2; exit 1; fi
# The build tool also writes a random keypair file. The program id is a fixed byte pattern, never that key.
rm -f "$C/sbf/"*-keypair.json
for old in "$S/sbf/ghost_atomic_cpi_gate.so" "$R/sbf/ghost_atomic_cpi_gate.so" "$D/sbf/ghost_atomic_cpi_gate.so" "$F/sbf/ghost_atomic_cpi_gate.so"; do
  if cmp -s "$C/sbf/ghost_atomic_cpi_gate.so" "$old"; then echo 'The build produced an earlier ELF, not revision 4.' >&2; exit 1; fi
done
if grep -aFq 'GHOST_V46' "$C/sbf/ghost_atomic_cpi_gate.so"; then echo 'The ELF contains a log line of an earlier revision.' >&2; exit 1; fi
grep -aFq 'GHOST_V47_CHECKPOINT_WRITTEN' "$C/sbf/ghost_atomic_cpi_gate.so" || { echo 'The ELF does not contain the log lines of revision 4.' >&2; exit 1; }
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null && sha256sum sbf/ghost_atomic_cpi_gate.so > evidence/program.sha256)
# Phase 2: the relation, compiled here from the sealed source: it must be the circuit V47A FIX1 sealed, byte for
# byte. Then the same deliberately unsafe seeded setup: it must give the verifying key V47A FIX1 sealed, which is the
# key inside the program just built. The proving key it gives is used for every application proof of this run.
xark(){ (cd "$C/circuit" && local_run "$XARK" "$@" </dev/null); }
K="$C/circuit/target/xark/ghost-amm-note-binding"; KA="$A/circuit/target/xark/ghost-amm-note-binding"
(cd "$C/circuit" && online_run "$XARK" build </dev/null) 2>&1 | tee "$C/evidence/build-circuit.txt"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null)
[[ -s "$K/circuit.xbc" ]]; cmp "$K/circuit.xbc" "$KA/circuit.xbc" || { echo 'The relation compiled here is not the circuit V47A FIX1 sealed.' >&2; exit 1; }
xark setup --deterministic-rng 4711 --domain radix2 > "$C/evidence/setup.txt" 2>&1 || { tail -n 20 "$C/evidence/setup.txt" >&2; exit 1; }
grep -F 'seeded setup' "$C/evidence/setup.txt"
[[ -s "$K/pk.bin" && -s "$K/vk.bin" ]]; cmp "$K/vk.bin" "$KA/vk.bin" || { echo 'The seeded setup did not give the verifying key V47A FIX1 sealed.' >&2; exit 1; }
(cd "$C" && sha256sum circuit/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin} > evidence/circuit.sha256)
# The complete log of each Rust phase goes to evidence/; the terminal gets it without the programs' own log lines.
tests(){ (cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" GHOST_V47B_OUT="$C" cargo test --release --locked --offline --test launch_lifecycle "$@" --nocapture --test-threads=1 </dev/null) 2>&1; }
# Phase 3: the three markets as exact notes, SDK transactions and relation witnesses, in the order of one schedule.
# Every transition is held against the stated rules of the profile and accepted by the relation run natively; every
# checkpoint is reopened from its statement. One more witness is valid and must never settle: a stranger's opening.
tests witnesses -- --exact | tee "$C/evidence/witnesses.txt"
grep -Fxq 'GHOST V47B WITNESSES EXPORTED markets=3 operations=16 valid_but_never_settled=1 deposits=9 leaves=57 stated_rules=HELD checkpoints_reopened=16' "$C/evidence/witnesses.txt" || { echo 'The first phase did not end with the line expected of it: three markets, sixteen operations, nine deposits, 57 leaves.' >&2; exit 1; }
[[ $(wc -l < "$C/fixtures/operations.txt") == 16 && $(wc -l < "$C/fixtures/extra.txt") == 1 ]]
# Phase 4: one application proof per witness, under the seeded key: the key inside the program.
mapfile -t OPS < <(cut -d' ' -f1 "$C/fixtures/operations.txt" "$C/fixtures/extra.txt")
[[ ${#OPS[@]} == 17 ]]
for op in "${OPS[@]}"; do
  [[ "$op" =~ ^(t[234]00_[a-z_]+|stranger_open)$ ]]
  xark prove --inputs "$C/fixtures/$op.json" --out "$C/proofs/$op" > "$C/evidence/prove-$op.txt" 2>&1 || { echo "the circuit tool did not prove $op; see evidence/prove-$op.txt" >&2; tail -n 12 "$C/evidence/prove-$op.txt" >&2; exit 1; }
  xark verify --proof "$C/proofs/$op/proof.bin" --public-inputs "$C/proofs/$op/public_inputs.bin" > "$C/evidence/verify-$op.txt" 2>&1 || { echo "the circuit tool did not verify the proof of $op; see evidence/verify-$op.txt" >&2; exit 1; }
  grep -Fq 'Proof verified' "$C/evidence/verify-$op.txt" || { echo "the circuit tool did not report the proof of $op as verified; see evidence/verify-$op.txt" >&2; exit 1; }
  xark export --proof "$C/proofs/$op/proof.bin" --public-inputs "$C/proofs/$op/public_inputs.bin" --out "$C/export/$op" --crate-name ghost-state-verifier > "$C/evidence/export-$op.txt" 2>&1
  cmp "$C/export/$op/public_inputs.solana.bin" "$C/fixtures/$op.public.le" || { echo "the circuit tool exported another statement for $op than the one of its witness" >&2; exit 1; }
  [[ $(wc -c < "$C/export/$op/instruction_data.bin") == 1408 ]]; cp "$C/export/$op/instruction_data.bin" "$C/fixtures/$op.instruction.bin"
  cmp "$C/export/$op/verifying_key.solana.bin" "$C/verifier/verifying_key.solana.bin" || { echo "the verifying key the circuit tool exported for $op is not the key inside the program" >&2; exit 1; }
  cmp "$C/export/$op/src/lib.rs" "$C/verifier/src/lib.rs" || { echo "the verifier source the circuit tool exported for $op is not the one the program was built with" >&2; exit 1; }
  printf 'GHOST V47B APPLICATION PROOF VERIFIED %s bytes=1408\n' "$op"
done
(cd "$C" && sha256sum -c evidence/circuit.sha256 >/dev/null)
# Phase 5: under Mollusk: the three creations, the deposits, the sixteen staged operations, each with a shielded
# pool proof the local prover makes now, the reopening of each market from its account after every operation, and
# every refusal. The complete log, with the programs' own log lines, goes to evidence/runtime.txt; the terminal
# shows it without the per-instruction lines and without the 215 refusal lines.
tests settled_lifecycle -- --exact | tee "$C/evidence/runtime.txt" | grep --line-buffered -Ev '^\[[^]]*(DEBUG|TRACE) |^GHOST V47B REFUSED '
grep -Fxq 'GHOST V47B LIFECYCLE SETTLED markets=3 operations=16 refused=215 deposits=9 leaves=57 history=25 nullifier_records=42 graduated=1 market_accounts_reopened=16' "$C/evidence/runtime.txt" || { echo 'The run did not end with the line expected of it: three markets, sixteen operations settled, 215 refusals, one graduation.' >&2; exit 1; }
[[ $(grep -c '^GHOST V47B REFUSED ' "$C/evidence/runtime.txt") == 215 ]] || { echo 'The run did not log 215 refusals.' >&2; exit 1; }
printf 'GHOST V47B the program refused 215 instructions, each with the error code expected of it (evidence/runtime.txt and snapshots/refusals.tsv name each)\n'
# Phase 6: separate reconciliation with its own arithmetic, its own Poseidon, its own tree and its own decryption,
# then reseal the baselines.
py -u "$C/check.py" "$C" | tee "$C/evidence/postcheck.txt"
grep -Fxq 'GHOST V47B SNAPSHOT RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' "$C/evidence/postcheck.txt"
verify
cmp "$C/spp.so" "$P/spp.so"; cmp "$C/token.so" "$P/token.so"; cmp "$C/tools/xark" "$A/tools/xark"; cmp "$K/circuit.xbc" "$KA/circuit.xbc"; cmp "$K/vk.bin" "$KA/vk.bin"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null && sha256sum -c evidence/program.sha256 >/dev/null && sha256sum -c evidence/circuit.sha256 >/dev/null)
(cd "$C" && { sha256sum DO_NOT_DEPLOY.txt LAUNCH.md LAUNCH-PROGRAM.md spp.so token.so check.py tools/xark sbf/ghost_atomic_cpi_gate.so program/{Cargo.toml,Cargo.lock,src/lib.rs} verifier/{Cargo.toml,src/lib.rs,verifying_key.solana.bin} host/{Cargo.toml,Cargo.lock,tests/launch_lifecycle.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} circuit/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin}; find fixtures proofs export snapshots evidence -type f ! -name v47b-results.sha256 -print0 | sort -z | xargs -0 sha256sum; } > evidence/v47b-results.sha256 && sha256sum -c evidence/v47b-results.sha256 >/dev/null)
# The build cache of the relation is large and can be made again. After a pass it is removed unless asked for.
if [[ "${GHOST_V47B_KEEP_BUILD:-0}" != 1 && -n "$C" && -d "$C/circuit/target/xark-wasm" ]]; then
  BUILD_SIZE=$(du -sh "$C/circuit/target/xark-wasm" 2>/dev/null | cut -f1)
  rm -rf -- "$C/circuit/target/xark-wasm"
  printf 'GHOST V47B removed the build cache of the relation (%s); the circuit, both keys and every proof stay in the candidate. GHOST_V47B_KEEP_BUILD=1 keeps it.\n' "$BUILD_SIZE"
fi
printf '\nGHOST V47B LAUNCH PROGRAM PASSED -- MOLLUSK ONLY, SEEDED TEST KEY.\nThree markets on one shielded tree, sixteen operations settled, 215 refusals. The numbers are the ones V47A FIX1 proved.\nCandidate: %s\nEvidence: %s/evidence/v47b-results.sha256\nRead %s/LAUNCH-PROGRAM.md: section 3 says how your four answers are built in, section 4 what is public, section 6 what this run does not show, section 7 what a launch needs from outside this program, section 8 what is yours to decide.\nThe program on a signed ledger, the order flow and its service, the independent audit and the ceremony remain OPEN. Never deploy.\n' "$C" "$C" "$C"
