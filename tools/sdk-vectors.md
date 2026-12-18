# GHOST instruction fixtures for Rust and JavaScript

The [Rust generator](../engine/host/tests/sdk_vectors.rs) emits seven synthetic instructions through the host code and the SPR 0.10.0 SDK pinned by [Cargo.lock](../engine/host/Cargo.lock). It includes [core.rs](../engine/host/src/core.rs) directly, without modifying the gate. The fixture records both input hashes.

| Case | What a second implementation should reproduce |
| --- | --- |
| Public SOL buy | Terms, commitment, encrypted deposit body, leaf, instruction and account roles |
| Note-funded SOL buy, partial and whole | Market note and any SOL change |
| Note-funded token sell, partial and whole | Market note and any token change, using registry ID 5 |
| SOL withdrawal, partial and whole | Public SOL leg and recipient accounts, with a change note only for the partial withdrawal |

Every note spend also records its input commitment, nullifier, private transaction hash, message hash and complete instruction. The engine builds both types of orders. For the exits the Rust SDK calls `withdraw_sol` before padding, so the public leg determines the change. The Rust host opens every real output and checks its commitment. The JSON fixes the order of every account and its signer and writable flags.

## Reproduce

Use a clean Linux checkout, Rust and Cargo 1.98.1, and the locked host dependencies. If the Cargo cache is empty, first run `cargo fetch --locked --manifest-path engine/host/Cargo.toml` in a connected preparation environment. The following commands run from the repository root with a populated cache.

```bash
set -euo pipefail
out=$(mktemp -d)
cargo test --manifest-path engine/host/Cargo.toml --release --frozen \
  --test sdk_vectors -- --nocapture > "$out/test.log"
sed -n '/^GHOST_SDK_VECTORS_BEGIN$/,/^GHOST_SDK_VECTORS_END$/{ /^GHOST_SDK_VECTORS_/!p; }' \
  "$out/test.log" > "$out/ghost-rust-010.json"
echo "4894fe7980ee4a334abf178a4e6452a6ee89678c6fa890c7cee65da79a3c08e9  $out/ghost-rust-010.json" | sha256sum -c -
```

The digest includes the final LF. The Rust test checks it before printing the fixture. The generator is deterministic because it re-encodes each real output using the engine's own encoder with a distinct, fixed test salt. The original host and SDK randomness are untouched. All addresses, amounts, blinding inputs, tags and salts derive from constants in the test. Never reuse these identities or constants for user transactions.

For a matching JavaScript checkout containing `tests/ghost-rust-vectors.test.ts`, compare `$out/ghost-rust-010.json` with its `tests/fixtures/ghost-rust-010.json` using `cmp`. Run `npm test -- tests/ghost-rust-vectors.test.ts` there with its dependencies installed. The 0.10.0-alpha comparison independently derives the outputs, encrypts the bodies, builds the instructions and checks all seven sets of bytes and account roles. It repeats each spend with the optional default-ring proof attestation. A custom-ring instruction must omit that trailer.

## Scope

These are offline serialization vectors with synthetic root indexes and recognizable placeholder proof and commitment bytes. They do not prove a valid spend, establish policy enforcement by a deployed program, test a real prover, or replace a validator lifecycle run. No transaction is submitted. The generator uses no operator files or network clients.
