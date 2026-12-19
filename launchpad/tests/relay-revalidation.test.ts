import { createHash, generateKeyPairSync } from 'node:crypto';
import type { AddressInfo } from 'node:net';
import express, { type Request } from 'express';
import { composeSignal } from '@heliuslabs/spr/internal';
import { AccountRole, getAddressDecoder } from '@solana/kit';
import { afterEach, describe, expect, it, vi } from 'vitest';
// These two wire helpers are internal to the SDK version in package-lock.json.
// Use the installed implementation to exercise a real encrypted POST shape.
import { encryptRequest } from '../node_modules/@heliuslabs/spr/dist/client/prover/tee/encryption.js';
import { encryptedInit } from '../node_modules/@heliuslabs/spr/dist/client/prover/tee/session.js';
import { readEnv } from '../server/src/env.js';
import { RateLimiter } from '../server/src/http.js';
import { ProofBudget } from '../server/src/proof-budget.js';
import { boundedReply, proxyRouter } from '../server/src/proxy.js';
import { doorInstruction } from '../shared/src/ghost-engine/instructions.js';
import { ticketedFetch } from '../web/src/proof-ticket.js';
import { openingFixture } from './ghost-engine-opening.js';

// SDK 0.9 accepts four arguments and uses v1. SDK 0.10 requires an explicit wire version.
const encryptV1: (key: Uint8Array, method: string, route: string, data: Uint8Array, version: 'v1') =>
  ReturnType<typeof encryptRequest> = encryptRequest;
const env = readEnv({ SOLANA_RPC_URL: 'http://127.0.0.1:8000/', SPR_URL: 'http://127.0.0.1:8000/v1/spr' });
afterEach(() => { vi.restoreAllMocks(); vi.useRealTimers(); });

describe('offline launchpad revalidation', () => {
  it.each([
    ['/prove/transfer_confidential_2_2', 'X-Sync'],
    ['/prove/transfer_ring_1_2', 'X-Async'],
    ['/prove/transfer_ring_2_4', 'X-Sync'],
    ['/prove/transfer_ring_3_4', 'X-Async'],
    ['/prove/transfer_eddsa_ring_1_2', 'X-Sync'],
    ['/prove/transfer_confidential_2_2/indexed', 'X-Async'],
  ])('delivers the unmodified SDK envelope for %s and keeps the permit local', async (route, mode) => {
    // The only recipient is ephemeral. No remote attestation, witness or provider request.
    const { publicKey } = generateKeyPairSync('x25519');
    const recipient = Buffer.from(publicKey.export({ format: 'jwk' }).x!, 'base64url');
    const encrypted = await encryptV1(recipient, 'POST', route, new TextEncoder().encode('{"synthetic":true}'), 'v1');
    const signal = composeSignal(undefined, 'prove');
    const browser = globalThis.fetch;
    const site = express().use('/api', proxyRouter(env, new RateLimiter())).listen(0, '127.0.0.1');
    await new Promise(resolve => site.once('listening', resolve));
    try {
      const origin = 'http://127.0.0.1:' + (site.address() as AddressInfo).port;
      const url = new URL('/api/helius/v1/spr' + route, origin);
      const init = encryptedInit({
        method: 'POST', headers: { [mode]: 'true' }, url, route, signal, fetch: browser,
        attestationUrl: new URL('/unused', origin), maxResponseBytes: 1024,
      }, encrypted);
      const provider = vi.fn(async (_input: unknown, _options?: RequestInit) => new Response('synthetic', { status: 400 }));
      const calls = vi.spyOn(globalThis, 'fetch').mockImplementation((input, options) => {
        if (new URL(String(input)).origin === origin) return browser(input, options);
        return provider(input, options);
      });
      const reply = await ticketedFetch(origin, url, init);
      expect(reply.status).toBe(400);
      expect(await reply.json()).toMatchObject({ error: { code: 'UPSTREAM' } });
      expect(provider).toHaveBeenCalledOnce();
      const [to, sent] = provider.mock.calls[0]!;
      expect(new URL(String(to)).pathname).toBe('/v1/spr' + route);
      const headers = new Headers(sent?.headers);
      expect(headers.get(mode)).toBe('true');
      expect(headers.get('spr-tee-enc')).toBe(encrypted.enc);
      expect(headers.has('x-proof-ticket')).toBe(false);
      expect(Buffer.from(sent?.body as Uint8Array)).toEqual(Buffer.from(encrypted.body));
      // An upstream refusal still spends the single-use permit.
      const clientCall = calls.mock.calls.find(([input]) => String(input) === url.href)!;
      expect((await browser(...clientCall)).status).toBe(403);
      expect(provider).toHaveBeenCalledOnce();
    } finally {
      signal.cleanup();
      site.closeAllConnections();
      await new Promise(resolve => site.close(resolve));
    }
  });

  it('reclaims outstanding permits at exactly 45 seconds', () => {
    vi.useFakeTimers();
    const budget = new ProofBudget(env, new RateLimiter());
    const packet = Buffer.from('synthetic');
    const ip = '192.0.2.1', route = '/prove/transfer_ring_1_2';
    const digest = createHash('sha256').update(packet).digest('hex');
    const issue = () => budget.issue({ ip, body: { route, digest } } as unknown as Request);
    const consume = (id: string) => budget.consume({ ip, get: () => id } as unknown as Request, route, packet);
    const tickets = Array.from({ length: 8 }, issue);
    expect(new Set(tickets).size).toBe(8);
    expect(issue()).toBeUndefined();
    vi.advanceTimersByTime(44_999);
    expect(consume(tickets[0]!)).toBe(true);
    vi.advanceTimersByTime(1);
    expect(consume(tickets[1]!)).toBe(false);
    expect(issue()).toBeDefined();
    expect(issue()).toBeDefined();
  });

  it('holds in-flight work across day rollover and attributes delayed completion to its original window', () => {
    vi.useFakeTimers();
    const budget = new ProofBudget({ ...env, proofsDailyLimit: 1 }, new RateLimiter());
    const old = budget.reserve('192.0.2.11');
    if (typeof old !== 'function') throw Error('missing original reservation');
    vi.advanceTimersByTime(86_400_000);
    expect(budget.reserve('192.0.2.12')).toBe('busy');
    old(true);
    const fresh = budget.reserve('192.0.2.12');
    if (typeof fresh !== 'function') throw Error('missing new reservation');
    old(false);
    expect(budget.reserve('192.0.2.13')).toBe('busy');
    fresh(true);
    expect(budget.reserve('192.0.2.13')).toBe('budget');
  });

  it('accepts exactly 8 MiB of decoded RPC bytes and cancels on the first extra byte', async () => {
    const bytes = new Uint8Array(8 * 1024 * 1024);
    expect((await boundedReply(new Response(bytes))).byteLength).toBe(bytes.length);
    const cancel = vi.fn();
    const body = new ReadableStream({
      start(c) { c.enqueue(bytes); c.enqueue(Uint8Array.of(0)); },
      cancel,
    });
    await expect(boundedReply(new Response(body))).rejects.toThrow('Reply too large');
    expect(cancel).toHaveBeenCalledOnce();
  });

  it('reconstructs the only signer from the intended creator and binds the matching program and market', async () => {
    const address = (n: number) => getAddressDecoder().decode(new Uint8Array(32).fill(n));
    const fixture = await openingFixture(address(84), address(11), address(5));
    const { instruction } = await doorInstruction(fixture.handed, fixture);
    expect(instruction.programAddress).toBe(fixture.program);
    expect(instruction.accounts.filter(a => a.role === AccountRole.WRITABLE_SIGNER || a.role === AccountRole.READONLY_SIGNER))
      .toEqual([{ address: fixture.creator, role: AccountRole.WRITABLE_SIGNER }]);
    for (const field of ['creator', 'program', 'market']) {
      await expect(doorInstruction(fixture.handed, { ...fixture, [field]: address(22) })).rejects.toThrow();
    }
  });
});
