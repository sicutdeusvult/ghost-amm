/** Per-process limits on work sent through one credentialed browser RPC relay.
 * Units are local admission weights. Counts restart with the process, so a
 * provider-side spending cap is still needed across redeploys and replicas.
 */
const DEFAULTS = {
  clientMinute: 600, clientDay: 60_000,
  providerMinute: 6_000, providerDay: 1_000_000,
};
const MAX_CLIENTS = 65_536;
const MINUTE = 60_000;
const DAY = MINUTE * 1440;

function object(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}
function text(value: unknown, max: number): value is string {
  return typeof value === 'string' && value.length > 0 && value.length <= max;
}
function list(value: unknown, max: number, width: number): value is string[] {
  return Array.isArray(value) && value.length > 0 && value.length <= max &&
    value.every(item => text(item, width));
}

// checkCall owns the method allowlist, exact scan shapes and history permission.
// Bound the variable work here before making a single quota decision for the batch.
function units(call: unknown, grouped: boolean): number {
  if (!object(call) || typeof call.method !== 'string') return 0;
  const p = call.params === undefined ? [] : call.params;
  if (!Array.isArray(p) || p.length > 3) return 0;
  const [first, options] = p;
  const config = options === undefined ? {} : options;
  switch (call.method) {
    case 'sendTransaction':
    case 'simulateTransaction': {
      // Enough encoded bytes for an 8 KiB packet. Browser sends use maxRetries 0.
      if (grouped || p.length > 2 || !text(first, 12_288) || !object(config)) return 0;
      const retries = config.maxRetries;
      if (retries !== undefined && (typeof retries !== 'number' || !Number.isInteger(retries) ||
        retries < 0 || retries > 5)) return 0;
      const accounts = config.accounts;
      if (accounts !== undefined && (!object(accounts) || !list(accounts.addresses, 32, 44))) return 0;
      return call.method === 'simulateTransaction' ? 8 : 4 + (retries ?? 0);
    }
    case 'getMultipleAccounts':
      return !grouped && p.length <= 2 && list(first, 100, 44) ? 2 + Math.ceil(first.length / 4) : 0;
    case 'getSignatureStatuses':
      if (!list(first, 256, 88) || p.length > 2 || !object(config)) return 0;
      return (config.searchTransactionHistory ? 1 : 0) + Math.ceil(first.length / 8);
    case 'getSignaturesForAddress':
      if (grouped || !text(first, 44) || p.length !== 2 || !object(config)) return 0;
      return typeof config.limit === 'number' && Number.isInteger(config.limit) &&
        config.limit >= 1 && config.limit <= 10 ? 2 + config.limit : 0;
    case 'getTransaction':
      return !grouped && p.length <= 2 && text(first, 88) ? 6 : 0;
    case 'getTokenAccountsByOwner':
      return !grouped && text(first, 44) && object(options) &&
        (text(options.mint, 44) || text(options.programId, 44)) ? 8 : 0;
    case 'getProgramAccounts':
    case 'getTokenLargestAccounts':
      return grouped ? 0 : 8;
    case 'getPriorityFeeEstimate':
      if (grouped || p.length !== 1 || !object(first)) return 0;
      if (first.transaction !== undefined && !text(first.transaction, 12_288)) return 0;
      if (first.accountKeys !== undefined && !list(first.accountKeys, 128, 44)) return 0;
      return first.transaction || first.accountKeys ? 4 : 0;
    case 'getRecentPrioritizationFees':
      return p.length === 0 || (p.length === 1 && Array.isArray(first) &&
        (first.length === 0 || list(first, 128, 44))) ? 4 : 0;
    case 'getFeeForMessage':
      return p.length <= 2 && text(first, 12_288) ? 2 : 0;
    default:
      return 1;
  }
}

interface Usage { minute: number; minuteUnits: number; dayUnits: number }
type Admission = 'ok' | 'invalid' | 'client' | 'provider';

export class RpcBudget {
  readonly #limits: typeof DEFAULTS;
  readonly #clients = new Map<string, Usage>();
  #day = -1;
  #provider: Usage = { minute: -1, minuteUnits: 0, dayUnits: 0 };

  constructor(limits: Partial<typeof DEFAULTS> = {}) {
    this.#limits = { ...DEFAULTS, ...limits };
    if (!Object.values(this.#limits).every(n => Number.isSafeInteger(n) && n > 0)) throw Error('Invalid RPC limits');
  }

  /** No asynchronous gap, partial charge, or refund after provider dispatch. */
  take(ip: string, calls: readonly unknown[]): Admission {
    if (calls.length < 1 || calls.length > 40) return 'invalid';
    let cost = 0;
    for (const call of calls) {
      const weight = units(call, calls.length > 1);
      if (!weight) return 'invalid';
      cost += weight;
    }
    const now = Date.now(), minute = Math.floor(now / MINUTE), day = Math.floor(now / DAY);
    if (day > this.#day) {
      this.#clients.clear();
      this.#provider = { minute, minuteUnits: 0, dayUnits: 0 };
      this.#day = day;
    }
    // A clock correction must not grant an extra window.
    if (day < this.#day || minute < this.#provider.minute) return 'provider';
    const charged = (prev?: Usage): Usage => ({
      minute, minuteUnits: (prev?.minute === minute ? prev.minuteUnits : 0) + cost,
      dayUnits: (prev?.dayUnits ?? 0) + cost,
    });
    const existing = this.#clients.get(ip);
    const client = charged(existing);
    if (client.minuteUnits > this.#limits.clientMinute || client.dayUnits > this.#limits.clientDay) return 'client';
    const provider = charged(this.#provider);
    if (provider.minuteUnits > this.#limits.providerMinute || provider.dayUnits > this.#limits.providerDay ||
        (!existing && this.#clients.size >= MAX_CLIENTS)) return 'provider';
    this.#clients.set(ip, client);
    this.#provider = provider;
    return 'ok';
  }
}
