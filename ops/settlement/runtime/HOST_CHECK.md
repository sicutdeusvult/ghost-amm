# Read-only settlement host diagnostics

## First look at an existing Linux server

Run the standalone script from a verified checkout in the administrative
shell on the intended machine. No sudo, Python packages, wallet or SSH key
file is needed.

```sh
/usr/bin/python3 -I -S -B ops/settlement/runtime/host_check.py --existing
```

Only the line beginning with `GHOST_HOST` is intended for sharing. It
reports Linux architecture, kernel and Python compatibility, WSL and systemd
indicators, the CPU affinity count, visible RAM and the mount and account
metadata below. These describe the current namespace. Memory available to
the service may be lower.

The optional `lsblk` query counts fixed disks and unmounted whole disks
larger than 1 GiB with no visible children. It omits names, serials, mount
paths and UUIDs. An unavailable or ambiguous inventory returns `null`.
Unmounted disks can contain important data. Never choose a device to
format or repurpose based on these counts. Check the actual inventory
privately with the administrator.

## Service context

Run this as the account and in the service context that would run the
[supervised worker](README.md). No credentials or ring activation are required.

```sh
/usr/bin/python3 -I -B ops/settlement/runtime/host_check.py
```

The optional Python call `inspect(render_mount=Path('/var/data/ghost-test'))`
adds measurements for the Render test disk. It never substitutes that disk for
any of the three service paths. The process opens directory metadata only. It
does not enumerate data, inspect keys, test writes, take locks, call a ledger
or start services. Output contains fixed labels, booleans and nulls. Exit
zero means the report was printed. Every report leaves the release blocked.

| Field | Meaning |
| --- | --- |
| `state`, `vault`, `signer_journal` | Metadata for the three paths used by the [host setup](../../../deployments/settlement/host/README.md). |
| `render_disk` | Additional diagnostic only. A managed subdirectory fails the full-filesystem mount check. |
| `layout` | `dedicated` means the path is the root of a mount on a device different from the system root. It does not show exclusive attachment or physical independence. |
| `filesystem`, `writable`, `owner` | The worker expects writable ext4 or XFS, with a service-owned or root-owned mount and no group or world write access. The signer requires a signer-private directory with mode 0700. Writable describes filesystem flags only. |
| `free_1gib` | At least 1 GiB available to this process. This floor applies to state and vault. For the other disks this is informational. |
| `distinct_devices` | Compares the three device numbers when all three dedicated mount roots are visible. |
| `worker_identity`, `signer_identity` | The worker expects the current account to be `ghost` and a distinct non-root `ghost-signer`. |
| `proof_scratch`, `swap`, `memlock` | Checks the proof directory for worker-private tmpfs, the swap table for no active entries and the current soft memory-lock limit for the unit's unlimited setting. |

An unknown or null result means the condition could not be established in the
current namespace. For example, the worker unit deliberately hides the signer
journal. Verify it from the host administrator's view. Memory lock limits may
differ between a shell and the deployed service. A report cannot qualify a
host, verify a release, or replace a recovery test.
