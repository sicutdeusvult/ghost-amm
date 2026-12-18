# GHOST

A launchpad engine for Solana whose markets are kept inside the shielded pool of Solana Privacy Rings. A
market's reserves and every order are notes of the pool. A program that is a *ring* of the pool decides which
of those notes may move, and it lets one move only when a zero-knowledge proof shows that the rules of the
market were kept.

> **Stage: pre-release. Tested on a local validator. Not audited.**
> The program is on mainnet and its ring is registered with the pool. The ring is **not activated**, so today
> nothing can be launched or traded, and no service runs. Nobody but its writers has reviewed this code.
> Independent software: not affiliated with or endorsed by Helius, Meteora or the Solana Foundation.

[Rebuild the mainnet program](deployments/mainnet/README.md) · [Read the IDL](deployments/mainnet/metadata/idl.json) · [Report a vulnerability privately](https://github.com/sicutdeusvult/ghost-amm/security/advisories/new) · [Check public verification](https://verify.osec.io/status/DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp)

This repository holds everything: the program, the two proof relations, the service that fills orders, the
launchpad site, the test gates that every piece had to pass, and the notes each gate wrote.

- [What it is](#what-it-is)
- [What is hidden, and what is not](#what-is-hidden-and-what-is-not)
- [How it fits together](#how-it-fits-together)
- [What is in this repository](#what-is-in-this-repository)
- [Where it stands](#where-it-stands)
- [Check it yourself](#check-it-yourself)
- [For a reviewer](#for-a-reviewer)
- [Run the launchpad](#run-the-launchpad)
- [Pictures](#pictures)
- [What is open](#what-is-open)

## What it is

A GHOST market is a token sold along a curve until the curve is complete, and a pool from then on.

- **Its state is not readable.** The market's account holds a commitment to its state and an encrypted
  checkpoint. Nobody reads reserves off the chain.
- **Its orders are notes.** An order is a note in the shielded pool, owned by the market's address. Its limit,
  its last slot and the address it pays are inside the note.
- **A service fills the orders.** Whoever runs the platform runs a service that reads the orders with its
  viewing key, fills them by the rules of the launch profile, proves each fill, and pays the address the order
  names. The program accepts a fill only with a proof that the rules were kept: the price, the fee, and that
  the note which is paid is the one the order commits to.
- **A market's address has no key.** It signs only inside the program, for one pool transaction, after a proof
  has verified for exactly that transaction. There is no operator key, administrator, pause, fee switch or
  fallback path in the program.
- **An order nobody fills comes back.** After an order's last slot anybody who knows the order can have it paid
  back, whole, to the address the order names. The service does it by itself; the maker can do it without the
  service.

The launch profile is the same for every market and is fixed in the program and in the proofs:

| | |
|---|---|
| Supply | 1,000,000,000 tokens, all of it on the curve at the start |
| First price | 30 SOL for the whole supply |
| Curve complete | at 420 SOL for the whole supply, when it has collected 88.576623265 SOL |
| Fee | 2%, 3% or 4%, chosen once by the creator |
| Who gets the fee | three tenths the creator, the rest the platform |
| After the curve | a pool of everything the curve collected. No instruction takes liquidity out |
| The tokens | stay in the shielded pool: no instruction of the program lets a token of a launch out in the open |

## What is hidden, and what is not

This is **confidential, not anonymous**.

| | |
|---|---|
| Hidden from the public | A market's reserves. The limit, last slot and paying address of an order. Fills inside a step, and their order. Who was paid by a fill. |
| Public | That a deposit was made, by which wallet, and of how much: an order made by deposit names its maker and its amount. That a wallet made an order of a note it holds, and when. That lamports left the pool, which wallet sent them out, to which address and how many. Every transaction, also one that failed. The valuation of a market, in steps and rounded: a trade large enough moves it for everybody to see. |
| Known to the platform | Everything. The service reads every order and every state. Whoever holds its master secret can read every market it ran. |
| Known to a trader | The true price of their own fill. |

A trade is a transaction on a public ledger. What cannot be read off it is listed above, and nothing more is
claimed. [docs/TRUST.md](docs/TRUST.md) says who can do what, and who has to be trusted for what.

## How it fits together

```mermaid
flowchart LR
  W["Wallet in a browser"]
  S["Launchpad site"]
  D["GHOST service"]
  P["Pool prover"]
  N["Node of the ledger"]
  G["GHOST program, a ring of the pool"]
  SP["Shielded pool program"]
  W -- "asks for a view, a quote, an opening" --> S
  S -- "loopback only" --> D
  W -- "signs and sends its own transactions" --> N
  D -- "reads what named the pool or the program" --> N
  D -- "asks for the pool's proof" --> P
  D -- "one transaction a fill, with both proofs" --> N
  N -- "the ledger runs" --> G
  G -- "signs with the ring's address, only after its proof verified" --> SP
```

| Part | Where | What it is |
|---|---|---|
| The program | [`engine/program`](engine/program) | The ring. Rust, one file, 426 lines. Its doors: a deposit, a wallet's own notes, a market door, a refund door. |
| The relations | [`engine/circuit`](engine/circuit), [`engine/refund`](engine/refund) | The market relation (33 public fields) and the refund relation (6). Written for the circuit tool `xark`; verified on the ledger by `xark-verifier`. |
| The verifier | [`engine/verifier`](engine/verifier) | The two verifying keys and the one call that checks a proof. No key is read from an account. |
| The service | [`engine/host`](engine/host) | `ghost-service`: reads the ledger, fills orders, pays refunds, answers at a door on loopback. Its own client for a node, its record, its journal. |
| The launchpad | [`launchpad`](launchpad) | The site: pages, server, the wallet's transactions, the operator's commands. TypeScript. |
| The gates | [`gates`](gates) | One shell file a step. Each writes the sources of its step, builds them, runs them on a local validator and checks the result with a checker that shares no code with what it checks. |

[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) goes through each part and names the files.

## What is in this repository

```
engine/         the program, the verifier, the two relations, the service, the bridge and the checker
launchpad/      the launchpad site with the GHOST engine in it
gates/          the test gates: the two newest, the tools, and every earlier one under history/
docs/           architecture, trust, status, how to verify, the notes of every gate, pictures
deployments/    what stands on mainnet, and how to check it
tools/          verify_tree.py, scan_secrets.py, export-deployment.sh
```

## Where it stands

As of 10 December 2026. [docs/STATUS.md](docs/STATUS.md) has the detail and the dates.

| | |
|---|---|
| Program on mainnet | `DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp`, 94,840 bytes, deployed in slot 477906333. The wallet `4SzSXhgfpshaubUusMSNu6ePP7Ysmi9yDyeMN37vjgr7` may replace it. |
| Its ring | Registered with the pool at `FpgJWBu2xjZSFKgTU3hSE6Wjt3HFjNuLbULo6KV3f8AJ`. **Not activated**: until the pool's governance activates it, the pool refuses everything in it. |
| The keys of the two relations | Made from a public phase-1 file and **one** part, by one person. |
| The service | Passed its gate (V68A) on a local validator, with real proofs of the pool. It has never run against mainnet. |
| The launchpad | Passed its gate (V70) on a local validator. Its pages were tested in Chrome. |
| Review | None. No audit, no review by anybody but the writers. |

## Check it yourself

### Rehearse a launch offline

With Node 22.13 or later, from the repository root, run

```bash
cd launchpad
npm ci
npm run engine:rehearse -- HAUNT 300 1.25
```

The optional arguments are the symbol, fee in basis points (200, 300 or 400) and first purchase in SOL.
The rehearsal builds eight unsigned instructions for the mint, pool interface, market creation, initial
deposit and first buy. It uses a test program address and temporary viewing keys to check that the service
can read both deposit notes and the order. The keys stay in memory and are discarded.

The JSON output models exact fills, including an extra 100 SOL buy if needed to graduate, then a sale of
half the first purchase. It checks token and SOL conservation after each fill. The example uses a service
fee floor of 30,000 lamports. Rent, network fees and the initial one-lamport deposit are outside the trade
accounting. The rehearsal signs and submits nothing. It does not create a mint on a ledger, generate the
opening proof or run a validator.

### Inspect the deployed private engine

From the same directory, run `npm run engine:preflight`. This asks the public Solana RPC for the mainnet
genesis hash and one finalized snapshot. To use your own trusted HTTPS provider, set `GHOST_MAINNET_RPC`
in the environment. The command checks the loader, program data, deployment slot, upgrade authority and
binary digest against the [mainnet record](deployments/mainnet/README.md). It checks the ring's owner,
derived address and registration, then reads the pool's permissions for activation and new tokens.

| Exit code | Meaning |
|---|---|
| 0 | The release matched, the ring was active, and the pool permitted new tokens at the reported slot. |
| 1 | Verification failed. Check the RPC and review any difference from the recorded deployment. |
| 2 | The release matched, but the ring or pool settings block a launch. The output lists the reasons. |

At finalized slot 482968509 on 18 December 2026 the recorded binary matched and new token registration
was open. GHOST still awaited ring activation by governance. Recheck for a current reading. Even a clean
result says nothing about service availability, prover and indexer support or the independent review
described in [docs/STATUS.md](docs/STATUS.md).

### Verify the source and test gates

Nothing here asks to be believed. Four things can be checked in a few minutes, and one takes hours.

```bash
# 1. Nothing in the tree is a key or a secret (Python 3.8 or later, nothing to install).
python3 tools/scan_secrets.py . --allow tools/scan-allow.txt

# 2. The sources in engine/ and the engine's files in launchpad/ are, byte for byte,
#    the ones the two newest gates wrote, built and tested.
python3 tools/verify_tree.py

# 3. The service's client for a node passes its own ten tests (Rust 1.98.1; about ten minutes the first time).
cd engine/host && cargo test --release --locked --test node_names -- --test-threads=1

# 4. The launchpad type-checks and passes its own suite (Node 22.13 or later).
cd launchpad && npm ci && npm run typecheck && npm test
```

5. **The gates.** The deep check is to run the gates themselves, on a machine with the pinned validator and
   the pool's prover. [docs/VERIFY.md](docs/VERIFY.md) says what a gate needs, what it shows, how long it
   takes, and which early steps are not in this repository.
6. **The program on mainnet.** [deployments/mainnet](deployments/mainnet/README.md) gives the commands that
   read the program and its ring from the ledger, and the digest the program file must have.

## For a reviewer

A reading order, shortest first.

1. [docs/TRUST.md](docs/TRUST.md): who can do what, on two pages.
2. [`engine/program/src/lib.rs`](engine/program/src/lib.rs): the whole program. Its first ninety lines say what
   each door lets through; the rest is the code that does it.
3. [docs/notes/engine/MARKET-DOOR.md](docs/notes/engine/MARKET-DOOR.md): what a market may do, then the two
   relations themselves, [`engine/circuit/src/lib.rs`](engine/circuit/src/lib.rs) and
   [`engine/refund/src/lib.rs`](engine/refund/src/lib.rs).
4. [docs/notes/engine/TOKENS-STAY-IN.md](docs/notes/engine/TOKENS-STAY-IN.md): the two ways a token could leave
   a ring, and how the program refuses both.
5. [docs/STATUS.md](docs/STATUS.md): what is not done, and the weaknesses that are known and not fixed.

Three questions are open with the pool's maker: the activation of the ring; a prover and an indexer of the pool
for a ring of its own; and whether a node names a transaction for an address as soon as it says that slot is
confirmed.

## Run the launchpad

```bash
cd launchpad
npm ci
npm run build
npm test
npm start                 # http://localhost:8080, once its settings are in a file named .env
```

The site's settings, and a first run step by step, are in [`launchpad/README.md`](launchpad/README.md) ("Quick
start") and in `launchpad/docs/MAINNET_RUNBOOK.md`. A `.env` file holds keys: it is never committed, and the
`.gitignore` of this repository refuses it.

`launchpad/docs/GHOST_ENGINE.md` describes the engine's part of the site, and `launchpad/docs/DEPLOY_RENDER.md`
its deployment as one web service with one persistent disk. The file [`render.yaml`](render.yaml) at the top of
this repository is the same blueprint with `rootDir: launchpad`; nobody has deployed from this layout yet.

With `GHOST_ENGINE_ONLY=YES` the GHOST engine is the site's one way to launch a token. Every page of the engine
reads from the ledger where the engine stands and says so; the launch form stays closed until the ring is active.

## Pictures

From the last run of the launchpad's gate, in Chrome, against a local validator. The markets and every figure in
them were made up by the test.

| The front page | The launch form |
|---|---|
| ![The front page on a desk](docs/pictures/the-front-page-on-a-desk.png) | ![The launch form on a desk](docs/pictures/the-launch-form-on-a-desk.png) |

| On a phone | A launch, summed up | This site's ring |
|---|---|---|
| ![The front page on a phone](docs/pictures/the-front-page-on-a-phone.png) | ![The summary of a launch on a phone](docs/pictures/the-summary-of-a-launch-on-a-phone.png) | ![This site's ring on a phone](docs/pictures/this-sites-ring-on-a-phone.png) |

More in [docs/pictures](docs/pictures), among them [a market's own page](docs/pictures/the-market.png).

## What is open

- **An independent review.** Of the relations, the program, the service and the launchpad. There has been none.
- **The keys.** A key with one part can be forged under by whoever added that part, if they kept their random
  numbers. A setup with several independent people is open.
- **The right to replace the program.** One wallet holds it. Whoever holds it can replace the program with any
  other, and with that take what its markets hold.
- **Activation of the ring.** The pool's governance decides it.
- **A rehearsal on a real network.** Every run so far was on one validator on one machine. The service has not
  met a real node, a fork, load, or another writer on the ledger.
- **Where the service runs.** It needs a machine with a disk that stays, and a prover for the pool's proofs.

[docs/STATUS.md](docs/STATUS.md) keeps the whole list.

## Licence

[Apache License 2.0](LICENSE). See [NOTICE](NOTICE) for what is and is not part of this repository.

To report a weakness, see [SECURITY.md](SECURITY.md). Please do not open a public issue for one.
