# Settlement worker candidate

**Isolated ledgers only.** This candidate refuses mainnet genesis and sends only to a numeric loopback URL. Leave funded order entry closed. A governance change cannot enable this build.

## Pre-activation checks

The [observer](OBSERVER.md) compares finalized program images, ring and pool
policy on two public providers. Its [monitor](monitor/README.md) runs without
a wallet and cannot activate settlement. The [encrypted restore drill](RESTORE.md)
requires an independently trusted checkpoint, the writer locks and a complete
four-file service record. It restores to quarantine only.

Staging now uses [scoped witness files](host/witness.rs) and syncs the
interrupted sell archive before releasing the test hold. The operator reported
a successful isolated V70 rehearsal for [0944461](#result-for-0944461). Independent
review and replay remain open. The earlier
[634f3b0 results](../../docs/evidence/worker-634f3b0.json) apply to that build alone.

## What runs

[Staging](../../tools/proof-review/worker_control.py) verifies the archived host, copies the replacement [service](host/service.rs) and [listener](host/door.rs), and replaces the old RPC sender with [delivery.rs](host/delivery.rs). It also clears the proof subprocess environment and removes the input after the proving command returns. This keeps the original build reproducible. Compiling the archived host directly does not exercise these changes.

- The worker acquires exclusive locks on its state and delivery directories. It checks state files before resuming and syncs journal writes and snapshot replacements. A torn final record can be truncated. Incomplete state or an ambiguous replacement stops startup.
- A supervisor supplies a fresh [control credential](CONTROL.md) for each process. The HTTP listener requires it even for status reads. Private witness inputs live in a separate scratch directory. Destroy the entire scratch filesystem on exit, including abnormal termination.
- Before a send, the worker verifies the local genesis, writes a private pending record, and syncs both the file and directory. It saves the signature, wire digest, instruction scope, blockhash and timing bounds. There is no stored signed packet or automatic rebroadcast.
- An acknowledged signature must match the submitted bytes. The worker waits for finality, checks status and compares the returned transaction byte for byte before archiving the record. Any uncertainty leaves the worker on hold. Preserve the volume and reconcile against a trusted ledger. No live reset API is provided.

## Evidence and limits

The public validator job tests a synthetic deposit interrupted after submission, an uninterrupted deposit through byte-checked finality, and a third submission withheld until expiry. It checks the Rust sender's pending record both before handoff and after process death. It also exercises the authenticated listener, state recovery and an independent in-memory model. The public validator does not execute V70 settlements.

The [earlier interruption run](../../docs/INTERRUPTION.md) provides the baseline for the candidate comparison. Only the disposable harness can clear its test hold after comparing the finalized sell and checking balances, notes and proofs.

The [storage probe](README.md) and [pilot limits](LIMITS.md) are separate supervisor components. They do not enforce a production cap in this build. The next review must cover durable restore, live admission, signer custody, a supported prover for all four keys, exact-build validator evidence and independent sign-off. See [the review scope](../../docs/SETTLEMENT_REVIEW.md).


## Result for 0944461

The [V70 operator report](../../docs/evidence/worker-0944461-v70.json) records
25 finalized synthetic transactions, including three expected rejections.
The operator reported six settlement proofs, two fills, graduation, two
worker restarts and a refund of 100,000,000 test lamports. After sell
confirmation was interrupted, the worker matched the original sell to its
saved intent and submitted nothing on restart. The two duplicate fee claims
produced no additional payments.

All 23 summary fields match the [checker](v70_result.py). The manifest,
archive and binary digests match the candidate record. The summary contains
no receipts or signed attestation. Independent reviewers still need to
replay the ledger. The [reproduction guide](V70_RESULT.md) explains the
limits of this evidence.

The separate [public deposit control](../../docs/evidence/worker-0944461.json)
recorded 15 finalized transactions and two worker restarts.
It recovered a torn journal, reconciled an interrupted deposit and confirmed
that a withheld deposit expired without changing its accounts. Two orders
remained pending. There were zero settlement proofs and zero fills. The gnark
version warning remains open. This build has no production approval.

## Reproduce the candidate

The [public job](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50487188843/job/155781678699) built and tested [0944461](https://github.com/sicutdeusvult/ghost-amm/tree/0944461f86e727a3647919d13a6946512548d1f8). The [machine-readable record](../../docs/evidence/worker-0944461.json) pins the 207-file review manifest, [CI archive](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50487188843/artifacts/17309033782) and both executables. GitHub requires sign-in for artifacts and retains this archive for a limited time. Use only a matching archive. If it expires, preserve the original report and qualify any replacement build separately.

[replay-candidate.sh](replay-candidate.sh) verifies the archive and each executable before touching project inputs. It fetches the pinned public sources, verifies the manifest, and stages the six public SPR assets without scanning the home directory. The private phase runs on a disposable ledger. Use an unprivileged x86-64 Linux account with Bubblewrap and the original validated V70 and V62A projects. Supply only the public GHOST values document. Never supply a wallet, seed or signing key.

```bash
bash ops/settlement/replay-candidate.sh "$CI_ZIP" "$V70" "$V62A" "$PUBLIC_VALUES"
```

With only the ZIP available, use `--check-archive-only` as the second argument. This mode does not execute the binaries or require a wallet. A successful archive check verifies identity only. Keep the historical [interrupted-sell wrapper](rehearse.sh) for the earlier result.
