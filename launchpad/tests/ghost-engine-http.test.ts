/**
 * What this site passes on of the GHOST engine, over real HTTP: the five
 * things the public may ask, and nothing of what is for whoever runs the
 * service.
 */
import { ShieldedKeypair, SigningKey, initializePoseidon } from '@heliuslabs/spr/keypair';
import { getAddressDecoder } from '@solana/kit';
import express from 'express';
import type { AddressInfo } from 'node:net';
import { describe, expect, it } from 'vitest';
import { type GhostEngineOptions, ghostEngineRouter } from '../server/src/ghost-engine.js';
import { RateLimiter } from '../server/src/http.js';
import { checkCall } from '../server/src/proxy.js';
import { HISTORY_PAGE } from '../shared/src/ghost-engine/flows.js';
import { DoorError, type GhostDoors } from '../shared/src/ghost-engine/doors.js';
import { EngineUnavailable, engineSite } from '../shared/src/ghost-engine/site.js';

const MINT = 'ab'.repeat(32);

/** A service that answers as the engine's service does, and counts what it was asked. */
function service(asked: string[]): GhostDoors {
  return {
    status: async () => { asked.push('status'); throw new Error('nobody may ask this through the site'); },
    work: async () => { asked.push('work'); throw new Error('nobody may ask this through the site'); },
    market: async (mint) => { asked.push(`market ${mint}`); return mint === MINT ? { shown: true, slot: 288n, phase: 'curve', valuation: 33_700_000_000n } : { shown: false, why: 'no_such_market' }; },
    quote: async (mint, side, amount) => { asked.push(`quote ${mint} ${side} ${amount}`); return amount < 2_000_000n ? { quoted: false, why: 'too_small' } : { quoted: true, out: 28_271_009_510_088n, fee: 20_000_000n, price: 35_371_925n, change: 0n, graduates: false }; },
    register: async (address) => { asked.push(`register ${address.length}`); return { registered: true, ordersRead: 3n }; },
    claim: async (mint, ledger) => { asked.push(`claim ${mint} ${ledger}`); return 'queued'; },
    opening: async (mint) => { asked.push(`opening ${mint}`); return { ready: false, why: 'the_market_is_open' }; },
  };
}

async function withServer(doors: GhostDoors | undefined, run: (url: string) => Promise<void>, url?: string, engine?: GhostEngineOptions['engine']) {
  const app = express();
  app.use('/api/ghost-engine', ghostEngineRouter(url, new RateLimiter(), { ...(doors ? { doors } : {}), ...(engine ? { engine } : {}) }));
  const server = app.listen(0, '127.0.0.1');
  try {
    await new Promise<void>((resolve, reject) => { server.once('listening', resolve); server.once('error', reject); });
    await run(`http://127.0.0.1:${(server.address() as AddressInfo).port}/api/ghost-engine`);
  } finally {
    await new Promise<void>((resolve, reject) => server.close((error) => (error ? reject(error) : resolve())));
  }
}

describe('the GHOST engine over this site', () => {
  it('says that the engine is not connected when it is not, and still says what the launch profile is', async () => {
    await withServer(undefined, async (url) => {
      const market = await fetch(`${url}/market/${MINT}`);
      expect(market.status).toBe(503);
      expect(((await market.json()) as { error: { code: string } }).error.code).toBe('ENGINE_NOT_CONNECTED');
      const profile = await fetch(`${url}/profile`);
      expect(profile.status).toBe(200);
      expect(await profile.json()).toEqual({ supply: '1000000000000000', startValuation: '30000000000', graduationValuation: '420000000000', graduationQuote: '88576623265', feeTiersBps: [200, 300, 400], creatorShare: '3/10' });
    });
    // An address that is none is no reason to fall over.
    await withServer(undefined, async (url) => expect((await fetch(`${url}/market/${MINT}`)).status).toBe(503), 'not an address');
  });

  it('shows a market as the service shows it, with amounts as text, and keeps the answer for a moment', async () => {
    const asked: string[] = [];
    await withServer(service(asked), async (url) => {
      const first = await fetch(`${url}/market/${MINT}`);
      expect(first.headers.get('cache-control')).toBe('no-store');
      const shown = (await first.json()) as { shown: boolean; slot: string; phase: string; valuation: string; progress: number };
      expect({ ...shown, progress: undefined }).toEqual({ shown: true, slot: '288', phase: 'curve', valuation: '33700000000', progress: undefined });
      expect(shown.progress > 0 && shown.progress < 0.1).toBe(true);
      await Promise.all([fetch(`${url}/market/${MINT}`), fetch(`${url}/market/${MINT}`)]);
      expect(asked).toEqual([`market ${MINT}`]);
      expect(await (await fetch(`${url}/market/${'cd'.repeat(32)}`)).json()).toEqual({ shown: false, why: 'no_such_market' });
      expect((await fetch(`${url}/market/${MINT.toUpperCase()}`)).status).toBe(400);
      expect((await fetch(`${url}/market/abc`)).status).toBe(400);
    });
  });

  it('gives a quote as an estimate, and refuses what is no question before the service hears of it', async () => {
    const asked: string[] = [];
    await withServer(service(asked), async (url) => {
      expect(await (await fetch(`${url}/quote/${MINT}?side=buy&amount=1000000000`)).json()).toEqual({ quoted: true, estimate: true, out: '28271009510088', fee: '20000000', price: '35371925', change: '0', graduates: false });
      expect(await (await fetch(`${url}/quote/${MINT}?side=buy&amount=1000`)).json()).toEqual({ quoted: false, why: 'too_small' });
      for (const bad of ['side=up&amount=1', 'side=buy', 'side=buy&amount=0', 'side=buy&amount=-1', 'side=buy&amount=1.5', 'side=buy&amount=01', 'side=buy&amount=18446744073709551616', 'side=buy&amount=1&amount=2']) {
        expect((await fetch(`${url}/quote/${MINT}?${bad}`)).status, bad).toBe(400);
      }
      expect(asked).toEqual([`quote ${MINT} buy 1000000000`, `quote ${MINT} buy 1000`]);
    });
  });

  it('takes a shielded address and a claim for a creator, and says nothing of other people', async () => {
    const asked: string[] = [];
    await withServer(service(asked), async (url) => {
      const post = (path: string, body: unknown) => fetch(`${url}${path}`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
      expect(await (await post('/register', { address: '01'.repeat(99) })).json()).toEqual({ registered: true });
      expect((await post('/register', { address: '01'.repeat(98) })).status).toBe(400);
      expect((await post('/register', {})).status).toBe(400);
      expect(await (await post('/claim', { market: MINT, ledger: 'platform' })).json()).toEqual({ claim: 'queued' });
      expect((await post('/claim', { market: 'x' })).status).toBe(400);
      expect(await (await fetch(`${url}/opening/${MINT}`)).json()).toEqual({ ready: false, why: 'the_market_is_open' });
      // A claim through this site is for the creator's ledger, whatever was asked for.
      expect(asked).toEqual(['register 198', `claim ${MINT} creator`, `opening ${MINT}`]);
    });
  });

  it('passes on nothing of what is for whoever runs the service', async () => {
    const asked: string[] = [];
    await withServer(service(asked), async (url) => {
      for (const [method, path] of [['GET', '/status'], ['POST', '/status'], ['POST', '/work'], ['GET', '/work'], ['GET', '/'], ['POST', '/market'], ['POST', '/quote'], ['DELETE', `/market/${MINT}`]] as const) {
        const response = await fetch(`${url}${path}`, { method, ...(method === 'POST' ? { headers: { 'content-type': 'application/json' }, body: '{}' } : {}) });
        expect(response.status, `${method} ${path}`).toBe(404);
      }
      expect(asked).toEqual([]);
    });
  });

  it('says only that the engine did not answer when it did not, or answered as no door does', async () => {
    const down: GhostDoors = { ...service([]), market: async () => { throw new DoorError('/market', 0, '', 'no answer'); }, quote: async () => { throw new DoorError('/quote', 503, 'NOT-NOW', 'full'); } };
    await withServer(down, async (url) => {
      const market = await fetch(`${url}/market/${MINT}`);
      expect(market.status).toBe(502);
      expect(await market.json()).toEqual({ error: { code: 'ENGINE_UNAVAILABLE', message: 'The GHOST engine did not answer.' } });
      expect((await fetch(`${url}/quote/${MINT}?side=sell&amount=5`)).status).toBe(503);
    });
  });

  it('lets one visitor ask only so often', async () => {
    const asked: string[] = [];
    await withServer(service(asked), async (url) => {
      const post = () => fetch(`${url}/claim`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ market: MINT }) });
      const statuses: number[] = [];
      for (let i = 0; i < 8; i++) statuses.push((await post()).status);
      expect(statuses).toEqual([200, 200, 200, 200, 200, 200, 429, 429]);
      // An opening is counted by itself: a visitor who told the service all she may can still ask for one, so many times.
      const openings: number[] = [];
      for (let i = 0; i < 8; i++) openings.push((await fetch(`${url}/opening/${MINT}`)).status);
      expect(openings).toEqual([200, 200, 200, 200, 200, 200, 429, 429]);
    });
  });
});

describe('what a wallet has to know of the engine, and this site\'s routes as a page asks them', () => {
  const PROGRAM = getAddressDecoder().decode(new Uint8Array(32).fill(84));
  const shielded = async (n: number) => {
    await initializePoseidon();
    return ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(new Uint8Array(32).fill(n) as never)).shieldedAddress();
  };
  const hex = (bytes: Uint8Array): string => Buffer.from(bytes).toString('hex');

  it('says which program and which two addresses the engine is where it was told, and that it is not connected where it was not', async () => {
    const [service198, platform198] = [hex((await shielded(90)).toBytes()), hex((await shielded(91)).toBytes())];
    await withServer(service([]), async (url) => {
      const told = await fetch(`${url}/config`);
      expect(told.headers.get('cache-control')).toBe('no-store');
      expect(await told.json()).toEqual({ program: PROGRAM, service: service198, platform: platform198 });
    }, undefined, { program: PROGRAM, service: service198, platform: platform198 });
    // Told nothing, told half, told what is no address: a page can show a market and send nothing.
    for (const engine of [undefined, { program: PROGRAM, service: service198 }, { program: 'not a program', service: service198, platform: platform198 }, { program: PROGRAM, service: service198.slice(2), platform: platform198 }, { program: PROGRAM, service: service198.toUpperCase(), platform: platform198 }]) {
      await withServer(service([]), async (url) => {
        const told = await fetch(`${url}/config`);
        expect(told.status).toBe(503);
        expect(((await told.json()) as { error: { code: string } }).error.code).toBe('ENGINE_NOT_CONNECTED');
        expect((await fetch(`${url}/market/${MINT}`)).status).toBe(200);
      }, undefined, engine);
    }
    // And nothing without the service, whatever it was told.
    await withServer(undefined, async (url) => expect((await fetch(`${url}/config`)).status).toBe(503), undefined, { program: PROGRAM, service: service198, platform: platform198 });
  });

  it('takes what the environment says where nothing else was said', async () => {
    const [service198, platform198] = [hex((await shielded(90)).toBytes()), hex((await shielded(91)).toBytes())];
    const names = ['GHOST_ENGINE_PROGRAM', 'GHOST_ENGINE_SERVICE_ADDRESS', 'GHOST_ENGINE_PLATFORM_ADDRESS'] as const;
    const before = names.map((name) => process.env[name]);
    try {
      [PROGRAM, service198, platform198].forEach((value, i) => (process.env[names[i] ?? ''] = value));
      await withServer(service([]), async (url) => expect(await (await fetch(`${url}/config`)).json()).toEqual({ program: PROGRAM, service: service198, platform: platform198 }));
    } finally {
      names.forEach((name, i) => (before[i] === undefined ? delete process.env[name] : (process.env[name] = before[i])));
    }
  });

  it('is asked by a page through one client, which reads every answer and takes none on trust', async () => {
    const [serviceAddress, platformAddress] = [await shielded(90), await shielded(91)];
    const asked: string[] = [];
    const mint = getAddressDecoder().decode(Uint8Array.from(Buffer.from(MINT, 'hex')));
    await withServer(service(asked), async (url) => {
      const site = engineSite({ baseUrl: `${url}/` });
      const config = await site.config();
      expect([config.program, hex(config.service.toBytes()), hex(config.platform.toBytes())]).toEqual([PROGRAM, hex(serviceAddress.toBytes()), hex(platformAddress.toBytes())]);
      expect(await site.market(mint)).toEqual({ shown: true, slot: 288n, phase: 'curve', valuation: 33_700_000_000n, progress: expect.any(Number) });
      expect(await site.market(getAddressDecoder().decode(new Uint8Array(32).fill(0xcd)))).toEqual({ shown: false, why: 'no_such_market' });
      expect(await site.quote(mint, 'buy', 1_000_000_000n)).toEqual({ quoted: true, out: 28_271_009_510_088n, fee: 20_000_000n, price: 35_371_925n, change: 0n, graduates: false });
      expect(await site.quote(mint, 'buy', 1_000n)).toEqual({ quoted: false, why: 'too_small' });
      expect(await site.opening(mint)).toEqual({ ready: false, why: 'the_market_is_open' });
      expect(await site.register(serviceAddress)).toBe(true);
      expect(await site.askForFees(mint)).toBe('queued');
      expect(asked).toEqual([`market ${MINT}`, `market ${'cd'.repeat(32)}`, `quote ${MINT} buy 1000000000`, `quote ${MINT} buy 1000`, `opening ${MINT}`, 'register 198', `claim ${MINT} creator`]);
      await expect(site.market('not an address')).rejects.toThrow();
    }, undefined, { program: PROGRAM, service: hex(serviceAddress.toBytes()), platform: hex(platformAddress.toBytes()) });
  });

  it('tells a page that the engine is not there, and refuses an opening that is no instruction', async () => {
    const mint = getAddressDecoder().decode(Uint8Array.from(Buffer.from(MINT, 'hex')));
    await withServer(undefined, async (url) => {
      const site = engineSite({ baseUrl: url });
      await expect(site.config()).rejects.toMatchObject({ code: 'ENGINE_NOT_CONNECTED' });
      await expect(site.market(mint)).rejects.toBeInstanceOf(EngineUnavailable);
    });
    const good = { program: 'ab'.repeat(32), data: '18', accounts: [{ key: 'cd'.repeat(32), signer: true, writable: true }] };
    const handing = (instructions: unknown): GhostDoors => ({ ...service([]), opening: async () => ({ ready: true, instructions } as never) });
    await withServer(handing([good]), async (url) => expect(await engineSite({ baseUrl: url }).opening(mint)).toEqual({ ready: true, instructions: [good] }));
    for (const bad of [[], [{ ...good, program: 'xyz' }], [{ ...good, data: '1' }], [{ ...good, accounts: [{ key: 'cd'.repeat(32), signer: 'yes', writable: true }] }], [{ program: good.program, data: good.data }], 'an opening']) {
      await withServer(handing(bad), async (url) => {
        await expect(engineSite({ baseUrl: url }).opening(mint), JSON.stringify(bad)).rejects.toMatchObject({ code: 'BAD_OPENING' });
      });
    }
    // A site that is not there at all.
    await expect(engineSite({ baseUrl: 'http://127.0.0.1:1/api/ghost-engine' }).market(mint)).rejects.toMatchObject({ code: 'NO_ANSWER' });
  });
});

describe('what a wallet asks the ledger to read its notes, through this site\'s relay', () => {
  const MARKET = '4vJ9JU1bJJE96FWSJKvHsmmFADCg4gpZQff4P3bkLKi';
  const SIGNATURE = '5'.repeat(88);

  it('is passed on: a page of a market\'s history, older than a transaction or not, and a transaction as the node has it', () => {
    expect(checkCall({ method: 'getSignaturesForAddress', params: [MARKET, { limit: HISTORY_PAGE, commitment: 'confirmed' }] })).toBeNull();
    expect(checkCall({ method: 'getSignaturesForAddress', params: [MARKET, { limit: HISTORY_PAGE, commitment: 'confirmed', before: SIGNATURE }] })).toBeNull();
    expect(checkCall({ method: 'getTransaction', params: [SIGNATURE, { encoding: 'json', commitment: 'confirmed', maxSupportedTransactionVersion: 1 }] })).toBeNull();
    expect(checkCall({ method: 'getAccountInfo', params: [MARKET, { encoding: 'base64', commitment: 'confirmed' }] })).toBeNull();
  });

  it('is asked a page at a time, and a page is as long as the relay serves and no longer', () => {
    // The relay hands out so many entries of an address's history in one answer. The flows ask for exactly that.
    expect(checkCall({ method: 'getSignaturesForAddress', params: [MARKET, { limit: HISTORY_PAGE + 1, commitment: 'confirmed' }] })).not.toBeNull();
    expect(HISTORY_PAGE).toBe(10);
  });
});
