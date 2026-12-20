# Settlement indexer

The [mainnet staging script](../runtime/stage.py) connects `Service::absent` to
`ghost_indexer::absence`. The worker accepts `helius-v1` in argument 14. Its
local ledger reader continues to build membership paths and track orders.

For each batch of one to three inputs, the worker sends the public tree address
and the ordered nullifiers to [the PrivacyCash Helius v1 relay](https://privacycash.fun/api/helius/v1/spr/getNonInclusionProofs).
The relay and upstream provider can associate the nullifiers in one request
before submission. There are no note secrets, credentials or signing keys in
the request. The worker does not persist responses or log request bodies.

The worker makes one HTTPS request with a four-second connection timeout, a
ten-second request timeout and a 16 KiB response limit. It disables redirects,
automatic retries and system proxies. The service checks the Solana account
owner and executable flag. The indexer module checks the tree identity, active
state, height, update sequence, latest root and each 40-level path. It requires
the indexer's slot to be within 64 slots of the local reader and its block time
to be at most 120 seconds old or 20 seconds ahead.

A partial, late or inconsistent read fails the entire batch before signing.
The next service turn must read the tree and obtain a fresh batch. No indexer
cache or separate recovery file is needed. A valid path covers the indexed
tree. The pool's on-chain nullifier accounts still guard against duplicate
spends while a batch awaits insertion.

## Reproduce the checks

From the repository root, use a fresh staging directory outside the checkout.

```sh
stage="$(mktemp -d)"
host="$(python3 -B ops/settlement/runtime/stage.py "$stage/settlement")"
cargo test --release --locked --manifest-path "$host/Cargo.toml" --bin ghost-service ghost_indexer
```

The opt-in test sends three fixed synthetic inputs. It checks the same response
against finalized Solana tree accounts from `api.mainnet-beta.solana.com` and
`solana-rpc.publicnode.com` after checking mainnet genesis and bank timestamps.
This test alone supports `HTTPS_PROXY` and `SSL_CERT_FILE` for restricted test
networks. It needs no wallet, prover credentials or operator files.

```sh
cargo test --release --locked --manifest-path "$host/Cargo.toml" --bin ghost-service live_synthetic_indexer -- --ignored --nocapture
```

On 2026-12-20 the staged worker test verified three paths at finalized slots
483737352 and 483737353. Both providers returned root index 28, sequence 28
and next index 139973. This check covers the read-only indexer route. Hosted
proving, transaction delivery and governance each require separate evidence.
