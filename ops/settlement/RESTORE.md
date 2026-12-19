# Encrypted restore drill

Run this synthetic exercise as a regular Linux user from the repository root.
It requires Linux procfs, filesystem support for directory locks and
`renameat2(RENAME_NOREPLACE)`, and Python 3.10+ with the installed
`cryptography` package. Ubuntu provides it in `python3-cryptography`.
No downloads, RPCs, signers or live worker processes are involved.

```bash
/usr/bin/python3 -I -B ops/settlement/restore_drill.py
/usr/bin/python3 -I -B ops/settlement/test_restore_drill.py
```

[The drill](restore_drill.py) accepts no command-line options. It constructs
a disposable, owner-only directory and a fresh in-memory AES-256-GCM key.
An exit code of zero records a successful drill. The result always includes
`release: BLOCKED` and `worker_started: false`.

## What it checks

- The source contains only `store`, `delivery` and `limits`. The drill takes
  the worker's two exclusive directory locks in delivery-then-store order
  and also locks the limits ledger. Busy locks stop the backup.
- The four service files must match the controller's inventory. The drill
  checks the ledger record hash chain, journal framing, [finalized receipt
  checks](admission.py), genesis and halted limits history. It preserves
  outstanding obligations across recovery. Any pending delivery, unknown
  entry, link, unexpected owner, unsafe permission or nested mount blocks
  the snapshot. Signer files, credentials and proof scratch stay outside
  the inventory.
- The generation, volume identifier, release digest, market, genesis,
  policy and inventory are authenticated as associated data. An external
  archive digest and this checkpoint are required for restore. File names
  come solely from the validated checkpoint. Snapshots are bounded to 16 MiB.
- Each write is synced. The encrypted archive and the recovered directory
  each publish atomically without replacing existing destinations.
  Restored files must match the authenticated inventory and pass readback.
  The quarantine includes a review barrier and a directory named
  `delivery/pending.json` that blocks the Rust sender and admission.
  This directory cannot be mistaken for a valid signed submission record.
- [Tests](test_restore_drill.py) include loss of the source, process death
  before publication, a failed directory sync, concurrent writers, altered
  ciphertext, stale checkpoints and a late destination collision.

## Production boundary

The synthetic fixtures and encryption key expire with the drill. No backup
is retained, and this tool has no command to repair, promote or launch a
restored worker. It does not interpret market economics or reconstruct
ledger finality. A failed operation can leave private staging files.
Keep any such directory isolated and treat ambiguous publication as a hold.

Deployment still needs independent key custody and recovery, an off-volume
trusted record of the latest checkpoint and archive digest, host fencing,
real storage fault testing and independent ledger reconciliation. An attacker
who can roll back **both** the archive and all trusted controller records
defeats the exercise's freshness check. Local locks cannot fence other hosts.
