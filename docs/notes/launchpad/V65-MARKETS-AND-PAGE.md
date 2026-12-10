GHOST V65 -- THE MARKETS OF YOUR ENGINE, LISTED FROM THE LEDGER, AND THE PAGE PRESSED IN A REAL BROWSER

Local test only. The gate deployed nothing, and it read no key of yours: it takes the values file V64 took,
in which nothing is secret.

1. IN SHORT

This gate does everything V64 did, in the same way, and builds the same program: given one keys folder and
one values file, the two gates build the same file, byte for byte (section 9). YOUR-PROGRAM.md, beside this
file, is the notes of V64, word for word: what the program file is and is not, what is yours to decide about
it, and what you would do on mainnet. Section 10 here says where those notes read differently now.

Then it does two things V64 named as not built.

A list of the engine's markets. The account of a market is in the open on the ledger. This site now reads the
accounts of your program from its own node and hands out the newest markets at /api/ghost-engine/markets,
without asking the service; the engine's page shows them, and a button in each row shows the market. On the
ledgers of the flows, the curve, the keys and the page, the gate holds what the site handed out against the
validator's own accounts.

The page, in a browser. Until now every test asked the launchpad's code as a program asks it. This gate
starts a real Chrome or Chromium, without a window, and presses the engine's page as the site's build makes
it, with the browser's own pointer: through the notice your site now puts over its pages on a first visit,
then a wallet made by the wallet page's own form, a launch, the list, the market shown from its row, an
estimate, an order, the service's fill, and what the market paid. Every answer the page gets carries the
headers this site's server sets, its content security policy among them. Then the gate asks the validator for
what the browser left there.

What the two are not: the list has no prices, its names are what somebody typed, and it ends at some five
thousand markets (section 4); the page was pressed in one browser, with no wallet extension and nobody
looking at it (section 5). And nothing here ran against a real network.

One thing about your repository, before the gate adds anything: it now runs your launchpad's own test suite
first, on the copy as it was copied, and stops there if a test of yours fails. The launchpad you sent on 5
December (32e7db6) fails two of its own tests as it is (section 9).

2. WHAT WAS ADDED

In the launchpad (the patch holds all of V64's and takes its place; 54 files are new, 3 are changed):
  - shared/src/ghost-engine/markets.ts: the account of a market, read by the offsets the program writes it
    at, and refused where it is not written so or does not stand at the address the program derives for its
    mint; the one question a node is asked; the list, the newest first; and what a page does with text a
    creator typed.
  - server/src/ghost-engine-markets.ts, and three lines more in server/src/index.ts: the route. It asks this
    site's own node, keeps the answer for ten seconds, asks once for everybody who asks at one moment, lets
    one visitor ask thirty times a minute, and takes nothing from a visitor: no address, no method, no node.
    It hands out the newest two hundred markets and the number of all of them.
  - web/src/ghost-engine-markets.ts and web/src/pages/ghost-engine-markets.ts, with a part "02 / EVERY
    MARKET" in web/ghost-engine.html and six rules in its style sheet: the list on the page. A row is built
    of text and of nothing else.
  - tests/ghost-engine-markets.test.ts (on paper, 22 tests); tests/ghost-engine-listed.ts, with which the
    tests of the flows, the curve and the keys read the list of their ledger at their end (one test more in
    each); tests/ghost-engine-browser.ts, which starts the browser and drives it with nothing but what Node
    has, no package added; tests/ghost-engine-page.test.ts (in a browser, on a ledger, 8 tests).
  - docs/GHOST_ENGINE.md: a section "The list of markets", and what the test in a browser is and is not.
Of the 46 files V64 added, 39 are V64's byte for byte. Seven are changed: the page and its style sheet, the
three tests named above, the stand the tests with the service share (it mounts the list), and the docs.

In the gate:
  - the launchpad's own test suite is run first, on the copy as it was copied, before a file is added. Where
    a test of your repository fails there, the gate stops and names it: that is the repository's to mend;
  - packages your repository has installed are copied only where they are the ones its lock file names.
    Where they are others, as after an upgrade that was put over an installed tree, the gate leaves them
    where they are, says so, and installs the ones the lock file names in its copy;
  - of the folder you give as your repository, the gate copies no key file, ledger, database or build
    product of another tool that the launchpad's own ignore rules name. It says how many such things it
    left where they are, and writes their names, and nothing of what is in them, to
    evidence/not-copied.txt. A folder that holds far more than the launchpad is not copied at all;
  - where the suite that runs first fails and source files of your repository have Windows line endings,
    as a checkout made on Windows can have them, the gate says so. It changes no file of yours;
  - a browser is looked for and tried before anything that takes long: started without a window on a page of
    one line, it has to print what the page computed. The gate installs none;
  - after the tests of the flows, the curve and the keys, the list is held against the validator;
  - the site is built before the whole suite, and a ledger of its own is started for the page;
  - a picture of the engine's page, as the browser had drawn it at the end, is kept in the candidate
    (evidence/the-page.png);
  - the browser keeps its profile in a folder of the gate's own under /tmp, because the name of a browser's
    socket cannot be long. The gate takes that folder away again, however it ends;
  - the gate's lines name the ledgers by what runs on them. V64 numbered them, and its numbers for the
    ledgers of the flows, the curve and the keys were one too low: it called them the third, the fourth and
    the fifth, and they were the fourth, the fifth and the sixth it started. Nothing but those words was
    wrong there.

3. WHAT THE RUN SHOWS

Everything the run of V64 showed (YOUR-PROGRAM.md, section 3, with the numbers of section 10 here). And, each
point a line the gate prints, or several:

  a. A browser is there and runs: the gate names it, with what it says of its version. And your launchpad's
     own suite passes on your repository as it is: so many test files, so many tests, none failed. How many
     files of your folder were copied; and, if something in it was not, how many things.
  b. On paper, 175 tests against your run of V62A, none skipped: the 153 of V64 and the 22 of the list. The
     22: an account written here as the program writes one is read, and each change to it is refused with its
     reason; a node's answer is read the newest first, wherever the node put a market, as many whole as were
     asked for and the older ones counted, and what is no market in it is set aside; the route hands out what
     the accounts say and leaves out how often a market changed and when it last did, keeps a list, asks its
     node once for everybody, says nothing of what its node said when it failed, and lets a visitor ask only
     so often; a creator's text is shown as text, with a mark that is seen in the place of every character
     that is not, and a link is offered only where it is a plain https address. And the accounts of your own
     run: every account of a market its ledger kept, after its creation and after each change, is read, and
     says what your run had done to that market by then.
  c. On the ledger of the flows this site lists two markets, each on its curve, the newer first. On the
     ledger of the curve, one market: a pool, since the slot its curve was complete in. On the ledger of the
     keys, one market: created, and never opened, because its opening was refused. Each time the gate asks
     the validator itself for every account of your program, reads the markets by the offsets of the
     program's source, makes every row again, and holds the rows against what the site handed out: the same
     eleven things of every market, in the same order, the same number of markets, and nothing else. A row
     that carried how often its market changed, or the slot of its last change, would not pass.
  d. The site builds, and its build has the engine's page and the wallet page.
  e. The page, in the browser, on a ledger of its own, with a service that proves under the keys of your setup
     (8 tests). Where the site opens its notice over the page, the pointer finds the notice where the page's
     own button is, and the button that accepts the notice cannot be pressed yet: the test turns the wheel
     until the end of its text is on screen, ticks its box and accepts it, and the gate prints what the notice
     was called and what was done. (A site that puts no notice there is said to put none.) The engine's page
     has its eight parts and says that the engine has no market yet; pressed without a wallet, it says that a
     wallet is needed. The wallet page's own form makes a wallet in the tab, and a test wallet of the run
     sends it 5 SOL. From the engine's page that wallet launches a token under a name, a symbol and a link
     that are set in its fields, with a fee of 3%: three transactions it signs, and the market is open. The
     list, read again, has one row: the symbol, the name, the fee, "on its curve", the creator's address
     shortened, the mint, and the link as a link that opens apart from the page. "Show" in that row shows the
     market: 30 SOL, on its curve. An estimate for 1 SOL; an order, which is one transaction of the wallet;
     the service takes a turn and fills it; the page then shows a higher price, and finds what the market paid
     the wallet: the tokens of the estimate, to the unit. At the end: the page asked nobody but this site; the
     browser held every page to this site's content security policy, and the policy refused nothing; the relay
     passed on every call and refused none; no error went uncaught, and the page's code wrote no error to its
     console.
  f. The validator of that ledger holds the five transactions the wallet of the tab is named in, none failed:
     the lamports it was given; a token in five instructions; a market of your program, created with the fee
     that was chosen, and the deposit of the supply; the opening, at the program's door for markets; and one
     order, a deposit in the open. The wallet is none of the run's test wallets, and it alone signed the
     last four. The market stands under the name and the symbol that were typed, on its curve, opened and
     filled. The circuit tool verifies again the two proofs the service made for it: the opening and the fill.
     And this site lists that market, which the gate holds against the validator as in point c.
  g. The picture the browser took of the engine's page, when the page had found what the market paid, is a
     PNG file of a whole page: the gate says how large. What is in the picture, no test and no line of the
     gate looks at (section 5).
  h. No process runs any more with a profile in the browser's folder, and the folder is gone: the gate ends
     every such process, removes the folder, and stops if it is still there.
  i. The launchpad's whole suite passes with the new files in place, and the patch (57 files) applies to a
     fresh copy of your repository.

4. WHAT THE LIST IS, AND WHAT IT IS NOT

It is what the accounts of your program say, as this site's own node hands them out, at most ten seconds
old: for every market its account, its mint, the wallet that created it, its fee, the name, the symbol and
the link its creator typed, the slots it was created, opened and completed its curve in, and where it
stands: created and not open, on its curve, or a pool. It works where the service does not run.

A node answers with every market's whole account, in an order of its own. Which markets are the newest is
settled first, for all of them, from the slot each account says it was created in. The newest two hundred
are then read whole, each held to the address the program derives for its mint. The older ones are counted,
and of those only this much is looked at: that each is an account of the program, as long as a market's,
and begins as one begins.

It is not:
  - A list with prices. What a market is worth is another question, to the service, answered in steps and
    rounded. The page asks it for one market, when "Show" is pressed. A price for many markets at once needs
    a route of the service that answers for many, which is not built.
  - A view of every fill. A market's account also says how often its state changed and in which slot it last
    did. This site's list leaves both out, on purpose: a view in steps is there so that this site does not
    tell the public every fill as it happens. Nothing is kept secret by that. Anybody can read both numbers
    from the ledger; this site does not serve them.
  - A judgment of a name. A name, a symbol and a link are what somebody typed. Anybody who can launch can
    create a market under any name. Two markets can carry one name, and a name can be made to look like
    another: a token is its address. The page puts every such text in as text, never as markup; it shows a
    mark in the place of a character that is not seen; and it offers a link to follow only where the link is
    a plain https address, opened apart from the page. This site has looked at no link, and holds no name
    against the names of other markets.
  - A list that cannot be crowded. It is the newest two hundred. Whoever creates two hundred markets pushes
    every older one off it. A market that was created and never opened is listed too, as created and not
    open. Nothing ranks, filters, hides or searches.
  - A list without an end. The route reads no answer of a node beyond 8 MiB (the limit is that of the
    repository's own reader of a node, which the route uses; this gate did not try it). One answer holds
    every market whole, so the list ends at some five thousand markets: beyond that the route says that the
    list could not be read. A list for more needs an index of its own, which is not built.
  - Proof against a node. The node is believed for what it hands out: it can leave a market out, or hand out
    an old state. It cannot make this code take an account for a market that is not written as one, at the
    address of its mint.
  - Tried on a real network. The question the list asks (getProgramAccounts, for accounts of one length that
    begin with eight given bytes) is one a provider of a node may limit or charge for in its own way. The
    site asks it once for everybody and keeps the answer ten seconds; where its node does not answer, it
    waits three seconds before it asks again.

5. WHAT THE TEST IN A BROWSER IS, AND WHAT IT IS NOT

It is: a real browser, running the pages as the site's build makes them, with the code of the wallet and of
the engine's page doing in it what it does for a visitor: keys made in the tab, transactions signed there,
sent through this site's relay. Every press is the browser's own pointer, moved to the middle of the thing
that is pressed, and only where the browser says that this thing is the topmost there. What a notice, a menu
or another part of the page lies over cannot be pressed by the test, as a visitor could not press it. That
matters on your upgraded site: an earlier form of this test pressed by script, went through a page the notice
covered, and passed (section 9). Behind the pages stand this site's own relay to the ledger, which passes on
the methods it allows and no other; this site's routes to the engine and to the list; the service; and a
validator of this machine. Every answer carries the headers this site's server sets (its function
securityHeaders), so the browser holds the pages to the site's content security policy: a page that tried to
ask another address would be stopped by the browser, and the test would fail. That was tried (section 9).

It is not:
  - An eye, or a keyboard. The pointer presses; but the value of a field is set by script once the pointer
    has pressed into the field, and an option of a list is chosen by script once the pointer has found the
    list. No key is typed. And the test reads the words of the page, not how they are drawn: it shows that
    a button is the topmost thing at its own middle in a window 1280 points wide, not that it can be seen
    well, or reached on a small screen. For that the gate keeps one picture: the engine's page from its top
    to its end, as the browser had drawn it when the page had found what the market paid
    (evidence/the-page.png in the candidate). No test looks at it. Open it. In it the site's own header
    says that the site is offline: the stand of the test does not have the route the header asks, which is
    none of the engine's.
  - A wallet extension. The wallet of the test is this site's own kind, made by the wallet page's form. No
    extension has signed anything of the engine's page yet.
  - More than one browser. Chrome or Chromium, in the version the gate names. No other browser, and no phone.
  - The site's server as a whole. The stand of the test mounts the relay, the routes to the engine and the
    headers, each the site's own code, and serves the build. It does not start server/src/index.ts: the
    lines there that mount the engine and its list are type-checked, and no test runs them.
  - The pool's indexer. No local ledger has one. The wallet page asks it for a wallet's notes and is told
    that it is not there; the engine's page finds what the market paid by reading the market's history
    through the relay. The gate prints every answer that was no success. Where it was written, those were
    the indexer and two routes of the site that are not the engine's, which the stand does not have.
  - A sale from the page. The page offers none yet. The browser launched, bought, and looked.
  - A second visitor, a slow network, a tab that is closed in the middle, or a wallet that is locked again.

6. WHAT THE RUN DOES NOT SHOW

Everything section 5 of YOUR-PROGRAM.md lists, still: nothing on mainnet; the commands of DEPLOY.txt against
a real network; that you hold the key of the platform wallet; the engine gate's own suite in the newest
format; the platform's fees paid out; a setup with more than one person, a public network, a node that
lies, load, backups, or privacy against whoever holds the service's master secret. And of the two new things:
  - the list against a real node, or with more markets than a test made (five, on four ledgers, and never
    more than two on one);
  - the list under many visitors, or a node that answers slowly;
  - the page under anything section 5 names.

7. WHAT IS NOT BUILT

  - The service running by itself: started again when it stops, a watch on its wallet, its master secret
    kept as a secret. And the service against mainnet: its node, the pool's indexer.
  - An engine gate on a build in the newest format.
  - A list with prices, a list that is searched or ranked, and an index for more markets than one answer of a
    node holds.
  - The launchpad switched to this launch alone, as you decided on 5 December: no launch on Meteora and no
    native launch any more, no earlier token listed but $PRV, and the launch form the engine's. Nothing of
    that is in this gate: the engine's page stands beside the pages your launchpad has, and your site's
    footer still names the fees of the Meteora and the native launches on every page, the engine's among
    them. That is the next gate.
  - A sale from the page; a wallet extension on the engine's page.
  - A command that reads and spends the notes of the platform wallet from its key file.
  - The two things only others can do: an independent review, and further parts to your keys by other people.

8. WHAT IS YOURS TO DECIDE

New with this gate:
  1. Whether the list may say more. It has no price, because a price for many markets needs a route of the
     service that answers for many. That can be built; it would show every listed market's price in steps,
     as "Show" does for one.
  2. Whether the list may be sorted by the last change of a market. The ledger has that slot in the open, and
     this site leaves it out on purpose (section 4). A list sorted by it would tell every visitor which
     market was just traded.
  3. What to do about names. They are shown as typed. A filter for names that copy another market's, a mark
     for markets you know, or a list of your own choosing are each a decision about what this site vouches
     for. Today it vouches for nothing but the address.
  4. Whether a market that was created and never opened belongs in the list.
Still open from V64 (YOUR-PROGRAM.md, section 7): who may replace the program once it is deployed; whether to
deploy before anybody else has read the program; where the key file of the platform wallet lives. And
everything that was open before it.

9. HOW THIS GATE WAS CHECKED WHERE IT WAS WRITTEN

Where this gate was written, five things are not as on your machine. Four are those of V64, and YOUR-PROGRAM.md
(section 9) has them in full: no prover of the pool there, so a stand-in for the pool's proofs, while the
proofs of your own two relations are real; no public phase-1 file, so every key made there is a test key; the
Rust toolchain that builds the service; and the builder on the path. The fifth is the browser. There it is
Chrome for Testing 153, and it is root that runs it, so it runs without its own sandbox. On your machine the
gate finds the browser you have installed, and your user runs it with its sandbox. No machine but that one
has pressed this page in a browser, and no browser but that one.

The launchpad there was the one you sent on 5 December 2026 (32e7db6), with one file taken out:
web/src/ember.css. As you sent it, two of its own tests fail (tests/orbit.test.ts, "the stylesheets"): the
archive still holds that style sheet, which your ORBIT note calls deleted, which nothing loads, and which
those tests say must not be there. On the repository as you sent it the gate stops at its first look at your
suite, before it adds anything (it is one of the stops below). Remove the file from your repository if your
note is right, and the suite passes.

  - The file you run passed there five times, in five kinds of shell: a terminal, the agent's own shell,
    colours forced, a CI variable, and no terminal. What it printed is the same line for line, but for names,
    digests and numbers that differ from run to run. (Which methods the page had the relay pass on was left
    out of that comparison: that may depend on how fast a transaction is confirmed.) In those five the gate
    did not know the phase-1 file: a rehearsal, with a keys folder that was there, the page pressed in each,
    and no program file left. The digest of the program was the one the rehearsals of V64 had there.
  - It passed once with GHOST_ENGINE_NO_BROWSER=1: no browser was started and no ledger for the page; the
    list was held against the validator on three ledgers; and its last lines say that the page was not
    pressed.
  - It passed once more where it began a keys folder under a name ("keys made by one person"). And once more,
    with Node 24 and npm 11 as on your machine, after a second part was added by hand with the tool from the
    folder and `grew` had found nothing taken out ("keys of a setup made in parts"). For these, as for V64,
    the copy of the gate that ran there carried the digest of that machine's file in the place of the public
    file's: the road is the one you take, the file is not. Both left the program file and DEPLOY.txt.
  - It passed once on the keys folder and the values file the last run of V64 there was made with. The three
    program files and the constants it built from them are the files V64 built from them, byte for byte.
  - The two new looks of the gate were given what a passed test left, on ledgers that were still up, with one
    thing changed each time: 320 changed lists (122 on the ledger of the flows, 68 on that of the curve, 64
    on that of the keys, 66 on that of the page) and 96 changed records of what the browser left. Each
    stopped, with words of its own. Among them: every one of the eleven things of a row changed, taken away
    or given another kind; a row more, a row less, the rows the other way round; the number of markets and
    the slot; how often a market changed, put into a row; the five transactions of the page in each other's
    places, one left out, one twice, a transaction of the service in the place of each; another name, symbol
    or fee than was typed; and the wallet of the tab written among the wallets of the run.
  - The looks V64 had are V64's, with this gate's name where they say who speaks. They were given their
    changed records and files once more: 177 for the ledger of the curve, 29 for the ledger of the keys, 49
    for the rehearsal of the deployment, 67 changed files for the keys and the two program files, 4729
    changed copies for the reading of the second program and 393 for the reading of the third. Each stopped.
    (The one copy the reading of the third program does not refuse, it still does not: YOUR-PROGRAM.md,
    point 3i.)
  - It had to stop 49 times, and did, each time saying why. Thirty-seven are the stops of V64
    (YOUR-PROGRAM.md, section 9), with one changed: the repository that holds an earlier patch holds the patch
    of V64 now. Twelve are new. At your repository: the launchpad as you sent it, which fails two of its own
    tests; the gate stops before it adds a file, and names them. The same launchpad with Windows line endings
    in every text file, as a checkout made on Windows can have it: one of its own tests fails on that and no
    other, and the gate stops there too, and says that such line endings are there. And a folder with six
    thousand files more than the launchpad has: the gate copies nothing of it. At the browser, before anything
    is made: GHOST_ENGINE_BROWSER naming nothing that is there; naming a program without its whole path;
    naming a program that is no browser; no browser on the path; and a browser that does not print what the
    page of one line computed. At the list: a row changed after the test and before the gate held it against
    the validator; and the gate told that the test of the curve leaves a market on its curve, where it leaves
    a pool. At the page: the record of its five transactions turned round; and a page that tries to ask an
    address that is not this site's. The browser stops that request, the test of the page fails where it looks
    at what the browser's policy refused, and the gate stops in the middle of the page's part.
    After each of the 49: no validator, service, browser or tool was left running; nothing of the browser
    was left under /tmp; the candidate held no program file for the address of the values file, no genesis
    file of a ledger that program stood on, no throwaway key, no DEPLOY.txt and no build of the site; and
    the build cache held no copy of a program.
  - Three times it was given your launchpad in a folder that is not the launchpad alone, in a copy of the
    gate that ends after the first look at your suite. Once with the packages installed that the lock file
    names: the gate copied them. Once with those of the launchpad before your upgrade: the gate said that
    they are not the ones the lock file names, left them as they were, and installed its own in its copy.
    And once with nine things lying in it that the launchpad's ignore rules name: key files, a ledger, two
    databases, the build products of another tool. The gate named the nine, copied none of them, and copied
    every file of the launchpad. Your suite passed on the copy each time, and nothing in the three folders
    was changed.
  - Twice it was told to end, as Ctrl-C does: while it began a keys folder, and while the page was being
    pressed, with the browser, the validator and the service running. After each: nothing of them was left
    running, and nothing was left where the keys folder was to be, or of the browser under /tmp.
  - The new code of the list was changed in 87 ways, each put in alone and taken through the tests on paper:
    the tests failed for each.
  - What the picture was for. The test of the page first pressed by script: it called an element's own
    click. On your upgraded site it passed like that, eight tests of eight, while the site's notice lay over
    the whole page: a click called by script goes through. The picture of that run showed the notice over
    the page. The test presses with the browser's pointer now, looks first that nothing lies over what it
    presses, and goes through the notice as a visitor has to. A picture the test took there after that,
    before the gate was put together, was looked at by the writer of this gate: the site's rail at the
    left and its header at the top, the eight parts one under the other, the list with its one row, and
    nothing drawn over anything else. That is one look, by the one who wrote the page.
  - Not run again: the 174 mutants of the launchpad's client code that V61B ran, because no line of that code
    is changed; and the stops of V62B that need an engine candidate that was tampered with.
  - Not possible there: the public phase-1 file itself, anything against mainnet, and your browser.

10. WHERE YOUR-PROGRAM.md READS DIFFERENTLY NOW

YOUR-PROGRAM.md is the file that came with V64, unchanged: this gate writes it again and holds what it wrote
to the digest of that file. Where it says "this gate", it speaks of V64. What it says of the program, of the
keys, of the rehearsal of the deployment and of mainnet holds for this gate as it stands. These numbers and
names are V64's, and are others here:
  - section 2: "46 files are new, 3 are changed". Here: 54 new, 3 changed; the patch is
    ghost-engine-v65.patch, and it takes the place of V64's.
  - section 2: "the four ledgers with the service". Here: five, where the page is pressed.
  - section 3c: "153 tests" on paper. Here: 175.
  - section 3k: "19 tests" of the flows, "6 tests" of the curve, "2 tests" of the keys. Here: 20, 7 and 3:
    each reads the list at its end.
  - section 1: "the genesis files of the five ledgers it stood on". Here: six, where the page is pressed.
  - section 6: "a list of the engine's markets; a browser test" are named as not built. They are built now,
    as far as sections 4 and 5 here say.
  - section 9 is how V64 was checked. Section 9 here is how this gate was.
