import type { AddressInfo } from 'node:net';
import express from 'express';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { RateLimiter } from '../server/src/http.js';
import { readEnv } from '../server/src/env.js';
import { proxyRouter } from '../server/src/proxy.js';
import { SprAdmission } from '../server/src/spr-admission.js';

afterEach(() => vi.restoreAllMocks());

describe('bounded Rings relay', () => {
  it('reserves the maximum accepted input before reading and returns capacity once', () => {
    const pool = new SprAdmission();
    const max = 4 * 1024 * 1024;
    const leases = Array.from({ length: 8 }, (_, i) => pool.acquire('client' + Math.floor(i / 2), max));
    expect(leases.every(Boolean)).toBe(true);
    expect(pool.acquire('other', 1)).toBeUndefined();
    leases[0]!();
    leases[0]!();
    expect(pool.acquire('client1', max)).toBeUndefined();
    expect(pool.acquire('other', max)).toBeTypeOf('function');
    expect(pool.acquire('another', 1)).toBeUndefined();
  });

  it('counts reads in the shared connection allowance even with no input bytes', () => {
    const pool = new SprAdmission();
    const slots = ['a', 'b', 'c'].flatMap(ip => Array.from({ length: 6 }, () => pool.acquire(ip, 0)));
    expect(slots.filter(Boolean)).toHaveLength(16);
    slots[13]!();
    expect(pool.acquire('a', 0)).toBeUndefined();
    expect(pool.acquire('d', 0)).toBeTypeOf('function');
  });

  it('keeps the locked SDK indexer routes and encrypted health reads usable', async () => {
    const env = readEnv({ SOLANA_RPC_URL: 'http://127.0.0.1:8000/', SPR_URL: 'http://127.0.0.1:8000/v1/spr' });
    const server = express().use('/api', proxyRouter(env, new RateLimiter())).listen(0, '127.0.0.1');
    await new Promise(resolve => server.once('listening', resolve));
    const base = 'http://127.0.0.1:' + (server.address() as AddressInfo).port + '/api/helius/v1/spr/';
    const browser = globalThis.fetch;
    const upstream = vi.spyOn(globalThis, 'fetch').mockImplementation(async (input) =>
      String(input).endsWith('/health')
        ? new Response(new Uint8Array(64), { headers: { 'spr-tee': 'v2', 'content-type': 'application/octet-stream' } })
        : Response.json({ jsonrpc: '2.0', id: 1, result: [] }));
    const address = '1'.repeat(32);
    const valid: Record<string, unknown> = {
      getEncryptedUtxosByTags: { tags: [address] }, getShieldedTransactionsByTags: { tags: [address] },
      getShieldedTransactionsByNullifiers: { nullifiers: [address] },
      getShieldedTransactionsBySignature: { txSignature: '1'.repeat(64) },
      getMerkleProofs: { treeAccount: address, leaves: [address] },
      getNonInclusionProofs: { treeAccount: address, leaves: [address] },
      getUserRecords: { owners: [address] },
    };
    const post = (name: string, method = name, params: unknown = valid[name]) => browser(base + name, {
      method: 'POST', headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ jsonrpc: '2.0', id: 1, method, params }),
    });
    try {
      expect((await post('health')).status).toBe(404);
      expect((await post('getMerkleProofs', 'getUserRecords')).status).toBe(400);
      expect((await post('getUserRecords', 'getUserRecords', 'x'.repeat(33 * 1024))).status).toBe(413);
      expect(upstream).not.toHaveBeenCalled();
      const names = ['getEncryptedUtxosByTags', 'getShieldedTransactionsByTags', 'getShieldedTransactionsByNullifiers',
        'getShieldedTransactionsBySignature', 'getMerkleProofs', 'getNonInclusionProofs', 'getUserRecords'];
      for (const name of names) {
        expect((await post(name)).status).toBe(200);
        const [endpoint, init] = upstream.mock.lastCall!;
        expect(new URL(String(endpoint)).pathname).toBe('/v1/spr/' + name);
        expect(JSON.parse(String(init?.body)).method).toBe(name);
      }
      const response = await browser(base + 'health', { headers: {
        'spr-tee': 'v2', 'spr-tee-enc': 'a1'.repeat(1120), 'spr-tee-ciphertext': '01'.repeat(16),
      } });
      expect(response.status).toBe(200);
      expect(new Headers(upstream.mock.lastCall![1]?.headers).get('spr-tee')).toBe('v2');
      expect(upstream).toHaveBeenCalledTimes(names.length + 1);
    } finally {
      server.closeAllConnections();
      await new Promise(resolve => server.close(resolve));
    }
  });
});
