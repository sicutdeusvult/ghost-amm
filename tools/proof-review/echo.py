"""One disposable ECHO opening. Proofs and validator have separate private networks."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import runpy
import shutil
import socket
import stat
import subprocess
import sys
import tempfile
import zipfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import fresh as f
from fresh import checked, need, plain, read_exact

OPENING = '8ad5276f881a5952f6771bfb9cafb19b38d2e16b96a4ddeb10844fc3ef990921'
STATEMENT = '822117e327fda5005472365a22b894dff6aec9bf8aff25264a3db67267a29b03'
POOL = '1d9e89c90eace62ab44137ba93e0d672c57495403b86353eaf25818be950bcb4'
GHOST = 'a4f1387c6364806454d7d2c6eb2044e10693f0e4c4beafa50c830481f162beee'
SIZES = dict(host_data=1431, host_accounts=340, transfer=741, nullifiers=64, postroot=32, preroot=32)
MAX_HARNESS = 96 * 1024 * 1024


def install_harness(archive, sha256, target):
    """Accept only the one test ELF pinned independently of the artifact ZIP."""
    need(len(sha256) == 64 and all(c in '0123456789abcdef' for c in sha256),
         'Expected the lowercase executable SHA-256 from the reviewed CI job.')
    need(0 < plain(archive).stat().st_size <= MAX_HARNESS, 'Unexpected harness ZIP size.')
    try:
        with zipfile.ZipFile(archive) as source:
            entries = source.infolist()
            need(len(entries) == 1 and entries[0].orig_filename == 'fresh',
                 'Expected exactly one fresh executable in the original ZIP.')
            entry = entries[0]
            need(0 < entry.file_size <= MAX_HARNESS and not entry.flag_bits & 1
                 and stat.S_IFMT(entry.external_attr >> 16) in (0, stat.S_IFREG)
                 and entry.compress_type in (zipfile.ZIP_DEFLATED, zipfile.ZIP_STORED),
                 'Unsupported harness ZIP entry.')
            with source.open(entry) as stream:
                data = stream.read(MAX_HARNESS + 1)
            need(len(data) == entry.file_size and data.startswith(b'\x7fELF\x02\x01')
                 and data[18:20] == b'\x3e\x00', 'Expected a Linux x86-64 executable.')
    except zipfile.BadZipFile:
        raise SystemExit('Damaged harness ZIP.') from None
    need(hashlib.sha256(data).hexdigest() == sha256, 'ECHO executable digest mismatch.')
    with target.open('xb') as out:
        out.write(data)
    target.chmod(0o500)


def check_harness(binary):
    # Check runtime compatibility before staging either proving project.
    command = f.BASE + ['--ro-bind', binary, '/fresh', '--chdir', '/tmp', '--', '/fresh', '--list']
    f.run(command, f.ENV, b'echo_opening: test', 'Cannot run the pinned Linux x86-64 ECHO test in isolation.')


def prepare(root, stage):
    audit = f.prepare(root, HERE, stage)
    tests = stage / 'engine/host/tests'
    checked(HERE / 'opening.rs', OPENING, tests / 'opening.rs')
    with (tests / 'fresh.rs').open('ab') as out:
        out.write(b'\ninclude!("opening.rs");\n')
    shutil.copyfile(HERE / 'echo.py', stage / 'echo.py')
    return audit


def ledger_files(root, target, assets, binary, ghost):
    """Use only the public program images, Python modules, fixture and validator."""
    target.mkdir(mode=0o700)
    gate = runpy.run_path(str(root / 'tools/v68a_local.py'))
    shutil.copyfile(plain(binary), target / 'validator')
    need(gate['digest'](target / 'validator') == gate['AGAVE'], 'Wrong Agave image.')
    (target / 'validator').chmod(0o500)
    checked(assets / 'pool.so', POOL, target / 'pool.so')
    checked(ghost, GHOST, target / 'ghost.so')
    for name in ('echo.py', 'fresh.py'):
        shutil.copyfile(HERE / name, target / name)
    for name in ('tools/svm/fixtures/creation.json', 'deployments/mainnet/constants.json'):
        checked(root / name, f.SOURCES[name], target / name)
    for name in ('validator.py', 'rehearse.py', 'launch.py', 'opening.py'):
        shutil.copyfile(root / 'tools/svm' / name, target / 'tools/svm' / name)
    requirements = (root / 'tools/svm/requirements.txt').read_text().splitlines()
    need(len(requirements) == 3, 'Unexpected dependency set.')
    for row in requirements:
        package, pin = row.split(' --hash=sha256:')
        prefix = package.replace('==', '-').replace('typing-extensions', 'typing_extensions')
        wheel, = assets.glob(prefix + '-*.whl')
        copy = target / wheel.name
        checked(wheel, pin, copy)
        with zipfile.ZipFile(copy) as archive:
            archive.extractall(target / 'lib')
        copy.unlink()


def rust_opening(stage, tmp):
    work = tmp / 'echo'
    work.mkdir(mode=0o700)
    env = dict(f.ENV, GHOST_FIXTURE_CREATION=str(stage / 'tools/svm/fixtures/creation.json'),
               GHOST_FIXTURE_CONSTANTS=str(stage / 'deployments/mainnet/constants.json'),
               GHOST_SYNTHETIC_TMP=str(work))
    f.run([stage / 'fresh', '--ignored', '--test-threads=1', '--exact', 'echo_opening'],
          env, b'test result: ok. 1 passed', 'ECHO Rust opening failed.')
    expected = read_exact(work / '0/expected.le', 1056)
    need(hashlib.sha256(expected).hexdigest() == STATEMENT, 'Unrecognized opening statement.')
    print('ECHO statement, deposit commitments and recovered reserves matched.', flush=True)
    return expected


def prove(control):
    need({name for _, name in socket.if_nameindex()} == {'lo'} and not Path('/mnt/c').exists(),
         'Private loopback unavailable.')
    stage, tmp, out = Path('/stage'), Path('/tmp'), Path('/out')
    work = tmp / 'echo/0'
    if control:
        # CI has no operator projects. The validator must reject an empty application proof.
        warning = f.generate(rust_opening)
        expected = read_exact(work / 'expected.le', 1056)
        need(expected == read_exact(tmp / 'sdk_order_handoff/0/expected.le', 1056),
             'The two opening statements differ.')
        wire = bytes(256) + expected
    else:
        gate = runpy.run_path(str(stage / 'tools/v68a_local.py'))
        helper = runpy.run_path(str(stage / 'tools/prover_smoke.py'))
        audit = runpy.run_path(str(stage / 'spr/check.py'))
        with gate['active_prover'](stage / 'spr', audit, helper) as warning:
            expected = rust_opening(stage, tmp)
        print('Generating the V70 market proof for this opening.', flush=True)
        vk, wire = f.prove_one(f.xark(stage), stage / 'projects/market', work, 'm', expected)
        need(vk == read_exact(stage / 'deployments/mainnet/verifier/market.verifying_key.solana.bin', 2624),
             'Wrong GHOST verifier.')
    # The witness stays in private tmpfs. The next process never mounts the prover or projects.
    for name, size in SIZES.items():
        (out / name).write_bytes(read_exact(work / name, size))
    (out / 'wire').write_bytes(wire)
    (out / 'warning').write_bytes(b'1' if warning else b'0')


def verdict(report, control):
    rows = report['transactions']
    n = 14 if control else 15
    need(len(rows) == report['finalized'] == n and len({r['signature'] for r in rows}) == n,
         'Incomplete ECHO receipts.')
    need([r['code'] for r in rows if r['code'] is not None] == [7003, 1, 1, 7435],
         'Unexpected ECHO rejections.')
    rejected = rows[13]
    need(rejected['label'] == 'Reject empty ECHO proof' and rejected['code'] == 7435,
         'Missing opening rollback.')
    if not control:
        row = rows[-1]
        need(row['label'] == 'Open ECHO' and row['code'] is None and 100 <= row['slot'] <= 132
             and 0 < row['units'] <= 500_000, 'Missing finalized ECHO opening.')
    return dict(validator_executed=True, synthetic=True, finalized=n, empty_proof_rollback=True,
                market_version=0 if control else 1, opening_accepted=not control,
                fills_tested=False, release='BLOCKED')


def validate(control, startup_only=False):
    sys.path[:0] = ['/runtime/lib', '/runtime/tools/svm']
    import validator as v
    v.check_isolation()
    runtime = Path('/runtime')
    binary, ghost, pool = (runtime / name for name in ('validator', 'ghost.so', 'pool.so'))
    v.vm.load(binary, 256_000_000, v.VALIDATOR)
    images = [(v.vm.GHOST, v.vm.load(ghost, 94840, v.vm.GHOST_SHA)),
              (v.vm.POOL, v.vm.load(pool, *v.vm.POOL_PROFILES[v.PROFILE]))]
    work = Path('/work')
    need(work.is_dir() and not any(work.iterdir()) and not Path('/mnt/c').exists(),
         'Expected an empty private ledger directory.')
    try:
        if startup_only:
            result = v.scenario(binary, ghost, pool, images, ([], []), 'startup', work_root=work)
            print(json.dumps(result), flush=True)
            return
        handoff = Path('/handoff')
        warning = read_exact(handoff / 'warning', 1)
        need(warning in (b'0', b'1'), 'Missing prover warning status.')
        report = v.scenario(binary, ghost, pool, images, ([], []), 'creation',
                            opening=handoff, control_only=control, work_root=work)
    except v.vm.CheckFailed as exc:
        # Limit the error to the validator assertion or instruction error, never logs or proofs.
        sys.exit('ECHO check stopped. ' + str(exc).split('RPC ')[0][:160])
    result = verdict(report, control)
    result['gnark_version_warning'] = warning == b'1'
    print(json.dumps(result, indent=2))


def isolated(mounts, script, step, control):
    print('Isolated step', step, flush=True)
    command = f.BASE + mounts + ['--chdir', '/tmp', '--', '/usr/bin/python3', '-I', '-B', '-u', '-c',
                                f"import runpy;runpy.run_path('{script}')['{step}']({control!r})"]
    proc = subprocess.run(command, env=f.ENV, timeout=900, stdin=subprocess.DEVNULL)
    need(proc.returncode == 0, 'ECHO stopped during ' + step + '. Release remains blocked.')


def startup(control):
    validate(control, startup_only=True)


def ledger_step(runtime, control, handoff=None):
    # Only Agave's throwaway files need a Linux filesystem. Prover scratch stays on tmpfs.
    with tempfile.TemporaryDirectory(dir=runtime.parent, prefix='ledger-') as work:
        mounts = ['--ro-bind', runtime, '/runtime', '--bind', work, '/work']
        if handoff is not None:
            mounts += ['--ro-bind', handoff, '/handoff']
        isolated(mounts, '/runtime/echo.py', 'startup' if handoff is None else 'validate', control)


def execute(stage, runtime, control):
    handoff = stage.parent / 'handoff'
    handoff.mkdir(mode=0o700)
    proof = ['--ro-bind', stage, '/stage', '--bind', handoff, '/out']
    isolated(proof, '/stage/echo.py', 'prove', control)
    ledger_step(runtime, control, handoff)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--startup-only', action='store_true', help='Check Agave and both images without proving')
    parser.add_argument('--harness-zip', type=Path, help='Original ECHO Linux x86-64 artifact ZIP from reviewed CI')
    parser.add_argument('--harness-sha256', help='Pinned SHA-256 of fresh from that job, independent of the ZIP')
    for name in ('assets', 'v70', 'v62a', 'search'):
        parser.add_argument('--' + name, type=Path, required=name in ('assets', 'v62a'))
    args = parser.parse_args()
    if (args.harness_zip is None) != (args.harness_sha256 is None):
        parser.error('Supply --harness-zip and --harness-sha256 together')
    if args.startup_only and args.harness_zip is not None:
        parser.error('Startup-only does not run a Rust test')
    if not args.startup_only and not (args.v70 and args.search):
        parser.error('Full rehearsal requires --v70 and --search')
    need(os.geteuid() and os.access('/usr/bin/bwrap', os.X_OK), 'Use unprivileged Linux with Bubblewrap.')
    os.umask(0o077)
    root = Path.cwd()
    source, assets = plain(args.v62a, True), plain(args.assets, True)
    with tempfile.TemporaryDirectory(dir=Path.home(), prefix='ghost-echo-') as name:
        session = Path(name)
        stage, runtime = session / 'stage', session / 'runtime'
        print('Checking Agave and both public program images before proving.', flush=True)
        gate = runpy.run_path(str(root / 'tools/v68a_local.py'))
        ledger_files(root, runtime, assets, gate['validator_path'](source, None), assets / 'ghost.so')
        ledger_step(runtime, False)
        if args.startup_only:
            return
        bundle, search = plain(args.v70, True), plain(args.search, True)
        need(search != Path('/'), 'Choose the directory with the public SPR files.')
        audit = prepare(root, stage)
        if args.harness_zip is not None:
            install_harness(args.harness_zip, args.harness_sha256, stage / 'fresh')
            check_harness(stage / 'fresh')
            print('Pinned ECHO test executable verified in isolation. Skipping Cargo.', flush=True)
        checked(bundle / 'engine/sbf/ghost_atomic_cpi_gate.so', GHOST)
        f.projects(root, stage, bundle, audit)
        checked(source / 'tools/xark', f.XARK, stage / 'xark')
        (stage / 'xark').chmod(0o500)
        if args.harness_zip is None:
            print('Building ECHO test offline.', flush=True)
            f.compile_host(stage, source.parent / 'cargo/registry', session / 'build')
        f.stage_spr(stage, search)
        execute(stage, runtime, False)


if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError, KeyError) as exc:
        sys.exit('ECHO stopped. ' + type(exc).__name__)
