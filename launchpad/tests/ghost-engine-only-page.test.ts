/**
 * This site with the GHOST engine as its one way to launch, in a real
 * browser, on a ledger.
 *
 * The other test in a browser presses the engine's page beside the site as
 * it was. This one presses the site as `GHOST_ENGINE_ONLY=YES` makes it: a
 * build made for the setting, and in front of its pages and of its API what
 * the server puts there with the setting on (`server/src/ghost-engine-only.ts`).
 * A visitor comes to the front page, which is the engine's markets with the
 * platform's token still shown; goes to the launch form at `/create`, which
 * is closed, because the ring of this ledger is registered and not yet
 * activated, and says so; it sends nothing, and stays closed when the page
 * asks again; the ring is activated, and the form opens by itself, with
 * nothing pressed; the visitor makes
 * a wallet, launches, and is led to the market the launch opened; buys
 * there; and finds the market in the list of the front page, whose row
 * leads back to it. The two pages that are closed lead to the front page,
 * the pages of the native markets that are left are still served, and
 * what a launch on a Meteora curve asked of this server is refused in
 * words.
 *
 * Every press is the browser's own pointer, as in the other test, and the
 * notice this site puts over its pages is read and accepted first. Three
 * of the presses follow a link from one page of this site to another,
 * which the other test never does. This site's style sheet asks the
 * browser for a dissolve between pages (`@view-transition` in
 * `web/src/ghost.css`). A browser decides on that when it reaches the body
 * of the new page, and where the style sheet has not arrived by then it
 * gives the dissolve up and leaves a rejection of its own uncaught:
 * "Transition was aborted because of invalid state". No script of a page
 * makes it, and it was seen between two pages of this site that have
 * nothing to do with the engine as often as between the engine's. So this
 * test counts it, says how often it saw it, and does not take it for an
 * error of a page. Behind
 * the pages stand this site's relay to the ledger, its routes to the engine
 * and to the list, the service, and a local validator; every answer carries
 * the headers this site's server sets.
 *
 * One thing is the test's own: what this site's list says of the kept
 * token. That list is this server's database of tokens launched on Meteora
 * curves, read from a mainnet node, and no local ledger has either. So the
 * route `/api/tokens` of this stand answers for the kept token with one row
 * written here, in the shape the site's own route answers in, and for no
 * other token. The front page is shown to draw that row; that the site's
 * database lists the kept tokens and no other is held on paper
 * (`ghost-engine-only.test.ts`).
 *
 * It runs only where `GHOST_ENGINE_RUN` names the run,
 * `GHOST_ENGINE_ONLY_LEDGER` a validator started anew from it whose pool
 * lets anybody add a token, `GHOST_ENGINE_SERVICE` the service's program,
 * `GHOST_ENGINE_RELATION` and `GHOST_ENGINE_REFUND` the two relations,
 * `GHOST_ENGINE_ONLY_HOME` a folder this test may fill,
 * `GHOST_ENGINE_PROVER` the pool's prover, `GHOST_ENGINE_ONLY_WEB` the site
 * as `GHOST_ENGINE_ONLY=YES npm run build:web` made it, and where a browser
 * is found. Where `GHOST_ENGINE_ONLY_RECORD` names a file, the transactions
 * the wallet of the tab is named in are written to it. Where
 * `GHOST_ENGINE_ONLY_PICTURES` names a folder, three pictures are written
 * into it: the launch form when the launch is done, the market when it has
 * paid, and the front page with the market in its list. No test looks at
 * them: they are there for somebody to look at.
 */
import { appendFileSync, existsSync, mkdirSync, writeFileSync } from 'node:fs';
import type { Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { join } from 'node:path';
import { AccountRole, type Address } from '@solana/kit';
import express from 'express';
import { afterAll, describe, expect, it } from 'vitest';
import type { AppEnv } from '../server/src/env.js';
import { PLATFORM_TOKEN, builtFor, engineOnlyApi, engineOnlyPages, readEngineOnly } from '../server/src/ghost-engine-only.js';
import { RateLimiter, securityHeaders } from '../server/src/http.js';
import { proxyRouter } from '../server/src/proxy.js';
import { land } from '../shared/src/ghost-engine/flows.js';
import { readMarketAccount } from '../shared/src/ghost-engine/markets.js';
import { anybodyMayAddATokenToThePool, poolConfigAddress } from '../shared/src/ghost-engine/mint.js';
import { marketAddress } from '../shared/src/ghost-engine/order.js';
import { ENGINE_FACTS } from '../web/src/ghost-engine-footer.js';
import { type Browser, type BrowserPage, browserProgram, letIn, startBrowser } from './ghost-engine-browser.js';
import { listedOn } from './ghost-engine-listed.js';
import { RUN } from './ghost-engine-run.js';
import { type Stand, standUp } from './ghost-engine-stand.js';

const LEDGER: string | undefined = process.env['GHOST_ENGINE_ONLY_LEDGER'] || undefined;
const SERVICE: string | undefined = process.env['GHOST_ENGINE_SERVICE'] || undefined;
const RELATION: string | undefined = process.env['GHOST_ENGINE_RELATION'] || undefined;
const REFUND: string | undefined = process.env['GHOST_ENGINE_REFUND'] || undefined;
const HOME: string | undefined = process.env['GHOST_ENGINE_ONLY_HOME'] || undefined;
const PROVER: string | undefined = process.env['GHOST_ENGINE_PROVER'] || undefined;
const WEB: string | undefined = process.env['GHOST_ENGINE_ONLY_WEB'] || undefined;
const RECORD: string | undefined = process.env['GHOST_ENGINE_ONLY_RECORD'] || undefined;
const PICTURES: string | undefined = process.env['GHOST_ENGINE_ONLY_PICTURES'] || undefined;
const PROGRAM: string | undefined = browserProgram();
const ALL = Boolean(RUN && LEDGER && SERVICE && RELATION && REFUND && HOME && PROVER && WEB && PROGRAM);
const NOT_ALL = 'the run, a validator started from it whose pool lets anybody add a token, the service built from it, the two relations, a folder for the service, the pool\'s prover, the site as a build for the engine alone made it, and a browser';

/** What the visitor types as a passphrase: a test's, on a ledger of a test. */
const PASSPHRASE = 'a passphrase for a local test 66';
/** What is launched from the form. */
const NAME = 'Engine Dog';
const SYMBOL = 'EDOG';
const LINK = 'https://example.org/engine-dog';
/** What the wallet of the tab is given from the ledger, in lamports. */
const FUNDED = 5_000_000_000n;
/** What this stand's list says of the kept token: one row, in the shape the site's own route answers in. */
const KEPT_ROW = { mint: PLATFORM_TOKEN, symbol: 'PRV', name: 'The platform token of a test', stage: 'graduated', price: '0.0000123', pair: { id: 'SOL', symbol: 'SOL', mint: 'So11111111111111111111111111111111111111112', decimals: 9 } };
const ADDRESS = /^[1-9A-HJ-NP-Za-km-z]{32,44}$/;
/**
 * What a page says of this ledger while its ring waits, and when it is active. A validator that is started with a
 * program writes down the address of all zeros as the one that may replace it, and slot 0: the page says what the
 * ledger says.
 */
const STAGE_WAITING =
  'The engine\'s program is on the ledger and its ring is registered with the shielded pool. The ring waits to be activated by whoever governs the pool: until then the pool refuses everything in it, and nothing can be launched. It has not been audited. Whoever holds the right to replace its program can replace it with any other, and with that take what its markets hold; the program was deployed, or last replaced, in slot 0.';
const STAGE_ACTIVE = 'The engine\'s program is on the ledger and its ring is active: tokens can be launched and traded. It has not been audited. Whoever holds the right to replace its program can replace it with any other, and with that take what its markets hold; the program was deployed, or last replaced, in slot 0.';
/** What the line of a launch form says: as it was built, while the ring waits, and when the form opens after it had to wait. */
const FORM_BUILT = 'Three transactions, each signed by you alone.';
const FORM_WAITING = 'The engine\'s ring waits to be activated, and nothing can be launched until it is. This form opens by itself when it is.';
const FORM_OPENED = 'The engine\'s ring is active: a launch can be sent. Three transactions, each signed by you alone.';
/** Whether the button of the launch form is off, and what the form is marked with. */
const FORM_IS = `[document.querySelector('#engine-launch').disabled, document.querySelector('#engine-launch-form').getAttribute('data-launch')]`;
/** Where each of the four steps of a launch stands, in the summary beside the form. */
const STEPS_ARE = `[...document.querySelectorAll('#engine-launch-steps li')].map((step) => step.getAttribute('data-state'))`;
/** A card of the front page: of a market of the engine, and of a token kept from before it. */
const ENGINE_CARD = '#home-cards li[data-kind="engine"]';
const KEPT_CARD = '#home-cards li[data-kind="kept"]';
/** How many presses of this file follow a link from one page of this site to another. */
const LINKS_FOLLOWED = 3;
/** The browser's own word that it gave up the dissolve between two pages (see the head of this file). */
const gaveUpTheDissolve = (line: string): boolean => line.startsWith('Uncaught (in promise)') && /\btransition\b/i.test(line) && /\b(aborted|skipped)\b/.test(line);

describe.skipIf(!ALL)('this site with the engine alone, in a browser, on a ledger', () => {
  let stand: Stand | undefined;
  let site: Server | undefined;
  let browser: Browser | undefined;
  let page: BrowserPage | undefined;
  let origin = '';
  let wallet = '';
  let mint = '';
  let estimated = '';
  /** How many seconds after the ring was activated the launch form opened by itself. */
  let openedAfter = 0;
  /** How often a page asked this site where the engine stands. */
  let standingAsked = 0;
  let reached = 0;
  const cameAfter = (step: number): { s: Stand; p: BrowserPage } => {
    expect(reached, 'an earlier step of this file did not get through').toBe(step);
    if (!stand || !page) throw new Error('the stand or the browser is not up');
    return { s: stand, p: page };
  };
  const picture = async (p: BrowserPage, name: string): Promise<void> => {
    if (!PICTURES) return;
    mkdirSync(PICTURES, { recursive: true });
    writeFileSync(join(PICTURES, name), await p.picture());
  };
  /** What the server's own code said as it was put in front of the pages: nothing, for a build made for the setting. */
  const said: string[] = [];
  const relayed = new Map<string, number>();
  afterAll(async () => {
    await browser?.close();
    await new Promise<void>((resolve) => (site ? site.close(() => resolve()) : resolve()));
    await stand?.stop();
  });

  it('stands on a ledger with the service beside it, and this site in front of both as a build for the engine alone made it, with the switch on', async () => {
    expect(reached).toBe(0);
    // The build was made for the setting: it has the engine's two pages, and its foot carries the mark.
    expect(builtFor(WEB ?? ''), 'the site was not built with GHOST_ENGINE_ONLY=YES').toEqual({ pages: true, marked: true });
    expect(existsSync(join(WEB ?? '', 'wallet.html')) && existsSync(join(WEB ?? '', 'create.html')) && existsSync(join(WEB ?? '', 'native-launch.html'))).toBe(true);
    // The ring is registered and left waiting: it is activated further down, while the launch form is on the screen.
    stand = await standUp({ run: RUN ?? '', ledger: LEDGER ?? '', service: SERVICE ?? '', relation: RELATION ?? '', refund: REFUND ?? '', home: HOME ?? '', stepSlots: 8, digits: 3, prover: PROVER ?? '', ring: 'registered' });
    const config = await stand.data(await poolConfigAddress());
    expect(config && anybodyMayAddATokenToThePool(config)).toBe(true);
    const s = stand;
    // The setting, as the server reads it from its environment: on, and nothing named, so the platform's token is kept.
    const here = readEngineOnly({ GHOST_ENGINE_ONLY: 'YES' });
    expect(here).toEqual({ engineOnly: true, kept: [PLATFORM_TOKEN] });
    const app = express();
    app.use(securityHeaders);
    // What the server puts in front of its API with the setting on, before every other route.
    app.use('/api', engineOnlyApi(here));
    app.post('/api/helius', express.json({ limit: '256kb', type: () => true }), (request, _response, next) => {
      for (const call of Array.isArray(request.body) ? request.body : [request.body]) {
        const method = String((call as { method?: unknown } | null)?.method ?? '');
        relayed.set(method, (relayed.get(method) ?? 0) + 1);
      }
      next();
    });
    app.use('/api', proxyRouter({ heliusRpcUrl: LEDGER, heliusSprUrl: undefined, proofsPerMinutePerIp: 10, proofsDailyLimit: 1_000 } as unknown as AppEnv, new RateLimiter()));
    app.use('/api/ghost-engine', express.text({ type: '*/*', limit: '64kb' }), async (request, response) => {
      if (request.url.split('?')[0] === '/standing') standingAsked += 1;
      const answer = await fetch(`${s.url}${request.url}`, {
        method: request.method,
        headers: { 'content-type': 'application/json', accept: 'application/json' },
        ...(request.method === 'POST' ? { body: typeof request.body === 'string' ? request.body : '' } : {}),
      });
      response.status(answer.status).type('application/json').send(await answer.text());
    });
    // The test's own: what the site's list of tokens says of the kept token, and of no other (see the head of this file).
    app.get('/api/tokens', (request, response) => {
      const mints = String(request.query['mints'] ?? '').split(',');
      response.json({ tokens: mints.includes(PLATFORM_TOKEN) ? [KEPT_ROW] : [] });
    });
    app.use('/api', (_request, response) => response.status(404).json({ error: { code: 'NOT_FOUND', message: 'not on this stand' } }));
    // What the server puts in front of its pages with the setting on, before the files of the build.
    app.use(engineOnlyPages(here, WEB ?? '', (line) => said.push(line)));
    app.use(express.static(WEB ?? '', { extensions: ['html'], index: 'index.html' }));
    site = app.listen(0, '127.0.0.1');
    await new Promise<void>((resolve, reject) => {
      site?.once('listening', resolve);
      site?.once('error', reject);
    });
    origin = `http://127.0.0.1:${(site.address() as AddressInfo).port}`;
    expect(said, 'the server had something to say of the build').toEqual([]);
    browser = await startBrowser(PROGRAM ?? '');
    page = await browser.page();
    console.log(`site: the browser is ${browser.version}`);
    reached = 1;
  }, 300_000);

  it('opens the front page: it is the engine\'s markets, with the platform\'s token still shown, no market yet, and a foot that names the engine and no closed way to launch', async () => {
    const { p } = cameAfter(1);
    await p.goto(`${origin}/`);
    expect(await p.until('#home-markets-state', (text) => !text.startsWith('Reading') && text !== 'Not read yet.', 60_000)).toMatch(/^The engine has no market yet\. As of slot \d+\.$/);
    console.log(`site: ${await letIn(p, '#home-markets-again')}`);
    expect(await p.evaluate<string>('document.title')).toBe('Launch and trade tokens on the GHOST engine | privacycash.fun');
    expect(await p.evaluate<string>(`document.querySelector('main h1').textContent`)).toBe('Launch a token. Trade it on its curve.');
    // The platform's token, as this site still shows it: the one card of the page, which leads to the page the token had.
    expect(await p.until('#home-count', (text) => text !== 'Reading…' && text !== 'No token yet', 60_000)).toBe('1 token');
    expect(await p.count(ENGINE_CARD)).toBe(0);
    expect(await p.count(KEPT_CARD)).toBe(1);
    expect([await p.shown('#home-kept-note'), await p.shown('#home-preview'), await p.shown('#home-newest'), await p.shown('#home-empty'), await p.shown('#home-more')]).toEqual([true, false, false, false, false]);
    expect([await p.text(`${KEPT_CARD} .engine-market-symbol`), await p.text(`${KEPT_CARD} .engine-market-name`), await p.text(`${KEPT_CARD} .pad-badge`), await p.text(`${KEPT_CARD} .engine-market-state`), await p.text(`${KEPT_CARD} .engine-market-price`), await p.text(`${KEPT_CARD} .engine-market-mint`)]).toEqual([
      'PRV',
      KEPT_ROW.name,
      'Meteora pool',
      'In a Meteora pool: its curve is complete',
      '0.0000123 SOL a token',
      PLATFORM_TOKEN,
    ]);
    expect(await p.evaluate<string | null>(`document.querySelector('${KEPT_CARD} a.engine-market-show').getAttribute('href')`)).toBe(`/token?mint=${PLATFORM_TOKEN}`);
    // Its curve is complete: every step of the card is lit. What it is worth, this stand's list does not say, and the card makes nothing up.
    expect(await p.evaluate<[number, number]>(`[document.querySelectorAll('${KEPT_CARD} .pad-meter i').length, document.querySelectorAll('${KEPT_CARD} .pad-meter i.on').length]`)).toEqual([20, 20]);
    expect([await p.text(`${KEPT_CARD} .pad-meter-words`), await p.text(`${KEPT_CARD} .pad-card-value b`)]).toEqual(['Curve complete', '—']);
    // The four figures over the cards: one token, none on a curve, one in a pool, and no sum where no token has a figure.
    expect([await p.text('#home-n'), await p.text('#home-on-curve'), await p.text('#home-in-pool'), await p.text('#home-cap')]).toEqual(['1', '0', '1', '—']);
    // No wallet is open in this tab: the card of the wallet says so, and shows no figure.
    expect([await p.evaluate<string | null>(`document.querySelector('#home-wallet').getAttribute('data-state')`), await p.text('#home-wallet-sol'), await p.text('#home-wallet-held')]).toEqual(['none', '—', '—']);
    // The page scrolls as a page does: its document is as wide as the window, and nothing holds it still.
    expect(await p.evaluate<[boolean, string, boolean]>(`[document.documentElement.scrollWidth <= innerWidth, getComputedStyle(document.body).position, /(^| )os( |$)/.test(document.documentElement.className)]`)).toEqual([true, 'static', false]);
    // The foot of the page: the engine's facts, and no link to a page that is closed.
    expect(await p.evaluate<string[]>(`[...document.querySelectorAll('footer .footer-facts li')].map((li) => li.textContent)`)).toEqual([...ENGINE_FACTS]);
    const links = await p.evaluate<string[]>(`[...document.querySelectorAll('footer .footer-links a')].map((a) => a.getAttribute('href'))`);
    expect(links).toContain('/ghost-engine');
    expect(links.filter((href) => /native|ghost-markets/.test(href))).toEqual([]);
    // And the page says where the engine stands on this ledger, in the sentence every page of the engine carries:
    // its program is there, and its ring is registered and waits to be activated.
    expect(await p.until('#engine-stage', (text) => text !== 'The GHOST engine has not been audited.' && !text.includes('is being read'), 60_000)).toBe(STAGE_WAITING);
    reached = 2;
  }, 120_000);

  it('leads from the front page to the launch form at /create, which is the engine\'s and is closed while the ring waits; the ring is activated, the form opens by itself, and asks for a wallet first', async () => {
    const { s, p } = cameAfter(2);
    // The button of the site's own header leads to the same address as the front page's.
    expect(await p.evaluate<number>(`document.querySelectorAll('header a[href="/create"]').length`)).toBeGreaterThan(0);
    await p.press('#home-launch');
    await p.arrived('/create');
    expect(await p.evaluate<string>('document.title')).toBe('Launch a token on the GHOST engine | privacycash.fun');
    expect(await p.evaluate<string>(`document.querySelector('main h1').textContent`)).toBe('Launch a token');
    // No field of the launch on a Meteora curve is here: no image, no description, no pair to price in.
    expect(await p.count('main input[type="file"], main textarea')).toBe(0);
    // Three fields to type in and the three fees a market can have, the middle one chosen.
    expect([await p.count('#engine-launch-form input:not([type="radio"])'), await p.count('#engine-launch-form input[type="radio"][name="bps"]'), await p.count('#engine-launch-form select')]).toEqual([3, 3, 0]);
    expect(await p.evaluate<string>(`new FormData(document.querySelector('#engine-launch-form')).get('bps')`)).toBe('300');
    // The ring of this ledger is registered and not activated: the form is closed, its button is off, and its
    // line says why. The sentence of the page says the same of the engine.
    expect(await p.until('#engine-launch-state', (text) => !text.includes('…') && text !== FORM_BUILT, 60_000)).toBe(FORM_WAITING);
    expect(await p.evaluate<[boolean, string | null]>(FORM_IS)).toEqual([true, 'closed']);
    expect(await p.text('#engine-stage')).toBe(STAGE_WAITING);
    // Nothing is sent from a closed form, however it is submitted: here by a script, as the button cannot be pressed.
    await p.fill('#engine-launch-name', NAME);
    await p.fill('#engine-launch-symbol', SYMBOL);
    await p.evaluate(`document.querySelector('#engine-launch-form').requestSubmit()`);
    await new Promise((resolve) => setTimeout(resolve, 1_500));
    // The four steps of a launch stand beside the form from the start: none of them was begun.
    expect([await p.text('#engine-launch-state'), await p.shown('#engine-launch-steps'), await p.evaluate<string[]>(STEPS_ARE)]).toEqual([FORM_WAITING, true, ['waiting', 'waiting', 'waiting', 'waiting']]);
    // The summary beside the form is drawn from the fields as they are typed.
    expect([await p.text('#launch-preview-name'), await p.text('#launch-preview-symbol'), await p.text('#launch-preview-fee'), await p.text('#launch-fee')]).toEqual([NAME, SYMBOL, '3% fee', '3%']);
    // While its form is closed the page asks again by itself. It is left to ask once more: the ring still waits,
    // and the form stays closed.
    const askedBefore = standingAsked;
    for (let tenths = 0; standingAsked === askedBefore && tenths < 600; tenths++) await new Promise((resolve) => setTimeout(resolve, 100));
    expect(standingAsked, 'the page did not ask again where the engine stands within a minute').toBeGreaterThan(askedBefore);
    await new Promise((resolve) => setTimeout(resolve, 1_000));
    expect([await p.text('#engine-launch-state'), await p.evaluate<[boolean, string | null]>(FORM_IS)]).toEqual([FORM_WAITING, [true, 'closed']]);
    // Whoever governs the pool of this ledger activates the ring: one transaction, the pool's own. The page asks
    // again by itself, and the form opens: nothing is pressed, and the page is not loaded again.
    const before = s.sent();
    await s.activate();
    expect(s.sent()).toBe(before + 1);
    const activated = Date.now();
    expect(await p.until('#engine-launch-state', (text) => text !== FORM_WAITING, 120_000)).toBe(FORM_OPENED);
    openedAfter = Math.round((Date.now() - activated) / 1_000);
    console.log(`site: the launch form opened by itself ${openedAfter} s after the ring was activated`);
    expect(await p.evaluate<[boolean, string | null]>(FORM_IS)).toEqual([false, 'open']);
    expect(await p.text('#engine-stage')).toBe(STAGE_ACTIVE);
    // What was typed while the form was closed is still there. And nothing can be sent without a wallet.
    expect(await p.evaluate<string[]>(`[document.querySelector('#engine-launch-name').value, document.querySelector('#engine-launch-symbol').value]`)).toEqual([NAME, SYMBOL]);
    const untouched = await p.text('#engine-launch-state');
    await p.press('#engine-launch');
    expect(await p.until('#engine-launch-state', (text) => text !== untouched, 30_000)).toContain('Unlock or connect a wallet first');
    reached = 3;
  }, 300_000);

  it('makes a wallet of this site\'s own kind with the wallet page\'s own form, in the tab, and the ledger gives it lamports', async () => {
    const { s, p } = cameAfter(3);
    await p.goto(`${origin}/wallet.html`);
    await p.fill('#create-pass', PASSPHRASE);
    await p.fill('#create-pass2', PASSPHRASE);
    await p.press('#create-form button[type="submit"]');
    wallet = (await p.until('#w-address', (text) => ADDRESS.test(text.trim()), 120_000)).trim();
    expect(await p.shown('#view-wallet')).toBe(true);
    if (await p.shown('#backup-done')) await p.press('#backup-done');
    const funder = s.wallet('funder', 'own');
    const data = new Uint8Array(12);
    new DataView(data.buffer).setUint32(0, 2, true);
    new DataView(data.buffer).setBigUint64(4, FUNDED, true);
    const funded = await land(funder, s.ledger, 'fund', [{ programAddress: '11111111111111111111111111111111' as Address, accounts: [{ address: funder.address, role: AccountRole.WRITABLE_SIGNER }, { address: wallet as Address, role: AccountRole.WRITABLE }], data }], 10_000);
    await s.seen('lamports_for_the_tab', funded.signature);
    expect(await s.ledger.balance(wallet as Address)).toBe(FUNDED);
    reached = 4;
  }, 300_000);

  it('launches a token from the launch form: the wallet of the tab signs three transactions, the market is open, and the form leads to it', async () => {
    const { s, p } = cameAfter(4);
    await p.goto(`${origin}/create`);
    // The form is closed while the page asks where the engine stands, and opens with the first answer: the ring
    // is active now, so its line says what it was built with.
    expect(await p.until('#engine-launch-state', (text) => !text.includes('…'), 60_000)).toBe(FORM_BUILT);
    expect(await p.evaluate<[boolean, string | null]>(FORM_IS)).toEqual([false, 'open']);
    await p.fill('#engine-launch-name', NAME);
    await p.fill('#engine-launch-symbol', SYMBOL);
    await p.fill('#engine-launch-link', LINK);
    // The fee is a key to press: the lowest of the three, and the summary says so.
    await p.press('#engine-launch-fee label[data-bps="200"]');
    expect(await p.evaluate<string>(`new FormData(document.querySelector('#engine-launch-form')).get('bps')`)).toBe('200');
    expect([await p.text('#launch-preview-name'), await p.text('#launch-preview-symbol'), await p.text('#launch-preview-fee'), await p.text('#launch-fee')]).toEqual([NAME, SYMBOL, '2% fee', '2%']);
    expect(await p.shown('#engine-launch-next')).toBe(false);
    const before = await p.text('#engine-launch-state');
    await p.press('#engine-launch');
    const done = await p.until('#engine-launch-state', (text) => text.startsWith('Launched') || (text !== before && !text.startsWith('Your wallet signs') && text !== '' && !text.includes('…')), 300_000);
    expect(done).toBe('Launched. The market is open.');
    // Every step of the launch is marked as done, in the summary beside the form.
    expect(await p.evaluate<string[]>(STEPS_ARE)).toEqual(['done', 'done', 'done', 'done']);
    mint = (await p.text('#engine-launch-mint')).trim();
    expect(mint).toMatch(ADDRESS);
    const market = await marketAddress(s.program, mint as Address, s.config.service.viewingPublicKey.toBytes());
    const read = await readMarketAccount(s.program, market.account, (await s.data(market.account)) ?? new Uint8Array());
    expect(read.listed && [read.market.creator, read.market.name, read.market.symbol, read.market.link, read.market.feeBps, read.market.state]).toEqual([wallet, NAME, SYMBOL, LINK, 200, 'curve']);
    const status = await s.operator.status();
    expect([status.markets, status.open]).toEqual([1n, 1n]);
    // The form now leads to the market it opened.
    expect(await p.shown('#engine-launch-next')).toBe(true);
    expect(await p.evaluate<string | null>(`document.querySelector('#engine-launch-open').getAttribute('href')`)).toBe(`/ghost-engine?mint=${mint}`);
    await picture(p, 'the-launch-form.png');
    reached = 5;
  }, 400_000);

  it('opens the market from the form: the page of a market shows the market its address names, at 30 SOL, on its curve', async () => {
    const { p } = cameAfter(5);
    await p.press('#engine-launch-open');
    await p.arrived('/ghost-engine');
    expect(await p.evaluate<string>('location.search')).toBe(`?mint=${mint}`);
    expect(await p.until('#engine-state', (text) => text !== 'Asking…' && text !== 'Not asked yet.', 60_000)).toBe('Shown in steps, and rounded.');
    expect(await p.evaluate<string>(`document.querySelector('#engine-mint').value`)).toBe(mint);
    expect([await p.text('#engine-valuation'), await p.text('#engine-phase')]).toEqual(['30 SOL', 'On its curve, up to 420 SOL']);
    reached = 6;
  }, 120_000);

  it('estimates a purchase of one SOL there and orders it: one transaction of the wallet of the tab; the service fills it, and the page finds what the market paid', async () => {
    const { s, p } = cameAfter(6);
    await p.fill('#engine-amount', '1');
    const unasked = await p.text('#engine-quote-state');
    await p.press('#engine-quote');
    expect(await p.until('#engine-quote-state', (text) => text !== 'Asking…' && text !== unasked, 60_000)).toMatch(/^An estimate, made from what is shown\./);
    const [out, fee] = [await p.text('#engine-out'), await p.text('#engine-fee')];
    expect(out).toMatch(/^[0-9,]+(\.[0-9]+)? /);
    // The market's fee is the one that was chosen on the form: two hundredths of what is paid.
    expect(fee).toMatch(/^0\.02 SOL/);
    estimated = out.split(' ')[0] ?? '';
    await p.choose('#engine-tolerance', '300');
    await p.choose('#engine-good-for', '750');
    const unordered = await p.text('#engine-order-state');
    await p.press('#engine-order');
    const ordered = await p.until('#engine-order-state', (text) => text.startsWith('Your order is on the ledger') || (text !== unordered && !text.startsWith('Asking for the estimate') && !text.startsWith('A purchase with SOL') && !text.startsWith('What is shown is rounded')), 300_000);
    expect(ordered).toMatch(/^Your order is on the ledger\./);
    const turn = await s.operator.work();
    expect(turn).toMatch(/delivered=fill-/);
    let shown = '30 SOL';
    for (let i = 0; i < 60 && shown === '30 SOL'; i++) {
      await p.press('#engine-show');
      await p.until('#engine-state', (text) => text === 'Shown in steps, and rounded.', 60_000);
      shown = await p.text('#engine-valuation');
      if (shown === '30 SOL') await new Promise((resolve) => setTimeout(resolve, 1_000));
    }
    expect(Number(shown.replace(' SOL', ''))).toBeGreaterThan(30);
    const unread = await p.text('#engine-paid-state');
    await p.press('#engine-paid');
    const paid = await p.until('#engine-paid-state', (text) => !text.startsWith('Reading') && text !== unread, 300_000);
    expect(paid).toMatch(/^(One note|\d+ notes) of yours\./);
    const tokens = await p.text('#engine-paid-tokens');
    expect(tokens.split(' ')[0]).toBe(estimated);
    console.log(`site: an estimate of ${out} for 1 SOL (fee ${fee}); ordered; the service's turn: ${turn.slice(0, 80)}; shown after it: ${shown}; what the market paid: ${tokens}`);
    await picture(p, 'the-market.png');
    reached = 7;
  }, 900_000);

  it('lists the market on the front page as a card, with what the service shows it to be worth, and the card leads to the market', async () => {
    const { p } = cameAfter(7);
    await p.goto(`${origin}/`);
    let listed = '';
    for (let i = 0; i < 20 && !listed.startsWith('One market'); i++) {
      if (i > 0) await p.press('#home-markets-again');
      listed = await p.until('#home-markets-state', (text) => !text.startsWith('Reading') && text !== 'Not read yet.', 60_000);
      if (!listed.startsWith('One market')) await new Promise((resolve) => setTimeout(resolve, 1_000));
    }
    expect(listed).toMatch(/^One market, newest first\. As of slot \d+\.$/);
    expect(await p.count(ENGINE_CARD)).toBe(1);
    expect([await p.text(`${ENGINE_CARD} .engine-market-symbol`), await p.text(`${ENGINE_CARD} .engine-market-name`), await p.text(`${ENGINE_CARD} .pad-badge`), await p.text(`${ENGINE_CARD} .pad-figure:not(.pad-card-value) b`), await p.text(`${ENGINE_CARD} .engine-market-mint`)]).toEqual([SYMBOL, NAME, 'Curve', '2%', mint]);
    expect(await p.text(`${ENGINE_CARD} .engine-market-state`)).toMatch(/^On its curve since slot \d+$/);
    expect(await p.text(`${ENGINE_CARD} .engine-market-creator`)).toBe(`created by ${wallet.slice(0, 4)}…${wallet.slice(-4)}`);
    expect(await p.evaluate<string[]>(`(() => { const a = document.querySelector('${ENGINE_CARD} a.engine-market-link'); return a ? [a.getAttribute('href'), a.rel, a.target, a.textContent] : []; })()`)).toEqual([LINK, 'noopener noreferrer nofollow', '_blank', LINK]);
    expect(await p.evaluate<string | null>(`document.querySelector('${ENGINE_CARD} a.engine-market-show').getAttribute('href')`)).toBe(`/ghost-engine?mint=${mint}`);
    // What the market is worth and how much of its curve is complete, the card has from the service, through this
    // site's own route, in steps: more than the 30 SOL it opened at, since a purchase was filled; and a share of the
    // curve that lights as many steps as it has twentieths.
    const worth = await p.until(`${ENGINE_CARD} .pad-card-value b`, (text) => text !== '—', 60_000);
    expect(worth).toMatch(/^\d+(\.\d+)? SOL$/);
    expect(Number(worth.replace(' SOL', ''))).toBeGreaterThan(30);
    const curve = await p.text(`${ENGINE_CARD} .pad-meter-words`);
    expect(curve).toMatch(/^Curve \d{1,2}%$/);
    const [steps, lit] = await p.evaluate<[number, number]>(`[document.querySelectorAll('${ENGINE_CARD} .pad-meter i').length, document.querySelectorAll('${ENGINE_CARD} .pad-meter i.on').length]`);
    expect(steps).toBe(20);
    expect(Math.abs(lit - (Number(curve.replace(/\D/g, '')) / 100) * 20)).toBeLessThanOrEqual(1);
    console.log(`site: the front page's card of the market shows it worth ${worth}, "${curve}", ${lit} of ${steps} steps lit: figures of the service, asked through this site's own route`);
    // The kept token is still there beside it, and the figures over the cards count both.
    expect(await p.until('#home-count', (text) => text !== 'Reading…', 60_000)).toBe('2 tokens');
    expect(await p.count(KEPT_CARD)).toBe(1);
    expect([await p.text('#home-n'), await p.text('#home-on-curve'), await p.text('#home-in-pool')]).toEqual(['2', '1', '1']);
    // The newest launch has a line of its own over the cards, which leads to the same market.
    expect([await p.shown('#home-newest'), await p.text('#home-newest-symbol'), await p.evaluate<string | null>(`document.querySelector('#home-newest').getAttribute('href')`)]).toEqual([true, SYMBOL, `/ghost-engine?mint=${mint}`]);
    // The wallet of the tab is open: its card shows what everyone can see of it, read through this site's relay.
    expect(await p.evaluate<string | null>(`document.querySelector('#home-wallet').getAttribute('data-state')`)).toBe('open');
    expect(await p.until('#home-wallet-sol', (text) => text !== '…' && text !== '—', 60_000)).toMatch(/^\d+(\.\d+)? SOL$/);
    expect(await p.text('#home-wallet-held')).toMatch(/^\d+ tokens?$/);
    // The keys over the cards: only pools, and the market on its curve is not among them; a search by a part of its
    // name brings it back alone; the rows are the same cards, laid out as lines.
    await p.press('#home-filters button[data-filter="pool"]');
    expect([await p.count(ENGINE_CARD), await p.count(KEPT_CARD), await p.text('#home-count')]).toEqual([0, 1, '1 of 2 tokens']);
    await p.press('#home-filters button[data-filter="all"]');
    await p.fill('#home-search', NAME.slice(0, 5).toLowerCase());
    expect([await p.count(ENGINE_CARD), await p.count(KEPT_CARD), await p.text('#home-count')]).toEqual([1, 0, '1 of 2 tokens']);
    await p.fill('#home-search', '');
    await p.press('#home-views button[data-view="rows"]');
    expect([await p.evaluate<string | null>(`document.querySelector('#home-cards').getAttribute('data-view')`), await p.count('#home-cards li'), await p.text('#home-count')]).toEqual(['rows', 2, '2 tokens']);
    await p.press('#home-views button[data-view="cards"]');
    await picture(p, 'the-front-page.png');
    await p.press(`${ENGINE_CARD} a.engine-market-show`);
    await p.arrived('/ghost-engine');
    expect(await p.until('#engine-state', (text) => text !== 'Asking…' && text !== 'Not asked yet.', 60_000)).toBe('Shown in steps, and rounded.');
    expect(await p.evaluate<string>(`document.querySelector('#engine-mint').value`)).toBe(mint);
    expect(Number((await p.text('#engine-valuation')).replace(' SOL', ''))).toBeGreaterThan(30);
    reached = 8;
  }, 300_000);

  it('no longer serves the two closed pages, still serves a native market\'s own page and the page of its fees, and refuses in words what a launch on a Meteora curve asked of this server', async () => {
    const { p } = cameAfter(8);
    for (const closed of ['/native-launch', '/native-markets.html', `/native-markets?market=${mint}`]) {
      await p.goto(`${origin}${closed}`);
      expect(await p.evaluate<string>('location.pathname'), closed).toBe('/');
      expect(await p.evaluate<string>('document.title'), closed).toBe('Launch and trade tokens on the GHOST engine | privacycash.fun');
    }
    // Left as they were, for whoever holds something in a native market: asked for from a page of this site, each
    // is the page it was and not the front page. (They are not opened here: what they then read is a mainnet program.)
    const left = `Promise.all(['/native-token', '/native-fees', '/ghost-markets'].map((path) => fetch(path).then(async (r) => [path, r.status, r.redirected, (/<title>([A-Za-z ]+)/.exec(await r.text()) ?? ['', ''])[1].trim()])))`;
    expect(await p.evaluate<Array<[string, number, boolean, string]>>(left)).toEqual([
      ['/native-token', 200, false, 'Native token market'],
      ['/native-fees', 200, false, 'Native fee dashboard'],
      ['/ghost-markets', 200, false, 'GHOST Markets'],
    ]);
    await p.goto(`${origin}/create.html`);
    expect(await p.evaluate<string>('document.title')).toBe('Launch a token on the GHOST engine | privacycash.fun');
    await p.goto(`${origin}/index.html`);
    expect(await p.evaluate<string>('document.title')).toBe('Launch and trade tokens on the GHOST engine | privacycash.fun');
    // The page a token had: for a token that is not kept it says that this site shows none, and not that the token was never launched.
    await p.goto(`${origin}/token?mint=${mint}`);
    expect(await p.until('#token-loading', (text) => text.includes('token'), 60_000)).toContain('This site shows no page for this token. If it was launched here before, it was not deleted');
    expect(await p.text('#token-loading')).not.toContain('No token with that address was launched on this platform');
    // Asked from a page of this site, as the closed form asked: the answer says what is closed.
    const asks = `Promise.all([['POST', '/api/uploads/image'], ['POST', '/api/uploads/metadata'], ['GET', '/api/ghost-markets/v33/status'], ['GET', '/api/tokens/${mint}'], ['GET', '/api/ghost-engine/launches']].map(([method, path]) => fetch(path, { method }).then(async (r) => [path, r.status, ((await r.json()).error ?? {}).code ?? ''])))`;
    expect(await p.evaluate<Array<[string, number, string]>>(asks)).toEqual([
      ['/api/uploads/image', 410, 'LAUNCHES_MOVED'],
      ['/api/uploads/metadata', 410, 'LAUNCHES_MOVED'],
      // What the pages of the native markets read is let through: this stand has no such route, and says so itself.
      ['/api/ghost-markets/v33/status', 404, 'NOT_FOUND'],
      // A token that is not kept has no answer of its own here, were it launched on the engine a moment ago.
      [`/api/tokens/${mint}`, 404, 'NOT_LISTED'],
      ['/api/ghost-engine/launches', 200, ''],
    ]);
    reached = 9;
  }, 300_000);

  it('asked nobody but this site, was refused nothing by the relay or the engine, and left no error uncaught', async () => {
    const { s, p } = cameAfter(9);
    const elsewhere = p.asked().map((line) => line.split(' ')[1] ?? '').filter((url) => !url.startsWith(`${origin}/`) && !url.startsWith('data:') && !url.startsWith('blob:') && url !== 'about:blank');
    expect(elsewhere, 'the page asked somebody else').toEqual([]);
    const refused = p.refused().filter((line) => (line.split(' ')[1] ?? '') === `${origin}/api/helius` || (line.includes('/api/ghost-engine') && !line.includes('/api/ghost-markets')) || line.startsWith('failed'));
    expect(refused, 'the relay or the engine refused the page something').toEqual([]);
    // What the browser itself left uncaught where it gave up the dissolve between two pages is counted, and is no
    // error of a page: at most one for each link that was followed.
    const dissolves = p.errors().filter(gaveUpTheDissolve).length;
    expect(p.errors().filter((line) => !gaveUpTheDissolve(line)), 'an error went uncaught in the page').toEqual([]);
    expect(dissolves).toBeLessThanOrEqual(LINKS_FOLLOWED);
    expect(await p.evaluate<string>(`fetch(location.href).then((r) => r.headers.get('content-security-policy') ?? '')`)).toContain("connect-src 'self'");
    expect(p.logged().filter((line) => line.includes('[security]')), "the browser's policy refused the page something").toEqual([]);
    const STARTED_THE_OLD_WAY = 'warning: using deprecated parameters for the initialization function; pass a single object instead';
    // The four refusals the test itself asked for in the step before are answers that were no success: the browser
    // writes each down as an error of the network, which is what they were meant to be. The page's own code wrote none.
    expect(p.said().filter((line) => line.startsWith('error') && !/Failed to load resource: the server responded with a status of (404|410|503)/.test(line)), 'the page wrote an error to its console').toEqual([]);
    expect(p.said().filter((line) => line.startsWith('warning') && line !== STARTED_THE_OLD_WAY), 'the page warned of something else').toEqual([]);
    const methods = [...relayed.keys()].sort();
    expect(methods).toContain('sendTransaction');
    const history = await s.ledger.history(wallet as Address, 20);
    const own = history.filter((entry) => !entry.failed);
    expect(history.length).toBe(own.length);
    expect(own.length).toBe(5);
    if (RECORD) for (const entry of [...own].reverse()) appendFileSync(RECORD, `${entry.signature}\t${entry.slot}\n`);
    const list = await listedOn(s);
    expect(list.markets.map((row) => [row.mint, row.name, row.symbol, row.link, row.feeBps, row.state, row.creator])).toEqual([[mint, NAME, SYMBOL, LINK, 200, 'curve', wallet]]);
    const other = [...new Set(p.refused().filter((line) => !refused.includes(line)).map((line) => line.replace(origin, '').replace(mint, '<the mint>')))].sort();
    console.log(`site: ${browser?.version ?? 'a browser'} opened this site as a build for the engine alone made it, with what the server puts in front of its pages and its API when GHOST_ENGINE_ONLY=YES. The front page was the engine's markets, with ${KEPT_ROW.symbol} still shown; its button led to the launch form at /create, which was closed while the ring of the ledger was registered and not activated, sent nothing, and stayed closed when the page asked again; the ring was activated, and the form opened by itself ${openedAfter} s later, with nothing pressed; a wallet was made by the wallet page's form in the tab; the form launched ${SYMBOL} (three transactions) and led to its market, where 1 SOL was estimated and ordered (one transaction), the service filled the order, and the page found what the market paid; the front page then listed the market as a card, with what the service shows it to be worth, and the card led back to it. The two closed pages led to the front page, a native market's own page and the page of its fees were still served, and what a launch on a Meteora curve asked was refused with 410. The page asked nobody but this site, and the browser's policy refused it nothing; the relay passed on ${[...relayed.values()].reduce((a, b) => a + b, 0)} calls of ${methods.length} methods (${methods.join(', ')}) and refused none; no error of a page went uncaught. Of the ${LINKS_FOLLOWED} links it followed from one page to another, the browser gave up the dissolve this site's style sheet asks for at ${dissolves === 0 ? 'none' : `${dissolves}, each time with a rejection of its own that nothing catches`}. ${other.length} kinds of answer were no success, none of them from the relay to the ledger and none from the engine's routes: ${other.join('; ')}`);
    reached = 10;
  }, 120_000);
});

if (!ALL) describe('this site with the engine alone, in a browser, on a ledger', () => {
  it.skip(`needs ${NOT_ALL}`, () => undefined);
});
