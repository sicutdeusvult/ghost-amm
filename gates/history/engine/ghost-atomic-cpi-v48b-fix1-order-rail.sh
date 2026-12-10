#!/usr/bin/env bash
# V48B FIX1: orders on the ring rail of the pinned shielded pool, measured. A study, not a market: the ring probe of
# V48A registers as a ring on the pool program this project has pinned since V45, and the run shows how somebody who
# holds no key of a market trades with it. An order is a note that belongs to the market's address and carries the
# order as its ring data. A hidden owner makes one from shielded notes, with one proof, through a relayer: a buy, a
# sale and an order nobody fills. A public wallet makes one by a plain deposit, with no proof. The market's address
# fills them on the rail where owners sign: a buy, a sale filled in part with the rest returned, the public buy. The
# order nobody fills is paid back by a transaction its maker builds. The fees are paid out as notes to two parties.
# Beside the ledger the run shows what the pool does and does not check: a fill that breaks its order is accepted,
# a deposit whose order cannot be read is accepted, and an order carried as application data, which names the
# market's address as a signer, is refused until that address signs. 25 wrong instructions are refused, each by its
# error code. Every proof is made now by the local prover and verified by the released pool program under Mollusk.
# A separate checker recomputes every order, note, root and address, reads every instruction byte by byte, opens
# every body with one viewing key and no other, rebuilds from the ledger what the service and each trader hold,
# sizes every transaction, and searches everything the run published for whoever it names. ORDER-RAIL.md says what
# was found, what it costs, what the run does not show and what is yours to decide.
# FIX1 corrects the last question of V48B. That run expected the prover to make no proof for an order carried as
# application data. The prover makes one: the SDK lists the owner of such a note as a signer, and the rule is kept
# by the pool, which asks for that signature. This run measures that, and everything before it once more.
# Needs cargo-build-sbf and the local shielded pool prover on 127.0.0.1:3001 with four ring proving keys
# (transfer_eddsa_ring_1_2, transfer_ring_1_2, transfer_ring_2_4, transfer_ring_3_4). Mollusk does not check
# signatures or roll back. Synthetic keys. No validator, real keys/funds, public RPC or deployment.
set -euo pipefail
umask 077
unset PYTHONOPTIMIZE PYTHONPATH PYTHONHOME
export LC_ALL=C
[[ $# == 2 ]] || { echo 'Usage: script <workspace> <passed V47A FIX1>' >&2; exit 2; }
W=$(realpath -e "$1"); A=$(realpath -e "$2")
[[ "$W" == "$(realpath "$HOME")"/ghost-amm-atomic-cpi.* && "$(dirname "$A")" == "$W" && "$(basename "$A")" == launch-profile-v47a-fix1.* ]] || { echo 'Arguments must be the atomic-CPI workspace and the passed V47A FIX1 candidate inside it (launch-profile-v47a-fix1.XXXXXX). This gate takes the same input as V47B and V48A, not their candidates.' >&2; exit 2; }
for t in python3 cargo cargo-build-sbf rustup sha256sum realpath cmp; do command -v "$t" >/dev/null || { echo "Missing required tool: $t" >&2; exit 1; }; done
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]]
[[ -s "$A/evidence/prior-paths.txt" ]] || { echo 'The V47A FIX1 candidate has no evidence/prior-paths.txt.' >&2; exit 1; }
{ read -r P && read -r B && read -r S && read -r T && read -r U && read -r R && read -r G && read -r D && read -r E && read -r F && read -r H && read -r L && read -r M; } < "$A/evidence/prior-paths.txt" || { echo 'evidence/prior-paths.txt of the V47A FIX1 candidate does not list thirteen earlier candidates. No candidate created.' >&2; exit 1; }
P=$(realpath -e "$P"); B=$(realpath -e "$B"); S=$(realpath -e "$S"); T=$(realpath -e "$T"); U=$(realpath -e "$U"); R=$(realpath -e "$R"); G=$(realpath -e "$G"); D=$(realpath -e "$D"); E=$(realpath -e "$E"); F=$(realpath -e "$F"); H=$(realpath -e "$H"); L=$(realpath -e "$L"); M=$(realpath -e "$M")
[[ "$(dirname "$P")" == "$W" && "$(basename "$P")" == master-regression-v45-fix1.* && "$(dirname "$B")" == "$W" && "$(basename "$B")" == native-reserve-v46b1.* && "$(dirname "$S")" == "$W" && "$(basename "$S")" == native-reserve-v46b2.* && "$(dirname "$T")" == "$W" && "$(basename "$T")" == signed-settlement-v46b3-fix1.* && "$(dirname "$U")" == "$W" && "$(basename "$U")" == default-ring-proofs-v46c1.* && "$(dirname "$R")" == "$W" && "$(basename "$R")" == default-ring-program-v46c2.* && "$(dirname "$G")" == "$W" && "$(basename "$G")" == signed-lifecycle-v46c3.* && "$(dirname "$D")" == "$W" && "$(basename "$D")" == reserve-checkpoint-v46d1.* && "$(dirname "$E")" == "$W" && "$(basename "$E")" == private-checkpoint-v46d2.* && "$(dirname "$F")" == "$W" && "$(basename "$F")" == private-checkpoint-program-v46d3.* && "$(dirname "$H")" == "$W" && "$(basename "$H")" == signed-recovery-v46d4.* && "$(dirname "$L")" == "$W" && "$(basename "$L")" == live-proofs-v46d5.* && "$(dirname "$M")" == "$W" && "$(basename "$M")" == private-funding-v46e1.* ]] || { echo 'evidence/prior-paths.txt of the V47A FIX1 candidate does not name the thirteen earlier candidates of this workspace. No candidate created.' >&2; exit 1; }
py(){ python3 -I -B "$@"; }
verify(){
  py - "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" "$H" "$L" "$M" "$A" <<'V48B_BASELINE'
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
print('GHOST V48B FIX1 SEALED V47A FIX1, V46E1, V46D5, V46D4, V46D3, V46D2, V46D1, V46C3, V46C2, V46C1, V46B3 FIX1, B2, B1 AND V45 BASELINE MATCHED')
V48B_BASELINE
}
verify
# The local shielded pool prover must already be running on loopback, and it must list the four ring proving keys
# this run needs with the digests the published SDK 0.10.0 pins. This gate neither starts a prover nor downloads a
# key. Whether the key files are in the prover's folder shows when the first ring proof is asked for.
py - <<'V48B_PROVER' || exit 1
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
print('GHOST V48B FIX1 the prover lists the four ring proving keys with the pinned digests')
V48B_PROVER
C=$(mktemp -d "$W/order-rail-v48b-fix1.XXXXXX")
trap 'rc=$?; echo "V48B FIX1 stopped at line $LINENO (exit $rc); candidate preserved: $C" >&2' ERR
printf '\nGHOST V48B FIX1 candidate: %s\n' "$C"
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
TEST ONLY. A ring probe: a small program that registers as a ring on the pinned shielded pool and passes three pool instructions on. It is not GHOST and holds no rule of a market: it checks no order, no price and no fee. It has a synthetic operator key that anyone can derive, and whoever holds that key moves the notes of the probe's vault address anywhere; that signature stands where GHOST will verify a proof. Its program id is a byte pattern nobody holds a key for. It ran in-process under Mollusk with the released shielded pool ELF: one synthetic token, synthetic wallets of publicly known test keys whose secrets are in snapshots/wallets.tsv, and a protocol config and a token vault put in place by the test with a synthetic governance key. The orders, their encoding, the price rule and the fee amounts are this study's own and were written by the test. The shielded pool proofs were made by the local prover during the run with the published ring proving keys, which according to Helius's own specification of custom rings come from a single-party setup. Mollusk takes signer flags at face value, charges no transaction fee, has no transaction size limit and returns the prior accounts when an instruction fails: this gate shows what the pool's ring rails accept, refuse and publish when orders are carried as notes. It does not show a market, a ledger, an indexer, a relayer, a service, the settings of any live cluster, nor anonymity against whoever sees timing, amounts at the border or a relayer's logs. No validator, real funds, public RPC or deployment. Never reuse these keys or this ELF. Do not upload snapshots, key files or ELF files.
NOTICE
cat > "$C/ORDER-RAIL.md" <<'V48B_NOTES'
# V48B FIX1: orders on the ring rail, measured

A study, not a market. The probe of V48A is registered as a ring on the shielded pool this project has pinned
since V45, and the run measures one thing: how somebody who holds no key of the market trades with it, and what
the ledger sees of that. Under Mollusk, with the released pool program and proofs made by your local prover.
Synthetic keys. Nothing is deployed and nothing here is GHOST yet.

**What FIX1 corrects.** The first run of V48B measured everything on its ledger with real proofs and then stopped
at its last question. I had expected the prover to make no proof for an order carried as a note's application
data. It made one. The rule I had read in the circuit is real, and it is kept one step later than I said: such a
proof names the market's address as a signer, and the pool refuses the transaction until that address signs.
Section 2 and section 6 say it as it is, and this run measures it. The design did not change: orders were built
on ring data, which needs nobody's signature but the maker's.

## 1. The answer in short

1. **An order can be a note.** The trader makes one note that belongs to the market and carries the order inside
   it: which way, the price limit, when it lapses, whom to pay. The market fills it later with a transaction of
   its own. The trader needs no key of the market and the market none of the trader. This is what your decision
   "everyone" needs, and the pool you pinned can do it.
2. **There are two ways to place an order.**
   - *Hidden.* From shielded notes, with one small proof, submitted and paid by a relayer. The transaction names
     nobody: not the trader, not the market. In this run alice bought, sold and was paid back, and her public
     wallet never moved (steps `buy_order`, `sell_order`, `stale_order`).
   - *Public.* From any ordinary wallet, as a plain deposit with **no proof at all**. The ledger shows who
     deposited and how much. It does not show what was bought, at which limit, in which market, or the note the
     buyer is paid (steps `public_order`, `public_fill`).
3. **The market's side is one viewing key.** With that key the service found all four orders on the ledger,
   filled three of them and rebuilt the market's reserves. Whoever holds that key reads every order and every
   trade of the market in full (section 5).
4. **The pool holds no fill to its order.** A fill that paid one token for 1 SOL, against an order that allows at
   most 11,111 lamports per token, was accepted by the released pool program (section 6). The pool checks that a
   transaction balances and that the right address signs. Everything else is for GHOST's own proof, which does
   not exist yet for ring notes. In this run a test key opens that door.
5. **A hidden order fits one transaction only if it is lean.** With its 25 bytes of terms it is 1212 bytes of
   the 1232 a transaction may have. With the address to pay inside it would be 1311. So the note commits to that
   address and the wallet hands it to the service together with the transaction. Fills do not fit one
   transaction and are staged, as V47B already does (section 7).

## 2. How an order works

**The order note.** A note of the pool can carry a hash chosen by its ring: its ring data. An order note is a
note owned by the market's address whose ring data is the hash of the order: side, limit, expiry, a random
number, and the hash of the whole address to pay. The terms travel encrypted to the market's viewing key.

Why ring data and not the note's application data: a note that carries application data makes its owner a signer
of the transaction that creates it. A trader can prove such an order, and the proof names the market's address;
the pool then refuses the transaction however she submits it, and accepts it only through the door where the
market signs. The same order as ring data names nobody and settles through the plain door. Both are in the run
(the lines `APPLICATION DATA NEEDS ITS OWNER` and `CONTROL` at its end). An order as ring data is therefore the
trader's transaction alone, and it does not show which market it is for.

**The fill.** The market's address spends three notes, the order and its two reserves, and makes three or four:
the two new reserves, the trader's payment, and what is returned when an order is filled in part. It does so on
the rail where owners sign, and the market's address signs through its program. Nobody else has to sign and no
trader's proof is needed. The trader finds the payment under a tag that only she and the service can compute.

**The refund.** An order nobody fills is paid back by a transaction its maker builds herself. She holds all it
needs: the note she made, and the fact that a program address spends with a secret that is public. What she
cannot give is the market's signature. In GHOST that door must open for a proof that the order has lapsed and
that the note pays its maker in full; here the test key opens it.

**The fees.** The run's amounts follow your profile, with the middle of its three rates: 3% of the SOL side of
each trade stays with the market, and a payout splits what has gathered 30% to the creator and 70% to the
platform, as two notes.

## 3. What the run did

Thirteen instructions. "Hidden" means: the owner signs inside the proof and a relayer submits.

| step | what | who pays | proof |
|---|---|---|---|
| registration, activation | the probe becomes a ring; governance switches it on | operator | |
| deposit_for_alice | 5 SOL for alice | funder | none |
| deposit_for_the_vault | the token supply and 3 SOL for the market's address | operator | none |
| buy_order | alice, hidden: 1 SOL into an order, at most 11,111 lamports a token | relayer | hidden owner |
| buy_fill | the market pays her 100,000 tokens | service | owners sign |
| sell_order | alice, hidden: 40,000 tokens into an order, at least 9,500 lamports a token | relayer | hidden owner |
| sell_fill | the market takes 30,000 of them, pays 0.291 SOL, returns 10,000 | service | owners sign |
| public_order | bob's public wallet deposits 2 SOL as a buy order | bob | none |
| public_fill | the market pays bob 200,000 tokens, as a note | service | owners sign |
| stale_order | alice, hidden: 0.5 SOL into an order that nobody fills | relayer | hidden owner |
| refund | the order is paid back to her, by a transaction she built | relayer | owners sign |
| fee_payout | 0.099 SOL of fees: 0.0297 to the creator, 0.0693 to the platform | service | owners sign |

25 notes, 11 writes of the tree, 15 spent notes, 4 orders, **25 refusals**, each by its error code. Eleven
proofs from your prover: eight on the ledger and three beside it (section 6). At the end the pool holds 10 SOL
and the whole token supply, and the unspent notes add up to exactly that.

## 4. What the ledger learns

Searched in every instruction of the run, data and account list: each wallet's key, viewing key, nullifier
public key, owner hash, the pool's hash of its key and the hash of its whole address. The same result in the
Rust test and in the separate checker:

| who | where the ledger names them |
|---|---|
| alice, the hidden trader | nowhere |
| the creator, the platform | nowhere |
| bob, the public buyer | once: he signs his deposit |
| the market's address | in the five transactions it signs: three fills, the refund, the payout |
| the service | where it pays the network fee: the fills and the payout |

No order's terms appear in any instruction, and no order's hash except the one the public deposit states.

What the ledger does show:

- **That an order was placed.** A hidden order is a ring transaction whose first body is 28 bytes longer than a
  payment's. Padding every body to one length would hide that; the fill that follows would still show it.
- **Which market filled, and when.** The market's address signs its fills. One address per market means the
  ledger shows which market is active and how often. It shows no amounts and no direction.
- **Three notes out or four.** A fill that returns part of an order is longer. The pool allows padding notes
  that look real; the run does not use them.
- **For a public order:** the wallet, the asset and the amount put in. Nothing of what came out. It does not hide
  that this wallet traded here, nor when.
- **Timing.** An order and its fill follow each other. Nobody learns who placed a hidden order; anybody can see
  that some order was filled.

Fees paid as notes show nothing. Paid as public withdrawals they would show their amounts, and with a known fee
rate that is the traded volume. If nobody is to learn how much was traded, fees must be paid as notes, and the
creator and the platform withdraw when they choose.

## 5. What one viewing key reads

Everything sent to the market's address is encrypted to one viewing key, held by the service. From the ledger
and that key the checker, with its own cryptography, rebuilt:

- the four orders: terms and amount of each, and for the public order the address to pay as well;
- the market's reserves after every fill, ending at the two notes that stand;
- nothing of anybody else's notes: each of the 22 bodies of the run opens for exactly one viewing key.

Two things it needed beside the ledger: the address each hidden order pays, which alice's wallet handed over
with the order, and the openings of the first deposit, which the depositor knows.

What follows for the product:

1. **The service sees every order before it fills it**, with its size and its limit, and chooses the sequence.
   That is the position of the operator of any trading venue. It cannot be proven away by this design; a rule
   that binds fills to the order of arrival is possible, since the ring program sees every order pass, and is
   not built.
2. **The service learns the address every order pays.** Orders that pay one address are linked for the service.
   A wallet can use a fresh address for each order.
3. **Without the key nothing is filled.** Orders then lapse and their makers take them back. The key needs
   custody, backup and a plan for its loss, and each of those widens who can read the market.
4. **The key cannot move money.** Reading is all it does. Moving the market's notes needs the market's
   signature, which only the ring program gives.

## 6. What the pool does not check

Three questions were put beside the ledger, on copies that were thrown away:

1. **A fill that breaks its order.** The same three notes spent, the trader paid one token for her 1 SOL. The
   pool accepted it: the proof balances and the market signed (the line `THE POOL DOES NOT READ ORDERS`).
2. **A public order nobody can read.** A deposit whose body carries other terms than its hash commits to. The
   pool accepted it: a deposit carries no proof. The service finds no order in it, and the money waits for the
   refund its maker can build. A deposit whose hash is no order's hash at all would have no refund. A wallet
   must build these exactly; the deposit door of GHOST can be made to compute the hash itself.
3. **An order as application data.** Your prover makes the proof, and the proof names the market's address as a
   signer. Submitted without that address, with it unsigned, or with a false claim that it signed, the
   transaction is refused (7008, 7009, 7302). Through the market door it settles. Two things follow. A trader
   cannot make such a note alone, which is why orders use ring data. And the market, which signs its own
   transactions, can put application data on its own notes: a place for the market's state when the proof for
   the market door is built.

What the pool does hold, each shown by a refusal:

- every byte of an order as its maker made it: note, terms, tag. Who relays it cannot change it (7008);
- who must sign. The maker of an order cannot move it herself, though she knows its opening (7008, 7009);
- the notes a fill, a refund or a payout pays, and the bodies their owners will read (7008);
- that an order is spent once: the fill that broke the order, proven earlier, is refused after the real one,
  and so is every transaction submitted twice (7043);
- that the market's notes move only through the market door (7303, 7009, 7302);
- that a note with application data is made only with its owner's signature (7008, 7009, 7302).

So the whole safety of a market on this rail sits in what opens the market door. In the probe it is the
operator's key, and whoever holds it can pay the market's notes to anybody. In GHOST it must be a proof, and
nothing else, that the note spent is an order of this market, that the payment goes to the address the order
commits to, in the right asset and within the limit, that what is not used goes back to the same address, that
an order is filled before its expiry and paid back only after, and that reserves and fees move by the market's
rule. That proof is the next thing to build.

## 7. What it costs and what fits

Bytes do not depend on the machine. A transaction of the common (legacy) format may have 1232. The sizes below
include the instruction that raises the compute limit. Compute units and proof times are those of the first run
of V48B on your machine, with the released pool program; this run prints its own.

| transaction | bytes | fits | compute units | proof |
|---|---|---|---|---|
| hidden order (1 note in, 2 out) | 1212, or 1224 with a price per unit | yes, barely | about 208,000 | 0.4 s |
| the same with the address to pay inside | 1311 | no | | |
| public order (a deposit) | 653 | yes | about 50,000 | none |
| fill, three notes out | 1538 | no | about 162,000 | 0.2 s |
| fill, four notes out | 1727 | no | about 160,500 | 0.2 s |
| refund | 1028 | yes | about 151,600 | 0.1 s |
| fee payout | 1661 | no | about 158,500 | 0.1 s |

- **Fills and payouts are staged** over several transactions, as V47B stages its trades, or need the larger
  transaction format. GHOST's own proof comes on top. They are the service's transactions, not the user's.
- **The refund fits**, and that matters: it is the way out that must not depend on the service. With GHOST's
  proof in place of the test signature it still has to fit; that is to be measured when the proof exists.
- **The hidden order has 8 bytes to spare.** Nothing can be added to it. A lookup table for its accounts or a
  leaner body would make room for the address; both are changes to how a wallet writes a transaction.
- **A hidden order needs more than the 200,000 units a transaction has by default**, so it carries the
  instruction that raises the limit; that is in its bytes. The market's transactions stay under 200,000 before
  GHOST's own proof is added.
- **Proving is quick.** The market's proofs take a fifth of a second and use the small keys (9 MB for a refund,
  25 MB for a fill). A hidden owner's order takes 0.4 seconds on your machine and uses the 90 MB key; in a
  browser or on a phone that is the heavy part, and the public order avoids it.

## 8. What this run does not show

1. **No rule of a market.** No price curve, no check of any order. The amounts are written by the test.
2. **No ledger.** Mollusk takes signer flags at face value, charges no transaction fee, has no size limit and
   hands back the prior accounts when an instruction fails.
3. **No service.** Reading the ledger, keeping the book and filling are done by the test in a few lines. A
   service that runs unattended, survives restarts and reorganisations and guards a key is another piece of work.
4. **No staging.** The fills ran as single instructions, which a real transaction cannot carry.
5. **No traffic analysis.** What timing, sizes and the relayer's logs give away is described, not measured.
6. **Not the soundness of the ring keys, nor mainnet's settings.** As in V48A: the ring proving keys come from a
   single-party setup, and only Helius can switch a ring on, and off again.

## 9. What is built next, and what is yours to decide

Built next, in this order unless you say otherwise:

1. **The proof that holds the market door** (section 6): the relation of V47A rewritten for ring notes and for
   orders, with the public actor gone.
2. **GHOST's program as the ring**: a deposit door, an order door for hidden owners, and the market door that
   opens for that proof alone. No operator key, no authority rail, no pause.
3. **The staged fill and the service** that reads, fills and pays out, on a ledger.

Yours to decide:

1. **Both ways in, or one?** The public order is the easy entrance: any wallet, no proof, and the amount paid in
   is public as on any launchpad. The hidden order is the private one and needs a proof, made in the wallet or
   by a prover it trusts. I am building both unless you say otherwise.
2. **Fees as notes.** I am building payouts as notes, so that fees do not reveal volume. Say so if the creator's
   share should instead arrive in a public wallet, with its amount visible.
3. **Who pays the network.** In this run a relayer and the service pay and are not repaid. My proposal: the
   service pays for orders and fills, and the market keeps a small fixed charge from every order, filled or
   paid back, beside the 2%, 3% or 4% trading fee.
4. **Who runs the service and holds its key.** It reads everything (section 5). This is the same question as
   "who runs the service" in the earlier notes, now with its consequences measured.

The questions for Helius of V48A stand: activation of a third-party ring, keys from a ceremony for the ring
circuits, and who may create a token's vault at the pool.

Never deploy the probe. It has a synthetic operator key that anybody can derive.
V48B_NOTES
cat > "$C/program/src/lib.rs" <<'V48B_PROGRAM_RUST'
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
V48B_PROGRAM_RUST
cat > "$C/host/tests/order_rail.rs" <<'V48B_HOST_RUST'
//! V48B FIX1: orders on the ring rails of the pinned shielded pool, measured under Mollusk with the ring probe of V48A.
//! A trade in two steps, so that a trader holds no key of the market and the market holds no key of the trader:
//!   - the order: a note that the market's address owns and that carries the order as ring data: which way, the
//!     price limit, when it lapses, and a commitment to the address to pay. It is made in one of two ways. A hidden
//!     owner pays into it from her shielded notes: one small proof, a relayer submits it, and nothing in it names
//!     her or the market. Or a public wallet deposits into it: an ordinary transaction with no proof at all, which
//!     shows who deposited and how much, and nothing of what is bought;
//!   - the fill: the market's address spends the order note together with its two reserve notes and pays the
//!     trader, on the rail where owners sign. The market's address signs through its program and nobody else has to.
//! Measured here: a buy order and its fill; a sell order filled in part, the rest returned; a public wallet's buy
//! order and its fill; an order that lapses and is paid back by a transaction its maker builds; a payout of fees to
//! two parties; what a holder of one viewing key recovers from the ledger; and the facts that shape a design. A
//! note that carries application data makes its owner a signer of the transaction that creates it: a trader can
//! prove such an order, and the pool refuses it until the market's address signs. So an order uses the ring's data
//! field, which asks nobody but its maker. The pool does not read an order: a fill that breaks the order's price
//! limit is accepted, a deposit whose order cannot be read is accepted, and only an application proof can forbid
//! the one and a careful wallet avoid the other. An order is spent once.
//! The operator's signature stands where GHOST will verify an application proof. The order's encoding, the price
//! rule and the fee amounts are this study's own, and the probe enforces none of them.
//! Limits of this harness: Mollusk takes signer flags at face value, charges no transaction fee, has no transaction
//! size limit and hands back the prior accounts when an instruction fails. The protocol config and the token vault
//! are put in place by the test. Synthetic keys; never deploy.
#![allow(dead_code)]
use spr_circuit::Field;
use spr_instruction::{derive_output_blinding_seed,derive_transact_output_blinding};
use spr_keypair::{ShieldedKeypair,ShieldedAddress,NullifierKey,X25519Pubkey};
use spr_hasher::{Hasher,Sha256,Poseidon};
use spr_transaction::{Utxo,Data,DataRecord,Mint,WalletUtxo,SppProofOutputUtxo,TransactionError,owner_utxo_hash,serialization::confidential::{Confidential,ConfidentialEncode,ConfidentialOutputPlaintext},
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
use spr_instruction::instruction::{DepositAsset,DepositSplAccounts,RingAssetDeposit,RingDeposit,RingTransact,TransactInterfaceTransferAccounts};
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
/// wallet that funds deposits, the trader who stays hidden, the token's creator, the operator whose signature stands
/// in for an application proof, the pool's ring-activation authority, a stranger, the service that reads the orders
/// with its viewing key and pays for the market's transactions, the platform, and a buyer with a public wallet.
const ROLES:[(&str,u8);10]=[("relayer",151),("funder",152),("alice",153),("creator",154),("operator",155),("governance",156),("stranger",157),("service",159),("platform",160),("bob",161)];
const RELAYER:usize=0;const FUNDER:usize=1;const ALICE:usize=2;const CREATOR:usize=3;const OPERATOR:usize=4;const GOVERNANCE:usize=5;const STRANGER:usize=6;const SERVICE:usize=7;const PLATFORM:usize=8;const BOB:usize=9;

fn f(n:u64)->Field{Field::from(n)}
fn hex(b:&[u8])->String{b.iter().map(|x|format!("{x:02x}")).collect()}
/// Blindings and seeds must be unguessable in use. Here they come from fixed labels so that every run produces the
/// same notes; 31 bytes of SHA-256 are below the field modulus.
fn prf(label:&str,n:u64)->[u8;32]{let mut h=Sha256::hashv(&[b"GHOST V48B fixture",label.as_bytes(),&n.to_le_bytes()]).unwrap();h[0]=0;h}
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
        writeln!(self.rows,"{name}\t{code}\t{state}\t{slot}\t{cu}").unwrap();self.count+=1;println!("GHOST V48B FIX1 REFUSED {name} code={code} at={state} slot={slot}");
    }
}

/// A wallet of the ring: its shielded keys, and the Solana address its Ed25519 key is.
struct Wallet{keys:ShieldedKeypair,address:ShieldedAddress,solana:Pubkey}
fn wallet(seed:u8)->Wallet{let k=Keypair::new_from_array([seed;32]);let keys=ShieldedKeypair::from_keypair(&k).unwrap();let address=keys.shielded_address().unwrap();assert_eq!(address.solana_address().unwrap().to_bytes(),k.pubkey().to_bytes());Wallet{keys,address,solana:k.pubkey()}}
/// The vault: a program address of the probe that owns notes as a market address would. Its nullifier secret is the
/// public constant zero, so only a signature of the program address can authorize a spend. What is sent to it is
/// encrypted to the viewing key of the service, which is how the service reads an order.
struct Vault{address:ShieldedAddress,solana:Pubkey,key:NullifierKey}
fn vault(viewing:X25519Pubkey)->Vault{
    let (a,_)=Address::find_program_address(&[VAULT_SEED],&Address::new_from_array(RING));let key=NullifierKey::from_secret([0;31]);assert_eq!(key.pubkey().unwrap(),spr_interface::ZERO_NULLIFIER_PUBKEY);
    Vault{address:ShieldedAddress::for_pda(&a,key.pubkey().unwrap(),viewing),solana:key_of(&a),key}
}
/// What an order says: which way, the worst price its maker accepts in lamports per whole token, the slot after
/// which it may be paid back, a number its maker draws at random and never uses twice, and the shielded address to
/// pay. The encoding and the price rule are this study's own: the pool reads neither.
#[derive(Clone,Copy,PartialEq,Debug)]
struct Order{side:u8,limit:u64,expiry:u64,nonce:u64,recipient:ShieldedAddress}
const BUY:u8=1;const SELL:u8=2;
/// "GHOSTORD"
const ORDER_DOMAIN:u64=0x47484f53544f5244;
/// One whole token of six decimals.
const TOKEN_UNIT:u128=1_000_000;
const TERMS_BYTES:usize=25;const ADDRESS_BYTES:usize=99;
fn fe(n:u64)->[u8;32]{let mut b=[0u8;32];b[24..].copy_from_slice(&n.to_be_bytes());b}
/// A value read from somebody else's bytes is used as a field element only if it is one.
fn in_field(b:&[u8;32])->bool{BigUint::from_bytes_be(b)<BigUint::parse_bytes(BN254_MODULUS_DEC.as_bytes(),10).unwrap()}
impl Order{
    /// The 25 bytes of the terms. In an order paid from shielded notes they are all that travels, inside the note's
    /// encrypted body as its ring data: with the 99 bytes of the address the transaction would no longer fit the
    /// common format. The note commits to the address, and its maker hands it to the service with the transaction.
    /// An order made by a public deposit has room and carries both.
    fn terms(&self)->Vec<u8>{let mut b=vec![self.side];for n in [self.limit,self.expiry,self.nonce]{b.extend_from_slice(&n.to_le_bytes());}assert_eq!(b.len(),TERMS_BYTES);b}
    /// The terms as read from somebody else's bytes, with an address. Whether it is the address the note commits to
    /// shows when the note's commitment is recomputed. None for bytes that are no terms or an address that hashes
    /// to nothing.
    fn read(b:&[u8],recipient:&ShieldedAddress)->Option<Order>{
        if b.len()!=TERMS_BYTES||!(b[0]==BUY||b[0]==SELL)||!in_field(&recipient.nullifier_pubkey){return None}let n=|i:usize|u64::from_le_bytes(b[i..i+8].try_into().unwrap());
        recipient.address_hash().ok()?;Some(Order{side:b[0],limit:n(1),expiry:n(9),nonce:n(17),recipient:*recipient})
    }
    /// What the note commits to, as its ring data hash: the terms and the whole address, viewing key included.
    fn hash(&self)->[u8;32]{Poseidon::hashv(&[&fe(ORDER_DOMAIN),&fe(self.side as u64),&fe(self.limit),&fe(self.expiry),&fe(self.nonce),&self.recipient.address_hash().unwrap()]).unwrap()}
    /// The tag of the j-th note a fill of the order note `note` pays to the order's recipient. Its maker and the
    /// service compute it from the terms and the address, and nobody else can: neither is public.
    fn result_tag(&self,note:&[u8;32],j:u8)->[u8;32]{let mut h=Sha256::hashv(&[b"GHOST V48B result tag",&self.terms(),&self.recipient.to_bytes(),note,&[j]]).unwrap();h[0]=0;h}
    /// The price rule of this study: a buy pays at most `limit` lamports per whole token, a sale receives at least
    /// that. `lamports` and `units` are what changed hands.
    fn honoured(&self,lamports:u64,units:u64)->bool{let (paid,worth)=(lamports as u128*TOKEN_UNIT,self.limit as u128*units as u128);if self.side==BUY{paid<=worth}else{paid>=worth}}
}
fn key_of(a:&Address)->Pubkey{Pubkey::new_from_array(a.to_bytes())}
/// A note of the ring: it carries the ring's program id, and its commitment differs from the default-ring note
/// with the same opening. An order note also carries the order as ring data, and is another note again.
fn note(owner:&ShieldedAddress,key:&NullifierKey,mint:Mint,amount:u64,index:u64,blinding:[u8;32],order:Option<&Order>)->WalletUtxo{
    assert_eq!(key.pubkey().unwrap(),owner.nullifier_pubkey);
    let (data,ring_data)=match order{Some(o)=>(Data::new(vec![DataRecord::RingData(o.terms())]),o.hash()),None=>(Data::default(),[0;32])};
    let utxo=Utxo{owner:owner.signing_pubkey,asset:mint,amount,blinding,ring_program_id:Some(Address::new_from_array(RING)),data};
    let hash=utxo.hash(&owner.nullifier_pubkey,&[0;32],&ring_data,0).unwrap();
    let plain=Utxo{ring_program_id:None,data:Data::default(),..utxo.clone()}.hash(&owner.nullifier_pubkey,&[0;32],&[0;32],0).unwrap();assert_ne!(hash,plain,"a ring note is not the default-ring note with the same opening");
    if order.is_some(){assert_ne!(hash,utxo.hash(&owner.nullifier_pubkey,&[0;32],&[0;32],0).unwrap(),"an order note is not the plain ring note with the same opening");}
    let nullifier=key.nullifier(&hash,&blinding).unwrap();assert_ne!(nullifier,[0;32]);
    WalletUtxo{utxo,nullifier_pubkey:owner.nullifier_pubkey,utxo_hash:hash,nullifier,tx_viewing_key:None,data_hash:None,ring_data_hash:order.map(|o|o.hash()),tree_id:0,leaf_index:index,latest_tree_id:None,slot:0,tx_signature:Default::default(),slot_index:0}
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
/// One real output: who owns it, with which nullifier key, which asset and how much, and the order it carries.
struct Out<'a>{to:&'a ShieldedAddress,key:&'a NullifierKey,asset:Mint,amount:u64,order:Option<Order>}
/// Who sends a ring transaction: the address its padding borrows and the viewing key its own key is derived from.
/// A wallet sends for itself; for the market's address the service's viewing key does.
struct Sender<'a>{address:&'a ShieldedAddress,viewing:&'a ShieldedKeypair}
/// The SDK transaction of a ring operation: the given notes in, the given outputs in this order (the sender's
/// change is one of them), compact padding to the proof shape. Returns what the prover needs and the opened outputs.
/// `tags` are the tags the output slots publish. With `as_application_data` an order is attached as application
/// data instead of ring data: the variant that names the note's owner as a signer. Its opened notes are not used.
#[allow(clippy::too_many_arguments)]
fn ring_transaction(inputs:&[WalletUtxo],payer:&Pubkey,sender:&Sender,outs:&[Out],tags:Vec<[u8;32]>,shape:Shape,seed:[u8;32],next_index:u64,as_application_data:bool)->(SppProofInputs,Vec<WalletUtxo>){
    let ring=Address::new_from_array(RING);let first=inputs[0].nullifier;assert_eq!(inputs.len(),shape.n_inputs(),"no padded input in this test");
    let mut tx=ConfidentialTransaction::new_compact_with_ring(inputs.to_vec(),Address::new_from_array(payer.to_bytes()),ring).unwrap().with_blinding_seed(seed).unwrap().with_output_tree_id(0).unwrap();
    let output_seed=derive_output_blinding_seed(&first,&seed).unwrap();let mut opened=Vec::new();
    for (i,o) in outs.iter().enumerate(){
        let plain=SppProofOutputUtxo::new(o.asset,o.amount,*o.to).unwrap();
        tx.add_output_utxo(match &o.order{None=>plain.with_ring_program_id(ring),Some(x) if as_application_data=>plain.with_ring_program_id(ring).with_utxo_data(x.terms(),x.hash()),Some(x)=>plain.with_ring_data(ring,x.terms(),x.hash())}).unwrap();
        opened.push(note(o.to,o.key,o.asset,o.amount,next_index+i as u64,derive_transact_output_blinding(&first,&output_seed,i as u32).unwrap(),o.order.as_ref()));
    }
    tx.pad_utxos_with_empty_outputs(shape,sender.address).unwrap();
    let vk=sender.viewing.get_transaction_viewing_key(&first).unwrap();
    let mut tags=tags;assert_eq!(tags.len(),outs.len());tags.resize(shape.n_outputs(),[0;32]);
    let mut proof_inputs=OutputEncryption{sender:sender.address,tx_viewing_key:&vk,encoder:&ViewTags(tags)}.encrypt(tx).unwrap();
    // The pool instruction is ring_transact, and the proof expires.
    proof_inputs.external_data.instruction_discriminator=tag::RING_TRANSACT;proof_inputs.external_data.expiry_unix_ts=EXPIRY;
    assert_eq!(proof_inputs.input_utxos.len(),shape.n_inputs());assert_eq!(proof_inputs.output_utxos.len(),shape.n_outputs());
    if !as_application_data{for (i,n) in opened.iter().enumerate(){assert_eq!(proof_inputs.output_utxos[i].hash(0).unwrap(),n.utxo_hash,"SDK output opening {i}");}}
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
/// What a holder of a viewing key does with every output slot of every ring transaction: try the key, and keep the
/// slot if the opening it yields recomputes the published commitment as a note of `owner`. A wallet scans for
/// itself; the service scans for the market's address with the viewing key the market's notes are encrypted to.
/// A note that carries an order is recognised with one of the addresses the scanner was `handed`: the order's terms
/// are in the note, the address it pays is only committed to. Returns the note and the order it carries, if any.
/// The ciphertext follows the 33 bytes in which the stock builder names the recipient; nobody needs them.
#[allow(clippy::too_many_arguments)]
fn scan(viewer:&Wallet,owner:&ShieldedAddress,key:&NullifierKey,handed:&[ShieldedAddress],mints:&[Mint],d:&TransactIxData,slot:usize,index:u64)->Option<(WalletUtxo,Option<Order>)>{
    let body=d.outputs[slot].data.as_ref()?;assert_eq!((body[0],u32::from_le_bytes(body[1..5].try_into().unwrap()) as usize,body[5]),(1,body.len()-5,4),"an encrypted body of the ring scheme");
    let plain=viewer.keys.decrypt_utxo(&body[BODY_KEY.end..],&X25519Pubkey::from_bytes(d.tx_viewing_pk).unwrap(),d.salt,slot as u32).ok()?;
    let p=ConfidentialOutputPlaintext::deserialize(&plain).ok()?;
    let mint=*mints.iter().find(|m|m.asset_id==p.asset_id)?;if p.ring_program_id!=Some(Address::new_from_array(RING))||!in_field(&p.blinding){return None}
    let orders:Vec<Option<Order>>=match (p.data.records.len(),p.data.ring_data()){(0,_)=>vec![None],(1,Some(b))=>handed.iter().filter_map(|to|Order::read(b,to)).map(Some).collect(),_=>return None};
    orders.into_iter().map(|order|(note(owner,key,mint,p.amount,index,p.blinding,order.as_ref()),order)).find(|(n,_)|n.utxo_hash==d.outputs[slot].utxo_hash)
}
/// What the body of a public order holds for the service: the blinding its maker chose, the terms, and the address
/// to pay. Encrypted to the market's viewing key under a key of this deposit alone.
fn order_body(blinding:&[u8;32],order:&Order)->Vec<u8>{let mut b=blinding.to_vec();b.extend_from_slice(&order.terms());b.extend_from_slice(&order.recipient.to_bytes());assert_eq!(b.len(),32+TERMS_BYTES+ADDRESS_BYTES);b}
/// What the service does with a deposit that carries ring data: open its body with the viewing key, and keep the
/// note if the blinding, the terms and the address in it recompute the leaf the pool made. The amount and the asset
/// of a deposit are public; so is the hash its ring data commits to.
fn scan_deposit(viewer:&Wallet,owner:&ShieldedAddress,key:&NullifierKey,mint:Mint,e:&RingAssetDeposit,leaf:&[u8;32],index:u64)->Option<(WalletUtxo,Order)>{
    let plain=viewer.keys.viewing_key.decrypt_ring_deposit(&e.encrypted.ciphertext,&X25519Pubkey::from_bytes(e.encrypted.tx_viewing_pk).ok()?,e.encrypted.salt).ok()?;
    if plain.len()!=32+TERMS_BYTES+ADDRESS_BYTES{return None}
    let blinding:[u8;32]=plain[..32].try_into().unwrap();let to=ShieldedAddress::from_bytes(plain[32+TERMS_BYTES..].try_into().unwrap()).ok()?;
    let order=Order::read(&plain[32..32+TERMS_BYTES],&to)?;if !in_field(&blinding)||order.hash()!=e.ring_data_hash{return None}
    let n=note(owner,key,mint,e.amount,index,blinding,Some(&order));(n.utxo_hash==*leaf).then_some((n,order))
}

/// The simulated ledger with what this test expects of it: the tree as computed here, the rows it writes out.
struct Ledger{a:Accounts,st:MerkleTree<Poseidon>,nf_root:[u8;32],leaves:u64,history:u64,queue:Vec<u64>,steps:usize,ops:usize,deposits:usize,snap:PathBuf,tokens:[Pubkey;2],roles:Vec<(&'static str,Pubkey)>,
    leaf_rows:String,op_rows:String,record_rows:String,lamport_rows:String,token_rows:String,account_rows:String,deposit_rows:String,scan_rows:String,published:Vec<(String,Vec<u8>,Vec<u8>)>}
/// What a ring transaction is expected to do: who pays, who signs, which notes it spends and which it makes.
struct Expect<'a>{name:&'a str,slot:u64,rail:&'a str,payer:(&'a str,Pubkey),signers:Vec<Pubkey>,inputs:&'a [WalletUtxo],opened:&'a [WalletUtxo]}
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
        println!("GHOST V48B FIX1 RING DEPOSIT {name} by={} lamports={lamports} token_units={units} notes={} leaves={leaves} history={history} recipient_named=false instruction_bytes={} accounts={} compute_units={cu}",by.0,notes.len(),ix.data.len(),ix.accounts.len());cu
    }
    /// Runs one ring transaction and holds the result against everything computed beforehand: one nullifier record
    /// per input, the outputs appended as the next leaves, one new root, custody untouched, the payer charged the
    /// tree fee, and nothing else changed.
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
        // Lamports, to the unit: the payer pays the tree fee, the tree funds the records, custody does not move.
        assert_eq!(get(&before,&x.payer.1).lamports-get(&self.a,&x.payer.1).lamports,fee,"{name}: what the payer paid");
        assert_eq!(get(&self.a,&tree).lamports as i128-get(&before,&tree).lamports as i128,fee as i128-(records.len() as u64*nf_rent) as i128,"{name}: tree");
        assert_eq!(get(&before,&sol),get(&self.a,&sol),"{name}: custody");
        let allowed:HashSet<Pubkey>=[x.payer.1,tree].into_iter().chain(records.iter().copied()).collect();
        for (key,v) in &self.a{assert!(allowed.contains(key)||peek(&before,key)==*v,"{name}: unexpected change to {key}");}
        fs::write(self.snap.join(format!("{}-{name}.tree.bin",x.slot)),&get(&self.a,&tree).data).unwrap();
        let tags:Vec<String>=proven.outputs.iter().map(|o|match o.owner_tag{OwnerTag::Inline(t)=>hex(&t),OwnerTag::Account(n)=>format!("account{n}")}).collect();
        writeln!(self.op_rows,"{name}\t{}\t{}\t{}\t{}\t{}\t{}\t{leaves}\t{history}\t{}\t{}\t{}\t{cu}\t{}",x.slot,x.rail,x.payer.0,x.signers.len(),x.inputs.len(),x.opened.len(),hex(&root),ix.data.len(),ix.accounts.len(),tags.join(",")).unwrap();
        self.record(name,x.slot,ix,&before);self.ops+=1;
        println!("GHOST V48B FIX1 RING TRANSACT {name} rail={} payer={} signers={} inputs={} outputs={} leaves={leaves} history={history} instruction_bytes={} accounts={} compute_units={cu}",x.rail,x.payer.0,x.signers.len(),x.inputs.len(),x.opened.len(),ix.data.len(),ix.accounts.len());cu
    }
}
/// Builds and proves one ring transaction against the tree as the ledger holds it now, and says how long the proof took.
/// With `hidden` the proof is on the anonymous rail and that owner signs inside it; without, the owners sign.
#[allow(clippy::too_many_arguments)]
fn prove_op(name:&str,prover:&ProverClient,l:&Ledger,nf:&IndexedMerkleTree<Poseidon,usize>,inputs:&[WalletUtxo],payer:&Pubkey,sender:&Sender,outs:&[Out],tags:Vec<[u8;32]>,shape:Shape,seed:[u8;32],hidden:Option<&Wallet>,keys:&Keys)->(TransactIxData,Vec<WalletUtxo>){
    let (n_in,n_out)=(shape.n_inputs(),shape.n_outputs());let (proof_inputs,opened)=ring_transaction(inputs,payer,sender,outs,tags,shape,seed,l.leaves,false);
    let started=std::time::Instant::now();let data=prove_ring(prover,&proof_inputs,&spend_proofs(inputs,&l.st,l.history,nf,l.nf_root),hidden,keys);
    println!("GHOST V48B FIX1 PROVED {name} rail={} shape={n_in}x{n_out} seconds={:.1}",if hidden.is_some(){"anonymous"}else{"owner_signed"},started.elapsed().as_secs_f64());(data,opened)
}

#[test]
fn order_rail(){
    println!("V48B FIX1 order rail");
    let c=PathBuf::from(std::env::var("GHOST_V48B_OUT").unwrap());let snap=c.join("snapshots");fs::create_dir(&snap).unwrap();
    let w:Vec<Wallet>=ROLES.iter().map(|r|wallet(r.1)).collect();let v=vault(w[SERVICE].keys.viewing_pubkey());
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
        lamport_rows:String::new(),token_rows:String::new(),account_rows:String::new(),deposit_rows:String::new(),scan_rows:String::new(),published:Vec::new()};
    let (alice,bob,creator,platform,service)=(&w[ALICE],&w[BOB],&w[CREATOR],&w[PLATFORM],&w[SERVICE]);let akey=&alice.keys.nullifier_key;
    let (relayer,funder,operator,governance,stranger)=(w[RELAYER].solana,w[FUNDER].solana,w[OPERATOR].solana,w[GOVERNANCE].solana,w[STRANGER].solana);
    // The probe's instructions and the pool's governance instruction.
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
    let base=Mint::new(Address::new_from_array(TOKEN),6);let mints=[Mint::SOL,base];

    // ---------- 100 and 102: the ring is registered by its program and activated by the pool's governance ----------
    let cu=l.plain(&m,&register(operator),"registration",100,&[ring_auth,operator]);
    assert_eq!(get(&l.a,&ring_auth).owner,spp);assert_eq!(get(&l.a,&ring_auth).data,ring_image(false,false),"the ring's account as registered");assert_eq!(get(&l.a,&ring_auth).lamports,ring_rent);
    fs::write(snap.join("100-registration.ring.bin"),&get(&l.a,&ring_auth).data).unwrap();
    println!("GHOST V48B FIX1 RING REGISTERED program={} account_bytes={} activated=false authority_rail=false ring_authority=none compute_units={cu}",hex(ring.as_ref()),RingConfig::SIZE);
    at(&mut m,102);
    let cu=l.plain(&m,&activation(governance,true,false),"activation",102,&[ring_auth]);
    assert_eq!(get(&l.a,&ring_auth).data,ring_image(true,false),"the ring's account once activated");
    fs::write(snap.join("102-activation.ring.bin"),&get(&l.a,&ring_auth).data).unwrap();
    println!("GHOST V48B FIX1 RING ACTIVATED by=governance activated=true authority_rail=false compute_units={cu}");

    // ---------- 110 and 112: the trader's note and the market's two reserve notes arrive by deposit ----------
    at(&mut m,110);
    let a1=note(&alice.address,akey,Mint::SOL,5_000_000_000,0,prf("deposit-blinding",1),None);
    l.deposit(&m,&deposit(funder,vec![entry(&alice.address,alice.keys.get_sender_view_tag(0).unwrap(),DepositAsset::Sol,a1.utxo.amount,a1.utxo.blinding,1)]),"deposit_for_alice",110,("funder",funder),&[&a1]);
    at(&mut m,112);
    let v1=note(&v.address,&v.key,base,SUPPLY,1,prf("deposit-blinding",2),None);let v2=note(&v.address,&v.key,Mint::SOL,3_000_000_000,2,prf("deposit-blinding",3),None);
    let fund_vault=deposit(operator,vec![entry(&v.address,prf("vault-tag",0),DepositAsset::Spl(DepositSplAccounts{mint,user_token:operator_tokens,token_program:token_pid}),SUPPLY,v1.utxo.blinding,2),entry(&v.address,prf("vault-tag",1),DepositAsset::Sol,v2.utxo.amount,v2.utxo.blinding,3)]);
    l.deposit(&m,&fund_vault,"deposit_for_the_vault",112,("operator",operator),&[&v1,&v2]);

    // Who reads what. After every ring transaction each holder of a viewing key tries every output slot. The service
    // scans for the market's address; the others for themselves; the stranger must find nothing.
    let viewers:[(&str,&Wallet,&ShieldedAddress,&NullifierKey);6]=[("service",service,&v.address,&v.key),("alice",alice,&alice.address,akey),("bob",bob,&bob.address,&bob.keys.nullifier_key),
        ("creator",creator,&creator.address,&creator.keys.nullifier_key),("platform",platform,&platform.address,&platform.keys.nullifier_key),("stranger",&w[STRANGER],&w[STRANGER].address,&w[STRANGER].keys.nullifier_key)];
    // What the hidden trader hands to the service with each order: the address the order pays.
    let handed=[alice.address];
    // Numbers drawn once for this fixture; a wallet draws each at random.
    const NONCES:[u64;5]=[0x5d1f83a2c94e7b16,0x2be47c0d91a35f68,0x7a09d6e4f1b82c35,0x16c8a3f57e2d904b,0x4f72b1e9038dc6a5];
    let read_all=|l:&mut Ledger,name:&str,d:&TransactIxData,opened:&[WalletUtxo],owners:&[&str]|{
        assert_eq!(owners.len(),opened.len());
        for (j,n) in opened.iter().enumerate(){
            let found:Vec<(&str,WalletUtxo,Option<Order>)>=viewers.iter().filter_map(|(who,x,owner,key)|scan(x,owner,key,if *who=="service"{&handed}else{&[]},&mints,d,j,n.leaf_index).map(|(note,order)|(*who,note,order))).collect();
            assert_eq!(found.len(),1,"{name}: slot {j} opens for exactly one viewing key");let (who,seen,order)=&found[0];
            assert_eq!((*who,seen.utxo_hash,seen.nullifier,seen.utxo.amount),(owners[j],n.utxo_hash,n.nullifier,n.utxo.amount),"{name}: slot {j} is read by its owner's viewing key, and as the note that was made");
            writeln!(l.scan_rows,"{name}\t{j}\t{who}\t{}\t{}\t{}\t{}",if seen.utxo.asset==Mint::SOL{"sol"}else{"token"},seen.utxo.amount,n.leaf_index,order.map(|o|hex(&o.hash())).unwrap_or_else(||"-".into())).unwrap();
        }
    };
    let own=|o:&Order,want:&Order|assert_eq!(o,want,"the service reads the order as its maker wrote it");
    let alice_sends=Sender{address:&alice.address,viewing:&alice.keys};let market_sends=Sender{address:&v.address,viewing:&service.keys};
    let to_alice=|asset:Mint,amount:u64|Out{to:&alice.address,key:akey,asset,amount,order:None};let to_market=|asset:Mint,amount:u64,order:Option<Order>|Out{to:&v.address,key:&v.key,asset,amount,order};
    let market_door=|payer:Pubkey,d:&TransactIxData|probe_transact(4,Some(operator),payer,vec![v.solana],Some(v.solana),vec![],d);

    // ---------- 120: a buy order: a hidden owner pays 1 SOL into a note of the market that carries her terms ----------
    at(&mut m,120);let prover=local_prover();
    const BUY_LAMPORTS:u64=1_000_000_000;const BUY_LIMIT:u64=11_111;const BOUGHT:u64=100_000_000_000;
    let buy=Order{side:BUY,limit:BUY_LIMIT,expiry:140,nonce:NONCES[0],recipient:alice.address};assert_eq!(Order::read(&buy.terms(),&alice.address),Some(buy));
    let tags120=vec![alice.keys.get_sender_view_tag(1).unwrap(),alice.keys.get_sender_view_tag(2).unwrap()];
    let (d120,o120)=prove_op("buy_order",&prover,&l,&nf,&[a1.clone()],&relayer,&alice_sends,&[to_market(Mint::SOL,BUY_LAMPORTS,Some(buy)),to_alice(Mint::SOL,a1.utxo.amount-BUY_LAMPORTS)],tags120.clone(),Shape::new(1,2),prf("seed",120),Some(alice),&Keys(vec![akey]));
    let ix120=probe_transact(3,None,relayer,vec![],None,vec![],&d120);
    for j in 0..2{assert_eq!(d120.outputs[j].owner_tag,OwnerTag::Inline(tags120[j]));assert_eq!(&d120.outputs[j].data.as_ref().unwrap()[BODY_KEY],&d120.tx_viewing_pk[..]);}
    // The order as submitted, altered on its way. The proof holds every byte of it: who relays it cannot change it.
    {let altered=|f:&dyn Fn(&mut TransactIxData)|{let mut d=d120.clone();f(&mut d);probe_transact(3,None,relayer,vec![],None,vec![],&d)};
     for (name,code,ix) in [
        ("order_with_another_note",7008,altered(&|d|d.outputs[0].utxo_hash[31]^=1)),
        ("order_with_other_terms",7008,altered(&|d|{let b=d.outputs[0].data.as_mut().unwrap();let n=b.len()-1;b[n]^=1;})),
        ("order_with_another_tag",7008,altered(&|d|d.outputs[0].owner_tag=OwnerTag::Inline(prf("another-tag",0)))),
        ("order_through_the_market_door_without_the_operator",7303,{let mut ix=ix120.clone();ix.data[0]=4;ix}),
     ]{refusals.add(name,code,"active",120,refuse(&m,&ix,&l.a,code));}}
    l.transact(&m,&ix120,&d120,Expect{name:"buy_order",slot:120,rail:"anonymous",payer:("relayer",relayer),signers:vec![relayer],inputs:&[a1.clone()],opened:&o120});
    refusals.add("order_submitted_twice",7043,"active",120,refuse(&m,&ix120,&l.a,7043));
    read_all(&mut l,"buy_order",&d120,&o120,&["service","alice"]);
    // The service takes the order from the ledger: the note and, inside it, the terms. With the address it was handed
    // the note's commitment recomputes; with another address, or with none, it does not, and the service has no order.
    let (o1,seen)=scan(service,&v.address,&v.key,&handed,&mints,&d120,0,o120[0].leaf_index).expect("the service finds the buy order on the ledger");own(&seen.expect("an order"),&buy);let a2=o120[1].clone();
    assert_eq!((o1.utxo.amount,o1.ring_data_hash),(BUY_LAMPORTS,Some(buy.hash())));
    assert!(scan(service,&v.address,&v.key,&[creator.address],&mints,&d120,0,o120[0].leaf_index).is_none()&&scan(service,&v.address,&v.key,&[],&mints,&d120,0,o120[0].leaf_index).is_none(),"an order is taken only with the address it commits to");

    // ---------- 130: the fill: the market's address spends the order with its reserves and pays the trader ----------
    at(&mut m,130);assert!(m.sysvars.clock.slot<=buy.expiry);
    let in130=[o1.clone(),v1.clone(),v2.clone()];
    let fill_tags=|o:&Order,note:&WalletUtxo,n:u64,k:usize|{let mut t=vec![prf("vault-tag",n),prf("vault-tag",n+1)];t.extend((0..k as u8).map(|j|o.result_tag(&note.utxo_hash,j)));t};
    // First a fill that breaks the order: 1 SOL for one token, where the order asks at most 11,111 lamports a token.
    // The pool's proof balances, so the pool accepts it. Run on a copy of the ledger that is thrown away.
    const BROKEN:u64=1_000_000;assert!(!buy.honoured(BUY_LAMPORTS,BROKEN)&&buy.honoured(BUY_LAMPORTS,BOUGHT));
    let (du,ou)=prove_op("breaking_fill",&prover,&l,&nf,&in130,&service.solana,&market_sends,&[to_market(base,SUPPLY-BROKEN,None),to_market(Mint::SOL,v2.utxo.amount+BUY_LAMPORTS,None),to_alice(base,BROKEN)],fill_tags(&buy,&o1,2,1),Shape::new(3,4),prf("seed",131),None,&Keys(vec![&v.key]));
    let ixu=market_door(service.solana,&du);
    {let (copy,cu)=run(&m,&ixu,&l.a,"a fill that breaks the order, on a copy");assert_eq!(tree_state(&copy,tree).0,l.leaves+3);
        let (paid,_)=scan(alice,&alice.address,akey,&[],&mints,&du,2,ou[2].leaf_index).expect("the trader reads what the fill that breaks her order pays");assert_eq!((paid.utxo.amount,paid.utxo_hash),(BROKEN,ou[2].utxo_hash));
        fs::write(snap.join("130-breaking_fill.ix.bin"),&ixu.data).unwrap();
        println!("GHOST V48B FIX1 THE POOL DOES NOT READ ORDERS order=buy limit_lamports_per_token={BUY_LIMIT} paid_lamports={BUY_LAMPORTS} received_token_units={BROKEN} accepted=true compute_units={cu}");}
    let (d130,o130)=prove_op("buy_fill",&prover,&l,&nf,&in130,&service.solana,&market_sends,&[to_market(base,SUPPLY-BOUGHT,None),to_market(Mint::SOL,v2.utxo.amount+BUY_LAMPORTS,None),to_alice(base,BOUGHT)],fill_tags(&buy,&o1,2,1),Shape::new(3,4),prf("seed",130),None,&Keys(vec![&v.key]));
    let ix130=market_door(service.solana,&d130);assert_eq!(d130.outputs.len(),3,"compact padding is left out");
    {let altered=|f:&dyn Fn(&mut TransactIxData)|{let mut d=d130.clone();f(&mut d);market_door(service.solana,&d)};
     for (name,code,ix) in [
        ("fill_without_the_operator_signature",7303,{let mut ix=ix130.clone();ix.accounts[0].is_signer=false;ix}),
        ("fill_with_a_stranger_as_operator",7303,probe_transact(4,Some(stranger),service.solana,vec![v.solana],Some(v.solana),vec![],&d130)),
        ("fill_through_the_plain_door",7009,probe_transact(3,None,service.solana,vec![v.solana],Some(v.solana),vec![],&d130)),
        ("fill_through_the_plain_door_claiming_the_market_signed",7302,probe_transact(3,None,service.solana,vec![v.solana],None,vec![],&d130)),
        ("fill_signed_by_the_trader_in_place_of_the_market",7008,probe_transact(3,None,relayer,vec![alice.solana],None,vec![],&d130)),
        ("fill_paying_another_note",7008,altered(&|d|d.outputs[2].utxo_hash[31]^=1)),
        ("fill_with_another_body_for_the_trader",7008,altered(&|d|{let b=d.outputs[2].data.as_mut().unwrap();let n=b.len()-1;b[n]^=1;})),
     ]{refusals.add(name,code,"active",130,refuse(&m,&ix,&l.a,code));}}
    l.transact(&m,&ix130,&d130,Expect{name:"buy_fill",slot:130,rail:"owner_signed",payer:("service",service.solana),signers:vec![service.solana,operator],inputs:&in130,opened:&o130});
    refusals.add("fill_submitted_twice",7043,"active",130,refuse(&m,&ix130,&l.a,7043));
    // The order is spent. The other fill of the same order, proven before, is refused now.
    refusals.add("order_filled_twice",7043,"active",130,refuse(&m,&ixu,&l.a,7043));
    read_all(&mut l,"buy_fill",&d130,&o130,&["service","service","alice"]);
    let (v3,v4,a3)=(o130[0].clone(),o130[1].clone(),o130[2].clone());assert_eq!(d130.outputs[2].owner_tag,OwnerTag::Inline(buy.result_tag(&o1.utxo_hash,0)),"the trader finds the result under the tag her order implies");

    // ---------- 140: a sell order: 40,000 tokens, at no less than 9,500 lamports a token ----------
    at(&mut m,140);
    const OFFERED:u64=40_000_000_000;const SELL_LIMIT:u64=9_500;const SOLD:u64=30_000_000_000;const GROSS:u64=300_000_000;
    let sell=Order{side:SELL,limit:SELL_LIMIT,expiry:160,nonce:NONCES[1],recipient:alice.address};
    let (d140,o140)=prove_op("sell_order",&prover,&l,&nf,&[a3.clone()],&relayer,&alice_sends,&[to_market(base,OFFERED,Some(sell)),to_alice(base,BOUGHT-OFFERED)],vec![alice.keys.get_sender_view_tag(3).unwrap(),alice.keys.get_sender_view_tag(4).unwrap()],Shape::new(1,2),prf("seed",140),Some(alice),&Keys(vec![akey]));
    l.transact(&m,&probe_transact(3,None,relayer,vec![],None,vec![],&d140),&d140,Expect{name:"sell_order",slot:140,rail:"anonymous",payer:("relayer",relayer),signers:vec![relayer],inputs:&[a3.clone()],opened:&o140});
    read_all(&mut l,"sell_order",&d140,&o140,&["service","alice"]);
    let (o2,seen)=scan(service,&v.address,&v.key,&handed,&mints,&d140,0,o140[0].leaf_index).expect("the service finds the sell order on the ledger");own(&seen.expect("an order"),&sell);let a4=o140[1].clone();

    // ---------- 150: the sale filled in part: four notes out, the largest transaction of this rail ----------
    // The amounts of this test: a fee of 3% of the SOL side of each trade stays with the market until it is paid out.
    at(&mut m,150);assert!(m.sysvars.clock.slot<=sell.expiry);
    const FEE_BPS:u64=300;let buy_fee=BUY_LAMPORTS*FEE_BPS/10_000;let sell_fee=GROSS*FEE_BPS/10_000;let net=GROSS-sell_fee;
    assert_eq!((buy_fee,sell_fee,net),(30_000_000,9_000_000,291_000_000));assert!(sell.honoured(net,SOLD)&&!sell.honoured(net,OFFERED));
    let in150=[o2.clone(),v3.clone(),v4.clone()];
    let out150=[to_market(base,v3.utxo.amount+SOLD,None),to_market(Mint::SOL,v4.utxo.amount-net,None),to_alice(Mint::SOL,net),to_alice(base,OFFERED-SOLD)];
    let (d150,o150)=prove_op("sell_fill",&prover,&l,&nf,&in150,&service.solana,&market_sends,&out150,fill_tags(&sell,&o2,4,2),Shape::new(3,4),prf("seed",150),None,&Keys(vec![&v.key]));
    let ix150=market_door(service.solana,&d150);assert_eq!(d150.outputs.len(),4);
    refusals.add("fill_keeping_what_was_not_sold",7008,"active",150,refuse(&m,&{let mut d=d150.clone();d.outputs[3].utxo_hash[31]^=1;market_door(service.solana,&d)},&l.a,7008));
    l.transact(&m,&ix150,&d150,Expect{name:"sell_fill",slot:150,rail:"owner_signed",payer:("service",service.solana),signers:vec![service.solana,operator],inputs:&in150,opened:&o150});
    read_all(&mut l,"sell_fill",&d150,&o150,&["service","service","alice","alice"]);
    let (v5,v6,a5,a6)=(o150[0].clone(),o150[1].clone(),o150[2].clone(),o150[3].clone());

    // ---------- 152: a public wallet buys: its order is a deposit, an ordinary transaction with no proof ----------
    // The deposit shows who deposited, the asset and the amount, and the hash the note's ring data commits to. The
    // note belongs to the market, which the deposit does not name. Its body, for the market's viewing key alone,
    // holds the blinding, the terms and the address to pay: a deposit is small and has room for all three.
    at(&mut m,152);
    const PUBLIC_LAMPORTS:u64=2_000_000_000;const PUBLIC_BOUGHT:u64=200_000_000_000;
    let public=Order{side:BUY,limit:BUY_LIMIT,expiry:175,nonce:NONCES[2],recipient:bob.address};
    let o3=note(&v.address,&v.key,Mint::SOL,PUBLIC_LAMPORTS,l.leaves,prf("public-order-blinding",0),Some(&public));
    // The key of this deposit alone: its maker derives it from his viewing key and the order, and can do so again.
    let deposit_key=bob.keys.get_transaction_viewing_key(&public.hash()).unwrap();let mut salt=[0u8;16];salt.copy_from_slice(&prf("public-order-salt",0)[16..]);
    let order_entry=|body:&[u8]|RingAssetDeposit{asset:DepositAsset::Sol,view_tag:prf("public-order-tag",0),owner_utxo_hash:owner_utxo_hash(&v.address.owner_hash().unwrap(),&o3.utxo.blinding).unwrap(),amount:PUBLIC_LAMPORTS,ring_data_hash:public.hash(),
        encrypted:EncryptedRingDepositData{tx_viewing_pk:*deposit_key.pubkey().as_bytes(),salt,ciphertext:deposit_key.encrypt_ring_deposit(&v.address.viewing_pubkey,body,salt).unwrap()}};
    let e152=order_entry(&order_body(&o3.utxo.blinding,&public));
    // A deposit is not proven: the pool takes whatever it is given. The same deposit with other terms in its body
    // than its hash commits to is accepted, on a copy of the ledger that is thrown away, and the service has no
    // order: the money waits for the refund its maker can build, since he knows what the hash commits to.
    {let other=Order{limit:2*BUY_LIMIT,..public};let bad=order_entry(&order_body(&o3.utxo.blinding,&other));let (copy,cu)=run(&m,&deposit(bob.solana,vec![bad.clone()]),&l.a,"a public order nobody can read, on a copy");
        assert_eq!(tree_state(&copy,tree).0,l.leaves+1);assert!(scan_deposit(service,&v.address,&v.key,Mint::SOL,&bad,&o3.utxo_hash,l.leaves).is_none(),"terms that do not hash to what the note commits to are no order");
        println!("GHOST V48B FIX1 THE POOL DOES NOT READ A DEPOSIT body=other_terms accepted=true order_for_the_service=none compute_units={cu}");}
    l.deposit(&m,&deposit(bob.solana,vec![e152.clone()]),"public_order",152,("bob",bob.solana),&[&o3]);
    // The service takes the order from the ledger alone; nobody else opens the body.
    {let (seen,order)=scan_deposit(service,&v.address,&v.key,Mint::SOL,&e152,&o3.utxo_hash,o3.leaf_index).expect("the service finds the public order in the deposit");own(&order,&public);assert_eq!((seen.utxo_hash,seen.nullifier),(o3.utxo_hash,o3.nullifier));
        for x in [alice,bob,creator,&w[STRANGER]]{assert!(scan_deposit(x,&v.address,&v.key,Mint::SOL,&e152,&o3.utxo_hash,o3.leaf_index).is_none(),"only the market's viewing key opens a public order");}
        writeln!(l.scan_rows,"public_order\t0\tservice\tsol\t{PUBLIC_LAMPORTS}\t{}\t{}",o3.leaf_index,hex(&order.hash())).unwrap();}
    // ---------- 155: its fill is the fill of any order: the buyer is paid a note that names nobody ----------
    at(&mut m,155);assert!(m.sysvars.clock.slot<=public.expiry&&public.honoured(PUBLIC_LAMPORTS,PUBLIC_BOUGHT));
    let in155=[o3.clone(),v5.clone(),v6.clone()];
    let out155=[to_market(base,v5.utxo.amount-PUBLIC_BOUGHT,None),to_market(Mint::SOL,v6.utxo.amount+PUBLIC_LAMPORTS,None),Out{to:&bob.address,key:&bob.keys.nullifier_key,asset:base,amount:PUBLIC_BOUGHT,order:None}];
    let (d155,o155)=prove_op("public_fill",&prover,&l,&nf,&in155,&service.solana,&market_sends,&out155,fill_tags(&public,&o3,6,1),Shape::new(3,4),prf("seed",155),None,&Keys(vec![&v.key]));
    l.transact(&m,&market_door(service.solana,&d155),&d155,Expect{name:"public_fill",slot:155,rail:"owner_signed",payer:("service",service.solana),signers:vec![service.solana,operator],inputs:&in155,opened:&o155});
    read_all(&mut l,"public_fill",&d155,&o155,&["service","service","bob"]);
    let (v7,v8,b1)=(o155[0].clone(),o155[1].clone(),o155[2].clone());

    // ---------- 160 and 170: an order nobody fills is paid back by a transaction its maker builds ----------
    at(&mut m,160);
    const STALE:u64=500_000_000;
    let stale=Order{side:BUY,limit:BUY_LIMIT,expiry:165,nonce:NONCES[3],recipient:alice.address};
    let (d160,o160)=prove_op("stale_order",&prover,&l,&nf,&[a2.clone()],&relayer,&alice_sends,&[to_market(Mint::SOL,STALE,Some(stale)),to_alice(Mint::SOL,a2.utxo.amount-STALE)],vec![alice.keys.get_sender_view_tag(5).unwrap(),alice.keys.get_sender_view_tag(6).unwrap()],Shape::new(1,2),prf("seed",160),Some(alice),&Keys(vec![akey]));
    l.transact(&m,&probe_transact(3,None,relayer,vec![],None,vec![],&d160),&d160,Expect{name:"stale_order",slot:160,rail:"anonymous",payer:("relayer",relayer),signers:vec![relayer],inputs:&[a2.clone()],opened:&o160});
    read_all(&mut l,"stale_order",&d160,&o160,&["service","alice"]);
    let (o4,a7)=(o160[0].clone(),o160[1].clone());
    // The trader holds everything the refund needs: the order note she made, and the nullifier secret of a program
    // address, which is the public constant zero. What she cannot give is the market's signature: here the operator's
    // signature opens that door, where GHOST will ask for a proof that the order has lapsed.
    at(&mut m,170);assert!(m.sysvars.clock.slot>stale.expiry);
    let (d170,o170)=prove_op("refund",&prover,&l,&nf,&[o4.clone()],&relayer,&alice_sends,&[to_alice(Mint::SOL,STALE)],vec![alice.keys.get_sender_view_tag(7).unwrap()],Shape::new(1,2),prf("seed",170),None,&Keys(vec![&v.key]));
    let ix170=market_door(relayer,&d170);assert_eq!(d170.outputs.len(),1);
    for (name,code,ix) in [
        ("refund_without_the_operator_signature",7303,{let mut ix=ix170.clone();ix.accounts[0].is_signer=false;ix}),
        ("refund_through_the_plain_door",7009,probe_transact(3,None,relayer,vec![v.solana],Some(v.solana),vec![],&d170)),
        ("refund_signed_by_the_trader_in_place_of_the_market",7008,probe_transact(3,None,relayer,vec![alice.solana],None,vec![],&d170)),
        ("refund_to_another_note",7008,{let mut d=d170.clone();d.outputs[0].utxo_hash[31]^=1;market_door(relayer,&d)}),
    ]{refusals.add(name,code,"active",170,refuse(&m,&ix,&l.a,code));}
    l.transact(&m,&ix170,&d170,Expect{name:"refund",slot:170,rail:"owner_signed",payer:("relayer",relayer),signers:vec![relayer,operator],inputs:&[o4.clone()],opened:&o170});
    refusals.add("refund_submitted_twice",7043,"active",170,refuse(&m,&ix170,&l.a,7043));
    read_all(&mut l,"refund",&d170,&o170,&["alice"]);let a8=o170[0].clone();

    // ---------- 180: the fees are paid out as notes: 30% to the creator, 70% to the platform ----------
    at(&mut m,180);
    let public_fee=PUBLIC_LAMPORTS*FEE_BPS/10_000;let fees=buy_fee+sell_fee+public_fee;let to_creator=fees*30/100;let to_platform=fees-to_creator;assert_eq!((fees,to_creator,to_platform),(99_000_000,29_700_000,69_300_000));
    let in180=[v7.clone(),v8.clone()];
    let out180=[to_market(base,v7.utxo.amount,None),to_market(Mint::SOL,v8.utxo.amount-fees,None),Out{to:&creator.address,key:&creator.keys.nullifier_key,asset:Mint::SOL,amount:to_creator,order:None},Out{to:&platform.address,key:&platform.keys.nullifier_key,asset:Mint::SOL,amount:to_platform,order:None}];
    let (d180,o180)=prove_op("fee_payout",&prover,&l,&nf,&in180,&service.solana,&market_sends,&out180,vec![prf("vault-tag",8),prf("vault-tag",9),prf("payout-tag",0),prf("payout-tag",1)],Shape::new(2,4),prf("seed",180),None,&Keys(vec![&v.key]));
    let ix180=market_door(service.solana,&d180);
    refusals.add("payout_without_the_operator_signature",7303,"active",180,refuse(&m,&{let mut ix=ix180.clone();ix.accounts[0].is_signer=false;ix},&l.a,7303));
    refusals.add("payout_with_another_share",7008,"active",180,refuse(&m,&{let mut d=d180.clone();d.outputs[2].utxo_hash[31]^=1;market_door(service.solana,&d)},&l.a,7008));
    l.transact(&m,&ix180,&d180,Expect{name:"fee_payout",slot:180,rail:"owner_signed",payer:("service",service.solana),signers:vec![service.solana,operator],inputs:&in180,opened:&o180});
    read_all(&mut l,"fee_payout",&d180,&o180,&["service","service","creator","platform"]);
    let (v9,v10,c1,p1)=(o180[0].clone(),o180[1].clone(),o180[2].clone(),o180[3].clone());

    // ---------- an order carried as application data: only with the market's signature ----------
    // One more order, built twice from the same note with the same terms, tags and seed, on copies of the ledger
    // that are thrown away. Once the terms sit in the note's application data. The circuit asks the owner of a note
    // that carries application data to sign, so the proof names the market's address as a signer: the trader can
    // make the proof, and the pool refuses the transaction however she submits it. With the market's signature,
    // through the market door, it settles: the market can put application data on notes of its own. Once the terms
    // sit in the note's ring data, as in the orders above: the proof names nobody, and the plain door is enough.
    let last=Order{side:BUY,limit:BUY_LIMIT,expiry:210,nonce:NONCES[4],recipient:alice.address};
    let twin=|as_application_data:bool|ring_transaction(&[a7.clone()],&relayer,&alice_sends,&[to_market(Mint::SOL,STALE,Some(last)),to_alice(Mint::SOL,a7.utxo.amount-STALE)],vec![prf("another-tag",1),prf("another-tag",2)],Shape::new(1,2),prf("seed",190),l.leaves,as_application_data);
    let spends=spend_proofs(&[a7.clone()],&l.st,l.history,&nf,l.nf_root);
    // Whom a proof names as signers beside its hidden owner.
    let named=|t:&SppProofInputs|anonymous_signer_pk_hashes(t,&alice.keys.signing_pubkey()).unwrap().into_iter().filter(|h|*h!=[0;32]).collect::<Vec<_>>();
    let proven=|name:&str,t:&SppProofInputs|{let started=std::time::Instant::now();let d=prove_ring(&prover,t,&spends,Some(alice),&Keys(vec![akey]));println!("GHOST V48B FIX1 PROVED {name} rail=anonymous shape=1x2 seconds={:.1}",started.elapsed().as_secs_f64());d};
    let (app,_)=twin(true);assert_eq!((app.output_utxos[0].data_hash,app.output_utxos[0].ring_data_hash),(Some(last.hash()),None));
    assert_eq!(named(&app),vec![v.address.signing_pubkey.owner_proof_input_hash().unwrap()],"an order as application data names the market's address as a signer");
    let d190=proven("order_as_application_data",&app);
    for (name,code,ix) in [
        ("application_data_order_with_the_market_left_out",7008,probe_transact(3,None,relayer,vec![],None,vec![],&d190)),
        ("application_data_order_with_the_market_unsigned",7009,probe_transact(3,None,relayer,vec![v.solana],Some(v.solana),vec![],&d190)),
        ("application_data_order_claiming_the_market_signed",7302,probe_transact(3,None,relayer,vec![v.solana],None,vec![],&d190)),
    ]{refusals.add(name,code,"active",180,refuse(&m,&ix,&l.a,code));}
    {let ix=market_door(relayer,&d190);let (copy,cu)=run(&m,&ix,&l.a,"an order as application data, with the market's signature, on a copy");assert_eq!(tree_state(&copy,tree).0,l.leaves+2);
        assert_eq!(d190.outputs[0].utxo_hash,app.output_utxos[0].hash(0).unwrap());fs::write(snap.join("180-order_as_application_data.ix.bin"),&ix.data).unwrap();
        println!("GHOST V48B FIX1 APPLICATION DATA NEEDS ITS OWNER order_as_application_data signers_named=market without_the_market=refused with_the_market=accepted compute_units={cu}");}
    let (ring_data,opened)=twin(false);assert_eq!((ring_data.output_utxos[0].data_hash,ring_data.output_utxos[0].ring_data_hash),(None,Some(last.hash())));
    assert!(named(&ring_data).is_empty(),"an order as ring data names nobody");
    let control=proven("control_order",&ring_data);
    {let (copy,cu)=run(&m,&probe_transact(3,None,relayer,vec![],None,vec![],&control),&l.a,"the same order as ring data, on a copy");assert_eq!(tree_state(&copy,tree).0,l.leaves+2);assert_eq!(control.outputs[0].utxo_hash,opened[0].utxo_hash);
        println!("GHOST V48B FIX1 CONTROL the same order as ring data signers_named=none accepted=true compute_units={cu}");}

    // ---------- the end ----------
    assert_eq!((l.leaves,l.history,l.queue.len(),l.ops,l.deposits),(25,11,15,8,3));assert_eq!(l.queue,(1..=15).collect::<Vec<u64>>(),"nullifier records numbered in spend order");
    // Every note of the run with its opening; which operation made it, which spent it, and the order it carries.
    let notes:[(&str,&str,&WalletUtxo,&str,&str,&str);25]=[("a1","alice",&a1,"deposit_for_alice","buy_order","-"),("v1","vault",&v1,"deposit_for_the_vault","buy_fill","-"),("v2","vault",&v2,"deposit_for_the_vault","buy_fill","-"),
        ("o1","vault",&o1,"buy_order","buy_fill","buy"),("a2","alice",&a2,"buy_order","stale_order","-"),("v3","vault",&v3,"buy_fill","sell_fill","-"),("v4","vault",&v4,"buy_fill","sell_fill","-"),("a3","alice",&a3,"buy_fill","sell_order","-"),
        ("o2","vault",&o2,"sell_order","sell_fill","sell"),("a4","alice",&a4,"sell_order","-","-"),("v5","vault",&v5,"sell_fill","public_fill","-"),("v6","vault",&v6,"sell_fill","public_fill","-"),("a5","alice",&a5,"sell_fill","-","-"),("a6","alice",&a6,"sell_fill","-","-"),
        ("o3","vault",&o3,"public_order","public_fill","public"),("v7","vault",&v7,"public_fill","fee_payout","-"),("v8","vault",&v8,"public_fill","fee_payout","-"),("b1","bob",&b1,"public_fill","-","-"),
        ("o4","vault",&o4,"stale_order","refund","stale"),("a7","alice",&a7,"stale_order","-","-"),("a8","alice",&a8,"refund","-","-"),("v9","vault",&v9,"fee_payout","-","-"),("v10","vault",&v10,"fee_payout","-","-"),("c1","creator",&c1,"fee_payout","-","-"),("p1","platform",&p1,"fee_payout","-","-")];
    let mut note_rows=String::new();
    for (i,(name,owner,n,made,spent,order)) in notes.iter().enumerate(){assert_eq!(n.leaf_index,i as u64);
        writeln!(note_rows,"{name}\t{owner}\t{}\t{}\t{}\t{i}\t{}\t{}\t{made}\t{spent}\t{order}",if n.utxo.asset==Mint::SOL{"sol"}else{"token"},n.utxo.amount,hex(&n.utxo.blinding),hex(&n.utxo_hash),hex(&n.nullifier)).unwrap();}
    let mut order_rows=String::new();
    for (name,o,to,at,note) in [("buy",&buy,"alice",120,"o1"),("sell",&sell,"alice",140,"o2"),("public",&public,"bob",152,"o3"),("stale",&stale,"alice",160,"o4")]{writeln!(order_rows,"{name}\t{}\t{}\t{}\t{}\t{to}\t{at}\t{note}\t{}\t{}",o.side,o.limit,o.expiry,o.nonce,hex(&o.hash()),hex(&o.terms())).unwrap();}
    // Custody: what the unspent notes say is what the pool holds, in lamports and in tokens.
    let unspent=|sol_asset:bool|notes.iter().filter(|x|x.4=="-"&&(x.2.utxo.asset==Mint::SOL)==sol_asset).map(|x|x.2.utxo.amount).sum::<u64>();
    assert_eq!((get(&l.a,&sol).lamports-rent0,unspent(true)),(10_000_000_000,10_000_000_000));assert_eq!((token(get(&l.a,&token_vault)),unspent(false),token(get(&l.a,&operator_tokens))),(SUPPLY,SUPPLY,0));
    // What the run cost each wallet in public: the relayer paid for the hidden trader's four transactions, the service
    // for the market's four, the public buyer his deposit. The public wallets of the hidden trader, the creator and
    // the platform never moved.
    let spent:Vec<i128>=w.iter().map(|x|get(&start,&x.solana).lamports as i128-get(&l.a,&x.solana).lamports as i128).collect();
    assert_eq!(spent,vec![4*fee as i128,5_000_000_000,0,0,ring_rent as i128+3_000_000_000,0,0,4*fee as i128,0,PUBLIC_LAMPORTS as i128],"what the run cost each wallet");
    for x in [alice,creator,platform]{assert_eq!(get(&l.a,&x.solana),get(&start,&x.solana),"a public wallet that was never touched");}assert_eq!(get(&l.a,&config).data,protocol,"the protocol config is as the test placed it");
    // What the ledger saw: every instruction's data and account list, searched for each value that names a wallet or
    // the market's address to somebody who knows it.
    let marks=|x:&Wallet|vec![("signing_key",x.solana.to_bytes().to_vec()),("viewing_key",x.keys.viewing_pubkey().u().to_vec()),("nullifier_key",x.address.nullifier_pubkey.to_vec()),("owner_hash",x.address.owner_hash().unwrap().to_vec()),
        ("owner_identity",x.keys.signing_pubkey().owner_proof_input_hash().unwrap().to_vec()),("address_hash",x.address.address_hash().unwrap().to_vec())];
    let market_marks=vec![("signing_key",v.solana.to_bytes().to_vec()),("owner_hash",v.address.owner_hash().unwrap().to_vec()),("owner_identity",v.address.signing_pubkey.owner_proof_input_hash().unwrap().to_vec()),("address_hash",v.address.address_hash().unwrap().to_vec())];
    let searched:Vec<(&str,Vec<(&str,Vec<u8>)>)>=vec![("alice",marks(alice)),("bob",marks(bob)),("creator",marks(creator)),("platform",marks(platform)),("service",marks(service)),("vault",market_marks)];
    let mut seen=String::new();let mut found:Vec<(String,&str,&str,&str)>=Vec::new();
    for (name,data,accounts) in &l.published{for (part,bytes) in [("data",data),("accounts",accounts)]{for (who,list) in &searched{for (kind,mark) in list{
        let at:Vec<usize>=(0..bytes.len().saturating_sub(31)).filter(|i|bytes[*i..*i+32]==mark[..]).collect();
        if !at.is_empty(){writeln!(seen,"{name}\t{part}\t{who}\t{kind}\t{}",at.iter().map(|i|i.to_string()).collect::<Vec<_>>().join(",")).unwrap();found.push((name.clone(),part,*who,*kind));}
    }}}}
    let expected=[("buy_fill","accounts","service","signing_key"),("buy_fill","accounts","vault","signing_key"),("sell_fill","accounts","service","signing_key"),("sell_fill","accounts","vault","signing_key"),
        ("public_order","accounts","bob","signing_key"),("public_fill","accounts","service","signing_key"),("public_fill","accounts","vault","signing_key"),("refund","accounts","vault","signing_key"),
        ("fee_payout","accounts","service","signing_key"),("fee_payout","accounts","vault","signing_key")];
    assert_eq!(found.iter().map(|(n,p,who,k)|(n.as_str(),*p,*who,*k)).collect::<Vec<_>>(),expected,"where the ledger names a trader, the creator, the platform, the service or the market");
    let mut out=String::new();
    for (k,x) in [("probe",ring),("ring_account",ring_auth),("vault_address",v.solana),("pool",spp),("tree",tree),("custody",sol),("protocol_config",config),("token_program",token_pid),("token_mint",mint),("token_vault",token_vault),("operator_tokens",operator_tokens)]{writeln!(out,"{k}\t{}",hex(x.as_ref())).unwrap();}
    for (k,x) in [("rent_nullifier_record",nf_rent),("rent_ring_account",ring_rent),("tree_fee",fee),("wallet_start",WALLET),("token_supply",SUPPLY),("custody_lamports",unspent(true)),("expiry",EXPIRY),("ring_bump",bump as u64),("fee_bps",FEE_BPS)]{writeln!(out,"{k}\t{x}").unwrap();}
    let mut wallet_rows=String::new();
    for (r,x) in ROLES.iter().zip(&w){writeln!(wallet_rows,"{}\t{}\t{}\t{}\t{}\t{}\t{}\t{}",r.0,r.1,hex(x.solana.as_ref()),hex(x.keys.viewing_pubkey().as_bytes()),hex(&x.address.nullifier_pubkey),hex(&x.address.owner_hash().unwrap()),hex(&x.keys.nullifier_key.secret()[..]),hex(&x.keys.viewing_key.secret_bytes()[..])).unwrap();}
    writeln!(wallet_rows,"vault\t-\t{}\t{}\t{}\t{}\t{}\t-",hex(v.solana.as_ref()),hex(v.address.viewing_pubkey.as_bytes()),hex(&v.address.nullifier_pubkey),hex(&v.address.owner_hash().unwrap()),hex(&v.key.secret()[..])).unwrap();
    let probes=format!("breaking_fill\taccepted\t{BUY_LIMIT}\t{BUY_LAMPORTS}\t{BROKEN}\nunreadable_public_order\taccepted\t{}\t{PUBLIC_LAMPORTS}\t-\norder_as_application_data\tneeds_the_market\t{}\t{STALE}\t-\n",2*BUY_LIMIT,last.nonce);
    fs::write(snap.join("addresses.tsv"),out).unwrap();fs::write(snap.join("wallets.tsv"),wallet_rows).unwrap();fs::write(snap.join("notes.tsv"),note_rows).unwrap();fs::write(snap.join("orders.tsv"),order_rows).unwrap();fs::write(snap.join("operations.tsv"),&l.op_rows).unwrap();
    fs::write(snap.join("deposits.tsv"),&l.deposit_rows).unwrap();fs::write(snap.join("records.tsv"),&l.record_rows).unwrap();fs::write(snap.join("lamports.tsv"),&l.lamport_rows).unwrap();fs::write(snap.join("tokens.tsv"),&l.token_rows).unwrap();fs::write(snap.join("accounts.tsv"),&l.account_rows).unwrap();
    fs::write(snap.join("leaves.tsv"),&l.leaf_rows).unwrap();fs::write(snap.join("refusals.tsv"),&refusals.rows).unwrap();fs::write(snap.join("seen.tsv"),seen).unwrap();fs::write(snap.join("scans.tsv"),&l.scan_rows).unwrap();fs::write(snap.join("probes.tsv"),probes).unwrap();
    println!("GHOST V48B FIX1 ORDER RAIL MEASURED deposits={} operations={} refused={} leaves={} history={} nullifier_records={} instructions={} orders=4 hidden_trader_named_by=0 public_buyer_named_by=1 market_named_by=5",l.deposits,l.ops,refusals.count,l.leaves,l.history,l.queue.len(),l.steps);
}
V48B_HOST_RUST
cat > "$C/check.py" <<'V48B_CHECK_PY'
"""V48B FIX1 separate check of what the order rail run left. Shares no code with the probe or with the Rust test.

It states the run itself: thirteen instructions, twenty-five notes, four orders, who pays what. It derives every
program address; recomputes with its own Poseidon every order, every note as a note of the ring (an order note
with the order as its ring data), every nullifier and every owner hash; rebuilds the Merkle root after each of the
eleven writes of the tree; reads every instruction byte by byte (the pool's wire format, written out here) and
holds each field against the notes. Then it does what a scanner does: with each viewing key, through its own
X25519, HKDF and AES, it tries every output slot of every ring transaction and the body of the public order, and
keeps one only if what it opens recomputes the published note. From the service's key alone it rebuilds the
market's reserves and its four orders; from each trader's key his balance. It holds each fill against the price
limit of its order, and the fill that was accepted on a copy against the same limit, which it breaks. It opens
the order that was carried as application data and finds the note the circuit holds to its owner's signature. It
derives every nullifier record, follows every lamport and every token, holds the 25 refusals against its own
table, sizes every transaction, and searches everything the run published for each value that names a trader,
the creator, the platform, the service or the market.
It verifies no proof: the shielded pool program did, and its verdicts are read from the evidence.
"""
import hashlib, hmac, json, re, sys
from pathlib import Path

c = Path(sys.argv[1]); e = c / 'evidence'; sn = c / 'snapshots'
sha = lambda b: hashlib.sha256(b).digest()

# ----- the run, as this checker states it -----
RING = bytes([83]) * 32; MINT = bytes([70]) * 32; SYSTEM = bytes(32); SOL = bytes(32); VAULT_SEED = b'ghost-v48-probe-vault'
EXPIRY = 1_900_000_000; SUPPLY = 1_000_000_000_000; WALLET = 200 * 10**9; FEE = 5000; ASSET_ID = {'sol': 1, 'token': 6}; TOKEN_UNIT = 1_000_000
rent = lambda size: (128 + size) * 6960
RECORD_RENT = rent(11); RING_RENT = rent(69)
ROLES = ['relayer', 'funder', 'alice', 'creator', 'operator', 'governance', 'stranger', 'service', 'platform', 'bob']
# name, slot, kind
STEPS = [('registration', 100, 'plain'), ('activation', 102, 'plain'), ('deposit_for_alice', 110, 'deposit'), ('deposit_for_the_vault', 112, 'deposit'),
         ('buy_order', 120, 'transact'), ('buy_fill', 130, 'transact'), ('sell_order', 140, 'transact'), ('sell_fill', 150, 'transact'), ('public_order', 152, 'deposit'), ('public_fill', 155, 'transact'),
         ('stale_order', 160, 'transact'), ('refund', 170, 'transact'), ('fee_payout', 180, 'transact')]
# The orders: side (1 buys tokens, 2 sells them), the price limit in lamports per whole token, the slot after which the
# order may be paid back, a number its maker draws at random, whom it pays, the slot it was placed in, the note that
# carries it. Three are paid from shielded notes by a hidden owner; one is the deposit of a public wallet.
ORDERS = {'buy': (1, 11_111, 140, 0x5d1f83a2c94e7b16, 'alice', 120, 'o1'), 'sell': (2, 9_500, 160, 0x2be47c0d91a35f68, 'alice', 140, 'o2'),
          'public': (1, 11_111, 175, 0x7a09d6e4f1b82c35, 'bob', 152, 'o3'), 'stale': (1, 11_111, 165, 0x16c8a3f57e2d904b, 'alice', 160, 'o4')}
# name, owner, asset, amount, the order it carries: in the order of their leaves
NOTES = [('a1', 'alice', 'sol', 5_000_000_000, '-'), ('v1', 'vault', 'token', SUPPLY, '-'), ('v2', 'vault', 'sol', 3_000_000_000, '-'),
         ('o1', 'vault', 'sol', 1_000_000_000, 'buy'), ('a2', 'alice', 'sol', 4_000_000_000, '-'),
         ('v3', 'vault', 'token', SUPPLY - 100_000_000_000, '-'), ('v4', 'vault', 'sol', 4_000_000_000, '-'), ('a3', 'alice', 'token', 100_000_000_000, '-'),
         ('o2', 'vault', 'token', 40_000_000_000, 'sell'), ('a4', 'alice', 'token', 60_000_000_000, '-'),
         ('v5', 'vault', 'token', SUPPLY - 70_000_000_000, '-'), ('v6', 'vault', 'sol', 3_709_000_000, '-'), ('a5', 'alice', 'sol', 291_000_000, '-'), ('a6', 'alice', 'token', 10_000_000_000, '-'),
         ('o3', 'vault', 'sol', 2_000_000_000, 'public'),
         ('v7', 'vault', 'token', SUPPLY - 270_000_000_000, '-'), ('v8', 'vault', 'sol', 5_709_000_000, '-'), ('b1', 'bob', 'token', 200_000_000_000, '-'),
         ('o4', 'vault', 'sol', 500_000_000, 'stale'), ('a7', 'alice', 'sol', 3_500_000_000, '-'), ('a8', 'alice', 'sol', 500_000_000, '-'),
         ('v9', 'vault', 'token', SUPPLY - 270_000_000_000, '-'), ('v10', 'vault', 'sol', 5_610_000_000, '-'), ('c1', 'creator', 'sol', 29_700_000, '-'), ('p1', 'platform', 'sol', 69_300_000, '-')]
DEPOSITS = {'deposit_for_alice': ('funder', ['a1']), 'deposit_for_the_vault': ('operator', ['v1', 'v2']), 'public_order': ('bob', ['o3'])}
# rail, payer, who signs the transaction, the hidden owner, notes spent, notes made, the shape of the proof
OPS = {'buy_order': ('anonymous', 'relayer', ['relayer'], 'alice', ['a1'], ['o1', 'a2'], (1, 2)),
       'buy_fill': ('owner_signed', 'service', ['service', 'operator'], None, ['o1', 'v1', 'v2'], ['v3', 'v4', 'a3'], (3, 4)),
       'sell_order': ('anonymous', 'relayer', ['relayer'], 'alice', ['a3'], ['o2', 'a4'], (1, 2)),
       'sell_fill': ('owner_signed', 'service', ['service', 'operator'], None, ['o2', 'v3', 'v4'], ['v5', 'v6', 'a5', 'a6'], (3, 4)),
       'public_fill': ('owner_signed', 'service', ['service', 'operator'], None, ['o3', 'v5', 'v6'], ['v7', 'v8', 'b1'], (3, 4)),
       'stale_order': ('anonymous', 'relayer', ['relayer'], 'alice', ['a2'], ['o4', 'a7'], (1, 2)),
       'refund': ('owner_signed', 'relayer', ['relayer', 'operator'], None, ['o4'], ['a8'], (1, 2)),
       'fee_payout': ('owner_signed', 'service', ['service', 'operator'], None, ['v7', 'v8'], ['v9', 'v10', 'c1', 'p1'], (2, 4))}
# Every operation balances, asset by asset: nothing enters the pool but by a deposit, and nothing leaves it.
amount_of = {n[0]: (n[2], n[3]) for n in NOTES}; carries = {n[0]: n[4] for n in NOTES if n[4] != '-'}
for name, op in OPS.items():
    for asset in ('sol', 'token'):
        assert sum(amount_of[n][1] for n in op[4] if amount_of[n][0] == asset) == sum(amount_of[n][1] for n in op[5] if amount_of[n][0] == asset), f'{name}: {asset} does not balance'
made_by = {n: s for s, (_, ns) in DEPOSITS.items() for n in ns}; made_by.update({n: s for s, op in OPS.items() for n in op[5]}); spent_by = {n: s for s, op in OPS.items() for n in op[4]}
assert sorted(made_by) == sorted(n[0] for n in NOTES) and all(len([1 for op in OPS.values() if n in op[4]]) <= 1 for n in made_by), 'every note is made once and spent at most once'
order = [s[0] for s in STEPS]; slot_of = {s[0]: s[1] for s in STEPS}; assert all(order.index(made_by[n]) < order.index(spent_by[n]) for n in spent_by), 'a note is spent after it is made'
assert carries == {o[6]: name for name, o in ORDERS.items()} and all(made_by[o[6]] == f'{name}_order' and slot_of[made_by[o[6]]] == o[5] for name, o in ORDERS.items()), 'each order is carried by the note its order transaction or its deposit makes'
UNSPENT = [n[0] for n in NOTES if n[0] not in spent_by]; assert UNSPENT == ['a4', 'a5', 'a6', 'b1', 'a7', 'a8', 'v9', 'v10', 'c1', 'p1']
CUSTODY = sum(amount_of[n][1] for n in UNSPENT if amount_of[n][0] == 'sol'); assert CUSTODY == 10_000_000_000 and sum(amount_of[n][1] for n in UNSPENT if amount_of[n][0] == 'token') == SUPPLY
# The price rule of the study, in integers: a buy pays at most `limit` lamports per whole token, a sale receives at
# least that. An order is filled no later than its expiry and paid back only after it.
def honoured(side, limit, lamports, units): return lamports * TOKEN_UNIT <= limit * units if side == 1 else lamports * TOKEN_UNIT >= limit * units
BOUGHT = amount_of['a3'][1]; SOLD = amount_of['o2'][1] - amount_of['a6'][1]; NET = amount_of['a5'][1]
assert honoured(1, ORDERS['buy'][1], amount_of['o1'][1], BOUGHT) and slot_of['buy_fill'] <= ORDERS['buy'][2], 'the buy is filled within its limit and before its expiry'
assert honoured(2, ORDERS['sell'][1], NET, SOLD) and not honoured(2, ORDERS['sell'][1], NET, amount_of['o2'][1]) and slot_of['sell_fill'] <= ORDERS['sell'][2], 'the sale is filled in part: all of it at this price would break its limit'
assert honoured(1, ORDERS['public'][1], amount_of['o3'][1], amount_of['b1'][1]) and slot_of['public_fill'] <= ORDERS['public'][2], 'the public buy is filled within its limit and before its expiry'
assert slot_of['refund'] > ORDERS['stale'][2] and amount_of['a8'] == amount_of['o4'], 'the stale order is paid back in full, after its expiry'
# The fee amounts of the study: 3% of the SOL side of each trade stays with the market; 30% of it is the creator's.
FEE_BPS = 300; GROSS = 300_000_000; BUY_FEE = amount_of['o1'][1] * FEE_BPS // 10_000; SELL_FEE = GROSS * FEE_BPS // 10_000; PUBLIC_FEE = amount_of['o3'][1] * FEE_BPS // 10_000; FEES = BUY_FEE + SELL_FEE + PUBLIC_FEE
assert (BUY_FEE, SELL_FEE, PUBLIC_FEE, GROSS - SELL_FEE) == (30_000_000, 9_000_000, 60_000_000, NET) and amount_of['c1'][1] == FEES * 30 // 100 and amount_of['p1'][1] == FEES - amount_of['c1'][1] and amount_of['v10'][1] == amount_of['v8'][1] - FEES, 'the fees, and how they are shared'
assert amount_of['v10'][1] == amount_of['v2'][1] + (amount_of['o1'][1] - BUY_FEE) - GROSS + (amount_of['o3'][1] - PUBLIC_FEE), 'the SOL reserve after the payout is what the three trades left, without the fees'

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
def ring_commitment(owner_hash, asset, amount, blinding, ring_data=0, ring=RING, data=0):
    """A note of tree 0. `ring_data` is the hash the ring's data field commits to: zero for a plain note, the order
    hash for an order note. `ring` None gives the default-ring note with the same opening. `data` is the hash the
    note's application data commits to: zero in every note of the ledger of this run."""
    ring_hash = poseidon(0, 0) if ring is None else poseidon(ring_data, hash_bytes(ring))
    return poseidon(3, 0, hash_bytes(asset), amount, data, ring_hash, poseidon(owner_hash, blinding))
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

def table(name, width, empty=False):
    rows = [line.split('\t') for line in (sn / name).read_text().splitlines()]
    assert (rows or empty) and all(len(r) == width for r in rows), f'{name}: rows of {width} fields'
    return rows
info = {r[0]: r[1] for r in table('addresses.tsv', 2)}
wallets = {r[0]: r for r in table('wallets.tsv', 8)}; assert list(wallets) == ROLES + ['vault'], 'wallets.tsv: the ten roles and the vault'
key = {r: bytes.fromhex(wallets[r][2]) for r in wallets}; assert len(set(key.values())) == 11 and key['vault'] == vault_address, 'the wallets are distinct and the vault is the probe\'s program address'
operator_tokens = pda([key['operator'], TOKEN, MINT], ATA)
want = {'probe': RING, 'ring_account': ring_account, 'vault_address': vault_address, 'pool': SPP, 'tree': tree, 'custody': custody, 'protocol_config': protocol_config, 'token_program': TOKEN, 'token_mint': MINT,
        'token_vault': token_vault, 'operator_tokens': operator_tokens}
for k, v in want.items(): assert info[k] == v.hex(), f'addresses.tsv: {k}'
assert len(set(want.values()) | set(key.values())) == len(want) + 11 - 1, 'the addresses of the run are distinct'
RING_BUMP = bump_of([b'ring_auth'], RING)
assert [int(info[k]) for k in ('rent_nullifier_record', 'rent_ring_account', 'tree_fee', 'wallet_start', 'token_supply', 'custody_lamports', 'expiry', 'ring_bump', 'fee_bps')] == [RECORD_RENT, RING_RENT, FEE, WALLET, SUPPLY, CUSTODY, EXPIRY, RING_BUMP, FEE_BPS], 'rents, fee, supply and custody'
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
    assert len(bytes.fromhex(w[3])) == 33 and bytes.fromhex(w[3])[0] == 4, f'{r}: viewing key'
assert be(bytes.fromhex(wallets['vault'][4])) == ZERO_NULLIFIER_PUBKEY, 'the vault spends with the public zero secret: only its address can authorize'
assert wallets['vault'][3] == wallets['service'][3] and len({w[3] for w in wallets.values()}) == 10, 'what is sent to the vault is encrypted to the viewing key of the service, and to no other'
owner_hash = {r: be(bytes.fromhex(w[5])) for r, w in wallets.items()}; nullifier_secret = {r: be(bytes.fromhex(w[6])) for r, w in wallets.items()}; viewing = {r: bytes.fromhex(w[3]) for r, w in wallets.items()}
# The hash of a whole shielded address, viewing key included: what an order commits to as the address it pays.
address_hash = lambda r: poseidon(owner_hash[r], hash_bytes(viewing[r]))
# A shielded address as the SDK writes it, 99 bytes: the kind of key and the key, the nullifier public key, the viewing key.
address_bytes = lambda r: b'\x01' + key[r] + b'\x00' + bytes.fromhex(wallets[r][4]) + viewing[r]

# ----- the orders: what each says, what travels in its note, what the note commits to -----
ORDER_DOMAIN = int.from_bytes(b'GHOSTORD', 'big')
order_terms = lambda side, limit, expiry, nonce: bytes([side]) + limit.to_bytes(8, 'little') + expiry.to_bytes(8, 'little') + nonce.to_bytes(8, 'little')
order_hash = lambda side, limit, expiry, nonce, to: poseidon(ORDER_DOMAIN, side, limit, expiry, nonce, address_hash(to))
rows = table('orders.tsv', 10); assert [r[0] for r in rows] == list(ORDERS)
orders = {}
for r, (name, (side, limit, expiry, nonce, to, slot, carried)) in zip(rows, ORDERS.items()):
    terms = order_terms(side, limit, expiry, nonce); h = order_hash(side, limit, expiry, nonce, to)
    assert r[1:8] == [str(side), str(limit), str(expiry), str(nonce), to, str(slot), carried] and bytes.fromhex(r[8]) == f32(h) and bytes.fromhex(r[9]) == terms and len(terms) == 25, f'orders.tsv: {name}'
    orders[name] = {'side': side, 'limit': limit, 'expiry': expiry, 'nonce': nonce, 'to': to, 'terms': terms, 'hash': h}
assert len({o['hash'] for o in orders.values()}) == 4 and all(0 < o['nonce'] for o in orders.values()) and len({o['nonce'] for o in orders.values()}) == 4, 'four orders, each with its own number'

# ----- the notes: each a note of the ring -----
rows = table('notes.tsv', 11); assert len(rows) == 25
note = {}
for i, (r, (name, owner, asset, amount, carried)) in enumerate(zip(rows, NOTES)):
    assert r[:4] == [name, owner, asset, str(amount)] and r[5] == str(i) and r[8] == made_by[name] and r[9] == spent_by.get(name, '-') and r[10] == carried, f'notes.tsv: {name}'
    blinding = be(bytes.fromhex(r[4])); assert 0 < blinding < R, f'{name}: blinding'
    data = orders[carried]['hash'] if carried != '-' else 0; mint = MINT if asset == 'token' else SOL
    h = ring_commitment(owner_hash[owner], mint, amount, blinding, data)
    assert bytes.fromhex(r[6]) == f32(h), f'{name}: not the ring note of this opening'
    assert h != ring_commitment(owner_hash[owner], mint, amount, blinding, 0, None) and (data == 0 or h != ring_commitment(owner_hash[owner], mint, amount, blinding)), f'{name}: the same opening without the ring, or without the order, is another note'
    n = poseidon(h, blinding, nullifier_secret[owner]); assert bytes.fromhex(r[7]) == f32(n), f'{name}: nullifier'
    note[name] = {'name': name, 'owner': owner, 'asset': asset, 'amount': amount, 'blinding': blinding, 'hash': f32(h), 'nullifier': f32(n), 'leaf': i, 'order': None if carried == '-' else carried}
assert len({n['hash'] for n in note.values()}) == 25 and len({n['nullifier'] for n in note.values()}) == 25 and len({n['blinding'] for n in note.values()}) == 25, 'notes, nullifiers and blindings are distinct'
assert all(n['owner'] == 'vault' for n in note.values() if n['order']), 'an order note belongs to the market'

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
def open_slot(viewing_secret, own_key, tx_key, salt, slot, ciphertext, label=b'TSPP/tx'):
    """What a holder of a viewing key does with a slot: the secret and the key the transaction publishes give the
    stream. The body of a deposit is opened the same way under its own label."""
    shared = x25519(viewing_secret, tx_key[1:]); okm = hkdf(shared + tx_key + own_key, b'TSPP/hpke/' + label + salt + slot.to_bytes(4, 'big'), 44); k, nonce = okm[:32], okm[32:]
    stream = b''.join(aes256_block(k, nonce + (2 + i).to_bytes(4, 'big')) for i in range(-(-len(ciphertext) // 16)))
    return bytes(a ^ b for a, b in zip(ciphertext, stream))
# Each wallet's viewing key is the public key of the viewing secret the run wrote down for it.
for r in ROLES: assert x25519(bytes.fromhex(wallets[r][7]), (9).to_bytes(32, 'little')) == viewing[r][1:], f'{r}: viewing key and its secret'
def read_plain(plain):
    """The opening a slot carries: asset id, amount, blinding, the ring, and at most one record, the ring's data.
    None when the bytes are not such an opening, which is what a wrong key gives."""
    if len(plain) < 82 or plain[48] != 1 or plain[49:81] != RING or plain[81] not in (0, 1): return None
    asset = {1: 'sol', 6: 'token'}.get(int.from_bytes(plain[:8], 'little')); blinding = be(plain[16:48])
    if asset is None or not 0 < blinding < R: return None
    terms = None
    if plain[81] == 1:
        if len(plain) < 85 or plain[82] != 1 or int.from_bytes(plain[83:85], 'little') != len(plain) - 85: return None
        terms = plain[85:]
    elif len(plain) != 82: return None
    return {'asset': asset, 'amount': int.from_bytes(plain[8:16], 'little'), 'blinding': blinding, 'terms': terms}
def scan(viewer, owner, handed, x, slot):
    """Try `viewer`'s viewing key on one output slot and keep it only if the opening recomputes the published note as
    a note of `owner`. An order note is recognised with one of the addresses the scanner was handed."""
    o = x['outputs'][slot]; p = read_plain(open_slot(bytes.fromhex(wallets[viewer][7]), viewing[viewer], x['viewing_key'], x['salt'], slot, o['ciphertext']))
    if p is None: return None
    mint = MINT if p['asset'] == 'token' else SOL; candidates = [(0, None)]
    if p['terms'] is not None:
        if len(p['terms']) != 25 or p['terms'][0] not in (1, 2): return None
        side, limit, expiry, nonce = p['terms'][0], *(int.from_bytes(p['terms'][i:i + 8], 'little') for i in (1, 9, 17))
        candidates = [(order_hash(side, limit, expiry, nonce, to), {'side': side, 'limit': limit, 'expiry': expiry, 'nonce': nonce, 'to': to}) for to in handed]
    for data, terms in candidates:
        h = ring_commitment(owner_hash[owner], mint, p['amount'], p['blinding'], data)
        if f32(h) == o['hash']: return {'asset': p['asset'], 'amount': p['amount'], 'hash': o['hash'], 'nullifier': f32(poseidon(h, p['blinding'], nullifier_secret[owner])), 'order': terms}
    return None
def scan_deposit(viewer, owner, x, leaf):
    """Try `viewer`'s viewing key on the body of a deposit that carries ring data, and keep it only if the blinding,
    the terms and the address in it recompute the leaf as an order note of `owner`. Amount and asset are public."""
    plain = open_slot(bytes.fromhex(wallets[viewer][7]), viewing[viewer], x['key'], x['salt'], 0, x['ciphertext'], b'TSPP/ring_deposit')
    if len(plain) != 32 + 25 + 99 or plain[32] not in (1, 2) or not 0 < be(plain[:32]) < R: return None
    to = [r for r in ROLES if address_bytes(r) == plain[57:]]
    if len(to) != 1: return None
    side, limit, expiry, nonce = plain[32], *(int.from_bytes(plain[i:i + 8], 'little') for i in (33, 41, 49)); data = order_hash(side, limit, expiry, nonce, to[0])
    h = ring_commitment(owner_hash[owner], MINT if x['asset'] == 'token' else SOL, x['amount'], be(plain[:32]), data)
    if f32(data) != x['ring_data_hash'] or f32(h) != leaf: return None
    return {'asset': x['asset'], 'amount': x['amount'], 'hash': leaf, 'nullifier': f32(poseidon(h, be(plain[:32]), nullifier_secret[owner])), 'order': {'side': side, 'limit': limit, 'expiry': expiry, 'nonce': nonce, 'to': to[0]}}
# Who scans: the service for the market's address, with the address the hidden trader handed it; the others for themselves.
VIEWERS = [('service', 'vault', ['alice']), ('alice', 'alice', []), ('bob', 'bob', []), ('creator', 'creator', []), ('platform', 'platform', []), ('stranger', 'stranger', [])]

# ----- the run on the simulated ledger -----
expected = {'addresses.tsv', 'wallets.tsv', 'notes.tsv', 'orders.tsv', 'operations.tsv', 'deposits.tsv', 'records.tsv', 'lamports.tsv', 'tokens.tsv', 'accounts.tsv', 'leaves.tsv', 'refusals.tsv', 'seen.tsv', 'scans.tsv', 'probes.tsv',
            '130-breaking_fill.ix.bin', '180-order_as_application_data.ix.bin'}
for name, slot, kind in STEPS:
    expected.add(f'{slot}-{name}.ix.bin')
    if kind == 'plain': expected.add(f'{slot}-{name}.ring.bin')
    else: expected.add(f'{slot}-{name}.tree.bin')
assert {p.name for p in sn.iterdir()} == expected and all(p.is_file() for p in sn.iterdir()), 'snapshots: exactly the files of this run'
ops_t = {r[0]: r for r in table('operations.tsv', 14)}; dep_t = {r[0]: r for r in table('deposits.tsv', 12)}; rec = table('records.tsv', 6); lam = table('lamports.tsv', 4); tok = table('tokens.tsv', 4); acc = table('accounts.tsv', 5)
assert list(ops_t) == [s[0] for s in STEPS if s[2] == 'transact'] and list(dep_t) == [s[0] for s in STEPS if s[2] == 'deposit'], 'operations.tsv and deposits.tsv: the steps of the run, in order'
leaf_rows = table('leaves.tsv', 4); assert [(int(r[0]), r[2], r[3]) for r in leaf_rows] == [(n['leaf'], made_by[name], n['hash'].hex()) for name, n in note.items()], 'leaves.tsv: the 25 notes of the run, in order'
WATCHED = ROLES + ['tree', 'custody', 'ring_account', 'vault_address']; watched_key = {**key, 'tree': tree, 'custody': custody, 'ring_account': ring_account, 'vault_address': vault_address}
assert [(r[0], r[1]) for r in lam] == [(s[0], w) for s in STEPS for w in WATCHED] and [(r[0], r[1]) for r in tok] == [(s[0], w) for s in STEPS for w in ('operator_tokens', 'token_vault')], 'lamports.tsv and tokens.tsv: every step, every balance'
def ring_image(active): return b'\x04' + bytes(32) + RING + b'\x00\x00' + bytes([active, RING_BUMP])
def meta(k, signer, writable): return [k.hex(), str(int(signer)), str(int(writable))]
def legacy_bytes(metas, data, extra=0):
    """The size of a transaction of the common format that carries this one instruction. `extra` 1 adds the
    instruction that raises the compute unit limit (a ring proof needs more than the 200,000 units a transaction has
    by default), 2 also the one that sets a price per unit."""
    keys = {m[0] for m in metas} | {RING.hex()}; signers = {m[0] for m in metas if m[1] == '1'}
    return 1 + 64 * len(signers) + 3 + 1 + 32 * len(keys) + 32 + 1 + 1 + 1 + len(metas) + (2 if len(data) >= 128 else 1) + len(data) + (0, 32 + 3 + 5, 32 + 3 + 5 + 3 + 9)[extra]
log = (e / 'order-rail.txt').read_text().splitlines()
balance = {w: (0 if w in ('ring_account', 'vault_address') else None) for w in WATCHED}; tokens = {'operator_tokens': SUPPLY, 'token_vault': 0}
t = Tree(); history = 0; queue = 0; active = None; roots = []; published = []; summary = []; cost = {r: 0 for r in ROLES}; scanned = []; holdings = {v[0]: {} for v in VIEWERS}; nullifiers_seen = []; tags_seen = []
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
            active = 1
            assert data == bytes([11, active, 0]) and metas == [meta(key['governance'], 1, 0), meta(protocol_config, 0, 0), meta(ring_account, 0, 1)], f'{name}: the pool\'s own instruction, signed by governance, the authority rail left off'
        assert (sn / f'{slot}-{name}.ring.bin').read_bytes() == ring_image(active), f'{name}: the ring\'s account'
        summary.append({'name': name, 'slot': slot, 'kind': 'registration' if name == 'registration' else 'governance', 'instruction_bytes': len(data), 'accounts': len(metas), 'legacy_transaction_bytes': legacy_bytes(metas, data)})
    elif kind == 'deposit':
        by, made = DEPOSITS[name]; assert data[:2] == bytes([2, 18]), f'{name}: the probe\'s deposit door and the pool\'s ring_deposit'
        kinds, entries = read_deposit(data[2:], name); assert len(entries) == len(made), f'{name}: one entry per note'
        for x, n in zip(entries, (note[m] for m in made)):
            # The entry names an asset, an amount, a hash of the owner and the hash its ring data commits to. Those
            # and the ring are the leaf.
            committed = orders[n['order']]['hash'] if n['order'] else 0
            assert (x['asset'], x['amount'], x['ring_data_hash']) == (n['asset'], n['amount'], f32(committed)), f'{name}: entry'
            assert be(x['owner_utxo_hash']) == poseidon(owner_hash[n['owner']], n['blinding']), f'{name}: the hidden owner of an entry'
            leaf = poseidon(3, 0, hash_bytes(MINT if n['asset'] == 'token' else SOL), n['amount'], 0, poseidon(committed, hash_bytes(RING)), be(x['owner_utxo_hash'])); assert f32(leaf) == n['hash'], f'{name}: the leaf an entry makes'
            t.append(be(n['hash'])); tags_seen.append(x['tag']); assert be(x['tag']) < R and x['tag'] not in key.values(), f'{name}: a tag that names nobody'
            if n['order']:
                # A public order: the body, for the market's viewing key alone, holds the blinding, the terms and the address.
                want_order = orders[n['order']]; assert x['key'][0] == 4 and x['key'] not in viewing.values() and len(x['ciphertext']) == 32 + 25 + 99, f'{name}: a body of 156 bytes under a key of this deposit alone'
                assert open_slot(bytes.fromhex(wallets['service'][7]), viewing['service'], x['key'], x['salt'], 0, x['ciphertext'], b'TSPP/ring_deposit') == f32(n['blinding']) + want_order['terms'] + address_bytes(want_order['to']), f'{name}: what the body holds'
                found = [(v, scan_deposit(v, owner, x, n['hash'])) for v, owner, _ in VIEWERS]; found = [(v, s_) for v, s_ in found if s_]
                assert len(found) == 1 and found[0][0] == 'service' and found[0][1]['order'] == {k: want_order[k] for k in ('side', 'limit', 'expiry', 'nonce', 'to')} and found[0][1]['nullifier'] == n['nullifier'], f'{name}: the service reads the order from the ledger alone, and nobody else does'
                holdings['service'][n['hash']] = found[0][1]; scanned.append([name, '0', 'service', n['asset'], str(n['amount']), str(n['leaf']), f32(want_order['hash']).hex()])
            else:
                # A plain deposit carries no body: its recipient was told the opening by whoever deposited.
                assert (x['ciphertext'], x['salt']) == (b'', bytes(16)), f'{name}: no body'
                holdings['service' if n['owner'] == 'vault' else n['owner']][n['hash']] = {'asset': n['asset'], 'amount': n['amount'], 'nullifier': n['nullifier'], 'order': None}
        lamports = sum(n['amount'] for n in (note[m] for m in made) if n['asset'] == 'sol'); units = sum(n['amount'] for n in (note[m] for m in made) if n['asset'] == 'token')
        head = [meta(tree, 0, 1), meta(key[by], 1, 1), meta(ring_account, 0, 0), meta(SPP, 0, 0)]; assert metas[:4] == head and sum(int(m[1]) for m in metas) == 1, f'{name}: the tree, the depositor as only signer, the ring\'s address unsigned, the pool'
        assert {custody.hex()} <= {m[0] for m in metas[4:]} and (units == 0 or {MINT.hex(), operator_tokens.hex(), token_vault.hex(), TOKEN.hex()} <= {m[0] for m in metas[4:]}), f'{name}: the settlement accounts'
        assert kinds == ([('sol', None), ('token', bump_of([b'spl_asset_vault', MINT], SPP))] if units else [('sol', None)]), f'{name}: the asset kinds, lamports first'
        want_delta.update({by: -lamports, 'custody': lamports}); want_tokens = {'operator_tokens': tokens['operator_tokens'] - units, 'token_vault': tokens['token_vault'] + units}
        history += 1; roots.append(f32(t.root)); d = dep_t[name]
        assert d[1:10] == [str(slot), by, str(lamports), str(units), str(len(made)), str(len(t.leaves)), str(history), f32(t.root).hex(), str(len(data))] and d[10] == str(len(metas)), f'{name}: deposits.tsv'
        summary.append({'name': name, 'slot': slot, 'kind': 'deposit', 'payer': by, 'signers': 1, 'instruction_bytes': len(data), 'accounts': len(metas), 'legacy_transaction_bytes': legacy_bytes(metas, data), 'compute_units': int(d[11])})
    else:
        rail, payer, signers, hidden, spent, made, shape = OPS[name]; door = 4 if 'operator' in signers else 3
        assert (door == 4) == (rail == 'owner_signed') == all(note[n]['owner'] == 'vault' for n in spent), f'{name}: the market\'s notes move through the market door, on the rail where owners sign; a trader\'s through the plain door, hidden'
        assert data[:2] == bytes([door, 19]), f'{name}: the probe\'s door and the pool\'s ring_transact'
        x = read_transact(data[2:], name)
        assert (x['expiry'], x['rail'], x['data_hash'], x['ring_data_hash']) == (EXPIRY, rail, None, None), f'{name}: expiry and rail; no data of the transaction as a whole'
        # The shape is the circuit's: outputs it does not publish are padding, which the proof holds to zero.
        assert x['shape'] == (*shape, 3) and shape[0] == len(spent) and shape[1] >= len(made), f'{name}: the shape of the proof'
        assert rail != 'anonymous' or x['default_owner'] == (0, bytes(32)), f'{name}: an anonymous spend of ring notes publishes no owner'
        assert [i for i, _ in x['inputs']] == [note[n]['nullifier'] for n in spent] and all(j == 0 for _, j in x['inputs']) and x['roots'] == [(history, 0)], f'{name}: the nullifiers of the notes it spends, against the newest root'
        assert [o['hash'] for o in x['outputs']] == [note[n]['hash'] for n in made], f'{name}: the notes it makes'
        assert x['viewing_key'][0] == 4 and x['viewing_key'] not in viewing.values(), f'{name}: a viewing key of the transaction alone'
        for j, (o, n) in enumerate(zip(x['outputs'], (note[m] for m in made))):
            # A plain note travels as 82 bytes; an order note as 82 and one record: its tag, its length and the 25 bytes of the terms.
            assert o['scheme'] == 4 and len(o['ciphertext']) == (82 + 3 + 25 if n['order'] else 82), f'{name}: a body of the ring scheme, of the length of what it carries'
            assert o['key'] == x['viewing_key'] and o['tag'] not in key.values() and be(o['tag']) < R, f'{name}: a tag and a body that do not name the owner'
            found = [(v, scan(v, owner, handed, x, j)) for v, owner, handed in VIEWERS]; found = [(v, s) for v, s in found if s]
            reader = 'service' if n['owner'] == 'vault' else n['owner']
            assert len(found) == 1 and found[0][0] == reader, f'{name}: slot {j} opens for its owner\'s viewing key and for no other'
            s = found[0][1]; assert (s['asset'], s['amount'], s['nullifier']) == (n['asset'], n['amount'], n['nullifier']), f'{name}: slot {j} opens to the note'
            if n['order']:
                want_order = orders[n['order']]; assert s['order'] == {k: want_order[k] for k in ('side', 'limit', 'expiry', 'nonce', 'to')}, f'{name}: the service reads the order: its terms from the note, its recipient from what it was handed'
                assert scan('service', 'vault', ['creator'], x, j) is None and scan('service', 'vault', [], x, j) is None, f'{name}: with another address, or with none, the service has no order'
            else: assert s['order'] is None
            scanned.append([name, str(j), reader, s['asset'], str(s['amount']), str(n['leaf']), f32(want_order['hash']).hex() if n['order'] else '-'])
            holdings[reader][s['hash']] = s; tags_seen.append(o['tag'])
        # What each scanner holds, less what this transaction spent: a holder of a note knows its nullifier.
        for i, _ in x['inputs']:
            nullifiers_seen.append(i)
            for h in holdings.values():
                for k in [k for k, s in h.items() if s['nullifier'] == i]: del h[k]
        assert ops_t[name][13].split(',') == [o['tag'].hex() for o in x['outputs']], f'{name}: the tags in operations.tsv'
        assert sum(1 for l in log if l.startswith(f"GHOST V48B FIX1 PROVED {name} rail={rail} shape={shape[0]}x{shape[1]} seconds=")) == 1, f'{name}: its proof in the log'
        records = [pda([b'nullifier', tree, note[n]['nullifier']], SPP) for n in spent]
        head = [meta(key[payer], 1, 1), meta(tree, 0, 1), meta(SPP, 0, 0), meta(SYSTEM, 0, 0), meta(ring_account, 0, 0), meta(tree, 0, 1)] + [meta(k, 0, 1) for k in records]
        # Through the market door the operator comes first and the market's address last, unsigned: a program address
        # signs no transaction, and only the probe can sign for it.
        assert metas == ([meta(key['operator'], 1, 0)] + head + [meta(vault_address, 0, 0)] if door == 4 else head), f'{name}: the account list'
        assert {m[0] for m in metas if m[1] == '1'} == {key[s].hex() for s in signers}, f'{name}: who signs the transaction'
        mine = [r for r in rec if r[0] == name]; assert len(mine) == len(spent), f'{name}: one nullifier record per input'
        for j, r in enumerate(mine):
            queue += 1
            assert r[1:5] == [str(j), records[j].hex(), note[spent[j]]['nullifier'].hex(), str(RECORD_RENT)] and bytes.fromhex(r[5]) == b'\x08' + queue.to_bytes(8, 'little') + bytes(2), f'{name}: nullifier record {j}'
        for n in made: t.append(be(note[n]['hash']))
        history += 1; roots.append(f32(t.root)); o = ops_t[name]
        assert o[1:12] == [str(slot), rail, payer, str(len(signers)), str(len(spent)), str(len(made)), str(len(t.leaves)), str(history), f32(t.root).hex(), str(len(data)), str(len(metas))], f'{name}: operations.tsv'
        want_delta.update({payer: -FEE, 'tree': FEE - len(spent) * RECORD_RENT}); cost[payer] += FEE
        sizes = [legacy_bytes(metas, data, k) for k in (0, 1, 2)]
        summary.append({'name': name, 'slot': slot, 'kind': 'ring transaction', 'rail': rail, 'payer': payer, 'signers': len(signers), 'inputs': len(spent), 'outputs': len(made), 'instruction_bytes': len(data), 'accounts': len(metas),
                        'legacy_transaction_bytes': sizes[0], 'with_a_compute_unit_limit': sizes[1], 'with_a_limit_and_a_price': sizes[2], 'fits_a_legacy_transaction': sizes[1] <= 1232, 'compute_units': int(o[12])})
    if kind != 'plain':
        snapshot = (sn / f'{slot}-{name}.tree.bin').read_bytes(); assert len(snapshot) == 40080 and all(snapshot.count(x) >= 1 for x in roots), f'{name}: the tree account does not hold the roots computed here'
    assert delta == want_delta, f'{name}: lamports: {({w: (delta[w], want_delta[w]) for w in WATCHED if delta[w] != want_delta[w]})}'
    assert ta == want_tokens, f'{name}: tokens'; tokens = want_tokens
assert (len(t.leaves), history, queue, len(rec), len(set(roots))) == (25, 11, 15, 15, 11), 'leaves, roots and nullifier records of the run'
assert balance['custody'] - rent(0) == CUSTODY and tokens == {'operator_tokens': 0, 'token_vault': SUPPLY}, 'custody is what the unspent notes say, in lamports and in tokens'
assert len(set(tags_seen)) == len(tags_seen) == 4 + 21 and len(set(nullifiers_seen)) == 15, 'no tag is used twice, no note is spent twice'
# What the run cost each wallet in public: the relayer paid for the hidden trader's four transactions, the service for
# the market's four, the public buyer his deposit. The public wallets of the hidden trader, the creator and the
# platform never moved.
start = {r[1]: int(r[2]) for r in lam if r[0] == 'registration'}; assert all(start[r] == WALLET for r in ROLES), 'every wallet starts with the same lamports'
spent_public = {r: WALLET - balance[r] for r in ROLES}
assert spent_public == {'relayer': 4 * FEE, 'funder': 5_000_000_000, 'alice': 0, 'creator': 0, 'operator': RING_RENT + 3_000_000_000, 'governance': 0, 'stranger': 0, 'service': 4 * FEE, 'platform': 0, 'bob': amount_of['o3'][1]}, 'what the run cost each wallet'

# ----- what each viewing key recovers from the ledger -----
assert scanned == table('scans.tsv', 7), 'scans.tsv is not what this scan finds'
total = lambda who, asset: sum(s['amount'] for s in holdings[who].values() if s['asset'] == asset)
# The service, with its key and the address the hidden trader handed it: the market's two reserve notes as they
# stand, and no open order.
assert sorted(holdings['service']) == sorted([note['v9']['hash'], note['v10']['hash']]) and (total('service', 'token'), total('service', 'sol')) == (amount_of['v9'][1], amount_of['v10'][1]), 'the market\'s reserves, rebuilt from the ledger with the service\'s key'
book = [r for r in scanned if r[6] != '-']; assert [(r[0], r[2]) for r in book] == [('buy_order', 'service'), ('sell_order', 'service'), ('public_order', 'service'), ('stale_order', 'service')], 'the four orders, found by the service and by nobody else'
assert sorted(holdings['alice']) == sorted(note[n]['hash'] for n in ('a4', 'a5', 'a6', 'a7', 'a8')) and (total('alice', 'sol'), total('alice', 'token')) == (4_291_000_000, 70_000_000_000), 'the hidden trader\'s balance, rebuilt with her key'
assert list(holdings['bob']) == [note['b1']['hash']] and total('bob', 'token') == 200_000_000_000, 'the public buyer\'s tokens, found with his key'
assert list(holdings['creator']) == [note['c1']['hash']] and list(holdings['platform']) == [note['p1']['hash']] and not holdings['stranger'], 'the creator and the platform find their share; a stranger finds nothing'

# ----- the three questions put to the pool and to the prover beside the ledger -----
# One more order, of alice's, placed on no ledger: side, limit, expiry, number, whom it pays; and what it would pay in.
LAST = (1, 11_111, 210, 0x4f72b1e9038dc6a5, 'alice'); LAST_LAMPORTS = 500_000_000
probes = table('probes.tsv', 5)
assert probes == [['breaking_fill', 'accepted', str(ORDERS['buy'][1]), str(amount_of['o1'][1]), '1000000'], ['unreadable_public_order', 'accepted', str(2 * ORDERS['public'][1]), str(amount_of['o3'][1]), '-'], ['order_as_application_data', 'needs_the_market', str(LAST[3]), str(LAST_LAMPORTS), '-']], 'probes.tsv'
# The fill that breaks the buy order: the same three notes spent, the trader paid one token for her 1 SOL.
u = (sn / '130-breaking_fill.ix.bin').read_bytes(); assert u[:2] == bytes([4, 19]); ux = read_transact(u[2:], 'breaking_fill')
assert [i for i, _ in ux['inputs']] == [note[n]['nullifier'] for n in OPS['buy_fill'][4]] and ux['rail'] == 'owner_signed' and ux['shape'] == (3, 4, 3) and len(ux['outputs']) == 3, 'the fill that breaks the order spends the notes the real fill spends'
paid = scan('alice', 'alice', [], ux, 2); kept = [scan('service', 'vault', ['alice'], ux, j) for j in (0, 1)]
assert paid and (paid['asset'], paid['amount']) == ('token', 1_000_000) and [(k['asset'], k['amount']) for k in kept] == [('token', SUPPLY - 1_000_000), ('sol', 4_000_000_000)], 'what the fill that breaks the order pays, and what it keeps'
assert not honoured(1, ORDERS['buy'][1], amount_of['o1'][1], paid['amount']), 'one token for 1 SOL breaks the limit of the buy order'
accepted = f"GHOST V48B FIX1 THE POOL DOES NOT READ ORDERS order=buy limit_lamports_per_token={ORDERS['buy'][1]} paid_lamports={amount_of['o1'][1]} received_token_units={paid['amount']} accepted=true compute_units="
assert sum(1 for l in log if l.startswith(accepted) and l[len(accepted):].isdigit()) == 1 and sum(1 for l in log if l.startswith('GHOST V48B FIX1 THE POOL DOES NOT READ ORDERS')) == 1, 'the pool accepted it on a copy'
assert sum(1 for l in log if l.startswith('GHOST V48B FIX1 PROVED breaking_fill rail=owner_signed shape=3x4 seconds=')) == 1, 'its proof in the log'
# A public order whose body carries other terms than its hash commits to: the pool took the deposit, on a copy.
unread = 'GHOST V48B FIX1 THE POOL DOES NOT READ A DEPOSIT body=other_terms accepted=true order_for_the_service=none compute_units='
assert sum(1 for l in log if l.startswith(unread) and l[len(unread):].isdigit()) == 1 and sum(1 for l in log if l.startswith('GHOST V48B FIX1 THE POOL DOES NOT READ A DEPOSIT')) == 1, 'the pool accepted a deposit whose order cannot be read'
# An order carried as application data. The transaction that settled on a copy, with the market's signature: a
# hidden owner's proof, one note of alice's spent, and a first note that opens, for the service, to the market's
# note with the terms as application data. The same opening with the terms as ring data, or with none, is another note.
q = (sn / '180-order_as_application_data.ix.bin').read_bytes(); assert q[:2] == bytes([4, 19]), 'it settled through the market door'
qx = read_transact(q[2:], 'order_as_application_data')
assert (qx['rail'], qx['shape'], [i for i, _ in qx['inputs']], len(qx['outputs']), qx['default_owner']) == ('anonymous', (1, 2, 3), [note['a7']['nullifier']], 2, (0, bytes(32))), 'an order as application data: a hidden owner spends one note and makes two'
terms = order_terms(*LAST[:4]); committed = order_hash(*LAST)
plain = open_slot(bytes.fromhex(wallets['service'][7]), viewing['service'], qx['viewing_key'], qx['salt'], 0, qx['outputs'][0]['ciphertext'])
assert plain[:16] == (1).to_bytes(8, 'little') + LAST_LAMPORTS.to_bytes(8, 'little') and plain[48:] == b'\x01' + RING + b'\x01\x02' + len(terms).to_bytes(2, 'little') + terms, 'its first note carries the terms as application data'
opening = (owner_hash['vault'], SOL, LAST_LAMPORTS, be(plain[16:48]))
assert f32(ring_commitment(*opening, data=committed)) == qx['outputs'][0]['hash'] and len({ring_commitment(*opening, data=committed), ring_commitment(*opening, committed), ring_commitment(*opening)}) == 3, 'the market\'s note with the order as application data, and no other note'
change = scan('alice', 'alice', [], qx, 1); assert change and (change['asset'], change['amount']) == ('sol', amount_of['a7'][1] - LAST_LAMPORTS), 'its second note is the maker\'s change'
for start in ('GHOST V48B FIX1 APPLICATION DATA NEEDS ITS OWNER order_as_application_data signers_named=market without_the_market=refused with_the_market=accepted compute_units=', 'GHOST V48B FIX1 CONTROL the same order as ring data signers_named=none accepted=true compute_units='):
    assert sum(1 for l in log if l.startswith(start) and l[len(start):].isdigit()) == 1 and sum(1 for l in log if l.startswith(start[:40])) == 1, 'the log on an order as application data, and on the same order as ring data'
assert all(sum(1 for l in log if l.startswith(f'GHOST V48B FIX1 PROVED {n} rail=anonymous shape=1x2 seconds=')) == 1 for n in ('order_as_application_data', 'control_order')), 'their two proofs in the log'
assert sum(1 for l in log if l.startswith('GHOST V48B FIX1 PROVED ')) == 11, 'eleven proofs: eight on the ledger, three beside it'

# ----- the refusals -----
# name, the error code, what the instruction met, the slot, and what the refusal shows
REFUSED = [
    ('order_with_another_note', 7008, 'active', 120, 'the proof holds the note an order makes: who relays it cannot change it'),
    ('order_with_other_terms', 7008, 'active', 120, 'the proof holds every byte of the body that carries the terms'),
    ('order_with_another_tag', 7008, 'active', 120, 'the proof holds the bytes of every tag, whatever they mean'),
    ('order_through_the_market_door_without_the_operator', 7303, 'active', 120, 'the market door opens for the operator only'),
    ('order_submitted_twice', 7043, 'active', 120, 'the note that pays for an order is spent once'),
    ('fill_without_the_operator_signature', 7303, 'active', 130, 'the market\'s notes move only with the operator, who stands in for an application proof'),
    ('fill_with_a_stranger_as_operator', 7303, 'active', 130, 'the operator is one key'),
    ('fill_through_the_plain_door', 7009, 'active', 130, 'without the signature of the market\'s address the pool does not take it for an owner'),
    ('fill_through_the_plain_door_claiming_the_market_signed', 7302, 'active', 130, 'outside the market door the market\'s address never signs'),
    ('fill_signed_by_the_trader_in_place_of_the_market', 7008, 'active', 130, 'the proof holds who must sign: the maker of an order cannot move it, though she knows its opening'),
    ('fill_paying_another_note', 7008, 'active', 130, 'the proof holds the note the trader is paid'),
    ('fill_with_another_body_for_the_trader', 7008, 'active', 130, 'the proof holds the bytes the trader will read'),
    ('fill_submitted_twice', 7043, 'active', 130, 'a fill settles once'),
    ('order_filled_twice', 7043, 'active', 130, 'an order note is spent once: a second fill of it, proven before, is refused'),
    ('fill_keeping_what_was_not_sold', 7008, 'active', 150, 'the proof holds the note that returns the unsold part'),
    ('refund_without_the_operator_signature', 7303, 'active', 170, 'a refund moves a note of the market: it needs the market door'),
    ('refund_through_the_plain_door', 7009, 'active', 170, 'without the signature of the market\'s address there is no refund'),
    ('refund_signed_by_the_trader_in_place_of_the_market', 7008, 'active', 170, 'the trader builds the refund but cannot authorize it'),
    ('refund_to_another_note', 7008, 'active', 170, 'the proof holds the note a refund pays'),
    ('refund_submitted_twice', 7043, 'active', 170, 'an order is paid back once'),
    ('payout_without_the_operator_signature', 7303, 'active', 180, 'the fees move only through the market door'),
    ('payout_with_another_share', 7008, 'active', 180, 'the proof holds the note each party is paid'),
    ('application_data_order_with_the_market_left_out', 7008, 'active', 180, 'the proof of an order as application data names the market\'s address as a signer'),
    ('application_data_order_with_the_market_unsigned', 7009, 'active', 180, 'naming the market\'s address is not its signature'),
    ('application_data_order_claiming_the_market_signed', 7302, 'active', 180, 'outside the market door the market\'s address never signs'),
]
ref = table('refusals.tsv', 5); assert [r[:4] for r in ref] == [[n, str(code), state, str(slot)] for n, code, state, slot, _ in REFUSED], 'refusals.tsv: the refusals of this run, each with its code'
assert [l for l in log if l.startswith('GHOST V48B FIX1 REFUSED ')] == [f'GHOST V48B FIX1 REFUSED {n} code={code} at={state} slot={slot}' for n, code, state, slot, _ in REFUSED], 'the log names every refusal'
for s in summary:
    if s['kind'] == 'ring transaction':
        line = f"GHOST V48B FIX1 RING TRANSACT {s['name']} rail={s['rail']} payer={s['payer']} signers={s['signers']} inputs={s['inputs']} outputs={s['outputs']} leaves="
        assert sum(1 for l in log if l.startswith(line) and l.endswith(f" instruction_bytes={s['instruction_bytes']} accounts={s['accounts']} compute_units={s['compute_units']}")) == 1, f"{s['name']}: its line in the log"
assert log.count(f'GHOST V48B FIX1 ORDER RAIL MEASURED deposits=3 operations=8 refused={len(REFUSED)} leaves=25 history=11 nullifier_records=15 instructions=13 orders=4 hidden_trader_named_by=0 public_buyer_named_by=1 market_named_by=5') == 1, 'the last line of the run'

# ----- what the ledger saw -----
# Every instruction's data and account list, searched for each value that names a wallet or the market's address to
# somebody who knows it: its key, its viewing key, its nullifier public key, its owner hash, the pool's hash of its
# key, and the hash of its whole address.
def marks(r):
    w = wallets[r]; own = [('signing_key', key[r]), ('viewing_key', viewing[r][1:]), ('nullifier_key', bytes.fromhex(w[4])), ('owner_hash', bytes.fromhex(w[5])), ('owner_identity', f32(identity(key[r]))), ('address_hash', f32(address_hash(r)))]
    return [m for m in own if r != 'vault' or m[0] not in ('viewing_key', 'nullifier_key')]
SEARCHED = ('alice', 'bob', 'creator', 'platform', 'service', 'vault'); found = []
for name, data, accounts in published:
    for part, blob in (('data', data), ('accounts', accounts)):
        for who in SEARCHED:
            for kind, mark in marks(who):
                at = [i for i in range(len(blob) - 31) if blob[i:i + 32] == mark]
                if at: found.append([name, part, who, kind, ','.join(map(str, at))])
assert found == table('seen.tsv', 5, True), 'seen.tsv is not what this search finds'
NAMED = [['buy_fill', 'accounts', 'service', 'signing_key'], ['buy_fill', 'accounts', 'vault', 'signing_key'], ['sell_fill', 'accounts', 'service', 'signing_key'], ['sell_fill', 'accounts', 'vault', 'signing_key'],
         ['public_order', 'accounts', 'bob', 'signing_key'], ['public_fill', 'accounts', 'service', 'signing_key'], ['public_fill', 'accounts', 'vault', 'signing_key'], ['refund', 'accounts', 'vault', 'signing_key'],
         ['fee_payout', 'accounts', 'service', 'signing_key'], ['fee_payout', 'accounts', 'vault', 'signing_key']]
assert [f[:4] for f in found] == NAMED, 'where the ledger names somebody: the market\'s address in the five transactions it signs, the service where it pays, the public buyer where he deposits; the hidden trader, the creator and the platform nowhere'
# Neither do the orders show: no terms in any instruction, and no order hash but the one the public deposit states.
for name, data, accounts in published:
    assert not any(o['terms'] in data for o in orders.values()) and [k for k, o in orders.items() if f32(o['hash']) in data] == (['public'] if name == 'public_order' else []), f'{name}: an order in the clear'
# The tree account and the nullifier records hold hashes and counters: nobody is in them.
final_tree = (sn / '180-fee_payout.tree.bin').read_bytes()
assert not any(mark in final_tree or any(mark in bytes.fromhex(r[5]) + bytes.fromhex(r[2]) for r in rec) for who in SEARCHED for _, mark in marks(who)), 'somebody in the tree account or in a nullifier record'

# ----- what an order costs in bytes, and what it would cost with the address inside -----
by_name = {s['name']: s for s in summary}; order_tx = by_name['buy_order']
assert all(by_name[n]['instruction_bytes'] == order_tx['instruction_bytes'] and by_name[n]['legacy_transaction_bytes'] == order_tx['legacy_transaction_bytes'] for n in ('sell_order', 'stale_order')), 'the three orders are of one size'
ADDRESS_BYTES = 99; with_address = order_tx['with_a_compute_unit_limit'] + ADDRESS_BYTES
assert order_tx['with_a_limit_and_a_price'] <= 1232 < with_address, 'an order with its terms fits a transaction of the common format; with the address it pays inside, it would not'
assert not any(by_name[n]['fits_a_legacy_transaction'] for n in ('buy_fill', 'sell_fill', 'public_fill', 'fee_payout')) and by_name['refund']['fits_a_legacy_transaction'], 'the fills and the payout do not fit one transaction of the common format; the refund does'
public_tx = by_name['public_order']; assert public_tx['legacy_transaction_bytes'] <= 1232, 'a public order is a small transaction'

status = {'suite_revision': 'V48B FIX1', 'release': 'BLOCKED', 'orders_on_the_ring_rail_of_the_pinned_pool': 'MEASURED_LOCAL_MOLLUSK', 'ghost_as_a_ring': 'NOT_IMPLEMENTED', 'the_relation_that_holds_a_fill_to_its_order': 'NOT_IMPLEMENTED',
          'ring_activation_on_a_live_cluster': 'NOT_OBTAINED', 'independent_audit': 'NOT_PERFORMED',
          'instructions': len(STEPS), 'deposits': 3, 'ring_transactions': 8, 'orders': 4, 'refusals': len(REFUSED), 'notes': 25, 'roots': 11, 'nullifier_records': 15, 'bodies_opened_by_their_owner_key_alone': len(scanned),
          'the_pool_reads_orders': False, 'a_fill_that_breaks_its_order_is_accepted_by_the_pool': True, 'a_deposit_whose_order_cannot_be_read_is_accepted_by_the_pool': True,
          'an_order_as_application_data_names_the_market_as_a_signer': True, 'it_settles_without_the_market_signature': False, 'it_settles_with_the_market_signature': True, 'an_order_as_ring_data_names_a_signer': False,
          'the_ledger_names_the_hidden_trader': 0, 'the_ledger_names_the_creator_or_the_platform': 0, 'the_ledger_names_the_public_buyer_in_transactions': 1, 'the_ledger_names_the_market_address_in_transactions': 5,
          'order_terms_bytes': 25, 'order_transaction_bytes_with_a_compute_unit_limit': order_tx['with_a_compute_unit_limit'], 'order_transaction_bytes_if_it_carried_the_address': with_address,
          'public_order_transaction_bytes': public_tx['legacy_transaction_bytes'], 'custody_lamports': CUSTODY, 'steps': summary}
(e / 'gate-status.json').write_text(json.dumps(status, indent=1) + '\n')
for s in summary:
    if s['kind'] == 'ring transaction':
        print(f"GHOST V48B FIX1 {s['name']}: {s['instruction_bytes']} instruction bytes, {s['accounts']} accounts, {s['compute_units']} compute units; in a legacy transaction with a compute unit limit {s['with_a_compute_unit_limit']} bytes of 1232 ({'fits' if s['fits_a_legacy_transaction'] else 'does NOT fit'})")
print(f"GHOST V48B FIX1 public_order: {public_tx['instruction_bytes']} instruction bytes, {public_tx['accounts']} accounts, {public_tx['compute_units']} compute units, no proof; alone in a legacy transaction {public_tx['legacy_transaction_bytes']} bytes of 1232 (fits)")
print(f"GHOST V48B FIX1 a hidden owner's order with its 25 bytes of terms: {order_tx['with_a_compute_unit_limit']} bytes with a compute unit limit, {order_tx['with_a_limit_and_a_price']} with a price as well; with the 99 bytes of the address it pays inside it would be {with_address}: it would not fit")
print(f'GHOST V48B FIX1 the checker recomputed 4 orders and 25 ring notes, rebuilt 11 roots, read 13 instructions byte by byte, opened {len(scanned)} bodies each with one viewing key and no other, matched {len(REFUSED)} refusals')
print('GHOST V48B FIX1 from the ledger and one viewing key: the service rebuilt the market\'s reserves and its four orders, each trader his balance; the creator and the platform found their share')
print('GHOST V48B FIX1 an order as application data names the market\'s address as a signer: refused without that signature, accepted with it; as ring data it names nobody')
print('GHOST V48B FIX1 the ledger names the hidden trader, the creator and the platform nowhere; the public buyer where he deposits; the market\'s address in the five transactions the market signs')
print('GHOST V48B FIX1 ORDER RAIL RECONCILIATION MATCHED -- LOCAL CHECKER ONLY')
V48B_CHECK_PY
(cd "$C" && sha256sum ORDER-RAIL.md spp.so token.so check.py program/{Cargo.toml,Cargo.lock,src/lib.rs} verifier/{Cargo.toml,src/lib.rs,verifying_key.solana.bin} host/{Cargo.toml,Cargo.lock,tests/order_rail.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} > evidence/sources.sha256)
for pin in '28868f9cf316e9b0ca3042ff7babd23171791129bd343ec79c8e59be2992070b  program/src/lib.rs' 'fbcd48b5471d1279349af28edc6ab3e5f6dd589d6463b146269162a72c8b62ec  host/tests/order_rail.rs' 'b924b4206ebcb9d5c788ab6f755881aaafcd172d433103e3078721f5a473b852  check.py' '3a92df064244c5b145a8bc085e60b0f103c88f832d68a643a0e5d1728c6ca56a  ORDER-RAIL.md' '9114d1fca1c58e5f4cd1a9972595fb51eedab73f284abb2182061cf824a49194  circuit/src/lib.rs' '98f60a3d5ca83f4863f1d71cc379a24d084fd72f80539c1dcb357398d1419ffc  verifier/src/lib.rs' '4e12c40fc1e6bffe79c06c971cdfab5817042ebf3c1d41d13b1a6d8fdf4fdbf2  verifier/Cargo.toml' '93ec78f001ea741de2d11153e7af10d7407653cafdf9532bb1b8ee35cc7648d4  program/Cargo.toml' '2a00ed52408ded7428fd99de8aafe10ca03cdbd8cb8418ec8c4120cd2679ab3c  program/Cargo.lock'; do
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
# Phase 2: the run under Mollusk, with the released shielded pool program: registration, activation, three deposits
# of which one is an order, eight ring transactions each with a proof the local prover makes now, the three
# questions beside the ledger, and every refusal. The complete log, with the programs' own log lines, goes to
# evidence/order-rail.txt; the terminal shows it without the per-instruction lines and without the 25 refusal lines.
tests(){ (cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" GHOST_V48B_OUT="$C" cargo test --release --locked --offline --test order_rail "$@" --nocapture --test-threads=1 </dev/null) 2>&1; }
if ! tests order_rail -- --exact | tee "$C/evidence/order-rail.txt" | grep --line-buffered -Ev '^\[[^]]*(DEBUG|TRACE) |^GHOST V48B FIX1 REFUSED '; then
  if grep -q 'the local prover returned no ring proof' "$C/evidence/order-rail.txt"; then
    echo 'The local prover returned no ring proof: the line that says so names the proof and gives the prover'"'"'s answer. If the answer is about a missing key file, the prover needs transfer_eddsa_ring_1_2.key, transfer_ring_1_2.key, transfer_ring_2_4.key and transfer_ring_3_4.key in its key folder, or to be started with --auto-download=true. Any other answer is a finding: keep the candidate and report the lines.' >&2
  fi
  echo "V48B FIX1 stopped: the run under Mollusk failed (evidence/order-rail.txt); candidate preserved: $C" >&2; exit 1
fi
grep -Fxq 'GHOST V48B FIX1 ORDER RAIL MEASURED deposits=3 operations=8 refused=25 leaves=25 history=11 nullifier_records=15 instructions=13 orders=4 hidden_trader_named_by=0 public_buyer_named_by=1 market_named_by=5' "$C/evidence/order-rail.txt" || { echo 'The run did not end with the line expected of it: three deposits, eight ring transactions, four orders, 25 refusals, 25 notes.' >&2; exit 1; }
[[ $(grep -c '^GHOST V48B FIX1 REFUSED ' "$C/evidence/order-rail.txt") == 25 ]] || { echo 'The run did not log 25 refusals.' >&2; exit 1; }
[[ $(grep -c '^GHOST V48B FIX1 PROVED ' "$C/evidence/order-rail.txt") == 11 ]] || { echo 'The run did not log eleven proofs.' >&2; exit 1; }
[[ $(grep -c '^GHOST V48B FIX1 APPLICATION DATA NEEDS ITS OWNER order_as_application_data signers_named=market without_the_market=refused with_the_market=accepted compute_units=' "$C/evidence/order-rail.txt") == 1 && $(grep -c '^GHOST V48B FIX1 CONTROL the same order as ring data signers_named=none accepted=true compute_units=' "$C/evidence/order-rail.txt") == 1 ]] || { echo 'The run did not log what became of an order carried as application data, and of the same order as ring data.' >&2; exit 1; }
printf 'GHOST V48B FIX1 the pool and the probe refused 25 instructions, each with the error code expected of it (evidence/order-rail.txt and snapshots/refusals.tsv name each)\n'
# Phase 3: separate check with its own Poseidon, its own tree, its own reading of every instruction and its own
# decryption; then reseal the baselines.
py -u "$C/check.py" "$C" | tee "$C/evidence/postcheck.txt"
grep -Fxq 'GHOST V48B FIX1 ORDER RAIL RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' "$C/evidence/postcheck.txt"
verify
cmp -s "$C/spp.so" "$P/spp.so" && cmp -s "$C/token.so" "$P/token.so" || { echo 'The shielded pool program or the token program in the candidate changed during the run.' >&2; exit 1; }
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null 2>&1 && sha256sum -c evidence/program.sha256 >/dev/null 2>&1) || { echo 'A source or the built probe in the candidate changed during the run.' >&2; exit 1; }
(cd "$C" && { sha256sum DO_NOT_DEPLOY.txt ORDER-RAIL.md spp.so token.so check.py sbf/ghost_atomic_cpi_gate.so program/{Cargo.toml,Cargo.lock,src/lib.rs} verifier/{Cargo.toml,src/lib.rs,verifying_key.solana.bin} host/{Cargo.toml,Cargo.lock,tests/order_rail.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs}; find snapshots evidence -type f ! -name v48b-fix1-results.sha256 -print0 | sort -z | xargs -0 sha256sum; } > evidence/v48b-fix1-results.sha256 && sha256sum -c evidence/v48b-fix1-results.sha256 >/dev/null)
printf '\nGHOST V48B FIX1 ORDER RAIL MEASURED -- MOLLUSK ONLY, SYNTHETIC KEYS, A PROBE AND NOT GHOST.\nA hidden owner and a public wallet placed orders as notes of a market; the market filled them, paid one back and paid out fees, with proofs from your prover accepted by the released pool program. 25 refusals.\nCandidate: %s\nEvidence: %s/evidence/v48b-fix1-results.sha256\nRead %s/ORDER-RAIL.md: section 1 is the answer in short, section 4 what the ledger learns, section 5 what one viewing key reads, section 6 what the pool does not check, section 7 what fits and what it costs, section 9 what is built next and what is yours to decide.\nThe proof that holds a fill to its order, GHOST as a ring, the service, activation on a live cluster, the independent audit and the ceremony remain OPEN. Never deploy.\n' "$C" "$C" "$C"
