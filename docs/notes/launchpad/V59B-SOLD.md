# V59B: a wallet sells what it bought

LOCAL TEST ONLY. Nothing is deployed. The only keys that sign are the run's test wallets and the service's test
key, and what they sign goes to validators on this machine that this gate starts and stops.

## 1. What this gate is

Until now nothing in the launchpad could spend a note of your ring. A buyer could buy, and see what she holds,
and that was the end of it. This gate adds the first thing a wallet does with a note it holds: it sells.

Nothing of the engine changes. It is the engine of V58A, and the gate takes the same candidate of V58A that
V58B took. It takes the place of V58B: it runs everything V58B ran, and its patch holds everything that one's
patch held.

The gate never writes to your repository. It works on a copy inside its own folder and leaves a patch. Its
three ledgers and the service's work are in that folder. The validator and the service are stopped when the
gate ends, however it ends. It runs no browser.

**Two steps of this gate have never run with a real prover, on any machine.** Every proof of this project so
far was asked for by Rust code: your service, and the test wallets of the engine's runs. Here proofs are asked
for from JavaScript, with the SDK your repository pins (`@heliuslabs/spr` 0.9.0-alpha), of your local prover,
which is of the pool's release 0.10.0: eight on paper, early in the gate, and then the sale on the third
ledger. In my sandbox there is no prover and no released pool program: a stand-in takes the hash of the
statement for its proof. So I could check everything about the statement, and nothing about the proof.
Section 3 says what I checked instead. If one of the two steps stops on your machine, the gate prints what
the SDK, the prover or the node said. Paste that back: it is what I need.

## 2. What was added since V58B

Three new files, and nine of V58B's changed. With V58B's: 35 new files, and the same five lines in two of
yours.

`ge/` stands for `ghost-engine`.

| File | What it is, or what changed |
|---|---|
| `shared/src/ge/spend.ts` | New. An order made of a note: its notes, its statement, its instruction |
| `tests/ghost-engine-spend.test.ts` | New. That code against the eight such orders of your run of V58A |
| `tests/ghost-engine-tree.ts` | New. A stand-in for the pool's indexer: the tree, read from a local ledger |
| `shared/src/ge/flows.ts` | `sell()`. `paid()` can be told which transactions were the wallet's own |
| `shared/src/ge/notes.ts` | A note that was found carries what it takes to spend it |
| `shared/src/ge/instructions.ts` | The units a sale asks for: 280000 |
| `docs/GHOST_ENGINE.md` | Says how a sale is made, what the prover is handed, and what is missing |
| `tests/ghost-engine-flows.test.ts` | `sell()` and the new reading, on paper |
| `tests/ghost-engine-notes.test.ts` | The new reading against the eight orders of your run |
| `tests/ghost-engine-launch.test.ts` | Two new steps on the third ledger: the sale, and the sale that is refused |
| `tests/ghost-engine-stand.ts` | A wallet of the tests can sign a message and have a proof made |
| `tests/ghost-engine-run.ts` | Reads two more things the run wrote down of each note |

Among what `sell()` hands back are the 32 bytes its two notes come from. A maker who pays her own order back
needs them to make the order's note again, as she needs the blinding that `buy()` hands back.

Nothing changed in the page, in your server, or in the engine.

**How a sale is made.** `sell()` takes a note the wallet found with `paid()`, and an amount: some of the note
or all of it.

1. It asks this site what the tokens would get. The order's limit is that estimate less a tolerance.
2. It tells the service the wallet's shielded address. An order made of a note names nobody on the ledger, not
   even to your service: the service reads the orders of the addresses it was told, and no other.
3. It makes two notes of the one: the order's, which is the market's and carries the terms, and the rest,
   which is the wallet's again. Both are encrypted under the key of the transaction.
4. It gets the note's place in the pool's tree. That comes from outside: section 3.
5. The wallet signs the digest of the transaction. This is a signature over 32 bytes, not over a transaction.
6. The wallet has the pool's prover make the proof.
7. It sends one instruction, through the engine's door for a wallet's own notes. The wallet pays for it.

Then your service fills the order as it fills any other, and pays the SOL as a note to the address the order
names. An order that is not filled by its last slot is paid back by the service like any other: V58A showed
that for an order made of shielded notes. This gate does not show it for a sale.

**What a wallet needs now that it did not need to buy.** Three things. It must sign a message. It must reach a
prover. And it must learn where its note is in the tree, which is the pool's indexer's to say.

**What `paid()` needs to be told.** A sale does not name the market, so the market's history does not hold it.
`paid()` reads the market's history. Told which transactions were the wallet's own, it reads those too, and
then it shows the note as spent and finds the rest. Not told, it shows a note that was sold from as still held.
The order in which it is told does not matter.

## 3. What the run shows

Everything V58B showed: the tests on paper (119 now), the 21 transactions on the first ledger, the market of
V56A with your service on the second, the flows on the third.

**New, on paper, against your own run of V58A.** That run made eight orders of notes its wallets held, with the
pool's SDK for Rust: five purchases with lamports and three sales. The launchpad states each again with the
SDK for JavaScript, from what its maker knew. The note that is spent and its nullifier, the notes that are
made, the tags, the hash of the private transaction and the accounts have to be the run's. Then the run's own
proof and the run's own encrypted bytes are put in, and the whole instruction has to be the run's, byte for
byte. On your machine those are real proofs. The gate prints the line that begins `spend:`.

What cannot be compared is what is encrypted: a salt is drawn for it each time. That your service opens what
the launchpad encrypts is shown on the third ledger, where it fills the sale.

**Then your prover is asked to prove each of the eight again.** From JavaScript, as a wallet would ask:
through its maker's own key holder, which puts her nullifier secret in. A prover makes a proof only of a
statement its circuit accepts with what it was handed. So eight answers say that what the launchpad hands a
prover is what the pool's circuit wants: the note, its place in the tree, the maker's signature, her secret.
For purchases with a note of SOL and for sales, with a rest and without. Each answer has to say that it was
made with the pinned key, and the instruction that carries it has to be your run's but for the proof. The gate
cannot check those eight proofs themselves: only the pool's program verifies a proof of the pool, and these
are statements of your old run, not of a ledger that is running. This step takes as long as eight proofs take
your prover.

**Also new on paper: the reading, against your run.** A node lists under a market the transactions that name
it. The eight orders made of notes name none. So the launchpad is handed your run's history without them, and
told the eight as a wallet's own, the newest first. It has to find what it finds in the whole history: the
same notes, the same of them spent. Not told, it reads eight transactions fewer, and for at least one wallet
it has to show notes as unspent that the eight spent.

**New, on the third ledger.**

| Step | What happens |
|---|---|
| The first buyer looks at the ledger | One note of the token: what her purchase bought |
| She sells half of it | One transaction, which she alone signs and pays for. No token moves on the ledger |
| She looks, by the market alone | Her note still looks unspent: the market's history does not hold the sale |
| She looks, and says which transaction was hers | The note is spent. The rest is hers, made by that transaction |
| The creator and the other buyer look at that transaction | Nothing in it is theirs |
| The service's next turn | It fills the sale, at the market's true price, which the limit allows |
| What the market is shown to be worth | Goes down |
| She looks again | Three notes: the old one, spent; the rest; and SOL for what the launchpad computes |
| She sells the rest, and her wallet turns one bit of the proof | The pool's program fails it. Nothing is sent |
| She looks again | What she held before. It cost her nothing |

**Then the gate looks for itself.** It asks the validator for the sale as it ran. It is one instruction of your
program, through the door for a wallet's own notes, with a transaction of a ring behind it. Its seller alone
signed it. It names the pool, the system program and one tree, and not the market. The account in which the
pool records the spent note's nullifier is the pool's now. It cost the seller 10280 lamports: 5280 for the
ledger and 5000 that the pool takes.

Your service's wallet paid for five transactions: three market doors, the refund door, and one market door
more, which landed after the sale. They cost it 52350 lamports: 10500 for each market door and 10350 for the
refund.

The wallets found six notes, and the validator is asked for the transaction that made each. The fifth is the
second note the sale itself made: the rest, which is what the note held less what was sold. The sixth is of
the service's last delivery.

The seller's wallet is named in two transactions of that ledger, her purchase and her sale, and neither failed.
The sale that was refused left nothing there.

The circuit tool verifies again every application proof the service made: four on the second ledger; seven on
the third, six of them under the key of the market relation and the refund under the key of the refund
relation. The proof of the sale is not among them. It is a proof of the pool, and the pool's program verified
it when the sale landed.

**What I checked in place of the proof.** Five things.

- The statement. The stand-in pool takes a transaction only if what stands where the proof goes is the hash of
  the statement as the pool's program itself derives it. The launchpad's hash was that, for the sale and for
  all eight orders of my own run of V58A.
- The request. I put a listener where the prover is and looked at what the SDK for JavaScript asks: the route,
  the 27 names at the top, the names inside each note and each tree, and how each number is written. All of
  it is what the SDK for Rust 0.10.0, which your service uses, writes in its source.
- The answer. Both SDKs read the same names from the prover's answer, and both refuse a proof that does not
  say it was made with the pinned key.
- The signature. The SDK checks the wallet's signature against the digest before it asks for a proof.
- The way to the prover and back. I put a stand-in where the prover is that answers as a prover does, with
  points of the curve. With an answer that has nothing to do with the statement: the launchpad asked for all
  eight on paper, read each answer, packed it, and built the run's instruction around it; on the ledger the
  pool failed that sale, as it must. With an answer my stand-in pool takes: the whole test of the flows passed,
  the pool took the sale and the service filled it. That is everything but a proof.

None of this is the proof. A prover that takes the request, and a pool that takes the proof, is what your
machine shows first.

### What this showed that you should know

**1. Whoever makes the proof is handed more than the sale.** The prover gets all of the note that is spent and
of the two notes it becomes: owner, token, amount, blinding. And it gets the secret the wallet's nullifiers are
made of. A nullifier is made of a note's commitment, its blinding and that secret. So the prover can tell when
the rest it saw made is spent later, wherever that is proved. It cannot spend: the key that signs is not
handed over. On your machine the prover is yours and local. For a page it is somebody's server.

**2. The pool's SDK already has an answer to that, and it is not yours to run.** The SDK refuses to ask a
prover that is not on the same machine unless it is told how to attest an enclave. I tried it: no request
leaves. The README that comes with the SDK says Helius runs a prover inside an enclave, which the SDK attests
and encrypts every request to, and an indexer; and that such a prover can fetch a note's place in the tree
itself. I have asked neither of them anything, and I do not know whether they serve a ring like yours. That
is a question for Helius, with the two you already have for them.

**3. The seller's wallet shows.** She pays for her sale herself, so anybody sees which wallet made an order of
a note, and when. The amount is hidden. But what the market is shown to be worth goes down when your service
fills the order, and that tells roughly how much. In your engine's own runs a separate wallet paid for such
orders. Here nothing does. A sale is confidential, not anonymous.

**4. A wallet extension is asked to sign 32 bytes it cannot explain.** The digest of the transaction is not
text and not a transaction. A wallet whose key this site holds in the tab can sign it without asking anybody.
What an extension shows its user for it, and whether it signs at all, has not been tried. The page's wallets
do neither yet: the page does not sell.

**5. A sale spends one note.** A wallet that bought three times holds three notes. It can sell each, or part
of each. It cannot sell all three in one order. The pool has a way to merge notes. Nothing here uses it.

**6. What a sale brings cannot be taken out yet.** As with an order that came back: the SOL is a note in the
pool, hers and out of reach. Taking a note out is the next thing to build, and it has not been tried.

**7. The refused sale is a check of your machine, not of the code.** In my sandbox it shows that the stand-in
pool looks at what it is given. On yours it shows that the released pool verifies a proof the SDK for
JavaScript carried to it, and fails a transaction whose proof is not that one. The gate prints what the pool's
program said.

**8. A test of V56B checked less than its name says.** The test runner takes any two addresses of the pool's
SDK for equal. So where a test on paper said that an order is "paid to the wallet's shielded address", it
compared nothing. I found it here, because a change that makes a sale pay your service failed no test. On a
ledger it never mattered: there each buyer opens her note with her own key, and no other key opens it. On
paper it is checked by the address's bytes now, for purchases and for sales, and that change fails.

## 4. What it does not show

- **A sale from the page, in a browser, with a wallet extension.** `sell()` was run by a test.
- **A proof made anywhere but on this machine. An enclave. An indexer.** The tree was read from the local
  ledger whole, which nothing can do on a real network.
- **A purchase made of SOL the wallet holds as a note, on a ledger.** On paper the five of your run are built
  again. No flow sends one.
- **A sale that is not filled.** Not one that lapses and comes back, and not one in a busy market.
- **A sale after the market completed its curve.**
- **A sale by a wallet that holds only what a wallet extension gives a page.** The seller here holds a
  shielded keypair. The code for the other kind is written and was not run.
- **A note taken out of the pool.** Not tried.
- **A maker paying herself back. Your server as a whole. A service that runs by itself.** As before.
- **The switch on mainnet. A real network, real funds.** As before.

## 5. What is not built

- **Selling from the page.** It needs a route to a prover and a route to an indexer, and the two decisions of
  section 6.
- **Somebody else paying for a seller's transaction.** So that her wallet does not show.
- **Asking the ledger whether a note is spent.** The page would otherwise have to remember its own sales.
- **Merging notes. Taking a note out. A purchase from a note of SOL as a flow.**
- **The page saying what became of each order.** Proposed in V58B's notes. Still not built.
- **A limit on what refunds cost your service. A list of the engine's markets. Your listings. A real
  network.** As before.

## 6. What is yours to decide

New with this gate: two.

**1. Who makes the proofs when a wallet sells from your page.**

| Choice | What it means |
|---|---|
| Helius' prover in an enclave | What the pool's SDK is built for. Only the enclave sees the secret. Needs their yes |
| A prover you run | You are handed every seller's notes and secret. The SDK asks it only if it is in an enclave too |
| Nothing, for now | Buying, fees and refunds work without it. Nobody sells from the page |

I would ask Helius first. I would not run a prover that is handed your users' secrets outside an enclave.

**2. Who pays for a seller's transaction.**

| Choice | What it means |
|---|---|
| Her own wallet | As built. Anybody sees which wallet sold, and when |
| A wallet of yours | Her wallet does not show. You pay 10280 lamports a sale, and can be made to pay for nothing |

The second needs a limit before it is built, like the one refunds still wait for.

Still open: the three of REFUNDS.md, the two of PAID.md, the two of POOL-NUMBERS.md and the rest of FLOWS.md.

And whether this patch goes into your repository. Read it first. It replaces the patch of V58B.

## 7. What is in the candidate

- `repo/`: the copy of your repository with the new files in it, without `node_modules`, `.git`, build output
  and `.env` files. No `.env` file was read or copied.
- `ghost-engine-v59b.patch`: everything that was added and changed, 37 files. It was applied to a second fresh
  copy of your repository and gave exactly the files that were tested.
- `host/`, `circuit/`, `refund/`, `bin/ghost-service`: the sources of the service, copied from the run of V58A,
  the builds of its two relations, and the service as it was built here and run.
- `service/`, `launch/`: the service's work folder on the second ledger and on the third, each with its
  journal, its record of the ledger, its application proofs and `service.stderr.txt`. `master.txt` in each is
  the run's test master secret, which is no secret.
- `accounts-open-pool/`: the starting accounts of the third ledger.
- `evidence/launch-notes.tsv`: the six notes the wallets found: whose, of what, how much, the place in the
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
- `evidence/v59b-results.sha256`: seals the candidate.

What the prover was asked, for the eight orders and for the sale, is not kept.

## 8. What was run here before this was sent

In my sandbox, where the pool program and the pool's prover are stand-ins and the application proofs are real.
On your machine both are the real ones.

- The gate file as you have it, from start to end, in five kinds of shell: each passed, and what they printed
  is the same but for names, addresses and numbers. Once more under Node 24.22.3 with npm 11.19.1. In these
  runs the launchpad's tests ask no prover: the three lines of the gate about the prover are changed in my
  copy, and nothing else of the gate is but the three lines that name the Rust toolchain.
- Eleven ways it has to stop, and does. Nine as for V58B: no prover; the candidate of V57A in place of V58A's;
  a repository that already holds V58B's patch; the circuit tool newer than the build of the market relation;
  a source of the refund relation newer than its build; a changed proving key of the market relation; a
  changed proving key of the refund relation; told to end on the third ledger; Ctrl-C on the second. And two
  with the gate's lines about the prover as you have them. A prover that answers every request for a proof
  with an error: the gate stops on paper at the first order and prints what the prover said. A prover that
  answers with a well-formed proof of something else: all eight on paper are taken for proofs, the pool fails
  the sale, and the gate prints what the node said. None left a validator or a service running.
- 68 changes to the launchpad's code, each put in alone and run against the tests on paper: 66 make a test
  fail. Two do not, and cannot, as before. One leaves the wallet's viewing key out of an output: the pool's SDK
  for JavaScript goes by the tag and never reads that key. The other counts every note that is not the market's
  token as lamports: a market pays in its token and in SOL only. The 33 that are new with this gate all make a
  test fail. Among them: the order's note going to its maker, the rest going to the
  market or to the service, a unit lost, the terms left off, the same blinding twice, a recipient's key left
  in the clear, the tags changed round, another tree, another door, a statement of a transaction of no ring,
  a sale of a note of another token, of another ring or of a spent note, a sale or a purchase that pays the
  service, a limit above the estimate, the service not told, a wallet's own transaction read twice, a failed
  one read, one the ledger lacks passed over.
- 67 records of what the flows sent and of what the wallets found, each altered in one thing, given to the
  gate's own look at the ledger: it stops at each. Among them: the rest a unit more or less than the note held
  less what was sold, the rest said to be made by the fill, what the sale brought said to be made by the sale,
  the sale said to be her purchase with its slot and all, the sale left out.
- Once, by hand, the test of the flows with the launchpad's real way to a prover and a stand-in that answers
  with what my stand-in pool takes: section 3.
