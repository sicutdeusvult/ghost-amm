import { createHash } from 'node:crypto';
import type { AddressInfo } from 'node:net';
import express, { type Request } from 'express';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { RateLimiter } from '../server/src/http.js';
import { readEnv } from '../server/src/env.js';
import { boundedReply, proxyRouter } from '../server/src/proxy.js';
import { ProofBudget } from '../server/src/proof-budget.js';
import { ticketedFetch } from '../web/src/proof-ticket.js';

const route = '/prove/transfer_confidential_2_2';
const body = new Uint8Array(80).fill(11);
const digest = createHash('sha256').update(body).digest('hex');
const env = readEnv({ SOLANA_RPC_URL: 'http://127.0.0.1:8000/', SPR_URL: 'http://127.0.0.1:8000/v1/spr' });
const headers = { 'content-type': 'application/octet-stream', 'spr-tee': 'v1', 'spr-tee-enc': 'a1'.repeat(32), 'x-sync': 'true' };
const fake = (ip: string, ticket = '') => ({ ip, body: { route, digest }, get: () => ticket }) as unknown as Request;
afterEach(() => { vi.restoreAllMocks(); vi.useRealTimers(); });

describe('one-use encrypted proof permits', () => {
  it('pins route, client, digest and lifetime without spending any delivery slots', () => {
    vi.useFakeTimers();
    const budget = new ProofBudget(env, new RateLimiter());
    const issue = () => budget.issue(fake('a'))!;
    const ticket = issue();
    const packet = Buffer.from(body);
    expect(budget.consume(fake('b', ticket), route, packet)).toBe(false);
    expect(budget.consume(fake('a', ticket), route, packet)).toBe(true);
    expect(budget.consume(fake('a', ticket), route, packet)).toBe(false);
    expect(budget.consume(fake('a', issue()), route + '/indexed', packet)).toBe(false);
    expect(budget.consume(fake('a', issue()), route, Buffer.alloc(body.length))).toBe(false);
    const expired = issue();
    vi.advanceTimersByTime(46_000);
    expect(budget.consume(fake('a', expired), route, packet)).toBe(false);
  });

  it('settles once and keeps one client from taking the whole window', () => {
    const budget = new ProofBudget({ ...env, proofsDailyLimit: 20 }, new RateLimiter());
    const first = budget.reserve('a');
    if (typeof first !== 'function') throw Error('reservation missing');
    first(true);
    first(false);
    expect(budget.reserve('a')).toBe('limit');
    for (let n = 0; n < 18; n++) {
      const finish = budget.reserve('b' + n);
      if (typeof finish !== 'function') throw Error('reservation missing');
      finish(true);
      finish(true);
    }
    const last = budget.reserve('last');
    if (typeof last !== 'function') throw Error('last reservation missing');
    expect(budget.reserve('other')).toBe('busy');
    last(false);
    const next = budget.reserve('other');
    if (typeof next !== 'function') throw Error('reservation did not roll back');
    next(true);
    expect(budget.reserve('more')).toBe('budget');
  });

  it('caps work in progress separately from the daily counter', () => {
    const budget = new ProofBudget(env, new RateLimiter());
    const active = Array.from({ length: 8 }, (_, i) => budget.reserve(String(i)));
    expect(budget.reserve('next')).toBe('busy');
    for (const complete of active) if (typeof complete === 'function') complete(false);
    expect(typeof budget.reserve('next')).toBe('function');
  });

  it('reserves two proof slots per client, retries on busy and releases each slot once', () => {
    const limiter = new RateLimiter();
    const counts = vi.spyOn(limiter, 'take');
    const budget = new ProofBudget(env, limiter);
    const packet = Buffer.from(body);
    const permit = (ip: string) => fake(ip, budget.issue(fake(ip))!);
    const start = (req: Request) => {
      const finish = budget.dispatch(req, route, packet);
      if (typeof finish !== 'function') throw Error('missing reservation');
      return finish;
    };
    const first = start(permit('a')), second = start(permit('a'));
    const waiting = permit('a');
    expect(budget.dispatch(waiting, route, packet)).toBe('busy');
    expect(budget.valid(waiting, route, packet)).toBe(true);
    const others = ['b', 'c', 'd'].flatMap(ip => [start(permit(ip)), start(permit(ip))]);
    const next = permit('e');
    expect(budget.dispatch(next, route, packet)).toBe('busy');
    expect(counts.mock.calls.filter(([key]) => key === 'provider:proof-dispatch')).toHaveLength(8);
    expect(counts.mock.calls.filter(([key]) => key === 'proof:attempt:a')).toHaveLength(2);
    second(false);
    const retry = start(waiting);
    expect(budget.dispatch(waiting, route, packet)).toBe('invalid');
    second(false);
    expect(budget.dispatch(next, route, packet)).toBe('busy');
    first(true);
    start(next)(true);
    retry(true);
    for (const complete of others) complete(false);
    start(permit('a'))(true);
  });

  it('rechecks the permit after preflight and charges the provider once on dispatch', () => {
    vi.useFakeTimers();
    const limiter = new RateLimiter();
    const counts = vi.spyOn(limiter, 'take');
    const budget = new ProofBudget(env, limiter);
    const packet = Buffer.from(body);
    const ticket = budget.issue(fake('a'))!;
    const req = fake('a', ticket);
    expect(budget.permitted(req, route)).toBe(true);
    expect(budget.permitted(fake('b', ticket), route)).toBe(false);
    expect(budget.permitted(req, route + '/indexed')).toBe(false);
    expect(budget.valid(req, route, packet)).toBe(true);
    expect(budget.dispatch(req, route, Buffer.alloc(body.length))).toBe('invalid');
    vi.advanceTimersByTime(45_000);
    expect(budget.dispatch(req, route, packet)).toBe('invalid');
    const fresh = fake('a', budget.issue(fake('a'))!);
    expect(budget.valid(fresh, route, packet)).toBe(true);
    expect(budget.valid(fresh, route, packet)).toBe(true);
    const finish = budget.dispatch(fresh, route, packet);
    if (typeof finish !== 'function') throw Error('missing reservation');
    expect(budget.dispatch(fresh, route, packet)).toBe('invalid');
    finish(false);
    expect(budget.permitted(fresh, route)).toBe(false);
    expect(counts.mock.calls.filter(([key]) => key === 'provider:proof-dispatch')).toHaveLength(1);
  });

  it('keeps the paid dispatch ceiling after a failed delivery and returns a refused slot', () => {
    vi.useFakeTimers();
    const budget = new ProofBudget({ ...env, proofsDailyLimit: 1 }, new RateLimiter());
    const packet = Buffer.from(body);
    const send = (ip: string) => budget.dispatch(fake(ip, budget.issue(fake(ip))!), route, packet);
    const finish = send('a');
    if (typeof finish !== 'function') throw Error('missing reservation');
    finish(false);
    expect(send('b')).toBe('provider');
    expect(send('c')).toBe('provider');
    vi.advanceTimersByTime(86_400_000);
    const next = send('a');
    if (typeof next !== 'function') throw Error('missing reservation');
    next(true);
    expect(send('b')).toBe('budget');
  });

  it('checks outer admission and rolls back transport failures without transmitting the permit', async () => {
    const browser = globalThis.fetch;
    let network = false;
    const limiter = new RateLimiter();
    const counts = vi.spyOn(limiter, 'take');
    const site = express().use('/api', proxyRouter({ ...env, proofsDailyLimit: 100 }, limiter, async () => {
      if (!network) throw Error('offline');
    })).listen(0, '127.0.0.1');
    await new Promise(resolve => site.once('listening', resolve));
    const origin = 'http://127.0.0.1:' + (site.address() as AddressInfo).port;
    const url = origin + '/api/helius/v1/spr' + route;
    const upstream = vi.fn();
    vi.spyOn(globalThis, 'fetch').mockImplementation((input, init) => {
      if (String(input).startsWith(origin + '/')) return browser(input, init);
      return upstream(input, init);
    });
    try {
      const send = () => ticketedFetch(origin, url, { method: 'POST', headers, body });
      expect((await browser(url, { method: 'POST', headers, body })).status).toBe(403);
      expect((await ticketedFetch(origin, url, { method: 'POST', headers, body: new Uint8Array() })).status).toBe(403);
      expect((await send()).status).toBe(503);
      expect(upstream).not.toHaveBeenCalled();
      expect(counts.mock.calls.filter(([key]) => key === 'provider:proof-dispatch')).toHaveLength(0);
      network = true;
      upstream.mockResolvedValueOnce(new Response('refused', { status: 400 }));
      upstream.mockRejectedValueOnce(new DOMException('timeout', 'AbortError'));
      upstream.mockResolvedValueOnce(new Response(body, { headers: { 'spr-tee': 'v1' } }));
      expect((await send()).status).toBe(400);
      expect((await send()).status).toBe(502);
      expect((await send()).status).toBe(200);
      expect(upstream).toHaveBeenCalledTimes(3);
      expect(counts.mock.calls.filter(([key]) => key === 'provider:proof-dispatch')).toHaveLength(3);
      expect(upstream.mock.calls[2]![1].headers.has('x-proof-ticket')).toBe(false);
      expect(upstream.mock.calls[2]![1].headers.get('spr-tee')).toBe('v1');
      expect(Buffer.from(upstream.mock.calls[2]![1].body).equals(body)).toBe(true);
    } finally {
      site.closeAllConnections();
      await new Promise(resolve => site.close(resolve));
    }
  });
});

describe('bounded relay replies', () => {
  it('accepts a short response, rejects declared or streamed overflow and cancels the source', async () => {
    expect((await boundedReply(new Response('ok'))).toString()).toBe('ok');
    for (const length of ['99999999', '1']) {
      const cancel = vi.fn();
      const chunk = new Uint8Array(1024 * 1024);
      const response = new Response(new ReadableStream({ pull(c) { c.enqueue(chunk); }, cancel }), { headers: { 'content-length': length } });
      await expect(boundedReply(response)).rejects.toThrow('Reply too large');
      expect(cancel).toHaveBeenCalledOnce();
    }
  });
});
