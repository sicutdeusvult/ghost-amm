# Orbit — the look, the navigation and the front page

This is a UI update to the uploaded v41 repository (commit `88c94880`), on top of the quantum-safe key exchange update (`QUANTUM-SAFE-UPGRADE.md`). It is **not a new protocol release**. It replaces the Ember look with Orbit: one colour on black, a rail for navigation, and a front page that opens on a ring scope of the most traded tokens, drawn from figures the server already sends.

The on-chain programs, deployment records, transaction construction, signing, wallet storage, the server and everything it answers, fee rules, privacy semantics, the content security policy, the words of the quantum-safe notice and its version, and `RELEASE` (v41) are unchanged. Nothing under `server/`, `shared/`, `ops/`, `protocol/` or `deployments/` is touched. Two font packages are added and one is removed; no other dependency changes. Nothing was deployed and nothing was pushed.

## What a visitor sees

- **One colour on black.** No colour carries a meaning by itself. A rise is a filled mark with a triangle pointing up and a fall a hollow one pointing down; danger has a dashed edge; what is encrypted has a dotted one. Surfaces are flat, controls are pills, cards are round.
- **A tint.** The one colour can be white, ice or amber. Three small buttons at the foot of the rail (or in the menu) choose it. The choice is one line in the visitor's browser (`pcf.tint`) and is sent nowhere. It is applied before the page is first drawn, so a visitor who chose a tint never sees a flash of another.
- **A rail.** From 1,180 pixels up the navigation is a rail down the left edge: Markets, Launch, Swap, Rings, Wallet, and More, which opens Analytics, Activity, prvmax, Protocol and Docs. The bar across the top keeps the brand, **Launch a token**, the network's light and the wallet button. Below that width the same ten links open as one menu, and a phone keeps the dock of five at the foot of the screen. Every page keeps its address.
- **The front page.** It opens on the scope: a round map of the tokens that lead the Trending order, each a dot on the ring for how far along it is. A panel beside it shows one token, with its price drawn round a small dial. Under them are four totals, three with an arc that shows a share. The list follows as before, with its three layouts, orders, search and pages. A card now shows its progress as a ring that closes.
- **Type.** Titles and the figures a page is about are set in Unbounded, everything that is read in Instrument Sans, addresses and keys in IBM Plex Mono. All three are served from the site.
- **Artwork.** A token's picture is the one thing with colours of its own. In a list (the market, the panel beside the scope, the analytics page, the Rings table) it is black and white and takes its colours back under the pointer. A token's own page and a wallet's holdings show it in colour.
- **Gone.** The Ember hero and its first-visit intro, and the strip of tickers under the header. The scope shows the same tokens.

The quantum-safe notice wears the new look and says exactly what it said. Its version is the same, so nobody who accepted it is asked again.

## Where every figure on the front page comes from

Nothing on the page is a sample. Each total and each field of the panel starts as a dash and is filled from the server's answer; `tests/orbit.test.ts` holds the page to that.

| On the page | Read from |
| --- | --- |
| Which tokens are on the scope | `/api/tokens?page=1&sort=hot`: the first page of the Trending order, up to 24 tokens. While the list shows that page its own answer is used, every 15 seconds. On any other page, order or search the scope asks for it itself, once a minute. |
| The ring a dot is on | The token's `stage`, `progress` and `createdAt`: launched in the last 24 hours, on its curve, past 80% of it, graduated or migrating. A curve that is nearly full is on that ring however new it is. |
| How large a dot is | Its place in that order. The most traded is the largest. |
| Filled, hollow or dim | The sign of `change24h`. Dim is no change, or nothing to compare with yet. |
| Where on its ring a dot stands | A hash of its mint address. It means nothing; it only puts the token where it was last time. |
| The panel | The same token's `marketCap`, `volume24h`, `price`, `stage` and `progress`. The dial is its `spark`, the price points the cards already draw. |
| Tokens launched, graduated, and the arc | `tokens` and `graduated` of `/api/stats`. |
| Traded in 24 hours, since launch, and the arc | `volume24hLamports` over `volumeLamports`. |
| Fees paid by traders, and the arc | `feeLamports` over `volumeLamports`, placed between the lowest fee tier and the highest (2% and 4%). A test holds the page to the tiers in `shared/src/tiers.ts`. |
| Held in curves | `reserveLamports`. A share of nothing, so it has no arc. |

The map turns slowly, a line sweeps round it and a ring leaves each dot as the line crosses it. That is movement only. Neither marks a trade, and the docs page says so.

## What changed

**The look**

- `web/src/orbit.css` (new) replaces `web/src/ember.css` (deleted). It is the last stylesheet the shell loads and redraws the system under it: its own values for the tokens, the shell, the shared pieces, and the front page's drawings. Every animation it starts is stopped in one block at the end of the file under `prefers-reduced-motion`.
- `web/src/style.css`, `app.css`, `market.css`, `rings.css`, `walletpop.css`, `ghost.css`, `docs.css`, `extras.css`, `swap.css`, `pay.css` and `native-markets.css`: every colour that was written out is now a token, so a tint reaches every rule. White and black became `var(--white)` and `var(--black)`; a grey became the nearest grey of the system; white thinned out became one of seven ink strengths (`--ink-04` to `--ink-80`, defined in `style.css` and again for each tint). Only black at some strength is still written out, for a shadow or a veil. The search glass and its clear button are now stencils the ink shows through. No rule was otherwise rewritten.
- `web/src/fonts.css`, `package.json`, `package-lock.json`: `@fontsource-variable/unbounded` and `@fontsource-variable/instrument-sans` (both 5.3.0) come in and `@fontsource-variable/archivo` goes. `@fontsource/ibm-plex-mono` stays.
- `web/src/tint.ts` and `web/src/tint-boot.js` (both new), `web/vite.config.ts`: the tints, and the few lines that set the kept one before the first drawing. The build writes that script into the head of every page as a file from this origin, named after its contents. It also preloads the two faces every page opens with.
- `web/partials/head.html`, `web/public/manifest.webmanifest`: the browser's own colour for the page, `#050506`.

**The shell**

- `web/partials/header.html`: the ten links with their icons as static HTML, the More panel and the tint buttons. Nothing of the shell waits for a script.
- `web/src/ui.ts`: loads `orbit.css`; opens and closes the menu and the More panel; shows and keeps the tint; no longer plays an intro.
- `web/src/icons.ts`: three icons (Analytics, Activity, More).

**The front page**

- `web/index.html`: the scope, the panel, the totals, then the market as it was.
- `web/src/scope.ts` (new): everything the drawings are worked out from, as pure functions: which ring, which angle, how large, where a ticker can be written without crossing a dot or another ticker, the trace of a price round the dial, how much of an arc a share fills.
- `web/src/pages/index.ts`: draws what `scope.ts` returns and fills the totals. A card shows what it showed, with its progress as a ring and its foot as one line; the "Trade" label at its foot is gone, since the whole card is the link. The ticker strip's code is gone.

**Other pages**

- `web/rings.html`, `web/analytics.html`: their headings in Orbit's form.
- `web/docs.html`, `web/token.html`, `web/src/pages/docs.ts`, `rings.ts`, `token.ts`: the titles of empty, loading and failed states in sentence case.
- `web/src/quantum.ts`, `web/src/quantum.css`: class names and styles only. `web/src/quantum-words.ts` is untouched.
- `web/src/modules.ts`: one inline white became the token.
- On the token, swap and pay pages a private balance is a dotted, unfilled chip with its labels in the ink. A menu's arrow is drawn so that it follows the tint, and the native launch page's two bare menus are controls like the rest. All of that is in `orbit.css`.

**Tests and documents**

- `tests/orbit.test.ts` (new, 44 tests): the rings, angles, sizes and tickers of the scope; the dial and the arcs; the tints; the navigation; the stylesheets (no colour written out, every font from this origin, everything that moves by itself stopped under reduced motion); the front page (every place its script fills exists, no figure before the server sends one, the fee arc's ends are the real tiers).
- `tests/quantum.test.ts`: one expectation, for the shell's import line.
- `README.md`, `docs/ARCHITECTURE.md`, `docs/MAINNET_RUNBOOK.md`, `web/src/docs/pages/market.md`: what the look is, how it is built, what to check after a deploy, and what the scope and the totals mean.

`EMBER-UI-UPGRADE.md` is kept as the record of the look this one replaces.

## Run and deploy

Use the Node the repository pins (`.node-version`, 22.22.0) and the original environment. From the repository root:

```sh
npm ci
npm run typecheck
npm test
npm run build
npm start
```

`npm ci` is needed: the font packages changed. No environment variable is added or changed, the server is the same code, and no migration is needed. Use staging, or the `onrender.com` address, before the domain. A page is cached for five minutes, so the new look reaches a returning visitor within that. After a deploy:

1. Open the site in a private window on a desktop. The scope fills the first screen with tokens on it, and the panel beside it names the most traded one.
2. Compare the figures with what you know: the panel's market cap with that token's card in the list, and the fee percentage with what your tiers allow (between 2% and 4%). **Tokens launched** counts the Meteora index, as the old strip did; the count over the list also counts native markets when their index is read.
3. Press the second tint at the foot of the rail and reload. The page comes back in that tint with no flash of the first.
4. Open the site on a phone: heading, scope, panel, totals, list, and the dock of five at the foot.
5. Open a token, the wallet, Swap and Rings, and make one small trade the way you usually check a release.

`docs/MAINNET_RUNBOOK.md` has the same checks in its lists.

## Validation performed

All of it on 4 December 2026, on the tree this archive was made from.

- `npm run typecheck`: exit 0.
- `npm test`: 46 files, 1092 tests passed, 1 skipped. Before this change: 45 files, 1048 passed, 1 skipped. The new file is `tests/orbit.test.ts`.
- The repository's sixteen `markets:*:check` scripts (`node --test`): 205 tests passed and none failed, as before this change.
- `npm run build`: exit 0.
- **The delivered tree on its own.** Extracted into an empty folder under Node 22.22.0: `npm ci`, the type check, the tests and the build, with the same results. Its built pages are, byte for byte, the ones the browser checks below ran on (all 111 built files compared by SHA-256).
- **Chrome 158**, headless: the built site, served by the real server with its real content security policy, behind a stand-in TLS edge, with a made-up market answering `/api`. 96 checks, all passed. The scope draws what the server sent (24 dots, each on the right ring, no two overlapping, no ticker crossing another). Picking a token by pointer, by touch and by the arrows. The map turns, every ticker stays level, and every blip is timed to the sweep. A refresh that changes nothing rebuilds nothing; one that changes a figure updates it; only a token new to the scope makes an entrance. Nothing moves under reduced motion. An empty market and a server that does not answer each say so. The rail, More, the menu and the dock, by pointer and by keyboard. The three tints, before the first drawing, with storage refused, and with nothing left in plain white or black. A picture is black and white in the lists and in colour on a token's own page. 19 page addresses at nine widths from 320 to 1920 pixels: none wider than the screen, the bar always fits, nothing refused by the content policy. The front page asked no other origin for anything, fonts included.
- **WebKit** (WebKitGTK 2.52.6, of the engine family Safari is built on; not Safari), driven over WebDriver against the same build: 24 checks, all passed, and a look at the search field and a menu in two tints.
- **The quantum-safe notice** on this build: the 124 checks of `QUANTUM-SAFE-UPGRADE.md`, all passed.
- **No colour of its own.** 22 page addresses at two widths, every painted colour read back from the browser (text, grounds, edges, shadows, gradients, drawings). In the first tint nothing but the two tint buttons is drawn in a colour. In ice and in amber nothing but the first tint's own button is left in plain grey or white.
- **Nothing unreadable.** The same pages, and then 92 states reached by using them, in each of the three tints: a wallet made and unlocked, the backup screen, Shield, Unshield, Send, the wallet panel, both sides of a trade, the three market layouts, a search with no match, the menus, the docs search, a page that does not exist, a toast, the notice. No text under 3:1 against what is behind it, disabled controls aside.
- **Picture by picture.** 24 pages at two widths, with nothing moving and the clock held, from the build before the colours became tokens and from this one. They differ visibly only where they were meant to (the chip labels, the menu arrows and the two native menus) and where the made-up data differs from one run to the next (addresses on the fees and protocol pages).
- **At rest.** With the front page open and everything on it moving, Chrome's main thread was busy 0.2% of the time, measured over eight seconds. The build before Orbit measured 3.7% the same way.
- **The patch.** `orbit-ui-upgrade.patch` applied to a fresh copy of the quantum-safe archive gives this tree file for file, and `git apply -R` gives that archive back.

Seen and left as they were, both from before this change: Chrome reports a page-to-page dissolve it gave up on as a page error (`Transition was aborted because of invalid state`), and the next page loads as usual; with every kind of browser storage refused, the wallet session code throws once on each page (`web/src/vault.ts`).

## Not verified

- **No deploy.** The changed site has not run on Render. Nothing was pushed to any repository.
- **Real data.** The machine this was built on cannot reach mainnet. Every browser check ran against a made-up market: 24 invented tokens and fixed totals. The pictures delivered with this archive show those invented tokens and figures, not yours. The first thing to do on staging is step 2 above.
- **GHOST Native tokens in the list.** Their cards are read from the chain, which could not be reached, so a native card was never seen in a browser. They use the same card as the rest, the repository's own page checks pass, and their ring badge is now a dotted edge instead of a red one. Look at one on staging.
- **More than one pair token.** The `≈` mark on the totals is the code that was there; it was not seen in a browser.
- **Real artwork.** Pictures were stand-ins served by the test. Artwork from your IPFS gateway was not loaded.
- **Launch, trade, shield and send.** No line that builds, signs or sends a transaction is changed, and no transaction was made. The pages were opened and walked through with a throwaway wallet that holds nothing.
- **Safari and Firefox.** Neither could be installed here. WebKitGTK stands in for Safari's engine but not for Safari or for iOS. No real phone was used: phone sizes were Chrome and WebKit windows of that size.
- **Reduced motion in WebKit.** Checked in Chrome only; the WebKit driver cannot set it.
- **Screen readers.** The scope is hidden from them and the panel says the same in words, with a status line for a token picked by hand. Roles and names were checked from the page's structure. No screen reader was run.
- **Not an audit.** Nobody independent has reviewed this change.

## Left as it was

- **Capitalised labels on the inner pages.** Orbit writes in sentence case, and the front page, the shell and the shared empty, loading and failed states now do. A few hundred small labels typed in capitals in the markup and scripts of the token, wallet, Rings, protocol and native pages (`CURVE LIVE`, `SIZE HIDDEN`, `COPY`) are as they were. Some are held by the repository's own tests. Changing them is a pass of its own.
- **Rules nothing uses any more**: the ticker strip's in `market.css`, and `cinema.css`, which no page loads.

## Release review

- Look at the front page with your own market behind it, on a desk and on a phone. With few tokens the scope is sparse, and with none it says so; decide whether that is the first screen you want on the day you deploy.
- The rail has five places and More has five. If the order of importance is different for you, it is one list in `web/partials/header.html`; a test holds its icons and the script's hooks to it.
- White is the first tint. To open in another, change `DEFAULT_TINT` in `web/src/tint.ts` and the same word in `web/src/tint-boot.js`; a test holds the two together.
- Read `web/src/docs/pages/market.md` once. It tells visitors what the scope and the totals mean.
- Launch, trade, wallet and Rings flows are untouched by this change. Run your usual checks on them all the same.
- `RELEASE` is still `v41`. If you stamp site updates, raise it in `shared/src/constants.ts`; a test holds the footer to it.

## Rollback

`orbit-ui-upgrade.patch`, delivered with this archive, is this change as one file against the quantum-safe archive. `git apply -R orbit-ui-upgrade.patch`, then `npm ci`, build and deploy, puts the Ember look back with the notice still in place.

By hand: delete the five new files (`web/src/orbit.css`, `web/src/scope.ts`, `web/src/tint.ts`, `web/src/tint-boot.js`, `tests/orbit.test.ts`) and this note, and restore from the quantum-safe archive `web/src/ember.css` and the thirty-seven changed files: `package.json`, `package-lock.json`, `README.md`, `docs/ARCHITECTURE.md`, `docs/MAINNET_RUNBOOK.md`, `tests/quantum.test.ts`, `web/vite.config.ts`, `web/index.html`, `web/analytics.html`, `web/rings.html`, `web/docs.html`, `web/token.html`, `web/partials/head.html`, `web/partials/header.html`, `web/public/manifest.webmanifest`, `web/src/docs/pages/market.md`, and under `web/src/`: `ui.ts`, `icons.ts`, `modules.ts`, `quantum.ts`, `quantum.css`, `fonts.css`, `style.css`, `app.css`, `market.css`, `rings.css`, `walletpop.css`, `ghost.css`, `docs.css`, `extras.css`, `swap.css`, `pay.css`, `native-markets.css`, `pages/index.ts`, `pages/docs.ts`, `pages/rings.ts` and `pages/token.ts`.

A tint left in a visitor's browser is one small line of storage that nothing else reads.
