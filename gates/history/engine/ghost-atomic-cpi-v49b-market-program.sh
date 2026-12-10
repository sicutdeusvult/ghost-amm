#!/usr/bin/env bash
# V49B: the program that is the ring. GHOST revision 5 registers on the pinned shielded pool as a ring: every note
# that carries its id moves only in a pool transaction it has signed. It lends that signature to a deposit, to a
# transaction in which owners authorize their own notes (this is how an order is made), and to two doors. The market
# door lets a market's address sign one pool transaction after a proof of the market relation of V49A has verified
# for exactly that transaction and exactly the state the program stored; the program writes the statement itself,
# from its account and the pool transaction, and takes only what is new from whoever delivers. The refund door lets
# a market's address sign the transaction that pays back an order nobody filled by its last slot, after a proof of
# the refund relation of V49A; it reads no market and needs nobody's key. A market's address signs nowhere else, and
# there is no operator key, administrator or pause. This gate builds the program with the two verifying keys V49A
# exported, proves 19 application proofs with the circuit tool and runs the plan under Mollusk against the released
# pool program with every pool proof made now by the local prover: the ring is registered, three markets are created
# and opened by their creator alone, twelve orders are made (eight from shielded notes, four by public deposit),
# sixteen transitions pass the market door and two refunds the refund door, the service starts every transition
# from the market's account and the pool key alone, every trader finds what she was paid from what the door
# published, and 172 wrong instructions are refused, each by its error code. A separate checker reads the ledger
# byte by byte, writes every statement again as the program must and holds it against the proven one, decrypts every
# checkpoint, opens every payment, rebuilds every market account, root, stage and nullifier record, follows every
# lamport, sizes every transaction and searches everything published for whoever it names and whatever it must hide.
# MARKET-PROGRAM.md says what the program is, what it trusts, what the run shows and does not show, and what is
# yours to decide.
# Needs cargo-build-sbf, the sealed xark binary and the local shielded pool prover on 127.0.0.1:3001 with four ring
# proving keys (transfer_eddsa_ring_1_2, transfer_ring_1_2, transfer_ring_2_4, transfer_ring_3_4). Mollusk does not
# check signatures or roll back. Synthetic keys and two seeded verifying keys. No validator, real keys/funds, public
# RPC or deployment.
set -euo pipefail
umask 077
unset PYTHONOPTIMIZE PYTHONPATH PYTHONHOME
export LC_ALL=C
[[ $# == 2 ]] || { echo 'Usage: script <workspace> <passed V49A>' >&2; exit 2; }
W=$(realpath -e "$1"); N=$(realpath -e "$2")
[[ "$W" == "$(realpath "$HOME")"/ghost-amm-atomic-cpi.* && "$(dirname "$N")" == "$W" && "$(basename "$N")" == market-door-v49a.* ]] || { echo 'Arguments must be the atomic-CPI workspace and the passed V49A candidate inside it (market-door-v49a.XXXXXX).' >&2; exit 2; }
for t in python3 cargo cargo-build-sbf rustup sha256sum realpath cmp; do command -v "$t" >/dev/null || { echo "Missing required tool: $t" >&2; exit 1; }; done
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]]
[[ -s "$N/evidence/prior-paths.txt" ]] || { echo 'The V49A candidate has no evidence/prior-paths.txt.' >&2; exit 1; }
{ read -r P && read -r B && read -r S && read -r T && read -r U && read -r R && read -r G && read -r D && read -r E && read -r F && read -r H && read -r L && read -r M && read -r A; } < "$N/evidence/prior-paths.txt" || { echo 'evidence/prior-paths.txt of the V49A candidate does not list fourteen earlier candidates. No candidate created.' >&2; exit 1; }
P=$(realpath -e "$P"); B=$(realpath -e "$B"); S=$(realpath -e "$S"); T=$(realpath -e "$T"); U=$(realpath -e "$U"); R=$(realpath -e "$R"); G=$(realpath -e "$G"); D=$(realpath -e "$D"); E=$(realpath -e "$E"); F=$(realpath -e "$F"); H=$(realpath -e "$H"); L=$(realpath -e "$L"); M=$(realpath -e "$M"); A=$(realpath -e "$A")
[[ "$(dirname "$P")" == "$W" && "$(basename "$P")" == master-regression-v45-fix1.* && "$(dirname "$B")" == "$W" && "$(basename "$B")" == native-reserve-v46b1.* && "$(dirname "$S")" == "$W" && "$(basename "$S")" == native-reserve-v46b2.* && "$(dirname "$T")" == "$W" && "$(basename "$T")" == signed-settlement-v46b3-fix1.* && "$(dirname "$U")" == "$W" && "$(basename "$U")" == default-ring-proofs-v46c1.* && "$(dirname "$R")" == "$W" && "$(basename "$R")" == default-ring-program-v46c2.* && "$(dirname "$G")" == "$W" && "$(basename "$G")" == signed-lifecycle-v46c3.* && "$(dirname "$D")" == "$W" && "$(basename "$D")" == reserve-checkpoint-v46d1.* && "$(dirname "$E")" == "$W" && "$(basename "$E")" == private-checkpoint-v46d2.* && "$(dirname "$F")" == "$W" && "$(basename "$F")" == private-checkpoint-program-v46d3.* && "$(dirname "$H")" == "$W" && "$(basename "$H")" == signed-recovery-v46d4.* && "$(dirname "$L")" == "$W" && "$(basename "$L")" == live-proofs-v46d5.* && "$(dirname "$M")" == "$W" && "$(basename "$M")" == private-funding-v46e1.* && "$(dirname "$A")" == "$W" && "$(basename "$A")" == launch-profile-v47a-fix1.* ]] || { echo 'evidence/prior-paths.txt of the V49A candidate does not name the fourteen earlier candidates of this workspace. No candidate created.' >&2; exit 1; }
py(){ python3 -I -B "$@"; }
verify(){
  py - "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" "$H" "$L" "$M" "$A" "$N" <<'V49B_BASELINE'
import hashlib,json,re,sys
from pathlib import Path
p,b,s,t,u,r,g,v46d1,v46d2,v46d3,v46d4,v46d5,v46e1,v47a,v49a=map(Path,sys.argv[1:]); sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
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
print('GHOST V49B SEALED V49A, V47A FIX1, V46E1, V46D5, V46D4, V46D3, V46D2, V46D1, V46C3, V46C2, V46C1, V46B3 FIX1, B2, B1 AND V45 BASELINE MATCHED')
V49B_BASELINE
}
verify
# The circuit tool is the xark 0.3.1 binary V46C1 used and every gate since has sealed. Nothing is installed.
XARK="$N/tools/xark"
[[ -f "$XARK" && -x "$XARK" ]] || { echo "The sealed xark binary is missing or not executable: $XARK. No candidate created." >&2; exit 1; }
"$XARK" --version | grep -E '^xark 0\.3\.1([[:space:]]|$)' >/dev/null || { echo "This gate needs xark 0.3.1; $XARK reports: $("$XARK" --version 2>&1 | head -n 1). No candidate created." >&2; exit 1; }
# The local shielded pool prover must already be running on loopback, and it must list the four ring proving keys
# this run needs with the digests the published SDK 0.10.0 pins. This gate neither starts a prover nor downloads a
# key. Whether the key files are in the prover's folder shows when the first ring proof is asked for.
py - <<'V49B_PROVER' || exit 1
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
print('GHOST V49B the prover lists the four ring proving keys with the pinned digests')
V49B_PROVER
C=$(mktemp -d "$W/market-program-v49b.XXXXXX")
trap 'rc=$?; echo "V49B stopped at line $LINENO (exit $rc); candidate preserved: $C" >&2' ERR
printf '\nGHOST V49B candidate: %s\n' "$C"
mkdir -p "$C"/{host/tests,circuit/src,refund/src,program/src,verifier/src,reference,evidence,proofs,export,sbf,tools}
# The build manifests are the ones every gate since V46C2 has used, so that nothing new is fetched: the host test's,
# the relation crate's (both relations are built with it) and the program's, which names one verifier crate.
cp "$N/host/"{Cargo.toml,Cargo.lock} "$C/host/"
# The two relations are the ones V49A sealed: their sources, with their notes, are copied and not written here.
cp "$N/circuit/"{Cargo.toml,Cargo.lock,rust-toolchain.toml} "$C/circuit/"; cp "$N/circuit/src/lib.rs" "$C/circuit/src/"
cp "$N/refund/"{Cargo.toml,Cargo.lock,rust-toolchain.toml} "$C/refund/"; cp "$N/refund/src/lib.rs" "$C/refund/src/"; cp "$N/MARKET-DOOR.md" "$C/"
cp "$R/program/"{Cargo.toml,Cargo.lock} "$C/program/"
# The two verifying keys inside the program are the two keys the circuit tool exported in V49A, byte for byte.
cp "$N/export/t300_open/verifying_key.solana.bin" "$C/verifier/market.verifying_key.solana.bin"; cp "$N/export/t300_refund_buy/verifying_key.solana.bin" "$C/verifier/refund.verifying_key.solana.bin"
cp "$P/"{spp.so,token.so} "$C/"
cp -L "$XARK" "$C/tools/xark"; chmod 700 "$C/tools/xark"; XARK="$C/tools/xark"; "$XARK" --version > "$C/evidence/xark-version.txt"
# The numbers of the sixteen transitions V49A proved, which the baseline above has just held against that gate's
# manifest: the checker of this gate must compute the same ones.
cp "$N/fixtures/economics.txt" "$C/reference/v49a-economics.txt"
printf '%s\n' "$P" "$B" "$S" "$T" "$U" "$R" "$G" "$D" "$E" "$F" "$H" "$L" "$M" "$A" "$N" > "$C/evidence/prior-paths.txt"
cat > "$C/DO_NOT_DEPLOY.txt" <<'NOTICE'
TEST ONLY. Revision 5 of the GHOST program, the ring program with the market door and the refund door for the two relations of V49A, built with two seeded Groth16 verifying keys that anyone can forge, a synthetic platform address and a program id nobody holds a key for. It ran in-process under Mollusk with the pinned shielded pool ELF: three synthetic tokens, three markets, twelve orders, sixteen transitions and two refunds, with synthetic notes of publicly known test keys. The pool keys used to reopen the markets are in fixtures/pool-keys.txt and are derived from fixed labels: they hide nothing; fixtures/*.json are the private witnesses of this test, with every order, address and blinding in the clear, fixtures/roles.txt holds the nullifier secrets of the synthetic wallets, and snapshots/notes.tsv opens every note. The shielded pool proofs were made by the local prover during the run. Mollusk takes signer flags at face value, charges no transaction fee, has no transaction size limit and returns the prior accounts when an instruction fails: this gate shows what the two programs accept and refuse, that the program writes each statement itself and stores each checkpoint as proven, that a market account with a pool key reopens the market, and that whoever is paid finds the note from what a door published. It does not show signatures, sizes or rollback on a ledger, a service that keeps keys and fills orders, a published price, a withdrawal, the shielded pool's registration of a new token or the activation of the ring on a live cluster, nor privacy against anyone who holds a pool key. An order by public deposit is public in its maker and its amount. No independent review has looked at the relations or the program. No validator, real funds, public RPC or deployment. Never reuse these keys or this ELF. Do not upload fixtures, snapshots, proofs, key files or ELF files.
NOTICE
cat > "$C/MARKET-PROGRAM.md" <<'V49B_NOTES'
# V49B: the program that is the ring

TEST ONLY. Synthetic keys and tokens, two seeded verifying keys, an in-process harness. No ledger, no signatures.
Read sections 5, 8 and 9 before quoting this.

This file describes a run that ended with the PASSED line and `evidence/v49b-results.sha256`. The gate writes it
before anything is built: in a candidate of a stopped run it describes what was intended, not what happened.

## 1. What ran

V49A proved two relations and no program. This gate is the program: revision 5 of the GHOST program
(`program/src/lib.rs`), built with the two verifying keys V49A exported, run under Mollusk against the released
shielded pool program. The two relations are unchanged, byte for byte, and so are both keys.

- **The program registers as a ring.** The pool lets a ring authorize every move of the notes that carry its id.
  From here on, a note of GHOST moves only in a pool transaction this program has signed.
- **Three markets on one shielded tree**, one per fee tier, created and opened by their creator, interleaved as
  on a ledger. The numbers are the ones V49A proved, number for number.
- **Twelve orders.** Eight from shielded notes: one small proof, a relayer submits it, nothing in it names its
  maker or the market. Four by a public deposit: no proof at all.
- **Sixteen transitions through the market door and two refunds through the refund door.** Each is one
  application proof (the circuit tool, seeded key) and one pool proof (your prover, made during the run).
- **The service starts from the ledger.** Before every transition it reopens the market from its account and the
  pool key, and it finds every order by scanning with one viewing key. It holds no signing key of any market:
  there is none.
- **Everybody who is paid finds the note alone**: 15 payments opened from what a door published, with the
  secret of the one who was paid, and with no other.
- **172 wrong instructions refused**, each by its error code (section 4).
- **A separate checker** (`check.py`) reads the ledger byte by byte and shares no code with the run (section 7).

## 2. The program

A market is the account at the program address made from the token's mint. That address owns the market's two
reserve notes and every order made out to it. It has no key: its nullifier secret is the public constant zero,
so the only thing that protects its notes is that the pool asks for its signature, and only this program can
give that signature.

**What it lends the ring's signature to.**

| Door | Who may use it | What the program asks |
|---|---|---|
| deposit | anybody | nothing more than the pool does |
| transact | any owner of notes | a rail on which owners authorize their own notes |
| market door | whoever delivers a proof | a proof of the market relation for exactly this transaction and state |
| refund door | whoever delivers a proof | a proof of the refund relation for exactly this transaction |

A market's address signs only behind the last two. There is no operator key, administrator, pause, upgrade
hook, fee switch or fallback path.

**The statement is not taken from whoever delivers it.** This is the difference to V47B. The program writes the
33 fields of a market statement itself:

- from the market's account: the config (market address, mint, ring, fee tier, the creator's and the platform's
  address), the version, the phase, the state hash, the two reserve notes and the key commitment;
- from the pool transaction it is about to sign: the two new reserve notes and the private transaction hash;
- from the instruction: only what is new - the successor state hash, the phase after, the slot window, the
  next key commitment, the encrypted checkpoint and the encrypted result.

Then it verifies the proof against that statement. A proof for another market, another state, another pool
transaction or another window is a proof of another statement, and fails. Nothing has to be compared by hand,
so nothing can be forgotten. After the pool returns, the account holds the successor.

**Beside the proof, the program holds four rules of its own:**

1. The opening (version 0) is taken only from the creator's own wallet. Your decision: the creator alone opens.
2. The clock slot is inside the statement's window, and the window is at most 32 slots.
3. What a market's address signs is on the rail where owners sign, moves nothing public in or out, and carries
   nothing beside its notes.
4. A refund may land from its first slot on; the proof holds the order's last slot below that slot.

**The refund door reads no market and writes none.** It is given a mint, derives the market's address from it,
and signs for that address. A refund does not depend on the market's state, on the pool key or on whoever runs
the market: its maker builds it, and a relayer can deliver it. In this run the first refund also settles on a
copy of the ledger from which the market's account is gone.

**Creating a market.** The mint must be the launch profile's: the classic token program, six decimals, exactly
1,000,000,000 tokens minted, nobody able to freeze. The signer must hold the mint authority, and the program
gives it up in the same instruction: nobody can register a market for somebody else's token, and nobody can
ever mint again. The creator names the fee tier (2%, 3% or 4%), the shielded address her 30% is paid to, the
name (1 to 32 bytes), the symbol (1 to 10 capital letters or digits) and a metadata link (up to 200 bytes). She
also names the state she will open the market from and the two notes she deposits for the market's address:
the whole supply and one lamport. The relation opens a market with exactly those, so none of the supply is
hers. The platform's address is a constant of the build, the same for every market.

**Staging.** A door's payload is the proof (256 bytes) and the pool transaction (up to 1,152 bytes here). It
does not fit one transaction, so it is staged in an account named by its owner and the SHA-256 digest of the
payload. A stage is opened with its first 900 bytes, takes the rest in order, expires within 32 slots and
returns its rent when the door has passed or its owner cancels it. Lamports somebody sent to a stage's address
beforehand do not keep it from opening: its owner pays what is missing and has all of it back at the end.

## 3. A market's life, as the run shows it

1. **Create** (the creator). The market account exists; version 0; the mint authority is gone.
2. **Deposit** (the creator). The whole supply and one lamport become two notes of the market's address.
3. **Open** (the creator, from her own wallet). The two notes become the two reserve notes. She chooses the
   first pool key.
4. **The first move** (the service). It needs the first pool key, which the creator hands over, and it may
   choose the next key freely. From then on the key the creator knows opens nothing: checked for all three
   markets. If a creator keeps her key, she runs her own market. She cannot take anything from it (section 5).
5. **An order.** From shielded notes: one transaction of the maker's own, through the transact door. By public
   deposit: one deposit. Either way the order is a note of the market that commits to the side, the price
   limit, the last slot and the address to pay.
6. **A fill** (the service, through the market door). The order and the two reserve notes in; the two new
   reserve notes and the payment out. The relation holds it to the pool's price, the order's limit and its last
   slot, and to the address the order names.
7. **A claim** (the service, through the market door). The fees owed to the creator or to the platform, as a
   note to the address the market was created with.
8. **A refund** (the maker, through the refund door, any time after the order's last slot).

In this run: a fill lands in the last slot of its window and of its order, and is refused one slot later; an
opening lands in the first slot of its window; a fill is refused one slot before its window; both refunds land
in the first slot they may and are refused one slot earlier; the buy that completes the curve graduates the
market and returns three SOL; two markets are bought to half their supply and sold back to nothing; a stage is
written and acted on in its last slot, and refused one slot later.

## 4. What is refused

172 instructions, each by its code. `snapshots/refusals.tsv` names every one.

| What | Count | By |
|---|---|---|
| a proof that is not for this market, state, pool transaction, window or door | 32 | the program (7435, 7443) |
| what a market's address must not sign: a public transfer, a message, another rail | 13 | the program (7436, 7444) |
| a slot outside the window, or before a refund's first slot | 7 | the program (7434, 7442) |
| an opening not delivered by its creator | 2 | the program (7433) |
| a wrong account, signer, length or market at a door | 16 | the program (7430 to 7432, 7440, 7441) |
| a stage or an allocation: not its owner's, out of order, too long, late | 34 | the program (7420 to 7427) |
| a creation: fee, name, symbol, mint, authority, address, no field element | 29 | the program (7410 to 7416) |
| the entry, the plain doors, and an address of the program that arrives signed | 25 | the program (7400 to 7404) |
| the pool's own proof does not hold for the bytes delivered | 8 | the pool (7008) |
| the pool asks for a signature the plain door does not give | 3 | the pool (7009) |
| a note that is already spent | 3 | the pool (7043) |

Four kinds are worth reading twice:

- **Delivered twice.** A transition that has settled is delivered again with the same proof: the state moved on,
  so the statement the program writes is another one (4 cases).
- **The pool refuses what the program accepts.** A reserve note's encrypted body, or the note a fill pays, is
  not in the statement, so the application proof still verifies; the pool's proof does not, and nothing settles.
- **A refund of an order that was filled.** The refund relation accepts it, because the order's last slot has
  passed. The pool refuses it, because the fill spent the note. One valid proof in this run never settles.
- **An account that only looks like a market.** A copy of a market's bytes under another program, a stage made
  exactly as long as a market, and an address where nothing was created are each refused (7432). The program
  signs for a market only from an account it made itself.

## 5. Who can read what, and who is named

**The public** sees, for every transition: which market moved, its version, the slot window, the phase before
and after, how many notes went in and out, and ciphertext. From the number of notes it can tell an opening, a
claim, a fill and the buy that graduates a market apart; it cannot tell a buy from a sale. It sees no reserve,
price, fee or amount: the checker searches everything the run published for 78 hidden numbers and 86 blindings
and keys, and finds none.

**An order from shielded notes names nobody.** In this run the hidden trader is named by 0 of the 73
instructions, by any of her keys. Her order does not name the market either: the service finds it by trying
its viewing key on every output.

**An order by public deposit is public** in its maker and its amount, as any deposit is. It does not name the
market. A fill that follows a few slots later can be guessed to be its fill.

**The service** (whoever holds a market's pool key and the viewing key its notes are encrypted to) reads
everything of that market: both reserves, both fee ledgers, every order's terms and the address it pays. It
decides which order is filled next. It cannot fill an order beyond its limit or after its last slot, pay
anybody but the address an order names, pay fees to anybody but the two addresses of the market, take
liquidity out, or stop a refund. Those are the relations' rules, and the program holds every proof to the
stored state. It can stop: then orders are refunded after their last slot, and fees wait.

**A trader** opens what she was paid from the door's instruction alone, with the blinding of her own order
note. She does not need the service for that, and nobody else can do it without that blinding.

**The creator and the platform**: their shielded owner hashes are in every market account. A claim is found
with the viewing key of the one it pays.

## 6. What it costs

Sizes are for a transaction of the common format with a compute unit limit and a price per unit; the limit is
1,232 bytes. They are computed by the checker; a signed ledger will show them.

| What | Transactions | Largest | Who pays |
|---|---|---|---|
| an order from shielded notes | 1 | 1,224 bytes | a relayer |
| an order by public deposit | 1 | 705 bytes | its maker |
| a transition (opening, fill or claim) | 3: stage, write, door | 1,232 / 799 / 988 bytes | whoever delivers |
| a refund | 2: stage, door | 1,107 / 559 bytes | a relayer |
| creating a market | 1 | 547 bytes | the creator |

- **Rent.** A market account is 1,008 bytes: 7,906,560 lamports, paid once by the creator. A stage holds between
  6,869,520 and 11,275,200 lamports for a few slots and returns them.
- **The pool's fee** is 5,000 lamports for each ring transaction, as the pool's default tree fees have it.
- **No fee of the program.** The program charges nothing for an order, a fill, a refund or a stage. The trading
  fee is the relation's: 2%, 3% or 4% of the quote side, 30% to the creator and 70% to the platform.
- **Compute units** are in `evidence/gate-status.json` and `snapshots/measures.tsv` for this run. A door
  verifies its own proof and then calls the pool, which verifies its own. Every instruction of the run stayed
  within the 1,400,000 units a transaction may ask for, or the run would have stopped.

A stage that opens with a full chunk fills its transaction to the last byte. A client that wants room, or pays
no price per unit, sends a smaller first chunk.

## 7. The separate check

`check.py` computes the three markets again from the twelve orders in plain integers and holds them against
the numbers V49A proved. Then it reads the 73 instructions from their bytes. For each of the 18 statements it
writes the fields as the program must - from the market account before, the staged pool transaction and the
instruction - and holds them against the statement the circuit tool proved. It decrypts all 16 checkpoints with
the pool keys and accepts each only because it recomputes the state hash and both reserve notes. It opens all
15 payments. It rebuilds every market account byte for byte, the Merkle root after each of the 34 operations,
every stage address and all 52 nullifier records, and follows every lamport and token: at the end, custody
holds exactly what the 18 unspent notes say, and each supply is whole.

It verifies no proof and does not open the notes' encrypted bodies: the circuit tool, the two programs and the
SDK did, and their results are what it recomputes.

## 8. What this run does not show

- **No ledger.** Mollusk takes signer flags at face value, charges no transaction fee, has no transaction size
  limit and no blocks, and hands back the prior accounts when an instruction fails. That a program address
  cannot sign a transaction is the runtime's rule; here it is the program's own check that refuses a market
  flagged as a signer. Signatures, sizes, rollback and timing are for the signed ledger run.
- **No service.** The test plays it: it holds the pool keys and the viewing key in memory. A real one must keep
  them, back them up, quote prices, and choose what to fill.
- **No price is published.** The program publishes ciphertext. A trader learns a price from the service and is
  protected by her own limit, not by seeing the reserves.
- **No withdrawal.** Nobody takes a note out of the pool in this run. V48A measured the rails; a trader's
  withdrawal is her own transaction through the transact door.
- **The pool's side of a launch.** The pool's governance activated the ring, and the test put the pool's vault
  for each token in place. On mainnet both are the pool's decisions (section 9).
- **Seeded keys.** Anyone can forge a proof under either verifying key. The program refuses to run with keys of
  another kind, so this build cannot be mistaken for a release.
- **Rules nothing here can reach.** Some checks of the program repeat what another program guarantees or what
  its own addresses imply: that the mint authority is gone after the token program was asked to remove it
  (7415), that the pool changed no market account (7438), that a stage's header names the owner and the digest
  its address was derived from, that no program account is executable. They stay in the program; no
  instruction of this run fails because of them.
- **No review.** Nobody independent has read the relations or the program.

## 9. What is yours to decide, and what a launch needs from outside

**Decided and built in:** the creator alone opens; anybody trades without holding a key; the creator's 30%
continues after graduation; $PRV stays listed as it is (nothing here touches it); no charge for an order.

**Still yours:**

1. **Who runs the service, and who keeps the pool keys and the viewing key.** One secret per market after the
   first move. If it is lost, that market stops for good: orders are refunded, the reserves stay where they are.
   How it is backed up is part of this decision.
2. **Whether the creator must hand over.** As built, a creator who keeps her first key runs her own market.
   The launchpad's client can make the handover part of opening, so that no creator ever holds a key alone.
3. **Cancelling an order before its last slot.** Not possible as built: a maker chooses a short last slot.
4. **The order of fills.** The service decides it, inside each order's limit. Not constrained as built.
5. **"Taxes".** Read as the three fee tiers. Tell me if you meant something else.

**From Helius, before a launch on their pool:** that the GHOST ring is activated; whether anybody may create
the pool's vault for a new token, or who does it for every launch; and that the ring's settings stay as
registered here (no ring authority, so nobody can pause it).

## 10. What is built next

The service as a program of its own (keys, scanning, quoting, proving, delivering), and the signed ledger run
in which this program, the service and your prover meet under real transaction limits. After that the
launchpad's pages are moved onto it. The independent audit and the ceremony remain open, and neither can be
replaced by a local run.
V49B_NOTES
cat > "$C/verifier/Cargo.toml" <<'V49B_VERIFIER_TOML'
# The verifier crate of the GHOST ring program. Written by the gate, not exported: the circuit tool exports one crate
# for each relation, and the program's pinned manifest names one crate. The two verifying keys are the files the
# circuit tool exported.
[package]
name = "ghost-state-verifier"
version = "0.1.0"
edition = "2024"

# Standalone, as an exported verifier crate is: it resolves no lock of its own when the program is built.
[workspace]

[dependencies]
# The verifier core of the circuit tool that made the keys.
xark-verifier = "=0.3.1"

[lints.rust]
unexpected_cfgs = { level = "warn", check-cfg = [
    'cfg(target_os, values("solana"))',
    'cfg(target_arch, values("bpf"))',
] }
V49B_VERIFIER_TOML
cat > "$C/verifier/src/lib.rs" <<'V49B_VERIFIER_RUST'
//! The two verifying keys of the market door and the one call the circuit tool's own exported crates make with a
//! key. Nothing else: no key is read from an account, and neither key can be exchanged without another build.
//!
//! `market.verifying_key.solana.bin` is the key of the market relation (33 public fields) and
//! `refund.verifying_key.solana.bin` the key of the refund relation (6 public fields), each byte for byte as
//! `xark export` wrote it. Both come from a seeded setup: anyone who knows the seed can forge proofs under them.
//! They are for tests only.
#![cfg_attr(any(target_os = "solana", target_arch = "bpf"), no_std)]

/// Public fields of the market relation and of the refund relation.
pub const MARKET_FIELDS: usize = 33;
pub const REFUND_FIELDS: usize = 6;
/// How both keys were made. A program can refuse to run with a key of another kind.
pub const SETUP: &str = "seeded";
/// A proof on the wire: 256 bytes, then the public fields, 32 little-endian bytes each.
pub const PROOF_BYTES: usize = 256;

pub const MARKET_KEY: &[u8] = include_bytes!("../market.verifying_key.solana.bin");
pub const REFUND_KEY: &[u8] = include_bytes!("../refund.verifying_key.solana.bin");
// A key for N public fields is 448 bytes and N + 1 points of 64 bytes: checked when this crate is compiled.
const _: () = assert!(MARKET_KEY.len() == 448 + (MARKET_FIELDS + 1) * 64);
const _: () = assert!(REFUND_KEY.len() == 448 + (REFUND_FIELDS + 1) * 64);

/// Whether `wire` is a proof of the market relation for exactly the 33 fields that follow it. False for anything
/// else: another length, a point or a field that is not canonical, a pairing that does not hold.
///
/// Never inlined, as in an exported crate: inlined into a caller, the buffers of the pairing check can take that
/// one stack frame past the limit of 4,096 bytes.
#[inline(never)]
pub fn verify_market(wire: &[u8]) -> bool {
    wire.len() == PROOF_BYTES + MARKET_FIELDS * 32
        && xark_verifier::verify_proof_only_strict(MARKET_KEY, wire).unwrap_or(false)
}

/// Whether `wire` is a proof of the refund relation for exactly the 6 fields that follow it.
#[inline(never)]
pub fn verify_refund(wire: &[u8]) -> bool {
    wire.len() == PROOF_BYTES + REFUND_FIELDS * 32
        && xark_verifier::verify_proof_only_strict(REFUND_KEY, wire).unwrap_or(false)
}
V49B_VERIFIER_RUST
cat > "$C/program/src/lib.rs" <<'V49B_PROGRAM_RUST'
//! GHOST V49B: revision 5, the ring. LOCAL TEST BUILD ONLY -- never deploy.
//!
//! This program is a ring of the shielded pool: every note that carries its id moves only in a pool transaction
//! this program has signed with the ring's address. It lends that signature to three things, and each is a door.
//!   - The plain doors. A deposit into the ring, and a transaction in which every owner authorizes her own notes,
//!     by signing or inside the proof. This is how a trader makes an order: a note that a market's address owns and
//!     that commits, in its ring data, to her terms and to the address to pay. The program asks nothing more of
//!     these than the pool does.
//!   - The market door. A market's address owns its two reserve notes and every order made out to it, and it has no
//!     key: its nullifier secret is the public constant zero. It signs only here, for one pool transaction, after
//!     a proof of the market relation of V49A has verified for exactly that transaction and exactly the state this
//!     program stored: the opening, the fill of an order at the pool's price and within the order's limit, or the
//!     payment of the fees owed to the creator or to the platform.
//!   - The refund door. For an order nobody filled by its last slot, a market's address signs the pool transaction
//!     that pays the whole order back to the address the order names, after a proof of the refund relation of
//!     V49A has verified for exactly that transaction. No state of the market is read or written, and no key of
//!     the market or of whoever runs it is involved: the way back is the maker's own.
//! A market's address signs nowhere else. There is no operator key, administrator, pause, upgrade hook, fee switch
//! or fallback path.
//!
//! One market per mint, any number of markets. A market is the account at [b"ghost-v49-market", mint].
//!
//! Who decides what:
//!   - Whoever holds the mint authority of a mint with the whole fixed supply creates its market and gives the
//!     authority up in the same instruction. The creator names the fee tier (2%, 3% or 4%), the shielded address
//!     her 30% of every fee is paid to, the state she will open the market from (its hash and the two notes she
//!     deposits for the market's address: the whole supply and one lamport), and the name, the symbol and the
//!     metadata link of the launch form.
//!   - The platform's shielded address is fixed in this build and is the same for every market.
//!   - The creator alone opens the market (the project owner's decision): the opening is the transition of
//!     version 0, and the door takes it only from the creator's own wallet.
//!   - After the opening the door asks for no signature at all, only for the proof: whoever holds the market's
//!     pool key can make one, and anybody may deliver it. What a proof can do is fixed by the relation.
//!
//! The statement of a market proof is not taken from whoever delivers it. The program writes it: the config, the
//! version, the phase, the state hash, the two reserve notes and the key commitment are the ones in the market's
//! account; the two new reserve notes and the private transaction hash are read from the pool transaction it is
//! about to sign; and only what is new comes with the instruction: the successor state hash, the phase after, the
//! slot window, the next key commitment, the encrypted checkpoint and the encrypted result. After the pool
//! returns, the account holds the successor.
//!
//! Instructions, by first data byte:
//!    1  register       [payer (signer), protocol config, ring address, system, pool program]
//!                      The pool's create_ring_config for this program, with a ring authority of zero.
//!    2  deposit        the pool's ring_deposit: its data from the second byte on, its accounts in its order
//!    3  transact       the pool's ring_transact, likewise, on a rail where owners authorize their own notes
//!    4  create market  [market, creator (signer), mint, token program, system]
//!                      fee in basis points[2] creator's owner hash[32] state hash[32] supply note[32]
//!                      lamport note[32] name length[1] symbol length[1] link length[1] name symbol link
//!    5  stage begin    [owner (signer), stage, system]                 digest[32] expiry slot[8] length[2] bytes[0..=900]
//!    6  stage write    [owner (signer), stage]                         digest[32] offset[2] bytes[1..=900]
//!    7  stage cancel   [owner (signer), stage]                         digest[32]
//!    8  market door    [market, payer (signer), the pool's ring_transact accounts after its payer, stage]
//!                      digest[32] successor[32] phase after[1] first slot[8] last slot[8] next key
//!                      commitment[32] checkpoint[7 x 32] result[4 x 32]
//!    9  refund door    [payer (signer), the pool's ring_transact accounts after its payer, stage]
//!                      digest[32] mint[32] first slot[8] result[32]
//! A door's payload is staged because it does not fit one transaction: the proof (256 bytes), then the pool's
//! ring_transact data. A stage is named by its owner and the SHA-256 digest of its payload, expires within 32
//! slots and returns its rent when the door has passed or its owner cancels it.
//!
//! Program id [84;32], the ring the notes of V49A name. Both verifying keys are seeded test keys that anyone can
//! forge under; the platform's address and every key are synthetic.
// The entrypoint macro tests two cargo features that this crate does not define.
#![allow(unexpected_cfgs)]
#[cfg(not(feature="local-insecure-test-only"))]
compile_error!("TEST ONLY: seeded verifying keys and synthetic keys; never deploy");
use solana_program::{account_info::AccountInfo,clock::Clock,entrypoint::ProgramResult,instruction::{AccountMeta,Instruction},program::invoke_signed,program_error::ProgramError,pubkey::Pubkey,rent::Rent,sysvar::Sysvar};
use ghost_state_verifier::{MARKET_FIELDS,REFUND_FIELDS,PROOF_BYTES,SETUP,verify_market,verify_refund};
use spr_interface::{SHIELDED_POOL_PROGRAM_ID,SPL_TOKEN_PROGRAM_ID,RING_AUTH_PDA_SEED,N_PUBLIC_SLOTS,instruction::{tag,instruction_data::transact::{TransactIxDataRef,CircuitId}}};
solana_program::entrypoint!(process_instruction);

const ID:Pubkey=Pubkey::new_from_array([84;32]);
const POOL:Pubkey=Pubkey::new_from_array(SHIELDED_POOL_PROGRAM_ID);
const SYS:Pubkey=Pubkey::new_from_array([0;32]);
const TOKEN:Pubkey=Pubkey::new_from_array(SPL_TOKEN_PROGRAM_ID);
/// The ring as every note of it carries it: the hash of this program's id, a field element, little-endian. The
/// relations hold every note of a market to it.
const RING_FIELD:[u8;32]=[7,20,219,57,226,118,18,182,37,31,90,192,153,52,201,154,39,39,224,53,209,210,79,152,239,186,77,251,135,159,226,5];
/// The platform's shielded address as a note names its owner: the owner hash, little-endian. 70% of every fee is
/// owed to it. Fixed in the build: a creator cannot name another. In this test build it is the address of a
/// synthetic key anyone can derive.
const PLATFORM:[u8;32]=[168,183,129,229,67,9,52,146,27,133,59,247,83,110,14,128,149,187,252,99,122,38,228,86,241,44,57,76,194,203,174,34];
/// The order of the field the relations compute in, little-endian. A value at or above it is no field element.
const MODULUS:[u8;32]=[1,0,0,240,147,245,225,67,145,112,185,121,72,232,51,40,93,88,129,129,182,69,80,184,41,160,49,225,114,78,100,48];
/// The launch profile's supply, in base units of six decimals. The relation opens a market with exactly this.
const SUPPLY:u64=1_000_000_000_000_000;
const DECIMALS:u8=6;
const TIERS:[u64;3]=[200,300,400];
const POOL_SEED:&[u8]=b"ghost-v49-market";
const ST_SEED:&[u8]=b"ghost-v49-stage";
/// Market: magic | config, the 8 fields every statement of this market carries (market address, mint, ring, fee,
/// creator, platform) | version | phase | state hash | reserve notes, 2 fields | commitment of the pool key that
/// opens this state | nonce | ciphertext, 7 fields | slot of the last transition | slots of creation, opening and
/// graduation | bump | lengths of name, symbol and link | creator's wallet | mint | name | symbol | link.
/// Key commitment, nonce and ciphertext are the private checkpoint: fields 21, 19 and 22..28 of the statement.
const PM:&[u8;8]=b"GHOSTMK5";
const PLEN:usize=1008;
const P_CONFIG:usize=8;
const P_VERSION:usize=264;
const P_PHASE:usize=272;
const P_STATE:usize=280;
const P_ANCHORS:usize=312;
const P_KEY:usize=376;
const P_NONCE:usize=408;
const P_CIPHER:usize=440;
const P_SLOT:usize=664;
const P_CREATED:usize=672;
const P_OPENED:usize=680;
const P_GRADUATED:usize=688;
const P_BUMP:usize=696;
const P_LENGTHS:usize=697;
const P_CREATOR:usize=700;
const P_MINT:usize=732;
const P_NAME:usize=764;
const P_SYMBOL:usize=796;
const P_LINK:usize=806;
const NAME_MAX:usize=32;
const SYMBOL_MAX:usize=10;
const LINK_MAX:usize=200;
/// The statement of the market relation, 33 fields of 32 little-endian bytes after the proof: config 0..7, prior 8,
/// successor 9, phase 10..11, version 12, slot window 13..14, prior reserve notes 15..16, new reserve notes 17..18,
/// private transaction hash 19, prior and next key commitment 20..21, checkpoint 22..28, result 29..32.
const WIRE:usize=PROOF_BYTES+MARKET_FIELDS*32;
/// The statement of the refund relation, 6 fields: market address 0..1, ring 2, first slot 3, private transaction
/// hash 4, result 5.
const REFUND_WIRE:usize=PROOF_BYTES+REFUND_FIELDS*32;
/// What comes with a market door instruction after the digest: successor, phase after, first slot, last slot,
/// next key commitment, checkpoint, result.
const FRESH:usize=32+1+8+8+32+7*32+4*32;
/// Stage: magic | owner | digest | expiry slot | written | length, then the payload.
const ST_MAGIC:&[u8;8]=b"GHOSTST5";
const ST_HEADER:usize=84;
const ST_MAX:usize=2048;
const ST_CHUNK:usize=900;

fn err(n:u32)->ProgramError{ProgramError::Custom(n)}
fn wfield(w:&[u8],i:usize)->&[u8]{&w[PROOF_BYTES+i*32..PROOF_BYTES+(i+1)*32]}
/// A number as a field element on the wire.
fn fe(n:u64)->[u8;32]{let mut b=[0;32];b[..8].copy_from_slice(&n.to_le_bytes());b}
/// A field element of the pool's instruction data, big-endian there, as the wire carries it.
fn le(x:&[u8;32])->[u8;32]{let mut b=*x;b.reverse();b}
/// A 32-byte key as the two 16-byte limbs a statement carries it in.
fn limbs(key:&[u8;32])->[u8;64]{let mut out=[0;64];out[..16].copy_from_slice(&key[..16]);out[32..48].copy_from_slice(&key[16..]);out}
fn num(x:&[u8])->u64{u64::from_le_bytes(x.try_into().unwrap())}
/// Whether 32 little-endian bytes are a field element: a number below the field's order.
fn canonical(x:&[u8])->bool{
    for i in (0..32).rev(){if x[i]!=MODULUS[i]{return x[i]<MODULUS[i]}}false
}
fn auth_actor(a:&AccountInfo)->bool{a.is_signer&&a.is_writable&&!a.executable&&a.owner==&SYS&&a.data_len()==0}
/// Text as the launch form takes it: valid UTF-8 without control characters.
fn text(b:&[u8])->bool{core::str::from_utf8(b).is_ok_and(|s|!s.chars().any(char::is_control))}
/// A symbol as the launch form takes it: capital letters and digits.
fn ticker(b:&[u8])->bool{b.iter().all(|c|c.is_ascii_uppercase()||c.is_ascii_digit())}
/// Turns an empty system account at a program address into a zeroed account of `size` bytes owned by this program.
/// The payer tops it up to rent exemption; the address signs only its own allocation and assignment.
#[inline(never)]
fn alloc_raw<'a>(pid:&Pubkey,payer:&AccountInfo<'a>,target:&AccountInfo<'a>,system:&AccountInfo<'a>,size:usize,seeds:&[&[u8]])->ProgramResult{
    if !auth_actor(payer)||!target.is_writable||target.is_signer||target.executable||target.owner!=&SYS||target.data_len()!=0||target.key==payer.key||system.key!=&SYS||!system.executable{return Err(err(7426))}
    let before=target.lamports();let topup=Rent::get()?.minimum_balance(size).saturating_sub(before);if payer.lamports()<topup{return Err(err(7427))}
    if topup>0{let mut data=2u32.to_le_bytes().to_vec();data.extend_from_slice(&topup.to_le_bytes());let ix=Instruction{program_id:SYS,accounts:vec![AccountMeta::new(*payer.key,true),AccountMeta::new(*target.key,false)],data};invoke_signed(&ix,&[payer.clone(),target.clone(),system.clone()],&[])?;}
    let mut data=8u32.to_le_bytes().to_vec();data.extend_from_slice(&(size as u64).to_le_bytes());let ix=Instruction{program_id:SYS,accounts:vec![AccountMeta::new(*target.key,true)],data};invoke_signed(&ix,&[target.clone(),system.clone()],&[seeds])?;
    let mut data=1u32.to_le_bytes().to_vec();data.extend_from_slice(pid.as_ref());let ix=Instruction{program_id:SYS,accounts:vec![AccountMeta::new(*target.key,true)],data};invoke_signed(&ix,&[target.clone(),system.clone()],&[seeds])?;
    if target.owner!=pid||target.data_len()!=size||target.lamports()!=before.checked_add(topup).ok_or_else(||err(7427))?||target.try_borrow_data()?.iter().any(|v|*v!=0){return Err(err(7426))}Ok(())
}
/// Closes a stage and returns all its lamports to its owner.
#[inline(never)]
fn close(owner:&AccountInfo,target:&AccountInfo)->ProgramResult{
    let amount=target.lamports();let total=owner.lamports().checked_add(amount).ok_or_else(||err(7427))?;
    target.try_borrow_mut_data()?.fill(0);target.resize(0)?;**owner.try_borrow_mut_lamports()?=total;**target.try_borrow_mut_lamports()?=0;target.assign(&SYS);
    solana_program::msg!("GHOST_V49_RENT_RETURNED {}",amount);Ok(())
}

/// Calls the pool with `metas_from` in their order, raising the ring's address to a signer and, when a door has
/// opened for it, one market's address too: `market` is its mint, its bump and the address. Every other signer
/// flag is passed on as it came. An address of this program signs only when this program says so, so none may
/// arrive as a signer: not the ring's, not the market's, and no account this program owns.
#[inline(never)]
fn call_pool(pid:&Pubkey,metas_from:&[AccountInfo],infos:&[AccountInfo],data:Vec<u8>,market:Option<(&[u8],u8,&Pubkey)>)->ProgramResult{
    let (ring,rb)=Pubkey::find_program_address(&[RING_AUTH_PDA_SEED],pid);let door=|k:&Pubkey|market.is_some_and(|m|k==m.2);
    if !infos.iter().any(|a|a.key==&POOL&&a.executable)||metas_from.iter().filter(|a|a.key==&ring).count()!=1||metas_from.iter().any(|a|a.key==pid){return Err(err(7402))}
    if metas_from.iter().any(|a|a.is_signer&&(a.owner==pid||a.key==&ring||door(a.key))){return Err(err(7402))}
    // The market's address is passed as the pool's builder names an owner: a signer that is not written to.
    let metas=metas_from.iter().map(|a|{if door(a.key){AccountMeta::new_readonly(*a.key,true)}else{let signer=a.is_signer||a.key==&ring;if a.is_writable{AccountMeta::new(*a.key,signer)}else{AccountMeta::new_readonly(*a.key,signer)}}}).collect();
    let ix=Instruction{program_id:POOL,accounts:metas,data};let rb=[rb];
    match market{
        Some((mint,mb,_))=>{let mb=[mb];invoke_signed(&ix,infos,&[&[RING_AUTH_PDA_SEED,&rb],&[POOL_SEED,mint,&mb]])}
        None=>invoke_signed(&ix,infos,&[&[RING_AUTH_PDA_SEED,&rb]])
    }
}
/// The plain transact door: a pool transaction in which every owner authorizes her own notes, by signing or inside
/// the proof. The ring's signature is lent to these two rails and to no other: not to a rail that moves notes
/// without their owner, and not to one this program has not been measured with.
#[inline(never)]
fn plain_transact(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if data.len()<2||data[1]!=tag::RING_TRANSACT{return Err(err(7403))}
    let rail={let tx=TransactIxDataRef::from_bytes(&data[2..]).map_err(|_|err(7404))?;matches!(tx.circuit,CircuitId::ConfidentialRingEddsa(..)|CircuitId::AnonymousRingEddsa(..))};
    if !rail{return Err(err(7404))}
    call_pool(pid,accounts,accounts,data[1..].to_vec(),None)
}
/// What the pool's ring_transact data must be for a door to let a market's address sign it: the rail on which
/// owners sign, nothing public moving in or out, and nothing attached beside the notes.
fn signable(bytes:&[u8],code:u32)->Result<TransactIxDataRef<'_>,ProgramError>{
    let tx=TransactIxDataRef::from_bytes(bytes).map_err(|_|err(code))?;
    let rail=matches!(tx.circuit,CircuitId::ConfidentialRingEddsa(_,_,n) if usize::from(n)==N_PUBLIC_SLOTS as usize);
    if !rail||!tx.interface_transfers.is_empty()||!tx.messages.is_empty()||tx.data_hash.is_some()||tx.ring_data_hash.is_some(){return Err(err(code))}
    Ok(tx)
}

/// The mint of a launch: the classic token program's, initialized, six decimals, the whole supply minted, nobody
/// able to freeze an account. Returns the mint authority, if there still is one.
fn launch_mint(mint:&AccountInfo)->Result<Option<[u8;32]>,ProgramError>{
    if mint.owner!=&TOKEN||mint.executable{return Err(err(7412))}
    let m=mint.try_borrow_data()?;
    if m.len()!=82||m[45]!=1||m[44]!=DECIMALS||num(&m[36..44])!=SUPPLY||m[46..50]!=[0;4]{return Err(err(7412))}
    match u32::from_le_bytes(m[..4].try_into().unwrap()){0=>Ok(None),1=>Ok(Some(m[4..36].try_into().unwrap())),_=>Err(err(7412))}
}
/// Creates the market of a mint. The signer must hold the mint authority, and it is given up here: the supply is
/// final from this instruction on, and the market's creator is the one who could have minted. The creator names
/// the state the market will be opened from: its hash, and the commitments of the two notes she deposits for the
/// market's address. Nothing here checks them; a market whose opening state is not what its creator can prove is
/// a market nobody can open, and the supply that was to enter it stays where it is.
#[inline(never)]
fn create_market(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    const FIXED:usize=1+2+4*32+3;
    if accounts.len()!=5||data.len()<FIXED{return Err(err(7410))}
    let market=&accounts[0];let creator=&accounts[1];let mint=&accounts[2];let token=&accounts[3];let system=&accounts[4];
    let bps=u64::from(u16::from_le_bytes(data[1..3].try_into().unwrap()));let (nl,sl,ll)=(usize::from(data[131]),usize::from(data[132]),usize::from(data[133]));
    if !TIERS.contains(&bps)||nl==0||nl>NAME_MAX||sl==0||sl>SYMBOL_MAX||ll>LINK_MAX||data.len()!=FIXED+nl+sl+ll||!text(&data[FIXED..FIXED+nl])||!ticker(&data[FIXED+nl..FIXED+nl+sl])||!text(&data[FIXED+nl+sl..]){return Err(err(7410))}
    // The creator's owner hash, the state hash and the two note commitments are field elements, or no proof could
    // ever name them.
    if data[3..131].chunks(32).any(|x|!canonical(x)){return Err(err(7416))}
    if !auth_actor(creator)||token.key!=&TOKEN||!token.executable||!mint.is_writable||mint.key==creator.key||system.key!=&SYS||!system.executable{return Err(err(7411))}
    let (key,bump)=Pubkey::find_program_address(&[POOL_SEED,mint.key.as_ref()],pid);
    if *market.key!=key||market.is_signer||market.executable||market.owner!=&SYS||market.data_len()!=0{return Err(err(7414))}
    // The mint as it must be, with the creator still able to mint. That ability ends in the next line.
    if launch_mint(mint)?!=Some(creator.key.to_bytes()){return Err(err(7413))}
    let ix=Instruction{program_id:TOKEN,accounts:vec![AccountMeta::new(*mint.key,false),AccountMeta::new_readonly(*creator.key,true)],data:vec![6,0,0]};
    invoke_signed(&ix,&[mint.clone(),creator.clone(),token.clone()],&[])?;
    if launch_mint(mint)?.is_some(){return Err(err(7415))}
    let bb=[bump];alloc_raw(pid,creator,market,system,PLEN,&[POOL_SEED,mint.key.as_ref(),&bb])?;
    let now=Clock::get()?.slot;let mut p=market.try_borrow_mut_data()?;
    p[..8].copy_from_slice(PM);
    p[P_CONFIG..P_CONFIG+64].copy_from_slice(&limbs(&market.key.to_bytes()));p[P_CONFIG+64..P_CONFIG+128].copy_from_slice(&limbs(&mint.key.to_bytes()));p[P_CONFIG+128..P_CONFIG+160].copy_from_slice(&RING_FIELD);
    p[P_CONFIG+160..P_CONFIG+168].copy_from_slice(&bps.to_le_bytes());p[P_CONFIG+192..P_CONFIG+224].copy_from_slice(&data[3..35]);p[P_CONFIG+224..P_CONFIG+256].copy_from_slice(&PLATFORM);
    p[P_STATE..P_ANCHORS].copy_from_slice(&data[35..67]);p[P_ANCHORS..P_KEY].copy_from_slice(&data[67..131]);
    p[P_CREATED..P_CREATED+8].copy_from_slice(&now.to_le_bytes());p[P_BUMP]=bump;p[P_LENGTHS..P_LENGTHS+3].copy_from_slice(&data[131..134]);
    p[P_CREATOR..P_CREATOR+32].copy_from_slice(creator.key.as_ref());p[P_MINT..P_MINT+32].copy_from_slice(mint.key.as_ref());
    p[P_NAME..P_NAME+nl].copy_from_slice(&data[FIXED..FIXED+nl]);p[P_SYMBOL..P_SYMBOL+sl].copy_from_slice(&data[FIXED+nl..FIXED+nl+sl]);p[P_LINK..P_LINK+ll].copy_from_slice(&data[FIXED+nl+sl..]);
    solana_program::msg!("GHOST_V49_MARKET_CREATED fee_bps={}",bps);Ok(())
}

fn stage_identity(pid:&Pubkey,owner:&AccountInfo,stage:&AccountInfo,digest:&[u8])->Result<u8,ProgramError>{
    if !auth_actor(owner)||!stage.is_writable||stage.is_signer||stage.executable||stage.key==owner.key||digest.len()!=32{return Err(err(7420))}
    let (key,b)=Pubkey::find_program_address(&[ST_SEED,owner.key.as_ref(),digest],pid);if *stage.key!=key{return Err(err(7420))}Ok(b)
}
fn stage_len(s:&[u8])->usize{u16::from_le_bytes(s[82..84].try_into().unwrap()) as usize}
fn stage_written(s:&[u8])->usize{u16::from_le_bytes(s[80..82].try_into().unwrap()) as usize}
fn stage_header(pid:&Pubkey,owner:&AccountInfo,stage:&AccountInfo,digest:&[u8],s:&[u8])->ProgramResult{
    if stage.owner!=pid||s.len()<=ST_HEADER||&s[..8]!=ST_MAGIC||&s[8..40]!=owner.key.as_ref()||&s[40..72]!=digest||s.len()!=ST_HEADER+stage_len(s){return Err(err(7421))}Ok(())
}
/// Opens a stage for one payload, named by its owner and the payload's SHA-256 digest. It expires within 32 slots.
/// The first bytes of the payload may come with it.
#[inline(never)]
fn stage_begin(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if accounts.len()!=3||data.len()<43||data.len()>43+ST_CHUNK{return Err(err(7422))}let owner=&accounts[0];let stage=&accounts[1];let system=&accounts[2];let digest=&data[1..33];let first=&data[43..];
    let b=stage_identity(pid,owner,stage,digest)?;let expiry=num(&data[33..41]);let now=Clock::get()?.slot;let len=u16::from_le_bytes(data[41..43].try_into().unwrap()) as usize;
    if expiry<=now||expiry-now>32||len<=PROOF_BYTES||len>ST_MAX||first.len()>len{return Err(err(7422))}
    let bb=[b];alloc_raw(pid,owner,stage,system,ST_HEADER+len,&[ST_SEED,owner.key.as_ref(),digest,&bb])?;
    let mut s=stage.try_borrow_mut_data()?;s[..8].copy_from_slice(ST_MAGIC);s[8..40].copy_from_slice(owner.key.as_ref());s[40..72].copy_from_slice(digest);s[72..80].copy_from_slice(&expiry.to_le_bytes());
    s[80..82].copy_from_slice(&(first.len() as u16).to_le_bytes());s[82..84].copy_from_slice(&(len as u16).to_le_bytes());s[ST_HEADER..ST_HEADER+first.len()].copy_from_slice(first);Ok(())
}
/// Appends the next chunk in order (6), or cancels the stage and returns its rent to its owner (7).
#[inline(never)]
fn stage_write(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if accounts.len()!=2||data.len()<33{return Err(err(7422))}let owner=&accounts[0];let stage=&accounts[1];let digest=&data[1..33];stage_identity(pid,owner,stage,digest)?;
    let mut s=stage.try_borrow_mut_data()?;stage_header(pid,owner,stage,digest,&s)?;
    if data[0]==7{if data.len()!=33{return Err(err(7422))}drop(s);return close(owner,stage)}
    if data.len()<=35||data.len()>35+ST_CHUNK||Clock::get()?.slot>num(&s[72..80]){return Err(err(7423))}
    let offset=u16::from_le_bytes(data[33..35].try_into().unwrap()) as usize;let end=offset+data.len()-35;
    if offset!=stage_written(&s)||end>stage_len(&s){return Err(err(7423))}
    s[ST_HEADER+offset..ST_HEADER+end].copy_from_slice(&data[35..]);s[80..82].copy_from_slice(&(end as u16).to_le_bytes());Ok(())
}
/// The payload of a stage a door is asked to act on: the stage is its owner's, complete, unexpired, and its
/// SHA-256 digest is the stage's name.
#[inline(never)]
fn staged(pid:&Pubkey,owner:&AccountInfo,stage:&AccountInfo,digest:&[u8])->Result<Vec<u8>,ProgramError>{
    stage_identity(pid,owner,stage,digest)?;let s=stage.try_borrow_data()?;stage_header(pid,owner,stage,digest,&s)?;
    if Clock::get()?.slot>num(&s[72..80])||stage_written(&s)!=stage_len(&s){return Err(err(7424))}
    let d=&s[ST_HEADER..];if solana_program::hash::hash(d).to_bytes().as_slice()!=digest{return Err(err(7425))}Ok(d.to_vec())
}

/// The market door, steps 1 to 7.
#[inline(never)]
fn market_door(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if data.len()!=33+FRESH||accounts.len()<8{return Err(err(7430))}
    let last=accounts.len()-1;let market=&accounts[0];let payer=&accounts[1];let stage=&accounts[last];let digest=&data[1..33];let d=&data[33..];
    // 1. The market is an account of this program at the address of its mint, and it does not arrive as a signer.
    //    Whoever delivers pays, and owns the stage.
    if !auth_actor(payer)||!market.is_writable||market.is_signer||market.executable||market.key==payer.key||accounts[..last].iter().any(|a|a.key==stage.key){return Err(err(7431))}
    if market.owner!=pid||market.data_len()!=PLEN{return Err(err(7432))}
    let (version,phase,bump,mint,before)={
        let p=market.try_borrow_data()?;if &p[..8]!=PM{return Err(err(7432))}
        // 2. The opening is the transition of version 0, and it is the creator's: nobody else's wallet delivers it.
        if num(&p[P_VERSION..P_PHASE])==0&&&p[P_CREATOR..P_MINT]!=payer.key.as_ref(){return Err(err(7433))}
        let mut mint=[0u8;32];mint.copy_from_slice(&p[P_MINT..P_NAME]);
        (num(&p[P_VERSION..P_PHASE]),num(&p[P_PHASE..P_STATE]),p[P_BUMP],mint,solana_program::hash::hash(&p[..]).to_bytes())
    };
    // 3. The phase after is curve or pool, and the clock slot is inside the window, at most 32 slots wide.
    let phase_after=u64::from(d[32]);let first=num(&d[33..41]);let end=num(&d[41..49]);let now=Clock::get()?.slot;
    if phase_after>1||now<first||now>end||end.checked_sub(first).is_none_or(|n|n>32){return Err(err(7434))}
    // 4. The payload: the proof, then the pool transaction the market's address is asked to sign. That transaction
    //    is on the rail where owners sign, moves nothing public and carries nothing beside its notes.
    let payload=staged(pid,payer,stage,digest)?;
    let (ix_data,w)={
        let tx=signable(&payload[PROOF_BYTES..],7436)?;if tx.outputs.len()<2{return Err(err(7436))}
        // 5. The statement, written here: what the account holds, what the pool transaction is, and what is new.
        let mut w=Vec::with_capacity(WIRE);let p=market.try_borrow_data()?;
        w.extend_from_slice(&payload[..PROOF_BYTES]);w.extend_from_slice(&p[P_CONFIG..P_VERSION]);w.extend_from_slice(&p[P_STATE..P_ANCHORS]);w.extend_from_slice(&d[..32]);
        w.extend_from_slice(&fe(phase));w.extend_from_slice(&fe(phase_after));w.extend_from_slice(&fe(version));w.extend_from_slice(&fe(first));w.extend_from_slice(&fe(end));
        w.extend_from_slice(&p[P_ANCHORS..P_KEY]);w.extend_from_slice(&le(tx.outputs[0].utxo_hash));w.extend_from_slice(&le(tx.outputs[1].utxo_hash));w.extend_from_slice(&le(tx.private_tx_hash));
        w.extend_from_slice(&p[P_KEY..P_NONCE]);w.extend_from_slice(&d[49..]);
        let mut ix_data=Vec::with_capacity(payload.len()-PROOF_BYTES+1);ix_data.push(tag::RING_TRANSACT);ix_data.extend_from_slice(&payload[PROOF_BYTES..]);(ix_data,w)
    };
    if w.len()!=WIRE||!verify_market(&w){return Err(err(7435))}
    solana_program::msg!("GHOST_V49_MARKET_PROOF_ACCEPTED");
    // 6. The pool, with the ring's signature and this market's.
    solana_program::msg!("GHOST_V49_CPI_ENTER");
    call_pool(pid,&accounts[1..last],&accounts[1..last],ix_data,Some((&mint,bump,market.key)))?;
    solana_program::msg!("GHOST_V49_CPI_RETURNED");
    // 7. Only now: version + 1, the phase, the state hash, the new reserve notes, the checkpoint as proven, the slot.
    {
        let next_version=version.checked_add(1).ok_or_else(||err(7434))?;
        let mut p=market.try_borrow_mut_data()?;if p.len()!=PLEN||solana_program::hash::hash(&p[..]).to_bytes()!=before{return Err(err(7438))}
        p[P_VERSION..P_PHASE].copy_from_slice(&next_version.to_le_bytes());p[P_PHASE..P_STATE].copy_from_slice(&phase_after.to_le_bytes());p[P_STATE..P_ANCHORS].copy_from_slice(wfield(&w,9));
        p[P_ANCHORS..P_ANCHORS+32].copy_from_slice(wfield(&w,17));p[P_ANCHORS+32..P_KEY].copy_from_slice(wfield(&w,18));p[P_KEY..P_NONCE].copy_from_slice(wfield(&w,21));p[P_NONCE..P_CIPHER].copy_from_slice(wfield(&w,19));
        p[P_CIPHER..P_SLOT].copy_from_slice(&w[PROOF_BYTES+22*32..PROOF_BYTES+29*32]);p[P_SLOT..P_CREATED].copy_from_slice(&now.to_le_bytes());
        if version==0{p[P_OPENED..P_GRADUATED].copy_from_slice(&now.to_le_bytes());}
        if phase_after!=phase{p[P_GRADUATED..P_BUMP].copy_from_slice(&now.to_le_bytes());solana_program::msg!("GHOST_V49_GRADUATED");}
        solana_program::msg!("GHOST_V49_STATE_WRITTEN version={} phase={}",next_version,phase_after);
    }
    close(payer,stage)
}

/// The refund door. It reads no market and writes none: the address it signs for is the program address of the
/// mint it is given, whether or not a market was ever created there.
#[inline(never)]
fn refund_door(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if data.len()!=105||accounts.len()<7{return Err(err(7440))}
    let last=accounts.len()-1;let payer=&accounts[0];let stage=&accounts[last];let digest=&data[1..33];let mint=&data[33..65];let first=num(&data[65..73]);
    if !auth_actor(payer)||accounts[..last].iter().any(|a|a.key==stage.key){return Err(err(7441))}
    // 1. The refund may land from its first slot on. The proof holds the order's last slot below it.
    if Clock::get()?.slot<first{return Err(err(7442))}
    let (address,bump)=Pubkey::find_program_address(&[POOL_SEED,mint],pid);
    // 2. The payload: the proof, then the pool transaction, which is on the rail where owners sign, moves nothing
    //    public and carries nothing beside its notes.
    let payload=staged(pid,payer,stage,digest)?;
    let (ix_data,w)={
        let tx=signable(&payload[PROOF_BYTES..],7444)?;
        // 3. The statement, written here: the address this program would sign for, its own ring, the first slot, the
        //    pool transaction, and the encrypted result.
        let mut w=Vec::with_capacity(REFUND_WIRE);
        w.extend_from_slice(&payload[..PROOF_BYTES]);w.extend_from_slice(&limbs(&address.to_bytes()));w.extend_from_slice(&RING_FIELD);w.extend_from_slice(&fe(first));w.extend_from_slice(&le(tx.private_tx_hash));w.extend_from_slice(&data[73..]);
        let mut ix_data=Vec::with_capacity(payload.len()-PROOF_BYTES+1);ix_data.push(tag::RING_TRANSACT);ix_data.extend_from_slice(&payload[PROOF_BYTES..]);(ix_data,w)
    };
    if w.len()!=REFUND_WIRE||!verify_refund(&w){return Err(err(7443))}
    solana_program::msg!("GHOST_V49_REFUND_PROOF_ACCEPTED");
    // 4. The pool, with the ring's signature and that address's.
    call_pool(pid,&accounts[..last],&accounts[..last],ix_data,Some((mint,bump,&address)))?;
    solana_program::msg!("GHOST_V49_REFUND_SETTLED");
    close(payer,stage)
}

pub fn process_instruction(pid:&Pubkey,accounts:&[AccountInfo],data:&[u8])->ProgramResult{
    if *pid!=ID||SETUP!="seeded"||MARKET_FIELDS!=33||REFUND_FIELDS!=6||data.is_empty(){return Err(err(7400))}
    match data[0]{
        1=>{
            if data.len()!=1||accounts.len()!=5||!accounts[0].is_signer||accounts[3].key!=&SYS{return Err(err(7401))}
            // create_ring_config: this program's id, then the ring authority. Zero: no key can pause the ring.
            let mut d=vec![tag::CREATE_RING_CONFIG];d.extend_from_slice(pid.as_ref());d.extend_from_slice(&[0;32]);
            call_pool(pid,&accounts[..4],accounts,d,None)?;solana_program::msg!("GHOST_V49_RING_REGISTERED");Ok(())
        }
        2=>{if data.len()<2||data[1]!=tag::RING_DEPOSIT{return Err(err(7403))}call_pool(pid,accounts,accounts,data[1..].to_vec(),None)}
        3=>plain_transact(pid,accounts,data),
        4=>create_market(pid,accounts,data),
        5=>stage_begin(pid,accounts,data),
        6|7=>stage_write(pid,accounts,data),
        8=>market_door(pid,accounts,data),
        9=>refund_door(pid,accounts,data),
        _=>Err(err(7400)),
    }
}
V49B_PROGRAM_RUST
cat > "$C/host/tests/market_ring.rs" <<'V49B_HOST_RUST'
//! V49B: the GHOST ring program with its market door and its refund door, under Mollusk with the released shielded
//! pool program. Synthetic keys and assets; never deploy.
//!   plan: three markets, one per fee tier, interleaved on one shielded tree, with the orders, the transitions and
//!         the refunds V49A proved, as a ledger would see them: a hidden trader makes her orders from shielded notes,
//!         a public wallet makes his buy orders by deposit and his sell orders from what the market paid him. Every
//!         note, every SDK transaction and every relation witness is fixed here, before any proof exists; every
//!         transition is held against the stated rules of the launch profile and accepted by the relation run
//!         natively. The witnesses are exported for the circuit tool.
//!   run:  the same plan under Mollusk, step by step. The program is registered as a ring; each market is created by
//!         its creator and opened by her alone; the service, which holds nothing but a market's pool key and a
//!         viewing key, reopens the market from its account, finds each order on the ledger, and delivers one
//!         application proof and one shielded pool proof per transition through the market door; the traders find
//!         what they were paid from what the door published and their own order note; two orders nobody fills are
//!         paid back through the refund door by a transaction their maker builds. Beside the ledger, every wrong
//!         instruction this gate knows is refused, each by its error code.
//! Limits of this harness: Mollusk takes signer flags at face value, charges no transaction fee, has no transaction
//! size limit and hands back the prior accounts when an instruction fails. The pool's protocol config and its token
//! vaults are put in place by the test.
#![allow(dead_code)]
use ghost_amm_note_binding::{MarketTransitionInputs,state_hash,order_hash,movement_anchors,key_commitment,next_pool_key,checkpoint_pad,result_pad,
    SUPPLY,START_VALUATION,GRADUATION_VALUATION,STEEPNESS,GRADUATION_QUOTE,CREATOR_SHARE,DUST,PRICE_UNIT,ORDER_DOMAIN,CURVE,POOL,OPEN,BUY,SELL,CLAIM_PLATFORM,CLAIM_CREATOR};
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
use std::{collections::HashSet,fmt::Write as _,fs,path::{Path,PathBuf}};
use mollusk_svm::{Mollusk,program::{loader_keys::{LOADER_V2,LOADER_V3},create_program_account_loader_v2,create_program_account_loader_v3,keyed_account_for_system_program}};
use solana_account::Account;
use solana_instruction::{AccountMeta,Instruction};
use solana_pubkey::Pubkey;
use spr_client::{MerkleContext,MerkleProof,NonInclusionProof,ProverClient,Prover,ProverExt,SpendProof,ProofAuthority,TransferInput,ClientError,STATE_TREE_HEIGHT,NULLIFIER_TREE_HEIGHT,
    attach_input_proofs,input_utxos_from_nullifiers,AnonymousRingEddsaProver,AnonymousRingEddsaProofResult,RingTransferProver,RingTransferProofResult,ProofCompressed,Shape,prover::transact::anonymous_ring_eddsa::anonymous_signer_pk_hashes};
use spr_interface::{SHIELDED_POOL_PROGRAM_ID,N_PUBLIC_SLOTS,pda,verifying_keys::{AnonymousRingEddsaProofData,Bsb22Commitment,CacheAccess},instruction::{tag,EncryptedRingDepositData,InterfaceTransfer,MessageData,instruction_data::transact::{CircuitId,OwnerTag,TransactIxData,TransactProof}},
    state::{default_tree_fees,discriminator::{TREE_ACCOUNT_DISCRIMINATOR,PROTOCOL_CONFIG,RING_CONFIG},nullifier_tree_params,tree_account_size,ProtocolConfig,RingConfig,STATE_HEIGHT}};
use spr_instruction::instruction::{DepositAsset,DepositSplAccounts,RingAssetDeposit,RingDeposit,RingTransact};
use spr_merkle_tree::{indexed::IndexedMerkleTree,MerkleTree};
use spr_tree::TreeAccount;
use num_bigint::BigUint;

/// The GHOST program's id, a byte pattern nobody holds a key for. It is the ring's id inside every note, and a
/// market's address is a program address of it.
const RING:[u8;32]=[84;32];
const POOL_SEED:&[u8]=b"ghost-v49-market";
const ST_SEED:&[u8]=b"ghost-v49-stage";
/// When the shielded pool transactions of this gate expire (a Unix time; not an order's last slot), and the time on
/// the simulated clock.
const EXPIRY:u64=1_900_000_000;
const NOW:i64=1_800_000_000;
/// The three markets of this gate: (label, fee in basis points, base mint, name, symbol, metadata link). The mints
/// are synthetic addresses.
const MARKETS:[(&str,u64,[u8;32],&str,&str,&str);3]=[("t300",300,[71;32],"Ghost Three","GHTHREE","https://example.invalid/ghost-three.json"),
    ("t200",200,[72;32],"Ghost Two","GHTWO","https://example.invalid/ghost-two.json"),("t400",400,[73;32],"Ghost Four","GH400","")];
/// Who there is, each a synthetic key anyone can derive: the creator of the three tokens and the platform, whose
/// shielded addresses the fees are paid to; alice, who trades from shielded notes and is never named; bob, who buys
/// from a public wallet; the service, whose viewing key a market's address carries, who holds the pool keys after
/// the first move and pays for the market's transactions; a relayer who pays for other people's transactions; a
/// public wallet that funds alice's first note; the pool's ring-activation authority; and a stranger.
const ROLES:[(&str,u8);9]=[("creator",171),("platform",172),("alice",173),("bob",174),("service",175),("relayer",176),("funder",177),("governance",178),("stranger",179)];
const CREATOR:usize=0;const PLATFORM:usize=1;const ALICE:usize=2;const BOB:usize=3;const SERVICE:usize=4;const RELAYER:usize=5;const FUNDER:usize=6;const GOVERNANCE:usize=7;const STRANGER:usize=8;
const SIDE_BUY:u64=1;const SIDE_SELL:u64=2;
/// The program's layout of a market account and of a stage, and the sizes of what a door takes.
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
fn fe(n:u64)->[u8;32]{let mut b=[0u8;32];b[24..].copy_from_slice(&n.to_be_bytes());b}
fn field(b:&[u8;32])->Field{from_bytes(b).unwrap()}
fn n64(b:&[u8])->u64{u64::from_le_bytes(b.try_into().unwrap())}
/// A value read from somebody else's bytes is used as a field element only if it is one.
fn in_field(b:&[u8;32])->bool{BigUint::from_bytes_be(b)<BigUint::parse_bytes(BN254_MODULUS_DEC.as_bytes(),10).unwrap()}
/// The wallet's own number for a mint: it is not part of a note.
fn mint_of(base:&[u8;32])->Mint{Mint::new(Address::new_from_array(*base),u64::from(base[0]))}
/// Salts, seeds, blindings, nonces and pool keys must be unguessable in use. Here they are derived from fixed labels
/// so that every run produces the same notes; 31 bytes of SHA-256 are below the field modulus.
fn prf_bytes(label:&str,n:u64)->[u8;32]{let mut h=Sha256::hashv(&[b"GHOST V49B fixture",label.as_bytes(),&n.to_le_bytes()]).unwrap();h[0]=0;h}
fn prf(label:&str,n:u64)->Field{from_bytes(&prf_bytes(label,n)).unwrap()}
fn prf64(label:&str,n:u64)->u64{u64::from_be_bytes(prf_bytes(label,n)[24..].try_into().unwrap())}
/// The ring as a note carries it.
fn ring()->Field{field(&spr_transaction::utxo::program_id_proof_input_hash(&Some(Address::new_from_array(RING))).unwrap())}
/// The pool key that opens the checkpoint of state `version` of market `m` (1 is the state after opening). The
/// creator chooses the first one when she opens the market. The first move chooses the second, and the creator
/// cannot compute it; every later one is the successor of the one before.
fn pool_key(m:usize,version:u64)->Field{assert!(version>=1);if version==1{return prf("pool-key-of-the-opening",m as u64)}let mut k=prf("pool-key-of-the-service",m as u64);for _ in 2..version{k=next_pool_key(k);}k}

type Accounts=Vec<(Pubkey,Account)>;
fn acct(owner:Pubkey,data:Vec<u8>,lamports:u64)->Account{Account{owner,data,lamports,executable:false,rent_epoch:0}}
fn get<'a>(a:&'a Accounts,k:&Pubkey)->&'a Account{&a.iter().find(|(p,_)|p==k).unwrap().1}
/// An address nobody has funded is an empty system account with no lamports.
fn peek(a:&Accounts,k:&Pubkey)->Account{a.iter().find(|(p,_)|p==k).map(|(_,v)|v.clone()).unwrap_or_default()}
fn token(a:&Account)->u64{assert_eq!(a.data.len(),165);u64::from_le_bytes(a.data[64..72].try_into().unwrap())}
fn total(a:&Accounts)->u128{a.iter().map(|(_,v)|v.lamports as u128).sum()}
fn key_of(a:&Address)->Pubkey{Pubkey::new_from_array(a.to_bytes())}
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
        writeln!(self.rows,"{name}\t{code}\t{state}\t{slot}\t{cu}").unwrap();self.count+=1;println!("GHOST V49B REFUSED {name} code={code} at={state} slot={slot}");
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
fn any(side:u64,who:usize)->Order{Order{side,limit:if side==SIDE_BUY{u64::MAX}else{0},expiry:u64::MAX,nonce:7,who}}

/// A wallet of the ring: its shielded keys, its shielded address, the Solana address its Ed25519 key is, and the
/// nullifier key that spends its notes.
struct Wallet{keys:ShieldedKeypair,address:ShieldedAddress,solana:Pubkey,key:NullifierKey}
fn wallet(seed:u8)->Wallet{
    let k=Keypair::new_from_array([seed;32]);let keys=ShieldedKeypair::from_keypair(&k).unwrap();let address=keys.shielded_address().unwrap();
    assert_eq!(address.solana_address().unwrap().to_bytes(),k.pubkey().to_bytes());let key=NullifierKey::from_secret(*keys.nullifier_key.secret());
    Wallet{keys,address,solana:k.pubkey(),key}
}
struct Parties{w:Vec<Wallet>}
impl Parties{
    fn new()->Self{Parties{w:ROLES.iter().map(|r|wallet(r.1)).collect()}}
    /// The two halves of a shielded address as the SDK hashes it: the owner (signing key and nullifier key) and the
    /// viewing key.
    fn owner_hash(&self,i:usize)->Field{field(&self.w[i].address.owner_hash().unwrap())}
    fn viewing_hash(&self,i:usize)->Field{let a=self.w[i].address;let h=spr_circuit::hash_bytes(a.viewing_pubkey.as_bytes()).unwrap();
        assert_eq!(Poseidon::hashv(&[&to_bytes(&self.owner_hash(i)),&to_bytes(&h)]).unwrap(),a.address_hash().unwrap(),"the two halves of a shielded address");h}
}
/// A market: its address is a program address of GHOST for its mint, and owns the market's notes. The nullifier
/// secret is the public constant zero, so only a signature of the program address can authorize a spend. What is
/// sent to a market is encrypted to the viewing key of the service: that is how the service reads an order. The
/// relations know neither that key nor the service.
struct Market{index:usize,label:&'static str,bps:u64,base:[u8;32],mint:Mint,address:ShieldedAddress,solana:Pubkey,bump:u8,key:NullifierKey}
fn market_of(index:usize,p:&Parties)->Market{
    let (label,bps,base,..)=MARKETS[index];
    let (a,bump)=Address::find_program_address(&[POOL_SEED,&base],&Address::new_from_array(RING));
    let key=NullifierKey::from_secret([0;31]);assert_eq!(key.pubkey().unwrap(),spr_interface::ZERO_NULLIFIER_PUBKEY);
    let address=ShieldedAddress::for_pda(&a,key.pubkey().unwrap(),p.w[SERVICE].address.viewing_pubkey);assert_eq!(address.solana_address().unwrap(),a);
    Market{index,label,bps,base,mint:mint_of(&base),address,solana:key_of(&a),bump,key}
}
fn config_of(p:&Parties,m:&Market)->[Field;8]{
    let pl=limbs(&m.solana.to_bytes());let ml=limbs(&m.base);
    [pl[0],pl[1],ml[0],ml[1],ring(),f(m.bps),p.owner_hash(CREATOR),p.owner_hash(PLATFORM)]
}

/// What an order says: which way, the worst price its maker accepts in lamports for a million tokens, the last slot
/// it may be filled in, a number its maker draws at random, and who is to be paid (a role of this gate).
#[derive(Clone,Copy,Debug,PartialEq)]
struct Order{side:u64,limit:u64,expiry:u64,nonce:u64,who:usize}
const TERMS_BYTES:usize=25;const ADDRESS_BYTES:usize=99;
impl Order{
    /// The 25 bytes of the terms as an order note carries them: side, then limit, last slot and nonce,
    /// little-endian. In an order paid from shielded notes they are all that travels, inside the note's encrypted
    /// body as its ring data: with the 99 bytes of the address the transaction would no longer fit the common
    /// format. The note commits to the address, and its maker hands it to the service with the transaction. An
    /// order made by a public deposit has room and carries both.
    fn terms(&self)->Vec<u8>{let mut b=vec![u8::try_from(self.side).unwrap()];for n in [self.limit,self.expiry,self.nonce]{b.extend_from_slice(&n.to_le_bytes());}assert_eq!(b.len(),TERMS_BYTES);b}
    /// The terms as read from somebody else's bytes, for the address of `who`. Whether it is the address the note
    /// commits to shows when the note's commitment is recomputed. None for bytes that are no terms.
    fn read(b:&[u8],who:usize)->Option<Order>{
        if b.len()!=TERMS_BYTES||!(u64::from(b[0])==SIDE_BUY||u64::from(b[0])==SIDE_SELL){return None}
        Some(Order{side:u64::from(b[0]),limit:n64(&b[1..9]),expiry:n64(&b[9..17]),nonce:n64(&b[17..25]),who})
    }
    /// The six elements the relations take: the terms and the two halves of the address.
    fn fields(&self,p:&Parties)->[Field;6]{[f(self.side),f(self.limit),f(self.expiry),f(self.nonce),p.owner_hash(self.who),p.viewing_hash(self.who)]}
    /// What the order note commits to as its ring data hash, computed with the SDK's hasher from the shielded
    /// address as the SDK hashes it. The relations compute the same from the six elements.
    fn hash(&self,p:&Parties)->[u8;32]{
        let h=Poseidon::hashv(&[&fe(ORDER_DOMAIN),&fe(self.side),&fe(self.limit),&fe(self.expiry),&fe(self.nonce),&p.w[self.who].address.address_hash().unwrap()]).unwrap();
        assert_eq!(h,to_bytes(&order_hash(self.fields(p))),"the order commitment of the relation and of the SDK's hasher");h
    }
    /// The tag of the j-th note a fill or a refund of the order note `note` pays to the order's maker. Its maker and
    /// the service compute it from the terms and the address, and nobody else can: neither is public.
    fn result_tag(&self,p:&Parties,note:&[u8;32],j:u8)->[u8;32]{let mut h=Sha256::hashv(&[b"GHOST V49B result tag",&self.terms(),&p.w[self.who].address.to_bytes(),note,&[j]]).unwrap();h[0]=0;h}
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
/// One real output: who owns it, with which nullifier key, which asset and how much, and the order it carries.
#[derive(Clone)]
struct Out<'a>{to:&'a ShieldedAddress,key:&'a NullifierKey,asset:Mint,amount:u64,order:Option<Order>}
/// Who sends a ring transaction: the address its padding borrows and the viewing key its own key is derived from.
/// A wallet sends for itself; for a market's address the service's viewing key does.
struct Sender<'a>{address:&'a ShieldedAddress,viewing:&'a ShieldedKeypair}
/// One SDK transaction of the ring before any proof: what the prover needs, the opened real outputs, the private
/// transaction hash, its blinding and the Solana signers the shielded pool will ask for.
struct Built{proof_inputs:SppProofInputs,opened:Vec<WalletUtxo>,hash:[u8;32],private_blinding:Field,signers:Vec<Address>}
/// The SDK transaction of a ring operation: the given notes in, the given outputs in this order, compact padding to
/// the proof shape. `tags` are the tags the output slots publish.
#[allow(clippy::too_many_arguments)]
fn ring_transaction(p:&Parties,inputs:&[WalletUtxo],payer:&Pubkey,sender:&Sender,outs:&[Out],tags:Vec<[u8;32]>,shape:Shape,seed:[u8;32],next_index:u64)->Built{
    let ring=Address::new_from_array(RING);let first=inputs[0].nullifier;assert_eq!(inputs.len(),shape.n_inputs(),"no padded input in this gate");assert!(outs.len()<=shape.n_outputs());
    let output_seed=derive_output_blinding_seed(&first,&seed).unwrap();let private_blinding=field(&derive_private_tx_blinding(&first,&seed).unwrap());
    let mut tx=ConfidentialTransaction::new_compact_with_ring(inputs.to_vec(),Address::new_from_array(payer.to_bytes()),ring).unwrap().with_blinding_seed(seed).unwrap().with_output_tree_id(0).unwrap();
    let mut opened=Vec::new();
    for (i,o) in outs.iter().enumerate(){
        let plain=SppProofOutputUtxo::new(o.asset,o.amount,*o.to).unwrap();
        tx.add_output_utxo(match &o.order{None=>plain.with_ring_program_id(ring),Some(x)=>plain.with_ring_data(ring,x.terms(),x.hash(p))}).unwrap();
        opened.push(note(o.to,o.key,o.asset,o.amount,next_index+i as u64,derive_transact_output_blinding(&first,&output_seed,i as u32).unwrap(),o.order.as_ref().map(|x|(x,p))));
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
/// One market transition before any proof: the SDK transaction and the relation witness bound to it.
struct Op{name:String,market:usize,row:Row,slot:u64,seed:[u8;32],inputs:Vec<WalletUtxo>,built:Built,app:MarketTransitionInputs,tags:Vec<[u8;32]>}
/// The relation witness of one transition, bound to that exact SDK transaction. Every note a market's transaction
/// spends is the market's, so its address is the only signer the shielded pool asks for. Whoever delivers pays.
#[allow(clippy::too_many_arguments)]
fn build(name:&str,row:&Row,slot:u64,inputs:&[WalletUtxo],p:&Parties,m:&Market,payer:&Pubkey,seed:[u8;32],next_index:u64,tag_base:u64)->Op{
    let payee=&p.w[row.payee];let (n_in,n_out,shape)=shape_of(row);assert_eq!(inputs.len(),n_in);
    let to_market=|asset:Mint,amount:u64|Out{to:&m.address,key:&m.key,asset,amount,order:None};let to_payee=|asset:Mint,amount:u64|Out{to:&payee.address,key:&payee.key,asset,amount,order:None};
    let mut outs=vec![to_market(m.mint,row.new[0]),to_market(Mint::SOL,row.new[1]+row.new[2]+row.new[3]+DUST)];
    // What the output slots publish: two tags the service draws for the market's notes, then, for a fill, the tags
    // the order implies, and for a claim a tag the service draws.
    let mut tags=vec![prf_bytes("market-tag",2*tag_base),prf_bytes("market-tag",2*tag_base+1)];
    match row.op{
        OPEN=>{}
        BUY=>{outs.push(to_payee(m.mint,row.delta[0]));if row.change>0{outs.push(to_payee(Mint::SOL,row.change));}}
        SELL=>outs.push(to_payee(Mint::SOL,row.delta[0])),
        _=>outs.push(to_payee(Mint::SOL,row.amount))
    }
    match &row.order{Some(o)=>for j in 0..outs.len()-2{tags.push(o.result_tag(p,&inputs[2].utxo_hash,j as u8));},None=>if outs.len()>2{tags.push(prf_bytes("claim-tag",tag_base));}}
    assert_eq!(outs.len(),n_out);
    let built=ring_transaction(p,inputs,payer,&Sender{address:&m.address,viewing:&p.w[SERVICE].keys},&outs,tags.clone(),Shape::new(shape.0,shape.1),seed,next_index);
    assert_eq!(built.signers,vec![Address::new_from_array(m.solana.to_bytes())],"{name}: owner signers");
    let input_notes:[CircuitNote;3]=std::array::from_fn(|i|if i<n_in{circuit_note(&inputs[i],&m.address)}else{placeholder(&m.address)});
    let output_notes:[CircuitNote;4]=std::array::from_fn(|i|if i<2{circuit_note(&built.opened[i],&m.address)}else if i<n_out{circuit_note(&built.opened[i],&payee.address)}else{placeholder(&payee.address)});
    let anchors=movement_anchors(&input_notes,&output_notes,n_in,n_out,built.private_blinding);
    assert_eq!(to_bytes(&anchors[4]),built.hash,"{name}: relation anchor and SDK private transaction hash");
    let mut x=MarketTransitionInputs{config:config_of(p,m),prior:f(0),successor:f(0),phase:row.phase.map(f),request:[f(row.version),f(row.window[0]),f(row.window[1])],anchors,key:[f(0);2],checkpoint:[f(0);7],result:[f(0);4],
        old:row.old.map(f),new:row.new.map(f),amount:f(row.amount),change:f(row.change),order:row.order.map(|o|o.fields(p)).unwrap_or([f(0);6]),delta:row.delta.map(f),aux:row.aux.map(f),flags:row.flags.map(f),
        salt:[prf("state-salt",row.salt[0]),prf("state-salt",row.salt[1])],pool_key:[f(0);2],inputs:input_notes,outputs:output_notes,private_blinding:built.private_blinding};
    // The key schedule, both state hashes, the checkpoint under the next pool key and the result under its secret.
    let open=row.version==0;let kp=if open{f(0)}else{pool_key(m.index,row.version)};let kn=pool_key(m.index,row.version+1);
    x.pool_key=[kp,kn];x.key=[if open{f(0)}else{key_commitment(kp)},key_commitment(kn)];
    x.prior=state_hash(x.config,x.old,x.phase[0],x.request[0],x.salt[0],x.key[0]);x.successor=state_hash(x.config,x.new,x.phase[1],x.request[0]+f(1),x.salt[1],x.key[1]);
    let sealed=[x.new[0],x.new[1],x.new[2],x.new[3],x.salt[1],x.outputs[0].blinding,x.outputs[1].blinding];for i in 0..7{x.checkpoint[i]=sealed[i]+checkpoint_pad(kn,x.anchors[4],i as u64);}
    let (o,trade,claim,ch)=(x.flags[0],x.flags[1]+x.flags[2],x.flags[3]+x.flags[4],x.flags[8]);let moved=f(1)-o;
    let paid=[trade*x.delta[0]+claim*x.amount,moved*x.outputs[2].blinding,x.change,ch*x.outputs[3].blinding];let secret=trade*x.inputs[2].blinding+claim*kn;
    for i in 0..4{x.result[i]=moved*(paid[i]+result_pad(secret,x.anchors[4],i as u64));}
    Op{name:name.to_string(),market:m.index,row:row.clone(),slot,seed,inputs:inputs.to_vec(),built,app:x,tags}
}
/// One refund before any proof.
struct Refund{name:String,market:usize,order:Order,slot:u64,not_before:u64,spent:WalletUtxo,built:Built,app:OrderRefundInputs}
/// The witness of a refund, bound to the SDK transaction its maker builds: one note of the market in, one note of
/// hers out. She lends her address to the padding; the market's address is still the only signer the shielded pool
/// asks for, which is why a refund needs the program and this proof, and nothing else. A relayer pays.
#[allow(clippy::too_many_arguments)]
fn refund_of(name:&str,order:&Order,spent:&WalletUtxo,p:&Parties,m:&Market,slot:u64,not_before:u64,payer:&Pubkey,seed:[u8;32],next_index:u64)->Refund{
    let maker=&p.w[order.who];
    let built=ring_transaction(p,std::slice::from_ref(spent),payer,&Sender{address:&maker.address,viewing:&maker.keys},&[Out{to:&maker.address,key:&maker.key,asset:spent.utxo.asset,amount:spent.utxo.amount,order:None}],vec![order.result_tag(p,&spent.utxo_hash,0)],Shape::new(1,2),seed,next_index);
    assert_eq!(built.signers,vec![Address::new_from_array(m.solana.to_bytes())],"{name}: owner signers of a refund");
    let s=circuit_note(spent,&m.address);let o=circuit_note(&built.opened[0],&maker.address);let tx=field(&built.hash);
    let app=OrderRefundInputs{pool:limbs(&m.solana.to_bytes()),ring:ring(),not_before:f(not_before),private_tx_hash:tx,result:o.blinding+result_pad(s.blinding,tx,0),order:order.fields(p),spent:s,paid:o,private_blinding:built.private_blinding};
    assert_eq!(spr_circuit::poseidon(&[app.spent.hash().unwrap(),app.paid.hash().unwrap(),f(0),app.private_blinding]).unwrap(),tx,"{name}: the private transaction hash of one note in and one out");
    Refund{name:name.to_string(),market:m.index,order:*order,slot,not_before,spent:spent.clone(),built,app}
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
fn refused(x:&MarketTransitionInputs)->bool{std::panic::catch_unwind(std::panic::AssertUnwindSafe(||relation(x))).is_err()}
fn refund_refused(x:&OrderRefundInputs)->bool{std::panic::catch_unwind(std::panic::AssertUnwindSafe(||refund_relation(x))).is_err()}

/// A field element of a statement, and the plaintext of a checkpoint under a pool key.
fn fe_of(public:&[u8],i:usize)->Field{let mut b:[u8;32]=public[32*i..32*i+32].try_into().unwrap();b.reverse();from_bytes(&b).unwrap()}
fn small(v:&Field)->Option<u64>{let b=to_bytes(v);if b[..24].iter().any(|z|*z!=0){None}else{Some(u64::from_be_bytes(b[24..].try_into().unwrap()))}}
/// What a market's account publishes of its state, laid out as the statement that proved it: the config, the state
/// hash in the place of the successor, the phase and the version after, the two reserve notes in the place of the
/// new ones, the nonce, the key commitment in the place of the next one, and the ciphertext. The rest is zero.
fn published(account:&[u8])->Vec<u8>{
    assert_eq!((account.len(),&account[..8]),(P_LEN,&b"GHOSTMK5"[..]));let mut s=vec![0u8;FIELDS*32];let at=|i:usize|32*i..32*i+32;
    s[..256].copy_from_slice(&account[P_CONFIG..P_VERSION]);s[at(AT_SUCCESSOR)].copy_from_slice(&account[P_STATE..P_ANCHORS]);
    s[at(AT_PHASE+1)][..8].copy_from_slice(&account[P_PHASE..P_STATE]);let version=n64(&account[P_VERSION..P_PHASE]);assert!(version>=1,"an opened market");
    s[at(AT_VERSION)][..8].copy_from_slice(&(version-1).to_le_bytes());
    s[32*(AT_ANCHORS+2)..32*(AT_ANCHORS+4)].copy_from_slice(&account[P_ANCHORS..P_KEY]);s[at(AT_TX)].copy_from_slice(&account[P_NONCE..P_CIPHER]);
    s[at(AT_KEY+1)].copy_from_slice(&account[P_KEY..P_NONCE]);s[32*AT_CHECKPOINT..32*(AT_CHECKPOINT+7)].copy_from_slice(&account[P_CIPHER..P_SLOT]);s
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
    let quote=x[1].checked_add(x[2])?.checked_add(x[3])?.checked_add(DUST)?;
    let notes:Vec<WalletUtxo>=(0..2).map(|j|note(&m.address,&m.key,if j==0{m.mint}else{Mint::SOL},if j==0{x[0]}else{quote},first_leaf+j as u64,to_bytes(&d[5+j]),None)).collect();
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
    let mut notes=vec![note(&to.address,&to.key,asset,amount,leaf,to_bytes(&m[1]),None)];
    if change>0{notes.push(note(&to.address,&to.key,Mint::SOL,change,leaf+1,to_bytes(&m[3]),None));}else if m[3]!=f(0){return None}
    if notes.len()!=outputs.len()||notes.iter().zip(outputs).any(|(n,h)|n.utxo_hash!=*h){return None}
    Some(notes)
}
/// What a refund's result opens to under the blinding of the order note: the note paid back.
fn refunded_note(result:&[u8],tx:&[u8;32],secret:Field,to:&Wallet,asset:Mint,amount:u64,output:&[u8;32],leaf:u64)->Option<WalletUtxo>{
    let blinding=fe_of(result,0)-result_pad(secret,field(tx),0);let n=note(&to.address,&to.key,asset,amount,leaf,to_bytes(&blinding),None);(n.utxo_hash==*output).then_some(n)
}

/// One thing that happens on the ledger. The plan lists them in the order the ledger takes them.
enum Step{
    /// A market is created: its account, and then the two notes its creator deposits for its address.
    Create{market:usize,slot:u64},
    Supply{market:usize,slot:u64},
    /// A public wallet deposits a note for a hidden owner. The deposit names the amount and not the owner.
    Fund{name:String,slot:u64,to:usize,note:WalletUtxo},
    /// An order paid from a shielded note: one note of its maker in, the order note of the market and her change out.
    Hidden{name:String,slot:u64,market:usize,order:Order,input:WalletUtxo,built:Built,tags:Vec<[u8;32]>},
    /// An order made by a public deposit: the order note of the market, whose blinding its maker chose.
    Public{name:String,slot:u64,market:usize,order:Order,note:WalletUtxo},
    /// A transition of a market (an index into `ops`) and a refund (an index into `refunds`).
    Move(usize),
    Back(usize),
}
struct Plan{steps:Vec<Step>,ops:Vec<Op>,refunds:Vec<Refund>,creation:Vec<[WalletUtxo;2]>,markets:Vec<Market>,leaves:u64}
/// Builds the plan one step at a time, numbering leaves in the order the ledger will append them.
struct Planner<'a>{p:&'a Parties,markets:Vec<Market>,steps:Vec<Step>,ops:Vec<Op>,refunds:Vec<Refund>,creation:Vec<[WalletUtxo;2]>,last:[Option<usize>;3],next:u64,orders:u64,seeds:u64,tags:u64,publics:u64}
impl<'a> Planner<'a>{
    fn seed(&mut self)->[u8;32]{self.seeds+=1;prf_bytes("transaction-seed",self.seeds)}
    fn slot_of(&self)->u64{match self.steps.last(){None=>0,Some(Step::Create{slot,..}|Step::Supply{slot,..}|Step::Fund{slot,..}|Step::Hidden{slot,..}|Step::Public{slot,..})=>*slot,Some(Step::Move(i))=>self.ops[*i].slot,Some(Step::Back(i))=>self.refunds[*i].slot}}
    fn push(&mut self,slot:u64,step:Step){assert!(slot>=self.slot_of(),"the plan is in ledger order");self.steps.push(step);}
    fn create(&mut self,m:usize,slot:u64){self.push(slot,Step::Create{market:m,slot});}
    /// Creation: the whole supply and one lamport, deposited for the market's address by its creator.
    fn supply(&mut self,m:usize,slot:u64){
        let k=&self.markets[m];
        let supply=note(&k.address,&k.key,k.mint,SUPPLY,self.next,prf_bytes("creation-blinding",2*m as u64),None);let dust=note(&k.address,&k.key,Mint::SOL,DUST,self.next+1,prf_bytes("creation-blinding",2*m as u64+1),None);
        assert_eq!(self.creation.len(),m);self.creation.push([supply,dust]);self.next+=2;self.push(slot,Step::Supply{market:m,slot});
    }
    fn fund(&mut self,name:&str,slot:u64,to:usize,amount:u64)->WalletUtxo{
        let w=&self.p.w[to];let n=note(&w.address,&w.key,Mint::SOL,amount,self.next,prf_bytes("funding-blinding",self.next),None);self.next+=1;
        self.push(slot,Step::Fund{name:name.into(),slot,to,note:n.clone()});n
    }
    /// An order of `who`, with a number drawn for it.
    fn order(&mut self,side:u64,limit:u64,expiry:u64,who:usize)->Order{self.orders+=1;Order{side,limit,expiry,nonce:prf64("order-nonce",self.orders),who}}
    /// The maker's own transaction: she spends one of her notes into an order note of the market, and keeps the
    /// rest. A relayer pays, so that nothing in the transaction is hers in public. Returns the order note and her
    /// change, if there is any.
    fn hidden(&mut self,name:&str,slot:u64,m:usize,order:Order,input:&WalletUtxo,amount:u64)->(WalletUtxo,Option<WalletUtxo>){
        let p=self.p;let k=&self.markets[m];let maker=&p.w[order.who];assert!(amount>=1&&amount<=input.utxo.amount);assert_eq!(input.utxo.asset,if order.side==SIDE_BUY{Mint::SOL}else{k.mint},"{name}: an order holds what it pays with");
        let mut outs=vec![Out{to:&k.address,key:&k.key,asset:input.utxo.asset,amount,order:Some(order)}];let rest=input.utxo.amount-amount;
        if rest>0{outs.push(Out{to:&maker.address,key:&maker.key,asset:input.utxo.asset,amount:rest,order:None});}
        let tags:Vec<[u8;32]>=(0..outs.len()).map(|_|{self.tags+=1;maker.keys.get_sender_view_tag(self.tags).unwrap()}).collect();self.seeds+=1;let seed=prf_bytes("transaction-seed",self.seeds);
        let built=ring_transaction(p,std::slice::from_ref(input),&p.w[RELAYER].solana,&Sender{address:&maker.address,viewing:&maker.keys},&outs,tags.clone(),Shape::new(1,2),seed,self.next);
        let made=(built.opened[0].clone(),built.opened.get(1).cloned());self.next+=built.opened.len() as u64;
        self.push(slot,Step::Hidden{name:name.into(),slot,market:m,order,input:input.clone(),built,tags});made
    }
    /// A public wallet's order: a deposit into an order note of the market, with a blinding its maker draws.
    fn public(&mut self,name:&str,slot:u64,m:usize,order:Order,amount:u64)->WalletUtxo{
        let k=&self.markets[m];assert_eq!(order.side,SIDE_BUY,"{name}: a public wallet holds lamports");self.publics+=1;
        let n=note(&k.address,&k.key,Mint::SOL,amount,self.next,prf_bytes("public-order-blinding",self.publics),Some((&order,self.p)));self.next+=1;
        self.push(slot,Step::Public{name:name.into(),slot,market:m,order,note:n.clone()});n
    }
    /// The row before the next transition of a market.
    fn state(&self,m:usize)->&Row{&self.ops[self.last[m].expect("an opened market")].row}
    /// A transition of market `m` that lands in `slot`, inside `window`. Returns what it pays: nothing for an
    /// opening, the note paid and the change of a graduating buy for a fill, the note paid for a claim.
    fn transition(&mut self,name:&str,slot:u64,m:usize,mut row:Row,window:[u64;2],order_note:Option<&WalletUtxo>)->Vec<WalletUtxo>{
        let p=self.p;let k=&self.markets[m];let full=format!("{}_{name}",k.label);row.window=window;assert!(window[0]<=slot&&slot<=window[1]&&window[1]-window[0]<=32,"{full}: lands inside its window");
        by_the_stated_rules(&row,&full);
        let mut inputs:Vec<WalletUtxo>=match self.last[m]{None=>{assert_eq!(row.op,OPEN);self.creation[m].to_vec()},Some(i)=>self.ops[i].built.opened[..2].to_vec()};
        assert_eq!(row.order.is_some(),order_note.is_some(),"{full}: a fill spends an order note");
        if let Some(n)=order_note{let o=row.order.unwrap();assert_eq!((n.ring_data_hash,n.utxo.amount,n.utxo.asset),(Some(o.hash(p)),row.amount,if row.op==BUY{Mint::SOL}else{k.mint}),"{full}: the order note");inputs.push(n.clone());}
        // The creator delivers her opening and pays for it; everything after is delivered by the service.
        let payer=p.w[if row.op==OPEN{CREATOR}else{SERVICE}].solana;self.seeds+=1;let seed=prf_bytes("transaction-seed",self.seeds);self.tags+=1;
        let op=build(&full,&row,slot,&inputs,p,k,&payer,seed,self.next,self.tags);
        if let Some(i)=self.last[m]{let prev=&self.ops[i];assert_eq!(prev.app.successor,op.app.prior,"{full}: chained state");assert_eq!(prev.app.anchors[2..4],op.app.anchors[..2],"{full}: chained reserve notes");assert_eq!(prev.app.key[1],op.app.key[0],"{full}: chained key");assert_eq!(prev.row.new,row.old,"{full}: chained numbers");}
        let paid=op.built.opened[2..].to_vec();self.next+=op.built.opened.len() as u64;self.last[m]=Some(self.ops.len());self.ops.push(op);self.push(slot,Step::Move(self.ops.len()-1));paid
    }
    /// The refund of an order nobody filled, in the first slot after its last. Its maker builds it; a relayer pays.
    fn back(&mut self,name:&str,slot:u64,m:usize,order:Order,spent:&WalletUtxo)->WalletUtxo{
        let p=self.p;let k=&self.markets[m];let full=format!("{}_{name}",k.label);assert!(slot>order.expiry);self.seeds+=1;let seed=prf_bytes("transaction-seed",self.seeds);
        let r=refund_of(&full,&order,spent,p,k,slot,order.expiry+1,&p.w[RELAYER].solana,seed,self.next);let paid=r.built.opened[0].clone();self.next+=1;
        self.refunds.push(r);self.push(slot,Step::Back(self.refunds.len()-1));paid
    }
}
/// The window a transition usually takes: from two slots before the slot it lands in.
fn around(slot:u64)->[u64;2]{[slot-2,slot+30]}
/// Everything that is fixed before any proof exists: three markets on one tree, their orders, their transitions and
/// their refunds, in ledger order. The numbers are the ones V49A proved: the same orders against the same states.
fn plan(p:&Parties)->Plan{
    let mut q=Planner{p,markets:(0..3).map(|m|market_of(m,p)).collect(),steps:Vec::new(),ops:Vec::new(),refunds:Vec::new(),creation:Vec::new(),last:[None;3],next:0,orders:0,seeds:0,tags:0,publics:0};
    let (t300,t200,t400)=(0usize,1usize,2usize);let bps=|m:usize|MARKETS[m].1;
    for m in 0..3{q.create(m,110);}
    // One deposit a slot: the shielded tree keeps one root for a slot, and this gate proves against the newest.
    for m in 0..3{q.supply(m,111+m as u64);}
    // alice's first note: twelve SOL, deposited by a public wallet that does not name her.
    let a0=q.fund("fund_alice",114,ALICE,12_000_000_000);
    // The three openings, each by the creator. The second lands in the first slot of its window.
    let o300=open(t300,bps(t300));q.transition("open",120,t300,o300.clone(),around(120),None);
    let o200=open(t200,bps(t200));q.transition("open",124,t200,o200.clone(),[124,156],None);
    let o400=open(t400,bps(t400));q.transition("open",128,t400,o400.clone(),around(128),None);
    // alice buys for one SOL, at no more than exactly the price the curve asks, with an order whose last slot is the
    // slot the fill lands in: the last slot of its window. This is the first move of the market: the service takes
    // the pool key from here on.
    let probe=trade(&o300,any(SIDE_BUY,ALICE),1_000_000_000);
    let order=q.order(SIDE_BUY,price_of(&probe),146,ALICE);let (n,a1)=q.hidden("order_buy_a",140,t300,order,&a0,1_000_000_000);let a1=a1.unwrap();
    let r1=trade(&o300,order,1_000_000_000);assert_eq!(r1.delta,probe.delta);let b1=q.transition("buy_a",146,t300,r1.clone(),[114,146],Some(&n)).remove(0);
    // bob buys for two and a half SOL at up to 50 lamports a token, from his public wallet.
    let order=q.order(SIDE_BUY,50*1_000_000,1_000,BOB);let n=q.public("order_buy_b",150,t300,order,2_500_000_000);
    let r2=trade(&r1,order,2_500_000_000);let c1=q.transition("buy_b",154,t300,r2.clone(),around(154),Some(&n)).remove(0);
    // bob buys half the supply of the 2% market: the amount after the fee is 28 SOL.
    let order=q.order(SIDE_BUY,100*1_000_000,1_000,BOB);let amount=gross_for(28_000_000_000,bps(t200));let n=q.public("order_buy",156,t200,order,amount);
    let s1=trade(&o200,order,amount);assert_eq!((s1.new[1],s1.delta[0],s1.aux[0],s1.change),(28_000_000_000,SUPPLY/2,0,0));let d1=q.transition("buy",160,t200,s1.clone(),around(160),Some(&n)).remove(0);
    // alice sells everything the first buy paid her, for no less than exactly the price the curve pays.
    let probe=trade(&r2,any(SIDE_SELL,ALICE),r1.delta[0]);
    let order=q.order(SIDE_SELL,price_of(&probe),1_000,ALICE);let (n,rest)=q.hidden("order_sell_a",164,t300,order,&b1,r1.delta[0]);assert!(rest.is_none());
    let r3=trade(&r2,order,r1.delta[0]);assert_eq!(r3.delta,probe.delta);q.transition("sell_a",168,t300,r3.clone(),around(168),Some(&n));
    let r4=claim(&r3,false);q.transition("claim_creator",172,t300,r4.clone(),around(172),None);
    // bob buys half the supply of the 4% market.
    let order=q.order(SIDE_BUY,100*1_000_000,1_000,BOB);let amount=gross_for(28_000_000_000,bps(t400));let n=q.public("order_buy",176,t400,order,amount);
    let u1=trade(&o400,order,amount);assert_eq!((u1.new[1],u1.delta[0],u1.aux[0],u1.change),(28_000_000_000,SUPPLY/2,0,0));let e1=q.transition("buy",180,t400,u1.clone(),around(180),Some(&n)).remove(0);
    // alice asks for tokens at a lamport for a million of them. Nobody sells at that price: the order lapses after
    // slot 230 and is paid back in the first slot after it.
    let lapsed_buy=q.order(SIDE_BUY,1,230,ALICE);let (stale_buy,a2)=q.hidden("order_refund_buy",184,t300,lapsed_buy,&a1,500_000_000);let a2=a2.unwrap();
    // bob's order holds three SOL more than the curve has left: the market graduates with this buy, and the three
    // SOL go back to him.
    let room=gross_for(GRADUATION_QUOTE-r4.new[1],bps(t300));
    let order=q.order(SIDE_BUY,500*1_000_000,1_000,BOB);let n=q.public("order_buy_to_graduation",190,t300,order,room+3_000_000_000);
    let r5=trade(&r4,order,room+3_000_000_000);assert_eq!((r5.new[1],r5.phase,r5.flags[6],r5.change),(GRADUATION_QUOTE,[CURVE,POOL],1,3_000_000_000));
    let paid=q.transition("buy_to_graduation",194,t300,r5.clone(),around(194),Some(&n));assert_eq!(paid.len(),2);
    // bob sells all of the 2% market's tokens he holds, from the note the market paid him: the curve pays back the
    // whole quote it took, and the reserve is empty again.
    let order=q.order(SIDE_SELL,1,1_000,BOB);let (n,rest)=q.hidden("order_sell_all",200,t200,order,&d1,s1.delta[0]);assert!(rest.is_none());
    let s2=trade(&s1,order,s1.delta[0]);assert_eq!((s2.new[0],s2.new[1],s2.delta[2],s2.aux[0]),(SUPPLY,0,28_000_000_000,0),"the whole quote reserve leaves with the last sell");q.transition("sell_all",204,t200,s2,around(204),Some(&n));
    // The graduated pool goes on with what it holds: alice buys for five SOL at the plain price of the two reserves.
    let order=q.order(SIDE_BUY,1_000*1_000_000,1_000,ALICE);let (n,a3)=q.hidden("order_pool_buy",210,t300,order,&a2,5_000_000_000);assert!(a3.is_some());
    let r6=trade(&r5,order,5_000_000_000);assert_eq!((r6.phase,r6.flags[5],r6.change),([POOL,POOL],1,0));let b2=q.transition("pool_buy",214,t300,r6.clone(),around(214),Some(&n)).remove(0);
    let order=q.order(SIDE_SELL,1,1_000,BOB);let (n,rest)=q.hidden("order_sell_all",220,t400,order,&e1,u1.delta[0]);assert!(rest.is_none());
    let u2=trade(&u1,order,u1.delta[0]);assert_eq!((u2.new[0],u2.new[1],u2.delta[2],u2.aux[0]),(SUPPLY,0,28_000_000_000,0));q.transition("sell_all",224,t400,u2,around(224),Some(&n));
    // The buy order nobody filled, paid back in the first slot it may be.
    q.back("refund_buy",231,t300,lapsed_buy,&stale_buy);
    // bob sells what his first buy paid him, at any price.
    let order=q.order(SIDE_SELL,0,1_000,BOB);let (n,rest)=q.hidden("order_pool_sell",240,t300,order,&c1,r2.delta[0]);assert!(rest.is_none());
    let r7=trade(&r6,order,r2.delta[0]);q.transition("pool_sell",244,t300,r7.clone(),around(244),Some(&n));
    let r8=claim(&r7,true);q.transition("claim_platform",250,t300,r8.clone(),around(250),None);
    let r9=claim(&r8,false);assert!(r9.amount>0);q.transition("claim_creator_again",254,t300,r9,around(254),None);
    // alice offers what the pool sold her at a whole SOL a token. Nobody pays that: the order lapses after slot 300
    // and the tokens go back to her.
    let lapsed_sell=q.order(SIDE_SELL,1_000_000_000*1_000_000,300,ALICE);let (stale_sell,rest)=q.hidden("order_refund_sell",260,t300,lapsed_sell,&b2,r6.delta[0]);assert!(rest.is_none());
    q.back("refund_sell",301,t300,lapsed_sell,&stale_sell);
    // Every leaf is one of these notes, made once; every note is spent at most once.
    let mut all:Vec<[u8;32]>=q.creation.iter().flatten().map(|n|n.utxo_hash).collect();let mut spent:Vec<[u8;32]>=Vec::new();
    for s in &q.steps{match s{
        Step::Fund{note,..}|Step::Public{note,..}=>all.push(note.utxo_hash),
        Step::Hidden{input,built,..}=>{spent.push(input.nullifier);all.extend(built.opened.iter().map(|n|n.utxo_hash));}
        Step::Move(i)=>{let o=&q.ops[*i];spent.extend(o.inputs.iter().map(|n|n.nullifier));all.extend(o.built.opened.iter().map(|n|n.utxo_hash));}
        Step::Back(i)=>{let r=&q.refunds[*i];spent.push(r.spent.nullifier);all.push(r.built.opened[0].utxo_hash);}
        Step::Create{..}|Step::Supply{..}=>{}
    }}
    assert_eq!(all.iter().collect::<HashSet<_>>().len(),all.len(),"a commitment is made once");assert_eq!(all.len() as u64,q.next,"every leaf is one of these notes");
    assert_eq!(spent.iter().collect::<HashSet<_>>().len(),spent.len(),"a note is spent once");
    Plan{steps:q.steps,ops:q.ops,refunds:q.refunds,creation:q.creation,markets:q.markets,leaves:q.next}
}
fn write_fixture(root:&Path,name:&str,x:&MarketTransitionInputs){let p=statement(x);assert_eq!(p.len(),FIELDS*32);fs::write(root.join(format!("{name}.json")),x.to_json().unwrap()).unwrap();fs::write(root.join(format!("{name}.public.le")),p).unwrap();}
fn write_refund(root:&Path,name:&str,x:&OrderRefundInputs){let p=refund_statement(x);assert_eq!(p.len(),REFUND_FIELDS*32);fs::write(root.join(format!("{name}.json")),x.to_json().unwrap()).unwrap();fs::write(root.join(format!("{name}.public.le")),p).unwrap();}

/// Phase 1: the plan, held against the stated rules and the relations, and its witnesses exported.
#[test]
fn plan_and_witnesses(){
    // libtest prints its "test <name> ... " prefix without a newline; keep every marker on its own line.
    println!("V49B phase plan_and_witnesses");
    let out=PathBuf::from(std::env::var("GHOST_V49B_OUT").unwrap()).join("fixtures");fs::create_dir(&out).unwrap();
    assert_eq!((SUPPLY,START_VALUATION,GRADUATION_VALUATION,STEEPNESS,CREATOR_SHARE[0]*100,wide(PRICE_UNIT)),(STATED_SUPPLY,STATED_START,STATED_END,STATED_END/STATED_START-1,STATED_CREATOR_PERCENT*CREATOR_SHARE[1],STATED_PRICE_UNIT),"the relation's constants are not the stated profile");
    assert_eq!(MARKETS.map(|m|m.1),[STATED_FEES[1],STATED_FEES[0],STATED_FEES[2]]);
    assert_eq!(refund::ORDER_DOMAIN,ORDER_DOMAIN,"the two relations read one kind of order");
    let p=Parties::new();let plan=plan(&p);let join=|v:Vec<String>|v.join(",");let terms=|o:&Option<Order>|o.map(|o|[o.side,o.limit,o.expiry,o.nonce,o.who as u64]).unwrap_or([0;5]);
    let (mut manifest,mut econ,mut list,mut schedule,mut orders,mut keys)=(String::new(),String::new(),String::new(),String::new(),String::new(),String::new());
    for o in &plan.ops{
        assert!(!refused(&o.app),"the market relation refused {}",o.name);write_fixture(&out,&o.name,&o.app);let r=&o.row;let (n_in,n_out,shape)=shape_of(r);
        writeln!(manifest,"{} market={} op={} payee={} version={} phase={}>{} slot={} window={}..{} inputs={} outputs={} shape={}x{} first_leaf={} private_tx_hash={} nullifiers={} utxo_hashes={}",o.name,MARKETS[o.market].0,r.op,ROLES[r.payee].0,r.version,r.phase[0],r.phase[1],o.slot,r.window[0],r.window[1],n_in,n_out,shape.0,shape.1,
            o.built.opened[0].leaf_index,hex(&o.built.hash),join(o.inputs.iter().map(|n|hex(&n.nullifier)).collect()),join(o.built.opened.iter().map(|n|hex(&n.utxo_hash)).collect())).unwrap();
        let vals=r.old.into_iter().chain(r.new).chain(r.phase).chain([r.op,r.version,r.window[0],r.window[1],r.amount,r.change]).chain(r.delta).chain(r.aux).chain(r.flags).chain([r.bps,r.payee as u64]).chain(terms(&r.order));
        econ.push_str(&o.name);for v in vals{write!(econ," {v}").unwrap();}econ.push('\n');
        // Cold start from the statement alone: the key that opens the state, and no other.
        let k=pool_key(o.market,r.version+1);let (x,_,notes)=reopen(&statement(&o.app),k,&plan.markets[o.market],o.built.opened[0].leaf_index).expect("the checkpoint opens under its pool key");
        assert_eq!((x,notes[0].utxo_hash,notes[1].utxo_hash),(r.new,o.built.opened[0].utxo_hash,o.built.opened[1].utxo_hash),"{}: what the checkpoint holds",o.name);
        assert!(reopen(&statement(&o.app),pool_key(o.market,r.version+2),&plan.markets[o.market],0).is_none(),"{}: another key opens nothing",o.name);
        writeln!(keys,"{} {} {}",MARKETS[o.market].0,r.version+1,hex(&to_bytes(&k))).unwrap();
        println!("GHOST V49B MARKET RELATION ACCEPTED {} version={} phase={} notes={}>{} shape={}x{} by_the_stated_rules=true",o.name,r.version+1,r.phase[1],n_in,n_out,shape.0,shape.1);
    }
    for r in &plan.refunds{
        assert!(!refund_refused(&r.app),"the refund relation refused {}",r.name);write_refund(&out,&r.name,&r.app);let o=&r.order;assert_eq!(r.not_before,o.expiry+1);
        writeln!(list,"{} market={} maker={} side={} limit={} last_slot={} nonce={} amount={} not_before={} slot={} order_leaf={} first_leaf={} private_tx_hash={} nullifier={} utxo_hash={}",r.name,MARKETS[r.market].0,ROLES[o.who].0,o.side,o.limit,o.expiry,o.nonce,r.spent.utxo.amount,r.not_before,r.slot,
            r.spent.leaf_index,r.built.opened[0].leaf_index,hex(&r.built.hash),hex(&r.spent.nullifier),hex(&r.built.opened[0].utxo_hash)).unwrap();
        println!("GHOST V49B REFUND RELATION ACCEPTED {} last_slot={} not_before={} notes=1>1 shape=1x2",r.name,o.expiry,r.not_before);
    }
    // The ledger order, and every order with how it is made.
    let (mut hidden,mut public,mut deposits)=(0,0,0);
    for s in &plan.steps{match s{
        Step::Create{market,slot}=>writeln!(schedule,"{slot} create {}",MARKETS[*market].0).unwrap(),
        Step::Supply{market,slot}=>{deposits+=1;writeln!(schedule,"{slot} supply {}",MARKETS[*market].0).unwrap()}
        Step::Fund{name,slot,to,note}=>{deposits+=1;writeln!(schedule,"{slot} fund {name} to={} amount={} leaf={}",ROLES[*to].0,note.utxo.amount,note.leaf_index).unwrap()}
        Step::Hidden{name,slot,market,order,input,built,..}=>{hidden+=1;let full=format!("{}_{name}",MARKETS[*market].0);writeln!(schedule,"{slot} hidden {full}").unwrap();
            writeln!(orders,"{full} market={} way=hidden maker={} side={} limit={} last_slot={} nonce={} amount={} leaf={} spends_leaf={} order_hash={} utxo_hash={}",MARKETS[*market].0,ROLES[order.who].0,order.side,order.limit,order.expiry,order.nonce,built.opened[0].utxo.amount,built.opened[0].leaf_index,input.leaf_index,hex(&order.hash(&p)),hex(&built.opened[0].utxo_hash)).unwrap()}
        Step::Public{name,slot,market,order,note}=>{public+=1;deposits+=1;let full=format!("{}_{name}",MARKETS[*market].0);writeln!(schedule,"{slot} public {full}").unwrap();
            writeln!(orders,"{full} market={} way=public maker={} side={} limit={} last_slot={} nonce={} amount={} leaf={} spends_leaf=- order_hash={} utxo_hash={}",MARKETS[*market].0,ROLES[order.who].0,order.side,order.limit,order.expiry,order.nonce,note.utxo.amount,note.leaf_index,hex(&order.hash(&p)),hex(&note.utxo_hash)).unwrap()}
        Step::Move(i)=>writeln!(schedule,"{} move {}",plan.ops[*i].slot,plan.ops[*i].name).unwrap(),
        Step::Back(i)=>writeln!(schedule,"{} refund {}",plan.refunds[*i].slot,plan.refunds[*i].name).unwrap(),
    }}
    fs::write(out.join("operations.txt"),manifest).unwrap();fs::write(out.join("economics.txt"),econ).unwrap();fs::write(out.join("refunds.txt"),list).unwrap();
    fs::write(out.join("schedule.txt"),schedule).unwrap();fs::write(out.join("orders.txt"),orders).unwrap();fs::write(out.join("pool-keys.txt"),keys).unwrap();
    // Who there is: the three markets with their mints, and every role's Solana address, owner hash, viewing key and
    // nullifier key. The last column is the nullifier secret of a synthetic wallet: a test secret of this candidate.
    fs::write(out.join("pools.txt"),plan.markets.iter().map(|k|format!("{} {} {} {} {}\n",k.label,k.bps,hex(k.solana.as_ref()),hex(&k.base),k.bump)).collect::<String>()).unwrap();
    fs::write(out.join("roles.txt"),ROLES.iter().enumerate().map(|(i,(name,_))|format!("{name} {} {} {} {} {}\n",hex(p.w[i].solana.as_ref()),hex(&to_bytes(&p.owner_hash(i))),hex(p.w[i].address.viewing_pubkey.as_bytes()),hex(&p.w[i].address.nullifier_pubkey),hex(&p.w[i].keys.nullifier_key.secret()[..]))).collect::<String>()).unwrap();
    fs::write(out.join("ring.txt"),format!("{} {}\n",hex(&RING),hex(&to_bytes(&ring())))).unwrap();
    // One more witness, valid and never to settle: the refund of an order that was filled.
    let extra=never_settled(&p,&plan);assert!(!refund_refused(&extra.app),"the refund relation refused {}",extra.name);write_refund(&out,&extra.name,&extra.app);
    fs::write(out.join("extra.txt"),format!("{} market={} maker={} last_slot={} not_before={} private_tx_hash={} nullifier={}\n",extra.name,MARKETS[extra.market].0,ROLES[extra.order.who].0,extra.order.expiry,extra.not_before,hex(&extra.built.hash),hex(&extra.spent.nullifier))).unwrap();
    println!("GHOST V49B REFUND RELATION ACCEPTED {} last_slot={} not_before={} notes=1>1 shape=1x2 never_to_settle=true",extra.name,extra.order.expiry,extra.not_before);
    assert_eq!((plan.ops.len(),plan.refunds.len(),hidden,public,deposits,plan.leaves),(16,2,8,4,8,70));
    println!("GHOST V49B PLAN AND WITNESSES EXPORTED markets=3 operations=16 refunds=2 valid_but_never_settled=1 orders=12 hidden_orders={hidden} public_orders={public} deposits={deposits} leaves={} stated_rules=HELD checkpoints_reopened=16",plan.leaves);
}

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
/// Membership of every input in the tree as it is now, and absence of its nullifier from the nullifier tree.
fn spend_proofs(inputs:&[WalletUtxo],st:&MerkleTree<Poseidon>,history:u64,nf:&IndexedMerkleTree<Poseidon,usize>,nf_root:[u8;32])->Vec<SpendProof>{
    let context=MerkleContext{tree_type:0,tree:Address::new_from_array(pda::tree(0).to_bytes())};
    inputs.iter().map(|n|{let i=n.leaf_index as usize;let w=nf.get_non_inclusion_proof(&BigUint::from_bytes_be(&n.nullifier)).unwrap();
        SpendProof{state:MerkleProof{leaf:n.utxo_hash,merkle_context:context.clone(),path:st.get_proof_of_leaf(i,true).unwrap().to_vec(),leaf_index:i as u64,root:st.root(),root_seq:0,root_index:history.try_into().unwrap()},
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

/// What a holder of a viewing key does with an output slot of a ring transaction: try the key, and keep the slot if
/// the opening it yields recomputes the published commitment as a note of `owner`. A wallet scans for itself; the
/// service scans for a market's address with the viewing key the market's notes are encrypted to. A note that
/// carries an order is recognised with one of the addresses the scanner was `handed`: the order's terms are in the
/// note, the address it pays is only committed to. Returns the note and the order it carries, if any.
/// The ciphertext follows the 33 bytes in which the stock builder names the recipient; nobody needs them.
#[allow(clippy::too_many_arguments)]
fn scan(p:&Parties,viewer:&Wallet,owner:&ShieldedAddress,key:&NullifierKey,handed:&[usize],mints:&[Mint],d:&TransactIxData,slot:usize,index:u64)->Option<(WalletUtxo,Option<Order>)>{
    let body=d.outputs[slot].data.as_ref()?;assert_eq!((body[0],u32::from_le_bytes(body[1..5].try_into().unwrap()) as usize,body[5]),(1,body.len()-5,4),"an encrypted body of the ring scheme");
    let plain=viewer.keys.decrypt_utxo(&body[BODY_KEY.end..],&X25519Pubkey::from_bytes(d.tx_viewing_pk).unwrap(),d.salt,slot as u32).ok()?;
    let x=ConfidentialOutputPlaintext::deserialize(&plain).ok()?;
    let mint=*mints.iter().find(|m|m.asset_id==x.asset_id)?;if x.ring_program_id!=Some(Address::new_from_array(RING))||!in_field(&x.blinding){return None}
    let orders:Vec<Option<Order>>=match (x.data.records.len(),x.data.ring_data()){(0,_)=>vec![None],(1,Some(b))=>handed.iter().filter_map(|who|Order::read(b,*who)).map(Some).collect(),_=>return None};
    orders.into_iter().map(|order|(note(owner,key,mint,x.amount,index,x.blinding,order.as_ref().map(|o|(o,p))),order)).find(|(n,_)|n.utxo_hash==d.outputs[slot].utxo_hash)
}
/// What the body of a public order holds for the service: the blinding its maker chose, the terms, and the address
/// to pay. Encrypted to the market's viewing key under a key of this deposit alone.
fn order_body(p:&Parties,blinding:&[u8;32],order:&Order)->Vec<u8>{let mut b=blinding.to_vec();b.extend_from_slice(&order.terms());b.extend_from_slice(&p.w[order.who].address.to_bytes());assert_eq!(b.len(),32+TERMS_BYTES+ADDRESS_BYTES);b}
/// What the service does with a deposit that carries ring data: open its body with the viewing key, and keep the
/// note if the blinding, the terms and the address in it recompute the leaf the pool made. The amount and the asset
/// of a deposit are public; so is the hash its ring data commits to. The address must be one of a wallet the
/// service can name in this gate; the service of a real market keeps the address as it came.
fn scan_deposit(p:&Parties,viewer:&Wallet,owner:&ShieldedAddress,key:&NullifierKey,mint:Mint,e:&RingAssetDeposit,leaf:&[u8;32],index:u64)->Option<(WalletUtxo,Order)>{
    let plain=viewer.keys.viewing_key.decrypt_ring_deposit(&e.encrypted.ciphertext,&X25519Pubkey::from_bytes(e.encrypted.tx_viewing_pk).ok()?,e.encrypted.salt).ok()?;
    if plain.len()!=32+TERMS_BYTES+ADDRESS_BYTES{return None}
    let blinding:[u8;32]=plain[..32].try_into().unwrap();let to=ShieldedAddress::from_bytes(plain[32+TERMS_BYTES..].try_into().unwrap()).ok()?;
    let who=p.w.iter().position(|w|w.address==to)?;let order=Order::read(&plain[32..32+TERMS_BYTES],who)?;if !in_field(&blinding)||order.hash(p)!=e.ring_data_hash{return None}
    let n=note(owner,key,mint,e.amount,index,blinding,Some((&order,p)));(n.utxo_hash==*leaf).then_some((n,order))
}

/// The addresses every instruction of this gate names.
struct Env{app:Pubkey,spp:Pubkey,sys:Pubkey,tree:Pubkey,sol:Pubkey,token:Pubkey,ring_auth:Pubkey,config:Pubkey}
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
/// Stages a payload on a copy of the world: the stage is opened with the first chunk, and the rest follows in
/// order. Returns the world, the digest and the number of writes after the opening.
fn stage(m:&Mollusk,e:&Env,a:&Accounts,owner:&Pubkey,payload:&[u8],expiry:u64)->(Accounts,[u8;32],usize){
    let digest=digest_of(payload);let head=payload.len().min(CHUNK);let mut b=run(m,&begin(e,owner,&digest,expiry,payload.len(),&payload[..head]),a,"stage begin").0;let mut writes=0;
    for (i,chunk) in payload[head..].chunks(CHUNK).enumerate(){b=run(m,&write(e,owner,&digest,head+i*CHUNK,chunk),&b,"stage write").0;writes+=1;}
    (b,digest,writes)
}
/// The pool's ring_transact accounts as its SDK lists them for the ring: payer, output tree, pool program, system,
/// the ring's address, input tree, one nullifier record per input, then the owners that sign.
fn pool_accounts(e:&Env,payer:&Pubkey,owners:Vec<Pubkey>,data:&TransactIxData)->Vec<AccountMeta>{
    let ix=RingTransact{payer:*payer,input_trees:vec![e.tree],output_tree:e.tree,ring_program_id:e.app,owner_signers:owners,interface_transfer_accounts:vec![],data:data.clone()}.instruction();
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
/// Where two byte strings first differ, if they do.
fn differ(a:&[u8],b:&[u8])->Option<usize>{if a.len()!=b.len(){return Some(a.len().min(b.len()))}a.iter().zip(b).position(|(x,y)|x!=y)}
fn limb_bytes(k:&[u8])->[u8;64]{let mut o=[0u8;64];o[..16].copy_from_slice(&k[..16]);o[32..48].copy_from_slice(&k[16..]);o}
/// A market account right after its creation, byte for byte.
#[allow(clippy::too_many_arguments)]
fn created_image(p:&Parties,k:&Market,creator:&Pubkey,prior:&[u8;32],anchors:&[[u8;32];2],slot:u64)->Vec<u8>{
    let (_,_,_,name,symbol,link)=MARKETS[k.index];let mut d=vec![0u8;P_LEN];d[..8].copy_from_slice(b"GHOSTMK5");
    d[P_CONFIG..P_CONFIG+64].copy_from_slice(&limb_bytes(k.solana.as_ref()));d[P_CONFIG+64..P_CONFIG+128].copy_from_slice(&limb_bytes(&k.base));d[P_CONFIG+128..P_CONFIG+160].copy_from_slice(&le(ring()));
    d[P_CONFIG+160..P_CONFIG+168].copy_from_slice(&k.bps.to_le_bytes());d[P_CONFIG+192..P_CONFIG+224].copy_from_slice(&le(p.owner_hash(CREATOR)));d[P_CONFIG+224..P_CONFIG+256].copy_from_slice(&le(p.owner_hash(PLATFORM)));
    d[P_STATE..P_ANCHORS].copy_from_slice(prior);d[P_ANCHORS..P_ANCHORS+32].copy_from_slice(&anchors[0]);d[P_ANCHORS+32..P_KEY].copy_from_slice(&anchors[1]);
    d[P_CREATED..P_CREATED+8].copy_from_slice(&slot.to_le_bytes());d[P_BUMP]=k.bump;d[P_LENGTHS..P_LENGTHS+3].copy_from_slice(&[name.len() as u8,symbol.len() as u8,link.len() as u8]);
    d[P_CREATOR..P_MINT].copy_from_slice(creator.as_ref());d[P_MINT..P_NAME].copy_from_slice(&k.base);
    d[P_NAME..P_NAME+name.len()].copy_from_slice(name.as_bytes());d[P_SYMBOL..P_SYMBOL+symbol.len()].copy_from_slice(symbol.as_bytes());d[P_LINK..P_LINK+link.len()].copy_from_slice(link.as_bytes());d
}
/// A market account after a transition, from the account before and the statement that was proven.
fn expected_after(before:&[u8],public:&[u8],slot:u64)->Vec<u8>{
    let at=|i:usize|&public[32*i..32*i+32];let mut d=before.to_vec();let version=n64(&before[P_VERSION..P_PHASE]);let phase_after=n64(&at(AT_PHASE+1)[..8]);
    d[P_VERSION..P_PHASE].copy_from_slice(&(version+1).to_le_bytes());d[P_PHASE..P_STATE].copy_from_slice(&phase_after.to_le_bytes());d[P_STATE..P_ANCHORS].copy_from_slice(at(AT_SUCCESSOR));
    d[P_ANCHORS..P_KEY].copy_from_slice(&public[32*(AT_ANCHORS+2)..32*(AT_ANCHORS+4)]);d[P_KEY..P_NONCE].copy_from_slice(at(AT_KEY+1));d[P_NONCE..P_CIPHER].copy_from_slice(at(AT_TX));
    d[P_CIPHER..P_SLOT].copy_from_slice(&public[32*AT_CHECKPOINT..32*(AT_CHECKPOINT+7)]);d[P_SLOT..P_CREATED].copy_from_slice(&slot.to_le_bytes());
    if version==0{d[P_OPENED..P_GRADUATED].copy_from_slice(&slot.to_le_bytes());}
    if phase_after!=n64(&before[P_PHASE..P_STATE]){d[P_GRADUATED..P_BUMP].copy_from_slice(&slot.to_le_bytes());}d
}

/// The simulated ledger with what this test expects of it: the tree as computed here, the rows it writes out.
struct Ledger{a:Accounts,st:MerkleTree<Poseidon>,nf_root:[u8;32],leaves:u64,history:u64,steps:usize,snap:PathBuf,tokens:Vec<(String,Pubkey)>,roles:Vec<(String,Pubkey)>,
    leaf_rows:String,op_rows:String,record_rows:String,lamport_rows:String,token_rows:String,account_rows:String,deposit_rows:String,scan_rows:String,stage_rows:String,ix_rows:String}
/// What a ring transaction is expected to do: who pays, who signs, which notes it spends and which it makes.
struct Expect<'a>{name:&'a str,slot:u64,door:&'a str,payer:(&'a str,Pubkey),signers:Vec<Pubkey>,inputs:&'a [WalletUtxo],opened:&'a [WalletUtxo]}
impl Ledger{
    /// Every instruction that ran: whom it named, what it carried, and what it did to each balance this test watches.
    fn record(&mut self,name:&str,slot:u64,ix:&Instruction,before:&Accounts,cu:u64){
        for (what,key) in &self.roles{writeln!(self.lamport_rows,"{name}\t{what}\t{}\t{}",peek(before,key).lamports,peek(&self.a,key).lamports).unwrap();}
        for (what,key) in &self.tokens{writeln!(self.token_rows,"{name}\t{what}\t{}\t{}",token(get(before,key)),token(get(&self.a,key))).unwrap();}
        for (j,k) in ix.accounts.iter().enumerate(){writeln!(self.account_rows,"{name}\t{j}\t{}\t{}\t{}",hex(k.pubkey.as_ref()),k.is_signer as u8,k.is_writable as u8).unwrap();}
        writeln!(self.ix_rows,"{}\t{slot}\t{name}\t{}\t{}\t{}\t{cu}",self.steps,hex(ix.program_id.as_ref()),ix.data.len(),ix.accounts.len()).unwrap();
        fs::write(self.snap.join(format!("{:03}-{name}.ix.bin",self.steps)),&ix.data).unwrap();self.steps+=1;
    }
    /// An instruction that moves no note: only `changed` may change.
    fn plain(&mut self,m:&Mollusk,ix:&Instruction,name:&str,slot:u64,changed:&[Pubkey])->u64{
        let before=self.a.clone();let (after,cu)=run(m,ix,&self.a,name);self.a=after;
        for (key,x) in &self.a{assert!(changed.contains(key)||peek(&before,key)==*x,"{name}: unexpected change to {key}");}
        self.record(name,slot,ix,&before,cu);cu
    }
    /// One ring deposit, held against the notes computed beforehand: they are the next leaves under one new root,
    /// the depositor paid exactly what was deposited and no fee, custody received it, and nothing else changed.
    /// `tokens` are the depositor's token account and the pool's vault of the one mint a deposit may hold.
    fn deposit(&mut self,m:&Mollusk,e:&Env,ix:&Instruction,name:&str,slot:u64,by:(&str,Pubkey),notes:&[&WalletUtxo],tokens:Option<(Pubkey,Pubkey)>)->u64{
        let before=self.a.clone();let (after,cu)=run(m,ix,&self.a,name);self.a=after;
        for n in notes{assert_eq!(n.leaf_index,self.leaves,"{name}: the leaf the plan gave this note");self.st.append(&n.utxo_hash).unwrap();writeln!(self.leaf_rows,"{}\t{slot}\t{name}\t{}",self.leaves,hex(&n.utxo_hash)).unwrap();self.leaves+=1;}self.history+=1;
        let (leaves,history,root,root_nf)=tree_state(&self.a,e.tree);assert_eq!((leaves,history,root,root_nf),(self.leaves,self.history,self.st.root(),self.nf_root),"{name}: the deposit made exactly the ring notes computed here");
        let lamports:u64=notes.iter().filter(|n|n.utxo.asset==Mint::SOL).map(|n|n.utxo.amount).sum();let units:u64=notes.iter().filter(|n|n.utxo.asset!=Mint::SOL).map(|n|n.utxo.amount).sum();
        assert_eq!((get(&before,&by.1).lamports-get(&self.a,&by.1).lamports,get(&self.a,&e.sol).lamports-get(&before,&e.sol).lamports,get(&self.a,&e.tree).lamports),(lamports,lamports,get(&before,&e.tree).lamports),"{name}: a deposit costs what it deposits, and no fee");
        let mut allowed=vec![e.tree,by.1,e.sol];
        match tokens{Some((from,vault))=>{assert_eq!((token(get(&before,&from))-token(get(&self.a,&from)),token(get(&self.a,&vault))-token(get(&before,&vault))),(units,units),"{name}: tokens");allowed.extend([from,vault]);}None=>assert_eq!(units,0)}
        for (key,x) in &self.a{assert!(allowed.contains(key)||peek(&before,key)==*x,"{name}: unexpected change to {key}");}
        fs::write(self.snap.join(format!("{:03}-{name}.tree.bin",self.steps)),&get(&self.a,&e.tree).data).unwrap();
        writeln!(self.deposit_rows,"{name}\t{slot}\t{}\t{lamports}\t{units}\t{}\t{leaves}\t{history}\t{}\t{}\t{}\t{cu}",by.0,notes.len(),hex(&root),ix.data.len(),ix.accounts.len()).unwrap();
        self.record(name,slot,ix,&before,cu);
        println!("GHOST V49B RING DEPOSIT {name} by={} lamports={lamports} token_units={units} notes={} leaves={leaves} history={history} instruction_bytes={} accounts={} compute_units={cu}",by.0,notes.len(),ix.data.len(),ix.accounts.len());cu
    }
    /// Stages a door's payload on the ledger: the stage is opened with the first chunk, and the rest follows in
    /// order. Only the stage and its owner change, and the owner pays exactly the stage's rent.
    fn stage(&mut self,m:&Mollusk,e:&Env,name:&str,slot:u64,owner:(&str,Pubkey),payload:&[u8],expiry:u64)->[u8;32]{
        let digest=digest_of(payload);let key=stage_key(e,&owner.1,&digest);let rent=m.sysvars.rent.minimum_balance(ST_HEADER+payload.len());let had=get(&self.a,&owner.1).lamports;
        assert_eq!(peek(&self.a,&key),Account::default(),"{name}: a stage address is not pre-funded");
        let head=payload.len().min(CHUNK);let b=self.plain(m,&begin(e,&owner.1,&digest,expiry,payload.len(),&payload[..head]),&format!("{name}.begin"),slot,&[key,owner.1]);let mut w=0;let mut writes=0;
        for (i,chunk) in payload[head..].chunks(CHUNK).enumerate(){w+=self.plain(m,&write(e,&owner.1,&digest,head+i*CHUNK,chunk),&format!("{name}.write{i}"),slot,&[key]);writes+=1;}
        let s=get(&self.a,&key);assert_eq!((s.owner,s.data.len(),s.lamports,had-get(&self.a,&owner.1).lamports),(e.app,ST_HEADER+payload.len(),rent,rent),"{name}: the stage");
        assert_eq!((&s.data[..8],&s.data[8..40],&s.data[40..72],n64(&s.data[72..80]),&s.data[ST_HEADER..]),(&b"GHOSTST5"[..],owner.1.as_ref(),&digest[..],expiry,payload),"{name}: the stage holds the payload");
        writeln!(self.stage_rows,"{name}\t{slot}\t{}\t{}\t{}\t{}\t{writes}\t{rent}\t{b}\t{w}",owner.0,hex(key.as_ref()),hex(&digest),payload.len()).unwrap();
        fs::write(self.snap.join(format!("{:03}-{name}.payload.bin",self.steps)),payload).unwrap();digest
    }
    /// Runs one ring transaction and holds the result against everything computed beforehand: one nullifier record
    /// per input, the outputs appended as the next leaves, one new root, custody untouched, the payer charged the
    /// tree fee, and nothing else changed except what the door itself changes: `stage` is the stage a door closes
    /// (its rent returns to the payer) and `market` the market account a transition writes, with its image after.
    #[allow(clippy::too_many_arguments)]
    fn transact(&mut self,m:&Mollusk,e:&Env,ix:&Instruction,proven:&TransactIxData,x:Expect,stage:Option<Pubkey>,market:Option<(Pubkey,Vec<u8>)>)->u64{
        let name=x.name;let nf_rent=m.sysvars.rent.minimum_balance(11);let fee=default_tree_fees().fee_per_tree;
        assert_eq!(ix.accounts.iter().filter(|k|k.is_signer).map(|k|k.pubkey).collect::<HashSet<_>>(),x.signers.iter().copied().collect::<HashSet<_>>(),"{name}: who signs the transaction");
        assert_eq!(proven.inputs.len(),x.inputs.len());assert_eq!(proven.outputs.len(),x.opened.len());assert_eq!(proven.tree_contexts.len(),1);assert_eq!(u64::from(proven.tree_contexts[0].utxo_tree_root_index),self.history,"{name}: proven against the newest root");
        for (j,n) in x.inputs.iter().enumerate(){assert_eq!(proven.inputs[j].nullifier_hash,n.nullifier,"{name}: nullifier {j}");}
        for (j,n) in x.opened.iter().enumerate(){assert_eq!(proven.outputs[j].utxo_hash,n.utxo_hash,"{name}: output {j}");}
        let records:Vec<Pubkey>=proven.inputs.iter().map(|n|pda::nullifier_pda(&e.tree,&n.nullifier_hash).0).collect();
        for r in &records{assert_eq!(peek(&self.a,r),Account::default(),"{name}: nullifier record addresses are not pre-funded");}
        let returned=stage.map(|s|get(&self.a,&s).lamports).unwrap_or(0);
        let before=self.a.clone();let (after,cu)=run(m,ix,&self.a,name);self.a=after;
        for (j,r) in records.iter().enumerate(){let k=get(&self.a,r);assert_eq!((k.owner,k.data.len(),k.lamports),(e.spp,11,nf_rent));
            writeln!(self.record_rows,"{name}\t{j}\t{}\t{}\t{}\t{}",hex(r.as_ref()),hex(&proven.inputs[j].nullifier_hash),k.lamports,hex(&k.data)).unwrap();}
        for n in x.opened{assert_eq!(n.leaf_index,self.leaves,"{name}: the leaf the plan gave this note");self.st.append(&n.utxo_hash).unwrap();writeln!(self.leaf_rows,"{}\t{}\t{name}\t{}",self.leaves,x.slot,hex(&n.utxo_hash)).unwrap();self.leaves+=1;}self.history+=1;
        let (leaves,history,root,root_nf)=tree_state(&self.a,e.tree);assert_eq!((leaves,history,root,root_nf),(self.leaves,self.history,self.st.root(),self.nf_root),"{name}: the outputs appended, one root per operation");
        // Lamports, to the unit: the payer pays the tree fee and gets the stage's rent back, the tree funds the
        // records, custody does not move.
        assert_eq!(get(&before,&x.payer.1).lamports+returned-get(&self.a,&x.payer.1).lamports,fee,"{name}: what the payer paid");
        assert_eq!(get(&self.a,&e.tree).lamports as i128-get(&before,&e.tree).lamports as i128,fee as i128-(records.len() as u64*nf_rent) as i128,"{name}: tree");
        assert_eq!(get(&before,&e.sol),get(&self.a,&e.sol),"{name}: custody");
        let mut allowed:HashSet<Pubkey>=[x.payer.1,e.tree].into_iter().chain(records.iter().copied()).collect();
        if let Some(s)=stage{assert_eq!(*get(&self.a,&s),Account::default(),"{name}: the stage is closed and its address is empty again");allowed.insert(s);}
        if let Some((key,image))=&market{assert_eq!(differ(&get(&self.a,key).data,image),None,"{name}: the market account after (first byte that differs)");assert_eq!((get(&self.a,key).lamports,get(&self.a,key).owner),(get(&before,key).lamports,e.app));allowed.insert(*key);
            fs::write(self.snap.join(format!("{:03}-{name}.market.bin",self.steps)),image).unwrap();}
        for (key,v) in &self.a{assert!(allowed.contains(key)||peek(&before,key)==*v,"{name}: unexpected change to {key}");}
        fs::write(self.snap.join(format!("{:03}-{name}.tree.bin",self.steps)),&get(&self.a,&e.tree).data).unwrap();
        let tags:Vec<String>=proven.outputs.iter().map(|o|match o.owner_tag{OwnerTag::Inline(t)=>hex(&t),OwnerTag::Account(n)=>format!("account{n}")}).collect();
        writeln!(self.op_rows,"{name}\t{}\t{}\t{}\t{}\t{}\t{}\t{leaves}\t{history}\t{}\t{}\t{}\t{cu}\t{}",x.slot,x.door,x.payer.0,x.signers.len(),x.inputs.len(),x.opened.len(),hex(&root),ix.data.len(),ix.accounts.len(),tags.join(",")).unwrap();
        self.record(name,x.slot,ix,&before,cu);
        println!("GHOST V49B RING TRANSACT {name} door={} payer={} signers={} inputs={} outputs={} leaves={leaves} history={history} instruction_bytes={} accounts={} compute_units={cu}",x.door,x.payer.0,x.signers.len(),x.inputs.len(),x.opened.len(),ix.data.len(),ix.accounts.len());cu
    }
}
/// Proves one ring transaction against the tree as the ledger holds it now, and says how long the proof took. With
/// `hidden` the proof is on the anonymous rail and that owner signs inside it; without, the owners sign.
fn prove_op(name:&str,prover:&ProverClient,l:&Ledger,nf:&IndexedMerkleTree<Poseidon,usize>,inputs:&[WalletUtxo],built:&Built,hidden:Option<&Wallet>,keys:&Keys)->TransactIxData{
    let shape=built.proof_inputs.check_shape().unwrap();let started=std::time::Instant::now();
    let data=prove_ring(prover,&built.proof_inputs,&spend_proofs(inputs,&l.st,l.history,nf,l.nf_root),hidden,keys);
    assert_eq!(data.private_tx_hash,built.hash,"{name}: the prover's private transaction hash is the plan's");
    println!("GHOST V49B PROVED {name} rail={} shape={}x{} seconds={:.1}",if hidden.is_some(){"anonymous"}else{"owner_signed"},shape.n_inputs(),shape.n_outputs(),started.elapsed().as_secs_f64());data
}

/// One more witness that is valid and must never settle: after her buy order was filled, alice proves a refund of
/// the same order note, for the first slot after its last. The refund relation accepts it, because the order has
/// lapsed; the shielded pool refuses it, because the note was spent by the fill.
fn never_settled(p:&Parties,plan:&Plan)->Refund{
    let (order,spent)=plan.steps.iter().find_map(|s|match s{Step::Hidden{name,order,built,..} if name=="order_buy_a"=>Some((*order,built.opened[0].clone())),_=>None}).unwrap();
    refund_of("t300_refund_of_a_filled_order",&order,&spent,p,&plan.markets[0],order.expiry+2,order.expiry+1,&p.w[RELAYER].solana,prf_bytes("transaction-seed",9_000),plan.leaves)
}
/// Stages a payload on a copy of the world and expects the door instruction built for its digest to be refused.
fn attempt(m:&Mollusk,e:&Env,a:&Accounts,owner:&Pubkey,payload:&[u8],expiry:u64,ix:&dyn Fn(&[u8;32])->Instruction,code:u32)->Result<u64,String>{
    let (b,digest,_)=stage(m,e,a,owner,payload,expiry);refuse(m,&ix(&digest),&b,code)
}

/// Phase 3: the plan under Mollusk, step by step, with every refusal beside it.
#[test]
fn ledger_run(){
    println!("V49B phase ledger_run");
    let c=PathBuf::from(std::env::var("GHOST_V49B_OUT").unwrap());let fx=c.join("fixtures");let snap=c.join("snapshots");fs::create_dir(&snap).unwrap();
    let p=Parties::new();let plan=plan(&p);let extra=never_settled(&p,&plan);
    // The witnesses settled below are the ones the first phase exported and the circuit tool proved: on the wire a
    // proof is 256 bytes and then the statement of its witness.
    let wire=|name:&str,fields:usize,public:&[u8]|->Vec<u8>{
        let w=fs::read(c.join("export").join(name).join("instruction_data.bin")).unwrap();assert_eq!(w.len(),PROOF_BYTES+32*fields,"{name}: proof on the wire");
        assert_eq!(&w[PROOF_BYTES..],public,"{name}: the statement the circuit tool proved");assert_eq!(fs::read(fx.join(format!("{name}.public.le"))).unwrap(),public,"{name}: the statement the first phase exported");w
    };
    let wires:Vec<Vec<u8>>=plan.ops.iter().map(|o|wire(&o.name,FIELDS,&statement(&o.app))).collect();
    let refund_wires:Vec<Vec<u8>>=plan.refunds.iter().map(|r|wire(&r.name,REFUND_FIELDS,&refund_statement(&r.app))).collect();
    let extra_wire=wire(&extra.name,REFUND_FIELDS,&refund_statement(&extra.app));
    let w=&p.w;let (creator,platform,service)=(&w[CREATOR],&w[PLATFORM],&w[SERVICE]);
    let (relayer,funder,governance,stranger)=(w[RELAYER].solana,w[FUNDER].solana,w[GOVERNANCE].solana,w[STRANGER].solana);
    let app=Pubkey::new_from_array(RING);let spp=Pubkey::new_from_array(SHIELDED_POOL_PROGRAM_ID);let sys=Pubkey::default();let tree=pda::tree(0);let sol=pda::sol_interface();let token_pid=pda::spl_token_program_id();let auth=pda::shielded_pool_cpi_authority();
    let ring_auth=pda::ring_auth(&app).0;let config=pda::protocol_config();let e=Env{app,spp,sys,tree,sol,token:token_pid,ring_auth,config};
    let mint_keys:Vec<Pubkey>=MARKETS.iter().map(|x|Pubkey::new_from_array(x.2)).collect();let vaults:Vec<Pubkey>=mint_keys.iter().map(pda::spl_interface).collect();
    let creator_tokens:Vec<Pubkey>=mint_keys.iter().map(|k|pda::associated_token_address(&creator.solana,k)).collect();
    for k in &plan.markets{assert_eq!(Pubkey::find_program_address(&[POOL_SEED,&k.base],&app),(k.solana,k.bump));}
    let elf=fs::read(c.join("sbf/ghost_atomic_cpi_gate.so")).unwrap();let token_elf=fs::read(c.join("token.so")).unwrap();
    let mut m=Mollusk::default();m.compute_budget.compute_unit_limit=1_400_000;at(&mut m,100);
    // The same program bytes at another address, for one refusal: this build runs as the ring's program and as nothing else.
    let copy=Pubkey::new_from_array([85;32]);m.add_program_with_loader_and_elf(&copy,&LOADER_V3,&elf);
    m.add_program_with_loader_and_elf(&spp,&LOADER_V3,&fs::read(c.join("spp.so")).unwrap());m.add_program_with_loader_and_elf(&token_pid,&LOADER_V2,&token_elf);m.add_program_with_loader_and_elf(&app,&LOADER_V3,&elf);
    let rent_sysvar=m.sysvars.rent.clone();let rent=move|n:usize|rent_sysvar.minimum_balance(n);let (rent0,nf_rent,ring_rent,market_rent,tree_rent)=(rent(0),rent(11),rent(RingConfig::SIZE),rent(P_LEN),rent(tree_account_size()));let fee=default_tree_fees().fee_per_tree;
    // The shielded tree, empty, as the pool initializes it.
    let mut data=vec![0;tree_account_size()];let st=MerkleTree::<Poseidon>::new(STATE_TREE_HEIGHT,0);
    let nf_root={let mut t=TreeAccount::init(&mut data,TREE_ACCOUNT_DISCRIMINATOR,STATE_HEIGHT as u8,tree.to_bytes(),0,nullifier_tree_params(),default_tree_fees()).unwrap();assert_eq!(t.utxo_tree().root(),st.root());t.get_nullifier_tree_root(0).unwrap()};
    let nf=IndexedMerkleTree::<Poseidon,usize>::new_with_next_value(NULLIFIER_TREE_HEIGHT,0,BigUint::parse_bytes(BN254_MODULUS_DEC.as_bytes(),10).unwrap()-1u32).unwrap();assert_eq!(nf.root(),nf_root);
    // The pool's protocol config, as a pool whose governance decides which rings may work: ring activation is not
    // open to all, and the ring-activation authority is the synthetic governance key.
    let protocol={let mut d=vec![0u8;ProtocolConfig::SIZE];d[0]=PROTOCOL_CONFIG;for (i,k) in [[201u8;32],[202;32],[203;32],governance.to_bytes(),[204;32]].iter().enumerate(){d[1+32*i..33+32*i].copy_from_slice(k);}
        d[164..166].copy_from_slice(&1u16.to_le_bytes());let x=ProtocolConfig::from_account_bytes(&d).unwrap();assert!(!x.allows_permissionless_ring_activation()&&!x.allows_permissionless_spl_interface_creation());assert_eq!(x.ring_creation_authority.to_bytes(),governance.to_bytes());d};
    const WALLET:u64=400_000_000_000;
    let mut a:Accounts=vec![(tree,acct(spp,data,tree_rent+10_000_000_000)),(spp,create_program_account_loader_v3(&spp)),keyed_account_for_system_program(),(sol,acct(sys,vec![],rent0)),(auth,acct(sys,vec![],rent0)),
        (token_pid,create_program_account_loader_v2(&token_elf)),(app,create_program_account_loader_v3(&app)),(config,acct(spp,protocol.clone(),rent(ProtocolConfig::SIZE)))];
    for x in w.iter(){a.push((x.solana,acct(sys,vec![],WALLET)));}
    for i in 0..3{a.push((mint_keys[i],acct(token_pid,vec![0;82],rent(82))));a.push((vaults[i],acct(token_pid,vec![0;165],rent(165))));a.push((creator_tokens[i],acct(token_pid,vec![0;165],rent(165))));}
    assert_eq!(a.iter().map(|(k,_)|*k).collect::<HashSet<_>>().len(),a.len());
    let mut refusals=Refusals{rows:String::new(),count:0};
    let rw=|k|AccountMeta::new(k,false);let ro=|k|AccountMeta::new_readonly(k,false);let tx=|accounts,data|Instruction{program_id:token_pid,accounts,data};
    // The three tokens: six decimals, the whole supply minted to their creator, who still holds the mint authority.
    // The pool's vault for each is put in place by the test.
    let mint_setup=|m:&Mollusk,a:&Accounts,mint:Pubkey,vault:Pubkey,tokens:Pubkey,decimals:u8,supply:u64,freeze:Option<Pubkey>|->Accounts{
        let cr=creator.solana;let mut d=vec![20,decimals];d.extend_from_slice(cr.as_ref());match freeze{Some(k)=>{d.push(1);d.extend_from_slice(k.as_ref());}None=>d.push(0)}let mut a=run(m,&tx(vec![rw(mint)],d),a,"initialize_mint").0;
        for (k,owner) in [(vault,auth),(tokens,cr)]{let mut d=vec![18];d.extend_from_slice(owner.as_ref());a=run(m,&tx(vec![rw(k),ro(mint)],d),&a,"initialize_token_account").0;}
        let mut d=vec![7];d.extend_from_slice(&supply.to_le_bytes());run(m,&tx(vec![rw(mint),rw(tokens),AccountMeta::new_readonly(cr,true)],d),&a,"mint_the_supply").0
    };
    for i in 0..3{a=mint_setup(&m,&a,mint_keys[i],vaults[i],creator_tokens[i],6,SUPPLY,None);}
    let roles:Vec<(String,Pubkey)>=ROLES.iter().zip(w.iter()).map(|(r,x)|(r.0.to_string(),x.solana)).chain([("tree".to_string(),tree),("custody".to_string(),sol),("ring_account".to_string(),ring_auth)]).chain(plan.markets.iter().map(|k|(format!("market_{}",k.label),k.solana))).collect();
    let tokens:Vec<(String,Pubkey)>=(0..3).flat_map(|i|[(format!("creator_tokens_{}",MARKETS[i].0),creator_tokens[i]),(format!("vault_{}",MARKETS[i].0),vaults[i])]).collect();
    let mut l=Ledger{a,st,nf_root,leaves:0,history:0,steps:0,snap:snap.clone(),tokens,roles,leaf_rows:String::new(),op_rows:String::new(),record_rows:String::new(),lamport_rows:String::new(),token_rows:String::new(),account_rows:String::new(),
        deposit_rows:String::new(),scan_rows:String::new(),stage_rows:String::new(),ix_rows:String::new()};
    let register=|payer:Pubkey|Instruction{program_id:app,accounts:vec![AccountMeta::new(payer,true),ro(config),rw(ring_auth),ro(sys),ro(spp)],data:vec![1]};
    let activation=|by:Pubkey,active:bool,rail:bool|Instruction{program_id:spp,accounts:vec![AccountMeta::new_readonly(by,true),ro(config),rw(ring_auth)],data:vec![tag::SET_RING_ACTIVATION,active as u8,rail as u8]};
    let deposit=|depositor:Pubkey,entries:Vec<RingAssetDeposit>|{let ix=RingDeposit{tree,depositor,ring_program_id:app,deposits:entries}.instruction().unwrap();assert_eq!((ix.program_id,ix.data[0]),(app,tag::RING_DEPOSIT));
        assert_eq!(ix.accounts.iter().filter(|x|x.is_signer).map(|x|x.pubkey).collect::<Vec<_>>(),vec![depositor]);let mut data=vec![2];data.extend_from_slice(&ix.data);Instruction{program_id:app,accounts:ix.accounts,data}};
    // The ring's account at the pool, byte for byte: discriminator, ring authority (zero), ring program, the authority
    // rail, paused, activated, bump.
    let ring_bump=pda::ring_auth(&app).1;
    let ring_image=|active:bool,rail:bool|{let mut d=vec![0u8;RingConfig::SIZE];d[0]=RING_CONFIG;d[33..65].copy_from_slice(&RING);d[65]=rail as u8;d[67]=active as u8;d[68]=ring_bump;d};
    // A ring deposit names an amount and an asset in public, and not its recipient: it carries the hash of the owner
    // with a blinding the recipient chose. The tag is whatever the depositor writes.
    let entry=|to:&ShieldedAddress,view_tag:[u8;32],asset:DepositAsset,amount:u64,blinding:[u8;32],n:u64|{let mut u=prf_bytes("deposit-ephemeral",n);u[31]&=0x7f;
        RingAssetDeposit{asset,view_tag,owner_utxo_hash:owner_utxo_hash(&to.owner_hash().unwrap(),&blinding).unwrap(),amount,ring_data_hash:[0;32],encrypted:EncryptedRingDepositData{tx_viewing_pk:*X25519Pubkey::from_u(u).unwrap().as_bytes(),salt:[0;16],ciphertext:Vec::new()}}};
    let all_mints:Vec<Mint>=std::iter::once(Mint::SOL).chain(plan.markets.iter().map(|k|k.mint)).collect();
    let asset_name=|mint:&Mint|if *mint==Mint::SOL{"sol".to_string()}else{plan.markets.iter().find(|k|k.mint==*mint).unwrap().label.to_string()};

    // ---------- 100 and 102: the program registers as a ring, and the pool's governance activates the ring ----------
    refusals.add("an_instruction_this_program_does_not_have",7400,"nothing",100,refuse(&m,&Instruction{program_id:app,accounts:vec![AccountMeta::new(platform.solana,true)],data:vec![10]},&l.a,7400));
    refusals.add("an_instruction_without_a_byte",7400,"nothing",100,refuse(&m,&Instruction{program_id:app,accounts:vec![AccountMeta::new(platform.solana,true)],data:vec![]},&l.a,7400));
    {let mut world=l.a.clone();world.push((copy,create_program_account_loader_v3(&copy)));let ring_of_copy=pda::ring_auth(&copy).0;
        refusals.add("the_program_at_another_address",7400,"nothing",100,refuse(&m,&Instruction{program_id:copy,accounts:vec![AccountMeta::new(platform.solana,true),ro(config),rw(ring_of_copy),ro(sys),ro(spp)],data:vec![1]},&world,7400));}
    refusals.add("registration_with_data_after_its_byte",7401,"nothing",100,refuse(&m,&{let mut ix=register(platform.solana);ix.data.push(0);ix},&l.a,7401));
    refusals.add("registration_with_an_account_too_many",7401,"nothing",100,refuse(&m,&{let mut ix=register(platform.solana);ix.accounts.push(ro(stranger));ix},&l.a,7401));
    refusals.add("registration_without_a_signature",7401,"nothing",100,refuse(&m,&{let mut ix=register(platform.solana);ix.accounts[0].is_signer=false;ix},&l.a,7401));
    refusals.add("registration_with_another_system_program",7401,"nothing",100,refuse(&m,&{let mut ix=register(platform.solana);ix.accounts[3]=ro(stranger);ix},&l.a,7401));
    let cu=l.plain(&m,&register(platform.solana),"registration",100,&[ring_auth,platform.solana]);
    assert_eq!(get(&l.a,&ring_auth).owner,spp);assert_eq!(get(&l.a,&ring_auth).data,ring_image(false,false),"the ring's account as registered");assert_eq!(get(&l.a,&ring_auth).lamports,ring_rent);
    fs::write(snap.join("registration.ring.bin"),&get(&l.a,&ring_auth).data).unwrap();
    println!("GHOST V49B RING REGISTERED program={} account_bytes={} activated=false authority_rail=false ring_authority=none compute_units={cu}",hex(app.as_ref()),RingConfig::SIZE);
    at(&mut m,102);
    let cu=l.plain(&m,&activation(governance,true,false),"activation",102,&[ring_auth]);
    assert_eq!(get(&l.a,&ring_auth).data,ring_image(true,false),"the ring's account once activated");
    fs::write(snap.join("activation.ring.bin"),&get(&l.a,&ring_auth).data).unwrap();
    println!("GHOST V49B RING ACTIVATED by=governance activated=true authority_rail=false compute_units={cu}");

    // What the service took from the ledger, what each wallet found there, and what the run measured.
    let mut book:Vec<(WalletUtxo,Order)>=Vec::new();let mut held:Vec<Vec<WalletUtxo>>=(0..ROLES.len()).map(|_|Vec::new()).collect();
    let mut note_rows=String::new();let mut market_rows=String::new();let mut measure_rows=String::new();
    let (mut proofs,mut opened_by_result,mut reopened,mut deposits,mut hidden_orders,mut public_orders,mut handed_over)=(0usize,0usize,0usize,0usize,0usize,0usize,0usize);
    let prover=local_prover();
    // Who reads an output slot of a ring transaction: every holder of a viewing key tries it. The service scans for
    // the three market addresses, the others for themselves; the stranger must find nothing.
    let handed=[ALICE,BOB];
    let readers=|d:&TransactIxData,slot:usize,index:u64|->Vec<(String,WalletUtxo,Option<Order>)>{
        let mut v:Vec<(String,WalletUtxo,Option<Order>)>=plan.markets.iter().filter_map(|k|scan(&p,service,&k.address,&k.key,&handed,&all_mints,d,slot,index).map(|(n,o)|(format!("service_for_{}",k.label),n,o))).collect();
        for i in [CREATOR,PLATFORM,ALICE,BOB,STRANGER]{if let Some((n,o))=scan(&p,&w[i],&w[i].address,&w[i].key,&[],&all_mints,d,slot,index){v.push((ROLES[i].0.to_string(),n,o));}}v
    };
    for step in &plan.steps{match step{
        // ---------- a market is created by whoever holds the mint authority, who gives it up ----------
        Step::Create{market,slot}=>{
            at(&mut m,*slot);let k=&plan.markets[*market];let label=k.label;let (_,_,_,name,symbol,link)=MARKETS[*market];let opening=plan.ops.iter().find(|o|o.market==*market&&o.row.op==OPEN).unwrap();
            let prior=le(opening.app.prior);let anchors=[rev(&plan.creation[*market][0].utxo_hash),rev(&plan.creation[*market][1].utxo_hash)];let owner_hash=le(p.owner_hash(CREATOR));let mint=mint_keys[*market];
            assert_eq!([opening.app.anchors[0],opening.app.anchors[1]],[field(&plan.creation[*market][0].utxo_hash),field(&plan.creation[*market][1].utxo_hash)]);
            let make=|bps:u16,name:&[u8],symbol:&[u8],link:&[u8]|create(&e,&k.solana,&creator.solana,&mint,bps,&owner_hash,&prior,&anchors,name,symbol,link);
            let ix=make(k.bps as u16,name.as_bytes(),symbol.as_bytes(),link.as_bytes());
            if *market==0{
                let at_what="no market";let mut no=|name:&str,code:u32,ix:Instruction,world:&Accounts|refusals.add(name,code,at_what,*slot,refuse(&m,&ix,world,code));
                no("create_with_a_fee_that_is_no_tier",7410,make(250,name.as_bytes(),symbol.as_bytes(),link.as_bytes()),&l.a);
                no("create_without_a_name",7410,make(300,b"",symbol.as_bytes(),link.as_bytes()),&l.a);
                no("create_with_a_name_too_long",7410,make(300,&[b'a';33],symbol.as_bytes(),link.as_bytes()),&l.a);
                no("create_with_a_control_character_in_the_name",7410,make(300,b"Ghost\tThree",symbol.as_bytes(),link.as_bytes()),&l.a);
                no("create_without_a_symbol",7410,make(300,name.as_bytes(),b"",link.as_bytes()),&l.a);
                no("create_with_a_symbol_too_long",7410,make(300,name.as_bytes(),b"GHOSTTHREEE",link.as_bytes()),&l.a);
                no("create_with_a_symbol_in_small_letters",7410,make(300,name.as_bytes(),b"ghost",link.as_bytes()),&l.a);
                no("create_with_a_link_too_long",7410,make(300,name.as_bytes(),symbol.as_bytes(),&[b'a';201]),&l.a);
                no("create_with_a_control_character_in_the_link",7410,make(300,name.as_bytes(),symbol.as_bytes(),b"https://example.invalid/\n"),&l.a);
                no("create_with_a_name_that_is_not_text",7410,make(300,&[0xff,0xfe,0xfd],symbol.as_bytes(),link.as_bytes()),&l.a);
                no("create_with_bytes_after_the_link",7410,{let mut ix=ix.clone();ix.data.push(b'x');ix},&l.a);
                no("create_with_data_cut_short",7410,{let mut ix=ix.clone();ix.data.truncate(100);ix},&l.a);
                no("create_with_an_account_too_many",7410,{let mut ix=ix.clone();ix.accounts.push(ro(stranger));ix},&l.a);
                // A value that is no field element can be named by no proof.
                let modulus:[u8;32]={let mut b=[0u8;32];let v=BigUint::parse_bytes(BN254_MODULUS_DEC.as_bytes(),10).unwrap().to_bytes_le();b[..v.len()].copy_from_slice(&v);b};
                no("create_with_an_owner_hash_that_is_no_field_element",7416,create(&e,&k.solana,&creator.solana,&mint,300,&modulus,&prior,&anchors,name.as_bytes(),symbol.as_bytes(),link.as_bytes()),&l.a);
                no("create_with_a_state_hash_that_is_no_field_element",7416,create(&e,&k.solana,&creator.solana,&mint,300,&owner_hash,&[255;32],&anchors,name.as_bytes(),symbol.as_bytes(),link.as_bytes()),&l.a);
                no("create_without_the_creators_signature",7411,{let mut ix=ix.clone();ix.accounts[1].is_signer=false;ix},&l.a);
                no("create_with_another_token_program",7411,{let mut ix=ix.clone();ix.accounts[3]=ro(spp);ix},&l.a);
                no("create_with_the_mint_not_writable",7411,{let mut ix=ix.clone();ix.accounts[2]=ro(mint);ix},&l.a);
                no("create_with_another_system_program",7411,{let mut ix=ix.clone();ix.accounts[4]=ro(spp);ix},&l.a);
                no("create_with_the_market_not_writable",7426,{let mut ix=ix.clone();ix.accounts[0]=ro(k.solana);ix},&l.a);
                no("create_with_a_note_that_is_no_field_element",7416,create(&e,&k.solana,&creator.solana,&mint,300,&owner_hash,&prior,&[anchors[0],[255;32]],name.as_bytes(),symbol.as_bytes(),link.as_bytes()),&l.a);
                no("create_by_somebody_who_cannot_mint",7413,create(&e,&k.solana,&stranger,&mint,300,&owner_hash,&prior,&anchors,name.as_bytes(),symbol.as_bytes(),link.as_bytes()),&l.a);
                no("create_at_the_address_of_another_mint",7414,{let mut ix=ix.clone();ix.accounts[0]=rw(plan.markets[1].solana);ix},&l.a);
                // Mints that are no launch mints: other decimals, another supply, somebody able to freeze. Each on a
                // copy of the world with a mint of its own.
                for (name,decimals,supply,freeze,seed) in [("create_for_a_mint_of_nine_decimals",9u8,SUPPLY,None,91u8),("create_for_a_mint_with_another_supply",6,SUPPLY-1,None,92),("create_for_a_mint_somebody_can_freeze",6,SUPPLY,Some(stranger),93)]{
                    let other=Pubkey::new_from_array([seed;32]);let (vault,tokens)=(pda::spl_interface(&other),pda::associated_token_address(&creator.solana,&other));let mut world=l.a.clone();
                    for key in [other,vault,tokens]{world.push((key,acct(token_pid,vec![0;if key==other{82}else{165}],rent(if key==other{82}else{165}))));}
                    let world=mint_setup(&m,&world,other,vault,tokens,decimals,supply,freeze);let address=Pubkey::find_program_address(&[POOL_SEED,other.as_ref()],&app).0;
                    no(name,7412,create(&e,&address,&creator.solana,&other,300,&owner_hash,&prior,&anchors,b"Other",b"OTHER",b""),&world);
                }
                // A mint of another program, with the bytes of a launch mint.
                {let other=Pubkey::new_from_array([94;32]);let mut world=l.a.clone();let mut image=get(&l.a,&mint).clone();image.owner=spp;world.push((other,image));let address=Pubkey::find_program_address(&[POOL_SEED,other.as_ref()],&app).0;
                    no("create_for_a_mint_of_another_token_program",7412,create(&e,&address,&creator.solana,&other,300,&owner_hash,&prior,&anchors,b"Other",b"OTHER",b""),&world);}
                // Accounts of the token program that are no mint, though their first bytes read like this one: a longer
                // account, and a mint that was never initialized.
                for (name,seed,image) in [("create_for_a_token_account_that_reads_like_a_mint",95u8,{let mut x=get(&l.a,&mint).clone();x.data.resize(165,0);x.lamports=rent(165);x}),("create_for_a_mint_that_is_not_initialized",96,{let mut x=get(&l.a,&mint).clone();x.data[45]=0;x})]{
                    let other=Pubkey::new_from_array([seed;32]);let mut world=l.a.clone();world.push((other,image));let address=Pubkey::find_program_address(&[POOL_SEED,other.as_ref()],&app).0;
                    no(name,7412,create(&e,&address,&creator.solana,&other,300,&owner_hash,&prior,&anchors,b"Other",b"OTHER",b""),&world);
                }
            }
            assert_eq!(peek(&l.a,&k.solana),Account::default(),"create_{label}: a market address is not pre-funded");
            let cu=l.plain(&m,&ix,&format!("create_{label}"),*slot,&[k.solana,creator.solana,mint]);
            let image=created_image(&p,k,&creator.solana,&prior,&anchors,*slot);let acc=get(&l.a,&k.solana);assert_eq!((acc.owner,acc.lamports,differ(&acc.data,&image)),(app,market_rent,None),"create_{label}: the market account as created (first byte that differs)");
            let mint_after=get(&l.a,&mint);assert_eq!((&mint_after.data[..4],n64(&mint_after.data[36..44])),(&[0u8;4][..],SUPPLY),"create_{label}: nobody can mint any more, and the supply is whole");
            fs::write(snap.join(format!("{:03}-create_{label}.market.bin",l.steps-1)),&image).unwrap();writeln!(market_rows,"create_{label}\t{slot}\t{label}\t0\t0\t{}",hex(&Sha256::hash(&image).unwrap())).unwrap();
            writeln!(measure_rows,"create_{label}\tcreate\t{}\t{}\t{cu}",ix.data.len(),ix.accounts.len()).unwrap();
            println!("GHOST V49B MARKET CREATED {label} fee_bps={} address={} account_bytes={P_LEN} mint_authority=none instruction_bytes={} compute_units={cu}",k.bps,hex(k.solana.as_ref()),ix.data.len());
            if *market==0{
                refusals.add("create_a_second_market_for_the_same_mint",7414,"t300 created",*slot,refuse(&m,&ix,&l.a,7414));
                // Nothing moves a market's notes before it is opened, and a stage is nobody's but its owner's.
            }
        }
        // ---------- its creator deposits the whole supply and one lamport for the market's address ----------
        Step::Supply{market,slot}=>{
            at(&mut m,*slot);let k=&plan.markets[*market];let [supply,dust]=&plan.creation[*market];let mint=mint_keys[*market];
            let entries=vec![entry(&k.address,prf_bytes("creation-tag",2*(*market as u64)),DepositAsset::Spl(DepositSplAccounts{mint,user_token:creator_tokens[*market],token_program:token_pid}),SUPPLY,supply.utxo.blinding,2*(*market as u64)),
                entry(&k.address,prf_bytes("creation-tag",2*(*market as u64)+1),DepositAsset::Sol,DUST,dust.utxo.blinding,2*(*market as u64)+1)];
            let ix=deposit(creator.solana,entries);
            if *market==0{
                refusals.add("deposit_door_asked_for_a_ring_transact",7403,"t300 created",*slot,refuse(&m,&{let mut x=ix.clone();x.data[1]=tag::RING_TRANSACT;x},&l.a,7403));
                refusals.add("deposit_door_asked_for_a_default_ring_deposit",7403,"t300 created",*slot,refuse(&m,&{let mut x=ix.clone();x.data[1]=tag::DEPOSIT;x},&l.a,7403));
                refusals.add("deposit_door_with_nothing_after_its_byte",7403,"t300 created",*slot,refuse(&m,&{let mut x=ix.clone();x.data.truncate(1);x},&l.a,7403));
            }
            let cu=l.deposit(&m,&e,&ix,&format!("supply_{}",k.label),*slot,("creator",creator.solana),&[supply,dust],Some((creator_tokens[*market],vaults[*market])));deposits+=1;
            assert_eq!(token(get(&l.a,&creator_tokens[*market])),0,"the creator keeps nothing of the supply");
            for (n,what) in [(supply,"supply"),(dust,"lamport")]{writeln!(note_rows,"{}\tsupply_{}\tmarket_{}\t{}\t{}\t{}\t-\t{}\t{}\t{what}",n.leaf_index,k.label,k.label,asset_name(&n.utxo.asset),n.utxo.amount,hex(&n.utxo.blinding),hex(&n.utxo_hash),hex(&n.nullifier)).unwrap();}
            writeln!(measure_rows,"supply_{}\tdeposit\t{}\t{}\t{cu}",k.label,ix.data.len(),ix.accounts.len()).unwrap();
        }
        // ---------- a public wallet deposits a note for a hidden owner ----------
        Step::Fund{name,slot,to,note:n}=>{
            at(&mut m,*slot);let ix=deposit(funder,vec![entry(&w[*to].address,w[*to].keys.get_sender_view_tag(0).unwrap(),DepositAsset::Sol,n.utxo.amount,n.utxo.blinding,100+n.leaf_index)]);
            let cu=l.deposit(&m,&e,&ix,name,*slot,("funder",funder),&[n],None);deposits+=1;held[*to].push(n.clone());
            writeln!(note_rows,"{}\t{name}\t{}\tsol\t{}\t{}\t-\t{}\t{}\tfunding",n.leaf_index,ROLES[*to].0,n.utxo.amount,hex(&n.utxo.blinding),hex(&n.utxo_hash),hex(&n.nullifier)).unwrap();
            writeln!(measure_rows,"{name}\tdeposit\t{}\t{}\t{cu}",ix.data.len(),ix.accounts.len()).unwrap();
        }
        // ---------- an order from shielded notes: one proof, a relayer submits it, and nothing in it names its maker ----------
        Step::Hidden{name,slot,market,order,input,built,tags}=>{
            at(&mut m,*slot);let k=&plan.markets[*market];let maker=&w[order.who];let full=format!("{}_{name}",k.label);
            assert!(held[order.who].iter().any(|n|n.utxo_hash==input.utxo_hash&&n.nullifier==input.nullifier),"{full}: its maker found the note she spends on the ledger");
            let d=prove_op(&full,&prover,&l,&nf,std::slice::from_ref(input),built,Some(maker),&Keys(vec![&maker.key]));proofs+=1;
            let ix=plain_door(&e,&relayer,vec![],&d);assert!(matches!(d.circuit,CircuitId::AnonymousRingEddsa(1,2,_,_)));
            for j in 0..built.opened.len(){assert_eq!(d.outputs[j].owner_tag,OwnerTag::Inline(tags[j]));assert_eq!(&d.outputs[j].data.as_ref().unwrap()[BODY_KEY],&d.tx_viewing_pk[..]);}
            if name=="order_buy_a"{
                // The order as submitted, altered on its way. The proof holds every byte of it: who relays it cannot
                // change it. And the doors that are not for it.
                let altered=|f:&dyn Fn(&mut TransactIxData)|{let mut x=d.clone();f(&mut x);plain_door(&e,&relayer,vec![],&x)};
                for (case,code,ix) in [
                    ("order_with_another_note",7008,altered(&|x|x.outputs[0].utxo_hash[31]^=1)),
                    ("order_with_other_terms",7008,altered(&|x|{let b=x.outputs[0].data.as_mut().unwrap();let n=b.len()-1;b[n]^=1;})),
                    ("order_with_another_tag",7008,altered(&|x|x.outputs[0].owner_tag=OwnerTag::Inline(prf_bytes("another-tag",0)))),
                    ("transact_door_asked_for_a_ring_deposit",7403,{let mut x=ix.clone();x.data[1]=tag::RING_DEPOSIT;x}),
                    ("transact_door_asked_for_the_authority_rail_instruction",7403,{let mut x=ix.clone();x.data[1]=tag::RING_AUTHORITY_TRANSACT;x}),
                    ("transact_door_asked_for_the_ring_merge",7403,{let mut x=ix.clone();x.data[1]=tag::RING_MERGE_TRANSACT;x}),
                    ("transact_door_asked_to_update_the_ring",7403,{let mut x=ix.clone();x.data[1]=tag::UPDATE_RING_CONFIG;x}),
                    ("transact_door_with_nothing_after_its_byte",7403,{let mut x=ix.clone();x.data.truncate(1);x}),
                    // Rails this program does not lend the ring's signature to, whatever the pool would say of them.
                    ("plain_transact_on_the_authority_rail",7404,altered(&|x|x.circuit=CircuitId::RingAuthority(1,2,N_PUBLIC_SLOTS as u8))),
                    ("plain_transact_on_the_default_ring_rail",7404,altered(&|x|x.circuit=CircuitId::ConfidentialSigner(1,2,N_PUBLIC_SLOTS as u8))),
                    ("plain_transact_with_a_note_cache",7404,altered(&|x|x.circuit=CircuitId::ConfidentialRingEddsaCached(1,2,N_PUBLIC_SLOTS as u8,CacheAccess{read_bitmap:1,write_slots:CacheAccess::NO_WRITES}))),
                    ("plain_transact_with_data_that_is_no_transact",7404,{let mut x=ix.clone();x.data.truncate(40);x}),
                    ("plain_transact_without_the_pool_program",7402,{let mut x=ix.clone();x.accounts[2]=ro(stranger);x}),
                    ("plain_transact_without_the_rings_address",7402,{let mut x=ix.clone();x.accounts[4]=ro(stranger);x}),
                    ("plain_transact_with_the_rings_address_as_a_signer",7402,{let mut x=ix.clone();x.accounts[4].is_signer=true;x}),
                    ("plain_transact_naming_this_program_as_an_account",7402,{let mut x=ix.clone();x.accounts.push(ro(app));x}),
                ]{refusals.add(case,code,"t300 open",*slot,refuse(&m,&ix,&l.a,code));}
            }
            let cu=l.transact(&m,&e,&ix,&d,Expect{name:&full,slot:*slot,door:"plain",payer:("relayer",relayer),signers:vec![relayer],inputs:std::slice::from_ref(input),opened:&built.opened},None,None);hidden_orders+=1;
            if name=="order_buy_a"{refusals.add("order_submitted_twice",7043,"t300 open",*slot,refuse(&m,&ix,&l.a,7043));}
            // Slot 0 is the order, and the service reads it with the address its maker handed over; with no address,
            // or with another, the note's commitment does not recompute and the service has no order. Slot 1, if
            // there is one, is the maker's change, which only she reads.
            let found=readers(&d,0,built.opened[0].leaf_index);assert_eq!(found.len(),1,"{full}: the order opens for exactly one viewing key");let (who,seen,terms)=&found[0];
            assert_eq!((who.as_str(),seen.utxo_hash,seen.nullifier,*terms),(format!("service_for_{}",k.label).as_str(),built.opened[0].utxo_hash,built.opened[0].nullifier,Some(*order)),"{full}: the service reads the order as its maker wrote it");
            assert!(scan(&p,service,&k.address,&k.key,&[],&all_mints,&d,0,built.opened[0].leaf_index).is_none()&&scan(&p,service,&k.address,&k.key,&[if order.who==ALICE{BOB}else{ALICE}],&all_mints,&d,0,built.opened[0].leaf_index).is_none(),"{full}: an order is taken only with the address it commits to");
            writeln!(l.scan_rows,"{full}\t0\t{who}\t{}\t{}\t{}\t{}",asset_name(&seen.utxo.asset),seen.utxo.amount,seen.leaf_index,hex(&order.hash(&p))).unwrap();book.push((seen.clone(),*order));
            writeln!(note_rows,"{}\t{full}\tmarket_{}\t{}\t{}\t{}\t{}\t{}\t{}\torder",seen.leaf_index,k.label,asset_name(&seen.utxo.asset),seen.utxo.amount,hex(&seen.utxo.blinding),hex(&order.hash(&p)),hex(&seen.utxo_hash),hex(&seen.nullifier)).unwrap();
            if let Some(change)=built.opened.get(1){
                let found=readers(&d,1,change.leaf_index);assert_eq!(found.len(),1,"{full}: the change opens for exactly one viewing key");let (who,seen,terms)=&found[0];
                assert_eq!((who.as_str(),seen.utxo_hash,seen.nullifier,*terms),(ROLES[order.who].0,change.utxo_hash,change.nullifier,None),"{full}: the maker reads her change");
                writeln!(l.scan_rows,"{full}\t1\t{who}\t{}\t{}\t{}\t-",asset_name(&seen.utxo.asset),seen.utxo.amount,seen.leaf_index).unwrap();held[order.who].push(seen.clone());
                writeln!(note_rows,"{}\t{full}\t{}\t{}\t{}\t{}\t-\t{}\t{}\tchange",seen.leaf_index,ROLES[order.who].0,asset_name(&seen.utxo.asset),seen.utxo.amount,hex(&seen.utxo.blinding),hex(&seen.utxo_hash),hex(&seen.nullifier)).unwrap();
            }
            writeln!(measure_rows,"{full}\thidden_order\t{}\t{}\t{cu}",ix.data.len(),ix.accounts.len()).unwrap();
        }
        // ---------- an order by a public deposit: an ordinary transaction with no proof ----------
        // The deposit shows who deposited, the asset and the amount, and the hash the note's ring data commits to.
        // The note belongs to a market, which the deposit does not name. Its body, for the market's viewing key
        // alone, holds the blinding, the terms and the address to pay.
        Step::Public{name,slot,market,order,note:n}=>{
            at(&mut m,*slot);let k=&plan.markets[*market];let maker=&w[order.who];let full=format!("{}_{name}",k.label);
            // The key of this deposit alone: its maker derives it from his viewing key and the order, and can do so again.
            let deposit_key=maker.keys.get_transaction_viewing_key(&order.hash(&p)).unwrap();let mut salt=[0u8;16];salt.copy_from_slice(&prf_bytes("public-order-salt",n.leaf_index)[16..]);
            let body=order_body(&p,&n.utxo.blinding,order);
            let en=RingAssetDeposit{asset:DepositAsset::Sol,view_tag:prf_bytes("public-order-tag",n.leaf_index),owner_utxo_hash:owner_utxo_hash(&k.address.owner_hash().unwrap(),&n.utxo.blinding).unwrap(),amount:n.utxo.amount,ring_data_hash:order.hash(&p),
                encrypted:EncryptedRingDepositData{tx_viewing_pk:*deposit_key.pubkey().as_bytes(),salt,ciphertext:deposit_key.encrypt_ring_deposit(&k.address.viewing_pubkey,&body,salt).unwrap()}};
            let ix=deposit(maker.solana,vec![en.clone()]);
            let cu=l.deposit(&m,&e,&ix,&full,*slot,(ROLES[order.who].0,maker.solana),&[n],None);deposits+=1;public_orders+=1;
            // The service takes the order from the ledger alone; nobody else opens the body.
            let (seen,terms)=scan_deposit(&p,service,&k.address,&k.key,Mint::SOL,&en,&n.utxo_hash,n.leaf_index).expect("the service finds the public order in the deposit");
            assert_eq!((seen.utxo_hash,seen.nullifier,terms),(n.utxo_hash,n.nullifier,*order),"{full}: the service reads the order as its maker wrote it");
            for i in [CREATOR,PLATFORM,ALICE,BOB,STRANGER]{assert!(scan_deposit(&p,&w[i],&k.address,&k.key,Mint::SOL,&en,&n.utxo_hash,n.leaf_index).is_none(),"{full}: only the market's viewing key opens a public order");}
            writeln!(l.scan_rows,"{full}\t0\tservice_for_{}\tsol\t{}\t{}\t{}",k.label,n.utxo.amount,n.leaf_index,hex(&order.hash(&p))).unwrap();book.push((seen.clone(),terms));
            writeln!(note_rows,"{}\t{full}\tmarket_{}\tsol\t{}\t{}\t{}\t{}\t{}\torder",n.leaf_index,k.label,n.utxo.amount,hex(&n.utxo.blinding),hex(&order.hash(&p)),hex(&n.utxo_hash),hex(&n.nullifier)).unwrap();
            writeln!(measure_rows,"{full}\tpublic_order\t{}\t{}\t{cu}",ix.data.len(),ix.accounts.len()).unwrap();
        }
        // ---------- a transition of a market, through the market door ----------
        Step::Move(i)=>{
            let o=&plan.ops[*i];let k=&plan.markets[o.market];let row=&o.row;let name=o.name.as_str();let slot=o.slot;let public=&wires[*i][PROOF_BYTES..];let opening=row.op==OPEN;
            let (who,payer)=if opening{("creator",creator.solana)}else{("service",service.solana)};let state=format!("{} v{}",k.label,row.version);
            // What whoever delivers starts from. The creator opens her market from the two notes she deposited. The
            // service starts from nothing but the market's account and the pool key: the account names the commitment
            // of the key that opens it, the checkpoint gives the reserves, both ledgers and the two reserve notes,
            // and what it gives is accepted only because it recomputes the state hash and both notes.
            let before=get(&l.a,&k.solana).data.clone();assert_eq!(n64(&before[P_VERSION..P_PHASE]),row.version,"{name}: the version the account holds");
            let mut inputs:Vec<WalletUtxo>=if opening{plan.creation[o.market].to_vec()}else{
                let key=pool_key(o.market,row.version);let (x,_,notes)=reopen(&published(&before),key,k,o.inputs[0].leaf_index).expect("the market reopens from its account under the pool key");
                assert_eq!(x,row.old,"{name}: the reserves and ledgers the account holds, decrypted");assert!(reopen(&published(&before),pool_key(o.market,row.version+1),k,o.inputs[0].leaf_index).is_none(),"{name}: another key opens nothing");reopened+=1;notes
            };
            // A fill spends an order the service took from the ledger.
            if let Some(terms)=&row.order{let at=book.iter().position(|(n,_)|n.utxo_hash==o.inputs[2].utxo_hash).unwrap_or_else(||panic!("{name}: the service holds no such order"));let (n,seen)=book.remove(at);assert_eq!(seen,*terms,"{name}: the order as the service read it");inputs.push(n);}
            assert_eq!(inputs.iter().map(|n|(n.utxo_hash,n.nullifier,n.leaf_index)).collect::<Vec<_>>(),o.inputs.iter().map(|n|(n.utxo_hash,n.nullifier,n.leaf_index)).collect::<Vec<_>>(),"{name}: the notes found on the ledger are the plan's");
            // Before its window opens the door is shut, whatever is delivered.
            if name=="t300_buy_b"{at(&mut m,row.window[0]-1);}else{at(&mut m,slot-1);}
            let d=prove_op(name,&prover,&l,&nf,&inputs,&o.built,None,&Keys(vec![&k.key]));proofs+=1;
            let (n_in,n_out,shape)=shape_of(row);assert!(matches!(d.circuit,CircuitId::ConfidentialRingEddsa(x,y,_) if (usize::from(x),usize::from(y))==shape));assert_eq!((d.inputs.len(),d.outputs.len()),(n_in,n_out));
            for j in 0..n_out{assert_eq!(d.outputs[j].owner_tag,OwnerTag::Inline(o.tags[j]));}
            let spp_bytes=d.serialize().unwrap();assert_eq!(TransactIxData::deserialize(&spp_bytes).unwrap().serialize().unwrap(),spp_bytes,"{name}: canonical transact data");
            let pay=payload(&wires[*i][..PROOF_BYTES],&spp_bytes);let fresh=fresh_of(public);let pool=door_accounts(&e,&payer,&k.solana,&d);
            let door=|digest:&[u8;32]|market_door(&e,&k.solana,&payer,digest,&fresh,&pool);
            if name=="t300_buy_b"{
                let early=row.window[0]-1;refusals.add("fill_before_its_window",7434,&state,early,refuse(&m,&door(&digest_of(&pay)),&l.a,7434));at(&mut m,slot-1);
            }
            if name=="t300_open"{
                // A stage is its owner's, takes its payload in order and in time, and is what its digest says.
                let s=slot-1;let dg=digest_of(&pay);let mut no=|case:&str,code:u32,r:Result<u64,String>|refusals.add(case,code,&state,s,r);
                no("door_asked_to_act_on_a_stage_that_was_never_opened",7421,refuse(&m,&door(&dg),&l.a,7421));
                no("stage_that_expires_now",7422,refuse(&m,&begin(&e,&payer,&dg,s,pay.len(),&[]),&l.a,7422));
                no("stage_that_expires_after_33_slots",7422,refuse(&m,&begin(&e,&payer,&dg,s+33,pay.len(),&[]),&l.a,7422));
                no("stage_for_a_payload_with_no_room_for_a_transaction",7422,refuse(&m,&begin(&e,&payer,&dg,s+32,PROOF_BYTES,&[]),&l.a,7422));
                no("stage_for_a_payload_too_long",7422,refuse(&m,&begin(&e,&payer,&dg,s+32,2049,&[]),&l.a,7422));
                no("stage_begun_with_a_chunk_too_long",7422,refuse(&m,&begin(&e,&payer,&dg,s+32,pay.len(),&pay[..CHUNK+1]),&l.a,7422));
                no("stage_begun_with_more_than_its_length",7422,refuse(&m,&begin(&e,&payer,&dg,s+32,300,&pay[..301]),&l.a,7422));
                no("stage_begun_without_its_owners_signature",7420,refuse(&m,&{let mut x=begin(&e,&payer,&dg,s+32,pay.len(),&[]);x.accounts[0].is_signer=false;x},&l.a,7420));
                no("stage_begun_with_the_stage_not_writable",7420,refuse(&m,&{let mut x=begin(&e,&payer,&dg,s+32,pay.len(),&[]);x.accounts[1]=ro(stage_key(&e,&payer,&dg));x},&l.a,7420));
                no("stage_begun_with_an_account_too_many",7422,refuse(&m,&{let mut x=begin(&e,&payer,&dg,s+32,pay.len(),&[]);x.accounts.push(ro(stranger));x},&l.a,7422));
                no("stage_begun_with_data_cut_short",7422,refuse(&m,&{let mut x=begin(&e,&payer,&dg,s+32,pay.len(),&[]);x.data.truncate(42);x},&l.a,7422));
                no("stage_begun_with_another_system_program",7426,refuse(&m,&{let mut x=begin(&e,&payer,&dg,s+32,pay.len(),&[]);x.accounts[2]=ro(spp);x},&l.a,7426));
                {let mut world=l.a.clone();world.iter_mut().find(|(key,_)|*key==payer).unwrap().1.lamports=1_000_000;
                    no("stage_begun_by_an_owner_who_cannot_pay_its_rent",7427,refuse(&m,&begin(&e,&payer,&dg,s+32,pay.len(),&[]),&world,7427));}
                // Who opens a stage is a wallet: an account of the system program that holds no data.
                for (case,seed,owner_program,bytes) in [("stage_begun_by_an_account_of_another_program",97u8,spp,0usize),("stage_begun_by_an_account_that_holds_data",98,sys,80)]{
                    let odd=Pubkey::new_from_array([seed;32]);let mut world=l.a.clone();world.push((odd,acct(owner_program,vec![0;bytes],WALLET)));
                    no(case,7420,refuse(&m,&begin(&e,&odd,&dg,s+32,pay.len(),&[]),&world,7420));
                }
                no("stage_begun_at_another_address",7420,refuse(&m,&{let mut x=begin(&e,&payer,&dg,s+32,pay.len(),&[]);x.accounts[1]=rw(stage_key(&e,&stranger,&dg));x},&l.a,7420));
                // A stage may also be opened empty and written afterwards.
                let begun=run(&m,&begin(&e,&payer,&dg,s+32,pay.len(),&[]),&l.a,"stage begin").0;
                no("stage_begun_twice",7426,refuse(&m,&begin(&e,&payer,&dg,s+32,pay.len(),&[]),&begun,7426));
                no("stage_written_by_somebody_else",7420,refuse(&m,&{let mut x=write(&e,&payer,&dg,0,&pay[..100]);x.accounts[0]=AccountMeta::new(stranger,true);x},&begun,7420));
                no("stage_written_with_an_account_too_many",7422,refuse(&m,&{let mut x=write(&e,&payer,&dg,0,&pay[..100]);x.accounts.push(ro(stranger));x},&begun,7422));
                no("stage_written_with_data_cut_short",7422,refuse(&m,&{let mut x=write(&e,&payer,&dg,0,&pay[..100]);x.data.truncate(20);x},&begun,7422));
                no("stage_written_out_of_order",7423,refuse(&m,&write(&e,&payer,&dg,100,&pay[100..200]),&begun,7423));
                no("stage_written_with_a_chunk_too_long",7423,refuse(&m,&write(&e,&payer,&dg,0,&pay[..CHUNK+1]),&begun,7423));
                no("stage_written_with_nothing",7423,refuse(&m,&write(&e,&payer,&dg,0,&[]),&begun,7423));
                let part=run(&m,&write(&e,&payer,&dg,0,&pay[..CHUNK]),&begun,"stage write").0;
                no("stage_written_past_its_length",7423,refuse(&m,&write(&e,&payer,&dg,CHUNK,&[pay[CHUNK..].to_vec(),vec![0]].concat()),&part,7423));
                no("stage_written_again_from_the_start",7423,refuse(&m,&write(&e,&payer,&dg,0,&pay[..CHUNK]),&part,7423));
                no("door_asked_to_act_on_a_stage_that_is_incomplete",7424,refuse(&m,&door(&dg),&part,7424));
                no("stage_cancelled_with_a_byte_too_many",7422,refuse(&m,&{let mut x=cancel(&e,&payer,&dg);x.data.push(0);x},&part,7422));
                no("stage_cancelled_by_somebody_else",7420,refuse(&m,&{let mut x=cancel(&e,&payer,&dg);x.accounts[0]=AccountMeta::new(stranger,true);x},&part,7420));
                // Cancelled by its owner, a stage returns its rent to the lamport and leaves nothing behind.
                {let rent=rent(ST_HEADER+pay.len());let (after,cu)=run(&m,&cancel(&e,&payer,&dg),&part,"stage cancel");assert_eq!((peek(&after,&stage_key(&e,&payer,&dg)),get(&after,&payer).lamports),(Account::default(),get(&l.a,&payer).lamports));assert_eq!(get(&part,&payer).lamports+rent,get(&after,&payer).lamports);
                    println!("GHOST V49B STAGE CANCELLED BY ITS OWNER rent_returned={rent} compute_units={cu}");}
                // Lamports somebody sent to a stage's address beforehand do not keep it from opening: its owner pays
                // what is missing, or nothing, and has all of it when the stage is closed.
                for sent in [1,rent(ST_HEADER+pay.len())+5]{
                    let need=rent(ST_HEADER+pay.len());let at_stage=stage_key(&e,&payer,&dg);let mut world=l.a.clone();world.push((at_stage,acct(sys,vec![],sent)));
                    let opened=run(&m,&begin(&e,&payer,&dg,s+32,pay.len(),&[]),&world,"stage begin").0;
                    assert_eq!((get(&opened,&at_stage).owner,get(&opened,&at_stage).lamports,get(&opened,&payer).lamports),(app,need.max(sent),get(&l.a,&payer).lamports-need.saturating_sub(sent)),"a stage at an address that held {sent} lamports");
                    let closed=run(&m,&cancel(&e,&payer,&dg),&opened,"stage cancel").0;assert_eq!((peek(&closed,&at_stage),get(&closed,&payer).lamports),(Account::default(),get(&l.a,&payer).lamports+sent));
                }
                println!("GHOST V49B STAGE OPENED AT AN ADDRESS SOMEBODY HAD SENT LAMPORTS TO cases=2");
                // What is staged is what the stage's name says: other bytes of the same length are not.
                {let mut other=pay.clone();other[300]^=1;let mut world=run(&m,&begin(&e,&payer,&dg,s+32,pay.len(),&[]),&l.a,"stage begin").0;for (j,chunk) in other.chunks(CHUNK).enumerate(){world=run(&m,&write(&e,&payer,&dg,j*CHUNK,chunk),&world,"stage write").0;}
                    no("door_asked_to_act_on_a_stage_that_is_not_its_digest",7425,refuse(&m,&door(&dg),&world,7425));}
            }
            let digest=l.stage(&m,&e,name,slot-1,(who,payer),&pay,slot-1+32);let stage_at=stage_key(&e,&payer,&digest);
            at(&mut m,slot);let ix=door(&digest);
            let image=expected_after(&before,public,slot);
            // ---- what the door refuses, beside the ledger
            {
                let mut no=|case:&str,code:u32,r:Result<u64,String>|refusals.add(case,code,&state,slot,r);
                let with_fresh=|f:&dyn Fn(&mut Vec<u8>)|{let mut x=ix.clone();let mut d=x.data[33..].to_vec();f(&mut d);x.data.truncate(33);x.data.extend_from_slice(&d);x};
                // Another payload under the same statement: staged by the same owner on a copy of the world.
                let other=|bytes:&[u8],code:u32|attempt(&m,&e,&l.a,&payer,&payload(&wires[*i][..PROOF_BYTES],bytes),slot+32,&door,code);
                let reserialize=|f:&dyn Fn(&mut TransactIxData)|{let mut t=d.clone();f(&mut t);let b=t.serialize().unwrap();assert_ne!(b,spp_bytes);b};
                if name=="t300_open"{
                    // The creator alone opens her market: the same proof, the same pool transaction, another wallet.
                    {let pool=door_accounts(&e,&stranger,&k.solana,&d);no("opening_delivered_by_a_stranger",7433,attempt(&m,&e,&l.a,&stranger,&pay,slot+32,&|dg|market_door(&e,&k.solana,&stranger,dg,&fresh,&pool),7433));}
                    {let pool=door_accounts(&e,&platform.solana,&k.solana,&d);no("opening_delivered_by_the_platform",7433,attempt(&m,&e,&l.a,&platform.solana,&pay,slot+32,&|dg|market_door(&e,&k.solana,&platform.solana,dg,&fresh,&pool),7433));}
                    // This market's proof names this market: at another market of the same creator, also unopened,
                    // the statement the program writes is another one.
                    no("opening_proof_delivered_at_another_market",7435,refuse(&m,&{let mut x=ix.clone();x.accounts[0]=rw(plan.markets[1].solana);x},&l.a,7435));
                    no("market_door_for_an_account_that_is_no_market",7432,refuse(&m,&{let mut x=ix.clone();x.accounts[0]=rw(tree);x},&l.a,7432));
                    {let (world,dg,_)=stage(&m,&e,&l.a,&stranger,&pay,slot+32);no("market_door_for_a_stage_in_place_of_a_market",7432,refuse(&m,&{let mut x=ix.clone();x.accounts[0]=rw(stage_key(&e,&stranger,&dg));x},&world,7432));}
                    // A stage can be made exactly as long as a market's account. It is still no market.
                    {let dg=[7u8;32];let world=run(&m,&begin(&e,&stranger,&dg,slot+32,P_LEN-ST_HEADER,&[]),&l.a,"stage begin").0;assert_eq!(get(&world,&stage_key(&e,&stranger,&dg)).data.len(),P_LEN);
                        no("market_door_for_a_stage_as_long_as_a_market",7432,refuse(&m,&{let mut x=ix.clone();x.accounts[0]=rw(stage_key(&e,&stranger,&dg));x},&world,7432));}
                    // Nor is an account of another program that holds a market's bytes: this program signs for a market
                    // only from an account it made itself.
                    {let forged=Pubkey::new_from_array([99;32]);let mut world=l.a.clone();let mut image=get(&l.a,&k.solana).clone();image.owner=spp;world.push((forged,image));
                        no("market_door_for_a_copy_of_the_market_under_another_program",7432,refuse(&m,&{let mut x=ix.clone();x.accounts[0]=rw(forged);x},&world,7432));}
                    no("market_door_with_the_payer_not_writable",7431,refuse(&m,&{let mut x=ix.clone();x.accounts[1]=AccountMeta::new_readonly(payer,true);x},&l.a,7431));
                    no("market_door_with_the_market_not_writable",7431,refuse(&m,&{let mut x=ix.clone();x.accounts[0]=ro(k.solana);x},&l.a,7431));
                    no("market_door_for_an_address_with_no_market",7432,refuse(&m,&{let mut x=ix.clone();x.accounts[0]=rw(Pubkey::find_program_address(&[POOL_SEED,&[99;32]],&app).0);x},&l.a,7432));
                    no("market_door_without_the_payers_signature",7431,refuse(&m,&{let mut x=ix.clone();x.accounts[1].is_signer=false;x},&l.a,7431));
                    no("market_door_with_the_market_as_a_signer",7431,refuse(&m,&{let mut x=ix.clone();x.accounts[0].is_signer=true;x},&l.a,7431));
                    no("market_door_with_the_stage_among_the_pools_accounts",7431,refuse(&m,&{let mut x=ix.clone();let n=x.accounts.len();x.accounts.insert(n-1,rw(stage_at));x},&l.a,7431));
                    no("market_door_with_too_few_accounts",7430,refuse(&m,&{let mut x=ix.clone();x.accounts.truncate(7);x},&l.a,7430));
                    no("market_door_with_a_byte_too_many",7430,refuse(&m,&{let mut x=ix.clone();x.data.push(0);x},&l.a,7430));
                    no("market_door_with_somebody_elses_stage",7420,refuse(&m,&{let mut x=ix.clone();let n=x.accounts.len();x.accounts[n-1]=rw(stage_key(&e,&stranger,&digest));x},&l.a,7420));
                    no("opening_to_the_pool_phase",7435,refuse(&m,&with_fresh(&|d|d[32]=1),&l.a,7435));
                    no("opening_with_a_phase_that_is_none",7434,refuse(&m,&with_fresh(&|d|d[32]=2),&l.a,7434));
                    no("opening_with_another_first_key",7435,refuse(&m,&with_fresh(&|d|d[49]^=1),&l.a,7435));
                    no("opening_with_another_window",7435,refuse(&m,&with_fresh(&|d|{d[33]-=1;d[41]-=1;}),&l.a,7435));
                    no("opening_with_a_window_of_33_slots",7434,refuse(&m,&with_fresh(&|d|d[41]+=1),&l.a,7434));
                    // The pool transaction is the one the proof names: another one, however valid, is not.
                    no("opening_with_another_reserve_note",7435,other(&reserialize(&|t|t.outputs[0].utxo_hash[31]^=1),7435));
                    no("opening_with_another_private_transaction_hash",7435,other(&reserialize(&|t|t.private_tx_hash[31]^=1),7435));
                    no("opening_with_another_application_proof",7435,attempt(&m,&e,&l.a,&payer,&{let mut x=pay.clone();x[40]^=1;x},slot+32,&door,7435));
                    no("opening_with_a_proof_point_that_is_not_canonical",7435,attempt(&m,&e,&l.a,&payer,&{let mut x=pay.clone();x[31]|=0x80;x},slot+32,&door,7435));
                    no("opening_with_the_proof_of_another_opening",7435,attempt(&m,&e,&l.a,&payer,&payload(&wires[*i+1][..PROOF_BYTES],&spp_bytes),slot+32,&door,7435));
                    // The body of a reserve note is not in the statement, so the application proof still verifies; the
                    // pool's does not, and the pool refuses. Nothing is kept.
                    no("opening_with_another_body_for_a_reserve_note",7008,other(&reserialize(&|t|{let b=t.outputs[0].data.as_mut().unwrap();let n=b.len()-1;b[n]^=1;}),7008));
                    // Through the plain door the market's address does not sign, and the pool asks for its signature.
                    no("opening_through_the_plain_door",7009,refuse(&m,&{let mut x=plain_door(&e,&payer,vec![k.solana],&d);x.accounts.iter_mut().filter(|a|a.pubkey==k.solana).for_each(|a|a.is_signer=false);x},&l.a,7009));
                    no("opening_through_the_plain_door_claiming_the_market_signed",7402,refuse(&m,&plain_door(&e,&payer,vec![k.solana],&d),&l.a,7402));
                }
                if name=="t300_buy_b"{
                    // What comes with the instruction is what the proof names, to the bit.
                    no("fill_with_another_successor_state",7435,refuse(&m,&with_fresh(&|d|d[0]^=1),&l.a,7435));
                    no("fill_that_claims_to_graduate",7435,refuse(&m,&with_fresh(&|d|d[32]=1),&l.a,7435));
                    no("fill_with_another_first_slot",7435,refuse(&m,&with_fresh(&|d|d[33]+=1),&l.a,7435));
                    no("fill_with_another_last_slot",7435,refuse(&m,&with_fresh(&|d|d[41]-=1),&l.a,7435));
                    no("fill_with_another_next_key",7435,refuse(&m,&with_fresh(&|d|d[49]^=1),&l.a,7435));
                    no("fill_with_another_checkpoint",7435,refuse(&m,&with_fresh(&|d|d[81+3*32]^=1),&l.a,7435));
                    no("fill_with_another_result",7435,refuse(&m,&with_fresh(&|d|d[305]^=1),&l.a,7435));
                    no("fill_with_a_field_that_is_no_field_element",7435,refuse(&m,&with_fresh(&|d|d[305..337].fill(255)),&l.a,7435));
                    // What a market's address signs moves nothing public and carries nothing beside its notes, on the
                    // rail where owners sign.
                    no("fill_with_a_public_withdrawal",7436,other(&reserialize(&|t|t.interface_transfers.push(InterfaceTransfer::SolWithdrawal{amount:1})),7436));
                    no("fill_with_a_message",7436,other(&reserialize(&|t|t.messages.push(MessageData{view_tag:[7;32],data:vec![1,2,3]})),7436));
                    no("fill_with_a_data_hash",7436,other(&reserialize(&|t|t.data_hash=Some([1;32])),7436));
                    no("fill_with_a_ring_data_hash",7436,other(&reserialize(&|t|t.ring_data_hash=Some([1;32])),7436));
                    no("fill_on_the_authority_rail",7436,other(&reserialize(&|t|t.circuit=CircuitId::RingAuthority(3,4,N_PUBLIC_SLOTS as u8)),7436));
                    no("fill_on_the_default_ring_rail",7436,other(&reserialize(&|t|t.circuit=CircuitId::ConfidentialSigner(3,4,N_PUBLIC_SLOTS as u8)),7436));
                    no("fill_with_a_note_cache",7436,other(&reserialize(&|t|t.circuit=CircuitId::ConfidentialRingEddsaCached(3,4,N_PUBLIC_SLOTS as u8,CacheAccess{read_bitmap:1,write_slots:CacheAccess::NO_WRITES})),7436));
                    no("fill_with_another_count_of_public_slots",7436,other(&reserialize(&|t|t.circuit=CircuitId::ConfidentialRingEddsa(3,4,N_PUBLIC_SLOTS as u8-1)),7436));
                    no("fill_with_bytes_after_the_transaction",7436,other(&[spp_bytes.clone(),vec![0]].concat(),7436));
                    // The buyer's note is not one of the three the statement names, so the application proof still
                    // verifies; the pool's does not, and the pool refuses.
                    no("fill_paying_another_note",7008,other(&reserialize(&|t|t.outputs[2].utxo_hash[31]^=1),7008));
                    no("fill_with_another_body_for_the_buyer",7008,other(&reserialize(&|t|{let b=t.outputs[2].data.as_mut().unwrap();let n=b.len()-1;b[n]^=1;}),7008));
                    no("fill_with_another_reserve_note",7435,other(&reserialize(&|t|t.outputs[1].utxo_hash[31]^=1),7435));
                    // The door signs for the market it is given, and for no other.
                    no("fill_delivered_at_another_market",7435,refuse(&m,&{let mut x=ix.clone();x.accounts[0]=rw(plan.markets[1].solana);x},&l.a,7435));
                    no("fill_through_the_plain_door",7009,refuse(&m,&{let mut x=plain_door(&e,&payer,vec![k.solana],&d);x.accounts.iter_mut().filter(|a|a.pubkey==k.solana).for_each(|a|a.is_signer=false);x},&l.a,7009));
                    no("fill_through_the_refund_door",7443,refuse(&m,&refund_door(&e,&payer,&digest,&k.base,slot,&fresh[FRESH-32..],&pool),&l.a,7443));
                }
            }
            let world_before=l.a.clone();
            let cu=l.transact(&m,&e,&ix,&d,Expect{name,slot,door:"market",payer:(who,payer),signers:vec![payer],inputs:&o.inputs,opened:&o.built.opened},Some(stage_at),Some((k.solana,image.clone())));
            writeln!(market_rows,"{name}\t{slot}\t{}\t{}\t{}\t{}",k.label,row.version+1,row.phase[1],hex(&Sha256::hash(&image).unwrap())).unwrap();
            writeln!(measure_rows,"{name}\tmarket_door\t{}\t{}\t{cu}",ix.data.len(),ix.accounts.len()).unwrap();
            // Delivered again, with the same stage name: the state has moved on, and the statement the program
            // writes is no longer the one that was proven. And in the slot after its window, had it not been
            // delivered in time: too late, whatever the state.
            if name=="t300_buy_a"||name=="t300_open"||name=="t300_buy_to_graduation"||name=="t300_claim_creator"{
                refusals.add(&format!("{}_delivered_twice",&name[5..]),7435,&format!("{} v{}",k.label,row.version+1),slot,attempt(&m,&e,&l.a,&payer,&pay,slot+32,&door,7435));
            }
            if name=="t300_buy_a"{
                assert_eq!((row.window[1],row.order.unwrap().expiry),(slot,slot),"this fill lands in the last slot of its window and of its order");
                at(&mut m,slot+1);refusals.add("fill_after_the_last_slot_of_its_order",7434,&state,slot+1,refuse(&m,&ix,&world_before,7434));
            }
            if name=="t200_open"{assert_eq!(row.window[0],slot,"this opening lands in the first slot of its window");}
            // The service reads the market's two new notes back from the account, with the key it moved to.
            let after=get(&l.a,&k.solana).data.clone();let (x,_,notes)=reopen(&published(&after),pool_key(o.market,row.version+1),k,o.built.opened[0].leaf_index).expect("the market reopens from its account after the transition");
            assert_eq!((x,notes[0].utxo_hash,notes[1].utxo_hash),(row.new,o.built.opened[0].utxo_hash,o.built.opened[1].utxo_hash),"{name}: the account after, decrypted");
            // After the first move the key its creator opened the market with opens nothing: the service moved on to
            // a key she cannot compute.
            if row.version==1{assert!(reopen(&published(&after),pool_key(o.market,1),k,o.built.opened[0].leaf_index).is_none(),"{name}: the creator's key opens the market no more");handed_over+=1;}
            // What came with the instruction says the same, and it stays on the ledger with the transaction.
            assert_eq!(reopen(&{let mut s=published(&after);s[32*AT_CHECKPOINT..32*(AT_CHECKPOINT+7)].copy_from_slice(&ix.data[33+81..33+305]);s},pool_key(o.market,row.version+1),k,o.built.opened[0].leaf_index).map(|r|r.0),Some(row.new));
            for (j,n) in notes.iter().enumerate(){writeln!(note_rows,"{}\t{name}\tmarket_{}\t{}\t{}\t{}\t-\t{}\t{}\treserve",n.leaf_index,k.label,asset_name(&n.utxo.asset),n.utxo.amount,hex(&n.utxo.blinding),hex(&n.utxo_hash),hex(&n.nullifier)).unwrap();
                let found=readers(&d,j,n.leaf_index);assert_eq!(found.len(),1);assert_eq!((found[0].0.as_str(),found[0].1.utxo_hash),(format!("service_for_{}",k.label).as_str(),n.utxo_hash),"{name}: a reserve note is read with the market's viewing key");
                writeln!(l.scan_rows,"{name}\t{j}\t{}\t{}\t{}\t{}\t-",found[0].0,asset_name(&n.utxo.asset),n.utxo.amount,n.leaf_index).unwrap();}
            // Whoever was paid finds the note without anybody's help. A trader opens what the door published with the
            // blinding of her own order note; with any other secret it opens to nothing. A claim is found by the
            // viewing key of the one it pays, and whoever holds the pool key can open what it paid.
            if n_out>2{
                let payee=&w[row.payee];let result=&ix.data[33+305..];let hashes:Vec<[u8;32]>=o.built.opened[2..].iter().map(|n|n.utxo_hash).collect();let leaf=o.built.opened[2].leaf_index;
                let asset=if row.op==BUY{k.mint}else{Mint::SOL};let secret=if row.order.is_some(){field(&o.inputs[2].utxo.blinding)}else{pool_key(o.market,row.version+1)};
                let paid=paid_notes(result,&d.private_tx_hash,secret,payee,asset,&hashes,leaf).unwrap_or_else(||panic!("{name}: what was paid opens under its secret"));opened_by_result+=1;
                assert!(paid_notes(result,&d.private_tx_hash,secret+f(1),payee,asset,&hashes,leaf).is_none()&&paid_notes(result,&d.private_tx_hash,pool_key(o.market,row.version),payee,asset,&hashes,leaf).is_none(),"{name}: another secret opens nothing");
                for (j,n) in paid.iter().enumerate(){
                    assert_eq!((n.utxo_hash,n.nullifier,n.leaf_index),(o.built.opened[2+j].utxo_hash,o.built.opened[2+j].nullifier,o.built.opened[2+j].leaf_index),"{name}: the note paid, opened from what the door published");
                    let found=readers(&d,2+j,n.leaf_index);assert_eq!(found.len(),1,"{name}: slot {} opens for exactly one viewing key",2+j);assert_eq!((found[0].0.as_str(),found[0].1.utxo_hash),(ROLES[row.payee].0,n.utxo_hash),"{name}: the note paid is read by the one it pays");
                    writeln!(l.scan_rows,"{name}\t{}\t{}\t{}\t{}\t{}\t-",2+j,found[0].0,asset_name(&n.utxo.asset),n.utxo.amount,n.leaf_index).unwrap();held[row.payee].push(n.clone());
                    writeln!(note_rows,"{}\t{name}\t{}\t{}\t{}\t{}\t-\t{}\t{}\t{}",n.leaf_index,ROLES[row.payee].0,asset_name(&n.utxo.asset),n.utxo.amount,hex(&n.utxo.blinding),hex(&n.utxo_hash),hex(&n.nullifier),if j==1{"change"}else if row.order.is_some(){"paid"}else{"fees"}).unwrap();
                }
            }
            println!("GHOST V49B MARKET DOOR PASSED {name} version={} phase={} delivered_by={who} notes={n_in}>{n_out} payload_bytes={} instruction_bytes={} compute_units={cu}",row.version+1,row.phase[1],pay.len(),ix.data.len());
        }
        // ---------- an order nobody filled is paid back through the refund door, by a transaction its maker builds ----------
        Step::Back(i)=>{
            let r=&plan.refunds[*i];let k=&plan.markets[r.market];let name=r.name.as_str();let maker=&w[r.order.who];let public=&refund_wires[*i][PROOF_BYTES..];let state=format!("{} order lapsed",k.label);
            // The maker holds everything the refund needs: the order note she made, and the nullifier secret of a
            // program address, which is the public constant zero. The service is not asked: the order stays in its
            // book, unfilled.
            let spent=book.iter().find(|(n,_)|n.utxo_hash==r.spent.utxo_hash).map(|(n,_)|n.clone()).expect("the order nobody filled is still in the book");assert_eq!(spent.nullifier,r.spent.nullifier);
            let before=get(&l.a,&k.solana).clone();
            at(&mut m,r.slot-1);assert_eq!(r.slot-1,r.order.expiry,"one slot before the refund the order can still be filled");
            let d=prove_op(name,&prover,&l,&nf,std::slice::from_ref(&r.spent),&r.built,None,&Keys(vec![&k.key]));proofs+=1;assert!(matches!(d.circuit,CircuitId::ConfidentialRingEddsa(1,2,_)));assert_eq!((d.inputs.len(),d.outputs.len()),(1,1));
            let spp_bytes=d.serialize().unwrap();let pay=payload(&refund_wires[*i][..PROOF_BYTES],&spp_bytes);let pool=door_accounts(&e,&relayer,&k.solana,&d);let result=&public[5*32..];
            let door=|digest:&[u8;32]|refund_door(&e,&relayer,digest,&k.base,r.not_before,result,&pool);
            let digest=l.stage(&m,&e,name,r.slot-1,("relayer",relayer),&pay,r.slot-1+32);let stage_at=stage_key(&e,&relayer,&digest);let ix=door(&digest);
            {
                let s=r.slot-1;let mut no=|case:&str,code:u32,x:Result<u64,String>|refusals.add(&format!("{}_{case}",&name[5..]),code,&state,s,x);
                // In the last slot of the order the refund door is shut: the order may still be filled.
                no("in_the_last_slot_of_the_order",7442,refuse(&m,&ix,&l.a,7442));
                // Saying that it may land earlier does not help: the proof names the first slot.
                no("claiming_an_earlier_first_slot",7443,refuse(&m,&refund_door(&e,&relayer,&digest,&k.base,r.not_before-1,result,&pool),&l.a,7443));
            }
            at(&mut m,r.slot);assert_eq!(r.slot,r.not_before,"the refund lands in the first slot it may");
            {
                let mut no=|case:&str,code:u32,x:Result<u64,String>|refusals.add(&format!("{}_{case}",&name[5..]),code,&state,r.slot,x);
                let other=|bytes:&[u8],code:u32|attempt(&m,&e,&l.a,&relayer,&payload(&refund_wires[*i][..PROOF_BYTES],bytes),r.slot+32,&door,code);
                let reserialize=|f:&dyn Fn(&mut TransactIxData)|{let mut t=d.clone();f(&mut t);let b=t.serialize().unwrap();assert_ne!(b,spp_bytes);b};
                if *i==0{
                    no("for_the_address_of_another_mint",7443,refuse(&m,&refund_door(&e,&relayer,&digest,&plan.markets[1].base,r.not_before,result,&pool),&l.a,7443));
                    no("with_another_result",7443,refuse(&m,&{let mut x=ix.clone();x.data[73]^=1;x},&l.a,7443));
                    no("claiming_a_later_first_slot",7442,refuse(&m,&refund_door(&e,&relayer,&digest,&k.base,r.not_before+1,result,&pool),&l.a,7442));
                    no("with_a_byte_too_many",7440,refuse(&m,&{let mut x=ix.clone();x.data.push(0);x},&l.a,7440));
                    no("with_too_few_accounts",7440,refuse(&m,&{let mut x=ix.clone();x.accounts.truncate(6);x},&l.a,7440));
                    no("with_the_stage_among_the_pools_accounts",7441,refuse(&m,&{let mut x=ix.clone();let n=x.accounts.len();x.accounts.insert(n-1,rw(stage_at));x},&l.a,7441));
                    // An address this program signs for never arrives signed, market or no market at it.
                    {let mut world=l.a.clone();world.iter_mut().find(|(key,_)|*key==k.solana).unwrap().1=Account::default();
                        no("with_the_markets_address_arriving_as_a_signer",7402,refuse(&m,&{let mut x=ix.clone();x.accounts.iter_mut().filter(|a|a.pubkey==k.solana).for_each(|a|a.is_signer=true);x},&world,7402));}
                    no("without_the_payers_signature",7441,refuse(&m,&{let mut x=ix.clone();x.accounts[0].is_signer=false;x},&l.a,7441));
                    no("with_somebody_elses_stage",7420,refuse(&m,&{let mut x=ix.clone();let n=x.accounts.len();x.accounts[n-1]=rw(stage_key(&e,&stranger,&digest));x},&l.a,7420));
                    no("with_another_application_proof",7443,attempt(&m,&e,&l.a,&relayer,&{let mut x=pay.clone();x[40]^=1;x},r.slot+32,&door,7443));
                    no("with_the_proof_of_the_other_refund",7443,attempt(&m,&e,&l.a,&relayer,&payload(&refund_wires[1][..PROOF_BYTES],&spp_bytes),r.slot+32,&door,7443));
                    no("with_a_market_proof",7443,attempt(&m,&e,&l.a,&relayer,&payload(&wires[0][..PROOF_BYTES],&spp_bytes),r.slot+32,&door,7443));
                    no("to_another_note",7008,other(&reserialize(&|t|t.outputs[0].utxo_hash[31]^=1),7008));
                    no("with_another_private_transaction_hash",7443,other(&reserialize(&|t|t.private_tx_hash[31]^=1),7443));
                    no("with_a_public_withdrawal",7444,other(&reserialize(&|t|t.interface_transfers.push(InterfaceTransfer::SolWithdrawal{amount:1})),7444));
                    no("with_a_message",7444,other(&reserialize(&|t|t.messages.push(MessageData{view_tag:[7;32],data:vec![1,2,3]})),7444));
                    no("on_the_authority_rail",7444,other(&reserialize(&|t|t.circuit=CircuitId::RingAuthority(1,2,N_PUBLIC_SLOTS as u8)),7444));
                    // Through the market door a refund is no transition: its pool transaction makes one note, and a
                    // market's transition makes at least its two reserve notes.
                    {let mut fresh=fresh_of(&wires[0][PROOF_BYTES..]);fresh[33..41].copy_from_slice(&r.slot.to_le_bytes());fresh[41..49].copy_from_slice(&(r.slot+32).to_le_bytes());
                        no("through_the_market_door",7436,refuse(&m,&market_door(&e,&k.solana,&relayer,&digest,&fresh,&pool),&l.a,7436));}
                    no("through_the_plain_door",7009,refuse(&m,&{let mut x=plain_door(&e,&relayer,vec![k.solana],&d);x.accounts.iter_mut().filter(|a|a.pubkey==k.solana).for_each(|a|a.is_signer=false);x},&l.a,7009));
                    no("signed_by_its_maker_in_place_of_the_market",7008,refuse(&m,&plain_door(&e,&relayer,vec![maker.solana],&d),&l.a,7008));
                }
            }
            // The refund door reads no market: on a copy of the world from which the market's account is gone, the
            // same instruction settles the same refund.
            if *i==0{
                let mut world=l.a.clone();world.iter_mut().find(|(key,_)|*key==k.solana).unwrap().1=Account::default();
                let (after,cu)=run(&m,&ix,&world,"refund with no market account");assert_eq!((peek(&after,&k.solana),peek(&after,&stage_at)),(Account::default(),Account::default()),"{name}: no market account before or after, and the stage is closed");
                println!("GHOST V49B REFUND PASSED WITH NO MARKET ACCOUNT {name} compute_units={cu}");
            }
            let cu=l.transact(&m,&e,&ix,&d,Expect{name,slot:r.slot,door:"refund",payer:("relayer",relayer),signers:vec![relayer],inputs:std::slice::from_ref(&r.spent),opened:&r.built.opened},Some(stage_at),None);
            assert_eq!(*get(&l.a,&k.solana),before,"{name}: a refund reads no market and writes none");
            if *i==0{refusals.add("refund_buy_delivered_twice",7043,&state,r.slot,attempt(&m,&e,&l.a,&relayer,&pay,r.slot+32,&door,7043));}
            // The maker finds what was paid back: what the door published opens under the blinding of her order note.
            let back=refunded_note(&ix.data[73..],&d.private_tx_hash,field(&r.spent.utxo.blinding),maker,r.spent.utxo.asset,r.spent.utxo.amount,&r.built.opened[0].utxo_hash,r.built.opened[0].leaf_index).expect("the refund opens under the blinding of the order note");opened_by_result+=1;
            assert!(refunded_note(&ix.data[73..],&d.private_tx_hash,field(&r.spent.utxo.blinding)+f(1),maker,r.spent.utxo.asset,r.spent.utxo.amount,&r.built.opened[0].utxo_hash,r.built.opened[0].leaf_index).is_none());
            let found=readers(&d,0,back.leaf_index);assert_eq!(found.len(),1);assert_eq!((found[0].0.as_str(),found[0].1.utxo_hash,back.nullifier),(ROLES[r.order.who].0,back.utxo_hash,r.built.opened[0].nullifier),"{name}: the note paid back is read by its maker");
            writeln!(l.scan_rows,"{name}\t0\t{}\t{}\t{}\t{}\t-",found[0].0,asset_name(&back.utxo.asset),back.utxo.amount,back.leaf_index).unwrap();held[r.order.who].push(back.clone());
            writeln!(note_rows,"{}\t{name}\t{}\t{}\t{}\t{}\t-\t{}\t{}\trefund",back.leaf_index,ROLES[r.order.who].0,asset_name(&back.utxo.asset),back.utxo.amount,hex(&back.utxo.blinding),hex(&back.utxo_hash),hex(&back.nullifier)).unwrap();
            writeln!(measure_rows,"{name}\trefund_door\t{}\t{}\t{cu}",ix.data.len(),ix.accounts.len()).unwrap();
            println!("GHOST V49B REFUND DOOR PASSED {name} last_slot={} landed={} delivered_by=relayer market_account=untouched payload_bytes={} instruction_bytes={} compute_units={cu}",r.order.expiry,r.slot,pay.len(),ix.data.len());
        }
    }}
    // ---------- beside the ledger: a refund of an order that was filled ----------
    // The refund relation accepts it, since the order's last slot has passed; the note is spent, and the pool says so.
    {
        let k=&plan.markets[extra.market];let slot=302;at(&mut m,slot);let d=prove_op(&extra.name,&prover,&l,&nf,std::slice::from_ref(&extra.spent),&extra.built,None,&Keys(vec![&k.key]));proofs+=1;
        let pay=payload(&extra_wire[..PROOF_BYTES],&d.serialize().unwrap());let pool=door_accounts(&e,&relayer,&k.solana,&d);
        refusals.add("refund_of_an_order_that_was_filled",7043,"t300 order filled",slot,attempt(&m,&e,&l.a,&relayer,&pay,slot+32,&|dg|refund_door(&e,&relayer,dg,&k.base,extra.not_before,&extra_wire[PROOF_BYTES+5*32..],&pool),7043));
        // A stage lives 32 slots. After its last slot it takes no more of its payload and no door acts on it; its
        // owner cancels it and has the rent back.
        let dg=digest_of(&pay);let opened=run(&m,&begin(&e,&relayer,&dg,slot+32,pay.len(),&[]),&l.a,"stage begin").0;let (complete,_,_)=stage(&m,&e,&l.a,&relayer,&pay,slot+32);
        at(&mut m,slot+32);
        run(&m,&write(&e,&relayer,&dg,0,&pay[..100]),&opened,"stage write in its last slot");
        assert!(refuse(&m,&refund_door(&e,&relayer,&dg,&k.base,extra.not_before,&extra_wire[PROOF_BYTES+5*32..],&pool),&complete,7043).is_ok(),"in its last slot a stage is still acted on: the door reaches the pool");
        at(&mut m,slot+33);
        refusals.add("stage_written_after_its_last_slot",7423,"t300 order filled",slot+33,refuse(&m,&write(&e,&relayer,&dg,0,&pay[..100]),&opened,7423));
        refusals.add("door_asked_to_act_on_a_stage_after_its_last_slot",7424,"t300 order filled",slot+33,refuse(&m,&refund_door(&e,&relayer,&dg,&k.base,extra.not_before,&extra_wire[PROOF_BYTES+5*32..],&pool),&complete,7424));
        let (after,cu)=run(&m,&cancel(&e,&relayer,&dg),&complete,"stage cancel");assert_eq!((peek(&after,&stage_key(&e,&relayer,&dg)),get(&after,&relayer).lamports),(Account::default(),get(&l.a,&relayer).lamports));
        println!("GHOST V49B STAGE CANCELLED AFTER ITS LAST SLOT rent_returned={} compute_units={cu}",rent(ST_HEADER+pay.len()));
    }
    // ---------- the end ----------
    assert!(book.len()==2&&plan.refunds.iter().all(|r|book.iter().any(|(n,_)|n.utxo_hash==r.spent.utxo_hash)),"the service's book holds the two orders it never filled, and they were paid back without it");
    for k in &plan.markets{let acc=get(&l.a,&k.solana);let last=plan.ops.iter().rev().find(|o|o.market==k.index).unwrap();assert_eq!((n64(&acc.data[P_VERSION..P_PHASE]),n64(&acc.data[P_PHASE..P_STATE])),(last.row.version+1,last.row.phase[1]));
        fs::write(snap.join(format!("final-{}.market.bin",k.label)),&acc.data).unwrap();}
    fs::write(snap.join("final.tree.bin"),&get(&l.a,&tree).data).unwrap();
    for (name,rows) in [("leaves.tsv",&l.leaf_rows),("operations.tsv",&l.op_rows),("records.tsv",&l.record_rows),("lamports.tsv",&l.lamport_rows),("tokens.tsv",&l.token_rows),("accounts.tsv",&l.account_rows),("deposits.tsv",&l.deposit_rows),("scans.tsv",&l.scan_rows),
        ("stages.tsv",&l.stage_rows),("instructions.tsv",&l.ix_rows),("refusals.tsv",&refusals.rows),("notes.tsv",&note_rows),("markets.tsv",&market_rows),("measures.tsv",&measure_rows)]{fs::write(snap.join(name),rows).unwrap();}
    // The addresses and the amounts every instruction of the run was held against.
    let mut address_rows=String::new();
    for (name,key) in [("program",app),("pool",spp),("tree",tree),("custody",sol),("protocol_config",config),("ring_account",ring_auth),("token_program",token_pid),("pool_authority",auth)]{writeln!(address_rows,"{name}\t{}",hex(key.as_ref())).unwrap();}
    for (i,k) in plan.markets.iter().enumerate(){for (what,key) in [("market",k.solana),("mint",mint_keys[i]),("vault",vaults[i]),("creator_tokens",creator_tokens[i])]{writeln!(address_rows,"{what}_{}\t{}",k.label,hex(key.as_ref())).unwrap();}}
    for (name,v) in [("rent_nullifier_record",nf_rent),("rent_ring_account",ring_rent),("rent_market",market_rent),("rent_empty",rent0),("tree_fee",fee),("wallet_start",WALLET),("ring_bump",u64::from(ring_bump)),("expiry",EXPIRY)]{writeln!(address_rows,"{name}\t{v}").unwrap();}
    fs::write(snap.join("addresses.tsv"),address_rows).unwrap();
    assert_eq!((plan.ops.len(),plan.refunds.len(),hidden_orders,public_orders,deposits,l.leaves,plan.leaves),(16,2,8,4,8,70,70));
    println!("GHOST V49B MARKET PROGRAM RAN markets=3 transitions={} refunds={} hidden_orders={hidden_orders} public_orders={public_orders} deposits={deposits} pool_proofs={proofs} refused={} leaves={} history={} instructions={} markets_reopened_from_their_account={reopened} markets_handed_over_by_their_creator={handed_over} payments_opened_from_what_a_door_published={opened_by_result}",
        plan.ops.len(),plan.refunds.len(),refusals.count,l.leaves,l.history,l.steps);
}
V49B_HOST_RUST
cat > "$C/check.py" <<'V49B_CHECK_PY'
"""V49B separate check of what the market program run left. Shares no code with the Rust test, the relations or
the program.

It states the launch profile and the rules of an order in plain numbers and computes the three markets again from
the twelve orders, in ledger order, in plain integers; holds those numbers against the ones V49A proved. It
derives every address; recomputes with its own Poseidon every order commitment, every note of the tree and every
nullifier. Then it reads the ledger instruction by instruction, from the bytes: the registration, the creation of
each market, every deposit, every order, every stage and every door. For each transition it writes the statement
as the program does -- from the market account before, the staged pool transaction and what came with the
instruction -- and holds it against the statement the circuit tool proved; decrypts the checkpoint with the pool
key and accepts it only if it recomputes the state hash and both reserve notes; opens what was paid with the
secret of the one who was paid; and rebuilds the market account that must follow, byte for byte. It rebuilds the
Merkle root after every operation, derives every stage and every nullifier record, follows every lamport and
every token, sizes every transaction, holds the 172 refusals against its own table, and searches everything the
run published for whoever it names and for every number it must hide.
It verifies no proof: the circuit tool and the programs did, and their verdicts are read from the evidence. It
does not open the encrypted bodies of the notes: the run did, with the SDK, and what it found is recomputed here.
"""
import hashlib, json, re, sys
from pathlib import Path

c = Path(sys.argv[1]); e = c / 'evidence'; fx = c / 'fixtures'; sn = c / 'snapshots'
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

# ----- the run, as this checker states it -----
RING_ID = bytes([84]) * 32; MARKET_SEED = b'ghost-v49-market'; STAGE_SEED = b'ghost-v49-stage'; SYSTEM = bytes(32); SOL = bytes(32); EXPIRY = 1_900_000_000
MARKETS = [('t300', 300, 71, 'Ghost Three', 'GHTHREE', 'https://example.invalid/ghost-three.json'), ('t200', 200, 72, 'Ghost Two', 'GHTWO', 'https://example.invalid/ghost-two.json'),
           ('t400', 400, 73, 'Ghost Four', 'GH400', '')]   # label, fee tier, the byte of its synthetic mint, name, symbol, metadata link
LABELS = [m[0] for m in MARKETS]; BPS = {m[0]: m[1] for m in MARKETS}; MINT = {m[0]: bytes([m[2]]) * 32 for m in MARKETS}
ROLES = ['creator', 'platform', 'alice', 'bob', 'service', 'relayer', 'funder', 'governance', 'stranger']
# The ledger order after the registration and the activation of the ring: slot, what happens, its name.
STEPS = [(110, 'create', 't300'), (110, 'create', 't200'), (110, 'create', 't400'), (111, 'supply', 't300'), (112, 'supply', 't200'), (113, 'supply', 't400'), (114, 'fund', 'fund_alice'),
         (120, 'move', 't300_open'), (124, 'move', 't200_open'), (128, 'move', 't400_open'),
         (140, 'hidden', 't300_order_buy_a'), (146, 'move', 't300_buy_a'), (150, 'public', 't300_order_buy_b'), (154, 'move', 't300_buy_b'), (156, 'public', 't200_order_buy'), (160, 'move', 't200_buy'),
         (164, 'hidden', 't300_order_sell_a'), (168, 'move', 't300_sell_a'), (172, 'move', 't300_claim_creator'), (176, 'public', 't400_order_buy'), (180, 'move', 't400_buy'),
         (184, 'hidden', 't300_order_refund_buy'), (190, 'public', 't300_order_buy_to_graduation'), (194, 'move', 't300_buy_to_graduation'), (200, 'hidden', 't200_order_sell_all'), (204, 'move', 't200_sell_all'),
         (210, 'hidden', 't300_order_pool_buy'), (214, 'move', 't300_pool_buy'), (220, 'hidden', 't400_order_sell_all'), (224, 'move', 't400_sell_all'), (231, 'refund', 't300_refund_buy'),
         (240, 'hidden', 't300_order_pool_sell'), (244, 'move', 't300_pool_sell'), (250, 'move', 't300_claim_platform'), (254, 'move', 't300_claim_creator_again'), (260, 'hidden', 't300_order_refund_sell'),
         (301, 'refund', 't300_refund_sell')]
SOL9 = 10**9
# The twelve orders: its market, its maker, how it is made, its side, its limit in lamports for a million tokens
# (None: exactly the price it is filled at), its last slot, and what it holds: lamports, or ('net', n) for the
# payment whose amount after the fee is n, ('room', n) for what the curve has left and n more, ('paid', fill) for
# the note that fill paid its maker.
ORDERS = {'t300_order_buy_a': ('t300', 'alice', 'hidden', SIDE_BUY, None, 146, SOL9), 't300_order_buy_b': ('t300', 'bob', 'public', SIDE_BUY, 50 * 10**6, 1000, 2_500_000_000),
          't200_order_buy': ('t200', 'bob', 'public', SIDE_BUY, 100 * 10**6, 1000, ('net', 28 * SOL9)), 't300_order_sell_a': ('t300', 'alice', 'hidden', SIDE_SELL, None, 1000, ('paid', 't300_buy_a')),
          't400_order_buy': ('t400', 'bob', 'public', SIDE_BUY, 100 * 10**6, 1000, ('net', 28 * SOL9)), 't300_order_refund_buy': ('t300', 'alice', 'hidden', SIDE_BUY, 1, 230, 500_000_000),
          't300_order_buy_to_graduation': ('t300', 'bob', 'public', SIDE_BUY, 500 * 10**6, 1000, ('room', 3 * SOL9)), 't200_order_sell_all': ('t200', 'bob', 'hidden', SIDE_SELL, 1, 1000, ('paid', 't200_buy')),
          't300_order_pool_buy': ('t300', 'alice', 'hidden', SIDE_BUY, 1000 * 10**6, 1000, 5 * SOL9), 't400_order_sell_all': ('t400', 'bob', 'hidden', SIDE_SELL, 1, 1000, ('paid', 't400_buy')),
          't300_order_pool_sell': ('t300', 'bob', 'hidden', SIDE_SELL, 0, 1000, ('paid', 't300_buy_b')), 't300_order_refund_sell': ('t300', 'alice', 'hidden', SIDE_SELL, 10**15, 300, ('paid', 't300_pool_buy'))}
# Which order a fill spends, which order a refund pays back, and whom a claim pays.
FILLS = {'t300_buy_a': 't300_order_buy_a', 't300_buy_b': 't300_order_buy_b', 't200_buy': 't200_order_buy', 't300_sell_a': 't300_order_sell_a', 't400_buy': 't400_order_buy',
         't300_buy_to_graduation': 't300_order_buy_to_graduation', 't200_sell_all': 't200_order_sell_all', 't300_pool_buy': 't300_order_pool_buy', 't400_sell_all': 't400_order_sell_all', 't300_pool_sell': 't300_order_pool_sell'}
REFUNDS = {'t300_refund_buy': 't300_order_refund_buy', 't300_refund_sell': 't300_order_refund_sell'}
CLAIMS = {'t300_claim_creator': 'creator', 't300_claim_platform': 'platform', 't300_claim_creator_again': 'creator'}
EXTRA = 't300_refund_of_a_filled_order'
# A transition's window is two slots before the slot it lands in and thirty after it, with two exceptions: one
# opening lands in the first slot of its window, and one fill in the last slot of its window and of its order.
WINDOW = {name: [slot - 2, slot + 30] for slot, kind, name in STEPS if kind == 'move'}; WINDOW['t200_open'] = [124, 156]; WINDOW['t300_buy_a'] = [114, 146]
MOVES = [name for _, kind, name in STEPS if kind == 'move']; SLOT = {name: slot for slot, _, name in STEPS}
assert len(MOVES) == 16 and set(FILLS) | set(CLAIMS) | {f'{m}_open' for m in LABELS} == set(MOVES) and set(FILLS.values()) | set(REFUNDS.values()) == set(ORDERS), 'the plan: sixteen transitions, twelve orders, ten filled and two paid back'
for name, w in WINDOW.items(): assert w[0] <= SLOT[name] <= w[1] and w[1] - w[0] == 32, f'{name}: lands inside its window of 32 slots'
market_of = lambda name: name[:4]

def table(name, width, where=None):
    rows = [line.split('\t') for line in ((where or sn) / name).read_text().splitlines()]
    assert rows and all(len(r) == width for r in rows), f'{name}: rows of {width} fields'
    return rows
def listing(name):
    """A fixture list: a name, then key=value fields."""
    out = {}
    for line in (fx / name).read_text().splitlines():
        head, *rest = line.split(' '); assert head not in out, f'{name}: {head} twice'; out[head] = dict(x.split('=') for x in rest)
    return out
f32 = lambda x: x.to_bytes(32, 'big'); num = lambda b: int.from_bytes(b, 'little'); le32 = lambda v: v.to_bytes(32, 'little')
def prf(label, n): return int.from_bytes(b'\x00' + sha(b'GHOST V49B fixture' + label.encode() + n.to_bytes(8, 'little'))[1:], 'big')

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
SPP = b58('ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW'); TOKEN = b58('TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA'); ATA = b58('ATokenGPvbdGVxr1b2hvZbsiqW5xWH25efTNsLJA8knL')
ring_account = pda([b'ring_auth'], RING_ID); RING_BUMP = bump_of([b'ring_auth'], RING_ID); tree = pda([b'tree', (0).to_bytes(2, 'little')], SPP); custody = pda([b'sol_interface', b'\x00'], SPP); protocol_config = pda([b'protocol_config'], SPP)
market_address = {m: pda([MARKET_SEED, MINT[m]], RING_ID) for m in LABELS}; market_bump = {m: bump_of([MARKET_SEED, MINT[m]], RING_ID) for m in LABELS}; vault = {m: pda([b'spl_asset_vault', MINT[m]], SPP) for m in LABELS}
rent = lambda size: (128 + size) * 6960          # lamports that exempt an account of `size` bytes from rent
RECORD_RENT, RING_RENT, MARKET_RENT, FEE, WALLET = rent(11), rent(69), rent(1008), 5000, 400 * SOL9
info = {r[0]: r[1] for r in table('addresses.tsv', 2)}
pools = [l.split(' ') for l in (fx / 'pools.txt').read_text().splitlines()]
assert pools == [[m, str(BPS[m]), market_address[m].hex(), MINT[m].hex(), str(market_bump[m])] for m in LABELS], 'pools.txt: each market at the program address of its mint'
roles = {l.split(' ')[0]: l.split(' ') for l in (fx / 'roles.txt').read_text().splitlines()}
assert list(roles) == ROLES and all(len(r) == 6 for r in roles.values()), 'roles.txt: the nine roles'
wallets = {}
for r, (_, key, owner, viewing, nk, secret) in roles.items():
    w = dict(key=bytes.fromhex(key), owner=int(owner, 16), viewing=bytes.fromhex(viewing), nk=int(nk, 16), secret=be(bytes.fromhex(secret)))
    assert len(w['key']) == 32 and len(w['viewing']) == 33 and len(secret) == 62 and on_curve(w['key']), f'{r}: a wallet key'
    # What a note commits to of its owner: the kind of key and the key, with the nullifier public key.
    assert w['nk'] == poseidon(w['secret']) and w['owner'] == poseidon(hash_bytes(b'\x53' + w['key']), w['nk']), f'{r}: nullifier key and owner hash'
    w['view'] = hash_bytes(w['viewing']); w['address'] = poseidon(w['owner'], w['view']); wallets[r] = w
# A market's address owns its notes under the nullifier key nobody holds a secret for; what is sent to it is
# encrypted to the service's viewing key.
for m in LABELS:
    assert not on_curve(market_address[m]), f'{m}: a market address is no key'
    wallets[f'market_{m}'] = dict(key=market_address[m], owner=poseidon(hash_bytes(b'\x53' + market_address[m]), ZERO_NULLIFIER_PUBKEY), viewing=wallets['service']['viewing'], nk=ZERO_NULLIFIER_PUBKEY, secret=0)
key = {r: w['key'] for r, w in wallets.items()}; assert len(set(key.values())) == 12, 'the wallets and the markets are distinct'
creator_tokens = {m: pda([key['creator'], TOKEN, MINT[m]], ATA) for m in LABELS}
want = {'program': RING_ID, 'pool': SPP, 'tree': tree, 'custody': custody, 'protocol_config': protocol_config, 'ring_account': ring_account, 'token_program': TOKEN}
for m in LABELS: want.update({f'market_{m}': market_address[m], f'mint_{m}': MINT[m], f'vault_{m}': vault[m], f'creator_tokens_{m}': creator_tokens[m]})
for k, v in want.items(): assert info[k] == v.hex(), f'addresses.tsv: {k}'
assert len(set(want.values()) | set(key.values())) == len(want) + 12 - 3, 'the addresses of the run are distinct'
assert [int(info[k]) for k in ('rent_nullifier_record', 'rent_ring_account', 'rent_market', 'rent_empty', 'tree_fee', 'wallet_start', 'ring_bump', 'expiry')] == [RECORD_RENT, RING_RENT, MARKET_RENT, rent(0), FEE, WALLET, RING_BUMP, EXPIRY], 'rents, fee and wallets'
# The ring as every note of it carries it: the commitment to the program id. The run says the same.
RING = hash_bytes(RING_ID); assert (fx / 'ring.txt').read_text() == f'{RING_ID.hex()} {RING:064x}\n' and RING != 0, 'ring.txt: the program id and what a note carries of it'

# ----- the program as built: what its source states -----
source = (c / 'program/src/lib.rs').read_text()
def constant(name):
    m = re.search(r'^const ' + name + r':\[u8;32\]=\[([0-9,]+)\];$', source, re.M); assert m, f'the program source does not state {name}'; return bytes(int(v) for v in m.group(1).split(','))
for text in ('const ID:Pubkey=Pubkey::new_from_array([84;32]);', 'const POOL_SEED:&[u8]=b"ghost-v49-market";', 'const ST_SEED:&[u8]=b"ghost-v49-stage";', 'const SUPPLY:u64=1_000_000_000_000_000;', 'const TIERS:[u64;3]=[200,300,400];',
             'compile_error!("TEST ONLY: seeded verifying keys and synthetic keys; never deploy");', 'const PLEN:usize=1008;', 'const ST_CHUNK:usize=900;', 'const ST_MAX:usize=2048;'):
    assert source.count(text) == 1, f'the program source does not state {text}'
# The ring and the platform's address are fixed in the build, and they are the ones of this run.
assert constant('RING_FIELD') == le32(RING) and constant('PLATFORM') == le32(wallets['platform']['owner']) and constant('MODULUS') == le32(R), 'the ring, the platform and the field order in the program source'
assert sorted(set(re.findall(r'tag::([A-Z_]+)', source))) == ['CREATE_RING_CONFIG', 'RING_DEPOSIT', 'RING_TRANSACT'], 'the pool instructions the program names'
# A market's address is raised to a signer in one place: the call to the pool that one of the two doors has opened.
assert source.count('invoke_signed(&ix,infos,') == 2 and source.count('&[POOL_SEED,mint,&mb]') == 1 and source.count('call_pool(') == 6 and source.count(',Some((') == 2, 'where the program signs for a market'
# The two verifying keys inside the program are the files the circuit tool exported for the proofs of this run.
market_key = (c / 'verifier/market.verifying_key.solana.bin').read_bytes(); refund_key = (c / 'verifier/refund.verifying_key.solana.bin').read_bytes()
assert (len(market_key), len(refund_key)) == (448 + 34 * 64, 448 + 7 * 64) and market_key != refund_key[:len(market_key)], 'the two verifying keys: 33 and 6 public fields'

# ----- hashes of the two relations, as MARKET-DOOR.md states them. The tags are ASCII: GHOSTORD, GHOSTMKC, ... -----
tag = lambda text: int.from_bytes(text.encode(), 'big')
ORDER_DOMAIN = tag('GHOSTORD'); assert ORDER_DOMAIN == 0x47484f53544f5244, 'the domain of an order hash'
def order_hash(o): w = wallets[o['who']]; return poseidon(ORDER_DOMAIN, o['side'], o['limit'], o['last_slot'], o['nonce'], poseidon(w['owner'], w['view']))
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

# ----- the three markets, computed here from the orders, in ledger order -----
def price_of(side, d, held):
    """The least limit a buy accepts and the greatest a sale accepts: the price it is filled at, rounded to the unit."""
    return -(-(held - d['change']) * PRICE_UNIT // d['out']) if side == SIDE_BUY else d['out'] * PRICE_UNIT // held
state = {m: None for m in LABELS}; version = {m: 0 for m in LABELS}; rows = {}; orders = {}; paid = {}; order_count = 0
vec = lambda s: [s['base'], s['quote'], s['platform'], s['creator']]
for slot, kind, name in STEPS:
    m = market_of(name) if kind != 'fund' else None
    if kind in ('hidden', 'public'):
        _, who, way, side, limit, last_slot, holds = ORDERS[name]; assert way == kind and ORDERS[name][0] == m; s = state[m]; bps = BPS[m]
        held = holds if isinstance(holds, int) else payment_for(holds[1], bps) if holds[0] == 'net' else payment_for(GRADUATION - s['quote'], bps) + holds[1] if holds[0] == 'room' else paid[holds[1]][0]
        if not isinstance(holds, int) and holds[0] == 'paid': assert paid[holds[1]][1] == who and side == SIDE_SELL, f'{name}: its maker sells what a fill paid her'
        if limit is None: limit = price_of(side, (buy(s, bps, held) if side == SIDE_BUY else sell(s, bps, held))[1], held)
        order_count += 1; orders[name] = dict(name=name, market=m, who=who, way=way, side=side, limit=limit, last_slot=last_slot, nonce=prf('order-nonce', order_count) % 2**64, held=held, slot=slot)
        assert slot <= last_slot, f'{name}: made before it lapses'
    elif kind == 'move':
        s = state[m]; bps = BPS[m]; w = WINDOW[name]; old = dict(base=0, quote=0, platform=0, creator=0, phase=CURVE) if s is None else s
        row = dict(name=name, market=m, old=vec(old), version=version[m], window=w, slot=slot, change=0, order=None, delta=[0] * 4, aux=[0] * 3, payee='creator')
        if name.endswith('_open'):
            assert s is None; n = dict(FRESH); row.update(op=OPEN, amount=SUPPLY)
        elif name in FILLS:
            o = orders[FILLS[name]]; assert o['market'] == m and s is not None, f'{name}: fills an order of its own market, once it is open'
            # A fill lands no later than its window ends, and its window ends no later than the order's last slot.
            assert w[1] <= o['last_slot'], f'{name}: a fill lands no later than the last slot of its order'
            n, d = (buy if o['side'] == SIDE_BUY else sell)(s, bps, o['held'], o['limit'], o['last_slot'], w[1])
            row.update(op=BUY if o['side'] == SIDE_BUY else SELL, amount=o['held'], change=d['change'], order=o, delta=[d['out'], d['fee'], d['gross'], d['part']], aux=d['aux'], payee=o['who'])
            paid[name] = (d['out'], o['who']); o['filled_by'] = name
        else:
            who = CLAIMS[name]; assert s is not None and s[who] >= 1, f'{name}: something is owed'; n = dict(s, **{who: 0}); row.update(op=CLAIM_PLATFORM if who == 'platform' else CLAIM_CREATOR, amount=s[who], payee=who)
        trade = row['op'] in (BUY, SELL); pp = int(trade and old['phase'] == POOL); graduating = int(n['phase'] == POOL and old['phase'] == CURVE)
        row.update(new=vec(n), phase=[old['phase'], n['phase']], flags=[int(row['op'] == OPEN), int(row['op'] == BUY), int(row['op'] == SELL), int(row['op'] == CLAIM_PLATFORM), int(row['op'] == CLAIM_CREATOR), pp, graduating, int(version[m] == 1), int(row['change'] > 0)])
        rows[name] = row; state[m] = n; version[m] += 1
    elif kind == 'refund':
        o = orders[REFUNDS[name]]; assert slot == o['last_slot'] + 1 and 'filled_by' not in o, f'{name}: the first slot after the last slot of an order nobody filled'; o['refunded_by'] = name
assert all(('filled_by' in o) != ('refunded_by' in o) for o in orders.values()), 'every order is filled or paid back, and none is both'
assert (rows['t300_buy_to_graduation']['phase'], rows['t300_buy_to_graduation']['change'], rows['t300_buy_to_graduation']['new'][1]) == ([CURVE, POOL], 3 * SOL9, GRADUATION), 'the buy that completes the curve: the market graduates and three SOL go back'
assert [rows[f'{m}_sell_all']['new'][:2] for m in ('t200', 't400')] == [[SUPPLY, 0]] * 2 and [rows[f'{m}_buy']['delta'][0] for m in ('t200', 't400')] == [SUPPLY // 2] * 2, 'half the supply bought and sold back: the curve returns what it took'
# The run's own table says the same numbers: the state before and after, the phases, the operation, the version,
# the window, the amounts, the output, the fee, its split, the remainders, the flags, the fee tier, who is paid, and
# the order.
def flat(r): o = r['order']; return r['old'] + r['new'] + r['phase'] + [r['op'], r['version']] + r['window'] + [r['amount'], r['change']] + r['delta'] + r['aux'] + r['flags'] + [BPS[r['market']], ROLES.index(r['payee'])] + ([o['side'], o['limit'], o['last_slot'], o['nonce'], ROLES.index(o['who'])] if o else [0] * 5)
econ = [l.split(' ') for l in (fx / 'economics.txt').read_text().splitlines()]
assert [(l[0], [int(v) for v in l[1:]]) for l in econ] == [(n, flat(rows[n])) for n in MOVES], 'economics.txt: the sixteen transitions as computed here'
# They are the numbers V49A proved: the same orders against the same states. Only the windows, the last slots and
# the numbers drawn for the orders differ.
v49a = {l.split(' ')[0]: [int(v) for v in l.split(' ')[1:]] for l in (c / 'reference/v49a-economics.txt').read_text().splitlines()}
assert set(v49a) == set(MOVES), 'the transitions of V49A'
same = lambda v: v[:12] + v[14:36] + v[38:]
for n in MOVES: assert same(v49a[n]) == same(flat(rows[n])) and len(v49a[n]) == 39, f'{n}: not the numbers V49A proved'

# ----- the orders: what each commits to -----
order_list = listing('orders.txt'); assert list(order_list) == [name for _, kind, name in STEPS if kind in ('hidden', 'public')], 'orders.txt: the twelve orders in ledger order'
for name, o in orders.items():
    o['hash'] = order_hash(o); o['terms'] = bytes([o['side']]) + o['limit'].to_bytes(8, 'little') + o['last_slot'].to_bytes(8, 'little') + o['nonce'].to_bytes(8, 'little'); l = order_list[name]
    assert [l[k] for k in ('market', 'way', 'maker', 'side', 'limit', 'last_slot', 'nonce', 'amount', 'order_hash')] == [o['market'], o['way'], o['who'], str(o['side']), str(o['limit']), str(o['last_slot']), str(o['nonce']), str(o['held']), f32(o['hash']).hex()], f'{name}: orders.txt'
assert len({o['hash'] for o in orders.values()}) == len({o['nonce'] for o in orders.values()}) == 12, 'orders and the numbers drawn for them are distinct'

# ----- the notes: every leaf of the tree, opened -----
# The run wrote the opening of each note it found on the ledger. Each is recomputed here: its commitment, and its
# nullifier under the nullifier secret of its owner (zero for a market's address).
note_rows = table('notes.tsv', 10); notes = {}; by_leaf = {}
assert [r[0] for r in note_rows] == [str(i) for i in range(70)], 'notes.tsv: the seventy notes, in the order of their leaves'
for leaf, made_by, owner, asset, amount, blinding, carried, h, nullifier, what in note_rows:
    leaf = int(leaf); amount = int(amount); blinding = int(blinding, 16); assert leaf not in by_leaf and owner in wallets and 0 < blinding < R and 0 <= amount < 2**64, f'leaf {leaf}: notes.tsv'
    asset_bytes = SOL if asset == 'sol' else MINT[asset]; ring_data = 0
    if what == 'order':
        o = orders[made_by]; assert carried == f32(o['hash']).hex() and owner == f"market_{o['market']}" and amount == o['held'] and asset == ('sol' if o['side'] == SIDE_BUY else o['market']), f'{made_by}: the order note'
        ring_data = o['hash']; o['note'] = leaf
    else: assert carried == '-', f'leaf {leaf}: only an order note carries ring data'
    value = commitment(wallets[owner]['owner'], asset_bytes, amount, blinding, ring_data); assert f32(value).hex() == h, f'leaf {leaf} ({made_by}): the commitment of the opening'
    n = poseidon(value, blinding, wallets[owner]['secret']); assert f32(n).hex() == nullifier, f'leaf {leaf} ({made_by}): the nullifier'
    by_leaf[leaf] = dict(leaf=leaf, made_by=made_by, owner=owner, asset=asset, asset_bytes=asset_bytes, amount=amount, blinding=blinding, ring_data=ring_data, hash=value, nullifier=n, what=what)
assert sorted(by_leaf) == list(range(70)) and len({n['hash'] for n in by_leaf.values()}) == len({n['nullifier'] for n in by_leaf.values()}) == len({n['blinding'] for n in by_leaf.values()}) == 70, 'seventy notes, each with its own commitment, nullifier and blinding'
leaf_rows = table('leaves.tsv', 4); assert [(int(r[0]), r[3]) for r in leaf_rows] == [(i, f32(by_leaf[i]['hash']).hex()) for i in range(70)], 'leaves.tsv: the seventy notes in order'
made = {}
for i in range(70): made.setdefault(by_leaf[i]['made_by'], []).append(by_leaf[i])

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

# ----- the proofs of this run: what the circuit tool proved and exported -----
def exported(name, count):
    """The proof on the wire: 256 bytes and the statement, as the circuit tool exported them for the program; the
    statement is the one the first phase wrote, and the exported key is the key inside the program."""
    w = (c / 'export' / name / 'instruction_data.bin').read_bytes(); assert len(w) == 256 + 32 * count, f'{name}: a proof and {count} fields'
    assert w[256:] == (fx / f'{name}.public.le').read_bytes() == (c / 'export' / name / 'public_inputs.solana.bin').read_bytes() and w[:256] == (c / 'export' / name / 'proof.solana.bin').read_bytes(), f'{name}: the exported proof and statement'
    assert (c / 'export' / name / 'verifying_key.solana.bin').read_bytes() == (market_key if count == 33 else refund_key), f'{name}: the exported key is not the key inside the program'
    assert 'Proof verified' in (e / f'verify-{name}.txt').read_text(), f'{name}: the circuit tool did not report its proof as verified'
    return w[:256], [w[256 + 32 * i:288 + 32 * i] for i in range(count)]
proofs = {n: exported(n, 33) for n in MOVES}; refund_proofs = {n: exported(n, 6) for n in list(REFUNDS) + [EXTRA]}
assert len({p for p, _ in list(proofs.values()) + list(refund_proofs.values())}) == 19, 'nineteen proofs'
# The pool keys are a test secret of this candidate. Two keys of each market are taken on trust: the one its
# creator chose when she opened it and the one the first move chose. Every later one is the successor of the one
# before.
keyfile = [l.split(' ') for l in (fx / 'pool-keys.txt').read_text().splitlines()]; keys = {}
assert [(m, int(v)) for m, v, _ in keyfile] == [(rows[n]['market'], rows[n]['version'] + 1) for n in MOVES], 'pool-keys.txt: one key per state'
for label, v, h in keyfile:
    k = int(h, 16); v = int(v); assert 0 < k < R, f'{label}: pool key {v}'
    if v >= 3: assert k == next_pool_key(keys[label, v - 1]), f'{label}: pool key {v} is not the successor of the one before'
    if v == 2: assert k != next_pool_key(keys[label, 1]), f'{label}: the first move kept a key its creator can compute'
    keys[label, v] = k
assert len(set(keys.values())) == 16, 'pool keys repeat'

# ----- the run on the simulated ledger, instruction by instruction -----
ix_rows = table('instructions.tsv', 7); acc = table('accounts.tsv', 5); lam = table('lamports.tsv', 4); tok = table('tokens.tsv', 4); rec = table('records.tsv', 6)
def named(name, width, kinds):
    """A table with one row for each instruction of the kinds given, in ledger order, by the name of the instruction."""
    found = table(name, width); assert [r[0] for r in found] == [f'{k}_{n}' if k in ('create', 'supply') else n for _, k, n in STEPS if k in kinds], f'{name}: one row for each of its instructions, in ledger order'
    return {r[0]: r for r in found}
ops_t = named('operations.tsv', 14, ('hidden', 'move', 'refund')); dep_t = named('deposits.tsv', 12, ('supply', 'fund', 'public')); stage_t = named('stages.tsv', 10, ('move', 'refund'))
market_t = table('markets.tsv', 6); measure_t = named('measures.tsv', 5, ('create', 'supply', 'fund', 'hidden', 'public', 'move', 'refund'))
WATCHED = ROLES + ['tree', 'custody', 'ring_account'] + [f'market_{m}' for m in LABELS]; watched_key = {**key, 'tree': tree, 'custody': custody, 'ring_account': ring_account}
TOKENS = [x for m in LABELS for x in (f'creator_tokens_{m}', f'vault_{m}')]
accounts_of = {}
for r in acc: accounts_of.setdefault(r[0], []).append(r)
lamports_of = {}
for r in lam: lamports_of.setdefault(r[0], []).append(r)
tokens_of = {}
for r in tok: tokens_of.setdefault(r[0], []).append(r)
def meta(k, signer, writable): return [k.hex(), str(int(signer)), str(int(writable))]
def legacy_bytes(metas, data, extra=0):
    """The size of a transaction of the common format that carries this one instruction of the program. `extra` 1
    adds the instruction that raises the compute unit limit (a proof needs more than the 200,000 units a transaction
    has by default), 2 also the one that sets a price per unit."""
    keys_ = {m[0] for m in metas} | {RING_ID.hex()}; signers = {m[0] for m in metas if m[1] == '1'}
    return 1 + 64 * len(signers) + 3 + 1 + 32 * len(keys_) + 32 + 1 + 1 + 1 + len(metas) + (2 if len(data) >= 128 else 1) + len(data) + (0, 32 + 3 + 5, 32 + 3 + 5 + 3 + 9)[extra]
balance = {w: None for w in WATCHED}; tokens = {x: (SUPPLY if x.startswith('creator') else 0) for x in TOKENS}
cursor = 0; published = []; summary = []
def take(name, slot, program=RING_ID):
    """The next instruction of the ledger: its name, its slot, its bytes and its accounts, with what it did to every
    balance this run watches. Every balance starts where the instruction before left it."""
    global cursor
    assert cursor < len(ix_rows), f'{name}: the ledger ends before it'
    seq, s, n, p, size, count, cu = ix_rows[cursor]; assert (int(seq), n, int(s), p) == (cursor, name, slot, program.hex()), f'instructions.tsv: {name} at slot {slot} expected as instruction {cursor}, found {n} at {s}'
    data = (sn / f'{cursor:03}-{name}.ix.bin').read_bytes(); mine = accounts_of.get(name, []); metas = [r[2:] for r in mine]
    assert len(data) == int(size) and len(metas) == int(count) and [int(r[1]) for r in mine] == list(range(len(metas))), f'{name}: its bytes and accounts'
    l = lamports_of.get(name, []); assert [r[1] for r in l] == WATCHED, f'{name}: lamports.tsv'
    before = {r[1]: int(r[2]) for r in l}; after = {r[1]: int(r[3]) for r in l}
    for w in WATCHED:
        assert balance[w] is None or before[w] == balance[w], f'{name}: {w} did not start where the instruction before left it'
        balance[w] = after[w]
    tk = tokens_of.get(name, []); assert [r[1] for r in tk] == TOKENS and {r[1]: int(r[2]) for r in tk} == tokens, f'{name}: tokens.tsv'
    published.append((name, data, [bytes.fromhex(m[0]) for m in metas])); cursor += 1
    return dict(name=name, slot=slot, seq=int(seq), data=data, metas=metas, cu=int(cu), delta={w: after[w] - before[w] for w in WATCHED}, tokens={r[1]: int(r[3]) for r in tk})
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
def ring_image(active): return b'\x04' + bytes(32) + RING_ID + b'\x00\x00' + bytes([active, RING_BUMP])
t = Tree(); history = 0; queue = 0; roots = []; spent = {}; tags_seen = []; image = {}; reserve = {}; opened_results = 0; results = {}; stage_rents = 0; market_log = []
def tree_holds(x):
    snapshot = (sn / f"{x['seq']:03}-{x['name']}.tree.bin").read_bytes(); assert len(snapshot) == 40080 and f32(t.root) in snapshot, f"{x['name']}: the tree account does not hold the root computed here"
# A market account, laid out as the program source states it.
AT = dict(config=8, version=264, phase=272, state=280, anchors=312, key=376, nonce=408, cipher=440, slot=664, created=672, opened=680, graduated=688, bump=696, lengths=697, creator=700, mint=732, name=764, symbol=796, link=806, end=1008)
for k, v in AT.items():
    if k != 'end': assert source.count(f'const P_{k.upper()}:usize={v};') == 1, f'the program source does not put {k} at {v}'
def put(img, at, value): img[at:at + len(value)] = value
def deposit_step(x, by, entries_want, token_market=None):
    """One ring deposit, read from its bytes alone: each entry names an asset, an amount, a hash of its owner and the
    hash its ring data commits to. Those and the ring are the leaf. `entries_want` are the notes it must make."""
    global history
    name = x['name']; assert x['data'][:2] == bytes([2, 18]), f'{name}: the deposit door and the pool\'s ring_deposit'
    kinds, entries = read_deposit(x['data'][2:], name); assert len(entries) == len(entries_want), f'{name}: one entry per note'
    for en, n in zip(entries, entries_want):
        assert (en['asset'], en['amount'], be(en['ring_data_hash'])) == ('sol' if n['asset'] == 'sol' else 'token', n['amount'], n['ring_data']), f'{name}: an entry'
        assert be(en['owner_utxo_hash']) == poseidon(wallets[n['owner']]['owner'], n['blinding']), f'{name}: the hidden owner of an entry'
        leaf = poseidon(3, 0, hash_bytes(n['asset_bytes']), en['amount'], 0, poseidon(be(en['ring_data_hash']), RING), be(en['owner_utxo_hash'])); assert leaf == n['hash'] and n['leaf'] == len(t.leaves), f'{name}: the leaf an entry makes'
        t.append(leaf); tags_seen.append(en['tag']); assert be(en['tag']) < R and en['tag'] not in key.values(), f'{name}: a tag that names nobody'
        if n['what'] == 'order':
            # A public order: the body, for the market's viewing key alone, holds the blinding, the terms and the address.
            assert en['key'][0] == 4 and en['key'] not in [w['viewing'] for w in wallets.values()] and len(en['ciphertext']) == 32 + 25 + 99, f'{name}: a body of 156 bytes under a key of this deposit alone'
        else: assert (en['ciphertext'], en['salt']) == (b'', bytes(16)), f'{name}: no body'
    lamports = sum(n['amount'] for n in entries_want if n['asset'] == 'sol'); units = sum(n['amount'] for n in entries_want if n['asset'] != 'sol')
    head = [meta(tree, 0, 1), meta(key[by], 1, 1), meta(ring_account, 0, 0), meta(SPP, 0, 0)]; rest = {m[0] for m in x['metas'][4:]}
    assert x['metas'][:4] == head and sum(int(m[1]) for m in x['metas']) == 1 and custody.hex() in rest, f'{name}: the tree, the depositor as only signer, the ring\'s address unsigned, the pool, custody'
    if units: assert token_market and {MINT[token_market].hex(), creator_tokens[token_market].hex(), vault[token_market].hex(), TOKEN.hex()} <= rest and kinds == [('sol', None), ('token', bump_of([b'spl_asset_vault', MINT[token_market]], SPP))], f'{name}: the token accounts'
    else: assert kinds == [('sol', None)], f'{name}: lamports only'
    history += 1; roots.append(f32(t.root)); tree_holds(x); d = dep_t[name]
    assert d[1:11] == [str(x['slot']), by, str(lamports), str(units), str(len(entries_want)), str(len(t.leaves)), str(history), f32(t.root).hex(), str(len(x['data'])), str(len(x['metas']))] and int(d[11]) == x['cu'], f'{name}: deposits.tsv'
    settled(x, {by: -lamports, 'custody': lamports}, {f'creator_tokens_{token_market}': tokens[f'creator_tokens_{token_market}'] - units, f'vault_{token_market}': tokens[f'vault_{token_market}'] + units} if units else None)
    assert measure_t[name][1:] == ['public_order' if entries_want[0]['what'] == 'order' else 'deposit', str(len(x['data'])), str(len(x['metas'])), str(x['cu'])], f'{name}: measures.tsv'
    size_of(x, 'public order' if entries_want[0]['what'] == 'order' else 'deposit', 0, payer=by)
def transact_step(x, door, payer, transact, spent_notes, made_notes, head_before, tail_after, stage_rent=0):
    """One ring transaction, read from its bytes: the nullifiers of the notes it spends against the newest root, the
    notes it makes, one nullifier record per input, the outputs appended under one new root. `head_before` and
    `tail_after` are the accounts a door adds around the pool's own."""
    global history, queue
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
    assert x['metas'] == head_before + pool + tail_after and {m[0] for m in x['metas'] if m[1] == '1'} == {key[payer].hex()}, f'{name}: the account list, and its payer as the only signer'
    mine = [r for r in rec if r[0] == name]; assert len(mine) == len(spent_notes), f'{name}: one nullifier record per input'
    for j, r in enumerate(mine):
        queue += 1
        assert r[1:5] == [str(j), records[j].hex(), f32(spent_notes[j]['nullifier']).hex(), str(RECORD_RENT)] and bytes.fromhex(r[5]) == b'\x08' + queue.to_bytes(8, 'little') + bytes(2), f'{name}: nullifier record {j}'
    for n in made_notes: t.append(n['hash'])
    history += 1; roots.append(f32(t.root)); tree_holds(x); o = ops_t[name]
    assert o[1:12] == [str(x['slot']), door, payer, '1', str(len(spent_notes)), str(len(made_notes)), str(len(t.leaves)), str(history), f32(t.root).hex(), str(len(x['data'])), str(len(x['metas']))] and int(o[12]) == x['cu'], f'{name}: operations.tsv'
    assert o[13].split(',') == [u['tag'].hex() for u in transact['outputs']], f'{name}: the tags in operations.tsv'
    settled(x, {payer: stage_rent - FEE, 'tree': FEE - len(spent_notes) * RECORD_RENT})
    assert sum(1 for l in log if l.startswith(f"GHOST V49B PROVED {name} rail={rail} shape={transact['shape'][0]}x{transact['shape'][1]} seconds=")) == 1, f'{name}: its pool proof in the log'
def staged(name, slot, owner):
    """A door's payload as it reached its stage: the stage is opened with the first chunk and written in order, at
    the program address of its owner and the SHA-256 digest of the payload, and its owner pays its rent."""
    global stage_rents
    x = take(f'{name}.begin', slot); d = x['data']; assert d[0] == 5 and len(d) >= 43, f'{name}: stage begin'
    digest = d[1:33]; expiry = num(d[33:41]); length = num(d[41:43]); payload = d[43:]; stage = pda([STAGE_SEED, key[owner], digest], RING_ID)
    assert expiry == slot + 32 and 256 < length <= 2048 and len(payload) == min(900, length), f'{name}: a stage of 32 slots, opened with its first chunk'
    assert x['metas'] == [meta(key[owner], 1, 1), meta(stage, 0, 1), meta(SYSTEM, 0, 0)], f'{name}: the stage is at the address of its owner and its digest'
    settled(x, {owner: -rent(84 + length)}); size_of(x, 'stage begin', 0, payer=owner); writes = 0; cu = 0
    while len(payload) < length:
        y = take(f'{name}.write{writes}', slot); w = y['data']; assert w[0] == 6 and w[1:33] == digest and num(w[33:35]) == len(payload) and 1 <= len(w) - 35 <= 900 and y['metas'] == x['metas'][:2], f'{name}: the next chunk, in order'
        payload += w[35:]; settled(y, {}); size_of(y, 'stage write', 0, payer=owner); writes += 1; cu += y['cu']
    assert len(payload) == length and sha(payload) == digest, f'{name}: what is staged is what the stage is named for'
    assert stage_t[name] == [name, str(slot), owner, stage.hex(), digest.hex(), str(length), str(writes), str(rent(84 + length)), str(x['cu']), str(cu)], f'{name}: stages.tsv'
    assert (sn / f"{x['seq'] + writes + 1:03}-{name}.payload.bin").read_bytes() == payload, f'{name}: the payload file'
    stage_rents += rent(84 + length); return digest, payload, stage, rent(84 + length), 1 + writes
log = (e / 'ledger-run.txt').read_text().splitlines()
# 100 and 102: the program registers as a ring; the pool's governance activates the ring.
x = take('registration', 100); assert x['data'] == b'\x01' and x['metas'] == [meta(key['platform'], 1, 1), meta(protocol_config, 0, 0), meta(ring_account, 0, 1), meta(SYSTEM, 0, 0), meta(SPP, 0, 0)], 'registration: the first instruction and its five accounts'
settled(x, {'platform': -RING_RENT, 'ring_account': RING_RENT}); size_of(x, 'registration', 0, payer='platform'); assert (sn / 'registration.ring.bin').read_bytes() == ring_image(0), 'the ring\'s account as registered: no authority, not active'
x = take('activation', 102, SPP); assert x['data'] == bytes([11, 1, 0]) and x['metas'] == [meta(key['governance'], 1, 0), meta(protocol_config, 0, 0), meta(ring_account, 0, 1)], 'activation: the pool\'s own instruction, signed by its governance, the authority rail left off'
settled(x, {}); assert (sn / 'activation.ring.bin').read_bytes() == ring_image(1), 'the ring\'s account once activated'
start = {w: balance[w] + (RING_RENT if w == 'platform' else 0) for w in ROLES}; assert all(v == WALLET for v in start.values()), 'every wallet starts with the same lamports'
for slot, kind, name in STEPS:
    m = market_of(name) if kind != 'fund' else None
    if kind == 'create':
        # ---- a market is created: the data is the fee tier, the creator's owner hash, the state the market will be
        # opened from and the two notes its creator deposits, then the name, the symbol and the link.
        x = take(f'create_{m}', slot); _, bps, _, title, symbol, link = MARKETS[LABELS.index(m)]; supply, lamport = made[f'supply_{m}']; opening = proofs[f'{m}_open'][1]
        assert (supply['what'], lamport['what'], supply['amount'], lamport['amount'], supply['asset'], lamport['asset'], supply['owner'], lamport['owner']) == ('supply', 'lamport', SUPPLY, DUST, m, 'sol', f'market_{m}', f'market_{m}'), f'{m}: the whole supply and one lamport, for the market\'s address'
        want_data = bytes([4]) + bps.to_bytes(2, 'little') + le32(wallets['creator']['owner']) + opening[8] + le32(supply['hash']) + le32(lamport['hash']) + bytes([len(title), len(symbol), len(link)]) + title.encode() + symbol.encode() + link.encode()
        assert x['data'] == want_data and x['metas'] == [meta(market_address[m], 0, 1), meta(key['creator'], 1, 1), meta(MINT[m], 0, 1), meta(TOKEN, 0, 0), meta(SYSTEM, 0, 0)], f'{m}: the create instruction'
        img = bytearray(1008); put(img, 0, b'GHOSTMK5'); put(img, AT['config'], b''.join(config_of(m))); put(img, AT['state'], opening[8]); put(img, AT['anchors'], le32(supply['hash']) + le32(lamport['hash']))
        put(img, AT['created'], slot.to_bytes(8, 'little')); img[AT['bump']] = market_bump[m]; put(img, AT['lengths'], bytes([len(title), len(symbol), len(link)])); put(img, AT['creator'], key['creator']); put(img, AT['mint'], MINT[m])
        put(img, AT['name'], title.encode()); put(img, AT['symbol'], symbol.encode()); put(img, AT['link'], link.encode()); image[m] = bytes(img)
        assert (sn / f"{x['seq']:03}-create_{m}.market.bin").read_bytes() == image[m], f'{m}: the market account as created'
        settled(x, {'creator': -MARKET_RENT, f'market_{m}': MARKET_RENT}); size_of(x, 'create market', 0, payer='creator'); reserve[m] = [supply, lamport]; market_log.append([f'create_{m}', str(slot), m, '0', '0', sha(image[m]).hex()])
        assert measure_t[f'create_{m}'][1:] == ['create', str(len(x['data'])), '5', str(x['cu'])], f'{m}: measures.tsv'
    elif kind == 'supply': deposit_step(take(f'supply_{m}', slot), 'creator', made[f'supply_{m}'], m)
    elif kind == 'fund':
        n, = made[name]; assert (n['owner'], n['amount'], n['asset'], n['what']) == ('alice', 12 * SOL9, 'sol', 'funding'), 'alice\'s first note'; deposit_step(take(name, slot), 'funder', [n])
    elif kind == 'public':
        o = orders[name]; n, = made[name]; assert n['leaf'] == o['note'] and o['side'] == SIDE_BUY, f'{name}: a public wallet holds lamports'; deposit_step(take(name, slot), o['who'], [n])
    elif kind == 'hidden':
        # ---- an order from shielded notes: the plain door, the anonymous rail, a relayer pays. Its maker spends one
        # note of hers; which one, the instruction says only by its nullifier.
        x = take(name, slot); o = orders[name]; assert x['data'][:2] == bytes([3, 19]), f'{name}: the plain transact door and the pool\'s ring_transact'
        tr = read_transact(x['data'][2:], name); assert len(tr['inputs']) == 1, f'{name}: one note in'
        mine = [n for n in by_leaf.values() if f32(n['nullifier']) == tr['inputs'][0][0]]; assert len(mine) == 1, f'{name}: the note its maker spends'
        note_in, = mine; outs = made[name]; assert (note_in['owner'], note_in['asset']) == (o['who'], 'sol' if o['side'] == SIDE_BUY else m) and note_in['amount'] >= o['held'], f'{name}: its maker pays with a note of her own, in the asset the order holds'
        assert [n['what'] for n in outs] == ['order'] + (['change'] if note_in['amount'] > o['held'] else []) and outs[0]['leaf'] == o['note'] and sum(n['amount'] for n in outs) == note_in['amount'], f'{name}: the order note, and the rest back to its maker'
        assert all(n['owner'] == o['who'] and n['asset'] == note_in['asset'] for n in outs[1:]), f'{name}: the change is its maker\'s'
        transact_step(x, 'plain', 'relayer', tr, [note_in], outs, [], [])
        assert measure_t[name][1:] == ['hidden_order', str(len(x['data'])), '7', str(x['cu'])], f'{name}: measures.tsv'
        size_of(x, 'hidden order', 1, payer='relayer', outputs=len(outs))
    elif kind == 'move':
        # ---- a transition: the payload is staged, then the market door.
        row = rows[name]; proof, public = proofs[name]; payer = 'creator' if row['op'] == OPEN else 'service'
        digest, payload, stage, stage_rent, staging = staged(name, slot - 1, payer)
        x = take(name, slot); d = x['data']; assert d[0] == 8 and d[1:33] == digest and len(d) == 33 + 433, f'{name}: the market door, for this stage'
        fresh = d[33:]; assert payload[:256] == proof, f'{name}: the staged proof is the one the circuit tool made'
        tr = read_transact(payload[256:], name); img = image[m]; stored_version = num(img[AT['version']:AT['phase']]); stored_phase = num(img[AT['phase']:AT['state']])
        # The statement as the program writes it: what the account holds, what the pool transaction is, what is new.
        rev = lambda b: b[::-1]
        statement = [img[AT['config'] + 32 * i:AT['config'] + 32 * i + 32] for i in range(8)] + [img[AT['state']:AT['anchors']], fresh[:32], le32(stored_phase), le32(fresh[32]), le32(stored_version), le32(num(fresh[33:41])), le32(num(fresh[41:49])),
                     img[AT['anchors']:AT['anchors'] + 32], img[AT['anchors'] + 32:AT['key']], rev(tr['outputs'][0]['hash']), rev(tr['outputs'][1]['hash']), rev(tr['private_tx_hash']), img[AT['key']:AT['nonce']], fresh[49:81]] + [fresh[81 + 32 * i:113 + 32 * i] for i in range(11)]
        assert statement == public, f'{name}: the statement the program writes from its account, the pool transaction and the instruction is not the one that was proven'
        # The program's own rules: the opening is its creator's, the clock is inside the window, the phase is one of two.
        first, last = num(fresh[33:41]), num(fresh[41:49]); assert stored_version == row['version'] and [first, last] == row['window'] and first <= slot <= last and last - first <= 32 and fresh[32] in (0, 1), f'{name}: version and window'
        assert stored_version > 0 or img[AT['creator']:AT['mint']] == key[payer], f'{name}: an opening delivered by somebody else'
        # What the transaction spends and makes: the market's two reserve notes and, for a fill, the order.
        ins = list(reserve[m]); outs = made[name]
        if name in FILLS: o = orders[FILLS[name]]; ins.append(by_leaf[o['note']]); assert slot <= o['last_slot'], f'{name}: lands no later than the last slot of its order'
        transact_step(x, 'market', payer, tr, ins, outs, [meta(market_address[m], 0, 1)], [meta(market_address[m], 0, 0), meta(stage, 0, 1)], stage_rent)
        # The checkpoint: the key that opens it is the one the statement commits to; what it opens to is accepted
        # only because it recomputes the state hash and both reserve notes; and it is the state computed above.
        k = keys[m, row['version'] + 1]; nonce = num(public[19]); cfg = [num(v) for v in public[:8]]; assert key_commitment(k) == num(public[21]), f'{name}: the pool key is not the one the statement commits to'
        assert num(public[20]) == (key_commitment(keys[m, row['version']]) if row['version'] else 0), f'{name}: the key commitment before'
        plain = [(num(v) - pad(k, nonce, i)) % R for i, v in enumerate(public[22:29])]; new = plain[:4]; assert new == row['new'], f'{name}: the reserves and ledgers the checkpoint opens to are not the ones computed here'
        assert state_hash(cfg, new, num(public[11]), row['version'] + 1, plain[4], num(public[21])) == num(public[9]) and [num(public[10]), num(public[11])] == row['phase'], f'{name}: the state hash of what the checkpoint opens to'
        want = [commitment(wallets[f'market_{m}']['owner'], MINT[m], new[0], plain[5]), commitment(wallets[f'market_{m}']['owner'], SOL, new[1] + new[2] + new[3] + DUST, plain[6])]
        assert want == [num(public[17]), num(public[18])] == [outs[0]['hash'], outs[1]['hash']] and [outs[0]['blinding'], outs[1]['blinding']] == plain[5:7] and [n['what'] for n in outs[:2]] == ['reserve', 'reserve'], f'{name}: the two reserve notes the checkpoint opens to'
        assert [num(public[15]), num(public[16])] == [reserve[m][0]['hash'], reserve[m][1]['hash']], f'{name}: the reserve notes before'
        if row['version']: assert num(public[8]) == results[m]['successor'], f'{name}: the state before is the state the last transition left'
        wrong = [(num(v) - pad(k + 1, nonce, i)) % R for i, v in enumerate(public[22:29])]; assert wrong[:4] != new, f'{name}: another key opens the same numbers'
        # What was paid, for the one who was paid: the amount and the blinding of the note, sealed with the blinding
        # of the order note for a fill and with the next pool key for a claim. An opening pays nobody.
        sealed = [num(v) for v in public[29:33]]
        if row['op'] == OPEN: assert sealed == [0] * 4 and len(outs) == 2, f'{name}: an opening pays nobody'
        else:
            secret = by_leaf[orders[FILLS[name]]['note']]['blinding'] if name in FILLS else k; payee = wallets[row['payee']]; asset = MINT[m] if row['op'] == BUY else SOL
            got = [(v - result_pad(secret, nonce, i)) % R for i, v in enumerate(sealed)]; amount = row['delta'][0] if name in FILLS else row['amount']
            assert got[0] == amount and got[2] == row['change'] and (got[3] == 0) == (row['change'] == 0), f'{name}: what the result opens to'
            notes_paid = [commitment(payee['owner'], asset, got[0], got[1])] + ([commitment(payee['owner'], SOL, got[2], got[3])] if got[2] else [])
            assert notes_paid == [n['hash'] for n in outs[2:]] and [n['owner'] for n in outs[2:]] == [row['payee']] * len(notes_paid) and [n['blinding'] for n in outs[2:]] == [got[1]] + ([got[3]] if got[2] else []), f'{name}: the note paid, from what the door published'
            other = [(v - result_pad(secret + 1, nonce, i)) % R for i, v in enumerate(sealed)]; assert other[0] != amount, f'{name}: another secret opens the same amount'
            opened_results += 1
        # The account after: version + 1, the phase, the state hash, the new reserve notes, the key commitment, the
        # nonce, the ciphertext, the slot.
        after = bytearray(img); put(after, AT['version'], (stored_version + 1).to_bytes(8, 'little')); put(after, AT['phase'], fresh[32].to_bytes(8, 'little')); put(after, AT['state'], public[9]); put(after, AT['anchors'], public[17] + public[18])
        put(after, AT['key'], public[21]); put(after, AT['nonce'], public[19]); put(after, AT['cipher'], b''.join(public[22:29])); put(after, AT['slot'], slot.to_bytes(8, 'little'))
        if stored_version == 0: put(after, AT['opened'], slot.to_bytes(8, 'little'))
        if fresh[32] != stored_phase: put(after, AT['graduated'], slot.to_bytes(8, 'little'))
        image[m] = bytes(after); assert (sn / f"{x['seq']:03}-{name}.market.bin").read_bytes() == image[m], f'{name}: the market account after'
        results[m] = dict(successor=num(public[9])); reserve[m] = outs[:2]; market_log.append([name, str(slot), m, str(stored_version + 1), str(fresh[32]), sha(image[m]).hex()])
        assert measure_t[name][1:] == ['market_door', '466', str(len(x['metas'])), str(x['cu'])], f'{name}: measures.tsv'
        size_of(x, 'market door', 1, payer=payer, inputs=len(ins), outputs=len(outs), payload_bytes=len(payload), transactions=staging + 1)
    else:
        # ---- a refund: the payload is staged by a relayer, then the refund door. No market account is involved.
        o = orders[REFUNDS[name]]; proof, public = refund_proofs[name]; digest, payload, stage, stage_rent, staging = staged(name, slot - 1, 'relayer')
        x = take(name, slot); d = x['data']; assert d[0] == 9 and d[1:33] == digest and len(d) == 105 and d[33:65] == MINT[m], f'{name}: the refund door, for this stage and the mint of its market'
        not_before = num(d[65:73]); assert payload[:256] == proof and not_before == o['last_slot'] + 1 <= slot, f'{name}: the order has lapsed'
        tr = read_transact(payload[256:], name)
        statement = limbs(market_address[m]) + [le32(RING), le32(not_before), tr['private_tx_hash'][::-1], d[73:105]]
        assert statement == public, f'{name}: the statement the program writes is not the one that was proven'
        spent_note = by_leaf[o['note']]; back, = made[name]; nonce = num(public[4])
        transact_step(x, 'refund', 'relayer', tr, [spent_note], [back], [], [meta(market_address[m], 0, 0), meta(stage, 0, 1)], stage_rent)
        # Paid back whole, in the asset the order holds, to the address the order names; and its maker opens what was
        # paid with the blinding of her order note.
        blinding = (num(public[5]) - result_pad(spent_note['blinding'], nonce, 0)) % R
        assert (back['owner'], back['asset'], back['amount'], back['what'], back['blinding']) == (o['who'], spent_note['asset'], spent_note['amount'], 'refund', blinding) and commitment(wallets[o['who']]['owner'], spent_note['asset_bytes'], spent_note['amount'], blinding) == back['hash'], f'{name}: the note paid back'
        opened_results += 1
        assert measure_t[name][1:] == ['refund_door', '105', str(len(x['metas'])), str(x['cu'])], f'{name}: measures.tsv'
        size_of(x, 'refund door', 1, payer='relayer', payload_bytes=len(payload), transactions=staging + 1)
assert cursor == len(ix_rows) == 73, 'the ledger: 73 instructions'

# ----- what is left at the end -----
assert market_t == market_log, 'markets.tsv: every state of every market account, by its digest'
for m in LABELS:
    assert (sn / f'final-{m}.market.bin').read_bytes() == image[m], f'{m}: the market account at the end'
    assert num(image[m][AT['version']:AT['phase']]) == version[m] and num(image[m][AT['phase']:AT['state']]) == state[m]['phase'], f'{m}: version and phase at the end'
final_tree = (sn / 'final.tree.bin').read_bytes(); assert len(final_tree) == 40080 and f32(t.root) in final_tree, 'the tree account at the end holds the last root computed here'
assert (len(t.leaves), history, queue, len(rec), len(set(roots)), len(spent)) == (70, 34, 52, 52, 34, 52), 'leaves, roots and nullifier records of the run'
assert len(set(tags_seen)) == len(tags_seen) == 70, 'one tag a note, and none is used twice'
# The notes nobody spent say what the pool holds: custody in lamports, each vault in tokens, each supply whole.
unspent = [n for n in by_leaf.values() if n['leaf'] not in spent]; assert len(unspent) == 18, 'eighteen notes are unspent at the end'
held = {}
for n in unspent: held[n['owner'], n['asset']] = held.get((n['owner'], n['asset']), 0) + n['amount']
assert sum(v for (_, a), v in held.items() if a == 'sol') == balance['custody'] - rent(0), 'custody is what the unspent notes hold in lamports'
for m in LABELS:
    assert sum(v for (_, a), v in held.items() if a == m) == SUPPLY == tokens[f'vault_{m}'] and tokens[f'creator_tokens_{m}'] == 0, f'{m}: the supply is whole, in the pool\'s vault, and its creator holds none of it in public'
    s = state[m]; assert held[f'market_{m}', m] == s['base'] and held[f'market_{m}', 'sol'] == s['quote'] + s['platform'] + s['creator'] + DUST, f'{m}: the two reserve notes hold the reserves, what is owed in fees and the lamport'
# Who holds what at the end, by the notes: the market, the two traders, the creator and the platform.
t300 = state['t300']; assert (t300['phase'], t300['platform'], t300['creator']) == (POOL, 0, 0) and state['t200'] == dict(FRESH, platform=state['t200']['platform'], creator=state['t200']['creator']) and state['t400']['base'] == SUPPLY, 'the three markets at the end'
fees = {m: sum(rows[n]['delta'][1] for n in MOVES if rows[n]['market'] == m) for m in LABELS}; claimed = {who: sum(rows[n]['amount'] for n, w in CLAIMS.items() if w == who) for who in ('creator', 'platform')}
assert held['creator', 'sol'] == claimed['creator'] and held['platform', 'sol'] == claimed['platform'] and claimed['creator'] + claimed['platform'] == fees['t300'], 'the fees of the graduated market were paid out in full: to its creator and to the platform'
assert all(state[m]['platform'] + state[m]['creator'] == fees[m] and state[m]['creator'] * 100 <= fees[m] * CREATOR_PERCENT < (state[m]['creator'] + 2) * 100 for m in ('t200', 't400')), 'the fees of the other two markets are still owed'
# What the run cost each wallet in public. The hidden trader's wallet never moved.
spent_public = {r: WALLET - balance[r] for r in ROLES}; public_orders = sum(o['held'] for o in orders.values() if o['way'] == 'public')
assert spent_public == {'creator': 3 * MARKET_RENT + 3 * DUST + 3 * FEE, 'platform': RING_RENT, 'alice': 0, 'bob': public_orders, 'service': 13 * FEE, 'relayer': 10 * FEE, 'funder': 12 * SOL9, 'governance': 0, 'stranger': 0}, f'what the run cost each wallet: {spent_public}'
assert balance['custody'] - rent(0) == 3 * DUST + 12 * SOL9 + public_orders and balance['ring_account'] == RING_RENT and all(balance[f'market_{m}'] == MARKET_RENT for m in LABELS), 'custody, the ring\'s account and the market accounts'

# ----- what the ledger saw -----
# Everything the run published: every instruction's bytes and accounts (the staged payloads are among them), every
# state of every market account, every nullifier record. Each wallet is searched for by everything that could name
# it: its Solana address, its owner hash, its nullifier key, its viewing key and the hash of its shielded address.
def marks(w): return {'address': w['key'], 'owner hash': f32(w['owner']), 'owner hash, reversed': le32(w['owner']), 'nullifier key': f32(w['nk']), 'nullifier key, reversed': le32(w['nk']), 'viewing key': w['viewing'][1:],
                      'shielded address': f32(poseidon(w['owner'], hash_bytes(w['viewing']))), 'shielded address, reversed': le32(poseidon(w['owner'], hash_bytes(w['viewing'])))}
states = [(r[0], (sn / f).read_bytes()) for r in market_log for f in [next(p.name for p in sn.iterdir() if p.name.endswith(f'-{r[0]}.market.bin'))]]
def named(role):
    """Which instructions name a wallet, by what; and which states of a market account do."""
    out = {}; mk = marks(wallets[role])
    if role == 'service': del mk['viewing key']     # the service's viewing key is searched for on its own, below
    for name, data, keys_ in published:
        for what, v in mk.items():
            if v in data or (what == 'address' and v in keys_): out.setdefault(name, set()).add(what + (' (account)' if v in keys_ and v not in data else ''))
    return out, sorted(n for n, img in states if any(v in img for v in mk.values()))
seen = {r: named(r) for r in ROLES}
kind_of = {name: kind for _, kind, name in STEPS}
def instructions_of(names): return {n for name in names for n in ([f'{name}.begin', name] + [x[0] for x in published if x[0].startswith(f'{name}.write')])}
openings = [f'{m}_open' for m in LABELS]; later = [n for n in MOVES if n not in openings]
assert seen['alice'] == ({}, []) and seen['stranger'] == ({}, []), 'the hidden trader, or the stranger, is named by something the run published'
assert seen['bob'] == ({n: {'address (account)'} for _, k, n in STEPS if k == 'public'}, []), 'the public buyer is named by his four deposits, as their depositor, and by nothing else'
assert seen['funder'] == ({'fund_alice': {'address (account)'}}, []) and seen['governance'] == ({'activation': {'address (account)'}}, []), 'the funder and the governance'
assert seen['relayer'] == ({n: {'address (account)'} for n in [x for _, k, x in STEPS if k == 'hidden'] + sorted(instructions_of(REFUNDS))}, []), 'the relayer pays for the hidden orders and the refunds'
assert seen['service'] == ({n: {'address (account)'} for n in instructions_of(later)}, []), 'the service pays for every transition after the openings, and is named by nothing else'
want_creator = {n: {'address (account)'} for n in [f'supply_{m}' for m in LABELS] + sorted(instructions_of(openings))}; want_creator.update({f'create_{m}': {'address (account)', 'owner hash, reversed'} for m in LABELS})
assert seen['creator'] == (want_creator, sorted(r[0] for r in market_log)), 'the creator: her wallet creates, deposits and opens; her owner hash is in what she creates and in every market account'
assert seen['platform'] == ({'registration': {'address (account)'}}, sorted(r[0] for r in market_log)), 'the platform: its wallet registers the ring; its owner hash is in every market account, and no instruction carries it'
# The viewing key the markets' notes are encrypted to is published nowhere.
assert not any(wallets['service']['viewing'][1:] in data for _, data, _ in published) and not any(wallets['service']['viewing'][1:] in img for _, img in states), 'the viewing key of the markets is published'
# A market is named by its creation and by the doors that open for it. No order names its market: not a deposit,
# and not a transaction of its maker.
for m in LABELS:
    where = {name for name, data, keys_ in published if market_address[m] in keys_ or market_address[m] in data}
    assert where == {f'create_{m}'} | {n for n in MOVES if rows[n]['market'] == m} | {n for n in REFUNDS if market_of(n) == m}, f'{m}: named by its creation and its doors only'
# Nothing the run published holds a hidden number in the clear: not a reserve, a fee, an amount paid, a hidden
# order's amount or a blinding. What a deposit shows by its nature is public and is not searched for: the supply,
# alice's first note and the four public orders.
public_numbers = {SUPPLY, 12 * SOL9, 0} | {o['held'] for o in orders.values() if o['way'] == 'public'}
hidden_numbers = set()
for n in MOVES: r = rows[n]; hidden_numbers |= set(r['old'] + r['new'] + [r['amount'], r['change']] + r['delta'])
hidden_numbers |= {o['held'] for o in orders.values() if o['way'] == 'hidden'} | {n['amount'] for n in by_leaf.values()}
hidden_numbers = {v for v in hidden_numbers - public_numbers if v >= 2**24}
blindings = {n['blinding'] for n in by_leaf.values()} | set(keys.values())
searched = [v.to_bytes(8, 'little') for v in hidden_numbers] + [f32(v) for v in blindings] + [le32(v) for v in blindings]
deposits_of_public = {n for _, k, n in STEPS if k in ('public', 'supply', 'fund')} | {f'supply_{m}' for m in LABELS}
found_in_the_clear = [(name, v.hex()) for name, data, _ in published if name not in deposits_of_public for v in searched if v in data] + [(name, v.hex()) for name, img in states for v in searched if v in img]
assert not found_in_the_clear and len(hidden_numbers) >= 60, f'a hidden value in the clear: {found_in_the_clear[:3]}'

# ----- the refusals -----
# Every refusal of this gate: its name, the error code, what the refused instruction met, and the slot.
REFUSED = [
    ('an_instruction_this_program_does_not_have', 7400, 'nothing', 100), ('an_instruction_without_a_byte', 7400, 'nothing', 100),
    ('the_program_at_another_address', 7400, 'nothing', 100), ('registration_with_data_after_its_byte', 7401, 'nothing', 100),
    ('registration_with_an_account_too_many', 7401, 'nothing', 100), ('registration_without_a_signature', 7401, 'nothing', 100),
    ('registration_with_another_system_program', 7401, 'nothing', 100), ('create_with_a_fee_that_is_no_tier', 7410, 'no market', 110),
    ('create_without_a_name', 7410, 'no market', 110), ('create_with_a_name_too_long', 7410, 'no market', 110),
    ('create_with_a_control_character_in_the_name', 7410, 'no market', 110), ('create_without_a_symbol', 7410, 'no market', 110),
    ('create_with_a_symbol_too_long', 7410, 'no market', 110), ('create_with_a_symbol_in_small_letters', 7410, 'no market', 110),
    ('create_with_a_link_too_long', 7410, 'no market', 110), ('create_with_a_control_character_in_the_link', 7410, 'no market', 110),
    ('create_with_a_name_that_is_not_text', 7410, 'no market', 110), ('create_with_bytes_after_the_link', 7410, 'no market', 110),
    ('create_with_data_cut_short', 7410, 'no market', 110), ('create_with_an_account_too_many', 7410, 'no market', 110),
    ('create_with_an_owner_hash_that_is_no_field_element', 7416, 'no market', 110), ('create_with_a_state_hash_that_is_no_field_element', 7416, 'no market', 110),
    ('create_without_the_creators_signature', 7411, 'no market', 110), ('create_with_another_token_program', 7411, 'no market', 110),
    ('create_with_the_mint_not_writable', 7411, 'no market', 110), ('create_with_another_system_program', 7411, 'no market', 110),
    ('create_with_the_market_not_writable', 7426, 'no market', 110), ('create_with_a_note_that_is_no_field_element', 7416, 'no market', 110),
    ('create_by_somebody_who_cannot_mint', 7413, 'no market', 110), ('create_at_the_address_of_another_mint', 7414, 'no market', 110),
    ('create_for_a_mint_of_nine_decimals', 7412, 'no market', 110), ('create_for_a_mint_with_another_supply', 7412, 'no market', 110),
    ('create_for_a_mint_somebody_can_freeze', 7412, 'no market', 110), ('create_for_a_mint_of_another_token_program', 7412, 'no market', 110),
    ('create_for_a_token_account_that_reads_like_a_mint', 7412, 'no market', 110), ('create_for_a_mint_that_is_not_initialized', 7412, 'no market', 110),
    ('create_a_second_market_for_the_same_mint', 7414, 't300 created', 110), ('deposit_door_asked_for_a_ring_transact', 7403, 't300 created', 111),
    ('deposit_door_asked_for_a_default_ring_deposit', 7403, 't300 created', 111), ('deposit_door_with_nothing_after_its_byte', 7403, 't300 created', 111),
    ('door_asked_to_act_on_a_stage_that_was_never_opened', 7421, 't300 v0', 119), ('stage_that_expires_now', 7422, 't300 v0', 119),
    ('stage_that_expires_after_33_slots', 7422, 't300 v0', 119), ('stage_for_a_payload_with_no_room_for_a_transaction', 7422, 't300 v0', 119),
    ('stage_for_a_payload_too_long', 7422, 't300 v0', 119), ('stage_begun_with_a_chunk_too_long', 7422, 't300 v0', 119),
    ('stage_begun_with_more_than_its_length', 7422, 't300 v0', 119), ('stage_begun_without_its_owners_signature', 7420, 't300 v0', 119),
    ('stage_begun_with_the_stage_not_writable', 7420, 't300 v0', 119), ('stage_begun_with_an_account_too_many', 7422, 't300 v0', 119),
    ('stage_begun_with_data_cut_short', 7422, 't300 v0', 119), ('stage_begun_with_another_system_program', 7426, 't300 v0', 119),
    ('stage_begun_by_an_owner_who_cannot_pay_its_rent', 7427, 't300 v0', 119), ('stage_begun_by_an_account_of_another_program', 7420, 't300 v0', 119),
    ('stage_begun_by_an_account_that_holds_data', 7420, 't300 v0', 119), ('stage_begun_at_another_address', 7420, 't300 v0', 119),
    ('stage_begun_twice', 7426, 't300 v0', 119), ('stage_written_by_somebody_else', 7420, 't300 v0', 119),
    ('stage_written_with_an_account_too_many', 7422, 't300 v0', 119), ('stage_written_with_data_cut_short', 7422, 't300 v0', 119),
    ('stage_written_out_of_order', 7423, 't300 v0', 119), ('stage_written_with_a_chunk_too_long', 7423, 't300 v0', 119),
    ('stage_written_with_nothing', 7423, 't300 v0', 119), ('stage_written_past_its_length', 7423, 't300 v0', 119),
    ('stage_written_again_from_the_start', 7423, 't300 v0', 119), ('door_asked_to_act_on_a_stage_that_is_incomplete', 7424, 't300 v0', 119),
    ('stage_cancelled_with_a_byte_too_many', 7422, 't300 v0', 119), ('stage_cancelled_by_somebody_else', 7420, 't300 v0', 119),
    ('door_asked_to_act_on_a_stage_that_is_not_its_digest', 7425, 't300 v0', 119), ('opening_delivered_by_a_stranger', 7433, 't300 v0', 120),
    ('opening_delivered_by_the_platform', 7433, 't300 v0', 120), ('opening_proof_delivered_at_another_market', 7435, 't300 v0', 120),
    ('market_door_for_an_account_that_is_no_market', 7432, 't300 v0', 120), ('market_door_for_a_stage_in_place_of_a_market', 7432, 't300 v0', 120),
    ('market_door_for_a_stage_as_long_as_a_market', 7432, 't300 v0', 120), ('market_door_for_a_copy_of_the_market_under_another_program', 7432, 't300 v0', 120),
    ('market_door_with_the_payer_not_writable', 7431, 't300 v0', 120), ('market_door_with_the_market_not_writable', 7431, 't300 v0', 120),
    ('market_door_for_an_address_with_no_market', 7432, 't300 v0', 120), ('market_door_without_the_payers_signature', 7431, 't300 v0', 120),
    ('market_door_with_the_market_as_a_signer', 7431, 't300 v0', 120), ('market_door_with_the_stage_among_the_pools_accounts', 7431, 't300 v0', 120),
    ('market_door_with_too_few_accounts', 7430, 't300 v0', 120), ('market_door_with_a_byte_too_many', 7430, 't300 v0', 120),
    ('market_door_with_somebody_elses_stage', 7420, 't300 v0', 120), ('opening_to_the_pool_phase', 7435, 't300 v0', 120),
    ('opening_with_a_phase_that_is_none', 7434, 't300 v0', 120), ('opening_with_another_first_key', 7435, 't300 v0', 120),
    ('opening_with_another_window', 7435, 't300 v0', 120), ('opening_with_a_window_of_33_slots', 7434, 't300 v0', 120),
    ('opening_with_another_reserve_note', 7435, 't300 v0', 120), ('opening_with_another_private_transaction_hash', 7435, 't300 v0', 120),
    ('opening_with_another_application_proof', 7435, 't300 v0', 120), ('opening_with_a_proof_point_that_is_not_canonical', 7435, 't300 v0', 120),
    ('opening_with_the_proof_of_another_opening', 7435, 't300 v0', 120), ('opening_with_another_body_for_a_reserve_note', 7008, 't300 v0', 120),
    ('opening_through_the_plain_door', 7009, 't300 v0', 120), ('opening_through_the_plain_door_claiming_the_market_signed', 7402, 't300 v0', 120),
    ('open_delivered_twice', 7435, 't300 v1', 120), ('order_with_another_note', 7008, 't300 open', 140),
    ('order_with_other_terms', 7008, 't300 open', 140), ('order_with_another_tag', 7008, 't300 open', 140),
    ('transact_door_asked_for_a_ring_deposit', 7403, 't300 open', 140), ('transact_door_asked_for_the_authority_rail_instruction', 7403, 't300 open', 140),
    ('transact_door_asked_for_the_ring_merge', 7403, 't300 open', 140), ('transact_door_asked_to_update_the_ring', 7403, 't300 open', 140),
    ('transact_door_with_nothing_after_its_byte', 7403, 't300 open', 140), ('plain_transact_on_the_authority_rail', 7404, 't300 open', 140),
    ('plain_transact_on_the_default_ring_rail', 7404, 't300 open', 140), ('plain_transact_with_a_note_cache', 7404, 't300 open', 140),
    ('plain_transact_with_data_that_is_no_transact', 7404, 't300 open', 140), ('plain_transact_without_the_pool_program', 7402, 't300 open', 140),
    ('plain_transact_without_the_rings_address', 7402, 't300 open', 140), ('plain_transact_with_the_rings_address_as_a_signer', 7402, 't300 open', 140),
    ('plain_transact_naming_this_program_as_an_account', 7402, 't300 open', 140), ('order_submitted_twice', 7043, 't300 open', 140),
    ('buy_a_delivered_twice', 7435, 't300 v2', 146), ('fill_after_the_last_slot_of_its_order', 7434, 't300 v1', 147),
    ('fill_before_its_window', 7434, 't300 v2', 151), ('fill_with_another_successor_state', 7435, 't300 v2', 154),
    ('fill_that_claims_to_graduate', 7435, 't300 v2', 154), ('fill_with_another_first_slot', 7435, 't300 v2', 154),
    ('fill_with_another_last_slot', 7435, 't300 v2', 154), ('fill_with_another_next_key', 7435, 't300 v2', 154),
    ('fill_with_another_checkpoint', 7435, 't300 v2', 154), ('fill_with_another_result', 7435, 't300 v2', 154),
    ('fill_with_a_field_that_is_no_field_element', 7435, 't300 v2', 154), ('fill_with_a_public_withdrawal', 7436, 't300 v2', 154),
    ('fill_with_a_message', 7436, 't300 v2', 154), ('fill_with_a_data_hash', 7436, 't300 v2', 154),
    ('fill_with_a_ring_data_hash', 7436, 't300 v2', 154), ('fill_on_the_authority_rail', 7436, 't300 v2', 154),
    ('fill_on_the_default_ring_rail', 7436, 't300 v2', 154), ('fill_with_a_note_cache', 7436, 't300 v2', 154),
    ('fill_with_another_count_of_public_slots', 7436, 't300 v2', 154), ('fill_with_bytes_after_the_transaction', 7436, 't300 v2', 154),
    ('fill_paying_another_note', 7008, 't300 v2', 154), ('fill_with_another_body_for_the_buyer', 7008, 't300 v2', 154),
    ('fill_with_another_reserve_note', 7435, 't300 v2', 154), ('fill_delivered_at_another_market', 7435, 't300 v2', 154),
    ('fill_through_the_plain_door', 7009, 't300 v2', 154), ('fill_through_the_refund_door', 7443, 't300 v2', 154),
    ('claim_creator_delivered_twice', 7435, 't300 v5', 172), ('buy_to_graduation_delivered_twice', 7435, 't300 v6', 194),
    ('refund_buy_in_the_last_slot_of_the_order', 7442, 't300 order lapsed', 230), ('refund_buy_claiming_an_earlier_first_slot', 7443, 't300 order lapsed', 230),
    ('refund_buy_for_the_address_of_another_mint', 7443, 't300 order lapsed', 231), ('refund_buy_with_another_result', 7443, 't300 order lapsed', 231),
    ('refund_buy_claiming_a_later_first_slot', 7442, 't300 order lapsed', 231), ('refund_buy_with_a_byte_too_many', 7440, 't300 order lapsed', 231),
    ('refund_buy_with_too_few_accounts', 7440, 't300 order lapsed', 231), ('refund_buy_with_the_stage_among_the_pools_accounts', 7441, 't300 order lapsed', 231),
    ('refund_buy_with_the_markets_address_arriving_as_a_signer', 7402, 't300 order lapsed', 231), ('refund_buy_without_the_payers_signature', 7441, 't300 order lapsed', 231),
    ('refund_buy_with_somebody_elses_stage', 7420, 't300 order lapsed', 231), ('refund_buy_with_another_application_proof', 7443, 't300 order lapsed', 231),
    ('refund_buy_with_the_proof_of_the_other_refund', 7443, 't300 order lapsed', 231), ('refund_buy_with_a_market_proof', 7443, 't300 order lapsed', 231),
    ('refund_buy_to_another_note', 7008, 't300 order lapsed', 231), ('refund_buy_with_another_private_transaction_hash', 7443, 't300 order lapsed', 231),
    ('refund_buy_with_a_public_withdrawal', 7444, 't300 order lapsed', 231), ('refund_buy_with_a_message', 7444, 't300 order lapsed', 231),
    ('refund_buy_on_the_authority_rail', 7444, 't300 order lapsed', 231), ('refund_buy_through_the_market_door', 7436, 't300 order lapsed', 231),
    ('refund_buy_through_the_plain_door', 7009, 't300 order lapsed', 231), ('refund_buy_signed_by_its_maker_in_place_of_the_market', 7008, 't300 order lapsed', 231),
    ('refund_buy_delivered_twice', 7043, 't300 order lapsed', 231), ('refund_sell_in_the_last_slot_of_the_order', 7442, 't300 order lapsed', 300),
    ('refund_sell_claiming_an_earlier_first_slot', 7443, 't300 order lapsed', 300), ('refund_of_an_order_that_was_filled', 7043, 't300 order filled', 302),
    ('stage_written_after_its_last_slot', 7423, 't300 order filled', 335), ('door_asked_to_act_on_a_stage_after_its_last_slot', 7424, 't300 order filled', 335),
]
refusal_rows = table('refusals.tsv', 5); assert [tuple(r[:4]) for r in refusal_rows] == [(n, str(code), where, str(slot)) for n, code, where, slot in REFUSED] and all(r[4].isdigit() for r in refusal_rows), 'refusals.tsv: the refusals of this gate, each with its code, in order'
assert len(REFUSED) == len({r[0] for r in REFUSED}) == 172, 'the refusals of this gate'
by_code = {}
for _, code, _, _ in REFUSED: by_code[code] = by_code.get(code, 0) + 1
POOL_CODES = {7008: 'the pool\'s proof does not verify for these bytes', 7009: 'the pool asks for a signature it does not have', 7043: 'the note is spent'}
assert sum(by_code[k] for k in POOL_CODES) == sum(1 for r in REFUSED if r[1] < 7400) and all(7400 <= k <= 7444 for k in by_code if k not in POOL_CODES), 'every refusal is the program\'s or one of three of the pool\'s'
assert sum(1 for l in log if l.startswith('GHOST V49B REFUSED ')) == 172 and all(sum(1 for l in log if l == f'GHOST V49B REFUSED {n} code={code} at={where} slot={slot}') == 1 for n, code, where, slot in REFUSED), 'the refusals in the log'
# Beside the ledger: a stage cancelled by its owner, a stage opened at an address somebody had sent lamports to,
# and a stage cancelled after its last slot. Each returns the rent of its length.
stage_lines = [l for l in log if l.startswith('GHOST V49B STAGE ')]
assert len(stage_lines) == 3 and re.fullmatch(rf"GHOST V49B STAGE CANCELLED BY ITS OWNER rent_returned={rent(84 + int(stage_t['t300_open'][5]))} compute_units=\d+", stage_lines[0]) \
    and stage_lines[1] == 'GHOST V49B STAGE OPENED AT AN ADDRESS SOMEBODY HAD SENT LAMPORTS TO cases=2' \
    and re.fullmatch(rf"GHOST V49B STAGE CANCELLED AFTER ITS LAST SLOT rent_returned={rent(84 + int(stage_t['t300_refund_buy'][5]))} compute_units=\d+", stage_lines[2]), 'the stages beside the ledger'

# ----- the two Rust phases, as their logs say -----
plan_log = (e / 'plan.txt').read_text().splitlines()
for n in MOVES: assert sum(1 for l in plan_log if l.startswith(f'GHOST V49B MARKET RELATION ACCEPTED {n} ')) == 1 and sum(1 for l in log if l.startswith(f'GHOST V49B MARKET DOOR PASSED {n} ')) == 1, f'{n}: accepted by the relation and passed by the door'
for n in list(REFUNDS) + [EXTRA]: assert sum(1 for l in plan_log if l.startswith(f'GHOST V49B REFUND RELATION ACCEPTED {n} ')) == 1, f'{n}: accepted by the refund relation'
for n in REFUNDS: assert sum(1 for l in log if l.startswith(f'GHOST V49B REFUND DOOR PASSED {n} ')) == 1, f'{n}: passed by the refund door'
# Beside the ledger, the first refund also settled on a copy of the world that held no market account.
no_market = [l for l in log if l.startswith('GHOST V49B REFUND PASSED WITH NO MARKET ACCOUNT ')]
assert len(no_market) == 1 and re.fullmatch(r'GHOST V49B REFUND PASSED WITH NO MARKET ACCOUNT t300_refund_buy compute_units=\d+', no_market[0]), 'a refund with no market account'
assert 'GHOST V49B PLAN AND WITNESSES EXPORTED markets=3 operations=16 refunds=2 valid_but_never_settled=1 orders=12 hidden_orders=8 public_orders=4 deposits=8 leaves=70 stated_rules=HELD checkpoints_reopened=16' in plan_log, 'the first phase'
assert 'GHOST V49B MARKET PROGRAM RAN markets=3 transitions=16 refunds=2 hidden_orders=8 public_orders=4 deposits=8 pool_proofs=27 refused=172 leaves=70 history=34 instructions=73 markets_reopened_from_their_account=13 markets_handed_over_by_their_creator=3 payments_opened_from_what_a_door_published=15' in log, 'the run'
assert sum(1 for l in log if l.startswith('GHOST V49B PROVED ')) == 27 and opened_results == 15, 'pool proofs and payments opened'
extra = listing('extra.txt'); assert list(extra) == [EXTRA] and extra[EXTRA]['nullifier'] == f32(by_leaf[orders['t300_order_buy_a']['note']]['nullifier']).hex() and int(extra[EXTRA]['not_before']) == orders['t300_order_buy_a']['last_slot'] + 1, 'the refund that never settles is the refund of the order the first fill spent'
assert refund_proofs[EXTRA][1][:3] == limbs(market_address['t300']) + [le32(RING)], 'its statement names the market and the ring'

# ----- summary -----
by_kind = {}
for srow in summary: by_kind.setdefault(srow['kind'], []).append(srow)
sizes = {k: max(x['with_a_limit_and_a_price'] for x in v) for k, v in by_kind.items()}; units = {k: [min(x['compute_units'] for x in v), max(x['compute_units'] for x in v)] for k, v in by_kind.items()}
# The largest are the stage that opens with a full chunk, which fills a transaction to the byte, and the order from
# shielded notes, which leaves eight bytes.
assert sizes['hidden order'] == 1224 and sizes['stage begin'] == 1232 and sizes['market door'] == 988 and sizes['refund door'] == 559, f'sizes: {sizes}'
per_fill = {x['transactions'] for x in by_kind['market door']}; per_refund = {x['transactions'] for x in by_kind['refund door']}; assert per_fill == {3} and per_refund == {2}, 'transactions a transition and a refund take'
stage_of = lambda names: max(x['with_a_limit_and_a_price'] for x in by_kind['stage begin'] if x['name'].split('.')[0] in names)
flows = {'transition': [stage_of(MOVES), sizes['stage write'], sizes['market door']], 'refund': [stage_of(REFUNDS), sizes['refund door']]}; assert flows == {'transition': [1232, 799, 988], 'refund': [1107, 559]}, f'the transactions of a transition and of a refund: {flows}'
elf = (c / 'sbf/ghost_atomic_cpi_gate.so').read_bytes()
status = {
    'suite_revision': 'V49B', 'release': 'BLOCKED', 'ring_program_under_mollusk': 'PASSED_LOCAL_SEEDED_KEYS', 'signed_ledger_run': 'NOT_PERFORMED', 'service': 'NOT_IMPLEMENTED', 'independent_audit': 'NOT_PERFORMED', 'production_ceremony': 'NOT_PERFORMED',
    'program_sha256': hashlib.sha256(elf).hexdigest(), 'program_bytes': len(elf), 'market_verifying_key_sha256': hashlib.sha256(market_key).hexdigest(), 'refund_verifying_key_sha256': hashlib.sha256(refund_key).hexdigest(),
    'markets': 3, 'transitions_through_the_market_door': 16, 'refunds_through_the_refund_door': 2, 'orders': {'from_shielded_notes': 8, 'by_public_deposit': 4, 'filled': 10, 'paid_back': 2},
    'application_proofs': 19, 'application_proofs_never_settled': 1, 'pool_proofs_made_in_the_run': 27, 'refused': 172, 'refused_by_code': {str(k): by_code[k] for k in sorted(by_code)},
    'instructions': 73, 'leaves': 70, 'nullifier_records': 52, 'roots': 34, 'notes_unspent': 18, 'statements_rebuilt_here_from_the_ledger': 18, 'checkpoints_decrypted_here': 16, 'payments_opened_here': opened_results,
    'transactions_per_transition': 3, 'transactions_per_refund': 2, 'largest_transactions_of_a_transition_and_of_a_refund': flows, 'largest_transaction_bytes_with_a_compute_unit_limit_and_a_price': sizes, 'compute_units_with_the_pool_as_run': units,
    'named_by_instructions': {r: len(seen[r][0]) for r in ROLES}, 'hidden_numbers_searched': len(hidden_numbers), 'blindings_and_keys_searched': len(blindings), 'hidden_values_found_in_the_clear': 0,
    'numbers_are_the_ones_v49a_proved': True,
}
(e / 'gate-status.json').write_text(json.dumps(status, indent=1, sort_keys=True) + '\n')
for k in ('hidden order', 'public order', 'market door', 'refund door', 'stage begin', 'stage write', 'create market'):
    print(f"GHOST V49B {k}: {len(by_kind[k])} instructions, largest transaction {sizes[k]} of 1232 bytes with a compute unit limit and a price, compute units {units[k][0]}..{units[k][1]}")
print(f"GHOST V49B the checker rebuilt 18 statements from the ledger, decrypted 16 checkpoints and opened {opened_results} payments; hidden values in the clear: 0; alice named by: {len(seen['alice'][0])} instructions")
print('GHOST V49B MARKET PROGRAM RECONCILIATION MATCHED -- LOCAL CHECKER ONLY')
V49B_CHECK_PY
(cd "$C" && sha256sum MARKET-DOOR.md MARKET-PROGRAM.md spp.so token.so check.py tools/xark reference/v49a-economics.txt program/{Cargo.toml,Cargo.lock,src/lib.rs} verifier/{Cargo.toml,src/lib.rs,market.verifying_key.solana.bin,refund.verifying_key.solana.bin} host/{Cargo.toml,Cargo.lock,tests/market_ring.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} refund/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} > evidence/sources.sha256)
for pin in '2b3b2c891054f57081fa91a468303fb673f5742f10ff2e86e094862581eb74dc  program/src/lib.rs' '065ba480a3b0f633eb81c7e8e380eae59ddd7c316bace39ef269fa1d5a0a74d8  verifier/src/lib.rs' '89bf25000643e0e3adc435db855f4f64a2ffa1e822d7176a8b54266d61c3affd  verifier/Cargo.toml' '1a6a8e20219f3b15bf3362f1caf48088ad31029099dc9beb790e3c1e0fc01894  host/tests/market_ring.rs' '248a2d12d5e7daccacc2fc6603dbc7b54102163fce13a2cab0cb0c4b30f75412  check.py' 'b280577426b4a1803fb9b49142708e27863c49676ccc6d598b0ed4834b3a615e  MARKET-PROGRAM.md'; do
  grep -Fxq "$pin" "$C/evidence/sources.sha256" || { echo "A source written by this script is not the one it pins (${pin##* }); the script file is damaged." >&2; exit 1; }
done
for pin in '7b827651ccf83ff26f1679e49bbb3c34fff21c88553091971eb9626ecc20a006  circuit/src/lib.rs' '7d6b83eb5b197d3123e0d7b4255f4febf52ca590848024a9843415aac2e053e3  refund/src/lib.rs' 'c756f788b7a88cb026a3a4ce08a72e8e1f07fad1b512661ffe9948a1a302b161  MARKET-DOOR.md' 'cedfe9c383e4e325752b5d1aa51af3459ff387311e32fbc9e29aebd3746ca70d  circuit/Cargo.toml' '471861156a3e58e272844394ceffdaa0adcf6cd47e64ee4857653d98abe684f6  circuit/Cargo.lock' 'cedfe9c383e4e325752b5d1aa51af3459ff387311e32fbc9e29aebd3746ca70d  refund/Cargo.toml' '471861156a3e58e272844394ceffdaa0adcf6cd47e64ee4857653d98abe684f6  refund/Cargo.lock' '46e923ac24a4de04554bd330c58efdeb998f8fe741fd92ef46fde0c351d8bd87  host/Cargo.toml' '3cbd99dfbcc361decdc88130c5f00c550f9ac847aad4e42b277c1b81d4a07bb4  host/Cargo.lock' '93ec78f001ea741de2d11153e7af10d7407653cafdf9532bb1b8ee35cc7648d4  program/Cargo.toml' '2a00ed52408ded7428fd99de8aafe10ca03cdbd8cb8418ec8c4120cd2679ab3c  program/Cargo.lock'; do
  grep -Fxq "$pin" "$C/evidence/sources.sha256" || { echo "A file this gate takes from the V49A candidate or from the V46C2 candidate is not the one it pins (${pin##* }). Nothing was built." >&2; exit 1; }
done
RUSTUP_DIR=$(realpath "${RUSTUP_HOME:-$HOME/.rustup}")
# Same build environment as the earlier gates, so their release build cache is reused. Everything is offline except
# the wasm builds of the two relations, which may fetch the crates their pinned lock names, as in V49A (the same lock).
local_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb CARGO_NET_OFFLINE=true ZOLANA_PROVER_URL=http://127.0.0.1:3001 NO_PROXY=127.0.0.1,localhost "$@"; }
online_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb NO_PROXY=127.0.0.1,localhost "$@"; }
local_run rustc --version | grep -E '^rustc 1\.98\.1([[:space:]]|$)'
# Phase 1: build revision 5 for SBF, exactly as every revision was built. The build tool exits 0 on a stack frame
# overflow, so its log is checked for one.
(cd "$C/program" && local_run env CARGO_TARGET_DIR="$W/program/target" cargo build-sbf --tools-version v1.54 --sbf-out-dir "$C/sbf" -- --locked --offline --features local-insecure-test-only </dev/null) 2>&1 | tee "$C/evidence/build-sbf.txt"
[[ -s "$C/sbf/ghost_atomic_cpi_gate.so" ]] || { echo 'The SBF build produced no program; see evidence/build-sbf.txt.' >&2; exit 1; }
if grep -Eq 'overflows the maximum allowed frame space|overwrites values in the frame' "$C/evidence/build-sbf.txt"; then echo 'The SBF build reports a stack frame overflow; see evidence/build-sbf.txt.' >&2; exit 1; fi
# The build tool also writes a random keypair file. The program id is a fixed byte pattern, never that key.
rm -f "$C/sbf/"*-keypair.json
for old in "$S/sbf/ghost_atomic_cpi_gate.so" "$R/sbf/ghost_atomic_cpi_gate.so" "$D/sbf/ghost_atomic_cpi_gate.so" "$F/sbf/ghost_atomic_cpi_gate.so"; do
  if cmp -s "$C/sbf/ghost_atomic_cpi_gate.so" "$old"; then echo 'The build produced an earlier ELF, not revision 5.' >&2; exit 1; fi
done
if grep -aEq 'GHOST_V4[678]_' "$C/sbf/ghost_atomic_cpi_gate.so"; then echo 'The ELF contains a log line of an earlier revision or of the ring probe.' >&2; exit 1; fi
grep -aFq 'GHOST_V49_STATE_WRITTEN' "$C/sbf/ghost_atomic_cpi_gate.so" && grep -aFq 'GHOST_V49_REFUND_SETTLED' "$C/sbf/ghost_atomic_cpi_gate.so" || { echo 'The ELF does not contain the log lines of revision 5.' >&2; exit 1; }
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null && sha256sum sbf/ghost_atomic_cpi_gate.so > evidence/program.sha256)
# Phase 2: the two relations, compiled here from the sealed sources: they must be the circuits V49A sealed, byte for
# byte. Then the same two deliberately unsafe seeded setups: they must give the verifying keys V49A sealed. The
# proving keys they give are used for every application proof of this run.
xark(){ (cd "$C/circuit" && local_run "$XARK" "$@" </dev/null); }
rxark(){ (cd "$C/refund" && local_run "$XARK" "$@" </dev/null); }
K="$C/circuit/target/xark/ghost-amm-note-binding"; KR="$C/refund/target/xark/ghost-amm-note-binding"; KN="$N/circuit/target/xark/ghost-amm-note-binding"; KRN="$N/refund/target/xark/ghost-amm-note-binding"
printf 'GHOST V49B building the market relation, then the refund relation (two builds from the sealed sources)\n'
(cd "$C/circuit" && online_run "$XARK" build </dev/null) 2>&1 | tee "$C/evidence/build-circuit.txt"
(cd "$C/refund" && online_run "$XARK" build </dev/null) 2>&1 | tee "$C/evidence/build-refund.txt"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null)
[[ -s "$K/circuit.xbc" && -s "$KR/circuit.xbc" ]]
cmp "$K/circuit.xbc" "$KN/circuit.xbc" || { echo 'The market relation compiled here is not the circuit V49A sealed.' >&2; exit 1; }
cmp "$KR/circuit.xbc" "$KRN/circuit.xbc" || { echo 'The refund relation compiled here is not the circuit V49A sealed.' >&2; exit 1; }
xark setup --deterministic-rng 4711 --domain radix2 > "$C/evidence/setup.txt" 2>&1 || { tail -n 20 "$C/evidence/setup.txt" >&2; exit 1; }
rxark setup --deterministic-rng 4712 --domain radix2 > "$C/evidence/setup-refund.txt" 2>&1 || { tail -n 20 "$C/evidence/setup-refund.txt" >&2; exit 1; }
grep -F 'seeded setup' "$C/evidence/setup.txt"; grep -F 'seeded setup' "$C/evidence/setup-refund.txt"
[[ -s "$K/pk.bin" && -s "$K/vk.bin" && -s "$KR/pk.bin" && -s "$KR/vk.bin" ]]
cmp "$K/vk.bin" "$KN/vk.bin" || { echo 'The seeded setup of the market relation did not give the verifying key V49A sealed.' >&2; exit 1; }
cmp "$KR/vk.bin" "$KRN/vk.bin" || { echo 'The seeded setup of the refund relation did not give the verifying key V49A sealed.' >&2; exit 1; }
(cd "$C" && sha256sum circuit/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin} refund/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin} > evidence/circuit.sha256)
# The complete log of each Rust phase goes to evidence/; the terminal gets it without the programs' own log lines.
tests(){ (cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" GHOST_V49B_OUT="$C" cargo test --release --locked --offline --test market_ring "$@" --nocapture --test-threads=1 </dev/null) 2>&1; }
# Phase 3: the plan. Three markets interleaved on one tree, as exact notes of the ring, SDK transactions and relation
# witnesses, in ledger order. Every transition is held against the stated rules of the profile and of an order and
# accepted by the relation run natively; every checkpoint is reopened from its statement. One more witness is valid
# and must never settle: the refund of an order that was filled.
tests plan_and_witnesses -- --exact | tee "$C/evidence/plan.txt"
grep -Fxq 'GHOST V49B PLAN AND WITNESSES EXPORTED markets=3 operations=16 refunds=2 valid_but_never_settled=1 orders=12 hidden_orders=8 public_orders=4 deposits=8 leaves=70 stated_rules=HELD checkpoints_reopened=16' "$C/evidence/plan.txt" || { echo 'The first phase did not end with the line expected of it: three markets, sixteen transitions, two refunds, twelve orders, 70 notes.' >&2; exit 1; }
[[ $(wc -l < "$C/fixtures/operations.txt") == 16 && $(wc -l < "$C/fixtures/refunds.txt") == 2 && $(wc -l < "$C/fixtures/extra.txt") == 1 ]]
# Phase 4: one application proof per witness, under the two seeded keys: the keys inside the program.
proven(){
  "$1" prove --inputs "$C/fixtures/$2.json" --out "$C/proofs/$2" > "$C/evidence/prove-$2.txt" 2>&1 || { echo "the circuit tool did not prove $2; see evidence/prove-$2.txt" >&2; tail -n 12 "$C/evidence/prove-$2.txt" >&2; exit 1; }
  "$1" verify --proof "$C/proofs/$2/proof.bin" --public-inputs "$C/proofs/$2/public_inputs.bin" > "$C/evidence/verify-$2.txt" 2>&1 || { echo "the circuit tool did not verify the proof of $2; see evidence/verify-$2.txt" >&2; exit 1; }
  grep -Fq 'Proof verified' "$C/evidence/verify-$2.txt" || { echo "the circuit tool did not report the proof of $2 as verified; see evidence/verify-$2.txt" >&2; exit 1; }
  "$1" export --proof "$C/proofs/$2/proof.bin" --public-inputs "$C/proofs/$2/public_inputs.bin" --out "$C/export/$2" --crate-name "$4" > "$C/evidence/export-$2.txt" 2>&1
  cmp "$C/export/$2/public_inputs.solana.bin" "$C/fixtures/$2.public.le" || { echo "the circuit tool exported another statement for $2 than the one of its witness" >&2; exit 1; }
  [[ $(wc -c < "$C/export/$2/instruction_data.bin") == $((256 + 32 * $3)) ]]
  cmp "$C/export/$2/verifying_key.solana.bin" "$C/verifier/$5.verifying_key.solana.bin" || { echo "the verifying key the circuit tool exported for $2 is not the key inside the program" >&2; exit 1; }
  cmp "$C/export/$2/src/lib.rs" "$N/export/$6/src/lib.rs" || { echo "the verifier source the circuit tool exported for $2 is not the one V49A sealed" >&2; exit 1; }
  printf 'GHOST V49B APPLICATION PROOF VERIFIED %s bytes=%s\n' "$2" "$((256 + 32 * $3))"
}
mapfile -t OPS < <(cut -d' ' -f1 "$C/fixtures/operations.txt")
for op in "${OPS[@]}"; do [[ "$op" =~ ^t[234]00_[a-z_]+$ ]]; proven xark "$op" 33 ghost-market-verifier market t300_open; done
mapfile -t BACK < <(cut -d' ' -f1 "$C/fixtures/refunds.txt" "$C/fixtures/extra.txt")
[[ ${#OPS[@]} == 16 && ${#BACK[@]} == 3 ]]
for op in "${BACK[@]}"; do [[ "$op" =~ ^t300_refund_[a-z_]+$ ]]; proven rxark "$op" 6 ghost-refund-verifier refund t300_refund_buy; done
(cd "$C" && sha256sum -c evidence/circuit.sha256 >/dev/null)
# Phase 5: under Mollusk, with the released shielded pool program: the registration, the three creations, the
# deposits, the twelve orders, the sixteen staged transitions and the two staged refunds, each ring transaction with
# a proof the local prover makes now, and every refusal. The complete log, with the programs' own log lines, goes to
# evidence/ledger-run.txt; the terminal shows it without the per-instruction lines and without the 172 refusal lines.
if ! tests ledger_run -- --exact | tee "$C/evidence/ledger-run.txt" | grep --line-buffered -Ev '^\[[^]]*(DEBUG|TRACE) |^GHOST V49B REFUSED '; then
  if grep -q 'the local prover returned no ring proof' "$C/evidence/ledger-run.txt"; then
    echo 'The local prover returned no ring proof: the line that says so names the proof and gives the prover'"'"'s answer. If the answer is about a missing key file, the prover needs transfer_eddsa_ring_1_2.key, transfer_ring_1_2.key, transfer_ring_2_4.key and transfer_ring_3_4.key in its key folder, or to be started with --auto-download=true. Any other answer is a finding: keep the candidate and report the lines.' >&2
  fi
  echo "V49B stopped: the run under Mollusk failed (evidence/ledger-run.txt); candidate preserved: $C" >&2; exit 1
fi
grep -Fxq 'GHOST V49B MARKET PROGRAM RAN markets=3 transitions=16 refunds=2 hidden_orders=8 public_orders=4 deposits=8 pool_proofs=27 refused=172 leaves=70 history=34 instructions=73 markets_reopened_from_their_account=13 markets_handed_over_by_their_creator=3 payments_opened_from_what_a_door_published=15' "$C/evidence/ledger-run.txt" || { echo 'The run did not end with the line expected of it: sixteen transitions, two refunds, twelve orders, 27 pool proofs, 172 refusals, 70 notes.' >&2; exit 1; }
[[ $(grep -c '^GHOST V49B REFUSED ' "$C/evidence/ledger-run.txt") == 172 ]] || { echo 'The run did not log 172 refusals.' >&2; exit 1; }
[[ $(grep -c '^GHOST V49B PROVED ' "$C/evidence/ledger-run.txt") == 27 ]] || { echo 'The run did not log 27 pool proofs.' >&2; exit 1; }
printf 'GHOST V49B the program and the pool refused 172 instructions, each with the error code expected of it (evidence/ledger-run.txt and snapshots/refusals.tsv name each)\n'
# Phase 6: separate check with its own arithmetic, its own Poseidon, its own tree and its own reading of every
# instruction; then reseal the baselines.
py -u "$C/check.py" "$C" | tee "$C/evidence/postcheck.txt"
grep -Fxq 'GHOST V49B MARKET PROGRAM RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' "$C/evidence/postcheck.txt"
verify
cmp -s "$C/spp.so" "$P/spp.so" && cmp -s "$C/token.so" "$P/token.so" && cmp -s "$C/tools/xark" "$N/tools/xark" && cmp -s "$C/reference/v49a-economics.txt" "$N/fixtures/economics.txt" || { echo 'A file this gate took from an earlier candidate changed during the run.' >&2; exit 1; }
cmp "$K/circuit.xbc" "$KN/circuit.xbc"; cmp "$K/vk.bin" "$KN/vk.bin"; cmp "$KR/circuit.xbc" "$KRN/circuit.xbc"; cmp "$KR/vk.bin" "$KRN/vk.bin"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null 2>&1 && sha256sum -c evidence/program.sha256 >/dev/null 2>&1 && sha256sum -c evidence/circuit.sha256 >/dev/null 2>&1) || { echo 'A source, the built program, a circuit or a verifying key in the candidate changed during the run.' >&2; exit 1; }
(cd "$C" && { sha256sum DO_NOT_DEPLOY.txt MARKET-DOOR.md MARKET-PROGRAM.md spp.so token.so check.py tools/xark reference/v49a-economics.txt sbf/ghost_atomic_cpi_gate.so program/{Cargo.toml,Cargo.lock,src/lib.rs} verifier/{Cargo.toml,src/lib.rs,market.verifying_key.solana.bin,refund.verifying_key.solana.bin} host/{Cargo.toml,Cargo.lock,tests/market_ring.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} refund/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} circuit/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin} refund/target/xark/ghost-amm-note-binding/{circuit.xbc,vk.bin}; find fixtures proofs export snapshots evidence -type f ! -name v49b-results.sha256 -print0 | sort -z | xargs -0 sha256sum; } > evidence/v49b-results.sha256 && sha256sum -c evidence/v49b-results.sha256 >/dev/null)
# The build caches of the two relations are large and can be made again. After a pass they are removed unless asked for.
if [[ "${GHOST_V49B_KEEP_BUILD:-0}" != 1 && -n "$C" && -d "$C/circuit/target/xark-wasm" && -d "$C/refund/target/xark-wasm" ]]; then
  BUILD_SIZE=$(du -shc "$C/circuit/target/xark-wasm" "$C/refund/target/xark-wasm" 2>/dev/null | tail -n 1 | cut -f1)
  rm -rf -- "$C/circuit/target/xark-wasm" "$C/refund/target/xark-wasm"
  printf 'GHOST V49B removed the build caches of the two relations (%s); both circuits, all four keys and every proof stay in the candidate. GHOST_V49B_KEEP_BUILD=1 keeps them.\n' "$BUILD_SIZE"
fi
printf '\nGHOST V49B MARKET PROGRAM PASSED -- MOLLUSK ONLY, SEEDED TEST KEYS.\nThe program is the ring: three markets, twelve orders, sixteen transitions through the market door and two refunds through the refund door, with proofs from your prover accepted by the released pool program. 172 refusals.\nCandidate: %s\nEvidence: %s/evidence/v49b-results.sha256\nRead %s/MARKET-PROGRAM.md: section 2 says what the program lets through and what it writes itself, section 5 who can read what, section 6 what it costs, section 8 what this run does not show, section 9 what is yours to decide.\nThe program on a signed ledger, the service, the independent audit and the ceremony remain OPEN. Never deploy.\n' "$C" "$C" "$C"
