/**
 * An order made of a note a wallet holds in the GHOST engine's ring.
 *
 * What a market pays a wallet is a note of the shielded pool, in the
 * engine's ring: tokens an order bought, SOL a sale or a creator's fees
 * brought, an order paid back. To sell what it bought, a wallet spends such
 * a note into an order: one transaction of the pool that takes the note in,
 * makes an order note for the market's address with the order's terms on it,
 * and gives the rest back to the wallet. The service finds the order as it
 * finds every order, fills it by the rules of the launch profile, and pays
 * the address the terms name.
 *
 * Nobody but the note's owner can make that transaction. The pool takes it
 * with a proof that the note is in its tree, that it was not spent, that
 * what goes out is what came in, and that the owner signed this very
 * transaction: the signature is checked inside the proof and stands on no
 * ledger. The engine's program lends the ring's signature to such a
 * transaction and to nothing else of a wallet's (its instruction 3): it
 * reads no market and needs no proof of the engine's own. Since its
 * revision 7 it refuses two kinds of them all the same, by what the
 * instruction says: one that names a public transfer of a token, and one
 * with an output written as a note of the pool's default ring. Nothing in
 * this file makes either: the tokens of a launch stay in the pool.
 *
 * This file states the transaction exactly as the engine's own code does,
 * with the pool's SDK for JavaScript: the same commitments, the same
 * nullifier, the same hash of the private transaction and the same public
 * statement as the SDK for Rust gives for the same inputs
 * (`tests/ghost-engine-spend.test.ts` holds it against a run of the engine).
 * Three things it takes from whoever calls it, because a wallet does not
 * have them by itself:
 *
 *   - where the note is in the pool's tree and that its nullifier is in no
 *     tree yet (`NoteProofs`): the pool's indexer knows, or anybody who
 *     follows the ledger;
 *   - the proof (`Prove`): the pool's prover makes it, and the wallet's own
 *     key holder has to ask for it, because the prover needs the secret the
 *     wallet's nullifiers are made of. Whoever proves sees the note that is
 *     spent, what it becomes, and that secret: with it every spend of that
 *     wallet can be told from then on, though nobody can spend with it;
 *   - the owner's signature over the transaction's digest (`sign`).
 *
 * What is drawn at random (`seed`, `tags`) is passed in, so that a test can
 * build a transaction of a run again.
 *
 * The same door lets lamports out of the pool. A note of SOL is spent as
 * above, and the transaction names an amount and an address on the ledger:
 * the pool moves that many lamports from its own account to that address,
 * and what is left of the note is its owner's again as a note. Amount and
 * address are part of what the owner signs and of what is proved, so nobody
 * who carries the transaction can change either. Both stand on the ledger
 * in the clear: this is where what was confidential stops being so.
 */
import { type AccountMeta, type Address, type Instruction } from '@solana/kit';
import { getTreeAddress } from '@heliuslabs/spr/addresses';
import type { ProvedTransactProof, SpendProof } from '@heliuslabs/spr/client';
import { InstructionTag, TransactWithdrawal, encodeTransactInstructionData, ringTransactAccounts } from '@heliuslabs/spr/interface';
import { assemble, authorizeHiddenOwner, ringAuthAddress } from '@heliuslabs/spr/internal';
import type { ShieldedAddress, ShieldedPublicKey, ViewingKey, X25519PublicKey } from '@heliuslabs/spr/keypair';
import { AssetRegistry, Data, Mint, type ProofInputUtxo, type ProofOutputUtxo, SOL_MINT, SppProofInputs, createExternalData, createProofOutput, encryptConfidentialTransfer, outputBlindingSeed, transactOutputBlinding } from '@heliuslabs/spr/transaction';
import { withViewingKey } from './notes.js';
import { type MarketAddress, type OrderTerms, orderHash, termsBytes } from './order.js';

/** The engine's instruction for a transaction of the pool that a wallet makes of its own notes. */
export const OWN_NOTES_DOOR = 3;
/** The tree of the pool that every note of these markets is in. */
export const POOL_TREE = 0;
/** The shape of the proof: one note in, two out. A note that is spent whole leaves the second place empty. */
const OUTPUTS = 2;
/** The pool's own name for no token: what an empty place of a transaction holds. */
const NOTHING = '11111111111111111111111111111111' as Address;

/** An order made of a note: everything its maker decides and draws. */
export interface NoteOrder {
  /** The engine's program: the ring the note is in. */
  readonly program: Address;
  /** Who pays for the transaction and signs it on the ledger. It need not be the note's owner. */
  readonly payer: Address;
  /** The note the order is made of, as the pool's SDK takes a note to spend. */
  readonly spent: ProofInputUtxo;
  /** The pool's number for the note's token, where it is a token: a note names its token by it. SOL needs none. */
  readonly number?: bigint;
  /** Whose note it is: the rest of it goes back there. */
  readonly maker: ShieldedAddress;
  readonly market: MarketAddress;
  readonly terms: OrderTerms;
  /** How much of the note the order holds, in the note's own unit. */
  readonly amount: bigint;
  /** 32 bytes drawn for this transaction: the blindings of its notes come from them. */
  readonly seed: Uint8Array;
  /** The tag each note is published with: the order's, then the rest's. Drawn, so that they name nobody. */
  readonly tags: readonly [Uint8Array, Uint8Array];
  /** The pool takes the transaction until this time, in seconds of Unix time. */
  readonly expiryUnixTs: bigint;
}

/** The notes an order of a note makes: the order's note, the rest where there is one, and the places left empty. */
export interface NoteOrderOutputs {
  /** The notes that are made: one, or two. */
  readonly made: readonly ProofOutputUtxo[];
  /** `made`, and an empty place for each that the proof's shape has more. */
  readonly all: readonly ProofOutputUtxo[];
}

/** The token of a note as a note names it. The pool's SDK knows SOL by itself, and a token by the number it is told. */
function mintOf(held: ProofInputUtxo['utxo'], number: bigint | undefined): Mint {
  try {
    return held.mint ?? Mint.fromRegistry(new AssetRegistry(number === undefined ? [] : [[number, held.asset]]), held.asset);
  } catch {
    throw new RangeError('the pool\'s number for the note\'s token is not known');
  }
}

/**
 * The notes an order of a note makes. The order's note is the market's, of
 * the token the note is of, with the order's terms on it; the rest is the
 * maker's again. Their blindings come from the note's nullifier and the seed.
 */
export function noteOrderOutputs(order: NoteOrder): NoteOrderOutputs {
  const held = order.spent.utxo;
  if (order.amount <= 0n || order.amount > held.amount) throw new RangeError('an order holds some of the note it is made of, or all of it');
  if (order.seed.length !== 32) throw new RangeError('a seed is 32 bytes');
  const first = order.spent.nullifier();
  const seed = outputBlindingSeed(first, order.seed as never);
  const of = { asset: held.asset, mint: mintOf(held, order.number), ringProgramId: order.program };
  const made: ProofOutputUtxo[] = [
    createProofOutput({ ...of, ownerAddress: order.market.shielded, amount: order.amount, blinding: transactOutputBlinding(first, seed, 0), ringDataHash: orderHash(order.terms) as never, data: new Data([{ kind: 'ringData', bytes: termsBytes(order.terms) }]) }),
  ];
  const rest = held.amount - order.amount;
  if (rest > 0n) made.push(createProofOutput({ ...of, ownerAddress: order.maker, amount: rest, blinding: transactOutputBlinding(first, seed, 1) }));
  const all = [...made];
  while (all.length < OUTPUTS) all.push(createProofOutput({ asset: NOTHING, amount: 0n, blinding: transactOutputBlinding(first, seed, all.length), ringProgramId: order.program, compact: true }));
  return { made, all };
}

/** Lamports that leave the pool: everything whoever takes them out decides and draws. */
export interface NoteExit {
  /** The engine's program: the ring the note is in. */
  readonly program: Address;
  /** Who pays for the transaction and signs it on the ledger. It need not be the note's owner. */
  readonly payer: Address;
  /** The note of SOL that is spent, as the pool's SDK takes a note to spend. */
  readonly spent: ProofInputUtxo;
  /** Whose note it is: the rest of it goes back there, as a note. */
  readonly owner: ShieldedAddress;
  /** The address on the ledger that gets the lamports. Anybody sees it, and how much it gets. */
  readonly to: Address;
  /** How many lamports leave the pool. */
  readonly lamports: bigint;
  /** 32 bytes drawn for this transaction: the blinding of the rest comes from them. */
  readonly seed: Uint8Array;
  /** The tag the rest is published with. Drawn, so that it names nobody. */
  readonly tag: Uint8Array;
  /** The pool takes the transaction until this time, in seconds of Unix time. */
  readonly expiryUnixTs: bigint;
}

/**
 * The notes a transaction makes that takes lamports out: the rest of the
 * note, which is its owner's again, or none at all where the whole note
 * leaves.
 */
export function noteExitOutputs(exit: NoteExit): NoteOrderOutputs {
  const held = exit.spent.utxo;
  if (String(held.asset) !== String(SOL_MINT)) throw new RangeError('what leaves the pool here is lamports: the note has to be of SOL');
  if (exit.lamports <= 0n || exit.lamports > held.amount) throw new RangeError('some of the note leaves the pool, or all of it');
  if (exit.seed.length !== 32) throw new RangeError('a seed is 32 bytes');
  const first = exit.spent.nullifier();
  const seed = outputBlindingSeed(first, exit.seed as never);
  const made: ProofOutputUtxo[] = [];
  const rest = held.amount - exit.lamports;
  if (rest > 0n) made.push(createProofOutput({ asset: held.asset, mint: mintOf(held, undefined), ringProgramId: exit.program, ownerAddress: exit.owner, amount: rest, blinding: transactOutputBlinding(first, seed, 0) }));
  const all = [...made];
  while (all.length < OUTPUTS) all.push(createProofOutput({ asset: NOTHING, amount: 0n, blinding: transactOutputBlinding(first, seed, all.length), ringProgramId: exit.program, compact: true }));
  return { made, all };
}

/** What is published of the notes that are made: the key of the transaction, a salt, and each note's bytes. */
export interface Sealed {
  readonly key: X25519PublicKey;
  readonly salt: Uint8Array;
  /** One for each note that is made, in their order. */
  readonly bodies: readonly Uint8Array[];
}

/**
 * Encrypts the notes that are made, each to whoever it is for, under the key
 * of this transaction. The pool's own encoding carries the recipient's
 * viewing key in the clear, which would name whoever is paid to anybody who
 * knows her address. The engine writes the transaction's key in its place,
 * which the instruction publishes anyway; a recipient does not need her own
 * key there to open the note.
 */
export function seal(tx: ViewingKey, made: readonly ProofOutputUtxo[]): Sealed {
  const encrypted = encryptConfidentialTransfer(tx, { outputs: made });
  if (encrypted.payload.length !== made.length) throw new Error('the pool\'s SDK encrypted another number of notes than it was given');
  return {
    key: encrypted.txViewingPublicKey,
    salt: encrypted.salt,
    bodies: encrypted.payload.map((slot) => {
      if (slot === undefined) throw new Error('the pool\'s SDK left a note without its bytes');
      return withViewingKey(slot.data, encrypted.txViewingPublicKey);
    }),
  };
}

/** What the pool's SDK takes to state the transaction of an order made of a note. */
export function noteOrderInputs(order: NoteOrder, outputs: NoteOrderOutputs, sealed: Sealed): SppProofInputs {
  if (sealed.bodies.length !== outputs.made.length) throw new RangeError('one body for each note that is made');
  const tags = outputs.made.map((_, i) => {
    const tag = order.tags[i];
    if (tag === undefined || tag.length !== 32) throw new RangeError('a tag is 32 bytes');
    return tag;
  });
  const externalData = createExternalData({
    instructionDiscriminator: InstructionTag.ringTransact,
    expiryUnixTs: order.expiryUnixTs,
    txViewingPublicKey: sealed.key,
    salt: sealed.salt as never,
    interfaceTransfers: [],
    outputs: outputs.made.map((output, i) => ({ utxoHash: output.hash(POOL_TREE), ownerTag: { kind: 'inline' as const, value: tags[i] as never }, data: sealed.bodies[i] ?? new Uint8Array() })),
    resolvedOwnerTags: tags as never,
    messages: [],
  });
  return new SppProofInputs({ payer: order.payer, inputUtxos: [order.spent], outputs: outputs.all, externalData, blindingSeed: order.seed as never, outputTreeId: POOL_TREE });
}

/**
 * What the pool's SDK takes to state the transaction that takes lamports
 * out. The amount and the address are in what the owner signs and in what is
 * proved: the pool moves that many lamports to that address, or nothing.
 */
export function noteExitInputs(exit: NoteExit, outputs: NoteOrderOutputs, sealed: Sealed): SppProofInputs {
  if (sealed.bodies.length !== outputs.made.length) throw new RangeError('one body for each note that is made');
  if (exit.tag.length !== 32) throw new RangeError('a tag is 32 bytes');
  const tags = outputs.made.map(() => exit.tag);
  const externalData = createExternalData({
    instructionDiscriminator: InstructionTag.ringTransact,
    expiryUnixTs: exit.expiryUnixTs,
    txViewingPublicKey: sealed.key,
    salt: sealed.salt as never,
    interfaceTransfers: [{ kind: 'sol', isDeposit: false, amount: exit.lamports, userSolAccount: exit.to as never }],
    outputs: outputs.made.map((output, i) => ({ utxoHash: output.hash(POOL_TREE), ownerTag: { kind: 'inline' as const, value: tags[i] as never }, data: sealed.bodies[i] ?? new Uint8Array() })),
    resolvedOwnerTags: tags as never,
    messages: [],
  });
  return new SppProofInputs({ payer: exit.payer, inputUtxos: [exit.spent], outputs: outputs.all, externalData, blindingSeed: exit.seed as never, outputTreeId: POOL_TREE });
}

/** Where a note is in the pool's tree, and that its nullifier is in no tree yet: what the pool's indexer hands out. */
export type NoteProofs = (note: { readonly hash: Uint8Array; readonly nullifier: Uint8Array; readonly leaf: bigint }) => Promise<SpendProof>;

/** What the pool's SDK assembled for a prover: the statement, and what proves it. */
export type Assembled = ReturnType<typeof assemble>;

/**
 * The proof of the pool for what was assembled, as the instruction carries it. What was assembled lacks the secret
 * the nullifiers of the wallet's notes are made of: whoever holds the wallet's keys puts it in and asks the pool's
 * prover. So the prover sees the note that is spent, what it becomes, and that secret.
 */
export type Prove = (assembled: Assembled) => Promise<ProvedTransactProof>;

/** The owner of a note, as far as a transaction needs her: her key, and her signature over a digest. */
export interface NoteOwner {
  readonly signingPublicKey: ShieldedPublicKey;
  /** Her Ed25519 signature over these bytes, as they are: 64 bytes. */
  sign(message: Uint8Array): Promise<Uint8Array>;
}

/**
 * States the transaction: the note is in the tree at a root the pool still
 * remembers, its nullifier is in no tree, and its owner signed the digest of
 * this very transaction. The signature goes into the proof and nowhere else.
 */
export async function assembleNoteOrder(inputs: SppProofInputs, program: Address, owner: NoteOwner, proof: SpendProof): Promise<Assembled> {
  const authorization = await authorizeHiddenOwner(inputs, { signingPublicKey: () => owner.signingPublicKey, sign: async (message: Uint8Array) => (await owner.sign(message)) as never });
  return assemble(inputs, [proof], [], { kind: 'anonymousRingEddsa', ring: program, authorization });
}

/**
 * The engine's instruction that carries the transaction: its byte for a
 * wallet's own notes, the pool's byte for a transaction of a ring, and the
 * pool's data. Its accounts are the pool's own for such a transaction, and
 * the payer is the only one that signs.
 */
export async function noteOrderInstruction(program: Address, payer: Address, assembled: Assembled, proof: ProvedTransactProof): Promise<Instruction> {
  return carried(program, payer, assembled, proof);
}

/**
 * The engine's instruction that carries a transaction which takes lamports
 * out: the same as for an order, with two accounts more at its end, the
 * pool's own account of lamports and the address that gets them.
 */
export async function noteExitInstruction(program: Address, payer: Address, assembled: Assembled, proof: ProvedTransactProof, to: Address): Promise<Instruction> {
  return carried(program, payer, assembled, proof, to);
}

async function carried(program: Address, payer: Address, assembled: Assembled, proof: ProvedTransactProof, to?: Address): Promise<Instruction> {
  // The published 0.10 SDK copies a prover attestation onto every proof.
  // Match upstream's ring-only fix. The pool rejects that trailer on a
  // ringTransact because the ring config already authenticates the CPI.
  const proved = assembled.withProof(proof);
  if (proved.circuit.kind !== 'anonymousRingEddsa') throw new Error('Expected a GHOST ring spend.');
  const { attestation: _ringAttestation, ...data } = proved;
  const tree = getTreeAddress(POOL_TREE);
  const listed = await ringTransactAccounts({
    payer: { address: payer } as never,
    inputTrees: [tree],
    outputTree: tree,
    ringAuth: await ringAuthAddress(program),
    inputs: data.inputs,
    treeContexts: data.treeContexts,
    ...(to === undefined ? {} : { withdrawal: TransactWithdrawal.sol({ recipient: to as never }) }),
  });
  const accounts: AccountMeta[] = listed.map((a) => ({ address: a.address, role: a.role }));
  return { programAddress: program, accounts, data: Uint8Array.of(OWN_NOTES_DOOR, InstructionTag.ringTransact, ...encodeTransactInstructionData(data)) };
}
