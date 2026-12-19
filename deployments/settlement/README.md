# Render settlement preflight

This [Blueprint](render.yaml) proposes one **paid** background worker in Frankfurt and one new 1 GB disk for qualification. Keep it separate from the launchpad. Do not adopt an existing service or attach a disk containing application data. Automatic service deploys are off. Keep automatic Blueprint sync off too. The plan does not authorize spending. Check pricing in the Render workspace before approving provisioning.

## What runs

The [foreground process](preflight.py) has no HTTP listener, inbound queue, wallet, signing credential, transaction method or override to enable settlement. Its only network operations are the [observer's](../../ops/settlement/OBSERVER.md) read-only requests to two fixed mainnet RPCs. It does not retrieve provider secrets or make a proof request. Do not configure production environment groups or secret files.

The process requires a fresh dedicated ext4 or XFS filesystem mounted at `/var/data/ghost-test` with at least 256 MiB available for the test. It holds an exclusive advisory lock and checks the mount and path again on each sample. It writes, syncs, renames, reads and removes only its own scratch entries. A mounted subdirectory, files left by an interrupted probe, any application state or an unsupported disk layout must stop the process. Preserve evidence and suspend a failing service. Render can restart the process after a failure. Never relax the dedicated volume guard to get a successful status.

Every five minutes after the last sample, logs report one of these states.

- `probe_passed` means the disk probe completed and both finalized observations agreed. Check the ring flags separately. An active ring cannot enable this process.
- `chain_unknown` means the disk probe passed but the observer lacked a fresh, consistent view. Investigate both endpoints.
- `failed` means the runtime could not complete its checks. The process exits with status 2.
- `stopped` marks a graceful exit.

Treat silence for more than seven minutes as a failed probe. This is a feasibility test. A persistent mount, independent identity, single-host fencing across restarts, actual memory and disk budgets, recovery and custody still require review on the chosen production host. No worker state, backups or user funds belong on this disk.

## Review and rollback

Run `python3 -I -B deployments/settlement/test_preflight.py` from the repository root. Tests use synthetic observations and ordinary directories for lock, sync and refusal paths. The actual Render mount is checked only after an approved deployment. The [Linux staging unit](../../ops/settlement/STORAGE_MONITOR.md) offers a separate qualification path on a dedicated host.

On an approved pilot of this probe, confirm the disk ID and the distinct service before checking logs. Suspend the probe if it cannot establish a valid mount. Confirm that no other service was changed. Do not promote the test disk to production or delete snapshots without the owner's approval.
