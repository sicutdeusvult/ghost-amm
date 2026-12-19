# Recovering after a lost confirmation

**19 December 2026. Synthetic work only. Production remains blocked.**
The earlier [25-transaction result](WORKER_REHEARSAL.md) covered a restart
after a confirmed buy. It provides no evidence of a lost confirmation.
The [public deposit test](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50466787237/job/155718618570)
interrupted the Rust sender at its first poll. All 15 receipts finalized,
the original deposit was recovered and two worker restarts preserved the
pending orders. That run had zero fills and zero application proofs.

## V70 sell result

**Passed on the operator's isolated validator on 19 December 2026.**
The operator reported exit code 0 using the [pinned launcher](https://github.com/sicutdeusvult/ghost-amm/blob/bd29a8bea45ab7992fa01fd53f2fdcd0c3efff15/ops/settlement/rehearse.sh).
All 23 fields in the [summary](evidence/worker-6b5be48.json) match the
[test expectations](https://github.com/sicutdeusvult/ghost-amm/blob/6b5be483122e104c6ea2e2e81b5eda3ec12c2a06/tools/proof-review/worker_control.py).
This is operator evidence. Independent ledger replay and production
storage qualification remain outstanding.

| Observation | Result |
| --- | --- |
| Restart after the confirmed buy | The service recovered the incomplete record. |
| Interruption during the sell | The proxy stopped the worker after the validator returned its signature and before the worker received confirmation. |
| Reconciliation | The original sell matched the saved intent. The harness waited for finality before the second restart. |
| First work request after recovery | Idle with zero sends, including retries of the same bytes. |
| Accounting | 25 finalized transactions including three expected rejections. Six application proofs, five worker transactions, two fills, graduation and 24 leaves. |
| Follow-up | Both fee payments and both partial exits matched the baseline. Two duplicate claims were refused. The expired order received 100,000,000 synthetic lamports in a shielded note. |

The [summary check](../tools/proof-review/test_settlement.py) compares both
runs. Of the 19 original fields, only the restart count changed, from one
to two. Four new fields record the interruption, the recovered sell, the
intent comparison and the restart submission count. The gnark warning
remained present and the release verdict remained blocked.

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

## An order that never reaches the validator

**[Passed on isolated Agave](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50471535193/job/155733505083)**
at [3cd945f](https://github.com/sicutdeusvult/ghost-amm/tree/3cd945f86c51f4f244c9ed55727bf586af8439e2).
The service binary matched the operator baseline. The new public fixture
added the withheld order. It used no operator inputs. The job reported
15 finalized transactions, two pending orders and zero fills.

The [public sender control](../tools/svm/worker_service.py) also prepares
a distinct third deposit of 0.2 synthetic SOL. It verifies the signature in
simulation and stops the Rust sender before forwarding the submission to
Agave. It waits until the finalized block height has passed the last valid
height, checks that the blockhash is invalid, and requires both historical
status and transaction lookups to return no receipt. The payer, custody,
tree and market must remain unchanged. The service must still see exactly
two pending orders after restart. No replacement is sent.

This control tests a known dropped deposit on one isolated validator. It
cannot establish absence across a production RPC outage or authorize a retry.

## Review still required

Test a V70 fill that never lands, conflicting history, an unavailable indexer,
a restored volume and a stale writer. A missing signature cannot by itself authorize a
replacement payment. Follow the [independent review packet](SETTLEMENT_REVIEW.md).
