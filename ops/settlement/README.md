# Ghost settlement storage rehearsal

**Production remains blocked.** This kit probes a Linux disk and supplies a
reservation primitive for a future supervisor. It has no service launcher,
wallet interface, RPC client, deployment or release override. The current
Rust process does not automatically acquire this lock. The [worker candidate](CANDIDATE.md) holds separate service and delivery locks.

## Check the storage candidate

Use a disposable private volume and an unprivileged dedicated service user.
For this candidate we require a dedicated writable ext4 or XFS filesystem,
a device distinct from the host root, a working Linux procfs and a mount
root owned by root or the service user without group or other write access.
The guard rejects mounts of subdirectories, including many container binds.
A successful probe cannot establish storage durability across power loss.

Have the storage owner provision the following below the mount point. Do
this once outside service startup. Never initialize over existing state.

| Relative name | Owner and mode | Purpose |
| --- | --- | --- |
| `ghost/` | Service user, 0700 | Reservation and volume identity |
| `ghost/volume-id` | Service user, 0600 | 32 lowercase hexadecimal characters and a newline, a separate random identifier for this volume |
| `ghost/work/` | Service user, 0700 | Empty for initial checks, or an offline reconciled copy for restore checks |

Keep the expected identifier in independent deployment inventory. It detects
misconfiguration but cannot authenticate a snapshot or detect rollback.
Supply a free-space floor in bytes based on the observed peak proof workload,
journal growth, retention window and backup requirements. The probe locks the
mount directory, checks layout, writes random bytes to a temporary file,
syncs, renames, reads back, removes the probe and syncs the directories.

From the repository root, set the three variables to the planned mount,
its expected public identifier and the free-space floor. Run as the service
user on Linux with Python 3.10 or later.

```bash
/usr/bin/python3 -I -B ops/settlement/test_guard.py
/usr/bin/python3 -I -B ops/settlement/test_intent.py
/usr/bin/python3 -I -B ops/settlement/guard.py \
  --mount "$MOUNT" --volume-id "$VOLUME_ID" \
  --min-free-bytes "$FREE_FLOOR" --mode initial
```

Exit 0 with `storage_probe_passed` qualifies the probe alone. A failure
requires investigation before reuse. The tests use temporary directories,
a simulated mount table for positive checks and a real local process for
lock inheritance and forced exit. Repeat the probe on the intended disk,
after a remount and on a separate restored copy before approving storage.

## Supervisor integration contract

1. Fence every other writer to the same worker identity, including old
   builds, restored copies and replicas. Use a private, isolated host,
   umask 077, disabled core dumps, encrypted disk and encrypted snapshots.
   Keep the service master and endpoint secrets outside the state volume.
2. Before starting a reviewed build, the supervisor must enter
   `guard.reserve_writer(mount, volume_id, minimum_bytes, mode)`. This
   repeats the checks under an exclusive, nonblocking Linux `flock` and
   syncs `ghost/reconcile.pending` and its directory **before** yielding the
   lock descriptor. Treat any exception as a hard stop. Keep the context
   open until the child exits and use `pass_fds=(lock_fd,)` for that one
   foreground child so the lock survives supervisor failure. The lock is
   advisory and local. It cannot fence a second machine or a process that
   bypasses this code.
3. In the [host argument contract](../../engine/host/src/service.rs), the
   work directory is argument 5. Use the validated absolute path under the
   mount. Bind the control listener (argument 10) to an isolated loopback
   interface with no untrusted local peers. Keep timer argument 11 at zero
   during recovery. Block requests including `/work`, `/claim` and
   `/register` outside the trusted supervisor. A zero timer still permits
   manual work. Even `/status` can advance the record. Require separate
   admission checks before handling traffic.
4. Every exit, including a clean stop, leaves the pending marker. Do not
   automatically retry, roll back to an older disk or start at `now`.
   A record mismatch or exit 3 or 4 requires review. Stop new operations,
   fence the old process and preserve the original state. Reconcile
   signatures, validity windows, finalized market versions, spends, roots,
   payouts and balances using independently checked ledger history. A
   timeout alone cannot establish that a transfer failed.
5. After independent reconciliation, provision an approved restore copy
   on a fenced volume with a fresh identifier. Repeat the probe using
   `--mode restore`. There is no automatic marker reset. Restore mode
   requires exactly four files. Both `record.bin` and `journal.tsv` must
   be nonempty. The worker checks `addresses.txt` and `claims.txt`
   against replay, so both snapshots must exist even when empty.
   All must be regular service-owned 0600 files with one link.
   Compare all four with the approved backup inventory and verify their
   contents separately. The guard checks shape only.

## One submission and a cold restart

[The offline intent module](intent.py) models a single fill or fee claim
with an inclusive market slot window no wider than 32 slots. It does not
submit a transaction or support refunds with different expiry rules.

1. For a trusted adapter, parse the signed transaction in memory and verify
   the signature, cluster genesis, program, market account and slot bounds
   against the reviewed request. Compute SHA-256 over the **entire signed
   wire**. Pass only these public identifiers, signature, digest and two
   slot numbers to `Intent`. All byte fields use lowercase hex. The genesis,
   program, market and digest are 32 bytes each and the signature is 64
   bytes. Input validation checks format only. It cannot verify the
   signature or establish the provenance of caller-supplied metadata.
2. Use `intent.reserve_submission(mount, volume_id, minimum_bytes, mode, intent)`
   in place of `reserve_writer` for this one-shot exercise. The same writer
   lock and restart barrier apply. A second exclusive file,
   `ghost/submission.pending`, stores the canonical record and a checksum.
   Both files and directory entries must sync and the record must read back
   exactly before the context yields the lock. Failures before this point
   must prevent handoff. No transaction bytes, witness data or credentials
   are stored. Keep the metadata private. The checksum detects corruption
   but cannot authenticate a disk or rule out rollback.
3. After the process stops, `intent.review(mount, volume_id, a, b)` takes
   the same exclusive lock and reads the pending record without clearing it.
   Supply two `Observation` values from independently trusted readers.
   Each needs a distinct configured 32-byte source identifier, the same
   genesis, program, market and signature, a status, a slot and a boolean
   finality flag. For `success` and `failed`, use the actual inclusion slot
   and recomputed digest from that reader. For `absent`, use the reader's
   head slot and an empty digest. Distinct labels alone do not prove that
   the readers are independent.
4. Every result keeps the hold. Two matching finalized receipts in the
   window yield `hold_finalized_success` or `hold_finalized_failed`.
   Two finalized negative observations beyond the last allowed slot yield
   `hold_absent_past_window`. Absence alone does not establish that the
   transfer never landed. The application slot cutoff is distinct from
   blockhash expiry by block height. Disagreement or incomplete finality
   yields `hold_unresolved`. Treat every exception as a hard stop.
   Independently verify balances and spends before deciding recovery.

A second reservation is refused even after a clean exit. Tests kill a
local process after the sync barrier and perform cold inspection using
synthetic observations. This primitive does not wrap the existing Rust
sender. Integrate the barrier at the [actual send boundary](../../engine/host/src/node.rs),
including its resend path, before evaluating a supervised worker. Wrapping
service startup alone cannot enforce one reservation per transaction.

## Remaining work before a production trial

- The [service](../../engine/host/src/service.rs) syncs record entries but
  can treat read failures as empty state. Address appends, claim rewrites
  and journal updates need explicit durability and recovery tests. Require
  a durable submission record and reconciliation before retrying uncertain
  deliveries. The reservation marker is a coarse stop across process runs.
- The [proof builder](../../engine/host/src/core.rs) writes private witness
  data in the work directory. Separate ephemeral proof scratch from durable
  state, test interruption and failed exports, and exclude proof material
  from backups and logs. Keep raw journals and registrations private.
- A [Render persistent disk](https://render.com/docs/disks) would need a
  separate private worker, an exclusive attachment and a mount that passes
  the probe. Verify actual filesystem layout, backup and restore, restart
  behavior, outbound isolation and resource budgets on the target. Treat
  unsupported mounts as a failed qualification. Keep the web service
  separate. No Render environment was configured by this kit.
- Follow the [independent review and release criteria](../../docs/AUDIT_SCOPE.md).
  Require the supported prover and verifier set, ring activation, a tested
  stop and refund path and explicit limits for a funded pilot.
