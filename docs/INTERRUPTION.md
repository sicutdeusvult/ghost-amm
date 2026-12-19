# Recovering after a lost confirmation

**19 December 2026. Synthetic work only. Production remains blocked.**
The earlier [25-transaction result](WORKER_REHEARSAL.md) covered a restart
after a confirmed buy. It provides no evidence of a lost confirmation.
The [public deposit test](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50466787237/job/155718618570)
interrupted the Rust sender at its first poll. All 15 receipts finalized,
the original deposit was recovered and two worker restarts preserved the
pending orders. That run had zero fills and zero application proofs.
The V70 sell interruption still requires an operator run.

## Failure boundary

1. On fresh local Agave, the [loopback proxy](../tools/svm/lost_confirmation.py)
   accepts one checked V1 transaction and forwards it once. The validator
   must return the exact signature from those bytes.
2. The submitting process must ask for the status of that same signature.
   The proxy kills only its attached child with SIGKILL before forwarding
   this first poll. A timeout, a refused submission or an unrelated crash
   fails the test. The sender cannot have received a confirmation. Agave
   may already have processed the transaction independently.
3. Another reader checks the original signature and exact bytes from the
   validator. The test stops on uncertain delivery. It never signs a
   replacement. A finalized receipt is required for every transaction.

| Run | Child stopped | Evidence required |
| --- | --- | --- |
| [Public CI](../tools/svm/worker_service.py) | The Rust [RPC sender](../tools/proof-review/worker_fixture.rs) uses the service's Node implementation for a synthetic creator deposit | Recover the original deposit, check custody and the tree, recover the pending order across service restart and finalize all 15 receipts. This job has no V70 application projects. |
| [Operator](../tools/svm/settle.py) | The actual ghost-service process after it submits the V70 sell fill | Match the stored intent, signature, exact bytes, slot window, application proof, three spends, reserves, payout and both fee balances. Wait for finalized inclusion before restarting. |

The operator run still checks repair of the incomplete record after the buy.
For the sell, the harness syncs a pending record before passing the bytes
to the local validator. It uses the [intent codec](../ops/settlement/intent.py)
in temporary storage. The production integration and disk qualification
remain separate. On restart the service must recover from the ledger. A
work request must be idle and leave the worker signature set and balances
unchanged. The restart proxy also rejects any attempted send, including
an identical retry that would produce the same signature. The operator
harness enables further submissions only after verifying the idle turn.
Claims, withdrawals and the expired order refund then run as
before. A pass requires the same 25 receipts, five worker transactions,
six application proofs, two fills, 16 spends, 24 leaves and version 5.

## Operator reproduction

Review the [19 December test source](https://github.com/sicutdeusvult/ghost-amm/tree/6b5be483122e104c6ea2e2e81b5eda3ec12c2a06).
The [launcher](../ops/settlement/rehearse.sh) takes the previously distributed
77e5878 operator ZIP. It checks both ZIPs and both executables and ignores
the old launcher. The Rust service is unchanged. The newer Rust fixture
adds a public deposit control that the operator path does not invoke.
Reuse of the original CI pair keeps the operator's two executables identical
to the earlier rehearsal.

Use an ordinary Linux user in WSL. Set absolute paths for the original
worker ZIP, both verified projects and the original **public** five-line
values file. Never pass a wallet or keypair. The first command is offline.
The second fetches pinned source, public images and six public files into
a disposable directory. It never scans the entire home folder.

```bash
bash ops/settlement/rehearse.sh "$ARCHIVE" --check-archive-only
bash ops/settlement/rehearse.sh "$ARCHIVE" "$V70" "$V62A" "$GHOST_PUBLIC_VALUES"
```

The expected summary adds `sell_confirmation_interrupted: true`,
`original_sell_reconciled: true`, `sell_intent_matched: true`,
`worker_restarts: 2` and `restart_submissions: 0`. Keep the final JSON
and exit code separate from public CI. Do not publish logs, intent records,
proof inputs, signatures or operator files.

## Review still required

This covers a successful send whose confirmation is lost. Also test a send
that never lands, conflicting history, an unavailable indexer, a restored
volume and a stale writer. A missing signature cannot by itself authorize a
replacement payment. Follow the [independent review packet](SETTLEMENT_REVIEW.md).
