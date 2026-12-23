# Checking Ghost AMM prover compatibility

**23 December 2026.** [The pool upgrade](SPP_V11.md) replaced all four
Ghost keys. The current v2 catalog matched one. The ring remains inactive.
The earlier results below apply to the historical releases.

**20 December 2026.** The [hosted check](HOSTED_ROUTES.md) confirmed
delivery and verification for all four synthetic statements on the current
v1 relay. The attested v2 service returned `proving_key_not_served` on all
four requests. The [saved report](evidence/2026-12-20-helius.json) covers
the pinned pool. Production release and ongoing service support remain open.

## Earlier public catalog

On 19 December a public HTTPS read of the
[PrivacyCash relay catalog](https://privacycash.fun/api/helius/v1/spr/proving-keys)
returned 136 download entries. All four expected gnark digests and sizes
matched. The separate runtime map contained 41 entries and none of these
four keys. The relay check provided no served-key list or attestation.
The tool reports `served: null` when the health body lacks a key list.

## Encrypted relay checks on 19 December

Both SDKs verified AWS Nitro attestation using their signed mainnet policies
through the PrivacyCash relay. The two attested images and their encrypted
catalogs differed. All requests in this check were GETs. No proof input
or wallet was supplied.

| Lock and policy | PCR0 prefix | Encrypted catalog | SDK runtime set |
| --- | --- | --- | --- |
| [0.9.0-alpha](https://github.com/sicutdeusvult/privacycash/tree/1067c1eae6270e419979313e5f210e97a197d9c0), v1 | `5d5b9e4c` | 136 entries, all four Ghost hashes match | Default set loaded, no custom ring keys |
| [0.10.0-alpha](https://github.com/sicutdeusvult/privacycash/tree/1285256fb7611022ad4c069e3a6aafb725193669), v2 | `49ff9838` | 41 entries, none of the four Ghost hashes matched | `CLIENT_PROVING_KEY_SET` with `runtime_missing` |

A [fresh v2 metadata check](evidence/2026-12-19-readiness.json) after the web rollout
matched all 41 static default digests. The same four Ghost files were absent.
The optional runtime table was unpublished. The full metadata check failed.
At finalized slots 483,370,715 and 483,370,713 the deployed pool still contained
all four expected Ghost digests. A missing catalog entry does not rule out a
separate custom service. That metadata check made no proof requests.

The SDK runtime set concerns default confidential signer and merge shapes.
An omitted custom runtime entry alone does not determine routing. The
0.10 response is a separate integration issue from the local gnark warning.
Request the supported v2 route and deployment from Helius. Never substitute
the plaintext catalog for an authenticated runtime set.

Use [the GET-only observer](../ops/settlement/attest.mjs) from a trusted copy
of each linked PrivacyCash checkout with its locked dependencies installed.
Set `OBSERVER` to the absolute script path. This check limits requests to the
signed policy, attestation and encrypted catalog. It omits response bodies.

```bash
npm ci --ignore-scripts --no-audit --no-fund
node --input-type=module < "$OBSERVER"
```

Exit 0 means the observation completed, 2 means the SDK declined a runtime
set and 1 means an incomplete check. None of these results demonstrates
custom proof delivery.

## Local comparison on 19 December

A [repeat attested check](evidence/2026-12-19-hosted-catalogs.json) returned
the same two catalog results. The [local proof comparison](GNARK.md#fresh-proofs-under-both-pinned-readers)
passed seven fresh proofs and six cross-version verifications with the
four exact key files. That local comparison sent no witness or proof to a provider.

## Hosted support and the local build

The [Rust provider limitations](https://github.com/helius-labs/privacy-rings/blob/774de6e106b0b38bd8decdc22ebe7afcf2f1bd25/docs/prover-server.md#L507-L510) exclude the two ring families used by Ghost. The [served key list](https://github.com/helius-labs/privacy-rings/blob/774de6e106b0b38bd8decdc22ebe7afcf2f1bd25/prover/prover-server/src/proving/keys.rs#L21-L25) differs from the download catalog.
The [CLI release](https://github.com/helius-labs/privacy-rings/releases/tag/cli-v0.10.0) pins the matching local binary. That identifies the rehearsal tool. The [gnark comparison](GNARK.md) still needs confirmation of the supported reader. The [core ceremony report](https://github.com/helius-labs/spr-ceremony/blob/ee3c1deed92f29cb50f68b302305e7aca3201abd/docs/evidence/gnark-crypto-v022/report.json) covers a different set of circuits.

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

## Automated comparison

The [settlement workflow](../.github/workflows/settlement-readiness.yml) now runs
both clients and the finalized chain observer together. The same read-only
check runs from a verified checkout with Python 3.10+, Node 24 and npm.

```bash
python3 -I -B tools/observe_routes.py
```

The check installs the two locked dependency sets in temporary directories
with lifecycle scripts disabled. The launchpad lock supplies v2. A pinned delta
reconstructs the older v1 lock byte for byte. The observer applies the
[offline SDK update](../launchpad/docs/sdk-upgrade.md) to v2. Each client verifies its own signed policy.
Only the aggregate observations leave the temporary directory. Exit 0 means
fresh observations were collected. A missing list, an HTTP failure on the
optional health read or a catalog match cannot establish proof delivery.
Exit 1 means the comparison could not be completed.

The readers job also exercises the pinned local HTTP prover with
`check.sh KEY_DIR --loopback`. It regenerates the synthetic fixtures, checks
the request encoding against the binary witnesses and runs the server and
client in a network namespace with only loopback. The verifier checks each
response against its intended statement and rejects the alternate statement.
The local test requires the six public assets in the layout from
`tools/restore_spr.py`. The loopback job sends no witness to the public relay.
