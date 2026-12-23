/**
 * SPR 0.10-alpha reconstructs sender history before merge outputs. When both
 * arrive in one scan, a later spend of a merged note can be absent or netted
 * against too few inputs. Its checkpoint then excludes it from later scans.
 *
 * Retain references only for this sync. All paging, freshness, key selection
 * and checkpoint management stay in syncWallet. No second indexer request.
 */
import type { ShieldedKeys, Wallet } from '@heliuslabs/spr';
import { bytesKey, equalBytes } from '@heliuslabs/spr/internal';
import { decryptTransactions, type IndexedShieldedTransaction } from '@heliuslabs/spr/transaction';
import type { SyncClient } from '@heliuslabs/spr/wallet';

type Page = Awaited<ReturnType<SyncClient['getShieldedTransactionsByTags']>>;

// Tags and nullifiers may return separate copies of the same event. A
// signature by itself is insufficient, including when eventIndex is absent.
function sameSpend(a: IndexedShieldedTransaction, b: IndexedShieldedTransaction): boolean {
  if (a === b) return true;
  const same = (x?: Uint8Array, y?: Uint8Array) => x === y || (!!x && !!y && equalBytes(x, y));
  return a.slot === b.slot && a.eventIndex === b.eventIndex && a.txSignature === b.txSignature &&
    a.ringConfig === b.ringConfig && a.ringProgramId === b.ringProgramId &&
    same(a.txViewingPublicKey?.toBytes(), b.txViewingPublicKey?.toBytes()) && same(a.salt, b.salt) &&
    a.nullifiers.length === b.nullifiers.length && a.nullifiers.every((n, i) => same(n, b.nullifiers[i])) &&
    a.outputSlots.length === b.outputSlots.length && a.outputSlots.every((o, i) => {
      const other = b.outputSlots[i]!;
      const x = o.outputContext, y = other.outputContext;
      return x.tree === y.tree && x.treeId === y.treeId && x.leafIndex === y.leafIndex && same(x.hash, y.hash) &&
        same(o.viewTag, other.viewTag) && same(o.payload, other.payload);
    }) && a.messages.length === b.messages.length && a.messages.every((m, i) =>
      same(m.viewTag, b.messages[i]!.viewTag) && same(m.data, b.messages[i]!.data));
}

export function mergeHistory(client: SyncClient) {
  const events: IndexedShieldedTransaction[] = [];
  const merged = new Set<string>();
  function capture(page: Page) {
    for (const { events: batch } of page.data) for (const tx of batch) {
      if (tx.proofless) continue;
      if (!tx.txViewingPublicKey && !tx.salt) {
        for (const output of tx.outputSlots) merged.add(bytesKey(output.outputContext.hash));
      }
      if (tx.nullifiers.length) events.push(tx);
    }
    return page;
  }
  const reader: SyncClient = {
    get indexerConfig() { return client.indexerConfig; },
    get solanaRpc() { return client.solanaRpc; },
    get commitment() { return client.commitment; },
    getEncryptedUtxosByTags: (...args) => client.getEncryptedUtxosByTags(...args),
    getShieldedTransactionsByTags: async (...args) => capture(await client.getShieldedTransactionsByTags(...args)),
    getShieldedTransactionsByNullifiers: async (...args) => capture(await client.getShieldedTransactionsByNullifiers(...args)),
  };

  async function reconcile(wallet: Wallet, keys: ShieldedKeys): Promise<boolean> {
    if (!merged.size) return true;
    return wallet._withSyncLock(async () => {
      const spent = new Set(wallet.utxos()
        .filter(n => n.spent && merged.has(bytesKey(n.outputContext.hash)))
        .map(n => bytesKey(n.nullifier)));
      if (!spent.size) return true;

      const spends = new Map<string, string>();
      const affected = new Map<string, IndexedShieldedTransaction>();
      for (const tx of events) {
        for (const id of tx.nullifiers.map(bytesKey)) {
          if (!spent.has(id)) continue;
          const previous = spends.get(id);
          if (previous && previous !== tx.txSignature) return false;
          spends.set(id, tx.txSignature);
          affected.set(tx.txSignature, tx);
        }
      }
      if (spends.size !== spent.size) return false;
      // The SDK indexes sender aggregates by signature and asset ordinal.
      // Check ALL spends under each affected signature, including events
      // that do not consume a merged note and would never be replayed.
      for (const tx of events) {
        const candidate = affected.get(tx.txSignature);
        if (candidate && !sameSpend(candidate, tx)) return false;
      }
      // The SDK already handles merges and spend-only withdrawals after
      // resolving merged notes. Only a confidential sender needs replay.
      const transactions = [...affected.values()].filter(tx => tx.txViewingPublicKey);
      if (!transactions.length) return true;

      // The SDK alone decrypts, authenticates the sender and computes net
      // amounts. Never let a replay add a spendable note or alter checkpoints.
      const revision = wallet._revision;
      const staged = wallet._clone();
      const report = await decryptTransactions({ wallet: staged, keys, transactions });
      if (wallet._revision !== revision || report.storedUtxos || report.unparsedTransactions ||
          report.unknownAssetFields.length || report.unknownAssetIds.length) return false;
      const rows = staged.privateTransactions();
      const senders = new Set(rows.filter(r => r.direction !== 'inbound' && r.kind !== 'merge')
        .map(r => r.id.slot + '/' + r.id.signature));
      if (!transactions.every(tx => senders.has(tx.slot + '/' + tx.txSignature))) return false;
      wallet._replace({ ...wallet._state(), transactions: rows });
      return true;
    }).catch(() => false);
  }
  return { reader, reconcile };
}
