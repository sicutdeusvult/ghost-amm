/**
 * What one SOL costs in dollars, so the site's pages can show a volume or a
 * market value in dollars. `GET /api/usd` answers `{ solUsd, at }`.
 *
 * Where the number comes from: Helius's asset index, asked through the same
 * RPC address the rest of this server uses (`getAsset` of wrapped SOL with
 * its price). No key and no service is added by this file. Helius writes
 * that this price is kept by them for up to ten minutes, so it is a price of
 * the last minutes and not of this second: good for showing what something
 * is roughly worth, and for nothing else. No amount anybody pays or receives
 * is ever worked out from it: those are in SOL, or in the token, as they are
 * on the ledger.
 *
 * It is asked for at most once a minute however many visitors there are. A
 * price that could not be read, that is not in dollars (Helius names the
 * currency `USDC`), or that is not a number a SOL could cost, is no price:
 * the answer then says `null` and the pages show SOL as they did before. A
 * price that was read stays in use for fifteen minutes at most.
 */
import express from 'express';
import { asyncRoute, clientIp, type RateLimiter, sendError } from './http.js';

/** Wrapped SOL: the token whose price is the price of SOL. */
export const WRAPPED_SOL = 'So11111111111111111111111111111111111111112';

/** How long a price that was read is handed out before it is asked for again. */
export const USD_KEPT_MS = 60_000;
/** How long after a failed reading the next one waits. */
export const USD_QUIET_MS = 15_000;
/** A price older than this is not handed out at all. */
export const USD_STALE_MS = 15 * 60_000;
const ASKS_A_MINUTE = 60;
const TIMEOUT_MS = 8_000;

export interface UsdAnswer {
  /** Dollars for one SOL, or null where there is no price to show. */
  readonly solUsd: number | null;
  /** When this server read it, in seconds since 1970, or null. */
  readonly at: number | null;
}

/**
 * Reads the price out of what `getAsset` answered. Null unless it is a plain
 * number, named in USDC, that a SOL could cost. Pure.
 */
export function readSolPrice(result: unknown): number | null {
  if (typeof result !== 'object' || result === null) return null;
  const info = (result as { token_info?: unknown }).token_info;
  if (typeof info !== 'object' || info === null) return null;
  const price = (info as { price_info?: unknown }).price_info;
  if (typeof price !== 'object' || price === null) return null;
  const { price_per_token: each, currency } = price as { price_per_token?: unknown; currency?: unknown };
  if (currency !== 'USDC' || typeof each !== 'number' || !Number.isFinite(each)) return null;
  // Not a check of the market: only that the number is a price at all and not, say, lamports.
  if (each < 0.01 || each > 1_000_000) return null;
  return each;
}

export interface UsdOptions {
  readonly fetch?: typeof fetch;
  readonly now?: () => number;
  readonly log?: (line: string) => void;
}

/** Asks the node once. Null where it gave no price. Never throws. */
export async function askSolPrice(rpcUrl: string, fetcher: typeof fetch = fetch): Promise<number | null> {
  try {
    const response = await fetcher(rpcUrl, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ jsonrpc: '2.0', id: 1, method: 'getAsset', params: { id: WRAPPED_SOL, options: { showFungible: true } } }),
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
    if (!response.ok) return null;
    const body = (await response.json()) as { result?: unknown; error?: unknown };
    if (body.error) return null;
    return readSolPrice(body.result);
  } catch {
    return null;
  }
}

export function usdRouter(rpcUrl: string | undefined, limiter: RateLimiter, options: UsdOptions = {}) {
  const router = express.Router();
  const now = options.now ?? Date.now;
  let read: { price: number; at: number } | null = null;
  let nextAsk = 0;
  let asking: Promise<void> | null = null;
  let said = false;

  const refresh = async (): Promise<void> => {
    if (!rpcUrl) return;
    const price = await askSolPrice(rpcUrl, options.fetch ?? fetch);
    if (price === null) {
      nextAsk = now() + USD_QUIET_MS;
      if (!said) {
        said = true;
        options.log?.('usd: the price of SOL could not be read from the node (getAsset of wrapped SOL gave no price in USDC). Pages show SOL until it can.');
      }
      return;
    }
    said = false;
    read = { price, at: now() };
    nextAsk = now() + USD_KEPT_MS;
  };

  router.get(
    '/',
    asyncRoute(async (request, response) => {
      response.setHeader('cache-control', 'no-store');
      if (!limiter.take(`usd:${clientIp(request)}`, ASKS_A_MINUTE, 60_000)) return sendError(response, 429, 'RATE_LIMIT', 'Too many requests.');
      if (now() >= nextAsk) {
        asking ??= refresh().finally(() => {
          asking = null;
        });
        await asking;
      }
      const fresh = read !== null && now() - read.at <= USD_STALE_MS ? read : null;
      const answer: UsdAnswer = { solUsd: fresh ? fresh.price : null, at: fresh ? Math.floor(fresh.at / 1000) : null };
      response.json(answer);
    }),
  );
  router.use((_request, response) => sendError(response, 404, 'NOT_FOUND', 'No such endpoint.'));
  return router;
}
