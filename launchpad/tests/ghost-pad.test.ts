/**
 * This site in a launchpad's shape, on paper: the bar across the top, the
 * front page's cards and how they are ordered, picked and counted, a curve
 * drawn as steps, what the cards ask this site of their markets and what
 * this site's route answers, and the launch form with its summary. Nothing
 * here needs a browser: the pages are read as they are written, and the
 * reckoning is run.
 *
 * What only a browser can show (that a page scrolls and nothing runs out
 * of the window sideways, that a key reorders the cards) is the test in a
 * browser's: `ghost-pad-page.test.ts`.
 */
import express from 'express';
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import type { AddressInfo } from 'node:net';
import { describe, expect, it } from 'vitest';
import { ghostEngineRouter } from '../server/src/ghost-engine.js';
import { RateLimiter } from '../server/src/http.js';
import { DoorError, type GhostDoors } from '../shared/src/ghost-engine/doors.js';
import { FEE_TIERS_BPS, GRADUATION_VALUATION, SUPPLY } from '../shared/src/ghost-engine/profile.js';
import { EngineUnavailable, VIEWS_A_QUESTION } from '../shared/src/ghost-engine/site.js';
import {
  CARDS_A_TIME, METER_STEPS, MOST_VIEWS, PAD_FILTERS, PAD_SORTS, type PadCard, VIEWS_A_QUESTION as PAGE_VIEWS_A_QUESTION, askViews, badgeWords, countWords, matches, meterSteps, meterWords, orderCards, percentWords, pickCards, readFilter,
  readSort, readView, solWords, tilesOf, valuedWords, worthWords,
} from '../web/src/ghost-pad.js';
import { solPriceWords } from '../web/src/pad.js';
import { NO_USD, type Usd } from '../web/src/usd.js';

const read = (path: string): string => readFileSync(new URL(path, import.meta.url), 'utf8');
const there = (path: string): boolean => existsSync(new URL(path, import.meta.url));

const PRV = 'GKg5RfhuCVprXSyESwpNznuzrWD5mCmjeg1eb1LejyZP';
const A = 'DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp';
const B = 'FpgJWBu2xjZSFKgTU3hSE6Wjt3HFjNuLbULo6KV3f8AJ';
const C = '4SzSXhgfpshaubUusMSNu6ePP7Ysmi9yDyeMN37vjgr7';
const D = 'So11111111111111111111111111111111111111112';
const PRICED: Usd = { solUsd: 200, at: 1_796_000_000 };

/** The addresses above as the engine's doors take a mint: 32 bytes in lower-case hex. */
const HEX = new Map<string, string>([
  [A, 'b7013c7a0f2b36ae506ac6748b225863a517de68b3ea8756d9c5a594ceee003d'],
  [B, 'dc3a5a897249314c17485bb8bd0c8f4c7283c92d5f4c31086088f856f55744a7'],
  [D, '069b8857feab8184fb687f634618c035dac439dc1aeb3b5598a0f00000000001'],
]);

/** A service that shows every market whose mint is of one byte repeated, but `ee`, and counts what it was asked. */
function stand(asked: string[], down: () => Set<string>): GhostDoors {
  const no = async (): Promise<never> => {
    throw new Error('the cards ask this of nobody');
  };
  return {
    status: no,
    work: no,
    quote: no,
    register: no,
    claim: no,
    opening: no,
    market: async (mint) => {
      asked.push(`market ${mint}`);
      if (down().has(mint)) throw new DoorError('/market', 502, '', 'the service did not answer');
      if (mint.startsWith('ee')) return { shown: false, why: 'no_such_market' };
      return { shown: true, slot: 288n, phase: 'curve', valuation: 30_000_000_000n + BigInt(Number.parseInt(mint.slice(0, 1), 16)) * 1_000_000_000n };
    },
  };
}

/** This site's own routes to the engine, over real HTTP, in front of the doors given, with the clock given. */
async function withSite(doors: GhostDoors | undefined, now: () => number, limiter: RateLimiter, run: (url: string) => Promise<void>): Promise<void> {
  const app = express();
  app.use('/api/ghost-engine', ghostEngineRouter(undefined, limiter, { ...(doors ? { doors } : {}), now }));
  const server = app.listen(0, '127.0.0.1');
  try {
    await new Promise<void>((resolve, reject) => {
      server.once('listening', resolve);
      server.once('error', reject);
    });
    await run(`http://127.0.0.1:${(server.address() as AddressInfo).port}/api/ghost-engine`);
  } finally {
    await new Promise<void>((resolve, reject) => server.close((error) => (error ? reject(error) : resolve())));
  }
}

function card(mint: string, over: Partial<PadCard> = {}): PadCard {
  return { mint, symbol: 'TKN', name: 'A token', kind: 'engine', state: 'curve', created: 100n, worthSol: null, progress: null, ...over };
}

describe('the cards of the front page', () => {
  it('lights one step for each twentieth of a curve that is complete, all of them for a pool and none where nothing is known', () => {
    expect(METER_STEPS).toBe(20);
    const lit = (progress: number | null, state: PadCard['state'] = 'curve'): number => meterSteps({ state, progress });
    expect([lit(0), lit(0.049), lit(0.05), lit(0.3078), lit(0.5), lit(0.999), lit(1)]).toEqual([0, 0, 1, 6, 10, 19, 20]);
    // A pool is complete whatever figure came with it; a market that is not open has no curve yet.
    expect([lit(null, 'pool'), lit(0.2, 'pool'), lit(0.9, 'created'), lit(null, 'created')]).toEqual([20, 20, 0, 0]);
    // No figure, or one that is none: nothing is lit, and nothing is made up.
    expect([lit(null), lit(Number.NaN), lit(-1), lit(7)]).toEqual([0, 0, 0, 20]);
  });

  it('writes what stands under the steps, and the short word for where a token stands', () => {
    expect([percentWords(0), percentWords(0.004), percentWords(0.3078), percentWords(0.995), percentWords(1), percentWords(3)]).toEqual(['0%', '0%', '31%', '100%', '100%', '100%']);
    expect(meterWords({ state: 'curve', progress: 0.3078 })).toBe('Curve 31%');
    expect(meterWords({ state: 'curve', progress: null })).toBe('On its curve');
    expect(meterWords({ state: 'pool', progress: null })).toBe('Curve complete');
    expect(meterWords({ state: 'created', progress: 0.5 })).toBe('Not open yet');
    expect([badgeWords('created'), badgeWords('curve'), badgeWords('pool')]).toEqual(['New', 'Curve', 'Pool']);
  });

  it('writes what something is worth in dollars where there is a price of SOL, and in SOL where there is none', () => {
    expect(worthWords(30, PRICED)).toBe('$6K');
    expect(worthWords(418.62, PRICED)).toBe('$83.7K');
    expect(worthWords(30, NO_USD)).toBe('30 SOL');
    expect(worthWords(418.62, NO_USD)).toBe('418.6 SOL');
    expect([worthWords(null, PRICED), worthWords(Number.NaN, PRICED), worthWords(-1, NO_USD)]).toEqual(['—', '—', '—']);
    expect([solWords(0.01234), solWords(1.5), solWords(88.576623265), solWords(1234.5), solWords(Number.NaN)]).toEqual(['0.0123 SOL', '1.5 SOL', '88.58 SOL', '1,235 SOL', '—']);
  });

  it('finds a card by a part of its name or symbol whatever the case, and by a part of its address as written', () => {
    const dog = { mint: A, symbol: 'EDOG', name: 'Engine Dog' };
    for (const asked of ['', '  ', 'edog', 'EDO', 'engine d', ' Dog ', A, A.slice(0, 6), A.slice(-5)]) expect(matches(dog, asked), asked).toBe(true);
    // An address is told from another by its case: a part of it in another case is no part of it.
    for (const asked of ['cat', 'engine  dog', A.slice(0, 6).toLowerCase(), `${A}x`]) expect(matches(dog, asked), asked).toBe(false);
  });

  it('leaves the cards a filter asks for: a market that is not open is neither on its curve nor a pool', () => {
    const all = [card(A, { state: 'created' }), card(B, { state: 'curve' }), card(C, { state: 'pool' }), card(PRV, { kind: 'kept', state: 'pool', symbol: 'PRV', name: 'Privacy', created: null })];
    expect(pickCards(all, 'all', '').map((one) => one.mint)).toEqual([A, B, C, PRV]);
    expect(pickCards(all, 'curve', '').map((one) => one.mint)).toEqual([B]);
    expect(pickCards(all, 'pool', '').map((one) => one.mint)).toEqual([C, PRV]);
    expect(pickCards(all, 'pool', 'priv').map((one) => one.mint)).toEqual([PRV]);
    expect(pickCards(all, 'curve', 'priv')).toEqual([]);
    expect([PAD_FILTERS, PAD_SORTS]).toEqual([['all', 'curve', 'pool'], ['new', 'value', 'curve']]);
    expect([readFilter('pool'), readFilter('POOL'), readFilter(undefined), readSort('value'), readSort('volume'), readSort(null)]).toEqual(['pool', 'all', 'all', 'value', 'new', 'new']);
  });

  it('orders newest first with a kept token before the markets, by worth with what has no figure last, and by how near a curve is to complete', () => {
    const kept = card(PRV, { kind: 'kept', state: 'pool', created: null, worthSol: 400 });
    const old = card(A, { created: 10n, worthSol: 500, progress: 0.9 });
    const mid = card(B, { created: 20n, worthSol: null, progress: null });
    const young = card(C, { created: 30n, worthSol: 31, progress: 0.05 });
    const unopened = card(D, { created: 40n, state: 'created' });
    const all = [old, young, kept, unopened, mid];
    expect(orderCards(all, 'new').map((one) => one.mint)).toEqual([PRV, D, C, B, A]);
    // By worth: 500, 400, 31, and then the two without a figure, newest first.
    expect(orderCards(all, 'value').map((one) => one.mint)).toEqual([A, PRV, C, D, B]);
    // Nearest to a pool: the curves by how much is complete, the curve without a figure, what is not open, and the pool last.
    expect(orderCards(all, 'curve').map((one) => one.mint)).toEqual([A, C, B, D, PRV]);
    // The cards handed in are left as they were.
    expect(all.map((one) => one.mint)).toEqual([A, C, PRV, D, B]);
    // Two markets of one slot stay in the order they came in, in every order.
    const twins = [card(A, { created: 5n }), card(B, { created: 5n })];
    for (const sort of PAD_SORTS) expect(orderCards(twins, sort).map((one) => one.mint), sort).toEqual([A, B]);
  });

  it('counts the tokens, and sums what the ones with a figure are worth, saying of how many that is', () => {
    const all = [card(PRV, { kind: 'kept', state: 'pool', created: null, worthSol: 400 }), card(A, { state: 'curve', worthSol: 50.5 }), card(B, { state: 'curve' }), card(C, { state: 'created' }), card(D, { state: 'pool', worthSol: 420 })];
    // The engine has more markets than a list holds: the count is the engine's, and the kept token is counted with them.
    expect(tilesOf(all, 250)).toEqual({ tokens: 251, onCurve: 2, inPool: 2, worthSol: 870.5, valued: 3, open: 4 });
    expect(tilesOf(all, null).tokens).toBe(5);
    expect(tilesOf(all, 2).tokens).toBe(5);
    expect(valuedWords(tilesOf(all, 250))).toBe('counting 3 of 4 tokens');
    // Every open token has a figure: the sum needs no word under it. None has one: there is no sum.
    expect(valuedWords({ valued: 4, open: 4 })).toBe('');
    expect(tilesOf([card(A), card(B, { state: 'created' })], 2)).toEqual({ tokens: 2, onCurve: 1, inPool: 0, worthSol: null, valued: 0, open: 1 });
    expect(valuedWords({ valued: 0, open: 1 })).toBe('');
    expect(tilesOf([], null)).toEqual({ tokens: 0, onCurve: 0, inPool: 0, worthSol: null, valued: 0, open: 0 });
  });

  it('says how many tokens the cards are of', () => {
    expect([countWords(0, 0), countWords(1, 1), countWords(38, 38), countWords(29, 38), countWords(0, 38), countWords(0, 1)]).toEqual(['No token yet', '1 token', '38 tokens', '29 of 38 tokens', 'None of the 38 tokens fits', 'None of the one token fits']);
    // A question holds two screens of cards, and the page asks for no more markets than two questions hold.
    expect([CARDS_A_TIME, MOST_VIEWS, VIEWS_A_QUESTION, PAGE_VIEWS_A_QUESTION]).toEqual([12, 48, 24, 24]);
  });
});

describe('what the cards ask this site of their markets', () => {
  it('reads an answer that is one, and nothing from what is none', () => {
    expect(readView({ shown: true, slot: '477989000', phase: 'curve', valuation: '30000000000', progress: 0 })).toEqual({ shown: true, worthSol: 30, progress: 0, pool: false });
    expect(readView({ shown: true, phase: 'pool', valuation: GRADUATION_VALUATION.toString(), progress: 1 })).toEqual({ shown: true, worthSol: 420, progress: 1, pool: true });
    expect(readView({ shown: true, phase: 'curve', valuation: '88576623265', progress: 0.3078 })).toEqual({ shown: true, worthSol: 88.576623265, progress: 0.3078, pool: false });
    expect(readView({ shown: false, why: 'not_open' })).toEqual({ shown: false });
    // A figure that is no whole number of lamports, a share that is none, and what is no answer at all.
    for (const answer of [null, 7, 'shown', {}, { shown: 'true' }, { shown: true, valuation: 30, progress: 0 }, { shown: true, valuation: '030', progress: 0 }, { shown: true, valuation: '-1', progress: 0 }, { shown: true, valuation: '3e9', progress: 0 }, { shown: true, valuation: '30', progress: 1.01 }, { shown: true, valuation: '30', progress: '0.5' }, { shown: true, valuation: '30', progress: Number.NaN }]) {
      expect(readView(answer), JSON.stringify(answer)).toBeNull();
    }
  });

  it('asks one question for all of them, by the hex of each token address, takes only what it asked for, and says that the site had no answer where it had none', async () => {
    const asked: string[] = [];
    const answering = (status: number, body: unknown): typeof fetch =>
      (async (input: RequestInfo | URL) => {
        asked.push(String(input));
        return new Response(typeof body === 'string' ? body : JSON.stringify(body), { status, headers: { 'content-type': 'application/json' } });
      }) as typeof fetch;
    // The site answers under the hex of each address. Here: a figure for wrapped SOL's, none for the second, no word of the third, and a figure nobody asked for.
    const [hexD, hexA, hexB] = [HEX.get(D) as string, HEX.get(A) as string, HEX.get(B) as string];
    const answer = { views: { [hexD]: { shown: true, phase: 'curve', valuation: '42500000000', progress: 0.71 }, [hexA]: null, ['ab'.repeat(32)]: { shown: true, phase: 'pool', valuation: '420000000000', progress: 1 } } };
    const views = await askViews([` ${D} `, A, B], answering(200, answer), '/api/ghost-engine/');
    // One question; each answer under the address it was asked by; what the site had none for, and what it did not name, is null; what was not asked for is not taken.
    expect(asked).toEqual([`/api/ghost-engine/views?mints=${hexD},${hexA},${hexB}`]);
    expect([...views]).toEqual([[D, { shown: true, worthSol: 42.5, progress: 0.71, pool: false }], [A, null], [B, null]]);
    const code = async (work: Promise<unknown>): Promise<string> => work.then(() => 'answered', (error: unknown) => (error instanceof EngineUnavailable ? error.code : `thrown: ${String(error)}`));
    expect(await code(askViews([D], answering(503, { error: { code: 'ENGINE_NOT_CONNECTED', message: 'The GHOST engine is not connected to this site.' } })))).toBe('ENGINE_NOT_CONNECTED');
    expect(await code(askViews([D], answering(429, { error: { code: 'RATE_LIMIT', message: 'Too many requests to the GHOST engine.' } })))).toBe('RATE_LIMIT');
    expect(await code(askViews([D], answering(502, { error: { code: 'ENGINE_UNAVAILABLE', message: 'The GHOST engine did not answer.' } })))).toBe('ENGINE_UNAVAILABLE');
    expect(await code(askViews([D], answering(502, 'not json')))).toBe('NO_ANSWER');
    expect(await code(askViews([D], answering(200, { views: 'many' })))).toBe('BAD_ANSWER');
    expect(await code(askViews([D], answering(200, { shown: true, valuation: '30000000000', progress: 0 })))).toBe('BAD_ANSWER');
    expect(await code(askViews([D], (async () => Promise.reject(new Error('offline'))) as typeof fetch))).toBe('NO_ANSWER');
    // What is no address, and more markets than a question holds, are not asked for at all; and for no market there is nothing to ask.
    const before = asked.length;
    expect(before).toBe(7);
    expect(await code(askViews([D, 'not an address'], answering(200, {})))).toBe('BAD_MINT');
    expect(await code(askViews(Array.from({ length: VIEWS_A_QUESTION + 1 }, () => D), answering(200, {})))).toBe('BAD_MINT');
    expect([...(await askViews([], answering(200, {})))]).toEqual([]);
    expect(asked).toHaveLength(before);
  });

  it('are answered by this site in one answer: each market asked of the service once, kept half a minute where it is shown, and null where the service had no answer for it', async () => {
    const asked: string[] = [];
    let clock = 1_000_000;
    let down = new Set<string>();
    const doors = stand(asked, () => down);
    const [one, two, three, none] = ['11'.repeat(32), '22'.repeat(32), '33'.repeat(32), 'ee'.repeat(32)];
    await withSite(doors, () => clock, new RateLimiter(), async (url) => {
      const first = await fetch(`${url}/views?mints=${one},${two},${none}`);
      expect([first.status, first.headers.get('cache-control')]).toEqual([200, 'no-store']);
      const answer = (await first.json()) as { views: Record<string, { shown: boolean; valuation?: string; progress?: number; phase?: string; slot?: string; why?: string } | null> };
      expect(Object.keys(answer.views).sort()).toEqual([one, two, none].sort());
      expect([answer.views[one]?.valuation, answer.views[one]?.phase, answer.views[one]?.slot, answer.views[two]?.valuation, answer.views[none]]).toEqual(['31000000000', 'curve', '288', '32000000000', { shown: false, why: 'no_such_market' }]);
      // The same share of the curve the route for one market works out, from the same answer of the service.
      expect(answer.views[one]?.progress).toBe(((await (await fetch(`${url}/market/${one}`)).json()) as { progress: number }).progress);
      expect([...asked].sort()).toEqual([`market ${one}`, `market ${two}`, `market ${none}`].sort());
      // Asked again within half a minute: what was shown is not asked of the service again, by this route. What was
      // not shown is kept only a moment, like everything else: a market that opens is shown from then on.
      clock += 29_000;
      await fetch(`${url}/views?mints=${two},${one},${none},${three}`);
      expect(asked.slice(3).sort()).toEqual([`market ${three}`, `market ${none}`].sort());
      // The page of a market is not answered from what a card was: it keeps its answer a moment, as before.
      await fetch(`${url}/market/${one}`);
      expect(asked.slice(5)).toEqual([`market ${one}`]);
      // After half a minute the service is asked again.
      clock += 1_001;
      await fetch(`${url}/views?mints=${one}`);
      expect(asked.slice(6)).toEqual([]);
      clock += 2_000;
      await fetch(`${url}/views?mints=${two}`);
      expect(asked.slice(6)).toEqual([`market ${two}`]);
      // The service has no answer for one market of several: that one is null, and the others are answered.
      clock += 60_000;
      down = new Set([two]);
      const partly = (await (await fetch(`${url}/views?mints=${one},${two},${three}`)).json()) as { views: Record<string, unknown> };
      expect([partly.views[one] !== null, partly.views[two], partly.views[three] !== null]).toEqual([true, null, true]);
      // It has none for the first: it is taken not to be there, and said as the route for one market says it.
      clock += 60_000;
      down = new Set([one]);
      const gone = await fetch(`${url}/views?mints=${one},${three}`);
      expect([gone.status, ((await gone.json()) as { error: { code: string; message: string } }).error]).toEqual([502, { code: 'ENGINE_UNAVAILABLE', message: 'The GHOST engine did not answer.' }]);
    });
    // A site that is not connected to the engine says so, here as everywhere.
    await withSite(undefined, () => clock, new RateLimiter(), async (url) => {
      const off = await fetch(`${url}/views?mints=${one}`);
      expect([off.status, ((await off.json()) as { error: { code: string } }).error.code]).toEqual([503, 'ENGINE_NOT_CONNECTED']);
    });
  });

  it('are refused what is no question, and one visitor may ask so many times a minute, counted apart from what the page of a market asks', async () => {
    const asked: string[] = [];
    const doors = stand(asked, () => new Set());
    const mints = Array.from({ length: VIEWS_A_QUESTION + 1 }, (_, n) => (n + 16).toString(16).padStart(2, '0').repeat(32));
    await withSite(doors, () => 5_000_000, new RateLimiter(), async (url) => {
      const status = async (query: string): Promise<[number, string]> => {
        const response = await fetch(`${url}/views${query}`);
        return [response.status, response.ok ? '' : ((await response.json()) as { error: { code: string } }).error.code];
      };
      // No market, one that is no mint, one named twice, capitals, and one more than a question holds: no question, and the service hears of none of them.
      for (const query of ['', '?mints=', '?mints=abc', `?mints=${mints[0]},${mints[0]}`, `?mints=${'AB'.repeat(32)}`, `?mints=${mints[0]},`, `?mints=${mints.join(',')}`, `?mints=${mints[0]}&mints=${mints[1]}`]) {
        expect(await status(query), query.slice(0, 40)).toEqual([400, 'BAD_MINT']);
      }
      expect(asked).toEqual([]);
      // As many as a question holds are answered, every one of them.
      const full = await fetch(`${url}/views?mints=${mints.slice(0, VIEWS_A_QUESTION).join(',')}`);
      expect([full.status, Object.keys(((await full.json()) as { views: object }).views)]).toEqual([200, mints.slice(0, VIEWS_A_QUESTION)]);
      expect(asked).toHaveLength(VIEWS_A_QUESTION);
      // Twenty questions a minute for one visitor, the eight refused above among them; the next is refused.
      for (let n = 9; n < 20; n += 1) expect((await status(`?mints=${mints[0]}`))[0]).toBe(200);
      expect(await status(`?mints=${mints[0]}`)).toEqual([429, 'RATE_LIMIT']);
      // What the page of a market asks is counted by itself: it is still answered.
      expect((await fetch(`${url}/market/${mints[0]}`)).status).toBe(200);
    });
  });
});

describe('the bar across the top', () => {
  it('writes what a SOL costs to the cent, in whole dollars from a thousand up, and nothing where there is no price', () => {
    expect([solPriceWords(187.42), solPriceWords(61.98), solPriceWords(0.5), solPriceWords(999.994), solPriceWords(1000), solPriceWords(12345.6)]).toEqual(['$187.42', '$61.98', '$0.50', '$999.99', '$1,000', '$12,346']);
    expect([solPriceWords(null), solPriceWords(0), solPriceWords(-3), solPriceWords(Number.NaN), solPriceWords(Number.POSITIVE_INFINITY)]).toEqual(['', '', '', '', '']);
  });

  it('is loaded by the shell after Orbit, and puts the price into the bar as text', () => {
    const shell = read('../web/src/ui.ts');
    expect(shell).toContain("import './orbit.css';\nimport { startPad } from './pad.js';\n");
    expect(shell.split('  startPad();\n')).toHaveLength(2);
    const pad = read('../web/src/pad.ts');
    expect(pad).toContain("import './pad.css';");
    expect(pad).not.toMatch(/innerHTML|insertAdjacentHTML|outerHTML/);
    expect(pad).toContain('figure.textContent = words;');
    expect(pad).toContain("chip.hidden = words === '';");
    // The price is the one the pages reckon their dollars with: asked of this site, through the same question.
    expect(pad).toContain('void askUsd().then((usd) => {');
    expect(pad).not.toMatch(/fetch\(|https?:\/\//);
  });

  it('has no rail at any width, lays the links in the bar from the width Orbit made a rail at, and hides nothing but the bar\'s second launch button', () => {
    const css = read('../web/src/pad.css').replace(/\/\*[\s\S]*?\*\//g, '');
    expect(css).toMatch(/html:root \{\s*--rail: 0px;\s*\}/);
    // The same width the shell and Orbit agree on: from there up the links are a row in the bar, not a column at the edge.
    expect(/RAIL_FROM = '\(min-width: (\d+)px\)'/.exec(read('../web/src/ui.ts'))?.[1]).toBe('1180');
    const wide = /@media \(min-width: 1180px\) \{([\s\S]*?)\n\}\n/.exec(css)?.[1] ?? '';
    expect(wide).toMatch(/html body \{\s*padding-left: 0;\s*\}/);
    expect(wide).toMatch(/html body \.nav-links \{[^}]*position: static;[^}]*flex-direction: row;[^}]*\}/);
    expect(wide).toMatch(/html body \.nav-more \{\s*top: calc\(100% \+ 14px\);\s*left: 0;\s*\}/);
    // Every rule is the bar's or the page frame's, and begins so that it holds wherever a build puts this file.
    for (const rule of css.matchAll(/(?:^|\})\s*([^{}@]+)\{/g)) {
      for (const selector of (rule[1] ?? '').split(',').map((one) => one.trim()).filter((one) => one !== '' && !/^(from|to|\d+%)$/.test(one))) expect(selector, selector).toMatch(/^html(:root$| body($| \.(nav|brand|tint-switch|btn\.nav-launch|pad-sol)))/);
    }
    // What is hidden: the icons of the links in the bar, the second launch button from that width up, and the price on a narrow bar.
    expect([...css.matchAll(/([^{}]+)\{[^{}]*display: none;[^{}]*\}/g)].map((rule) => (rule[1] ?? '').trim().replace(/\s+/g, ' '))).toEqual([
      'html body .nav-links > a .icon, html body .nav-more-toggle .icon',
      'html body .btn.nav-launch',
      'html body .pad-sol[hidden]',
      'html body .pad-sol',
    ]);
    // Nothing here holds the page still or cuts it off: a page scrolls as a page does.
    expect(css).not.toMatch(/overflow(-[xy])?: (hidden|clip)|position: fixed|100dvh|100vh/);
  });
});

describe('the pages in a launchpad\'s shape, as they are written', () => {
  const home = read('../web/ghost-home.html');
  const launch = read('../web/ghost-launch.html');
  const homeScript = read('../web/src/pages/ghost-home.ts');
  const launchScript = read('../web/src/pages/ghost-launch.ts');
  const css = read('../web/src/ghost-pad.css').replace(/\/\*[\s\S]*?\*\//g, '');

  it('scroll as pages do: nothing of the frame that showed a page a screen at a time is left', () => {
    for (const gone of ['../web/src/onescreen.ts', '../web/src/onescreen.css', '../web/src/ghost-one.css', './onescreen.test.ts', './ghost-one-screen.test.ts', './ghost-one-screen-stand.ts']) expect(there(gone), gone).toBe(false);
    const web = new URL('../web/', import.meta.url);
    const files = [
      ...readdirSync(web).filter((name) => name.endsWith('.html')).map((name) => `../web/${name}`),
      ...readdirSync(new URL('partials/', web)).map((name) => `../web/partials/${name}`),
      ...readdirSync(new URL('src/', web)).filter((name) => /\.(ts|js|css)$/.test(name)).map((name) => `../web/src/${name}`),
      ...readdirSync(new URL('src/pages/', web)).filter((name) => name.endsWith('.ts')).map((name) => `../web/src/pages/${name}`),
    ];
    expect(files.length).toBeGreaterThan(80);
    for (const file of files) expect(read(file), file).not.toMatch(/data-os-|onescreen|os-live|os-pager|startOneScreen|pageRegion|html\.os\b|data-paged/);
    // The script that runs before the first drawing sets the tint and nothing else: no class that holds the page still.
    expect(read('../web/src/tint-boot.js')).not.toMatch(/className|classList/);
    // The page's own styles hold nothing still either: only the summary of a launch stays in sight while its form scrolls.
    expect(css).not.toMatch(/position: fixed|100dvh|100vh/);
    expect([...css.matchAll(/([^{}]+)\{[^{}]*position: sticky;[^{}]*\}/g)].map((rule) => (rule[1] ?? '').trim())).toEqual(['.pad-summary']);
    expect(css).toMatch(/@media \(max-width: 980px\) \{[\s\S]*?\.pad-summary \{\s*position: static;\s*\}/);
  });

  it('give the front page its parts, each once: the call, the wallet, four figures, the newest launch, the cards and their keys', () => {
    for (const part of [
      '<main class="pad-home">', '<header class="pad-hero" aria-labelledby="home-title">', '<a class="btn" id="home-launch" href="/create">Launch a token</a>', '<a class="btn secondary" id="home-how-link" href="#home-how">How it works</a>',
      '<aside class="pad-wallet" id="home-wallet" data-state="none" aria-labelledby="home-wallet-title">', '<dd id="home-wallet-sol">—</dd>', '<dd id="home-wallet-held">—</dd>',
      '<dd id="home-n">—</dd>', '<dd id="home-on-curve">—</dd>', '<dd id="home-in-pool">—</dd>', '<dd id="home-cap">—</dd>', '<!--#enginestage-->',
      '<a class="pad-newest" id="home-newest" href="/create" hidden>', '<section class="pad-explore" id="home-explore" aria-labelledby="home-explore-title">', '<ul class="pad-cards" id="home-cards" data-view="cards"></ul>',
      '<input id="home-search" type="search" placeholder="Search name, symbol or address" autocomplete="off" spellcheck="false" enterkeyhint="search" maxlength="64">',
      '<button class="btn secondary" id="home-more" type="button" hidden>Show more</button>', '<button class="btn secondary" id="home-markets-again" type="submit">Read the list again</button>', '<section class="pad-how" id="home-how" aria-labelledby="home-how-title">',
    ]) {
      expect(home.split(part), part).toHaveLength(2);
    }
    expect(/<h1 id="home-title">(.*?)<\/h1>/.exec(home)?.[1]).toBe('<span>Launch a token.</span> <span>Trade it on its curve.</span>');
    // The keys: three orders, three filters and two layouts, one of each pressed as the page opens, and each the reckoning knows.
    const keys = (id: string, name: string): Array<[string, boolean]> => [...(new RegExp(`id="${id}"[^>]*>(.*?)</div>`).exec(home)?.[1] ?? '').matchAll(new RegExp(`data-${name}="(\\w+)" aria-pressed="(true|false)"`, 'g'))].map((key) => [key[1] ?? '', key[2] === 'true']);
    expect(keys('home-sorts', 'sort')).toEqual(PAD_SORTS.map((sort) => [sort, sort === 'new']));
    expect(keys('home-filters', 'filter')).toEqual(PAD_FILTERS.map((filter) => [filter, filter === 'all']));
    expect(keys('home-views', 'view')).toEqual([['cards', true], ['rows', false]]);
    // The page says what the engine is not, where a visitor first looks and where they read on.
    expect(home).toContain('<p class="pad-tag">Markets of the GHOST engine. Not audited.</p>');
    expect(home).toContain('The engine publishes no history of a price and no count of trades, so a card of its markets has no chart, no change over a day and no volume.');
    expect(home).toContain('it is not the market as it is at this moment');
  });

  it('build a card of text, lead the whole of it to the market, and draw a mark from the address alone', () => {
    // Markup is written in two places, both from a number made of an address: the mark of a card, and the mark of the newest launch.
    expect([...homeScript.matchAll(/^.*innerHTML.*$/gm)].map((line) => line[0].trim())).toEqual([
      'holder.innerHTML = deterministicAvatar(mint);',
      "byId('home-newest-art').innerHTML = deterministicAvatar(newest.mint);",
      "for (const button of layouts.querySelectorAll<HTMLButtonElement>('button[data-view]')) button.innerHTML = icon(button.dataset['view'] === 'rows' ? 'rows' : 'cards');",
    ]);
    expect(homeScript).not.toMatch(/insertAdjacentHTML|outerHTML|document\.write/);
    // What a creator typed goes in as text, and a link of theirs is a link only where the list says it may be followed.
    expect(homeScript).toContain("names.append(part('strong', 'engine-market-symbol', card.symbol), part('span', 'engine-market-name', card.name));");
    expect(homeScript).toContain("if (!card.follow) item.append(part('span', 'engine-market-link', card.link));");
    expect(homeScript).toContain("out.rel = 'noopener noreferrer nofollow';");
    expect(homeScript).toContain('const shown = shownRow(row);');
    // The whole card leads where its link leads: the link's own box is stretched over it, and a creator's link stands above that.
    expect(homeScript).toContain("link.className = 'pad-card-link engine-market-show';");
    expect(homeScript).toContain('href: marketPage(row.mint),');
    expect(homeScript).toContain('href: tokenPage(token.mint),');
    expect(css).toMatch(/\.pad-card-link:after \{\s*content: '';\s*position: absolute;\s*inset: 0;\s*border-radius: inherit;\s*\}/);
    expect(css).toMatch(/\.pad-card > \.engine-market-link \{\s*position: relative;\s*z-index: 1;/);
    // A curve is twenty steps, each taller than the one before: the lit ones are what is complete.
    expect(homeScript).toContain('for (let n = 0; n < METER_STEPS; n += 1) {');
    expect(homeScript).toContain("if (n < lit) step.className = 'on';");
    expect(css).toMatch(/\.pad-meter \{[^}]*grid-template-columns: repeat\(20, minmax\(0, 1fr\)\);/);
    expect(css).toMatch(/\.pad-meter i \{\s*height: calc\(24% \+ var\(--n\) \* 4%\);/);
  });

  it('ask this site for no more than so many markets, one question for as many as it holds, and stop asking where the service is not there', () => {
    expect(homeScript).toContain("const need = engineRows.filter((row) => row.state !== 'created').slice(0, MOST_VIEWS).filter((row) => !views.has(row.mint));");
    expect(homeScript).toContain('for (let from = 0; from < need.length && !viewsQuiet; from += VIEWS_A_QUESTION) {');
    expect(homeScript).toContain('const answers = await askViews(need.slice(from, from + VIEWS_A_QUESTION).map((row) => row.mint));');
    // An answer that is none for a market leaves its card without a figure: nothing is put in its place.
    expect(homeScript).toContain('for (const [mint, view] of answers) if (view !== null) views.set(mint, view);');
    expect(homeScript).toContain("if (code === 'ENGINE_NOT_CONNECTED' || code === 'ENGINE_UNAVAILABLE' || code === 'RATE_LIMIT' || code === 'NO_ANSWER') viewsQuiet = true;");
    // Where the ledger says a market is a pool, its curve is complete whatever the service showed of it.
    expect(homeScript).toContain("progress: row.state === 'pool' ? 1 : view?.shown ? view.progress : null,");
    // Reading the list again asks again; nothing else does.
    expect(homeScript.split('views.clear();')).toHaveLength(2);
    expect(homeScript.split('askViews(')).toHaveLength(2);
    // The question needs none of the pool's keys: the front page carries no code for them.
    expect(read('../web/src/ghost-pad.ts')).not.toMatch(/@heliuslabs|engineSite|ghost-engine\.js/);
    expect(homeScript).not.toMatch(/@heliuslabs|engineSite|from '\.\.\/ghost-engine\.js'|wallet\.js'/);
  });

  it('read the wallet in use only where one is open, and show what everyone can see of it', () => {
    expect(homeScript).toContain('const address = activeAddress();\n  const name = byId(\'home-wallet-name\');\n  if (!address) {');
    // The reader of a wallet is fetched when there is a wallet to read, and not before.
    expect(homeScript).toContain("const heavy = await import('../wallet-pop-data.js');\n      const held = await heavy.readPublic(address);");
    expect(homeScript).not.toMatch(/readPrivate|unlock\(|passphrase|secretKey|viewingKey/);
    expect(homeScript).toContain('if (walletShown === address) return;');
    expect(homeScript).toContain('onWalletAnnounced(paintWallet);');
    expect(home).toContain('<p class="pad-wallet-actions"><a class="btn" id="home-wallet-launch" href="/create">Launch</a><a class="btn secondary" href="/wallet">Wallet</a><a class="btn secondary" href="/rings">Rings</a></p>');
  });

  it('draw the summary of a launch from the fields, as text', () => {
    expect(launchScript).toContain("launchForm.addEventListener('input', paintSummary);\nlaunchForm.addEventListener('change', paintSummary);\npaintSummary();");
    expect(launchScript).toContain("setText('launch-preview-name', name === '' ? 'Your token' : name);");
    expect(launchScript).toContain("setText('launch-preview-symbol', symbol === '' ? 'SYMBOL' : symbol);");
    // The one piece of markup: the mark, drawn from a number made of the symbol.
    expect([...launchScript.matchAll(/^.*innerHTML.*$/gm)].map((line) => line[0].trim())).toEqual(["byId('launch-art').innerHTML = deterministicAvatar(symbol === '' ? 'TOKEN' : symbol);"]);
    // The fee that is sent is one of the three, whatever the form holds.
    expect(launchScript).toContain("const asked = Number(new FormData(launchForm).get('bps'));\n  return FEE_TIERS_BPS.find((tier) => tier === asked) ?? 300;");
    expect(FEE_TIERS_BPS).toEqual([200, 300, 400]);
    for (const part of ['<main class="pad-launch">', '<form id="engine-launch-form" class="pad-form" novalidate autocomplete="off">', '<aside class="pad-summary" aria-labelledby="launch-summary-title">', '<p class="pad-summary-state" id="engine-launch-state" role="status">Three transactions, each signed by you alone.</p>', '<div class="pad-notes">', '<!--#enginestage-->']) {
      expect(launch.split(part), part).toHaveLength(2);
    }
    expect(launch).toContain('<p class="pad-tag">The GHOST engine. Not audited.</p>');
  });

  it('say in "How it works" what the profile says, in its own figures', () => {
    const how = (/<ol class="pad-how-steps">(.*?)<\/ol>/s.exec(home)?.[1] ?? '').replace(/<[^>]+>/g, ' ').replace(/\s+/g, ' ');
    expect([...(/<ol class="pad-how-steps">(.*?)<\/ol>/s.exec(home)?.[1] ?? '').matchAll(/<li><b>(.*?)<\/b>/g)].map((step) => step[1])).toEqual(['You launch.', 'The curve sells.', 'Orders wait in the pool.', 'The curve becomes a pool.']);
    // A thousand million tokens of six decimals, the whole supply priced at 30 SOL at the start and at 420 SOL when the curve is complete.
    expect(SUPPLY).toBe(1_000_000_000n * 10n ** 6n);
    expect(GRADUATION_VALUATION).toBe(420_000_000_000n);
    for (const said of ['A thousand million tokens are made, and all of them go onto the curve: you keep none.', 'At the start the whole supply is priced at 30 SOL.', 'the curve is complete when the whole supply is priced at 420 SOL', 'Your wallet signs three transactions.', 'nobody can take it out', 'three tenths to the creator, the rest to the platform']) {
      expect(how, said).toContain(said);
    }
    // What is public is said beside what is not.
    expect(how).toContain('Its limit, its last slot and the address it pays are not public. The deposit that made it is, and so is every change of a market.');
  });
});
