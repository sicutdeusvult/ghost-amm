/**
 * The orders and the market creation a wallet builds with this repository's
 * code, held against a run of the engine: every instruction of that kind the
 * run sent is built here again from what its maker knew, byte for byte, and
 * every body the run's deposits carried is opened here with the service's
 * test key.
 *
 * The run was made with the pool's Rust SDK. What is built here is built with
 * the JavaScript SDK this repository pins. That the two agree on every byte
 * is what this file shows; it is not a given.
 */
import { address, getAddressDecoder } from '@solana/kit';
import { decodeRingDepositInstructionData } from '@heliuslabs/spr/internal';
import { ShieldedKeypair, SigningKey, X25519PublicKey, initializePoseidon } from '@heliuslabs/spr/keypair';
import { beforeAll, describe, expect, it } from 'vitest';
import { SUPPLY } from '../shared/src/ghost-engine/profile.js';
import {
  ADDRESS_BYTES, SOL_ASSET, TERMS_BYTES, type MarketAddress, type OrderTerms,
  createMarketData, creationDeposit, depositNoteHash, marketAddress, orderBody, orderHash, publicOrder, readTerms, ringElement, termsBytes,
} from '../shared/src/ghost-engine/order.js';
import { NO_RUN, RUN, fixtureBytes, hex, instructionData, markets, roles, same, script, serviceSeed, unhex, walletSeeds } from './ghost-engine-run.js';

/** The GHOST program of the engine's test runs: 32 bytes that are no key of anybody's. */
const PROGRAM = getAddressDecoder().decode(new Uint8Array(32).fill(84));
const keypair = (seed: Uint8Array): ShieldedKeypair => ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(seed as never));

beforeAll(async () => {
  await initializePoseidon();
});

describe('an order', () => {
  it('carries its terms in 25 bytes and reads them back', () => {
    const pay = keypair(new Uint8Array(32).fill(7)).shieldedAddress();
    const terms: OrderTerms = { side: 'sell', limit: 31_540_817n, lastSlot: 1_000_000n, nonce: 0xfeed_beef_0123_4567n, pay };
    const bytes = termsBytes(terms);
    expect(bytes.length).toBe(TERMS_BYTES);
    expect(hex(bytes)).toBe('02' + '5146e10100000000' + '40420f0000000000' + '67452301efbeedfe');
    expect(readTerms(bytes, pay)).toEqual(terms);
    expect(readTerms(bytes.subarray(1), pay)).toBeNull();
    expect(readTerms(Uint8Array.of(3, ...bytes.subarray(1)), pay)).toBeNull();
    const body = orderBody(new Uint8Array(32), terms);
    expect(body.length).toBe(32 + TERMS_BYTES + ADDRESS_BYTES);
    expect(same(body.subarray(32 + TERMS_BYTES), pay.toBytes())).toBe(true);
    // Another address to pay is another order.
    expect(same(orderHash(terms), orderHash({ ...terms, pay: keypair(new Uint8Array(32).fill(8)).shieldedAddress() }))).toBe(false);
    expect(same(orderHash(terms), orderHash({ ...terms, nonce: terms.nonce + 1n }))).toBe(false);
  });

  it('is refused where it could not be an order', async () => {
    const maker = keypair(new Uint8Array(32).fill(7));
    const market = await marketAddress(PROGRAM, address('So11111111111111111111111111111111111111112'), maker.viewingPublicKey().toBytes());
    const terms: OrderTerms = { side: 'buy', limit: 1n, lastSlot: 1n, nonce: 1n, pay: maker.shieldedAddress() };
    const ok = { market, terms, lamports: 1n, blinding: new Uint8Array(32), salt: new Uint8Array(16), viewTag: new Uint8Array(32) };
    expect(publicOrder(maker, ok).data[0]).toBe(2);
    expect(() => publicOrder(maker, { ...ok, terms: { ...terms, side: 'sell' } })).toThrow(RangeError);
    expect(() => publicOrder(maker, { ...ok, lamports: 0n })).toThrow(RangeError);
    expect(() => publicOrder(maker, { ...ok, blinding: new Uint8Array(32).fill(1) })).toThrow(RangeError);
    expect(() => publicOrder(maker, { ...ok, salt: new Uint8Array(15) })).toThrow(RangeError);
    expect(() => termsBytes({ ...terms, limit: 1n << 64n })).toThrow(RangeError);
  });
});

describe.skipIf(!RUN)('orders and markets against a run of the engine', () => {
  const service = (): ShieldedKeypair => keypair(serviceSeed());
  const marketOf = async (label: string): Promise<MarketAddress> => marketAddress(PROGRAM, getAddressDecoder().decode(markets()[label]?.mint ?? new Uint8Array(32)), service().viewingPublicKey().toBytes());

  it('derives the keys the run derived', () => {
    const public_ = roles();
    const seeds = { ...walletSeeds(), service: serviceSeed() };
    expect(Object.keys(seeds).length).toBeGreaterThanOrEqual(10);
    for (const [name, seed] of Object.entries(seeds)) {
      const keys = keypair(seed);
      expect(hex(keys.shieldedAddress().ownerHash()), name).toBe(public_[name]?.ownerHash);
      expect(hex(keys.viewingPublicKey().toBytes()), name).toBe(public_[name]?.viewing);
      expect(hex(keys.nullifierPublicKey()), name).toBe(public_[name]?.nullifier);
    }
  });

  it('builds every public order of the run again, byte for byte', async () => {
    const seeds = walletSeeds();
    const key = service();
    let built = 0;
    for (const line of script().filter((l) => l.kind === 'public')) {
      const sent = instructionData(line.name);
      expect([sent[0], sent[1]]).toEqual([2, 18]);
      const entry = decodeRingDepositInstructionData(sent.subarray(2)).deposits[0];
      expect(entry).toBeDefined();
      if (!entry) continue;
      const maker = keypair(seeds[line.detail['maker'] ?? ''] ?? new Uint8Array(32));
      const market = await marketOf(line.detail['market'] ?? '');
      // What the service reads: the blinding, the terms, the address to pay.
      const body = key.decryptRingDeposit(entry.encrypted.ciphertext, X25519PublicKey.fromBytes(entry.encrypted.txViewingPublicKey), entry.encrypted.salt);
      const terms: OrderTerms = { side: line.detail['side'] === '1' ? 'buy' : 'sell', limit: BigInt(line.detail['limit'] ?? '0'), lastSlot: BigInt(line.detail['expiry'] ?? '0'), nonce: BigInt(line.detail['nonce'] ?? '0'), pay: maker.shieldedAddress() };
      expect(hex(body.subarray(32)), line.name).toBe(hex(orderBody(new Uint8Array(32), terms).subarray(32)));
      // What its maker builds, from her own keys, the terms, and what she drew: the blinding, the salt, the tag.
      const again = publicOrder(maker, { market, terms, lamports: BigInt(line.detail['amount'] ?? '0'), blinding: body.subarray(0, 32), salt: entry.encrypted.salt, viewTag: entry.viewTag });
      expect(hex(again.orderHash), line.name).toBe(hex(entry.ringDataHash));
      expect(hex(again.data), line.name).toBe(hex(sent));
      built += 1;
    }
    expect(built).toBeGreaterThanOrEqual(10);
  });

  it('opens every body the deposits of the run carried for the service', async () => {
    const key = service();
    let entries = 0;
    const lengths = new Map<number, number>();
    for (const line of script().filter((l) => ['public', 'supply', 'junk'].includes(l.kind))) {
      const sent = instructionData(line.name);
      if (sent[0] !== 2 || sent[1] !== 18) continue;
      for (const entry of decodeRingDepositInstructionData(sent.subarray(2)).deposits) {
        if (entry.encrypted.ciphertext.length === 0) continue;
        const body = key.decryptRingDeposit(entry.encrypted.ciphertext, X25519PublicKey.fromBytes(entry.encrypted.txViewingPublicKey), entry.encrypted.salt);
        lengths.set(body.length, (lengths.get(body.length) ?? 0) + 1);
        entries += 1;
      }
    }
    expect(entries).toBeGreaterThanOrEqual(16);
    expect(lengths.get(32) ?? 0).toBeGreaterThanOrEqual(6);
    expect(lengths.get(32 + TERMS_BYTES + ADDRESS_BYTES) ?? 0).toBeGreaterThanOrEqual(10);
  });

  it('creates every market of the run again, byte for byte: the instruction and the two notes', async () => {
    const public_ = roles();
    const creator = keypair(walletSeeds()['creator'] ?? new Uint8Array(32));
    const key = service();
    const ring = ringElement(PROGRAM);
    let created = 0;
    for (const [index, [label, m]] of Object.entries(markets()).entries()) {
      const market = await marketOf(label);
      // The two notes, as the run deposited them: the supply and one lamport, each with its blinding as its body.
      const sent = instructionData(`supply_${label}`);
      const recorded = decodeRingDepositInstructionData(sent.subarray(2));
      expect(recorded.deposits.map((d) => [d.assetIndex, d.amount])).toEqual([[1, SUPPLY], [0, 1n]]);
      const blindings = recorded.deposits.map((d) => key.decryptRingDeposit(d.encrypted.ciphertext, X25519PublicKey.fromBytes(d.encrypted.txViewingPublicKey), d.encrypted.salt));
      const bump = recorded.assets[1]?.kind === 'spl' ? recorded.assets[1].splInterfaceBump : -1;
      const n = BigInt(2 * index);
      const note = (i: 0 | 1) => ({ blinding: blindings[i] ?? new Uint8Array(0), context: fixtureBytes('creation-context', n + BigInt(i)), salt: fixtureBytes('creation-salt', n + BigInt(i)).subarray(16), viewTag: fixtureBytes('creation-tag', n + BigInt(i)) });
      expect(hex(creationDeposit(creator, market, SUPPLY, bump, [note(0), note(1)])), label).toBe(hex(sent));
      // The instruction that creates the market names the hash of its first state and those two notes.
      const notes = [depositNoteHash(ring, m.mint, SUPPLY, new Uint8Array(32), recorded.deposits[0]?.ownerUtxoHash ?? new Uint8Array(0)), depositNoteHash(ring, SOL_ASSET, 1n, new Uint8Array(32), recorded.deposits[1]?.ownerUtxoHash ?? new Uint8Array(0))] as const;
      const data = createMarketData({ config: { market, ring, bps: m.bps, creatorOwnerHash: unhex(public_['creator']?.ownerHash ?? ''), platformOwnerHash: unhex(public_['platform']?.ownerHash ?? '') }, notes, name: m.name, symbol: m.symbol, link: m.link });
      expect(hex(data), label).toBe(hex(instructionData(`create_${label}`)));
      created += 1;
    }
    expect(created).toBe(3);
  });
});

if (!RUN) describe('orders and markets against a run of the engine', () => {
  it.skip(NO_RUN, () => {});
});
