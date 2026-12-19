import type { RequestHandler } from 'express';
import { clientIp, sendError, type RateLimiter } from './http.js';
import { Capacity, readBody } from './spr-admission.js';

/** Charge before attaching a data listener. Each route owns a separate upload
 * pool. An unfinished JSON body never enters the upstream dispatch pool. */
export function relayJson(kind: 'rpc' | 'ticket', limiter: RateLimiter): RequestHandler {
  const max = kind === 'rpc' ? 256 * 1024 : 1024;
  const pool = new Capacity(24, 4, max * 24);
  return async (request, response, next) => {
    const reject = (status: number, code: string) => {
      if (response.destroyed) return;
      if (!request.complete) response.setHeader('connection', 'close');
      sendError(response, status, code, 'Relay request was not accepted.');
    };
    const ip = clientIp(request);
    if (!limiter.take(kind + ':' + ip, 600, 60_000)) return reject(429, 'RATE_LIMITED');
    if ((request.get('content-encoding') ?? 'identity').toLowerCase() !== 'identity' ||
        (kind === 'ticket' && !request.is('application/json'))) return reject(415, 'JSON_ENCODING');
    const raw = request.get('content-length');
    const length = raw === undefined ? max : Number(raw);
    if (!Number.isSafeInteger(length) || length < 1 || length > max) return reject(length > max ? 413 : 400, 'JSON_SIZE');
    const release = pool.acquire(ip, length);
    if (!release) return reject(503, 'JSON_BUSY');
    try {
      const body = await readBody(request, response, length, 5000);
      if (typeof body === 'number') return reject(body, 'JSON_UPLOAD');
      if (response.destroyed) return;
      try {
        const value: unknown = JSON.parse(new TextDecoder('utf-8', { fatal: true }).decode(body));
        if (!value || typeof value !== 'object') return reject(400, 'BAD_REQUEST');
        request.body = value;
      } catch {
        return reject(400, 'BAD_REQUEST');
      }
    } finally {
      release();
    }
    next();
  };
}
