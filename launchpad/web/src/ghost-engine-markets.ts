/**
 * The list of the GHOST engine's markets, as a page asks this site for it,
 * and the words a page shows a market of the list in.
 *
 * Nothing in this file needs a browser. A name, a symbol and a link in a
 * row are what a creator typed: a page puts them in as text, and offers a
 * link to follow only where `linkToFollow` hands one out.
 */
import { type ListedAnswer, type ListedRow, linkToFollow, readListedAnswer, shownText } from '../../shared/src/ghost-engine/markets.js';
import { EngineUnavailable } from '../../shared/src/ghost-engine/site.js';

export { EngineUnavailable } from '../../shared/src/ghost-engine/site.js';
export type { ListedAnswer, ListedRow } from '../../shared/src/ghost-engine/markets.js';

/** Asks this site for the markets of the engine. Throws `EngineUnavailable` where the site has no list to hand out. */
export async function listMarkets(send: typeof fetch = (input, init) => fetch(input, init), baseUrl = '/api/ghost-engine'): Promise<ListedAnswer> {
  let response: Response;
  try {
    response = await send(`${baseUrl.replace(/\/+$/, '')}/markets`, { headers: { accept: 'application/json' } });
  } catch {
    throw new EngineUnavailable('NO_ANSWER', 'This site did not answer.');
  }
  const answer = (await response.json().catch(() => ({}))) as { error?: { code?: string; message?: string } };
  if (!response.ok) throw new EngineUnavailable(answer.error?.code ?? 'NO_ANSWER', answer.error?.message ?? 'The markets of the GHOST engine could not be read.');
  const read = readListedAnswer(answer);
  if (read === null) throw new EngineUnavailable('BAD_ANSWER', 'This site did not hand out a list of markets.');
  return read;
}

/** An address cut short, for a line of a list: its first and its last four characters. */
export function shortAddress(value: string): string {
  return value.length <= 11 ? value : `${value.slice(0, 4)}…${value.slice(-4)}`;
}

/** Where a market stands, in words. */
export function stateWords(row: Pick<ListedRow, 'state' | 'created' | 'opened' | 'graduated'>): string {
  if (row.state === 'created') return `Created in slot ${row.created}, not open yet`;
  if (row.state === 'curve') return `On its curve since slot ${row.opened ?? row.created}`;
  return `A pool since slot ${row.graduated ?? row.created}: the curve is complete`;
}

/** A fee in hundredths of a percent, in words. */
export function feeWords(feeBps: number): string {
  return `${feeBps / 100}% fee`;
}

/** What a page shows of one row: every part of it text, and an address to follow only where the link is a plain https one. */
export interface ShownRow {
  readonly mint: string;
  readonly symbol: string;
  readonly name: string;
  readonly state: string;
  readonly fee: string;
  readonly creator: string;
  /** The link as text, and where it leads if a page may offer it: `null` where it may not. */
  readonly link: string;
  readonly follow: string | null;
}

export function shownRow(row: ListedRow): ShownRow {
  const follow = linkToFollow(row.link);
  return {
    mint: row.mint,
    symbol: row.symbol,
    name: shownText(row.name),
    state: stateWords(row),
    fee: feeWords(row.feeBps),
    creator: `created by ${shortAddress(row.creator)}`,
    // Where a link may be followed, what is shown is where it leads, as a browser reads it: not what was typed.
    link: follow ?? shownText(row.link),
    follow,
  };
}

/** How many markets a list holds, in words. */
export function countWords(answer: ListedAnswer): string {
  const shown = answer.markets.length;
  // An answer can be ten seconds old: an empty list says as of which slot it is empty, as a list with rows does.
  if (answer.count === 0) return `The engine has no market yet. As of slot ${answer.slot}.`;
  const of = answer.count === 1 ? 'One market' : `${answer.count} markets`;
  return shown < answer.count ? `${of}; the newest ${shown} are listed. As of slot ${answer.slot}.` : `${of}, newest first. As of slot ${answer.slot}.`;
}
