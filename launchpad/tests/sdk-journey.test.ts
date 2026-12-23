/**
 * SDK 0.10 default-ring journey. Real wallet builders, intent checks, note
 * encryption, commitments, unsigned wire messages, wallet sync and recovery.
 * The index, registry, roots and blockhash are fixtures. The prover boundary
 * returns inert zero bytes. Nothing here signs, submits or verifies a proof.
 */
import {
  type Bytes32, LocalKeys, MergeEncryptionScheme,
  SHIELDED_POOL_PROGRAM_ID, SOL_MINT, ShieldedKeypair, USER_REGISTRY_PROGRAM_ID, syncWallet,
} from '@heliuslabs/spr';
import { DEFAULT_TREE_ID, InstructionTag, type TransactInstructionData } from '@heliuslabs/spr/interface';
import {
  encodeDepositInstructionData, encodeMergeOutputData, encodeMergeTransactInstructionData,
  encodeOutputData, encodeProofless, encodeTransactInstructionData, prepareProverMerge, prepareTransfer,
} from '@heliuslabs/spr/internal';
import { type IndexedShieldedTransaction, EncryptedScheme, depositBlinding, ownerUtxoHash } from '@heliuslabs/spr/transaction';
import { loadPersistedWallet, savePersistedWallet, walletSnapshotCipher } from '@heliuslabs/spr/wallet';
import { type Signature, type Transaction, blockhash, getAddressEncoder, getProgramDerivedAddress } from '@solana/kit';
import bs58 from 'bs58';
import { expect, it, vi } from 'vitest';
import { syntheticTransaction } from '../shared/src/ghost.js';
import {
  type RingsContext, createRingsClient, depositTransaction, historyRowsOf, mergeTransaction, newWalletState,
  privateBalance, privateNoteCount, privateReadIncomplete, syncRings, transferTransaction, withdrawTransaction,
} from '../shared/src/privacy.js';
import { instructionsOf } from '../shared/src/tx.js';
import { PLACEHOLDER_PROOF } from './helpers.js';

const asset = SOL_MINT;
const treeId = DEFAULT_TREE_ID;
const root = (value: number) => Uint8Array.from({ length: 32 }, (_, i) => i === 31 ? value : 0) as Bytes32;
const roots = {
  treeId, slot: { id: treeId, utxoRoot: root(1), nullifierRoot: root(2) },
  utxoRootIndex: 3, nullifierRootIndex: 4,
};
const proof = PLACEHOLDER_PROOF as TransactInstructionData['proof'];
const includes = (values: readonly Bytes32[], value: Bytes32) =>
  values.some(v => v.every((byte, i) => byte === value[i]));

it('round trips a SOL deposit, transfer, opted-in merge, withdrawal and restored wallet on an offline ledger', async () => {
  const blocked = vi.fn(async (): Promise<never> => { throw new Error('No network, signer or proof service in this test'); });
  const client = await createRingsClient({
    rpcUrl: 'https://offline.invalid/rpc', sprUrl: 'https://offline.invalid/spr', fetch: blocked,
  });
  const tree = client.tree;
  const ledger: IndexedShieldedTransaction[] = [];
  let additional: IndexedShieldedTransaction | undefined;
  let tip = 100n;
  let leaf = 0n;
  const page = <T>(data: T[]) => ({ context: { blockTime: 0n, slot: tip }, data, paginationToken: null });
  const events = (after: bigint | undefined, match: (tx: IndexedShieldedTransaction) => boolean) =>
    page(ledger.filter(tx => tx.slot > (after ?? 0n) && !tx.proofless && match(tx))
      .map(tx => ({ slot: tx.slot, signature: tx.txSignature,
        events: additional?.txSignature === tx.txSignature ? [tx, additional] : [tx] })));
  client.getLatestBlockhash = async () => ({ blockhash: blockhash('11111111111111111111111111111111'), lastValidBlockHeight: 500n });
  client.getShieldedTransactionsByTags = async ({ tags, filters }) =>
    events(filters?.slot?.gt, tx => tx.outputSlots.some(s => includes(tags, s.viewTag)));
  client.getShieldedTransactionsByNullifiers = async ({ nullifiers, filters }) =>
    events(filters?.slot?.gt, tx => tx.nullifiers.some(n => includes(nullifiers, n)));
  client.getEncryptedUtxosByTags = async ({ tags, filters }) =>
    page(ledger.filter(tx => tx.proofless && tx.slot > (filters?.slot?.gt ?? 0n))
      .flatMap(tx => tx.outputSlots.filter(s => includes(tags, s.viewTag)).map(outputSlot => ({
        slot: tx.slot, signature: tx.txSignature, outputs: [{ slot: tx.slot, txSignature: tx.txSignature, outputSlot }],
      }))));
  let transact: TransactInstructionData | undefined;
  let merge: Awaited<ReturnType<typeof client.proveMerge>>['data'] | undefined;
  client.proveTransact = async inputs => {
    const prepared = prepareTransfer(inputs).finish([roots]);
    transact = prepared.withProof(proof);
    return transact;
  };
  client.proveMerge = async ({ prepared }) => {
    const completed = prepareProverMerge(prepared, tree).finish(roots);
    merge = completed.instructionData(proof);
    return { data: merge, outputHash: completed.outputHash };
  };

  function account() {
    const keypair = ShieldedKeypair.generate();
    const keys = LocalKeys.fromKeypair(keypair, { prove: blocked, proveMerge: blocked });
    const shielded = keys.address();
    return { keypair, keys, shielded, client, owner: shielded.solanaAddress(), wallet: newWalletState(shielded), sign: blocked };
  }
  const alice = account(), bob = account(), outsider = account();
  try {
    // Match the SDK's registry parser, including PDA and merge opt-in.
    const { shielded, owner } = bob;
    const ownerBytes = getAddressEncoder().encode(owner);
    const [record, bump] = await getProgramDerivedAddress({
      programAddress: USER_REGISTRY_PROGRAM_ID, seeds: ['zolana/registry/v0', ownerBytes],
    });
    let optedIn = false;
    client.getAccount = async address => address !== record ? undefined : {
      owner: USER_REGISTRY_PROGRAM_ID, lamports: 1n,
      data: Uint8Array.of(1, ...ownerBytes, bump, ...shielded.nullifierPublicKey, ...shielded.viewingPublicKey.toBytes(),
        optedIn ? MergeEncryptionScheme.PoseidonCtrV1 : MergeEncryptionScheme.Disabled),
    };

    // Refuse to create an event unless the full unsigned instruction matches.
    function wire(tx: Transaction, tag: number, payload: Uint8Array) {
      expect(Object.values(tx.signatures).every(s => s === null)).toBe(true);
      const ix = instructionsOf(tx).find(i => i.programAddress === SHIELDED_POOL_PROGRAM_ID && i.data?.[0] === tag);
      expect(Buffer.from(ix?.data ?? []).equals(Buffer.from([tag, ...payload]))).toBe(true);
      return ix!.accounts!.map(a => a.address);
    }
    function append(tx: Omit<IndexedShieldedTransaction, 'slot' | 'txSignature'>) {
      const slot = ++tip;
      const txSignature = bs58.encode(new Uint8Array(64).fill(Number(slot))) as Signature;
      const outputSlots = tx.outputSlots.map(s => ({ ...s, outputContext: { ...s.outputContext, leafIndex: leaf++ } }));
      ledger.push({ ...tx, slot, txSignature, outputSlots });
    }
    async function deposit(ctx: RingsContext, amount: bigint) {
      const tx = await depositTransaction(ctx, { asset, amount });
      const viewTag = ctx.shielded.confidentialViewTag();
      const recipientOwnerHash = ctx.shielded.ownerHash();
      wire(tx, InstructionTag.deposit, encodeDepositInstructionData({
        assets: [{ kind: 'sol' }], deposits: [{ assetIndex: 0, viewTag, recipientOwnerHash, amount }],
      }));
      const output = { owner: recipientOwnerHash, asset, amount, blinding: depositBlinding(tree, leaf) };
      const hash = ownerUtxoHash({ ...output, treeId });
      const payload = encodeOutputData(EncryptedScheme.proofless, encodeProofless(output));
      append({ proofless: true, messages: [], nullifiers: [],
        outputSlots: [{ outputContext: { tree, treeId, hash, leafIndex: leaf }, viewTag, payload }] });
    }
    function spend(tx: Transaction, withdrawal?: bigint) {
      if (!transact) throw new Error('Missing local transfer assembly');
      const accounts = wire(tx, InstructionTag.transact, encodeTransactInstructionData(transact));
      expect(transact.interfaceTransfers).toEqual(withdrawal ? [{ kind: 'solWithdrawal', amount: withdrawal }] : []);
      if (withdrawal) expect(accounts.includes(alice.owner)).toBe(true);
      append(syntheticTransaction(transact, accounts, tree, treeId));
      transact = undefined;
    }
    async function observe(ctx: RingsContext, amount: bigint, count: number) {
      await syncRings(ctx, tip);
      expect(privateReadIncomplete(ctx)).toBe(false);
      expect(privateBalance(ctx, asset)).toBe(amount);
      expect(privateNoteCount(ctx, asset)).toBe(count);
    }

    await deposit(alice, 70_000_000n);
    await deposit(bob, 5_000_000n);
    await observe(alice, 70_000_000n, 1);
    await observe(bob, 5_000_000n, 1);
    await expect(transferTransaction(alice, { asset, amount: 30_000_000n, recipient: outsider.owner }))
      .rejects.toMatchObject({ causeCodes: expect.arrayContaining(['WALLET_RECIPIENT_NOT_REGISTERED']) });
    spend(await transferTransaction(alice, { asset, amount: 30_000_000n, recipient: bob.owner }));
    await observe(alice, 40_000_000n, 1);
    await observe(bob, 35_000_000n, 2);

    await expect(mergeTransaction(bob, asset)).rejects.toMatchObject({ causeCode: 'WALLET_MERGE_ENCRYPTION_SCHEME_UNSUPPORTED' });
    expect(bob.wallet._activeReservations(BigInt(Date.now()))).toHaveLength(0);
    optedIn = true;
    const merged = await mergeTransaction(bob, asset);
    if (!merge) throw new Error('Missing local merge assembly');
    wire(merged, InstructionTag.mergeTransact, encodeMergeTransactInstructionData(merge));
    const { outputEncryption, outputUtxoHash: hash, nullifiers } = merge;
    const unspent = bob.wallet.utxos().filter(n => !n.spent);
    expect(unspent).toHaveLength(2);
    expect(unspent.every(n => includes(nullifiers, n.nullifier))).toBe(true);
    append({ proofless: false, messages: [], nullifiers, outputSlots: [{
      outputContext: { tree, treeId, hash, leafIndex: leaf }, viewTag: shielded.confidentialViewTag(),
      payload: encodeMergeOutputData(outputEncryption),
    }] });
    await observe(bob, 35_000_000n, 1);

    // Restore from the pre-withdrawal checkpoint and separately from scratch.
    let snapshot = '';
    const store = { save: async (sealed: string) => { snapshot = sealed; }, load: async () => snapshot };
    const cipher = walletSnapshotCipher(bob.keypair);
    await savePersistedWallet({ wallet: bob.wallet, store, cipher });
    await expect(loadPersistedWallet({ store, cipher: walletSnapshotCipher(outsider.keypair) })).rejects.toMatchObject({ code: 'WALLET_SNAPSHOT' });
    await expect(loadPersistedWallet({ store: { load: async () => snapshot.slice(0, -8) }, cipher })).rejects.toMatchObject({ code: 'WALLET_SNAPSHOT' });
    const amount = 27_000_000n;
    spend(await withdrawTransaction(bob, { asset, amount, recipient: alice.owner }), amount);
    await observe(bob, 8_000_000n, 1);
    const restored = await loadPersistedWallet({ store, cipher });
    if (!restored) throw new Error('Missing restored wallet');
    expect(restored.balance(asset).amount).toBe(35_000_000n);
    const complete = historyRowsOf(bob.wallet);
    expect(complete).toHaveLength(4);
    expect(complete.at(-1)).toMatchObject({ kind: 'publicWithdrawal', amount, direction: 'outbound' });
    await observe({ ...bob, wallet: restored }, 8_000_000n, 1);
    expect(historyRowsOf(restored)).toEqual(complete);

    // Reproduce the upstream 0.10-alpha discrepancy independently of the app.
    const reads = [vi.spyOn(client, 'getShieldedTransactionsByTags'),
      vi.spyOn(client, 'getEncryptedUtxosByTags'), vi.spyOn(client, 'getShieldedTransactionsByNullifiers')];
    const raw = { ...bob, wallet: newWalletState(shielded) };
    await syncWallet(raw);
    await syncWallet(raw);
    expect(privateBalance(raw, asset)).toBe(8_000_000n);
    expect(historyRowsOf(raw.wallet)).toEqual(complete.slice(0, -1));

    const requests = reads.map(read => read.mock.calls.length);
    reads.forEach(read => read.mockClear());
    // The application replays only the affected sender events locally.
    const fresh = { ...bob, wallet: newWalletState(shielded) };
    await observe(fresh, 8_000_000n, 1);
    expect(historyRowsOf(fresh.wallet)).toEqual(complete);
    await observe(fresh, 8_000_000n, 1);
    expect(historyRowsOf(fresh.wallet)).toEqual(complete);
    expect(reads.map(read => read.mock.calls.length)).toEqual(requests);
    reads.forEach(read => read.mockRestore());

    // A replay failure never alters the spendable notes or silently presents
    // partial history as complete. A later empty incremental read cannot fix it.
    const unavailable = { ...bob, wallet: newWalletState(shielded) };
    const clone = unavailable.wallet._clone.bind(unavailable.wallet);
    const copies = vi.spyOn(unavailable.wallet, '_clone').mockImplementationOnce(clone)
      .mockImplementationOnce(() => { throw new Error('test replay interruption'); });
    await syncRings(unavailable);
    copies.mockRestore();
    expect(privateReadIncomplete(unavailable)).toBe(true);
    expect(privateBalance(unavailable, asset)).toBe(8_000_000n);
    expect(historyRowsOf(unavailable.wallet)).toEqual(complete.slice(0, -1));
    await syncRings(unavailable);
    expect(privateReadIncomplete(unavailable)).toBe(true);

    // Duplicate reports of one spend must deduplicate by content. A different
    // spend-only event under the same signature is ambiguous even though its
    // input never came from a merge and it is not itself a replay candidate.
    const withdrawal = ledger.at(-1)!;
    additional = { ...withdrawal, outputSlots: withdrawal.outputSlots.map(o => ({ ...o, payload: o.payload.slice() })) };
    const repeated = { ...bob, wallet: newWalletState(shielded) };
    await observe(repeated, 8_000_000n, 1);
    expect(historyRowsOf(repeated.wallet)).toEqual(complete);
    additional = { slot: withdrawal.slot, txSignature: withdrawal.txSignature, eventIndex: 1,
      proofless: false, nullifiers: [root(91)], outputSlots: [], messages: [] };
    const ambiguous = { ...bob, wallet: newWalletState(shielded) };
    await syncRings(ambiguous, tip);
    expect(privateReadIncomplete(ambiguous)).toBe(true);
    expect(privateBalance(ambiguous, asset)).toBe(8_000_000n);
    expect(historyRowsOf(ambiguous.wallet)).toEqual(complete.slice(0, -1));
    additional = undefined;

    await observe(outsider, 0n, 0);
    expect(privateBalance(alice, asset) + privateBalance(bob, asset) + amount).toBe(75_000_000n);
    expect(ledger).toHaveLength(5);
    expect(blocked).not.toHaveBeenCalled();
  } finally {
    for (const who of [alice, bob, outsider]) { who.keys.destroy(); who.keypair.destroy(); }
  }
});
