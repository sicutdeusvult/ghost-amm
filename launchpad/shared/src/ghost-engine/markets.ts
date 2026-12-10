/**
 * The markets of a GHOST program, as the ledger shows them to anybody.
 *
 * A market has an account of its own, at a program address the program
 * derives from the market's mint. The program writes it when the market is
 * created, and it holds, in the open: the mint, the wallet that created the
 * market, the fee, the name, the symbol and the link the creator gave, the
 * slots in which the market was created, was opened and completed its
 * curve, and whether it is on its curve or a pool. What the market holds and
 * what it is worth is not in the open: that part of the account is
 * encrypted to the service, and this file does not read it.
 *
 * So the markets of a program can be listed by anybody who can ask a node
 * for the accounts of a program, without the service. What a listed market
 * is shown to be worth still comes from the service, in steps and rounded.
 *
 * A node is believed for what it hands out: it can leave a market out, or
 * hand out an old state. It cannot make this file take an account for a
 * market that is not written as the program writes one, at the address the
 * program derives for its mint. And nothing a creator typed is taken for
 * more than text: two markets can carry one name, a name can be made to
 * look like another, and a link leads wherever its creator wanted. A list
 * shows them as text (`shownText`), and offers a link to follow only where
 * it is a plain https address (`linkToFollow`).
 */
import { type Address, getAddressDecoder, getAddressEncoder, getBase58Decoder, getProgramDerivedAddress } from '@solana/kit';
import { FEE_TIERS_BPS, type FeeTierBps } from './profile.js';

/** The bytes of a market's account. */
export const MARKET_ACCOUNT_BYTES = 1008;
/** What a market's account begins with. */
export const MARKET_ACCOUNT_MAGIC: Uint8Array = new TextEncoder().encode('GHOSTMK5');
/** What the address of a market's account is derived from, with its mint. The same seed `marketAddress` uses. */
const SEED = new TextEncoder().encode('ghost-v49-market');
/** Where things stand in the account, as the program writes them. */
const AT = { config: 8, version: 264, phase: 272, state: 280, slot: 664, created: 672, opened: 680, graduated: 688, bump: 696, lengths: 697, creator: 700, mint: 732, name: 764, symbol: 796, link: 806 } as const;
/** How long a name, a symbol and a link may be, in bytes: the room each has in the account. */
export const LISTED_TEXT_BYTES = { name: 32, symbol: 10, link: 200 } as const;

/** Where a market stands: created and not opened yet, on its curve, or a pool. */
export type ListedState = 'created' | 'curve' | 'pool';

/** A market as its account shows it to anybody. */
export interface ListedMarket {
  /** The market's account: a program address of the GHOST program. */
  readonly account: Address;
  readonly mint: Address;
  /** The wallet that created the market. */
  readonly creator: Address;
  /** The fee of every trade, in hundredths of a percent. */
  readonly feeBps: FeeTierBps;
  /** The name, the symbol and the link as the creator gave them. Text of somebody else: see `shownText` and `linkToFollow`. */
  readonly name: string;
  readonly symbol: string;
  readonly link: string;
  readonly state: ListedState;
  /** The slot the market was created in; the slot it was opened in; the slot its curve was complete in. */
  readonly created: bigint;
  readonly opened: bigint | null;
  readonly graduated: bigint | null;
  /**
   * How often the market's state changed, and the slot of the last change. Anybody can read both from the ledger.
   * They move with every fill, which is what a view in steps keeps quiet: this site's own list does not pass them on.
   */
  readonly changes: bigint;
  readonly lastChange: bigint | null;
}

export type ReadMarket = { readonly listed: true; readonly market: ListedMarket } | { readonly listed: false; readonly why: string };

const u64 = (data: Uint8Array, at: number): bigint => {
  let value = 0n;
  for (let i = 7; i >= 0; i--) value = (value << 8n) | BigInt(data[at + i] ?? 0);
  return value;
};
const same = (a: Uint8Array, b: Uint8Array): boolean => a.length === b.length && a.every((byte, i) => byte === b[i]);
const zero = (bytes: Uint8Array): boolean => bytes.every((byte) => byte === 0);
/** Text as the program takes it: UTF-8 with no control character in it. `null` for bytes that are none. */
function text(bytes: Uint8Array): string | null {
  try {
    const read = new TextDecoder('utf-8', { fatal: true, ignoreBOM: true }).decode(bytes);
    return /[\u0000-\u001f\u007f-\u009f]/.test(read) ? null : read;
  } catch {
    return null;
  }
}
/** An address as the program keeps it for a proof: its first half and its second half, each at the start of 32 bytes. */
function limbs(key: Uint8Array): Uint8Array {
  const out = new Uint8Array(64);
  out.set(key.subarray(0, 16), 0);
  out.set(key.subarray(16, 32), 32);
  return out;
}

/** Why bytes are not even the beginning of a market's account; `null` where they are as long as one and begin as one. */
function notBegun(data: Uint8Array): string | null {
  if (data.length !== MARKET_ACCOUNT_BYTES) return `an account of ${data.length} bytes, not ${MARKET_ACCOUNT_BYTES}`;
  if (!same(data.subarray(0, 8), MARKET_ACCOUNT_MAGIC)) return "it does not begin as a market's account begins";
  return null;
}

/**
 * Reads the account of a market of `program`, found at `account`. Says why
 * not where the bytes are not a market's account as the program writes one,
 * or where the address is not the one the program derives for the mint the
 * account names.
 */
export async function readMarketAccount(program: Address, account: Address, data: Uint8Array): Promise<ReadMarket> {
  const no = (why: string): ReadMarket => ({ listed: false, why });
  const early = notBegun(data);
  if (early !== null) return no(early);
  const encode = getAddressEncoder();
  const decode = getAddressDecoder();
  const mintBytes = data.subarray(AT.mint, AT.mint + 32);
  const mint = decode.decode(mintBytes);
  // The address: the one the program derives for this mint, with the bump the account keeps.
  const [derived, bump] = await getProgramDerivedAddress({ programAddress: program, seeds: [SEED, mintBytes] });
  if (derived !== account) return no('it is not at the address the program derives for the mint it names');
  if (data[AT.bump] !== bump) return no('it does not keep the bump of its own address');
  // What a proof of this market is held to names the account and the mint once more.
  if (!same(data.subarray(AT.config, AT.config + 64), limbs(new Uint8Array(encode.encode(account)))) || !same(data.subarray(AT.config + 64, AT.config + 128), limbs(mintBytes))) {
    return no('what its proofs are held to names another account or another mint');
  }
  const fee = u64(data, AT.config + 160);
  if (!FEE_TIERS_BPS.some((tier) => BigInt(tier) === fee)) return no('its fee is none of the three a market can have');
  // The three texts: each as long as the account says, and nothing after it in its room.
  const [nameLength, symbolLength, linkLength] = [data[AT.lengths] ?? 0, data[AT.lengths + 1] ?? 0, data[AT.lengths + 2] ?? 0];
  if (nameLength < 1 || nameLength > LISTED_TEXT_BYTES.name || symbolLength < 1 || symbolLength > LISTED_TEXT_BYTES.symbol || linkLength > LISTED_TEXT_BYTES.link) return no('a name, a symbol or a link of a length the program does not take');
  if (!zero(data.subarray(AT.name + nameLength, AT.symbol)) || !zero(data.subarray(AT.symbol + symbolLength, AT.link)) || !zero(data.subarray(AT.link + linkLength, AT.link + LISTED_TEXT_BYTES.link))) {
    return no('something stands after a name, a symbol or a link');
  }
  const name = text(data.subarray(AT.name, AT.name + nameLength));
  const symbol = text(data.subarray(AT.symbol, AT.symbol + symbolLength));
  const link = text(data.subarray(AT.link, AT.link + linkLength));
  if (name === null || link === null) return no('a name or a link that is no plain text');
  if (symbol === null || !/^[A-Z0-9]{1,10}$/.test(symbol)) return no('a symbol that is not capital letters and digits');
  // Where it stands. A market that was never opened has changed nothing; a pool has completed its curve, once.
  const [changes, phase, lastChange, created, opened, graduated] = [u64(data, AT.version), u64(data, AT.phase), u64(data, AT.slot), u64(data, AT.created), u64(data, AT.opened), u64(data, AT.graduated)];
  if (phase > 1n) return no('a phase that is neither the curve nor a pool');
  if (created === 0n) return no('it does not say when it was created');
  if (changes === 0n ? phase !== 0n || lastChange !== 0n || opened !== 0n || graduated !== 0n : opened < created || lastChange < opened) return no('its slots do not fit how often it changed');
  if (phase === 0n ? graduated !== 0n : graduated < opened || lastChange < graduated) return no('its slots do not fit its phase');
  return {
    listed: true,
    market: {
      account,
      mint,
      creator: decode.decode(data.subarray(AT.creator, AT.creator + 32)),
      feeBps: Number(fee) as FeeTierBps,
      name,
      symbol,
      link,
      state: changes === 0n ? 'created' : phase === 0n ? 'curve' : 'pool',
      created,
      opened: changes === 0n ? null : opened,
      graduated: phase === 0n ? null : graduated,
      changes,
      lastChange: changes === 0n ? null : lastChange,
    },
  };
}

/**
 * What a node is asked for the markets of a program: the accounts of the
 * program that are as long as a market's and begin as one begins, whole, as
 * the node has confirmed them, with the slot they are of.
 */
export function marketsQuestion(program: Address): readonly [Address, Record<string, unknown>] {
  return [program, { encoding: 'base64', commitment: 'confirmed', withContext: true, filters: [{ dataSize: MARKET_ACCOUNT_BYTES }, { memcmp: { offset: 0, bytes: getBase58Decoder().decode(MARKET_ACCOUNT_MAGIC) } }] }];
}

/** The markets of a program as a node handed them out, newest first, and what it handed out that is no market. */
export interface MarketList {
  /** The slot the node's answer is of. */
  readonly slot: bigint;
  /** The newest markets, the newest first: as many as were read whole. */
  readonly markets: readonly ListedMarket[];
  /** Accounts the node handed out that were not read as a market, each with why. A program writes none: a node that hands one out is wrong about something. */
  readonly refused: readonly { readonly account: string; readonly why: string }[];
  /**
   * How many markets the node handed out: those in `markets`, and the older ones that were not read whole. Of
   * those only this much was looked at: that each is an account of the program, as long as a market's, and
   * begins as one begins.
   */
  readonly count: number;
  /** True where there were older markets than those in `markets`: they were counted, and not read. */
  readonly more: boolean;
}

/** Bytes from the base64 a node writes them in. `null` for text that is none. */
function unbase64(value: string): Uint8Array | null {
  if (!/^(?:[A-Za-z0-9+/]{4})*(?:[A-Za-z0-9+/]{2}==|[A-Za-z0-9+/]{3}=)?$/.test(value)) return null;
  const raw = atob(value);
  const out = new Uint8Array(raw.length);
  for (let i = 0; i < raw.length; i++) out[i] = raw.charCodeAt(i);
  return out;
}

/**
 * Reads what a node answered to `marketsQuestion`. Throws where the answer
 * is not one a node gives to that question; an account in it that is no
 * market is set aside with the reason, and the others are read.
 *
 * Which markets are the newest is settled first, for every account the node
 * handed out, from the slot each says it was created in. Then the newest
 * `most` of them are read whole, each held to the address the program
 * derives for its mint. So a list is of the newest however many markets a
 * node hands out, and the work of reading one is done for `most` of them
 * and no more.
 */
export async function readMarkets(program: Address, answer: unknown, most: number): Promise<MarketList> {
  const of = (answer ?? {}) as { context?: { slot?: unknown }; value?: unknown };
  const slot = of.context?.slot;
  if (typeof slot !== 'number' || !Number.isSafeInteger(slot) || slot < 0 || !Array.isArray(of.value)) throw new Error('the node did not answer with the accounts of a program and their slot');
  if (!Number.isSafeInteger(most) || most < 1) throw new Error('a list holds at least one market');
  const refused: { account: string; why: string }[] = [];
  const seen = new Set<string>();
  const decode = getAddressDecoder();
  /** What begins as a market begins: its address as the node named it, its bytes, the slot it says it was created in, and its mint. */
  const begun: { readonly pubkey: string; readonly data: Uint8Array; readonly created: bigint; readonly mint: string }[] = [];
  for (const entry of of.value as readonly unknown[]) {
    const { pubkey, account } = (entry ?? {}) as { pubkey?: unknown; account?: { owner?: unknown; data?: unknown } };
    if (typeof pubkey !== 'string' || typeof account !== 'object' || account === null) throw new Error('the node handed out something that is no account');
    const data = Array.isArray(account.data) && account.data[1] === 'base64' && typeof account.data[0] === 'string' ? unbase64(account.data[0]) : null;
    if (seen.has(pubkey)) {
      refused.push({ account: pubkey, why: 'the node handed it out twice' });
      continue;
    }
    seen.add(pubkey);
    if (account.owner !== program) {
      refused.push({ account: pubkey, why: 'it is not an account of the program' });
      continue;
    }
    if (data === null) {
      refused.push({ account: pubkey, why: 'its data is not written as it was asked for' });
      continue;
    }
    // Not what the node was asked for: another length, or another beginning.
    const early = notBegun(data);
    if (early !== null) {
      refused.push({ account: pubkey, why: early });
      continue;
    }
    begun.push({ pubkey, data, created: u64(data, AT.created), mint: decode.decode(data.subarray(AT.mint, AT.mint + 32)) });
  }
  // Newest first; markets created in one slot in the order of their mints, so that a list does not move by itself.
  begun.sort((a, b) => (a.created === b.created ? (a.mint < b.mint ? -1 : a.mint > b.mint ? 1 : 0) : a.created > b.created ? -1 : 1));
  const markets: ListedMarket[] = [];
  for (const one of begun.slice(0, most)) {
    let read: ReadMarket;
    try {
      read = await readMarketAccount(program, one.pubkey as Address, one.data);
    } catch {
      read = { listed: false, why: 'its address is no address' };
    }
    if (read.listed) markets.push(read.market);
    else refused.push({ account: one.pubkey, why: read.why });
  }
  const older = Math.max(0, begun.length - most);
  return { slot: BigInt(slot), markets, refused, count: markets.length + older, more: older > 0 };
}

/* ------------------------------------------------------------------ */
/* What a page does with text a creator typed                          */
/* ------------------------------------------------------------------ */

/**
 * A creator's text as a list shows it. The program takes any text without
 * control characters, so a name can carry characters that are not seen and
 * change how the characters around them are drawn: marks of direction, joiners
 * and the like. Each is replaced by a mark that is seen. What is left is
 * still somebody else's text: it goes into a page as text, never as markup.
 */
export function shownText(value: string): string {
  return value.replace(/[\p{Cf}\p{Co}\p{Cn}\p{Zl}\p{Zp}]/gu, '\ufffd').replace(/\p{Zs}/gu, ' ');
}

/**
 * A creator's link as an address a page may offer to follow, or `null`: an
 * https address with a host, and no name or password in it. What is handed
 * out is the address as a browser reads it, which is what a page shows:
 * a host written in letters that look like others shows as what it is.
 */
export function linkToFollow(link: string): string | null {
  // As it was typed: https, two strokes, and then a host. A browser reads more than that as an address; a list does not.
  if (link !== link.trim() || shownText(link) !== link || !/^https:\/\/[^/\\?#@\s]/i.test(link)) return null;
  let url: URL;
  try {
    url = new URL(link);
  } catch {
    return null;
  }
  if (url.protocol !== 'https:' || url.username !== '' || url.password !== '' || url.hostname === '') return null;
  return url.href;
}

/* ------------------------------------------------------------------ */
/* The list as this site hands it out, and as a page reads it          */
/* ------------------------------------------------------------------ */

/** A market as this site's list carries it: text and whole numbers as text. */
export interface ListedRow {
  readonly mint: string;
  readonly account: string;
  readonly creator: string;
  readonly feeBps: number;
  readonly name: string;
  readonly symbol: string;
  readonly link: string;
  readonly state: ListedState;
  readonly created: string;
  readonly opened: string | null;
  readonly graduated: string | null;
}

/** What this site answers when it is asked for the markets of the engine. */
export interface ListedAnswer {
  readonly slot: string;
  readonly markets: readonly ListedRow[];
  /** How many markets the engine's program has, as the node handed them out: `markets` holds the newest of them. */
  readonly count: number;
}

/** At most so many markets are handed out in one answer: the newest. */
export const ROWS_AN_ANSWER = 200;

/** A list as this site hands it out. How often a market changed and when it last did is left out: see `ListedMarket`. */
export function listedAnswer(list: MarketList): ListedAnswer {
  return {
    slot: list.slot.toString(),
    count: list.count,
    markets: list.markets.slice(0, ROWS_AN_ANSWER).map((market) => ({
      mint: market.mint,
      account: market.account,
      creator: market.creator,
      feeBps: market.feeBps,
      name: market.name,
      symbol: market.symbol,
      link: market.link,
      state: market.state,
      created: market.created.toString(),
      opened: market.opened === null ? null : market.opened.toString(),
      graduated: market.graduated === null ? null : market.graduated.toString(),
    })),
  };
}

const ADDRESS = /^[1-9A-HJ-NP-Za-km-z]{32,44}$/;
const WHOLE = /^(0|[1-9][0-9]{0,19})$/;

/**
 * Reads what this site answered, on a page. A row that is not a row is left
 * out, and `null` is returned where the answer is no list at all: a page
 * shows nothing rather than something it cannot read.
 */
export function readListedAnswer(answer: unknown): ListedAnswer | null {
  const of = (answer ?? {}) as { slot?: unknown; count?: unknown; markets?: unknown };
  if (typeof of.slot !== 'string' || !WHOLE.test(of.slot) || typeof of.count !== 'number' || !Number.isSafeInteger(of.count) || of.count < 0 || !Array.isArray(of.markets)) return null;
  const slotOrNull = (value: unknown): value is string | null => value === null || (typeof value === 'string' && WHOLE.test(value));
  const rows: ListedRow[] = [];
  for (const entry of (of.markets as readonly unknown[]).slice(0, ROWS_AN_ANSWER)) {
    const row = (entry ?? {}) as Record<string, unknown>;
    const { mint, account, creator, feeBps, name, symbol, link, state, created, opened, graduated } = row;
    if (
      typeof mint !== 'string' || !ADDRESS.test(mint) || typeof account !== 'string' || !ADDRESS.test(account) || typeof creator !== 'string' || !ADDRESS.test(creator) ||
      typeof feeBps !== 'number' || !(FEE_TIERS_BPS as readonly number[]).includes(feeBps) ||
      typeof name !== 'string' || name.length < 1 || name.length > LISTED_TEXT_BYTES.name || typeof symbol !== 'string' || !/^[A-Z0-9]{1,10}$/.test(symbol) || typeof link !== 'string' || link.length > LISTED_TEXT_BYTES.link ||
      (state !== 'created' && state !== 'curve' && state !== 'pool') || typeof created !== 'string' || !WHOLE.test(created) || !slotOrNull(opened) || !slotOrNull(graduated)
    ) {
      continue;
    }
    rows.push({ mint, account, creator, feeBps, name, symbol, link, state, created, opened, graduated });
  }
  return { slot: of.slot, count: of.count, markets: rows };
}
