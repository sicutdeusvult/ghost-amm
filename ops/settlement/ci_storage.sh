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
    rm -f -- "$disk" "$tmp/report" "$tmp/contender" "$tmp/receipt" "$tmp/prepare" "$tmp/verified"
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

remount_image() {
    sudo -n /usr/bin/umount -- "$mnt"
    ! mountpoint -q -- "$mnt" || fail 'Scratch image did not detach.'
    sudo -n /usr/bin/mount -t ext4 -o loop,nosuid,nodev,noexec,rw -- "$disk" "$mnt"
    mountpoint -q -- "$mnt" && [[ -O $mnt ]] || fail 'Scratch image failed remount verification.'
}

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
/usr/bin/python3 -I -B "$here/test_host_volume.py"
/usr/bin/python3 -I -B "$here/qualify_volume.py" "${args[@]}"
echo 'Independent lock contention and sync/rename/readback after child exit passed on disposable ext4.'

host=(/usr/bin/python3 -I -B "$here/host_volume.py")
drill=("${args[@]}" --receipt "$tmp/receipt" --expect remount)
"${host[@]}" prepare "${drill[@]}" >"$tmp/prepare"
hash=$(/usr/bin/python3 -I -B -c 'import json,sys; print(json.load(sys.stdin)["receipt_sha256"])' <"$tmp/prepare")
[[ $hash =~ ^[0-9a-f]{64}$ && $(sha256sum -- "$tmp/receipt" | cut -d' ' -f1) == "$hash" ]] ||
    fail 'Unexpected independent receipt hash.'
check=("${host[@]}" verify "${drill[@]}" --receipt-sha256 "$hash")
rc=0
"${check[@]}" >"$tmp/contender" || rc=$?
[[ $rc == 2 ]] && grep -Fq '"result": "mount_unchanged"' "$tmp/contender" ||
    fail 'Host check did not refuse verification before detach.'
remount_image
"${check[@]}" >"$tmp/verified"
grep -Fq '"result": "same_boot_remount_readback_passed"' "$tmp/verified" &&
    grep -Fq '"release": "BLOCKED"' "$tmp/verified" &&
    grep -Fq '"boot_changed": false' "$tmp/verified" ||
    fail 'Unexpected host readback result.'
echo 'Independent receipt passed only after clean same-boot remount of disposable ext4.'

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
remount_image
[[ $(inventory) == "$before" ]] ||
    fail 'Scratch image readback failed after remount.'
echo 'Volume identity and four synthetic state files matched after clean remount.'

# Restrict allocation to this fresh 64 MiB image. Keep the pressure file
# outside the monitored tree so a layout change cannot mask a capacity error.
start_monitor restore
/usr/bin/python3 -I -B - "$mnt" <<'PY'
import errno, os, sys
from pathlib import Path

root = Path(sys.argv[1])
cap = 64 * 1024 * 1024
if not root.is_mount() or root.stat().st_dev == root.parent.stat().st_dev:
    raise SystemExit("Missing disposable mount.")
with (root / "pressure").open("xb", buffering=0) as f:
    stat = os.fstatvfs(f.fileno())
    if stat.f_blocks * stat.f_frsize > cap or os.fstat(f.fileno()).st_dev != root.stat().st_dev:
        raise SystemExit("Unexpected scratch filesystem.")
    step = 256 * 1024
    for offset in range(0, cap, step):
        try:
            os.posix_fallocate(f.fileno(), offset, step)
        except OSError as exc:
            if exc.errno != errno.ENOSPC:
                raise
            break
    else:
        raise SystemExit("Expected ENOSPC on the disposable image.")
    os.fsync(f.fileno())
    if os.fstatvfs(f.fileno()).f_bavail * stat.f_frsize >= 1048576:
        raise SystemExit("Disk pressure did not cross the guard floor.")
PY
expect_exit 2 free_space
rc=0
/usr/bin/python3 -I -B "$here/guard.py" "${args[@]}" --mode restore >"$tmp/contender" 2>/dev/null || rc=$?
[[ $rc == 1 ]] && grep -Fq '"result": "free_space"' "$tmp/contender" ||
    fail 'A new storage probe did not refuse low free space.'
: >"$tmp/report"
/usr/bin/python3 -I -B "$here/storage_monitor.py" "${args[@]}" --mode restore --interval 1 \
    >"$tmp/report" 2>/dev/null &
pid=$!
expect_exit 2 free_space
if grep -Fq storage_monitor_ready "$tmp/report"; then
    fail 'Monitor reported readiness on a full disk.'
fi
rm -- "$mnt/pressure"
sync -f "$mnt"
[[ $(inventory) == "$before" && ! -e $base/reconcile.pending ]] ||
    fail 'Unexpected change to state after storage pressure.'
echo 'ENOSPC stopped the monitor and blocked a new probe. Synthetic inventory matched after cleanup.'

start_monitor restore
# Replace a synthetic record with identical bytes on another inode.
mv -T -- "$mnt/replacement" "$work/record.bin"
sync -f "$mnt"
expect_exit 2 state_changed
echo 'Restored record replacement stopped the monitor. Settlement remains blocked.'
