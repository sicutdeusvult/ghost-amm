/**
 * Relays the browser's Solana RPC, Rings indexer and Rings prover traffic to
 * Helius so the API key never reaches a browser.
 *
 * What passes through:
 *  - JSON-RPC: only the methods a trading client needs (see ALLOWED_METHODS).
 *  - Indexer reads: tags and nullifiers the wallet asks about. These reveal
 *    which addresses a visitor is syncing, exactly as they would to Helius
 *    directly. The server does not log request bodies.
 *  - Prover requests: the SDK encrypts each one to an attested enclave before
 *    it leaves the browser. The relay forwards ciphertext it cannot read.
 */

import type { Request, Response, Router } from 'express';
import express from 'express';
import { relayJson } from './relay-json.js';
import { releaseAfterDrain } from './relay-drain.js';
import { sendRelayOutput } from './relay-output.js';
import { SprBudget } from './spr-budget.js';
import { SprPolls, sprTarget } from './spr-routes.js';
import { SprAdmission } from './spr-admission.js';
import { RpcBudget } from './rpc-budget.js';
import { ProofBudget, proofEnvelope } from './proof-budget.js';

import { SPP_PROGRAM_ID, TEE_POLICY_HOST } from '../../shared/src/constants.js';
import { V33 } from '../../shared/src/ghost-markets/v33-release.js';
import { base58 } from '../../shared/src/ghost-markets/observe.js';
import type { AppEnv } from './env.js';
import { type RateLimiter, clientIp, sendError } from './http.js';

const ALLOWED_METHODS = new Set([
  'getAccountInfo',
  'getBalance',
  'getBlockHeight',
  'getBlockTime',
  'getEpochInfo',
  'getFeeForMessage',
  'getGenesisHash',
  'getHealth',
  'getLatestBlockhash',
  'getMinimumBalanceForRentExemption',
  'getMultipleAccounts',
  'getPriorityFeeEstimate',
  'getProgramAccounts',
  'getRecentPrioritizationFees',
  'getSignatureStatuses',
  'getSignaturesForAddress',
  'getSlot',
  'getTokenAccountBalance',
  'getTokenAccountsByOwner',
  'getTokenSupply',
  'getTransaction',
  'getVersion',
  'isBlockhashValid',
  'sendTransaction',
  'simulateTransaction',
]);

/**
 * How many entries of an address's history one call may ask for. The wallet
 * asks for one, to learn whether anything ever happened at an address it can
 * derive; a long page of somebody's history is not what this relay is for.
 */
const HISTORY_PAGE_MAX = 10;

// Bound concurrent upstream work separately from per-address request rates.
// Keep room for ordinary wallet reads while discovery calls are in flight.
const MAX_ACTIVE_RPC = 8;
const MAX_ACTIVE_SCANS = 2;

/**
 * The one list a wallet must be able to read from the Rings program: its token
 * registrations, each saying which asset number is which mint. The Rings SDK
 * asks for the whole list whenever a wallet holds a token its local state has
 * not seen, and that wallet's sync cannot finish without the answer: refused,
 * the wallet reads as empty although its funds are on chain.
 *
 * The scan is accepted only in exactly the shape the SDK sends (accounts of
 * this size whose first byte is this type), so nothing else in the program
 * can be enumerated through this server. `tests/relay.test.ts` holds it to
 * what the pinned SDK version really asks.
 */
export const RINGS_REGISTRY_SCAN = Object.freeze({ dataSize: 48, type: 5 });

function isRingsRegistryScan(filters: readonly unknown[]): boolean {
  if (filters.length !== 2) return false;
  let sized = false;
  let typed = false;
  for (const filter of filters) {
    if (typeof filter !== 'object' || filter === null || Object.keys(filter).length !== 1) return false;
    const { dataSize, memcmp } = filter as { dataSize?: unknown; memcmp?: { offset?: unknown; bytes?: unknown; encoding?: unknown } };
    if (dataSize === RINGS_REGISTRY_SCAN.dataSize) sized = true;
    if (typeof memcmp === 'object' && memcmp !== null && memcmp.offset === 0) {
      if (!Object.keys(memcmp).every((key) => ['offset', 'encoding', 'bytes'].includes(key))) return false;
      const one = Buffer.from([RINGS_REGISTRY_SCAN.type]);
      // The SDK sends base64. Base58, the RPC's default, is one character for a byte this small.
      if (memcmp.encoding === 'base64' && memcmp.bytes === one.toString('base64')) typed = true;
      if ((memcmp.encoding === undefined || memcmp.encoding === 'base58') && memcmp.bytes === '123456789ABCDEFGH'[RINGS_REGISTRY_SCAN.type]) typed = true;
    }
  }
  return sized && typed;
}

const UPSTREAM_TIMEOUT_MS = 60_000;

/** Why a JSON-RPC call is not relayed, or null when it is. */
export function checkCall(call: unknown): string | null {
  if (typeof call !== 'object' || call === null) return 'Malformed JSON-RPC call.';
  const { method, params } = call as { method?: unknown; params?: unknown };
  if (typeof method !== 'string' || !ALLOWED_METHODS.has(method)) return `Method not available through this relay: ${String(method)}`;
  if (method === 'getProgramAccounts') {
    const program = Array.isArray(params) ? params[0] : undefined;
    const config = Array.isArray(params) && params.length === 2 ? (params[1] as { filters?: unknown[] } | undefined) : undefined;
    const filters = Array.isArray(config?.filters) ? config.filters : [];
    // Native browser approvals need a fresh, bounded V33 market discovery. Only
    // the exact finalized schema-2 market scan emitted by scanV33 is relayed.
    if (program === V33.programId) {
      const c = config as Record<string, unknown> | undefined;
      const allowed = c && Object.keys(c).every(k => ['encoding','commitment','withContext','minContextSlot','filters'].includes(k)) && c.encoding === 'base64' && c.commitment === 'finalized' && c.withContext === true && typeof c.minContextSlot === 'number' && Number.isSafeInteger(c.minContextSlot) && c.minContextSlot > 0 && filters.length === 2;
      const discriminator = base58(Uint8Array.from([219,190,213,55,0,227,198,154]));
      const sized = filters.some(f => !!f && typeof f === 'object' && Object.keys(f).length === 1 && (f as {dataSize?:unknown}).dataSize === 611);
      const typed = filters.some(f => { if (!f || typeof f !== 'object' || Object.keys(f).length !== 1) return false; const m = (f as {memcmp?:{offset?:unknown;bytes?:unknown}}).memcmp; return !!m && Object.keys(m).length === 2 && m.offset === 0 && m.bytes === discriminator; });
      return allowed && sized && typed ? null : 'Only the exact finalized V33 market scan is permitted.';
    }
    if (program === SPP_PROGRAM_ID) {
      const c = config as Record<string, unknown> | undefined;
      const allowed = c && Object.keys(c).every(key => ['commitment', 'encoding', 'filters'].includes(key))
        && (c.encoding === undefined || c.encoding === 'base64')
        && (c.commitment === undefined || c.commitment === 'confirmed' || c.commitment === 'finalized');
      return allowed && isRingsRegistryScan(filters) ? null : 'Only the list of token registrations can be read from the Rings program through this relay.';
    }
    // Browser Meteora views use derived account addresses. Config-based
    // discovery runs on the server through its own connection.
    return 'This program cannot be scanned through this relay.';
  }
  if (method === 'getSignaturesForAddress') {
    const config = Array.isArray(params) ? (params[1] as { limit?: unknown } | null | undefined) : undefined;
    const limit = config?.limit;
    if (typeof limit !== 'number' || !Number.isInteger(limit) || limit < 1 || limit > HISTORY_PAGE_MAX) {
      return `An address's history is served at most ${HISTORY_PAGE_MAX} entries at a time through this relay.`;
    }
  }
  return null;
}

/** How many of these calls enumerate a program's accounts. */
export function countScans(calls: readonly unknown[]): number {
  return calls.filter((call) => typeof call === 'object' && call !== null && (call as { method?: unknown }).method === 'getProgramAccounts').length;
}

function forwardHeaders(request: Request): Headers {
  const headers = new Headers();
  if (request.path.startsWith('/helius/v1/spr/')) {
    if (request.method === 'POST' && !request.path.startsWith('/helius/v1/spr/prove/')) {
      headers.set('content-type', 'application/json');
      return headers;
    }
    for (const name of ['spr-tee', 'spr-tee-enc', 'spr-tee-ciphertext', 'x-async', 'x-sync']) {
      const value = request.get(name);
      if (value !== undefined) headers.set(name, value);
    }
    if (request.method === 'POST') headers.set('content-type', 'application/octet-stream');
  } else if (request.method === 'POST') {
    headers.set('content-type', 'application/json');
  }
  return headers;
}

// Enforce the bound while reading decoded bytes, even without a trustworthy Content-Length.
const MAX_REPLY = 8 * 1024 * 1024;
export async function boundedReply(result: globalThis.Response): Promise<Buffer> {
  if (!result.body) return Buffer.alloc(0);
  const reader = result.body.getReader();
  try {
    if (Number(result.headers.get('content-length')) > MAX_REPLY) throw new Error('Reply too large.');
    const chunks: Uint8Array[] = [];
    let length = 0;
    for (;;) {
      const part = await reader.read();
      if (part.done) return Buffer.concat(chunks, length);
      length += part.value.byteLength;
      if (length > MAX_REPLY || chunks.length >= 16384) throw new Error('Reply too large.');
      chunks.push(part.value);
    }
  } catch (error) {
    await reader.cancel().catch(() => {});
    throw error;
  } finally {
    reader.releaseLock();
  }
}

async function relay(upstream: string, request: Request, response: Response, body: Buffer | undefined): Promise<boolean> {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), UPSTREAM_TIMEOUT_MS);
  const disconnect = () => controller.abort();
  response.once('close', disconnect);
  try {
    const result = await fetch(upstream, {
      method: request.method,
      headers: forwardHeaders(request),
      ...(body === undefined || request.method === 'GET' || request.method === 'HEAD' ? {} : { body }),
      redirect: 'error',
      signal: controller.signal,
    });
    const bytes = await boundedReply(result);
    return sendRelayOutput(request, response, result, bytes);
  } catch {
    if (!response.destroyed) sendError(response, 502, 'UPSTREAM', 'The RPC provider did not answer. Try again.');
    return false;
  } finally {
    response.off('close', disconnect);
    clearTimeout(timer);
  }
}

/**
 * `mainnet` resolves once the RPC behind this relay has been confirmed to be
 * Solana mainnet, and rejects otherwise. Nothing is relayed until it resolves,
 * so a browser can never be handed another network through this server.
 */
export function proxyRouter(env: AppEnv, limiter: RateLimiter, mainnet?: () => Promise<void>): Router {
  const router = express.Router();
  const rpcUrl = env.heliusRpcUrl;
  const sprUrl = env.heliusSprUrl;

  /** True when the request may go on; otherwise the error has been sent. */
  async function confirmedMainnet(response: Response): Promise<boolean> {
    if (!mainnet) return true;
    try {
      await mainnet();
      return true;
    } catch {
      sendError(response, 503, 'NETWORK_UNCONFIRMED', 'This server has not confirmed that its RPC is Solana mainnet, so it is not relaying.');
      return false;
    }
  }

  // Solana JSON-RPC.
  const rpcBudget = new RpcBudget();
  const sprAdmission = new SprAdmission();
  const sprBudget = new SprBudget();
  const polls = new SprPolls();
  let activeRpc = 0;
  let activeScans = 0;
  router.post('/helius', relayJson('rpc', limiter), async (request, response) => {
    if (!rpcUrl) return sendError(response, 503, 'NOT_CONFIGURED', 'The RPC is not configured on this server.');
    const payload: unknown = request.body;
    const calls = Array.isArray(payload) ? payload : [payload];
    if (calls.length === 0 || calls.length > 40) return sendError(response, 400, 'BAD_REQUEST', 'Send between 1 and 40 calls.');
    for (const call of calls) {
      const problem = checkCall(call);
      if (problem) return sendError(response, 403, 'METHOD_NOT_ALLOWED', problem);
    }
    const scans = countScans(calls);
    if (scans > 0 && Array.isArray(payload)) {
      return sendError(response, 400, 'SCAN_BATCH', 'Send each scan as a single RPC request.');
    }
    if (scans > 0 && !limiter.take(`scan:${clientIp(request)}`, 60, 60_000)) {
      return sendError(response, 429, 'RATE_LIMITED', 'Too many requests. Slow down.');
    }
    if (activeRpc >= MAX_ACTIVE_RPC || activeScans + scans > MAX_ACTIVE_SCANS) {
      return sendError(response, 503, 'RPC_BUSY', 'The RPC relay is busy. Try again shortly.');
    }
    activeRpc++;
    activeScans += scans;
    try {
      if (!(await confirmedMainnet(response)) || response.destroyed) return;
      const admission = rpcBudget.take(clientIp(request), calls);
      if (admission === 'invalid') return sendError(response, 400, 'RPC_PARAMS', 'Check request bounds and send expensive calls separately.');
      if (admission !== 'ok') return sendError(response, 429, 'RPC_BUDGET', 'RPC capacity unavailable. Please try later.');
      await relay(rpcUrl, request, response, Buffer.from(JSON.stringify(payload)));
    } finally {
      releaseAfterDrain(response, () => {
        activeRpc--;
        activeScans -= scans;
      });
    }
  });

  const budget = new ProofBudget(env, limiter);
  router.post('/proof-ticket', relayJson('ticket', limiter), (request, response) => {
    response.setHeader('cache-control', 'no-store');
    if (!sprUrl) return sendError(response, 503, 'NOT_CONFIGURED', 'The Rings endpoint is not configured.');
    const ticket = budget.issue(request);
    if (!ticket) return sendError(response, 429, 'PROOF_TICKET', 'Proof permit unavailable. Check your request or wait a minute.');
    response.json({ ticket });
  });

  // Rings indexer and prover: `/v1/spr/...` on the same Helius host.
  router.all('/helius/v1/spr{/*rest}', async (request, response) => {
    if (!sprUrl) return sendError(response, 503, 'NOT_CONFIGURED', 'The Rings endpoint is not configured on this server.');
    if (!limiter.take(`spr:${clientIp(request)}`, 400, 60_000)) return sendError(response, 429, 'RATE_LIMITED', 'Too many requests. Slow down.');
    if (!['GET', 'POST'].includes(request.method)) return sendError(response, 405, 'METHOD', 'Unsupported method.');
    const target = sprTarget(request);
    if (!target) {
      if (!request.complete) response.setHeader('connection', 'close');
      return sendError(response, 404, 'SPR_PATH', 'Unknown Rings operation.');
    }
    const rest = target.path;
    const ip = clientIp(request);
    const wire = request.get('spr-tee') ?? '';
    if (target.param?.[0] === 'jobId' && !polls.allowed(ip, wire, rest)) {
      return sendError(response, 403, 'SPR_POLL', 'No active proof delivery.');
    }
    return sprAdmission.handle(request, response, rest, budget, async (body, proof) => {
      if (proof && (!body || !proofEnvelope(request, rest, body) || !budget.valid(request, rest, body))) {
        return sendError(response, 403, 'PROOF_TICKET', 'A fresh permit and an encrypted proof request are required.');
      }
      const upstream = new URL(sprUrl);
      upstream.pathname = `${upstream.pathname.replace(/\/+$/, '')}${rest}`;
      if (target.param) upstream.searchParams.set(...target.param);
      if (!(await confirmedMainnet(response)) || response.destroyed) return;
      const spend = sprBudget.take(ip, rest, body);
      if (spend.status === 'invalid') return sendError(response, 400, 'SPR_PARAMS', 'Check the Rings request parameters.');
      if (spend.status !== 'ok') return sendError(response, 429, 'SPR_BUDGET', 'Rings capacity unavailable. Please try later.');
      if (!proof) {
        await relay(upstream.toString(), request, response, spend.body);
        return;
      }
      const finish = budget.dispatch(request, rest, body!);
      if (finish === 'invalid') return sendError(response, 403, 'PROOF_TICKET', 'Invalid or expired proof permit.');
      if (finish === 'provider') return sendError(response, 429, 'PROVIDER_LIMIT', 'Provider request limit reached. Try again later.');
      if (finish === 'budget') return sendError(response, 429, 'PROOF_BUDGET', 'The daily proof delivery limit has been reached.');
      if (typeof finish !== 'function') return sendError(response, 429, 'RATE_LIMITED', 'Proof capacity unavailable. Try again later.');
      let delivered = false;
      try {
        delivered = await relay(upstream.toString(), request, response, spend.body);
        if (delivered && request.get('x-async') === 'true') polls.remember(ip, wire, rest);
      } finally {
        finish(delivered);
      }
    });
  });

  // The SDK verifies the signed policy and chooses the wire version. Preserve
  // the upstream status so it can distinguish an unpublished v2 file from an outage.
  const mainnetPolicies = new Map([
    ['/tee-policy/tee-policy/mainnet.json', '/tee-policy/mainnet.json'],
    ['/tee-policy/tee-policy/v2/mainnet.json', '/tee-policy/v2/mainnet.json'],
  ]);
  router.get([...mainnetPolicies.keys()], async (request, response) => {
    const path = mainnetPolicies.get(request.path);
    if (!path) return sendError(response, 404, 'NOT_FOUND', 'Unknown policy.');
    if (!limiter.take(`tee:${clientIp(request)}`, 60, 60_000)) return sendError(response, 429, 'RATE_LIMITED', 'Too many requests.');
    await relay(`https://${TEE_POLICY_HOST}${path}`, request, response, undefined);
  });

  return router;
}
