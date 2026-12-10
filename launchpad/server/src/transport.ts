/**
 * How this server's own connections are keyed.
 *
 * A browser's connection to this site is one hop, and the page reads that one
 * back for itself (`web/src/quantum.ts`). What the browser asks for is then
 * passed on to Helius, and other things are asked of Jupiter and Pinata, each
 * over a connection this process opens. Those have key exchanges of their
 * own. This file reads them back: it opens a connection to each service, the
 * way the rest of the server does, and looks at which key exchange was
 * agreed. `/api/status` carries the answer, so the docs can state it.
 *
 * It only reads, unless the operator sets QUANTUM_SAFE_UPSTREAM=YES. Then
 * every connection this process opens offers the hybrid key exchanges and
 * nothing else, and a service that has none of them cannot be reached at
 * all: fail closed, with a line in the log that names it.
 *
 * Node 22.20 was the first of the 22 line to carry a TLS library that knows
 * the hybrids (OpenSSL 3.5). On an older one this server cannot offer them,
 * says so, and its connections are keyed the ordinary way.
 */

import { isIP } from 'node:net';
import tls from 'node:tls';

import type { TransportStatus, UpstreamKeyExchange } from '../../shared/src/api.js';
import { HELIUS_RPC, TEE_POLICY_HOST } from '../../shared/src/constants.js';
import { JUPITER_BUILD_URL } from '../../shared/src/jupiter.js';
import {
  type ConnectionReading,
  HYBRID_KEY_EXCHANGES,
  HYBRID_ONLY_GROUPS,
  NOT_READ,
  PREFERRED_KEY_EXCHANGE,
  isQuantumSafe,
  nameOfKeyExchange,
  protocolText,
  readingOf,
} from '../../shared/src/quantum.js';
import { type AppEnv, EnvError } from './env.js';

/** The host `uploads.ts` sends files to be pinned. */
const PINATA_API_HOST = 'api.pinata.cloud';

/** The ordinary key exchanges, offered alone to learn what a service falls back to. */
const CLASSICAL_GROUPS = 'X25519:P-256:P-384';

const HANDSHAKE_TIMEOUT_MS = 8_000;

/** How often the services are read again. Their key exchanges change with their operators' releases, not by the hour. */
const READ_EVERY_MS = 6 * 3_600_000;

let offersHybrid: boolean | undefined;

/** True when this Node's TLS library knows the hybrid key exchanges, so that this process can offer one. */
export function canOfferHybrid(): boolean {
  if (offersHybrid === undefined) {
    try {
      tls.createSecureContext({ ecdhCurve: PREFERRED_KEY_EXCHANGE });
      offersHybrid = true;
    } catch {
      offersHybrid = false;
    }
  }
  return offersHybrid;
}

/** True once this process has been set to offer the hybrids and nothing else. */
export function quantumSafeUpstreamRequired(): boolean {
  return tls.DEFAULT_ECDH_CURVE === HYBRID_ONLY_GROUPS;
}

/**
 * QUANTUM_SAFE_UPSTREAM=YES. From here on every TLS connection this process
 * opens, the SDKs' and `fetch`'s included, offers the hybrid key exchanges
 * and no ordinary one. It is called before the first connection is made.
 *
 * A Node that cannot offer a hybrid could then reach nothing, so the setting
 * stops the process there instead, with the reason.
 */
export function requireQuantumSafeUpstream(): void {
  if (!canOfferHybrid()) {
    throw new EnvError(
      `QUANTUM_SAFE_UPSTREAM=YES needs Node 22.20 or newer. This one (${process.version}, OpenSSL ${process.versions.openssl}) cannot offer a quantum-safe key exchange, so with the setting on it could reach nothing. Remove the setting, or run a newer Node.`,
    );
  }
  tls.DEFAULT_ECDH_CURVE = HYBRID_ONLY_GROUPS;
}

/** Where a TLS connection goes. */
export interface Target {
  readonly host: string;
  readonly port: number;
}

/** A service this server calls. */
export interface Upstream extends Target {
  /** What it is to this site, in a word or two. This is what a visitor is shown. */
  readonly name: string;
  /**
   * The same, with the host when the host is a public fact. For the log and
   * the operator's scripts. An address the operator set is never written
   * out: an RPC provider's host name can be as good as its key.
   */
  readonly label: string;
  /** True for a service the relay passes a browser's own requests on to. */
  readonly relay: boolean;
}

function targetOf(address: string | undefined): Target | null {
  if (!address) return null;
  try {
    const url = new URL(address);
    // Plain http, which the settings allow for this machine only, has no key exchange to read.
    if (url.protocol !== 'https:') return null;
    return { host: url.hostname, port: url.port ? Number(url.port) : 443 };
  } catch {
    return null;
  }
}

/**
 * The services this environment has the server call, the relay's first. One
 * entry per host: Helius answers the RPC, the Rings indexer and the prover at
 * the same one.
 */
export function upstreamsOf(env: AppEnv): Upstream[] {
  const found: Upstream[] = [];
  const add = (target: Target | null, name: string, label: string, relay: boolean): void => {
    if (!target || found.some((entry) => entry.host === target.host && entry.port === target.port)) return;
    found.push({ ...target, name, label, relay });
  };
  const helius = new URL(HELIUS_RPC).hostname;
  const rpc = targetOf(env.heliusRpcUrl);
  if (rpc) {
    if (rpc.host === helius) add(rpc, 'Helius', `Helius (${helius})`, true);
    else add(rpc, 'the RPC', 'the RPC set in SOLANA_RPC_URL', true);
  }
  const spr = targetOf(env.heliusSprUrl);
  if (spr) {
    if (spr.host === helius) add(spr, 'Helius', `Helius (${helius})`, true);
    else add(spr, 'the Rings indexer and prover', 'the Rings endpoint set in SPR_URL', true);
  }
  // The relay also fetches the prover's signed policy for the page. It is a public file.
  if (rpc) add({ host: TEE_POLICY_HOST, port: 443 }, 'the prover policy host', `the prover policy host (${TEE_POLICY_HOST})`, false);
  if (env.jupiterApiKey) {
    const jupiter = new URL(JUPITER_BUILD_URL).hostname;
    add({ host: jupiter, port: 443 }, 'Jupiter', `Jupiter (${jupiter})`, false);
  }
  if (env.pinataJwt) add({ host: PINATA_API_HOST, port: 443 }, 'Pinata', `Pinata (${PINATA_API_HOST})`, false);
  return found;
}

export interface ReadOptions {
  /**
   * The key exchanges to offer, in OpenSSL's notation. Left out, the
   * process's own setting is used, which is what the server's real
   * connections use: that is the point of the reading.
   */
  readonly groups?: string;
  /** A certificate authority to accept besides the usual ones. For a test's own server. */
  readonly ca?: string | Buffer;
  readonly timeoutMs?: number;
}

/** One service's key exchange, as far as it could be read. */
export interface UpstreamReading extends ConnectionReading {
  /**
   * Whether the service agrees a hybrid when it is offered nothing else. Null
   * when that was not asked: this Node cannot offer one, or nothing was read.
   */
  readonly offersHybrid: boolean | null;
  /** Why nothing was read, briefly. Null when something was. */
  readonly problem: string | null;
}

interface Shaken {
  readonly protocol: string | null;
  /** The key exchange, when Node can name it. */
  readonly name: string | null;
  /** True when Node could not describe the key exchange at all. */
  readonly opaque: boolean;
}

/** Opens one TLS connection, reads what was agreed, and closes it. Nothing is sent over it. */
function shake(target: Target, options: ReadOptions): Promise<Shaken> {
  return new Promise((resolve, reject) => {
    const socket = tls.connect({
      host: target.host,
      port: target.port,
      ...(isIP(target.host) === 0 ? { servername: target.host } : {}),
      ALPNProtocols: ['http/1.1'],
      ...(options.groups ? { ecdhCurve: options.groups } : {}),
      ...(options.ca ? { ca: options.ca } : {}),
    });
    let settled = false;
    const finish = (error: unknown, value?: Shaken): void => {
      if (settled) return;
      settled = true;
      clearTimeout(timer);
      socket.destroy();
      if (value) resolve(value);
      else reject(error instanceof Error ? error : new Error(String(error)));
    };
    const timer = setTimeout(() => finish(new Error('it did not answer in time')), options.timeoutMs ?? HANDSHAKE_TIMEOUT_MS);
    socket.once('secureConnect', () => {
      const info = socket.getEphemeralKeyInfo() as { type?: unknown; name?: unknown; size?: unknown } | null;
      const name = typeof info?.name === 'string' ? info.name : info?.type === 'DH' && typeof info.size === 'number' ? `ffdhe${info.size}` : null;
      finish(null, { protocol: socket.getProtocol(), name, opaque: name === null });
    });
    socket.once('error', (error) => finish(error));
  });
}

/** A failure in a few words, without anything a library may have quoted into it. */
function problemText(error: unknown): string {
  const code = (error as { code?: unknown } | null)?.code;
  const text = typeof code === 'string' && code ? code : error instanceof Error ? error.message : String(error);
  return text.replace(/[^\x20-\x7e]/g, '?').slice(0, 120);
}

/**
 * Reads how a connection from this process to a service is keyed.
 *
 * Node names an ordinary key exchange by its curve. A hybrid it cannot name:
 * it reports an empty description, which under TLS 1.3 means a key
 * encapsulation was agreed. Which one is then found by offering each hybrid
 * on its own until the service takes one, so the name that is reported is one
 * a handshake really completed with, never a guess.
 */
export async function readUpstream(target: Target, options: ReadOptions = {}): Promise<UpstreamReading> {
  const able = canOfferHybrid();
  let first: Shaken;
  try {
    first = await shake(target, options);
  } catch (error) {
    // With only hybrids on offer, a service that has none refuses the handshake. It is asked
    // again the ordinary way, so the log can say what it would have used.
    if (able && options.groups === undefined && quantumSafeUpstreamRequired()) {
      try {
        const plain = await shake(target, { ...options, groups: CLASSICAL_GROUPS });
        return { kind: 'classical', keyExchange: nameOfKeyExchange(plain.name), protocol: protocolText(plain.protocol), offersHybrid: false, problem: null };
      } catch {
        // Not reachable the ordinary way either: the first failure is the one to report.
      }
    }
    return { ...NOT_READ, offersHybrid: null, problem: problemText(error) };
  }
  // A hybrid exists in TLS 1.3 only. A service that agreed a lower version has none.
  if (first.protocol !== 'TLSv1.3') {
    return { kind: 'classical', keyExchange: nameOfKeyExchange(first.name), protocol: protocolText(first.protocol), offersHybrid: false, problem: null };
  }
  if (!first.opaque) {
    const reading = readingOf(first.name, first.protocol);
    if (isQuantumSafe(reading.kind)) return { ...reading, offersHybrid: true, problem: null };
    let offers: boolean | null = null;
    if (able && reading.kind === 'classical') {
      offers = await shake(target, { ...options, groups: HYBRID_ONLY_GROUPS }).then(
        () => true,
        () => false,
      );
    }
    return { ...reading, offersHybrid: offers, problem: null };
  }
  for (const hybrid of HYBRID_KEY_EXCHANGES) {
    const took = await shake(target, { ...options, groups: hybrid.name }).then(
      () => true,
      () => false,
    );
    if (took) return { ...readingOf(hybrid.name, first.protocol), offersHybrid: true, problem: null };
  }
  return { ...NOT_READ, protocol: protocolText(first.protocol), offersHybrid: null, problem: 'it agreed a key exchange this server has no name for' };
}

/** One service's reading as a sentence for the log, or for the operator's check. */
export function describeUpstream(upstream: Upstream, reading: UpstreamReading, required = quantumSafeUpstreamRequired()): string {
  if (isQuantumSafe(reading.kind) && reading.keyExchange) {
    return `${upstream.label} is keyed with ${reading.keyExchange}, which is quantum-safe.`;
  }
  if (reading.kind === 'classical') {
    const name = reading.keyExchange ?? 'an ordinary key exchange';
    if (reading.offersHybrid === true) {
      return `${upstream.label} is keyed with ${name}, the ordinary way. It offers a quantum-safe key exchange and did not choose it.`;
    }
    if (reading.offersHybrid === false) {
      return required
        ? `${upstream.label} offers no quantum-safe key exchange (it would use ${name}). With QUANTUM_SAFE_UPSTREAM=YES this server cannot reach it.`
        : `${upstream.label} is keyed with ${name}, the ordinary way. It offers no quantum-safe key exchange.`;
    }
    return `${upstream.label} is keyed with ${name}, the ordinary way.`;
  }
  return `${upstream.label} could not be read${reading.problem ? ` (${reading.problem})` : ''}.`;
}

/** What this process itself can and will offer, as a sentence. */
export function describeRuntime(required = quantumSafeUpstreamRequired()): string {
  if (!canOfferHybrid()) {
    return `this Node (${process.version}, OpenSSL ${process.versions.openssl}) cannot offer a quantum-safe key exchange, so this server's own connections are keyed the ordinary way. Node 22.20 or newer can.`;
  }
  return required
    ? 'QUANTUM_SAFE_UPSTREAM=YES. This server offers the hybrid key exchanges and nothing else, so a service that has none of them cannot be reached.'
    : 'this server offers a quantum-safe key exchange to every service it calls. The line for each service says whether it was agreed.';
}

/** Reads every service once. For the operator's scripts, which print the answers. */
export async function readUpstreams(env: AppEnv, options: ReadOptions = {}): Promise<Array<{ upstream: Upstream; reading: UpstreamReading }>> {
  const upstreams = upstreamsOf(env);
  const readings = await Promise.all(upstreams.map((upstream) => readUpstream(upstream, options)));
  return upstreams.map((upstream, index) => ({ upstream, reading: readings[index] as UpstreamReading }));
}

/**
 * Keeps the readings for `/api/status`. Read at start and every six hours.
 * A reading is logged the first time and whenever it changes, so the log says
 * when a service started or stopped using a hybrid and is quiet otherwise.
 */
export class Transport {
  readonly #upstreams: readonly Upstream[];
  readonly #log: (message: string) => void;
  readonly #read: (target: Target) => Promise<UpstreamReading>;
  readonly #latest = new Map<Upstream, UpstreamReading>();
  readonly #said = new Map<Upstream, string>();
  #checkedAt: number | null = null;
  #timer: ReturnType<typeof setInterval> | undefined;
  #reading: Promise<void> | undefined;

  constructor(env: AppEnv, log: (message: string) => void, read: (target: Target) => Promise<UpstreamReading> = readUpstream) {
    this.#upstreams = upstreamsOf(env);
    this.#log = log;
    this.#read = read;
  }

  start(): void {
    this.#log(`transport: ${describeRuntime()}`);
    void this.check();
    this.#timer = setInterval(() => void this.check(), READ_EVERY_MS);
    // A reading is never a reason to keep the process alive.
    this.#timer.unref();
  }

  stop(): void {
    if (this.#timer) clearInterval(this.#timer);
    this.#timer = undefined;
  }

  /** Reads every service again. One read at a time: a second call waits for the one under way. */
  check(): Promise<void> {
    this.#reading ??= this.#readAll().finally(() => {
      this.#reading = undefined;
    });
    return this.#reading;
  }

  async #readAll(): Promise<void> {
    await Promise.all(
      this.#upstreams.map(async (upstream) => {
        let reading: UpstreamReading;
        try {
          reading = await this.#read(upstream);
        } catch (error) {
          reading = { ...NOT_READ, offersHybrid: null, problem: problemText(error) };
        }
        this.#latest.set(upstream, reading);
        const sentence = describeUpstream(upstream, reading);
        if (this.#said.get(upstream) !== sentence) {
          this.#said.set(upstream, sentence);
          this.#log(`transport: ${sentence}`);
        }
      }),
    );
    this.#checkedAt = Date.now();
  }

  status(): TransportStatus {
    const upstreams: UpstreamKeyExchange[] = this.#upstreams.map((upstream) => {
      const reading = this.#latest.get(upstream) ?? NOT_READ;
      return { name: upstream.name, relay: upstream.relay, kind: reading.kind, keyExchange: reading.keyExchange };
    });
    return { required: quantumSafeUpstreamRequired(), upstreams, checkedAt: this.#checkedAt };
  }
}
