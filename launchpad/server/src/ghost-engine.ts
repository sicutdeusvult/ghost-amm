/**
 * The GHOST engine, as this site's pages may ask it.
 *
 * The service that runs GHOST markets listens on its own machine and knows
 * nobody: whoever reaches its door may ask anything. This router is what
 * stands between it and the public. It passes on five things and nothing
 * else, and says one thing of its own (`/config`): which program the engine
 * is and which two shielded addresses belong to it, all of them public, so
 * that a wallet can make an order the service can read.
 *
 *   - what a market is shown to be worth (`/market`), in steps and rounded,
 *     and the same of several markets in one answer (`/views`);
 *   - what an order would get against what is shown (`/quote`): an estimate;
 *   - a shielded address to pay, which whoever trades from shielded notes
 *     gives the service so that it can read their orders (`/register`);
 *   - the instructions that open a market, for its creator to sign and send
 *     (`/opening`);
 *   - the wish that a creator's fee ledger be paid out (`/claim`). It is
 *     paid to the address the market was created with, whoever asks.
 *
 * It never passes on the service's status, and it never asks the service for
 * a turn: both are for whoever runs the service. The status moves with every
 * order and every fill, which is exactly what a view in steps is there to
 * keep from the public.
 *
 * The service has one thread, and reads the ledger before it answers. So
 * what is shown is kept here for a moment, one request for the same thing
 * waits for another, and each visitor may ask only so often.
 */
import { address } from '@solana/kit';
import express from 'express';
import { DoorError, type GhostDoors, type Hex32, ghostDoors, isHex32 } from '../../shared/src/ghost-engine/doors.js';
import { FEE_TIERS_BPS, GRADUATION_QUOTE, GRADUATION_VALUATION, START_VALUATION, SUPPLY, curveProgress } from '../../shared/src/ghost-engine/profile.js';
import { VIEWS_A_QUESTION } from '../../shared/src/ghost-engine/site.js';
import { asyncRoute, clientIp, type RateLimiter, sendError } from './http.js';

/** How long what the service showed is kept here, in milliseconds. A view changes once in many slots. */
const KEPT_MS = 2_000;
/** What one visitor may ask in a minute: to be shown something, to tell the service something, and for an opening, which is a proof the service makes. */
const READS_A_MINUTE = 120;
const WRITES_A_MINUTE = 6;
const OPENINGS_A_MINUTE = 6;
/**
 * How often one visitor may ask in a minute what many markets are shown to
 * be worth at once. Counted by itself: a front page of cards asks this, and
 * what it asks is not taken from what the page of a market may ask.
 */
const VIEWS_A_MINUTE = 20;
/** How many markets of one such question the service is asked about at a time. */
const VIEWS_AT_ONCE = 8;
/**
 * How long what the service showed of a market is kept for such a question,
 * in milliseconds. A card is not the page of a market: what it shows may be
 * half a minute old, and many visitors then cost the service one question a
 * market in that time. That a market is not shown is kept only as long as
 * anything else, since a market that opens is shown from then on.
 */
const VIEWS_KEPT_MS = 30_000;
const AMOUNT = /^(0|[1-9][0-9]{0,19})$/;
const U64 = (1n << 64n) - 1n;

export interface GhostEngineOptions {
  /** A client of the service's doors, in place of one made from the address. For tests. */
  readonly doors?: GhostDoors;
  /** The clock. For tests. */
  readonly now?: () => number;
  /**
   * What a wallet has to know of the engine, in place of what the
   * environment says: the GHOST program's address, and the shielded
   * addresses of the service and of the platform, 99 bytes in lower-case hex
   * each. The service prints its own when it starts; the platform's is the
   * one the service was started with. All three are public.
   */
  readonly engine?: { readonly program?: string | undefined; readonly service?: string | undefined; readonly platform?: string | undefined };
}

const SHIELDED = /^[0-9a-f]{198}$/;

/** What `/config` answers, or nothing where the three values are not all there and what they should be. */
function engineConfig(given: GhostEngineOptions['engine']): { program: string; service: string; platform: string } | undefined {
  const program = given?.program ?? process.env['GHOST_ENGINE_PROGRAM'];
  const service = given?.service ?? process.env['GHOST_ENGINE_SERVICE_ADDRESS'];
  const platform = given?.platform ?? process.env['GHOST_ENGINE_PLATFORM_ADDRESS'];
  if (!program || !service || !platform || !SHIELDED.test(service) || !SHIELDED.test(platform)) return undefined;
  try {
    return { program: address(program), service, platform };
  } catch {
    return undefined;
  }
}

/** What this site says of the launch profile every market follows. Constants, in lamports and base units, as text. */
const PROFILE = Object.freeze({
  supply: SUPPLY.toString(),
  startValuation: START_VALUATION.toString(),
  graduationValuation: GRADUATION_VALUATION.toString(),
  graduationQuote: GRADUATION_QUOTE.toString(),
  feeTiersBps: [...FEE_TIERS_BPS],
  creatorShare: '3/10',
});

/**
 * `serviceUrl` is where the service's door is, as `http://127.0.0.1:port`:
 * the service and this server run on the same machine. Without it every
 * route answers that the engine is not connected, and nothing else changes.
 */
export function ghostEngineRouter(serviceUrl: string | undefined, limiter: RateLimiter, options: GhostEngineOptions = {}) {
  let doors: GhostDoors | undefined = options.doors;
  try {
    if (!doors && serviceUrl) doors = ghostDoors({ baseUrl: serviceUrl, timeoutMs: 8_000 });
  } catch {
    /* an address that is none: fail closed without disrupting the rest of the site */
  }
  const now = options.now ?? Date.now;
  const engine = engineConfig(options.engine);
  const kept = new Map<string, { until: number; value: unknown }>();
  const asking = new Map<string, Promise<unknown>>();
  const router = express.Router();

  /** One answer for everybody who asks the same thing at the same moment, kept for a moment: `keptFor` says how long, where it is not the usual. */
  async function once<T>(key: string, ask: () => Promise<T>, keptFor: (value: T) => number = () => KEPT_MS): Promise<T> {
    const have = kept.get(key);
    if (have && have.until > now()) return have.value as T;
    const under = asking.get(key);
    if (under) return under as Promise<T>;
    const going = ask()
      .then((value) => {
        if (kept.size > 5_000) kept.clear();
        kept.set(key, { until: now() + keptFor(value), value });
        return value;
      })
      .finally(() => asking.delete(key));
    asking.set(key, going);
    return going;
  }

  /** Runs a route against the service, and says plainly when the service is not there or not itself. */
  function route(kind: 'read' | 'views' | 'write' | 'opening', handler: (service: GhostDoors, request: express.Request, response: express.Response) => Promise<unknown>) {
    return asyncRoute(async (request, response) => {
      response.setHeader('cache-control', 'no-store');
      if (!limiter.take(`ghost-engine:${kind}:${clientIp(request)}`, kind === 'read' ? READS_A_MINUTE : kind === 'views' ? VIEWS_A_MINUTE : kind === 'write' ? WRITES_A_MINUTE : OPENINGS_A_MINUTE, 60_000)) {
        return sendError(response, 429, 'RATE_LIMIT', 'Too many requests to the GHOST engine.');
      }
      if (!doors) return sendError(response, 503, 'ENGINE_NOT_CONNECTED', 'The GHOST engine is not connected to this site.');
      try {
        await handler(doors, request, response);
      } catch (error) {
        if (!(error instanceof DoorError)) throw error;
        // What the service said is not passed on: a visitor is told that it did not answer, and no more.
        return sendError(response, error.status === 503 ? 503 : 502, 'ENGINE_UNAVAILABLE', 'The GHOST engine did not answer.');
      }
    });
  }

  /**
   * What the service shows of one market, as this site hands it out. Asked once for everybody in the time it is
   * kept: a moment for the page of a market, longer for a card.
   */
  async function shownOf(service: GhostDoors, mint: Hex32, forCard = false): Promise<unknown> {
    const asked = (): ReturnType<GhostDoors['market']> => once(`market ${mint}`, () => service.market(mint));
    const answer = forCard ? await once(`card ${mint}`, asked, (value) => (value.shown ? VIEWS_KEPT_MS : KEPT_MS)) : await asked();
    if (!answer.shown) return { shown: false, why: answer.why };
    return {
      shown: true,
      // The slot what is shown is of: it changes in steps, and is rounded. It is not the market as it is now.
      slot: answer.slot.toString(),
      phase: answer.phase,
      valuation: answer.valuation.toString(),
      progress: curveProgress({ phase: answer.phase, valuation: answer.valuation }),
    };
  }

  const mintOf = (response: express.Response, value: unknown): Hex32 | undefined => {
    if (typeof value === 'string' && isHex32(value)) return value;
    sendError(response, 400, 'BAD_MINT', 'A market is named by its mint: 32 bytes in lower-case hex.');
    return undefined;
  };

  router.get('/profile', (_request, response) => {
    response.setHeader('cache-control', 'public, max-age=3600');
    response.json(PROFILE);
  });

  // Which program and which addresses the engine is. Without them a page can show a market and can send nothing.
  router.get('/config', (_request, response) => {
    response.setHeader('cache-control', 'no-store');
    if (!doors || !engine) return sendError(response, 503, 'ENGINE_NOT_CONNECTED', 'The GHOST engine is not connected to this site.');
    response.json(engine);
  });

  router.get(
    '/market/:mint',
    route('read', async (service, request, response) => {
      const mint = mintOf(response, request.params['mint']);
      if (!mint) return;
      response.json(await shownOf(service, mint));
    }),
  );

  // What many markets are shown to be worth, in one answer: the cards of a front page. `?mints=` names them, with
  // commas between. Each is asked of the service as the route for one market asks it, and what the service showed
  // is kept longer than there: many visitors cost the service one question a market in that time, whatever they
  // ask here. A market the service had no answer for is null in the answer. Where it has none for the first, it
  // is taken not to be there.
  router.get(
    '/views',
    route('views', async (service, request, response) => {
      const named = request.query['mints'];
      const mints = typeof named === 'string' ? named.split(',') : [];
      if (mints.length === 0 || mints.length > VIEWS_A_QUESTION || !mints.every(isHex32) || new Set(mints).size !== mints.length) {
        return sendError(response, 400, 'BAD_MINT', `Markets are named by their mints: up to ${VIEWS_A_QUESTION} of them, each once, 32 bytes in lower-case hex, with commas between.`);
      }
      const views: Record<string, unknown> = {};
      const [first, ...rest] = mints as Hex32[];
      views[first as Hex32] = await shownOf(service, first as Hex32, true);
      let next = 0;
      const hands = Array.from({ length: Math.min(VIEWS_AT_ONCE, rest.length) }, async () => {
        while (next < rest.length) {
          const mint = rest[next] as Hex32;
          next += 1;
          try {
            views[mint] = await shownOf(service, mint, true);
          } catch (error) {
            if (!(error instanceof DoorError)) throw error;
            views[mint] = null;
          }
        }
      });
      await Promise.all(hands);
      response.json({ views });
    }),
  );

  router.get(
    '/quote/:mint',
    route('read', async (service, request, response) => {
      const mint = mintOf(response, request.params['mint']);
      if (!mint) return;
      const { side, amount } = request.query;
      if ((side !== 'buy' && side !== 'sell') || typeof amount !== 'string' || !AMOUNT.test(amount) || BigInt(amount) === 0n || BigInt(amount) > U64) {
        return sendError(response, 400, 'BAD_QUOTE', 'A quote is asked for with a side, buy or sell, and an amount: lamports for a buy, base units for a sale.');
      }
      const answer = await once(`quote ${mint} ${side} ${amount}`, () => service.quote(mint, side, BigInt(amount)));
      if (!answer.quoted) return response.json({ quoted: false, why: answer.why });
      // An estimate: it is made from what is shown, not from the market as it is. An order names its own limit.
      response.json({ quoted: true, estimate: true, out: answer.out.toString(), fee: answer.fee.toString(), price: answer.price.toString(), change: answer.change.toString(), graduates: answer.graduates });
    }),
  );

  // The service makes a proof when it is asked for an opening: that is work, and is asked for as seldom as a change.
  router.get(
    '/opening/:mint',
    route('opening', async (service, request, response) => {
      const mint = mintOf(response, request.params['mint']);
      if (!mint) return;
      const answer = await service.opening(mint);
      response.json(answer.ready ? { ready: true, instructions: answer.instructions } : { ready: false, why: answer.why });
    }),
  );

  router.use(express.json({ limit: '4kb' }));

  router.post(
    '/register',
    route('write', async (service, request, response) => {
      const address = (request.body as { address?: unknown } | undefined)?.address;
      if (typeof address !== 'string' || !/^[0-9a-f]{198}$/.test(address)) return sendError(response, 400, 'BAD_ADDRESS', 'A shielded address is 99 bytes in lower-case hex.');
      const answer = await service.register(address);
      // How many orders the service could read because of it is not passed on: it says something of other people's orders.
      response.json({ registered: answer.registered });
    }),
  );

  router.post(
    '/claim',
    route('write', async (service, request, response) => {
      const mint = mintOf(response, (request.body as { market?: unknown } | undefined)?.market);
      if (!mint) return;
      const answer = await service.claim(mint, 'creator');
      response.json({ claim: answer });
    }),
  );

  // Everything else at this address is nothing this site passes on, the service's status and its turns least of all.
  router.use((_request, response) => sendError(response, 404, 'NOT_FOUND', 'The GHOST engine has no such page here.'));
  return router;
}
