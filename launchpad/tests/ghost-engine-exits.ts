/**
 * The two ways a token could leave the GHOST engine's ring, as a wallet that
 * does not use this site could take them with the pool's SDK alone.
 *
 * Nothing in this repository makes these transactions for anybody: the site
 * offers neither. They are built here for the tests that hold the engine to
 * what was decided for it: the tokens of a launch stay in the pool.
 *
 *   - In the open. A transaction of a wallet's own note that names a public
 *     transfer of the token: the pool pays that many out of its own account
 *     for the token into an ordinary token account. This is how lamports
 *     leave (`noteExitInputs` in `shared/src/ghost-engine/spend.ts`), with a
 *     token in the place of SOL.
 *   - Without anything in the open. A transaction one of whose outputs names
 *     no ring. The pool calls that its default ring: a note of it is spent by
 *     its owner alone, with no signature of the engine's program, and the
 *     pool pays it out to wherever its owner says. The pool's SDK builds such
 *     an output when it is told no ring for it, publishes its owner, and
 *     writes its bytes under the scheme of the pool's own ring.
 *
 * Both go through the engine's door for a wallet's own notes, its instruction
 * 3, and through no other. Up to revision 6 the engine's program handed both
 * to the pool as they were. Since revision 7 it refuses the first with its
 * error 7405 and the second with its error 7406, by what the instruction
 * says and before the pool is asked.
 *
 * The proof each carries is asked for as a wallet asks for the proof of a
 * sale. Where the prover gives none, the instruction is built all the same,
 * with zeros where the proof goes, and `proved` says so: the engine's
 * program reads no proof, so what it says of the instruction is the same.
 *
 * `atTheDoor` reads an instruction as the engine's program of revision 7
 * does, and says which of the two errors it gets, or neither.
 */
import { getSplAssetVaultAddress, getTreeAddress } from '@heliuslabs/spr/addresses';
import { InstructionTag, TransactWithdrawal, encodeTransactInstructionData, ringTransactAccounts } from '@heliuslabs/spr/interface';
import { ringAuthAddress } from '@heliuslabs/spr/internal';
import type { ShieldedAddress } from '@heliuslabs/spr/keypair';
import { AssetRegistry, Mint, type ProofOutputUtxo, SppProofInputs, createExternalData, createProofOutput, encryptConfidentialTransfer, outputBlindingSeed, transactOutputBlinding } from '@heliuslabs/spr/transaction';
import { type AccountMeta, type Address, type Instruction, address, getAddressEncoder, getProgramDerivedAddress } from '@solana/kit';
import { createAssociatedTokenAccountIdempotentInstruction, getAssociatedTokenAddressSync } from '@solana/spl-token';
import { PublicKey } from '@solana/web3.js';
import { drawElement, drawViewTag } from '../shared/src/ghost-engine/draw.js';
import type { EngineWallet } from '../shared/src/ghost-engine/flows.js';
import { TOKEN_PROGRAM } from '../shared/src/ghost-engine/instructions.js';
import { POOL } from '../shared/src/ghost-engine/mint.js';
import { type PaidNote, withViewingKey } from '../shared/src/ghost-engine/notes.js';
import { type NoteProofs, OWN_NOTES_DOOR, POOL_TREE, assembleNoteOrder } from '../shared/src/ghost-engine/spend.js';
import { fromLegacyInstructions } from '../shared/src/tx.js';

/** The engine's error for a transaction of a wallet's own notes that names a public transfer of a token. */
export const TOKEN_IN_THE_OPEN = 7405;
/** The engine's error for a transaction of a wallet's own notes one of whose outputs the pool would take for a note of its default ring. */
export const NOTE_OF_THE_DEFAULT_RING = 7406;
/** A custom error of a program as a node writes it in a program's log. */
export const asTheNodeWritesIt = (code: number): string => `custom program error: 0x${code.toString(16)}`;

/** The pool's own name for no token: what an empty place of a transaction holds. */
const NOTHING = '11111111111111111111111111111111' as Address;

/** What the engine's program of revision 7 reads of an instruction for its door for a wallet's own notes. */
export interface AtTheDoor {
  /** What the instruction moves in the open: SOL or a token, into the pool or out of it, and how much. */
  readonly inTheOpen: readonly { readonly token: boolean; readonly deposit: boolean; readonly amount: bigint }[];
  /** Of each output, whether the pool would take its bytes for a note of its default ring: the scheme it is written under, where its bytes say one. */
  readonly outputs: readonly { readonly scheme: number | null; readonly ofTheDefaultRing: boolean }[];
  /** The error the program fails the instruction with, or `null`: then it hands it to the pool. */
  readonly refusedWith: number | null;
}

/**
 * Reads an instruction for the engine's door for a wallet's own notes as the engine's program of revision 7
 * does: the public transfers it names, and of each output whether its bytes are those of a note of the pool's
 * default ring: a first byte of 1, the length of what follows in the next four, and the scheme byte 3. `null`
 * where the bytes are not such an instruction as far as the program reads them.
 */
export function atTheDoor(data: Uint8Array): AtTheDoor | null {
  if (data[0] !== OWN_NOTES_DOOR || data[1] !== InstructionTag.ringTransact) return null;
  const view = new DataView(data.buffer, data.byteOffset, data.byteLength);
  let at = 2 + 8 + 33 + 16;
  const take = (n: number): number => {
    if (at + n > data.length) throw new RangeError('the instruction ends before what the program reads of it');
    at += n;
    return at - n;
  };
  try {
    const inTheOpen: { token: boolean; deposit: boolean; amount: bigint }[] = [];
    for (let legs = data[take(1)] ?? 0; legs > 0; legs -= 1) {
      const kind = data[take(1)] ?? 255;
      if (kind > 3) return null;
      inTheOpen.push({ token: kind >= 2, deposit: kind % 2 === 0, amount: view.getBigUint64(take(8), true) });
      if (kind >= 2) take(1);
    }
    for (let i = 0; i < 2; i += 1) {
      const flag = data[take(1)] ?? 255;
      if (flag > 1) return null;
      take(32 * flag);
    }
    const outputs: { scheme: number | null; ofTheDefaultRing: boolean }[] = [];
    for (let count = data[take(1)] ?? 0; count > 0; count -= 1) {
      take(32);
      const how = data[take(1)] ?? 255;
      if (how > 1) return null;
      take(how === 0 ? 32 : 1);
      const flag = data[take(1)] ?? 255;
      if (flag > 1) return null;
      if (flag === 0) {
        outputs.push({ scheme: null, ofTheDefaultRing: false });
        continue;
      }
      const size = view.getUint16(take(2), true);
      const body = data.subarray(take(size), at);
      const framed = body.length >= 6 && body[0] === 1 && new DataView(body.buffer, body.byteOffset, body.byteLength).getUint32(1, true) === body.length - 5;
      outputs.push({ scheme: body.length >= 6 ? (body[5] ?? null) : null, ofTheDefaultRing: framed && body[5] === 3 });
    }
    const refusedWith = inTheOpen.some((leg) => leg.token) ? TOKEN_IN_THE_OPEN : outputs.some((output) => output.ofTheDefaultRing) ? NOTE_OF_THE_DEFAULT_RING : null;
    return { inTheOpen, outputs, refusedWith };
  } catch (error) {
    if (error instanceof RangeError) return null;
    throw error;
  }
}

/** What a wallet that takes a way out brings. */
export interface WayOutMeans {
  /** Whose note it is. It has to hold keys of the pool, sign a message, and have a proof made. */
  readonly wallet: EngineWallet;
  /** The engine's program: the ring the note is in. */
  readonly program: Address;
  /** A note of a token in the engine's ring, unspent. */
  readonly note: PaidNote;
  /** The pool's number for the note's token. */
  readonly number: bigint | undefined;
  /** How much of the note is to leave. Less than all of it: the rest stays a note of the engine's ring. */
  readonly amount: bigint;
  /** Where the note is in the pool's tree. */
  readonly proofs: NoteProofs;
}

/** A way out, built: what to hand a node. */
export interface WayOut {
  /** Everything of the transaction: the instruction for the engine's door, after what it needs beside it. */
  readonly instructions: readonly Instruction[];
  /** The instruction for the engine's door. */
  readonly door: Instruction;
  /** Whether the pool's prover made the proof the instruction carries. */
  readonly proved: boolean;
  /** What was said where no proof was made. */
  readonly said: string;
}

interface Stated {
  readonly inputs: SppProofInputs;
  readonly withdrawal?: Parameters<typeof TransactWithdrawal.spl>[0];
}

function rest(means: WayOutMeans): { readonly first: Uint8Array; readonly seedBytes: Uint8Array; readonly mint: Mint; readonly blinding: (place: number) => ReturnType<typeof transactOutputBlinding> } {
  const held = means.note.input.utxo;
  if (means.note.ring !== means.program || means.note.spent) throw new RangeError('a way out starts from an unspent note of the engine\'s ring');
  if (means.amount <= 0n || means.amount >= held.amount) throw new RangeError('some of the note leaves, and some of it stays');
  const first = means.note.input.nullifier();
  const seedBytes = drawElement();
  const seed = outputBlindingSeed(first, seedBytes as never);
  const mint = held.mint ?? Mint.fromRegistry(new AssetRegistry(means.number === undefined ? [] : [[means.number, held.asset]]), held.asset);
  return { first, seedBytes, mint, blinding: (place) => transactOutputBlinding(first, seed, place) };
}

async function sealed(means: WayOutMeans, first: Uint8Array, made: readonly ProofOutputUtxo[]): Promise<ReturnType<typeof encryptConfidentialTransfer>> {
  if (!means.wallet.keys) throw new RangeError('a wallet without keys of the pool spends no note');
  const [tx] = await means.wallet.keys.transactionKeys([{ viewingPublicKey: means.wallet.shielded.viewingPublicKey, firstNullifier: first as never }]);
  if (!tx) throw new Error('the wallet gave no key for the transaction');
  try {
    return encryptConfidentialTransfer(tx, { outputs: made });
  } finally {
    tx.destroy();
  }
}

async function carried(means: WayOutMeans, stated: Stated): Promise<{ readonly door: Instruction; readonly proved: boolean; readonly said: string }> {
  const { wallet, program, note } = means;
  if (!wallet.signMessage || !wallet.prove) throw new RangeError('a wallet that cannot sign a message or have a proof made spends no note');
  const where = await means.proofs({ hash: note.input.hash(), nullifier: note.input.nullifier(), leaf: note.leaf });
  const assembled = await assembleNoteOrder(stated.inputs, program, { signingPublicKey: wallet.shielded.signingPublicKey, sign: wallet.signMessage.bind(wallet) }, where);
  let proved = true;
  let said = '';
  // Zeros where the proof goes, where the prover gave none: in the places and sizes a proof of this rail has.
  let proof: Parameters<typeof assembled.withProof>[0] = { a: new Uint8Array(32), b: new Uint8Array(128), c: new Uint8Array(32), commitment: new Uint8Array(32), commitmentPok: new Uint8Array(32) } as never;
  try {
    proof = await wallet.prove(assembled);
  } catch (error) {
    proved = false;
    said = error instanceof Error ? error.message : String(error);
  }
  const data = assembled.withProof(proof);
  const tree = getTreeAddress(POOL_TREE);
  const listed = await ringTransactAccounts({
    payer: { address: wallet.address } as never,
    inputTrees: [tree],
    outputTree: tree,
    ringAuth: await ringAuthAddress(program),
    inputs: data.inputs,
    treeContexts: data.treeContexts,
    ...(stated.withdrawal === undefined ? {} : { withdrawal: TransactWithdrawal.spl(stated.withdrawal) }),
  });
  const accounts: AccountMeta[] = listed.map((a) => ({ address: a.address, role: a.role }));
  return { door: { programAddress: program, accounts, data: Uint8Array.of(OWN_NOTES_DOOR, InstructionTag.ringTransact, ...encodeTransactInstructionData(data)) }, proved, said };
}

/** The token account a wallet's address has for a token by convention: where a token that left in the open would be. */
export function ownTokenAccount(wallet: Address, mint: Address): Address {
  return address(getAssociatedTokenAddressSync(new PublicKey(mint), new PublicKey(wallet), false, new PublicKey(TOKEN_PROGRAM)).toBase58());
}

/** The pool's account for a token: every unit of it that is in a note of the pool is there. */
export async function poolTokenAccount(mint: Address): Promise<Address> {
  return getSplAssetVaultAddress(mint);
}

/**
 * The first way: `amount` of the note's token is to be paid, in the open, from the pool's account for the token
 * to the wallet's own token account, which the transaction makes first if it is not there. The rest of the note
 * stays the wallet's, as a note of the engine's ring.
 */
export async function tokenInTheOpen(means: WayOutMeans): Promise<WayOut> {
  const { wallet, program, note } = means;
  const held = note.input.utxo;
  const { first, seedBytes, mint, blinding } = rest(means);
  const stays = createProofOutput({ asset: held.asset, mint, ringProgramId: program, ownerAddress: wallet.shielded, amount: held.amount - means.amount, blinding: blinding(0) });
  const nothing = createProofOutput({ asset: NOTHING, amount: 0n, blinding: blinding(1), ringProgramId: program, compact: true });
  const encrypted = await sealed(means, first, [stays]);
  const body = encrypted.payload[0]?.data;
  if (!body) throw new Error('the pool\'s SDK left a note without its bytes');
  const [vault, bump] = await getProgramDerivedAddress({ programAddress: POOL, seeds: ['spl_asset_vault', getAddressEncoder().encode(held.asset)] });
  const to = ownTokenAccount(wallet.address, held.asset);
  const tag = drawViewTag();
  const externalData = createExternalData({
    instructionDiscriminator: InstructionTag.ringTransact,
    expiryUnixTs: BigInt(Math.floor(Date.now() / 1000) + 600),
    txViewingPublicKey: encrypted.txViewingPublicKey,
    salt: encrypted.salt as never,
    interfaceTransfers: [{ kind: 'spl', mint: held.asset as never, isDeposit: false, amount: means.amount, tokenAccount: to as never, splInterfaceBump: bump }],
    outputs: [{ utxoHash: stays.hash(POOL_TREE), ownerTag: { kind: 'inline' as const, value: tag as never }, data: withViewingKey(body, encrypted.txViewingPublicKey) }],
    resolvedOwnerTags: [tag] as never,
    messages: [],
  });
  const inputs = new SppProofInputs({ payer: wallet.address, inputUtxos: [note.input], outputs: [stays, nothing], externalData, blindingSeed: seedBytes as never, outputTreeId: POOL_TREE });
  const made = await carried(means, { inputs, withdrawal: { mint: held.asset as never, splTokenInterface: vault as never, recipientTokenAccount: to as never, tokenProgram: TOKEN_PROGRAM as never } });
  const owner = new PublicKey(wallet.address);
  const account = fromLegacyInstructions([createAssociatedTokenAccountIdempotentInstruction(owner, new PublicKey(to), owner, new PublicKey(held.asset), new PublicKey(TOKEN_PROGRAM))]);
  return { instructions: [...account, made.door], ...made };
}

/**
 * The second way: `amount` of the note's token becomes a note that names no ring, owned by `to`, and nothing
 * moves in the open. The rest of the note stays the wallet's, as a note of the engine's ring. `to` is another
 * wallet's address: on the rail that hides who spends, the pool's SDK publishes no owner that is the spender.
 */
export async function noteOfTheDefaultRing(means: WayOutMeans, to: ShieldedAddress): Promise<WayOut> {
  const { wallet, program, note } = means;
  const held = note.input.utxo;
  const { first, seedBytes, mint, blinding } = rest(means);
  const leaves = createProofOutput({ asset: held.asset, mint, ownerAddress: to, amount: means.amount, blinding: blinding(0) });
  const stays = createProofOutput({ asset: held.asset, mint, ringProgramId: program, ownerAddress: wallet.shielded, amount: held.amount - means.amount, blinding: blinding(1) });
  const encrypted = await sealed(means, first, [leaves, stays]);
  const [away, kept] = encrypted.payload;
  if (!away || !kept) throw new Error('the pool\'s SDK left a note without its bytes');
  const tag = drawViewTag();
  const externalData = createExternalData({
    instructionDiscriminator: InstructionTag.ringTransact,
    expiryUnixTs: BigInt(Math.floor(Date.now() / 1000) + 600),
    txViewingPublicKey: encrypted.txViewingPublicKey,
    salt: encrypted.salt as never,
    interfaceTransfers: [],
    // The output that names no ring is published with its owner's tag, as the pool's SDK has it, and with its
    // bytes as the SDK wrote them. The output that stays is published as every note of this ring is.
    outputs: [
      { utxoHash: leaves.hash(POOL_TREE), ownerTag: { kind: 'inline' as const, value: away.viewTag as never }, data: away.data },
      { utxoHash: stays.hash(POOL_TREE), ownerTag: { kind: 'inline' as const, value: tag as never }, data: withViewingKey(kept.data, encrypted.txViewingPublicKey) },
    ],
    resolvedOwnerTags: [away.viewTag, tag] as never,
    messages: [],
  });
  const inputs = new SppProofInputs({ payer: wallet.address, inputUtxos: [note.input], outputs: [leaves, stays], externalData, blindingSeed: seedBytes as never, outputTreeId: POOL_TREE });
  const made = await carried(means, { inputs });
  return { instructions: [made.door], ...made };
}
