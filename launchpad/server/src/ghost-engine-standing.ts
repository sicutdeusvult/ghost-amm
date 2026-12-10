/**
 * Where the GHOST engine stands on the ledger this site reads.
 *
 * Three things have to be true before anybody can launch a token on the
 * engine, and each is in the open on the ledger: the engine's program
 * stands at its address; the program has registered its ring with the pool;
 * and whoever governs the pool has activated that ring. Until the third,
 * the pool refuses everything in the ring. This route reads the three and
 * says where they stand, so that a page can say so truthfully and keep its
 * launch form closed until a launch can go through, and open it by itself
 * when it can.
 *
 * It also says whether the program can still be replaced. Whoever holds
 * that right can put any other program at the address, and a program of
 * that address is the ring: a visitor is owed that fact.
 *
 * It does not ask the service, and works where the service is not running.
 * It reads three small accounts from this site's own node, keeps what it
 * read for a while, lets one question wait for another, and lets each
 * visitor ask only so often. The visitor names nothing.
 */
import { type Address, address } from '@solana/kit';
import express from 'express';
import { POOL } from '../../shared/src/ghost-engine/mint.js';
import { UPGRADEABLE_LOADER, readProgramAccount, readProgramData, ringOnLedger } from '../../shared/src/ghost-engine/ring.js';
import { createReadRpc } from '../../shared/src/ghost-markets/observe.js';
import { asyncRoute, clientIp, type RateLimiter, sendError } from './http.js';

/** How long an answer is kept here, in milliseconds. A ring is activated once; a page that waits for it asks every twenty seconds. */
const KEPT_MS = 15_000;
/** For how long this site says nothing new after its node did not answer, in milliseconds. */
const QUIET_MS = 3_000;
/** How often one visitor may ask in a minute. */
const ASKS_A_MINUTE = 30;
/** How much of the account that keeps a program's file is read: its head, which says who may replace it. Not the file. */
const HEAD_BYTES = 45;

/** Where the engine stands, as this route hands it out. */
export interface StandingAnswer {
  /** Whether the engine's program stands at its address. */
  readonly program: 'absent' | 'deployed';
  /** Whether somebody may still replace the program. Only where it is deployed. */
  readonly replaceable?: boolean;
  /** The slot the program was deployed in, or last replaced, as text. Only where it is deployed. */
  readonly slot?: string;
  /** The program's ring: not registered; registered and waiting to be activated; switched off; or active. */
  readonly ring: 'absent' | 'waiting' | 'paused' | 'active';
}

/** A node, as this route asks it: the one method it uses. */
export type StandingNode = (method: 'getAccountInfo', params: readonly unknown[]) => Promise<unknown>;

export interface GhostEngineStandingOptions {
  /** A node to ask, in place of one made from the address. For tests. */
  readonly node?: StandingNode;
  /** The clock. For tests. */
  readonly now?: () => number;
  /** The GHOST program's address, in place of what the environment says (GHOST_ENGINE_PROGRAM). It is public. */
  readonly program?: string | undefined;
}

/** What a node said of an account: its owner, whether it is a program, and its data. `null` where there is no account. */
function accountOf(said: unknown): { owner: string; executable: boolean; data: Uint8Array } | null {
  if (typeof said !== 'object' || said === null) throw new Error('the node did not answer as a node does');
  const value = (said as { value?: unknown }).value;
  if (value === null) return null;
  if (typeof value !== 'object') throw new Error('the node did not answer as a node does');
  const { owner, executable, data } = value as { owner?: unknown; executable?: unknown; data?: unknown };
  if (typeof owner !== 'string' || typeof executable !== 'boolean' || !Array.isArray(data) || typeof data[0] !== 'string' || data[1] !== 'base64') {
    throw new Error('the node did not answer as a node does');
  }
  return { owner, executable, data: new Uint8Array(Buffer.from(data[0], 'base64')) };
}

/** Reads where a program and its ring stand. Throws where the node does not answer as a node does. */
export async function standingOnLedger(ask: StandingNode, program: Address): Promise<StandingAnswer> {
  const read = async (at: Address, head?: number) =>
    accountOf(await ask('getAccountInfo', [at, { encoding: 'base64', commitment: 'confirmed', ...(head === undefined ? {} : { dataSlice: { offset: 0, length: head } }) }]));
  // The ring first. A registration is an account of the pool's at the one address the program can sign for. Anybody
  // can send lamports to that address, and what that leaves is no registration: it belongs to nobody's program.
  const ring = await ringOnLedger(
    {
      account: async (at) => {
        const there = await read(at);
        return there !== null && there.owner === POOL ? there.data : null;
      },
    },
    program,
  );
  const at = await read(program);
  const kept = at !== null && at.executable && at.owner === UPGRADEABLE_LOADER ? readProgramAccount(at.data) : null;
  const head = kept === null ? null : await read(kept, HEAD_BYTES);
  const deployed = head === null || head.owner !== UPGRADEABLE_LOADER ? null : readProgramData(head.data);
  if (deployed === null) return { program: 'absent', ring: ring.state };
  return { program: 'deployed', replaceable: deployed.authority !== null, slot: deployed.slot.toString(), ring: ring.state };
}

/**
 * `rpcUrl` is this site's own node: the address the rest of the site reads
 * the ledger from. Without it, or without the program's address, the route
 * answers that the engine is not connected, and nothing else changes.
 */
export function ghostEngineStandingRouter(rpcUrl: string | undefined, limiter: RateLimiter, options: GhostEngineStandingOptions = {}) {
  let node: StandingNode | undefined = options.node;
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
  let kept: { until: number; answer: StandingAnswer | null } | undefined;
  let asking: Promise<StandingAnswer | null> | undefined;

  /** One answer for everybody who asks at the same moment, kept for a while. `null`: the node did not answer as a node does. */
  async function standing(ask: StandingNode, of: Address): Promise<StandingAnswer | null> {
    if (kept && kept.until > now()) return kept.answer;
    if (asking) return asking;
    asking = (async () => {
      let answer: StandingAnswer | null;
      try {
        answer = await standingOnLedger(ask, of);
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
      if (!limiter.take(`ghost-engine:standing:${clientIp(request)}`, ASKS_A_MINUTE, 60_000)) return sendError(response, 429, 'RATE_LIMIT', 'Too many requests to the GHOST engine.');
      if (!node || !program) return sendError(response, 503, 'ENGINE_NOT_CONNECTED', 'The GHOST engine is not connected to this site.');
      const answer = await standing(node, program);
      // What the node said is not passed on: a visitor is told that it could not be read, and no more.
      if (answer === null) return sendError(response, 502, 'ENGINE_UNAVAILABLE', 'Where the GHOST engine stands could not be read.');
      response.json(answer);
    }),
  );
  // Nothing else is at this address, and nothing is taken from a visitor.
  router.use((_request, response) => sendError(response, 404, 'NOT_FOUND', 'The GHOST engine has no such page here.'));
  return router;
}
