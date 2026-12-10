/**
 * Which ring is this site's own: `GET /api/ghost-engine/ring` answers the
 * address of the GHOST engine's program and the address its registration
 * with the shielded pool sits at. Both are public and follow from one
 * setting (`GHOST_ENGINE_PROGRAM`): nothing is read from a ledger here, and
 * nothing here says whether the program is deployed or the ring registered
 * (`/api/ghost-engine/standing` reads that).
 *
 * The Rings page uses it to show this site's ring and no other. Without the
 * setting the route answers that the engine is not connected, and the page
 * shows the register of every ring, as it did before.
 */
import express from 'express';
import { address } from '@solana/kit';
import { ringConfigAddress } from '../../shared/src/custom-rings.js';
import { asyncRoute, clientIp, type RateLimiter, sendError } from './http.js';

const ASKS_A_MINUTE = 60;

export interface OwnRingAnswer {
  readonly program: string;
  readonly ring: string;
}

/** The answer for a program's address: null where the text is no address. */
export async function ownRing(named: string | undefined): Promise<OwnRingAnswer | null> {
  if (!named) return null;
  try {
    const program = String(address(named));
    return { program, ring: (await ringConfigAddress(program)).address };
  } catch {
    return null;
  }
}

export function ghostEngineRingRouter(limiter: RateLimiter, options: { readonly program?: string } = {}) {
  const router = express.Router();
  let answer: Promise<OwnRingAnswer | null> | undefined;
  router.get(
    '/',
    asyncRoute(async (request, response) => {
      response.setHeader('cache-control', 'no-store');
      if (!limiter.take(`ghost-engine:ring:${clientIp(request)}`, ASKS_A_MINUTE, 60_000)) return sendError(response, 429, 'RATE_LIMIT', 'Too many requests to the GHOST engine.');
      answer ??= ownRing(options.program ?? process.env['GHOST_ENGINE_PROGRAM']);
      const own = await answer;
      if (own === null) return sendError(response, 503, 'ENGINE_NOT_CONNECTED', 'The GHOST engine is not connected to this site.');
      response.json(own);
    }),
  );
  router.use((_request, response) => sendError(response, 404, 'NOT_FOUND', 'The GHOST engine has no such page here.'));
  return router;
}
