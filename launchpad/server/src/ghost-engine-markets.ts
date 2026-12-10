/**
 * The markets of the GHOST engine, as this site lists them.
 *
 * A market's account is in the open on the ledger: its mint, the wallet
 * that created it, its fee, the name, symbol and link its creator gave, the
 * slots it was created, opened and completed its curve in, and whether it
 * is on its curve or a pool (`shared/src/ghost-engine/markets.ts`). This
 * route asks this site's own node for the accounts of the engine's program
 * and hands out what they say: the newest markets, and how many there are.
 *
 * It does not ask the service, and works where the service is not running.
 * What a market is shown to be worth is another question, to another route
 * (`/api/ghost-engine/market/:mint`), which the service answers in steps
 * and rounded.
 *
 * It leaves out two things anybody can read from the ledger: how often a
 * market's state changed, and the slot of the last change. Both move with
 * every fill, and a view in steps is there so that this site does not tell
 * the public every fill as it happens.
 *
 * A node answers this with every market's whole account, so what it said is
 * kept here for a while, one question waits for another, and each visitor
 * may ask only so often. The visitor names nothing: no address, no method
 * and no node of theirs is passed on.
 */
import { type Address, address } from '@solana/kit';
import express from 'express';
import { type ListedAnswer, ROWS_AN_ANSWER, listedAnswer, marketsQuestion, readMarkets } from '../../shared/src/ghost-engine/markets.js';
import { createReadRpc } from '../../shared/src/ghost-markets/observe.js';
import { asyncRoute, clientIp, type RateLimiter, sendError } from './http.js';

/** How long a list is kept here, in milliseconds. A market is created seldom, and opens or completes its curve once. */
const KEPT_MS = 10_000;
/** For how long this site says nothing new after its node did not answer, in milliseconds: it is not asked again at once. */
const QUIET_MS = 3_000;
/** How often one visitor may ask for the list in a minute. */
const LISTS_A_MINUTE = 30;

/** A node, as this route asks it: the one method it uses. */
export type MarketsNode = (method: 'getProgramAccounts', params: readonly unknown[]) => Promise<unknown>;

export interface GhostEngineMarketsOptions {
  /** A node to ask, in place of one made from the address. For tests. */
  readonly node?: MarketsNode;
  /** The clock. For tests. */
  readonly now?: () => number;
  /** The GHOST program's address, in place of what the environment says (GHOST_ENGINE_PROGRAM). It is public. */
  readonly program?: string | undefined;
}

/**
 * `rpcUrl` is this site's own node: the address the rest of the site reads
 * the ledger from. Without it, or without the program's address, the route
 * answers that the engine is not connected, and nothing else changes.
 */
export function ghostEngineMarketsRouter(rpcUrl: string | undefined, limiter: RateLimiter, options: GhostEngineMarketsOptions = {}) {
  let node: MarketsNode | undefined = options.node;
  try {
    if (!node && rpcUrl) node = createReadRpc(rpcUrl);
  } catch {
    /* an address that is none: fail closed without disrupting the rest of the site */
  }
  let program: Address | undefined;
  try {
    const named = options.program ?? process.env['GHOST_ENGINE_PROGRAM'];
    if (named) program = address(named);
  } catch {
    /* no address: the engine is not connected */
  }
  const now = options.now ?? Date.now;
  let kept: { until: number; answer: ListedAnswer | null } | undefined;
  let asking: Promise<ListedAnswer | null> | undefined;

  /** One answer for everybody who asks at the same moment, kept for a while. `null`: the node did not answer as a node does. */
  async function list(ask: MarketsNode, of: Address): Promise<ListedAnswer | null> {
    if (kept && kept.until > now()) return kept.answer;
    if (asking) return asking;
    asking = (async () => {
      let answer: ListedAnswer | null;
      try {
        // The newest markets are read whole, as many as an answer holds; the older ones are counted.
        answer = listedAnswer(await readMarkets(of, await ask('getProgramAccounts', marketsQuestion(of)), ROWS_AN_ANSWER));
      } catch {
        answer = null;
      }
      kept = { until: now() + (answer === null ? QUIET_MS : KEPT_MS), answer };
      return answer;
    })().finally(() => {
      asking = undefined;
    });
    return asking;
  }

  const router = express.Router();
  router.get(
    '/',
    asyncRoute(async (request, response) => {
      response.setHeader('cache-control', 'no-store');
      if (!limiter.take(`ghost-engine:markets:${clientIp(request)}`, LISTS_A_MINUTE, 60_000)) return sendError(response, 429, 'RATE_LIMIT', 'Too many requests to the GHOST engine.');
      if (!node || !program) return sendError(response, 503, 'ENGINE_NOT_CONNECTED', 'The GHOST engine is not connected to this site.');
      const answer = await list(node, program);
      // What the node said is not passed on: a visitor is told that the list could not be read, and no more.
      if (answer === null) return sendError(response, 502, 'ENGINE_UNAVAILABLE', 'The markets of the GHOST engine could not be read.');
      response.json(answer);
    }),
  );
  // Nothing else is at this address, and nothing is taken from a visitor.
  router.use((_request, response) => sendError(response, 404, 'NOT_FOUND', 'The GHOST engine has no such page here.'));
  return router;
}
