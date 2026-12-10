/**
 * This site with the GHOST engine as its one way to launch a token.
 *
 * One setting on the server, `GHOST_ENGINE_ONLY=YES`: the front page is the
 * engine's markets, `/create` is the engine's launch form, the requests a
 * launch on a Meteora curve made of this server, the form that launched a
 * native market and the list of the native markets are closed, and of the
 * tokens launched here before, only the kept ones are shown. A native
 * market's own page and the page of its fees are left, for whoever holds
 * something there. These tests hold each of those to what the code does: the two
 * settings as they are read, the database as the site then shows it (held
 * against a second database that has the kept tokens and no other), what
 * stands in front of the API and in front of the pages (asked over HTTP),
 * the foot of the pages as a build for the setting makes it from the site's
 * own, and what the two new pages ask this site and take from its answers.
 *
 * Nothing here needs a ledger, a browser or the run: it is all on paper.
 */
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import type { AddressInfo } from 'node:net';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import express from 'express';
import { afterAll, describe, expect, it } from 'vitest';
import { TOKEN_SORTS, type TokenSort } from '../shared/src/api.js';
import { CREATOR_SHARE, FEE_TIERS_BPS } from '../shared/src/ghost-engine/profile.js';
import { RELEASE } from '../shared/src/constants.js';
import { Store, type TokenRow } from '../server/src/db.js';
import { EnvError } from '../server/src/env.js';
import {
  BUILD_MARK, CLOSED_PAGES, MOST_KEPT, NATIVE_PAGES_LEFT, PLATFORM_TOKEN, builtFor, engineOnlyApi, engineOnlyPages, engineOnlyWords, pageOfKept, readEngineOnly, shownStore, totalsOfKept,
} from '../server/src/ghost-engine-only.js';
import { ENGINE_BUILD_MARK, ENGINE_FACTS, engineFooter } from '../web/src/ghost-engine-footer.js';
import { EngineUnavailable, askKept, askLaunches, engineOnlyHere, keptCountWords, marketPage, readKept, readLaunches, stageWords, tokenPage } from '../web/src/ghost-engine-only.js';

const read = (path: string): string => readFileSync(new URL(path, import.meta.url), 'utf8');
const made: string[] = [];
const folder = (): string => {
  const dir = mkdtempSync(join(tmpdir(), 'ghost-only-'));
  made.push(dir);
  return dir;
};
afterAll(() => {
  for (const dir of made) rmSync(dir, { recursive: true, force: true });
});

// Token addresses that are addresses: the platform's own token, and others that stand for tokens launched here before.
const PRV = PLATFORM_TOKEN;
const A = 'EPjFWdd5AufqSSqeM2qN1xzybapC8G4wEGGkZwyTDt1v';
const B = 'Es9vMFrzaCERmJfrF4H2FYD4KCoNkY11McCe8BenwNYB';
const C = 'So11111111111111111111111111111111111111112';
const D = '6gBq2J7rg3x2ic1de6QBSXq5WLfuaLfswGz7tvmKkz6P';
const ALICE = 'TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA';
const BOB = 'ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW';
const CONFIG = '11111111111111111111111111111111';

/** A token as the indexer writes one, with figures that differ from token to token so that every order of the list tells them apart. */
function put(store: Store, mint: string, n: number, more: Partial<{ creator: string; symbol: string; name: string; stage: string; pair: string; fee_bps: number }> = {}): void {
  const pair = more.pair ?? 'SOL';
  store.upsertToken(
    {
      mint,
      pool: CONFIG,
      config: CONFIG,
      fee_bps: more.fee_bps ?? [200, 300, 400][n % 3] as number,
      creator: more.creator ?? ALICE,
      name: more.name ?? `Token ${n}`,
      symbol: more.symbol ?? `T${n}`,
      uri: `https://example.org/${n}.json`,
      stage: more.stage ?? (n % 2 === 0 ? 'curve' : 'graduated'),
      price_sol: `0.00000${n}`,
      market_cap_sol: `${(7 * n) % 5 + n}`,
      progress: ((n * 37) % 100) / 100,
      reserve_lamports: `${n * 1_000_000_000}`,
      threshold_lamports: '85000000000',
      fee_lamports: `${((n * 13) % 7) * 100_000_000 + n}`,
      pair,
      ...(pair === 'SOL' ? {} : { cap_sol: n * 1.5, reserve_sol: n * 0.25, fee_sol: n * 0.125 }),
    },
    1_000 + n,
  );
  store.setVolume(mint, `${((n * 5) % 4) * 1_000_000_000}`, pair === 'SOL' ? undefined : ((n * 5) % 4) * 0.5);
}

describe('the two settings, as the server reads them', () => {
  it('leave the site as it was where nothing is set, and where the switch is NO', () => {
    expect(readEngineOnly({})).toEqual({ engineOnly: false, kept: [] });
    expect(readEngineOnly({ GHOST_ENGINE_ONLY: 'NO' })).toEqual({ engineOnly: false, kept: [] });
    expect(readEngineOnly({ GHOST_ENGINE_ONLY: '  ' })).toEqual({ engineOnly: false, kept: [] });
    expect(engineOnlyWords(readEngineOnly({}))).toBeUndefined();
  });

  it('keep the platform\'s own token, and no other, where the switch is YES and no token is named', () => {
    expect(PLATFORM_TOKEN).toBe('GKg5RfhuCVprXSyESwpNznuzrWD5mCmjeg1eb1LejyZP');
    expect(readEngineOnly({ GHOST_ENGINE_ONLY: 'YES' })).toEqual({ engineOnly: true, kept: [PLATFORM_TOKEN] });
    expect(readEngineOnly({ GHOST_ENGINE_ONLY: ' YES ' })).toEqual({ engineOnly: true, kept: [PLATFORM_TOKEN] });
  });

  it('keep the tokens that are named, in the order they are named, and only those', () => {
    expect(readEngineOnly({ GHOST_ENGINE_ONLY: 'YES', GHOST_ENGINE_KEPT_TOKENS: ` ${A}, ${PRV} ,${B}` })).toEqual({ engineOnly: true, kept: [A, PRV, B] });
    expect(readEngineOnly({ GHOST_ENGINE_ONLY: 'YES', GHOST_ENGINE_KEPT_TOKENS: A })).toEqual({ engineOnly: true, kept: [A] });
  });

  it('refuse a switch that is not exactly YES or NO, and a list that is not a list of token addresses, each with its reason', () => {
    const no = (env: Record<string, string>, words: string): void => {
      let thrown: unknown;
      try {
        readEngineOnly(env);
      } catch (error) {
        thrown = error;
      }
      expect(thrown, JSON.stringify(env)).toBeInstanceOf(EnvError);
      expect((thrown as Error).message, JSON.stringify(env)).toContain(words);
    };
    for (const value of ['yes', 'Yes', 'true', '1', 'ON', 'YES!']) no({ GHOST_ENGINE_ONLY: value }, 'GHOST_ENGINE_ONLY must be exactly YES or NO.');
    no({ GHOST_ENGINE_ONLY: 'YES', GHOST_ENGINE_KEPT_TOKENS: `${A},` }, 'must be token addresses');
    no({ GHOST_ENGINE_ONLY: 'YES', GHOST_ENGINE_KEPT_TOKENS: `${A};${B}` }, 'must be token addresses');
    no({ GHOST_ENGINE_ONLY: 'YES', GHOST_ENGINE_KEPT_TOKENS: 'PRV' }, 'must be token addresses');
    no({ GHOST_ENGINE_ONLY: 'YES', GHOST_ENGINE_KEPT_TOKENS: `${A},${B},${A}` }, 'names a token twice');
    // A list without the switch would be believed and would do nothing.
    no({ GHOST_ENGINE_KEPT_TOKENS: A }, 'Without that it does nothing');
    no({ GHOST_ENGINE_ONLY: 'NO', GHOST_ENGINE_KEPT_TOKENS: A }, 'Without that it does nothing');
  });

  it('keep at most twenty tokens', () => {
    expect(MOST_KEPT).toBe(20);
    // Twenty-one addresses that are addresses: one byte counted up, written in base 58 by the store's own test tokens would need a codec; these are made by hand.
    const many = ['11111111111111111111111111111112', '11111111111111111111111111111113', '11111111111111111111111111111114', '11111111111111111111111111111115', '11111111111111111111111111111116', '11111111111111111111111111111117', '11111111111111111111111111111118', '11111111111111111111111111111119', '1111111111111111111111111111111A', '1111111111111111111111111111111B', '1111111111111111111111111111111C', '1111111111111111111111111111111D', '1111111111111111111111111111111E', '1111111111111111111111111111111F', '1111111111111111111111111111111G', '1111111111111111111111111111111H', '1111111111111111111111111111111J', '1111111111111111111111111111111K', '1111111111111111111111111111111L', '1111111111111111111111111111111M', '1111111111111111111111111111111N'];
    expect(readEngineOnly({ GHOST_ENGINE_ONLY: 'YES', GHOST_ENGINE_KEPT_TOKENS: many.slice(0, 20).join(',') }).kept).toHaveLength(20);
    expect(() => readEngineOnly({ GHOST_ENGINE_ONLY: 'YES', GHOST_ENGINE_KEPT_TOKENS: many.join(',') })).toThrow('names 21 tokens. At most 20 are kept.');
  });

  it('say in one line what is closed, what is still shown, what goes on, and how to open it all again', () => {
    const one = engineOnlyWords({ engineOnly: true, kept: [PRV] }) as string;
    expect(one).toContain('GHOST_ENGINE_ONLY=YES');
    expect(one).toContain('The Meteora launch form, the native launch form and the list of native markets are closed; the page of a native market and the page of its fees are still served.');
    expect(one).toContain(`one is still shown: ${PRV}.`);
    expect(one).toContain('its prices are still read, and fee modules still pay.');
    expect(one).toContain('GHOST_ENGINE_ONLY=NO opens all of it again.');
    expect(engineOnlyWords({ engineOnly: true, kept: [PRV, A] })).toContain(`2 are still shown: ${PRV}, ${A}.`);
  });
});

describe('the database, as the site shows it', () => {
  /** A database with six tokens launched here before, and a second one that has the kept ones and no other. */
  function two(kept: readonly string[]): { all: Store; keptOnly: Store } {
    const all = new Store(folder());
    const keptOnly = new Store(folder());
    const tokens: Array<[string, number, Parameters<typeof put>[3]]> = [
      [PRV, 1, { creator: ALICE, symbol: 'PRV', name: 'Privacy' }],
      [A, 2, { creator: BOB, symbol: 'ALPHA', name: 'Alpha Cat' }],
      [B, 3, { creator: ALICE, symbol: 'BETA', name: 'Beta 100%', pair: 'USDC' }],
      [C, 4, { creator: BOB, symbol: 'CAT', name: 'alpha dog' }],
      [D, 5, { creator: ALICE, symbol: 'DELTA', name: 'Delta', fee_bps: 0 }],
      [ALICE, 6, { creator: BOB, symbol: 'ECHO', name: 'Echo' }],
    ];
    for (const [mint, n, more] of tokens) {
      put(all, mint, n, more);
      if (kept.includes(mint)) put(keptOnly, mint, n, more);
    }
    return { all, keptOnly };
  }

  it('is the database itself where the switch is off', () => {
    const { all } = two([]);
    expect(shownStore(all, { engineOnly: false, kept: [] })).toBe(all);
    expect(all.allTokens()).toHaveLength(6);
    all.close();
  });

  it('lists the kept tokens and no other, exactly as a database that held only them would: every page, every order, every search, every pair', () => {
    const kept = [PRV, A, B, D];
    const { all, keptOnly } = two(kept);
    const said: string[] = [];
    const shown = shownStore(all, { engineOnly: true, kept }, (line) => said.push(line));
    expect(said).toEqual([engineOnlyWords({ engineOnly: true, kept })]);
    let asked = 0;
    for (const sort of TOKEN_SORTS as readonly TokenSort[]) {
      for (const query of [undefined, '', 'alpha', 'ALPHA', 'a', '100%', 'cat', 'GKg5', 'gkg5', 'T', 'nothing-like-it', 'e']) {
        for (const pair of [undefined, 'SOL', 'USDC', 'HSOL']) {
          for (const [page, size] of [[1, 24], [1, 2], [2, 2], [3, 2], [1, 1], [9, 5], [1, 100], [0, 0]] as const) {
            const input = { page, size, sort, ...(query === undefined ? {} : { query }), ...(pair === undefined ? {} : { pair }) };
            const got = shown.tokenPage(input);
            const want = keptOnly.tokenPage(input);
            expect(got.total, JSON.stringify(input)).toBe(want.total);
            expect(got.rows.map((row) => row.mint), JSON.stringify(input)).toEqual(want.rows.map((row) => row.mint));
            asked += 1;
          }
        }
      }
    }
    expect(asked).toBe(5 * 12 * 4 * 8);
    // The orders are told apart by the figures: no two of them put the four kept tokens in one order by accident alone.
    const orders = new Set((TOKEN_SORTS as readonly TokenSort[]).map((sort) => shown.tokenPage({ page: 1, size: 24, sort }).rows.map((row) => row.symbol).join(' ')));
    expect(orders.size).toBeGreaterThanOrEqual(4);
    all.close();
    keptOnly.close();
  });

  it('counts the kept tokens and no other in the totals, to the lamport as that second database counts them', () => {
    for (const kept of [[PRV], [PRV, A, B, D], [B], [D, C]]) {
      const { all, keptOnly } = two(kept);
      const shown = shownStore(all, { engineOnly: true, kept });
      expect(shown.totals(), kept.join(',')).toEqual(keptOnly.totals());
      expect(shown.totals().tokens).toBe(kept.length);
      expect(all.totals().tokens).toBe(6);
      all.close();
      keptOnly.close();
    }
  });

  it('names a kept token to a wallet and to its creator, and no other token to anybody', () => {
    const { all } = two([PRV, B]);
    const shown = shownStore(all, { engineOnly: true, kept: [PRV, B] });
    expect(shown.tokensByMints([A, PRV, C, B, D]).map((row) => row.mint).sort()).toEqual([B, PRV].sort());
    expect(shown.tokensByMints([A, C, D])).toEqual([]);
    expect(shown.tokensByMints([])).toEqual([]);
    expect(shown.tokensByCreator(ALICE).map((row) => row.mint)).toEqual([B, PRV]);
    expect(shown.tokensByCreator(ALICE, 1).map((row) => row.mint)).toEqual([B]);
    expect(shown.tokensByCreator(BOB)).toEqual([]);
    expect(all.tokensByCreator(BOB)).toHaveLength(3);
    expect(shown.tokens().map((row) => row.mint)).toEqual([B, PRV]);
    expect(shown.tokens(1).map((row) => row.mint)).toEqual([B]);
    all.close();
  });

  it('shows nothing where no kept token was ever launched here', () => {
    const { all } = two([]);
    const shown = shownStore(all, { engineOnly: true, kept: [BOB] });
    expect(shown.tokenPage({ page: 1, size: 24, sort: 'hot' })).toEqual({ rows: [], total: 0 });
    expect(shown.totals()).toEqual({ tokens: 0, graduated: 0, reserveLamports: '0', volumeLamports: '0', volume24hLamports: '0', feeLamports: '0' });
    expect(shown.tokensByMints([PRV, A])).toEqual([]);
    all.close();
  });

  it('leaves to the indexer and to the keeper of the fee modules what they work from: one token by its mint, every token, and every write', () => {
    const { all } = two([PRV]);
    const shown = shownStore(all, { engineOnly: true, kept: [PRV] });
    // A token that is not shown is still read by its mint and still among all of them: its prices go on being read, and its fee modules go on paying.
    expect(shown.token(A)?.symbol).toBe('ALPHA');
    expect(shown.allTokens().map((row) => row.mint)).toEqual([PRV, A, B, C, D, ALICE]);
    expect(shown.knownMints()).toEqual(new Set([PRV, A, B, C, D, ALICE]));
    // A write through what the site shows is a write to the database.
    shown.setVolume(A, '123000000000');
    expect(all.token(A)?.volume_24h_lamports).toBe('123000000000');
    put(shown, BOB, 7, { symbol: 'NEW' });
    expect(all.token(BOB)?.symbol).toBe('NEW');
    expect(shown.transaction(() => shown.allTokens().length)).toBe(7);
    expect(shown.tokenPage({ page: 1, size: 24, sort: 'new' }).rows.map((row) => row.mint)).toEqual([PRV]);
    shown.setListedConfigs([]);
    expect(shown.token(PRV)).toBeUndefined();
    expect(shown.tokenPage({ page: 1, size: 24, sort: 'new' }).total).toBe(0);
    all.close();
  });

  it('orders and counts by the functions the tests above hold to the database', () => {
    const rows = [{ mint: A, created_at: 2, volume_sol: 0, fee_sol: 1, fee_bps: 0, cap_sol: 1, progress: 0, pair: 'SOL', symbol: 'A', name: 'a' }, { mint: B, created_at: 1, volume_sol: 0, fee_sol: 1, fee_bps: 100, cap_sol: 1, progress: 0, pair: 'SOL', symbol: 'B', name: 'b' }] as unknown as TokenRow[];
    // A fee rate of nothing has no volume since launch: it sorts last, whatever its fees.
    expect(pageOfKept(rows, { page: 1, size: 24, sort: 'volume' }).rows.map((row) => row.mint)).toEqual([B, A]);
    expect(pageOfKept(rows, { page: 1, size: 24, sort: 'new' }).rows.map((row) => row.mint)).toEqual([A, B]);
    expect(totalsOfKept([]).tokens).toBe(0);
    // A page never holds more than forty-eight, whatever is asked for, as in the database.
    const many = Array.from({ length: 60 }, (_, i) => ({ ...rows[1], mint: `${B}${i}`, created_at: i })) as unknown as TokenRow[];
    expect(pageOfKept(many, { page: 1, size: 100, sort: 'new' }).rows).toHaveLength(48);
    expect(pageOfKept(many, { page: 2, size: 100, sort: 'new' }).rows).toHaveLength(12);
    expect(pageOfKept(many, { page: 1, size: 100, sort: 'new' }).total).toBe(60);
  });
});

/** Serves an app on this machine for as long as `work` runs. */
async function served(app: express.Express, work: (url: string) => Promise<void>): Promise<void> {
  const server = app.listen(0, '127.0.0.1');
  await new Promise<void>((resolve) => server.once('listening', () => resolve()));
  try {
    await work(`http://127.0.0.1:${(server.address() as AddressInfo).port}`);
  } finally {
    await new Promise<void>((resolve) => server.close(() => resolve()));
  }
}

/** The API as the server mounts it: what stands in front, and behind it a route that says that a request got through. */
function api(here: ReturnType<typeof readEngineOnly>): express.Express {
  const app = express();
  const routes = express.Router();
  routes.use(engineOnlyApi(here));
  routes.use((request, response) => void response.json({ through: `${request.method} ${request.path}` }));
  app.use('/api', routes);
  return app;
}

describe('what stands in front of the API', () => {
  const body = async (response: Response): Promise<unknown> => response.json();

  it('says of a site as it was that everything is launched as before, and lets everything through', async () => {
    await served(api(readEngineOnly({})), async (url) => {
      const said = await fetch(`${url}/api/ghost-engine/launches`);
      expect(said.status).toBe(200);
      expect(await body(said)).toEqual({ engineOnly: false, kept: [] });
      for (const [method, path] of [['POST', '/uploads/image'], ['POST', '/uploads/metadata'], ['GET', '/ghost-markets/v33/status'], ['GET', `/tokens/${A}`], ['POST', `/tokens/${A}/refresh`], ['GET', '/tokens'], ['GET', '/stats']] as const) {
        expect(await body(await fetch(`${url}/api${path}`, { method })), path).toEqual({ through: `${method} ${path}` });
      }
    });
  });

  it('says which tokens are kept where the engine is the one way to launch, and lets a page keep that answer for half a minute', async () => {
    await served(api({ engineOnly: true, kept: [PRV, B] }), async (url) => {
      const said = await fetch(`${url}/api/ghost-engine/launches`);
      expect(said.status).toBe(200);
      expect(said.headers.get('cache-control')).toBe('public, max-age=30');
      expect(await body(said)).toEqual({ engineOnly: true, kept: [PRV, B] });
    });
  });

  it('closes the two requests a launch on a Meteora curve made, each with 410 and in words, and lets through what the pages of the native markets read', async () => {
    await served(api({ engineOnly: true, kept: [PRV] }), async (url) => {
      for (const path of ['/uploads/image', '/uploads/metadata']) {
        const got = await fetch(`${url}/api${path}`, { method: 'POST', headers: { 'content-type': 'application/octet-stream' }, body: new Uint8Array(64) });
        expect(got.status, path).toBe(410);
        expect(got.headers.get('cache-control'), path).toBe('no-store');
        expect(await body(got), path).toEqual({ error: { code: 'LAUNCHES_MOVED', message: 'Tokens are launched on the GHOST engine now. This way of launching is closed.' } });
      }
      // What a native market's own page and the wallet page read of the native program is not closed: a holder's way
      // to sell, and a creator's to claim, go through pages that ask it. (That route only reads, and refuses the rest itself.)
      for (const [method, path] of [['GET', '/ghost-markets/status'], ['GET', '/ghost-markets/v33/status'], ['POST', '/ghost-markets/v41/launch'], ['GET', '/ghost-markets/a/b/c']] as const) {
        const got = await fetch(`${url}/api${path}`, { method });
        expect(got.status, path).toBe(200);
        expect(await body(got), path).toEqual({ through: `${method} ${path}` });
      }
    });
  });

  it('answers for one token only where it is kept: its facts, and the wish that it be read again', async () => {
    await served(api({ engineOnly: true, kept: [PRV, B] }), async (url) => {
      for (const mint of [PRV, B]) {
        expect(await body(await fetch(`${url}/api/tokens/${mint}`))).toEqual({ through: `GET /tokens/${mint}` });
        expect(await body(await fetch(`${url}/api/tokens/${mint}/refresh`, { method: 'POST' }))).toEqual({ through: `POST /tokens/${mint}/refresh` });
      }
      for (const mint of [A, C, 'not-an-address', '%20']) {
        for (const [method, path] of [['GET', `/tokens/${mint}`], ['POST', `/tokens/${mint}/refresh`], ['GET', `/tokens/${mint}/refresh`], ['DELETE', `/tokens/${mint}`]] as const) {
          const got = await fetch(`${url}/api${path}`, { method });
          expect(got.status, `${method} ${path}`).toBe(404);
          expect(await body(got), `${method} ${path}`).toEqual({ error: { code: 'NOT_LISTED', message: 'This token is not listed here.' } });
        }
      }
    });
  });

  it('lets through everything else: the list, the totals, the fee modules, the engine\'s own routes', async () => {
    await served(api({ engineOnly: true, kept: [PRV] }), async (url) => {
      for (const [method, path] of [['GET', '/tokens'], ['GET', '/stats'], ['GET', '/status'], ['POST', '/modules/check'], ['POST', '/modules/prepare'], ['GET', '/modules'], ['GET', '/ghost-engine/markets'], ['GET', '/ghost-engine/config'], ['GET', '/uploads/image'], ['GET', '/metadata/x.json'], ['POST', '/desk/quote']] as const) {
        expect(await body(await fetch(`${url}/api${path}`, { method })), path).toEqual({ through: `${method} ${path}` });
      }
      expect(await body(await fetch(`${url}/api/tokens?mints=${A},${PRV}`))).toEqual({ through: 'GET /tokens' });
    });
  });
});

/** A build of the site in a folder: the pages that matter here, each saying which it is. */
function build(pages: Readonly<Record<string, string>>): string {
  const root = folder();
  mkdirSync(join(root, 'assets'));
  for (const [name, text] of Object.entries(pages)) writeFileSync(join(root, name), text);
  return root;
}
const OLD = { 'index.html': 'THE LIST OF EVERY TOKEN', 'create.html': 'THE METEORA FORM', 'wallet.html': 'THE WALLET', 'native-launch.html': 'NATIVE LAUNCH', 'native-markets.html': 'NATIVE MARKETS', 'native-token.html': 'NATIVE TOKEN', 'native-fees.html': 'NATIVE FEES', 'ghost-markets.html': 'GHOST PROGRAM', 'ghost-engine.html': 'THE ENGINE' };
const NEW = { 'ghost-home.html': `THE ENGINE'S MARKETS <footer class="site-footer" ${BUILD_MARK}>`, 'ghost-launch.html': 'THE ENGINE\'S FORM' };

/** The pages as the server serves them: what stands in front, and behind it the files of the build. */
function site(here: ReturnType<typeof readEngineOnly>, root: string, log: (line: string) => void = () => undefined): express.Express {
  const app = express();
  app.use(engineOnlyPages(here, root, log));
  app.use(express.static(root, { extensions: ['html'], index: 'index.html' }));
  app.use((_request, response) => void response.status(404).type('text/plain').send('Not found'));
  return app;
}

describe('what stands in front of the pages', () => {
  const page = async (url: string, path: string): Promise<{ status: number; text: string; to: string | null }> => {
    const got = await fetch(`${url}${path}`, { redirect: 'manual' });
    return { status: got.status, text: await got.text(), to: got.headers.get('location') };
  };

  it('is nothing where the switch is off: every page is the page it was', async () => {
    const said: string[] = [];
    await served(site(readEngineOnly({}), build({ ...OLD, ...NEW }), (line) => said.push(line)), async (url) => {
      expect((await page(url, '/')).text).toBe('THE LIST OF EVERY TOKEN');
      expect((await page(url, '/create')).text).toBe('THE METEORA FORM');
      expect((await page(url, '/native-launch')).text).toBe('NATIVE LAUNCH');
      expect((await page(url, '/ghost-markets')).text).toBe('GHOST PROGRAM');
      // The engine's two pages are pages of the build like any other, at their own addresses.
      expect((await page(url, '/ghost-home')).text).toContain('THE ENGINE\'S MARKETS');
      expect((await page(url, '/ghost-launch')).text).toBe('THE ENGINE\'S FORM');
    });
    expect(said).toEqual([]);
  });

  it('makes the front page the engine\'s markets and /create the engine\'s launch form, under every address the two have', async () => {
    const said: string[] = [];
    await served(site({ engineOnly: true, kept: [PRV] }, build({ ...OLD, ...NEW }), (line) => said.push(line)), async (url) => {
      for (const path of ['/', '/index', '/index.html', '/?sort=new', '/index.html?x=1']) {
        const got = await page(url, path);
        expect(got.status, path).toBe(200);
        expect(got.text, path).toContain('THE ENGINE\'S MARKETS');
      }
      for (const path of ['/create', '/create.html', '/create?fee=300', '/create/']) {
        const got = await page(url, path);
        expect(got.status, path).toBe(200);
        expect(got.text, path).toBe('THE ENGINE\'S FORM');
      }
      const head = await fetch(`${url}/create`, { method: 'HEAD' });
      expect(head.status).toBe(200);
      expect(head.headers.get('cache-control')).toBe('public, max-age=300');
    });
    // A build that carries the mark was made for the setting: nothing is said.
    expect(said).toEqual([]);
  });

  it('leads from every closed page to the front page, and serves every other page as it was, a native market\'s own page and the page of its fees among them', async () => {
    await served(site({ engineOnly: true, kept: [PRV] }, build({ ...OLD, ...NEW })), async (url) => {
      // Closed: the form that launched a native market, and the list of the native markets.
      expect(CLOSED_PAGES).toEqual(['/native-launch', '/native-markets']);
      for (const closed of CLOSED_PAGES) {
        for (const path of [closed, `${closed}.html`, `${closed}?mint=${A}`]) {
          const got = await page(url, path);
          expect(got.status, path).toBe(302);
          expect(got.to, path).toBe('/');
          expect(got.text, path).not.toContain('NATIVE');
        }
      }
      // Left, on purpose: where a token of a native market is sold, where its fees are claimed, and the state of its program.
      expect(NATIVE_PAGES_LEFT).toEqual(['/native-token', '/native-fees', '/ghost-markets']);
      for (const [left, text] of [['/native-token', 'NATIVE TOKEN'], ['/native-fees', 'NATIVE FEES'], ['/ghost-markets', 'GHOST PROGRAM']] as const) {
        for (const path of [left, `${left}.html`, `${left}?market=${A}`]) {
          const got = await page(url, path);
          expect(got.status, path).toBe(200);
          expect(got.text, path).toBe(text);
        }
      }
      expect(NATIVE_PAGES_LEFT.filter((left) => CLOSED_PAGES.includes(left))).toEqual([]);
      expect((await page(url, '/wallet')).text).toBe('THE WALLET');
      expect((await page(url, '/ghost-engine')).text).toBe('THE ENGINE');
      expect((await page(url, '/ghost-engine?mint=x')).text).toBe('THE ENGINE');
      expect((await page(url, '/no-such-page')).status).toBe(404);
      // Nothing is sent somewhere else for an address that only looks like a closed one.
      expect((await page(url, '/native-launchx')).status).toBe(404);
    });
  });

  it('does not paper over a build that has no such pages with the pages it has, and says what is missing', async () => {
    const said: string[] = [];
    await served(site({ engineOnly: true, kept: [PRV] }, build(OLD), (line) => said.push(line)), async (url) => {
      for (const path of ['/', '/index.html', '/create']) {
        const got = await page(url, path);
        expect(got.status, path).toBe(503);
        expect(got.text, path).toBe('This site was built without that page. It has to be built again.');
      }
      expect((await page(url, '/wallet')).text).toBe('THE WALLET');
    });
    expect(said).toHaveLength(1);
    expect(said[0]).toContain('has no pages ghost-home.html and ghost-launch.html');
  });

  it('says so where the site was built without the setting: its foot still names what is closed', async () => {
    const said: string[] = [];
    const root = build({ ...OLD, ...NEW, 'ghost-home.html': 'THE ENGINE\'S MARKETS <footer class="site-footer">' });
    expect(builtFor(root)).toEqual({ pages: true, marked: false });
    await served(site({ engineOnly: true, kept: [PRV] }, root, (line) => said.push(line)), async (url) => {
      expect((await page(url, '/')).text).toContain('THE ENGINE\'S MARKETS');
    });
    expect(said).toHaveLength(1);
    expect(said[0]).toContain('the site was built without it');
    expect(builtFor(build({ ...OLD, ...NEW }))).toEqual({ pages: true, marked: true });
    expect(builtFor(build(OLD))).toEqual({ pages: false, marked: false });
    expect(builtFor(join(root, 'no-such-folder'))).toEqual({ pages: false, marked: false });
  });
});

describe('the foot of every page, in a build for the engine alone', () => {
  const footer = read('../web/partials/footer.html');
  const made = engineFooter(footer);

  it('is the site\'s own foot with three things changed: the mark, the facts about launching, and the links to the native markets', () => {
    expect(ENGINE_BUILD_MARK).toBe(BUILD_MARK);
    expect(made).toContain(`<footer class="site-footer" ${BUILD_MARK}>`);
    expect(made.match(/<footer/g)).toHaveLength(1);
    const facts = /<ul class="footer-facts">(.*?)<\/ul>/s.exec(made)?.[1] ?? '';
    expect([...facts.matchAll(/<li>(.*?)<\/li>/g)].map((match) => match[1])).toEqual(ENGINE_FACTS);
    for (const gone of ['Meteora bonding curves', 'Meteora curve fees', 'GHOST native', 'data-split', '/ghost-markets', '/native-markets', '/native-fees']) expect(made, gone).not.toContain(gone);
    expect(made.match(/<a href="\/ghost-engine">GHOST engine<\/a>/g)).toHaveLength(1);
    // Everything else is the site's, to the letter: taking the three changes back gives the site's foot.
    const back = made
      .replace(` ${BUILD_MARK}`, '')
      .replace(/<ul class="footer-facts">.*?<\/ul>/s, /<ul class="footer-facts">.*?<\/ul>/s.exec(footer)?.[0] ?? '')
      .replace('<a href="/ghost-engine">GHOST engine</a>', '<a href="/ghost-markets">GHOST program</a><a href="/native-markets">Native markets</a><a href="/native-fees">Native fees</a>');
    expect(back).toBe(footer);
  });

  it('keeps the release stamp and the way back to the notice, which the site\'s own tests hold its foot to', () => {
    expect(made).toContain(`Release ${RELEASE}<`);
    expect(made.match(/Release v\d+/g)).toHaveLength(1);
    expect(made.match(/data-quantum-open/g)).toHaveLength(1);
    expect(made).toContain('Independent software. Not affiliated with or endorsed by Helius, Meteora, the Solana Foundation');
  });

  it('says of the engine what the launch profile says: its three fees, and who gets them', () => {
    expect(FEE_TIERS_BPS).toEqual([200, 300, 400]);
    expect(CREATOR_SHARE).toEqual([3n, 10n]);
    expect(ENGINE_FACTS).toContain('Fees fixed at 2%, 3% or 4%');
    expect(ENGINE_FACTS).toContain('Engine fees: Creator 30% / Platform 70%');
    expect(ENGINE_FACTS).toContain('GHOST engine markets');
    // No fact of the foot claims more than the site's own words for privacy allow.
    for (const fact of ENGINE_FACTS) expect(fact).not.toMatch(/anonym|untrace|mixer|invisible|private/i);
  });

  it('is not made from a foot that is not written as the build knows it: the build fails and says why', () => {
    const no = (text: string, words: string): void => expect(() => engineFooter(text), words).toThrow(words);
    no(made, 'it does not open once as the site\'s foot opens');
    no(footer.replace('<a href="/native-fees">Native fees</a>', ''), 'it does not hold once the link <a href="/native-fees">Native fees</a>');
    no(footer.replace('<a href="/ghost-markets">GHOST program</a>', '<a href="/ghost-markets">GHOST</a>'), 'it does not hold once the link <a href="/ghost-markets">GHOST program</a>');
    no(footer.replace('class="footer-facts"', 'class="facts"'), 'it does not hold one list of facts');
    no(footer + footer, 'it does not open once');
    no('', 'it does not open once');
    no(footer.replace('</footer>', '<a href="/ghost-engine">GHOST engine</a></footer>'), 'it is the engine\'s foot already');
  });

  it('is put in by the build where the setting is set for the build, and nowhere else', () => {
    const config = read('../web/vite.config.ts');
    expect(config).toContain("import { engineFooter } from './src/ghost-engine-footer.js';");
    expect(config).toContain("if (process.env['GHOST_ENGINE_ONLY'] === 'YES') html = html.replace('<!--#footer-->', () => engineFooter(readFileSync(resolve(root, 'partials', 'footer.html'), 'utf8')));");
    expect(config.match(/engineFooter\(/g)).toHaveLength(1);
  });
});

describe('the engine\'s two pages and the page of a market', () => {
  const config = read('../web/vite.config.ts');
  const home = read('../web/ghost-home.html');
  const launch = read('../web/ghost-launch.html');
  const engine = read('../web/ghost-engine.html');

  it('are pages of the build, each with a script that runs the site\'s shell', () => {
    for (const [name, script, key] of [['ghost-home', 'pages/ghost-home.ts', 'market'], ['ghost-launch', 'pages/ghost-launch.ts', 'create']] as const) {
      expect(config, name).toContain(`resolve(root, '${name}.html')`);
      const html = read(`../web/${name}.html`);
      expect(html, name).toContain(`<script type="module" src="/src/${script}"></script>`);
      expect(html, name).toContain(`<body data-page="${key}">`);
      expect(read(`../web/src/${script}`), name).toContain(`initShell('${key}');`);
      // No script of the engine's pages asks the browser for a transition between pages, or waits on one: what a
      // browser says of a dissolve it gave up is the site's style sheet's doing, and the browser's.
      expect(read(`../web/src/${script}`), name).not.toMatch(/viewTransition|startViewTransition|pagereveal|pageswap/);
      for (const part of ['<!--#head-->', '<!--#header-->', '<!--#footer-->']) expect(html.split(part), `${name} ${part}`).toHaveLength(2);
    }
    for (const file of ['pages/ghost-engine.ts', 'pages/ghost-engine-markets.ts', 'ghost-engine.ts', 'ghost-engine-markets.ts', 'ghost-engine-only.ts', 'ghost-engine-wallet.ts']) {
      expect(read(`../web/src/${file}`), file).not.toMatch(/viewTransition|startViewTransition|pagereveal|pageswap/);
    }
  });

  it('say of the engine\'s stage what one file says, each once: the words are written in one place', () => {
    // What a page is built with is the one thing that needs no question. Where the engine stands on the ledger is
    // written over it by the page, from what this site reads (`ghost-engine-standing.test.ts`).
    const stage = read('../web/partials/enginestage.html');
    expect(stage.trim()).toBe('<p class="engine-stage" id="engine-stage" data-standing="unasked">The GHOST engine has not been audited.</p>');
    for (const [name, html] of [['home', home], ['launch', launch], ['engine', engine]] as const) {
      expect(html.split('<!--#enginestage-->'), name).toHaveLength(2);
      expect(html, name).not.toContain('has not been audited');
    }
    // The build puts a partial in by its name, which is letters and nothing else.
    expect(config).toContain("html.replace(/<!--#([a-z]+)-->/g");
  });

  it('close what the server closes: every closed page is a page of the build, and the two addresses that change hands are too; and the wallet page still leads to the pages that are left', () => {
    const pages = new Set([...config.matchAll(/resolve\(root, '([a-z0-9-]+)\.html'\)/g)].map((match) => `/${match[1]}`));
    for (const closed of CLOSED_PAGES) expect(pages.has(closed), closed).toBe(true);
    for (const left of NATIVE_PAGES_LEFT) expect(pages.has(left), left).toBe(true);
    // The foot of a build for the engine alone no longer leads to the native markets. Whoever holds a token of
    // one, or has fees there, still gets to its page from the wallet page: the site's own lines, read here.
    expect(read('../web/wallet.html')).toContain('href="/native-fees"');
    expect(read('../web/src/pages/wallet.ts')).toContain('href="/native-token?market=');
    for (const page of ['/index', '/create', '/ghost-home', '/ghost-launch', '/ghost-engine', '/token']) expect(pages.has(page), page).toBe(true);
  });

  it('lead where the site has pages: the front page to the launch form and to a market, the form to the market it opened', () => {
    expect(home).toContain('<a class="btn" id="home-launch" href="/create">Launch a token</a>');
    expect(launch).toContain('<a class="btn secondary" id="engine-launch-open" href="/ghost-engine">Open its market</a>');
    expect(marketPage(A)).toBe(`/ghost-engine?mint=${A}`);
    expect(marketPage('a b&c')).toBe('/ghost-engine?mint=a%20b%26c');
    expect(tokenPage(PRV)).toBe(`/token?mint=${PRV}`);
    // The page of a market shows the market its address names.
    expect(read('../web/src/pages/ghost-engine.ts')).toContain("new URLSearchParams(location.search).get('mint')");
  });

  it('say on the launch form what every launch has in common, with the figures of the engine\'s own page', () => {
    const profile = /<dl class="engine-facts"><div><dt>Supply<\/dt>.*?<\/dl>/s.exec(engine)?.[0] ?? '';
    for (const figure of ['1,000,000,000 tokens', '30 SOL for the whole supply', '420 SOL for the whole supply', '2%, 3% or 4%', 'Three tenths the creator', 'Nobody can take it out.']) expect(profile, figure).toContain(figure);
    // The launch page says the same in a summary of its own, beside its form: every figure of the profile stands in it.
    const rules = (/<dl class="pad-terms" id="launch-rules">.*?<\/dl>/s.exec(launch)?.[0] ?? '').replace(/<[^>]+>/g, ' ').replace(/\s+/g, ' ');
    for (const figure of ['1,000,000,000 tokens, all of them on the curve', '30 SOL for the whole supply', '420 SOL for the whole supply', `${CREATOR_SHARE[0]} of ${CREATOR_SHARE[1]} parts of the fee`, 'A pool Nobody can take it out.', '0.015 SOL']) expect(rules, figure).toContain(figure);
    // Its form has the engine page's fields under the same names, each with the room the market's account has for it.
    const there = /<form id="engine-launch-form".*?<\/form>/s.exec(engine)?.[0] ?? '';
    const here = /<form id="engine-launch-form".*?<\/form>/s.exec(launch)?.[0] ?? '';
    for (const field of ['<input id="engine-launch-name" name="name" maxlength="32" placeholder="Up to 32 characters">', '<input id="engine-launch-symbol" name="symbol" maxlength="10" placeholder="Capitals and digits, up to 10" spellcheck="false">', '<input id="engine-launch-link" name="link" maxlength="200" inputmode="url" placeholder="Where the token is described" spellcheck="false">']) {
      expect(there, field).toContain(field);
      expect(here, field).toContain(field);
    }
    // The fee: the three a market can have and no other, the middle one chosen, as on the engine's page.
    expect([...there.matchAll(/<option value="(\d+)"( selected)?>/g)].map((option) => [Number(option[1]), option[2] !== undefined])).toEqual(FEE_TIERS_BPS.map((tier) => [tier, tier === 300]));
    expect(here).toContain('<div class="pad-fees" id="engine-launch-fee" role="radiogroup" aria-label="Fee of the market, for good">');
    expect([...here.matchAll(/<label data-bps="(\d+)"><input type="radio" name="bps" value="(\d+)"( checked)?>/g)].map((key) => [Number(key[1]), Number(key[2]), key[3] !== undefined])).toEqual(FEE_TIERS_BPS.map((tier) => [tier, tier, tier === 300]));
    expect(here).not.toContain('<select');
    // The button stands in the summary and is the form's own: it submits that form and no other.
    expect(launch.split('<button class="btn" id="engine-launch" type="submit" form="engine-launch-form">Launch</button>')).toHaveLength(2);
    expect(here).not.toContain('<button');
    // The four steps of a launch are on the page from the start, in order, none of them begun.
    expect([...launch.matchAll(/<li id="engine-step-(\w+)" data-state="(\w+)">/g)].map((step) => [step[1], step[2]])).toEqual([['token', 'waiting'], ['market', 'waiting'], ['address', 'waiting'], ['opening', 'waiting']]);
    expect(launch).toContain('<ol class="engine-steps" id="engine-launch-steps" aria-label="What a launch is, in order">');
    expect(launch).toContain('Confidential, not anonymous.');
    expect(home).toContain('<li>Confidential, not anonymous</li>');
    for (const page of [home, launch]) {
      expect(page).toMatch(/Not audited\./);
      expect(page.replace(/Confidential, not anonymous/g, '')).not.toMatch(/anonymous|untraceable|mixer|invisible/i);
    }
  });
});

describe('what the front page asks this site, and takes from its answers', () => {
  const answering = (status: number, body: unknown): typeof fetch => (async () => new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json' } })) as typeof fetch;

  it('reads how tokens are launched here, and takes nothing for an answer that is not one', () => {
    expect(readLaunches({ engineOnly: true, kept: [PRV, A] })).toEqual({ engineOnly: true, kept: [PRV, A] });
    expect(readLaunches({ engineOnly: false, kept: [] })).toEqual({ engineOnly: false, kept: [] });
    for (const bad of [null, undefined, 'yes', 1, [], {}, { engineOnly: 'true', kept: [] }, { engineOnly: true }, { engineOnly: true, kept: 'x' }, { engineOnly: true, kept: [1] }, { engineOnly: true, kept: ['<b>'] }, { engineOnly: true, kept: [PRV, PRV] }, { engineOnly: false, kept: [PRV] }, { engineOnly: true, kept: Array.from({ length: 21 }, () => PRV) }]) {
      expect(readLaunches(bad), JSON.stringify(bad)).toBeNull();
    }
  });

  it('asks the site at its own address, and says that it did not answer where it did not', async () => {
    const asked: string[] = [];
    const send = (async (input: Parameters<typeof fetch>[0]) => {
      asked.push(String(input));
      return new Response(JSON.stringify({ engineOnly: true, kept: [PRV] }), { status: 200 });
    }) as typeof fetch;
    expect(await askLaunches(send)).toEqual({ engineOnly: true, kept: [PRV] });
    expect(asked).toEqual(['/api/ghost-engine/launches']);
    await expect(askLaunches(answering(200, { kept: [] }))).rejects.toBeInstanceOf(EngineUnavailable);
    await expect(askLaunches(answering(503, { error: { code: 'NOT_CONFIGURED', message: 'x' } }))).rejects.toMatchObject({ code: 'NOT_CONFIGURED' });
    await expect(askLaunches((async () => {
      throw new Error('offline');
    }) as typeof fetch)).rejects.toMatchObject({ code: 'NO_ANSWER' });
  });

  it('takes from the site\'s list the kept tokens, each once and in the order they are kept in, and what a creator typed as text', () => {
    const row = (mint: string, more: Record<string, unknown> = {}): Record<string, unknown> => ({ mint, symbol: 'PRV', name: 'Privacy', stage: 'graduated', price: '0.000012345', pair: { id: 'SOL', symbol: 'SOL', mint: C, decimals: 9 }, ...more });
    const got = readKept({ tokens: [row(B, { symbol: 'B' }), row(A, { symbol: 'NOT ASKED FOR' }), row(PRV), row(PRV, { symbol: 'TWICE' })] }, [PRV, B]);
    expect(got.map((token) => [token.mint, token.symbol])).toEqual([[PRV, 'PRV'], [B, 'B']]);
    expect(got[0]).toEqual({ mint: PRV, symbol: 'PRV', name: 'Privacy', stage: 'graduated', price: '0.000012345', pair: 'SOL' });
    // A row that is not written as a token is left out; a price that is no number is not shown.
    expect(readKept({ tokens: [row(PRV, { stage: 'rugged' }), row(B, { symbol: '' }), null, 'x', row(A, { name: 7 })] }, [PRV, B, A])).toEqual([]);
    expect(readKept({ tokens: [row(PRV, { price: '1e-7' })] }, [PRV])[0]).toMatchObject({ price: '', pair: '' });
    expect(readKept({ tokens: [row(PRV, { pair: { symbol: '<img>' } })] }, [PRV])[0]).toMatchObject({ price: '', pair: '' });
    // What cannot be seen is marked, as in the list of the engine's markets.
    const turned = String.fromCharCode(0x202e);
    const marked = readKept({ tokens: [row(PRV, { name: `Priv${turned}acy` })] }, [PRV])[0];
    expect(marked?.name).not.toContain(turned);
    expect(marked?.name.length).toBe(`Priv${turned}acy`.length);
    for (const bad of [null, {}, { tokens: 'x' }, []]) expect(readKept(bad, [PRV])).toEqual([]);
  });

  it('asks for the kept tokens by their mints, and for nothing where none is kept', async () => {
    const asked: string[] = [];
    const send = (async (input: Parameters<typeof fetch>[0]) => {
      asked.push(String(input));
      return new Response(JSON.stringify({ tokens: [] }), { status: 200 });
    }) as typeof fetch;
    expect(await askKept([], send)).toEqual([]);
    expect(asked).toEqual([]);
    expect(await askKept([PRV, B], send)).toEqual([]);
    expect(asked).toEqual([`/api/tokens?mints=${PRV},${B}`]);
    await expect(askKept([PRV], answering(429, { error: { code: 'RATE_LIMITED', message: 'slow down' } }))).rejects.toMatchObject({ code: 'RATE_LIMITED' });
  });

  it('says where a kept token stands and how many were read, in words', () => {
    expect(stageWords('curve')).toBe('On its Meteora curve');
    expect(stageWords('migrating')).toBe('Moving from its curve to a Meteora pool');
    expect(stageWords('graduated')).toBe('In a Meteora pool: its curve is complete');
    expect(keptCountWords(0, 0)).toBe('None.');
    expect(keptCountWords(1, 1)).toBe('One token.');
    expect(keptCountWords(3, 3)).toBe('3 tokens.');
    expect(keptCountWords(0, 1)).toBe('This site keeps one token and has not read it yet.');
    expect(keptCountWords(0, 2)).toBe('This site keeps 2 tokens and has not read them yet.');
    expect(keptCountWords(1, 3)).toBe('1 of 3 tokens: the others have not been read yet.');
  });
});

describe('the page of a token that is no longer shown', () => {
  const answering = (status: number, body: unknown): typeof fetch => (async () => new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json' } })) as typeof fetch;

  it('learns from this site whether the engine is its one way to launch, and takes silence for no', async () => {
    expect(await engineOnlyHere(answering(200, { engineOnly: true, kept: [PRV] }))).toBe(true);
    expect(await engineOnlyHere(answering(200, { engineOnly: false, kept: [] }))).toBe(false);
    expect(await engineOnlyHere(answering(404, { error: { code: 'NOT_FOUND', message: 'No such endpoint.' } }))).toBe(false);
    expect(await engineOnlyHere(answering(200, 'yes'))).toBe(false);
    expect(await engineOnlyHere((async () => {
      throw new Error('offline');
    }) as typeof fetch)).toBe(false);
  });

  it('does not say of such a token that it was never launched here: the token\'s page has words of its own for it, before the words it had', () => {
    const page = read('../web/src/pages/token.ts');
    expect(page).toContain("import { engineOnlyHere } from '../ghost-engine-only.js';");
    const own = "    if (await engineOnlyHere()) return notFound('This site shows no page for this token. If it was launched here before, it was not deleted: it is on the ledger and trades where it traded. This site no longer lists it.');";
    const had = "    notFound('No token with that address was launched on this platform.');";
    expect(page.split(own)).toHaveLength(2);
    expect(page.split(had)).toHaveLength(2);
    expect(page.indexOf(own)).toBeLessThan(page.indexOf(had));
    expect(page.indexOf(own)).toBeGreaterThan(page.indexOf('  if (!detail) {'));
  });
});
