/**
 * What became of an order: filled, paid back, or neither yet.
 *
 * The service pays an order in a transaction of the market: a fill, through
 * the engine's market door, or a refund, through its refund door. It
 * publishes each note it pays with a tag that is made of the order: of its
 * terms, of the shielded address it pays, and of the commitment of the
 * order's note. Whoever made the order can make those tags again, and nobody
 * else can before the service publishes them: neither the terms nor the
 * address are public. So a maker finds the transaction that paid her order
 * among the market's transactions without opening anything, and without
 * asking the service.
 *
 * A tag says that an order was paid and in which transaction. It does not
 * say what the note holds: that is read with the wallet's viewing key
 * (`notes.ts`).
 */
import type { Address } from '@solana/kit';
import { type LedgerTransaction, paidBack, shieldedTransactions } from './notes.js';
import { type OrderTerms, termsBytes } from './order.js';

const text = (words: string): Uint8Array => new TextEncoder().encode(words);
/** What every hash of the service begins with, and what this one is of. */
const DOMAIN = text('GHOST V50A');
const LABEL = text('result tag');

/** A fill pays an order two notes at most: what it bought, and change. The fill of a sale pays one, and so does a refund. */
export const RESULT_NOTES = 2;

/** The engine's doors a market's state moves through: with a stage, and with its payload. A fill goes through one of them. */
const MARKET_DOOR: readonly number[] = [8, 24];

/** What a maker keeps of an order to learn what became of it. */
export interface KeptTerms {
  /** The order's terms, with the shielded address it pays. */
  readonly terms: OrderTerms;
  /** The commitment of the order's note: what the pool appended to its tree for the order. */
  readonly note: Uint8Array;
}

/**
 * The tag of the `j`-th note that a fill or a refund of an order pays: 31
 * bytes of SHA-256 over the service's label, the 25 bytes of the terms, the
 * 99 bytes of the address and the commitment of the order's note, after a
 * zero byte.
 */
export async function resultTag(order: KeptTerms, j: number): Promise<Uint8Array> {
  if (order.note.length !== 32) throw new RangeError('the commitment of a note is 32 bytes');
  if (!Number.isInteger(j) || j < 0 || j >= RESULT_NOTES) throw new RangeError('an order is paid a first note, and at most a second');
  const parts = [DOMAIN, LABEL, termsBytes(order.terms), order.terms.pay.toBytes(), order.note, Uint8Array.of(j)];
  const all = new Uint8Array(parts.reduce((length, part) => length + part.length, 0));
  let at = 0;
  for (const part of parts) {
    all.set(part, at);
    at += part.length;
  }
  const tag = new Uint8Array(await crypto.subtle.digest('SHA-256', all));
  tag[0] = 0;
  return tag;
}

/** What became of an order, as far as the transactions that were read go. */
export type Fate =
  | {
      /** The service filled it, or it was paid back: by the service when its last slot had passed, or by its maker. */
      readonly state: 'filled' | 'paid_back';
      /** The transaction that paid it, and the slot it landed in. */
      readonly signature: string;
      readonly slot: bigint;
      /** Where in the pool's tree the notes are that it was paid: one, or two where a purchase got change. */
      readonly leaves: readonly bigint[];
    }
  | {
      /** Nothing that was read paid it. `waiting`: it can still be filled. `lapsed`: its last slot has passed, and it waits to be paid back. */
      readonly state: 'waiting' | 'lapsed';
    };

const hex = (bytes: Uint8Array): string => Array.from(bytes, (byte) => byte.toString(16).padStart(2, '0')).join('');

/**
 * What became of each order, from transactions of its market, the oldest
 * first. A transaction counts only where it went through the market door or
 * the refund door of `engine` and did not fail, and an output only where the
 * pool itself recorded it for a transact of that ring: anybody can publish a
 * tag once it is public, in a transaction of their own, and none of that is
 * a payment. Of the transactions that count, the oldest one that carries a
 * tag of the order is the one that paid it.
 *
 * `now` is the slot the ledger is at: an order nothing paid is waiting while
 * its last slot has not passed.
 */
export async function fatesOf(orders: readonly KeptTerms[], transactions: readonly LedgerTransaction[], engine: Address, pool: Address, now: bigint): Promise<Fate[]> {
  // Every tag the engine's two doors published, with where and how: the first time it was published.
  const published = new Map<string, { readonly signature: string; readonly slot: bigint; readonly leaf: bigint; readonly back: boolean }>();
  for (const transaction of transactions) {
    if (transaction.failed) continue;
    const back = paidBack(transaction, engine);
    const filled = transaction.groups.some((group) => group.outer.program === engine && MARKET_DOOR.includes(group.outer.data[0] ?? -1));
    if (!back && !filled) continue;
    for (const transact of shieldedTransactions(transaction, pool)) {
      if (transact.ringProgramId !== engine) continue;
      for (const output of transact.outputSlots) {
        const tag = hex(output.viewTag);
        if (!published.has(tag)) published.set(tag, { signature: transaction.signature, slot: transaction.slot, leaf: output.outputContext.leafIndex, back });
      }
    }
  }
  const fates: Fate[] = [];
  for (const order of orders) {
    const hits = [];
    for (let j = 0; j < RESULT_NOTES; j++) {
      const hit = published.get(hex(await resultTag(order, j)));
      if (hit) hits.push(hit);
    }
    const first = hits[0];
    if (first === undefined) {
      fates.push({ state: now > order.terms.lastSlot ? 'lapsed' : 'waiting' });
      continue;
    }
    // The notes of one payment are of one transaction: a tag found elsewhere is somebody's copy, and no part of it.
    const leaves = hits.filter((hit) => hit.signature === first.signature).map((hit) => hit.leaf);
    fates.push({ state: first.back ? 'paid_back' : 'filled', signature: first.signature, slot: first.slot, leaves });
  }
  return fates;
}
