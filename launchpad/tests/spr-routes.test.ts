import { createHash } from 'node:crypto';
import type { AddressInfo } from 'node:net';
import express, { type Request } from 'express';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { RateLimiter } from '../server/src/http.js';
import { readEnv } from '../server/src/env.js';
import { proxyRouter } from '../server/src/proxy.js';
import { SprPolls, sprTarget } from '../server/src/spr-routes.js';

const route = '/prove/transfer_ring_1_2';
const headers = { 'spr-tee': 'v1', 'spr-tee-enc': 'a1'.repeat(32), 'spr-tee-ciphertext': '01'.repeat(16) };
const nonce = '01'.repeat(32);

function target(method: string, suffix: string, fields: Record<string, string> = {}) {
  const url = '/helius/v1/spr' + suffix;
  return sprTarget({ method, url, path: url.split('?')[0], get: (name: string) => fields[name] } as unknown as Request);
}

afterEach(() => { vi.useRealTimers(); vi.restoreAllMocks(); });
describe('SDK route contract', () => {
  it('distinguishes encrypted metadata, public reads and nonce-bound attestations', () => {
    expect(target('GET', '/attestation?nonce=' + nonce, { 'spr-tee': 'v2' })).toEqual({
      path: '/attestation', param: ['nonce', nonce],
    });
    for (const route of ['/health', '/proving-keys']) {
      expect(target('GET', route)).toEqual({ path: route });
      expect(target('GET', route, headers)).toEqual({ path: route });
      expect(target('GET', route, { ...headers, 'spr-tee': 'v2', 'spr-tee-enc': 'b1'.repeat(1120) })).toEqual({ path: route });
      expect(target('HEAD', route)).toBeUndefined();
      expect(target('POST', route)).toBeUndefined();
      expect(target('GET', route + '?extra=true')).toBeUndefined();
      expect(target('GET', route, { ...headers, 'spr-tee': 'v2' })).toBeUndefined();
    }
  });

  it('admits only named operations with their exact method and query', () => {
    for (const path of ['/attestation', '/attestation?nonce=' + nonce + '&nonce=' + nonce,
      '/getUserRecords', '/health/', '/other', route, route + '/indexed',
      route + '/status', route + '/status?jobId=1&extra=1', route + '/status?jobId=' + 'x'.repeat(257)]) {
      expect(target('GET', path, headers)).toBeUndefined();
    }
    expect(target('POST', '/getUserRecords?extra=1')).toBeUndefined();
    expect(target('POST', route + '/status')).toBeUndefined();
    expect(target('POST', route + '/indexed')).toEqual({ path: route + '/indexed' });
    expect(target('GET', route + '/status?jobId=abc_Z-3', headers)).toEqual({
      path: route + '/status', param: ['jobId', 'abc_Z-3'],
    });
  });

  it('expires the SDK poll window and scopes it to one circuit, wire and client', () => {
    vi.useFakeTimers();
    const polls = new SprPolls();
    polls.remember('a', 'v1', route + '/indexed');
    expect(polls.allowed('a', 'v1', route + '/status')).toBe(true);
    expect(polls.allowed('b', 'v1', route + '/status')).toBe(false);
    expect(polls.allowed('a', 'v2', route + '/status')).toBe(false);
    expect(polls.allowed('a', 'v1', '/prove/transfer_ring_3_4/status')).toBe(false);
    vi.advanceTimersByTime(1_200_000);
    expect(polls.allowed('a', 'v1', route + '/status')).toBe(false);
  });

  it('relays an authorized asynchronous delivery and encrypted status with only protocol headers', async () => {
    const env = readEnv({ SOLANA_RPC_URL: 'http://127.0.0.1:8000/', SPR_URL: 'http://127.0.0.1:8000/v1/spr' });
    const server = express().use('/api', proxyRouter(env, new RateLimiter())).listen(0, '127.0.0.1');
    await new Promise(resolve => server.once('listening', resolve));
    const api = 'http://127.0.0.1:' + (server.address() as AddressInfo).port + '/api';
    const browser = globalThis.fetch;
    const provider = vi.spyOn(globalThis, 'fetch').mockImplementation(async (_input, options) =>
      new Response(new Uint8Array(64), { status: options?.method === 'POST' ? 202 : 200,
        headers: { 'spr-tee': 'v1', 'content-type': 'application/octet-stream' } }));
    const proof = api + '/helius/v1/spr' + route;
    const status = proof + '/status?jobId=example_2';
    try {
      expect((await browser(status, { headers })).status).toBe(403);
      expect((await browser(proof, { method: 'HEAD' })).status).toBe(405);
      expect(provider).not.toHaveBeenCalled();
      const body = new Uint8Array(64).fill(7);
      const digest = createHash('sha256').update(body).digest('hex');
      const permit = await browser(api + '/proof-ticket', {
        method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ route, digest }),
      });
      const { ticket } = await permit.json() as { ticket: string };
      expect((await browser(proof, { method: 'POST', body, headers: {
        'content-type': 'application/octet-stream', 'x-async': 'true', 'x-proof-ticket': ticket,
        'spr-tee': 'v1', 'spr-tee-enc': headers['spr-tee-enc'],
      } })).status).toBe(202);
      expect((await browser(status, { headers: { ...headers, 'x-example': 'local' } })).status).toBe(200);
      expect(provider).toHaveBeenCalledTimes(2);
      const [to, sent] = provider.mock.lastCall!;
      expect(String(to)).toBe('http://127.0.0.1:8000/v1/spr' + route + '/status?jobId=example_2');
      expect(Object.fromEntries(new Headers(sent?.headers))).toEqual(headers);
    } finally {
      server.closeAllConnections();
      await new Promise(resolve => server.close(resolve));
    }
  });
});
