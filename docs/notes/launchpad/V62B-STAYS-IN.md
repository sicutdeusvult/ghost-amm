# V62B: the tokens of a launch stay in the pool, seen from the launchpad

LOCAL TEST ONLY. Test keys, a local validator made for this run, a copy of your repository. Never deploy.

## 1. What this gate is

V61B passed on your machine, on the engine of V58A. V62A changed the engine: your program is revision 7 now,
and its door for a wallet's own notes refuses a token that would leave. This gate puts the launchpad on that
engine. It needs the candidate your run of V62A made, so V62A has to pass on your machine first.

It answers three questions.

**Does everything still work on the new program?** The gate runs all of V61B again on the engine of V62A: the
launch, the purchases, the sales, the purchase from inside the pool, what became of every order, and the five
takings out of lamports. The takings out matter most here: they go through the door that changed.

**Is a token that tries to leave refused, with a real proof?** V62A showed your program refusing changed copies
that carried the proof of another transaction. Here the first buyer builds both ways out as a wallet would
that does not use your page: with the pool's SDK, signed by her, proved by your prover. Your program has to
fail both.

**Were the two ways out real?** I found the second one by reading the pool's source, and nobody had run it.
The gate starts one more ledger with your program as it was, revision 6, and takes both ways there. On your
machine that is the released pool and your prover. So this is where it shows whether a token could leave.

The gate never writes to your repository. It works on a copy inside its own folder and leaves a patch. Its
four ledgers and the service's work are in that folder. The validator and the service are stopped when the
gate ends, however it ends. It runs no browser.

No line of the launchpad's own code changes for this gate, only what two files say of themselves. What is new
is in the tests.

## 2. What was added since V61B

- **`tests/ghost-engine-exits.ts`: the two ways out, built.** Not for your page: nothing in your site makes
  these transactions for anybody. It is test code that does what a wallet could do with the pool's SDK alone.
  - In the open: a transaction of a wallet's own note that names a public transfer of the token, from the
    pool's account for it to the wallet's own token account.
  - With nothing in the open: a transaction one of whose outputs names no ring. The pool calls that its
    default ring. The pool's SDK builds such an output when it is told no ring for it.
  - It also reads an instruction as your program of revision 7 reads it, and says which error it gets.
- **Two new steps of the launch test**, on the third ledger, after everything V61B did there.
- **`tests/ghost-engine-exits.test.ts`**, on paper: your run of V62A sent eight changed copies through that
  door. They are read here from the bytes that run kept, and each has to end as that run says it ended.
- **`tests/ghost-engine-before.test.ts`**, on a fourth ledger: what the engine let through before.
- **`tests/ghost-engine-run.ts`** names your run of V62A as the run the tests are held against, and reads the
  transactions of a run that failed.
- **`docs/GHOST_ENGINE.md` and the head of `spend.ts`** say that tokens stay in, and what that does not close.

One thing the building showed. On the rail your wallets use, which hides who spends, the pool's SDK will not
send a note of the default ring to the spender's own address: that would publish who she is. So the test sends
it to another wallet's address. A holder with two wallets would do the same.

## 3. What the run shows

In my sandbox the pool's proofs are stand-ins and the pool does not check them. On your machine the pool is
the released one and your prover makes every proof.

- **On paper, against your run of V62A: 141 tests in 11 files, none skipped.** The 138 of V61B pass against the
  new run as they are. Three are new: the eight changed copies of that run, read here from their bytes, end as
  the run says: three refused for a token in the open, three for a note of the default ring, two handed to the
  pool, which failed them. None of the eight orders the run made of notes is one your program refuses.
- **The first two ledgers, as before:** 7 tests on the ledger of the run, 6 with your service beside it.
- **The third ledger: 19 steps, the 17 of V61B and two new ones.** The 20 transactions of V61B land as they
  did, on revision 7. Five of them take lamports out through the changed door.
- **The two ways out are refused there.** The first buyer states and signs both, and the proofs are asked for.
  - In the open: the node tries the transaction, and your program fails it with 0x1ced, which is 7405.
  - As a note of the default ring: your program fails it with 0x1cee, which is 7406.
  - Nothing is sent. It costs her nothing. No token account is made. Her notes are as they were, and the
    other wallet finds nothing.
- **The gate reads both refused instructions itself**, from the bytes the test handed to the node. The first
  names one public transfer of a token out of the pool. The first output of the second is written as a note of
  the default ring. By the gate's own reading, revision 7 refuses the one with 7405 and the other with 7406.
- **Every token is in the pool.** Of the launched token there are two accounts on the third ledger: the pool's,
  with the whole supply, and its creator's, with nothing. The first buyer has no token account for it.
- **The fourth ledger: what was before.** The gate checks that the engine's program on that ledger is the file
  of revision 6 from your V58A candidate, byte for byte, and not your run's. In my sandbox both ways landed:
  - In the open: half of what the buyer bought went from the pool's account to an ordinary token account of
    her wallet. The gate reads the transaction from the validator: its instruction is one revision 7 refuses.
  - With nothing in the open: half of the rest became a note that names no ring. Another wallet read it. No
    token moved on the ledger. Its instruction is one revision 7 refuses, too.
- **The whole suite of the launchpad passes with the new files in place**, and the web build has the page.

The last lines the gate prints say how many of the two ways landed on the fourth ledger on your machine.

## 4. What it does not show

- **What the pool says, on revision 7, of a token that tries to leave.** Your program fails the transaction
  before the pool is asked. That is the point of the rule. On the fourth ledger, with revision 6, the pool is
  asked.
- **A note of the default ring being spent, or paid out by the pool.** The fourth ledger shows such a note
  being made and read by its owner. Spending it is a transaction of the pool's own, outside your ring, and it
  needs a proving key your prover was not asked to hold for these gates. That the pool pays such a note out on
  its owner's word alone is what the pool's source says. This gate does not run it.
- **That tokens cannot change hands inside your ring.** They can: section 6.
- **Which of the two outcomes the fourth ledger has on your machine.** In my sandbox both ways landed, with a
  stand-in for the prover and a pool that does not check proofs. On your machine each lands, or your prover
  makes no proof of it. If it makes none, that the released circuits take such a transaction is not shown;
  your program refuses it either way.
- **The page in a browser. A sale, a purchase from inside the pool or a taking out from the page. A proof made
  anywhere but on this machine. An indexer. A real network, real funds.** As before.

## 5. What is not built

- **Selling, buying from inside the pool and taking out from the page.** All three need a route to a prover
  and a route to an indexer, and the two decisions of SOLD.md.
- **A rule for a wallet's own transactions inside your ring.** Section 6, the first question.
- **The deposit door refusing a token that has no market.** Section 6, the second question.
- **Somebody else paying for a wallet's transaction. Asking the ledger whether a note is spent. Merging
  notes. A limit on what refunds cost your service. A list of the engine's markets. Your listings. A real
  network.** As before.

## 6. What is yours to decide

Nothing new with this gate. The three questions of V62A stand, and this gate changes none of them:

| Question | If yes | If no |
|---|---|---|
| May holders pay each other in tokens inside the ring, with no fee? | nothing to do: it is so | a new design |
| Should the deposit door refuse a token that has no market? | a small change, its own gate | it stays locked |
| Is it right that SOL cannot move to the pool's default ring? | nothing to do | I see no way for SOL alone |

The first is the one that touches your fees. Nobody outside can list a token that cannot leave. Two holders
who agree can still hand tokens over inside the ring, and pay each other however they like.

Still open: the two of SOLD.md, who makes the proofs when a wallet spends from your page and who pays for its
transaction. The three of REFUNDS.md, the two of PAID.md, the two of POOL-NUMBERS.md and the rest of FLOWS.md.

And whether this patch goes into your repository. Read it first. It replaces the patch of V61B.

## 7. What is in the candidate

- `repo/`: the copy of your repository with everything added. `ghost-engine-v62b.patch`: the same as a patch.
- `GHOST_ENGINE.md`: what the launchpad's code for the engine is, as the patch adds it to `docs/`.
- `evidence/tests-against-the-run.*`: the tests on paper. `evidence/tests-on-the-ledger.*`,
  `evidence/tests-with-the-service.*`, `evidence/tests-of-the-flows.*`: the three ledgers of V61B.
- `evidence/tests-of-what-was-before.*`: the fourth ledger.
- `evidence/launch-transactions.tsv`, `launch-notes.tsv`, `launch-fates.tsv`: what the flows sent, what the
  wallets found, what became of the orders. `evidence/launch-refused.tsv`: the two ways out that were refused,
  each with the error the node named and the instruction as it was handed over.
- `evidence/before.tsv`: what came of the two ways on the fourth ledger.
- `launch/`, `service/`, `before-launch/`: what the service left on each ledger it ran beside.
- `evidence/v62b-results.sha256`: seals the candidate.

## 8. What was run here before this was sent

In my sandbox, on the gate file as it was sent:

- **The gate itself** in five kinds of shell, and once more with your versions of Node and npm.
- **209 altered records against the gate's own look at the third ledger.** The 185 of V61B, and 24 of the two
  ways out that were refused: another error, another order, a line too few or too many, an instruction for
  another door, a transfer of lamports or of nothing in the place of the token's, a note written under the
  other scheme. The check stopped at each.
- **23 altered records against the gate's own look at the fourth ledger**: another amount, slot, account or
  transaction, a way left out or said not to have been sent, and the wrong program file. It stopped at each.
- **The gate made to stop on purpose, ten ways:**
  - without a prover, and with a prover that answers every request for a proof with an error;
  - with the V58A candidate in the place of V62A's;
  - with a repository that already holds the patch of V61B;
  - with a V58A candidate that was changed, and with one that is gone;
  - with a new file changed by one character;
  - with revision 6 as the engine of the third ledger: the flows stopped where a token got out;
  - with revision 7 as the engine of the fourth ledger: the test of what was before stopped;
  - told to end with Ctrl-C while your service ran on the fourth ledger: nothing was left running.
- **The other outcome of the fourth ledger.** With the test code changed so that no proof is made for a way
  out, the gate passed and said so: your program still refused both on the third ledger, and of the fourth it
  said that neither landed and that nothing was sent.

Not run again for this gate: the 174 changes of the launchpad's own code that V61B's tests were tried with.
No line of that code changed here. And the stops of V61B that need a changed copy of the engine's candidate:
a circuit tool newer than its build, and a changed proving key. Their lines in the gate are V61B's.
