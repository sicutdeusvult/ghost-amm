import type { AddressInfo } from 'node:net';
import express from 'express';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { readEnv } from '../server/src/env.js';
import { RateLimiter } from '../server/src/http.js';
import { proxyRouter } from '../server/src/proxy.js';
import { RpcBudget } from '../server/src/rpc-budget.js';

const slot = { method: 'getSlot', params: [] };
const mint = '1'.repeat(32);
const day = 86_400_000;
const method = (method: string, ...params: unknown[]) => ({ method, params });
const batch = (n: number) => Array.from({ length: n }, (_, id) => ({ ...slot, id, jsonrpc: '2.0' }));
afterEach(() => vi.restoreAllMocks());

describe('logical RPC admission', () => {
  it('charges each method, rejects a whole batch atomically, and preserves both remaining balances', () => {
    vi.spyOn(Date, 'now').mockReturnValue(day);
    const quota = new RpcBudget({ clientMinute: 41, providerMinute: 42 });
    expect(quota.take('a', batch(40))).toBe('ok');
    expect(quota.take('a', batch(2))).toBe('client');
    expect(quota.take('a', [slot])).toBe('ok');
    expect(quota.take('b', batch(2))).toBe('provider');
    expect(quota.take('b', [slot])).toBe('ok');
    expect(quota.take('c', [slot])).toBe('provider');
  });

  it('applies daily caps across minute changes and resets at the UTC day boundary', () => {
    const clock = vi.spyOn(Date, 'now').mockReturnValue(day);
    const quota = new RpcBudget({ clientMinute: 2, clientDay: 3, providerMinute: 3, providerDay: 5 });
    expect(quota.take('a', batch(2))).toBe('ok');
    expect(quota.take('b', [slot])).toBe('ok');
    clock.mockReturnValue(day + 60_000);
    expect(quota.take('b', batch(2))).toBe('ok');
    expect(quota.take('a', batch(2))).toBe('client');
    expect(quota.take('c', [slot])).toBe('provider');
    clock.mockReturnValue(day);
    expect(quota.take('c', [slot])).toBe('provider');
    clock.mockReturnValue(2 * day);
    expect(quota.take('a', batch(2))).toBe('ok');
    expect(quota.take('b', [slot])).toBe('ok');
  });

  it('spends neither budget when a batch is invalid and bounds variable work', () => {
    const quota = new RpcBudget({ providerDay: 1 });
    for (const bad of [[], batch(41), [slot, null], [method('getMultipleAccounts', Array(101).fill(mint))],
      [method('getSignatureStatuses', Array(257).fill('s'))], [method('simulateTransaction', 'a', { accounts: { addresses: Array(33).fill(mint) } })],
      [method('sendTransaction', 'a', { maxRetries: 6 })], [method('simulateTransaction', 'a'.repeat(12_289))],
      [method('getSignaturesForAddress', mint, { limit: 11 })], [method('getPriorityFeeEstimate', {accountKeys: Array(129).fill(mint)})]]) {
      expect(quota.take('a', bad)).toBe('invalid');
    }
    expect(quota.take('a', [slot])).toBe('ok');
  });

  it('leaves room for a full minute of the wallet confirmation loop', () => {
    vi.spyOn(Date, 'now').mockReturnValue(day);
    const quota = new RpcBudget();
    const send = method('sendTransaction', 'AQID', { encoding: 'base64', maxRetries: 0 });
    const status = method('getSignatureStatuses', ['s'.repeat(88)], { searchTransactionHistory: true });
    expect(quota.take('a', [send])).toBe('ok');
    // land() polls every 400 ms and rebroadcasts the same signed packet every 2 s.
    for (let tick = 1; tick <= 150; tick++) {
      expect(quota.take('a', [status])).toBe('ok');
      expect(quota.take('a', [method('getBlockHeight')])).toBe('ok');
      if (tick % 5 === 0) expect(quota.take('a', [send])).toBe('ok');
    }
  });

  it.each([
    method('sendTransaction', 'AQID', { encoding: 'base64', maxRetries: 0 }),
    method('simulateTransaction', 'AQID', { accounts: { addresses: [mint], encoding: 'base64' } }),
    method('getMultipleAccounts', Array(100).fill(mint), { encoding: 'base64' }),
    method('getSignaturesForAddress', mint, { limit: 10, commitment: 'finalized' }),
    method('getTokenAccountsByOwner', mint, { programId: mint }, { encoding: 'jsonParsed' }),
    method('getTransaction', 's'.repeat(88), { encoding: 'json', maxSupportedTransactionVersion: 1 }),
  ])('keeps $method available individually with higher cost', call => {
    expect(new RpcBudget().take('a', [call])).toBe('ok');
    expect(new RpcBudget({ clientMinute: 1 }).take('a', [call])).toBe('client');
    expect(new RpcBudget().take('a', [call, slot])).toBe('invalid');
  });

  it('charges the relay per logical call before the mocked provider receives the request', async () => {
    vi.spyOn(Date, 'now').mockReturnValue(day);
    const env = readEnv({ SOLANA_RPC_URL: 'http://127.0.0.1:8000/' });
    const browser = globalThis.fetch;
    const provider = vi.spyOn(globalThis, 'fetch').mockImplementation(async () => Response.json(batch(40).map(({ id }) => ({ jsonrpc: '2.0', id, result: 123 }))));
    const site = express().use('/api', proxyRouter(env, new RateLimiter())).listen(0, '127.0.0.1');
    await new Promise(resolve => site.once('listening', resolve));
    try {
      const url = 'http://127.0.0.1:' + (site.address() as AddressInfo).port + '/api/helius';
      async function post(n: number) {
        const response = await browser(url, {
          method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(batch(n)),
        });
        await response.text();
        return response.status;
      }
      for (let i = 0; i < 15; i++) expect(await post(40)).toBe(200);
      expect(await post(1)).toBe(429);
      expect(provider).toHaveBeenCalledTimes(15);
    } finally {
      site.closeAllConnections();
      await new Promise(resolve => site.close(resolve));
    }
  });
});
