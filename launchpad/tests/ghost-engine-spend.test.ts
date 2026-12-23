/**
 * An order made of a note a wallet holds (`shared/src/ghost-engine/spend.ts`), on paper:
 *
 *   - what such an order makes of a note, and what it refuses;
 *   - what is published of the notes it makes: each under the key of the transaction, and no recipient's key;
 *   - and, where `GHOST_ENGINE_RUN` names a run of the engine: every order of the run that was made of a note,
 *     stated here again with the pool's SDK for JavaScript from what its maker knew. The run's own test made
 *     them with the pool's SDK for Rust. What is held against the run: the note that is spent and its
 *     nullifier, the notes that are made, the tags, the hash of the private transaction, the accounts, and the
 *     whole instruction but for its proof. Where the run's pool took a stand-in for a proof, that stand-in
 *     begins with the hash of the public statement, and the statement made here has to be that one too;
 *   - and, where `GHOST_ENGINE_PROVER` names the pool's prover: each of those statements is proved again, asked
 *     for from here as a wallet would ask, through its maker's own key holder. The pool's prover answers only
 *     for a statement its circuit accepts with what it was handed: the note, its place in the tree, the maker's
 *     signature, her nullifier secret. What it answers has to be a proof made with the pinned key, and the
 *     instruction that carries it the run's but for the proof.
 */
import { getTreeAddress } from '@heliuslabs/spr/addresses';
import { compressProof } from '@heliuslabs/spr/client';
import { ProofAttestation, decodeSplAssetRegistry, decodeTreeHeadRoots } from '@heliuslabs/spr/interface';
import { ProverClient } from '@heliuslabs/spr/internal';
import { ShieldedKeypair, SigningKey, X25519PublicKey, initializePoseidon } from '@heliuslabs/spr/keypair';
import { AssetRegistry, Mint, ProofInputUtxo, SOL_MINT, type SppProofInputs, Utxo } from '@heliuslabs/spr/transaction';
import { LocalKeys } from '@heliuslabs/spr/wallet';
import { AccountRole, type Address, getAddressDecoder, getBase58Encoder } from '@solana/kit';
import { beforeAll, describe, expect, it } from 'vitest';
import { readTransact } from '../shared/src/ghost-engine/notes.js';
import { type OrderTerms, marketAddress } from '../shared/src/ghost-engine/order.js';
import { type NoteExit, type NoteOrder, OWN_NOTES_DOOR, assembleNoteOrder, noteExitInputs, noteExitInstruction, noteExitOutputs, noteOrderInputs, noteOrderInstruction, noteOrderOutputs, seal } from '../shared/src/ghost-engine/spend.js';
import { decompileMessage } from '../shared/src/tx.js';
import { RUN, STAND_IN_PROVER, accountAfter, fixtureBytes, hex, instructionData, leaves, markets, roles, same, script, serviceSeed, startingAccounts, transaction, unhex, walletSeeds } from './ghost-engine-run.js';
import { emptyNullifierRoot, spendProof, stateProof } from './ghost-engine-tree.js';

/** Where the pool's prover is, if this test is to ask it. Nothing, or the name of no prover: it asks nobody. */
const PROVER = process.env['GHOST_ENGINE_PROVER'] || undefined;
const ASKS = PROVER !== undefined && PROVER !== STAND_IN_PROVER;

const decode = getAddressDecoder();
const GHOST = decode.decode(new Uint8Array(32).fill(84));
const POOL = 'ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW' as Address;
const filled = (length: number, byte: number): Uint8Array => new Uint8Array(length).fill(byte);
const keypair = (seed: Uint8Array): { readonly key: SigningKey; readonly pair: ShieldedKeypair } => {
  const key = SigningKey.fromEd25519Bytes(seed as never);
  return { key, pair: ShieldedKeypair.fromKeypair(key) };
};

/** What follows the notes and the messages in the pool's data for a transact: the hash of the private transaction, the circuit, the proof, the notes spent and the roots they are shown against. */
function endOf(data: Uint8Array): { readonly privateTxHash: Uint8Array; readonly kind: number; readonly proofAt: number; readonly rootIndex: number } {
  let at = 1 + 8 + 33 + 16;
  const one = (): number => data[at++] ?? 0;
  const two = (): number => (data[at++] ?? 0) | ((data[at++] ?? 0) << 8);
  for (let n = one(); n > 0; n--) {
    const leg = one();
    at += 8 + (leg >= 2 ? 1 : 0);
  }
  for (let i = 0; i < 2; i++) if (one() === 1) at += 32;
  for (let n = one(); n > 0; n--) {
    at += 32;
    const how = one();
    at += how === 0 ? 32 : 1;
    if (one() === 1) {
      const size = two();
      at += size;
    }
  }
  for (let n = one(); n > 0; n--) {
    at += 32;
    const size = two();
    at += size;
  }
  const privateTxHash = data.subarray(at, at + 32);
  at += 32;
  const kind = two();
  at += 3 + ([0, 0, 0, 97, 40, 40, 137, 96, 136][kind] ?? 0);
  const proofAt = at;
  at += 192;
  // One note spent: its nullifier and the tree it is in; then one tree: the place of its root of notes, and of its root of nullifiers.
  at += 1 + 33 + 1;
  return { privateTxHash, kind, proofAt, rootIndex: two() };
}

// A synthetic prover response with the optional default-ring signature.
const mockProof = () => ({
  a: filled(32, 0xa1), b: filled(128, 0xb2), c: filled(32, 0xc3), commitment: filled(32, 0xd4), commitmentPok: filled(32, 0xe5),
});
const signedMockProof = () => ({
  ...mockProof(), attestation: ProofAttestation.secp256k1(Uint8Array.of(...filled(64, 0x11), 1) as never),
});

describe('an order made of a note', () => {
  const maker = keypair(filled(32, 31));
  const service = keypair(filled(32, 90));
  const mint = decode.decode(filled(32, 71));
  let market: Awaited<ReturnType<typeof marketAddress>>;
  let spent: ProofInputUtxo;
  const terms = (): OrderTerms => ({ side: 'sell', limit: 35_000_000n, lastSlot: 9_000n, nonce: 42n, pay: maker.pair.shieldedAddress() });
  const order = (amount: bigint, more: Partial<NoteOrder> = {}): NoteOrder => ({
    program: GHOST, payer: decode.decode(filled(32, 3)), spent, maker: maker.pair.shieldedAddress(), market, terms: terms(), amount, seed: Uint8Array.of(0, ...filled(31, 5)), tags: [Uint8Array.of(0, ...filled(31, 6)), Uint8Array.of(0, ...filled(31, 7))], expiryUnixTs: 1_900_000_000n, ...more,
  });

  beforeAll(async () => {
    await initializePoseidon();
    market = await marketAddress(GHOST, mint, service.pair.shieldedAddress().viewingPublicKey.toBytes());
    const registry = new AssetRegistry([[5n, mint]]);
    spent = ProofInputUtxo.fromKeypair(new Utxo({ owner: maker.pair.shieldedAddress().signingPublicKey, asset: mint, mint: Mint.fromRegistry(registry, mint), amount: 1_000_000n, blinding: Uint8Array.of(0, ...filled(31, 9)) as never, ringProgramId: GHOST }), maker.pair);
  });

  it('never forwards a default-ring attestation into a custom-ring order', async () => {
    const one = order(400_000n);
    const outputs = noteOrderOutputs(one);
    const inputs = noteOrderInputs(one, outputs, seal(maker.pair.transactionViewingKey(spent.nullifier()), outputs.made));
    const where = spendProof(getTreeAddress(0), [spent.hash()], { hash: spent.hash(), nullifier: spent.nullifier(), leaf: 0n }, 3, emptyNullifierRoot());
    const assembled = await assembleNoteOrder(inputs, GHOST, {
      signingPublicKey: maker.pair.signingPublicKey(), sign: async (bytes) => maker.key.sign(bytes),
    }, where);
    const plain = await noteOrderInstruction(GHOST, one.payer, assembled, mockProof() as never);
    const signed = await noteOrderInstruction(GHOST, one.payer, assembled, signedMockProof() as never);
    expect(signed).toEqual(plain);
    expect(readTransact(Uint8Array.from(signed.data ?? []).slice(1), [])?.outputs).toHaveLength(2);
  });

  it('makes the market an order note of the note\'s own token with the terms on it, gives the rest back to its maker, and leaves empty what the proof has more', () => {
    const part = noteOrderOutputs(order(400_000n));
    expect([part.made.length, part.all.length]).toEqual([2, 2]);
    expect(part.made.map((note) => [note.asset, note.amount, note.ringProgramId, note.isDummy()])).toEqual([[mint, 400_000n, GHOST, false], [mint, 600_000n, GHOST, false]]);
    expect(hex(part.made[0]?.ownerAddress?.toBytes() ?? new Uint8Array())).toBe(hex(market.shielded.toBytes()));
    expect(hex(part.made[1]?.ownerAddress?.toBytes() ?? new Uint8Array())).toBe(hex(maker.pair.shieldedAddress().toBytes()));
    // The order note carries the terms, and commits to them; the rest carries nothing.
    expect(part.made[0]?.data.ringData()?.length).toBe(25);
    expect(part.made[0]?.ringDataHash).toBeDefined();
    expect([part.made[1]?.data.isEmpty(), part.made[1]?.ringDataHash]).toEqual([true, undefined]);
    // A note that is spent whole makes one note, and the second place of the proof is empty and holds nothing.
    const whole = noteOrderOutputs(order(1_000_000n));
    expect([whole.made.length, whole.all.length, whole.all[1]?.isDummy(), whole.all[1]?.isCompact(), whole.all[1]?.amount]).toEqual([1, 2, true, true, 0n]);
    // Another seed, another note: nothing of what is made is the same.
    const other = noteOrderOutputs(order(400_000n, { seed: Uint8Array.of(0, ...filled(31, 8)) }));
    expect(hex(other.made[0]?.hash(0) ?? new Uint8Array())).not.toBe(hex(part.made[0]?.hash(0) ?? new Uint8Array()));
    expect(hex(other.made[1]?.hash(0) ?? new Uint8Array())).not.toBe(hex(part.made[1]?.hash(0) ?? new Uint8Array()));
  });

  it('refuses an order of nothing, of more than the note holds, and a seed or a tag that is not 32 bytes', () => {
    for (const amount of [0n, -1n, 1_000_001n]) expect(() => noteOrderOutputs(order(amount))).toThrow(RangeError);
    expect(() => noteOrderOutputs(order(1n, { seed: filled(31, 5) }))).toThrow(RangeError);
    const made = noteOrderOutputs(order(400_000n));
    const sealed = seal(maker.pair.transactionViewingKey(spent.nullifier()), made.made);
    expect(() => noteOrderInputs(order(400_000n, { tags: [filled(31, 6), filled(32, 7)] }), made, sealed)).toThrow(RangeError);
    expect(() => noteOrderInputs(order(400_000n), made, { ...sealed, bodies: sealed.bodies.slice(0, 1) })).toThrow(RangeError);
  });

  it('publishes each note under the key of the transaction, and no recipient\'s key in the clear', () => {
    const made = noteOrderOutputs(order(400_000n));
    const sealed = seal(maker.pair.transactionViewingKey(spent.nullifier()), made.made);
    expect(sealed.bodies.length).toBe(2);
    const key = hex(sealed.key.toBytes());
    for (const body of sealed.bodies) {
      expect(hex(body.subarray(6, 39))).toBe(key);
      // Neither the market's viewing key, which is the service's, nor the maker's stands anywhere in what is published.
      for (const who of [service, maker]) expect(hex(body).includes(hex(who.pair.shieldedAddress().viewingPublicKey.toBytes()))).toBe(false);
    }
    // The key of a transaction is the maker's for the note that is spent first: another note, another key.
    expect(key).not.toBe(hex(maker.pair.transactionViewingKey(filled(32, 1) as never).publicKey().toBytes()));
    // What is stated holds the notes that are made and the place that is empty, and commits to what is published.
    const inputs = noteOrderInputs(order(400_000n), made, sealed);
    expect(inputs.checkShape()).toEqual({ inputs: 1, outputs: 2 });
    const again = noteOrderInputs(order(400_000n), made, { ...sealed, bodies: [sealed.bodies[0] as Uint8Array, Uint8Array.of(...(sealed.bodies[1] as Uint8Array).subarray(0, 60), 0xff ^ ((sealed.bodies[1] as Uint8Array)[60] ?? 0), ...(sealed.bodies[1] as Uint8Array).subarray(61))] });
    expect(hex(again.privateTxHash())).toBe(hex(inputs.privateTxHash()));
    expect(hex(again.messageHash())).not.toBe(hex(inputs.messageHash()));
  });
});

describe('lamports that leave the pool', () => {
  const owner = keypair(filled(32, 31));
  const payer = decode.decode(filled(32, 3));
  const to = decode.decode(filled(32, 0x60));
  let spent: ProofInputUtxo;
  const exit = (lamports: bigint, more: Partial<NoteExit> = {}): NoteExit => ({
    program: GHOST, payer, spent, owner: owner.pair.shieldedAddress(), to, lamports, seed: Uint8Array.of(0, ...filled(31, 5)), tag: Uint8Array.of(0, ...filled(31, 6)), expiryUnixTs: 1_900_000_000n, ...more,
  });
  const stated = (one: NoteExit): SppProofInputs => {
    const made = noteExitOutputs(one);
    return noteExitInputs(one, made, seal(owner.pair.transactionViewingKey(one.spent.nullifier()), made.made));
  };

  beforeAll(async () => {
    await initializePoseidon();
    spent = ProofInputUtxo.fromKeypair(new Utxo({ owner: owner.pair.shieldedAddress().signingPublicKey, asset: SOL_MINT, mint: Mint.fromRegistry(new AssetRegistry([]), SOL_MINT), amount: 1_000_000_000n, blinding: Uint8Array.of(0, ...filled(31, 9)) as never, ringProgramId: GHOST }), owner.pair);
  });

  it('gives the rest back to the note\'s owner as a note of SOL in the engine\'s ring, and makes no note at all where the whole note leaves', () => {
    const part = noteExitOutputs(exit(400_000_000n));
    expect([part.made.length, part.all.length]).toEqual([1, 2]);
    expect(part.made.map((note) => [note.asset, note.amount, note.ringProgramId, note.isDummy(), note.data.isEmpty(), note.ringDataHash])).toEqual([[SOL_MINT, 600_000_000n, GHOST, false, true, undefined]]);
    expect(hex(part.made[0]?.ownerAddress?.toBytes() ?? new Uint8Array())).toBe(hex(owner.pair.shieldedAddress().toBytes()));
    expect([part.all[1]?.isDummy(), part.all[1]?.isCompact(), part.all[1]?.amount]).toEqual([true, true, 0n]);
    // The whole note: nothing is made, and both places of the proof are empty.
    const whole = noteExitOutputs(exit(1_000_000_000n));
    expect([whole.made.length, whole.all.map((note) => [note.isDummy(), note.isCompact(), note.amount])]).toEqual([0, [[true, true, 0n], [true, true, 0n]]]);
    // Another seed, another rest.
    const other = noteExitOutputs(exit(400_000_000n, { seed: Uint8Array.of(0, ...filled(31, 8)) }));
    expect(hex(other.made[0]?.hash(0) ?? new Uint8Array())).not.toBe(hex(part.made[0]?.hash(0) ?? new Uint8Array()));
  });

  it('refuses a note that is not of SOL, nothing, more than the note holds, and a seed or a tag that is not 32 bytes', () => {
    for (const lamports of [0n, -1n, 1_000_000_001n]) expect(() => noteExitOutputs(exit(lamports))).toThrow(RangeError);
    expect(() => noteExitOutputs(exit(1n, { seed: filled(31, 5) }))).toThrow(RangeError);
    const mint = decode.decode(filled(32, 71));
    const token = ProofInputUtxo.fromKeypair(new Utxo({ owner: owner.pair.shieldedAddress().signingPublicKey, asset: mint, mint: Mint.fromRegistry(new AssetRegistry([[5n, mint]]), mint), amount: 1_000_000n, blinding: Uint8Array.of(0, ...filled(31, 9)) as never, ringProgramId: GHOST }), owner.pair);
    expect(() => noteExitOutputs(exit(1n, { spent: token }))).toThrow(RangeError);
    const made = noteExitOutputs(exit(400_000_000n));
    const sealed = seal(owner.pair.transactionViewingKey(spent.nullifier()), made.made);
    expect(() => noteExitInputs(exit(400_000_000n, { tag: filled(31, 6) }), made, sealed)).toThrow(RangeError);
    expect(() => noteExitInputs(exit(400_000_000n), made, { ...sealed, bodies: [] })).toThrow(RangeError);
  });

  it('puts the amount and the address into what the owner signs: another amount or another address is another digest, and the same notes', () => {
    const one = stated(exit(400_000_000n));
    expect(one.checkShape()).toEqual({ inputs: 1, outputs: 2 });
    expect(one.externalData.interfaceTransfers).toEqual([{ kind: 'sol', isDeposit: false, amount: 400_000_000n, userSolAccount: to }]);
    // What is stated is a transaction of a ring, the pool's byte 19, as the instruction carries it; the pool is to
    // take it by the time that was named; and the one note it makes is published under the tag drawn for it.
    expect([one.externalData.instructionDiscriminator, one.externalData.expiryUnixTs]).toEqual([19, 1_900_000_000n]);
    expect(one.externalData.outputs.map((output) => [output.ownerTag.kind, hex(output.ownerTag.kind === 'inline' ? output.ownerTag.value : new Uint8Array())])).toEqual([['inline', hex(Uint8Array.of(0, ...filled(31, 6)))]]);
    // The same again, with the same salt and the same bytes published: only what is named differs.
    const made = noteExitOutputs(exit(400_000_000n));
    const sealed = seal(owner.pair.transactionViewingKey(spent.nullifier()), made.made);
    const a = noteExitInputs(exit(400_000_000n), made, sealed);
    const elsewhere = noteExitInputs(exit(400_000_000n, { to: decode.decode(filled(32, 0x62)) }), made, sealed);
    expect(hex(elsewhere.privateTxHash())).toBe(hex(a.privateTxHash()));
    expect(hex(elsewhere.externalData.hash())).not.toBe(hex(a.externalData.hash()));
    expect(hex(elsewhere.messageHash())).not.toBe(hex(a.messageHash()));
    // A lamport more to the same address, with the rest as it was stated: another digest again.
    const more = noteExitInputs({ ...exit(400_000_000n), lamports: 400_000_001n }, made, sealed);
    expect(hex(more.externalData.hash())).not.toBe(hex(a.externalData.hash()));
    expect(hex(more.messageHash())).not.toBe(hex(a.messageHash()));
    // And a later hour for the pool to take it by.
    const later = noteExitInputs(exit(400_000_000n, { expiryUnixTs: 1_900_000_001n }), made, sealed);
    expect(hex(later.messageHash())).not.toBe(hex(a.messageHash()));
  });

  it('is carried by the engine\'s instruction for a wallet\'s own notes, with the pool\'s account of lamports and the address after the accounts of an order', async () => {
    const tree = getTreeAddress(0);
    const sign = async (message: Uint8Array): Promise<Uint8Array> => owner.key.sign(message);
    const built = async (one: NoteExit): Promise<Awaited<ReturnType<typeof noteExitInstruction>>> => {
      const inputs = stated(one);
      const where = spendProof(tree, [one.spent.hash()], { hash: one.spent.hash(), nullifier: one.spent.nullifier(), leaf: 0n }, 3, emptyNullifierRoot());
      const assembled = await assembleNoteOrder(inputs, GHOST, { signingPublicKey: owner.pair.signingPublicKey(), sign }, where);
      const plain = await noteExitInstruction(GHOST, payer, assembled, mockProof() as never, one.to);
      const signed = await noteExitInstruction(GHOST, payer, assembled, signedMockProof() as never, one.to);
      expect(signed).toEqual(plain);
      return plain;
    };
    const part = await built(exit(400_000_000n));
    const accounts = (part.accounts ?? []).map((account) => account.address);
    expect([part.programAddress, accounts.length, accounts[0], accounts[2], accounts[8]]).toEqual([GHOST, 9, payer, POOL, to]);
    // The seven accounts of an order made of a note, then the pool's own account of lamports, which is the pool's
    // program's and is written to, then the address, which is written to and signs nothing.
    expect((part.accounts ?? []).slice(7).map((account) => account.role)).toEqual([AccountRole.WRITABLE, AccountRole.WRITABLE]);
    expect((part.accounts ?? []).filter((account) => account.role === AccountRole.WRITABLE_SIGNER || account.role === AccountRole.READONLY_SIGNER).map((account) => account.address)).toEqual([payer]);
    const data = Uint8Array.from(part.data ?? []);
    expect([data[0], data[1]]).toEqual([OWN_NOTES_DOOR, 19]);
    // The amount stands once in what is sent, as the ledger writes a number.
    const number = new Uint8Array(8);
    new DataView(number.buffer).setBigUint64(0, 400_000_000n, true);
    let places = 0;
    for (let i = 0; i + 8 <= data.length; i += 1) if (number.every((byte, j) => data[i + j] === byte)) places += 1;
    expect(places).toBe(1);
    // One note is published: the rest. Where the whole note leaves, none is, and the address may be the payer herself.
    const read = readTransact(data.subarray(1), []);
    expect([read?.nullifiers.map(hex), read?.outputs.length]).toEqual([[hex(spent.nullifier())], 1]);
    const whole = await built(exit(1_000_000_000n, { to: payer }));
    expect([(whole.accounts ?? []).length, (whole.accounts ?? [])[8]?.address, readTransact(Uint8Array.from(whole.data ?? []).subarray(1), [])?.outputs.length]).toEqual([9, payer, 0]);
  });
});

describe.skipIf(!RUN)('the orders a run of the engine made of notes, stated again with the pool\'s SDK for JavaScript', () => {
  const made = (): ReturnType<typeof script> => script().filter((line) => line.kind === 'hidden');
  let registry: AssetRegistry;
  let tree: Address;
  let relayer: Address;

  beforeAll(async () => {
    await initializePoseidon();
    const pool = new Uint8Array(getBase58Encoder().encode(POOL));
    registry = new AssetRegistry(startingAccounts().filter((account) => same(account.owner, pool) && account.data.length === 48 && account.data[0] === 5).map((account) => {
      const record = decodeSplAssetRegistry(account.data);
      return [record.assetId, record.mint] as const;
    }));
    relayer = decode.decode(unhex(roles()['relayer']?.solana ?? ''));
    // The tree every order of the run names: the second account of its instruction.
    const first = made()[0];
    tree = decompileMessage(transaction(first?.name ?? '').message).instructions[0]?.accounts?.[1]?.address ?? ('' as Address);
  });

  it('states every one of them as the run stated it, and builds its instruction: the run\'s, byte for byte, with the run\'s own proof in it', async () => {
    const all = leaves();
    const service = keypair(serviceSeed()).pair;
    const count = { orders: 0, buys: 0, sells: 0, withRest: 0, statements: 0, bytes: 0, proved: 0 };
    const prover = ASKS ? new ProverClient({ url: PROVER ?? '', allowInsecureHttp: true }) : undefined;
    for (const line of made()) {
      const name = line.name;
      const maker = keypair(walletSeeds()[line.detail['maker'] ?? ''] ?? new Uint8Array(32));
      const mint = decode.decode(markets()[line.detail['market'] ?? '']?.mint ?? new Uint8Array(32));
      const market = await marketAddress(GHOST, mint, service.shieldedAddress().viewingPublicKey.toBytes());
      const held = all.find((leaf) => leaf.leaf === BigInt(line.detail['input'] ?? '-1'));
      if (!held) throw new Error(`${name}: the run wrote down no such leaf`);
      const asset = held.asset === 'sol' ? SOL_MINT : mint;
      const spent = ProofInputUtxo.fromKeypair(new Utxo({ owner: maker.pair.shieldedAddress().signingPublicKey, asset, mint: Mint.fromRegistry(registry, asset), amount: held.amount, blinding: unhex(held.blinding) as never, ringProgramId: GHOST }), maker.pair);
      // The note that is spent is the leaf the run wrote down, and its nullifier the one the run's instruction publishes.
      const sent = instructionData(name);
      expect([sent[0], sent[1]], name).toEqual([OWN_NOTES_DOOR, 19]);
      const transact = readTransact(sent.subarray(1), []);
      if (!transact) throw new Error(`${name}: the run's instruction is no transact`);
      const end = endOf(sent.subarray(1));
      expect([hex(spent.hash()), hex(spent.nullifier())], name).toEqual([held.hash, hex(transact.nullifiers[0] ?? new Uint8Array())]);
      // Which order of the run it is: the run's test counts its orders, and draws what a wallet would draw from the count.
      const nonce = BigInt(line.detail['nonce'] ?? '0');
      let n = 0n;
      for (let i = 1n; i < 500n && n === 0n; i++) if (Buffer.from(fixtureBytes('order-nonce', i).subarray(24)).readBigUInt64BE() === nonce) n = i;
      expect(n, name).toBeGreaterThan(0n);
      const side = line.detail['side'] === '1' ? 'buy' as const : 'sell' as const;
      const order: NoteOrder = {
        program: GHOST, payer: relayer, spent, maker: maker.pair.shieldedAddress(), market,
        terms: { side, limit: BigInt(line.detail['limit'] ?? '0'), lastSlot: BigInt(line.detail['expiry'] ?? '0'), nonce, pay: maker.pair.shieldedAddress() },
        amount: BigInt(line.detail['amount'] ?? '0'), seed: fixtureBytes('transaction-seed', n), tags: [fixtureBytes('hidden-order-tag', 2n * n), fixtureBytes('hidden-order-tag', 2n * n + 1n)], expiryUnixTs: 1_900_000_000n,
      };
      // The notes it makes are the notes the run's instruction publishes: their commitments, and the tags they are published with.
      const outputs = noteOrderOutputs(order);
      expect(outputs.made.map((note, i) => [hex(note.hash(0)), hex(order.tags[i] ?? new Uint8Array())]), name).toEqual(transact.outputs.map((output) => [hex(output.hash), hex(output.tag)]));
      expect(outputs.made.map((note) => hex(note.hash(0))), name).toEqual(all.filter((leaf) => leaf.transaction === name).map((leaf) => leaf.hash));
      // What is encrypted cannot be made twice: a salt is drawn. So the statement is made with what the run published.
      const sealed = { key: X25519PublicKey.fromBytes(transact.viewingKey as never), salt: transact.salt, bodies: transact.outputs.map((output) => output.data ?? new Uint8Array()) };
      expect(hex(maker.pair.transactionViewingKey(spent.nullifier()).publicKey().toBytes()), name).toBe(hex(transact.viewingKey));
      const inputs = noteOrderInputs(order, outputs, sealed);
      expect(hex(inputs.privateTxHash()), name).toBe(hex(end.privateTxHash));
      // Where the note is in the tree: the tree as it was before the order, which is every leaf before the order's own.
      const firstMade = all.find((leaf) => leaf.transaction === name)?.leaf ?? 0n;
      const before = all.filter((leaf) => leaf.leaf < firstMade).map((leaf) => unhex(leaf.hash));
      const after = decodeTreeHeadRoots(accountAfter(name, 'tree'));
      expect(hex(after.nullifierRoot), name).toBe(hex(emptyNullifierRoot()));
      const proof = spendProof(tree, before, { hash: spent.hash(), nullifier: spent.nullifier(), leaf: held.leaf }, end.rootIndex, after.nullifierRoot);
      // The root that is shown against is one the pool's tree account kept: the root before the order, one place before the newest.
      expect(Buffer.from(accountAfter(name, 'tree')).includes(Buffer.from(stateProof(before, Number(held.leaf)).root)), name).toBe(true);
      expect(end.rootIndex + 1, name).toBe(after.stateRootIndex);
      const assembled = await assembleNoteOrder(inputs, GHOST, { signingPublicKey: maker.pair.signingPublicKey(), sign: async (message) => maker.key.sign(message) }, proof);
      expect([hex(assembled.privateTxHash), assembled.nullifiers.map(hex)], name).toEqual([hex(end.privateTxHash), [hex(spent.nullifier())]]);
      // The instruction, with the run's own proof put in where the proof goes: the bytes the run sent, and the run's accounts.
      const marked = await noteOrderInstruction(GHOST, relayer, assembled, { a: filled(32, 0xa1), b: filled(128, 0xb2), c: filled(32, 0xc3), commitment: filled(32, 0xd4), commitmentPok: filled(32, 0xe5) } as never);
      const at = (byte: number, length: number): number => Buffer.from(marked.data ?? new Uint8Array()).indexOf(Buffer.from(filled(length, byte)));
      const places = { a: at(0xa1, 32), b: at(0xb2, 128), c: at(0xc3, 32), commitment: at(0xd4, 32), commitmentPok: at(0xe5, 32) };
      expect(Object.values(places).every((place) => place > 0), name).toBe(true);
      expect(places.a, name).toBe(1 + end.proofAt);
      const of = (place: number, length: number): Uint8Array => sent.subarray(place, place + length);
      const built = await noteOrderInstruction(GHOST, relayer, assembled, { a: of(places.a, 32), b: of(places.b, 128), c: of(places.c, 32), commitment: of(places.commitment, 32), commitmentPok: of(places.commitmentPok, 32) } as never);
      expect(Buffer.from(built.data ?? new Uint8Array()).toString('hex'), name).toBe(hex(sent));
      const ran = decompileMessage(transaction(name).message).instructions[0];
      expect([built.programAddress, built.accounts], name).toEqual([ran?.programAddress, ran?.accounts]);
      // The public statement. A pool that takes a stand-in for a proof takes the hash of the statement in its place,
      // and nothing after it: where the rest of the proof is all zeros, its first part has to be the statement made here.
      if ([...of(places.b, 128), ...of(places.c, 32)].every((byte) => byte === 0)) {
        expect(hex(of(places.a, 32)), `${name}: the statement`).toBe(hex(assembled.publicInputHash));
        count.statements += 1;
      }
      // Where a prover is named, it is asked for a proof of this statement as a wallet would ask: through the maker's
      // own key holder, which puts her nullifier secret in. The instruction that carries what it answers is the
      // run's but for the proof: as long, and the same wherever no part of a proof is.
      if (prover) {
        const answer = await LocalKeys.fromKeypair(maker.pair, prover).prove(assembled.proverInputs).catch((error: unknown) => {
          const e = (error ?? {}) as { code?: unknown; message?: unknown; details?: unknown };
          throw new Error(`${name}: the pool's prover at ${PROVER} gave no proof: ${[e.code, e.message, e.details === undefined ? undefined : JSON.stringify(e.details)].filter((part) => part !== undefined).join(' | ')}`);
        });
        const carried = await noteOrderInstruction(GHOST, relayer, assembled, compressProof(answer) as never);
        const but = Uint8Array.from(carried.data ?? []);
        expect(but.length, `${name}: with the prover's proof`).toBe(sent.length);
        for (const [place, length] of [[places.a, 32], [places.b, 128], [places.c, 32], [places.commitment, 32], [places.commitmentPok, 32]] as const) but.set(sent.subarray(place, place + length), place);
        expect(Buffer.from(but).toString('hex'), `${name}: with the prover's proof`).toBe(hex(sent));
        count.proved += 1;
      }
      count.orders += 1;
      count.bytes += sent.length;
      if (side === 'buy') count.buys += 1;
      else count.sells += 1;
      if (outputs.made.length === 2) count.withRest += 1;
    }
    expect([count.orders, count.buys, count.sells]).toEqual([8, 5, 3]);
    // Either every proof of the run is a stand-in, and each begins with the statement made here, or none is one.
    expect([0, count.orders]).toContain(count.statements);
    expect(count.proved).toBe(prover ? count.orders : 0);
    console.log(`spend: ${count.orders} orders of the run that were made of a note (${count.buys} purchases, ${count.sells} sales, ${count.withRest} that gave a rest back) stated here with the pool's SDK for JavaScript: the note spent, the notes made, the tags and the hash of the private transaction are the run's, and so are the accounts and all ${count.bytes} bytes of the instructions with the run's own proofs in them; ${count.statements === 0 ? 'the run\'s proofs are real, so no public statement stands in them to compare' : `the public statement of all ${count.statements} is the one the run's stand-in proofs begin with`}; ${prover ? `the pool's prover at ${PROVER} made a proof of each of the ${count.proved} when it was asked from here, through its maker's own key holder` : 'no prover was asked for a proof of them'}`);
  }, 900_000);
});
