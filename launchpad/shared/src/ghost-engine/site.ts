/**
 * This site's own routes to the GHOST engine, as a page asks them.
 *
 * The service that runs the markets knows nobody; this site stands between
 * it and the public (`server/src/ghost-engine.ts`). This file is the other
 * end of that: what a page, or a test, asks this site, and how it reads what
 * comes back. Amounts travel as text and are whole numbers here: lamports,
 * and base units of a token.
 *
 * Nothing that comes back is taken on trust for what matters. What a market
 * is shown to be worth and what an order would get are estimates, and an
 * order names its own limit. An instruction the site hands on for a creator
 * to sign is checked before it is signed (`doorInstruction`).
 */
import { type Address, address, getAddressEncoder } from '@solana/kit';
import { ShieldedAddress } from '@heliuslabs/spr/keypair';
import { type DoorInstruction, readOpening } from './doors.js';
import type { Phase, Side } from './profile.js';

export type ShownMarket = { shown: true; slot: bigint; phase: Phase; valuation: bigint; progress: number } | { shown: false; why: 'no_such_market' | 'not_open' };
export type Estimate = { quoted: true; out: bigint; fee: bigint; price: bigint; change: bigint; graduates: boolean } | { quoted: false; why: string };
export type Opening = { ready: true; instructions: readonly DoorInstruction[] } | { ready: false; why: string };
/** What came of asking that a creator's fees be paid out. */
export type FeesAsked = 'queued' | 'asked_before' | 'no_such_ledger' | 'no_such_market';

/** What a wallet has to know of the engine before it can send it anything. All of it is public. */
export interface EngineConfig {
  /** The GHOST program. */
  readonly program: Address;
  /** The shielded address of the service that runs the program's markets: orders are encrypted to its viewing key. */
  readonly service: ShieldedAddress;
  /** The shielded address the program pays the platform's share of every fee to. */
  readonly platform: ShieldedAddress;
}

/**
 * How many markets one question for what they are shown to be worth may name
 * (`/views`). A front page of cards asks for its markets so many at a time:
 * a page of cards is then a question or two, and not a question a card.
 */
export const VIEWS_A_QUESTION = 24;

/** The site did not have an answer: the engine is not connected, did not answer, or the question was none. */
export class EngineUnavailable extends Error {
  constructor(readonly code: string, message: string) {
    super(message);
    this.name = 'EngineUnavailable';
  }
}

/** This site's routes to the engine. */
export interface EngineSite {
  /** What a wallet has to know of the engine. Throws `EngineUnavailable` where the site has not been told. */
  config(): Promise<EngineConfig>;
  market(mint: string): Promise<ShownMarket>;
  quote(mint: string, side: Side, amount: bigint): Promise<Estimate>;
  /** The opening of a market, for its creator to sign and send. The service makes it when it is asked. */
  opening(mint: string): Promise<Opening>;
  /** Tells the service a shielded address, so that it can pay it and read the orders that name it. */
  register(shielded: ShieldedAddress): Promise<boolean>;
  /** Asks that the fees owed to a market's creator be paid out. They are paid to the address the market was created with. */
  askForFees(mint: string): Promise<FeesAsked>;
}

/** A mint as the engine's doors take it: 32 bytes in hex. Throws for what is no address. */
export function mintHex(mint: string): string {
  const bytes = getAddressEncoder().encode(address(mint.trim()) as Address);
  return Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('');
}

const whole = (value: unknown): bigint => (typeof value === 'string' && /^(0|[1-9][0-9]*)$/.test(value) ? BigInt(value) : 0n);
const unhex = (text: string): Uint8Array => Uint8Array.from(text.match(/../g) ?? [], (pair) => Number.parseInt(pair, 16));

export interface EngineSiteOptions {
  /** Where the routes are: `/api/ghost-engine` on a page of this site. */
  readonly baseUrl: string;
  /** `fetch`, for tests. */
  readonly fetch?: typeof fetch;
}

/** A client of this site's routes to the engine. */
export function engineSite(options: EngineSiteOptions): EngineSite {
  const base = options.baseUrl.replace(/\/+$/, '');
  const send: typeof fetch = options.fetch ?? ((input, init) => fetch(input, init));
  async function ask(path: string, body?: unknown): Promise<Record<string, unknown>> {
    let response: Response;
    try {
      response = await send(`${base}${path}`, body === undefined ? { headers: { accept: 'application/json' } } : { method: 'POST', headers: { accept: 'application/json', 'content-type': 'application/json' }, body: JSON.stringify(body) });
    } catch {
      throw new EngineUnavailable('NO_ANSWER', 'This site did not answer.');
    }
    const answer = (await response.json().catch(() => ({}))) as { error?: { code?: string; message?: string } } & Record<string, unknown>;
    if (!response.ok) throw new EngineUnavailable(answer.error?.code ?? 'NO_ANSWER', answer.error?.message ?? 'The GHOST engine did not answer.');
    return answer;
  }
  return {
    async config() {
      const o = await ask('/config');
      const [program, service, platform] = [o['program'], o['service'], o['platform']];
      if (typeof program !== 'string' || typeof service !== 'string' || typeof platform !== 'string' || !/^[0-9a-f]{198}$/.test(service) || !/^[0-9a-f]{198}$/.test(platform)) {
        throw new EngineUnavailable('BAD_CONFIG', 'This site did not say where the GHOST engine is.');
      }
      try {
        return { program: address(program), service: ShieldedAddress.fromBytes(unhex(service)), platform: ShieldedAddress.fromBytes(unhex(platform)) };
      } catch {
        throw new EngineUnavailable('BAD_CONFIG', 'This site did not say where the GHOST engine is.');
      }
    },
    async market(mint) {
      const o = await ask(`/market/${mintHex(mint)}`);
      if (o['shown'] !== true) return { shown: false, why: o['why'] === 'not_open' ? 'not_open' : 'no_such_market' };
      return { shown: true, slot: whole(o['slot']), phase: o['phase'] === 'pool' ? 'pool' : 'curve', valuation: whole(o['valuation']), progress: typeof o['progress'] === 'number' ? o['progress'] : 0 };
    },
    async quote(mint, side, amount) {
      const o = await ask(`/quote/${mintHex(mint)}?side=${side}&amount=${amount.toString()}`);
      if (o['quoted'] !== true) return { quoted: false, why: String(o['why'] ?? '') };
      return { quoted: true, out: whole(o['out']), fee: whole(o['fee']), price: whole(o['price']), change: whole(o['change']), graduates: o['graduates'] === true };
    },
    async opening(mint) {
      const o = await ask(`/opening/${mintHex(mint)}`);
      if (o['ready'] !== true) return { ready: false, why: String(o['why'] ?? '') };
      try {
        // Read as the service's own answer is read: an instruction is a program, its data and its accounts, or nothing.
        const read = readOpening({ said: 'OPENING', instructions: o['instructions'] });
        return read.ready ? { ready: true, instructions: read.instructions } : { ready: false, why: read.why };
      } catch {
        throw new EngineUnavailable('BAD_OPENING', 'This site handed on an opening that is no instruction.');
      }
    },
    async register(shielded) {
      const o = await ask('/register', { address: Array.from(shielded.toBytes(), (b) => b.toString(16).padStart(2, '0')).join('') });
      return o['registered'] === true;
    },
    async askForFees(mint) {
      const o = await ask('/claim', { market: mintHex(mint) });
      const said = o['claim'];
      if (said === 'queued' || said === 'asked_before' || said === 'no_such_ledger' || said === 'no_such_market') return said;
      throw new EngineUnavailable('BAD_ANSWER', 'This site did not say what came of the request.');
    },
  };
}
