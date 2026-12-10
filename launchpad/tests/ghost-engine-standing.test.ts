/**
 * Where the GHOST engine stands on a ledger, as this site reads it and as
 * its pages say it: on paper.
 *
 * Three things are in the open on a ledger: whether the engine's program is
 * at its address, whether the program registered its ring with the shielded
 * pool, and whether whoever governs the pool activated the ring. The route
 * reads them from this site's node (`server/src/ghost-engine-standing.ts`),
 * a page says them in one sentence, and a launch form stays closed until a
 * launch can be sent (`web/src/ghost-engine-standing.ts`). Here a node is
 * a table of accounts written by this file, each as its program writes it:
 * a registration as the pool's SDK reads one, a program and the account
 * that keeps its file as the loader writes them.
 *
 * That a page in a browser closes and opens its form by these words is
 * held on a ledger (`ghost-engine-only-page.test.ts`).
 */
import { readFileSync } from 'node:fs';
import type { AddressInfo } from 'node:net';
import { type Address, getAddressDecoder, getAddressEncoder } from '@solana/kit';
import express from 'express';
import { describe, expect, it } from 'vitest';
import { type StandingNode, ghostEngineStandingRouter, standingOnLedger } from '../server/src/ghost-engine-standing.js';
import { RateLimiter } from '../server/src/http.js';
import { ringConfigAddress } from '../shared/src/custom-rings.js';
import { POOL } from '../shared/src/ghost-engine/mint.js';
import { UPGRADEABLE_LOADER } from '../shared/src/ghost-engine/ring.js';
import {
  ASK_AGAIN_MS, EngineUnavailable, NOT_AUDITED, OPENED, type Stage, type StageName, type Standing, askStanding, readStanding, stageName, stageOf, stageWords, whyClosed,
} from '../web/src/ghost-engine-standing.js';

const read = (path: string): string => readFileSync(new URL(path, import.meta.url), 'utf8');
const decode = getAddressDecoder();
const encode = getAddressEncoder();
const bytesOf = (address: string): Uint8Array => new Uint8Array(encode.encode(address as Address));
const made = (fill: number): Address => decode.decode(new Uint8Array(32).fill(fill));

/** The engine's program of this file, the account its file is kept in, and who may replace it. Nobody holds a key of any. */
const PROGRAM = made(71);
const KEPT = made(72);
const HOLDER = made(73);
const SYSTEM = '11111111111111111111111111111111';
/** The slot the program of this file was deployed in. */
const SLOT = 1234n;

/** An account, as a table of this file keeps it. */
interface Account {
  readonly owner: string;
  readonly executable?: boolean;
  readonly data: Uint8Array;
}

/** A registration, laid out as the Rings specification gives it: type, authority, program, three switches, bump. */
async function registration(program: string, flags: { activated?: boolean; paused?: boolean; bump?: number } = {}): Promise<Uint8Array> {
  const data = new Uint8Array(69);
  data[0] = 4;
  data.set(bytesOf(program), 33);
  data[66] = flags.paused ? 1 : 0;
  data[67] = flags.activated ? 1 : 0;
  data[68] = flags.bump ?? (await ringConfigAddress(program)).bump;
  return data;
}

/** The account at a program's address, as the loader writes it: it names the account the file is kept in. */
const programAccount = (kept: string = KEPT): Account => ({ owner: UPGRADEABLE_LOADER, executable: true, data: Uint8Array.of(2, 0, 0, 0, ...bytesOf(kept)) });
/** The account that keeps a program's file: the slot, who may replace the program or that nobody may, and the file. */
function keeps(authority: string | null, file = 5_000): Account {
  const slot = new Uint8Array(8);
  new DataView(slot.buffer).setBigUint64(0, SLOT, true);
  return { owner: UPGRADEABLE_LOADER, data: Uint8Array.of(3, 0, 0, 0, ...slot, authority === null ? 0 : 1, ...(authority === null ? new Uint8Array(32) : bytesOf(authority)), ...new Uint8Array(file).fill(7)) };
}

/** A node that answers from a table, as a node answers, and writes down what it was asked. */
function nodeOf(accounts: ReadonlyMap<string, Account>, asked: unknown[][] = []): StandingNode {
  return async (method, params) => {
    asked.push([method, ...params]);
    const [at, how] = params as [string, { dataSlice?: { offset: number; length: number } }];
    const kept = accounts.get(at);
    if (!kept) return { context: { slot: 9 }, value: null };
    const data = how.dataSlice ? kept.data.subarray(how.dataSlice.offset, how.dataSlice.offset + how.dataSlice.length) : kept.data;
    return { context: { slot: 9 }, value: { lamports: 1, owner: kept.owner, executable: kept.executable ?? false, rentEpoch: 0, space: kept.data.length, data: [Buffer.from(data).toString('base64'), 'base64'] } };
  };
}

/** A table with the program deployed, and its ring as it is named. */
async function ledger(ring: 'absent' | 'waiting' | 'active' | 'paused', authority: string | null = HOLDER): Promise<Map<string, Account>> {
  const accounts = new Map<string, Account>([[PROGRAM, programAccount()], [KEPT, keeps(authority)]]);
  if (ring !== 'absent') accounts.set((await ringConfigAddress(PROGRAM)).address, { owner: POOL, data: await registration(PROGRAM, { activated: ring !== 'waiting', paused: ring === 'paused' }) });
  return accounts;
}

describe('where a program and its ring stand, as this site reads them off its node', () => {
  it('finds no program and no ring where the ledger has neither', async () => {
    expect(await standingOnLedger(nodeOf(new Map()), PROGRAM)).toEqual({ program: 'absent', ring: 'absent' });
  });

  it('says of a deployed program who may replace it and since which slot, and of its ring whether it is registered, waiting, active or paused', async () => {
    expect(await standingOnLedger(nodeOf(await ledger('absent')), PROGRAM)).toEqual({ program: 'deployed', replaceable: true, slot: '1234', ring: 'absent' });
    expect(await standingOnLedger(nodeOf(await ledger('waiting')), PROGRAM)).toEqual({ program: 'deployed', replaceable: true, slot: '1234', ring: 'waiting' });
    expect(await standingOnLedger(nodeOf(await ledger('active')), PROGRAM)).toEqual({ program: 'deployed', replaceable: true, slot: '1234', ring: 'active' });
    expect(await standingOnLedger(nodeOf(await ledger('paused')), PROGRAM)).toEqual({ program: 'deployed', replaceable: true, slot: '1234', ring: 'paused' });
    // A program nobody may replace any more.
    expect(await standingOnLedger(nodeOf(await ledger('active', null)), PROGRAM)).toEqual({ program: 'deployed', replaceable: false, slot: '1234', ring: 'active' });
  });

  it('asks its node three things, each for one account as the ledger has confirmed it, and of the account that keeps the file only the head', async () => {
    const asked: unknown[][] = [];
    await standingOnLedger(nodeOf(await ledger('active'), asked), PROGRAM);
    const ring = (await ringConfigAddress(PROGRAM)).address;
    expect(asked).toEqual([
      ['getAccountInfo', ring, { encoding: 'base64', commitment: 'confirmed' }],
      ['getAccountInfo', PROGRAM, { encoding: 'base64', commitment: 'confirmed' }],
      // 45 bytes: what the account is, the slot, and who may replace the program. The file itself is not read.
      ['getAccountInfo', KEPT, { encoding: 'base64', commitment: 'confirmed', dataSlice: { offset: 0, length: 45 } }],
    ]);
    // Where there is no program at the address, nothing more is asked.
    asked.length = 0;
    await standingOnLedger(nodeOf(new Map(), asked), PROGRAM);
    expect(asked.map((question) => question[1])).toEqual([ring, PROGRAM]);
  });

  it('takes for no registration what anybody can leave at the ring\'s address, and refuses what the pool keeps there that is none', async () => {
    const ring = (await ringConfigAddress(PROGRAM)).address;
    // Lamports sent to the address leave an account of the system's, with nothing in it: the ring is not registered.
    const sent = await ledger('absent');
    sent.set(ring, { owner: SYSTEM, data: new Uint8Array(0) });
    expect(await standingOnLedger(nodeOf(sent), PROGRAM)).toEqual({ program: 'deployed', replaceable: true, slot: '1234', ring: 'absent' });
    // A registration that is written out in an account of another program is nobody's registration either.
    const copied = await ledger('absent');
    copied.set(ring, { owner: SYSTEM, data: await registration(PROGRAM, { activated: true }) });
    expect((await standingOnLedger(nodeOf(copied), PROGRAM)).ring).toBe('absent');
    // An account of the pool's at that address that does not read as this program's registration is an error, not a state.
    for (const data of [new Uint8Array(69), await registration(made(99)), await registration(PROGRAM, { bump: ((await ringConfigAddress(PROGRAM)).bump + 1) % 256 }), (await registration(PROGRAM)).subarray(0, 68)]) {
      const wrong = await ledger('absent');
      wrong.set(ring, { owner: POOL, data });
      await expect(standingOnLedger(nodeOf(wrong), PROGRAM)).rejects.toThrow('does not read as the ring of');
    }
  });

  it('finds no program where the account at the address is not a deployed program, or the account that kept its file is gone or another\'s', async () => {
    const absent = { program: 'absent', ring: 'waiting' };
    const cases: [string, (accounts: Map<string, Account>) => void][] = [
      ['an account that is not a program', (a) => a.set(PROGRAM, { ...programAccount(), executable: false })],
      ['an account of another loader', (a) => a.set(PROGRAM, { ...programAccount(), owner: SYSTEM })],
      ['an account that names no file', (a) => a.set(PROGRAM, { owner: UPGRADEABLE_LOADER, executable: true, data: Uint8Array.of(3, 0, 0, 0, ...bytesOf(KEPT)) })],
      ['a program that was closed: its file is gone', (a) => a.delete(KEPT)],
      ['a file kept by an account of another program', (a) => a.set(KEPT, { ...keeps(HOLDER), owner: SYSTEM })],
      ['an account that keeps no file', (a) => a.set(KEPT, programAccount())],
    ];
    for (const [name, change] of cases) {
      // The ring was registered and is left behind: what is said of it is what the ledger still says.
      const accounts = await ledger('waiting');
      change(accounts);
      expect(await standingOnLedger(nodeOf(accounts), PROGRAM), name).toEqual(absent);
    }
  });

  it('refuses an answer that no node gives to that question', async () => {
    const answers: unknown[] = [null, 'no', {}, { value: 7 }, { value: { owner: 5, executable: true, data: ['', 'base64'] } }, { value: { owner: SYSTEM, executable: 'yes', data: ['', 'base64'] } }, { value: { owner: SYSTEM, executable: false, data: 'AAAA' } }, { value: { owner: SYSTEM, executable: false, data: ['AAAA', 'base58'] } }];
    for (const answer of answers) await expect(standingOnLedger(async () => answer, PROGRAM), JSON.stringify(answer)).rejects.toThrow('the node did not answer as a node does');
  });
});

async function withServer(node: StandingNode | undefined, program: string | undefined, run: (url: string, clock: { now: number }) => Promise<void>, rpcUrl?: string) {
  const clock = { now: 1_000_000 };
  const app = express();
  app.use('/api/ghost-engine/standing', ghostEngineStandingRouter(rpcUrl, new RateLimiter(), { ...(node ? { node } : {}), program, now: () => clock.now }));
  const server = app.listen(0, '127.0.0.1');
  try {
    await new Promise<void>((resolve, reject) => { server.once('listening', resolve); server.once('error', reject); });
    await run(`http://127.0.0.1:${(server.address() as AddressInfo).port}/api/ghost-engine`, clock);
  } finally {
    await new Promise<void>((resolve, reject) => server.close((error) => (error ? reject(error) : resolve())));
  }
}

describe('where the engine stands, over this site', () => {
  it('hands out what the ledger says, keeps it for a while, asks its node once for everybody who asks at one moment, and again when the while is over', async () => {
    const asked: unknown[][] = [];
    const accounts = await ledger('waiting');
    /** The first question waits here until it is let go: so that a second visitor asks while the first is not answered yet. */
    const held: { go?: () => void } = {};
    const table = nodeOf(accounts, asked);
    const node: StandingNode = async (method, params) => {
      if (held.go === undefined && asked.length === 0) await new Promise<void>((resolve) => { held.go = resolve; });
      return table(method, params);
    };
    await withServer(node, PROGRAM, async (url, clock) => {
      const two = [fetch(`${url}/standing`), fetch(`${url}/standing`)];
      while (held.go === undefined) await new Promise((resolve) => setTimeout(resolve, 5));
      await new Promise((resolve) => setTimeout(resolve, 50));
      held.go();
      const [first, second] = await Promise.all(two);
      expect([first?.status, second?.status]).toEqual([200, 200]);
      expect(first?.headers.get('cache-control')).toBe('no-store');
      const waiting = { program: 'deployed', replaceable: true, slot: '1234', ring: 'waiting' };
      expect([await first?.json(), await second?.json()]).toEqual([waiting, waiting]);
      // Three accounts were read, once, for the two who asked.
      expect(asked.length).toBe(3);
      // The ring is activated on the ledger. For a while this site still says what it read.
      accounts.set((await ringConfigAddress(PROGRAM)).address, { owner: POOL, data: await registration(PROGRAM, { activated: true }) });
      clock.now += 14_999;
      expect(await (await fetch(`${url}/standing`)).json()).toEqual(waiting);
      expect(asked.length).toBe(3);
      clock.now += 2;
      expect(await (await fetch(`${url}/standing`)).json()).toEqual({ ...waiting, ring: 'active' });
      expect(asked.length).toBe(6);
      // And a page reads it as it is.
      expect(await askStanding(fetch, url)).toEqual({ ...waiting, ring: 'active' });
    });
  });

  it('says that the engine is not connected where it was not told its node or its program, and asks no node then', async () => {
    const asked: unknown[][] = [];
    const node = nodeOf(await ledger('active'), asked);
    const code = async (url: string): Promise<[number, string]> => {
      const got = await fetch(`${url}/standing`);
      return [got.status, ((await got.json()) as { error: { code: string } }).error.code];
    };
    await withServer(undefined, PROGRAM, async (url) => expect(await code(url)).toEqual([503, 'ENGINE_NOT_CONNECTED']));
    await withServer(node, undefined, async (url) => expect(await code(url)).toEqual([503, 'ENGINE_NOT_CONNECTED']));
    await withServer(node, 'not an address', async (url) => expect(await code(url)).toEqual([503, 'ENGINE_NOT_CONNECTED']));
    // An address of a node that is none is no reason to fall over; and a node that is not this machine's is asked over https or not at all.
    await withServer(undefined, PROGRAM, async (url) => expect(await code(url)).toEqual([503, 'ENGINE_NOT_CONNECTED']), 'not an address');
    await withServer(undefined, PROGRAM, async (url) => expect(await code(url)).toEqual([503, 'ENGINE_NOT_CONNECTED']), 'http://example.invalid/');
    expect(asked).toEqual([]);
    // A page takes that for what it is: this site is not connected to the engine.
    await withServer(undefined, PROGRAM, async (url) => {
      const told = await askStanding(fetch, url).catch((error: unknown) => error);
      expect(stageOf(told)).toEqual({ kind: 'not_connected' });
    });
  });

  it('says only that it could not be read when its node did not answer as a node does, and does not ask again at once', async () => {
    const asked: unknown[][] = [];
    const table = nodeOf(await ledger('active'), asked);
    let answer: StandingNode = async (_method, params) => {
      asked.push(['getAccountInfo', ...params]);
      throw new Error('connect ECONNREFUSED 10.0.0.7:8899 api-key=SECRET');
    };
    await withServer((method, params) => answer(method, params), PROGRAM, async (url, clock) => {
      const first = await fetch(`${url}/standing`);
      expect(first.status).toBe(502);
      expect(await first.json()).toEqual({ error: { code: 'ENGINE_UNAVAILABLE', message: 'Where the GHOST engine stands could not be read.' } });
      expect((await fetch(`${url}/standing`)).status).toBe(502);
      expect(asked.length).toBe(1);
      clock.now += 3_001;
      // An account of the pool's at the ring's address that is no registration: nothing of it is passed on either.
      const wrong = await ledger('absent');
      wrong.set((await ringConfigAddress(PROGRAM)).address, { owner: POOL, data: new Uint8Array(69) });
      answer = nodeOf(wrong, asked);
      const second = await fetch(`${url}/standing`);
      expect([second.status, JSON.stringify(await second.json()).includes(PROGRAM)]).toEqual([502, false]);
      expect(asked.length).toBe(2);
      clock.now += 3_001;
      answer = table;
      expect((await fetch(`${url}/standing`)).status).toBe(200);
      // A page is told in the words of this site and not of its node, and takes it for an answer that could not be had.
      clock.now += 15_001;
      answer = async () => { throw new Error('SECRET'); };
      const told = await askStanding(fetch, url).catch((error: unknown) => error);
      expect(told).toBeInstanceOf(EngineUnavailable);
      expect([(told as EngineUnavailable).code, (told as EngineUnavailable).message]).toEqual(['ENGINE_UNAVAILABLE', 'Where the GHOST engine stands could not be read.']);
      expect(stageOf(told)).toEqual({ kind: 'unread' });
    });
  });

  it('lets one visitor ask only so often, and a page takes that for an answer that could not be had', async () => {
    const asked: unknown[][] = [];
    await withServer(nodeOf(await ledger('active'), asked), PROGRAM, async (url) => {
      const statuses: number[] = [];
      for (let i = 0; i < 32; i++) statuses.push((await fetch(`${url}/standing`)).status);
      expect(statuses).toEqual([...Array.from({ length: 30 }, () => 200), 429, 429]);
      expect(asked.length).toBe(3);
      const told = await askStanding(fetch, url).catch((error: unknown) => error);
      expect((told as EngineUnavailable).code).toBe('RATE_LIMIT');
      expect(stageOf(told)).toEqual({ kind: 'unread' });
    });
  });

  it('has nothing else at its address, and takes nothing from a visitor', async () => {
    const asked: unknown[][] = [];
    await withServer(nodeOf(await ledger('active'), asked), PROGRAM, async (url) => {
      for (const [path, method] of [['/standing/x', 'GET'], [`/standing/${PROGRAM}`, 'GET'], ['/standing', 'POST'], ['/standing', 'PUT']] as const) {
        const got = await fetch(`${url}${path}`, { method, ...(method === 'GET' ? {} : { body: JSON.stringify({ program: made(1) }), headers: { 'content-type': 'application/json' } }) });
        expect([path, method, got.status, ((await got.json()) as { error: { code: string } }).error.code]).toEqual([path, method, 404, 'NOT_FOUND']);
      }
      expect(asked).toEqual([]);
      // What a visitor adds to the address changes nothing of what is asked of the node.
      expect((await fetch(`${url}/standing?program=${made(1)}&node=http://example.invalid/`)).status).toBe(200);
      expect(asked.map((question) => question[1])).toEqual([(await ringConfigAddress(PROGRAM)).address, PROGRAM, KEPT]);
    });
  });
});

const deployed = (ring: Standing['ring'], replaceable = true): Stage => ({ kind: 'read', standing: { program: 'deployed', replaceable, slot: '1234', ring } });
const REPLACEABLE = ' Whoever holds the right to replace its program can replace it with any other, and with that take what its markets hold; the program was deployed, or last replaced, in slot 1234.';

describe('what a page says of where the engine stands', () => {
  it('reads an answer that is one, and takes nothing else for one', () => {
    expect(readStanding({ program: 'absent', ring: 'absent' })).toEqual({ program: 'absent', ring: 'absent' });
    expect(readStanding({ program: 'absent', ring: 'waiting' })).toEqual({ program: 'absent', ring: 'waiting' });
    expect(readStanding({ program: 'deployed', replaceable: false, slot: '0', ring: 'active', more: 1 })).toEqual({ program: 'deployed', replaceable: false, slot: '0', ring: 'active' });
    const none: unknown[] = [
      null, 'active', [], {}, { program: 'absent' }, { ring: 'active' }, { program: 'absent', ring: 'open' }, { program: 'gone', ring: 'absent' },
      // A program that is not there has nobody who may replace it and no slot; one that is there has both, as they are written.
      { program: 'absent', replaceable: false, ring: 'absent' }, { program: 'absent', slot: '5', ring: 'absent' },
      { program: 'deployed', ring: 'active' }, { program: 'deployed', replaceable: 'yes', slot: '5', ring: 'active' }, { program: 'deployed', replaceable: true, ring: 'active' },
      { program: 'deployed', replaceable: true, slot: 5, ring: 'active' }, { program: 'deployed', replaceable: true, slot: '05', ring: 'active' }, { program: 'deployed', replaceable: true, slot: '1'.repeat(21), ring: 'active' },
      { program: 'deployed', replaceable: true, slot: '5<b>', ring: 'active' },
    ];
    for (const answer of none) expect(readStanding(answer), JSON.stringify(answer)).toBeNull();
  });

  it('knows eight things, each by a name; and a program that is gone is no program, whatever is left of its ring', () => {
    const names: [Stage, StageName][] = [
      [{ kind: 'reading' }, 'reading'], [{ kind: 'not_connected' }, 'not-connected'], [{ kind: 'unread' }, 'unread'],
      [{ kind: 'read', standing: { program: 'absent', ring: 'absent' } }, 'no-program'], [{ kind: 'read', standing: { program: 'absent', ring: 'active' } }, 'no-program'],
      [deployed('absent'), 'not-registered'], [deployed('waiting'), 'waiting'], [deployed('paused'), 'paused'], [deployed('active'), 'active'],
    ];
    for (const [stage, name] of names) expect(stageName(stage), name).toBe(name);
    expect(stageOf(new EngineUnavailable('ENGINE_NOT_CONNECTED', 'x'))).toEqual({ kind: 'not_connected' });
    for (const error of [new EngineUnavailable('ENGINE_UNAVAILABLE', 'x'), new EngineUnavailable('RATE_LIMIT', 'x'), new EngineUnavailable('BAD_ANSWER', 'x'), new Error('ENGINE_NOT_CONNECTED'), 'ENGINE_NOT_CONNECTED', undefined]) {
      expect(stageOf(error)).toEqual({ kind: 'unread' });
    }
  });

  it('says each in one sentence, and in every one that the engine has not been audited', () => {
    expect(NOT_AUDITED).toBe('It has not been audited.');
    const words: [Stage, string][] = [
      [{ kind: 'reading' }, 'Where the GHOST engine stands on the ledger is being read. It has not been audited.'],
      [{ kind: 'not_connected' }, 'This site is not connected to the GHOST engine. It has not been audited.'],
      [{ kind: 'unread' }, 'Where the GHOST engine stands on the ledger could not be read just now. It has not been audited.'],
      [{ kind: 'read', standing: { program: 'absent', ring: 'absent' } }, 'The engine\'s program is not on the ledger this site reads, so nothing can be launched yet. It has not been audited.'],
      [{ kind: 'read', standing: { program: 'absent', ring: 'active' } }, 'The engine\'s program is not on the ledger this site reads, so nothing can be launched yet. It has not been audited.'],
      [deployed('absent'), `The engine's program is on the ledger. Its ring is not registered with the shielded pool, so nothing can be launched yet. It has not been audited.${REPLACEABLE}`],
      [
        deployed('waiting'),
        `The engine's program is on the ledger and its ring is registered with the shielded pool. The ring waits to be activated by whoever governs the pool: until then the pool refuses everything in it, and nothing can be launched. It has not been audited.${REPLACEABLE}`,
      ],
      [deployed('paused'), `The engine's program is on the ledger. Its ring is paused: nothing moves in it, and nothing can be launched. It has not been audited.${REPLACEABLE}`],
      [deployed('active'), `The engine's program is on the ledger and its ring is active: tokens can be launched and traded. It has not been audited.${REPLACEABLE}`],
      [deployed('active', false), 'The engine\'s program is on the ledger and its ring is active: tokens can be launched and traded. It has not been audited. Nobody can replace its program.'],
      [deployed('waiting', false), 'The engine\'s program is on the ledger and its ring is registered with the shielded pool. The ring waits to be activated by whoever governs the pool: until then the pool refuses everything in it, and nothing can be launched. It has not been audited. Nobody can replace its program.'],
    ];
    for (const [stage, sentence] of words) {
      expect(stageWords(stage), stageName(stage)).toBe(sentence);
      expect(stageWords(stage).split(NOT_AUDITED), stageName(stage)).toHaveLength(2);
    }
    // Only where the ring is active does a sentence say that something can be launched; no sentence says that the engine is safe, or tested.
    for (const [stage, sentence] of words) {
      expect(/can be launched and traded/.test(sentence), stageName(stage)).toBe(stageName(stage) === 'active');
      expect(sentence, stageName(stage)).not.toMatch(/safe|secure|tested|audited by|anonymous/i);
    }
  });

  it('keeps a launch form closed until the ring is active and this site says where the engine\'s service is, and says why it is closed', () => {
    const closed: [Stage, boolean | undefined, string][] = [
      [{ kind: 'reading' }, undefined, 'Asking where the engine stands…'],
      [{ kind: 'not_connected' }, undefined, 'The GHOST engine is not connected to this site: nothing can be launched from here yet.'],
      [{ kind: 'unread' }, undefined, 'Where the engine stands could not be read just now. It is asked again by itself; until then this form stays closed.'],
      [{ kind: 'read', standing: { program: 'absent', ring: 'absent' } }, undefined, 'The engine\'s program is not on the ledger yet, so nothing can be launched. This form opens by itself when a launch can be sent.'],
      [deployed('absent'), undefined, 'The engine\'s ring is not registered yet, so nothing can be launched. This form opens by itself when a launch can be sent.'],
      [deployed('waiting'), undefined, 'The engine\'s ring waits to be activated, and nothing can be launched until it is. This form opens by itself when it is.'],
      [deployed('paused'), undefined, 'The engine\'s ring is paused, and nothing can be launched while it is. This form opens by itself when a launch can be sent.'],
      [deployed('active'), false, 'The engine\'s ring is active, but the service that opens its markets is not connected to this site: nothing can be launched from here yet. This form opens by itself when it is.'],
      [deployed('active'), undefined, 'The engine\'s ring is active, but this site did not say where the engine\'s service is just now. It is asked again by itself; until then this form stays closed.'],
    ];
    for (const [stage, connected, why] of closed) expect(whyClosed(stage, connected), stageName(stage)).toBe(why);
    // That the service is connected opens nothing by itself: the ring has to be active.
    for (const [stage] of closed.slice(0, 7)) expect(whyClosed(stage, true), stageName(stage)).not.toBeNull();
    // Open in one case, whoever may replace the program.
    expect(whyClosed(deployed('active'), true)).toBeNull();
    expect(whyClosed(deployed('active', false), true)).toBeNull();
    expect(OPENED).toBe('The engine\'s ring is active: a launch can be sent. Three transactions, each signed by you alone.');
    // A page asks again three times a minute while its form is closed: a visitor may ask thirty times.
    expect(ASK_AGAIN_MS).toBe(20_000);
  });
});

describe('the pages of the engine, as they are written', () => {
  const home = read('../web/ghost-home.html');
  const launch = read('../web/ghost-launch.html');
  const engine = read('../web/ghost-engine.html');
  const stage = read('../web/src/ghost-engine-stage.ts');

  it('carry one sentence that is true before anything was read, and say nowhere that the engine is not deployed or that no funds can use it', () => {
    expect(read('../web/partials/enginestage.html').trim()).toBe('<p class="engine-stage" id="engine-stage" data-standing="unasked">The GHOST engine has not been audited.</p>');
    for (const [name, html] of [['home', home], ['launch', launch], ['engine', engine]] as const) {
      expect(html.split('<!--#enginestage-->'), name).toHaveLength(2);
      expect(html, name).not.toMatch(/not deployed|test stage|no real funds|test keys/i);
      expect(html.match(/<meta name="description" content="[^"]* Not audited\.">/), name).not.toBeNull();
    }
    expect(engine).toContain('<span class="eyebrow">GHOST ENGINE / NOT AUDITED</span>');
  });

  it('say where a token can be launched how the keys of the engine\'s proofs were made, beside what the service can read', () => {
    const keys = 'Whoever runs the service that fills the orders can read every order. The keys that the engine\'s proofs are checked against were made by one person alone. Whoever holds what the making of them left over can make a false proof, so that person is trusted to have kept none of it.</p>';
    for (const [name, html] of [['launch', launch], ['engine', engine]] as const) expect(html.split(keys), name).toHaveLength(2);
  });

  it('hand their launch form to the watch of the stage, and send nothing from a form that is closed', () => {
    for (const page of ['pages/ghost-launch.ts', 'pages/ghost-engine.ts']) {
      const script = read(`../web/src/${page}`);
      expect(script.split('const stage = watchStage({ button: launchButton, state: byId(\'engine-launch-state\'), config: () => site.config() });'), page).toHaveLength(2);
      // The first thing the form does when it is submitted, after it kept the browser from sending it: nothing, where it is closed.
      expect(script.split('byId<HTMLFormElement>(\'engine-launch-form\').addEventListener(\'submit\', (event) => {\n  event.preventDefault();\n  // A form that is closed sends nothing, however it was submitted: the line beside it says why it is closed.\n  if (!stage.open()) return;\n'), page).toHaveLength(2);
    }
    // The front page has no form: it carries the sentence, asked once.
    const front = read('../web/src/pages/ghost-home.ts');
    expect(front.split('watchStage();')).toHaveLength(2);
    expect(front).not.toContain('watchStage({');
  });

  it('write the sentence and the form\'s line as text, close the form before anything is asked, and ask again only for a form that is closed', () => {
    expect(stage).not.toMatch(/innerHTML|insertAdjacentHTML|outerHTML/);
    expect(stage).toContain('sentence.textContent = stageWords(stage);');
    expect(stage).toContain('form.state.textContent = why;');
    expect(stage).toContain('form.button.disabled = true;');
    // Closed as the page opens, with the words of a question that is under way; opened in one place.
    expect(stage).toContain('const first = whyClosed({ kind: \'reading\' }, undefined);\n  if (first !== null) close(first, { kind: \'reading\' });');
    expect(stage.split('form.button.disabled = false;')).toHaveLength(2);
    expect(stage).toContain('if (form && !open && document.visibilityState === \'visible\') again = setTimeout(() => void look(), ASK_AGAIN_MS);');
    expect(stage).toContain('if (asking || open) return;');
  });

  it('are served where the server mounts the route: before everything else of the engine\'s, which answers that it has no such page', () => {
    const index = read('../server/src/index.ts');
    const standing = index.indexOf('api.use(\'/ghost-engine/standing\', ghostEngineStandingRouter(env.heliusRpcUrl, limiter));');
    const rest = index.indexOf('api.use(\'/ghost-engine\', ghostEngineRouter(');
    expect(standing).toBeGreaterThan(0);
    expect(rest).toBeGreaterThan(standing);
  });
});
