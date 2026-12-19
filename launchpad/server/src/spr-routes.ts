import { PROVING_KEY_SHA256S } from '@heliuslabs/spr/internal';
import type { Request } from 'express';

const prefix = '/helius/v1/spr';
const reads = new Map(['/health', '/proving-keys', '/attestation'].map(route => [route, route]));
const writes = new Map([
  '/getEncryptedUtxosByTags', '/getShieldedTransactionsByTags', '/getShieldedTransactionsByNullifiers',
  '/getShieldedTransactionsBySignature', '/getMerkleProofs', '/getNonInclusionProofs', '/getUserRecords',
].map(route => [route, route]));
const polls = new Map<string, string>();
for (const name of Object.keys(PROVING_KEY_SHA256S)) {
  if (!/^(?:transfer|merge)_[a-z0-9_]{1,80}\.key$/.test(name)) continue;
  const route = '/prove/' + name.slice(0, -4);
  writes.set(route, route);
  writes.set(route + '/indexed', route + '/indexed');
  polls.set(route + '/status', route + '/status');
}

function encryptedRead(request: Request) {
  const version = request.get('spr-tee');
  const enc = request.get('spr-tee-enc') ?? '';
  const ciphertext = request.get('spr-tee-ciphertext') ?? '';
  return enc.length === (version === 'v1' ? 64 : version === 'v2' ? 2240 : -1) &&
    /^[a-f0-9]+$/.test(enc) && !/^0+$/.test(enc) && /^(?:[a-f0-9]{2}){16,4096}$/.test(ciphertext);
}

type Target = { path: string; param?: ['nonce' | 'jobId', string] };

/** Only the exact SDK URL is valid. The TEE authenticates the query bytes. */
export function sprTarget(request: Request): Target | undefined {
  if (!request.path.startsWith(prefix + '/')) return;
  const raw = request.path.slice(prefix.length);
  const query = request.url.slice(request.path.length);
  if (request.method === 'POST') {
    const path = writes.get(raw);
    return path && !query ? { path } : undefined;
  }
  if (request.method !== 'GET' || request.get('x-sync') || request.get('x-async')) return;
  const path = reads.get(raw) ?? polls.get(raw);
  if (!path) return;
  const hasEnvelope = request.get('spr-tee-enc') !== undefined || request.get('spr-tee-ciphertext') !== undefined;
  if (path === '/attestation') {
    const nonce = /^\?nonce=([a-f0-9]{64})$/.exec(query)?.[1];
    if (hasEnvelope || !nonce || ![undefined, 'v1', 'v2'].includes(request.get('spr-tee'))) return;
    return { path, param: ['nonce', nonce] };
  }
  if (polls.has(path)) {
    const job = /^\?jobId=([A-Za-z0-9_-]{1,256})$/.exec(query)?.[1];
    return job && encryptedRead(request) ? { path, param: ['jobId', job] } : undefined;
  }
  if (query || ((hasEnvelope || request.get('spr-tee') !== undefined) && !encryptedRead(request))) return;
  return { path };
}

// The relay cannot read the job ID inside the enclave reply. Limit encrypted
// polling to the same client, wire and circuit after accepted async delivery.
// The service remains responsible for authenticating a specific job.
export class SprPolls {
  readonly #active = new Map<string, number>();
  remember(ip: string, version: string, proofPath: string) {
    const now = Date.now();
    const key = [ip, version, proofPath.replace(/\/indexed$/, '') + '/status'].join('|');
    if (this.#active.size >= 4096) {
      for (const [k, until] of this.#active) if (until <= now) this.#active.delete(k);
    }
    if (this.#active.size < 4096 || this.#active.has(key)) this.#active.set(key, now + 1_200_000);
  }

  allowed(ip: string, version: string, statusPath: string) {
    return (this.#active.get([ip, version, statusPath].join('|')) ?? 0) > Date.now();
  }
}
