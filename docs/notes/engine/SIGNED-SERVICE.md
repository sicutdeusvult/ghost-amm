# V51A: the service on a ledger that checks signatures

LOCAL TEST ONLY. Synthetic keys, two seeded verifying keys, a local validator made for this run. Never deploy.

## 1. What this gate is

V50A showed the service as a program of its own, against a simulated ledger. A simulator takes it on trust that a
wallet signed, charges no fee, has no size limit, and its clock stands still until the test moves it. This gate
runs the same service on the project's pinned validator (Agave 4.3.2, the one V46D4 used), started for this run on
this machine and stopped at the end. On it:

- every instruction travels in a transaction of the common format, at most 1232 bytes, signed by one wallet;
- that wallet pays a fee, whether the transaction succeeds or fails;
- a transaction that fails is rolled back, and stays on the ledger as a failure for everybody to read;
- slots pass in real time. By default a slot lasts 400 ms, as on the real network.

The GHOST program is the file V49B built, byte for byte, and the pool program is the released one. Both are loaded
so that nobody can replace them. No relation changed, and no program.

## 2. What changed in the service, and what did not

One thing changed: the service signs what it hands in. In V50A it handed instructions to the test. Now it asks the
ledger for a recent blockhash, wraps each instruction in a transaction, signs it with the wallet the master secret
gives it, and hands in the signed bytes. Nobody else signs for it: the test holds the same key only to know the
service's address, and the checker confirms from the source that the test never signs with it.

The whole change is five places in `service.rs` and two in `core.rs`, plus one new part at the end of `core.rs`
that builds and reads a transaction. The checker holds the two files against the sealed V50A files kept in
`reference/v50a/` and accepts exactly those changes and no other. What the service reads, decides and proves is the
text that passed V50A.

The service asks the ledger six things: the newest slot, an account, the blocks since it last looked, the stages
its wallet owns, a recent blockhash, and to take its transactions. In this gate the test passes these questions on
to the validator through `bridge.py`, a third program that translates lines into the validator's JSON-RPC and holds
no key. **A service in use needs a client of its own for a node or an indexer. That is not built here.**

## 3. A transaction of this run

Each transaction carries three instructions: the compute unit limit, the price per unit, and one instruction of the
run. One wallet signs and pays. The fee is 5,000 lamports for the signature plus the units asked for times the
price, which is 1,000 millionths of a lamport in this run.

| Transaction | Bytes, largest | Units asked for | Fee, lamports |
|---|---|---|---|
| stage begin | 1232 | 60,000 | 5,060 |
| order from shielded notes | 1224 | 280,000 | 5,280 |
| market door | 988 | 500,000 | 5,500 |
| stage write | 799 | 60,000 | 5,060 |
| order by public deposit | 705 | 200,000 | 5,200 |
| refund door | 559 | 350,000 | 5,350 |
| create market | 547 | 60,000 | 5,060 |
| stage cancel | 288 | 60,000 | 5,060 |

The sizes are the ones V50A counted before there was a transaction. The stage begin fills a transaction to the last
byte. The units a transaction really took, with your pool program, are in the lines the gate printed and in
`evidence/gate-status.json`.

**What a delivery costs the service: 20,620 lamports.** That is the pool's tree fee of 5,000 and the fees of three
transactions: stage begin, stage write, market door. The rent of the stage comes back when the door closes it. A
door that fails costs 5,500. Taking a stage back costs 5,060. The service's wallet pays all of this and is paid
nothing: a trade's fee goes to the fee ledgers of the platform and the creator, 70 and 30 parts of 100.

The service fills an order only if the trade's fee is at least 30,000 lamports. Of such a fee 21,000 are the
platform's, against a cost of 20,620. Paying a fee ledger out is a delivery too, and costs the same. So at this
run's price per unit the least fee just covers the cost, and no more. On the real network the price per unit rises
when the network is busy. See section 7, point 2.

## 4. What the run measured

Time is the new thing here. Two rules of the program and the relation are about time: a stage is good for 32
slots, and a window is at most 32 slots long. The service starts a delivery from the slot it is told, proves, and
must then land three transactions one after the other before those 32 slots are over. At 400 ms a slot that is
12.8 seconds.

The gate printed how your run did, and `evidence/gate-status.json` keeps it:

- how many slots after the slot the service was told its door landed, least and most, of the 32 it has;
- the same for an opening: from the slot the creator asked to the slot her door landed;
- how many seconds a delivery took, and how much of that was not waiting for the ledger;
- how long a transaction took to be confirmed, and how long a slot really lasted on your machine.

For comparison: where this gate was written, with stand-ins for the pool proofs and slots that really lasted about
600 ms, a delivery landed about 5 slots after the slot the service was told and took 3 to 4 seconds. An opening
landed 4 to 10 slots after it was asked for. A program signed there, at once. See section 7, point 1.

If your machine cannot keep up, the run stops and the gate says so. `GHOST_V51A_TICKS_PER_SLOT=128` in front of the
same command makes slots twice as long; 256 and 512 are allowed too. The run records which was used.

## 5. What the run shows

It is the run of V50A: three markets, fifteen orders (eight from shielded notes, seven by public deposit), three
stray deposits, 24 turns of the service in four lives of two copies. 102 lines of script, 94 transactions, 79
notes. What V50A showed, it shows again on the validator. What is new:

| What happens | What it shows |
|---|---|
| 94 transactions are signed and sent | each fits; each fee is taken from the wallet that signed |
| The service signs 46 of them with its own wallet | it needs no other signer, and nobody signs for it |
| The creator signs the three transactions of an opening | she delivers what the service proved, in time |
| An opening delivered more than 32 slots late | her first transaction fails (7422); she pays 5,060 and stops |
| Two copies race for one order | the loser's door fails on the ledger (7435); it costs 5,500 |
| A door is lost, and turns up after the next delivery | it fails (7421): its stage is gone. Nothing else happens |
| Alice's order with fewer than 32 slots left | the window of its fill ends with the order; the fill lands in it |
| An order that lapses before the service's next turn | the service does not touch it; it is paid back |
| Five orders lapse | each is paid back after its last slot, by two transactions a relayer signs |
| The service reads the validator's blocks | they hold what succeeded, in order, and nothing that failed |
| The run waits for the last block to be final | all 94 transactions are in the final ledger as confirmed |

Every transaction landed in a slot of its own, because each was sent when the one before it was confirmed. So the
tree changed 43 times and has 43 roots.

The two copies that race are told different slots unless the first is very fast. What a copy draws for a delivery
depends on the slot it was told: told the same slot, the two make one and the same transaction, as in V50A; told
different slots, they make the same fill with other notes. Either way the program takes one. The checker says which
happened in your run.

A separate checker, which shares no code with the service, the test or the bridge, does what the checker of V50A
did, and more. It builds the message of each of the 94 transactions again from the instruction it must carry and
compares it with the bytes that were sent. It verifies each signature with an Ed25519 written in the checker. It
takes each fee from the wallet that paid and follows every lamport. It holds the run against what the bridge heard
from the validator: slot, fee, units and outcome of every transaction, the blocks, and the final ledger. And it
ties the ledger to this candidate: the genesis file, whose hash the validator reported, holds the three program
files and the 23 starting accounts, each whole.

## 6. What this run does not show

- **A network.** One validator on one machine never forks, never drops a transaction it was handed and is never
  busy. Nothing here says how the service behaves when a node is slow, lies or is unreachable.
- **A client of its own.** The service's questions were passed on by the test. See section 2.
- **A blockhash that ran out.** A transaction is good for about 150 blocks after the block it names. The door that
  turned up late was still good. One that is too old is refused before it runs; that was not rehearsed.
- **Something taken back.** The service acts on what the ledger has confirmed, and the run then waits for it to be
  final. On one validator nothing confirmed is ever taken back. On a network that is rare, not impossible.
- **Two changes of the tree in one slot.** The pool keeps one root for each slot. Here no two transactions shared
  a slot, so the rule never applied. V50A exercised it. On a busy tree a proof made against a root dies when the
  tree changes again in that slot, and the service must prove again.
- **A shared tree.** Every change of the tree here went through the GHOST program. On the real pool other rings
  change the same tree, and the service needs every change, from an indexer it can trust or check.
- **A person signing.** The creator of this run is a program. See section 7, point 1.
- **What a failure gives away.** A transaction that fails is public with everything it carried, and so is a stage
  that is taken back: the notes of a fill that never happened, encrypted to its maker, and the nullifiers of the
  notes it would have spent. An observer can tie a second attempt to the first by those nullifiers.
- Still not shown, as in V50A: who may talk to the service, load, a prover that fails, the proving keys of a
  ceremony, an independent audit. Amounts and reserves are hidden from the public; the service sees everything.
  This is confidential, not anonymous.

## 7. What is yours to decide

1. **Whether 32 slots are enough for a person.** An opening is good for 32 slots from the moment the creator asks,
   about 13 seconds, and in that time three transactions must land in order. A wallet that asks for one approval
   for all three can do it; three separate approvals cannot be relied on. If it fails nothing is lost but one small
   fee, and she asks again. Making the time longer is a change to the relation and the program, and should be
   decided before the audit. The same 32 slots bind the service, which is a program and had room to spare here.
2. **The least fee.** A delivery costs the service 20,620 lamports at this run's price per unit, and the platform's
   part of a fee of 30,000 is 21,000. That is break-even. With a higher price per unit, or with the cost of paying
   the fee ledgers out counted in, the least fee must be higher, or the platform pays to fill small orders.
3. **Where the service reads the ledger from.** A node that lies cannot make the service steal: the program checks
   every proof against the real state. It can make the service waste fees on transactions that fail, or stall it.
   Your own node, or two sources that must agree, are the usual answers.
4. **Which word of the ledger the service acts on.** Here: confirmed. It cannot wait for final between the three
   transactions of a delivery: final comes about 32 slots later, and 32 slots is all a delivery has. So the service
   must act on what is confirmed and recover if that is ever taken back. It recovers by reading the ledger again
   at every turn; a ledger that takes something back was not rehearsed.
5. Still open from V50A: who runs the service and keeps the master secret; whether a second copy runs; how coarse
   a quote is; the order of fills; markets opened by their creator alone; a way to change a market's key;
   cancelling an order before its last slot; what "taxes" means beyond the three fee tiers; pair tokens other than
   SOL; which relations go to the audit; and the questions for Helius.

## 8. What is in the candidate

- `host/src/service.rs`, `host/src/core.rs`, `host/src/bin/ghost-service.rs`: the service, the common code and the
  four lines that put them together. `reference/v50a/`: the same three files as V50A sealed them.
- `host/tests/signed_service.rs`: the clients, and the link between the service and the validator.
- `bridge.py`: the translator. `evidence/ledger.txt`: what it heard from the validator.
- `check.py`: the separate checker. `snapshots/script.tsv`: the 102 lines, each with the service's answer.
- `snapshots/*.tx.bin`: the 94 transactions as they were sent. `snapshots/timing.tsv`: what the run measured.
- `genesis/`: the accounts the ledger started with. `ledger/genesis.bin`: the genesis file of the ledger.
- `work/service-a`, `work/service-b`, `work/clients`: the 24 application proofs with their statements, and the
  service's two files. `fixtures/master.txt`: the test master secret, which is no secret.
- `evidence/`: the logs, the checker's verdict, `gate-status.json`, and `v51a-results.sha256`, which seals it all.
- `program/`, `verifier/`, `sbf/`, `circuit/`, `refund/`, `MARKET-DOOR.md`, `MARKET-PROGRAM.md`,
  `MARKET-SERVICE.md`: from the gates before, unchanged.
