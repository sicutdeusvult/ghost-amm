/**
 * The wallet and the ledger of a page, as the GHOST engine's flows take them.
 *
 * The flows know no browser (`shared/src/ghost-engine/flows.ts`). This file
 * hands them the wallet that is unlocked in this tab, whichever kind it is,
 * and the ledger as this site's own relay passes it on. A wallet's keys for
 * a deposit, and what reads its notes, are asked of the pool's SDK, which
 * holds them for the site's own wallet and for a wallet extension alike.
 */
import { initializePoseidon } from '@heliuslabs/spr/keypair';
import { PublicKey } from '@solana/web3.js';
import { getBase58Encoder } from '@solana/kit';
import { type EngineLedger, type EngineWallet, derivedDepositKeys } from '../../shared/src/ghost-engine/flows.js';
import { ledgerTransaction } from '../../shared/src/ghost-engine/notes.js';
import { base64ToBytes, wireBase64 } from '../../shared/src/tx.js';
import { connection, priorityMicroLamports } from './chain.js';
import type { Session } from './wallet.js';

/** The wallet of a session, for the engine's flows. */
export async function engineWallet(session: Session): Promise<EngineWallet> {
  // The pool's hash has to be there before an order or a creation is built.
  await initializePoseidon();
  const { ctx } = session;
  return {
    address: session.address,
    shielded: ctx.shielded,
    sign: (transaction) => ctx.sign(transaction),
    depositKeys: derivedDepositKeys(ctx.keys),
    priority: () => ctx.priority?.() ?? priorityMicroLamports(),
    // What reads this wallet's notes: it is asked to decrypt and to derive, and hands out no key.
    keys: ctx.keys,
  };
}

/** The ledger, through this site's relay, for the engine's flows. */
export function engineLedger(): EngineLedger {
  const node = connection();
  const raw = (transaction: Parameters<EngineLedger['send']>[0]): Uint8Array => base64ToBytes(wireBase64(transaction));
  const base58 = getBase58Encoder();
  /**
   * Asks the relay as a node is asked. A transaction of the engine is of a version the wallet library of this
   * site does not read, and what the pool's event needs is how deep each instruction ran: so the node's own
   * answer is read here, by the code the tests run too.
   */
  const ask = async (method: string, params: readonly unknown[]): Promise<unknown> => {
    const asked = await fetch(node.rpcEndpoint, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ jsonrpc: '2.0', id: 1, method, params }) });
    if (!asked.ok) throw new Error(`The ledger did not answer (${asked.status}).`);
    const answer = (await asked.json()) as { result?: unknown; error?: { message?: string } };
    if (answer.error) throw new Error(answer.error.message ?? 'The ledger refused the question.');
    return answer.result;
  };
  return {
    async lifetime() {
      const latest = await node.getLatestBlockhash('confirmed');
      return { blockhash: latest.blockhash as never, lastValidBlockHeight: BigInt(latest.lastValidBlockHeight) };
    },
    // The first send runs the node's own simulation: a transaction that would fail is refused here and never sent.
    send: (transaction) => node.sendRawTransaction(raw(transaction), { preflightCommitment: 'confirmed', maxRetries: 0 }),
    async resend(transaction) {
      await node.sendRawTransaction(raw(transaction), { skipPreflight: true, maxRetries: 0 });
    },
    async outcome(signature) {
      const seen = (await node.getSignatureStatuses([signature], { searchTransactionHistory: true })).value[0];
      if (!seen || (seen.confirmationStatus !== 'confirmed' && seen.confirmationStatus !== 'finalized')) return null;
      return { slot: BigInt(seen.slot), error: seen.err === null ? null : JSON.stringify(seen.err) };
    },
    blockHeight: async () => BigInt(await node.getBlockHeight('confirmed')),
    slot: async () => BigInt(await node.getSlot('confirmed')),
    async account(address) {
      const info = await node.getAccountInfo(new PublicKey(address), 'confirmed');
      return info ? new Uint8Array(info.data) : null;
    },
    balance: async (address) => BigInt(await node.getBalance(new PublicKey(address), 'confirmed')),
    rent: async (bytes) => BigInt(await node.getMinimumBalanceForRentExemption(bytes, 'confirmed')),
    async history(address, limit, before) {
      const listed = await ask('getSignaturesForAddress', [address, { limit, commitment: 'confirmed', ...(before === undefined ? {} : { before }) }]);
      if (!Array.isArray(listed)) throw new Error('The ledger did not list the transactions of that address.');
      return listed.map((entry: { signature?: unknown; slot?: unknown; err?: unknown }) => {
        if (typeof entry.signature !== 'string' || typeof entry.slot !== 'number') throw new Error('The ledger did not list the transactions of that address.');
        return { signature: entry.signature, slot: BigInt(entry.slot), failed: entry.err !== null && entry.err !== undefined };
      });
    },
    async transaction(signature) {
      const answer = await ask('getTransaction', [signature, { encoding: 'json', commitment: 'confirmed', maxSupportedTransactionVersion: 1 }]);
      return answer === null || answer === undefined ? null : ledgerTransaction(answer, signature, (text) => new Uint8Array(base58.encode(text)));
    },
  };
}
