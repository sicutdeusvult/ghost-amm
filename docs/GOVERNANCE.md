# GHOST ring activation and governance

**23 December 2026.** [The pool upgrade](SPP_V11.md) replaced all four
Ghost keys. The current v2 catalog matched one. The ring remains inactive.
The earlier results below apply to the historical releases.

**20 December 2026 · Registered, awaiting activation.** The
[finalized snapshots](evidence/2026-12-20-readiness.json) at slots
483,758,906 and 483,758,911 matched the deployed Ghost and pool images
and all four embedded proving key digests. Both observers then reported
activation, pause and the authority rail off at slot 483,758,962.
The [supervised candidate](../ops/settlement/runtime/README.md) remains
disconnected. The [test validator](../ops/settlement/seeded/README.md)
uses its own local authority. It cannot change the mainnet ring.

**18 December baseline.** The [read-only preflight](../launchpad/ops/engine-preflight.ts) returned exit code 2 on two mainnet RPC endpoints. Both verified the [deployed GHOST program](../deployments/mainnet/README.md) and reported the same pool settings. Neither check authorized a launch.

| Finalized observation | Result |
|---|---|
| `api.mainnet-beta.solana.com` | Slot 483,025,336 |
| `solana-rpc.publicnode.com` | Slot 483,025,374 |
| GHOST program | [DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp](https://explorer.solana.com/address/DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp) |
| Ring registration | [FpgJWBu2xjZSFKgTU3hSE6Wjt3HFjNuLbULo6KV3f8AJ](https://explorer.solana.com/address/FpgJWBu2xjZSFKgTU3hSE6Wjt3HFjNuLbULo6KV3f8AJ) |
| Shielded pool program (SPP) | [ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW](https://explorer.solana.com/address/ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW) |
| Pool protocol configuration | [EienwBSpsbAetT3RAAMzVA9rB5RHgCF7yTH7FFST6AK5](https://explorer.solana.com/address/EienwBSpsbAetT3RAAMzVA9rB5RHgCF7yTH7FFST6AK5) |
| Pool activation authority (`ring_creation_authority`) | [Dhf62DbddAc2uDNqnz13W8Z1MpF5MVJ8dvh3Uvhif7Tr](https://explorer.solana.com/address/Dhf62DbddAc2uDNqnz13W8Z1MpF5MVJ8dvh3Uvhif7Tr) |
| Ring flags | Activation off, pause off, authority rail off |
| Pool policy | New rings need governance activation. New SPL interfaces are permissionless. |

## Who controls each decision

- The [SPP specification](https://github.com/helius-labs/privacy-rings/blob/774de6e106b0b38bd8decdc22ebe7afcf2f1bd25/docs/spec.md#authority-governance) describes an activation vault controlled through a Squads smart account. The snapshot reads the authority address from SPP. It does not check the vault's live members or signing threshold.
- Only the configured pool authority can [change activation](https://github.com/helius-labs/privacy-rings/blob/774de6e106b0b38bd8decdc22ebe7afcf2f1bd25/programs/shielded-pool/src/instructions/ring_config/set_activation.rs). Governance must submit its [instruction](https://github.com/helius-labs/privacy-rings/blob/774de6e106b0b38bd8decdc22ebe7afcf2f1bd25/protocol-ops/instructions/src/set_ring_activation.rs) to SPP separately from registration and without calling the candidate program. No GHOST wallet, release job or website setting can grant this permission. Registering again cannot activate the existing ring.
- The [GHOST program](../deployments/mainnet/program/src/lib.rs) registers with a zero ring owner. Local operators cannot use the ring owner's pause control. A separate wallet retains GHOST program upgrade authority. Neither role controls SPP activation.
- GHOST uses `ring_deposit` and `ring_transact`. Under the [ring account rules](https://github.com/helius-labs/privacy-rings/blob/774de6e106b0b38bd8decdc22ebe7afcf2f1bd25/docs/spec.md#ring-accounts) these require an active, unpaused ring. The separate `ring_authority_transact` capability is unnecessary. The requested scope leaves it disabled. Deactivation freezes ring notes, including an expired order awaiting refund. A recovery plan must account for governance reactivation.

## Repeat the check

From a clean checkout with Node.js 22.13 or later, run the following in the repository root. The live commands need no wallet or signature.

```bash
cd launchpad
npm ci
npm test -- tests/engine-review.test.ts
GHOST_MAINNET_RPC=https://api.mainnet-beta.solana.com npm run --silent engine:preflight
```

Repeat the final command with a separate trusted HTTPS provider. Use the same reviewed commit. Each read checks the mainnet genesis hash and fetches the program, program data, registration and pool configuration together at a finalized slot. Record each slot, digest, authority and flag. Check that the slots are recent and compare the results. Keep endpoint credentials out of evidence.

| Exit | Decision |
|---|---|
| 1 | The snapshot could not be verified. Stop and resolve the discrepancy. |
| 2 | The release matched, but a ring or governance condition blocks the proposed launch. Review every item in `blockers`. |
| 0 | The observed on-chain conditions passed. Keep the service, prover, indexer and independent review checks open until separately verified. |

An activation authority change or an enabled authority rail requires review even when `state` reads `active`. Verify any legitimate authority rotation with governance and independent finalized reads before updating the recorded address. The permissionless activation flag sets the initial state for new registrations only. Use this ring's own `activated` and `paused` fields.

## Request a review

The [Helius Custom Rings documentation](https://www.helius.dev/docs/privacy/integration/custom-ring) directs integrators to [Helius Contact](https://www.helius.dev/contact) or `sales@helius.xyz`. Ask for routing to the SPP governance team. The documentation describes an enterprise product under review. Its timeline provides no approval date for this independent GHOST implementation. We found no published self-service activation process.

### Questions for the integration review

- Which third-party rings can enter an isolated test environment? Which program builds, setup records and independent reports are required?
- Can the service attest the exact proving key digests for `transfer_eddsa_ring_1_2`, `transfer_ring_1_2`, `transfer_ring_2_4` and `transfer_ring_3_4`? Which indexer release supports these transactions?
- How will operators verify governance decisions, signer changes and deployment identity? Who coordinates reactivation when a pause interrupts refunds?

Use the [deployment record](../deployments/mainnet/README.md) and [review packet](AUDIT_SCOPE.md) for public evidence. Keep the [release criteria](AUDIT_SCOPE.md#release-decision) in force even if governance approves the ring.
