#!/usr/bin/env bash
# Synthetic data only. Three disposable images on an unprivileged GitHub-hosted runner.
set +x
set -euo pipefail
umask 077
ulimit -c 0
[[ ${GITHUB_ACTIONS:-} == true && ${RUNNER_OS:-} == Linux &&
   ${GHOST_RUNNER_ENVIRONMENT:-} == github-hosted && $EUID -ne 0 &&
   ${RUNNER_TEMP:-} == /* && $RUNNER_TEMP != / && -d $RUNNER_TEMP && -O $RUNNER_TEMP &&
   $(realpath -e -- "$RUNNER_TEMP") == "$RUNNER_TEMP" ]] ||
  { echo 'Requires GitHub-hosted Linux scratch space.' >&2; exit 1; }

here=$(cd -- "$(dirname -- "$0")" && pwd -P)
/usr/bin/python3 -I -B "$here/test_snapshot.py"
tmp=$(mktemp -d -- "$RUNNER_TEMP/ghost-cold.XXXXXXXX")
cleanup() {
  local rc=$? role
  trap - EXIT INT TERM HUP
  for role in source vault target; do
    if mountpoint -q -- "$tmp/$role"; then
      sudo -n /usr/bin/umount -- "$tmp/$role" || exit 1
    fi
    if [[ -d $tmp/$role ]]; then rmdir -- "$tmp/$role" || exit 1; fi
    rm -f -- "$tmp/$role.img"
  done
  rmdir -- "$tmp"
  exit "$rc"
}
trap cleanup EXIT
trap 'exit 1' INT TERM HUP

for role in source vault target; do
  image="$tmp/$role.img"
  mnt="$tmp/$role"
  mkdir -- "$mnt"
  (set -o noclobber; : >"$image")
  [[ -f $image && ! -L $image && -O $image && $(stat -c %h -- "$image") == 1 ]]
  truncate -s 64M -- "$image"
  /usr/sbin/mkfs.ext4 -q -m 0 -E "root_owner=$EUID:$(id -g)" "$image"
  /usr/sbin/debugfs -w -R "set_inode_field /lost+found uid $EUID" "$image" >/dev/null
  sudo -n /usr/bin/mount -t ext4 -o loop,nosuid,nodev,noexec,rw -- "$image" "$mnt"
  mountpoint -q -- "$mnt" && [[ -O $mnt ]] || exit 1
  chmod 0700 -- "$mnt" "$mnt/lost+found"
  device=$(findmnt --kernel --raw --noheadings --output SOURCE --mountpoint "$mnt")
  [[ $device =~ ^/dev/loop[0-9]+$ ]]
  identity=$(/usr/bin/python3 -I -B -c 'import secrets; print(secrets.token_hex(16))')
  /usr/bin/python3 -I -B "$here/../prepare_storage.py" --mount "$mnt" \
      --expected-device "$device" --volume-id "$identity" --min-free-bytes 1048576
done

# The controller keeps its throwaway key and trusted checkpoint in memory.
# A new process handles each phase. Neither receives the other process's state.
/usr/bin/python3 -I -B - "$here" "$tmp" <<'PY'
import json
import os
from pathlib import Path
import subprocess
import sys

sys.path.insert(0, sys.argv[1])
from test_snapshot import codec, guard, invoke, populate, snap

source, vault, target = [Path(sys.argv[2]) / role for role in ('source', 'vault', 'target')]
source_id, vault_id, target_id = [(m / 'ghost/volume-id').read_text().strip()
                                  for m in (source, vault, target)]
with guard.reserve_writer(source, source_id, 1048576, 'initial'):
    conf = populate(source / 'ghost/work', source_id, vault_id)
key = os.urandom(32)
first = invoke(key, conf, 'seal', '--source', source, '--vault', vault)
assert first.returncode == 0 and not first.stderr
receipt = json.loads(first.stdout)
assert receipt['result'] == 'sealed' and not receipt['release_authorized']
for mount in (source, vault):
    subprocess.run(['/usr/bin/sudo', '-n', '/usr/bin/umount', '--', mount], check=True)
    assert not list(mount.iterdir())
subprocess.run(['/usr/bin/sudo', '-n', '/usr/bin/mount', '-t', 'ext4', '-o',
                'loop,nosuid,nodev,noexec,rw', vault.with_suffix('.img'), vault], check=True)
second = invoke(key, conf, 'restore', '--target', target, '--target-id', target_id,
                '--vault', vault, '--archive-sha256', receipt['archive_sha256'])
assert second.returncode == 0 and not second.stderr
assert json.loads(second.stdout) == dict(result='quarantined', generation=1, files_verified=7,
                                          worker_started=False, release_authorized=False,
                                          release='BLOCKED')
root = target / 'ghost/work/quarantine'
for folder, name, pin in snap.checkpoint(json.dumps(conf).encode()).inventory():
    assert codec.digest((root / folder / name).read_bytes()) == pin
assert (root / 'delivery/pending.json').is_dir() and not list(source.iterdir())
for mode in ('initial', 'restore'):
    try:
        with guard.reserve_writer(target, target_id, 1, mode):
            raise AssertionError('quarantine was writable by a worker')
    except guard.Hold as failure:
        assert str(failure) == 'reconciliation_required'
print('Encrypted seal and cold restore matched seven files on three disposable ext4 images. Release BLOCKED.')
PY
