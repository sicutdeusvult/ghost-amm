#!/usr/bin/env bash
# V48A: the ring rails of the pinned shielded pool, measured. A study, not a market: a small probe program registers
# as a ring on the pool program this project has pinned since V45, and the run shows what the pool's ring rails do.
# Governance activates the ring, switches it off and on again. A public wallet deposits for a recipient the deposit
# does not name. A hidden owner pays, once as the stock transaction builder builds it and once with tags and bodies
# only the two wallets can read. A hidden owner and a program address spend together, the shape of a GHOST trade.
# An owner signs for himself. A hidden owner withdraws. 46 wrong instructions are refused, each by its error code.
# Every proof is made now by the local prover and verified by the released pool program under Mollusk. A separate
# checker recomputes every note, root and address, reads every instruction byte by byte, opens every output slot
# with its owner's key, and searches everything the run published for the two ring users. RING-RAIL.md says what
# was found, what it costs, what the run does not show and what is yours to decide.
# Needs cargo-build-sbf and the local shielded pool prover on 127.0.0.1:3001 with three ring proving keys
# (transfer_eddsa_ring_1_2, transfer_eddsa_ring_3_4, transfer_ring_1_2). Mollusk does not check signatures or roll
# back. Synthetic keys. No validator, real keys/funds, public RPC or deployment.
set -euo pipefail
umask 077
unset PYTHONOPTIMIZE PYTHONPATH PYTHONHOME
export LC_ALL=C
[[ $# == 2 ]] || { echo 'Usage: script <workspace> <passed V47A FIX1>' >&2; exit 2; }
W=$(realpath -e "$1"); A=$(realpath -e "$2")
[[ "$W" == "$(realpath "$HOME")"/ghost-amm-atomic-cpi.* && "$(dirname "$A")" == "$W" && "$(basename "$A")" == launch-profile-v47a-fix1.* ]] || { echo 'Arguments must be the atomic-CPI workspace and the passed V47A FIX1 candidate inside it (launch-profile-v47a-fix1.XXXXXX). This gate takes the same input as V47B, not the V47B candidate.' >&2; exit 2; }
for t in python3 cargo cargo-build-sbf rustup sha256sum realpath cmp; do command -v "$t" >/dev/null || { echo "Missing required tool: $t" >&2; exit 1; }; done
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]]
[[ -s "$A/evidence/prior-paths.txt" ]] || { echo 'The V47A FIX1 candidate has no evidence/prior-paths.txt.' >&2; exit 1; }
{ read -r P && read -r B && read -r S && read -r T && read -r U && read -r R && read -r G && read -r D && read -r E && read -r F && read -r H && read -r L && read -r M; } < "$A/evidence/prior-paths.txt" || { echo 'evidence/prior-paths.txt of the V47A FIX1 candidate does not list thirteen earlier candidates. No candidate created.' >&2; exit 1; }
P=$(realpath -e "$P"); B=$(realpath -e "$B"); S=$(realpath -e "$S"); T=$(realpath -e "$T"); U=$(realpath -e "$U"); R=$(realpath -e "$R"); G=$(realpath -e "$G"); D=$(realpath -e "$D"); E=$(realpath -e "$E"); F=$(realpath -e "$F"); H=$(realpath -e "$H"); L=$(realpath -e "$L"); M=$(realpath -e "$M")
[[ "$(dirname "$P")" == "$W" && "$(basename "$P")" == master-regression-v45-fix1.* && "$(dirname "$B")" == "$W" && "$(basename "$B")" == native-reserve-v46b1.* && "$(dirname "$S")" == "$W" && "$(basename "$S")" == native-reserve-v46b2.* && "$(dirname "$T")" == "$W" && "$(basename "$T")" == signed-settlement-v46b3-fix1.* && "$(dirname "$U")" == "$W" && "$(basename "$U")" == default-ring-proofs-v46c1.* && "$(dirname "$R")" == "$W" && "$(basename "$R")" == default-ring-program-v46c2.* && "$(dirname "$G")" == "$W" && "$(basename "$G")" == signed-lifecycle-v46c3.* && "$(dirname "$D")" == "$W" && "$(basename "$D")" == reserve-checkpoint-v46d1.* && "$(dirname "$E")" == "$W" && "$(basename "$E")" == private-checkpoint-v46d2.* && "$(dirname "$F")" == "$W" && "$(basename "$F")" == private-checkpoint-program-v46d3.* && "$(dirname "$H")" == "$W" && "$(basename "$H")" == signed-recovery-v46d4.* && "$(dirname "$L")" == "$W" && "$(basename "$L")" == live-proofs-v46d5.* && "$(dirname "$M")" == "$W" && "$(basename "$M")" == private-funding-v46e1.* ]] || { echo 'evidence/prior-paths.txt of the V47A FIX1 candidate does not name the thirteen earlier candidates of this workspace. No candidate created.' >&2; exit 1; }
py(){ python3 -I -B "$@"; }
verify(){
  py - "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" "$H" "$L" "$M" "$A" <<'V48A_BASELINE'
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
# takes from it the build manifests of the host test, the relation crate those manifests name, and the verifier
# crate the program manifests name. Its candidate holds exactly the files that gate writes: no more, no fewer.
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
# source for 36 fields. The program manifests name it; the ring probe of this gate does not use it.
for n in OPS47:
    assert a1[f'export/{n}/Cargo.toml']=='4e12c40fc1e6bffe79c06c971cdfab5817042ebf3c1d41d13b1a6d8fdf4fdbf2' and a1[f'export/{n}/src/lib.rs']=='98f60a3d5ca83f4863f1d71cc379a24d084fd72f80539c1dcb357398d1419ffc',f'{n}: exported verifier crate source'
    assert a1[f'export/{n}/verifying_key.solana.bin']==qa['verifying_key_sha256'] and a1[f'export/{n}/instruction_data.bin']==a1[f'fixtures/{n}.instruction.bin'],f'{n}: exported key and proof'
assert 'GHOST V47A FIX1 LAUNCH PROFILE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' in (v47a/'evidence/postcheck.txt').read_text(),'V47A FIX1 checker verdict'
assert 'GHOST V47A FIX1 RELATION AND FIXTURES EXPORTED markets=3 operations=16 limits=8 refused=151 stated_rules=HELD checkpoints_reopened=16' in (v47a/'evidence/relation.txt').read_text(),'V47A FIX1 relation log'
print('GHOST V48A SEALED V47A FIX1, V46E1, V46D5, V46D4, V46D3, V46D2, V46D1, V46C3, V46C2, V46C1, V46B3 FIX1, B2, B1 AND V45 BASELINE MATCHED')
V48A_BASELINE
}
verify
# The local shielded pool prover must already be running on loopback, and it must list the three ring proving keys
# this run needs with the digests the published SDK 0.10.0 pins. This gate neither starts a prover nor downloads a
# key. Whether the key files are in the prover's folder shows when the first ring proof is asked for.
py - <<'V48A_PROVER' || exit 1
import json,sys,urllib.request
opener=urllib.request.build_opener(urllib.request.ProxyHandler({}))
try:
    with opener.open('http://127.0.0.1:3001/health',timeout=5) as r: assert r.status==200
except Exception:
    sys.exit('The local shielded pool prover is not answering on http://127.0.0.1:3001/health. Start it, then run this command again. No candidate created.')
WANT={'transfer_eddsa_ring_1_2.key':'be870f661af275e750811807628d07117a6ff353d6dd69695e16940bbea4f016',
      'transfer_eddsa_ring_3_4.key':'133f76941c323402161faa270dce2b32fdc4f567d70d5ac77e7111b93b1c681f',
      'transfer_ring_1_2.key':'22437f8f22194cb10bf8938a4c66c634d75f6d2abf4c8ed0b1f4c4e3ba9a09fe'}
try:
    with opener.open('http://127.0.0.1:3001/proving-keys',timeout=30) as r: listed={k.get('name'):k for k in json.load(r).get('keys',[])}
except Exception:
    sys.exit('The local prover answers, but not with a list of its proving keys on /proving-keys. No candidate created.')
bad=[n for n,h in WANT.items() if [a.get('sha256') for a in listed.get(n,{}).get('artifacts',[]) if a.get('format')=='gnark']!=[h]]
if bad: sys.exit('The local prover does not list these ring proving keys with the digest SDK 0.10.0 pins: '+', '.join(bad)+'. No candidate created.')
print('GHOST V48A the prover lists the three ring proving keys with the pinned digests')
V48A_PROVER
C=$(mktemp -d "$W/ring-rail-v48a.XXXXXX")
trap 'rc=$?; echo "V48A stopped at line $LINENO (exit $rc); candidate preserved: $C" >&2' ERR
printf '\nGHOST V48A candidate: %s\n' "$C"
mkdir -p "$C"/{host/tests,circuit/src,program/src,verifier/src,evidence,sbf}
# The build manifests are the ones every gate since V46C2 has used, so that nothing new is fetched or compiled twice:
# the host test's, with the relation crate it names, and the program's, with the verifier crate it names. The probe
# uses neither the relation nor the verifier.
cp "$A/host/"{Cargo.toml,Cargo.lock} "$C/host/"
cp "$A/circuit/"{Cargo.toml,Cargo.lock,rust-toolchain.toml} "$C/circuit/"; cp "$A/circuit/src/lib.rs" "$C/circuit/src/"
cp "$R/program/"{Cargo.toml,Cargo.lock} "$C/program/"
cp "$A/export/t300_open/"{Cargo.toml,verifying_key.solana.bin} "$C/verifier/"; cp "$A/export/t300_open/src/lib.rs" "$C/verifier/src/"
cp "$P/"{spp.so,token.so} "$C/"
printf '%s\n' "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" "$H" "$L" "$M" "$A" > "$C/evidence/prior-paths.txt"
cat > "$C/DO_NOT_DEPLOY.txt" <<'NOTICE'
TEST ONLY. A ring probe: a small program that registers as a ring on the pinned shielded pool and passes three pool instructions on. It is not GHOST and holds no rule of a market. It has a synthetic operator key that anyone can derive, and whoever holds that key moves the notes of the probe's vault address. Its program id is a byte pattern nobody holds a key for. It ran in-process under Mollusk with the released shielded pool ELF: one synthetic token, synthetic wallets of publicly known test keys whose secrets are in snapshots/wallets.tsv, and a protocol config and a token vault put in place by the test with a synthetic governance key. The shielded pool proofs were made by the local prover during the run with the published ring proving keys, which according to Helius's own specification of custom rings come from a single-party setup. Mollusk takes signer flags at face value, charges no transaction fee, has no transaction size limit and returns the prior accounts when an instruction fails: this gate shows what the pool's ring rails accept, refuse and publish. It does not show a ledger, an indexer, a relayer, the settings of any live cluster, nor anonymity against whoever sees timing, amounts at the border or a relayer's logs. No validator, real funds, public RPC or deployment. Never reuse these keys or this ELF. Do not upload snapshots, key files or ELF files.
NOTICE
cat > "$C/RING-RAIL.md" <<'V48A_NOTES'
# V48A: the ring rail, measured

A study, not a market. One small test program (the probe) registers as a ring on the shielded pool this project
has pinned since V45, and the run measures what the pool's ring rails do: what they accept, what they refuse,
what they publish and who controls them. Under Mollusk, with the released pool program and proofs made by your
local prover. Synthetic keys. Nothing is deployed and nothing here is GHOST yet.

## 1. The answer in short

1. **The pool you pinned already has it.** The released pool program of SDK 0.10.0 carries the ring rails. A
   ring user who lets somebody else submit the transaction is not named by it: in this run alice deposits
   nothing herself, pays nothing, signs nothing on the ledger, and her wallet's balance never moves.
2. **A hidden user and a program address can spend together in one proof.** That is the shape of a GHOST trade:
   the user's note and the market's two notes in, four notes out. It settled here (step `trade_shape`).
3. **The stock transaction builder gives the users away.** Built the standard way, a ring payment publishes both
   owners' public keys and both viewing keys. A ring wallet has to write its own tags and bodies. This run does,
   and then nothing the ledger receives names either user (section 4).
4. **The ring lives at the pleasure of the pool's governance.** Anybody may register a ring. Only the pool's
   ring-activation authority can switch it on, and the same authority can switch it off again, which freezes
   every note of the ring, withdrawals included, until it is switched on again (steps `deactivation`,
   `reactivation`). On mainnet that authority is a set of keys Helius controls.
5. **The ring proofs rest on keys nobody outside Helius can vouch for.** Their specification of custom rings
   says the ring proving keys come from a single-party setup and that whoever ran it could forge every ring
   proof. Their ceremony of 2 November 2026 covers the default-ring transfer circuits and the merge circuits,
   not the ring circuits.

Points 1 to 3 are what you hoped for. Points 4 and 5 are the price, and they are not ours to fix.

## 2. What a ring is

A note of the shielded pool can carry the id of a program, its ring. The pool then moves that note only when the
ring program takes part: the pool asks for the signature of one address that only the ring program can sign for.
On a ring, an owner may authorize a spend inside the proof instead of signing the transaction. Then anybody can
submit the transaction and pay for it, and the owner's key appears nowhere. The pool's sources call that the
anonymous rail; section 4 says what it hides and what it does not. An owner may also sign the transaction himself,
as on the default ring; then he is public.

A ring note is another note than the default-ring note with the same owner, asset, amount and blinding: the ring
id is part of the commitment. Notes cannot be moved from one to the other by relabelling.

## 3. What the run did

Twelve instructions, in this order. "Hidden" means: the owner signs inside the proof and a relayer submits.

| step | what | who pays | who signs | notes |
|---|---|---|---|---|
| registration | the probe registers as a ring, ring authority zero | operator | operator | |
| activation | governance switches the ring on | | governance | |
| deposit_for_alice | 7 SOL in two notes for alice | funder | funder | 2 made |
| deposit_for_the_vault | the token supply and 3 SOL for the probe's vault address | operator | operator | 2 made |
| payment_stock_tags | alice pays bob 0.5 SOL, built the stock way | relayer | relayer | 1 spent, 2 made |
| payment_view_tags | alice pays bob 0.25 SOL, tags and bodies chosen | relayer | relayer | 1 spent, 2 made |
| trade_shape | alice gives 1 SOL to the vault for 100,000 tokens | relayer | relayer, operator | 3 spent, 4 made |
| owner_signs | bob pays alice 0.2 SOL and signs himself | bob | bob | 1 spent, 2 made |
| withdrawal | alice withdraws 1 SOL to a public address | relayer | relayer | 1 spent, 1 made |
| deactivation | governance switches the ring off | | governance | |
| reactivation | governance switches it on again | | governance | |
| token_payment | alice pays bob 40,000 tokens; proven before the switch-off | relayer | relayer | 1 spent, 2 made |

17 notes, 8 writes of the tree, 8 spent notes, **46 refusals**, each by its error code. At the end the pool holds
9 SOL and the whole token supply, and the unspent notes add up to exactly that.

The vault is a program address of the probe. It owns notes as a GHOST market address will. Its notes move only
when the probe signs for it, and the probe does that only when the operator signs. The operator's signature is a
test shortcut standing where GHOST will verify an application proof. Whoever held the operator key could move the
vault's notes: that is true of the probe and must never be true of GHOST.

## 4. What the ledger learns

Public on every rail: that the pool and this ring were used, the slot, who paid, the number of notes spent and
made, the nullifiers and commitments (hashes), and for a deposit or a withdrawal the amount, the asset and the
public address on the other side. A deposit does not name whose note it makes; it carries a hash of the owner.

What names a ring user is searched for in every instruction of the run: the wallet's key, its viewing key, its
nullifier public key, its owner hash and the pool's hash of its key. Result, the same in the Rust test and in the
separate checker:

| instruction | what it reveals of alice or bob |
|---|---|
| payment_stock_tags | alice's key, bob's key, alice's viewing key, bob's viewing key |
| owner_signs | bob's key: he signed and paid |
| the other ten | nothing |

Why the stock payment reveals them: the stock builder writes each output owner's public key as the slot's tag,
and the recipient's viewing key in front of the ciphertext. On the default ring the proof ties the tag to the
owner. On a ring it does not: the proof holds the bytes of the tags and bodies and gives them no meaning (a
changed tag or ciphertext is refused, 7008). So a ring wallet is free to write a tag only sender and recipient
can compute, and to drop the viewing key from the body. This run does both in the five later transactions.
The recipient still finds and opens its note: the checker opens 11 output slots with nothing but the owner's
viewing key and what the transaction published.

What that costs:

- The stock wallet scanner skips such a slot. GHOST needs its own scanner. It is small: the checker has one.
- The sender's wallet can no longer list its outgoing payments from the ledger alone. It must keep its own record.
- A first payment to somebody needs a tag both sides can compute. Between wallets that know each other's address
  that works without a message. The alternative the SDK offers for first contact is a tag anybody can derive
  from the recipient's address, which names the recipient again to whoever knows that address.

What hiding the owner does not hide: amounts and addresses at the border (deposits and withdrawals are public),
timing, and whatever the relayer sees (your IP address, the moment you sent). Anonymity is among the users of
this one ring, and a ring with few users hides little. This is confidentiality with an unnamed sender, not
untraceability.

## 5. What else the run established

1. **Nobody can keep a user's transaction to himself.** The proof does not say who pays. The same proven
   transaction was accepted from another payer, who then paid the fee, and nothing else changed. So a user is
   not tied to one relayer, and a relayer that wants to be paid must be paid by an output of the transaction
   itself, which the proof fixes.
2. **A relayer cannot redirect a withdrawal.** The address a withdrawal is paid to is held by the proof (7008).
3. **A proven transaction expires.** After the time it names, the pool refuses it (7005). Nobody can hold it back
   and settle it later.
4. **A note is spent once** (7043), and its record sits at the one address its nullifier gives (7046).
5. **A ring note moves only with the ring.** The same instruction sent straight to the pool is refused (20009):
   no ring signature. So a ring program's rules cannot be walked around.
6. **A ring with no authority cannot be paused by anybody**, governance included (7003, three times). Pausing a
   ring is its own authority's right. Switching it off is governance's right, and there the ring has no say.
7. **A program address signs only through its program.** Sent through the door that adds no vault signature, the
   trade is refused (7009): the pool does not take an unsigned address for an owner.
8. **The probe passes three pool instructions on and no more.** The rail that moves notes without their owner
   (`ring_authority_transact`) and the ring merge are refused at its doors (7301), and it has no instruction
   that reaches the pause.

## 6. What it costs and what fits

The run prints, for each ring transaction, the bytes of its instruction, its accounts and the compute units the
released pool program used on your machine. The checker adds the size of a transaction of the common (legacy)
format carrying that one instruction, against the limit of 1232 bytes:

- a payment (1 note in, 2 out, hidden owner): 807 bytes of instruction, 1144 of 1232. It fits, with little room.
- a withdrawal: 627 bytes of instruction, 1030 of 1232. It fits.
- the trade shape (3 in, 4 out, hidden owner): 1251 bytes of instruction. It does **not** fit one legacy
  transaction, before GHOST's own proof (1408 bytes) is even added. A GHOST trade on a ring is therefore staged
  over several transactions, as V47B already does, or needs the larger transaction format Helius's custom rings
  documents assume. Whether your target cluster takes that format is a question for the ledger gate.

A hidden-owner proof is a larger circuit than the default-ring one: its proving key is 90 MB for a payment and
109 MB for the trade shape, against 9 and 25 MB. The run prints how long each proof took on your machine.

## 7. What this run does not show

1. **No ledger.** Mollusk takes signer flags at face value, charges no transaction fee, has no size limit and
   hands back the prior accounts when an instruction fails. The pool's protocol config and the token's vault at
   the pool were put in place by the test, with a synthetic governance key.
2. **Not Helius's reference ring.** Their custom-rings repository is another ring program with an auditor who can
   read everything, enrollment, a hosted service and six roles. None of that is in the pool; none of it ran here.
3. **No indexer.** A wallet finds its notes by asking an indexer for its tags. That service was not run.
4. **No traffic analysis.** What timing, amounts at the border and the relayer's logs give away is not measured.
5. **Not the soundness of the ring keys.** See 1.5. This run can show that the released pool accepts proofs made
   with the published ring keys. It cannot show that nobody else can make such proofs.
6. **Not mainnet's settings.** Whether ring activation is open, who holds the authority and on what terms a
   third-party ring is activated are facts of Helius's deployment, not of the program.

## 8. What GHOST needs to become a ring

1. **A revised relation.** GHOST's notes become ring notes (the ring id enters every commitment), and the
   statement stops naming the trader: today's relation binds the actor's address, which would publish it.
2. **GHOST's program as the ring.** It registers once, gives the ring's signature only together with a valid
   application proof bound to the pool transaction, and exposes neither the authority rail nor a merge.
   Its ring authority should be zero, as here, so that no key of ours can pause users.
3. **A wallet side** that writes tags and bodies as in this run, scans for them and keeps its own history.
4. **A relayer** that submits and is paid by an output of the trade.
5. **Activation by Helius**, for any cluster where real users are meant to appear.

## 9. Yours to decide, and to ask

1. **Which line goes to users first.** The default-ring build (V47B) needs nobody's activation and names every
   trader. The ring build hides the trader and depends on Helius twice: to be switched on, and to stay on.
   Both can be kept; they share the pool, the launch profile and most of the program.
2. **Three questions for Helius**, before more is built on a ring than a study:
   - Will you activate a third-party ring program on mainnet, on what conditions, and can you put in writing
     when you would deactivate one?
   - When do the ring circuits get keys from a ceremony, and until then who holds the setup of the current ones?
   - Is creating the pool's vault for a new token open to anybody on mainnet, or does it need you too?
3. **The words.** With an unnamed sender the honest claim is still "confidential": amounts and counterparties
   hidden, the trader not named, borders public, one operator able to freeze. Not "anonymous", not "untraceable".

Never deploy the probe. It has a synthetic operator key that anybody can derive.
V48A_NOTES
cat > "$C/program/src/lib.rs" <<'V48A_PROGRAM_RUST'
//! GHOST V48A: a ring probe for the ring rails of the shielded pool. LOCAL TEST BUILD ONLY -- never deploy.
//!
//! A ring is a program the shielded pool lets authorize every move of the notes that carry its id. The pool asks
//! the ring for one thing: the signature of the ring's address [b"ring_auth"], which only this program can give.
//! This probe gives it for exactly three pool instructions and holds no rule of its own, so that the rails can be
//! measured as they are: what they accept, what they publish, what they cost. It is not a market.
//!
//! Instructions, by first data byte. From the second byte on, the data is the pool's own instruction as the SDK
//! builds it, and the accounts are the pool's accounts in the pool's order:
//!    1  register        [payer (signer), protocol config, ring address, system, pool program]   no further data
//!                       The pool's create_ring_config for this program, with a ring authority of zero: nobody
//!                       can ever pause this ring. Whether the ring is active is not this program's to say.
//!    2  deposit         the pool's ring_deposit
//!    3  transact        the pool's ring_transact. Owners authorize their own notes, inside the proof or by
//!                       signing; this program adds the ring's signature and nothing else.
//!    4  vault transact  [operator (signer), then the pool's ring_transact accounts]
//!                       The pool's ring_transact, signed also for the vault address [b"ghost-v48-probe-vault"],
//!                       which owns notes as a market address would. The operator must sign. This stands where
//!                       GHOST will check an application proof; here it is a test shortcut, and whoever holds the
//!                       operator key moves the vault's notes.
//! Not exposed, and so not reachable for notes of this ring: ring_authority_transact (it moves notes without their
//! owner), the ring merge, and update_ring_config (the pause).
//! The program id is a byte pattern nobody holds a key for and the operator is a synthetic key anyone can derive.
// The entrypoint macro tests two cargo features that this crate does not define.
#![allow(unexpected_cfgs)]
#[cfg(not(feature="local-insecure-test-only"))]
compile_error!("TEST ONLY: a probe with a synthetic operator key; never deploy");
use solana_program::{account_info::AccountInfo,entrypoint::ProgramResult,instruction::{AccountMeta,Instruction},program::invoke_signed,program_error::ProgramError,pubkey::Pubkey};
use spr_interface::{SHIELDED_POOL_PROGRAM_ID,RING_AUTH_PDA_SEED,instruction::tag};
solana_program::entrypoint!(process_instruction);

const ID:Pubkey=Pubkey::new_from_array([83;32]);
const POOL:Pubkey=Pubkey::new_from_array(SHIELDED_POOL_PROGRAM_ID);
const SYS:Pubkey=Pubkey::new_from_array([0;32]);
const VAULT_SEED:&[u8]=b"ghost-v48-probe-vault";
/// The synthetic key whose signature stands in for an application proof in `vault transact`.
const OPERATOR:Pubkey=Pubkey::new_from_array([229,20,90,55,217,132,210,68,206,17,230,147,136,203,54,222,220,130,140,26,39,124,163,71,213,15,80,118,166,9,89,232]);

fn err(n:u32)->ProgramError{ProgramError::Custom(n)}
/// Calls the pool with `accounts` in their order, raising this ring's address to a signer and, when `vault` is set,
/// the vault address too. Every other signer flag is passed on as it came.
fn call_pool(pid:&Pubkey,metas_from:&[AccountInfo],infos:&[AccountInfo],data:Vec<u8>,vault:bool)->ProgramResult{
    let (ring,rb)=Pubkey::find_program_address(&[RING_AUTH_PDA_SEED],pid);let (vault_key,vb)=Pubkey::find_program_address(&[VAULT_SEED],pid);
    if !infos.iter().any(|a|a.key==&POOL&&a.executable)||metas_from.iter().filter(|a|a.key==&ring).count()!=1||metas_from.iter().any(|a|a.key==pid){return Err(err(7302))}
    // Outside `vault transact` the vault address is never a signer: its notes do not move.
    if !vault&&metas_from.iter().any(|a|a.key==&vault_key&&a.is_signer){return Err(err(7302))}
    let metas=metas_from.iter().map(|a|{let signer=a.is_signer||a.key==&ring||(vault&&a.key==&vault_key);if a.is_writable{AccountMeta::new(*a.key,signer)}else{AccountMeta::new_readonly(*a.key,signer)}}).collect();
    let ix=Instruction{program_id:POOL,accounts:metas,data};let (rb,vb)=([rb],[vb]);
    if vault{invoke_signed(&ix,infos,&[&[RING_AUTH_PDA_SEED,&rb],&[VAULT_SEED,&vb]])}else{invoke_signed(&ix,infos,&[&[RING_AUTH_PDA_SEED,&rb]])}
}
pub fn process_instruction(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if *pid!=ID||data.is_empty(){return Err(err(7300))}
    match data[0]{
        1=>{
            if data.len()!=1||accounts.len()!=5||!accounts[0].is_signer||accounts[3].key!=&SYS{return Err(err(7301))}
            // create_ring_config: this program's id, then the ring authority. Zero: no key can pause the ring.
            let mut d=vec![tag::CREATE_RING_CONFIG];d.extend_from_slice(pid.as_ref());d.extend_from_slice(&[0;32]);
            call_pool(pid,&accounts[..4],accounts,d,false)?;solana_program::msg!("GHOST_V48_RING_REGISTERED");Ok(())
        }
        2=>{if data.len()<2||data[1]!=tag::RING_DEPOSIT{return Err(err(7301))}call_pool(pid,accounts,accounts,data[1..].to_vec(),false)}
        3=>{if data.len()<2||data[1]!=tag::RING_TRANSACT{return Err(err(7301))}call_pool(pid,accounts,accounts,data[1..].to_vec(),false)}
        4=>{
            if data.len()<2||data[1]!=tag::RING_TRANSACT||accounts.is_empty(){return Err(err(7301))}
            if accounts[0].key!=&OPERATOR||!accounts[0].is_signer{return Err(err(7303))}
            call_pool(pid,&accounts[1..],accounts,data[1..].to_vec(),true)
        }
        _=>Err(err(7300)),
    }
}
V48A_PROGRAM_RUST
cat > "$C/host/tests/ring_rail.rs" <<'V48A_HOST_RUST'
//! V48A: the ring rails of the pinned shielded pool, measured under Mollusk with a ring probe program.
//! A ring is a program whose signature the pool requires for every move of the notes that carry its id. On a ring
//! an owner can authorize a spend inside the proof instead of signing the transaction, so that a relayer submits it
//! and the owner's key appears nowhere. This test runs that rail and the ones beside it, on the pool program this
//! project has pinned since V45, with proofs made now by the local prover:
//!   - the probe registers as a ring; the ring moves nothing until governance activates it, and nothing again once
//!     governance deactivates it;
//!   - a public wallet deposits for a recipient the deposit does not name;
//!   - a hidden owner pays another owner, twice: once as the stock transaction builder builds it, which publishes
//!     both owners' public keys and viewing keys, and once with tags and bodies only the two wallets can read;
//!   - a hidden owner and a program address spend together in one transaction, the shape a GHOST trade will have;
//!   - an owner who signs the transaction himself is public, on a ring as on the default ring;
//!   - a hidden owner withdraws to a public address;
//!   - a transfer proven before the ring is switched off settles after it is switched on again.
//! Every refusal is checked by its error code. Every instruction that ran is written out, and each value that names
//! one of the two ring users is searched for in it.
//! Limits of this harness: Mollusk takes signer flags at face value, charges no transaction fee and hands back the
//! prior accounts when an instruction fails. The protocol config and the token vault are put in place by the test.
//! Synthetic keys; never deploy.
#![allow(dead_code)]
use spr_circuit::Field;
use spr_instruction::{derive_output_blinding_seed,derive_transact_output_blinding};
use spr_keypair::{ShieldedKeypair,ShieldedAddress,NullifierKey,X25519Pubkey};
use spr_hasher::{Hasher,Sha256,Poseidon};
use spr_transaction::{Utxo,Data,Mint,WalletUtxo,SppProofOutputUtxo,TransactionError,owner_utxo_hash,serialization::confidential::{Confidential,ConfidentialEncode,ConfidentialOutputPlaintext},
    instructions::transact::{ConfidentialTransaction,SppProofInputs,OutputEncoder,OutputEncryption,ResolvedOwnerTag,BN254_MODULUS_DEC}};
use solana_address::Address;
use solana_keypair::Keypair;
use solana_signer::Signer;
use std::{collections::HashSet,fmt::Write as _,fs,path::PathBuf};
use mollusk_svm::{Mollusk,program::{loader_keys::{LOADER_V2,LOADER_V3},create_program_account_loader_v2,create_program_account_loader_v3,keyed_account_for_system_program}};
use solana_account::Account;
use solana_instruction::{AccountMeta,Instruction};
use solana_pubkey::Pubkey;
use spr_client::{MerkleContext,MerkleProof,NonInclusionProof,ProverClient,Prover,ProverExt,SpendProof,ProofAuthority,TransferInput,ClientError,STATE_TREE_HEIGHT,NULLIFIER_TREE_HEIGHT,
    attach_input_proofs,input_utxos_from_nullifiers,AnonymousRingEddsaProver,AnonymousRingEddsaProofResult,RingTransferProver,RingTransferProofResult,ProofCompressed,Shape,prover::transact::anonymous_ring_eddsa::anonymous_signer_pk_hashes};
use spr_interface::{SHIELDED_POOL_PROGRAM_ID,N_PUBLIC_SLOTS,pda,verifying_keys::{AnonymousRingEddsaProofData,Bsb22Commitment},instruction::{tag,EncryptedRingDepositData,MessageData,instruction_data::transact::{CircuitId,OwnerTag,TransactIxData,TransactProof}},state::{default_tree_fees,discriminator::{TREE_ACCOUNT_DISCRIMINATOR,PROTOCOL_CONFIG,RING_CONFIG},nullifier_tree_params,tree_account_size,ProtocolConfig,RingConfig,STATE_HEIGHT}};
use spr_instruction::instruction::{DepositAsset,DepositSplAccounts,RingAssetDeposit,RingDeposit,RingTransact,TransactInterfaceTransferAccounts,TransactSolTransferAccounts};
use spr_merkle_tree::{indexed::IndexedMerkleTree,MerkleTree};
use spr_tree::TreeAccount;
use num_bigint::BigUint;

/// The probe's program id, a byte pattern nobody holds a key for. It is the ring's id inside every note.
const RING:[u8;32]=[83;32];
const VAULT_SEED:&[u8]=b"ghost-v48-probe-vault";
/// A synthetic token of six decimals, registered with the pool by the test.
const TOKEN:[u8;32]=[70;32];
const EXPIRY:u64=1_900_000_000;
const NOW:i64=1_800_000_000;
/// Who acts, each a synthetic key anyone can derive: a relayer who pays for other people's transactions, a public
/// wallet that funds deposits, two ring users, the operator whose signature stands in for an application proof,
/// the pool's ring-activation authority, a stranger, and the public address a withdrawal is paid to.
const ROLES:[(&str,u8);8]=[("relayer",151),("funder",152),("alice",153),("bob",154),("operator",155),("governance",156),("stranger",157),("payee",158)];
const RELAYER:usize=0;const FUNDER:usize=1;const ALICE:usize=2;const BOB:usize=3;const OPERATOR:usize=4;const GOVERNANCE:usize=5;const STRANGER:usize=6;const PAYEE:usize=7;

fn f(n:u64)->Field{Field::from(n)}
fn hex(b:&[u8])->String{b.iter().map(|x|format!("{x:02x}")).collect()}
/// Blindings and seeds must be unguessable in use. Here they come from fixed labels so that every run produces the
/// same notes; 31 bytes of SHA-256 are below the field modulus.
fn prf(label:&str,n:u64)->[u8;32]{let mut h=Sha256::hashv(&[b"GHOST V48A fixture",label.as_bytes(),&n.to_le_bytes()]).unwrap();h[0]=0;h}
type Accounts=Vec<(Pubkey,Account)>;
fn acct(owner:Pubkey,data:Vec<u8>,lamports:u64)->Account{Account{owner,data,lamports,executable:false,rent_epoch:0}}
fn get<'a>(a:&'a Accounts,k:&Pubkey)->&'a Account{&a.iter().find(|(p,_)|p==k).unwrap().1}
/// An address nobody has funded is an empty system account with no lamports.
fn peek(a:&Accounts,k:&Pubkey)->Account{a.iter().find(|(p,_)|p==k).map(|(_,v)|v.clone()).unwrap_or_default()}
fn token(a:&Account)->u64{assert_eq!(a.data.len(),165);u64::from_le_bytes(a.data[64..72].try_into().unwrap())}
fn total(a:&Accounts)->u128{a.iter().map(|(_,v)|v.lamports as u128).sum()}
fn key(a:&Address)->Pubkey{Pubkey::new_from_array(a.to_bytes())}
fn with(a:&Accounts,ix:&Instruction)->Accounts{let mut b=a.clone();for m in &ix.accounts{if !b.iter().any(|(k,_)|*k==m.pubkey){b.push((m.pubkey,Account::default()));}}b}
/// An instruction that must succeed. Returns the new world, the compute units it used and its log.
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
fn at(m:&mut Mollusk,slot:u64){m.warp_to_slot(slot);m.sysvars.clock.unix_timestamp=NOW;}
fn tree_state(a:&Accounts,tree:Pubkey)->(u64,u64,[u8;32],[u8;32]){
    let mut b=get(a,&tree).data.clone();let mut t=TreeAccount::from_bytes(&mut b,tree.to_bytes()).unwrap();
    let (n,h,r)={let u=t.utxo_tree();(u.next_index(),u.current_root_index(),u.root())};
    (u64::try_from(n).unwrap(),u64::try_from(h).unwrap(),r,t.get_nullifier_tree_root(0).unwrap())
}
struct Refusals{rows:String,count:usize}
impl Refusals{
    /// `state` says what the refused instruction met.
    fn add(&mut self,name:&str,code:u32,state:&str,slot:u64,result:Result<u64,String>){
        let cu=result.unwrap_or_else(|got|panic!("{name}: expected Custom({code}), got {got}"));assert!(!self.rows.lines().any(|l|l.split('\t').next()==Some(name)),"{name} twice");
        writeln!(self.rows,"{name}\t{code}\t{state}\t{slot}\t{cu}").unwrap();self.count+=1;println!("GHOST V48A REFUSED {name} code={code} at={state} slot={slot}");
    }
}

/// A wallet of the ring: its shielded keys, and the Solana address its Ed25519 key is.
struct Wallet{keys:ShieldedKeypair,address:ShieldedAddress,solana:Pubkey}
fn wallet(seed:u8)->Wallet{let k=Keypair::new_from_array([seed;32]);let keys=ShieldedKeypair::from_keypair(&k).unwrap();let address=keys.shielded_address().unwrap();assert_eq!(address.solana_address().unwrap().to_bytes(),k.pubkey().to_bytes());Wallet{keys,address,solana:k.pubkey()}}
/// The vault: a program address of the probe that owns notes as a market address would. Its nullifier secret is the
/// public constant zero, so only a signature of the program address can authorize a spend; its viewing point is a
/// hash output nobody holds a secret for.
struct Vault{address:ShieldedAddress,solana:Pubkey,key:NullifierKey}
fn vault()->Vault{
    let mut u=Sha256::hashv(&[b"GHOST V48A probe vault viewing point: no secret exists"]).unwrap();u[31]&=0x7f;let viewing=X25519Pubkey::from_u(u).unwrap();
    let (a,_)=Address::find_program_address(&[VAULT_SEED],&Address::new_from_array(RING));let key=NullifierKey::from_secret([0;31]);assert_eq!(key.pubkey().unwrap(),spr_interface::ZERO_NULLIFIER_PUBKEY);
    Vault{address:ShieldedAddress::for_pda(&a,key.pubkey().unwrap(),viewing),solana:key_of(&a),key}
}
fn key_of(a:&Address)->Pubkey{Pubkey::new_from_array(a.to_bytes())}
/// A note of the ring: it carries the ring's program id, and its commitment differs from the default-ring note
/// with the same opening.
fn note(owner:&ShieldedAddress,key:&NullifierKey,mint:Mint,amount:u64,index:u64,blinding:[u8;32])->WalletUtxo{
    assert_eq!(key.pubkey().unwrap(),owner.nullifier_pubkey);
    let utxo=Utxo{owner:owner.signing_pubkey,asset:mint,amount,blinding,ring_program_id:Some(Address::new_from_array(RING)),data:Data::default()};
    let hash=utxo.hash(&owner.nullifier_pubkey,&[0;32],&[0;32],0).unwrap();
    let plain=Utxo{ring_program_id:None,..utxo.clone()}.hash(&owner.nullifier_pubkey,&[0;32],&[0;32],0).unwrap();assert_ne!(hash,plain,"a ring note is not the default-ring note with the same opening");
    let nullifier=key.nullifier(&hash,&blinding).unwrap();assert_ne!(nullifier,[0;32]);
    WalletUtxo{utxo,nullifier_pubkey:owner.nullifier_pubkey,utxo_hash:hash,nullifier,tx_viewing_key:None,data_hash:None,ring_data_hash:None,tree_id:0,leaf_index:index,latest_tree_id:None,slot:0,tx_signature:Default::default(),slot_index:0}
}

/// The nullifier secrets of the owners of a transaction: each input is completed by the key that reproduces its
/// nullifier. The vault owns its notes with the public zero secret.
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
/// Membership of every input in the tree as it is now, and absence of its nullifier from the nullifier tree.
fn spend_proofs(inputs:&[WalletUtxo],st:&MerkleTree<Poseidon>,history:u64,nf:&IndexedMerkleTree<Poseidon,usize>,nf_root:[u8;32])->Vec<SpendProof>{
    let context=MerkleContext{tree_type:0,tree:Address::new_from_array(pda::tree(0).to_bytes())};
    inputs.iter().map(|n|{let i=n.leaf_index as usize;let w=nf.get_non_inclusion_proof(&BigUint::from_bytes_be(&n.nullifier)).unwrap();
        SpendProof{state:MerkleProof{leaf:n.utxo_hash,merkle_context:context.clone(),path:st.get_proof_of_leaf(i,true).unwrap().to_vec(),leaf_index:i as u64,root:st.root(),root_seq:0,root_index:history.try_into().unwrap()},
            nullifier:NonInclusionProof{leaf:n.nullifier,merkle_context:context.clone(),path:w.merkle_proof.to_vec(),low_element:w.leaf_lower_range_value,low_element_index:w.leaf_index as u64,high_element:w.leaf_higher_range_value,high_element_index:0,root:nf_root,root_seq:0,root_index:0}}}).collect()
}
/// What each output slot publishes as its tag. The stock transaction builder writes the owner's public key there,
/// on a ring as on the default ring. On the anonymous rail no proof holds the tag to anything, so a wallet can
/// write a tag only it and the recipient recognise; this encoder writes the tags it is given.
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
/// One real output: who owns it, with which nullifier key, which asset and how much.
struct Out<'a>{to:&'a ShieldedAddress,key:&'a NullifierKey,asset:Mint,amount:u64}
/// The SDK transaction of a ring operation: the given notes in, the given outputs in this order (the sender's
/// change is one of them), compact padding to the proof shape. Returns what the prover needs and the opened outputs.
/// `tags` are the tags the output slots publish; `None` leaves the stock builder's, the owners' public keys.
fn ring_transaction(inputs:&[WalletUtxo],payer:&Pubkey,sender:&Wallet,outs:&[Out],withdraw:Option<(u64,Pubkey)>,tags:Option<Vec<[u8;32]>>,shape:Shape,seed:[u8;32],next_index:u64)->(SppProofInputs,Vec<WalletUtxo>){
    let ring=Address::new_from_array(RING);let first=inputs[0].nullifier;assert_eq!(inputs.len(),shape.n_inputs(),"no padded input in this test");
    let mut tx=ConfidentialTransaction::new_compact_with_ring(inputs.to_vec(),Address::new_from_array(payer.to_bytes()),ring).unwrap().with_blinding_seed(seed).unwrap().with_output_tree_id(0).unwrap();
    let output_seed=derive_output_blinding_seed(&first,&seed).unwrap();let mut opened=Vec::new();
    for (i,o) in outs.iter().enumerate(){
        tx.add_output_utxo(SppProofOutputUtxo::new(o.asset,o.amount,*o.to).unwrap().with_ring_program_id(ring)).unwrap();
        opened.push(note(o.to,o.key,o.asset,o.amount,next_index+i as u64,derive_transact_output_blinding(&first,&output_seed,i as u32).unwrap()));
    }
    if let Some((amount,recipient))=withdraw{tx.withdraw_sol(amount,Address::new_from_array(recipient.to_bytes())).unwrap();}
    tx.pad_utxos_with_empty_outputs(shape,&sender.address).unwrap();
    let vk=sender.keys.get_transaction_viewing_key(&first).unwrap();
    let mut proof_inputs=match tags{
        None=>tx.finalize(&sender.address).unwrap().encrypt_with_viewing_key(&vk).unwrap(),
        Some(mut t)=>{assert_eq!(t.len(),outs.len());t.resize(shape.n_outputs(),[0;32]);OutputEncryption{sender:&sender.address,tx_viewing_key:&vk,encoder:&ViewTags(t)}.encrypt(tx).unwrap()}
    };
    // The pool instruction is ring_transact, and the proof expires.
    proof_inputs.external_data.instruction_discriminator=tag::RING_TRANSACT;proof_inputs.external_data.expiry_unix_ts=EXPIRY;
    assert_eq!(proof_inputs.input_utxos.len(),shape.n_inputs());assert_eq!(proof_inputs.output_utxos.len(),shape.n_outputs());
    for (i,n) in opened.iter().enumerate(){assert_eq!(proof_inputs.output_utxos[i].hash(0).unwrap(),n.utxo_hash,"SDK output opening {i}");}
    for o in &proof_inputs.output_utxos[outs.len()..]{assert!(o.is_dummy()&&o.compact);}
    (proof_inputs,opened)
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

/// A proven ring transaction as the probe takes it: the pool's own instruction behind the probe's first byte.
/// `door` 3 adds the ring's signature; `door` 4 adds the vault's too and wants the operator as its first account.
/// `owners` are the owners named as signers. A program address cannot sign a transaction: `vault` clears its flag
/// here, and only the probe can raise it again.
fn probe_transact(door:u8,operator:Option<Pubkey>,payer:Pubkey,owners:Vec<Pubkey>,vault:Option<Pubkey>,settle:Vec<TransactInterfaceTransferAccounts>,data:&TransactIxData)->Instruction{
    let (ring,tree)=(Pubkey::new_from_array(RING),pda::tree(0));
    let ix=RingTransact{payer,input_trees:vec![tree],output_tree:tree,ring_program_id:ring,owner_signers:owners,interface_transfer_accounts:settle,data:data.clone()}.instruction();
    assert_eq!((ix.program_id,ix.data[0]),(ring,tag::RING_TRANSACT));assert!(!ix.accounts.iter().any(|k|k.pubkey==pda::ring_auth(&ring).0&&k.is_signer),"the ring's address signs no transaction");
    let mut accounts=ix.accounts;
    if let Some(v)=vault{let n=accounts.iter_mut().filter(|k|k.pubkey==v).map(|k|k.is_signer=false).count();assert_eq!(n,1,"the vault address is among the owners once");}
    if let Some(op)=operator{accounts.insert(0,AccountMeta::new_readonly(op,true));}
    let mut d=vec![door];d.extend_from_slice(&ix.data);Instruction{program_id:ring,accounts,data:d}
}
/// What a wallet does with an output slot it recognises by its tag: decrypt the body with its own viewing key and
/// the key the transaction publishes, and hold the opening against the note. The ciphertext follows the 33 bytes in
/// which the stock builder names the recipient; the wallet does not need them.
fn reads(w:&Wallet,d:&TransactIxData,slot:usize,n:&WalletUtxo)->bool{
    let body=d.outputs[slot].data.as_ref().unwrap();assert_eq!((body[0],u32::from_le_bytes(body[1..5].try_into().unwrap()) as usize,body[5]),(1,body.len()-5,4),"an encrypted body of the ring scheme");
    let Ok(plain)=w.keys.decrypt_utxo(&body[BODY_KEY.end..],&X25519Pubkey::from_bytes(d.tx_viewing_pk).unwrap(),d.salt,slot as u32) else{return false};
    let Ok(p)=ConfidentialOutputPlaintext::deserialize(&plain) else{return false};
    (p.asset_id,p.amount,p.blinding,p.ring_program_id)==(n.utxo.asset.asset_id,n.utxo.amount,n.utxo.blinding,n.utxo.ring_program_id)
}

/// The simulated ledger with what this test expects of it: the tree as computed here, the rows it writes out.
struct Ledger{a:Accounts,st:MerkleTree<Poseidon>,nf_root:[u8;32],leaves:u64,history:u64,queue:Vec<u64>,steps:usize,ops:usize,deposits:usize,snap:PathBuf,tokens:[Pubkey;2],roles:Vec<(&'static str,Pubkey)>,
    leaf_rows:String,op_rows:String,record_rows:String,lamport_rows:String,token_rows:String,account_rows:String,deposit_rows:String,published:Vec<(String,Vec<u8>,Vec<u8>)>}
/// What a ring transaction is expected to do besides spending and making notes.
struct Expect<'a>{name:&'a str,slot:u64,rail:&'a str,payer:(&'a str,Pubkey),signers:Vec<Pubkey>,inputs:&'a [WalletUtxo],opened:&'a [WalletUtxo],withdrawn:Option<(u64,Pubkey)>}
impl Ledger{
    /// Every instruction that ran: whom it named, what it carried, and what it did to each balance this test watches.
    fn record(&mut self,name:&str,slot:u64,ix:&Instruction,before:&Accounts){
        for (what,key) in &self.roles{writeln!(self.lamport_rows,"{name}\t{what}\t{}\t{}",peek(before,key).lamports,peek(&self.a,key).lamports).unwrap();}
        for (what,key) in [("operator_tokens",self.tokens[0]),("token_vault",self.tokens[1])]{writeln!(self.token_rows,"{name}\t{what}\t{}\t{}",token(get(before,&key)),token(get(&self.a,&key))).unwrap();}
        for (j,k) in ix.accounts.iter().enumerate(){writeln!(self.account_rows,"{name}\t{j}\t{}\t{}\t{}",hex(k.pubkey.as_ref()),k.is_signer as u8,k.is_writable as u8).unwrap();}
        fs::write(self.snap.join(format!("{slot}-{name}.ix.bin")),&ix.data).unwrap();
        self.published.push((name.to_string(),ix.data.clone(),ix.accounts.iter().flat_map(|k|k.pubkey.to_bytes()).collect()));self.steps+=1;
    }
    /// An instruction of the pool's governance or of the probe that moves no note: only `changed` may change.
    fn plain(&mut self,m:&Mollusk,ix:&Instruction,name:&str,slot:u64,changed:&[Pubkey])->u64{
        let before=self.a.clone();let (after,cu)=run(m,ix,&self.a,name);self.a=after;
        for (key,x) in &self.a{assert!(changed.contains(key)||peek(&before,key)==*x,"{name}: unexpected change to {key}");}
        self.record(name,slot,ix,&before);cu
    }
    /// One ring deposit, held against the notes computed beforehand: they are the next leaves under one new root,
    /// the depositor paid exactly what was deposited and no fee, custody received it, and nothing else changed.
    fn deposit(&mut self,m:&Mollusk,ix:&Instruction,name:&str,slot:u64,by:(&str,Pubkey),notes:&[&WalletUtxo])->u64{
        let (tree,sol)=(pda::tree(0),pda::sol_interface());let [from,vault]=self.tokens;
        let before=self.a.clone();let (after,cu)=run(m,ix,&self.a,name);self.a=after;
        for n in notes{assert_eq!(n.leaf_index,self.leaves);self.st.append(&n.utxo_hash).unwrap();writeln!(self.leaf_rows,"{}\t{slot}\t{name}\t{}",self.leaves,hex(&n.utxo_hash)).unwrap();self.leaves+=1;}self.history+=1;
        let (leaves,history,root,root_nf)=tree_state(&self.a,tree);assert_eq!((leaves,history,root,root_nf),(self.leaves,self.history,self.st.root(),self.nf_root),"{name}: the deposit made exactly the ring notes computed here");
        let lamports:u64=notes.iter().filter(|n|n.utxo.asset==Mint::SOL).map(|n|n.utxo.amount).sum();let units:u64=notes.iter().filter(|n|n.utxo.asset!=Mint::SOL).map(|n|n.utxo.amount).sum();
        assert_eq!((get(&before,&by.1).lamports-get(&self.a,&by.1).lamports,get(&self.a,&sol).lamports-get(&before,&sol).lamports,get(&self.a,&tree).lamports),(lamports,lamports,get(&before,&tree).lamports),"{name}: a deposit costs what it deposits, and no fee");
        assert_eq!((token(get(&before,&from))-token(get(&self.a,&from)),token(get(&self.a,&vault))-token(get(&before,&vault))),(units,units),"{name}: tokens");
        for (key,x) in &self.a{assert!([tree,by.1,sol,from,vault].contains(key)||peek(&before,key)==*x,"{name}: unexpected change to {key}");}
        fs::write(self.snap.join(format!("{slot}-{name}.tree.bin")),&get(&self.a,&tree).data).unwrap();
        writeln!(self.deposit_rows,"{name}\t{slot}\t{}\t{lamports}\t{units}\t{}\t{leaves}\t{history}\t{}\t{}\t{}\t{cu}",by.0,notes.len(),hex(&root),ix.data.len(),ix.accounts.len()).unwrap();
        self.record(name,slot,ix,&before);self.deposits+=1;
        println!("GHOST V48A RING DEPOSIT {name} by={} lamports={lamports} token_units={units} notes={} leaves={leaves} history={history} recipient_named=false instruction_bytes={} accounts={} compute_units={cu}",by.0,notes.len(),ix.data.len(),ix.accounts.len());cu
    }
    /// Runs one ring transaction and holds the result against everything computed beforehand: one nullifier record
    /// per input, the outputs appended as the next leaves, one new root, custody moved only by a withdrawal, the
    /// payer charged the tree fee, and nothing else changed.
    fn transact(&mut self,m:&Mollusk,ix:&Instruction,proven:&TransactIxData,x:Expect)->u64{
        let (tree,sol,spp)=(pda::tree(0),pda::sol_interface(),Pubkey::new_from_array(SHIELDED_POOL_PROGRAM_ID));let name=x.name;
        let nf_rent=m.sysvars.rent.minimum_balance(11);let fee=default_tree_fees().fee_per_tree;
        assert_eq!(ix.accounts.iter().filter(|k|k.is_signer).map(|k|k.pubkey).collect::<HashSet<_>>(),x.signers.iter().copied().collect::<HashSet<_>>(),"{name}: who signs the transaction");
        assert_eq!(proven.inputs.len(),x.inputs.len());assert_eq!(proven.outputs.len(),x.opened.len());assert_eq!(proven.tree_contexts.len(),1);assert_eq!(u64::from(proven.tree_contexts[0].utxo_tree_root_index),self.history,"{name}: proven against the newest root");
        for (j,n) in x.inputs.iter().enumerate(){assert_eq!(proven.inputs[j].nullifier_hash,n.nullifier,"{name}: nullifier {j}");}
        for (j,n) in x.opened.iter().enumerate(){assert_eq!(proven.outputs[j].utxo_hash,n.utxo_hash,"{name}: output {j}");}
        let records:Vec<Pubkey>=proven.inputs.iter().map(|n|pda::nullifier_pda(&tree,&n.nullifier_hash).0).collect();
        for r in &records{assert_eq!(peek(&self.a,r),Account::default(),"{name}: nullifier record addresses are not pre-funded");}
        let before=self.a.clone();let (after,cu)=run(m,ix,&self.a,name);self.a=after;
        for (j,r) in records.iter().enumerate(){let k=get(&self.a,r);assert_eq!((k.owner,k.data.len(),k.lamports),(spp,11,nf_rent));self.queue.push(u64::from_le_bytes(k.data[1..9].try_into().unwrap()));
            writeln!(self.record_rows,"{name}\t{j}\t{}\t{}\t{}\t{}",hex(r.as_ref()),hex(&proven.inputs[j].nullifier_hash),k.lamports,hex(&k.data)).unwrap();}
        for n in x.opened{assert_eq!(n.leaf_index,self.leaves);self.st.append(&n.utxo_hash).unwrap();writeln!(self.leaf_rows,"{}\t{}\t{name}\t{}",self.leaves,x.slot,hex(&n.utxo_hash)).unwrap();self.leaves+=1;}self.history+=1;
        let (leaves,history,root,root_nf)=tree_state(&self.a,tree);assert_eq!((leaves,history,root,root_nf),(self.leaves,self.history,self.st.root(),self.nf_root),"{name}: the outputs appended, one root per operation");
        // Lamports, to the unit: the payer pays the tree fee, the tree funds the records, custody moves by a withdrawal only.
        let out=x.withdrawn.map(|w|w.0).unwrap_or(0);
        assert_eq!(get(&before,&x.payer.1).lamports-get(&self.a,&x.payer.1).lamports,fee,"{name}: what the payer paid");
        assert_eq!(get(&self.a,&tree).lamports as i128-get(&before,&tree).lamports as i128,fee as i128-(records.len() as u64*nf_rent) as i128,"{name}: tree");
        assert_eq!(get(&before,&sol).lamports-get(&self.a,&sol).lamports,out,"{name}: custody");
        if let Some((amount,to))=x.withdrawn{assert_eq!(peek(&self.a,&to).lamports-peek(&before,&to).lamports,amount,"{name}: the withdrawal arrived");}
        let allowed:HashSet<Pubkey>=[x.payer.1,tree].into_iter().chain(records.iter().copied()).chain(x.withdrawn.iter().flat_map(|w|[sol,w.1])).collect();
        for (key,v) in &self.a{assert!(allowed.contains(key)||peek(&before,key)==*v,"{name}: unexpected change to {key}");}
        fs::write(self.snap.join(format!("{}-{name}.tree.bin",x.slot)),&get(&self.a,&tree).data).unwrap();
        let tags:Vec<String>=proven.outputs.iter().map(|o|match o.owner_tag{OwnerTag::Inline(t)=>hex(&t),OwnerTag::Account(n)=>format!("account{n}")}).collect();
        writeln!(self.op_rows,"{name}\t{}\t{}\t{}\t{}\t{}\t{}\t{leaves}\t{history}\t{}\t{}\t{}\t{out}\t{cu}\t{}",x.slot,x.rail,x.payer.0,x.signers.len(),x.inputs.len(),x.opened.len(),hex(&root),ix.data.len(),ix.accounts.len(),tags.join(",")).unwrap();
        self.record(name,x.slot,ix,&before);self.ops+=1;
        println!("GHOST V48A RING TRANSACT {name} rail={} payer={} signers={} inputs={} outputs={} leaves={leaves} history={history} withdrawn={out} instruction_bytes={} accounts={} compute_units={cu}",x.rail,x.payer.0,x.signers.len(),x.inputs.len(),x.opened.len(),ix.data.len(),ix.accounts.len());cu
    }
}
/// Builds and proves one ring transaction against the tree as the ledger holds it now, and says how long the proof took.
#[allow(clippy::too_many_arguments)]
fn prove_op(name:&str,prover:&ProverClient,l:&Ledger,nf:&IndexedMerkleTree<Poseidon,usize>,inputs:&[WalletUtxo],payer:&Pubkey,sender:&Wallet,outs:&[Out],withdraw:Option<(u64,Pubkey)>,tags:Option<Vec<[u8;32]>>,shape:Shape,seed:[u8;32],hidden:bool,keys:&Keys)->(TransactIxData,Vec<WalletUtxo>){
    let (n_in,n_out)=(shape.n_inputs(),shape.n_outputs());let (proof_inputs,opened)=ring_transaction(inputs,payer,sender,outs,withdraw,tags,shape,seed,l.leaves);
    let started=std::time::Instant::now();let data=prove_ring(prover,&proof_inputs,&spend_proofs(inputs,&l.st,l.history,nf,l.nf_root),if hidden{Some(sender)}else{None},keys);
    println!("GHOST V48A PROVED {name} rail={} shape={n_in}x{n_out} seconds={:.1}",if hidden{"anonymous"}else{"owner_signed"},started.elapsed().as_secs_f64());(data,opened)
}

#[test]
fn ring_rail(){
    println!("V48A ring rail");
    let c=PathBuf::from(std::env::var("GHOST_V48A_OUT").unwrap());let snap=c.join("snapshots");fs::create_dir(&snap).unwrap();
    let w:Vec<Wallet>=ROLES.iter().map(|r|wallet(r.1)).collect();let v=vault();
    let ring=Pubkey::new_from_array(RING);let spp=Pubkey::new_from_array(SHIELDED_POOL_PROGRAM_ID);let sys=Pubkey::default();let tree=pda::tree(0);let sol=pda::sol_interface();let token_pid=pda::spl_token_program_id();let auth=pda::shielded_pool_cpi_authority();
    let ring_auth=pda::ring_auth(&ring).0;let config=pda::protocol_config();let mint=Pubkey::new_from_array(TOKEN);let token_vault=pda::spl_interface(&mint);let operator_tokens=pda::associated_token_address(&w[OPERATOR].solana,&mint);
    assert_eq!(Pubkey::find_program_address(&[VAULT_SEED],&ring).0,v.solana);
    let probe_elf=fs::read(c.join("sbf/ghost_atomic_cpi_gate.so")).unwrap();let token_elf=fs::read(c.join("token.so")).unwrap();
    let mut m=Mollusk::default();m.compute_budget.compute_unit_limit=1_400_000;at(&mut m,100);
    m.add_program_with_loader_and_elf(&spp,&LOADER_V3,&fs::read(c.join("spp.so")).unwrap());m.add_program_with_loader_and_elf(&token_pid,&LOADER_V2,&token_elf);m.add_program_with_loader_and_elf(&ring,&LOADER_V3,&probe_elf);
    let rent=|n:usize|m.sysvars.rent.minimum_balance(n);let (rent0,nf_rent,ring_rent,tree_rent)=(rent(0),rent(11),rent(RingConfig::SIZE),rent(tree_account_size()));let fee=default_tree_fees().fee_per_tree;
    // The shielded tree, empty, as the pool initializes it.
    let mut data=vec![0;tree_account_size()];let st=MerkleTree::<Poseidon>::new(STATE_TREE_HEIGHT,0);
    let nf_root={let mut t=TreeAccount::init(&mut data,TREE_ACCOUNT_DISCRIMINATOR,STATE_HEIGHT as u8,tree.to_bytes(),0,nullifier_tree_params(),default_tree_fees()).unwrap();assert_eq!(t.utxo_tree().root(),st.root());t.get_nullifier_tree_root(0).unwrap()};
    let nf=IndexedMerkleTree::<Poseidon,usize>::new_with_next_value(NULLIFIER_TREE_HEIGHT,0,BigUint::parse_bytes(BN254_MODULUS_DEC.as_bytes(),10).unwrap()-1u32).unwrap();assert_eq!(nf.root(),nf_root);
    // The pool's protocol config, as a pool whose governance decides which rings may work: ring activation is not
    // open to all, and the ring-activation authority is the synthetic governance key.
    let protocol={let mut d=vec![0u8;ProtocolConfig::SIZE];d[0]=PROTOCOL_CONFIG;for (i,k) in [[201u8;32],[202;32],[203;32],w[GOVERNANCE].solana.to_bytes(),[204;32]].iter().enumerate(){d[1+32*i..33+32*i].copy_from_slice(k);}
        d[164..166].copy_from_slice(&1u16.to_le_bytes());let p=ProtocolConfig::from_account_bytes(&d).unwrap();assert!(!p.allows_permissionless_ring_activation()&&!p.allows_permissionless_spl_interface_creation());assert_eq!(p.ring_creation_authority.to_bytes(),w[GOVERNANCE].solana.to_bytes());d};
    const WALLET:u64=200_000_000_000;
    let mut a:Accounts=vec![(tree,acct(spp,data,tree_rent+10_000_000_000)),(spp,create_program_account_loader_v3(&spp)),keyed_account_for_system_program(),(sol,acct(sys,vec![],rent0)),(auth,acct(sys,vec![],rent0)),
        (token_pid,create_program_account_loader_v2(&token_elf)),(ring,create_program_account_loader_v3(&ring)),(config,acct(spp,protocol.clone(),rent(ProtocolConfig::SIZE)))];
    for x in &w{a.push((x.solana,acct(sys,vec![],WALLET)));}
    {let (mint_rent,token_rent)=(rent(82),rent(165));a.push((mint,acct(token_pid,vec![0;82],mint_rent)));a.push((token_vault,acct(token_pid,vec![0;165],token_rent)));a.push((operator_tokens,acct(token_pid,vec![0;165],token_rent)));}
    assert_eq!(a.iter().map(|(k,_)|*k).collect::<HashSet<_>>().len(),a.len());
    let mut refusals=Refusals{rows:String::new(),count:0};
    let rw=|k|AccountMeta::new(k,false);let ro=|k|AccountMeta::new_readonly(k,false);let tx=|accounts,data|Instruction{program_id:token_pid,accounts,data};
    // The token: six decimals, its supply minted to the operator. The pool's vault for it is put in place by the test.
    const SUPPLY:u64=1_000_000_000_000;
    {let op=w[OPERATOR].solana;let mut d=vec![20,6];d.extend_from_slice(op.as_ref());d.push(0);a=run(&m,&tx(vec![rw(mint)],d),&a,"initialize_mint").0;
        for (k,owner) in [(token_vault,auth),(operator_tokens,op)]{let mut d=vec![18];d.extend_from_slice(owner.as_ref());a=run(&m,&tx(vec![rw(k),ro(mint)],d),&a,"initialize_token_account").0;}
        let mut d=vec![7];d.extend_from_slice(&SUPPLY.to_le_bytes());a=run(&m,&tx(vec![rw(mint),rw(operator_tokens),AccountMeta::new_readonly(op,true)],d),&a,"mint_the_supply").0;}
    let start=a.clone();
    let roles:Vec<(&'static str,Pubkey)>=ROLES.iter().zip(&w).map(|(r,x)|(r.0,x.solana)).chain([("tree",tree),("custody",sol),("ring_account",ring_auth),("vault_address",v.solana)]).collect();
    let mut l=Ledger{a,st,nf_root,leaves:0,history:0,queue:Vec::new(),steps:0,ops:0,deposits:0,snap:snap.clone(),tokens:[operator_tokens,token_vault],roles,leaf_rows:String::new(),op_rows:String::new(),record_rows:String::new(),
        lamport_rows:String::new(),token_rows:String::new(),account_rows:String::new(),deposit_rows:String::new(),published:Vec::new()};
    let (alice,bob)=(&w[ALICE],&w[BOB]);let (akey,bkey)=(&alice.keys.nullifier_key,&bob.keys.nullifier_key);
    let (relayer,funder,operator,governance,stranger,payee)=(w[RELAYER].solana,w[FUNDER].solana,w[OPERATOR].solana,w[GOVERNANCE].solana,w[STRANGER].solana,w[PAYEE].solana);
    // The probe's instructions and the pool's two governance instructions.
    let register=|payer:Pubkey|Instruction{program_id:ring,accounts:vec![AccountMeta::new(payer,true),ro(config),rw(ring_auth),ro(sys),ro(spp)],data:vec![1]};
    let activation=|by:Pubkey,active:bool,rail:bool|Instruction{program_id:spp,accounts:vec![AccountMeta::new_readonly(by,true),ro(config),rw(ring_auth)],data:vec![tag::SET_RING_ACTIVATION,active as u8,rail as u8]};
    let deposit=|depositor:Pubkey,entries:Vec<RingAssetDeposit>|{let ix=RingDeposit{tree,depositor,ring_program_id:ring,deposits:entries}.instruction().unwrap();assert_eq!((ix.program_id,ix.data[0]),(ring,tag::RING_DEPOSIT));
        assert_eq!(ix.accounts.iter().filter(|x|x.is_signer).map(|x|x.pubkey).collect::<Vec<_>>(),vec![depositor]);let mut data=vec![2];data.extend_from_slice(&ix.data);Instruction{program_id:ring,accounts:ix.accounts,data}};
    // The ring's account at the pool, byte for byte: discriminator, ring authority (zero), ring program, the authority
    // rail, paused, activated, bump.
    let bump=pda::ring_auth(&ring).1;
    let ring_image=|active:bool,rail:bool|{let mut d=vec![0u8;RingConfig::SIZE];d[0]=RING_CONFIG;d[33..65].copy_from_slice(&RING);d[65]=rail as u8;d[67]=active as u8;d[68]=bump;d};
    // A ring deposit names an amount and an asset in public, and not its recipient: it carries the hash of the owner
    // with a blinding the recipient chose. The tag is whatever the depositor writes; here the recipient chose it too.
    let entry=|to:&ShieldedAddress,view_tag:[u8;32],asset:DepositAsset,amount:u64,blinding:[u8;32],n:u64|{let mut u=prf("deposit-ephemeral",n);u[31]&=0x7f;
        RingAssetDeposit{asset,view_tag,owner_utxo_hash:owner_utxo_hash(&to.owner_hash().unwrap(),&blinding).unwrap(),amount,ring_data_hash:[0;32],encrypted:EncryptedRingDepositData{tx_viewing_pk:*X25519Pubkey::from_u(u).unwrap().as_bytes(),salt:[0;16],ciphertext:Vec::new()}}};
    let base=Mint::new(Address::new_from_array(TOKEN),6);
    let sol_note=|to:&Wallet,amount:u64,index:u64,n:u64|note(&to.address,&to.keys.nullifier_key,Mint::SOL,amount,index,prf("deposit-blinding",n));

    // ---------- 100: before the ring exists ----------
    let a1=sol_note(alice,5_000_000_000,0,1);let a2=sol_note(alice,2_000_000_000,1,2);
    let alice_entries=||vec![entry(&alice.address,alice.keys.get_sender_view_tag(0).unwrap(),DepositAsset::Sol,a1.utxo.amount,a1.utxo.blinding,1),entry(&alice.address,alice.keys.get_sender_view_tag(1).unwrap(),DepositAsset::Sol,a2.utxo.amount,a2.utxo.blinding,2)];
    let fund_alice=deposit(funder,alice_entries());
    refusals.add("deposit_before_the_ring_is_registered",7014,"unregistered",100,refuse(&m,&fund_alice,&l.a,7014));
    // ---------- registration: anybody may register a ring program; on this pool it is born inactive ----------
    let reg=register(operator);
    for (name,code,ix) in [("probe_without_data",7300,Instruction{data:vec![],..reg.clone()}),("probe_unknown_instruction",7300,Instruction{data:vec![9],..reg.clone()}),("registration_with_more_data",7301,Instruction{data:vec![1,0],..reg.clone()}),
        ("registration_without_the_payer_signature",7301,{let mut ix=reg.clone();ix.accounts[0].is_signer=false;ix}),("registration_without_the_pool_program",7302,{let mut ix=reg.clone();ix.accounts[4].pubkey=stranger;ix})]{
        refusals.add(name,code,"unregistered",100,refuse(&m,&ix,&l.a,code));}
    let before=l.a.clone();let cu=l.plain(&m,&reg,"registration",100,&[ring_auth,operator]);
    assert_eq!(get(&l.a,&ring_auth).owner,spp);assert_eq!(get(&l.a,&ring_auth).data,ring_image(false,false),"the ring's account as registered");assert_eq!(get(&l.a,&ring_auth).lamports,ring_rent);
    assert_eq!(get(&before,&operator).lamports-get(&l.a,&operator).lamports,ring_rent);
    fs::write(snap.join("100-registration.ring.bin"),&get(&l.a,&ring_auth).data).unwrap();
    println!("GHOST V48A RING REGISTERED program={} account_bytes={} activated=false authority_rail=false ring_authority=none compute_units={cu}",hex(ring.as_ref()),RingConfig::SIZE);
    refusals.add("registration_twice",0,"registered",100,refuse(&m,&reg,&l.a,0));
    refusals.add("deposit_before_activation",7059,"registered",100,refuse(&m,&fund_alice,&l.a,7059));
    // ---------- 102: activation: the pool's governance decides, and nobody else ----------
    at(&mut m,102);
    refusals.add("activation_by_a_stranger",7003,"registered",102,refuse(&m,&activation(stranger,true,false),&l.a,7003));
    refusals.add("activation_by_the_one_who_registered",7003,"registered",102,refuse(&m,&activation(operator,true,false),&l.a,7003));
    {let mut ix=activation(governance,true,false);ix.accounts[0].is_signer=false;refusals.add("activation_without_the_governance_signature",20009,"registered",102,refuse(&m,&ix,&l.a,20009));}
    let cu=l.plain(&m,&activation(governance,true,false),"activation",102,&[ring_auth]);
    assert_eq!(get(&l.a,&ring_auth).data,ring_image(true,false),"the ring's account once activated");
    fs::write(snap.join("102-activation.ring.bin"),&get(&l.a,&ring_auth).data).unwrap();
    println!("GHOST V48A RING ACTIVATED by=governance activated=true authority_rail=false compute_units={cu}");
    // Nobody can pause this ring: its ring authority is zero, and the pool lets only that authority set the pause.
    let pause=|by:Pubkey|Instruction{program_id:spp,accounts:vec![AccountMeta::new_readonly(by,true),rw(ring_auth)],data:vec![tag::UPDATE_RING_CONFIG,1]};
    for (who,name) in [(operator,"the_one_who_registered"),(governance,"governance"),(stranger,"a_stranger")]{refusals.add(&format!("pause_by_{name}"),7003,"active",102,refuse(&m,&pause(who),&l.a,7003));}

    // ---------- 110: a deposit: amount and asset are public, the recipient is not named ----------
    at(&mut m,110);
    {let mut ix=fund_alice.clone();ix.accounts[1].is_signer=false;refusals.add("deposit_without_the_depositor_signature",20009,"active",110,refuse(&m,&ix,&l.a,20009));}
    {let mut ix=RingDeposit{tree,depositor:funder,ring_program_id:ring,deposits:alice_entries()}.cpi_instruction().unwrap();assert_eq!(ix.program_id,spp);for k in ix.accounts.iter_mut(){if k.pubkey==ring_auth{k.is_signer=false;}}
        refusals.add("deposit_sent_to_the_pool_without_the_ring",20009,"active",110,refuse(&m,&ix,&l.a,20009));}
    refusals.add("deposit_through_the_transfer_door",7301,"active",110,refuse(&m,&Instruction{data:{let mut d=fund_alice.data.clone();d[0]=3;d},..fund_alice.clone()},&l.a,7301));
    l.deposit(&m,&fund_alice,"deposit_for_alice",110,("funder",funder),&[&a1,&a2]);
    // ---------- 112: the vault's notes: a program address owns them, as a market address would ----------
    at(&mut m,112);
    let v1=note(&v.address,&v.key,base,SUPPLY,2,prf("deposit-blinding",3));let v2=note(&v.address,&v.key,Mint::SOL,3_000_000_000,3,prf("deposit-blinding",4));
    let fund_vault=deposit(operator,vec![entry(&v.address,prf("vault-tag",0),DepositAsset::Spl(DepositSplAccounts{mint,user_token:operator_tokens,token_program:token_pid}),SUPPLY,v1.utxo.blinding,3),entry(&v.address,prf("vault-tag",1),DepositAsset::Sol,v2.utxo.amount,v2.utxo.blinding,4)]);
    l.deposit(&m,&fund_vault,"deposit_for_the_vault",112,("operator",operator),&[&v1,&v2]);

    // ---------- 120: a hidden owner pays; the transaction is built as the stock builder builds it ----------
    at(&mut m,120);let prover=local_prover();
    let (d120,o120)=prove_op("payment_stock_tags",&prover,&l,&nf,&[a2.clone()],&relayer,alice,&[Out{to:&bob.address,key:bkey,asset:Mint::SOL,amount:500_000_000},Out{to:&alice.address,key:akey,asset:Mint::SOL,amount:1_500_000_000}],None,None,Shape::new(1,2),prf("seed",120),true,&Keys(vec![akey]));
    let ix120=probe_transact(3,None,relayer,vec![],None,vec![],&d120);
    l.transact(&m,&ix120,&d120,Expect{name:"payment_stock_tags",slot:120,rail:"anonymous",payer:("relayer",relayer),signers:vec![relayer],inputs:&[a2.clone()],opened:&o120,withdrawn:None});
    let (b1,a3)=(o120[0].clone(),o120[1].clone());
    // The stock builder wrote each owner's public key as the slot's tag, and each owner's viewing key into the body.
    for (j,x) in [(0,bob),(1,alice)]{assert_eq!(d120.outputs[j].owner_tag,OwnerTag::Inline(x.solana.to_bytes()),"the stock tag is the owner's public key");assert_eq!(&d120.outputs[j].data.as_ref().unwrap()[BODY_KEY],&x.keys.viewing_pubkey().as_bytes()[..],"the stock body names the owner's viewing key");assert!(reads(x,&d120,j,&o120[j]));}

    // ---------- 130: the same payment with tags only the two wallets recognise ----------
    at(&mut m,130);
    let tags130=vec![alice.keys.get_send_shared_view_tag(&bob.keys.viewing_pubkey(),0).unwrap(),alice.keys.get_sender_view_tag(2).unwrap()];
    assert_eq!(tags130[0],bob.keys.get_recipient_shared_view_tag(&alice.keys.viewing_pubkey(),0).unwrap(),"bob computes the same tag from his own key and alice's address");
    let (d130,o130)=prove_op("payment_view_tags",&prover,&l,&nf,&[a3.clone()],&relayer,alice,&[Out{to:&bob.address,key:bkey,asset:Mint::SOL,amount:250_000_000},Out{to:&alice.address,key:akey,asset:Mint::SOL,amount:1_250_000_000}],None,Some(tags130.clone()),Shape::new(1,2),prf("seed",130),true,&Keys(vec![akey]));
    let ix130=probe_transact(3,None,relayer,vec![],None,vec![],&d130);
    for j in 0..2{assert_eq!(d130.outputs[j].owner_tag,OwnerTag::Inline(tags130[j]));assert_eq!(&d130.outputs[j].data.as_ref().unwrap()[BODY_KEY],&d130.tx_viewing_pk[..]);}
    // The proven transaction, altered or misdirected. Each is refused, and a refused instruction leaves nothing.
    {let altered=|f:&dyn Fn(&mut TransactIxData)|{let mut d=d130.clone();f(&mut d);probe_transact(3,None,relayer,vec![],None,vec![],&d)};
     let moved=|f:&dyn Fn(&mut Instruction)|{let mut ix=ix130.clone();f(&mut ix);ix};
     let direct={let mut ix=RingTransact{payer:relayer,input_trees:vec![tree],output_tree:tree,ring_program_id:ring,owner_signers:vec![],interface_transfer_accounts:vec![],data:d130.clone()}.cpi_instruction();assert_eq!(ix.program_id,spp);for k in ix.accounts.iter_mut(){if k.pubkey==ring_auth{k.is_signer=false;}}ix};
     assert_eq!(ix130.accounts[6].pubkey,pda::nullifier_pda(&tree,&a3.nullifier).0);assert_eq!(ix130.accounts[2].pubkey,spp);
     for (name,code,ix) in [
        ("transfer_with_another_output",7008,altered(&|d|d.outputs[0].utxo_hash[31]^=1)),
        ("transfer_with_another_tag",7008,altered(&|d|d.outputs[0].owner_tag=OwnerTag::Inline(bob.solana.to_bytes()))),
        ("transfer_with_another_ciphertext",7008,altered(&|d|{let b=d.outputs[1].data.as_mut().unwrap();let n=b.len()-1;b[n]^=1;})),
        ("transfer_with_another_expiry",7008,altered(&|d|d.expiry_unix_ts+=1)),
        ("transfer_with_another_nullifier",7008,altered(&|d|d.inputs[0].nullifier_hash[31]^=1)),
        ("transfer_claiming_the_owner_signed_rail",7008,altered(&|d|d.circuit=CircuitId::ConfidentialRingEddsa(1,2,N_PUBLIC_SLOTS as u8))),
        ("transfer_with_a_wrong_nullifier_record",7046,moved(&|ix|ix.accounts[6].pubkey=pda::nullifier_pda(&tree,&[9;32]).0)),
        ("transfer_through_the_deposit_door",7301,moved(&|ix|ix.data[0]=2)),
        ("transfer_through_the_vault_door_without_the_operator",7303,moved(&|ix|ix.data[0]=4)),
        ("authority_rail_through_the_probe",7301,moved(&|ix|ix.data[1]=tag::RING_AUTHORITY_TRANSACT)),
        ("merge_through_the_probe",7301,moved(&|ix|ix.data[1]=tag::RING_MERGE_TRANSACT)),
        ("transfer_naming_the_ring_address_twice",7302,moved(&|ix|ix.accounts.push(AccountMeta::new_readonly(ring_auth,false)))),
        ("transfer_naming_the_probe_itself",7302,moved(&|ix|ix.accounts.push(AccountMeta::new_readonly(ring,false)))),
        ("transfer_without_the_pool_program",7302,moved(&|ix|ix.accounts[2].pubkey=stranger)),
        ("transfer_sent_to_the_pool_without_the_ring",20009,direct),
     ]{refusals.add(name,code,"active",130,refuse(&m,&ix,&l.a,code));}}
    m.sysvars.clock.unix_timestamp=EXPIRY as i64+1;refusals.add("transfer_after_its_expiry",7005,"active",130,refuse(&m,&ix130,&l.a,7005));m.sysvars.clock.unix_timestamp=NOW;
    // The proof does not say who pays. The same proven transaction is accepted from any payer, here a stranger, on a
    // copy of the ledger that is thrown away: no relayer can hold a user's transaction to itself, and whoever submits
    // it pays the fee and changes nothing else.
    {let other=probe_transact(3,None,stranger,vec![],None,vec![],&d130);let (copy,_)=run(&m,&other,&l.a,"the same transfer from another payer");
        assert_eq!((get(&l.a,&stranger).lamports-get(&copy,&stranger).lamports,get(&copy,&relayer).lamports),(fee,get(&l.a,&relayer).lamports));assert_eq!(tree_state(&copy,tree).0,l.leaves+2);
        println!("GHOST V48A ANY PAYER payment_view_tags accepted_from=stranger fee_paid_by=stranger");}
    l.transact(&m,&ix130,&d130,Expect{name:"payment_view_tags",slot:130,rail:"anonymous",payer:("relayer",relayer),signers:vec![relayer],inputs:&[a3.clone()],opened:&o130,withdrawn:None});
    let (b2,a4)=(o130[0].clone(),o130[1].clone());
    refusals.add("transfer_replayed",7043,"active",130,refuse(&m,&ix130,&l.a,7043));
    assert!(reads(bob,&d130,0,&b2)&&reads(alice,&d130,1,&a4),"each owner reads its own slot");
    assert!(!reads(alice,&d130,0,&b2)&&!reads(&w[STRANGER],&d130,0,&b2)&&!reads(bob,&d130,1,&a4),"only the owner's viewing key opens a slot");

    // ---------- 140: the shape of a trade: a hidden owner and a program address spend together ----------
    at(&mut m,140);const TRADE_TOKENS:u64=100_000_000_000;const TRADE_LAMPORTS:u64=1_000_000_000;
    let in140=[a1.clone(),v1.clone(),v2.clone()];
    let out140=[Out{to:&v.address,key:&v.key,asset:base,amount:SUPPLY-TRADE_TOKENS},Out{to:&v.address,key:&v.key,asset:Mint::SOL,amount:v2.utxo.amount+TRADE_LAMPORTS},Out{to:&alice.address,key:akey,asset:base,amount:TRADE_TOKENS},Out{to:&alice.address,key:akey,asset:Mint::SOL,amount:a1.utxo.amount-TRADE_LAMPORTS}];
    let tags140=vec![prf("vault-tag",2),prf("vault-tag",3),alice.keys.get_sender_view_tag(3).unwrap(),alice.keys.get_sender_view_tag(4).unwrap()];
    let (d140,o140)=prove_op("trade_shape",&prover,&l,&nf,&in140,&relayer,alice,&out140,None,Some(tags140),Shape::new(3,4),prf("seed",140),true,&Keys(vec![akey,&v.key]));
    let ix140=probe_transact(4,Some(operator),relayer,vec![v.solana],Some(v.solana),vec![],&d140);
    for (name,code,ix) in [
        ("trade_without_the_operator_signature",7303,{let mut ix=ix140.clone();ix.accounts[0].is_signer=false;ix}),
        ("trade_with_a_stranger_as_operator",7303,probe_transact(4,Some(stranger),relayer,vec![v.solana],Some(v.solana),vec![],&d140)),
        ("trade_through_the_plain_door",7009,probe_transact(3,None,relayer,vec![v.solana],Some(v.solana),vec![],&d140)),
        ("trade_through_the_plain_door_claiming_the_vault_signed",7302,probe_transact(3,None,relayer,vec![v.solana],None,vec![],&d140)),
    ]{refusals.add(name,code,"active",140,refuse(&m,&ix,&l.a,code));}
    l.transact(&m,&ix140,&d140,Expect{name:"trade_shape",slot:140,rail:"anonymous",payer:("relayer",relayer),signers:vec![relayer,operator],inputs:&in140,opened:&o140,withdrawn:None});
    let (v3,v4,a5,a6)=(o140[0].clone(),o140[1].clone(),o140[2].clone(),o140[3].clone());
    assert!(reads(alice,&d140,2,&a5)&&reads(alice,&d140,3,&a6));

    // ---------- 150: an owner who signs the transaction himself: public, on a ring as on the default ring ----------
    at(&mut m,150);
    let tags150=vec![bob.keys.get_send_shared_view_tag(&alice.keys.viewing_pubkey(),0).unwrap(),bob.keys.get_sender_view_tag(0).unwrap()];
    let (d150,o150)=prove_op("owner_signs",&prover,&l,&nf,&[b1.clone()],&bob.solana,bob,&[Out{to:&alice.address,key:akey,asset:Mint::SOL,amount:200_000_000},Out{to:&bob.address,key:bkey,asset:Mint::SOL,amount:300_000_000}],None,Some(tags150),Shape::new(1,2),prf("seed",150),false,&Keys(vec![bkey]));
    let ix150=probe_transact(3,None,bob.solana,vec![bob.solana],None,vec![],&d150);
    for (name,code,ix) in [
        ("owner_signed_transfer_without_the_owner_signature",7009,{let mut ix=probe_transact(3,None,relayer,vec![bob.solana],None,vec![],&d150);ix.accounts[7].is_signer=false;ix}),
        ("owner_signed_transfer_signed_by_somebody_else",7008,probe_transact(3,None,stranger,vec![stranger],None,vec![],&d150)),
    ]{refusals.add(name,code,"active",150,refuse(&m,&ix,&l.a,code));}
    l.transact(&m,&ix150,&d150,Expect{name:"owner_signs",slot:150,rail:"owner_signed",payer:("bob",bob.solana),signers:vec![bob.solana],inputs:&[b1.clone()],opened:&o150,withdrawn:None});
    let (a7,b3)=(o150[0].clone(),o150[1].clone());
    assert!(reads(alice,&d150,0,&a7)&&reads(bob,&d150,1,&b3));

    // ---------- 160: a hidden owner withdraws to a public address ----------
    at(&mut m,160);const WITHDRAWN:u64=1_000_000_000;
    let settle=|to:Pubkey|vec![TransactInterfaceTransferAccounts::Sol(TransactSolTransferAccounts{recipient:to})];
    let (d160,o160)=prove_op("withdrawal",&prover,&l,&nf,&[a4.clone()],&relayer,alice,&[Out{to:&alice.address,key:akey,asset:Mint::SOL,amount:a4.utxo.amount-WITHDRAWN}],Some((WITHDRAWN,payee)),Some(vec![alice.keys.get_sender_view_tag(5).unwrap()]),Shape::new(1,2),prf("seed",160),true,&Keys(vec![akey]));
    let ix160=probe_transact(3,None,relayer,vec![],None,settle(payee),&d160);
    refusals.add("withdrawal_to_another_address",7008,"active",160,refuse(&m,&probe_transact(3,None,relayer,vec![],None,settle(stranger),&d160),&l.a,7008));
    l.transact(&m,&ix160,&d160,Expect{name:"withdrawal",slot:160,rail:"anonymous",payer:("relayer",relayer),signers:vec![relayer],inputs:&[a4.clone()],opened:&o160,withdrawn:Some((WITHDRAWN,payee))});
    let a8=o160[0].clone();assert!(reads(alice,&d160,0,&a8));

    // ---------- 168 to 180: governance switches the ring off, and on again ----------
    at(&mut m,168);
    let tags180=vec![alice.keys.get_send_shared_view_tag(&bob.keys.viewing_pubkey(),1).unwrap(),alice.keys.get_sender_view_tag(6).unwrap()];
    let (d180,o180)=prove_op("token_payment",&prover,&l,&nf,&[a5.clone()],&relayer,alice,&[Out{to:&bob.address,key:bkey,asset:base,amount:40_000_000_000},Out{to:&alice.address,key:akey,asset:base,amount:60_000_000_000}],None,Some(tags180),Shape::new(1,2),prf("seed",180),true,&Keys(vec![akey]));
    let ix180=probe_transact(3,None,relayer,vec![],None,vec![],&d180);
    at(&mut m,170);
    refusals.add("deactivation_by_a_stranger",7003,"active",170,refuse(&m,&activation(stranger,false,false),&l.a,7003));
    refusals.add("deactivation_by_the_one_who_registered",7003,"active",170,refuse(&m,&activation(operator,false,false),&l.a,7003));
    let cu=l.plain(&m,&activation(governance,false,false),"deactivation",170,&[ring_auth]);
    assert_eq!(get(&l.a,&ring_auth).data,ring_image(false,false),"the ring's account once deactivated");
    fs::write(snap.join("170-deactivation.ring.bin"),&get(&l.a,&ring_auth).data).unwrap();
    println!("GHOST V48A RING DEACTIVATED by=governance activated=false compute_units={cu}");
    // Switched off, the ring's notes cannot move: no deposit, no transfer, and a withdrawal is the same instruction as
    // a transfer. The notes themselves are untouched: the tree did not change.
    refusals.add("deposit_while_deactivated",7059,"deactivated",170,refuse(&m,&fund_alice,&l.a,7059));
    refusals.add("transfer_while_deactivated",7059,"deactivated",170,refuse(&m,&ix180,&l.a,7059));
    refusals.add("reactivation_by_the_one_who_registered",7003,"deactivated",170,refuse(&m,&activation(operator,true,false),&l.a,7003));
    at(&mut m,172);
    let cu=l.plain(&m,&activation(governance,true,false),"reactivation",172,&[ring_auth]);
    assert_eq!(get(&l.a,&ring_auth).data,ring_image(true,false),"the ring's account once reactivated");
    fs::write(snap.join("172-reactivation.ring.bin"),&get(&l.a,&ring_auth).data).unwrap();
    println!("GHOST V48A RING REACTIVATED by=governance activated=true compute_units={cu}");
    // The transfer proven before the ring was switched off settles afterwards, unchanged.
    at(&mut m,180);
    l.transact(&m,&ix180,&d180,Expect{name:"token_payment",slot:180,rail:"anonymous",payer:("relayer",relayer),signers:vec![relayer],inputs:&[a5.clone()],opened:&o180,withdrawn:None});
    let (b4,a9)=(o180[0].clone(),o180[1].clone());
    assert!(reads(bob,&d180,0,&b4)&&reads(alice,&d180,1,&a9));

    // ---------- the end ----------
    assert_eq!((l.leaves,l.history,l.queue.len(),l.ops,l.deposits),(17,8,8,6,2));assert_eq!(l.queue,(1..=8).collect::<Vec<u64>>(),"nullifier records numbered in spend order");
    // Every note of the run with its opening; which operation made it and which spent it.
    let notes:[(&str,&str,&WalletUtxo,&str,&str);17]=[("a1","alice",&a1,"deposit_for_alice","trade_shape"),("a2","alice",&a2,"deposit_for_alice","payment_stock_tags"),("v1","vault",&v1,"deposit_for_the_vault","trade_shape"),("v2","vault",&v2,"deposit_for_the_vault","trade_shape"),
        ("b1","bob",&b1,"payment_stock_tags","owner_signs"),("a3","alice",&a3,"payment_stock_tags","payment_view_tags"),("b2","bob",&b2,"payment_view_tags","-"),("a4","alice",&a4,"payment_view_tags","withdrawal"),
        ("v3","vault",&v3,"trade_shape","-"),("v4","vault",&v4,"trade_shape","-"),("a5","alice",&a5,"trade_shape","token_payment"),("a6","alice",&a6,"trade_shape","-"),("a7","alice",&a7,"owner_signs","-"),("b3","bob",&b3,"owner_signs","-"),
        ("a8","alice",&a8,"withdrawal","-"),("b4","bob",&b4,"token_payment","-"),("a9","alice",&a9,"token_payment","-")];
    let mut note_rows=String::new();
    for (i,(name,owner,n,made,spent)) in notes.iter().enumerate(){assert_eq!(n.leaf_index,i as u64);
        writeln!(note_rows,"{name}\t{owner}\t{}\t{}\t{}\t{i}\t{}\t{}\t{made}\t{spent}",if n.utxo.asset==Mint::SOL{"sol"}else{"token"},n.utxo.amount,hex(&n.utxo.blinding),hex(&n.utxo_hash),hex(&n.nullifier)).unwrap();}
    // Custody: what the unspent notes say is what the pool holds, in lamports and in tokens.
    let unspent=|sol_asset:bool|notes.iter().filter(|x|x.4=="-"&&(x.2.utxo.asset==Mint::SOL)==sol_asset).map(|x|x.2.utxo.amount).sum::<u64>();
    assert_eq!((get(&l.a,&sol).lamports-rent0,unspent(true)),(9_000_000_000,9_000_000_000));assert_eq!((token(get(&l.a,&token_vault)),unspent(false),token(get(&l.a,&operator_tokens))),(SUPPLY,SUPPLY,0));
    // What the run cost each wallet in public. The two ring users: alice's wallet never moved, bob paid one tree fee.
    let spent:Vec<i128>=w.iter().map(|x|get(&start,&x.solana).lamports as i128-get(&l.a,&x.solana).lamports as i128).collect();
    assert_eq!(spent,vec![5*fee as i128,7_000_000_000,0,fee as i128,ring_rent as i128+3_000_000_000,0,0,-(WITHDRAWN as i128)],"what the run cost each wallet");
    assert_eq!(get(&l.a,&alice.solana),get(&start,&alice.solana),"alice's public wallet was never touched");assert_eq!(get(&l.a,&config).data,protocol,"the protocol config is as the test placed it");
    // What the ledger saw of the two ring users: every instruction's data and account list, searched for each value
    // that names a wallet to somebody who knows its address.
    let marks=|x:&Wallet|vec![("signing_key",x.solana.to_bytes().to_vec()),("viewing_key",x.keys.viewing_pubkey().u().to_vec()),("nullifier_key",x.address.nullifier_pubkey.to_vec()),("owner_hash",x.address.owner_hash().unwrap().to_vec()),
        ("owner_identity",x.keys.signing_pubkey().owner_proof_input_hash().unwrap().to_vec())];
    let mut seen=String::new();let mut found:Vec<(String,&str,&str,&str)>=Vec::new();
    for (name,data,accounts) in &l.published{for (part,bytes) in [("data",data),("accounts",accounts)]{for (who,x) in [("alice",alice),("bob",bob)]{for (kind,mark) in marks(x){
        let at:Vec<usize>=(0..bytes.len().saturating_sub(31)).filter(|i|bytes[*i..*i+32]==mark[..]).collect();
        if !at.is_empty(){writeln!(seen,"{name}\t{part}\t{who}\t{kind}\t{}",at.iter().map(|i|i.to_string()).collect::<Vec<_>>().join(",")).unwrap();found.push((name.clone(),part,who,kind));}
    }}}}
    let expected=[("payment_stock_tags","data","alice","signing_key"),("payment_stock_tags","data","alice","viewing_key"),("payment_stock_tags","data","bob","signing_key"),("payment_stock_tags","data","bob","viewing_key"),("owner_signs","accounts","bob","signing_key")];
    assert_eq!(found.iter().map(|(n,p,who,k)|(n.as_str(),*p,*who,*k)).collect::<Vec<_>>(),expected,"where the ledger names a ring user");
    let mut out=String::new();
    for (k,x) in [("probe",ring),("ring_account",ring_auth),("vault_address",v.solana),("pool",spp),("tree",tree),("custody",sol),("protocol_config",config),("token_program",token_pid),("token_mint",mint),("token_vault",token_vault),("operator_tokens",operator_tokens)]{writeln!(out,"{k}\t{}",hex(x.as_ref())).unwrap();}
    for (k,x) in [("rent_nullifier_record",nf_rent),("rent_ring_account",ring_rent),("tree_fee",fee),("wallet_start",WALLET),("token_supply",SUPPLY),("custody_lamports",unspent(true)),("expiry",EXPIRY),("ring_bump",bump as u64)]{writeln!(out,"{k}\t{x}").unwrap();}
    let mut wallet_rows=String::new();
    for (r,x) in ROLES.iter().zip(&w){writeln!(wallet_rows,"{}\t{}\t{}\t{}\t{}\t{}\t{}\t{}",r.0,r.1,hex(x.solana.as_ref()),hex(x.keys.viewing_pubkey().as_bytes()),hex(&x.address.nullifier_pubkey),hex(&x.address.owner_hash().unwrap()),hex(&x.keys.nullifier_key.secret()[..]),hex(&x.keys.viewing_key.secret_bytes()[..])).unwrap();}
    writeln!(wallet_rows,"vault\t-\t{}\t{}\t{}\t{}\t{}\t-",hex(v.solana.as_ref()),hex(v.address.viewing_pubkey.as_bytes()),hex(&v.address.nullifier_pubkey),hex(&v.address.owner_hash().unwrap()),hex(&v.key.secret()[..])).unwrap();
    fs::write(snap.join("addresses.tsv"),out).unwrap();fs::write(snap.join("wallets.tsv"),wallet_rows).unwrap();fs::write(snap.join("notes.tsv"),note_rows).unwrap();fs::write(snap.join("operations.tsv"),&l.op_rows).unwrap();fs::write(snap.join("deposits.tsv"),&l.deposit_rows).unwrap();
    fs::write(snap.join("records.tsv"),&l.record_rows).unwrap();fs::write(snap.join("lamports.tsv"),&l.lamport_rows).unwrap();fs::write(snap.join("tokens.tsv"),&l.token_rows).unwrap();fs::write(snap.join("accounts.tsv"),&l.account_rows).unwrap();
    fs::write(snap.join("leaves.tsv"),&l.leaf_rows).unwrap();fs::write(snap.join("refusals.tsv"),&refusals.rows).unwrap();fs::write(snap.join("seen.tsv"),seen).unwrap();
    println!("GHOST V48A RING RAIL MEASURED deposits={} operations={} refused={} leaves={} history={} nullifier_records={} instructions={} ring_users_named_by={}",l.deposits,l.ops,refusals.count,l.leaves,l.history,l.queue.len(),l.steps,expected.len());
}
V48A_HOST_RUST
cat > "$C/check.py" <<'V48A_CHECK_PY'
"""V48A separate check of what the ring rail run left. Shares no code with the probe or with the Rust test.

It states the run itself: twelve instructions, seventeen notes, who pays what. It derives every program address;
recomputes with its own Poseidon every note as a note of the ring, every nullifier and every owner hash; rebuilds
the Merkle root after each of the eight writes of the tree; reads every instruction byte by byte (the pool's wire
format, written out here) and holds each field against the notes; opens every output slot with the recipient's
viewing key, through its own X25519, HKDF and AES, and accepts it only if it opens the note; derives every
nullifier record; follows every lamport and every token; holds the 46 refusals against its own table; and searches
everything the run published for each value that names one of the two ring users.
It verifies no proof: the shielded pool program did, and its verdicts are read from the evidence.
"""
import hashlib, hmac, json, re, sys
from pathlib import Path

c = Path(sys.argv[1]); e = c / 'evidence'; sn = c / 'snapshots'
sha = lambda b: hashlib.sha256(b).digest()

# ----- the run, as this checker states it -----
RING = bytes([83]) * 32; MINT = bytes([70]) * 32; SYSTEM = bytes(32); SOL = bytes(32); VAULT_SEED = b'ghost-v48-probe-vault'
EXPIRY = 1_900_000_000; SUPPLY = 1_000_000_000_000; WALLET = 200 * 10**9; FEE = 5000; ASSET_ID = {'sol': 1, 'token': 6}
rent = lambda size: (128 + size) * 6960
RECORD_RENT = rent(11); RING_RENT = rent(69)
ROLES = ['relayer', 'funder', 'alice', 'bob', 'operator', 'governance', 'stranger', 'payee']
# name, slot, kind
STEPS = [('registration', 100, 'plain'), ('activation', 102, 'plain'), ('deposit_for_alice', 110, 'deposit'), ('deposit_for_the_vault', 112, 'deposit'),
         ('payment_stock_tags', 120, 'transact'), ('payment_view_tags', 130, 'transact'), ('trade_shape', 140, 'transact'), ('owner_signs', 150, 'transact'),
         ('withdrawal', 160, 'transact'), ('deactivation', 170, 'plain'), ('reactivation', 172, 'plain'), ('token_payment', 180, 'transact')]
# name, owner, asset, amount: in the order of their leaves
NOTES = [('a1', 'alice', 'sol', 5_000_000_000), ('a2', 'alice', 'sol', 2_000_000_000), ('v1', 'vault', 'token', SUPPLY), ('v2', 'vault', 'sol', 3_000_000_000),
         ('b1', 'bob', 'sol', 500_000_000), ('a3', 'alice', 'sol', 1_500_000_000), ('b2', 'bob', 'sol', 250_000_000), ('a4', 'alice', 'sol', 1_250_000_000),
         ('v3', 'vault', 'token', SUPPLY - 100_000_000_000), ('v4', 'vault', 'sol', 4_000_000_000), ('a5', 'alice', 'token', 100_000_000_000), ('a6', 'alice', 'sol', 4_000_000_000),
         ('a7', 'alice', 'sol', 200_000_000), ('b3', 'bob', 'sol', 300_000_000), ('a8', 'alice', 'sol', 250_000_000), ('b4', 'bob', 'token', 40_000_000_000), ('a9', 'alice', 'token', 60_000_000_000)]
DEPOSITS = {'deposit_for_alice': ('funder', ['a1', 'a2']), 'deposit_for_the_vault': ('operator', ['v1', 'v2'])}
# rail, payer, who signs the transaction, the hidden owner, notes spent, notes made, lamports withdrawn, how the slots are tagged
OPS = {'payment_stock_tags': ('anonymous', 'relayer', ['relayer'], 'alice', ['a2'], ['b1', 'a3'], 0, 'stock'),
       'payment_view_tags': ('anonymous', 'relayer', ['relayer'], 'alice', ['a3'], ['b2', 'a4'], 0, 'view'),
       'trade_shape': ('anonymous', 'relayer', ['relayer', 'operator'], 'alice', ['a1', 'v1', 'v2'], ['v3', 'v4', 'a5', 'a6'], 0, 'view'),
       'owner_signs': ('owner_signed', 'bob', ['bob'], None, ['b1'], ['a7', 'b3'], 0, 'view'),
       'withdrawal': ('anonymous', 'relayer', ['relayer'], 'alice', ['a4'], ['a8'], 1_000_000_000, 'view'),
       'token_payment': ('anonymous', 'relayer', ['relayer'], 'alice', ['a5'], ['b4', 'a9'], 0, 'view')}
# Every operation balances, asset by asset; a withdrawal is the only way lamports leave.
amount_of = {n[0]: (n[2], n[3]) for n in NOTES}
for name, op in OPS.items():
    for asset in ('sol', 'token'):
        spent = sum(amount_of[n][1] for n in op[4] if amount_of[n][0] == asset); made = sum(amount_of[n][1] for n in op[5] if amount_of[n][0] == asset)
        assert spent == made + (op[6] if asset == 'sol' else 0), f'{name}: {asset} does not balance'
made_by = {n: s for s, (_, ns) in DEPOSITS.items() for n in ns}; made_by.update({n: s for s, op in OPS.items() for n in op[5]}); spent_by = {n: s for s, op in OPS.items() for n in op[4]}
assert sorted(made_by) == sorted(n[0] for n in NOTES) and all(len([1 for op in OPS.values() if n in op[4]]) <= 1 for n in made_by), 'every note is made once and spent at most once'
order = [s[0] for s in STEPS]; assert all(order.index(made_by[n]) < order.index(spent_by[n]) for n in spent_by), 'a note is spent after it is made'
UNSPENT = [n[0] for n in NOTES if n[0] not in spent_by]; assert UNSPENT == ['b2', 'v3', 'v4', 'a6', 'a7', 'b3', 'a8', 'b4', 'a9']
CUSTODY = sum(amount_of[n][1] for n in UNSPENT if amount_of[n][0] == 'sol'); assert CUSTODY == 9_000_000_000 and sum(amount_of[n][1] for n in UNSPENT if amount_of[n][0] == 'token') == SUPPLY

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
def ring_commitment(owner_hash, asset, amount, blinding, ring=RING):
    """A note of tree 0 without data. `ring` None gives the default-ring note with the same opening."""
    ring_hash = poseidon(0, 0) if ring is None else poseidon(0, hash_bytes(ring))
    return poseidon(3, 0, hash_bytes(asset), amount, 0, ring_hash, poseidon(owner_hash, blinding))
identity = lambda key: hash_bytes(b'\x53' + key)        # how the pool commits to a Solana address that owns notes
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
f32 = lambda x: x.to_bytes(32, 'big')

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
SPP = b58('ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW'); TOKEN = b58('TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA'); ATA = b58('ATokenGPvbdGVxr1b2hvZbsiqW5xWH25efTNsLJA8knL')
ring_account = pda([b'ring_auth'], RING); vault_address = pda([VAULT_SEED], RING); tree = pda([b'tree', (0).to_bytes(2, 'little')], SPP); custody = pda([b'sol_interface', b'\x00'], SPP)
protocol_config = pda([b'protocol_config'], SPP); token_vault = pda([b'spl_asset_vault', MINT], SPP)
def bump_of(seeds, program):
    for bump in range(255, -1, -1):
        if not on_curve(sha(b''.join(seeds) + bytes([bump]) + program + b'ProgramDerivedAddress')): return bump

def table(name, width):
    rows = [line.split('\t') for line in (sn / name).read_text().splitlines()]
    assert rows and all(len(r) == width for r in rows), f'{name}: rows of {width} fields'
    return rows
info = {r[0]: r[1] for r in table('addresses.tsv', 2)}
wallets = {r[0]: r for r in table('wallets.tsv', 8)}; assert list(wallets) == ROLES + ['vault'], 'wallets.tsv: the eight roles and the vault'
key = {r: bytes.fromhex(wallets[r][2]) for r in wallets}; assert len(set(key.values())) == 9 and key['vault'] == vault_address, 'the wallets are distinct and the vault is the probe\'s program address'
operator_tokens = pda([key['operator'], TOKEN, MINT], ATA)
want = {'probe': RING, 'ring_account': ring_account, 'vault_address': vault_address, 'pool': SPP, 'tree': tree, 'custody': custody, 'protocol_config': protocol_config, 'token_program': TOKEN, 'token_mint': MINT,
        'token_vault': token_vault, 'operator_tokens': operator_tokens}
for k, v in want.items(): assert info[k] == v.hex(), f'addresses.tsv: {k}'
assert len(set(want.values()) | set(key.values())) == len(want) + 9 - 1, 'the addresses of the run are distinct'
RING_BUMP = bump_of([b'ring_auth'], RING)
assert [int(info[k]) for k in ('rent_nullifier_record', 'rent_ring_account', 'tree_fee', 'wallet_start', 'token_supply', 'custody_lamports', 'expiry', 'ring_bump')] == [RECORD_RENT, RING_RENT, FEE, WALLET, SUPPLY, CUSTODY, EXPIRY, RING_BUMP], 'rents, fee, supply and custody'
# The probe as built: its id, its vault seed, its operator, and the three pool instructions it passes on.
probe_source = (c / 'program/src/lib.rs').read_text()
for text in ('const ID:Pubkey=Pubkey::new_from_array([83;32]);', 'const VAULT_SEED:&[u8]=b"ghost-v48-probe-vault";', 'compile_error!("TEST ONLY: a probe with a synthetic operator key; never deploy");'):
    assert probe_source.count(text) == 1, f'the probe source does not state {text}'
m = re.search(r'^const OPERATOR:Pubkey=Pubkey::new_from_array\(\[([0-9,]+)\]\);$', probe_source, re.M); assert m and bytes(int(v) for v in m.group(1).split(',')) == key['operator'], 'the operator in the probe source'
assert sorted(set(re.findall(r'tag::([A-Z_]+)', probe_source))) == ['CREATE_RING_CONFIG', 'RING_DEPOSIT', 'RING_TRANSACT'], 'the pool instructions the probe names'

# ----- the wallets: what each address commits to -----
for r, w in wallets.items():
    secret = bytes.fromhex(w[6]); assert len(secret) == 31 and (secret == bytes(31)) == (r == 'vault'), f'{r}: nullifier secret'
    assert bytes.fromhex(w[4]) == f32(poseidon(be(secret))), f'{r}: nullifier public key'
    assert bytes.fromhex(w[5]) == f32(poseidon(identity(key[r]), poseidon(be(secret)))), f'{r}: owner hash'
    assert len(bytes.fromhex(w[3])) == 33, f'{r}: viewing key'
assert be(bytes.fromhex(wallets['vault'][4])) == ZERO_NULLIFIER_PUBKEY, 'the vault spends with the public zero secret: only its address can authorize'
owner_hash = {r: be(bytes.fromhex(w[5])) for r, w in wallets.items()}; nullifier_secret = {r: be(bytes.fromhex(w[6])) for r, w in wallets.items()}

# ----- the notes: each a note of the ring -----
rows = table('notes.tsv', 10); assert len(rows) == 17
note = {}
for i, (r, (name, owner, asset, amount)) in enumerate(zip(rows, NOTES)):
    assert r[:4] == [name, owner, asset, str(amount)] and r[5] == str(i) and r[8] == made_by[name] and r[9] == spent_by.get(name, '-'), f'notes.tsv: {name}'
    blinding = be(bytes.fromhex(r[4])); assert 0 < blinding < R, f'{name}: blinding'
    h = ring_commitment(owner_hash[owner], MINT if asset == 'token' else SOL, amount, blinding)
    assert bytes.fromhex(r[6]) == f32(h), f'{name}: not the ring note of this opening'
    assert h != ring_commitment(owner_hash[owner], MINT if asset == 'token' else SOL, amount, blinding, None), f'{name}: the default-ring note with the same opening is another note'
    n = poseidon(h, blinding, nullifier_secret[owner]); assert bytes.fromhex(r[7]) == f32(n), f'{name}: nullifier'
    note[name] = {'owner': owner, 'asset': asset, 'amount': amount, 'blinding': blinding, 'hash': f32(h), 'nullifier': f32(n), 'leaf': i}
assert len({n['hash'] for n in note.values()}) == 17 and len({n['nullifier'] for n in note.values()}) == 17 and len({n['blinding'] for n in note.values()}) == 17, 'notes, nullifiers and blindings are distinct'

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
    r = Reader(data, what); t = {'expiry': r.u(8), 'viewing_key': r.take(33), 'salt': r.take(16), 'transfers': []}
    for _ in range(r.u(1)):
        kind = r.u(1); assert kind == 1, f'{what}: the only public transfer of this run is a withdrawal of lamports'
        t['transfers'].append(r.u(8))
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

# ----- the recipient's side of an output slot: X25519, HKDF-SHA256 and AES-256-CTR, written here -----
P25519 = 2**255 - 19
def x25519(scalar, u):
    k = bytearray(scalar); k[0] &= 248; k[31] &= 127; k[31] |= 64; k = int.from_bytes(k, 'little'); x1 = int.from_bytes(u, 'little') & ((1 << 255) - 1)
    x2, z2, x3, z3, swap = 1, 0, x1, 1, 0
    for t in reversed(range(255)):
        bit = (k >> t) & 1; swap ^= bit
        if swap: x2, x3, z2, z3 = x3, x2, z3, z2
        swap = bit
        a, b = (x2 + z2) % P25519, (x2 - z2) % P25519; aa, bb = a * a % P25519, b * b % P25519; e_ = (aa - bb) % P25519
        c_, d_ = (x3 + z3) % P25519, (x3 - z3) % P25519; da, cb = d_ * a % P25519, c_ * b % P25519
        x3 = (da + cb) ** 2 % P25519; z3 = x1 * (da - cb) ** 2 % P25519; x2 = aa * bb % P25519; z2 = e_ * (aa + 121665 * e_) % P25519
    if swap: x2, x3, z2, z3 = x3, x2, z3, z2
    return (x2 * pow(z2, P25519 - 2, P25519) % P25519).to_bytes(32, 'little')
assert x25519(bytes.fromhex('a546e36bf0527c9d3b16154b82465edd62144c0ac1fc5a18506a2244ba449ac4'), bytes.fromhex('e6db6867583030db3594c1a424b15f7c726624ec26b3353b10a903a6d0ab1c4c')).hex() == 'c3da55379de9c6908e94ea4df28d084f32eccf03491c71f754b4075577a28552', 'X25519 self-test (RFC 7748)'
def hkdf(ikm, info, n):
    prk = hmac.new(bytes(32), ikm, hashlib.sha256).digest(); out = b''; block = b''; i = 1
    while len(out) < n: block = hmac.new(prk, block + info + bytes([i]), hashlib.sha256).digest(); out += block; i += 1
    return out[:n]
SBOX = [0] * 256
def _sbox():
    p = q = 1
    while True:
        p = p ^ ((p << 1) & 0xff) ^ (0x1b if p & 0x80 else 0)
        q ^= q << 1; q ^= q << 2; q ^= q << 4; q &= 0xff
        if q & 0x80: q ^= 0x09
        x = q ^ ((q << 1) | (q >> 7)) & 0xff ^ ((q << 2) | (q >> 6)) & 0xff ^ ((q << 3) | (q >> 5)) & 0xff ^ ((q << 4) | (q >> 4)) & 0xff
        SBOX[p] = (x ^ 0x63) & 0xff
        if p == 1: break
    SBOX[0] = 0x63
_sbox()
xt = lambda a: ((a << 1) ^ 0x1b) & 0xff if a & 0x80 else a << 1
def aes256_block(key, block):
    w = [list(key[i:i + 4]) for i in range(0, 32, 4)]; rc = 1
    for i in range(8, 60):
        t = list(w[i - 1])
        if i % 8 == 0: t = [SBOX[t[1]] ^ rc, SBOX[t[2]], SBOX[t[3]], SBOX[t[0]]]; rc = xt(rc)
        elif i % 8 == 4: t = [SBOX[b] for b in t]
        w.append([a ^ b for a, b in zip(w[i - 8], t)])
    s = [b ^ k for b, k in zip(block, sum(w[:4], []))]
    for rnd in range(1, 15):
        s = [SBOX[b] for b in s]; s = [s[(i + 4 * (i % 4)) % 16] for i in range(16)]
        if rnd < 14:
            for col in range(0, 16, 4):
                a = s[col:col + 4]; x = a[0] ^ a[1] ^ a[2] ^ a[3]
                s[col:col + 4] = [a[j] ^ x ^ xt(a[j] ^ a[(j + 1) % 4]) for j in range(4)]
        s = [b ^ k for b, k in zip(s, sum(w[4 * rnd:4 * rnd + 4], []))]
    return bytes(s)
assert aes256_block(bytes(range(32)), bytes.fromhex('00112233445566778899aabbccddeeff')).hex() == '8ea2b7ca516745bfeafc49904b496089', 'AES-256 self-test (FIPS 197)'
def open_slot(viewing_secret, own_key, tx_key, salt, slot, ciphertext):
    """What a wallet does with a slot: its own viewing secret and the key the transaction publishes give the stream."""
    shared = x25519(viewing_secret, tx_key[1:]); okm = hkdf(shared + tx_key + own_key, b'TSPP/hpke/' + b'TSPP/tx' + salt + slot.to_bytes(4, 'big'), 44); k, nonce = okm[:32], okm[32:]
    stream = b''.join(aes256_block(k, nonce + (2 + i).to_bytes(4, 'big')) for i in range(-(-len(ciphertext) // 16)))
    return bytes(a ^ b for a, b in zip(ciphertext, stream))
def plaintext_of(n): return ASSET_ID[n['asset']].to_bytes(8, 'little') + n['amount'].to_bytes(8, 'little') + f32(n['blinding']) + b'\x01' + RING + b'\x00'

# ----- the run on the simulated ledger -----
expected = {'addresses.tsv', 'wallets.tsv', 'notes.tsv', 'operations.tsv', 'deposits.tsv', 'records.tsv', 'lamports.tsv', 'tokens.tsv', 'accounts.tsv', 'leaves.tsv', 'refusals.tsv', 'seen.tsv'}
for name, slot, kind in STEPS:
    expected.add(f'{slot}-{name}.ix.bin')
    if kind == 'plain': expected.add(f'{slot}-{name}.ring.bin')
    else: expected.add(f'{slot}-{name}.tree.bin')
assert {p.name for p in sn.iterdir()} == expected and all(p.is_file() for p in sn.iterdir()), 'snapshots: exactly the files of this run'
ops_t = {r[0]: r for r in table('operations.tsv', 15)}; dep_t = {r[0]: r for r in table('deposits.tsv', 12)}; rec = table('records.tsv', 6); lam = table('lamports.tsv', 4); tok = table('tokens.tsv', 4); acc = table('accounts.tsv', 5)
assert list(ops_t) == [s[0] for s in STEPS if s[2] == 'transact'] and list(dep_t) == [s[0] for s in STEPS if s[2] == 'deposit'], 'operations.tsv and deposits.tsv: the steps of the run, in order'
leaf_rows = table('leaves.tsv', 4); assert [(int(r[0]), r[2], r[3]) for r in leaf_rows] == [(n['leaf'], made_by[name], n['hash'].hex()) for name, n in note.items()], 'leaves.tsv: the 17 notes of the run, in order'
WATCHED = ROLES + ['tree', 'custody', 'ring_account', 'vault_address']; watched_key = {**key, 'tree': tree, 'custody': custody, 'ring_account': ring_account, 'vault_address': vault_address}
assert [(r[0], r[1]) for r in lam] == [(s[0], w) for s in STEPS for w in WATCHED] and [(r[0], r[1]) for r in tok] == [(s[0], w) for s in STEPS for w in ('operator_tokens', 'token_vault')], 'lamports.tsv and tokens.tsv: every step, every balance'
def ring_image(active): return b'\x04' + bytes(32) + RING + b'\x00\x00' + bytes([active, RING_BUMP])
def meta(k, signer, writable): return [k.hex(), str(int(signer)), str(int(writable))]
def legacy_bytes(metas, data):
    """The size of a transaction of the common format that carries this one instruction and nothing else."""
    keys = {m[0] for m in metas} | {RING.hex()}; signers = {m[0] for m in metas if m[1] == '1'}
    return 1 + 64 * len(signers) + 3 + 1 + 32 * len(keys) + 32 + 1 + 1 + 1 + len(metas) + (2 if len(data) >= 128 else 1) + len(data)
log = (e / 'ring-rail.txt').read_text().splitlines()
balance = {w: (0 if w in ('ring_account', 'vault_address') else None) for w in WATCHED}; tokens = {'operator_tokens': SUPPLY, 'token_vault': 0}
t = Tree(); history = 0; queue = 0; active = None; roots = []; published = []; summary = []; opened = 0; cost = {r: 0 for r in ROLES}
for name, slot, kind in STEPS:
    data = (sn / f'{slot}-{name}.ix.bin').read_bytes(); metas = [r[2:] for r in acc if r[0] == name]; assert [int(r[1]) for r in acc if r[0] == name] == list(range(len(metas))), f'{name}: accounts.tsv'
    published.append((name, data, b''.join(bytes.fromhex(m[0]) for m in metas)))
    before = {r[1]: int(r[2]) for r in lam if r[0] == name}; after = {r[1]: int(r[3]) for r in lam if r[0] == name}; delta = {w: after[w] - before[w] for w in WATCHED}
    for w in WATCHED:
        assert balance[w] is None or before[w] == balance[w], f'{name}: {w} did not start where the step before left it'
        balance[w] = after[w]
    tb = {r[1]: int(r[2]) for r in tok if r[0] == name}; ta = {r[1]: int(r[3]) for r in tok if r[0] == name}; assert tb == tokens, f'{name}: token balances before'
    want_delta = {w: 0 for w in WATCHED}; want_tokens = dict(tokens)
    if kind == 'plain':
        if name == 'registration':
            assert data == b'\x01' and metas == [meta(key['operator'], 1, 1), meta(protocol_config, 0, 0), meta(ring_account, 0, 1), meta(SYSTEM, 0, 0), meta(SPP, 0, 0)], 'registration: the probe\'s first instruction and its five accounts'
            want_delta.update({'operator': -RING_RENT, 'ring_account': RING_RENT}); active = 0
        else:
            active = 0 if name == 'deactivation' else 1
            assert data == bytes([11, active, 0]) and metas == [meta(key['governance'], 1, 0), meta(protocol_config, 0, 0), meta(ring_account, 0, 1)], f'{name}: the pool\'s own instruction, signed by governance, the authority rail left off'
        assert (sn / f'{slot}-{name}.ring.bin').read_bytes() == ring_image(active), f'{name}: the ring\'s account'
        summary.append({'name': name, 'slot': slot, 'kind': 'registration' if name == 'registration' else 'governance', 'instruction_bytes': len(data), 'accounts': len(metas), 'legacy_transaction_bytes': legacy_bytes(metas, data)})
    elif kind == 'deposit':
        by, made = DEPOSITS[name]; assert data[:2] == bytes([2, 18]), f'{name}: the probe\'s deposit door and the pool\'s ring_deposit'
        kinds, entries = read_deposit(data[2:], name); assert len(entries) == len(made), f'{name}: one entry per note'
        for x, n in zip(entries, (note[m] for m in made)):
            # The entry names an asset, an amount and a hash of the owner. Those and the ring are the leaf.
            assert (x['asset'], x['amount'], x['ring_data_hash'], x['ciphertext'], x['salt']) == (n['asset'], n['amount'], bytes(32), b'', bytes(16)), f'{name}: entry'
            assert be(x['owner_utxo_hash']) == poseidon(owner_hash[n['owner']], n['blinding']), f'{name}: the hidden owner of an entry'
            leaf = poseidon(3, 0, hash_bytes(MINT if n['asset'] == 'token' else SOL), n['amount'], 0, poseidon(0, hash_bytes(RING)), be(x['owner_utxo_hash'])); assert f32(leaf) == n['hash'], f'{name}: the leaf an entry makes'
            t.append(be(n['hash']))
        lamports = sum(n['amount'] for n in (note[m] for m in made) if n['asset'] == 'sol'); units = sum(n['amount'] for n in (note[m] for m in made) if n['asset'] == 'token')
        head = [meta(tree, 0, 1), meta(key[by], 1, 1), meta(ring_account, 0, 0), meta(SPP, 0, 0)]; assert metas[:4] == head and sum(int(m[1]) for m in metas) == 1, f'{name}: the tree, the depositor as only signer, the ring\'s address unsigned, the pool'
        assert {custody.hex()} <= {m[0] for m in metas[4:]} and (units == 0 or {MINT.hex(), operator_tokens.hex(), token_vault.hex(), TOKEN.hex()} <= {m[0] for m in metas[4:]}), f'{name}: the settlement accounts'
        assert kinds == ([('sol', None), ('token', bump_of([b'spl_asset_vault', MINT], SPP))] if units else [('sol', None)]), f'{name}: the asset kinds, lamports first'
        want_delta.update({by: -lamports, 'custody': lamports}); want_tokens = {'operator_tokens': tokens['operator_tokens'] - units, 'token_vault': tokens['token_vault'] + units}
        history += 1; roots.append(f32(t.root)); d = dep_t[name]
        assert d[1:10] == [str(slot), by, str(lamports), str(units), str(len(made)), str(len(t.leaves)), str(history), f32(t.root).hex(), str(len(data))] and d[10] == str(len(metas)), f'{name}: deposits.tsv'
        summary.append({'name': name, 'slot': slot, 'kind': 'deposit', 'payer': by, 'signers': 1, 'instruction_bytes': len(data), 'accounts': len(metas), 'legacy_transaction_bytes': legacy_bytes(metas, data), 'compute_units': int(d[11])})
    else:
        rail, payer, signers, hidden, spent, made, withdrawn, tags = OPS[name]; door = 4 if 'operator' in signers else 3
        assert data[:2] == bytes([door, 19]), f'{name}: the probe\'s door and the pool\'s ring_transact'
        x = read_transact(data[2:], name)
        assert (x['expiry'], x['rail'], x['data_hash'], x['ring_data_hash'], x['transfers']) == (EXPIRY, rail, None, None, [withdrawn] if withdrawn else []), f'{name}: expiry, rail and public transfers'
        # The shape is the circuit's: outputs it does not publish are padding, which the proof holds to zero.
        assert x['shape'][0] == len(spent) and x['shape'][1] >= len(made) and x['shape'] in ((1, 2, 3), (3, 4, 3)), f'{name}: the shape of the proof'
        assert rail != 'anonymous' or x['default_owner'] == (0, bytes(32)), f'{name}: an anonymous spend of ring notes publishes no owner'
        assert [i for i, _ in x['inputs']] == [note[n]['nullifier'] for n in spent] and all(j == 0 for _, j in x['inputs']) and x['roots'] == [(history, 0)], f'{name}: the nullifiers of the notes it spends, against the newest root'
        assert [o['hash'] for o in x['outputs']] == [note[n]['hash'] for n in made], f'{name}: the notes it makes'
        assert x['viewing_key'][0] == 4 and len({x['viewing_key'], *(bytes.fromhex(w[3]) for w in wallets.values())}) == 10, f'{name}: a viewing key of the transaction alone'
        for j, (o, n) in enumerate(zip(x['outputs'], (note[m] for m in made))):
            who = wallets[n['owner']]; own_key = bytes.fromhex(who[3]); assert o['scheme'] == 4 and len(o['ciphertext']) == 82, f'{name}: a body of the ring scheme'
            if tags == 'stock': assert o['tag'] == key[n['owner']] and o['key'] == own_key, f'{name}: the stock builder names the owner in the tag and in the body'
            else: assert o['key'] == x['viewing_key'] and o['tag'] != key[n['owner']] and be(o['tag']) < R, f'{name}: a tag and a body that do not name the owner'
            if n['owner'] != 'vault':
                assert open_slot(bytes.fromhex(who[7]), own_key, x['viewing_key'], x['salt'], j, o['ciphertext']) == plaintext_of(n), f'{name}: the owner opens slot {j} to the note'; opened += 1
                other = wallets['stranger']; assert open_slot(bytes.fromhex(other[7]), bytes.fromhex(other[3]), x['viewing_key'], x['salt'], j, o['ciphertext']) != plaintext_of(n), f'{name}: another wallet does not'
        assert ops_t[name][14].split(',') == [o['tag'].hex() for o in x['outputs']], f'{name}: the tags in operations.tsv'
        assert sum(1 for l in log if l.startswith(f"GHOST V48A PROVED {name} rail={rail} shape={x['shape'][0]}x{x['shape'][1]} seconds=")) == 1, f'{name}: its proof in the log'
        records = [pda([b'nullifier', tree, note[n]['nullifier']], SPP) for n in spent]
        head = [meta(key[payer], 1, 1), meta(tree, 0, 1), meta(SPP, 0, 0), meta(SYSTEM, 0, 0), meta(ring_account, 0, 0), meta(tree, 0, 1)] + [meta(k, 0, 1) for k in records]
        owners = {'trade_shape': [meta(vault_address, 0, 0)], 'owner_signs': [meta(key['bob'], 1, 0)]}.get(name, []); settle = [meta(custody, 0, 1), meta(key['payee'], 0, 1)] if withdrawn else []
        assert metas == ([meta(key['operator'], 1, 0)] if door == 4 else []) + head + owners + settle, f'{name}: the account list'
        assert {m[0] for m in metas if m[1] == '1'} == {key[s].hex() for s in signers}, f'{name}: who signs the transaction'
        mine = [r for r in rec if r[0] == name]; assert len(mine) == len(spent), f'{name}: one nullifier record per input'
        for j, r in enumerate(mine):
            queue += 1
            assert r[1:5] == [str(j), records[j].hex(), note[spent[j]]['nullifier'].hex(), str(RECORD_RENT)] and bytes.fromhex(r[5]) == b'\x08' + queue.to_bytes(8, 'little') + bytes(2), f'{name}: nullifier record {j}'
        for n in made: t.append(be(note[n]['hash']))
        history += 1; roots.append(f32(t.root)); o = ops_t[name]
        assert o[1:13] == [str(slot), rail, payer, str(len(signers)), str(len(spent)), str(len(made)), str(len(t.leaves)), str(history), f32(t.root).hex(), str(len(data)), str(len(metas)), str(withdrawn)], f'{name}: operations.tsv'
        want_delta.update({payer: -FEE, 'tree': FEE - len(spent) * RECORD_RENT}); cost[payer] += FEE
        if withdrawn: want_delta['custody'] = -withdrawn; want_delta['payee'] = withdrawn
        summary.append({'name': name, 'slot': slot, 'kind': 'ring transaction', 'rail': rail, 'payer': payer, 'signers': len(signers), 'inputs': len(spent), 'outputs': len(made), 'withdrawn': withdrawn, 'instruction_bytes': len(data),
                        'accounts': len(metas), 'legacy_transaction_bytes': legacy_bytes(metas, data), 'fits_a_legacy_transaction': legacy_bytes(metas, data) <= 1232, 'compute_units': int(o[13])})
    if kind != 'plain':
        snapshot = (sn / f'{slot}-{name}.tree.bin').read_bytes(); assert len(snapshot) == 40080 and all(snapshot.count(x) >= 1 for x in roots), f'{name}: the tree account does not hold the roots computed here'
    assert delta == want_delta, f'{name}: lamports: {({w: (delta[w], want_delta[w]) for w in WATCHED if delta[w] != want_delta[w]})}'
    assert ta == want_tokens, f'{name}: tokens'; tokens = want_tokens
assert (len(t.leaves), history, queue, len(rec), len(set(roots))) == (17, 8, 8, 8, 8), 'leaves, roots and nullifier records of the run'
assert balance['custody'] - rent(0) == CUSTODY and tokens == {'operator_tokens': 0, 'token_vault': SUPPLY}, 'custody is what the unspent notes say, in lamports and in tokens'
# What the run cost each wallet in public: alice's wallet never moved.
start = {r[1]: int(r[2]) for r in lam if r[0] == 'registration'}; assert all(start[r] == WALLET for r in ROLES), 'every wallet starts with the same lamports'
spent_public = {r: WALLET - balance[r] for r in ROLES}
assert spent_public == {'relayer': 5 * FEE, 'funder': 7_000_000_000, 'alice': 0, 'bob': FEE, 'operator': RING_RENT + 3_000_000_000, 'governance': 0, 'stranger': 0, 'payee': -1_000_000_000}, 'what the run cost each wallet'

# ----- the refusals -----
# name, the error code, what the instruction met, the slot, and what the refusal shows
REFUSED = [
    ('deposit_before_the_ring_is_registered', 7014, 'unregistered', 100, 'the pool knows no ring at the probe\'s address'),
    ('probe_without_data', 7300, 'unregistered', 100, 'the probe takes no empty instruction'),
    ('probe_unknown_instruction', 7300, 'unregistered', 100, 'the probe has four instructions'),
    ('registration_with_more_data', 7301, 'unregistered', 100, 'registration carries nothing: the ring authority is fixed at zero'),
    ('registration_without_the_payer_signature', 7301, 'unregistered', 100, 'the payer of the ring\'s account signs'),
    ('registration_without_the_pool_program', 7302, 'unregistered', 100, 'the probe calls the pinned pool and nothing else'),
    ('registration_twice', 0, 'registered', 100, 'the ring\'s account exists once'),
    ('deposit_before_activation', 7059, 'registered', 100, 'a registered ring moves nothing until governance activates it'),
    ('activation_by_a_stranger', 7003, 'registered', 102, 'only the pool\'s ring-activation authority activates'),
    ('activation_by_the_one_who_registered', 7003, 'registered', 102, 'registering a ring gives no right to activate it'),
    ('activation_without_the_governance_signature', 20009, 'registered', 102, 'naming the authority is not its signature'),
    ('pause_by_the_one_who_registered', 7003, 'active', 102, 'the ring authority is zero: nobody holds it'),
    ('pause_by_governance', 7003, 'active', 102, 'governance activates and deactivates; the pause is the ring authority\'s'),
    ('pause_by_a_stranger', 7003, 'active', 102, 'nobody can pause this ring'),
    ('deposit_without_the_depositor_signature', 20009, 'active', 110, 'a deposit spends the depositor\'s public funds'),
    ('deposit_sent_to_the_pool_without_the_ring', 20009, 'active', 110, 'a ring deposit needs the ring\'s signature: only the ring program gives it'),
    ('deposit_through_the_transfer_door', 7301, 'active', 110, 'each door of the probe passes one pool instruction'),
    ('transfer_with_another_output', 7008, 'active', 130, 'the proof holds the outputs'),
    ('transfer_with_another_tag', 7008, 'active', 130, 'the proof holds the bytes of every tag, whatever they mean'),
    ('transfer_with_another_ciphertext', 7008, 'active', 130, 'the proof holds the bytes of every body'),
    ('transfer_with_another_expiry', 7008, 'active', 130, 'the proof holds its expiry'),
    ('transfer_with_another_nullifier', 7008, 'active', 130, 'the proof holds the notes it spends'),
    ('transfer_claiming_the_owner_signed_rail', 7008, 'active', 130, 'a proof of one rail is not a proof of the other'),
    ('transfer_with_a_wrong_nullifier_record', 7046, 'active', 130, 'the record of a spent note is at the one address its nullifier gives'),
    ('transfer_through_the_deposit_door', 7301, 'active', 130, 'each door of the probe passes one pool instruction'),
    ('transfer_through_the_vault_door_without_the_operator', 7303, 'active', 130, 'the vault door opens for the operator only'),
    ('authority_rail_through_the_probe', 7301, 'active', 130, 'the probe does not expose the rail that moves notes without their owner'),
    ('merge_through_the_probe', 7301, 'active', 130, 'the probe does not expose the ring merge'),
    ('transfer_naming_the_ring_address_twice', 7302, 'active', 130, 'the ring\'s address is named once'),
    ('transfer_naming_the_probe_itself', 7302, 'active', 130, 'the probe is not among its own accounts'),
    ('transfer_without_the_pool_program', 7302, 'active', 130, 'the probe calls the pinned pool and nothing else'),
    ('transfer_sent_to_the_pool_without_the_ring', 20009, 'active', 130, 'a ring note moves only with the ring\'s signature'),
    ('transfer_after_its_expiry', 7005, 'active', 130, 'a proven transfer cannot be held back and settled later than it says'),
    ('transfer_replayed', 7043, 'active', 130, 'a note is spent once'),
    ('trade_without_the_operator_signature', 7303, 'active', 140, 'the vault\'s notes move only with the operator, who stands in for an application proof'),
    ('trade_with_a_stranger_as_operator', 7303, 'active', 140, 'the operator is one key'),
    ('trade_through_the_plain_door', 7009, 'active', 140, 'without the vault\'s signature the pool does not take the vault for an owner'),
    ('trade_through_the_plain_door_claiming_the_vault_signed', 7302, 'active', 140, 'outside the vault door the vault address never signs'),
    ('owner_signed_transfer_without_the_owner_signature', 7009, 'active', 150, 'on the owner-signed rail the owner signs the transaction'),
    ('owner_signed_transfer_signed_by_somebody_else', 7008, 'active', 150, 'the proof holds who must sign'),
    ('withdrawal_to_another_address', 7008, 'active', 160, 'the proof holds where a withdrawal is paid: no relayer can redirect it'),
    ('deactivation_by_a_stranger', 7003, 'active', 170, 'only the pool\'s ring-activation authority deactivates'),
    ('deactivation_by_the_one_who_registered', 7003, 'active', 170, 'the ring cannot refuse its own deactivation, nor cause it'),
    ('deposit_while_deactivated', 7059, 'deactivated', 170, 'a deactivated ring takes no deposit'),
    ('transfer_while_deactivated', 7059, 'deactivated', 170, 'a deactivated ring moves no note: its users are frozen, withdrawals included'),
    ('reactivation_by_the_one_who_registered', 7003, 'deactivated', 170, 'only governance brings the ring back'),
]
ref = table('refusals.tsv', 5); assert [r[:4] for r in ref] == [[n, str(code), state, str(slot)] for n, code, state, slot, _ in REFUSED], 'refusals.tsv: the refusals of this run, each with its code'
assert [l for l in log if l.startswith('GHOST V48A REFUSED ')] == [f'GHOST V48A REFUSED {n} code={code} at={state} slot={slot}' for n, code, state, slot, _ in REFUSED], 'the log names every refusal'
assert log.count('GHOST V48A ANY PAYER payment_view_tags accepted_from=stranger fee_paid_by=stranger') == 1, 'the log on the payer'
for s in summary:
    if s['kind'] == 'ring transaction':
        line = f"GHOST V48A RING TRANSACT {s['name']} rail={s['rail']} payer={s['payer']} signers={s['signers']} inputs={s['inputs']} outputs={s['outputs']} leaves="
        assert sum(1 for l in log if l.startswith(line) and l.endswith(f" withdrawn={s['withdrawn']} instruction_bytes={s['instruction_bytes']} accounts={s['accounts']} compute_units={s['compute_units']}")) == 1, f"{s['name']}: its line in the log"
assert log.count(f'GHOST V48A RING RAIL MEASURED deposits=2 operations=6 refused={len(REFUSED)} leaves=17 history=8 nullifier_records=8 instructions=12 ring_users_named_by=5') == 1, 'the last line of the run'

# ----- what the ledger saw of the two ring users -----
# Every instruction's data and account list, searched for each value that names a wallet to somebody who knows its
# address: its key, its viewing key, its nullifier public key, its owner hash, and the pool's hash of its key.
def marks(r): w = wallets[r]; return [('signing_key', key[r]), ('viewing_key', bytes.fromhex(w[3])[1:]), ('nullifier_key', bytes.fromhex(w[4])), ('owner_hash', bytes.fromhex(w[5])), ('owner_identity', f32(identity(key[r])))]
found = []
for name, data, accounts in published:
    for part, blob in (('data', data), ('accounts', accounts)):
        for who in ('alice', 'bob'):
            for kind, mark in marks(who):
                at = [i for i in range(len(blob) - 31) if blob[i:i + 32] == mark]
                if at: found.append([name, part, who, kind, ','.join(map(str, at))])
assert found == table('seen.tsv', 5), 'seen.tsv is not what this search finds'
NAMED = [['payment_stock_tags', 'data', 'alice', 'signing_key'], ['payment_stock_tags', 'data', 'alice', 'viewing_key'], ['payment_stock_tags', 'data', 'bob', 'signing_key'], ['payment_stock_tags', 'data', 'bob', 'viewing_key'],
         ['owner_signs', 'accounts', 'bob', 'signing_key']]
assert [f[:4] for f in found] == NAMED, 'where the ledger names a ring user: the stock tags and bodies, and the owner who signs'
# The tree account and the nullifier records hold hashes and counters: neither user is in them.
final_tree = (sn / '180-token_payment.tree.bin').read_bytes()
assert not any(mark in final_tree or any(mark in bytes.fromhex(r[5]) + bytes.fromhex(r[2]) for r in rec) for who in ('alice', 'bob') for _, mark in marks(who)), 'a ring user in the tree account or in a nullifier record'

status = {'suite_revision': 'V48A', 'release': 'BLOCKED', 'ring_rail_on_the_pinned_pool': 'MEASURED_LOCAL_MOLLUSK', 'ghost_as_a_ring': 'NOT_IMPLEMENTED', 'ring_activation_on_a_live_cluster': 'NOT_OBTAINED', 'independent_audit': 'NOT_PERFORMED',
          'instructions': len(STEPS), 'deposits': 2, 'ring_transactions': 6, 'refusals': len(REFUSED), 'notes': 17, 'roots': 8, 'nullifier_records': 8, 'output_slots_opened_by_their_owner': opened,
          'the_proof_names_the_payer': False, 'ring_users_named_by_the_stock_builder': 4, 'ring_users_named_when_tags_and_bodies_are_chosen': 0, 'an_owner_who_signs_is_named': True,
          'alice_public_wallet_lamports_moved': spent_public['alice'], 'custody_lamports': CUSTODY, 'steps': summary}
(e / 'gate-status.json').write_text(json.dumps(status, indent=1) + '\n')
for s in summary:
    if s['kind'] == 'ring transaction': print(f"GHOST V48A {s['name']}: {s['instruction_bytes']} instruction bytes, {s['accounts']} accounts, {s['compute_units']} compute units; alone in a legacy transaction {s['legacy_transaction_bytes']} bytes of 1232 ({'fits' if s['fits_a_legacy_transaction'] else 'does NOT fit'})")
print(f'GHOST V48A the checker recomputed 17 ring notes, rebuilt 8 roots, read 12 instructions byte by byte, opened {opened} output slots with their owners\' keys, matched {len(REFUSED)} refusals')
print('GHOST V48A the ledger names a ring user in 5 places: 4 written by the stock builder (tags and bodies of one payment), 1 because that owner signed. With chosen tags and bodies: 0')
print('GHOST V48A RING RAIL RECONCILIATION MATCHED -- LOCAL CHECKER ONLY')
V48A_CHECK_PY
(cd "$C" && sha256sum RING-RAIL.md spp.so token.so check.py program/{Cargo.toml,Cargo.lock,src/lib.rs} verifier/{Cargo.toml,src/lib.rs,verifying_key.solana.bin} host/{Cargo.toml,Cargo.lock,tests/ring_rail.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} > evidence/sources.sha256)
for pin in '28868f9cf316e9b0ca3042ff7babd23171791129bd343ec79c8e59be2992070b  program/src/lib.rs' '9285833bc618e4b7c88887fa9fa487ac83d42147067c8fec5b2041cfec8d6bfd  host/tests/ring_rail.rs' '8087fc7db6fb2eb21ab740b9b177879316e120c0df57c2d6188cdcf3b0484d09  check.py' '6db6ac2390703d31b34b4001a148c6d860d74a7cb98f4d25eb768ea59c0a6e42  RING-RAIL.md' '9114d1fca1c58e5f4cd1a9972595fb51eedab73f284abb2182061cf824a49194  circuit/src/lib.rs' '98f60a3d5ca83f4863f1d71cc379a24d084fd72f80539c1dcb357398d1419ffc  verifier/src/lib.rs' '4e12c40fc1e6bffe79c06c971cdfab5817042ebf3c1d41d13b1a6d8fdf4fdbf2  verifier/Cargo.toml' '93ec78f001ea741de2d11153e7af10d7407653cafdf9532bb1b8ee35cc7648d4  program/Cargo.toml' '2a00ed52408ded7428fd99de8aafe10ca03cdbd8cb8418ec8c4120cd2679ab3c  program/Cargo.lock'; do
  grep -Fxq "$pin" "$C/evidence/sources.sha256" || { echo "A source in the candidate is not the one this script pins (${pin##* }); the script file is damaged, or the V47A FIX1 relation crate, the exported verifier crate or the V46C2 program manifests differ." >&2; exit 1; }
done
RUSTUP_DIR=$(realpath "${RUSTUP_HOME:-$HOME/.rustup}")
# Same build environment as the earlier gates, so their release build cache is reused. Everything is offline.
local_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb CARGO_NET_OFFLINE=true ZOLANA_PROVER_URL=http://127.0.0.1:3001 NO_PROXY=127.0.0.1,localhost "$@"; }
local_run rustc --version | grep -E '^rustc 1\.98\.1([[:space:]]|$)'
# Phase 1: build the probe for SBF, exactly as every revision of the GHOST program was built. The build tool exits 0
# on a stack frame overflow, so its log is checked for one.
(cd "$C/program" && local_run env CARGO_TARGET_DIR="$W/program/target" cargo build-sbf --tools-version v1.54 --sbf-out-dir "$C/sbf" -- --locked --offline --features local-insecure-test-only </dev/null) 2>&1 | tee "$C/evidence/build-sbf.txt"
[[ -s "$C/sbf/ghost_atomic_cpi_gate.so" ]] || { echo 'The SBF build produced no program; see evidence/build-sbf.txt.' >&2; exit 1; }
if grep -Eq 'overflows the maximum allowed frame space|overwrites values in the frame' "$C/evidence/build-sbf.txt"; then echo 'The SBF build reports a stack frame overflow; see evidence/build-sbf.txt.' >&2; exit 1; fi
# The build tool also writes a random keypair file. The program id is a fixed byte pattern, never that key.
rm -f "$C/sbf/"*-keypair.json
for old in "$S/sbf/ghost_atomic_cpi_gate.so" "$R/sbf/ghost_atomic_cpi_gate.so" "$D/sbf/ghost_atomic_cpi_gate.so" "$F/sbf/ghost_atomic_cpi_gate.so"; do
  if cmp -s "$C/sbf/ghost_atomic_cpi_gate.so" "$old"; then echo 'The build produced an earlier ELF, not the ring probe.' >&2; exit 1; fi
done
if grep -aEq 'GHOST_V4[67]_' "$C/sbf/ghost_atomic_cpi_gate.so"; then echo 'The ELF contains a log line of a GHOST program revision: it is not the ring probe.' >&2; exit 1; fi
grep -aFq 'GHOST_V48_RING_REGISTERED' "$C/sbf/ghost_atomic_cpi_gate.so" || { echo 'The ELF does not contain the log line of the ring probe.' >&2; exit 1; }
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null && sha256sum sbf/ghost_atomic_cpi_gate.so > evidence/program.sha256)
# Phase 2: the run under Mollusk, with the released shielded pool program: registration, activation, two deposits,
# six ring transactions each with a proof the local prover makes now, deactivation and reactivation, and every
# refusal. The complete log, with the programs' own log lines, goes to evidence/ring-rail.txt; the terminal shows
# it without the per-instruction lines and without the 46 refusal lines.
tests(){ (cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" GHOST_V48A_OUT="$C" cargo test --release --locked --offline --test ring_rail "$@" --nocapture --test-threads=1 </dev/null) 2>&1; }
if ! tests ring_rail -- --exact | tee "$C/evidence/ring-rail.txt" | grep --line-buffered -Ev '^\[[^]]*(DEBUG|TRACE) |^GHOST V48A REFUSED '; then
  if grep -q 'the local prover returned no ring proof' "$C/evidence/ring-rail.txt"; then
    echo 'The local prover returned no ring proof: the line that says so names the proof and gives the prover'"'"'s answer. If the answer is about a missing key file, the prover needs transfer_eddsa_ring_1_2.key, transfer_eddsa_ring_3_4.key and transfer_ring_1_2.key in its key folder, or to be started with --auto-download=true. Any other answer is a finding: keep the candidate and report the lines.' >&2
  fi
  echo "V48A stopped: the run under Mollusk failed (evidence/ring-rail.txt); candidate preserved: $C" >&2; exit 1
fi
grep -Fxq 'GHOST V48A RING RAIL MEASURED deposits=2 operations=6 refused=46 leaves=17 history=8 nullifier_records=8 instructions=12 ring_users_named_by=5' "$C/evidence/ring-rail.txt" || { echo 'The run did not end with the line expected of it: two deposits, six ring transactions, 46 refusals, 17 notes.' >&2; exit 1; }
[[ $(grep -c '^GHOST V48A REFUSED ' "$C/evidence/ring-rail.txt") == 46 ]] || { echo 'The run did not log 46 refusals.' >&2; exit 1; }
[[ $(grep -c '^GHOST V48A PROVED ' "$C/evidence/ring-rail.txt") == 6 ]] || { echo 'The run did not log six proofs.' >&2; exit 1; }
printf 'GHOST V48A the pool and the probe refused 46 instructions, each with the error code expected of it (evidence/ring-rail.txt and snapshots/refusals.tsv name each)\n'
# Phase 3: separate check with its own Poseidon, its own tree, its own reading of every instruction and its own
# decryption; then reseal the baselines.
py -u "$C/check.py" "$C" | tee "$C/evidence/postcheck.txt"
grep -Fxq 'GHOST V48A RING RAIL RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' "$C/evidence/postcheck.txt"
verify
cmp -s "$C/spp.so" "$P/spp.so" && cmp -s "$C/token.so" "$P/token.so" || { echo 'The shielded pool program or the token program in the candidate changed during the run.' >&2; exit 1; }
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null 2>&1 && sha256sum -c evidence/program.sha256 >/dev/null 2>&1) || { echo 'A source or the built probe in the candidate changed during the run.' >&2; exit 1; }
(cd "$C" && { sha256sum DO_NOT_DEPLOY.txt RING-RAIL.md spp.so token.so check.py sbf/ghost_atomic_cpi_gate.so program/{Cargo.toml,Cargo.lock,src/lib.rs} verifier/{Cargo.toml,src/lib.rs,verifying_key.solana.bin} host/{Cargo.toml,Cargo.lock,tests/ring_rail.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs}; find snapshots evidence -type f ! -name v48a-results.sha256 -print0 | sort -z | xargs -0 sha256sum; } > evidence/v48a-results.sha256 && sha256sum -c evidence/v48a-results.sha256 >/dev/null)
printf '\nGHOST V48A RING RAIL MEASURED -- MOLLUSK ONLY, SYNTHETIC KEYS, A PROBE AND NOT GHOST.\nA hidden owner paid, traded with a program address and withdrew, with proofs from your prover accepted by the released pool program. 46 refusals.\nCandidate: %s\nEvidence: %s/evidence/v48a-results.sha256\nRead %s/RING-RAIL.md: section 1 is the answer in short, section 4 what the ledger learns, section 6 what it costs, section 7 what this run does not show, section 9 what is yours to decide and to ask Helius.\nGHOST as a ring, its relation, activation on a live cluster, the independent audit and the ceremony remain OPEN. Never deploy.\n' "$C" "$C" "$C"
