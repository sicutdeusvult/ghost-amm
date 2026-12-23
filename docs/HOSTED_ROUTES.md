# Helius hosted proof delivery

**23 December 2026.** [The pool upgrade](SPP_V11.md) replaced all four
Ghost keys. The current v2 catalog matched one. The ring remains inactive.
The earlier results below apply to the historical releases.

**20 December 2026. All four Ghost routes worked on v1. The v2 prover explicitly
declined all four.** The [operator report](evidence/2026-12-20-helius.json)
records one encrypted request per route on each wire through the existing
[PrivacyCash relay](https://privacycash.fun/ghost-amm). Production uses
`@heliuslabs/spr` 0.9.0-alpha. Keep the 0.10.0-alpha upgrade separate.

| POST path below `/api/helius/v1/spr` | SDK 0.9 · v1 | SDK 0.10 · v2 |
| --- | --- | --- |
| `/prove/transfer_ring_1_2` | 200 · verified | 404 · `proving_key_not_served` |
| `/prove/transfer_ring_2_4` | 200 · verified | 404 · `proving_key_not_served` |
| `/prove/transfer_ring_3_4` | 200 · verified | 404 · `proving_key_not_served` |
| `/prove/transfer_eddsa_ring_1_2` | 200 · verified | 404 · `proving_key_not_served` |

Both sessions verified the signed mainnet policy and a fresh AWS Nitro
challenge. The SDK authenticated and decrypted each response, including
the four v2 refusals. Each request had a separate permit bound to its route
and ciphertext. The path prefix stays the same on both wires. The signed
policy determines which wire the SDK uses.

The [local verifier](HOSTED_PROOFS.md) checked all four v1 responses against
the pinned public inputs and proving key files. All four proofs failed on
their alternate statements as expected. The three known [reader warnings](GNARK.md)
persist. Two finalized RPC reads confirmed the program and four embedded
key digests for `mainnet-482586541` at slots 483722525 and 483722523.
Ring activation remained pending. The test used synthetic notes only.
It sent no wallet data or transactions and made no change to admission.

## Rust client through the live relay

On 20 December at 10:58 UTC, a [single hosted run](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50616058525/job/156183016138)
checked the [staged Rust transport](../ops/settlement/prover/README.md)
at commit [f3e9f6a](https://github.com/sicutdeusvult/ghost-amm/tree/f3e9f6adbe5da9ff4c0441605a4d6621c14f489e).
The [four results](evidence/2026-12-20-rust-v1.json) match the relay's
four HTTP 200 permits and four HTTP 200 uploads. Each fresh session checked
the signed policy, attestation and catalog. The SDK accepted each proof
for the expected input and rejected it for an altered input.

| Synthetic route | Total time including session setup |
| --- | ---: |
| `/prove/transfer_ring_1_2` | 1408 ms |
| `/prove/transfer_ring_2_4` | 1448 ms |
| `/prove/transfer_ring_3_4` | 1054 ms |
| `/prove/transfer_eddsa_ring_1_2` | 1939 ms |

Earlier Rust uploads were refused at admission. The relay had observed
different internal addresses across requests even from a single runner.
The site was redeployed with its documented `CLIENT_IP_HEADER=cf-connecting-ip`
setting. The client then saw a stable public address. The same one-time
ticket, IP, route and request digest checks stayed in force. A deployment
check can compare several `/api/ip` replies with the caller's known
egress address without storing the addresses or requesting a proof.

This run used the public test ring field 90. Its SDK digests cover the
uncompressed proof components and differ from the earlier canonical JSON
hashes. It exercised no operator signer, funded transaction or production
market. The timings are single samples on a hosted runner. They cannot
establish the full settlement deadline under load. V2 was unchanged.

## Replay the four v1 results

With the [public SPR files](SPR_RESTORE.md), Go 1.27.3, Python 3.10+ and Git,
run from the repository root. This builds pinned upstream code and reruns the
proof checks without contacting a hosted prover.

```bash
bash ops/settlement/interop/proofs/check.sh "$SPR_DIR/keys" \
  --responses docs/evidence/2026-12-20-helius-v1
```

[CI](../.github/workflows/settlement-readiness.yml) compares the full receipt,
including the canonical proof hashes, with the recorded result. The public
[proofs](evidence/2026-12-20-helius-v1) prove the synthetic statements. The
operator's original session provides the delivery observation. Replaying a
saved proof alone cannot authenticate its origin or date. The offline receipt
therefore keeps `provenance_verified` and `hosted_compatibility_verified` false.

## Repeat the live probe only when needed

Each live run can spend [Helius credits](https://www.helius.dev/docs/billing/credits#solana-privacy-rings-api-credits).
The [driver](../tools/prove_routes.py) installs one locked SDK with Node 24
and npm. The [collector](../ops/settlement/interop/proofs/hosted.mjs) accepts
only the four exact generated request hashes and the previously recorded
enclave image for that SDK. It requires the SDK key pins to match the pool.
A missing catalog entry allows a synthetic route check. A conflicting key
or image stops the run before dispatch.

```bash
bash ops/settlement/interop/proofs/check.sh "$SPR_DIR/keys" --hosted-v1
```

Use `--hosted-v2` to test the upgrade separately. The command never switches
wires or retries a dispatch. Exit 0 requires all four encrypted responses,
four positive proof checks and four rejected alternatives. Exit 2 records
incomplete delivery. Exit 1 indicates an incomplete check or verification
failure. Check for prior dispatches before repeating a failed run.
Routine CI and the metadata observer never submit proof jobs. The one-time Rust run used a separate opt-in workflow.

The result applies to this relay, image, pool and test set at observation
time. It does not certify future availability, identify the provider's
reader build or authorize trading. Helius must serve the four keys on v2
before the same check can pass there.

## Earlier metadata checks

On 19 December 2026 [both installed SDK versions](evidence/2026-12-19-hosted-routes.json) verified AWS Nitro attestation
through the PrivacyCash relay. Each requested encrypted health information
before and after its two encrypted catalog reads. All four health requests
received HTTP 404. The gateway did not supply a served circuit list.

| SDK | Wire | Catalog entries | Ghost digests and sizes matched | Runtime | Health before and after |
| --- | --- | ---: | ---: | --- | --- |
| 0.9.0-alpha | v1 | 136 | 4 of 4 | Default set loaded | 404, 404 |
| 0.10.0-alpha | v2 | 41 | 0 of 4 | runtime_missing | 404, 404 |

The paired [chain observer](../ops/settlement/observer.py) checked the pinned
programs and all four key hashes at finalized slots 483499577 and 483499576.
Both providers reported activation pending. Both comparisons returned
exit 2. No witness, proof job, wallet or transaction was submitted.

### Reproduce a metadata observation

Use Python 3.10+ on Linux and Node 24. In a separate trusted SDK checkout,
install the locked dependencies with `npm ci --ignore-scripts --no-audit --no-fund`.
The [provider review](PROVIDER_REVIEW.md) identifies the two SDK revisions.
Set `SDK` to an absolute path to one such checkout. Run this from the
Ghost AMM root for each version, using a fresh directory each time.

```bash
set -eu
umask 077
root=$PWD
out=$(mktemp -d)
(cd "$SDK" && node --input-type=module < "$root/ops/settlement/hosted.mjs") > "$out/sample.json"
python3 -I -B ops/settlement/observer.py > "$out/chain.json"
python3 -I -B tools/hosted_routes.py --sample "$out/sample.json" --chain "$out/chain.json"
```

[The SDK observer](../ops/settlement/hosted.mjs) accepts only a fixed
sequence of GETs to the public relay. It uses one attestation, refuses a
change of session and omits the returned download URLs. The SDK decrypts
and validates the responses. Health may be private, missing or unsupported.
An empty SDK `circuits` list leaves the routes unknown. A provider returning
only a Go `keys` field should supply its own deployment evidence for the
[separate offline comparison](PROVIDER_REVIEW.md#check-the-advertised-keys-offline).
The runtime API covers only default signer and merge shapes.

[The offline checker](../tools/hosted_routes.py) compares a single session
against the [previously observed image](evidence/2026-12-19-hosted-catalogs.json)
for that SDK. It requires a recent dual-provider report, consistent circuit
names in both health responses, all four catalog hashes and sizes, and the
default runtime. It discards observations older than 120 seconds and flags
an image change for review. Keep clocks synchronized and use the exact
unmodified outputs. Saved JSON is an operator report and can be altered.
Reviewers should rerun both observers themselves.

- Exit 0 means these metadata checks agree. The ring may still be pending.
- Exit 1 means evidence was incomplete, malformed or inconsistent.
- Exit 2 means at least one check failed. Review each route separately.

The comparison cannot establish endpoint availability for a proof request,
reader support, custom runtime verifier identity or actual proof acceptance.
For a separate deployment, obtain the public route mapping and approved
prover image and reader version from Helius. Confirm which endpoint serves
each exact file. Verify one synthetic proof per shape on the intended
verified pool build in isolation before production review. The checker has
no release switch. Every result keeps settlement blocked.

For four returned synthetic results, follow the [proof response
verification guide](HOSTED_PROOFS.md). Keep the provider's route,
build and provenance evidence separate from the local verifier output.

Run the offline regression tests with
`python3 -I -B tools/test_hosted_routes.py`.
