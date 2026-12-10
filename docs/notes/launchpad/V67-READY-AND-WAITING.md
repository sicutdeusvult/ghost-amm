GHOST V67 -- YOUR LAUNCHPAD, READY AND WAITING

Local test only. The gate deployed nothing, and it read no key of yours. It set nothing on your site.

1. IN SHORT

This gate does everything V66 did, in the same way, and builds the same program: from your keys folder as it
is today, the file V66 built, byte for byte. THE-ENGINE-ALONE.md, MARKETS-AND-PAGE.md and YOUR-PROGRAM.md,
beside this file, are the notes of V66, V65 and V64, word for word. Section 9 here says where they read
differently now.

Then it does what you asked for on the evening of 5 December: a launchpad that is set up before the ring of
your program is activated, and only waits for it.

  - Your site reads from the ledger where the engine stands: whether your program is at its address, and
    whether somebody may still replace it; whether the program has registered its ring; and whether the ring
    is activated. It reads that from its own node, without the service.
  - Every page of the engine says it, in one sentence that is made of that answer.
  - A launch form is closed until a launch can be sent, says why, and opens by itself. Nothing has to be done
    on your server when the ring is activated: a page somebody is looking at opens its form within a minute.

Three things you should know before you put it on your site.

The pages no longer say that the engine is not deployed and that no real funds can use it. Once you deploy,
that sentence would be false, so it is gone. What every page of the engine now says in every case is that the
engine has not been audited, and for a deployed program who may replace it: nobody, or whoever holds that
right, who "can replace it with any other, and with that take what its markets hold". For your program that is
the wallet you deploy with, until you decide otherwise. It is said in the open because it is so.

Beside each launch form stands one sentence more: that the keys the engine's proofs are checked against were
made by one person alone, who is trusted to have kept nothing of what the making left over. That is so for
your keys folder today (one part, yours). It is said in the open because whoever launches or buys depends on
it. Section 7 says what becomes of the sentence when a part is added.

A form that is open is not an engine that is safe. The form opens when the ring is active and the service is
connected. That says nothing about a review: nobody but their writer has read the program, the relations, the
service or this code, and the page says so in the words "It has not been audited".

2. WHAT WAS ADDED

In the launchpad (the patch holds all of V66's and takes its place; 68 files are new, 4 are changed):
  - server/src/ghost-engine-standing.ts: the route GET /api/ghost-engine/standing. It reads three accounts
    from your site's own node: the ring's registration, which it takes for one only in an account of the
    pool's (anybody can send lamports to that address, and that is no registration); the account at your
    program's address; and the first 45 bytes of the account that keeps the program's file, which say the slot
    and who may replace the program. It does not read the file. An answer is kept fifteen seconds, one
    question waits for another, and one visitor may ask thirty times a minute. It answers:
    program absent or deployed; for a deployed program, replaceable or not, and the slot it was deployed in or
    last replaced; ring absent, waiting, paused or active. Three lines more in server/src/index.ts mount it.
  - web/src/ghost-engine-standing.ts: what a page reads of that answer, the sentence for each of eight cases,
    and why a launch form is closed. web/src/ghost-engine-stage.ts puts them into a page.
  - web/partials/enginestage.html: the sentence every page of the engine is built with is now the one thing
    that needs no question: "The GHOST engine has not been audited." The page writes over it what it read.
  - web/ghost-launch.html, web/ghost-engine.html, web/ghost-home.html and their scripts: the two launch forms
    are handed to the watch and send nothing while they are closed; the three descriptions no longer say "not
    deployed"; the two pages with a form say how the keys were made.
  - docs/GHOST_ENGINE.md: a section "Where the engine stands, and a launch form that waits", and the order of
    things on a network. It no longer says that no program of the engine is deployed anywhere: a document
    cannot know that, and the pages read it.
  - tests/ghost-engine-standing.test.ts: 20 tests on paper. tests/ghost-engine-stand.ts can leave the ring
    of a ledger registered and waiting, and send the activation when a test asks. The two tests in a browser
    wait for a form to be open before they press it, and the test of the site holds the waiting (3d).
In the gate:
  - the tests on paper are 235: the 215 of V66 and the 20 above;
  - the ledger of the site with the engine alone is one whose ring is registered and left waiting, and the
    gate's look at what the browser left there asks the validator for the ring too (3e);
  - where the Solana tools of the pinned release do not stand beside the validator of your run, the stop now
    says what the whole release is called and how to name its validator to the gate;
  - DEPLOY.txt says what your site does once the ring is registered, and no longer lists the page of the
    launchpad as not built.

3. WHAT THE RUN SHOWS

Everything section 3 of THE-ENGINE-ALONE.md lists, and:

  a. On paper, 235 tests, none skipped. The 20 new ones hold the route against accounts written as the pool
     and the loader write them: no program and no ring; a deployed program with its ring not registered,
     waiting, active, paused; a program nobody may replace; lamports sent to the ring's address, and a
     registration copied into an account of another program, both taken for no registration; an account of
     the pool's there that is no registration, refused; an account that is no program, a program of another
     loader, a program that was closed: no program. That the node is asked three things and of the file only
     the head; that an answer is kept, that one question waits for another, that one visitor may ask only so
     often, that nothing a visitor adds to the address reaches the node, and that what a node said when it
     failed is not passed on. Then the words: each of the eight cases by its name and in its sentence, word
     for word; that every sentence says the engine has not been audited, and that none says "safe", "secure",
     "tested" or "anonymous"; and for each case why a launch form is closed, and that it is open in one case
     only: the ring active and the service connected.
  b. The same tests read the pages as they are written: the sentence they are built with; that no page of
     the engine says "not deployed", "test stage", "no real funds" or "test keys"; that the two launch forms
     are handed to the watch and that the first thing a submitted form does is nothing where it is closed;
     that the sentence and the form's line are written as text; and where the server mounts the route.
  c. The engine's page in the browser, as in V65 and V66, on a ledger whose ring is active: the page says so
     in its sentence, the form is open, and the launch goes through. A validator that is started with a
     program writes down the address of all zeros as the one that may replace it, and slot 0, so on the
     ledgers of this gate the sentence ends "Whoever holds the right to replace its program can replace it
     with any other, and with that take what its markets hold; the program was deployed, or last replaced, in
     slot 0." On mainnet it names the right the same way, and the slot of your deployment.
  d. The site with the engine alone in the browser, on a ledger whose ring is registered and left waiting.
     The front page says in its sentence that the ring waits to be activated. The launch form at /create is
     closed: its button is off and its line says "The engine's ring waits to be activated, and nothing can be
     launched until it is. This form opens by itself when it is." A script of the test submits the form all
     the same: nothing is sent. The page asks again by itself after twenty seconds, finds the ring still
     waiting, and the form stays closed. Then the test sends the activation, the pool's own instruction, as
     the wallet that governs the pool of that ledger. Nothing is pressed and the page is not loaded again:
     the form opens, its line says "The engine's ring is active: a launch can be sent. Three transactions,
     each signed by you alone.", and the sentence of the page says that the ring is active. The run prints
     how many seconds that took. What was typed into the form while it was closed is still there. Then the
     visit goes on as in V66: a wallet, a launch, the market, a purchase, the list, the closed pages.
  e. The gate then asks the validator itself, and prints what it found: the oldest transaction that names the
     ring of your program is its registration, the second its activation, an instruction of the pool's signed
     by another wallet than the one that registered and than the wallet of the tab; at least 25 slots lie
     between the two (the page asks again after 50); the first transaction of the launch is of a later slot
     than the activation; and the ring's account reads as activated and not paused.

4. WHAT YOUR SITE SAYS AND DOES, CASE BY CASE

The sentence of a page, and the line of a launch form. Every sentence ends with "It has not been audited."
and, for a deployed program, with who may replace it.

  the site was not told the program, or has no node   "This site is not connected to the GHOST engine."
                                                      form closed: "... is not connected to this site ..."
  the node did not answer, or was asked too often     "Where the GHOST engine stands on the ledger could not be
                                                      read just now." form closed; the page asks again
  no program at the address                           "The engine's program is not on the ledger this site
                                                      reads, so nothing can be launched yet." form closed
  program there, ring not registered                  "... Its ring is not registered with the shielded pool
                                                      ..." form closed
  ring registered, not activated                      "... The ring waits to be activated by whoever governs
                                                      the pool: until then the pool refuses everything in it
                                                      ..." form closed: "... waits to be activated ..."
  ring paused                                         "... Its ring is paused ..." form closed
  ring active, service not connected to the site      "... its ring is active: tokens can be launched and
                                                      traded." form closed: "... the service that opens its
                                                      markets is not connected to this site ..."
  ring active, service connected                      the same sentence; the form is open

A closed form asks again every twenty seconds while somebody is looking at the page, and at once when the
page is looked at again after it was hidden. An open form asks no more: what a launch runs into, it says.
"Connected" means that your site was told the service's door and the two shielded addresses. The page does
not ask whether the service is up at that moment: a launch whose opening the service does not answer says so
at its fourth step, and the token and the market of the first three are then there and not open.

A program that was closed leaves its ring's registration behind. The site then says that there is no program,
whatever the registration says.

5. HOW TO PUT IT ON YOUR SITE, IN ORDER

Nothing in this section was run by the gate. Your RPC address carries your API key, and a key file is a key:
paste neither anywhere, and show their contents to nobody. <PROGRAM> is the address of your program.

  a. The program. DEPLOY.txt, steps 0 to 3 (it is written only where the gate passed with keys begun from the
     public phase-1 file). After any step of this section, step c shows how things stand.
  b. The patch, into your project. ghost-engine-v67.patch holds all of V66's and takes its place.
       into a project without a patch of the engine:
         cd <project> && patch -p1 < <this folder>/ghost-engine-v67.patch
       into a project that holds the patch of V66: take that out first, with the same file it was put in with:
         cd <project> && patch -R -p1 < <folder of V66>/ghost-engine-v66.patch
         cd <project> && patch -p1 < <this folder>/ghost-engine-v67.patch
     The patch adds no package. Then, in the project: npm run typecheck, and npm test.
     The folder you give a gate as your repository has to stay as it was: a gate adds its files and does not
     overwrite, and stops where one is there already.
  c. How things stand on mainnet, read only, in your project with its settings:
         npm run engine:ring <PROGRAM> <the program file>
     It says whether the program is deployed and is that file, who may replace it, whether the ring is
     registered and activated, and in its last line how a new ring starts on mainnet: "is active from the
     moment it registers" or "waits until Rings governance activates it". The writer of this gate does not
     know which of the two it is today. The command reads it.
  d. The registration: one transaction, which anybody may send and which gives the sender nothing.
         npm run engine:register <PROGRAM>
     is a dry run. With the word yes after it, it sends, and DEPLOYER_KEY pays: the account of the
     registration, about 0.0014 SOL, and the fee. In bash, this sets the key for that one command and shows
     it nowhere (your docs/MAINNET_RUNBOOK.md has the form for PowerShell):
         DEPLOYER_KEY="$(cat <key file of the wallet that pays>)" npm run engine:register <PROGRAM> yes
  e. Your site is told the program: GHOST_ENGINE_PROGRAM=<PROGRAM> among the settings of your server. From
     then on the route answers, and the engine's pages say where the engine stands.
     With GHOST_ENGINE_ONLY=YES for the build and for the server, the front page and /create are the engine's
     (THE-ENGINE-ALONE.md, sections 4 and 8, first). KNOW WHAT THAT MEANS BEFORE THE RING IS ACTIVE AND THE
     SERVICE RUNS: the form that launched on a Meteora curve is gone, and the engine's form is closed. From
     that moment until both are done, nothing can be launched on your site at all. It says why.
  f. Rings governance activates the ring, if step c says that rings wait for it. Ask in the same message
     whether a prover exists that makes the pool's proofs for a ring of its own on mainnet: the service
     cannot fill an order without one.
  g. The service runs beside your server, and your site is told its door and the two shielded addresses:
     GHOST_ENGINE_URL (http://127.0.0.1:<port>), GHOST_ENGINE_SERVICE_ADDRESS (the service prints it when it
     starts) and GHOST_ENGINE_PLATFORM_ADDRESS (the platform line of your values file). THE SERVICE HAS NOT
     RUN AGAINST MAINNET, AND IS NOT READY TO: section 6.
  h. When f and g are done, the launch form of every open page opens by itself.

6. WHAT THE RUN DOES NOT SHOW, AND WHAT IS NOT BUILT

Not shown, beyond what section 6 of THE-ENGINE-ALONE.md and of MARKETS-AND-PAGE.md list:
  - Anything on a real network. The route was asked against validators of this machine and against accounts
    written by a test. It asks a node for getAccountInfo, with a slice for the file's account, as every node
    answers it; it was not run against your RPC.
  - The commands of 5c and 5d against mainnet. No gate ran them there.
  - A paused ring, a program that was closed, and a program nobody may replace, on a ledger: those three
    cases are held on paper, against written accounts.
  - The sentence on the keys. It is a sentence in two pages. Nothing in the site can read how keys were
    made, and the gate does not hold the sentence against your keys folder: where that folder has more than
    one part, the gate says at its end that the sentence is to be changed.
  - Whether the service is up. See section 4.
  - The page in another browser than the one found here, and a wallet extension.

Not built:
  - The service against mainnet. It has run beside a local validator only. Its node client speaks plain
    HTTP, and a node of mainnet is reached over HTTPS with a key; it has not read the pool's indexer of a
    real network; it has not been stopped and started again in the middle of work, on purpose, by a test;
    nothing watches its wallet. And it has to run on the machine your server runs on, since its door is asked
    at 127.0.0.1: your render.yaml puts the server on Render, as one web service. Where the service will run
    is the first thing to decide for it.
  - A prover that makes the pool's proofs for a ring of its own on mainnet. That is the pool's maker's.
  - Selling and taking out from the page, and the rest of what section 7 of THE-ENGINE-ALONE.md lists.
  - An independent review, and keys with more than one part. Both OPEN.

7. WHAT IS YOURS TO DECIDE

  1. When to set GHOST_ENGINE_ONLY=YES. Before the ring is active and the service runs, it leaves your site
     with no way to launch a token (5e). After, it switches the launch form over at once. Both are possible.
  2. Who may replace the program. Your page will say who can, and what that means. As long as a part may
     still be added to your keys, every part makes another program, and a program nobody may replace cannot
     become it. Later the right can be given up or put under several keys; YOUR-PROGRAM.md, section 7.
  3. The sentence on the keys, when a part is added. It stands once in web/ghost-launch.html and once in
     web/ghost-engine.html, after "can read every order.", and tests/ghost-engine-standing.test.ts holds its
     words. With more parts it has to say what is so then: how many people, and that all of them together
     could make a false proof, and no fewer.
  4. The words. Every sentence a page says is in web/src/ghost-engine-standing.ts, with a test that holds it
     word for word. Say which should read otherwise. Two are not to be softened: that the engine has not been
     audited, as long as it has not been, and who may replace the program, as long as somebody may.
  5. What section 8 of THE-ENGINE-ALONE.md left with you, as far as it is still open: the upkeep of the
     hidden tokens, the native pages, the dissolve between pages, the page of the docs.

8. HOW THIS GATE WAS CHECKED WHERE IT WAS WRITTEN

What V67 adds to V66 is the launchpad's new files, one word more for the gate's look at what a browser left,
and other words in a few places. The rest of the gate is V66's, line for line but for the name, and V66's own
check ran it. So the check of this file is not V66's whole check again. It was made in a sandbox: 2
processors, Rust 1.97.0 in place of 1.98.1, a stand-in in the place of the pool's prover and of the pool's
program, Chrome for Testing 153, Node 22, and for one run Node 24 and npm 11. On the file as you have it:

  a. Three whole runs: a rehearsal as in a terminal; a rehearsal with GHOST_ENGINE_NO_BROWSER=1; and the
     public road, in a copy of the gate that takes the sandbox's test file for the public phase-1 file, under
     Node 24, on a copy of the keys folder with one part that the check of V65 began. All three passed. On
     the public road the program was the file V65 and V66 built from that folder, byte for byte. The first
     and the third printed how long the launch form took to open, and what the validator held of the ring.
  b. The gate's two looks at what a browser left were given changed records against ledgers that were up,
     as in V66's check, and refused every one. The look at the transactions was then given the word waited on
     the ledger of the engine's page, whose ring was brought up at once: it refused, and said that the ring
     did not wait. Given another word in that place, it refused the word. On the ledger of the site, with the
     word, it passed.
  c. Stops. Two of V66's were run again: a validator with no Solana tools beside it, whose words are new,
     and a repository that already holds the patch of the gate before. Then three faults of this gate, each
     in a copy of the file. The route says of a ring that waits that it is active: the tests on paper stop
     the gate. The launch form sends while it is closed: the tests on paper stop it. The page asks where the
     service is at the wrong time, so that the form never opens: no test on paper reads that line, and the
     test in the browser stops the gate where it waits for the form to open. After each of the five, nothing
     was left running, and no candidate held a program file for the address of the values file.
  d. The new code was changed in 63 ways, one at a time, and each was taken through the tests on paper: 62
     were noticed. The one that was not is the third fault above, which only the browser can notice.

Not run again: V66's other stops, and the gate told to end while a browser presses. And never in the sandbox:
the pool's real prover, your Chrome, your keys folder, your machine. Your run is the first with those.

9. WHERE THE EARLIER NOTES READ DIFFERENTLY NOW

  - THE-ENGINE-ALONE.md, section 1, and section 5 where it says that the setting does not make the engine
    live: "its launch form says so" where no engine is connected, and the sentence "This engine has passed its
    tests on a local validator with test keys. It is not deployed, it has not been audited, and no real funds
    can use it." Here: the form is closed and says why, in each case of section 4, and the sentence is made
    of what the ledger says.
  - THE-ENGINE-ALONE.md, section 2: "64 files are new", "nine lines more in server/src/index.ts", "the tests
    on paper are 215". Here: 68, twelve, 235. Its section 8, point 7 ("What the pages say of the engine's
    stage"): done here, as far as a ledger can say it.
  - THE-ENGINE-ALONE.md, section 3: the visit of the site in the browser. Here the launch form is closed
    first, and opens by itself (3d).
  - MARKETS-AND-PAGE.md: the launch form of the engine's page. Here it is closed until the page has read
    that the ring is active, which on the ledger of that test it is.
  - YOUR-PROGRAM.md: "the Solana tools of the pinned release, which stand beside the validator of your run".
    On your machine they do not: the validator of your run stands alone in its folder. Put
    GHOST_TEST_VALIDATOR=<the whole release>/bin/solana-test-validator in front of the command, as for V66.
    And its section 6, "The page of the launchpad switched to your program": built by now, in V66 and here.
