# Check the GHOST release files offline

This [read-only inventory](../tools/check_release_inputs.py) checks the operator's finished V70 application files against the [recorded mainnet deployment](../deployments/mainnet/README.md). It always reports **release blocked**. No proof, signature, submission, service startup or approval occurs.

Use a trusted checkout, Python 3.10+, Node 22.13+ and the locked launchpad dependencies (`npm ci --prefix launchpad --ignore-scripts`). Use a private, isolated host with the operator files mounted read-only outside the checkout. Supply absolute paths to ordinary files and directories without symlinks. No wallet, service master, setup randomness or RPC credentials are needed. Never publish the operator workspace.

## Check the original workspace in one command

On the original Linux or WSL machine, run this from the reviewed checkout.

```bash
python3 -I -B tools/check_release_workspace.py "$HOME"
```

The [workspace helper](../tools/check_release_workspace.py) looks for one
`ghost-amm-atomic-cpi.*` directory directly under the selected home and one
`launchpad-v70.*` directory directly inside it. It reads the public
`ghost-values.txt` and `powersOfTau28_hez_final_15.ptau` from that home.
If the phase-one file is elsewhere, append `--ptau "$POWER15"` with its
absolute path. The helper never searches other folders for a build or follows
paths in a candidate's `evidence/paths.txt`.

To locate the originals on the build machine, inspect that six-line file
locally. The [V70 script](../gates/launchpad/ghost-launchpad-v70-a-launchpads-shape.sh)
records the workspace, V62A project, site checkout, public phase-one file,
setup directory and public values file in that order. Keep the file and
those directories off GitHub. The worker download contains executables
and cannot replace the original proving projects.

The [public power-15 file](https://circom.info/powersOfTau28_hez_final_15.ptau)
can be recovered separately. On 20 December 2026 its 37,831,832 bytes
matched the [pinned BLAKE2b-512 digest](../tools/settlement_inputs.py).
The inventory requires the same digest and the matching operator record
in `keys/phase1.txt`. A copy of the public file alone cannot verify a setup.

The [two public circuit digests](../deployments/mainnet/circuit.sha256)
match the [first isolated build](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50381284681/job/155434413627),
the [repeat build](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50384379602/job/155445416995)
and the [public rehearsal](../ops/settlement/seeded/xark/stage.py).
This supplies the circuit reference for the nine existing checks without
requiring a V62A folder. The original V70 proving projects and deployment
verifiers still have to match. Keep V62A for the separate
[worker rehearsal](../ops/settlement/CANDIDATE.md).

`workspace_status=selected` means the helper found a unique build. Check
`inventory_ok` and `failed_or_unchecked` for the actual result. A missing,
ambiguous or linked build, an unreadable workspace or a changed circuit
record leaves all nine checks unrun and exits **2**. The report omits
operator paths. Use the explicit command below for a different layout or
multiple builds. With a trusted checkout you can set
`TRUSTED_CIRCUIT_RECORD="$PWD/deployments/mainnet/circuit.sha256"`.

## Check explicit inputs

```bash
python3 -B tools/test_release_inputs.py
python3 -B tools/check_release_inputs.py
```

The empty inventory exits **2** and lists missing checks. Use the same command with any available subset to locate outstanding inputs.

On WSL, loading the SDK from a Windows mount can take several seconds. The checker allows 90 seconds for one complete Node invocation. The following test uses a synthetic address and exercises multiple Node invocations. Its total duration cannot tell you whether an earlier check timed out.

```bash
python3 -B tools/test_release_inputs.py ReleaseInputs.test_values_file_binds_program_wallet_and_owner
```

### Reading the owner check

| `platform_owner_status` | Interpretation |
| --- | --- |
| `matched` | The SDK verified the public address encoding, its embedded wallet, the program, ring and fee owner against the release. |
| `input_unverified` | A file was omitted or a path, format, checksum, release constant or isolation check failed before SDK comparison. |
| `node_unavailable`, `sdk_timeout`, `sdk_error` | The comparison did not finish reliably. Check Linux Node and the locked dependencies, then repeat the full inventory. |
| `wallet_mismatch`, `program_mismatch`, `owner_mismatch` | The SDK completed a comparison and rejected the indicated identity. Stop and compare the original build evidence before proceeding. |

Any result other than `matched` keeps `checks.platform_owner` false. The output excludes addresses and subprocess logs. Rerun the whole inventory with all four inputs even if an isolated diagnostic passed.

```bash
python3 -B tools/check_release_inputs.py \
  --bundle "$V70" --values "$GHOST_VALUES" \
  --ptau "$POWER15" --circuits "$TRUSTED_CIRCUIT_RECORD"
```

| Input | What the check compares |
| --- | --- |
| `--values` | The public five-line file from `ghost-values.sh`. The locked SDK decodes the platform's 99-byte address and checks its wallet, program, ring field and little-endian owner hash against the [pinned constants](../deployments/mainnet/constants.json). The owner hash excludes the viewing key. Independently confirm the complete address and current viewing key. |
| `--ptau` | BLAKE2b-512 of the public `powersOfTau28_hez_final_15.ptau` and the candidate's `keys/phase1.txt`. |
| `--circuits` | The independently authenticated `evidence/circuit.sha256` from V62A, or equivalent SHA-256 records from a trusted independent rebuild. The two paths are `circuit/target/xark/ghost-amm-note-binding/circuit.xbc` and `refund/target/xark/ghost-amm-note-binding/circuit.xbc`. A digest from the same untrusted bundle cannot establish provenance. |
| `--bundle` | Root of the finished [V70 candidate](../gates/launchpad/ghost-launchpad-v70-a-launchpads-shape.sh). Requires `engine/sbf/ghost_atomic_cpi_gate.so`, both `export/<relation>/verifying_key.solana.bin` files, the finished `keys/` directory and the built `circuit/` and `refund/` projects. The program and verifier files must match the release fingerprints. |

For market and refund, the checker compares the [recorded single contribution](STATUS.md#the-keys-of-the-two-relations), build sources, circuit digests, setup metadata and files copied into the proving projects. It serializes the pinned public verification keys in [Xark 0.3.1 format](https://github.com/blueshift-gg/xark/blob/28ae048f25f6b48fe47fee8fa91e12429c483107/crates/backend/src/keys.rs) and checks the compressed verification key embedded in each proving key, the recorded delta and vector lengths. It never follows paths listed in a supplied manifest or runs a supplied executable.

Exit **0** means these file checks passed. They cannot establish correctness of the proving-key points or prove that setup randomness was destroyed. Verify the complete contribution chains independently with a trusted Xark build, reproduce valid and rejected proofs and run the [validator lifecycle](SETTLEMENT_INPUTS.md). The [external review](AUDIT_SCOPE.md) still needs to address the single-party setup, identity and custody, recovery, governance and service readiness.

### Prepare an independent Xark verifier

The original V70 build used the V62A copy of `tools/xark`. A missing `xark` on your shell's search path says nothing about that copy. Preserve it for the [historical build comparison](SETTLEMENT_INPUTS.md#recover-the-original-prerequisites). Use a separate, reviewed executable for contribution verification.

On a clean Linux build host without wallets or operator data, use a trusted Rust toolchain and a fresh directory outside any other project. The [published CLI source](https://github.com/blueshift-gg/xark/tree/28ae048f25f6b48fe47fee8fa91e12429c483107/crates/cli) declares Rust 1.89 or later. The [local proof tests](PROOF_CHECKS.md#run-both-proof-systems-together) used 1.98.1. These commands check the **source archive** before extraction and use its dependency lockfile. They do not install a global executable.

```bash
(
  set -euo pipefail
  umask 077
  build=$(mktemp -d)
  cd "$build"
  rustc --version
  cargo --version
  curl -q -fsS --max-time 60 -o xark.crate \
    https://static.crates.io/crates/xark-cli/xark-cli-0.3.1.crate
  echo 'a2fe8601a8e288f9cafb3318da01efe8d0c37fc5180cb9d765bbbdfde09d24e7  xark.crate' | sha256sum -c -
  tar -xzf xark.crate
  cd xark-cli-0.3.1
  cargo fetch --locked
  cargo build --release --frozen --bin xark --target-dir "$build/target"
  tool="$build/target/release/xark"
  "$tool" --version
  sha256sum "$tool"
)
```

Keep the build record. After reviewing the source, dependencies and build, transfer just the executable to the isolated test host. Set `XARK` to that file's absolute path and `XARK_SHA256` to its **executable** digest retained independently from the approved build. Compilers and build options can change the binary digest. Never substitute the source archive hash or a digest taken from the candidate itself.

### Native Linux or Ubuntu on WSL

The [optional helper](../tools/xark-native.sh) runs without Docker, Solana, or any change to the default Rust toolchain. Use a trusted Linux x86-64 host with Rust, Cargo, a C compiler, curl, CA certificates and [Bubblewrap](https://github.com/containers/bubblewrap). On Ubuntu the corresponding system packages are `build-essential`, `curl`, `ca-certificates` and `bubblewrap`. Review the helper first. Use an ordinary account and a fresh Linux directory outside any candidate.

```bash
set -euo pipefail
review=$(mktemp -d "$HOME/ghost-xark.XXXXXXXX")
bash tools/xark-native.sh build "$review/build"
```

The build probes Linux namespaces before downloading. Only the pinned source download and locked Cargo fetch get networking. The compiler runs offline with the Rust toolchain and a fresh work directory. The host's home directory, Windows drives and V70 workspace are outside the sandbox. The resulting executable is `$review/build/xark`. Keep the printed SHA-256 separately. A failed build can leave partial files, so use a fresh directory on retry. If the sandbox probe fails, use a separate clean host for the manual procedure. Do not disable host isolation or run the helper as root.

After review, use the approved executable and its previously retained digest with the original nine-check inventory inputs. Supply canonical absolute paths without symlinks. Disconnect external networking. The following command exposes only the verifier, Phase 1 file, and the required files for one chain at a time as read-only inputs. It checks the circuit and contribution hashes, then invokes Xark and checks both its exit status and the single-contribution result.

```bash
bash tools/xark-native.sh verify "$XARK" "$XARK_SHA256" "$V70" "$POWER15"
```

The verifier prints no raw tool logs. Keep its two results with your independent review record. This check is separate from prover compatibility, the validator lifecycle and the release decision.

### Verify the two contribution chains separately

After all nine checks pass, keep the same read-only inputs mounted. Use an independently verified [Xark 0.3.1 build](https://github.com/blueshift-gg/xark/tree/28ae048f25f6b48fe47fee8fa91e12429c483107) on an isolated host. Set `XARK` to its absolute path outside the operator bundle. A version string alone cannot establish provenance. Use the same `V70` and `POWER15` paths as above. These commands perform the two verification operations from [the original helper](../gates/tools/ghost-keys.sh#L202-L214) and omit contributor labels and tool output.

```bash
(
  set -euo pipefail
  : "${V70:?}" "${POWER15:?}" "${XARK:?}" "${XARK_SHA256:?}"
  [[ "$XARK" == /* && -f "$XARK" && -x "$XARK" && ! -L "$XARK" ]] ||
    { echo "Use an absolute path to the standalone verifier"; exit 1; }
  root=$(realpath -e "$V70")
  tool=$(realpath -e "$XARK")
  [[ "$tool" != "$root"/* ]] || { echo "Keep the verifier outside V70"; exit 1; }
  actual=$(sha256sum < "$XARK")
  [[ "${actual%% *}" == "$XARK_SHA256" ]] || { echo "Executable digest mismatch"; exit 1; }
  [[ "$("$XARK" --version)" == "xark 0.3.1 (28ae048f25f6)" ]] || { echo "Unexpected verifier revision"; exit 1; }
  for name in refund market; do
    echo "Checking $name"
    "$XARK" ceremony verify --ceremony-dir "$V70/keys/$name" \
      --ptau-file "$POWER15" "$V70/keys/circuits/$name" </dev/null 2>/dev/null |
      grep '^Verified 1 contribution(s);' >/dev/null ||
      { echo "$name chain verification failed"; exit 1; }
    echo "$name chain verified"
  done
)
```

This release has one recorded contribution per circuit. The check requires a successful exit and that count for each. If either fails, preserve the original files. Do not initialize a new ceremony, add a contribution or replace a key. The two chains are separate from the [four SPR proving keys](SETTLEMENT_INPUTS.md#recover-the-original-prerequisites).

Preserve the two outcomes alongside the exact tool digest and inventory. The inventory never runs Xark. Its `ceremony_verified` and `validator_executed` fields stay false even after separate checks. No change to a contribution, key, file digest or program is needed to verify the existing chains.

## Which public wallet receives the platform fees?

The [deployment transaction](https://explorer.solana.com/tx/3JuFgWKCagFktXvShQAwcGyZoyvUjkcbsxGDccVpEXVZVepUqb9r13hh2s6pLBdR468WiRH1zAdyr19KwRYsUieh) identifies the payer and upgrade authority. Neither role establishes the fee recipient. The [program](../deployments/mainnet/program/src/lib.rs#L101-L104) stores a shielded owner hash. The build operator's original `GHOST values 1` file contains the corresponding `platform-wallet` (Solana public address) and `platform` (99 public bytes in 198 lowercase hex digits). Use the existing public output of [the original build tool](../gates/tools/ghost-values.sh). Do not send wallet files, signatures, seeds or secret keys.

The [identity check](../launchpad/ops/engine-platform.ts) accepts only a public address and/or the single public `platform` line. The offline comparison reads standard input without making an RPC request. Run from the repository root with the dependencies above. Set `GHOST_VALUES` to the path of the original public file and `PLATFORM_WALLET` to the expected public wallet.

```bash
cd launchpad
npm test -- tests/engine-platform.test.ts tests/engine-review.test.ts
grep '^platform ' "$GHOST_VALUES" | node --import tsx ops/engine-platform.ts --offline "$PLATFORM_WALLET"
```

For the online checks use an approved mainnet RPC. That provider will see the requested user record address. The RPC only receives public account queries. Each command reads the program, its loader data, ring, pool configuration and SPR registry record together at one finalized slot. Repeat the check through a second trusted provider and compare recent slots.

```bash
node --import tsx ops/engine-platform.ts --wallet "$PLATFORM_WALLET"
grep '^platform ' "$GHOST_VALUES" | node --import tsx ops/engine-platform.ts --compare "$PLATFORM_WALLET"
```

| Mode | Interpretation |
| --- | --- |
| `--offline` | `originalOwnerMatch` compares the original public address to the release owner. Supply the wallet argument to also require a matching signing key. This mode cannot detect a rotated viewing key. |
| `--wallet` | `registered` and `ownerMatch` describe the registry identity. An absent record leaves the hash comparison unknown. This partial check always exits 2 on a valid read. |
| `--compare` | Requires both owner hashes and all 99 address bytes to match. A changed viewing key alone can break `fullAddressMatch` while preserving the owner hash. Resolve any discrepancy with the operator before using a recipient. |

Exit 1 indicates an invalid input or failed read. Exit 2 indicates a mismatch or incomplete check. Exit 0 applies only to the selected comparison. The check cannot establish control of the wallet, prove that fees can be recovered, or grant approval. Keep the original values and private review evidence outside Git.

## If there is no public registry record

The original V70 build derived the public shielded address locally. Its owner can match the program even if the wallet has never published an SPR record. Use the original public values first. An absent record leaves the current viewing key unconfirmed.

If the public line is missing, the operator can reproduce the default derivation with the [standalone offline tool](../launchpad/ops/platform-owner-offline.mjs). This is a separate, key-handling program. Review that file, the SDK and the dependency lockfile before use. Only the operator should run it, on an isolated trusted machine with reviewed dependencies already installed. Never upload a key file to a service, GitHub, a hosted runner or chat. The program key file is unnecessary.

From the launchpad directory, set `PLATFORM_WALLET` to the expected public wallet and `LOCAL_FILE` to the existing owner-only Solana keypair path. Disconnect networking and disable core dumps. Use a clean Node installation without preload hooks.

```bash
ulimit -c 0
env -i PATH="$PATH" node ops/platform-owner-offline.mjs "$PLATFORM_WALLET" < "$LOCAL_FILE"
```

The check refuses interactive input, pipes, group or world file permissions, inconsistent key halves, an unexpected signing wallet and a mismatched release owner. The SDK signs its fixed local derivation message internally. No transaction is signed. On success the default output confirms the match. Add `--public-line` before the redirection only when the verified public line is needed. It includes the viewing public key. An operator relying on a rotated viewing key should confirm the current address separately.

The CLI writes no files. The process clears mutable input buffers and invokes SDK key destruction, but JavaScript cannot guarantee erasure of all in-memory copies. The derived line cannot establish historical provenance, custody policy, or release approval. A disagreement with the original build requires investigation.
