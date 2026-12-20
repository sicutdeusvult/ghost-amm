import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { test } from 'node:test';
import { failure, fixtures, transport } from './hosted.mjs';

const origin = 'https://privacycash.fun';
const endpoint = origin + '/api/helius/v1/spr';
const permit = origin + '/api/proof-ticket';
const ticket = 'ab'.repeat(32);
const stems = ['transfer_ring_1_2', 'transfer_ring_2_4', 'transfer_ring_3_4', 'transfer_eddsa_ring_1_2'];
const route = '/prove/' + stems[0];
const attestation = endpoint + '/attestation?nonce=' + 'f'.repeat(64);

async function session(wire = 'v1', issue = () => Response.json({ ticket }), respond) {
  const calls = [];
  const { guarded, begin } = transport(wire, async (url, init) => {
    calls.push({ url, ...init });
    if (url === permit) return issue();
    if (init.method === 'POST' && respond) return respond();
    return new Response(null, { headers: { 'spr-tee': wire } });
  });
  const policy = wire === 'v1' ? '/tee-policy/mainnet.json' : '/tee-policy/v2/mainnet.json';
  const envelope = { 'spr-tee': wire, 'spr-tee-enc': 'a'.repeat(wire === 'v1' ? 64 : 2240) };
  assert.throws(() => begin(stems[0] + '.key'));
  await guarded('https://d3gbdb0egjwcw9.cloudfront.net' + policy);
  await guarded(attestation, { headers: wire === 'v1' ? {} : { 'spr-tee': wire } });
  await guarded(endpoint + '/proving-keys', {
    headers: { ...envelope, 'spr-tee-ciphertext': 'aa'.repeat(16) },
  });
  assert.deepEqual(calls.map(c => c.url), [
    origin + '/api/tee-policy' + policy, attestation, endpoint + '/proving-keys',
  ]);
  const headers = { ...envelope, 'content-type': 'application/octet-stream', 'x-sync': 'true' };
  const post = { method: 'POST', headers, body: new Uint8Array(32).fill(7) };
  return { calls, guarded, begin, post };
}

test('only the pinned fixture bytes and wire versions are accepted', () => {
  assert.throws(() => fixtures(() => Buffer.from('{}')));
  assert.throws(() => transport('v3', assert.fail));
});

test('preflight rejects alternate policy, malformed challenge and plaintext catalog', async () => {
  const calls = [];
  const { guarded, begin } = transport('v2', async url => calls.push(url));
  const policy = 'https://d3gbdb0egjwcw9.cloudfront.net/tee-policy/';
  await assert.rejects(guarded(policy + 'mainnet.json'));
  await guarded(policy + 'v2/mainnet.json');
  const headers = { 'spr-tee': 'v2' };
  await assert.rejects(guarded(attestation));
  await assert.rejects(guarded(attestation.slice(0, -1), { headers }));
  await guarded(attestation, { headers });
  await assert.rejects(guarded(endpoint + '/proving-keys', { headers }));
  assert.throws(() => begin(stems[0] + '.key'));
  assert.equal(calls.length, 2);
});

for (const wire of ['v1', 'v2']) {
  test(wire + ' binds each permit to the exact route and immutable ciphertext', async () => {
    const { guarded, begin, calls, post } = await session(wire);
    for (const stem of stems) {
      const row = begin(stem + '.key');
      const path = '/prove/' + stem;
      const body = Buffer.from(post.body);
      const sending = guarded(endpoint + path, post);
      post.body[0]++; // The caller can reuse its buffer while the permit is pending.
      await assert.rejects(guarded(endpoint + path, post));
      await sending;
      const [request, dispatch] = calls.slice(-2);
      assert.equal(request.url, permit);
      assert.equal(request.method, 'POST');
      assert.deepEqual(request.headers, { 'content-type': 'application/json' });
      assert.deepEqual(JSON.parse(request.body), {
        route: path, digest: createHash('sha256').update(body).digest('hex'),
      });
      assert.equal(dispatch.url, endpoint + path);
      assert.equal(dispatch.method, 'POST');
      assert.deepEqual(Object.fromEntries(dispatch.headers), { ...post.headers, 'x-proof-ticket': ticket });
      assert.deepEqual(dispatch.body, body);
      assert.equal(row.route, path);
      assert.ok(row.dispatched && row.wire_header && row.http === 200 && row.permit_http === 200);
      assert.throws(() => begin(stem + '.key'));
      await assert.rejects(guarded(endpoint + path, post));
    }
    assert.equal(calls.length, 3 + 2 * stems.length);
    for (const call of calls) {
      assert.equal(call.redirect, 'error');
      assert.equal(call.credentials, 'omit');
      assert.equal(call.cache, 'no-store');
    }
  });
}

test('refuses alternate destinations, re-attestation, queue, poll and malformed envelopes', async () => {
  const { begin, guarded, post, calls } = await session();
  assert.throws(() => begin('transfer_ring_1_4.key'));
  begin(stems[0] + '.key');
  await assert.rejects(guarded(attestation));
  await assert.rejects(guarded(endpoint + route + '/status?jobId=test'));
  for (const url of ['https://other.invalid' + route, endpoint + route + '?a=1',
    endpoint + route + '/indexed', endpoint + '/prove/' + stems[1]]) {
    await assert.rejects(guarded(url, post));
  }
  for (const change of [{ 'x-async': 'true' }, { 'x-sync': 'false' }, { 'spr-tee': 'v2' },
    { 'spr-tee-enc': '0'.repeat(64) }, { 'spr-tee-enc': 'a'.repeat(2240) },
    { 'content-type': 'application/json' }, { authorization: 'unexpected' }]) {
    await assert.rejects(guarded(endpoint + route, { ...post, headers: { ...post.headers, ...change } }));
  }
  for (const body of ['plaintext', new Uint8Array(16), new Uint8Array((1 << 20) + 1)]) {
    await assert.rejects(guarded(endpoint + route, { ...post, body }));
  }
  assert.equal(calls.length, 3);
});

test('denied or malformed permits never dispatch and cannot be retried', async () => {
  for (const reply of [new Response(null, { status: 429 }), Response.json({ ticket }, { status: 202 }),
    Response.json({ ticket: 'short' }),
    Response.json({ ticket: 'g'.repeat(64) }), new Response('{')]) {
    const { begin, guarded, post, calls } = await session('v1', () => reply);
    const row = begin(stems[0] + '.key');
    await assert.rejects(guarded(endpoint + route, post));
    assert.equal(row.permit_http, reply.status);
    assert.equal(failure(row), 'not_dispatched');
    await assert.rejects(guarded(endpoint + route, post));
    assert.equal(calls.length, 4);
  }
});

test('transport errors and unencrypted failures cannot establish an enclave refusal', async () => {
  const refusal = { code: 'CLIENT_PROVER_HTTP', details: {
    method: 'prove', status: 404, reason: 'proving_key_not_served: private text',
  } };
  for (const [response, outcome] of [
    [() => { throw Error('lost response'); }, 'transport_failed'],
    [() => new Response(null, { status: 404 }), 'no_encrypted_reply'],
    [() => new Response(null, { status: 429, headers: { 'spr-tee': 'v2' } }), 'no_encrypted_reply'],
    [() => new Response(null, { status: 404, headers: { 'spr-tee': 'v1' } }), 'proving_key_not_served'],
  ]) {
    const { begin, guarded, post, calls } = await session('v1', undefined, response);
    const row = begin(stems[0] + '.key');
    const pending = guarded(endpoint + route, post);
    if (outcome === 'transport_failed') await assert.rejects(pending, /lost response/);
    else await pending;
    assert.equal(failure(row, refusal), outcome);
    assert.equal(row.encrypted_status, row.wire_header ? 404 : undefined);
    assert.ok(!JSON.stringify(row).includes('private text'));
    await assert.rejects(guarded(endpoint + route, post));
    assert.equal(calls.length, 5);
  }
});

test('classifies authenticated errors without copying provider messages', () => {
  const row = { dispatched: true, http: 200, wire_header: true };
  const classify = reason => failure(row, {
    code: 'CLIENT_PROVER_HTTP', details: { method: 'prove', status: 400, reason },
  });
  assert.equal(classify('proving_key_mismatch: private text'), 'proving_key_mismatch');
  assert.equal(classify('unknown: private text'), 'encrypted_refusal');
  assert.equal(failure(row, { code: 'CLIENT_PROVING_KEY_MISMATCH' }), 'wrong_proving_key');
  assert.equal(failure(row, { code: 'CLIENT_PROVER_TEE_ENCRYPTION' }), 'invalid_reply');
  assert.ok(!JSON.stringify(row).includes('private text'));
});
