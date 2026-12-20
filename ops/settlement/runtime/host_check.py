"""Read-only Linux metadata for the supervised worker. No wallet or release inputs."""
from contextlib import contextmanager
import json
import os
from pathlib import Path
import pwd
import re
import resource
import stat

STATE = Path('/srv/ghost-state')
VAULT = Path('/srv/ghost-vault')
JOURNAL = Path('/var/lib/ghost-fee-signer')
SCRATCH = Path('/run/ghost-proof')
FLOOR = 1 << 30
UNAVAILABLE = (OSError, ValueError, IndexError, OverflowError)


@contextmanager
def _directory(path):
    # O_PATH only. Do not list entries, follow symlinks or acquire writer locks.
    if not isinstance(path, Path) or path.anchor != '/' or '..' in path.parts or path == Path('/'):
        raise ValueError
    flags = os.O_PATH | os.O_DIRECTORY | os.O_NOFOLLOW | os.O_CLOEXEC
    fd = os.open('/', flags)
    try:
        for part in path.parts[1:]:
            child = os.open(part, flags, dir_fd=fd)
            os.close(fd)
            fd = child
        yield fd
    finally:
        os.close(fd)


def _mount(fd):
    # Match the open directory's *actual* mount, as guard.verify_mount does.
    info = Path(f'/proc/self/fdinfo/{fd}').read_bytes()
    mid, = re.findall(rb'^mnt_id:\s*([0-9]+)$', info, re.M)
    rows = (line.split() for line in Path('/proc/self/mountinfo').read_bytes().splitlines())
    row, = [r for r in rows if r[0] == mid]
    target = re.sub(rb'\\([0-7]{3})', lambda m: bytes([int(m[1], 8)]), row[4])
    return target, row[3] == b'/', row[row.index(b'-') + 1], b'rw' in row[5].split(b',')


def _owner(info, uid, signer):
    if info.st_mode & 0o022:
        return 'group_or_world_writable'
    if not signer and info.st_uid == 0:
        return 'root'
    if uid is None:
        return 'unknown'
    if info.st_uid != uid:
        return 'unexpected'
    if signer and stat.S_IMODE(info.st_mode) != 0o700:
        return 'not_private'
    return 'service'


def _disk(path, uid, *, signer=False):
    facts = dict(layout='unknown', filesystem='unknown', writable=None, owner='unknown', free_1gib=None)
    if path is None:
        facts['layout'] = 'not_requested'
        return facts, None
    device = None
    opened = False
    try:
        with _directory(path) as fd:
            opened = True
            info = os.fstat(fd)
            facts['owner'] = _owner(info, uid, signer)
            target, full, fs, writable = _mount(fd)
            facts['filesystem'] = {b'ext4': 'ext4', b'xfs': 'xfs'}.get(fs, 'other')
            if target != os.fsencode(path):
                facts['layout'] = 'not_mount'
            elif not full:
                facts['layout'] = 'managed_subdirectory'
            elif info.st_dev == os.stat('/').st_dev:
                facts['layout'] = 'system_device'
            else:
                facts['layout'] = 'dedicated'
                device = info.st_dev
            v = os.fstatvfs(fd)
            facts['writable'] = writable and not (v.f_flag & os.ST_RDONLY)
            facts['free_1gib'] = v.f_frsize * v.f_bavail >= FLOOR
    except FileNotFoundError:
        if not opened:
            facts['layout'] = 'missing'
    except UNAVAILABLE:
        pass
    return facts, device


def _scratch(uid):
    opened = False
    try:
        with _directory(SCRATCH) as fd:
            opened = True
            info = os.fstat(fd)
            _, _, fs, rw = _mount(fd)
            if fs != b'tmpfs' or not rw:
                return 'requires_writable_tmpfs'
            if uid is None:
                return 'unknown'
            if info.st_uid != uid or stat.S_IMODE(info.st_mode) != 0o700:
                return 'requires_worker_private'
            return 'private_tmpfs'
    except FileNotFoundError:
        return 'unknown' if opened else 'missing'
    except UNAVAILABLE:
        return 'unknown'


def _account(name):
    try:
        uid = pwd.getpwnam(name).pw_uid
        return ('present', uid) if uid > 0 else ('root', None)
    except KeyError:
        return 'missing', None
    except UNAVAILABLE:
        return 'unknown', None


def _swap():
    try:
        with Path('/proc/swaps').open('rb') as stream:
            if stream.readline().split() == [b'Filename', b'Type', b'Size', b'Used', b'Priority']:
                return 'enabled' if stream.read(1) else 'disabled'
    except UNAVAILABLE:
        pass
    return 'unknown'


def inspect(render_mount=None):
    """Fixed labels and booleans only. No path, UID or device numbers leave the probe."""
    worker, uid = _account('ghost')
    signer, peer = _account('ghost-signer')
    if uid is not None:
        worker = 'current' if uid == os.geteuid() else 'other_account'
        if peer is not None:
            signer = 'distinct' if uid != peer else 'same_uid'
    state, a = _disk(STATE, uid)
    vault, b = _disk(VAULT, uid)
    journal, c = _disk(JOURNAL, peer, signer=True)
    render, _ = _disk(render_mount, os.geteuid())
    try:
        soft, _ = resource.getrlimit(resource.RLIMIT_MEMLOCK)
        memlock = 'unlimited' if soft == resource.RLIM_INFINITY else 'limited'
    except UNAVAILABLE:
        memlock = 'unknown'
    system = os.uname()
    supported = (system.sysname, system.machine) == ('Linux', 'x86_64')
    return dict(schema=1, platform='linux_x86_64' if supported else 'other',
                worker_identity=worker, signer_identity=signer,
                swap=_swap(), memlock=memlock, proof_scratch=_scratch(uid), state=state,
                vault=vault, signer_journal=journal, render_disk=render,
                distinct_devices=None if None in (a, b, c) else len({a, b, c}) == 3,
                release='BLOCKED', production_storage_qualified=False, worker_started=False)


if __name__ == '__main__':
    print(json.dumps(inspect(), sort_keys=True))
