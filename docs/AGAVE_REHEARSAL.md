# GHOST on isolated Agave ledgers

**23 December 2026.** [The pool upgrade](SPP_V11.md) replaced all four
Ghost keys. The current v2 catalog matched one. The ring remains inactive.
The [v1.1 run](https://github.com/sicutdeusvult/ghost-amm/actions/runs/51301006418)
finalized 69 synthetic transactions. Its [receipts](evidence/agave-51301006418.json)
cover 36 order, nine atomic, 13 creation and 11 rotation transactions. Of the 69,
46 succeeded and 23 failed as expected. Both stale-proof cases returned 7008.
Neither a market opening nor settlement ran on this profile.

The earlier results below apply to the historical releases.

**19 December 2026 · The V70 worker completed a synthetic market.**
The [operator summary](evidence/worker-77e5878.json) records 25 finalized transactions
on a separate local ledger. Three setup attempts failed as expected. The
[worker rehearsal](WORKER_REHEARSAL.md) covers graduation, two fills, recovery
after a confirmed buy, both fee claims, two partial SOL withdrawals and the
expired order refund. The market reached version 5. Production remains **BLOCKED**.

**19 December 2026 · The operator reported a successful synthetic round trip.**
The [round-trip build](https://github.com/sicutdeusvult/ghost-amm/tree/0cc445a020e601f069cd9827f2322c3715e36560/tools/proof-review)
finalized 22 transactions on one isolated Agave ledger. The opening and both fills
succeeded. The market reached version 3. The invalid opening and premature
refund rolled back. The valid refund landed at slot 242 in 1,238 bytes and used
251,562 compute units. The operator reported exit code 0 and the gnark version
warning. The release remains **BLOCKED**. These results come from the operator
summary. No private proof files, wallet data or local ledger are published.

**19 December 2026 · The operator reported a successful synthetic opening.**
Both deployed images matched on a fresh local validator. The [opening build](https://github.com/sicutdeusvult/ghost-amm/tree/58f3e81cf9b657315ebd3f539f9f3b6e3856fee1/tools/proof-review) finalized 15 transactions with 11 successes and four expected rejections. An empty proof rolled back at slot 101 with code 7435. The valid opening reached version 1 at slot 102 using 345,115 compute units. That run stopped before fills. The gnark version warning remains open. Release remains **BLOCKED**.

## Earlier public controls

**18 December 2026 · ECHO was created and funded locally. It did not open.** No market or transaction was submitted to mainnet. Production settlement and independent review remain outstanding.

[Run 50332272511](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50332272511) ran [commit 421319f](https://github.com/sicutdeusvult/ghost-amm/tree/421319f7e2cea67db03fdea09f4e06ef1471f268). The [receipt file](evidence/agave-50332272511.json) has SHA-256 `ff7f81cef7163732e467c6a9c2c68ddd3214efac6fe3f60f4e03587b4a17964e`. The [original ZIP](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50332272511/artifacts/17241324949) has SHA-256 `b8eef03931c0205541446767541b2a9791e5215f89585997c11b155c9709323c` and 30-day retention.

The [runner](../tools/svm/validator.py) used the deployed GHOST program and the [production pool snapshot](POOL_RELEASE.md) verified together at finalized mainnet slot 483,061,751. The pool changed since the historical V68A test. The on-chain ring was inactive. Each Agave 4.3.2 instance had a new genesis, synthetic accounts, a local governance key and the wallet fixtures published here. The runner compared both loaded executable images byte for byte to the checked downloads. It verified the local genesis hash, signed transaction bytes, program logs, charge, expected errors and finality. Signatures in these receipts belong only to the disposable ledgers.

| Ledger | Accepted | Expected rejections | Finalized | Network fees in test lamports |
| --- | ---: | ---: | ---: | ---: |
| Orders and recovery | 22 | 14 | 36 | 213,840 |
| Atomic deposit and order | 7 | 2 | 9 | 67,800 |
| ECHO creation and funding | 10 | 3 | 13 | 86,860 |
| Total | 39 | 19 | 58 | 368,500 |

## Findings

- **Orders.** A SOL deposit, buy order note, withdrawal of change, SPL deposit and sell order note matched five independently computed tree roots. The original short-lived message was expired and correctly rejected with 7005. Altered proofs failed with 7008. Duplicate spends failed with 7043. The local governance signer deactivated the ring after the buy. A withdrawal failed with 7059 and the protected accounts stayed unchanged. The withdrawal succeeded after local reactivation. This used synthetic governance only.
- **Atomicity.** The validator initially rejected a V1 message with an omitted loaded-account data budget. The runner now uses the SDK's explicit 64 MiB limit. With that budget a 2,273-byte deposit and duplicate order rolled back. The valid 1,427-byte deposit and order reached the expected three-leaf root in one transaction.
- **Creation.** The test issued one billion six-decimal ECHO tokens. A failed double debit restored the mint authority, creator balance and empty market account. Slot 76 on the creation ledger then created and funded ECHO in a single transaction. Its entire supply of 1,000,000,000,000,000 base units and one lamport entered pool custody. The market recorded the deployed platform owner hash and both deposit commitments. Its mint authority was revoked. A repeated deposit could not spend the now-empty account.
- **Separate Rust run.** The test host recognized the two encrypted creation notes, checked the state and root, evaluated the opening constraints and recovered the resulting model checkpoint. A wrong viewing key and a changed blinding could not recover a matching note. Rust verified the three client proofs. The pinned loopback prover also produced five valid SPR proofs covering an opening, two hypothetical fills and two alternative refunds. Each modified proof and modified public input failed. The pinned prover logged a gnark 0.16.4 / 0.16.3 object-version warning. These proofs were checked offline.

The three ledgers are independent. The orders ledger has no real opening reserves. The ECHO creation ledger ends at market version zero. It never traded. The offline fills start with assumed graduated reserves. An accepted opening needs a GHOST market proof alongside its SPR proof. The operations above do not demonstrate acceptance of GHOST application proofs or recovery of an expired order on the validator.

## Repeat the checks

Use a reviewed commit and the [isolated workflow](../.github/workflows/validator.yml) through GitHub Actions. It downloads the official [Agave 4.3.2 release](https://github.com/anza-xyz/agave/releases/tag/v4.3.2), verifies the archive, binary, Python dependencies and public program images, then starts the runner without external network access or operator credentials. The ephemeral host needs Linux with io_uring enabled and permission to create a network namespace. A host that cannot isolate the validator should stop. The runner uses a new ledger every time. Genesis identifiers, slots, signatures and file digests will vary.

For manual reproduction, follow the [pool setup](POOL_RELEASE.md) to populate `work`, `py`, `mainnet.so` and `pool-mainnet.so`. Check the official Linux x86-64 archive and extracted binary against the workflow pins. The following last command runs only as an unprivileged user inside a loopback-only network namespace on that host. Supply an absolute path for `VALIDATOR`.

```bash
sha256sum --check docs/review.sha256
"$py" -B tools/svm/test_validator.py
"$py" -B tools/svm/validator.py --validator "$VALIDATOR" \
  --ghost "$work/mainnet.so" --pool "$work/pool-mainnet.so" \
  --report "$work/receipts.json"
```

The [Agave order fixtures](../tools/svm/fixtures/agave) use fresh synthetic client proofs generated with a controlled client clock of Unix second 1,899,999,400 and a ten-minute pool lifetime. Their signed deadline is 1,900,000,000. The separate order terms expire at local slot 9,001. Neither validator time nor the production client's expiry logic was changed. Regenerate the test proofs and review the pins before the deadline. The [original fixtures](SVM_REHEARSAL.md) remain available for the VM and expiry test.

To check the creation instructions and the Rust handoff, install locked launchpad and Rust dependencies first. The [creation generator](../launchpad/ops/engine-creation-fixture.ts) verifies the two encrypted deposits and recomputes their commitments. The 0.9 and 0.10 alpha clients produced identical creation bytes. Follow [the loopback prover setup](SPR_RESTORE.md#run-a-loopback-check) before the final command.

```bash
set -eo pipefail
(cd launchpad && node --import tsx ops/engine-creation-fixture.ts) | cmp - tools/svm/fixtures/creation.json
python3 -B tools/svm/check_handoff.py --fixtures tools/svm/fixtures/agave
python3 -B tools/svm/check_handoff.py --fixtures tools/svm/fixtures/agave --pool-only
```

## Pending order recovery in the settlement worker

The [public worker test](../tools/proof-review/worker_control.py) runs on its
own disposable ledger in the isolated prover job. The job builds the actual
`ghost-service` binary with the deployed program ID. Its test identity and
platform address are synthetic. The job publishes the two test executables. Worker state stays in the disposable sandbox.

The [fixture](../tools/proof-review/worker_fixture.rs) encrypts the original
two creation notes to the new worker's viewing key and verifies the unchanged
commitments and root. The [process test](../tools/svm/worker_service.py) checks
registration, recovery of a 0.4 test SOL buy deposit after a lost confirmation,
repair of a partial record, a 0.1 test SOL buy deposit and a second restart.
The [public control](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50471535193/job/155733505083)
withheld a separate 0.2 test SOL deposit before forwarding and verified
absence after finalized blockhash expiry. The worker must reconstruct
one market, four leaves and two pending orders. Duplicate registration and
repeated status reads must leave the counts stable.

The worker lacks an application prover by design in this public test. Opening
must reach the unavailable tool, return no instruction and leave no witness file.
The operator round trip above exercises fills through a separate proof harness.
The [V70 worker rehearsal](WORKER_REHEARSAL.md) covers the completed operator run,
including a restart after a confirmed buy, graduation, both fee ledgers,
SOL exits and an expired order. A [second V70 run](INTERRUPTION.md) recovered
an interrupted sell without another submission. The [gnark report](GNARK.md)
tracks the three affected keys separately.

## Remaining release work

Run the [offline inventory](RELEASE_INPUTS.md) against the original operator release inputs. Verify the complete setup and public platform identity independently. Independently reproduce the worker run with the proposed release components. Also interrupt delivery after submission and before confirmation, reconcile the signature and verify that recovery cannot deliver a second payment. Verify the actual prover and indexer endpoints. Keep [admission closed](AUDIT_SCOPE.md#release-decision) until the external review, operational controls and governance decision are in place.

## ECHO on a single ledger

The operator reported a successful offline V70 run with 8 fresh market proofs,
3 fresh refund proofs, 13 new SPR proofs and 3 archived client proofs. Both
sets of synthetic statements matched. The verifier rejected 11 wrong keys
and 11 changed transaction hashes. These are separate examples, including
alternative histories. They do not form a trading ledger.

The [continuous rehearsal](../tools/proof-review/echo.py) creates a new ledger on every run. It generates a new opening and carries its reserve notes into the buy and sell.
Here the Rust service functions scan the two creation deposits, construct the
spend for **one** tree update with **two** leaves, recover the next reserve
checkpoint, and serialize a fresh SPR transfer. The GHOST proof must match the
pinned public statement and export the deployed verification key. The only
wallets used are synthetic test identities. The validator runs in a separate
private network with no mount of the source projects, prover or input witnesses.

The [validator client](../tools/svm/opening.py) compares the account order and
instruction bytes with the Rust host. The initial deposit root, state and
commitments must match the account on the new ledger. The first opening
attempt deliberately lacks the GHOST proof. Error 7435 must leave the tree,
spend records, market and custody unchanged. Public CI ends there, with 14
finalized receipts and market version zero. It has no V70 proving projects.

Both modes recover the outputs in Rust, check all six SPR proofs locally and
check the encoded instructions and account permissions before the opening.
Only the operator test can supply the four V70 application proofs. It must
also pass every on-ledger check below. These are **expected results**.

| Step | Check | Market version | Root index | Leaves |
| --- | --- | ---: | ---: | ---: |
| Open | Spend the two creation notes | 1 | 2 | 4 |
| Deposit | Add 400,000,000 synthetic lamports to custody | 1 | 3 | 5 |
| Buy | Recover 12,779,853,379,885 ECHO base units | 2 | 4 | 8 |
| Place sell | Spend the entire recovered ECHO note | 2 | 5 | 9 |
| Sell | Recover 376,359,999 shielded lamports | 3 | 6 | 12 |
| Place expiring buy | Spend those proceeds at an unfillable limit | 3 | 7 | 13 |
| Attempt early refund | Require error 7442 and unchanged state | 3 | 7 | 13 |
| Refund | Recover all 376,359,999 lamports from slot 241 onward | 3 | 8 | 14 |

Success requires 22 unique finalized receipts including five expected
rejections, 11 distinct spend records, two fills and one refund. The final
SOL reserve note holds 23,640,002 lamports including fees, one lamport of
curve rounding and one initial dust lamport. Public custody must stay
unchanged after the buy deposit. The refund returns a shielded note. This
test does not withdraw funds or run a long-lived settlement service.

### Operator invocation

Use a reviewed Linux checkout with LF line endings, an unprivileged user,
Python 3.10 or later on Linux x86-64, Bubblewrap, the pinned Agave binary
and the [same offline inputs as the fresh proof check](PROOF_CHECKS.md#generate-fresh-synthetic-proofs).
The first command below checks the review inventory. The preparation script
downloads three pinned Python wheels and reads public finalized program data.
It needs no operator files. Use a new directory outside the checkout.
The second script checks the hashes before loading the packages and uses only
private loopback for proving and ledger execution. Supply absolute paths.

```bash
set -euo pipefail
umask 077
sha256sum --quiet --check docs/review.sha256
work=$(mktemp -d "$HOME/echo-test.XXXXXXXX")
bash tools/proof-review/prepare-echo.sh "$work/public"
/usr/bin/python3 -I -B -u tools/proof-review/echo.py --assets "$work/public" \
  --v70 "$V70" --v62a "$V62A" --search "$SPR_SEARCH"
```

### Check validator startup on Linux or WSL

ECHO checks validator startup **before** compiling Rust, searching for SPR
keys or reading the V70 projects. The check starts a separate Agave process,
confirms its genesis, compares both loaded program images and waits for a slot
advance. It submits zero transactions. A full rehearsal continues automatically
only after this check succeeds. A new validator is started with a new ledger
when the proofs are ready.

To run just the startup check after the public preparation step, use the
following command. The V62A directory is a starting point for finding the
pinned Agave executable. This mode does not need V70, the prover or a wallet.

```bash
/usr/bin/python3 -I -B -u tools/proof-review/echo.py --startup-only \
  --assets "$work/public" --v62a "$V62A"
```

The previous operator run completed proof generation and stopped during
Agave startup. That run did not retain diagnostic details. As in the
successful V68A rehearsal, the validator now uses a fresh directory under
the Linux home for its database. Only this empty directory is mounted
writable from the host into the validator sandbox. The proof process keeps
its witnesses in a separate private memory filesystem. The first run's
failure does not establish that the ledger storage was the cause.

If Agave fails, the runner inspects a bounded portion of its console and
timestamped logs before cleanup. The report includes exit or signal numbers,
whether genesis was written, resource limits, numeric OS errors and fixed
labels for observed log text. These labels are diagnostic clues. An empty
list or signal 9 alone cannot identify the cause. Share only the JSON
summary and exit code. Keep logs, operator files and wallet material private.

The runner removes its private test workspace on exit. The public download
directory can be reused for a repeat of the same offline snapshot. If the
deployed bytes change, stop and review the new deployment. Keep the gnark
compatibility warning, independent review and governance decision open.

### Reuse the tested Linux ECHO executable

If the operator's Rust build times out, the isolated SPR workflow publishes
a single Linux x86-64 test executable for 30 days after its public control
succeeds. The job round-trips the executable through the ZIP reader, checks
the ECHO test is present in isolation and runs the public proof and rollback
controls. It checks the executable digest again before publishing it. The
artifact contains no operator inputs, proof files or ledger.

Using the artifact means trusting that specific GitHub Actions build for a
synthetic test. Review the run and its exact source revision. Download
`ghost-echo-linux-x86_64.zip` from that run without unpacking it. Use the
`ECHO_EXECUTABLE_SHA256` value printed by that successful job for the inner
file. The archive digest is separate. The runner requires both arguments,
checks the executable before use and stops on a mismatch. Use the job's
`ECHO_STATEMENTS_SHA256` to check the four concatenated public inputs
independently of the randomized proof bytes. The same pinned
local Agave, Xark, SPR, V70 and application checks still run.

```bash
/usr/bin/python3 -I -B -u tools/proof-review/echo.py --assets "$work/public" \
  --statements-sha256 "$ECHO_STATEMENTS_SHA256" \
  --harness-zip "$ARCHIVE" --harness-sha256 "$ECHO_EXECUTABLE_SHA256" \
  --v70 "$V70" --v62a "$V62A" --search "$SPR_SEARCH"
```

Omit both harness arguments to compile from the locked sources locally. Every
30 seconds the compiler monitor reports elapsed time, the last package Cargo
announced from the pinned lockfile, a metadata count and selected diagnostic
markers. The last package can differ from the active worker. The monitor
also reports the exit code on build failure or a timeout after 60 minutes.
It never prints the raw build log. A build timeout makes no statement about
the proofs or the validator's acceptance of an opening.
