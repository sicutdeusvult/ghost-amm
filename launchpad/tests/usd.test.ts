/**
 * Dollars on the pages, on paper.
 *
 * A volume or a market value is on the ledger in SOL. The pages show it in
 * dollars at a price of SOL this site's server hands out (`server/src/usd.ts`:
 * read from the node the site already uses, kept a minute, never handed out
 * older than a quarter of an hour), and in SOL where the server has none.
 * Nothing that is paid is worked out from it. Here: what the server takes
 * for a price and what not, when it asks its node and when it leaves it
 * alone, what it hands out when the node is silent; and on the page's side
 * how a figure in dollars is written, what counts as a dollar, and that a
 * page without a price is given nothing to write, so it writes SOL.
 *
 * What is not here: that Helius answers this question as its documents say
 * it does. No test of this site reaches a node on mainnet.
 */
import type { Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import express from 'express';
import { afterEach, describe, expect, it } from 'vitest';
import { RateLimiter } from '../server/src/http.js';
import { USD_KEPT_MS, USD_QUIET_MS, USD_STALE_MS, WRAPPED_SOL, askSolPrice, readSolPrice, usdRouter } from '../server/src/usd.js';
import { NO_USD, askUsd, askUsdSoon, dollarsOf, forgetUsd, readUsd, solOf, usdNote, usdOfDecimal, usdOfLamports, usdOfSolText, usdOfUnits, usdText } from '../web/src/usd.js';
import { readFileSync } from 'node:fs';

const read = (path: string): string => readFileSync(new URL(path, import.meta.url), 'utf8');
const priced = (price: unknown, currency: unknown = 'USDC'): unknown => ({ id: WRAPPED_SOL, token_info: { symbol: 'SOL', decimals: 9, price_info: { price_per_token: price, currency } } });
const answering = (result: unknown, status = 200): typeof fetch => async () => new Response(JSON.stringify({ jsonrpc: '2.0', id: 1, result }), { status, headers: { 'content-type': 'application/json' } });

describe('what this site\'s server takes for the price of SOL', () => {
  it('is a plain number of USDC that a SOL could cost, and nothing else', () => {
    expect(readSolPrice(priced(187.42))).toBe(187.42);
    expect(readSolPrice(priced(0.01))).toBe(0.01);
    expect(readSolPrice(priced(1_000_000))).toBe(1_000_000);
    for (const [why, result] of [
      ['another currency', priced(187.42, 'USD')],
      ['no currency', { token_info: { price_info: { price_per_token: 187.42 } } }],
      ['text', priced('187.42')],
      ['not a number', priced(Number.NaN)],
      ['endless', priced(Number.POSITIVE_INFINITY)],
      ['nothing', priced(0)],
      ['below a cent', priced(0.009)],
      ['a number of lamports', priced(187_420_000_000)],
      ['less than nothing', priced(-187.42)],
      ['no price', { token_info: {} }],
      ['no token', {}],
      ['a list', []],
      ['null', null],
      ['a word', 'price'],
    ] as const) {
      expect(readSolPrice(result), why).toBeNull();
    }
  });

  it('asks its node one question, for wrapped SOL as a token with a price, and takes no price from a node that fails', async () => {
    const asked: Array<{ url: string; body: unknown; method: unknown }> = [];
    const node: typeof fetch = async (input, init) => {
      asked.push({ url: String(input), body: JSON.parse(String(init?.body)), method: init?.method });
      return new Response(JSON.stringify({ jsonrpc: '2.0', id: 1, result: priced(201.5) }), { status: 200 });
    };
    expect(await askSolPrice('https://node.example/rpc', node)).toBe(201.5);
    expect(asked).toEqual([{ url: 'https://node.example/rpc', method: 'POST', body: { jsonrpc: '2.0', id: 1, method: 'getAsset', params: { id: WRAPPED_SOL, options: { showFungible: true } } } }]);
    // No answer, an answer that is no success, an error in the answer, words that are no JSON: no price, and no throw.
    expect(await askSolPrice('https://node.example/rpc', async () => { throw new Error('down'); })).toBeNull();
    expect(await askSolPrice('https://node.example/rpc', answering(priced(201.5), 502))).toBeNull();
    expect(await askSolPrice('https://node.example/rpc', async () => new Response(JSON.stringify({ jsonrpc: '2.0', id: 1, error: { code: -32000, message: 'no' }, result: priced(201.5) }), { status: 200 }))).toBeNull();
    expect(await askSolPrice('https://node.example/rpc', async () => new Response('<html>busy</html>', { status: 200 }))).toBeNull();
    expect(await askSolPrice('https://node.example/rpc', answering(priced(201.5, 'EUR')))).toBeNull();
  });
});

describe('the route that hands the price out', () => {
  let site: Server | undefined;
  afterEach(async () => {
    await new Promise<void>((resolve) => (site ? site.close(() => resolve()) : resolve()));
    site = undefined;
  });
  const stand = async (rpcUrl: string | undefined, node: typeof fetch, clock: { now: number }, said: string[] = []): Promise<string> => {
    const app = express();
    app.use('/api/usd', usdRouter(rpcUrl, new RateLimiter(), { fetch: node, now: () => clock.now, log: (line) => said.push(line) }));
    site = app.listen(0, '127.0.0.1');
    await new Promise<void>((resolve) => site?.once('listening', resolve));
    return `http://127.0.0.1:${(site.address() as AddressInfo).port}/api/usd`;
  };
  const ask = async (url: string): Promise<{ status: number; body: unknown; cache: string | null }> => {
    const response = await fetch(url);
    return { status: response.status, body: await response.json(), cache: response.headers.get('cache-control') };
  };

  it('answers with the price and when it was read, keeps it a minute, and asks its node again after that', async () => {
    const clock = { now: 1_800_000_000_000 };
    let asks = 0;
    let price = 187.42;
    const url = await stand('https://node.example/rpc', async () => {
      asks += 1;
      return new Response(JSON.stringify({ jsonrpc: '2.0', id: 1, result: priced(price) }), { status: 200 });
    }, clock);
    expect(await ask(url)).toEqual({ status: 200, body: { solUsd: 187.42, at: 1_800_000_000 }, cache: 'no-store' });
    price = 190;
    clock.now += USD_KEPT_MS - 1;
    expect((await ask(url)).body).toEqual({ solUsd: 187.42, at: 1_800_000_000 });
    expect(asks).toBe(1);
    clock.now += 1;
    expect((await ask(url)).body).toEqual({ solUsd: 190, at: 1_800_000_060 });
    expect(asks).toBe(2);
    // Anything under the route but the route itself is not there.
    expect((await ask(`${url}/history`)).status).toBe(404);
  });

  it('hands out what it read before while its node is silent, leaves the node alone a while after a failure, and hands out nothing older than a quarter of an hour', async () => {
    const clock = { now: 1_800_000_000_000 };
    const said: string[] = [];
    let asks = 0;
    let up = true;
    const url = await stand('https://node.example/rpc', async () => {
      asks += 1;
      if (!up) throw new Error('down');
      return new Response(JSON.stringify({ jsonrpc: '2.0', id: 1, result: priced(187.42) }), { status: 200 });
    }, clock, said);
    expect((await ask(url)).body).toEqual({ solUsd: 187.42, at: 1_800_000_000 });
    up = false;
    clock.now += USD_KEPT_MS;
    // The node is asked and fails: the price of a minute ago is still handed out, with the time it was read at.
    expect((await ask(url)).body).toEqual({ solUsd: 187.42, at: 1_800_000_000 });
    expect(asks).toBe(2);
    expect(said).toHaveLength(1);
    expect(said[0]).toMatch(/^usd: the price of SOL could not be read from the node/);
    // Not asked again at once, and said once only.
    clock.now += USD_QUIET_MS - 1;
    await ask(url);
    expect(asks).toBe(2);
    clock.now += 1;
    await ask(url);
    expect([asks, said.length]).toEqual([3, 1]);
    // A quarter of an hour after it was read, and one millisecond: nothing is handed out, and a page shows SOL.
    clock.now = 1_800_000_000_000 + USD_STALE_MS;
    expect((await ask(url)).body).toEqual({ solUsd: 187.42, at: 1_800_000_000 });
    clock.now += 1;
    expect((await ask(url)).body).toEqual({ solUsd: null, at: null });
    // The node comes back: so does the price, and a later failure is said again.
    up = true;
    clock.now += USD_QUIET_MS;
    expect((await ask(url)).body).toEqual({ solUsd: 187.42, at: Math.floor(clock.now / 1000) });
    up = false;
    clock.now += USD_KEPT_MS;
    await ask(url);
    expect(said).toHaveLength(2);
  });

  it('takes sixty questions a minute from one visitor and refuses the next, which costs its node nothing; a page that is refused has no price, and writes SOL', async () => {
    const clock = { now: 1_800_000_000_000 };
    let asks = 0;
    const url = await stand('https://node.example/rpc', async () => {
      asks += 1;
      return new Response(JSON.stringify({ jsonrpc: '2.0', id: 1, result: priced(187.42) }), { status: 200 });
    }, clock);
    const statuses: number[] = [];
    for (let n = 0; n < 62; n += 1) statuses.push((await fetch(url)).status);
    expect(statuses).toEqual([...Array.from({ length: 60 }, () => 200), 429, 429]);
    expect(await ask(url)).toEqual({ status: 429, body: { error: { code: 'RATE_LIMIT', message: 'Too many requests.' } }, cache: 'no-store' });
    expect(asks).toBe(1);
    // The page takes a refusal for no price. Nothing is thrown, and a page without a price is given nothing to write.
    forgetUsd();
    const asked: number[] = [];
    const refused = await askUsd(async (input, init) => {
      const response = await fetch(input, init);
      asked.push(response.status);
      return response;
    }, url.slice(0, -'/usd'.length));
    forgetUsd();
    expect([refused, asked]).toEqual([NO_USD, [429]]);
    expect(usdOfLamports(1_000_000_000n, refused)).toBeNull();
  });

  it('has no price at all on a server that names no node, and asks nobody', async () => {
    const clock = { now: 1_800_000_000_000 };
    let asks = 0;
    const url = await stand(undefined, async () => {
      asks += 1;
      return new Response('{}');
    }, clock);
    expect(await ask(url)).toEqual({ status: 200, body: { solUsd: null, at: null }, cache: 'no-store' });
    expect(asks).toBe(0);
  });

  it('is mounted by the server beside its other routes, with the node the site already uses', () => {
    const index = read('../server/src/index.ts');
    expect(index).toContain("import { usdRouter } from './usd.js';");
    expect(index).toContain("api.use('/usd', usdRouter(env.heliusRpcUrl, limiter, { log }));");
  });
});

describe('how a page writes dollars', () => {
  it('writes an amount with three figures and a letter from a thousand up, whole dollars from a hundred, cents below, and small prices to three figures', () => {
    for (const [dollars, text] of [
      [0, '$0'],
      [0.000078457, '$0.0000785'],
      [0.00419, '$0.00419'],
      [0.5, '$0.5'],
      [1, '$1.00'],
      [12.345, '$12.35'],
      [99.994, '$99.99'],
      [100, '$100'],
      [999.4, '$999'],
      [999.5, '$1K'],
      [1_000, '$1K'],
      [18_840, '$18.8K'],
      [45_160.7, '$45.2K'],
      [78_457.76, '$78.5K'],
      [307_368.8, '$307K'],
      [999_999, '$1M'],
      [1_250_000, '$1.25M'],
      [3_530_992.8, '$3.53M'],
      [2_000_000_000, '$2B'],
      [1.5e12, '$1.5T'],
    ] as const) {
      expect(usdText(dollars), String(dollars)).toBe(text);
    }
    for (const not of [Number.NaN, Number.POSITIVE_INFINITY, -1]) expect(usdText(not)).toBe('—');
  });

  it('takes the server\'s answer for a price only when it is one', () => {
    expect(readUsd({ solUsd: 187.42, at: 1_800_000_000 })).toEqual({ solUsd: 187.42, at: 1_800_000_000 });
    expect(readUsd({ solUsd: 187.42 })).toEqual({ solUsd: 187.42, at: null });
    for (const not of [null, undefined, 'x', 5, [], {}, { solUsd: null, at: null }, { solUsd: '187.42' }, { solUsd: 0 }, { solUsd: -5 }, { solUsd: Number.NaN }, { solUsd: 2_000_000 }]) expect(readUsd(not), JSON.stringify(not)).toEqual(NO_USD);
  });

  it('works out what SOL is worth, and gives nothing where there is no price or no amount', () => {
    const usd = { solUsd: 187.42, at: 1 };
    expect(solOf('1500000000')).toBe(1.5);
    expect(solOf(2_000_000_000n)).toBe(2);
    expect(solOf(-1)).toBeNull();
    expect(solOf('1.5')).toBeNull();
    expect(usdOfLamports('240960000000', usd)).toBe('$45.2K');
    expect(usdOfLamports(18_840_000_000_000n, usd)).toBe('$3.53M');
    expect(usdOfLamports('1640000000000', usd)).toBe('$307K');
    expect(usdOfSolText('418.62', usd)).toBe('$78.5K');
    expect(usdOfSolText('0.00000041862', usd)).toBe('$0.0000785');
    for (const none of [usdOfLamports('240960000000', NO_USD), usdOfLamports('twelve', usd), usdOfSolText('418.62', NO_USD), usdOfSolText('1,000', usd), usdOfSolText('', usd)]) expect(none).toBeNull();
  });

  it('counts a coin that stands for a dollar as a dollar, SOL at its price, and gives no dollars for any other token', () => {
    const usd = { solUsd: 200, at: 1 };
    expect(dollarsOf(3, 'SOL', usd)).toBe(600);
    expect(dollarsOf(3, 'USDC', usd)).toBe(3);
    expect(dollarsOf(3, 'USDT', NO_USD)).toBe(3);
    expect(dollarsOf(3, 'SOL', NO_USD)).toBeNull();
    expect(dollarsOf(3, 'ZEC', usd)).toBeNull();
    expect(dollarsOf(-3, 'SOL', usd)).toBeNull();
    expect(usdOfUnits('1500000000', { symbol: 'SOL', decimals: 9 }, usd)).toBe('$300');
    expect(usdOfUnits(2_500_000n, { symbol: 'USDC', decimals: 6 }, NO_USD)).toBe('$2.50');
    expect(usdOfUnits('100', { symbol: 'ZEC', decimals: 8 }, usd)).toBeNull();
    expect(usdOfUnits('1.5', { symbol: 'SOL', decimals: 9 }, usd)).toBeNull();
    expect(usdOfUnits('100', { symbol: 'SOL', decimals: 40 }, usd)).toBeNull();
    expect(usdOfDecimal('418.62', 'SOL', usd)).toBe('$83.7K');
    expect(usdOfDecimal('418.62', 'USDC', NO_USD)).toBe('$419');
    expect(usdOfDecimal('418.62', 'SOL', NO_USD)).toBeNull();
    expect(usdOfDecimal('four', 'SOL', usd)).toBeNull();
  });

  it('says at what price a figure was worked out and that the price can be old, and says nothing where there is none', () => {
    expect(usdNote({ solUsd: 187.42, at: 1 })).toBe('In dollars at $187 a SOL, a price that can be minutes old.');
    expect(usdNote(NO_USD)).toBe('');
  });

  it('asks this site once in two minutes on a page, never throws, and does not hold a page up for a price', async () => {
    forgetUsd();
    let asks = 0;
    let clock = 1_000_000;
    const send: typeof fetch = async (input) => {
      asks += 1;
      expect(String(input)).toBe('/api/usd');
      return new Response(JSON.stringify({ solUsd: 187.42, at: 1_800_000_000 }), { status: 200 });
    };
    expect(await askUsd(send, '/api', () => clock)).toEqual({ solUsd: 187.42, at: 1_800_000_000 });
    clock += 119_999;
    await askUsd(send, '/api/', () => clock);
    expect(asks).toBe(1);
    clock += 1;
    await askUsd(send, '/api', () => clock);
    expect(asks).toBe(2);
    // A server that fails, is silent, or says something else is a server without a price.
    for (const broken of [async () => { throw new Error('offline'); }, async () => new Response('no', { status: 500 }), async () => new Response('not json', { status: 200 }), async () => new Response(JSON.stringify({ solUsd: 'much' }), { status: 200 })] as Array<typeof fetch>) {
      forgetUsd();
      expect(await askUsd(broken, '/api', () => clock)).toEqual(NO_USD);
    }
    // A server that takes its time: the page gets no price for now, and is not kept waiting.
    forgetUsd();
    const slow: typeof fetch = () => new Promise((resolve) => setTimeout(() => resolve(new Response(JSON.stringify({ solUsd: 187.42, at: 1 }), { status: 200 })), 300));
    const began = Date.now();
    expect(await askUsdSoon(40, slow, '/api')).toEqual(NO_USD);
    expect(Date.now() - began).toBeLessThan(250);
    forgetUsd();
  });
});

describe('the pages that show dollars', () => {
  it('each keep the figure in SOL for a page without a price, and none works out anything that is paid from a price in dollars', () => {
    const pages: Record<string, readonly string[]> = {
      'pages/ghost-home.ts': ['usdNow.solUsd !== null', 'return `${decimalText(text)} ${pair}`;', "figures.append(figure('Market value', worthWords(card.worthSol, usdNow), 'pad-card-value'));"],
      'ghost-pad.ts': ['return usd.solUsd === null ? solWords(worthSol) : usdText(worthSol * usd.solUsd);'],
      'pages/analytics.ts': ['usdOfLamports(lamports, usd) ?? sol(lamports)', "usd.solUsd === null ? inSol : 'US dollars'"],
      'pages/token.ts': ['usdOfDecimal(String(cap), unit.symbol, usdNow)', 'setText(id, dollars ?? inPair);'],
      'pages/index.ts': ['usdOfDecimal(token.marketCap, token.pair.symbol, usdNow)', 'usdOfLamports(lamports ?? \'0\', usdNow)'],
      'pages/ghost-engine.ts': ['setText(\'engine-valuation\', worth ?? worthSol);', 'setText(\'engine-price\', one ?? `${oneSol} SOL`);'],
      'pages/rings.ts': ['usdOfLamports(shielded, usd)', "setText('r-sol', compactSol(shielded));"],
    };
    for (const [file, parts] of Object.entries(pages)) for (const part of parts) expect(read(`../web/src/${file}`), `${file}: ${part}`).toContain(part);
    // What a visitor types or pays stays in the token it is paid in: no form, quote or order reads the price.
    for (const file of ['../shared/src/ghost-engine/flows.ts', '../shared/src/ghost-engine/order.ts', '../web/src/ghost-engine.ts', '../web/src/pages/swap.ts', '../web/src/pages/pay.ts']) expect(read(file), file).not.toMatch(/usd\.js|solUsd|usdOf|askUsd/);
    // The launch form reads the price for two lines of its summary, what the first and the last price of the curve are
    // in dollars, and for nothing it sends: what a launch is made of is the four fields.
    const launchPage = read('../web/src/pages/ghost-launch.ts');
    expect(launchPage.match(/solUsd/g)).toHaveLength(2);
    expect(launchPage).toContain("for (const [id, sol] of [['launch-start-usd', 30], ['launch-end-usd', 420]] as const) {");
    expect(/const form: LaunchForm = \{[^}]*\};/s.exec(launchPage)?.[0]).toBe("const form: LaunchForm = {\n      name: byId<HTMLInputElement>('engine-launch-name').value.trim(),\n      symbol: byId<HTMLInputElement>('engine-launch-symbol').value.trim().toUpperCase(),\n      link: byId<HTMLInputElement>('engine-launch-link').value.trim(),\n      bps: chosenFee(),\n    };");
    const token = read('../web/src/pages/token.ts');
    expect(token.match(/usdNow/g)?.length).toBeLessThanOrEqual(10);
    expect(token).toContain('Trades are quoted and paid in SOL.');
    expect(read('../web/src/pages/ghost-engine.ts')).toContain('Orders are made and paid in SOL.');
  });
});
