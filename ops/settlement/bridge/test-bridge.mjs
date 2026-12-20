// Disposable loopback endpoints only. No real token, worker, RPC, or prover.
import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import { once } from 'node:events';
import fs from 'node:fs';
import http from 'node:http';
import { test } from 'node:test';
import express from 'express';
import { getAddressDecoder } from '@solana/kit';
import { ghostEngineRouter } from './build/server/src/ghost-engine.js';
import { loopbackDoors } from './build/server/src/loopback.js';
import { RateLimiter } from './build/server/src/http.js';

const base = 'http://127.0.0.1:9710';
const mint = 'ab'.repeat(32);
const token = randomBytes(32).toString('hex');
process.env.GHOST_MINT = getAddressDecoder().decode(Buffer.from(mint, 'hex'));
process.env.GHOST_ENGINE_PROGRAM = 'DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp';

async function local(t, handler) {
  const server = http.createServer(handler).listen(0, '127.0.0.1');
  t.after(() => server.close());
  await once(server, 'listening');
  return server.address().port;
}

function secret(t) {
  const dir = fs.mkdtempSync('./test-');
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
  const file = dir + '/door';
  fs.writeFileSync(file, token + '\n', { mode: 0o400 });
  const stat = fs.lstatSync, open = fs.openSync;
  t.mock.method(fs, 'lstatSync', path => path === '/run'
    ? { uid: 0, mode: 0o755, isDirectory: () => true } : stat(dir));
  t.mock.method(fs, 'statfsSync', () => ({ type: 0x01021994 }));
  t.mock.method(fs, 'openSync', (path, flags, mode) => {
    if (path === file) return open(file, flags, mode);
    assert.equal(path, '/run/ghost-bridge/door');
    return open(file, flags);
  });
  return file;
}

test('disconnected by default, rejects remote or malformed destinations and unsafe files', async t => {
  const file = secret(t);
  for (const url of [base + '/', base + '?x', base + '@example.invalid', 'http://localhost:9710',
      'http://127.0.0.1:9711', 'https://example.invalid']) assert.equal(loopbackDoors(url), undefined);
  const app = express();
  app.use(ghostEngineRouter(undefined, new RateLimiter()));
  const port = await local(t, app);
  assert.equal((await fetch('http://127.0.0.1:' + port + '/config')).status, 503);
  assert.ok(loopbackDoors(base));
  fs.chmodSync(file, 0o644);
  assert.equal(loopbackDoors(base), undefined);
  fs.chmodSync(file, 0o600);
  fs.linkSync(file, file + '.link');
  assert.equal(loopbackDoors(base), undefined);
  fs.unlinkSync(file);
  fs.symlinkSync('door.link', file);
  assert.equal(loopbackDoors(base), undefined);
  fs.unlinkSync(file);
  for (const bad of [token + '\n\n', '0'.repeat(64), 'G'.repeat(64)]) {
    fs.writeFileSync(file, bad, { mode: 0o600 });
    assert.equal(loopbackDoors(base), undefined);
  }
});

test('five authenticated routes only, bounded replies, no forwarding or retries', async t => {
  secret(t);
  const seen = [];
  const worker = await local(t, async (req, res) => {
    assert.equal(req.method, 'POST');
    assert.equal(req.headers.host, '127.0.0.1:9710');
    assert.ok(req.headers.authorization === 'Bearer ' + token);
    let body = '';
    for await (const chunk of req) body += chunk;
    assert.equal(Number(req.headers['content-length']), Buffer.byteLength(body));
    seen.push(req.url);
    const answers = {
      '/market': { said: 'NO-MARKET', why: 'not_open' },
      '/quote': { said: 'NO-QUOTE', why: 'too_small' },
      '/register': { said: 'REGISTERED', orders_read: '3' },
      '/claim': { said: 'QUEUED' },
      '/opening': { said: 'NOT-READY', why: 'the_market_is_open' },
    };
    if (seen.length === 6) return res.writeHead(307, { location: base + '/work' }).end();
    const text = JSON.stringify(seen.length === 7 ? { said: 'NOT-READY', why: token }
      : seen.length === 8 ? { said: 'NOT-READY', why: 'x'.repeat(16384) } : answers[req.url]);
    res.writeHead(200, { 'content-type': 'application/json', 'content-length': text.length }).end(text);
  });
  const original = http.request;
  t.mock.method(http, 'request', (opts, callback) => {
    assert.equal(opts.host, '127.0.0.1');
    assert.equal(opts.port, 9710);
    assert.equal(opts.agent, false);
    assert.ok(opts.signal instanceof AbortSignal);
    return original({ ...opts, port: worker, headers: { ...opts.headers, host: '127.0.0.1:9710' } }, callback);
  });
  const d = loopbackDoors(base);
  assert.ok(d);
  for (const call of [d.status(), d.work(), d.claim(mint, 'platform'), d.market('cd'.repeat(32))])
    await assert.rejects(call, /no answer|did not answer/);
  assert.equal((await d.market(mint)).shown, false);
  assert.equal((await d.quote(mint, 'buy', 1n)).quoted, false);
  assert.equal((await d.register('01'.repeat(99))).ordersRead, 3n);
  assert.equal(await d.claim(mint, 'creator'), 'queued');
  assert.equal((await d.opening(mint)).ready, false);
  assert.deepEqual(seen, ['/market', '/quote', '/register', '/claim', '/opening']);
  const app = express();
  app.use(ghostEngineRouter(base, new RateLimiter()));
  const url = 'http://127.0.0.1:' + await local(t, app);
  for (const path of ['/work', '/status']) assert.equal((await fetch(url + path)).status, 404);
  for (const status of [503, 502, 503]) {
    const reply = await fetch(url + '/opening/' + mint);
    assert.equal(reply.status, status);
    assert.ok(!(await reply.text()).includes(token));
  }
  assert.deepEqual(seen.slice(5), ['/opening', '/opening', '/opening']);
});
