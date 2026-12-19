# Checking Ghost AMM prover compatibility

**Production support remains unverified.** The 19 December 2026
[worker result](WORKER_REHEARSAL.md) covers an isolated prover and the
[mainnet-482586541 pool snapshot](POOL_RELEASE.md). It exercised all four
key shapes. A production decision still needs evidence from the intended
provider.

On 19 December a public HTTPS read of the
[PrivacyCash relay catalog](https://privacycash.fun/api/helius/v1/spr/proving-keys)
returned 136 download entries. All four expected gnark digests and sizes
matched. The separate runtime map contained 41 entries and none of these
four keys. The relay check provided no served-key list or attestation.
The tool reports `served: null` when the health body lacks a key list.

## Check the advertised keys offline

Collect these three public JSON files under the same review. Keep raw
captures private because responses can include signed download URLs.

1. Save the successful [pool checker](../tools/check_pool_release.py) output
   for profile `mainnet-482586541` as `pool.json`. Recheck the finalized slot,
   program and ring independently. Stop on a deployment change.
2. Obtain the Go prover's HTTP 200 `GET /health` body as `health.json`.
   Confirm the instance or pool serving the four routes with Helius.
   The [Go service](https://github.com/helius-labs/privacy-rings/blob/774de6e106b0b38bd8decdc22ebe7afcf2f1bd25/prover/server/server/server.go)
   reports `status` and `keys`. Each route name omits the `.key` suffix.
   A gateway can leave health private. The [Rust endpoint](https://github.com/helius-labs/privacy-rings/blob/774de6e106b0b38bd8decdc22ebe7afcf2f1bd25/prover/prover-server/src/api/health.rs)
   omits the served keys. In either case obtain evidence from the provider.
   Do not construct a health response from a download catalog.
3. Save the same deployment's HTTP 200 `GET /proving-keys` body as
   `catalog.json`. The [download catalog](https://github.com/helius-labs/privacy-rings/blob/774de6e106b0b38bd8decdc22ebe7afcf2f1bd25/prover/server/TRANSFER_SERVICE.md)
   uses full file names and can advertise more keys than an instance serves.
   Its runtime verifier map normally covers confidential signer and merge
   keys. An absent ring entry is reported as `unlisted`. A conflicting entry
   fails the comparison.

From the verified repository root, with the three files outside the checkout,
run the following commands. The tool uses only local files and never requests
a proof or follows an artifact URL.

```bash
python3 -I -B tools/test_provider_review.py
python3 -I -B tools/provider_review.py \
  --pool-report "$REVIEW/pool.json" \
  --health "$REVIEW/health.json" \
  --catalog "$REVIEW/catalog.json"
```

| Exit | Meaning |
| --- | --- |
| 0 | Reported pool identity, embedded pins, runtime ABI and program, four served names, gnark sizes and hashes all match the rehearsal profile. |
| 1 | Unreadable, oversized, malformed or ambiguous public input. |
| 2 | Evidence is missing or disagrees with the profile. Check the per-key results. |

Every result keeps release blocked. The tool compares claims in files.
It cannot authenticate the provider, bind the captures to one process or
time, check readiness, inspect hosted code, verify governance or evaluate
proof acceptance. It expects one service advertising all four routes.
Separate gateway pools need independent review of the route mapping.

## What remains open

The [per-key diagnostic](GNARK.md) recorded gnark 0.16.4 loading 0.16.3
objects for `transfer_ring_1_2`, `transfer_ring_2_4` and
`transfer_ring_3_4`. The anonymous `transfer_eddsa_ring_1_2` loaded
without that warning. In an offline comparison using both revisions'
public lockfiles and runtime descriptions with synthetic pool and health
reports, the [earlier revision](https://github.com/helius-labs/privacy-rings/blob/6e56ac1b6986b5296bbaf492e73b6afab88384a0/prover/server/prover/provingkeys/proving-keys.lock)
matched all four keys. At [774de6e](https://github.com/helius-labs/privacy-rings/blob/774de6e106b0b38bd8decdc22ebe7afcf2f1bd25/prover/server/prover/provingkeys/proving-keys.lock)
only the anonymous key differed among these four. Swapping it would
break the pinned pool comparison and leave all three warnings unchanged.

Ask Helius to identify the supported attested prover image, the routes and
four key digests for this exact pool, the supported reader for these three
objects and the policy for the [rotated EdDSA verifier](https://github.com/helius-labs/privacy-rings/pull/522).
Require documented compatibility or a matching supported replacement
set. Verify the attestation, repeat each preload and run fresh synthetic
proofs for every route against the target pool before reviewing release.
Keep private inputs local until that trust boundary has been reviewed.
