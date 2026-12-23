# Shielded pool v1.1 and the launchpad

**23 December 2026.** The Solana shielded pool changed at slot 484,623,741.
The Ghost program stayed at its previous address and its ring remains registered
and inactive. The launchpad keeps funded Ghost orders closed.

## SDK build

The latest [published TypeScript SDK](https://www.npmjs.com/package/@heliuslabs/spr/v/0.10.0-alpha)
and [Helius main](https://github.com/helius-labs/privacy-rings/tree/f328bb498463527664f7bc6455f6d4f69dbdbf56/sdk-libs/ts)
both say 0.10.0-alpha. The published package predates the 22 December pool
release. The newer source changes 93 of the 136 key digests, omits proof
attestations for instructions signed by a ring, updates the ring merge limit
and recognizes errors 7092 and 7093. Prover session attestation remains mandatory.

Run `npm ci` and `npm run build` on Node 24. If lifecycle scripts were disabled,
run `node ops/spr-v11.mjs` before using the SDK. The offline installer checks
the entire npm distribution, applies eight file differences from the Apache-2.0
upstream build and compares every output file. Unknown and partially updated
installations fail. A matching installation stays unchanged. There are no new
network dependencies at build time.

To reproduce the reference in a separate clean checkout of Helius
[privacy-rings](https://github.com/helius-labs/privacy-rings), check out the
commit above, run `npm ci --ignore-scripts` and then `npm run build:ts`.
Compare its `sdk-libs/ts/dist` with `node_modules/@heliuslabs/spr/dist` here.
All 263 files must match, including the license. The two directory hashes in
[the delta](../ops/spr-v11.json) cover sorted relative paths with forward slashes.
Hash the UTF-8 lines consisting of lowercase file SHA-256, two spaces, path and LF.

## Public checks

Run `node --import tsx ops/sdk-prover-check.ts` from the launchpad.
The check reads the signed policy and catalog through the relay without
dispatching a proof, signing a transaction or touching a wallet. A partial
catalog is expected to return exit 2. `--default-pins-only` tests just the
41 default static keys and cannot establish Ghost compatibility.

The attested v2 response contained 91 entries. It matched those 41 keys and
`transfer_eddsa_ring_1_2.key`. It omitted `transfer_ring_1_2.key`,
`transfer_ring_2_4.key` and `transfer_ring_3_4.key`. The optional runtime
set was absent. The EdDSA shape cannot substitute for the three shapes
used by the service. The earlier v1 results apply only to the previous
pool. Catalog presence by itself cannot verify a proving route.

The [pool release](https://github.com/helius-labs/privacy-rings/releases/tag/shielded-pool-v1.1.0)
and [prover update](https://github.com/helius-labs/privacy-rings/pull/752) are separate
from activation by pool governance. Production settlement also needs matching
worker and prover keys, current end-to-end proofs, server qualification,
independent review and owner approval.

This project is independent of Helius. The changes to the installed SDK
derive from [Helius source under Apache-2.0](https://github.com/helius-labs/privacy-rings/blob/f328bb498463527664f7bc6455f6d4f69dbdbf56/LICENSE).
The original license remains in the installed distribution.
