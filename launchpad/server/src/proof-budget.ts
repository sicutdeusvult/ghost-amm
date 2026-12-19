import { createHash, randomBytes } from 'node:crypto';
import type { Request } from 'express';
import { PROVING_KEY_SHA256S } from '@heliuslabs/spr/internal';
import type { AppEnv } from './env.js';
import { clientIp, type RateLimiter } from './http.js';

const DAY = 86_400_000;
const TTL = 45_000;
const MAX_PENDING = 8;
const MAX_PENDING_PER_IP = 2;
const MAX_TICKETS = 512;

function supported(route: unknown): route is string {
  if (typeof route !== 'string') return false;
  const key = /^\/prove\/((?:transfer|merge)_[a-z0-9_]{1,80})(?:\/indexed)?$/.exec(route)?.[1];
  return !!key && Object.hasOwn(PROVING_KEY_SHA256S, key + '.key');
}

/** Check only the public SDK envelope. Only the enclave can read the witness. */
export function proofEnvelope(request: Request, route: string, body?: Buffer): boolean {
  const version = request.get('spr-tee');
  const enc = request.get('spr-tee-enc') ?? '';
  const size = version === 'v1' ? 64 : version === 'v2' ? 2240 : 0;
  const sync = request.get('x-sync');
  const asyncMode = request.get('x-async');
  return supported(route) && !!body && body.length > 16 && body.length <= 4 * 1024 * 1024 &&
    !!request.is('application/octet-stream') && !request.get('spr-tee-ciphertext') &&
    enc.length === size && /^[a-f0-9]+$/.test(enc) && !/^0+$/.test(enc) &&
    ((sync === 'true' && asyncMode === undefined) || (asyncMode === 'true' && sync === undefined));
}

interface Ticket { ip: string; route: string; digest: string; expires: number }
type Reservation = (accepted: boolean) => void;

/** One instance per relay process. No witness, wallet, reusable secret or ticket is logged. */
export class ProofBudget {
  readonly #tickets = new Map<string, Ticket>();
  readonly #pendingByIp = new Map<string, number>();
  #pending = 0;
  #window = { reset: 0, accepted: 0 };
  constructor(private readonly env: AppEnv, private readonly limiter: RateLimiter) {}

  issue(request: Request): string | undefined {
    const { route, digest } = request.body ?? {};
    if (!supported(route) || typeof digest !== 'string' || !/^[0-9a-f]{64}$/.test(digest)) return;
    const ip = clientIp(request);
    const minute = this.env.proofsPerMinutePerIp;
    if (!this.limiter.take('proof:ticket:' + ip, minute, 60_000) ||
        !this.limiter.take('proof:hour:' + ip, minute * 10, 3_600_000)) return;
    const now = Date.now();
    let outstanding = 0;
    for (const [id, ticket] of this.#tickets) {
      if (ticket.expires <= now) this.#tickets.delete(id);
      else if (ticket.ip === ip) outstanding++;
    }
    if (outstanding >= 8 || this.#tickets.size >= MAX_TICKETS) return;
    const id = randomBytes(32).toString('hex');
    this.#tickets.set(id, { ip, route, digest, expires: now + TTL });
    return id;
  }

  #match(request: Request, route: string, body?: Buffer): string | undefined {
    const id = request.get('x-proof-ticket') ?? '';
    const ticket = this.#tickets.get(id);
    if (!ticket || ticket.ip !== clientIp(request) || ticket.expires <= Date.now() || ticket.route !== route) return;
    if (body && ticket.digest !== createHash('sha256').update(body).digest('hex')) return;
    return id;
  }

  /** Cheap pre-parser check only. The ciphertext digest is required at dispatch. */
  permitted(request: Request, route: string): boolean {
    return this.#match(request, route) !== undefined;
  }

  valid(request: Request, route: string, body: Buffer): boolean {
    return Buffer.isBuffer(body) && this.#match(request, route, body) !== undefined;
  }

  consume(request: Request, route: string, body: Buffer): boolean {
    const id = Buffer.isBuffer(body) ? this.#match(request, route, body) : undefined;
    return id !== undefined && this.#tickets.delete(id);
  }

  /** Recheck after asynchronous preflight. There is no await between ticket
   * validation, both reservations, provider accounting and single use. */
  dispatch(request: Request, route: string, body: Buffer): Reservation | 'invalid' | 'provider' | 'busy' | 'limit' | 'budget' {
    const id = Buffer.isBuffer(body) ? this.#match(request, route, body) : undefined;
    if (!id) return 'invalid';
    const finish = this.reserve(clientIp(request));
    if (typeof finish !== 'function') return finish;
    // A provider can bill a dispatch even if its response is lost.
    if (!this.limiter.take('provider:proof-dispatch', this.env.proofsDailyLimit, DAY)) {
      finish(false);
      return 'provider';
    }
    this.#tickets.delete(id);
    return finish;
  }

  reserve(ip: string): Reservation | 'busy' | 'limit' | 'budget' {
    const now = Date.now();
    if (this.#window.reset <= now) this.#window = { reset: now + DAY, accepted: 0 };
    const window = this.#window;
    const pending = this.#pendingByIp.get(ip) ?? 0;
    if (this.#pending >= MAX_PENDING || pending >= MAX_PENDING_PER_IP) return 'busy';
    if (window.accepted + this.#pending >= this.env.proofsDailyLimit) return this.#pending ? 'busy' : 'budget';
    // Limit even upstream failures per client. Keep these attempts separate from site deliveries.
    const share = Math.max(1, Math.floor(this.env.proofsDailyLimit / 20));
    if (!this.limiter.take('proof:attempt:' + ip, share, DAY)) return 'limit';
    this.#pending++;
    this.#pendingByIp.set(ip, pending + 1);
    let settled = false;
    return (accepted) => {
      if (settled) return;
      settled = true;
      this.#pending--;
      const remaining = this.#pendingByIp.get(ip)! - 1;
      if (remaining === 0) this.#pendingByIp.delete(ip);
      else this.#pendingByIp.set(ip, remaining);
      if (accepted) window.accepted++;
    };
  }
}
