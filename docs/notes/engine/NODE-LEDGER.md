# V53A: the ledger as a node tells it

LOCAL TEST ONLY. Synthetic keys, two seeded verifying keys, a local validator made for this run. Never deploy.

## 1. What this gate is

Up to V52A the service knew the ledger through the test. It asked five things of the test, and the test answered
for the validator. And it followed the shielded tree by reading the instructions of the GHOST program, and no
others. Both were named as limits of V52A. Neither holds on a network:

- there the service has to ask a node, with the questions a node understands, and hand in its own transactions;
- there the pool's tree is shared. Everybody who uses the pool writes leaves into it: the default ring, and every
  other ring. A service that counts only GHOST's leaves holds another tree than the ledger after the first deposit
  of anybody else. Every proof it then makes is a proof against a tree that does not exist.

This gate closes both. The service has a client of its own for a node. It reads the blocks, follows the tree from
what the pool itself recorded of every change, hands in its transactions, and waits for what becomes of them.

No relation changed. The program is revision 6 as V52A built it on your machine: this gate takes the file and its
source from the sealed V52A candidate and builds no program. So it does not need `cargo-build-sbf`.

## 2. What changed, and what did not

**A new file, `host/src/node.rs`: the service's client for a node.** It speaks the JSON-RPC every node of the
network answers, over HTTP, and asks six things and no other:

| Question | What for |
|---|---|
| `getSlot` | the newest slot the ledger has confirmed: the slot the service works at |
| `getBlock` | every block since it last looked, with what each instruction invoked |
| `getAccountInfo` | a market's account, and the pool's tree account |
| `getLatestBlockhash` | a blockhash for the transaction it signs |
| `sendTransaction` | to hand a delivery in |
| `getSignatureStatuses` | what became of it |

It uses no indexer and no service of the pool's maker. The crates it is built with were already part of every
build since V50A, in the same versions: the build manifest names six of them directly now, and nothing new is
downloaded or compiled.

**The service: 17 places.** They are of three kinds.

- *How it reads the ledger.* It reads blocks from its node, not instructions from the test. From each transaction
  that succeeded it takes the pool's own records of what changed in the tree: the place of the first new leaf, the
  leaves, the notes that were spent. A deposit into GHOST's ring is read from the pool's record, which names the
  ring of each note. Stages are no longer followed: what a door settled is in what the pool was asked under it.
- *How it hands a delivery in.* It signs, hands the transaction to its node, and waits. See section 3.
- *Where it starts.* It is told where its node is, the first slot to read, and how often to look at a delivery.

What the service decides and proves is the text that passed V50A, V51A and V52A: which order it fills, at what
price, for which window, with which keys.

**The common code: one place.** A deposit sent to the pool itself asks for the compute units of a deposit.

The checker does not take this on trust. It holds the service against the service of V52A, kept in
`reference/v52a/`, and accepts exactly the 17 changes, each written out in the checker; the common code by its
one; the program's source by its digest. It reads `node.rs` for the six questions and finds no seventh. The
client is new: there is no earlier one to hold it against. The checker names the one text it was written for.

## 3. How the service works now

**A turn.** The service asks its node for the newest confirmed slot, reads every block up to it, and decides as
before. The slot it works at is the newest slot whose block it has read.

**The tree.** The pool records each change of its tree by invoking itself with the record. So a record is
something an instruction invoked, and a node hands it out with the block. Anybody can send the pool the same
bytes. The pool's SDK says which records count: only one that stands directly under an instruction of the pool
that changes its state. The service asks the SDK's own functions for that, and for the record. It counts every
such record, whoever asked the pool: a deposit or a transaction, of the default ring or of any ring.

**A delivery.** The service hands the signed transaction to its node. The node runs it once before it takes it,
against what the ledger has confirmed. Then one of four things happens:

- The trial run fails. The node does not send the transaction. It is on no ledger and costs nothing. The service
  says why, and its next turn starts from the ledger as it is.
- The ledger confirms the transaction. The service says so.
- The newest confirmed slot passes the window of the delivery. After that the transaction cannot land as it was
  meant: the program refuses it for its window. The service stops waiting.
- The market's account changes while the service waits. Somebody else's transition landed, and this one cannot
  land any more. The service stops waiting.

While it waits the service hands the same transaction in again every two seconds, as your launchpad does.

**What a failure costs now.** A delivery that fails on the ledger still costs its fee, 5,500 lamports. But the
most common failure, a delivery for a state the market has left, is now caught by the trial run and costs nothing.
In V52A the copy of the service that lost a race paid 5,500 lamports. In this run it pays nothing.

## 4. What the run shows

The run is the run of V52A with these changes. Three markets, fifteen orders, 24 turns of the service in five
lives of two copies. 117 lines of script, 65 transactions, 80 notes. Of the 65 transactions 53 succeeded and 12
failed as they were meant to; one more was refused by the service's node and never sent.

| What happens | What it shows |
|---|---|
| The service asks the validator itself, about 1,400 times | six kinds of question, and no other |
| A stranger deposits into the pool itself, in the default ring | a leaf GHOST did not make; the service counts it |
| He sends the pool bytes that look like its record of a deposit | the pool does nothing; the service ignores them |
| Two copies race for one order | the loser's node refuses its delivery (7435). It costs nothing |
| A delivery is lost once on its way | the service hands it in again two seconds later, and it lands |
| A delivery is lost for good | the service waits until its window has passed, then delivers again |
| ... and turns up later | it fails (7434): its window is over. It costs 5,500 |
| A delivery reaches the ledger three slots late, by another way | the service waits, sees it confirmed, and says so |
| A stranger takes a delivery and sends it from his wallet | it lands; the service sees the market move and stops |
| ... and the service's own transaction turns up | it fails (7435). It costs 5,500 |
| The service is stopped with a delivery in its hands | nothing of it is on the ledger; started again, it delivers |
| The service is stopped when a delivery has landed | started again, it reads the ledger and finds the order filled |
| Everything else of V52A | as before: openings, refunds, the old way, what a stranger tries |

Between each copy of the service and the validator stands a relay of the test. It passes every question and every
answer on, word for word, and writes down what was asked. Of a transaction the service hands in, the relay asks
the test what becomes of it. That is how a transaction is lost on the way here, and how the service is stopped at
the worst moment. The relay changes no byte of what the service or the validator said.

After the stranger's deposit the service holds one leaf more than GHOST made, and after his forged record no leaf
more than that. Every fill after that point was proven against that tree, and the pool took each of them.

The two new kinds of transaction:

| Transaction | Bytes | Units asked for | Fee, lamports |
|---|---|---|---|
| deposit at the pool itself | 369 | 200,000 | 5,200 |
| bytes sent to the pool as a record | 366 | 60,000 | 5,060 |

A separate checker, which shares no code with the service, its client, the test or the bridge, does what the
checker of V52A did, and three things more.

- It reads what the validator recorded of what each instruction invoked, and holds the pool's own record of every
  change against the leaves and the spent notes it computes from the instructions: 44 records, 80 leaves, 53
  spent notes, each at its place in the pool's queue. One thing looked like a record and was none.
- It reads what the service asked its node, from the relay: the six questions; fifteen transactions handed in,
  each once with a trial run and after that as it is; thirteen of them on the ledger, one refused, one in the
  service's hands when it was stopped. The one that was lost once reached the ledger the second time.
- It recomputes the stranger's note of the default ring. Such a note has no ring in it, and its blinding is no
  secret: the pool derives it from the tree and the place of the leaf.

## 5. What this run does not show

- **The pool's nullifier tree.** On a network a forester moves spent notes from the pool's queue into its
  nullifier tree, in batches, each with a proof. The pool's default batch is 4,999 notes. Nobody does that here,
  and the service does not follow it. After the first batch on a network, its proofs would be against a nullifier
  tree the ledger has left, and the pool would refuse them. Nothing would be lost: the trial run would fail, and
  the service would stand still. This is the next thing to build. See section 6, point 1.
- **A ledger with a history.** The service reads the ledger from the first slot of the run every time it starts.
  Here that is a few hundred blocks. On a network the pool's tree has a history the service must not read again
  at every start: it needs a place to keep where it was, or an indexer to ask.
- **Two changes of the tree in one slot.** Every transaction of this run was sent when the one before it was
  confirmed. The pool's records carry the place of every leaf, so their order does not depend on the slot. It is
  still not shown.
- **Records under somebody else's instruction.** The stranger sent his bytes to the pool directly. A program
  could invoke the pool with the same bytes. The rule that refuses both is the same line of the pool's SDK; the
  second case was not run.
- **The other ways to change the tree.** The service counts seven kinds of pool instruction. Three occurred:
  a deposit of the default ring, a deposit of a ring, a transaction of a ring.
- **A node that lies, or lags.** The node here is the validator itself. A node that lies cannot make the service
  steal: it can make it waste fees or stand still. The service acts on what a node calls confirmed. With one
  validator, what is processed is confirmed a moment later: this run cannot tell a service that waits for
  "confirmed" from one that does not.
- **A delivery that fails while the service waits for it.** What could only fail, the service's node refuses.
  When a market moves or a window passes, the service stops waiting. So the service never saw a transaction of
  its own fail on the ledger while it waited. The two that failed turned up after it had stopped.
- **What a real node costs.** The service asked about 1,400 questions in this run, 600 of them for blocks. A node
  of a provider counts and limits questions. How the service reads blocks sparingly was not worked on.
- **Transactions with lookup tables.** The reader takes the addresses a ledger loaded for such a transaction.
  This ledger has none.
- **The real network, a wallet, a busy network, a review.** As in V52A. The client for a node is new code that
  no review has seen.
- **What a failure gives away.** A transaction that fails on the ledger is public with everything it carried.
  One the node refuses is seen by that node: the notes of a fill that did not happen, encrypted to its maker, and
  the nullifiers of the notes it would have spent. If the node is somebody else's, he sees that.
- Still not shown, as before: who may talk to the service, load, a prover that fails, the proving keys of a
  ceremony. Amounts and reserves are hidden from the public; the service sees everything. A deposit of the
  default ring names its owner in the open. This is confidential, not anonymous.

## 6. What is yours to decide

1. **Who keeps the two trees for the service.** There are two ways. The service follows both trees itself, from
   the blocks: it depends on nobody, but it must read the pool's whole history once and keep it. Or it asks the
   pool's indexer for the two proofs each note needs, and holds each against the tree account before it uses it:
   that is what the pool's SDK does, it needs no history, and it depends on that indexer being there. A lying
   indexer cannot make the service steal either. I would build the first and keep the second as a fallback you
   can switch on. To rehearse the forester here, your prover needs one more key file,
   `batch_address-append_40_10.key`; your key folder does not hold a batch key today.
2. **Which node the service asks.** It sees every delivery the service tries, also the ones it refuses. With your
   own node nobody else does. With a provider's node the provider does.
3. **How long the service waits, and what it calls landed.** It waits for "confirmed", hands in again every two
   seconds, and gives up when the window has passed or the market has moved. "Final" would be safer and about
   thirteen seconds slower for every fill. I would keep "confirmed" for fills and say so in the docs.
4. Still open from V52A: whether 32 slots are enough for a person; the least fee and what the service offers;
   whether the old way (stages, doors 8 and 9) stays in the program; whether anybody may deliver a fill.
5. Still open from before: who runs the service and keeps the master secret; whether a second copy runs; how
   coarse a quote is; the order of fills; markets opened by their creator alone; a way to change a market's key;
   cancelling an order before its last slot; what "taxes" means beyond the three fee tiers; pair tokens other than
   SOL; which relations go to the audit; and the questions for Helius.

## 7. What is in the candidate

- `host/src/node.rs`: the service's client for a node. `host/src/service.rs`, `host/src/core.rs`,
  `host/src/bin/ghost-service.rs`: the service, the common code and the lines that put them together.
  `reference/v52a/`: the same three files as V52A sealed them.
- `host/Cargo.toml`, `host/Cargo.lock`: the build manifest with six names added, and the lock file of V52A with
  the same six.
- `program/src/lib.rs`, `sbf/`: revision 6 and the file V52A built from it, taken from the V52A candidate.
- `host/tests/signed_service.rs`: the clients, and the relay between the service and the validator.
- `bridge.py`: the translator for the clients. `evidence/ledger.txt`: what it heard from the validator, with what
  each instruction invoked.
- `evidence/service-a.asked.txt`, `evidence/service-b.asked.txt`: what each copy of the service asked its node.
- `check.py`: the separate checker. `snapshots/script.tsv`: the 117 lines, each with the service's answer.
- `snapshots/*.tx.bin`: the 65 transactions as they were sent, and the one that was not.
  `snapshots/unsent.tsv`: that one. `snapshots/timing.tsv`: what the run measured.
- `genesis/`: the accounts the ledger started with. `ledger/genesis.bin`: the genesis file of the ledger.
- `work/service-a`, `work/service-b`, `work/clients`: the 25 application proofs with their statements, and the
  service's two files. `fixtures/master.txt`: the test master secret, which is no secret.
- `evidence/`: the logs, the checker's verdict, `gate-status.json`, and `v53a-results.sha256`, which seals it all.
- `verifier/`, `circuit/`, `refund/`, `MARKET-DOOR.md`, `MARKET-PROGRAM.md`, `MARKET-SERVICE.md`,
  `SIGNED-SERVICE.md`, `ONE-TRANSACTION.md`: from the gates before, unchanged.
