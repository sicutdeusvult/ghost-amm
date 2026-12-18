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
