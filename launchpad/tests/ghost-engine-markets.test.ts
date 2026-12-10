/**
 * The list of a GHOST program's markets: what the account of a market shows
 * to anybody, how a node is asked for the markets of a program, what this
 * site hands out of them, and what a page does with text a creator typed.
 *
 * Without a run, the accounts here are written by this file as the program
 * writes one, from the offsets of the program's source. With a run of the
 * engine (`GHOST_ENGINE_RUN`), the accounts are the ones the run's ledger
 * kept after its transactions: the same reading has to say of each what
 * the run did to that market.
 */
import type { AddressInfo } from 'node:net';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { type Address, getAddressDecoder, getAddressEncoder, getBase58Encoder, getProgramDerivedAddress } from '@solana/kit';
import { ShieldedKeypair, SigningKey, initializePoseidon } from '@heliuslabs/spr/keypair';
import express from 'express';
import { beforeAll, describe, expect, it } from 'vitest';
import { type MarketsNode, ghostEngineMarketsRouter } from '../server/src/ghost-engine-markets.js';
import { RateLimiter } from '../server/src/http.js';
import {
  LISTED_TEXT_BYTES, MARKET_ACCOUNT_BYTES, MARKET_ACCOUNT_MAGIC, ROWS_AN_ANSWER, type ListedRow, linkToFollow, listedAnswer, marketsQuestion, readListedAnswer, readMarketAccount, readMarkets, shownText,
} from '../shared/src/ghost-engine/markets.js';
import { marketAddress } from '../shared/src/ghost-engine/order.js';
import { EngineUnavailable, countWords, feeWords, listMarkets, shortAddress, shownRow, stateWords } from '../web/src/ghost-engine-markets.js';
import { TEST_PROGRAM } from './ghost-engine-ring.js';
import { NO_RUN, RUN, accountAfter, landed, markets as marketsOfTheRun, serviceSeed, transactions } from './ghost-engine-run.js';

const decode = getAddressDecoder();
const encode = getAddressEncoder();
const bytesOf = (address: Address): Uint8Array => new Uint8Array(encode.encode(address));
/** A program a key could have, which no run knows: the accounts written here are its markets. */
const PROGRAM = decode.decode(new Uint8Array(32).fill(7).map((b, i) => b + i));
const CREATOR = decode.decode(new Uint8Array(32).fill(21));
const SEED = new TextEncoder().encode('ghost-v49-market');

/** What a market's account says, in the open. */
interface Written {
  readonly mint: Uint8Array;
  readonly creator?: Uint8Array;
  readonly bps?: bigint;
  readonly name?: string | Uint8Array;
  readonly symbol?: string | Uint8Array;
  readonly link?: string | Uint8Array;
  readonly changes?: bigint;
  readonly phase?: bigint;
  readonly slot?: bigint;
  readonly created?: bigint;
  readonly opened?: bigint;
  readonly graduated?: bigint;
}
const put64 = (data: Uint8Array, at: number, value: bigint): void => {
  for (let i = 0; i < 8; i++) data[at + i] = Number((value >> BigInt(8 * i)) & 0xffn);
};
const limbs = (key: Uint8Array): Uint8Array => {
  const out = new Uint8Array(64);
  out.set(key.subarray(0, 16), 0);
  out.set(key.subarray(16), 32);
  return out;
};
/** The account of a market as the program's source writes one (`create_market`, and the market door after it). */
async function written(program: Address, o: Written): Promise<{ account: Address; data: Uint8Array }> {
  const [account, bump] = await getProgramDerivedAddress({ programAddress: program, seeds: [SEED, o.mint] });
  const data = new Uint8Array(1008);
  const text = (value: string | Uint8Array | undefined, otherwise: string): Uint8Array => (value instanceof Uint8Array ? value : new TextEncoder().encode(value ?? otherwise));
  const [name, symbol, link] = [text(o.name, 'A Market'), text(o.symbol, 'MKT'), text(o.link, 'https://example.invalid/a.json')];
  data.set(new TextEncoder().encode('GHOSTMK5'), 0);
  data.set(limbs(bytesOf(account)), 8);
  data.set(limbs(o.mint), 72);
  data.fill(0x33, 136, 168); // the ring's element: this file does not read it
  put64(data, 168, o.bps ?? 300n);
  data.fill(0x44, 200, 264); // the creator's owner hash and the platform's
  put64(data, 264, o.changes ?? 0n);
  put64(data, 272, o.phase ?? 0n);
  data.fill(0x55, 280, 664); // the state's hash, its anchors, and what is encrypted to the service
  put64(data, 664, o.slot ?? 0n);
  put64(data, 672, o.created ?? 100n);
  put64(data, 680, o.opened ?? 0n);
  put64(data, 688, o.graduated ?? 0n);
  data[696] = bump;
  data.set([name.length, symbol.length, link.length], 697);
  data.set(o.creator ?? bytesOf(CREATOR), 700);
  data.set(o.mint, 732);
  data.set(name, 764);
  data.set(symbol, 796);
  data.set(link, 806);
  return { account, data };
}
const mintOf = (n: number): Uint8Array => new Uint8Array(32).fill(n);
/** A node's answer to the question for the markets of a program. */
const answerOf = (slot: number, program: Address, entries: readonly { account: string; data: Uint8Array; owner?: string }[]): unknown => ({
  context: { slot },
  value: entries.map((e) => ({ pubkey: e.account, account: { owner: e.owner ?? program, lamports: 7_906_560, executable: false, data: [Buffer.from(e.data).toString('base64'), 'base64'] } })),
});

beforeAll(async () => {
  await initializePoseidon();
});

describe('the account of a market, as anybody reads it', () => {
  it('reads a market that was created and never opened: its token, its creator, its fee and the three texts of its creator', async () => {
    const { account, data } = await written(PROGRAM, { mint: mintOf(61), bps: 200n, name: 'Ghost Two', symbol: 'GHTWO', link: 'https://example.invalid/ghost-two.json', created: 70n });
    expect(data.length).toBe(MARKET_ACCOUNT_BYTES);
    const read = await readMarketAccount(PROGRAM, account, data);
    expect(read).toEqual({
      listed: true,
      market: {
        account, mint: decode.decode(mintOf(61)), creator: CREATOR, feeBps: 200, name: 'Ghost Two', symbol: 'GHTWO', link: 'https://example.invalid/ghost-two.json',
        state: 'created', created: 70n, opened: null, graduated: null, changes: 0n, lastChange: null,
      },
    });
    // The address is the one an order is sent to: the same seed, the same mint.
    const service = ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(new Uint8Array(32).fill(9) as never)).viewingPublicKey().toBytes();
    expect((await marketAddress(PROGRAM, decode.decode(mintOf(61)), service)).account).toBe(account);
  });

  it('reads a market on its curve and a market that is a pool, with the slots it was opened and completed its curve in', async () => {
    const curve = await written(PROGRAM, { mint: mintOf(62), changes: 7n, phase: 0n, slot: 148n, created: 69n, opened: 84n });
    const pool = await written(PROGRAM, { mint: mintOf(63), bps: 400n, changes: 12n, phase: 1n, slot: 303n, created: 69n, opened: 84n, graduated: 190n, link: '' });
    const onCurve = await readMarketAccount(PROGRAM, curve.account, curve.data);
    const aPool = await readMarketAccount(PROGRAM, pool.account, pool.data);
    expect(onCurve.listed && [onCurve.market.state, onCurve.market.opened, onCurve.market.graduated, onCurve.market.changes, onCurve.market.lastChange]).toEqual(['curve', 84n, null, 7n, 148n]);
    expect(aPool.listed && [aPool.market.state, aPool.market.opened, aPool.market.graduated, aPool.market.changes, aPool.market.lastChange, aPool.market.feeBps, aPool.market.link]).toEqual(['pool', 84n, 190n, 12n, 303n, 400, '']);
    // A market opened in the slot it was created in, and a curve complete in the slot of its last change.
    const quick = await written(PROGRAM, { mint: mintOf(64), changes: 2n, phase: 1n, slot: 100n, created: 100n, opened: 100n, graduated: 100n });
    expect((await readMarketAccount(PROGRAM, quick.account, quick.data)).listed).toBe(true);
  });

  it('takes a name in any script, to the last byte of its room, and a symbol of ten', async () => {
    const name = '幽霊マーケット東京12abc'; // 32 bytes: nine characters of three bytes each, and five of one
    expect(new TextEncoder().encode(name).length).toBe(LISTED_TEXT_BYTES.name);
    const link = `https://example.invalid/${'a'.repeat(LISTED_TEXT_BYTES.link - 24)}`;
    const full = await written(PROGRAM, { mint: mintOf(65), name, symbol: 'ABCDEFGH12', link });
    const read = await readMarketAccount(PROGRAM, full.account, full.data);
    expect(read.listed && [read.market.name, read.market.symbol, read.market.link.length]).toEqual([name, 'ABCDEFGH12', LISTED_TEXT_BYTES.link]);
  });

  it('refuses every account that is not written as the program writes one, and says why', async () => {
    const mint = mintOf(66);
    const good = await written(PROGRAM, { mint, changes: 3n, slot: 123n, created: 69n, opened: 84n });
    expect((await readMarketAccount(PROGRAM, good.account, good.data)).listed).toBe(true);
    const changed = (edit: (data: Uint8Array) => void): Uint8Array => {
      const data = Uint8Array.from(good.data);
      edit(data);
      return data;
    };
    const why = async (data: Uint8Array, account: Address = good.account, program: Address = PROGRAM): Promise<string> => {
      const read = await readMarketAccount(program, account, data);
      return read.listed ? 'LISTED' : read.why;
    };
    const other = await written(PROGRAM, { mint: mintOf(67) });
    const cases: readonly (readonly [string, Promise<string>, RegExp])[] = [
      ['a byte short', why(good.data.subarray(0, 1007)), /an account of 1007 bytes/],
      ['a byte long', why(Uint8Array.from([...good.data, 0])), /an account of 1009 bytes/],
      ['empty', why(new Uint8Array(0)), /an account of 0 bytes/],
      ['another beginning', why(changed((d) => { d[7] = 0x34; })), /does not begin as a market's account begins/],
      ['at the address of another market', why(good.data, other.account), /not at the address the program derives/],
      ['under another program', why(good.data, good.account, CREATOR), /not at the address the program derives/],
      ['naming another mint', why(changed((d) => { d[732] = (d[732] ?? 0) ^ 1; })), /not at the address the program derives/],
      ['another bump', why(changed((d) => { d[696] = (d[696] ?? 0) ^ 1; })), /does not keep the bump/],
      ['its proofs held to another account', why(changed((d) => { d[8] = (d[8] ?? 0) ^ 1; })), /names another account or another mint/],
      ['its proofs held to another mint', why(changed((d) => { d[72 + 32] = (d[72 + 32] ?? 0) ^ 1; })), /names another account or another mint/],
      ['something in the upper half of a limb', why(changed((d) => { d[8 + 16] = 1; })), /names another account or another mint/],
      ['a fee of 2.5 percent', why(changed((d) => put64(d, 168, 250n))), /its fee is none of the three/],
      ['a fee of nothing', why(changed((d) => put64(d, 168, 0n))), /its fee is none of the three/],
      ['a fee beyond what a number holds', why(changed((d) => put64(d, 168, (1n << 63n) + 300n))), /its fee is none of the three/],
      ['no name', why(changed((d) => { d[697] = 0; })), /of a length the program does not take|something stands after/],
      ['a name of 33 bytes', why(changed((d) => { d[697] = 33; })), /of a length the program does not take/],
      ['no symbol', why(changed((d) => { d[698] = 0; })), /of a length the program does not take|something stands after/],
      ['a symbol of eleven', why(changed((d) => { d[698] = 11; })), /of a length the program does not take/],
      ['a link of 201 bytes', why(changed((d) => { d[699] = 201; })), /of a length the program does not take/],
      ['a byte after the name', why(changed((d) => { d[764 + 20] = 0x41; })), /something stands after/],
      ['a byte after the symbol', why(changed((d) => { d[796 + 9] = 0x41; })), /something stands after/],
      ['a byte after the link', why(changed((d) => { d[1005] = 0x41; })), /something stands after/],
      ['a name that is no UTF-8', why(changed((d) => { d[764] = 0xff; })), /no plain text/],
      ['a name cut inside a character', why(changed((d) => { d[764] = 0xe5; d[765] = 0xb9; })), /no plain text/],
      ['a line break in the name', why(changed((d) => { d[765] = 0x0a; })), /no plain text/],
      ['an escape in the link', why(changed((d) => { d[806] = 0x1b; })), /no plain text/],
      ['a control character of the second range in the name', why(changed((d) => { d[764] = 0xc2; d[765] = 0x85; })), /no plain text/],
      ['a small letter in the symbol', why(changed((d) => { d[796] = 0x6d; })), /not capital letters and digits/],
      ['a space in the symbol', why(changed((d) => { d[797] = 0x20; })), /not capital letters and digits/],
      ['a third phase', why(changed((d) => put64(d, 272, 2n))), /neither the curve nor a pool/],
      ['created in no slot', why(changed((d) => put64(d, 672, 0n))), /does not say when it was created/],
      ['opened before it was created', why(changed((d) => put64(d, 680, 68n))), /do not fit how often it changed/],
      ['changed last before it was opened', why(changed((d) => put64(d, 664, 83n))), /do not fit how often it changed/],
      ['never changed, and opened', why(changed((d) => put64(d, 264, 0n))), /do not fit how often it changed/],
      ['on its curve, and its curve complete', why(changed((d) => put64(d, 688, 100n))), /do not fit its phase/],
      ['a pool whose curve was never complete', why(changed((d) => put64(d, 272, 1n))), /do not fit its phase/],
      ['a pool complete before it was opened', why(changed((d) => { put64(d, 272, 1n); put64(d, 688, 80n); })), /do not fit its phase/],
      ['a pool complete after its last change', why(changed((d) => { put64(d, 272, 1n); put64(d, 688, 124n); })), /do not fit its phase/],
    ];
    for (const [name, said, want] of cases) expect(await said, name).toMatch(want);
    // No name at all, and no symbol at all: nothing stands in their rooms, and the lengths say none.
    const nameless = await written(PROGRAM, { mint, name: new Uint8Array(0) });
    const read = await readMarketAccount(PROGRAM, nameless.account, nameless.data);
    expect(read.listed ? 'LISTED' : read.why).toMatch(/of a length the program does not take/);
    const unsigned = await written(PROGRAM, { mint, symbol: new Uint8Array(0) });
    const second = await readMarketAccount(PROGRAM, unsigned.account, unsigned.data);
    expect(second.listed ? 'LISTED' : second.why).toMatch(/of a length the program does not take/);
    // A market that never changed says nothing of a last change, an opening or a completed curve.
    const fresh = await written(PROGRAM, { mint });
    for (const at of [264, 272, 664, 680, 688]) {
      const data = Uint8Array.from(fresh.data);
      put64(data, at, at === 272 ? 1n : 5n);
      expect((await readMarketAccount(PROGRAM, fresh.account, data)).listed, `byte ${at}`).toBe(false);
    }
  });
});

describe('the markets of a program, as a node hands them out', () => {
  it('asks for the accounts of the program that are as long as a market\'s and begin as one begins, with the slot they are of', () => {
    const [program, how] = marketsQuestion(PROGRAM);
    expect(program).toBe(PROGRAM);
    expect(how).toEqual({ encoding: 'base64', commitment: 'confirmed', withContext: true, filters: [{ dataSize: 1008 }, { memcmp: { offset: 0, bytes: 'CvXh65giq4p' } }] });
    expect(new TextDecoder().decode(new Uint8Array(getBase58Encoder().encode('CvXh65giq4p')))).toBe('GHOSTMK5');
    expect(new TextDecoder().decode(MARKET_ACCOUNT_MAGIC)).toBe('GHOSTMK5');
  });

  it('reads them newest first, markets of one slot in the order of their tokens, and sets aside what is no market', async () => {
    const a = await written(PROGRAM, { mint: mintOf(71), symbol: 'AAA', created: 100n });
    const b = await written(PROGRAM, { mint: mintOf(72), symbol: 'BBB', created: 300n, changes: 4n, slot: 400n, opened: 310n });
    const c = await written(PROGRAM, { mint: mintOf(73), symbol: 'CCC', created: 300n });
    const d = await written(PROGRAM, { mint: mintOf(74), symbol: 'DDD', created: 200n, changes: 9n, phase: 1n, slot: 500n, opened: 210n, graduated: 450n });
    const broken = await written(PROGRAM, { mint: mintOf(75), symbol: 'eee' });
    const elsewhere = await written(PROGRAM, { mint: mintOf(76) });
    const list = await readMarkets(PROGRAM, answerOf(512, PROGRAM, [
      a, c, { account: elsewhere.account, data: elsewhere.data, owner: CREATOR }, b, broken, d, a, { account: CREATOR, data: a.data },
    ]), 50);
    expect(list.slot).toBe(512n);
    expect([list.count, list.more]).toEqual([4, false]);
    const order = [b, c].sort((x, y) => (x.account === y.account ? 0 : decode.decode(x.data.subarray(732, 764)) < decode.decode(y.data.subarray(732, 764)) ? -1 : 1)).map((m) => m.account);
    expect(list.markets.map((m) => m.account)).toEqual([...order, d.account, a.account]);
    expect(list.markets.map((m) => m.state)).toEqual([...order.map((account) => (account === b.account ? 'curve' : 'created')), 'pool', 'created']);
    const inOrder = (all: readonly { account: string; why: string }[]) => [...all].sort((x, y) => (`${x.account} ${x.why}` < `${y.account} ${y.why}` ? -1 : 1));
    expect(inOrder(list.refused)).toEqual(inOrder([
      { account: elsewhere.account, why: 'it is not an account of the program' },
      { account: broken.account, why: 'a symbol that is not capital letters and digits' },
      { account: a.account, why: 'the node handed it out twice' },
      { account: CREATOR, why: 'it is not at the address the program derives for the mint it names' },
    ]));
  });

  it('refuses an answer that no node gives to that question, and data that is not written as it was asked for', async () => {
    const a = await written(PROGRAM, { mint: mintOf(77) });
    for (const no of [null, undefined, 7, 'markets', [], {}, { context: { slot: 5 } }, { value: [] }, { context: { slot: '5' }, value: [] }, { context: { slot: -1 }, value: [] }, { context: { slot: 5.5 }, value: [] }, { context: { slot: 5 }, value: {} }]) {
      await expect(readMarkets(PROGRAM, no, 50), JSON.stringify(no)).rejects.toThrow(/did not answer with the accounts of a program/);
    }
    for (const entry of [null, 7, {}, { pubkey: a.account }, { pubkey: 7, account: {} }, { account: { owner: PROGRAM, data: ['', 'base64'] } }]) {
      await expect(readMarkets(PROGRAM, { context: { slot: 5 }, value: [entry] }, 50), JSON.stringify(entry)).rejects.toThrow(/something that is no account/);
    }
    const as = (data: unknown): unknown => ({ context: { slot: 5 }, value: [{ pubkey: a.account, account: { owner: PROGRAM, data } }] });
    const base64 = Buffer.from(a.data).toString('base64');
    expect((await readMarkets(PROGRAM, as([base64, 'base64']), 50)).markets.length).toBe(1);
    for (const data of [base64, [base64], [base64, 'base58'], [base64, 'base64+zstd'], [`${base64}!`, 'base64'], [base64.slice(0, -1), 'base64'], [7, 'base64'], { parsed: {} }]) {
      const list = await readMarkets(PROGRAM, as(data), 50);
      expect([list.markets.length, list.refused], JSON.stringify(data).slice(0, 40)).toEqual([0, [{ account: a.account, why: 'its data is not written as it was asked for' }]]);
    }
    // An address that is none is set aside, and the others are read.
    const list = await readMarkets(PROGRAM, { context: { slot: 5 }, value: [{ pubkey: 'not an address', account: { owner: PROGRAM, data: [base64, 'base64'] } }, { pubkey: a.account, account: { owner: PROGRAM, data: [base64, 'base64'] } }] }, 50);
    expect([list.markets.length, list.refused.length, list.count]).toEqual([1, 1, 1]);
    // And bytes that are not as long as a market's, or do not begin as one, are set aside before anything is derived.
    const short = await readMarkets(PROGRAM, answerOf(5, PROGRAM, [{ account: a.account, data: a.data.subarray(0, 1007) }, { account: CREATOR, data: Uint8Array.from(a.data, (b, i) => (i === 7 ? b ^ 1 : b)) }]), 50);
    expect([short.markets.length, short.count, short.refused]).toEqual([0, 0, [{ account: a.account, why: 'an account of 1007 bytes, not 1008' }, { account: CREATOR, why: "it does not begin as a market's account begins" }]]);
    // They are not counted as markets either, where a list holds fewer than the node handed out.
    const few = await readMarkets(PROGRAM, answerOf(5, PROGRAM, [{ account: a.account, data: a.data }, { account: CREATOR, data: a.data.subarray(0, 1007) }, { account: PROGRAM, data: Uint8Array.from(a.data, (b, i) => (i === 7 ? b ^ 1 : b)) }]), 1);
    expect([few.markets.length, few.count, few.more, few.refused.length]).toEqual([1, 1, false, 2]);
  });

  it('reads whole as many as it is told, the newest wherever the node put them, and counts the older ones', async () => {
    // Seven markets, created in slots 1 to 7, handed out in an order of the node's own.
    const made = await Promise.all([4n, 1n, 7n, 3n, 6n, 2n, 5n].map((created, i) => written(PROGRAM, { mint: mintOf(120 + i), created })));
    const three = await readMarkets(PROGRAM, answerOf(9, PROGRAM, made), 3);
    expect([three.markets.map((m) => m.created), three.count, three.more, three.refused]).toEqual([[7n, 6n, 5n], 7, true, []]);
    const all = await readMarkets(PROGRAM, answerOf(9, PROGRAM, made), 7);
    expect([all.markets.map((m) => m.created), all.count, all.more]).toEqual([[7n, 6n, 5n, 4n, 3n, 2n, 1n], 7, false]);
    expect((await readMarkets(PROGRAM, answerOf(9, PROGRAM, made), 8)).markets.length).toBe(7);
    // One of the newest three is not written as the program writes one: it is set aside, and no older market is read in its place.
    const broken = await written(PROGRAM, { mint: mintOf(124), created: 6n, symbol: 'six' });
    const without = await readMarkets(PROGRAM, answerOf(9, PROGRAM, made.map((m) => (m.account === broken.account ? broken : m))), 3);
    expect([without.markets.map((m) => m.created), without.count, without.more, without.refused]).toEqual([[7n, 5n], 6, true, [{ account: broken.account, why: 'a symbol that is not capital letters and digits' }]]);
    // What the node hands out twice, or for another program, pushes no market out of a list.
    const one = made[2];
    if (!one) throw new Error('no market');
    const crowded = await readMarkets(PROGRAM, answerOf(9, PROGRAM, [...Array.from({ length: 40 }, () => one), ...Array.from({ length: 40 }, (_, i) => ({ account: decode.decode(mintOf(i + 1)), data: one.data, owner: CREATOR })), ...made.slice(0, 2)]), 2);
    expect([crowded.markets.map((m) => m.created), crowded.count, crowded.more, crowded.refused.length]).toEqual([[7n, 4n], 3, true, 79]);
    // A list holds at least one market.
    for (const most of [0, -1, 1.5, Number.NaN, Number.POSITIVE_INFINITY]) await expect(readMarkets(PROGRAM, answerOf(9, PROGRAM, made), most), String(most)).rejects.toThrow(/a list holds at least one market/);
  });
});

describe('what a page does with text a creator typed', () => {
  it('shows it as text, with a mark that is seen in the place of every character that is not', () => {
    expect(shownText('Ghost Three')).toBe('Ghost Three');
    expect(shownText('幽霊マーケット')).toBe('幽霊マーケット');
    // A mark that turns the direction of what follows, a joiner nobody sees, a character of nobody's, a line of its own.
    expect(shownText('USD\u202eC')).toBe('USD\ufffdC');
    expect(shownText('PR\u200bV')).toBe('PR\ufffdV');
    expect(shownText('A\u2066B\u2069')).toBe('A\ufffdB\ufffd');
    expect(shownText('\ufeffX')).toBe('\ufffdX');
    expect(shownText('A\ue000B')).toBe('A\ufffdB');
    expect(shownText('A\u2028B')).toBe('A\ufffdB');
    // A space of another kind is a space.
    expect(shownText('A\u00a0B\u3000C')).toBe('A B C');
    expect(shownText('')).toBe('');
  });

  it('offers a link to follow only where it is a plain https address, and shows where it leads as a browser reads it', () => {
    expect(linkToFollow('https://example.invalid/ghost-three.json')).toBe('https://example.invalid/ghost-three.json');
    expect(linkToFollow('https://example.invalid')).toBe('https://example.invalid/');
    expect(linkToFollow('HTTPS://Example.Invalid/A')).toBe('https://example.invalid/A');
    // A host written in letters that look like others is shown as what it is.
    expect(linkToFollow('https://\u0430pple.invalid/x')).toBe('https://xn--pple-43d.invalid/x');
    for (const no of [
      '', ' ', 'example.invalid', 'http://example.invalid/', 'javascript:alert(1)', 'JavaScript:alert(1)', 'data:text/html,<script>alert(1)</script>', 'ftp://example.invalid/', 'file:///etc/passwd', 'blob:https://example.invalid/1',
      'https://user@example.invalid/', 'https://user:pass@example.invalid/', 'https://', 'https:///x', 'https:example.invalid', ' https://example.invalid/', 'https://example.invalid/ ', 'https://exa\u200bmple.invalid/', 'https://example.invalid/\u202e', 'ipfs://bafy', '//example.invalid/x',
    ]) {
      expect(linkToFollow(no), JSON.stringify(no)).toBeNull();
    }
  });

  it('says a row in words, every part of it text: nothing typed by a creator is taken for more', () => {
    const row: ListedRow = { mint: decode.decode(mintOf(81)), account: decode.decode(mintOf(82)), creator: decode.decode(mintOf(83)), feeBps: 300, name: '<img src=x onerror=alert(1)>', symbol: 'GHTHREE', link: 'javascript:alert(1)', state: 'curve', created: '69', opened: '84', graduated: null };
    const shown = shownRow(row);
    expect(shown).toEqual({ mint: row.mint, symbol: 'GHTHREE', name: '<img src=x onerror=alert(1)>', state: 'On its curve since slot 84', fee: '3% fee', creator: `created by ${row.creator.slice(0, 4)}…${row.creator.slice(-4)}`, link: 'javascript:alert(1)', follow: null });
    expect(shownRow({ ...row, link: 'https://example.invalid/a b' }).follow).toBe('https://example.invalid/a%20b');
    expect(shownRow({ ...row, link: 'https://example.invalid/a b' }).link).toBe('https://example.invalid/a%20b');
    expect(shownRow({ ...row, name: 'USD\u202eC', link: '' })).toMatchObject({ name: 'USD\ufffdC', link: '', follow: null });
    expect(stateWords({ state: 'created', created: '70', opened: null, graduated: null })).toBe('Created in slot 70, not open yet');
    expect(stateWords({ state: 'pool', created: '69', opened: '84', graduated: '190' })).toBe('A pool since slot 190: the curve is complete');
    expect([feeWords(200), feeWords(300), feeWords(400)]).toEqual(['2% fee', '3% fee', '4% fee']);
    expect([shortAddress('abcdefghijkl'), shortAddress('abcdefghijk')]).toEqual(['abcd…ijkl', 'abcdefghijk']);
    expect(countWords({ slot: '512', count: 0, markets: [] })).toBe('The engine has no market yet. As of slot 512.');
    expect(countWords({ slot: '512', count: 1, markets: [row] })).toBe('One market, newest first. As of slot 512.');
    expect(countWords({ slot: '512', count: 3, markets: [row, row, row] })).toBe('3 markets, newest first. As of slot 512.');
    expect(countWords({ slot: '512', count: 950, markets: [row, row] })).toBe('950 markets; the newest 2 are listed. As of slot 512.');
  });

  it('builds the list of the page of text and of nothing else, and has every part of it in the page', () => {
    const page = readFileSync(join(import.meta.dirname, '..', 'web', 'src', 'pages', 'ghost-engine-markets.ts'), 'utf8');
    const html = readFileSync(join(import.meta.dirname, '..', 'web', 'ghost-engine.html'), 'utf8');
    // Nothing is written into the page as markup, and nothing is run from text.
    for (const no of ['innerHTML', 'outerHTML', 'insertAdjacentHTML', 'document.write', 'eval(', 'new Function', 'srcdoc', 'DOMParser', 'createContextualFragment']) expect(page.includes(no), no).toBe(false);
    // A link is offered only through `follow`, opens apart from this page, and hands the other page nothing of this one.
    expect(page.match(/\.href = /g)).toEqual(['.href = ']);
    expect(page).toContain("anchor.href = row.follow;");
    expect(page).toContain("anchor.rel = 'noopener noreferrer nofollow';");
    // Every element the script looks for is in the page, once.
    const ids = [...page.matchAll(/(?:byId(?:<[A-Za-z]+>)?|setText)\('([a-z-]+)'/g)].map((m) => m[1] ?? '');
    expect([...new Set(ids)].sort()).toEqual(['engine-form', 'engine-market-title', 'engine-markets', 'engine-markets-again', 'engine-markets-form', 'engine-markets-state', 'engine-mint']);
    for (const id of new Set(ids)) expect(html.split(`id="${id}"`).length - 1, id).toBe(1);
    expect(html).toContain('<script type="module" src="/src/pages/ghost-engine-markets.ts"></script>');
    // The page's eight parts, in the order a visitor meets them: the market and what an order would get first, side by
    // side on a wide window; then what is one's own there; the list of every market after that. No part is numbered:
    // they are not steps.
    expect([...html.matchAll(/<section class="[a-z -]+" aria-labelledby="(engine-[a-z]+-title)">/g)].map((m) => m[1])).toEqual(['engine-market-title', 'engine-quote-title', 'engine-paid-title', 'engine-orders-title', 'engine-fees-title', 'engine-markets-title', 'engine-rules-title', 'engine-launch-title']);
    expect(html.split('<section ').length - 1).toBe(8);
    expect(html).toContain('<main class="engine-main">');
    expect(/<span class="eyebrow">\d/.test(html)).toBe(false);
  });
});

/** A node that answers the one question with what it was given, and counts what it was asked. */
function nodeOf(asked: unknown[][], answer: () => unknown): MarketsNode {
  return async (method, params) => {
    asked.push([method, ...params]);
    return answer();
  };
}
async function withServer(node: MarketsNode | undefined, program: string | undefined, run: (url: string, clock: { now: number }) => Promise<void>, rpcUrl?: string) {
  const clock = { now: 1_000_000 };
  const app = express();
  app.use('/api/ghost-engine/markets', ghostEngineMarketsRouter(rpcUrl, new RateLimiter(), { ...(node ? { node } : {}), program, now: () => clock.now }));
  const server = app.listen(0, '127.0.0.1');
  try {
    await new Promise<void>((resolve, reject) => { server.once('listening', resolve); server.once('error', reject); });
    await run(`http://127.0.0.1:${(server.address() as AddressInfo).port}/api/ghost-engine`, clock);
  } finally {
    await new Promise<void>((resolve, reject) => server.close((error) => (error ? reject(error) : resolve())));
  }
}

describe('the list of the engine\'s markets over this site', () => {
  it('hands out what the accounts say, newest first, and leaves out how often a market changed and when it last did', async () => {
    const a = await written(PROGRAM, { mint: mintOf(91), name: 'Ghost Three', symbol: 'GHTHREE', link: 'https://example.invalid/ghost-three.json', created: 69n, changes: 12n, phase: 1n, slot: 303n, opened: 84n, graduated: 190n });
    const b = await written(PROGRAM, { mint: mintOf(92), bps: 200n, name: 'Ghost Two', symbol: 'GHTWO', link: '', created: 70n });
    const asked: unknown[][] = [];
    await withServer(nodeOf(asked, () => answerOf(512, PROGRAM, [a, b])), PROGRAM, async (url) => {
      const got = await fetch(`${url}/markets`);
      expect([got.status, got.headers.get('cache-control')]).toEqual([200, 'no-store']);
      expect(await got.json()).toEqual({
        slot: '512',
        count: 2,
        markets: [
          { mint: decode.decode(mintOf(92)), account: b.account, creator: CREATOR, feeBps: 200, name: 'Ghost Two', symbol: 'GHTWO', link: '', state: 'created', created: '70', opened: null, graduated: null },
          { mint: decode.decode(mintOf(91)), account: a.account, creator: CREATOR, feeBps: 300, name: 'Ghost Three', symbol: 'GHTHREE', link: 'https://example.invalid/ghost-three.json', state: 'pool', created: '69', opened: '84', graduated: '190' },
        ],
      });
      // The node was asked the one question, of the program this site was told, and nothing a visitor said went into it.
      expect(asked).toEqual([['getProgramAccounts', ...marketsQuestion(PROGRAM)]]);
      await fetch(`${url}/markets?program=${CREATOR}&method=getAccountInfo&rpc=https://example.invalid`);
      expect(asked.length).toBe(1);
      // A page reads it through one client, and reads the same.
      const page = await listMarkets(fetch, url);
      expect([page.slot, page.count, page.markets.map((m) => m.symbol)]).toEqual(['512', 2, ['GHTWO', 'GHTHREE']]);
      expect(asked.length).toBe(1);
    });
  });

  it('keeps a list for a while, asks its node once for everybody who asks at one moment, and again when the while is over', async () => {
    const a = await written(PROGRAM, { mint: mintOf(93) });
    const asked: unknown[][] = [];
    let release: (() => void) | undefined;
    const slow: MarketsNode = async (method, params) => {
      asked.push([method, ...params]);
      await new Promise<void>((resolve) => { release = resolve; });
      return answerOf(600 + asked.length, PROGRAM, [a]);
    };
    await withServer(slow, PROGRAM, async (url, clock) => {
      const three = [fetch(`${url}/markets`), fetch(`${url}/markets`), fetch(`${url}/markets`)];
      while (release === undefined) await new Promise((resolve) => setTimeout(resolve, 5));
      await new Promise((resolve) => setTimeout(resolve, 30));
      release();
      expect((await Promise.all(three.map(async (r) => ((await (await r).json()) as { slot: string }).slot)))).toEqual(['601', '601', '601']);
      expect(asked.length).toBe(1);
      clock.now += 9_999;
      expect(((await (await fetch(`${url}/markets`)).json()) as { slot: string }).slot).toBe('601');
      expect(asked.length).toBe(1);
      clock.now += 2;
      release = undefined;
      const later = fetch(`${url}/markets`);
      while (release === undefined) await new Promise((resolve) => setTimeout(resolve, 5));
      (release as () => void)();
      expect(((await (await later).json()) as { slot: string }).slot).toBe('602');
      expect(asked.length).toBe(2);
    });
  });

  it('says that the engine is not connected where it was not told its node or its program, and asks no node then', async () => {
    const asked: unknown[][] = [];
    const node = nodeOf(asked, () => answerOf(1, PROGRAM, []));
    const code = async (url: string): Promise<[number, string]> => {
      const got = await fetch(`${url}/markets`);
      return [got.status, ((await got.json()) as { error: { code: string } }).error.code];
    };
    await withServer(undefined, PROGRAM, async (url) => expect(await code(url)).toEqual([503, 'ENGINE_NOT_CONNECTED']));
    await withServer(node, undefined, async (url) => expect(await code(url)).toEqual([503, 'ENGINE_NOT_CONNECTED']));
    await withServer(node, 'not an address', async (url) => expect(await code(url)).toEqual([503, 'ENGINE_NOT_CONNECTED']));
    // An address of a node that is none is no reason to fall over; and a node that is not this machine's is asked over https or not at all.
    await withServer(undefined, PROGRAM, async (url) => expect(await code(url)).toEqual([503, 'ENGINE_NOT_CONNECTED']), 'not an address');
    await withServer(undefined, PROGRAM, async (url) => expect(await code(url)).toEqual([503, 'ENGINE_NOT_CONNECTED']), 'http://example.invalid/');
    expect(asked).toEqual([]);
    // A program with no market yet is a list of none.
    await withServer(node, PROGRAM, async (url) => expect(await (await fetch(`${url}/markets`)).json()).toEqual({ slot: '1', count: 0, markets: [] }));
  });

  it('says only that the list could not be read when its node did not answer as a node does, and does not ask again at once', async () => {
    const asked: unknown[][] = [];
    let answer: () => unknown = () => { throw new Error('connect ECONNREFUSED 10.0.0.7:8899 api-key=SECRET'); };
    await withServer(nodeOf(asked, () => answer()), PROGRAM, async (url, clock) => {
      const first = await fetch(`${url}/markets`);
      expect(first.status).toBe(502);
      expect(await first.json()).toEqual({ error: { code: 'ENGINE_UNAVAILABLE', message: 'The markets of the GHOST engine could not be read.' } });
      expect((await fetch(`${url}/markets`)).status).toBe(502);
      expect(asked.length).toBe(1);
      clock.now += 3_001;
      answer = () => ({ context: { slot: 'now' }, value: 'everything' });
      expect((await fetch(`${url}/markets`)).status).toBe(502);
      expect(asked.length).toBe(2);
      clock.now += 3_001;
      answer = () => answerOf(700, PROGRAM, []);
      expect((await fetch(`${url}/markets`)).status).toBe(200);
      // A page is told that the engine has no list, in the words of this site and not of its node.
      clock.now += 10_001;
      answer = () => { throw new Error('SECRET'); };
      const told = await listMarkets(fetch, url).catch((error: unknown) => error);
      expect(told).toBeInstanceOf(EngineUnavailable);
      expect([(told as EngineUnavailable).code, (told as EngineUnavailable).message]).toEqual(['ENGINE_UNAVAILABLE', 'The markets of the GHOST engine could not be read.']);
    });
  });

  it('hands out the newest two hundred of more, says how many there are, and takes nothing from a visitor', async () => {
    // Two hundred and five, the five oldest of them not written as the program writes a market: a node that hands
    // such out is wrong about something, and this route does not find it out. It reads whole what it hands out,
    // the newest two hundred, and counts the rest.
    const entries = await Promise.all(Array.from({ length: ROWS_AN_ANSWER + 5 }, (_, i) => written(PROGRAM, { mint: new Uint8Array(32).fill(1).map((b, at) => (at === 0 ? i % 256 : at === 1 ? Math.floor(i / 256) + 1 : b)), created: BigInt(1_000 + i), ...(i < 5 ? { symbol: 'old' } : {}) })));
    const whole = await readMarkets(PROGRAM, answerOf(9_000, PROGRAM, entries), ROWS_AN_ANSWER + 5);
    expect([whole.markets.length, whole.refused.length, whole.count, whole.more]).toEqual([ROWS_AN_ANSWER, 5, ROWS_AN_ANSWER, false]);
    // An answer holds two hundred rows, whatever it is made of.
    const one = whole.markets[0];
    if (!one) throw new Error('no market was read');
    expect(listedAnswer({ slot: 1n, markets: Array.from({ length: ROWS_AN_ANSWER + 5 }, () => one), refused: [], count: ROWS_AN_ANSWER + 5, more: false }).markets.length).toBe(ROWS_AN_ANSWER);
    const asked: unknown[][] = [];
    // The node hands them out the oldest first: where a market stands in its answer says nothing.
    await withServer(nodeOf(asked, () => answerOf(9_000, PROGRAM, entries)), PROGRAM, async (url) => {
      const got = (await (await fetch(`${url}/markets`)).json()) as { count: number; markets: { created: string }[] };
      expect([got.count, got.markets.length, got.markets[0]?.created, got.markets[ROWS_AN_ANSWER - 1]?.created]).toEqual([ROWS_AN_ANSWER + 5, ROWS_AN_ANSWER, String(1_000 + ROWS_AN_ANSWER + 4), '1005']);
      // Nothing else is at this address: no market by itself, and nothing that is sent.
      for (const [path, method] of [['/markets/x', 'GET'], ['/markets', 'POST'], ['/markets', 'PUT'], ['/markets', 'DELETE'], [`/markets/${entries[0]?.account}`, 'GET']] as const) {
        const other = await fetch(`${url}${path}`, { method });
        expect([path, method, other.status, ((await other.json()) as { error: { code: string } }).error.code]).toEqual([path, method, 404, 'NOT_FOUND']);
      }
      expect(asked.length).toBe(1);
    });
  });

  it('lets one visitor ask only so often', async () => {
    const asked: unknown[][] = [];
    await withServer(nodeOf(asked, () => answerOf(1, PROGRAM, [])), PROGRAM, async (url) => {
      const statuses: number[] = [];
      for (let i = 0; i < 32; i++) statuses.push((await fetch(`${url}/markets`)).status);
      expect(statuses).toEqual([...Array.from({ length: 30 }, () => 200), 429, 429]);
      expect(asked.length).toBe(1);
      const told = await listMarkets(fetch, url).catch((error: unknown) => error);
      expect((told as EngineUnavailable).code).toBe('RATE_LIMIT');
    });
  });

  it('is read by a page that takes no row on trust: a row that is no row is left out, and an answer that is no list is none', async () => {
    const good = { mint: decode.decode(mintOf(95)), account: decode.decode(mintOf(96)), creator: CREATOR, feeBps: 300, name: 'Ghost Three', symbol: 'GHTHREE', link: '', state: 'curve', created: '69', opened: '84', graduated: null };
    expect(readListedAnswer({ slot: '5', count: 1, markets: [good] })).toEqual({ slot: '5', count: 1, markets: [good] });
    const bad: readonly Record<string, unknown>[] = [
      { mint: 'x' }, { account: 7 }, { creator: '0OIl' }, { feeBps: 250 }, { feeBps: '300' }, { name: '' }, { name: 'x'.repeat(33) }, { name: 7 }, { symbol: 'ghthree' }, { symbol: '' }, { link: 'x'.repeat(201) }, { link: null },
      { state: 'open' }, { created: 69 }, { created: '-1' }, { created: '069' }, { opened: 84 }, { graduated: '1e3' }, { opened: undefined },
    ];
    for (const change of bad) expect(readListedAnswer({ slot: '5', count: 1, markets: [{ ...good, ...change }] })?.markets, JSON.stringify(change)).toEqual([]);
    expect(readListedAnswer({ slot: '5', count: 3, markets: [null, good, 7, 'x', []] })?.markets).toEqual([good]);
    for (const no of [null, undefined, 7, [], {}, { slot: 5, count: 0, markets: [] }, { slot: '5', count: '0', markets: [] }, { slot: '5', count: -1, markets: [] }, { slot: '5', count: 0.5, markets: [] }, { slot: '5', count: 0 }, { slot: '5', count: 0, markets: {} }, { slot: '05', count: 0, markets: [] }]) {
      expect(readListedAnswer(no), JSON.stringify(no)).toBeNull();
    }
    // A page is handed at most as many rows as this site hands out, whatever came.
    expect(readListedAnswer({ slot: '5', count: 999, markets: Array.from({ length: ROWS_AN_ANSWER + 9 }, () => good) })?.markets.length).toBe(ROWS_AN_ANSWER);
    const said = async (body: unknown, status = 200): Promise<unknown> => listMarkets(async () => new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json' } }), '/api/ghost-engine/').catch((error: unknown) => (error as EngineUnavailable).code);
    expect(await said({ markets: 'none' })).toBe('BAD_ANSWER');
    expect(await said({ error: { code: 'ENGINE_NOT_CONNECTED', message: 'x' } }, 503)).toBe('ENGINE_NOT_CONNECTED');
    expect(await said('<html>', 500)).toBe('NO_ANSWER');
    expect(await listMarkets(async () => { throw new Error('offline'); }).catch((error: unknown) => (error as EngineUnavailable).code)).toBe('NO_ANSWER');
    let asked = '';
    await listMarkets(async (input) => { asked = String(input); return new Response(JSON.stringify({ slot: '5', count: 0, markets: [] })); }, '/api/ghost-engine/');
    expect(asked).toBe('/api/ghost-engine/markets');
  });

  it('hands out a list as it is, with nothing of what moves with every fill', async () => {
    const a = await written(PROGRAM, { mint: mintOf(97), created: 69n, changes: 12n, phase: 1n, slot: 303n, opened: 84n, graduated: 190n });
    const answer = listedAnswer(await readMarkets(PROGRAM, answerOf(512, PROGRAM, [a]), ROWS_AN_ANSWER));
    expect(Object.keys(answer).sort()).toEqual(['count', 'markets', 'slot']);
    expect(Object.keys(answer.markets[0] ?? {}).sort()).toEqual(['account', 'created', 'creator', 'feeBps', 'graduated', 'link', 'mint', 'name', 'opened', 'state', 'symbol']);
    expect(JSON.stringify(answer)).not.toMatch(/303|"12"|changes|lastChange/);
    expect(readListedAnswer(JSON.parse(JSON.stringify(answer)))).toEqual(answer);
  });
});

/**
 * Every transaction of the run that the ledger took and after which the run kept the account of a market, in the
 * order they were sent: its name, the slot it landed in, and the account as it was then.
 */
function keptMarkets(): { name: string; slot: bigint; data: Uint8Array }[] {
  const out: { name: string; slot: bigint; data: Uint8Array }[] = [];
  for (const sent of transactions()) {
    if (!/^\d{3}-/.test(sent.file)) continue;
    const name = sent.file.slice(4);
    let data: Uint8Array;
    try {
      data = accountAfter(name, 'market');
    } catch {
      continue; // the run kept no market account after this one
    }
    out.push({ name, slot: landed(name).slot, data });
  }
  return out;
}

describe.skipIf(!RUN)('the markets of a run of the engine, as its ledger kept them', () => {
  it('reads every account of a market the run kept, and says of each what the run had done to that market', async () => {
    const run = marketsOfTheRun();
    const service = ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(serviceSeed() as never)).viewingPublicKey().toBytes();
    const byMint = new Map(Object.entries(run).map(([label, market]) => [decode.decode(market.mint), { label, ...market }]));
    expect(byMint.size).toBeGreaterThanOrEqual(3);
    const kept = keptMarkets();
    expect(kept.length).toBeGreaterThanOrEqual(20);
    const last = new Map<string, { state: string; changes: bigint; created: bigint }>();
    for (const { name, slot, data } of kept) {
      const mint = decode.decode(data.subarray(732, 764));
      const of = byMint.get(mint);
      expect(of, `${name}: a market of the run`).toBeDefined();
      if (!of) continue;
      const account = (await marketAddress(TEST_PROGRAM, mint, service)).account;
      const read = await readMarketAccount(TEST_PROGRAM, account, data);
      expect(read.listed, `${name}: ${read.listed ? '' : read.why}`).toBe(true);
      if (!read.listed) continue;
      const market = read.market;
      // What the creator gave, as the run's test source names it.
      expect([market.mint, market.feeBps, market.name, market.symbol, market.link], name).toEqual([mint, of.bps, of.name, of.symbol, of.link]);
      // Each account was kept after a transaction that wrote it: the creation, or a change in that very slot.
      const before = last.get(mint);
      if (name.startsWith('create_')) {
        expect([market.state, market.changes, market.created, market.opened, market.graduated, market.lastChange], name).toEqual(['created', 0n, slot, null, null, null]);
      } else {
        expect(market.lastChange, name).toBe(slot);
        expect(market.changes, name).toBe((before?.changes ?? 0n) + 1n);
        expect(market.created, name).toBe(before?.created);
        if (before?.state === 'created') expect([market.state, market.opened], name).toEqual(['curve', slot]);
        if (before?.state === 'pool') expect(market.state, name).toBe('pool');
        if (before?.state === 'curve' && market.state === 'pool') expect(market.graduated, name).toBe(slot);
      }
      last.set(mint, { state: market.state, changes: market.changes, created: market.created });
      // Under another program the same bytes are no market: the address is not that program's.
      expect((await readMarketAccount(decode.decode(new Uint8Array(32).fill(85)), account, data)).listed, name).toBe(false);
    }
    // The run took one market through its whole life and left one on its curve.
    expect([...last.values()].map((m) => m.state).sort()).toContain('pool');
    expect([...last.values()].map((m) => m.state).sort()).toContain('curve');
  });

  it('lists the run\'s markets from what a node would hand out of them: newest first, each as the run left it', async () => {
    const service = ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(serviceSeed() as never)).viewingPublicKey().toBytes();
    const newest = new Map<string, Uint8Array>();
    for (const { data } of keptMarkets()) newest.set(decode.decode(data.subarray(732, 764)), data);
    const entries = await Promise.all([...newest].map(async ([mint, data]) => ({ account: (await marketAddress(TEST_PROGRAM, mint as Address, service)).account, data })));
    const list = await readMarkets(TEST_PROGRAM, answerOf(1_000, TEST_PROGRAM, entries), ROWS_AN_ANSWER);
    expect(list.refused).toEqual([]);
    expect([list.markets.length, list.count, list.more]).toEqual([newest.size, newest.size, false]);
    const created = list.markets.map((m) => m.created);
    expect(created).toEqual([...created].sort((a, b) => (a > b ? -1 : a < b ? 1 : 0)));
    const answer = listedAnswer(list);
    expect(readListedAnswer(JSON.parse(JSON.stringify(answer)))).toEqual(answer);
    expect(answer.markets.map((m) => m.symbol).sort()).toEqual(Object.values(marketsOfTheRun()).map((m) => m.symbol).sort());
  });
});

if (!RUN) describe('the markets of a run of the engine, as its ledger kept them', () => {
  it.skip(NO_RUN, () => {});
});
