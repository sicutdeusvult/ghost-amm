# GHOST mainnet ring

This is the public build for the GHOST program on Solana mainnet-beta. It checks shielded launch, trade, fee and refund transitions inside Solana Privacy Rings. The operator can read orders and market state. Wallet activity at the pool boundary can be public.

**Pre-release and unaudited.** The ring was registered and inactive at finalized slot 481393873 on 14 December 2026. A build match establishes which code runs at this address. It says nothing about the soundness of the proof setup, safety of the rules, activation or readiness to trade. The upgrade authority can replace this program.

| Item | Observed value |
|---|---|
| Program | [`DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp`](https://explorer.solana.com/address/DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp) |
| ProgramData | `rDmHkhC7e5rW75fEQVU3iayG2mZBJRHKkSDMKTK563Y` |
| Deployment slot | 477906333 |
| File size | 94,840 bytes |
| Full file SHA-256 | `a4f1387c6364806454d7d2c6eb2044e10693f0e4c4beafa50c830481f162beee` |
| Solana Verify hash after trimming trailing zero bytes | `9924742a072212f68970f6863806c02e03cd4f0b406f5796f623147412623479` |
| Upgrade authority | `4SzSXhgfpshaubUusMSNu6ePP7Ysmi9yDyeMN37vjgr7` |
| Ring registration | [`FpgJWBu2xjZSFKgTU3hSE6Wjt3HFjNuLbULo6KV3f8AJ`](https://explorer.solana.com/address/FpgJWBu2xjZSFKgTU3hSE6Wjt3HFjNuLbULo6KV3f8AJ) |
| Registration transaction | [285tYun3…](https://explorer.solana.com/tx/285tYun3qL66Y1ZSzwGeJAziL2NzwQYZRNKeEk67m6MvxAbhdNX9oAzUzeYMfCybse57RJg7noe61bFd8tMBgTNh) |
| Public verification | [Check the live verifier](https://verify.osec.io/status/DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp) |

For the operator, [publish and check the IDL, security information and verification record](PUBLISH.md).

## Reproduce the program

From the repository root, use Python 3 and the Solana build tools from Agave 4.3.2 or 4.3.0 on Linux x86-64. The build downloads platform tools and locked dependencies on first use. These commands do not deploy, sign or need a wallet. Set `GHOST_RPC_URL` to a trusted HTTPS mainnet RPC if necessary.

```bash
python3 tools/check_mainnet.py
(cd deployments/mainnet/program && cargo-build-sbf --arch v3 --tools-version v1.54 -- --locked)
python3 tools/check_mainnet.py --local deployments/mainnet/program/target/deploy/ghost_ring_mainnet.so
```

The check reads all three accounts together at finalized commitment and compares the complete program file. Stop if the deployment slot, loader, authority or digest changes. Use [the trust model](../../docs/TRUST.md) to understand the limits of this check.

## How these sources were reconstructed

The [V70 gate](../../gates/launchpad/ghost-launchpad-v70-a-launchpads-shape.sh) transforms the pinned test source into the program for this address. The original operator's build directory was unavailable. The two public verifying keys came from the SHA-256-pinned ELF at file offsets 1432 and 4056. The 32-byte constants in [constants.json](constants.json) are the program ID, ring field and platform owner hash. The four successive little-endian 64-bit loads for each start at file offsets `0xc8b8` (stride +32), `0x7c08` (stride −24) and `0x7d00` (stride −24), respectively. Each pair of 32-bit immediates is at offsets +4 and +12 within a load.

The operator described a single-party setup. A byte comparison cannot establish how the keys were generated or whether setup secrets were destroyed. No wallet, private proving material or executable is needed in Git. [The test crate](../../engine/program) remains guarded and uses seeded keys. Its sources stay pinned to the original gates.

The mainnet crate uses a distinct library name, `ghost_ring_mainnet`, so a verifier searching the entire repository cannot pick the test crate. The manifest selects platform tools v1.54 and the 4.3.0 verifier image. Both the original V70 manifest with Agave 4.3.2 and this verification manifest with Agave 4.3.0 produced the complete file above. The only SDK source change is [the V70 static syscall patch](spr-hasher.diff) to Apache-2.0 spr-hasher 0.8.0.

To reconstruct the inputs in a fresh directory, run the following from the repository root before building. Python 3.12 or later is recommended. The generator verifies source, gate fragments, constants, crate archive and verifying key digests. The directory comparisons exclude local build output.

```bash
set -eu
work=$(mktemp -d)
python3 tools/check_mainnet.py --dump "$work/mainnet.so"
curl -fsSL https://static.crates.io/crates/spr-hasher/spr-hasher-0.8.0.crate -o "$work/sdk.crate"
python3 tools/rebuild_mainnet.py --program "$work/mainnet.so" --crate "$work/sdk.crate" --out "$work/source"
for f in program verifier vendor constants.json spr-hasher.diff program.sha256; do
  diff -r -x target "$work/source/$f" "deployments/mainnet/$f"
done
```

The legacy export tool targets an empty deployment directory and refuses to replace this build.
