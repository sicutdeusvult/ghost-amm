/**
 * What this site says of how tokens are launched on it, as a page asks for
 * it, and the tokens of an earlier time it still shows.
 *
 * Where the GHOST engine is the one way to launch (`GHOST_ENGINE_ONLY=YES`
 * on the server), the front page is the engine's markets, and of the tokens
 * launched here before, only the kept ones are shown. This file asks the
 * site which it is and reads the kept tokens from the site's own list.
 *
 * Nothing in this file needs a browser. What a token's creator typed is
 * text here and stays text on a page.
 */
import { shownText } from '../../shared/src/ghost-engine/markets.js';
import { EngineUnavailable } from '../../shared/src/ghost-engine/site.js';

export { EngineUnavailable } from '../../shared/src/ghost-engine/site.js';

/** How many tokens of an earlier time a site can keep, as its server has it. An answer with more is no answer. */
export const MOST_KEPT = 20;

export interface Launches {
  /** True where the GHOST engine is the one way to launch a token on this site. */
  readonly engineOnly: boolean;
  /** The tokens of an earlier time that are still shown. Empty where everything is. */
  readonly kept: readonly string[];
}

const ADDRESS = /^[1-9A-HJ-NP-Za-km-z]{32,44}$/;

/** Reads the site's answer. `null` for anything that is not one. */
export function readLaunches(answer: unknown): Launches | null {
  if (typeof answer !== 'object' || answer === null) return null;
  const { engineOnly, kept } = answer as { engineOnly?: unknown; kept?: unknown };
  if (typeof engineOnly !== 'boolean' || !Array.isArray(kept) || kept.length > MOST_KEPT) return null;
  if (kept.some((mint) => typeof mint !== 'string' || !ADDRESS.test(mint))) return null;
  if (new Set(kept).size !== kept.length || (!engineOnly && kept.length > 0)) return null;
  return { engineOnly, kept: kept as string[] };
}

async function ask(send: typeof fetch, url: string, what: string): Promise<unknown> {
  let response: Response;
  try {
    response = await send(url, { headers: { accept: 'application/json' } });
  } catch {
    throw new EngineUnavailable('NO_ANSWER', 'This site did not answer.');
  }
  const answer = (await response.json().catch(() => null)) as { error?: { code?: string; message?: string } } | null;
  if (!response.ok) throw new EngineUnavailable(answer?.error?.code ?? 'NO_ANSWER', answer?.error?.message ?? what);
  return answer;
}

/** Asks this site how tokens are launched on it. Throws `EngineUnavailable` where it does not say. */
export async function askLaunches(send: typeof fetch = (input, init) => fetch(input, init), baseUrl = '/api/ghost-engine'): Promise<Launches> {
  const read = readLaunches(await ask(send, `${baseUrl.replace(/\/+$/, '')}/launches`, 'This site did not say how tokens are launched on it.'));
  if (read === null) throw new EngineUnavailable('BAD_ANSWER', 'This site did not say how tokens are launched on it.');
  return read;
}

/**
 * Whether the GHOST engine is this site's one way to launch, for a page that only needs to know that. False
 * where the site does not say: a page then behaves as it did before there was anything to ask.
 */
export async function engineOnlyHere(send: typeof fetch = (input, init) => fetch(input, init)): Promise<boolean> {
  return askLaunches(send).then((launches) => launches.engineOnly, () => false);
}

/** Where a token launched on a Meteora curve stands. */
export type KeptStage = 'curve' | 'migrating' | 'graduated';

/** A token of an earlier time, as a row of the front page shows it. */
export interface KeptToken {
  readonly mint: string;
  /** Its ticker and its name: text its creator typed, with a mark in the place of what cannot be seen. */
  readonly symbol: string;
  readonly name: string;
  readonly stage: KeptStage;
  /** What one token costs, as a decimal number in text, and the ticker of what it is priced in. Empty where the site did not say. */
  readonly price: string;
  readonly pair: string;
}

const STAGES: readonly string[] = ['curve', 'migrating', 'graduated'];

/**
 * Reads the site's list of tokens among some mints (`/api/tokens?mints=`)
 * and takes from it the kept ones, each once, in the order they are kept
 * in. A row that is not written as a token is left out, and so is a token
 * nobody asked for.
 */
export function readKept(answer: unknown, kept: readonly string[]): KeptToken[] {
  const rows = (typeof answer === 'object' && answer !== null ? (answer as { tokens?: unknown }).tokens : null) ?? null;
  if (!Array.isArray(rows)) return [];
  const found = new Map<string, KeptToken>();
  for (const row of rows as unknown[]) {
    if (typeof row !== 'object' || row === null) continue;
    const { mint, symbol, name, stage, price, pair } = row as Record<string, unknown>;
    if (typeof mint !== 'string' || !kept.includes(mint) || found.has(mint)) continue;
    if (typeof symbol !== 'string' || typeof name !== 'string' || symbol === '' || symbol.length > 32 || name.length > 64) continue;
    if (typeof stage !== 'string' || !STAGES.includes(stage)) continue;
    const ticker = typeof pair === 'object' && pair !== null ? (pair as { symbol?: unknown }).symbol : undefined;
    const priced = typeof price === 'string' && /^\d{1,24}(\.\d{1,24})?$/.test(price) && typeof ticker === 'string' && /^[A-Za-z0-9]{1,12}$/.test(ticker);
    found.set(mint, { mint, symbol: shownText(symbol), name: shownText(name), stage: stage as KeptStage, price: priced ? (price as string) : '', pair: priced ? (ticker as string) : '' });
  }
  return kept.flatMap((mint) => {
    const token = found.get(mint);
    return token ? [token] : [];
  });
}

/** What the site said of a kept token's size, for showing it in dollars: text and digits only, as they came. */
export interface KeptFigures {
  /** What all its tokens are worth, as a decimal number of what it is priced in. Empty where the site did not say. */
  readonly cap: string;
  /** What was traded in a day, in the smallest unit of what it is priced in. Empty where the site did not say. */
  readonly volume24h: string;
  /** The ticker of what it is priced in, and how many decimal places that has. */
  readonly pair: string;
  readonly decimals: number;
  /** How its price moved in a day, as a fraction (0.04 is four percent up), or null. */
  readonly change24h: number | null;
}

/**
 * The same answer as `readKept` reads, for the figures a row shows in
 * dollars. A token whose figures are not written as figures has none.
 */
export function readKeptFigures(answer: unknown, kept: readonly string[]): Map<string, KeptFigures> {
  const out = new Map<string, KeptFigures>();
  const rows = (typeof answer === 'object' && answer !== null ? (answer as { tokens?: unknown }).tokens : null) ?? null;
  if (!Array.isArray(rows)) return out;
  for (const row of rows as unknown[]) {
    if (typeof row !== 'object' || row === null) continue;
    const { mint, marketCap, volume24h, pair, change24h } = row as Record<string, unknown>;
    if (typeof mint !== 'string' || !kept.includes(mint) || out.has(mint)) continue;
    const ticker = typeof pair === 'object' && pair !== null ? (pair as { symbol?: unknown }).symbol : undefined;
    const decimals = typeof pair === 'object' && pair !== null ? (pair as { decimals?: unknown }).decimals : undefined;
    if (typeof ticker !== 'string' || !/^[A-Za-z0-9]{1,12}$/.test(ticker) || typeof decimals !== 'number' || !Number.isInteger(decimals) || decimals < 0 || decimals > 18) continue;
    out.set(mint, {
      cap: typeof marketCap === 'string' && /^\d{1,24}(\.\d{1,24})?$/.test(marketCap) ? marketCap : '',
      volume24h: typeof volume24h === 'string' && /^\d{1,30}$/.test(volume24h) ? volume24h : '',
      pair: ticker,
      decimals,
      change24h: typeof change24h === 'number' && Number.isFinite(change24h) ? change24h : null,
    });
  }
  return out;
}

/** Asks this site for its list of tokens among the kept ones, and hands the answer on as it came. Null where there are none to ask for. */
export async function askKeptAnswer(kept: readonly string[], send: typeof fetch = (input, init) => fetch(input, init), baseUrl = '/api'): Promise<unknown> {
  if (kept.length === 0) return null;
  return ask(send, `${baseUrl.replace(/\/+$/, '')}/tokens?mints=${kept.map(encodeURIComponent).join(',')}`, 'The tokens this site still shows could not be read.');
}

/** Asks this site for the kept tokens. An empty list where there are none to ask for. */
export async function askKept(kept: readonly string[], send: typeof fetch = (input, init) => fetch(input, init), baseUrl = '/api'): Promise<KeptToken[]> {
  if (kept.length === 0) return [];
  return readKept(await ask(send, `${baseUrl.replace(/\/+$/, '')}/tokens?mints=${kept.map(encodeURIComponent).join(',')}`, 'The tokens this site still shows could not be read.'), kept);
}

/** Where a kept token stands, in words. */
export function stageWords(stage: KeptStage): string {
  if (stage === 'curve') return 'On its Meteora curve';
  if (stage === 'migrating') return 'Moving from its curve to a Meteora pool';
  return 'In a Meteora pool: its curve is complete';
}

/** How many kept tokens the site handed out, of how many it keeps, in words. */
export function keptCountWords(shown: number, kept: number): string {
  if (kept === 0) return 'None.';
  if (shown === kept) return kept === 1 ? 'One token.' : `${kept} tokens.`;
  if (shown === 0) return kept === 1 ? 'This site keeps one token and has not read it yet.' : `This site keeps ${kept} tokens and has not read them yet.`;
  return `${shown} of ${kept} tokens: the others have not been read yet.`;
}

/** The address of a market's own page on this site. */
export function marketPage(mint: string): string {
  return `/ghost-engine?mint=${encodeURIComponent(mint)}`;
}

/** The address of a kept token's page on this site. */
export function tokenPage(mint: string): string {
  return `/token?mint=${encodeURIComponent(mint)}`;
}
