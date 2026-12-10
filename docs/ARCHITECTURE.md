# How GHOST is built

Five parts. Each has a folder, and each was tested by a gate whose notes say what it does and what it does not
show. This document names the files; [TRUST.md](TRUST.md) says who can do what.

1. [The shielded pool](#1-the-shielded-pool-and-its-rings), which GHOST did not write
2. [The program](#2-the-program), which is a ring of that pool
3. [The two relations](#3-the-two-relations), which say what a market may do
4. [The service](#4-the-service), which fills orders
5. [The launchpad](#5-the-launchpad), which is what a visitor sees

Then [a launch](#a-launch-step-by-step), [a purchase](#a-purchase-step-by-step) and [an order that comes back](#an-order-that-comes-back).

## 1. The shielded pool and its rings

Solana Privacy Rings is a shielded pool: a program that holds tokens and lamports as *notes*. A note has an
owner, an asset, an amount and a blinding, and only a commitment to it is on the ledger. Notes are spent with
zero-knowledge proofs of the pool's own circuits.

A *ring* is a program that registers with the pool. Every note that carries a ring's id moves only in a pool
transaction that the ring's address has signed. So a ring is a program that decides which of its notes may
move, and when.

GHOST is a ring. It uses the pool's SDK from crates.io (`spr-*`, version 0.10.0) and from npm, and the pool's
own prover for the pool's proofs. No code of the pool is in this repository. In every test the pool is the
program file the first gate pinned by its SHA-256; the gates carry that pin forward.

## 2. The program

[`engine/program/src/lib.rs`](../engine/program/src/lib.rs). One file. Revision 7.

A market is the account at `[b"ghost-v49-market", mint]`: one market a mint. The account holds a commitment to
the market's state, its phase, its version, the two reserve notes, a commitment to its key, and an encrypted
checkpoint.

Instructions, by first data byte:

| | | |
|---|---|---|
| 1 | register | The pool's `create_ring_config` for this program, with a ring authority of zero. |
| 2 | deposit | The pool's `ring_deposit`. How a public wallet makes an order, and how a creator brings in the supply. |
| 3 | transact | The pool's `ring_transact` for a wallet's own notes. Refused if it moves a token in the open (7405) or marks an output for the pool's default ring (7406). |
| 4 | create market | By whoever holds the mint authority of a mint with the whole fixed supply. The authority is given up in the same instruction. |
| 5, 6, 7 | stage begin, write, cancel | A payload that does not fit an old-format transaction is staged first. |
| 8, 24 | market door | The market's address signs one pool transaction, after a proof of the market relation verified. 24 carries its payload in the same transaction. |
| 9, 25 | refund door | The market's address signs the pool transaction that pays an order back, after a proof of the refund relation verified. |

The statement of a market proof is not taken from whoever delivers it. The program writes it: the config, the
version, the phase, the state hash, the two reserve notes and the key commitment are the ones in the market's
account; the two new reserve notes and the private transaction hash are read from the pool transaction it is
about to sign. After the pool returns, the account holds the successor.

The opening of a market is taken only from the creator's own wallet. After that the door asks for no signature,
only for the proof: anybody may deliver one.

**Two builds.** The source in `engine/program` is the build the engine's gates test: its address is `[84;32]`,
its verifying keys come from a seeded setup anyone can forge under, and it refuses to compile without the
feature `local-insecure-test-only`. The program on mainnet is the same source with a few lines changed: the
guard is gone, and it names its own address, the field of its own ring, the platform's address, and the kind of
setup its keys must come from, which is one made in parts. The launchpad's gates make that build and write every
changed line out (`docs/notes/launchpad/V64-YOUR-PROGRAM.md`);
[deployments/mainnet](../deployments/mainnet/README.md) says what is recorded of it.

The verifier is [`engine/verifier`](../engine/verifier): the two verifying keys, compiled in, and one call to
`xark-verifier`. A proof on the wire is 256 bytes and then its public fields.

## 3. The two relations

[`engine/circuit/src/lib.rs`](../engine/circuit/src/lib.rs) and [`engine/refund/src/lib.rs`](../engine/refund/src/lib.rs),
written for the circuit tool `xark`.

**The market relation** (33 public fields) is the launch profile as a rule on notes. It opens a market, fills a
buy or a sell order at the market's price, or pays one of the two fee ledgers. It fixes:

- the price, from the state alone: a curve from a valuation of 30 SOL to one of 420 SOL, and a pool after that;
- the fee and its split;
- that a fill takes the whole order, pays no worse than the order's limit, and lands no later than its last
  slot;
- that the note a fill pays belongs to the address the order commits to;
- that every note of the transaction is a note of this ring.

**The refund relation** (6 public fields) proves that the note spent is an order of this market, that its last
slot has passed, and that the one note made holds the same amount of the same asset and belongs to the address
the order names.

An order note is a note of the ring whose owner is the market's address and whose ring data hash is

    Poseidon("GHOSTORD", side, limit, last slot, nonce, Poseidon(owner hash, viewing key hash))

`docs/notes/engine/MARKET-DOOR.md` is the full description.

## 4. The service

[`engine/host`](../engine/host). One binary, `ghost-service`, made of four files that are compiled together:

| File | What it is |
|---|---|
| `src/core.rs` | What any client of GHOST shares: wire formats, notes, the launch profile's arithmetic, witnesses, calls to the provers. |
| `src/node.rs` | The service's own client for a node of the ledger. Plain JSON-RPC over HTTP, eight kinds of question. |
| `src/door.rs` | The front door: HTTP on loopback. `/market`, `/quote`, `/opening`, `/register`, `/claim`, `/status`, `/work`. |
| `src/service.rs` | The service: what it reads, what it does in a turn, its record and its journal. |

It is given one master secret, in a file nobody but its owner can read. From it the service derives its own key
pair and every pool key of every market it opened. It keeps a record of what it read of the ledger and reads
nothing twice.

In a turn it reads what the ledger confirmed since it last looked; pays a fee ledger somebody asked for; or
fills the oldest order it can read that the rules accept now; or, with nothing else to do, pays back an order
whose last slot has passed. One delivery a turn: the market's proof from the circuit tool, the pool's proof
from the pool's prover, and one transaction that carries both.

**How it reads the ledger** (`docs/notes/engine/LEDGER-BY-NAMES.md`). It asks its node which transactions named
the pool or the program, and reads those. It does not take the node's word: at every look it holds the tree it
has built against the pool's tree account, and asks again for the names of the last 100 slots. If a transaction
was left out or named late, it cuts its record back, ends with status 4, and at its next start reads every
block of that stretch.

**What the public is shown.** One number a market: what the whole supply is worth at the market's price, fixed
every so many slots and rounded to a few digits. A quote is made from that number and from nothing else.

## 5. The launchpad

[`launchpad`](../launchpad). A site in TypeScript: pages (`web`), a server (`server`), what both share
(`shared`), the operator's commands (`ops`) and the tests (`tests`).

The engine's part of it is under `shared/src/ghost-engine/`, `server/src/ghost-engine*.ts`,
`web/src/ghost-engine*.ts` and `web/src/pages/ghost-*.ts`. `launchpad/docs/GHOST_ENGINE.md` goes through it
file by file. The server passes on to the public what the service hands out, and nothing else of it; the list
of markets is read from the ledger by the site's own node, with or without the service.

A page reads from the ledger where the engine stands: whether the program is at its address, who may replace
it, and whether its ring is registered and active. Every page of the engine says it, and the launch form stays
closed until the ring is active.

The launchpad repository is older than the engine and also holds launches on Meteora curves and an earlier
program for public native markets. With `GHOST_ENGINE_ONLY=YES` those are closed and the engine is the one way
to launch.

## A launch, step by step

Three transactions, each signed by the creator alone.

1. **The token.** The mint, the whole supply minted to the creator, and the pool's own account for the token.
2. **The market, with its supply.** The instruction that creates the market and the deposit of the two notes it
   is created for, in one transaction: both or neither. Creating the market takes the ability to mint away from
   the creator, for good.
3. **The opening.** The service makes it, with its proof, when the site is asked for it. The creator sends it.

## A purchase, step by step

1. The page asks the site for an estimate, made from what is shown of the market.
2. The wallet sends one transaction: a deposit into the ring that makes an order note for the market's address.
   Its limit is the estimate and a tolerance the buyer chose.
3. The service reads the order, fills it at the market's true price if that is within the limit, and delivers
   one transaction through the market door. The tokens are paid to the buyer's shielded address as a note.
4. The wallet reads what it was paid from the ledger, with its own viewing key.

## An order that comes back

When an order's last slot has passed and nobody filled it, the service pays it back by itself, whole, to the
address the order names, through the refund door. The maker can do the same without the service, with what her
wallet kept of the order.
