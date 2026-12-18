# GHOST on three isolated Agave ledgers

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

## Remaining release work

Run the [offline inventory](RELEASE_INPUTS.md) against the original operator release inputs. Verify the complete setup and public platform identity independently. Complete opening, buy and sell fills, graduation, both fee claims, expiry, full refunds, interrupted delivery, service restart and withdrawal on one continuous validator history with the proposed service and both proof systems. Verify the actual prover and indexer endpoints. Keep [admission closed](AUDIT_SCOPE.md#release-decision) until the external review, operational controls and governance decision are in place.
