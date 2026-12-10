# V68A: the ledger by names

LOCAL TEST ONLY. Synthetic keys, two seeded verifying keys, a local validator made for this run. Never deploy.

## 1. What this gate is

Your service has to know everything that happens to the pool and to your program. Until now it found out by
reading every block. On your machine that costs nothing. On the real network a block comes about every 0.4
seconds. That is 216,000 blocks a day, and almost none of them holds anything for GHOST. A service that read
them all would have to ask a provider for every one of them, whole.

This gate gives the service a second way to read. It asks its node which transactions named the pool or your
program, and reads only those. That is the way a service on the real network has to read.

A node's answer to that question is its word and nothing more. So most of this gate is about what the service
does when the answer is wrong: when the node is behind, when it leaves a transaction out, when it names one
late, and when it is too busy to answer.

Nothing of your program changes, and this gate builds none. The program is the file V62A built on your machine.

It is an engine gate. Its candidate takes the place of V62A's as the engine the launchpad's gates start from.

## 2. What changed

**The service is told how to read.** It takes one more word when it is started: `blocks`, as before, or
`names`.

**What it asks by names.** Every time it looks at the ledger it asks its node for:

1. the tree account of the pool;
2. the newest slot;
3. the transactions that named the pool, and those that named your program, as of that slot;
4. each of them that landed and that it has not read, by its name.

If two of them are in one slot, it also asks for the names of that block, to read them in the block's order.

**A node that is behind.** The service asks for names as of the slot it was just told. A node that has not come
that far says so. The service waits and asks again, for a minute at most.

**A node that leaves a transaction out.** At every look the service holds the tree it has built against the
pool's tree account on the ledger: as many leaves, the same root. If they differ, its node left out a
transaction that made a leaf.

**A node that names a transaction late.** Some transactions make no leaf, and the tree says nothing about them.
Creating a market is one, and the service learns of a market from that transaction alone. So at every look the
service also asks again for the names of the last 100 slots it has read, and holds the answer against what it
was given before. If a transaction that landed is there now, in a slot the service has read, and was not there
then, the node named it late. On the real network 100 slots are about 40 seconds.

**What the service does about both.** The same thing. It cuts its record back to the last place where its tree
was the ledger's. For a late name that is the last such place before the slot of that transaction. It writes
down that every block from there is to be read, and ends with status 4. Whoever runs it starts it again. It
then reads every block of that stretch, whole, and goes on by names.

The third time in a row it ends with status 3 instead, and stays down. A node that is wrong three times
running is not one to follow, and somebody has to look.

**A node that is busy.** A node that says it was asked too often, or that does not answer, is asked again: up
to five more times, within twenty seconds, with a longer wait each time. Until now one such answer ended the
service. A transaction is still handed in once. Whether to hand it in again is the service's own decision, as
before.

**The address of its node.** The address of a node you pay for carries your key. Until now the service took
that address on its command line, where every program on the machine can read it, and repeated it when the
node did not answer. Now it takes an address on the command line only if the node is on the same machine. Any
other address it takes from a file that nobody but its owner can read, given as `file:` and the file's name. A
file that others can read, it refuses. And nothing it says holds the address any more. The address of the
pool's indexer is taken the same way.

**The record.** The record of a service that reads by names has two more kinds of line: one for each place where
its tree was the ledger's, and one where it went back. A service that reads every block writes its record as
before.

**The client is tested by itself.** `host/tests/node_names.rs` holds ten tests of the part of the service
that talks to a node. They run against a scripted node, before the run. Section 3 says why they are needed.

**One fix in the test, not in the service.** At the end of every run each wallet reads the ring with the pool's
own SDK. The SDK tries the wallet's key on every output, also on those of other people. Such an output opens
into bytes that mean nothing, and about once in a hundred runs or two those bytes look like a note of an asset
that does not exist. The test counted that as an error. It was the test's error, in every engine gate since
V57A: if a gate ever stopped with "a note names a number the pool's registry does not hold", that was this.
The test now holds a wallet's own outputs to that rule, and only counts the rest.

**The gate itself.** On 10 December the system ended a Python program of another gate on your machine, and
that gate blamed your keys. If it happens to this gate, it says so in plain words, runs that program once more
from its start, and tells you at the end that it happened. A program that finds something wrong is never run
again.

## 3. What the run shows

The run is the run of V62A: 87 transactions, 86 of V62A and one deposit more. One copy of the service reads
every block, as in V62A. A second copy reads by names. A relay of the test stands between the second copy and
the validator, and does three things to it on purpose.

- **It says three times that the node is behind.** The copy asks again until the node has caught up, and reads
  on.
- **It leaves a deposit out of what it names.** A stranger deposits into the pool, and the relay does not name
  that transaction. The copy reads what it is given, finds that its tree is not the ledger's, goes back, and
  ends with status 4. Started again, it reads the block it missed, whole, before it asks for a name, and has
  the leaf.
- **It names one transaction a look late.** The creator opens her market with three transactions. The first
  makes no leaf. The relay leaves it out once. The copy reads the other two, its tree is the ledger's, and it
  answers. At the next look the relay names all three. The copy finds a name it was not given in time, goes
  back to before that slot, and ends with status 4. Started again, it reads those blocks, every one.

Six times in the run both copies are asked how they stand, one right after the other. Each time they hold the
same number of leaves, the same markets and the same open orders.

The second copy runs to the end of the run. At its last look it asks its node for nothing older than a name it
gives: the names of 100 slots back, and no more.

**A third copy starts the way the service would start on the real network.** It has no record. It is given the
address of its node in a file. It begins with the pool's tree as the ledger holds it at that moment, and from
there it reads by names. A stranger deposits once more, and the copy reads that one transaction by its name.
Stopped and started again, it finds its record and its tree is the ledger's. In V62A this copy read every
block.

**Two starts are refused.** With the address file readable by others, the service ends with status 2 and says
why. With an address of another machine on the command line, it ends with status 2 and does not repeat the
address.

**What the checker adds.** The checker does not take the copy's word for any of this. From the ledger alone it
works out, for every look of the copy that read by names:

- how many names the node had to give for the pool and for your program;
- which answers had to be one name short;
- which transactions the copy had to ask for, and in which order;
- where it had to go back, why, and to which place;
- every place its record has to hold, with its slot.

Then it holds what the relay wrote down, the copy's journal and the copy's record against that.

**What the ten tests show.** The ledger of the run cannot produce some things a real ledger does all the time.
It sends one transaction after the other, so no slot holds two. It holds 87 transactions, not thousands.
Nothing limits a local validator. So a scripted node gives the client:

- three transactions in one slot, listed in the wrong order: the client reads them in the block's order;
- 2,500 names for one address: the client asks for them a thousand at a time, down to the slot it needs;
- a name that comes late: found, with its slot; one that failed: passed over;
- a node that is behind three times: asked again;
- a node that names a transaction its own block does not hold, or hands one out under another slot: the client
  stops;
- a node that says "too often" twice, is away once, and says it in its own words once: asked again each time;
- a node that never answers: given up after six tries, and a transaction handed in once;
- a node that cannot be reached: what the client says of it does not hold its address.

## 4. What it does not show

- **A real node.** The node of the run is a local validator. The node of the ten tests is a script. How your
  provider's node answers these questions is not shown: whether it honours "as of this slot" for names, how
  far back it keeps names, how often it is late, and what it charges for a question. The launchpad's gate
  after this one is to run the client against your provider, reading only, to find out.
- **How often it will go back.** Every time the service goes back it is away until somebody starts it again.
  On your machine the node is never late by itself. On a real network I do not know how often a node is. If
  it is often, the service needs a small delay before it reads the newest slot. That is a decision for after
  the read-only test, with numbers.
- **A name that comes later than 100 slots, or after a restart.** The service does not ask that far back, and a
  life does not know what the life before it was given. If such a transaction made a leaf, the tree still finds
  it. If it made none, nothing does.
- **A transaction that failed.** A node may leave one out or name it late, and the service does not care: a
  failed transaction changed nothing.
- **A node that lies about what a transaction holds.** By names as by blocks, the service reads what its node
  hands out. A wrong leaf makes the tree differ, and the service stops. Anything it proves against a ledger
  that is not the real one, the real one refuses.
- **The pool's own traffic.** The pool has one tree for everybody. So the service reads every transaction that
  names the pool, whoever sent it and for whatever ring. If the pool gets busy, the service has more to read.
- **Something that starts the service again.** Status 4 means "start me again". Nothing does yet. That belongs
  to the launchpad's gate after this one.
- **Two transactions in one slot, a thousand names, a busy node, on a ledger.** Only against the scripted node.
- **The indexer's address in a file.** In the run only the node's address comes from a file. The indexer's is
  taken by the same lines of the service, and no copy of the run is started that way.
- **Anything about a real network.** One validator on one machine, as in every run so far.
- No independent review has looked at the relations, the program or the service.

## 5. What it means for running the service

- **Start it with `names`, and the first time with `now`.** `now` means: begin with the pool's tree as it
  stands, not with the first slot of the ledger. The third copy of the run starts that way. `blocks` stays
  for runs on your machine.
- **Put the address of your node in a file, not on the command line.** One line, the address as your provider
  gives it. Make the file readable by you alone (`chmod 600`), and start the service with `file:` and the
  file's name where the address used to stand. Never paste that address anywhere, to me either.
- **It needs a node that answers eight kinds of question:** the newest slot, an account, a block, a recent
  blockhash, taking a transaction, what became of one, which transactions named an address, and one
  transaction by its name. Every provider's node does. What a plan allows per second is the provider's.
- **What a look costs.** Four questions when nothing happened. One more for every new transaction of the pool
  or of your program. The service looks before every answer at its door and at every turn of its own.
- **How it ends by itself.** Status 2: it was started wrongly, and says how. Status 4: it went back, start it
  again. Status 3: its record is not the ledger's, or its node was wrong three times running. Do not start it
  again before somebody has looked. Status 101: its node gave no answer for a minute, or gave one the service
  cannot read. Start it again when the node is back.
- **Its record has to survive a restart.** The record is how it knows where to go back to. On a disk that is
  wiped at every start, a status 4 would mean reading from the beginning.

## 6. What is yours to decide

New with this gate:

| Question | If yes | If no |
|---|---|---|
| Should something start the service again by itself after status 4? | the next gate builds it | you start it |
| Is 100 slots the right reach for late names? | nothing to do | another number, and this gate again |
| May the service wait a slot or two before it reads the newest? | fewer restarts, slower fills | as it is |

The third cannot be decided well before the read-only test against your provider. I will bring numbers.

One question for Helius, when they answer about activation: does their node name a transaction for an address
as soon as it says that slot is confirmed, or can it be a moment behind? Their answer says how often the
service will go back.

Still open: the three of TOKENS-STAY-IN.md, the two of SOLD.md, the three of REFUNDS.md, the two of PAID.md, the
two of POOL-NUMBERS.md and the rest of FLOWS.md.

## 7. What is in the candidate, and what was run against this gate

- `host/src/service.rs`, `host/src/node.rs`: the service and its client for a node, as changed. `reference/v62a/`
  holds V62A's own files, and the checker writes out every change between them: 18 in the service, 5 in the
  client.
- `host/src/core.rs`, `host/src/door.rs`, `host/src/bin/ghost-service.rs`: V62A's, pinned, unchanged.
- `program/src/lib.rs`, `sbf/ghost_atomic_cpi_gate.so`: the program V62A built on your machine and its source.
  `reference/v62a/lib.rs` holds the source a second time: the checker holds one against the other.
- `host/tests/node_names.rs`: the ten tests. `evidence/node-names.txt`: what they said.
- `host/tests/signed_service.rs`: the test. `check.py`: the checker. `bridge.py`: the bridge, V62A's lines.
- `evidence/service-b.asked.txt`: every question the copy that read by names asked its node, as the relay
  wrote it down. `work/service-b/journal.tsv` and `record.bin`: its journal and its record.
- `snapshots/script.tsv`: every step of the run and what came of it.
- `evidence/gate-status.json`, `evidence/postcheck.txt`: the checker's status and what it said.
- `evidence/v68a-results.sha256`: seals the candidate.
- Everything else is as in V62A's candidate, and `TOKENS-STAY-IN.md`, `REFUNDS.md` and `SUITE.md` still say what
  that is.

Run against this gate in my sandbox, where the pool's proofs are stand-ins:

- **Four faults built into the service or its client.** Each time the gate's own pin was changed to match, so
  that the gate built the faulty file and ran it.
  - A service that does not look at late names: the run failed where the copy has to go back for the late
    name. It ended with status 3, not 4.
  - A client that does not keep late names: one of its own tests failed, before the run.
  - A service that holds its tree against the ledger's only once in a life: the run failed where the copy has
    to go back for the deposit. It answered instead.
  - A service that asks for what named the pool and not for what named your program: the run failed at the
    first turn of the copy that read by names. It knew no market, and found nothing to do.
- **Seventeen changes to the client, one at a time, against its ten tests.** Among them: two of one slot taken
  in the node's order; no name given to the node to stop at; names asked for back to the first; a late name
  not kept; a failed transaction taken for a late one; a transaction that failed read; a node that is behind
  or busy not asked again; a transaction handed in six times; the address of the node repeated. At least one
  test failed each time.
- **64 altered candidates.** The checker was given a passed candidate with one thing altered. What the relay
  wrote down: an answer with a name more or fewer; a short answer said to be whole, and the other way round; a
  node said to have been behind less often; a transaction not asked for, asked for twice, or in another order;
  a block asked for where there was no gap, and none where there was one; the tree account shown for another
  slot or with another leaf; the two addresses in the other order. The journal: another place, another slot,
  the other reason, twice in a row, no line at all. The record, written anew with every line chained to the
  one before: a place missing, moved or doubled; the line of going back missing or changed; the end of a gap
  missing or said to be something else. The script: another status at the end, another transaction left out,
  a copy that had read what it was not given, a copy that answered where it went back. The address of a
  node: a service that takes one of another machine from the command line, or one from a file others can
  read; a client that repeats it; the third copy said to have been given its node on the command line; its
  file holding the address of another machine; a refused start that repeats the address; a refused start
  missing from the script. And the question that got no answer, the line of the run, the sources with one
  rule changed, and what the ten tests said. The checker stopped at each.
- **Thirteen changed expectations of the checker**, against a candidate as it is: the reach of 100 slots, that
  a name can come late, the place it goes back to, when a place is written down, when a leaf is found short,
  the order of the two addresses, the status it ends with, what a copy has read, how many lives went back, the
  name given to stop at, the number of tests, the number of changes, and the service it compares with. The
  checker stopped at each.
- **The gate itself, made to stop on purpose, twenty ways:** without a prover; with a prover that lists
  another key; with V58A's candidate in place of V62A's; with a V62A candidate that lost its list of earlier
  candidates or one line of it, that has a sealed file changed, or that holds another service, another client,
  another common code or another program source; with a number of ticks it does not take; with each of the
  seven sources it writes edited by one character; with a Python program ended twice by the system; and with
  one killed.
- **The system ending a Python program, and the gate passing all the same.** Once at the first check and once
  at the checker, in one run. Once at the last check, with another signal. Both runs passed, said at the end
  that it had happened, and wrote it down.
- **Six versions of Python**, 3.8 to 3.14: the Python programs inside the gate compile under each, and the
  checker gives the same verdict and writes the same status under each, with warnings treated as errors.
- **Two kinds of shell**: mine, and one that starts from an empty environment as yours does.

Not run: your prover. Every proof of the pool in my sandbox is a stand-in, as in every gate before. Your
machine makes the real ones.
