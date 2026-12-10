/**
 * The shielded pool's tree, for the tests: where a note is in it, and that
 * a nullifier is in no tree yet.
 *
 * A wallet that spends a note has to show the pool where the note is in its
 * tree. On a real network the pool's indexer hands that out. A test has no
 * indexer, so this file stands in for one: it takes every leaf of the tree in
 * its order and computes what an indexer would answer. Nothing here is
 * shipped with the site, and nothing here is a test.
 *
 * The tree of notes is a Poseidon tree of height 32 whose empty leaf is 32
 * zero bytes. The tree of nullifiers is one of height 40 that holds ranges:
 * it starts with the one range from 0 to the largest element, and stays so
 * until the pool's queue of spent nullifiers is worked into it. Nothing in
 * these tests does that, so absence is shown against the tree as it starts;
 * `absent` refuses any other.
 */
import type { SpendProof } from '@heliuslabs/spr/client';
import { InstructionTag, decodeTreeHeadRoots } from '@heliuslabs/spr/interface';
import { decodeRingDepositInstructionData } from '@heliuslabs/spr/internal';
import { poseidon } from '@heliuslabs/spr/keypair';
import { type Address, getAddressEncoder } from '@solana/kit';
import { type EngineLedger, HISTORY_PAGE } from '../shared/src/ghost-engine/flows.js';
import { readTransact } from '../shared/src/ghost-engine/notes.js';
import { SOL_ASSET, depositNoteHash, ringElement } from '../shared/src/ghost-engine/order.js';
import type { NoteProofs } from '../shared/src/ghost-engine/spend.js';

export const STATE_TREE_HEIGHT = 32;
export const NULLIFIER_TREE_HEIGHT = 40;
/** The order of the field the pool computes in. */
const FIELD = 21888242871839275222246405745257275088548364400416034343698204186575808495617n;

const hex = (bytes: Uint8Array): string => Buffer.from(bytes).toString('hex');
const element = (n: bigint): Uint8Array => new Uint8Array(Buffer.from(n.toString(16).padStart(64, '0'), 'hex'));
const pair = (left: Uint8Array, right: Uint8Array): Uint8Array => poseidon([left as never, right as never]);

/** The root of an empty tree of each height: of 0 the empty leaf itself. Poseidon must be initialized. */
function emptyRoots(): Uint8Array[] {
  const out: Uint8Array[] = [new Uint8Array(32)];
  for (let level = 0; level < NULLIFIER_TREE_HEIGHT; level++) out.push(pair(out[level] as Uint8Array, out[level] as Uint8Array));
  return out;
}

/** The way from a leaf to the root of the tree of notes that holds these leaves and no other: a sibling for each level, and the root. */
export function stateProof(leaves: readonly Uint8Array[], index: number): { readonly path: Uint8Array[]; readonly root: Uint8Array } {
  if (!Number.isInteger(index) || index < 0 || index >= leaves.length) throw new RangeError('the tree has no such leaf');
  const empty = emptyRoots();
  let level: Uint8Array[] = [...leaves];
  let at = index;
  const path: Uint8Array[] = [];
  for (let height = 0; height < STATE_TREE_HEIGHT; height++) {
    path.push(level[at ^ 1] ?? (empty[height] as Uint8Array));
    const above: Uint8Array[] = [];
    for (let i = 0; i < level.length; i += 2) above.push(pair(level[i] as Uint8Array, level[i + 1] ?? (empty[height] as Uint8Array)));
    level = above;
    at >>= 1;
  }
  return { path, root: level[0] as Uint8Array };
}

/** The root of the tree of nullifiers as it starts: one range, from 0 to the largest element. */
export function emptyNullifierRoot(): Uint8Array {
  const empty = emptyRoots();
  let node = pair(element(0n), element(FIELD - 1n));
  for (let height = 0; height < NULLIFIER_TREE_HEIGHT; height++) node = pair(node, empty[height] as Uint8Array);
  return node;
}

/**
 * What a wallet hands the pool's SDK for a note it spends: where the note is
 * in the tree of notes that holds `leaves`, at the root the pool keeps at
 * `stateRootIndex` of its history, and that its nullifier is in no tree.
 * `nullifierRoot` is the root the pool's tree account holds: it has to be the
 * root the tree of nullifiers starts with.
 */
export function spendProof(tree: Address, leaves: readonly Uint8Array[], note: { readonly hash: Uint8Array; readonly nullifier: Uint8Array; readonly leaf: bigint }, stateRootIndex: number, nullifierRoot: Uint8Array): SpendProof {
  const index = Number(note.leaf);
  if (hex(leaves[index] ?? new Uint8Array()) !== hex(note.hash)) throw new RangeError('the note is not the leaf of the tree at its place');
  const start = emptyNullifierRoot();
  if (hex(nullifierRoot) !== hex(start)) throw new RangeError('the tree of nullifiers is no longer as it started: this stand-in for an indexer cannot show that a nullifier is not in it');
  const { path, root } = stateProof(leaves, index);
  const merkleContext = { treeType: 0, tree };
  const empty = emptyRoots();
  return {
    state: { leaf: note.hash as never, merkleContext, path: path as never, leafIndex: note.leaf, root: root as never, rootSeq: 0n, rootIndex: stateRootIndex },
    nullifier: {
      leaf: note.nullifier as never, merkleContext, path: empty.slice(0, NULLIFIER_TREE_HEIGHT) as never,
      lowElement: element(0n) as never, lowElementIndex: 0n, highElement: element(FIELD - 1n) as never, highElementIndex: 0n, root: start as never, rootSeq: 0n, rootIndex: 0,
    },
  };
}

/**
 * Every leaf of the pool's tree, in its order, read from a ledger: the
 * transactions that name the tree's account, the oldest first, and in each
 * the instructions of the pool that add notes. A deposit into the engine's
 * ring adds a note for each of its entries, and what the deposit publishes
 * says which; a transaction of a ring adds the notes it publishes. An
 * instruction that changes the tree in a way this file does not read stops
 * it: the tree would no longer be the pool's.
 */
export async function leavesOnLedger(ledger: Pick<EngineLedger, 'history' | 'transaction'>, pool: Address, program: Address, tree: Address): Promise<Uint8Array[]> {
  const signatures: string[] = [];
  for (let before: string | undefined; ; ) {
    const entries = await ledger.history(tree, HISTORY_PAGE, before);
    for (const entry of entries) if (!entry.failed) signatures.push(entry.signature);
    const last = entries[entries.length - 1];
    if (last === undefined || entries.length < HISTORY_PAGE) break;
    before = last.signature;
  }
  const ring = ringElement(program);
  const bytes = getAddressEncoder();
  const leaves: Uint8Array[] = [];
  for (const signature of signatures.reverse()) {
    const transaction = await ledger.transaction(signature);
    if (transaction === null) throw new Error(`the ledger listed ${signature} and does not hand it out`);
    for (const group of transaction.groups) {
      for (const instruction of [group.outer, ...group.inner]) {
        if (instruction.program !== pool) continue;
        const kind = instruction.data[0];
        if (kind === InstructionTag.ringDeposit) {
          // Its accounts: the tree, the depositor, the ring's address, the pool; two more where it holds SOL; then
          // four for each token, the second of them the mint.
          const deposit = decodeRingDepositInstructionData(instruction.data.subarray(1));
          const tokensFrom = 4 + (deposit.assets.some((asset) => asset.kind === 'sol') ? 2 : 0);
          for (const entry of deposit.deposits) {
            const asset = deposit.assets[entry.assetIndex];
            if (asset === undefined) throw new Error('a deposit names a token it does not list');
            const token = deposit.assets.slice(0, entry.assetIndex).filter((one) => one.kind === 'spl').length;
            const mint = asset.kind === 'sol' ? undefined : instruction.accounts[tokensFrom + 4 * token + 1];
            if (asset.kind !== 'sol' && mint === undefined) throw new Error('a deposit of a token does not name its mint where the pool reads it');
            leaves.push(depositNoteHash(ring, mint === undefined ? SOL_ASSET : new Uint8Array(bytes.encode(mint)), entry.amount, entry.ringDataHash, entry.ownerUtxoHash));
          }
        } else if (kind === InstructionTag.ringTransact) {
          const transact = readTransact(instruction.data, []);
          if (transact === null) throw new Error('a transaction of a ring could not be read');
          for (const output of transact.outputs) leaves.push(output.hash);
        } else if (kind === InstructionTag.deposit || kind === InstructionTag.transact || kind === InstructionTag.mergeTransact || kind === InstructionTag.ringMergeTransact || kind === InstructionTag.ringAuthorityTransact) {
          throw new Error(`the tree was changed by an instruction of the pool this stand-in for an indexer does not read: ${kind}`);
        }
      }
    }
  }
  return leaves;
}

/**
 * What an indexer of the pool would hand a wallet for a note it spends, made
 * from a ledger: the tree is read whole, and it has to be the pool's own --
 * its root is the newest root the pool's tree account holds. A transaction
 * that lands between the two readings makes them differ, so they are read
 * again a few times before this gives up.
 */
export function proofsOnLedger(ledger: Pick<EngineLedger, 'history' | 'transaction' | 'account'>, pool: Address, program: Address, tree: Address): NoteProofs {
  return async (note) => {
    for (let tries = 0; ; tries++) {
      const account = await ledger.account(tree);
      if (account === null) throw new Error('the ledger has no tree of the pool');
      const head = decodeTreeHeadRoots(account);
      const leaves = await leavesOnLedger(ledger, pool, program, tree);
      const index = Number(note.leaf);
      if (index < leaves.length && hex(stateProof(leaves, index).root) === hex(head.stateRoot)) return spendProof(tree, leaves, note, head.stateRootIndex, head.nullifierRoot);
      if (tries === 4) throw new Error(`the tree read from the ledger (${leaves.length} leaves) is not the tree the pool's account holds`);
      await new Promise((resolve) => setTimeout(resolve, 500));
    }
  };
}
