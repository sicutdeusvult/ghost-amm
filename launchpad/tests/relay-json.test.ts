import { EventEmitter } from 'node:events';
import type { Request, Response } from 'express';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { RateLimiter } from '../server/src/http.js';
import { relayJson } from '../server/src/relay-json.js';

function upload(headers: Record<string, string> = {}, ip = '127.0.0.1') {
  const request = Object.assign(new EventEmitter(), {
    ip, complete: false, headers, get: (name: string) => headers[name],
    is: () => true, pause: vi.fn(), destroy: vi.fn(),
  });
  const response = Object.assign(new EventEmitter(), {
    status: vi.fn().mockReturnThis(), json: vi.fn(), setHeader: vi.fn(),
  });
  const next = vi.fn();
  const run = (handle: ReturnType<typeof relayJson>) =>
    handle(request as unknown as Request, response as unknown as Response, next);
  return { request, response, next, run };
}

afterEach(() => { vi.useRealTimers(); });

describe.each(['ticket', 'rpc'] as const)('bounded JSON ingress for %s', kind => {
  it('charges on arrival and frees cancelled upload slots', async () => {
    const limiter = new RateLimiter();
    const charge = vi.spyOn(limiter, 'take');
    const handle = relayJson(kind, limiter);
    const entries = Array.from({ length: 4 }, () => upload());
    const held = entries.map(x => x.run(handle));
    expect(charge).toHaveBeenCalledTimes(4);
    const busy = upload();
    await busy.run(handle);
    expect(busy.response.status).toHaveBeenCalledWith(503);
    expect(busy.request.listenerCount('data')).toBe(0);
    for (const x of entries) x.request.emit('aborted');
    await Promise.all(held);
    const ok = upload();
    const result = ok.run(handle);
    ok.request.emit('data', Buffer.from('{"id":'));
    ok.request.emit('data', Buffer.from('1}'));
    ok.request.complete = true;
    ok.request.emit('end');
    await result;
    expect(ok.next).toHaveBeenCalledOnce();
    expect(ok.request).toMatchObject({ body: { id: 1 } });
  });

  it('limits incomplete bodies across clients and enforces a fixed upload deadline', async () => {
    vi.useFakeTimers();
    const handle = relayJson(kind, new RateLimiter());
    const all = Array.from({ length: 24 }, (_, i) => upload({}, 'test-' + i));
    const held = all.map(x => x.run(handle));
    const overflow = upload();
    await overflow.run(handle);
    expect(overflow.response.status).toHaveBeenCalledWith(503);
    vi.advanceTimersByTime(4500);
    all[0]!.request.emit('data', Buffer.from('{'));
    await vi.advanceTimersByTimeAsync(500);
    await Promise.all(held);
    for (const x of all) {
      expect(x.request.destroy).toHaveBeenCalledOnce();
      expect(x.next).not.toHaveBeenCalled();
      expect(x.request.listenerCount('data')).toBe(0);
    }
  });

  it('refuses inflated, oversized and malformed bodies before dispatch', async () => {
    const handle = relayJson(kind, new RateLimiter());
    for (const [headers, expected] of [[{'content-encoding':'gzip'},415],[{'content-length':'262145'},413]] as const) {
      const probe = upload(headers);
      await probe.run(handle);
      expect(probe.response.status).toHaveBeenCalledWith(expected);
      expect(probe.request.listenerCount('data')).toBe(0);
    }
    for (const bytes of [Buffer.from('bad'), Buffer.from([255]), Buffer.alloc(262145)]) {
      const probe = upload();
      const pending = probe.run(handle);
      probe.request.emit('data', bytes);
      probe.request.complete = true;
      probe.request.emit('end');
      await pending;
      expect(probe.response.status).toHaveBeenCalledWith(bytes.length > 262144 ? 413 : 400);
      expect(probe.next).not.toHaveBeenCalled();
    }
  });
});
