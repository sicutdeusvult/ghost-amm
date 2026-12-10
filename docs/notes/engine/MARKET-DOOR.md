# V49A: the proof that holds the market door

Two relations, proven here with a seeded test key and no program around them. Read sections 1, 2 and 11 first.

## 1. What this gate is

V47A FIX1 proved your launch profile as a relation: 1,000,000,000 tokens, a curve from a valuation of 30 SOL
to one of 420 SOL, a fee of 2%, 3% or 4%, 30% of every fee to the creator and 70% to the platform, all
liquidity locked. It left one question open: who holds the key of a pool when anybody may trade.

V48B FIX1 measured the answer on the pinned shielded pool: a trader does not touch the pool. She makes an
**order**, a note that belongs to the market's address, and the market fills it.

This gate is the rule the market's address must obey before it may spend anything. It is written as two
relations of the circuit tool this project has used since V46C1:

- the **market relation**: your launch profile, unchanged, as a relation that fills orders;
- the **refund relation**: an order nobody fills goes back to the address it names.

A program that lets the market's address sign only when one of these two proofs verifies is what makes the
service unable to do anything else with a market. That program is the next gate. Nothing here is deployed,
signed or settled, the keys are test keys anyone can forge, and no independent review has seen either relation.

## 2. How a trade works

1. **The order.** A trader sends lamports (to buy) or tokens (to sell) to the market's address, as a note
   that commits to her terms: which way, the worst price she accepts, the last slot the order is good for,
   and the shielded address to pay. V48B FIX1 measured both ways of making one: from shielded notes, with
   one proof, through a relayer, naming nobody; or by a plain deposit from a public wallet, with no proof.
2. **The fill.** The service reads the order with the market's viewing key, proves the market relation, and
   the market's address spends three notes -- its two reserves and the order -- and makes the two new
   reserves and the note that pays the trader.
3. **Or the refund.** If the order's last slot passes and nobody filled it, anybody who knows the order --
   its maker always does -- proves the refund relation, and the market's address pays the whole note back.

The trader holds no key of the market. The service holds no key of the trader. What the service can and
cannot do is section 6.

## 3. What the market relation allows

Five things, and no sixth:

| | spends | makes |
|---|---|---|
| open a market | the supply note, the one-lamport note | base reserve, quote reserve |
| fill a buy order | base reserve, quote reserve, the order | both reserves, tokens to the order's address |
| fill a sell order | base reserve, quote reserve, the order | both reserves, lamports to the order's address |
| pay the platform its fees | base reserve, quote reserve | both reserves, lamports to the platform's address |
| pay the creator her fees | base reserve, quote reserve | both reserves, lamports to the creator's address |

The price, the fee, the split, the end of the curve and the lock are the rules of V47A FIX1: the same
constraints, with what a buy uses of its order in the place of what a buyer paid. As a check on that,
the checker of this gate prices the ten trades that gate proved again and gets the same numbers. What an
order adds:

- **Whole or not at all.** A fill takes everything the order holds. The one exception is the buy that
  completes the curve: it takes the least payment that completes it, and the rest of the order goes back to
  the order's address as a fourth note. (In this run: an order that held three SOL too many got three SOL
  back, in the same transaction that graduated the market.)
- **The limit.** A price in lamports for a million tokens. A buy pays no more, fee included. A sale is paid
  no less, fee taken off. V48B FIX1 stated its study's limit for one token; on your curve a token costs
  between 30 and 420 lamports, so that unit could not say "one percent". This one can.
- **The last slot.** The window a fill may land in ends no later than the order's last slot.
- **Who is paid.** The note a fill pays belongs to the address the order commits to. The note a claim pays
  belongs to the creator's or the platform's address, which are fixed when the market is opened. Nothing in
  a witness can redirect either.
- **No charge.** There is no fee for making an order and none for a refund. I had proposed a small fixed
  charge per order and dropped it: the service reads an order before it relays or fills it, and can decline.

There is no operation that adds liquidity, removes liquidity, pauses a market, changes a fee, changes who is
paid, or cancels an order.

## 4. The order

An order note is a note of the ring whose owner is the market's address and whose ring data hash is

    Poseidon("GHOSTORD", side, limit, last slot, nonce, Poseidon(owner hash, viewing key hash))

- side: 1 buy, 2 sell. A buy order holds lamports, a sell order holds the market's token.
- limit: lamports for 1,000,000 tokens (1,000,000,000,000 base units).
- last slot: the last slot a fill may land in. A refund may land in any later slot.
- nonce: 64 random bits of the maker's.
- the last element is the shielded address to pay, exactly as the pinned SDK hashes an address.

The 25 bytes of terms travel as V48B FIX1 carried them. Only the unit of the limit differs from that study.

A wallet must get five things right, because no relation can repair them afterwards: the last slot must be a
slot (an order that says "never" is never paid back); the address must be one its owner can spend from; the
order must be sent to the market of the right token; the service must be given the address the order commits
to (a deposit carries it; a hidden order hands it over with the transaction); and the blinding of the order
note must be random, because it is the key to what the trader is paid.

An order cannot be cancelled before its last slot. Until then only a fill can spend it, afterwards only a
refund: the two never race. A wallet that wants "now or never" writes a last slot a minute away.

## 5. The refund relation

Six public fields: the market's address, the ring, the first slot the refund may land in, the private hash
of the shielded pool transaction, and the blinding of the note paid back, sealed.

It proves: the note spent is an order of this market; its last slot is before that first slot; the one note
made holds the same amount of the same asset and belongs to the address the order names. It needs no pool
key, no state of the market and no reserve note. It asks nothing of the order's side, limit or nonce, so an
order no fill could ever take still comes back.

It cannot reach a reserve: a reserve note carries no ring data, and the market relation refuses to make a
reserve note, a payment or a change that carries any.

## 6. Who can read what, and what the service can do

**Public, in the statement of every move:** which market; its ring, fee tier and the two addresses its fees
go to (as owner hashes); that it moved, its version, and the slots the move may land in; the phase before
and after, and so the buy that graduates it. At graduation the reserves are known by rule; at opening too.

**Not in a statement:** whether a move is a buy, a sale or a claim; who made the order; who is paid; how
much; the limit; whether change was paid. (V47A FIX1 published who acted and what the operation was. This
relation publishes neither.) What the shielded pool transaction around it shows -- three notes spent by a
fill, two by a claim, as V48B FIX1 measured -- is for the gate that runs a ledger to state.

**A holder of the pool key (the service) reads:** both reserves and both fee ledgers after every move, and
so the size of every fill and claim. With the market's viewing key it reads every order. It does not learn
who made a hidden order.

**Whoever opened a market reads:** the state it opened with, which is public. The first move after the
opening may choose the next pool key freely; every later key is the successor of the one before. So a
creator can open her market alone, as you decided, and hand the first key to the service; once the service's
first fill has chosen a key of its own, she can read nothing more. (Under V47A FIX1's schedule whoever chose
the first key could compute every later one.)

**The maker of an order reads:** what its fill or its refund paid her -- amount and blinding of the note,
and of the change -- from the statement alone, with the blinding of the order note she made. The service
cannot leave her with a payment she cannot open by writing a bad ciphertext.

**The service can:** choose which orders to fill, in what sequence, and when; decline an order (it then
lapses and is paid back); decide when fees are paid out.

**The service cannot:** take anything out of a reserve except by a fill at the pool's price; pay a fill,
change or claim to another address; fill past a limit or after a last slot; change a fee or the split; stop
or redirect a refund; replace the pool key after the first move.

## 7. Fees

On the curve and after graduation alike: 2%, 3% or 4% in lamports, taken from what a buy uses of its order
and from what a sale is paid, rounded up; 30% of it, rounded down, owed to the creator and the rest to the
platform. Both ledgers are private state inside the quote reserve note. A claim pays one whole ledger to
its address as a note, so a payout does not show the volume it came from.

In this run the first market charged fees on six fills, on the curve and in the pool, and both ledgers were
claimed to zero. evidence/gate-status.json has every amount.

## 8. What changed from V47A FIX1, and what did not

Not changed: supply, both valuations, the graduation amount, the three tiers, the split, rounding, the lock,
the checkpoint and its seven elements.

Changed:

- every note is a note of a ring (the config names it), not of the default ring;
- the third note in is an order, not a note of a trader who signs;
- the public actor, the intent and the operation code are gone from the statement (36 fields became 33);
- a trader's least output became the order's price limit and last slot;
- the buy that completes the curve may leave change;
- claims pay fixed addresses instead of whoever asks with the right key;
- four elements seal what was paid, for the one who was paid;
- the first move may choose its pool key;
- the relation no longer names a tree. V47A FIX1 required tree 0 for every note. The pinned SDK numbers its
  trees and puts a transaction's new notes in the tree the transaction names; a market that can only write
  to tree 0 would stop for good if the shielded pool ever moved on to a second one;
- every hash has a new tag: no state, proof or note of V47A FIX1 satisfies this relation.

## 9. What a program must do

A relation proves a statement. A program must tie the statement to the chain:

- config: the market's address is its own program address for that mint; the ring is its own id; the fee
  tier, the creator's and the platform's address are the ones stored when the market was opened, and the
  platform's is the platform's;
- prior state hash, version, both prior reserve anchors, prior key commitment: the ones it stored; then it
  stores the new ones. With no market stored, the version is 0, which only an opening satisfies;
- the slot window (for a refund, the first slot) against the clock;
- the private transaction hash: the one of the shielded pool transaction it lets the market's address sign;
- and it must sign for nothing else. No operator key, no authority, no pause.

It must also publish the statement, because the checkpoint and the result are how the service and the
trader find their notes.

## 10. What this run shows

- **3 markets, 16 transitions**, one per fee tier: openings, fills on the curve, the buy that graduates the
  first market and returns change, fills in the pool, three claims. Each is priced by the test, held
  against the rules as you state them, built as exact notes and as an SDK transaction whose only signer is
  the market's address, accepted by the relation, proven, verified and exported.
- **2 refunds**: a buy order and a sell order nobody filled.
- **14 transitions and 2 refunds exactly at a limit**, proven: the least buy, the least sale, a fill at
  exactly its limit, the curve completed to the lamport and with one lamport of change, a pool left with one
  unit, a quote note filled to the last lamport, new notes in another tree, an order no fill could take.
- **223 witnesses refused by the market relation and 36 by the refund relation**, each at the one line it
  must fail first, natively and then by the circuit tool: one unit past every limit above, a fill paid to
  another wallet, an order of the other side, a fill after the last slot, change that is kept, a claim paid
  to the service, a reserve note made into an order, a refund of a reserve, a refund one slot early, a
  result the trader could not open, a pool key replaced after graduation.
- Every checkpoint reopened with its key, and not with the key before it, the key after it, a neighbouring
  key, another market's key or the key the opener could compute. Everything paid reopened by the one it
  was paid to, and not with another secret or by another wallet.
- Sizes: a proof is 256 bytes; with its statement 1,312 bytes for a move and 448 for a refund. A program
  rebuilds most of a statement from what it stores, so less than that travels.

## 11. What it does not show

- No program exists. Nothing checks a signature, a slot or a stored state. Section 9 is a list, not a test.
- No shielded pool proof is made here. V48B FIX1 made them for these shapes with a stand-in signature
  where this proof belongs; the two have not yet run together.
- The service does not exist: nothing here reads an order from a ledger, sequences fills or publishes a
  price. How the first pool key of a market reaches the service is not built either.
- **Sequence.** The relation fixes the price given the state. It does not fix the order of fills. Whoever
  sequences them can place its own orders around another's, inside that order's limit. The limit is the
  trader's protection; a rule on sequence is not written.
- **Fees wait for the service.** A claim needs the pool key. If the service stops, fees stay owed in the
  pool: not lost, not payable. Traders are not in that position: a refund needs no key.
- **A lost pool key stops a market for good.** Every key after the first move follows from that move's key,
  so there is one secret per market to keep. How it is kept is not decided.
- A claim's note is delivered like any shielded transfer; its sealed copy is for a holder of the pool key,
  not for the creator.
- The key is seeded. The relation is not reviewed. Neither I nor this test can stand in for an audit or a
  ceremony.

## 12. Yours to decide

1. **Who runs the service and keeps the pool keys and the viewing key**, and how they are backed up. Still
   open from V48B FIX1; section 11 says what depends on it.
2. **Cancelling.** Built: an order cannot be cancelled before its last slot. Letting its maker cancel at
   any time is a small change to the refund relation; it lets anybody waste the service's fills by
   withdrawing an order as it is filled. I am keeping it as built unless you say otherwise.
3. **Sequence of fills.** Do you want "first made, first filled" as a rule the proof enforces? It costs a
   larger relation and a public order book position. Not built.
4. **"Taxes".** I read it as the three trading-fee tiers. If you mean anything else, say so.
5. Open from before: how coarse the published price is; other pair tokens than SOL; which relations go to
   the audit; the three questions for Helius.

Next: the program that is the ring -- a deposit door, an order door, and a market door that opens for
these two proofs and for nothing else -- then the service and a ledger run where both proofs meet.
