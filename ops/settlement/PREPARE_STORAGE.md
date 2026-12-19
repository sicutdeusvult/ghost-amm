# Initialize a blank settlement volume

Use `prepare_storage.py` exactly once per **fresh, disposable, preformatted**
candidate filesystem. It creates private directories and an inventory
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
- Set `MOUNT`, `EXPECTED_DEVICE`, `VOLUME_ID` and `FREE_FLOOR` from that
  inventory. The free-space floor is a positive byte count that must
  remain available after initialization. Keep the tool outside the mount.

## Run offline

Verify the reviewed files as described in [HOST_VOLUME.md](HOST_VOLUME.md).
From the verified tool directory, use Python 3.10 or later.

```bash
umask 077
/usr/bin/python3 -I -B test_prepare_storage.py
/usr/bin/python3 -I -B prepare_storage.py \
  --mount "$MOUNT" --expected-device "$EXPECTED_DEVICE" \
  --volume-id "$VOLUME_ID" --min-free-bytes "$FREE_FLOOR"
```

The initializer compares the expected block node's device number with
the mounted filesystem, checks the exclusive lock and creates `ghost/`
and `ghost/work/` at 0700. It writes the 0600 `ghost/volume-id` last,
syncs files and directories and rechecks the mount, layout, inventory,
capacity and lock. No wallet, credential or worker record is required.

Only exit 0 with `result=layout_prepared` means the layout is ready for
a rehearsal. Keep the result with your host inventory. Any failure or
interruption requires investigation. Preserve partial files for review.
Existing layouts are always rejected, including a previous successful run.

The tests simulate mount and device inventory while using actual file I/O
and locks. The CI backup drill uses fresh disposable ext4 images and their
temporary loop nodes. Passing these checks leaves production storage
qualification and release authorization pending.
