/**
 * Dollars on the pages. A volume, a market value or a balance is on the
 * ledger in SOL (or in the token it is priced in); the pages show it in
 * dollars at the price of SOL this site's server hands out (`/api/usd`: read
 * from Helius, and by Helius's own account up to ten minutes old). So a
 * figure in dollars is roughly what the SOL figure is worth now, never an
 * amount anybody pays or is paid: those stay in SOL.
 *
 * Where the server has no price, every function here answers null and the
 * page shows SOL as it did before. Nothing here touches a page, so all of it
 * can be tested.
 */

export interface Usd {
  /** Dollars for one SOL, or null where there is no price. */
  readonly solUsd: number | null;
  /** When the server read it, in seconds since 1970, or null. */
  readonly at: number | null;
}

export const NO_USD: Usd = Object.freeze({ solUsd: null, at: null });

/** Reads the server's answer. Anything that is not a price a SOL could cost is no price. */
export function readUsd(answer: unknown): Usd {
  if (typeof answer !== 'object' || answer === null) return NO_USD;
  const { solUsd, at } = answer as { solUsd?: unknown; at?: unknown };
  if (typeof solUsd !== 'number' || !Number.isFinite(solUsd) || solUsd < 0.01 || solUsd > 1_000_000) return NO_USD;
  return { solUsd, at: typeof at === 'number' && Number.isFinite(at) && at > 0 ? Math.floor(at) : null };
}

const UNITS: ReadonlyArray<readonly [number, string]> = [
  [1e12, 'T'],
  [1e9, 'B'],
  [1e6, 'M'],
  [1e3, 'K'],
];

function trimmed(text: string): string {
  return text.includes('.') ? text.replace(/0+$/, '').replace(/\.$/, '') : text;
}

/**
 * An amount of dollars as it is written on a page: three figures and a
 * letter from a thousand up ($18.8K, $1.25M), whole dollars from a hundred,
 * cents below that, and for less than a dollar as many places as show three
 * figures ($0.000419). "—" for what is not an amount.
 */
export function usdText(dollars: number): string {
  if (!Number.isFinite(dollars) || dollars < 0) return '—';
  if (dollars === 0) return '$0';
  for (let n = 0; n < UNITS.length; n += 1) {
    const [size, letter] = UNITS[n] as readonly [number, string];
    if (dollars < size) continue;
    const scaled = Number((dollars / size).toPrecision(3));
    // 999,999 is $1M, not $1000K.
    if (scaled >= 1000 && n > 0) return `$1${(UNITS[n - 1] as readonly [number, string])[1]}`;
    return `$${trimmed(scaled.toFixed(scaled >= 100 ? 0 : scaled >= 10 ? 1 : 2))}${letter}`;
  }
  if (dollars >= 999.5) return '$1K';
  if (dollars >= 100) return `$${Math.round(dollars)}`;
  if (dollars >= 1) return `$${dollars.toFixed(2)}`;
  const places = Math.min(14, 2 - Math.floor(Math.log10(dollars)));
  const text = trimmed(dollars.toFixed(places));
  return text === '0' ? '<$0.00000000000001' : `$${text}`;
}

/** Lamports as a number of SOL. Null for what is not an amount. */
export function solOf(lamports: bigint | string | number): number | null {
  try {
    const value = typeof lamports === 'bigint' ? lamports : typeof lamports === 'number' ? (Number.isFinite(lamports) ? BigInt(Math.trunc(lamports)) : null) : /^\d{1,30}$/.test(lamports) ? BigInt(lamports) : null;
    if (value === null || value < 0n) return null;
    return Number(value) / 1e9;
  } catch {
    return null;
  }
}

/** What an amount of lamports is worth in dollars, written out; null where there is no price or no amount. */
export function usdOfLamports(lamports: bigint | string | number, usd: Usd): string | null {
  const amount = solOf(lamports);
  if (usd.solUsd === null || amount === null) return null;
  return usdText(amount * usd.solUsd);
}

/** What a number of SOL written as a decimal ("418.62") is worth in dollars; null where there is no price or no number. */
export function usdOfSolText(solText: string, usd: Usd): string | null {
  if (usd.solUsd === null || !/^\d{1,24}(\.\d{1,24})?$/.test(solText)) return null;
  return usdText(Number(solText) * usd.solUsd);
}

/** What a token is priced in, as far as dollars go: SOL, or a coin that stands for a dollar. */
export interface PairLike {
  readonly symbol: string;
  readonly decimals: number;
}

/**
 * Dollars for an amount of the token a market is priced in: the amount
 * itself where that token stands for a dollar (USDC, USDT), the amount at
 * the price of SOL where it is SOL, and null for any other token or where
 * there is no price.
 */
export function dollarsOf(amount: number, pairSymbol: string, usd: Usd): number | null {
  if (!Number.isFinite(amount) || amount < 0) return null;
  if (pairSymbol === 'USDC' || pairSymbol === 'USDT') return amount;
  if (pairSymbol === 'SOL' && usd.solUsd !== null) return amount * usd.solUsd;
  return null;
}

/** Base units of a pair token (lamports, for SOL) in dollars, written out; null where they cannot be. */
export function usdOfUnits(units: bigint | string | number, pair: PairLike, usd: Usd): string | null {
  let value: bigint;
  try {
    value = typeof units === 'bigint' ? units : typeof units === 'number' ? BigInt(Math.trunc(units)) : /^\d{1,40}$/.test(units) ? BigInt(units) : -1n;
  } catch {
    return null;
  }
  if (value < 0n || !Number.isInteger(pair.decimals) || pair.decimals < 0 || pair.decimals > 18) return null;
  const dollars = dollarsOf(Number(value) / 10 ** pair.decimals, pair.symbol, usd);
  return dollars === null ? null : usdText(dollars);
}

/** A decimal number of a pair token ("418.62", "0.00000041862") in dollars, written out; null where it cannot be. */
export function usdOfDecimal(text: string, pairSymbol: string, usd: Usd): string | null {
  if (!/^\d{1,24}(\.\d{1,24})?$/.test(text)) return null;
  const dollars = dollarsOf(Number(text), pairSymbol, usd);
  return dollars === null ? null : usdText(dollars);
}

/** The words under a figure in dollars: what price it was worked out at. Empty where there is no price. */
export function usdNote(usd: Usd): string {
  return usd.solUsd === null ? '' : `In dollars at ${usdText(usd.solUsd)} a SOL, a price that can be minutes old.`;
}

/* ---------------- Asking the server ---------------- */

const ASK_AGAIN_MS = 120_000;
let kept: { readonly at: number; readonly value: Promise<Usd> } | null = null;

/**
 * The price, asked of this site's server at most once in two minutes on a
 * page. Never throws: a server that does not answer is a server without a price.
 */
export function askUsd(send: typeof fetch = (input, init) => fetch(input, init), baseUrl = '/api', now: () => number = Date.now): Promise<Usd> {
  if (kept && now() - kept.at < ASK_AGAIN_MS) return kept.value;
  const value = (async (): Promise<Usd> => {
    try {
      const response = await send(`${baseUrl.replace(/\/+$/, '')}/usd`, { headers: { accept: 'application/json' }, credentials: 'omit' });
      if (!response.ok) return NO_USD;
      return readUsd(await response.json());
    } catch {
      return NO_USD;
    }
  })();
  kept = { at: now(), value };
  return value;
}

/**
 * The price for a page that is about to write figures: the server's answer
 * when it comes within `wait` milliseconds, and no price otherwise, so a page
 * is never held up by it. The asking goes on, and the next call has the answer.
 */
export function askUsdSoon(wait = 1200, send?: typeof fetch, baseUrl?: string): Promise<Usd> {
  return Promise.race([askUsd(send, baseUrl), new Promise<Usd>((resolve) => setTimeout(() => resolve(NO_USD), wait))]);
}

/** Forgets the price that was asked for, so the next asking goes to the server. For tests. */
export function forgetUsd(): void {
  kept = null;
}
