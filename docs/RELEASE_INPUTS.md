# Check the GHOST release files offline

This [read-only inventory](../tools/check_release_inputs.py) checks the operator's finished V70 application files against the [recorded mainnet deployment](../deployments/mainnet/README.md). It always reports **release blocked**. No proof, signature, submission, service startup or approval occurs.

Use a trusted checkout, Python 3.10+, Node 22.13+ and the locked launchpad dependencies (`npm ci --prefix launchpad --ignore-scripts`). Use a private, isolated host with the operator files mounted read-only outside the checkout. Supply absolute paths to ordinary files and directories without symlinks. No wallet, service master, setup randomness or RPC credentials are needed. Never publish the operator workspace.

```bash
python3 -B tools/test_release_inputs.py
python3 -B tools/check_release_inputs.py
```

The empty inventory exits **2** and lists missing checks. Use the same command with any available subset to locate outstanding inputs.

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
