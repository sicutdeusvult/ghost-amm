# Verify four synthetic SPR proof responses

**23 December 2026.** [The pool upgrade](SPP_V11.md) replaced all four
Ghost keys. The current v2 catalog matched one. The ring remains inactive.
The earlier results below apply to the historical releases.

The [20 December hosted test](HOSTED_ROUTES.md) includes four replayable
v1 responses and the encrypted v2 refusal results. The steps below describe
the offline verifier used for those responses.

Use this check when a provider or reviewer returns synthetic results for
Ghost AMM. It answers whether each proof verifies against the expected
public inputs and the verifier in the exact pinned key. It cannot tell
where or when a proof was made. Anyone with the public fixtures can make
a valid set locally. Keep settlement blocked.

## Reproduce the local control

Run from the repository root on Linux with Go 1.27.3, Python 3.10+ and
Git. Set `SPR_DIR` to the directory containing the archived public SPR
`keys` directory. No wallet, market witness or service credentials are used.

```bash
python3 -I -B tools/test_verify_hosted_proofs.py
bash ops/settlement/interop/proofs/check.sh "$SPR_DIR/keys"
```

The [build script](../ops/settlement/interop/proofs/check.sh) fetches
pinned public Helius sources and Go dependencies. The fixture generator
and proof verifier run locally. Neither contacts a prover or sends a
transaction. The normal run preserves the [cross-version report](evidence/gnark-proofs-2026-12-19.json)
on stdout. It reads back four of those same proofs using Helius's JSON
codec and emits a separate `local_control` receipt on stderr. These are
four additional verification checks, with no additional proofs generated.

## Request the matching fixtures

The reviewer and supplier should use the same revision of this repository.
The [fixture generator](../ops/settlement/interop/proofs/fixture_test.go.in)
runs inside the Helius shared test package at
[`c16997e`](https://github.com/helius-labs/privacy-rings/tree/c16997e04f804cc7fe09e69529b062788cd89dcc/prover/server).
Use index 0 for each shape. Index 1 is the alternate statement that must
fail verification. Generate both in the original sequence with
`TestGhostSyntheticInputs`. The [Go checker](../ops/settlement/interop/proofs/main.go)
pins the SHA-256 of every synthetic witness and key. The
[driver](../tools/verify_hosted_proofs.py) also checks the SHA-256 of
the binary public witness for each shape.

Ask the supplier to return only the four JSON results below from a
test environment. Keep provenance records separate. Never send live
witnesses or credentials.

| File | Expected shape |
| --- | --- |
| `transfer_ring_1_2.key.json` | Owner-signed 1 to 2 |
| `transfer_ring_2_4.key.json` | Owner-signed 2 to 4 |
| `transfer_ring_3_4.key.json` | Owner-signed 3 to 4 |
| `transfer_eddsa_ring_1_2.key.json` | Anonymous 1 to 2 |

Each file holds one Helius `common.Proof` object or a `proof` wrapper
with optional integer `proofDurationMs`. The inner object requires
`ar`, `bs`, `krs` and the lowercase hex `provingKeySha256`. Only the
anonymous shape also requires `proofCommitment` and `proofCommitmentPok`.
A coordinate is `0x` followed by 64 lowercase hex digits. Each point has
two coordinates and `bs` contains two coordinate pairs. Extra fields,
duplicate keys, symbolic links and files over 8192 bytes are rejected.

## Verify supplied results

Set `RESPONSES` to a separate directory containing exactly those four
files. Run the wrapper from the trusted checkout. It builds its own
verifier in a private temporary directory and never runs supplied code.

```bash
bash ops/settlement/interop/proofs/check.sh "$SPR_DIR/keys" --responses "$RESPONSES"
```

This mode generates the two synthetic inputs per shape locally and
performs verification only. The driver requires all four positive
checks, all four alternate statement rejections and the three known
[gnark version warnings](GNARK.md). Exit zero emits a `supplied` report
with hashes of canonical proof objects, public statements and keys.
Timing and JSON whitespace are excluded. Compare these hashes with the
supplier's separate records. A failing run produces no success report.

A passing set can be replayed. It provides no evidence of route identity,
freshness, enclave attestation, governance approval or acceptance on a
validator. Review the [hosted route observations](HOSTED_ROUTES.md),
obtain the provider's supported build and route mapping, and independently
confirm the responses came from that environment before assessing
production compatibility. Every report retains `release: BLOCKED`.
