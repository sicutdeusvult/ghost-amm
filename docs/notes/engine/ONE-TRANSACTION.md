# V52A: one transaction a delivery

LOCAL TEST ONLY. Synthetic keys, two seeded verifying keys, a local validator made for this run. Never deploy.

## 1. What this gate is

In V51A a delivery was three transactions: a stage for the payload, the rest of the stage, and the door. The only
reason was size. A door's payload is a proof and the pool's transaction, 775 to 1,408 bytes in these runs, and a
transaction of the old format holds 1,232 bytes in all. So the payload went ahead in a stage, the three had to land
one after the other inside 32 slots, and a stage was left to take back whenever one of them did not land.

The network has a newer transaction format, version 1. It holds 4,096 bytes and 64 addresses, and says in its
header what the old format said with two extra instructions: how many compute units it may use and what it offers
for them. The pool's own SDK builds nothing else, and your launchpad's code sends every Rings transaction in it.
The pinned validator takes it: a transaction of 4,096 bytes lands, one of 4,097 is refused.

This gate uses it. It builds revision 6 of the GHOST program: revision 5 as V49B built it, and two more doors that
take their payload from the instruction itself. Then:

- the test V49B sealed runs again, unchanged, against the new program, and the checker V49B sealed reads what it
  left. That is how this gate shows that nothing else moved;
- the run of V51A goes to the validator again with every transaction in version 1. The service delivers with one
  transaction. The creator opens her market with one. A maker is paid back with one.

No relation changed. The pool program is the released one.

## 2. What changed, and what did not

**The program: ten places.** One in its description, four in the market door, four in the refund door, one where
the first byte of an instruction is read. A door now starts by asking how its payload comes:

- byte 8 or 9: from a stage, as before. Nothing about that path changed;
- byte 24 or 25, the same doors with sixteen added: from the instruction. The door then names no stage and no
  digest, takes one account fewer, and closes nothing at the end.

A payload that comes with its door must be longer than a proof (256 bytes) and at most 2,048 bytes: the bounds a
stage has. From the line that has the payload on, a door is the same code whichever way the payload came: the
statement it writes, the proof it verifies, the pool transaction it signs, the account it writes. Not a seed, not a
layout, not a check and not the order of the checks changed.

Why 24 and 25, and not 10 and 11: the test of V49B sends the byte 10 as "an instruction this program does not
have" and expects a refusal. With 24 and 25 that test still runs as it was sealed.

**The service: nine places.** It builds one instruction for a delivery, the market door with its payload, where it
built a stage and a door. It follows the two new doors when it reads the blocks. It no longer asks the ledger for
the stages of its wallet, because it has none: it asks five things now, not six. The rest are comments. What the
service reads, decides and proves is the text that passed V50A and V51A.

**The common code: its last part.** How a transaction is built and read is new, for version 1; so are the two
functions that build the new doors. Everything before that part is the common code of V51A, byte for byte.

The checker does not take this on trust. It holds the program's source against the source V49B sealed, kept in
`reference/v49b/`, and accepts exactly the ten changes, each written out in the checker; the service against the
service of V51A in `reference/v51a/` by its nine; and the common code by its unchanged part.

The old way stays in the program: stages, and the doors 8 and 9. The run uses it twice, so that it is seen to work
on revision 6 on the validator too. Whether it should stay is yours to decide: section 7, point 3.

## 3. A transaction of this run

A transaction of version 1 is one byte that says so, a header, what the header configures, a recent blockhash, the
addresses, the instructions, and the signatures at the end. Every transaction of this run carries one instruction
and one signature. Each configures three things: the compute units it may use, the lamports it offers above the fee
of its signature, and the account data it may load (64 MiB, as the pool's SDK writes it: a header that leaves this
out is read as zero).

**The transactions of this run are the SDK's, byte for byte.** For each one the test asks the pool's SDK to compile
the same instruction for the same payer and blockhash, and compares the message and the size. The checker builds
each message a third time, with its own code, and verifies each signature.

The fee is 5,000 lamports for the signature plus what is offered. Version 1 offers a flat amount, not a price per
unit. To keep the numbers comparable with V51A this run offers what V51A paid: the units asked for times 1,000
millionths of a lamport.

| Transaction | Bytes, largest | The same in the old format | Units asked for | Fee, lamports |
|---|---|---|---|---|
| market door with its payload | 2,299 | 2,331 | 500,000 | 5,500 |
| refund door with its payload | 1,238 | 1,270 | 350,000 | 5,350 |
| order from shielded notes | 1,192 | 1,224 | 280,000 | 5,280 |
| order by public deposit | 673 | 705 | 200,000 | 5,200 |
| create market | 515 | 547 | 60,000 | 5,060 |
| old way: stage begin | 1,200 | 1,232 | 60,000 | 5,060 |
| old way: market door | 923 | 955 | 500,000 | 5,500 |
| old way: refund door | 528 | 559 | 350,000 | 5,350 |

No door that landed with its payload would fit the old format; everything else would. The largest transaction of
the run has 2,907 bytes: the stranger's, with a payload one byte too long. The sizes are the same on every machine.
The units a transaction really took, with your pool program, are in the lines the gate printed and in
`evidence/gate-status.json`.

**What a delivery costs the service: 10,500 lamports.** That is the pool's tree fee of 5,000 and the fee of one
transaction. In V51A it was 20,620. A delivery that fails costs 5,500. A delivery that never reaches the ledger
costs nothing, and leaves nothing behind: there is no stage and no rent.

The service fills an order only if the trade's fee is at least 30,000 lamports. Of such a fee 21,000 are the
platform's, against a cost of 10,500. Paying a fee ledger out is a delivery too and costs the same. So at this
run's offer the least fee covers a delivery twice. See section 7, point 2.

## 4. What the run measured

A window is still at most 32 slots long: that rule is in the relation and in the program, and this gate does not
touch it. But one transaction has to land in it now, not three in a row. At 400 ms a slot the window is 12.8
seconds.

The gate printed how your run did, and `evidence/gate-status.json` keeps it:

- how many slots after the slot the service was told its delivery landed, least and most, of the 32 it has;
- the same for an opening: from the slot the creator asked to the slot her transaction landed;
- how many seconds a delivery took, and how much of that was before the transaction was sent;
- how long a transaction took to be confirmed, and how long a slot really lasted on your machine;
- the compute units each kind of transaction took. For the doors there are two sets: with their payload, from this
  run; and with a stage, from the test of V49B on the same program. On your machine V51A measured 345,280 to
  384,521 units for a market door with a stage, of the 500,000 asked for.

For comparison: where this gate was written, with stand-ins for the pool proofs and slots that really lasted about
630 ms, a delivery landed 2 to 4 slots after the slot the service was told and took 2 to 3.5 seconds. In V51A,
there, it was about 5 slots and 3 to 4 seconds. An opening landed 2 to 7 slots after it was asked for.

If your machine cannot keep up, the run stops and the gate says so. `GHOST_V52A_TICKS_PER_SLOT=128` in front of the
same command makes slots twice as long; 256 and 512 are allowed too. The run records which was used.

## 5. What the run shows

First, on revision 6, the test of V49B as it was sealed: 16 transitions and 2 refunds through stages, 27 pool
proofs, and 172 refusals, each with the error code V49B expected of revision 5. Then the checker of V49B, as it
was sealed, matched what that test left.

Then the run of V51A: three markets, fifteen orders (eight from shielded notes, seven by public deposit), three
stray deposits, 24 turns of the service in five lives of two copies. 115 lines of script, 64 transactions, 79
notes. Of the 64 transactions 51 succeeded and 13 failed as they were meant to.

| What happens | What it shows |
|---|---|
| 64 transactions of version 1 are signed and sent | each is the message the pool's SDK compiles; each fee is taken |
| The service signs 14, each a market door with its payload | a delivery is one transaction; 11 land |
| The creator opens two markets with one transaction each | one approval; she never holds a key of the market |
| Four makers are paid back with one transaction each | a relayer signs it; the service is not asked |
| The creator opens a third market the old way, with a stage | revision 6 still takes it; the service follows it |
| One refund goes the old way, with a stage | the same |
| The service is stopped with a delivery in its hands | nothing of it is on the ledger; started again, it delivers |
| The service is stopped when a delivery has landed | started again, it reads the ledger and finds the order filled |
| A delivery is lost and turns up before the next turn | it lands: it is a whole delivery |
| A delivery is lost and turns up after the next delivery | it fails (7435): the market has moved on. It costs 5,500 |
| Two copies race for one order | the loser fails (7435); it costs 5,500, and nothing is left to clear |
| A stranger takes a delivery and sends it from his wallet | it lands, and pays the maker the same. See below |
| A stranger sends the creator's opening from his wallet | it fails (7433): only the creator opens her market |
| ... cut off after its proof; too long; an account too few | each fails for its shape (7430), before all else |
| The same three with a refund | each fails for its shape (7440) |
| A maker tries to take her order back before its last slot | it fails (7442): an order cannot be cancelled early |
| A refund that landed is sent again | the pool refuses (7043): the order note is spent |
| An opening is delivered more than 32 slots late | it fails (7434); she pays 5,500 and asks again |

**Anybody may deliver a delivery.** The program knows no service. A fill is valid because of its two proofs, not
because of who pays for the transaction. So a stranger who sees the service's transaction on its way can send the
same instruction from his own wallet. In this run he does: the fill lands, the maker is paid exactly what the
service's delivery pays her, and the stranger has paid the 10,500 lamports. The service's own transaction arrives
later and fails, which costs the service 5,500. He cannot change anything in it: the proofs fix every note. Only
an opening is tied to a wallet, the creator's. See section 7, point 4.

Every transaction landed in a slot of its own, because each was sent when the one before it was confirmed. So the
tree changed 43 times and has 43 roots. The two copies that race are told different slots: told the same slot they
would make one and the same instruction.

A separate checker, which shares no code with the service, the test or the bridge, does what the checker of V51A
did, for version 1. It builds the message of each of the 64 transactions again and compares it with the bytes that
were sent. It verifies each signature with an Ed25519 written in the checker. It takes each fee from the wallet
that paid and follows every lamport. It says of each of the 13 failures what was sent and why the ledger refused
it. It holds the run against what the bridge heard from the validator, and ties the ledger to this candidate: the
genesis file, whose hash the validator reported, holds the three program files, revision 6 among them, and the 23
starting accounts.

## 6. What this run does not show

- **The real network.** This ran on the pinned local validator. That the network your launchpad talks to takes
  transactions of version 1 is what the pool's SDK and your launchpad's code already rely on. It is not shown here.
- **A wallet.** The transactions are the SDK's, byte for byte, but a program signed them. Whether the wallets your
  users have sign a transaction of version 1 with 2,300 bytes is for the launchpad work to show.
- **A busy network.** One validator on one machine never forks, never drops a transaction it was handed and is
  never busy. What the service must offer to land in time when the network is busy was not rehearsed.
- **Every refusal through the new doors.** The 172 refusals of V49B's test reach each door through its stage.
  From the line that has the payload on, the new doors are the same code, so those refusals cover it. Of what is
  new, the run shows the doors working, and refusing a payload that is too short or too long and a door with an
  account too few. A matrix of 172 through the new doors was not written.
- **A review.** Revision 6 is new code. No independent review has seen it, or anything before it.
- **A client of its own.** The service's questions were passed on by the test. A service in use needs a client of
  its own for a node or an indexer. That is not built here.
- **A blockhash that ran out.** A transaction is good for about 150 blocks after the block it names. The
  deliveries that turned up late were still good. One that is too old is refused before it runs.
- **Something taken back.** The service acts on what the ledger has confirmed. On one validator nothing confirmed
  is ever taken back. On a network that is rare, not impossible.
- **Two changes of the tree in one slot,** and **a tree shared with other rings.** As in V51A.
- **What a failure gives away.** A transaction that fails is public with everything it carried. A delivery that
  fails shows the notes of a fill that did not happen, encrypted to its maker, and the nullifiers of the notes it
  would have spent. An observer can tie a second attempt to the first by those nullifiers. With one transaction
  a delivery there are fewer failures to see than with three, and no stage that shows a payload before its door.
- Still not shown, as before: who may talk to the service, load, a prover that fails, the proving keys of a
  ceremony. Amounts and reserves are hidden from the public; the service sees everything. This is confidential,
  not anonymous.

## 7. What is yours to decide

1. **Whether 32 slots are enough for a person.** It is one approval now, not three. But the window still starts
   when she asks: about 13 seconds, of which the service needs two or three to prove. If she approves too late the
   transaction fails, she pays 5,500 lamports, and asks again. A wallet prompt answered within ten seconds is
   possible, not certain. Making the window longer is a change to the relation and the program. Decide it before
   the audit.
2. **The least fee, and what the service offers.** A delivery costs 10,500 lamports at this run's offer, and the
   platform's part of a fee of 30,000 is 21,000. On a busy network the service must offer more to land in time.
   How much it may offer, and whether the least fee follows, is a setting of the service, not of the program.
3. **Whether the old way stays in the program.** With version 1 nothing of GHOST needs a stage. Keeping stages
   and the doors 8 and 9 keeps a way in for a tool that only knows the old format. It also keeps five of the
   program's eleven instructions for the audit to read, for a path your launchpad will not use. I would take it
   out before the audit, unless you know of a wallet that needs it. Taking it out means writing V49B's refusals
   again for the new doors. Until you say, it stays.
4. **Whether anybody may deliver a fill.** Today anybody who has seen a delivery may send it. It costs him more
   than it costs the service, and he can change nothing. Tying a delivery to the service's wallet would put the
   payer into the statement: a change to the relation. I would leave it as it is. Say so if you see it otherwise.
5. **Where the service reads the ledger from**, and **which word of the ledger it acts on.** As in V51A: a node
   that lies cannot make the service steal, only waste fees or stall; and the service acts on what is confirmed.
6. Still open from before: who runs the service and keeps the master secret; whether a second copy runs; how
   coarse a quote is; the order of fills; markets opened by their creator alone; a way to change a market's key;
   cancelling an order before its last slot; what "taxes" means beyond the three fee tiers; pair tokens other than
   SOL; which relations go to the audit; and the questions for Helius.

## 8. What is in the candidate

- `program/src/lib.rs`: revision 6. `sbf/`: the program this gate built from it. `reference/v49b/lib.rs`: the
  source V49B sealed.
- `regression/`: the run of V49B's test on revision 6, with V49B's checker and its verdict.
- `host/src/service.rs`, `host/src/core.rs`, `host/src/bin/ghost-service.rs`: the service, the common code and the
  four lines that put them together. `reference/v51a/`: the same three files as V51A sealed them.
- `host/tests/signed_service.rs`: the clients, and the link between the service and the validator.
  `host/tests/market_ring.rs`: the test of V49B, as that gate sealed it.
- `bridge.py`: the translator. `evidence/ledger.txt`: what it heard from the validator.
- `check.py`: the separate checker. `snapshots/script.tsv`: the 115 lines, each with the service's answer.
- `snapshots/*.tx.bin`: the 64 transactions as they were sent. `snapshots/timing.tsv`: what the run measured.
- `genesis/`: the accounts the ledger started with. `ledger/genesis.bin`: the genesis file of the ledger.
- `work/service-a`, `work/service-b`, `work/clients`: the 25 application proofs with their statements, and the
  service's two files. `fixtures/master.txt`: the test master secret, which is no secret.
- `evidence/`: the logs, the checker's verdict, `gate-status.json`, and `v52a-results.sha256`, which seals it all.
- `verifier/`, `circuit/`, `refund/`, `MARKET-DOOR.md`, `MARKET-PROGRAM.md`, `MARKET-SERVICE.md`,
  `SIGNED-SERVICE.md`: from the gates before, unchanged.
