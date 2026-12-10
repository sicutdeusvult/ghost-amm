/**
 * A stand for looking at the site as a build for the engine alone made it,
 * with nothing behind it: no ledger, no database, no node.
 *
 * In front of the pages stands what this site's server puts there: its
 * headers, what `GHOST_ENGINE_ONLY=YES` puts in front of its API and of its
 * pages, the route that hands out the price of SOL (`server/src/usd.ts`,
 * with the node it asks made up here), the route that names this site's
 * ring (`server/src/ghost-engine-ring.ts`), and the route a page asks what
 * a market is shown to be worth (`server/src/ghost-engine.ts`, with the
 * service behind it made up here: the route itself reckons how much of a
 * curve is complete, as on the site). Everything else a page asks for is
 * answered here with made-up figures in the shapes the site's own routes
 * answer in: enough tokens, markets, rings and balances for every list of
 * the site to be longer than a phone's screen. Nothing here is real but the
 * public addresses of the platform's token and of the engine.
 *
 * `tests/ghost-pad-page.test.ts` opens a browser in front of it.
 */
import type { Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { type Address, address, getAddressEncoder } from '@solana/kit';
import express from 'express';
import { ghostEngineRouter } from '../server/src/ghost-engine.js';
import { PLATFORM_TOKEN, engineOnlyApi, engineOnlyPages, readEngineOnly } from '../server/src/ghost-engine-only.js';
import { ghostEngineRingRouter, ownRing } from '../server/src/ghost-engine-ring.js';
import { type RateLimiter, securityHeaders } from '../server/src/http.js';
import { USD_STALE_MS, WRAPPED_SOL, usdRouter } from '../server/src/usd.js';
import { DoorError, type GhostDoors } from '../shared/src/ghost-engine/doors.js';
import { START_VALUATION, GRADUATION_VALUATION, curveProgress } from '../shared/src/ghost-engine/profile.js';
import { statusFixture } from './fixtures.js';

/** The engine's program on mainnet: a public address. Its ring's address follows from it. */
export const ENGINE_PROGRAM = 'DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp';
/** What this stand says a SOL costs, in dollars. */
export const STAND_SOL_USD = 187.42;
/** How many markets the engine of this stand runs, how many tokens its wallet holds in public, how many assets its rings list. */
export const STAND_MARKETS = 37;
export const STAND_HELD = 14;
export const STAND_ASSETS = 759;
/** What this stand's list says of the kept token: its worth and its day's volume, in SOL and in lamports. */
export const KEPT_CAP_SOL = '418.62';
export const KEPT_VOLUME_24H = '240960000000';
export const KEPT_PRICE_SOL = '0.00000041862';
/** The totals of this stand, in lamports. */
export const TOTAL_VOLUME = '18840000000000';
export const TOTAL_VOLUME_24H = '240960000000';
export const SOL_SHIELDED = '1640000000000';

const TOKEN_PROGRAM = 'TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA';
const SOL = { id: 'SOL', symbol: 'SOL', mint: WRAPPED_SOL, decimals: 9 };
const B58 = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz';

/** A made-up address that reads as a real one: 32 bytes, written in base 58. The same number gives the same address. */
export function madeUp(seed: number): string {
  let x = (seed * 2654435761) >>> 0;
  let n = 0n;
  for (let i = 0; i < 32; i++) {
    x = (Math.imul(x, 1103515245) + 12345) >>> 0;
    n = (n << 8n) | BigInt(i === 0 ? 64 + ((x >>> 8) % 128) : (x >>> 8) % 256);
  }
  let out = '';
  while (n > 0n) {
    out = B58[Number(n % 58n)] + out;
    n /= 58n;
  }
  return out;
}

/** What the made-up service of this stand shows a market of the list to be worth, in lamports: the n-th market of the list, newest last. */
export function standValuation(n: number): bigint {
  // A pool is worth more than a curve can be; a curve stands somewhere between its first price and its last.
  if (n % 5 === 0) return GRADUATION_VALUATION + BigInt((n * 53) % 900) * 1_000_000_000n;
  const share = BigInt(((n * 37) % 97) + 1);
  return START_VALUATION + ((GRADUATION_VALUATION - START_VALUATION - 1_000_000_000n) * share) / 100n;
}

/** How much of its curve the n-th market of this stand has complete, as this site's own route reckons it from that. */
export function standProgress(n: number): number {
  return curveProgress({ phase: n % 5 === 0 ? 'pool' : 'curve', valuation: standValuation(n) });
}

export interface PadStand {
  readonly origin: string;
  /** The address of the engine's ring, as this site's own code works it out from the program's. */
  readonly ring: string;
  /** What the pages asked of the API, each path once for every time it was asked. */
  readonly asked: string[];
  /** The node the price is read from stops answering, and what was read before is too old to hand out. */
  losePrice(): void;
  /** The site is no longer told which program is the engine's: it has no ring of its own to show. */
  loseRing(): void;
  /** The service that runs the markets stops answering: this site has nothing to say of what a market is worth. */
  loseService(): void;
  /** This site answers the engine's routes as it does a visitor who asked too often. */
  tooOften(): void;
  /** All of it is put back. */
  restore(): void;
  close(): Promise<void>;
}

export async function padStand(web: string): Promise<PadStand> {
  const now = Math.floor(Date.now() / 1000);
  const ring = (await ownRing(ENGINE_PROGRAM))?.ring ?? '';
  const asked: string[] = [];
  let priceLost = false;
  let ringLost = false;
  let serviceLost = false;
  let askedTooOften = false;
  let clock = 0;
  const spark = (seed: number): number[] => Array.from({ length: 24 }, (_, i) => 50 + Math.round(30 * Math.sin((i + seed) / 3) + ((i * seed) % 7)));
  const kept = {
    mint: PLATFORM_TOKEN,
    pool: madeUp(11),
    feeBps: 200,
    creator: madeUp(12),
    modules: null,
    name: 'Privacy',
    symbol: 'PRV',
    description: 'The platform token, as a stand for a test lists it.',
    image: '',
    website: '',
    twitter: '',
    stage: 'graduated',
    pair: SOL,
    price: KEPT_PRICE_SOL,
    marketCap: KEPT_CAP_SOL,
    progress: 1,
    reserve: '0',
    threshold: '420000000000',
    fees: '371230000000',
    volume: TOTAL_VOLUME,
    volume24h: KEPT_VOLUME_24H,
    supply: '1000000000000000',
    burned: '0',
    createdAt: now - 40 * 86_400,
    spark: spark(3),
    change24h: 0.0412,
  };
  const markets = Array.from({ length: STAND_MARKETS }, (_, i) => ({
    mint: madeUp(1000 + i),
    account: madeUp(1100 + i),
    creator: madeUp(1200 + i),
    feeBps: [200, 300, 400][i % 3],
    name: `Ghost market ${i + 1}`,
    symbol: `GM${i + 1}`,
    link: '',
    state: i % 5 === 0 ? 'pool' : 'curve',
    created: String(477_906_400 + i * 50),
    opened: String(477_906_420 + i * 50),
    graduated: i % 5 === 0 ? String(477_909_000 + i) : null,
    changes: String(3 + i),
    lastChange: String(477_950_000 + i),
  }));
  /** The service behind this site's route, made up: it shows the markets of the list, and knows no other. */
  const hex = (mint: string): string => Array.from(getAddressEncoder().encode(address(mint) as Address), (byte) => byte.toString(16).padStart(2, '0')).join('');
  const byHex = new Map(markets.map((market, n) => [hex(market.mint), n] as const));
  const gone = (door: string): never => {
    throw new DoorError(door, 503, 'UNAVAILABLE', 'the service of this stand does not answer');
  };
  const doors: GhostDoors = {
    status: async () => gone('status'),
    market: async (mint) => {
      if (serviceLost) return gone('market');
      const n = byHex.get(mint);
      if (n === undefined) return { shown: false, why: 'no_such_market' };
      return { shown: true, slot: 477_989_000n, phase: n % 5 === 0 ? 'pool' : 'curve', valuation: standValuation(n) };
    },
    quote: async () => gone('quote'),
    register: async () => gone('register'),
    claim: async () => gone('claim'),
    opening: async () => gone('opening'),
    work: async () => gone('work'),
  };
  const kinds = ['shield', 'unshield', 'trade', 'transfer', 'swap', 'self', 'private', 'token', 'upkeep', 'other'];
  const row = (i: number): unknown => ({
    signature: madeUp(500 + i) + madeUp(507 + i),
    slot: 477_900_000 + i * 13,
    at: (now - i * 97) * 1000,
    kind: kinds[i % kinds.length],
    payer: madeUp(600 + i),
    senders: [madeUp(600 + i)],
    recipients: i % 3 ? [madeUp(700 + i)] : [],
    legs: [{ mint: WRAPPED_SOL, amount: String((i + 1) * 123_456_789), dir: i % 2 ? 'in' : 'out' }],
    via: [],
    ring: i % 6 === 0 ? ENGINE_PROGRAM : null,
  });
  const asset = (i: number): unknown => ({
    mint: i === 0 ? WRAPPED_SOL : i === 1 ? PLATFORM_TOKEN : madeUp(800 + i),
    symbol: i === 0 ? 'SOL' : i === 1 ? 'PRV' : `AS${i}`,
    name: i === 0 ? 'Solana' : i === 1 ? 'Privacy' : `Asset ${i}`,
    image: '',
    decimals: 9,
    supply: '1000000000000000000',
    shielded: String(Math.round(1640e9 / (i + 1))),
    shareBps: i ? 120 + i : null,
    flow24h: String(14e9 * (i % 5)),
    flow7d: String(90e9 * (i % 7)),
    moves24h: 40 - (i % 40),
    listed: i < 2,
    trail: spark(i),
    firstSeen: (now - i * 86_400) * 1000,
  });
  const labels = { [WRAPPED_SOL]: { symbol: 'SOL', decimals: 9, listed: true }, [PLATFORM_TOKEN]: { symbol: 'PRV', decimals: 6, listed: true } };
  const rings = [
    { program: madeUp(901), config: madeUp(902), authority: madeUp(903), activated: true, paused: false, authorityRail: true, firstSeen: (now - 20 * 86_400) * 1000, moves: 4120 },
    { program: ENGINE_PROGRAM, config: ring, authority: '', activated: false, paused: false, authorityRail: false, firstSeen: (now - 86_400) * 1000, moves: 0 },
    { program: madeUp(911), config: madeUp(912), authority: madeUp(913), activated: true, paused: true, authorityRail: false, firstSeen: (now - 9 * 86_400) * 1000, moves: 12 },
  ];
  /** The node this stand's price is read from: it answers the one question the route asks, in the shape Helius answers in. */
  const node: typeof fetch = async (_input, init) => {
    if (priceLost) throw new Error('the node of this stand does not answer');
    const call = JSON.parse(String(init?.body ?? '{}')) as { id?: unknown; method?: unknown; params?: { id?: unknown } };
    if (call.method !== 'getAsset' || call.params?.id !== WRAPPED_SOL) return new Response(JSON.stringify({ jsonrpc: '2.0', id: call.id, error: { code: -32601, message: 'not asked for here' } }), { status: 200 });
    return new Response(JSON.stringify({ jsonrpc: '2.0', id: call.id, result: { id: WRAPPED_SOL, token_info: { symbol: 'SOL', decimals: 9, price_info: { price_per_token: STAND_SOL_USD, currency: 'USDC' } } } }), { status: 200, headers: { 'content-type': 'application/json' } });
  };
  /** What the wallet of the tab holds in public on this stand: some SOL, and a handful of tokens. */
  const rpc = (call: { id?: unknown; method?: unknown; params?: unknown[] }): unknown => {
    const done = (result: unknown): unknown => ({ jsonrpc: '2.0', id: call.id, result });
    const context = { apiVersion: '2.3.0', slot: 477_990_000 };
    if (call.method === 'getBalance') return done({ context, value: 2_340_000_000 });
    if (call.method === 'getTokenAccountsByOwner') {
      const program = (call.params?.[1] as { programId?: unknown } | undefined)?.programId;
      if (program !== TOKEN_PROGRAM) return done({ context, value: [] });
      return done({
        context,
        value: Array.from({ length: STAND_HELD }, (_, i) => ({
          pubkey: madeUp(4000 + i),
          account: {
            data: { program: 'spl-token', parsed: { info: { isNative: false, mint: i === 0 ? PLATFORM_TOKEN : madeUp(4100 + i), owner: call.params?.[0], state: 'initialized', tokenAmount: { amount: String((i + 1) * 12_345_678_901), decimals: 6, uiAmount: (i + 1) * 12_345.678901, uiAmountString: String((i + 1) * 12_345.678901) } }, type: 'account' }, space: 165 },
            executable: false,
            lamports: 2_039_280,
            owner: TOKEN_PROGRAM,
            rentEpoch: 0,
            space: 165,
          },
        })),
      });
    }
    if (call.method === 'getMultipleAccounts') return done({ context, value: ((call.params?.[0] as unknown[] | undefined) ?? []).map(() => null) });
    if (call.method === 'getAccountInfo') return done({ context, value: null });
    return { jsonrpc: '2.0', id: call.id, error: { code: -32000, message: 'This stand has no ledger.' } };
  };

  const here = readEngineOnly({ GHOST_ENGINE_ONLY: 'YES' });
  // A test opens more pages in a minute than a visitor does: 68 for the look at every page at four sizes alone, and
  // each of them asks this site what a SOL costs. The site takes 60 such questions a minute from one visitor. Whether
  // the test is refused the price on the page it reads dollars from would then be a matter of how fast the machine
  // is. So the routes of this stand take every question; how often one visitor may ask each of them is held on
  // paper, with the limiter as the site has it (`usd.test.ts`, `ghost-own-ring.test.ts`, `ghost-pad.test.ts`).
  const limiter = { take: () => true } as unknown as RateLimiter;
  // The engine's routes take every question too, until the stand is told that this visitor asked too often.
  const engineLimiter = { take: () => !askedTooOften } as unknown as RateLimiter;
  const app = express();
  app.use(securityHeaders);
  app.use('/api', (request, _response, next) => {
    asked.push(request.path);
    next();
  });
  app.use('/api', engineOnlyApi(here));
  // This site's own two routes of this release, as its server mounts them.
  app.use('/api/usd', usdRouter('http://node.of.this.stand.invalid/', limiter, { fetch: node, now: () => Date.now() + clock }));
  app.use('/api/ghost-engine/ring', (request, response, next) => ghostEngineRingRouter(limiter, ringLost ? {} : { program: ENGINE_PROGRAM })(request, response, next));
  // The address of this stand is one this site works at, as the site's own address is on the site.
  let origin = '';
  app.get('/api/status', (_request, response) => response.json(statusFixture({ origins: [origin] })));
  app.get('/api/stats', (_request, response) => response.json({ tokens: 1, reserveLamports: '371000000000', volumeLamports: TOTAL_VOLUME, volume24hLamports: TOTAL_VOLUME_24H, feeLamports: '371230000000', graduated: 1 }));
  app.get('/api/tokens', (request, response) => {
    if (typeof request.query['mints'] === 'string') return response.json({ tokens: request.query['mints'].split(',').includes(PLATFORM_TOKEN) ? [kept] : [] });
    if (request.query['creator']) return response.json({ tokens: [] });
    return response.json({ tokens: [kept], total: 1, page: 1, pages: 1, size: 24 });
  });
  app.get('/api/tokens/:mint', (request, response) => {
    if (request.params.mint !== PLATFORM_TOKEN) return response.status(404).json({ error: { code: 'NOT_FOUND', message: 'No token with that address was launched on this platform.' } });
    return response.json({ ...kept, history: Array.from({ length: 60 }, (_, i) => ({ at: now - (60 - i) * 3600, price: (Number(kept.price) * (0.8 + 0.4 * Math.abs(Math.sin(i / 7)))).toFixed(12) })), module: null });
  });
  app.get('/api/rings/overview', (_request, response) =>
    response.json({ enabled: true, since: (now - 30 * 86_400) * 1000, through: (now - 30) * 1000, complete: true, tokens: STAND_ASSETS, wallets: 5210, tx24h: 1832, txAll: 91_234, active24h: 380, shields24h: 410, unshields24h: 366, transfers24h: 611, solShielded: SOL_SHIELDED, solFlow24h: '212000000000' }),
  );
  app.get('/api/rings/custom', (_request, response) => response.json({ enabled: true, readAt: Date.now() - 60_000, activation: 'governance', rings }));
  app.get('/api/rings/tokens', (request, response) => {
    const page = Math.max(1, Number(request.query['page'] ?? 1));
    const size = 25;
    response.json({ assets: Array.from({ length: Math.max(0, Math.min(size, STAND_ASSETS - (page - 1) * size)) }, (_, i) => asset((page - 1) * size + i)), total: STAND_ASSETS, page, pages: Math.ceil(STAND_ASSETS / size), size });
  });
  app.get('/api/rings/feed', (_request, response) => response.json({ rows: Array.from({ length: 25 }, (_, i) => row(i)), labels, next: 'next-1' }));
  app.get('/api/ghost-engine/standing', (_request, response) => response.json({ program: 'deployed', replaceable: true, slot: '477906333', ring: 'waiting' }));
  app.get('/api/ghost-engine/markets', (_request, response) => response.json({ slot: '477990000', count: markets.length, markets }));
  // What a market is shown to be worth: this site's own routes to the engine, in front of the made-up service. They
  // stand after the made-up answers above, and answer the rest of what a page asks of the engine as the site does.
  app.use('/api/ghost-engine', ghostEngineRouter(undefined, engineLimiter, { doors, now: () => Date.now() + clock }));
  app.post('/api/helius', express.json({ limit: '256kb', type: () => true }), (request, response) => {
    const body = request.body as unknown;
    response.json(Array.isArray(body) ? body.map((call) => rpc(call as { id?: unknown; method?: unknown; params?: unknown[] })) : rpc((body ?? {}) as { id?: unknown; method?: unknown; params?: unknown[] }));
  });
  app.use('/api', (_request, response) => response.status(404).json({ error: { code: 'NOT_FOUND', message: 'not on this stand' } }));
  app.use(engineOnlyPages(here, web, () => undefined));
  app.use(express.static(web, { extensions: ['html'], index: 'index.html' }));
  const site: Server = app.listen(0, '127.0.0.1');
  await new Promise<void>((resolve, reject) => {
    site.once('listening', resolve);
    site.once('error', reject);
  });
  origin = `http://127.0.0.1:${(site.address() as AddressInfo).port}`;
  return {
    origin,
    ring,
    asked,
    losePrice() {
      priceLost = true;
      // What was read is older than this site hands out: the route has nothing to give.
      clock += USD_STALE_MS + 60_000;
    },
    loseRing() {
      ringLost = true;
    },
    loseService() {
      serviceLost = true;
      // What the service said of a market before is older than this site keeps it, for a card or for a page.
      clock += 31_000;
    },
    tooOften() {
      askedTooOften = true;
    },
    restore() {
      priceLost = false;
      ringLost = false;
      serviceLost = false;
      askedTooOften = false;
      // Past the while this site leaves a node alone that did not answer.
      clock += 60_000;
    },
    close: () => new Promise<void>((resolve) => site.close(() => resolve())),
  };
}
