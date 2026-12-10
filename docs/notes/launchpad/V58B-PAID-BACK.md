# V58B: an order that was not filled comes back

LOCAL TEST ONLY. Nothing is deployed. The only keys that sign are the run's test wallets and the service's test
key, and what they sign goes to validators on this machine that this gate starts and stops.

## 1. What this gate is

V58A made your service pay back an order whose last slot has passed. This gate is the launchpad's side of it:
a buyer whose order was not filled sees her money come back, on the page, and is told what it is.

It takes the place of V57B. It runs everything V57B ran, on the engine of V58A, and its patch holds everything
that one's patch held.

The gate never writes to your repository. It works on a copy inside its own folder and leaves a patch. Its
three ledgers and the service's work are in that folder. The validator and the service are stopped when the
gate ends, however it ends. It runs no browser.

## 2. What changed since V57B

No new file. Twelve of V57B's changed. With V57B's: 32 new files, and the same five lines in two of yours.

`ge/` stands for `ghost-engine`.

| File | What changed |
|---|---|
| `shared/src/ge/notes.ts` | `paidBack()`: whether a transaction went through the engine's refund door |
| `shared/src/ge/flows.ts` | `paid()` says of every note whether it is an order paid back |
| `shared/src/ge/order.ts` | A comment: who pays an order back |
| `web/src/ghost-engine.ts` | The words for such a note: "paid back in slot ...: an order of yours ..." |
| `web/ghost-engine.html` | The hint under "Orders you made here" says that an order comes back, and where to look |
| `docs/GHOST_ENGINE.md` | Says how an order comes back, and what is still missing |
| `tests/ghost-engine-stand.ts` | Starts the service with the folder of the refund relation |
| `tests/ghost-engine-service.test.ts` | The same |
| `tests/ghost-engine-launch.test.ts` | The order that is left alone is good for sixty slots, and comes back |
| `tests/ghost-engine-run.ts` | Reads a run of V58A, and the door each of its transactions went through |
| `tests/ghost-engine-notes.test.ts` | The new function, on made-up transactions and on the run's own refunds |
| `tests/ghost-engine-web.test.ts` | The new words |

**How the launchpad tells an order paid back from a payment.** Your engine has two doors a note can come
through. The market door: a fill, its change, a creator's fees. The refund door: an order paid back. `paid()`
already asks a node for the market's newest transactions. It now looks at which door each went through, by
the first byte of the engine's instruction, and says so of the notes that transaction made.

It does not matter who sent the refund: your service, or the maker herself.

**What it means for the service.** One more thing it is told when it starts: the folder of the refund relation.
Whoever starts your service has to give it that, or it does not start.

**What it means for the buyer.** She makes an order. If the price has moved past her tolerance when the
service looks, the order is not filled then. It stays where it is, and is filled later if the price comes back
within its limit by its last slot. If it does not, the service pays it back the next time it has nothing else
to do, and she finds a note in SOL under "What this market paid you". She does nothing.

## 3. What the run shows

Everything V57B showed, on the engine of V58A: the tests on paper (109 now), the 21 transactions on the first
ledger, the market of V56A with your service on the second, the flows on the third.

**New, on paper, against your own run of V58A.** That run holds five transactions that went through the refund
door: four that carried their payload and one that found it in a stage; two sent by your service, three for
their makers. The launchpad's code is handed the 32 transactions of that run's ring as a node would hand them
out, a page of ten at a time. It has to say of the five notes those five made, and of no other note of the
run, that they are orders paid back. On your machine that is your run's real transactions, with real proofs.
The gate prints the line that begins `refunds:`.

**New, on the third ledger.**

| Step | What happens |
|---|---|
| A third wallet buys with no tolerance, good for sixty slots | The service looks in time, and leaves it |
| Its maker looks at the ledger | Nothing |
| The creator asks for her fees | Paid, as before. The order is still there |
| The order's last slot passes | The test waits for it |
| The service's next turn | It pays the order back, through the refund door |
| Its maker looks at the ledger | One note: 1 SOL, all the order held, and it says that it is an order paid back |
| The two buyers and the creator look | What they held before. None of it is an order paid back |
| The service's turn after that | Nothing to do |
| The price | Has not moved |

**Then the gate looks for itself.** It asks the validator for the four transactions your service's wallet paid
for. Three went through the market door. The fourth went through the refund door: it names the mint of the
market and, last and for reading only, the market's account. It names the first slot it is good in: that slot
is after the slot the order landed in, by sixty-one at most, and the refund landed in it or later. The four
cost the service's wallet 41850 lamports: 10500 for each market door and 10350 for the refund. The gate asks
for the order's own transaction too: it took one SOL from its maker, and the note that came back holds one
SOL. And the note the launchpad called an order paid back is the one the refund door made, and no other.

What the gate cannot see is how much a note holds: that is encrypted. For the three payments it checks the
place in the tree, the commitment, the slot and the door. For the order that came back it also holds the
amount the wallet read against what the order's transaction took.

The circuit tool verifies again every application proof the service made: four on the second ledger; six on
the third, five of them under the key of the market relation and the refund under the key of the refund
relation.

**In a browser, here, once.** Not on your machine: the gate runs no browser. A headless Chrome opened the page
on a local ledger, made a wallet, and launched a token. Somebody else placed three SOL first. The page ordered
one SOL, within 1% of the estimate, good for about a minute. Your service filled the older order, what the
page shows the market to be worth went from 30 to 35.6 SOL, and it left the page's order alone. The page
looked: "This market has paid this wallet nothing." A minute later the order's last slot had passed, and the
service's next turn paid it back.
The creator asked for her fees. Then the page looked again, and said:

    2 notes of yours. All of them are unspent, as far as the transactions that were read go.
    1 SOL, paid back in slot 259: an order of yours that was not filled
    0.027 SOL, paid in slot 263

The picture `ghost-engine-page-5-an-order-that-came-back.png` is that.

### What this showed that you should know

**1. "Can take a while" is the honest word for the page.** The service pays back when it has nothing else to
do. On a busy market, fills come first. The page's hint says so. How long an order is good for is still yours
to decide (FLOWS.md, section 6): it is now also how long a buyer waits for her money.

**2. A buyer who was paid back holds a note, not lamports in her wallet.** The SOL comes back into the pool,
as a note of your ring. She cannot take it out until the page can prove for her wallet: the next stage. So
this gate takes away the worst case, lamports stuck in an order forever, and leaves the second worst: lamports
safe, hers, and out of reach for now.

**3. The refund costs your service 10350 lamports and earns it nothing.** REFUNDS.md, section 5, says how
somebody can use that against you, and what bounds it. Nothing limits it yet.

**4. The reading still goes by market, and reads its newest fifty transactions.** As before. A refund is a
transaction of the market like any other, so a busy market moves it out of that window too.

**5. The page does not say which of your orders came back.** It lists the note: so much SOL, paid back, in
which slot. Under "Orders you made here" the order still reads "good until slot ...". With two orders of the
same size, a buyer cannot tell from the page which one came back. It could: your engine publishes every note
it pays for an order, a fill or a refund, with a tag made from that order, and the browser keeps what it
takes to make that tag again. Then the page could say of each order what became of it: filled, paid back, or
still waiting. That is not built. On the launchpad's side it is what I would build next.

**6. From the page, the tightest tolerance is 1%.** An order from the page is left alone when the price moved
between the estimate and the service's look, as in the browser run above. The test on the third ledger uses
no tolerance at all, which the page does not offer. What is shown is rounded down, so such an order is filled
only where the true price happens to be a round number.

## 4. What it does not show

- **A note of your ring being spent.** A sale, a withdrawal, an order from shielded notes: all need a proof
  from the wallet. None is built.
- **A maker paying herself back from the page.** The engine lets her. The page cannot prove for her. On paper,
  the launchpad reads the three refunds that makers sent in your run of V58A, and says what they are.
- **An order paid back while the market is busy.** Here the service has nothing else to do when the order
  lapses.
- **An order in the token paid back.** The one order of this run that comes back holds SOL. The words for a
  note of tokens that came back are tested on paper only.
- **A browser on your machine, and a wallet extension.** As before.
- **Your server as a whole, a market that completes its curve, a service that runs by itself.** As before. On
  these ledgers the test asks the service for each turn.
- **The switch on mainnet. A real network, real funds.** As before.

## 5. What is not built

- **Spending what was bought, or what came back.** Selling, taking a note out of the pool, an order from
  shielded notes. All need the pool's prover from JavaScript. This is the next stage.
- **A limit on what refunds cost your service.** Yours to decide: REFUNDS.md, section 6.
- **Asking the ledger whether a note is spent. A list of the engine's markets. Your listings. A real network.**
  As before.

## 6. What is yours to decide

New with this gate: nothing. It is built on the answers you have given, and on V58A's.

Still open: the three of REFUNDS.md (a limit for refunds; whether a refund should cost its maker something;
how long an order is good for), the two of PAID.md, the two of POOL-NUMBERS.md and the rest of FLOWS.md.

And whether this patch goes into your repository. Read it first. It replaces the patch of V57B.

## 7. What is in the candidate

- `repo/`: the copy of your repository with the new files in it, without `node_modules`, `.git`, build output
  and `.env` files. No `.env` file was read or copied.
- `ghost-engine-v58b.patch`: everything that was added and changed, 34 files. It was applied to a second fresh
  copy of your repository and gave exactly the files that were tested.
- `host/`, `circuit/`, `refund/`, `bin/ghost-service`: the sources of the service, copied from the run of V58A,
  the builds of its two relations, and the service as it was built here and run.
- `service/`, `launch/`: the service's work folder on the second ledger and on the third, each with its
  journal, its record of the ledger, its application proofs and `service.stderr.txt`. `master.txt` in each is
  the run's test master secret, which is no secret.
- `accounts-open-pool/`: the starting accounts of the third ledger.
- `evidence/launch-notes.tsv`: the four notes the wallets found: whose, of what, how much, the place in the
  pool's tree, the commitment, the slot, the transaction, and whether the launchpad called it an order paid
  back.
- `evidence/tests-against-the-run.*`, `tests-on-the-ledger.*`, `tests-with-the-service.*`,
  `tests-of-the-flows.*`: the four test runs, each by name, as text and as the report the gate reads.
- `evidence/ledger-transactions.tsv`, `service-transactions.tsv`, `launch-transactions.tsv`: what was sent to
  each ledger, by signature.
- `evidence/verify-service-*.txt`, `verify-launch-*.txt`: the circuit tool on each proof of the service.
- `evidence/build-service.txt`: the build of the service.
- `evidence/ledger.*`, `ledger-service.*`, `ledger-flows.*`: each validator, what it said, and the genesis of
  its ledger. The ledgers themselves were removed again but for their genesis files.
- `evidence/tests-whole-suite.*`, `typecheck-node.txt`, `typecheck-web.txt`, `web-build.txt`: your own checks.
- `evidence/repository-as-copied.sha256`: every file of the copy before anything was added.
- `evidence/v58b-results.sha256`: seals the candidate.

## 8. What was run here before this was sent

In my sandbox, where the pool program and the pool's prover are stand-ins and the application proofs are real.
On your machine both are the real ones.

- The gate file as you have it, from start to end, in five kinds of shell: each passed, and what they printed
  is the same but for names, addresses and numbers. Once more under Node 24.22.3 with npm 11.19.1.
- Nine ways it has to stop, and does: no prover; the candidate of V57A in place of V58A's; a repository that
  already holds V57B's patch; the circuit tool newer than the build of the market relation; a source of the
  refund relation newer than its build; a changed proving key of the market relation; a changed proving key of
  the refund relation, where it stops on the third ledger because the service cannot pay the order back; told
  to end on the third ledger; Ctrl-C on the second. None left a validator or a service running.
- 35 changes to the launchpad's code, each put in alone and run against the tests on paper: 33 make a test
  fail. Two do not, and cannot. One leaves the wallet's viewing key out of an output: the pool's SDK for
  JavaScript goes by the tag and never reads that key. The other counts every note that is not the market's
  token as lamports: a market pays in its token and in SOL only, so a note of a third kind is never found.
  The 12 that are new with this gate all make a test fail: a refund told by one door only, a market door taken
  for a refund, a failed transaction, another program's instruction, a door something else called, the door
  looked for at the pool's program, every note or no note said to be paid back, and the words the wrong way
  round.
- 34 records of what the wallets found, each altered in one thing, given to the gate's own look at the ledger:
  it stops at each. Among them: the order paid back said to be a payment, a payment said to be an order paid
  back, the note that came back holding one lamport less or more than the order held.
