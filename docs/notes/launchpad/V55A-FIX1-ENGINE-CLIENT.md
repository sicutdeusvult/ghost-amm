# V55A FIX1: the launchpad's client of the engine

LOCAL TEST ONLY. Nothing here deploys, signs or sends anything. It reads a run that was made with test keys.

## 1. What this gate is

The engine is the program, the proofs and the service: V54B closed what was left of it on my side. This is the
first piece of the launchpad for it: the code with which your site talks to the service and with which a wallet
builds what needs no proof, with tests that hold every byte of it against the run V54B left on your machine.

It is one slice, not the whole launchpad. Section 4 says what is missing, and why.

**What FIX1 changes.** Two things, and nothing of the launchpad's code.

*How the gate reads a test run.* V55A stopped on your machine with "not all five test files of the engine
client ran and passed". They had: all 31 tests passed there. The gate read the summary line of the test runner
as text, and the runner colours that line wherever the kind of terminal allows it, into a file too. In my
sandbox it does not: it recognises an agent's shell there and switches colours off, so my check had never met
a coloured line. The fault was the gate's, in an assumption I had not tested.

The gate now takes what it needs from the report the runner writes for programs: the test files, every test
by name, and what became of each. It asks for no colours as well. Before it was sent it ran here in five kinds
of shell, one of them set up like yours, in which V55A stops exactly as it did for you. And no step can end
the gate any more without a line that says which step it was.

*One rule in one test.* The test that computes the run's quotes has to know from which view a quote was made.
V55A took a quote only if its line in the run's script stood at the same slot as the answer to `/market`
before it, and wanted five such quotes. The slot of a line is asked for when the line is written, so a slot can
pass between two questions that follow each other at once. Whether one does is the timing of the run. Your run
had its five; another run of V54B may have four, and V55A would stop on it though nothing is wrong. It could
only stop wrongly. It could not pass wrongly: every quote it took was compared in full.

The rule is now the one the service itself goes by. What is shown moves only when a step ends, and an answer to
`/market` names the slot at which its step began. A quote whose line is still in that step was made from that
view, and is computed. A quote asked for after the step ended is counted and left out: the script does not hold
the view it was made from. The test wants five quotes computed or left out so, and at least three computed:
the three the run itself holds inside a step. The gate prints the numbers on the line that begins `profile:`.
An ordinary run gives five computed, three on a curve and two in a pool, and none left out.

The gate never writes to your repository. It works on a copy inside its own folder and leaves a patch. Whether
that patch goes into your repository is your decision.

## 2. What was added

Sixteen new files and four lines in two of yours.

All paths are in the repository. `ge/` stands for `ghost-engine`.

| File | What it is |
|---|---|
| `shared/src/ge/profile.ts` | The arithmetic of a market in whole numbers: a fill, a fee, a quote from a view |
| `shared/src/ge/doors.ts` | A client for the seven doors of the service. It refuses any answer it does not know |
| `shared/src/ge/order.ts` | What a wallet builds without a proof: a public order, the creation of a market |
| `shared/src/ge/index.ts` | The three together |
| `server/src/ghost-engine.ts` | The routes your site passes on to the public |
| `web/ghost-engine.html`, three files under `web/src/` | One page: what a market is shown to be worth, an estimate |
| `docs/GHOST_ENGINE.md` | What all of this is, the words to use for it, and what is not there |
| six files `tests/ghost-engine-*` | The tests, and what reads a run of the engine for them |

The page builds no transaction.

The four lines: `server/src/index.ts` imports the new routes and puts them at `/api/ghost-engine`;
`web/vite.config.ts` names the new page. Nothing else of yours is changed, and none of your rails is touched.

**What the public can reach.** `/api/ghost-engine/market/:mint` and `/quote/:mint`: what is shown, and an
estimate. `/opening/:mint`, `/register`, `/claim`: for a creator and a trader. `/profile`: the constants.
Nothing else: the service's `/status` and `/work` are not passed on, and a test asks for them and gets 404.
A claim through the site is always for the creator's ledger. What `/register` says about other orders is not
passed on.

**How it is switched on.** The routes ask a service only if `GHOST_ENGINE_URL` names its door, as
`http://127.0.0.1:<port>`: the service listens on its own machine, so your server has to run beside it. Without
that variable every route says that the engine is not connected, and the page says the same.

## 3. What the run shows

The tests read the candidate of V54B you named. With it, none of them is skipped.

| What is tested | What it shows |
|---|---|
| Every question the run asked at the doors, 94 of them, is sent by this client | each is the bytes the run sent |
| Every answer the service gave is read | each comes back member for member; an answer with anything else is refused |
| The 10 things of the run that were no question | the client says that the door turned them away, with its status |
| The 3 questions of the run that got no answer | the client says that the service did not answer |
| Every quote the service gave in the step of a view the script shows | the quote computed here, curve and pool |
| The keys of the run's ten test wallets | derived in JavaScript from the same seeds, they are the same keys |
| Every public order of the run | built again from what its maker knew: the instruction the run sent, byte for byte |
| Every body the run's deposits carried for the service | opened in JavaScript with the service's test key |
| The creation of each of the three markets | the instruction and the deposit of the two notes, byte for byte |
| The routes of your site, over real HTTP | the five things pass; the operator's two do not; visitors are limited |
| Your own test suite, both type checks, the web build | they pass with the new files in place |

**Why the bytes matter.** The run was made with the pool's Rust SDK, 0.10.0. Your site pins the JavaScript SDK,
`@heliuslabs/spr` 0.9.0-alpha. Nothing said they agree. For everything in the table they do: key derivation,
the encoding of a deposit into a ring, the encryption of its body, the hash an order commits to, the hash of a
market's first state. That is the result I did not have before this gate, and the launchpad rests on it.

## 4. What is not there

- **An order from shielded notes, and any sale.** A public wallet can only buy by deposit. Selling, and buying
  without naming yourself, spend a note, and that needs a proof of the pool. The JavaScript SDK has the
  functions for it. I could not run them: they need the pool's prover, and there is none I can reach. Your
  machine has a local one; whether the JavaScript SDK can use it is the first thing to find out next.
- **Paying an order back.** Its maker needs a proof of the refund relation. In the engine's runs the test makes
  it with the circuit tool. A browser cannot yet. Either the relation is built for the browser, or the service
  gets a door that makes this proof for a maker. That is a design decision, and it is in section 5.
- **Sending anything, and a wallet flow.** The page shows and estimates. It has no button that signs. The
  builders in `order.ts` are tested byte for byte, but no page calls them yet.
- **Your listings.** You said every token goes but $PRV. I did not touch them: the listings are not in the
  repository I have, they are in your database, and the mint of $PRV is nowhere in the code. Tell me where the
  list lives and I make the change. Deleting rows from a live database is not something I do from here.
- **Three things the SDK calls internal.** The codec of a ring deposit, the hash of bytes as the pool's
  circuits take it, and the nullifier key that is nobody's come from `@heliuslabs/spr/internal`. That module
  may change without notice. The SDK is pinned to one exact version, and these tests fail if any of the three
  moves. Helius should export them; that is a question for them.
- **A real network.** No program is deployed, no ring is activated, no service runs anywhere. The page will say
  "not connected" until one does.

## 5. What is yours to decide

1. **Whether the patch goes into your repository.** Read it first. It adds a page that is reachable at
   `/ghost-engine` once deployed, and says "test stage" on it. If you do not want that page public yet, leave
   out `web/ghost-engine.html` and the line in `web/vite.config.ts`: the rest works without them.
2. **Who proves a refund.** The maker in her browser, or the service for her. With the first a maker depends
   on nobody to get an unfilled order back. The second is far less work, and a maker then waits for the service
   as she does for a fill. I would build the first, and it takes longer.
3. **Where the listings are**, for the change you asked for.
4. **The questions for Helius**, which now are four: activate a ring for the GHOST program; give access to the
   prover and the indexer for a custom ring; export the three internal things; and say whether the JavaScript
   SDK and the Rust SDK are meant to stay byte-compatible, since your site depends on it.
5. Still open from V54B: the step and the digits of what is shown; who may reach the service; backups of the
   record and the secret. And from before: the audit, the ceremony, the rehearsal on a real network.

## 6. What is in the candidate

- `repo/`: the copy of your repository with the new files in it, without `node_modules`, `.git`, build output
  and `.env` files. No `.env` file was read or copied.
- `ghost-engine-v55a-fix1.patch`: everything that was added and changed. It was applied to a second fresh copy of
  your repository and gave exactly the files that were tested.
- `GHOST_ENGINE.md`: the document the patch adds to `docs/`.
- `evidence/tests-against-the-run.txt`: the new tests, each by name, against the run of V54B.
- `evidence/tests-against-the-run.json`, `tests-whole-suite.json`: the reports of the test runner the gate reads.
- `evidence/counted-against-the-run.txt`: how much of the run the tests held the code against.
- `evidence/tests-whole-suite.txt`, `typecheck-node.txt`, `typecheck-web.txt`, `web-build.txt`: your own checks.
- `evidence/repository-as-copied.sha256`: every file of the copy before anything was added.
- `evidence/v55a-fix1-results.sha256`: seals the candidate.
