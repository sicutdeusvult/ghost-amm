GHOST V64 -- YOUR PROGRAM: BUILT FOR YOUR ADDRESS AND YOUR PLATFORM WALLET, WITH THE KEYS OF YOUR SETUP, IN THE
NEWEST FORMAT, AND ITS DEPLOYMENT REHEARSED

Local test only. The gate deployed nothing, and it read no key of yours: it takes a values file, in which
nothing is secret.

1. IN SHORT

Until this gate the program of the engine could not be deployed by anybody: it stood at a test address nobody
holds a key of, and seventy percent of every fee went to a platform address whose key anybody can derive. V63B
gave it keys of a setup. This gate gives it your address and your platform wallet, and then finds out, by
trying, whether such a program can be deployed at all.

The trying found something. The pinned validator refused the program: it lets only programs of the newest
format be deployed, and the engine's program, like the pool's own released program, was of the oldest. That
is a rule Solana is bringing to every network (SIMD-0500); whether mainnet has it yet, you can read (section
8). The program could not simply be built in the newest format either: the pool's published crate spr-hasher
0.8.0 does not build in it, because it calls one function it does not define. This gate adds that function to
a copy of the crate. With it the program builds in the newest format, the loader takes it, and everything the
launchpad gate runs passes on it.

So the gate builds three programs, each from the one before, and says of each what it knows:
  - the program of your run with the keys of your setup (V63B's): it differs from the program of the run in
    the bytes of the keys, and in no other;
  - the same with your address, your ring's element and your platform's owner hash, in the same older format:
    the gate accounts for every byte of it;
  - that same folder in the newest format: YOUR PROGRAM. Of this file the gate knows what it reads in it
    (its kind, the two keys, your three constants, no test constant), and what it does: the rehearsal of the
    deployment and every ledger of this gate ran on it.

A run that passes with keys begun from the public phase-1 file leaves that program file and a file DEPLOY.txt,
which says what you would run. A REHEARSAL (a phase-1 file that is not public) leaves neither: a program with
your address in it and test keys must not lie around. The gate takes it out of its own folder, takes the
genesis files of the five ledgers it stood on with it, and takes the copies its builds left out of the build
cache of the workspace. A gate that stops on its way does the same.

2. WHAT WAS ADDED

Beside the gate: the tool ghost-values.sh. It reads two key files of yours, as solana-keygen writes them: the
key of the address your program is to stand at, and the key of your platform wallet. It writes the values
file: your program's address, your platform wallet's address, and the shielded address of that wallet, made as
this site makes one for a wallet whose key is a file. The step that reads the two keys opens no connection: it
runs the launchpad's own packages on them, as the site does with a wallet. (Where your repository has no
packages installed, the tool fetches them first, as npm ci does, and says so.) The gate reads the values file
and never a key.

In the launchpad (the patch holds all of V63B's and takes its place; 46 files are new, 3 are changed):
  - shared/src/ghost-engine/ring.ts: the three constants of a program, the one instruction with which a
    program registers its ring, a wallet sending it, and what a ledger says of a program and its ring.
  - ops/ghost-engine.ts and three lines in package.json: npm run engine:constants, engine:ring,
    engine:register. The first needs no network. The other two read mainnet, and the third can send one
    transaction when you add the word yes. Neither was run against mainnet by this gate.
  - tests/ghost-engine-ring.test.ts (on paper, 12 tests) and tests/ghost-engine-deploy.test.ts (on a ledger,
    5 tests); tests/ghost-engine-ring.ts, through which every test with the service takes the program of its
    ledger and the platform it was built for.
  - docs/GHOST_ENGINE.md: a section "A program of your own".

In the gate:
  - one argument more, the values file, before the name;
  - the Solana tools of the pinned release, which stand beside the validator of your run: they deploy on a
    ledger of this gate, and the builder among them builds the newest format;
  - three builds of the program in the place of one, and two readings of program files that V63B did not have;
  - a ledger of its own for the rehearsal of the deployment, and on it what you would do after one;
  - the service is built for your ring: one line of its source is changed;
  - the four ledgers with the service run on your program, at your address.

Mended from V63B: the address the phase-1 file is fetched from (the one V63B named is dead); a file that does
not begin with the four letters ptau is refused at once, with its size; and the gate's line "it was told to
end" now reaches the screen whatever step it is told in.

3. WHAT THE RUN SHOWS

Each point is a line the gate prints, or several.

  a. The values file is what the tool wrote: its check line is the digest of its four lines; the address of
     the program is one a key can have, and none of the programs this gate knows; the shielded address of the
     platform carries the address of the platform wallet.
  b. The launchpad's own code computes what a program for those two values is built with. The same code, in
     the tests on paper, computes the three constants of the program of your run, and they are the ones in
     that program's source.
  c. On paper, 153 tests against your run of V62A, none skipped: the 141 of V63B and the 12 of the ring. Among
     them: the registration this repository builds is the instruction your run sent, and for a program of
     another address it differs in the program and in the address of its ring, and in nothing else.
  d. The keys, as in V63B: the keys tool tried on two chains of the small circuit; your keys folder in one
     piece; both chains verified by the circuit tool against the phase-1 file.
  e. The first program: the program of your run with the keys of the setup. The two files differ in the bytes
     of the keys and in no other.
  f. The source of your program is the source of your run's program, which its seal covers, with these lines
     changed and no other: 94 (your address), 100 (the element of your ring), 104 (the owner hash of your
     platform), 409 (the program is held to keys of a setup), and words: 1, 83, 84, 102, 103, and the two lines
     87 and 88 of the guard that kept a test from being built, which are words now. (In a REHEARSAL lines 1
     and 87 stay and line 88 says that the build is a rehearsal: the guard is kept.) No change adds or takes
     away a line: where a line stands in the source is written into the program's data. The verifier crate
     differs in the three lines that say what its keys are, and in the two keys.
  g. The pool's crate spr-hasher 0.8.0 is taken from the file your workspace keeps, whose digest is the one
     the lock file of the program pins. One function is added to a copy: 32 lines, the hash by which the
     Solana SDK numbers a syscall. The candidate has the difference in evidence/spr-hasher.diff.
  h. The second program: your program in the older format, built with that copy. The gate reads the file
     whole against the first program and accounts for every byte: the data is the same, byte for byte; the
     code is the same instruction for instruction but for one place, where the program holds the address it
     was called under against its own -- the test address is loaded once there, yours in four parts, and each
     part is held against the same eight bytes, with the same jump away; every call and jump that reaches
     across that place lands where it did; every address the code loads and every pointer of the data is the
     same address, as much further back as the code grew; the ring's element and the platform's hash are
     loaded where the test ones were; and the tables, the header and the segments say the same of everything.
     That the file passes this reading also shows that the copy of the crate changes nothing in this format.
  i. The third program: the same folder in the newest format. The gate reads its kind, finds the two keys of
     the setup once each in its data and neither seeded key, and finds your address in the value fields of its
     code once, the ring's element and the platform's hash in as many places as the second program loads
     them, and no part of a test constant. This reading does not account for every byte, as the one of the
     second program does: what the code of this file does is shown by the ledgers that run it.
  j. The deployment, rehearsed. The Solana tool of the pinned release deploys the third program through the
     loader of a validator that takes the newest format only, with a throwaway key, at an address the program
     was not built for. The gate reads from the validator: the file is there byte for byte; the wallet that
     deployed it, and nobody else, may replace it; and what it cost, to the lamport: what the two accounts must
     hold, and the fees of every transaction. At that address the program refuses to register a ring (its
     error 7400). At its own address it registers its ring, sent by a wallet that has nothing to do with it;
     the registration names no key, so nobody can pause the ring or hand it over; the ring waits, and the pool
     refuses a deposit into it (its error 7059); the wallet that governs the pool of that ledger activates it,
     and the same deposit goes through. Then, with the same tool, what you would do after a deployment: the
     program is read back out of the loader into a file, which is the program file byte for byte; and the
     wallet that deployed it gives up the right to replace it. The gate reads that transaction, and the
     validator then says that nobody may replace the program. Last, the second program is offered to the same
     loader: refused, and the buffer the tool wrote it into still holds its lamports.
  k. On your program, at your address, with a service built for your ring and proving under the keys of the
     setup: the launchpad and the service together (6 tests); every flow of V62B (19 tests), the two ways out
     of your ring refused; a market that completes its curve (6 tests), with the numbers the gate works out
     itself; and a launch whose opening was proved under the seeded keys, refused with 7435 (2 tests).
  l. The launchpad's whole suite passes with the new files in place, its web build has the page, and the
     patch applies to a fresh copy of your repository.

4. WHAT THE PROGRAM FILE IS, AND WHAT IT IS NOT

It is: the source of the program your run of V62A sealed, with the lines of point 3f changed; the two keys of
your setup; the pool's crates as the lock file of your run pins them, one of them with one function added; all
of it built in the newest format by the builder of the pinned release. It answers at one address only, yours.
Its platform is one address only, the one in your values file: no creator can name another.

It is not reviewed. Nobody but its writer has read the program, the relations, the service, or this code.

It is not the file the engine's own gates ran. Those gates (the last is V62A) ran the program in the older
format, with the checker, the changed copies, the refunds and the reconciliation. In the newest format, what
has run is what this gate runs. The older format and the newest are two compilations of one source.

Its keys are what your setup is worth (V63B, section 4). A key with one part can be forged under by whoever
added that part, if they kept their random numbers. Whoever can forge under the keys can take everything a
market of this program holds.

Whoever may replace it can take everything too. A deployed program can be replaced by the wallet that
deployed it, with any other program, until that right is given up or put under several keys. The program at
your address is your ring: a replacement has every right over every note in it.

Rings governance can switch a ring off. Notes in a ring that was switched off cannot be moved.

And it holds for its circuits and its keys as they are: when a part is added to your keys, the keys change,
and this gate has to run again. The program it then builds is another file.

5. WHAT THE RUN DOES NOT SHOW

  - Anything on mainnet. The gate ran validators on this machine. It does not know what mainnet has switched
    on, nor what a transaction costs there beyond what the accounts must hold.
  - The commands of DEPLOY.txt against a real network. The rehearsal ran the deployment, the reading back and
    the giving up of the right to replace against a validator of this machine. It did not run the two
    commands of the launchpad that read mainnet (engine:ring, engine:register): the instruction they send is
    built by code the tests cover, and the commands themselves ran against nothing. And it did not use the
    options of the Solana tool for a busy network.
  - That you hold the key of the platform wallet. The gate reads an address. The tool that wrote the values
    file read the key file you gave it.
  - The engine gate's own suite on the newest format (section 4).
  - The platform's fees paid out, or a note of the platform spent with the key of the platform wallet. The
    fees are owed to the address in the program; no test here holds that key.
  - A setup with more than one person, a busy or a public network, a node that lies, a fork, load, backups,
    or any privacy against whoever holds the service's master secret or against the node the service asks.
  - The pool's prover for a ring on mainnet. Your prover made the proofs of this run; who proves for a custom
    ring on mainnet is a question to Helius.

6. WHAT IS NOT BUILT

  - An engine gate on a build in the newest format.
  - The service against mainnet: its node, the pool's indexer for the history of the pool, restarts, a watch
    on its wallet, its master secret kept as a secret.
  - The page of the launchpad switched to your program; a list of the engine's markets; a browser test.
  - A command that reads and spends the notes of the platform wallet from its key file.
  - The two things only others can do: an independent review, and further parts to your keys by other people.

7. WHAT IS YOURS TO DECIDE

New with this gate:
  1. Who may replace the program once it is deployed. For money that is yours, the wallet that deploys it is
     enough, and it lets a mistake be mended. Before anybody else's money is in a market: that right given up
     for good, as the rehearsal does it (point 3j; solana program set-upgrade-authority ... --final), or put
     under several keys. Giving it up cannot be taken back, and nothing can be mended after it.
     A program of an older format cannot be made final on a network that takes the newest format only: its
     loader refuses (section 9). One of the newest format can, as the rehearsal shows.
  2. Whether to deploy before anybody else has read the program. Nothing here says that you should.
  3. Where the key file of the platform wallet lives, and its second copy.
Still open from V63B: who adds a second part to the keys before anybody else's money is in a market; whether
the page shows 420 or 419 right after a curve completes; whether the keys folder is published. And everything
that was open before it.

8. WHAT YOU WOULD DO ON MAINNET

A run that passed with the public phase-1 file writes DEPLOY.txt into the candidate: your address, the path
and the digest of the file, what the rehearsal did and what it cost, and every command with your values in
it. The Solana tool is the one of the pinned release, which the rehearsal used; DEPLOY.txt says where it is.
In order:
  0. sha256sum of the file: it is the one the gate built.
  1. solana feature status, for two switches of mainnet:
       5cC3foj77CWun58pC51ebHFUWavHWKarWyR5UUik7dnC   has to say active: mainnet takes the newest format;
       B8JJXCy5amZyWG9r7EnUYLwzXSXTxG7GZ1qZ1qggo83g   says whether mainnet still takes the older formats.
     Your program does not depend on the second.
  2. solana program deploy, with your RPC, the wallet that pays, and the key file of your program's address.
     The wallet needs what the rehearsal cost, and more if you put a price on the transactions. It becomes
     the one who may replace the program (decision 1).
  3. solana program show, solana program dump, and cmp against the file: what stands there is the file.
  4. npm run engine:register <your program> yes: one transaction, which anybody may send. Then npm run doctor
     lists your program among the custom rings: registered, not activated.
  5. Ask Rings governance to activate the ring. Until then the pool refuses everything in it.
  6. When you have decided who may replace the program (decision 1): solana program set-upgrade-authority
     <your program> --final gives that right up for good.
Steps 2, 3 and 6 the rehearsal ran, against a validator of this machine. Steps 1 and 4 it did not run, and
nothing was run against mainnet. What comes after the activation is in section 6: it is not built.

9. HOW THIS GATE WAS CHECKED WHERE IT WAS WRITTEN

Where this gate was written, four things are not as on your machine.
  - There is no prover of the pool. A stand-in took its place, and the pool program there takes the hash of a
    statement for its proof, as for every launchpad gate before this one. The proofs of your own two
    relations are real there: the program verified each, and refused the seeded one.
  - There is no public phase-1 file. The file there was made on that machine, in the form and the size of
    the public file. So every key that machine made is a test key, and the values file there named two
    throwaway keys of that machine.
  - The Rust toolchain that builds the service: 1.97.0 there, the pinned 1.98.1 on your machine, as for
    every gate before this one.
  - The builder. There the builder on the path is the one of the pinned release (cargo-build-sbf 4.4.0),
    which builds the newest format unless it is told otherwise, so the copy of the gate that ran there tells
    it to build the older format where the gate builds the first two programs. On your machine the builder
    on your path built the older format for every engine gate, and this gate leaves that to it. The third
    program is built by the builder beside the validator of your run, told to build the newest format: that
    build has never run on your machine. If it fails there, or if the two builders of your machine do not
    load the constants in the same number of places, the gate stops and says so; it does not go on.

  - The file you run passed there five times, in five kinds of shell: a terminal, the agent's own shell,
    colours forced, a CI variable, and no terminal. What it printed is the same line for line, but for names,
    digests and numbers that differ from run to run. In those five the gate did not know the phase-1 file: a
    rehearsal, with a keys folder that was there, and no program file left.
  - It passed once more where it began a keys folder under a name ("keys made by one person"). And once more,
    with Node 24 and npm 11 as on your machine, after a second part was added by hand with the tool from the
    folder, as another person would add one, and `grew` had found nothing taken out ("keys of a setup made in
    parts"). For these two, the copy of the gate that ran there carried the digest of that machine's file in
    the place of the public file's: the road is the one you take, the file is not. Both left the program
    file and DEPLOY.txt.
  - It had to stop 37 times, and did, each time saying why. At its arguments: one too few; no phase-1 file;
    a phase-1 file that is the error page of a dead address; a keys folder that is there, with a name; one
    that is not there, without a name; a name the tool would refuse; a keys folder inside the repository; a
    folder that is no keys folder; nowhere to make one. At the values file: none; another address in it and
    its check line as it was; cut short; the test program named; the pool's program named; an address no key
    can have; a shielded address that is not the one of its platform wallet; one address for the program and
    the platform wallet; a test wallet of the run named as the program. At what it needs: no prover; no
    cargo-build-sbf on the path; the candidate of V58A in the place of V62A's; the validator of the run with
    no Solana tools beside it; a repository that holds the patch of V63B; a new file with one character
    changed. At a keys folder that is there: a record gone; begun for another circuit; begun from another
    phase-1 file; a proof of a part changed, which the circuit tool refuses. At its own parts, in copies
    with a fault put in: a keys tool that takes a broken chain; a sixth line of the program of the run
    changed; the file of the pool's crate looked for where there is none; one more line of your program
    changed than the gate says; your program changed after the gate held its source against the run's and
    before it is built, which the reading of the second program finds; another wallet named as the one that
    deployed, where the gate stops in the middle of the rehearsal; a wrong ring element in your program,
    which both readings of the files pass and a ledger finds; the seeded keys left in the
    relations the service proves in; and the right to replace the program not given up in the rehearsal.
    After each of the 37: no validator, service or tool was left running; the candidate held no program
    file for the address of the values file, no genesis file of a ledger that program stood on, no throwaway
    key and no DEPLOY.txt; and the build cache held no copy of a program.
  - Once it was told to end, as Ctrl-C does, while it began a keys folder: nothing was left where the folder
    was to be, and no validator, service or circuit tool was left running.
  - The gate's own looks were given what a passed run left, with one thing changed: 177 changed records for
    the ledger of the curve, 29 for the ledger of the keys, 49 for the rehearsal of the deployment, and 67
    changed files for the keys and the two program files. Each stopped, with words of its own. The reading
    of the second program was given 4729 changed copies of the two files it reads, among them every byte of
    the header, of the tables and of the place where the address is held, and bytes drawn from every other
    part: it refused each. The reading of the third program was given 393 copies changed where it reads (the
    kind, the keys, every part of a constant in the code, a part of a test constant put in): it refused
    each. A copy with another value in the code, where no part of a constant stands, it does not refuse:
    that reading does not account for every byte (point 3i).
  - Tried once there, and not by the gate: a program of the older format on a validator that takes the
    newest format only, with a wallet that may replace it. The loader did not let that right be given up
    (invalid account data for instruction); it did let it be handed to another wallet.
  - Not run again: the 174 mutants of the launchpad's client code that V61B ran, because no line of that code
    is changed; and the stops of V62B that need an engine candidate that was tampered with.
  - Not possible there: the public phase-1 file itself, and anything against mainnet. On your machine the
    gate holds the file you give to the digest the snarkjs project publishes for it. If that digest were
    wrong in this gate, the gate would call the public file a rehearsal; it could not call another file
    public.
