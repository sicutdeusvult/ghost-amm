# Settlement worker with a private SPP v1.1 prover

This candidate runs the existing Ghost settlement logic against the 22 December
pool key set. The production build has a fixed Unix socket. The isolated Agave
build has a different program identity and can reach only the private loopback
prover in its network namespace. The original signed Helius v1 build and the
V70 rehearsal are still available separately.

## Build and verify

Use a clean Ghost checkout, a working directory outside it, Linux x86-64,
Rust 1.98.1, Go 1.27.5 and Python 3.10 or later. Set `SPR` to an absolute path
to [privacy-rings at f328bb4](https://github.com/helius-labs/privacy-rings/tree/f328bb498463527664f7bc6455f6d4f69dbdbf56).
The [automated run](../../../.github/workflows/local-spp.yml) also needs
bubblewrap, systemd and unprivileged user namespaces.

```bash
work=$(mktemp -d)
export CARGO_TARGET_DIR="$work/target"
export RUSTUP_TOOLCHAIN=1.98.1
cargo fetch --locked --manifest-path engine/host/Cargo.toml
python3 -IB tools/local-spp/prepare.py --fetch --upstream "$SPR" "$work/spr"
python3 -IB tools/local-spp/smoke.py --upstream "$SPR" "$work/spr"
host=$(python3 -IB ops/settlement/local_spp/stage.py --registry "${CARGO_HOME:-$HOME/.cargo}/registry" \
  --upstream "$SPR" "$work/candidate")
args=(--frozen --release --manifest-path "$host/Cargo.toml" --bin ghost-service --bin ghost-fee-signer)
cargo build "${args[@]}"
cargo test "${args[@]}"
python3 -ISB ops/settlement/local_spp/test_socket.py --bundle "$work/spr" \
  --worker "$CARGO_TARGET_DIR/release/ghost-service"
```

[Staging](stage.py) keeps the 0.10.0 worker's transaction ABI. It verifies
the entire original interface crate and the entire current verification key
directory, then replaces exactly 93 generated records in a disposable copy.
The directory SHA-256 covers each ASCII filename, NUL and raw file SHA-256,
in sorted order. The original Cargo cache, dependency sources, deployment
and program stay unchanged. The separate [Rust SDK check](../../../tools/rust-v11/)
tests the upstream 0.11.0 source. The npm and crates.io version labels alone
cannot identify the rotated key set.

The [worker](local.rs) checks the health response for exactly four loaded
routes, the catalog for the expected key hashes and sizes, and the ring,
statement, circuit, commitment type and proof before compression. The
[transport](transport.rs) restricts each proof client to one synchronous
submission to its selected route. Redirects, proxies, hosted fallback and
the legacy unnamed endpoint are disabled. The [full rehearsal](../seeded/README.md)
checks settlement, refunds and restart accounting with synthetic identities.

## Production boundary

The local prover receives private witness material. Anyone who controls it
must be trusted to handle that data. Use the [isolated prover units](../../../tools/local-spp/README.md)
and dedicated host controls. Keep secret inputs, raw requests, keys for the
signer and witness data out of logs. No hosted authorization is implied.

A separate signed release is required. Keep every field and all seven
artifact measurements described in the [supervisor guide](../runtime/README.md).
For this backend set `schema` to 2 and add the `proving` object printed by
`/usr/bin/python3 -IB ops/settlement/runtime/supervisor.py local-profile`.
Check it independently against the deployed pool image, prover executable,
four public key files, launcher and three unit files. The reviewed worker
digest must cover the Unix-only build. The two signatures cover the full
plan, including these fields. A schema 1 signature cannot select this build.
Use fresh release state and the existing independent review procedure.
The release scope changes with the signed bytes. Never reuse an earlier
approval or limits journal.

The offline unit-preparation tool checks the separate prover account, the
root-owned bundle and signed inputs before emitting the additional units.
The supervisor checks the private socket owner and permissions, the pool
profile, governance, signer, volume and pilot controls. Its local preflight
command checks metadata only. The stock v1 client stays bound to its old pool.
No service is installed or started by staging. An isolated rehearsal cannot
qualify a production host or authorize funded settlement.
