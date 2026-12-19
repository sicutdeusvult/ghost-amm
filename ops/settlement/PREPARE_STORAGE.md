# Check and initialize blank settlement volumes

Use `prepare_storage.py` on **fresh, disposable, preformatted** candidate
filesystems. Initialization creates private directories and an inventory
marker for the [host rehearsal](HOST_VOLUME.md). It never mounts a device,
formats storage, changes permissions or ownership, clears existing files,
starts the worker or permits release.

## Before running

- Have the host operator confirm the volume is blank, dedicated, mounted
  read-write as ext4 or XFS, and separate from the system root. Keep all
  other hosts and writers fenced. Use a dedicated non-root Linux account.
- The mount root must already be owned by this account at mode 0700. Its
  only allowed entry is an optional empty `lost+found` directory, also
  owned by the account at mode 0700. Unreadable contents stop the drill.
- Obtain the expected canonical block device path under `/dev` and a
  unique 32-character lowercase hexadecimal volume ID from trusted host
  inventory. Confirm the association with the provider's durable volume
  identity. Linux device names and numbers can change across reboots.
  Reading the current mount's source as the expected device would defeat
  the independent check. Supply absolute paths without symlinks.
- Set `FREE_FLOOR` to the positive byte count that must remain available
  on each filesystem after initialization. Keep the tool outside both mounts.

## Check both mounts together

Use the verified kit under Python 3.10 or later. Set `SOURCE`, `SOURCE_ID`
and `SOURCE_DEVICE` from the state disk inventory. Set `TARGET`, `TARGET_ID`
and `TARGET_DEVICE` from the backup disk inventory. Use distinct devices
and IDs with non-overlapping mount points. In Bash run

```bash
umask 077
pair=(/usr/bin/python3 -I -B prepare_storage.py pair
  --source "$SOURCE" --source-device "$SOURCE_DEVICE" --source-id "$SOURCE_ID"
  --target "$TARGET" --target-device "$TARGET_DEVICE" --target-id "$TARGET_ID"
  --min-free-bytes "$FREE_FLOOR")
"${pair[@]}"
```

The default command acquires both advisory locks, checks both blank volumes
and releases the locks without creating files. Exit 0 with `pair_checked`
reports current conditions only. Different device numbers cannot establish
separate physical failure domains.

To initialize both disks once, run `"${pair[@]}" --prepare`. This includes
the same checks, so a separate read-only run is optional. The process keeps
both locks through initialization. A failed preflight leaves both layouts
untouched. Writes across disks cannot be atomic. An interruption or I/O error
can leave a partial layout. Preserve both disks for review in that case.
Only exit 0 with `pair_prepared` means both layouts were created.

## Initialize a single volume

The original single-disk form **writes immediately**. Use it only when
preparing a single blank disk. Set `MOUNT`, `EXPECTED_DEVICE` and `VOLUME_ID`
from its inventory.

```bash
umask 077
/usr/bin/python3 -I -B prepare_storage.py \
  --mount "$MOUNT" --expected-device "$EXPECTED_DEVICE" \
  --volume-id "$VOLUME_ID" --min-free-bytes "$FREE_FLOOR"
```

The initializer compares the expected block node's device number with
the mounted filesystem, checks the exclusive lock and creates `ghost/`
and `ghost/work/` at 0700. It writes the 0600 `ghost/volume-id` last,
syncs files and directories and rechecks the mount, layout, inventory,
capacity and lock. No wallet, credential or worker record is required.

For a single volume, exit 0 with `layout_prepared` confirms initialization.
Keep the result with your host inventory. Investigate any failure or
interruption and preserve partial files for review.
Existing layouts are always rejected, including a previous successful run.

The tests simulate mount and device inventory while using actual file I/O
and locks. The CI backup drill uses fresh disposable ext4 images and their
temporary loop nodes. Passing these checks leaves production storage
qualification and release authorization pending.
