GHOST V70 -- YOUR LAUNCHPAD IN A LAUNCHPAD'S SHAPE

Local test only. The gate deployed nothing, and it read no key of yours. It set nothing on your site.

1. IN SHORT

This gate does everything V67 did, in the same way, and builds the same program: from your keys folder as it
is today, the file V67 built, byte for byte. READY-AND-WAITING.md, THE-ENGINE-ALONE.md, MARKETS-AND-PAGE.md and
YOUR-PROGRAM.md, beside this file, are the notes of V67, V66, V65 and V64, word for word. Section 9 here says
where they read differently now.

It takes the place of V69, and is V69 but for five files of tests. Your run of V69 on 8 December stopped in
its test of the flows, and the reason was in the test, not in your program, your site or your machine. That
test plays five people from one machine. Your site counts everybody at one address as one visitor, and takes
six requests a minute from one to tell the service an address or to ask it for fees. The five make nine, the
seventh when one of them sells a second time. Where the gate was written, the first of them is always more
than a minute old by then; your machine is faster, the seventh fell into the same minute, and the site
answered "Too many requests", as it is built to. The test now counts its five people as five visitors. The
third test in the browser had the same weakness where a page asks what a SOL costs, and was corrected before
your run reached it. Section 8 says how both were found, and how every other test of the gate that could meet
one of your site's limits was tried against a minute that never ends. No file of the site differs from V69's:
what you put on Render from V69 is what this gate tests. Section 7 has one thing for you to decide that this
brought up: how much one address may ask of your site in a minute.

Your first run of V69, on 7 December, stood still at a build step until you ended it. That is another matter.
It is not explained, and nothing was changed for it. Section 8 says what is known of it, and what to do if a
run stands still again.

Like V69, it takes the place of V68. V68 showed every page a screen at a time. On the morning of 7 December
you asked for scrolling as it was before, and for the site in the shape of a launchpad, in the same black and
white.
That is what this gate holds, all of it on the launchpad's pages. The program, the relations and the service
are not touched. V68's notes are not written again: of what they said, the figures in dollars and the page of
your ring are kept and are in section 4 here, and the frame they described is in no file of this patch.

  - Every page scrolls as a page does. Nothing holds a page still, and nothing turns it.
  - The navigation is a bar across the top of every page. There is no rail down the left edge any more.
  - The front page is a launchpad's: what to do first, the wallet in use, four figures, the newest launch,
    and every token as a card, your token among them. The cards can be ordered, picked, searched and laid out
    as rows. A card shows what its market is worth and its curve as twenty steps.
  - The launch form has its summary beside it: the token as it will be listed, the rules of every launch, the
    button, and the four steps of a launch.
  - A market's page shows the market and, beside it, what an order would get.

Six things you should know before you put it on your site.

The shape is a launchpad's; nothing of another launchpad is in it. From the pages you showed I took what such
a site is made of: a bar, a call to launch with a wallet beside it, figures, a list of tokens as cards with
keys over it, a form with a summary. No picture, name, mascot, colour or sentence of theirs is in the patch.
The colours are your site's own, the ghost and the radar are yours, and the words keep to what your site says.

A card of an engine market has no chart of a day, no change over a day, no volume and no count of trades. The
engine publishes none of them. That is not an oversight of the page: the engine shows a market in steps and
rounded so that nobody can read every fill off the site, and a chart of every change would undo that. The
page draws nothing it does not know. Your token keeps the figures your site has of it. Section 7 says what
could be drawn without telling more than the engine tells.

A card has no picture of its token either. A market's account holds a name, a symbol and a link, and the
launch form takes those. The mark on a card is drawn from the token's address, as your site draws one for a
token without a picture.

What a card says a market is worth comes from the service, through your site. On mainnet today your ring is
registered and not active, and no service runs: the front page then shows your token, no market, and a launch
form that is closed and says why. That is what READY-AND-WAITING.md describes, and it is unchanged.

This patch still reaches beyond the engine's pages, though less far than V68's. It adds two lines to the
shell every page is built on, and writes seven files of your repository anew, whole: the pages of the rings,
of analytics and of a token, and the script of the list of all tokens. (V68 wrote fourteen.) The gate does
that only where each of the seven is, in your repository, the file it was written against. Where one is not,
the gate stops, names the file and writes none of them. Section 5 says what patch does in that case.

A figure in dollars is the figure in SOL times a price your server reads from Helius, which Helius says can
be ten minutes old. Nothing a visitor types, pays or is paid is worked out from it. No test of this gate has
asked a node on mainnet for that price: run npm run usd:check on your server before you rely on the figures
(section 5). And the browser of the gate is Chrome: nobody has opened these pages in Safari on an iPhone
(section 6).

2. WHAT WAS ADDED

In the repository, by the patch (94 files: 83 new, 4 with lines added, 7 written anew). New in this gate:

  web/src/pad.ts, pad.css               the bar across the top of every page, and what a SOL costs in it
  web/src/ghost-pad.ts, ghost-pad.css   the cards of the front page and their reckoning, and the look of the
                                        front page and of the launch form
  web/src/ghost-ring.css                the card of your ring (it was a part of a file of V68's)
  tests/ghost-pad.test.ts               22 tests on paper
  tests/ghost-pad-page.test.ts,         the test in the browser, and what stands behind its pages
  tests/ghost-pad-stand.ts

  Kept from V68: web/src/usd.ts and server/src/usd.ts (dollars, and the route /api/usd), ops/usd.ts
  (npm run usd:check), web/src/ghost-engine-ring.ts and server/src/ghost-engine-ring.ts (which ring is this
  site's own), tests/usd.test.ts and tests/ghost-own-ring.test.ts (23 tests on paper, two of them new here).
  Gone, of V68: web/src/onescreen.ts, onescreen.css, ghost-one.css, and their three test files.

  Lines added: web/src/ui.ts (two lines: the bar), server/src/index.ts, package.json and web/vite.config.ts
  (as before).
  Written anew: web/rings.html, web/src/pages/rings.ts, web/analytics.html, web/src/pages/analytics.ts,
  web/token.html, web/src/pages/token.ts, web/src/pages/index.ts.
  Yours again, untouched: web/src/tint-boot.js, quantum.ts, quantum.css, quantum-words.ts, wallet-pop.ts and
  web/wallet.html. V68 wrote them anew; this patch does not touch them.
  Of V67's own files these are other files now: the front page (web/ghost-home.html and its script), the
  launch form (web/ghost-launch.html and its script), the page of the engine (the order of its parts),
  server/src/ghost-engine.ts and shared/src/ghost-engine/site.ts (one route more, section 4),
  docs/GHOST_ENGINE.md, and the tests that read or press those pages.
  Other than in V69, and nothing else is: tests/ghost-engine-stand.ts and tests/ghost-engine-launch.test.ts
  (the five people of the test of the flows are counted as five), tests/ghost-pad-stand.ts (what stands behind
  the pages of the third test in the browser takes every question), and tests/usd.test.ts and
  tests/ghost-own-ring.test.ts (a test more each: how often one visitor may ask).

Words. Everything new that a visitor reads keeps to the words the site already uses. The front page says
"Markets of the GHOST engine. Not audited." over its heading and "Confidential, not anonymous" under its
buttons; the launch form says "The GHOST engine. Not audited." No page says of a market or of a ring that it
is private, safe or audited.

3. WHAT THE RUN SHOWS

On paper, with everything else V67 held: 280 tests, none skipped. Two of them are new beside V69: your site
says what a SOL costs to one visitor sixty times a minute and refuses the next, which costs its node nothing,
and a page that is refused writes SOL; and it says which ring is its own sixty times a minute, and a page that
is refused shows the register. The 22 that were new in V69 hold:

  - the reckoning of the cards: how many of the twenty steps are lit, the words under them, a worth in
    dollars where there is a price and in SOL where there is none, the search, the three filters, the three
    orders, and the four figures over the cards;
  - what the cards ask your site and what its route answers (section 4): one question for up to 24 markets,
    each asked of the service once and kept half a minute where it is shown, no figure where the service had
    none, what is no question refused before the service hears of it, and 20 questions a minute for one
    visitor, counted apart from what the page of a market asks;
  - the bar: no rail at any width, the links in a row from the width the rail began at, the price as text;
  - the pages as they are written: nothing of V68's frame is left in any file; the front page has each of
    its parts once; a card is built of text and all of it leads to its market; the summary of a launch is
    drawn from the fields, as text; and "How it works" says what the launch profile says, in its figures.

On a ledger, without a browser, the flows as before: the 20 steps of a launch, purchases, sales from inside
the pool, fees and what leaves the pool, by five people. They are counted as five visitors now (section 1).

In the browser, three tests. The two that V67 ran press the engine's page and the site with the engine alone
on a ledger, as before, on the new pages. The second one launches a token through the new form, with the fee
chosen by its key, orders 1 SOL of it, lets the service fill the order, and then reads the market's card on
the front page: worth more than the 30 SOL it opened at, "Curve" and a share, and as many steps lit as the
share has twentieths. Those figures are the real service's, asked through the route of section 4. The third
test needs no ledger:

  - Every page of the site as a build for the engine alone makes it, 17 addresses, at four sizes: 360 by 640,
    390 by 844, 768 by 1024 and 1440 by 900 points. Of each the test asked: is the page wider than its
    window was made, or shown smaller to fit it; is anything with words in it outside the window to the left
    or the right, or cut off by a box that trims what runs over its edge; is the page held still; does it
    scroll to its end; is the page pushed in from the left, as beside a rail; and is the navigation what
    that width has (one row in the bar on a desk; the bar's button, and the dock up to a tablet's width).
    The width is the one the window was made with, not the one the browser reports: a phone's browser shows
    a page that is too wide smaller, and then says that its window is as wide as the page. The line the test
    prints says how many pages were longer than the window, and which was the longest.
  - The notice of a first visit, which is your repository's own again, is read to its end with the wheel
    and accepted once.
  - The front page on a desk, over 37 made-up markets and your token: the four figures, a dozen cards and a
    dozen more a press, the newest launch, the card of the newest market with its worth in dollars and its
    steps, each step taller than the one before, and the whole card a link to its market. What the 37
    markets are shown to be worth came in two answers.
  - The keys over the cards: by worth, by how near a curve is to complete, pools only, curves only, a search
    by a part of a symbol and by an address, and the rows.
  - With no price, the same figures in SOL and no dollar sign on the page. With a service that does not
    answer, and with a site that says the visitor asked too often: one question, no more, and cards that say
    where their market stands and show no worth and no lit step. A pool's curve stays complete: that is the
    ledger's to say. After "Read the list again" the figures are back.
  - The launch form: the summary is drawn again as the test types, a name with markup in it is shown as the
    text it is, the fee's keys change the summary, the first and the last price of the curve stand in
    dollars beside the SOL, the four steps are there, and the button is off while the ring waits.
  - The page of the rings: your ring alone, with both addresses, and the register where the site is told no
    program. The front page's card of a made-up wallet: its SOL and how many tokens it holds. And the
    wallet's page, which is your repository's own again: all fourteen holdings at once, in a page that
    scrolls.

Ten pictures of those windows are in evidence/as-a-launchpad. No test looks at them: open them. Their names
begin with v69: the test that takes them is V69's file, unchanged.

4. WHAT THE PAGES SHOW, AND WHAT THEY DO NOT

The bar. From 1180 points of width: the mark, the links in a row (Markets, Launch, Swap, Rings, Wallet, and
More), then the tint, what a SOL costs, the network and the wallet. Below that width the links open from the
bar's button, as they did, and up to 820 points the five places stand in the dock under the page, as they
did. The price in the bar is the one the pages reckon their dollars with. It is left out where the site has
no price, and on a window narrower than 900 points.

The front page. First what to do: "Launch a token. Trade it on its curve.", a button to the launch form, and
the radar, small, with a dot for every token. Beside it the wallet in use: its address, its SOL and how many
tokens it holds, which is what everyone can see of it; what it holds in the pool is on the wallet's page and
is not read here. Then four figures: the tokens, how many are on a curve, how many are in a pool, and what
they are worth together. Where not every open token has a figure, the fourth says how many it counts. Then
the newest launch, in a line of its own. Then the cards. Then "How it works", in four steps, which are the
launch profile's own figures.

A card. The mark, the symbol and the name; where the token stands (New: created and not open; Curve; Pool;
and "Meteora pool" for your token); what the whole supply is worth; the fee of the market; the curve as
twenty steps that rise, with one lit for each twentieth that is complete, and under them "Curve 31%",
"Curve complete", "On its curve" where the page has no share, or "Not open yet"; who created it; since which
slot; the token's address; and its creator's link, which opens apart from the page. The whole card leads to
the market. Your token's card has what your site has of it: its worth, what was traded in a day, its price,
and how the price moved in a day where your server says.
The keys: Newest, Market value, Nearest to a pool; All, On a curve, In a pool; a search by a part of a name,
of a symbol or of an address; and cards or rows, which the browser remembers.

Where the figures come from. The list of markets is read from the ledger, as since V65, with or without the
service. What a market is worth and how far its curve is, only the service says. The page asks your site, at
/api/ghost-engine/views, one question for up to 24 markets; your server asks the service about each of them,
eight at a time, and keeps what the service showed for half a minute. So a front page is two questions at
most, and however many visitors open it, the service is asked about a market once in half a minute. That
matters because the service reads the ledger before every answer: a question to it is a question to its
node. One visitor may ask 20 such questions a minute. The page of a market still asks for its one market by
itself, and keeps the answer two seconds, as before; its 120 questions a minute are counted apart.

What follows from that:

  - A figure on a card can be half a minute older than the same figure on the market's page.
  - The page asks about the newest 48 open markets and no more. With more markets than that, the older ones
    have cards without a figure, and the orders by worth and by curve put them after the others.
  - Where the service does not answer, a card shows where its market stands and no figure, and the page
    stops asking until the list is read again. It never shows a figure it was not given.

The launch form. The same four fields, in three groups: name and symbol, link, fee. The fee is three keys
(2%, 3%, 4%), and says who gets it. Beside the form, and under it on a phone: the token as it will be
listed, drawn again with every key; the rules of every launch (the supply, the first and the last price of
the curve, the fee, the creator's share, the pool that nobody can take out, what a launch costs); the button;
and the four steps of a launch, each marked as it is done or as it failed. What the form sends is what it
sent before: the summary reads the price of SOL for two lines and for nothing else.

A market's page. The market and, beside it from 980 points of width, what an order would get. Then what the
market paid you, the orders you made here, a creator's fees, the list of every market, the launch profile and
the form. Its parts carry no numbers any more: they are not steps.

Dollars, as since V68. In dollars: the worth of all tokens of a market and what was traded, the price of a
token where it is shown as a market figure, the totals of the analytics page, and what is shielded in SOL on
the page of the rings. Each such figure keeps its figure in SOL as its title where the two do not stand side
by side, and each page that shows dollars says at what price, and that the price can be minutes old. In SOL,
as before: every amount a visitor types, every quote and limit of an order, every fee, and the balances of a
wallet.

The price. /api/usd answers {"solUsd": 187.42, "at": 1796551200}, or nulls. The server asks the node it
already uses one question, getAsset for wrapped SOL with its price as a token, at most once a minute; after a
failure it leaves the node alone for fifteen seconds; and it hands out nothing it read more than fifteen
minutes ago. A coin that stands for a dollar (USDC, USDT) counts as a dollar. A token priced in anything else
is shown in what it is priced in.

The page of the rings, as since V68: your ring and no other, where the site is told your program
(GHOST_ENGINE_PROGRAM): the mark, a drawing that moves, what a ring is in three steps, the address of your
program and of its registration, and what the register says of it. The other rings are counted in one line.

5. HOW TO PUT IT ON YOUR SITE, IN ORDER

Nothing here needs the ring to be active, the service or a new setting.

  a. Read the patch. It is ghost-engine-v70.patch in the gate's folder. It holds all of V67's and takes the
     place of V68's and of V69's: it is put into the repository as it was before any patch of these gates,
     not on top of another. If your repository carries the patch of V67, of V68 or of V69, take that out
     first, with the same file it was put in with (patch -R -p1 < ghost-engine-v69.patch), or start from the
     commit again. The step patches that came beside this gate (from V67's tree, from V68's and from V69's)
     do the same in one step; they are made where the gate was written, and the gate itself knows nothing of
     them. The step from V69 changes five files under tests/ and no other: a site that runs V69's files runs
     this gate's, and there is nothing to put on Render again for it.
  b. cd into the repository, and patch -p1 < ghost-engine-v70.patch. Where a file the patch writes anew was
     changed in your repository since the commit this gate was written against, patch says so and leaves a
     .rej file: that file is then yours to merge by hand, and the gate has not tested the result.
  c. npm run usd:check, with your .env in place. It asks your node what a SOL costs and prints the price, or
     says that the node gave none. Whether your plan with Helius includes token prices is for Helius to say.
     With no price the site shows SOL everywhere, and nothing else changes.
  d. Build and start as before: GHOST_ENGINE_ONLY=YES for the build and for the server, GHOST_ENGINE_PROGRAM
     for the pages of the engine and for the page of the rings. No new setting.
  e. Open it on a phone. The front page, /create, a market's page, the wallet and /rings. An iPhone, if you
     have one: the gate's browser was Chrome.

6. WHAT THE RUN DOES NOT SHOW

  - Safari on an iPhone, or any phone at all: the sizes of phones were windows of Chrome. The pages are
    built of what Safari has had for years (grids, flex boxes, a link stretched over its card, :has() for
    the pressed key of a fee), and they scroll as any page does. That is a reason to expect them to hold,
    and no test.
  - The price from mainnet. See section 1.
  - The pages with the figures of a real site. Behind the third test stand made-up tokens, markets, rings
    and balances; the names are short and plain. A very long name, or thousands of markets, was not looked
    at. The list your server reads holds the newest 200 markets, as since V65.
  - The service under a front page. In the third test the service is made up and answers at once. On the
    ledger of the second test there is one market. How long your service takes to answer for 24 markets,
    each answer after a look at the ledger, no test has measured; nor what that costs your node in a day.
  - The site without GHOST_ENGINE_ONLY. The bar is on every page either way. The two pages such a site
    serves in the place of the engine's (the list of all tokens, the launch form of a Meteora curve) were
    opened in the sandbox at the same four sizes, by a script of mine and outside the gate: section 8 says
    what that found. The gate's test opens the site as the setting makes it.
  - A screen reader. The cards are a list, the keys say which of them is pressed, and the steps of a curve
    are named as one picture with what they show; nobody has listened to them.
  - Everything READY-AND-WAITING.md, section 6, lists: the service against mainnet, a prover, a first market.

7. WHAT IS YOURS TO DECIDE

  - A line for each market, drawn from its steps. Your server could keep what the service shows of a market,
    a point each time it changes, and a card could draw that line and say how the worth moved in a day. It
    would tell the public nothing the site does not tell already, a step at a time. It is not in this
    patch, and it needs a place to keep the points: say so if you want it.
  - A picture for a token. The engine's markets have none (section 1). A picture needs a place to be kept
    and a rule for what may be shown; your server keeps such files for the tokens of the Meteora curves.
    Say so if a launch should take one.
  - How fresh a card is, and how often it may be asked for: half a minute, and 20 questions a minute for
    one visitor. Both are one number each in server/src/ghost-engine.ts. A shorter time asks more of the
    service and of its node.
  - How much one address may ask in a minute. Your site counts by address, and takes from one, in a minute:
    6 requests that tell the service an address or ask it for fees (a sale or a purchase from inside the
    pool makes one, a launch one, fees two), 6 openings, 120 questions about a market or an estimate, 20 for
    the cards, 30 lists of the markets, 60 for the price of SOL. A seventh sale from inside the pool within
    a minute is told "Too many requests to the GHOST engine" before anything is signed or sent, and goes
    through a minute later. One trader will rarely meet that. Visitors who share an address do share the
    allowance: a VPN, a mobile network, an office. That is what the five people of the test met on your
    machine. The numbers stand at the top of server/src/ghost-engine.ts and of the files beside it, each
    with what it protects: every such request is a question to the service, and through it to its node.
    They are as they were since the engine's pages were written; say so if they should be other numbers.
  - How old a price may be. Fifteen minutes is the oldest the server hands out; one number in
    server/src/usd.ts.
  - The balances of a wallet in dollars. They are in SOL, on purpose: a balance is what a visitor has, and
    a price that is minutes old beside it invites a sum nobody should do with it.
  - What READY-AND-WAITING.md, section 7, lists is as it was: the sentence about the keys, who may replace
    the program, and when to activate.

8. HOW THIS GATE WAS CHECKED WHERE IT WAS WRITTEN

It was made in a sandbox: 2 processors, Rust 1.97.0 in place of 1.98.1, a stand-in in the place of the pool's
prover and of the pool's program, Chrome for Testing 153, Node 22, and for one run Node 24 and npm 11. Your
machine has shown two things the sandbox had not. They come first.

What your machine showed.

  - 7 December: a run that stood still. Your first run of V69 stood where the gate builds your program in the
    newest format, for more than two hours, until you ended it. What you sent me afterwards shows the
    builder's own file ending a second after it began three crates, nothing of the gate still running,
    nothing locked, 13 GB of memory free and room on the disk. I do not know why it stood, and nothing in
    this gate was changed for it. On 8 December the same step went through. In the sandbox it takes four
    seconds. If the line "building the same folder in the newest format" stays for more than five minutes,
    the run stands again: end it with Ctrl-C, once, and send me its last lines and the time.
  - 8 December: "Too many requests". Section 1 says what it was. In the sandbox the seventh of the nine
    requests has come 63 to 68 seconds after the first, a few seconds into the next minute. The test passed
    there every time, by those seconds, and no check I had made of a gate could see that it did.

How that was found, and what else was looked for.

  a. A copy of the site in which one thing differs: the minute of its limits never ends, and every request
     it counts is written down with its time. No machine, however fast, meets more than that. It is a tool
     of the sandbox, and in no file you have.
  b. In that copy the test of the flows, as V69 has it, stops at the step yours stopped at, with the words
     of your run and the same six steps marked: the seventh request of that kind is refused. As this gate
     has it, all 20 steps pass: 9 such requests where five visitors may make 30 in a minute, 3 openings of
     30, 43 questions of 600.
  c. Then the gate's five other tests that stand this site between themselves and a ledger, in the same
     copy: the service, the curve, the keys, and the two in the browser. Each passed, and none was refused
     anything. In its whole run none asked more of any limit than your site takes from one visitor in one
     minute. The nearest were 4 of 6 requests that tell the service an address (the curve), 3 of 6 openings
     (the service), and in the second test in the browser 13 of 30 questions about the ring and 9 of 30
     lists of the markets. So no limit can refuse one of these tests, whatever the machine.
  d. The third test in the browser has no ledger. Its weakness was found by counting: its step of sizes opens
     68 pages, each asks what a SOL costs, and your site says that to one visitor 60 times a minute. On a
     machine that opens them within a minute, a later page of that test could have been refused its price
     and have written SOL where the test reads dollars. What stands behind the pages of that test now
     answers every question about the price and about the ring, and nothing else behind them counts its
     visitors. That your site refuses the sixty-first is held on paper, by the two new tests of section 3.

On the file as you have it. What this gate adds to V67 is the launchpad's files, the part of the gate that
writes seven files of the repository anew, a third test in the browser, and other words in a few places. The
rest of the gate is V67's, line for line but for the name, and V67's own check ran it. So this is not V67's
whole check again:

  e. Two whole runs: a rehearsal as in a terminal; and the public road, in a copy of the gate that takes the
     sandbox's test file for the public phase-1 file, under Node 24, on a copy of the keys folder with one
     part that the check of V65 began. Both passed. On the public road the program was the file V65, V66,
     V67, V68 and V69 built from that folder, byte for byte. Each run added its lines to the four files,
     wrote the seven files anew and ran the three tests in the browser, the third over the 17 pages at the
     four sizes.
     These are runs of the file as you have it. A rehearsal of the file as I first assembled it stopped at
     the gate's last look at the browser's work: the gate sought the ten pictures under names that begin
     with v70, and the test, which is V69's file, names them v69. Every test had passed by then. The gate
     now looks for the names the test gives.
  f. The closing lines of the file differ for a run with a browser and for one without. They were printed by
     themselves, the 12 ways a run can end with them, and read. A whole run with GHOST_ENGINE_NO_BROWSER=1
     was not made for this gate; V67's check had one, and that part of the gate is V67's.
  g. Stops. A repository that already holds the patch of V69, one that holds V68's, and one that holds
     V67's: the gate stops and says so. A repository in which one of the seven files has one line more: the
     gate names the file and writes none of the seven. Then two faults of this gate, each in a copy of the
     file: the rail is back; and the site keeps nothing of what the service showed for a card. The tests on
     paper stop the gate, each time. After each of the six, nothing was left running, and no candidate held
     a program file for the address of the values file.
  h. Before the file was assembled, the code was changed in 67 ways, one at a time, and each was taken
     through the tests on paper: 64 were noticed, among them the four that loosen the two limits of (d).
     The three that were not are things only a drawn page shows: a card with a worth the service never gave,
     the radar turning for a visitor who asked for less motion, and cards wider than a phone's window. Each
     was put into a copy of the site again, the copy was built, and the third test in the browser was run
     on that build with what stands behind its pages now. It failed each time: where the service does not
     answer and a card still shows a figure, where it looks at the radar, and on the first page it opened
     at the width of a small phone. On a build of the site as it is, it passed. V69's check also ran the
     first of the three inside a whole run of a copy of the gate; that was not done again.
  i. Outside the gate, for V69, on the files of the site that this gate has too: the two pages a site
     without GHOST_ENGINE_ONLY serves in the place of the engine's, the list of all tokens and the launch
     form of a Meteora curve, as a build without the setting makes them, under the new bar, at the four
     sizes, by a script of mine that measures as the test does. Neither was wider than its window. I looked
     at the list on a desk and at the form on a phone.

Not run again: V67's trials of the gate's two looks at what a browser left, V67's other stops and its three
faults, and the gate told to end while a browser presses. And never in the sandbox: the pool's real prover,
your Chrome, your keys folder, your machine, and a phone. Your machine is faster than the sandbox, and it has
twice shown what the sandbox could not. The limits are out of that question now (a to d). I cannot promise
that there is no third thing: if the gate stops, send me what it says, as you did.

9. WHERE THE EARLIER NOTES READ DIFFERENTLY NOW

  - READY-AND-WAITING.md, sections 2 and 5: the patch is ghost-engine-v70.patch now, and holds 94 files, not
    72. It takes the place of V67's patch, and of V68's.
  - THE-ENGINE-ALONE.md, sections 2, 3 and 8, and wherever a picture is described: the front page is no
    longer two lists under "Still shown here" and "The markets of the engine". It is one list of cards, your
    token first, under the heading "Launch a token. Trade it on its curve." Your site's navigation is a bar
    across the top and no rail at the left. The fee of a launch is chosen with one of three keys, where the
    notes say a field. And where the notes say that the front page has no prices: a card now shows what the
    service shows a market to be worth. The list itself, read from the ledger, still has none.
  - MARKETS-AND-PAGE.md, sections 3 to 5: on the page of the engine, what an order would get stands beside
    the market, and the list of every market comes after what is one's own there. The parts are not
    numbered.
  - Everywhere a figure of a market is quoted in SOL from a page: the page shows it in dollars where your
    server has a price, and in SOL where it has none. The tests on a ledger have none, and read SOL.
