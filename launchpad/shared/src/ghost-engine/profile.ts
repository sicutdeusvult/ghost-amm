/**
 * The launch profile of a GHOST market, in whole numbers.
 *
 * A market sells its whole supply along a curve until the curve is complete,
 * and from then on it is a pool of what the curve collected. This file is the
 * arithmetic of that, the same the market's proof relation checks and the
 * GHOST service fills by: floor prices, fees rounded up, the creator's share
 * rounded down. It is here so that a page can say what a number means, and so
 * that a quote can be checked. It decides nothing: a fill is what the service
 * proves and the program accepts.
 *
 * Every amount is a `bigint`: lamports for the quote side, base units of the
 * token for the base side. Nothing here rounds through a floating point
 * number.
 *
 * What the public may see of a market is a view, not its state: a valuation
 * that changes in steps and is rounded (see `MarketView`). The state a view
 * stands for is `stateOfView`. A quote made from it is an estimate.
 */

/** The whole supply of every market's token, in base units. All of it starts on the curve. */
export const SUPPLY = 1_000_000_000_000_000n;
/** What the whole supply is worth at the first price, in lamports: 30 SOL. */
export const START_VALUATION = 30_000_000_000n;
/** What the whole supply is worth when the curve is complete, in lamports: 420 SOL. */
export const GRADUATION_VALUATION = 420_000_000_000n;
/** How steep the curve is: a reserve counts thirteen times in the curve's product. */
export const STEEPNESS = 13n;
/** The lamports the curve has collected when it is complete. */
export const GRADUATION_QUOTE = 88_576_623_265n;
/** The creator's share of every fee: three tenths, rounded down. The platform gets the rest. */
export const CREATOR_SHARE = [3n, 10n] as const;
/** A market keeps one lamport it never pays out. */
export const DUST = 1n;
/** Prices are lamports per base unit, times this. */
export const PRICE_UNIT = 1_000_000_000_000n;
/** The fee a market may be created with, in hundredths of a percent: 2%, 3% or 4%. */
export const FEE_TIERS_BPS = [200, 300, 400] as const;
export type FeeTierBps = (typeof FEE_TIERS_BPS)[number];

export type Phase = 'curve' | 'pool';
export type Side = 'buy' | 'sell';

/** A market's state: its two reserves and the two fee ledgers, which are owed and not part of any price. */
export interface MarketState {
  /** Base units of the token the market holds. */
  readonly base: bigint;
  /** Lamports the market holds for its price. */
  readonly quote: bigint;
  /** Lamports of fees owed to the platform. */
  readonly platform: bigint;
  /** Lamports of fees owed to the creator. */
  readonly creator: bigint;
  readonly phase: Phase;
}

/** What the public is shown of a market: the valuation of the whole supply in lamports, rounded, as of a slot. */
export interface MarketView {
  readonly phase: Phase;
  readonly valuation: bigint;
}

/** What filling an order comes to. */
export interface Fill {
  /** What the order's maker is paid: base units for a buy, lamports for a sale. */
  readonly out: bigint;
  /** The fee, in lamports. */
  readonly fee: bigint;
  /** What of the order is given back: a buy that completes the curve takes no more than completes it. */
  readonly change: bigint;
  /** The creator's part of the fee. */
  readonly creatorPart: bigint;
  /** The price the order was filled at: the least limit a buy accepts, the greatest a sale accepts. */
  readonly price: bigint;
  /** Whether this fill completes the curve. */
  readonly graduates: boolean;
  /** The state after the fill. */
  readonly next: MarketState;
}

const U64 = (1n << 64n) - 1n;
const U128 = (1n << 128n) - 1n;
const fits = (v: bigint): boolean => v >= 0n && v <= U64;

/** The fee of an amount, rounded up. */
export function ceilFee(amount: bigint, bps: bigint): bigint {
  return (amount * bps + 9999n) / 10000n;
}

/**
 * The two sides of the product a state's price is taken from, and the factor
 * a reserve counts with: on the curve thirteen times the reserve plus a
 * constant, in the pool the reserve itself.
 */
export function sides(base: bigint, quote: bigint, phase: Phase): readonly [bigint, bigint, bigint] {
  return phase === 'curve' ? [STEEPNESS * base + SUPPLY, STEEPNESS * quote + GRADUATION_VALUATION, STEEPNESS] : [base, quote, 1n];
}

/** The least payment whose amount after the fee is exactly `need`, if there is one. */
export function grossFor(need: bigint, bps: bigint): bigint | null {
  const guess = (need * 10000n + (10000n - bps) - 1n) / (10000n - bps);
  if (!fits(guess) || guess + 3n > U64) return null;
  for (let g = guess > 3n ? guess - 3n : 0n; g <= guess + 3n; g++) if (g - ceilFee(g, bps) === need) return g;
  return null;
}

/**
 * The fill of an order that holds `amount` (lamports for a buy, base units
 * for a sale) against a state. `limit` is the order's limit price: the most a
 * buy pays, the least a sale takes; left out, the order has none.
 *
 * `null` where the rules refuse the fill: the limit, an output of nothing, a
 * reserve emptied, a number that does not fit.
 */
export function fill(state: MarketState, bps: bigint, side: Side, amount: bigint, limit?: bigint): Fill | null {
  const buy = side === 'buy';
  if (amount <= 0n || !fits(amount)) return null;
  const bound = limit ?? (buy ? U64 : 0n);
  const pool = state.phase === 'pool';
  const [x, y, steps] = sides(state.base, state.quote, state.phase);
  let out: bigint, fee: bigint, base: bigint, quote: bigint, change: bigint, used: bigint;
  if (buy) {
    used = amount;
    if (!pool && amount - ceilFee(amount, bps) >= GRADUATION_QUOTE - state.quote) {
      const g = grossFor(GRADUATION_QUOTE - state.quote, bps);
      if (g === null) return null;
      used = g;
    }
    if (used > amount) return null;
    fee = ceilFee(used, bps);
    const net = used - fee;
    if (net <= 0n) return null;
    const den = y + steps * net;
    if (!fits(den)) return null;
    const q = (x * net) / den;
    if (!fits(q)) return null;
    if (used * PRICE_UNIT > bound * q) return null;
    out = q;
    base = state.base - q;
    quote = state.quote + net;
    change = amount - used;
  } else {
    used = amount;
    const den = x + steps * amount;
    if (!fits(den)) return null;
    const q = (y * amount) / den;
    if (!fits(q)) return null;
    fee = ceilFee(q, bps);
    out = q - fee;
    if (out < 0n) return null;
    if (out * PRICE_UNIT < bound * amount) return null;
    base = state.base + amount;
    quote = state.quote - q;
    change = 0n;
  }
  if (base < 0n || quote < 0n || !fits(base) || !fits(quote)) return null;
  if (out === 0n || base === 0n || (pool && quote === 0n) || (!pool && quote > GRADUATION_QUOTE)) return null;
  const creatorPart = (fee * CREATOR_SHARE[0]) / CREATOR_SHARE[1];
  const graduates = buy && !pool && quote === GRADUATION_QUOTE;
  if (change > 0n && !graduates) return null;
  const platform = state.platform + (fee - creatorPart);
  const creator = state.creator + creatorPart;
  if (!fits(platform) || !fits(creator) || !fits(quote + platform + creator + DUST)) return null;
  const [nx, ny] = sides(base, quote, state.phase);
  if (nx * ny > U128 || nx * ny < x * y) return null;
  const price = buy ? (used * PRICE_UNIT + out - 1n) / out : (out * PRICE_UNIT) / amount;
  if (!fits(price)) return null;
  return { out, fee, change, creatorPart, price, graduates, next: { base, quote, platform, creator, phase: graduates ? 'pool' : state.phase } };
}

/** The state every market is opened in: the whole supply on the curve, nothing collected. */
export function openingState(): MarketState {
  return { base: SUPPLY, quote: 0n, platform: 0n, creator: 0n, phase: 'curve' };
}

/** What the whole supply is worth at a state's price, in lamports. */
export function valuationOf(state: MarketState): bigint {
  const [x, y] = sides(state.base, state.quote, state.phase);
  return x === 0n ? 0n : (y * SUPPLY) / x;
}

/** A valuation rounded down to so many digits. No digits: the valuation as it is. */
export function roundedDown(valuation: bigint, digits: number): bigint {
  if (digits <= 0) return valuation;
  let unit = 1n;
  while (valuation / unit >= 10n ** BigInt(digits)) unit *= 10n;
  return valuation - (valuation % unit);
}

/** The whole root of a number that is not negative. */
export function wholeRoot(n: bigint): bigint {
  if (n < 0n) throw new RangeError('no root of a negative number');
  if (n < 2n) return n;
  let x = 1n << BigInt((n.toString(2).length + 1) >> 1);
  for (;;) {
    const y = (x + n / x) >> 1n;
    if (y >= x) return x;
    x = y;
  }
}

/**
 * The state a view stands for. On the curve: the point of the curve's
 * product at which the price values the supply so. In the pool: the point of
 * the product the pool began with when the curve was complete. No fee ledger
 * is in it, and nothing of any trade: only the digits of the view.
 */
export function stateOfView(view: MarketView): MarketState {
  const product = (STEEPNESS + 1n) * SUPPLY * GRADUATION_VALUATION;
  const small = (v: bigint): bigint => (v > U64 ? U64 : v);
  if (view.phase === 'curve') {
    const root = wholeRoot(view.valuation * (STEEPNESS + 1n) * GRADUATION_VALUATION);
    const y = root > GRADUATION_VALUATION ? root : GRADUATION_VALUATION;
    const x0 = product / y;
    const x = x0 > SUPPLY ? x0 : SUPPLY;
    return { base: small((x - SUPPLY) / STEEPNESS), quote: small((y - GRADUATION_VALUATION) / STEEPNESS), platform: 0n, creator: 0n, phase: 'curve' };
  }
  const complete = STEEPNESS * GRADUATION_QUOTE + GRADUATION_VALUATION;
  const left0 = product / complete;
  const left = ((left0 > SUPPLY ? left0 : SUPPLY) - SUPPLY) / STEEPNESS;
  const pool = left * GRADUATION_QUOTE;
  const quote = wholeRoot((view.valuation * pool) / SUPPLY);
  const base = quote === 0n ? pool : pool / quote;
  return { base: small(base), quote: small(quote), platform: 0n, creator: 0n, phase: 'pool' };
}

/** A quote as the GHOST service gives it, or why it gives none. */
export type Quote =
  | { readonly quoted: true; readonly out: bigint; readonly fee: bigint; readonly price: bigint; readonly change: bigint; readonly graduates: boolean }
  | { readonly quoted: false; readonly why: 'not_fillable' | 'too_small' };

/**
 * What the service answers when it is asked for a quote and shows this view:
 * the fill of an order without a limit against the state the view stands
 * for. `leastFee` is the least fee the service works for, in lamports: an
 * order whose fill would pay less is left alone.
 */
export function quoteOfView(view: MarketView, bps: bigint, side: Side, amount: bigint, leastFee: bigint): Quote {
  const f = fill(stateOfView(view), bps, side, amount);
  if (f === null) return { quoted: false, why: 'not_fillable' };
  if (f.fee < leastFee) return { quoted: false, why: 'too_small' };
  return { quoted: true, out: f.out, fee: f.fee, price: f.price, change: f.change, graduates: f.graduates };
}

/**
 * How far along its curve a market is shown to be, from 0 to 1: the lamports
 * the curve of the view has collected, of those that complete it. 1 for a
 * pool. It is as coarse as the view.
 */
export function curveProgress(view: MarketView): number {
  if (view.phase === 'pool') return 1;
  const collected = stateOfView(view).quote;
  const parts = (collected * 10_000n) / GRADUATION_QUOTE;
  return Math.min(1, Number(parts) / 10_000);
}

/** The price of one whole token in lamports, for a token with so many decimals, as a view shows it. */
export function lamportsPerToken(view: MarketView, decimals: number): bigint {
  return (view.valuation * 10n ** BigInt(decimals)) / SUPPLY;
}
