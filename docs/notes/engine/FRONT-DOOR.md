# V54A: the service by itself

LOCAL TEST ONLY. Synthetic keys, two seeded verifying keys, a local validator made for this run. Never deploy.

## 1. What this gate is

Up to V53A the service was a program somebody typed commands at. The test wrote a line, the service did one thing
and wrote a line back. While a delivery was on its way, it stood still and heard nothing. That was named as a
limit of V53A, and it does not hold for a service your launchpad talks to:

- there it is a process that runs for weeks, and nobody types at it;
- there the launchpad's server has to ask it things: a quote, to take an address, to pay a fee ledger, to prepare
  an opening;
- there people ask for quotes while a delivery of somebody else's fill is on its way.

This gate makes the service that process. It has a front door, where it is asked over HTTP. It has a clock of
its own, and works without being asked when it is started so. A delivery that is on its way no longer stops it.
It keeps a journal of what it was asked and what it did. It is stopped by stopping its process, and by nothing
else.

No relation changed. The program is revision 6 as V52A built it on your machine: this gate takes the file and its
source from the sealed V53A candidate and builds no program. So it does not need `cargo-build-sbf`. The common
code, the build manifest and the lock file are V53A's, unchanged: no crate is new, and nothing is downloaded.

## 2. What changed, and what did not

**A new file, `host/src/door.rs`: the front door.** 103 lines, the standard library and the JSON crate the client
for a node already uses. One question a connection, a JSON object in, a JSON object out. The door holds no state
and decides nothing: it reads the question, hands it to the one thread that owns the service, and writes the answer
back. It knows nobody. There is no log-in and no limit on how often one caller asks: section 6, point 1.

**The service: 17 places.** They are of four kinds.

- *Nobody types at it.* It reads no commands. It opens its door, says once where the door is, and then one thread
  does everything, again and again: answer what is asked, look at the delivery that is on its way, work a turn.
- *A delivery does not stop it.* It hands the transaction to its node and goes on. See section 3.
- *A clock of its own.* It is told how often to look at the ledger by itself. Zero means: only when asked.
- *A journal.* One line for everything it was asked and everything it did, in the order it happened.

What the service decides and proves is the text that passed V50A to V53A: which order it fills, at what price,
for which window, with which keys.

**The client for a node: 5 places.** Handing a transaction in and waiting for it were one function. They are two
now: `hand_in` gives the transaction to the node and returns, `look` looks once at what became of it. The six
questions it asks a node are the same six.

**The common code: unchanged.**

The checker does not take this on trust. It holds the service against the service of V53A, kept in
`reference/v53a/`, and accepts exactly the 17 changes, each written out in the checker; the client by its 5; the
common code by being the same file; the program's source by its digest. The door is new: there is no earlier one
to hold it against. The checker names the one text it was written for.

## 3. How the service is asked, and how it works now

**The doors.** There are six. A question is a JSON object, and so is an answer. The member `said` of an answer is
its word; every other member is a text, also the amounts: an amount does not fit the numbers of every language.

| Door | Asked with | Answers |
|---|---|---|
| `GET /status` | nothing | `STATUS`, with ten counts: what it has read, what it holds, what waits |
| `POST /quote` | `market`, `side`, `amount` | `QUOTE` with `out`, `fee`, `price`, `change`, `graduates`; `NO-QUOTE` |
| `POST /register` | `address`, a shielded address | `REGISTERED` with `orders_read`; or `NOT-AN-ADDRESS` |
| `POST /claim` | `market`, `ledger` | `QUEUED`, `ASKED-BEFORE`, `NO-SUCH-LEDGER` or `NO-SUCH-MARKET` |
| `POST /opening` | `market` | `OPENING` with the instructions its creator signs; or `NOT-READY` |
| `POST /work` | an empty object | `WORKED` with `turn`: what the turn came to |

A market is named by its mint, 32 bytes in hex. A side is `buy` or `sell`, a ledger `platform` or `creator`.
`NO-QUOTE` and `NOT-READY` come with `why`. An instruction of an opening is its program, its data and its accounts,
each account a key and two flags: what your launchpad needs to build the transaction the creator signs. The
service never signs an opening: its creator does.

What is no question is answered by the door alone, and the service never hears of it: a door there is not, or one
knocked at the wrong way (404); something that is no HTTP, or a body that is no JSON object or comes in pieces
(400); a body that says it is longer than 16 KiB (413); a head longer than 8 KiB (431). At most 64 questions are
inside at once; the next is told to come back (503). A caller gets his answer also when nobody read all he sent:
the door says it has no more to say, and keeps the connection for a second before it lets go.

**One thread.** Everything the service knows is owned by one thread. Questions are answered one at a time, in the
order they came. So no answer is ever made from a state that is half changed.

**A turn.** The service works a turn when somebody asks for one at `/work`. Started with a clock, it also works
one by itself: when its time to look has come and the ledger has moved since its last turn. A turn of its own
that read nothing new and did nothing is not written into the journal; the next turn that is written says how
many there were.

**A delivery.** The service hands the signed transaction to its node. If the node takes it, the delivery is on
its way, and the service looks at it every so often, here every 100 ms. It ends as in V53A: the ledger confirms
it, or its window passes, or its market moves. Until then the service answers its door. It starts no other turn:
one delivery is on its way at most. When the delivery has ended, the service reads the ledger again before it does
anything else. Whoever asked for the turn gets the answer then.

**The journal.** `journal.tsv` in the work folder. Four kinds of line: `start`, `asked`, `turn`, `flight`. Each has
the slot the service stood at, what it was about, and what came of it. The service writes it and never reads it.

**A stop.** There is no word for stopping. The process is stopped, as a power cut would stop it. It holds nothing
that is not on the ledger or in the two files of its work folder: the addresses it was given, and the fee ledgers
somebody asked it to pay.

**How it is started.** As in V53A, with two things more: where its door shall be, as address and port, and how
many milliseconds lie between two looks at the ledger by itself.

## 4. What the run shows

The run is the run of V53A, with every command asked at the door, and with these changes. Three markets, sixteen
orders, 24 turns somebody asked for and 2 nobody asked for, in six lives of two copies. 141 lines of script, 68
transactions, 85 notes. Of the 68 transactions 56 succeeded and 12 failed as they were meant to; one more was
refused by the service's node and never sent.

| What happens | What it shows |
|---|---|
| The service is asked 68 questions over HTTP | each is answered as the policy says, word for word |
| 10 things are sent that are no question | the door answers each by itself; the journal has no line for any |
| ... one is a body that is too long, and is sent all the same | nobody reads it; the caller still has his answer |
| ... one is a caller who comes when 64 are inside and say nothing | he is told to come back; then there is room |
| A quote is asked for with a side that is neither | the service says so, and does not look at the ledger for it |
| With a delivery on its way, it is asked how it stands and for a quote | it answers both at once: see below |
| A stranger's leaf lands between the service's decision and its delivery | the delivery lands behind it |
| Every stop is a power cut: six, two of them in the middle of a turn | started again, it stands where it stood |
| ... and the question for that turn is inside | it gets no answer; nothing is half done on the ledger |
| In its last life it looks every 400 ms, and is asked for no turn | its first turn is its own, and finds nothing |
| ... for two seconds nothing happens | it asks for the newest slot 14 times at most: it keeps its clock |
| ... then somebody makes an order | it fills the order unasked, and writes that into its journal |
| Everything else of V53A | as before: the tree, the trial run, lost and late deliveries, openings, refunds |

The test stands on both sides of the service. It asks at the door, as your launchpad will. And between each copy
of the service and the validator stands the relay of V53A, which passes every question on, writes it down, and
asks the test what becomes of a transaction the service hands in.

**Questions during a delivery.** One delivery is held back for three slots. In that time the service is asked how
it stands and what a purchase would cost. It answers both before the delivery lands. Its status counts the proof
it has just made. The quote is the price before the fill, because the fill is not on the ledger yet. The fill is
a sale: asked again after the landing, the same purchase buys more.

**The leaf of a stranger.** In V53A the stranger deposited between two turns. Here he deposits while the service's
delivery is in the hands of its node: his leaf is in the tree before the delivery lands. The delivery was proven
against the tree before that leaf. It lands. The pool keeps the roots its tree had, and nothing the service proves
names the place a new leaf will get.

A separate checker, which shares no code with the service, its client, its door, the test or the bridge, does what
the checker of V53A did, and five things more.

- It reads what the test asked at each door and what came back: 68 questions and 10 things that were none, each
  the one the script means, each answer the one the policy gives, in the door's words.
- It reads the two journals: 87 lines, and every one is accounted for by a line of the script. A turn nobody
  asked for is held against the policy at the slot it names, like a turn somebody asked for.
- It holds the questions that were asked during a delivery to their place: after the hand-in, before the landing.
- It counts the turns of its own the service did not write down against the slots there were for them: not more
  than one a slot, and one at least where three slots passed.
- It holds the slot at which the service read the ledger after a delivery against the slot the delivery landed
  in. A service that took a transaction for landed when its node had only processed it would read too early.
  V53A could not tell such a service from one that waits for "confirmed". This run does.

## 5. What this run does not show

- **Who may talk to the door.** The door knows nobody. Whoever reaches it may ask anything, as often as he likes,
  and may make the service work. In this run it listens on this machine only, and only the test asks. Nothing
  here is a log-in, a limit, or an encrypted connection: section 6, point 1.
- **Many callers at once.** The test asks one question at a time, and two more while a turn waits. The limit of 64
  was reached once, by callers of the test who said nothing. A real flood, a caller that sends slowly, a caller
  that leaves in the middle: not run. A caller who is inside and says nothing may stay for ten seconds: 64 of them
  close the door to everybody else for that long.
- **The service left alone for long.** In its one life with a clock the service filled one order. Orders that
  arrive together, a stop in that life, a fee ledger it pays by itself, questions while it works alone: not run.
  That is the next gate.
- **Two changes of the tree in one slot.** Still not shown. The stranger's leaf and the service's delivery landed
  in different slots.
- **That keeping a connection matters.** The door keeps a connection for a second after its answer, so that a
  caller who sent more than was read still gets it. On this machine he gets it without that too: Linux hands a
  caller what arrived before a connection was cut. Other systems may not. The run does not show the second to be
  needed.
- **What the answers cost.** Every question makes the service look at the ledger first. A quote costs a few
  questions to its node. Nothing here answers from memory, and nothing limits what a caller makes the node do.
- **A wallet that ran out.** The service's wallet pays 10,500 lamports for a delivery that lands. An empty wallet
  was not run: the node would refuse every delivery, and the service would prove again at every turn.
- **A caller that is told too little.** `/status` says how the service stands. It does not say which wallet it
  is, what that wallet holds, or what its last delivery was. Your launchpad will want that.
- **The pool's nullifier tree, and a ledger with a history.** As in V53A: nobody tends the nullifier tree here,
  and the service reads the ledger from the first slot of the run every time it starts. Both are still to build.
- **A node that lies or lags, a real network, a wallet, a review.** As in V53A. The door is new code that no
  review has seen.
- **What a failure gives away, and what the service sees.** As in V53A. Amounts and reserves are hidden from the
  public; the service sees everything; a deposit of the default ring names its owner in the open. Whoever can
  read the journal reads every quote that was asked for, and when. This is confidential, not anonymous.

## 6. What is yours to decide

1. **Who may reach the door.** I built it for one caller: the launchpad's own server, on the same machine or a
   private network, with the door closed to everybody else. Then the launchpad decides who may ask what, and the
   service needs no log-in of its own. If the door shall stand on a network, it needs an encrypted connection, a
   key for the caller and a limit: say so, and I build that before anything public.
2. **Whether anybody may ask for a turn.** `/work` makes the service work now. With a clock nobody needs it. I
   would keep it for the launchpad's server, which can ask for a turn the moment an order lands, and never show
   it to a browser.
3. **How often the service looks by itself.** 400 ms in this run: once a slot. Every look costs its node a
   handful of questions. Once a slot is the fastest that makes sense.
4. **What the journal may hold.** It holds every question with its answer, quotes among them. It is a file in the
   work folder that grows without end. Who may read it, how long it is kept, and whether quotes belong in it at
   all, is a decision about your users.
5. Still open from V53A: who keeps the two trees for the service (to rehearse the forester your prover needs
   `batch_address-append_40_10.key`); which node the service asks; "confirmed" or "final".
6. Still open from before: whether 32 slots are enough for a person; the least fee; whether the old way (stages,
   doors 8 and 9) stays in the program; whether anybody may deliver a fill; who runs the service and keeps the
   master secret; whether a second copy runs; how coarse a quote is; the order of fills; a way to change a
   market's key; cancelling an order before its last slot; what "taxes" means beyond the three fee tiers; pair
   tokens other than SOL; which relations go to the audit; and the questions for Helius.

## 7. What is in the candidate

- `host/src/door.rs`: the front door. `host/src/service.rs`, `host/src/node.rs`: the service and its client for a
  node. `host/src/bin/ghost-service.rs`: the lines that put them together. `host/src/core.rs`: the common code.
  `reference/v53a/`: the service, the client, the common code and those lines as V53A sealed them.
- `host/Cargo.toml`, `host/Cargo.lock`: the build manifest and the lock file of V53A.
- `program/src/lib.rs`, `sbf/`: revision 6 and the file V52A built from it, taken from the V53A candidate.
- `host/tests/signed_service.rs`: the clients, the questions at the door, and the relay between the service and
  the validator.
- `evidence/door-a.txt`, `evidence/door-b.txt`: what was asked at each copy's door, and what was answered.
- `work/service-a/journal.tsv`, `work/service-b/journal.tsv`: the journal each copy kept.
- `evidence/service-a.asked.txt`, `evidence/service-b.asked.txt`: what each copy of the service asked its node.
- `bridge.py`: the translator for the clients. `evidence/ledger.txt`: what it heard from the validator.
- `check.py`: the separate checker. `snapshots/script.tsv`: the 141 lines, each with the service's answer.
- `snapshots/*.tx.bin`: the 68 transactions as they were sent, and the one that was not.
  `snapshots/unsent.tsv`: that one. `snapshots/timing.tsv`: what the run measured.
- `genesis/`: the accounts the ledger started with. `ledger/genesis.bin`: the genesis file of the ledger.
- `work/service-a`, `work/service-b`, `work/clients`: the 26 application proofs with their statements, and the
  service's files. `fixtures/master.txt`: the test master secret, which is no secret.
- `evidence/`: the logs, the checker's verdict, `gate-status.json`, and `v54a-results.sha256`, which seals it all.
- `verifier/`, `circuit/`, `refund/`, `MARKET-DOOR.md`, `MARKET-PROGRAM.md`, `MARKET-SERVICE.md`,
  `SIGNED-SERVICE.md`, `ONE-TRANSACTION.md`, `NODE-LEDGER.md`: from the gates before, unchanged.
