# V58A: the service pays back what nobody can fill any more

LOCAL TEST ONLY. Synthetic keys, two seeded verifying keys, a local validator made for this run. Never deploy.

## 1. What this gate is

An order has a last slot. After it nobody can fill the order, and what the order holds stays with the market's
address until somebody builds its refund. Up to V57A only its maker did that: two proofs of her own, and
somebody to send the transaction. A buyer who made her order on your page cannot do that yet. Her money would
sit there.

In this gate the service pays such an order back by itself.

It is an engine gate. It runs the whole run of V57A again with the changed service, three transactions longer.
Its candidate takes the place of V57A's as the engine the launchpad's gates start from.

## 2. What changed

**One thing the service does when it has nothing else to do.** A turn of the service delivers one transaction
or none. First a payment of fees somebody asked for; then the oldest order it can fill. That is V57A. New: if
there is neither, it looks for the oldest order it can read whose last slot is before the slot it was told, and
pays it back.

| What | Before | Now |
|---|---|---|
| An order whose last slot has passed | stays until its maker pays herself back | the service pays it back |
| What the service's wallet signs | market doors | market doors and refund doors |
| How the service is started | 14 things it is told | 15: the folder of the refund relation is the last |
| The service's source | V57A's | V57A's with 10 changed places, each written out in the checker |

**What a refund of the service is.** The refund a maker builds, unchanged, by the same lines of the common code:
one note of the market in, one note of the address the order names out, the whole amount, good from the slot
after the order's last. It needs no key of anybody. The program signs for the market's address, as it does for
a maker. So it does not matter whose market the order is of, or whether the service runs that market.

**What the service checks before it proves.** That the relation's own rules accept the refund. An order whose
refund cannot be built is kept back for as long as the process lives, and the turn goes on to the next order.
That matters: anybody can put an order on the ledger that pays an address nothing can be encrypted to. Such an
order must not stand in the way of any other.

**How it waits.** As for any delivery: its node runs the transaction once before it sends it, and the service
waits until the ledger has confirmed it, at most 32 slots from the slot it was told.

**A maker can still pay herself back.** Whoever comes second, she or the service, finds the note spent. The
pool refuses the second refund. Nothing is paid twice.

**What did not change.** The program, both relations, the common code, the service's client for a node, its
front door, the lines that put its binary together, its record of the ledger, its doors and what they answer.
The words of STATUS are the same: an order that was kept back still counts among `orders`, and the turn that
kept it back says `kept_back=<leaf>`.

**What the launchpad has to change.** One thing: it starts the service with one more argument. The next
launchpad gate does that.

## 3. What the run shows

Everything V57A showed, again: three markets, 18 orders of which 13 are filled and 5 paid back, the service
stopped and started ten times, its record cut off, a false record refused, an indexer that lies, every wallet
reading its 27 notes with the pool's SDK. Now 78 transactions, 14 of which fail on the ledger as they must.
The checker predicts the 186 answers and 26 turns.

New:

- **The service paid back two orders.** A small order of a public wallet, which it had never filled because its
  fee was below the least the service works for; and an order made of shielded notes that was good for two
  slots. Each note went whole to the address its order names. Each maker opened what she was paid with the
  blinding of her order note, as after any refund.
- **Filling comes first.** The turn before the first refund was told a slot after the small order's last, too.
  It found an order it could fill, filled it, and left the small one where it was.
- **Each of the two makers then sent a refund of their own**, not knowing. The pool refused both: the note was
  spent. Their relayer lost the fee of a failed transaction, 5350 lamports, and nothing else happened.
- **An order nobody can be paid for did not stop anything.** A stranger made a second order that pays the
  address nothing can be encrypted to, good for two slots, just before the order made of shielded notes. Both
  lapsed. The service met the stranger's first, found out that its refund cannot be built, kept it back, and
  paid the other back in the same turn. Each later life of the service found that out again, once: four lives.
- **Three orders were paid back by their makers, as before:** one the service cannot read, one whose maker came
  before the service's next turn, and one of the market the service does not run, in the old way with a stage.
- **What a refund costs.** 10350 lamports from the service's wallet: 5000 for the pool's tree and 5350 for the
  transaction. A fill costs it 10500 and earns it a fee of at least 30000. A refund earns it nothing.
- **The checker holds all of it against its own statement of the policy.** It says for every turn whether an
  order must be paid back, which one, and which must be kept back. It reads the two refund doors the service
  signed from their bytes, rebuilds the statement the program wrote, opens the note that was paid back, and
  takes the cost from the service's wallet to the lamport.

## 4. What it does not show

- **A refund of an order of a market the service does not run.** The one such order of the run is still good
  when the service last looks, and its maker pays herself back. Nothing in a refund depends on who runs the
  market; no run shows it.
- **A refund that is lost on its way, late, or stopped with the service.** Every refund of the service in this
  run lands, and the service hears so. If one were lost, the service would give up after 32 slots and build
  another at its next idle turn. A refund has no last slot on the ledger: should the lost one turn up later,
  one of the two fails and costs its fee.
- **A maker and the service sending at the same moment.** Here the service is always first by many slots. If
  both are on their way, one fails on the ledger and costs its sender the fee of a transaction.
- **A turn that is told the very last slot of an order.** The test always waits for the slot after.
- **A life that works by itself paying an order back.** The two refunds are in turns the test asked for. The
  life that works by itself meets only the order it keeps back.
- **An indexer asked about a refund.** The two refunds are made by lives that were given none.
- **The mutants and the faults of V54B, again.** As in V57A: for this gate I ran what section 7 lists.
- **Anything in a browser, a real network, an indexer of the pool, real funds.** As before.

## 5. What a refund costs you, and how that can be used against you

A refund earns the service nothing and costs it 10350 lamports. The relation pays the note back whole: there
is no place in it for a fee, and I did not change the relation.

So anybody can make the service spend. He makes an order that cannot be filled, good for a few slots: a limit
nobody sells at is enough. It costs him the fee of his deposit, about 5200 lamports, and his money comes back
whole, paid for by you. For every lamport he spends, your service spends about two.

What bounds it: the service delivers one transaction a turn, and only when it has nothing to fill. At one
refund every two seconds that is about 0.45 SOL a day, for as long as somebody keeps it up, at about half that
cost to him. Orders of honest people wait behind his in the same line: oldest first.

Nothing in this gate limits it. There is no least amount, no budget and no switch. Section 6 asks you.

What it does not put at risk: nobody's money but the service's own wallet. A maker can always be paid back by
her own refund, whatever the service does.

## 6. What is yours to decide

1. **Whether refunds by the service should have a limit, and which.** The choices I see:
   - a budget: so many lamports a day for refunds, and after that makers pay themselves back;
   - only orders the service was told of: an order made through your page is known to your server, and it could
     tell the service which orders are its users';
   - a pause between two refunds;
   - nothing, and you watch the wallet.
   A least amount does not help: his money comes back whatever the amount is.
2. **Whether a refund should cost its maker something.** Then the relation has to change: a new circuit, a new
   verifying key in the program, a new revision of the program. That is the one clean answer to point 1, and
   it is the most work.
3. **How long an order from your page is good for.** Still open from FLOWS.md. It now also says how long a
   buyer waits for her money when her order is not filled: its life, and then the service's next idle turn.

Still open: the other points of section 6 of FLOWS.md, the two of POOL-NUMBERS.md and the two of PAID.md.

## 7. What is in the candidate, and what was run against this gate

- `host/src/service.rs`: the changed source. `reference/v57a/` holds V57A's, and the checker writes out every
  change between them. `host/src/core.rs` is V57A's, byte for byte.
- `host/src/node.rs`, `host/src/door.rs`, `host/src/bin/ghost-service.rs`: V57A's, taken and pinned.
- `host/tests/signed_service.rs`: the test. `check.py`: the checker. `bridge.py`: the bridge, V57A's lines.
- `work/service-a/refund-*`: the two refunds the service proved. `snapshots/script.tsv`: every turn.
- `evidence/gate-status.json`, `evidence/postcheck.txt`: the checker's status and what it said.
- `evidence/v58a-results.sha256`: seals the candidate.
- Everything else is as in V57A's candidate, and `POOL-NUMBERS.md` and `SUITE.md` still say what that is.

Run against this gate in my sandbox, where the pool's proofs are stand-ins:

- **Eight changes to the new lines of the service**, each put into the service and taken through the whole run
  and the checker. Seven must be noticed, and were, by the test: the service paying back an order that is still
  good (its node refused the refund before sending it: the ledger's clock had not reached the order's last slot);
  paying back before it fills; ending its turn when a refund cannot be built; forgetting which order it kept
  back; paying back the newest first; building a refund that is good from the last slot of its order instead of
  the slot after; and naming another first slot in the door than the one it proved.
- **One of the eight this run cannot notice**, and did not: the service paying back in the very last slot of an
  order. No turn of the run is told that slot, as section 4 says.
- **39 altered candidates.** The checker was given a passed candidate with one thing altered, thirty for what
  this gate added and nine of V57A's again. For this gate: the script saying a turn was idle that paid back, or
  paid back without keeping the older order back, or kept it back twice in a life, or not again in a later one;
  the refund that came second said to have landed, or to have failed for another reason; the journal saying
  otherwise than the script; the refund door of the service with another first slot, another mint or another
  result; a relayer as its signer, another fee, a lamport less from the service's wallet; the note paid back
  with another amount or another owner; one caught failure less in what the service said; the run's own line
  with other counts; and the sources changed. It stopped at each.
- **The gate itself** in five kinds of shell, and made to stop on purpose: without a prover, with a prover that
  lists another key, with V54B's candidate in place of V57A's, with a V57A candidate that lost its list of
  earlier candidates or one line of it, that has a sealed file changed, or that holds another service; with a
  number of ticks it does not take; and with each of the six sources it writes edited by one character.
