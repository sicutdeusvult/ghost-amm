/**
 * What a wallet was paid, read from the ledger (`shared/src/ghost-engine/notes.ts`), on paper:
 *
 *   - the pool's transact as this repository reads it from its bytes, held against what the pool's own SDK writes;
 *   - the pool's event, and which transact of a transaction it belongs to;
 *   - which transactions went through the engine's refund door: what such a one paid is an order paid back;
 *   - a node's answer read as a transaction;
 *   - and, where `GHOST_ENGINE_RUN` names a run of the engine: every transact of the run's ring read from the bytes
 *     the run kept, and every wallet of the run reading its notes with the pool's SDK for JavaScript. What it finds
 *     is held against what the same wallets found with the pool's SDK for Rust when the run ended. And which of
 *     the run's transactions paid an order back, by the door each went through, held against what the run itself
 *     calls a refund;
 *   - what became of an order (`shared/src/ghost-engine/fate.ts`): the tag the service publishes a payment under,
 *     and the transaction that carries it. Against the run: for every order of the run, public or made of a note,
 *     the tags made here from what its maker knew are found in the one transaction that spent the order's note,
 *     a fill or a refund, and nowhere where nothing spent it.
 */
import { createHash } from 'node:crypto';
import { ProofAttestation, decodeSplAssetRegistry, encodeTransactInstructionData, InstructionTag } from '@heliuslabs/spr/interface';
import { ShieldedKeypair, SigningKey, X25519PublicKey, bytes16, bytes32, bytes33, initializePoseidon } from '@heliuslabs/spr/keypair';
import { AssetRegistry, type IndexedShieldedTransaction, LocalShieldedKeys, SOL_MINT, Wallet, decryptTransactions } from '@heliuslabs/spr/transaction';
import { type Address, getAddressDecoder, getBase58Decoder, getBase58Encoder } from '@solana/kit';
import { beforeAll, describe, expect, it } from 'vitest';
import { type Fate, type KeptTerms, RESULT_NOTES, fatesOf, resultTag } from '../shared/src/ghost-engine/fate.js';
import { type EngineLedger, FlowError, HISTORY_PAGE, paid, whatBecame } from '../shared/src/ghost-engine/flows.js';
import { type OrderTerms, marketAddress, publicOrderNote, termsBytes } from '../shared/src/ghost-engine/order.js';
import { OWN_NOTES_DOOR } from '../shared/src/ghost-engine/spend.js';
import {
  type LedgerInstruction, type LedgerTransaction, ledgerTransaction, paidBack, readNotes, readTransact, readTransactEvent, shieldedTransactions, withViewingKey,
} from '../shared/src/ghost-engine/notes.js';
import { NO_RUN, RUN, hex, landed, leaves, markets, ringTransacts, same, script, serviceSeed, startingAccounts, unhex, walletScan, walletSeeds } from './ghost-engine-run.js';

const decode = getAddressDecoder();
const POOL = 'ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW' as Address;
const GHOST = decode.decode(new Uint8Array(32).fill(84));
const OTHER = decode.decode(new Uint8Array(32).fill(9));
const TREE = decode.decode(new Uint8Array(32).fill(7));
const filled = (length: number, byte: number): Uint8Array => new Uint8Array(length).fill(byte);
const le = (n: bigint, bytes: number): number[] => Array.from({ length: bytes }, (_, i) => Number((n >> BigInt(8 * i)) & 0xffn));

/** A transact as the pool's SDK takes one to write, small and made up. */
const SHAPE = { inputs: 1, outputs: 2, publicAssetSlots: 1 } as const;
const COMMITMENT = { commitment: bytes32(filled(32, 0x61)), commitmentPok: bytes32(filled(32, 0x62)) };
/** A cache selection as the pool takes one: one slot read, one output written to a slot, and fourteen writes that are none. */
const CACHE = { readBitmap: 1n, writeSlots: [{ output: 1, slot: 3 }, ...Array.from({ length: 15 }, () => ({ output: 255, slot: 255 }))] };
const madeUp = (circuit: Parameters<typeof encodeTransactInstructionData>[0]['circuit'], more: Partial<Parameters<typeof encodeTransactInstructionData>[0]> = {}): Parameters<typeof encodeTransactInstructionData>[0] => ({
  expiryUnixTs: 1_900_000_000n,
  txViewingPk: bytes33(Uint8Array.of(4, ...filled(32, 0x21))),
  salt: bytes16(filled(16, 0x22)),
  interfaceTransfers: [],
  outputs: [
    { utxoHash: bytes32(filled(32, 0x31)), ownerTag: { kind: 'inline', value: bytes32(filled(32, 0x41)) }, data: Uint8Array.of(1, 2, 3, 4, 5) },
    { utxoHash: bytes32(filled(32, 0x32)), ownerTag: { kind: 'inline', value: bytes32(filled(32, 0x42)) } },
  ],
  messages: [],
  privateTxHash: bytes32(filled(32, 0x51)),
  circuit,
  proof: { a: filled(32, 0x71), b: filled(128, 0x72), c: filled(32, 0x73) } as never,
  inputs: [{ nullifierHash: bytes32(filled(32, 0x81)), treeIndex: 0 }],
  treeContexts: [{ utxoTreeRootIndex: 3, nullifierTreeRootIndex: 4 }],
  ...more,
});
/** The data of an instruction of the pool: the byte that names it, then what the pool's SDK writes for it. */
const written = (tag: number, value: Parameters<typeof encodeTransactInstructionData>[0]): Uint8Array => Uint8Array.of(tag, ...encodeTransactInstructionData(value));
/** The data of the pool's event for a transact: the byte of the instruction, the kind, the trees the inputs came from, the tree of the outputs and the place of the first. */
const eventData = (firstLeaf: bigint, tree: Uint8Array = filled(32, 7), inputTrees = 1): Uint8Array =>
  Uint8Array.of(InstructionTag.emitEvent, 2, ...le(BigInt(inputTrees), 4), ...Array.from({ length: inputTrees }, () => [...filled(32, 7), ...le(5n, 8)]).flat(), ...tree, ...le(firstLeaf, 8));

describe('a transact of the pool, read from its bytes', () => {
  it('reads what the pool\'s SDK writes: the key and the salt, every output with its tag and its bytes, the nullifiers', () => {
    const data = written(InstructionTag.ringTransact, madeUp({ kind: 'confidentialRingEddsa', ...SHAPE }));
    const read = readTransact(data, []);
    expect(read).not.toBeNull();
    expect(read?.kind).toBe(InstructionTag.ringTransact);
    expect(hex(read?.viewingKey ?? new Uint8Array())).toBe(`04${'21'.repeat(32)}`);
    expect(hex(read?.salt ?? new Uint8Array())).toBe('22'.repeat(16));
    expect(read?.outputs.map((o) => [hex(o.hash), hex(o.tag), o.data === null ? null : hex(o.data)])).toEqual([
      ['31'.repeat(32), '41'.repeat(32), '0102030405'],
      ['32'.repeat(32), '42'.repeat(32), null],
    ]);
    expect(read?.nullifiers.map(hex)).toEqual(['81'.repeat(32)]);
    expect(read?.messages).toEqual([]);
  });

  it('accepts one exact secp256k1 trailer only for default-ring transactions', () => {
    const value = madeUp({ kind: 'confidentialSigner', ...SHAPE });
    const attestation = ProofAttestation.secp256k1(Uint8Array.of(...filled(64, 0x11), 1) as never);
    const signed = written(InstructionTag.transact, { ...value, attestation });
    const plain = written(InstructionTag.transact, value);
    expect(readTransact(signed, [])).toEqual(readTransact(plain, []));
    expect(readTransact(signed, [])?.outputs).toHaveLength(2);
    for (const tag of [InstructionTag.ringTransact, InstructionTag.ringAuthorityTransact]) {
      expect(readTransact(written(tag, { ...value, attestation }), [])).toBeNull();
    }
    expect(readTransact(signed.slice(0, -1), [])).toBeNull();
    expect(readTransact(Uint8Array.of(...signed, 0), [])).toBeNull();
    expect(readTransact(Uint8Array.of(...plain, 1, ...attestation.signature), [])).toBeNull();
    expect(readTransact(Uint8Array.of(...signed.slice(0, -1), 4), [])).toBeNull();
  });

  it('reads the three instructions that spend notes with a proof, and no other instruction of the pool', () => {
    const value = madeUp({ kind: 'confidentialSigner', ...SHAPE });
    for (const tag of [InstructionTag.transact, InstructionTag.ringTransact, InstructionTag.ringAuthorityTransact]) expect(readTransact(written(tag, value), [])?.kind).toBe(tag);
    for (const tag of [InstructionTag.deposit, InstructionTag.ringDeposit, InstructionTag.mergeTransact, InstructionTag.ringMergeTransact, InstructionTag.emitEvent, InstructionTag.createSplInterface, 24, 255]) {
      expect(readTransact(written(tag, value), []), `instruction ${tag}`).toBeNull();
    }
  });

  it('reads every kind of circuit the pool names, each by the length the pool\'s SDK writes for it', () => {
    const circuits: Parameters<typeof encodeTransactInstructionData>[0]['circuit'][] = [
      { kind: 'confidentialSigner', ...SHAPE },
      { kind: 'confidentialRingEddsa', ...SHAPE },
      { kind: 'ringAuthority', ...SHAPE },
      { kind: 'anonymousRingEddsa', ...SHAPE, proofData: { bsb22Commitment: COMMITMENT } },
      { kind: 'anonymousRingEddsa', ...SHAPE, proofData: { bsb22Commitment: COMMITMENT, defaultOwnerTag: bytes32(filled(32, 0x63)) } },
      { kind: 'confidentialSignerCached', ...SHAPE, cacheAccess: CACHE },
      { kind: 'confidentialRingEddsaCached', ...SHAPE, cacheAccess: CACHE },
      { kind: 'anonymousRingEddsaCached', ...SHAPE, proofData: { bsb22Commitment: COMMITMENT }, cacheAccess: CACHE },
      { kind: 'confidentialEddsa', ...SHAPE, proofData: { bsb22Commitment: COMMITMENT, ownerPk: bytes32(filled(32, 0x64)) } },
      { kind: 'confidentialEddsaCached', ...SHAPE, proofData: { bsb22Commitment: COMMITMENT, ownerPk: bytes32(filled(32, 0x64)) }, cacheAccess: CACHE },
    ];
    const lengths = new Set<number>();
    for (const circuit of circuits) {
      const data = written(InstructionTag.transact, madeUp(circuit));
      lengths.add(data.length);
      const read = readTransact(data, []);
      // What follows the circuit's name is read where it is: the nullifiers come after it and after the proof.
      expect(read?.nullifiers.map(hex), circuit.kind).toEqual(['81'.repeat(32)]);
      expect(read?.outputs.length, circuit.kind).toBe(2);
    }
    // Six lengths of a name: bare, with a hidden owner, with a key in the clear, and each of the three with a cache selection.
    expect(lengths.size).toBe(6);
  });

  it('reads what moves in the clear, hashes of data, messages, several inputs and trees', () => {
    const data = written(InstructionTag.ringTransact, madeUp({ kind: 'confidentialRingEddsa', inputs: 2, outputs: 2, publicAssetSlots: 2 }, {
      interfaceTransfers: [{ kind: 'solDeposit', amount: 5n }, { kind: 'solWithdrawal', amount: 6n }, { kind: 'splDeposit', amount: 7n, splInterfaceBump: 254 }, { kind: 'splWithdrawal', amount: 8n, splInterfaceBump: 253 }],
      dataHash: bytes32(filled(32, 0x91)),
      ringDataHash: bytes32(filled(32, 0x92)),
      messages: [{ viewTag: bytes32(filled(32, 0xa1)), data: Uint8Array.of(9, 8, 7) }, { viewTag: bytes32(filled(32, 0xa2)), data: new Uint8Array() }],
      inputs: [{ nullifierHash: bytes32(filled(32, 0x81)), treeIndex: 0 }, { nullifierHash: bytes32(filled(32, 0x82)), treeIndex: 1 }],
      treeContexts: [{ utxoTreeRootIndex: 3, nullifierTreeRootIndex: 4 }, { utxoTreeRootIndex: 5, nullifierTreeRootIndex: 6 }],
    }));
    const read = readTransact(data, []);
    expect(read?.nullifiers.map(hex)).toEqual(['81'.repeat(32), '82'.repeat(32)]);
    expect(read?.messages.map((m) => [hex(m.tag), hex(m.data)])).toEqual([['a1'.repeat(32), '090807'], ['a2'.repeat(32), '']]);
    expect(read?.outputs.length).toBe(2);
  });

  it('takes an output\'s tag from the accounts of the instruction where the output names one, and reads nothing where it names none there is', () => {
    const value = madeUp({ kind: 'confidentialSigner', ...SHAPE }, {
      outputs: [{ utxoHash: bytes32(filled(32, 0x31)), ownerTag: { kind: 'account', index: 1 }, data: Uint8Array.of(1) }],
    });
    const data = written(InstructionTag.transact, value);
    expect(hex(readTransact(data, [POOL, GHOST])?.outputs[0]?.tag ?? new Uint8Array())).toBe('54'.repeat(32));
    expect(readTransact(data, [POOL])).toBeNull();
  });

  it('reads nothing where the bytes are not a transact, whole: cut short anywhere, a byte more, a kind of circuit nobody named', () => {
    const data = written(InstructionTag.ringTransact, madeUp({ kind: 'confidentialRingEddsa', ...SHAPE }));
    expect(readTransact(data, [])).not.toBeNull();
    for (let length = 0; length < data.length; length++) expect(readTransact(data.subarray(0, length), []), `the first ${length} bytes`).toBeNull();
    expect(readTransact(Uint8Array.of(...data, 0), [])).toBeNull();
    // The kind of the circuit is two bytes after the hash of the private part: where the SDK wrote 1, write 9.
    const at = data.length - (1 + 4) - (1 + 33) - 192 - 3 - 2;
    expect([data[at], data[at + 1]]).toEqual([1, 0]);
    const unknown = Uint8Array.from(data);
    unknown[at] = 9;
    expect(readTransact(unknown, [])).toBeNull();
    // A flag that is neither 0 nor 1, where the first optional hash begins.
    const flag = 1 + 8 + 33 + 16 + 1;
    expect(data[flag]).toBe(0);
    const bent = Uint8Array.from(data);
    bent[flag] = 2;
    expect(readTransact(bent, [])).toBeNull();
  });
});

describe('the event the pool records beside a transact', () => {
  it('says which tree the outputs went to and where the first of them is', () => {
    expect(readTransactEvent(eventData(41n))).toEqual({ outputTree: TREE, firstLeaf: 41n });
    expect(readTransactEvent(eventData(2n ** 40n, filled(32, 7), 2))?.firstLeaf).toBe(2n ** 40n);
    expect(readTransactEvent(eventData(0n, filled(32, 7), 0))?.firstLeaf).toBe(0n);
  });

  it('is nothing else: another kind of event, another instruction, bytes cut short or a byte more, more trees than the pool spends from', () => {
    const data = eventData(41n);
    for (let length = 0; length < data.length; length++) expect(readTransactEvent(data.subarray(0, length))).toBeNull();
    expect(readTransactEvent(Uint8Array.of(...data, 0))).toBeNull();
    for (const kind of [0, 1, 3, 4]) expect(readTransactEvent(Uint8Array.of(InstructionTag.emitEvent, kind, ...data.subarray(2)))).toBeNull();
    expect(readTransactEvent(Uint8Array.of(InstructionTag.ringTransact, ...data.subarray(1)))).toBeNull();
    expect(readTransactEvent(eventData(41n, filled(32, 7), 3))).toBeNull();
  });
});

describe('the transacts of a transaction', () => {
  const transact = written(InstructionTag.ringTransact, madeUp({ kind: 'confidentialRingEddsa', ...SHAPE }));
  const at = (program: Address, data: Uint8Array, stackHeight: number, accounts: readonly Address[] = []): LedgerInstruction => ({ program, accounts, data, stackHeight });
  const transaction = (groups: LedgerTransaction['groups'], failed = false): LedgerTransaction => ({ signature: '5'.repeat(88), slot: 77n, failed, groups });
  /** A door of a ring's program: it calls the pool, and the pool records its event. */
  const door = (event: Uint8Array = eventData(41n)): LedgerTransaction['groups'][number] => ({ outer: at(GHOST, Uint8Array.of(24), 1), inner: [at(POOL, transact, 2), at(POOL, event, 3)] });

  it('finds the transact a ring\'s program called, with its event: every output with its place in the tree, and the ring', () => {
    const found = shieldedTransactions(transaction([door()]), POOL);
    expect(found.length).toBe(1);
    const one = found[0];
    expect([one?.slot, one?.txSignature, one?.proofless, one?.ringProgramId]).toEqual([77n, '5'.repeat(88), false, GHOST]);
    expect(one?.outputSlots.map((slot) => [hex(slot.outputContext.hash), slot.outputContext.tree, slot.outputContext.leafIndex, hex(slot.viewTag), hex(slot.payload)])).toEqual([
      ['31'.repeat(32), TREE, 41n, '41'.repeat(32), '0102030405'],
      ['32'.repeat(32), TREE, 42n, '42'.repeat(32), ''],
    ]);
    expect(one?.nullifiers.map((n) => hex(n))).toEqual(['81'.repeat(32)]);
    expect(hex(one?.txViewingPublicKey?.toBytes() ?? new Uint8Array())).toBe(`04${'21'.repeat(32)}`);
    expect(hex(one?.salt ?? new Uint8Array())).toBe('22'.repeat(16));
  });

  it('finds a transact a wallet sent to the pool itself, and names no ring for it', () => {
    const own = written(InstructionTag.transact, madeUp({ kind: 'confidentialSigner', ...SHAPE }));
    const found = shieldedTransactions(transaction([{ outer: at(POOL, own, 1), inner: [at(POOL, eventData(9n), 2)] }]), POOL);
    expect(found.map((one) => [one.outputSlots[0]?.outputContext.leafIndex, one.ringProgramId])).toEqual([[9n, undefined]]);
  });

  it('finds every transact of a transaction, each with its own event, in the order they ran', () => {
    const found = shieldedTransactions(transaction([door(eventData(41n)), { outer: at(OTHER, Uint8Array.of(1), 1), inner: [] }, door(eventData(43n))]), POOL);
    expect(found.map((one) => [one.eventIndex, one.outputSlots[0]?.outputContext.leafIndex])).toEqual([[0, 41n], [1, 43n]]);
  });

  it('passes over an event that something else called: anybody can call the pool\'s event instruction with bytes of their own', () => {
    // Called by another program, right after a transact that recorded no event of its own.
    expect(shieldedTransactions(transaction([{ outer: at(OTHER, Uint8Array.of(1), 1), inner: [at(POOL, transact, 2), at(POOL, eventData(41n), 2)] }]), POOL)).toEqual([]);
    // Called by another program that the transact's caller called before.
    expect(shieldedTransactions(transaction([{ outer: at(GHOST, Uint8Array.of(24), 1), inner: [at(POOL, transact, 2), at(OTHER, Uint8Array.of(1), 2), at(POOL, eventData(41n), 3)] }]), POOL)).toEqual([]);
    // An instruction of another program whose bytes look like a transact.
    expect(shieldedTransactions(transaction([{ outer: at(GHOST, Uint8Array.of(24), 1), inner: [at(OTHER, transact, 2), at(POOL, eventData(41n), 3)] }]), POOL)).toEqual([]);
    // The event of another instruction of the pool.
    expect(shieldedTransactions(transaction([{ outer: at(POOL, Uint8Array.of(InstructionTag.ringDeposit, 1, 2, 3), 1), inner: [at(POOL, eventData(41n), 2)] }]), POOL)).toEqual([]);
    // Bytes that look like the pool's event, in an instruction of another program that the transact called.
    expect(shieldedTransactions(transaction([{ outer: at(GHOST, Uint8Array.of(24), 1), inner: [at(POOL, transact, 2), at(OTHER, eventData(41n), 3)] }]), POOL)).toEqual([]);
  });

  it('takes the true event and leaves a forged one beside it', () => {
    const group = { outer: at(GHOST, Uint8Array.of(24), 1), inner: [at(POOL, eventData(999n), 2), at(POOL, transact, 2), at(POOL, eventData(41n), 3), at(OTHER, Uint8Array.of(1), 2), at(POOL, eventData(998n), 3)] };
    expect(shieldedTransactions(transaction([group]), POOL).map((one) => one.outputSlots[0]?.outputContext.leafIndex)).toEqual([41n]);
  });

  it('passes over a transact whose viewing key is no key: nothing in it can be opened', () => {
    const noKey = written(InstructionTag.ringTransact, madeUp({ kind: 'confidentialRingEddsa', ...SHAPE }, { txViewingPk: bytes33(Uint8Array.of(1, ...filled(32, 0x21))) }));
    expect(shieldedTransactions(transaction([{ outer: at(GHOST, Uint8Array.of(24), 1), inner: [at(POOL, noKey, 2), at(POOL, eventData(41n), 3)] }]), POOL)).toEqual([]);
  });

  it('finds nothing in a transact without its event, in a transaction that failed, and in one that never called the pool', () => {
    expect(shieldedTransactions(transaction([{ outer: at(GHOST, Uint8Array.of(24), 1), inner: [at(POOL, transact, 2)] }]), POOL)).toEqual([]);
    expect(shieldedTransactions(transaction([door()], true), POOL)).toEqual([]);
    expect(shieldedTransactions(transaction([{ outer: at(OTHER, Uint8Array.of(1), 1), inner: [] }]), POOL)).toEqual([]);
  });

  it('says which transactions paid an order back: those that went through the engine\'s refund door, with its payload or with a stage', () => {
    const through = (first: number, program: Address = GHOST): LedgerTransaction['groups'][number] => ({ outer: at(program, Uint8Array.of(first, 1, 2, 3), 1), inner: [at(POOL, transact, 2), at(POOL, eventData(41n), 3)] });
    expect([25, 9].map((first) => paidBack(transaction([through(first)]), GHOST))).toEqual([true, true]);
    // A market door is a fill, a payment of fees or an opening; a deposit is an order being made; none is an order paid back.
    expect([24, 8, 2, 3, 4, 0, 255].map((first) => paidBack(transaction([through(first)]), GHOST))).toEqual([false, false, false, false, false, false, false]);
    // Another program's instruction that begins with the same byte is no door of the engine, and the same holds where the engine is somebody else.
    expect(paidBack(transaction([through(25, OTHER)]), GHOST)).toBe(false);
    expect(paidBack(transaction([through(25)]), OTHER)).toBe(false);
    // The door has to be an instruction of the transaction itself: what the pool ran inside it begins with bytes of its own.
    expect(paidBack(transaction([{ outer: at(OTHER, Uint8Array.of(1), 1), inner: [at(GHOST, Uint8Array.of(25), 2)] }]), GHOST)).toBe(false);
    // One refund among other instructions is enough; a transaction that failed paid nothing back; neither did one that ran nothing.
    expect(paidBack(transaction([{ outer: at(OTHER, Uint8Array.of(1), 1), inner: [] }, through(25)]), GHOST)).toBe(true);
    expect(paidBack(transaction([through(25)], true), GHOST)).toBe(false);
    expect(paidBack(transaction([]), GHOST)).toBe(false);
    expect(paidBack(transaction([{ outer: at(GHOST, new Uint8Array(), 1), inner: [] }]), GHOST)).toBe(false);
  });
});

describe('an output with a wallet\'s viewing key written where the ring left the recipient out', () => {
  const key = X25519PublicKey.fromBytes(Uint8Array.of(4, ...filled(32, 0x0c)));
  /** An encrypted output as the pool's encoding frames it: 1, the length of the rest, the scheme, a viewing key, the ciphertext. */
  const framed = (scheme: number, rest = filled(40, 0xee)): Uint8Array => Uint8Array.of(1, ...le(BigInt(1 + 33 + rest.length), 4), scheme, 4, ...filled(32, 0x5d), ...rest);

  it('changes those 33 bytes and no other, for an output of the pool\'s own ring and of another ring', () => {
    for (const scheme of [3, 4]) {
      const was = framed(scheme);
      const now = withViewingKey(was, key);
      expect(hex(now.subarray(6, 39))).toBe(hex(key.toBytes()));
      expect([hex(now.subarray(0, 6)), hex(now.subarray(39))]).toEqual([hex(was.subarray(0, 6)), hex(was.subarray(39))]);
      expect(hex(was.subarray(6, 39))).toBe(`04${'5d'.repeat(32)}`);
    }
  });

  it('hands back as they are bytes that are no such output: empty, another scheme, not encrypted, a length that is not theirs', () => {
    for (const other of [new Uint8Array(), framed(5), framed(0), Uint8Array.of(0, ...framed(4).subarray(1)), framed(4).subarray(0, 60), Uint8Array.of(...framed(4), 0)]) {
      expect(hex(withViewingKey(other, key))).toBe(hex(other));
    }
  });
});

describe('a node\'s answer, read as a transaction', () => {
  const text58 = getBase58Decoder();
  const bytes58 = getBase58Encoder();
  const decode58 = (text: string): Uint8Array => new Uint8Array(bytes58.encode(text));
  const answer = (): Record<string, unknown> => ({
    slot: 77,
    meta: {
      err: null,
      loadedAddresses: { writable: [TREE], readonly: [OTHER] },
      innerInstructions: [{ index: 1, instructions: [{ programIdIndex: 1, accounts: [0, 3], data: text58.decode(Uint8Array.of(19, 1, 2)), stackHeight: 2 }, { programIdIndex: 1, accounts: [], data: text58.decode(Uint8Array.of(14, 2)), stackHeight: 3 }] }],
    },
    transaction: { message: { accountKeys: [GHOST, POOL], instructions: [{ programIdIndex: 2, accounts: [], data: '', stackHeight: null }, { programIdIndex: 0, accounts: [1, 2, 3], data: text58.decode(Uint8Array.of(24, 9)), stackHeight: null }] } },
  });

  it('names every instruction\'s program and accounts, the looked-up ones after the message\'s own, and how deep each ran', () => {
    const read = ledgerTransaction(answer(), 'sig', decode58);
    expect([read.signature, read.slot, read.failed, read.groups.length]).toEqual(['sig', 77n, false, 2]);
    expect(read.groups[0]).toEqual({ outer: { program: TREE, accounts: [], data: new Uint8Array(), stackHeight: 1 }, inner: [] });
    expect(read.groups[1]?.outer).toEqual({ program: GHOST, accounts: [POOL, TREE, OTHER], data: Uint8Array.of(24, 9), stackHeight: 1 });
    expect(read.groups[1]?.inner).toEqual([
      { program: POOL, accounts: [GHOST, OTHER], data: Uint8Array.of(19, 1, 2), stackHeight: 2 },
      { program: POOL, accounts: [], data: Uint8Array.of(14, 2), stackHeight: 3 },
    ]);
  });

  it('says that a transaction failed', () => {
    const failed = answer();
    (failed['meta'] as Record<string, unknown>)['err'] = { InstructionError: [1, { Custom: 7434 }] };
    expect(ledgerTransaction(failed, 'sig', decode58).failed).toBe(true);
  });

  it('refuses an answer it cannot read, and one that does not say how deep an inner instruction ran', () => {
    const bend = (change: (a: Record<string, unknown>) => void): Record<string, unknown> => {
      const a = answer();
      change(a);
      return a;
    };
    const inner = (a: Record<string, unknown>): Record<string, unknown> => (((a['meta'] as Record<string, unknown>)['innerInstructions'] as Record<string, unknown>[])[0]?.['instructions'] as Record<string, unknown>[])[0] ?? {};
    for (const bad of [
      null, 'text', [],
      bend((a) => delete a['meta']),
      bend((a) => delete a['transaction']),
      bend((a) => (a['slot'] = '77')),
      bend((a) => delete inner(a)['stackHeight']),
      bend((a) => (inner(a)['stackHeight'] = 0)),
      bend((a) => (inner(a)['programIdIndex'] = 9)),
      bend((a) => (inner(a)['accounts'] = [0, 9])),
      bend((a) => (inner(a)['data'] = 5)),
    ]) expect(() => ledgerTransaction(bad, 'sig', decode58)).toThrow(RangeError);
  });
});

describe('what became of an order: the tags the service publishes what it pays under', () => {
  const addressOf = (seed: number) => ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(filled(32, seed) as never)).shieldedAddress();
  const terms = (): OrderTerms => ({ side: 'buy', limit: 36_743_208n, lastSlot: 149n, nonce: 1_932_287_472_935_555_589n, pay: addressOf(31) });
  const order = (): KeptTerms => ({ terms: terms(), note: filled(32, 0x55) });
  const other = filled(32, 0x44);
  const at = (program: Address, data: Uint8Array, stackHeight: number): LedgerInstruction => ({ program, accounts: [], data, stackHeight });
  /**
   * A transaction of a ring's program through one of its doors: it calls the pool with a transact whose two outputs
   * are published under these tags, and the pool records its event. The outputs are leaves 41 and 42.
   */
  const through = (door: number, tags: readonly [Uint8Array, Uint8Array], more: { signature?: string; slot?: bigint; failed?: boolean; program?: Address; recorder?: Address } = {}): LedgerTransaction => {
    const transact = written(InstructionTag.ringTransact, madeUp({ kind: 'confidentialRingEddsa', ...SHAPE }, {
      outputs: [
        { utxoHash: bytes32(filled(32, 0x31)), ownerTag: { kind: 'inline', value: bytes32(tags[0]) }, data: Uint8Array.of(1, 2, 3, 4, 5) },
        { utxoHash: bytes32(filled(32, 0x32)), ownerTag: { kind: 'inline', value: bytes32(tags[1]) } },
      ],
    }));
    return {
      signature: more.signature ?? 'a'.repeat(88),
      slot: more.slot ?? 77n,
      failed: more.failed ?? false,
      groups: [{ outer: at(more.program ?? GHOST, Uint8Array.of(door, 1, 2, 3), 1), inner: [at(POOL, transact, 2), at(more.recorder ?? POOL, eventData(41n), 3)] }],
    };
  };
  const one = async (transactions: readonly LedgerTransaction[], now = 100n): Promise<Fate | undefined> => (await fatesOf([order()], transactions, GHOST, POOL, now))[0];

  beforeAll(async () => {
    await initializePoseidon();
  });

  it('is 31 bytes of SHA-256 over the service\'s words, the terms, the address and the note, after a zero byte; anything else of the order makes another', async () => {
    const tag = await resultTag(order(), 0);
    // The same made another way: the 177 bytes the service hashes, as its source writes them.
    const all = Buffer.concat([Buffer.from('GHOST V50A'), Buffer.from('result tag'), termsBytes(terms()), terms().pay.toBytes(), filled(32, 0x55), Uint8Array.of(0)]);
    expect(all.length).toBe(10 + 10 + 25 + 99 + 32 + 1);
    const want = createHash('sha256').update(all).digest();
    want[0] = 0;
    expect([tag.length, hex(tag)]).toEqual([32, want.toString('hex')]);
    expect(RESULT_NOTES).toBe(2);
    const others: KeptTerms[] = [
      { terms: terms(), note: filled(32, 0x56) },
      { terms: { ...terms(), side: 'sell' }, note: filled(32, 0x55) },
      { terms: { ...terms(), limit: 36_743_209n }, note: filled(32, 0x55) },
      { terms: { ...terms(), lastSlot: 150n }, note: filled(32, 0x55) },
      { terms: { ...terms(), nonce: 1n }, note: filled(32, 0x55) },
      { terms: { ...terms(), pay: addressOf(32) }, note: filled(32, 0x55) },
    ];
    const seen = new Set([hex(tag), hex(await resultTag(order(), 1))]);
    for (const another of others) for (let j = 0; j < RESULT_NOTES; j++) seen.add(hex(await resultTag(another, j)));
    expect(seen.size).toBe(2 + 2 * others.length);
    // A note is named by 32 bytes, and an order is paid a first note and at most a second.
    await expect(resultTag({ terms: terms(), note: filled(31, 0x55) }, 0)).rejects.toThrow(RangeError);
    for (const j of [-1, 2, 0.5]) await expect(resultTag(order(), j)).rejects.toThrow(RangeError);
  });

  it('finds the transaction that paid an order among those that went through the engine\'s market door or its refund door, and says which it was', async () => {
    const [first, second] = [await resultTag(order(), 0), await resultTag(order(), 1)];
    // A fill: one note, wherever among the outputs it stands; or two, where a purchase got change.
    for (const door of [24, 8]) {
      expect(await one([through(door, [other, first])]), String(door)).toEqual({ state: 'filled', signature: 'a'.repeat(88), slot: 77n, leaves: [42n] });
      expect(await one([through(door, [first, second])]), String(door)).toEqual({ state: 'filled', signature: 'a'.repeat(88), slot: 77n, leaves: [41n, 42n] });
    }
    // A refund, with its payload or with a stage.
    for (const door of [25, 9]) expect(await one([through(door, [first, other])]), String(door)).toEqual({ state: 'paid_back', signature: 'a'.repeat(88), slot: 77n, leaves: [41n] });
    // Several orders are told in the order they were named, each by itself.
    const sold: KeptTerms = { terms: { ...terms(), side: 'sell', nonce: 7n }, note: filled(32, 0x57) };
    const none: KeptTerms = { terms: { ...terms(), nonce: 8n }, note: filled(32, 0x58) };
    const read = [through(24, [other, first], { signature: 'a'.repeat(88), slot: 77n }), through(25, [await resultTag(sold, 0), other], { signature: 'b'.repeat(88), slot: 90n })];
    expect((await fatesOf([sold, none, order()], read, GHOST, POOL, 100n)).map((fate) => [fate.state, 'signature' in fate ? fate.signature[0] : '-'])).toEqual([['paid_back', 'b'], ['waiting', '-'], ['filled', 'a']]);
  });

  it('takes nothing else for a payment: another door, another ring, a transaction that failed, an event the pool did not record, and no copy of a tag in a later transaction', async () => {
    const [first, second] = [await resultTag(order(), 0), await resultTag(order(), 1)];
    const not = { state: 'waiting' };
    // The door for a wallet's own notes, the door for deposits, and no door at all: anybody gets a tag published there.
    for (const door of [3, 2, 4, 0, 255]) expect(await one([through(door, [first, second])]), String(door)).toEqual(not);
    // The door of another program, and the engine's door around a transact that is not of its ring's making.
    expect(await one([through(24, [first, second], { program: OTHER })])).toEqual(not);
    expect(await fatesOf([order()], [through(24, [first, second])], OTHER, POOL, 100n)).toEqual([not]);
    expect(await one([through(24, [first, second], { failed: true })])).toEqual(not);
    expect(await one([through(24, [first, second], { recorder: OTHER })])).toEqual(not);
    // Once a tag is public anybody can publish it again. The oldest transaction that carries it paid the order.
    const paid = through(24, [other, first], { signature: 'a'.repeat(88), slot: 77n });
    const copy = through(25, [first, other], { signature: 'b'.repeat(88), slot: 90n });
    expect(await one([paid, copy])).toEqual({ state: 'filled', signature: 'a'.repeat(88), slot: 77n, leaves: [42n] });
    // And a second tag of the order in another transaction is no part of the payment.
    const elsewhere = through(24, [second, other], { signature: 'c'.repeat(88), slot: 91n });
    expect(await one([paid, elsewhere])).toEqual({ state: 'filled', signature: 'a'.repeat(88), slot: 77n, leaves: [42n] });
    // A transaction that goes through the engine's door and, in another instruction, has another ring's program
    // publish the tag: the door pays what its own transact carries, and that one carries no tag of the order.
    const beside = through(24, [other, other]);
    const foreign = through(24, [first, second], { program: OTHER });
    expect(await one([{ ...beside, groups: [...beside.groups, ...foreign.groups] }])).toEqual(not);
    // Another program whose own first byte reads like the market door, and which calls the engine's door for a
    // wallet's own notes: the engine called the pool, so the transact is of the engine's ring, but no door of the
    // engine that pays was gone through.
    const inside = through(3, [first, second]).groups[0];
    if (!inside) throw new Error('no instruction');
    const wrapped: LedgerTransaction = {
      signature: 'd'.repeat(88),
      slot: 78n,
      failed: false,
      groups: [{ outer: at(OTHER, Uint8Array.of(24, 1, 2, 3), 1), inner: [{ ...inside.outer, stackHeight: 2 }, ...inside.inner.map((instruction) => ({ ...instruction, stackHeight: instruction.stackHeight + 1 }))] }],
    };
    expect(shieldedTransactions(wrapped, POOL).map((transact) => transact.ringProgramId)).toEqual([GHOST]);
    expect(await one([wrapped])).toEqual(not);
  });

  it('is read from a market\'s history the oldest transaction first, whatever the ledger lists that failed, and against the slot the ledger is at', async () => {
    const first = await resultTag(order(), 0);
    const paid = through(24, [other, first], { signature: 'a'.repeat(88), slot: 77n });
    const copy = through(25, [first, other], { signature: 'b'.repeat(88), slot: 90n });
    // The newest first, as a node lists them: the copy, a transaction that failed and that the ledger does not
    // hand out, and the payment.
    const listed = [{ signature: copy.signature, slot: 90n, failed: false }, { signature: 'f'.repeat(88), slot: 80n, failed: true }, { signature: paid.signature, slot: 77n, failed: false }];
    const asked: string[] = [];
    const ledger = {
      slot: async () => 200n,
      history: async () => listed,
      async transaction(signature: string) {
        asked.push(signature[0] ?? '');
        return [paid, copy].find((one) => one.signature === signature) ?? null;
      },
    } as unknown as EngineLedger;
    const service = addressOf(9);
    const config = { program: GHOST, service, platform: service };
    const mint = decode.decode(filled(32, 71));
    const never: KeptTerms = { terms: { ...terms(), nonce: 5n }, note: filled(32, 0x59) };
    const later: KeptTerms = { terms: { ...terms(), nonce: 6n, lastSlot: 200n }, note: filled(32, 0x5a) };
    const became = await whatBecame(ledger, config, mint, [order(), never, later]);
    // The payment is the older of the two that carry the tag. An order nothing paid has lapsed where the ledger is
    // past its last slot, and waits where it is not.
    expect(became.fates).toEqual([{ state: 'filled', signature: 'a'.repeat(88), slot: 77n, leaves: [42n] }, { state: 'lapsed' }, { state: 'waiting' }]);
    expect([became.transactions, became.more, asked]).toEqual([2, false, ['a', 'b']]);
  });

  it('says of an order nothing paid whether it can still be filled: waiting until its last slot, lapsed after', async () => {
    expect([await one([], 148n), await one([], 149n), await one([], 150n)]).toEqual([{ state: 'waiting' }, { state: 'waiting' }, { state: 'lapsed' }]);
    // What paid it, paid it, whenever it is asked.
    const first = await resultTag(order(), 0);
    expect((await one([through(25, [first, other])], 1_000n))?.state).toBe('paid_back');
  });
});

describe.skipIf(!RUN)('the notes of a run of the engine, read with the pool\'s SDK for JavaScript', () => {
  const sign58 = getBase58Decoder();
  /** Every transaction of the run's ring, as a ledger would hand it out: the ring's program calls the pool, the pool records its event. */
  let ring: LedgerTransaction[] = [];
  let read: IndexedShieldedTransaction[] = [];
  let registry: (readonly [bigint, Address])[] = [];
  /** The run's ten wallets: its nine test wallets, and the wallet of its service. */
  const wallets = (): string[] => [...Object.keys(walletSeeds()), 'service'];
  const keysOf = (who: string): LocalShieldedKeys => LocalShieldedKeys.fromKeypair(ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes((who === 'service' ? serviceSeed() : walletSeeds()[who] ?? new Uint8Array(32)) as never)));
  const mintOf = (label: string): Address => (label === 'sol' ? SOL_MINT : decode.decode(markets()[label]?.mint ?? new Uint8Array(32)));

  beforeAll(async () => {
    await initializePoseidon();
    const made = leaves();
    ring = ringTransacts().map(({ name, data, first: door }) => {
      const first = made.filter((leaf) => leaf.transaction === name).map((leaf) => leaf.leaf).sort((a, b) => (a < b ? -1 : 1))[0];
      if (first === undefined) throw new Error(`the run wrote down no leaf of ${name}`);
      const { slot, signature } = landed(name);
      return {
        signature: sign58.decode(signature),
        slot,
        failed: false,
        // The engine's instruction begins with the byte the run sent it with: it names the door the transact came through.
        groups: [{ outer: { program: GHOST, accounts: [], data: Uint8Array.of(door), stackHeight: 1 }, inner: [{ program: POOL, accounts: [], data: Uint8Array.of(InstructionTag.ringTransact, ...data), stackHeight: 2 }, { program: POOL, accounts: [], data: eventData(first), stackHeight: 3 }] }],
      };
    });
    read = ring.flatMap((transaction) => shieldedTransactions(transaction, POOL));
    // The pool's number for each token of the run, as the run's ledger starts with it.
    const pool = new Uint8Array(getBase58Encoder().encode(POOL));
    registry = startingAccounts().filter((account) => same(account.owner, pool) && account.data.length === 48 && account.data[0] === 5).map((account) => {
      const record = decodeSplAssetRegistry(account.data);
      return [record.assetId, record.mint] as const;
    });
  });

  it('reads every transact of the run\'s ring from its bytes: 32, and their outputs are the leaves the run wrote down, each in its place', () => {
    expect(ring.length).toBe(32);
    expect(read.length).toBe(32);
    const made = leaves();
    let outputs = 0;
    ringTransacts().forEach(({ name }, i) => {
      const want = made.filter((leaf) => leaf.transaction === name).map((leaf) => [leaf.leaf, leaf.hash]);
      expect(read[i]?.outputSlots.map((slot) => [slot.outputContext.leafIndex, hex(slot.outputContext.hash)]), name).toEqual(want);
      expect(read[i]?.ringProgramId, name).toBe(GHOST);
      outputs += want.length;
    });
    // Every leaf of the tree that no deposit made is an output read here.
    expect(outputs).toBe(made.filter((leaf) => ringTransacts().some((t) => t.name === leaf.transaction)).length);
    expect(registry.map(([number]) => number).sort()).toEqual([2n, 3n, 4n]);
  });

  it('finds for every wallet of the run what it found with the pool\'s SDK for Rust: the same notes, of the same tokens, in the same places, the same of them unspent', async () => {
    const found = walletScan();
    expect(found.length).toBe(27);
    expect(wallets().length).toBe(10);
    let notes = 0;
    for (const who of wallets()) {
      const want = found.filter((note) => note.wallet === who).map((note) => [note.leaf, mintOf(note.asset), note.amount, note.hash, !note.unspent]).sort((a, b) => ((a[0] as bigint) < (b[0] as bigint) ? -1 : 1));
      const got = await readNotes(keysOf(who), read, registry);
      expect(got.notes.map((note) => [note.leaf, note.asset, note.amount, note.hash, note.spent]), who).toEqual(want);
      expect(got.unknownNumbers, who).toEqual([]);
      expect(got.notes.every((note) => note.ring === GHOST), who).toBe(true);
      // The number a note names is the pool's: the registry of the ledger resolves it to the token the run paid.
      for (const note of found.filter((n) => n.wallet === who && n.asset !== 'sol')) expect(registry.find(([number]) => number === note.number)?.[1], who).toBe(mintOf(note.asset));
      notes += got.notes.length;
    }
    expect(notes).toBe(27);
    console.log(`notes: ${read.length} transacts of the run's ring read from the bytes the run kept, ${read.reduce((sum, one) => sum + one.outputSlots.length, 0)} outputs, each the leaf the run wrote down; the ${wallets().length} wallets of the run found with the pool's SDK for JavaScript the ${notes} notes they found with its SDK for Rust, ${found.filter((note) => note.unspent).length} of them unspent`);
  });

  it('says of the run\'s own transactions which paid an order back: the ones the run calls refunds, whoever sent them, with their payload or with a stage; and what a market paid a wallet says so of the notes they made', async () => {
    const names = ringTransacts().map(({ name }) => name);
    const refunds = leaves().filter((leaf) => leaf.what === 'refund');
    // What the run calls a refund is a leaf a refund door made, and every refund door made one: five of them. Four
    // carried their payload and one found it in a stage; the service's wallet paid for two, their makers' relayer
    // for three.
    const back = ring.map((transaction, i) => ({ name: names[i] ?? '', door: transaction.groups[0]?.outer.data[0] ?? -1, is: paidBack(transaction, GHOST) })).filter((one) => one.is);
    expect(back.map((one) => one.name)).toEqual(refunds.map((leaf) => leaf.transaction));
    expect(back.map((one) => one.door).sort((a, b) => a - b)).toEqual([9, 25, 25, 25, 25]);
    expect(back.map((one) => landed(one.name).payer).sort()).toEqual(['relayer', 'relayer', 'relayer', 'service', 'service']);
    expect(ring.filter((transaction) => [9, 25].includes(transaction.groups[0]?.outer.data[0] ?? -1)).length).toBe(5);
    // The same through the reading a page runs: a ledger that holds the transactions of the run's ring and hands
    // their history out a page at a time, newest first, whatever account is asked for.
    const history = [...ring].reverse().map(({ signature, slot }) => ({ signature, slot, failed: false }));
    const accounts = new Map(startingAccounts().map((account) => [decode.decode(account.address) as string, account.data]));
    const asked: string[] = [];
    const ledger = {
      account: async (address: Address) => accounts.get(address) ?? null,
      async history(_: Address, limit: number, before?: string) {
        asked.push(before ?? '-');
        const from = before === undefined ? 0 : history.findIndex((entry) => entry.signature === before) + 1;
        return history.slice(from, from + limit);
      },
      transaction: async (signature: string) => ring.find((one) => one.signature === signature) ?? null,
    } as unknown as EngineLedger;
    const service = ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(serviceSeed() as never)).shieldedAddress();
    const config = { program: GHOST, service, platform: service };
    let said = 0;
    const whose = new Set<string>();
    for (const who of wallets()) {
      const got = await paid({ keys: keysOf(who) }, ledger, config, mintOf('t300'));
      expect([got.transactions, got.more], who).toEqual([ring.length, false]);
      const hers = got.notes.filter((note) => note.paidBack);
      // An order paid back is a note of lamports, all the order held, to the address the order names.
      expect(hers.map((note) => [note.leaf, note.asset, note.amount, note.hash]), who).toEqual(refunds.filter((leaf) => leaf.owner === who).map((leaf) => [leaf.leaf, SOL_MINT, leaf.amount, leaf.hash]));
      // And every other note the wallet found here is a payment: what an order bought, change, a creator's fees.
      const found = walletScan().filter((note) => note.wallet === who && (note.asset === 'sol' || note.asset === 't300'));
      expect(got.notes.length, who).toBe(found.length);
      said += hers.length;
      if (hers.length > 0) whose.add(who);
    }
    expect([said, [...whose].sort()]).toEqual([5, ['alice', 'bob', 'carol', 'stranger']]);
    expect(asked.length).toBe(wallets().length * Math.ceil((ring.length + 1) / HISTORY_PAGE));
    console.log(`refunds: ${back.length} transactions of the run went through the refund door, ${back.filter((one) => one.door === 25).length} with their payload and ${back.filter((one) => one.door === 9).length} with a stage, ${back.filter((one) => landed(one.name).payer === 'service').length} of them paid for by the service's wallet; each made the leaf the run calls a refund, and what a market paid a wallet said of those ${said} notes, of ${whose.size} wallets, and of no other, that they are orders paid back`);
  });

  it('says of every order of the run what became of it, by its tags alone: the transaction that spent the order\'s note, a fill or a refund, or none; and makes the note of every public order again from what its maker kept', async () => {
    const made = leaves();
    const names = ringTransacts().map(({ name }) => name);
    const lines = script().filter((line) => line.kind === 'public' || line.kind === 'hidden');
    const service = ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(serviceSeed() as never)).shieldedAddress();
    const last = script().reduce((max, line) => (line.slot > max ? line.slot : max), 0n);
    const count = { orders: 0, public: 0, filled: 0, back: 0, neither: 0, notes: 0, waited: 0, lapsed: 0 };
    const ofMarket: { name: string; order: KeptTerms; fate: Fate }[] = [];
    for (const line of lines) {
      const name = line.name;
      const who = line.detail['maker'] ?? '';
      const pay = ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes((walletSeeds()[who] ?? new Uint8Array(32)) as never)).shieldedAddress();
      const terms: OrderTerms = { side: line.detail['side'] === '1' ? 'buy' : 'sell', limit: BigInt(line.detail['limit'] ?? '0'), lastSlot: BigInt(line.detail['expiry'] ?? '0'), nonce: BigInt(line.detail['nonce'] ?? '0'), pay };
      const note = made.find((leaf) => leaf.transaction === name && leaf.what === 'order');
      if (!note) throw new Error(`${name}: the run wrote down no note of this order`);
      const order: KeptTerms = { terms, note: unhex(note.hash) };
      // A public order: its note is made again from what its maker kept of it, the lamports, the terms, the blinding.
      if (line.kind === 'public') {
        const market = await marketAddress(GHOST, mintOf(line.detail['market'] ?? ''), service.viewingPublicKey.toBytes());
        expect(hex(publicOrderNote(GHOST, { market, terms, lamports: BigInt(line.detail['amount'] ?? '0'), blinding: unhex(note.blinding) })), name).toBe(note.hash);
        count.public += 1;
      }
      // What the run's own bytes say paid it: the one transact of the ring that spent the order's note.
      const spentBy = ring.map((transaction, i) => ({ transaction, name: names[i] ?? '' })).filter(({ transaction }) => shieldedTransactions(transaction, POOL).some((transact) => transact.nullifiers.some((nullifier) => hex(nullifier) === note.nullifier)));
      expect(spentBy.length, name).toBeLessThanOrEqual(1);
      const [fate] = await fatesOf([order], ring, GHOST, POOL, last);
      if (!fate) throw new Error(`${name}: no fate`);
      const by = spentBy[0];
      if (by === undefined) {
        // Nothing spent it: none of its tags stands anywhere in the run.
        expect(fate, name).toEqual({ state: terms.lastSlot < last ? 'lapsed' : 'waiting' });
        count.neither += 1;
      } else {
        // The notes that transaction made for the order's maker are the ones its tags stand on, in their places.
        const hers = made.filter((leaf) => leaf.transaction === by.name && leaf.owner === who);
        expect(hers.length, name).toBeGreaterThan(0);
        const back = hers.every((leaf) => leaf.what === 'refund');
        expect(fate, name).toEqual({ state: back ? 'paid_back' : 'filled', signature: by.transaction.signature, slot: by.transaction.slot, leaves: hers.map((leaf) => leaf.leaf) });
        expect(paidBack(by.transaction, GHOST), name).toBe(back);
        if (back) count.back += 1;
        else count.filled += 1;
        count.notes += hers.length;
        // Read as far as the transaction before that one, and asked in the slot that one landed in, the order is
        // not paid yet. A fill lands by the order's last slot: the order was waiting. A refund lands after it,
        // for the engine's program pays no order back that can still be filled: the order had lapsed.
        expect(by.transaction.slot > terms.lastSlot, name).toBe(back);
        const earlier = await fatesOf([order], ring.slice(0, ring.indexOf(by.transaction)), GHOST, POOL, by.transaction.slot);
        expect(earlier, name).toEqual([{ state: back ? 'lapsed' : 'waiting' }]);
        if (back) count.lapsed += 1;
        else count.waited += 1;
      }
      count.orders += 1;
      if (line.detail['market'] === 't300') ofMarket.push({ name, order, fate });
    }
    // The run made eighteen orders, and every one was paid in the end: thirteen were filled, one of them by a
    // stranger who sent the service's own delivery on; five were paid back, three by their makers. Before it was
    // filled each of the thirteen was waiting, and each of the five had lapsed before it was paid back: the
    // engine's program pays no order back that can still be filled.
    expect([count.orders, count.public, count.filled, count.back, count.neither, count.waited, count.lapsed]).toEqual([18, 10, 13, 5, 0, 13, 5]);
    // The same through the reading a page runs: a ledger that hands the history out a page at a time, newest first.
    const history = [...ring].reverse().map(({ signature, slot }) => ({ signature, slot, failed: false }));
    const asked: string[] = [];
    const ledgerOf = (lacking?: string): EngineLedger => ({
      slot: async () => last,
      async history(_: Address, limit: number, before?: string) {
        asked.push(before ?? '-');
        const from = before === undefined ? 0 : history.findIndex((entry) => entry.signature === before) + 1;
        return history.slice(from, from + limit);
      },
      transaction: async (signature: string) => (signature === lacking ? null : ring.find((one) => one.signature === signature) ?? null),
    }) as unknown as EngineLedger;
    const config = { program: GHOST, service, platform: service };
    const orders = ofMarket.map((one) => one.order);
    const all = await whatBecame(ledgerOf(), config, mintOf('t300'), orders);
    expect([all.fates, all.transactions, all.more]).toEqual([ofMarket.map((one) => one.fate), ring.length, false]);
    expect(asked.length).toBe(Math.ceil((ring.length + 1) / HISTORY_PAGE));
    // Read one page back only, it says that it stopped, and an order that was paid before that reads as not paid.
    const newest = await whatBecame(ledgerOf(), config, mintOf('t300'), orders, { pages: 1 });
    expect([newest.transactions, newest.more]).toEqual([HISTORY_PAGE, true]);
    const found = (fates: readonly Fate[]): number => fates.filter((fate) => fate.state === 'filled' || fate.state === 'paid_back').length;
    expect(found(newest.fates)).toBeLessThan(found(all.fates));
    newest.fates.forEach((fate, i) => {
      if (fate.state === 'filled' || fate.state === 'paid_back') expect(fate, ofMarket[i]?.name).toEqual(ofMarket[i]?.fate);
    });
    // Read back to a slot, nothing older is asked for: an order that landed in that slot was paid in it or after.
    const paidLate = ofMarket.filter((one) => 'slot' in one.fate).sort((a, b) => ('slot' in a.fate && 'slot' in b.fate ? Number(b.fate.slot - a.fate.slot) : 0))[0];
    if (!paidLate || !('slot' in paidLate.fate)) throw new Error('no order of the first market was paid');
    const askedBefore = asked.length;
    const since = await whatBecame(ledgerOf(), config, mintOf('t300'), [paidLate.order], { sinceSlot: paidLate.fate.slot });
    expect([since.fates, since.transactions < ring.length]).toEqual([[paidLate.fate], true]);
    // The slot is within the newest page: no page after it is asked for.
    expect(asked.length - askedBefore).toBe(1);
    // What cannot be read is said: a number of pages that is none, and a transaction the ledger lists and does not hand out.
    for (const pages of [0, 101, 1.5]) await expect(whatBecame(ledgerOf(), config, mintOf('t300'), orders, { pages })).rejects.toMatchObject({ code: 'BAD_FORM', step: 'fates' });
    const lost = whatBecame(ledgerOf(ring[3]?.signature), config, mintOf('t300'), orders);
    await expect(lost).rejects.toBeInstanceOf(FlowError);
    await expect(lost).rejects.toMatchObject({ code: 'NOT_READ', step: 'fates' });
    console.log(`fates: ${count.orders} orders of the run (${count.public} public, ${count.orders - count.public} made of notes) told what became of them by the tags the service publishes its payments under, made here from what each maker knew: ${count.filled} filled and ${count.back} paid back, each in the one transaction that spent the order's note, on the ${count.notes} notes those transactions made for the makers; read only as far as the transaction before, ${count.waited} were still waiting and ${count.lapsed} had lapsed; the note of each public order made again from what its maker kept`);
  });

  it('reads the same where a market\'s history leaves out the orders that were made of notes, if the wallet says which transactions were its own, in whatever order it names them', async () => {
    // A node lists under a market's account the transactions that name it. An order made of a note names no market:
    // it went through the engine's door for a wallet's own notes. The run made eight.
    const own = ring.filter((transaction) => transaction.groups[0]?.outer.data[0] === OWN_NOTES_DOOR);
    expect(own.length).toBe(8);
    const accounts = new Map(startingAccounts().map((account) => [decode.decode(account.address) as string, account.data]));
    const ledgerOf = (listed: readonly LedgerTransaction[]): EngineLedger => {
      const history = [...listed].reverse().map(({ signature, slot }) => ({ signature, slot, failed: false }));
      return {
        account: async (address: Address) => accounts.get(address) ?? null,
        async history(_: Address, limit: number, before?: string) {
          const from = before === undefined ? 0 : history.findIndex((entry) => entry.signature === before) + 1;
          return history.slice(from, from + limit);
        },
        transaction: async (signature: string) => ring.find((one) => one.signature === signature) ?? null,
      } as unknown as EngineLedger;
    };
    const whole = ledgerOf(ring);
    const market = ledgerOf(ring.filter((transaction) => !own.includes(transaction)));
    const service = ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(serviceSeed() as never)).shieldedAddress();
    const config = { program: GHOST, service, platform: service };
    const seen = (got: Awaited<ReturnType<typeof paid>>): string[] => got.notes.map((note) => [note.leaf, note.asset, note.amount, note.spent, note.signature, note.paidBack].join(' '));
    let lessUntold = 0;
    let spentByThem = 0;
    for (const who of wallets()) {
      const keys = keysOf(who);
      const all = await paid({ keys }, whole, config, mintOf('t300'));
      // Told of the eight, the newest first -- the other way round than they have to be read --, the reading of the
      // market's own history gives what the whole history gives: the same notes in the same order, the same spent.
      const told = await paid({ keys }, market, config, mintOf('t300'), { own: [...own].reverse().map((transaction) => transaction.signature) });
      expect(seen(told), who).toEqual(seen(all));
      expect([told.tokens, told.lamports, told.transactions], who).toEqual([all.tokens, all.lamports, ring.length]);
      // Not told, it reads the market's history alone: fewer transactions, and whatever those eight made or spent is
      // not known to it.
      const untold = await paid({ keys }, market, config, mintOf('t300'));
      expect(untold.transactions, who).toBe(ring.length - own.length);
      if (seen(untold).join('|') !== seen(all).join('|')) lessUntold += 1;
      spentByThem += all.notes.filter((note) => note.spent).length - untold.notes.filter((note) => note.spent).length;
    }
    // It matters: for some wallet of the run the market's history alone shows another picture, and notes that the
    // eight spent look unspent in it.
    expect(lessUntold).toBeGreaterThan(0);
    expect(spentByThem).toBeGreaterThan(0);
  });

  it('finds nothing in them as the ring made them: no output names its recipient, by its tag or by a key', async () => {
    for (const who of wallets()) {
      const keys = keysOf(who);
      const wallet = new Wallet({ identity: keys.address(), registry: new AssetRegistry(registry) });
      const report = await decryptTransactions({ wallet, keys, transactions: read });
      expect([wallet.utxos().length, report.storedUtxos], who).toEqual([0, 0]);
    }
  });

  it('leaves out a note whose number the registry does not hold, and says which number is missing', async () => {
    const bob = await readNotes(keysOf('bob'), read, []);
    const all = walletScan().filter((note) => note.wallet === 'bob');
    expect(bob.notes.map((note) => note.asset).every((asset) => asset === SOL_MINT)).toBe(true);
    expect(bob.notes.length).toBe(all.filter((note) => note.asset === 'sol').length);
    expect(bob.unknownNumbers).toEqual([...new Set(all.filter((note) => note.asset !== 'sol').map((note) => note.number))].sort((a, b) => (a < b ? -1 : 1)));
  });

  it('opens nothing with another wallet\'s key: what one wallet finds, no other finds', async () => {
    const seen = new Map<string, string>();
    for (const who of wallets()) {
      for (const note of (await readNotes(keysOf(who), read, registry)).notes) {
        expect(seen.get(note.hash), note.hash).toBeUndefined();
        seen.set(note.hash, who);
      }
    }
    expect(seen.size).toBe(27);
  });
});

if (!RUN) describe('the notes of a run of the engine, read with the pool\'s SDK for JavaScript', () => {
  it.skip(NO_RUN, () => {});
});
