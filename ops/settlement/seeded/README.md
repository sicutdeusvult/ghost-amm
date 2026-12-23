# Public settlement rehearsal

Run [Isolated settlement rehearsal](../../../.github/workflows/settlement-rehearsal.yml)
in GitHub Actions on a trusted commit. No inputs or operator account are
required. The two jobs run independently. The [storage job](../../../deployments/settlement/host/drill/README.md)
boots an offline guest twice and checks persistence on simulated hardware.
The settlement job runs a local Agave validator and the synthetic worker.
Both jobs discard their private working directories.

## What the settlement job checks

1. Fetch the pinned public validator, pool and program images, proof tools,
   dependencies and source packages. Verify the review manifest and use
   read-only registry archives for compilation. The original deployed
   Ghost image is checked as an input and replaced in the temporary runtime
   before executing the fixture or launching the validator.
2. Build the public V68A application with its original test identity
   `[84; 32]` and test verifier files. Rebuild the market and refund projects
   using the public deterministic test setup. Match the test SBF, embedded
   verifiers and each project's verifier against fixed digests. Never use
   these keys, the test platform wallet or the program outside this test.
3. Stage the synthetic worker, ECHO creation, market and funding instructions
   from the same test identity. Only disposable copies are edited. The
   validator checks its fresh local genesis and loaded images. The worker,
   local prover and ledger run together in a namespace with loopback only.
4. Execute the ECHO launch, opening, buy and sell, two claims, two withdrawals
   and expired-deposit refund. Confirm all 25 transactions at finality.
   Three expected failures cover unauthorized activation, repeated funding
   and a second deposit from the empty account. Check duplicate claim
   handling separately. Recover the interrupted sell using its original
   signature and require zero replacement submissions during restart.
5. Check every receipt against the expected order, result and fee data.
   Compare the typed summary with all 23 [V70 reference fields](../v70_result.py),
   including the known [gnark warning](../../../docs/GNARK.md). The last
   `SEED_TEST` line in a passing log contains the summary and each step's
   name, result code, compute units and transaction fee in lamports. The
   workflow does not upload project files, transactions, proofs or wallets.

## Scope of the evidence

The [0944461 report](../../../docs/evidence/worker-0944461-v70.json)
describes the original operator rehearsal. This job uses different program,
platform, market, circuit keys and worker binaries. Matching economic results
support functional comparison only. The operator's [original V70 projects
and public values](../../../docs/RELEASE_INPUTS.md) are still required for
the [operator rehearsal](../CANDIDATE.md). The supervised mainnet service,
split signer and hosted Helius route have [separate checks](../runtime/README.md).
The public test cannot approve a release, qualify a real host or activate
the ring. The result always includes `release=BLOCKED`.

## Shielded pool v1.1

The default run preserves the December 20 comparison against the archived
v1.0.1 pool. Use a fresh job for the v1.1 pool and its rotated keys. The
[pinned Helius checkout](../../../docs/SPP_V11.md) must be at `upstream/`.
Use the same build and runner prerequisites as the historical job. Prepare
the current pool and local prover instead of the archived SPR assets.

```bash
profile=mainnet-484623741
bash tools/proof-review/prepare-echo.sh "$RUNNER_TEMP/echo-public" --pool-profile "$profile"
python3 -IB tools/local-spp/prepare.py --fetch --upstream "$PWD/upstream" "$RUNNER_TEMP/spr"
python3 -IB -u ops/settlement/seeded/run.py compile --pool-profile "$profile"
python3 -IB -u ops/settlement/seeded/run.py run --pool-profile "$profile"
```

The current build uses a separate worker directory and the local proving
adapter. It loads the v1.1 pool image and a five-file bundle containing the
prover and the four public keys. The sandbox exposes only loopback. The
launcher requires the exact four named routes and rejects a gnark version
mismatch. The worker and fixture share this prover. The original validator
test program, seeded market and refund projects, fee accounting, negative
checks and lost-confirmation recovery are unchanged.

The v1.1 result adds the pool profile and image digest. Its 22 economic,
execution and release fields must match the historical comparison. The
remaining field, `gnark_version_warning`, must be false on v1.1 and true
on the historical profile. A passing run establishes synthetic settlement
against the selected pool. It makes no claim about hosted proof delivery,
governance or release approval.
