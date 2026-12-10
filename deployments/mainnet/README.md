# What stands on mainnet

Reported by the operator on 5 December 2026, from their own commands. Do not take it from this file: the
commands below read the same from the ledger.

| | |
|---|---|
| Program | `DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp` |
| Program data | `rDmHkhC7e5rW75fEQVU3iayG2mZBJRHKkSDMKTK563Y` |
| Deployed in slot | 477906333 |
| Size | 94,840 bytes |
| SHA-256 of the program file | `a4f1387c6364806454d7d2c6eb2044e10693f0e4c4beafa50c830481f162beee` |
| May be replaced by | `4SzSXhgfpshaubUusMSNu6ePP7Ysmi9yDyeMN37vjgr7` |
| Ring registration | `FpgJWBu2xjZSFKgTU3hSE6Wjt3HFjNuLbULo6KV3f8AJ` |
| Registration transaction | `285tYun3qL66Y1ZSzwGeJAziL2NzwQYZRNKeEk67m6MvxAbhdNX9oAzUzeYMfCybse57RJg7noe61bFd8tMBgTNh` |
| Ring | registered, not activated |

## Read it from the ledger

With the Solana tools of release 4.3.2 and a node of mainnet:

```bash
P=DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp

# Who may replace the program, the slot it was last deployed in, its length.
solana program show "$P" --url mainnet-beta

# The program file as the ledger holds it, and its digest.
solana program dump "$P" ghost.so --url mainnet-beta
sha256sum ghost.so        # a4f1387c6364806454d7d2c6eb2044e10693f0e4c4beafa50c830481f162beee

# The account of the ring's registration: it belongs to the pool's program and names this program.
solana account FpgJWBu2xjZSFKgTU3hSE6Wjt3HFjNuLbULo6KV3f8AJ --url mainnet-beta
```

A digest that is another one means the program was replaced since this file was written. The wallet named above
may do that at any time.

The launchpad reads the same three things with its own node and says them on its pages:

```bash
cd launchpad && npm ci
HELIUS_API_KEY=... npm run engine:ring DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp
```

## What the program on mainnet is built from

The source in [`engine/program`](../../engine/program) is the test build. The program on mainnet is that source
with these lines changed, and no others:

- the guard that makes the test build refuse to compile is gone;
- `ID` is the program's own address;
- `RING_FIELD` is the field of its own ring;
- `PLATFORM` is the shielded address of the platform's wallet;
- the check of the setup accepts keys from a setup made in parts, and no seeded key;
- the first line and two comments say so.

In `engine/verifier`, the kind of setup is `single-party`, and the two key files are those of the operator's
setup.

One crate of the pool's SDK is built with one of its files changed, so that the program can be built in the
newest format of program files. The launchpad's gate writes that change out as a diff.

The launchpad's gates make this build, hold the result against the test build section by section, and rehearse
its deployment on a local validator. `docs/notes/launchpad/V64-YOUR-PROGRAM.md` describes every step. The gate
V70 built the program again on the operator's machine on 10 December 2026, from the same keys folder and the
same two values, and got the digest above.

## The public inputs of that build

They are not secret: the two values, the verifying keys and the changed source are all in the program file that
anybody can read off the ledger. They are in this folder if the operator has put them here:

```bash
bash tools/export-deployment.sh /path/to/the/folder/the/gate/V70/left  .
```

That copies, from the folder the launchpad's gate left on the operator's machine, the source of the program as
built, the verifier with its two key files, the two values, the list of the parts of the keys, and the diff of
the one changed file of the SDK. It refuses to copy anything if the program file in that folder is not the one
whose digest stands above. It copies no proving key, no wallet and no program file.

If this folder holds nothing but this file, that has not been done yet, and the source of the mainnet build is
what the list above says it is and no more.
