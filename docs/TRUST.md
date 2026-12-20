# Who can do what

This is the list a reader should hold every other document against. It says what the program enforces, who has
to be trusted for what, and what nothing here protects against. Where a sentence comes from a gate's notes, the
notes are named; they are in [notes/](notes/).

## What the program enforces

A market's address owns its two reserve notes and every order made out to it. That address has no key. It signs
only inside the program, for one transaction of the shielded pool, after a proof of one of two relations has
verified for exactly that transaction and exactly the state the program stored.

The **market relation** allows five things, and no sixth (`MARKET-DOOR.md`, section 3):

| | spends | makes |
|---|---|---|
| open a market | the supply note, the one-lamport note | base reserve, quote reserve |
| fill a buy order | both reserves, the order | both reserves, tokens to the order's address |
| fill a sell order | both reserves, the order | both reserves, lamports to the order's address |
| pay the platform its fees | both reserves | both reserves, lamports to the platform's address |
| pay the creator her fees | both reserves | both reserves, lamports to the creator's address |

There is no operation that adds liquidity, removes liquidity, pauses a market, changes a fee, changes who is
paid, or cancels an order.

The **refund relation** allows one thing: after an order's last slot, the whole order goes back to the address
the order names. It needs no key of the market and no state of the market, and it cannot reach a reserve.

A wallet's own notes move through one more door, and that door lets no token of a launch out in the open and
marks no output for the pool's default ring (`TOKENS-STAY-IN.md`). Lamports may leave.

The program holds no operator key, no administrator, no pause, no fee switch and no fallback path
(`engine/program/src/lib.rs`, its first lines).

## Who has to be trusted, and for what

### Whoever may replace the program

On mainnet one wallet holds the right to replace the program. A program at this address *is* the ring, so
whoever can replace it can replace its rules, and with that take everything its markets hold. Until that right
is given up or put under several keys, every other statement in this document depends on that wallet.

### Whoever made the keys

A proof is checked against a verifying key. The keys of the two relations were made from a public phase-1 file
and one part, added by one person. A key with one part can be forged under by whoever added that part, if they
kept their random numbers; and whoever can forge under the keys can take everything a market holds
(`V64-YOUR-PROGRAM.md`, `V63B-KEYS-AND-CURVE.md`). The tool that adds a part is [gates/tools/ghost-keys.sh](../gates/tools/ghost-keys.sh).
A setup with several independent people has not been made.

### The shielded pool, its governance and its prover

GHOST is a ring of a pool it did not write. It relies on the pool's program, on the pool's own proofs and on
the pool's rules for rings. The pool's governance activates a ring and can switch one off.

A proof of the pool is made by the pool's prover. Whoever makes that proof is handed everything about the notes
it spends and makes. The local rehearsals used a prover on the same machine.
The [hosted test](HOSTED_ROUTES.md) sent only deterministic synthetic inputs
to the attested prover. No real order or wallet witness was sent.

### The platform, which runs the service

The service reads every order and every state of every market it runs: whoever holds its master secret can
read all of it.

**It can** choose which orders to fill, in what sequence, and when; decline an order, which then lapses and is
paid back; and decide when fees are paid out.

**It cannot** take anything out of a reserve except by a fill at the pool's price; pay a fill, change or a fee
to another address; fill past a limit or after a last slot; change a fee or the split; stop or redirect a
refund; or replace a market's pool key after the first move (`MARKET-DOOR.md`, section 6).

Two things follow, and both are stated in the notes as limits:

- **Sequence.** The relation fixes the price given the state. It does not fix the order of fills. Whoever
  sequences them can place its own orders around another's, inside that order's limit. The limit is the
  trader's protection; a rule on sequence is not written.
- **If the service stops**, orders are not lost: after their last slot they come back, by a refund that needs
  no key. Fees stay owed inside the pool until a service with the market's key pays them. A lost pool key stops
  a market for good.

### The node the service asks

Everything the service knows of the ledger it is told by a node. It proves against what it was told, and a
proof against a ledger that is not the real one is refused by the real one. When it reads by names it holds its
tree against the pool's tree account at every look, and asks again for the names of the last 100 slots; a node
that left a transaction out or named one late is found out, and the service goes back (`LEDGER-BY-NAMES.md`).
A name that comes later than that, and that made no leaf, is not found.

### The site

A page signs for the program the site names, as with any site. A wallet reads what it signs. The site hands the
public one view of each market, in steps and rounded; it never hands out the service's status or a turn.

## What a trader has to get right

No relation can repair these afterwards (`MARKET-DOOR.md`, section 4): the last slot must be a slot; the address
to pay must be one its owner can spend from; the order must go to the market of the right token; the service
must be given the address the order commits to; and the blinding of the order note must be random, because it is
the key to what the trader is paid.

An order cannot be cancelled before its last slot. Until then only a fill can spend it, afterwards only a refund.

## What nothing here shows

- That any of the above holds on a real network. Every run was on one validator on one machine.
- That the relations say what they are meant to say. No independent review has read them.
- That the pool behaves on mainnet as the pinned copy of its program did in the runs.
