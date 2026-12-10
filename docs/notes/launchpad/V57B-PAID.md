# V57B: what a wallet was paid

LOCAL TEST ONLY. Nothing is deployed. The only keys that sign are the run's test wallets and the service's test
key, and what they sign goes to validators on this machine that this gate starts and stops.

## 1. What this gate is

V57A made your service take a token's number from the pool. This gate is the launchpad's side of that, and the
thing it was for: a buyer sees what she bought.

A token launched through the page gets its number from the pool. Your service reads the number from the pool's
own account. A wallet reads what the market paid it, straight from the ledger, and the page shows it.

It takes the place of V56B. It runs everything V56B ran, on the engine of V57A, and its patch holds everything
that one's patch held.

The gate never writes to your repository. It works on a copy inside its own folder and leaves a patch. Its
three ledgers and the service's work are in that folder. The validator and the service are stopped when the
gate ends, however it ends. It runs no browser.

## 2. What was added since V56B

Two new files, and sixteen of V56B's changed. With V56B's: 32 new files, and the same five lines in two of
yours.

`ge/` stands for `ghost-engine`.

| File | What it is |
|---|---|
| `shared/src/ge/notes.ts` (new) | Reads the pool's instruction and the pool's event out of a transaction |
| | Marks every output as one to try, and hands them to the pool's SDK |
| `tests/ghost-engine-notes.test.ts` (new) | On paper, and against the run of V57A |
| `shared/src/ge/flows.ts` | `paid()`: what a market paid a wallet. A ledger answers two questions more |
| `shared/src/ge/mint.ts` | The pool's number for a token, read from the pool's own record |
| `web/src/ghost-engine-wallet.ts` | Asks your relay those two questions, and hands the flows the wallet's keys |
| `web/ghost-engine.html`, the page, its helpers | A section: "What this market paid you" |
| `tests/ghost-engine-run.ts`, `-pool.ts`, `-stand.ts` | They take a candidate of V57A |
| `tests/ghost-engine-mint`, `-flows`, `-http`, `-web`, `-launch` | The new numbers, and the new reading |
| `docs/GHOST_ENGINE.md` | Says all of this, and what is still missing |

**How a wallet reads what it was paid.** An output of your ring does not name its recipient, so no wallet of
the pool's own making shows these notes (V57A's notes, section 5). The launchpad's wallet does three things:

1. It asks a node for the newest transactions that name the market's account, ten at a time, and for each of
   them as the node has it. Every delivery of your service writes to that account.
2. In each it looks for a transact of the pool, with the event the pool itself recorded beside it. The event
   says where in the pool's tree the outputs went. An event that anything but that transact called is passed
   over: anybody can call the pool's event instruction with bytes of their own.
3. It marks every output as one to try and hands them to the pool's SDK, with the pool's number for the token.
   The SDK opens what the wallet's viewing key opens, holds each note against the commitment on the ledger,
   and derives its nullifier.

**Nothing is sent, nothing is signed, and your service is not asked.** The node learns that somebody reads this
market's transactions, as anybody may. It does not learn which outputs opened.

**Your relay needed no change.** It already passes on both questions, and serves ten entries of a history in
one answer. The flows ask for exactly ten. A test fails if either side moves.

**The two SDKs of the pool look for a wallet's outputs in different ways.** The JavaScript one goes by the tag
an output is published with; the Rust one by the viewing key inside the output's bytes. `notes.ts` sets both.

## 3. What the run shows

Everything V56B showed, on the engine of V57A: the tests on paper (107 now), the 21 transactions on the first
ledger, the market of V56A with your service on the second, the flows on the third.

**New, on paper, against the run of V57A.** That run is on your machine, with the released pool program and
real proofs.

- Every transact of the run's ring is read from the bytes the run kept: 32 of them, 73 outputs. Each output is
  the leaf the run wrote down, in its place.
- Each of the run's ten wallets reads them with the pool's SDK for JavaScript and its own viewing key. It finds
  what it found with the pool's SDK for Rust when the run ended: the same 27 notes, of the same tokens, at the
  same places in the tree, the same 21 of them unspent.
- Left as the ring made them, the same transactions hold nothing for anybody.
- A note whose number the registry does not hold is left out, and the number is said.

**New, on the third ledger.** The ledger is the one the run of V57A starts with, with the pool's one switch on.
Its pool has numbered three tokens, so the two launched tokens get the numbers 5 and 6.

| Who reads | What she finds |
|---|---|
| The buyer with a shielded keypair, after her fill | One note of the launched token |
| | For exactly what the launchpad's arithmetic says the fill gives |
| The buyer with a wallet extension's keys, after hers | The same, with either way of making her keys |
| The creator, after she asked for her fees | One note of lamports, for exactly the fees the two fills owe her |
| The maker of the order that was left alone | Nothing |
| Everybody else, in the same transactions | Nothing |
| Anybody, with the outputs left as the ring made them | Nothing |

A note names its token by the pool's number. Your service read that number from the pool's record when it read
that the market was created. Had it written any other, the buyers would have found nothing.

**Then the gate looks for itself.** For each of the three notes the wallets found, it asks the validator for
the transaction that made the note and reads the pool's instruction with a reading of its own, in Python, which
shares nothing with the launchpad's. The note has to be an output of that instruction, at the place the pool's
event gives it, in one of the three transactions your service's wallet paid for.

### What this showed that you should know

**1. A buyer needs no indexer to see what she bought.** A node is enough. So the letter to Helius does not have
to ask for an indexer of your ring for this. What it does have to ask stays: that the pool's governance
activates your ring, and how the pool's switch stands on mainnet.

**2. The reading goes by market.** A wallet looks at the transactions of a market it names. To show somebody
everything she holds, the page needs a list of the engine's markets, which is not built.

**3. "Unspent" is as far as was read.** A note is shown as spent when one of the transactions that were read
spent it. Nothing in the launchpad spends a note of your ring yet, so nothing can be missed today. Before
selling is built, the reading has to ask the ledger for each note's nullifier.

**4. One look reads the market's newest fifty transactions.** That is five questions for its history and one
for each transaction, through your relay, which allows a visitor 600 a minute. A busy market moves an old
payment out of that window. `paid()` can read back from the slot an order landed in; the page does not yet.

**5. The page's new section was pressed by a browser once, in my sandbox,** like the rest of the page. No test
of this gate runs a browser. A picture came with this gate.

**6. The launchpad is the wallet for these notes, and nobody else's is.** That follows from keeping the
recipient out of the outputs (V57A's notes, section 6, point 2). It is yours to decide, and this gate is built
on your current answer.

## 4. What it does not show

- **A note of your ring being spent.** A sale, a withdrawal, an order from shielded notes and a refund all need
  a proof from the wallet. None is built.
- **A browser on your machine, and a wallet extension.** As before.
- **A market with a long history.** The third ledger's market has five transactions.
- **A note that a transaction outside the reading spent.** See 3 above.
- **Your server as a whole, a market that completes its curve, a service that runs by itself.** As before.
- **The switch on mainnet.** As before: `npm run doctor` reads it.
- **A real network, real funds.** As before: test keys, local validators.

## 5. What is not built

- **Spending what was bought.** Selling, taking a note out of the pool, an order from shielded notes, a refund.
  All need the pool's prover from JavaScript. This is the next stage, and it is the one that makes the buy
  button safe to offer: until an order can be paid back, a buyer's lamports can be stuck in an unfilled order.
- **Asking the ledger whether a note is spent.**
- **A list of the engine's markets,** and with it everything a wallet holds, on one page.
- **Your listings, and a real network.** As before.

## 6. What is yours to decide

New with this gate:

1. Whether the page looks by itself after an order, or only when its button is pressed. Now: the button.
2. How far back one look reads. Now: the market's newest fifty transactions.

Still open from V57A (two) and from V56B (eight). The one that matters most for what comes next is V56B's
fourth: who proves a refund, the maker in her browser or the service for her. Selling has the same question.

And whether this patch goes into your repository. Read it first. It replaces the patch of V56B.

## 7. What is in the candidate

- `repo/`: the copy of your repository with the new files in it, without `node_modules`, `.git`, build output
  and `.env` files. No `.env` file was read or copied.
- `ghost-engine-v57b.patch`: everything that was added and changed, 34 files. It was applied to a second fresh
  copy of your repository and gave exactly the files that were tested.
- `GHOST_ENGINE.md`: the document the patch adds to `docs/`.
- `host/`, `circuit/`, `refund/`, `bin/ghost-service`: the sources of the service, copied from the run of V57A,
  the build of the market relation, and the service as it was built here and run.
- `service/`, `launch/`: the service's work folder on the second ledger and on the third, each with its
  journal, its record of the ledger, its application proofs and `service.stderr.txt`. `master.txt` in each is
  the run's test master secret, which is no secret.
- `accounts-open-pool/`: the starting accounts of the third ledger.
- `evidence/launch-notes.tsv`: the three notes the wallets found: whose, of what, how much, the place in the
  pool's tree, the commitment, the slot and the transaction.
- `evidence/tests-against-the-run.*`, `tests-on-the-ledger.*`, `tests-with-the-service.*`,
  `tests-of-the-flows.*`: the four test runs, each by name, as text and as the report the gate reads.
- `evidence/ledger-transactions.tsv`, `service-transactions.tsv`, `launch-transactions.tsv`: what was sent to
  each ledger, by signature.
- `evidence/open-pool.txt`: what the helper said when it turned the pool's switch on.
- `evidence/verify-service-*.txt`, `verify-launch-*.txt`: the circuit tool on each proof of the service.
- `evidence/build-service.txt`: the build of the service.
- `evidence/ledger.*`, `ledger-service.*`, `ledger-flows.*`: each validator, what it said, and the genesis of
  its ledger. The ledgers themselves were removed again but for their genesis files.
- `evidence/tests-whole-suite.*`, `typecheck-node.txt`, `typecheck-web.txt`, `web-build.txt`: your own checks.
- `evidence/repository-as-copied.sha256`: every file of the copy before anything was added.
- `evidence/v57b-results.sha256`: seals the candidate.
