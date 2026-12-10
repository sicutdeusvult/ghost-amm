# V61B: every order says what became of it, and a wallet buys from inside the pool

LOCAL TEST ONLY. Nothing is deployed. The only keys that sign are the run's test wallets and the service's test
key, and what they sign goes to validators on this machine that this gate starts and stops.

## 1. What this gate is

V60B passed on your machine. Lamports left the pool with real proofs, five times, for 176540 to 207600 of the
320000 units each asks for. The released pool failed both transactions that were changed after they were
proved. And the wallet whose keys are derived from one signature had its proofs made and its sale filled.

This gate adds two things. Neither needed a decision of yours, and neither changes the engine. It is the
engine of V58A, and the gate takes the same candidate of V58A that V60B took. It takes the place of V60B: it
runs everything V60B ran, and its patch holds everything that one's patch held.

**What became of an order.** Until now the page listed an order as "good until slot ..." for ever. A buyer with
two orders of one size could not tell which had come back. Your service has published what it takes all along:
every note it pays an order, in a fill or in a refund, goes out under a tag made of that order. The launchpad
now makes those tags again and finds the payment. It tells of each order: filled, paid back, waiting, or
lapsed. It needs no key for that, opens nothing, and does not ask your service.

**A purchase from inside the pool.** What a sale brought could be taken out, and could not be used to buy
again without leaving the pool first. Now a wallet buys with a note of SOL it holds in your ring. No lamport
of the order stands on the ledger.

The gate never writes to your repository. It works on a copy inside its own folder and leaves a patch. Its
three ledgers and the service's work are in that folder. The validator and the service are stopped when the
gate ends, however it ends. It runs no browser.

**One step is new to the released pool program: a purchase made of a note that the launchpad states.** Your
prover has proved five such statements of your old run on paper, in V59B and again in V60B, and no pool
verified those. Your machine has run sales, which are the same transaction with a note of the token. In my
sandbox a stand-in takes the hash of the statement for its proof, so I could check the statement and not the
proof. If the step stops on your machine, the gate prints what the SDK, the prover or the node said. Paste
that back.

You answered V60B's question while this gate's checks ran: tokens stay in. Nothing in this gate changes for
that. The engine it runs on is still the engine of V58A, which lets tokens out: section 6.

## 2. What was added since V60B

One new file, and eight of V60B's changed. With V60B's: 36 new files, and the same five lines in two of yours.

`ge/` stands for `ghost-engine`.

| File | What it is, or what changed |
|---|---|
| `shared/src/ge/fate.ts` | New. The tag of an order's payment, and the transaction that carries it |
| `shared/src/ge/flows.ts` | `whatBecame()`. `buyWithNote()`. A purchase and a sale hand back their order's note |
| `shared/src/ge/order.ts` | The note of a public order, made again from what its maker kept |
| `web/src/ghost-engine.ts` | A kept order's terms and note made again; a fate in words; one look reads once |
| `web/src/pages/ghost-engine.ts` | "Look on the ledger" writes after each kept order what became of it |
| `docs/GHOST_ENGINE.md` | Says how a fate is told and what a purchase from inside the pool is |
| `tests/ghost-engine-notes.test.ts` | Six tests of fates: five on paper, one against your run of V58A |
| `tests/ghost-engine-flows.test.ts` | Three tests of `buyWithNote()`, on paper |
| `tests/ghost-engine-web.test.ts` | Two tests of what the page does with a kept order |
| `tests/ghost-engine-launch.test.ts` | Two new steps on the third ledger, and two readings in older steps |

Nothing changed in your server or in the engine.

**How a fate is told.** A maker keeps three things of an order: its terms, the shielded address it pays, and
the commitment of its note, which is what the pool appended to its tree for the order.

1. The tag of what the order is paid is 31 bytes of SHA-256, after a zero byte, over your service's own words,
   the 25 bytes of the terms, the 99 bytes of the address and the commitment. A count goes in last: a fill of a
   purchase can pay a second note, change, and that has the second tag.
2. `whatBecame()` reads the market's transactions, as `paid()` does, the oldest first.
3. A transaction counts if it went through the engine's market door or its refund door and did not fail.
   An output counts if the pool itself recorded it for a transaction of your ring.
4. The oldest transaction that carries a tag of the order paid it. Through the market door: filled. Through the
   refund door: paid back.
5. Where nothing carries one: waiting, while the order's last slot has not passed, and lapsed after.

Neither the terms nor the address are public, so nobody else can make an order's tag before your service
publishes it. Once it is public anybody can copy it into a transaction of their own. That changes no fate: a
copy does not go through one of the two doors, and the oldest transaction counts.

**What the page does.** When a wallet presses "Look on the ledger" for a market, the page reads that market's
newest fifty transactions once. From them it shows what the market paid the wallet, as before, and now it
writes after each order the browser kept for that market what became of it. It makes the order's note again
from the lamports, the terms and the blinding it kept. So orders that were kept before this gate get a fate
too: nothing new has to be stored.

**How a purchase from inside the pool is made.** `buyWithNote()` takes a note of SOL the wallet found with
`paid()`, and a number of lamports: some of the note or all of it. From there it is a sale with the sides
changed. This site says what the lamports would buy, and the limit is that estimate and a tolerance. Your
service is told the wallet's shielded address. The note becomes two: the order's, which is the market's, and
the rest, which is the wallet's again. The wallet signs the digest and has the pool's prover make the proof.
One instruction goes through the engine's door for a wallet's own notes, with the seven accounts of a sale.
Your service fills the order and pays the tokens as a note.

All it costs the wallet in the open is 10280 lamports: the fee, and what the pool takes.

## 3. What the run shows

Everything V60B showed: the tests on paper (138 now), the 21 transactions on the first ledger, the market of
V56A with your service on the second, the flows on the third.

**New, on paper, against your own run of V58A.** That run made eighteen orders: ten public, eight of notes.
For each, the launchpad makes the tags from what the order's maker knew. Then it looks at all 32 transactions
of your ring.

- The tags stand on the notes of exactly one transaction: the one that spent the order's note. That is known
  from your run's own bytes, without any tag: the transaction names the nullifier of the note it spends.
- Thirteen orders were filled and five were paid back, on 19 notes. One fill was sent on by a stranger who
  copied your service's delivery. Three refunds were made by the makers themselves, one of them through the
  door that takes its payload from a stage. One purchase got change, and its second tag stands on the change.
- Read only as far as the transaction before, each of the thirteen reads as waiting, and each of the five as
  lapsed.
- The note of each of the ten public orders, made again from what its maker kept, is the leaf your run wrote
  down.
- `whatBecame()` gives the same through a ledger that hands the history out a page at a time, says where it
  stopped reading, and reads no further back than it is told.

So what your service, written in Rust, published in that run is what the launchpad, in JavaScript, makes. The
gate prints the line that begins `fates:`.

**Also on paper.** A tag in a transaction that went through another door, or through a door of another
program, or that failed, or whose event the pool did not record, is no payment. A copy in a later transaction
is none. `buyWithNote()` is held to what `sell()` is held to. The page's words for each fate are fixed, and an
order that was not found is not called waiting where older transactions were not read.

**New, on the third ledger.** After the flows of V60B.

| Step | What happens |
|---|---|
| The order that is left alone, while it is good | Reads as waiting |
| Its last slot has passed, your service has not worked yet | Reads as lapsed |
| The first buyer sells half of what she has left | A sale like the first. Your service fills it |
| She buys with half of what that brought, from inside the pool | One transaction. Nothing moves in the open |
| She looks, before your service works | The order is waiting. The note is spent, the rest is hers |
| Your service's next turn | It fills the order. What the market is shown to be worth goes up |
| She looks again | One more note of the token, for what the launchpad computes |
| Every order the flows made, seven, is asked for its fate | Six filled, one paid back |
| Each maker reads her notes with her own key | The note at the place a fate names is hers, of that transaction |

**Then the gate looks for itself.** It makes the tag of each of the seven orders again: with SHA-256, from
the terms, the address and the commitment the launchpad wrote down, and with nothing of the launchpad's code.
The tag has to stand on one output of the delivery of your service that came for that order, at the place of
the note its maker found, and on no other output it read. The six fills went through the market door, each by
its order's last slot. The refund went through the refund door, after the last slot of the order that was
left alone. The address each order pays holds its maker's key.

The purchase from inside the pool is one instruction of your program that its maker alone signed. It has the
seven accounts of a sale: no account of lamports, no address. It made two notes. On the ledger her wallet lost
10280 lamports and nothing else changed hands outside the pool's own accounts.

Your service's wallet paid for eight transactions: seven market doors and the refund door. They cost it 83850
lamports. The wallets found twelve notes, and the validator is asked for the transaction that made each.

The circuit tool verifies again every application proof the service made: four on the second ledger; ten on
the third, nine of them under the key of the market relation and the refund under the key of the refund
relation.

**What I checked in place of the proof of the purchase.** The stand-in pool takes a transaction only if what
stands where the proof goes is the hash of the statement as the pool's program itself derives it. The
launchpad's hash was that. The request to the prover is made by the same code as for a sale. And the circuit
knows this kind of statement: your run's wallets made five such purchases with the SDK for Rust, which the
released pool verified in V58A, and your prover proved those five again when JavaScript asked.

### What this showed that you should know

**1. A fate is told from what the maker kept.** The terms, the address and the commitment of the order's note.
The page keeps them in the browser's storage. If that storage is lost, the page cannot say what became of an
order. The notes are not lost with it: the wallet's viewing key still finds them.

**2. Whoever is told those three things can find the order's payment.** They are not secret from your service,
which reads every order. To anybody else they say when the order was paid and by which transaction, and not
how much. A wallet should not hand them out.

**3. The reading goes as far back as it is told.** The page reads fifty transactions of a market. An order
that was paid before that reads as "not paid in what was read", and the page says that older transactions
were not read. On a busy market that is soon. A list of a market's transactions that goes further back is the
indexer's to give, as before.

**4. A fate comes from the ledger, not from your service.** If your service is down, or says something else,
the page still tells what the ledger holds.

**5. A purchase from inside the pool hides the amount, not the wallet.** As with a sale: the wallet pays for
its transaction, so anybody sees that it made an order of a note, and when. What the market is shown to be
worth goes up when your service fills it, and that tells roughly how much. It is confidential, not anonymous.

**6. The wallet still needs lamports in the open.** 10280 for the transaction. The order itself is paid from
the note.

**7. The page makes no order of a note yet, so it keeps none.** `whatBecame()` tells an order of either kind.
When the page can sell and buy from inside the pool, it has to keep the commitment of each order's note,
which `sell()` and `buyWithNote()` now hand back.

**8. A market's only holder still gets no estimate for selling all she holds.** As V60B's notes say. Not
changed here.

## 4. What it does not show

- **The page in a browser.** The words, the reading and the making of a kept order's note are tested. The
  page's own lines are type-checked and built, and were not run in a browser.
- **A purchase from inside the pool from the page, or with a wallet extension's kind of keys.** `buyWithNote()`
  was run by a test, for a wallet that holds a shielded keypair.
- **An order made of a note that nobody fills, on a ledger.** On paper the fates of your run's two are told:
  both were paid back.
- **A purchase that gets change, on a ledger.** On paper your run's one is told.
- **A fate further back than the pages that are read.**
- **A proof made anywhere but on this machine. An enclave. An indexer.** As before.
- **That tokens cannot leave the pool.** They still can, with this engine: section 6.
- **A sale after the market completed its curve. A maker paying herself back from the launchpad. Your server
  as a whole. A service that runs by itself. A real network, real funds.** As before.

## 5. What is not built

- **Selling, buying from inside the pool and taking out from the page.** All three need a route to a prover
  and a route to an indexer, and the two decisions of V59B.
- **The page keeping orders made of notes.** When it can make them.
- **The engine refusing to let tokens out.** You decided that tokens stay in. It is the next gate of the
  engine: section 6.
- **Somebody else paying for a wallet's transaction. Asking the ledger whether a note is spent. Merging
  notes.** As before.
- **A limit on what refunds cost your service. A list of the engine's markets. Your listings. A real
  network.** As before.

## 6. What is yours to decide

Nothing new with this gate.

**One is decided: tokens stay in.** You said so on 4 December, while this gate's checks ran. The tokens of a
launch may not leave the pool. The engine does not refuse it yet: the engine of V58A, which this gate runs
on, still lets a holder take her tokens out through the door for a wallet's own notes. Closing that door for
tokens, and leaving it open for lamports, is the next gate of the engine. It is a change to your program, so
it has its own run on your machine, and after it the launchpad's gates run on that engine. Until it has
passed, nothing has changed.

Next in line are the two of SOLD.md: who makes the proofs when a wallet spends a note from your page, and who
pays for its transaction. They decide whether the page can sell, buy from inside the pool and take out.

And still open: the three of REFUNDS.md, the two of PAID.md, the two of POOL-NUMBERS.md and the rest of
FLOWS.md.

And whether this patch goes into your repository. Read it first. It replaces the patch of V60B.

## 7. What is in the candidate

- `repo/`: the copy of your repository with the new files in it, without `node_modules`, `.git`, build output
  and `.env` files. No `.env` file was read or copied.
- `ghost-engine-v61b.patch`: everything that was added and changed, 38 files. It was applied to a second fresh
  copy of your repository and gave exactly the files that were tested.
- `host/`, `circuit/`, `refund/`, `bin/ghost-service`: the sources of the service, copied from the run of V58A,
  the builds of its two relations, and the service as it was built here and run.
- `service/`, `launch/`: the service's work folder on the second ledger and on the third, each with its
  journal, its record of the ledger, its application proofs and `service.stderr.txt`. `master.txt` in each is
  the run's test master secret, which is no secret.
- `accounts-open-pool/`: the starting accounts of the third ledger.
- `evidence/launch-notes.tsv`: the twelve notes the wallets found: whose, of what, how much, the place in the
  pool's tree, the commitment, the slot, the transaction, and whether the launchpad called it an order paid
  back.
- `evidence/launch-fates.tsv`: the seven orders: what became of each, the transaction that paid it, the slot,
  the place of what it was paid, and what its maker kept of it: the terms, the address and the commitment, in
  hex. They are of test wallets.
- `evidence/tests-against-the-run.*`, `tests-on-the-ledger.*`, `tests-with-the-service.*`,
  `tests-of-the-flows.*`: the four test runs, each by name, as text and as the report the gate reads.
- `evidence/ledger-transactions.tsv`, `service-transactions.tsv`, `launch-transactions.tsv`: what was sent to
  each ledger, by signature.
- `evidence/verify-service-*.txt`, `verify-launch-*.txt`: the circuit tool on each proof of the service.
- `evidence/build-service.txt`: the build of the service.
- `evidence/ledger.*`, `ledger-service.*`, `ledger-flows.*`: each validator, what it said, and the genesis of
  its ledger. The ledgers themselves were removed again but for their genesis files.
- `evidence/tests-whole-suite.*`, `typecheck-node.txt`, `typecheck-web.txt`, `web-build.txt`: your own checks.
- `evidence/repository-as-copied.sha256`: every file of the copy before anything was added.
- `evidence/v61b-results.sha256`: seals the candidate.

What the prover was asked is not kept.

## 8. What was run here before this was sent

In my sandbox, where the pool program and the pool's prover are stand-ins and the application proofs are real.
On your machine both are the real ones.

- The gate file as you have it, from start to end, in five kinds of shell: each passed, and what they printed
  is the same but for names, addresses and numbers. Once more under Node 24.22.3 with npm 11.19.1. In these
  runs the launchpad's tests ask no prover: the three lines of the gate about the prover are changed in my
  copy, and nothing else of the gate is but the three lines that name the Rust toolchain.
- Twelve ways it has to stop, and does, as for V60B: no prover; the candidate of V57A in place of V58A's; a
  repository that already holds V60B's patch; the circuit tool newer than the build of the market relation; a
  source of the refund relation newer than its build; a changed proving key of the market relation; a changed
  proving key of the refund relation; told to end on the third ledger; Ctrl-C on the second; a prover that
  answers every request with an error; a prover that answers with a well-formed proof of something else; and
  a prover whose answers my pool takes up to the first taking out and not from there on. None left a
  validator or a service running.
- The lines of the gate that print what was said where the purchase from inside the pool does not get
  through could not be reached that way: no prover of mine can be made to fail that one step alone. I took
  them out of the gate file as it is and ran them against a made-up output. They print it in full.
- 174 changes to the launchpad's code, each put in alone and run against the tests on paper: 171 make a test
  fail. Three do not, and cannot. Two as before: a viewing key left out of an output, and every note that is
  not the market's token counted as lamports. One is new: a transaction that failed, looked at for tags. The
  reading of a transaction gives nothing for one that failed, so nothing changes. Of the 68 that are new with
  this gate, one failed no test when I first ran it: a fill counted through a door of another program that
  calls your engine. The tests on paper have a case for it now, and it fails. Among the others: a tag made
  without the address or without the note, another count of notes, another door taken for a fill, a refund
  taken for a fill, the newest transaction counted in place of the oldest, an order lapsed in its last slot,
  a purchase from inside the pool stated as a sale, paying your service, or needing its lamports in the open.
- 185 records of what the flows sent, of what the wallets found and of what became of the orders, each
  altered in one thing, given to the gate's own look at the ledger: it stops at each. 73 are new. Among them:
  a fill said to be a refund, an order said to be paid by another order's delivery, one byte of an order's
  terms, of its address or of its commitment changed, the place of a payment moved by one leaf.
- One thing I corrected before the last build: a test on paper asked about an order in the slot before its
  payment landed. A refund that lands in the first slot it can would have read as waiting there, and that
  depends on how fast a machine is. It now asks in the slot the payment landed in.
