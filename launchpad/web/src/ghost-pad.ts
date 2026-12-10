/**
 * The front page as a launchpad: what a card of a token is made of, how
 * the cards are ordered, picked and counted, and how a curve is drawn.
 *
 * A market of the engine is shown in steps: what the service says it is
 * worth moves a step at a time, and is rounded. So a card draws the curve as
 * steps too, twenty of them, and lights one for each twentieth of the curve
 * that is complete. Nothing here is finer than what the service shows.
 *
 * What a card cannot show is left out, not made up: the engine publishes no
 * history of a market's price, no count of its trades and no volume, so a
 * card of an engine market has no chart of a day, no change and no volume.
 * A token from before the engine keeps the figures this site has of it.
 *
 * Nothing in this file needs a browser.
 */
import { type Address, address, getAddressEncoder } from '@solana/kit';
import { EngineUnavailable, VIEWS_A_QUESTION } from '../../shared/src/ghost-engine/site.js';
import { type Usd, usdText } from './usd.js';

/** Where a token stands: its market created and not opened yet, on its curve, or a pool. */
export type CardState = 'created' | 'curve' | 'pool';

/** One token of the front page. Its texts are what a creator typed: a page puts them in as text. */
export interface PadCard {
  readonly mint: string;
  readonly symbol: string;
  readonly name: string;
  /** A market of the engine, or a token launched before the engine that this site still shows. */
  readonly kind: 'engine' | 'kept';
  readonly state: CardState;
  /** The slot the market was created in. Null for a kept token: it is older than every market of the engine. */
  readonly created: bigint | null;
  /** What the whole supply is worth, in SOL. Null where this page has no figure. */
  readonly worthSol: number | null;
  /** How much of its curve is complete, from 0 to 1. Null where this page has no figure. */
  readonly progress: number | null;
}

export type PadSort = 'new' | 'value' | 'curve';
export type PadFilter = 'all' | 'curve' | 'pool';

export const PAD_SORTS: readonly PadSort[] = ['new', 'value', 'curve'];
export const PAD_FILTERS: readonly PadFilter[] = ['all', 'curve', 'pool'];

/** How many steps a curve is drawn in. */
export const METER_STEPS = 20;
/** How many cards the page shows before it is asked for more, and how many more it shows each time. */
export const CARDS_A_TIME = 12;
/** For how many markets a page asks this site what the service shows them to be worth: the newest ones, which is two questions at most. */
export const MOST_VIEWS = 48;

export function readSort(value: unknown): PadSort {
  return PAD_SORTS.find((sort) => sort === value) ?? 'new';
}

export function readFilter(value: unknown): PadFilter {
  return PAD_FILTERS.find((filter) => filter === value) ?? 'all';
}

/** How many of the steps are lit: all of them for a pool, none where nothing is known, one for each twentieth that is complete. */
export function meterSteps(card: Pick<PadCard, 'state' | 'progress'>): number {
  if (card.state === 'pool') return METER_STEPS;
  if (card.state !== 'curve' || card.progress === null || !Number.isFinite(card.progress)) return 0;
  return Math.max(0, Math.min(METER_STEPS, Math.floor(card.progress * METER_STEPS + 1e-9)));
}

/** A share of a curve in whole percent: 0.3078 is `31%`. */
export function percentWords(progress: number): string {
  return `${Math.round(Math.max(0, Math.min(1, progress)) * 100)}%`;
}

/** The words under a card's steps. */
export function meterWords(card: Pick<PadCard, 'state' | 'progress'>): string {
  if (card.state === 'pool') return 'Curve complete';
  if (card.state === 'created') return 'Not open yet';
  return card.progress === null || !Number.isFinite(card.progress) ? 'On its curve' : `Curve ${percentWords(card.progress)}`;
}

/** The short word on a card for where the token stands. */
export function badgeWords(state: CardState): string {
  return state === 'pool' ? 'Pool' : state === 'curve' ? 'Curve' : 'New';
}

/** An amount of SOL as a card writes it: four figures at most, no trailing zeros. */
export function solWords(sol: number): string {
  if (!Number.isFinite(sol) || sol < 0) return '—';
  if (sol >= 1000) return `${Math.round(sol).toLocaleString('en-US')} SOL`;
  const text = sol >= 100 ? sol.toFixed(1) : sol >= 1 ? sol.toFixed(2) : sol.toPrecision(3);
  return `${Number(text).toString()} SOL`;
}

/** What something is worth, as a page writes it: in dollars where this site has a price of SOL, in SOL where it has none. */
export function worthWords(worthSol: number | null, usd: Usd): string {
  if (worthSol === null || !Number.isFinite(worthSol) || worthSol < 0) return '—';
  return usd.solUsd === null ? solWords(worthSol) : usdText(worthSol * usd.solUsd);
}

/** Whether a card is one a search asks for: by a part of its name or symbol, whatever the case, or by a part of its address as written. */
export function matches(card: Pick<PadCard, 'mint' | 'symbol' | 'name'>, query: string): boolean {
  const asked = query.trim();
  if (asked === '') return true;
  const lower = asked.toLowerCase();
  return card.symbol.toLowerCase().includes(lower) || card.name.toLowerCase().includes(lower) || card.mint.includes(asked);
}

/** The cards a filter and a search leave. A market that is not open yet is neither on its curve nor a pool. */
export function pickCards<C extends PadCard>(cards: readonly C[], filter: PadFilter, query: string): C[] {
  return cards.filter((card) => (filter === 'all' || card.state === filter) && matches(card, query));
}

/** Newest first: a kept token before the engine's markets (it is the one this site vouches is its own), then by the slot of creation. */
function newest(a: PadCard, b: PadCard): number {
  if (a.kind !== b.kind) return a.kind === 'kept' ? -1 : 1;
  const [x, y] = [a.created ?? 0n, b.created ?? 0n];
  return x === y ? 0 : x > y ? -1 : 1;
}

/**
 * The cards in an order. `new`: newest first. `value`: what is worth most
 * first, and what has no figure last. `curve`: nearest to a pool first, so
 * the markets on their curves by how much of it is complete, then those
 * with no figure, then those not open yet, and the pools last. Cards that an
 * order cannot tell apart stay newest first.
 */
export function orderCards<C extends PadCard>(cards: readonly C[], sort: PadSort): C[] {
  const all = [...cards].sort(newest);
  if (sort === 'new') return all;
  if (sort === 'value') {
    const key = (card: PadCard): number => (card.worthSol === null || !Number.isFinite(card.worthSol) ? -1 : card.worthSol);
    return all.sort((a, b) => key(b) - key(a));
  }
  const rank = (card: PadCard): number => (card.state === 'curve' ? (card.progress === null || !Number.isFinite(card.progress) ? 1 : 0) : card.state === 'created' ? 2 : 3);
  return all.sort((a, b) => rank(a) - rank(b) || (rank(a) === 0 ? (b.progress ?? 0) - (a.progress ?? 0) : 0));
}

/** The four figures over the cards. */
export interface PadTiles {
  /** Every token: the kept ones, and every market of the engine, listed on this page or not. */
  readonly tokens: number;
  readonly onCurve: number;
  readonly inPool: number;
  /** What the tokens with a figure are worth together, in SOL. Null where none has one. */
  readonly worthSol: number | null;
  /** How many tokens that sum is of, and of how many that are open. */
  readonly valued: number;
  readonly open: number;
}

/** `engineCount` is how many markets the engine has: more than are listed, where there are more than a list holds. */
export function tilesOf(cards: readonly PadCard[], engineCount: number | null): PadTiles {
  const engine = cards.filter((card) => card.kind === 'engine').length;
  const open = cards.filter((card) => card.state !== 'created');
  const valued = open.filter((card) => card.worthSol !== null && Number.isFinite(card.worthSol));
  return {
    tokens: cards.length - engine + Math.max(engine, engineCount ?? 0),
    onCurve: cards.filter((card) => card.state === 'curve').length,
    inPool: cards.filter((card) => card.state === 'pool').length,
    worthSol: valued.length === 0 ? null : valued.reduce((sum, card) => sum + (card.worthSol ?? 0), 0),
    valued: valued.length,
    open: open.length,
  };
}

/** What stands under the sum where it is not of every open token. Empty where it is. */
export function valuedWords(tiles: Pick<PadTiles, 'valued' | 'open'>): string {
  if (tiles.valued === 0 || tiles.valued >= tiles.open) return '';
  return `counting ${tiles.valued} of ${tiles.open} tokens`;
}

/** How many tokens the cards are of, in words: `3 tokens`, `2 of 3 tokens`, `No token`. */
export function countWords(shown: number, all: number): string {
  if (all === 0) return 'No token yet';
  if (shown === 0) return `None of the ${all === 1 ? 'one token' : `${all} tokens`} fits`;
  const of = all === 1 ? '1 token' : `${all} tokens`;
  return shown === all ? of : `${shown} of ${of}`;
}

export { VIEWS_A_QUESTION };

/** What the service shows of one market: what the whole supply is worth, in SOL, and how much of its curve is complete. */
export type PadView = { readonly shown: true; readonly worthSol: number; readonly progress: number; readonly pool: boolean } | { readonly shown: false };

/** Reads this site's answer for one market. `null` for what is no answer. */
export function readView(answer: unknown): PadView | null {
  if (typeof answer !== 'object' || answer === null) return null;
  const { shown, valuation, progress, phase } = answer as { shown?: unknown; valuation?: unknown; progress?: unknown; phase?: unknown };
  if (shown === false) return { shown: false };
  if (shown !== true || typeof valuation !== 'string' || !/^(0|[1-9][0-9]{0,29})$/.test(valuation)) return null;
  if (typeof progress !== 'number' || !Number.isFinite(progress) || progress < 0 || progress > 1) return null;
  // Lamports as SOL: the whole part and the nine places after it, each a number a page can add up.
  const lamports = BigInt(valuation);
  const worthSol = Number(lamports / 1_000_000_000n) + Number(lamports % 1_000_000_000n) / 1e9;
  return { shown: true, worthSol, progress, pool: phase === 'pool' };
}

/**
 * Asks this site what the service shows of some markets, each named by its
 * token's address: one question for all of them, and no more of them than a
 * question holds. A market the site had no answer for is null. Throws
 * `EngineUnavailable` where the site has no answer at all: the engine is not
 * connected, did not answer, or was asked too often.
 */
export async function askViews(mints: readonly string[], send: typeof fetch = (input, init) => fetch(input, init), baseUrl = '/api/ghost-engine'): Promise<Map<string, PadView | null>> {
  const views = new Map<string, PadView | null>();
  if (mints.length === 0) return views;
  if (mints.length > VIEWS_A_QUESTION) throw new EngineUnavailable('BAD_MINT', 'More markets than one question holds.');
  const named = new Map<string, string>();
  for (const mint of mints) {
    try {
      named.set(Array.from(getAddressEncoder().encode(address(mint.trim()) as Address), (byte) => byte.toString(16).padStart(2, '0')).join(''), mint.trim());
    } catch {
      throw new EngineUnavailable('BAD_MINT', 'That is no token address.');
    }
  }
  let response: Response;
  try {
    response = await send(`${baseUrl.replace(/\/+$/, '')}/views?mints=${[...named.keys()].join(',')}`, { headers: { accept: 'application/json' } });
  } catch {
    throw new EngineUnavailable('NO_ANSWER', 'This site did not answer.');
  }
  const answer = (await response.json().catch(() => ({}))) as { error?: { code?: string; message?: string }; views?: unknown };
  if (!response.ok) throw new EngineUnavailable(answer.error?.code ?? 'NO_ANSWER', answer.error?.message ?? 'The GHOST engine did not answer.');
  if (typeof answer.views !== 'object' || answer.views === null) throw new EngineUnavailable('BAD_ANSWER', 'This site did not say what the markets are shown to be worth.');
  // Only what was asked for is taken, and each under the address it was asked by.
  for (const [hex, mint] of named) views.set(mint, readView((answer.views as Record<string, unknown>)[hex]));
  return views;
}
