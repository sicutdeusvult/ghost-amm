/**
 * This site with one way to launch a token: the GHOST engine.
 *
 * One setting, `GHOST_ENGINE_ONLY=YES`, closes the two ways that were here
 * before it and leaves the engine's. With it:
 *
 *   - the front page is the engine's markets, and `/create` is the engine's
 *     launch form. The page that launched on a Meteora curve, the page that
 *     launched a native market and the list of the native markets are no
 *     longer served;
 *   - the two requests the Meteora form made of this server to launch (an
 *     image, a token's metadata) are answered with 410;
 *   - of the tokens launched here on Meteora curves, only the kept ones are
 *     shown: the platform's own token, unless `GHOST_ENGINE_KEPT_TOKENS`
 *     names others. Every other one is in no list, has no page, is not
 *     named in a wallet or on the Rings page, and is not shown to its
 *     creator. The tokens of the native markets are in no list either.
 *
 * It changes what this site shows and offers. It does not change what this
 * server keeps doing for tokens that were launched here: they stay in the
 * database, their prices are still read, the files their metadata points to
 * are still served, and the keeper of the fee modules still claims and pays
 * what their settings say. For a token with fee modules only this server
 * can claim the creator's fees, so a setting that stopped the keeper would
 * stop other people's money. Whether to stop any of that is another
 * decision, and not one this setting takes.
 *
 * Without the setting nothing here does anything, but for one answer:
 * `/api/ghost-engine/launches` says which of the two this site is, to
 * whoever asks.
 *
 * What it does not do. It closes no pool: a token launched on a Meteora
 * curve trades on Meteora as before. A creator who holds the creator role
 * of such a token themselves can still claim there what is theirs; this
 * site no longer shows the way. It does not close the page of a native
 * market (`/native-token`), the page of its fees (`/native-fees`), the
 * page that shows the native program's state (`/ghost-markets`) or the
 * read-only route they ask (`/api/ghost-markets`). Those pages are how
 * this site lets a holder sell a token of a native market and a creator
 * claim its fees, and a Meteora pool has other doors where a native market
 * may have none: closing them could leave somebody with no way to what is
 * theirs. The foot of a build for the engine alone no longer leads to
 * them; the wallet page still does. And it does not make the engine live:
 * whether a launch can be sent depends on the engine's service being
 * connected, as it did before.
 */
import { existsSync, readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { isAddress } from '@solana/kit';
import express, { type NextFunction, type Request, type Response } from 'express';
import type { TokenSort } from '../../shared/src/api.js';
import { unitsOf, volumeFromFees, volumeFromFeesNumber } from '../../shared/src/volume.js';
import type { Store, TokenPage, TokenRow } from './db.js';
import { EnvError } from './env.js';
import { sendError } from './http.js';

/** The platform's own token. It stays shown where nothing else names what stays. */
export const PLATFORM_TOKEN = 'GKg5RfhuCVprXSyESwpNznuzrWD5mCmjeg1eb1LejyZP';
/** How many tokens of an earlier time can be kept. A list longer than this is a listing, not a few kept tokens. */
export const MOST_KEPT = 20;
/** What a build made for this setting carries in the foot of every page (`web/src/ghost-engine-footer.ts` puts it there). */
export const BUILD_MARK = 'data-launches="ghost-engine"';

/**
 * The pages that are no longer served, as the server's addresses for them (each also with `.html`): the form that
 * launched a native market, and the list of the native markets. (The form that launched on a Meteora curve and the
 * list of every token are closed too: their addresses, `/create` and `/`, are the engine's now.)
 */
export const CLOSED_PAGES: readonly string[] = ['/native-launch', '/native-markets'];
/**
 * The pages of the native markets that are served as they were, on purpose: a market's own page, where its token
 * is sold; the page of its fees, where they are claimed; and the page that shows the native program's state.
 */
export const NATIVE_PAGES_LEFT: readonly string[] = ['/native-token', '/native-fees', '/ghost-markets'];

export interface EngineOnly {
  /** True where the GHOST engine is the one way to launch a token on this site. */
  readonly engineOnly: boolean;
  /** The tokens of an earlier time that stay shown. Empty where the setting is off: everything is shown then. */
  readonly kept: readonly string[];
}

const set = (env: Readonly<Record<string, string | undefined>>, key: string): string | undefined => {
  const raw = env[key]?.trim();
  return raw === undefined || raw === '' ? undefined : raw;
};

/**
 * Reads the two settings. `GHOST_ENGINE_ONLY` is exactly YES or NO, as this
 * server's other switches are. `GHOST_ENGINE_KEPT_TOKENS` is token
 * addresses separated by commas; it means nothing without the first, and is
 * refused there, so that nobody believes a list is in force that is not.
 */
export function readEngineOnly(env: Readonly<Record<string, string | undefined>>): EngineOnly {
  const raw = set(env, 'GHOST_ENGINE_ONLY');
  if (raw !== undefined && raw !== 'YES' && raw !== 'NO') throw new EnvError('GHOST_ENGINE_ONLY must be exactly YES or NO.');
  const list = set(env, 'GHOST_ENGINE_KEPT_TOKENS');
  if (raw !== 'YES') {
    if (list !== undefined) throw new EnvError('GHOST_ENGINE_KEPT_TOKENS says which earlier tokens stay shown when GHOST_ENGINE_ONLY=YES. Without that it does nothing: set both, or neither.');
    return { engineOnly: false, kept: [] };
  }
  if (list === undefined) return { engineOnly: true, kept: [PLATFORM_TOKEN] };
  const kept = list.split(',').map((mint) => mint.trim());
  if (kept.some((mint) => !isAddress(mint))) throw new EnvError('GHOST_ENGINE_KEPT_TOKENS must be token addresses, separated by commas.');
  if (new Set(kept).size !== kept.length) throw new EnvError('GHOST_ENGINE_KEPT_TOKENS names a token twice.');
  if (kept.length > MOST_KEPT) throw new EnvError(`GHOST_ENGINE_KEPT_TOKENS names ${kept.length} tokens. At most ${MOST_KEPT} are kept.`);
  return { engineOnly: true, kept };
}

/** What the server says of the setting when it starts, in one line. Nothing where the setting is off. */
export function engineOnlyWords(here: EngineOnly): string | undefined {
  if (!here.engineOnly) return undefined;
  return `launches: the GHOST engine only (GHOST_ENGINE_ONLY=YES). The Meteora launch form, the native launch form and the list of native markets are closed; the page of a native market and the page of its fees are still served. Of the tokens launched here before, ${here.kept.length === 1 ? 'one is' : `${here.kept.length} are`} still shown: ${here.kept.join(', ')}. Every other one stays in the database and is shown nowhere; its prices are still read, and fee modules still pay. GHOST_ENGINE_ONLY=NO opens all of it again.`;
}

const newest = (a: TokenRow, b: TokenRow): number => b.created_at - a.created_at;
/** What a token has traded since launch, in SOL terms. A rate of nothing sorts last, as it does in the database. */
const lifetime = (row: TokenRow): number => (row.fee_bps > 0 ? (row.fee_sol * 10_000) / row.fee_bps : Number.NEGATIVE_INFINITY);
const by = (...orders: ReadonlyArray<(a: TokenRow, b: TokenRow) => number>) => (a: TokenRow, b: TokenRow): number => {
  for (const order of orders) {
    const d = order(a, b);
    if (d < 0 || d > 0) return d;
  }
  return 0;
};
/** The orders of the market's list, as the database has them (`ORDER_BY` in `db.ts`). */
const ORDER: Record<TokenSort, (a: TokenRow, b: TokenRow) => number> = {
  hot: by((a, b) => b.volume_sol - a.volume_sol, (a, b) => lifetime(b) - lifetime(a), newest),
  new: newest,
  cap: by((a, b) => b.cap_sol - a.cap_sol, newest),
  volume: by((a, b) => lifetime(b) - lifetime(a), newest),
  graduation: by((a, b) => b.progress - a.progress, newest),
};

/** One page of the kept tokens, by the database's own rules for a page: its search, its pair, its order, its sizes. */
export function pageOfKept(rows: readonly TokenRow[], input: { page: number; size: number; sort: TokenSort; query?: string; pair?: string }): TokenPage {
  const query = (input.query ?? '').trim().slice(0, 64).toLowerCase();
  const matching = rows
    .filter((row) => !input.pair || row.pair === input.pair)
    .filter((row) => query === '' || row.symbol.toLowerCase().includes(query) || row.name.toLowerCase().includes(query) || row.mint.toLowerCase().startsWith(query))
    .sort(ORDER[input.sort]);
  const size = Math.max(1, Math.min(48, Math.floor(input.size)));
  const page = Math.max(1, Math.floor(input.page));
  return { rows: matching.slice((page - 1) * size, page * size), total: matching.length };
}

/** The totals of the kept tokens, by the database's own arithmetic (`totals` in `db.ts`). */
export function totalsOfKept(rows: readonly TokenRow[]): ReturnType<Store['totals']> {
  const lamports = (sol: number): bigint => (Number.isFinite(sol) && sol > 0 ? BigInt(Math.round(sol * 1e9)) : 0n);
  let reserve = 0n;
  let volume = 0n;
  let since = 0n;
  let fee = 0n;
  let graduated = 0;
  for (const row of rows) {
    const inSol = row.pair === 'SOL';
    if (row.stage === 'curve') reserve += inSol ? BigInt(row.reserve_lamports || '0') : lamports(row.reserve_sol);
    if (row.stage === 'graduated') graduated += 1;
    volume += inSol ? BigInt(row.volume_24h_lamports || '0') : lamports(row.volume_sol);
    fee += inSol ? BigInt(row.fee_lamports || '0') : lamports(row.fee_sol);
    since += inSol ? volumeFromFees(unitsOf(row.fee_lamports), row.fee_bps) : lamports(volumeFromFeesNumber(row.fee_sol, row.fee_bps));
  }
  return { tokens: rows.length, graduated, reserveLamports: reserve.toString(), volumeLamports: since.toString(), volume24hLamports: volume.toString(), feeLamports: fee.toString() };
}

/**
 * The database as this site shows it. With the setting off it is the
 * database itself. With it on, everything that lists tokens lists the kept
 * ones and no other: a page of the market, the tokens among some mints, the
 * tokens of a creator, the newest, the totals. Everything else is the
 * database's own, untouched: one token by its mint and every token there
 * is, which the indexer and the keeper of the fee modules work from, and
 * every write. One token by its mint is closed to visitors where they ask
 * (`engineOnlyApi`), not here.
 */
export function shownStore(store: Store, here: EngineOnly, log: (message: string) => void = () => undefined): Store {
  if (!here.engineOnly) return store;
  log(engineOnlyWords(here) as string);
  const kept = [...here.kept];
  const only = new Set(kept);
  const rows = (): TokenRow[] => store.tokensByMints(kept);
  const shown: Readonly<Record<string, unknown>> = {
    tokensByMints: (mints: readonly string[]): TokenRow[] => store.tokensByMints(mints.filter((mint) => only.has(mint))),
    tokensByCreator: (creator: string, limit = 100): TokenRow[] => rows().filter((row) => row.creator === creator).sort(newest).slice(0, limit),
    tokens: (limit = 500): TokenRow[] => rows().sort(newest).slice(0, limit),
    tokenPage: (input: Parameters<Store['tokenPage']>[0]): TokenPage => pageOfKept(rows(), input),
    totals: (): ReturnType<Store['totals']> => totalsOfKept(rows()),
  };
  return new Proxy(store, {
    get(target, key) {
      if (typeof key === 'string' && Object.hasOwn(shown, key)) return shown[key];
      // A method of the database reaches its own private fields only when it is called on the database itself.
      const value: unknown = Reflect.get(target, key, target);
      return typeof value === 'function' ? (value as (...args: unknown[]) => unknown).bind(target) : value;
    },
  });
}

/**
 * What stands in front of this server's API. Mounted before every other
 * route, at the API's root. It answers one question in either case. With
 * the setting on it closes what a launch on a Meteora curve asked of this
 * server, and a token that is not kept has no answer of its own. What the
 * pages of the native markets ask (`/ghost-markets`, which only reads) is
 * let through.
 */
export function engineOnlyApi(here: EngineOnly): express.Router {
  const router = express.Router();
  router.get('/ghost-engine/launches', (_request, response) => {
    response.setHeader('cache-control', 'public, max-age=30');
    response.json({ engineOnly: here.engineOnly, kept: [...here.kept] });
  });
  if (!here.engineOnly) return router;
  const kept = new Set(here.kept);
  const moved = (_request: Request, response: Response): void => {
    response.setHeader('cache-control', 'no-store');
    sendError(response, 410, 'LAUNCHES_MOVED', 'Tokens are launched on the GHOST engine now. This way of launching is closed.');
  };
  router.post('/uploads/image', moved);
  router.post('/uploads/metadata', moved);
  // One token, by its mint: its page's facts, and the wish that it be read from chain again.
  const one = (request: Request, response: Response, next: NextFunction): void => {
    if (kept.has(String(request.params['mint']))) return next();
    response.setHeader('cache-control', 'no-store');
    sendError(response, 404, 'NOT_LISTED', 'This token is not listed here.');
  };
  router.all('/tokens/:mint', one);
  router.all('/tokens/:mint/refresh', one);
  return router;
}

/** What a build of the site says of itself: whether it has the engine's two pages, and whether it was made for this setting. */
export function builtFor(webRoot: string): { readonly pages: boolean; readonly marked: boolean } {
  const home = resolve(webRoot, 'ghost-home.html');
  const pages = existsSync(home) && existsSync(resolve(webRoot, 'ghost-launch.html'));
  let marked = false;
  try {
    marked = pages && readFileSync(home, 'utf8').includes(BUILD_MARK);
  } catch {
    marked = false;
  }
  return { pages, marked };
}

/**
 * What stands in front of the site's pages. Mounted before the files of the
 * build are served. With the setting on, the front page is the engine's
 * markets, `/create` is the engine's launch form, and the two closed pages
 * lead to the front page. A build that has no such pages is not papered over
 * with the pages it has: the two addresses then say what is missing.
 */
export function engineOnlyPages(here: EngineOnly, webRoot: string, log: (message: string) => void = () => undefined): express.Router {
  const router = express.Router();
  if (!here.engineOnly) return router;
  const built = builtFor(webRoot);
  if (!built.pages) log('launches: GHOST_ENGINE_ONLY=YES, and the build of the site has no pages ghost-home.html and ghost-launch.html. The front page and /create answer 503 until the site is built again from a tree that has them.');
  else if (!built.marked) log('launches: GHOST_ENGINE_ONLY=YES, and the site was built without it: the foot of every page still names the Meteora and the native launches. Build the site again with GHOST_ENGINE_ONLY=YES set for the build.');
  const page = (file: string) => (_request: Request, response: Response): void => {
    response.sendFile(file, { root: webRoot, maxAge: '5m' }, (error) => {
      if (error && !response.headersSent) response.status(503).type('text/plain').send('This site was built without that page. It has to be built again.');
    });
  };
  router.get(['/', '/index', '/index.html'], page('ghost-home.html'));
  router.get(['/create', '/create.html'], page('ghost-launch.html'));
  router.get(CLOSED_PAGES.flatMap((path) => [path, `${path}.html`]), (_request, response) => {
    response.setHeader('cache-control', 'no-store');
    response.redirect(302, '/');
  });
  return router;
}
