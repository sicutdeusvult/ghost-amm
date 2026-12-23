import type { Wallet } from '@heliuslabs/spr';
import { type RingsContext, newWalletState, privateReadIncomplete, syncRings } from '../../shared/src/privacy.js';

export class PrivateRescanBusy extends Error {
  constructor() {
    super('A private transaction is pending or has reserved notes. Check its status and wait for it to settle before rescanning.');
  }
}

// A submission can remain unresolved after the page stops showing a spinner.
// Check again immediately before swapping wallets in case a spend started
// while the indexer was returning history.
function checkReplaceable(wallet: Wallet): void {
  if (wallet.pendingSubmissions().length || wallet._activeReservations(BigInt(Date.now())).length) {
    throw new PrivateRescanBusy();
  }
}

/**
 * One queue for the session's refreshes and full scans. A failed rescan leaves
 * the last readable wallet in place. A partial read must never overwrite the
 * last good encrypted checkpoint, even if a later incremental read is clean.
 */
export function privateSync(initial: RingsContext, save?: (wallet: Wallet) => Promise<void>) {
  let wallet = initial.wallet;
  const ctx: RingsContext = { ...initial, get wallet() { return wallet; } };
  let queued = Promise.resolve();
  let confirmedSlot = 0n;
  function read(full: boolean, requireSlot?: bigint): Promise<void> {
    const next = queued.then(async () => {
      let minimum = requireSlot ?? 0n;
      if (full) {
        checkReplaceable(wallet);
        // A fresh history must cover all known payments and confirmed sends.
        minimum = wallet.privateTransactions().reduce((slot, row) => row.id.slot > slot ? row.id.slot : slot, confirmedSlot);
      }
      const target = full ? newWalletState(ctx.shielded) : wallet;
      await syncRings({ wallet: target, keys: ctx.keys, client: ctx.client }, minimum || undefined);
      if (minimum > confirmedSlot) confirmedSlot = minimum;
      if (full) {
        checkReplaceable(wallet);
        wallet = target;
      }
      if (save && !privateReadIncomplete(ctx)) {
        // Storage is a cache. A quota error must not trigger a second sync
        // that discards the original report or hides a successful balance.
        try { await save(wallet); } catch { /* the previous snapshot stays usable */ }
      }
    });
    queued = next.catch(() => undefined);
    return next;
  }
  return { ctx, sync: (requireSlot?: bigint) => read(false, requireSlot), rescan: () => read(true) };
}
