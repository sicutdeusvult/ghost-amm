/**
 * The doors of the GHOST service, as a client sees them.
 *
 * The service that runs GHOST markets is a process with seven doors, asked
 * over HTTP with JSON. This file asks at them and reads what comes back, and
 * nothing else: it holds no key and builds no transaction.
 *
 * Two of the doors are for the public: `/market`, which shows what a market
 * is worth, in steps and rounded, and `/quote`, which says what an order
 * would get against what is shown. Three are for whoever takes part:
 * `/register` gives the service a shielded address to pay, `/opening` hands a
 * creator the instructions that open her market, `/claim` asks for a fee
 * ledger to be paid out. Two are for whoever runs the service and for nobody
 * else: `/status` and `/work`. Their answers move with every order and every
 * fill, so a page the public can reach must never pass them on.
 *
 * Every member of an answer is text, amounts too: an amount does not fit the
 * numbers of every language. This file turns them into `bigint` and refuses
 * an answer it does not know, member for member.
 */

import type { Phase, Side } from './profile.js';

/** A 32-byte value in lower-case hex, as the doors take a mint. */
export type Hex32 = string;

/** What the service says of itself. For whoever runs it. */
export interface ServiceStatus {
  /** Instructions of the pool and of GHOST it has read. */
  readonly read: bigint;
  /** Leaves of the pool's tree it has followed. */
  readonly leaves: bigint;
  /** Markets it knows, and those of them it runs. */
  readonly markets: bigint;
  readonly open: bigint;
  /** Orders it holds, and orders it cannot read yet because nobody gave it their address. */
  readonly orders: bigint;
  readonly unread: bigint;
  /** Shielded addresses it was given. */
  readonly addresses: bigint;
  /** Fee ledgers it was asked to pay and has not paid yet. */
  readonly asked: bigint;
  /** Orders it has set aside for good. */
  readonly setAside: bigint;
  /** Proofs for the pool it has made in this life. */
  readonly poolProofs: bigint;
  /** Lamports its wallet holds: what it pays its deliveries from. */
  readonly wallet: bigint;
}

/** What the public is shown of a market, or why nothing is shown. */
export type MarketAnswer =
  | { readonly shown: true; readonly slot: bigint; readonly phase: Phase; readonly valuation: bigint }
  | { readonly shown: false; readonly why: 'no_such_market' | 'not_open' };

/** What an order would get against what is shown, or why the service says nothing. */
export type QuoteAnswer =
  | { readonly quoted: true; readonly out: bigint; readonly fee: bigint; readonly price: bigint; readonly change: bigint; readonly graduates: boolean }
  | { readonly quoted: false; readonly why: 'not_a_question' | 'not_open' | 'not_fillable' | 'too_small' };

/** A shielded address was taken, with the orders the service could read at once because of it; or it is none. */
export type RegisterAnswer = { readonly registered: true; readonly ordersRead: bigint } | { readonly registered: false };

/** What became of asking for a fee ledger to be paid. */
export type ClaimAnswer = 'queued' | 'asked_before' | 'no_such_ledger' | 'no_such_market';

/** One account an instruction names. */
export interface DoorAccount {
  readonly key: Hex32;
  readonly signer: boolean;
  readonly writable: boolean;
}
/** One instruction as the service hands it out: for its creator to sign and send. */
export interface DoorInstruction {
  readonly program: Hex32;
  /** The instruction's data, in hex. */
  readonly data: string;
  readonly accounts: readonly DoorAccount[];
}
/** The instructions that open a market, or why there are none yet. */
export type OpeningAnswer = { readonly ready: true; readonly instructions: readonly DoorInstruction[] } | { readonly ready: false; readonly why: string };

/** The door did not answer as a door of the service does. `status` is the HTTP status, 0 if there was none. */
export class DoorError extends Error {
  constructor(
    readonly door: string,
    readonly status: number,
    readonly said: string,
    message: string,
  ) {
    super(message);
    this.name = 'DoorError';
  }
}

/** How to reach a service. */
export interface DoorsOptions {
  /** Where its door is, as `http://host:port`. It listens on its own machine: put what asks it beside it. */
  readonly baseUrl: string;
  /** What asks: `fetch` by default. */
  readonly fetch?: typeof fetch;
  /** How long to wait for an answer, in milliseconds. 10 seconds by default. */
  readonly timeoutMs?: number;
}

export interface GhostDoors {
  /** For whoever runs the service. */
  status(): Promise<ServiceStatus>;
  market(mint: Hex32): Promise<MarketAnswer>;
  quote(mint: Hex32, side: Side, amount: bigint): Promise<QuoteAnswer>;
  register(address: string): Promise<RegisterAnswer>;
  claim(mint: Hex32, ledger: 'creator' | 'platform'): Promise<ClaimAnswer>;
  opening(mint: Hex32): Promise<OpeningAnswer>;
  /** For whoever runs the service: asks it for a turn, and says what the turn came to. */
  work(): Promise<string>;
}

type Members = Readonly<Record<string, unknown>>;

const HEX32 = /^[0-9a-f]{64}$/;
const NUMBER = /^(0|[1-9][0-9]*)$/;

/** Whether a string is 32 bytes in lower-case hex. */
export function isHex32(value: string): value is Hex32 {
  return HEX32.test(value);
}

function refuse(door: string, status: number, said: string, why: string): never {
  throw new DoorError(door, status, said, `${door}: ${why}`);
}

/** The members of an answer, which must be exactly these, each a text. */
function texts(door: string, status: number, said: string, o: Members, names: readonly string[]): Record<string, string> {
  const have = Object.keys(o).filter((k) => k !== 'said');
  if (have.length !== names.length || !names.every((n) => typeof o[n] === 'string')) {
    refuse(door, status, said, `an answer ${said} with other members than ${names.join(', ') || 'none'}: ${have.join(', ') || 'none'}`);
  }
  return Object.fromEntries(names.map((n) => [n, o[n] as string]));
}

function amount(door: string, said: string, name: string, text: string): bigint {
  if (!NUMBER.test(text)) refuse(door, 200, said, `the member ${name} of an answer ${said} is no amount`);
  return BigInt(text);
}

function oneOf<T extends string>(door: string, said: string, text: string, among: readonly T[]): T {
  if (!(among as readonly string[]).includes(text)) refuse(door, 200, said, `an answer ${said} that says ${JSON.stringify(text.slice(0, 80))}`);
  return text as T;
}

/** Reads the answer to `/status`. */
export function readStatus(o: Members): ServiceStatus {
  const said = String(o['said']);
  if (said !== 'STATUS') refuse('/status', 200, said, `answered ${said}`);
  const t = texts('/status', 200, said, o, ['read', 'leaves', 'markets', 'open', 'orders', 'unread', 'addresses', 'asked', 'set_aside', 'pool_proofs', 'wallet']);
  const n = (name: string): bigint => amount('/status', said, name, t[name] as string);
  return {
    read: n('read'), leaves: n('leaves'), markets: n('markets'), open: n('open'), orders: n('orders'), unread: n('unread'),
    addresses: n('addresses'), asked: n('asked'), setAside: n('set_aside'), poolProofs: n('pool_proofs'), wallet: n('wallet'),
  };
}

/** Reads the answer to `/market`. */
export function readMarket(o: Members): MarketAnswer {
  const said = String(o['said']);
  if (said === 'MARKET') {
    const t = texts('/market', 200, said, o, ['slot', 'phase', 'valuation']);
    return {
      shown: true,
      slot: amount('/market', said, 'slot', t['slot'] as string),
      phase: oneOf('/market', said, t['phase'] as string, ['curve', 'pool'] as const),
      valuation: amount('/market', said, 'valuation', t['valuation'] as string),
    };
  }
  if (said === 'NO-MARKET') {
    const t = texts('/market', 200, said, o, ['why']);
    return { shown: false, why: oneOf('/market', said, t['why'] as string, ['no_such_market', 'not_open'] as const) };
  }
  return refuse('/market', 200, said, `answered ${said}`);
}

/** Reads the answer to `/quote`. */
export function readQuote(o: Members): QuoteAnswer {
  const said = String(o['said']);
  if (said === 'QUOTE') {
    const t = texts('/quote', 200, said, o, ['out', 'fee', 'price', 'change', 'graduates']);
    const n = (name: string): bigint => amount('/quote', said, name, t[name] as string);
    return { quoted: true, out: n('out'), fee: n('fee'), price: n('price'), change: n('change'), graduates: oneOf('/quote', said, t['graduates'] as string, ['0', '1'] as const) === '1' };
  }
  if (said === 'NO-QUOTE') {
    const t = texts('/quote', 200, said, o, ['why']);
    return { quoted: false, why: oneOf('/quote', said, t['why'] as string, ['not_a_question', 'not_open', 'not_fillable', 'too_small'] as const) };
  }
  return refuse('/quote', 200, said, `answered ${said}`);
}

/** Reads the answer to `/register`. */
export function readRegister(o: Members): RegisterAnswer {
  const said = String(o['said']);
  if (said === 'REGISTERED') {
    const t = texts('/register', 200, said, o, ['orders_read']);
    return { registered: true, ordersRead: amount('/register', said, 'orders_read', t['orders_read'] as string) };
  }
  if (said === 'NOT-AN-ADDRESS') {
    texts('/register', 200, said, o, []);
    return { registered: false };
  }
  return refuse('/register', 200, said, `answered ${said}`);
}

/** Reads the answer to `/claim`. */
export function readClaim(o: Members): ClaimAnswer {
  const said = String(o['said']);
  const known: Readonly<Record<string, ClaimAnswer>> = { QUEUED: 'queued', 'ASKED-BEFORE': 'asked_before', 'NO-SUCH-LEDGER': 'no_such_ledger', 'NO-SUCH-MARKET': 'no_such_market' };
  const answer = known[said];
  if (answer === undefined) return refuse('/claim', 200, said, `answered ${said}`);
  texts('/claim', 200, said, o, []);
  return answer;
}

/** Reads the answer to `/opening`. */
export function readOpening(o: Members): OpeningAnswer {
  const said = String(o['said']);
  if (said === 'NOT-READY') {
    const t = texts('/opening', 200, said, o, ['why']);
    return { ready: false, why: t['why'] as string };
  }
  if (said !== 'OPENING') return refuse('/opening', 200, said, `answered ${said}`);
  const list = o['instructions'];
  if (Object.keys(o).length !== 2 || !Array.isArray(list) || list.length === 0) return refuse('/opening', 200, said, 'an opening without its instructions');
  const hex = (v: unknown, what: string): string => {
    if (typeof v !== 'string' || v.length % 2 !== 0 || !/^[0-9a-f]*$/.test(v)) refuse('/opening', 200, said, `${what} that is no hex`);
    return v as string;
  };
  const key = (v: unknown, what: string): Hex32 => {
    const h = hex(v, what);
    if (h.length !== 64) refuse('/opening', 200, said, `${what} that is not 32 bytes`);
    return h;
  };
  const instructions = list.map((raw: unknown): DoorInstruction => {
    const ix = raw as Members;
    if (typeof raw !== 'object' || raw === null || Object.keys(ix).length !== 3 || !Array.isArray(ix['accounts'])) refuse('/opening', 200, said, 'an instruction that is not a program, its data and its accounts');
    const accounts = (ix['accounts'] as unknown[]).map((a: unknown): DoorAccount => {
      const m = a as Members;
      if (typeof a !== 'object' || a === null || Object.keys(m).length !== 3 || typeof m['signer'] !== 'boolean' || typeof m['writable'] !== 'boolean') refuse('/opening', 200, said, 'an account that is not a key and two flags');
      return { key: key(m['key'], 'the key of an account'), signer: m['signer'] as boolean, writable: m['writable'] as boolean };
    });
    return { program: key(ix['program'], 'a program'), data: hex(ix['data'], 'the data of an instruction'), accounts };
  });
  return { ready: true, instructions };
}

/** Reads the answer to `/work`. */
export function readWork(o: Members): string {
  const said = String(o['said']);
  if (said !== 'WORKED') return refuse('/work', 200, said, `answered ${said}`);
  return texts('/work', 200, said, o, ['turn'])['turn'] as string;
}

/** The question for each door, as it is sent: the way of asking, the door, and the body, if it has one. */
export const QUESTIONS = Object.freeze({
  status: (): readonly ['GET', '/status', undefined] => ['GET', '/status', undefined],
  market: (mint: Hex32): readonly ['POST', '/market', string] => ['POST', '/market', JSON.stringify({ market: mint })],
  quote: (mint: Hex32, side: Side, amountOf: bigint): readonly ['POST', '/quote', string] => ['POST', '/quote', JSON.stringify({ market: mint, side, amount: amountOf.toString() })],
  register: (address: string): readonly ['POST', '/register', string] => ['POST', '/register', JSON.stringify({ address })],
  claim: (mint: Hex32, ledger: 'creator' | 'platform'): readonly ['POST', '/claim', string] => ['POST', '/claim', JSON.stringify({ market: mint, ledger })],
  opening: (mint: Hex32): readonly ['POST', '/opening', string] => ['POST', '/opening', JSON.stringify({ market: mint })],
  work: (): readonly ['POST', '/work', string] => ['POST', '/work', '{}'],
});

/** A client for the doors of one service. */
export function ghostDoors(options: DoorsOptions): GhostDoors {
  const base = options.baseUrl.replace(/\/+$/, '');
  if (!/^https?:\/\/[^/]+$/.test(base)) throw new TypeError('the service is reached at http://host:port, with nothing after it');
  const ask = options.fetch ?? fetch;
  const wait = options.timeoutMs ?? 10_000;

  async function at(question: readonly [string, string, string | undefined]): Promise<Members> {
    const [method, door, body] = question;
    let response: Response;
    try {
      response = await ask(`${base}${door}`, {
        method,
        ...(body === undefined ? {} : { body, headers: { 'content-type': 'application/json' } }),
        signal: AbortSignal.timeout(wait),
      });
    } catch (cause) {
      throw new DoorError(door, 0, '', `${door}: the service did not answer (${cause instanceof Error ? cause.name : 'no answer'})`);
    }
    let answer: unknown;
    try {
      answer = JSON.parse(await response.text());
    } catch {
      return refuse(door, response.status, '', 'an answer that is no JSON');
    }
    if (typeof answer !== 'object' || answer === null || Array.isArray(answer) || typeof (answer as Members)['said'] !== 'string') return refuse(door, response.status, '', 'an answer without its word');
    const o = answer as Members;
    // What is no question is answered by the door alone, with a status that is not 200 and one word.
    if (response.status !== 200) return refuse(door, response.status, String(o['said']), `the door says ${String(o['said'])} (${response.status})`);
    return o;
  }

  return {
    status: async () => readStatus(await at(QUESTIONS.status())),
    market: async (mint) => readMarket(await at(QUESTIONS.market(mint))),
    quote: async (mint, side, amountOf) => readQuote(await at(QUESTIONS.quote(mint, side, amountOf))),
    register: async (address) => readRegister(await at(QUESTIONS.register(address))),
    claim: async (mint, ledger) => readClaim(await at(QUESTIONS.claim(mint, ledger))),
    opening: async (mint) => readOpening(await at(QUESTIONS.opening(mint))),
    work: async () => readWork(await at(QUESTIONS.work())),
  };
}
