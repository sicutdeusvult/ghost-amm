#!/usr/bin/env python3
"""Exercise the production worker's read-only SPP preflight on an isolated Unix socket."""
import argparse
from contextlib import contextmanager
import json
import os
from pathlib import Path
import socket
import stat
import subprocess
import sys
import time

SCRIPT = Path('/tools/test_socket.py')
SOCKET = Path('/run/ghost-spp.sock')
ACTIVATE = '/usr/bin/systemd-socket-activate'
PROXY = '/lib/systemd/systemd-socket-proxyd'
WORKER = ['/ghost-service', '--check-local-spp-v11']
ENV = {'HOME': '/tmp', 'PATH': '/usr/bin:/bin', 'LANG': 'C.UTF-8'}
SUCCESS = b'Local v1.1 catalog and four loaded routes checked. No proofs submitted.\n'


def require(ok, message):
    if not ok:
        raise SystemExit(message)


@contextmanager
def forward():
    """Socket activation on the private /run only. No host service manager."""
    command = [ACTIVATE, '-l', SOCKET, PROXY, '127.0.0.1:3001']
    with subprocess.Popen(command, env=ENV, stdin=subprocess.DEVNULL,
                          stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) as proxy:
        try:
            end = time.monotonic() + 10
            while not SOCKET.is_socket():
                require(proxy.poll() is None and time.monotonic() < end, 'Socket activation failed.')
                time.sleep(0.05)
            yield
            require(proxy.poll() is None, 'Socket proxy exited during preflight.')
        finally:
            if proxy.poll() is None:
                proxy.terminate()
                try:
                    proxy.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    proxy.kill()
            SOCKET.unlink(missing_ok=True)


def reply(listener, path, value):
    conn, _ = listener.accept()
    with conn:
        conn.settimeout(5)
        with conn.makefile('rb') as stream:
            require(stream.readline(256) == f'GET {path} HTTP/1.1\r\n'.encode(),
                    'Expected only a local metadata read.')
            for _ in range(32):
                if stream.readline(4096) == b'\r\n':
                    break
            else:
                raise SystemExit('Malformed worker request.')
        data = json.dumps(value, separators=(',', ':')).encode()
        conn.sendall(b'HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nConnection: close\r\n'
                     + f'Content-Length: {len(data)}\r\n\r\n'.encode() + data)


def wrong_catalog(health, catalog):
    """Answer over Unix with a valid health response followed by one wrong key."""
    row, = [r for r in catalog['keys'] if r['name'] == 'transfer_ring_1_2.key']
    artifact, = [a for a in row['artifacts'] if a['format'] == 'gnark']
    artifact['sha256'] = '0' * 64
    with socket.socket(socket.AF_UNIX) as listener:
        listener.bind(str(SOCKET))
        listener.listen()
        listener.settimeout(10)
        with subprocess.Popen(WORKER, env=ENV, stdin=subprocess.DEVNULL,
                              stdout=subprocess.PIPE, stderr=subprocess.PIPE) as worker:
            try:
                reply(listener, '/health', health)
                reply(listener, '/proving-keys', catalog)
                out, err = worker.communicate(timeout=10)
                require(worker.returncode == 2 and not out
                        and err == b'Local SPP preflight failed wrong local key catalog\n',
                        'Worker failed to reject the altered catalog.')
            finally:
                if worker.poll() is None:
                    worker.kill()
                SOCKET.unlink(missing_ok=True)


def isolated():
    require(Path(__file__) == SCRIPT and Path.cwd() == Path('/tmp') and not Path('/home').exists()
            and not any(SOCKET.parent.iterdir()), 'Private scratch mounts required.')
    sys.path.insert(0, str(SCRIPT.parent))
    import serve
    # Leave the genuine TCP listener healthy during both negative controls.
    # An inadvertent fallback to loopback would turn a failure into success.
    with serve.active(Path('/spr')):
        with forward():
            good = subprocess.run(WORKER, env=ENV, stdin=subprocess.DEVNULL,
                                  capture_output=True, timeout=20)
            require(good.returncode == 0 and good.stdout == SUCCESS and not good.stderr,
                    'Production Unix socket preflight failed.')
        missing = subprocess.run(WORKER, env=ENV, stdin=subprocess.DEVNULL,
                                 capture_output=True, timeout=10)
        require(missing.returncode == 2 and not missing.stdout
                and missing.stderr == b'Local SPP preflight failed local health unavailable\n',
                'Worker failed to reject the missing socket.')
        wrong_catalog(serve.get('/health'), serve.get('/proving-keys'))
        serve.metadata(serve.get('/health'), serve.get('/proving-keys'))
    print('Unix socket preflight passed. Missing socket and altered catalog rejected. No proofs submitted.')


def sandbox(bundle, worker):
    require(os.geteuid() and sys.platform == 'linux', 'Use an unprivileged Linux runner.')
    for binary in ('/usr/bin/bwrap', ACTIVATE, PROXY):
        require(os.access(binary, os.X_OK), 'Install bubblewrap and systemd for this test.')
    require(worker.is_absolute() and worker == worker.resolve(strict=True)
            and stat.S_ISREG(worker.stat().st_mode) and os.access(worker, os.X_OK),
            'Supply the built worker executable by absolute path.')
    here = Path(__file__).resolve()
    tools = here.parents[3] / 'tools/local-spp'
    sys.path.insert(0, str(tools))
    import serve
    serve.verify(bundle)
    cmd = ['/usr/bin/bwrap', '--unshare-all', '--die-with-parent', '--new-session']
    for path in ('/usr', '/bin', '/lib', '/lib64'):
        cmd += ['--ro-bind', path, path]
    cmd += ['--ro-bind', worker, WORKER[0], '--ro-bind', bundle, '/spr',
            '--ro-bind', here, SCRIPT, '--ro-bind', tools / 'serve.py', '/tools/serve.py',
            '--dev', '/dev', '--proc', '/proc', '--tmpfs', '/tmp', '--tmpfs', '/run',
            '--chdir', '/tmp', '--', '/usr/bin/python3', '-ISB', SCRIPT, '--isolated']
    subprocess.run(cmd, check=True, env=ENV, stdin=subprocess.DEVNULL, timeout=240)


if __name__ == '__main__':
    os.umask(0o077)
    if len(sys.argv) == 1:
        print('SKIP Unix socket integration requires --bundle and --worker.')
    elif sys.argv[1:] == ['--isolated']:
        isolated()
    else:
        parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
        parser.add_argument('--bundle', required=True, type=Path)
        parser.add_argument('--worker', required=True, type=Path)
        args = parser.parse_args()
        sandbox(args.bundle, args.worker)
