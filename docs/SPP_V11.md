# Ghost AMM on shielded pool v1.1

**23 December 2026.** The launchpad and observer now recognize the deployed
pool. Four synthetic proofs passed locally. The hosted v2 catalog matched one
of the four required keys. The Ghost ring remains registered and inactive.
Funded launches, orders and settlement stay closed.

## What changed upstream

| Source checked | Impact on Ghost |
| --- | --- |
| [privacy-rings at f328bb4](https://github.com/helius-labs/privacy-rings/tree/f328bb498463527664f7bc6455f6d4f69dbdbf56) | [Key rotation](https://github.com/helius-labs/privacy-rings/pull/750), [SPP v1.1.0](https://github.com/helius-labs/privacy-rings/releases/tag/shielded-pool-v1.1.0) and [hosted EdDSA keys](https://github.com/helius-labs/privacy-rings/pull/752). The SDK's 136 entries agree with the new proving key lock. 93 digests changed, including all four Ghost keys. |
| [spr-ceremony at a8fe83b](https://github.com/helius-labs/spr-ceremony/tree/a8fe83b523762ec1c68f80954e4c49d39573fb80) | The [December ceremony](https://github.com/helius-labs/privacy-rings/blob/f328bb498463527664f7bc6455f6d4f69dbdbf56/docs/eddsa-rings-ceremony.md) covers the rotated pool circuits. Ghost's own market and refund setup still needs separate review. |
| [decryption-service at 342048a](https://github.com/helius-labs/decryption-service/tree/342048a9fb5b64e686b6e12f2750fe6dd289d9fd) | The optional service uses an older SPR peer dependency. Ghost does not use this service. No new viewing-key access was added. |
| [helius-sdk at 4163583](https://github.com/helius-labs/helius-sdk/tree/4163583530e913ed39f9063823bf50978cce12a2) | The general RPC SDK includes confirmation changes. The launchpad uses the separate SPR client and does not import this package. |

The [launchpad build](../launchpad/docs/sdk-upgrade.md) starts from
`@heliuslabs/spr@0.10.0-alpha`. The npm release and the updated source carry
the same version. The offline update checks the entire 263-file output against
a clean build of the commit above. It includes the current instruction rules
for ring signatures, input limits and program errors. The monitor validates
the deployed image, authority and ring state through two finalized RPC reads.

## Live comparison

The [public observations](evidence/2026-12-23-spp-v11.json) agree at slot
484,951,538. The Ghost program still matches its recorded build. The pool
changed at slot 484,623,741. Its 592,264 bytes have SHA-256
`a66756a1d13af2707d76ad017fec67b9ef2e3ee0f31be3d2485e8acaff2a7f3b`.
All four expected secure setup records are present.

| Required key | Local verification | Hosted v1 catalog | Hosted v2 catalog |
| --- | --- | --- | --- |
| `transfer_eddsa_ring_1_2.key` | Passed | Previous hash | Current hash and size |
| `transfer_ring_1_2.key` | Passed | Previous hash | Absent |
| `transfer_ring_2_4.key` | Passed | Previous hash | Absent |
| `transfer_ring_3_4.key` | Passed | Previous hash | Absent |

Both clients verified their signed policies and enclave attestations. The
v2 catalog had 91 entries. Its 41 default static pins matched the current
SDK. The runtime set was missing and both health reads returned 404.
The checks dispatched no hosted proof requests. The [December 20 hosted
proofs](evidence/2026-12-20-helius.json) used the previous keys. Their
verification remains reproducible for that pool only.

Ghost's [on-chain program](../deployments/mainnet/program/src/lib.rs) uses
the EdDSA circuit for user orders. Settlement and refunds require the ring
program's authority. The [provider's routing rules](https://github.com/helius-labs/privacy-rings/blob/f328bb498463527664f7bc6455f6d4f69dbdbf56/prover/prover-server/src/proving/keys.rs#L306-L313)
distinguish the three program-authorized circuits. Substituting an EdDSA
route would change who authorizes a transfer.

## Reproduce the checks

From the repository root, set `SPR` to a clean privacy-rings checkout at
`f328bb498463527664f7bc6455f6d4f69dbdbf56`. Set `KEYS` to the directory
containing the four files from the [upstream lock](https://github.com/helius-labs/privacy-rings/blob/f328bb498463527664f7bc6455f6d4f69dbdbf56/prover/server/prover/provingkeys/proving-keys.lock).
The [reference](../tools/spp-v11.json) records the source hashes. The local
proof replay needs Go 1.27.5 on Linux amd64 with the locked modules cached.
It checks every key and proof, rebuilds both test binaries and regenerates
the synthetic inputs offline. The [reproducible build](../tools/local-spp/README.md)
normalizes shared assembly paths so that the binary checks work in a new
Go module cache.

```bash
python3 -IB tools/test_spp_v11.py
python3 -IB tools/test_observe_routes.py
python3 -IB tools/test_replay_spp_v11.py
python3 -IB tools/replay_spp_v11.py --upstream "$SPR" --keys "$KEYS"
```

The [local report](evidence/2026-12-23-spp-v11-local.json) and
[public proof responses](evidence/2026-12-23-spp-v11-local/) cover four
valid statements and four rejected alternatives. The isolated v1.1 LiteSVM
run used [three new synthetic orders](../tools/svm/fixtures/v11/) and the
deployed programs. It accepted 44 transactions and observed 21 expected
rejections, including a proof from the previous pool. The original 41-case
suite remains a separate control against the archived v1.0.1 image.

For fresh network reads, use a temporary directory outside the checkout.
The second command checks the SDK manifest against both upstream locks and
the Ghost key records against the downloaded program. The last command
installs two isolated clients for public metadata reads only.

```bash
out=$(mktemp -d)
python3 -IB tools/check_pool_release.py --profile mainnet-484623741 --dump "$out/pool.so"
python3 -IB tools/check_spp_v11.py --upstream "$SPR" --pool "$out/pool.so"
python3 -IB tools/observe_routes.py
```

The [isolated Agave run](AGAVE_REHEARSAL.md) used the same deployed
images. All 69 transactions finalized across four ledgers. Both the atomic
and standalone paths rejected the pre-rotation proof with error 7008.

## Check the current Rust SDK

The [published spr-interface 0.11.0](https://crates.io/crates/spr-interface/0.11.0)
was built from [0c181cf](https://github.com/helius-labs/privacy-rings/tree/0c181cfdd7e68d794145617f692d5a5c2a874e9c)
on 16 December. That archive has SHA-256
`b60d7ec6c0f81d6b48a2cb39d9acee4bf259934f37d85d39a805598c2ccb443c`
and contains all four previous hashes. A version bump alone would keep
this mismatch. Test the pinned 22 December source separately.

```bash
RUSTUP_TOOLCHAIN=1.98.1 bash tools/rust-v11/check.sh "$SPR"
```

The [Rust replay](../tools/rust-v11/ghost_spp_v11.rs) uses the upstream
workspace lock. It checks each current response against its exact public
input, requires rejection of the altered input and rejects the previous proof
under the replacement key. Cargo may download dependencies during the build.
The test uses only public fixture files and runs without a prover.

## Remaining release work

The [Helius Custom Rings documentation](https://www.helius.dev/docs/privacy/integration/custom-ring)
describes an audit in progress with a January 2027 target. Ghost still
requires its own independent review and governance activation. The [self-hosted worker](../ops/settlement/local_spp/README.md)
has a separate build, an isolated prover and a signed schema 2 profile.
The original Rust worker and all schema 1 approvals remain bound to the
old pool. Review the new release and qualify storage, custody, recovery
and deployment before using it with funds. The [V70 replay](WORKER_REHEARSAL.md)
remains evidence for its original worker and pool.

The [upstream contribution](../contrib/helius/README.md) provides the missing
key packaging and local provider checks. Helius owns the production catalog
and deployment. Neither the local prover nor the proposed patches change it.
