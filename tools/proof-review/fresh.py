#!/usr/bin/env python3
"""Fresh synthetic GHOST + SPR proofs, offline. No production service or ledger."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import runpy
import shutil
import socket
import subprocess
import sys
import tempfile
import time

# Only this allowlist enters the build. No bin target, operator code or Cargo config.
SOURCES = {
    'engine/host/Cargo.lock': 'eab76246f505ac16c066d88249376bb12bfd47c3cb7e43849c4b265177c7581a',
    'engine/host/Cargo.toml': '44b169d383a22162a09ea15102b4d27bd9052ef9fb70c8cc9aa347e1cf6bd042',
    'engine/host/src/core.rs': 'b6aefb4f261b0aced8b7db214c7d779c17b0373587f389356ddcd1cc92dc91aa',
    'engine/host/tests/support/pool.rs': 'f05c96ffe073f83df16f0b2173d8b171e4c3a1f456d856affb1bb9f26dd4b17a',
    'engine/host/tests/sdk_proofs.rs': 'db119d70a51b5c98badf5cd557731d00fe4e3867080d6a3f157028ff3b571c49',
    'engine/circuit/src/lib.rs': '7b827651ccf83ff26f1679e49bbb3c34fff21c88553091971eb9626ecc20a006',
    'engine/refund/src/lib.rs': '7d6b83eb5b197d3123e0d7b4255f4febf52ca590848024a9843415aac2e053e3',
    'tools/svm/handoff.rs': 'c94aa3b3c1718af02a8ec28dcded997bc521b0067ea02d93797be11d33cd87d7',
    'tools/svm/fixtures/agave/orders.json': '8147f77bf00d3d3e41c1356095e31804e64344318cc3283e2f15800cc2fdd342',
    'tools/svm/fixtures/agave/roots.json': 'bb3dbda09c7229ca19bd0fbeec72c756f978b043c9d3d2fbbe9653a6ae866774',
    'tools/svm/fixtures/agave/proofs.bin': 'a8d5e71b863934fb6a09f05fe93d0ccfa372237db3f4758d29608193bb4856fe',
    'tools/svm/fixtures/creation.json': '35cf806e96982b06f5467ae85a62483111432b0a78fd646806bbe6396f32f900',
    'deployments/mainnet/constants.json': '7afdf5c220d2adb265a4429b775425674c1859dd2e5ee6d19c518f7e61e11315',
    'tools/settlement_inputs.py': 'f278576486078d05329f5396fdd4d195150a0326949c0873904dfe4a35ff680d',
    'tools/rebuild_mainnet.py': '5522068796c25fedc530c01cdf3021178da4b5e532472fea8b718abbeb798e95',
}
for folder in ('circuit', 'refund'):
    SOURCES[f'engine/{folder}/Cargo.toml'] = 'cedfe9c383e4e325752b5d1aa51af3459ff387311e32fbc9e29aebd3746ca70d'
    SOURCES[f'engine/{folder}/Cargo.lock'] = '471861156a3e58e272844394ceffdaa0adcf6cd47e64ee4857653d98abe684f6'

HELPERS = {
    'fresh.rs': '33b4b07887ea37c210e27c3e9d3befdf4ea03ba9c1bbb27b430aca8eb9a02e82',
    'prover_smoke.py': '9c434c8e11df56eb466d791ca2c274e4b4c47bcf5f635143372d681f316b84b6',
    'v68a_local.py': '681335297e78271b0614f32d84580da0a945eeda5fc7f3c579093b3f76fdf6e7',
    'check_release_inputs.py': 'a6cf5c14aec91837b4517c0aadc6fc8ee75be62353c7a7b6567e36debf659a58',
}
WIRE = 'fbe887664f4bc27173b9ab2e77f2acd8124545c66cdcd8c36fe831bc6265da0a'
XARK = '601877774fddc659c403e90fdce3c9d95e793bda41576d64a5df2e8c559751e5'
CIRCUITS = {
    'market': ('circuit', '6cbe75bc33bf86e1c024e0c91c1e29882066643c9874ff2668b1743c3ce0dc66',
               '1c6652b60b7518c6914c503cdd23c716cb2e41607ad86e52ed8d5d3800622040'),
    'refund': ('refund', 'd2ad615add9e846342c4573ac1bd41fe55b5fc0079780ccc53e42536f86ac55c',
               '98380dfd273a683f0d68d53c4912c663d889f8c9270ac479af6d3d49ad379494'),
}
SUITES = {'sdk_order_handoff': ('mrrmm', 5), 'synthetic_pool': ('mmmmmr', 8)}
TOOLS = '1.98.1-x86_64-unknown-linux-gnu'
BASE = ['/usr/bin/bwrap', '--unshare-all', '--die-with-parent', '--new-session']
for path in ('/usr', '/bin', '/lib', '/lib64'):
    BASE += ['--ro-bind', path, path]
BASE += ['--dev', '/dev', '--proc', '/proc', '--tmpfs', '/tmp', '--ro-bind-try', '/etc/alternatives', '/etc/alternatives']
ENV = dict(PATH='/usr/bin:/bin', HOME='/tmp', LANG='C.UTF-8', RUST_MIN_STACK='16777216',
           GOMAXPROCS='2', RAYON_NUM_THREADS='2')


def need(condition, reason):
    if not condition:
        raise SystemExit(reason)


def plain(p, directory=False):
    need(p.is_absolute() and p.resolve() == p and (p.is_dir() if directory else p.is_file()),
         'Missing or linked input.')
    return p


def checked(src, pin, dest=None):
    need(plain(src).stat().st_size <= 16_000_000, 'Unexpected file size.')
    data = src.read_bytes()
    need(hashlib.sha256(data).hexdigest() == pin, 'Input digest mismatch.')
    if dest is not None:
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(data)


def prepare(root, helpers, stage):
    for name, pin in SOURCES.items():
        checked(root / name, pin, stage / name)
    checked(root / 'tools/proof-review/wire.mjs', WIRE)
    for name, pin in HELPERS.items():
        source = helpers / name
        if not source.exists():
            source = root / 'tools' / name
        checked(source, pin, stage / 'tools' / name)
    host = stage / 'engine/host'
    for name in ('fresh.rs', 'handoff.rs'):
        source = stage / 'tools' / ('svm' if name == 'handoff.rs' else '') / name
        shutil.copyfile(source, host / 'tests' / name)
    sys.path.insert(0, str(stage / 'tools'))
    try:
        audit = runpy.run_path(str(stage / 'tools/check_release_inputs.py'))
    finally:
        sys.path.pop(0)
    return audit


def projects(root, stage, bundle, audit):
    need(audit['digest'](bundle / 'engine/sbf/ghost_atomic_cpi_gate.so') == audit['BINARY'],
         'Release program mismatch.')
    record = stage / 'circuits.sha256'
    record.write_text(''.join(f'{pin}  {folder}/{audit["BUILD"]}/circuit.xbc\n'
                              for folder, pin, _ in CIRCUITS.values()))
    for name, (folder, pin, schema) in CIRCUITS.items():
        key = f'deployments/mainnet/verifier/{name}.verifying_key.solana.bin'
        checked(root / key, audit['KEYS'][name][2], stage / key)
        audit['check_project'](bundle, record, name)
        audit['check_export'](bundle, name)
        project = bundle / folder / audit['BUILD']
        dest = stage / 'projects' / name
        checked(project / 'circuit.xbc', pin, dest / 'circuit.xbc')
        checked(project / 'schema.json', schema, dest / 'schema.json')
        for src, dst in [('proving_key.bin', 'pk.bin'), ('verifying_key.bin', 'vk.bin'),
                         ('metadata.json', 'metadata.json')]:
            checked(project / dst, audit['digest'](bundle / 'keys' / name / src), dest / dst)


def cargo_progress(log, build, packages, started):
    """Only report lockfile names and fixed markers, never raw compiler text or paths."""
    fd = log.fileno()
    tail = os.pread(fd, 65536, max(0, os.fstat(fd).st_size - 65536))
    crates = re.findall(rb'(?m)^[ \t]*Compiling ([A-Za-z0-9_-]+) v[0-9]', tail)
    last = next((name.decode('ascii') for name in reversed(crates) if name in packages), None)
    data = tail.lower()
    markers = {
        'lock_wait': rb'waiting for file lock|blocking waiting for',
        'disk_full': rb'no space left|disk quota exceeded',
        'memory': rb'cannot allocate memory|out of memory|memory allocation [0-9]+ bytes failed',
        'panic': rb'panicked|internal compiler error',
        'stack': rb'stack overflow|overflowed its stack',
        'killed': rb'sigkill|signal: 9\b',
        'segfault': rb'sigsegv|segmentation fault',
        'access': rb'permission denied|read-only file system|operation not permitted',
        'offline_dependency': rb'no matching package|failed to download|failed to get .* as a dependency',
    }
    errors = {int(n) for n in re.findall(rb'\bos error ([0-9]{1,4})\b', data)}
    return dict(elapsed_seconds=int(time.monotonic() - started), last_started_crate=last,
                metadata_files=sum(1 for _ in (build / 'target/release/deps').glob('*.rmeta')),
                os_errors=sorted(errors)[:8],
                log_markers=[label for label, pattern in markers.items() if re.search(pattern, data)])


def compile_host(stage, registry, build, *, worker_control=False):
    source = stage / 'engine/host/src/core.rs'
    raw = source.read_bytes()
    marker = b'const RING:[u8;32]=[84;32];'
    need(raw.count(marker) == 1, 'Host template changed.')
    constants = json.loads((stage / 'deployments/mainnet/constants.json').read_bytes())
    ring = ','.join(map(str, bytes.fromhex(constants['id'])))
    source.write_bytes(raw.replace(marker, f'const RING:[u8;32]=[{ring}];'.encode()))
    rust = plain(Path.home() / '.rustup/toolchains' / TOOLS, True)
    for binary in ('rustc', 'cargo'):
        version = run(BASE + ['--ro-bind', rust, '/rust', '--', '/rust/bin/' + binary, '--version'],
                      ENV, (binary + ' 1.98.1 ').encode(), 'Expected Rust 1.98.1.')
        need(version.startswith((binary + ' 1.98.1 ').encode()), 'Unexpected Rust version.')
    (build / 'cargo/registry').mkdir(parents=True, exist_ok=worker_control)
    mounts = ['--ro-bind', rust, '/rust', '--ro-bind', stage / 'engine', '/engine',
              '--bind', build, '/build']
    for name in ('index', 'cache'):
        mounts += ['--ro-bind', plain(registry / name, True), '/build/cargo/registry/' + name]
    env = dict(ENV, PATH='/rust/bin:/usr/bin:/bin', CARGO_HOME='/build/cargo',
               CARGO_TARGET_DIR='/build/target', CARGO_NET_OFFLINE='true', CARGO_INCREMENTAL='0',
               CARGO_PROFILE_RELEASE_OPT_LEVEL='0', CARGO_PROFILE_RELEASE_DEBUG='0',
               CARGO_PROFILE_RELEASE_STRIP='debuginfo')
    targets = ('worker_fixture',) if worker_control else ('fresh', 'sdk_proofs')
    cmd = BASE + mounts + ['--chdir', '/engine/host', '--', 'cargo', 'test', '--frozen',
                           '--release', '--no-run', '--jobs', '2']
    for name in targets:
        cmd += ['--test', name]
    lock = (stage / 'engine/host/Cargo.lock').read_bytes()
    packages = set(re.findall(rb'(?m)^name = "([A-Za-z0-9_-]+)"$', lock))
    started = time.monotonic()
    with tempfile.TemporaryFile(dir=build.parent) as log, subprocess.Popen(
            cmd, stdin=subprocess.DEVNULL, env=env, stdout=subprocess.DEVNULL, stderr=log) as proc:
        try:
            for attempt in range(120):
                try:
                    code = proc.wait(timeout=30)
                    if code:
                        if worker_control:
                            # This target contains only public, digest-checked test sources.
                            tail = os.pread(log.fileno(), 24576, max(0, os.fstat(log.fileno()).st_size - 24576))
                            for line in tail.decode('utf-8', 'replace').splitlines():
                                if re.match(r'^error(\[E[0-9]+\])?:|^\s*--> tests/worker_', line):
                                    print(line[:200], flush=True)
                        print(json.dumps(dict(cargo_progress(log, build, packages, started),
                                              build_exit=code)), flush=True)
                        raise SystemExit('Offline build failed.')
                    break
                except subprocess.TimeoutExpired:
                    print(json.dumps(dict(cargo_progress(log, build, packages, started),
                                          build_timeout=attempt == 119)), flush=True)
            else:
                raise SystemExit('Build timed out.')
        finally:
            if proc.poll() is None:
                proc.kill()
    for name in targets:
        matches = [p for p in (build / 'target/release/deps').glob(name + '-*')
                   if p.is_file() and os.access(p, os.X_OK)]
        need(len(matches) == 1, 'Missing test executable.')
        shutil.copyfile(plain(matches[0]), stage / name)
        (stage / name).chmod(0o500)
    if worker_control:
        # Cargo builds the package binary alongside its integration tests.
        shutil.copyfile(plain(build / 'target/release/ghost-service'), stage / 'ghost-service')
        (stage / 'ghost-service').chmod(0o500)


# Ordered Rust public statements from separate deterministic synthetic runs.
# The randomness that blinds a newly generated proof is never fixed.
STATEMENTS = {
    'sdk_order_handoff': '30eb9987756ac67b7b098561c5eb27d1a0216265153e34a3bd5a88708c597048',
    'synthetic_pool': 'c3051b839183da5120e847f8a913fd21c97a07f3a8936005222a5b06e0eaba17',
}


def run(cmd, env, marker, reason):
    proc = subprocess.run(cmd, env=env, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                          stderr=subprocess.STDOUT, timeout=600)
    need(proc.returncode == 0 and marker in proc.stdout, reason)
    return proc.stdout


def read_exact(file, size):
    need(plain(file).stat().st_size == size, 'Unexpected proof file size.')
    data = file.read_bytes()
    need(len(data) == size, 'Truncated proof file.')
    return data


def rust_tests(stage, tmp):
    fixtures = stage / 'tools/svm/fixtures'
    env = dict(ENV, GHOST_FIXTURE_PATH=str(fixtures / 'agave'),
               GHOST_TEST_SDK_PROOFS=str(fixtures / 'agave/proofs.bin'),
               GHOST_FIXTURE_CREATION=str(fixtures / 'creation.json'),
               GHOST_FIXTURE_CONSTANTS=str(stage / 'deployments/mainnet/constants.json'),
               GHOST_PROVE_HANDOFF='1')
    for test in ('client_proof_bundle', *SUITES):
        binary = stage / ('sdk_proofs' if test == 'client_proof_bundle' else 'fresh')
        folder = tmp / test
        folder.mkdir(mode=0o700)
        env['GHOST_SYNTHETIC_TMP'] = str(folder)
        log = run([binary, '--ignored', '--test-threads=1', '--exact', test, '--nocapture'],
                  env, b'test result: ok. 1 passed', 'Synthetic test failed: ' + test)
        if test in SUITES:
            need(log.count(b'verified and both negative checks passed') == SUITES[test][1],
                 'Unexpected SPR proof count.')
        else:
            need(log.count(b'proof verified, modified statement and proof rejected') == 3,
                 'Unexpected client proof count.')
        print(test + ' passed.', flush=True)


def statements(tmp, suite):
    order, _ = SUITES[suite]
    folder = tmp / suite
    need(set(p.name for p in folder.iterdir()) == {str(i) for i in range(len(order))},
         'Wrong number of synthetic statements.')
    values = [read_exact(folder / str(i) / 'expected.le', 1056 if code == 'm' else 192)
              for i, code in enumerate(order)]
    need(hashlib.sha256(b''.join(values)).hexdigest() == STATEMENTS[suite],
         'Synthetic statement digest mismatch.')
    return values


def xark(stage):
    tool = stage / 'xark'
    version = run([tool, '--version'], ENV, b'xark 0.3.1 (28ae048f25f6)', 'Xark revision mismatch.')
    need(version.strip() == b'xark 0.3.1 (28ae048f25f6)', 'Xark version mismatch.')
    return tool


def prove_one(tool, project, work, code, expected):
    inputs = work / 'synthetic.json'
    proof = work / 'proof'
    export = work / 'export'
    need(not proof.exists() and not export.exists(), 'Proof destination already exists.')
    try:
        run([tool, 'prove', project, '--proving-key', project / 'pk.bin',
             '--inputs', plain(inputs), '--out', proof], ENV, b'', 'Xark proving failed.')
    finally:
        inputs.unlink(missing_ok=True)
    statement = read_exact(proof / 'public_inputs.bin', len(expected) + 8)
    need(statement == (len(expected) // 32).to_bytes(8, 'little') + expected,
         'Proved inputs differ from the Rust statement.')
    common = [project, '--verifying-key', project / 'vk.bin', '--proof', proof / 'proof.bin',
              '--public-inputs', proof / 'public_inputs.bin']
    run([tool, 'verify', *common], ENV, b'Proof verified', 'Xark verification failed.')
    run([tool, 'export', *common, '--out', export, '--crate-name', 'ghost-test-verifier'],
        ENV, b'', 'Xark export failed.')
    vk = read_exact(export / 'verifying_key.solana.bin', 2624 if code == 'm' else 896)
    wire = read_exact(export / 'instruction_data.bin', len(expected) + 256)
    need(wire[256:] == expected, 'Export does not match the Rust statement.')
    return vk, wire


def prove(stage, tmp, output):
    tool = xark(stage)
    for suite, (order, _) in SUITES.items():
        folder = tmp / suite
        for i, (code, expected) in enumerate(zip(order, statements(tmp, suite))):
            name = 'market' if code == 'm' else 'refund'
            project = stage / 'projects' / name
            work = folder / str(i)
            print(f'{suite} {i+1}/{len(order)} proving {name}', flush=True)
            vk, wire = prove_one(tool, project, work, code, expected)
            # Only these fixed public fields leave tmpfs, never an input witness.
            dest = output / f'{suite}-{i}'
            dest.mkdir()
            for filename, data in [('wire', wire), ('expected', expected), ('vk', vk)]:
                (dest / filename).write_bytes(data)


def generate(extra=None):
    need({name for _, name in socket.if_nameindex()} == {'lo'} and not Path('/mnt/c').exists(),
         'Private loopback unavailable.')
    stage, tmp = Path('/stage'), Path('/tmp')
    gate = runpy.run_path(str(stage / 'tools/v68a_local.py'))
    helper = runpy.run_path(str(stage / 'tools/prover_smoke.py'))
    audit = runpy.run_path(str(stage / 'spr/check.py'))
    with gate['active_prover'](stage / 'spr', audit, helper) as warning:
        rust_tests(stage, tmp)
        if extra:
            extra(stage, tmp)
    for suite in SUITES:
        statements(tmp, suite)
    return warning


def inside():
    warning = generate()
    prove(Path('/stage'), Path('/tmp'), Path('/out'))
    Path('/out/warning').write_bytes(b'1' if warning else b'0')


def stage_spr(stage, search):
    helper = runpy.run_path(str(stage / 'tools/prover_smoke.py'))
    (stage / 'spr').mkdir()
    helper['stage'](search, stage / 'spr')
    shutil.copyfile(__file__, stage / 'fresh.py')


def execute(stage, output, search):
    stage_spr(stage, search)
    cmd = BASE + ['--ro-bind', stage, '/stage', '--bind', output, '/out', '--chdir', '/tmp',
                  '--', '/usr/bin/python3', '-I', '-B', '-u', '-c',
                  "import runpy;runpy.run_path('/stage/fresh.py')['inside']()"]
    proc = subprocess.run(cmd, env=ENV, timeout=2400, stdin=subprocess.DEVNULL)
    need(proc.returncode == 0, 'Isolated proof test did not complete.')


VERIFY = """
import {loadKey, verifyWire} from './tools/proof-review/wire.mjs';
import {readFileSync} from 'node:fs';
const rows = JSON.parse(readFileSync(0, 'utf8'));
function reject(key, wire, inputs) {
  try { verifyWire(key, wire, inputs); }
  catch(e) { if (e.message === 'pairing mismatch') return; throw e; }
  throw Error('Negative control accepted');
}
for (const row of rows) {
  const [name, raw, expected, vk] = row;
  const wire = Buffer.from(raw, 'hex');
  const inputs = Buffer.from(expected, 'hex');
  const key = loadKey('release',name);
  if (!key.vk.equals(Buffer.from(vk,'hex'))) throw Error('Wrong verification key');
  verifyWire(key, wire, inputs);
  reject(loadKey('seeded',name), wire, inputs);
  const index = name === 'market' ? 19 : 4;
  const at = 256 + 32 * index;
  const changed = Buffer.from(wire);
  changed.fill(0,at,at+32);
  if (changed.equals(wire)) changed[at] = 1;
  reject(key,changed,changed.subarray(256));
}
console.log(rows.length);
"""


def verify_exports(output):
    rows = []
    for suite, (order, _) in SUITES.items():
        values = []
        for i, code in enumerate(order):
            dest = output / f'{suite}-{i}'
            size = 1056 if code == 'm' else 192
            expected = read_exact(dest / 'expected', size)
            values.append(expected)
            wire = read_exact(dest / 'wire', 256 + size)
            vk = read_exact(dest / 'vk', 2624 if code == 'm' else 896)
            rows.append(['market' if code == 'm' else 'refund', wire.hex(), expected.hex(), vk.hex()])
        need(hashlib.sha256(b''.join(values)).hexdigest() == STATEMENTS[suite],
             'Public statement digest mismatch.')
    checked(Path.cwd() / 'tools/proof-review/wire.mjs', WIRE)
    node = shutil.which('node')
    need(node and len(rows) == 11, 'Node or expected exports missing.')
    proc = subprocess.run([node, '--input-type=module', '-e', VERIFY], env=ENV, timeout=120,
                          input=json.dumps(rows).encode(), stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    need(proc.returncode == 0 and proc.stdout.strip() == b'11',
         'Independent verification or negative control failed.')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--v70', required=True, type=Path)
    parser.add_argument('--v62a', required=True, type=Path)
    parser.add_argument('--search', required=True, type=Path)
    args = parser.parse_args()
    need(os.geteuid() and os.access('/usr/bin/bwrap', os.X_OK) and shutil.which('node'),
         'Need a normal Linux user, Bubblewrap and Node.')
    bundle = plain(args.v70, True)
    source = plain(args.v62a, True)
    search = plain(args.search, True)
    need(search != Path('/'), 'Choose the directory with the public SPR files.')
    os.umask(0o077)
    root = Path.cwd()
    with tempfile.TemporaryDirectory(dir=Path.home(), prefix='ghost-fresh-') as name:
        session = Path(name)
        stage, output, build = session / 'stage', session / 'out', session / 'build'
        output.mkdir()
        print('Checking host sources, release keys and circuits.', flush=True)
        audit = prepare(root, Path(__file__).resolve().parent, stage)
        projects(root, stage, bundle, audit)
        checked(source / 'tools/xark', XARK, stage / 'xark')
        (stage / 'xark').chmod(0o500)
        print('Compiling the isolated Rust tests offline.', flush=True)
        compile_host(stage, source.parent / 'cargo/registry', build)
        execute(stage, output, search)
        print('Checking the release keys and negative controls independently.', flush=True)
        verify_exports(output)
        warning = read_exact(output / 'warning', 1)
        need(warning in (b'0', b'1'), 'Missing version check.')
    print(json.dumps(dict(fresh_application_proofs=11, market=8, refund=3,
                          fresh_spr_proofs=13, archived_client_proofs=3, seeded_key_rejections=11,
                          changed_hash_rejections=11, synthetic_statements_matched=True,
                          gnark_version_warning=warning == b'1', validator_executed=False,
                          release='BLOCKED'), indent=2))


if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError, KeyError) as exc:
        sys.exit('Proof check stopped: ' + type(exc).__name__)
