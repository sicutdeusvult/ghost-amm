# Holding an offline settlement volume

[storage_monitor.py](storage_monitor.py) holds the storage guard's exclusive
mount lock in a single foreground process. Use a disposable staging volume
or an independently reconciled restore copy. Fence other hosts and stop
other writers before starting. Never use a mounted production state directory
for this exercise.

Follow the [storage layout](README.md#check-the-storage-candidate) to provision
a dedicated ext4 or XFS mount. Set the expected identifier from independent
inventory. The guard checks the mount and runs one temporary write, sync,
rename and readback probe at startup. The monitor never creates a reconciliation
marker or changes a worker record. It rejects an existing marker. It holds
the lock until the process exits, so another cooperating writer cannot start.

## Run

As the dedicated non-root storage owner, from the repository root, run

```bash
/usr/bin/python3 -I -B ops/settlement/test_storage_monitor.py
/usr/bin/python3 -I -B ops/settlement/storage_monitor.py \
  --mount "$MOUNT" --volume-id "$VOLUME_ID" \
  --min-free-bytes "$FREE_FLOOR" --mode initial --interval 10
```

Use `initial` for an empty work directory or `restore` for an offline copy
with the four required files. The process prints a single readiness record
after the first complete check. SIGINT or SIGTERM releases the lock and
returns exit code 0 on a clean stop. A failed check exits 2. Treat a timeout,
a missing process or any unexpected exit as a hold. Review the cause before
restarting. Diagnostics omit paths, identifiers and record contents.

## What stays checked

Each check reopens the configured path without following symlinks. It verifies
the same mounted filesystem, descriptor lock owner, mount type, write flags,
private layout, expected volume identifier, available space and free inodes.
It compares metadata, including inode numbers and change times, with the
first successful sample. A change to a restored file or a replaced work
directory stops the monitor. Checks use the Linux boot clock, including
suspend time. A gap of three intervals or more fails the next check.

The interval is an integer from 1 through 60 seconds. For a systemd unit,
add `--require-notify`, use `Type=notify`, `NotifyAccess=main` and
`Restart=no`. Set `WatchdogSec=60s` for a 10-second interval. The service
requires a watchdog period of at least three intervals with this option.
Allow local AF_UNIX datagrams to the manager, Linux process and mount
metadata under `/proc/self` and write access to the staging mount for the
startup probe. No internet access is needed. The monitor sends `READY=1`
once, `WATCHDOG=1` only after successful rechecks and `STOPPING=1` on clean
shutdown. Configure a startup timeout and alert on watchdog expiry. A
blocked kernel I/O operation may prevent the process itself from exiting.

## Limits

The tests use disposable directories, real local advisory locks and a
simulated dedicated mount. Hosts that prohibit AF_UNIX datagrams skip the
live notification test. Confirm this test runs on the target host, then
test startup, watchdog expiry and remounts on disposable dedicated storage.

Periodic metadata checks cannot prove content integrity, exclude changes
between samples, establish durability across power loss or fence another
machine. Verify restored contents against an independent checkpoint and the
ledger before considering any writer. This process has no worker, signer,
order endpoint or admission path. A healthy monitor still reports
`release: BLOCKED`.

## Linux staging unit

[ghost-storage.service](ghost-storage.service) is a manual, offline systemd unit.
Use a dedicated non-login user and group named `ghost-stage` and a private
staging filesystem mounted at `/srv/ghost-stage`. The user must own the
`ghost` directory and its contents as specified in the [layout](README.md).
Keep the mount root traversable by this user. Keep the two Python files
`storage_monitor.py` and `guard.py` under `/opt/ghost-stage/ops/settlement`,
owned by root and read-only to the service. Put a root-owned 0600 environment
file at `/etc/ghost-stage/volume.conf` with these three assignments.

- `VOLUME_ID` is the independently recorded 32-character volume ID.
- `FREE_FLOOR` is the reviewed minimum free space in bytes.
- `MODE` is either `initial` or `restore`.

Keep signing and proving material off the host. Verify the unit, install it
in `/etc/systemd/system`, reload the manager and explicitly start
`ghost-storage.service` when the test volume is ready. Observe the journal
and the watchdog on the host. A clean stop releases the lock. Investigate
any abnormal stop before starting a new probe. There is no auto-restart or
boot enablement. The monitor must stop before any writer acquires the disk.
The [Linux integration test](ci_storage.sh) mounts only a new temporary
64 MiB image on a GitHub-hosted runner. An actual production volume still
needs separate qualification.

## Check a blank target volume before starting the monitor

The [child exit drill](qualify_volume.py) accepts only the initial layout on
a dedicated ext4 or XFS filesystem. The volume must be empty except for the
provisioned `ghost` tree and optional filesystem `lost+found`. Run as the
dedicated non-root owner while all other writers are stopped.

```bash
/usr/bin/python3 -I -B ops/settlement/qualify_volume.py \
  --mount "$MOUNT" --volume-id "$VOLUME_ID" --min-free-bytes "$FREE_FLOOR"
```

The parent locks the volume. A child opens the mount separately, checks that
it cannot take a second lock, syncs random scratch bytes and publishes a
file with an atomic no-replace rename. After the directory sync the child
exits without normal process cleanup. The parent checks its lock and reads
the file through a new descriptor. It removes its scratch on success.
An incomplete run can leave a nonempty work directory. Stop and investigate
before retrying. Never run this drill over real service data.

A successful result is `child_exit_probe_passed`. The [CI job](ci_storage.sh)
also tests four synthetic files after a clean detach and remount of its own
throwaway image. It fills that image to `ENOSPC`, verifies a running monitor
stops and a new probe refuses the volume, then checks the inventory and
starts a fresh monitor after removing its pressure file. This tests the
capacity guard. It does not cover an interrupted worker write, media failure, a host reboot,
cross-host fencing or recovery of real orders. The Render staging
subdirectory remains ineligible. Require separate qualification on the
intended host and independently reconciled restore evidence.
