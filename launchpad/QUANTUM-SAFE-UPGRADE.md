# Quantum-safe key exchange — the notice, the read-back and the docs

This is an update to the uploaded v41 repository (commit `88c94880`). It is **not a new protocol release**, and it switches no cryptography on. The site's hosting edge already agrees a hybrid, quantum-safe key exchange with every browser that offers one. What this update adds is that the site says so to each visitor, precisely, before they use it; shows each visitor how their own connection was keyed; and reads back how the server's own connections are keyed.

The on-chain programs, deployment records, transaction construction, signing, wallet storage, existing backend routes, fee rules, privacy semantics, content security policy, fonts, artwork, package versions and `RELEASE` (v41) are unchanged. No dependency is added. Nothing was deployed and nothing was pushed.

## What it is

`X25519MLKEM768` is the hybrid key exchange of TLS 1.3: X25519, which the web has used for years, together with ML-KEM-768, which NIST standardised in 2024 as FIPS 203. Both results go into the connection's key, so both would have to be broken to read the connection. Encrypted traffic can be recorded today and kept until a quantum computer can break X25519. A connection keyed with the hybrid is built to stay closed then too.

The hosting edge does this (Cloudflare's, through which a Render web service is reached), for a browser that offers it: current Chrome, Edge, Brave, Opera and Firefox, and Safari from version 26. Nothing in this repository switches it on or off.

Read from outside on 4 December 2026:

| Address | `tls` | `kex` |
| --- | --- | --- |
| `https://privacycash.fun/cdn-cgi/trace` | `TLSv1.3` | `X25519MLKEM768` |
| `https://mainnet.helius-rpc.com/cdn-cgi/trace` | `TLSv1.3` | `X25519MLKEM768` |

Those two lines are one client's connections on one day. They show that both edges have the hybrid. They say nothing about any visitor's connection, which is why the notice reads each visitor's own.

## What it protects, and what it does not

| | With the hybrid |
| --- | --- |
| A recording of a visitor's connection to the site, opened years from now: which pages and tokens, which wallet addresses the browser asked about, what the relay carried to Solana and to Rings | built to stay closed |
| That a network address connected to the site, when, and how much data moved | visible, as before |
| A wallet's signatures. Solana accepts Ed25519, which a large enough quantum computer could forge | not covered. For the Solana network to change |
| What Rings hides on chain | not covered. That is the cryptography of Solana Privacy Rings, and this project makes no claim about it |
| The rest of the way. The visitor's connection ends at the edge. From the edge to this server is a connection between Cloudflare and Render; from this server to Helius is one the server opens itself | not covered by the visitor's key exchange. The first cannot be read from here and nothing is said about it. The second is read back by the server and reported |
| What this server, the hosting edge and Helius see | the same as before |
| The site's certificate, which is signed the ordinary way | not covered. A recording cannot use that later; somebody with a quantum computer at the moment of connecting could |
| A visitor's device: malware, an extension, a copy of the site at another address | not covered |

The site therefore says "quantum-safe key exchange", of a connection, and never "quantum-proof" of anything. `docs/PRIVACY_MODEL.md`, section 6, has the words to use and to avoid, and the tests fail a notice or a docs page that promises more.

## What changed

**The notice, in the browser**

- `web/src/quantum.ts` (new): on a first visit every page opens a modal notice. Escape and a press outside do not close it. Accept stays off until the text has been scrolled to its end and the box ticked. Leave takes the tab to an empty page. The first box is a reading: one request to this site's own `/cdn-cgi/trace`, from which the key exchange and the protocol of that visitor's connection are shown. "In use" is written only for a name the code knows to be a hybrid, "Not in use" only for one it knows to be ordinary, and anything else is "Not read". The acceptance is one line in the visitor's browser (`pcf.quantum.notice`: the date of the words, and when); nothing is sent to the server. The footer's link opens the notice again, with a Close button.
- `web/src/quantum-words.ts` (new): every word of the notice, apart from the page so it can be tested. `NOTICE_VERSION` is the date of the words; raising it asks every visitor again.
- `web/src/quantum.css` (new): the frame, in the site's own tokens. A centred dialog on a desk, a sheet from the foot of the screen on a phone. Motion stops under `prefers-reduced-motion`.
- `web/src/ui.ts`: `initShell` starts the notice on every page, inside a `try` so that a notice that cannot be drawn does not take the page with it. On a first visit to the market the intro animation waits for the next visit.
- `web/partials/footer.html`: the link "Quantum-safe key exchange". Without a script it leads to the docs page.

**The docs the site serves**

- `web/src/docs/pages/quantum-safe-key-exchange.md` (new) and `web/src/docs/content.ts`: the page "The connection to this site", under Privacy. It says of a recording exactly what the notice says, and a test holds the two together.
- `web/src/docs/pages/faq.md`, `risks.md`, `keys-and-proofs.md` and `web/protocol.html`: one short entry each, conditional on the browser offering the hybrid, linking to that page.
- `web/src/docs/vars.ts`: `{{upstream_kex_sentence}}`, which states how the server's connection to Helius is keyed from what the server read back, and says so when it has no reading.

**Shared**

- `shared/src/quantum.ts` (new): the one place that knows which key exchange names are quantum-safe (the three TLS 1.3 hybrids, by name and by registry number), which are ordinary, and that an unknown name is neither. It also reads the edge's trace. It touches no network.
- `shared/src/api.ts`: `transport` in the status response, optional, so an older server's answer still fits.

**The server and the operator's scripts**

- `server/src/transport.ts` (new): once the server is listening, and every six hours, it opens a TLS connection to each service it calls (Helius, the prover's policy host, Jupiter and Pinata when set up), sends nothing, and reads which key exchange was agreed. Each reading is one line in the log beginning `transport:`, written again only when it changes, and is in `/api/status` under `transport` without host names.
- `server/src/env.ts`, `server/src/index.ts`: `QUANTUM_SAFE_UPSTREAM=YES`, off unless set. With it the process offers the hybrid key exchanges and nothing else on every connection it opens, so a service without one cannot be reached at all. On a Node that cannot offer a hybrid it stops the server at start with the reason.
- `ops/quantum.ts` (new) and `package.json`: `npm run quantum:check [host ...]`, which reads the site's own address and every service from the operator's computer and prints a `✓` where a quantum-safe key exchange was agreed.
- `ops/doctor.ts`: the same readings as a section of the doctor. They warn; they never fail it.

**Tests and repository documents**

- `tests/quantum.test.ts`, `tests/tls-fixture.ts` (new): the names, the trace, the notice's words and their limits, what is stored, the wiring into every page, the docs page, the setting, the log lines, and real TLS handshakes against local servers that offer exactly one key exchange. The fixture builds its certificate in memory, so no key file is added to the repository.
- `README.md`, `docs/PRIVACY_MODEL.md` (section 5 "The connection to this site", and section 6), `docs/ARCHITECTURE.md` (Transport, The notice), `docs/DEPLOY_RENDER.md` (step 8, the `transport:` lines in step 4, one row in step 3), and a comment in `render.yaml`. No setting is added to `render.yaml`.

## Run and deploy

Use the Node the repository pins (`.node-version`, 22.22.0) and the original environment. From the repository root:

```sh
npm ci
npm run typecheck
npm test
npm run build
npm run quantum:check        # reads, from your computer, how the site and its services are keyed
npm start
```

No environment variable has to be added or changed, and no migration is needed. Use staging, or the `onrender.com` address, before the domain. After a deploy:

1. Open the site in a browser that has not been there. The notice opens. In a current Chrome, Edge or Firefox its first box should say **In use** and `X25519MLKEM768`.
2. Read the service's log for the lines that begin `transport:` (`docs/DEPLOY_RENDER.md`, step 4).
3. Open `/api/status` and find `transport`.

**Every visitor is stopped once.** That is the point of the change, and it is also its cost: a returning visitor meets the notice on their next visit, in each browser, and again whenever `NOTICE_VERSION` is raised.

**`QUANTUM_SAFE_UPSTREAM` stays unset** until `npm run quantum:check` shows a `✓` for every service and the server's own `transport:` lines agree. Set to `YES` with a service that has no hybrid, that service cannot be reached: without Helius the site has no chain, without the prover's policy host nothing that needs a proof can be sent, without Pinata nothing can be launched. `docs/DEPLOY_RENDER.md`, step 8, has the order to do it in.

The archive holds no `.env.example`. If your working copy has one, add:

```sh
# YES makes the server refuse every service that offers no quantum-safe key exchange.
# A service it refuses cannot be reached at all. Read docs/DEPLOY_RENDER.md, step 8, first.
# QUANTUM_SAFE_UPSTREAM=YES
```

## Validation performed

All of it on 4 December 2026, on the working copy this archive was made from.

- `npm run typecheck`: exit 0.
- `npm test`: 45 files, 1048 tests passed, 1 skipped. The original archive: 44 files, 1005 passed. The new file is `tests/quantum.test.ts`, with 44 tests; the one skipped is the test for a Node that cannot offer the hybrid.
- `npm run build`: exit 0.
- **The delivered tree on its own.** Extracted into an empty folder under Node 22.22.0: `npm ci`, the type check, the tests and the build, with the same results.
- `tests/quantum.test.ts` under five more Node versions. 22.22.0 (the pinned one, OpenSSL 3.5.4), 22.20.0 and 24.23.0: 43 passed, 1 skipped. 22.19.0 and 22.13.0 (OpenSSL 3.0, no hybrid): 38 passed, 6 skipped, the six being the tests that need a hybrid.
- **Real handshakes, in the tests.** Local TLS servers that each offer exactly one key exchange: `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024` and X25519, a server that has the hybrid and chooses X25519, and a port where nothing answers. Each is read back by its right name, nothing is guessed, and with `QUANTUM_SAFE_UPSTREAM` in force the server without a hybrid is refused.
- **Another TLS implementation.** Go 1.24.7 `crypto/tls` servers offering only `X25519MLKEM768`, only X25519 and only P-256, read by `npm run quantum:check` under Node 22.22.0: `✓`, `✗`, `✗`, each by its right name.
- **The process-wide setting.** Under Node 22.22.0 with the hybrids alone on offer, `fetch`, `https.get` (the global agent and a keep-alive one) and `tls.connect` all reached the hybrid-only server and were all refused by the X25519-only and P-256-only ones. Without the setting, all three servers were reached, and the hybrid-only one shows that this Node offers the hybrid by default.
- **The built server.** Under Node 22.22.0 against stand-in services: the `transport:` lines as the deploy guide quotes them; with `QUANTUM_SAFE_UPSTREAM=YES`, the service without a hybrid named as unreachable and the others read; a host the operator set never written out. Under Node 22.13.0: the line saying it cannot offer a hybrid, and with the setting, `Configuration error: QUANTUM_SAFE_UPSTREAM=YES needs Node 22.20 or newer`.
- **Chrome 158**, headless: the built site, served by the real server (under Node 22.22.0) with its real content security policy, behind a stand-in TLS edge that serves a truthful trace of each connection. 124 checks, all passed. The notice opens on a first visit and is modal. Chrome really agreed `X25519MLKEM768` with an edge that offers nothing else, and the box said so. With an X25519-only edge it said **Not in use**. With TLS 1.2, an edge with no trace, plain http and an edge that answers late, it said what was true and claimed nothing. Escape, a press outside and a script's `close()` do not dismiss it. Accept needs the end of the text and the tick. The keyboard alone gets through it and never reaches the page behind. All 18 page addresses ask. Accepting in one tab releases another. A browser with storage refused can still get in. Leave empties the tab. The footer's link reopens it with the date of acceptance. Nothing moves under reduced motion. Nine window sizes from 320×568 to 1920×1080: nothing cut off, the buttons always reachable.
- **WebKit** (WebKitGTK 2.52.6, of the engine family Safari is built on; not Safari), driven over WebDriver against the same build. 32 checks, all passed: opening, modality, the reading (X25519: this WebKit's TLS library has no hybrid), Escape, the end of the text, tick and accept, what is stored, not asking again, the footer's link, the keyboard alone, three narrow or short windows, a page that carries the SDKs, and Leave.
- **nginx.** The line in `docs/DEPLOY_RENDER.md`, under nginx 1.24.0: it answers `{"kex":"X25519","tls":"TLSv1.3"}`, and Chrome through that nginx showed **Not in use** and `X25519`. That nginx is built on OpenSSL 3.0, so only the ordinary case was seen.
- **The rollback of the notice alone** (below) was tried: with `web/src/ui.ts` restored, the type check and the build pass, no bundle contains the notice, and exactly the one test named there fails.
- **The patch.** `quantum-safe-upgrade.patch` applied to a fresh copy of the original archive gives this tree file for file, and `git apply -R` gives the original back.
- **The live edges**, read from outside, as the table at the top says.

Seen and left as it was: with every kind of browser storage refused, the site's existing wallet session code throws once on each page when it reads `pcf.session.seed` (`web/src/vault.ts`). It did before this change. The notice's own reads are guarded, and a visitor in that state can still accept and get in.

## Not verified

- **No deploy.** The changed site has not run on Render. Nothing was pushed to any repository, and no production setting was touched.
- **The real server's own connections.** The machine this was built on cannot reach Helius, Jupiter, Pinata or the prover's policy host, so the `transport:` lines were seen only against stand-in services. Helius's edge has the hybrid (read from outside, above). The prover's policy host is a CloudFront address, and AWS documents `X25519MLKEM768` for CloudFront; it was not read. Jupiter (`api.jup.ag`) and Pinata (`api.pinata.cloud`) were not read at all. `npm run quantum:check` on your computer and the `transport:` lines on the deployed server are the readings to trust. Do not set `QUANTUM_SAFE_UPSTREAM=YES` before both.
- **The trace at the `onrender.com` address.** `/cdn-cgi/trace` was read at `privacycash.fun`. Whether the service's `onrender.com` address serves it was not checked. If it does not, the notice there says **Not read**.
- **Safari and Firefox.** Neither could be installed here. Chrome was run, and WebKitGTK stands in for Safari's engine but not for Safari, for iOS or for Apple's TLS library. No real phone was used: phone sizes were Chrome and WebKit windows of that size.
- **Which browsers offer the hybrid** is taken from the vendors' own release notes (Chrome and Edge 131, Firefox 132, Safari 26), not from tests here, apart from Chrome 158.
- **Screen readers.** Roles, names and focus order are set and were checked from the page's own structure. No screen reader was run.
- **nginx with a hybrid.** Not seen: it needs an nginx built on OpenSSL 3.5 or newer.
- **`npm run doctor`.** Without mainnet it stops at its first check. Its new section was run on its own, with the same code, against the stand-in services.
- **Not an audit.** Nobody independent has reviewed this change. The cryptography behind it (ML-KEM, the hybrid) is implemented by the edge, by the browsers and by OpenSSL. This repository reads names back and implements none of it.

## Release review

- Read the notice once as a visitor would, on a desk and on a phone. Every sentence in it is a statement the site is making to its users; `web/src/quantum-words.ts` is the only place they are written.
- Decide whether stopping every visitor once is what you want on the day you deploy. It is the requested behaviour, and it reaches returning visitors too.
- The docs page names the hosting: the edge as Cloudflare's, and the connection behind it as one between Cloudflare and Render. The first is what the live site's edge shows today; the second follows from this repository's own deploy guide. If the site moves, change `web/src/docs/pages/quantum-safe-key-exchange.md` and the two documents under `docs/` that say the same.
- Confirm on the deployed site that the first box reads **In use** in a current browser and **Not in use** in one that does not offer the hybrid, and that a browser with storage blocked can still get in.
- Confirm the `transport:` lines in the log, and `transport` in `/api/status`, before considering `QUANTUM_SAFE_UPSTREAM`.
- Launch, trade, wallet and Rings flows are untouched by this change. Run your usual checks on them all the same, behind the notice.
- `RELEASE` is still `v41`. If you stamp site updates, raise it in `shared/src/constants.ts`; a test holds the footer to it.

## Rollback

To stop asking and keep everything else: restore `web/src/ui.ts` from the original archive, then build and deploy. The footer's link then leads to the docs page, and the server-side reading carries on. One test holds the shell to starting the notice (`the notice on the site › is started by the shell every page runs`). It fails from then on, as it should, until the notice is put back or that test is taken out with it.

To remove the change entirely: delete the nine new files (`shared/src/quantum.ts`, `server/src/transport.ts`, `ops/quantum.ts`, `web/src/quantum.ts`, `web/src/quantum-words.ts`, `web/src/quantum.css`, `web/src/docs/pages/quantum-safe-key-exchange.md`, `tests/quantum.test.ts`, `tests/tls-fixture.ts`) and this note, and restore the eighteen changed files from the original archive: `package.json`, `render.yaml`, `README.md`, `docs/ARCHITECTURE.md`, `docs/DEPLOY_RENDER.md`, `docs/PRIVACY_MODEL.md`, `ops/doctor.ts`, `server/src/env.ts`, `server/src/index.ts`, `shared/src/api.ts`, `web/partials/footer.html`, `web/protocol.html`, `web/src/ui.ts`, `web/src/docs/content.ts`, `web/src/docs/vars.ts`, and `faq.md`, `keys-and-proofs.md` and `risks.md` in `web/src/docs/pages/`. `quantum-safe-upgrade.patch`, delivered with this archive, is the same change as one file: `git apply -R quantum-safe-upgrade.patch` takes it out.

`QUANTUM_SAFE_UPSTREAM`, if it was set, is removed in the service's Environment page. An acceptance left in a visitor's browser is one small line of storage that nothing else reads.
