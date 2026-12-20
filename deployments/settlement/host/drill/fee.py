"""Offline QEMU fixture only. No user keys, RPC, transaction output or approval."""
import hashlib
import os
from pathlib import Path
import pwd
import resource
import socket
import subprocess
import sys
import time

# These public test identities are derived from repeated bytes in fee_client.rs.
MINT = '3uWi9x2SRpmjztkpkr2WWeBoVq3exjXG2YfDWLvm8KsQ'
MARKET = '7msgGz41r1SsPACuLa6JaRqbg4djDjYPaqcqiHpsntbG'
PAYER = 'CLgkj2ReAC27sKejYBrF63qVv1664RotByq5nnedp7bk'
IDENTITY = 'AXpjjXMdauu4qWDs8V3Hmzmcmpsj2ER6wKbii6VYioB8'
PAYEE = '8eb8b3e33869d8433bd331217ae6b0bc34b77d61d740604035d0a3282e8b0982'
SOCKET = Path('/run/ghost-fee-signer/signer.sock')
JOURNAL = Path('/var/lib/ghost-fee-signer/reservations')
LIMITS = Path('/srv/ghost-state/ghost/work/limits')
SIGNER = '/usr/bin/ghost-fee-signer'
BASE = dict(GHOST_SIGNER_MINT=MINT, GHOST_FEE_PAYER=PAYER, GHOST_SIGNER_SOCKET=str(SOCKET),
            GHOST_SIGNER_UNTIL='1767229200', GHOST_SIGNER_CAP='2')


def check(ok):
    if not ok:
        raise RuntimeError('invalid offline fee rehearsal')


def guest():
    check(Path('/sys/class/dmi/id/product_name').read_text().strip() == 'Ghost disposable NVMe drill'
          and {name for _, name in socket.if_nameindex()} == {'lo'}
          and 1767225600 <= time.time() < 1767225765)


def evidence():
    # Bind the signer and limits journals to the runner-held restart receipt.
    journal = JOURNAL.read_bytes()
    check(len(journal) == 32 + 64)
    return hashlib.sha256(journal + (LIMITS / 'limits.v1').read_bytes()).digest()


def supervise(first, policy):
    """Unprivileged ghost process. Only the slot sample and policy are test fixtures."""
    guest()
    sys.path.insert(0, '/opt/ghost-bootstrap/runtime')
    import supervisor as s
    signer = pwd.getpwnam('ghost-signer').pw_uid
    check(os.geteuid() == pwd.getpwnam('ghost').pw_uid != signer and os.geteuid() > 0)
    check(not os.access('/run/ghost-signer-secrets/seed', os.R_OK) and not os.access(JOURNAL, os.R_OK))
    os.umask(0o077)
    if first:
        s.limits.initialize(LIMITS, policy)
    parent, child = socket.socketpair()
    with parent, child:
        parent.settimeout(45)
        env = dict(BASE, GHOST_SERVICE_IDENTITY=IDENTITY, GHOST_MARKET=MARKET, GHOST_BPS='300',
                   GHOST_MINT=MINT, GHOST_SIGNER_UID=str(signer), GHOST_CONTROL_FD=str(child.fileno()),
                   GHOST_DOOR_TOKEN_FILE=str(s.CREDS / 'door'))
        args = ['/usr/bin/ghost-test-client', '--exact', 'fee_client::socket_roundtrip',
                '--ignored', '--test-threads=1']
        with subprocess.Popen(args, pass_fds=(child.fileno(),), env=env, stdin=subprocess.DEVNULL,
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT) as proc:
            child.close()
            try:
                s.serve(parent, lambda: (100, 102), LIMITS, policy)
            except s.guard.Hold as exc:
                check(str(exc) == 'worker_disconnected')
            data, _ = proc.communicate(timeout=10)
            check(proc.returncode == 0 and b'test result: ok. 1 passed' in data)
    if first:
        s.limits.halt(LIMITS, policy)
    check(s.limits.inspect(LIMITS, policy) == s.limits.Snapshot(1, 1, 1000000, 1000000, True, 104))
    print('limits_verified')


def exercise(as_user, first, ids):
    """Run the actual signer on a journal owned only by the synthetic signer UID."""
    guest()
    check(os.geteuid() == 0 and os.getppid() == 1)
    worker, signer = (pwd.getpwnam(n) for n in ('ghost', 'ghost-signer'))
    check(0 not in (worker.pw_uid, signer.pw_uid) and worker.pw_uid != signer.pw_uid)
    # The guest boots from a new initramfs. Recreate only volatile paths.
    if not first:
        for folder, owner, group, mode in [
            ('ghost-signer-secrets', signer, signer, 0o700),
            ('ghost-worker-secrets', worker, worker, 0o700),
            ('ghost-fee-signer', signer, worker, 0o2750),
        ]:
            path = Path('/run') / folder
            path.mkdir(mode=0o700)
            os.chown(path, owner.pw_uid, group.pw_gid)
            path.chmod(mode)
    for name, account, byte in [('ghost-worker-secrets/master', worker, 42),
                                ('ghost-worker-secrets/door', worker, 46),
                                ('ghost-signer-secrets/seed', signer, 45)]:
        path = Path('/run') / name
        with path.open('xb') as f:
            os.fchmod(f.fileno(), 0o400)
            os.fchown(f.fileno(), account.pw_uid, account.pw_gid)
            f.write((bytes([byte]) * 32).hex().encode('ascii'))
    # Private offline guest only. Both real binaries enforce mlockall.
    resource.setrlimit(resource.RLIMIT_MEMLOCK, (256 << 20, 256 << 20))
    env = dict(BASE, GHOST_WORKER_UID=str(worker.pw_uid), GHOST_SIGNER_JOURNAL=str(JOURNAL))
    options = dict(user=signer.pw_uid, group=signer.pw_gid, extra_groups=(), env=env,
                   stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL)
    if first:
        subprocess.run([SIGNER, '--initialize'], check=True, timeout=15, **options)
    check(JOURNAL.stat().st_size == (32 if first else 96))
    with subprocess.Popen([SIGNER, '--serve'], **options) as daemon:
        try:
            end = time.monotonic() + 15
            while not SOCKET.is_socket():
                check(daemon.poll() is None and time.monotonic() < end)
                time.sleep(0.05)
            check(as_user('ghost', '/cold.py', 'fill' if first else 'replay', *ids).strip() == 'limits_verified')
            check(daemon.poll() is None and JOURNAL.stat().st_size == (96 if first else 160))
        finally:
            daemon.kill()
            daemon.wait(timeout=10)
