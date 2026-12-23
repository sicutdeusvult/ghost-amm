# Render settlement preflight

This [Blueprint](render.yaml) runs one **paid** background worker in Frankfurt with its own 1 GB scratch disk. Keep it separate from the launchpad. Do not adopt an existing service or attach a disk containing application data. Automatic service deploys are off. Keep automatic Blueprint sync off too.

## What runs

The [foreground process](preflight.py) has no public listener, inbound queue, wallet, payment credential, transaction method or override to enable settlement. Its only external network operations are the [observer's](../../ops/settlement/OBSERVER.md) read-only requests to two fixed mainnet RPCs. It does not retrieve provider secrets or make a proof request. Do not configure production environment groups or secret files.

After confirming the checkpoint on the selected service, it also exercises the [Render pilot](render_lab/README.md) once per process. Two short-lived encrypted loopback listeners serve the synthetic signer and vault. Temporary worker receipts and two encrypted generations use private scratch directories on the same managed disk. The one-use test signing fixture stays off that disk. The bounded `render_lab` result records this capability separately from disk continuity and the independent four-service deployment. A false or absent result is not a successful lab test.

The worker checks a staging disk at `/var/data/ghost-test` with at least 256 MiB available. The selected staging service retains a pinned 64-byte marker and a separate seven-file synthetic checkpoint. Each sample checks mount identity and confirms a second file descriptor cannot take the held lock. It writes, syncs, renames, reads and removes only its own temporary scratch entries. Unexpected files, interrupted probes and unsupported layouts stop the process. Preserve evidence and suspend a failing service.

On 19 December 2026 the Frankfurt worker observed a root-owned, mode 2775 ext4 subdirectory. The dedicated volume guard rejects this mount. This makes the current disk ineligible for settlement. The staging process can separately test disposable I/O on this specific layout in a new private subdirectory. It refuses to use other subdirectory layouts. It never writes application state, changes permissions, or passes the disk to a worker. The production guard is unchanged. Every status includes `production_storage_qualified=false`.

Every five minutes after the last sample, logs report one of these states.

- `managed_io_passed` means disposable I/O and both chain observations succeeded on the Render subdirectory. The dedicated guard still reports `rejected`.
- `probe_passed` means the disk probe completed and both finalized observations agreed. Check the ring flags separately. An active ring cannot enable this process.
- `chain_unknown` means the indicated storage test completed but the observer lacked a fresh, consistent view. Investigate both endpoints.
- `failed` means the runtime could not complete its checks. The process exits with status 2.
- `stopped` marks a graceful exit.

Treat silence for more than seven minutes as a failed probe. This is a feasibility test. A persistent mount, independent identity, single-host fencing across restarts, actual memory and disk budgets, recovery and custody still require review on the chosen production host. No worker state, backups or user funds belong on this disk.

## Startup recovery and host diagnostics

The existing service keeps its original marker, seven-file checkpoint, disk
and start command. The new build command installs only hash-checked Linux
wheels from [requirements.txt](requirements.txt) and tests the restore and
host diagnostics. Review the existing Blueprint plan before updating the
worker. Keep automatic sync and automatic deployments off.

After reopening both pinned receipts under the disk lock, the worker runs
one [encrypted recovery](managed_restore.py) per process. A separate
synthetic ledger is sealed with a fresh in-memory key through the settlement
backup codec. Its authenticated checkpoint includes the pinned Render
inventory digest. Only ciphertext is written to an anonymous file on the
managed disk. A temporary source is removed before readback. The restored
copy must match all seven hashes and stay quarantined. Altered receipts and
a different authenticated generation must fail. The file vanishes on close.
A failure stops the check without replacing either existing receipt.

The `recovery` result describes a same-process exercise. It cannot recover
data across loss of this disk. The [guest exercise](host/drill/README.md)
separately tests a forced reset and fresh replacement disk. Every sample
also reports a [bounded host assessment](../../ops/settlement/runtime/HOST_CHECK.md)
under `host`. It can run while ring activation is pending. A managed mount,
missing service identities or an insufficient memory lock limit remain
visible even when encrypted readback succeeds. No recovery result grants
permission to settle.

## Cold redeploy check

Only the designated disposable service may keep a marker. A child process
independently tests the parent lock, syncs 64 bytes, publishes without
replacement and exits. A new process opens the same file with no symlink
following and checks permissions, size and digest. An interrupted write,
changed digest, missing pinned marker or unfamiliar entry stops the check.
The disk contains no signing material or service data.

Retain the first `marker_sha256` independently. Pin it as `EXPECTED_RECEIPT`
before the second deployment. Compare the two distinct live deployment IDs.
Require `marker_origin=reopened`, `receipt_pinned=true` and the same digest
on the new deployment. A periodic log line alone does not demonstrate a
restart. A fresh enrollment cannot stand in for continuity. A rollback to a
build that predates the marker refuses the disk. Preserve the marker for
review. This check never qualifies a managed subdirectory for settlement.

## Multi-file recovery rehearsal

The selected service checks the original pinned marker before touching the
checkpoint. [The enrollment build](https://github.com/sicutdeusvult/ghost-amm/commit/e2ffc474a3e20dc20bda1e1b029523f73e068773)
published a seven-file synthetic checkpoint at 20:12 UTC on 19 December.
It synced a test identifier, framed record, journal, claims, synthetic
addresses, delivery result and halted limits. Linux `RENAME_NOREPLACE`
published the directory without replacing existing entries.

Both digests are now pinned. A cold start must report
`checkpoint_files=7`, `checkpoint_origin=reopened`,
`checkpoint_pinned=true` and `receipt_pinned=true`. Each probe reopens
all files and checks their contents, permissions, mount and inventory. A missing
or changed file stops the process. An interrupted staging directory also stops
the next startup. A new enrollment cannot establish continuity.

This tests plain synthetic files across deployments. It does not test encrypted
worker state, restore from backup, volume isolation or production recovery.
If the check fails, suspend the staging probe and preserve the disk. Use a
reviewed build with the same pins to resume. Older marker-only builds reject
the extra directory. Never reset a pin or delete evidence to make a check pass.

## Review and rollback

Run `python3 -I -B deployments/settlement/test_preflight.py` from the repository root. Tests use synthetic observations and ordinary directories for lock, sync and refusal paths. The actual Render mount is checked only after an approved deployment. The [Linux staging unit](../../ops/settlement/STORAGE_MONITOR.md) offers a separate qualification path on a dedicated host.

On an approved pilot of this probe, confirm the disk ID and the distinct service before checking logs. Suspend the probe if it cannot establish a valid mount. Confirm that no other service was changed. Do not promote the test disk to production or delete snapshots without the owner's approval.
