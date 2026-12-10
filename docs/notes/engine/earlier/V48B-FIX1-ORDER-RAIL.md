# V48B FIX1: orders on the ring rail, measured

A study, not a market. The probe of V48A is registered as a ring on the shielded pool this project has pinned
since V45, and the run measures one thing: how somebody who holds no key of the market trades with it, and what
the ledger sees of that. Under Mollusk, with the released pool program and proofs made by your local prover.
Synthetic keys. Nothing is deployed and nothing here is GHOST yet.

**What FIX1 corrects.** The first run of V48B measured everything on its ledger with real proofs and then stopped
at its last question. I had expected the prover to make no proof for an order carried as a note's application
data. It made one. The rule I had read in the circuit is real, and it is kept one step later than I said: such a
proof names the market's address as a signer, and the pool refuses the transaction until that address signs.
Section 2 and section 6 say it as it is, and this run measures it. The design did not change: orders were built
on ring data, which needs nobody's signature but the maker's.

## 1. The answer in short

1. **An order can be a note.** The trader makes one note that belongs to the market and carries the order inside
   it: which way, the price limit, when it lapses, whom to pay. The market fills it later with a transaction of
   its own. The trader needs no key of the market and the market none of the trader. This is what your decision
   "everyone" needs, and the pool you pinned can do it.
2. **There are two ways to place an order.**
   - *Hidden.* From shielded notes, with one small proof, submitted and paid by a relayer. The transaction names
     nobody: not the trader, not the market. In this run alice bought, sold and was paid back, and her public
     wallet never moved (steps `buy_order`, `sell_order`, `stale_order`).
   - *Public.* From any ordinary wallet, as a plain deposit with **no proof at all**. The ledger shows who
     deposited and how much. It does not show what was bought, at which limit, in which market, or the note the
     buyer is paid (steps `public_order`, `public_fill`).
3. **The market's side is one viewing key.** With that key the service found all four orders on the ledger,
   filled three of them and rebuilt the market's reserves. Whoever holds that key reads every order and every
   trade of the market in full (section 5).
4. **The pool holds no fill to its order.** A fill that paid one token for 1 SOL, against an order that allows at
   most 11,111 lamports per token, was accepted by the released pool program (section 6). The pool checks that a
   transaction balances and that the right address signs. Everything else is for GHOST's own proof, which does
   not exist yet for ring notes. In this run a test key opens that door.
5. **A hidden order fits one transaction only if it is lean.** With its 25 bytes of terms it is 1212 bytes of
   the 1232 a transaction may have. With the address to pay inside it would be 1311. So the note commits to that
   address and the wallet hands it to the service together with the transaction. Fills do not fit one
   transaction and are staged, as V47B already does (section 7).

## 2. How an order works

**The order note.** A note of the pool can carry a hash chosen by its ring: its ring data. An order note is a
note owned by the market's address whose ring data is the hash of the order: side, limit, expiry, a random
number, and the hash of the whole address to pay. The terms travel encrypted to the market's viewing key.

Why ring data and not the note's application data: a note that carries application data makes its owner a signer
of the transaction that creates it. A trader can prove such an order, and the proof names the market's address;
the pool then refuses the transaction however she submits it, and accepts it only through the door where the
market signs. The same order as ring data names nobody and settles through the plain door. Both are in the run
(the lines `APPLICATION DATA NEEDS ITS OWNER` and `CONTROL` at its end). An order as ring data is therefore the
trader's transaction alone, and it does not show which market it is for.

**The fill.** The market's address spends three notes, the order and its two reserves, and makes three or four:
the two new reserves, the trader's payment, and what is returned when an order is filled in part. It does so on
the rail where owners sign, and the market's address signs through its program. Nobody else has to sign and no
trader's proof is needed. The trader finds the payment under a tag that only she and the service can compute.

**The refund.** An order nobody fills is paid back by a transaction its maker builds herself. She holds all it
needs: the note she made, and the fact that a program address spends with a secret that is public. What she
cannot give is the market's signature. In GHOST that door must open for a proof that the order has lapsed and
that the note pays its maker in full; here the test key opens it.

**The fees.** The run's amounts follow your profile, with the middle of its three rates: 3% of the SOL side of
each trade stays with the market, and a payout splits what has gathered 30% to the creator and 70% to the
platform, as two notes.

## 3. What the run did

Thirteen instructions. "Hidden" means: the owner signs inside the proof and a relayer submits.

| step | what | who pays | proof |
|---|---|---|---|
| registration, activation | the probe becomes a ring; governance switches it on | operator | |
| deposit_for_alice | 5 SOL for alice | funder | none |
| deposit_for_the_vault | the token supply and 3 SOL for the market's address | operator | none |
| buy_order | alice, hidden: 1 SOL into an order, at most 11,111 lamports a token | relayer | hidden owner |
| buy_fill | the market pays her 100,000 tokens | service | owners sign |
| sell_order | alice, hidden: 40,000 tokens into an order, at least 9,500 lamports a token | relayer | hidden owner |
| sell_fill | the market takes 30,000 of them, pays 0.291 SOL, returns 10,000 | service | owners sign |
| public_order | bob's public wallet deposits 2 SOL as a buy order | bob | none |
| public_fill | the market pays bob 200,000 tokens, as a note | service | owners sign |
| stale_order | alice, hidden: 0.5 SOL into an order that nobody fills | relayer | hidden owner |
| refund | the order is paid back to her, by a transaction she built | relayer | owners sign |
| fee_payout | 0.099 SOL of fees: 0.0297 to the creator, 0.0693 to the platform | service | owners sign |

25 notes, 11 writes of the tree, 15 spent notes, 4 orders, **25 refusals**, each by its error code. Eleven
proofs from your prover: eight on the ledger and three beside it (section 6). At the end the pool holds 10 SOL
and the whole token supply, and the unspent notes add up to exactly that.

## 4. What the ledger learns

Searched in every instruction of the run, data and account list: each wallet's key, viewing key, nullifier
public key, owner hash, the pool's hash of its key and the hash of its whole address. The same result in the
Rust test and in the separate checker:

| who | where the ledger names them |
|---|---|
| alice, the hidden trader | nowhere |
| the creator, the platform | nowhere |
| bob, the public buyer | once: he signs his deposit |
| the market's address | in the five transactions it signs: three fills, the refund, the payout |
| the service | where it pays the network fee: the fills and the payout |

No order's terms appear in any instruction, and no order's hash except the one the public deposit states.

What the ledger does show:

- **That an order was placed.** A hidden order is a ring transaction whose first body is 28 bytes longer than a
  payment's. Padding every body to one length would hide that; the fill that follows would still show it.
- **Which market filled, and when.** The market's address signs its fills. One address per market means the
  ledger shows which market is active and how often. It shows no amounts and no direction.
- **Three notes out or four.** A fill that returns part of an order is longer. The pool allows padding notes
  that look real; the run does not use them.
- **For a public order:** the wallet, the asset and the amount put in. Nothing of what came out. It does not hide
  that this wallet traded here, nor when.
- **Timing.** An order and its fill follow each other. Nobody learns who placed a hidden order; anybody can see
  that some order was filled.

Fees paid as notes show nothing. Paid as public withdrawals they would show their amounts, and with a known fee
rate that is the traded volume. If nobody is to learn how much was traded, fees must be paid as notes, and the
creator and the platform withdraw when they choose.

## 5. What one viewing key reads

Everything sent to the market's address is encrypted to one viewing key, held by the service. From the ledger
and that key the checker, with its own cryptography, rebuilt:

- the four orders: terms and amount of each, and for the public order the address to pay as well;
- the market's reserves after every fill, ending at the two notes that stand;
- nothing of anybody else's notes: each of the 22 bodies of the run opens for exactly one viewing key.

Two things it needed beside the ledger: the address each hidden order pays, which alice's wallet handed over
with the order, and the openings of the first deposit, which the depositor knows.

What follows for the product:

1. **The service sees every order before it fills it**, with its size and its limit, and chooses the sequence.
   That is the position of the operator of any trading venue. It cannot be proven away by this design; a rule
   that binds fills to the order of arrival is possible, since the ring program sees every order pass, and is
   not built.
2. **The service learns the address every order pays.** Orders that pay one address are linked for the service.
   A wallet can use a fresh address for each order.
3. **Without the key nothing is filled.** Orders then lapse and their makers take them back. The key needs
   custody, backup and a plan for its loss, and each of those widens who can read the market.
4. **The key cannot move money.** Reading is all it does. Moving the market's notes needs the market's
   signature, which only the ring program gives.

## 6. What the pool does not check

Three questions were put beside the ledger, on copies that were thrown away:

1. **A fill that breaks its order.** The same three notes spent, the trader paid one token for her 1 SOL. The
   pool accepted it: the proof balances and the market signed (the line `THE POOL DOES NOT READ ORDERS`).
2. **A public order nobody can read.** A deposit whose body carries other terms than its hash commits to. The
   pool accepted it: a deposit carries no proof. The service finds no order in it, and the money waits for the
   refund its maker can build. A deposit whose hash is no order's hash at all would have no refund. A wallet
   must build these exactly; the deposit door of GHOST can be made to compute the hash itself.
3. **An order as application data.** Your prover makes the proof, and the proof names the market's address as a
   signer. Submitted without that address, with it unsigned, or with a false claim that it signed, the
   transaction is refused (7008, 7009, 7302). Through the market door it settles. Two things follow. A trader
   cannot make such a note alone, which is why orders use ring data. And the market, which signs its own
   transactions, can put application data on its own notes: a place for the market's state when the proof for
   the market door is built.

What the pool does hold, each shown by a refusal:

- every byte of an order as its maker made it: note, terms, tag. Who relays it cannot change it (7008);
- who must sign. The maker of an order cannot move it herself, though she knows its opening (7008, 7009);
- the notes a fill, a refund or a payout pays, and the bodies their owners will read (7008);
- that an order is spent once: the fill that broke the order, proven earlier, is refused after the real one,
  and so is every transaction submitted twice (7043);
- that the market's notes move only through the market door (7303, 7009, 7302);
- that a note with application data is made only with its owner's signature (7008, 7009, 7302).

So the whole safety of a market on this rail sits in what opens the market door. In the probe it is the
operator's key, and whoever holds it can pay the market's notes to anybody. In GHOST it must be a proof, and
nothing else, that the note spent is an order of this market, that the payment goes to the address the order
commits to, in the right asset and within the limit, that what is not used goes back to the same address, that
an order is filled before its expiry and paid back only after, and that reserves and fees move by the market's
rule. That proof is the next thing to build.

## 7. What it costs and what fits

Bytes do not depend on the machine. A transaction of the common (legacy) format may have 1232. The sizes below
include the instruction that raises the compute limit. Compute units and proof times are those of the first run
of V48B on your machine, with the released pool program; this run prints its own.

| transaction | bytes | fits | compute units | proof |
|---|---|---|---|---|
| hidden order (1 note in, 2 out) | 1212, or 1224 with a price per unit | yes, barely | about 208,000 | 0.4 s |
| the same with the address to pay inside | 1311 | no | | |
| public order (a deposit) | 653 | yes | about 50,000 | none |
| fill, three notes out | 1538 | no | about 162,000 | 0.2 s |
| fill, four notes out | 1727 | no | about 160,500 | 0.2 s |
| refund | 1028 | yes | about 151,600 | 0.1 s |
| fee payout | 1661 | no | about 158,500 | 0.1 s |

- **Fills and payouts are staged** over several transactions, as V47B stages its trades, or need the larger
  transaction format. GHOST's own proof comes on top. They are the service's transactions, not the user's.
- **The refund fits**, and that matters: it is the way out that must not depend on the service. With GHOST's
  proof in place of the test signature it still has to fit; that is to be measured when the proof exists.
- **The hidden order has 8 bytes to spare.** Nothing can be added to it. A lookup table for its accounts or a
  leaner body would make room for the address; both are changes to how a wallet writes a transaction.
- **A hidden order needs more than the 200,000 units a transaction has by default**, so it carries the
  instruction that raises the limit; that is in its bytes. The market's transactions stay under 200,000 before
  GHOST's own proof is added.
- **Proving is quick.** The market's proofs take a fifth of a second and use the small keys (9 MB for a refund,
  25 MB for a fill). A hidden owner's order takes 0.4 seconds on your machine and uses the 90 MB key; in a
  browser or on a phone that is the heavy part, and the public order avoids it.

## 8. What this run does not show

1. **No rule of a market.** No price curve, no check of any order. The amounts are written by the test.
2. **No ledger.** Mollusk takes signer flags at face value, charges no transaction fee, has no size limit and
   hands back the prior accounts when an instruction fails.
3. **No service.** Reading the ledger, keeping the book and filling are done by the test in a few lines. A
   service that runs unattended, survives restarts and reorganisations and guards a key is another piece of work.
4. **No staging.** The fills ran as single instructions, which a real transaction cannot carry.
5. **No traffic analysis.** What timing, sizes and the relayer's logs give away is described, not measured.
6. **Not the soundness of the ring keys, nor mainnet's settings.** As in V48A: the ring proving keys come from a
   single-party setup, and only Helius can switch a ring on, and off again.

## 9. What is built next, and what is yours to decide

Built next, in this order unless you say otherwise:

1. **The proof that holds the market door** (section 6): the relation of V47A rewritten for ring notes and for
   orders, with the public actor gone.
2. **GHOST's program as the ring**: a deposit door, an order door for hidden owners, and the market door that
   opens for that proof alone. No operator key, no authority rail, no pause.
3. **The staged fill and the service** that reads, fills and pays out, on a ledger.

Yours to decide:

1. **Both ways in, or one?** The public order is the easy entrance: any wallet, no proof, and the amount paid in
   is public as on any launchpad. The hidden order is the private one and needs a proof, made in the wallet or
   by a prover it trusts. I am building both unless you say otherwise.
2. **Fees as notes.** I am building payouts as notes, so that fees do not reveal volume. Say so if the creator's
   share should instead arrive in a public wallet, with its amount visible.
3. **Who pays the network.** In this run a relayer and the service pay and are not repaid. My proposal: the
   service pays for orders and fills, and the market keeps a small fixed charge from every order, filled or
   paid back, beside the 2%, 3% or 4% trading fee.
4. **Who runs the service and holds its key.** It reads everything (section 5). This is the same question as
   "who runs the service" in the earlier notes, now with its consequences measured.

The questions for Helius of V48A stand: activation of a third-party ring, keys from a ceremony for the ring
circuits, and who may create a token's vault at the pool.

Never deploy the probe. It has a synthetic operator key that anybody can derive.
