import express, { type Request, type Response } from 'express';
import { clientIp, sendError } from './http.js';
import type { ProofBudget } from './proof-budget.js';

const KiB = 1024;
const MiB = KiB * KiB;
const PROOF = 4 * MiB;
// Both locked SDKs post one JSON-RPC call to /<method>. Indexer reads
// never need the proof parser. Reserve the entire limit even for chunked input.
const INDEXER = new Map([
  ['/getEncryptedUtxosByTags', 128 * KiB],
  ['/getShieldedTransactionsByTags', 128 * KiB],
  ['/getShieldedTransactionsByNullifiers', 128 * KiB],
  ['/getShieldedTransactionsBySignature', 8 * KiB],
  ['/getMerkleProofs', 128 * KiB],
  ['/getNonInclusionProofs', 128 * KiB],
  ['/getUserRecords', 32 * KiB],
]);

type Allocation = { count: number; bytes: number };
type Forward = (body: Buffer | undefined, proof: boolean) => Promise<void>;

/** Per-process reservations cover body parsing, upstream waits and response drain. */
export class SprAdmission {
  readonly #clients = new Map<string, Allocation>();
  #active = 0;
  #bytes = 0;

  acquire(ip: string, limit: number): (() => void) | undefined {
    const current = this.#clients.get(ip) ?? { count: 0, bytes: 0 };
    if (!Number.isSafeInteger(limit) || limit < 0 ||
        this.#active >= 16 || this.#bytes + limit > 32 * MiB ||
        current.count >= 6 || current.bytes + limit > 8 * MiB) return;
    this.#active++;
    this.#bytes += limit;
    current.count++;
    current.bytes += limit;
    this.#clients.set(ip, current);
    let held = true;
    return () => {
      if (!held) return;
      held = false;
      this.#active--;
      this.#bytes -= limit;
      current.bytes -= limit;
      if (--current.count === 0) this.#clients.delete(ip);
    };
  }

  async handle(request: Request, response: Response, route: string, budget: ProofBudget, forward: Forward) {
    const post = request.method === 'POST';
    const proof = post && /^\/prove(?:\/|$)/i.test(route);
    const length = Number(request.get('content-length') ?? '0');
    const refuse = (status: number, code: string, message: string) => {
      if (response.destroyed) return;
      if (!request.complete) response.setHeader('connection', 'close');
      sendError(response, status, code, message);
    };
    if (!post && (length !== 0 || request.get('transfer-encoding'))) {
      return refuse(400, 'UNEXPECTED_BODY', 'Reads do not accept a body.');
    }
    const limit = !post ? 0 : proof ? PROOF : INDEXER.get(route);
    if (limit === undefined) return refuse(404, 'SPR_PATH', 'Unknown Rings operation.');
    if (proof && (!budget.permitted(request, route) || !request.is('application/octet-stream'))) {
      return refuse(403, 'PROOF_TICKET', 'A fresh proof permit and ciphertext are required.');
    }
    if (post && !proof && !request.is('application/json')) {
      return refuse(415, 'INDEXER_JSON', 'Send the indexer request as JSON.');
    }
    if (post && (request.get('content-encoding') ?? 'identity').toLowerCase() !== 'identity') {
      return refuse(415, 'CONTENT_ENCODING', 'Compressed requests are unsupported.');
    }
    if (!Number.isSafeInteger(length) || length < 0 || length > limit) {
      return refuse(413, 'SPR_SIZE', 'Rings request exceeds the operation limit.');
    }
    const release = this.acquire(clientIp(request), limit);
    if (!release) return refuse(429, 'SPR_BUSY', 'Rings capacity unavailable. Try again shortly.');
    try {
      if (!post) return await forward(undefined, false);
      const timer = setTimeout(() => request.destroy(), 30_000);
      timer.unref();
      try {
        await new Promise<void>((resolve, reject) => {
          express.raw({ limit, inflate: false, type: () => true })(request, response, error => {
            if (error) reject(error);
            else resolve();
          });
        });
      } catch (error) {
        const tooLarge = (error as { status?: number })?.status === 413;
        return refuse(tooLarge ? 413 : 400, 'SPR_BODY', 'Cannot read this Rings request.');
      } finally {
        clearTimeout(timer);
      }
      if (response.destroyed || request.aborted) return;
      const body: unknown = request.body;
      if (!Buffer.isBuffer(body) || !body.length) {
        return refuse(proof ? 403 : 400, 'SPR_BODY', 'Missing request body.');
      }
      if (!proof) {
        let call;
        try { call = JSON.parse(body.toString('utf8')); } catch { /* reject below */ }
        if (!call || call.jsonrpc !== '2.0' || call.method !== route.slice(1)) {
          return refuse(400, 'INDEXER_METHOD', 'Expected the matching indexer operation.');
        }
      }
      await forward(body, proof);
    } finally {
      // A disconnect during an upstream call must not free capacity before
      // that call has stopped. A slow response retains the slot until drained.
      if (response.writableFinished || response.destroyed || !response.writableEnded) release();
      else {
        response.once('finish', release);
        response.once('close', release);
      }
    }
  }
}
