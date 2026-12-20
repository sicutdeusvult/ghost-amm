# Hosted SPR proofs in the staged worker

The mainnet candidate uses the locked Rust SPR 0.10.0 client. Its TEE protocol is v1. The production binary accepts no prover address, API key, alternate CA or proxy setting. It makes outbound HTTPS requests to the PrivacyCash relay and does not listen for requests. The historical validator build still uses its original local prover.

Each call checks the mainnet program and binds the SDK inputs to the locally built public input hash. The three signed ring shapes are 1→2, 2→4 and 3→4. The anonymous ring shape is 1→2. The worker currently uses the signed rail for fills and refunds. The SPR pool transaction expires 180 seconds after construction. The settlement slot window is enforced independently.

1. The SDK verifies the mainnet policy and a fresh nonce-bound Nitro attestation. The worker also requires the reviewed PCR0 from the [v1 evidence](../../../docs/evidence/2026-12-20-helius.json).
2. The SDK retrieves an encrypted key catalog. Each required gnark key must have one matching entry with its pinned file size and SHA-256. No download URL from the catalog is followed.
3. The relay adapter accepts one synchronous encrypted request for the selected circuit. It obtains a ticket using only that route and the SHA-256 of the ciphertext. It sends the ciphertext with that ticket once. A failed request closes the session. Redirects, fallback, polling and queued requests are disabled.
4. The SDK checks the proof's reported proving key. The worker verifies the returned proof against the original local statement and the compiled verifying key before compressing it into instruction data. Any failed check stops that proof.

## Verification

Run the following inside the staged `engine/host` with the locked Rust dependencies available.

```sh
cargo test --frozen --release --bin ghost-service helius::
cargo test --frozen --release --bin ghost-service helius::tests::live_preflight -- --ignored
```

The first command works offline. It replays the four [archived synthetic responses](../../../docs/evidence/2026-12-20-helius-v1) in memory, checks their public statements and exercises the ticket flow with a fake HTTP client. The second command issues only public policy, attestation and encrypted catalog GETs. Its test-only client can use the runner's HTTPS proxy and CA bundle. Neither test sends a proof or obtains a ticket.

On a deployment host, `ghost-service --check-helius` runs the same metadata check using direct TLS. It requires no wallet or signer. Success confirms policy, measurement and key availability at check time. It does not exercise proof submission, prove the settlement window can be met or authorize activation. A changed image or key requires review before updating the pins.
