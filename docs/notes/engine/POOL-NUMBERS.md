# V57A: the number of the pool

LOCAL TEST ONLY. Synthetic keys, two seeded verifying keys, a local validator made for this run. Never deploy.

## 1. What this gate is

V56B launched two tokens through the launchpad's page, and its last line said that the pool numbered them 2
and 3. Your service had written other numbers into the notes it paid out. Nothing in V56B depended on that
number, so it passed. This gate makes the service use the pool's number, and shows a wallet reading what it was
paid.

It is an engine gate. It runs the whole run of V54B again, transaction for transaction, with the changed
service. Its candidate takes the place of V54B's as the engine the launchpad's gates start from.

Looking into it corrected something I told you. A wallet of the pool's own making does not find a note of your
ring whatever the number is, and that is by the engine's own design. Section 5 says what a wallet has to do.

## 2. What changed

**The number.** In the encrypted part of a note, the token stands as a small number instead of its mint. The
pool gives every mint it registers a number and keeps it in an account of its own. The pool's SDK resolves the
number of a note through that registry. SOL is 1; tokens are numbered from 2 in the order they were registered.

Up to V54B the ledger of these gates had no registry at all. The service and the test agreed on a number of
their own: the first byte of a mint. That was a shortcut of the tests, and I left it in the service.

| What | Before | Now |
|---|---|---|
| The ledger at the start | 23 accounts, no registry | 27: the pool's record of each mint, and its counter |
| The numbers | 71, 72, 73: the first byte of each mint | 3, 4, 2: as a pool numbers them; the next would be 5 |
| The common code | takes the first byte | takes the number it is given (2 places changed) |
| The service | never asks | asks its node for the registry account of a market's mint (11 places) |

**When the service asks.** Once for every market, when it reads that the market was created: from its node, or
from its own record in a later life. If the pool has not registered the mint yet, the market has no number: nothing
of its token can be deposited, it cannot be opened, and no note names it. The service asks once more when it
reads that the pool was asked to register that mint.

**What the service takes for a number.** The account at the address the pool derives for the mint, if the pool
owns it and it names that mint. Anything else at that address is no registration. This is the check the pool's
own SDK makes.

**What did not change.** The program, both relations, the service's client for a node, its front door, the lines
that put its binary together, its record of the ledger, its doors and how it is started. The launchpad's client
talks to it as before. The number is not in the record: a later life asks for it again, one question a market.

## 3. What the run shows

Everything V54B showed, again: three markets, 18 orders of which 13 are filled and 5 paid back, 75 transactions
of which 12 fail on the ledger as they must, the service stopped and started ten times, its record cut off, a
false record refused, an indexer that lies. The checker predicts the 184 answers and 26 turns as before.

New:

- **The service asked for the registry 24 times.** Three times in each life that read of the three markets: six
  lives of one copy, one of another, and the copy on the false record. The copy that began with the tree as the
  ledger held it knows no market, and asked for none. Every answer was 3, 4 and 2. The checker says for each
  life which registry accounts it must have asked for, and holds what the relay wrote down against that.
- **Every note the service paid carries the pool's number.** The test's own scan of each payment would stop the
  run otherwise: a note under another number is nobody's.
- **Every wallet read the ring with the pool's SDK.** At the end each of the ten wallets read the 32
  transactions of the ring with the SDK and with the registry as the ledger held it.
  - Left as they stand, the SDK found nothing in them for anybody.
  - With the wallet's own viewing key tried on every output, it found the 27 notes the run paid: 17 in SOL, 6
    and 4 in two tokens under the numbers 3 and 4. Each has the amount and the nullifier the test computed, and
    the SDK agrees with the test on which 21 are still unspent.
- **The checker holds all of it against its own arithmetic.** It derives the registry's addresses itself, holds
  the four new starting accounts to the pool's layout byte for byte, and holds the table of what the wallets
  found against the notes it computed.

## 4. What it does not show

- **The pool registering a token while the run goes on.** Here the registry is put in place at the start, like
  the pool's vaults. V56B showed the released pool program registering two tokens on your machine. The next
  launchpad gate puts the two together: a launched token, numbered by the pool, read by this service.
- **A market created before its mint is registered.** The service has a path for it, and no run takes it.
- **An order made of shielded notes by the JavaScript SDK.** The orders from shielded notes of this run are
  made by the test, in Rust, with the same numbers.
- **Deposits read with the SDK.** The reading covers what transactions of the ring paid. A deposit carries the
  ring's own framing, which the test reads itself, as before.
- **The JavaScript SDK at all.** The reading is done with the Rust SDK, version 0.10.0.
- **The mutants and the faults of V54B, again.** V54B's 118 mutants, its 112 faults and the 896 altered candidates
  of its checker were made for V54B's sources. Its mutant runs stood at 77 of 118 when I began this gate, none of
  them unexpected, and its fault matrix had not started. For this gate I ran what section 7 lists: the changed
  lines and the new checks, not the rest again.
- **A real network, an indexer of the pool, real funds.** As before.

## 5. What follows for a wallet

An output of your ring does not name its recipient. Where the pool's own encoding carries the recipient's viewing
key in the clear, the engine has written the transaction's key since V50A, so that nobody can tell from an
output whom a market paid. The pool's SDK passes over an output that does not carry a key of the wallet it reads
for. So no wallet of the pool's own making, and no indexer that serves such wallets, will show a GHOST note.

A wallet for GHOST does three things:

1. It gets the transactions of the ring it may be paid in.
2. It writes its own viewing key into each output, where the ring left the recipient out.
3. It hands them to the pool's SDK with the pool's registry. The SDK decrypts what is the wallet's, resolves the
   number, checks the commitment against the ledger, and derives the nullifier.

That is what the test does at the end of this run, and it is what the launchpad's wallet has to do in the
browser. Step 1 is the open part:

- **For an order the wallet made**, it knows what to look for. The outputs that pay an order carry tags the
  order implies, and the maker can compute them. She needs no scan of the whole ring.
- **For a creator's fees**, the tag is the service's own. The creator has to try every payment of fees of her
  market, or be told which transaction paid her.

## 6. What is yours to decide

1. **Whether the service should tell a creator which transaction paid her fees.** It knows. It would be one more
   answer at its door, and it would save her wallet the search. It tells nobody anything the ledger does not
   show to her already.
2. **Whether the recipient stays out of the outputs.** It is the reason no standard wallet sees a GHOST note. I
   would keep it: it is what "the address an order pays is not public" rests on. But it means your launchpad is
   the wallet for these notes, and nobody else's is.

Still open from the launchpad's gates: the eight points of section 6 of FLOWS.md.

## 7. What is in the candidate, and what was run against this gate

- `host/src/core.rs`, `host/src/service.rs`: the two changed sources. `reference/v54b/` holds V54B's, and the
  checker writes out every change between them.
- `host/src/node.rs`, `host/src/door.rs`, `host/src/bin/ghost-service.rs`: V54B's, taken and pinned.
- `host/tests/signed_service.rs`: the test. `check.py`: the checker. `bridge.py`: the bridge, V54B's lines.
- `genesis/accounts.tsv`: the 27 starting accounts. `snapshots/wallet-scan.tsv`: what each wallet found.
- `evidence/service-*.asked.txt`: what each copy of the service asked its node, the registry among it.
- `evidence/gate-status.json`, `evidence/postcheck.txt`: the checker's status and what it said.
- `evidence/v57a-results.sha256`: seals the candidate.
- Everything else is as in V54B's candidate, and `SUITE.md` still says what that is.

Run against this gate in my sandbox, where the pool's proofs are stand-ins:

- **Ten changes to the changed lines**, each put into the service or the common code and taken through the whole
  run and the checker. Six must be noticed, and were: the service taking the first byte of a mint again; not
  asking for the number when it reads a block, or when it reads its record; listing a market without the number
  it was told; opening a deposit without it; and the common code taking the first byte whatever it is given.
  That last one is the state of V54B, in which the service and the test agreed with each other. The whole run
  passed with it, and the reading with the pool's SDK stopped it: "a note names a number the pool's registry
  does not hold".
- **Four of the ten this run cannot notice**, and did not: an answer of the node that is older than the block
  (the node here is never behind), a registry account the pool does not own, or one that names another mint
  (there is none on this ledger), and a market without a number among the assets the service reads (there is
  none in this run).
- **Twenty altered candidates.** The checker was given a passed candidate with one thing altered: a note the
  wallets found under another number, left out, with another amount, or wrongly unspent; a question for a
  registry account missing, doubled, or answered with another number; another number in the registry or the
  counter at the start; one of the changed sources changed again. It stopped at each.
- **The gate itself** in five kinds of shell, and made to stop on purpose: without a prover, with a prover that
  lists another key, with V54A's candidate in place of V54B's, with a V54B candidate that lost its list of
  earlier candidates or one line of it, that has a sealed file changed, or that holds another service; with a
  number of ticks it does not take; and with each of the six sources it writes edited by one character.
