/** What the engine's page does with numbers and addresses: whole numbers in, text out, nothing through a float. */
import { describe, expect, it } from 'vitest';
import { ShieldedKeypair, SigningKey, initializePoseidon } from '@heliuslabs/spr/keypair';
import { type Address, getAddressDecoder } from '@solana/kit';
import { type EngineLedger, FlowError } from '../shared/src/ghost-engine/flows.js';
import { type OrderTerms, marketAddress, orderHash, publicOrderNote } from '../shared/src/ghost-engine/order.js';
import { EngineUnavailable } from '../shared/src/ghost-engine/site.js';
import {
  type KeptOrder, PAID_PAGES, PAID_TRANSACTIONS, fateWords, goodForWords, keepOrder, keptOrders, keptTerms, lamportsPerToken, limitOfOneToken, mintHex, noteWords, paidWords, phaseWords, priceOfOneToken, readWords, remembering, typed, units,
  whyNot,
} from '../web/src/ghost-engine.js';

describe('the engine page', () => {
  it('writes an amount with its decimals and no rounding', () => {
    expect(units(33_700_000_000n, 9)).toBe('33.7');
    expect(units(419_000_000_000n, 9, 4)).toBe('419');
    expect(units(28_271_009_510_088n, 6)).toBe('28,271,009.510088');
    expect(units(1n, 9)).toBe('0.000000001');
    expect(units(1_234_567_890_123_456_789n, 9, 2)).toBe('1,234,567,890.12');
    expect(units(0n, 9)).toBe('0');
  });

  it('reads an amount somebody typed, or refuses it', () => {
    expect(typed('1', 9)).toBe(1_000_000_000n);
    expect(typed(' 0.5 ', 9)).toBe(500_000_000n);
    expect(typed('1,000.25', 6)).toBe(1_000_250_000n);
    expect(typed('0.000000001', 9)).toBe(1n);
    for (const no of ['', '0', '0.0', '-1', '1e9', '0.0000000001', 'abc', '1.2.3', '.5']) expect(typed(no, 9), no).toBeNull();
  });

  it('turns a token address into the 32 bytes the engine names a market by', () => {
    expect(mintHex('So11111111111111111111111111111111111111112')).toBe('069b8857feab8184fb687f634618c035dac439dc1aeb3b5598a0f00000000001');
    expect(mintHex(' 11111111111111111111111111111111 ')).toBe('00'.repeat(32));
    expect(() => mintHex('not an address')).toThrow();
  });

  it('says what a token costs and where a market stands', () => {
    expect(lamportsPerToken(30_000_000_000n)).toBe(30n);
    expect(lamportsPerToken(420_000_000_000n)).toBe(420n);
    expect(phaseWords('curve')).toBe('On its curve, up to 420 SOL');
    expect(phaseWords('pool')).toContain('pool');
  });

  it('says what one token costs, and what an order pays for one at most, in SOL and without rounding up', () => {
    expect(priceOfOneToken(30_000_000_000n)).toBe('0.00000003');
    expect(priceOfOneToken(31_800_000_000n)).toBe('0.0000000318');
    expect(priceOfOneToken(420_000_000_000n)).toBe('0.00000042');
    expect(priceOfOneToken(33_333_333_333n)).toBe('0.000000033333');
    // A limit is lamports for a base unit, times a million million: 32,786,000 of them are 32.786 lamports a token.
    expect(limitOfOneToken(32_786_000n)).toBe('0.000000032786');
    expect(limitOfOneToken(1_000_000_000_000_000n)).toBe('1');
  });

  it('says for how long an order may be filled', () => {
    expect([150n, 750n, 9_000n, 18_000n].map(goodForWords)).toEqual(['about a minute', 'about 5 minutes', 'about an hour', 'about 2 hours']);
  });

  it('says why something did not get through, in a sentence, and passes on what the ledger said', () => {
    expect(whyNot(new FlowError('FAILED', 'market', 'The transaction failed on the ledger.', '{"InstructionError":[1,{"Custom":7010}]}'))).toBe('The transaction failed on the ledger. ({"InstructionError":[1,{"Custom":7010}]})');
    expect(whyNot(new FlowError('BAD_FORM', 'token', 'A symbol is 1 to 10 capital letters and digits.', 'x'))).toBe('A symbol is 1 to 10 capital letters and digits.');
    expect(whyNot(new EngineUnavailable('ENGINE_NOT_CONNECTED', 'x'))).toBe('The GHOST engine is not connected to this site.');
    expect(whyNot(new EngineUnavailable('RATE_LIMIT', 'x'))).toBe('Asked too often. Wait a minute.');
    expect(whyNot(new EngineUnavailable('NO_ANSWER', 'x'))).toBe('The GHOST engine did not answer.');
    expect(whyNot(new Error('Unlock or create a wallet first.'))).toBe('Unlock or create a wallet first.');
    expect(whyNot(undefined)).toBe('That did not work.');
  });

  it('keeps the orders a wallet made in a browser, each wallet\'s by itself, and reads nothing it did not write', () => {
    const kept = new Map<string, string>();
    const keeps = { getItem: (key: string) => kept.get(key) ?? null, setItem: (key: string, value: string) => void kept.set(key, value) };
    const order = (n: number): KeptOrder => ({ mint: 'So11111111111111111111111111111111111111112', signature: `sig${n}`, orderHash: 'ab'.repeat(32), lamports: '1000000000', limit: '32786000', lastSlot: '888', nonce: String(n), blinding: '00'.repeat(32), madeAt: n });
    expect(keptOrders(keeps, 'alice')).toEqual([]);
    keepOrder(keeps, 'alice', order(1));
    keepOrder(keeps, 'alice', order(2));
    keepOrder(keeps, 'alice', order(2));
    keepOrder(keeps, 'bob', order(3));
    expect(keptOrders(keeps, 'alice').map((o) => o.signature)).toEqual(['sig2', 'sig1']);
    expect(keptOrders(keeps, 'bob').map((o) => o.signature)).toEqual(['sig3']);
    // What is there and is not an order of this page is left out, not shown.
    kept.set('ghost-engine:orders:carol', JSON.stringify([order(4), { ...order(5), limit: '<script>' }, 'x', null, { signature: 'sig6' }]));
    expect(keptOrders(keeps, 'carol').map((o) => o.signature)).toEqual(['sig4']);
    kept.set('ghost-engine:orders:dave', 'not json');
    expect(keptOrders(keeps, 'dave')).toEqual([]);
    for (let n = 10; n < 230; n++) keepOrder(keeps, 'erin', order(n));
    expect(keptOrders(keeps, 'erin').length).toBe(200);
  });

  it('makes the terms and the note of an order again from what the browser kept, and says in words what became of it', async () => {
    await initializePoseidon();
    const hex = (bytes: Uint8Array): string => Buffer.from(bytes).toString('hex');
    const decode = getAddressDecoder();
    const [program, mint] = [decode.decode(new Uint8Array(32).fill(84)), decode.decode(new Uint8Array(32).fill(71))];
    const addressOf = (seed: number) => ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(new Uint8Array(32).fill(seed) as never)).shieldedAddress();
    const [pay, service] = [addressOf(31), addressOf(9)];
    const market = await marketAddress(program, mint, service.viewingPublicKey.toBytes());
    const terms: OrderTerms = { side: 'buy', limit: 33_770n, lastSlot: 5_750n, nonce: 1_932_287_472_935_555_589n, pay };
    const blinding = Uint8Array.of(0, ...new Uint8Array(31).fill(9));
    const kept: KeptOrder = { mint, signature: 'sig1', orderHash: hex(orderHash(terms)), lamports: '2000000000', limit: '33770', lastSlot: '5750', nonce: '1932287472935555589', blinding: hex(blinding), madeAt: 1 };
    const again = keptTerms(kept, program, market, pay);
    // The terms the order was made with, and the note the pool appended for it: what its maker's flow handed back.
    expect([again?.terms.side, again?.terms.limit, again?.terms.lastSlot, again?.terms.nonce, hex(again?.terms.pay.toBytes() ?? new Uint8Array())]).toEqual(['buy', 33_770n, 5_750n, 1_932_287_472_935_555_589n, hex(pay.toBytes())]);
    expect(hex(again?.note ?? new Uint8Array())).toBe(hex(publicOrderNote(program, { market, terms, lamports: 2_000_000_000n, blinding })));
    // Another wallet's address, or anything of the order that is not as it was kept, and it is no order of this
    // wallet: the terms do not make the hash that was kept. What is not a number or not hex is none either.
    expect(keptTerms(kept, program, market, addressOf(32))).toBeNull();
    for (const bent of [{ limit: '33771' }, { lastSlot: '5751' }, { nonce: '1' }, { orderHash: 'ab'.repeat(32) }, { limit: '0x10' }, { nonce: '' }, { lamports: 'many' }, { blinding: 'zz' }, { blinding: '01'.repeat(32) }, { lamports: '0' }]) expect(keptTerms({ ...kept, ...bent }, program, market, pay), JSON.stringify(bent)).toBeNull();
    // Another amount is another note, and its terms are still the order's: no payment would be found for it.
    expect(hex(keptTerms({ ...kept, lamports: '2000000001' }, program, market, pay)?.note ?? new Uint8Array())).not.toBe(hex(again?.note ?? new Uint8Array()));
    // What became of it, in words.
    const paidAt = { signature: 'x', slot: 812n, leaves: [14n] };
    expect(fateWords({ state: 'filled', ...paidAt }, false)).toBe('filled in slot 812');
    expect(fateWords({ state: 'paid_back', ...paidAt }, false)).toBe('not filled, and paid back in slot 812');
    expect(fateWords({ state: 'waiting' }, false)).toBe('waiting: it can still be filled');
    expect(fateWords({ state: 'lapsed' }, false)).toBe('not filled, and its last slot has passed: it is paid back when the service next has nothing else to do');
    // Where older transactions were not read, an order that was not found is not said to be waiting.
    for (const state of ['waiting', 'lapsed'] as const) expect(fateWords({ state }, true)).toBe('not paid in what was read of this market; older transactions, if there are any, were not read');
    // What was found was found, however much was read.
    expect(fateWords({ state: 'filled', ...paidAt }, true)).toBe('filled in slot 812');
    expect(fateWords(null, false)).toBe('what became of it cannot be told from what this browser kept');
  });

  it('asks the ledger for a page of a history and for a transaction once in one look, and again for what it could not have', async () => {
    const asked: string[] = [];
    let fails = 1;
    const ledger = {
      slot: async () => 9n,
      async history(address: Address, limit: number, before?: string) {
        asked.push(`history ${address} ${limit} ${before ?? '-'}`);
        return [{ signature: 's1', slot: 5n, failed: false }];
      },
      async transaction(signature: string) {
        asked.push(`transaction ${signature}`);
        if (signature === 'lost' && fails-- > 0) throw new Error('the node is away');
        return { signature, slot: 5n, failed: false, groups: [] };
      },
    } as unknown as EngineLedger;
    const one = remembering(ledger);
    const market = 'So11111111111111111111111111111111111111112' as Address;
    expect([await one.history(market, 10), await one.history(market, 10), await one.history(market, 10, 's1')].map((page) => page.length)).toEqual([1, 1, 1]);
    expect([(await one.transaction('s1'))?.signature, (await one.transaction('s1'))?.signature, await one.slot()]).toEqual(['s1', 's1', 9n]);
    expect(asked).toEqual([`history ${market} 10 -`, `history ${market} 10 s1`, 'transaction s1']);
    // What failed is not remembered: it is asked for again.
    await expect(one.transaction('lost')).rejects.toThrow('the node is away');
    expect((await one.transaction('lost'))?.signature).toBe('lost');
    expect(asked.filter((line) => line === 'transaction lost').length).toBe(2);
    // Another look is another reading.
    await remembering(ledger).history(market, 10);
    expect(asked.filter((line) => line === `history ${market} 10 -`).length).toBe(2);
  });

  it('says what a market paid a wallet: each note in its own unit, and how much of the market\'s history was read', () => {
    const mint = 'WNUeVPqzUj2gVcHfZFXQJpGGXypjrbQnwaxRXiCcteF';
    const sol = '11111111111111111111111111111111';
    const note = (asset: string, amount: bigint, spent = false, paidBack = false) => ({ asset: asset as never, amount, slot: 78n, spent, paidBack });
    // A note of the market's token is in tokens of six decimals; any other note a market pays is lamports.
    expect(noteWords(note(mint, 60_409_924_487_594n), mint)).toBe('60,409,924.487594 tokens, paid in slot 78');
    expect(noteWords(note(sol, 23_400_000n), mint)).toBe('0.0234 SOL, paid in slot 78');
    expect(noteWords(note(mint, 1n, true), mint)).toBe('0.000001 tokens, paid in slot 78, spent since');
    // An order paid back is said to be one: it is what the order held, come back, and no payment.
    expect(noteWords(note(sol, 1_000_000_000n, false, true), mint)).toBe('1 SOL, paid back in slot 78: an order of yours that was not filled');
    expect(noteWords(note(mint, 2_500_000n, true, true), mint)).toBe('2.5 tokens, paid back in slot 78: an order of yours that was not filled, spent since');
    expect(readWords({ transactions: 1, tried: 1, more: false })).toBe('One transaction of this market, one output tried');
    expect(readWords({ transactions: 5, tried: 13, more: false })).toBe('5 transactions of this market, 13 outputs tried');
    expect(readWords({ transactions: 50, tried: 150, more: true })).toBe('50 transactions of this market, 150 outputs tried. Older transactions of this market, if there are any, were not read');
    const held = (spent: readonly boolean[], more = false) => ({ notes: spent.map((s) => ({ spent: s })) as never, more });
    expect(paidWords(held([]))).toBe('This market has paid this wallet nothing.');
    expect(paidWords(held([], true))).toBe('None of what was read is yours. Older transactions of this market, if there are any, were not read.');
    expect(paidWords(held([false]))).toBe('One note of yours. It is unspent, as far as the transactions that were read go.');
    expect(paidWords(held([false, false]))).toBe('2 notes of yours. All of them are unspent, as far as the transactions that were read go.');
    expect(paidWords(held([false, true, true]))).toBe('3 notes of yours. 1 of them is unspent, as far as the transactions that were read go.');
    expect(paidWords(held([false, false, true]))).toBe('3 notes of yours. 2 of them are unspent, as far as the transactions that were read go.');
    expect(paidWords(held([true]))).toBe('One note of yours. It was spent, as far as the transactions that were read go.');
    expect(paidWords(held([true, true]))).toBe('2 notes of yours. All of them were spent, as far as the transactions that were read go.');
    // What one look reads at most: so many pages of the relay's ten.
    expect([PAID_PAGES, PAID_TRANSACTIONS]).toEqual([5, 50]);
    expect(whyNot(new FlowError('NO_KEYS', 'notes', 'This wallet cannot read notes: it holds no keys of the pool.'))).toBe('This wallet cannot read notes: it holds no keys of the pool.');
  });
});
