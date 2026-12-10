#!/usr/bin/env bash
# V50A: the service, as a program of its own. Until now the part that lets anybody trade without holding a key of a
# market lived inside the test. Here it is a separate process, ghost-service, that is given one file with a master
# secret, the platform's shielded address and the least fee it works for, and that reads everything else from the
# ledger: the markets, the orders, the stages, the tree. It prepares the opening of a market for its creator, who
# never holds a key of the market; fills the oldest order it can read that the rules accept; pays a fee ledger when
# somebody asks; answers what an order would be filled at. It can be stopped at any moment and started again with
# nothing but the ledger, the master secret and two small files of what it was told. The GHOST program is the one
# V49B built and tested, byte for byte: this gate builds no program. The run: three markets, fifteen orders and three
# stray deposits of a stranger on one shielded tree under Mollusk against the released pool program, with every
# pool proof made now by the local prover; the service is stopped without warning, stopped in the middle of a
# delivery, loses a door on the way, and runs once as two copies that race for the same order. A separate checker
# states the service's policy in its own words and numbers, says for each of the 101 lines of the script what the
# service must answer and do, and holds the ledger against that byte by byte. MARKET-SERVICE.md says what the
# service is, what it must be trusted with and what not, what the run shows and does not show, and what is yours to
# decide.
# Needs the sealed xark binary and the local shielded pool prover on 127.0.0.1:3001 with four ring proving keys
# (transfer_eddsa_ring_1_2, transfer_ring_1_2, transfer_ring_2_4, transfer_ring_3_4). Mollusk does not check
# signatures or roll back. Synthetic keys and two seeded verifying keys. No validator, real keys/funds, public RPC
# or deployment.
set -euo pipefail
umask 077
unset PYTHONOPTIMIZE PYTHONPATH PYTHONHOME
export LC_ALL=C
[[ $# == 2 ]] || { echo 'Usage: script <workspace> <passed V49B>' >&2; exit 2; }
W=$(realpath -e "$1"); N=$(realpath -e "$2")
[[ "$W" == "$(realpath "$HOME")"/ghost-amm-atomic-cpi.* && "$(dirname "$N")" == "$W" && "$(basename "$N")" == market-program-v49b.* ]] || { echo 'Arguments must be the atomic-CPI workspace and the passed V49B candidate inside it (market-program-v49b.XXXXXX).' >&2; exit 2; }
for t in python3 cargo rustup sha256sum realpath cmp; do command -v "$t" >/dev/null || { echo "Missing required tool: $t" >&2; exit 1; }; done
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]]
[[ -s "$N/evidence/prior-paths.txt" ]] || { echo 'The V49B candidate has no evidence/prior-paths.txt.' >&2; exit 1; }
{ read -r P && read -r B && read -r S && read -r T && read -r U && read -r R && read -r G && read -r D && read -r E && read -r F && read -r H && read -r L && read -r M && read -r A && read -r Q; } < "$N/evidence/prior-paths.txt" || { echo 'evidence/prior-paths.txt of the V49B candidate does not list fifteen earlier candidates. No candidate created.' >&2; exit 1; }
P=$(realpath -e "$P"); B=$(realpath -e "$B"); S=$(realpath -e "$S"); T=$(realpath -e "$T"); U=$(realpath -e "$U"); R=$(realpath -e "$R"); G=$(realpath -e "$G"); D=$(realpath -e "$D"); E=$(realpath -e "$E"); F=$(realpath -e "$F"); H=$(realpath -e "$H"); L=$(realpath -e "$L"); M=$(realpath -e "$M"); A=$(realpath -e "$A"); Q=$(realpath -e "$Q")
[[ "$(dirname "$P")" == "$W" && "$(basename "$P")" == master-regression-v45-fix1.* && "$(dirname "$B")" == "$W" && "$(basename "$B")" == native-reserve-v46b1.* && "$(dirname "$S")" == "$W" && "$(basename "$S")" == native-reserve-v46b2.* && "$(dirname "$T")" == "$W" && "$(basename "$T")" == signed-settlement-v46b3-fix1.* && "$(dirname "$U")" == "$W" && "$(basename "$U")" == default-ring-proofs-v46c1.* && "$(dirname "$R")" == "$W" && "$(basename "$R")" == default-ring-program-v46c2.* && "$(dirname "$G")" == "$W" && "$(basename "$G")" == signed-lifecycle-v46c3.* && "$(dirname "$D")" == "$W" && "$(basename "$D")" == reserve-checkpoint-v46d1.* && "$(dirname "$E")" == "$W" && "$(basename "$E")" == private-checkpoint-v46d2.* && "$(dirname "$F")" == "$W" && "$(basename "$F")" == private-checkpoint-program-v46d3.* && "$(dirname "$H")" == "$W" && "$(basename "$H")" == signed-recovery-v46d4.* && "$(dirname "$L")" == "$W" && "$(basename "$L")" == live-proofs-v46d5.* && "$(dirname "$M")" == "$W" && "$(basename "$M")" == private-funding-v46e1.* && "$(dirname "$A")" == "$W" && "$(basename "$A")" == launch-profile-v47a-fix1.* && "$(dirname "$Q")" == "$W" && "$(basename "$Q")" == market-door-v49a.* ]] || { echo 'evidence/prior-paths.txt of the V49B candidate does not name the fifteen earlier candidates of this workspace. No candidate created.' >&2; exit 1; }
py(){ python3 -I -B "$@"; }
verify(){
  py - "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" "$H" "$L" "$M" "$A" "$Q" "$N" <<'V50A_BASELINE'
import hashlib,json,re,sys
from pathlib import Path
p,b,s,t,u,r,g,v46d1,v46d2,v46d3,v46d4,v46d5,v46e1,v47a,v49a,v49b=map(Path,sys.argv[1:]); sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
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
print('GHOST V50A SEALED V49B, V49A, V47A FIX1, V46E1, V46D5, V46D4, V46D3, V46D2, V46D1, V46C3, V46C2, V46C1, V46B3 FIX1, B2, B1 AND V45 BASELINE MATCHED')
V50A_BASELINE
}
verify
# The circuit tool is the xark 0.3.1 binary V46C1 used and every gate since has sealed. Nothing is installed.
XARK="$N/tools/xark"
[[ -f "$XARK" && -x "$XARK" ]] || { echo "The sealed xark binary is missing or not executable: $XARK. No candidate created." >&2; exit 1; }
"$XARK" --version | grep -E '^xark 0\.3\.1([[:space:]]|$)' >/dev/null || { echo "This gate needs xark 0.3.1; $XARK reports: $("$XARK" --version 2>&1 | head -n 1). No candidate created." >&2; exit 1; }
# The local shielded pool prover must already be running on loopback, and it must list the four ring proving keys
# this run needs with the digests the published SDK 0.10.0 pins. This gate neither starts a prover nor downloads a
# key. Whether the key files are in the prover's folder shows when the first ring proof is asked for.
py - <<'V50A_PROVER' || exit 1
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
print('GHOST V50A the prover lists the four ring proving keys with the pinned digests')
V50A_PROVER
C=$(mktemp -d "$W/market-service-v50a.XXXXXX")
trap 'rc=$?; echo "V50A stopped at line $LINENO (exit $rc); candidate preserved: $C" >&2' ERR
printf '\nGHOST V50A candidate: %s\n' "$C"
mkdir -p "$C"/{host/src/bin,host/tests,circuit/src,refund/src,program/src,verifier/src,evidence,sbf,tools}
# Everything but the service, its harness and their checker is what V49B sealed, copied and not written here: the
# program as built and its source, the verifier crate with its two keys, the two relations with their notes, the
# build manifests (nothing new is fetched), the pool and token programs, and the circuit tool.
cp "$N/host/"{Cargo.toml,Cargo.lock} "$C/host/"
cp "$N/circuit/"{Cargo.toml,Cargo.lock,rust-toolchain.toml} "$C/circuit/"; cp "$N/circuit/src/lib.rs" "$C/circuit/src/"
cp "$N/refund/"{Cargo.toml,Cargo.lock,rust-toolchain.toml} "$C/refund/"; cp "$N/refund/src/lib.rs" "$C/refund/src/"; cp "$N/"{MARKET-DOOR.md,MARKET-PROGRAM.md} "$C/"
cp "$N/program/"{Cargo.toml,Cargo.lock} "$C/program/"; cp "$N/program/src/lib.rs" "$C/program/src/"; cp "$N/sbf/ghost_atomic_cpi_gate.so" "$C/sbf/"
cp "$N/verifier/"{Cargo.toml,market.verifying_key.solana.bin,refund.verifying_key.solana.bin} "$C/verifier/"; cp "$N/verifier/src/lib.rs" "$C/verifier/src/"
cp "$N/"{spp.so,token.so} "$C/"
cp -L "$XARK" "$C/tools/xark"; chmod 700 "$C/tools/xark"; XARK="$C/tools/xark"; "$XARK" --version > "$C/evidence/xark-version.txt"
printf '%s\n' "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" "$H" "$L" "$M" "$A" "$Q" "$N" > "$C/evidence/prior-paths.txt"
cat > "$C/DO_NOT_DEPLOY.txt" <<'NOTICE'
TEST ONLY. The service of GHOST as a process of its own, with the program V49B built: two seeded Groth16 verifying keys that anyone can forge, a synthetic platform address and a program id nobody holds a key for. It ran under Mollusk with the pinned shielded pool ELF: three synthetic tokens, three markets, fifteen orders and three stray deposits, with synthetic notes of publicly known test keys. The master secret of the service is in fixtures/master.txt and is derived from a fixed label: it hides nothing, and with it every pool key, every order and every market state of this run can be read; fixtures/roles.txt holds the nullifier secrets of the synthetic wallets, and snapshots/notes.tsv opens every note. The shielded pool proofs were made by the local prover during the run. Mollusk takes signer flags at face value, charges no transaction fee, has no transaction size limit and returns the prior accounts when an instruction fails: this gate shows that a separate process which holds one master secret and reads the ledger can prepare openings, fill orders, pay fee ledgers and quote, can be stopped and started again, and is refused by the program when it is late or second. It does not show signatures, sizes, fees or finality on a ledger, a tree shared with other rings, who may talk to the service, load, a prover that fails, key backup or a change of keys, nor any privacy against whoever holds the master secret. An order by public deposit is public in its maker and its amount. No independent review has looked at the relations, the program or the service. No validator, real funds, public RPC or deployment. Never reuse these keys, this master secret or this ELF. Do not upload fixtures, snapshots, work folders, proofs, key files or ELF files.
NOTICE
cat > "$C/MARKET-SERVICE.md" <<'V50A_NOTES'
# V50A: the service, as a program of its own

LOCAL TEST ONLY. Synthetic keys, two seeded verifying keys, a simulated ledger. Never deploy.

## 1. What this gate is

Anybody may trade on a GHOST market without holding a key of it. Somebody has to hold the key for them: read the
orders, prove each fill, and deliver it. Until V49B that somebody was part of the test. In this gate it is a program
of its own, `ghost-service`, started as a separate process. The test is only the ledger and the clients, and the two
talk through a pipe. The GHOST program is the one V49B built and tested, byte for byte; this gate builds no program
and changes no relation.

The service is given three things when it starts: a file with one master secret, the platform's shielded address,
and the least fee it works for. Everything else it reads from the ledger.

## 2. What the service does

It answers six commands. Each one first reads every instruction the ledger took since the service last looked.

- `OPENING <mint>`: prepares the opening of a market for its creator: both proofs, a stage and the market door, as
  instructions that only the creator's wallet can sign. She delivers them herself. She never holds a key of the
  market: the service reads the two notes she deposited from her deposit, and the state a market is created in is
  one anybody can name. An opening is good for 32 slots.
- `REGISTER <shielded address>`: takes the address a trader wants to be paid at. An order made from shielded notes
  carries its terms but only commits to the address it pays, so the service cannot read such an order before it has
  the address. An order made by a public deposit carries the address itself.
- `QUOTE <mint> <side> <amount>`: says what an order of that size would be filled at now.
- `CLAIM <mint> <platform|creator>`: asks for a fee ledger to be paid. It is paid to the address the market was
  created with and to nobody else, whoever asks.
- `STATUS`: what it has read and what it holds.
- `TICK`: one turn of work, as follows.

A turn:

1. It takes back every stage its wallet still owns. A stage is left behind when a delivery did not finish.
2. Payments asked for, in the order they were asked. One is dropped if the service does not run that market, if
   nothing is owed, if less than the least fee is owed, or if the service was never given the address to pay. The
   first that is not dropped is delivered, and the turn ends.
3. Otherwise the orders it can read, oldest first. It fills the first one of a market it runs that the rules of the
   launch profile accept now (the limit against the price, the last slot, the amounts) and whose fee is at least the
   least fee. The turn ends.
4. If there is nothing to deliver, the turn is idle.

One delivery is three transactions: a stage is opened with the first part of the proofs, the rest is written, and
the market door settles it. The service's wallet pays the tree fee of 5,000 lamports for each delivery, and gets the
rent of every stage back.

What the service can read: an order whose note is unspent, whose market was created before the order was made, and
whose address it knows. It knows an address if it is the platform's, if somebody gave it, or if a public order on
the ledger names it. So what the service does is decided by two things only: the ledger, and what it was told.

## 3. What it keeps

- **The master secret.** One for all markets. From it the service derives its own key pair (the viewing key every
  market's notes are encrypted to, and the wallet that pays for deliveries) and the pool key of every state of every
  market. Nothing derived is stored.
- **Two small files** in its work folder, because no ledger holds them: the addresses it was given, and the payments
  asked for and not yet made.
- **Nothing else.** The order book, the tree and every market's state are read again from the ledger at each start.
  In this run the service is stopped without warning and started again, and knows what it knew.

The witness of a proof holds every private number of a transition. The service removes it as soon as the proof is
made; the gate checks that none is left.

## 4. What the service must be trusted with, and what it cannot do

**It cannot take anything.** Every transition needs a proof of the market relation of V49A for exactly the state
the program stored, and the program writes the statement itself. A fill pays the address the order names and nobody
else, at a price inside the order's limit, no later than its last slot. A fee ledger is paid to the address fixed at
creation. Liquidity cannot be taken out by anybody. The service holds no key that can move a note on its own.

**It sees everything of the markets it runs.** Whoever holds the master secret can read every reserve, every fee
ledger, every order's terms and amount, and every shielded address given to the service. The pool hides this from
the public, not from the service. A shielded address is not a wallet address, but it is the same for all orders of
its owner.

**It decides who is served, and in what order.** It can leave an order unfilled, and it could fill orders in
another order than oldest first: the proof does not fix the order of fills. An order nobody fills is not lost: after
its last slot its maker takes it back through the refund door, with a transaction she builds herself. No service
and no market account is needed for that. Five orders of this run end that way.

**If the service stops, trading stops; nothing is lost.** Orders lapse and are paid back. If the master secret is
lost for good, the markets it ran cannot be run by anybody again: their liquidity stays locked, as it always is,
and nobody can trade against it. The master secret needs a backup that is as safe as the secret.

**The key schedule cannot be changed after the opening.** Each pool key is the successor of the one before. Whoever
learns the master, or one pool key, can read that market from then on. There is no way to move a market to a fresh
key. This was so in V49A and V49B; with one long-lived master it matters more. It is listed in section 8.

**The program does not know the service.** A creator can open her market with a key of her own instead (the third
market of this run does). The service cannot open the state of such a market and leaves it alone: no quote, no
fill, no payment. Orders sent to it lapse and are paid back.

## 5. What other people's bytes can do to it

The service reads a ledger anybody can write to. Four things a stranger tries in this run:

- A lamport for a market's address with a body like a creator's, before the creator deposits. The service keeps it
  among that address's notes; the opening uses the two notes the market account names, so it changes nothing.
- An order whose body names 99 bytes that are no address. The service reads past it.
- An order that pays an address nothing can be encrypted to. This one passes every check until the service builds
  the fill; then the pool's own library refuses. Without a guard the service would stop at that order in every
  turn, and one small deposit would halt every market. The service catches the failure, sets the order aside for
  as long as the process lives, and goes on to the next order in the same turn.
- An order so small that its fee is below the least fee. It is left alone, lapses, and is paid back. Without a
  least fee anybody could make the service pay 5,000 lamports and three transactions for each lamport of fee.

Giving the service a wrong address does no harm: an address only lets it read notes that commit to that address.

## 6. What the run shows

Three markets, fifteen orders (eight from shielded notes, seven by public deposit), three stray deposits. 101 lines
of script, 91 instructions on the ledger, 79 notes, 24 turns of the service in four lives of two copies.

| What happens | What it shows |
|---|---|
| The service proves two openings; the creator delivers them | she never holds a key of a market |
| An opening delivered after its 32 slots | refused at the first instruction (7422); nothing lands; she asks again |
| An order waits for its market to be opened | it is filled in the first turn after the opening |
| Alice's order before she gives her address | not read; read and filled once she has |
| Alice's order at exactly the quoted price, with 24 slots left | filled; its window ends at its last slot |
| Alice's sale two percent above the price | waits; filled after a larger buy has moved the price |
| An order good for one slot only | the next turn comes too late; it is not touched, and is paid back |
| Bob's order at a price nobody sells at | read and left alone; paid back after its last slot |
| Carol does not give her address | not read; paid back after its last slot |
| Carol makes a new order and gives her address at once | the service reads the ledger first; filled next turn |
| Two copies prepare the same fill | the second lands; the first's door is refused (7435); it recovers |
| The service is stopped without warning | started again, it reports the same state, a pending payment included |
| The service is stopped during a delivery | its half-written stage is taken back; the fill is delivered |
| A door is lost on the way | the stage is taken back; the fill is delivered in the next turn |
| The fill that completes the curve | the market graduates; what the curve did not take goes back |
| Two orders that can both be filled | the older one first, the other in the next turn |
| Eight payments asked for | two paid; six dropped, for four different reasons |
| The creator opens the third market herself | the service leaves it alone |

A separate checker, which shares no code with the service, states the policy of section 2 in its own words and
numbers. For each of the 101 lines it says what the service must answer, and for each of the 24 turns what it must
do. It computes every market's state with its own arithmetic, derives every pool key from the master with its own
SHA-256 and Poseidon, rebuilds 20 statements from the ledger, decrypts 15 checkpoints and opens 17 payments.

A transaction of the common format holds 1232 bytes. The largest of this run, with a compute unit limit and a
price: stage begin 1232, order from shielded notes 1224, market door 988, stage write 799, public order 705,
refund door 559, create market 547, stage cancel 288. The compute units of your run are in `evidence/postcheck.txt`.

## 7. What this run does not show

- **A real ledger.** Mollusk checks no signature, charges no transaction fee, has no size limit and no blocks. The
  harness lets each wallet hand in only what it signs, and the checker sizes every transaction, but a signed run
  against a validator is still to come.
- **A shared tree.** Here every change of the shielded tree goes through the GHOST program. On the real pool other
  rings change the same tree, and the service needs every change, from an indexer it must be able to trust or
  check. The pool keeps one root for each slot: a proof made against a root dies if the tree changes again in that
  slot. The service's answer is the one this run exercises: take the stage back and prove again.
- **Finality.** The service acts on what the ledger says now. What it must do when the ledger takes something back
  is not built.
- **Who may talk to it.** The six commands arrive on a pipe. A real service needs a front door: who may ask, how
  often, and over what channel a shielded address or a quote travels.
- **A quote is a look inside.** The pool's state is private on the ledger, but two quotes are enough to work out
  the reserves. How coarse a quote should be is in section 8.
- **Load.** One delivery a turn, one prover, a book of a dozen orders.
- **A prover that fails.** If the pool's prover gives no proof the service stops. Started again it recovers, as
  shown; it does not wait and retry on its own.
- **Proving keys.** The two verifying keys inside the program are seeded test keys. A ceremony and an independent
  audit of the relations, the program and this service have not happened. Neither this gate nor its author can
  stand in for them.
- **Hidden from whom.** Amounts and reserves are hidden from the public. A public deposit shows its wallet and its
  amount. The service sees everything. This is confidential, not anonymous.

## 8. What is yours to decide

1. **Who runs the service and keeps the master secret**, where its backup is, and who can reach it.
2. **Whether a second copy runs.** It is safe: the program refuses whichever comes second. A standby copy needs the
   two small files as well, or it reads public orders only.
3. **The least fee.** 30,000 lamports here: about what a delivery costs the service.
4. **How coarse a quote is**, and who may ask for one.
5. **The order of fills.** Oldest first as built; the proof does not enforce it.
6. **Markets opened by their creator alone.** The program allows them and the service ignores them. The launchpad
   can list only markets the service runs, or the program can be changed to refuse such an opening.
7. **A way to change a market's key.** There is none. If one is wanted it is a change to the relation, and it
   should be decided before the audit.
8. Still open from before: cancelling an order before its last slot; what "taxes" means beyond the three fee
   tiers; pair tokens other than SOL; which relations go to the audit; and the questions for Helius (how a ring is
   activated on the real pool, who creates the pool's vault for a new token, the ring's settings).

## 9. What is in the candidate

- `host/src/service.rs`: the service. `host/src/core.rs`: what the service and a client both need (wire formats,
  the launch profile's arithmetic, notes, witnesses, calls to the provers). `host/src/bin/ghost-service.rs`: four
  lines that put the two together.
- `host/tests/market_service.rs`: the ledger and the clients. It includes `core.rs` and nothing of the service.
- `check.py`: the separate checker. `snapshots/script.tsv`: the 101 lines, each with the service's answer.
- `work/service-a`, `work/service-b`, `work/clients`: the 24 application proofs of the run with their statements,
  and the service's two files. `fixtures/master.txt`: the test master secret, which is no secret.
- `evidence/`: the logs, the checker's verdict, `gate-status.json`, and `v50a-results.sha256`, which seals it all.
- `program/`, `verifier/`, `sbf/`, `circuit/`, `refund/`, `MARKET-DOOR.md`, `MARKET-PROGRAM.md`: from V49B, unchanged.
V50A_NOTES
cat > "$C/host/src/core.rs" <<'V50A_CORE_RUST'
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
/// The wallet's own number for a mint: it is not part of a note. This gate's tokens have the first byte of their
/// synthetic mint as that number; on a live pool it is what the pool's registry of token mints says.
fn mint_of(base:&[u8;32])->Mint{Mint::new(Address::new_from_array(*base),u64::from(base[0]))}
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
struct Wallet{keys:ShieldedKeypair,address:ShieldedAddress,solana:Pubkey,key:NullifierKey}
fn wallet(seed:[u8;32])->Wallet{
    let k=Keypair::new_from_array(seed);let keys=ShieldedKeypair::from_keypair(&k).unwrap();let address=keys.shielded_address().unwrap();
    assert_eq!(address.solana_address().unwrap().to_bytes(),k.pubkey().to_bytes());let key=NullifierKey::from_secret(*keys.nullifier_key.secret());
    Wallet{keys,address,solana:k.pubkey(),key}
}
/// A market: its address is a program address of GHOST for its mint, and owns the market's notes. The nullifier
/// secret is the public constant zero, so only a signature of the program address can authorize a spend. What is
/// sent to a market is encrypted to the viewing key of the service: that is how the service reads an order. The
/// relations know neither that key nor the service.
#[derive(Clone)]
struct Market{base:[u8;32],mint:Mint,address:ShieldedAddress,solana:Pubkey,bump:u8}
fn market_key()->NullifierKey{let key=NullifierKey::from_secret([0;31]);assert_eq!(key.pubkey().unwrap(),spr_interface::ZERO_NULLIFIER_PUBKEY);key}
fn market_at(base:&[u8;32],service:&ShieldedAddress)->Market{
    let (a,bump)=Address::find_program_address(&[POOL_SEED,base],&Address::new_from_array(RING));
    let address=ShieldedAddress::for_pda(&a,market_key().pubkey().unwrap(),service.viewing_pubkey);assert_eq!(address.solana_address().unwrap(),a);
    Market{base:*base,mint:mint_of(base),address,solana:key_of(&a),bump}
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
V50A_CORE_RUST
cat > "$C/host/src/service.rs" <<'V50A_SERVICE_RUST'
// V50A: the service. It lets anybody trade on a market of GHOST without holding a key of it.
//
// What it knows: one master secret, the program's id, the platform's shielded address, what the ledger tells it and
// what clients tell it through commands. Nothing of any plan. From the master it derives its own key pair (the
// viewing key every market's notes are encrypted to, and the wallet that pays for what it delivers) and every pool
// key of every market it opened; everything else it reads from the ledger again whenever it starts. It keeps two
// things on disk that no ledger holds: the shielded addresses traders gave it, and the fee payments asked for.
//
// What it does, when it is told to work (TICK):
//   - reads every instruction the ledger took since it last looked: markets created, notes deposited, orders made,
//     stages and doors, and follows the shielded tree leaf by leaf;
//   - cancels any stage its wallet still owns (a crash or a lost transaction leaves one), so the rent comes back;
//   - pays a fee ledger somebody asked for, if at least the least fee is owed; otherwise
//   - fills the oldest order on the ledger that it can read and that the rules accept now: the order's limit at the
//     pool's price, its last slot, the amounts, and a fee of at least the least fee the service works for. One
//     delivery per TICK: the application proof from the circuit tool, the pool proof from the pool's prover, a
//     stage, and the market door. An order whose fill cannot be built at all is set aside for as long as the
//     process lives: one order must not stop the service.
// On request it prepares the opening of a market for its creator (OPENING), who alone can deliver it; quotes what
// an order would be filled at (QUOTE); and takes a shielded address (REGISTER), without which an order made from
// shielded notes cannot be read.
//
// What it cannot do is the relation's and the program's business, not this file's: fill beyond a limit or after a
// last slot, pay anybody but the address an order names, take liquidity out, stop a refund.
struct Link{input:std::io::Lines<std::io::StdinLock<'static>>,out:std::io::Stdout}
impl Link{
    fn line(&mut self)->String{self.input.next().expect("the other side closed the link").expect("a line")}
    fn say(&mut self,text:&str){use std::io::Write;writeln!(self.out,"{text}").unwrap();self.out.flush().unwrap();}
    fn ask(&mut self,question:&str)->String{self.say(question);self.line()}
    fn slot(&mut self)->u64{self.ask("?SLOT").parse().expect("a slot")}
    /// An account as the ledger holds it: owner, lamports, data. None for an address nothing was ever sent to.
    fn account(&mut self,key:&Pubkey)->Option<(Pubkey,u64,Vec<u8>)>{
        let a=self.ask(&format!("?ACCOUNT {}",hex(key.as_ref())));if a=="NONE"{return None}let mut p=a.split(' ');
        Some((Pubkey::new_from_array(unhex32(p.next()?)?),p.next()?.parse().ok()?,match p.next()?{"-"=>vec![],d=>unhex(d)?}))
    }
    /// Every instruction the ledger took from position `cursor` on, in order, with the slot it landed in.
    fn log(&mut self,cursor:usize)->Vec<(u64,Instruction)>{
        let n:usize=self.ask(&format!("?LOG {cursor}")).parse().expect("a count");
        (0..n).map(|_|{let l=self.line();let (slot,ix)=l.split_once(' ').expect("slot and instruction");(slot.parse().expect("a slot"),ix_of(ix).expect("an instruction"))}).collect()
    }
    /// The stages a wallet owns right now.
    fn stages(&mut self,owner:&Pubkey)->Vec<(Pubkey,Vec<u8>)>{
        let n:usize=self.ask(&format!("?STAGES {}",hex(owner.as_ref()))).parse().expect("a count");
        (0..n).map(|_|{let l=self.line();let (k,d)=l.split_once(' ').expect("address and data");(Pubkey::new_from_array(unhex32(k).expect("an address")),unhex(d).expect("data"))}).collect()
    }
    /// Hands instructions to the ledger, in order. Each comes back as the compute units it took, or as the reason it
    /// did not land; nothing after the first that does not land is tried.
    fn submit(&mut self,label:&str,ixs:&[Instruction])->Vec<Result<u64,String>>{
        self.say(&format!("?SUBMIT {} {label}",ixs.len()));for ix in ixs{self.say(&ix_line(ix));}
        (0..ixs.len()).map(|_|{let l=self.line();match l.strip_prefix("OK "){Some(cu)=>Ok(cu.parse().expect("compute units")),None=>Err(l)}}).collect()
    }
}
/// A market as the service follows it: where on the ledger it was created, every note deposited for its address
/// whose body is a blinding (its creator's two are among them), and the leaf of its first reserve note.
struct Listing{market:Market,creator_wallet:Pubkey,created:usize,creation:Vec<WalletUtxo>,reserve_leaf:Option<u64>}
/// What a listing's account says now, and what the service's key opens of it.
struct Opened{config:[Field;8],bps:u64,state:State,salt:Field,notes:Vec<WalletUtxo>}
/// An order the service can read: where it stands on the ledger, whose market it is for, its note and its terms.
struct Booked{seq:(usize,usize),listing:usize,note:WalletUtxo,order:Order}
/// A note the service's key opens, that carries terms, and that commits to an address the service does not know.
struct Unread{seq:(usize,usize),index:u64,slot:Slot,commitment:[u8;32]}
/// Why a transition was not prepared: the relation refuses it, which is the transition's own fault and will not
/// change; or something the service depends on failed, which may.
enum Fault{Refused,Failed(String)}
struct Service{master:[u8;32],me:Wallet,platform:ShieldedAddress,xark:PathBuf,circuit:PathBuf,work:PathBuf,least_fee:u64,e:Env,prover:ProverClient,
    tree:Tree,cursor:usize,listings:Vec<Listing>,book:Vec<Booked>,unread:Vec<Unread>,known:Vec<ShieldedAddress>,claims:Vec<([u8;32],bool)>,stages:BTreeMap<(Pubkey,[u8;32]),Vec<u8>>,
    spent:HashSet<[u8;32]>,set_aside:HashSet<[u8;32]>,proofs:u64}
impl Service{
    fn new(master:[u8;32],platform:ShieldedAddress,xark:PathBuf,circuit:PathBuf,work:PathBuf,least_fee:u64)->Self{
        fs::create_dir_all(&work).expect("the work folder");let me=wallet(service_identity(&master));
        let mut s=Service{master,me,platform,xark,circuit,work,least_fee,e:env(),prover:local_prover(),tree:Tree::new(),cursor:0,listings:vec![],book:vec![],unread:vec![],known:vec![platform],claims:vec![],stages:BTreeMap::new(),
            spent:HashSet::new(),set_aside:HashSet::new(),proofs:0};
        // What no ledger holds: the addresses given to the service, and the payments asked for.
        for l in fs::read_to_string(s.work.join("addresses.txt")).unwrap_or_default().lines(){if let Some(a)=address_of(l){if !s.known.contains(&a){s.known.push(a);}}}
        for l in fs::read_to_string(s.work.join("claims.txt")).unwrap_or_default().lines(){if let Some((m,w))=l.split_once(' '){if let Some(m)=unhex32(m){s.claims.push((m,w=="platform"));}}}
        s
    }
    fn keep_claims(&self){fs::write(self.work.join("claims.txt"),self.claims.iter().map(|(m,p)|format!("{} {}\n",hex(m),if *p{"platform"}else{"creator"})).collect::<String>()).expect("the work folder");}
    fn mints(&self)->Vec<Mint>{std::iter::once(Mint::SOL).chain(self.listings.iter().map(|l|l.market.mint)).collect()}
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
    /// The outputs of a pool transaction become the next leaves, and its inputs are spent.
    fn transacted(&mut self,seq:usize,d:&TransactIxData,scan:bool)->u64{
        let first=self.tree.leaves;let mints=self.mints();
        for input in &d.inputs{self.spent.insert(input.nullifier_hash);self.book.retain(|b|b.note.nullifier!=input.nullifier_hash);}
        for (j,o) in d.outputs.iter().enumerate(){
            let index=self.tree.leaves;self.tree.append(&o.utxo_hash);if !scan{continue}
            if let Some(slot)=guarded(||open_slot(&self.me.keys,&mints,d,j)){
                match self.recognise(&slot,&o.utxo_hash,index,seq){Some((l,n,order))=>{self.book_order((seq,j),l,n,order);}None=>if slot.terms.is_some(){self.unread.push(Unread{seq:(seq,j),index,slot,commitment:o.utxo_hash});}}
            }
        }
        first
    }
    /// One instruction of the ledger, in order. The tree is followed from what the pool itself used; everything
    /// read beyond that is somebody else's bytes, and a reading that fails found nothing.
    fn read(&mut self,seq:usize,ix:&Instruction){
        if ix.program_id!=self.e.app||ix.data.is_empty(){return}let d=&ix.data;
        match d[0]{
            // A market is created: the service follows every market whose address is the program address of its mint.
            4 if ix.accounts.len()==5=>{let mint=ix.accounts[2].pubkey.to_bytes();let m=market_at(&mint,&self.me.address);
                if m.solana==ix.accounts[0].pubkey&&self.listing_of(&mint).is_none(){self.listings.push(Listing{market:m,creator_wallet:ix.accounts[1].pubkey,created:seq,creation:vec![],reserve_leaf:None});}}
            // A deposit: every entry is a leaf. An entry whose body the service's key opens is a note of a creation
            // or an order.
            2 if d.len()>2=>{let Ok(x)=RingDepositIxData::deserialize(&d[2..]) else{return};let mut at=4;let mut assets=Vec::new();
                for k in &x.assets{match k{DepositAssetKind::Sol=>{assets.push([0u8;32]);at+=2;}DepositAssetKind::Spl{..}=>{assets.push(ix.accounts.get(at+1).map(|m|m.pubkey.to_bytes()).unwrap_or([0;32]));at+=4;}}}
                for (j,en) in x.deposits.iter().enumerate(){
                    let asset=assets.get(usize::from(en.asset_index)).copied().unwrap_or([0;32]);let index=self.tree.leaves;
                    self.tree.append(&guarded(||Some(deposit_leaf(&asset,en.amount,&en.ring_data_hash,&en.owner_utxo_hash))).unwrap_or([0;32]));
                    let entry=Entry{amount:en.amount,ring_data_hash:&en.ring_data_hash,owner_utxo:&en.owner_utxo_hash,body:&en.encrypted};
                    let mint=if asset==[0;32]{Mint::SOL}else{mint_of(&asset)};
                    let Some(plain)=guarded(||open_entry(&self.me.keys,&entry)) else{continue};
                    for l in 0..self.listings.len(){
                        if self.listings[l].created>=seq{continue}let address=self.listings[l].market.address;
                        if let Some(n)=guarded(||scan_creation(&plain,&address,mint,&entry,index)){self.listings[l].creation.push(n);}
                        else if let Some((n,order))=guarded(||scan_deposit(&plain,&address,mint,&entry,index)){self.book_order((seq,j),l,n,order);self.learn(order.pay);}
                    }
                }}
            // A pool transaction of owners: its outputs are leaves, and one of them may be an order.
            3 if d.len()>2=>{if let Ok(x)=TransactIxData::deserialize(&d[2..]){self.transacted(seq,&x,true);}}
            // Stages, as the ledger builds them: a door's pool transaction is in its stage and nowhere else.
            5 if d.len()>=43&&!ix.accounts.is_empty()=>{let (owner,digest)=(ix.accounts[0].pubkey,d[1..33].try_into().unwrap());self.stages.insert((owner,digest),d[43..].to_vec());}
            6 if d.len()>35&&!ix.accounts.is_empty()=>{if let Some(b)=self.stages.get_mut(&(ix.accounts[0].pubkey,d[1..33].try_into().unwrap())){b.extend_from_slice(&d[35..]);}}
            7 if d.len()==33&&!ix.accounts.is_empty()=>{self.stages.remove(&(ix.accounts[0].pubkey,d[1..33].try_into().unwrap()));}
            // A door passed: the staged pool transaction settled. Its first two outputs are a market's new reserve notes.
            8|9 if d.len()>=33&&ix.accounts.len()>=2=>{let payer=if d[0]==8{ix.accounts[1].pubkey}else{ix.accounts[0].pubkey};
                let Some(pay)=self.stages.remove(&(payer,d[1..33].try_into().unwrap())) else{return};if pay.len()<PROOF_BYTES{return}let Ok(x)=TransactIxData::deserialize(&pay[PROOF_BYTES..]) else{return};
                let first=self.transacted(seq,&x,false);
                if d[0]==8{let market=ix.accounts[0].pubkey;if let Some(l)=self.listings.iter_mut().find(|l|l.market.solana==market){l.reserve_leaf=Some(first);}}}
            _=>{}
        }
    }
    fn sync(&mut self,link:&mut Link){for (_,ix) in link.log(self.cursor){let seq=self.cursor;self.cursor+=1;self.read(seq,&ix);}}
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
    /// Both proofs of one transition and the instructions that deliver it: the stage, then the door. `subject` is
    /// what the transition is about: the order note of a fill, or which fee ledger a claim pays.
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
        let (_,_,tree_data)=link.account(&self.e.tree).ok_or(Fault::Failed("no tree account".to_string()))?;let (leaves,history,root,nf_root)=tree_state(&tree_data,&self.e.tree);
        if (leaves,root)!=(self.tree.leaves,self.tree.root()){return Err(Fault::Failed("the tree on the ledger is not the tree read from its instructions".to_string()))}
        let key=market_key();let d=prove_ring(&self.prover,&op.built.proof_inputs,&spend_proofs(inputs,&self.tree,history,nf_root),None,&Keys(vec![&key]));self.proofs+=1;
        let pay=payload(&wire[..PROOF_BYTES],&d.serialize().map_err(|e|Fault::Failed(format!("{e:?}")))?);let digest=digest_of(&pay);
        let mut ixs=staging(&self.e,payer,&pay,slot+32);ixs.push(market_door(&self.e,&market.solana,payer,&digest,&fresh_of(&public),&door_accounts(&self.e,payer,&market.solana,&d)));Ok(ixs)
    }
    /// TICK: read the ledger, clear what was left behind, and deliver at most one transition.
    fn tick(&mut self,link:&mut Link)->String{
        self.sync(link);let slot=link.slot();let me=self.me.solana;let mut said=Vec::new();
        let stale=link.stages(&me);
        if !stale.is_empty(){
            let ixs:Vec<Instruction>=stale.iter().filter(|(_,d)|d.len()>=72).map(|(_,d)|cancel(&self.e,&me,&d[40..72].try_into().unwrap())).collect();
            let done=link.submit("cancel",&ixs).iter().filter(|r|r.is_ok()).count();said.push(format!("cancelled={done}"));self.sync(link);
        }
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
                Err(Fault::Refused)=>{self.claims.remove(0);self.keep_claims();said.push(format!("refused={name}"));said.join(" ")}
                Err(Fault::Failed(why))=>{said.push(format!("not_prepared={name} why={}",why.replace(' ',"_")));said.join(" ")}
                Ok(ixs)=>{let results=link.submit(&name,&ixs);self.report(said,&name,results,|s|{s.claims.remove(0);s.keep_claims();})}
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
            let mut inputs=o.notes.clone();inputs.push(b.note.clone());let (config,salt,leaf,subject)=(o.config,o.salt,b.note.leaf_index,b.note.utxo_hash);let name=format!("fill-{leaf}-v{}-s{slot}",row.version);
            match self.prepare(link,l,&row,config,&inputs,salt,&me,None,slot,&subject,&name){
                // An order the relation refuses although the numbers accept it is set aside: it can be paid back.
                Err(Fault::Refused)=>{self.set_aside.insert(subject);said.push(format!("set_aside={leaf}"));continue}
                Err(Fault::Failed(why))=>{said.push(format!("not_prepared={name} why={}",why.replace(' ',"_")));return said.join(" ")}
                Ok(ixs)=>{let results=link.submit(&name,&ixs);return self.report(said,&name,results,|_|{})}
            }
        }
        said.push("idle".to_string());said.join(" ")
    }
    /// What a delivery came to. The ledger is read again either way: what landed is what counts.
    fn report(&mut self,mut said:Vec<String>,name:&str,results:Vec<Result<u64,String>>,landed:impl FnOnce(&mut Self))->String{
        match results.iter().find_map(|r|r.as_ref().err()){
            None=>{landed(self);said.push(format!("delivered={name}"))}
            Some(why)=>said.push(format!("not_landed={name} why={}",why.replace(' ',"_")))}
        said.join(" ")
    }
    /// OPENING: both proofs of a market's opening, and the instructions its creator must deliver herself. The
    /// service needs the two notes she deposited, which it reads from her deposit, and nothing else of hers.
    fn opening(&mut self,link:&mut Link,mint:&[u8;32])->Result<Vec<Instruction>,String>{
        self.sync(link);let slot=link.slot();let l=self.listing_of(mint).ok_or("no such market")?;let li=&self.listings[l];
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
        self.sync(link);let slot=link.slot();let Some(o)=self.listing_of(mint).and_then(|l|self.opened(link,l)) else{return "NO-QUOTE not_open".to_string()};
        match trade_row(&o.state,o.bps,&any_order(side,&self.platform),amount,[slot,slot]){
            Some(r) if r.delta[1]<self.least_fee=>"NO-QUOTE too_small".to_string(),
            Some(r)=>format!("QUOTE out={} fee={} price={} change={} graduates={}",r.delta[0],r.delta[1],price_of(&r),r.change,r.flags[6]),None=>"NO-QUOTE not_fillable".to_string()}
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
        format!("STATUS read={} leaves={} markets={} open={open} orders={} unread={} addresses={} asked={} set_aside={} pool_proofs={}",self.cursor,self.tree.leaves,self.listings.len(),self.book.len(),self.unread.len(),self.known.len(),self.claims.len(),self.set_aside.len(),self.proofs)
    }
}
fn address_of(line:&str)->Option<ShieldedAddress>{let b:[u8;ADDRESS_BYTES]=unhex(line)?.try_into().ok()?;ShieldedAddress::from_bytes(&b).ok()}
/// The service's loop: one command a line, one answer a line (an opening is followed by its instructions).
fn serve(){
    let a:Vec<String>=std::env::args().collect();
    if a.len()!=7{eprintln!("usage: ghost-service <master secret file> <platform address> <circuit tool> <market relation folder> <work folder> <least fee in lamports>");std::process::exit(2);}
    let master:[u8;32]=unhex32(fs::read_to_string(&a[1]).expect("the master secret file").trim()).expect("32 bytes in hex");
    let mut s=Service::new(master,address_of(&a[2]).filter(sound).expect("the platform's shielded address"),PathBuf::from(&a[3]),PathBuf::from(&a[4]),PathBuf::from(&a[5]),a[6].parse().expect("the least fee"));
    let mut link=Link{input:std::io::stdin().lines(),out:std::io::stdout()};
    link.say(&format!("=READY wallet={} address={}",hex(s.me.solana.as_ref()),hex(&s.me.address.to_bytes())));
    loop{
        let line=link.line();let mut p=line.split(' ');let mint=|x:Option<&str>|x.and_then(unhex32);
        let answer=match p.next().unwrap_or(""){
            "TICK"=>s.tick(&mut link),
            "REGISTER"=>s.register(&mut link,p.next().unwrap_or("")),
            "OPENING"=>match mint(p.next()){None=>"NOT-READY no_such_market".to_string(),Some(m)=>match s.opening(&mut link,&m){
                Ok(ixs)=>{link.say(&format!("=OPENING {}",ixs.len()));for ix in &ixs{link.say(&ix_line(ix));}continue}Err(why)=>format!("NOT-READY {}",why.replace(' ',"_"))}},
            "CLAIM"=>match mint(p.next()){None=>"NO-SUCH-MARKET".to_string(),Some(m)=>s.claim(&mut link,&m,p.next().unwrap_or(""))},
            "QUOTE"=>match (mint(p.next()),p.next().and_then(|x|x.parse().ok()),p.next().and_then(|x|x.parse().ok())){(Some(m),Some(side),Some(amount))=>s.quote(&mut link,&m,side,amount),_=>"NO-QUOTE not_a_question".to_string()},
            "STATUS"=>s.status(&mut link),
            "QUIT"=>{link.say("=BYE");return}
            _=>"NOT-A-COMMAND".to_string()
        };
        link.say(&format!("={answer}"));
    }
}
V50A_SERVICE_RUST
cat > "$C/host/src/bin/ghost-service.rs" <<'V50A_BINARY_RUST'
//! V50A: the GHOST service as a program of its own. It shares its first part with any client of GHOST (wire formats,
//! notes, relations, provers) and holds the service itself in its second. Synthetic keys; never deploy.
#![allow(dead_code,unused_imports)]
include!("../core.rs");
include!("../service.rs");
fn main(){serve()}
V50A_BINARY_RUST
cat > "$C/host/tests/market_service.rs" <<'V50A_HOST_RUST'
//! V50A: the service of GHOST as a process of its own, under Mollusk with the released shielded pool program and
//! the GHOST program of V49B, unchanged. Synthetic keys and assets; never deploy.
//!
//! This file is the ledger and the clients. It starts the service (src/bin/ghost-service.rs) as a separate program
//! and talks to it through two pipes; it shares the common code (src/core.rs) with it and none of the service's
//! own (src/service.rs). The service is given one file with a master secret, the platform's shielded address and
//! the least fee it works for. Everything else it reads from this ledger, which answers five questions: the slot,
//! an account, the instructions that landed, the stages a wallet owns, and what became of instructions handed in.
//!
//! The clients: a creator who creates three markets, deposits their supply, and delivers the opening the service
//! proved for two of them (she opens the third with a key of her own, and the service leaves it alone); alice and
//! carol, who trade from shielded notes; bob, who buys from a public wallet and sells what he was paid; a stranger
//! who tries what a stranger can try; a relayer who pays for other people's transactions. Makers whose orders
//! lapse are paid back through the refund door by a transaction they build themselves, without the service.
//!
//! The service is stopped without warning, started again, stopped in the middle of a delivery, has a door lost on
//! the way, and runs once as two copies racing for the same order.
//!
//! Limits of this harness: Mollusk takes signer flags at face value (this file lets a process hand in only what
//! its own wallet signs), charges no transaction fee, has no transaction size limit and hands back the prior
//! accounts when an instruction fails. The pool's protocol config and its token vaults are put in place by the
//! test. Every change of the shielded tree in this run goes through the GHOST program; on a pool shared with other
//! rings the service would need every change of the tree, from an indexer.
#![allow(dead_code,unused_imports)]
include!("../src/core.rs");
use mollusk_svm::{Mollusk,program::{loader_keys::{LOADER_V2,LOADER_V3},create_program_account_loader_v2,create_program_account_loader_v3,keyed_account_for_system_program}};
use solana_account::Account;
use spr_interface::state::{default_tree_fees,discriminator::{TREE_ACCOUNT_DISCRIMINATOR,PROTOCOL_CONFIG,RING_CONFIG},nullifier_tree_params,tree_account_size,ProtocolConfig,RingConfig,STATE_HEIGHT};
use std::io::{BufRead as _,BufReader,Write as _};
use std::process::{Child,ChildStdin,Command,Stdio};
use std::sync::mpsc::{channel,Receiver,RecvTimeoutError};

/// The three markets of this gate: (label, fee in basis points, base mint, name, symbol, metadata link). The mints
/// are synthetic addresses.
const MARKETS:[(&str,u64,[u8;32],&str,&str,&str);3]=[("t300",300,[71;32],"Ghost Three","GHTHREE","https://example.invalid/ghost-three.json"),
    ("t200",200,[72;32],"Ghost Two","GHTWO","https://example.invalid/ghost-two.json"),("t400",400,[73;32],"Ghost Four","GH400","")];
const T300:usize=0;const T200:usize=1;const T400:usize=2;
/// Who there is, each a synthetic key anyone can derive: the creator of the three tokens and the platform, whose
/// shielded addresses the fees are paid to; alice and carol, who trade from shielded notes and are never named;
/// bob, who buys from a public wallet; a relayer who pays for other people's transactions; a public wallet that
/// funds alice's and carol's first notes; the pool's ring-activation authority; and a stranger. The service is the
/// tenth: its keys come from the master secret, and this file derives them the way the service does.
const ROLES:[(&str,u8);9]=[("creator",171),("platform",172),("alice",173),("bob",174),("carol",180),("relayer",176),("funder",177),("governance",178),("stranger",179)];
const CREATOR:usize=0;const PLATFORM:usize=1;const ALICE:usize=2;const BOB:usize=3;const CAROL:usize=4;const RELAYER:usize=5;const FUNDER:usize=6;const GOVERNANCE:usize=7;const STRANGER:usize=8;const SERVICE:usize=9;
/// The least fee the service of this run works for, in lamports: a fill whose fee is less, and a fee ledger that
/// holds less, is left alone. A delivery costs the service the tree fee and three transactions.
const LEAST_FEE:u64=30_000;
const WALLET:u64=400_000_000_000;
const SOL9:u64=1_000_000_000;
/// The master secret of the test service. It is a fixture of this candidate and no secret at all.
fn master()->[u8;32]{Sha256::hashv(&[b"GHOST V50A fixture: the master secret of the test service"]).unwrap()}
/// Blindings, nonces and seeds of the clients must be unguessable in use. Here they are derived from fixed labels
/// so that every run makes the same notes; 31 bytes of SHA-256 are below the field modulus.
fn prf_bytes(label:&str,n:u64)->[u8;32]{let mut h=Sha256::hashv(&[b"GHOST V50A fixture",label.as_bytes(),&n.to_le_bytes()]).unwrap();h[0]=0;h}
fn prf64(label:&str,n:u64)->u64{u64::from_be_bytes(prf_bytes(label,n)[24..].try_into().unwrap())}

type Accounts=Vec<(Pubkey,Account)>;
fn acct(owner:Pubkey,data:Vec<u8>,lamports:u64)->Account{Account{owner,data,lamports,executable:false,rent_epoch:0}}
fn get<'a>(a:&'a Accounts,k:&Pubkey)->&'a Account{&a.iter().find(|(p,_)|p==k).unwrap().1}
/// An address nobody has funded is an empty system account with no lamports.
fn peek(a:&Accounts,k:&Pubkey)->Account{a.iter().find(|(p,_)|p==k).map(|(_,v)|v.clone()).unwrap_or_default()}
fn token(a:&Account)->u64{assert_eq!(a.data.len(),165);u64::from_le_bytes(a.data[64..72].try_into().unwrap())}
fn total(a:&Accounts)->u128{a.iter().map(|(_,v)|v.lamports as u128).sum()}
fn with(a:&Accounts,ix:&Instruction)->Accounts{let mut b=a.clone();for m in &ix.accounts{if !b.iter().any(|(k,_)|*k==m.pubkey){b.push((m.pubkey,Account::default()));}}b}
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
struct Tables{ix:String,accounts:String,lamports:String,tokens:String,records:String,leaves:String,refused:String,script:String}
/// The simulated ledger, and what the clients of this run know of it.
struct World{m:Mollusk,e:Env,a:Accounts,slot:u64,log:Vec<(u64,Instruction)>,tree:Tree,leaves:Vec<[u8;32]>,history:u64,changed:Option<u64>,nf_root:[u8;32],snap:PathBuf,names:HashSet<String>,
    w:Vec<Wallet>,roles:Vec<(String,Pubkey)>,tokens:Vec<(String,Pubkey)>,markets:Vec<Market>,mints:Vec<Mint>,stage_order:Vec<Pubkey>,
    notes:Vec<Noted>,orders:Vec<Made>,held:Vec<Vec<WalletUtxo>>,own_key:Vec<Option<Field>>,landed:Option<Landed>,t:Tables,events:usize,counts:BTreeMap<&'static str,u64>}

// ---------------------------------------------------------------------------------------------------------------
// The ledger.
// ---------------------------------------------------------------------------------------------------------------
/// The leaves a ring deposit makes, from the instruction alone.
fn deposit_leaves(ix:&Instruction)->Vec<[u8;32]>{
    let x=RingDepositIxData::deserialize(&ix.data[2..]).unwrap();let mut at=4;let mut assets=Vec::new();
    for k in &x.assets{match k{DepositAssetKind::Sol=>{assets.push([0u8;32]);at+=2;}DepositAssetKind::Spl{..}=>{assets.push(ix.accounts[at+1].pubkey.to_bytes());at+=4;}}}
    x.deposits.iter().map(|en|deposit_leaf(&assets[usize::from(en.asset_index)],en.amount,&en.ring_data_hash,&en.owner_utxo_hash)).collect()
}
/// A note of the ring with whatever its ring data commits to: what a deposit makes, whether or not it is an order.
fn raw_note(owner:&ShieldedAddress,key:&NullifierKey,mint:Mint,amount:u64,index:u64,blinding:[u8;32],ring_data:[u8;32])->WalletUtxo{
    let utxo=Utxo{owner:owner.signing_pubkey,asset:mint,amount,blinding,ring_program_id:Some(Address::new_from_array(RING)),data:Data::default()};let hash=utxo.hash(&owner.nullifier_pubkey,&[0;32],&ring_data,0).unwrap();
    WalletUtxo{utxo,nullifier_pubkey:owner.nullifier_pubkey,utxo_hash:hash,nullifier:key.nullifier(&hash,&blinding).unwrap(),tx_viewing_key:None,data_hash:None,ring_data_hash:(ring_data!=[0;32]).then_some(ring_data),tree_id:0,leaf_index:index,latest_tree_id:None,slot:0,tx_signature:Default::default(),slot_index:0}
}
impl World{
    fn at(&mut self,slot:u64){assert!(slot>=self.slot,"the clock does not run backwards");self.slot=slot;self.m.warp_to_slot(slot);self.m.sysvars.clock.unix_timestamp=NOW;}
    fn count(&mut self,what:&'static str)->u64{let n=self.counts.entry(what).or_default();*n+=1;*n}
    fn asset_name(&self,m:&Mint)->String{if *m==Mint::SOL{"sol".to_string()}else{MARKETS[self.markets.iter().position(|k|k.mint==*m).unwrap()].0.to_string()}}
    /// One line of the script: what somebody did or asked, and what came of it.
    fn said(&mut self,kind:&str,name:&str,detail:&str,answer:&str){
        writeln!(self.t.script,"{}\t{}\t{kind}\t{name}\t{detail}\t{answer}",self.events,self.slot).unwrap();self.events+=1;println!("GHOST V50A {} slot={} {name} {detail} -> {answer}",kind.to_uppercase(),self.slot);
    }
    /// A leaf of the tree, opened by somebody of this run.
    fn noted(&mut self,leaf:u64,made_by:&str,owner:String,note:WalletUtxo,what:&'static str){
        assert_eq!((note.leaf_index,Some(&note.utxo_hash)),(leaf,self.leaves.get(leaf as usize)),"{made_by}: the note at leaf {leaf} is the one the ledger holds there");
        assert!(!self.notes.iter().any(|n|n.leaf==leaf),"{made_by}: leaf {leaf} opened twice");self.notes.push(Noted{leaf,made_by:made_by.to_string(),owner,note,what});
    }
    /// Hands one instruction to the ledger. If it lands, the ledger keeps it, and everything this run records of it
    /// is written down: whom it named, what it carried, what it did to the tree and to every balance this run
    /// watches. If it does not, nothing of it is kept but the refusal.
    fn exec(&mut self,name:&str,ix:&Instruction)->Result<u64,String>{
        assert!(self.names.insert(name.to_string()),"{name} twice");
        let signers:Vec<Pubkey>=ix.accounts.iter().filter(|k|k.is_signer).map(|k|k.pubkey).collect();assert_eq!(signers.len(),1,"{name}: one wallet signs an instruction of this run");
        let by=self.roles.iter().find(|(_,k)|*k==signers[0]).map(|(n,_)|n.clone()).unwrap_or_else(||panic!("{name}: signed by a wallet nobody of this run holds"));
        let before=with(&self.a,ix);let kind=if ix.program_id==self.e.app{ix.data.first().copied().unwrap_or(0)}else{0};
        // A door settles what its stage holds: read before the door closes the stage.
        let staged=if matches!(kind,8|9){Some(peek(&before,&ix.accounts.last().unwrap().pubkey).data)}else{None};
        let r=self.m.process_instruction(ix,&before);
        if !(r.raw_result.is_ok()&&format!("{:?}",r.program_result)=="Success"){
            let why=format!("{:?}",r.raw_result);writeln!(self.t.refused,"{name}\t{}\t{by}\t{why}\t{}\t{}",self.slot,ix.data.len(),ix.accounts.len()).unwrap();fs::write(self.snap.join(format!("refused-{name}.ix.bin")),&ix.data).unwrap();
            println!("GHOST V50A REFUSED {name} slot={} by={by} {why}",self.slot);return Err(why)
        }
        let after:Accounts=before.iter().map(|(k,v)|(*k,r.get_account(k).unwrap_or(v).clone())).collect();assert_eq!(total(&before),total(&after),"{name}: lamports are conserved");
        let cu=r.compute_units_consumed;let seq=self.log.len();
        // What the instruction did to the tree, as anybody who follows the ledger reads it.
        let (made,moved):(Vec<[u8;32]>,Option<TransactIxData>)=match kind{
            2=>(deposit_leaves(ix),None),
            3=>{let x=TransactIxData::deserialize(&ix.data[2..]).unwrap();(x.outputs.iter().map(|o|o.utxo_hash).collect(),Some(x))}
            8|9=>{let pay=&staged.as_ref().unwrap()[ST_HEADER..];fs::write(self.snap.join(format!("{seq:03}-{name}.payload.bin")),pay).unwrap();
                let x=TransactIxData::deserialize(&pay[PROOF_BYTES..]).unwrap();(x.outputs.iter().map(|o|o.utxo_hash).collect(),Some(x))}
            _=>(vec![],None)};
        let first=self.tree.leaves;self.a=after;
        if !made.is_empty(){
            for h in &made{writeln!(self.t.leaves,"{}\t{}\t{name}\t{}",self.tree.leaves,self.slot,hex(h)).unwrap();self.tree.append(h);self.leaves.push(*h);}
            // The pool keeps one root for each slot: a second change of the tree in a slot takes the place of the first.
            if self.changed!=Some(self.slot){self.history+=1;self.changed=Some(self.slot);}
            assert_eq!(tree_state(&get(&self.a,&self.e.tree).data,&self.e.tree),(self.tree.leaves,self.history,self.tree.root(),self.nf_root),"{name}: the tree account holds exactly the leaves read from the instruction, under the root of this slot");
            fs::write(self.snap.join(format!("{seq:03}-{name}.tree.bin")),&get(&self.a,&self.e.tree).data).unwrap();
        }
        if let Some(x)=&moved{for (j,n) in x.inputs.iter().enumerate(){let key=pda::nullifier_pda(&self.e.tree,&n.nullifier_hash).0;let k=get(&self.a,&key);
            writeln!(self.t.records,"{name}\t{j}\t{}\t{}\t{}\t{}",hex(key.as_ref()),hex(&n.nullifier_hash),k.lamports,hex(&k.data)).unwrap();}}
        if matches!(kind,4|8){fs::write(self.snap.join(format!("{seq:03}-{name}.market.bin")),&get(&self.a,&ix.accounts[0].pubkey).data).unwrap();}
        if kind==5{self.stage_order.push(ix.accounts[1].pubkey);}
        for (what,key) in &self.roles{writeln!(self.t.lamports,"{name}\t{what}\t{}\t{}",peek(&before,key).lamports,peek(&self.a,key).lamports).unwrap();}
        for (what,key) in &self.tokens{writeln!(self.t.tokens,"{name}\t{what}\t{}\t{}",token(get(&before,key)),token(get(&self.a,key))).unwrap();}
        for (j,k) in ix.accounts.iter().enumerate(){writeln!(self.t.accounts,"{name}\t{j}\t{}\t{}\t{}",hex(k.pubkey.as_ref()),k.is_signer as u8,k.is_writable as u8).unwrap();}
        writeln!(self.t.ix,"{seq}\t{}\t{name}\t{by}\t{}\t{}\t{}\t{cu}",self.slot,hex(ix.program_id.as_ref()),ix.data.len(),ix.accounts.len()).unwrap();
        fs::write(self.snap.join(format!("{seq:03}-{name}.ix.bin")),&ix.data).unwrap();
        self.log.push((self.slot,ix.clone()));self.landed=None;
        match (kind,&moved){(8,Some(x))=>self.read_market_door(name,ix,x,first),(9,Some(x))=>self.read_refund_door(name,ix,x,first),_=>{}}
        Ok(cu)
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
            let result=&ix.data[ix.data.len()-128..];let hashes:Vec<[u8;32]>=x.outputs[2..].iter().map(|u|u.utxo_hash).collect();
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
        let n=refunded_note(&ix.data[73..105],&x.private_tx_hash,secret,&self.w[maker],asset,amount,&x.outputs[0].utxo_hash,first).unwrap_or_else(||panic!("{name}: the maker cannot open what was paid back"));
        let (seen,_)=scan(&self.w[maker].keys,&self.w[maker].address,Some(&self.w[maker].key),&[],&self.mints,x,0,first).unwrap_or_else(||panic!("{name}: the maker does not find what was paid back"));assert_eq!((seen.utxo_hash,seen.nullifier),(n.utxo_hash,n.nullifier));
        self.held[maker].push(n.clone());self.noted(first,name,role_name(maker).to_string(),n,"refund");self.orders[o].refunded=Some(name.to_string());
        self.landed=Some(Landed{market:mi,order:Some(o),paid:vec![(maker,amount,asset==Mint::SOL)]});
    }
    /// A client's own bundle: a stage and its door, in order. Nothing after the first that does not land is tried.
    fn submit(&mut self,name:&str,ixs:&[Instruction])->Result<(),String>{
        let mut writes=0;
        for ix in ixs{let n=match ix.data[0]{5=>format!("{name}.begin"),6=>{writes+=1;format!("{name}.write{}",writes-1)}7=>format!("{name}.cancel"),_=>format!("{name}.door")};self.exec(&n,ix)?;}Ok(())
    }
}

// ---------------------------------------------------------------------------------------------------------------
// The service, as a process.
// ---------------------------------------------------------------------------------------------------------------
struct Proc{name:String,child:Child,stdin:ChildStdin,rx:Receiver<String>,wallet:Pubkey}
/// What becomes of a delivery the service hands in: it lands; its door is lost on the way; or the process stops
/// after so many of its instructions landed.
#[derive(Clone,Copy,PartialEq,Debug)]
enum Fate{Land,Lose,Crash(usize)}
impl Proc{
    fn say(&mut self,l:&str){writeln!(self.stdin,"{l}").and_then(|_|self.stdin.flush()).unwrap_or_else(|e|panic!("the service {} does not listen: {e}",self.name));}
    fn hear(&mut self)->Option<String>{
        match self.rx.recv_timeout(std::time::Duration::from_secs(1800)){Ok(l)=>Some(l),Err(RecvTimeoutError::Disconnected)=>None,Err(RecvTimeoutError::Timeout)=>panic!("the service {} did not answer within half an hour",self.name)}
    }
    /// Stops the process at once, as a power cut would.
    fn kill(&mut self){let _=self.child.kill();let _=self.child.wait();}
}
/// Starts the service: the master secret file, the platform's shielded address, the circuit tool, the folder of
/// the market relation, a work folder of its own, and the least fee. It says who it is, and that is who the
/// master makes it.
fn spawn(w:&mut World,c:&Path,name:&str)->Proc{
    let work=c.join("work").join(format!("service-{name}"));fs::create_dir_all(&work).unwrap();
    let err=fs::OpenOptions::new().create(true).append(true).open(c.join("evidence").join(format!("service-{name}.stderr.txt"))).unwrap();
    let mut child=Command::new(env!("CARGO_BIN_EXE_ghost-service")).arg(c.join("fixtures/master.txt")).arg(hex(&w.w[PLATFORM].address.to_bytes())).arg(c.join("tools/xark")).arg(c.join("circuit")).arg(&work).arg(LEAST_FEE.to_string())
        .stdin(Stdio::piped()).stdout(Stdio::piped()).stderr(err).spawn().expect("the service starts");
    let stdin=child.stdin.take().unwrap();let out=BufReader::new(child.stdout.take().unwrap());let (tx,rx)=channel();
    std::thread::spawn(move||{for l in out.lines(){let Ok(l)=l else{break};if tx.send(l).is_err(){break}}});
    let mut p=Proc{name:name.to_string(),child,stdin,rx,wallet:w.w[SERVICE].solana};
    let ready=p.hear().unwrap_or_else(||panic!("the service {name} did not start; see evidence/service-{name}.stderr.txt"));
    assert_eq!(ready,format!("=READY wallet={} address={}",hex(w.w[SERVICE].solana.as_ref()),hex(&w.w[SERVICE].address.to_bytes())),"the service is the wallet and the address the master makes it");
    w.count("service_starts");w.said("spawn",name,&format!("work=service-{name}"),"READY");p
}
/// One command to a service process. The ledger answers its questions until it answers the command. `tick` names
/// what it hands in; `fate` says what becomes of each bundle, and may let something else happen first. Returns the
/// answer and the instructions that came with it, or nothing if the process was stopped.
fn command(w:&mut World,p:&mut Proc,tick:&str,line:&str,fate:&mut dyn FnMut(&mut World,&[Instruction])->Fate)->Option<(String,Vec<Instruction>)>{
    p.say(line);
    loop{
        let l=p.hear().unwrap_or_else(||panic!("the service {} stopped while it was asked {}; see evidence/service-{}.stderr.txt",p.name,line.split(' ').next().unwrap(),p.name));
        if let Some(a)=l.strip_prefix('='){
            let mut ixs=Vec::new();
            if let Some(n)=a.strip_prefix("OPENING "){for _ in 0..n.parse::<usize>().unwrap(){ixs.push(ix_of(&p.hear().expect("an instruction")).expect("an instruction"));}}
            return Some((a.to_string(),ixs))
        }
        let q:Vec<&str>=l.split(' ').collect();
        match q.as_slice(){
            ["?SLOT"]=>p.say(&w.slot.to_string()),
            ["?ACCOUNT",k]=>{let key=Pubkey::new_from_array(unhex32(k).unwrap());
                let a=w.a.iter().find(|(x,_)|*x==key).map(|(_,v)|format!("{} {} {}",hex(v.owner.as_ref()),v.lamports,if v.data.is_empty(){"-".to_string()}else{hex(&v.data)})).unwrap_or("NONE".to_string());p.say(&a)}
            ["?LOG",n]=>{let n:usize=n.parse().unwrap();let lines:Vec<String>=w.log[n.min(w.log.len())..].iter().map(|(s,ix)|format!("{s} {}",ix_line(ix))).collect();p.say(&lines.len().to_string());for l in lines{p.say(&l);}}
            // The stages a wallet owns, in the order they were opened.
            ["?STAGES",k]=>{let owner=unhex32(k).unwrap();let mut seen=HashSet::new();
                let lines:Vec<String>=w.stage_order.iter().filter(|s|seen.insert(**s)).filter_map(|s|{let v=peek(&w.a,s);(v.owner==w.e.app&&v.data.len()>ST_HEADER&&&v.data[..8]==b"GHOSTST5"&&v.data[8..40]==owner).then(||format!("{} {}",hex(s.as_ref()),hex(&v.data)))}).collect();
                p.say(&lines.len().to_string());for l in lines{p.say(&l);}}
            ["?SUBMIT",k,_label]=>{
                let ixs:Vec<Instruction>=(0..k.parse::<usize>().unwrap()).map(|_|ix_of(&p.hear().expect("an instruction")).expect("an instruction")).collect();
                // A process hands in only what its own wallet signs, and the service's wallet signs nothing but
                // stages and market doors of the GHOST program.
                for ix in &ixs{assert!(ix.program_id==w.e.app&&matches!(ix.data.first(),Some(5..=8))&&ix.accounts.iter().filter(|m|m.is_signer).map(|m|m.pubkey).collect::<Vec<_>>()==vec![p.wallet],"{tick}: the service handed in something its wallet may not sign");}
                let fate=fate(w,&ixs);let mut answers=Vec::new();let mut stopped=false;let (mut cancels,mut writes)=(0,0);
                for (j,ix) in ixs.iter().enumerate(){
                    if fate==Fate::Crash(j){p.kill();return None}
                    let name=match ix.data[0]{5=>format!("{tick}.begin"),6=>{writes+=1;format!("{tick}.write{}",writes-1)}7=>{cancels+=1;format!("{tick}.cancel{}",cancels-1)}_=>format!("{tick}.door")};
                    if stopped{answers.push("NOT-TRIED".to_string());continue}
                    if fate==Fate::Lose&&j+1==ixs.len(){answers.push("LOST".to_string());stopped=true;continue}
                    match w.exec(&name,ix){Ok(cu)=>answers.push(format!("OK {cu}")),Err(why)=>{answers.push(why);stopped=true;}}
                }
                for a in answers{p.say(&a);}
            }
            _=>panic!("the service {} said: {l}",p.name)
        }
    }
}
fn land(_:&mut World,_:&[Instruction])->Fate{Fate::Land}
/// A question to the service that delivers nothing: its answer, written into the script.
fn ask(w:&mut World,p:&mut Proc,kind:&str,line:&str,detail:&str)->String{
    let (a,ixs)=command(w,p,"-",line,&mut land).unwrap();assert!(ixs.is_empty());w.said(kind,&p.name,detail,&a);a
}
/// TICK: the service works once. `fate` is what becomes of its delivery, if it makes one; what it cancels lands.
/// Returns the service's answer, or nothing if it was stopped.
fn tick(w:&mut World,p:&mut Proc,name:&str,fate:Fate)->Option<String>{
    w.landed=None;let text=match fate{Fate::Land=>"land".to_string(),Fate::Lose=>"lose".to_string(),Fate::Crash(j)=>format!("crash{j}")};
    let got=command(w,p,name,"TICK",&mut |_,ixs|if ixs.iter().any(|i|i.data[0]==8){fate}else{Fate::Land});
    let answer=got.map(|(a,ixs)|{assert!(ixs.is_empty());a});w.count("ticks");w.said("tick",name,&format!("by={} fate={text}",p.name),answer.as_deref().unwrap_or("STOPPED"));answer
}
/// Two copies of the service work on the same ledger at once: `first` prepares its delivery, and before any of it
/// reaches the ledger `second` works a whole TICK. Returns both answers.
fn race(w:&mut World,first:&mut Proc,second:&mut Proc,name:&str,inner:&str)->(String,String){
    w.landed=None;let mut other=None;let second_name=second.name.clone();
    let got=command(w,first,name,"TICK",&mut |w,ixs|{
        if other.is_none()&&ixs.iter().any(|i|i.data[0]==8){let (a,_)=command(w,second,inner,"TICK",&mut land).unwrap();w.count("ticks");w.said("tick",inner,&format!("by={second_name} fate=land inside={name}"),&a);other=Some(a);}
        Fate::Land}).unwrap();
    w.count("ticks");w.said("tick",name,&format!("by={} fate=land raced={inner}",first.name),&got.0);(got.0,other.expect("the first copy made a delivery"))
}
/// OPENING: the service prepares the opening of a market for its creator. Returns its answer and the instructions.
fn opening(w:&mut World,p:&mut Proc,mi:usize)->(String,Vec<Instruction>){
    let (a,ixs)=command(w,p,"-",&format!("OPENING {}",hex(&MARKETS[mi].2)),&mut land).unwrap();w.said("opening",&p.name,&format!("market={}",MARKETS[mi].0),&a);(a,ixs)
}
fn quit(w:&mut World,mut p:Proc){p.say("QUIT");assert_eq!(p.hear().as_deref(),Some("=BYE"));assert!(p.child.wait().unwrap().success(),"the service {} ends well",p.name);w.said("quit",&p.name,"","BYE");}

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
    /// the rest. One proof on the anonymous rail; a relayer pays, so that nothing in the transaction is hers in
    /// public. The order note carries the terms; the address it pays is only committed to.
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
    /// The refund of an order nobody filled, after its last slot. Its maker holds everything it needs: the order
    /// note she made, and the nullifier secret of a program address, which is the public constant zero. She builds
    /// the transaction and both proofs; a relayer stages them and pays. The service is not asked.
    fn refund(&mut self,t:&Tools,name:&str,o:usize)->Result<(),String>{
        let (mi,maker,order,spent)={let m=&self.orders[o];(m.market,m.maker,m.order,m.note.clone())};let k=self.markets[mi].clone();let relayer=self.w[RELAYER].solana;let first=self.tree.leaves;let n=self.count("refunds_built");
        let r=refund_of(&order,&spent,&k,&self.w[maker],Some(&self.w[maker].key),order.expiry+1,&relayer,prf_bytes("refund-seed",n),first);
        assert!(refund_accepted(&r.app),"{name}: the refund relation accepts the refund of a lapsed order");
        let wire=application_proof(&t.xark,&t.refund,&t.work,name,&r.app.to_json().unwrap(),"ghost-refund-verifier",REFUND_FIELDS).unwrap();assert_eq!(&wire[PROOF_BYTES..],&refund_statement(&r.app)[..],"{name}: the statement the circuit tool proved");
        let key=market_key();let d=prove_ring(&t.prover,&r.built.proof_inputs,&spend_proofs(std::slice::from_ref(&spent),&self.tree,self.history,self.nf_root),None,&Keys(vec![&key]));self.count("pool_proofs_of_clients");
        let pay=payload(&wire[..PROOF_BYTES],&d.serialize().unwrap());let digest=digest_of(&pay);
        let mut ixs=staging(&self.e,&relayer,&pay,self.slot+32);ixs.push(refund_door(&self.e,&relayer,&digest,&k.base,r.not_before,&wire[PROOF_BYTES+5*32..],&door_accounts(&self.e,&relayer,&k.solana,&d)));
        let out=self.submit(name,&ixs);let text=format!("order={}",self.orders[o].name);self.said("refund",name,&text,&out.as_ref().err().map(|e|format!("refused {e}")).unwrap_or("landed".to_string()));out
    }
    /// What a creator's wallet checks before it signs what the service prepared: instructions of the GHOST program
    /// and of nothing else, a stage and one market door for her own market, signed by her and by nobody else. Then
    /// she delivers them.
    fn deliver(&mut self,name:&str,mi:usize,ixs:&[Instruction])->Result<(),String>{
        let creator=self.w[CREATOR].solana;let market=self.markets[mi].solana;let n=ixs.len();
        assert!(n>=2&&ixs.iter().all(|ix|ix.program_id==self.e.app&&ix.accounts.iter().filter(|m|m.is_signer).map(|m|m.pubkey).collect::<Vec<_>>()==vec![creator]),"{name}: instructions of the GHOST program that she alone signs");
        assert!(ixs[0].data[0]==5&&ixs[1..n-1].iter().all(|ix|ix.data[0]==6)&&ixs[n-1].data[0]==8&&ixs[n-1].accounts[0].pubkey==market,"{name}: a stage, and the door of her own market");
        let out=self.submit(name,ixs);self.said("deliver",name,&format!("market={}",MARKETS[mi].0),&out.as_ref().err().map(|e|format!("refused {e}")).unwrap_or("landed".to_string()));out
    }
    /// The creator opens a market without the service: with a pool key of her own, and both proofs made by her. The
    /// program lets her: it knows no service. The market is then hers to run.
    fn open_alone(&mut self,t:&Tools,name:&str,mi:usize){
        let k=self.markets[mi].clone();let [mut a,mut b]=self.creation_notes(mi);
        for n in [&mut a,&mut b]{n.leaf_index=self.notes.iter().find(|x|x.note.utxo_hash==n.utxo_hash).expect("her two notes are on the ledger").leaf;}
        let key=field(&prf_bytes("creator-own-pool-key",mi as u64));let creator=self.w[CREATOR].solana;let slot=self.slot;let inputs=[a,b];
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
/// 99 bytes that parse as a shielded address and are none: the nullifier public key is no field element.
fn broken(a:&ShieldedAddress)->[u8;ADDRESS_BYTES]{let mut b=a.to_bytes();for x in &mut b[34..66]{*x=0xff;}assert!(ShieldedAddress::from_bytes(&b).is_ok_and(|x|!sound(&x)),"bytes that parse as an address and are none");b}
/// A shielded address with a viewing key no key exchange accepts: nothing can be encrypted to it.
fn dead_end(a:&ShieldedAddress)->ShieldedAddress{let mut b=a.to_bytes();for x in &mut b[67..]{*x=0;}let x=ShieldedAddress::from_bytes(&b).expect("bytes that parse as an address");assert!(sound(&x));x}

#[test]
fn service_run(){
    println!("V50A service_run");
    let c=PathBuf::from(std::env::var("GHOST_V50A_OUT").unwrap());let fx=c.join("fixtures");let snap=c.join("snapshots");for d in [&fx,&snap,&c.join("work")]{fs::create_dir(d).unwrap();}
    let mut wallets:Vec<Wallet>=ROLES.iter().map(|r|wallet([r.1;32])).collect();wallets.push(wallet(service_identity(&master())));
    let e=env();let markets:Vec<Market>=MARKETS.iter().map(|x|market_at(&x.2,&wallets[SERVICE].address)).collect();
    fs::write(fx.join("master.txt"),format!("{}\n",hex(&master()))).unwrap();
    fs::write(fx.join("pools.txt"),markets.iter().enumerate().map(|(i,k)|format!("{} {} {} {} {}\n",MARKETS[i].0,MARKETS[i].1,hex(k.solana.as_ref()),hex(&k.base),k.bump)).collect::<String>()).unwrap();
    fs::write(fx.join("roles.txt"),wallets.iter().enumerate().map(|(i,x)|format!("{} {} {} {} {} {}\n",role_name(i),hex(x.solana.as_ref()),hex(&x.address.owner_hash().unwrap()),hex(x.address.viewing_pubkey.as_bytes()),hex(&x.address.nullifier_pubkey),hex(&x.keys.nullifier_key.secret()[..]))).collect::<String>()).unwrap();
    fs::write(fx.join("ring.txt"),format!("{} {}\n",hex(&RING),hex(&to_bytes(&ring())))).unwrap();
    let (creator,governance)=(wallets[CREATOR].solana,wallets[GOVERNANCE].solana);let (app,spp,sys,tree,sol,token_pid)=(e.app,e.spp,e.sys,e.tree,e.sol,e.token);let auth=pda::shielded_pool_cpi_authority();
    let mint_keys:Vec<Pubkey>=MARKETS.iter().map(|x|Pubkey::new_from_array(x.2)).collect();let vaults:Vec<Pubkey>=mint_keys.iter().map(pda::spl_interface).collect();
    let creator_tokens:Vec<Pubkey>=mint_keys.iter().map(|k|pda::associated_token_address(&creator,k)).collect();
    // The program is the one V49B sealed: this gate builds no program.
    let elf=fs::read(c.join("sbf/ghost_atomic_cpi_gate.so")).unwrap();let token_elf=fs::read(c.join("token.so")).unwrap();
    let mut m=Mollusk::default();m.compute_budget.compute_unit_limit=1_400_000;m.warp_to_slot(100);m.sysvars.clock.unix_timestamp=NOW;
    m.add_program_with_loader_and_elf(&spp,&LOADER_V3,&fs::read(c.join("spp.so")).unwrap());m.add_program_with_loader_and_elf(&token_pid,&LOADER_V2,&token_elf);m.add_program_with_loader_and_elf(&app,&LOADER_V3,&elf);
    let rent_sysvar=m.sysvars.rent.clone();let rent=move|n:usize|rent_sysvar.minimum_balance(n);let (rent0,nf_rent,ring_rent,market_rent,tree_rent)=(rent(0),rent(11),rent(RingConfig::SIZE),rent(P_LEN),rent(tree_account_size()));let fee=default_tree_fees().fee_per_tree;
    // The shielded tree, empty, as the pool initializes it.
    let mut data=vec![0;tree_account_size()];let replica=Tree::new();
    let nf_root={let mut t=TreeAccount::init(&mut data,TREE_ACCOUNT_DISCRIMINATOR,STATE_HEIGHT as u8,tree.to_bytes(),0,nullifier_tree_params(),default_tree_fees()).unwrap();assert_eq!(t.utxo_tree().root(),replica.root());t.get_nullifier_tree_root(0).unwrap()};
    assert_eq!(replica.nf.root(),nf_root);
    // The pool's protocol config, as a pool whose governance decides which rings may work: ring activation is not
    // open to all, and the ring-activation authority is the synthetic governance key.
    let protocol={let mut d=vec![0u8;ProtocolConfig::SIZE];d[0]=PROTOCOL_CONFIG;for (i,k) in [[201u8;32],[202;32],[203;32],governance.to_bytes(),[204;32]].iter().enumerate(){d[1+32*i..33+32*i].copy_from_slice(k);}
        d[164..166].copy_from_slice(&1u16.to_le_bytes());let x=ProtocolConfig::from_account_bytes(&d).unwrap();assert!(!x.allows_permissionless_ring_activation()&&!x.allows_permissionless_spl_interface_creation());assert_eq!(x.ring_creation_authority.to_bytes(),governance.to_bytes());d};
    let mut a:Accounts=vec![(tree,acct(spp,data,tree_rent+10_000_000_000)),(spp,create_program_account_loader_v3(&spp)),keyed_account_for_system_program(),(sol,acct(sys,vec![],rent0)),(auth,acct(sys,vec![],rent0)),
        (token_pid,create_program_account_loader_v2(&token_elf)),(app,create_program_account_loader_v3(&app)),(e.config,acct(spp,protocol,rent(ProtocolConfig::SIZE)))];
    for x in wallets.iter(){a.push((x.solana,acct(sys,vec![],WALLET)));}
    for i in 0..3{a.push((mint_keys[i],acct(token_pid,vec![0;82],rent(82))));a.push((vaults[i],acct(token_pid,vec![0;165],rent(165))));a.push((creator_tokens[i],acct(token_pid,vec![0;165],rent(165))));}
    assert_eq!(a.iter().map(|(k,_)|*k).collect::<HashSet<_>>().len(),a.len());
    let rw=|k|AccountMeta::new(k,false);let ro=|k|AccountMeta::new_readonly(k,false);
    // The three tokens: six decimals, the whole supply minted to their creator. The pool's vault for each is put in
    // place by the test. None of this is on the ledger the service reads.
    let setup=|m:&Mollusk,a:&Accounts,ix:Instruction,label:&str|->Accounts{let a=with(a,&ix);let r=m.process_instruction(&ix,&a);assert!(r.raw_result.is_ok()&&format!("{:?}",r.program_result)=="Success","{label}: {:?}",r.raw_result);
        a.iter().map(|(k,v)|(*k,r.get_account(k).unwrap_or(v).clone())).collect()};
    for i in 0..3{
        let tx=|accounts,data|Instruction{program_id:token_pid,accounts,data};let mut d=vec![20,6];d.extend_from_slice(creator.as_ref());d.push(0);a=setup(&m,&a,tx(vec![rw(mint_keys[i])],d),"initialize_mint");
        for (k,owner) in [(vaults[i],auth),(creator_tokens[i],creator)]{let mut d=vec![18];d.extend_from_slice(owner.as_ref());a=setup(&m,&a,tx(vec![rw(k),ro(mint_keys[i])],d),"initialize_token_account");}
        let mut d=vec![7];d.extend_from_slice(&SUPPLY.to_le_bytes());a=setup(&m,&a,tx(vec![rw(mint_keys[i]),rw(creator_tokens[i]),AccountMeta::new_readonly(creator,true)],d),"mint_the_supply");
    }
    let roles:Vec<(String,Pubkey)>=wallets.iter().enumerate().map(|(i,x)|(role_name(i).to_string(),x.solana)).chain([("tree".to_string(),tree),("custody".to_string(),sol),("ring_account".to_string(),e.ring_auth)]).chain(markets.iter().enumerate().map(|(i,k)|(format!("market_{}",MARKETS[i].0),k.solana))).collect();
    let tokens:Vec<(String,Pubkey)>=(0..3).flat_map(|i|[(format!("creator_tokens_{}",MARKETS[i].0),creator_tokens[i]),(format!("vault_{}",MARKETS[i].0),vaults[i])]).collect();
    let mints:Vec<Mint>=std::iter::once(Mint::SOL).chain(markets.iter().map(|k|k.mint)).collect();let people=wallets.len();
    let mut w=World{m,e:e.clone(),a,slot:100,log:vec![],tree:replica,leaves:vec![],history:0,changed:None,nf_root,snap:snap.clone(),names:HashSet::new(),w:wallets,roles,tokens,markets,mints,stage_order:vec![],notes:vec![],orders:vec![],held:vec![vec![];people],own_key:vec![None;3],landed:None,
        t:Tables::default(),events:0,counts:BTreeMap::new()};
    let t=Tools{prover:local_prover(),xark:c.join("tools/xark"),circuit:c.join("circuit"),refund:c.join("refund"),work:c.join("work/clients")};

    // ---- 100, 102: the program registers as a ring, and the pool's governance activates the ring ----
    let ring_bump=pda::ring_auth(&app).1;let ring_image=|active:bool|{let mut d=vec![0u8;RingConfig::SIZE];d[0]=RING_CONFIG;d[33..65].copy_from_slice(&RING);d[67]=active as u8;d[68]=ring_bump;d};
    w.at(100);w.exec("registration",&Instruction{program_id:app,accounts:vec![AccountMeta::new(w.w[PLATFORM].solana,true),ro(e.config),rw(e.ring_auth),ro(sys),ro(spp)],data:vec![1]}).unwrap();
    assert_eq!(get(&w.a,&e.ring_auth).data,ring_image(false));fs::write(snap.join("registration.ring.bin"),&get(&w.a,&e.ring_auth).data).unwrap();
    w.at(102);w.exec("activation",&Instruction{program_id:spp,accounts:vec![AccountMeta::new_readonly(governance,true),ro(e.config),rw(e.ring_auth)],data:vec![tag::SET_RING_ACTIVATION,1,0]}).unwrap();
    assert_eq!(get(&w.a,&e.ring_auth).data,ring_image(true));fs::write(snap.join("activation.ring.bin"),&get(&w.a,&e.ring_auth).data).unwrap();

    // ---- 103: the service starts. It has read two instructions and knows one address: the platform's ----
    w.at(103);let mut sa=spawn(&mut w,&c,"a");
    let s=status(&mut w,&mut sa);assert_eq!((value(&s,"read"),value(&s,"markets"),value(&s,"addresses")),("2","0","1"));
    // ---- 105: three markets are created. No opening can be prepared before the creator has deposited ----
    w.at(105);for mi in [T300,T200,T400]{w.create(mi);}
    let (said,_)=opening(&mut w,&mut sa,T300);assert!(said.starts_with("NOT-READY the_two_notes_the_market_was_created_for"),"{said}");
    // ---- 107: before the creator deposits, a stranger deposits a lamport for the address of t200 with a body like
    // hers: a blinding. The service keeps it among the notes of that address, and it changes nothing ----
    w.at(107);w.junk("t200_lamport_of_a_stranger",T200,DUST,[0;32],&creation_body(&prf_bytes("stranger-blinding",0)),"stray","a_lamport_whose_body_is_a_blinding");
    w.at(109);w.supply(T300);w.at(111);w.supply(T200);w.at(113);w.supply(T400);
    w.at(115);w.fund("fund_alice",ALICE,12*SOL9);w.at(117);w.fund("fund_carol",CAROL,2*SOL9);
    // ---- 118..120: the service proves the opening of t300, and the creator delivers it. She has never held a key
    // of the market. The opening of t200 is prepared too; she keeps it for later ----
    w.at(118);let (said,ixs)=opening(&mut w,&mut sa,T300);assert_eq!(said,"OPENING 3");
    w.at(119);w.deliver("t300_open",T300,&ixs).unwrap();
    w.at(120);let (said,_)=opening(&mut w,&mut sa,T300);assert_eq!(said,"NOT-READY the_market_is_open");
    let (said,late)=opening(&mut w,&mut sa,T200);assert_eq!(said,"OPENING 3");
    assert_eq!(quote(&mut w,&mut sa,T200,SIDE_BUY,SOL9),"NO-QUOTE not_open");
    // ---- 121, 122: bob, a public wallet, buys with 2.5 SOL. The service finds his order on the ledger and fills it ----
    w.at(121);let bob_1=w.public("t300_buy_bob",T300,BOB,50_000_000,1000,2_500_000_000);
    w.at(122);let said=tick(&mut w,&mut sa,"tick01",Fate::Land).unwrap();assert!(said.starts_with("delivered=fill-"),"{said}");assert_eq!(w.landed.as_ref().unwrap().order,Some(bob_1));
    // ---- 123..126: alice asks for the price of 1 SOL and makes her order from a shielded note at exactly that
    // price, good until slot 150. The service opens the note and cannot tell whom it pays, until she gives her
    // address. The fill's window then ends where the order does, not 32 slots on ----
    w.at(123);let q=quote(&mut w,&mut sa,T300,SIDE_BUY,SOL9);let price:u64=value(&q,"price").parse().unwrap();
    let n=w.largest(ALICE,Mint::SOL);let alice_buy=w.hidden(&t,"t300_buy_alice",T300,ALICE,SIDE_BUY,price,150,&n,SOL9);
    w.at(124);assert_eq!(tick(&mut w,&mut sa,"tick02",Fate::Land).unwrap(),"idle");
    let s=status(&mut w,&mut sa);assert_eq!((value(&s,"orders"),value(&s,"unread")),("0","1"));
    w.at(125);assert_eq!(register(&mut w,&mut sa,ALICE),"REGISTERED orders_read=1");
    let bad=hex(&broken(&w.w[STRANGER].address));assert_eq!(ask(&mut w,&mut sa,"register",&format!("REGISTER {bad}"),"who=nobody"),"NOT-AN-ADDRESS");
    w.at(126);let said=tick(&mut w,&mut sa,"tick03",Fate::Land).unwrap();assert!(said.starts_with("delivered=fill-"),"{said}");assert_eq!(w.landed.as_ref().unwrap().order,Some(alice_buy));
    // ---- 127, 128: carol makes an order and never gives her address. A stranger deposits three orders: one names
    // bytes that are no address, and the service reads past it; one pays an address nothing can be encrypted to,
    // which the service finds out when it builds the fill, and sets the order aside instead of stopping; one is so
    // small that its fee is below the least the service works for ----
    w.at(127);let n=w.largest(CAROL,Mint::SOL);let carol_buy=w.hidden(&t,"t300_buy_carol",T300,CAROL,SIDE_BUY,100_000_000,140,&n,SOL9/2);
    let mut body=prf_bytes("stranger-blinding",1).to_vec();body.extend_from_slice(&Order{side:SIDE_BUY,limit:100_000_000,expiry:1000,nonce:7,pay:w.w[STRANGER].address}.terms());body.extend_from_slice(&broken(&w.w[STRANGER].address));
    w.junk("t300_order_for_no_address",T300,5_000,prf_bytes("stranger-ring-data",1),&body,"stray","an_order_that_names_bytes_which_are_no_address");
    let nowhere=dead_end(&w.w[STRANGER].address);let o=Order{side:SIDE_BUY,limit:100_000_000,expiry:1000,nonce:8,pay:nowhere};
    let mut body=prf_bytes("stranger-blinding",2).to_vec();body.extend_from_slice(&o.terms());body.extend_from_slice(&nowhere.to_bytes());
    w.junk("t300_order_for_a_dead_end",T300,SOL9,o.hash(),&body,"stray","an_order_that_pays_an_address_nothing_can_be_encrypted_to side=1 limit=100000000 expiry=1000 nonce=8");
    let dust=w.public("t300_dust_of_a_stranger",T300,STRANGER,100_000_000,150,100_000);
    w.at(128);let said=tick(&mut w,&mut sa,"tick04",Fate::Land).unwrap();assert!(said.starts_with("set_aside=")&&said.ends_with(" idle"),"{said}");
    let s=status(&mut w,&mut sa);assert_eq!((value(&s,"orders"),value(&s,"unread"),value(&s,"set_aside")),("2","1","1"));
    // ---- 129, 130: alice sells what she bought, for two percent more than the price now. Nobody fills that yet ----
    w.at(129);let tokens=w.paid_by(alice_buy);let q=quote(&mut w,&mut sa,T300,SIDE_SELL,tokens.utxo.amount);let p:u64=value(&q,"price").parse().unwrap();
    let alice_sell=w.hidden(&t,"t300_sell_alice",T300,ALICE,SIDE_SELL,p+p/50,1000,&tokens,tokens.utxo.amount);
    w.at(130);assert_eq!(tick(&mut w,&mut sa,"tick05",Fate::Land).unwrap(),"idle");
    // ---- 131..134: bob buys with 20 SOL. A second copy of the service is running, with the same master and a work
    // folder of its own. Both prepare the fill of bob's order from the same state; the second copy's lands first,
    // the first copy's door is refused, and at its next turn it takes its stage back and fills alice's sale, which
    // the new price now meets ----
    w.at(131);let bob_2=w.public("t300_buy_bob_more",T300,BOB,500_000_000,1000,20*SOL9);let mut sb=spawn(&mut w,&c,"b");
    w.at(132);let (first,second)=race(&mut w,&mut sa,&mut sb,"tick06","tick06b");
    assert!(second.starts_with("set_aside=")&&second.contains(" delivered=fill-")&&first.starts_with("not_landed=fill-")&&first.ends_with("why=Err(Custom(7435))"),"{first} / {second}");assert_eq!(w.orders[bob_2].filled.as_deref(),Some("tick06b.door"));
    // The second copy was never given alice's or carol's address: it reads public orders, and those two not at all.
    // It met the order for the dead end as the first copy did, and set it aside too.
    w.at(133);let s=status(&mut w,&mut sb);assert_eq!((value(&s,"orders"),value(&s,"unread"),value(&s,"set_aside")),("2","3","1"));quit(&mut w,sb);
    w.at(134);let said=tick(&mut w,&mut sa,"tick07",Fate::Land).unwrap();assert!(said.starts_with("cancelled=1 delivered=fill-"),"{said}");assert_eq!(w.landed.as_ref().unwrap().order,Some(alice_sell));
    // ---- 135..140: fee payments are made when somebody asks. The creator's share is paid to the address the
    // market was created with, which the service must have been given; a market that is not open pays nothing ----
    w.at(135);assert_eq!(claim(&mut w,&mut sa,T300,"creator"),"QUEUED");assert_eq!(claim(&mut w,&mut sa,T300,"creator"),"ASKED-BEFORE");assert_eq!(claim(&mut w,&mut sa,T200,"platform"),"QUEUED");
    assert_eq!(claim(&mut w,&mut sa,T300,"nobody"),"NO-SUCH-LEDGER");assert_eq!(ask(&mut w,&mut sa,"claim",&format!("CLAIM {} creator",hex(&[99;32])),"market=none who=creator"),"NO-SUCH-MARKET");
    w.at(136);assert_eq!(tick(&mut w,&mut sa,"tick08",Fate::Land).unwrap(),"no_address=creator not_open=platform idle");
    w.at(137);assert_eq!(register(&mut w,&mut sa,CREATOR),"REGISTERED orders_read=0");assert_eq!(claim(&mut w,&mut sa,T300,"creator"),"QUEUED");assert_eq!(claim(&mut w,&mut sa,T300,"platform"),"QUEUED");
    w.at(138);let said=tick(&mut w,&mut sa,"tick09",Fate::Land).unwrap();assert!(said.starts_with("delivered=claim-")&&said.contains("-creator-"),"{said}");let got=w.landed.clone().unwrap();assert!(got.order.is_none()&&got.paid.len()==1&&got.paid[0].0==CREATOR&&got.paid[0].2);
    w.at(140);let said=tick(&mut w,&mut sa,"tick10",Fate::Land).unwrap();assert!(said.starts_with("delivered=claim-")&&said.contains("-platform-"),"{said}");let got=w.landed.clone().unwrap();assert!(got.order.is_none()&&got.paid.len()==1&&got.paid[0].0==PLATFORM&&got.paid[0].2);
    // ---- 141, 142: carol's order has lapsed. She is paid back by a transaction she builds herself; the service is
    // not asked. A fee ledger that was just paid holds nothing ----
    w.at(141);w.refund(&t,"t300_refund_carol",carol_buy).unwrap();assert_eq!(claim(&mut w,&mut sa,T300,"creator"),"QUEUED");
    w.at(142);assert_eq!(tick(&mut w,&mut sa,"tick11",Fate::Land).unwrap(),"nothing_owed=creator idle");
    // ---- 143: the service is stopped without warning and started again. It knows what it knew: the ledger, the two
    // addresses it was given, and the payment somebody has just asked for (for a market that is not open: the next
    // turn drops it) ----
    w.at(143);assert_eq!(claim(&mut w,&mut sa,T200,"creator"),"QUEUED");let before=status(&mut w,&mut sa);assert_eq!(value(&before,"asked"),"1");sa.kill();w.said("kill","a","","-");
    let mut sa=spawn(&mut w,&c,"a");let after=status(&mut w,&mut sa);let known=|s:&str|s.rsplit_once(" set_aside=").unwrap().0.to_string();assert_eq!(known(&before),known(&after),"a restart loses nothing of the ledger or of what the service was told");
    assert_eq!((value(&before,"set_aside"),value(&after,"set_aside"),value(&after,"pool_proofs")),("1","0","0"),"what it set aside and what it counted it does not write down");
    // ---- 144..146: bob buys with 100 SOL, more than the curve has left. The service stops in the middle of the
    // delivery: its stage is on the ledger, the door is not. Started again, it takes the stage back, meets the
    // order for the dead end once more (what it set aside it does not write down), and delivers. The market
    // graduates, and what the curve did not take goes back to bob ----
    let bob_3=w.public("t300_buy_bob_to_graduation",T300,BOB,1_000_000_000,1000,100*SOL9);
    w.at(144);assert!(tick(&mut w,&mut sa,"tick12",Fate::Crash(1)).is_none());
    w.at(145);let mut sa=spawn(&mut w,&c,"a");
    w.at(146);let said=tick(&mut w,&mut sa,"tick13",Fate::Land).unwrap();assert!(said.starts_with("cancelled=1 set_aside=")&&said.contains(" delivered=fill-"),"{said}");let got=w.landed.clone().unwrap();
    assert!(got.order==Some(bob_3)&&got.paid.len()==2&&got.paid[1].2&&got.paid[1].1>10*SOL9,"the buy that completes the curve, and its change");assert_eq!(n64(&get(&w.a,&w.markets[T300].solana).data[P_PHASE..P_STATE]),POOL,"t300 graduated");
    // ---- 147, 148: bob's order for t200 arrives before the market is open. It waits ----
    w.at(147);let bob_t200=w.public("t200_buy_bob",T200,BOB,100_000_000,1000,2_000_000);
    w.at(148);assert_eq!(tick(&mut w,&mut sa,"tick14",Fate::Land).unwrap(),"idle");
    // ---- 149..152: alice buys from the pool t300 now is. The door of the delivery is lost on its way; at its next
    // turn the service takes the stage back and delivers again. In between the stranger's small order lapses and
    // he is paid back ----
    w.at(149);let n=w.largest(ALICE,Mint::SOL);let alice_pool=w.hidden(&t,"t300_pool_buy_alice",T300,ALICE,SIDE_BUY,2_000_000_000,1000,&n,5*SOL9);
    w.at(150);let said=tick(&mut w,&mut sa,"tick15",Fate::Lose).unwrap();assert!(said.starts_with("not_landed=fill-")&&said.ends_with("why=LOST"),"{said}");
    w.at(151);w.refund(&t,"t300_refund_dust",dust).unwrap();
    w.at(152);let said=tick(&mut w,&mut sa,"tick16",Fate::Land).unwrap();assert!(said.starts_with("cancelled=1 delivered=fill-"),"{said}");assert_eq!(w.landed.as_ref().unwrap().order,Some(alice_pool));
    // ---- 153..156: the creator delivers the opening of t200 she was given at slot 120: too late, its 32 slots are
    // over, and nothing of it lands. She asks again and delivers. Bob's order, which waited, is filled ----
    w.at(153);assert_eq!(w.deliver("t200_open_late",T200,&late),Err("Err(Custom(7422))".to_string()));
    let (said,ixs)=opening(&mut w,&mut sa,T200);assert_eq!(said,"OPENING 3");
    w.at(155);w.deliver("t200_open",T200,&ixs).unwrap();
    w.at(156);let said=tick(&mut w,&mut sa,"tick17",Fate::Land).unwrap();assert!(said.starts_with("delivered=fill-"),"{said}");assert_eq!(w.landed.as_ref().unwrap().order,Some(bob_t200));
    // ---- 157, 158: the creator's share of that one small fee is less than the least the service works for ----
    w.at(157);assert_eq!(claim(&mut w,&mut sa,T200,"creator"),"QUEUED");
    w.at(158);assert_eq!(tick(&mut w,&mut sa,"tick18",Fate::Land).unwrap(),"too_little=creator idle");
    // ---- 159, 160: bob sells what his first order paid him, from the shielded note he found; right after him alice
    // sells what the pool paid her. Both orders can be filled: the older one is, and the other in the next turn ----
    w.at(159);let n=w.paid_by(bob_1);let bob_sell=w.hidden(&t,"t300_pool_sell_bob",T300,BOB,SIDE_SELL,0,1000,&n,n.utxo.amount);
    let n=w.paid_by(alice_pool);let alice_sell_2=w.hidden(&t,"t300_pool_sell_alice",T300,ALICE,SIDE_SELL,0,1000,&n,n.utxo.amount);
    w.at(160);let said=tick(&mut w,&mut sa,"tick19",Fate::Land).unwrap();assert!(said.starts_with("delivered=fill-"),"{said}");assert_eq!(w.landed.as_ref().unwrap().order,Some(bob_sell));
    // ---- 161, 162: the creator opens t400 herself, with a pool key of her own. The program lets her; the service
    // cannot open that market's state, and leaves it alone: no opening, no quote, no fill, no payment. A payment
    // that is dropped does not end the turn: alice's sale is filled in it ----
    w.at(161);w.open_alone(&t,"t400_open_alone",T400);
    let (said,_)=opening(&mut w,&mut sa,T400);assert_eq!(said,"NOT-READY the_market_is_open");assert_eq!(quote(&mut w,&mut sa,T400,SIDE_BUY,SOL9),"NO-QUOTE not_open");
    let bob_t400=w.public("t400_buy_bob",T400,BOB,100_000_000,170,SOL9);assert_eq!(claim(&mut w,&mut sa,T400,"platform"),"QUEUED");
    w.at(162);let said=tick(&mut w,&mut sa,"tick20",Fate::Land).unwrap();assert!(said.starts_with("not_open=platform delivered=fill-"),"{said}");assert_eq!(w.landed.as_ref().unwrap().order,Some(alice_sell_2));
    let s=status(&mut w,&mut sa);assert_eq!((value(&s,"markets"),value(&s,"open")),("3","2"));
    // ---- 163..171: an order good for the slot it is made in and no longer: the service's next turn comes after its
    // last slot, and the service does not touch it. An order of bob's at a price nobody sells at: the service reads
    // it and leaves it. Those two and the one for the market the service does not run are paid back to their makers ----
    w.at(163);let n=w.largest(ALICE,Mint::SOL);let alice_late=w.hidden(&t,"t300_buy_alice_late",T300,ALICE,SIDE_BUY,2_000_000_000,163,&n,SOL9/2);
    let bob_low=w.public("t300_buy_bob_low",T300,BOB,1,166,SOL9);
    w.at(164);assert_eq!(tick(&mut w,&mut sa,"tick21",Fate::Land).unwrap(),"idle");
    w.at(167);w.refund(&t,"t300_refund_alice",alice_late).unwrap();
    w.at(169);w.refund(&t,"t300_refund_bob",bob_low).unwrap();
    w.at(171);w.refund(&t,"t400_refund_bob",bob_t400).unwrap();
    // ---- 173..177: carol makes a new order and gives her address at last. The service has not looked at the ledger
    // since slot 164; it looks before it answers: her old order was paid back and is not read, her new one is, and
    // the next turn fills it. Two questions the service answers with no price. Then nothing is left to do ----
    w.at(173);let n=w.largest(CAROL,Mint::SOL);let carol_again=w.hidden(&t,"t300_pool_buy_carol",T300,CAROL,SIDE_BUY,2_000_000_000,1000,&n,SOL9/2);
    assert_eq!(register(&mut w,&mut sa,CAROL),"REGISTERED orders_read=1");
    assert_eq!(quote(&mut w,&mut sa,T300,SIDE_BUY,100_000),"NO-QUOTE too_small");assert_eq!(quote(&mut w,&mut sa,T300,SIDE_SELL,1),"NO-QUOTE not_fillable");
    w.at(174);let said=tick(&mut w,&mut sa,"tick22",Fate::Land).unwrap();assert!(said.starts_with("delivered=fill-"),"{said}");assert_eq!(w.landed.as_ref().unwrap().order,Some(carol_again));
    w.at(176);assert_eq!(tick(&mut w,&mut sa,"tick23",Fate::Land).unwrap(),"idle");let last=status(&mut w,&mut sa);assert_eq!((value(&last,"orders"),value(&last,"unread"),value(&last,"asked"),value(&last,"set_aside")),("1","0","0","1"));
    w.at(177);quit(&mut w,sa);

    // ---- what is left ----
    // Every order was filled or paid back, and none both; every leaf of the tree was opened by somebody of this run;
    // no stage is left on the ledger.
    let filled=w.orders.iter().filter(|o|o.filled.is_some()).count();let back=w.orders.iter().filter(|o|o.refunded.is_some()).count();
    assert!(w.orders.iter().all(|o|o.filled.is_some()!=o.refunded.is_some())&&(w.orders.len(),filled,back)==(15,10,5),"fifteen orders: ten filled, five paid back");
    w.notes.sort_by_key(|n|n.leaf);assert!(w.notes.len() as u64==w.tree.leaves&&w.notes.iter().enumerate().all(|(i,n)|n.leaf==i as u64),"every leaf was opened");
    for s in &w.stage_order{assert_eq!(peek(&w.a,s),Account::default(),"no stage is left behind");}
    let mut note_rows=String::new();
    for n in &w.notes{let u=&n.note;writeln!(note_rows,"{}\t{}\t{}\t{}\t{}\t{}\t{}\t{}\t{}\t{}",n.leaf,n.made_by,n.owner,w.asset_name(&u.utxo.asset),u.utxo.amount,hex(&u.utxo.blinding),u.ring_data_hash.map(|h|hex(&h)).unwrap_or("-".to_string()),hex(&u.utxo_hash),hex(&u.nullifier),n.what).unwrap();}
    for (i,k) in w.markets.iter().enumerate(){fs::write(snap.join(format!("final-{}.market.bin",MARKETS[i].0)),&get(&w.a,&k.solana).data).unwrap();}
    fs::write(snap.join("final.tree.bin"),&get(&w.a,&tree).data).unwrap();
    for (name,rows) in [("instructions.tsv",&w.t.ix),("accounts.tsv",&w.t.accounts),("lamports.tsv",&w.t.lamports),("tokens.tsv",&w.t.tokens),("records.tsv",&w.t.records),("leaves.tsv",&w.t.leaves),("refusals.tsv",&w.t.refused),("script.tsv",&w.t.script),("notes.tsv",&note_rows)]{fs::write(snap.join(name),rows).unwrap();}
    let mut address_rows=String::new();
    for (name,key) in [("program",app),("pool",spp),("tree",tree),("custody",sol),("protocol_config",e.config),("ring_account",e.ring_auth),("token_program",token_pid),("pool_authority",auth)]{writeln!(address_rows,"{name}\t{}",hex(key.as_ref())).unwrap();}
    for i in 0..3{for (what,key) in [("market",w.markets[i].solana),("mint",mint_keys[i]),("vault",vaults[i]),("creator_tokens",creator_tokens[i])]{writeln!(address_rows,"{what}_{}\t{}",MARKETS[i].0,hex(key.as_ref())).unwrap();}}
    for (name,v) in [("rent_nullifier_record",nf_rent),("rent_ring_account",ring_rent),("rent_market",market_rent),("rent_empty",rent0),("tree_fee",fee),("wallet_start",WALLET),("ring_bump",u64::from(ring_bump)),("expiry",EXPIRY),("least_fee",LEAST_FEE)]{writeln!(address_rows,"{name}\t{v}").unwrap();}
    fs::write(snap.join("addresses.tsv"),address_rows).unwrap();
    let doors=w.log.iter().filter(|(_,ix)|ix.program_id==app&&ix.data[0]==8).count();let refused=w.t.refused.lines().count();
    println!("GHOST V50A MARKET SERVICE RAN markets=3 run_by_the_service=2 run_by_their_creator=1 service_starts={} turns={} orders={} filled={filled} paid_back={back} market_doors={doors} deposits={} pool_proofs_of_the_clients={} refused={refused} leaves={} history={} instructions={}",
        w.counts["service_starts"],w.counts["ticks"],w.orders.len(),w.counts["deposits"],w.counts["pool_proofs_of_clients"],w.tree.leaves,w.history,w.log.len());
}
V50A_HOST_RUST
cat > "$C/check.py" <<'V50A_CHECK_PY'
"""V50A separate check of what the service run left. Shares no code with the Rust harness, the service, the
relations or the program.

It states the service's policy in plain words and numbers and plays the whole run again from the script: who did
or asked what, in which slot. For every question it says what the service must answer, and for every turn what the
service must do: which stages it takes back, which fee ledger it pays, which order it fills, which it leaves alone
and why. It computes every market's state from the orders with its own arithmetic, derives every address and
every pool key from the master secret with its own SHA-256 and Poseidon, and recomputes every note of the tree and
every nullifier. Then it holds the ledger against that, instruction by instruction, from the bytes: each deposit,
each order, each stage and each door. For each transition it writes the statement as the program does -- from the
market account before, the staged pool transaction and what came with the instruction -- and holds it against the
statement the circuit tool proved for the service; decrypts the checkpoint with the pool key the master gives and
accepts it only if it recomputes the state hash and both reserve notes; opens what was paid; and rebuilds the
market account that must follow, byte for byte. It rebuilds the Merkle root after every change of the tree,
follows every lamport and every token, sizes every transaction, and searches everything the run published for
whoever it names and for every number it must hide.
It verifies no proof: the circuit tool and the programs did, and their verdicts are read from the evidence. It
does not open the encrypted bodies of the notes: the run did, with the SDK, and what it found is recomputed here.
"""
import hashlib, json, re, sys
from pathlib import Path

c = Path(sys.argv[1]); e = c / 'evidence'; fx = c / 'fixtures'; sn = c / 'snapshots'; wk = c / 'work'
sha = lambda b: hashlib.sha256(b).digest()

# ----- the run, as this checker states it -----
RING_ID = bytes([84]) * 32; MARKET_SEED = b'ghost-v49-market'; STAGE_SEED = b'ghost-v49-stage'; SYSTEM = bytes(32); SOL = bytes(32); EXPIRY = 1_900_000_000
MARKETS = [('t300', 300, 71, 'Ghost Three', 'GHTHREE', 'https://example.invalid/ghost-three.json'), ('t200', 200, 72, 'Ghost Two', 'GHTWO', 'https://example.invalid/ghost-two.json'),
           ('t400', 400, 73, 'Ghost Four', 'GH400', '')]   # label, fee tier, the byte of its synthetic mint, name, symbol, metadata link
LABELS = [m[0] for m in MARKETS]; BPS = {m[0]: m[1] for m in MARKETS}; MINT = {m[0]: bytes([m[2]]) * 32 for m in MARKETS}
PEOPLE = ['creator', 'platform', 'alice', 'bob', 'carol', 'relayer', 'funder', 'governance', 'stranger']; ROLES = PEOPLE + ['service']
SOL9 = 10**9
LEAST_FEE = 30_000      # the least fee the service of this run works for, in lamports
# What every turn of the service came to, as the story of this run has it. The checker computes each of them from
# the policy below; this table says that the run is the run it claims to be.
STORY = {'tick01': 'fills t300_buy_bob', 'tick02': 'idle', 'tick03': 'fills t300_buy_alice', 'tick04': 'idle', 'tick05': 'idle', 'tick06b': 'fills t300_buy_bob_more',
         'tick06': 'fills t300_buy_bob_more, raced', 'tick07': 'fills t300_sell_alice', 'tick08': 'idle', 'tick09': 'pays creator of t300', 'tick10': 'pays platform of t300', 'tick11': 'idle',
         'tick12': 'fills t300_buy_bob_to_graduation, stopped', 'tick13': 'fills t300_buy_bob_to_graduation', 'tick14': 'idle', 'tick15': 'fills t300_pool_buy_alice, lost', 'tick16': 'fills t300_pool_buy_alice',
         'tick17': 'fills t200_buy_bob', 'tick18': 'idle', 'tick19': 'fills t300_pool_sell_bob', 'tick20': 'fills t300_pool_sell_alice', 'tick21': 'idle', 'tick22': 'fills t300_pool_buy_carol', 'tick23': 'idle'}
# What became of every order.
FATE = {'t300_buy_bob': 'filled tick01', 't300_buy_alice': 'filled tick03', 't300_buy_carol': 'paid back t300_refund_carol', 't300_dust_of_a_stranger': 'paid back t300_refund_dust', 't300_sell_alice': 'filled tick07',
        't300_buy_bob_more': 'filled tick06b', 't300_buy_bob_to_graduation': 'filled tick13', 't200_buy_bob': 'filled tick17', 't300_pool_buy_alice': 'filled tick16', 't300_pool_sell_bob': 'filled tick19',
        't300_pool_sell_alice': 'filled tick20', 't400_buy_bob': 'paid back t400_refund_bob', 't300_buy_alice_late': 'paid back t300_refund_alice', 't300_buy_bob_low': 'paid back t300_refund_bob', 't300_pool_buy_carol': 'filled tick22', 't300_order_for_a_dead_end': 'left'}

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
RECORD_RENT, RING_RENT, MARKET_RENT, FEE, WALLET = rent(11), rent(69), rent(1008), 5000, 400 * SOL9
info = {r[0]: r[1] for r in table('addresses.tsv', 2)}; assert len(info) == 29, 'addresses.tsv: the addresses and the amounts of the run'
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
want = {'program': RING_ID, 'pool': SPP, 'tree': tree, 'custody': custody, 'protocol_config': protocol_config, 'ring_account': ring_account, 'token_program': TOKEN}
for m in LABELS: want.update({f'market_{m}': market_address[m], f'mint_{m}': MINT[m], f'vault_{m}': vault[m], f'creator_tokens_{m}': creator_tokens[m]})
for k, v in want.items(): assert info.get(k) == v.hex(), f'addresses.tsv: {k}'
assert [int(info.get(k, -1)) for k in ('rent_nullifier_record', 'rent_ring_account', 'rent_market', 'rent_empty', 'tree_fee', 'wallet_start', 'ring_bump', 'expiry', 'least_fee')] == [RECORD_RENT, RING_RENT, MARKET_RENT, rent(0), FEE, WALLET, RING_BUMP, EXPIRY, LEAST_FEE], 'rents, fee, wallets and the least fee'
# The ring as every note of it carries it: the commitment to the program id. The run says the same.
RING = hash_bytes(RING_ID); assert (fx / 'ring.txt').read_text() == f'{RING_ID.hex()} {RING:064x}\n' and RING != 0, 'ring.txt: the program id and what a note carries of it'

# ----- the program: the one V49B sealed, and what its source states -----
source = (c / 'program/src/lib.rs').read_text()
def constant(name):
    m = re.search(r'^const ' + name + r':\[u8;32\]=\[([0-9,]+)\];$', source, re.M); assert m, f'the program source does not state {name}'; return bytes(int(v) for v in m.group(1).split(','))
for text in ('const ID:Pubkey=Pubkey::new_from_array([84;32]);', 'const POOL_SEED:&[u8]=b"ghost-v49-market";', 'const ST_SEED:&[u8]=b"ghost-v49-stage";', 'const SUPPLY:u64=1_000_000_000_000_000;', 'const TIERS:[u64;3]=[200,300,400];',
             'compile_error!("TEST ONLY: seeded verifying keys and synthetic keys; never deploy");', 'const PLEN:usize=1008;', 'const ST_CHUNK:usize=900;', 'const ST_MAX:usize=2048;'):
    assert source.count(text) == 1, f'the program source does not state {text}'
assert constant('RING_FIELD') == le32(RING) and constant('PLATFORM') == le32(wallets['platform']['owner']) and constant('MODULUS') == le32(R), 'the ring, the platform and the field order in the program source'
market_vk = (c / 'verifier/market.verifying_key.solana.bin').read_bytes(); refund_vk = (c / 'verifier/refund.verifying_key.solana.bin').read_bytes()
assert (len(market_vk), len(refund_vk)) == (448 + 34 * 64, 448 + 7 * 64), 'the two verifying keys: 33 and 6 public fields'
# The service's own source: it is a program of its own, and the harness holds none of it.
service_source = (c / 'host/src/service.rs').read_text(); harness_source = (c / 'host/tests/market_service.rs').read_text(); binary_source = (c / 'host/src/bin/ghost-service.rs').read_text()
assert harness_source.count('include!(') == 1 and 'include!("../src/core.rs");' in harness_source and '#[path' not in harness_source and not re.search(r'^\s*(pub )?mod ', harness_source, re.M), 'the harness includes the common code and nothing of the service'
assert [l for l in binary_source.splitlines() if l and not l.startswith('//')] == ['#![allow(dead_code,unused_imports)]', 'include!("../core.rs");', 'include!("../service.rs");', 'fn main(){serve()}'], 'the service binary: the common code, the service, and nothing else'
assert 'Mollusk' not in service_source and 'mollusk' not in (c / 'host/src/core.rs').read_text().lower(), 'the service knows no simulated ledger'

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
    value = commitment(wallets[owner]['owner'], asset_bytes, amount, blinding, ring_data); assert f32(value).hex() == h, f'leaf {leaf} ({made_by}): the commitment of the opening'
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
ix_rows = table('instructions.tsv', 8); acc = table('accounts.tsv', 5); lam = table('lamports.tsv', 4); tok = table('tokens.tsv', 4); rec = table('records.tsv', 6)
script = table('script.tsv', 6); refusal_rows = table('refusals.tsv', 6); refusals = {r[0]: r for r in refusal_rows}; refusals_met = []
WATCHED = ROLES + ['tree', 'custody', 'ring_account'] + [f'market_{m}' for m in LABELS]
TOKENS = [x for m in LABELS for x in (f'creator_tokens_{m}', f'vault_{m}')]
accounts_of = {}; lamports_of = {}; tokens_of = {}
for r in acc: accounts_of.setdefault(r[0], []).append(r)
for r in lam: lamports_of.setdefault(r[0], []).append(r)
for r in tok: tokens_of.setdefault(r[0], []).append(r)
assert len({r[2] for r in ix_rows}) == len(ix_rows) and not {r[2] for r in ix_rows} & set(refusals), 'every instruction of the run has a name of its own'
def meta(k, signer, writable): return [k.hex(), str(int(signer)), str(int(writable))]
def legacy_bytes(metas, data, extra=0):
    """The size of a transaction of the common format that carries this one instruction of the program. `extra` 1
    adds the instruction that raises the compute unit limit (a proof needs more than the 200,000 units a transaction
    has by default), 2 also the one that sets a price per unit."""
    keys_ = {m[0] for m in metas} | {RING_ID.hex()}; signers = {m[0] for m in metas if m[1] == '1'}
    return 1 + 64 * len(signers) + 3 + 1 + 32 * len(keys_) + 32 + 1 + 1 + 1 + len(metas) + (2 if len(data) >= 128 else 1) + len(data) + (0, 32 + 3 + 5, 32 + 3 + 5 + 3 + 9)[extra]
balance = {w: None for w in WATCHED}; tokens = {x: (SUPPLY if x.startswith('creator') else 0) for x in TOKENS}
cursor = 0; published = []; summary = []
def take(name, slot, by, program=RING_ID):
    """The next instruction of the ledger: its name, its slot, who signed it, its bytes and its accounts, with what
    it did to every balance this run watches. Every balance starts where the instruction before left it."""
    global cursor
    assert cursor < len(ix_rows), f'{name}: the ledger ends before it'
    seq, s, n, who, p, size, count, cu = ix_rows[cursor]; assert (int(seq), n, int(s), who, p) == (cursor, name, slot, by, program.hex()), f'instructions.tsv: {name} by {by} at slot {slot} expected as instruction {cursor}, found {n} by {who} at {s}'
    data = (sn / f'{cursor:03}-{name}.ix.bin').read_bytes(); mine = accounts_of.get(name, []); metas = [r[2:] for r in mine]
    assert len(data) == int(size) and len(metas) == int(count) and [int(r[1]) for r in mine] == list(range(len(metas))), f'{name}: its bytes and accounts'
    assert [m[0] for m in metas if m[1] == '1'] == [key[by].hex()], f'{name}: signed by {by} and by nobody else'
    l = lamports_of.get(name, []); assert [r[1] for r in l] == WATCHED, f'{name}: lamports.tsv'
    before = {r[1]: int(r[2]) for r in l}; after = {r[1]: int(r[3]) for r in l}
    for w in WATCHED:
        assert balance[w] is None or before[w] == balance[w], f'{name}: {w} did not start where the instruction before left it'
        balance[w] = after[w]
    tk = tokens_of.get(name, []); assert [r[1] for r in tk] == TOKENS and {r[1]: int(r[2]) for r in tk} == tokens, f'{name}: tokens.tsv'
    published.append((name, data, [bytes.fromhex(m[0]) for m in metas])); cursor += 1
    return dict(name=name, slot=slot, seq=int(seq), by=by, data=data, metas=metas, cu=int(cu), delta={w: after[w] - before[w] for w in WATCHED}, tokens={r[1]: int(r[3]) for r in tk})
def settled(x, lamports, token_change=None):
    """What an instruction did to the balances is exactly this, and nothing else."""
    global tokens
    want = {w: 0 for w in WATCHED}; want.update(lamports); assert x['delta'] == want, f"{x['name']}: lamports: {({w: (x['delta'][w], want[w]) for w in WATCHED if x['delta'][w] != want[w]})}"
    wt = dict(tokens); wt.update(token_change or {}); assert x['tokens'] == wt, f"{x['name']}: tokens"; tokens = wt
def size_of(x, kind, extra, **more):
    """What the instruction weighs as a transaction of the common format: alone, with the instruction that raises
    the compute unit limit, and with that and a price per unit. All three fit."""
    sizes = [legacy_bytes(x['metas'], x['data'], k) for k in (0, 1, 2)]
    summary.append(dict(name=x['name'], slot=x['slot'], kind=kind, instruction_bytes=len(x['data']), accounts=len(x['metas']), transaction_bytes=sizes[0], with_a_compute_unit_limit=sizes[1], with_a_limit_and_a_price=sizes[2],
                        needs_a_compute_unit_limit=bool(extra), compute_units=x['cu'], **more))
    assert sizes[2] <= 1232, f"{x['name']}: {sizes[2]} bytes do not fit a transaction of the common format"
def refused(name, slot, by, why):
    """An instruction that was handed in and did not land: the run says so, with the reason it must have."""
    assert name in refusals and refusals[name][:4] == [name, str(slot), by, why], f'{name}: expected to be refused at slot {slot} with {why}; refusals.tsv has {refusals.get(name)}'; refusals_met.append(name)
    return (sn / f'refused-{name}.ix.bin').read_bytes()
def ring_image(active): return b'\x04' + bytes(32) + RING_ID + b'\x00\x00' + bytes([active, RING_BUMP])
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
    """One ring transaction, read from its bytes: the nullifiers of the notes it spends against the newest root, the
    notes it makes, one nullifier record per input, the outputs appended. `head_before` and `tail_after` are the
    accounts a door adds around the pool's own."""
    global queue
    name = x['name']; rail = 'anonymous' if door == 'plain' else 'owner_signed'
    assert (transact['expiry'], transact['rail'], transact['data_hash'], transact['ring_data_hash']) == (EXPIRY, rail, None, None), f'{name}: expiry and rail; no data of the transaction as a whole'
    assert transact['shape'][0] == len(spent_notes) and transact['shape'][1] >= len(made_notes) and transact['shape'] in ((1, 2, 3), (2, 4, 3), (3, 4, 3)), f'{name}: the shape of the proof'
    assert rail != 'anonymous' or transact['default_owner'] == (0, bytes(32)), f'{name}: an anonymous spend of ring notes publishes no owner'
    assert [i for i, _ in transact['inputs']] == [f32(n['nullifier']) for n in spent_notes] and all(j == 0 for _, j in transact['inputs']) and transact['roots'] == [(history, 0)], f'{name}: the nullifiers of the notes it spends, against the newest root'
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
    assert x['metas'] == head_before + pool + tail_after, f'{name}: the account list'
    mine = [r for r in rec if r[0] == name]; assert len(mine) == len(spent_notes), f'{name}: one nullifier record per input'
    for j, r in enumerate(mine):
        queue += 1; records_seen.append([name, str(j)])
        assert r[1:5] == [str(j), records[j].hex(), f32(spent_notes[j]['nullifier']).hex(), str(RECORD_RENT)] and bytes.fromhex(r[5]) == b'\x08' + queue.to_bytes(8, 'little') + bytes(2), f'{name}: nullifier record {j}'
    for n in made_notes: t.append(n['hash'])
    tree_changed(x); settled(x, {payer: stage_rent - FEE, 'tree': FEE - len(spent_notes) * RECORD_RENT})

# ----- stages -----
stages = []       # the stages that are open, in the order they were opened
abandoned = {}    # the stages their owner took back, each with the notes its pool transaction would have made
def stage_begin(prefix, slot, owner, last):
    """A stage is opened with the first chunk of its payload, at the program address of its owner and the SHA-256
    digest of the whole, and its owner pays its rent. `last` is the last slot it may be used in."""
    global stage_rents
    x = take(f'{prefix}.begin', slot, owner); d = x['data']; assert d[0] == 5 and len(d) >= 43, f'{prefix}: stage begin'
    digest = d[1:33]; expiry = num(d[33:41]); length = num(d[41:43]); stage = pda([STAGE_SEED, key[owner], digest], RING_ID)
    assert expiry == last and slot < expiry <= slot + 32 and 256 < length <= 2048 and len(d) - 43 == min(900, length), f'{prefix}: a stage of at most 32 slots, opened with its first chunk'
    assert x['metas'] == [meta(key[owner], 1, 1), meta(stage, 0, 1), meta(SYSTEM, 0, 0)], f'{prefix}: the stage is at the address of its owner and its digest'
    settled(x, {owner: -rent(84 + length)}); size_of(x, 'stage begin', 0, payer=owner); stage_rents += rent(84 + length)
    s = dict(prefix=prefix, key=stage, owner=owner, digest=digest, length=length, payload=d[43:], rent=rent(84 + length), metas=x['metas'][:2], instructions=1); stages.append(s); return s
def stage_writes(s, slot):
    writes = 0
    while len(s['payload']) < s['length']:
        y = take(f"{s['prefix']}.write{writes}", slot, s['owner']); w = y['data']
        assert w[0] == 6 and w[1:33] == s['digest'] and num(w[33:35]) == len(s['payload']) and 1 <= len(w) - 35 <= 900 and y['metas'] == s['metas'], f"{s['prefix']}: the next chunk, in order"
        s['payload'] += w[35:]; settled(y, {}); size_of(y, 'stage write', 0, payer=s['owner']); writes += 1; s['instructions'] += 1
    assert len(s['payload']) == s['length'] and sha(s['payload']) == s['digest'], f"{s['prefix']}: what is staged is what the stage is named for"
def stage_cancel(s, name, slot):
    """Its owner takes a stage back, whole or half written: the rent returns."""
    x = take(name, slot, s['owner']); assert x['data'] == bytes([7]) + s['digest'] and x['metas'] == s['metas'], f'{name}: the cancellation of the stage {s["prefix"]}'
    settled(x, {s['owner']: s['rent']}); size_of(x, 'stage cancel', 0, payer=s['owner']); stages.remove(s)
    # What a stage that never settled had published of its pool transaction: the notes it would have made.
    abandoned[s['prefix']] = [o['hash'] for o in read_transact(s['payload'][256:], name)['outputs']] if len(s['payload']) == s['length'] else None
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
#   A turn: it takes back every stage its wallet owns. Then the payments asked for, in the order they were asked:
#   one is dropped if its market is not one the service runs, if nothing is owed, if less than the least fee is
#   owed, or if the service does not know the address to pay; the first that is not dropped is delivered, and the
#   turn ends. Otherwise the orders it can read, oldest first: the first one of a market it runs that the rules
#   accept now, in the window from this slot to 32 slots on or to the order's last slot, with a fee of at least the
#   least fee, is filled, and the turn ends. An order whose fill cannot be built is set aside for as long as the
#   process lives. A turn that delivers nothing is idle.
vec = lambda s: [s['base'], s['quote'], s['platform'], s['creator']]
def price_of(side, d, held):
    """The least limit a buy accepts and the greatest a sale accepts: the price it is filled at, rounded to the unit."""
    return -(-(held - d['change']) * PRICE_UNIT // d['out']) if side == SIDE_BUY else d['out'] * PRICE_UNIT // held
state = {}; version = {}; created_at = {}; supplied = set(); orders = {}; order_count = 0; files = {}; procs = {}; prepared = {}; outcome = {}; pending = {}; answers = 0; set_asides = {}
def known(p): return {'platform'} | set(files[procs[p]['work']]['addresses']) | {o['maker'] for o in orders.values() if o['way'] == 'public'}
def book(p):
    k = known(p); return sorted((o for o in orders.values() if o['spent_by'] is None and o['maker'] in k and created_at[o['market']] < o['seq']), key=lambda o: o['seq'])
def unread(p): return [o for o in orders.values() if o['way'] == 'hidden' and o['maker'] not in known(p)]
def serves(m): return version.get(m, 0) >= 1 and num(image[m][AT['key']:AT['nonce']]) == key_commitment(service_key(m, version[m]))
def fill_of(o, slot):
    """What filling an order in this slot comes to by the rules of the launch profile, if they accept it."""
    last = min(slot + 32, o['last_slot'])
    if slot > o['last_slot']: return None
    try: n, d = (buy if o['side'] == SIDE_BUY else sell)(state[o['market']], BPS[o['market']], o['held'], o['limit'], o['last_slot'], last)
    except Refused: return None
    return n, d, [slot, last]
def keys_of(m): return dict(key=service_key(m, version[m] + 1), key_before=service_key(m, version[m]) if version[m] else None)
def decide(p, slot, turn):
    """One turn: what the service takes back, what it drops, and the one thing it delivers, with the state of the
    market it saw when it decided."""
    proc = procs[p]; f = files[proc['work']]; parts = []
    stale = [s for s in stages if s['owner'] == 'service']
    for i, s in enumerate(stale): stage_cancel(s, f'{turn}.cancel{i}', slot)
    if stale: parts.append(f'cancelled={len(stale)}')
    while f['claims']:
        m, who = f['claims'][0]
        why = 'not_open' if not serves(m) else 'nothing_owed' if state[m][who] == 0 else 'too_little' if state[m][who] < LEAST_FEE else 'no_address' if who not in known(p) else None
        if why is None:
            return parts, dict(kind='claim', m=m, tells=f'pays {who} of {m}', delivery=f'claim-{MINT[m][:4].hex()}-{who}-v{version[m]}-s{slot}', seen=image[m][AT['state']:AT['anchors']],
                               row=dict(op=CLAIM_PLATFORM if who == 'platform' else CLAIM_CREATOR, old=state[m], new=dict(state[m], **{who: 0}), version=version[m], window=[slot, slot + 32], paid=state[m][who], change=0, payee=who, order=None, **keys_of(m)))
        f['claims'].pop(0); parts.append(f'{why}={who}')
    for o in book(p):
        m = o['market']
        if o['name'] in proc['set_aside'] or not serves(m): continue
        got = fill_of(o, slot)
        if got is None or got[1]['fee'] < LEAST_FEE: continue
        # Nothing can be encrypted to the address this order pays: its fill cannot be built.
        if o['maker'] == 'dead_end': proc['set_aside'].add(o['name']); set_asides[p] = set_asides.get(p, 0) + 1; parts.append(f"set_aside={o['leaf']}"); continue
        n, dd, window = got
        return parts, dict(kind='fill', m=m, tells=f"fills {o['name']}", delivery=f"fill-{o['leaf']}-v{version[m]}-s{slot}", seen=image[m][AT['state']:AT['anchors']],
                           row=dict(op=BUY if o['side'] == SIDE_BUY else SELL, old=state[m], new=n, version=version[m], window=window, paid=dd['out'], change=dd['change'], payee=o['maker'], order=o, **keys_of(m)))
    return parts + ['idle'], None
def status_of(p):
    proc = procs[p]
    return (f"STATUS read={cursor} leaves={len(t.leaves)} markets={len(created_at)} open={sum(serves(m) for m in created_at)} orders={len(book(p))} unread={len(unread(p))} addresses={len(known(p))} "
            f"asked={len(files[proc['work']]['claims'])} set_aside={len(proc['set_aside'])} pool_proofs={proc['proofs']}")
def quote_of(m, side, amount):
    if m not in created_at or not serves(m): return 'NO-QUOTE not_open'
    try: n, d = (buy if side == SIDE_BUY else sell)(state[m], BPS[m], amount)
    except Refused: return 'NO-QUOTE not_fillable'
    if d['fee'] < LEAST_FEE: return 'NO-QUOTE too_small'
    return f"QUOTE out={d['out']} fee={d['fee']} price={price_of(side, d, amount)} change={d['change']} graduates={int(n['phase'] != state[m]['phase'])}"
def register_of(p, who):
    if who not in PEOPLE: return 'NOT-AN-ADDRESS'
    before = known(p); waiting = [o for o in orders.values() if o['way'] == 'hidden' and o['maker'] == who and who not in before]
    if who not in before: files[procs[p]['work']]['addresses'].append(who)
    return f"REGISTERED orders_read={sum(1 for o in waiting if o['spent_by'] is None and created_at[o['market']] < o['seq'])}"
def claim_of(p, m, who):
    if who not in ('platform', 'creator'): return 'NO-SUCH-LEDGER'
    if m not in created_at: return 'NO-SUCH-MARKET'
    f = files[procs[p]['work']]
    if (m, who) in f['claims']: return 'ASKED-BEFORE'
    f['claims'].append((m, who)); return 'QUEUED'
def opening_of(p, m, slot):
    if m not in created_at: return 'NOT-READY no_such_market'
    if version[m] != 0: return 'NOT-READY the_market_is_open'
    if m not in supplied: return 'NOT-READY the_two_notes_the_market_was_created_for_are_not_on_the_ledger,_or_not_readable'
    procs[p]['proofs'] += 1; prepared.setdefault(m, {})[slot] = procs[p]['work']; return 'OPENING 3'

# ----- a transition through the market door -----
def market_door(name, slot, payer, m, s, row, proven):
    """The market door, read from its bytes: the statement the program writes, the pool transaction, the checkpoint,
    what was paid, and the market account that follows."""
    global checkpoints, statements, opened_results
    x = take(name, slot, payer); d = x['data']; assert d[0] == 8 and d[1:33] == s['digest'] and len(d) == 33 + 433, f'{name}: the market door, for this stage'
    fresh = d[33:]; payload = s['payload']; proof, public = proven; assert payload[:256] == proof, f'{name}: the staged proof is the one the circuit tool made'
    assert (sn / f"{x['seq']:03}-{name}.payload.bin").read_bytes() == payload, f'{name}: the payload file is not what was staged'
    tr = read_transact(payload[256:], name); img = image[m]; stored_version = num(img[AT['version']:AT['phase']]); stored_phase = num(img[AT['phase']:AT['state']])
    # The statement as the program writes it: what the account holds, what the pool transaction is, what is new.
    statement = [img[AT['config'] + 32 * i:AT['config'] + 32 * i + 32] for i in range(8)] + [img[AT['state']:AT['anchors']], fresh[:32], le32(stored_phase), le32(fresh[32]), le32(stored_version), le32(num(fresh[33:41])), le32(num(fresh[41:49])),
                 img[AT['anchors']:AT['anchors'] + 32], img[AT['anchors'] + 32:AT['key']], tr['outputs'][0]['hash'][::-1], tr['outputs'][1]['hash'][::-1], tr['private_tx_hash'][::-1], img[AT['key']:AT['nonce']], fresh[49:81]] + [fresh[81 + 32 * i:113 + 32 * i] for i in range(11)]
    assert statement == public, f'{name}: the statement the program writes from its account, the pool transaction and the instruction is not the one that was proven'; statements += 1
    # The program's own rules: the opening is its creator's, the clock is inside the window, the phase is one of two.
    first, last = num(fresh[33:41]), num(fresh[41:49]); assert stored_version == row['version'] == version[m] and [first, last] == row['window'] and first <= slot <= last and last - first <= 32 and fresh[32] in (0, 1), f'{name}: version and window'
    assert stored_version > 0 or img[AT['creator']:AT['mint']] == key[payer], f'{name}: an opening delivered by somebody else'
    # What the transaction spends and makes: the market's two reserve notes and, for a fill, the order.
    ins = list(reserve[m]); outs = made[name]; o = row['order']
    if o: ins.append(by_leaf[o['leaf']]); assert slot <= last <= o['last_slot'] and o['spent_by'] is None, f'{name}: lands no later than the last slot of its order'
    transact_step(x, 'market', payer, tr, ins, outs, [meta(market_address[m], 0, 1)], [meta(market_address[m], 0, 0), meta(s['key'], 0, 1)], s['rent']); stages.remove(s)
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
    reserve[m] = outs[:2]; state[m] = dict(row['new']); version[m] += 1
    if o: o['spent_by'] = name
    size_of(x, 'market door', 1, payer=payer, inputs=len(ins), outputs=len(outs), payload_bytes=len(payload), transactions=s['instructions'] + 1)
def opening_row(m, window, k): return dict(op=OPEN, old=dict(base=0, quote=0, platform=0, creator=0, phase=CURVE), new=dict(FRESH), version=0, window=window, paid=0, change=0, payee=None, order=None, key=k, key_before=None)

# ----- the run, played again from the script -----
# 100 and 102, before anybody else moves: the program registers as a ring; the pool's governance activates the ring.
x = take('registration', 100, 'platform'); assert x['data'] == b'\x01' and x['metas'] == [meta(key['platform'], 1, 1), meta(protocol_config, 0, 0), meta(ring_account, 0, 1), meta(SYSTEM, 0, 0), meta(SPP, 0, 0)], 'registration: the first instruction and its five accounts'
settled(x, {'platform': -RING_RENT, 'ring_account': RING_RENT}); size_of(x, 'registration', 0, payer='platform'); assert (sn / 'registration.ring.bin').read_bytes() == ring_image(0), 'the ring\'s account as registered: no authority, not active'
x = take('activation', 102, 'governance', SPP); assert x['data'] == bytes([11, 1, 0]) and x['metas'] == [meta(key['governance'], 1, 0), meta(protocol_config, 0, 0), meta(ring_account, 0, 1)], 'activation: the pool\'s own instruction, signed by its governance, the authority rail left off'
settled(x, {}); assert (sn / 'activation.ring.bin').read_bytes() == ring_image(1), 'the ring\'s account once activated'
assert all(balance[w] + (RING_RENT if w == 'platform' else 0) == WALLET for w in ROLES), 'every wallet starts with the same lamports'
assert [int(r[0]) for r in script] == list(range(len(script))) and [int(r[1]) for r in script] == sorted(int(r[1]) for r in script), 'script.tsv: in order'
by_name = {r[3]: r for r in script if r[2] == 'tick'}
def said(row, want):
    global answers
    assert row[5] == want, f'script line {row[0]} ({row[2]} {row[3]} {row[4]}): the answer is {row[5]!r}; by the policy stated here it is {want!r}'; answers += 1
for row in script:
    _, slot, kind, name, detail, answer = row; slot = int(slot); d = fields(detail)
    if kind in ('kill', 'quit', 'status', 'quote', 'register', 'claim', 'opening') or kind == 'tick': assert (d.get('by') if kind == 'tick' else name) in procs, f'script line {row[0]}: no such copy of the service is running'
    if kind == 'spawn':
        assert name not in procs, f'{name}: started while it runs'; files.setdefault(d['work'], dict(addresses=[], claims=[])); procs[name] = dict(work=d['work'], set_aside=set(), proofs=0); said(row, 'READY')
    elif kind in ('kill', 'quit'): procs.pop(name); said(row, '-' if kind == 'kill' else 'BYE')
    elif kind == 'status': said(row, status_of(name))
    elif kind == 'quote': said(row, quote_of(d['market'], int(d['side']), int(d['amount'])))
    elif kind == 'register': said(row, register_of(name, d['who']))
    elif kind == 'claim': said(row, claim_of(name, d['market'], d['who']))
    elif kind == 'opening': said(row, opening_of(name, d['market'], slot))
    elif kind == 'create':
        # ---- a market is created: the data is the fee tier, the creator's owner hash, the state the market will be
        # opened from and the two notes its creator deposits, then the name, the symbol and the link.
        m = d['market']; x = take(name, slot, 'creator'); assert name == f'create_{m}' and m in LABELS and m not in created_at, f'{name}: a market of this run, created once'; _, bps, _, title, symbol, link = MARKETS[LABELS.index(m)]; supply, lamport = made[f'supply_{m}']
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
        m = d['market']; assert m in created_at and m not in supplied, f'{name}: after the creation, once'; deposit_step(take(name, slot, 'creator'), 'creator', made[name], [32, 32], m); supplied.add(m); said(row, '-')
    elif kind == 'fund':
        n, = made[name]; assert (n['owner'], n['amount'], n['asset'], n['what']) == (d['to'], int(d['amount']), 'sol', 'funding'), f'{name}: a first note'; deposit_step(take(name, slot, 'funder'), 'funder', [n], [0]); said(row, '-')
    elif kind == 'junk':
        # ---- what a stranger deposits for a market's address: a note that is the market's and that nobody can use.
        n, = made[name]; m = d['market']; assert (n['owner'], n['amount'], n['asset'], n['what']) == (f'market_{m}', int(d['amount']), 'sol', 'stray'), f'{name}: a stray note of the market'
        x = take(name, slot, 'stranger')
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
        assert o['nonce'] == prf64('order-nonce', order_count) and slot <= o['last_slot'] and m in created_at, f'{name}: the number drawn for it; made before it lapses, for a market that exists'
        n = made[name][0]; o['leaf'] = n['leaf']; assert (n['what'], n['ring_data'], n['owner'], n['amount'], n['asset']) == ('order', order_hash(o, wallets[who]), f'market_{m}', o['held'], 'sol' if o['side'] == SIDE_BUY else m), f'{name}: the order note'
        if kind == 'public':
            # A public wallet's order: a deposit, with a blinding its maker draws and a body for the market's viewing key.
            assert o['side'] == SIDE_BUY and n['blinding'] == prf('public-order-blinding', order_count) and len(made[name]) == 1, f'{name}: a public wallet holds lamports'; x = take(name, slot, who); deposit_step(x, who, [n], [156])
        else:
            # An order from shielded notes: the plain door, the anonymous rail, a relayer pays. Its maker spends one
            # note of hers; which one, the instruction says only by its nullifier.
            x = take(name, slot, 'relayer'); assert x['data'][:2] == bytes([3, 19]), f'{name}: the plain transact door and the pool\'s ring_transact'
            tr = read_transact(x['data'][2:], name); assert len(tr['inputs']) == 1 and tr['inputs'][0][0] in by_nullifier, f'{name}: one note in'
            note_in = by_nullifier[tr['inputs'][0][0]]; outs = made[name]; assert (note_in['owner'], note_in['asset'], note_in['leaf']) == (who, 'sol' if o['side'] == SIDE_BUY else m, int(d['input'])) and note_in['amount'] >= o['held'], f'{name}: its maker pays with a note of her own, in the asset the order holds'
            assert [k['what'] for k in outs] == ['order'] + (['rest'] if note_in['amount'] > o['held'] else []) and sum(k['amount'] for k in outs) == note_in['amount'] and all(k['owner'] == who and k['asset'] == note_in['asset'] for k in outs[1:]), f'{name}: the order note, and the rest back to its maker'
            transact_step(x, 'plain', 'relayer', tr, [note_in], outs, [], []); size_of(x, 'hidden order', 1, payer='relayer', outputs=len(outs))
        o['seq'] = x['seq']; orders[name] = o; said(row, '-')
    elif kind == 'deliver':
        # ---- the creator delivers an opening the service prepared for her: a stage and the market door, signed by
        # her alone. Which preparation it is, the stage says by its last slot.
        m = d['market']; begin = (sn / f'refused-{name}.begin.ix.bin') if f'{name}.begin' in refusals else (sn / f'{cursor:03}-{name}.begin.ix.bin'); assert begin.is_file(), f'{name}: its first instruction neither landed nor was refused'; last = num(begin.read_bytes()[33:41]); asked = last - 32
        assert asked in prepared.get(m, {}), f'{name}: no opening was prepared for a stage that ends at slot {last}'
        if slot >= last:
            # Too late: the 32 slots of the preparation are over, and the first instruction is refused. Nothing lands.
            refused(f'{name}.begin', slot, 'creator', 'Err(Custom(7422))'); said(row, 'refused Err(Custom(7422))')
        else:
            s = stage_begin(name, slot, 'creator', last); stage_writes(s, slot)
            market_door(f'{name}.door', slot, 'creator', m, s, opening_row(m, [asked, asked + 32], service_key(m, 1)), exported(prepared[m][asked], f'open-{MINT[m][:4].hex()}-s{asked}', 33)); said(row, 'landed')
    elif kind == 'alone':
        # ---- the creator opens a market with a pool key of her own and proofs she made herself.
        m = d['market']; assert m in OWN_KEY and m in supplied and version[m] == 0, f'{name}: the market its creator opens herself'; s = stage_begin(name, slot, 'creator', slot + 32); stage_writes(s, slot)
        market_door(f'{name}.door', slot, 'creator', m, s, opening_row(m, [slot, slot + 32], OWN_KEY[m]), exported('clients', name, 33)); assert not serves(m), f'{m}: the service\'s key opens a market its creator opened with her own'; said(row, 'landed')
    elif kind == 'refund':
        # ---- a refund: its maker built it; a relayer stages it and delivers it through the refund door. No market
        # account is involved, and no service.
        o = orders[d['order']]; m = o['market']; assert o['spent_by'] is None and slot > o['last_slot'], f'{name}: an order nobody filled, after its last slot'
        proof, public = exported('clients', name, 6); s = stage_begin(name, slot, 'relayer', slot + 32); stage_writes(s, slot)
        x = take(f'{name}.door', slot, 'relayer'); dd = x['data']; assert dd[0] == 9 and dd[1:33] == s['digest'] and len(dd) == 105 and dd[33:65] == MINT[m], f'{name}: the refund door, for this stage and the mint of its market'
        not_before = num(dd[65:73]); assert s['payload'][:256] == proof and not_before == o['last_slot'] + 1 <= slot, f'{name}: the order has lapsed'
        assert (sn / f"{x['seq']:03}-{name}.door.payload.bin").read_bytes() == s['payload'], f'{name}: the payload file is not what was staged'
        tr = read_transact(s['payload'][256:], name); statement = limbs(market_address[m]) + [le32(RING), le32(not_before), tr['private_tx_hash'][::-1], dd[73:105]]
        assert statement == public, f'{name}: the statement the program writes is not the one that was proven'; statements += 1
        spent_note = by_leaf[o['leaf']]; back, = made[f'{name}.door']; nonce = num(public[4])
        transact_step(x, 'refund', 'relayer', tr, [spent_note], [back], [], [meta(market_address[m], 0, 0), meta(s['key'], 0, 1)], s['rent']); stages.remove(s)
        # Paid back whole, in the asset the order holds, to the address the order names; and its maker opens what was
        # paid with the blinding of her order note.
        blinding = (num(public[5]) - result_pad(spent_note['blinding'], nonce, 0)) % R
        assert (back['owner'], back['asset'], back['amount'], back['what'], back['blinding']) == (o['maker'], spent_note['asset'], spent_note['amount'], 'refund', blinding) and commitment(wallets[o['maker']]['owner'], spent_note['asset_bytes'], spent_note['amount'], blinding) == back['hash'], f'{name}: the note paid back'
        opened_results += 1; o['spent_by'] = name; size_of(x, 'refund door', 1, payer='relayer', payload_bytes=len(s['payload']), transactions=s['instructions'] + 1); said(row, 'landed')
    elif kind == 'tick':
        # ---- one turn of a copy of the service.
        p = d['by']; fate = d['fate']
        if 'inside' in d:
            # Another copy is in the middle of its turn: it decided before this one began, and nothing of its
            # delivery has reached the ledger yet.
            first = by_name[d['inside']]; assert fields(first[4]).get('raced') == name and int(first[1]) == slot; pending[d['inside']] = decide(fields(first[4])['by'], slot, d['inside'])
        parts, plan = pending.pop(name) if 'raced' in d else decide(p, slot, name)
        if plan is None: outcome[name] = 'idle'; said(row, ' '.join(parts)); continue
        proc = procs[p]; proc['proofs'] += 1; m = plan['m']; delivery = plan['delivery']; tells = plan['tells']
        proven = exported(proc['work'], delivery, 33); assert proven[1][8] == plan['seen'], f'{name}: the service proved from the state it saw when it decided'
        s = stage_begin(name, slot, 'service', slot + 32)
        if fate == 'crash1':
            # The process stops after the first instruction of its delivery landed: a stage, half written, is left.
            assert len(s['payload']) < s['length']; procs.pop(p); outcome[name] = tells + ', stopped'; said(row, 'STOPPED'); continue
        stage_writes(s, slot); assert s['payload'][:256] == proven[0], f'{name}: the staged proof is the one the circuit tool made'
        if fate == 'lose':
            # The door never reaches the ledger. The stage stays until the service takes it back.
            outcome[name] = tells + ', lost'; said(row, ' '.join(parts + [f'not_landed={delivery} why=LOST']))
        elif 'raced' in d:
            # The other copy's delivery landed first. This door proves a transition from a state the market has left:
            # the program writes another statement than the one proven, and refuses.
            door = refused(f'{name}.door', slot, 'service', 'Err(Custom(7435))'); assert door[0] == 8 and door[1:33] == s['digest'] and plan['seen'] != image[m][AT['state']:AT['anchors']], f'{name}: a door for a state the market has left'
            outcome[name] = tells + ', raced'; said(row, ' '.join(parts + [f'not_landed={delivery} why=Err(Custom(7435))']))
        else:
            assert fate == 'land'; market_door(f'{name}.door', slot, 'service', m, s, plan['row'], proven)
            if plan['kind'] == 'claim': files[proc['work']]['claims'].pop(0)
            outcome[name] = tells; said(row, ' '.join(parts + [f'delivered={delivery}']))
    else: raise AssertionError(f'script line {row[0]}: {kind}?')
assert cursor == len(ix_rows) and answers == len(script) and not procs and not pending, 'the ledger and the script end together, and no copy of the service is left running'
assert refusals_met == [r[0] for r in refusal_rows], f'refusals.tsv: exactly the refusals this run must have, in order: {refusals_met}'
assert outcome == STORY, f'the turns of the service: {({k: (outcome.get(k), STORY.get(k)) for k in set(outcome) | set(STORY) if outcome.get(k) != STORY.get(k)})}'
fate_of = {n: ('left' if o['spent_by'] is None else ('paid back ' + o['spent_by']) if 'refund' in o['spent_by'] else 'filled ' + o['spent_by'].split('.')[0]) for n, o in orders.items()}
assert fate_of == FATE, f'what became of the orders: {({k: (fate_of.get(k), FATE.get(k)) for k in set(fate_of) | set(FATE) if fate_of.get(k) != FATE.get(k)})}'
assert not stages, 'a stage is left on the ledger'

# ----- what is left at the end -----
for m in LABELS:
    assert (sn / f'final-{m}.market.bin').read_bytes() == image[m], f'{m}: the market account at the end'
    assert num(image[m][AT['version']:AT['phase']]) == version[m] and num(image[m][AT['phase']:AT['state']]) == state[m]['phase'], f'{m}: version and phase at the end'
final_tree = (sn / 'final.tree.bin').read_bytes(); assert len(final_tree) == 40080 and f32(t.root) in final_tree, 'the tree account at the end holds the last root computed here'
assert len(t.leaves) == N and queue == len(rec) == len(spent) and history == len({int(r[1]) for r in leaf_rows}), 'leaves, roots and nullifier records of the run: one root for each slot in which the tree changed'
assert [r[:2] for r in rec] == records_seen, 'records.tsv: the nullifier records in ledger order'
assert len(set(tags_seen)) == len(tags_seen) == N, 'one tag a note, and none is used twice'
# The notes nobody spent say what the pool holds: custody in lamports, each vault in tokens, each supply whole.
unspent = [n for n in by_leaf.values() if n['leaf'] not in spent]; held = {}; stray = {m: sum(n['amount'] for n in unspent if n['what'] == 'stray' and n['owner'] == f'market_{m}') for m in LABELS}
for n in unspent: held[n['owner'], n['asset']] = held.get((n['owner'], n['asset']), 0) + n['amount']
assert sum(v for (_, a), v in held.items() if a == 'sol') == balance['custody'] - rent(0), 'custody is what the unspent notes hold in lamports'
for m in LABELS:
    assert sum(v for (_, a), v in held.items() if a == m) == SUPPLY == tokens[f'vault_{m}'] and tokens[f'creator_tokens_{m}'] == 0, f'{m}: the supply is whole, in the pool\'s vault, and its creator holds none of it in public'
    s = state[m]; assert held[f'market_{m}', m] == s['base'] and held[f'market_{m}', 'sol'] == s['quote'] + s['platform'] + s['creator'] + DUST + stray[m], f'{m}: the two reserve notes hold the reserves, what is owed in fees and the lamport; the rest of what its address owns is what strangers left there'
assert all(n['what'] != 'order' for n in unspent) and sorted(n['amount'] for n in unspent if n['what'] == 'stray') == [1, 5000, SOL9], 'no order note is left; what the stranger deposited for nobody stays where it is'
# The three markets at the end: one graduated and run by the service, one on its curve and run by the service, one
# opened by its creator and run by nobody.
assert (state['t300']['phase'], state['t200']['phase'], version['t400'], serves('t300'), serves('t200'), serves('t400')) == (POOL, CURVE, 1, True, True, False) and state['t400'] == FRESH, 'the three markets at the end'
# What the run cost each wallet in public. The wallets of the two hidden traders never moved.
landed = [(x['name'], x['kind'], x.get('payer')) for x in summary]; doors = lambda who: sum(1 for _, k, p in landed if k in ('market door', 'refund door') and p == who)
publicly = {r: sum(o['held'] for o in orders.values() if o['way'] == 'public' and o['maker'] == r) for r in ROLES}
spent_public = {r: WALLET - balance[r] for r in ROLES}; hidden_orders = sum(1 for o in orders.values() if o['way'] == 'hidden')
want_spent = {'creator': 3 * MARKET_RENT + 3 * DUST + 3 * FEE, 'platform': RING_RENT, 'alice': 0, 'bob': publicly['bob'], 'carol': 0, 'relayer': (hidden_orders + doors('relayer')) * FEE, 'funder': 14 * SOL9, 'governance': 0,
              'stranger': publicly['stranger'] + sum(stray.values()), 'service': doors('service') * FEE}
assert spent_public == want_spent and (doors('service'), doors('relayer'), doors('creator'), hidden_orders) == (12, 5, 3, 8), f'what the run cost each wallet: {spent_public} / {want_spent}'
assert balance['ring_account'] == RING_RENT and all(balance[f'market_{m}'] == MARKET_RENT for m in LABELS), 'the ring\'s account and the market accounts'
# The service's wallet paid the tree fee of what it delivered and nothing else: every stage it opened it closed or
# took back, also the two a stop and a lost door left behind.
assert sum(1 for _, k, p in landed if k == 'stage cancel' and p == 'service') == 3 and sum(1 for _, k, p in landed if k == 'stage begin' and p == 'service') == 15, 'stages of the service: fifteen opened, twelve closed by their door, three taken back'
# The three stages it took back. The one a stop left half written shows nothing whole. The one whose door was lost
# had published the notes of a fill; the fill that landed a turn later makes other notes: nothing ties the two.
# The one that lost the race to the other copy would have made the very notes the other copy's delivery made: two
# copies with one master make one and the same transaction.
every_leaf = {f32(n['hash']) for n in by_leaf.values()}
assert sorted(abandoned) == ['tick06', 'tick12', 'tick15'] and abandoned['tick12'] is None and len(abandoned['tick15']) == 3 and not set(abandoned['tick15']) & every_leaf, 'a delivery made again shares a note with the one that was lost'
assert abandoned['tick06'] == [f32(n['hash']) for n in made['tick06b.door']], 'the two copies of the service did not make the same transaction'

# ----- what the ledger saw -----
# Everything the run published: every instruction's bytes and accounts (the staged payloads are among them), every
# state of every market account. Each wallet is searched for by everything that could name it: its Solana address,
# its owner hash, its nullifier key, its viewing key and the hash of its shielded address.
def marks(w): return {'address': w['key'], 'owner hash': f32(w['owner']), 'owner hash, reversed': le32(w['owner']), 'nullifier key': f32(w['nk']), 'nullifier key, reversed': le32(w['nk']), 'viewing key': w['viewing'][1:],
                      'shielded address': f32(poseidon(w['owner'], hash_bytes(w['viewing']))), 'shielded address, reversed': le32(poseidon(w['owner'], hash_bytes(w['viewing'])))}
states = sorted((p.name, p.read_bytes()) for p in sn.iterdir() if p.name.endswith('.market.bin')); assert len(states) == 3 + 15 + 3, 'every state of every market account: three creations, fifteen doors, three at the end'
signed = {r: [] for r in ROLES}
for seq, slot, n, who, *_ in ix_rows: signed[who].append(n)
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
for r in ('bob', 'stranger', 'funder', 'governance', 'relayer', 'service'):
    assert seen[r] == ({n: {'address (account)'} for n in signed[r]}, 0), f'{r}: named by what its wallet signed, as the signer, and by nothing else'
assert signed['bob'] == [n for n, o in orders.items() if o['way'] == 'public' and o['maker'] == 'bob'] and len(signed['stranger']) == 4 and signed['funder'] == ['fund_alice', 'fund_carol'] and signed['governance'] == ['activation'], 'what the public wallets signed: their deposits'
assert all(n.startswith('tick') for n in signed['service']) and len(signed['service']) == 15 + 14 + 12 + 3, 'the service\'s wallet signed its stages, its doors and its cancellations, and nothing else'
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
    want_where = {f'create_{m}'} | {x['name'] for x in summary if x['kind'] in ('market door', 'refund door') and market_address[m].hex() in [r[2] for r in accounts_of[x['name']]]}
    assert where == want_where and all(n.startswith('create_') or n.endswith('.door') for n in where), f'{m}: named by its creation and its doors only'
# Nothing the run published holds a hidden number in the clear: not a reserve, a fee, an amount paid, a hidden
# order's amount, a blinding or a pool key. What a deposit shows by its nature is public and is not searched for.
deposits_made = {x['name'] for x in summary if x['kind'] in ('deposit', 'public order')}
public_numbers = {SUPPLY, 0} | {n['amount'] for name in deposits_made for n in made[name]}
hidden_numbers = set(); pool_keys = {service_key(m, v) for m in ('t300', 't200') for v in range(1, version[m] + 1)} | set(OWN_KEY.values())
for m in LABELS: hidden_numbers |= set(vec(state[m]))
hidden_numbers |= {n['amount'] for n in by_leaf.values()} | {o['held'] for o in orders.values() if o['way'] == 'hidden'}
hidden_numbers = {v for v in hidden_numbers - public_numbers if v >= 2**24}
blindings = {n['blinding'] for n in by_leaf.values()} | pool_keys
searched = [v.to_bytes(8, 'little') for v in hidden_numbers] + [f32(v) for v in blindings] + [le32(v) for v in blindings]
found_in_the_clear = [(name, v.hex()) for name, data, _ in published if name not in deposits_made for v in searched if v in data] + [(name, v.hex()) for name, img in states for v in searched if v in img]
assert not found_in_the_clear and len(hidden_numbers) >= 30 and len(pool_keys) == version['t300'] + version['t200'] + 1, f'a hidden value in the clear: {found_in_the_clear[:3]}'

# ----- the run, as its log says -----
log = (e / 'service-run.txt').read_text().splitlines(); turns = sum(1 for r in script if r[2] == 'tick'); starts = sum(1 for r in script if r[2] == 'spawn')
ran = (f"GHOST V50A MARKET SERVICE RAN markets=3 run_by_the_service=2 run_by_their_creator=1 service_starts={starts} turns={turns} orders=15 filled=10 paid_back=5 market_doors=15 deposits=15 "
       f"pool_proofs_of_the_clients=14 refused={len(refusal_rows)} leaves={N} history={history} instructions={len(ix_rows)}")
assert ran in log and (starts, turns, N, history, len(ix_rows), len(refusal_rows), len(script)) == (4, 24, 79, 37, 91, 2, 101), f'the run: {ran}'
assert 'test result: ok. 1 passed; 0 failed' in ' '.join(log), 'the harness passed'
for p in ('a', 'b'):
    err = (e / f'service-{p}.stderr.txt').read_text()
    # Each time a copy of the service met the order for the dead end, the failure it caught is in its error stream.
    assert err.count('NonContributoryKey') == set_asides[p] >= 1, f'service {p}: the failures it caught and set aside: {err.count("NonContributoryKey")} / {set_asides[p]}'

# ----- summary -----
by_kind = {}
for srow in summary: by_kind.setdefault(srow['kind'], []).append(srow)
sizes = {k: max(x['with_a_limit_and_a_price'] for x in v) for k, v in by_kind.items()}; units = {k: [min(x['compute_units'] for x in v), max(x['compute_units'] for x in v)] for k, v in by_kind.items()}
assert sizes['hidden order'] == 1224 and sizes['stage begin'] == 1232 and sizes['market door'] == 988 and sizes['refund door'] == 559, f'sizes: {sizes}'
assert {x['transactions'] for x in by_kind['market door']} == {3} and {x['transactions'] for x in by_kind['refund door']} == {2}, 'transactions a transition and a refund take'
elf = (c / 'sbf/ghost_atomic_cpi_gate.so').read_bytes()
status = {
    'suite_revision': 'V50A', 'release': 'BLOCKED', 'service_as_a_process_under_mollusk': 'PASSED_LOCAL_SEEDED_KEYS', 'signed_ledger_run': 'NOT_PERFORMED', 'independent_audit': 'NOT_PERFORMED', 'production_ceremony': 'NOT_PERFORMED',
    'program_sha256': hashlib.sha256(elf).hexdigest(), 'program_bytes': len(elf), 'program': 'the one V49B sealed, unchanged',
    'markets': 3, 'markets_run_by_the_service': 2, 'markets_run_by_their_creator': 1, 'service_starts': starts, 'turns': turns, 'turns_by_outcome': {k: sum(1 for v in outcome.values() if v.split(' ')[0] == k and ',' not in v) for k in ('fills', 'pays', 'idle')},
    'deliveries_that_did_not_land': {'stopped': 1, 'door_lost': 1, 'lost_a_race_to_another_copy': 1}, 'stages_taken_back_by_the_service': 3, 'orders': {'from_shielded_notes': hidden_orders, 'by_public_deposit': 7, 'filled': 10, 'paid_back': 5},
    'orders_the_service_left_alone': {'pays_an_address_it_was_never_given': 1, 'fee_below_the_least': 1, 'lapsed_before_its_next_turn': 1, 'limit_never_met': 1, 'market_it_does_not_run': 1, 'fill_cannot_be_built': 1},
    'answers_predicted_here': answers, 'refused': len(refusal_rows), 'instructions': len(ix_rows), 'leaves': N, 'nullifier_records': len(rec), 'roots': history, 'notes_unspent': len(unspent),
    'statements_rebuilt_here_from_the_ledger': statements, 'checkpoints_decrypted_here': checkpoints, 'payments_opened_here': opened_results, 'least_fee_lamports': LEAST_FEE,
    'largest_transaction_bytes_with_a_compute_unit_limit_and_a_price': sizes, 'compute_units_with_the_pool_as_run': units,
    'named_by_instructions': {r: len(seen[r][0]) for r in ROLES}, 'hidden_numbers_searched': len(hidden_numbers), 'blindings_and_keys_searched': len(blindings), 'hidden_values_found_in_the_clear': 0,
}
(e / 'gate-status.json').write_text(json.dumps(status, indent=1, sort_keys=True) + '\n')
for k in ('hidden order', 'public order', 'market door', 'refund door', 'stage begin', 'stage write', 'stage cancel', 'create market'):
    print(f"GHOST V50A {k}: {len(by_kind[k])} instructions, largest transaction {sizes[k]} of 1232 bytes with a compute unit limit and a price, compute units {units[k][0]}..{units[k][1]}")
print(f"GHOST V50A the checker predicted {answers} answers and {turns} turns of the service from its stated policy, rebuilt {statements} statements from the ledger, decrypted {checkpoints} checkpoints and opened {opened_results} payments; hidden values in the clear: 0")
print('GHOST V50A MARKET SERVICE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY')
V50A_CHECK_PY
(cd "$C" && sha256sum DO_NOT_DEPLOY.txt MARKET-DOOR.md MARKET-PROGRAM.md MARKET-SERVICE.md spp.so token.so check.py tools/xark sbf/ghost_atomic_cpi_gate.so program/{Cargo.toml,Cargo.lock,src/lib.rs} verifier/{Cargo.toml,src/lib.rs,market.verifying_key.solana.bin,refund.verifying_key.solana.bin} host/{Cargo.toml,Cargo.lock,src/core.rs,src/service.rs,src/bin/ghost-service.rs,tests/market_service.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} refund/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} > evidence/sources.sha256)
for pin in 'bb892c20549562e22de502fc27982db6c750342428516375ccbb96e563a6ac18  host/src/core.rs' 'cf364360cb9f45590c262382c402a8f769c7b2eade861ed86b8fb258c598adef  host/src/service.rs' 'b3b248d2020aa9e8ab5b3f7ff714755b7bce97394b3c6718b4f9c66ee0215c44  host/src/bin/ghost-service.rs' 'ae96d0edc02fb66830b1a1b0d712806b06136f06f06c9c09e0e8119e47506f5e  host/tests/market_service.rs' '84c9b81220605533139f1f5068110d923f43a6caccecd4d4de1092efbb4bc2bd  check.py' '3d96ed8bc183739e976c206113f0b21f2427f4bfe3dd6a50def26be963fe5347  MARKET-SERVICE.md'; do
  grep -Fxq "$pin" "$C/evidence/sources.sha256" || { echo "A source written by this script is not the one it pins (${pin##* }); the script file is damaged." >&2; exit 1; }
done
for pin in '2b3b2c891054f57081fa91a468303fb673f5742f10ff2e86e094862581eb74dc  program/src/lib.rs' '065ba480a3b0f633eb81c7e8e380eae59ddd7c316bace39ef269fa1d5a0a74d8  verifier/src/lib.rs' '89bf25000643e0e3adc435db855f4f64a2ffa1e822d7176a8b54266d61c3affd  verifier/Cargo.toml' 'b280577426b4a1803fb9b49142708e27863c49676ccc6d598b0ed4834b3a615e  MARKET-PROGRAM.md' '7b827651ccf83ff26f1679e49bbb3c34fff21c88553091971eb9626ecc20a006  circuit/src/lib.rs' '7d6b83eb5b197d3123e0d7b4255f4febf52ca590848024a9843415aac2e053e3  refund/src/lib.rs' 'c756f788b7a88cb026a3a4ce08a72e8e1f07fad1b512661ffe9948a1a302b161  MARKET-DOOR.md' 'cedfe9c383e4e325752b5d1aa51af3459ff387311e32fbc9e29aebd3746ca70d  circuit/Cargo.toml' '471861156a3e58e272844394ceffdaa0adcf6cd47e64ee4857653d98abe684f6  circuit/Cargo.lock' 'cedfe9c383e4e325752b5d1aa51af3459ff387311e32fbc9e29aebd3746ca70d  refund/Cargo.toml' '471861156a3e58e272844394ceffdaa0adcf6cd47e64ee4857653d98abe684f6  refund/Cargo.lock' '46e923ac24a4de04554bd330c58efdeb998f8fe741fd92ef46fde0c351d8bd87  host/Cargo.toml' '3cbd99dfbcc361decdc88130c5f00c550f9ac847aad4e42b277c1b81d4a07bb4  host/Cargo.lock' '93ec78f001ea741de2d11153e7af10d7407653cafdf9532bb1b8ee35cc7648d4  program/Cargo.toml' '2a00ed52408ded7428fd99de8aafe10ca03cdbd8cb8418ec8c4120cd2679ab3c  program/Cargo.lock'; do
  grep -Fxq "$pin" "$C/evidence/sources.sha256" || { echo "A file this gate takes from the V49B candidate is not the one it pins (${pin##* }). Nothing was built." >&2; exit 1; }
done
# The program is the ELF V49B built on this machine and ran its 172 refusals against: the baseline above has just held
# it against that gate's manifest and its own record of the build.
(cd "$C" && sha256sum sbf/ghost_atomic_cpi_gate.so > evidence/program.sha256) && cmp "$C/evidence/program.sha256" "$N/evidence/program.sha256" || { echo 'The program in the candidate is not the one V49B built.' >&2; exit 1; }
RUSTUP_DIR=$(realpath "${RUSTUP_HOME:-$HOME/.rustup}")
# Same build environment as the earlier gates, so their release build cache is reused. Everything is offline except
# the wasm builds of the two relations, which may fetch the crates their pinned lock names, as in V49A and V49B.
local_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb CARGO_NET_OFFLINE=true ZOLANA_PROVER_URL=http://127.0.0.1:3001 NO_PROXY=127.0.0.1,localhost "$@"; }
online_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb NO_PROXY=127.0.0.1,localhost "$@"; }
local_run rustc --version | grep -E '^rustc 1\.98\.1([[:space:]]|$)'
# Phase 1: the two relations, compiled here from the sealed sources: they must be the circuits V49A and V49B sealed,
# byte for byte. Then the same two deliberately unsafe seeded setups: they must give the verifying keys inside the
# program. The proving keys they give are the ones the service and the clients prove with in this run.
xark(){ (cd "$C/circuit" && local_run "$XARK" "$@" </dev/null); }
rxark(){ (cd "$C/refund" && local_run "$XARK" "$@" </dev/null); }
K="$C/circuit/target/xark/ghost-amm-note-binding"; KR="$C/refund/target/xark/ghost-amm-note-binding"; KN="$N/circuit/target/xark/ghost-amm-note-binding"; KRN="$N/refund/target/xark/ghost-amm-note-binding"
printf 'GHOST V50A building the market relation, then the refund relation (two builds from the sealed sources)\n'
(cd "$C/circuit" && online_run "$XARK" build </dev/null) 2>&1 | tee "$C/evidence/build-circuit.txt"
(cd "$C/refund" && online_run "$XARK" build </dev/null) 2>&1 | tee "$C/evidence/build-refund.txt"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null)
[[ -s "$K/circuit.xbc" && -s "$KR/circuit.xbc" ]]
cmp "$K/circuit.xbc" "$KN/circuit.xbc" || { echo 'The market relation compiled here is not the circuit V49A and V49B sealed.' >&2; exit 1; }
cmp "$KR/circuit.xbc" "$KRN/circuit.xbc" || { echo 'The refund relation compiled here is not the circuit V49A and V49B sealed.' >&2; exit 1; }
xark setup --deterministic-rng 4711 --domain radix2 > "$C/evidence/setup.txt" 2>&1 || { tail -n 20 "$C/evidence/setup.txt" >&2; exit 1; }
rxark setup --deterministic-rng 4712 --domain radix2 > "$C/evidence/setup-refund.txt" 2>&1 || { tail -n 20 "$C/evidence/setup-refund.txt" >&2; exit 1; }
grep -F 'seeded setup' "$C/evidence/setup.txt"; grep -F 'seeded setup' "$C/evidence/setup-refund.txt"
[[ -s "$K/pk.bin" && -s "$K/vk.bin" && -s "$KR/pk.bin" && -s "$KR/vk.bin" ]]
cmp "$K/vk.bin" "$KN/vk.bin" || { echo 'The seeded setup of the market relation did not give the verifying key V49A and V49B sealed.' >&2; exit 1; }
cmp "$KR/vk.bin" "$KRN/vk.bin" || { echo 'The seeded setup of the refund relation did not give the verifying key V49A and V49B sealed.' >&2; exit 1; }
(cd "$C" && sha256sum circuit/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin} refund/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin} > evidence/circuit.sha256)
# Phase 2: the run. The harness is the ledger and the clients; it starts the service as a process of its own. The
# complete log, with the programs' own log lines, goes to evidence/service-run.txt; the terminal gets it without them.
tests(){ (cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" GHOST_V50A_OUT="$C" cargo test --release --locked --offline --test market_service "$@" --nocapture --test-threads=1 </dev/null) 2>&1; }
if ! tests service_run -- --exact | tee "$C/evidence/service-run.txt" | grep --line-buffered -Ev '^\[[^]]*(DEBUG|TRACE) '; then
  if grep -q 'the local prover returned no ring proof' "$C/evidence/service-run.txt" "$C"/evidence/service-*.stderr.txt 2>/dev/null; then
    echo 'The local prover returned no ring proof: the line that says so names the proof and gives the prover'"'"'s answer (evidence/service-run.txt for a client, evidence/service-a.stderr.txt or service-b.stderr.txt for the service). If the answer is about a missing key file, the prover needs transfer_eddsa_ring_1_2.key, transfer_ring_1_2.key, transfer_ring_2_4.key and transfer_ring_3_4.key in its key folder, or to be started with --auto-download=true. Any other answer is a finding: keep the candidate and report the lines.' >&2
  fi
  for f in "$C"/evidence/service-*.stderr.txt; do [[ -s "$f" ]] && { echo "--- the last lines of ${f##*/}:" >&2; tail -n 6 "$f" >&2; }; done
  echo "V50A stopped: the run under Mollusk failed (evidence/service-run.txt); candidate preserved: $C" >&2; exit 1
fi
grep -Fxq 'GHOST V50A MARKET SERVICE RAN markets=3 run_by_the_service=2 run_by_their_creator=1 service_starts=4 turns=24 orders=15 filled=10 paid_back=5 market_doors=15 deposits=15 pool_proofs_of_the_clients=14 refused=2 leaves=79 history=37 instructions=91' "$C/evidence/service-run.txt" || { echo 'The run did not end with the line expected of it: three markets, four starts of the service, 24 turns, fifteen orders, 79 notes.' >&2; exit 1; }
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null && sha256sum -c evidence/circuit.sha256 >/dev/null)
# Phase 3: every application proof the service and the clients made is still in their work folders, with the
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
[[ $PROOFS == 24 ]] || { echo "The run left $PROOFS application proofs, not the 24 expected: 18 of the service's two copies, 1 of the creator and 5 refunds." >&2; exit 1; }
[[ -z $(find "$C/work" -name '*.json' -print -quit) ]] || { echo 'A witness was left in a work folder.' >&2; exit 1; }
printf 'GHOST V50A the circuit tool verified again the 24 application proofs the service and the clients made in the run\n'
# Phase 4: separate check with its own statement of the service's policy, its own arithmetic, its own Poseidon, its
# own tree and its own reading of every instruction; then reseal the baselines.
py -u "$C/check.py" "$C" | tee "$C/evidence/postcheck.txt"
grep -Fxq 'GHOST V50A MARKET SERVICE RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' "$C/evidence/postcheck.txt"
verify
for f in spp.so token.so tools/xark sbf/ghost_atomic_cpi_gate.so program/src/lib.rs verifier/src/lib.rs verifier/market.verifying_key.solana.bin verifier/refund.verifying_key.solana.bin circuit/src/lib.rs refund/src/lib.rs MARKET-DOOR.md MARKET-PROGRAM.md; do
  cmp -s "$C/$f" "$N/$f" || { echo "A file this gate took from the V49B candidate changed during the run: $f" >&2; exit 1; }
done
cmp "$K/circuit.xbc" "$KN/circuit.xbc"; cmp "$K/vk.bin" "$KN/vk.bin"; cmp "$KR/circuit.xbc" "$KRN/circuit.xbc"; cmp "$KR/vk.bin" "$KRN/vk.bin"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null 2>&1 && sha256sum -c evidence/program.sha256 >/dev/null 2>&1 && sha256sum -c evidence/circuit.sha256 >/dev/null 2>&1) || { echo 'A source, the program, a circuit or a verifying key in the candidate changed during the run.' >&2; exit 1; }
(cd "$C" && { sha256sum DO_NOT_DEPLOY.txt MARKET-DOOR.md MARKET-PROGRAM.md MARKET-SERVICE.md spp.so token.so check.py tools/xark sbf/ghost_atomic_cpi_gate.so program/{Cargo.toml,Cargo.lock,src/lib.rs} verifier/{Cargo.toml,src/lib.rs,market.verifying_key.solana.bin,refund.verifying_key.solana.bin} host/{Cargo.toml,Cargo.lock,src/core.rs,src/service.rs,src/bin/ghost-service.rs,tests/market_service.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} refund/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} circuit/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin} refund/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin}; find fixtures snapshots work evidence -type f ! -name v50a-results.sha256 -print0 | sort -z | xargs -0 sha256sum; } > evidence/v50a-results.sha256 && sha256sum -c evidence/v50a-results.sha256 >/dev/null)
# The build caches of the two relations are large and can be made again. After a pass they are removed unless asked for.
if [[ "${GHOST_V50A_KEEP_BUILD:-0}" != 1 && -n "$C" && -d "$C/circuit/target/xark-wasm" && -d "$C/refund/target/xark-wasm" ]]; then
  BUILD_SIZE=$(du -shc "$C/circuit/target/xark-wasm" "$C/refund/target/xark-wasm" 2>/dev/null | tail -n 1 | cut -f1)
  rm -rf -- "$C/circuit/target/xark-wasm" "$C/refund/target/xark-wasm"
  printf 'GHOST V50A removed the build caches of the two relations (%s); both circuits, all four keys and every proof stay in the candidate. GHOST_V50A_KEEP_BUILD=1 keeps them.\n' "$BUILD_SIZE"
fi
printf '\nGHOST V50A MARKET SERVICE PASSED -- MOLLUSK ONLY, SEEDED TEST KEYS.\nThe service is a program of its own: it ran two markets from one master secret and the ledger, through a stop without warning, a stop in the middle of a delivery, a lost door and a race between two copies of itself, with proofs from your prover accepted by the released pool program. The GHOST program is the one V49B built, unchanged.\nCandidate: %s\nEvidence: %s/evidence/v50a-results.sha256\nRead %s/MARKET-SERVICE.md: section 2 says what the service does in a turn, section 4 what it must be trusted with and what not, section 7 what this run does not show, section 8 what is yours to decide.\nThe service on a signed ledger, the independent audit and the ceremony remain OPEN. Never deploy.\n' "$C" "$C" "$C"
