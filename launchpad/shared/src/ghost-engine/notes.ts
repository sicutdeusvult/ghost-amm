/**
 * What a wallet was paid at the GHOST engine: its notes, read from the
 * ledger with the shielded pool's own SDK.
 *
 * A market pays in notes of the shielded pool: what an order bought, its
 * change, an order paid back, a creator's share of the fees. Each is an
 * output of a transaction of the engine's ring. An order that was not filled
 * by its last slot is paid back by the service, or by its maker: either way
 * through the engine's refund door, which this file tells from the other.
 * An output of that ring does not name its recipient. Where the pool's own
 * encoding carries the recipient's viewing key in the clear, the engine
 * writes the transaction's key, and the tag it publishes with an output is
 * one that only the service and whoever is paid can compute. So a wallet of
 * the pool's own making, and an indexer that serves such wallets, shows none
 * of these notes. A wallet for the engine does three things:
 *
 *   1. it gets the transactions it may have been paid in, from any node;
 *   2. it marks every output of them as one to try: the tag the pool's SDK
 *      looks a wallet's outputs up by, and its own viewing key where the
 *      ring left the recipient out;
 *   3. it hands them to the pool's SDK with the pool's number for each
 *      token. The SDK opens what this wallet's viewing key opens, holds each
 *      note against the commitment the ledger has, and derives the note's
 *      nullifier.
 *
 * This file is steps 2 and 3, and the reading of a transaction that step 1
 * needs: the pool's instruction as it ran, and the event the pool records
 * beside it, which says where in the pool's tree the outputs went. Nothing
 * here needs a proof, an indexer or the service, and nothing here knows a
 * browser.
 *
 * A note that is found is a note the wallet owns. Whether it is still
 * unspent is said only as far as the transactions that were read go.
 */
import { type Address, getAddressDecoder, getAddressEncoder } from '@solana/kit';
import { InstructionTag } from '@heliuslabs/spr/interface';
import { X25519PublicKey, bytes16, bytes32 } from '@heliuslabs/spr/keypair';
import { ProofInputUtxo, AssetRegistry, type IndexedShieldedTransaction, type ShieldedKeys, Wallet, decryptTransactions } from '@heliuslabs/spr/transaction';

/** One instruction of a transaction as a ledger hands it out: how deep in the calls it ran, 1 for an instruction of the transaction itself. */
export interface LedgerInstruction {
  readonly program: Address;
  readonly accounts: readonly Address[];
  readonly data: Uint8Array;
  readonly stackHeight: number;
}

/** An instruction of a transaction, and every instruction that ran inside it, in the order they ran. */
export interface LedgerInstructionGroup {
  readonly outer: LedgerInstruction;
  readonly inner: readonly LedgerInstruction[];
}

/** A confirmed transaction as a ledger hands it out, with everything it ran. */
export interface LedgerTransaction {
  readonly signature: string;
  readonly slot: bigint;
  /** It failed on the ledger: nothing it ran changed anything. */
  readonly failed: boolean;
  readonly groups: readonly LedgerInstructionGroup[];
}

const decodeAddress = getAddressDecoder();
const encodeAddress = getAddressEncoder();
const hex = (bytes: Uint8Array): string => Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('');

/** Reads bytes in order and throws a `RangeError` where they end early or are not what they have to be. */
class Reader {
  #at = 0;
  constructor(private readonly bytes: Uint8Array) {}
  take(length: number): Uint8Array {
    if (!Number.isInteger(length) || length < 0 || this.#at + length > this.bytes.length) throw new RangeError('the bytes end early');
    const out = this.bytes.subarray(this.#at, this.#at + length);
    this.#at += length;
    return out;
  }
  u8(): number {
    return this.take(1)[0] ?? 0;
  }
  u16(): number {
    const b = this.take(2);
    return (b[0] ?? 0) | ((b[1] ?? 0) << 8);
  }
  u32(): number {
    const b = this.take(4);
    return ((b[0] ?? 0) | ((b[1] ?? 0) << 8) | ((b[2] ?? 0) << 16)) + (b[3] ?? 0) * 0x1000000;
  }
  u64(): bigint {
    const b = this.take(8);
    return new DataView(b.buffer, b.byteOffset, 8).getBigUint64(0, true);
  }
  /** One byte that is 0 or 1. */
  flag(): boolean {
    const byte = this.u8();
    if (byte > 1) throw new RangeError('a flag is 0 or 1');
    return byte === 1;
  }
  done(): boolean {
    return this.#at === this.bytes.length;
  }
}

/** What the pool takes for outputs, legs and trees in one transaction, at most. */
const MAX_OUTPUTS = 16;
const MAX_LEGS = 32;
const MAX_TREES = 2;
/**
 * The bytes that follow the three counts of a circuit's name, by the kind the name begins with: nothing, the data
 * of a proof with a hidden owner (97), of one with a key in the clear (96), and a cache selection (40) after either.
 */
const CIRCUIT_BYTES: readonly number[] = [0, 0, 0, 97, 40, 40, 137, 96, 136];
const PROOF_BYTES = 192;

/** The pool's instructions that spend notes and make new ones with a proof: by a wallet, by a ring, by a ring's authority. */
const TRANSACTS: readonly number[] = [InstructionTag.transact, InstructionTag.ringTransact, InstructionTag.ringAuthorityTransact];

/** One output of a transact as the pool published it. */
export interface PublishedOutput {
  /** The commitment the pool appended to its tree. */
  readonly hash: Uint8Array;
  /** The tag the instruction published with it. */
  readonly tag: Uint8Array;
  /** What the instruction published for whoever can open it: nothing, where another output's bytes cover this one. */
  readonly data: Uint8Array | null;
}

/** What a reader needs of a transact of the pool. */
export interface PoolTransact {
  /** Which of the pool's instructions it is: `InstructionTag.transact`, `.ringTransact` or `.ringAuthorityTransact`. */
  readonly kind: number;
  /** The viewing key of the transaction, 33 bytes, and its salt, 16: every output is encrypted under them. */
  readonly viewingKey: Uint8Array;
  readonly salt: Uint8Array;
  readonly outputs: readonly PublishedOutput[];
  /** Published bytes that belong to no output. */
  readonly messages: readonly { readonly tag: Uint8Array; readonly data: Uint8Array }[];
  /** The nullifiers of the notes it spent, in the order it names them. */
  readonly nullifiers: readonly Uint8Array[];
}

/**
 * Reads the data of an instruction of the pool as a transact, whole: `null`
 * where it is another instruction, or where a byte is not what a transact
 * has there. `accounts` are the instruction's own: an output may name its
 * tag as one of them.
 */
export function readTransact(data: Uint8Array, accounts: readonly Address[]): PoolTransact | null {
  return parseTransact(data, accounts, false);
}

/** The market opening carries a bare pool payload. It has exactly two real
 * reserve outputs on the 2-in, 4-out circuit. Compact padding stays off wire.
 * The history reader remains permissive about other transaction shapes. */
export function readOpeningPool(payload: Uint8Array): PoolTransact | null {
  return parseTransact(Uint8Array.of(InstructionTag.ringTransact, ...payload), [], true);
}

function parseTransact(data: Uint8Array, accounts: readonly Address[], opening: boolean): PoolTransact | null {
  try {
    const r = new Reader(data);
    const kind = r.u8();
    if (!TRANSACTS.includes(kind)) return null;
    r.u64(); // when it expires
    const viewingKey = r.take(33).slice();
    const salt = r.take(16).slice();
    const legs = r.u8();
    if (legs > MAX_LEGS || (opening && legs !== 0)) return null;
    for (let i = 0; i < legs; i++) {
      // What moves in or out in the clear: SOL in, SOL out, a token in, a token out. A token's leg names one byte more.
      const leg = r.u8();
      if (leg > 3) return null;
      r.u64();
      if (leg >= 2) r.u8();
    }
    for (let i = 0; i < 2; i++) {
      if (!r.flag()) continue;
      if (opening) return null; // No data hash or ring data hash on a market transition.
      r.take(32);
    }
    const count = r.u8();
    if (count > MAX_OUTPUTS || (opening && count !== 2)) return null;
    const outputs: PublishedOutput[] = [];
    for (let i = 0; i < count; i++) {
      const hash = r.take(32).slice();
      const how = r.u8();
      let tag: Uint8Array;
      if (how === 0) tag = r.take(32).slice();
      else if (how === 1) {
        const named = accounts[r.u8()];
        if (named === undefined) return null;
        tag = new Uint8Array(encodeAddress.encode(named));
      } else return null;
      const body = r.flag() ? r.take(r.u16()).slice() : null;
      if (opening && (!body || body.length <= KEY_AT + KEY_BYTES || body[0] !== 1 || body[5] !== 4
          || new DataView(body.buffer, body.byteOffset).getUint32(1, true) !== body.length - 5
          || !viewingKey.every((b, j) => b === body[KEY_AT + j]))) return null;
      outputs.push({ hash, tag, data: body });
    }
    const messages: { tag: Uint8Array; data: Uint8Array }[] = [];
    const published = r.u8();
    if (opening && published !== 0) return null;
    for (let i = 0; i < published; i++) messages.push({ tag: r.take(32).slice(), data: r.take(r.u16()).slice() });
    r.take(32); // the hash of the private part
    const id = r.u16();
    const circuit = CIRCUIT_BYTES[id];
    if (circuit === undefined) return null;
    const shape = r.take(3 + circuit);
    // Rust signable() accepts ConfidentialRingEddsa with three public slots.
    if (opening && (id !== 1 || shape[0] !== 2 || shape[1] !== 4 || shape[2] !== 3)) return null;
    r.take(PROOF_BYTES);
    const inputs = r.u8();
    if (opening && inputs !== 2) return null;
    const nullifiers: Uint8Array[] = [];
    for (let i = 0; i < inputs; i++) {
      nullifiers.push(r.take(32).slice());
      const tree = r.u8();
      if (tree >= MAX_TREES || (opening && tree !== 0)) return null;
    }
    const trees = r.u8();
    if (trees > MAX_TREES || (opening && trees !== 1)) return null;
    r.take(4 * trees);
    // SDK 0.10 can append one secp256k1 proof attestation to a default
    // transfer. Ring instructions are authenticated by the ring instead.
    if (!r.done()) {
      if (kind !== InstructionTag.transact || r.u8() !== 0) return null;
      r.take(64);
      if (r.u8() > 3) return null;
    }
    return r.done() ? { kind, viewingKey, salt, outputs, messages, nullifiers } : null;
  } catch (error) {
    if (error instanceof RangeError) return null;
    throw error;
  }
}

/** What the pool records beside a transact: what only it could know when the instruction ran. */
export interface TransactEvent {
  /** The tree the outputs were appended to, and the place of the first of them: the others follow it. */
  readonly outputTree: Address;
  readonly firstLeaf: bigint;
}

/** The kind of event the pool records for a transact. */
const TRANSACT_EVENT = 2;

/** Reads the data of the pool's event instruction as the event of a transact: `null` where it is anything else. */
export function readTransactEvent(data: Uint8Array): TransactEvent | null {
  try {
    const r = new Reader(data);
    if (r.u8() !== InstructionTag.emitEvent || r.u8() !== TRANSACT_EVENT) return null;
    const trees = r.u32();
    if (trees > MAX_TREES) return null;
    r.take(40 * trees); // each tree the inputs came from, and where its queue stood
    const outputTree = decodeAddress.decode(r.take(32));
    const firstLeaf = r.u64();
    return r.done() ? { outputTree, firstLeaf } : null;
  } catch (error) {
    if (error instanceof RangeError) return null;
    throw error;
  }
}

/**
 * Who called an inner instruction: the nearest instruction before it that ran one call less deep, or the outer
 * one. `at` is its place among the inner instructions, -1 for the outer one.
 */
function callerOf(group: LedgerInstructionGroup, at: number): { readonly instruction: LedgerInstruction; readonly at: number } | undefined {
  const above = (group.inner[at]?.stackHeight ?? 0) - 1;
  for (let i = at - 1; i >= 0; i--) {
    const earlier = group.inner[i];
    if (earlier !== undefined && earlier.stackHeight === above) return { instruction: earlier, at: i };
  }
  return group.outer.stackHeight === above ? { instruction: group.outer, at: -1 } : undefined;
}

/**
 * Every transact of the pool a transaction ran, as the pool's SDK takes a
 * transaction to read: its outputs with their places in the pool's tree, the
 * key and the salt they are encrypted under, the nullifiers it spent.
 *
 * A transact counts only with the event the pool itself recorded for it: an
 * event instruction of the pool whose direct caller is that transact. Anybody
 * can call the pool's event instruction with bytes of their own making, so
 * one that some other instruction called is passed over. A transaction that
 * failed changed nothing, and yields nothing.
 */
export function shieldedTransactions(transaction: LedgerTransaction, pool: Address): IndexedShieldedTransaction[] {
  if (transaction.failed) return [];
  const out: IndexedShieldedTransaction[] = [];
  for (const group of transaction.groups) {
    group.inner.forEach((instruction, at) => {
      if (instruction.program !== pool || instruction.data[0] !== InstructionTag.emitEvent) return;
      const event = readTransactEvent(instruction.data);
      if (!event) return;
      const caller = callerOf(group, at);
      if (caller === undefined || caller.instruction.program !== pool) return;
      const transact = readTransact(caller.instruction.data, caller.instruction.accounts);
      if (!transact) return;
      // The key every output is encrypted under. Where it is no key, nothing of the transact can be opened.
      let viewingKey: X25519PublicKey;
      try {
        viewingKey = X25519PublicKey.fromBytes(transact.viewingKey);
      } catch {
        return;
      }
      // A ring's transact is called by the ring's program.
      const ring = caller.at < 0 ? undefined : callerOf(group, caller.at)?.instruction.program;
      out.push({
        slot: transaction.slot,
        txSignature: transaction.signature as IndexedShieldedTransaction['txSignature'],
        eventIndex: out.length,
        txViewingPublicKey: viewingKey,
        salt: bytes16(transact.salt),
        outputSlots: transact.outputs.map((output, i) => ({
          viewTag: bytes32(output.tag),
          outputContext: { hash: bytes32(output.hash), tree: event.outputTree, leafIndex: event.firstLeaf + BigInt(i) },
          payload: output.data ?? new Uint8Array(),
        })),
        messages: transact.messages.map((message) => ({ viewTag: bytes32(message.tag), data: message.data })),
        nullifiers: transact.nullifiers.map((nullifier) => bytes32(nullifier)),
        proofless: false,
        ...(transact.kind !== InstructionTag.transact && ring !== undefined ? { ringProgramId: ring } : {}),
      });
    });
  }
  return out;
}

/** Where the pool's own encoding of an encrypted output carries the recipient's viewing key: after one byte, a length and the scheme. */
const KEY_AT = 6;
const KEY_BYTES = 33;
/** The schemes whose outputs carry that key: an output of the pool's own ring, and an output of another ring. */
const KEYED_SCHEMES: readonly number[] = [3, 4];

/** The first byte of an instruction for the engine's refund door: the door whose payload is in a stage, and the door that carries it. */
const REFUND_DOOR: readonly number[] = [9, 25];

/**
 * Whether a transaction went through the engine's refund door: what it paid
 * is an order paid back, whole, to the address the order names. Whoever sent
 * it, the service or the order's maker, the engine's program let it through
 * only after the order's last slot.
 */
export function paidBack(transaction: LedgerTransaction, engine: Address): boolean {
  return !transaction.failed && transaction.groups.some((group) => group.outer.program === engine && REFUND_DOOR.includes(group.outer.data[0] ?? -1));
}

/**
 * An output's bytes with a viewing key written where the ring left the
 * recipient out. Bytes that are not an encrypted output of that shape are
 * handed back as they are. Nothing of the ciphertext is touched: the key in
 * that place decides only whether a reader tries the output.
 */
export function withViewingKey(payload: Uint8Array, key: X25519PublicKey): Uint8Array {
  if (payload.length < KEY_AT + KEY_BYTES || payload[0] !== 1 || !KEYED_SCHEMES.includes(payload[5] ?? -1)) return payload;
  if (new DataView(payload.buffer, payload.byteOffset, payload.byteLength).getUint32(1, true) !== payload.length - 5) return payload;
  const out = Uint8Array.from(payload);
  out.set(key.toBytes(), KEY_AT);
  return out;
}

/** A note of a wallet, as the pool's SDK read it and held it against the ledger's commitment. */
export interface PaidNote {
  /** The mint of its token; the pool's own name for SOL where it is SOL. */
  readonly asset: Address;
  readonly amount: bigint;
  /** The ring it can be spent in: the engine's program, for a note a market paid. Absent for a note of the pool's own ring. */
  readonly ring?: Address;
  /** The transaction that made it, and the slot that transaction landed in. */
  readonly signature: string;
  readonly slot: bigint;
  /** Where it is in the pool's tree, and its commitment there, in hex. */
  readonly leaf: bigint;
  readonly hash: string;
  /** Its nullifier, in hex: what the pool records when it is spent. */
  readonly nullifier: string;
  /** One of the transactions that were read spent it. `false` says nothing of transactions that were not read. */
  readonly spent: boolean;
  /**
   * The note as the pool's SDK takes one to spend: with its blinding, which nobody knows but its owner and
   * whoever paid it. It is for the wallet that read it and goes nowhere else but to whoever proves the spend.
   */
  readonly input: ProofInputUtxo;
}

/** What reading a wallet's notes came to. */
export interface NotesRead {
  readonly notes: readonly PaidNote[];
  /** Outputs that were tried: every output of every transaction that was read. */
  readonly tried: number;
  /**
   * The pool's numbers of tokens the registry that was given does not hold, where an output this wallet could
   * open named one: such a note is left out, and the number says which registration to fetch.
   */
  readonly unknownNumbers: readonly bigint[];
}

/**
 * Reads a wallet's notes out of transactions of the pool: every output is
 * tried with the wallet's own viewing key, whatever tag it was published
 * with and whatever key its bytes name. `registry` is the pool's number for
 * each token a note may name, with the mint it stands for; SOL needs no
 * entry. `keys` is the wallet's key holder as the pool's SDK takes it: it is
 * asked to decrypt and to derive, and hands out no key.
 */
export async function readNotes(keys: ShieldedKeys, transactions: readonly IndexedShieldedTransaction[], registry: readonly (readonly [bigint, Address])[]): Promise<NotesRead> {
  const identity = keys.address();
  const own = keys.viewingPublicKeys()[0];
  if (!own) throw new RangeError('the wallet holds no viewing key');
  // The tag the pool's SDK looks a wallet's outputs up by.
  const tag = identity.signingPublicKey.confidentialViewTag();
  const made = new Map<string, { signature: string; slot: bigint }>();
  let tried = 0;
  const marked = transactions.map((transaction) => ({
    ...transaction,
    outputSlots: transaction.outputSlots.map((slot) => {
      tried += 1;
      made.set(hex(slot.outputContext.hash), { signature: transaction.txSignature, slot: transaction.slot });
      return { ...slot, viewTag: tag, payload: withViewingKey(slot.payload, own) };
    }),
  }));
  const wallet = new Wallet({ identity, registry: new AssetRegistry(registry) });
  const report = await decryptTransactions({ wallet, keys, transactions: marked });
  const notes = wallet.utxos().map((held): PaidNote => {
    const from = made.get(hex(held.outputContext.hash));
    if (!from) throw new Error('the pool\'s SDK handed back a note of no transaction it was given');
    return {
      asset: held.utxo.asset,
      amount: held.utxo.amount,
      ...(held.utxo.ringProgramId === undefined ? {} : { ring: held.utxo.ringProgramId }),
      signature: from.signature,
      slot: from.slot,
      leaf: held.outputContext.leafIndex,
      hash: hex(held.outputContext.hash),
      nullifier: hex(held.nullifier),
      spent: held.spent,
      input: new ProofInputUtxo({
        utxo: held.utxo,
        nullifierPublicKey: identity.nullifierPublicKey,
        nullifier: held.nullifier,
        ...(held.dataHash === undefined ? {} : { dataHash: held.dataHash }),
        ...(held.ringDataHash === undefined ? {} : { ringDataHash: held.ringDataHash }),
      }),
    };
  });
  notes.sort((a, b) => (a.leaf < b.leaf ? -1 : a.leaf > b.leaf ? 1 : 0));
  return { notes, tried, unknownNumbers: report.unknownAssetIds };
}

/** What `getTransaction` answers, as far as this file reads it. */
type RawInstruction = { readonly programIdIndex?: unknown; readonly accounts?: unknown; readonly data?: unknown; readonly stackHeight?: unknown };

/**
 * A transaction as a node's `getTransaction` answers it with `encoding:
 * "json"`, read into what this file takes. `decode58` turns the node's text
 * for an instruction's data into bytes. Throws a `RangeError` where the
 * answer is not a transaction of that shape: a node that leaves out how deep
 * an inner instruction ran cannot be read here, because nothing else says
 * which instruction called the pool's event.
 */
export function ledgerTransaction(answer: unknown, signature: string, decode58: (text: string) => Uint8Array): LedgerTransaction {
  const no = (what: string): never => {
    throw new RangeError(`the node's answer is not a transaction this file can read: ${what}`);
  };
  const record = (value: unknown, what: string): Record<string, unknown> => (typeof value === 'object' && value !== null && !Array.isArray(value) ? (value as Record<string, unknown>) : no(what));
  const list = (value: unknown, what: string): readonly unknown[] => (Array.isArray(value) ? value : no(what));
  const top = record(answer, 'it is no object');
  const meta = record(top['meta'], 'it has no meta');
  const message = record(record(top['transaction'], 'it has no transaction')['message'], 'it has no message');
  const slot = top['slot'];
  if (typeof slot !== 'number' || !Number.isSafeInteger(slot) || slot < 0) no('its slot is no number');
  const loaded = meta['loadedAddresses'] === undefined || meta['loadedAddresses'] === null ? {} : record(meta['loadedAddresses'], 'its loaded addresses');
  // The addresses an instruction names by their number: the message's own, then those it looked up, the writable ones first.
  const keys = [...list(message['accountKeys'], 'its account keys'), ...list(loaded['writable'] ?? [], 'its loaded addresses'), ...list(loaded['readonly'] ?? [], 'its loaded addresses')].map((key) =>
    typeof key === 'string' ? (key as Address) : no('an account key is no text'),
  );
  const instruction = (raw: unknown, height: number | undefined): LedgerInstruction => {
    const one = record(raw, 'an instruction') as RawInstruction;
    const stackHeight = height ?? one.stackHeight;
    if (typeof stackHeight !== 'number' || !Number.isInteger(stackHeight) || stackHeight < 1) no('it does not say how deep an inner instruction ran');
    const named = (index: unknown): Address => (typeof index === 'number' && Number.isInteger(index) && keys[index] !== undefined ? (keys[index] as Address) : no('an instruction names an account the transaction does not have'));
    if (typeof one.data !== 'string') no('the data of an instruction is no text');
    return { program: named(one.programIdIndex), accounts: list(one.accounts, 'the accounts of an instruction').map(named), data: decode58(one.data as string), stackHeight: stackHeight as number };
  };
  const inner = new Map<number, readonly unknown[]>();
  for (const entry of list(meta['innerInstructions'] ?? [], 'its inner instructions')) {
    const one = record(entry, 'an entry of its inner instructions');
    if (typeof one['index'] !== 'number') no('an entry of its inner instructions has no index');
    inner.set(one['index'] as number, list(one['instructions'], 'an entry of its inner instructions'));
  }
  const groups = list(message['instructions'], 'its instructions').map((raw, i) => ({ outer: instruction(raw, 1), inner: (inner.get(i) ?? []).map((within) => instruction(within, undefined)) }));
  return { signature, slot: BigInt(slot as number), failed: meta['err'] !== null && meta['err'] !== undefined, groups };
}
