import type { Request, Response as ClientResponse } from 'express';
import { describe, expect, it } from 'vitest';
import { sendRelayOutput } from '../server/src/relay-output.js';

const spr = '/helius/v1/spr';
const prove = spr + '/prove/transfer_ring_1_2';
const json = { 'content-type': 'application/json' };

// Supply only synthetic responses. The handler never starts a browser or contacts a provider.
async function reply(path: string, upstream: Response, headers: Record<string, string> = {}, body?: unknown) {
  const request = {
    method: path === prove || body ? 'POST' : 'GET', path, body,
    get: (name: string) => headers[name],
  } as unknown as Request;
  const out = new Headers({ 'strict-transport-security': 'max-age=31536000' });
  let status = 0;
  let bytes = Buffer.alloc(0);
  const response = {
    setHeader(name: string, value: string) { out.set(name, value); },
    status(code: number) { status = code; return this; },
    end(data: Buffer | string) { bytes = Buffer.from(data); },
  } as unknown as ClientResponse;
  const delivered = sendRelayOutput(request, response, upstream, Buffer.from(await upstream.arrayBuffer()));
  return { headers: out, status, bytes, delivered };
}

describe('relay output contract', () => {
  it('sets only local browser protections and retains the original HTTPS policy', async () => {
    const { headers, bytes, status } = await reply(spr + '/health', Response.json({ status: 'ok', circuits: [] }, {
      headers: {
        'strict-transport-security': 'max-age=0', 'content-security-policy': 'default-src *',
        'set-cookie': 'upstream=1', 'access-control-allow-origin': '*', 'x-frame-options': 'SAMEORIGIN',
        'service-worker-allowed': '/', 'refresh': '10', 'location': '/test', 'x-provider': 'opaque',
      },
    }));
    expect(status).toBe(200);
    expect(JSON.parse(bytes.toString())).toEqual({ status: 'ok', circuits: [] });
    expect(headers.get('content-type')).toBe('application/json; charset=utf-8');
    expect(headers.get('content-disposition')).toBe('attachment');
    expect(headers.get('x-content-type-options')).toBe('nosniff');
    expect(headers.get('x-frame-options')).toBe('DENY');
    expect(headers.get('content-security-policy')).toContain("default-src 'none'");
    expect(headers.get('content-security-policy')).toContain('sandbox');
    expect(headers.get('strict-transport-security')).toBe('max-age=31536000');
    expect(headers.get('cross-origin-resource-policy')).toBe('same-origin');
    expect(headers.get('cache-control')).toBe('no-store');
    for (const name of ['set-cookie', 'access-control-allow-origin', 'service-worker-allowed', 'refresh', 'location', 'x-provider']) {
      expect(headers.has(name)).toBe(false);
    }
  });

  it.each(['text/html', 'application/javascript', 'image/svg+xml', 'application/json'])('refuses malformed %s documents', async type => {
    const { status, bytes } = await reply(spr + '/proving-keys', new Response('invalid-document', { headers: { 'content-type': type } }));
    expect(status).toBe(502);
    expect(bytes.toString()).not.toContain('invalid-document');
  });

  it('checks status codes and route envelopes before sending anything', async () => {
    expect((await reply(spr + '/health', new Response(null, { status: 302 }))).status).toBe(502);
    expect((await reply(spr + '/health', Response.json({ keys: [] }))).status).toBe(502);
    expect((await reply('/tee-policy/tee-policy/mainnet.json', Response.json({ release: {}, freshness: {} }))).status).toBe(502);
    expect((await reply(spr + '/attestation', Response.json({ platform: 'aws-nitro' }))).status).toBe(502);
    const artifact = { format: 'gnark', sha256: '01'.repeat(32), size: 1024, url: 'https://example.test/key' };
    const catalog = { keys: [{ name: 'transfer_ring_1_2.key', artifacts: [artifact] }] };
    expect((await reply(spr + '/proving-keys', Response.json(catalog))).status).toBe(200);
  });

  it('allows reordered RPC batches and preserves exact large integers from both RPCs', async () => {
    const raw = '{"jsonrpc":"2.0","id":1,"result":{"amount":18446744073709551615,"label":"<value>"}}';
    const error = { jsonrpc: '2.0', id: 2, error: { code: -32600, message: 'invalid' } };
    const batch = '[' + JSON.stringify(error) + ',' + raw + ']';
    const answers = [
      await reply('/helius', new Response(batch, { headers: json }), {}, [{ id: 1 }, { id: 2 }]),
      await reply(spr + '/getUserRecords', new Response(raw, { headers: json }), {}, Buffer.from('{}')),
    ];
    for (const result of answers) {
      expect(result.status).toBe(200);
      expect(result.bytes.toString()).toContain('"amount":18446744073709551615');
      expect(result.bytes.toString()).not.toContain('<value>');
    }
    expect((await reply('/helius', Response.json(error), {}, { id: 1 })).status).toBe(502);
    expect((await reply('/helius', Response.json([error, error]), {}, [{ id: 1 }, { id: 2 }])).status).toBe(502);
    expect((await reply('/helius', Response.json({ ...error, result: 3 }), {}, { id: 2 })).status).toBe(502);
  });

  it.each(['v1', 'v2'])('keeps %s attestation JSON and ciphertext separated', async version => {
    const size = version === 'v1' ? 32 : 1216;
    const attestation = { platform: 'aws-nitro', evidence: { document: 'f011' }, hpke_public_key: 'ce'.repeat(size), gpu: null };
    expect((await reply(spr + '/attestation', Response.json(attestation), { 'spr-tee': version })).status).toBe(200);
    const packet = new Uint8Array(53).fill(7);
    const tee = { 'spr-tee': version, 'spr-tee-enc': 'aa'.repeat(32), 'spr-tee-ciphertext': 'ab'.repeat(16) };
    const sealed = (status: number) => new Response(packet, { status, headers: { 'spr-tee': version, 'content-type': 'application/octet-stream' } });
    for (const path of [prove, prove + '/status', spr + '/health', spr + '/proving-keys']) {
      const result = await reply(path, sealed(200), tee);
      expect(result.delivered).toBe(path === prove);
      expect(result.headers.get('spr-tee')).toBe(version);
      expect(result.headers.get('content-type')).toBe('application/octet-stream');
      expect(result.bytes).toEqual(Buffer.from(packet));
    }
    expect((await reply(prove, sealed(202), tee)).delivered).toBe(true);
    const refused = await reply(prove, sealed(400), tee);
    expect(refused.bytes).toEqual(Buffer.from(packet));
    expect(refused.delivered).toBe(false);
    expect((await reply(prove, sealed(200), { 'spr-tee': 'wrong' })).status).toBe(502);
    expect((await reply(prove, new Response(packet), tee)).status).toBe(502);
    expect((await reply(prove, new Response(packet.slice(0, 29), { headers: tee }), tee)).status).toBe(502);
    expect((await reply(prove, new Response(packet, { headers: { ...tee, 'content-type': 'text/html' } }), tee)).status).toBe(502);
  });

  it('preserves the retry and re-attestation signals without upstream error text', async () => {
    const body = { code: 'tee_decryption_failed', message: 'provider detail' };
    const retry = await reply(prove, Response.json(body, { status: 400 }), { 'spr-tee': 'v2' });
    expect(JSON.parse(retry.bytes.toString())).toEqual({ code: body.code });
    const error = await reply(spr + '/attestation', new Response('provider detail', { status: 429, headers: { 'retry-after': '2' } }));
    expect(error.status).toBe(429);
    expect(error.headers.get('retry-after')).toBe('2');
    expect(error.bytes.toString()).not.toContain('provider detail');
  });
});
