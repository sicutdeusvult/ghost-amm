# Offline pilot limits and emergency stop

[limits.py](limits.py) is a local accounting component for rehearsal. It
has no network, signing or launch path. There is no default policy. All
amounts are integer lamports. Run the synthetic tests as a regular Linux
user from the repository root.

```bash
/usr/bin/python3 -I -B ops/settlement/test_limits.py
```

## Operating contract

1. Supply an independently approved `Policy`. Its `scope_sha256` binds
   the deployment, genesis, program, market, mint, fee tier, operator,
   exposure calculation and approval to an external review record. Provide
   sorted, unique participant identifiers and four positive caps. Scope,
   participant, order and evidence identifiers use nonzero 32-byte values encoded
   as 64 lowercase hex characters. Use opaque identifiers and protect the
   ledger as sensitive metadata.
2. Provision once with `initialize(path, policy)` in a dedicated absolute
   path under a private 0700 parent, separate from the worker state. Use
   the same vetted path and policy on every restart. Missing, mismatched,
   unsafe or incomplete state blocks intake. Never provision over a lost
   or restored ledger.
3. Call `reserve(path, policy, slot, order, participant, lamports, expiry)`
   before committing to an order. Supply a trusted current finalized slot
   and a unique stable identifier bound to the exact order. The maximum
   exposure must include all outstanding liabilities. Admission requires
   `first_slot <= slot < expiry <= end_slot`. A new durable charge returns
   `True`. A matching open duplicate returns `False` and must never trigger
   another send. Every exception requires a hold. Neither return value
   authorizes submission.
4. `inspect(path, policy)` reports counts, totals, last recorded slot and
   the stop flag. Order expiry, missing receipts and timeouts preserve
   the full charge. After independent finality and accounting checks,
   `reconcile(path, policy, slot, order, outcome, reviewed_evidence)` records
   a manual `settled` or `refunded` decision with a unique evidence digest.
   Only outstanding exposure falls. Aggregate and participant ceilings
   apply to cumulative charges for the entire pilot.
5. For an emergency, fence intake and signing, then call `halt(path, policy)`.
   It serializes with reservations and permanently closes the book to new
   charges. A reservation attempted at or beyond the policy end also
   closes the book. Recording refunds and settlements remains possible.
   Preserve in-flight obligations and reconcile them separately. No reset
   or automatic retry is provided.

## Boundaries

The file holds up to 4,096 orders. Writers take a local directory lock,
replay and validate the event history, sync a private staging file and
atomically replace the snapshot. An interrupted write may leave a staging
file, which blocks further use. A failed operation may already have taken
effect. Reconcile from trusted history before resuming.

This module trusts the supervisor to authenticate identities, decisions,
slot freshness and reviewed evidence. It cannot verify those inputs, stop
other machines, detect a valid snapshot rollback, enforce on-chain limits
or cancel an existing send. Before live use, test external writer fencing,
encrypted restore and the full interval between reservation and signing.
The [release criteria](../../docs/SETTLEMENT_REVIEW.md) remain in force.

## Admission with a stopped worker

[admission.py](admission.py) checks the worker's delivery directory under the same exclusive Linux lock as the Rust sender. It requires a reviewed inventory of finalized records, a synthetic genesis, a market address and the prior limits snapshot digest. It refuses to reserve if another writer is active, a send is pending, or the inventory has changed. Each refund record must match the specific market and its expiry. A successful charge stays blocked and cannot dispatch a transaction. The independent controller must retain its trusted snapshot and inventory outside the checked volume.

Run `python3 -I -B ops/settlement/test_admission.py` with an unprivileged Linux user.
