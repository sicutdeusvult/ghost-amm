# V60B: a wallet takes its SOL out of the pool

LOCAL TEST ONLY. Nothing is deployed. The only keys that sign are the run's test wallets and the service's test
key, and what they sign goes to validators on this machine that this gate starts and stops.

## 1. What this gate is

Until now, what your market paid a wallet stayed in the pool. What a sale brought, a creator's fees, an order
that came back: each is a note of SOL, the wallet's own and out of reach. This gate closes that loop. The
wallet takes the lamports out, to an address on the ledger.

Nothing of the engine changes. It is the engine of V58A, and the gate takes the same candidate of V58A that
V59B took. It takes the place of V59B: it runs everything V59B ran, and its patch holds everything that one's
patch held.

**Why the engine needs no change, and what that also means.** The engine's door for a wallet's own notes looks
at two things: that it carries a transaction of a ring, and that the transaction is on one of the two rails on
which every owner authorizes her own notes. It hands the pool every account it was given. It does not look at
what moves in the open. So lamports leave through it as it is. So do tokens: I tried that once by hand, and
section 3 says what happened. Whether they may is yours to decide, and it is the one new decision of this
gate: section 6.

The gate never writes to your repository. It works on a copy inside its own folder and leaves a patch. Its
three ledgers and the service's work are in that folder. The validator and the service are stopped when the
gate ends, however it ends. It runs no browser.

**The takings out of this gate have never run with a real proof.** Not on my machine, not on yours. Yours ran
V59B: your prover took the requests of the SDK for JavaScript, and the released pool program verified a proof
that SDK carried to it. A taking out asks the same prover, the same way, for a proof of the same circuit.
Three things in it are new. Something moves in the open, so two numbers of the statement that were zero in
every proof this project has asked for are not. Where a whole note leaves, the transaction makes no note at
all. And one of the wallets is of the other kind: its keys are derived from one signature. In my sandbox
there is no prover and no released pool program: a stand-in takes the hash of the statement for its proof. So
I could check everything about the statement, and nothing about the proof. Section 3 says what I checked
instead. If a step stops on your machine, the gate prints what the SDK, the prover or the node said. Paste
that back: it is what I need.

## 2. What was added since V59B

No new file. Seven of V59B's changed. With V59B's: 35 new files, and the same five lines in two of yours.

`ge/` stands for `ghost-engine`.

| File | What changed |
|---|---|
| `shared/src/ge/spend.ts` | Lamports that leave the pool: the note that is left, the statement, the instruction |
| `shared/src/ge/flows.ts` | `takeOut()` |
| `shared/src/ge/instructions.ts` | The units a taking out asks for: 320000 |
| `docs/GHOST_ENGINE.md` | Says how lamports are taken out, what anybody sees of it, and what is missing |
| `tests/ghost-engine-spend.test.ts` | Four tests of the new code in `spend.ts`, on paper |
| `tests/ghost-engine-flows.test.ts` | Four tests of `takeOut()`, on paper |
| `tests/ghost-engine-launch.test.ts` | Five new steps on the third ledger |

Nothing changed in the page, in your server, or in the engine.

**How lamports are taken out.** `takeOut()` takes a note of SOL the wallet found with `paid()`, a number of
lamports, which is some of the note or all of it, and an address.

1. It refuses what cannot work before it asks anybody anything: a note that is not of SOL in your ring, a note
   that was spent, more lamports than the note holds, what is no address. An address that holds nothing has to
   get at least what the ledger wants an account to hold, 890880 lamports on these ledgers: the ledger takes
   no smaller transfer to it.
2. It makes one note at most: the rest, which is the wallet's again. Where the whole note leaves, it makes none.
3. It states the transaction. The lamports and the address are part of what the wallet signs and of what is
   proved.
4. It gets the note's place in the pool's tree. That comes from outside, as for a sale.
5. The wallet signs the digest of the transaction, and has the pool's prover make the proof.
6. It sends one instruction, through the engine's door for a wallet's own notes: a sale's, with two accounts
   more at its end. They are the pool's own account of lamports, and the address. The wallet pays for it.

Nobody else has a part in it. This site is asked nothing, and your service does nothing.

**What a wallet needs for it.** What it needs to sell: it must sign a message, reach a prover, and learn where
its note is in the tree. Nothing more.

**What it costs the wallet.** The fee of the ledger, and 5000 lamports the pool takes for a transaction of a
ring: 10320 lamports here, where a sale costs 10280.

**What `paid()` needs to be told.** As for a sale. A taking out names no market, so the market's history does
not hold it. Told which transactions were the wallet's own, `paid()` shows the note as spent and finds the
rest.

Among what `takeOut()` hands back are the 32 bytes the rest comes from, as `sell()` hands back its own.

## 3. What the run shows

Everything V59B showed: the tests on paper (127 now), the 21 transactions on the first ledger, the market of
V56A with your service on the second, the flows on the third.

**New, on paper.** Eight tests. Your run of V58A took no note out, so nothing of it can be held against this
code. What these tests show is what the code does by itself.

- The rest goes to the note's owner, as a note of SOL in your ring. Where the whole note leaves, there is none.
- The amount and the address are in what the owner signs. Another amount or another address gives another
  digest, with the same notes.
- The instruction is the one for a wallet's own notes, with nine accounts: the seven of an order, then the
  pool's account of lamports, then the address. The amount stands once in its data.
- `takeOut()` is one transaction, and asks nobody but the wallet, the ledger and what hands out the note's
  place. It refuses what section 2 lists before anything is asked. Where the note's place or the proof cannot
  be had, or the node does not take the transaction, it says so and sends nothing.

**New, on the third ledger.** After the flows of V59B.

| Step | What happens |
|---|---|
| The seller takes out half of what her sale brought, to her own address | One transaction, which she alone signs |
| She looks, and says which transaction was hers | The note is spent. The rest is a note of hers again |
| She takes the rest out whole, to an address that held nothing | No note is made. The address holds what left |
| The maker of the order that came back takes out half of it, for another address | Proved for that |
| Before his wallet signs, the transaction is changed: one lamport more | The pool's program fails it |
| The same again, changed to pay yet another address | The pool's program fails it |
| He looks | His note is still his. Neither address holds a lamport. Nothing was sent |
| He takes the order out whole, to his own address | As it was proved, it gets through |
| The creator takes her fees out, to her own address | One transaction of hers |
| The second buyer sells her whole note | An order with no rest. Your service fills it |
| She takes out all that the sale brought | To her own address |

The second buyer's wallet holds only what a wallet extension gives a page: her shielded keys are derived from
one signature. Until this gate no wallet of that kind had spent a note in this project.

Five transactions took lamports out. Together they are every lamport your market paid these wallets in notes:
what the two sales brought, the creator's fees, and the order that came back. The test adds them up, and the
gate adds them up again from the ledger.

What changes the two transactions stands between the code that had them proved and the key that signs them
for the ledger. A wallet's software stands there, and so does a page that is not yours. It can change the
transaction. It cannot make the pool take it.

**Then the gate looks for itself.** It asks the validator for each of the five as it ran. Each is one
instruction of your program, signed by nobody but who paid. The account the lamports left is the pool's own:
the address made of the pool's program and the words `sol_interface`, which no key signs for. The system
program holds it, and it holds lamports and nothing else. The number the transaction names once, in the open,
is the number of lamports the ledger moved: out of that account, and into the address the transaction names
last. Who paid, paid 5320 lamports to the ledger and 5000 more. Nothing else changed hands outside the pool's
own accounts.

The two addresses of the transactions that were changed hold nothing, and the ledger names them in no
transaction. The address that held nothing is named in one. The four wallets that sent anything are named in
the transactions the record holds, and in no other: the seller in four, the second buyer in three, the maker
of the order in two, the creator in four. None failed.

Your service's wallet paid for six transactions: three market doors, the refund door, and two market doors
more, one after each sale. They cost it 62850 lamports: 10500 for each market door and 10350 for the refund.

The wallets found eight notes, and the validator is asked for the transaction that made each. The seventh is
the one note the first taking out made: the rest, which is what the sale brought less the half that left.

The circuit tool verifies again every application proof the service made: four on the second ledger; eight on
the third, seven of them under the key of the market relation and the refund under the key of the refund
relation. The proofs of the sales and of the takings out are not among them. They are proofs of the pool, and
the pool's program verified each when its transaction landed.

**What I checked in place of the proof.** Three things.

- The statement. The stand-in pool takes a transaction only if what stands where the proof goes is the hash of
  the statement as the pool's program itself derives it from the instruction. The launchpad's hash was that
  for all five. For the two that were changed it was not: the pool derived another statement from the changed
  instruction, and failed them. So the amount and the address are in the statement as the pool reads it.
- The request. The same code asks the prover as for a sale: the tests' wallets did not change. Two numbers of
  the request that were zero for every proof so far are not zero now: what moves in the open, and how much. I
  read both SDKs for them. Both write SOL as the same number, which I also computed with the one for
  JavaScript, and the amount as the modulus of the field less the lamports, in the same hex.
- The way to the prover and back. Once, by hand, I put a stand-in where the prover is that answers as a prover
  does, with what my stand-in pool takes. It can give that for about half of all statements, so each step was
  tried until it got through. A wallet of each kind sold half a note and took out all the sale brought: the
  launchpad asked through the wallet's own key holder, read the answer, packed it and sent it, and the pool
  moved the lamports. That is everything but a proof, for both kinds of wallet.

None of this is the proof. A prover that proves such a statement, and a pool that takes the proof and moves
the lamports, is what your machine shows first.

### What this showed that you should know

**1. The engine lets tokens out too.** Its door does not look at what moves in the open. I tried it once by
hand, in my sandbox, outside this gate: half of a buyer's note of the launched token went into an ordinary
token account of her own, in one transaction through that door. The pool program of my sandbox differs from
the released one only in how it checks a proof. The launchpad's code does not build that transaction, and
this gate does not run it. But whoever holds a note can build it: the pool's SDK has what it takes. Outside
the pool the token is an ordinary token. It moves and trades in the open, anywhere, and nothing there pays
your fees or the creator's. Section 6.

**2. A taking out hides nothing of its own.** The wallet that paid for it, the address the lamports went to,
and how many they were: anybody reads those. It does not name the note that was spent. But amounts and times
tell. An order of one SOL comes back, and one SOL leaves. A sale is filled, what the market is shown to be
worth goes down, and lamports leave for the wallet that sold. What is confidential is what stays in the pool.

**3. The lamports can go to any address.** Not only to the wallet's own. The address and the amount are part
of what is proved, so nobody who handles the transaction afterwards can change them. An address that holds
nothing has to get at least 890880 lamports.

**4. Whoever makes the proof is handed the same as for a sale.** The note that is spent, the rest, and the
secret the wallet's nullifiers are made of.

**5. A wallet extension is asked to sign 32 bytes it cannot explain, as for a sale.** In the gate the second
buyer's key signs them without asking anybody. What an extension shows its user for them, and whether it
signs at all, has still not been tried.

**6. One note at a time.** A wallet that was paid three times takes out three times: three proofs and three
times 10320 lamports. The pool has a way to merge notes. Nothing here uses it.

**7. Each spent note costs the pool's tree something for a while.** The pool opens an account for the
nullifier of every note that is spent, and the pool's tree pays what that account must hold: 967440 lamports
in my sandbox, of which whoever paid for the transaction brought 5000. The pool's code gives it back to the
tree when the pool's operators close that account, and a tree that has nothing left to lend fails the next
spend. It is the same for a sale. It is the pool's to run, not yours. I say it because the ledger shows it,
and because a ring that is used much leans on those operators.

**8. The units are measured on your machine for the first time.** In my sandbox the five took between 38000
and 72000 of the 320000 they ask for, with a pool that verifies nothing. On your machine the sale of V59B took 205524
of 280000. The gate prints what the five took on yours. If one runs out, the line the gate prints says so.

**9. A market's only holder gets no estimate for selling all she holds.** I saw it by hand, and it is not new
with this gate. With one buyer in a market, this site gave no estimate for a sale of everything she had
bought, and so `sell()` made no order. Half of it was quoted and filled. The estimate is made from the rounded
view the public is shown. I take the rounding to be the reason and did not go further into it. In the gate
the second buyer sells her whole note, and that is quoted: the first still holds some of hers.

## 4. What it does not show

- **A taking out from the page, in a browser, with a wallet extension.** `takeOut()` was run by a test.
- **A proof made anywhere but on this machine. An enclave. An indexer.** The tree was read from the local
  ledger whole, which nothing can do on a real network.
- **Tokens taken out by the launchpad's code.** Not built. What the engine allows is in section 3.
- **Lamports sent to anything but a plain address.** An account of a program, say. Not tried.
- **More than one note in one transaction.**
- **A purchase made of SOL the wallet holds as a note, on a ledger.** As before.
- **A sale that is not filled. A sale after the market completed its curve.** As before.
- **A maker paying herself back. Your server as a whole. A service that runs by itself.** As before.
- **The switch on mainnet. A real network, real funds.** As before.

## 5. What is not built

- **Selling and taking out from the page.** Both need a route to a prover and a route to an indexer, and the
  two decisions of V59B.
- **Somebody else paying for a wallet's transaction.** So that the wallet does not show.
- **Asking the ledger whether a note is spent.** The page would otherwise have to remember what it spent.
- **Merging notes. A purchase from a note of SOL as a flow. Taking tokens out.**
- **The page saying what became of each order.** Proposed in V58B's notes. Still not built.
- **A limit on what refunds cost your service. A list of the engine's markets. Your listings. A real
  network.** As before.

## 6. What is yours to decide

New with this gate: one. It is about the engine, not about the launchpad.

**May the tokens of a launch leave the pool?**

| Choice | What it means |
|---|---|
| They may, as the engine is | A holder's tokens go to an ordinary account, and trade anywhere, with no fee of yours |
| They may not | The engine's door refuses what moves tokens in the open. A holder sells to the market, or holds |
| Only from some point on | After a market completed its curve, say. The door would have to know the market |

The third is not designed. And the launchpad leaving the button out stops nobody: the door is the engine's,
and anybody can call it. So if they may not, the engine has to say so itself. By my reading that is a small
change to one door. It wants a gate of its own, and it belongs in what the independent review looks at.

You told me that fees, the creator's share and the platform's are to be part of every trade. A token that can
leave is traded elsewhere without them. So I would close the door for tokens, and keep it open for lamports.
But it changes what a holder owns, so it is yours to say, and I have changed nothing.

Still open, and now for taking out from the page as well: the two of SOLD.md, who makes the proofs and who
pays for a wallet's transaction. And the three of REFUNDS.md, the two of PAID.md, the two of POOL-NUMBERS.md
and the rest of FLOWS.md.

And whether this patch goes into your repository. Read it first. It replaces the patch of V59B.

## 7. What is in the candidate

- `repo/`: the copy of your repository with the new files in it, without `node_modules`, `.git`, build output
  and `.env` files. No `.env` file was read or copied.
- `ghost-engine-v60b.patch`: everything that was added and changed, 37 files. It was applied to a second fresh
  copy of your repository and gave exactly the files that were tested.
- `host/`, `circuit/`, `refund/`, `bin/ghost-service`: the sources of the service, copied from the run of V58A,
  the builds of its two relations, and the service as it was built here and run.
- `service/`, `launch/`: the service's work folder on the second ledger and on the third, each with its
  journal, its record of the ledger, its application proofs and `service.stderr.txt`. `master.txt` in each is
  the run's test master secret, which is no secret.
- `accounts-open-pool/`: the starting accounts of the third ledger.
- `evidence/launch-notes.tsv`: the eight notes the wallets found: whose, of what, how much, the place in the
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
- `evidence/v60b-results.sha256`: seals the candidate.

What the prover was asked is not kept.

## 8. What was run here before this was sent

In my sandbox, where the pool program and the pool's prover are stand-ins and the application proofs are real.
On your machine both are the real ones.

- The gate file as you have it, from start to end, in five kinds of shell: each passed, and what they printed
  is the same but for names, addresses and numbers. Once more under Node 24.22.3 with npm 11.19.1. In these
  runs the launchpad's tests ask no prover: the three lines of the gate about the prover are changed in my
  copy, and nothing else of the gate is but the three lines that name the Rust toolchain.
- Twelve ways it has to stop, and does. Eleven as for V59B: no prover; the candidate of V57A in place of
  V58A's; a repository that already holds V59B's patch; the circuit tool newer than the build of the market
  relation; a source of the refund relation newer than its build; a changed proving key of the market
  relation; a changed proving key of the refund relation; told to end on the third ledger; Ctrl-C on the
  second; a prover that answers every request with an error; a prover that answers with a well-formed proof
  of something else, which stops the gate at the first sale. And one that is new, with the gate's lines about
  the prover as you have them: a prover whose answers my pool takes up to the first taking out, and not from
  there on. The pool fails that taking out, and the gate prints in full what was said of the lamports that
  did not get out. None left a validator or a service running.
- 106 changes to the launchpad's code, each put in alone and run against the tests on paper: 104 make a test
  fail. Two do not, and cannot, as before: a viewing key left out of an output, which the pool's SDK for
  JavaScript never reads, and every note that is not the market's token counted as lamports, where a market
  pays in its token and in SOL only. Of the 38 that are new with this gate, seven failed no test when I
  first ran them, and I gave the tests on paper what it takes to notice each. Now all 38 make a test fail.
  Among them: the rest a lamport short, a lamport more stated than was asked, lamports stated as coming in,
  the address left out of the statement or out of the accounts, the lamports going to the wallet whatever
  was asked, the rest going to your service, a note of a token or a spent note taken out, an address that
  holds nothing sent too little, another time told to the pool than the flow was given.
- 112 records of what the flows sent and of what the wallets found, each altered in one thing, given to the
  gate's own look at the ledger: it stops at each. 45 are new. Among them: a lamport more or less in what a
  sale brought, in the creator's fees, in the rest of what was taken out; a taking out said to be a sale, or
  another taking out, with its slot and all; two takings out changed round; the second sale left out.
- Twice by hand, outside the gate: tokens through the engine's door, and the launchpad's real way to a
  prover for a wallet of each kind. Section 3 says what each showed.
