import type { Request, Response } from 'express';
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

class Capacity {
  constructor(
    private readonly total: number,
    private readonly perClient: number,
    private readonly maxBytes: number,
    private readonly maxClientBytes = maxBytes,
  ) {}

  readonly #clients = new Map<string, Allocation>();
  #active = 0;
  #bytes = 0;

  acquire(ip: string, limit: number): (() => void) | undefined {
    const current = this.#clients.get(ip) ?? { count: 0, bytes: 0 };
    if (!Number.isSafeInteger(limit) || limit < 0 ||
        this.#active >= this.total || this.#bytes + limit > this.maxBytes ||
        current.count >= this.perClient || current.bytes + limit > this.maxClientBytes) return;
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
}

// Allocate one bounded buffer, including for chunked input. Do not retain an
// array of arbitrary numbers of chunks or wait for the sender to drain an error.
function readBody(request: Request, response: Response, bound: number, timeout: number): Promise<Buffer | 400 | 408 | 413> {
  const deadline = performance.now() + timeout;
  return new Promise(resolve => {
    const bytes = Buffer.alloc(bound);
    let offset = 0;
    const timer = setTimeout(expired, timeout);
    timer.unref();
    function finish(result: Buffer | 400 | 408 | 413) {
      clearTimeout(timer);
      request.off('data', data);
      request.off('end', end);
      request.off('aborted', aborted);
      request.off('error', aborted);
      response.off('close', aborted);
      resolve(result);
    }
    function aborted() { finish(400); }
    function expired() {
      finish(408);
      request.destroy();
    }
    function data(chunk: Buffer) {
      if (performance.now() >= deadline) return expired();
      if (!Buffer.isBuffer(chunk) || chunk.length > bound - offset) {
        request.pause();
        return finish(413);
      }
      offset += chunk.copy(bytes, offset);
    }
    function end() {
      if (performance.now() >= deadline) return expired();
      if (!request.complete || (request.get('content-length') !== undefined && offset !== bound)) return aborted();
      finish(bytes.subarray(0, offset));
    }
    request.once('aborted', aborted);
    request.once('error', aborted);
    response.once('close', aborted);
    request.once('end', end);
    request.on('data', data);
    if (request.aborted || response.destroyed) aborted();
  });
}

export class SprAdmission {
  // At most 32 MiB of request payload buffers per process. Uploads and
  // dispatched bodies have independent capacity. A partial body never
  // takes a dispatch slot. No unbounded queue of waiting requests.
  readonly #proofUploads = new Capacity(8, 2, 16 * MiB, 4 * MiB);
  readonly #indexUploads = new Capacity(12, 2, 12 * 128 * KiB);
  readonly #proofs = new Capacity(8, 2, 14 * MiB);
  readonly #index = new Capacity(4, 2, 4 * 128 * KiB);
  readonly #reads = new Capacity(4, 2, 0);
  readonly #dispatch = new Capacity(16, 6, 32 * MiB, 8 * MiB);

  acquire(ip: string, limit: number) {
    return this.#dispatch.acquire(ip, limit);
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
    const ip = clientIp(request);
    const busy = () => refuse(429, 'SPR_BUSY', 'Rings capacity unavailable. Try again shortly.');
    const bound = request.get('content-length') === undefined ? limit : length;
    let body: Buffer | undefined;
    if (post) {
      const upload = (proof ? this.#proofUploads : this.#indexUploads).acquire(ip, bound);
      if (!upload) return busy();
      try {
        const input = await readBody(request, response, bound, proof ? 10_000 : 5_000);
        if (input === 408 || response.destroyed || request.aborted) return;
        if (typeof input === 'number') return refuse(input, 'SPR_BODY', 'Cannot read this Rings request.');
        body = input;
      } finally {
        upload();
      }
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
    }

    // No await between relinquishing the upload and charging its entire
    // backing allocation (including unused chunked space) to dispatch.
    const lane = !post ? this.#reads : proof ? this.#proofs : this.#index;
    const giveBack = lane.acquire(ip, bound);
    if (!giveBack) return busy();
    const shared = this.acquire(ip, bound);
    if (!shared) {
      giveBack();
      return busy();
    }
    const release = () => {
      response.off('finish', release);
      response.off('close', release);
      giveBack();
      shared();
    };
    try {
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
