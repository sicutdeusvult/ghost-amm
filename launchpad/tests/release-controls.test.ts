import { createHash } from 'node:crypto';
import type { AddressInfo } from 'node:net';
import { getAddressDecoder } from '@solana/kit';
import express from 'express';
import { afterEach, describe, expect, it, vi } from 'vitest';
// Exercise the installed SDK codec and transport, including its JSON-RPC envelope.
import { SprApi } from '../node_modules/@heliuslabs/spr/dist/api/index.js';
import { readEnv } from '../server/src/env.js';
import { CLIENT_IP_HEADER_SETTING, RateLimiter } from '../server/src/http.js';
import { proxyRouter } from '../server/src/proxy.js';
import { RpcBudget } from '../server/src/rpc-budget.js';
import { site } from '../web/src/ghost-engine.js';

const address = (byte: number) => getAddressDecoder().decode(new Uint8Array(32).fill(byte));
const env = readEnv({ SOLANA_RPC_URL: 'http://127.0.0.1:8000/', SPR_URL: 'http://127.0.0.1:8000/v1/spr' });

afterEach(() => {
  vi.restoreAllMocks();
  vi.unstubAllGlobals();
});

// Only requests to this ephemeral server use a real socket. Provider calls always end at the mock.
async function withRelay(provider: typeof fetch, run: (api: string) => Promise<void>) {
  const local = globalThis.fetch;
  const server = express().set(CLIENT_IP_HEADER_SETTING, 'x-fixture-ip')
    .use('/api', proxyRouter(env, new RateLimiter())).listen(0, '127.0.0.1');
  await new Promise(resolve => server.once('listening', resolve));
  try {
    const origin = 'http://127.0.0.1:' + (server.address() as AddressInfo).port;
    vi.spyOn(globalThis, 'fetch').mockImplementation((input, init) =>
      new URL(input instanceof Request ? input.url : String(input)).origin === origin
        ? local(input, init) : provider(input, init));
    await run(origin + '/api');
  } finally {
    server.closeAllConnections();
    await new Promise(resolve => server.close(resolve));
  }
}

describe('offline release controls', () => {
  it('charges a mixed history batch by work and preserves both balances after each refusal', () => {
    vi.spyOn(Date, 'now').mockReturnValue(86_400_000);
    const quota = new RpcBudget({ clientMinute: 5, providerMinute: 7 });
    const status = { method: 'getSignatureStatuses', params: [Array(9).fill('s'.repeat(88)), { searchTransactionHistory: true }] };
    const slot = { method: 'getSlot', params: [] };
    const fee = { method: 'getFeeForMessage', params: ['AQ=='] };
    // Two groups of signatures, one history surcharge and one slot.
    expect(quota.take('a', [status, slot])).toBe('ok');
    expect(quota.take('a', [fee])).toBe('client');
    expect(quota.take('b', [fee])).toBe('ok');
    expect(quota.take('b', [slot, slot])).toBe('provider');
    expect(quota.take('a', [slot])).toBe('ok');
    expect(quota.take('b', [slot])).toBe('provider');
  });

  it('round-trips the maximum SDK owner lookup through the indexer route in order', async () => {
    const owners = Array.from({ length: 100 }, (_, i) => address(i + 1));
    const records = owners.map(() => null);
    const provider = vi.fn(async (_input: unknown, init?: RequestInit) => {
      const { id } = JSON.parse(String(init?.body));
      return Response.json({ jsonrpc: '2.0', id, result: { context: { slot: 101, blockTime: 123 }, records } });
    });
    await withRelay(provider, async api => {
      const client = new SprApi({ url: api + '/helius/v1/spr', fetch: globalThis.fetch });
      const result = await client.getUserRecords({ owners });
      expect(result).toEqual({ context: { slot: 101n, blockTime: 123n }, records });
      expect(provider).toHaveBeenCalledOnce();
      const [to, sent] = provider.mock.calls[0]!;
      expect(new URL(String(to)).pathname).toBe('/v1/spr/getUserRecords');
      expect(JSON.parse(String(sent?.body))).toMatchObject({ method: 'getUserRecords', params: { owners } });
    });
  });

  it('holds proof capacity through upstream waits, isolates clients and preserves a refused ticket for one retry', async () => {
    const route = '/prove/transfer_ring_1_2';
    const body = new Uint8Array(64).fill(7);
    const digest = createHash('sha256').update(body).digest('hex');
    let release!: () => void;
    const pending = new Promise<void>(resolve => { release = resolve; });
    const provider = vi.fn(async () => new Response(body, { headers: { 'spr-tee': 'v1', 'content-type': 'application/octet-stream' } }));
    const hold = async () => { await pending; return new Response(body, { headers: { 'spr-tee': 'v1', 'content-type': 'application/octet-stream' } }); };
    provider.mockImplementationOnce(hold).mockImplementationOnce(hold);
    await withRelay(provider, async api => {
      async function permit(ip: string) {
        const response = await fetch(api + '/proof-ticket', {
          method: 'POST', headers: { 'content-type': 'application/json', 'x-fixture-ip': ip },
          body: JSON.stringify({ route, digest }),
        });
        expect(response.status).toBe(200);
        const { ticket } = await response.json() as { ticket: string };
        return () => fetch(api + '/helius/v1/spr' + route, {
          method: 'POST', body,
          headers: {
            'content-type': 'application/octet-stream', 'x-fixture-ip': ip, 'x-proof-ticket': ticket,
            'spr-tee': 'v1', 'spr-tee-enc': 'a1'.repeat(32), 'x-sync': 'true',
          },
        });
      }
      const a = '192.0.2.1', b = '192.0.2.2';
      const [first, second, retry, other] = await Promise.all([permit(a), permit(a), permit(a), permit(b)]);
      const held = [first(), second()];
      try {
        await vi.waitFor(() => expect(provider).toHaveBeenCalledTimes(2));
        const refused = await retry();
        expect(refused.status).toBe(429);
        expect(await refused.json()).toMatchObject({ error: { code: 'SPR_BUSY' } });
        expect((await other()).status).toBe(200);
        expect(provider).toHaveBeenCalledTimes(3);
      } finally {
        release();
        await Promise.allSettled(held);
      }
      expect((await Promise.all(held)).map(r => r.status)).toEqual([200, 200]);
      expect((await retry()).status).toBe(200);
      expect((await retry()).status).toBe(403);
      expect(provider).toHaveBeenCalledTimes(4);
    });
  });

  it('shows exact graduation terms and signs nothing on cancellation or a changed fee', async () => {
    // Import the real page event handlers with only the browser shell, wallet and I/O replaced.
    class Field extends EventTarget {
      value = '';
      hidden = true;
      textContent = '';
      style = {};
      replaceChildren() {}
    }
    const fields = new Map<string, Field>();
    function field(id: string) {
      if (!fields.has(id)) fields.set(id, new Field());
      return fields.get(id)!;
    }
    async function submit(id: string) {
      field(id).dispatchEvent(new Event('submit', { cancelable: true }));
      await new Promise(resolve => setImmediate(resolve));
    }
    const wallet = { address: address(11), sign: vi.fn() };
    const ledger = { slot: async () => 1_000n, balance: vi.fn(), send: vi.fn() };
    const confirm = vi.fn().mockReturnValueOnce(false).mockReturnValueOnce(true);
    vi.stubGlobal('window', { confirm });
    vi.stubGlobal('location', { search: '' });
    vi.stubGlobal('localStorage', { getItem: () => null });
    vi.stubGlobal('fetch', vi.fn().mockRejectedValue(new Error('offline')));
    vi.doMock('../web/src/ui.js', () => ({
      byId: field, initShell: vi.fn(), setText: (id: string, text: string) => { field(id).textContent = text; },
    }));
    vi.doMock('../web/src/ghost-engine-stage.js', () => ({ watchStage: () => ({ open: () => false }) }));
    vi.doMock('../web/src/session-bus.js', () => ({ watchWallet: vi.fn() }));
    vi.doMock('../web/src/shell.js', () => ({ mountRuntime: vi.fn() }));
    vi.doMock('../web/src/usd.js', () => ({ askUsdSoon: () => null, usdOfLamports: () => null, usdOfSolText: () => null }));
    vi.doMock('../web/src/wallet.js', () => ({ getSession: async () => wallet }));
    vi.doMock('../web/src/ghost-engine-wallet.js', () => ({ engineWallet: () => wallet, engineLedger: () => ledger }));
    vi.spyOn(site, 'market').mockResolvedValue({ shown: true, phase: 'curve', slot: 999n, valuation: 30_000_000_000n, progress: 0.1 });
    vi.spyOn(site, 'config').mockResolvedValue({} as Awaited<ReturnType<typeof site.config>>);
    const estimate = { quoted: true, out: 7_000_000n, price: 128_571_428_571_429n, fee: 10_000_000n, change: 100_000_000n, graduates: true } as const;
    const quote = vi.spyOn(site, 'quote').mockResolvedValueOnce(estimate).mockResolvedValueOnce({ ...estimate, fee: estimate.fee + 1n });
    await import('../web/src/pages/ghost-engine.js');
    field('engine-mint').value = address(12);
    field('engine-side').value = 'buy';
    field('engine-amount').value = '1';
    field('engine-good-for').value = '750';
    field('engine-tolerance').value = '300';
    await submit('engine-form');
    await submit('engine-quote-form');
    expect(field('engine-order-form').hidden).toBe(false);
    await submit('engine-order-form');
    expect(confirm).toHaveBeenCalledWith([
      'Review public buy order', 'Wallet ' + wallet.address, 'Mint ' + address(12), 'Deposit 1 SOL',
      'Estimated output 7 tokens', 'Estimated market fee 0.01 SOL', 'Estimated change 0.1 SOL',
      'Maximum price 0.132428571428572 SOL per token', 'Tolerance 3%', 'Valid through slot 1750',
      'A changed quote requires a new review. Continue to signing?',
    ].join('\n'));
    expect(field('engine-order-state').textContent).toBe('Cancelled. Nothing was signed.');
    expect(quote).toHaveBeenCalledOnce();
    await submit('engine-order-form');
    expect(quote).toHaveBeenCalledTimes(2);
    expect(field('engine-order-state').textContent).toBe('The quote changed. Review a new estimate before signing.');
    expect(field('engine-order-form').hidden).toBe(true);
    await submit('engine-order-form');
    expect(confirm).toHaveBeenCalledTimes(2);
    expect(ledger.balance).not.toHaveBeenCalled();
    expect(wallet.sign).not.toHaveBeenCalled();
    expect(ledger.send).not.toHaveBeenCalled();
    expect(fetch).not.toHaveBeenCalled();
  });
});
