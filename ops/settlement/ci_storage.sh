#!/usr/bin/env bash
# GitHub-hosted Ubuntu only. Exercise the storage guard on one fresh file.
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
tmp=$(mktemp -d -- "$RUNNER_TEMP/ghost-storage.XXXXXXXX")
disk="$tmp/volume.img"
mnt="$tmp/volume"
pid=''
mount_attempted=no
cleanup() {
    local rc=$?
    trap - EXIT INT TERM HUP
    # Always end the unprivileged process before detaching its test mount.
    if [[ -n $pid ]]; then
        kill -TERM "$pid" 2>/dev/null || true
        wait "$pid" 2>/dev/null || true
    fi
    if [[ $mount_attempted == yes ]] && mountpoint -q -- "$mnt"; then
        sudo -n /usr/bin/umount -- "$mnt" 2>/dev/null ||
            fail 'Temporary mount still busy. Aborting cleanup.'
    fi
    # Only remove the new empty mount point and the named scratch files.
    # No recursive removal and no manual loop-device selection or teardown.
    if [[ -d $mnt ]]; then
        rmdir -- "$mnt" 2>/dev/null || fail 'Scratch mount point still in use.'
    fi
    rm -f -- "$disk" "$tmp/report" "$tmp/contender"
    rmdir -- "$tmp"
    exit "$rc"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP

mkdir -- "$mnt"
# Exclusive creation under mktemp. Format a regular file as the runner user.
(set -o noclobber; : >"$disk")
[[ -f $disk && ! -L $disk && -O $disk && $(stat -c %h -- "$disk") == 1 ]] ||
    fail 'Invalid scratch image.'
truncate -s 64M -- "$disk"
/usr/sbin/mkfs.ext4 -q -m 0 -E "root_owner=$EUID:$(id -g)" "$disk" >/dev/null 2>&1 ||
    fail 'Temporary ext4 formatting failed.'
mount_attempted=yes
sudo -n /usr/bin/mount -t ext4 -o loop,nosuid,nodev,noexec,rw -- "$disk" "$mnt" 2>/dev/null ||
    fail 'Temporary ext4 mount failed.'
mountpoint -q -- "$mnt" && [[ -O $mnt ]] || fail 'Temporary mount failed verification.'

unset NOTIFY_SOCKET WATCHDOG_USEC WATCHDOG_PID
id_hex=$(/usr/bin/python3 -I -B -c 'import secrets; print(secrets.token_hex(16))')
base="$mnt/ghost"
work="$base/work"
mkdir -- "$base" "$work"
printf '%s\n' "$id_hex" >"$base/volume-id"
sync -f "$mnt"
args=(--mount "$mnt" --volume-id "$id_hex" --min-free-bytes 1048576)

start_monitor() {
    # Truncate synchronously so a new monitor cannot inherit the prior READY.
    : >"$tmp/report"
    /usr/bin/python3 -I -B "$here/storage_monitor.py" "${args[@]}" --mode "$1" --interval 1 \
        >"$tmp/report" 2>/dev/null &
    pid=$!
    for ((i=0; i<100; i++)); do
        if grep -Fq '"result": "storage_monitor_ready"' "$tmp/report" 2>/dev/null; then
            return
        fi
        kill -0 "$pid" 2>/dev/null || break
        sleep 0.1
    done
    fail 'Storage monitor failed to become ready.'
}

expect_exit() {
    local rc=0
    for ((i=0; i<100; i++)); do
        kill -0 "$pid" 2>/dev/null || break
        sleep 0.1
    done
    if kill -0 "$pid" 2>/dev/null; then
        fail 'Storage monitor did not stop in time.'
    fi
    wait "$pid" || rc=$?
    pid=''
    [[ $rc == "$1" ]] && grep -Fq "\"result\": \"$2\"" "$tmp/report" ||
        fail 'Unexpected monitor exit.'
    [[ ! -e $base/reconcile.pending ]] || fail 'Unexpected reconciliation marker.'
}

/usr/bin/python3 -I -B "$here/test_qualify_volume.py"
/usr/bin/python3 -I -B "$here/qualify_volume.py" "${args[@]}"
echo 'Independent lock contention and sync/rename/readback after child exit passed on disposable ext4.'

start_monitor initial
rc=0
/usr/bin/python3 -I -B "$here/guard.py" "${args[@]}" --mode initial >"$tmp/contender" 2>/dev/null || rc=$?
[[ $rc == 1 ]] && grep -Fq '"result": "writer_active"' "$tmp/contender" ||
    fail 'A second storage probe was not rejected by the held lock.'
kill -TERM "$pid"
expect_exit 0 storage_monitor_stopped
echo 'Initial probe, exclusive lock and clean stop passed on disposable ext4.'

printf 'synthetic record\n' >"$work/record.bin"
printf 'synthetic journal\n' >"$work/journal.tsv"
: >"$work/addresses.txt"
: >"$work/claims.txt"
cp -- "$work/record.bin" "$mnt/replacement"
sync -f "$mnt"
# Remount only this job's disposable image. This is a clean detach, not a power failure.
inventory() {
    sha256sum -- "$base/volume-id" "$work/"{record.bin,journal.tsv,addresses.txt,claims.txt}
}
before=$(inventory)
sudo -n /usr/bin/umount -- "$mnt"
! mountpoint -q -- "$mnt" || fail 'Scratch image did not detach.'
sudo -n /usr/bin/mount -t ext4 -o loop,nosuid,nodev,noexec,rw -- "$disk" "$mnt"
mountpoint -q -- "$mnt" && [[ -O $mnt && $(inventory) == "$before" ]] ||
    fail 'Scratch image readback failed after remount.'
echo 'Volume identity and four synthetic state files matched after clean remount.'
start_monitor restore
# Replace a synthetic record with identical bytes on another inode.
mv -T -- "$mnt/replacement" "$work/record.bin"
sync -f "$mnt"
expect_exit 2 state_changed
echo 'Restored record replacement stopped the monitor. Settlement remains blocked.'
