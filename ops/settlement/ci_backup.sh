#!/usr/bin/env bash
# GitHub-hosted Linux only. Exercise a clean detach on two disposable filesystems.
set +x
set -euo pipefail
umask 077
ulimit -c 0

fail() { printf '%s\n' "$1" >&2; exit 1; }

[[ ${GITHUB_ACTIONS:-} == true && ${RUNNER_OS:-} == Linux &&
   ${GHOST_RUNNER_ENVIRONMENT:-} == github-hosted && $EUID -ne 0 ]] ||
    fail 'Refusing outside an unprivileged GitHub-hosted Linux job.'
[[ ${RUNNER_TEMP:-} == /* && $RUNNER_TEMP != / && -d $RUNNER_TEMP && -O $RUNNER_TEMP &&
   $(realpath -e -- "$RUNNER_TEMP") == "$RUNNER_TEMP" ]] ||
    fail 'Runner scratch directory unavailable.'

here=$(cd -- "$(dirname -- "$0")" && pwd -P)
# Use the distro package on the hosted runner, no third-party package index.
if ! /usr/bin/python3 -I -B -c 'from cryptography.hazmat.primitives.ciphers.aead import AESGCM'; then
    sudo -n /usr/bin/apt-get update -qq
    sudo -n /usr/bin/apt-get install -y --no-install-recommends python3-cryptography
fi
/usr/bin/python3 -I -B "$here/test_prepare_storage.py"
/usr/bin/python3 -I -B "$here/test_backup_drill.py"
tmp=$(mktemp -d -- "$RUNNER_TEMP/ghost-backup.XXXXXXXX")
pid=''
cleanup() {
    local rc=$? role
    trap - EXIT INT TERM HUP
    if [[ -n $pid ]]; then
        kill -TERM "$pid" 2>/dev/null || true
        wait "$pid" 2>/dev/null || true
    fi
    for role in source target; do
        if mountpoint -q -- "$tmp/$role"; then
            sudo -n /usr/bin/umount -- "$tmp/$role" ||
                fail 'Scratch mount still busy. Aborting cleanup.'
        fi
        if [[ -d $tmp/$role ]]; then
            rmdir -- "$tmp/$role" || fail 'Scratch mount point still in use.'
        fi
    done
    # Remove only named scratch files. The kernel manages the loop devices.
    rm -f -- "$tmp/source.img" "$tmp/target.img" "$tmp/in" "$tmp/report" "$tmp/check"
    rmdir -- "$tmp"
    exit "$rc"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP

attach() {
    local image="$tmp/$1.img" mnt="$tmp/$1"
    [[ -f $image && ! -L $image && -O $image && $(stat -c %h -- "$image") == 1 ]] ||
        fail 'Invalid scratch image.'
    sudo -n /usr/bin/mount -t ext4 -o loop,nosuid,nodev,noexec,rw -- "$image" "$mnt"
    mountpoint -q -- "$mnt" && [[ -O $mnt ]] || fail 'Scratch mount failed verification.'
}
new_id() { /usr/bin/python3 -I -B -c 'import secrets; print(secrets.token_hex(16))'; }
create_volume() {
    local image="$tmp/$1.img" mnt="$tmp/$1" device
    mkdir -- "$mnt"
    (set -o noclobber; : >"$image")
    [[ -f $image && ! -L $image && -O $image && $(stat -c %h -- "$image") == 1 ]] ||
        fail 'Invalid scratch file.'
    truncate -s 64M -- "$image"
    /usr/sbin/mkfs.ext4 -q -m 0 -E "root_owner=$EUID:$(id -g)" "$image"
    # Prepare the disposable image as the runner user before mounting. ext4
    # can assign lost+found to uid 0 even when root_owner specifies the runner.
    /usr/sbin/debugfs -w -R "set_inode_field /lost+found uid $EUID" "$image" >/dev/null
    attach "$1"
    chmod 0700 -- "$mnt" "$mnt/lost+found"
    # CI alone discovers the node from the newly attached scratch image.
    device=$(findmnt --kernel --raw --noheadings --output SOURCE --mountpoint "$mnt")
    [[ $device =~ ^/dev/loop[0-9]+$ ]] || fail 'Expected a disposable loop device.'
    devices[$1]="$device"
}
declare -A devices
src_id=$(new_id)
dst_id=$(new_id)
create_volume source
create_volume target
pair=(/usr/bin/python3 -I -B "$here/prepare_storage.py" pair
      --source "$tmp/source" --source-device "${devices[source]}" --source-id "$src_id"
      --target "$tmp/target" --target-device "${devices[target]}" --target-id "$dst_id"
      --min-free-bytes 1048576)
"${pair[@]}"
[[ ! -e $tmp/source/ghost && ! -e $tmp/target/ghost ]] || fail 'Read-only check changed layout.'
"${pair[@]}" --prepare

# No keys or worker records pass through this pipe. The child holds the one-use key.
mkfifo -- "$tmp/in"
exec 3<>"$tmp/in"
/usr/bin/python3 -I -B "$here/backup_drill.py" --source "$tmp/source" --source-id "$src_id" \
    --target "$tmp/target" --target-id "$dst_id" --min-free-bytes 1048576 <&3 3>&- >"$tmp/report" &
pid=$!
for ((i=0; i<150; i++)); do
    if grep -Fq '"result": "awaiting_detach"' "$tmp/report" 2>/dev/null; then break; fi
    kill -0 "$pid" 2>/dev/null || fail 'Preparation refused.'
    sleep 0.1
done
grep -Fq '"result": "awaiting_detach"' "$tmp/report" || fail 'Preparation timed out.'
for role in source target; do
    sudo -n /usr/bin/umount -- "$tmp/$role"
    ! mountpoint -q -- "$tmp/$role" || fail 'Scratch image did not detach.'
done
attach target
printf 'recover\n' >&3
exec 3>&-
wait "$pid"
pid=''

/usr/bin/python3 -I -B - "$tmp/report" <<'PY'
import json
import sys
with open(sys.argv[1], encoding="ascii") as report:
    ready, recovered = map(json.loads, report)
for row in (ready, recovered):
    if (row["synthetic"] is not True or row["worker_started"] is not False
            or row["release"] != "BLOCKED" or row["production_storage_qualified"] is not False
            or row["release_authorized"] is not False):
        raise SystemExit("Unsafe drill result.")
if (ready["result"] != "awaiting_detach" or recovered["result"] != "recovery_verified"
        or recovered["worker_files_matched"] != 4 or recovered["all_files_matched"] != 7
        or not all(recovered[k] is True for k in ("encrypted_restore_checked",
                   "quarantined", "target_mount_changed", "source_mount_empty"))):
    raise SystemExit("Incomplete recovery.")
PY

# Check admission separately with the stock guard.
rc=0
/usr/bin/python3 -I -B "$here/guard.py" --mount "$tmp/target" --volume-id "$dst_id" \
    --mode restore --min-free-bytes 1048576 >"$tmp/check" || rc=$?
[[ $rc == 1 ]] && grep -Fq '"result": "restore_inventory"' "$tmp/check" ||
    fail 'Quarantined volume must refuse normal restore.'
echo 'Two disposable ext4 volumes tested. All seven files matched after reattachment. Release BLOCKED.'
