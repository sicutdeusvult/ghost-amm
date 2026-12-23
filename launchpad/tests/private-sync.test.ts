import { ShieldedKeypair, type SyncReport, syncWallet } from '@heliuslabs/spr';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { newWalletState, privateReadIncomplete } from '../shared/src/privacy.js';
import { PrivateRescanBusy, privateSync } from '../web/src/private-sync.js';
import { setup } from './helpers.js';

vi.mock('@heliuslabs/spr', async (original) => ({ ...await original<typeof import('@heliuslabs/spr')>(), syncWallet: vi.fn() }));

const clean: SyncReport = {
  storedUtxos: 0, unparsedTransactions: 0, undecryptableCandidates: 0,
  unknownAssetFields: [], unknownAssetIds: [],
};

beforeEach(async () => {
  await setup();
  vi.mocked(syncWallet).mockReset().mockResolvedValue(clean);
});

function session(save?: () => Promise<void>) {
  const shielded = ShieldedKeypair.generate().shieldedAddress();
  return privateSync({ wallet: newWalletState(shielded), shielded } as never, save);
}

describe('private sync completeness', () => {
  it.each([
    { unknownAssetIds: [9n] },
    { unknownAssetFields: [new Uint8Array(32) as never] },
    { unparsedTransactions: 1 },
  ])('retains the warning through an incremental read until a full scan succeeds (%o)', async (problem) => {
    const save = vi.fn(async () => undefined);
    const current = session(save);
    vi.mocked(syncWallet).mockResolvedValueOnce({ ...clean, ...problem });
    await current.sync(123n);
    expect(syncWallet).toHaveBeenCalledWith(expect.objectContaining({ config: { requireSlot: 123n } }));
    expect(privateReadIncomplete(current.ctx)).toBe(true);
    expect(privateReadIncomplete(session().ctx)).toBe(false);
    await current.sync();
    expect(privateReadIncomplete(current.ctx)).toBe(true);
    expect(save).not.toHaveBeenCalled();
    await current.rescan();
    expect(privateReadIncomplete(current.ctx)).toBe(false);
    expect(save).toHaveBeenCalledTimes(1);
  });

  it('does not assume that ciphertexts unreadable with these keys belong to this wallet', async () => {
    const current = session();
    vi.mocked(syncWallet).mockResolvedValueOnce({ ...clean, undecryptableCandidates: 3 });
    await current.sync();
    expect(privateReadIncomplete(current.ctx)).toBe(false);
    expect(current.ctx.wallet.balances()).toEqual([]);
  });

  it('does not retry the indexer when browser storage fails after a valid read', async () => {
    const current = session(async () => { throw new Error('quota exceeded'); });
    await expect(current.sync()).resolves.toBeUndefined();
    expect(syncWallet).toHaveBeenCalledTimes(1);
  });

  it.each(['before', 'during'])('retains a pending submission added %s a full rescan', async (when) => {
    const save = vi.fn(async () => undefined);
    const current = session(save);
    const original = current.ctx.wallet;
    const pending = () => original._setPendingSubmission({
      id: 'unresolved', intentHash: new Uint8Array(32), utxoHashes: [], attempts: 1,
      signature: '1'.repeat(64), lastValidBlockHeight: 123n,
    } as never);
    if (when === 'before') pending();
    else vi.mocked(syncWallet).mockImplementationOnce(async () => { pending(); return clean; });
    await expect(current.rescan()).rejects.toBeInstanceOf(PrivateRescanBusy);
    expect(syncWallet).toHaveBeenCalledTimes(when === 'before' ? 0 : 1);
    expect(current.ctx.wallet).toBe(original);
    expect(original.pendingSubmissions().map((entry) => entry.id)).toEqual(['unresolved']);
    expect(save).not.toHaveBeenCalled();
    original._removePendingSubmission('unresolved');
    await current.rescan();
    expect(save).toHaveBeenCalledTimes(1);
  });

  it.each(['before', 'during'])('preserves active reservations made %s a full rescan', async (when) => {
    const save = vi.fn(async () => undefined);
    const current = session(save);
    const original = current.ctx.wallet;
    const active = vi.spyOn(original, '_activeReservations');
    const reserve = () => active.mockReturnValue([{ id: 'locked', utxoHashes: [], expiresAtMs: null }]);
    if (when === 'before') reserve();
    else vi.mocked(syncWallet).mockImplementationOnce(async () => { reserve(); return clean; });
    await expect(current.rescan()).rejects.toBeInstanceOf(PrivateRescanBusy);
    expect(active).toHaveBeenCalledWith(expect.any(BigInt));
    expect(syncWallet).toHaveBeenCalledTimes(when === 'before' ? 0 : 1);
    expect(current.ctx.wallet).toBe(original);
    expect(save).not.toHaveBeenCalled();
    active.mockRestore();
    await current.rescan();
    expect(save).toHaveBeenCalledTimes(1);
  });

  it('requires a full scan to reach the newest recorded or requested slot', async () => {
    const current = session();
    await current.sync(123n);
    await current.rescan();
    expect(vi.mocked(syncWallet).mock.calls[1]?.[0].config?.requireSlot).toBe(123n);
    vi.spyOn(current.ctx.wallet, 'privateTransactions').mockReturnValue([{ id: { slot: 144n } }] as never);
    await current.rescan();
    expect(vi.mocked(syncWallet).mock.calls[2]?.[0].config?.requireSlot).toBe(144n);
  });

  it('queues an overlapping refresh behind the rescan and uses the new wallet for both', async () => {
    const current = session();
    const before = current.ctx.wallet;
    await Promise.all([current.rescan(), current.sync(123n)]);
    const [full, next] = vi.mocked(syncWallet).mock.calls;
    expect(full?.[0].wallet).not.toBe(before);
    expect(next?.[0].wallet).toBe(full?.[0].wallet);
    expect(next?.[0].wallet).toBe(current.ctx.wallet);
  });
});
