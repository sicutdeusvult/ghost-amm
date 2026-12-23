"""Private Render rehearsal of the four fixed public SPP v1.1 test cases.

The outer service receives a command only. The child binds loopback and
never inherits the outer service's secrets. No ledger, relay or user input.
"""
from contextlib import contextmanager
import json
import os
from pathlib import Path
import socket
import stat
import subprocess
import sys
import tempfile
import threading
import time

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / 'tools/local-spp'))
import prepare
import serve
import smoke
from serve import require

LEAVES = {key + suffix for key in smoke.REQUESTS
          for suffix in ('.request', '.0.witness', '.1.witness')}


@contextmanager
def private_temp(parent=None):
    """Prevent host group inheritance in our new, empty private scratch only."""
    with tempfile.TemporaryDirectory(dir=parent) as work:
        root = Path(work).resolve(strict=True)
        fd = os.open(root, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
        try:
            info = os.fstat(fd)
            require(info.st_uid == os.geteuid() and not os.listdir(fd)
                    and stat.S_IMODE(info.st_mode) in (0o700, 0o2700))
            if info.st_mode & stat.S_ISGID:
                os.fchmod(fd, 0o700)
            if 'system.posix_acl_default' in os.listxattr(fd):
                os.removexattr(fd, 'system.posix_acl_default')
            require(os.path.samestat(info, root.lstat()) and stat.S_IMODE(os.fstat(fd).st_mode) == 0o700)
        finally:
            os.close(fd)
        yield root


def inspect(root):
    """Check all runtime artifacts before starting a process or sending bytes."""
    require(root.is_absolute() and root.resolve(strict=True) == root)
    require(smoke.REQUESTS.keys() == serve.KEYS.keys() and len(serve.KEYS) == 4)
    for folder, expected in ((root, {'spr', 'inputs', 'new-check'}), (root / 'inputs', LEAVES)):
        info = folder.lstat()
        serve.safe(info)
        require(stat.S_ISDIR(info.st_mode) and {p.name for p in folder.iterdir()} == expected)
    serve.verify(root / 'spr')
    serve.check_file(root / 'new-check', (17_548_670, prepare.REBUILD['verifier_sha256']), executable=True)
    for leaf in LEAVES:
        path = root / 'inputs' / leaf
        info = path.lstat()
        serve.safe(info)
        require(stat.S_ISREG(info.st_mode) and info.st_nlink == 1 and 0 < info.st_size <= 65536)
        if leaf.endswith('.request'):
            require(prepare.digest(path) == smoke.REQUESTS[leaf.removesuffix('.request')])
        # The Go verifier independently pins both witness files for each key.


def batch(root, scratch, ready):
    # Fresh scratch is empty for each invocation. No archived replies are
    # installed, and only the four local input files can reach the child.
    out = scratch / 'fresh'
    out.mkdir(mode=0o700)
    for key in sorted(smoke.REQUESTS):
        ready()
        with (root / 'inputs' / (key + '.request')).open('rb') as src:
            response = smoke.request(key, src.read(65537))
        with (out / (key + '.json')).open('xb') as dst:
            dst.write(response)
    ready()
    serve.metadata(serve.get('/health'), serve.get('/proving-keys'))
    for name in ('new-check', 'inputs'):
        (scratch / name).symlink_to(root / name)
    result = smoke.check(scratch, root / 'spr/keys')
    report = json.loads(prepare.pinned(prepare.REPORT, prepare.REPORT_HASH))
    require(all(result['proof_sha256'][key] != report['canonical_proof_sha256'][key]
                for key in smoke.REQUESTS))
    ready()
    return result


@contextmanager
def backend(root):
    """Serve only synthetic batches in a non-root private-network service."""
    require(os.geteuid() != 0 and sys.platform == 'linux')
    inspect(root)
    # Unlike a dedicated production host, this lab container has a private
    # network interface for the authenticated outer service. The Go process
    # and its metrics must use the same fixed loopback addresses as smoke.py.
    for port in (serve.PORT, serve.METRICS):
        with socket.socket() as test:
            test.bind((serve.ADDRESS, port))
    busy = threading.Lock()
    loaded, failed = threading.Event(), threading.Event()

    def ready():
        require(loaded.is_set() and not failed.is_set() and proc.poll() is None)

    def handle(request):
        require(type(request) is dict and request == {'op': 'prove_all'})
        require(busy.acquire(blocking=False))
        try:
            ready()
            with private_temp() as work:
                return batch(root, work, ready)
        finally:
            busy.release()

    bundle = root / 'spr'
    env = dict(PATH='/usr/bin:/bin', GOMAXPROCS='2', GOMEMLIMIT='768MiB',
               HOME='/nonexistent', TMPDIR='/tmp')
    proc = subprocess.Popen(serve.command(bundle), cwd=bundle, env=env, stdin=subprocess.DEVNULL,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    reader = threading.Thread(target=serve.drain, args=(proc.stdout, loaded, failed), daemon=True)
    try:
        reader.start()
        deadline = time.monotonic() + 180
        while not loaded.wait(0.25):
            require(not failed.is_set() and proc.poll() is None and time.monotonic() < deadline)
        serve.get('/ready')
        serve.metadata(serve.get('/health'), serve.get('/proving-keys'))
        ready()
        yield handle
    finally:
        failed.set()
        if proc.poll() is None:
            proc.terminate()
            try:
                proc.wait(timeout=8)
            except subprocess.TimeoutExpired:
                proc.kill()
                proc.wait()
        if reader.ident is not None:
            reader.join(timeout=3)
