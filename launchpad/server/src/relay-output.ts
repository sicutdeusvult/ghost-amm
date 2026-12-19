import type { Request, Response } from 'express';

type RecordValue = Record<string, unknown>;
const record = (value: unknown): value is RecordValue =>
  typeof value === 'object' && value !== null && !Array.isArray(value);
const hex = (value: unknown, length?: number): boolean =>
  typeof value === 'string' && value.length > 0 && value.length % 2 === 0 &&
  (length === undefined || value.length === length) && /^[a-f0-9]+$/i.test(value);

function signedPart(value: unknown): boolean {
  return record(value) && hex(value.payload) && Array.isArray(value.signatures) &&
    value.signatures.every(entry => record(entry) && hex(entry.public_key, 64) && hex(entry.signature, 128));
}

function rpcAnswer(value: unknown): value is RecordValue {
  if (!record(value) || value.jsonrpc !== '2.0' ||
      !(value.id === null || typeof value.id === 'string' || Number.isSafeInteger(value.id))) return false;
  if (Object.hasOwn(value, 'result')) return !Object.hasOwn(value, 'error');
  return record(value.error) && Number.isSafeInteger(value.error.code) && typeof value.error.message === 'string';
}

function matchesCalls(body: unknown, value: unknown): boolean {
  if (Array.isArray(body) !== Array.isArray(value)) return false;
  const calls = Array.isArray(body) ? body : [body];
  const replies = Array.isArray(value) ? value : [value];
  if (!calls.length || calls.length > 40 || calls.length !== replies.length) return false;
  const ids = calls.map(call => record(call) ? call.id : undefined);
  for (const reply of replies) {
    if (!rpcAnswer(reply)) return false;
    const index = ids.indexOf(reply.id);
    if (index < 0) return false;
    ids.splice(index, 1);
  }
  return true;
}

/** Validate the outer envelope. The SDK still verifies signatures, policy and nonce. */
function validJson(request: Request, value: unknown): boolean {
  const path = request.path;
  if (path === '/helius') return matchesCalls(request.body, value);
  if (!record(value)) return false;
  if (/^\/tee-policy\/tee-policy\/(?:v2\/)?mainnet\.json$/.test(path)) {
    return signedPart(value.release) && signedPart(value.freshness);
  }
  if (path === '/helius/v1/spr/attestation') {
    return value.platform === 'aws-nitro' && record(value.evidence) && hex(value.evidence.document) &&
      hex(value.hpke_public_key, request.get('spr-tee') === 'v2' ? 2432 : 64);
  }
  if (path === '/helius/v1/spr/health') {
    return typeof value.status === 'string' && (value.circuits === undefined ||
      (Array.isArray(value.circuits) && value.circuits.every(item => typeof item === 'string')));
  }
  if (path === '/helius/v1/spr/proving-keys') {
    return Array.isArray(value.keys) && value.keys.every(key =>
      record(key) && typeof key.name === 'string' && Array.isArray(key.artifacts) &&
      key.artifacts.every(item => record(item) && typeof item.format === 'string' &&
        hex(item.sha256, 64) && Number.isSafeInteger(item.size)));
  }
  return request.method === 'POST' && path.startsWith('/helius/v1/spr/get') && rpcAnswer(value);
}

// Keep Solana u64 values exact when reserializing. Only the parser's original
// numeric token may become raw JSON. No user-supplied strings are treated as code.
function decode(bytes: Buffer): unknown {
  const text = new TextDecoder('utf-8', { fatal: true }).decode(bytes);
  if (!/\d{16}/.test(text)) return JSON.parse(text);
  return JSON.parse(text, (_: string, value: unknown, context?: { source: string }) => {
    if (typeof value !== 'number' || Number.isSafeInteger(value)) return value;
    if (!context?.source) throw new Error('Missing numeric source');
    return (JSON as JSON & { rawJSON(source: string): unknown }).rawJSON(context.source);
  });
}

function json(response: Response, status: number, value: unknown) {
  const text = JSON.stringify(value).replace(/[<>&]/g, c => '\\u00' + c.charCodeAt(0).toString(16));
  response.setHeader('content-type', 'application/json; charset=utf-8');
  response.status(status).end(text);
  return false;
}

/** No provider controls the wallet origin's media type, cookies, navigation or policy. */
export function sendRelayOutput(request: Request, response: Response, result: globalThis.Response, bytes: Buffer): boolean {
  response.setHeader('cache-control', 'no-store');
  response.setHeader('x-content-type-options', 'nosniff');
  response.setHeader('x-frame-options', 'DENY');
  response.setHeader('content-security-policy', "default-src 'none'; base-uri 'none'; frame-ancestors 'none'; form-action 'none'; sandbox");
  response.setHeader('cross-origin-resource-policy', 'same-origin');
  response.setHeader('content-disposition', 'attachment');
  const fail = (status = 502) => json(response, status, { error: { code: 'UPSTREAM', message: 'Provider request failed.' } });
  const { status, headers } = result;
  const proof = request.path.startsWith('/helius/v1/spr/prove/');
  const encrypted = proof || (['/helius/v1/spr/health', '/helius/v1/spr/proving-keys'].includes(request.path) &&
    !!request.get('spr-tee-enc') && !!request.get('spr-tee-ciphertext'));
  const version = request.get('spr-tee');
  const error = status >= 400 && status <= 599;
  const media = headers.get('content-type')?.split(';')[0]?.trim().toLowerCase();
  if (result.redirected || (!error && status !== 200 && !(proof && status === 202))) return fail();
  if (encrypted && headers.has('spr-tee')) {
    if ((version !== 'v1' && version !== 'v2') || headers.get('spr-tee') !== version ||
        bytes.length < 30 || (media && media !== 'application/octet-stream')) return fail();
    // Ciphertext includes its own authenticated status. Only the SDK can open it.
    response.setHeader('spr-tee', version);
    response.setHeader('content-type', 'application/octet-stream');
    response.status(status).end(bytes);
    return proof && request.method === 'POST' && !error;
  }
  if (error) {
    const retry = headers.get('retry-after');
    if ((status === 429 || status === 503) && retry && /^\d{1,5}$/.test(retry)) response.setHeader('retry-after', retry);
    // Preserve the one explicit SDK re-attestation signal, never arbitrary provider text.
    if (status === 400 && encrypted && bytes.length <= 4096) {
      try {
        const value = decode(bytes);
        if (record(value) && value.code === 'tee_decryption_failed') return json(response, 400, { code: value.code });
      } catch { /* ordinary upstream failure */ }
    }
    return fail(status);
  }
  if (encrypted || media !== 'application/json') return fail();
  try {
    const value = decode(bytes);
    if (validJson(request, value)) return json(response, status, value);
  } catch { /* invalid or unrepresentable response */ }
  return fail();
}
