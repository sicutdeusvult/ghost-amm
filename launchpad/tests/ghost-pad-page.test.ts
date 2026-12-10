/**
 * This site in a launchpad's shape, in a real browser.
 *
 * The site scrolls as a page does: nothing holds it still, and nothing is
 * shown a screen at a time. Its navigation is a bar across the top. This
 * file opens every page of the site, as a build for the engine alone made
 * it, at the sizes of two phones, of a tablet and of a desk, and asks the
 * browser of each: is the document wider than the window; is anything with
 * words in it outside the window to the left or the right, where no part
 * of the page scrolls sideways by itself; can the page be scrolled to its
 * end; and is the navigation where that width has it. One no fails the
 * file, and the line says which page, which size and what.
 *
 * Then it looks at the two pages that were built anew. The front page: what
 * to do first, four figures, the newest launch, and every token as a card
 * that can be ordered, picked and searched, with what the market is worth
 * and its curve drawn as steps, both from this site's own route in front of
 * the service; in dollars at the price this site hands out, in SOL without
 * one, and with no figure at all where the service does not answer. The
 * launch form: a summary beside it that is drawn again as a visitor types,
 * and the four steps of a launch. And what was kept: the page of the rings
 * shows this site's ring, and a wallet's holdings are a list that scrolls
 * with its page.
 *
 * Behind the pages stands `ghost-pad-stand.ts`: this site's headers and its
 * own routes for the price, for the ring and for what a market is worth,
 * and made-up figures for the rest. No ledger is needed, and no key.
 *
 * It runs only where `GHOST_PAD_WEB` names the site as
 * `GHOST_ENGINE_ONLY=YES npm run build:web` made it, and where a browser is
 * found. Where `GHOST_PAD_PICTURES` names a folder, pictures of some
 * windows are written into it for somebody to look at; no test looks at them.
 *
 * What it cannot say: how Safari on a phone lays the same pages out. The
 * browser here is Chrome.
 */
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { afterAll, describe, expect, it } from 'vitest';
import { PLATFORM_TOKEN, builtFor } from '../server/src/ghost-engine-only.js';
import { CARDS_A_TIME, METER_STEPS, VIEWS_A_QUESTION, meterSteps, percentWords, solWords } from '../web/src/ghost-pad.js';
import { usdText } from '../web/src/usd.js';
import { type Browser, type BrowserPage, browserProgram, letIn, startBrowser } from './ghost-engine-browser.js';
import { ENGINE_PROGRAM, KEPT_CAP_SOL, KEPT_VOLUME_24H, type PadStand, STAND_HELD, STAND_MARKETS, STAND_SOL_USD, padStand, standProgress, standValuation } from './ghost-pad-stand.js';

const WEB: string | undefined = process.env['GHOST_PAD_WEB'] || undefined;
const PICTURES: string | undefined = process.env['GHOST_PAD_PICTURES'] || undefined;
const PROGRAM: string | undefined = browserProgram();
const ALL = Boolean(WEB && PROGRAM);

/** The windows the pages are opened in: two phones, a tablet, a desk. */
const SIZES = [
  { name: 'a small phone', width: 360, height: 640, phone: true },
  { name: 'a phone', width: 390, height: 844, phone: true },
  { name: 'a tablet', width: 768, height: 1024, phone: true },
  { name: 'a desk', width: 1440, height: 900, phone: false },
] as const;

/** Every page this site serves with the engine as its one way to launch. */
const PAGES = [
  '/',
  '/create',
  '/ghost-engine',
  `/token?mint=${PLATFORM_TOKEN}`,
  '/swap',
  '/wallet',
  '/rings',
  '/rings?view=live',
  '/rings?view=tokens',
  '/analytics',
  '/pay',
  '/view',
  '/prvmax',
  '/protocol',
  '/docs',
  '/native-token',
  '/native-fees',
] as const;

/** What a visitor types as a passphrase: a test's, for a wallet no ledger has heard of. */
const PASSPHRASE = 'a passphrase for a local test 69';
const ENGINE_CARD = '#home-cards li[data-kind="engine"]';
const KEPT_CARD = '#home-cards li[data-kind="kept"]';

/**
 * What a page does that a page of this site must not: an empty list where
 * all is well. It is wider than its window; something with words in it
 * stands outside the window to the left or the right, and no part that
 * scrolls sideways by itself holds it; words run past the edge of a box
 * that trims what runs over it, and the box is not one that ends a line
 * with an ellipsis on purpose; the page is held still; or it cannot be
 * scrolled to its end.
 *
 * `width` is how wide the window was made. The browser is not asked: where a
 * page is wider than a phone's window, a phone's browser shows all of it,
 * smaller, and then says that its window is as wide as the page.
 */
const WRONG = (width: number): string => `(async () => {
  const vw = ${width}, d = document.documentElement, wrong = [];
  if (innerWidth > vw + 1) wrong.push('the browser shows the page ' + innerWidth + ' wide, made smaller to fit a window of ' + vw + ': something in it is wider than the window');
  const name = (e) => e.tagName.toLowerCase() + (e.id ? '#' + e.id : '') + (typeof e.className === 'string' && e.className.trim() ? '.' + e.className.trim().split(/\\s+/).slice(0, 2).join('.') : '');
  if (d.scrollWidth > vw + 1) wrong.push('the document is ' + d.scrollWidth + ' wide in a window of ' + vw);
  for (const part of [d, document.body]) {
    const s = getComputedStyle(part);
    if (s.position === 'fixed' || s.overflowY === 'hidden' || s.overflowY === 'clip') wrong.push(name(part) + ' is held still: position ' + s.position + ', overflow ' + s.overflowY);
  }
  if (/(^| )os(-live)?( |$)/.test(d.className)) wrong.push('the frame that showed a page a screen at a time is on');
  for (const e of document.querySelectorAll('body *')) {
    if (e.children.length !== 0 || !(e.textContent || '').trim() || e.closest('.sr-only, [aria-hidden="true"], dialog:not([open])')) continue;
    const r = e.getBoundingClientRect();
    const s = getComputedStyle(e);
    if (r.width === 0 || r.height === 0 || s.visibility === 'hidden') continue;
    // Up through what it stands in. A part that scrolls sideways by itself holds whatever is in it: a visitor can
    // reach it. A box that trims what runs over its edge cuts off what stands past that edge, here or out of the
    // window, unless it ends a line of text with an ellipsis, which is how a long name is meant to be shown.
    let p = e.parentElement, held = false, cut = null;
    while (p && p !== document.body) {
      const ps = getComputedStyle(p);
      const pr = p.getBoundingClientRect();
      if (ps.overflowX === 'auto' || ps.overflowX === 'scroll') { held = true; break; }
      if ((ps.overflowX === 'hidden' || ps.overflowX === 'clip') && (r.right > pr.right + 1 || r.left < pr.left - 1)) {
        if (ps.textOverflow === 'ellipsis' || s.textOverflow === 'ellipsis') held = true;
        else cut = p;
        break;
      }
      p = p.parentElement;
    }
    const words = ' "' + (e.textContent || '').trim().slice(0, 18) + '"';
    if (cut) wrong.push(name(e) + words + ' is cut off by ' + name(cut) + ', which ends at ' + Math.round(cut.getBoundingClientRect().right) + ': it stands at ' + Math.round(r.left) + ' to ' + Math.round(r.right));
    else if (!held && (r.right > vw + 1 || r.left < -1)) wrong.push(name(e) + words + ' is outside the window, at ' + Math.round(r.left) + ' to ' + Math.round(r.right));
  }
  // To its end and back: a page that is longer than its window moves under the window, all the way.
  const tall = d.scrollHeight - innerHeight;
  if (tall > 1) {
    // At once, not in the glide the style sheet asks for: what is asked is where the page can be, not how it gets there.
    scrollTo({ top: d.scrollHeight, behavior: 'instant' });
    await new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve)));
    if (scrollY < 1 || scrollY + innerHeight < d.scrollHeight - 2) wrong.push('the page does not scroll to its end: it stands at ' + Math.round(scrollY) + ' of ' + tall);
    scrollTo({ top: 0, behavior: 'instant' });
    await new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve)));
  }
  return [wrong.slice(0, 5), d.scrollHeight];
})()`;

/** Where the navigation stands: the links, the button that opens them on a narrow window, the dock of a phone, and how far the page is pushed in from the left. */
const NAVIGATION = `(() => {
  const seen = (e) => e !== null && e.getClientRects().length > 0 && getComputedStyle(e).visibility !== 'hidden';
  const links = document.querySelector('.nav-links');
  const bar = document.querySelector('.nav-wrap').getBoundingClientRect();
  const r = links.getBoundingClientRect();
  const tops = new Set([...links.querySelectorAll(':scope > a, :scope > .nav-group > button')].filter(seen).map((e) => Math.round(e.getBoundingClientRect().top)));
  return { links: seen(links), inBar: seen(links) && r.top >= bar.top - 1 && r.bottom <= bar.bottom + 1, rows: tops.size, menu: seen(document.querySelector('.menu-toggle')), dock: seen(document.querySelector('.mobile-dock')), pushed: parseFloat(getComputedStyle(document.body).paddingLeft), second: seen(document.querySelector('.btn.nav-launch')) };
})()`;

const pause = (milliseconds: number): Promise<void> => new Promise((resolve) => setTimeout(resolve, milliseconds));
/** The browser's own word that it gave up the dissolve between two pages: no script of a page makes it (see `ghost-engine-only-page.test.ts`). */
const gaveUpTheDissolve = (line: string): boolean => /\btransition\b/i.test(line) && /\b(aborted|skipped)\b/.test(line);
/** What this stand's markets are worth together with the kept token, in SOL: what the front page has to add up to. */
const worthOf = (n: number): number => Number(standValuation(n) / 1_000_000_000n) + Number(standValuation(n) % 1_000_000_000n) / 1e9;
const ALL_WORTH = Number(KEPT_CAP_SOL) + Array.from({ length: STAND_MARKETS }, (_, n) => worthOf(n)).reduce((sum, worth) => sum + worth, 0);
const POOLS = Array.from({ length: STAND_MARKETS }, (_, n) => n).filter((n) => n % 5 === 0).length;

describe.skipIf(!ALL)('the site in a launchpad\'s shape, in a browser', () => {
  let stand: PadStand | undefined;
  let browser: Browser | undefined;
  let page: BrowserPage | undefined;
  let reached = 0;
  const cameAfter = (step: number): { s: PadStand; p: BrowserPage } => {
    expect(reached, 'an earlier step of this file did not get through').toBe(step);
    if (!stand || !page) throw new Error('the stand or the browser is not up');
    return { s: stand, p: page };
  };
  const picture = async (p: BrowserPage, name: string): Promise<void> => {
    if (!PICTURES) return;
    mkdirSync(PICTURES, { recursive: true });
    writeFileSync(join(PICTURES, name), await p.window());
  };
  /** Opens a page and waits until its fonts are in and its lists have had the time to fill. */
  const open = async (p: BrowserPage, s: PadStand, path: string, settle = 900): Promise<void> => {
    await p.goto(`${s.origin}${path}`);
    for (let i = 0; i < 40 && !(await p.evaluate<boolean>(`document.fonts.status === 'loaded'`)); i++) await pause(100);
    await pause(settle);
  };
  /** The front page, once its cards have what the service shows of them: or as far as it gets without. */
  const openFront = async (p: BrowserPage, s: PadStand, valued = true): Promise<void> => {
    await open(p, s, '/');
    await p.until('#home-count', (text) => text !== 'Reading…' && text !== 'No token yet', 30_000);
    if (valued) await p.until(`${ENGINE_CARD} .pad-card-value b`, (text) => text !== '—', 30_000);
    await pause(500);
  };
  const symbols = (p: BrowserPage): Promise<string[]> => p.evaluate<string[]>(`[...document.querySelectorAll('#home-cards > li .engine-market-symbol')].map((e) => e.textContent)`);
  afterAll(async () => {
    await browser?.close();
    await stand?.close();
  });

  it('stands: the build made for the engine alone, behind this site\'s own headers, and a browser in front of it', async () => {
    expect(reached).toBe(0);
    expect(builtFor(WEB ?? ''), 'the site was not built with GHOST_ENGINE_ONLY=YES').toEqual({ pages: true, marked: true });
    stand = await padStand(WEB ?? '');
    expect(stand.ring).toMatch(/^[1-9A-HJ-NP-Za-km-z]{32,44}$/);
    browser = await startBrowser(PROGRAM ?? '');
    page = await browser.page();
    console.log(`pad: the browser is ${browser.version}`);
    reached = 1;
  }, 120_000);

  it('puts the notice of a first visit over the page, to be read to its end with the wheel and accepted once', async () => {
    const { s, p } = cameAfter(1);
    await p.size(1440, 900, false);
    await open(p, s, '/');
    expect(await p.evaluate<boolean>(`document.querySelector('dialog.quantum-notice')?.open === true`)).toBe(true);
    // The notice scrolls inside itself, as it did before pages were shown a screen at a time: nothing of that is left in it.
    expect(await p.evaluate<[boolean, number]>(`[document.querySelector('dialog.quantum-notice').hasAttribute('data-paged'), document.querySelectorAll('dialog.quantum-notice .os-pager').length]`)).toEqual([false, 0]);
    const words = await letIn(p, '#home-launch');
    expect(words).toMatch(/read to its end with the wheel \(\d+ turns\)|on screen to its end without a turn of the wheel/);
    console.log(`pad: ${words}`);
    // Accepted once in this browser: no later page of this file is under it.
    await open(p, s, '/rings');
    expect(await p.evaluate<boolean>(`document.querySelector('dialog[open]') === null`)).toBe(true);
    reached = 2;
  }, 180_000);

  it('lets every page scroll as a page does, and none run out of its window sideways, at four sizes; the navigation is a bar across the top, with the dock under a phone\'s thumb', async () => {
    const { s, p } = cameAfter(2);
    const wrong: string[] = [];
    const said: string[] = [];
    for (const size of SIZES) {
      await p.size(size.width, size.height, size.phone);
      let tallest = { path: '', height: 0 };
      let longer = 0;
      for (const path of PAGES) {
        await open(p, s, path, path === '/' || path === '/ghost-engine' ? 1500 : 800);
        const where = `${path} at ${size.width}x${size.height}`;
        const [lines, height] = await p.evaluate<[string[], number]>(WRONG(size.width));
        for (const line of lines) wrong.push(`${where}: ${line}`);
        if (height > tallest.height) tallest = { path, height };
        if (height > size.height + 1) longer += 1;
        const nav = await p.evaluate<{ links: boolean; inBar: boolean; rows: number; menu: boolean; dock: boolean; pushed: number; second: boolean }>(NAVIGATION);
        // No rail at any width: the page begins at the window's left edge.
        expect(nav.pushed, `${where}: the page is pushed in from the left, as beside a rail`).toBe(0);
        if (size.width >= 1180) {
          // On a desk the links are one row in the bar, and nothing else leads to the launch form from the bar.
          expect([nav.links, nav.inBar, nav.rows, nav.menu, nav.dock, nav.second], where).toEqual([true, true, 1, false, false, false]);
        } else {
          // On a narrower window the links are behind the bar's button until it is pressed; up to a tablet's width the dock is under the page.
          expect([nav.links, nav.menu, nav.dock], where).toEqual([false, true, size.width <= 820]);
        }
      }
      said.push(`${size.name} (${size.width}x${size.height}): ${PAGES.length} pages, ${longer} of them longer than the window, the longest ${tallest.path} (${tallest.height} points)`);
    }
    expect(wrong, 'pages that do not scroll as a page does, or run out of their window').toEqual([]);
    console.log(`pad: every page scrolls as a page does and none runs out of its window sideways. ${said.join('; ')}.`);
    expect(p.errors().filter((line) => !gaveUpTheDissolve(line)), 'a page left an error uncaught').toEqual([]);
    reached = 3;
  }, 900_000);

  it('opens the front page as a launchpad: what to do first, four figures, the newest launch, and every token as a card with what it is worth in dollars and its curve in steps', async () => {
    const { s, p } = cameAfter(3);
    await p.size(1440, 900, false);
    const before = s.asked.length;
    await openFront(p, s);
    expect(await p.evaluate<string>(`document.querySelector('#home-title').textContent`)).toBe('Launch a token. Trade it on its curve.');
    expect(await p.evaluate<string | null>(`document.querySelector('#home-launch').getAttribute('href')`)).toBe('/create');
    // In the bar: what a SOL costs, as this site's own route hands it out.
    expect([await p.shown('.nav-actions .pad-sol'), (await p.text('.nav-actions .pad-sol b')).trim()]).toEqual([true, `$${STAND_SOL_USD.toFixed(2)}`]);
    // The four figures: every token, how many on a curve and in a pool, and what all of them are worth together.
    for (let i = 0; i < 60 && (await p.evaluate<boolean>(`!document.querySelector('#home-cap-note').hidden`)); i++) await pause(250);
    expect([(await p.text('#home-n')).trim(), (await p.text('#home-on-curve')).trim(), (await p.text('#home-in-pool')).trim(), (await p.text('#home-cap')).trim(), await p.evaluate<boolean>(`document.querySelector('#home-cap-note').hidden`)]).toEqual([
      String(1 + STAND_MARKETS),
      String(STAND_MARKETS - POOLS),
      String(POOLS + 1),
      usdText(ALL_WORTH * STAND_SOL_USD),
      true,
    ]);
    // What the markets are shown to be worth, the page asked this site in as few questions as hold them all, and of no market by itself.
    const questions = s.asked.slice(before).filter((path) => path === '/ghost-engine/views').length;
    expect([questions, s.asked.slice(before).filter((path) => path.startsWith('/ghost-engine/market/')).length]).toEqual([Math.ceil(STAND_MARKETS / VIEWS_A_QUESTION), 0]);
    // A dozen cards as the page opens, the kept token first and then the newest market; the newest has a line of its own.
    const newest = STAND_MARKETS - 1;
    expect(await symbols(p)).toEqual(['PRV', ...Array.from({ length: CARDS_A_TIME - 1 }, (_, i) => `GM${STAND_MARKETS - i}`)]);
    expect([(await p.text('#home-count')).trim(), (await p.text('#home-newest-symbol')).trim(), (await p.text('#home-more')).trim()]).toEqual([`${1 + STAND_MARKETS} tokens`, `GM${STAND_MARKETS}`, `Show ${CARDS_A_TIME} more`]);
    // The newest market's card: what the service shows it to be worth, in dollars, and its curve in steps.
    const card = `${ENGINE_CARD}[data-state="${newest % 5 === 0 ? 'pool' : 'curve'}"]`;
    const first = `#home-cards > li:nth-child(2)`;
    expect(await p.evaluate<boolean>(`document.querySelector(${JSON.stringify(first)}).matches(${JSON.stringify(card)})`)).toBe(true);
    const progress = standProgress(newest);
    expect([(await p.text(`${first} .pad-card-value b`)).trim(), (await p.text(`${first} .pad-meter-words`)).trim()]).toEqual([usdText(worthOf(newest) * STAND_SOL_USD), newest % 5 === 0 ? 'Curve complete' : `Curve ${percentWords(progress)}`]);
    expect(await p.evaluate<[number, number]>(`[document.querySelectorAll(${JSON.stringify(`${first} .pad-meter i`)}).length, document.querySelectorAll(${JSON.stringify(`${first} .pad-meter i.on`)}).length]`)).toEqual([METER_STEPS, meterSteps({ state: newest % 5 === 0 ? 'pool' : 'curve', progress })]);
    // The steps rise: each is taller than the one before it.
    const heights = await p.evaluate<number[]>(`[...document.querySelectorAll(${JSON.stringify(`${first} .pad-meter i`)})].map((e) => e.getBoundingClientRect().height)`);
    expect(heights.every((height, n) => n === 0 || height > (heights[n - 1] ?? 0))).toBe(true);
    // The whole card leads to the market: under the pointer, anywhere on it, is its link.
    expect(await p.evaluate<string>(`(() => { const part = document.querySelector(${JSON.stringify(`${first} .pad-card-figures`)}); part.scrollIntoView({ block: 'center', behavior: 'instant' }); const r = part.getBoundingClientRect(); const under = document.elementFromPoint(r.left + r.width / 2, r.top + r.height / 2); return under?.closest('a')?.getAttribute('href') ?? 'no link under the pointer'; })()`)).toMatch(/^\/ghost-engine\?mint=[1-9A-HJ-NP-Za-km-z]{32,44}$/);
    // The kept token keeps the figures this site has of it: what it is worth and what was traded in a day, in dollars.
    expect([(await p.text(`${KEPT_CARD} .pad-card-value b`)).trim(), (await p.text(`${KEPT_CARD} .pad-figure:not(.pad-card-value) b`)).trim(), (await p.text(`${KEPT_CARD} .pad-badge`)).trim()]).toEqual([usdText(Number(KEPT_CAP_SOL) * STAND_SOL_USD), usdText((Number(KEPT_VOLUME_24H) / 1e9) * STAND_SOL_USD), 'Meteora pool']);
    // No card of an engine market shows what the engine does not publish: no chart, no change, no volume.
    expect(await p.evaluate<number>(`document.querySelectorAll('${ENGINE_CARD} svg:not(.token-avatar svg), ${ENGINE_CARD} canvas, ${ENGINE_CARD} .pad-change').length`)).toBe(0);
    await picture(p, 'v69-the-front-page-on-a-desk.png');
    // More cards, a dozen a press, until every token has one.
    let presses = 0;
    for (; presses < 10 && (await p.shown('#home-more')); presses++) {
      await p.press('#home-more');
      await pause(120);
    }
    expect([presses, await p.count('#home-cards > li')]).toEqual([Math.ceil((1 + STAND_MARKETS) / CARDS_A_TIME) - 1, 1 + STAND_MARKETS]);
    expect(p.errors().filter((line) => !gaveUpTheDissolve(line))).toEqual([]);
    console.log(`pad: the front page shows ${1 + STAND_MARKETS} tokens, ${STAND_MARKETS - POOLS} on a curve and ${POOLS + 1} in a pool, worth ${usdText(ALL_WORTH * STAND_SOL_USD)} together at $${STAND_SOL_USD.toFixed(2)} a SOL; ${CARDS_A_TIME} cards a time, the rest after ${presses} presses; what the ${STAND_MARKETS} markets of the engine are shown to be worth came in ${questions} answers; a curve is ${METER_STEPS} steps that rise.`);
    reached = 4;
  }, 180_000);

  it('orders, picks and searches the cards with the keys over them, and lays them out as rows', async () => {
    const { s, p } = cameAfter(4);
    await p.size(1440, 900, false);
    await openFront(p, s);
    const all = [{ symbol: 'PRV', worth: Number(KEPT_CAP_SOL), curve: -1 }, ...Array.from({ length: STAND_MARKETS }, (_, n) => ({ symbol: `GM${n + 1}`, worth: worthOf(n), curve: n % 5 === 0 ? -1 : standProgress(n) }))];
    // What is worth most first.
    await p.press('#home-sorts button[data-sort="value"]');
    const byWorth = [...all].sort((a, b) => b.worth - a.worth).map((one) => one.symbol);
    expect(await symbols(p)).toEqual(byWorth.slice(0, CARDS_A_TIME));
    // The curves nearest to complete first.
    await p.press('#home-sorts button[data-sort="curve"]');
    const byCurve = all.filter((one) => one.curve >= 0).sort((a, b) => b.curve - a.curve).map((one) => one.symbol);
    const shown = await symbols(p);
    const tiesApart = (list: string[]): number[] => list.map((symbol) => all.find((one) => one.symbol === symbol)?.curve ?? -1);
    // Two curves that are equally far along may stand either way round: what is compared is how far each is.
    expect(tiesApart(shown)).toEqual(tiesApart(byCurve.slice(0, CARDS_A_TIME)));
    expect(await p.evaluate<string[]>(`[...document.querySelectorAll('#home-sorts button')].map((b) => b.getAttribute('aria-pressed'))`)).toEqual(['false', 'false', 'true']);
    await p.press('#home-sorts button[data-sort="new"]');
    // Only the pools; only the curves.
    await p.press('#home-filters button[data-filter="pool"]');
    expect([(await p.text('#home-count')).trim(), await p.count('#home-cards > li'), await p.count('#home-cards > li:not([data-state="pool"])')]).toEqual([`${POOLS + 1} of ${1 + STAND_MARKETS} tokens`, POOLS + 1, 0]);
    await p.press('#home-filters button[data-filter="curve"]');
    expect([(await p.text('#home-count')).trim(), await p.count('#home-cards > li:not([data-state="curve"])')]).toEqual([`${STAND_MARKETS - POOLS} of ${1 + STAND_MARKETS} tokens`, 0]);
    await p.press('#home-filters button[data-filter="all"]');
    // A search by a part of a symbol, whatever the case; by the address of one token; and one that finds nothing.
    const withGm3 = all.filter((one) => one.symbol.toLowerCase().includes('gm3')).length;
    await p.fill('#home-search', 'gm3');
    expect([(await p.text('#home-count')).trim(), await p.count('#home-cards > li')]).toEqual([`${withGm3} of ${1 + STAND_MARKETS} tokens`, Math.min(withGm3, CARDS_A_TIME)]);
    await p.fill('#home-search', PLATFORM_TOKEN);
    expect([(await p.text('#home-count')).trim(), await symbols(p)]).toEqual([`1 of ${1 + STAND_MARKETS} tokens`, ['PRV']]);
    await p.fill('#home-search', 'no token is called this');
    expect([(await p.text('#home-count')).trim(), await p.count('#home-cards > li'), await p.shown('#home-empty'), (await p.text('#home-empty')).trim(), await p.shown('#home-more')]).toEqual([`None of the ${1 + STAND_MARKETS} tokens fits`, 0, true, 'No token fits. Clear the search, or pick All.', false]);
    await p.fill('#home-search', '');
    expect(await p.count('#home-cards > li')).toBe(CARDS_A_TIME);
    // As rows: the same cards, a line each, and the choice is kept for the next visit.
    const tall = await p.evaluate<number>(`document.querySelector('#home-cards > li').getBoundingClientRect().height`);
    await p.press('#home-views button[data-view="rows"]');
    const [layout, low, wide] = await p.evaluate<[string | null, number, number]>(`(() => { const list = document.querySelector('#home-cards'); const row = list.querySelector('li').getBoundingClientRect(); return [list.getAttribute('data-view'), row.height, row.width / list.getBoundingClientRect().width]; })()`);
    expect(layout).toBe('rows');
    expect(low).toBeLessThan(tall / 2);
    expect(wide).toBeGreaterThan(0.98);
    await picture(p, 'v69-the-tokens-as-rows-on-a-desk.png');
    await openFront(p, s);
    expect(await p.evaluate<string | null>(`document.querySelector('#home-cards').getAttribute('data-view')`)).toBe('rows');
    await p.press('#home-views button[data-view="cards"]');
    expect(await p.evaluate<string | null>(`document.querySelector('#home-cards').getAttribute('data-view')`)).toBe('cards');
    console.log(`pad: the keys over the cards order them by worth and by how near a curve is to complete, pick ${POOLS + 1} pools or ${STAND_MARKETS - POOLS} curves, a search finds ${withGm3} by a part of a symbol and one by its address, and the rows are the same cards a line each.`);
    reached = 5;
  }, 180_000);

  it('says the same in SOL where this site has no price, and shows no figure where the service does not answer or was asked too often: nothing is made up', async () => {
    const { s, p } = cameAfter(5);
    await p.size(1440, 900, false);
    // No price: every figure is in SOL, the bar shows no price, and no line speaks of dollars.
    s.losePrice();
    await openFront(p, s);
    for (let i = 0; i < 60 && (await p.evaluate<boolean>(`!document.querySelector('#home-cap-note').hidden`)); i++) await pause(250);
    expect([(await p.text('#home-cap')).trim(), (await p.text(`${KEPT_CARD} .pad-card-value b`)).trim(), (await p.text(`#home-cards > li:nth-child(2) .pad-card-value b`)).trim()]).toEqual([solWords(ALL_WORTH), solWords(Number(KEPT_CAP_SOL)), solWords(worthOf(STAND_MARKETS - 1))]);
    expect([await p.shown('.nav-actions .pad-sol'), await p.evaluate<boolean>(`document.querySelector('#home-usd-note').hidden`)]).toEqual([false, true]);
    expect(await p.text('main')).not.toContain('$');
    s.restore();
    // The service does not answer: a card of an engine market says where it stands, which the ledger says, and shows no worth and no share of its curve.
    // (This site keeps what the service said of a market half a minute for a card. The stand's clock is put past that: the site has to ask the service.)
    s.loseService();
    const before = s.asked.length;
    await openFront(p, s, false);
    await pause(1500);
    // One question, which this site could not answer; the second, for the rest of the markets, is not asked.
    const asks = s.asked.slice(before).filter((path) => path === '/ghost-engine/views').length;
    expect(asks, 'how often the page asked a site whose service does not answer').toBe(1);
    expect(await p.evaluate<string[]>(`[...new Set([...document.querySelectorAll('${ENGINE_CARD} .pad-card-value b')].map((e) => e.textContent))]`)).toEqual(['—']);
    expect(await p.evaluate<string[]>(`[...new Set([...document.querySelectorAll('${ENGINE_CARD}[data-state="curve"] .pad-meter-words')].map((e) => e.textContent))]`)).toEqual(['On its curve']);
    expect(await p.evaluate<number>(`document.querySelectorAll('${ENGINE_CARD}[data-state="curve"] .pad-meter i.on').length`)).toBe(0);
    // A pool's curve is complete: that is the ledger's to say, with or without the service.
    expect(await p.evaluate<string[]>(`[...new Set([...document.querySelectorAll('${ENGINE_CARD}[data-state="pool"] .pad-meter-words')].map((e) => e.textContent))]`)).toEqual(['Curve complete']);
    // The sum is of the one token that has a figure, and the page says so.
    expect([(await p.text('#home-cap')).trim(), (await p.text('#home-cap-note')).trim(), (await p.text('#home-n')).trim()]).toEqual([usdText(Number(KEPT_CAP_SOL) * STAND_SOL_USD), `counting 1 of ${1 + STAND_MARKETS} tokens`, String(1 + STAND_MARKETS)]);
    s.restore();
    // Asked too often: the same, and the page stops asking.
    const again = s.asked.length;
    s.tooOften();
    await openFront(p, s, false);
    await pause(1500);
    const refused = s.asked.slice(again).filter((path) => path === '/ghost-engine/views').length;
    expect(refused).toBe(1);
    expect(await p.evaluate<string[]>(`[...new Set([...document.querySelectorAll('${ENGINE_CARD} .pad-card-value b')].map((e) => e.textContent))]`)).toEqual(['—']);
    s.restore();
    // Reading the list again asks again, and the figures are back.
    await p.press('#home-markets-again');
    expect(await p.until(`${ENGINE_CARD} .pad-card-value b`, (text) => text !== '—', 30_000)).toBe(usdText(worthOf(STAND_MARKETS - 1) * STAND_SOL_USD));
    console.log(`pad: without a price the front page says ${solWords(ALL_WORTH)} and shows no dollars; where the service did not answer, and where this site was asked too often, the page asked once and no more, and showed no worth and no share of a curve for any market.`);
    reached = 6;
  }, 240_000);

  it('opens the launch form with its summary beside it: drawn again as a visitor types, with the rules of every launch, the four steps, and a button that is off while the ring waits', async () => {
    const { s, p } = cameAfter(6);
    await p.size(1440, 900, false);
    await open(p, s, '/create', 1500);
    expect((await p.text('main h1')).trim()).toBe('Launch a token');
    expect([(await p.text('#launch-preview-name')).trim(), (await p.text('#launch-preview-symbol')).trim(), (await p.text('#launch-preview-fee')).trim(), (await p.text('#launch-fee')).trim()]).toEqual(['Your token', 'SYMBOL', '3% fee', '3%']);
    const mark = `document.querySelector('#launch-art svg').innerHTML`;
    const empty = await p.evaluate<string>(mark);
    await p.fill('#engine-launch-name', 'Paper Lantern');
    await p.fill('#engine-launch-symbol', 'lamp');
    await p.press('#engine-launch-fee label[data-bps="400"]');
    expect([(await p.text('#launch-preview-name')).trim(), (await p.text('#launch-preview-symbol')).trim(), (await p.text('#launch-preview-fee')).trim(), (await p.text('#launch-fee')).trim()]).toEqual(['Paper Lantern', 'LAMP', '4% fee', '4%']);
    expect(await p.evaluate<string>(`new FormData(document.querySelector('#engine-launch-form')).get('bps')`)).toBe('400');
    // The mark is drawn from the symbol: another symbol, another mark.
    expect(await p.evaluate<string>(mark)).not.toBe(empty);
    // What is typed is shown as text: nothing of it becomes markup.
    await p.fill('#engine-launch-name', '<img src=x onerror=alert(1)>');
    expect([(await p.text('#launch-preview-name')).trim(), await p.count('#launch-preview-name *'), await p.count('.pad-summary img')]).toEqual(['<img src=x onerror=alert(1)>', 0, 0]);
    await p.fill('#engine-launch-name', 'Paper Lantern');
    // The rules of every launch, and what its first and its last price are in dollars at this site's price of SOL.
    const rules = (await p.text('#launch-rules')).replace(/\s+/g, ' ');
    for (const said of ['1,000,000,000', '30 SOL', '420 SOL', '3 of 10', 'Nobody can take it out.', '0.015 SOL', `about ${usdText(30 * STAND_SOL_USD)}`, `about ${usdText(420 * STAND_SOL_USD)}`]) expect(rules, said).toContain(said);
    // The four steps of a launch stand beside the form, none begun; the ring of this stand waits, so the button is off and its line says why.
    expect(await p.evaluate<Array<string | null>>(`[...document.querySelectorAll('#engine-launch-steps li')].map((step) => step.getAttribute('data-state'))`)).toEqual(['waiting', 'waiting', 'waiting', 'waiting']);
    expect(await p.until('#engine-launch-state', (text) => !text.includes('…') && text !== 'Three transactions, each signed by you alone.', 30_000)).toMatch(/waits to be activated|not connected/);
    expect(await p.evaluate<[boolean, string | null]>(`[document.querySelector('#engine-launch').disabled, document.querySelector('#engine-launch-form').getAttribute('data-launch')]`)).toEqual([true, 'closed']);
    // On a desk the summary stands beside the form, and stays in sight while the page under it is scrolled.
    const beside = await p.evaluate<[number, number, number, number]>(`(() => { const f = document.querySelector('.pad-form').getBoundingClientRect(); const a = document.querySelector('.pad-summary').getBoundingClientRect(); return [f.right, a.left, f.top, a.top]; })()`);
    expect(beside[1]).toBeGreaterThan(beside[0]);
    expect(Math.abs(beside[3] - beside[2])).toBeLessThan(4);
    await picture(p, 'v69-the-launch-form-on-a-desk.png');
    // On a phone: the form, then the summary with the button, then the notes; all of it one column.
    await p.size(390, 844, true);
    await open(p, s, '/create', 1200);
    const column = await p.evaluate<number[]>(`['.pad-form', '.pad-summary', '.pad-notes'].flatMap((part) => { const r = document.querySelector(part).getBoundingClientRect(); return [Math.round(r.top + scrollY), Math.round(r.left), Math.round(r.width)]; })`);
    expect(column[0]).toBeLessThan(column[3] ?? 0);
    expect(column[3]).toBeLessThan(column[6] ?? 0);
    expect(new Set([column[1], column[4], column[7]]).size).toBe(1);
    expect(await p.evaluate<string>(`getComputedStyle(document.querySelector('.pad-summary')).position`)).toBe('static');
    await picture(p, 'v69-the-launch-form-on-a-phone.png');
    await p.evaluate(`document.querySelector('.pad-summary').scrollIntoView()`);
    await pause(200);
    await picture(p, 'v69-the-summary-of-a-launch-on-a-phone.png');
    expect(p.errors().filter((line) => !gaveUpTheDissolve(line))).toEqual([]);
    console.log(`pad: the launch form's summary is drawn from what is typed, as text; it says the first and the last price of the curve in dollars (${usdText(30 * STAND_SOL_USD)} and ${usdText(420 * STAND_SOL_USD)}), carries the four steps of a launch, and its button is off while the ring waits.`);
    reached = 7;
  }, 180_000);

  it('still shows on the page of the rings this site\'s ring and no other, with the mark and a drawing that moves, and the register where the site is told no program', async () => {
    const { s, p } = cameAfter(7);
    for (const size of [SIZES[1], SIZES[3]]) {
      await p.size(size.width, size.height, size.phone);
      await open(p, s, '/rings', 1200);
      expect(await p.evaluate<string | null>(`document.querySelector('#rings').getAttribute('data-view')`)).toBe('rings');
      expect([await p.count('.gr-card'), await p.count('.rg-ring')], 'one card, and no card of another ring').toEqual([1, 0]);
      const card = await p.evaluate<string>(`document.querySelector('.gr-card').textContent`);
      for (const part of [ENGINE_PROGRAM, s.ring, 'This site\'s ring', 'Not activated', 'The GHOST engine\'s ring', 'Its program', 'Its registration with the pool', 'Confidential, not anonymous', 'has not been audited']) expect(card, part).toContain(part);
      expect(card).not.toMatch(/untraceable|mixer|invisible|anonymous(?! *:)/i);
      expect(await p.evaluate<string[]>(`[...document.querySelectorAll('.gr-card .gr-orbit')].map((e) => getComputedStyle(e).animationName)`)).toEqual(['gr-turn', 'gr-turn', 'gr-turn']);
      // Its six facts stand three in a row, at every width.
      expect(await p.evaluate<number[]>(`(() => { const tops = [...document.querySelectorAll('.gr-card .gr-facts > div')].map((e) => Math.round(e.getBoundingClientRect().top)); return [tops.length, new Set(tops).size]; })()`)).toEqual([6, 2]);
      // What the lead of the card says is all there: no part of it is cut short behind a button.
      expect(await p.count('.gr-card .os-more')).toBe(0);
      await p.evaluate(`document.querySelector('.gr-card').scrollIntoView({ block: 'center' })`);
      await pause(200);
      await picture(p, `v69-this-sites-ring-${size.phone ? 'on-a-phone' : 'on-a-desk'}.png`);
    }
    // A visitor who asked for less motion is shown the drawings standing still, on the rings' page and on the front page.
    await p.lessMotion(true);
    await open(p, s, '/rings', 1200);
    expect(await p.evaluate<string[]>(`[...document.querySelectorAll('.gr-card .gr-orbit, .gr-card .gr-steps li')].map((e) => getComputedStyle(e).animationName)`)).toEqual(['none', 'none', 'none', 'none', 'none', 'none']);
    await open(p, s, '/');
    expect(await p.evaluate<string>(`getComputedStyle(document.querySelector('.gh-sweep')).animationName`)).toBe('none');
    await p.lessMotion(false);
    await open(p, s, '/');
    expect(await p.evaluate<string>(`getComputedStyle(document.querySelector('.gh-sweep')).animationName`)).toBe('gh-sweep');
    // A site that is not told which program is the engine's has no ring of its own: the page is the register, as before.
    s.loseRing();
    await open(p, s, '/rings?view=rings', 1200);
    expect([await p.count('.gr-card'), await p.count('.rg-ring')]).toEqual([0, 3]);
    s.restore();
    console.log(`pad: the page of the rings shows this site's ring alone (${ENGINE_PROGRAM}, registered at ${s.ring}), with the mark and a drawing that moves, and the register of three where the site is told no program.`);
    reached = 8;
  }, 240_000);

  it('shows the wallet in use on the front page, what everyone can see of it, and what it holds as a list that scrolls with its page', async () => {
    const { s, p } = cameAfter(8);
    await p.size(390, 844, true);
    // No wallet yet: the card says so, and shows no figure.
    await openFront(p, s);
    expect([await p.evaluate<string | null>(`document.querySelector('#home-wallet').getAttribute('data-state')`), (await p.text('#home-wallet-sol')).trim(), (await p.text('#home-wallet-held')).trim()]).toEqual(['none', '—', '—']);
    await picture(p, 'v69-the-front-page-on-a-phone.png');
    await open(p, s, '/wallet');
    await p.fill('#create-pass', PASSPHRASE);
    await p.fill('#create-pass2', PASSPHRASE);
    await p.press('#create-form button[type="submit"]');
    for (let i = 0; i < 80 && !(await p.evaluate<boolean>(`!document.querySelector('#view-wallet').hidden`)); i++) await pause(250);
    expect(await p.shown('#view-wallet')).toBe(true);
    if (await p.shown('#backup-done')) await p.press('#backup-done');
    for (let i = 0; i < 80 && (await p.count('#public-holdings .holding-card')) !== STAND_HELD; i++) await pause(250);
    expect(await p.count('#public-holdings .holding-card'), 'what the wallet holds in public').toBe(STAND_HELD);
    await pause(600);
    // Every holding is on the page at once, and the page is longer than the window: it scrolls, and no pager turns the list.
    expect(await p.evaluate<[number, number, boolean]>(`[[...document.querySelectorAll('#public-holdings .holding-card')].filter((card) => card.getClientRects().length > 0).length, document.querySelectorAll('.os-rows-bar, .os-pager').length, document.documentElement.scrollHeight > innerHeight]`)).toEqual([STAND_HELD, 0, true]);
    const [lines] = await p.evaluate<[string[], number]>(WRONG(SIZES[1].width));
    expect(lines, 'the wallet\'s page with a wallet in it').toEqual([]);
    await p.evaluate(`document.querySelector('#public-holdings').scrollIntoView()`);
    await pause(200);
    await picture(p, 'v69-what-a-wallet-holds-on-a-phone.png');
    // The front page now shows that wallet: its SOL and how many tokens it holds, which is what everyone can see of it.
    await openFront(p, s);
    expect(await p.evaluate<string | null>(`document.querySelector('#home-wallet').getAttribute('data-state')`)).toBe('open');
    expect(await p.until('#home-wallet-sol', (text) => text !== '…' && text !== '—', 30_000)).toBe('2.34 SOL');
    expect([(await p.text('#home-wallet-held')).trim(), await p.shown('#home-wallet-name')]).toEqual([`${STAND_HELD} tokens`, true]);
    expect((await p.text('#home-wallet-state')).trim()).toBe('What everyone can see of this wallet. What it holds in the shielded pool is on the wallet page.');
    await p.size(1440, 900, false);
    await openFront(p, s);
    await p.until('#home-wallet-sol', (text) => text !== '…' && text !== '—', 30_000);
    await picture(p, 'v69-the-front-page-with-a-wallet-on-a-desk.png');
    expect(p.errors().filter((line) => !gaveUpTheDissolve(line)), 'a page left an error uncaught').toEqual([]);
    console.log(`pad: the front page's card of the wallet shows 2.34 SOL and ${STAND_HELD} tokens, what everyone can see of it; the wallet's page lists all ${STAND_HELD} holdings at once and scrolls.`);
    reached = 9;
  }, 240_000);
});

if (!ALL) describe('the site in a launchpad\'s shape, in a browser', () => {
  it.skip('needs the site as a build for the engine alone made it (GHOST_PAD_WEB) and a browser', () => undefined);
});
