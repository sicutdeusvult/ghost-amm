"""One disposable ECHO opening, buy, sell and refund. All funds are synthetic."""
import argparse
import hashlib
import io
import json
import os
from pathlib import Path
import re
import runpy
import shutil
import socket
import stat
import subprocess
import sys
import tempfile
import zipfile
import zlib

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import fresh as f
from fresh import checked, need, plain, read_exact

OPENING = '2e838f04ec70155a5a9f52626e21fde1235592aa8556ce68d763c4d5efc556df'
STATEMENT = '822117e327fda5005472365a22b894dff6aec9bf8aff25264a3db67267a29b03'
# Keep the historical proofs and their verifier together. Only the startup
# check can consume a v1.1 image here. Order tests live in tools/svm.
ARCHIVED = 'mainnet-482586541'
ROTATED = 'mainnet-484623741'
POOL = '1d9e89c90eace62ab44137ba93e0d672c57495403b86353eaf25818be950bcb4'
POOLS = {ARCHIVED: POOL, ROTATED: 'a66756a1d13af2707d76ad017fec67b9ef2e3ee0f31be3d2485e8acaff2a7f3b'}
GHOST = 'a4f1387c6364806454d7d2c6eb2044e10693f0e4c4beafa50c830481f162beee'
SIZES = dict(host_data=1431, host_accounts=340, transfer=741, nullifiers=64, postroot=32, preroot=32)
MAX_HARNESS = 96 * 1024 * 1024
WHEEL_PACKAGES = ('solders', 'jsonalias', 'typing_extensions')
# Sorted, relative sha256sum lines for the 57 files in tools/svm/requirements.txt.
WHEEL_TREE = '65b23197483ea797a5138358bc1c496c3414c0466a496b6287ea475ea2b26cf4'
WHEEL_LIMIT = 48 * 1024 * 1024
CASES = ('opening', 'buy', 'sell', 'refund')
TRADE_FILES = ('order_accounts', 'order_data', 'order_root', 'host_accounts', 'host_data', 'postroot')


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


def archive_bytes(path, limit, label):
    """Bound the read and keep one snapshot for the entire ZIP operation."""
    size = plain(path).stat().st_size
    need(0 < size <= limit, label + ' archive size out of range.')
    with path.open('rb') as source:
        data = source.read(size + 1)
    need(len(data) == size, label + ' archive size changed.')
    return data


def install_wheels(root, assets, lib):
    """Verify compressed bytes, then check every installed byte before import."""
    requirements = (root / 'tools/svm/requirements.txt').read_text().splitlines()
    need(len(requirements) == len(WHEEL_PACKAGES), 'Unexpected dependency set.')
    lib.mkdir(mode=0o700)
    sizes = {}
    budget = WHEEL_LIMIT
    for row, name in zip(requirements, WHEEL_PACKAGES, strict=True):
        prefix, pin = row.split(' --hash=sha256:')
        prefix = prefix.replace('==', '-').replace('typing-extensions', 'typing_extensions')
        need(re.fullmatch(name + r'-[0-9.]+', prefix), 'Unexpected dependency name.')
        label = 'Validator wheel ' + name
        print('Checking ' + label.lower() + '.', file=sys.stderr, flush=True)
        wheels = list(assets.glob(prefix + '-*.whl'))
        need(len(wheels) == 1, label + ' missing or duplicated.')
        payload = archive_bytes(wheels[0], 16_000_000, label)
        need(hashlib.sha256(payload).hexdigest() == pin, label + ' SHA-256 mismatch.')
        try:
            with zipfile.ZipFile(io.BytesIO(payload)) as archive:
                for entry in archive.infolist():
                    path = entry.orig_filename
                    need(path == entry.filename and path not in sizes and len(sizes) < 57
                         and all(re.fullmatch(r'[A-Za-z0-9_][A-Za-z0-9_.-]*', p) for p in path.split('/'))
                         and stat.S_IFMT(entry.external_attr >> 16) in (0, stat.S_IFREG)
                         and entry.compress_type in (zipfile.ZIP_DEFLATED, zipfile.ZIP_STORED)
                         and not entry.flag_bits & 1 and 0 <= entry.file_size <= budget,
                         label + ' unsupported entry.')
                    # Read in one operation, including the native solders library.
                    with archive.open(entry) as stream:
                        data = stream.read(entry.file_size + 1)
                    need(len(data) == entry.file_size, label + ' entry size mismatch.')
                    dest = lib / path
                    dest.parent.mkdir(parents=True, exist_ok=True)
                    with dest.open('xb') as child:
                        child.write(data)
                    sizes[path] = len(data)
                    budget -= len(data)
        except (zipfile.BadZipFile, zlib.error, EOFError, ValueError, OSError, RuntimeError) as exc:
            raise SystemExit(label + ' extraction stopped. ' + type(exc).__name__ + '.') from None
    verify_wheel_tree(lib, sizes)


def verify_wheel_tree(lib, sizes):
    digest = hashlib.sha256()
    files = set()
    for path in lib.rglob('*'):
        need(not path.is_symlink(), 'Linked path in validator dependencies.')
        if not path.is_dir():
            files.add(path.relative_to(lib).as_posix())
    need(len(files) == 57 and files == sizes.keys(), 'Unexpected validator dependency files.')
    for name in sorted(files):
        path = plain(lib / name)
        need(path.stat().st_size == sizes[name], 'Installed validator dependency size changed.')
        pin = hashlib.sha256(path.read_bytes()).hexdigest()
        digest.update(f'{pin}  {name}\n'.encode('ascii'))
    need(digest.hexdigest() == WHEEL_TREE, 'Installed validator dependency SHA-256 mismatch.')
    print('All 57 validator dependency files verified.', file=sys.stderr, flush=True)


def ledger_files(root, target, assets, binary, ghost, *, profile=ARCHIVED):
    """Use only the public program images, Python modules, fixture and validator."""
    target.mkdir(mode=0o700)
    gate = runpy.run_path(str(root / 'tools/v68a_local.py'))
    shutil.copyfile(plain(binary), target / 'validator')
    need(gate['digest'](target / 'validator') == gate['AGAVE'], 'Wrong Agave image.')
    (target / 'validator').chmod(0o500)
    checked(assets / 'pool.so', POOLS[profile], target / 'pool.so')
    checked(ghost, GHOST, target / 'ghost.so')
    for name in ('echo.py', 'fresh.py'):
        shutil.copyfile(HERE / name, target / name)
    for name in ('tools/svm/fixtures/creation.json', 'deployments/mainnet/constants.json'):
        checked(root / name, f.SOURCES[name], target / name)
    for name in ('validator.py', 'rehearse.py', 'launch.py', 'opening.py'):
        shutil.copyfile(root / 'tools/svm' / name, target / 'tools/svm' / name)
    install_wheels(root, assets, target / 'lib')


def rust_opening(stage, tmp):
    work = tmp / 'echo'
    work.mkdir(mode=0o700)
    env = dict(f.ENV, GHOST_FIXTURE_CREATION=str(stage / 'tools/svm/fixtures/creation.json'),
               GHOST_FIXTURE_CONSTANTS=str(stage / 'deployments/mainnet/constants.json'),
               GHOST_SYNTHETIC_TMP=str(work))
    result = subprocess.run([stage / 'fresh', '--ignored', '--test-threads=1', '--exact', 'echo_opening'],
                            env=env, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, timeout=600)
    if result.returncode or b'test result: ok. 1 passed' not in result.stdout:
        # Restrict the failure report to public fixture locations. No raw proof or witness output.
        lines = re.findall(rb'\b(opening|core|pool|fresh)\.rs:([0-9]{1,6}):', result.stdout)
        locations = [name.decode() + '.rs line ' + str(int(line)) for name, line in lines[:3]]
        raise SystemExit('ECHO Rust rehearsal failed. ' + ', '.join(locations))
    expected = read_exact(work / '0/expected.le', 1056)
    need(hashlib.sha256(expected).hexdigest() == STATEMENT, 'Unrecognized opening statement.')
    need({p.name for p in work.iterdir()} == {'0', '1', '2', '3'},
         'Expected the round-trip executable with four ECHO cases.')
    print('ECHO opening, both fills and full refund matched the synthetic amounts in Rust.', flush=True)
    return expected


def export_cases(stage, work, out, control):
    """Keep witnesses local. Only pass allowlisted public instructions to the validator."""
    tool = None if control else f.xark(stage)
    for i, label in enumerate(CASES):
        src = work / str(i)
        dst = out if i == 0 else out / str(i)
        code, name, size, key_size = ('r', 'refund', 192, 896) if i == 3 else ('m', 'market', 1056, 2624)
        expected = read_exact(src / 'expected.le', size)
        if control:
            wire = bytes(256) + expected
        else:
            print('Generating and verifying V70 proof for ECHO ' + label + '.', flush=True)
            vk, wire = f.prove_one(tool, stage / 'projects' / name, src, code, expected)
            key = stage / f'deployments/mainnet/verifier/{name}.verifying_key.solana.bin'
            need(vk == read_exact(key, key_size), 'Wrong GHOST verifier for ' + label + '.')
        if i == 0:
            for filename, length in SIZES.items():
                (dst / filename).write_bytes(read_exact(src / filename, length))
        else:
            dst.mkdir(mode=0o700)
            for filename in TRADE_FILES:
                path = src / filename
                length = plain(path).stat().st_size
                if filename.endswith('root'):
                    need(length == 32, 'Wrong tree root size.')
                elif filename.endswith('accounts'):
                    need(0 < length <= 34 * 16 and length % 34 == 0, 'Wrong account list size.')
                else:
                    need(0 < length <= 2482, 'Unexpected ECHO instruction size.')
                (dst / filename).write_bytes(read_exact(path, length))
        (dst / 'wire').write_bytes(wire)


def check_statements(handoff, control, expected=None):
    """Compare only public inputs. Proof bytes may vary between runs."""
    digest = hashlib.sha256()
    for i in range(len(CASES)):
        directory = handoff if i == 0 else handoff / str(i)
        wire = read_exact(directory / 'wire', 256 + (192 if i == 3 else 1056))
        need((wire[:256] == bytes(256)) == control, 'Wrong ECHO proof mode.')
        if i == 0:
            need(hashlib.sha256(wire[256:]).hexdigest() == STATEMENT, 'Wrong ECHO opening statement.')
        digest.update(wire[256:])
    value = digest.hexdigest()
    need(expected is None or value == expected, 'ECHO public statements differ from the reviewed build.')
    print('ECHO_STATEMENTS_SHA256=' + value, flush=True)


def prove(control):
    need({name for _, name in socket.if_nameindex()} == {'lo'} and not Path('/mnt/c').exists(),
         'Private loopback unavailable.')
    stage, tmp, out = Path('/stage'), Path('/tmp'), Path('/out')
    work = tmp / 'echo'
    if control:
        # CI has no operator projects. The validator must reject an empty application proof.
        warning = f.generate(rust_opening)
        expected = read_exact(work / '0/expected.le', 1056)
        need(expected == read_exact(tmp / 'sdk_order_handoff/0/expected.le', 1056),
             'The two opening statements differ.')
    else:
        gate = runpy.run_path(str(stage / 'tools/v68a_local.py'))
        helper = runpy.run_path(str(stage / 'tools/prover_smoke.py'))
        audit = runpy.run_path(str(stage / 'spr/check.py'))
        with gate['active_prover'](stage / 'spr', audit, helper) as warning:
            rust_opening(stage, tmp)
    export_cases(stage, work, out, control)
    (out / 'warning').write_bytes(b'1' if warning else b'0')


def verdict(report, control):
    rows = report['transactions']
    n = 14 if control else 22
    need(len(rows) == report['finalized'] == n and len({r['signature'] for r in rows}) == n,
         'Incomplete ECHO receipts.')
    need([r['code'] for r in rows[:14] if r['code'] is not None] == [7003, 1, 1, 7435],
         'Unexpected ECHO rejections.')
    rejected = rows[13]
    need(rejected['label'] == 'Reject empty ECHO proof' and rejected['code'] == 7435,
         'Missing opening rollback.')
    if not control:
        checks = (
            ('Open ECHO', None, 100, 132, 500_000),
            ('Deposit ECHO buy', None, 100, 172, 200_000),
            ('Fill ECHO buy', None, 140, 172, 500_000),
            ('Place ECHO sell', None, 140, 212, 280_000),
            ('Fill ECHO sell', None, 180, 212, 500_000),
            ('Place expiring ECHO buy', None, 180, 240, 280_000),
            ('Reject early ECHO refund', 7442, 180, 240, 350_000),
            ('Refund ECHO buy', None, 241, 9000, 350_000),
        )
        previous = rejected['slot']
        for row, (label, code, first, last, budget) in zip(rows[14:], checks, strict=True):
            need(row['label'] == label and row['code'] == code and first <= row['slot'] <= last
                 and previous < row['slot'] and 0 < row['units'] <= budget,
                 'Missing or invalid finalized receipt for ' + label + '.')
            previous = row['slot']
    return dict(validator_executed=True, synthetic=True, finalized=n, empty_proof_rollback=True,
                market_version=0 if control else 3, opening_accepted=not control,
                fills_tested=not control, fills=0 if control else 2, early_refund_rollback=not control,
                refund_accepted=not control, release='BLOCKED')


def validate(control, startup_only=False, profile=ARCHIVED):
    sys.path[:0] = ['/runtime/lib', '/runtime/tools/svm']
    import validator as v
    v.check_isolation()
    runtime = Path('/runtime')
    binary, ghost, pool = (runtime / name for name in ('validator', 'ghost.so', 'pool.so'))
    v.vm.load(binary, 256_000_000, v.VALIDATOR)
    need(profile == ARCHIVED or startup_only, 'Archived ECHO proofs require their original verifier.')
    images = [(v.vm.GHOST, v.vm.load(ghost, 94840, v.vm.GHOST_SHA)),
              (v.vm.POOL, v.vm.load(pool, *v.vm.POOL_PROFILES[profile]))]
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


def startup_rotated(control):
    validate(control, startup_only=True, profile=ROTATED)


def ledger_step(runtime, control, handoff=None, *, profile=ARCHIVED):
    # Only Agave's throwaway files need a Linux filesystem. Prover scratch stays on tmpfs.
    with tempfile.TemporaryDirectory(dir=runtime.parent, prefix='ledger-') as work:
        mounts = ['--ro-bind', runtime, '/runtime', '--bind', work, '/work']
        if handoff is not None:
            mounts += ['--ro-bind', handoff, '/handoff']
        need(profile == ARCHIVED or handoff is None, 'A proof handoff needs the archived pool.')
        step = 'startup_rotated' if profile == ROTATED else 'startup'
        isolated(mounts, '/runtime/echo.py', step if handoff is None else 'validate', control)


def execute(stage, runtime, control, expected=None):
    handoff = stage.parent / 'handoff'
    handoff.mkdir(mode=0o700)
    proof = ['--ro-bind', stage, '/stage', '--bind', handoff, '/out']
    isolated(proof, '/stage/echo.py', 'prove', control)
    check_statements(handoff, control, expected)
    ledger_step(runtime, control, handoff)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--pool-profile', choices=POOLS, default=ARCHIVED)
    parser.add_argument('--startup-only', action='store_true', help='Check Agave and both images without proving')
    parser.add_argument('--harness-zip', type=Path, help='Original ECHO Linux x86-64 artifact ZIP from reviewed CI')
    parser.add_argument('--harness-sha256', help='Pinned SHA-256 of fresh from that job, independent of the ZIP')
    parser.add_argument('--statements-sha256', help='Compare all four ECHO public statements with a reviewed run')
    for name in ('assets', 'v70', 'v62a', 'search'):
        parser.add_argument('--' + name, type=Path, required=name in ('assets', 'v62a'))
    args = parser.parse_args()
    if args.pool_profile == ROTATED and not args.startup_only:
        parser.error('SPP v1.1 requires --startup-only. Historical ECHO proofs use the archived profile.')
    if (args.harness_zip is None) != (args.harness_sha256 is None):
        parser.error('Supply --harness-zip and --harness-sha256 together')
    if args.startup_only and (args.harness_zip is not None or args.statements_sha256 is not None):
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
        ledger_files(root, runtime, assets, gate['validator_path'](source, None), assets / 'ghost.so',
                     profile=args.pool_profile)
        ledger_step(runtime, False, profile=args.pool_profile)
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
        execute(stage, runtime, False, args.statements_sha256)


if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError, KeyError) as exc:
        sys.exit('ECHO stopped. ' + type(exc).__name__)
