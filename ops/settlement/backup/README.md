# Cold backup and recovery for one settlement pilot

[`snapshot.py`](snapshot.py) seals one stopped worker's state to a different
filesystem. A separate process can restore it after the source has been lost.
The only recovery destination is a fresh, quarantined volume. Both commands
leave trading blocked.

## What to prepare

Use the unprivileged worker account on Linux with procfs, Python 3.10+,
`python3-cryptography` and `renameat2(RENAME_NOREPLACE)`. Keep the trusted
checkout, independent controller and key broker outside the backup set. Disable
plaintext swap, tracing and core dumps. Protect the source and recovery
volumes with disk encryption. Use [the storage preparation tool](../PREPARE_STORAGE.md)
on new dedicated ext4 or XFS mounts. Check physical independence and fence
other hosts separately. The tool checks mount identity, device separation,
ownership, free space and exclusive local locks.

Stop intake, halt the [limits ledger](../LIMITS.md) and stop the worker and any
storage monitor. Halting permanently closes this pilot to new reservations.
The worker's `ghost/reconcile.pending` marker must remain intact. Allow
only these directories under `ghost/work`, all mode 0700 with private
single-link files mode 0600.

| Directory | Required files |
| --- | --- |
| `store` | `record.bin`, `journal.tsv`, `addresses.txt`, `claims.txt` |
| `delivery` | `genesis` and all `finalized-<wire_sha256>.json` receipts |
| `limits` | `limits.v1` |

A pending submission, partial file, unknown entry or busy writer stops the
backup. Preserve the original state during reconciliation. Unresolved ledger
reservations remain in the backup. The pilot supports up to 4,096 finalized
receipts for one market, a 1 MiB checkpoint and 16 MiB of framed plaintext.
Signer keys, recovery credentials and proof scratch files stay outside this
layout.

## Controller contract

For each generation the independent controller supplies one trusted ASCII JSON
object with exactly the following fields. Retain it confidentially off-host.
Use nonzero lowercase hex digests and SHA-256 of exact file bytes.

| Field | Value |
| --- | --- |
| `schema`, `generation` | Integer 1 and a strictly increasing positive u64 for this vault |
| `source_id`, `vault_id` | Distinct 32-character hex volume IDs from approved inventory |
| `genesis`, `market` | Solana mainnet genesis and the approved base58 market address |
| `release_sha256` | Hash of the root-owned release JSON whose detached signatures the controller verified |
| `policy` | Approved [limits.Policy](../limits.py) fields including sorted `participants` and the computed `scope_sha256` |
| `store` | Object mapping the four bare store filenames to their digests |
| `archives` | Object mapping every finalized wire digest to the corresponding receipt file digest |
| `limits_sha256` | Digest of the halted limits file |

`scope_sha256` hashes compact ASCII JSON for the array
`["ghost-mainnet-v1",genesis,market,release_sha256]` with the three fields
encoded as JSON strings. The release approves all other policy fields.
The controller must authenticate the release, policy and current inventory
independently. The tool checks their consistency with the stopped state.
Never rebuild trusted pins by reading the vault or accepting an incoming order.

Pass a fresh random 32-byte binary key on inherited anonymous pipe 3 and the
checkpoint on a separate pipe 4. The broker must close the key writer before
streaming the checkpoint, then close that writer too. Keep each key recoverable
under independent custody. Avoid command lines, environment variables, logs
and disk files for either input. The following commands show arguments for
the controller's child process with both descriptors already open.

```bash
/usr/bin/python3 -I -B ops/settlement/backup/snapshot.py seal \
  --source "$SOURCE" --vault "$VAULT" --min-free-bytes "$FREE_FLOOR" \
  --key-fd 3 --checkpoint-fd 4
```

Require exit 0 and `result=sealed`. Retain the returned `archive_sha256`,
generation and checkpoint in rollback-protected storage separate from the
vault. The archive uses AES-256-GCM with the full checkpoint and program as
authenticated data. Publication syncs and reads back the ciphertext without
overwriting any previous generation. Loss of both the vault and the trusted
records, or rollback of both, defeats recovery or freshness checks.

## Recovery

Use the latest independently recorded checkpoint, archive hash and matching
key. Supply fresh pipes and a separate empty prepared target with a new ID.
The source can remain disconnected.

```bash
/usr/bin/python3 -I -B ops/settlement/backup/snapshot.py restore \
  --vault "$VAULT" --target "$TARGET" --target-id "$TARGET_ID" \
  --archive-sha256 "$ARCHIVE_SHA256" --min-free-bytes "$FREE_FLOOR" \
  --key-fd 3 --checkpoint-fd 4
```

Require exit 0 and `result=quarantined`. Check the reported generation and
file count against the trusted inventory. A recovery writes the target's
restart barrier before writing any plaintext. It verifies every file and
publishes `ghost/work/quarantine` with its own barrier and a blocking directory
named `delivery/pending.json`. Preserve these holds. An error may leave
`.sealing`, `.restoring` or a partially published state. Isolate that volume
for review. There is no cleanup, promotion or restart command.

An independent recovery review still needs to replay worker state, reconcile
ledger finality and outstanding obligations, and verify signer custody. This
tool cannot establish those facts or qualify a host.

## Tests

Run `/usr/bin/python3 -I -B ops/settlement/backup/test_snapshot.py` as a
regular Linux user. [The hosted CI exercise](ci_snapshot.sh) uses three
disposable ext4 images and separate seal and restore processes. Its in-memory
fixture key and synthetic checkpoint expire with the job.
