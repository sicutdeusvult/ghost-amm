"""One bounded mainnet pilot, with a separate cold-recovery path and no automatic restart."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from contextlib import contextmanager
import hashlib
import json
import os
from pathlib import Path
import pwd
import re
import resource
import signal
import socket
import stat
import subprocess
import sys
import time

from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PublicKey

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent), str(HERE.parent / 'backup')]
import admission
import artifacts
import guard
from guard import require
from intent import u64, digest32
import limits
import observer
import snapshot

CONFIG = Path('/etc/ghost')
RELEASE = Path('/opt/ghost')
DISK = Path('/srv/ghost-state')
VAULT = Path('/srv/ghost-vault')
PROOF = Path('/run/ghost-proof')
WORK = DISK / 'ghost/work'
CREDS = Path('/run/ghost-worker-secrets')
SIGNER = '/run/ghost-fee-signer/signer.sock'
RPC = 'https://' + observer.HOSTS[0] + '/'
FLOOR = 1 << 30
MAX_DOC = 1 << 20
DOMAIN = b'ghost-settlement-release-v1\x00'
FIELDS = frozenset('schema genesis program mint market bps fee_payer service_identity service_address signer_cap '
                   'expires_unix least_fee min_balance max_balance source_id vault_id pins policy '
                   'report_sha256'.split())


LOCAL = HERE.parents[2] / 'tools/local-spp'
BUNDLE = Path('/opt/ghost-spp')
LOCAL_SOCKET = Path('/run/ghost-spp.sock')
LOCAL_UNITS = ('ghost-local-spp.service', 'ghost-spp-proxy.socket', 'ghost-spp-proxy.service')


def local_profile():
    """Only these public digests can be bound into the two-party signed v2 plan."""
    files = [LOCAL / 'serve.py', *(LOCAL / 'units' / name for name in LOCAL_UNITS)]
    return dict(backend='local-spp-v11', pool=observer.pool.V11, pool_sha256=observer.pool.V11_SHA,
                prover_sha256='526975d30d18bd06bddb89712f857e3edbcf5edfceb54f92ea48cfabc1927ef8',
                keys=dict(observer.pool.V11_KEYS),
                services={p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in files})


def local_install(proving):
    """Check root-owned immutable files before connecting to the prover."""
    for parent in BUNDLE.parents:
        artifacts._entry(parent, ancestor=True)
    for folder, names in [(BUNDLE, {'prover','keys'}), (BUNDLE / 'keys', set(proving['keys']))]:
        require(artifacts._entry(folder) and {p.name for p in folder.iterdir()} == names, 'prover_layout')
    files = {BUNDLE / 'prover':proving['prover_sha256']}
    files.update({BUNDLE / 'keys' / k:v for k,v in proving['keys'].items()})
    for path, digest in files.items():
        require(not artifacts._entry(path) and path.stat().st_size <= 100_000_000
                and artifacts.digest(path) == digest, 'prover_files')


def local_socket():
    artifacts._entry(LOCAL_SOCKET.parent, ancestor=True)
    info = LOCAL_SOCKET.lstat()
    require(stat.S_ISSOCK(info.st_mode) and info.st_uid == os.geteuid()
            and stat.S_IMODE(info.st_mode) == 0o600 and info.st_nlink == 1, 'prover_socket')


def fixed(name):
    """Only public configuration, under separately provisioned root trust."""
    path = CONFIG / name
    for parent in path.parents:
        artifacts._entry(parent, ancestor=True)
    require(not artifacts._entry(path) and 0 < path.stat().st_size <= MAX_DOC, 'release_file')
    return path.read_bytes()


def verify(raw, report, keys, signatures):
    require(len(keys) == len(signatures) == 2 and keys[0] != keys[1], 'independent_keys')
    for key, signature in zip(keys, signatures):
        Ed25519PublicKey.from_public_bytes(key).verify(signature, DOMAIN + raw)
    return parse_release(raw, report)


def parse_release(raw, report):
    """Validate the plan and evidence binding only. Never authorize from this result."""
    plan = json.loads(raw.decode('ascii'), object_pairs_hook=snapshot.unique, parse_constant=observer._invalid)
    require(type(plan) is dict and type(plan.get('schema')) is int
            and plan['schema'] in (1, 2), 'wrong_release')
    local = plan['schema'] == 2
    require(plan.keys() == (FIELDS | {'proving'} if local else FIELDS)
            and plan['program'] == admission._PROGRAM and plan['genesis'] == admission._MAINNET,
            'wrong_release')
    if local:
        require(plan['proving'] == local_profile(), 'wrong_local_prover')
    require(report and hashlib.sha256(report).hexdigest() == plan['report_sha256'], 'wrong_report')
    ids = [plan[k] for k in ('program', 'mint', 'market', 'fee_payer', 'service_identity')]
    require(all(map(admission._identity, ids)) and len(set(ids)) == len(ids), 'invalid_identity')
    require(all(u64(plan[k]) for k in ('signer_cap', 'expires_unix', 'least_fee', 'min_balance',
                                       'max_balance', 'bps'))
            and plan['signer_cap'] <= 10000 and plan['min_balance'] <= plan['max_balance']
            and plan['bps'] in (200, 300, 400), 'bad_bounds')
    require(type(plan['service_address']) is str and re.fullmatch('[a-f0-9]{198}', plan['service_address'])
            and plan['service_address'] != '0'*198, 'bad_viewer')
    require(snapshot.volume_id(plan['source_id']) and snapshot.volume_id(plan['vault_id'])
            and plan['source_id'] != plan['vault_id'], 'bad_storage')
    require(type(plan['pins']) is dict and plan['pins'].keys() == artifacts.PINS
            and all(map(digest32, plan['pins'].values())), 'bad_pins')
    args = plan['policy']
    require(type(args) is dict and type(args['participants']) is list, 'bad_policy')
    scope = snapshot.scope_sha256(plan['genesis'], plan['market'], hashlib.sha256(raw).hexdigest())
    policy = limits.Policy(scope_sha256=scope, **{**args, 'participants':tuple(args['participants'])})
    return plan, policy


def approval():
    roles = ('reviewer', 'owner')
    raw = fixed('release.json')
    plan, policy = verify(raw, fixed('review.txt'), [fixed(r + '.pub') for r in roles],
                          [fixed(r + '.sig') for r in roles])
    return raw, plan, policy


def active(report, policy, *, profile=observer.pool.SNAPSHOT):
    # A v1 release can only refer to the archived pool. Selecting the new
    # profile requires an independently signed schema-2 plan and local binary.
    require(profile in (observer.pool.SNAPSHOT, observer.pool.V11)
            and report.get('profile') == profile, 'unsupported_worker_profile')
    require(report['healthy'] is True and report['state'] == 'active'
            and report['activated'] is True and report['paused'] is False
            and report['authority_rail'] is False and report['error'] is None
            and set(report['providers']) == set(observer.HOSTS), 'mainnet_inactive')
    slots = [item['slot'] for item in report['providers'].values()]
    require(all(u64(s) and ((s >= observer.pool.V11_DEPLOYED) == (profile == observer.pool.V11))
                and policy.first_slot <= s < policy.end_slot for s in slots), 'pilot_window')
    return min(slots), max(slots)


def balances(plan, low, high):
    def balance(host):
        bank = observer._read(host, 'getMultipleAccounts', [[plan['fee_payer']], dict(
            commitment='finalized', encoding='base64', minContextSlot=low)])
        acct, = bank['value']
        require(low <= bank['context']['slot'] <= high + observer.MAX_SPREAD
                and acct['owner'] == '1' * 32 and acct['executable'] is False
                and acct['data'] == ['', 'base64'] and u64(acct['lamports'])
                and plan['min_balance'] <= acct['lamports'] <= plan['max_balance'], 'fee_balance')
        return acct['lamports']
    with ThreadPoolExecutor(max_workers=2) as pool:
        a, b = pool.map(balance, observer.HOSTS)
    require(a == b, 'balance_disagreement')


def authorize(request, path, policy, low, high):
    """Do not release outstanding exposure based solely on a worker response."""
    require(type(request) is list and request, 'bad_request')
    if request == ['check']:
        return True
    kind, slot, *fields = request
    require(u64(slot) and low <= slot <= high + observer.MAX_SPREAD
            and policy.first_slot <= slot < policy.end_slot, 'stale_worker')
    if kind in ('maintenance', 'window'):
        last, = fields
        return u64(last) and slot <= last <= min(slot + 32, policy.end_slot)
    if kind == 'refund':
        participant, expiry = fields
        return participant in policy.participants and u64(expiry) and expiry < slot
    require(kind == 'fill', 'unknown_request')
    order, participant, amount, expiry = fields
    # Leave a full refund window after the final possible order expiry.
    if participant not in policy.participants or not u64(expiry) or not slot < expiry <= policy.end_slot - 65:
        return False
    if not u64(amount) or amount > policy.per_order:
        return False
    try:
        limits.reserve(path, policy, slot, order, participant, amount, expiry)
    except guard.Hold as exc:
        if str(exc) in ('intake_closed', 'participant_limit', 'outstanding_limit', 'aggregate_limit',
                        'order_conflict', 'ledger_full'):
            return False
        raise
    return True


def receive(channel, count):
    buf = bytearray()
    while len(buf) < count:
        more = channel.recv(count - len(buf))
        require(more, 'worker_disconnected')
        buf.extend(more)
    return bytes(buf)


def serve(channel, check, path, policy):
    while True:
        size = int.from_bytes(receive(channel, 4), 'big')
        require(0 < size <= 1024, 'request_size')
        request = json.loads(receive(channel, size).decode('ascii'), parse_constant=observer._invalid)
        low, high = check()
        answer = authorize(request, path, policy, low, high)
        channel.sendall(bytes([answer]))


def free(disk):
    v = os.fstatvfs(disk)
    require(v.f_bavail * v.f_frsize >= FLOOR, 'low_space')


def monitor(raw, plan, policy, disk):
    # The slot window is short. Share only one recent finalized snapshot between
    # consecutive pre-proof, pre-sign and pre-submit checks on the same worker.
    checked = None
    def check():
        nonlocal checked
        start = time.monotonic()
        require(fixed('release.json') == raw and not os.path.lexists(CONFIG / 'STOP'), 'release_revoked')
        require(os.path.samestat(os.fstat(disk), DISK.stat()), 'disk_changed')
        free(disk)
        if checked is None or start - checked[0] >= 5:
            if plan['schema'] == 2:
                local_socket()
                low, high = active(observer.observe(), policy, profile=plan['proving']['pool'])
            else:
                low, high = active(observer.observe(), policy)
            balances(plan, low, high)
            require(time.monotonic() - start < 10, 'slow_observation')
            checked = start, low, high
        require(int(time.time()) < plan['expires_unix'], 'authorization_expired')
        return checked[1:]
    return check


@contextmanager
def volumes(plan, launch):
    # Lock both qualified volumes during initial provisioning. Never clear a
    # prior writer barrier, guess current state, or start on a restored disk.
    with guard._checked(VAULT, plan['vault_id'], FLOOR, 'initial') as (vault, _):
        with guard._checked(DISK, plan['source_id'], FLOOR, 'initial') as (disk, base):
            require(os.fstat(vault).st_dev != os.fstat(disk).st_dev, 'same_device')
            def initialize(policy):
                require(launch, 'read_only')
                guard.write_synced(base, guard.PENDING, guard.BARRIER)
                (WORK / 'store').mkdir(0o700)
                delivery = WORK / 'delivery'
                delivery.mkdir(0o700)
                fd = os.open(delivery, guard.DIR)
                try:
                    guard.write_synced(fd, 'genesis', admission._MAINNET.encode('ascii'))
                finally:
                    os.close(fd)
                limits.initialize(WORK / 'limits', policy)
            yield disk, initialize


def scratch():
    require(len(Path('/proc/swaps').read_text().splitlines()) == 1, 'swap_enabled')
    for path in (PROOF, CREDS):
        require(path.resolve(strict=True) == path, 'scratch_path')
        fd = os.open(path, guard.DIR)
        try:
            guard.owned(fd, True)
            mid = guard.mount_id(fd)
            row, = [l.split() for l in Path('/proc/self/mountinfo').read_text().splitlines()
                    if l.split()[0] == mid]
            require(row[row.index('-') + 1] == 'tmpfs', 'scratch_filesystem')
        finally:
            os.close(fd)
    require(not any(PROOF.iterdir()), 'proof_recovery')
    for name in ('door', 'master'):
        info = (CREDS / name).lstat()
        require(stat.S_ISREG(info.st_mode) and info.st_uid == os.geteuid() and info.st_nlink == 1
                and stat.S_IMODE(info.st_mode) in (0o400, 0o600) and info.st_size in (64, 65),
                'missing_credential')


def worker(plan, files, signer_uid, fd):
    args = [files['worker'], CREDS / 'master', files['platform'], files['xark'], files['market'],
            WORK / 'store', str(plan['least_fee']), RPC, 'now', '250', '127.0.0.1:9710',
            '2000', '32', '6', 'local-spp-v11' if plan['schema'] == 2 else 'helius-v1', files['refund'], 'names']
    env = dict(PATH='/usr/bin:/bin', GHOST_CONTROL_FD=str(fd), GHOST_MINT=plan['mint'],
               GHOST_MARKET=plan['market'], GHOST_BPS=str(plan['bps']), GHOST_SIGNER_SOCKET=SIGNER,
               GHOST_SIGNER_UID=str(signer_uid), GHOST_SERVICE_IDENTITY=plan['service_identity'],
               GHOST_ENGINE_SERVICE_ADDRESS=plan['service_address'], GHOST_SIGNER_MINT=plan['mint'],
               GHOST_SIGNER_CAP=str(plan['signer_cap']), GHOST_SIGNER_UNTIL=str(plan['expires_unix']),
               GHOST_FEE_PAYER=plan['fee_payer'], GHOST_DOOR_TOKEN_FILE=str(CREDS / 'door'),
               GHOST_PROOF_SCRATCH=str(PROOF), GHOST_DELIVERY_DIR=str(WORK / 'delivery'))
    return args, env


def run(launch):
    require(os.geteuid() != 0 and pwd.getpwuid(os.geteuid()).pw_name == 'ghost', 'worker_uid')
    signer_uid = pwd.getpwnam('ghost-signer').pw_uid
    require(signer_uid not in (0, os.geteuid()), 'signer_uid')
    raw, plan, policy = approval()
    files = artifacts.validate(RELEASE, plan['pins'])
    local = plan['schema'] == 2
    if local:
        require(pwd.getpwnam('ghost-prover').pw_uid not in (0, os.geteuid(), signer_uid), 'prover_uid')
        local_install(plan['proving'])
    scratch()
    with volumes(plan, launch) as (disk, initialize):
        check = monitor(raw, plan, policy, disk)
        check()
        mode = '--check-local-spp-v11' if local else '--check-helius'
        subprocess.run([files['worker'], mode], check=True, timeout=90,
                       env={'PATH':'/usr/bin:/bin'}, stdin=subprocess.DEVNULL)
        check()
        if not launch:
            print('Preflight passed. No writer started.')
            return
        parent, child = socket.socketpair()
        with parent, child:
            args, env = worker(plan, files, signer_uid, child.fileno())
            initialize(policy)
            proc = None
            try:
                proc = subprocess.Popen(args, env=env, pass_fds=(disk, child.fileno()), stdin=subprocess.DEVNULL)
                child.close()
                serve(parent, check, WORK / 'limits', policy)
            finally:
                # A failed exec after initialization must also close intake.
                # Never drop the writer lock while a child could still run.
                if proc is not None:
                    if proc.poll() is None:
                        proc.kill()
                    proc.wait()
                limits.halt(WORK / 'limits', policy)


def main():
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument('action', choices=['observe', 'local-profile', 'check', 'start'])
    action = parser.parse_args().action
    os.umask(0o077)
    resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
    if action == 'local-profile':
        print(json.dumps(local_profile(), sort_keys=True))
        return 0
    if action == 'observe':
        report = observer.observe()
        print(json.dumps(report, sort_keys=True))
        return 0 if report['healthy'] else 2
    def stop(*_):
        raise guard.Hold('operator_stop')
    signal.signal(signal.SIGTERM, stop)
    try:
        run(action == 'start')
    except guard.Hold as exc:
        print('Settlement held', str(exc), file=sys.stderr)
        return 2
    except Exception:
        print('Settlement held. Release, host or worker check failed.', file=sys.stderr)
        return 2
    return 0


if __name__ == '__main__':
    sys.exit(main())
