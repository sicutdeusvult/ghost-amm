/**
 * The instructions a wallet sends to the GHOST program, whole, held against a
 * run of the engine: for every public order, every creation of a market and
 * every opening the run sent, the instruction built here names the same
 * program and the same accounts in the same order, each with what may be done
 * to it, and carries the same data.
 *
 * The run's transactions are read with this repository's own reader of
 * version 1 messages. That it reads what the engine's Rust code wrote is the
 * first thing this file shows.
 */
import { AccountRole, type Address, type Blockhash, type Instruction, createKeyPairSignerFromPrivateKeyBytes, getAddressDecoder, mergeRoles } from '@solana/kit';
import { decodeRingDepositInstructionData } from '@heliuslabs/spr/internal';
import { ShieldedKeypair, SigningKey, X25519PublicKey, initializePoseidon } from '@heliuslabs/spr/keypair';
import { beforeAll, describe, expect, it } from 'vitest';
import { openingFixture } from './ghost-engine-opening.js';
import { readOpening } from '../shared/src/ghost-engine/doors.js';
import { drawBlinding, drawCreationNote, drawElement, drawNonce, drawSalt, drawViewTag } from '../shared/src/ghost-engine/draw.js';
import {
  COMPUTE_UNITS, SYSTEM_PROGRAM, TOKEN_PROGRAM,
  createMarketInstruction, creationDepositInstruction, doorInstruction, ghostTransaction, marketCreationInstructions, publicOrderInstruction,
} from '../shared/src/ghost-engine/instructions.js';
import { type MarketAddress, type OrderTerms, SOL_ASSET, depositNoteHash, marketAddress, ringElement } from '../shared/src/ghost-engine/order.js';
import { type FeeTierBps, SUPPLY } from '../shared/src/ghost-engine/profile.js';
import { decompileMessage } from '../shared/src/tx.js';
import { NO_RUN, RUN, exchanges, fixtureBytes, hex, markets, roles, script, serviceSeed, transaction, transactions, unhex, walletSeeds } from './ghost-engine-run.js';

const decode = getAddressDecoder();
/** The GHOST program of the engine's test runs: 32 bytes that are no key of anybody's. */
const PROGRAM = decode.decode(new Uint8Array(32).fill(84));
const keypair = (seed: Uint8Array): ShieldedKeypair => ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(seed as never));
const walletOf = async (seed: Uint8Array): Promise<Address> => (await createKeyPairSignerFromPrivateKeyBytes(seed)).address;
const signs = (role: AccountRole): boolean => role === AccountRole.WRITABLE_SIGNER || role === AccountRole.READONLY_SIGNER;

/** An instruction as one line: the program, every account with what may be done to it, the data. */
const line = (i: Instruction | undefined): string =>
  i === undefined ? 'no instruction' : `${i.programAddress} ${(i.accounts ?? []).map((a) => `${a.address}:${a.role}`).join(',')} ${hex(new Uint8Array(i.data ?? []))}`;

/**
 * An instruction as a transaction can carry it. A message says once for each address what may be done to it. An
 * instruction that names an address twice, once to be written to and once only to be read, reads back with the
 * more that was asked for in both places.
 */
const asCarried = (i: Instruction): Instruction => {
  const most = new Map<string, AccountRole>();
  for (const a of i.accounts ?? []) most.set(a.address, mergeRoles(most.get(a.address) ?? AccountRole.READONLY, a.role));
  return { ...i, accounts: (i.accounts ?? []).map((a) => ({ address: a.address, role: most.get(a.address) ?? a.role })) };
};

const envelope = (payer: Address, computeUnits: number) => ({ payer, lifetime: { blockhash: decode.decode(new Uint8Array(32).fill(9)) as string as Blockhash, lastValidBlockHeight: 1_000n }, computeUnits });

beforeAll(async () => {
  await initializePoseidon();
});

describe('an instruction of the engine and its transaction', () => {
  const creator = decode.decode(new Uint8Array(32).fill(7));
  const other = decode.decode(new Uint8Array(32).fill(8));
  const instruction: Instruction = {
    programAddress: PROGRAM,
    accounts: [
      { address: other, role: AccountRole.WRITABLE },
      { address: creator, role: AccountRole.WRITABLE_SIGNER },
      { address: TOKEN_PROGRAM, role: AccountRole.READONLY },
      { address: SYSTEM_PROGRAM, role: AccountRole.READONLY },
    ],
    data: Uint8Array.of(4, 1, 2, 3),
  };

  it('travels in a transaction of version 1 that reads back as it was made', () => {
    const tx = ghostTransaction(instruction, envelope(creator, COMPUTE_UNITS.createMarket));
    const back = decompileMessage(new Uint8Array(tx.messageBytes));
    expect(back.version).toBe(1);
    expect(back.feePayer).toBe(creator);
    expect(back.instructions.length).toBe(1);
    expect(line(back.instructions[0])).toBe(line(instruction));
    // The units it asks for and what it offers for them stand in the message: no instruction for the compute budget.
    expect(back.computeUnitLimit).toBe(60_000);
    expect(back.priorityFeeLamports).toBe(60n);
    expect(decompileMessage(new Uint8Array(ghostTransaction(instruction, { ...envelope(creator, COMPUTE_UNITS.opening), microLamportsPerUnit: 2_500 }).messageBytes)).priorityFeeLamports).toBe(1_250n);
    // One signature place, and nobody has signed yet.
    expect(Object.keys(tx.signatures)).toEqual([creator]);
    expect(tx.signatures[creator]).toBeNull();
  });

  it('is refused where another wallet than the one that pays would have to sign', () => {
    expect(() => ghostTransaction(instruction, envelope(other, COMPUTE_UNITS.createMarket))).toThrow(RangeError);
    const two: Instruction = { ...instruction, accounts: [...(instruction.accounts ?? []), { address: other, role: AccountRole.READONLY_SIGNER }] };
    expect(() => ghostTransaction(two, envelope(creator, COMPUTE_UNITS.createMarket))).toThrow(RangeError);
  });

  it('accepts a complete opening only for the expected program, market and creator', async () => {
    const { handed, market } = await openingFixture(PROGRAM, other, creator);
    const expected = { creator, market, program: PROGRAM };
    const taken = (await doorInstruction(handed, expected)).instruction;
    expect(taken.programAddress).toBe(PROGRAM);
    expect(taken.accounts[0]).toEqual({ address: market, role: AccountRole.WRITABLE });
    expect(taken.accounts[1]).toEqual({ address: creator, role: AccountRole.WRITABLE_SIGNER });
    await expect(doorInstruction(handed, { ...expected, creator: other })).rejects.toThrow(RangeError);
    await expect(doorInstruction({ ...handed, data: 'zz' }, expected)).rejects.toThrow(RangeError);
  });
});

describe('what a wallet draws', () => {
  it('is of the length it is used at, begins with a zero byte where it is a number of the pool, and is never the same twice', () => {
    for (const draw of [drawElement, drawBlinding, drawViewTag]) {
      const [a, b] = [draw(), draw()];
      expect([a.length, a[0], b.length, b[0]]).toEqual([32, 0, 32, 0]);
      expect(hex(a)).not.toBe(hex(b));
      expect(a.subarray(1).some((x) => x !== 0)).toBe(true);
    }
    expect([drawSalt().length, hex(drawSalt()) === hex(drawSalt())]).toEqual([16, false]);
    const nonces = new Set([drawNonce(), drawNonce(), drawNonce(), drawNonce()]);
    expect(nonces.size).toBe(4);
    for (const n of nonces) expect(n >= 0n && n < 1n << 64n).toBe(true);
    const note = drawCreationNote();
    expect([note.blinding.length, note.blinding[0], note.context.length, note.context[0], note.salt.length, note.viewTag.length]).toEqual([32, 0, 32, 0, 16, 32]);
    expect(hex(note.blinding)).not.toBe(hex(note.context));
  });
});

describe.skipIf(!RUN)('instructions and transactions against a run of the engine', () => {
  const service = (): ShieldedKeypair => keypair(serviceSeed());
  const marketOf = async (label: string): Promise<MarketAddress> => marketAddress(PROGRAM, decode.decode(markets()[label]?.mint ?? new Uint8Array(32)), service().viewingPublicKey().toBytes());

  it('reads every transaction the run signed: version 1, one instruction, one signer who pays', () => {
    const all = transactions();
    const units = new Map<number, number>();
    for (const t of all) {
      const m = decompileMessage(t.message);
      expect(m.version, t.file).toBe(1);
      expect(m.instructions.length, t.file).toBe(1);
      const signers = (m.instructions[0]?.accounts ?? []).filter((a) => signs(a.role)).map((a) => a.address);
      expect(signers.every((s) => s === m.feePayer), t.file).toBe(true);
      // What the engine offers for a compute unit: a thousandth of a lamport, for the whole of what it asks for.
      expect(m.priorityFeeLamports, t.file).toBe(BigInt(Math.ceil((m.computeUnitLimit ?? 0) / 1_000)));
      units.set(m.computeUnitLimit ?? 0, (units.get(m.computeUnitLimit ?? 0) ?? 0) + 1);
    }
    expect(all.length).toBeGreaterThanOrEqual(75);
    expect([...units.keys()].sort((a, b) => a - b)).toEqual([60_000, 200_000, 280_000, 350_000, 500_000]);
  });

  it('builds the instruction of every public order of the run, with its accounts', async () => {
    const seeds = walletSeeds();
    const key = service();
    let built = 0;
    for (const l of script().filter((x) => x.kind === 'public')) {
      const sent = decompileMessage(transaction(l.name).message);
      const recorded = sent.instructions[0];
      const seed = seeds[l.detail['maker'] ?? ''] ?? new Uint8Array(32);
      const wallet = await walletOf(seed);
      const maker = keypair(seed);
      expect(sent.feePayer, l.name).toBe(wallet);
      const entry = decodeRingDepositInstructionData(new Uint8Array(recorded?.data ?? []).subarray(2)).deposits[0];
      expect(entry).toBeDefined();
      if (!entry) continue;
      // What its maker drew when she made it: the blinding is in the body the service reads, the salt and the tag in the entry.
      const body = key.decryptRingDeposit(entry.encrypted.ciphertext, X25519PublicKey.fromBytes(entry.encrypted.txViewingPublicKey), entry.encrypted.salt);
      const terms: OrderTerms = { side: 'buy', limit: BigInt(l.detail['limit'] ?? '0'), lastSlot: BigInt(l.detail['expiry'] ?? '0'), nonce: BigInt(l.detail['nonce'] ?? '0'), pay: maker.shieldedAddress() };
      const order = await publicOrderInstruction(PROGRAM, wallet, maker, { market: await marketOf(l.detail['market'] ?? ''), terms, lamports: BigInt(l.detail['amount'] ?? '0'), blinding: body.subarray(0, 32), salt: entry.encrypted.salt, viewTag: entry.viewTag });
      expect(line(order.instruction), l.name).toBe(line(recorded));
      expect(hex(order.built.orderHash), l.name).toBe(hex(entry.ringDataHash));
      expect([sent.computeUnitLimit, sent.priorityFeeLamports], l.name).toEqual([COMPUTE_UNITS.deposit, 200n]);
      // The transaction this repository makes of it carries that instruction, and asks and offers what the run's did.
      const again = decompileMessage(new Uint8Array(ghostTransaction(order.instruction, envelope(wallet, COMPUTE_UNITS.deposit)).messageBytes));
      expect([line(again.instructions[0]), again.feePayer, again.computeUnitLimit, again.priorityFeeLamports], l.name).toEqual([line(recorded), wallet, sent.computeUnitLimit, sent.priorityFeeLamports]);
      built += 1;
    }
    expect(built).toBeGreaterThanOrEqual(10);
  });

  it('builds the two instructions that create each market of the run, with their accounts', async () => {
    const public_ = roles();
    const seed = walletSeeds()['creator'] ?? new Uint8Array(32);
    const wallet = await walletOf(seed);
    const creator = keypair(seed);
    const key = service();
    const ring = ringElement(PROGRAM);
    let created = 0;
    for (const [index, [label, m]] of Object.entries(markets()).entries()) {
      const market = await marketOf(label);
      // The deposit of the two notes: the whole supply and one lamport, each with what the run drew for it.
      const supplied = decompileMessage(transaction(`supply_${label}`).message);
      const recorded = decodeRingDepositInstructionData(new Uint8Array(supplied.instructions[0]?.data ?? []).subarray(2));
      const blindings = recorded.deposits.map((d) => key.decryptRingDeposit(d.encrypted.ciphertext, X25519PublicKey.fromBytes(d.encrypted.txViewingPublicKey), d.encrypted.salt));
      const n = BigInt(2 * index);
      const note = (i: 0 | 1) => ({ blinding: blindings[i] ?? new Uint8Array(0), context: fixtureBytes('creation-context', n + BigInt(i)), salt: fixtureBytes('creation-salt', n + BigInt(i)).subarray(16), viewTag: fixtureBytes('creation-tag', n + BigInt(i)) });
      const deposit = await creationDepositInstruction(PROGRAM, wallet, creator, market, [note(0), note(1)]);
      expect(line(deposit), label).toBe(line(supplied.instructions[0]));
      expect([supplied.feePayer, supplied.computeUnitLimit, supplied.priorityFeeLamports], label).toEqual([wallet, COMPUTE_UNITS.deposit, 200n]);
      // The creation itself names the hash of the market's first state and those two notes.
      const notes = [depositNoteHash(ring, m.mint, SUPPLY, new Uint8Array(32), recorded.deposits[0]?.ownerUtxoHash ?? new Uint8Array(0)), depositNoteHash(ring, SOL_ASSET, 1n, new Uint8Array(32), recorded.deposits[1]?.ownerUtxoHash ?? new Uint8Array(0))] as const;
      const create = createMarketInstruction(PROGRAM, wallet, { config: { market, ring, bps: m.bps, creatorOwnerHash: unhex(public_['creator']?.ownerHash ?? ''), platformOwnerHash: unhex(public_['platform']?.ownerHash ?? '') }, notes, name: m.name, symbol: m.symbol, link: m.link });
      const sent = decompileMessage(transaction(`create_${label}`).message);
      expect(line(create), label).toBe(line(sent.instructions[0]));
      expect([sent.feePayer, sent.computeUnitLimit, sent.priorityFeeLamports], label).toEqual([wallet, COMPUTE_UNITS.createMarket, 60n]);
      created += 1;
    }
    expect(created).toBe(3);
  });

  it('makes both instructions of a creation from what a creator decides and draws, and they are the run\'s', async () => {
    const seed = walletSeeds()['creator'] ?? new Uint8Array(32);
    const wallet = await walletOf(seed);
    const key = service();
    let created = 0;
    for (const [index, [label, m]] of Object.entries(markets()).entries()) {
      // What the run's creator drew: the blindings are in the bodies the service reads, the rest the run derives.
      const supplied = decompileMessage(transaction(`supply_${label}`).message);
      const recorded = decodeRingDepositInstructionData(new Uint8Array(supplied.instructions[0]?.data ?? []).subarray(2));
      const blindings = recorded.deposits.map((d) => key.decryptRingDeposit(d.encrypted.ciphertext, X25519PublicKey.fromBytes(d.encrypted.txViewingPublicKey), d.encrypted.salt));
      const n = BigInt(2 * index);
      const note = (i: 0 | 1) => ({ blinding: blindings[i] ?? new Uint8Array(0), context: fixtureBytes('creation-context', n + BigInt(i)), salt: fixtureBytes('creation-salt', n + BigInt(i)).subarray(16), viewTag: fixtureBytes('creation-tag', n + BigInt(i)) });
      // Nothing is taken from the run's creation here: the two notes it names are computed from the blindings.
      const made = await marketCreationInstructions(PROGRAM, wallet, keypair(seed), {
        mint: decode.decode(m.mint),
        bps: m.bps as FeeTierBps,
        name: m.name,
        symbol: m.symbol,
        link: m.link,
        serviceViewingKey: key.viewingPublicKey().toBytes(),
        platformOwnerHash: unhex(roles()['platform']?.ownerHash ?? ''),
        notes: [note(0), note(1)],
      });
      expect(line(made.create), label).toBe(line(decompileMessage(transaction(`create_${label}`).message).instructions[0]));
      expect(line(made.deposit), label).toBe(line(supplied.instructions[0]));
      expect(made.market.account, label).toBe((await marketOf(label)).account);
      created += 1;
    }
    expect(created).toBe(3);
  });

  it('takes every opening the service handed out at its door, and it is the instruction the creator sent', async () => {
    const seeds = walletSeeds();
    const creator = await walletOf(seeds['creator'] ?? new Uint8Array(32));
    const stranger = await walletOf(seeds['stranger'] ?? new Uint8Array(32).fill(1));
    const sent = transactions().map((t) => ({ file: t.file, message: decompileMessage(t.message) }));
    let openings = 0;
    for (const e of exchanges().filter((x) => x.door === '/opening' && x.status === 200)) {
      const answer = readOpening(JSON.parse(e.answer) as Record<string, unknown>);
      if (!answer.ready) continue;
      expect(answer.instructions.length).toBe(1);
      const handed = answer.instructions[0];
      if (!handed) continue;
      const mint = decode.decode(unhex(JSON.parse(e.body).market));
      const market = (await marketAddress(PROGRAM, mint, service().viewingPublicKey().toBytes())).account;
      const instruction = (await doorInstruction(handed, { creator, program: PROGRAM, market })).instruction;
      // An opening names two addresses twice: the tree, and the market, which is written to and is also the owner
      // of the notes that are spent, only read there.
      const addresses = (instruction.accounts ?? []).map((a) => a.address);
      expect(addresses.length - new Set(addresses).size).toBe(2);
      // The run's creator sent it as it was handed out, in a transaction of her own.
      const carried = sent.filter((t) => line(t.message.instructions[0]) === line(asCarried(instruction)));
      expect(carried.map((t) => [t.message.feePayer, t.message.computeUnitLimit, t.message.priorityFeeLamports]), e.body).toEqual([[creator, COMPUTE_UNITS.opening, 500n]]);
      // Nobody else can be made to sign it.
      await expect(doorInstruction(handed, { creator: stranger, program: PROGRAM, market })).rejects.toThrow(RangeError);
      const again = decompileMessage(new Uint8Array(ghostTransaction(instruction, envelope(creator, COMPUTE_UNITS.opening)).messageBytes));
      expect(line(again.instructions[0])).toBe(line(asCarried(instruction)));
      openings += 1;
    }
    expect(openings).toBeGreaterThanOrEqual(3);
  });
});

if (!RUN) describe('instructions and transactions against a run of the engine', () => {
  it.skip(NO_RUN, () => {});
});
