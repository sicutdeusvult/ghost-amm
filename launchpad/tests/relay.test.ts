import { createHash } from 'node:crypto';
import { type Server, createServer } from 'node:http';
import type { AddressInfo } from 'node:net';
import express from 'express';
import { afterAll, beforeAll, describe, expect, it, vi } from 'vitest';
import { backfillAssetRegistry } from '@heliuslabs/spr/wallet';

import { SPP_PROGRAM_ID, TEE_POLICY_HOST } from '../shared/src/constants.js';
import { readEnv } from '../server/src/env.js';
import { RateLimiter } from '../server/src/http.js';
import { RINGS_REGISTRY_SCAN, checkCall, countScans, proxyRouter } from '../server/src/proxy.js';

const METEORA_DBC = 'dbcij3LWUppWqq96dh6gJWwBifmcGfLSB5D4DuSMaqN';
const METEORA_DAMM = 'cpamdpZCGKUy5JxQXB4dcpGPiikHawvSWAd6mEn1sGG';
const USER_REGISTRY = 'regi8Zf6R6kRkC7bq7b1qgqzR7m2G3c3x3wV3o3H3o3'; // any other program
const TOKEN_PROGRAM = 'TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA';

const scan = (program: string, config?: unknown) => ({ jsonrpc: '2.0', id: '1', method: 'getProgramAccounts', params: config === undefined ? [program] : [program, config] });

/**
 * What a browser sent when a wallet holding a launched token opened the wallet
 * page, copied from the operator's report. Refusing it made the whole sync
 * fail, and the page then showed a private balance of zero.
 */
const REPORTED = {
  id: '1',
  jsonrpc: '2.0',
  method: 'getProgramAccounts',
  params: [
    'ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW',
    { commitment: 'confirmed', encoding: 'base64', filters: [{ dataSize: 48 }, { memcmp: { offset: 0, encoding: 'base64', bytes: 'BQ==' } }] },
  ],
};

/** The request the installed Rings SDK really builds for its token-registration list. */
async function sdkRegistryScan(): Promise<{ program: string; config: unknown }> {
  let captured: { program: string; config: unknown } | undefined;
  const solanaRpc = {
    getProgramAccounts(program: string, config: unknown) {
      // On the wire the SDK's big integers are plain numbers.
      captured = { program, config: JSON.parse(JSON.stringify(config, (_key, value: unknown) => (typeof value === 'bigint' ? Number(value) : value))) };
      return { send: async () => [] };
    },
  };
  const wallet = { ensureAsset: () => false };
  await backfillAssetRegistry(wallet as never, { solanaRpc, commitment: 'confirmed' } as never);
  if (!captured) throw new Error('The SDK did not ask for the registry.');
  return captured;
}

describe('the scan a Rings wallet needs', () => {
  it('is what the installed SDK asks for, and it is relayed', async () => {
    const { program, config } = await sdkRegistryScan();
    expect(program).toBe(SPP_PROGRAM_ID);
    expect(config).toEqual({
      commitment: 'confirmed',
      encoding: 'base64',
      filters: [{ dataSize: RINGS_REGISTRY_SCAN.dataSize }, { memcmp: { offset: 0, encoding: 'base64', bytes: Buffer.from([RINGS_REGISTRY_SCAN.type]).toString('base64') } }],
    });
    expect(checkCall(scan(program, config))).toBeNull();
  });

  it('is relayed exactly as the browser in the report sent it', () => {
    expect(REPORTED.params[0]).toBe(SPP_PROGRAM_ID);
    expect(checkCall(REPORTED)).toBeNull();
    // The same filters in the other order, and the type byte in the RPC's default encoding.
    expect(checkCall(scan(SPP_PROGRAM_ID, { filters: [{ memcmp: { offset: 0, encoding: 'base64', bytes: 'BQ==' } }, { dataSize: 48 }] }))).toBeNull();
    expect(checkCall(scan(SPP_PROGRAM_ID, { filters: [{ dataSize: 48 }, { memcmp: { offset: 0, bytes: '6' } }] }))).toBeNull();
  });

  it('is the only thing that can be listed from the Rings program', () => {
    const refused = [
      undefined,
      {},
      { filters: [] },
      { filters: [{ dataSize: 48 }] },
      { filters: [{ memcmp: { offset: 0, encoding: 'base64', bytes: 'BQ==' } }] },
      { filters: [{ dataSize: 100 }, { memcmp: { offset: 0, encoding: 'base64', bytes: 'BQ==' } }] },
      { filters: [{ dataSize: 48 }, { memcmp: { offset: 0, encoding: 'base64', bytes: 'AQ==' } }] },
      { filters: [{ dataSize: 48 }, { memcmp: { offset: 1, encoding: 'base64', bytes: 'BQ==' } }] },
      { filters: [{ dataSize: 48 }, { memcmp: { offset: 0, encoding: 'base64', bytes: 'BQ==' } }, { memcmp: { offset: 8, bytes: '6' } }] },
      { filters: [{ dataSize: 48 }, 'memcmp'] },
      { filters: [{ dataSize: 48 }, null] },
    ];
    for (const config of refused) {
      expect(checkCall(scan(SPP_PROGRAM_ID, config)), JSON.stringify(config)).toMatch(/Only the list of token registrations/);
    }
  });
});

describe('other scans', () => {
  it('keeps Meteora discovery on the server, including for filtered requests', () => {
    for (const program of [METEORA_DBC, METEORA_DAMM]) {
      for (const filters of [[], [{ dataSize: 48 }], [{ memcmp: { offset: 0, bytes: 'abc' } }]]) {
        expect(checkCall(scan(program, { filters }))).toMatch(/cannot be scanned/);
      }
    }
  });

  it('requires the exact registry filter fields and a single program configuration', () => {
    const config = REPORTED.params[1] as { filters: unknown[] };
    expect(checkCall(scan(SPP_PROGRAM_ID, { ...config, dataSlice: {} }))).not.toBeNull();
    expect(checkCall(scan(SPP_PROGRAM_ID, { filters: [{ dataSize: '48' }, config.filters[1]] }))).not.toBeNull();
    expect(checkCall(scan(SPP_PROGRAM_ID, { filters: [{ dataSize: 48, memcmp: { offset: 0, bytes: '6' } }, {}] }))).not.toBeNull();
    expect(checkCall({ ...REPORTED, params: [...REPORTED.params, {}] })).not.toBeNull();
  });

  it('are refused for every other program, filtered or not', () => {
    for (const program of [USER_REGISTRY, TOKEN_PROGRAM, '11111111111111111111111111111111']) {
      expect(checkCall(scan(program, { filters: [{ dataSize: 48 }, { memcmp: { offset: 0, encoding: 'base64', bytes: 'BQ==' } }] }))).toMatch(/cannot be scanned/);
      expect(checkCall(scan(program))).toMatch(/cannot be scanned/);
    }
    expect(checkCall({ jsonrpc: '2.0', id: 1, method: 'getProgramAccounts' })).toMatch(/cannot be scanned/);
    expect(checkCall({ jsonrpc: '2.0', id: 1, method: 'getProgramAccounts', params: [42] })).toMatch(/cannot be scanned/);
  });

  it('are counted, so that they can be limited', () => {
    expect(countScans([REPORTED, { method: 'getBalance' }, REPORTED, null, 'x'])).toBe(2);
    expect(countScans([{ method: 'getBalance' }])).toBe(0);
  });
});

describe('ordinary calls', () => {
  it('pass when a wallet or a trade needs them, and are refused otherwise', () => {
    for (const method of ['getBalance', 'getAccountInfo', 'getMultipleAccounts', 'getLatestBlockhash', 'getSlot', 'getSignatureStatuses', 'sendTransaction', 'simulateTransaction', 'getTokenAccountsByOwner']) {
      expect(checkCall({ jsonrpc: '2.0', id: 1, method, params: [] }), method).toBeNull();
    }
    for (const method of ['requestAirdrop', 'getBlock', 'getLargestAccounts', 'getTokenLargestAccounts', 'getClusterNodes', '']) {
      expect(checkCall({ jsonrpc: '2.0', id: 1, method, params: [] }), method).toMatch(/not available/);
    }
    expect(checkCall(null)).toMatch(/Malformed/);
    expect(checkCall('getBalance')).toMatch(/Malformed/);
  });

  it('answer whether anything ever happened at an address, and do not serve its history', () => {
    const history = (config?: unknown) => ({ jsonrpc: '2.0', id: 1, method: 'getSignaturesForAddress', params: config === undefined ? [TOKEN_PROGRAM] : [TOKEN_PROGRAM, config] });
    // What the wallet sends when it looks for wallets made on another device.
    expect(checkCall(history({ limit: 1, commitment: 'confirmed' }))).toBeNull();
    expect(checkCall(history({ limit: 10 }))).toBeNull();
    // Without a limit the RPC would return a thousand entries.
    for (const config of [undefined, null, {}, { limit: 11 }, { limit: 1000 }, { limit: 0 }, { limit: -1 }, { limit: 1.5 }, { limit: '1' }]) {
      expect(checkCall(history(config)), JSON.stringify(config)).toMatch(/at most 10 entries/);
    }
    expect(checkCall({ jsonrpc: '2.0', id: 1, method: 'getSignaturesForAddress' })).toMatch(/at most 10 entries/);
  });
});

describe('the relay, end to end', () => {
  let upstream: Server;
  let site: Server;
  let base = '';
  let mainnet: (() => Promise<void>) | undefined;
  const forwarded: unknown[] = [];

  beforeAll(async () => {
    // Stands in for the RPC provider: records what reaches it and answers with an empty list.
    upstream = createServer((request, response) => {
      const chunks: Buffer[] = [];
      request.on('data', (chunk: Buffer) => chunks.push(chunk));
      request.on('end', () => {
        const payload = JSON.parse(Buffer.concat(chunks).toString('utf8'));
        forwarded.push(payload);
        const answer = ({ id }: { id: string | number }) => ({ jsonrpc: '2.0', id, result: [] });
        response.writeHead(200, { 'content-type': 'application/json' });
        response.end(JSON.stringify(Array.isArray(payload) ? payload.map(answer) : answer(payload)));
      });
    });
    await new Promise<void>((resolve) => upstream.listen(0, '127.0.0.1', resolve));
    const env = readEnv({ SOLANA_RPC_URL: `http://127.0.0.1:${(upstream.address() as AddressInfo).port}/`, SPR_URL: `http://127.0.0.1:${(upstream.address() as AddressInfo).port}/v1/spr` });
    const app = express();
    app.use('/api', proxyRouter(env, new RateLimiter(), async () => { await mainnet?.(); }));
    site = app.listen(0, '127.0.0.1');
    await new Promise<void>((resolve) => site.once('listening', resolve));
    base = `http://127.0.0.1:${(site.address() as AddressInfo).port}`;
  });

  afterAll(async () => {
    await new Promise((resolve) => site.close(resolve));
    await new Promise((resolve) => upstream.close(resolve));
  });

  const post = async (body: unknown): Promise<{ status: number; body: { error?: { code: string; message: string }; result?: unknown } }> => {
    const response = await fetch(`${base}/api/helius`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
    return { status: response.status, body: (await response.json()) as { error?: { code: string; message: string }; result?: unknown } };
  };

  it('preserves the v2 attestation nonce and wire headers', async () => {
    const browser = globalThis.fetch;
    const provider = vi.spyOn(globalThis, 'fetch');
    try {
      const path = '/attestation?nonce=' + '12'.repeat(32);
      const envelope = { platform: 'aws-nitro', evidence: { document: 'beef' }, hpke_public_key: 'ac'.repeat(1216) };
      provider.mockResolvedValueOnce(Response.json(envelope));
      const response = await browser(base + '/api/helius/v1/spr' + path, { headers: { 'spr-tee': 'v2' } });
      expect(response.status).toBe(200);
      expect(await response.json()).toEqual(envelope);
      const [url, options] = provider.mock.lastCall!;
      expect(String(url)).toContain('/v1/spr' + path);
      expect(new Headers(options?.headers).get('spr-tee')).toBe('v2');
      expect(options?.body).toBeUndefined();
    } finally {
      provider.mockRestore();
    }
  });

  it.each(['transfer_ring_1_2', 'transfer_ring_2_4', 'transfer_ring_3_4', 'transfer_eddsa_ring_1_2'])(
    'preserves v2 ciphertext for %s through local admission without exposing its permit', async key => {
      const browser = globalThis.fetch;
      const provider = vi.spyOn(globalThis, 'fetch');
      try {
        const route = '/prove/' + key;
        const body = new Uint8Array(64).fill(0xff);
        body[1] = 0;
        const digest = createHash('sha256').update(body).digest('hex');
        const permit = await browser(base + '/api/proof-ticket', {
          method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ route, digest }),
        });
        expect(permit.status).toBe(200);
        const { ticket } = await permit.json() as { ticket: string };
        const headers = { 'spr-tee': 'v2', 'content-type': 'application/octet-stream' };
        provider.mockResolvedValueOnce(new Response(body, { headers }));
        const response = await browser(base + '/api/helius/v1/spr' + route, {
          method: 'POST', body,
          headers: { ...headers, 'spr-tee-enc': 'ac'.repeat(1120), 'x-sync': 'true', 'x-proof-ticket': ticket },
        });
        expect(response.status).toBe(200);
        expect(response.headers.get('spr-tee')).toBe('v2');
        expect(new Uint8Array(await response.arrayBuffer())).toEqual(body);
        expect(provider).toHaveBeenCalledOnce();
        const [url, options] = provider.mock.lastCall!;
        expect(String(url)).toContain('/v1/spr' + route);
        const sent = new Headers(options?.headers);
        expect(sent.get('spr-tee')).toBe('v2');
        expect(sent.get('spr-tee-enc')).toBe('ac'.repeat(1120));
        expect(sent.has('x-proof-ticket')).toBe(false);
        expect(Buffer.from(options?.body as Buffer)).toEqual(Buffer.from(body));
      } finally {
        provider.mockRestore();
      }
    },
  );

  it('relays only the two signed mainnet policies and leaves policy selection to the SDK', async () => {
    const browser = globalThis.fetch;
    const endpoint = `${base}/api/tee-policy/tee-policy`;
    const provider = vi.spyOn(globalThis, 'fetch').mockResolvedValue(new Response('unexpected', { status: 500 }));
    try {
      for (const file of ['devnet.json', 'v2/devnet.json', 'v3/mainnet.json', 'v2%2Fmainnet.json', 'V2/mainnet.json', 'v2/mainnet.json/']) {
        expect((await browser(`${endpoint}/${file}`)).status, file).toBe(404);
      }
      expect(provider).not.toHaveBeenCalled();
      for (const file of ['mainnet.json', 'v2/mainnet.json']) {
        const part = { payload: '0102', signatures: [{ public_key: 'ab'.repeat(32), signature: 'cd'.repeat(64) }] };
        const signed = JSON.stringify({ release: part, freshness: part });
        provider.mockResolvedValueOnce(new Response(signed, { headers: { 'content-type': 'application/json' } }));
        const answer = await browser(`${endpoint}/${file}?ignored=1`, { headers: { cookie: 'private=1' } });
        expect(answer.status).toBe(200);
        expect(await answer.text()).toBe(signed);
        expect(answer.headers.get('cache-control')).toBe('no-store');
        expect(provider).toHaveBeenLastCalledWith(`https://${TEE_POLICY_HOST}/tee-policy/${file}`, expect.objectContaining({ redirect: 'error' }));
        expect(new Headers(provider.mock.lastCall?.[1]?.headers).has('cookie')).toBe(false);
      }
      for (const status of [403, 404, 503]) {
        provider.mockResolvedValueOnce(new Response(null, { status }));
        expect((await browser(`${endpoint}/v2/mainnet.json`)).status).toBe(status);
      }
      expect(provider).toHaveBeenCalledTimes(5);
    } finally {
      provider.mockRestore();
    }
  });

  it("forwards the wallet's registry scan to the RPC provider, unchanged", async () => {
    forwarded.length = 0;
    const answer = await post(REPORTED);
    expect(answer.status).toBe(200);
    expect(answer.body.result).toEqual([]);
    expect(forwarded).toEqual([REPORTED]);
  });

  it('refuses any other scan of the Rings program without forwarding it', async () => {
    forwarded.length = 0;
    const answer = await post(scan(SPP_PROGRAM_ID, { filters: [{ dataSize: 100 }] }));
    expect(answer.status).toBe(403);
    expect(answer.body.error?.code).toBe('METHOD_NOT_ALLOWED');
    // One refused call refuses the whole batch.
    expect((await post([{ jsonrpc: '2.0', id: 1, method: 'getBalance', params: ['x'] }, scan(TOKEN_PROGRAM)])).status).toBe(403);
    expect(forwarded).toEqual([]);
  });

  it('rejects scan batches and continues to relay ordinary batches', async () => {
    forwarded.length = 0;
    const slot = { jsonrpc: '2.0', id: 2, method: 'getSlot', params: [] };
    for (const batch of [[REPORTED], [REPORTED, slot], [REPORTED, REPORTED]]) {
      const answer = await post(batch);
      expect(answer.status).toBe(400);
      expect(answer.body.error?.code).toBe('SCAN_BATCH');
    }
    expect(forwarded).toEqual([]);
    expect((await post([slot])).status).toBe(200);
    expect(forwarded).toEqual([[slot]]);
  });

  it.each([
    { kind: 'scan', maximum: 2, call: REPORTED },
    { kind: 'ordinary', maximum: 8, call: { jsonrpc: '2.0', id: 2, method: 'getSlot', params: [] } },
  ])('bounds concurrent $kind requests and releases capacity on failure', async ({ kind, maximum, call }) => {
    const held: Array<() => void> = [];
    mainnet = () => new Promise<void>((_, reject) => {
      if (held.length < maximum) held.push(() => reject(new Error('offline')));
      else reject(new Error('unexpected admission'));
    });
    try {
      const answers = Array.from({ length: maximum + 1 }, () => post(call));
      const busy = await Promise.race(answers);
      expect(busy.status).toBe(503);
      expect(busy.body.error?.code).toBe('RPC_BUSY');
      expect(held).toHaveLength(maximum);
      mainnet = undefined;
      if (kind === 'scan') {
        expect((await post({ jsonrpc: '2.0', id: 2, method: 'getSlot', params: [] })).status).toBe(200);
      }
      held.forEach(release => release());
      const results = await Promise.all(answers);
      expect(results.filter(result => result.body.error?.code === 'NETWORK_UNCONFIRMED')).toHaveLength(maximum);
      expect((await post(call)).status).toBe(200);
    } finally {
      mainnet = undefined;
      held.forEach(release => release());
    }
  });

  it('lets one visitor run only so many scans a minute', async () => {
    let last = 0;
    for (let index = 0; index < 62; index += 1) last = (await post(REPORTED)).status;
    expect(last).toBe(429);
    // Ordinary calls are still served.
    expect((await post({ jsonrpc: '2.0', id: 1, method: 'getBalance', params: ['x'] })).status).toBe(200);
  });
});

describe('native V33 browser discovery', () => {
  it('permits only the exact finalized schema-2 market scan', () => {
    const program='5o9DeQkYHXM3DQkzo16mAt6doaYrfhq3Q5aabWMfMy2n';
    // Base58 of the Market discriminator (dbbed53700e3c69a).
    const disc = 'dkokXHR3DTw';
    const cfg={encoding:'base64',commitment:'finalized',withContext:true,minContextSlot:474350900,filters:[{dataSize:611},{memcmp:{offset:0,bytes:disc}}]};
    expect(checkCall(scan(program,cfg))).toBeNull();
    for(const invalid of [{...cfg,filters:[]},{...cfg,filters:[{dataSize:611}]},{...cfg,filters:[{dataSize:139},cfg.filters[1]]},{...cfg,commitment:'confirmed'},{...cfg,withContext:false},{...cfg,minContextSlot:0},{...cfg,dataSlice:{offset:0,length:1}}])expect(checkCall(scan(program,invalid))).not.toBeNull();
  });
});
