import { isAddress, isSignature } from '@solana/kit';
import { PROVING_KEY_SHA256S } from '@heliuslabs/spr/internal';

// Local weights for the shared Rings credential. A provider-side cap remains
// necessary across replicas and process restarts. No wallet data is retained.
const DEFAULTS = {
  clientMinute: 1_200, clientDay: 120_000,
  providerMinute: 12_000, providerDay: 1_000_000,
};
const MAX_CLIENTS = 65_536;
const KiB = 1024;
const PAGE = ['paginationToken', 'limit', 'filters', 'minContextSlot'];
const BOUNDS = ['gt', 'gte', 'lt', 'lte'];
type Dict = Record<string, unknown>;

function object(value: unknown): value is Dict {
  return value !== null && typeof value === 'object' && !Array.isArray(value);
}
function fields(params: Dict, names: string[]) {
  return Object.keys(params).every(name => names.includes(name));
}
function slot(value: unknown): value is number {
  return typeof value === 'number' && Number.isSafeInteger(value) && value >= 0;
}
function hash(value: unknown): boolean {
  return typeof value === 'string' && value.length <= 44 && isAddress(value);
}
function hashes(value: unknown, max: number, allowEmpty = false): value is string[] {
  return Array.isArray(value) && (allowEmpty || value.length > 0) && value.length <= max && value.every(hash);
}
function signature(value: unknown): boolean {
  return typeof value === 'string' && value.length <= 88 && isSignature(value);
}
function controls(p: Dict): number {
  const limit = p.limit === undefined ? 1000 : p.limit;
  if (!slot(limit) || limit < 1 || limit > 1000) return 0;
  if (p.minContextSlot !== undefined && !slot(p.minContextSlot)) return 0;
  if (p.filters !== undefined) {
    if (!object(p.filters) || !fields(p.filters, ['slot'])) return 0;
    const bounds = p.filters.slot;
    if (!object(bounds) || !fields(bounds, BOUNDS) || !Object.values(bounds).every(slot)) return 0;
  }
  if (p.paginationToken !== undefined) {
    if (typeof p.paginationToken !== 'string' || p.paginationToken.length > 112) return 0;
    const match = /^1:(0|[1-9][0-9]{0,19}):([1-9A-HJ-NP-Za-km-z]{64,88})$/.exec(p.paginationToken);
    if (!match || BigInt(match[1]!) > 0xffffffffffffffffn || !signature(match[2])) return 0;
  }
  return Math.ceil(limit / 100);
}

// Both pinned SDKs use 64-entry wallet chunks, 1,000-row pages and at
// most 100 owners. Bound the work even when a client omits the page size.
function indexerUnits(route: string, p: Dict): number {
  switch (route) {
    case '/getShieldedTransactionsBySignature':
      return fields(p, ['txSignature']) && signature(p.txSignature) ? 2 : 0;
    case '/getUserRecords':
      return fields(p, ['owners']) && hashes(p.owners, 100) ? 1 + Math.ceil(p.owners.length / 4) : 0;
    case '/getMerkleProofs':
    case '/getNonInclusionProofs':
      return fields(p, ['treeAccount', 'leaves']) && hash(p.treeAccount) && hashes(p.leaves, 128)
        ? 2 + p.leaves.length : 0;
    case '/getEncryptedUtxosByTags':
    case '/getShieldedTransactionsByTags': {
      if (!fields(p, ['tags', 'ringProgramId', ...PAGE]) ||
          (p.ringProgramId !== undefined && !hash(p.ringProgramId)) ||
          !hashes(p.tags, 128, p.ringProgramId !== undefined)) return 0;
      const page = controls(p);
      // A ring-only lookup can cover the entire ring.
      return page && (2 + page + (p.tags.length ? Math.ceil(p.tags.length / 4) : 32));
    }
    case '/getShieldedTransactionsByNullifiers': {
      if (!fields(p, ['nullifiers', ...PAGE]) || !hashes(p.nullifiers, 128)) return 0;
      const page = controls(p);
      return page && (2 + page + Math.ceil(p.nullifiers.length / 4));
    }
    default: return 0;
  }
}

interface Charge { units: number; body: Buffer | undefined }
function weigh(route: string, body?: Buffer): Charge | undefined {
  if (body === undefined) {
    if (route === '/health') return { units: 1, body };
    if (route === '/attestation' || route === '/proving-keys') return { units: 4, body };
  }
  const proof = /^\/prove\/((?:transfer|merge)_[a-z0-9_]{1,80})(\/indexed|\/status)?$/.exec(route);
  if (proof && Object.hasOwn(PROVING_KEY_SHA256S, proof[1] + '.key')) {
    if (proof[2] === '/status') return body === undefined ? { units: 1, body } : undefined;
    // The separate permit, envelope and proof delivery limits still apply.
    if (!body || body.length <= 16 || body.length > 4096 * KiB) return;
    return { units: 16 + Math.ceil(body.length / (32 * KiB)), body };
  }
  if (!body || body.length > 128 * KiB) return;
  let call: unknown;
  try { call = JSON.parse(body.toString('utf8')); } catch { return; }
  if (!object(call) || !fields(call, ['jsonrpc', 'id', 'method', 'params']) ||
      call.jsonrpc !== '2.0' || call.method !== route.slice(1) || !object(call.params) ||
      !(slot(call.id) || (typeof call.id === 'string' && /^[A-Za-z0-9_.:-]{1,64}$/.test(call.id)))) return;
  const cost = indexerUnits(route, call.params);
  if (!cost) return;
  // Forward the same shape that was charged. Nothing else from the original
  // envelope (including repeated JSON keys) reaches the provider.
  return { units: cost + Math.ceil(body.length / (4 * KiB)), body: Buffer.from(JSON.stringify(call)) };
}

interface Usage { minute: number; minuteUnits: number; dayUnits: number }
type Admission = { status: 'invalid' | 'provider' | 'client' } | { status: 'ok'; body: Buffer | undefined };

export class SprBudget {
  readonly #limits: typeof DEFAULTS;
  readonly #clients = new Map<string, Usage>();
  #day = -1;
  #provider: Usage = { minute: -1, minuteUnits: 0, dayUnits: 0 };

  constructor(limits: Partial<typeof DEFAULTS> = {}) {
    this.#limits = { ...DEFAULTS, ...limits };
    if (!Object.values(this.#limits).every(n => Number.isSafeInteger(n) && n > 0)) throw Error('Invalid SPR limits');
  }

  /** Charge atomically before fetch. Upstream errors and disconnects still cost units. */
  take(ip: string, route: string, body?: Buffer): Admission {
    const charge = weigh(route, body);
    if (!charge) return { status: 'invalid' };
    const minute = Math.floor(Date.now() / 60_000), day = Math.floor(minute / 1440);
    if (day > this.#day) {
      this.#clients.clear();
      this.#provider = { minute, minuteUnits: 0, dayUnits: 0 };
      this.#day = day;
    }
    if (day < this.#day || minute < this.#provider.minute) return { status: 'provider' };
    const next = (prior?: Usage): Usage => ({
      minute, minuteUnits: (prior?.minute === minute ? prior.minuteUnits : 0) + charge.units,
      dayUnits: (prior?.dayUnits ?? 0) + charge.units,
    });
    const existing = this.#clients.get(ip);
    const client = next(existing), provider = next(this.#provider);
    if (client.minuteUnits > this.#limits.clientMinute || client.dayUnits > this.#limits.clientDay) {
      return { status: 'client' };
    }
    if (provider.minuteUnits > this.#limits.providerMinute || provider.dayUnits > this.#limits.providerDay ||
        (!existing && this.#clients.size >= MAX_CLIENTS)) return { status: 'provider' };
    this.#clients.set(ip, client);
    this.#provider = provider;
    return { status: 'ok', body: charge.body };
  }
}
