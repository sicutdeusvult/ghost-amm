# V62A: tokens stay in

LOCAL TEST ONLY. Synthetic keys, two seeded verifying keys, a local validator made for this run. Never deploy.

## 1. What this gate is

You decided on 4 December: the tokens of a launch stay in the pool. Up to V58A your program did not hold to
that. This gate changes the program so that it does.

It is the first change to the program since V52A. So this gate builds the program again, on your machine, and
runs the old test of every door against the new file before anything else.

There were two ways out, not one. Both went through the same door of your program: the door a wallet uses for
its own notes. I knew the first when I asked you. I found the second while I read the pool's source for this
gate, and it would have stayed open if only the first had been closed. Section 2 says what each is.

It is an engine gate. Its candidate takes the place of V58A's as the engine the launchpad's gates start from.

## 2. What changed

**The program, in one door.** Your program has doors. A deposit comes in through one. A market's own notes move
through two, and only with a proof of the market's rules. A wallet's own notes move through the fourth: this
is how a holder makes an order from a note, and how lamports are taken out. Up to V58A that door asked one
thing of a transaction: that its owners authorize it. Now it asks two things more.

| What a transaction for a wallet's own notes carries | Before | Now |
|---|---|---|
| A public transfer of a token, in or out | passed on to the pool | refused, code 7405 |
| An output marked as a note of the pool's default ring | passed on to the pool | refused, code 7406 |
| A public transfer of lamports | passed on to the pool | passed on to the pool |
| Nothing in the open, no marked output: an order, a payment | passed on to the pool | passed on to the pool |

**The first way out: in the open.** The pool can pay a token out of a note into an ordinary token account.
That is how lamports leave, and V60B showed it for lamports. Nothing stopped the same for a token. The door
now refuses any transaction that names a public transfer of a token. It refuses a deposit of a token the same
way: a token enters the ring through the deposit door, as the supply of a launch does, and nowhere else.

**The second way out: without anything in the open.** Your notes are notes of a ring: the pool lets them move
only in a transaction your program signs. The pool also has notes that belong to no ring. It calls that its
default ring, and it spends and pays out those notes with no signature of anybody's program. The pool's
circuits allow a transaction of a ring to make such a note. The source says so in as many words: every real
note of a ring's transaction "either belongs to the signing ring or to the default ring". So a holder could
have sent one transaction through your door that moved nothing in the open and turned her tokens into a note
of the default ring. From there your program has no say: the pool pays such a note out on its owner's
signature alone.

**How the door closes the second.** It cannot see what a hidden note holds. It can see how the pool will treat
each output. The pool publishes the owner of an output only if the output's body is marked in a certain way
(a first byte, a length that fits, and a scheme byte of 3). And the pool's circuits accept a real note of the
default ring only where its owner is published. So a transaction without a marked output can make no note of
the default ring that anybody can spend. The door refuses a transaction with a marked output. It uses the
pool's own function for the test, on the same bytes the pool will read. A note of your ring has the scheme
byte 4 there, and every order and payment so far has passed with it.

**What did not need changing.** The two doors of a market take no public transfer at all, and both relations
fix every note of their transaction to your ring. The deposit door brings in and takes nothing out. Your
program hands three kinds of instruction to the pool and no other: the registration of the ring, a deposit,
and a transaction of the ring. The ring has no authority that could move notes without their owners: it was
registered with none.

**What the change is, in the source.** Six places: four are what the program says of itself, one names the
pool's test among what it takes from the pool's interface, one is the door. The checker writes all six out and
holds the program against the source V52A built, which the candidate keeps beside it.

**Nothing else changed.** The service, the common code, the service's client for a node and its front door are
V58A's, byte for byte. The relations and both verifying keys are the ones every gate since V49A sealed.

## 3. What the run shows

In my sandbox the pool's proofs are stand-ins. On your machine they are real, and so is the pool.

- **The program builds.** For SBF, as V52A built revision 6, with no stack frame overflow. The file is another
  file than the one V52A built.
- **The old test of every door passes on the new file, unchanged.** It is the test V49B sealed, run under
  Mollusk: sixteen transitions, two refunds, 27 pool proofs, and 172 refusals, each with the code V49B expects.
  Eight of its transactions go through the changed door: orders made of shielded notes.
- **The whole run of V58A passes on the new program.** The same 78 transactions, on the pinned validator, with
  the service as a process of its own. The eight orders made of shielded notes go through the door as they
  did. The checker reads each from its bytes: no public transfer, no marked output.
- **Eight changed copies fail, each as it must.** Before bob's sale to the pool is sent, six changed copies of
  it are sent, and before carol's last order two. Each is the order's own instruction, from the same relayer,
  with one thing changed.

| The copy | What was changed | Who refused it | Code |
|---|---|---|---|
| tokens_out | a withdrawal of one unit of the token added | your program | 7405 |
| tokens_in | a deposit of one unit of the token added | your program | 7405 |
| lamports_and_tokens_out | such a withdrawal added behind one of a lamport | your program | 7405 |
| marked | the one output of an order without a rest marked for the default ring | your program | 7406 |
| first_marked | the first output of an order with a rest marked | your program | 7406 |
| second_marked | the second output of that order marked | your program | 7406 |
| lamports_out | a withdrawal of one lamport added | the pool | 7008 |
| no_mark | the scheme byte of a mark, with a length that does not fit | the pool | 7008 |

- **The last two show what the door does not stop.** A lamport in the open goes through to the pool. So does a
  body that only looks like a mark: the pool does not count it as one, and neither does the door. The pool
  refused both because the proof they carry is the order's, and no proof of them.
- **The checker holds each copy against its order.** The same accounts and the same bytes as the order when it
  landed, but for the one change the script names and the accounts the pool's SDK names for it. It says what
  the door does with each from the bytes, with its own reading and its own statement of the pool's test.
- **Every token is where it was.** At the end the pool's accounts hold the whole supply of each of the three
  tokens, and the creator's token accounts hold none. A copy that failed cost its relayer 5280 lamports and
  changed nothing else.

## 4. What it does not show

- **What the pool would say of the six with a proof of their own.** A changed copy carries the proof of its
  order. Your program refuses the six by what they say, before the pool reads a proof. That is what a door is
  for, and it is all this run shows of them.
  - That a token can leave in the open through the door of V58A, I showed by hand in my sandbox while I built
    V60B: half of a holder's note of a launched token went to his own token account. My sandbox pool does not
    check proofs. Your machine has not run it.
  - That a note can leave for the default ring, nobody has run. It is what the source of the pool's circuits
    says, at the version we pin. I did not make such a transaction.
  - Both can be tried on your machine with your prover, against V58A's engine and against this one. That
    belongs in the launchpad's gate after this one: JavaScript is where your prover has made every proof of a
    wallet so far.
- **A withdrawal of lamports on the new program.** The copy with a lamport reached the pool and failed for its
  proof. That shows the door lets it through, not that the pool pays. V60B and V61B took lamports out through
  the program V52A built. The launchpad's gate after this one has to do it through this one.
- **The pool's circuits themselves.** The second rule rests on two things the pool's source says: where the
  pool publishes an owner, and that a real note of the default ring needs its owner published. I read both. I
  did not test the circuits, and the keys your prover holds were not made by me. If the released circuits are
  stricter than the source, the rule refuses something that could not have worked anyway. It cannot let more
  through than the source says.
- **A pool that changes.** The rule holds for the pool as it is. Whoever can replace the pool's program can
  change what a mark is, and what a ring may do.
- **Anything about a real network.** One validator on one machine, as in every run so far.
- No independent review has looked at the relations, the program or the service.

## 5. What it means for a holder, and for you

- **A holder sells to the market, or holds.** She cannot send her tokens to an exchange, to an ordinary wallet,
  or to the part of the pool where your program has no say.
- **Tokens can still change hands inside your ring, without your market.** The door passes any transaction that
  its owners authorize and that moves nothing out. One holder can pay another holder's shielded address in
  tokens, and be paid in a note of SOL, and no fee of yours is taken. This gate does not close that, and the
  door cannot: it does not see who owns a hidden note. Closing it would mean that a wallet's own transaction
  needs a proof of your rules too, as a market's does. That is another design, and a larger piece of work.
  What this gate does close is every venue outside: nobody can list a token that cannot leave.
- **SOL in your ring cannot move to the pool's default ring either.** The door cannot see which asset a hidden
  note holds, so it refuses every marked output. SOL leaves as lamports, in the open.
- **A token that is no launch's would be locked.** The deposit door does not look at the mint. If somebody
  deposits another token into your ring, nothing takes it out again. Nothing in the launchpad makes such a
  deposit.
- **There is no way back built in.** Your program has no administrator and no switch, and that is on purpose.
  On a real network this rule holds for as long as the program does. Decide it before real tokens exist.

## 6. What is yours to decide

New with this gate:

| Question | If yes | If no |
|---|---|---|
| May holders pay each other in tokens inside the ring, with no fee? | nothing to do: it is so | a new design |
| Should the deposit door refuse a token that has no market? | a small change, its own gate | it stays locked |
| Is it right that SOL cannot move to the pool's default ring? | nothing to do | I see no way for SOL alone |

The first is the one that matters for your fees. Section 5 says why the door cannot close it.

Still open: the two of SOLD.md, who makes the proofs when a wallet spends from your page and who pays for its
transaction. The three of REFUNDS.md, the two of PAID.md, the two of POOL-NUMBERS.md and the rest of FLOWS.md.

## 7. What is in the candidate, and what was run against this gate

- `program/src/lib.rs`: the changed source. `reference/v58a/lib.rs` holds the source V52A built, and the
  checker writes out every change between them. `sbf/ghost_atomic_cpi_gate.so`: the program this gate built.
- `regression/`: what the test of V49B left when it ran against that program. The test itself is
  `host/tests/market_ring.rs`, taken from V49B's candidate and pinned.
- `host/src/`: the service, the common code, the client for a node and the front door. V58A's, pinned.
  `reference/v58a/` holds V58A's own files, and the checker holds each against them.
- `host/tests/signed_service.rs`: the test. `check.py`: the checker. `bridge.py`: the bridge, V58A's lines.
- `snapshots/refused-*`: every transaction that failed, as it was sent. The eight copies are among them.
  `snapshots/script.tsv`: every step of the run and what came of it.
- `evidence/gate-status.json`, `evidence/postcheck.txt`: the checker's status and what it said.
- `evidence/v62a-results.sha256`: seals the candidate.
- Everything else is as in V58A's candidate, and `REFUNDS.md`, `POOL-NUMBERS.md` and `SUITE.md` still say what
  that is.

Run against this gate in my sandbox, where the pool's proofs are stand-ins:

- **Thirteen wrong doors.** The door was changed in one way at a time, the program built again, and the run
  made against it. Each time the test had to fail, and did: a door that lets a token in the open through, or
  a marked output; that refuses only a withdrawal of a token, or only a deposit; that looks at the first
  public transfer only; that refuses lamports in the open too; that takes a transaction with no public
  transfer for one of a token; that looks at the first output only, or at the last only; that refuses only
  when every output is marked; that takes the scheme byte alone for a mark; that swaps the two codes; and
  that takes your ring's own scheme byte for a mark.
- **69 altered candidates.** The checker was given a passed candidate with one thing altered: thirty for what
  this gate added, thirty of V58A's and nine of V57A's again. For this gate: a copy said to have been refused
  with another code, by another signer, at another fee or in another slot; a copy's bytes with another kind
  of transfer, another amount, another order of two transfers, another scheme byte, another length, the mark
  on the other output, or another proof; a copy naming another token account, or naming it as not written to;
  the script saying a copy was changed in another way, or made from another order, or leaving one out, or
  saying it landed; a wallet said to have got the lamport; the pool said to hold a unit less of a token; the
  program's source with a rule gone, with the codes mixed, with one output looked at, or saying something else
  of itself; the kept sources changed; and the run's own line with other counts. It stopped at each.
- **Fifteen changed expectations of the checker**, against a candidate as it is: what counts as a mark, what
  the door refuses, the three codes, the list of copies, what a copy moves and to whom, what the relayer paid,
  the list of changes to the program, the source it holds the program against, and where the tokens are. The
  checker stopped at each.
- **The gate itself** in five kinds of shell, and made to stop on purpose: without a prover, with a prover that
  lists another key, with V57A's candidate in place of V58A's, with a V58A candidate that lost its list of
  earlier candidates or one line of it, that has a sealed file changed, or that holds another service or
  another program source; with a V49B candidate that holds another test; with a number of ticks it does not
  take; and with each of the seven sources it writes edited by one character.
- **Two edits that carry their pin with them.** The common code edited together with its pin: the run passed
  and the checker stopped, because the file is no longer V58A's. The door opened for a token, together with
  its pin: the gate built that program, the old test passed on it, and the run failed at the first changed
  copy.
