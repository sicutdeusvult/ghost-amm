/**
 * This site's own ring on the page of the rings, and the figures of the
 * front page's rows, on paper.
 *
 * The page of the rings used to list every custom ring registered on the
 * network. Where this site has the GHOST engine, it shows the engine's ring
 * and no other: which program it is and where its registration sits, said
 * by this site's server from the one address it is told
 * (`server/src/ghost-engine-ring.ts`), and what a ring is, in words that
 * keep to what the site says elsewhere. Here: that the address of the ring
 * is worked out from the program's and is the one registered on mainnet;
 * that a site that is told no program has no ring of its own, and the page
 * then lists the register as before; what the page takes for an answer; and
 * what the card says. The front page's rows read their figures from the
 * same answer as before, and take nothing for a figure that is not written
 * as one.
 */
import type { Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { readFileSync } from 'node:fs';
import express from 'express';
import { afterEach, describe, expect, it } from 'vitest';
import { ghostEngineRingRouter, ownRing } from '../server/src/ghost-engine-ring.js';
import { PLATFORM_TOKEN } from '../server/src/ghost-engine-only.js';
import { RateLimiter } from '../server/src/http.js';
import { askKeptAnswer, readKeptFigures } from '../web/src/ghost-engine-only.js';
import { RING_FOOT, RING_LEAD, RING_STEPS, askOwnRing, otherRingsWords, readOwnRing } from '../web/src/ghost-engine-ring.js';

const read = (path: string): string => readFileSync(new URL(path, import.meta.url), 'utf8');
/** The engine's program on mainnet, and the address its ring was registered at there: both public. */
const ENGINE = 'DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp';
const REGISTERED_AT = 'FpgJWBu2xjZSFKgTU3hSE6Wjt3HFjNuLbULo6KV3f8AJ';

describe('which ring is this site\'s own', () => {
  let site: Server | undefined;
  afterEach(async () => {
    await new Promise<void>((resolve) => (site ? site.close(() => resolve()) : resolve()));
    site = undefined;
    delete process.env['GHOST_ENGINE_PROGRAM'];
  });
  const stand = async (options: { readonly program?: string }): Promise<string> => {
    const app = express();
    app.use('/api/ghost-engine/ring', ghostEngineRingRouter(new RateLimiter(), options));
    site = app.listen(0, '127.0.0.1');
    await new Promise<void>((resolve) => site?.once('listening', resolve));
    return `http://127.0.0.1:${(site.address() as AddressInfo).port}/api/ghost-engine/ring`;
  };

  it('follows from the address of the engine\'s program alone, and for the program on mainnet is the address its ring was registered at', async () => {
    expect(await ownRing(ENGINE)).toEqual({ program: ENGINE, ring: REGISTERED_AT });
    // Another program has another ring; what is no address has none.
    const other = await ownRing(PLATFORM_TOKEN);
    expect(other?.ring).toMatch(/^[1-9A-HJ-NP-Za-km-z]{32,44}$/);
    expect(other?.ring).not.toBe(REGISTERED_AT);
    for (const not of [undefined, '', ' ', 'the engine', `${ENGINE}x`, ENGINE.slice(0, 20), '0'.repeat(44)]) expect(await ownRing(not), String(not)).toBeNull();
  });

  it('is said by the server where it is told the program, by its setting or by whoever mounts the route, and to nobody where it is not', async () => {
    const told = await fetch(await stand({ program: ENGINE }));
    expect([told.status, told.headers.get('cache-control'), await told.json()]).toEqual([200, 'no-store', { program: ENGINE, ring: REGISTERED_AT }]);
    await new Promise<void>((resolve) => site?.close(() => resolve()));
    const untold = await fetch(await stand({}));
    expect([untold.status, ((await untold.json()) as { error?: { code?: string } }).error?.code]).toEqual([503, 'ENGINE_NOT_CONNECTED']);
    await new Promise<void>((resolve) => site?.close(() => resolve()));
    process.env['GHOST_ENGINE_PROGRAM'] = ENGINE;
    const url = await stand({});
    expect(await (await fetch(url)).json()).toEqual({ program: ENGINE, ring: REGISTERED_AT });
    expect((await fetch(`${url}/markets`)).status).toBe(404);
    // The server mounts it under the engine's other routes.
    const index = read('../server/src/index.ts');
    expect(index).toContain("import { ghostEngineRingRouter } from './ghost-engine-ring.js';");
    expect(index).toContain("api.use('/ghost-engine/ring', ghostEngineRingRouter(limiter));");
  });

  it('is said to one visitor sixty times a minute and no more, and a page that is refused takes the site for one without a ring of its own', async () => {
    const url = await stand({ program: ENGINE });
    const statuses: number[] = [];
    for (let n = 0; n < 62; n += 1) statuses.push((await fetch(url)).status);
    expect(statuses).toEqual([...Array.from({ length: 60 }, () => 200), 429, 429]);
    const refused = await fetch(url);
    expect([refused.status, refused.headers.get('cache-control'), await refused.json()]).toEqual([429, 'no-store', { error: { code: 'RATE_LIMIT', message: 'Too many requests to the GHOST engine.' } }]);
    // The page shows the register then, as on a site that was told no program: it never takes a refusal for a ring.
    const asked: number[] = [];
    const counting: typeof fetch = async (input, init) => {
      const response = await fetch(input, init);
      asked.push(response.status);
      return response;
    };
    expect(await askOwnRing(counting, url.slice(0, -'/ring'.length))).toBeNull();
    expect(asked).toEqual([429]);
  });

  it('is taken by the page only as two addresses that differ, and a site that does not say is a site without a ring of its own', async () => {
    expect(readOwnRing({ program: ENGINE, ring: REGISTERED_AT })).toEqual({ program: ENGINE, ring: REGISTERED_AT });
    for (const not of [null, undefined, 'ring', [], {}, { program: ENGINE }, { ring: REGISTERED_AT }, { program: ENGINE, ring: ENGINE }, { program: 'engine', ring: REGISTERED_AT }, { program: ENGINE, ring: 5 }, { program: `${ENGINE}!`, ring: REGISTERED_AT }]) {
      expect(readOwnRing(not), JSON.stringify(not)).toBeNull();
    }
    const asked: string[] = [];
    const answer = (status: number, body: string): typeof fetch => async (input) => {
      asked.push(String(input));
      return new Response(body, { status });
    };
    expect(await askOwnRing(answer(200, JSON.stringify({ program: ENGINE, ring: REGISTERED_AT })))).toEqual({ program: ENGINE, ring: REGISTERED_AT });
    expect(asked).toEqual(['/api/ghost-engine/ring']);
    expect(await askOwnRing(answer(503, JSON.stringify({ error: { code: 'ENGINE_NOT_CONNECTED' } })))).toBeNull();
    // An answer that is not a success is no answer, whatever stands in it: a page somebody else's server sends in
    // the place of this one, a failure with a body, cannot tell the site which ring is its own.
    expect(await askOwnRing(answer(502, JSON.stringify({ program: ENGINE, ring: REGISTERED_AT })))).toBeNull();
    expect(await askOwnRing(answer(404, JSON.stringify({ program: ENGINE, ring: REGISTERED_AT })))).toBeNull();
    expect(await askOwnRing(answer(200, 'not json'))).toBeNull();
    expect(await askOwnRing(answer(200, JSON.stringify({ program: ENGINE, ring: ENGINE })))).toBeNull();
    expect(await askOwnRing(async () => { throw new Error('offline'); })).toBeNull();
  });
});

describe('what the page of the rings says of this site\'s ring', () => {
  const page = read('../web/src/pages/rings.ts');

  it('shows the ring where the site has one and the register where it has none, and opens on the ring', () => {
    expect(page).toContain('const [view, own] = await Promise.all([api.ringCustom(), askOwnRing()]);');
    expect(page).toMatch(/if \(own\) renderOwnRing\(view, own\);\s*else renderRings\(view\);/);
    // Only where the address names no view, no token and no wallet does the page choose the view itself.
    expect(page).toContain("if (state.view === 'tokens' && !state.query && !new URLSearchParams(location.search).has('view')) state = { ...state, view: 'rings' };");
    // The card: the mark, a drawing with three notes going round, the two addresses with a way to copy each and to look each up, and where the engine stands.
    for (const part of ['class="gr-mark"', 'gr-orbit gr-orbit-a', 'gr-orbit gr-orbit-b', 'gr-orbit gr-orbit-c', 'aria-hidden="true"', "link(own.program, 'Explorer')", "link(own.ring, 'Explorer')", 'id="engine-stage"', 'watchStage();', 'escapeHtml(RING_LEAD)', 'escapeHtml(step)', 'escapeHtml(RING_FOOT)']) expect(page, part).toContain(part);
    // Nothing a register says is put into the page as markup.
    expect(page).toContain('escapeHtml(address)');
    expect(page).toContain('escapeHtml(words.label)');
  });

  it('says what a ring is in three steps and keeps to what the site says elsewhere: confidential, not anonymous, and not audited', () => {
    expect(RING_STEPS).toHaveLength(3);
    const all = [RING_LEAD, ...RING_STEPS, RING_FOOT, otherRingsWords(1), otherRingsWords(7)].join(' ');
    expect(RING_FOOT).toBe('Confidential, not anonymous: deposits and withdrawals are public, and so is every change of a market. The engine has not been audited.');
    expect(RING_STEPS[0]).toMatch(/^A deposit is public/);
    expect(all).not.toMatch(/untraceable|invisible|mixer|cannot be seen|can't be seen|private trade|trades? (is|are) private|safe\b|secure\b|audited\b(?<!not been audited)/i);
    expect(all.match(/anonymous/gi)).toEqual(['anonymous']);
    expect(all).toContain('not anonymous');
    // What is not public is said as that, and no more: an order's limit, its last slot, the address it pays.
    expect(RING_STEPS[1]).toBe('An order is a note marked for this ring. Its limit, its last slot and the address it pays are not public.');
  });

  it('counts the other rings in a line, and says nothing of them where there are none', () => {
    expect(otherRingsWords(0)).toBe('');
    expect(otherRingsWords(-2)).toBe('');
    expect(otherRingsWords(Number.NaN)).toBe('');
    expect(otherRingsWords(1)).toBe('One other ring is registered on Solana mainnet. This page shows this site\'s.');
    expect(otherRingsWords(2)).toBe('2 other rings are registered on Solana mainnet. This page shows this site\'s.');
    expect(otherRingsWords(1234.9)).toBe('1,234 other rings are registered on Solana mainnet. This page shows this site\'s.');
  });
});

describe('the figures of the rows the front page still shows', () => {
  const pair = { id: 'SOL', symbol: 'SOL', mint: 'So11111111111111111111111111111111111111112', decimals: 9 };

  it('are read for the kept tokens only, once each, and only where they are written as figures', () => {
    const answer = {
      tokens: [
        { mint: PLATFORM_TOKEN, marketCap: '418.62', volume24h: '240960000000', pair, change24h: 0.0412 },
        { mint: PLATFORM_TOKEN, marketCap: '1', volume24h: '1', pair, change24h: 0 },
        { mint: 'So11111111111111111111111111111111111111112', marketCap: '5', volume24h: '5', pair, change24h: 0 },
      ],
    };
    const got = readKeptFigures(answer, [PLATFORM_TOKEN]);
    expect([...got.keys()]).toEqual([PLATFORM_TOKEN]);
    expect(got.get(PLATFORM_TOKEN)).toEqual({ cap: '418.62', volume24h: '240960000000', pair: 'SOL', decimals: 9, change24h: 0.0412 });
    // A figure that is not written as one is no figure; a row without what it is priced in is no row.
    const odd = readKeptFigures({ tokens: [{ mint: PLATFORM_TOKEN, marketCap: '4e2', volume24h: '-5', pair, change24h: 'up' }] }, [PLATFORM_TOKEN]);
    expect(odd.get(PLATFORM_TOKEN)).toEqual({ cap: '', volume24h: '', pair: 'SOL', decimals: 9, change24h: null });
    for (const tokens of [[{ mint: PLATFORM_TOKEN, marketCap: '1', pair: { symbol: '<b>', decimals: 9 } }], [{ mint: PLATFORM_TOKEN, marketCap: '1', pair: { symbol: 'SOL', decimals: 99 } }], [{ mint: PLATFORM_TOKEN, marketCap: '1' }], [null, 5, 'x']]) {
      expect(readKeptFigures({ tokens }, [PLATFORM_TOKEN]).size).toBe(0);
    }
    for (const not of [null, undefined, 'x', {}, { tokens: 'none' }]) expect(readKeptFigures(not, [PLATFORM_TOKEN]).size).toBe(0);
  });

  it('are asked for with the one question the list was already asked, and with none where nothing is kept', async () => {
    const asked: string[] = [];
    const send: typeof fetch = async (input) => {
      asked.push(String(input));
      return new Response(JSON.stringify({ tokens: [] }), { status: 200 });
    };
    expect(await askKeptAnswer([], send)).toBeNull();
    expect(asked).toEqual([]);
    expect(await askKeptAnswer([PLATFORM_TOKEN], send)).toEqual({ tokens: [] });
    expect(asked).toEqual([`/api/tokens?mints=${PLATFORM_TOKEN}`]);
  });
});
