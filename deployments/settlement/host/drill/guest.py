"""Private PID 1 child of the synthetic QEMU guest. Never run on a host."""
import hashlib
import json
import os
from pathlib import Path
import pwd
import re
import stat
import subprocess
import sys
import uuid

sys.path.insert(0, '/opt/ghost-bootstrap')
import bootstrap as b
import fee

require = b.require
IDS = ['vol-' + c * 17 for c in '123']
TARGET = 'vol-' + '4' * 17
MIB = 1 << 20
SIZES = (1280 * MIB, 1280 * MIB, 128 * MIB)
HOST = 'Ghost disposable NVMe drill'
BOOT = Path('/proc/sys/kernel/random/boot_id')
RAW_INVENTORY, RAW_RUN = b.inventory, b.run


def stage(name):
    print('GHOST_STAGE', name, file=sys.stderr, flush=True)


def inventory():
    # Keep lsblk and all the bootstrap's pin checks. Only translate a verified
    # QEMU test model into the EBS model expected by resolve().
    rows = RAW_INVENTORY()
    disks = [row for row in rows if row['type'] == 'disk' and row['name'].startswith('nvme')]
    require(len(disks) == (3 if 'ghost_pin=fresh' in Path('/proc/cmdline').read_text() else 4), 'nvme_count')
    for row in disks:
        name = row['name']
        require(re.fullmatch(r'nvme[0-9]+n1', name), 'nvme_name')
        ctrl = Path('/sys/class/nvme') / name[:-2]
        serial = (ctrl / 'serial').read_text().strip()
        require((ctrl / 'model').read_text().strip() == 'QEMU NVMe Ctrl' and
                row['model'].strip() == 'QEMU NVMe Ctrl' and
                serial in [i.replace('-', '') for i in IDS + [TARGET]] and
                row['serial'].strip() == serial, 'not_synthetic')
        row['model'] = 'Amazon Elastic Block Store'
    return disks


def devices():
    rows = inventory()
    plan = []
    for identity, size, mount in zip(IDS, SIZES, b.MOUNTS):
        device, number = b.resolve(rows, identity, size)
        plan.append(dict(ebs=identity, bytes=size, mount=mount, device=device, number=number,
                         uuid=str(uuid.uuid4())))
    require(len({d['number'] for d in plan}) == 3, 'aliased_devices')
    return plan


def as_user(name, *args):
    user = pwd.getpwnam(name)
    require(user.pw_uid > 0 and user.pw_gid > 0, 'unprivileged')
    return RAW_RUN('/usr/bin/python3', '-I', '-B', *args, user=user.pw_uid, group=user.pw_gid,
                   extra_groups=(), env={})


def dispatch(*args, plan=None, **kwargs):
    # This initramfs has no PAM database. Check the real bootstrap command
    # and run its read-only equivalent under the worker UID before preparing
    # the same two filesystems through the existing-host entry point.
    if args[0] == '/usr/sbin/runuser':
        require(plan and not kwargs, 'unexpected_initialization')
        expected = ['/usr/sbin/runuser', '-u', 'ghost', '--', '/usr/bin/python3', '-I', '-B',
                    '/opt/ghost-bootstrap/prepare_storage.py', 'pair', '--prepare',
                    '--min-free-bytes', '1073741824']
        for flag, disk in zip(('--source', '--target'), plan[:2], strict=True):
            expected.extend([flag, disk['mount'], flag + '-device', disk['device'],
                             flag + '-id', disk['uuid'].replace('-', '')])
        require(args == tuple(expected), 'pair_arguments')
        stage('prepare')
        dry = as_user('ghost', *(arg for arg in args[7:] if arg != '--prepare'))
        require(json.loads(dry)['result'] == 'pair_checked', 'pair_check')
        result = existing_mounts(plan)
        require(result.pop('signer_started') is False, 'unexpected_signer')
        return json.dumps(result)
    if args == ('/usr/bin/systemctl', 'daemon-reload'):
        return ''
    require(args[0] in ('/usr/sbin/useradd', '/usr/bin/lsblk', '/usr/sbin/mkfs.ext4',
                        '/usr/bin/mount', '/usr/bin/systemd-tmpfiles'), 'unexpected_command')
    if args[0] != '/usr/bin/lsblk':
        stage(Path(args[0]).name.replace('.', '_').replace('-', '_'))
    return RAW_RUN(*args, **kwargs)


def identifier(disk):
    return str(uuid.UUID(RAW_RUN('/usr/sbin/blkid', '-p', '-s', 'UUID', '-o', 'value',
                                disk['device']).strip()))


def check_path(path, owner, mode, group=None):
    info = path.lstat()
    require(stat.S_ISDIR(info.st_mode) and stat.S_IMODE(info.st_mode) == mode
            and info.st_uid == pwd.getpwnam(owner).pw_uid
            and info.st_gid == pwd.getpwnam(group or owner).pw_gid, 'ownership')


def check_mounts(plan, fresh):
    stage('permissions')
    require(pwd.getpwnam('ghost').pw_uid != pwd.getpwnam('ghost-signer').pw_uid, 'shared_user')
    for i, d in enumerate(plan):
        mount = Path(d['mount'])
        require(os.path.ismount(mount) and mount.stat().st_dev == d['number']
                and identifier(d) == d['uuid'], 'mount_identity')
        row, = [l.split() for l in Path('/proc/self/mountinfo').read_text().splitlines()
                if l.split()[4] == str(mount)]
        require(row[3] == '/' and row[row.index('-') + 1] == 'ext4'
                and set(b.OPTIONS.split(',')) <= set(row[5].split(',')), 'mount_options')
        owner = 'ghost-signer' if i == 2 else 'ghost'
        check_path(mount, owner, 0o700)
        if i < 2:
            require((mount / 'ghost/volume-id').read_text() == d['uuid'].replace('-', '') + '\n',
                    'worker_volume_id')
        if i < 2 and fresh:
            result = as_user('ghost', '/opt/ghost-bootstrap/qualify_volume.py', '--mount', str(mount),
                             '--volume-id', d['uuid'].replace('-', ''), '--min-free-bytes', str(1 << 30))
            require(json.loads(result)['result'] == 'child_exit_probe_passed', 'qualification')
    # Both denials must come from the kernel with the actual guest UIDs.
    for name, denied in [('ghost', plan[2]['mount']), ('ghost-signer', plan[0]['mount']),
                         ('ghost-signer', plan[1]['mount'])]:
        as_user(name, '-c', '''
import os,sys
try: os.listdir(sys.argv[1])
except PermissionError: sys.exit(0)
sys.exit(1)
''', denied)


def record(plan, first, archive):
    # Bind the sealed archive to all three disk identities and a separate
    # signer marker. The runner holds this digest across the forced reset.
    h = hashlib.sha256(archive.encode())
    h.update(fee.evidence())
    for i, d in enumerate(plan):
        h.update((d['ebs'] + d['uuid']).encode('ascii'))
        if i < 2:
            continue
        value = as_user('ghost-signer', '-c', '''
import hashlib,os,sys
sys.path.insert(0, '/opt/ghost-bootstrap')
import guard
parent = os.open(sys.argv[1], guard.DIR)
guard.owned(parent, True)
if sys.argv[2] == 'write':
    guard.write_synced(parent, 'drill', os.urandom(64))
fd = os.open('drill', guard.READ, dir_fd=parent)
guard.owned(fd, False)
data = os.read(fd, 65)
if len(data) != 64: sys.exit(1)
print(hashlib.sha256(data).hexdigest())
''', d['mount'], 'write' if first else 'read')
        h.update(value.encode('ascii'))
    return h.hexdigest()


def existing_mounts(plan):
    # This initramfs has devtmpfs but no udev daemon. Recreate only the UUID
    # links for the three synthetic disks. The helper also probes each node.
    stage('existing_mounts')
    links = Path('/dev/disk/by-uuid')
    links.mkdir(parents=True)
    for disk in plan:
        require(identifier(disk) == disk['uuid'], 'guest_uuid')
        (links / disk['uuid']).symlink_to('../../' + Path(disk['device']).name)
    proof = Path('/run/ghost-proof')
    proof.mkdir(mode=0o700)
    account = pwd.getpwnam('ghost')
    os.chown(proof, account.pw_uid, account.pw_gid)

    # Exercise the same metadata-only inventory a non-root operator uses.
    line = as_user('ghost', '/opt/ghost-amm/ops/settlement/runtime/host_check.py', '--existing')
    prefix, data = line.strip().split(' ', 1)
    facts = json.loads(data)
    require(prefix == 'GHOST_HOST' and facts['release'] == 'BLOCKED'
            and facts['distinct_devices'] is True and facts['proof_scratch'] == 'private_tmpfs'
            and facts['block_devices']['fixed_disks'] >= 3, 'host_inventory')

    def invoke(order, write, expected):
        argv = ['/usr/bin/python3', '-I', '-B', '-S',
                '/opt/ghost-amm/deployments/settlement/host/existing.py']
        for role, d in zip(('state', 'vault', 'signer'), order, strict=True):
            argv += ['--' + role + '-uuid', d['uuid']]
        if write:
            argv.append('--prepare')
        call = subprocess.run(argv, env={}, capture_output=True, timeout=90)
        row = json.loads(call.stdout)
        require(call.returncode == (2 if expected == 'refused' else 0)
                and not call.stderr and row['result'] == expected and row['release'] == 'BLOCKED'
                and not any(row[k] for k in ('worker_started', 'signer_started',
                                             'release_authorized', 'production_storage_qualified')),
                'existing_' + expected)
        return row

    invoke([plan[1], plan[0], plan[2]], True, 'refused')
    invoke(plan, False, 'pair_checked')
    require(all(set(os.listdir(d['mount'])) == {'lost+found'} for d in plan), 'read_only')
    row = invoke(plan, True, 'pair_prepared')
    invoke(plan, True, 'refused')
    return row


def first_boot(plan):
    stage('setup')
    b.run = lambda *args, **kwargs: dispatch(*args, plan=plan, **kwargs)
    try:
        b.setup(plan)
    finally:
        b.run = dispatch
    report = json.loads(Path('/root/ghost-inventory.json').read_text())
    require(report['volumes'] == plan and report['preparation']['result'] == 'pair_prepared'
            and report['preparation']['release'] == 'BLOCKED', 'inventory_record')
    require(Path('/etc/fstab').read_text().split() == ' '.join(
        f'UUID={d["uuid"]} {d["mount"]} ext4 {b.OPTIONS},nofail 0 2' for d in plan
    ).split(), 'fstab')
    for path in ('ghost-proof', 'ghost-worker-secrets', 'ghost-signer-secrets'):
        check_path(Path('/run') / path, 'ghost-signer' if 'signer' in path else 'ghost', 0o700)
    check_path(Path('/run/ghost-fee-signer'), 'ghost-signer', 0o2750, 'ghost')


def second_boot(plan):
    stage('retained_refusal')
    # No disk can be treated as blank. Never offer these to mkfs again.
    for d in plan:
        try:
            b.check(d)
        except RuntimeError as err:
            require(str(err) == 'nonblank or short read', 'unexpected_rejection')
        else:
            raise RuntimeError('retained_accepted')
        d['uuid'] = identifier(d)
    for name in ('ghost', 'ghost-signer'):
        dispatch('/usr/sbin/useradd', '--system', '--user-group', '--no-create-home',
                 '--shell', '/usr/sbin/nologin', name)
    stage('journal_replay')
    for d in plan:
        Path(d['mount']).mkdir(mode=0o700)
        dispatch('/usr/bin/mount', '-t', 'ext4', '-o', b.OPTIONS, d['device'], d['mount'])


def main():
    require(os.geteuid() == 0 and os.getppid() == 1 and
            Path('/sys/class/dmi/id/product_name').read_text().strip() == HOST, 'guest_only')
    pin, = [arg[10:] for arg in Path('/proc/cmdline').read_text().split() if arg.startswith('ghost_pin=')]
    require(pin == 'fresh' or re.fullmatch('[0-9a-f]{64}', pin), 'pin')
    os.umask(0o077)
    b.inventory, b.run = inventory, dispatch
    stage('inventory')
    plan = devices()
    if pin == 'fresh':
        first_boot(plan)
    else:
        second_boot(plan)
    check_mounts(plan, pin == "fresh")
    stage('records')
    ids = [d['uuid'].replace('-', '') for d in plan[:2]]
    if pin == 'fresh':
        stage('fee_authorization')
        fee.exercise(as_user, True, ids)
        stage('seal')
        archive = as_user('ghost', '/cold.py', 'seal', *ids).strip()
    else:
        archive = hashlib.sha256(Path(plan[1]['mount'], 'ghost/work/snapshot-00000000000000000001.gcm').read_bytes()).hexdigest()
    require(re.fullmatch('[a-f0-9]{64}', archive), 'archive_pin')
    digest = record(plan, pin == 'fresh', archive)
    require(pin in ('fresh', digest), 'readback')
    if pin != 'fresh':
        stage('fee_restart')
        fee.exercise(as_user, False, ids)
        stage('restore')
        RAW_RUN('/bin/busybox', 'umount', plan[0]['mount'])
        node, number = b.resolve(inventory(), TARGET, 128 * MIB)
        mount = '/srv/ghost-restore'
        disk = dict(ebs=TARGET, bytes=128 * MIB, mount=mount, device=node, number=number, uuid=str(uuid.uuid4()))
        b.check(disk)
        Path(mount).mkdir(mode=0o700)
        b.initialize(disk, pwd.getpwnam('ghost'))
        target_id = disk['uuid'].replace('-', '')
        as_user('ghost', '/opt/ghost-bootstrap/prepare_storage.py', '--mount', mount, '--expected-device',
                node, '--volume-id', target_id, '--min-free-bytes', '1048576')
        require(as_user('ghost', '/cold.py', 'restore', *ids, target_id, archive).strip() == 'seven_verified',
                'restore_result')
    print(uuid.UUID(BOOT.read_text().strip()).hex, digest)


if __name__ == '__main__':
    main()
