# Restoring the local settlement environment

The [engine gate V68A](../gates/engine/ghost-atomic-cpi-v68a-ledger-by-names.sh) and the [launchpad gate V70](../gates/launchpad/ghost-launchpad-v70-a-launchpads-shape.sh) both require a previously tested V62A workspace. The public source alone cannot reproduce that workspace. V70 exercises the V62A engine. Run the proposed client with the V68A service separately before making any claim about their compatibility.

## Start with a read-only inventory

From the checkout on Linux x86-64, run the following commands. Python uses only the standard library. The second command reports missing dependencies even on a clean machine.

```bash
python3 -B tools/test_settlement_inputs.py
python3 -B tools/settlement_inputs.py
```

The [inventory](../tools/settlement_inputs.py) checks gate file hashes and enumerates expected versions, sibling folders and public checksums. By default it runs no external tools and opens no network connections. It reads no wallet or operator configuration. The report excludes local path values, file contents and provider responses.

| JSON field | Meaning |
| --- | --- |
| `expected` | Required versions and public digests from the versioned gates |
| `checks` | One Boolean per check. A missing input can prevent dependent checks from appearing. |
| `failed_or_unchecked` | Missing, unreadable, mismatched or unrequested inputs. A full candidate inventory without `--check-prover` leaves the prover entries unchecked. |
| `inventory_ok` | Every selected inventory check passed. The command exits 0 for this result and 2 for missing or unverified inputs. |
| `gates_executed`, `release` | Always `false` and `BLOCKED`. This utility cannot authorize trading. |

## Verify recovered SPR files independently

After [restoring the versioned public files](SPR_RESTORE.md), check the exact six file digests locally. Use the actual path to the restored folder.

```bash
python3 -B tools/settlement_inputs.py --spr-dir ../prover-010 --spr-only
```

This scope hashes `spp.so`, the Linux x64 CLI 0.10.0 `prover` (SHA-256 `4be11e2d877e5312bb64f298fb50eb69bb46b26059e8d523678338c0e10d11b2`) and four `keys/*.key` files. It runs offline unless you add `--check-prover`. Exit 0 in this scope says only that the selected SPR checks passed. Drop `--spr-only` to add these hashes to a candidate inventory. Recovering a byte-identical public pool executable still leaves prior gate outputs to recover.

## Recover the original prerequisites

1. Ask the original operator for a private restoration of the isolated workspace on the test host. The archived path list must still point to the exact 24 sibling directories in the original order under `$HOME/ghost-amm-atomic-cpi.*`. It starts with V45 FIX1, V46B1 and V46B2. Preserve `cargo/`, `home/`, the V62A folder and every earlier candidate. Keep private workspace material outside Git. Never send live wallet files, API credentials or secret setup data.
2. Recover the exact pool executable `spp.so` whose SHA-256 is `dc68dd2793403f3aa23102cfbaba580eb612def73c05685a7ef99787d08030a2`. The V45 FIX1 and V62A copies must agree. The public GHOST Markets pilot, mainnet GHOST AMM executable and shielded pool have different roles. Neither GHOST build can replace the pool.
3. Recover `tools/xark` 0.3.1 from the candidate. Compare its digest to V46C1 and V62A. Recover the exact Agave 4.3.2 validator recorded by V62A. Set up Rust 1.98.1 via rustup with the original build cache. For V70 also restore its Agave companion binaries, SBF platform tools v1.54, Node 22.13 or later, Chrome, launchpad checkout and public phase-1 file. Keep all ceremony and signing inputs with the operator.
4. Start only the trusted local shielded-pool prover at `127.0.0.1:3001`. Its four announced gnark SHA-256 values must match [the SDK 0.10.0 manifest](https://github.com/helius-labs/privacy-rings/blob/c16997e04f804cc7fe09e69529b062788cd89dcc/prover/server/prover/provingkeys/proving-keys.lock) and both gates. A different key rotation needs its own matching pool, verifier and test run.

| Prover artifact | Required SHA-256 |
| --- | --- |
| `transfer_eddsa_ring_1_2.key` | `be870f661af275e750811807628d07117a6ff353d6dd69695e16940bbea4f016` |
| `transfer_ring_1_2.key` | `22437f8f22194cb10bf8938a4c66c634d75f6d2abf4c8ed0b1f4c4e3ba9a09fe` |
| `transfer_ring_2_4.key` | `4695b1c2e454fd05c6a50f1deb35bb93df2951caa948a8ce187379d149892b21` |
| `transfer_ring_3_4.key` | `f24e44410cb5d321676da222f7c29d3d2f018f89ad8f94fc0ae4a678930574dd` |

## Check restored files

Use absolute paths to ordinary files and directories on a trusted, isolated test host. The checker refuses symlinks for candidate files. Set the three shell variables to the local paths before running.

```bash
python3 -B tools/settlement_inputs.py \
  --candidate "$V62A" --validator "$GHOST_TEST_VALIDATOR" --check-prover

python3 -B tools/settlement_inputs.py \
  --candidate "$V62A" --validator "$GHOST_TEST_VALIDATOR" --check-prover \
  --launchpad --ptau "$PTAU"
```

`--check-prover` makes only two fixed loopback GETs to `/health` and `/proving-keys`, with no redirects or environment proxy. Metadata cannot establish key possession or proof validity. The utility checks tool presence, recorded validator digest and version, selected binary and status hashes, path lineage, earlier manifest presence and V62A manifest size. It never executes a binary from the candidate, so the gates still need to enforce runtime versions and verify every seal. The optional phase-1 check uses BLAKE2b-512 for the public power-15 or power-16 file.

## Run the historical settlement test in isolation

The [Linux runner](../tools/v68a_local.py) keeps the pinned SPR prover alive while the unmodified V68A gate starts Agave in the same private network namespace. The earlier startup check stops its prover on exit. This run uses the historical pool, the revision 7 test program and intentionally seeded keys. It cannot certify the deployed program, production proofs, hosted relay support or ring activation.

Run as an ordinary user on Ubuntu with Bubblewrap. Use the original synthetic archive on the Linux filesystem. Keep unrelated files, wallets and credentials outside the candidate directories. Start from the root of the reviewed checkout. Use a directory that contains all six public SPR artifacts, even if they are in separate subdirectories. The optional `--helpers` argument points to a directory containing the reviewed `prover_smoke.py` when using an earlier checkout. The runner checks the helper, inventory, validator, engine gate and archived Xark hashes before use.

```bash
/usr/bin/python3 -I -B tools/v68a_local.py --candidate "$V62A" --search "$SPR_FILES"
```

The default 128 ticks per slot allow more time for local proofs. Use `--ticks 64` for standard timing. The runner looks for the recorded validator automatically. Supply its absolute path with `--validator` if needed. The gate can spend considerable time compiling before it starts a ledger. A heartbeat reports the current phase every 30 seconds. The outer timeout is three hours.

Only the new mode-0700 directory under the Linux home is mounted as a writable workspace. Its name appears at startup. The 25 archive directories are mounted read-only at their recorded paths. The original Rust 1.98.1 toolchain must include the wasm32-unknown-unknown target. The runner uses a clean Cargo home, two build jobs, fresh build outputs and read-only registry index and crate archives. If the cache is incomplete, inspect the private log locally. Keep the network isolation and original lockfiles in place.

The gate requires 87 finalized transactions including 22 expected failures, 13 fills and five refunds across three synthetic markets. Success requires the original completion marker and exit code zero, a matching reconciliation, the rechecked file manifest and 31 proof verification records. The runner prints a restricted JSON summary. Never publish the output directory, raw logs, keys or proof files. A successful test still reports `release` as `BLOCKED`.

### Inspect a stopped circuit build

The market build at line 7659 runs before the refund build. Xark prints a 47-byte opening line and may stay quiet while Cargo writes files. Each heartbeat during this phase includes separate counts of Rust metadata files for the host and WebAssembly target. The counters can pause during compilation or linking. They do not measure percentage complete.

To inspect an existing run without starting a gate or prover, use the directory name printed at startup.

```bash
/usr/bin/python3 -I -B tools/v68a_local.py --diagnose "$HOME/ghost-v68a-REPLACE_WITH_SUFFIX"
```

The report includes byte counts, an exact check for the opening line, metadata counts, output presence, Rust error codes and a fixed set of error labels. It reads at most the last 64 KiB of each log. It prints no log text or local paths. A missing label means the report did not recognize an error in that sample. Keep the original logs and build files private. A diagnostic exit code of zero only confirms the report was generated.

An empty `rust_errors` list means no numbered Rust diagnostic was recognized. A compiler process can still have failed. Check the per-build `cargo` section for a failed child process, the circuit crate label and any recorded signal, exit status or operating system error numbers. These fields come from that circuit's build log alone. The outer gate's status 1 does not identify a compiler failure's cause. A kill signal alone cannot establish memory exhaustion.

If Rust reports signal 11 while compiling `spr-circuit` for WebAssembly, check `suggested_stack_bytes`. A stack suggestion alone cannot establish the cause of the crash. The runner sets `RUST_MIN_STACK=16777216` (16 MiB) through the disposable Cargo home's `[env]` section because the sealed script starts Xark with a clean environment. This leaves the host configuration and archive unchanged. The setting is fixed independently of log contents. A new run creates a fresh build directory. The offline CI build uses the same configuration and checks both circuit digests. If a repeat crashes, keep both private outputs for comparison before attempting another run.

### Test simultaneous startup without the private archive

```bash
/usr/bin/python3 -I -B tools/v68a_local.py --probe --search "$SPR_FILES" \
  --validator "$GHOST_TEST_VALIDATOR"
```

This shorter check uses an empty disposable ledger. It verifies the local genesis hash, Agave version, advancing slots and concurrent prover readiness with four matching artifact digests. It submits no transactions and never reports a V68A pass.

## What was available on 18 December 2026

A GitHub inventory of the nine visible branches and their histories in `sicutdeusvult/ghost-amm` and `sicutdeusvult/privacycash` covered 47 distinct trees. Neither repository supplied the three earliest candidates, the sealed workspace, the pool executable or xark. Both repositories listed zero Actions artifacts. The GHOST pre-release had no attached assets. The separate mainnet-verification sources and public verification keys address the deployed binary. They cannot reconstruct the local seeded test environment.

After restoring the inputs, run the unmodified [original gates](VERIFY.md#the-newest-two) using synthetic balances only. Retain the independent reconciliation, program digests, proof checks and recovery results for the [audit scope](AUDIT_SCOPE.md). Never substitute locally generated status records or skip the predecessor checks.
