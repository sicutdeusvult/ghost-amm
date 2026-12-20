# Settlement fee custody

The mainnet candidate has two Linux processes. Only `ghost-fee-signer` reads the
fee seed. The worker keeps the market master for note decryption and proof
construction. It has no fallback for signing settlement packets. Both lock
their address space, disable core dumps and require non-root, distinct UIDs.

## Build and test offline

Run from the checkout with a new destination outside it. This builds the
candidate. It neither installs a service nor creates credentials.

```sh
stage="$(mktemp -d)/candidate"
python3 -I -B ops/settlement/runtime/stage.py "$stage"
cargo test --locked --release --manifest-path "$stage/engine/host/Cargo.toml" \
    --bin ghost-service --bin ghost-fee-signer
```

Tests use synthetic SDK messages, kernel peer credentials, and temporary
journal files. They cover compact output counts, mutated accounts and fees,
wrong markets, expiry, malformed replies, mismatched signer policy, restart,
budget exhaustion and torn writes. A local socket test uses a disposable
key to sign synthetic fill, fee claim and refund messages. It verifies
the signatures, rejects altered replies and checks duplicate requests
after reopening the journal. Tests never call a live signer or RPC.

## Host configuration

Provision the paths in the dedicated host bootstrap. Disable swap and set
`LimitCORE=0` and `LimitMEMLOCK=infinity` for both services. Keep the two UIDs
exclusive to their services. Install the independently approved binaries
under `/opt/ghost/bin`. Restrict changes to root. The signer has no network
access beyond Unix sockets.

After both release signatures are available, [prepare the service files](../runtime/README.md#prepare-the-systemd-files)
on the intended host. The generated `fee-signer.env` contains only the five
values below. Review them against the host accounts and the signed release.
Its installation path is `/etc/ghost/fee-signer.env`, owned by root with mode 0400.

| Setting | Source |
| --- | --- |
| `GHOST_WORKER_UID` | Numeric UID of `ghost` |
| `GHOST_FEE_PAYER` | Approved `fee_payer` in base58 |
| `GHOST_SIGNER_MINT` | Approved `mint` in base58 |
| `GHOST_SIGNER_CAP` | Approved `signer_cap`, 1 through 10,000 reservations |
| `GHOST_SIGNER_UNTIL` | Approved `expires_unix` in UTC seconds |

Deliver independent 32-byte secrets as 64 lowercase hex characters with
an optional newline. Use tmpfs files owned by the corresponding UID with
mode 0400 or 0600. No hard links or symlinks. Never place secrets in the
environment, release tree, journals, worker snapshots or command lines.

| Path | Owner and purpose |
| --- | --- |
| `/run/ghost-signer-secrets/seed` | `ghost-signer`, dedicated low-balance fee account |
| `/run/ghost-worker-secrets/master` | `ghost`, market master, stored separately in recovery custody |
| `/run/ghost-worker-secrets/door` | `ghost`, separate control credential |
| `/run/ghost-fee-signer` | `ghost-signer:ghost`, mode 2750, shared socket only |
| `/var/lib/ghost-fee-signer` | `ghost-signer`, mode 0700, separate persistent mount |

## Service lifecycle

The [package](../runtime/prepare_units.py) includes the regular signer and a
separate `ghost-fee-signer-init.service`. Both require the signer mount.
Neither restarts automatically. The one-shot initializer uses the same
restrictions, passes `--initialize` and omits the socket hooks. After release
approval and mount verification, use it **once per fresh authorization**
only on a freshly provisioned, empty journal volume. It creates and syncs
`ledger.v1` exclusively, without reading a seed. Never initialize to replace
a missing or restored journal.

Start the normal `--serve` unit before the supervised worker. On each
authenticated connection the signer supplies its policy digest. The worker
checks the program, payer, mint, worker UID, cap and expiry before sending
any message. An empty startup probe spends no quota. For a submission the
signer rebuilds the exact V1 message and SDK accounts, permits only market
transitions and refunds, syncs one reservation, and returns a detached
signature. The worker verifies it over the original bytes before durable
delivery. A dropped response still consumes the reservation.

Stop the worker and signer together on revocation. After abnormal termination,
confirm the signer has stopped before clearing a stale socket. Preserve the
journal across worker restores. Never roll it back or run two copies.
Missing, damaged, exhausted or mismatched state requires reconciliation
before another authorization. The hash chain detects record corruption,
but an older intact copy cannot establish the latest count.

The signer limits fee exposure and checks the transaction format. The
worker and on-chain programs verify proof semantics and ledger state.
A compromised worker UID could still consume the remaining fee allowance.
This software custody model trusts the host administrator and kernel.
