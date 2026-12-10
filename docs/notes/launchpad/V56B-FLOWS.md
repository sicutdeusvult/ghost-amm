# V56B: the flows of the page, on a ledger

LOCAL TEST ONLY. Nothing is deployed. The only keys that sign are the run's test wallets and the service's test
key, and what they sign goes to validators on this machine that this gate starts and stops.

## 1. What this gate is

V56A showed that the launchpad's code and your service can take a market the whole public way: create, open,
buy, be filled, pay the creator. It did so with single instructions, put together by a test, for a token that
was on the ledger from the start.

This gate is what a page needs on top of that. A launch from nothing, a purchase and a fee claim are now three
flows, each from its first step to its last, and the page has buttons that run them. The gate runs the same
flows on a ledger, with your service beside them.

It takes the place of V56A. It runs everything V56A ran, and its patch holds everything that one's patch held.

The gate never writes to your repository. It works on a copy inside its own folder and leaves a patch. Its
three ledgers and the service's work are in that folder. The validator and the service are stopped when the
gate ends, however it ends. It runs no browser.

## 2. What was added since V56A

Nine new files, and fourteen of V56A's changed. With V56A's: 30 new files, and five lines in two of yours (one
comment line more than before, which names the three new settings).

`ge/` stands for `ghost-engine`.

| File | What it is |
|---|---|
| `shared/src/ge/mint.ts` (new) | The mint of a launch, and the pool's own account for a token |
| `shared/src/ge/site.ts` (new) | Your site's routes to the engine, as a page asks them |
| `shared/src/ge/flows.ts` (new) | A launch, a purchase, a fee claim, from beginning to end. No browser in it |
| `web/src/ghost-engine-wallet.ts` (new) | The wallet of a tab and the ledger behind your relay, for the flows |
| `tests/ghost-engine-pool.ts`, `-stand.ts` (new) | Helpers: the third ledger's two accounts; service and site |
| `tests/ghost-engine-mint`, `-flows`, `-launch.test.ts` (new) | On paper, on paper, and on the third ledger |
| `web/ghost-engine.html`, `web/src/pages/ghost-engine.ts` | The page: an order, a launch, the fees, kept orders |
| `server/src/ghost-engine.ts` | One route more, `/config`. Openings are counted by themselves |
| `shared/src/ge/order.ts`, `instructions.ts` | They take a wallet's keys in either form (see below) |
| `docs/GHOST_ENGINE.md` and the rest | Describe and test what is new |

**A launch is three transactions, each signed by the creator alone.**

1. The token: the mint, the whole supply, and the pool's own account for it. Five instructions.
2. The market and the deposit of its supply, in one transaction: both or neither.
3. The opening. Your service proves it, the creator sends it.

In V56A the creation and the deposit were two transactions. Sent apart, a creation whose deposit failed would
leave a market nobody can open, and a mint that can make no other market. Sent together that cannot happen.

**A purchase is one transaction.** Its limit is your site's estimate plus a tolerance the buyer picks.

**Three settings more** tell a wallet what the engine is: `GHOST_ENGINE_PROGRAM`,
`GHOST_ENGINE_SERVICE_ADDRESS` and `GHOST_ENGINE_PLATFORM_ADDRESS`. All three are public. Without them the page
shows a market and sends nothing.

## 3. What the run shows

Everything V56A showed, again: the tests on paper (72 now), the 21 transactions on the first ledger, and the
market of V56A with your service on the second.

**New: the flows on a third ledger.**

| What the flows do | What is checked |
|---|---|
| A wallet the run gave no market launches a token from nothing | Nobody can mint; the pool holds the supply |
| | The market is open and shown at 30 SOL |
| A wallet with a shielded keypair buys for 2 SOL | Your service fills it; the price is the launchpad's own |
| A wallet with only what an extension gives a page buys | The same |
| An order with no tolerance | Your service leaves it alone; the price does not move |
| The creator asks for her fees | Your service pays them |
| A second launch that stopped after its token is taken up | By its creator. Another wallet is refused |

Then the gate looks for itself, without the tests:

- the circuit tool verifies again each of the five application proofs the service left (two openings, two
  fills, one payment);
- the validator is asked for each of the eleven transactions by its signature, and each is read instruction by
  instruction: the five of a token, the two of a market with its supply, the one of an opening and of an order;
- the validator is asked for the accounts the two launches left: both mints final, both supplies whole in the
  pool's own accounts, nothing kept by a creator, the pool's numbers for the two tokens;
- the validator is asked for everything the service's wallet paid for: three transactions, 31,500 lamports.

**On the first ledger a launch is refused before anything is signed.** That ledger's pool does not let just
anybody add a token. The flow reads that before it sends anything, so no mint is left over.

A launch cost its creator about 0.0147 SOL in my sandbox; the run prints the exact figure. Nearly all of it is
what the five accounts it creates must hold.

### What this showed that you should know

**1. The pool has to let a launch add its token.** The pool takes a token in once it holds an account of its own
for it, created by an instruction of the pool, once for each mint. Who may send that instruction is a switch in
the pool's configuration. Where it is off, only Helius' own authority can, and an open launchpad is not
possible. Helius' own setup tooling turns it on by default. Your launchpad's `npm run doctor` reads the switch
on mainnet and says which it is. The engine's own runs never needed it: their three tokens had those accounts
from the start, and their pool has the switch off. So the third ledger of this gate is the run's with that one
switch on, and the gate checks that nothing else differs.

**2. Both kinds of wallet come to the same keys.** Your own wallet holds a shielded keypair. A wallet extension
gives a page one signature, and the pool's SDK derives the keys from it. For the same Solana key these are the
same keys: the same shielded address, the same order byte for byte. The flows use one code path for both.

**3. "Filled at the true price or not at all" needs a tolerance.** What your service shows is rounded down, by
up to one part in a hundred. An order whose limit is the estimate itself is usually not filled, and the run
shows one that is not. The page offers 1, 3, 5 and 10 percent, and 3 by default. A higher limit costs the
buyer nothing by itself: the fill is at the true price.

**4. An order that is not filled keeps its lamports until it is paid back.** Paying back needs a proof, and
nothing in the launchpad makes one yet. The page keeps what it will need in the browser's own storage. Until
the way back exists, the buy button must not be offered for real funds.

**5. An opening is good for about 13 seconds.** Your own wallet signs at once. A wallet extension asks its
owner first, and a slow answer misses the opening. The flow then asks for a new one, up to three times.

**6. Your site counts openings by themselves now.** Each visitor may ask for six a minute, and tell the service
six things a minute. Before, both shared one count of six, and a launch followed by a fee claim came close.

**7. Your service numbers a token its own way, and a launched token shows it.** In the encrypted part of a note
a token is written as a small number. The pool's SDK takes the number the pool's registry gave the token: 2 for
the first one launched here. Your service takes the first byte of the mint's address. The engine's own test
tokens were made so that the two agree. For a launched token they do not.

Nothing in this gate depends on that number. Openings, public orders, fills and fee payments went through. In my
sandbox so did two markets whose mints begin with the same byte, and one whose mint begins with SOL's number.
Two things that come next do depend on it:

- a wallet that reads its notes with the pool's SDK will not recognise the tokens your service paid it;
- your service will not read an order made of shielded notes by such a wallet.

Nothing is lost by it: what a note is worth is bound to the mint itself, and the number is only how the note
names the mint to its reader. But until it is changed, no standard wallet can see what it bought.

This gate does not test it. I read it in the service's source (`host/src/core.rs`, `mint_of`) and in the SDK.
It is the engine's to change, not the launchpad's: the service has to take the number from the pool's registry.
That is the first thing of the next stage, and it needs a gate of the engine on your machine.

### The page, pressed by a browser

Not part of this gate, and not on your machine: in my sandbox a headless Chrome opened the page as `vite`
serves it, made a wallet of your site's own kind in the tab, and pressed the buttons on a local ledger with the
service. The launch, the estimate, the order, the fill and the fee claim went through. Two pictures of it came
with this gate.

## 4. What it does not show

- **A browser on your machine, and a wallet extension.** The gate runs the flows from a script. No extension
  has signed any of this.
- **Your server as a whole.** The tests run your routes to the engine and nothing else of `server/src/index.ts`.
  The four settings were never read from a real `.env`.
- **What a trader was paid.** The check is the price. Reading the note needs the wallet to find its notes, and
  with the service as it is the pool's SDK would not recognise the note (7 in section 3).
- **A sale, an order from shielded notes, a refund.** They need a proof from the wallet.
- **A market that completes its curve.** Small purchases only.
- **A service that runs by itself.** Whoever runs it asks it for each turn, as in V56A.
- **The switch on mainnet.** I cannot read it from here. `npm run doctor` can.
- **The units of an opening with the released pool program.** A launch asks for 100,000, 260,000 and 500,000
  units. Against the released pool program, in my sandbox, the token used 19,332 and the market with its supply
  76,786. The opening carries a proof my sandbox cannot make. The run prints what each used on your machine.
- **A real network, real funds.** As before: test keys, local validators.

## 5. What is not built

- **The pool's number for a token, in your service** (7 in section 3). An engine change, and it comes first.
- **Paying an order back, a sale, an order from shielded notes, finding one's notes.** All need the pool's
  prover and indexer from JavaScript. This is the next stage. Its first step on the launchpad's side is to try
  the JavaScript SDK against your local prover.
- **A list of the engine's markets.** The page shows the market of a token address somebody types.
- **Your listings, and a real network.** As before.

## 6. What is yours to decide

New with this gate:

1. The tolerance the page offers, and its default. Now 1, 3, 5, 10 percent, and 3.
2. For how long an order is good. Now about one minute, five minutes or an hour, and five minutes by default.
3. Whether the buy button waits for the refund. I say it must, for anything but a local test.

From before, and still open:

4. Who proves a refund: the maker in her browser, or the service for her.
5. Where the listings are, for the change to "$PRV only".
6. Whether the page `/ghost-engine` goes public now, with its "test stage" label.
7. The step and the digits of the shown price. I suggested 150 slots and three digits.
8. The letter to Helius. Add the question about the pool's switch, unless `npm run doctor` answers it.

And whether this patch goes into your repository. Read it first. It replaces the patch of V56A.

## 7. What is in the candidate

- `repo/`: the copy of your repository with the new files in it, without `node_modules`, `.git`, build output
  and `.env` files. No `.env` file was read or copied.
- `ghost-engine-v56b.patch`: everything that was added and changed, 32 files. It was applied to a second fresh
  copy of your repository and gave exactly the files that were tested.
- `GHOST_ENGINE.md`: the document the patch adds to `docs/`.
- `host/`, `circuit/`, `refund/`, `bin/ghost-service`: the sources of the service, copied from the run, the
  build of the market relation, and the service as it was built here and run.
- `service/`, `launch/`: the service's work folder on the second ledger and on the third, each with its
  journal, its record of the ledger, its application proofs and `service.stderr.txt`. `master.txt` in each is
  the run's test master secret, which is no secret.
- `accounts-open-pool/`: the starting accounts of the third ledger.
- `evidence/tests-against-the-run.*`, `tests-on-the-ledger.*`, `tests-with-the-service.*`,
  `tests-of-the-flows.*`: the four test runs, each by name, as text and as the report the gate reads.
- `evidence/ledger-transactions.tsv`, `service-transactions.tsv`, `launch-transactions.tsv`: what was sent to
  each ledger, by signature.
- `evidence/open-pool.txt`: what the helper said when it made the two accounts.
- `evidence/verify-service-*.txt`, `verify-launch-*.txt`: the circuit tool on each proof of the service.
- `evidence/build-service.txt`: the build of the service.
- `evidence/ledger.*`, `ledger-service.*`, `ledger-flows.*`: each validator, what it said, and the genesis of
  its ledger. The ledgers themselves were removed again but for their genesis files.
- `evidence/tests-whole-suite.*`, `typecheck-node.txt`, `typecheck-web.txt`, `web-build.txt`: your own checks.
- `evidence/repository-as-copied.sha256`: every file of the copy before anything was added.
- `evidence/v56b-results.sha256`: seals the candidate.
