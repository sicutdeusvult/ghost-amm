# V56A: the launchpad and the service, together on a ledger

LOCAL TEST ONLY. Nothing is deployed. The only keys that sign are the run's test wallets and the service's test
key, and what they sign goes to a validator on this machine that this gate starts and stops.

## 1. What this gate is

V55B put the launchpad's transactions on a ledger, up to the point where a market is created. There it stopped:
a market is opened by a proof, and the service makes that proof. This gate goes on. It runs the service beside
the ledger and lets the launchpad's code go the whole public way of a market with it: create, open, buy, be
filled, pay the creator.

It takes the place of V55B. It runs everything V55B ran, and its patch holds everything that one's patch held.

The gate never writes to your repository. It works on a copy inside its own folder and leaves a patch. Its two
ledgers and the service's work are in that folder. The validator and the service are stopped when the gate
ends, however it ends. The one thing it uses outside its folder is the build cache of the workspace, as the
engine gates do, so that the service is built in seconds and not from nothing.

## 2. What was added since V55B

Two new files, and three of V55B's changed. With V55B's: 21 new files and four lines in two of yours, the same
four lines as before.

`ge/` stands for `ghost-engine`.

| File | What it is |
|---|---|
| `shared/src/ge/draw.ts` (new) | What a wallet draws at random: blindings, salts, tags, a nonce |
| `tests/ghost-engine-service.test.ts` (new) | The launchpad and the service on a ledger. Skipped unless told where |
| `shared/src/ge/instructions.ts` | Now also: both instructions of a creation, from what a creator decides |
| `tests/ghost-engine-instructions.test.ts` | Two more tests, for those two things |
| `shared/src/ge/index.ts`, `docs/GHOST_ENGINE.md` | Export and describe what is new |

**The creation from what a creator decides.** Until now the test put a creation together from parts, with
values read off the run. `marketCreationInstructions` takes what a creator decides (the mint, the fee, a name)
and what she draws, and gives the two instructions to send. Against the run it is held on paper: from the run's
blindings alone it gives the run's two instructions, for each of the three markets.

**What a wallet draws.** `draw.ts` uses the platform's own randomness, in a browser and on a server. Every 32
bytes it draws begin with a zero byte, so that the pool's circuits can take them as numbers.

## 3. What the run shows

Everything V55B showed, again: the tests on paper (40 now), and the 21 transactions on the first ledger.

**New: the launchpad and the service on a second ledger.** The gate builds the service from the sources of your
V54B run and starts it beside a validator that is new. Your server routes stand in front of the service's door,
with nothing but the door's address. Then:

| What the launchpad's code does | What is checked |
|---|---|
| Starts the service, reads what it says of itself | its wallet and address are the ones JavaScript derives |
| Creates a market the run does not have, at a fee the run did not give it | the site says: not open |
| Asks the site for the opening before the supply is there | the site says: not ready |
| Deposits the supply, asks again, sends the opening as the creator | open, at 30 SOL for the supply |
| Asks the site what 2 SOL would buy | the estimate is the launchpad's own arithmetic |
| Makes that order with the least limit that can be filled | the service fills it |
| Waits for the step to end | the price is where the launch profile puts it |
| The same for a second trader, with half a SOL | the same, from where the first left the market |
| The creator registers her address and asks for her share | the service pays it; the price does not move |

Seven transactions are sent by the launchpad's code. Three more are the service's own: the two fills and the
payment. The service makes four application proofs (the opening, two fills, the payment) and, on your machine,
the pool proofs for them with your prover. The launchpad's code makes no proof.

Then the gate looks for itself, without the test:

- the circuit tool verifies again each of the four application proofs the service left in its work folder;
- the validator is asked for each of the seven transactions by its signature: each succeeded, was paid for by
  the wallet that is to pay for it, and is the instruction it is said to be; the opening is of the market that
  was created;
- the validator is asked for everything the service's wallet paid for: three transactions, each a market door
  with its payload on that market, each succeeded, and the wallet holds 31,500 lamports less.

**The price check is exact, and it is two checks.** The service shows a market in steps and rounded: here a
step is 8 slots and the valuation has 3 digits, so that the gate does not wait a minute for each step. The
estimate the site passes on is made from what is shown, and has to be the launchpad's arithmetic on what is
shown. The fill is made from the market as it is, and the price shown after it has to be the launchpad's
arithmetic on the market as it is, rounded. The test makes each order with the least limit that can still be
filled: were the launchpad's arithmetic off by one, the order would not be filled.

**One thing this showed that the page has to know.** The service pays a creator's share only to an address it
has been told. The market's account holds a commitment to that address and no more. The first time I ran this,
the service answered the creator's request with "no address" and paid nothing. A creator has to register her
shielded address with the service before she asks. The launch flow should do that at creation, unasked.

## 4. What it does not show

- **What a trader was paid.** The check is the price: it moves by exactly what the purchase must move it. The
  note the trader was paid with is not opened. Reading it needs the trader's wallet to find its notes, which
  belongs with the next stage.
- **A sale, an order from shielded notes, a refund.** They need the pool's prover from JavaScript.
- **A market that completes its curve.** Two small purchases, both on the curve.
- **A service that runs by itself.** Here whoever runs the service asks it for each turn, through the door
  that is the operator's alone. Your site does not pass that door on, and the test does not go through the site
  for it. The engine gate shows the service working unasked.
- **Steps as you will have them.** 8 slots and 3 digits here. I suggested 150 slots and 3 digits for real use.
- **A browser wallet, and a real network.** As before: test keys in a script, one local validator.
- **Anything going wrong on the way.** No refused order, no lapsed order, no restart of the service, no
  indexer. The engine gate has those, on its side.

## 5. What is not built

- **A page that signs.** Everything a launch and a public purchase need is now there as functions and tested
  on a ledger. The page still only shows and estimates. The wallet flow is next, with the first browser test.
- **An order from shielded notes, a sale, a refund, funding one's own shielded balance, finding one's notes.**
  All of it needs the pool's prover and indexer from JavaScript. That is the stage after the wallet flow, and
  its first step is to try the JavaScript SDK against your local prover.
- **Your listings, and a real network.** As before.

## 6. What is yours to decide

Nothing new for this gate. From before, and still open:

1. Who proves a refund: the maker in her browser, or the service for her.
2. Where the listings are, for the change to "$PRV only".
3. Whether the page `/ghost-engine` goes public now, with its "test stage" label.
4. The step and the digits of the shown price. I suggested 150 slots and three digits.
5. The letter to Helius. Activation of a ring is theirs to do and takes the longest.

And whether this patch goes into your repository. Read it first. It replaces the patch of V55B.

## 7. What is in the candidate

- `repo/`: the copy of your repository with the new files in it, without `node_modules`, `.git`, build output
  and `.env` files. No `.env` file was read or copied.
- `ghost-engine-v56a.patch`: everything that was added and changed, 23 files. It was applied to a second fresh
  copy of your repository and gave exactly the files that were tested.
- `GHOST_ENGINE.md`: the document the patch adds to `docs/`.
- `host/`, `circuit/`, `refund/`: the sources of the service, copied from the run, and the build of the market
  relation the service proves in. `bin/ghost-service`: the service as it was built here and run.
- `service/`: the service's work folder with its journal, its record of the ledger, the four application
  proofs, and `service.stderr.txt`, what it said. `service/master.txt` is the run's test master secret, which
  is no secret.
- `evidence/tests-against-the-run.*`, `tests-on-the-ledger.*`, `tests-with-the-service.*`: the three test
  runs, each by name, as text and as the report the gate reads.
- `evidence/ledger-transactions.tsv`, `service-transactions.tsv`: what was sent to each ledger, by signature.
- `evidence/verify-service-*.txt`: the circuit tool on each proof of the service.
- `evidence/build-service.txt`: the build of the service.
- `evidence/ledger.*`, `ledger-service.*`: each validator, what it said, and the genesis of its ledger. The
  ledgers themselves were removed again but for their genesis files.
- `evidence/tests-whole-suite.*`, `typecheck-node.txt`, `typecheck-web.txt`, `web-build.txt`: your own checks.
- `evidence/repository-as-copied.sha256`: every file of the copy before anything was added.
- `evidence/v56a-results.sha256`: seals the candidate.
