# Ghost AMM host tests

Run the settlement service's Rust code on synthetic notes before provisioning a validator. These tests need a Linux build environment and local TCP sockets. They use ephemeral ports on IPv4 loopback. No wallet files, RPC credentials, assets, prover, or funded accounts are needed.

## Reproduce

Use x86-64 Linux, Bash, a C compiler and linker, and Rust 1.98.1 as pinned by V68A. Reserve several GiB for Cargo's registry and target directory. From the repository root, install the toolchain if needed and run the checks.

```bash
rustup toolchain install 1.98.1 --profile minimal
python3 tools/verify_tree.py --quiet
bash tools/check-host.sh
```

The first build may download crates. Cargo uses the committed `engine/host/Cargo.lock` with `--locked`. For an already populated Cargo cache or a configured vendor directory, use the frozen build. This command limits compilation to two jobs and runs each test suite serially.

```bash
CARGO_BUILD_JOBS=2 bash tools/check-host.sh --offline
```

The script compiles `ghost-service` without starting it. Its default binary is `engine/host/target/host-check/release/ghost-service`. Set `CARGO_TARGET_DIR` to an absolute, dedicated directory to reuse a separate test cache. The test build uses the release profile with optimization, debug information and incremental builds disabled. Keep this binary for local testing only.

## Coverage

| Suite | Tests | What runs |
| --- | ---: | --- |
| [node_names](../engine/host/tests/node_names.rs) | 10 | The node client talks to synthetic loopback peers. Tests cover ordering, delayed or missing signatures, retry limits, pagination and redaction. |
| [offline_service](../engine/host/tests/offline_service.rs) | 4 | Real HTTP parsing and response encoding with a stand-in worker, malformed requests, a closed worker channel, record framing and integrity, and native market transitions. |
| [offline_refund](../engine/host/tests/offline_refund.rs) | 2 | Expired buy and sell refunds return the full original asset. Early, partial, redirected, substituted and tampered results are rejected. |

The market test builds SDK transactions and evaluates the circuit constraints in Rust at **200, 300 and 400 basis points**. Each run opens a market, buys on the curve, completes graduation with SOL change, sells in the pool and claims both fee ledgers. Every step checks the state commitment, recovers the checkpoint and balances both assets. It checks payouts and rejects incorrect decryption keys, an altered change amount, expired orders, tighter price limits and duplicate fee claims.

The harness supplies the input notes and leaf positions in memory. A successful run establishes agreement between the SDK transaction builder, native constraints and recovery code for these scenarios. It does not generate or verify a Groth16 proof, exercise validator settlement, establish ring activation or authorize a deployment. See [VERIFY.md](VERIFY.md) for the separate release checks.
