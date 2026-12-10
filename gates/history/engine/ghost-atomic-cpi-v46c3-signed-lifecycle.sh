#!/usr/bin/env bash
# V46C3: the default-ring AMM lifecycle as signed transactions on a fresh local ledger of the pinned Agave 4.3.2
# validator. The program is the ELF V46C2 built and sealed; the seven operations are the proofs V46C1 sealed.
# Ten deposits, seven staged operations each with a refusal before its window and a rolled-back twin, further
# refusals that leave everything unchanged except the fee, and six wallet withdrawals of every note that is left.
# The local prover is needed for the withdrawal proofs only. Nothing is built for SBF and nothing is downloaded.
# Synthetic keys and a seeded verifying key. No real keys/funds, public RPC or deployment.
set -euo pipefail
umask 077
unset PYTHONOPTIMIZE PYTHONPATH PYTHONHOME
export LC_ALL=C
[[ $# == 2 ]] || { echo 'Usage: script <workspace> <passed V46C2>' >&2; exit 2; }
# Slot length of the local ledger: 160 ticks take one second. 256 ticks (1.6 s slots) by default; a slower machine can ask for longer slots.
TICKS=${GHOST_V46C3_TICKS_PER_SLOT:-256}
[[ "$TICKS" =~ ^(128|256|512|1024)$ ]] || { echo 'GHOST_V46C3_TICKS_PER_SLOT must be 128, 256, 512 or 1024. No candidate created.' >&2; exit 2; }
W=$(realpath -e "$1"); R=$(realpath -e "$2")
[[ "$W" == "$(realpath "$HOME")"/ghost-amm-atomic-cpi.* && "$(dirname "$R")" == "$W" && "$(basename "$R")" == default-ring-program-v46c2.* ]] || { echo 'Arguments must be the atomic-CPI workspace and the passed V46C2 candidate inside it.' >&2; exit 2; }
for t in python3 cargo rustup sha256sum realpath diff cmp; do command -v "$t" >/dev/null || { echo "Missing required tool: $t" >&2; exit 1; }; done
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]]
[[ -s "$R/evidence/prior-paths.txt" ]] || { echo 'The V46C2 candidate has no evidence/prior-paths.txt.' >&2; exit 1; }
{ read -r P; read -r B; read -r S; read -r T; read -r U; } < "$R/evidence/prior-paths.txt"
P=$(realpath -e "$P"); B=$(realpath -e "$B"); S=$(realpath -e "$S"); T=$(realpath -e "$T"); U=$(realpath -e "$U")
[[ "$(dirname "$P")" == "$W" && "$(basename "$P")" == master-regression-v45-fix1.* && "$(dirname "$B")" == "$W" && "$(basename "$B")" == native-reserve-v46b1.* && "$(dirname "$S")" == "$W" && "$(basename "$S")" == native-reserve-v46b2.* && "$(dirname "$T")" == "$W" && "$(basename "$T")" == signed-settlement-v46b3-fix1.* && "$(dirname "$U")" == "$W" && "$(basename "$U")" == default-ring-proofs-v46c1.* ]]
py(){ python3 -I -B "$@"; }
verify(){
  py - "$P" "$B" "$S" "$T" "$U" "$R" <<'V46C3_BASELINE'
import hashlib,json,re,sys
from pathlib import Path
p,b,s,t,u,r=map(Path,sys.argv[1:]); sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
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
print('GHOST V46C3 SEALED V46C2, V46C1, V46B3 FIX1, B2, B1 AND V45 BASELINE MATCHED')
V46C3_BASELINE
}
verify
if cmp -s "$R/sbf/ghost_atomic_cpi_gate.so" "$S/sbf/ghost_atomic_cpi_gate.so"; then echo 'The V46C2 candidate holds the V46B2 fixture ELF, not the AMM program.' >&2; exit 1; fi
# The local validator is the project's pinned Agave 4.3.2 binary: the one the V45 FIX1 signed run recorded in its
# evidence, else the same relative location in another candidate of this workspace. A solana-test-validator on PATH
# is never used. Nothing is downloaded or installed. GHOST_TEST_VALIDATOR may name the binary; it must still be 4.3.2.
mapfile -t VINFO < <(py - "$P" "$W" "${GHOST_TEST_VALIDATOR:-}" <<'V46C3_VALIDATOR'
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
V46C3_VALIDATOR
)
if [[ ${#VINFO[@]} != 4 ]]; then
  cat >&2 <<'V46C3_NO_VALIDATOR'
The pinned Agave 4.3.2 solana-test-validator was not found. No candidate created.
V46C3 runs only on the validator the V45 FIX1 signed run used. It lives inside one of the workspace candidates as
  <candidate>/agave/solana-release/bin/solana-test-validator
A solana-test-validator on PATH is deliberately not used. To locate the pinned binary:
  find "$HOME" -maxdepth 6 -path '*/agave/solana-release/bin/solana-test-validator' 2>/dev/null
then put GHOST_TEST_VALIDATOR=<that path> in front of the same bash command and run it again.
V46C3_NO_VALIDATOR
  exit 1
fi
VALIDATOR=$(realpath -e "${VINFO[0]}"); VALIDATOR_SOURCE=${VINFO[1]}; VERSION_LINE=${VINFO[2]}; V45_VERSION_LINE=${VINFO[3]}
if [[ "$V45_VERSION_LINE" != - && "$V45_VERSION_LINE" != "$VERSION_LINE" ]]; then
  printf 'This validator reports:\n  %s\nThe V45 FIX1 signed run recorded:\n  %s\nThey must be the same build. No candidate created.\n' "$VERSION_LINE" "$V45_VERSION_LINE" >&2; exit 1
fi
printf 'GHOST V46C3 validator: %s\n  %s (%s)\n' "$VERSION_LINE" "$VALIDATOR" "$VALIDATOR_SOURCE"
# The local SPP prover must already be running on loopback. This gate neither starts nor downloads one.
py - <<'V46C3_PROVER' || { echo 'The local SPP prover is not answering on http://127.0.0.1:3001/health. Start it, then run this command again. No candidate created.' >&2; exit 1; }
import urllib.request
with urllib.request.build_opener(urllib.request.ProxyHandler({})).open('http://127.0.0.1:3001/health',timeout=5) as r: assert r.status==200
V46C3_PROVER
C=$(mktemp -d "$W/signed-lifecycle-v46c3.XXXXXX")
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
trap 'rc=$?; echo "V46C3 stopped at line $LINENO (exit $rc); candidate preserved: $C" >&2; if [[ -s "$C/evidence/validator.stdout.txt" ]]; then echo "--- last validator output ---" >&2; tail -n 25 "$C/evidence/validator.stdout.txt" >&2; fi; if [[ -n "$VPID" && -e "$C/ledger/validator.log" ]] && ! kill -0 "$VPID" 2>/dev/null; then echo "--- validator exited; last lines of its log ---" >&2; tail -n 40 "$C/ledger/validator.log" | cut -c1-400 >&2; fi' ERR
printf '\nGHOST V46C3 candidate: %s\n' "$C"
mkdir -p "$C"/{host/tests,circuit/src,fixtures,mollusk-v46c2,sbf,evidence,ledger-state}
cp "$R/host/"{Cargo.toml,Cargo.lock} "$C/host/"
cp "$R/circuit/"{Cargo.toml,Cargo.lock,rust-toolchain.toml} "$C/circuit/"; cp "$R/circuit/src/lib.rs" "$C/circuit/src/"
cp "$R/fixtures/"* "$C/fixtures/"; cp "$R/snapshots/"* "$C/mollusk-v46c2/"
cp "$R/sbf/ghost_atomic_cpi_gate.so" "$C/sbf/"
cp "$R/"{spp.so,token.so,AUTHORIZATION.md,IMPLEMENTATION.md} "$C/"
cp "$R/evidence/program.sha256" "$C/evidence/prior-program.sha256"
printf '%s\n' "$P" "$B" "$S" "$T" "$U" "$R" > "$C/evidence/prior-paths.txt"
"$VALIDATOR" --version > "$C/evidence/validator-version.txt"
py - "$VALIDATOR" "${VINFO[0]}" "$VALIDATOR_SOURCE" "$VERSION_LINE" "$V45_VERSION_LINE" "$C/evidence/validator.json" <<'V46C3_VALIDATOR_RECORD'
import hashlib,json,sys
real,found,source,line,v45,out=sys.argv[1:]
h=hashlib.sha256();size=0
with open(real,'rb') as f:
    for block in iter(lambda:f.read(1<<20),b''): h.update(block);size+=len(block)
with open(out,'w') as f:
    json.dump({'path':found,'realpath':real,'located':source,'version_line':line,'v45_fix1_version_line':None if v45=='-' else v45,'sha256':h.hexdigest(),'bytes':size},f,indent=1,sort_keys=True);f.write('\n')
V46C3_VALIDATOR_RECORD
cat > "$C/DO_NOT_DEPLOY.txt" <<'NOTICE'
TEST ONLY. The V46C2 AMM program ELF and the seven operations V46C1 sealed, sent as signed legacy transactions to a fresh local ledger of the pinned Agave 4.3.2 solana-test-validator, with ten deposits before and six wallet withdrawals after. The program verifies application proofs with a seeded Groth16 key that anyone can forge; its id is a fixed byte pattern nobody holds a key for; the mint is synthetic; every transaction is signed by one of two publicly known test keys. Every proof was made before the ledger existed, against roots known in advance, and would settle again on any ledger in the same state. Starting accounts are injected at genesis from a Mollusk export; the three programs are loaded by the validator from ELF files. Every request this gate makes goes to 127.0.0.1, but that validator version listens for RPC and faucet connections on all interfaces while it runs (ten minutes or more), so run it only on a trusted machine and network; its faucet is capped at zero. One validator, one actor at a time, no forester. No real funds, public RPC, deployment or migration. Never deploy this ELF and never reuse these keys. Do not upload the ledger directory, snapshots, proofs, fixtures or ELF files.
NOTICE
cat > "$C/LEDGER-RUN.md" <<'V46C3_NOTES'
# V46C3: the default-ring AMM lifecycle on a local ledger

TEST ONLY. Synthetic keys, a seeded verifying key, one local validator. Read section 5 before quoting this run.

This file describes a run that ended with the PASSED line and `evidence/v46c3-results.sha256`. The gate writes it
before the ledger starts: in a candidate of a stopped run it describes what was intended, not what happened.

## 1. What ran

- **Ledger.** A fresh local ledger of the pinned Agave 4.3.2 `solana-test-validator`, started at slot 64 with long
  slots: 256 ticks (1.6 s) unless `GHOST_V46C3_TICKS_PER_SLOT` asked for 128, 512 or 1024; `evidence/ledger.json`
  records the value. The sealed operations carry fixed slot windows (140+40i .. 172+40i); long slots let the gate
  reach each window by waiting, with one transaction per slot.
- **Programs.** Loaded at genesis from ELF files, with no usable upgrade authority: the shielded pool (the pinned
  release ELF), the SPL token program, and the AMM program ELF that V46C2 built and sealed. Nothing was rebuilt.
- **Starting accounts.** Nine accounts are injected at genesis from a Mollusk export: two wallets, the empty tree,
  the shielded pool's two custody accounts and its authority address, the synthetic mint, two wallet token accounts.
  They are not created by protocol instructions.
- **Transactions.** 115 signed legacy transactions, each with a compute budget instruction (1,400,000 units) and one
  instruction of the AMM program or the shielded pool (a rolled-back twin has two). Each is signed with Ed25519 by
  one of the two test wallets. 87 are accepted, 28 are refused.
- **Proofs.** The seven operations are the application proofs and shielded pool proofs V46C1 sealed, byte for byte.
  The six wallet withdrawals are proven by the local prover in this gate's Rust phase, before the ledger starts.

## 2. The sequence

1. Ten deposits, each in its own slot: 20,000,000,000 lamports and 15,000,000,000 base units per wallet.
   The ledger tree is then authenticated in Rust against the tree V46C1 sealed, before any sealed proof is sent.
2. For each operation (bootstrap, add, remove, buy, sell, founder_exit, trader_exit):
   - its payload is staged (`begin`, then `write` in 640-byte chunks);
   - `<op>_before_window`: the complete stage is executed before the window opens and is refused (7106);
   - inside the window, `<op>_rollback`: one transaction executes the whole operation and then fails in a second
     instruction. Its log shows the application proof accepted, the shielded pool returning, and the state written.
     Nothing is kept except the fee;
   - the operation itself. Pool state, positions, nullifier records and the tree are compared with what the same
     ELF produced under Mollusk in V46C2.
3. After the last exit the pool is closed (version 7, share supply 0). Both positions are closed for their rent.
4. Six wallet withdrawals: ordinary shielded pool transactions, signed by the wallets, without the AMM program.
   They return every note that is left: the unused deposits and everything the pool paid out. Custody ends empty.
5. The ledger is read again at finalized commitment, and the tree is authenticated in Rust after each operation
   and at the end.

## 3. The 28 refusals

Every refused transaction is on the ledger with its error, and the snapshots before and after it differ only in
the fee payer's lamports, by the fee.

| Transaction | Error | Refused by | What it shows |
|---|---|---|---|
| `bootstrap_before_window` ... `trader_exit_before_window` (7) | 7106 | program | the sealed slot window is enforced on the ledger clock |
| `bootstrap_rollback` ... `trader_exit_rollback` (7) | 7100 in instruction 2 | program | a later failure undoes the whole operation, including the shielded pool's part |
| `unknown_instruction_11` | 7100 | program | no other instruction exists |
| `bootstrap_by_wrong_actor` | 7103 | program | the statement names its actor |
| `add_without_actor_signature` | 7121 | program | the actor must sign; another wallet paying the fee is not enough |
| `add_extra_account` | 7112 | program | the account list handed to the shielded pool is exact |
| `add_foreign_nullifier_record` | 7046 | shielded pool | a record address that is not the nullifier's |
| `remove_tampered_proof` | 7108 | program | one flipped bit in the application proof; the shielded pool is never called |
| `buy_expiry_changed` | 7008 | shielded pool | transact data changed after proving; the application proof alone does not cover it |
| `replay_buy` | 7105 | program | a settled operation cannot run twice |
| `founder_exit_stage_expired` | 7124 | program | a complete stage past its expiry; it is cancelled, staged again and then settles |
| `direct_spend_pool_unsigned` | 7009 | shielded pool | the instruction the program sends by CPI, sent without the program |
| `direct_spend_actor_as_owner` | 7008 | shielded pool | the same, with the actor in the pool's owner slot |
| `add_on_closed_pool` | 7104 | program | a closed pool accepts nothing |
| `close_position0_by_other_actor` | 7127 | program | only the owner closes a position |
| `withdrawal_replay` | 7043 | shielded pool | a spent note cannot be withdrawn twice |

V46C2 exercised 82 refusals under Mollusk. This run repeats on a ledger the ones that need a ledger: signatures,
the clock, rollback, and direct access to the shielded pool.

## 4. Who checked what

- **The two programs, on the ledger:** every proof. The AMM program verified the seven application proofs with its
  embedded key; the shielded pool verified its seven transact proofs and the six withdrawal proofs.
- **`check.py`, from the evidence files only:** every signature (its own Ed25519), every decoded message against
  its own script of the run, every program address (its own derivation), every snapshot's continuity, each refused
  transaction's fee-only effect, each operation's pool state against the sealed statement and against V46C2's
  bytes, the shielded pool CPI data against the sealed transact data, nullifier records, lamports to the unit,
  and the wallets' final balances against its own recomputation of the oracle lifecycle.
- **The Rust phases, with the pinned SDK:** the note plan, the Mollusk replay that reproduces V46C2, the withdrawal
  proofs, and the tree's leaves, roots, root history and nullifier queue on the ledger.
- **Not checked by anyone here:** see section 5.

## 5. What this run does not show

- **Authorization for real funds.** The verifying key is seeded: anyone can forge an application proof for it.
  The program id is a fixed byte pattern nobody holds a key for. A production key needs the ceremony.
- **Proofs against a live ledger.** All proofs were made before the ledger existed, against roots that were known in
  advance because the ledger is deterministic. The same sealed proofs would settle again on any ledger in the
  same state. Producing witnesses against live roots, with other users writing to the tree, is V46D.
- **A processed nullifier queue.** No forester runs. Every proof uses nullifier root index 0. V46D.
- **Concurrency.** One actor at a time. A second operation proven against the same prior state fails (7105) and
  must be proven again. How users queue, and what a failed attempt costs them, is a product question.
- **Client-chosen windows.** Each sealed operation has a fixed 33-slot window. A real client picks its window when
  it proves, and must stage and execute inside it.
- **Consensus.** One validator. No forks, no competing leaders, no public RPC.
- **Protocol-created accounts.** The tree, mint and custody accounts start from an export, not from the shielded
  pool's own initialization instructions.
- **Swaps by a wallet without a position.** Not exercised, as in V46C2.
- **An audit.** Neither this gate nor its checker replaces the independent audit.

## 6. Decisions still open (carried from V46C2 `IMPLEMENTATION.md`)

1. Pool state lives at the pool address P. At bootstrap the program therefore signs for P toward the System Program
   (allocate, assign) as well as toward the shielded pool. The alternative is a separate state address; it changes
   the program and repeats V46C2 and V46C3.
2. A closed pool is final: `add_on_closed_pool` is refused and there is no reopening. This is the V45 behaviour.
   Whether a launchpad pool may reopen is a product decision.
V46C3_NOTES
cat > "$C/host/tests/signed_lifecycle.rs" <<'V46C3_HOST_RUST'
//! V46C3: fixtures and references for the signed ledger run of the default-ring AMM lifecycle.
//!   prepare: rebuilds the starting accounts and the ten deposits, replays the seven sealed operations through the
//!            sealed program under Mollusk (must reproduce the V46C2 snapshots byte for byte), then proves six ordinary
//!            wallet withdrawals of the notes that are left, runs them under Mollusk and exports every instruction.
//!   funded:  authenticates the ledger's tree after the ten signed deposits, before any sealed proof is used.
//!   final:   authenticates the ledger's tree after each operation and after the withdrawals.
//! Synthetic keys and a seeded verifying key; never deploy.
#![allow(dead_code,unused_imports)]
use spr_circuit::{Field,to_bytes,from_bytes};
use spr_instruction::{derive_output_blinding_seed,derive_private_tx_blinding,derive_transact_output_blinding};
use spr_keypair::{ShieldedKeypair,ShieldedAddress,NullifierKey};
use spr_transaction::{Utxo,Data,Mint,utxo::SppProofInputUtxo,instructions::transact::{ConfidentialTransaction,SppProofOutputUtxo,SppProofInputs,shape::canonical_shape,BN254_MODULUS_DEC}};
use solana_address::Address;
use solana_keypair::Keypair;
use std::{collections::HashSet,fmt::Write as _,fs,path::{Path,PathBuf}};
use mollusk_svm::{Mollusk,program::{loader_keys::{LOADER_V2,LOADER_V3},create_program_account_loader_v2,create_program_account_loader_v3,keyed_account_for_system_program}};
use solana_account::Account;
use solana_instruction::{Instruction,AccountMeta};
use solana_pubkey::Pubkey;
use spr_client::{MerkleContext,MerkleProof,NonInclusionProof,ProverClient,ProverExt,SpendProof,ProofAuthority,TransferInput,ClientError,STATE_TREE_HEIGHT,NULLIFIER_TREE_HEIGHT};
use spr_hasher::{Hasher,Poseidon,Sha256};
use spr_interface::{SHIELDED_POOL_PROGRAM_ID,pda,instruction::{tag,InterfaceTransfer,instruction_data::transact::{CircuitId,TransactIxData,TransactProof}},state::{default_tree_fees,discriminator::TREE_ACCOUNT_DISCRIMINATOR,nullifier_tree_params,tree_account_size,STATE_HEIGHT}};
use spr_instruction::instruction::{AssetDeposit,Deposit,DepositAsset,DepositSplAccounts,Transact,TransactInterfaceTransferAccounts};
use spr_merkle_tree::{indexed::IndexedMerkleTree,MerkleTree};
use spr_tree::TreeAccount;
use num_bigint::BigUint;
// ---------- the note plan, unchanged from the V46C1 test ----------
const APP:[u8;32]=[79;32];
const BASE:[u8;32]=[66;32];
const POOL_SEED:&[u8]=b"ghost-v46c-default-ring-pool";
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
fn hex(b:&[u8])->String{b.iter().map(|x|format!("{x:02x}")).collect()}
fn base_mint()->Mint{Mint::new(Address::new_from_array(BASE),2)}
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
struct Party{address:ShieldedAddress,key:NullifierKey}
struct Parties{pool:Address,pool_party:Party,founder:ShieldedKeypair,trader:ShieldedKeypair}
impl Parties{
    fn new()->Self{
        let founder=ShieldedKeypair::from_keypair(&Keypair::new_from_array([131;32])).unwrap();let trader=ShieldedKeypair::from_keypair(&Keypair::new_from_array([132;32])).unwrap();
        // The reserve's viewing key is a separate synthetic role; its nullifier secret is the public constant zero,
        // so only a signature of the program address could authorize a spend.
        let viewer=ShieldedKeypair::from_keypair(&Keypair::new_from_array([133;32])).unwrap();
        let (pool,_)=Address::find_program_address(&[POOL_SEED,&BASE,&[0u8]],&Address::new_from_array(APP));
        let key=NullifierKey::from_secret([0;31]);assert_eq!(key.pubkey().unwrap(),spr_interface::ZERO_NULLIFIER_PUBKEY);
        let address=ShieldedAddress::for_pda(&pool,key.pubkey().unwrap(),viewer.viewing_pubkey());assert_eq!(address.solana_address().unwrap(),pool);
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
    let seed=to_bytes(&f(seed));let output_seed=derive_output_blinding_seed(&first,&seed).unwrap();let private_blinding=from_bytes(&derive_private_tx_blinding(&first,&seed).unwrap()).unwrap();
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
/// Both owners' nullifier secrets: each input is completed by the key that reproduces its nullifier.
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
fn witnesses(inputs:&[SppProofInputUtxo],st:&MerkleTree<Poseidon>,history:u64,nf:&IndexedMerkleTree<Poseidon,usize>,nf_root:[u8;32])->Vec<SpendProof>{
    let context=MerkleContext{tree_type:0,tree:Address::new_from_array(pda::tree(0).to_bytes())};
    inputs.iter().map(|n|{let i=n.leaf_index as usize;let w=nf.get_non_inclusion_proof(&BigUint::from_bytes_be(&n.nullifier)).unwrap();
        SpendProof{state:MerkleProof{leaf:n.utxo_hash,merkle_context:context.clone(),path:st.get_proof_of_leaf(i,true).unwrap().to_vec(),leaf_index:i as u64,root:st.root(),root_seq:0,root_index:history.try_into().unwrap()},
            nullifier:NonInclusionProof{leaf:n.nullifier,merkle_context:context.clone(),path:w.merkle_proof.to_vec(),low_element:w.leaf_lower_range_value,low_element_index:w.leaf_index as u64,high_element:w.leaf_higher_range_value,high_element_index:0,root:nf_root,root_seq:0,root_index:0}}}).collect()
}
// ---------- V46C3 ----------
const POS_SEED:&[u8]=b"ghost-v46c-position";
const ST_SEED:&[u8]=b"ghost-v46c-stage";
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
/// The funded notes and, per operation, its input notes and the notes it creates: the V46C1 plan without the
/// application witnesses.
fn notes(p:&Parties)->(Vec<SppProofInputUtxo>,Vec<Vec<SppProofInputUtxo>>,Vec<Vec<SppProofInputUtxo>>){
    let tree=pda::tree(0);
    let funded:Vec<SppProofInputUtxo>=DEPOSITS.iter().enumerate().map(|(i,(role,asset,amount))|{let party=p.party(*role);
        note(&party.address,&party.key,if *asset==0{Mint::SOL}else{base_mint()},*amount,i as u64,spr_interface::instruction::deposit_blinding(&tree.to_bytes(),i as u64).unwrap())}).collect();
    let rows=rows();let who=[0usize,1,1,1,1,0,1];let mut opened:Vec<Vec<SppProofInputUtxo>>=Vec::new();let mut spent=Vec::new();let mut next=funded.len() as u64;
    for (i,row) in rows.iter().enumerate(){
        let reserve=|o:&Vec<Vec<SppProofInputUtxo>>|vec![o[i-1][0].clone(),o[i-1][1].clone()];
        let inputs=match i{0=>vec![funded[1].clone(),funded[0].clone()],1=>{let mut v=reserve(&opened);v.push(funded[5].clone());v.push(funded[4].clone());v},
            3=>{let mut v=reserve(&opened);v.push(funded[6].clone());v},4=>{let mut v=reserve(&opened);v.push(funded[7].clone());v},_=>reserve(&opened)};
        let out=transaction(row,&inputs,p,who[i],46100+i as u64,next).1;next+=out.len() as u64;spent.push(inputs);opened.push(out);
    }
    assert_eq!(next,30);(funded,spent,opened)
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
/// An ordinary wallet withdrawal by the notes' owner: one base note and one SOL note, paid out in full to the
/// owner's own token account and wallet. The AMM program is not involved.
fn withdrawal(p:&Parties,who:usize,ins:&[SppProofInputUtxo],seed:u64)->(SppProofInputs,Vec<TransactInterfaceTransferAccounts>,[u8;32]){
    let actor=p.party(who);let addr=p.actor_address(who);assert_eq!(ins.len(),2);
    assert!(ins.iter().all(|n|n.utxo.ring_program_id.is_none()&&n.utxo.owner==actor.address.signing_pubkey));assert!(ins[0].utxo.asset==base_mint()&&ins[1].utxo.asset==Mint::SOL);
    let mut t=ConfidentialTransaction::from_proof_inputs_compact(ins.to_vec(),addr).unwrap().with_blinding_seed(to_bytes(&f(seed))).unwrap().with_output_tree_id(0).unwrap().with_transaction_signers(&[addr]);
    let sol=t.withdraw_to(Mint::SOL.asset,ins[1].utxo.amount,addr,None).unwrap();
    let spl=t.withdraw_to(Address::new_from_array(BASE),ins[0].utxo.amount,addr,Some(Address::new_from_array(pda::spl_token_program_id().to_bytes()))).unwrap();
    let shape=canonical_shape(2,2).unwrap();t.pad_utxos_with_empty_outputs(shape,&actor.address).unwrap();
    let finalized=t.finalize(&actor.address).unwrap().with_expiry_unix_ts(EXPIRY);
    assert_eq!(finalized.input_utxos().len(),2);assert!(finalized.output_utxos().iter().all(|o|o.is_dummy()&&o.compact));
    let hash=finalized.padding_independent_private_tx_hash().unwrap();let vk=p.actor(who).get_transaction_viewing_key(&ins[0].nullifier).unwrap();let inputs=finalized.encrypt_with_viewing_key(&vk).unwrap();
    assert_eq!(inputs.external_data.instruction_discriminator,tag::TRANSACT);assert_eq!(inputs.owner_signer_pubkeys().unwrap(),vec![addr]);
    (inputs,vec![sol,spl],hash)
}

#[test]
fn signed_lifecycle(){
    let phase=std::env::var("GHOST_V46C3_PHASE").unwrap();println!("V46C3 phase {phase}");
    let c=PathBuf::from(std::env::var("GHOST_V46C3_OUT").unwrap());let fx=c.join("fixtures");let c2=c.join("mollusk-v46c2");
    let p=Parties::new();let app=Pubkey::new_from_array(APP);let spp=Pubkey::new_from_array(SHIELDED_POOL_PROGRAM_ID);let sys=Pubkey::default();let tree=pda::tree(0);let sol=pda::sol_interface();let mint=Pubkey::new_from_array(BASE);
    let token_pid=pda::spl_token_program_id();let vault=pda::spl_interface(&mint);let auth=pda::shielded_pool_cpi_authority();
    let actors=[key(&p.actor_address(0)),key(&p.actor_address(1))];let atas=actors.map(|o|pda::associated_token_address(&o,&mint));let pool=key(&p.pool);
    let positions=actors.map(|o|Pubkey::find_program_address(&[POS_SEED,pool.as_ref(),o.as_ref()],&app).0);let e=Env{app,spp,tree,pool,actors,positions};
    if phase!="prepare"{
        // Authenticate tree bytes fetched from the signed ledger against the Mollusk references.
        let ledger=c.join("ledger-state");
        let check=|file:&str,reference:PathBuf,label:&str|{
            let l=fs::read(ledger.join(file)).unwrap();let r=fs::read(reference).unwrap();let (lv,rv)=(tree_view(&l,tree),tree_view(&r,tree));
            assert_eq!(lv,rv,"{label}: ledger and Mollusk tree views");let d=diff_ranges(&r,&l);
            println!("GHOST V46C3 LEDGER TREE AUTHENTICATED {label} leaves={} root_index={} queue_next={} root={} differing_bytes={} ranges={:?}",lv.leaves,lv.root_index,lv.queue_next,hex(&lv.root),d.iter().map(|x|x.1-x.0+1).sum::<usize>(),d.iter().take(6).collect::<Vec<_>>());lv
        };
        if phase=="funded"{let v=check("tree.funded.bin",fx.join("funded.tree.bin"),"funded");assert_eq!((v.leaves,v.root_index),(10,10),"each deposit must land in its own slot; rerun on a fresh ledger");}
        else{assert_eq!(phase,"final");
            for (i,name) in NAMES.iter().enumerate(){let v=check(&format!("tree.{i}-{name}.bin"),c2.join(format!("{i}-{name}.tree.bin")),name);assert_eq!(v.root_index,11+i as u64);assert_eq!(v.root.to_vec(),fs::read(fx.join(format!("{name}.root.bin"))).unwrap());}
            let v=check("tree.final.bin",c.join("reference/tree.final.bin"),"final");assert_eq!((v.leaves,v.root_index),(30,17));
        }
        return;
    }
    // ---------- prepare ----------
    let (funded,spent,opened)=notes(&p);
    let sealed:Vec<Vec<String>>=fs::read_to_string(fx.join("operations.txt")).unwrap().lines().map(|l|l.split(' ').map(String::from).collect()).collect();assert_eq!(sealed.len(),7);
    for i in 0..7{let want=|k:&str|sealed[i].iter().find_map(|x|x.strip_prefix(k)).unwrap().to_string();
        assert_eq!(sealed[i][0],NAMES[i]);assert_eq!(want("nullifiers="),spent[i].iter().map(|n|hex(&n.nullifier)).collect::<Vec<_>>().join(","),"{}: nullifiers sealed by V46C1",NAMES[i]);
        assert_eq!(want("utxo_hashes="),opened[i].iter().map(|n|hex(&n.utxo_hash)).collect::<Vec<_>>().join(","),"{}: notes sealed by V46C1",NAMES[i]);}
    let app_elf=fs::read(c.join("sbf/ghost_atomic_cpi_gate.so")).unwrap();let token_elf=fs::read(c.join("token.so")).unwrap();
    let mut m=Mollusk::default();m.compute_budget.compute_unit_limit=1_400_000;at(&mut m,70);
    m.add_program_with_loader_and_elf(&spp,&LOADER_V3,&fs::read(c.join("spp.so")).unwrap());m.add_program_with_loader_and_elf(&token_pid,&LOADER_V2,&token_elf);m.add_program_with_loader_and_elf(&app,&LOADER_V3,&app_elf);
    let rent=|n:usize|m.sysvars.rent.minimum_balance(n);let (rent0,nf_rent)=(rent(0),rent(11));let fee=default_tree_fees().fee_per_tree;
    let mut data=vec![0;tree_account_size()];let tree_len=data.len();
    let nf_root={let t=TreeAccount::init(&mut data,TREE_ACCOUNT_DISCRIMINATOR,STATE_HEIGHT as u8,tree.to_bytes(),0,nullifier_tree_params(),default_tree_fees()).unwrap();t.get_nullifier_tree_root(0).unwrap()};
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
    let mut rent_tsv=String::new();for n in [0usize,11,80,82,165,344,4212,tree_len]{writeln!(rent_tsv,"{n} {}",rent(n)).unwrap();}fs::write(genesis.join("rent.tsv"),rent_tsv).unwrap();
    let (rent_id,rent_account)=m.sysvars.keyed_account_for_rent_sysvar();assert_eq!(rent_id.to_string(),"SysvarRent111111111111111111111111111111111");assert_eq!(rent_account.data.len(),17);
    let per_byte=u64::from_le_bytes(rent_account.data[..8].try_into().unwrap());for n in [0usize,11,80,344,4212,tree_len]{assert_eq!(per_byte*(128+n as u64),rent(n),"rent sysvar first field");}
    fs::write(genesis.join("rent-sysvar.bin"),&rent_account.data).unwrap();
    // Ten deposits, as V46C1 and V46C2 made them.
    for (i,(role,asset,amount)) in DEPOSITS.iter().enumerate(){
        at(&mut m,70+i as u64);let address=p.actor(*role).shielded_address().unwrap();
        let kind=if *asset==0{DepositAsset::Sol}else{DepositAsset::Spl(DepositSplAccounts{mint,user_token:atas[*role],token_program:token_pid})};
        let ix=Deposit{tree,depositor:actors[*role],deposits:vec![AssetDeposit{asset:kind,view_tag:address.confidential_view_tag().unwrap(),owner:address.owner_hash().unwrap(),amount:*amount,memo:None}]}.instruction().unwrap();
        assert_eq!(ix.program_id,spp);assert_eq!(ix.accounts.iter().filter(|x|x.is_signer).map(|x|x.pubkey).collect::<Vec<_>>(),vec![actors[*role]]);
        save_ix(&ixdir,&format!("deposit-{i}"),&ix);a=run(&m,&ix,&a,"default_ring_deposit");
    }
    assert_eq!(get(&a,&tree).data,fs::read(fx.join("funded.tree.bin")).unwrap(),"funded tree sealed by V46C1");
    // The seven sealed operations through the sealed program: the result must be the V46C2 snapshots, byte for byte.
    let mut keys_tsv=String::new();
    for (name,k) in [("spp_program",spp),("token_program",token_pid),("amm_program",app),("system_program",sys),("pool",pool),("position0",positions[0]),("position1",positions[1])]{writeln!(keys_tsv,"{name} {k}").unwrap();}
    for i in 0..7{
        let name=NAMES[i];let (who,_,_,ns)=PLAN[i];let actor=actors[who];let slot=140+40*i as u64;
        let wire=fs::read(fx.join(format!("{name}.instruction.bin"))).unwrap();let spp_bytes=fs::read(fx.join(format!("{name}.spp.bin"))).unwrap();let t=TransactIxData::deserialize(&spp_bytes).unwrap();
        let owners=if i==0{vec![actor]}else if ns==1{vec![pool]}else{vec![pool,actor]};
        let direct=Transact{payer:actor,input_trees:vec![tree],output_tree:tree,owner_signers:owners.clone(),interface_transfer_accounts:vec![],data:t.clone()}.instruction();
        assert_eq!(&direct.data[1..],&spp_bytes[..]);
        for (j,x) in t.inputs.iter().enumerate(){assert_eq!(x.nullifier_hash,spent[i][j].nullifier);writeln!(keys_tsv,"record-{i}-{j} {}",pda::nullifier_pda(&tree,&x.nullifier_hash).0).unwrap();}
        if i==6{
            // Going to the shielded pool directly with the reserve notes, using the one sealed proof that spends them and
            // fits a transaction without staging: the pool address cannot sign a transaction, and the actor's signature
            // in its place is not what the proof was made for.
            let mut unsigned=direct.clone();for x in &mut unsigned.accounts{if x.pubkey==pool{x.is_signer=false;}}save_ix(&ixdir,"direct-unsigned",&unsigned);
            let mut swapped=direct.clone();for x in &mut swapped.accounts{if x.pubkey==pool{*x=AccountMeta::new_readonly(actor,true);}}assert!(!swapped.accounts.iter().any(|x|x.pubkey==pool));save_ix(&ixdir,"direct-actor",&swapped);
        }
        at(&mut m,slot);let mut pay=vec![0u8];pay.extend_from_slice(&wire);pay.extend_from_slice(&spp_bytes);
        a=settle(&m,&e,&a,who,&pay,&direct.accounts,slot+32);
        assert_eq!(get(&a,&pool).data,fs::read(c2.join(format!("{i}-{name}.pool.bin"))).unwrap(),"{name}: pool state sealed by V46C2");
        assert_eq!(get(&a,&tree).data,fs::read(c2.join(format!("{i}-{name}.tree.bin"))).unwrap(),"{name}: tree sealed by V46C2");
        for r in 0..2{assert_eq!(peek(&a,&positions[r]).data,fs::read(c2.join(format!("{i}-{name}.position{r}.bin"))).unwrap(),"{name}: position {r} sealed by V46C2");}
        println!("GHOST V46C3 MOLLUSK REPLAY MATCHED V46C2 {name} version={}",i+1);
    }
    let custody=(get(&a,&sol).lamports-rent0,token(get(&a,&vault)));assert_eq!(custody,(40_000_000_000,30_000_000_000));
    // What is left unspent: the deposits that never entered the pool, and everything the pool paid out.
    let mut st=MerkleTree::<Poseidon>::new(STATE_TREE_HEIGHT,0);for n in funded.iter().chain(opened.iter().flatten()){st.append(&n.utxo_hash).unwrap();}
    let view=tree_view(&get(&a,&tree).data,tree);assert_eq!((view.leaves,view.root_index,view.root,view.nullifier_root,view.queue_next),(30,17,st.root(),nf_root,view.queue_next));let queue_start=view.queue_next;
    let nf=IndexedMerkleTree::<Poseidon,usize>::new_with_next_value(NULLIFIER_TREE_HEIGHT,0,BigUint::parse_bytes(BN254_MODULUS_DEC.as_bytes(),10).unwrap()-1u32).unwrap();assert_eq!(nf.root(),nf_root);
    let left:[(usize,&SppProofInputUtxo,&SppProofInputUtxo);6]=[(0,&funded[3],&funded[2]),(0,&opened[5][2],&opened[5][3]),(1,&funded[9],&funded[8]),(1,&opened[2][2],&opened[2][3]),(1,&opened[3][2],&opened[4][2]),(1,&opened[6][0],&opened[6][1])];
    let spent_all:HashSet<[u8;32]>=spent.iter().flatten().map(|n|n.nullifier).collect();let pool_owner=p.pool_party.address.signing_pubkey;
    let unspent:Vec<&SppProofInputUtxo>=funded.iter().chain(opened.iter().flatten()).filter(|n|!spent_all.contains(&n.nullifier)).collect();
    assert_eq!(unspent.len(),12);assert!(unspent.iter().all(|n|n.utxo.owner!=pool_owner),"no reserve note is left");
    assert_eq!(left.iter().flat_map(|w|[w.1.nullifier,w.2.nullifier]).collect::<HashSet<_>>(),unspent.iter().map(|n|n.nullifier).collect::<HashSet<_>>(),"the withdrawals cover every unspent note");
    let prover=ProverClient::local();prover.check_proving_keys().expect("pinned local prover keys");
    at(&mut m,420);let mut table=String::new();let mut paid=[[0u64;2];2];
    for (k,(who,base,quote)) in left.iter().enumerate(){
        let actor=p.party(*who);let ins=vec![(*base).clone(),(*quote).clone()];let (inputs,settlement,hash)=withdrawal(&p,*who,&ins,46200+k as u64);
        let proven:TransactIxData=prover.prove_transact(inputs,&witnesses(&ins,&st,17,&nf,nf_root),&[],&actor.key).expect("actual default-ring withdrawal proof");
        assert_eq!(proven.private_tx_hash,hash);assert_ne!(proven.proof,TransactProof::zeroed());assert!(matches!(proven.circuit,CircuitId::ConfidentialSigner(2,2,3)));assert_eq!(proven.expiry_unix_ts,EXPIRY);
        assert_eq!(proven.inputs.len(),2);assert!(proven.outputs.is_empty());assert_eq!(proven.tree_contexts.len(),1);assert_eq!(u64::from(proven.tree_contexts[0].utxo_tree_root_index),17);assert_eq!(proven.tree_contexts[0].nullifier_tree_root_index,0);
        assert!(matches!(proven.interface_transfers[..],[InterfaceTransfer::SolWithdrawal{amount:s},InterfaceTransfer::SplWithdrawal{amount:b,..}] if s==quote.utxo.amount&&b==base.utxo.amount));
        for (j,n) in ins.iter().enumerate(){assert_eq!(proven.inputs[j].nullifier_hash,n.nullifier);}
        let ix=Transact{payer:actors[*who],input_trees:vec![tree],output_tree:tree,owner_signers:vec![actors[*who]],interface_transfer_accounts:settlement,data:proven}.instruction();
        assert_eq!(ix.accounts.iter().filter(|x|x.is_signer).map(|x|x.pubkey).collect::<HashSet<_>>(),HashSet::from([actors[*who]]));assert!(!ix.accounts.iter().any(|x|x.pubkey==app||x.pubkey==pool),"the AMM program is not involved");
        save_ix(&ixdir,&format!("withdraw-{k}"),&ix);
        let before=a.clone();a=run(&m,&ix,&a,"wallet withdrawal");let records:Vec<Pubkey>=ins.iter().map(|n|pda::nullifier_pda(&tree,&n.nullifier).0).collect();
        for (j,r) in records.iter().enumerate(){assert_eq!(peek(&before,r),Account::default());let x=get(&a,r);assert_eq!((x.owner,x.data.len(),x.lamports),(spp,11,nf_rent));writeln!(keys_tsv,"wrecord-{k}-{j} {r}").unwrap();}
        assert_eq!(get(&a,&actors[*who]).lamports+fee-get(&before,&actors[*who]).lamports,quote.utxo.amount,"withdrawal {k}: wallet");assert_eq!(token(get(&a,&atas[*who]))-token(get(&before,&atas[*who])),base.utxo.amount,"withdrawal {k}: token account");
        assert_eq!(get(&before,&sol).lamports-get(&a,&sol).lamports,quote.utxo.amount);assert_eq!(token(get(&before,&vault))-token(get(&a,&vault)),base.utxo.amount);
        assert_eq!(get(&a,&tree).lamports as i128-get(&before,&tree).lamports as i128,fee as i128-2*nf_rent as i128);
        paid[*who][0]+=base.utxo.amount;paid[*who][1]+=quote.utxo.amount;
        writeln!(table,"{k}\t{who}\t{}\t{}\t{}\t{}\t{}\t{}",base.utxo.amount,quote.utxo.amount,base.leaf_index,quote.leaf_index,hex(&base.nullifier),hex(&quote.nullifier)).unwrap();
        println!("GHOST V46C3 WITHDRAWAL PROVEN AND RUN UNDER MOLLUSK {k} actor={who} base={} lamports={} leaves={},{}",base.utxo.amount,quote.utxo.amount,base.leaf_index,quote.leaf_index);
    }
    // Custody is empty again and every unit is back in a wallet.
    assert_eq!((get(&a,&sol).lamports,token(get(&a,&vault))),(rent0,0));assert_eq!(paid[0][0]+paid[1][0],30_000_000_000);assert_eq!(paid[0][1]+paid[1][1],40_000_000_000);
    for r in 0..2{assert_eq!(token(get(&a,&atas[r])),paid[r][0]);}
    let end=tree_view(&get(&a,&tree).data,tree);assert_eq!((end.leaves,end.root_index,end.root,end.queue_next),(30,17,st.root(),queue_start+12));
    let reference=c.join("reference");fs::create_dir(&reference).unwrap();fs::write(reference.join("deposits.tsv"),DEPOSITS.iter().map(|d|format!("{} {} {}\n",d.0,d.1,d.2)).collect::<String>()).unwrap();fs::write(reference.join("tree.final.bin"),&get(&a,&tree).data).unwrap();fs::write(reference.join("withdrawals.tsv"),table).unwrap();
    fs::write(reference.join("final.tsv"),format!("founder_tokens\t{}\ntrader_tokens\t{}\nfounder_withdrawn_lamports\t{}\ntrader_withdrawn_lamports\t{}\n",paid[0][0],paid[1][0],paid[0][1],paid[1][1])).unwrap();
    fs::write(genesis.join("keys.tsv"),keys_tsv).unwrap();
    println!("GHOST V46C3 FIXTURES EXPORTED deposits=10 operations=7 withdrawals=6 genesis_accounts=9 founder_tokens={} trader_tokens={} custody_after=0",paid[0][0],paid[1][0]);
}
V46C3_HOST_RUST
cat > "$C/driver.py" <<'V46C3_DRIVER_PY'
"""V46C3 local signed-ledger driver. Loopback RPC only; synthetic seeded keys only. Never deploy.

Runs the default-ring AMM lifecycle as signed legacy transactions on a fresh local ledger: ten deposits, the seven
sealed operations (staged and executed by the sealed program), refusals, a rollback transaction per operation, and
six ordinary wallet withdrawals. Standard library only: no wallet files, no CLI config, no proxy.
"""
import base64, hashlib, json, os, sys, time, urllib.request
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
APP = bytes([79]) * 32; BASE = bytes([66]) * 32
POOL_SEED = b'ghost-v46c-default-ring-pool'; POS_SEED = b'ghost-v46c-position'; ST_SEED = b'ghost-v46c-stage'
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
        assert len(self.keys) == 9 + 3 + 18 + 12 and len(set(self.keys.values())) == len(self.keys), 'tracked account set'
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
        # The sealed operations: payload = 0 | application proof (1056) | transact data, and the accounts V46C2 executed with.
        self.payload = []; self.metas = []
        rows = [l.split('\t') for l in (self.c / 'mollusk-v46c2/execute-accounts.tsv').read_text().splitlines()]
        for i, name in enumerate(NAMES):
            ins = (self.fx / f'{name}.instruction.bin').read_bytes(); assert len(ins) == 1056
            self.payload.append(b'\0' + ins + (self.fx / f'{name}.spp.bin').read_bytes())
            metas = [(bytes.fromhex(r[3]), r[4] == '1', r[5] == '1') for r in rows if r[0] == str(i)]
            actor = b58d(self.keys[ACTOR[i]]); stage = self.stage_key(ACTOR[i], self.payload[i])
            assert metas[0][0] == self.pool and metas[2] == (actor, True, True) and metas[-1] == (stage, False, True) and len(metas) == 8 + INPUTS[i] + (2 if INPUTS[i] > 2 else 1), f'{name}: sealed execute accounts'
            assert all(not s for k, s, _ in metas if k == self.pool), 'the pool address never signs a transaction'
            self.metas.append(metas)
        if 'rpc' in self.state: self.rpc = Rpc(self.state['rpc'])

    def save(self): jwrite(self.state_path, self.state)
    def too_fast(self):
        ticks = self.state['ticks_per_slot']
        return f'The ledger moves too fast for this machine at {ticks} ticks per slot. Run the gate again with GHOST_V46C3_TICKS_PER_SLOT={min(1024, 2 * ticks)} in front of the same command.' if ticks < 1024 else 'This machine cannot keep up with the ledger even at 1024 ticks per slot; run the gate on an idle machine.'
    def stage_key(self, actor_name, payload): return pda([ST_SEED, self.pool, b58d(self.keys[actor_name]), hashlib.sha256(payload).digest()], APP)
    def stage_name(self, actor_name, payload): return 'stage-' + self.stage_key(actor_name, payload).hex()[:16]   # one name per address, however often it is reused
    def slot(self, commitment='confirmed'): return self.rpc.call('getSlot', [{'commitment': commitment}])

    def wait_slot(self, target, why):
        now = self.slot()
        if now < target: print(f'GHOST V46C3 waiting for slot {target} ({why}); now {now}, about {int((target - now) * self.state["ticks_per_slot"] / 160)} s', flush=True)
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
        print(f'GHOST V46C3 SIGNED {outcome} {label} slot={tx["slot"]} fee={record["fee"]} cu={record["compute_units"]} bytes={len(raw)}', flush=True)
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
    print(f'GHOST V46C3 GENESIS ACCOUNT FILES WRITTEN count={len(gate.genesis)}')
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
    print(f'GHOST V46C3 LEDGER READY genesis={identity["genesis_hash"]} validator={core} slot={identity["first_slot_seen"]} programs=3 genesis_accounts={len(names)} rent_sysvar_first_field={per_byte}')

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
    print(f'GHOST V46C3 TEN SIGNED DEPOSITS ACCEPTED slots={slots[0]}..{slots[-1]} custody_lamports=40000000000 custody_tokens=30000000000')

def cmd_lifecycle(gate):
    c2 = gate.c / 'mollusk-v46c2'; rent = gate.rent; app58 = b58e(APP); spp58 = gate.programs['spp_program']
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
    for i, name in enumerate(NAMES):
        S = start(i); who = ACTOR[i]; other = 'trader' if who == 'founder' else 'founder'; payload = gate.payload[i]; ni = INPUTS[i]
        w = payload[1:1057]; field = lambda n: w[256 + 32 * n:288 + 32 * n]
        assert (int.from_bytes(field(16), 'little'), int.from_bytes(field(17), 'little'), int.from_bytes(field(18), 'little')) == (i, S, S + 32)
        # ---- before the window: stage what will run inside it ----
        variant = None
        if name == 'remove': variant = ('remove_tampered_proof', flip(payload, 1 + 200), 7108)
        if name == 'buy': variant = ('buy_expiry_changed', (int.from_bytes(payload[1057:1065], 'little') + 1).to_bytes(8, 'little').join([payload[:1057], payload[1065:]]), 7008)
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
        if variant:
            r = refused(variant[0], [gate.execute(i, variant[1])], who, variant[2])
            if variant[2] == 7008: assert any(f'Program {spp58} failed' in l for l in r['logs']) and any('GHOST_V46C_CPI_ENTER' in l for l in r['logs']), 'the shielded pool refuses a changed expiry'
            else: assert not any('GHOST_V46C_APPLICATION_PROOF_ACCEPTED' in l for l in r['logs']), 'a tampered application proof is not accepted'
        if name == 'add':
            good = gate.metas[i]
            # The actor's signature is required: another wallet pays the fee, the actor does not sign.
            refused('add_without_actor_signature', [(APP, [(k, False, wr) if k == b58d(gate.keys[who]) else (k, s, wr) for k, s, wr in good], gate.execute(i)[2])], other, 7121)
            refused('add_extra_account', [(APP, good[:-1] + [(b58d(gate.keys['sol_vault']), False, False)] + good[-1:], gate.execute(i)[2])], who, 7112)
            r = refused('add_foreign_nullifier_record', [(APP, good[:7] + [(bytes([201]) * 32, False, True)] + good[8:], gate.execute(i)[2])], who, 7046)
            assert any(f'Program {spp58} failed' in l for l in r['logs']), 'the shielded pool refuses a record that is not the nullifier\'s'
        # The whole operation runs and then a second instruction fails: the transaction rolls back and nothing is kept.
        r = refused(f'{name}_rollback', [gate.execute(i), unknown(0)], who, 7100, index=2)
        assert any(f'GHOST_V46C_STATE_WRITTEN version={i + 1} ' in l for l in r['logs']) and any('GHOST_V46C_RENT_REFUNDED' in l for l in r['logs']), f'{name}: the rolled-back transaction did run the operation'
        record, b, a, raw = gate.submit(name, [gate.execute(i)], who)
        logs = '\n'.join(record['logs'])
        assert S <= record['slot'] <= S + 32, f'{name}: executed at slot {record["slot"]}, outside its window'
        assert all(x in logs for x in ('GHOST_V46C_APPLICATION_PROOF_ACCEPTED', 'GHOST_V46C_CPI_ENTER', 'GHOST_V46C_CPI_RETURNED', f'GHOST_V46C_STATE_WRITTEN version={i + 1} ')), f'{name}: program log'
        # State: exactly what the same sealed program wrote under Mollusk in V46C2.
        assert a['pool']['owner'] == app58 and a['pool']['lamports'] == rent[344] and data_of(a['pool']) == (c2 / f'{i}-{name}.pool.bin').read_bytes(), f'{name}: pool state'
        for r_ in range(2): assert data_of(a[f'position{r_}']) == (c2 / f'{i}-{name}.position{r_}.bin').read_bytes(), f'{name}: position {r_}'
        created = b[f'position{("founder", "trader").index(who)}'] is None
        for j in range(ni):
            x = a[f'record-{i}-{j}']; ref = records[(str(i), str(j))]
            assert b[f'record-{i}-{j}'] is None and x['owner'] == spp58 and x['lamports'] == rent[11] and data_of(x).hex() == ref[6] and b58d(x['pubkey']).hex() == ref[3], f'{name}: nullifier record {j}'
        staged = gate.stage_name(who, payload)
        assert b[staged] is not None and a[staged] is None and a['tree']['lamports'] - b['tree']['lamports'] == TREE_FEE - ni * rent[11], f'{name}: stage and tree'
        paid = record['fee'] + TREE_FEE + (rent[344] if i == 0 else 0) + (rent[80] if created else 0) - rent[4212]
        assert b[who]['lamports'] - a[who]['lamports'] == paid, f'{name}: actor lamports'
        only_changed(name, b, a, {who, 'pool', f'position{("founder", "trader").index(who)}', 'tree', staged} | {f'record-{i}-{j}' for j in range(ni)})
        (gate.c / f'ledger-state/tree.{i}-{name}.bin').write_bytes(raw['tree'])
        print(f'GHOST V46C3 LEDGER EXECUTED {name} slot={record["slot"]} window={S}..{S + 32} version={i + 1} nullifier_records={ni} cu={record["compute_units"]}', flush=True)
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
    print(f'GHOST V46C3 SIGNED LIFECYCLE COMPLETE operations=7 pool_version=7 shares=0 transactions={len(gate.state["steps"])}')

def cmd_withdraw(gate):
    rent = gate.rent; rows = [l.split('\t') for l in (gate.c / 'reference/withdrawals.tsv').read_text().splitlines()]; assert len(rows) == 6
    for k, (_, role, base, lamports, *_rest) in enumerate(rows):
        who = ('founder', 'trader')[int(role)]; base = int(base); lamports = int(lamports)
        ix = read_ix(gate.g / 'ix', f'withdraw-{k}'); assert ix[0] == b58d(gate.programs['spp_program']) and APP not in [m[0] for m in ix[1]] and gate.pool not in [m[0] for m in ix[1]]
        record, b, a, _ = gate.submit(f'withdraw-{k}', [ix], who)
        assert a[who]['lamports'] - b[who]['lamports'] == lamports - TREE_FEE - record['fee'] and b['sol_vault']['lamports'] - a['sol_vault']['lamports'] == lamports, f'withdrawal {k}: lamports'
        assert token_amount(a[f'{who}_token']) - token_amount(b[f'{who}_token']) == base == token_amount(b['spl_vault']) - token_amount(a['spl_vault']), f'withdrawal {k}: tokens'
        for j in range(2): assert b[f'wrecord-{k}-{j}'] is None and a[f'wrecord-{k}-{j}']['lamports'] == rent[11] and a[f'wrecord-{k}-{j}']['owner'] == gate.programs['spp_program']
        assert a['tree']['lamports'] - b['tree']['lamports'] == TREE_FEE - 2 * rent[11]
        only_changed(f'withdraw-{k}', b, a, {who, f'{who}_token', 'sol_vault', 'spl_vault', 'tree', f'wrecord-{k}-0', f'wrecord-{k}-1'})
        print(f'GHOST V46C3 WALLET WITHDRAWAL ACCEPTED {k} wallet={who} tokens={base} lamports={lamports} slot={record["slot"]}', flush=True)
    gate.submit('withdrawal_replay', [read_ix(gate.g / 'ix', 'withdraw-0')], 'founder', (1, 7043))
    a = gate.state['last_after']; expect = dict(l.split('\t') for l in (gate.c / 'reference/final.tsv').read_text().splitlines())
    assert a['sol_vault']['lamports'] == rent[0] and token_amount(a['spl_vault']) == 0, 'custody is not empty'
    assert token_amount(a['founder_token']) == int(expect['founder_tokens']) and token_amount(a['trader_token']) == int(expect['trader_tokens'])
    print(f'GHOST V46C3 CUSTODY EMPTY AFTER WITHDRAWALS founder_tokens={expect["founder_tokens"]} trader_tokens={expect["trader_tokens"]}')

def cmd_finalize(gate):
    steps = gate.state['steps']; last = max(s['slot'] for s in steps); deadline = time.time() + 600
    print(f'GHOST V46C3 waiting for slot {last} to be finalized', flush=True)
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
    print(f'GHOST V46C3 FINALIZED LEDGER MATCHED transactions={len(steps)} fees={fees}')

if __name__ == '__main__':
    gate = Gate(sys.argv[1]); command = sys.argv[2]
    {'accounts': cmd_accounts, 'ready': cmd_ready, 'fund': cmd_fund, 'lifecycle': cmd_lifecycle, 'withdraw': cmd_withdraw, 'finalize': cmd_finalize}[command](gate, *sys.argv[3:])
V46C3_DRIVER_PY
cat > "$C/check.py" <<'V46C3_CHECK_PY'
"""V46C3 separate reconciliation of the signed ledger run. Shares no code with the driver, the Rust test or the program.

It reads the signed transaction bytes, the ledger's transaction records and the account snapshots taken around every
transaction. It holds its own script of the run: which transactions, in which order, each with the instruction it must
carry and the error it must end with. It verifies every signature itself, decodes every message, derives every
program address, and checks each transaction's effect: what a refused transaction left untouched, what an accepted
one changed, the pool state against the statements V46C1 sealed, the slots against the sealed windows, the lamports
to the unit, and the wallets' final balances against its own recomputation of the oracle lifecycle.
It cannot re-run a program or the ledger, and it does not verify a proof: the two programs did that on the ledger.
"""
import base64, hashlib, json, re, sys
from pathlib import Path

c = Path(sys.argv[1]); e = c / 'evidence'; fx = c / 'fixtures'; c2 = c / 'mollusk-v46c2'
sha = lambda b: hashlib.sha256(b).hexdigest(); digest_of = lambda b: hashlib.sha256(b).digest(); num = lambda b: int.from_bytes(b, 'little')
NAMES = ['bootstrap', 'add', 'remove', 'buy', 'sell', 'founder_exit', 'trader_exit']
WHO = [0, 1, 1, 1, 1, 0, 1]; INPUTS = [2, 4, 2, 3, 3, 2, 2]; OWNERS = [1, 2, 1, 2, 2, 1, 1]; WALLET = ['founder', 'trader']
APP = bytes([79]) * 32; BASE = bytes([66]) * 32; SYSTEM = bytes(32)
POOL_SEED = b'ghost-v46c-default-ring-pool'; POS_SEED = b'ghost-v46c-position'; ST_SEED = b'ghost-v46c-stage'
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

SPP = un58('ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW'); BUDGET = un58('ComputeBudget111111111111111111111111111111'); TOKEN = un58('TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA')
wallet = [public(bytes([131]) * 32), public(bytes([132]) * 32)]
pool = pda([POOL_SEED, BASE, b'\0'], APP); positions = [pda([POS_SEED, pool, w], APP) for w in wallet]; tree = pda([b'tree', bytes(2)], SPP)
assert (fx / 'roles.bin').read_bytes() == pool + wallet[0] + wallet[1] + APP, 'the wallets and pool address V46C1 sealed'

# ----- what V46C1 sealed: statements, payloads, nullifiers -----
sealed = [dict(x.split('=') for x in line.split(' ')[1:]) for line in (fx / 'operations.txt').read_text().splitlines()]
assert [line.split(' ')[0] for line in (fx / 'operations.txt').read_text().splitlines()] == NAMES
nulls = [[bytes.fromhex(x) for x in s['nullifiers'].split(',')] for s in sealed]; assert [len(n) for n in nulls] == INPUTS
records = [[pda([b'nullifier', tree, n], SPP) for n in ns] for ns in nulls]
spp_data = [(fx / f'{n}.spp.bin').read_bytes() for n in NAMES]
payloads = [b'\0' + (fx / f'{n}.instruction.bin').read_bytes() + spp_data[i] for i, n in enumerate(NAMES)]
statements = [[(fx / f'{n}.public.le').read_bytes()[j:j + 32] for j in range(0, 800, 32)] for n in NAMES]
for i, n in enumerate(NAMES):
    st = statements[i]; assert len((fx / f'{n}.public.le').read_bytes()) == 800 and payloads[i][257:1057] == b''.join(st), f'{n}: the staged statement is the sealed one'
    assert (num(st[16]), num(st[17]), num(st[18])) == (i, *window(i)) and st[9][:16] + st[10][:16] == wallet[WHO[i]] and st[0][:16] + st[1][:16] == pool and st[4][:16] + st[5][:16] == APP and st[2][:16] + st[3][:16] == BASE and num(st[6]) == 300, f'{n}: sealed statement'
stage_of = lambda role, payload: pda([ST_SEED, pool, wallet[role], digest_of(payload)], APP)
wd = [l.split('\t') for l in (c / 'reference/withdrawals.tsv').read_text().splitlines()]; assert len(wd) == 6
wrecords = [[pda([b'nullifier', tree, bytes.fromhex(r[6 + j])], SPP) for j in range(2)] for r in wd]
assert len({k for ks in records + wrecords for k in ks}) == 30, 'thirty distinct nullifier records'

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
# The operations consume exactly these deposits; what is left, and what the pool paid out, is what the wallets withdraw.
assert (DEPOSITS[1][2], DEPOSITS[0][2]) == STEPS[0][2:] and (DEPOSITS[5][2], DEPOSITS[4][2]) == (oracle_rows[1][0] - oracle_rows[0][0], oracle_rows[1][1] - oracle_rows[0][1]) and DEPOSITS[6][2] == STEPS[3][2] and DEPOSITS[7][2] == STEPS[4][2]
WITHDRAWALS = [(0, DEPOSITS[3][2], DEPOSITS[2][2]), payout[5], (1, DEPOSITS[9][2], DEPOSITS[8][2]), payout[2], (1, payout[3][1], payout[4][2]), payout[6]]

# ----- this checker's script of the run -----
assert num(payloads[3][1057:1065]) == SPP_EXPIRY, 'the first field of the transact data is its expiry'
tampered = payloads[2][:201] + bytes([payloads[2][201] ^ 1]) + payloads[2][202:]
later = payloads[3][:1057] + (SPP_EXPIRY + 1).to_bytes(8, 'little') + payloads[3][1065:]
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
SCRIPT += staging('add_on_closed_pool') + ['add_on_closed_pool', 'add_on_closed_pool-cancel', 'close_position0_by_other_actor', 'close_position0', 'close_position1'] + [f'withdraw-{k}' for k in range(6)] + ['withdrawal_replay']
REFUSED.update({'add_on_closed_pool': (1, 7104), 'close_position0_by_other_actor': (1, 7127), 'withdrawal_replay': (1, 7043)})
assert len(SCRIPT) == len(set(SCRIPT)) == 115 and len(REFUSED) == 28 and set(REFUSED) < set(SCRIPT)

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
key_of.update({f'record-{i}-{j}': k for i, ks in enumerate(records) for j, k in enumerate(ks)}); key_of.update({f'wrecord-{i}-{j}': k for i, ks in enumerate(wrecords) for j, k in enumerate(ks)})
assert len(set(key_of.values())) == len(key_of) == 42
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
assert [s['label'] for s in steps] == SCRIPT and [s['number'] for s in steps] == list(range(1, 116)), 'the run is not the scripted sequence of transactions'
assert sorted(f.name for f in (e / 'snapshots').iterdir()) == sorted(['000-genesis.json', '999-final.json'] + [f'{s["number"]:03d}-{s["label"]}.{x}.json' for s in steps for x in ('before', 'after')])
final_list = json.loads((e / 'finalized.json').read_text()); assert len(final_list['transactions']) == 115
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
    assert said(t, 'GHOST_V46C_APPLICATION_PROOF_ACCEPTED') and said(t, 'GHOST_V46C_CPI_ENTER') and said(t, 'GHOST_V46C_CPI_RETURNED') and said(t, f'Program {b58(SPP)} success'), f'{t["tag"]}: program log'

# ----- one pass, in ledger order -----
open_stages = {}; queue = 0; pool_bytes = None; shares = [None, None]; deposit_slots = []; op_slots = []; summary = []; cost = [0, 0]; out = [[0, 0], [0, 0]]; closed = 0
for position, t in enumerate(log):
    label = t['label']; w = t['payer']; role = WALLET.index(w); m = re.fullmatch(r'(\w+?)-(begin|write(\d+)|cancel)', label) if not label.startswith(('deposit-', 'withdraw-')) else None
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
            assert len(t['ixs']) == 1 and t['slot'] < S and t['slot'] <= expiry and t['ixs'] == by[name]['ixs'] and not said(t, 'GHOST_V46C_'), f'{label}: before the window'
            continue
        assert S <= t['slot'] <= E and t['slot'] <= expiry, f'{label}: slot {t["slot"]} is outside the sealed window {S}..{E}'
        cpi(t, i, keys); assert said(t, f'GHOST_V46C_STATE_WRITTEN version={i + 1} supply={supply_after[i]}') and said(t, f'GHOST_V46C_RENT_REFUNDED {rent(4212)}'), f'{label}: program log'
        if label.endswith('_rollback'):
            # The whole operation ran, the second instruction failed, and nothing was kept (checked above: fee only).
            assert t['ixs'][1:] == [(APP, [], bytes([0]))] and log[position + 1]['label'] == name and log[position + 1]['ixs'] == t['ixs'][:1], f'{label}: rollback twin'
            continue
        assert len(t['ixs']) == 1 and open_stages.pop(sn)[0] == name and t['a'][sn] is None, f'{name}: the stage is closed by its execution'
        # Pool state: the sealed statement's successor, reached from its predecessor; the bytes Mollusk produced in V46C2.
        p = raw(t['a']['pool']); assert t['a']['pool']['owner'] == b58(APP) and t['a']['pool']['lamports'] == rent(344) and p == (c2 / f'{i}-{name}.pool.bin').read_bytes(), f'{name}: pool differs from V46C2'
        assert p == b'GDRPOOL1' + b''.join(st[:7]) + (i + 1).to_bytes(8, 'little') + supply_after[i].to_bytes(8, 'little') + st[8] + st[22] + st[23], f'{name}: pool state'
        if pool_bytes is None: assert i == 0 and t['b']['pool'] is None and num(st[13]) == num(st[11]) == 0 and st[20] == st[21] == bytes(32) and num(st[15]) == 4, 'bootstrap starts from no pool account and zero anchors'
        else: assert raw(t['b']['pool']) == pool_bytes and (num(pool_bytes[232:240]), pool_bytes[240:248], pool_bytes[248:280], pool_bytes[280:312], pool_bytes[312:344]) == (i, st[13][:8], st[7], st[20], st[21]), f'{name}: predecessor'
        pool_bytes = p; created = shares[role] is None; assert num(st[11]) == (shares[role] or 0) and num(st[13]) == (supply_after[i - 1] if i else 0), f'{name}: prior shares and supply'
        shares[role] = shares_after[i][role]
        for r_ in range(2):
            row = t['a'][f'position{r_}']
            if shares[r_] is None: assert row is None, f'{name}: position {r_} exists before its owner acted'
            else: assert raw(row) == b'GDRPOSN1' + pool + wallet[r_] + shares[r_].to_bytes(8, 'little') == (c2 / f'{i}-{name}.position{r_}.bin').read_bytes() and row['lamports'] == rent(80) and row['owner'] == b58(APP), f'{name}: position {r_}'
        for j in range(INPUTS[i]):
            queue += 1; x = t['a'][f'record-{i}-{j}']
            assert t['b'][f'record-{i}-{j}'] is None and x['owner'] == b58(SPP) and x['lamports'] == rent(11) and raw(x) == b'\x08' + queue.to_bytes(8, 'little') + bytes(2), f'{name}: nullifier record {j}'
        paid = t['fee'] + TREE_FEE + (rent(344) if i == 0 else 0) + (rent(80) if created else 0) - rent(4212); cost[role] += TREE_FEE + (rent(344) if i == 0 else 0)
        assert moved(t, w) == -paid and moved(t, 'tree') == TREE_FEE - INPUTS[i] * rent(11) and moved(t, 'sol_vault') == 0, f'{name}: lamports'
        only(t, w, 'pool', f'position{role}', 'tree', sn, *[f'record-{i}-{j}' for j in range(INPUTS[i])])
        ledger_tree = (c / f'ledger-state/tree.{i}-{name}.bin').read_bytes(); mollusk_tree = (c2 / f'{i}-{name}.tree.bin').read_bytes()
        assert sha(ledger_tree) == t['a']['tree']['sha256'] and ledger_tree[:120] + ledger_tree[128:] == mollusk_tree[:120] + mollusk_tree[128:] and num(ledger_tree[120:128]) == t['slot'], f'{name}: ledger tree differs from the Mollusk reference beyond the slot of its last append'
        op_slots.append(t['slot']); summary.append({'name': name, 'wallet': w, 'slot': t['slot'], 'window': [S, E], 'version': i + 1, 'share_supply': supply_after[i], 'compute_units': t['cu'], 'rollback_slot': log[position - 1]['slot'], 'refused_before_window_at_slot': by[f'{name}_before_window']['slot']})
    elif label in ('remove_tampered_proof', 'buy_expiry_changed'):
        i = NAMES.index(label.split('_')[0]); S, E = window(i); payload = STAGED[label][1]; assert payload != payloads[i] and len(payload) == len(payloads[i])
        executes(t, i, payload=payload); assert S <= t['slot'] <= E and len(t['ixs']) == 1 and shares[role] is not None, f'{label}: refused inside the window of the operation it imitates'
        if label == 'remove_tampered_proof': assert payload[257:] == payloads[i][257:] and not said(t, 'GHOST_V46C_APPLICATION_PROOF_ACCEPTED') and not said(t, b58(SPP)), 'a changed application proof is refused before the shielded pool is called'
        else: assert payload[:1057] == payloads[i][:1057] and said(t, 'GHOST_V46C_APPLICATION_PROOF_ACCEPTED') and said(t, 'GHOST_V46C_CPI_ENTER') and not said(t, 'GHOST_V46C_CPI_RETURNED') and failed(t, SPP, 7008), 'a changed expiry is refused by the shielded pool'
    elif label in ('add_without_actor_signature', 'add_extra_account', 'add_foreign_nullifier_record'):
        good = execute_keys(1); S, E = window(1); assert S <= t['slot'] <= E and len(t['ixs']) == 1 and t['ixs'][0][2] == by['add']['ixs'][0][2], f'{label}: the data of the real add, inside its window'
        if label == 'add_without_actor_signature': executes(t, 1, signers=set()); assert t['signers'] == [wallet[0]] and wallet[1] not in t['signers'] and not said(t, 'GHOST_V46C_'), 'the actor did not sign'
        elif label == 'add_extra_account': executes(t, 1, keys=good[:-1] + [key_of['sol_vault'], good[-1]], readonly={key_of['sol_vault']}); assert t['signers'] == [wallet[1]] and said(t, 'GHOST_V46C_APPLICATION_PROOF_ACCEPTED') and not said(t, 'GHOST_V46C_CPI_ENTER')
        else:
            foreign = t['ixs'][0][1][7][0]; assert foreign not in name_of, 'the foreign record address is none of ours'
            executes(t, 1, keys=good[:7] + [foreign] + good[8:]); assert t['signers'] == [wallet[1]] and said(t, 'GHOST_V46C_CPI_ENTER') and not said(t, 'GHOST_V46C_CPI_RETURNED') and failed(t, SPP, 7046), 'the shielded pool refuses a record address that is not the nullifier\'s'
    elif label == 'unknown_instruction_11': assert t['ixs'] == [(APP, [], bytes([11]))] and pool_bytes is not None
    elif label == 'bootstrap_by_wrong_actor':
        keys = [pool, positions[1], wallet[1], tree, SPP, SYSTEM, tree] + records[0] + [wallet[1], stage_of(1, payloads[0])]
        executes(t, 0, role=1, keys=keys); assert role == 1 and t['signers'] == [wallet[1]] and window(0)[0] <= t['slot'] <= window(0)[1] and not said(t, 'GHOST_V46C_'), 'the statement names the founder'
    elif label == 'replay_buy': executes(t, 3); assert t['ixs'] == by['buy']['ixs'] and by['buy']['slot'] < t['slot'] <= window(3)[1] and num(pool_bytes[232:240]) == 4 and not said(t, 'GHOST_V46C_'), 'the settled operation cannot run twice'
    elif label == 'founder_exit_stage_expired':
        # Complete and correct, but past the slot it was opened for: refused, cancelled, and staged again later.
        expiry = executes(t, 5); assert t['ixs'] == by['founder_exit']['ixs'] and expiry < t['slot'] < window(5)[0] and expiry == open_stages[name_of[stage_of(0, payloads[5])]][1] and not said(t, 'GHOST_V46C_'), 'the stage had expired'
        assert log[position + 1]['label'] == label + '-cancel' and SCRIPT.index('founder_exit-begin') > position, 'the expired stage is cancelled and the payload staged again'
    elif label in ('direct_spend_pool_unsigned', 'direct_spend_actor_as_owner'):
        # The instruction the program sends by CPI for trader_exit, sent to the shielded pool without the program.
        (prog, metas, data), = t['ixs']; inner_keys = execute_keys(6)[2:-1]; assert inner_keys[-1] == pool and inner_keys[0] == wallet[1]
        want_keys = inner_keys if label == 'direct_spend_pool_unsigned' else inner_keys[:-1] + [wallet[1]]
        assert prog == SPP and data == bytes([SPP_TRANSACT]) + spp_data[6] and [x[0] for x in metas] == want_keys and t['signers'] == [wallet[1]] and failed(t, SPP, REFUSED[label][1]) and not said(t, b58(APP)), f'{label}: refused by the shielded pool itself'
        assert by['founder_exit']['slot'] < t['slot'] < by['trader_exit']['slot'] and num(pool_bytes[232:240]) == 6, 'the reserve notes existed and were unspent'
    elif label == 'add_on_closed_pool': executes(t, 1); assert t['ixs'] == by['add']['ixs'] and num(pool_bytes[240:248]) == 0 and num(pool_bytes[232:240]) == 7 and not said(t, 'GHOST_V46C_'), 'a closed pool accepts nothing'
    elif label in ('close_position0_by_other_actor', 'close_position0', 'close_position1'):
        r_ = int(label[14]); (prog, metas, data), = t['ixs']; assert (prog, data) == (APP, bytes([12])) and [x[0] for x in metas] == [pool, wallet[role], positions[r_]] and t['signers'] == [wallet[role]] and num(pool_bytes[240:248]) == 0, f'{label}: instruction'
        flags(t, metas, {wallet[role]}, {pool})
        if label.endswith('other_actor'): assert role != r_, 'another wallet tries to close the position'
        else: assert role == r_ and shares[r_] == 0 and t['a'][f'position{r_}'] is None and moved(t, w) == rent(80) - t['fee'], f'{label}: rent returned to the owner'; only(t, w, f'position{r_}'); closed += 1
    elif label.startswith('withdraw-'):
        k = int(label[9:]); r_, base, lamports = WITHDRAWALS[k]; (prog, metas, data), = t['ixs']; row = wd[k]
        assert (int(row[1]), int(row[2]), int(row[3])) == (r_, base, lamports) == (role, base, lamports), f'{label}: the withdrawn amounts are not the oracle\'s'
        assert prog == SPP and data[0] == SPP_TRANSACT and t['signers'] == [wallet[role]] and not {APP, pool} & {x[0] for x in metas} and not said(t, b58(APP)) and closed == 2, f'{label}: the program is not involved'
        assert set(wrecords[k]) <= {x[0] for x in metas} and all(not sg or k_ == wallet[role] for k_, sg, _ in metas), f'{label}: accounts'
        assert moved(t, w) == lamports - TREE_FEE - t['fee'] and moved(t, 'sol_vault') == -lamports and tok(t['a'][w + '_token']) - tok(t['b'][w + '_token']) == base == tok(t['b']['spl_vault']) - tok(t['a']['spl_vault']), f'{label}: lamports and tokens moved'
        for j in range(2):
            x = t['a'][f'wrecord-{k}-{j}']; queue += 1
            assert t['b'][f'wrecord-{k}-{j}'] is None and x['owner'] == b58(SPP) and x['lamports'] == rent(11) and raw(x) == b'\x08' + queue.to_bytes(8, 'little') + bytes(2), f'{label}: nullifier record {j}'
        assert moved(t, 'tree') == TREE_FEE - 2 * rent(11), f'{label}: tree lamports'; only(t, w, w + '_token', 'sol_vault', 'spl_vault', 'tree', f'wrecord-{k}-0', f'wrecord-{k}-1')
        out[role][0] += base; out[role][1] += lamports; cost[role] += TREE_FEE
    elif label == 'withdrawal_replay': assert t['ixs'] == by['withdraw-0']['ixs'] and failed(t, SPP, 7043) and role == 0, 'the same withdrawal cannot settle twice'
    else: raise AssertionError(f'{label}: not in the script')
assert not open_stages and queue == 30 and closed == 2 and len(op_slots) == 7 and len(deposit_slots) == 10, 'stages, records, positions and operations at the end'
# Who refused: the shielded pool itself in five cases, the program in all others.
BY_SPP = ['add_foreign_nullifier_record', 'buy_expiry_changed', 'direct_spend_pool_unsigned', 'direct_spend_actor_as_owner', 'withdrawal_replay']
for label, (index, code) in REFUSED.items():
    assert failed(by[label], SPP, code) == (label in BY_SPP) and (label in BY_SPP[2:]) != failed(by[label], APP, code), f'{label}: the refusing program'
slots = deposit_slots + op_slots
assert slots == sorted(set(slots)) and deposit_slots[-1] < window(0)[0] and [t['slot'] for t in log] == sorted(t['slot'] for t in log), 'every tree append in its own slot, deposits before the first window'
assert (num(pool_bytes[232:240]), num(pool_bytes[240:248]), pool_bytes[280:344]) == (7, 0, bytes(64)) and raw(end['pool']) == pool_bytes, 'the pool is closed at version 7'
funded_tree = (c / 'ledger-state/tree.funded.bin').read_bytes(); ref = (fx / 'funded.tree.bin').read_bytes()
assert funded_tree[:120] + funded_tree[128:] == ref[:120] + ref[128:] and num(funded_tree[120:128]) == deposit_slots[-1] and sha(funded_tree) == by['deposit-9']['a']['tree']['sha256'], 'funded tree'
final_tree = (c / 'ledger-state/tree.final.bin').read_bytes(); ref = (c / 'reference/tree.final.bin').read_bytes()
assert final_tree[:120] + final_tree[128:] == ref[:120] + ref[128:] and num(final_tree[120:128]) == op_slots[-1] and sha(final_tree) == end['tree']['sha256'] and len(final_tree) == 40080, 'final tree'

# ----- what each wallet holds at the end, against the oracle -----
for role, w in enumerate(WALLET):
    assert tok(end[w + '_token']) == 15_000_000_000 + flow[role][0] == out[role][0], f'{w}: tokens against the oracle'
    assert out[role][1] == 20_000_000_000 + flow[role][1] and end[w]['lamports'] == 100_000_000_000 + flow[role][1] - fees[role] - cost[role], f'{w}: lamports against the oracle, fees and rent'
assert end['sol_vault']['lamports'] == rent(0) and tok(end['spl_vault']) == 0 and end['mint'] == genesis['mint'] and end['cpi_authority'] == genesis['cpi_authority'], 'custody is empty'
assert end['position0'] is None and end['position1'] is None and all(v is None for n, v in end.items() if n.startswith('stage-')) and sum(1 for n in end if 'record-' in n and end[n] is not None) == 30, 'positions and stages closed, thirty nullifier records'
total = lambda rows_: sum(v['lamports'] for v in rows_.values() if v is not None)
assert total(genesis) - total(end) == sum(fees) == final_list['total_fees'] == FEE * 115, 'lamports are conserved after signature fees'
assert end['tree']['lamports'] - genesis['tree']['lamports'] == 13 * TREE_FEE - 30 * rent(11) and end['pool']['lamports'] == rent(344), 'tree fees and record funding'

# ----- the ledger itself, and the Rust phases -----
ledger = json.loads((e / 'ledger.json').read_text()); v = json.loads((e / 'validator.json').read_text())
assert ledger['version']['solana-core'] == '4.3.2' and re.match(r'solana-test-validator 4\.3\.2(\s|$)', v['version_line']), 'the pinned validator version'
assert ledger['rent_sysvar']['first_field'] == 6960 and ledger['first_slot_seen'] <= min(100, deposit_slots[0]) and ledger['ticks_per_slot'] in (128, 256, 512, 1024), 'rent sysvar, first slot and slot length'
for name, path, address in (('spp_program', 'spp.so', SPP), ('token_program', 'token.so', TOKEN), ('amm_program', 'sbf/ghost_atomic_cpi_gate.so', APP)):
    h = sha((c / path).read_bytes()); x = ledger['programs'][name]
    assert x['elf_sha256'] == x['ledger_elf_sha256'] == h == sha((c / f'ledger-state/programs/{name}.elf').read_bytes()) and un58(x['address']) == address and x['loader'] == 'BPFLoaderUpgradeab1e11111111111111111111111', name
assert (e / 'prior-program.sha256').read_text().split() == [sha((c / 'sbf/ghost_atomic_cpi_gate.so').read_bytes()), 'sbf/ghost_atomic_cpi_gate.so'], 'the program is the ELF V46C2 sealed'
prep, fund, fin = [(e / f'{n}.txt').read_text() for n in ('prepare', 'funded', 'final')]
for text in (prep, fund, fin): assert text.count('test result: ok. 1 passed; 0 failed') == 1 and 'test result: FAILED' not in text, 'a Rust phase did not pass'
assert re.findall(r'^GHOST V46C3 MOLLUSK REPLAY MATCHED V46C2 (\w+) version=(\d)$', prep, re.M) == [(n, str(i + 1)) for i, n in enumerate(NAMES)], 'the Mollusk replay of the seven operations'
proven = re.findall(r'^GHOST V46C3 WITHDRAWAL PROVEN AND RUN UNDER MOLLUSK (\d) actor=(\d) base=(\d+) lamports=(\d+) leaves=(\d+),(\d+)$', prep, re.M)
assert [tuple(map(int, x[:4])) for x in proven] == [(k, *WITHDRAWALS[k]) for k in range(6)] and len({int(y) for x in proven for y in x[4:]}) == 12, 'the six withdrawals proven in the Rust phase'
auth = re.findall(r'^GHOST V46C3 LEDGER TREE AUTHENTICATED (\w+) leaves=(\d+) root_index=(\d+) queue_next=(\d+) root=([0-9a-f]{64}) ', fund + fin, re.M)
roots = [(fx / f'{n}.root.bin').read_bytes().hex() for n in NAMES]
assert auth[0][:4] == ('funded', '10', '10', '1') and [(a[0], int(a[2]), a[4]) for a in auth[1:]] == [(n, 11 + i, roots[i]) for i, n in enumerate(NAMES)] + [('final', 17, roots[6])], 'ledger trees authenticated against the sealed roots'
assert [int(a[3]) for a in auth[1:]] == [1 + sum(INPUTS[:i + 1]) for i in range(7)] + [31] and [int(a[1]) for a in auth[1:]] == [12, 14, 18, 21, 24, 28, 30, 30], 'leaves and nullifier queue'

status = {
    'release': 'BLOCKED', 'suite_revision': 'V46C3',
    'scope': 'the default-ring AMM lifecycle as signed transactions on a fresh local ledger of the pinned validator: ten deposits, seven operations by the V46C2 program, refusals, one rollback per operation, six wallet withdrawals; synthetic keys, seeded verifying key',
    'signed_local_lifecycle': 'PASSED_LOCAL_SEEDED_KEY', 'validator_version': ledger['version'], 'genesis_hash': ledger['genesis_hash'], 'ticks_per_slot': ledger['ticks_per_slot'],
    'signed_transactions': len(log), 'accepted': len(log) - len(REFUSED), 'refused_unchanged_except_fees': len(REFUSED), 'rollbacks_after_full_execution': 7, 'refused_before_window': 7, 'refused_by_shielded_pool': len(BY_SPP),
    'operations': summary, 'deposits': 10, 'wallet_withdrawals': 6, 'nullifier_records': 30,
    'final': {'pool_version': 7, 'share_supply': 0, 'custody_lamports': 0, 'custody_tokens': 0, 'founder_tokens': tok(end['founder_token']), 'trader_tokens': tok(end['trader_token']),
              'founder_lamports': end['founder']['lamports'], 'trader_lamports': end['trader']['lamports']},
    'oracle_final_balances': 'MATCHED', 'total_fees': sum(fees), 'finalized': True,
    'program_sha256': sha((c / 'sbf/ghost_atomic_cpi_gate.so').read_bytes()), 'compute_units_max': max(s['compute_units'] for s in summary),
    'proofs_verified_by': 'the two programs on the ledger; this checker verifies none',
    'production_reserve_availability': 'OPEN', 'independent_audit': 'NOT_PERFORMED', 'production_ceremony': 'NOT_PERFORMED'}
(e / 'gate-status.json').write_text(json.dumps(status, indent=2) + '\n')
print('GHOST V46C3 LEDGER RECONCILIATION MATCHED -- LOCAL CHECKER ONLY')
V46C3_CHECK_PY
(cd "$C" && sha256sum AUTHORIZATION.md IMPLEMENTATION.md LEDGER-RUN.md spp.so token.so driver.py check.py sbf/ghost_atomic_cpi_gate.so host/{Cargo.toml,Cargo.lock,tests/signed_lifecycle.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs} fixtures/* mollusk-v46c2/* evidence/prior-program.sha256 > evidence/sources.sha256)
for pin in '56c26f66d9e381099ffe797775fdbd899b31148a5eec71e37ea4aef49cab5305  host/tests/signed_lifecycle.rs' '0abcb691eba968c4c514e2df97f5253705e23d69fcbc43f5eb6855b490011fa3  driver.py' 'a31f5e199fb1de3e1ea952c668fdedc739ab9115e67b4fbc64f4cef19707a6b0  check.py'; do
  grep -Fxq "$pin" "$C/evidence/sources.sha256" || { echo "A source written by this script is not the one it pins (${pin##* }); the script file is damaged." >&2; exit 1; }
done
RUSTUP_DIR=$(realpath "${RUSTUP_HOME:-$HOME/.rustup}")
# Same build environment as the earlier gates, so their release build cache is reused; everything is offline.
local_run(){ env -i HOME="$W/home" CARGO_HOME="$W/cargo" RUSTUP_HOME="$RUSTUP_DIR" RUSTUP_TOOLCHAIN=1.98.1 PATH="$PATH" LANG=C.UTF-8 LC_ALL=C TERM=dumb CARGO_NET_OFFLINE=true ZOLANA_PROVER_URL=http://127.0.0.1:3001 NO_PROXY=127.0.0.1,localhost "$@"; }
local_run rustc --version | grep -E '^rustc 1\.98\.1([[:space:]]|$)'
# The complete log of each Rust phase, with the programs' own log lines, goes to evidence/<phase>.txt.
phase(){ (cd "$C/host" && local_run env CARGO_TARGET_DIR="$W/host/target" GHOST_V46C3_OUT="$C" GHOST_V46C3_PHASE="$1" cargo test --release --locked --offline --test signed_lifecycle signed_lifecycle -- --exact --nocapture --test-threads=1 </dev/null) 2>&1 | tee "$C/evidence/$1.txt" | grep --line-buffered -Ev '^\[[^]]*(DEBUG|TRACE) '; }
# Phase 1 (Mollusk, no ledger): rebuild the starting accounts, replay the ten deposits and the seven sealed operations
# through the sealed ELF -- they must reproduce the V46C2 snapshots byte for byte -- then prove six ordinary wallet
# withdrawals with the local prover and export every instruction the ledger run will sign.
phase prepare
grep -Eq '^GHOST V46C3 FIXTURES EXPORTED deposits=10 operations=7 withdrawals=6 genesis_accounts=9 founder_tokens=14945484726 trader_tokens=15054515274 custody_after=0$' "$C/evidence/prepare.txt"
py -u "$C/driver.py" "$C" accounts | tee "$C/evidence/driver.txt"
SPP_ID=ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW; TOKEN_ID=TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA; APP_ID=6LbMJnnoiZTu29m6Tbmaz9yGHYcuD2En9Eeqc2YL2KUr
grep -Fxq "PROGRAM spp_program $SPP_ID" "$C/evidence/driver.txt"; grep -Fxq "PROGRAM token_program $TOKEN_ID" "$C/evidence/driver.txt"; grep -Fxq "PROGRAM amm_program $APP_ID" "$C/evidence/driver.txt"
[[ $(find "$C/genesis/validator-accounts" -maxdepth 1 -type f -name '*.json' | wc -l) == 9 ]]
# Phase 2: a fresh ledger. The genesis mint is a keyless synthetic address, so the validator never reads a wallet
# file; its own identity keys are generated inside the ledger directory. Its built-in faucet is capped at zero.
# The three programs are loaded from the ELF files with no upgrade authority. The ledger starts at slot 64 with
# long slots: the sealed operations have fixed slot windows, and the gate reaches them by waiting.
read -r RPC_PORT FAUCET_PORT GOSSIP_PORT DYNAMIC_LO DYNAMIC_HI GENESIS_MINT < <(py - <<'V46C3_PORTS'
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
a='123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz';n=int.from_bytes(hashlib.sha256(b'ghost-v46c3-keyless-local-genesis-mint').digest(),'big');m=''
while n: n,d=divmod(n,58);m=a[d]+m
print(base,base+2,base+3,base+8,base+63,m)
V46C3_PORTS
)
[[ "$RPC_PORT" =~ ^[0-9]+$ && "$FAUCET_PORT" =~ ^[0-9]+$ && "$GOSSIP_PORT" =~ ^[0-9]+$ && "$DYNAMIC_LO" =~ ^[0-9]+$ && "$DYNAMIC_HI" =~ ^[0-9]+$ && -n "$GENESIS_MINT" ]]
printf 'GHOST V46C3 starting the pinned local validator; requests go to 127.0.0.1:%s only (ledger %s)\n' "$RPC_PORT" "$C/ledger"
printf 'GHOST V46C3 the ledger run takes about %s minutes: slots last %s.%s s (%s ticks), and it waits for seven fixed slot windows, 40 slots apart.\n' "$(( (376 * TICKS / 160 + 59) / 60 ))" "$(( TICKS / 160 ))" "$(( TICKS * 10 / 160 % 10 ))" "$TICKS"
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
# tree V46C1 sealed, before any sealed proof is sent.
py -u "$C/driver.py" "$C" fund | tee -a "$C/evidence/driver.txt"
phase funded
grep -Eq '^GHOST V46C3 LEDGER TREE AUTHENTICATED funded leaves=10 root_index=10 queue_next=1 ' "$C/evidence/funded.txt"
# Phase 4: the seven operations with their refusals and rolled-back twins, the closed pool, the six withdrawals,
# then finality. evidence/driver.txt has every line; the terminal omits the staging transactions.
py -u "$C/driver.py" "$C" lifecycle | tee -a "$C/evidence/driver.txt" | grep --line-buffered -Ev ' SIGNED ACCEPTED .*-(begin|write[0-9]+) slot='
py -u "$C/driver.py" "$C" withdraw | tee -a "$C/evidence/driver.txt"
py -u "$C/driver.py" "$C" finalize | tee -a "$C/evidence/driver.txt"
phase final
grep -Eq '^GHOST V46C3 LEDGER TREE AUTHENTICATED final leaves=30 root_index=17 queue_next=31 ' "$C/evidence/final.txt"
stop_validator
if [[ -s "$C/ledger/genesis.bin" ]]; then (cd "$C" && sha256sum ledger/genesis.bin > evidence/ledger-genesis.sha256); fi
LEDGER_SIZE=$(du -sh "$C/ledger" 2>/dev/null | cut -f1)
printf 'GHOST V46C3 local validator stopped; ledger at %s (%s, not part of the evidence manifest)\n' "$C/ledger" "$LEDGER_SIZE"
# Phase 5: separate reconciliation from the recorded evidence only, then reseal the baselines and the inputs.
py -u "$C/check.py" "$C" | tee "$C/evidence/postcheck.txt"
grep -Fxq 'GHOST V46C3 LEDGER RECONCILIATION MATCHED -- LOCAL CHECKER ONLY' "$C/evidence/postcheck.txt"
verify
cmp "$C/spp.so" "$P/spp.so"; cmp "$C/token.so" "$P/token.so"; cmp "$C/sbf/ghost_atomic_cpi_gate.so" "$R/sbf/ghost_atomic_cpi_gate.so"
diff -rq "$R/fixtures" "$C/fixtures"; diff -rq "$R/snapshots" "$C/mollusk-v46c2"
(cd "$C" && sha256sum -c evidence/sources.sha256 >/dev/null)
(cd "$C" && { sha256sum DO_NOT_DEPLOY.txt AUTHORIZATION.md IMPLEMENTATION.md LEDGER-RUN.md spp.so token.so driver.py check.py sbf/ghost_atomic_cpi_gate.so host/{Cargo.toml,Cargo.lock,tests/signed_lifecycle.rs} circuit/{Cargo.toml,Cargo.lock,rust-toolchain.toml,src/lib.rs}; find fixtures mollusk-v46c2 genesis reference ledger-state evidence -type f ! -name v46c3-results.sha256 -print0 | sort -z | xargs -0 sha256sum; } > evidence/v46c3-results.sha256 && sha256sum -c evidence/v46c3-results.sha256 >/dev/null)
# The block store is almost entirely empty ticks. After a pass it is removed unless asked for; a stopped run keeps everything.
if [[ "${GHOST_V46C3_KEEP_LEDGER:-0}" != 1 && -n "$C" && -d "$C/ledger/rocksdb" ]]; then
  rm -rf -- "$C/ledger/rocksdb"
  printf 'GHOST V46C3 removed the block store of the local ledger (most of %s); genesis, the validator log and its snapshots stay in %s. GHOST_V46C3_KEEP_LEDGER=1 keeps it.\n' "$LEDGER_SIZE" "$C/ledger"
fi
printf '\nGHOST V46C3 SIGNED DEFAULT RING LIFECYCLE PASSED -- LOCAL VALIDATOR ONLY, SEEDED TEST KEY.\nCandidate: %s\nEvidence: %s/evidence/v46c3-results.sha256\nRead %s/LEDGER-RUN.md: section 5 lists what this run does not show.\nProduction witness availability (V46D), the independent audit and the ceremony remain OPEN. Never deploy.\n' "$C" "$C" "$C"
