#!/usr/bin/env python3
"""Verify the SPP v1.1 public bundle and supervise the four named local routes.

Kept stdlib-only so the settlement sandbox can mount just this file. No
wallet, hosted credentials, indexes, arbitrary flags or external listeners.
"""
from contextlib import contextmanager
import hashlib
import http.client
import json
import os
from pathlib import Path
import re
import signal
import socket
import stat
import subprocess
import sys
import threading
import time

# Cross-checked by prepare.py against the independently pinned source,
# proving-keys.lock and reproducible build pins before installing any files.
PROVER = (48_237_146, 'a7c63e3d9b107600387db6bcdf2860de206de82bfed427b6b4772f2b2e7e3b25')
KEYS = {
    'transfer_eddsa_ring_1_2.key': (90_975_788, '7c1279993d4dbf7001fb53d772aaedd5e3298cc921c07172007d7a1aa1b073fe'),
    'transfer_ring_1_2.key': (9_278_456, '4b8aef1041505021e293579fdb44b68a3d045b86a1136632b0b80e87ab33c858'),
    'transfer_ring_2_4.key': (17_437_749, 'dcf605014f0f692c266fb0fc6d8c00e6ed314fdf44aa08ef3b0260aaa7c860ce'),
    'transfer_ring_3_4.key': (25_460_471, '173e11da31931b66f3819e7dd5620de68560655faf88de9439e272ddaa4566e7'),
}
NAMES = sorted(k.removesuffix('.key') for k in KEYS)
PRELOAD = 'transfer-eddsa-ring:1:2,transfer-ring:1:2,transfer-ring:2:4,transfer-ring:3:4'
ADDRESS = '127.0.0.1'
PORT, METRICS = 3001, 9998
LIMIT = 1 << 20


def require(condition):
    if not condition:
        raise ValueError('Local SPP check failed')


def safe(info):
    require(info.st_uid in (0, os.geteuid()) and not info.st_mode & 0o6022)


def check_file(path, pin, executable=False):
    size, expected = pin
    require(stat.S_ISREG(path.lstat().st_mode))
    fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
    with os.fdopen(fd, 'rb') as src:
        info = os.fstat(fd)
        safe(info)
        require(stat.S_ISREG(info.st_mode) and info.st_nlink == 1 and info.st_size == size)
        require(not executable or os.access(path, os.X_OK))
        sha = hashlib.sha256()
        while size:
            data = src.read(min(size, LIMIT))
            require(data)
            sha.update(data)
            size -= len(data)
        require(not src.read(1) and sha.hexdigest() == expected)


def verify(root):
    require(root.is_absolute() and root == root.resolve(strict=True))
    for folder, names in ((root, {'prover', 'keys'}), (root / 'keys', set(KEYS))):
        info = folder.lstat()
        safe(info)
        require(stat.S_ISDIR(info.st_mode) and {f.name for f in folder.iterdir()} == names)
    check_file(root / 'prover', PROVER, executable=True)
    for name, pin in KEYS.items():
        check_file(root / 'keys' / name, pin)


def command(root):
    cmd = [str(root / 'prover'), 'start', '--require-optimized-build', '--server-only',
           '--auto-download=false', '--legacy-prove-paths=false', '--keys-dir', str(root / 'keys') + '/',
           '--prover-address', f'{ADDRESS}:{PORT}', '--metrics-address', f'{ADDRESS}:{METRICS}',
           '--preload-circuits', PRELOAD, '--transfer-concurrency', '1']
    for name in NAMES:
        cmd.extend(['--serve', name])
    return cmd


def unique(items):
    result = {}
    for key, value in items:
        require(key not in result)
        result[key] = value
    return result


def get(path):
    client = http.client.HTTPConnection(ADDRESS, PORT, timeout=4)
    try:
        client.request('GET', path)
        response = client.getresponse()
        data = response.read(LIMIT + 1)
        require(response.status == 200 and len(data) <= LIMIT)
        if path != '/ready':
            return json.loads(data, object_pairs_hook=unique)
    finally:
        client.close()


def metadata(health, catalog):
    require(health['status'] == 'ok' and health['indexed'] is False
            and sorted(health['keys']) == NAMES
            and sorted(health['circuits']) == ['transfer-eddsa-ring', 'transfer-ring'])
    # The catalog describes all known circuits. Only /health keys are served.
    by_name = unique((row['name'], row['artifacts']) for row in catalog['keys'])
    for name, pin in KEYS.items():
        require(name.removesuffix('.key') not in by_name)
        rows = [r for r in by_name[name] if r['format'] == 'gnark']
        require(len(rows) == 1 and type(rows[0]['size']) is int
                and (rows[0]['size'], rows[0]['sha256']) == pin)


def drain(pipe, loaded, failed):
    # Discard request logs in memory. Keep only startup status bits.
    with pipe:
        while line := pipe.readline(65_537):
            if len(line) > 65_536 or b'gnark version (binary) mismatch' in line:
                failed.set()
            if b'Successfully preloaded all keys' in line:
                clean = re.sub(rb'\x1b\[[0-9;]*m', b'', line)
                if re.search(rb'\bcount=4\b', clean):
                    loaded.set()
                else:
                    failed.set()
    failed.set()


def isolation():
    require(sys.platform == 'linux' and os.geteuid() != 0)
    require({name for _, name in socket.if_nameindex()} == {'lo'})
    for port in (PORT, METRICS):
        with socket.socket() as test:
            test.bind((ADDRESS, port))


@contextmanager
def active(root):
    isolation()
    verify(root)
    env = dict(PATH='/usr/bin:/bin', GOMAXPROCS='4', HOME='/nonexistent', TMPDIR='/tmp')
    proc = subprocess.Popen(command(root), cwd=root, env=env, stdin=subprocess.DEVNULL,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    loaded, failed = threading.Event(), threading.Event()
    reader = threading.Thread(target=drain, args=(proc.stdout, loaded, failed), daemon=True)
    try:
        reader.start()
        deadline = time.monotonic() + 120
        while not loaded.wait(0.25):
            require(not failed.is_set() and proc.poll() is None and time.monotonic() < deadline)
        get('/ready')
        metadata(get('/health'), get('/proving-keys'))
        require(proc.poll() is None and not failed.is_set())
        yield proc
        require(proc.poll() is None and not failed.is_set())
    finally:
        if proc.poll() is None:
            proc.terminate()
            try:
                proc.wait(timeout=8)
            except subprocess.TimeoutExpired:
                proc.kill()
                proc.wait()
        if reader.ident is not None:
            reader.join(timeout=3)


def notify_ready(path):
    # The system manager supplies a filesystem datagram socket. Abstract
    # Unix addresses cannot cross this service's private network namespace.
    address = Path(path)
    require(address.is_relative_to('/run') and '..' not in address.parts)
    with socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM) as channel:
        channel.settimeout(3)
        require(channel.sendto(b'READY=1', str(address)) == 7)


def managed_bundle(root):
    require(root == Path('/opt/ghost-spp'))
    # Production files belong to the administrator. The unprivileged prover
    # can read them but cannot swap an executable or key under its own name.
    for path in (*root.parents, root, root / 'keys', root / 'prover',
                 *(root / 'keys' / name for name in KEYS)):
        info = path.lstat()
        require(info.st_uid == 0 and not stat.S_ISLNK(info.st_mode))
        safe(info)
        if path.is_relative_to(root):
            require(info.st_gid == 0 and not info.st_mode & 0o7222)
            expected = 0o444 if path.name in KEYS else 0o555
            require(stat.S_IMODE(info.st_mode) == expected)
    require('security.capability' not in os.listxattr(root / 'prover', follow_symlinks=False))


def stop(*_):
    raise SystemExit(0)


if __name__ == '__main__':
    os.umask(0o077)
    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)
    try:
        managed = sys.argv[1:] == ['--systemd']
        require(len(sys.argv) == 2)
        root = Path('/opt/ghost-spp') if managed else Path(sys.argv[1])
        if managed:
            managed_bundle(root)
        with active(root) as child:
            if managed:
                notify_ready(os.environ['NOTIFY_SOCKET'])
            else:
                print('SPP v1.1 ready on private loopback. Four local routes only. Release blocked.', flush=True)
            child.wait()
    except (OSError, ValueError, KeyError, TypeError, RecursionError, http.client.HTTPException,
            subprocess.SubprocessError, RuntimeError):
        sys.exit('Local SPP failed. Check the bundle and private network namespace.')
