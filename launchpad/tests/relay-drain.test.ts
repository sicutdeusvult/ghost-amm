import { EventEmitter } from 'node:events';
import type { Response } from 'express';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { releaseAfterDrain } from '../server/src/relay-drain.js';

function pending() {
  const socket = { destroy: vi.fn() };
  return Object.assign(new EventEmitter(), {
    socket, req: { socket }, headersSent: true, writableEnded: true,
    writableFinished: false, destroyed: false, closed: false, destroy: vi.fn(),
  });
}

afterEach(() => { vi.useRealTimers(); });

describe('shared RPC and SPR response reservations', () => {
  it.each(['finish', 'close'])('holds the lease until %s and cancels teardown', event => {
    vi.useFakeTimers();
    const response = pending();
    const release = vi.fn();
    releaseAfterDrain(response as unknown as Response, release);
    expect(release).not.toHaveBeenCalled();
    response.emit('drain');
    expect(release).not.toHaveBeenCalled();
    response.emit(event);
    response.emit('close');
    vi.advanceTimersByTime(60_000);
    expect(release).toHaveBeenCalledOnce();
    expect(response.destroy).not.toHaveBeenCalled();
    expect(response.listenerCount('finish') + response.listenerCount('close')).toBe(0);
    expect(vi.getTimerCount()).toBe(0);
  });

  it('forces teardown at an absolute deadline and holds the lease through close', () => {
    vi.useFakeTimers();
    const response = pending();
    const release = vi.fn();
    releaseAfterDrain(response as unknown as Response, release);
    vi.advanceTimersByTime(14_999);
    response.emit('drain');
    expect(response.destroy).not.toHaveBeenCalled();
    vi.advanceTimersByTime(1);
    expect(response.destroy).toHaveBeenCalledOnce();
    expect(release).not.toHaveBeenCalled();
    response.emit('close');
    response.emit('finish');
    expect(release).toHaveBeenCalledOnce();
    expect(vi.getTimerCount()).toBe(0);
  });

  it('also closes the pending connection for an unassigned response', () => {
    vi.useFakeTimers();
    const response = pending();
    Object.assign(response, { socket: null });
    response.destroy.mockImplementation(() => response.emit('close'));
    const release = vi.fn();
    releaseAfterDrain(response as unknown as Response, release);
    vi.advanceTimersByTime(15_000);
    expect(response.req.socket.destroy).toHaveBeenCalledOnce();
    expect(release).toHaveBeenCalledOnce();
  });

  it.each([{ writableFinished: true }, { destroyed: true }, { closed: true },
    { writableEnded: false, headersSent: false }])('returns an idle reservation immediately, %o', state => {
    vi.useFakeTimers();
    const response = Object.assign(pending(), state);
    const release = vi.fn();
    releaseAfterDrain(response as unknown as Response, release);
    expect(release).toHaveBeenCalledOnce();
    expect(vi.getTimerCount()).toBe(0);
  });
});
