#!/usr/bin/env bash
# V46D4: program revision 3 (the private checkpoint) as signed transactions on a fresh local ledger of the pinned
# Agave 4.3.2 validator, and the recovery of the pool from that ledger. The program is the ELF V46D3 built and
# sealed; the seven operations are the proofs V46D2 sealed. After every operation a separate tool, holding one pool
# key and no file of the previous actor, rebuilds the pool state from finalized ledger data: the reserves, the salt,
# both reserve notes, their positions in the tree and their Merkle paths. The next operation is not executed before
# that. The tool acts for several holders, each with a directory of its own; between two recoveries the gate deletes
# one holder, damages another holder's journal and hands the key to a newcomer. The tool also repeats each recovery
# under 62 faults. Its output is checked with the SDK and by the checker.
# No prover is needed and no proof is made. Nothing is built for SBF and nothing is downloaded.
# Synthetic keys and a seeded verifying key. No real keys/funds, public RPC or deployment.
set -euo pipefail
umask 077
unset PYTHONOPTIMIZE PYTHONPATH PYTHONHOME
export LC_ALL=C
[[ $# == 2 ]] || { echo 'Usage: script <workspace> <passed V46D3>' >&2; exit 2; }
# Slot length of the local ledger: 160 ticks take one second. 256 ticks (1.6 s slots) by default; a slower machine can ask for longer slots.
TICKS=${GHOST_V46D4_TICKS_PER_SLOT:-256}
[[ "$TICKS" =~ ^(128|256|512|1024)$ ]] || { echo 'GHOST_V46D4_TICKS_PER_SLOT must be 128, 256, 512 or 1024. No candidate created.' >&2; exit 2; }
W=$(realpath -e "$1"); F=$(realpath -e "$2")
[[ "$W" == "$(realpath "$HOME")"/ghost-amm-atomic-cpi.* && "$(dirname "$F")" == "$W" && "$(basename "$F")" == private-checkpoint-program-v46d3.* ]] || { echo 'Arguments must be the atomic-CPI workspace and the passed V46D3 candidate inside it.' >&2; exit 2; }
for t in python3 cargo rustup sha256sum realpath diff cmp; do command -v "$t" >/dev/null || { echo "Missing required tool: $t" >&2; exit 1; }; done
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]]
[[ -s "$F/evidence/prior-paths.txt" ]] || { echo 'The V46D3 candidate has no evidence/prior-paths.txt.' >&2; exit 1; }
{ read -r P; read -r B; read -r S; read -r T; read -r U; read -r R; read -r G; read -r D; read -r E; } < "$F/evidence/prior-paths.txt"
P=$(realpath -e "$P"); B=$(realpath -e "$B"); S=$(realpath -e "$S"); T=$(realpath -e "$T"); U=$(realpath -e "$U"); R=$(realpath -e "$R"); G=$(realpath -e "$G"); D=$(realpath -e "$D"); E=$(realpath -e "$E")
[[ "$(dirname "$P")" == "$W" && "$(basename "$P")" == master-regression-v45-fix1.* && "$(dirname "$B")" == "$W" && "$(basename "$B")" == native-reserve-v46b1.* && "$(dirname "$S")" == "$W" && "$(basename "$S")" == native-reserve-v46b2.* && "$(dirname "$T")" == "$W" && "$(basename "$T")" == signed-settlement-v46b3-fix1.* && "$(dirname "$U")" == "$W" && "$(basename "$U")" == default-ring-proofs-v46c1.* && "$(dirname "$R")" == "$W" && "$(basename "$R")" == default-ring-program-v46c2.* && "$(dirname "$G")" == "$W" && "$(basename "$G")" == signed-lifecycle-v46c3.* && "$(dirname "$D")" == "$W" && "$(basename "$D")" == reserve-checkpoint-v46d1.* && "$(dirname "$E")" == "$W" && "$(basename "$E")" == private-checkpoint-v46d2.* ]]
py(){ python3 -I -B "$@"; }
verify(){
  py - "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" <<'V46D4_BASELINE'
import hashlib,json,re,sys
from pathlib import Path
p,b,s,t,u,r,g,v46d1,v46d2,v46d3=map(Path,sys.argv[1:]); sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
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
print('GHOST V46D4 SEALED V46D3, V46D2, V46D1, V46C3, V46C2, V46C1, V46B3 FIX1, B2, B1 AND V45 BASELINE MATCHED')
V46D4_BASELINE
}
verify
for old in "$S/sbf/ghost_atomic_cpi_gate.so" "$R/sbf/ghost_atomic_cpi_gate.so" "$D/sbf/ghost_atomic_cpi_gate.so"; do
  if cmp -s "$F/sbf/ghost_atomic_cpi_gate.so" "$old"; then echo 'The V46D3 candidate holds an earlier ELF, not revision 3.' >&2; exit 1; fi
done
# The local validator is the project's pinned Agave 4.3.2 binary: the one the V45 FIX1 signed run recorded in its
# evidence, else the same relative location in another candidate of this workspace. A solana-test-validator on PATH
# is never used. Nothing is downloaded or installed. GHOST_TEST_VALIDATOR may name the binary; it must still be 4.3.2.
mapfile -t VINFO < <(py - "$P" "$W" "${GHOST_TEST_VALIDATOR:-}" <<'V46D4_VALIDATOR'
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
V46D4_VALIDATOR
)
if [[ ${#VINFO[@]} != 4 ]]; then
  cat >&2 <<'V46D4_NO_VALIDATOR'
The pinned Agave 4.3.2 solana-test-validator was not found. No candidate created.
V46D4 runs only on the validator the V45 FIX1 signed run used. It lives inside one of the workspace candidates as
  <candidate>/agave/solana-release/bin/solana-test-validator
A solana-test-validator on PATH is deliberately not used. To locate the pinned binary:
  find "$HOME" -maxdepth 6 -path '*/agave/solana-release/bin/solana-test-validator' 2>/dev/null
then put GHOST_TEST_VALIDATOR=<that path> in front of the same bash command and run it again.
V46D4_NO_VALIDATOR
  exit 1
fi
VALIDATOR=$(realpath -e "${VINFO[0]}"); VALIDATOR_SOURCE=${VINFO[1]}; VERSION_LINE=${VINFO[2]}; V45_VERSION_LINE=${VINFO[3]}
if [[ "$V45_VERSION_LINE" != - && "$V45_VERSION_LINE" != "$VERSION_LINE" ]]; then
  printf 'This validator reports:\n  %s\nThe V45 FIX1 signed run recorded:\n  %s\nThey must be the same build. No candidate created.\n' "$VERSION_LINE" "$V45_VERSION_LINE" >&2; exit 1
fi
printf 'GHOST V46D4 validator: %s\n  %s (%s)\n' "$VERSION_LINE" "$VALIDATOR" "$VALIDATOR_SOURCE"
C=$(mktemp -d "$W/signed-recovery-v46d4.XXXXXX")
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
trap 'rc=$?; echo "V46D4 stopped at line $LINENO (exit $rc); candidate preserved: $C" >&2; if [[ -s "$C/evidence/validator.stdout.txt" ]]; then echo "--- last validator output ---" >&2; tail -n 25 "$C/evidence/validator.stdout.txt" >&2; fi; if [[ -n "$VPID" && -e "$C/ledger/validator.log" ]] && ! kill -0 "$VPID" 2>/dev/null; then echo "--- validator exited; last lines of its log ---" >&2; tail -n 40 "$C/ledger/validator.log" | cut -c1-400 >&2; fi' ERR
printf '\nGHOST V46D4 candidate: %s\n' "$C"
mkdir -p "$C"/{host/tests,circuit/src,fixtures,mollusk-v46d3,sbf,evidence,ledger-state}
cp "$F/host/"{Cargo.toml,Cargo.lock} "$C/host/"
cp "$F/circuit/"{Cargo.toml,Cargo.lock,rust-toolchain.toml} "$C/circuit/"; cp "$F/circuit/src/lib.rs" "$C/circuit/src/"
cp "$F/fixtures/"* "$C/fixtures/"; cp "$F/snapshots/"* "$C/mollusk-v46d3/"
cp "$F/sbf/ghost_atomic_cpi_gate.so" "$C/sbf/"
cp "$F/"{spp.so,token.so,AUTHORIZATION.md,CHECKPOINT.md,REVISION-3.md} "$C/"
cp "$F/evidence/program.sha256" "$C/evidence/prior-program.sha256"
printf '%s\n' "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" > "$C/evidence/prior-paths.txt"
"$VALIDATOR" --version > "$C/evidence/validator-version.txt"
py - "$VALIDATOR" "${VINFO[0]}" "$VALIDATOR_SOURCE" "$VERSION_LINE" "$V45_VERSION_LINE" "$C/evidence/validator.json" <<'V46D4_VALIDATOR_RECORD'
import hashlib,json,sys
real,found,source,line,v45,out=sys.argv[1:]
h=hashlib.sha256();size=0
with open(real,'rb') as f:
    for block in iter(lambda:f.read(1<<20),b''): h.update(block);size+=len(block)
with open(out,'w') as f:
    json.dump({'path':found,'realpath':real,'located':source,'version_line':line,'v45_fix1_version_line':None if v45=='-' else v45,'sha256':h.hexdigest(),'bytes':size},f,indent=1,sort_keys=True);f.write('\n')
V46D4_VALIDATOR_RECORD
cat > "$C/DO_NOT_DEPLOY.txt" <<'NOTICE'
TEST ONLY. Revision 3 of the GHOST AMM program (the ELF V46D3 built and sealed) and the seven operations V46D2 sealed, sent as signed legacy transactions to a fresh local ledger of the pinned Agave 4.3.2 solana-test-validator after ten signed deposits; and a rehearsal in which a separate tool, given one pool key, rebuilds the pool state from finalized ledger data after every operation. The program verifies application proofs with a seeded Groth16 key that anyone can forge; its id is a fixed byte pattern nobody holds a key for; the mint is synthetic; every transaction is signed by one of two publicly known test keys. The pool keys are in fixtures/pool-keys.txt and recovery/keys and are derived from fixed labels: they hide nothing. Every proof was made before the ledger existed, against roots known in advance: this run shows that the recovered data is what those proofs were made from, not that a proof can be made from it while other users write to the tree. One validator, one ledger source, one machine and one disk; no fork, no forester, no other users; every holder's directory is in this candidate, and one program acts for each holder in turn. Every request this gate and the recovery tool make goes to 127.0.0.1, but that validator version listens for RPC and faucet connections on all interfaces while it runs (ten minutes or more), so run it only on a trusted machine and network; its faucet is capped at zero. No real funds, public RPC, deployment or migration. Never deploy this ELF and never reuse these keys. Do not upload the ledger directory, snapshots, recovery output, proofs, fixtures, key files or ELF files.
NOTICE
cat > "$C/RECOVERY.md" <<'V46D4_NOTES'
# V46D4: revision 3 on a local ledger, and recovering the pool from it

TEST ONLY. Synthetic keys, a seeded verifying key, one local validator. Read sections 5 and 6 before quoting this.

This file describes a run that ended with the PASSED line and `evidence/v46d4-results.sha256`. The gate writes it
before the ledger starts: in a candidate of a stopped run it describes what was intended, not what happened.
The rule is CHECKPOINT.md (V46D2), the program is revision 3 (V46D3, REVISION-3.md); neither changes here.

## 1. What ran

- **Ledger.** A fresh local ledger of the pinned Agave 4.3.2 `solana-test-validator`, started at slot 64 with slots
  of 256 ticks (1.6 s) unless `GHOST_V46D4_TICKS_PER_SLOT` asked for 128, 512 or 1024.
- **Programs.** Loaded at genesis from ELF files, with no usable upgrade authority: the shielded pool (the pinned
  release ELF), the SPL token program, and the revision 3 ELF that V46D3 built and sealed. Nothing was rebuilt.
- **Proofs.** The seven operations are the application proofs and shielded pool proofs V46D2 sealed, byte for
  byte. No proof is made in this gate and no prover runs.
- **Transactions.** 117 signed legacy transactions, each signed with Ed25519 by one of the two test wallets:
  ten deposits; for every operation its staging, one attempt before its slot window (refused, 7106), one
  transaction that executes it completely and then fails in a second instruction (rolled back), and the operation
  itself; further refusals. 90 are accepted, 27 are refused and change nothing but the fee payer's lamports.
- **Recovery.** After every operation the driver started a second process, the recovery tool. The next operation
  was not executed before the tool had reported, from finalized ledger data and one pool key, the two reserve
  notes that operation spends. The driver asked the ledger itself how far it was finalized when the tool
  returned; the tool's read was never ahead of that.
- **No withdrawals.** At the end the pool is closed and every deposited unit is still in the shielded pool's
  custody, as notes of the two wallets. V46C3 showed the withdrawal of such notes for revision 1.

The 27 refusals are those of V46C3 without its withdrawal replay: seven before their window (7106), seven rolled
back (7100 in instruction 2), `unknown_instruction_11` (7100), `bootstrap_by_wrong_actor` (7103),
`add_without_actor_signature` (7121), `add_extra_account` (7112), `add_foreign_nullifier_record` (shielded pool,
7046), `remove_tampered_proof` (7108), `buy_expiry_changed` (shielded pool, 7008), `replay_buy` (7105),
`founder_exit_stage_expired` (7124), `direct_spend_pool_unsigned` and `direct_spend_actor_as_owner` (shielded
pool, 7009 and 7008), `add_on_closed_pool` (7104), `close_position0_by_other_actor` (7127).

## 2. The recovery tool and the holders

`recover.py` is a separate program. It shares no code with the driver, reads none of the sealed fixtures, and is
never given anything by the actor of the previous operation. It is given the address of the ledger's RPC, a slot
to wait for, and the holders' directories. It acts for each holder in turn, from that holder's directory only.

**A recovery, at finalized commitment:**
1. reads the pool account and the tree account in one request;
2. moves the holder's key forward, one hash per version, and checks it against the commitment in the pool account;
3. decrypts the checkpoint and accepts it only if it opens the stored state hash and both reserve commitments;
4. lists the transactions that name the tree and takes the leaves from those that succeeded and are not newer
   than the account read: an event of the shielded pool counts only if its direct parent is a deposit or a
   transact of the shielded pool, and each leaf goes where the event says;
5. accepts the leaves only if they are contiguous, as many as the tree account counts, and hash to the root in
   the tree account; finds the two reserve notes among them; builds both Merkle paths; checks that neither
   nullifier record exists.

**It trusts nothing because of where it came from.** The pool account is believed because the key opens it. The
leaves are believed because they hash to the root. A journal is a cache: if it does not authenticate it is thrown
away. What remains trusted is the source's answer about the two accounts; see section 5.

**The holders.** The founder chose the first key; after bootstrap three holders were given it, each in a
directory of its own under `recovery/holders/`. Nobody was told anything afterwards.

| Holder | Keeps | Recovers |
|---|---|---|
| `away` | the key of version 1; its directory is never written to | cold: key moved forward, all history read |
| `follower-1`, `follower-2` | the current key only, and a journal of the leaves | from the journal and what is new |
| `newcomer` | as a follower, from the key it was handed | as a follower |

A follower overwrites its key at every recovery: it keeps no older one.

`away` stands for a holder that lost everything but one old key, or returns after any number of operations: it
recovered all seven states, with 0 to 6 hash steps. Its output is the one in `recovery/<state>/`.

**What the driver did to the holders**, with real file operations, each between an operation and the recovery
of its state. A copy of every damaged or handed-over file is in `evidence/injected/`.

| Before the recovery of | The driver | What happened |
|---|---|---|
| version 3 (remove) | deleted `follower-1` with its directory | nothing: no holder depends on another |
| version 4 (buy) | changed one leaf in the journal of `follower-2` | journal thrown away; history read in full |
| version 5 (sell) | deleted the journal of `follower-2` | history read in full |
| version 6 (founder_exit) | copied the key `follower-2` held (version 5) to `newcomer` | recovered with one step |
| version 7 (trader_exit) | cut the journal of `follower-2` to its first five rows | completed from the ledger |

Every holder that existed recovered every state, and all of them the same state: 18 recoveries.

## 3. The rehearsal: 62 faults for each of the 7 states

For every state the tool repeats the recovery of `away` with one fault, in memory. "Same" means the result is
identical to the recovery without the fault. "Refused" means the tool stops and returns nothing.

| Fault | Result |
|---|---|
| the key the holder holds; the key of the current or of the previous version | same |
| a damaged key store, then a replica | same, from the replica |
| key of the next version; next key labelled as current; key labelled one version too old | refused |
| key with one bit changed; no key; two damaged key stores | refused |
| journal complete; last entry missing; one entry repeated; entries in another order | same, journal kept |
| journal with one entry missing, one leaf forged, or an entry on a taken index | same, journal thrown away |
| journal with an entry ahead of the ledger; a file that is not a journal | same, journal thrown away |
| the source repeats a transaction or delivers in another order | same |
| the source omits a transaction (any, or the latest), or forges a leaf | refused |
| the source reports no stack heights, or cuts an instruction's data short | refused |
| a leaf, a key or a nonce that is not a field element | refused |
| a forged event under another program, sent directly, or under another event | same, event ignored |
| a forged event beside a real instruction, one level above its own event | same, event ignored |
| the forged bytes under a real instruction, as an instruction of another program | same, ignored |
| a second event under a real instruction; a tree written by an instruction the tool cannot read | refused |
| an event of another kind under a real instruction | refused |
| a deposit claiming the next leaf, in a failed transaction or in one newer than the account read | same |
| the same deposit in a successful transaction that the account read covers | refused |
| a deposit into another tree | same |
| pool account missing, owned by another program, of another revision, or naming another pool | refused |
| pool account with its version or share supply one higher | refused |
| pool account with one bit changed in the state hash, a reserve commitment or the key commitment | refused |
| pool account with one bit changed in the nonce or the ciphertext | refused |
| pool account with another slot | same |
| tree account missing, owned by another program, of another height, or counting one leaf more | refused |
| tree account with another root, in its root field only or in its history too | refused |
| tree account of an earlier state; pool account of the previous state | refused |
| an older tree with exactly its own history, under the current pool account | refused |

A journal that is only behind is completed from the source. The pool account of the previous state is a valid
checkpoint; it is refused because its reserve notes are already spent. Anyone can make the shielded pool log
bytes that look like an event: an event counts only directly under a deposit or a transact of the shielded pool.
The slot in the pool account is written by the program and bound by no hash: the tool reports it and relies on
it for nothing; every other field is bound by the key, the state hash, a reserve commitment or the tree. What
binds a tree to a checkpoint is that both reserve notes are leaves of it and unspent. A closed pool has no
reserve notes: no tree is bound to it and it needs none, so the last row does not apply to the closed pool.
Five faults need an earlier version or state and do not apply to the first state. The gate's status file counts,
for every state, the faults with the same result, the refused ones and those that do not apply.

The Rust phase then checks each of the seven outputs with the pinned SDK: the leaves, the root, both Merkle
paths, both notes and their nullifiers; and that every private input the next sealed proof takes from the pool's
side (prior reserves, prior salt, both pool keys, both reserve notes) equals what the tool recovered.

## 4. Policy proposed for production

For the owner and the independent reviewer. Items marked (rehearsed) were exercised in this run.

- **Roles.** A *key holder* is anyone who is to add liquidity or trade; it can read the pool. A *follower* is a
  key holder that keeps the current key and a leaf journal and can hand both to a newcomer. Several can exist;
  none can move funds, stop an operation or cut another holder off. The founder chooses the first key and has no
  power afterwards. There is no administrator and no operator in the path (rehearsed: nothing is passed from one
  actor to the next; one holder was deleted and the others continued).
- **Publication.** The checkpoint is written by the program, in the instruction that verified the proof of that
  exact ciphertext, after the shielded pool returned. Nothing else publishes pool state.
- **Key backup.** 32 bytes and a version number per pool. An old copy stays sufficient: it is moved forward by
  hashing (rehearsed: the key of version 1 opened all seven states). Keep copies in places that do not fail
  together (rehearsed with separate directories on one disk).
- **What an old copy costs.** A key opens its own version and every later one, and no earlier one: the step
  from one key to the next is a one-way hash. A holder that overwrites its key at every operation, as the
  followers do, can no longer read earlier checkpoints, and neither can someone who steals its disk. A holder
  that keeps the first key can always come back, and a thief of that copy reads the whole history. Each
  holder chooses.
- **Rotation and revocation.** The key moves forward at every operation, by rule. Nobody can be cut off and a
  leaked key cannot be revoked; the remedy is a new pool (CHECKPOINT.md section 5).
- **Handing a key over.** Outside the chain, from any holder to a newcomer (rehearsed). The newcomer reads the
  pool from that version on.
- **Leaf journals.** Caches of public data. Any number of copies; a damaged, deleted or outdated one costs a
  re-read and nothing else (rehearsed with real files). Files are replaced in one step, not rewritten in place.
- **Finality.** Recover at finalized commitment (rehearsed). A client that proves against a state that later
  disappears loses that attempt and its fee; the program refuses the proof (7105) and nothing else is lost.
- **Restart.** A holder needs nothing it cannot rebuild from one key and the ledger (rehearsed: `away`).
- **What sharing the key costs.** Whoever is given the key reads the reserves, and from then on the size of
  every operation. Journals contain public leaves only.

## 5. What recovery depends on, and what remains at risk

1. **An honest answer about two accounts.** One RPC source here. A source that withholds data stops the
   recovery. A source that forges both accounts consistently, and holds the pool key, could make the tool
   return a state that does not exist; a proof made from it would be refused by the programs. It costs the
   client its work, never funds. Production clients should read from their own node or from two sources.
2. **The tree's history.** The tool read 11 to 17 transactions here. On a shared tree the history is every
   deposit and transfer of every user, and ordinary RPC nodes prune old transactions: a first recovery then needs
   an archival source or an indexer. Afterwards the journal makes each recovery cost only what is new.
3. **The tool's parser.** It reads deposits and transacts. A tree written by any other shielded pool instruction
   (merge, ring instructions) makes it stop. Production needs the SDK's full event reconstruction.
4. **The nullifier tree.** Nobody processes the nullifier queue on this ledger; every proof uses nullifier root
   index 0. In production the forester does, and a client needs the indexed nullifier tree to prove non-inclusion.
5. **The root window.** The tree keeps 500 roots, one per slot with activity. A proof must be executed before
   its root leaves that window.
6. **Loss of every copy of the key.** The pool can then be read by nobody; its liquidity cannot be withdrawn.
7. **Authority over the tree.** The shielded pool's authority can pause a tree. Nothing here changes that.

No availability claim is made beyond this: with one key of the current or any earlier version, an honest source
of two accounts and the tree's history, the pool can be continued by anyone.

## 6. What this run does not show

- **A proof made from recovered data.** The seven proofs were made before the ledger existed, against roots known
  in advance. This run shows that what the tool recovers equals what those proofs were made from. Proving live,
  against a tree that other users write to, with a window the client chooses and with two clients contending
  for the same state, is the next gate.
- **Independent machines.** One validator, one RPC source, one disk, one program acting for every holder in
  turn. The holders are independent in what they keep and read, not in where they run.
- **Other users.** Only the two test wallets write to the tree.
- **A second source, a fork, pruned history, a processed nullifier queue.** See section 5.
- **Withdrawal of the notes the pool paid out.** Shown for revision 1 in V46C3; unchanged by revision 3.
- **Privacy against a key holder or a price watcher** (CHECKPOINT.md section 4). The deposits of this lifecycle
  are public, and six of the amounts its operations move are exactly the amount of one deposit; the checker
  lists them. A wallet must fund operations from notes whose amounts are not public; that flow is not built yet.
- **Authorization for real funds.** The verifying key is seeded and forgeable. Nothing here has been audited.

## 7. Decisions for the project owner

1. **Who runs followers.** Anyone can. If GHOST runs one for a pool, GHOST holds that pool's key and reads it.
2. **How a newcomer gets the key.** From any holder, outside the chain. Whoever hands keys out learns who asks.
3. **Old keys.** Whether clients keep the first key (they can always come back; a stolen copy reads everything)
   or only the current one (a stolen copy reads from then on; an outdated backup is still enough to return).
4. **Finalized or confirmed reads in clients.** Finalized costs about 13 seconds on mainnet before a client
   can prove against a new state; confirmed is faster and risks a wasted attempt.
5. Carried forward: a closed pool is final; share amounts are public; a leaked key cannot be revoked.
V46D4_NOTES
cat > "$C/host/tests/signed_lifecycle.rs" <<'V46D4_HOST_RUST'
//! V46D4: fixtures and references for the signed ledger run of revision 3 (the private checkpoint), and the check of
//! the recovery tool's output with the pinned SDK.
//!   prepare: rebuilds the starting accounts and the ten deposits, then replays the seven operations V46D2 sealed
//!            through the ELF V46D3 sealed, under Mollusk. The result must be the V46D3 snapshots byte for byte.
//!            Exports every instruction and account the ledger run needs. No prover, no proof is made here.
//!   funded:  authenticates the ledger's tree after the ten signed deposits, before any sealed proof is used.
//!   final:   authenticates the ledger's tree after each operation; then, for every state the recovery tool rebuilt
//!            from the ledger and a pool key alone, checks with the SDK that the leaves, the root, both Merkle paths,
//!            the reserve notes and their nullifiers are right, and that they are exactly what the next sealed proof
//!            takes from the pool's side.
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

// ---------- V46D4: the ledger run ----------
use std::fmt::Write as _;
use mollusk_svm::{Mollusk,program::{loader_keys::{LOADER_V2,LOADER_V3},create_program_account_loader_v2,create_program_account_loader_v3,keyed_account_for_system_program}};
use solana_account::Account;
use solana_instruction::{Instruction,AccountMeta};
use solana_pubkey::Pubkey;
use spr_client::STATE_TREE_HEIGHT;
use spr_hasher::Poseidon;
use spr_interface::{SHIELDED_POOL_PROGRAM_ID,pda,instruction::{tag,instruction_data::transact::{CircuitId,TransactIxData,TransactProof}},state::{default_tree_fees,discriminator::TREE_ACCOUNT_DISCRIMINATOR,nullifier_tree_params,tree_account_size,STATE_HEIGHT}};
use spr_instruction::instruction::{AssetDeposit,Deposit,DepositAsset,DepositSplAccounts,Transact};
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
struct Env{app:Pubkey,spp:Pubkey,tree:Pubkey,pool:Pubkey,actors:[Pubkey;2],positions:[Pubkey;2]}
fn stage_key(e:&Env,actor:&Pubkey,digest:&[u8;32])->Pubkey{Pubkey::find_program_address(&[ST_SEED,e.pool.as_ref(),actor.as_ref(),digest],&e.app).0}
/// Stages a payload and executes it: the same instructions the signed ledger run sends.
fn settle(m:&Mollusk,e:&Env,a:&Accounts,who:usize,payload:&[u8],transact:&[AccountMeta],expiry:u64)->Accounts{
    let actor=e.actors[who];let digest:[u8;32]=Sha256::hash(payload).unwrap();let stage=stage_key(e,&actor,&digest);
    let accounts=vec![AccountMeta::new_readonly(e.pool,false),AccountMeta::new(actor,true),AccountMeta::new(stage,false)];
    let mut data=vec![7];data.extend_from_slice(&digest);data.extend_from_slice(&expiry.to_le_bytes());data.extend_from_slice(&u16::try_from(payload.len()).unwrap().to_le_bytes());
    let mut begin=accounts.clone();begin.push(AccountMeta::new_readonly(Pubkey::default(),false));let mut b=run(m,&Instruction{program_id:e.app,accounts:begin,data},a,"stage begin");
    for (i,chunk) in payload.chunks(CHUNK).enumerate(){let mut data=vec![8];data.extend_from_slice(&digest);data.extend_from_slice(&u16::try_from(i*CHUNK).unwrap().to_le_bytes());data.extend_from_slice(chunk);b=run(m,&Instruction{program_id:e.app,accounts:accounts.clone(),data},&b,"stage write");}
    let mut metas=vec![AccountMeta::new(e.pool,false),AccountMeta::new(e.positions[who],false)];
    metas.extend(transact.iter().map(|x|if x.pubkey==e.pool{AccountMeta::new_readonly(e.pool,false)}else{x.clone()}));metas.push(AccountMeta::new(stage,false));
    let mut data=vec![10];data.extend_from_slice(&digest);run(m,&Instruction{program_id:e.app,accounts:metas,data},&b,"execute")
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
fn signed_lifecycle(){
    let phase=std::env::var("GHOST_V46D4_PHASE").unwrap();println!("V46D4 phase {phase}");
    let c=PathBuf::from(std::env::var("GHOST_V46D4_OUT").unwrap());let fx=c.join("fixtures");let d3=c.join("mollusk-v46d3");
    let p=Parties::new();let app=Pubkey::new_from_array(APP);let spp=Pubkey::new_from_array(SHIELDED_POOL_PROGRAM_ID);let sys=Pubkey::default();let tree=pda::tree(0);let sol=pda::sol_interface();let mint=Pubkey::new_from_array(BASE);
    let token_pid=pda::spl_token_program_id();let vault=pda::spl_interface(&mint);let auth=pda::shielded_pool_cpi_authority();
    let actors=[key(&p.actor_address(0)),key(&p.actor_address(1))];let atas=actors.map(|o|pda::associated_token_address(&o,&mint));let pool=key(&p.pool);
    let positions=actors.map(|o|Pubkey::find_program_address(&[POS_SEED,pool.as_ref(),o.as_ref()],&app).0);let e=Env{app,spp,tree,pool,actors,positions};
    // The plan is rebuilt here from the fixed labels and must be the one V46D2 sealed: statements, nullifiers, notes.
    let (funded,ops)=plan(&p);
    let sealed:Vec<Vec<String>>=fs::read_to_string(fx.join("operations.txt")).unwrap().lines().map(|l|l.split(' ').map(String::from).collect()).collect();assert_eq!(sealed.len(),7);
    for i in 0..7{let want=|k:&str|sealed[i].iter().find_map(|x|x.strip_prefix(k)).unwrap().to_string();
        assert_eq!(sealed[i][0],NAMES[i]);assert_eq!(want("nullifiers="),ops[i].inputs.iter().map(|n|hex(&n.nullifier)).collect::<Vec<_>>().join(","),"{}: nullifiers sealed by V46D2",NAMES[i]);
        assert_eq!(want("utxo_hashes="),ops[i].opened.iter().map(|n|hex(&n.utxo_hash)).collect::<Vec<_>>().join(","),"{}: notes sealed by V46D2",NAMES[i]);
        assert_eq!(statement(&ops[i].app),fs::read(fx.join(format!("{}.public.le",NAMES[i]))).unwrap(),"{}: statement sealed by V46D2",NAMES[i]);}
    if phase!="prepare"{
        // Authenticate tree bytes fetched from the signed ledger against the Mollusk references.
        let ledger=c.join("ledger-state");
        let check=|file:&str,reference:PathBuf,label:&str|{
            let l=fs::read(ledger.join(file)).unwrap();let r=fs::read(reference).unwrap();let (lv,rv)=(tree_view(&l,tree),tree_view(&r,tree));
            assert_eq!(lv,rv,"{label}: ledger and Mollusk tree views");let d=diff_ranges(&r,&l);
            println!("GHOST V46D4 LEDGER TREE AUTHENTICATED {label} leaves={} root_index={} queue_next={} root={} differing_bytes={} ranges={:?}",lv.leaves,lv.root_index,lv.queue_next,hex(&lv.root),d.iter().map(|x|x.1-x.0+1).sum::<usize>(),d.iter().take(6).collect::<Vec<_>>());lv
        };
        if phase=="funded"{let v=check("tree.funded.bin",fx.join("funded.tree.bin"),"funded");assert_eq!((v.leaves,v.root_index),(10,10),"each deposit must land in its own slot; rerun on a fresh ledger");return;}
        assert_eq!(phase,"final");let mut views=Vec::new();
        for (i,name) in NAMES.iter().enumerate(){let v=check(&format!("tree.{i}-{name}.bin"),d3.join(format!("{i}-{name}.tree.bin")),name);assert_eq!(v.root_index,11+i as u64);assert_eq!(v.root.to_vec(),fs::read(fx.join(format!("{name}.root.bin"))).unwrap());views.push(v);}
        let v=check("tree.final.bin",c.join("reference/tree.final.bin"),"final");assert_eq!((v.leaves,v.root_index),(30,17));
        // ---------- the recovery tool's output, checked with the SDK ----------
        // The tool had a pool key and the ledger, nothing else. Everything below is recomputed here from the plan and
        // the SDK's own tree and note code, and compared with what the tool wrote.
        for (i,name) in NAMES.iter().enumerate(){
            let rec=recovered(&c.join(format!("recovery/{i}-{name}/recovered.txt")));let o=&ops[i];
            // The tree: exactly the leaves on the ledger, in order, and the root the ledger's tree account holds.
            let expected:Vec<[u8;32]>=funded.iter().chain(ops[..=i].iter().flat_map(|x|x.opened.iter())).map(|n|n.utxo_hash).collect();
            assert_eq!(rec.leaves,expected,"{name}: recovered leaves");
            let mut st=MerkleTree::<Poseidon>::new(STATE_TREE_HEIGHT,0);for l in &rec.leaves{st.append(l).unwrap();}
            assert_eq!((views[i].leaves as usize,views[i].root),(rec.leaves.len(),st.root()),"{name}: the SDK tree over the recovered leaves is the ledger's tree");assert_eq!(rec.root,st.root(),"{name}: recovered root");
            // The pool account on the ledger: what Mollusk wrote, except the slot, and the commitment of the recovered key.
            let account=fs::read(ledger.join(format!("pool.{i}-{name}.bin"))).unwrap();let reference=fs::read(d3.join(format!("{i}-{name}.pool.bin"))).unwrap();
            assert_eq!((account.len(),&account[..P_SLOT]),(640,&reference[..P_SLOT]),"{name}: ledger pool account");
            let k=from_bytes(&rec.pool_key).unwrap();assert_eq!(le(key_commitment(k)).as_slice(),&account[P_KEY..P_KEY+32],"{name}: recovered key against the stored commitment");
            assert_eq!(k,pool_key(i as u64+1),"{name}: recovered pool key");assert_eq!(k,o.app.pool_key[1]);
            // The state: version, supply, reserves and salt are the successor state of the sealed witness.
            assert_eq!((rec.version,f(rec.supply)),(i as u64+1,o.app.supply[1]),"{name}: recovered version and supply");
            assert_eq!(rec.reserves.map(f),o.app.new,"{name}: recovered reserves");assert_eq!(rec.reserves[..],ORACLE[i][..4],"{name}: oracle reserves");
            let salt=from_bytes(&rec.salt).unwrap();assert_eq!(salt,o.app.salt[1],"{name}: recovered state salt");
            // The SDK's own reopening of the sealed statement gives the same reserves, salt and notes.
            let public=fs::read(fx.join(format!("{name}.public.le"))).unwrap();
            let (x,s,notes)=reopen(&public,k,&p,o.next_index).unwrap_or_else(||panic!("{name}: the SDK could not reopen the checkpoint with the recovered key"));
            assert_eq!((x,s,notes.len()),(rec.reserves,salt,rec.notes.len()),"{name}: SDK reopening");
            if i==6{assert!(rec.notes.is_empty()&&rec.paths.is_empty()&&rec.reserves[..3]==[0,0,0],"{name}: a closed pool has no reserve notes");
                println!("GHOST V46D4 RECOVERY VERIFIED WITH THE SDK {name} version=7 leaves={} reserve_notes=0 pool=closed",rec.leaves.len());continue;}
            // The two reserve notes, where they are in the tree, and the Merkle path of each.
            let next=&ops[i+1];assert_eq!((rec.notes.len(),rec.paths.len()),(2,2));
            for j in 0..2{
                let n=&next.inputs[j];let (leaf,amount,blinding,commitment,nullifier)=rec.notes[j];
                assert_eq!((leaf,amount,blinding,commitment,nullifier),(n.leaf_index,n.utxo.amount,n.utxo.blinding,n.utxo_hash,n.nullifier),"{name}: reserve note {j} is the one the next sealed proof spends");
                assert_eq!((notes[j].utxo_hash,notes[j].nullifier,notes[j].leaf_index),(commitment,nullifier,leaf),"{name}: reserve note {j} as the SDK derives it");
                assert_eq!(rec.leaves[leaf as usize],commitment,"{name}: reserve note {j} is the leaf at its index");
                assert_eq!(rec.paths[j].len(),STATE_TREE_HEIGHT);assert_eq!(rec.paths[j],st.get_proof_of_leaf(leaf as usize,true).unwrap().to_vec(),"{name}: Merkle path of reserve note {j}");
            }
            // Everything the next sealed witness takes from the pool's side is what was recovered. Its other private
            // inputs are the actor's own: its notes, its request, fresh salts and seeds.
            assert_eq!(next.app.old,rec.reserves.map(f),"{name}: prior reserves of the next witness");assert_eq!(next.app.salt[0],salt,"{name}: prior salt of the next witness");
            assert_eq!((next.app.pool_key[0],next.app.pool_key[1]),(k,next_pool_key(k)),"{name}: pool keys of the next witness");
            assert_eq!((next.app.supply[0],next.app.request[1]),(f(rec.supply),f(rec.version)),"{name}: supply and version of the next witness");
            // The next sealed transact data spends those two nullifiers, against the root this tree had.
            let t=TransactIxData::deserialize(&fs::read(fx.join(format!("{}.spp.bin",NAMES[i+1]))).unwrap()).unwrap();
            assert_eq!([t.inputs[0].nullifier_hash,t.inputs[1].nullifier_hash],[rec.notes[0].4,rec.notes[1].4],"{name}: nullifiers of the next sealed transact data");
            assert_eq!(u64::from(t.tree_contexts[0].utxo_tree_root_index),views[i].root_index,"{name}: root index of the next sealed proof");
            println!("GHOST V46D4 RECOVERY VERIFIED WITH THE SDK {name} version={} leaves={} reserve_leaves={},{} paths=2x{} next_sealed_proof_spends_them=true",rec.version,rec.leaves.len(),rec.notes[0].0,rec.notes[1].0,STATE_TREE_HEIGHT);
        }
        println!("GHOST V46D4 RECOVERY OUTPUT MATCHED THE SDK states=7 reserve_notes=12 merkle_paths=12");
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
    for k in [pool,positions[0],positions[1]]{a.push((k,Account::default()));}
    assert_eq!(a.iter().map(|(k,_)|*k).collect::<HashSet<_>>().len(),a.len());
    let rw=|k|AccountMeta::new(k,false);let ro=|k|AccountMeta::new_readonly(k,false);let tx=|accounts,data|Instruction{program_id:token_pid,accounts,data};
    let mut d=vec![20,6];d.extend_from_slice(actors[0].as_ref());d.push(0);a=run(&m,&tx(vec![rw(mint)],d),&a,"initialize_mint");
    for (k,owner) in [(vault,auth),(atas[0],actors[0]),(atas[1],actors[1])]{let mut d=vec![18];d.extend_from_slice(owner.as_ref());a=run(&m,&tx(vec![rw(k),ro(mint)],d),&a,"initialize_token_account");}
    for dest in atas{let mut d=vec![7];d.extend_from_slice(&15_000_000_000u64.to_le_bytes());a=run(&m,&tx(vec![rw(mint),rw(dest),AccountMeta::new_readonly(actors[0],true)],d),&a,"mint_synthetic_supply");}
    // The starting accounts of the ledger: funded wallets and token accounts, an empty tree, empty custody.
    let genesis=c.join("genesis");let ixdir=genesis.join("ix");fs::create_dir_all(&ixdir).unwrap();fs::create_dir(genesis.join("accounts")).unwrap();
    let roles=[("founder",actors[0]),("trader",actors[1]),("tree",tree),("sol_vault",sol),("cpi_authority",auth),("spl_vault",vault),("mint",mint),("founder_token",atas[0]),("trader_token",atas[1])];
    let mut rows_tsv=String::new();for (name,k) in roles{let x=get(&a,&k);writeln!(rows_tsv,"{name} {k} {} {} {}",x.owner,x.lamports,x.executable).unwrap();fs::write(genesis.join(format!("accounts/{name}.bin")),&x.data).unwrap();}
    fs::write(genesis.join("accounts/accounts.tsv"),rows_tsv).unwrap();
    let mut rent_tsv=String::new();for n in [0usize,11,80,82,165,640,4212,tree_len]{writeln!(rent_tsv,"{n} {}",rent(n)).unwrap();}fs::write(genesis.join("rent.tsv"),rent_tsv).unwrap();
    let (rent_id,rent_account)=m.sysvars.keyed_account_for_rent_sysvar();assert_eq!(rent_id.to_string(),"SysvarRent111111111111111111111111111111111");assert_eq!(rent_account.data.len(),17);
    let per_byte=u64::from_le_bytes(rent_account.data[..8].try_into().unwrap());for n in [0usize,11,80,640,4212,tree_len]{assert_eq!(per_byte*(128+n as u64),rent(n),"rent sysvar first field");}
    fs::write(genesis.join("rent-sysvar.bin"),&rent_account.data).unwrap();
    // Ten deposits, as V46D2 and V46D3 made them.
    for (i,(role,asset,amount)) in DEPOSITS.iter().enumerate(){
        at(&mut m,70+i as u64);let address=p.actor(*role).shielded_address().unwrap();
        let kind=if *asset==0{DepositAsset::Sol}else{DepositAsset::Spl(DepositSplAccounts{mint,user_token:atas[*role],token_program:token_pid})};
        let ix=Deposit{tree,depositor:actors[*role],deposits:vec![AssetDeposit{asset:kind,view_tag:address.confidential_view_tag().unwrap(),owner:address.owner_hash().unwrap(),amount:*amount,memo:None}]}.instruction().unwrap();
        assert_eq!(ix.program_id,spp);assert_eq!(ix.accounts.iter().filter(|x|x.is_signer).map(|x|x.pubkey).collect::<Vec<_>>(),vec![actors[*role]]);
        save_ix(&ixdir,&format!("deposit-{i}"),&ix);a=run(&m,&ix,&a,"default_ring_deposit");
    }
    assert_eq!(get(&a,&tree).data,fs::read(fx.join("funded.tree.bin")).unwrap(),"funded tree sealed by V46D2");
    // The seven sealed operations through the sealed program: the result must be the V46D3 snapshots, byte for byte.
    let mut keys_tsv=String::new();
    for (name,k) in [("spp_program",spp),("token_program",token_pid),("amm_program",app),("system_program",sys),("pool",pool),("position0",positions[0]),("position1",positions[1])]{writeln!(keys_tsv,"{name} {k}").unwrap();}
    for i in 0..7{
        let name=NAMES[i];let (who,_,_,ns)=PLAN[i];let actor=actors[who];let slot=140+40*i as u64;
        let wire=fs::read(fx.join(format!("{name}.instruction.bin"))).unwrap();let spp_bytes=fs::read(fx.join(format!("{name}.spp.bin"))).unwrap();let t=TransactIxData::deserialize(&spp_bytes).unwrap();
        assert_eq!(wire.len(),1344);assert_eq!(&wire[256..],&statement(&ops[i].app)[..],"{name}: application instruction and statement");
        let owners=if i==0{vec![actor]}else if ns==1{vec![pool]}else{vec![pool,actor]};
        let direct=Transact{payer:actor,input_trees:vec![tree],output_tree:tree,owner_signers:owners.clone(),interface_transfer_accounts:vec![],data:t.clone()}.instruction();
        assert_eq!(&direct.data[1..],&spp_bytes[..]);
        for (j,x) in t.inputs.iter().enumerate(){assert_eq!(x.nullifier_hash,ops[i].inputs[j].nullifier);writeln!(keys_tsv,"record-{i}-{j} {}",pda::nullifier_pda(&tree,&x.nullifier_hash).0).unwrap();}
        if i==6{
            // Going to the shielded pool directly with the reserve notes, using the one sealed proof that spends them and
            // fits a transaction without staging: the pool address cannot sign a transaction, and the actor's signature
            // in its place is not what the proof was made for.
            let mut unsigned=direct.clone();for x in &mut unsigned.accounts{if x.pubkey==pool{x.is_signer=false;}}save_ix(&ixdir,"direct-unsigned",&unsigned);
            let mut swapped=direct.clone();for x in &mut swapped.accounts{if x.pubkey==pool{*x=AccountMeta::new_readonly(actor,true);}}assert!(!swapped.accounts.iter().any(|x|x.pubkey==pool));save_ix(&ixdir,"direct-actor",&swapped);
        }
        // Revision 3 takes payload format 2: the format byte, the application proof with its 34 fields, the transact data.
        at(&mut m,slot);let mut pay=vec![2u8];pay.extend_from_slice(&wire);pay.extend_from_slice(&spp_bytes);
        a=settle(&m,&e,&a,who,&pay,&direct.accounts,slot+32);
        assert_eq!(get(&a,&pool).data,fs::read(d3.join(format!("{i}-{name}.pool.bin"))).unwrap(),"{name}: pool state sealed by V46D3");
        assert_eq!(get(&a,&tree).data,fs::read(d3.join(format!("{i}-{name}.tree.bin"))).unwrap(),"{name}: tree sealed by V46D3");
        for r in 0..2{assert_eq!(peek(&a,&positions[r]).data,fs::read(d3.join(format!("{i}-{name}.position{r}.bin"))).unwrap(),"{name}: position {r} sealed by V46D3");}
        println!("GHOST V46D4 MOLLUSK REPLAY MATCHED V46D3 {name} version={}",i+1);
    }
    let custody=(get(&a,&sol).lamports-rent0,token(get(&a,&vault)));assert_eq!(custody,(40_000_000_000,30_000_000_000));
    let view=tree_view(&get(&a,&tree).data,tree);assert_eq!((view.leaves,view.root_index),(30,17));
    let reference=c.join("reference");fs::create_dir(&reference).unwrap();fs::write(reference.join("deposits.tsv"),DEPOSITS.iter().map(|d|format!("{} {} {}\n",d.0,d.1,d.2)).collect::<String>()).unwrap();fs::write(reference.join("tree.final.bin"),&get(&a,&tree).data).unwrap();
    fs::write(genesis.join("keys.tsv"),keys_tsv).unwrap();
    println!("GHOST V46D4 FIXTURES EXPORTED deposits=10 operations=7 genesis_accounts=9 custody_lamports={} custody_tokens={} tree_leaves=30",custody.0,custody.1);
}
V46D4_HOST_RUST
cat > "$C/driver.py" <<'V46D4_DRIVER_PY'
"""V46D4 local signed-ledger driver. Loopback RPC only; synthetic seeded keys only. Never deploy.

Runs the lifecycle of program revision 3 (the private checkpoint) as signed legacy transactions on a fresh local
ledger: ten deposits, the seven operations V46D2 sealed (staged and executed by the ELF V46D3 sealed), refusals and
a rollback transaction per operation. After every operation it starts the recovery tool (recover.py) as a separate
process, and it does not execute the next operation before that process has reported, from finalized ledger data
and a pool key alone, the two reserve notes the next operation spends. The tool acts for several holders, each with
a directory of its own under recovery/holders/. Between two recoveries this driver deletes one holder's directory,
changes, deletes and shortens another holder's journal, and hands the current key to a newcomer.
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
SEEDS = {'founder': bytes([131]) * 32, 'trader': bytes([132]) * 32}
APP = bytes([80]) * 32; BASE = bytes([66]) * 32
POOL_SEED = b'ghost-v46d-private-pool'; POS_SEED = b'ghost-v46d-position'; ST_SEED = b'ghost-v46d-stage'
WIRE = 1344   # application proof (256) and 34 public fields
P_KEY, P_NONCE, P_CIPHER, P_SLOT, P_LEN = 344, 376, 408, 632, 640   # the checkpoint in the pool account
TREE_FEE = 5000; CHUNK = 640
BIG = {'tree'}  # stored by hash in step snapshots; raw bytes are kept at the checkpoints
start = lambda i: 140 + 40 * i   # first slot of operation i's sealed 33-slot window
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
        assert len(self.keys) == 9 + 3 + 18 and len(set(self.keys.values())) == len(self.keys), 'tracked account set'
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
        # The sealed operations: payload = 2 | application proof (1344) | transact data, and the accounts V46D3 executed with.
        self.payload = []; self.metas = []
        rows = [l.split('\t') for l in (self.c / 'mollusk-v46d3/execute-accounts.tsv').read_text().splitlines()]
        for i, name in enumerate(NAMES):
            ins = (self.fx / f'{name}.instruction.bin').read_bytes(); assert len(ins) == WIRE
            self.payload.append(b'\x02' + ins + (self.fx / f'{name}.spp.bin').read_bytes())
            metas = [(bytes.fromhex(r[3]), r[4] == '1', r[5] == '1') for r in rows if r[0] == str(i)]
            actor = b58d(self.keys[ACTOR[i]]); stage = self.stage_key(ACTOR[i], self.payload[i])
            assert metas[0][0] == self.pool and metas[2] == (actor, True, True) and metas[-1] == (stage, False, True) and len(metas) == 8 + INPUTS[i] + (2 if INPUTS[i] > 2 else 1), f'{name}: sealed execute accounts'
            assert all(not s for k, s, _ in metas if k == self.pool), 'the pool address never signs a transaction'
            self.metas.append(metas)
        if 'rpc' in self.state: self.rpc = Rpc(self.state['rpc'])

    def save(self): jwrite(self.state_path, self.state)

    # ----- the recovery tool: another process, which is given the candidate directory, the RPC address and a slot -----
    def recover_start(self, label, slot):
        """Starts recover.py for the state the operation at `slot` left. It waits for that slot to be finalized by itself."""
        assert getattr(self, 'recovery', None) is None, 'a recovery is still running'
        log = open(self.e / f'recovery-{label}.txt', 'w'); errors = open(self.e / f'recovery-{label}.stderr.txt', 'w')
        proc = subprocess.Popen([sys.executable, '-I', '-B', str(self.c / 'recover.py'), str(self.c), self.state['rpc'], label, str(slot)], stdin=subprocess.DEVNULL, stdout=log, stderr=errors, cwd=str(self.c))
        self.recovery = (label, slot, proc, (log, errors))
    def recover_join(self, spends, before_slot=None):
        """Waits for the running recovery and returns what it found. `spends` are the nullifiers the next sealed
        operation spends first; the tool was not told them."""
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
        assert report['finalized_slot_required'] == slot <= read_at <= finalized, f'{label}: the recovery tool read at slot {read_at}; the operation ran at slot {slot} and the ledger is finalized up to slot {finalized}'
        report['ledger_finalized_at_the_join'] = finalized
        found = [n['nullifier'] for n in result['reserve_notes']]
        assert found == spends, f'{label}: the recovery tool found other reserve notes than the next sealed operation spends'
        for line in said.splitlines():
            if line.startswith(('GHOST V46D4 RECOVERED ', 'GHOST V46D4 HOLDER ')): print(line, flush=True)
        return result, report
    def holders(self, i, label):
        """What happens in the holders' directories between operation i and the recovery of its state; no recovery
        is running when this is called. The first key is handed out once. Later: real losses, and one hand-over. What
        a damaged or handed-over file looked like when the tool got it is kept in evidence/injected/."""
        h = self.c / 'recovery/holders'; kept = self.e / 'injected'; kept.mkdir(exist_ok=True); journal = h / 'follower-2/journal.txt'
        said = lambda text: print(f'GHOST V46D4 FAULT INJECTED before the recovery of {label}: {text}', flush=True)
        if i == 0:
            # The founder chose the first pool key. Three holders get it now, each in a directory of its own, and are
            # never told anything again: what they know later, they read from the ledger.
            for holder in ('away', 'follower-1', 'follower-2'):
                (h / holder).mkdir(parents=True); (h / holder / 'key').write_text((self.fx / 'pool-keys.txt').read_text().splitlines()[0] + '\n')
            print('GHOST V46D4 POOL KEY OF VERSION 1 HANDED TO THREE HOLDERS: away, follower-1, follower-2 (a test secret; from fixtures/pool-keys.txt)', flush=True)
        if i == 2:
            shutil.rmtree(h / 'follower-1'); said('holder follower-1 is gone with its whole directory')
        if i == 3:
            lines = journal.read_text().split('\n'); row = lines[6].split(' '); leaves = row[3].split(',')
            leaves[0] = leaves[0][:-1] + ('0' if leaves[0][-1] != '0' else '1'); row[3] = ','.join(leaves); lines[6] = ' '.join(row)
            journal.write_text('\n'.join(lines)); shutil.copy(journal, kept / f'{label}.follower-2.journal.txt'); said('one leaf in the journal of follower-2 was changed')
        if i == 4:
            journal.unlink(); said('the journal of follower-2 was deleted')
        if i == 5:
            (h / 'newcomer').mkdir(); shutil.copy(h / 'follower-2/key', h / 'newcomer/key'); shutil.copy(h / 'newcomer/key', kept / f'{label}.newcomer.key')
            print(f'GHOST V46D4 KEY HANDED OVER before the recovery of {label}: holder newcomer was given the key follower-2 holds, of version {(h / "newcomer/key").read_text().split()[0]}', flush=True)
        if i == 6:
            lines = journal.read_text().split('\n'); journal.write_text('\n'.join(lines[:6]) + '\n'); shutil.copy(journal, kept / f'{label}.follower-2.journal.txt'); said('the journal of follower-2 lost all but its first five rows')
    def too_fast(self):
        ticks = self.state['ticks_per_slot']
        return f'The ledger moves too fast for this machine at {ticks} ticks per slot. Run the gate again with GHOST_V46D4_TICKS_PER_SLOT={min(1024, 2 * ticks)} in front of the same command.' if ticks < 1024 else 'This machine cannot keep up with the ledger even at 1024 ticks per slot; run the gate on an idle machine.'
    def stage_key(self, actor_name, payload): return pda([ST_SEED, self.pool, b58d(self.keys[actor_name]), hashlib.sha256(payload).digest()], APP)
    def stage_name(self, actor_name, payload): return 'stage-' + self.stage_key(actor_name, payload).hex()[:16]   # one name per address, however often it is reused
    def slot(self, commitment='confirmed'): return self.rpc.call('getSlot', [{'commitment': commitment}])

    def wait_slot(self, target, why):
        now = self.slot()
        if now < target: print(f'GHOST V46D4 waiting for slot {target} ({why}); now {now}, about {int((target - now) * self.state["ticks_per_slot"] / 160)} s', flush=True)
        deadline = time.time() + 900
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
        print(f'GHOST V46D4 SIGNED {outcome} {label} slot={tx["slot"]} fee={record["fee"]} cu={record["compute_units"]} bytes={len(raw)}', flush=True)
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
        """The `execute` instruction of operation i. Variants replace the payload (and so the stage) or the accounts."""
        metas = list(self.metas[i] if metas is None else metas)
        if payload is not None: metas[-1] = (self.stage_key(actor_name or ACTOR[i], payload), False, True)
        return (APP, metas, bytes([10]) + hashlib.sha256(self.payload[i] if payload is None else payload).digest())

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
    print(f'GHOST V46D4 GENESIS ACCOUNT FILES WRITTEN count={len(gate.genesis)}')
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
    if identity['first_slot_seen'] > start(0) - 40: raise SystemExit(f'The ledger is already at slot {identity["first_slot_seen"]}; the ten deposits cannot finish before the first sealed window opens at slot {start(0)}.')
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
    print(f'GHOST V46D4 LEDGER READY genesis={identity["genesis_hash"]} validator={core} slot={identity["first_slot_seen"]} programs=3 genesis_accounts={len(names)} rent_sysvar_first_field={per_byte}')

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
    assert len(set(slots)) == 10 and slots == sorted(slots), 'each deposit in its own slot'
    (gate.c / 'ledger-state/tree.funded.bin').write_bytes(raw['tree'])
    print(f'GHOST V46D4 TEN SIGNED DEPOSITS ACCEPTED slots={slots[0]}..{slots[-1]} custody_lamports=40000000000 custody_tokens=30000000000')

def cmd_lifecycle(gate):
    c2 = gate.c / 'mollusk-v46d3'; rent = gate.rent; app58 = b58e(APP); spp58 = gate.programs['spp_program']
    records = {(r[0], r[2]): r for r in (l.split('\t') for l in (c2 / 'records.tsv').read_text().splitlines())}
    unknown = lambda tag: (APP, [], bytes([tag]))
    flip = lambda b, i: b[:i] + bytes([b[i] ^ 1]) + b[i + 1:]
    def refused(label, instructions, payer, code, index=1):
        record, _, _, _ = gate.submit(label, instructions, payer, (index, code)); return record
    def own_stage_refusal(label, i, actor_name, payload, code, metas=None):
        """A payload staged only to be refused, then cancelled so its rent returns."""
        gate.stage(label, actor_name, payload); refused(label, [gate.execute(i, payload, metas, actor_name)], actor_name, code); gate.cancel(label, actor_name, payload)
    def as_actor(i, actor_name):
        """Operation i's accounts with another wallet in the actor's places (and that wallet's position)."""
        old = b58d(gate.keys[ACTOR[i]]); new = b58d(gate.keys[actor_name]); position = b58d(gate.keys['position' + str(('founder', 'trader').index(actor_name))])
        return [(position, s, w) if n == 1 else ((new, s, w) if k == old else (k, s, w)) for n, (k, s, w) in enumerate(gate.metas[i])]
    sealed = [dict(x.split('=') for x in line.split(' ')[1:]) for line in (gate.fx / 'operations.txt').read_text().splitlines()]
    assert len(sealed) == 7 and not (gate.c / 'recovery').exists(), 'the recovery tool starts with nothing'
    for i, name in enumerate(NAMES):
        S = start(i); who = ACTOR[i]; other = 'trader' if who == 'founder' else 'founder'; payload = gate.payload[i]; ni = INPUTS[i]
        w = payload[1:1 + WIRE]; field = lambda n: w[256 + 32 * n:288 + 32 * n]
        assert (int.from_bytes(field(16), 'little'), int.from_bytes(field(17), 'little'), int.from_bytes(field(18), 'little')) == (i, S, S + 32)
        # ---- before the window: stage what will run inside it ----
        variant = None
        if name == 'remove': variant = ('remove_tampered_proof', flip(payload, 1 + 200), 7108)
        if name == 'buy': variant = ('buy_expiry_changed', (int.from_bytes(payload[1 + WIRE:9 + WIRE], 'little') + 1).to_bytes(8, 'little').join([payload[:1 + WIRE], payload[9 + WIRE:]]), 7008)
        # A stage lives at most 32 slots, so staging starts late enough for it to outlive the work inside the window.
        gate.wait_slot(S - (24 if variant else 16), f'staging {name}')
        if variant: gate.stage(variant[0], who, variant[1])
        gate.stage(name, who, payload)
        # The sealed payload is complete on the ledger, but its window has not opened: the ledger clock refuses it.
        now = gate.slot('processed')
        if now > S - 4: raise SystemExit(f'{name}: staging finished at slot {now}, too close to the window that opens at slot {S}. Nothing was settled for this operation. {gate.too_fast()}')
        early = refused(f'{name}_before_window', [gate.execute(i)], who, 7106)
        assert early['slot'] < S, f'{name}: the before-window attempt landed at slot {early["slot"]}'
        # ---- inside the window ----
        gate.wait_slot(S, f'the window of {name}')
        if i:
            # Nothing of this operation runs before the state it starts from was rebuilt, at finalized commitment, by a
            # process that holds a pool key and no file of the previous actor.
            result, report = gate.recover_join(sealed[i]['nullifiers'].split(',')[:2], S + 24)
            assert result['version'] == i and [n['leaf_index'] for n in result['reserve_notes']] == [int(sealed[i - 1]['first_leaf']), int(sealed[i - 1]['first_leaf']) + 1], f'{name}: recovered state'
            print(f'GHOST V46D4 RECOVERY JOINED before {name}: state version={i} read at finalized slot {report["accounts_read_at_finalized_slot"]} (ledger finalized to {report["ledger_finalized_at_the_join"]} at the join); its two reserve notes are the ones {name} spends', flush=True)
        if variant:
            r = refused(variant[0], [gate.execute(i, variant[1])], who, variant[2])
            if variant[2] == 7008: assert any(f'Program {spp58} failed' in l for l in r['logs']) and any('GHOST_V46D_CPI_ENTER' in l for l in r['logs']), 'the shielded pool refuses a changed expiry'
            else: assert not any('GHOST_V46D_APPLICATION_PROOF_ACCEPTED' in l for l in r['logs']), 'a tampered application proof is not accepted'
        if name == 'add':
            good = gate.metas[i]
            # The actor's signature is required: another wallet pays the fee, the actor does not sign.
            refused('add_without_actor_signature', [(APP, [(k, False, wr) if k == b58d(gate.keys[who]) else (k, s, wr) for k, s, wr in good], gate.execute(i)[2])], other, 7121)
            refused('add_extra_account', [(APP, good[:-1] + [(b58d(gate.keys['sol_vault']), False, False)] + good[-1:], gate.execute(i)[2])], who, 7112)
            r = refused('add_foreign_nullifier_record', [(APP, good[:7] + [(bytes([201]) * 32, False, True)] + good[8:], gate.execute(i)[2])], who, 7046)
            assert any(f'Program {spp58} failed' in l for l in r['logs']), 'the shielded pool refuses a record that is not the nullifier\'s'
        # The whole operation runs and then a second instruction fails: the transaction rolls back and nothing is kept.
        r = refused(f'{name}_rollback', [gate.execute(i), unknown(0)], who, 7100, index=2)
        assert any(f'GHOST_V46D_CHECKPOINT_WRITTEN version={i + 1} ' in l for l in r['logs']) and any('GHOST_V46D_RENT_REFUNDED' in l for l in r['logs']), f'{name}: the rolled-back transaction did run the operation'
        record, b, a, raw = gate.submit(name, [gate.execute(i)], who)
        logs = '\n'.join(record['logs'])
        assert S <= record['slot'] <= S + 32, f'{name}: executed at slot {record["slot"]}, outside its window'
        assert all(x in logs for x in ('GHOST_V46D_APPLICATION_PROOF_ACCEPTED', 'GHOST_V46D_CPI_ENTER', 'GHOST_V46D_CPI_RETURNED', f'GHOST_V46D_CHECKPOINT_WRITTEN version={i + 1} ')), f'{name}: program log'
        # State: exactly what the same sealed program wrote under Mollusk in V46D3.
        stored = data_of(a['pool']); reference = (c2 / f'{i}-{name}.pool.bin').read_bytes()
        assert a['pool']['owner'] == app58 and a['pool']['lamports'] == rent[P_LEN] and len(stored) == P_LEN and stored[:P_SLOT] == reference[:P_SLOT], f'{name}: pool state'
        # The checkpoint on the ledger is the one the sealed statement proves: next key commitment, nonce, ciphertext.
        assert stored[P_KEY:P_NONCE] == field(26) and stored[P_NONCE:P_CIPHER] == field(24) and stored[P_CIPHER:P_SLOT] == w[256 + 27 * 32:256 + 34 * 32], f'{name}: checkpoint'
        assert int.from_bytes(stored[P_SLOT:], 'little') == record['slot'], f'{name}: the checkpoint records the slot of its operation'
        for r_ in range(2): assert data_of(a[f'position{r_}']) == (c2 / f'{i}-{name}.position{r_}.bin').read_bytes(), f'{name}: position {r_}'
        created = b[f'position{("founder", "trader").index(who)}'] is None
        for j in range(ni):
            x = a[f'record-{i}-{j}']; ref = records[(str(i), str(j))]
            assert b[f'record-{i}-{j}'] is None and x['owner'] == spp58 and x['lamports'] == rent[11] and data_of(x).hex() == ref[6] and b58d(x['pubkey']).hex() == ref[3], f'{name}: nullifier record {j}'
        staged = gate.stage_name(who, payload)
        assert b[staged] is not None and a[staged] is None and a['tree']['lamports'] - b['tree']['lamports'] == TREE_FEE - ni * rent[11], f'{name}: stage and tree'
        paid = record['fee'] + TREE_FEE + (rent[P_LEN] if i == 0 else 0) + (rent[80] if created else 0) - rent[4212]
        assert b[who]['lamports'] - a[who]['lamports'] == paid, f'{name}: actor lamports'
        only_changed(name, b, a, {who, 'pool', f'position{("founder", "trader").index(who)}', 'tree', staged} | {f'record-{i}-{j}' for j in range(ni)})
        (gate.c / f'ledger-state/tree.{i}-{name}.bin').write_bytes(raw['tree']); (gate.c / f'ledger-state/pool.{i}-{name}.bin').write_bytes(stored)
        print(f'GHOST V46D4 LEDGER EXECUTED {name} slot={record["slot"]} window={S}..{S + 32} version={i + 1} nullifier_records={ni} cu={record["compute_units"]}', flush=True)
        gate.holders(i, f'{i}-{name}')
        gate.recover_start(f'{i}-{name}', record['slot'])
        # ---- after it ----
        if variant: gate.cancel(variant[0], who, variant[1])
        if name == 'bootstrap':
            refused('unknown_instruction_11', [unknown(11)], who, 7100)
            # The trader stages the founder's bootstrap: the statement names the founder.
            own_stage_refusal('bootstrap_by_wrong_actor', 0, 'trader', payload, 7103, as_actor(0, 'trader'))
        if name == 'founder_exit':
            # The reserve notes cannot be spent by going to the shielded pool directly, even with the valid sealed proof.
            for label, file, code in (('direct_spend_pool_unsigned', 'direct-unsigned', 7009), ('direct_spend_actor_as_owner', 'direct-actor', 7008)):
                r = refused(label, [read_ix(gate.g / 'ix', file)], 'trader', code)
                assert any(f'Program {spp58} failed' in l for l in r['logs']) and not any(app58 in l for l in r['logs']), f'{label}: refused by the shielded pool itself'
        if name == 'buy': own_stage_refusal('replay_buy', i, who, payload, 7105)
        if name == 'sell':
            # Liveness: a complete stage that expires is refused and its rent returns; the same payload is staged again
            # later, at the same address, and settles in its window.
            nxt = gate.payload[i + 1]; owner = ACTOR[i + 1]; expiry = gate.stage('founder_exit_stage_expired', owner, nxt, life=12)
            gate.wait_slot(expiry + 1, 'the stage to expire')
            late = refused('founder_exit_stage_expired', [gate.execute(i + 1)], owner, 7124)
            assert late['slot'] > expiry and late['slot'] < start(i + 1), 'the expired stage was refused before its operation\'s window'
            gate.cancel('founder_exit_stage_expired', owner, nxt)
    # ---- the pool is closed ----
    own_stage_refusal('add_on_closed_pool', 1, 'trader', gate.payload[1], 7104)
    close = lambda r, signer: (APP, [(gate.pool, False, False), (b58d(gate.keys[signer]), True, True), (b58d(gate.keys[f'position{r}']), False, True)], bytes([12]))
    refused('close_position0_by_other_actor', [close(0, 'trader')], 'trader', 7127)
    for r_, who in enumerate(('founder', 'trader')):
        record, b, a, _ = gate.submit(f'close_position{r_}', [close(r_, who)], who)
        assert a[f'position{r_}'] is None and a[who]['lamports'] - b[who]['lamports'] == rent[80] - record['fee']; only_changed('close', b, a, {who, f'position{r_}'})
    final = gate.state['last_after']
    assert int.from_bytes(data_of(final['pool'])[232:240], 'little') == 7 and int.from_bytes(data_of(final['pool'])[240:248], 'little') == 0
    # The closed pool is recovered too: no reserve notes are left, and the fees it earned can still be read.
    print('GHOST V46D4 waiting for the last operation to be finalized and recovered', flush=True)
    result, report = gate.recover_join([])
    assert (result['version'], result['share_supply'], result['reserves'][:3]) == (7, 0, [0, 0, 0]), 'recovered closed pool'
    print(f'GHOST V46D4 RECOVERY JOINED after the last operation: state version=7 read at finalized slot {report["accounts_read_at_finalized_slot"]} (ledger finalized to {report["ledger_finalized_at_the_join"]} at the join); the pool is closed and has no reserve notes', flush=True)
    # What the tool read at finalized commitment is, for every state, what this driver read when the operation confirmed.
    for i, name in enumerate(NAMES):
        for kind in ('pool', 'tree'):
            assert (gate.c / f'recovery/{i}-{name}/{kind}-account.bin').read_bytes() == (gate.c / f'ledger-state/{kind}.{i}-{name}.bin').read_bytes(), f'{name}: the {kind} account the recovery tool read'
    print('GHOST V46D4 RECOVERY READS MATCHED THE DRIVER states=7 accounts=14', flush=True)
    print(f'GHOST V46D4 SIGNED LIFECYCLE COMPLETE operations=7 pool_version=7 shares=0 transactions={len(gate.state["steps"])}')

def cmd_finalize(gate):
    steps = gate.state['steps']; last = max(s['slot'] for s in steps); deadline = time.time() + 600
    print(f'GHOST V46D4 waiting for slot {last} to be finalized', flush=True)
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
    print(f'GHOST V46D4 FINALIZED LEDGER MATCHED transactions={len(steps)} fees={fees}')

if __name__ == '__main__':
    gate = Gate(sys.argv[1]); command = sys.argv[2]
    {'accounts': cmd_accounts, 'ready': cmd_ready, 'fund': cmd_fund, 'lifecycle': cmd_lifecycle, 'finalize': cmd_finalize}[command](gate, *sys.argv[3:])
V46D4_DRIVER_PY
cat > "$C/recover.py" <<'V46D4_RECOVER_PY'
"""V46D4 recovery tool: rebuilds everything the next pool operation needs from the pool's side, starting with a pool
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

Usage: recover.py <candidate> <rpc url> <label> <slot that must be finalized first>
Standard library only.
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
    def with_transaction(change):
        """The source's history with its latest transaction altered by `change`, read again from the transactions."""
        slot, signature, tx = covered[-1]; tx = json.loads(json.dumps(tx)); change(tx)
        return attempt(lambda: recover(pool_account, tree_account, held, runs(leaf_runs(covered[:-1] + [(slot, signature, tx)], context))))[0]
    def one_more(slot, err):
        """The source's history and one more transaction at `slot`, ending with `err`: a copy of the latest one (its
        own leaves are exact repeats) to which a deposit of the shielded pool is added that claims the next leaf."""
        tx = json.loads(json.dumps(covered[-1][2])); tx['slot'] = slot; tx['meta']['err'] = err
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
        """Changes the latest transaction right after the event of its shielded pool instruction: `make` gets that
        event's inner instruction and returns the one to insert."""
        def change(tx):
            keys = tx['transaction']['message']['accountKeys']
            for g in tx['meta']['innerInstructions']:
                for at, ix in enumerate(g['instructions']):
                    if keys[ix['programIdIndex']] == b58e(SPP) and b58d(ix['data'])[:1] == bytes([EMIT_EVENT]): g['instructions'].insert(at + 1, make(dict(ix))); return
            raise AssertionError('no event in the latest transaction')
        return change
    def in_the_shielded_pool(tag, change):
        """Changes, in the latest transaction, the data of the shielded pool's inner instruction with this tag."""
        def go(tx):
            keys = tx['transaction']['message']['accountKeys']
            for g in tx['meta']['innerInstructions']:
                for ix in g['instructions']:
                    d = b58d(ix['data'])
                    if keys[ix['programIdIndex']] == b58e(SPP) and d[:1] == bytes([tag]): ix['data'] = b58e(change(d)); return
            raise AssertionError('no such instruction in the latest transaction')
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
    print(f'GHOST V46D4 RECOVERED {label} version={result["version"]} finalized_slot={context} key_steps={result["key_steps"]} leaves={result["leaves"]} root_index={result["root_index"]} reserve_notes={len(result["reserve_notes"])} '
          f'transactions_read={len(good)} faults_same_result={same} faults_refused={refused}')
    for h in holders[1:]:
        read = f'{h.get("transactions_read_after_the_journal", 0)}+{h.get("transactions_read_in_full", 0)}'
        print(f'GHOST V46D4 HOLDER {h["holder"]} {h["outcome"].upper()} {label} key_version_held={h["key_version_held"]} journal={h["journal"].replace(" ", "_")} transactions_read={read}')

if __name__ == '__main__': main()
V46D4_RECOVER_PY
cat > "$C/check.py" <<'V46D4_CHECK_PY'
"""V46D4 separate reconciliation of the signed ledger run of revision 3 and of the recovery rehearsal. Shares no
code with the driver, the recovery tool, the Rust test or the program.

Ledger. It reads the signed transaction bytes, the ledger's transaction records and the account snapshots taken
around every transaction. It holds its own script of the run: which transactions, in which order, each with the
instruction it must carry and the error it must end with. It verifies every signature itself, decodes every
message, derives every program address, and checks each transaction's effect: what a refused transaction left
untouched, what an accepted one changed, the slots against the sealed windows, the lamports to the unit.

Checkpoint. With its own Poseidon it recomputes the pool key schedule, decrypts the checkpoint in every pool account
the ledger held, and accepts it only if it opens the stored state hash and both reserve commitments and equals its
own recomputation of the oracle lifecycle.

Recovery. For every state it compares what the recovery tool wrote with the driver's own snapshot of that state
and with its own decryption: the key, the reserves, the salt, both reserve notes, their nullifiers and leaf
positions. It hashes the tool's leaves to the root in the ledger's tree account and climbs both Merkle paths
itself. It holds its own table of what each fault of the rehearsal must lead to, and with which reason; and its
own table of the holders: who existed at each state, which key each held, what its journal was after what the
driver did to it, and how much it read from the ledger.

Observer. Everything a pool operation put on the ledger -- transaction bytes, logs, account data -- is searched for
the values the checkpoint hides. The deposits of this lifecycle are public by design and are reported separately.

It cannot re-run a program or the ledger, and it does not verify a proof: the two programs did that on the ledger.
"""
import base64, hashlib, json, re, sys
from pathlib import Path

c = Path(sys.argv[1]); e = c / 'evidence'; fx = c / 'fixtures'; c2 = c / 'mollusk-v46d3'; rv = c / 'recovery'
sha = lambda b: hashlib.sha256(b).hexdigest(); digest_of = lambda b: hashlib.sha256(b).digest(); num = lambda b: int.from_bytes(b, 'little')
NAMES = ['bootstrap', 'add', 'remove', 'buy', 'sell', 'founder_exit', 'trader_exit']
WHO = [0, 1, 1, 1, 1, 0, 1]; INPUTS = [2, 4, 2, 3, 3, 2, 2]; OWNERS = [1, 2, 1, 2, 2, 1, 1]; WALLET = ['founder', 'trader']
APP = bytes([80]) * 32; BASE = bytes([66]) * 32; SYSTEM = bytes(32); WIRE = 1344
POOL_SEED = b'ghost-v46d-private-pool'; POS_SEED = b'ghost-v46d-position'; ST_SEED = b'ghost-v46d-stage'
DEPOSITS = [(0, 0, 7_000_000_011), (0, 1, 4_000_000_007), (0, 0, 12_999_999_989), (0, 1, 10_999_999_993), (1, 0, 1_750_000_003), (1, 1, 1_000_000_002),
            (1, 0, 350_000_003), (1, 1, 123_456_789), (1, 0, 17_899_999_994), (1, 1, 13_876_543_209)]
FEE = 5000; TREE_FEE = 5000; CHUNK = 640; SPP_DEPOSIT = 15; SPP_TRANSACT = 16; SPP_EXPIRY = 1_900_000_000
rent = lambda size: (128 + size) * 6960
window = lambda i: (140 + 40 * i, 172 + 40 * i)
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
P_KEY, P_NONCE, P_CIPHER, P_SLOT, P_LEN = 344, 376, 408, 632, 640
def decrypt(account, k): return [(int.from_bytes(account[P_CIPHER + 32 * i:P_CIPHER + 32 * i + 32], 'little') - pad(k, int.from_bytes(account[P_NONCE:P_CIPHER], 'little'), i)) % R for i in range(7)]
def opens(account, m, pool_address):
    """True if the decrypted elements reproduce the state hash the account stores and, for an open pool, both reserve anchors."""
    n = lambda a, b: int.from_bytes(account[a:b], 'little'); supply = n(240, 248)
    if any(x >= 2**64 for x in m[:4]) or m[1] + m[2] >= 2**64: return False
    if state_hash([n(8 + 32 * i, 40 + 32 * i) for i in range(7)], m[:4], supply, n(232, 240), m[4], n(P_KEY, P_NONCE)) != n(248, 280): return False
    if supply == 0: return m[5] == m[6] == 0 and m[:3] == [0, 0, 0] and account[280:344] == bytes(64)
    return reserve_note(pool_address, BASE, m[0], m[5])[0] == n(280, 312) and reserve_note(pool_address, SYSTEM, m[1] + m[2], m[6])[0] == n(312, 344)

SPP = un58('ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW'); BUDGET = un58('ComputeBudget111111111111111111111111111111'); TOKEN = un58('TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA')
wallet = [public(bytes([131]) * 32), public(bytes([132]) * 32)]
pool = pda([POOL_SEED, BASE, b'\0'], APP); positions = [pda([POS_SEED, pool, w], APP) for w in wallet]; tree = pda([b'tree', bytes(2)], SPP)
assert (fx / 'roles.bin').read_bytes() == pool + wallet[0] + wallet[1] + APP, 'the wallets and pool address V46D2 sealed'

# ----- what V46D2 sealed: statements, payloads, nullifiers, the pool keys -----
sealed = [dict(x.split('=') for x in line.split(' ')[1:]) for line in (fx / 'operations.txt').read_text().splitlines()]
assert [line.split(' ')[0] for line in (fx / 'operations.txt').read_text().splitlines()] == NAMES
nulls = [[bytes.fromhex(x) for x in s['nullifiers'].split(',')] for s in sealed]; assert [len(n) for n in nulls] == INPUTS
records = [[pda([b'nullifier', tree, n], SPP) for n in ns] for ns in nulls]
spp_data = [(fx / f'{n}.spp.bin').read_bytes() for n in NAMES]
payloads = [b'\x02' + (fx / f'{n}.instruction.bin').read_bytes() + spp_data[i] for i, n in enumerate(NAMES)]
statements = [[(fx / f'{n}.public.le').read_bytes()[j:j + 32] for j in range(0, 1088, 32)] for n in NAMES]
for i, n in enumerate(NAMES):
    st = statements[i]; assert len((fx / f'{n}.public.le').read_bytes()) == 1088 and len(payloads[i]) > 1 + WIRE and payloads[i][257:1 + WIRE] == b''.join(st), f'{n}: the staged statement is the sealed one'
    assert (num(st[16]), num(st[17]), num(st[18])) == (i, *window(i)) and st[9][:16] + st[10][:16] == wallet[WHO[i]] and st[0][:16] + st[1][:16] == pool and st[4][:16] + st[5][:16] == APP and st[2][:16] + st[3][:16] == BASE and num(st[6]) == 300, f'{n}: sealed statement'
stage_of = lambda role, payload: pda([ST_SEED, pool, wallet[role], digest_of(payload)], APP)
assert len({k for ks in records for k in ks}) == 18, 'eighteen distinct nullifier records'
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
    assert row[4:8] == oracle_rows[i] and row[11] == supply_after[i] and row[9] == shares_after[i][WHO[i]] and row[19:] == [num(statements[i][15]), i, *window(i)], f'{NAMES[i]}: sealed economics differ from the oracle recomputed here'
    assert (num(statements[i][12]), num(statements[i][14])) == (shares_after[i][WHO[i]], supply_after[i]), f'{NAMES[i]}: statement shares and supply against the oracle'
# The operations consume exactly these deposits. Nothing is withdrawn in this run.
assert (DEPOSITS[1][2], DEPOSITS[0][2]) == STEPS[0][2:] and (DEPOSITS[5][2], DEPOSITS[4][2]) == (oracle_rows[1][0] - oracle_rows[0][0], oracle_rows[1][1] - oracle_rows[0][1]) and DEPOSITS[6][2] == STEPS[3][2] and DEPOSITS[7][2] == STEPS[4][2]
# What the checkpoint is meant to hide, as numbers: the reserves after each operation and every amount an operation moved.
MOVED = [sorted(({abs(a - b) for a, b in zip(row, oracle_rows[i - 1] if i else [0, 0, 0, 0])} | ({STEPS[i][2]} if STEPS[i][0] in ('buy', 'sell') else set()) | set(payout.get(i, (0, 0, 0))[1:])) - {0}) for i, row in enumerate(oracle_rows)]

# ----- this checker's script of the run -----
assert num(payloads[3][1 + WIRE:9 + WIRE]) == SPP_EXPIRY, 'the first field of the transact data is its expiry'
tampered = payloads[2][:201] + bytes([payloads[2][201] ^ 1]) + payloads[2][202:]
later = payloads[3][:1 + WIRE] + (SPP_EXPIRY + 1).to_bytes(8, 'little') + payloads[3][9 + WIRE:]
VARIANT = {'remove': ('remove_tampered_proof', tampered, 7108), 'buy': ('buy_expiry_changed', later, 7008)}
STAGED = {n: (WHO[i], payloads[i]) for i, n in enumerate(NAMES)}   # stage label -> (wallet that stages, payload)
STAGED.update({'remove_tampered_proof': (1, tampered), 'buy_expiry_changed': (1, later), 'bootstrap_by_wrong_actor': (1, payloads[0]), 'replay_buy': (1, payloads[3]),
               'founder_exit_stage_expired': (0, payloads[5]), 'add_on_closed_pool': (1, payloads[1])})
staging = lambda label: [f'{label}-begin'] + [f'{label}-write{n}' for n in range(-(-len(STAGED[label][1]) // CHUNK))]
SCRIPT = [f'deposit-{k}' for k in range(10)]; REFUSED = {}
for i, n in enumerate(NAMES):
    v = VARIANT.get(n)
    if v: SCRIPT += staging(v[0]); REFUSED[v[0]] = (1, v[2])
    SCRIPT += staging(n) + [f'{n}_before_window'] + ([v[0]] if v else []); REFUSED[f'{n}_before_window'] = (1, 7106)
    if n == 'add': SCRIPT += ['add_without_actor_signature', 'add_extra_account', 'add_foreign_nullifier_record']; REFUSED.update({'add_without_actor_signature': (1, 7121), 'add_extra_account': (1, 7112), 'add_foreign_nullifier_record': (1, 7046)})
    SCRIPT += [f'{n}_rollback', n] + ([f'{v[0]}-cancel'] if v else []); REFUSED[f'{n}_rollback'] = (2, 7100)
    if n == 'bootstrap': SCRIPT += ['unknown_instruction_11'] + staging('bootstrap_by_wrong_actor') + ['bootstrap_by_wrong_actor', 'bootstrap_by_wrong_actor-cancel']; REFUSED.update({'unknown_instruction_11': (1, 7100), 'bootstrap_by_wrong_actor': (1, 7103)})
    if n == 'buy': SCRIPT += staging('replay_buy') + ['replay_buy', 'replay_buy-cancel']; REFUSED['replay_buy'] = (1, 7105)
    if n == 'sell': SCRIPT += staging('founder_exit_stage_expired') + ['founder_exit_stage_expired', 'founder_exit_stage_expired-cancel']; REFUSED['founder_exit_stage_expired'] = (1, 7124)
    if n == 'founder_exit': SCRIPT += ['direct_spend_pool_unsigned', 'direct_spend_actor_as_owner']; REFUSED.update({'direct_spend_pool_unsigned': (1, 7009), 'direct_spend_actor_as_owner': (1, 7008)})
SCRIPT += staging('add_on_closed_pool') + ['add_on_closed_pool', 'add_on_closed_pool-cancel', 'close_position0_by_other_actor', 'close_position0', 'close_position1']
REFUSED.update({'add_on_closed_pool': (1, 7104), 'close_position0_by_other_actor': (1, 7127)})
N = len(SCRIPT); assert N == len(set(SCRIPT)) == 117 and len(REFUSED) == 27 and set(REFUSED) < set(SCRIPT)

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
START = ['founder', 'trader', 'tree', 'sol_vault', 'cpi_authority', 'spl_vault', 'mint', 'founder_token', 'trader_token']
assert sorted(n for n, v in genesis.items() if v is not None) == sorted(START), 'starting accounts'
ATA = un58('ATokenGPvbdGVxr1b2hvZbsiqW5xWH25efTNsLJA8knL')
key_of = {'founder': wallet[0], 'trader': wallet[1], 'tree': tree, 'mint': BASE, 'sol_vault': pda([b'sol_interface', b'\0'], SPP), 'cpi_authority': pda([b'cpi_authority'], SPP), 'spl_vault': pda([b'spl_asset_vault', BASE], SPP),
          'founder_token': pda([wallet[0], TOKEN, BASE], ATA), 'trader_token': pda([wallet[1], TOKEN, BASE], ATA), 'pool': pool, 'position0': positions[0], 'position1': positions[1]}
key_of.update({f'record-{i}-{j}': k for i, ks in enumerate(records) for j, k in enumerate(ks)})
assert len(set(key_of.values())) == len(key_of) == 30
raw = lambda row: b'' if row is None else base64.b64decode(row['data'])
tok = lambda row: num(raw(row)[64:72])
for n in START: assert genesis[n]['owner'] == b58({'founder': SYSTEM, 'trader': SYSTEM, 'sol_vault': SYSTEM, 'cpi_authority': SYSTEM, 'tree': SPP}.get(n, TOKEN)) and not genesis[n]['executable'], f'{n}: owner at genesis'
assert genesis['founder']['lamports'] == genesis['trader']['lamports'] == 100_000_000_000 and genesis['sol_vault']['lamports'] == rent(0) and (genesis['sol_vault']['space'], genesis['tree']['space']) == (0, 40080)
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
previous = genesis; fees = [0, 0]; log = []; seen = set(); name_of = {}
for s, fin in zip(steps, final_list['transactions']):
    tag = f'{s["number"]:03d}-{s["label"]}'; tx = base64.b64decode(s['raw_base64']); sigs, msg, signers, ixs = decode(tx)
    assert len(tx) == s['bytes'] <= 1232 and sha(msg) == s['message_sha256'] and b58(sigs[0]) == s['signature'] == fin['signature'] and fin['label'] == s['label'] and s['signature'] not in seen, f'{tag}: bytes and signature'
    seen.add(s['signature'])
    assert all(verify(k, msg, g) for k, g in zip(signers, sigs)), f'{tag}: a signature does not verify'
    assert set(signers) <= set(wallet) and signers[0] == key_of[s['fee_payer']] and s['fee_payer'] in WALLET, f'{tag}: signers'
    assert ixs[0] == (BUDGET, [], bytes([2]) + (1_400_000).to_bytes(4, 'little')) and all(p in (APP, SPP) for p, _, _ in ixs[1:]) and len(ixs) in (2, 3), f'{tag}: instructions'
    assert all(not signed for p, m, _ in ixs for k, signed, _ in m if k not in wallet), f'{tag}: an address without a key is marked as a signer'
    want = None if s['label'] not in REFUSED else {'InstructionError': [REFUSED[s['label']][0], {'Custom': REFUSED[s['label']][1]}]}
    assert s['err'] == s['status_err'] == fin['err'] == want and (s['slot'], s['fee']) == (fin['slot'], fin['fee']) and s['fee'] == FEE * len(sigs) and 0 < s['compute_units'] <= 1_400_000, f'{tag}: ledger record'
    b = json.loads((e / f'snapshots/{tag}.before.json').read_text()); a = json.loads((e / f'snapshots/{tag}.after.json').read_text())
    assert b['commitment'] == a['commitment'] == 'confirmed' and b['slot'] <= s['slot'] <= a['slot'], f'{tag}: snapshot slots'
    b, a = rows(b['accounts'], tag), rows(a['accounts'], tag); live = lambda x: {k: v for k, v in x.items() if v is not None}
    assert live(b) == live(previous) and set(b) == set(a) and set(previous) <= set(b), f'{tag}: state changed between transactions'
    payer = s['fee_payer']; fees[WALLET.index(payer)] += s['fee']; changed = {n for n in b if b[n] != a[n]}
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
def cpi(t, i, keys):
    """The program handed the shielded pool exactly the sealed transact data, on the accounts between actor and stage."""
    calls = [x for x in t['inner'] if x['program'] == b58(SPP) and x['stack_height'] == 2]
    assert len(calls) == 1 and calls[0]['outer_index'] == 1 and calls[0]['data_sha256'] == sha(bytes([SPP_TRANSACT]) + spp_data[i]) and calls[0]['accounts'] == [b58(k) for k in keys[2:-1]], f'{t["tag"]}: shielded pool CPI'
    assert said(t, 'GHOST_V46D_APPLICATION_PROOF_ACCEPTED') and said(t, 'GHOST_V46D_CPI_ENTER') and said(t, 'GHOST_V46D_CPI_RETURNED') and said(t, f'Program {b58(SPP)} success'), f'{t["tag"]}: program log'

# ----- one pass, in ledger order -----
open_stages = {}; queue = 0; pool_bytes = None; opened = []; hidden = []; shares = [None, None]; deposit_slots = []; op_slots = []; summary = []; cost = [0, 0]; out = [[0, 0], [0, 0]]; closed = 0
for position, t in enumerate(log):
    label = t['label']; w = t['payer']; role = WALLET.index(w); m = re.fullmatch(r'(\w+?)-(begin|write(\d+)|cancel)', label) if not label.startswith('deposit-') else None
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
    elif label in NAMES or label.endswith(('_rollback', '_before_window')):
        name = label.rsplit('_', 2)[0] if label.endswith('_before_window') else label.rsplit('_', 1)[0] if label.endswith('_rollback') else label
        i = NAMES.index(name); S, E = window(i); st = statements[i]; keys = execute_keys(i); sn = name_of[keys[-1]]
        assert role == WHO[i] and t['signers'] == [wallet[role]] and open_stages[sn][0] == name, f'{label}: actor and stage'
        expiry = executes(t, i)
        if label.endswith('_before_window'):
            # Complete on the ledger and identical to the instruction that later settles; refused only because of the slot.
            assert len(t['ixs']) == 1 and t['slot'] < S and t['slot'] <= expiry and t['ixs'] == by[name]['ixs'] and not said(t, 'GHOST_V46D_'), f'{label}: before the window'
            continue
        assert S <= t['slot'] <= E and t['slot'] <= expiry, f'{label}: slot {t["slot"]} is outside the sealed window {S}..{E}'
        cpi(t, i, keys); assert said(t, f'GHOST_V46D_CHECKPOINT_WRITTEN version={i + 1} supply={supply_after[i]}') and said(t, f'GHOST_V46D_RENT_REFUNDED {rent(4212)}'), f'{label}: program log'
        if label.endswith('_rollback'):
            # The whole operation ran, the second instruction failed, and nothing was kept (checked above: fee only).
            assert t['ixs'][1:] == [(APP, [], bytes([0]))] and log[position + 1]['label'] == name and log[position + 1]['ixs'] == t['ixs'][:1], f'{label}: rollback twin'
            continue
        assert len(t['ixs']) == 1 and open_stages.pop(sn)[0] == name and t['a'][sn] is None, f'{name}: the stage is closed by its execution'
        # Pool state: the sealed statement's successor, reached from its predecessor; the bytes Mollusk produced in V46D3.
        p = raw(t['a']['pool']); reference = (c2 / f'{i}-{name}.pool.bin').read_bytes()
        assert t['a']['pool']['owner'] == b58(APP) and t['a']['pool']['lamports'] == rent(P_LEN) and len(p) == P_LEN and p[:P_SLOT] == reference[:P_SLOT], f'{name}: pool differs from V46D3 before the slot'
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
        ledger_tree = (c / f'ledger-state/tree.{i}-{name}.bin').read_bytes(); mollusk_tree = (c2 / f'{i}-{name}.tree.bin').read_bytes()
        assert sha(ledger_tree) == t['a']['tree']['sha256'] and ledger_tree[:120] + ledger_tree[128:] == mollusk_tree[:120] + mollusk_tree[128:] and num(ledger_tree[120:128]) == t['slot'], f'{name}: ledger tree differs from the Mollusk reference beyond the slot of its last append'
        op_slots.append(t['slot']); summary.append({'name': name, 'wallet': w, 'slot': t['slot'], 'window': [S, E], 'version': i + 1, 'share_supply': supply_after[i], 'compute_units': t['cu'], 'rollback_slot': log[position - 1]['slot'], 'refused_before_window_at_slot': by[f'{name}_before_window']['slot']})
    elif label in ('remove_tampered_proof', 'buy_expiry_changed'):
        i = NAMES.index(label.split('_')[0]); S, E = window(i); payload = STAGED[label][1]; assert payload != payloads[i] and len(payload) == len(payloads[i])
        executes(t, i, payload=payload); assert S <= t['slot'] <= E and len(t['ixs']) == 1 and shares[role] is not None, f'{label}: refused inside the window of the operation it imitates'
        if label == 'remove_tampered_proof': assert payload[257:] == payloads[i][257:] and not said(t, 'GHOST_V46D_APPLICATION_PROOF_ACCEPTED') and not said(t, b58(SPP)), 'a changed application proof is refused before the shielded pool is called'
        else: assert payload[:1 + WIRE] == payloads[i][:1 + WIRE] and said(t, 'GHOST_V46D_APPLICATION_PROOF_ACCEPTED') and said(t, 'GHOST_V46D_CPI_ENTER') and not said(t, 'GHOST_V46D_CPI_RETURNED') and failed(t, SPP, 7008), 'a changed expiry is refused by the shielded pool'
    elif label in ('add_without_actor_signature', 'add_extra_account', 'add_foreign_nullifier_record'):
        good = execute_keys(1); S, E = window(1); assert S <= t['slot'] <= E and len(t['ixs']) == 1 and t['ixs'][0][2] == by['add']['ixs'][0][2], f'{label}: the data of the real add, inside its window'
        if label == 'add_without_actor_signature': executes(t, 1, signers=set()); assert t['signers'] == [wallet[0]] and wallet[1] not in t['signers'] and not said(t, 'GHOST_V46D_'), 'the actor did not sign'
        elif label == 'add_extra_account': executes(t, 1, keys=good[:-1] + [key_of['sol_vault'], good[-1]], readonly={key_of['sol_vault']}); assert t['signers'] == [wallet[1]] and said(t, 'GHOST_V46D_APPLICATION_PROOF_ACCEPTED') and not said(t, 'GHOST_V46D_CPI_ENTER')
        else:
            foreign = t['ixs'][0][1][7][0]; assert foreign not in name_of, 'the foreign record address is none of ours'
            executes(t, 1, keys=good[:7] + [foreign] + good[8:]); assert t['signers'] == [wallet[1]] and said(t, 'GHOST_V46D_CPI_ENTER') and not said(t, 'GHOST_V46D_CPI_RETURNED') and failed(t, SPP, 7046), 'the shielded pool refuses a record address that is not the nullifier\'s'
    elif label == 'unknown_instruction_11': assert t['ixs'] == [(APP, [], bytes([11]))] and pool_bytes is not None
    elif label == 'bootstrap_by_wrong_actor':
        keys = [pool, positions[1], wallet[1], tree, SPP, SYSTEM, tree] + records[0] + [wallet[1], stage_of(1, payloads[0])]
        executes(t, 0, role=1, keys=keys); assert role == 1 and t['signers'] == [wallet[1]] and window(0)[0] <= t['slot'] <= window(0)[1] and not said(t, 'GHOST_V46D_'), 'the statement names the founder'
    elif label == 'replay_buy': executes(t, 3); assert t['ixs'] == by['buy']['ixs'] and by['buy']['slot'] < t['slot'] <= window(3)[1] and num(pool_bytes[232:240]) == 4 and not said(t, 'GHOST_V46D_'), 'the settled operation cannot run twice'
    elif label == 'founder_exit_stage_expired':
        # Complete and correct, but past the slot it was opened for: refused, cancelled, and staged again later.
        expiry = executes(t, 5); assert t['ixs'] == by['founder_exit']['ixs'] and expiry < t['slot'] < window(5)[0] and expiry == open_stages[name_of[stage_of(0, payloads[5])]][1] and not said(t, 'GHOST_V46D_'), 'the stage had expired'
        assert log[position + 1]['label'] == label + '-cancel' and SCRIPT.index('founder_exit-begin') > position, 'the expired stage is cancelled and the payload staged again'
    elif label in ('direct_spend_pool_unsigned', 'direct_spend_actor_as_owner'):
        # The instruction the program sends by CPI for trader_exit, sent to the shielded pool without the program.
        (prog, metas, data), = t['ixs']; inner_keys = execute_keys(6)[2:-1]; assert inner_keys[-1] == pool and inner_keys[0] == wallet[1]
        want_keys = inner_keys if label == 'direct_spend_pool_unsigned' else inner_keys[:-1] + [wallet[1]]
        assert prog == SPP and data == bytes([SPP_TRANSACT]) + spp_data[6] and [x[0] for x in metas] == want_keys and t['signers'] == [wallet[1]] and failed(t, SPP, REFUSED[label][1]) and not said(t, b58(APP)), f'{label}: refused by the shielded pool itself'
        assert by['founder_exit']['slot'] < t['slot'] < by['trader_exit']['slot'] and num(pool_bytes[232:240]) == 6, 'the reserve notes existed and were unspent'
    elif label == 'add_on_closed_pool': executes(t, 1); assert t['ixs'] == by['add']['ixs'] and num(pool_bytes[240:248]) == 0 and num(pool_bytes[232:240]) == 7 and not said(t, 'GHOST_V46D_'), 'a closed pool accepts nothing'
    elif label in ('close_position0_by_other_actor', 'close_position0', 'close_position1'):
        r_ = int(label[14]); (prog, metas, data), = t['ixs']; assert (prog, data) == (APP, bytes([12])) and [x[0] for x in metas] == [pool, wallet[role], positions[r_]] and t['signers'] == [wallet[role]] and num(pool_bytes[240:248]) == 0, f'{label}: instruction'
        flags(t, metas, {wallet[role]}, {pool})
        if label.endswith('other_actor'): assert role != r_, 'another wallet tries to close the position'
        else: assert role == r_ and shares[r_] == 0 and t['a'][f'position{r_}'] is None and moved(t, w) == rent(80) - t['fee'], f'{label}: rent returned to the owner'; only(t, w, f'position{r_}'); closed += 1
    else: raise AssertionError(f'{label}: not in the script')
assert not open_stages and queue == 18 and closed == 2 and len(op_slots) == 7 and len(deposit_slots) == 10 and len(opened) == 7, 'stages, records, positions and operations at the end'
# Who refused: the shielded pool itself in four cases, the program in all others.
BY_SPP = ['add_foreign_nullifier_record', 'buy_expiry_changed', 'direct_spend_pool_unsigned', 'direct_spend_actor_as_owner']
for label, (index, code) in REFUSED.items():
    assert failed(by[label], SPP, code) == (label in BY_SPP) and (label in BY_SPP[2:]) != failed(by[label], APP, code), f'{label}: the refusing program'
slots = deposit_slots + op_slots
assert slots == sorted(set(slots)) and deposit_slots[-1] < window(0)[0] and [t['slot'] for t in log] == sorted(t['slot'] for t in log), 'every tree append in its own slot, deposits before the first window'
assert (num(pool_bytes[232:240]), num(pool_bytes[240:248]), pool_bytes[280:344]) == (7, 0, bytes(64)) and raw(end['pool']) == pool_bytes, 'the pool is closed at version 7'
funded_tree = (c / 'ledger-state/tree.funded.bin').read_bytes(); ref = (fx / 'funded.tree.bin').read_bytes()
assert funded_tree[:120] + funded_tree[128:] == ref[:120] + ref[128:] and num(funded_tree[120:128]) == deposit_slots[-1] and sha(funded_tree) == by['deposit-9']['a']['tree']['sha256'], 'funded tree'
final_tree = (c / 'ledger-state/tree.final.bin').read_bytes(); ref = (c / 'reference/tree.final.bin').read_bytes()
assert final_tree[:120] + final_tree[128:] == ref[:120] + ref[128:] and num(final_tree[120:128]) == op_slots[-1] and sha(final_tree) == end['tree']['sha256'] and len(final_tree) == 40080, 'final tree'

# ----- what is where at the end -----
# Nothing is withdrawn in this run. Every unit the two wallets deposited is still in the shielded pool's custody; the
# pool is closed and holds no reserve, so all of it belongs to the wallets as notes: by the oracle, the founder's
# notes are worth 15,000,000,000 + flow tokens and 20,000,000,000 + flow lamports, and so are the trader's.
for role, w in enumerate(WALLET):
    assert tok(end[w + '_token']) == 0 and end[w]['lamports'] == 100_000_000_000 - 20_000_000_000 - fees[role] - cost[role], f'{w}: tokens, and lamports after fees and rent'
assert end['sol_vault']['lamports'] == rent(0) + 40_000_000_000 and tok(end['spl_vault']) == 30_000_000_000 and end['mint'] == genesis['mint'] and end['cpi_authority'] == genesis['cpi_authority'], 'custody holds every deposit'
assert opened[6]['plain'][:3] == [0, 0, 0] and sum(15_000_000_000 + flow[r_][0] for r_ in range(2)) == 30_000_000_000 and sum(20_000_000_000 + flow[r_][1] for r_ in range(2)) == 40_000_000_000, 'the closed pool holds nothing; custody is the two wallets\' notes'
assert end['position0'] is None and end['position1'] is None and all(v is None for n, v in end.items() if n.startswith('stage-')) and sum(1 for n in end if 'record-' in n and end[n] is not None) == 18, 'positions and stages closed, eighteen nullifier records'
total = lambda rows_: sum(v['lamports'] for v in rows_.values() if v is not None)
assert total(genesis) - total(end) == sum(fees) == final_list['total_fees'] == FEE * N, 'lamports are conserved after signature fees'
assert end['tree']['lamports'] - genesis['tree']['lamports'] == 7 * TREE_FEE - 18 * rent(11) and end['pool']['lamports'] == rent(P_LEN), 'tree fees and record funding'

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
assert re.findall(r'^GHOST V46D4 MOLLUSK REPLAY MATCHED V46D3 (\w+) version=(\d)$', prep, re.M) == [(n, str(i + 1)) for i, n in enumerate(NAMES)], 'the Mollusk replay of the seven operations'
auth = re.findall(r'^GHOST V46D4 LEDGER TREE AUTHENTICATED (\w+) leaves=(\d+) root_index=(\d+) queue_next=(\d+) root=([0-9a-f]{64}) ', fund + fin, re.M)
roots = [(fx / f'{n}.root.bin').read_bytes().hex() for n in NAMES]
assert auth[0][:4] == ('funded', '10', '10', '1') and [(a[0], int(a[2]), a[4]) for a in auth[1:]] == [(n, 11 + i, roots[i]) for i, n in enumerate(NAMES)] + [('final', 17, roots[6])], 'ledger trees authenticated against the sealed roots'
assert [int(a[3]) for a in auth[1:]] == [1 + sum(INPUTS[:i + 1]) for i in range(7)] + [19] and [int(a[1]) for a in auth[1:]] == [12, 14, 18, 21, 24, 28, 30, 30], 'leaves and nullifier queue'

# ----- the recovery tool's output, state by state -----
# The tool had the ledger's RPC address and the holders' directories. What it wrote for the holder that was away is
# compared here with the driver's own snapshots, with the sealed operations, and with this checker's decryption
# above; the tree is hashed here. What it reports of the other holders is compared with this checker's own table.
sdk = re.findall(r'^GHOST V46D4 RECOVERY VERIFIED WITH THE SDK (\w+) version=(\d) leaves=(\d+) ', fin, re.M)
OUTPUTS = [2, 2, 4, 3, 3, 4, 2]; LEAVES = [10 + sum(OUTPUTS[:i + 1]) for i in range(7)]
assert [(a, int(b_), int(c_)) for a, b_, c_ in sdk] == [(n, i + 1, LEAVES[i]) for i, n in enumerate(NAMES)] and 'GHOST V46D4 RECOVERY OUTPUT MATCHED THE SDK states=7 reserve_notes=12 merkle_paths=12' in fin, 'the Rust phase checked the recovery output with the SDK'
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
driver_log = (e / 'driver.txt').read_text(); recovered_states = []; previous_leaves = None; scenario_counts = []; holder_recoveries = 0
assert sorted(f.name for f in rv.iterdir()) == sorted([f'{i}-{n}' for i, n in enumerate(NAMES)] + ['holders', 'previous-pool-account.bin', 'previous-tree-account.bin', 'transactions']), 'the recovery tool\'s directory'
for i, name in enumerate(NAMES):
    d = rv / f'{i}-{name}'; t = by[name]; o = opened[i]; st = statements[i]; label = f'{i}-{name}'
    assert sorted(f.name for f in d.iterdir()) == ['history.json', 'pool-account.bin', 'recovered.json', 'recovered.txt', 'report.json', 'tree-account.bin'], f'{label}: files of the recovery'
    rec = json.loads((d / 'recovered.json').read_text()); rep = json.loads((d / 'report.json').read_text()); ledger_tree = (c / f'ledger-state/tree.{i}-{name}.bin').read_bytes()
    # What the tool read at finalized commitment is what the ledger held when the operation confirmed.
    assert (d / 'pool-account.bin').read_bytes() == raw(t['a']['pool']) and (d / 'tree-account.bin').read_bytes() == ledger_tree and sha(ledger_tree) == t['a']['tree']['sha256'], f'{label}: the accounts the tool read'
    F = rep['accounts_read_at_finalized_slot']
    assert rep['label'] == label and rep['finalized_slot_required'] == t['slot'] <= F and (i == 6 or F < by[NAMES[i + 1]]['slot']), f'{label}: read at a finalized slot after its operation and before the next one'
    assert set(rep) == {'label', 'finalized_slot_required', 'accounts_read_at_finalized_slot', 'seconds_waiting_for_finality', 'seconds_working', 'signatures_listed_for_the_tree', 'failed_transactions_skipped', 'transactions_read', 'leaf_runs', 'recovery',
                        'reserve_notes_unspent', 'holders', 'rpc_calls', 'scenarios', 'slot_stored_in_the_pool_account'}, f'{label}: fields of the report'
    assert set(rep['rpc_calls']) == {'getSlot', 'getMultipleAccounts', 'getSignaturesForAddress', 'getTransaction'} and rep['slot_stored_in_the_pool_account'] == t['slot'], f'{label}: what the tool asked the ledger, and the slot the program stored'
    # The state: this checker's own decryption of the driver's snapshot.
    want = {'pool': pool.hex(), 'tree': tree.hex(), 'version': i + 1, 'share_supply': supply_after[i], 'state_hash': h32(num(st[8])), 'key_commitment': h32(num(st[26])), 'pool_key': h32(o['key']),
            'key_steps': i, 'reserves': oracle_rows[i], 'state_salt': h32(o['plain'][4]), 'leaves': LEAVES[i], 'root': roots[i], 'root_index': 11 + i}
    assert set(rec) == set(want) | {'reserve_notes', 'leaf_hashes'}, f'{label}: fields of the recovery output'
    for k_, v_ in want.items(): assert rec[k_] == v_, f'{label}: recovered {k_}'
    # The tree: the tool's leaves hash, here, to the root the ledger's tree account holds; the tree only grows.
    assert len(rec['leaf_hashes']) == LEAVES[i] == num(ledger_tree[72:80]) and all(re.fullmatch(r'[0-9a-f]{64}', v_) for v_ in rec['leaf_hashes']), f'{label}: leaf count'
    leaves = [int(v_, 16) for v_ in rec['leaf_hashes']]; root = merkle_root(leaves)
    assert root.to_bytes(32, 'big') == ledger_tree[80:112] == bytes.fromhex(roots[i]) and num(ledger_tree[112:114]) == 11 + i and ledger_tree[1152 + 32 * (11 + i):1184 + 32 * (11 + i)] == ledger_tree[80:112], f'{label}: the recovered leaves do not hash to the ledger\'s root'
    assert rec['leaf_hashes'][-OUTPUTS[i]:] == sealed[i]['utxo_hashes'].split(',') and int(sealed[i]['first_leaf']) == LEAVES[i] - OUTPUTS[i] and (previous_leaves is None or rec['leaf_hashes'][:len(previous_leaves)] == previous_leaves), f'{label}: the leaves of this operation, after the earlier ones'
    previous_leaves = rec['leaf_hashes']
    # The two reserve notes: opened here, at the leaves the sealed operation created, each path climbed here.
    assert len(rec['reserve_notes']) == len(o['notes']) == (2 if i < 6 else 0), f'{label}: reserve notes'
    for j, (n_, (commitment, nullifier)) in enumerate(zip(rec['reserve_notes'], o['notes'])):
        at = int(sealed[i]['first_leaf']) + j
        assert {k_: v_ for k_, v_ in n_.items() if k_ != 'path'} == {'asset': ('base', 'SOL')[j], 'amount': (o['plain'][0], o['plain'][1] + o['plain'][2])[j], 'blinding': h32(o['plain'][5 + j]), 'commitment': h32(commitment), 'nullifier': h32(nullifier), 'leaf_index': at}, f'{label}: reserve note {j}'
        assert leaves[at] == commitment == num(st[22 + j]) and len(n_['path']) == HEIGHT and climb(commitment, at, [int(v_, 16) for v_ in n_['path']]) == root, f'{label}: Merkle path of reserve note {j}'
        # It is the note the next sealed operation spends, and its nullifier record did not exist yet.
        assert bytes.fromhex(n_['nullifier']) == nulls[i + 1][j] and pda([b'nullifier', tree, nullifier.to_bytes(32, 'big')], SPP) == records[i + 1][j] and t['a'][f'record-{i + 1}-{j}'] is None, f'{label}: reserve note {j} is unspent and is what {NAMES[i + 1]} spends'
    # The text the Rust phase read says the same as the JSON.
    lines = [f'version {rec["version"]}', f'supply {rec["share_supply"]}', f'leaves {rec["leaves"]}', f'root {rec["root"]}', f'pool_key {rec["pool_key"]}', f'salt {rec["state_salt"]}', 'reserves ' + ' '.join(str(v_) for v_ in rec['reserves'])]
    lines += [f'note {j} {n_["leaf_index"]} {n_["amount"]} {n_["blinding"]} {n_["commitment"]} {n_["nullifier"]}' for j, n_ in enumerate(rec['reserve_notes'])] + [f'path {j} ' + ','.join(n_['path']) for j, n_ in enumerate(rec['reserve_notes'])] + ['leaf_hashes ' + ','.join(rec['leaf_hashes'])]
    assert (d / 'recovered.txt').read_text() == '\n'.join(lines) + '\n', f'{label}: recovered.txt'
    # Where the leaves came from: the ten signed deposits and the operations so far, each by its own signature.
    history = [{'slot': by[f'deposit-{k_}']['slot'], 'signature': signature_of[f'deposit-{k_}'], 'first_leaf': k_, 'leaves': [rec['leaf_hashes'][k_]]} for k_ in range(10)]
    history += [{'slot': by[NAMES[j]]['slot'], 'signature': signature_of[NAMES[j]], 'first_leaf': int(sealed[j]['first_leaf']), 'leaves': sealed[j]['utxo_hashes'].split(',')} for j in range(i + 1)]
    assert json.loads((d / 'history.json').read_text()) == history, f'{label}: the transactions the leaves were read from'
    # It listed every finalized transaction that names the tree up to its read, and skipped the refused ones.
    listed = [t_ for t_ in log if t_['slot'] <= F and names_tree(t_)]
    assert (rep['signatures_listed_for_the_tree'], rep['failed_transactions_skipped'], rep['transactions_read'], rep['leaf_runs']) == (len(listed), len(listed) - 11 - i, 11 + i, 11 + i) and len([t_ for t_ in listed if t_['label'] not in REFUSED]) == 11 + i, f'{label}: transactions listed, skipped and read'
    assert rep['recovery'] == {'outcome': 'recovered', 'sha256': canon(rec)} and rep['reserve_notes_unspent'] == len(o['notes']), f'{label}: verdict of the recovery'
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
        'source_omits_a_transaction': no(HOLE), 'source_omits_the_latest_transaction': no(f'{LEAVES[i] - OUTPUTS[i]} leaves were collected but the tree account counts {LEAVES[i]}'), 'source_forges_a_leaf': no(ROOT_MISS),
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
        'tree_account_of_an_earlier_state': no(f'{LEAVES[i]} leaves were collected but the tree account counts {LEAVES[i - 1]}') if i else na,
        'pool_account_newer_than_a_consistent_older_tree': no('a reserve note is not exactly one leaf of the tree') if 0 < i < 6 else na,
        'pool_account_of_the_previous_state': no('a reserve note of this checkpoint is already spent: the pool account read is stale') if i else na}
    assert rep['scenarios'] == table, f'{label}: rehearsal differs from the expected table in {sorted(k_ for k_ in set(table) | set(rep["scenarios"]) if table.get(k_) != rep["scenarios"].get(k_))}'
    counts = [sum(1 for v_ in table.values() if v_['outcome'] == x_) for x_ in ('recovered', 'refused', 'not_applicable')]; scenario_counts.append(counts)
    # Every holder, from its own directory only. This table is the checker's own: who existed, which key each held, what
    # its journal was after what the driver did to it, how much it read from the ledger, and what it kept.
    def holder(name_, held_, journal_, after=None, full=None, rows=None, refusal=None):
        r_ = {'holder': name_, 'key_version_held': held_, 'journal': journal_, 'key_steps': i + 1 - held_, **unchanged}
        if name_ == 'away': return {**r_, 'transactions_read_in_full': 11 + i}
        if rows is not None: r_.update(journal_rows=rows, transactions_read_after_the_journal=after)
        if refusal is not None: r_['journal_refusal'] = refusal
        if full is not None: r_['transactions_read_in_full'] = full
        return {**r_, 'key_version_kept': i + 1, 'journal_rows_kept': 11 + i}
    away = holder('away', 1, 'not kept'); behind = lambda name_: holder(name_, i, 'accepted', after=1, rows=10 + i); cold = lambda name_, held_: holder(name_, held_, 'absent', full=11 + i)
    holders = [[away, cold('follower-1', 1), cold('follower-2', 1)],                     # three holders were given the key of version 1
               [away, behind('follower-1'), behind('follower-2')],                       # one version and one transaction behind
               [away, behind('follower-2')],                                             # follower-1 is gone with its directory
               [away, holder('follower-2', 3, 'rejected', after=1, rows=13, refusal=ROOT_MISS, full=14)],   # one leaf of its journal was changed
               [away, cold('follower-2', 4)],                                            # its journal was deleted
               [away, behind('follower-2'), cold('newcomer', 5)],                        # the newcomer was handed the key of version 5
               [away, holder('follower-2', 6, 'accepted', after=12, rows=5), behind('newcomer')]][i]   # its journal lost all but five rows
    assert rep['holders'] == holders, f'{label}: the holders differ from the expected table: {[h_ for h_ in rep["holders"] if h_ not in holders]}'
    holder_recoveries += len(holders)
    said_ = (e / f'recovery-{label}.txt').read_text(); read_ = lambda h_: f'{h_.get("transactions_read_after_the_journal", 0)}+{h_.get("transactions_read_in_full", 0)}'
    assert said_ == f'GHOST V46D4 RECOVERED {label} version={i + 1} finalized_slot={F} key_steps={i} leaves={LEAVES[i]} root_index={11 + i} reserve_notes={len(o["notes"])} transactions_read={11 + i} faults_same_result={counts[0]} faults_refused={counts[1]}\n' + \
        ''.join(f'GHOST V46D4 HOLDER {h_["holder"]} RECOVERED {label} key_version_held={h_["key_version_held"]} journal={h_["journal"]} transactions_read={read_(h_)}\n' for h_ in holders[1:]), f'{label}: what the tool printed'
    recovered_states.append({'name': name, 'version': i + 1, 'operation_slot': t['slot'], 'read_at_finalized_slot': F, 'key_steps': i, 'leaves': LEAVES[i], 'reserve_notes': len(o['notes']), 'transactions_listed': len(listed), 'refused_transactions_skipped': len(listed) - 11 - i,
                             'faults_with_the_same_result': counts[0], 'faults_refused': counts[1], 'faults_not_applicable': counts[2], 'seconds_waiting_for_finality': rep['seconds_waiting_for_finality'], 'seconds_working': rep['seconds_working']})
# The order on the driver's side: the key was handed over after bootstrap, and no later operation was executed before
# the recovery of the state it starts from had been joined.
def position_of(text):
    assert text in driver_log, f'the driver log lacks the line: {text}'
    return driver_log.index(text)
handed = 'GHOST V46D4 POOL KEY OF VERSION 1 HANDED TO THREE HOLDERS: away, follower-1, follower-2 '
assert driver_log.count(handed) == 1 and position_of('GHOST V46D4 LEDGER EXECUTED bootstrap ') < position_of(handed) < position_of('GHOST V46D4 RECOVERED 0-bootstrap '), 'the pool key was handed over after bootstrap'
# What the driver did to the holders' directories, each between the operation and the recovery of its state.
DONE = {2: 'FAULT INJECTED before the recovery of 2-remove: holder follower-1 is gone with its whole directory', 3: 'FAULT INJECTED before the recovery of 3-buy: one leaf in the journal of follower-2 was changed',
        4: 'FAULT INJECTED before the recovery of 4-sell: the journal of follower-2 was deleted', 5: 'KEY HANDED OVER before the recovery of 5-founder_exit: holder newcomer was given the key follower-2 holds, of version 5',
        6: 'FAULT INJECTED before the recovery of 6-trader_exit: the journal of follower-2 lost all but its first five rows'}
assert re.findall(r'^GHOST V46D4 ((?:FAULT INJECTED|KEY HANDED OVER) .*)$', driver_log, re.M) == [DONE[i] for i in sorted(DONE)], 'what the driver did to the holders'
for i, line in DONE.items(): assert position_of(f'GHOST V46D4 LEDGER EXECUTED {NAMES[i]} ') < position_of('GHOST V46D4 ' + line) < position_of(f'GHOST V46D4 RECOVERED {i}-{NAMES[i]} '), f'{NAMES[i]}: the fault was injected between the operation and its recovery'
joins = re.findall(r'^GHOST V46D4 RECOVERY JOINED (before \w+|after the last operation): state version=(\d) read at finalized slot (\d+) \(ledger finalized to (\d+) at the join\); (.*)$', driver_log, re.M)
assert [(a, int(v_)) for a, v_, _, _, _ in joins] == [(f'before {NAMES[i]}', i) for i in range(1, 7)] + [('after the last operation', 7)], 'the driver joined every recovery once, in order'
for i, (_, _, read_at, finalized_then, rest) in enumerate(joins):
    # The driver asked the ledger how far it was finalized when the tool returned: the tool's read is not ahead of it.
    assert int(read_at) == recovered_states[i]['read_at_finalized_slot'] <= int(finalized_then) and rest == (f'its two reserve notes are the ones {NAMES[i + 1]} spends' if i < 6 else 'the pool is closed and has no reserve notes'), f'{NAMES[i]}: the join of its recovery'
    recovered_states[i]['ledger_finalized_at_the_join'] = int(finalized_then)
for i in range(1, 7):
    joined = f'GHOST V46D4 RECOVERY JOINED before {NAMES[i]}: state version={i} '
    assert position_of(f'GHOST V46D4 RECOVERED {i - 1}-{NAMES[i - 1]} ') < position_of(joined) < position_of(f'GHOST V46D4 SIGNED REJECTED custom=7100 unchanged_except_fee=true {NAMES[i]}_rollback ') < position_of(f'GHOST V46D4 LEDGER EXECUTED {NAMES[i]} '), f'{NAMES[i]}: executed only after the recovery of the state before it'
assert position_of('GHOST V46D4 RECOVERED 6-trader_exit ') < position_of('GHOST V46D4 RECOVERY JOINED after the last operation') < position_of('GHOST V46D4 RECOVERY READS MATCHED THE DRIVER'), 'the closed pool was recovered before the run ended'
assert 'GHOST V46D4 RECOVERY READS MATCHED THE DRIVER states=7 accounts=14' in driver_log, 'the driver compared the accounts the tool read'
# What the holders hold at the end. The holder that was away still has the key of version 1 and nothing else. The
# two that follow the pool have the key of version 7 only, and the whole journal. follower-1 is gone.
journal_rows = [f'{r_["first_leaf"]} {r_["slot"]} {r_["signature"]} ' + ','.join(r_['leaves']) + '\n' for r_ in history]; journal_head = 'GHOST-LEAF-JOURNAL 1 ' + tree.hex() + '\n'
assert len(history) == 17 and sorted(f.name for f in (rv / 'holders').iterdir()) == ['away', 'follower-2', 'newcomer'] and [f.name for f in (rv / 'holders/away').iterdir()] == ['key'], 'the holders at the end'
assert (rv / 'holders/away/key').read_text() == f'1 {KEYS[0]:064x}\n' == (fx / 'pool-keys.txt').read_text().splitlines()[0] + '\n', 'the key of the holder that was away was never replaced'
for h_ in ('follower-2', 'newcomer'):
    assert sorted(f.name for f in (rv / 'holders' / h_).iterdir()) == ['journal.txt', 'key'] and (rv / 'holders' / h_ / 'key').read_text() == f'7 {KEYS[6]:064x}\n' and (rv / 'holders' / h_ / 'journal.txt').read_text() == journal_head + ''.join(journal_rows), f'{h_}: key and journal at the end'
# The damaged files as the tool got them (the driver kept a copy of each): really damaged, and in the way it says.
assert sorted(f.name for f in (e / 'injected').iterdir()) == ['3-buy.follower-2.journal.txt', '5-founder_exit.newcomer.key', '6-trader_exit.follower-2.journal.txt'], 'the copies of what the driver damaged or handed over'
changed_ = (e / 'injected/3-buy.follower-2.journal.txt').read_text(); intact_ = journal_head + ''.join(journal_rows[:13])
assert len(changed_) == len(intact_) and [k_ for k_ in range(len(intact_)) if changed_[k_] != intact_[k_]] == [len(journal_head + ''.join(journal_rows[:6])) - 2] and re.fullmatch(r'[0-9a-f]', changed_[len(journal_head + ''.join(journal_rows[:6])) - 2]), 'the changed journal differs from the intact one in one hex digit of the leaf of deposit 5'
assert (e / 'injected/6-trader_exit.follower-2.journal.txt').read_text() == journal_head + ''.join(journal_rows[:5]) and (e / 'injected/5-founder_exit.newcomer.key').read_text() == f'5 {KEYS[4]:064x}\n', 'the shortened journal and the key that was handed over'
assert (rv / 'previous-pool-account.bin').read_bytes() == pool_bytes and (rv / 'previous-tree-account.bin').read_bytes() == final_tree, 'the last accounts the tool kept'
# The transaction records it read from the source, one per signature: the seventeen signed transactions that wrote to
# the tree, each at the slot and with the bytes the driver signed.
label_of = {s['signature']: s['label'] for s in steps}; raw_of = {s['label']: base64.b64decode(s['raw_base64']) for s in steps}
assert sorted(f.name for f in (rv / 'transactions').iterdir()) == sorted(r_['signature'] + '.json' for r_ in history), 'the transaction records the tool kept'
for r_ in history:
    tx = json.loads((rv / 'transactions' / (r_['signature'] + '.json')).read_text()); name_ = label_of[r_['signature']]; sigs_, msg_, _, _ = decode(raw_of[name_])
    assert tx['slot'] == by[name_]['slot'] == r_['slot'] and tx['meta']['err'] is None and tx['transaction']['signatures'] == [b58(x_) for x_ in sigs_], f'{name_}: the record the tool read'
    assert [un58(k_) for k_ in tx['transaction']['message']['accountKeys']] == [msg_[4 + 32 * j:36 + 32 * j] for j in range(msg_[3])] and len(tx['transaction']['message']['instructions']) == 2, f'{name_}: the message of the record the tool read'

# ----- an observer's view: nothing a pool operation put on the ledger contains a hidden value in the clear -----
# Searched: the signed bytes and the logs of every transaction that is not a deposit, every account's data before and
# after each of them, and the tree and pool accounts after each operation. Each hidden number as 8 bytes in both byte
# orders and as a decimal number in the logs; each field element as 32 bytes in both byte orders and as hex in the logs.
# Public by design and not searched for: addresses, operations, slots, share balances and the share supply, rents, fees.
public_numbers = set(supply_after) | {s_ for pair in shares_after for s_ in pair if s_} | {rent(n_) for n_ in (0, 11, 80, 82, 165, P_LEN, 4212, 40080)} | {FEE, TREE_FEE}
observed = {}; log_text = []
for t_, s in zip(log, steps):
    if t_['label'].startswith('deposit-'): continue
    observed.setdefault(base64.b64decode(s['raw_base64']), t_['tag'] + ': signed transaction'); log_text += t_['logs']
    for side in ('b', 'a'):
        for n_, row in t_[side].items():
            if row is not None and 'data' in row: observed.setdefault(raw(row), f'{t_["tag"]}: account {n_}')
for i, name in enumerate(NAMES):
    for kind in ('tree', 'pool'): observed.setdefault((c / f'ledger-state/{kind}.{i}-{name}.bin').read_bytes(), f'{name}: {kind} account')
log_text = '\n'.join(log_text); assert log_text.count('GHOST_V46D_') >= 60 and len(observed) > 200, 'the observer\'s material'
searched = 0
for what, value, width in hidden:
    if width == 8 and (value in public_numbers or value < 2 ** 16): continue
    for pattern in {value.to_bytes(width, 'little'), value.to_bytes(width, 'big')}:
        for data, where in observed.items(): assert pattern not in data, f'{what} appears in the clear in {where}'
    for text in ([str(value)] if width == 8 else [value.to_bytes(32, 'big').hex(), value.to_bytes(32, 'little').hex()]): assert not re.search(r'(?<![0-9a-f])' + text + r'(?![0-9a-f])', log_text), f'{what} appears in a log line'
    searched += 1
assert searched >= 60, f'only {searched} hidden values were searched for'
# What this lifecycle does show an observer: its deposits are public, and six of the amounts its operations move are
# exactly the amount of one deposit. A wallet that funds an operation from a note of that same amount shows the amount.
through_deposits = sorted({v_ for _, v_, w_ in hidden if w_ == 8} & {d_[2] for d_ in DEPOSITS})
assert through_deposits == sorted([DEPOSITS[k_][2] for k_ in (0, 1, 4, 5, 6, 7)]), 'the amounts of this lifecycle that its own deposits publish'

status = {
    'release': 'BLOCKED', 'suite_revision': 'V46D4',
    'scope': 'revision 3 (private checkpoint) as signed transactions on a fresh local ledger of the pinned validator: ten deposits, the seven operations V46D2 sealed through the ELF V46D3 sealed, refusals, one rollback per operation; after every operation a separate tool rebuilt the pool state from finalized ledger data and one pool key; synthetic keys, seeded verifying key',
    'signed_local_lifecycle': 'PASSED_LOCAL_SEEDED_KEY', 'recovery_from_the_ledger': 'PASSED_LOCAL_SEALED_PROOFS', 'validator_version': ledger['version'], 'genesis_hash': ledger['genesis_hash'], 'ticks_per_slot': ledger['ticks_per_slot'],
    'signed_transactions': len(log), 'accepted': len(log) - len(REFUSED), 'refused_unchanged_except_fees': len(REFUSED), 'rollbacks_after_full_execution': 7, 'refused_before_window': 7, 'refused_by_shielded_pool': len(BY_SPP),
    'operations': summary, 'deposits': 10, 'wallet_withdrawals': 0, 'nullifier_records': 18,
    'final': {'pool_version': 7, 'share_supply': 0, 'custody_lamports': 40_000_000_000, 'custody_tokens': 30_000_000_000, 'founder_lamports': end['founder']['lamports'], 'trader_lamports': end['trader']['lamports']},
    'checkpoints_decrypted_here': 7, 'wrong_keys_refused_per_checkpoint': 3,
    'states_recovered_by_the_tool': recovered_states, 'recovered_before_the_next_operation_executed': 6, 'reserve_notes_recovered': 12, 'merkle_paths_climbed_here': 12,
    'recovery_faults_rehearsed_per_state': len(table), 'recovery_faults_refused_in_all': sum(c_[1] for c_ in scenario_counts), 'recovery_faults_with_the_same_result_in_all': sum(c_[0] for c_ in scenario_counts),
    'recovery_faults_not_applicable_in_all': sum(c_[2] for c_ in scenario_counts),
    'holders': {'away': 'key of version 1, nothing else kept: 7 states', 'follower-1': '2 states, then deleted with its directory', 'follower-2': '7 states; its journal changed, deleted and shortened in between', 'newcomer': 'handed the key of version 5: 2 states'},
    'holder_recoveries': holder_recoveries, 'holders_lost': 1, 'journals_damaged_or_lost': 3, 'keys_handed_over': 1,
    'hidden_values_searched_in_what_pool_operations_published': searched, 'hidden_values_found_in_the_clear': 0, 'ledger_items_searched': len(observed),
    'amounts_this_lifecycle_publishes_through_its_own_deposits': through_deposits,
    'total_fees': sum(fees), 'finalized': True,
    'program_sha256': sha((c / 'sbf/ghost_atomic_cpi_gate.so').read_bytes()), 'compute_units_max': max(s['compute_units'] for s in summary),
    'proofs_verified_by': 'the two programs on the ledger; this checker verifies none',
    'not_rehearsed': ['a proof made from recovered data (the sealed proofs were made before the ledger existed)', 'other users writing to the tree', 'a processed nullifier queue', 'a second ledger source', 'a fork or reorganization', 'withdrawal of the notes the pool paid out'],
    'independent_audit': 'NOT_PERFORMED', 'production_ceremony': 'NOT_PERFORMED'}
(e / 'gate-status.json').write_text(json.dumps(status, indent=2) + '\n')
print('GHOST V46D4 LEDGER RECONCILIATION MATCHED -- LOCAL CHECKER ONLY')
V46D4_CHECK_PY
(cd "$C" && sha256sum AUTHORIZATION.md CHECKPOINT.md REVISION-3.md RECOVERY.md spp.so token.so driver.py recover.py check.py sbf/ghost_atomic_cpi_gate.so host/{Cargo.toml,Cargo.lock,tests/signed_lifecycle.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} fixtures/* mollusk-v46d3/* evidence/prior-program.sha256 > evidence/sources.sha256)
for pin in 'cbac966bc5b25555622919bfc7c009026730bb2936f3bcc0840487109fb74e9d  host/tests/signed_lifecycle.rs' '2279b7e2cd71e34523dbdacc4f41ff3ca78a9641d7e42ded40a07f5693dd8520  driver.py' '5f917188cae40fd0d686cf278f65fb0f83bd24674da809ccbc4ad8c08ccb88fb  recover.py' 'dd30b5fa6101705d3e19c3a38c9a2e3227064a479a511d6edaec2ba63a9056de  check.py' '6385fd64f38b0c8fa38f74eeb3bb42cc6d114937d75fb0156427bea0c9ab2c63  RECOVERY.md'; do
  grep -Fxq "$pin" "$C/evidence/sources.sha256" || { echo "A source written by this script is not the one it pins (${pin##* }); the script file is damaged." >&2; exit 1; }
done
RUSTUP_DIR=$(realpath "${RUSTUP_HOME:-$HOME/.rustup}")
# Same build environment as the earlier gates, so their release build cache is reused; everything is offline.
local_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb CARGO_NET_OFFLINE=true NO_PROXY=127.0.0.1,localhost "$@"; }
local_run rustc --version | grep -E '^rustc 1\.98\.1([[:space:]]|$)'
# The complete log of each Rust phase, with the programs' own log lines, goes to evidence/<phase>.txt.
phase(){ (cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" GHOST_V46D4_OUT="$C" GHOST_V46D4_PHASE="$1" cargo test --release --locked --offline --test signed_lifecycle signed_lifecycle -- --exact --nocapture --test-threads=1 </dev/null) 2>&1 | tee "$C/evidence/$1.txt" | grep --line-buffered -Ev '^\[[^]]*(DEBUG|TRACE) '; }
# Phase 1 (Mollusk, no ledger): rebuild the starting accounts, replay the ten deposits and the seven sealed operations
# through the sealed revision 3 ELF -- they must reproduce the V46D3 snapshots byte for byte -- and export every
# instruction the ledger run will sign. No proof is made.
phase prepare
grep -Eq '^GHOST V46D4 FIXTURES EXPORTED deposits=10 operations=7 genesis_accounts=9 custody_lamports=40000000000 custody_tokens=30000000000 tree_leaves=30$' "$C/evidence/prepare.txt"
py -u "$C/driver.py" "$C" accounts | tee "$C/evidence/driver.txt"
SPP_ID=ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW; TOKEN_ID=TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA; APP_ID=6QWeT6FpJrm8AF1btu6WH2k2Xhq6t5vbheKVfQavmeoZ
grep -Fxq "PROGRAM spp_program $SPP_ID" "$C/evidence/driver.txt"; grep -Fxq "PROGRAM token_program $TOKEN_ID" "$C/evidence/driver.txt"; grep -Fxq "PROGRAM amm_program $APP_ID" "$C/evidence/driver.txt"
[[ $(find "$C/genesis/validator-accounts" -maxdepth 1 -type f -name '*.json' | wc -l) == 9 && $(find "$C/fixtures" -type f | wc -l) == 33 ]]
# Phase 2: a fresh ledger. The genesis mint is a keyless synthetic address, so the validator never reads a wallet
# file; its own identity keys are generated inside the ledger directory. Its built-in faucet is capped at zero.
# The three programs are loaded from the ELF files with no upgrade authority. The ledger starts at slot 64 with
# long slots: the sealed operations have fixed slot windows, and the gate reaches them by waiting.
read -r RPC_PORT FAUCET_PORT GOSSIP_PORT DYNAMIC_LO DYNAMIC_HI GENESIS_MINT < <(py - <<'V46D4_PORTS'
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
a='123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz';n=int.from_bytes(hashlib.sha256(b'ghost-v46d4-keyless-local-genesis-mint').digest(),'big');m=''
while n: n,d=divmod(n,58);m=a[d]+m
print(base,base+2,base+3,base+8,base+63,m)
V46D4_PORTS
)
[[ "$RPC_PORT" =~ ^[0-9]+$ && "$FAUCET_PORT" =~ ^[0-9]+$ && "$GOSSIP_PORT" =~ ^[0-9]+$ && "$DYNAMIC_LO" =~ ^[0-9]+$ && "$DYNAMIC_HI" =~ ^[0-9]+$ && -n "$GENESIS_MINT" ]]
printf 'GHOST V46D4 starting the pinned local validator; requests go to 127.0.0.1:%s only (ledger %s)\n' "$RPC_PORT" "$C/ledger"
printf 'GHOST V46D4 the ledger run takes about %s minutes: slots last %s.%s s (%s ticks); it waits for seven fixed slot windows, 40 slots apart, and for every operation to be finalized and recovered before the next one runs.\n' "$(( (376 * TICKS / 160 + 59) / 60 ))" "$(( TICKS / 160 ))" "$(( TICKS * 10 / 160 % 10 ))" "$TICKS"
env -i HOME="$W/home" PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb NO_PROXY=127.0.0.1,localhost \
  "$VALIDATOR" --ledger "$C/ledger" --reset --quiet --bind-address 127.0.0.1 --rpc-port "$RPC_PORT" --faucet-port "$FAUCET_PORT" \
  --gossip-port "$GOSSIP_PORT" --dynamic-port-range "$DYNAMIC_LO-$DYNAMIC_HI" \
  --faucet-per-request-sol-cap 0 --faucet-per-time-sol-cap 0 --mint "$GENESIS_MINT" \
  --warp-slot 64 --ticks-per-slot "$TICKS" \
  --upgradeable-program "$SPP_ID" "$C/spp.so" none --upgradeable-program "$TOKEN_ID" "$C/token.so" none \
  --upgradeable-program "$APP_ID" "$C/sbf/ghost_atomic_cpi_gate.so" none \
  --account-dir "$C/genesis/validator-accounts" > "$C/evidence/validator.stdout.txt" 2>&1 &
VPID=$!
py -u "$C/driver.py" "$C" ready "$RPC_PORT" "$VPID" "$TICKS" | tee -a "$C/evidence/driver.txt"
# Phase 3: ten signed deposits, each in its own slot; then the ledger's tree is authenticated in Rust against the
# tree V46D2 sealed, before any sealed proof is sent.
py -u "$C/driver.py" "$C" fund | tee -a "$C/evidence/driver.txt"
phase funded
grep -Eq '^GHOST V46D4 LEDGER TREE AUTHENTICATED funded leaves=10 root_index=10 queue_next=1 ' "$C/evidence/funded.txt"
# Phase 4: the seven operations with their refusals and rolled-back twins. After each, the recovery tool is started
# as its own process; the next operation waits for it. Between an operation and the recovery of its state the driver
# deletes, damages or hands over files in the holders' directories. Then the closed pool, and finality.
# evidence/driver.txt has every line; the terminal omits the staging transactions.
py -u "$C/driver.py" "$C" lifecycle | tee -a "$C/evidence/driver.txt" | grep --line-buffered -Ev ' SIGNED ACCEPTED .*-(begin|write[0-9]+) slot='
py -u "$C/driver.py" "$C" finalize | tee -a "$C/evidence/driver.txt"
phase final
grep -Eq '^GHOST V46D4 LEDGER TREE AUTHENTICATED final leaves=30 root_index=17 queue_next=19 ' "$C/evidence/final.txt"
grep -Fxq 'GHOST V46D4 RECOVERY OUTPUT MATCHED THE SDK states=7 reserve_notes=12 merkle_paths=12' "$C/evidence/final.txt"
stop_validator
if [[ -s "$C/ledger/genesis.bin" ]]; then (cd "$C" && sha256sum ledger/genesis.bin > evidence/ledger-genesis.sha256); fi
LEDGER_SIZE=$(du -sh "$C/ledger" 2>/dev/null | cut -f1)
printf 'GHOST V46D4 local validator stopped; ledger at %s (%s, not part of the evidence manifest)\n' "$C/ledger" "$LEDGER_SIZE"
# Phase 5: separate reconciliation from the recorded evidence only -- the ledger run, every checkpoint, the recovery
# output and its rehearsal, and an observer's search for hidden values -- then reseal the baselines and the inputs.
py -u "$C/check.py" "$C" | tee "$C/evidence/postcheck.txt"
grep -Fxq 'GHOST V46D4 LEDGER RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' "$C/evidence/postcheck.txt"
verify
cmp "$C/spp.so" "$P/spp.so"; cmp "$C/token.so" "$P/token.so"; cmp "$C/sbf/ghost_atomic_cpi_gate.so" "$F/sbf/ghost_atomic_cpi_gate.so"
diff -rq "$F/fixtures" "$C/fixtures"; diff -rq "$F/snapshots" "$C/mollusk-v46d3"; cmp "$C/CHECKPOINT.md" "$E/CHECKPOINT.md"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null)
(cd "$C" && { sha256sum DO_NOT_DEPLOY.txt AUTHORIZATION.md CHECKPOINT.md REVISION-3.md RECOVERY.md spp.so token.so driver.py recover.py check.py sbf/ghost_atomic_cpi_gate.so host/{Cargo.toml,Cargo.lock,tests/signed_lifecycle.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs}; find fixtures mollusk-v46d3 genesis reference ledger-state recovery evidence -type f ! -name v46d4-results.sha256 -print0 | sort -z | xargs -0 sha256sum; } > evidence/v46d4-results.sha256 && sha256sum -c evidence/v46d4-results.sha256 >/dev/null)
# The block store is almost entirely empty ticks. After a pass it is removed unless asked for; a stopped run keeps everything.
if [[ "${GHOST_V46D4_KEEP_LEDGER:-0}" != 1 && -n "$C" && -d "$C/ledger/rocksdb" ]]; then
  rm -rf -- "$C/ledger/rocksdb"
  printf 'GHOST V46D4 removed the block store of the local ledger (most of %s); genesis, the validator log and its snapshots stay in %s. GHOST_V46D4_KEEP_LEDGER=1 keeps it.\n' "$LEDGER_SIZE" "$C/ledger"
fi
printf '\nGHOST V46D4 SIGNED LEDGER AND RECOVERY REHEARSAL PASSED -- LOCAL VALIDATOR ONLY, SEALED PROOFS, SEEDED TEST KEY.\nCandidate: %s\nEvidence: %s/evidence/v46d4-results.sha256\nRead %s/RECOVERY.md: section 5 says what recovery depends on, section 6 what this run does not show, section 7 what is yours to decide.\nProving live against a shared tree, the independent audit and the ceremony remain OPEN. Never deploy.\n' "$C" "$C" "$C"
