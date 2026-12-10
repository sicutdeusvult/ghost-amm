# V55B: the launchpad's transactions, on a ledger

LOCAL TEST ONLY. Nothing is deployed. The only keys that sign are the run's test wallets, and what they sign goes
to a validator on this machine that this gate starts and stops.

## 1. What this gate is

V55A FIX1 gave the launchpad the data of everything a wallet sends without a proof. Data is not yet something a
wallet can sign. This gate adds the rest: every instruction whole, with its accounts, and the transaction it
travels in. And it puts them on a ledger, which no code of the launchpad had touched before.

It takes the place of V55A FIX1. Its patch holds everything that one's patch held.

The gate never writes to your repository. It works on a copy inside its own folder and leaves a patch. The
validator it starts keeps its ledger in that folder too, and is stopped when the gate ends, however it ends. A
gate that stops before its end also takes away again what is large and tells nothing: the packages it installed
in its folder and the blocks of the ledger. The logs stay.

## 2. What was added since V55A FIX1

Three new files, and three of V55A FIX1's files changed. With V55A FIX1's: nineteen new files and four lines in
two of yours, the same four lines as before.

`ge/` stands for `ghost-engine`.

| File | What it is |
|---|---|
| `shared/src/ge/instructions.ts` (new) | Each instruction whole, and the transaction it travels in |
| `tests/ghost-engine-instructions.test.ts` (new) | Those instructions against the run, on paper |
| `tests/ghost-engine-ledger.test.ts` (new) | The same on a ledger. Skipped unless it is told where one is |
| `tests/ghost-engine-run.ts` | Now also reads the run's signed transactions and its account snapshots |
| `shared/src/ge/index.ts` | Exports the new file |
| `docs/GHOST_ENGINE.md` | Says what is new, and what is still not there |

**What `instructions.ts` holds.** Four instructions: a public order, the creation of a market, the deposit of
its two notes, and the opening of a market as the service hands it out at its door. And one function that puts
an instruction into a transaction.

- **The accounts of a deposit** are the pool's own list for a deposit into a ring. The file asks the pool's SDK
  for it and does not repeat it. Three more things come from the SDK's `internal` module for that:
  `depositAccounts`, `depositLayout`, `ringAuthAddress`. That makes six, and Helius should export them.
- **The transaction** is made by your own `shared/src/tx.ts`: version 1, one instruction, one signer who pays.
  The compute units it asks for are the ones the engine's runs ask for: 200,000 for a deposit, 60,000 for a
  creation, 500,000 for an opening. What it offers for a unit is a thousandth of a lamport unless you say more.
- **An opening is checked before it is taken.** The service makes that instruction. The launchpad refuses it if
  it asks for any signature but the creator's, whatever the service said.

No page calls any of this yet. Section 5 says why.

## 3. What the run shows

**On paper**, against the run of V54B you named:

| What is tested | What it shows |
|---|---|
| All 76 transactions the run signed | your `decompileMessage` reads each: version 1, one instruction, one signer |
| The 10 public orders | the instruction built here: the run's program, its 6 accounts, its data |
| The 3 creations | the same, with their 5 accounts |
| The 3 deposits of a supply | the same, with their 10 accounts |
| The 3 openings the service handed out | each is the instruction the run's creator sent |

The first row is a result of its own. The engine's transactions are written by Rust code of mine, yours by the
library your site uses. Nothing said the two formats are one. Your reader reads all 76.

**On a ledger.** The gate starts the validator the run was made on, anew, from the 23 accounts and the three
programs the run started from. That is a ledger at the point where the run began. Then:

| What is sent | What is checked after it |
|---|---|
| The ring's registration and activation, taken from the run | the ring's account is the run's |
| 3 creations, built here | each market's account is the run's, byte for byte but for one slot |
| A stranger's deposit and 2 fundings, taken from the run | the pool's tree is the run's but for one slot |
| 3 deposits of a supply, built here | the same |
| The run's 10 public orders, built here | the pool holds the lamports; the maker paid them and 5,200 |

That is 21 transactions: 16 with an instruction the launchpad's code built, 5 with one taken from the run. All
21 are made into transactions by your `tx.ts`, signed with the run's test wallets, sent, and confirmed.

Then the gate stops trusting the test. It asks the validator for each of the 21 by its signature and compares
what the ledger holds with the run's transaction of the same name: who pays, the units, what is offered, the
program, every account with what may be done to it, the data, and the fee that was charged. And it reads the
three market accounts once more itself.

**About "but for one slot".** A market's account keeps the slot it was created in, and the tree the slot of its
newest root. This ledger is not the run's ledger: its slots are others. So the eight bytes that hold that slot
are left out of the comparison and checked instead: where the run's account holds the slot something landed in
there, this one must hold the slot it landed in here. A market's account is written by the GHOST program and
holds that slot in one place. The tree is written by the pool program. With the stand-in of my sandbox it holds
the slot in one place too. If the released program on your machine keeps it in more, the test finds each, and
the line that begins `ledger:` says how many. Anything else that differs stops the gate.

**About the order of addresses.** A transaction of your code is not byte for byte the run's, and need not be.
Your library lists the addresses of a message in another order than the Rust code does. Both are valid; the
instruction inside is the same, and so is what the ledger holds afterwards. That is what is compared.

**On your machine the pool program is the released one.** In my sandbox it is a stand-in, as in every gate. So
your run is the first in which the launchpad's JavaScript deposits into the real pool program.

## 4. What it does not show

- **A market being opened, an order filled, a fee paid, through the launchpad's code.** Those need the service
  and its proofs. The engine gate shows them, with transactions the Rust test builds. Here the ledger stops
  before the first opening: the ten public orders are placed and never filled.
- **That an opening sent by the launchpad's code lands.** The opening is compared on paper only: it is the
  instruction that landed in the run.
- **A browser wallet.** The test signs with a key it holds. No wallet of the kind your users have was asked.
  Whether those wallets sign a transaction of version 1 of this shape is a test in a browser, and it is open.
- **A real network.** One local validator, one transaction after the other, each confirmed before the next. No
  dropped transaction, no blockhash that lapses, no second try, no fee market.
- **A deposit that is refused.** Every transaction here is one the run's ledger took. What the launchpad shows
  a user when the ledger refuses is not built.

## 5. What is not built

- **A page that signs.** The instructions and transactions are there and tested. The page still only shows and
  estimates. A button comes with a wallet flow, and that I build together with the first browser test.
- **Funding a trader's own shielded balance.** The run's two fundings are taken as they were. A wallet that
  funds itself must find its note again afterwards, and that belongs with the next point.
- **An order from shielded notes, a sale, a refund.** They need the pool's prover. The JavaScript SDK says it
  finds a local prover by itself, and you run one. That is the next thing to try, on your machine.
- **Your listings, and a real network.** As before.

## 6. What is yours to decide

Nothing new for this gate. From before, and still open:

1. Who proves a refund: the maker in her browser, or the service for her.
2. Where the listings are, for the change to "$PRV only".
3. Whether the page `/ghost-engine` goes public now, with its "test stage" label.
4. The step and the digits of the shown price. I suggested 150 slots and three digits.
5. The letter to Helius. Activation of a ring is theirs to do and takes the longest.

And whether this patch goes into your repository. Read it first. It replaces the patch of V55A FIX1.

## 7. What is in the candidate

- `repo/`: the copy of your repository with the new files in it, without `node_modules`, `.git`, build output
  and `.env` files. No `.env` file was read or copied.
- `ghost-engine-v55b.patch`: everything that was added and changed, 21 files. It was applied to a second fresh
  copy of your repository and gave exactly the files that were tested.
- `GHOST_ENGINE.md`: the document the patch adds to `docs/`.
- `evidence/tests-against-the-run.txt` and `.json`: the tests on paper, each by name.
- `evidence/tests-on-the-ledger.txt` and `.json`: the tests on the ledger, each by name.
- `evidence/ledger-transactions.tsv`: the 21 transactions: name, signature, slot, built here or taken.
- `evidence/ledger.txt`, `validator.stdout.txt`, `ledger-genesis.sha256`: the validator, what it said, and the
  genesis of its ledger. The ledger itself was removed again but for its genesis file.
- `evidence/tests-whole-suite.txt` and `.json`, `typecheck-node.txt`, `typecheck-web.txt`, `web-build.txt`:
  your own checks.
- `evidence/repository-as-copied.sha256`: every file of the copy before anything was added.
- `evidence/v55b-results.sha256`: seals the candidate.
