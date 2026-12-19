# Offline host storage drill

Use this drill on a **blank, pre-provisioned candidate volume** before any
settlement state exists. It checks whether a synthetic record survives a
planned host restart or a clean unmount and reattach. It never starts the
worker, provisions storage, contacts the network or authorizes release.

## Check the offline kit

From a trusted Ghost AMM checkout, check the review manifest against an
independently recorded digest and run `sha256sum --quiet -c docs/review.sha256`.
Then run `python3 -I -B tools/build_storage_kit.py ghost-volume-check.zip`
from the repository root. Preserve the printed digest separately. The
archive contains this guide, four runtime modules, three offline test
modules and their checksums. No installer or network access is required.

On the candidate host, compare the ZIP digest with the trusted digest
**before** unpacking into a fresh private directory. As a non-root user,
run these commands from that unpacked directory.

```bash
set -eu
sha256sum -c SHA256SUMS
python3 -I -B test_guard.py
python3 -I -B test_qualify_volume.py
python3 -I -B test_host_volume.py
```

These tests use temporary directories. They do not touch the target volume.

## Before starting

Fence other hosts and stop every writer, including the storage monitor.
Keep that fence in place between the two commands. Each command holds the
guard's advisory lock only while running. Use the same dedicated non-root
Linux account and the same reviewed copies of `host_volume.py`, `guard.py`,
`qualify_volume.py` and `storage_monitor.py` with Python 3.10 or later.

* Set `MOUNT` to the absolute root of the dedicated writable ext4 or XFS
  filesystem on a device separate from the system root. The root must be
  owned by root or the account with no group or other write access. Only
  `ghost/` and an optional filesystem `lost+found/` may be present.
* The account must own `ghost/` and the empty `ghost/work/` at mode 0700.
  The only other entry under `ghost/` is `volume-id`, a 0600 regular file
  containing 32 lowercase hexadecimal characters and a newline. Set
  `VOLUME_ID` from independent inventory and `FREE_FLOOR` to the planned
  minimum number of free bytes. Never reuse a worker or recovery volume.
* Set `RECEIPT` to a new absolute file path in a private, existing 0700
  directory owned by this account on a different persistent filesystem.
  Use trusted paths without symlinks. Keep a separate trusted record of the
  digest outside the test host. The program checks device numbers. The
  operator must verify physical independence and backup retention.

## Prepare

Run from the directory containing the four Python files. Use the same
event mode for both commands. For a planned restart use `boot-change`.

```bash
umask 077
/usr/bin/python3 -I -B host_volume.py prepare --expect boot-change \
  --mount "$MOUNT" --volume-id "$VOLUME_ID" --min-free-bytes "$FREE_FLOOR" \
  --receipt "$RECEIPT"
```

The child checks lock contention, syncs 64 synthetic bytes, publishes
them by exclusive rename and exits. The parent checks the record and
syncs a private receipt off the mount. Proceed only after exit 0 and
`result=prepared`. Save `receipt_sha256` with the host and volume inventory,
event mode, source revision and time. The drill directory in `ghost/work/`
intentionally blocks normal startup.

Have the host operator perform the planned event. Verify the device
assignment independently and restore the same paths and settings. Do not
start a worker or clear any files.

## Verify

Set `RECEIPT_SHA256` to the digest recorded **before** the event. Computing
it from the current receipt defeats the independent check.

```bash
/usr/bin/python3 -I -B host_volume.py verify --expect boot-change \
  --mount "$MOUNT" --volume-id "$VOLUME_ID" --min-free-bytes "$FREE_FLOOR" \
  --receipt "$RECEIPT" --receipt-sha256 "$RECEIPT_SHA256"
```

| Mode | Required observation | Successful result |
| --- | --- | --- |
| `boot-change` (default) | A different Linux boot ID | `boot_change_readback_passed` |
| `remount` | Same boot ID and a new unique mount ID | `same_boot_remount_readback_passed` |

For a clean detach and reattach on the same host, substitute `remount`
in both commands. This requires Linux 6.8+ with libc support for
[`statx` and `STATX_MNT_ID_UNIQUE`](https://man7.org/linux/man-pages/man2/statx.2.html).
Keep the same mount namespace. A changed namespace can also change the
mount ID. An in-place change of mount flags does not exercise reattachment.
CI checks the unchanged-mount refusal and clean reattachment on disposable
ext4. Unit tests simulate boot changes.

On exact readback the tool removes only its verified synthetic file and
directory, syncs the directories and checks for an empty work area. Retain
the receipt and both results. A failed check, interruption or leftover
requires investigation. Preserve the volume and receipt, including any
partial evidence. Never reset a reconciliation hold or initialize over
an unexpected file.

These observations cannot establish physical power-loss durability,
cross-host fencing, snapshot freshness or application recovery. Keep
separate event logs and test restore and reconciliation independently.
Every result keeps `production_storage_qualified=false` and `release=BLOCKED`.
