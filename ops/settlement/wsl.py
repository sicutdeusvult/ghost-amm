"""Re-use a checked V70 distribution as data. Never run its embedded launcher."""
import hashlib
import io
import json
import os
from pathlib import Path
import resource
import subprocess
import sys
import tempfile
import zipfile

HARNESS = 'b147ae2b498d6e25797281970889bc52e4fac5a8'
REVIEW = '2db609b875d449518735c00dff3b9858c5375959341dbf51382145e0135afae4'
PACKAGE = 'bb69c0787b1087826ecf145020fcf012a9cb9efd7ad2d086118bb737a930e85c'
WORKER = 'e74a2db490b206f2f3bc87a3cd32bddd622fa7d343819b2cf5f0c892550930ea'
REPO = 'https://github.com/sicutdeusvult/ghost-amm.git'
PYTHON = '/usr/bin/python3'
PROGRESS = {
    'Checking Agave, deployed images and CI executables.': 'Checking Agave and program images.',
    'Isolated step startup': 'Starting the isolated validator.',
    'Checking market and refund projects against V70.': 'Checking both V70 projects.',
    'Checking gnark versions independently per key.': 'Checking gnark versions.',
    'Running the settlement worker in a new private namespace.': 'Starting the isolated worker.',
    'Preparing V70 opening through the worker.': 'Preparing the V70 opening.',
    'Interrupting sell after send acknowledgement, before confirmation reply.': 'Testing interruption after sell submission.',
    'Original sell signature and payout reconciled. Restart submitted nothing.': 'Sell reconciled. Checking fees, withdrawals and refund.',
    'settle 25 finalized': 'Checking the 25-transaction report.',
}


def require(ok, message):
    if not ok:
        raise SystemExit(message)


def unpack(package, archive):
    require(not package.is_symlink() and package.is_file() and package.stat().st_size == 18325254,
            'Expected the original ghost-v70-checked.zip in the current folder.')
    payload = package.read_bytes()
    require(hashlib.sha256(payload).hexdigest() == PACKAGE, 'Distribution checksum failed.')
    with zipfile.ZipFile(io.BytesIO(payload)) as z:
        require(z.getinfo('worker.zip').file_size == 18318570, 'Unexpected worker size.')
        worker = z.read('worker.zip')
    require(hashlib.sha256(worker).hexdigest() == WORKER, 'Worker checksum failed.')
    with archive.open('xb') as f:
        f.write(worker)


def checkout(repo):
    def git(*args):
        return subprocess.run(['git', *args], cwd=repo, check=True, timeout=180,
                              stdin=subprocess.DEVNULL, stdout=subprocess.PIPE).stdout.strip()
    repo.mkdir(mode=0o700)
    git('init', '-q')
    git('fetch', '-q', '--depth=1', REPO, HARNESS)
    git('-c', 'core.autocrlf=false', 'checkout', '-q', '--detach', HARNESS)
    require(git('rev-parse', 'HEAD') == HARNESS.encode(), 'Wrong harness revision.')
    require(hashlib.sha256((repo/'docs/review.sha256').read_bytes()).hexdigest() == REVIEW,
            'Wrong harness manifest.')
    subprocess.run(['sha256sum', '-c', '--quiet', 'docs/review.sha256'], cwd=repo, check=True)
    print('Pinned rehearsal sources verified.', flush=True)


def report(command, repo, archive, result):
    # Keep raw output private and bounded. No invented markers or exit statuses.
    data = bytearray()
    with subprocess.Popen(command, cwd=repo, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE) as proc:
        for line in iter(lambda: proc.stdout.readline(result.MAX_OUTPUT + 1), b''):
            if len(data) + len(line) > result.MAX_OUTPUT:
                proc.kill()
                raise SystemExit('Unexpected rehearsal output size.')
            data.extend(line)
            label = PROGRESS.get(line.decode('utf-8', 'replace').strip())
            if label:
                print(label, flush=True)
        status = proc.wait()
    require(status == 0, 'Rehearsal stopped. No result or release approval.')
    try:
        row = result.validate(bytes(data), archive, exit_code=status)
    except ValueError:
        raise SystemExit('The rehearsal did not match the candidate. Keep diagnostics private.') from None
    require(row['release'] == 'BLOCKED' and row['independently_verified'] is False,
            'Unexpected release status.')
    row['harness'] = dict(source=HARNESS, manifest_sha256=REVIEW)
    print(json.dumps(row, indent=2))


def main():
    os.umask(0o077)
    resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
    require(os.geteuid() and os.uname().machine == 'x86_64', 'Use unprivileged x86-64 Ubuntu.')
    args = sys.argv[1:]
    only = args == ['--check-archive-only']
    require(only or len(args) == 2, 'Supply V70 and V62A project directories or --check-archive-only.')
    home = Path.home()
    if not only:
        v70, v62 = map(Path, args)
        values = home/'ghost-values.txt'
        require(v70.is_absolute() and v62.is_absolute() and (v70/'engine/sbf/ghost_atomic_cpi_gate.so').is_file()
                and (v62/'tools/xark').is_file(), 'Expected original V70 and V62A projects.')
        require(values.is_file() and not values.is_symlink() and 0 < values.stat().st_size <= 512
                and values.read_bytes().startswith(b'GHOST values 1\n'), 'Expected the original public GHOST values file.')
        require(os.access('/usr/bin/bwrap', os.X_OK), 'Bubblewrap required.')
    os.environ.update(GIT_TERMINAL_PROMPT='0', LC_ALL='C', PYTHONUNBUFFERED='1')
    with tempfile.TemporaryDirectory(prefix='ghost-wsl-', dir=home) as folder:
        d = Path(folder)
        archive, repo = d/'worker.zip', d/'repo'
        unpack(Path.cwd()/'ghost-v70-checked.zip', archive)
        print('Distribution and worker hashes verified.', flush=True)
        checkout(repo)
        sys.path[:0] = [str(repo/'ops/settlement'), str(repo/'tools/proof-review')]
        import v70_result as result
        import settlement
        pins = tuple(result.PINS[n] for n in settlement.BINARIES)
        require(result.archive_hash(archive) == WORKER, 'Worker archive readback failed.')
        with tempfile.TemporaryDirectory(dir=d) as stage:
            settlement.install(archive, pins, Path(stage))
        if only:
            print('Archive check only. No validator or worker started.')
            return
        print('Preparing public dependencies. Keep diagnostics private.', flush=True)
        subprocess.run(['/bin/bash', 'tools/proof-review/prepare-echo.sh', d/'public'], cwd=repo, check=True)
        subprocess.run([PYTHON, '-E', '-s', '-S', '-B', '-X', 'faulthandler', '-u',
                        'tools/restore_spr.py', '--fetch', d/'spr'], cwd=repo, check=True)
        report([PYTHON, '-I', '-B', '-X', 'faulthandler', '-u', 'tools/proof-review/settlement.py',
                '--assets', d/'public', '--search', d/'spr', '--values', values,
                '--worker-zip', archive, '--service-sha256', pins[0], '--fixture-sha256', pins[1],
                '--v70', v70, '--v62a', v62], repo, archive, result)


if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError, KeyError, zipfile.BadZipFile, subprocess.SubprocessError) as exc:
        sys.exit('Rehearsal stopped. ' + type(exc).__name__ + '. Release remains blocked.')
