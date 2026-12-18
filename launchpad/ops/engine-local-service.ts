/** Real process + real client, with a disposable identity and scripted empty ledger.
 * Requires the pinned SPR prover on loopback. Never point this at an operator's workspace.
 */
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { createHash, randomBytes } from 'node:crypto';
import { once } from 'node:events';
import { appendFile, mkdir, mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { createInterface } from 'node:readline';
import { initializePoseidon, ShieldedKeypair } from '@heliuslabs/spr/keypair';
import { ghostDoors, type GhostDoors } from '../shared/src/ghost-engine/doors.js';

function freshAddress() {
  const keys = ShieldedKeypair.generate();
  try { return Buffer.from(keys.shieldedAddress().toBytes()).toString('hex'); }
  finally { keys.destroy(); }
}

async function main() {
  if (process.argv.length > 3) throw new Error('Expected only the path to the freshly built ghost-service');
  const binary = resolve(process.argv[2] ?? '../engine/host/target/host-check/release/ghost-service');
  await initializePoseidon();
  const platform = freshAddress(), trader = freshAddress();
  const mint = '55'.repeat(32);
  const responses = new Map<string, unknown>([
    ['getSlot', 1], ['getAccountInfo', { context: { slot: 1 }, value: null }], ['getSignaturesForAddress', []],
  ]);
  const seen = new Set<string>();
  let refused = 0;
  const rpc = createServer(async (req, res) => {
    res.setHeader('content-type', 'application/json');
    try {
      let body = '';
      for await (const chunk of req) body += chunk;
      const { id, method } = JSON.parse(body);
      if (req.method !== 'POST' || !responses.has(method)) throw new Error('Unexpected request');
      seen.add(method);
      res.end(JSON.stringify({ jsonrpc: '2.0', id, result: responses.get(method) }));
    } catch {
      refused++;
      res.writeHead(400).end('{}');
    }
  });
  const root = await mkdtemp(join(tmpdir(), 'ghost-smoke-'));
  const work = join(root, 'work'), record = join(work, 'record.bin');
  try {
    rpc.listen(0, '127.0.0.1');
    await once(rpc, 'listening');
    const bound = rpc.address();
    assert(bound && typeof bound === 'object');
    await writeFile(join(root, 'master.txt'), randomBytes(32).toString('hex'), { mode: 0o600, flag: 'wx' });
    await mkdir(join(root, 'market'));
    await mkdir(join(root, 'refund'));
    const args = ['master.txt', platform, 'no-circuit-tool', 'market', 'work', '30000',
      'http://127.0.0.1:' + bound.port, '1', '10', '127.0.0.1:0', '0', '1', '0', '-', 'refund', 'names'];
    let identity: string | undefined;
    // Without a callback startup MUST refuse the damaged first record before opening the HTTP door.
    async function run(check?: (client: GhostDoors) => Promise<void>) {
      const proc = spawn(binary, args, { cwd: root, env: { HOME: root, NO_PROXY: '127.0.0.1,localhost',
        ZOLANA_PROVER_URL: 'http://127.0.0.1:3001' }, stdio: ['ignore', 'pipe', 'pipe'] });
      let error = '';
      proc.stderr.on('data', chunk => { error = (error + chunk).slice(-4096); });
      const closed = new Promise<number | null>(done => proc.once('close', done));
      const lines = createInterface({ input: proc.stdout });
      const timeout = setTimeout(() => proc.kill('SIGKILL'), 30_000);
      try {
        const ready = await new Promise<RegExpMatchArray | null>((accept, reject) => {
          proc.once('error', reject);
          lines.on('line', line => {
            const found = line.match(/^READY door=127\.0\.0\.1:(\d+) wallet=([a-f0-9]{64}) address=([a-f0-9]{198})$/);
            if (found) accept(found);
          });
          void closed.then(() => accept(null));
        });
        if (!ready) {
          const code = await closed;
          if (/prover/i.test(error)) throw new Error('Check the local SPR prover and historical key pins');
          if (check || code !== 3 || !error.includes('does not begin as a record')) {
            throw new Error('Unexpected service exit before READY, code ' + code);
          }
          return;
        }
        assert(check, 'Corrupt first record accepted');
        const current = ready[2]! + ready[3]!;
        if (identity && identity !== current) throw new Error('Restart changed the disposable identity');
        identity = current;
        await check(ghostDoors({ baseUrl: 'http://127.0.0.1:' + ready[1], timeoutMs: 5000,
          fetch: (url, init) => fetch(url, { ...init, redirect: 'error' }) }));
      } finally {
        lines.close();
        proc.kill();
        await closed;
        clearTimeout(timeout);
      }
    }

    async function checkEmpty(client: GhostDoors, addresses: bigint) {
      const status = await client.status();
      assert.equal(status.addresses, addresses);
      for (const [field, value] of Object.entries(status)) {
        if (field !== 'addresses') assert.equal(value, 0n, field);
      }
    }
    await run(async client => {
      await checkEmpty(client, 1n); // platform
      assert.deepEqual(await client.market(mint), { shown: false, why: 'no_such_market' });
      for (const side of ['buy', 'sell'] as const) {
        assert.deepEqual(await client.quote(mint, side, 1_000_000_000n), { quoted: false, why: 'not_open' });
      }
      assert.deepEqual(await client.opening(mint), { ready: false, why: 'no_such_market' });
      assert.equal(await client.claim(mint, 'creator'), 'no_such_market');
      for (let i = 0; i < 2; i++) {
        assert.deepEqual(await client.register(trader), { registered: true, ordersRead: 0n });
      }
      assert.equal(await client.work(), 'idle');
      await checkEmpty(client, 2n);
    });
    const good = await readFile(record);
    // Initial marker has kind 0 and slot 0. Check the digest independently of the Rust reader.
    assert.equal(good.readUInt32LE(0), 9);
    assert.deepEqual(good.subarray(4, 13), Buffer.alloc(9));
    assert.deepEqual(good.subarray(13, 45), createHash('sha256').update(Buffer.alloc(41)).digest());
    await appendFile(record, Uint8Array.of(9, 0, 0));
    await run(async client => {
      assert.deepEqual(await readFile(record), good);
      await checkEmpty(client, 2n);
      assert.equal(await client.work(), 'idle');
    });
    good[13] = good[13]! ^ 1;
    await writeFile(record, good);
    await run();
    assert.equal(refused, 0);
    assert.deepEqual(seen, new Set(responses.keys()));
    console.log(JSON.stringify({ service: 'ghost-service', ledger: 'scripted empty loopback RPC',
      routes: 7, registeredOnce: true, restartRecovered: true, damagedHeaderRefused: true,
      rpcMethods: [...seen].sort(), submittedTransactions: 0, settlementProofs: 0 }));
  } finally {
    rpc.close();
    rpc.closeAllConnections();
    await rm(root, { recursive: true, force: true });
  }
}
await main();
