# The engine

The program, its verifier, the two relations and the service, as the gate V68A wrote, built and tested them.
Every source here is byte for byte what that gate pins: `python3 tools/verify_tree.py`, run from the top of the
repository, holds each against it. The two key files in `verifier/` are what the gate's seeded test setup makes.

**These are the sources of the test build.** The program in `program/` has the address `[84;32]`, verifying
keys from a seeded setup that anybody can forge under, and refuses to compile without the feature
`local-insecure-test-only`. The wallets of the run are made from fixed seeds. Never deploy what this folder
builds as it is. [The program on mainnet](../deployments/mainnet/README.md) is this source with a few lines
changed and with keys from a setup made in parts.

```
program/     the ring: one file, src/lib.rs. Revision 7
verifier/    the two verifying keys and the one call that checks a proof
circuit/     the market relation, and the crate both relations are built from
refund/      the refund relation
host/        the service: src/core.rs, node.rs, door.rs, service.rs and src/bin/ghost-service.rs
             tests/node_names.rs       ten tests of the service's client for a node, against a scripted node
             tests/signed_service.rs   the run of the whole engine on a ledger; a gate sets up what it needs
bridge.py    what stands between the run and the local validator
check.py     the checker: it shares no code with the run and reads only what the run left behind
```

## Build and test

The service's client by itself, against a scripted node. Nothing else is needed but Rust:

```bash
cd host
cargo test --release --locked --test node_names -- --test-threads=1
```

The service:

```bash
cd host
cargo build --release --locked --bin ghost-service
```

The program, as the gates build it (Solana's `cargo build-sbf`, platform tools v1.54):

```bash
cd program
cargo build-sbf --tools-version v1.54 -- --locked --features local-insecure-test-only
```

The run of the whole engine is `host/tests/signed_service.rs`. It needs a validator of Agave 4.3.2, the pool's
program file, the circuit tool `xark` with both relations built and set up, and the pool's prover on
`127.0.0.1:3001`. The gate sets all of that up, runs it, and checks it:
[gates/engine](../gates/engine), [docs/VERIFY.md](../docs/VERIFY.md).

## Where to read

| To understand | read |
|---|---|
| what the program lets through | `program/src/lib.rs`, its first ninety lines |
| what a market may do | [docs/notes/engine/MARKET-DOOR.md](../docs/notes/engine/MARKET-DOOR.md) |
| what the service does in a turn | `host/src/service.rs`, its first sixty lines |
| how the service reads the ledger | [docs/notes/engine/LEDGER-BY-NAMES.md](../docs/notes/engine/LEDGER-BY-NAMES.md) |
| why a token of a launch cannot leave the pool | [docs/notes/engine/TOKENS-STAY-IN.md](../docs/notes/engine/TOKENS-STAY-IN.md) |
| who can do what | [docs/TRUST.md](../docs/TRUST.md) |

The sources are written tightly: long lines, few blank ones. They are as the gates wrote them, and a gate pins
every byte, so they are not reformatted here.
