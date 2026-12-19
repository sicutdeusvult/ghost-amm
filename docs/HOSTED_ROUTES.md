# Checking the hosted prover before any proof request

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

## Reproduce an observation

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
