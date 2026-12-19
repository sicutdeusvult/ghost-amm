# Diagnosing the SPR gnark warning

The warning occurs while the Helius prover loads transfer keys. The V70 market
and refund projects use Xark. Rebuilding those projects cannot change the
version recorded by a serialized SPR constraint system.

The gnark [serialization check](https://github.com/Consensys-Incorporated/gnark/blob/v0.16.4/constraint/core.go#L179-L195)
compares the executable version with the one in each object. Its
[stability policy](https://github.com/Consensys-Incorporated/gnark/blob/v0.16.4/README.md)
does not promise that serialized formats work across releases.

**19 December 2026.** [The isolated per-key check](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50460767055/job/155699587779)
read the named fields directly from three warnings. Each said
`binary=0.16.4` and `object=0.16.3`. All three matched the file markers.
The pinned anonymous key loaded without a warning. The compatibility
decision remains open.

The [attested provider checks](PROVIDER_REVIEW.md) address a different
question. The SDK 0.9 encrypted catalog matched all four files, while
SDK 0.10 reported a missing runtime set. Neither observation establishes
which reader serves each custom shape. Keep the local warning visible
until the provider confirms a supported build and fresh proofs verify.

## Reproduce the check

From the repository root on Linux, use the directory containing the six
archived public SPR files. This example uses the CI staging directory.

```bash
python3 -I -B tools/proof-review/gnark_tests.py
python3 -I -B tools/prover_smoke.py --search "$RUNNER_TEMP/spr"
python3 -I -B tools/proof-review/gnark.py --search "$RUNNER_TEMP/spr"
```

The smoke test checks all four advertised hashes and readiness together.
The diagnostic repeats the inventory check inside a network namespace with
only loopback. It starts the pinned prover four times, serving and preloading
one key at a time. Each process must report one loaded key, health and
readiness. Raw logs stay in the disposable sandbox. This step uses no wallet,
V70 projects or network service.

## Interpreting a run

- `gnark_binary` comes from the executable's Go dependency metadata or
  the explicit `binary` field of the runtime warnings. Conflicting versions
  or missing labels in a warning leave this unresolved.
- `mismatch` records the actual warning for that process. `warning_versions`
  and `key_version_markers` are numeric strings found in the warning and
  authenticated key bytes. A marker alone cannot establish compatibility.
- `markers_explain_warnings` requires one marker per key and agreement between
  every comparison and its observed warning. An ambiguous marker or missing
  binary version leaves this false.
- Exit zero means the diagnostic completed. The release verdict always stays
  `BLOCKED`. The synthetic fixture in `gnark_tests.py` is separate from results
  with the real artifacts.

## Evidence from the pinned prover

[The first isolated run](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50459864637/job/155696740418)
started each key separately after checking all four together. All four
individual loads reached readiness. The three owner-signed shapes each
emitted one mismatch warning. The anonymous key emitted none.

| Pinned SPR file | Version marker | Mismatch warnings | Rehearsal use |
| --- | --- | --- | --- |
| `transfer_ring_1_2.key` | 0.16.3 | 1 | Refund |
| `transfer_ring_2_4.key` | 0.16.3 | 1 | Opening and fee claims |
| `transfer_ring_3_4.key` | 0.16.3 | 1 | Buy and sell fills |
| `transfer_eddsa_ring_1_2.key` | 0.16.4 | 0 | Anonymous sell order and SOL exits |

The [pre-rotation lockfile](https://github.com/helius-labs/privacy-rings/blob/6e56ac1b6986b5296bbaf492e73b6afab88384a0/prover/server/prover/provingkeys/proving-keys.lock)
matches all four SHA-256 values in [the inventory](../tools/settlement_inputs.py).
The updated EdDSA file has a different hash and corresponding verifier.
Replacing that one file would leave all three warnings in place.

## Upstream history

The table compares the four SHA-256 values in `tools/settlement_inputs.py` with the
Helius lockfiles below. The module versions describe the prover source at
each revision. They do not establish which binary originally wrote each file.

| Helius revision | gnark in go.mod | transfer_ring 1→2, 2→4, 3→4 | transfer_eddsa_ring 1→2 |
| --- | --- | --- | --- |
| [bbdecee](https://github.com/helius-labs/privacy-rings/blob/bbdecee0161cc02057ab7840d68127709082f79a/prover/server/prover/provingkeys/proving-keys.lock) | [0.16.3](https://github.com/helius-labs/privacy-rings/blob/bbdecee0161cc02057ab7840d68127709082f79a/prover/server/go.mod) | All match | Absent |
| [26482c9](https://github.com/helius-labs/privacy-rings/blob/26482c9a2ef1c82382bbc28bab4fc8cf2f194018/prover/server/prover/provingkeys/proving-keys.lock) | [0.16.4](https://github.com/helius-labs/privacy-rings/pull/434) | All match | Matches |
| [c16997e](https://github.com/helius-labs/privacy-rings/blob/c16997e04f804cc7fe09e69529b062788cd89dcc/prover/server/prover/provingkeys/proving-keys.lock) | [0.16.4](https://github.com/helius-labs/privacy-rings/blob/c16997e04f804cc7fe09e69529b062788cd89dcc/prover/server/go.mod) | All match | Matches |
| [774de6e](https://github.com/helius-labs/privacy-rings/blob/774de6e106b0b38bd8decdc22ebe7afcf2f1bd25/prover/server/prover/provingkeys/proving-keys.lock) | [0.16.4](https://github.com/helius-labs/privacy-rings/blob/774de6e106b0b38bd8decdc22ebe7afcf2f1bd25/prover/server/go.mod) | All match | Rotated |

[Helius PR 522](https://github.com/helius-labs/privacy-rings/pull/522) changed
the EdDSA constraints and rotated their proving and verifying keys. The
[41-core-key compatibility report](https://github.com/helius-labs/spr-ceremony/blob/ee3c1deed92f29cb50f68b302305e7aca3201abd/docs/evidence/gnark-crypto-v022/report.json)
covers a gnark-crypto update. The [ceremony catalog](https://github.com/helius-labs/spr-ceremony/blob/ee3c1deed92f29cb50f68b302305e7aca3201abd/catalog.go)
places both ring families on a separate track.

## What the V70 worker run adds

The [19 December operator summary](evidence/worker-77e5878.json) reports
`gnark_version_warning: true` alongside a completed local market.
The [same build's public job](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50461055860/job/155700505233)
reproduced the three version pairs above. The operator summary itself has
only a single warning flag. The [worker run](WORKER_REHEARSAL.md) exercised
all four transfer shapes against the [pinned pool image](POOL_RELEASE.md).
This establishes a working synthetic example for those inputs. It does
not certify general compatibility or a hosted endpoint.

For a production compatibility decision, request the supported prover
build and the four SHA-256 values for pool profile `mainnet-482586541`.
Ask specifically whether that build supports the three 0.16.3 objects
with the 0.16.4 reader, and which anonymous verifier the service targets.
Compare the reply against the [pinned inventory](../tools/settlement_inputs.py),
the [pool setup records](../tools/check_pool_release.py) and the prover's
advertised hashes. Recheck the pool deployment first if the profile changes.

## Production decision

Keep the historical pins for reproducing the deployed image. Do not mix in
a rotated key, downgrade the prover or edit serialized version fields.
Obtain a supported prover and all four matching key hashes from Helius for
the intended shielded-pool image. Confirm the corresponding verifier
identities, repeat the isolated check and run fresh proofs for each shape
against that exact image. A clean preload alone cannot verify settlement.

## Cross-version serialization results, 19 December 2026

[Reproduce the check](../ops/settlement/interop/run.sh) · [Component digests](evidence/gnark-readers-2026-12-19.json)

All four pinned files decoded with the current reader. Each of the three older
files also decoded with its original library pair. Seven reads produced 21
matching component lengths and SHA-256 values after re-encoding. Counts of
variables and constraints matched across both readers. Three version warnings
were present. The test stops if the expected warnings disappear or change.

| File | Version in file | Constraints | Readers tested |
| --- | --- | ---: | --- |
| transfer_ring_1_2 | 0.16.3 | 30,989 | 0.16.3 and 0.16.4 |
| transfer_ring_2_4 | 0.16.3 | 57,684 | 0.16.3 and 0.16.4 |
| transfer_ring_3_4 | 0.16.3 | 80,105 | 0.16.3 and 0.16.4 |
| transfer_eddsa_ring_1_2 | 0.16.4 | 82,661 | 0.16.4 |

The [reader](../ops/settlement/interop/reader.go) uses the standard checked
library decoders for the proving key, verification key and constraint system.
It checks the pinned SHA-256 and length before decoding, rejects trailing data
and writes each component only into a hash. The [comparison](../ops/settlement/interop/compare.py)
checks those digests independently against the corresponding source slices.
No file is converted, no key header changes and no alternate prover is installed.

With Go 1.27.3 and the [pinned public files](SPR_RESTORE.md) restored outside
this checkout, run from the repository root in Bash.

```bash
set -euo pipefail
python3 -I -B ops/settlement/interop/test_compare.py
bash ops/settlement/interop/run.sh "$SPR_DIR/keys" |
  diff -u docs/evidence/gnark-readers-2026-12-19.json -
```

The build fetches the hash-pinned Go module locks from bbdecee and c16997e
above. The readers use gnark-crypto 0.21.0 and 0.22.0 respectively. A
matching serialization result is limited to these four exact files. It
establishes neither proof generation on the hosted route nor provider
support. Retain the warning and require independent verification of fresh
proofs and the production image before accepting orders.

## Fresh proofs under both pinned readers

The [19 December 2026 run](evidence/gnark-proofs-2026-12-19.json) used
the actual four public key files from the pool profile and synthetic
assignments from the upstream Helius test helpers. Each proof was verified
on its producing version. For every shared shape the other version also
decoded and verified the serialized proof.

| Shape | Producers | Local verifications | Other version | Alternate statements rejected |
| --- | --- | ---: | ---: | ---: |
| transfer_ring_1_2 | 0.16.3 and 0.16.4 | 2 | 2 | 4 |
| transfer_ring_2_4 | 0.16.3 and 0.16.4 | 2 | 2 | 4 |
| transfer_ring_3_4 | 0.16.3 and 0.16.4 | 2 | 2 | 4 |
| transfer_eddsa_ring_1_2 | 0.16.4 | 1 | 0 | 1 |

All seven proofs and six cross-version checks passed. Three serialization
warnings occurred on the newer reader. The test requires them to remain
visible. It never feeds the newer anonymous key to the older library.

Use the same restored public key directory and Go 1.27.3 as above. The
[script](../ops/settlement/interop/proofs/check.sh) fetches the two pinned
Helius source trees and Go dependencies. A separate process builds eight
synthetic inputs with deterministic test randomness. The prover processes
use ordinary randomness, read only the expected key and fixture digests
and exchange proofs in a temporary directory. Only the counts, key hashes
and library versions are published.

```bash
set -euo pipefail
python3 -I -B ops/settlement/interop/proofs/test_check.py
bash ops/settlement/interop/proofs/check.sh "$SPR_DIR/keys" |
  diff -u docs/evidence/gnark-proofs-2026-12-19.json -
```

This checks library interoperability for those files and statements.
It does not establish support by a hosted service, an attested deployment
or acceptance by the live pool. See the [provider checks](PROVIDER_REVIEW.md).
