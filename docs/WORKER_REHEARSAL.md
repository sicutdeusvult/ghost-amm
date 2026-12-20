# ECHO settlement through the Ghost AMM worker

**Synthetic only. Production remains blocked.** This test runs the existing
`ghost-service` on a disposable Agave ledger. The public workflow cannot
access the original V70 proving projects. A successful public job and an
operator run answer different questions.

## Public test setup

The [seeded rehearsal](../ops/settlement/seeded/README.md) runs the full
lifecycle with public test keys on a private ledger. It compares all 25
transaction results and 23 accounting and recovery fields. It uses its own
test program, market and worker. The existing public deposit control still
uses the pinned deployed images.

## Candidate 0944461

On 20 December the operator [ran the original projects again](evidence/2026-12-20-v70-replay.json)
using [harness b147ae2](https://github.com/sicutdeusvult/ghost-amm/tree/b147ae2b498d6e25797281970889bc52e4fac5a8).
All nine inventory checks passed, including the platform owner. Both the
worker archive and the 23 result fields matched the earlier run. This
report carries the [launcher and worker identities](../ops/settlement/V70_RESULT.md)
separately. The supervised mainnet service did not run.

The [operator's V70 report](evidence/worker-0944461-v70.json) records a
successful local rehearsal with the [candidate binaries](evidence/worker-0944461.json).
All 23 summary fields match the interruption test, including six settlement
proofs and zero new submissions on recovery. The [candidate notes](../ops/settlement/CANDIDATE.md#result-for-0944461)
distinguish this report from the public deposit control. Independent ledger
replay remains pending.

The [second operator run](INTERRUPTION.md) stopped the worker during the
sell and recovered the original transaction without a retry. The
[earlier summary](evidence/worker-6b5be48.json) preserves the accounting below.
See the [independent review packet](SETTLEMENT_REVIEW.md) for production
requirements.

## Baseline operator result on 19 December 2026

**Passed on one isolated validator.** The operator reported exit code 0 for
[77e5878](https://github.com/sicutdeusvult/ghost-amm/tree/77e58788d97b584f9f5de08824ec2d53511a5727).
The [summary](evidence/worker-77e5878.json) matches all 19 expected fields,
including the gnark warning and `release: BLOCKED`. It records the result
reported by the operator. Independent reviewers still need to reproduce
the test. No raw ledger, proof inputs or wallet records are included.

| Observation | Result |
| --- | --- |
| Finality | 25 transactions, including 22 accepted and 3 expected setup rejections |
| Settlement | 6 application proofs and 5 worker-signed transactions. The creator submitted the opening. |
| Market | One buy, graduation, one sell, two claims, version 5 and 24 leaves |
| Recovery | One restart after the confirmed buy. The service repaired an incomplete record without repeating the fill. |
| Claims | Creator and platform payments checked. Two repeated requests produced no new payouts. |
| Exits | Two partial SOL withdrawals, from the seller and creator. The platform check ended at the shielded commitment. |
| Expiry | The worker returned all 100,000,000 test lamports to a shielded note. Market version stayed at 5. |

### Accounting in synthetic lamports

The buy and sell generated 4,471,161,111 in combined fees. The creator share
rounds down separately on each trade. Both payments together account for
every fee lamport. The partial withdrawals below spend part of the payouts.

| Recipient | Payout | Withdrawn | Remaining in the payout note or its change |
| --- | ---: | ---: | ---: |
| Seller | 55,990,919,307 | 27,995,459,653 | 27,995,459,654 |
| Creator | 1,341,348,333 | 670,674,166 | 670,674,167 |
| Platform | 3,129,812,778 | 0 | 3,129,812,778 |

The 100,000,000,000 buy deposit reconciles to 8,683,893,541 buyer change,
30,854,026,041 remaining quote reserves, the seller payout and both fees.
The expired order was a separate deposit. Network and tree fees were paid
separately. The [ledger checks](../tools/svm/settle.py) also require 16
distinct spend records. The final JSON contains the summary only.

### Reproduction details

The [public build](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50461055860/job/155700505233)
provided the two Linux executables. The validator used the
[mainnet-482586541 pool snapshot](POOL_RELEASE.md) and a fresh local genesis.
The separate historical `spp.so` belongs to the SPR inventory. The public
build did not have the operator's V70 inputs.

| Input | SHA-256 |
| --- | --- |
| Review manifest for 77e5878 | `2ed240223de48e5b0b0043730fd4bc95d95528de18e300e10a7c30768b88e66b` |
| [CI archive](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50461055860/artifacts/17298169548) | `67de2fa20c53bfc3fd30e43113e6a95b8f01f7460ce51bb883145fff2e3a9224` |
| ghost-service | `80ff20c72ef0be07dc84f8c7d5f7a947e24d48d53f6fd7138c7ae75263a4afd9` |
| worker_fixture | `476f3682aa6e55898d73c93d76d67b2c803e040448954f71745f84bc6c877717` |

The baseline covers recovery **after confirmation**. The second run used
the same two binaries for the [interrupted sell](INTERRUPTION.md). Both
cases still need independent [recovery drills](AUDIT_SCOPE.md#recovery-drills).
The [gnark report](GNARK.md) identifies the affected keys and the remaining
compatibility question.

## What runs where

| Test | What it checks | What remains outside the test |
| --- | --- | --- |
| [Public proof tests](../tools/proof-review/test_fresh.py) | Signed and anonymous SPR transfers against the pinned loopback prover, SDK verification, negative controls and rollback of an empty application proof | Private V70 application proofs |
| [Worker model](../tools/proof-review/worker_flow.rs) | Five native market transitions, one refund, nine SPR proofs, recovery of notes and a fresh service checkpoint reader for each market version | Validator acceptance and crash recovery of a running process |
| [Public worker process](../tools/svm/worker_service.py) | Original deposit recovered after lost confirmation, a separate deposit withheld through expiry, two pending orders, partial record repair, two restarts and 15 finalized transactions | Confirmed settlement |
| [Operator rehearsal](../tools/proof-review/settlement.py) | The worker invokes Xark, submits both fills, both fee claims and a refund. A separate client checks each transition against the ledger and withdraws SOL. | Live governance, privacy against outside observers, independent audit and release approval |

An earlier [22-transaction run](AGAVE_REHEARSAL.md) used the operator's V70
projects with a separate proof harness. The table above describes the newer
tests. Only the operator's final summary can establish that the worker
delivered these transactions with the original projects.

[Public run 50460767055](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50460767055/job/155699587779)
passed the native model including the refund, the separate worker process test,
the ECHO rollback test and all four key diagnostics. The service checkpoint
reader test was added subsequently. The [subsequent build](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50461055860/job/155700505233)
passed the checkpoint reader test and supplied the operator's test binaries.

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
| Sell | Spend half the acquired ECHO through an anonymous SPR proof and check the remaining shielded ECHO change. The seller receives 55,990,919,307. Version 3. In the second run, stop the worker after submission, reconcile the original sell and require zero restart sends. |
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
   are staged for the local test. Restrict discovery to a dedicated directory
   with the six verified public files. A previous broad directory search
   stopped before the worker started. The command below uses the pinned
   [SPR restore tool](../tools/restore_spr.py) to populate a new directory.

```bash
(
set -euo pipefail
umask 077
ulimit -c 0
work=$(mktemp -d "$HOME/worker-public.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
bash tools/proof-review/prepare-echo.sh "$work/public"
/usr/bin/python3 -E -s -S -B -u tools/restore_spr.py --fetch "$work/spr"
/usr/bin/python3 -I -B -u tools/proof-review/settlement.py \
  --assets "$work/public" --v70 "$V70" --v62a "$V62A" \
  --values "$GHOST_PUBLIC_VALUES" --search "$work/spr" \
  --worker-zip "$ARCHIVE" --service-sha256 "$GHOST_SERVICE_SHA256" \
  --fixture-sha256 "$WORKER_FIXTURE_SHA256"
)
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
