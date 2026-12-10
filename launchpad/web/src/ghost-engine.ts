/**
 * The GHOST engine, as a page asks this site for it, and what the page does
 * with numbers, words and what it keeps.
 *
 * The site passes on what a market is shown to be worth and what an order
 * would get against what is shown. Amounts travel as text and are whole
 * numbers here: lamports, and base units of a token.
 *
 * Nothing in this file needs a browser: the wallet and the ledger of a page
 * are in `ghost-engine-wallet.ts`.
 */
import type { Address } from '@solana/kit';
import type { ShieldedAddress } from '@heliuslabs/spr/keypair';
import { type EngineLedger, type Fate, FlowError, HISTORY_PAGE, type KeptTerms, type MarketNote, type Paid } from '../../shared/src/ghost-engine/flows.js';
import { type MarketAddress, type OrderTerms, orderHash, publicOrderNote } from '../../shared/src/ghost-engine/order.js';
import { GRADUATION_VALUATION, PRICE_UNIT, SUPPLY, type Phase, type Side } from '../../shared/src/ghost-engine/profile.js';
import { EngineUnavailable, type Estimate, type ShownMarket, engineSite } from '../../shared/src/ghost-engine/site.js';

export { EngineUnavailable, mintHex } from '../../shared/src/ghost-engine/site.js';
export type { Estimate, ShownMarket } from '../../shared/src/ghost-engine/site.js';

/** This site's routes to the engine, from a page of this site. */
export const site = engineSite({ baseUrl: '/api/ghost-engine' });

export function showMarket(mint: string): Promise<ShownMarket> {
  return site.market(mint);
}

export function estimate(mint: string, side: Side, amount: bigint): Promise<Estimate> {
  return site.quote(mint, side, amount);
}

/** An amount of whole units with so many decimals, as text, without rounding through a floating point number. */
export function units(amount: bigint, decimals: number, shown = decimals): string {
  const scale = 10n ** BigInt(decimals);
  const fraction = (amount % scale).toString().padStart(decimals, '0').slice(0, shown).replace(/0+$/, '');
  const head = (amount / scale).toString().replace(/\B(?=(\d{3})+(?!\d))/g, ',');
  return fraction ? `${head}.${fraction}` : head;
}

/** What somebody typed as an amount with so many decimals, as a whole number of the smallest unit. `null` for what is none. */
export function typed(text: string, decimals: number): bigint | null {
  const match = /^(\d{1,12})(?:\.(\d*))?$/.exec(text.trim().replace(/,/g, ''));
  if (!match) return null;
  const fraction = match[2] ?? '';
  if (fraction.length > decimals) return null;
  const value = BigInt(match[1] ?? '0') * 10n ** BigInt(decimals) + BigInt(fraction.padEnd(decimals, '0') || '0');
  return value > 0n ? value : null;
}

/** The decimals of every GHOST market's token: a thousand million tokens are the whole supply. */
export const TOKEN_DECIMALS = 6;

/** The price of one token in lamports, as a view shows it. */
export function lamportsPerToken(valuation: bigint): bigint {
  return (valuation * 10n ** BigInt(TOKEN_DECIMALS)) / SUPPLY;
}

/** How a view reads in words. */
export function phaseWords(phase: Phase): string {
  return phase === 'curve' ? `On its curve, up to ${units(GRADUATION_VALUATION, 9)} SOL` : 'A pool: the curve is complete';
}

/**
 * The price of one token in SOL, as a view shows it, as text: the valuation
 * of the whole supply over the supply, to twelve decimals. A token costs a
 * few hundred-millionths of a SOL, so whole lamports say too little.
 */
export function priceOfOneToken(valuation: bigint): string {
  return units((valuation * 10n ** BigInt(TOKEN_DECIMALS + 9)) / SUPPLY, 18, 12);
}

/**
 * An order's limit as the price of one token in SOL, as text, to twelve
 * decimals. A limit is lamports for a base unit, times a million million.
 */
export function limitOfOneToken(limit: bigint): string {
  return units((limit * 10n ** BigInt(TOKEN_DECIMALS + 9)) / PRICE_UNIT, 18, 12);
}

/** How far an order may be filled from its estimate, in hundredths of a percent: what a page offers, the second by default. */
export const TOLERANCES_BPS = [100, 300, 500, 1_000] as const;
/** For how many slots an order may be filled: what a page offers, the second by default. A slot is about four tenths of a second. */
export const GOOD_FOR_SLOTS = [150n, 750n, 9_000n] as const;

/** For how long an order of so many slots may be filled, in words. */
export function goodForWords(slots: bigint): string {
  const seconds = Number(slots) * 0.4;
  if (seconds < 90) return 'about a minute';
  if (seconds < 3_000) return `about ${Math.round(seconds / 60)} minutes`;
  return seconds < 5_400 ? 'about an hour' : `about ${Math.round(seconds / 3_600)} hours`;
}

/** Why something a page tried did not get through, as a sentence for whoever tried. */
export function whyNot(error: unknown): string {
  if (error instanceof FlowError) {
    const more = error.said && error.code !== 'BAD_FORM' ? ` (${error.said.slice(0, 160)})` : '';
    return `${error.message}${more}`;
  }
  if (error instanceof EngineUnavailable) {
    if (error.code === 'ENGINE_NOT_CONNECTED') return 'The GHOST engine is not connected to this site.';
    if (error.code === 'RATE_LIMIT') return 'Asked too often. Wait a minute.';
    return 'The GHOST engine did not answer.';
  }
  return error instanceof Error && error.message ? error.message : 'That did not work.';
}

/* ------------------------------------------------------------------ */
/* What a market paid a wallet                                         */
/* ------------------------------------------------------------------ */

/** A note a market paid, as a line of a list. `mint` is the market's token: a market pays in its token and in SOL. */
export function noteWords(note: Pick<MarketNote, 'asset' | 'amount' | 'slot' | 'spent' | 'paidBack'>, mint: string): string {
  const what = note.asset === mint ? `${units(note.amount, TOKEN_DECIMALS)} tokens` : `${units(note.amount, 9)} SOL`;
  // An order paid back is no payment: it is what the order held, come back whole because nobody filled it.
  const how = note.paidBack ? `paid back in slot ${note.slot}: an order of yours that was not filled` : `paid in slot ${note.slot}`;
  return `${what}, ${how}${note.spent ? ', spent since' : ''}`;
}

/** How much of a market's history a reading covered, in words. */
export function readWords(got: Pick<Paid, 'transactions' | 'tried' | 'more'>): string {
  const transactions = got.transactions === 1 ? 'One transaction' : `${got.transactions} transactions`;
  const outputs = got.tried === 1 ? 'one output' : `${got.tried} outputs`;
  return `${transactions} of this market, ${outputs} tried${got.more ? '. Older transactions of this market, if there are any, were not read' : ''}`;
}

/** What a reading came to, as a sentence for whoever asked. */
export function paidWords(got: Pick<Paid, 'notes' | 'more'>): string {
  const unspent = got.notes.filter((note) => !note.spent).length;
  if (got.notes.length === 0) return got.more ? 'None of what was read is yours. Older transactions of this market, if there are any, were not read.' : 'This market has paid this wallet nothing.';
  const held = unspent === 0 ? (got.notes.length === 1 ? 'It was spent' : 'All of them were spent') : unspent === got.notes.length ? (unspent === 1 ? 'It is unspent' : 'All of them are unspent') : `${unspent} of them ${unspent === 1 ? 'is' : 'are'} unspent`;
  return `${got.notes.length === 1 ? 'One note' : `${got.notes.length} notes`} of yours. ${held}, as far as the transactions that were read go.`;
}

/** How many transactions of a market one look at the ledger reads at most. */
export const PAID_PAGES = 5;
export const PAID_TRANSACTIONS = PAID_PAGES * HISTORY_PAGE;

/* ------------------------------------------------------------------ */
/* What a browser keeps                                                */
/* ------------------------------------------------------------------ */

/**
 * An order as the browser that made it keeps it. Nothing here is secret
 * from its maker, and all of it is needed to have the order paid back if it
 * is not filled: the terms, and the blinding of its note.
 */
export interface KeptOrder {
  readonly mint: string;
  readonly signature: string;
  readonly orderHash: string;
  readonly lamports: string;
  readonly limit: string;
  readonly lastSlot: string;
  readonly nonce: string;
  readonly blinding: string;
  readonly madeAt: number;
}

/** Where things are kept: a browser's own storage, or what a test hands in. */
export interface Keeps {
  getItem(key: string): string | null;
  setItem(key: string, value: string): void;
}

const ORDERS = 'ghost-engine:orders:';
const TEXT = /^[0-9A-Za-z]{1,128}$/;

/** The orders a wallet made in this browser, the newest first. What is kept and cannot be read is left out. */
export function keptOrders(keeps: Keeps, wallet: string): KeptOrder[] {
  let raw: unknown;
  try {
    raw = JSON.parse(keeps.getItem(ORDERS + wallet) ?? '[]');
  } catch {
    return [];
  }
  if (!Array.isArray(raw)) return [];
  const text = (v: unknown): v is string => typeof v === 'string' && TEXT.test(v);
  return raw.filter((o): o is KeptOrder => {
    const r = o as Record<string, unknown> | null;
    return typeof r === 'object' && r !== null && ['mint', 'signature', 'orderHash', 'lamports', 'limit', 'lastSlot', 'nonce', 'blinding'].every((k) => text(r[k])) && typeof r['madeAt'] === 'number';
  });
}

/** Keeps one more order of a wallet: the newest first, the last two hundred. */
export function keepOrder(keeps: Keeps, wallet: string, order: KeptOrder): void {
  const all = [order, ...keptOrders(keeps, wallet).filter((o) => o.signature !== order.signature)].slice(0, 200);
  keeps.setItem(ORDERS + wallet, JSON.stringify(all));
}

/* ------------------------------------------------------------------ */
/* What became of an order                                             */
/* ------------------------------------------------------------------ */

const HEX = /^([0-9a-f]{2})*$/;
const bytesOf = (text: string): Uint8Array | null => (HEX.test(text) ? Uint8Array.from(text.match(/../g) ?? [], (pair) => Number.parseInt(pair, 16)) : null);
const hexOf = (bytes: Uint8Array): string => Array.from(bytes, (byte) => byte.toString(16).padStart(2, '0')).join('');

/**
 * What it takes to learn what became of an order this browser kept: its
 * terms, and the commitment of its note, made again from the lamports, the
 * terms and the blinding that were kept. `pay` is the shielded address of
 * the wallet that made the order, and `market` the market's address at this
 * engine. `null` where what was kept is not an order of that wallet: its
 * terms then do not make the hash that was kept with it.
 */
export function keptTerms(order: KeptOrder, program: Address, market: MarketAddress, pay: ShieldedAddress): KeptTerms | null {
  const blinding = bytesOf(order.blinding);
  if (blinding === null || !/^[0-9]{1,20}$/.test(order.limit) || !/^[0-9]{1,20}$/.test(order.lastSlot) || !/^[0-9]{1,20}$/.test(order.nonce) || !/^[0-9]{1,20}$/.test(order.lamports)) return null;
  // What this page makes is a public order, and a public order is a purchase.
  const terms: OrderTerms = { side: 'buy', limit: BigInt(order.limit), lastSlot: BigInt(order.lastSlot), nonce: BigInt(order.nonce), pay };
  try {
    if (hexOf(orderHash(terms)) !== order.orderHash) return null;
    return { terms, note: publicOrderNote(program, { market, terms, lamports: BigInt(order.lamports), blinding }) };
  } catch {
    return null;
  }
}

/**
 * What became of an order, as the end of its line in the list. `more`: the
 * reading stopped before it had read the market's whole history, so an order
 * that reads as not paid may have been paid before that.
 */
export function fateWords(fate: Fate | null, more: boolean): string {
  if (fate === null) return 'what became of it cannot be told from what this browser kept';
  if (fate.state === 'filled') return `filled in slot ${fate.slot}`;
  if (fate.state === 'paid_back') return `not filled, and paid back in slot ${fate.slot}`;
  if (more) return 'not paid in what was read of this market; older transactions, if there are any, were not read';
  return fate.state === 'waiting' ? 'waiting: it can still be filled' : 'not filled, and its last slot has passed: it is paid back when the service next has nothing else to do';
}

/**
 * A ledger that is asked for each page of a history and for each
 * transaction once, however often a look at it asks: what a market paid a
 * wallet and what became of its orders are read from the same transactions.
 * It remembers for as long as it is held, which is one look: a transaction
 * that is confirmed does not change, a history does.
 */
export function remembering(ledger: EngineLedger): EngineLedger {
  const pages = new Map<string, ReturnType<EngineLedger['history']>>();
  const transactions = new Map<string, ReturnType<EngineLedger['transaction']>>();
  // What could not be had is asked for again: only an answer is remembered.
  const once = <T>(kept: Map<string, Promise<T>>, key: string, ask: () => Promise<T>): Promise<T> => {
    const had = kept.get(key);
    if (had !== undefined) return had;
    const asked = ask();
    kept.set(key, asked);
    asked.catch(() => kept.delete(key));
    return asked;
  };
  return {
    ...ledger,
    history: (address, limit, before) => once(pages, `${address} ${limit} ${before ?? ''}`, () => ledger.history(address, limit, before)),
    transaction: (signature) => once(transactions, signature, () => ledger.transaction(signature)),
  };
}
