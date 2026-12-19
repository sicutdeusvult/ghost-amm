# Ghost AMM storage qualification kit

Use this package on an isolated candidate host with disposable disks.
It contains no worker, wallet, signing keys, receipts or production state.
Nothing in this package formats a device, mounts storage or starts settlement.

## Verify the package

To reproduce the archive, check out the agreed release revision. Verify
the digest of `docs/review.sha256` through a separate trusted channel.
From the repository root run

```bash
set -eu
umask 077
sha256sum --quiet -c docs/review.sha256
python3 -I -B tools/build_storage_kit.py --recovery ghost-storage-readiness.zip
```

Compare the ZIP digest on the candidate host with the trusted digest before
unpacking it into a new private directory. Use a dedicated non-root Linux
account. The recovery tests require Python 3.10+ and the distro's
`python3-cryptography` package. Use Linux 6.8+ for remount verification.
From the extracted directory run

```bash
set -eu
umask 077
sha256sum --quiet -c SHA256SUMS
for check in guard prepare_storage qualify_volume host_volume restore_drill backup_drill
do
  /usr/bin/python3 -I -B "test_$check.py"
done
```

## Qualify the candidate

1. Fence all other writers and check the two blank devices against inventory.
   The [paired initializer](PREPARE_STORAGE.md#check-both-mounts-together)
   checks both mounts together. Add `--prepare` to create both layouts
   in one invocation. The default check creates no files. Preserve any
   existing or incomplete layout for investigation.
2. Follow [the boot test](HOST_VOLUME.md) with a receipt on separate
   persistent storage. Record its digest outside the host before shutdown.
   Verify after restart and retain the result. Repeat for the other disk.
3. Use [the recovery test](BACKUP_DRILL.md) with both verified, empty work
   areas. Restore the encrypted synthetic checkpoint from the second disk
   with the source detached. Leave both disks quarantined.

In the extracted kit, run individual scripts by their file names in this
directory. Repository paths in the linked guides refer to the source build.
Save the exact revision and kit digest, disk inventory, host event logs,
receipt digests and results for independent review. An incomplete step
leaves the host unqualified. Never initialize over a failed test.

These are planned events on synthetic state. A production decision still
requires evidence of separate failure domains, fencing, unplanned power
loss recovery, durable backup key custody, worker replay and ledger
reconciliation on the chosen host. Every result leaves release blocked.
