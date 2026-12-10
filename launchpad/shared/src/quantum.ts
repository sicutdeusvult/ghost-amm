/**
 * The key exchange of a connection, and what its name means.
 *
 * When a browser opens a connection to this site, or this server opens one to
 * a service it calls, the two ends agree on a key for it. The method they
 * settle on has a name. This file says which names are quantum-safe, and
 * reads the name out of the one place a page can read it back from: the
 * hosting edge's own account of the visitor's connection.
 *
 * One implementation: the pages, the server and the operator's scripts all
 * ask here, so "quantum-safe" means the same thing wherever it is said.
 * Nothing in this file touches the network.
 */

/** A key exchange that runs an ordinary method and a post-quantum one together and uses both results. */
export interface HybridKeyExchange {
  /** The name TLS libraries and the IANA registry use. */
  readonly name: string;
  /** Its number in the TLS registry of key exchange groups. Some servers print this instead of the name. */
  readonly codepoint: number;
  /** The ordinary half. */
  readonly classical: string;
  /** The half that is built to hold against a quantum computer. */
  readonly postQuantum: string;
}

/**
 * The hybrids TLS 1.3 has. The first is the one browsers offer and the one
 * this site's edge prefers; the other two exist for clients that must use
 * NIST curves, and count for exactly as much.
 */
export const HYBRID_KEY_EXCHANGES: readonly HybridKeyExchange[] = Object.freeze([
  { name: 'X25519MLKEM768', codepoint: 0x11ec, classical: 'X25519', postQuantum: 'ML-KEM-768' },
  { name: 'SecP256r1MLKEM768', codepoint: 0x11eb, classical: 'P-256', postQuantum: 'ML-KEM-768' },
  { name: 'SecP384r1MLKEM1024', codepoint: 0x11ed, classical: 'P-384', postQuantum: 'ML-KEM-1024' },
]);

/** The hybrid every current browser offers. */
export const PREFERRED_KEY_EXCHANGE = 'X25519MLKEM768';

/**
 * The draft that came before the standard: X25519 with Kyber-768. A few old
 * clients still send it. It is a hybrid, and is counted as one.
 */
const DRAFT_HYBRID = 'X25519Kyber768Draft00';

/** The ordinary key exchanges, by registry number, for a server that prints the number. */
const CLASSICAL_CODEPOINTS: Readonly<Record<number, string>> = Object.freeze({
  0x0017: 'P-256',
  0x0018: 'P-384',
  0x0019: 'P-521',
  0x001d: 'X25519',
  0x001e: 'X448',
  0x0100: 'ffdhe2048',
  0x0101: 'ffdhe3072',
  0x0102: 'ffdhe4096',
});

/** Other spellings of the ordinary ones, as different libraries write them. */
const CLASSICAL_NAMES: Readonly<Record<string, string>> = Object.freeze({
  x25519: 'X25519',
  x448: 'X448',
  'p-256': 'P-256',
  p256: 'P-256',
  prime256v1: 'P-256',
  secp256r1: 'P-256',
  'p-384': 'P-384',
  p384: 'P-384',
  secp384r1: 'P-384',
  'p-521': 'P-521',
  p521: 'P-521',
  secp521r1: 'P-521',
  ffdhe2048: 'ffdhe2048',
  ffdhe3072: 'ffdhe3072',
  ffdhe4096: 'ffdhe4096',
});

/**
 * What a key exchange is.
 *  - `hybrid`: an ordinary method and a post-quantum one, both in the key.
 *  - `post-quantum`: a post-quantum method on its own.
 *  - `classical`: an ordinary method only. Encrypted, and not quantum-safe.
 *  - `unknown`: a name this file does not know, or none at all. Never counted as safe.
 */
export type KeyExchangeKind = 'hybrid' | 'post-quantum' | 'classical' | 'unknown';

/** True for the two kinds a recording cannot be opened from later by breaking the ordinary method alone. */
export function isQuantumSafe(kind: KeyExchangeKind): boolean {
  return kind === 'hybrid' || kind === 'post-quantum';
}

/**
 * A key exchange's name as this site writes it. A registry number
 * (`0x11ec`, as some servers print a group they have no name for) becomes its
 * name, and the spellings of the ordinary curves become one. Anything else is
 * returned as it came, trimmed, and at most forty characters of it; nothing
 * at all is null.
 */
export function nameOfKeyExchange(raw: string | null | undefined): string | null {
  const text = (raw ?? '').trim();
  if (!text || text.toLowerCase() === 'none') return null;
  const hex = /^0x([0-9a-f]{1,4})$/i.exec(text);
  if (hex) {
    const codepoint = Number.parseInt(hex[1] as string, 16);
    const hybrid = HYBRID_KEY_EXCHANGES.find((entry) => entry.codepoint === codepoint);
    if (hybrid) return hybrid.name;
    if (codepoint === 0x6399 || codepoint === 0xfe31) return DRAFT_HYBRID;
    return CLASSICAL_CODEPOINTS[codepoint] ?? text.toLowerCase();
  }
  const lower = text.toLowerCase();
  const hybrid = HYBRID_KEY_EXCHANGES.find((entry) => entry.name.toLowerCase() === lower);
  if (hybrid) return hybrid.name;
  if (lower === DRAFT_HYBRID.toLowerCase()) return DRAFT_HYBRID;
  return CLASSICAL_NAMES[lower] ?? text.slice(0, 40);
}

/** The hybrid a name stands for, with its two halves, or undefined when it is not one of the three. */
export function hybridByName(name: string | null | undefined): HybridKeyExchange | undefined {
  const canonical = nameOfKeyExchange(name);
  return HYBRID_KEY_EXCHANGES.find((entry) => entry.name === canonical);
}

/**
 * What kind of key exchange a name is. Only a name this file knows is called
 * safe or ordinary: one it has never seen is `unknown`, because a page that
 * guessed "safe" from an unfamiliar word would be asserting, not reading back.
 */
export function kindOfKeyExchange(raw: string | null | undefined): KeyExchangeKind {
  const name = nameOfKeyExchange(raw);
  if (!name) return 'unknown';
  if (HYBRID_KEY_EXCHANGES.some((entry) => entry.name === name) || name === DRAFT_HYBRID) return 'hybrid';
  // ML-KEM on its own: MLKEM512, MLKEM768, MLKEM1024.
  if (/^ml-?kem-?(512|768|1024)$/i.test(name)) return 'post-quantum';
  if (Object.values(CLASSICAL_NAMES).includes(name)) return 'classical';
  return 'unknown';
}

/** How one connection was keyed, as far as it could be read back. */
export interface ConnectionReading {
  readonly kind: KeyExchangeKind;
  /** The key exchange's name, or null when none was read. */
  readonly keyExchange: string | null;
  /** The protocol as the other end names it, for instance "TLSv1.3". Null when it was not read. */
  readonly protocol: string | null;
}

/** A reading that says nothing was read. It is never shown as either safe or ordinary. */
export const NOT_READ: ConnectionReading = Object.freeze({ kind: 'unknown', keyExchange: null, protocol: null });

/** "TLSv1.3" and "TLS 1.3" as "TLS 1.3". Anything that is not a TLS version is null. */
export function protocolText(raw: string | null | undefined): string | null {
  const match = /^tls\s*v?\s*(1\.[0-3])$/i.exec((raw ?? '').trim());
  return match ? `TLS ${match[1] as string}` : null;
}

/** One reading from a name and a protocol, each as some server wrote it. */
export function readingOf(keyExchange: string | null | undefined, protocol: string | null | undefined): ConnectionReading {
  const name = nameOfKeyExchange(keyExchange);
  const kind = kindOfKeyExchange(name);
  // A hybrid exists in TLS 1.3 only. A lower version beside a hybrid's name is two facts that
  // cannot both be true, so neither is believed.
  const version = protocolText(protocol);
  if (isQuantumSafe(kind) && version !== null && version !== 'TLS 1.3') return NOT_READ;
  return { kind, keyExchange: name, protocol: version };
}

/**
 * Reads what a hosting edge says about the connection a request arrived on.
 *
 * Two forms are understood. The first is the trace a Cloudflare edge serves
 * at `/cdn-cgi/trace`, which is where this site is hosted: lines of
 * `name=value`, with `kex` for the key exchange and `tls` for the protocol.
 * The second is a small JSON object with the same two names, for a
 * deployment behind something else (docs/DEPLOY_RENDER.md shows the line that
 * makes nginx write one).
 *
 * Anything else is null: an error page, a page of this site served in place
 * of an address that does not exist, an empty answer. Null means "not read".
 */
export function readEdgeTrace(text: string): ConnectionReading | null {
  const body = text.trim();
  if (!body || body.length > 8192) return null;
  if (body.startsWith('{')) {
    let parsed: unknown;
    try {
      parsed = JSON.parse(body);
    } catch {
      return null;
    }
    if (typeof parsed !== 'object' || parsed === null) return null;
    const { kex, tls } = parsed as { kex?: unknown; tls?: unknown };
    if (typeof kex !== 'string') return null;
    return readingOf(kex, typeof tls === 'string' ? tls : null);
  }
  const fields = new Map<string, string>();
  for (const line of body.split(/\r?\n/)) {
    const text = line.trim();
    if (!text) continue;
    // A browser's own description of itself is one of the lines, and can be long. A name the edge
    // adds later may carry a digit or a hyphen, and must not turn every reading into "not read".
    const match = /^([A-Za-z][A-Za-z0-9_.-]{0,31})=(.{0,2048})$/.exec(text);
    // One line that is not `name=value` and this is not a trace: a page of markup, most likely.
    if (!match) return null;
    fields.set(match[1] as string, (match[2] as string).trim());
  }
  const kex = fields.get('kex');
  if (kex === undefined) return null;
  return readingOf(kex, fields.get('tls') ?? null);
}

/**
 * The list of groups, in OpenSSL's own notation, that makes a TLS client
 * offer the hybrids and nothing else. Used by the server only when the
 * operator has asked it to refuse every upstream that has none of them.
 */
export const HYBRID_ONLY_GROUPS = HYBRID_KEY_EXCHANGES.map((entry) => entry.name).join(':');
