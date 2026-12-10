GHOST V68 -- YOUR LAUNCHPAD ON ONE SCREEN

Local test only. The gate deployed nothing, and it read no key of yours. It set nothing on your site.

1. IN SHORT

This gate does everything V67 did, in the same way, and builds the same program: from your keys folder as it
is today, the file V67 built, byte for byte. READY-AND-WAITING.md, THE-ENGINE-ALONE.md, MARKETS-AND-PAGE.md and
YOUR-PROGRAM.md, beside this file, are the notes of V67, V66, V65 and V64, word for word. Section 9 here says
where they read differently now.

Then it does what you asked for on the morning of 6 December. All of it is on the launchpad's pages. The
program, the relations and the service are not touched.

  - Nothing on the site scrolls, on a phone or on a desk: not a page, not a list, not the notice of a first
    visit, not the wallet's panel. A page that holds more than a window shows is cut into screens, and a
    visitor turns them. A long list shows the rows that fit and has a pager of its own under it: what a wallet
    holds is one of them.
  - The front page is a small radar over the launched tokens: your token, and the markets of the engine.
  - Volumes and market values are in dollars, on the front page and on the pages of analytics, of a token, of
    the rings and of a market of the engine.
  - The page of the rings shows your ring and no other: the mark, a drawing that moves, what a ring is, the
    address of your program and of its registration, and what the register says of it.

Four things you should know before you put it on your site.

This patch touches the whole site, not the engine's pages alone. The gates before this one added files and a
few lines. This one also writes fourteen files of your repository anew, whole: the shell every page is built
on, the notice, the wallet's panel, and the pages of the wallet, the rings, analytics and a token. The gate
does that only where each of them is, in your repository, the file it was written against. Where one is not,
the gate stops, names the file and writes none of the fourteen. Section 5 says what patch does in that case.

"Nothing scrolls" means that a long page is many screens. The page that explains the protocol is 10 screens
on a desk and 17 to 29 on a phone; the front page is 2 or 3. That is what you asked for, and for the pages a
visitor works on (the front page, the launch form, the wallet, the page of the rings) it is what the phone
pictures show. For a page that is a long text it is a book and not a scroll. Section 7 says what you can
decide about that.

A figure in dollars is the figure in SOL times a price your server reads from Helius, which Helius says can
be ten minutes old. It is there to be read at a glance. Nothing a visitor types, pays or is paid is worked
out from it: every amount in a form is in SOL, as before. And no test of this gate has asked a node on
mainnet for that price: the node of the tests is made up. Before you rely on the figures, run
npm run usd:check on your server (section 5). Where your node gives no price, every page shows SOL, as it did.

The browser of the gate is Chrome. Nobody has opened these pages in Safari on an iPhone. Open the site on a
phone before it goes live (section 6).

2. WHAT WAS ADDED

In the repository, by the patch (98 files: 81 new, 3 with lines added, 14 written anew):

  web/src/onescreen.ts, onescreen.css   the frame that never scrolls, the pager of a page, the pager of a
                                        list, and what turns a notice or a panel the same way
  web/src/ghost-one.css                 the radar of the front page and the card of your ring
  web/src/usd.ts, server/src/usd.ts     how a page writes dollars, and the route /api/usd that hands out the
                                        price of SOL
  web/src/ghost-engine-ring.ts,         which ring is this site's own (/api/ghost-engine/ring), and what the
  server/src/ghost-engine-ring.ts       card says of it
  ops/usd.ts                            npm run usd:check: asks your node for the price once, and prints it
  tests/onescreen.test.ts, usd.test.ts, ghost-own-ring.test.ts      34 tests on paper
  tests/ghost-one-screen.test.ts, ghost-one-screen-stand.ts         the test in the browser, and what stands
                                                                    behind its pages

  Lines added: server/src/index.ts (the two routes), package.json (the script), web/vite.config.ts (as V67).
  Written anew: web/src/ui.ts, tint-boot.js, quantum.ts, quantum.css, quantum-words.ts, wallet-pop.ts,
  web/wallet.html, web/rings.html, web/src/pages/rings.ts, web/analytics.html, web/src/pages/analytics.ts,
  web/token.html, web/src/pages/token.ts, web/src/pages/index.ts.
  Of V67's own files these are other files now: the front page (web/ghost-home.html and its script), the
  launch form (the fee stands beside the symbol; on a phone the form is one screen), the page of the engine
  (its lists have pagers), docs/GHOST_ENGINE.md, and the two tests in the browser with what drives them.

Words. Everything new that a visitor reads keeps to the words the site already uses. The card of your ring
says "Confidential, not anonymous: deposits and withdrawals are public, and so is every change of a market.
The engine has not been audited." No page says of a market or of a ring that it is private, safe or audited.

3. WHAT THE RUN SHOWS

On paper, with everything else V67 held: 269 tests, none skipped. The 34 new ones hold the frame's rules in
the files of the site (the frame is on every page; the body is fixed to the window; what is off is not drawn;
tables and rows of keys cannot run out at the side; no new style writes a colour of its own; the drawings stand
still for a visitor who asked for less motion), the price (what the server takes for one, when it asks its
node, what it hands out when the node is silent, and that it hands out nothing older than a quarter of an
hour), how a page writes dollars, and the ring: its address follows from your program's, and for the program
DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp it is FpgJWBu2xjZSFKgTU3hSE6Wjt3HFjNuLbULo6KV3f8AJ, where the ring
was registered on mainnet.

In the browser, three tests. The two that V67 ran press the engine's page and the site with the engine alone
on a ledger, as before, now through the frame: where a test pressed something that is on another screen, the
page was turned to it, and the notice was turned to its last screen with its own button before it was
accepted. The third is new, and needs no ledger:

  - Every page of the site as a build for the engine alone makes it, 17 addresses, at four sizes: 360 by 640,
    390 by 844, 768 by 1024 and 1440 by 900 points. On every screen of every page the browser was asked four
    things: is the document larger than the window; does anything scroll; does a box that hides what runs
    over its edge cut off words or something to press; is anything with words in it outside the window. The
    line the test prints says how many screens that was at each size.
  - The front page on a phone: the radar is small, the list is the platform's token and the engine's markets,
    the figures are in dollars at the price the site's route handed out, the list's own pager reached every
    market, and with no price the same figures were in SOL.
  - The page of the rings on a phone and on a desk: one card, yours, with both addresses, the mark and three
    notes going round it; no card of another ring; the drawing still when less motion is asked for; and the
    register, all rings, when the site is told no program.
  - The wallet's page on a phone, with a wallet the test made and fourteen made-up holdings: a few rows at a
    time, a pager, every row reached. The wallet's panel the same.
  - The keys turned a page's screens, and a link to a place in a page turned to that place.

Eight pictures of those windows are in evidence/on-one-screen. No test looks at them: open them.

4. HOW A PAGE IS TURNED, AND WHAT THE FIGURES IN DOLLARS ARE

Turning. Under a page that has more than one screen stands a pager: where the visitor is ("2 / 5"), the
heading of the screen, and two buttons. The arrow keys, Page Up and Page Down, Home and End turn the screens
too, and so do the wheel and a swipe to the side. A link to a place in a page turns to the screen that place
is on, and so does anything the page itself brings into view: an error under a form, a panel that opens.
While somebody types, the field stays on the screen.

Lists. A list that is longer than the room it has shows the rows that fit, and under it "1-5 of 14" and two
buttons. So it is with what a wallet holds in private and in public, its rewards, its history, its wallets
and contacts, the markets of the engine on the front page and on the engine's page, the orders made there,
and the list in the wallet's panel.

Long explanations. On a phone a paragraph of explanation shows its first lines and a button, More. The whole
text is in the page; the button shows it. The notice of a first visit is never shortened.

Tables. A table is as wide as the page. One that still does not fit is shown as a list, a block a row, with
the name of each column beside its value.

Where the frame's script does not run (an old browser, a script that failed), the middle of a page scrolls
inside the frame: every page can still be read to its end.

Dollars. In dollars: the worth of all tokens of a market and what was traded, the price of a token where it
is shown as a market figure, the totals of the analytics page, and what is shielded in SOL on the page of the
rings. Each such figure keeps its figure in SOL as its title where the two do not stand side by side, and
each page that shows dollars says at what price, and that the price can be minutes old. In SOL, as before:
every amount a visitor types, every quote and limit of an order, every fee, and the balances of a wallet.

The price. /api/usd answers {"solUsd": 187.42, "at": 1796551200}, or nulls. The server asks the node it
already uses one question, getAsset for wrapped SOL with its price as a token, at most once a minute; after a
failure it leaves the node alone for fifteen seconds; and it hands out nothing it read more than fifteen
minutes ago. A coin that stands for a dollar (USDC, USDT) counts as a dollar. A token priced in anything else
is shown in what it is priced in.

5. HOW TO PUT IT ON YOUR SITE, IN ORDER

Nothing here needs the ring to be active, the service or a new setting. It is the same site, in a frame.

  a. Read the patch. It is ghost-engine-v68.patch in the gate's folder, and it holds all of V67's: it is put
     into the repository as it was before any patch of these gates, not on top of V67's. If your repository
     already carries V67's patch, take that out first (patch -R -p1 < ghost-engine-v67.patch), or start from
     the commit again.
  b. cd into the repository, and patch -p1 < ghost-engine-v68.patch. Where a file the patch writes anew was
     changed in your repository since the commit this gate was written against, patch says so and leaves a
     .rej file: that file is then yours to merge by hand, and the gate has not tested the result.
  c. npm run usd:check, with your .env in place. It asks your node what a SOL costs and prints the price, or
     says that the node gave none. Whether your plan with Helius includes token prices is for Helius to say.
     With no price the site shows SOL everywhere, and nothing else changes.
  d. Build and start as before: GHOST_ENGINE_ONLY=YES for the build and for the server, GHOST_ENGINE_PROGRAM
     for the pages of the engine and for the page of the rings. No new setting.
  e. Open it on a phone. The front page, /create, the wallet and /rings first; then one page of text. Turn
     them with a swipe and with the pager. Open the notice in a window that was never on the site. An iPhone,
     if you have one: the gate's browser was Chrome.

6. WHAT THE RUN DOES NOT SHOW

  - Safari on an iPhone, or any phone at all: the sizes of phones were windows of Chrome. The frame is built
    of what Safari has had for years (a fixed body, flex boxes, 100dvh with 100vh before it), and of nothing
    Safari is known to lay out differently. That is a reason to expect it to hold, and no test.
  - The price from mainnet. See section 1.
  - The pages with the figures of a real site. Behind the third test stand made-up tokens, markets, rings and
    balances, enough of each for every list to be longer than a phone's screen; the names are short and plain.
    A very long name, or a list of thousands, was not looked at.
  - The site without GHOST_ENGINE_ONLY. The frame is on every page either way. The two pages such a site
    serves in the place of the engine's (the list of all tokens, the launch form of a Meteora curve) were
    measured in the sandbox at the same four sizes, by a script of mine and outside the gate, and fitted. The
    gate's test opens the site as the setting makes it. And on that list of all tokens the rows have no pager
    of their own: the page's pager turns them.
  - A screen reader. A table that is shown as a list keeps the names of its parts, and the pagers say where
    they are; nobody has listened to them.
  - Everything READY-AND-WAITING.md, section 6, lists: the service against mainnet, a prover, a first market.

7. WHAT IS YOURS TO DECIDE

  - Whether a long text should be a book. The protocol page and the docs are many screens on a phone. They
    could be made to scroll inside the frame instead, those pages alone. That is a small change and it is not
    in this patch: say so if you want it.
  - How old a price may be. Fifteen minutes is the oldest the server hands out. A shorter time shows SOL more
    often on a day the node is slow; it is one number in server/src/usd.ts.
  - The balances of a wallet in dollars. They are in SOL, on purpose: a balance is what a visitor has, and a
    price that is minutes old beside it invites a sum nobody should do with it. It can be added beside the SOL.
  - What READY-AND-WAITING.md, section 7, lists is as it was: the sentence about the keys, who may replace the
    program, and when to activate.

8. HOW THIS GATE WAS CHECKED WHERE IT WAS WRITTEN

What V68 adds to V67 is the launchpad's files, the part of the gate that writes fourteen files of the
repository anew, a third test in the browser, and other words in a few places. The rest of the gate is V67's,
line for line but for the name, and V67's own check ran it. So the check of this file is not V67's whole check
again. It was made in a sandbox: 2 processors, Rust 1.97.0 in place of 1.98.1, a stand-in in the place of the
pool's prover and of the pool's program, Chrome for Testing 153, Node 22, and for one run Node 24 and npm 11.
On the file as you have it:

  a. Two whole runs: a rehearsal as in a terminal; and the public road, in a copy of the gate that takes the
     sandbox's test file for the public phase-1 file, under Node 24, on a copy of the keys folder with one
     part that the check of V65 began. Both passed. On the public road the program was the file V65, V66 and
     V67 built from that folder, byte for byte. Each run wrote the fourteen files anew and ran the three
     tests in the browser, the third over the 17 pages at the four sizes.
  b. The closing lines of the file differ for a run with a browser and for one without. They were printed by
     themselves, the 12 ways a run can end with them, and read. A whole run with GHOST_ENGINE_NO_BROWSER=1
     was not made for this gate; V67's check had one, and that part of the gate is V67's.
  c. Stops. A repository that already holds the patch of V67: the gate stops and says so. A repository in
     which one of the fourteen files has one line more: the gate names the file and writes none of the
     fourteen. Then one fault of this gate, in a copy of the file: the middle of a page is left to scroll.
     The tests on paper stop the gate. After each of the three, nothing was left running, and no candidate
     held a program file for the address of the values file.
  d. Before the file was assembled, the new code was changed in 51 ways, one at a time, and each was taken
     through the tests on paper: 49 were noticed. The two that were not are faults in the pager's reckoning,
     which no test on paper runs: a list shows every row it has, and a part of a page is placed though it
     ends below the window. Each of the two was then put into a copy of the site, the copy was built, and
     the third test in the browser was run on that build. It failed both times on the first page it opened,
     the front page with the notice over it, and named what was cut off there: a row of the list of markets,
     and with the second fault a paragraph of the notice as well.
  e. Outside the gate, by a script of mine: the same build with the site's own fonts refused, so that every
     page was drawn in the fonts the sandbox falls back to, which are wider. Every screen of 20 pages fitted
     at the four sizes; there were more screens. So the pager reckons with what the browser drew, whatever
     the fonts: a reason to expect the pages to fit in a browser that draws text a little differently.

Not run again: V67's trials of the gate's two looks at what a browser left, V67's other stops and its three
faults, and the gate told to end while a browser presses. And never in the sandbox: the pool's real prover,
your Chrome, your keys folder, your machine, and a phone. Your run is the first with those.

9. WHERE THE EARLIER NOTES READ DIFFERENTLY NOW

  - READY-AND-WAITING.md, sections 2 and 5: the patch is ghost-engine-v68.patch now, and holds 98 files, not
    72. It takes the place of V67's patch.
  - READY-AND-WAITING.md, section 3, and MARKETS-AND-PAGE.md, section 5: the notice is no longer read to its
    end with the wheel. It is turned to its last screen with its own button, and cannot be accepted before.
    The pictures the two tests on a ledger keep are of the window as it stood, one screen of a page, and no
    longer of a page from its top to its end.
  - THE-ENGINE-ALONE.md, section 3: the heading of the front page is "Launched tokens" now, over a radar, and
    its rows have a pager.
  - Everywhere a figure of a market is quoted in SOL from a page: the page shows it in dollars where your
    server has a price, and in SOL where it has none. The tests on a ledger have none, and read SOL.
