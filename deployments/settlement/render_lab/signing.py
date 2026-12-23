"""One synthetic reservation. No transaction, wallet, payment or caller-provided bytes."""
from contextlib import ExitStack
import fcntl
import hashlib
import os
from pathlib import Path
import re
import stat
import sys

from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey, Ed25519PublicKey

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / 'ops/settlement'))
import guard
from guard import require
from storage_monitor import locked

FOLDER = 'synthetic-signer-v1'
CHALLENGE = b'\xffGhostAMM/Render/LAB/1\x00fixture=fill\x00reservation=1\x00test-only'


def respond(root: Path, request: dict) -> dict:
    """Reserve once, sync before replying and return the saved receipt on an exact retry."""
    if (type(request) is not dict or set(request) != {'op', 'intent', 'slot'}
            or request['op'] != 'reserve' or request['intent'] not in ('fill', 'refund')
            or type(request['slot']) is not int or request['slot'] != 1):
        return {'refused': 'policy'}
    require(os.geteuid() and root.is_absolute() and root != Path('/') and '..' not in root.parts,
            'lab_root')
    with ExitStack() as stack:
        def opened(name, flags, parent=None):
            fd = os.open(name, flags, dir_fd=parent)
            stack.callback(os.close, fd)
            return fd

        disk = opened('/', guard.DIR)
        for part in root.parts[1:]:
            disk = opened(part, guard.DIR, disk)
        fresh = False
        if request['intent'] == 'fill':
            if FOLDER not in os.listdir(disk):
                require(not os.listdir(disk), 'signer_wrong_disk')
            try:
                os.mkdir(FOLDER, 0o700, dir_fd=disk)
                fresh = True
            except FileExistsError:
                pass
        elif FOLDER not in os.listdir(disk):
            return {'refused': 'policy'}

        folder = opened(FOLDER, guard.DIR, disk)
        fcntl.flock(folder, fcntl.LOCK_EX | fcntl.LOCK_NB)
        info = os.fstat(folder)
        require(guard.mount_id(folder) == guard.mount_id(disk) and info.st_uid == os.geteuid(),
                'signer_folder')
        # Render can propagate setgid to a new child. Never chmod existing entries.
        if fresh and stat.S_IMODE(info.st_mode) == 0o2700 and not os.listdir(folder):
            os.fchmod(folder, 0o700)
        guard.owned(folder, True)

        def read(name, size):
            fd = opened(name, guard.READ, folder)
            require(guard.owned(fd, False).st_size == size and guard.mount_id(fd) == guard.mount_id(folder),
                    'signer_file')
            data = os.read(fd, size + 1)
            require(len(data) == size, 'signer_read')
            return data

        if fresh:
            require(not os.listdir(folder), 'signer_collision')
            fixture = Ed25519PrivateKey.generate()
            guard.write_synced(folder, 'fixture', fixture.private_bytes_raw())
            guard.write_synced(folder, 'pending', fixture.sign(CHALLENGE))
            os.rename('pending', 'receipt', src_dir_fd=folder, dst_dir_fd=folder)
        # Incomplete writes always stop the drill, including a missing ledger.
        require(set(os.listdir(folder)) == {'fixture', 'receipt'}, 'signer_inventory')
        public = Ed25519PrivateKey.from_private_bytes(read('fixture', 32)).public_key()
        signature = read('receipt', 64)
        public.verify(signature, CHALLENGE)
        # A previous invocation may have stopped immediately after rename.
        # Even cached replies must observe both completed directory syncs.
        os.fsync(folder)
        os.fsync(disk)
        locked(folder)
        require(os.path.samestat(info, (root / FOLDER).lstat()), 'signer_changed')
        if request['intent'] != 'fill':
            return {'refused': 'duplicate'}
        return dict(public=public.public_bytes_raw().hex(), signature=signature.hex(),
                    resumed=not fresh, reservations=1)


def exercise(call, expected_id=None) -> dict:
    """The client receives only a public synthetic receipt and can pin a prior identity."""
    intent = dict(op='reserve', intent='fill', slot=1)
    first = call(intent.copy())
    require(type(first) is dict and set(first) == {'public', 'signature', 'resumed', 'reservations'}
            and type(first['resumed']) is bool and type(first['reservations']) is int
            and first['reservations'] == 1
            and type(first['public']) is str and re.fullmatch('[a-f0-9]{64}', first['public'])
            and type(first['signature']) is str and re.fullmatch('[a-f0-9]{128}', first['signature']),
            'signer_reply')
    public = bytes.fromhex(first['public'])
    Ed25519PublicKey.from_public_bytes(public).verify(bytes.fromhex(first['signature']), CHALLENGE)
    signer_id = hashlib.sha256(public).hexdigest()
    require(expected_id is None or (first['resumed'] and signer_id == expected_id), 'signer_replaced')
    retry = call(intent.copy())
    require(retry == dict(first, resumed=True) and retry['resumed'] is True
            and type(retry['reservations']) is int, 'signer_retry')
    require(call(dict(intent, intent='refund')) == {'refused': 'duplicate'}, 'signer_duplicate')
    require(call(dict(intent, slot=2)) == {'refused': 'policy'}, 'signer_policy')
    return dict(synthetic=True, signer_id=signer_id, reservations=1, retry_verified=True,
                duplicate_rejected=True, policy_rejected=True, resumed=first['resumed'])
