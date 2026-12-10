# V54B: the suite

LOCAL TEST ONLY. Synthetic keys, two seeded verifying keys, a local validator made for this run. Never deploy.

## 1. What this gate is

V54A made the service a process with a front door, and named what was still missing. Your answers of this
morning settled what the public may see and who keeps the secret. This gate builds what was left of the
service, together, as you asked: one gate, not six.

- **The service left alone.** V54A's service filled one order without being asked. Here it fills, pays a fee
  ledger, answers while its deliveries are on their way, and is stopped in the middle of one, all without
  anybody asking it for a turn.

- **A ledger with a history.** The service read the ledger from its first slot every time it started. A real
  ledger cannot be read from its first slot. Now the service keeps a record of what it read, and a later life
  goes on from there. A service that has no record can begin with the pool's tree as the ledger holds it now.
- **A tree others write to.** The service proved only if the pool's tree was exactly the tree it had read. On a
  pool that others use, somebody else's leaf can land at any slot, and such a service fails whenever one lands
  between its reading and its proof. Now it proves against the tree it read, and names the place of that
  tree's root among the roots the pool keeps.
- **The pool's second tree.** A spend needs a proof that its note was never spent. Up to now the service made
  that proof from the first tree of spent notes, which is right only while nobody tends that tree. Now it takes
  the proof from an indexer, if it is given one, and checks what the indexer says against the ledger.
- **What the public sees.** You decided: a price in steps. The service shows one view of each market, which
  changes every so many slots and is rounded, and it makes every quote from that view.
- **The master secret.** You decided: the platform keeps it and accepts that losing it ends trading. The
  service now refuses a secret file that others can read. Nothing else was built here: no recovery.

No relation changed. The program is revision 6 as V52A built it on your machine. The common code is V53A's,
unchanged: no crate is new, and nothing is downloaded.

The launchpad package is not in this gate. It is a second delivery: it is TypeScript, and this gate runs none.

## 2. What changed, and what did not

**The service: 21 places.** They are of six kinds.

- *A record.* Every block that held an instruction of the pool or of GHOST is written to `record.bin` in the
  service's work folder, with those instructions and what they invoked, before the service acts on it. A life
  that finds a record reads it through and asks its node only for what came after.
- *A beginning.* Told `now` instead of a first slot, a service without a record takes the tree as the ledger
  holds it: how many leaves, the root, and what the pool itself keeps to go on from.
- *The place of its root.* The pool keeps the root of its tree for each of the last 500 slots in which the tree
  changed. The service looks its own root up among them and names that place in its proof.
- *An indexer.* One question, asked through the pool's own client for an indexer: where a nullifier is not. The
  answer is used only if it holds against the tree account.
- *One view for the public.* The service reads a market's state out of each market door, with its key. The view
  is fixed at every step. A new door, `/market`, shows it; `/quote` is made from it.
- *Small things.* `/status` says what the service's wallet holds. A secret file others can read is refused.

What the service decides is the text that passed V50A to V54A: which order it fills, at what price, for which
window, with which keys.

**The client for a node: 2 places.** It can say at which slot an account was as it hands it out.

**The front door: 2 places.** One door more.

**The common code: unchanged.**

The checker does not take this on trust. It holds the service, its client and its door against those of V54A,
kept in `reference/v54a/`, and accepts exactly these changes, each written out in the checker; the common code
by being the same file; the program's source by its digest.

## 3. How each new thing works

**The record.** One file. The service adds lines to it and changes none. A line for where it began; a line for
every block that held an instruction of the pool or of the GHOST program; a line when 16 slots have passed with
nothing. Each line carries a hash over itself and over the hash of the line before. A line that was not written
to its end is no line: the service drops it when it starts, and reads those blocks again. Once in every life,
the first time it looks at the ledger, the service holds the tree it has read against the pool's tree account
at the same slot: as many leaves, the same root. If they differ, what it read is not what the ledger holds.
It writes that into its journal and ends with 3. It does not guess, and it does not read everything again by
itself: whoever runs it decides.

**A beginning from the ledger's tree.** The service needs the tree to prove that its notes are in it. It does
not need the leaves from before it began, only what the pool itself keeps to add the next leaf. It reads that
from the tree account, writes it as the first line of its record, and follows every leaf from there. Such a
service knows nothing of what came before: no market, no order, no note. That is right for a service started
before its first market exists, and for no other.

**The place of the root.** The service decides at a slot, makes its application proof, and then asks for the
tree account. If a leaf of somebody else has landed in between, the account's newest root is not the service's.
The service's root is still among the 500 the account keeps, further back, and the pool takes a proof against
any of them. If the service's root is not among them at all, the turn says so and ends.

**The indexer.** The service is started with the address of an indexer, or with `-` for none. With one, it asks
for every delivery where the nullifiers of the notes it spends are not. For each answer it checks: the
nullifier lies between the two neighbours named; the leaf of those two is in the tree by the path given; and
the root the path leads to is the one the tree account keeps at the place named. An answer that fails any of
these is not used, and neither is silence. The turn then says `indexer=said_what_the_ledger_does_not_bear_out`
or `indexer=did_not_answer`, and goes on with the first tree of spent notes, if the ledger's is still that
tree. If it is not, the turn ends without a delivery.

**What the public is shown.** The service is started with two numbers: the slots of a step, and the digits it
rounds to. At every slot that is a multiple of the step, it fixes what it shows of each market it runs: the
market as it stood at that slot. A market that was opened after that slot is shown as it was opened, which
anybody can name. What is shown is a number and a word, with the slot they are of: the valuation, which is the
price times the whole supply, in lamports, rounded down to so many digits; and the phase, `curve` or `pool`.

`/quote` answers from the same view. From the rounded valuation the service works out the state on the curve,
or in the pool, that has this valuation, and says what an order of that side and amount would get against it,
by the rules of the launch profile. Nothing of the true state is in an answer but the digits of the view. So a
quote is an estimate. An order still names its own limit, and the fill is at the true price or not at all.

Started with a step of 1 and no digits, the service shows every market as it is, slot by slot. That is what
V54A did, and the lives of this run that repeat V54A's scenario are started so.

| Door | Asked with | Answers |
|---|---|---|
| `GET /status` | nothing | `STATUS`, with ten counts and `wallet`: the lamports its wallet holds |
| `POST /market` | `market` | `MARKET` with `slot`, `phase`, `valuation`; or `NO-MARKET` with `why` |
| `POST /quote` | `market`, `side`, `amount` | `QUOTE` with `out`, `fee`, `price`, `change`, `graduates`; `NO-QUOTE` |
| `POST /register` | `address`, a shielded address | `REGISTERED` with `orders_read`; or `NOT-AN-ADDRESS` |
| `POST /claim` | `market`, `ledger` | `QUEUED`, `ASKED-BEFORE`, `NO-SUCH-LEDGER` or `NO-SUCH-MARKET` |
| `POST /opening` | `market` | `OPENING` with the instructions its creator signs; or `NOT-READY` |
| `POST /work` | an empty object | `WORKED` with `turn`: what the turn came to |

**The secret file.** The service reads the master secret from a file. If the file's mode gives anything to
anybody but its owner, the service says so and ends with 2, before it opens a door or reads anything.

**How it is started.** As in V54A, with three things more, after the eleven: the slots of a step, the digits,
and the indexer's address or `-`. The first slot to read may be the word `now`.

## 4. What the run shows

The run is the run of V54A, with what follows added. Three markets, eighteen orders, 26 turns somebody asked for
and 5 nobody asked for, in ten lives of four copies. 184 lines of script, 75 transactions, 98 notes. Of the 75
transactions 63 succeeded and 12 failed as they were meant to; one more was refused by the service's node and
never sent.

| What happens | What it shows |
|---|---|
| Every copy keeps a record; seven lives find one when they start | none asks its node for a block before it |
| A life looks at the ledger for the first time | it asks for the tree account once, and its tree is the ledger's |
| A while of eighteen slots in which nothing happens | the record gets a line for it; the service keeps its clock |
| It is asked for quotes on the pool, which it shows in steps | it makes them from the pool that has the shown value |
| Bob buys; nobody asks the service to work | it fills the order; its delivery is three slots late |
| ... while that delivery is on its way | it says how it stands and what the market is worth, and takes a claim |
| ... when it has landed | it pays the creator's fee ledger, unasked |
| ... the indexer lies about that payment's notes | the turn says so, and proves without the indexer |
| ... the service is asked again while the payment is on its way | the view and the quote have not moved |
| The step ends | the view shows the purchase; the quote has moved |
| Bob buys; a stranger's leaf lands before the service sees the tree | the proof names the root one place back |
| ... and the indexer says nothing | the turn says so, and delivers |
| Bob buys; the service is stopped with the delivery on its way | the delivery turns up and lands |
| ... the last line of its record is cut off | the next life drops it and reads that block again |
| A copy is started on a record with one block taken out | at its first look it says so and ends with 3 |
| The service is started with a secret file others can read | it ends with 2 and has written nothing |
| A copy begins with the tree as the ledger holds it, 97 leaves | it knows no market; it follows the next leaf |
| ... it is stopped and started again | it reads its record; its tree is the ledger's, or it would have stopped |
| The second copy of V54A is given the indexer | its one delivery is proven with the indexer's answer, and lands |
| Everything else of V54A | as before |

**The view that is behind.** Eight times the service said what a market is worth, each time with a view. A view
is behind the ledger when a door has passed for its market since it was fixed. How many of the eight were
depends on where the steps fall in a run. One always is: the question during the payment. The purchase of 2 SOL
had landed. The view still said 30 SOL for the supply, and a quote for 1 SOL was to the unit what it had been
before the purchase. After the step ended the view said 33.7 SOL, and the same quote bought less.

**The copy on a record that is not the ledger's.** Its record is the first copy's, without one block, and with
every line after that block chained anew: no reader can fault a line of it. The copy reads it through, opens
its door, and is asked how it stands. It looks at the ledger and finds 93 leaves in its tree where the ledger
has 97 at that slot: the leaf of the block that was taken out, and the three of the door after it, which it
could not place. It writes that into its journal, and ends. The question gets no answer.

The separate checker, which shares no code with the service, its client, its door, the test or the bridge, does
what the checker of V54A did, and six things more.

- It reads every record from its first byte: every line is whole and follows the one before; every block line is
  the transaction the validator's block holds at that slot, with what it named and what it invoked; no block
  that held something is missing, but the one that was taken out on purpose.
- It holds what each life says of its record, in the first line of its journal, against the record and against
  what the relay saw: the life asked its node for every block behind its record, and for none before.
- It holds every time the tree account was shown to the service, 33 times, against the script: once a life for
  the tree it had read, once for every proof, with as many leaves as the service had read or one more, and with
  its newest root at the place that follows from that.
- It holds what the indexer was asked, five times, against the notes each of those deliveries spends.
- It computes every view and every quote itself, from the slot the service's journal names.
- It accounts for the copy that began with the ledger's tree: what its record's first line holds is what this
  checker's own tree keeps at that moment, and the copy knows nothing from before.

## 5. What this run does not show

- **Two changes of the tree in one slot.** Still not shown. Every transaction of this run lands in a slot of its
  own. The service no longer depends on that: it finds its root wherever it stands. The run does not prove it.
- **An indexer that lies in other ways.** The lie of this run is one kind: a neighbour that is not in the tree.
  An answer with a true neighbour that does not enclose the note, or with the wrong place of the root, was not
  tried. The service checks for both; the run does not prove it.
- **The second tree, moving.** Nobody tends the tree of spent notes here, so it never moves. The proof that
  moves it needs a key your local prover does not have. The indexer of this run is the test's own: it speaks
  the words the pool's client expects, and answers for the first tree. That the service checks an answer is
  shown. An answer for a tree that has moved was never checked, and no indexer of anybody's network was ever
  asked.
- **A ledger that takes a block back.** The service reads what its node calls confirmed, and records it. A real
  network can, rarely, drop a confirmed block. The record would then hold what the ledger does not. If that
  block changed the pool's tree, the service delivers nothing from then on, and every turn says why; when it
  next starts it finds the difference, and stops. A dropped block that changed no tree it would not notice.
  Not run. Reading only what the node calls final avoids it, at the price of some seconds: see section 6.
- **The record over months.** It grows without end, a line for every block that held something of the pool, and
  the service reads it through at every start. On a busy pool that is a long file and a slow start. The service
  also still asks its node for every block, whole. Both are fine here and will not be on a real network.
- **A service that begins with the ledger's tree, delivering.** The copy that began so followed one leaf, and
  its tree was the ledger's. It delivered nothing: this run opens no market after it began. That its paths lead
  to its root is checked by the service itself before every proof; no pool checked one of that copy.
- **A lost record.** A service that began with the ledger's tree and loses its record cannot begin again: it
  would not know its markets, and could not prove their notes. One that began at a slot can read the ledger
  again from there, if its node still has those blocks. The record has to be kept like the secret.
- **What a view hides.** It hides small trades inside a step, and the order of trades in a step. It does not hide
  a trade large enough to move the third digit: after the step everybody sees that the valuation moved, and by
  about how much. A trader learns the true price of his own fill. Whoever trades small amounts often can follow
  the price as closely as he pays for. A public order shows its size on the ledger. The service sees everything.
  `/status` and `/work` are for whoever runs the service: its counts move with every order and every fill, so
  the public must reach `/market` and `/quote` only. This is confidential, not anonymous.
- **An indexer that is slow.** The service has one thread, and the pool's client waits up to 30 seconds for an
  indexer. While it waits, the door is not answered.
- **Who may talk to the door, many callers, a wallet that ran out, a real network, a review.** As in V54A.

## 6. What is yours to decide

1. **The step and the digits.** This run uses 96 slots and three digits, so that a view is surely behind once.
   For the launchpad I would start with 150 slots, a minute, and three digits: a price shown in steps of a
   tenth of a percent to one percent, which moves once a minute at most. Fewer digits or longer steps hide
   more and show less.
2. **Which indexer.** The service asks one address. On a real network that is the pool's indexer at Helius. The
   service does not trust it, but it cannot deliver without it once the second tree has moved.
3. **Where the record and the secret are kept.** Both on the machine that runs the service, both copied
   elsewhere. A second copy of the service on another machine keeps its own record, and can take over.
4. **Whether the service may begin again by itself.** When its record is not the ledger's, it stops. I would
   leave that so: a person looks before anything is read again.
5. Still open from V54A: who may reach the door; whether anybody may ask for a turn; how often the service
   looks; what the journal may hold; which node; "confirmed" or "final".
6. Still open from before: whether 32 slots are enough for a person; the least fee; whether the old way (stages,
   doors 8 and 9) stays in the program; whether anybody may deliver a fill; the order of fills; a way to change
   a market's key; cancelling an order before its last slot; what "taxes" means beyond the three fee tiers; pair
   tokens other than SOL; which relations go to the audit; and the questions for Helius.

## 7. What is in the candidate

- `host/src/service.rs`, `host/src/node.rs`, `host/src/door.rs`: the service, its client for a node, its front
  door. `host/src/bin/ghost-service.rs`: the lines that put them together. `host/src/core.rs`: the common code.
  `reference/v54a/`: the service, the client, the door, the common code and those lines as V54A sealed them.
- `host/Cargo.toml`, `host/Cargo.lock`: the build manifest and the lock file of V53A.
- `program/src/lib.rs`, `sbf/`: revision 6 and the file V52A built from it, taken from the V54A candidate.
- `host/tests/signed_service.rs`: the clients, the questions at the door, the relay between the service and the
  validator, and the indexer of this run.
- `work/service-a`, `-b`, `-c`, `-x`: each copy's `record.bin` and `journal.tsv`, its proofs with their
  statements, and the two files it keeps of what it was told. `work/service-open`: the secret file that was
  refused. `work/clients`: the proofs of the clients.
- `evidence/door-a.txt` and the like: what was asked at each copy's door, and what was answered.
- `evidence/service-a.asked.txt` and the like: what each copy asked its node, life by life, with the slot of
  every block it asked for and what it was shown of the tree account.
- `evidence/indexer.txt`: what the indexer of the run was asked, and what it did.
- `bridge.py`: the translator for the clients. `evidence/ledger.txt`: what it heard from the validator.
- `check.py`: the separate checker. `snapshots/script.tsv`: the 184 lines, each with the service's answer.
- `snapshots/*.tx.bin`: the 75 transactions as they were sent, and the one that was not.
- `genesis/`, `ledger/genesis.bin`: the accounts the ledger started with, and its genesis file.
- `fixtures/master.txt`: the test master secret, which is no secret.
- `evidence/`: the logs, the checker's verdict, `gate-status.json`, and `v54b-results.sha256`, which seals it all.
- `verifier/`, `circuit/`, `refund/`, `MARKET-DOOR.md`, `MARKET-PROGRAM.md`, `MARKET-SERVICE.md`,
  `SIGNED-SERVICE.md`, `ONE-TRANSACTION.md`, `NODE-LEDGER.md`, `FRONT-DOOR.md`: from the gates before, unchanged.
