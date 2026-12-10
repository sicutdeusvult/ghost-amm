/**
 * The engine's page in a real browser, on a ledger.
 *
 * Everything else in these tests asks the launchpad's code as a program
 * asks it. This file presses the page: a browser without a window opens the
 * pages as the site's build makes them, a wallet of this site's own kind is
 * made by the wallet page's own form, and what a visitor would do is done
 * through the fields and the buttons of the engine's page -- a launch, the
 * list of the engine's markets, a market shown from its row, an estimate,
 * an order, and what the market paid. Every press is the browser's own
 * pointer at the middle of the thing pressed, and only where nothing lies
 * over it. Where this site puts a notice over its pages on a first visit,
 * the test does what a visitor has to: it reads the notice to its end,
 * ticks its box and accepts it, and only then touches the page.
 *
 * Behind the page stands what stands behind it on the site: this site's own
 * relay to the ledger (`server/src/proxy.ts`), which passes on the methods
 * it allows and no other; this site's routes to the engine and its list of
 * markets; and the service, beside a local validator. Every answer carries
 * the headers this site's server puts on every answer (`securityHeaders`),
 * its content security policy among them: the browser holds the pages to
 * that policy as it holds them to it on the site. What the page asked for
 * is kept: at the end, nothing it asked may have been refused, it may have
 * asked nobody but this site, the browser's policy may have refused it
 * nothing, and no error may have gone uncaught.
 *
 * It runs only where `GHOST_ENGINE_RUN` names the run,
 * `GHOST_ENGINE_PAGE_LEDGER` a validator started anew from it whose pool
 * lets anybody add a token, `GHOST_ENGINE_SERVICE` the service's program,
 * `GHOST_ENGINE_RELATION` and `GHOST_ENGINE_REFUND` the two relations,
 * `GHOST_ENGINE_PAGE_HOME` a folder this test may fill,
 * `GHOST_ENGINE_PROVER` the pool's prover, `GHOST_ENGINE_WEB` the site as
 * `npm run build:web` made it, and where a browser is found: Chrome or
 * Chromium on the path, or the program `GHOST_ENGINE_BROWSER` names. Where
 * `GHOST_ENGINE_PAGE_RECORD` names a file, the transactions the wallet of
 * the tab is named in are written to it: the lamports it was given, and
 * the four it sent. Where `GHOST_ENGINE_PAGE_PICTURE` names one, a picture
 * of the engine's page is written to it, as the browser had drawn the page
 * when it had found what the market paid. No test looks at the picture: it
 * is there for somebody to look at.
 */
import { appendFileSync, existsSync, writeFileSync } from 'node:fs';
import type { Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { join } from 'node:path';
import { AccountRole, type Address } from '@solana/kit';
import express from 'express';
import { afterAll, describe, expect, it } from 'vitest';
import type { AppEnv } from '../server/src/env.js';
import { RateLimiter, securityHeaders } from '../server/src/http.js';
import { proxyRouter } from '../server/src/proxy.js';
import { land } from '../shared/src/ghost-engine/flows.js';
import { readMarketAccount } from '../shared/src/ghost-engine/markets.js';
import { anybodyMayAddATokenToThePool, poolConfigAddress } from '../shared/src/ghost-engine/mint.js';
import { marketAddress } from '../shared/src/ghost-engine/order.js';
import { type Browser, type BrowserPage, browserProgram, letIn, startBrowser } from './ghost-engine-browser.js';
import { listedOn } from './ghost-engine-listed.js';
import { RUN } from './ghost-engine-run.js';
import { type Stand, standUp } from './ghost-engine-stand.js';

const LEDGER: string | undefined = process.env['GHOST_ENGINE_PAGE_LEDGER'] || undefined;
const SERVICE: string | undefined = process.env['GHOST_ENGINE_SERVICE'] || undefined;
const RELATION: string | undefined = process.env['GHOST_ENGINE_RELATION'] || undefined;
const REFUND: string | undefined = process.env['GHOST_ENGINE_REFUND'] || undefined;
const HOME: string | undefined = process.env['GHOST_ENGINE_PAGE_HOME'] || undefined;
const PROVER: string | undefined = process.env['GHOST_ENGINE_PROVER'] || undefined;
const WEB: string | undefined = process.env['GHOST_ENGINE_WEB'] || undefined;
const RECORD: string | undefined = process.env['GHOST_ENGINE_PAGE_RECORD'] || undefined;
const PICTURE: string | undefined = process.env['GHOST_ENGINE_PAGE_PICTURE'] || undefined;
const PROGRAM: string | undefined = browserProgram();
const ALL = Boolean(RUN && LEDGER && SERVICE && RELATION && REFUND && HOME && PROVER && WEB && PROGRAM);
const NOT_ALL = 'the run, a validator started from it whose pool lets anybody add a token, the service built from it, the two relations, a folder for the service, the pool\'s prover, the site as its build made it, and a browser (Chrome or Chromium) are not all there';

/** What the visitor types as a passphrase: a test's, on a ledger of a test. */
const PASSPHRASE = 'a passphrase for a local test 65';
const NAME = 'Browser Cat';
const SYMBOL = 'BCAT';
const LINK = 'https://example.org/browser-cat';
/** What the wallet of the tab is given from the ledger, in lamports, and what it then orders for. */
const FUNDED = 5_000_000_000n;

describe.skipIf(!ALL)('the engine\'s page, in a browser, on a ledger', () => {
  let stand: Stand | undefined;
  let site: Server | undefined;
  let browser: Browser | undefined;
  let page: BrowserPage | undefined;
  let origin = '';
  let wallet = '';
  let mint = '';
  /** What the page said one SOL would buy, as it showed it. */
  let estimated = '';
  let reached = 0;
  const cameAfter = (step: number): { s: Stand; p: BrowserPage } => {
    expect(reached, 'an earlier step of this file did not get through').toBe(step);
    if (!stand || !page) throw new Error('the stand or the browser is not up');
    return { s: stand, p: page };
  };
  /** What the relay was asked to pass on, by method, as the page asked it. */
  const relayed = new Map<string, number>();
  afterAll(async () => {
    await browser?.close();
    await new Promise<void>((resolve) => (site ? site.close(() => resolve()) : resolve()));
    await stand?.stop();
  });

  it('stands on a ledger with the service beside it, this site in front of both as its build made it, and a browser', async () => {
    expect(reached).toBe(0);
    expect(existsSync(join(WEB ?? '', 'ghost-engine.html')) && existsSync(join(WEB ?? '', 'wallet.html')), 'the site was not built').toBe(true);
    stand = await standUp({ run: RUN ?? '', ledger: LEDGER ?? '', service: SERVICE ?? '', relation: RELATION ?? '', refund: REFUND ?? '', home: HOME ?? '', stepSlots: 8, digits: 3, prover: PROVER ?? '' });
    const config = await stand.data(await poolConfigAddress());
    expect(config && anybodyMayAddATokenToThePool(config)).toBe(true);
    const s = stand;
    const app = express();
    // The headers this site's server sets on every answer: the policy the browser holds the pages to.
    app.use(securityHeaders);
    // Which methods the page had the relay pass on. The relay itself decides what it passes on.
    app.post('/api/helius', express.json({ limit: '256kb', type: () => true }), (request, _response, next) => {
      for (const call of Array.isArray(request.body) ? request.body : [request.body]) {
        const method = String((call as { method?: unknown } | null)?.method ?? '');
        relayed.set(method, (relayed.get(method) ?? 0) + 1);
      }
      next();
    });
    // This site's relay to the ledger, as the site mounts it: the ledger here is the local validator.
    app.use('/api', proxyRouter({ heliusRpcUrl: LEDGER, heliusSprUrl: undefined, proofsPerMinutePerIp: 10, proofsDailyLimit: 1_000 } as unknown as AppEnv, new RateLimiter()));
    // This site's routes to the engine and its list of markets: the stand has them, at an address of its own.
    app.use('/api/ghost-engine', express.text({ type: '*/*', limit: '64kb' }), async (request, response) => {
      const answer = await fetch(`${s.url}${request.url}`, {
        method: request.method,
        headers: { 'content-type': 'application/json', accept: 'application/json' },
        ...(request.method === 'POST' ? { body: typeof request.body === 'string' ? request.body : '' } : {}),
      });
      response.status(answer.status).type('application/json').send(await answer.text());
    });
    // Nothing else of the site's own routes is here: a page that asks for one is told so, as JSON.
    app.use('/api', (_request, response) => response.status(404).json({ error: { code: 'NOT_FOUND', message: 'not on this stand' } }));
    app.use(express.static(WEB ?? '', { extensions: ['html'], index: 'index.html' }));
    site = app.listen(0, '127.0.0.1');
    await new Promise<void>((resolve, reject) => {
      site?.once('listening', resolve);
      site?.once('error', reject);
    });
    origin = `http://127.0.0.1:${(site.address() as AddressInfo).port}`;
    browser = await startBrowser(PROGRAM ?? '');
    page = await browser.page();
    console.log(`page: the browser is ${browser.version}`);
    reached = 1;
  }, 300_000);

  it('opens the engine\'s page as a visitor gets to, through the notice this site puts over its pages where it has one: its title, its eight parts, and a list that says the engine has no market yet', async () => {
    const { p } = cameAfter(1);
    await p.goto(`${origin}/ghost-engine.html`);
    // What the page says is read whether or not something lies over it. Once the list has said what it found,
    // the page's own scripts have run, and a notice the site opens as they start is open.
    expect(await p.until('#engine-markets-state', (text) => !text.startsWith('Reading') && text !== 'Not read yet.', 60_000)).toMatch(/^The engine has no market yet\. As of slot \d+\.$/);
    console.log(`page: ${await letIn(p, '#engine-show')}`);
    expect(await p.evaluate<string>('document.title')).toContain('GHOST engine');
    expect(await p.count('main section')).toBe(8);
    expect(await p.count('#engine-markets li')).toBe(0);
    // The page read where the engine stands on this ledger: its ring is active. So the launch form is open, and its
    // line says what it was built with. (A validator that is started with a program writes down the address of all
    // zeros as the one that may replace it, and slot 0: the page says what the ledger says.)
    expect(await p.until('#engine-stage', (text) => text !== 'The GHOST engine has not been audited.' && !text.includes('is being read'), 60_000)).toBe(
      'The engine\'s program is on the ledger and its ring is active: tokens can be launched and traded. It has not been audited. Whoever holds the right to replace its program can replace it with any other, and with that take what its markets hold; the program was deployed, or last replaced, in slot 0.',
    );
    expect(await p.until('#engine-launch-state', (text) => !text.includes('…'), 60_000)).toBe('Three transactions, each signed by you alone.');
    expect(await p.evaluate<[boolean, string | null]>(`[document.querySelector('#engine-launch').disabled, document.querySelector('#engine-launch-form').getAttribute('data-launch')]`)).toEqual([false, 'open']);
    // Nothing can be sent without a wallet, and the page says so.
    await p.fill('#engine-launch-name', NAME);
    await p.fill('#engine-launch-symbol', SYMBOL);
    const untouched = await p.text('#engine-launch-state');
    await p.press('#engine-launch');
    expect(await p.until('#engine-launch-state', (text) => text !== untouched, 30_000)).toContain('Unlock or connect a wallet first');
    reached = 2;
  }, 120_000);

  it('makes a wallet of this site\'s own kind with the wallet page\'s own form, in the tab, and the ledger gives it lamports', async () => {
    const { s, p } = cameAfter(2);
    await p.goto(`${origin}/wallet.html`);
    await p.fill('#create-pass', PASSPHRASE);
    await p.fill('#create-pass2', PASSPHRASE);
    await p.press('#create-form button[type="submit"]');
    wallet = await p.until('#w-address', (text) => /^[1-9A-HJ-NP-Za-km-z]{32,44}$/.test(text.trim()), 120_000);
    wallet = wallet.trim();
    expect(await p.shown('#view-wallet')).toBe(true);
    // The page shows the key once, to be written down. A visitor says that she has.
    if (await p.shown('#backup-done')) await p.press('#backup-done');
    // Lamports for it, from one of the run's test wallets: a transfer, as anybody would send one.
    const funder = s.wallet('funder', 'own');
    const data = new Uint8Array(12);
    new DataView(data.buffer).setUint32(0, 2, true);
    new DataView(data.buffer).setBigUint64(4, FUNDED, true);
    const funded = await land(funder, s.ledger, 'fund', [{ programAddress: '11111111111111111111111111111111' as Address, accounts: [{ address: funder.address, role: AccountRole.WRITABLE_SIGNER }, { address: wallet as Address, role: AccountRole.WRITABLE }], data }], 10_000);
    await s.seen('lamports_for_the_tab', funded.signature);
    expect(await s.ledger.balance(wallet as Address)).toBe(FUNDED);
    reached = 3;
  }, 300_000);

  it('launches a token from the page: the wallet of the tab signs three transactions, and the market is open', async () => {
    const { s, p } = cameAfter(3);
    await p.goto(`${origin}/ghost-engine.html`);
    // The form is closed while the page asks where the engine stands, and opens with the first answer.
    expect(await p.until('#engine-launch-state', (text) => !text.includes('…'), 60_000)).toBe('Three transactions, each signed by you alone.');
    await p.fill('#engine-launch-name', NAME);
    await p.fill('#engine-launch-symbol', SYMBOL);
    await p.fill('#engine-launch-link', LINK);
    await p.choose('#engine-launch-fee', '300');
    // The page looks for the wallet before it says anything: what stood there before the press is not an answer.
    const before = await p.text('#engine-launch-state');
    await p.press('#engine-launch');
    const said = await p.until('#engine-launch-state', (text) => text.startsWith('Launched') || (text !== before && !text.startsWith('Your wallet signs') && text !== '' && !text.includes('…')), 300_000);
    expect(said).toBe('Launched. The market is open.');
    mint = (await p.text('#engine-launch-mint')).trim();
    expect(mint).toMatch(/^[1-9A-HJ-NP-Za-km-z]{32,44}$/);
    // The ledger has the market, created by the wallet of the tab, under the name that was typed.
    const market = await marketAddress(s.program, mint as Address, s.config.service.viewingPublicKey.toBytes());
    const read = await readMarketAccount(s.program, market.account, (await s.data(market.account)) ?? new Uint8Array());
    expect(read.listed && [read.market.creator, read.market.name, read.market.symbol, read.market.link, read.market.feeBps, read.market.state]).toEqual([wallet, NAME, SYMBOL, LINK, 300, 'curve']);
    const status = await s.operator.status();
    expect([status.markets, status.open]).toEqual([1n, 1n]);
    reached = 4;
  }, 400_000);

  it('lists the market when the list is read again, and shows it when "Show" is pressed in its row: 30 SOL, on its curve', async () => {
    const { p } = cameAfter(4);
    // What this site kept of the list is at most ten seconds old.
    let listed = '';
    for (let i = 0; i < 20 && !listed.startsWith('One market'); i++) {
      await p.press('#engine-markets-again');
      listed = await p.until('#engine-markets-state', (text) => !text.startsWith('Reading'), 60_000);
      if (!listed.startsWith('One market')) await new Promise((resolve) => setTimeout(resolve, 1_000));
    }
    expect(listed).toMatch(/^One market, newest first\. As of slot \d+\.$/);
    expect(await p.count('#engine-markets li')).toBe(1);
    expect([await p.text('#engine-markets .engine-market-symbol'), await p.text('#engine-markets .engine-market-name'), await p.text('#engine-markets .engine-market-fee'), await p.text('#engine-markets .engine-market-mint')]).toEqual([SYMBOL, NAME, '3% fee', mint]);
    expect(await p.text('#engine-markets .engine-market-state')).toMatch(/^On its curve since slot \d+$/);
    expect(await p.text('#engine-markets .engine-market-creator')).toBe(`created by ${wallet.slice(0, 4)}…${wallet.slice(-4)}`);
    // The link is offered: a plain https address, opened apart from this page.
    expect(await p.evaluate<string[]>(`(() => { const a = document.querySelector('#engine-markets a.engine-market-link'); return a ? [a.getAttribute('href'), a.rel, a.target, a.textContent] : []; })()`)).toEqual([LINK, 'noopener noreferrer nofollow', '_blank', LINK]);
    await p.fill('#engine-mint', '');
    await p.press('#engine-markets .engine-market-show');
    expect(await p.until('#engine-state', (text) => text !== 'Asking…' && text !== 'Not asked yet.', 60_000)).toBe('Shown in steps, and rounded.');
    expect(await p.evaluate<string>(`document.querySelector('#engine-mint').value`)).toBe(mint);
    expect([await p.text('#engine-valuation'), await p.text('#engine-phase')]).toEqual(['30 SOL', 'On its curve, up to 420 SOL']);
    reached = 5;
  }, 300_000);

  it('estimates a purchase of one SOL and orders it: one transaction of the wallet of the tab; the service fills it, and the page shows a higher price', async () => {
    const { s, p } = cameAfter(5);
    await p.fill('#engine-amount', '1');
    const unasked = await p.text('#engine-quote-state');
    await p.press('#engine-quote');
    expect(await p.until('#engine-quote-state', (text) => text !== 'Asking…' && text !== unasked, 60_000)).toMatch(/^An estimate, made from what is shown\./);
    const [out, fee] = [await p.text('#engine-out'), await p.text('#engine-fee')];
    expect(out).toMatch(/^[0-9,]+(\.[0-9]+)? /);
    expect(fee).toMatch(/^0\.03 SOL/);
    estimated = out.split(' ')[0] ?? '';
    await p.choose('#engine-tolerance', '300');
    await p.choose('#engine-good-for', '750');
    const unordered = await p.text('#engine-order-state');
    await p.press('#engine-order');
    const ordered = await p.until('#engine-order-state', (text) => text.startsWith('Your order is on the ledger') || (text !== unordered && !text.startsWith('Asking for the estimate') && !text.startsWith('A purchase with SOL') && !text.startsWith('What is shown is rounded')), 300_000);
    expect(ordered).toMatch(/^Your order is on the ledger\. It is filled at the market's true price if that is at most [0-9.]+ SOL a token, within about 5 minutes \(by slot \d+\)/);
    expect(await p.text('#engine-orders-state')).toBe('One order.');
    // The service takes a turn: it reads the order and fills it.
    const turn = await s.operator.work();
    expect(turn).toMatch(/delivered=fill-/);
    let shown = '30 SOL';
    for (let i = 0; i < 60 && shown === '30 SOL'; i++) {
      await p.press('#engine-show');
      await p.until('#engine-state', (text) => text === 'Shown in steps, and rounded.', 60_000);
      shown = await p.text('#engine-valuation');
      if (shown === '30 SOL') await new Promise((resolve) => setTimeout(resolve, 1_000));
    }
    expect(shown).not.toBe('30 SOL');
    expect(Number(shown.replace(' SOL', ''))).toBeGreaterThan(30);
    console.log(`page: an estimate of ${out} for 1 SOL (fee ${fee}); ordered; the service's turn: ${turn.slice(0, 80)}; shown after it: ${shown}`);
    reached = 6;
  }, 600_000);

  it('finds what the market paid the wallet of the tab: the tokens of the estimate, read from the ledger through this site\'s relay', async () => {
    const { p } = cameAfter(6);
    const unread = await p.text('#engine-paid-state');
    await p.press('#engine-paid');
    const read = await p.until('#engine-paid-state', (text) => !text.startsWith('Reading') && text !== unread, 300_000);
    expect(read).toMatch(/^(One note|\d+ notes) of yours\./);
    const tokens = await p.text('#engine-paid-tokens');
    expect(tokens).toMatch(/^[0-9,]+(\.[0-9]+)?/);
    expect(Number(tokens.replace(/[^0-9.]/g, ''))).toBeGreaterThan(1_000_000);
    // The market was new when the estimate was made, so what is shown of it was its true state: the fill pays
    // what the page said, to the last unit.
    expect(tokens.split(' ')[0]).toBe(estimated);
    console.log(`page: what the market paid the wallet of the tab: ${read} Tokens: ${tokens}; SOL in notes: ${await p.text('#engine-paid-sol')}`);
    // The page as it stands now, for somebody to look at.
    if (PICTURE) writeFileSync(PICTURE, await p.picture());
    reached = 7;
  }, 400_000);

  it('asked nobody but this site, was refused nothing by the relay, and left no error uncaught', async () => {
    const { s, p } = cameAfter(7);
    const elsewhere = p.asked().map((line) => line.split(' ')[1] ?? '').filter((url) => !url.startsWith(`${origin}/`) && !url.startsWith('data:') && !url.startsWith('blob:') && url !== 'about:blank');
    expect(elsewhere, 'the page asked somebody else').toEqual([]);
    // What was refused: only what this stand does not have -- the site's other routes, and the pool's indexer,
    // which no local ledger has and the wallet page asks for a wallet's notes. Never the relay to the ledger, and
    // never the engine.
    const refused = p.refused().filter((line) => (line.split(' ')[1] ?? '') === `${origin}/api/helius` || line.includes('/api/ghost-engine') || line.startsWith('failed'));
    expect(refused, 'the relay or the engine refused the page something').toEqual([]);
    expect(p.errors(), 'an error went uncaught in the page').toEqual([]);
    // The browser held every page to this site's content security policy, and the policy refused them nothing.
    expect(await p.evaluate<string>(`fetch(location.href).then((r) => r.headers.get('content-security-policy') ?? '')`)).toContain("connect-src 'self'");
    expect(p.logged().filter((line) => line.includes('[security]')), "the browser's policy refused the page something").toEqual([]);
    // The page's own code wrote no error to the console. What it wrote as a warning is one sentence of a library
    // the pool's SDK brings, which says that it is started in an older way; nothing else warned.
    const STARTED_THE_OLD_WAY = 'warning: using deprecated parameters for the initialization function; pass a single object instead';
    expect(p.said().filter((line) => line.startsWith('error')), 'the page wrote an error to its console').toEqual([]);
    const warned = p.said().filter((line) => line.startsWith('warning'));
    expect(warned.filter((line) => line !== STARTED_THE_OLD_WAY), 'the page warned of something else').toEqual([]);
    // The page had the relay pass on these, and each is one the relay allows: it refused none.
    const methods = [...relayed.keys()].sort();
    expect(methods).toContain('sendTransaction');
    expect(methods).toContain('getSignaturesForAddress');
    expect(methods).toContain('getTransaction');
    // Four transactions of the wallet of the tab are on the ledger: the three of the launch, and the order.
    const history = await s.ledger.history(wallet as Address, 20);
    const own = history.filter((entry) => !entry.failed);
    expect(history.length).toBe(own.length);
    expect(own.length).toBe(5); // and the transfer that gave it its lamports
    if (RECORD) for (const entry of [...own].reverse()) appendFileSync(RECORD, `${entry.signature}\t${entry.slot}\n`);
    // And this site lists the market as the ledger has it now: one row, held against the account itself.
    const list = await listedOn(s);
    expect(list.markets.map((row) => [row.mint, row.name, row.symbol, row.link, row.feeBps, row.state, row.creator])).toEqual([[mint, NAME, SYMBOL, LINK, 300, 'curve', wallet]]);
    const other = p.refused().filter((line) => !refused.includes(line));
    console.log(`page: ${browser?.version ?? 'a browser'} opened the site's own pages as its build made them, each answer under the headers this site's server sets, its content security policy among them. A wallet was made by the wallet page's form in the tab; from the engine's page it launched ${SYMBOL} (three transactions), found it in the list, showed it from its row at 30 SOL, estimated and ordered 1 SOL (one transaction), the service filled the order, and the page found what the market paid. The page asked nobody but this site, and the browser's policy refused it nothing; the relay passed on ${[...relayed.values()].reduce((a, b) => a + b, 0)} calls of ${methods.length} methods (${methods.join(', ')}) and refused none; no error went uncaught. ${other.length} answers were no success, none of them from the relay to the ledger and none from the engine's routes: ${[...new Set(other.map((line) => line.replace(origin, '')))].sort().join('; ').slice(0, 300)}. The page's code wrote no error to the console, and ${warned.length} warning(s), each the one sentence of a library that says it is started in an older way`);
    reached = 8;
  }, 120_000);
});

if (!ALL) describe('the engine\'s page, in a browser, on a ledger', () => {
  it.skip(NOT_ALL, () => {});
});
