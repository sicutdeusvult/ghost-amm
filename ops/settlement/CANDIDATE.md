# Settlement worker candidate

**Isolated ledgers only.** This candidate refuses mainnet genesis and sends only to a numeric loopback URL. Leave funded order entry closed. A governance change cannot enable this build.

## What runs

[Staging](../../tools/proof-review/worker_control.py) verifies the archived host, copies the replacement [service](host/service.rs) and [listener](host/door.rs), and replaces the old RPC sender with [delivery.rs](host/delivery.rs). It also clears the proof subprocess environment and removes the input after the proving command returns. This keeps the original build reproducible. Compiling the archived host directly does not exercise these changes.

- The worker acquires exclusive locks on its state and delivery directories. It checks state files before resuming and syncs journal writes and snapshot replacements. A torn final record can be truncated. Incomplete state or an ambiguous replacement stops startup.
- A supervisor supplies a fresh [control credential](CONTROL.md) for each process. The HTTP listener requires it even for status reads. Private witness inputs live in a separate scratch directory. Destroy the entire scratch filesystem on exit, including abnormal termination.
- Before a send, the worker verifies the local genesis, writes a private pending record, and syncs both the file and directory. It saves the signature, wire digest, instruction scope, blockhash and timing bounds. There is no stored signed packet or automatic rebroadcast.
- An acknowledged signature must match the submitted bytes. The worker waits for finality, checks status and compares the returned transaction byte for byte before archiving the record. Any uncertainty leaves the worker on hold. Preserve the volume and reconcile against a trusted ledger. No live reset API is provided.

## Evidence and limits

The public validator job tests a synthetic deposit interrupted after submission, an uninterrupted deposit through byte-checked finality, and a third submission withheld until expiry. It checks the Rust sender's pending record both before handoff and after process death. It also exercises the authenticated listener, state recovery and an independent in-memory model. The public validator does not execute V70 settlements.

The [operator report](../../docs/INTERRUPTION.md) covers the earlier build. Reproduce the full sell and refund sequence with the exact candidate binaries on an isolated ledger before attributing the result to this code. Only the disposable harness can clear its test hold after comparing the finalized sell and checking balances, notes and proofs.

The [storage probe](README.md) and [pilot limits](LIMITS.md) are separate supervisor components. They do not enforce a production cap in this build. The next review must cover durable restore, live admission, signer custody, a supported prover for all four keys, exact-build validator evidence and independent sign-off. See [the review scope](../../docs/SETTLEMENT_REVIEW.md).
