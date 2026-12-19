import { getAddressDecoder } from '@solana/kit';
import { afterEach, describe, expect, it, vi } from 'vitest';

const address = (byte: number) => getAddressDecoder().decode(new Uint8Array(32).fill(byte));
const alice = { address: address(1) }, bob = { address: address(2) };
const mint = address(3);
const tick = () => new Promise(resolve => setImmediate(resolve));
function pending<T>() {
  let resolve!: (value: T) => void, reject!: (reason: Error) => void;
  const promise = new Promise<T>((yes, no) => { resolve = yes; reject = no; });
  return { promise, resolve, reject };
}

class Field extends EventTarget {
  value = '';
  hidden = true;
  textContent = '';
  style = {};
  children: Field[] = [];
  replaceChildren(...items: Field[]) { this.children = items; }
}

// The real page, session bus and per-wallet storage codec run with synthetic ledger results.
async function openPage(first = Promise.resolve(alice)) {
  vi.resetModules();
  const fields = new Map<string, Field>();
  function field(id: string) {
    if (!fields.has(id)) fields.set(id, new Field());
    return fields.get(id)!;
  }
  async function submit(id: string) {
    field(id).dispatchEvent(new Event('submit', { cancelable: true }));
    await tick();
  }
  const store = new Map<string, string>();
  const storage = { getItem: vi.fn((key: string) => store.get(key) ?? null), setItem: (key: string, value: string) => store.set(key, value) };
  const getSession = vi.fn(async () => alice).mockReturnValueOnce(first);
  const confirm = vi.fn(() => true);
  const config = vi.fn(async () => ({ program: address(4), service: { viewingPublicKey: { toBytes: () => new Uint8Array(32) } } }));
  const paid = vi.fn().mockResolvedValue({
    tokens: 9_000_000n, lamports: 10n, transactions: 1, tried: 1, more: false,
    notes: [{ asset: mint, amount: 9_000_000n, slot: 555n }],
  });
  const result = { fates: [{ state: 'filled', slot: 555n }], more: false };
  const whatBecame = vi.fn().mockResolvedValue(result);
  const buy = vi.fn();
  vi.stubGlobal('fetch', vi.fn().mockRejectedValue(new Error('offline')));
  vi.stubGlobal('window', { confirm });
  vi.stubGlobal('document', { createElement: () => new Field() });
  vi.stubGlobal('location', { search: '' });
  vi.stubGlobal('localStorage', storage);
  vi.doMock('../web/src/ui.js', () => ({
    byId: field, initShell: vi.fn(), setText: (id: string, text: string) => { field(id).textContent = text; },
  }));
  vi.doMock('../web/src/ghost-engine-stage.js', () => ({ watchStage: () => ({ open: () => false }) }));
  vi.doMock('../web/src/shell.js', () => ({ mountRuntime: vi.fn() }));
  vi.doMock('../web/src/usd.js', () => ({ askUsdSoon: () => null, usdOfLamports: () => null, usdOfSolText: () => null }));
  vi.doMock('../web/src/wallet.js', () => ({ getSession }));
  vi.doMock('../web/src/ghost-engine-wallet.js', () => ({
    engineWallet: (session: unknown) => session, engineLedger: () => ({ slot: async () => 1_000n }),
  }));
  vi.doMock('../shared/src/ghost-engine/flows.js', async original => ({
    ...await original<typeof import('../shared/src/ghost-engine/flows.js')>(), buy, paid, whatBecame,
  }));
  vi.doMock('../shared/src/ghost-engine/order.js', async original => ({
    ...await original<typeof import('../shared/src/ghost-engine/order.js')>(), marketAddress: async () => address(5),
  }));
  vi.doMock('../web/src/ghost-engine.js', async original => ({
    ...await original<typeof import('../web/src/ghost-engine.js')>(),
    keptTerms: () => ({}), site: { config, readConfig: config },
    showMarket: async () => ({ shown: true, phase: 'curve', slot: 999n, valuation: 30_000_000_000n, progress: 0.1 }),
    estimate: async () => ({ quoted: true, out: 1_000_000n, price: 1_000_000_000_000_000n, fee: 10_000_000n, change: 0n, graduates: false }),
  }));
  const { keepOrder, keptOrders } = await import('../web/src/ghost-engine.js');
  const { tellPage } = await import('../web/src/session-bus.js');
  // Same synthetic signature so a prior session's cached fate would be visible.
  for (const [i, owner] of [alice, bob].entries()) {
    keepOrder(storage, owner.address, {
      mint, signature: 'fixture', orderHash: 'ab', lamports: String((i + 1) * 1e9),
      limit: '1000', lastSlot: '200', nonce: '1', blinding: 'ab', madeAt: 0,
    });
  }
  storage.getItem.mockClear();
  await import('../web/src/pages/ghost-engine.js');
  field('engine-mint').value = mint;
  field('engine-side').value = 'buy';
  field('engine-amount').value = '1';
  field('engine-good-for').value = '750';
  field('engine-tolerance').value = '300';
  await submit('engine-form');
  const orders = () => field('engine-orders').children.map(item => item.textContent).join(' ');
  return { orders, field, submit, getSession, tellPage, storage, keptOrders, buy, confirm, config, paid, whatBecame, result };
}

afterEach(() => {
  expect(fetch).not.toHaveBeenCalled();
  vi.unstubAllGlobals();
});

describe('order visibility follows the active wallet', () => {
  it('clears orders, fates, notes and balances synchronously while a switch is pending', async () => {
    const { field, submit, orders, getSession, tellPage } = await openPage();
    await submit('engine-paid-form');
    expect(orders()).toContain('1 SOL for');
    expect(orders()).toContain('filled in slot 555');
    expect(field('engine-paid-notes').children).toHaveLength(1);
    expect(field('engine-paid-tokens').textContent).toBe('9 tokens');
    const next = pending<typeof bob>();
    getSession.mockReturnValueOnce(next.promise);
    const switching = tellPage('switch');
    expect(orders()).toBe('');
    expect(field('engine-orders-state').textContent).toBe('');
    expect(field('engine-paid-notes').children).toHaveLength(0);
    expect(field('engine-paid-facts').hidden).toBe(true);
    expect(field('engine-paid-tokens').textContent).toBe('—');
    next.resolve(bob);
    await switching;
    expect(orders()).toContain('2 SOL for');
    expect(orders()).not.toContain('filled');
  });

  it('ignores a late initial session and disconnects without reading another wallet', async () => {
    const initial = pending<typeof alice>();
    const { field, orders, getSession, tellPage, storage } = await openPage(initial.promise);
    getSession.mockResolvedValueOnce(bob);
    await tellPage('switch');
    initial.resolve(alice);
    await tick();
    expect(orders()).toContain('2 SOL for');
    expect(storage.getItem).toHaveBeenCalledOnce();
    const next = pending<typeof alice>();
    getSession.mockReturnValueOnce(next.promise);
    const switching = tellPage('switch');
    await tellPage('lock');
    next.resolve(alice);
    await switching;
    expect(orders()).toBe('');
    expect(field('engine-orders-state').textContent).toBe('No wallet is unlocked.');
    expect(storage.getItem).toHaveBeenCalledOnce();
  });

  it('discards late settlement details and errors from a prior wallet', async () => {
    const { field, submit, orders, getSession, tellPage, whatBecame, result, paid } = await openPage();
    const read = pending<typeof result>();
    whatBecame.mockReturnValueOnce(read.promise);
    await submit('engine-paid-form');
    expect(whatBecame).toHaveBeenCalledOnce();
    getSession.mockResolvedValue(bob);
    await tellPage('switch');
    read.resolve(result);
    await tick();
    expect(orders()).toContain('2 SOL for');
    expect(orders()).not.toContain('filled');
    expect(field('engine-paid-facts').hidden).toBe(true);
    const failure = pending<never>();
    paid.mockReturnValueOnce(failure.promise);
    await submit('engine-paid-form');
    expect(paid).toHaveBeenCalledTimes(2);
    await tellPage('lock');
    failure.reject(new Error('stale ledger message'));
    await tick();
    expect(field('engine-paid-state').textContent).toBe('For the market shown above.');
    expect(orders()).toBe('');
  });

  it('supersedes a pending session lookup inside the final order refresh after settlement', async () => {
    const { field, submit, getSession, tellPage, storage, orders, whatBecame } = await openPage();
    const reading = pending<typeof alice>();
    getSession.mockResolvedValueOnce(alice).mockReturnValueOnce(reading.promise);
    await submit('engine-paid-form');
    expect(whatBecame).toHaveBeenCalledOnce();
    expect(getSession).toHaveBeenCalledTimes(3);
    getSession.mockResolvedValue(bob);
    await tellPage('switch');
    storage.getItem.mockClear();
    reading.resolve(alice);
    await tick();
    expect(storage.getItem).not.toHaveBeenCalled();
    expect(orders()).toContain('2 SOL for');
    expect(orders()).not.toContain('filled');
    expect(field('engine-paid-facts').hidden).toBe(true);
    expect(field('engine-paid-notes').children).toHaveLength(0);
  });

  it('discards an approval awaiting configuration if the wallet changes', async () => {
    const { field, submit, getSession, tellPage, config, confirm, buy } = await openPage();
    await submit('engine-quote-form');
    const delayed = pending<Awaited<ReturnType<typeof config>>>();
    config.mockReturnValueOnce(delayed.promise);
    await submit('engine-order-form');
    getSession.mockResolvedValue(bob);
    await tellPage('switch');
    delayed.resolve(await config());
    await tick();
    expect(confirm).not.toHaveBeenCalled();
    expect(buy).not.toHaveBeenCalled();
    expect(field('engine-order-form').hidden).toBe(true);
    expect(field('engine-order-state').textContent).toBe('');
  });

  it('retains a late receipt for recovery by the original owner without painting it for the next wallet', async () => {
    const { field, submit, orders, getSession, tellPage, keptOrders, storage, buy } = await openPage();
    const receipt = pending<unknown>();
    buy.mockReturnValueOnce(receipt.promise);
    await submit('engine-quote-form');
    await submit('engine-order-form');
    expect(buy).toHaveBeenCalledOnce();
    getSession.mockResolvedValue(bob);
    await tellPage('switch');
    receipt.resolve({
      signature: 'late', orderHash: new Uint8Array([1]), blinding: new Uint8Array([2]),
      lamports: 1_000_000_000n, terms: { limit: 10n, lastSlot: 1750n, nonce: 1n },
    });
    await tick();
    expect(keptOrders(storage, alice.address)[0]?.signature).toBe('late');
    expect(keptOrders(storage, bob.address)).toHaveLength(1);
    expect(orders()).toContain('2 SOL for');
    expect(field('engine-order-state').textContent).toBe('');
  });
});
