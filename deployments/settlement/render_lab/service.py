"""Render-only synthetic exercise. No RPC, transaction, production secrets or release switch."""
import base64
from contextlib import contextmanager, ExitStack
from functools import partial
import hmac
import json
import os
from pathlib import Path
import re
import signal
import sys
import tempfile
import threading

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import channel
from channel import require
import recovery
import signing

ROOT = HERE.parents[2]
MOUNT = recovery.MOUNT
BUNDLE = ROOT / '.lab-bundle'
ROUTES = {'transfer_eddsa_ring_1_2.key', 'transfer_ring_1_2.key',
          'transfer_ring_2_4.key', 'transfer_ring_3_4.key'}
STATUS = dict(synthetic=True, release='BLOCKED', production_storage_qualified=False,
              release_authorized=False, funded_trading=False, transactions_submitted=0)


def emit(event, **details):
    print(json.dumps(dict(event=event, **STATUS, **details), sort_keys=True), flush=True)


def secret(key):
    value = os.environ.pop('LAB_' + key.upper() + '_KEY')
    require(re.fullmatch(r'[A-Za-z0-9+/_-]{43}=?', value))
    encoded = value.rstrip('=') + '='
    raw = base64.b64decode(encoded, altchars=b'-_', validate=True)
    require(encoded.encode() in (base64.b64encode(raw), base64.urlsafe_b64encode(raw)))
    require(len(raw) == 32 and raw != bytes(32))
    return raw


def address(role):
    name = os.environ['LAB_' + role.upper() + '_HOST']
    # Use Render's single-label hostname from a service reference. No arbitrary URL.
    require(role in channel.ROLES and re.fullmatch('ghost-lab-' + role + '(-[a-z0-9]+)*', name)
            and len(name) <= 63)
    return name, channel.PORT


def check_proofs(result):
    fields = dict(synthetic=True, proofs_verified=4, alternate_statements_rejected=4,
                  hosted_proof_requests=0, release='BLOCKED', release_authorized=False)
    require(type(result) is dict and result.keys() == fields.keys() | {'proof_sha256'})
    require(all(type(result[k]) is type(v) and result[k] == v for k, v in fields.items()))
    pins = result['proof_sha256']
    require(type(pins) is dict and pins.keys() == ROUTES and len(set(pins.values())) == 4
            and all(type(x) is str and re.fullmatch('[a-f0-9]{64}', x) for x in pins.values()))
    return dict(proofs_verified=4, alternate_statements_rejected=4,
                hosted_proof_requests=0, proof_sha256=pins)


def state_checks(root, signer, vault, backup_key, expected=None):
    custody = signing.exercise(signer, expected)
    # Loss or substitution of the separate signer must also invalidate the
    # worker's previous receipts, even if the worker has been restarted.
    identity = bytes.fromhex(custody['signer_id'])
    bound = hmac.digest(backup_key, b'ghost-lab/receipt/v1\0' + identity, 'sha256')
    restored = recovery.exercise(root, vault, bound)
    require(restored['encrypted_files_verified'] == 7 and restored['rollback_rejected']
            and restored['changed_archive_rejected'] and restored['quarantine_verified'])
    return dict(signer=custody, recovery=restored)


@contextmanager
def scratch_services(revision, parent=None):
    """Ephemeral local mode for CI. Cannot read Render configuration or production disks."""
    with ExitStack() as stack:
        tmp = Path(stack.enter_context(tempfile.TemporaryDirectory(dir=parent))).resolve()
        # Signing material stays off the managed data disk even in loopback mode.
        signer = Path(stack.enter_context(tempfile.TemporaryDirectory())).resolve()
        if parent is not None:
            require(tmp.parent == parent and not signer.is_relative_to(parent.parent))
        roots = [tmp / 'worker', signer / 'signer', tmp / 'vault']
        for root in roots:
            root.mkdir(mode=0o700)
        calls = {}
        for role, callback in [('signer', partial(signing.respond, roots[1])),
                               ('vault', partial(recovery.vault, roots[2]))]:
            link = channel.Link(role, revision, os.urandom(32))
            calls[role] = stack.enter_context(channel.local_service(link, callback))
        yield roots[0], calls


def scratch(parent=None):
    with scratch_services('0' * 40, parent) as (root, calls):
        key = os.urandom(32)
        first = state_checks(root, calls['signer'], calls['vault'], key)
        again = state_checks(root, calls['signer'], calls['vault'], key,
                             first['signer']['signer_id'])
        for name in ('signer', 'recovery'):
            require(not first[name]['resumed'] and again[name]['resumed'])
        return dict(**again, local_transport=True, proofs_requested=0)


def worker(revision, stopping):
    keys = {key: secret(key) for key in (*channel.ROLES, 'backup')}
    require(len(set(keys.values())) == len(keys))
    clients = {r: partial(channel.Link(r, revision, keys[r]).call, address(r)) for r in channel.ROLES}
    expected = None
    proof = None
    waiting = 0
    while not stopping.is_set():
        # All operations are fixed test cases. Replay of a completed reservation
        # only verifies the same receipt. Loss of readiness never enables intake.
        try:
            stage = 'state'
            checks = state_checks(MOUNT, clients['signer'], clients['vault'], keys['backup'], expected)
            expected = checks['signer']['signer_id']
            fresh = proof is None
            if fresh:
                stage = 'prover'
                proof = check_proofs(clients['prover']({'op': 'prove_all'}))
            emit('render_lab_passed' if fresh else 'storage_rechecked', revision=revision,
                 **checks, **(proof if fresh else {}))
            waiting = 0
            stopping.wait(300)
        except (ConnectionError, TimeoutError, OSError) as exc:
            # Render can start the worker before its peers. Bound retries and
            # never include endpoint data, packets or exception text in logs.
            waiting += 1
            emit('peer_unavailable', stage=stage, attempt=waiting, kind=type(exc).__name__)
            require(waiting <= 60)
            stopping.wait(15)


def measured(role, handler, request):
    """Only authenticated calls reach this point. Never log inputs or exceptions."""
    try:
        return handler(request)
    except Exception as exc:
        emit('operation_failed', role=role, kind=type(exc).__name__)
        raise


def private(role, revision, stopping):
    link = channel.Link(role, revision, secret(role))
    require(os.environ.get('PORT', str(channel.PORT)) == str(channel.PORT))
    with ExitStack() as stack:
        if role == 'prover':
            import proving
            handler = stack.enter_context(proving.backend(BUNDLE))
        else:
            recovery.check_mount(MOUNT)
            allowed = signing.FOLDER if role == 'signer' else recovery.VAULT
            require(set(os.listdir(MOUNT)) <= {allowed})
            handler = partial(signing.respond if role == 'signer' else recovery.vault, MOUNT)
        server = stack.enter_context(channel.PrivateServer(
            ('0.0.0.0', channel.PORT), link, partial(measured, role, handler)))
        emit('private_ready', role=role, revision=revision)
        while not stopping.is_set():
            server.handle_request()


def run():
    os.umask(0o077)
    require(os.geteuid() and len(sys.argv) == 2)
    role = sys.argv[1]
    if role == 'local':
        emit('local_transport_passed', **scratch())
        return
    require(role in ('worker', *channel.ROLES) and os.environ.get('RENDER') == 'true')
    require(os.environ.get('RENDER_SERVICE_TYPE') == ('worker' if role == 'worker' else 'pserv'))
    require(re.fullmatch('ghost-lab-' + role + '(-[a-z0-9]+)*',
                         os.environ.get('RENDER_SERVICE_NAME', '')))
    revision = os.environ['RENDER_GIT_COMMIT']
    require(re.fullmatch('[a-f0-9]{40}', revision))
    stopping = threading.Event()
    for sig in (signal.SIGTERM, signal.SIGINT):
        signal.signal(sig, lambda *_: stopping.set())
    if role == 'worker':
        worker(revision, stopping)
    else:
        private(role, revision, stopping)
    emit('stopped', role=role)


if __name__ == '__main__':
    try:
        run()
    except Exception as exc:
        emit('render_lab_failed', kind=type(exc).__name__)
        sys.exit(1)
