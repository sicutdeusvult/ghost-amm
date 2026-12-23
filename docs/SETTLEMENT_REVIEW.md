# Ghost AMM settlement review handoff

**23 December 2026.** [The pool upgrade](SPP_V11.md) replaced all four
Ghost keys. The current v2 catalog matched one. The ring remains inactive.
The earlier results below apply to the historical releases.

**Status on 20 December 2026 — no independent sign-off.** Review the
[separate supervised mainnet candidate](../ops/settlement/runtime/README.md)
including the staged source, signing policy, custody boundary, proof relay,
indexer, backup controller and both release signatures. The archived
[service entry point](../engine/host/src/bin/ghost-service.rs) is marked
for synthetic use. This document records engineering checks and the work
for an independent reviewer. Keep the service disconnected from public
order entry.

## Obtain the decision

Use the [read-only inventory](../ops/settlement/runtime/HOST_CHECK.md)
on the proposed Linux server. Record its volume identities privately,
then verify the actual release files, recovery drills and limits on that host.
Review the [release criteria](AUDIT_SCOPE.md#release-decision), including
setup provenance and upgrade authority. Record unresolved items and
retest decisions explicitly. A test pass or scan status alone supplies
neither of the two signatures.

The [offline checker](../ops/settlement/runtime/README.md#check-the-review-package-offline)
checks the exact release bytes against the review record, independently
measured artifact hashes and expiry. After the independent reviewer and
owner decide, it can also verify both detached signatures against their
separately trusted public keys. Keep the actual release, report, identities
and signatures outside the public repository.

## Candidate and scope

- The [20 December operator replay](evidence/2026-12-20-v70-replay.json)
  identifies harness `b147ae2` and reports nine passing input checks.
  The worker hashes and all 23 results match the [earlier operator report](evidence/worker-0944461-v70.json)
  for [0944461](evidence/worker-0944461.json). Both runs used the isolated worker.
  Independently verify the 25 transaction receipts, including the original
  interrupted sell, and match the six settlement proofs to the ledger.
  The public 15-transaction deposit control covers a separate scenario.
  The [seeded settlement workflow](../ops/settlement/seeded/README.md)
  provides a repeatable comparison with public test keys. It leaves the
  original operator ledger and exact production keys unverified.
- Review the [isolated worker candidate](../ops/settlement/CANDIDATE.md), including
  its staged source replacements. Compare the archived build and candidate
  separately. Test loss of the sender, local volume and confirmation at each
  write boundary. Verify that no other signer or replica can bypass the hold.

- Review [6b5be48](https://github.com/sicutdeusvult/ghost-amm/tree/6b5be483122e104c6ea2e2e81b5eda3ec12c2a06)
  for the interrupted settlement harness, intent storage and provider checker.
  Its 190-entry review manifest has SHA-256
  `49438b96fc7a442719ee55eec3a962614c929fc6465033483db2389f92ab3ef1`.
  Preserve the build identity of the actual worker and fixture separately.
- The [prior operator report](WORKER_REHEARSAL.md) is a baseline. The
  [interruption run](INTERRUPTION.md) recovered the original sell with
  zero sends during restart. Its [23-field summary](evidence/worker-6b5be48.json)
  records the operator's findings. Independently reproduce the test and
  reconcile the ledger for the exact proposed release. Include the client, relays,
  verifier identities, prover, signer and indexer in the reviewed scope.
- Compare the [deployed bytes and setup records](POOL_RELEASE.md) and
  [attested sessions](PROVIDER_REVIEW.md). The program hashes and four
  embedded key digests matched at [finalized mainnet slots](evidence/2026-12-19-readiness.json) 483,370,715
  and 483,370,713 on the Solana mainnet and PublicNode RPCs. Both reported
  activation, pause and authority rail off. Recheck all three flags and
  the governance authority immediately before making a release decision.

## Evidence required before signing

| Boundary | Review and reproduce |
| --- | --- |
| Worker submission | Compare [the candidate sender](../ops/settlement/host/delivery.rs) and [staged service](../ops/settlement/host/service.rs) to the archived host. Verify synchronization before send, exact-byte finality and the absence of transport retries. The rehearsal proxy alone cannot enforce this on a production process. |
| Recovery | Kill before and after submission, drop acknowledgments, test never-landed and conflicting receipts. Reconcile signature, blockhash validity, slot bounds, spend records, roots, payout and balances using independent finalized views. No automatic replay. |
| Storage | Run the [writer and intent tests](../ops/settlement/README.md) on dedicated storage. Prove fencing across machines, encrypted restore, disk-full handling, atomic updates to claims and registrations, and explicit refusal of unreadable state. Distinguish missing initial files from unreadable existing files. |
| Privacy and custody | Keep the [control listener](../ops/settlement/host/door.rs) private. Authenticate callers, minimize journal fields and separate volatile [proof inputs](../engine/host/src/core.rs) from durable state and backups. Verify cleanup on cancellation and process loss. Test key recovery with disposable signers. |
| Provers and indexing | Resolve the three gnark warnings, bind each hosted route to its attested build and reviewed key digest, and prove each shape against the target pool. Require the actual indexer on an already populated spent-note tree. |
| Program and governance | Independently review both relations, setup provenance, upgrade control, recipient binding and the deployed program. Check activation independently of local genesis. Apply [the full audit scope](AUDIT_SCOPE.md) including the setup and governance requirements. |

## Capped pilot decision

No cap, spend or launch is authorized by this packet. Record exact approved
values for maximum funded exposure, per-order and aggregate limits, maximum
unsettled obligations, participant list, mint, fee tier, network, time window
and expiry. Prove enforcement under concurrent orders and reboots before
admission. Specify who can halt intake, how to preserve refunds and how to
reconcile every obligation after a halt. Exercise those actions locally.
Any missing approval, stale observation, changed artifact or failed balance
check keeps the pilot closed.

The independent reviewer should sign a dated report naming their identity,
independence, scope, exclusions, evidence, findings, remediation owners and
retest decisions. The release owner separately signs the exact bounded
pilot authorization. Store sensitive review evidence privately.
