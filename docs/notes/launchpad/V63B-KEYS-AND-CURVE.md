# V63B: the keys of a setup made in parts, and a market that completes its curve

Local test only. Nothing was deployed, and no key of a wallet of yours was used.

## 1. In short

Two things were open that this gate closes on a local ledger.

**The keys.** Your program checks two kinds of proof, each with a key that is part of its build. Until now
both keys came from a seeded setup: anybody who reads the gate can make a proof under them, and the program
takes it. This gate makes the two keys in a setup of parts, with the circuit tool's own `ceremony` commands,
puts them into the program, and runs everything on that program. A proof made under the old seeded keys is
refused by it.

**The curve.** No gate had taken a market to the end of its curve from the launchpad. This one does: a purchase
larger than what the curve still takes is filled for exactly what completes the curve, the rest comes back as
change in the same transaction, and the market trades on as a pool.

What a setup is worth depends on two things this gate cannot decide for you: which phase-1 file it was begun
from, and who added a part. Section 4 says what each case means. Read it before you call any key real.

The program this gate builds is still not a program to deploy: it has a test address and a synthetic platform
address. Section 6 says what is not built.

## 2. What was added

In the repository (the patch holds 43 files: 41 new and 2 changed, and takes the place of V62B's patch):

- `tests/ghost-engine-curve.test.ts`, 6 steps: a launch; a first purchase of 2 SOL; a second of 120 SOL that
  completes the curve; a purchase of 1 SOL and a sale in the pool; the creator's fees; what became of the four
  orders.
- `tests/ghost-engine-keys.test.ts`, 2 steps: a service that proves under other keys than the program holds
  launches a token; the opening is refused with the program's error 7435.
- `docs/GHOST_ENGINE.md`: what the two tests show, what is said of keys and of review, how to run the tests.
- Nothing in `shared/`, `server/` or `web/` changed. No line of the launchpad's own code is other than V62B
  left it.

Outside the repository:

- `ghost-keys.sh`, the keys tool, 256 lines. The gate carries it, tries it, uses it, and puts a copy into
  every keys folder it begins. Its commands: `phase1`, `begin`, `add`, `list`, `check`, `grew`, `finish`.
  It does none of the mathematics: it calls the circuit tool (xark 0.3.1) for that.
- Your keys folder. It holds the two circuits of your run of V62A, the two chains of parts, the keys as the
  last part left them, which phase-1 file it was begun from, and the tool. Nothing in it is secret.
- In the candidate: `keys/` (a finished copy of your keys), `engine/` (the source of the program with its five
  changes, the verifier crate with the two new keys, and the program file), `seeded/` (the two relations
  with the old seeded keys, for the test of the keys), `export/` (what the circuit tool exported).

The source of the program is changed in five places, seven lines in all, each in the place of what the source
of revision 7 has there:

1. the verifier crate: the comment that said both keys come from a seeded setup;
2. the verifier crate: the word for how the keys were made, `seeded`, is `single-party` or `ceremony`;
3. the program: the comment that said both keys are seeded test keys;
4. the program: the message of the line that stops a build without the feature that marks a test;
5. the program: its first check, which refused every key that was not `seeded`, now refuses every key that
   is neither `ceremony` nor `single-party`.

None of them is in what the program does with a transaction. The gate holds that against the two program files
themselves: they have one length, and every byte in which they differ is a byte of one of the two keys.

## 3. What the run shows

Every number in this section is one the gate printed or checked. Lines of the gate begin with `GHOST V63B`.

**The keys tool, tried first** (on two chains of the small circuit, so that it takes four minutes and not
fifteen). It began a setup, added three parts, found an older copy of the folder grown with nothing taken out,
and finished both keys; the circuit tool said of each that it was made in three parts. Then ten changed copies:

| what was changed in a copy | who refused it |
| --- | --- |
| a record taken out of the middle of a chain | the tool |
| the count of parts raised | the tool |
| a part that does not begin where the one before it ended | the tool |
| the key of an earlier part put in the place of the last | the tool |
| the name of a part, held against an older copy of the folder | the tool |
| the later parts taken out again, held against the fuller copy | the tool |
| a setup that no part was added to, to be finished | the tool |
| a setup to be begun where a folder is | the tool |
| another phase-1 file than the one the setup was begun from | the tool |
| the proof of a part (one bit of it) | the circuit tool |

One change is found out by nobody when the folder stands alone: **a changed name**. The tool lists it and the
circuit tool verifies the chain. A name is not bound to anything. Section 4 says what follows.

**Your keys.** The gate began your keys folder, or took it as it was; the lines `the market key, part ...`
and `the refund key, part ...` list what it holds. It finished a copy: the circuit tool verified both chains
against the phase-1 file, from the first key to the last. Your folder was not written to by that.

**The program.** Built again from the source of your run of V62A with the five changes of section 2 and the two
keys. The line `GHOST V63B the keys:` says in how many bytes the two program files differ, and that every one
is a byte of a key. The circuit tool was then asked about two proofs your run of V62A kept, the opening of a
market and the refund of an order: it verifies each under the seeded key, and neither under the new key.

**Everything V62B ran, on that program.** 141 tests on paper against your run; 7 on the first ledger (which
still has the program of your run: those transactions carry no proof); 6 with the service; 19 of the flows.
On the second and the third ledger the engine is the new program, and the service proves under the new keys:
the gate asks each validator for the account that holds the program and compares it with the file it built.
The two ways a token could leave your ring stay refused, with 0x1ced and 0x1cee.

**A market completes its curve** (fourth ledger, 6 tests, 9 transactions of wallets, 5 deliveries of the
service). With a fee of 4%:

| step | what was paid in | what came of it |
| --- | --- | --- |
| first purchase | 2 SOL | 60,409,924,487,594 base units; the curve has 1,920,000,000 of 88,576,623,265 lamports |
| second purchase | 120 SOL | 90,267,315,902 lamports used: the curve is complete, to the lamport |
|  |  | 728,693,353,452,861 base units bought, and 29,732,684,098 lamports back, in one transaction |
| purchase in the pool | 1 SOL | 2,261,207,155,176 base units, nothing back |
| sale in the pool | 30,204,962,243,797 base units | 10,870,319,567 lamports |
| the creator's fees | | 1,255,086,785 lamports, her share of all four fills |

- Before the second purchase was made, the page's estimate said that it completes the curve and what comes
  back. An estimate is made from the rounded view, so it is not the fill to the lamport: the fill is.
- The buyer found two notes of one transaction, side by side in the pool's tree: what she bought, and her
  change. Both tags of her order stand on the ledger. No other order has a second tag.
- The platform's share of those fees is 2,928,535,834 lamports. Nobody asked for it in this test.
- What the page showed after each fill: 33.6 SOL, 419 SOL, 429 SOL, 327 SOL. Right after its curve is complete
  a market is valued 419,999,999,999 lamports: one lamport under 420 SOL, because a valuation is a whole number.
  Rounded down to three digits, the page shows 419 SOL. That is yours to decide (section 7).
- Each delivery cost the service 10,500 lamports, the one that paid two notes too.
- The pool's account of lamports holds 123,000,000,001 lamports more than the ledger started with: the three
  purchases, and the one lamport a market is created with. Nothing left the pool on this ledger.

The gate then works those numbers out itself. It reads what stands in the open (how many lamports each purchase
held, and the fee the market was created with) and runs the launch profile as plain numbers, by the rules the
engine gate V62A holds in its own checker. Those rules share no line with the launchpad's TypeScript or with
the service's Rust. Every amount in the table is what those rules give, and what the wallets found.

**The keys, on a ledger** (fifth ledger, 2 tests). The engine is the new program. The service proves in the
two relations with the old seeded keys: it is the service anybody could run who has read the gate. A token is
launched with it. Two transactions land, the token's and the market's: they carry no proof. The opening
carries one. The node tries it, and the program fails it with 0x1d0b, its error 7435. Nothing is sent. The
gate reads the ledger: the creator's wallet is named in two transactions, the service's in none. The one
proof that service made is still in its folder: the circuit tool verifies it under the seeded key, and not
under the new one.

**The launchpad's whole suite**, with the new files in place: 61 test files, 1,121 tests passed, 82 skipped
because they need a run or a ledger, none failed. Both type checks pass, and the web build has the page.

## 4. What a setup is worth

A key pair is made from random numbers. Whoever knows all of them can make a proof of anything, and your program
would pay for it. That is the whole danger, and a setup in parts is the answer to it: each person adds numbers
that their machine draws and never writes down, and the key can be forged only with the numbers of every part.

**The phase-1 file.** Your two keys begin from a file that is the same for every circuit of its size. The gate
knows the public file by its BLAKE2b digest: `powersOfTau28_hez_final_15.ptau`, which the snarkjs project lists
and many projects use, made by many people over years. If you give the gate another file, it says REHEARSAL at
every turn, and it is right: whoever made that file can forge under every key begun from it.

**The parts, and the three words.** The circuit tool has a word for a key, and writes it into what it exports:

| word | when | who can forge |
| --- | --- | --- |
| `seeded` | every gate before this one | anybody who knows the seed. The seed is in the gate |
| `single-party` | one part was added | whoever added it, if they kept their numbers. Nobody else |
| `ceremony` | two parts or more | only all of them together, if every one kept their numbers |

The last line of the gate says which of them your keys are. With your part alone they are `single-party`: that
protects your markets against everybody but you. While only you trade, that is enough. Before anybody else's
money is in a market, it is not: they would have to trust that you did not keep your numbers, and nothing can
show them that you did not.

**How somebody else adds a part.** They need the keys folder, which you can send by any way, the circuit tool,
which they install themselves, and one minute:

    cargo install xark-cli --version 0.3.1 --locked
    bash ghost-keys.sh add <the keys folder> "<their name>"

It prints two lines. They publish them where people know it is them, and send the folder back. You run

    bash <your keys folder>/ghost-keys.sh grew <your copy from before> <the folder that came back>

and then this gate again, without a name. Keep a copy of the folder before you send it: `grew` needs it.
Every part changes both keys, so the program is built again by the gate, and every market that is ever
opened must be opened under the keys of the program that is deployed.

**What nothing here can show.**

- Who added a part. A name is what was typed. The tool finds a changed name only beside an older copy of the
  folder. That is why each person publishes the two lines `add` prints: the digest of their record. Whoever
  wants to know that a part is in the keys looks for that digest with `ghost-keys.sh list`.
- That somebody did not keep their numbers. That is what "honest" means here, and it cannot be proved.
- That the people are independent of each other. Three parts added on one machine are one person.
- That the circuit tool is right. The mathematics of a setup is all in xark 0.3.1, which is version 0.3 of a
  young tool. This gate checked what it could from outside: the tool verifies both chains; it refuses a chain
  whose proof of a part was changed; proofs under the new keys pass your program; a proof under the seeded
  keys does not. It did not check the tool's mathematics by a second implementation.
- That the circuits are right. A key is for a circuit as it is. If a review finds something to change in a
  relation, the key of that relation is void and has to be made again, by everybody.

**What this is not.** The plan of this project puts the setup for real money after two other things: a review
of the relations by somebody else, and a freeze of them (V46B-NEXT, point 5: "independently review and freeze
final relation and custody architecture; only then conduct appropriate production setup"). This gate does not
take the place of that. It gives you the tool the setup will be made with, shows that keys made with it work
in your program and that the seeded ones stop working, and gives you keys to test with. If a relation changes
after a review, its key is made again with the same commands.

## 5. What the run does not show

- A setup with more than one person. Every part of this run was added on your machine.
- A refund proved under the seeded key, sent to the program on a ledger. The circuit tool refuses such a proof
  under the new key, and the program checks a refund by the same call as an opening, with the other key (its
  error for it is 7443). The opening was sent, and refused.
- The platform's fees paid after a curve is complete, an order that is still open when the curve completes,
  and two orders that reach a market in one slot.
- A market that completes its curve by a purchase that fits it to the lamport, with no change.
- Anything new about your prover. It made a proof of a delivery with two paid notes when your run of V62A
  was made: one of the eighteen orders of that run was paid what it bought and its change. Where this gate was
  written, a stand-in took the prover's place, as for every launchpad gate.
- As every gate before it: a busy or a public network, a node that lies, a fork, load, a key that is lost, or
  any privacy against whoever holds the service's master secret or against the node the service asks.

## 6. What is not built

- **The program to deploy.** The program in this candidate has the address of thirty-two bytes 84, which
  nobody holds a key for, and a platform address anybody can derive. A program to deploy needs your program's
  address and your platform's shielded address in its source, and the service built for that address. That is
  the next gate. It will also rehearse the deployment itself, through the loader, on a local ledger.
- **A ring that the pool takes.** Your program is a custom ring. The pool obeys a ring only when the pool's
  governance has switched that ring on, unless the pool is set to switch rings on by itself. Your launchpad
  reads that from mainnet: `npm run doctor`, the lines under "Custom rings on mainnet". Nothing I build
  changes what those lines say.
- **The page in a browser by a test, a list of the engine's markets, the service running by itself.** Next.
- **A review by somebody else.** Not mine to do.

## 7. What is yours to decide

1. **Who adds a part before anybody else's money is in a market.** Two or more people who do not answer to
   each other. Each needs a minute and the circuit tool.
2. **What the page shows right after a curve is complete.** It shows 419 SOL, because the valuation is one
   lamport under 420 SOL and the view is rounded down to three digits. If it should show 420, the rounding of
   the view has to change, in the service, and that is a change of what the public is shown.
3. **Whether the keys folder is published.** It holds nothing secret, and a setup that nobody can check is worth
   less. The usual way is a public repository with the folder and the lines each person published.

The decisions of V62A and V62B are still open: see `TOKENS-STAY-IN.md` and section 6 of V62B's notes.

## 8. How this gate was checked where it was written

Where this gate was written there is no prover of the pool and no public phase-1 file. A stand-in took the
prover's place, and the pool program there takes the hash of a statement for its proof, as for every launchpad
gate before this one. The proofs of your own two relations are real there: the program verified each, and
refused the seeded one. The phase-1 file there was made on that machine, in the form and the size of the public
file. So every key that machine made is a test key.

- The file you run passed there five times, in five kinds of shell: a terminal, the agent's own shell, colours
  forced, a CI variable, and no terminal. What it printed is the same line for line, but for names, digests and
  numbers that differ from run to run. In those five the gate did not know the phase-1 file: a rehearsal, with
  a keys folder that was there.
- It passed once more where it began a keys folder under a name ("keys made by one person"). And once more,
  with Node 24 and npm 11 as on your machine, after a second part was added by hand with the tool from the
  folder, as another person would add one, and `grew` had found nothing taken out ("keys of a setup made in
  parts"). For these two, the copy of the gate that ran there carried the digest of that machine's file in the
  place of the public file's: the road is the one you take, the file is not.
- It had to stop 22 times, and did, each time saying why. At its arguments: one too few; no phase-1 file; a
  keys folder that is there, with a name; one that is not there, without a name; a name the tool would refuse;
  a keys folder inside the repository; a folder that is no keys folder; nowhere to make one. At what it needs:
  no prover; no cargo-build-sbf; the candidate of V58A in the place of V62A's; a repository that holds the
  patch of V62B; a new file with one character changed. At a keys folder that is there: a record gone; begun
  for another circuit; begun from another phase-1 file; a proof of a part changed, which the circuit tool
  refuses. At its own parts, in copies with a fault put in: a keys tool that takes a broken chain; a sixth
  line of the program changed, which the comparison of the two program files finds; the seeded keys left in
  the relations the service proves in; and the seeded program on the ledger of the keys, where the launch
  then gets through. And once it was told to end, as Ctrl-C does, while it began a keys folder: nothing was
  left where the folder was to be, and no validator, service or circuit tool was left running.
- The gate's own looks were given what a passed run left, with one thing changed: 177 changed records for the
  ledger of the curve, 26 for the ledger of the keys, and 67 changed files for the keys and the two program
  files. Each stopped, with words of its own.
- Not run again: the 174 mutants of the launchpad's client code that V61B ran, because no line of that code is
  changed; and the stops of V62B that need an engine candidate that was tampered with.
- Not possible there: the public phase-1 file itself. On your machine the gate holds the file you give to the
  digest the snarkjs project publishes for it. If that digest were wrong in this gate, the gate would call the
  public file a rehearsal; it could not call another file public.
