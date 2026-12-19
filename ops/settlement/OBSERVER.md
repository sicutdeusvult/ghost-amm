# Finalized ring monitor

[observer.py](observer.py) makes one read-only observation and prints one JSON object. No wallet, signer, prover, token or deployment permission is required. Run it from a trusted checkout using Python 3.10 or later and a current CA bundle.

```bash
python3 -I -B ops/settlement/test_observer.py
python3 -I -B ops/settlement/observer.py
```

The first command runs offline. The live command accepts no arguments. It ignores `GHOST_RPC_URL`, uses the host's trusted HTTPS egress settings, rejects redirects and sends four read-only requests per provider. The fixed hosts are `api.mainnet-beta.solana.com` and `solana-rpc.publicnode.com`. It never requests an account listing or a wallet balance. Allow outgoing TCP 443 to these providers and use a supervisor deadline of 60 seconds. Five-minute polling keeps the two full program downloads per run infrequent.

## Reading the result

- Exit 0 means the two fresh finalized views agree on the pinned deployment, policy and observed ring flags. `healthy` reflects observation quality only. `state` is `pending`, `active`, `paused` or `unexpected_authority_rail`. Alert on a state change, a pause or the authority rail. Check all three booleans even if more than one condition is present.
- Exit 2 means the observation failed. Treat a missing process result, timeout or malformed JSON as a failure too. `state` becomes `unknown` and the ring flags become null. The error indicates a failed provider check, clock issue, lag or disagreement. Failure reports use fixed stage names and omit remote response bodies and exception details.
- `checked_at` is the local completion time in Unix seconds. Discard old reports and alert on missed polls. Never retain a prior active flag after a failed poll. `release` is always `BLOCKED` and `release_authorized` is always false, even after activation. The monitor has no order, deployment or recovery path.

## What is verified

Each host must return the mainnet genesis hash. Its finalized head sets the minimum context for one finalized bank containing both programs and ProgramData accounts, the ring and the pool configuration. The monitor uses the [Ghost verifier](../../tools/check_mainnet.py) and [pool release pins](../../tools/check_pool_release.py) for loader identity, bytes, authorities, setup records and registration. It checks the [governance signer](../../launchpad/ops/engine-preflight.ts), permissioned activation policy and permissionless SPL creation separately from the ring flags. A rotation or policy change needs new independent review.

The operator thresholds below are monitoring choices for this deployment. The bank must advance by 0 to 128 slots from its sampled head. Neither the heads nor the bank slots may differ across providers by more than 64 slots. Both bank timestamps must fall between 120 seconds before and 20 seconds after local completion and within 45 seconds of each other. Keep the system clock synchronized. A slow or inconsistent provider can trigger an alert during an otherwise normal transition.

Provider agreement cannot establish independent infrastructure, a signed consensus proof, prover routing, serialization compatibility or a completed security review. See the [release criteria](../../docs/SETTLEMENT_REVIEW.md).
