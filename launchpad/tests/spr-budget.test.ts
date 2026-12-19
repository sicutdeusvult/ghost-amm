import { address, signature } from '@solana/kit';
import type { AddressInfo } from 'node:net';
import express from 'express';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { SprBudget } from '../server/src/spr-budget.js';
import { readEnv } from '../server/src/env.js';
import { RateLimiter } from '../server/src/http.js';
import { proxyRouter } from '../server/src/proxy.js';
import * as sdk from '../node_modules/@heliuslabs/spr/dist/indexer/methods/index.js';
import { hash, limit } from '../node_modules/@heliuslabs/spr/dist/indexer/scalars.js';

const owner = address('1'.repeat(32)), leaf = hash(owner), txSignature = signature('1'.repeat(64));
const route = '/prove/transfer_ring_1_2';
const tagsRoute = '/getShieldedTransactionsByTags';
const day = 86_400_000;
function call(path: string, params: unknown) {
  return Buffer.from(JSON.stringify({ jsonrpc: '2.0', id: 'test-account', method: path.slice(1), params }));
}
afterEach(() => vi.restoreAllMocks());

describe('Rings dispatch units', () => {
  it('accepts all seven encoders from the installed SDK including page controls', () => {
    const controls = { limit: limit(1000n), minContextSlot: 11n, paginationToken: '1:8:' + txSignature,
      filters: { slot: { gt: 1n, lte: 99n } } };
    const chunk = Array(64).fill(leaf);
    const samples = [
      sdk.getEncryptedUtxosByTagsMethod.encodeRequest({ tags: chunk, ...controls }),
      sdk.getShieldedTransactionsByTagsMethod.encodeRequest({ tags: [], ringProgramId: owner, ...controls }),
      sdk.getShieldedTransactionsByNullifiersMethod.encodeRequest({ nullifiers: chunk, ...controls }),
      sdk.getShieldedTransactionsBySignatureMethod.encodeRequest({ txSignature }),
      sdk.getMerkleProofsMethod.encodeRequest({ leaves: chunk, treeAccount: owner }),
      sdk.getNonInclusionProofsMethod.encodeRequest({ leaves: chunk, treeAccount: owner }),
      sdk.getUserRecordsMethod.encodeRequest({ owners: Array(100).fill(owner) }),
    ];
    const paths = ['/getEncryptedUtxosByTags', tagsRoute, '/getShieldedTransactionsByNullifiers',
      '/getShieldedTransactionsBySignature', '/getMerkleProofs', '/getNonInclusionProofs', '/getUserRecords'];
    const quota = new SprBudget();
    for (const [i, params] of samples.entries()) {
      const path = paths[i]!, body = call(path, params);
      expect(quota.take('a', path, body)).toEqual({ status: 'ok', body });
    }
  });

  it('bounds lists and every optional page field before charging units', () => {
    const quota = new SprBudget({ providerDay: 1 });
    const invalid: [string, unknown][] = [
      ['/getUserRecords', { owners: Array(101).fill(owner) }],
      ['/getUserRecords', { owners: [owner], limit: 1 }],
      ['/getUserRecords', { owners: [] }],
      ['/getShieldedTransactionsBySignature', { txSignature: owner }],
      ['/getShieldedTransactionsByNullifiers', { nullifiers: Array(129).fill(leaf) }],
      ['/getMerkleProofs', { leaves: [leaf], treeAccount: null }],
      ['/getNonInclusionProofs', { leaves: Array(129).fill(leaf), treeAccount: owner }],
      [tagsRoute, { tags: [] }], [tagsRoute, { tags: [leaf], ringProgramId: txSignature }],
      [tagsRoute, { tags: Array(129).fill(leaf) }], [tagsRoute, { tags: ['9'.repeat(45)] }],
      [tagsRoute, { tags: [leaf], filters: { slot: { gt: -1 } } }],
      [tagsRoute, { tags: [leaf], filters: { slot: { until: 10 } } }],
      [tagsRoute, { tags: [leaf], paginationToken: '1:18446744073709551616:' + txSignature }],
      [tagsRoute, { tags: [leaf], minContextSlot: Number.MAX_SAFE_INTEGER + 1 }],
      [tagsRoute, { tags: [leaf], limit: 1001 }], [tagsRoute, { tags: [leaf], limit: null }],
    ];
    for (const [path, params] of invalid) expect(quota.take('a', path, call(path, params)).status).toBe('invalid');
    expect(quota.take('a', '/health').status).toBe('ok');
  });

  it('forwards only the validated indexer envelope and preserves opaque proofs', () => {
    const quota = new SprBudget();
    const req = call(tagsRoute, { tags: [leaf] });
    expect(quota.take('a', tagsRoute, Buffer.from('  ' + req.toString()))).toEqual({ status: 'ok', body: req });
    expect(quota.take('a', '/getUserRecords', req).status).toBe('invalid');
    expect(quota.take('a', tagsRoute, Buffer.from('[]')).status).toBe('invalid');
    expect(quota.take('a', tagsRoute, Buffer.from('bad')).status).toBe('invalid');
    expect(quota.take('a', '/unknown').status).toBe('invalid');
    expect(quota.take('a', route).status).toBe('invalid');
    expect(quota.take('a', route + '/status', req).status).toBe('invalid');
    for (const path of ['/proving-keys', '/attestation', '/health', route + '/status']) {
      expect(quota.take('a', path)).toEqual({ status: 'ok', body: undefined });
    }
    for (const path of [route, route + '/indexed']) {
      const body = Buffer.alloc(40, 4);
      expect(quota.take('a', path, body)).toEqual({ status: 'ok', body });
    }
  });

  it('weighs the original size, requested items, page size and proof bytes', () => {
    const quota = new SprBudget({ clientMinute: 5 });
    const small = call(tagsRoute, { tags: [leaf], limit: 1 });
    expect(quota.take('a', tagsRoute, call(tagsRoute, { tags: Array(5).fill(leaf), limit: 1 })).status).toBe('client');
    expect(quota.take('a', tagsRoute, call(tagsRoute, { tags: [leaf] })).status).toBe('client');
    expect(quota.take('a', tagsRoute, Buffer.concat([Buffer.alloc(4096, 32), small])).status).toBe('client');
    expect(quota.take('a', tagsRoute, small).status).toBe('ok');
    const prover = new SprBudget({ providerMinute: 17 });
    expect(prover.take('a', route, Buffer.alloc(32769)).status).toBe('provider');
    expect(prover.take('a', route, Buffer.alloc(32768)).status).toBe('ok');
    expect(prover.take('b', route + '/status').status).toBe('provider');
  });

  it('keeps new identities eligible beyond 65,536 clients without resetting the provider cap', () => {
    const clock = vi.spyOn(Date, 'now').mockReturnValue(day);
    const quota = new SprBudget({ clientMinute: 12_000, providerDay: 65_541 });
    // Six minutes of traffic under the normal provider-minute limit.
    let accepted = 0;
    for (let i = 0; i < 65_536; i++) {
      if (i % 12_000 === 0) clock.mockReturnValue(day + Math.floor(i / 12_000) * 60_000);
      if (quota.take('client-' + i, '/health').status === 'ok') accepted++;
    }
    expect(accepted).toBe(65_536);
    expect(quota.take('new-reader', '/proving-keys').status).toBe('ok');
    expect(quota.take('another-reader', '/health').status).toBe('ok');
    expect(quota.take('client-0', '/health').status).toBe('provider');
    clock.mockReturnValue(2 * day);
    expect(quota.take('another-reader', '/proving-keys').status).toBe('ok');
  });

  it('carries a weighted client charge across minute rollover despite churn', () => {
    const clock = vi.spyOn(Date, 'now').mockReturnValue(day);
    const quota = new SprBudget({ clientDay: 17 });
    expect(quota.take('first', route, Buffer.alloc(32)).status).toBe('ok');
    for (let i = 0; i < 7; i++) {
      clock.mockReturnValue(day + (i + 1) * 60_000);
      for (let j = 0; j < 10_000; j++) quota.take(i + '-' + j, '/health');
    }
    expect(quota.take('first', '/health').status).toBe('client');
    clock.mockReturnValue(2 * day);
    expect(quota.take('first', route, Buffer.alloc(32)).status).toBe('ok');
  });

  it('charges both budgets atomically and refuses a backward clock change', () => {
    const clock = vi.spyOn(Date, 'now').mockReturnValue(day);
    const quota = new SprBudget({ clientMinute: 4, clientDay: 5, providerMinute: 5, providerDay: 7 });
    expect(quota.take('a', '/attestation').status).toBe('ok');
    expect(quota.take('a', '/health').status).toBe('client');
    expect(quota.take('b', '/proving-keys').status).toBe('provider');
    expect(quota.take('b', '/health').status).toBe('ok');
    clock.mockReturnValue(day + 60_000);
    expect(quota.take('a', '/health').status).toBe('ok');
    expect(quota.take('a', '/health').status).toBe('client');
    clock.mockReturnValue(day);
    expect(quota.take('b', '/health').status).toBe('provider');
    clock.mockReturnValue(day + 120_000);
    expect(quota.take('b', route + '/status').status).toBe('ok');
    expect(quota.take('c', '/health').status).toBe('provider');
    clock.mockReturnValue(2 * day);
    expect(quota.take('a', '/attestation').status).toBe('ok');
    expect(() => new SprBudget({ providerMinute: 0 })).toThrow();
  });

  it('keeps the dispatch charge after a provider failure and forwards only the validated call', async () => {
    const env = readEnv({ SOLANA_RPC_URL: 'http://127.0.0.1:8000/', SPR_URL: 'http://127.0.0.1:8000/v1/spr' });
    const server = express().use('/api', proxyRouter(env, new RateLimiter())).listen(0, '127.0.0.1');
    await new Promise(resolve => server.once('listening', resolve));
    try {
      vi.spyOn(Date, 'now').mockReturnValue(day);
      const local = globalThis.fetch;
      const provider = vi.spyOn(globalThis, 'fetch').mockRejectedValue(new Error('offline provider'));
      const tiny = new SprBudget({ providerMinute: 3 });
      const take = tiny.take.bind(tiny);
      vi.spyOn(SprBudget.prototype, 'take').mockImplementation(take);
      const path = '/getUserRecords';
      const url = 'http://127.0.0.1:' + (server.address() as AddressInfo).port + '/api/helius/v1/spr' + path;
      const post = (body: Buffer) => local(url, {
        method: 'POST', headers: { 'content-type': 'application/json' }, body: '  ' + body.toString(),
      });
      const body = call(path, { owners: [owner] });
      expect((await post(call(path, { owners: [] }))).status).toBe(400);
      expect(provider).not.toHaveBeenCalled();
      expect((await post(body)).status).toBe(502);
      expect(provider.mock.calls[0]?.[1]?.body).toEqual(body);
      expect((await post(body)).status).toBe(429);
      expect(provider).toHaveBeenCalledOnce();
    } finally {
      server.closeAllConnections();
      await new Promise(resolve => server.close(resolve));
    }
  });
});
