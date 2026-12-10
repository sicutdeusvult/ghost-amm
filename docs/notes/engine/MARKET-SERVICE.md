# V50A: the service, as a program of its own

LOCAL TEST ONLY. Synthetic keys, two seeded verifying keys, a simulated ledger. Never deploy.

## 1. What this gate is

Anybody may trade on a GHOST market without holding a key of it. Somebody has to hold the key for them: read the
orders, prove each fill, and deliver it. Until V49B that somebody was part of the test. In this gate it is a program
of its own, `ghost-service`, started as a separate process. The test is only the ledger and the clients, and the two
talk through a pipe. The GHOST program is the one V49B built and tested, byte for byte; this gate builds no program
and changes no relation.

The service is given three things when it starts: a file with one master secret, the platform's shielded address,
and the least fee it works for. Everything else it reads from the ledger.

## 2. What the service does

It answers six commands. Each one first reads every instruction the ledger took since the service last looked.

- `OPENING <mint>`: prepares the opening of a market for its creator: both proofs, a stage and the market door, as
  instructions that only the creator's wallet can sign. She delivers them herself. She never holds a key of the
  market: the service reads the two notes she deposited from her deposit, and the state a market is created in is
  one anybody can name. An opening is good for 32 slots.
- `REGISTER <shielded address>`: takes the address a trader wants to be paid at. An order made from shielded notes
  carries its terms but only commits to the address it pays, so the service cannot read such an order before it has
  the address. An order made by a public deposit carries the address itself.
- `QUOTE <mint> <side> <amount>`: says what an order of that size would be filled at now.
- `CLAIM <mint> <platform|creator>`: asks for a fee ledger to be paid. It is paid to the address the market was
  created with and to nobody else, whoever asks.
- `STATUS`: what it has read and what it holds.
- `TICK`: one turn of work, as follows.

A turn:

1. It takes back every stage its wallet still owns. A stage is left behind when a delivery did not finish.
2. Payments asked for, in the order they were asked. One is dropped if the service does not run that market, if
   nothing is owed, if less than the least fee is owed, or if the service was never given the address to pay. The
   first that is not dropped is delivered, and the turn ends.
3. Otherwise the orders it can read, oldest first. It fills the first one of a market it runs that the rules of the
   launch profile accept now (the limit against the price, the last slot, the amounts) and whose fee is at least the
   least fee. The turn ends.
4. If there is nothing to deliver, the turn is idle.

One delivery is three transactions: a stage is opened with the first part of the proofs, the rest is written, and
the market door settles it. The service's wallet pays the tree fee of 5,000 lamports for each delivery, and gets the
rent of every stage back.

What the service can read: an order whose note is unspent, whose market was created before the order was made, and
whose address it knows. It knows an address if it is the platform's, if somebody gave it, or if a public order on
the ledger names it. So what the service does is decided by two things only: the ledger, and what it was told.

## 3. What it keeps

- **The master secret.** One for all markets. From it the service derives its own key pair (the viewing key every
  market's notes are encrypted to, and the wallet that pays for deliveries) and the pool key of every state of every
  market. Nothing derived is stored.
- **Two small files** in its work folder, because no ledger holds them: the addresses it was given, and the payments
  asked for and not yet made.
- **Nothing else.** The order book, the tree and every market's state are read again from the ledger at each start.
  In this run the service is stopped without warning and started again, and knows what it knew.

The witness of a proof holds every private number of a transition. The service removes it as soon as the proof is
made; the gate checks that none is left.

## 4. What the service must be trusted with, and what it cannot do

**It cannot take anything.** Every transition needs a proof of the market relation of V49A for exactly the state
the program stored, and the program writes the statement itself. A fill pays the address the order names and nobody
else, at a price inside the order's limit, no later than its last slot. A fee ledger is paid to the address fixed at
creation. Liquidity cannot be taken out by anybody. The service holds no key that can move a note on its own.

**It sees everything of the markets it runs.** Whoever holds the master secret can read every reserve, every fee
ledger, every order's terms and amount, and every shielded address given to the service. The pool hides this from
the public, not from the service. A shielded address is not a wallet address, but it is the same for all orders of
its owner.

**It decides who is served, and in what order.** It can leave an order unfilled, and it could fill orders in
another order than oldest first: the proof does not fix the order of fills. An order nobody fills is not lost: after
its last slot its maker takes it back through the refund door, with a transaction she builds herself. No service
and no market account is needed for that. Five orders of this run end that way.

**If the service stops, trading stops; nothing is lost.** Orders lapse and are paid back. If the master secret is
lost for good, the markets it ran cannot be run by anybody again: their liquidity stays locked, as it always is,
and nobody can trade against it. The master secret needs a backup that is as safe as the secret.

**The key schedule cannot be changed after the opening.** Each pool key is the successor of the one before. Whoever
learns the master, or one pool key, can read that market from then on. There is no way to move a market to a fresh
key. This was so in V49A and V49B; with one long-lived master it matters more. It is listed in section 8.

**The program does not know the service.** A creator can open her market with a key of her own instead (the third
market of this run does). The service cannot open the state of such a market and leaves it alone: no quote, no
fill, no payment. Orders sent to it lapse and are paid back.

## 5. What other people's bytes can do to it

The service reads a ledger anybody can write to. Four things a stranger tries in this run:

- A lamport for a market's address with a body like a creator's, before the creator deposits. The service keeps it
  among that address's notes; the opening uses the two notes the market account names, so it changes nothing.
- An order whose body names 99 bytes that are no address. The service reads past it.
- An order that pays an address nothing can be encrypted to. This one passes every check until the service builds
  the fill; then the pool's own library refuses. Without a guard the service would stop at that order in every
  turn, and one small deposit would halt every market. The service catches the failure, sets the order aside for
  as long as the process lives, and goes on to the next order in the same turn.
- An order so small that its fee is below the least fee. It is left alone, lapses, and is paid back. Without a
  least fee anybody could make the service pay 5,000 lamports and three transactions for each lamport of fee.

Giving the service a wrong address does no harm: an address only lets it read notes that commit to that address.

## 6. What the run shows

Three markets, fifteen orders (eight from shielded notes, seven by public deposit), three stray deposits. 101 lines
of script, 91 instructions on the ledger, 79 notes, 24 turns of the service in four lives of two copies.

| What happens | What it shows |
|---|---|
| The service proves two openings; the creator delivers them | she never holds a key of a market |
| An opening delivered after its 32 slots | refused at the first instruction (7422); nothing lands; she asks again |
| An order waits for its market to be opened | it is filled in the first turn after the opening |
| Alice's order before she gives her address | not read; read and filled once she has |
| Alice's order at exactly the quoted price, with 24 slots left | filled; its window ends at its last slot |
| Alice's sale two percent above the price | waits; filled after a larger buy has moved the price |
| An order good for one slot only | the next turn comes too late; it is not touched, and is paid back |
| Bob's order at a price nobody sells at | read and left alone; paid back after its last slot |
| Carol does not give her address | not read; paid back after its last slot |
| Carol makes a new order and gives her address at once | the service reads the ledger first; filled next turn |
| Two copies prepare the same fill | the second lands; the first's door is refused (7435); it recovers |
| The service is stopped without warning | started again, it reports the same state, a pending payment included |
| The service is stopped during a delivery | its half-written stage is taken back; the fill is delivered |
| A door is lost on the way | the stage is taken back; the fill is delivered in the next turn |
| The fill that completes the curve | the market graduates; what the curve did not take goes back |
| Two orders that can both be filled | the older one first, the other in the next turn |
| Eight payments asked for | two paid; six dropped, for four different reasons |
| The creator opens the third market herself | the service leaves it alone |

A separate checker, which shares no code with the service, states the policy of section 2 in its own words and
numbers. For each of the 101 lines it says what the service must answer, and for each of the 24 turns what it must
do. It computes every market's state with its own arithmetic, derives every pool key from the master with its own
SHA-256 and Poseidon, rebuilds 20 statements from the ledger, decrypts 15 checkpoints and opens 17 payments.

A transaction of the common format holds 1232 bytes. The largest of this run, with a compute unit limit and a
price: stage begin 1232, order from shielded notes 1224, market door 988, stage write 799, public order 705,
refund door 559, create market 547, stage cancel 288. The compute units of your run are in `evidence/postcheck.txt`.

## 7. What this run does not show

- **A real ledger.** Mollusk checks no signature, charges no transaction fee, has no size limit and no blocks. The
  harness lets each wallet hand in only what it signs, and the checker sizes every transaction, but a signed run
  against a validator is still to come.
- **A shared tree.** Here every change of the shielded tree goes through the GHOST program. On the real pool other
  rings change the same tree, and the service needs every change, from an indexer it must be able to trust or
  check. The pool keeps one root for each slot: a proof made against a root dies if the tree changes again in that
  slot. The service's answer is the one this run exercises: take the stage back and prove again.
- **Finality.** The service acts on what the ledger says now. What it must do when the ledger takes something back
  is not built.
- **Who may talk to it.** The six commands arrive on a pipe. A real service needs a front door: who may ask, how
  often, and over what channel a shielded address or a quote travels.
- **A quote is a look inside.** The pool's state is private on the ledger, but two quotes are enough to work out
  the reserves. How coarse a quote should be is in section 8.
- **Load.** One delivery a turn, one prover, a book of a dozen orders.
- **A prover that fails.** If the pool's prover gives no proof the service stops. Started again it recovers, as
  shown; it does not wait and retry on its own.
- **Proving keys.** The two verifying keys inside the program are seeded test keys. A ceremony and an independent
  audit of the relations, the program and this service have not happened. Neither this gate nor its author can
  stand in for them.
- **Hidden from whom.** Amounts and reserves are hidden from the public. A public deposit shows its wallet and its
  amount. The service sees everything. This is confidential, not anonymous.

## 8. What is yours to decide

1. **Who runs the service and keeps the master secret**, where its backup is, and who can reach it.
2. **Whether a second copy runs.** It is safe: the program refuses whichever comes second. A standby copy needs the
   two small files as well, or it reads public orders only.
3. **The least fee.** 30,000 lamports here: about what a delivery costs the service.
4. **How coarse a quote is**, and who may ask for one.
5. **The order of fills.** Oldest first as built; the proof does not enforce it.
6. **Markets opened by their creator alone.** The program allows them and the service ignores them. The launchpad
   can list only markets the service runs, or the program can be changed to refuse such an opening.
7. **A way to change a market's key.** There is none. If one is wanted it is a change to the relation, and it
   should be decided before the audit.
8. Still open from before: cancelling an order before its last slot; what "taxes" means beyond the three fee
   tiers; pair tokens other than SOL; which relations go to the audit; and the questions for Helius (how a ring is
   activated on the real pool, who creates the pool's vault for a new token, the ring's settings).

## 9. What is in the candidate

- `host/src/service.rs`: the service. `host/src/core.rs`: what the service and a client both need (wire formats,
  the launch profile's arithmetic, notes, witnesses, calls to the provers). `host/src/bin/ghost-service.rs`: four
  lines that put the two together.
- `host/tests/market_service.rs`: the ledger and the clients. It includes `core.rs` and nothing of the service.
- `check.py`: the separate checker. `snapshots/script.tsv`: the 101 lines, each with the service's answer.
- `work/service-a`, `work/service-b`, `work/clients`: the 24 application proofs of the run with their statements,
  and the service's two files. `fixtures/master.txt`: the test master secret, which is no secret.
- `evidence/`: the logs, the checker's verdict, `gate-status.json`, and `v50a-results.sha256`, which seals it all.
- `program/`, `verifier/`, `sbf/`, `circuit/`, `refund/`, `MARKET-DOOR.md`, `MARKET-PROGRAM.md`: from V49B, unchanged.
