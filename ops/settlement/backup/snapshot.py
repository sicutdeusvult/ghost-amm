"""Cold backup of stopped Ghost worker state. Restore only into quarantine."""
from contextlib import contextmanager, ExitStack
from dataclasses import dataclass
import json
import os
from pathlib import Path
import re
import resource
import stat
import sys
from types import SimpleNamespace

from cryptography.exceptions import InvalidTag
from cryptography.hazmat.primitives.ciphers.aead import AESGCM

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import admission
import guard
from guard import require
import host_volume
from intent import digest32, u64
import limits
import restore_drill as codec
import storage_monitor as monitor

FOLDERS = ('delivery', 'store', 'limits')
MAX_ARCHIVE = codec.MAX_BYTES + codec.NONCE + codec.TAG
MAX_CHECKPOINT = 1024 * 1024


def volume_id(value):
    return type(value) is str and re.fullmatch('[a-f0-9]{32}', value) and value != '0' * 32


def scope_sha256(genesis, market, release_sha256):
    require(genesis == admission._MAINNET and admission._identity(market)
            and market not in (admission._MAINNET, admission._PROGRAM)
            and digest32(release_sha256), 'checkpoint_scope')
    return codec.digest(json.dumps(['ghost-mainnet-v1', genesis, market, release_sha256],
                                   separators=(',', ':')).encode('ascii'))


def unique(pairs):
    result = dict(pairs)
    require(len(result) == len(pairs), 'duplicate_field')
    return result


@dataclass(frozen=True, repr=False)
class Review:
    """Storage-only identity. Never usable as a synthetic order admission."""
    market: str
    policy: limits.Policy
    limits_sha256: str
    archives: tuple
    genesis = admission._MAINNET


@dataclass(frozen=True, repr=False)
class Checkpoint:
    generation: int
    source_id: str
    vault_id: str
    review: Review
    store: tuple
    aad: bytes

    @property
    def name(self):
        return f'snapshot-{self.generation:020d}.gcm'

    def inventory(self):
        yield 'delivery', 'genesis', codec.digest(self.review.genesis.encode('ascii'))
        for wire, pin in self.review.archives:
            yield 'delivery', f'finalized-{wire}.json', pin
        for name, pin in self.store:
            yield 'store', name, pin
        yield 'limits', limits.STATE, self.review.limits_sha256


def checkpoint(raw):
    """Parse only independently trusted controller data. Never consult the vault."""
    require(0 < len(raw) <= MAX_CHECKPOINT, 'checkpoint_size')
    data = json.loads(raw.decode('ascii'), object_pairs_hook=unique)
    require(type(data) is dict and set(data) == {
        'schema', 'generation', 'source_id', 'vault_id', 'genesis', 'market', 'release_sha256',
        'policy', 'limits_sha256', 'archives', 'store'}, 'checkpoint_fields')
    require(type(data['schema']) is int and data['schema'] == 1 and u64(data['generation'])
            and volume_id(data['source_id']) and volume_id(data['vault_id'])
            and data['source_id'] != data['vault_id'], 'checkpoint_identity')
    scope = scope_sha256(data['genesis'], data['market'], data['release_sha256'])
    require(digest32(data['limits_sha256']), 'checkpoint_limits')
    archives, store = data['archives'], data['store']
    require(type(archives) is dict and len(archives) <= limits.MAX_ORDERS
            and all(digest32(k) and digest32(v) for k, v in archives.items())
            and type(store) is dict and set(store) == guard.STATE
            and all(map(digest32, store.values())), 'checkpoint_inventory')
    policy = data['policy']
    require(type(policy) is dict and type(policy['participants']) is list, 'policy_format')
    parsed = limits.Policy(**{**policy, 'participants': tuple(policy['participants'])})
    require(parsed.scope_sha256 == scope, 'policy_scope')
    review = Review(data['market'], parsed, data['limits_sha256'], tuple(sorted(archives.items())))
    aad = json.dumps(['ghost-worker-snapshot-v1', admission._PROGRAM, data],
                     sort_keys=True, separators=(',', ':')).encode('ascii')
    return Checkpoint(data['generation'], data['source_id'], data['vault_id'],
                      review, tuple(sorted(store.items())), aad)


def same_directory(parent, name, fd):
    guard.owned(fd, True)
    require(guard.mount_id(fd) == guard.mount_id(parent) and
            os.path.samestat(os.fstat(fd), os.stat(name, dir_fd=parent, follow_symlinks=False)),
            'directory_changed')


def check_volume(vol, held, extra=0):
    monitor.locked(vol.disk)
    monitor.locked(vol.work)
    with host_volume.directory(vol.mount) as live:
        info = os.fstat(live)
        require(guard.verify_mount(vol.mount, live) == guard.mount_id(vol.disk)
                and os.path.samestat(info, os.fstat(vol.disk)) and info.st_uid in (0, os.geteuid())
                and not info.st_mode & 0o022, 'mount_changed')
    names = set(os.listdir(vol.disk))
    require(names <= {'ghost', 'lost+found'}, 'unexpected_volume_entries')
    if 'lost+found' in names:
        info = os.stat('lost+found', dir_fd=vol.disk, follow_symlinks=False)
        require(stat.S_ISDIR(info.st_mode) and info.st_uid in (0, os.geteuid())
                and not info.st_mode & 0o022 and info.st_dev == os.fstat(vol.disk).st_dev,
                'unexpected_volume_entries')
    same_directory(vol.disk, 'ghost', vol.base)
    same_directory(vol.base, 'work', vol.work)
    expected = {'volume-id', 'work'} | ({guard.PENDING} if held else set())
    require(set(os.listdir(vol.base)) == expected and
            codec._read(vol.base, 'volume-id', 33) == (vol.identity + '\n').encode('ascii'),
            'layout_changed')
    if held:
        require(codec._read(vol.base, guard.PENDING, 128) == guard.BARRIER, 'missing_barrier')
    free = os.fstatvfs(vol.work)
    require(not free.f_flag & os.ST_RDONLY and free.f_favail > 0 and
            free.f_bavail * free.f_frsize >= vol.floor + extra, 'capacity')


@contextmanager
def volume(mount, identity, floor, held=False):
    require(volume_id(identity) and u64(floor), 'volume_configuration')
    with guard._volume(mount, identity, review=held) as (disk, base, _), \
            codec._directory(base, 'work') as work:
        vol = SimpleNamespace(mount=mount, identity=identity, floor=floor,
                              disk=disk, base=base, work=work)
        check_volume(vol, held)
        yield vol


def separate(a, b):
    require(a.mount != b.mount and a.mount not in b.mount.parents and b.mount not in a.mount.parents
            and os.fstat(a.disk).st_dev != os.fstat(b.disk).st_dev, 'same_or_nested_volume')


def latest(vault):
    generation = 0
    for name in os.listdir(vault.work):
        match = re.fullmatch(r'snapshot-([0-9]{20})\.gcm', name)
        require(match and u64(int(match[1])), 'vault_layout')
        fd = os.open(name, guard.READ, dir_fd=vault.work)
        try:
            info = guard.owned(fd, False)
            require(guard.mount_id(fd) == guard.mount_id(vault.work)
                    and codec.NONCE + codec.TAG < info.st_size <= MAX_ARCHIVE, 'vault_entry')
        finally:
            os.close(fd)
        generation = max(generation, int(match[1]))
    return generation


def store_format(fd):
    for name, pattern in [('addresses.txt', rb'[0-9a-fA-F]{198}'),
                          ('claims.txt', rb'[0-9a-fA-F]{64} (creator|platform)')]:
        raw = codec._read(fd, name, codec.MAX_BYTES)
        if raw:
            rows = raw[:-1].split(b'\n')
            require(raw.endswith(b'\n') and all(re.fullmatch(pattern, r) for r in rows)
                    and len({r.lower() for r in rows}) == len(rows), 'invalid_snapshot_lines')
    codec._read(fd, 'journal.tsv', codec.MAX_BYTES).decode('utf-8')


def state(root, folders, cp, held=False):
    require(set(os.listdir(root)) == set(FOLDERS) | ({guard.PENDING} if held else set()),
            'unknown_worker_entry')
    for name, fd in folders.items():
        monitor.locked(fd)
        same_directory(root, name, fd)
    # Includes exact genesis, market, receipt hashes, frame chain, journal
    # shape, complete store inventory and a replay of the halted limits ledger.
    data = codec._snapshot(folders, cp)
    store_format(folders['store'])
    return data


def validate(cp, key):
    require(type(key) is bytes and len(key) == 32 and any(key), 'key_format')
    # Also protect importers against manually assembled checkpoints that
    # disagree with the authenticated inventory, names or generation.
    require(type(cp) is Checkpoint and type(cp.aad) is bytes and
            len(cp.aad) <= MAX_CHECKPOINT + 128, 'checkpoint_size')
    fields = json.loads(cp.aad.decode('ascii'), object_pairs_hook=unique)
    raw = json.dumps(fields[2], sort_keys=True, separators=(',', ':')).encode('ascii')
    require(checkpoint(raw) == cp, 'checkpoint_changed')


def seal(source, vault, cp, key, floor):
    """No plaintext staging and no writes to the stopped worker."""
    validate(cp, key)
    with volume(source, cp.source_id, floor, held=True) as src, \
            volume(vault, cp.vault_id, floor) as dst, ExitStack() as locks:
        separate(src, dst)
        require(latest(dst) < cp.generation, 'generation_conflict')
        folders = {f: locks.enter_context(codec._directory(src.work, f)) for f in FOLDERS}
        data = state(src.work, folders, cp)
        nonce = os.urandom(codec.NONCE)
        blob = nonce + AESGCM(key).encrypt(nonce, data, cp.aad)
        check_volume(dst, False, len(blob))
        guard.write_synced(dst.work, '.sealing', blob)
        require(codec._read(dst.work, '.sealing', MAX_ARCHIVE) == blob, 'archive_write')
        require(state(src.work, folders, cp) == data, 'source_changed')
        check_volume(src, True)
        check_volume(dst, False)
        codec._publish(dst.work, b'.sealing', cp.name.encode('ascii'))
        require(latest(dst) == cp.generation and codec._read(dst.work, cp.name, MAX_ARCHIVE) == blob,
                'archive_readback')
        check_volume(dst, False)
        return codec.digest(blob)


def restore(vault, target, target_id, cp, key, floor, expected):
    validate(cp, key)
    require(target_id not in (cp.source_id, cp.vault_id) and digest32(expected), 'restore_configuration')
    with volume(vault, cp.vault_id, floor) as src, volume(target, target_id, floor) as dst:
        separate(src, dst)
        require(latest(src) == cp.generation and not os.listdir(dst.work), 'restore_layout')
        blob = codec._read(src.work, cp.name, MAX_ARCHIVE)
        require(codec.digest(blob) == expected, 'archive_changed')
        data = AESGCM(key).decrypt(blob[:codec.NONCE], blob[codec.NONCE:], cp.aad)
        files = codec._unpack(data, cp)
        check_volume(dst, False, len(data))
        # The mount guard must block every restart even after a crash mid-copy.
        guard.write_synced(dst.base, guard.PENDING, guard.BARRIER)
        with codec._directory(dst.work, '.restoring', create=True) as stage, ExitStack() as locks:
            guard.write_synced(stage, guard.PENDING, guard.BARRIER)
            folders = {f: locks.enter_context(codec._directory(stage, f, create=True)) for f in FOLDERS}
            for folder, name, raw in files:
                guard.write_synced(folders[folder], name, raw)
            require(state(stage, folders, cp, held=True) == data, 'restore_readback')
            os.mkdir('pending.json', mode=0o700, dir_fd=folders['delivery'])
            os.fsync(folders['delivery'])
            os.fsync(stage)
            check_volume(src, False)
            check_volume(dst, True)
            codec._publish(dst.work, b'.restoring', b'quarantine')
            same_directory(dst.work, 'quarantine', stage)
            require(os.listdir(dst.work) == ['quarantine'] and
                    set(os.listdir(stage)) == {*FOLDERS, guard.PENDING} and
                    codec._read(stage, guard.PENDING, 128) == guard.BARRIER, 'quarantine_layout')
            with codec._directory(folders['delivery'], 'pending.json') as block:
                require(not os.listdir(block), 'delivery_hold')
            for folder, fd in folders.items():
                same_directory(stage, folder, fd)
                names = {name for f, name, _ in files if f == folder}
                if folder == 'delivery':
                    names.add('pending.json')
                require(set(os.listdir(fd)) == names, 'quarantine_inventory')
            for folder, name, raw in files:
                require(codec._read(folders[folder], name, len(raw)) == raw, 'quarantine_readback')
            check_volume(dst, True)
        return len(files)


def receive(fd, limit):
    # Anonymous pipes only. Never accept a key or confidential manifest in
    # argv, the environment, a file in the backup set or terminal input.
    require(fd > 2 and stat.S_ISFIFO(os.fstat(fd).st_mode)
            and re.fullmatch(r'pipe:\[[0-9]+\]', os.readlink(f'/proc/self/fd/{fd}')), 'input_pipe')
    with os.fdopen(fd, 'rb') as stream:
        raw = stream.read(limit + 1)
    require(0 < len(raw) <= limit, 'input_size')
    return raw


def run(args):
    require(args.key_fd != args.checkpoint_fd, 'input_descriptors')
    key = receive(args.key_fd, 32)
    cp = checkpoint(receive(args.checkpoint_fd, MAX_CHECKPOINT))
    if args.action == 'seal':
        pin = seal(args.source, args.vault, cp, key, args.min_free_bytes)
        return dict(result='sealed', archive_sha256=pin, generation=cp.generation)
    count = restore(args.vault, args.target, args.target_id, cp, key,
                    args.min_free_bytes, args.archive_sha256)
    return dict(result='quarantined', files_verified=count, generation=cp.generation)


def main():
    os.umask(0o077)
    parser = monitor.Options(description=__doc__, allow_abbrev=False)
    commands = parser.add_subparsers(dest='action', required=True)
    for action in ('seal', 'restore'):
        cmd = commands.add_parser(action, allow_abbrev=False)
        cmd.add_argument('--vault', type=Path, required=True)
        cmd.add_argument('--min-free-bytes', required=True, type=int)
        cmd.add_argument('--key-fd', required=True, type=int)
        cmd.add_argument('--checkpoint-fd', required=True, type=int)
        if action == 'seal':
            cmd.add_argument('--source', required=True, type=Path)
        else:
            cmd.add_argument('--target', required=True, type=Path)
            cmd.add_argument('--target-id', required=True)
            cmd.add_argument('--archive-sha256', required=True)
    try:
        resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
        result = run(parser.parse_args())
    except (guard.Hold, OSError, InvalidTag, TypeError, ValueError, OverflowError,
            KeyError, IndexError, RecursionError):
        result = dict(result='refused')
    print(json.dumps(dict(**result, worker_started=False, release_authorized=False, release='BLOCKED')))
    return 2 if result['result'] == 'refused' else 0


if __name__ == '__main__':
    sys.exit(main())
