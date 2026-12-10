GHOST V66 -- YOUR LAUNCHPAD WITH THE GHOST ENGINE AS ITS ONE WAY TO LAUNCH A TOKEN, BEHIND ONE SETTING

Local test only. The gate deployed nothing, and it read no key of yours. The setting it adds is off unless you
set it, and nothing here set it on your site.

1. IN SHORT

This gate does everything V65 did, in the same way, and builds the same program. MARKETS-AND-PAGE.md, beside
this file, is the notes of V65, word for word, and YOUR-PROGRAM.md the notes of V64. Section 10 here says where
those two read differently now.

Then it does what you asked for on 5 December: the launch form of this site as the engine's and no other, the
launch on a Meteora curve and the native launch taken out, and of the tokens launched before, only $PRV left.
It is one setting on your server, GHOST_ENGINE_ONLY=YES:

  - the front page is the engine's markets, and /create is the engine's launch form;
  - the form that launched on a Meteora curve, the form that launched a native market and the list of the
    native markets are no longer served, and what the Meteora form asked of your server is refused;
  - of the tokens launched here on Meteora curves, only the kept ones are shown anywhere on the site: $PRV
    (GKg5RfhuCVprXSyESwpNznuzrWD5mCmjeg1eb1LejyZP), unless you name others. The tokens of the native markets
    are in no list any more;
  - a build made with the setting has the engine's facts in the foot of every page.

Four things you should know before you set it. They are why this is a setting and not a change that is
simply made.

It hides, and it does not delete. A token cannot be taken off the ledger, and nothing is taken out of your
database. A token that is no longer shown is a row your server no longer reads out to visitors.

It does not stop what your server does for the tokens that are hidden. For a token with fee modules, only
your server's wallets can claim the creator's fees: your keeper claims them and pays them out. Your keeper
leaves alone every token your database does not hand it. A setting that took the hidden tokens from the
keeper would have stopped paying their creators, silently. This one does not: the keeper and the indexer are
handed every token as before, and visitors are shown the kept ones. Whether to stop that upkeep is yours to
decide (section 8), and it is not a small decision.

It leaves a native market's own page, and the page of its fees, where they are. The native launch goes, as
you asked, and so does the list of the native markets. But /native-token is where a token of a native market
is sold, and /native-fees is where its creator, and you, claim its fees. A token of a Meteora curve can be
sold through other doors than your site. The writer of this gate knows of no other door to a native market;
you would know. So those two pages, the page of the native program's state and the read-only route they ask
are served as before. The foot of a build for the engine alone no longer leads to them; the wallet page still
does, for whoever holds something there. If nothing of anybody's is left in a native market, closing them too
is small, and yours to ask for (section 8).

It does not make the engine live. With the setting on and no engine connected, this site launches nothing,
and its launch form says so. The engine is live when your program is deployed, its ring is registered and
switched on by the governance of the pool, and its service runs against mainnet with a prover: none of that is
in this gate, and YOUR-PROGRAM.md says what is yours to do for it.

2. WHAT WAS ADDED

In the launchpad (the patch holds all of V65's and takes its place; 64 files are new, 4 are changed):
  - server/src/ghost-engine-only.ts: the two settings as they are read; the database as the site shows it; what
    stands in front of the API; what stands in front of the pages. And nine lines more in
    server/src/index.ts, in four places, that put them there.
  - web/ghost-home.html with web/src/pages/ghost-home.ts: the front page. The tokens that are still shown,
    the engine's markets as the ledger lists them, and a button to the launch form.
  - web/ghost-launch.html with web/src/pages/ghost-launch.ts: the launch form on a page of its own, which
    leads to the market a launch opened.
  - web/src/pages/ghost-engine.ts shows the market its address names (/ghost-engine?mint=): the page of a
    market, to which the front page's rows and the launch form lead.
  - web/src/ghost-engine-only.ts: what the two pages ask this site, and what they take from its answers.
  - web/partials/enginestage.html: the one sentence that says what stage the engine is in, in one place. The
    three pages of the engine carry it.
  - web/src/ghost-engine-footer.ts, and five lines more in web/vite.config.ts, in three places: a build made
    with GHOST_ENGINE_ONLY=YES has the engine's foot on every page. It is made from your site's own foot, so
    the release stamp and the rest stay yours; if your foot is no longer written as it knows it, the build
    fails and says so.
  - four lines in web/src/pages/token.ts, in two places: the page of a token that is not kept says that this
    site shows no page for it. Before, it would have said that no such token was launched here, which is not
    true of a token that was.
  - tests/ghost-engine-only.test.ts (on paper, 40 tests) and tests/ghost-engine-only-page.test.ts (in a
    browser, on a ledger, 10 tests). tests/ghost-engine-browser.ts has two things more: the way through your
    site's notice, which both tests in a browser now share, and a wait for the tab to stand at another page.
  - docs/GHOST_ENGINE.md: a section "The engine as this site's one way to launch".
Of the 54 files V65 added, 46 are V65's byte for byte. Eight are changed: the engine's page, its script and
its style sheet (two rules more); the test of the page and the helper that drives the browser (the way
through the notice moved from the one to the other); the docs; tests/ghost-engine-markets.test.ts, where
four lines are written in a way the type checker takes, and do what they did; and one line of
web/src/ghost-engine-markets.ts, with the three tests that read its words. An empty list now says as of which
slot it is empty: "The engine has no market yet. As of slot 70." Your site keeps an answer of the list for
ten seconds, so a page opened right after the first launch can still be handed the empty list; beside a
market that is shown, the words without a slot read as a contradiction. A list with rows always said its slot.
The lines this gate adds to files of your repository are 29 in all, in eleven places of four files: the 11 of
V65, and 18 more.

In the gate:
  - the tests on paper are 215: the 175 of V65 and the 40 of the setting;
  - after the engine's page is pressed, the gate looks at the foot of every page of the build it was pressed
    on: none carries the mark of a build for the engine alone. Then it builds the site again with
    GHOST_ENGINE_ONLY=YES and looks at every page of that build: each has the engine's foot;
  - that build is pressed in the browser on a ledger of its own, behind what the server puts in front of its
    pages and its API with the setting on, and the gate asks the validator for what the browser left;
  - three pictures are kept in the candidate: evidence/the-front-page.png, evidence/the-launch-form.png and
    evidence/the-market.png.

3. WHAT THE RUN SHOWS

Everything the run of V65 showed (MARKETS-AND-PAGE.md, section 3, with the numbers of section 10 here). And:

  a. On paper, 215 tests against your run of V62A, none skipped. The 40 of the setting:
     the two settings are read as this file says, and each wrong value is refused with its reason;
     what the site shows of a database with six tokens is, for every order of the list, every search, every
     pair and every page, 1920 questions in all, what a second database answers that holds the kept tokens
     and no other; the totals are that second database's, to the lamport; a kept token is named to a wallet
     and to its creator, and no other token to anybody; and one token by its mint, every token there is, and
     every write are the database's own, which is what your indexer and your keeper work from;
     what stands in front of the API, asked over HTTP: the two requests of the Meteora form answer 410, a
     token that is not kept has no answer of its own, and everything else gets through, what the pages of
     the native markets read among it;
     what stands in front of the pages, asked over HTTP: the front page and /create under every address they
     have, the two closed pages, the three pages of the native markets that are left, a build without the
     two new pages (503, and a line in the log), and a build made without the setting (a line in the log);
     the foot: it is your foot with three things changed, and taking the three back gives your foot to the
     letter; it is not made from a foot that is written otherwise;
     and what the two pages ask and take.
  b. The build your site has today carries no mark of a build for the engine alone on any page. The build
     with GHOST_ENGINE_ONLY=YES has the engine's foot on every page: the gate says on how many.
  c. The site with the engine alone, in the browser, on a ledger of its own (10 tests). The front page is
     the engine's markets: it says that the engine has no market yet, shows the platform token in a row that
     leads to the page the token had, and its foot names the engine and leads to no page of the native
     markets. Its button leads to
     /create, which is the engine's launch form: four fields, none of the Meteora form's, and without a
     wallet it says that one is needed. A wallet is made by the wallet page's own form, and a test wallet of
     the run sends it 5 SOL. The form launches a token with a fee of 2%: three transactions the wallet signs,
     the market is open, and the form leads to the market. The page of the market shows the market its
     address names, at 30 SOL; one SOL is estimated and ordered there, the service fills the order, and the
     page finds what the market paid: the tokens of the estimate, to the unit. The front page then lists the
     market, and its row leads back to it. The two closed pages lead to the front page. A native market's
     own page, the page of its fees and the page of the native program's state are still served, each the
     page it was: the test asks for them and does not open them, because what they read is a program on
     mainnet. The page of a token that is not kept says that this site shows no page for it. And asked from
     a page of the site, the two requests of the Meteora form answer 410.
  d. The validator of that ledger holds the five transactions the wallet of the tab is named in, none failed,
     and the market under the name and the symbol that were set, with the fee that was chosen; the circuit
     tool verifies again the two proofs the service made for it; and this site lists that market, which the
     gate holds against the validator's own accounts.
  e. The three pictures are PNG files of whole pages: the gate says how large. What is in them, no test and
     no line of the gate looks at.
  f. One thing of your site's own, which this test is the first to meet, because it is the first to follow
     links from one page to another. Your style sheet asks the browser for a dissolve between pages
     (web/src/ghost.css, "@view-transition"). The browser there seems to decide on that when it reaches the
     body of the new page: the probe of section 9 is the ground for saying so. In your built pages the
     style sheets stand near the end of the head, and nothing after them makes the browser wait for them;
     so sometimes the sheet has not arrived, and the browser gives the dissolve up and leaves an error of
     its own uncaught in its log: "Transition was aborted because of invalid state. ViewTransition opt-in
     disabled". The new page then comes without the dissolve; every page the test went on from worked. The
     test counts those errors, the gate prints at how many of its three links one was left, and neither
     takes them for errors of a page: no script of the engine's pages touches such a transition, which a
     test on paper holds. Section 9 says how this was probed, and section 8, point 10, what could be done.

4. WHAT THE SETTING DOES, AND WHAT IT LEAVES RUNNING

It is read when your server starts: GHOST_ENGINE_ONLY is exactly YES or NO, and anything else stops the
server with a line that says so. Unset is NO. GHOST_ENGINE_KEPT_TOKENS names the tokens that stay shown, as
addresses separated by commas, at most twenty; without it the platform token is kept and no other. A list
without the switch is refused too, so that nobody believes a list is in force that is not. When the server
starts with the setting on, it says in one line of its log what is closed and which tokens are still shown.

What it changes, with the setting on:
  - Pages. "/" and "/index.html" are the engine's front page; "/create" and "/create.html" are the engine's
    launch form. "/native-launch" and "/native-markets" lead to the front page. Every other page is served
    as it was.
  - The API. POST /api/uploads/image and POST /api/uploads/metadata answer 410 with the code LAUNCHES_MOVED:
    those were the two things the Meteora launch form asked of your server. /api/tokens/<mint>, and the
    wish that a token be read from chain again, answer 404 with the code NOT_LISTED for a token that is not
    kept. Nothing else is refused.
    /api/ghost-engine/launches says that the engine is the one way to launch here and which tokens are kept;
    with the setting off it says that it is not.
  - What is listed. The market's list, the tokens among some mints (by which a wallet names what it holds),
    the tokens of a creator, the totals, and the names your Rings page gives to mints: each is of the kept
    tokens and of no other.
  - The foot. Only in a build made with the setting set for the build. A server that runs with the setting
    over a build made without it says so in its log.

What it leaves running, with the setting on:
  - The database. Nothing is deleted from it and nothing in it is changed.
  - The indexer. It reads the price and the state of every token that was launched here, as before.
  - The keeper of the fee modules. It claims and pays for every token with fee modules, as before, and your
    gas tank pays the network's fees for it, as before.
  - The files. A token's metadata on chain points to your server: /api/metadata/, /u/ and /ipfs/ serve the
    files of every token, as before. A wallet or an explorer that shows a hidden token still gets its name
    and its picture from you.
  - Trading the kept token. Its page, its curve or pool, and everything about it are as they were.
  - The native markets that exist. A native market's own page (/native-token), the page of its fees
    (/native-fees), the page of the native program's state (/ghost-markets) and the route those pages read
    (/api/ghost-markets) are as they were. The wallet page still names what a wallet holds of a native
    market, and still leads to the market's page and to the page of the fees.

What follows from showing less. Where your site asked whether a token was launched here, it now knows that of
the kept ones only:
  - the page of a hidden token says: "This site shows no page for this token. If it was launched here
    before, it was not deleted: it is on the ledger and trades where it traded. This site no longer lists
    it." under your page's heading "Curve not found";
  - to the swap page a hidden token is a token from outside: it is traded through Jupiter where you have
    that switched on, and not at all where you have not;
  - the wallet page shows a hidden token by its address, without its name and picture, and offers no burn
    for it;
  - the rule of the pay page that keeps a creator from paying out a token of their own to a list no longer
    knows a hidden token as theirs;
  - a creator's list of their own tokens, from which your site offers what is theirs to claim, no longer
    holds a hidden token;
  - some pages that are still served link to the two closed ones: the page of the native fees and the page
    of the native program's state link to the list of the native markets, and the second also to the native
    launch form. Those links lead to the front page now.

5. WHAT THE SETTING DOES NOT DO, AND WHAT THE TEST IN A BROWSER IS NOT

The setting does not:
  - close a pool. A token launched on a Meteora curve trades on Meteora as before.
  - close a native market, or the way to it. Its program is not touched, and its own page and the page of
    its fees are served as before (section 4). A purchase can still be made on that page, as before.
  - take anything from a creator. A creator who holds the creator role of their token themselves can claim
    on Meteora what is theirs; your site no longer shows them the way. A creator whose token has fee modules
    goes on being paid by your keeper.
  - make the engine live, or say that it is. The launch form sends a launch only where the engine's service
    is connected to your server (GHOST_ENGINE_URL). Where it is not, the form says so as it opens. And every
    page of the engine says, in the sentence of web/partials/enginestage.html: "This engine has passed its
    tests on a local validator with test keys. It is not deployed, it has not been audited, and no real
    funds can use it." That sentence is true today.
  - change your docs. The docs pages of your site (web/src/docs) still describe the launch on a Meteora
    curve as the way to launch here.
  - remove code. The Meteora form, the native launch form, the list of the native markets and their scripts
    are still in the repository and in the build; the server no longer hands those pages out.

The test in a browser is everything MARKETS-AND-PAGE.md, section 5, says of the other one, with one thing
more that is the test's own: what your site's list says of the kept token. That list is your server's
database of tokens launched on Meteora curves, read from a mainnet node, and no local ledger has either. So
the test's stand answers /api/tokens for the kept token with one row written in the test, in the shape your
route answers in. The front page is shown to draw that row. That your database is shown as the kept tokens
and no other is held on paper, against a real database of your server's own kind (point 3a).
Three of its presses follow a link from one page to another, which the other test never does: point 3f says
what that met.
And it does not start your server. What your server puts in front of its pages and its API with the setting
is the same code, mounted by the test as server/src/index.ts mounts it; the lines of index.ts that mount it
are type-checked, and no test runs them.

6. WHAT THE RUN DOES NOT SHOW

Everything MARKETS-AND-PAGE.md, section 6, lists, still. And of the setting:
  - your server started with it, on your database, against mainnet;
  - the site with it under your real tokens: how the pages of the kept token, the wallet page and the swap
    page look when every other token is hidden;
  - your keeper and your indexer running beside it. That they are handed every token is held on paper;
  - the front page with many markets, or with a kept token whose row the server could not read;
  - the pages of the native markets that are left, opened in a browser with the setting on: the test asks
    the server for them and does not open them.

7. WHAT IS NOT BUILT

  - The engine on mainnet: see YOUR-PROGRAM.md, and section 7 of MARKETS-AND-PAGE.md.
  - Your docs pages rewritten for the engine.
  - A front page with prices. The list has none (MARKETS-AND-PAGE.md, section 4).
  - A sale from the page of a market.
  - A page for the creators of hidden tokens, on which they could still claim what is theirs.
  - Anything that stops the upkeep of hidden tokens, or hands a creator role back to a creator.
  - The removal of the Meteora launch and of the native markets from the code.

8. WHAT IS YOURS TO DECIDE

Before you set GHOST_ENGINE_ONLY=YES on your site:
  1. When. With the setting on and the engine not live, your site launches nothing. If you set it today, it
     is a site with one token, a list that says that the engine is not connected to this site, and a launch
     form that says the same.
  2. The upkeep of the hidden tokens. Today your server reads their prices, serves their files and runs their
     fee modules, and with the setting on it still does: that costs what it costs today, in node requests
     and in the gas tank. If you want to stop it, three things hang on it. The files: a hidden token's
     metadata on chain points to your server for good, so they have to stay served for as long as the tokens
     exist. The fee modules: only your server's wallets, made from MODULES_SEED, can claim those creators'
     fees. If the keeper stops, the fees stay where they are and nobody is paid until it runs again or the
     creator role is handed back to each creator; and if the seed is lost, they are locked for good, as your
     own notes on the modules say. The prices: nothing but your own pages needs them.
  3. The creators of hidden tokens without fee modules. Their fees are theirs to claim on Meteora; your site
     was the place that showed them how. Tell them before you set it, or keep a page for them (not built).
  4. The holders of hidden tokens. Their token's page on your site says that this site shows none. Whether
     they can still sell through your swap page depends on your switch for tokens from outside.
  5. The pay page's rule and the wallet page's burn (section 4). Both now apply to the kept tokens only.
  6. Which tokens are kept. $PRV unless you name others.
  7. What the pages say of the engine's stage. One sentence in one file. It has to be changed when it is no
     longer true, and to what is true then: deployed or not, reviewed or not, and by whom.
  8. Whether to delete anything. This gate deletes nothing and advises against it: the files of a token are
     written out again from the database when they are missing.
  9. The pages of the native markets that are left. A native market's own page, the page of its fees and
     the page of the program's state stay served, so that nobody who holds a token of a native market, or
     has fees there, loses the page it is sold or claimed on. If you know that nothing of anybody's is left
     in a native market, or that there is another place for it, they can be closed too: that is one line
     more in the list of closed pages, and a gate to hold it. Until you say so, they stay.
 10. The dissolve between your pages (point 3f). It is your site's, and every page's head would change, so
     this gate leaves it as it is. One way to mend it is to make the browser wait for the style sheets
     before it reaches the body, for example with a script after them in the head, as the probe did. Say
     so, and a gate can make that and hold it.
Still open from V65 (MARKETS-AND-PAGE.md, section 8) and from V64 (YOUR-PROGRAM.md, section 7): everything
listed there.

9. HOW THIS GATE WAS CHECKED WHERE IT WAS WRITTEN

Where this gate was written, five things are not as on your machine. MARKETS-AND-PAGE.md, section 9, names
them, and they are the same here. The launchpad there was the one that section names too: the one you sent on
5 December 2026 (32e7db6), without web/src/ember.css.

This gate is V65 with one part more. Of the 2004 lines of V65 that are the gate itself, and not a file it
writes out, 1981 stand in this gate as they stood, but for the gate's name. The others are its head and its
closing lines, the three lists of the ledgers it clears away (one ledger more in each), the look that your
repository has the files the gate changes (two files more), the writing of the notes, and a comment. 131
lines were added where the browser presses, and the look at what a browser left is now told what was pressed
(two lines more). V65's lines were checked with V65, on the day this gate was written (MARKETS-AND-PAGE.md,
section 9): five kinds of shell, keys in two parts, the keys folder of V64's last run, 49 stops, every look
given its changed records and files, two ends by Ctrl-C. That check was not made again in full. What was
made again, and what was made for the new part, on the file you run:

  - It passed three times. As a rehearsal in a terminal, with the engine's page and the site with the engine
    alone both pressed in the browser: no program file was left, and the digest of the program was the one
    the rehearsals of V65 had there. With GHOST_ENGINE_NO_BROWSER=1: no browser was started, both builds of
    the site were still made and looked at page by page, the list was held against the validator on three
    ledgers, and its last lines say that neither the page nor the site with the engine alone was pressed.
    And on the road you take, with Node 24 and npm 11, on a copy of the keys folder with one part that the
    check of V65 had begun there ("keys made by one person"): the program it built from that folder is the
    file V65 built from it, byte for byte; nothing was written to the folder; and the program file and
    DEPLOY.txt were left. For that run, as for V65, the copy of the gate carried the digest of that
    machine's phase-1 file in the place of the public file's: the road is the one you take, the file is not.
  - The gate's two looks at what a browser left were given what the tests had left, on the two ledgers a
    browser pressed on, while those ledgers were still up, with one thing changed each time: 66 changed lists
    and 96 changed records on the ledger of the engine's page, and 66 and 96 on the ledger of the site with
    the engine alone. Each stopped, with words of its own.
  - It had to stop 41 times, and did, each time saying why. Thirty-five are stops V65 had, those that end
    before the keys tool is tried: at the arguments; at the browser; at the values file; without a prover,
    without the builder, with the wrong candidate, with a validator that stands alone; at your repository
    (with the patch of V65 already in it, as you sent it, with Windows line endings, and in a folder far
    larger than the launchpad); at a new file changed by one character; and at a keys folder that is not
    what it has to be. Six are new, each a fault put into a copy of the gate. Three are found by the tests
    on paper: a site that shows every token and not the kept ones alone; a site that hands the keeper of the
    fee modules the kept tokens only, which would stop other people's fees; and a closed page that is served
    as it was. One is found where the gate looks at the foot of every page: the second build made without
    the setting. Two are found at the site with the engine alone. A front page that tries to ask an address
    that is not this site's: the browser stops that request, the test fails where it looks at what the
    browser's policy refused, and the gate stops in the middle of that part, with the browser, the
    validator and the service to take away. And the record of the five transactions turned round.
    After each of the 41: no validator, service, browser or tool was left running; nothing of the browser
    was left under /tmp; the candidate held no program file for the address of the values file, no genesis
    file of a ledger that program stood on, no throwaway key, no DEPLOY.txt and no build of the site; and
    the build cache held no copy of a program.
    The fourteen stops of V65 that are found later were not made again: a keys tool that takes a broken
    chain, a part whose proof was changed, a line more in either program, a missing crate file, a program
    changed before it is built, the wrong wallet named as the one that deployed, a wrong ring, the seeded
    keys left in the relations, the right to replace the program not given up, and the four at the list and
    at the engine's page. The lines of the gate that make them stop are among the 1981.
  - Three times it was given your launchpad in a folder that is not the launchpad alone, as V65 was: with
    the packages installed that the lock file names (the gate copied them), with those of the launchpad
    before your upgrade (it left them and installed its own in its copy), and with nine things lying in it
    that the launchpad's ignore rules name (it named the nine and copied none). Your suite passed on the
    copy each time, and nothing in the three folders was changed.
  - Once it was told to end, as Ctrl-C does, while the site with the engine alone was being pressed, with
    the browser, the validator and the service running. After it: nothing of them was left running, nothing
    of the browser was left under /tmp, and the candidate held no program file and no genesis file of a
    ledger the program stood on.
  - The new code of the setting (server/src/ghost-engine-only.ts, web/src/ghost-engine-only.ts and
    web/src/ghost-engine-footer.ts), and the one changed line of the list's, was changed in 89 ways, each put
    in alone and taken through the tests on paper. The tests failed for 88. The one they cannot tell apart:
    where the front page reads your site's list for the kept tokens, the row of a token nobody asked for is
    left out at once. Without that line the row is read and then not handed out, because only the kept
    tokens are looked up at the end. What is shown is the same.
  - The pictures. Three pictures the test took there, before the gate was put together, were looked at by
    the writer of this gate. The front page: your site's rail at the left with "Markets" marked and its
    header at the top; the head of the page with the sentence on the engine's stage and the button "Launch
    a token"; the platform token in its row under "Still shown here"; the market the test launched in its
    row under "The markets of the engine"; and the engine's foot. The launch form: the launch profile, the
    four fields as they were filled, the four steps each with its tick, the two addresses, and the button
    "Open its market". The market: the engine's page with the market its address names, its eight parts
    one under the other. In none of the three was anything drawn over anything else. On the page of the
    market, the list said that the engine had no market yet, as of a slot before the launch: what the site
    handed out was still the answer of some seconds before (section 2). That is one look, by the one who
    wrote the pages.
  - The dissolve between pages (point 3f) was probed there, on your site as its build made it, in that
    browser: of 125 links followed between six of its pages, 10 left that error, and five of the 10 were
    between pages that have nothing to do with the engine (your wallet, swap and Rings pages). With one
    script put at the end of every page's head, which makes the browser wait for the style sheets before
    it reaches the body, 0 of 125 did. That is a probe by the writer of this gate, in one browser on one
    machine. The gate does not run it.
  - Not made again, because the lines are V65's: the five kinds of shell (one here), keys in two parts, the
    keys folder of V64's last run, the changed records and files of the looks V64 and V65 had on the ledgers
    of the flows, the curve, the keys and the deployment, the changed copies of the two program files, the
    first of the two ends by Ctrl-C, and the 87 changes to the code of the list of markets (one line of
    that code is another here, and a change of its own is among the 89).
  - Not possible there: the public phase-1 file itself, anything against mainnet, your browser, and your
    server with your database.

10. WHERE THE EARLIER NOTES READ DIFFERENTLY NOW

MARKETS-AND-PAGE.md is the file that came with V65, unchanged, and YOUR-PROGRAM.md the one that came with V64:
this gate writes both again and holds what it wrote to their digests. Where they say "this gate", they speak
of V65 and of V64. These numbers and names are theirs, and are others here:
  - MARKETS-AND-PAGE.md, section 2: "54 files are new, 3 are changed". Here: 64 new, 4 changed; the patch is
    ghost-engine-v66.patch, and it takes the place of V65's.
  - MARKETS-AND-PAGE.md, section 3b: "175 tests" on paper. Here: 215.
  - MARKETS-AND-PAGE.md, section 3: one ledger where a browser presses. Here: two, and the list is held
    against the validator on five ledgers.
  - MARKETS-AND-PAGE.md, section 3i: "the patch (57 files)". Here: 68 files.
  - MARKETS-AND-PAGE.md, section 6: "five, on four ledgers", of the markets a test made. Here: six, on five.
  - MARKETS-AND-PAGE.md, section 7: "The launchpad switched to this launch alone" is named as not built. It
    is built now, as a setting, as far as sections 4 and 5 here say.
  - MARKETS-AND-PAGE.md, section 9, is how V65 was checked. Section 9 here is how this gate was.
  - YOUR-PROGRAM.md: what section 10 of MARKETS-AND-PAGE.md says of it holds here too, with two numbers one
    higher again: "the four ledgers with the service" are six here, and "the genesis files of the five
    ledgers it stood on" are seven, where a browser presses.
