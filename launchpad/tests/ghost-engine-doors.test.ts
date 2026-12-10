/**
 * The client of the service's doors, held against a run of the engine: every
 * question the run asked is the question this client sends, byte for byte,
 * and every answer the run's service gave is read by this client without
 * loss.
 */
import { describe, expect, it } from 'vitest';
import { DoorError, QUESTIONS, ghostDoors, isHex32, readClaim, readMarket, readOpening, readQuote, readRegister, readStatus, readWork } from '../shared/src/ghost-engine/doors.js';
import { type Exchange, NO_RUN, RUN, exchanges } from './ghost-engine-run.js';

/** A service that says what the run's service said: one exchange, and what the client sent for it. */
function replay(e: Exchange, sent: { method?: string; url?: string; body?: string }): typeof fetch {
  return (async (url: string | URL | Request, init?: RequestInit) => {
    sent.method = init?.method ?? 'GET';
    sent.url = String(url);
    sent.body = typeof init?.body === 'string' ? init.body : '';
    if (e.status === 0) throw new TypeError('the connection was closed');
    return new Response(e.answer, { status: e.status, headers: { 'content-type': 'application/json' } });
  }) as typeof fetch;
}

/** The answer as text again, member for member in the order the service gives them. */
function again(door: string, answer: unknown): string {
  const text = (o: Record<string, unknown>): string => JSON.stringify(Object.fromEntries(Object.entries(o).map(([k, v]) => [k, typeof v === 'bigint' ? v.toString() : v])));
  if (door === '/status') {
    const s = answer as ReturnType<typeof readStatus>;
    return text({ said: 'STATUS', read: s.read, leaves: s.leaves, markets: s.markets, open: s.open, orders: s.orders, unread: s.unread, addresses: s.addresses, asked: s.asked, set_aside: s.setAside, pool_proofs: s.poolProofs, wallet: s.wallet });
  }
  if (door === '/market') {
    const m = answer as ReturnType<typeof readMarket>;
    return m.shown ? text({ said: 'MARKET', slot: m.slot, phase: m.phase, valuation: m.valuation }) : text({ said: 'NO-MARKET', why: m.why });
  }
  if (door === '/quote') {
    const q = answer as ReturnType<typeof readQuote>;
    return q.quoted ? text({ said: 'QUOTE', out: q.out, fee: q.fee, price: q.price, change: q.change, graduates: q.graduates ? '1' : '0' }) : text({ said: 'NO-QUOTE', why: q.why });
  }
  if (door === '/register') {
    const r = answer as ReturnType<typeof readRegister>;
    return r.registered ? text({ said: 'REGISTERED', orders_read: r.ordersRead }) : text({ said: 'NOT-AN-ADDRESS' });
  }
  if (door === '/claim') return text({ said: { queued: 'QUEUED', asked_before: 'ASKED-BEFORE', no_such_ledger: 'NO-SUCH-LEDGER', no_such_market: 'NO-SUCH-MARKET' }[answer as ReturnType<typeof readClaim>] });
  if (door === '/opening') {
    const o = answer as ReturnType<typeof readOpening>;
    return o.ready ? JSON.stringify({ said: 'OPENING', instructions: o.instructions.map((i) => ({ program: i.program, data: i.data, accounts: i.accounts })) }) : text({ said: 'NOT-READY', why: o.why });
  }
  return text({ said: 'WORKED', turn: answer });
}
/** The same JSON, whatever order its members stand in. */
const sorted = (text: string): unknown => {
  const order = (v: unknown): unknown => (Array.isArray(v) ? v.map(order) : v && typeof v === 'object' ? Object.fromEntries(Object.entries(v as object).sort(([a], [b]) => a.localeCompare(b)).map(([k, x]) => [k, order(x)])) : v);
  return order(JSON.parse(text));
};

describe('the doors of the service', () => {
  it('asks each door the way the service expects', () => {
    const mint = '47'.repeat(32);
    expect(QUESTIONS.status()).toEqual(['GET', '/status', undefined]);
    expect(QUESTIONS.market(mint)).toEqual(['POST', '/market', `{"market":"${mint}"}`]);
    expect(QUESTIONS.quote(mint, 'buy', 1_000_000_000n)).toEqual(['POST', '/quote', `{"market":"${mint}","side":"buy","amount":"1000000000"}`]);
    expect(QUESTIONS.claim(mint, 'creator')).toEqual(['POST', '/claim', `{"market":"${mint}","ledger":"creator"}`]);
    expect(QUESTIONS.work()).toEqual(['POST', '/work', '{}']);
    expect(isHex32('ab'.repeat(32)) && !isHex32('AB'.repeat(32)) && !isHex32(mint.slice(2))).toBe(true);
  });

  it('refuses an answer it does not know, member for member', () => {
    expect(() => readMarket({ said: 'MARKET', slot: '192', phase: 'curve' })).toThrow(DoorError);
    expect(() => readMarket({ said: 'MARKET', slot: '192', phase: 'moon', valuation: '1' })).toThrow(DoorError);
    expect(() => readMarket({ said: 'MARKET', slot: 192, phase: 'curve', valuation: '1' })).toThrow(DoorError);
    expect(() => readMarket({ said: 'MARKET', slot: '192', phase: 'curve', valuation: '1', more: 'x' })).toThrow(DoorError);
    expect(() => readQuote({ said: 'QUOTE', out: '-1', fee: '1', price: '1', change: '0', graduates: '0' })).toThrow(DoorError);
    expect(() => readQuote({ said: 'NO-QUOTE', why: 'because' })).toThrow(DoorError);
    expect(() => readStatus({ said: 'STATUS', read: '1' })).toThrow(DoorError);
    expect(() => readClaim({ said: 'PAID' })).toThrow(DoorError);
    expect(() => readOpening({ said: 'OPENING', instructions: [] })).toThrow(DoorError);
    expect(() => readOpening({ said: 'OPENING', instructions: [{ program: 'zz', data: '', accounts: [] }] })).toThrow(DoorError);
    expect(() => readWork({ said: 'WORKED' })).toThrow(DoorError);
    expect(readMarket({ said: 'NO-MARKET', why: 'not_open' })).toEqual({ shown: false, why: 'not_open' });
  });

  it('says so when the service does not answer, or answers as no door does', async () => {
    const down = ghostDoors({ baseUrl: 'http://127.0.0.1:9', fetch: (async () => { throw new TypeError('refused'); }) as typeof fetch });
    await expect(down.status()).rejects.toMatchObject({ name: 'DoorError', status: 0 });
    const odd = ghostDoors({ baseUrl: 'http://127.0.0.1:9', fetch: (async () => new Response('<html>', { status: 200 })) as typeof fetch });
    await expect(odd.status()).rejects.toMatchObject({ name: 'DoorError', status: 200 });
    const full = ghostDoors({ baseUrl: 'http://127.0.0.1:9/', fetch: (async () => new Response('{"said":"NOT-NOW"}', { status: 503 })) as typeof fetch });
    await expect(full.work()).rejects.toMatchObject({ name: 'DoorError', status: 503, said: 'NOT-NOW' });
    expect(() => ghostDoors({ baseUrl: 'http://127.0.0.1:9/status' })).toThrow(TypeError);
  });
});

describe.skipIf(!RUN)('the doors of the service against a run of the engine', () => {
  it('sends every question of the run as the run sent it, and reads every answer the service gave', async () => {
    const all = exchanges();
    const count = { asked: 0, answered: 0, unanswered: 0, turnedAway: 0, notTyped: 0 };
    const doors = new Set<string>();
    for (const e of all) {
      const sent: { method?: string; url?: string; body?: string } = {};
      const client = ghostDoors({ baseUrl: 'http://127.0.0.1:1', fetch: replay(e, sent) });
      if (e.notAQuestion !== undefined) {
        // What is no question is answered by the door alone: a status that is not 200, and one word.
        expect(e.status).not.toBe(200);
        await expect(client.status()).rejects.toMatchObject({ name: 'DoorError', status: e.status, said: (JSON.parse(e.answer) as { said: string }).said });
        count.turnedAway += 1;
        continue;
      }
      count.asked += 1;
      doors.add(`${e.method} ${e.door}`);
      const q = e.body === '' ? {} : (JSON.parse(e.body) as Record<string, string>);
      // A question this client cannot ask, because it asks only what has a meaning: its answer is still read.
      const typed = !(e.door === '/quote' && (!['buy', 'sell'].includes(q['side'] ?? '') || !/^(0|[1-9][0-9]*)$/.test(q['amount'] ?? ''))) && !(e.door === '/claim' && !['creator', 'platform'].includes(q['ledger'] ?? ''));
      let call: (() => Promise<unknown>) | undefined;
      if (e.door === '/status') call = () => client.status();
      else if (e.door === '/market') call = () => client.market(q['market'] ?? '');
      else if (e.door === '/quote') call = () => client.quote(q['market'] ?? '', q['side'] as 'buy' | 'sell', BigInt(q['amount'] ?? '0'));
      else if (e.door === '/register') call = () => client.register(q['address'] ?? '');
      else if (e.door === '/claim') call = () => client.claim(q['market'] ?? '', q['ledger'] as 'creator' | 'platform');
      else if (e.door === '/opening') call = () => client.opening(q['market'] ?? '');
      else if (e.door === '/work') call = () => client.work();
      expect(call, `a door this client does not know: ${e.door}`).toBeDefined();
      if (!typed) {
        const o = JSON.parse(e.answer) as Record<string, unknown>;
        expect(sorted(again(e.door, e.door === '/quote' ? readQuote(o) : readClaim(o)))).toEqual(sorted(e.answer));
        count.notTyped += 1;
        continue;
      }
      if (e.status === 0) {
        await expect(call?.()).rejects.toMatchObject({ name: 'DoorError', status: 0 });
        count.unanswered += 1;
      } else {
        expect(e.status).toBe(200);
        const answer = await call?.();
        expect(sorted(again(e.door, answer))).toEqual(sorted(e.answer));
        count.answered += 1;
      }
      expect(`${sent.method} ${sent.url} ${sent.body}`).toBe(`${e.method} http://127.0.0.1:1${e.door} ${e.body}`);
    }
    // All seven doors were asked in the run, and every exchange is accounted for here.
    expect([...doors].sort()).toEqual(['GET /status', 'POST /claim', 'POST /market', 'POST /opening', 'POST /quote', 'POST /register', 'POST /work']);
    expect(count.asked).toBe(count.answered + count.unanswered + count.notTyped);
    expect(count.answered).toBeGreaterThanOrEqual(80);
    expect(count.turnedAway).toBeGreaterThanOrEqual(10);
    expect(count.unanswered).toBeGreaterThanOrEqual(3);
    console.log(`doors: ${count.asked} questions of the run (${count.answered} answered and read, ${count.unanswered} that got no answer, ${count.notTyped} this client cannot ask), ${count.turnedAway} things that were no question`);
  });
});

if (!RUN) describe('the doors of the service against a run of the engine', () => {
  it.skip(NO_RUN, () => {});
});
