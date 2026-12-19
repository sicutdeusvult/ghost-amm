import { EventEmitter } from 'node:events';
import type { Request, Response } from 'express';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import type { ProofBudget } from '../server/src/proof-budget.js';
import { SprAdmission } from '../server/src/spr-admission.js';

// Deterministic stream events only. No listener, wallet or provider.
const index = '/getUserRecords';
const proof = '/prove/transfer_ring_1_2';
const body = Buffer.from(JSON.stringify({ jsonrpc: '2.0', method: index.slice(1), id: 1, params: { owners: [] } }));
function start(pool: SprAdmission, route = index, ip = 'a', options: {
  length?: number; get?: boolean; forward?: () => Promise<void>;
} = {}) {
  const request = Object.assign(new EventEmitter(), {
    ip, method: options.get ? 'GET' : 'POST', complete: !!options.get, aborted: false,
    is: (type: string) => type === (route === proof ? 'application/octet-stream' : 'application/json'),
    get: (name: string) => {
      if (name === 'content-length' && options.length !== undefined) return String(options.length);
      if (name === 'transfer-encoding' && !options.get && options.length === undefined) return 'chunked';
      return undefined;
    },
    pause: vi.fn(), destroy: vi.fn(),
  });
  const reply = Object.assign(new EventEmitter(), {
    setHeader: vi.fn(), json: vi.fn(), status: vi.fn().mockReturnThis(),
    writableEnded: false, writableFinished: false, destroyed: false,
  });
  const forward = vi.fn(options.forward ?? (async () => {}));
  const result = pool.handle(request as unknown as Request, reply as unknown as Response, route,
    { permitted: () => true } as unknown as ProofBudget, forward);
  function finish(data: Buffer = body) {
    request.emit('data', data);
    request.complete = true;
    request.emit('end');
    return result;
  }
  return { request, reply, forward, result, finish };
}

describe('Rings upload and dispatch capacity', () => {
  beforeEach(() => { vi.useFakeTimers(); });
  afterEach(() => { vi.useRealTimers(); });

  it.each([[index, 5_000], [proof, 10_000]] as const)('uses an absolute deadline for %s', async (route, limit) => {
    const pool = new SprAdmission();
    const upload = start(pool, route);
    await vi.advanceTimersByTimeAsync(limit - 1);
    upload.request.emit('data', Buffer.of(1));
    expect(upload.request.destroy).not.toHaveBeenCalled();
    await vi.advanceTimersByTimeAsync(1);
    await upload.result;
    expect(upload.request.destroy).toHaveBeenCalledOnce();
    expect(upload.request.eventNames()).toEqual([]);
    expect(upload.reply.eventNames()).toEqual([]);
    await upload.finish();
    expect(upload.forward).not.toHaveBeenCalled();
    const retry = start(pool, route);
    await retry.finish();
    expect(retry.forward).toHaveBeenCalledWith(body, route === proof);
    expect(vi.getTimerCount()).toBe(0);
  });

  it('reserves the chunked maximum, releases on abort and keeps proof status reads separate', async () => {
    const pool = new SprAdmission();
    const partial = start(pool, proof);
    const busy = start(pool, proof);
    await busy.result;
    expect(busy.reply.status).toHaveBeenCalledWith(429);
    const read = start(pool, proof + '/status', 'a', { get: true });
    await read.result;
    expect(read.forward).toHaveBeenCalledWith(undefined, false);
    partial.request.aborted = true;
    partial.request.emit('aborted');
    await partial.result;
    expect(partial.forward).not.toHaveBeenCalled();
    const retry = start(pool, proof);
    await retry.finish();
    expect(retry.forward).toHaveBeenCalledOnce();
    expect(vi.getTimerCount()).toBe(0);
  });

  it('keeps incomplete bodies out of dispatch and cleans up on connection close', async () => {
    const pool = new SprAdmission();
    const dispatch = vi.spyOn(pool, 'acquire');
    const partial = [start(pool), start(pool)];
    const busy = start(pool);
    await busy.result;
    expect(busy.reply.status).toHaveBeenCalledWith(429);
    expect(dispatch).not.toHaveBeenCalled();
    const other = start(pool, index, 'b');
    await other.finish();
    expect(dispatch).toHaveBeenCalledOnce();
    expect(other.forward).toHaveBeenCalledWith(body, false);
    for (const upload of partial) {
      upload.reply.destroyed = true;
      upload.reply.emit('close');
      await upload.result;
      expect(upload.request.eventNames()).toEqual([]);
      expect(upload.forward).not.toHaveBeenCalled();
    }
    const retry = start(pool);
    await retry.finish();
    expect(retry.forward).toHaveBeenCalledOnce();
    expect(vi.getTimerCount()).toBe(0);
  });

  it('rejects oversized chunked bodies immediately and validates declared lengths', async () => {
    const pool = new SprAdmission();
    const long = start(pool);
    long.request.emit('data', Buffer.alloc(32 * 1024));
    long.request.emit('data', Buffer.of(0));
    await long.result;
    expect(long.reply.status).toHaveBeenCalledWith(413);
    expect(long.request.pause).toHaveBeenCalledOnce();
    expect(long.forward).not.toHaveBeenCalled();
    const short = start(pool, index, 'a', { length: body.length + 1 });
    await short.finish();
    expect(short.reply.status).toHaveBeenCalledWith(400);
    expect(short.forward).not.toHaveBeenCalled();
    const exact = start(pool, index, 'a', { length: body.length });
    await exact.finish();
    expect(exact.forward).toHaveBeenCalledWith(body, false);
    expect(vi.getTimerCount()).toBe(0);
  });

  it('holds a dispatch slot through response drain without blocking the other classes', async () => {
    const pool = new SprAdmission();
    const held = [start(pool), start(pool)];
    for (const item of held) {
      item.reply.writableEnded = true;
      await item.finish();
    }
    const busy = start(pool);
    await busy.finish();
    expect(busy.reply.status).toHaveBeenCalledWith(429);
    const read = start(pool, '/health', 'a', { get: true });
    const send = start(pool, proof);
    await Promise.all([read.result, send.finish()]);
    expect(read.forward).toHaveBeenCalledOnce();
    expect(send.forward).toHaveBeenCalledOnce();
    held[0]!.reply.emit('finish');
    held[0]!.reply.emit('close');
    const retry = start(pool);
    await retry.finish();
    expect(retry.forward).toHaveBeenCalledOnce();
    held[1]!.reply.emit('close');
    for (const item of held) expect(item.reply.eventNames()).toEqual([]);
  });
});
