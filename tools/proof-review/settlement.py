#!/usr/bin/env python3
"""Rehearse settlement on a disposable Agave ledger. No RPC or signing key options."""
import argparse
import hashlib
import io
import os
from pathlib import Path
import re
import runpy
import shutil
import stat
import subprocess
import sys
import tempfile
import zipfile
import zlib

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import echo
import fresh as f
import gnark
from fresh import need, plain

BINARIES = ('ghost-service', 'worker_fixture')
PROGRAM = 'DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp'
LIMIT = 96 * 1024 * 1024


def stage_platform(source, dest):
    """Parse only the public values file. The Rust client also checks wallet and deployed owner."""
    need(plain(source).stat().st_size <= 512, 'Expected a public GHOST values file.')
    data = source.read_bytes()
    lines = data.split(b'\n')
    need(len(lines) == 6 and not lines[-1] and lines[0] == b'GHOST values 1'
         and lines[1] == b'program ' + PROGRAM.encode()
         and re.fullmatch(rb'platform [0-9a-f]{198}', lines[2])
         and re.fullmatch(rb'platform-wallet [1-9A-HJ-NP-Za-km-z]{32,44}', lines[3])
         and lines[4] == b'check ' + hashlib.sha256(b'\n'.join(lines[:4]) + b'\n').hexdigest().encode(),
         'Public values format, program or checksum mismatch.')
    for line in lines[2:4]:
        label, value = line.split()
        with (dest / label.decode()).open('xb') as stream:
            stream.write(value)


def install(archive, pins, target):
    """Do not trust archive filenames, metadata or a digest taken from the ZIP."""
    need(len(pins) == 2 and all(re.fullmatch('[a-f0-9]{64}', pin) for pin in pins)
         and pins[0] != pins[1], 'Supply both distinct reviewed CI executable hashes.')
    print('Checking worker ZIP in memory.', file=sys.stderr, flush=True)
    payload = echo.archive_bytes(archive, LIMIT, 'Worker')
    verified = {}
    label = 'Worker ZIP'
    try:
        with zipfile.ZipFile(io.BytesIO(payload)) as source:
            entries = source.infolist()
            need(sorted(e.orig_filename for e in entries) == sorted(BINARIES), 'Unexpected worker ZIP members.')
            for name, pin in zip(BINARIES, pins, strict=True):
                label = 'Worker ZIP ' + name
                entry = source.getinfo(name)
                need(0 < entry.file_size <= LIMIT and not entry.flag_bits & 1
                     and stat.S_IFMT(entry.external_attr >> 16) in (0, stat.S_IFREG)
                     and entry.compress_type in (zipfile.ZIP_DEFLATED, zipfile.ZIP_STORED),
                     label + ' has unsupported metadata.')
                with source.open(entry) as stream:
                    data = stream.read(entry.file_size + 1)
                need(len(data) == entry.file_size and data.startswith(b'\x7fELF\x02\x01')
                     and data[18:20] == b'\x3e\x00' and hashlib.sha256(data).hexdigest() == pin,
                     label + ' executable type or SHA-256 mismatch.')
                verified[name] = data
    except (zipfile.BadZipFile, zlib.error, EOFError, ValueError, OSError, RuntimeError) as exc:
        raise SystemExit(label + ' extraction stopped. ' + type(exc).__name__ + '.') from None
    for name in BINARIES:
        with (target / name).open('xb') as child:
            child.write(verified[name])
    # Neither executable gets execute permission until both readbacks match.
    for name, pin in zip(BINARIES, pins, strict=True):
        path = plain(target / name)
        need(path.stat().st_size == len(verified[name]) and hashlib.sha256(path.read_bytes()).hexdigest() == pin,
             'Installed worker ' + name + ' SHA-256 mismatch.')
    for name in BINARIES:
        (target / name).chmod(0o500)
    print('Both installed worker executables verified.', file=sys.stderr, flush=True)


def modules(root, runtime):
    for name in ('worker_service.py', 'settle.py', 'lost_confirmation.py'):
        shutil.copyfile(root / 'tools/svm' / name, runtime / 'tools/svm' / name)
    for name in ('guard.py', 'intent.py'):
        shutil.copyfile(root / 'ops/settlement' / name, runtime / 'tools/svm' / name)
    for name in ('worker_control.py', 'worker_xark.py'):
        shutil.copyfile(HERE / name, runtime / name)
    (runtime / 'worker_xark.py').chmod(0o500)


def launch(stage, runtime, *, operator):
    """Explicit mount list. No bundle, values document, wallets or host home in the namespace."""
    with tempfile.TemporaryDirectory(dir=stage.parent, prefix='worker-ledger-') as work:
        cmd = f.BASE + ['--ro-bind', runtime, '/runtime', '--bind', work, '/work',
                        '--ro-bind', stage / 'spr', '/spr',
                        '--ro-bind', stage / 'tools/v68a_local.py', '/gate.py',
                        '--ro-bind', stage / 'tools/prover_smoke.py', '/helper.py']
        if operator:
            for leaf in ('xark', 'projects', 'deployments/mainnet/verifier', 'platform', 'platform-wallet'):
                cmd += ['--ro-bind', stage / leaf, '/release/' + leaf]
        else:
            need(not any((stage / n).exists() for n in ('projects', 'xark', 'platform', 'platform-wallet')),
                 'Public CI cannot use release inputs.')
        cmd += ['--chdir', '/tmp', '--', '/usr/bin/python3', '-I', '-B', '-u',
                '/runtime/worker_control.py', 'settle' if operator else 'worker']
        result = subprocess.run(cmd, env=f.ENV, stdin=subprocess.DEVNULL, timeout=1200)
        need(result.returncode == 0, 'Worker rehearsal stopped. Release remains blocked.')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('assets', 'v70', 'v62a', 'values', 'search', 'worker-zip'):
        parser.add_argument('--' + name, type=Path, required=True)
    parser.add_argument('--service-sha256', required=True)
    parser.add_argument('--fixture-sha256', required=True)
    args = parser.parse_args()
    need(os.geteuid() and os.access('/usr/bin/bwrap', os.X_OK), 'Use unprivileged Linux with Bubblewrap.')
    os.umask(0o077)
    root = Path.cwd()
    source, assets = plain(args.v62a, True), plain(args.assets, True)
    bundle, search = plain(args.v70, True), plain(args.search, True)
    need(search != Path('/'), 'Choose the directory with the public SPR files.')
    with tempfile.TemporaryDirectory(dir=Path.home(), prefix='ghost-worker-') as temp:
        stage, runtime = Path(temp) / 'stage', Path(temp) / 'runtime'
        print('Checking Agave, deployed images and CI executables.', flush=True)
        gate = runpy.run_path(str(root / 'tools/v68a_local.py'))
        echo.ledger_files(root, runtime, assets, gate['validator_path'](source, None), assets / 'ghost.so')
        echo.ledger_step(runtime, False)
        install(args.worker_zip, (args.service_sha256, args.fixture_sha256), runtime)
        modules(root, runtime)
        print('Checking market and refund projects against V70.', flush=True)
        audit = f.prepare(root, HERE, stage)
        stage_platform(args.values, stage)
        f.projects(root, stage, bundle, audit)
        f.checked(source / 'tools/xark', f.XARK, stage / 'xark')
        (stage / 'xark').chmod(0o500)
        f.stage_spr(stage, search)
        print('Checking gnark versions independently per key.', flush=True)
        gnark.diagnose(stage / 'spr')
        print('Running the settlement worker in a new private namespace.', flush=True)
        launch(stage, runtime, operator=True)


if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError, KeyError, zipfile.BadZipFile) as exc:
        sys.exit('Settlement stopped. ' + type(exc).__name__ + '. Release remains blocked.')
