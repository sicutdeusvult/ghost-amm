# ECHO settlement through the Ghost AMM worker

**Synthetic only. Production remains blocked.** This test runs the existing
`ghost-service` on a disposable Agave ledger. The public workflow cannot
access the original V70 proving projects. A successful public job and an
operator run answer different questions.

## What runs where

| Test | What it checks | What remains outside the test |
| --- | --- | --- |
| [Public proof tests](../tools/proof-review/test_fresh.py) | Signed and anonymous SPR transfers against the pinned loopback prover, SDK verification, negative controls and rollback of an empty application proof | Private V70 application proofs |
| [Worker model](../tools/proof-review/worker_flow.rs) | Five native market transitions, one refund, nine SPR proofs, recovery of notes and a fresh service checkpoint reader for each market version | Validator acceptance and crash recovery of a running process |
| [Public worker process](../tools/svm/worker_service.py) | Two pending orders, partial record repair, two restarts, unavailable proof tool and 15 finalized transactions | Confirmed settlement |
| [Operator rehearsal](../tools/proof-review/settlement.py) | The worker invokes Xark, submits both fills, both fee claims and a refund. A separate client checks each transition against the ledger and withdraws SOL. | Live governance, privacy against outside observers, independent audit and release approval |

An earlier [22-transaction run](AGAVE_REHEARSAL.md) used the operator's V70
projects with a separate proof harness. The table above describes the newer
tests. Only the operator's final summary can establish that the worker
delivered these transactions with the original projects.

[Public run 50460767055](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50460767055/job/155699587779)
passed the native model including the refund, the separate worker process test,
the ECHO rollback test and all four key diagnostics. The service checkpoint
reader test was added subsequently. The operator rehearsal is pending.

## Expected ledger

The fixture uses the public ECHO mint, a 300 basis point fee tier, a new
synthetic worker identity and one synthetic creator who also trades and
pays for the wallet transactions. Amounts below are **test lamports**.
The public SOL deposits and the wallet that pays for an exit are observable.
This fixture does not establish unlinkability.

| Step | Expected effect |
| --- | --- |
| Create and open | Two creation notes become reserves at version 1. The worker prepares the opening and the creator submits it. |
| Buy | A deposit of 100,000,000,000 graduates the market at 88,576,623,265 quote units. The buyer receives 8,683,893,541 change. Version 2. |
| Restart | Stop the process after confirmation, append three bytes of an unfinished record and restart. Recover the exact complete prefix, balances and version. A further work request must leave the ledger and signatures unchanged. |
| Sell | Spend half the acquired ECHO through an anonymous SPR proof and check the remaining shielded ECHO change. The seller receives 55,990,919,307. Version 3. |
| Claim | Pay the creator 1,341,348,333 and the platform 3,129,812,778. Check both commitments, zero both ledgers and reject repeated payment. Versions 4 and 5. |
| Withdraw | Spend 27,995,459,653 from the seller payout and 670,674,166 from the creator payout. Check both private change notes, recipient balance and public SOL custody. |
| Refund | Submit a 100,000,000 deposit with a deadline already past on the disposable ledger. Check the entire amount returns as a shielded SOL note. Market state remains at version 5. |

An operator pass requires **25 distinct finalized transactions**, including
three expected setup rejections, six application proofs, 16 spend records
and 24 tree leaves. Of the 25 transactions the service signs five. The
[ledger checker](../tools/svm/settle.py) checks their signatures, instruction
accounts, budgets, logs, proof bytes and resulting state. The independent
client reconstructs the tree from successful instructions after each step.
The disposable validator uses 256 ticks per slot to allow for local proving.
The program enforces its original 32-slot market window. This test does not
measure production throughput.

The platform payout check uses the public fee recipient and its commitment.
The test neither loads the platform signing key nor attempts a platform
withdrawal. The refund is a return to a shielded note. SOL withdrawals are
separate public transfers from synthetic notes.

## Running with the original projects

Use an unprivileged x86-64 Linux account with Bubblewrap, the verified
V62A workspace, V70 bundle and public SPR files. Start with the
[release inventory](RELEASE_INPUTS.md) and independent verification of
both contribution chains. The public values file must be the original
five-line `GHOST values 1` file. Never pass a wallet or keypair. Use a
fresh checkout of the exact source reviewed for the build.

1. Check the digest of `docs/review.sha256` against the reviewed revision,
   then run `sha256sum --quiet -c docs/review.sha256` from the repository root.
2. Download `ghost-worker-linux-x86_64.zip` from the successful isolated
   prover job for that revision. Check the archive digest from Actions.
   Use the separate `GHOST_SERVICE_SHA256` and `WORKER_FIXTURE_SHA256` lines
   in that job. The archive is valid only for a synthetic test. Do not
   deploy the executables.
3. Set the paths and hashes in the command below. The preparation step
   fetches public wheels and finalized program snapshots using read-only
   RPC. It stops if either program has changed. Only the pinned inputs
   are staged for the local test.

```bash
set -euo pipefail
umask 077
work=$(mktemp -d "$HOME/worker-public.XXXXXXXX")
bash tools/proof-review/prepare-echo.sh "$work/public"
/usr/bin/python3 -I -B -u tools/proof-review/settlement.py \
  --assets "$work/public" --v70 "$V70" --v62a "$V62A" \
  --values "$GHOST_PUBLIC_VALUES" --search "$SPR_SEARCH" \
  --worker-zip "$ARCHIVE" --service-sha256 "$GHOST_SERVICE_SHA256" \
  --fixture-sha256 "$WORKER_FIXTURE_SHA256"
```

[The adapter](../tools/proof-review/worker_xark.py) passes the staged
project and key explicitly to Xark. It verifies the returned proof and
compares the exported verifier and public input bytes. The worker also
checks the statement against its transition. The client matches the
public address to its Solana wallet and the owner hash in the deployed
configuration. The initial validator probe and the rehearsal use distinct
genesis ledgers. The temporary ledger and witness files are discarded.

Share only the final JSON summary and exit code. Keep logs, local paths and
wallet material private. Any failed step or missing summary leaves the
result unverified. Even a successful run reports `BLOCKED`. See the
[per-key gnark diagnostic](GNARK.md) and the
[release decision](AUDIT_SCOPE.md#release-decision).
