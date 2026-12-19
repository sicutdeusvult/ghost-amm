# Recover synthetic settlement state after detaching two volumes

This offline Linux drill copies one encrypted snapshot to a second blank
filesystem, closes both mounts and waits for an operator to detach them.
It then checks recovery on the reattached target while the source mount
point is empty. The worker stays stopped and the result remains quarantined.

## Prerequisites

- Use two **disposable** filesystems containing only the empty layout in
  [HOST_VOLUME.md](HOST_VOLUME.md). Give them distinct inventory IDs and
  non-overlapping mount points. Both must be writable, dedicated ext4 or
  XFS mounts on devices separate from each other and the system root.
  Verify physical independence separately. Different device numbers alone
  cannot establish that the storage has separate failure domains.
- Keep all other writers and storage monitors fenced throughout the drill.
  The program holds exclusive advisory locks during copy and recovery. It
  releases them while the operator unmounts and reattaches the filesystems.
  Never use a worker volume, production data, real signing material or a
  volume containing an earlier drill.
- Keep the same host and mount namespace. Use Linux 6.8+ with libc support
  for unique mount IDs, Python 3.10+ and the Python `cryptography` package
  with AES-GCM support. Use a dedicated non-root account. Keep the checkout
  and shell working directories outside both mounts.

## Run

From a trusted checkout, verify the review manifest against an independently
recorded digest, run `sha256sum --quiet -c docs/review.sha256`, then change
to `ops/settlement`. Set `SOURCE` and `TARGET` to the approved absolute
mount roots, `SOURCE_ID` and `TARGET_ID` to the 32-character lowercase
hexadecimal IDs from inventory, and `FREE_FLOOR` to the required number of
free bytes on each filesystem.

```bash
umask 077
/usr/bin/python3 -I -B test_backup_drill.py
/usr/bin/python3 -I -B backup_drill.py \
  --source "$SOURCE" --source-id "$SOURCE_ID" \
  --target "$TARGET" --target-id "$TARGET_ID" \
  --min-free-bytes "$FREE_FLOOR"
```

Wait for `result=awaiting_detach`. Leave this process open. Have the host
operator cleanly unmount both filesystems and reattach **only the target**
at its original path. Check its device assignment against inventory and
leave the empty source mount point in place. Enter `recover` in the
original terminal. Changing mount flags in place will fail the check.

A successful run exits 0 and prints `result=recovery_verified`. Record the
source revision, event logs and result including `archive_sha256`. Treat
any other result, unexpected state or interruption as a failed drill.
Retain the evidence for review. Both work areas intentionally remain
nonempty. Never clear a hold or start a worker from either one.

## What the result covers

[The snapshot exercise](RESTORE.md) supplies a synthetic worker store,
a genesis record, one finalized delivery and a halted limits ledger.
The drill binds both volume IDs to the checkpoint, checks encrypted bytes
after remount, and compares the SHA-256 digests of all seven recovered
files with the original checkpoint. It checks both the reconciliation
marker and the pending-delivery directory in quarantine.

The one-use encryption key and trusted checkpoint exist only in the
running process. Exiting loses the key. This tests a clean same-boot
reattachment. A real recovery plan still needs durable key custody, a
separate trusted checkpoint, host restart and power-loss testing, worker
replay and independent reconciliation. The output always reports
`production_storage_qualified=false` and `release=BLOCKED`.

The unit tests simulate mount events in temporary directories.
`ci_backup.sh` exercises two fresh loop-backed ext4 images on a GitHub-hosted
Linux runner. Only that CI script mounts and unmounts images. It also checks
that the standard restore guard refuses the quarantined target.
