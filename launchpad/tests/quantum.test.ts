import { readFileSync } from 'node:fs';
import tls from 'node:tls';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';

import type { StatusResponse, TransportStatus } from '../shared/src/api.js';
import { BRAND } from '../shared/src/constants.js';
import {
  HYBRID_KEY_EXCHANGES,
  HYBRID_ONLY_GROUPS,
  NOT_READ,
  PREFERRED_KEY_EXCHANGE,
  hybridByName,
  isQuantumSafe,
  kindOfKeyExchange,
  nameOfKeyExchange,
  protocolText,
  readEdgeTrace,
  readingOf,
} from '../shared/src/quantum.js';
import { EnvError, readEnv } from '../server/src/env.js';
import {
  Transport,
  type UpstreamReading,
  canOfferHybrid,
  describeRuntime,
  describeUpstream,
  quantumSafeUpstreamRequired,
  readUpstream,
  requireQuantumSafeUpstream,
  upstreamsOf,
} from '../server/src/transport.js';
import { DOC_PAGES, pageForPath } from '../web/src/docs/content.js';
import { renderMarkdown } from '../web/src/docs/markdown.js';
import { docVars, upstreamKexSentence } from '../web/src/docs/vars.js';
import { NOTICE, NOTICE_DOCS_PATH, NOTICE_VERSION, acceptedLine, noticeText, readAcceptance, readingWords, writeAcceptance } from '../web/src/quantum-words.js';
import { statusFixture } from './fixtures.js';
import { type TestIdentity, type TestServer, testIdentity, testServer } from './tls-fixture.js';

/** What privacycash.fun's edge answered on 4 December 2026, with the visitor's address replaced by a documentation one. */
const EDGE_TRACE = [
  'fl=354f593',
  'h=privacycash.fun',
  'ip=203.0.113.7',
  'ts=1796383258.000',
  'visit_scheme=https',
  'uag=Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36',
  'colo=IAD',
  'sliver=none',
  'http=http/1.1',
  'loc=US',
  'tls=TLSv1.3',
  'sni=plaintext',
  'warp=off',
  'gateway=off',
  'rbi=off',
  'kex=X25519MLKEM768',
].join('\n');

const traceWith = (changes: Record<string, string | null>): string =>
  EDGE_TRACE.split('\n')
    .flatMap((line) => {
      const name = line.slice(0, line.indexOf('='));
      if (!(name in changes)) return [line];
      const value = changes[name];
      return value === null || value === undefined ? [] : [`${name}=${value}`];
    })
    .join('\n');

describe('a key exchange, by its name', () => {
  it('calls the three TLS hybrids quantum-safe, by name and by registry number', () => {
    expect(HYBRID_KEY_EXCHANGES.map((entry) => entry.name)).toEqual(['X25519MLKEM768', 'SecP256r1MLKEM768', 'SecP384r1MLKEM1024']);
    expect(PREFERRED_KEY_EXCHANGE).toBe('X25519MLKEM768');
    for (const entry of HYBRID_KEY_EXCHANGES) {
      expect(kindOfKeyExchange(entry.name), entry.name).toBe('hybrid');
      expect(kindOfKeyExchange(entry.name.toLowerCase()), entry.name).toBe('hybrid');
      expect(nameOfKeyExchange(`0x${entry.codepoint.toString(16)}`), entry.name).toBe(entry.name);
      expect(hybridByName(entry.name)?.postQuantum).toMatch(/^ML-KEM-(768|1024)$/);
    }
    // The numbers are the registry's: a server that prints 0x11ec means the first of them.
    expect(nameOfKeyExchange('0x11EC')).toBe('X25519MLKEM768');
    expect(nameOfKeyExchange('0x11eb')).toBe('SecP256r1MLKEM768');
    expect(nameOfKeyExchange('0x11ed')).toBe('SecP384r1MLKEM1024');
    expect(kindOfKeyExchange('0x6399')).toBe('hybrid');
    expect(kindOfKeyExchange('MLKEM768')).toBe('post-quantum');
    expect(HYBRID_ONLY_GROUPS).toBe('X25519MLKEM768:SecP256r1MLKEM768:SecP384r1MLKEM1024');
  });

  it('calls the ordinary ones ordinary, however they are spelled', () => {
    for (const [spelling, name] of [
      ['X25519', 'X25519'],
      ['x25519', 'X25519'],
      ['0x001d', 'X25519'],
      ['prime256v1', 'P-256'],
      ['secp256r1', 'P-256'],
      ['P-256', 'P-256'],
      ['0x0017', 'P-256'],
      ['secp384r1', 'P-384'],
      ['P-521', 'P-521'],
      ['X448', 'X448'],
      ['ffdhe2048', 'ffdhe2048'],
    ] as const) {
      expect(nameOfKeyExchange(spelling), spelling).toBe(name);
      expect(kindOfKeyExchange(spelling), spelling).toBe('classical');
      expect(isQuantumSafe(kindOfKeyExchange(spelling)), spelling).toBe(false);
    }
  });

  it('never calls a name it does not know safe', () => {
    for (const unknown of ['', '   ', 'none', 'QUANTUM', 'X25519MLKEM', 'MLKEM', 'kyber', 'hybrid', 'post-quantum', '0xffff', 'X25519MLKEM768 ; DROP', undefined, null]) {
      expect(kindOfKeyExchange(unknown), String(unknown)).toBe('unknown');
    }
    expect(nameOfKeyExchange('none')).toBeNull();
    expect(nameOfKeyExchange('x'.repeat(500))).toHaveLength(40);
    expect(isQuantumSafe('unknown')).toBe(false);
    expect(isQuantumSafe('hybrid')).toBe(true);
    expect(isQuantumSafe('post-quantum')).toBe(true);
  });

  it('does not believe a hybrid beside a TLS version that has none', () => {
    expect(readingOf('X25519MLKEM768', 'TLSv1.3')).toEqual({ kind: 'hybrid', keyExchange: 'X25519MLKEM768', protocol: 'TLS 1.3' });
    expect(readingOf('X25519MLKEM768', 'TLSv1.2')).toEqual(NOT_READ);
    expect(readingOf('X25519', 'TLSv1.2')).toEqual({ kind: 'classical', keyExchange: 'X25519', protocol: 'TLS 1.2' });
    expect(protocolText('TLSv1.3')).toBe('TLS 1.3');
    expect(protocolText('TLS 1.3')).toBe('TLS 1.3');
    expect(protocolText('SSLv3')).toBeNull();
    expect(protocolText('<b>')).toBeNull();
  });
});

describe('the edge’s account of a connection', () => {
  it('is read for its key exchange and its protocol, and for nothing else', () => {
    const reading = readEdgeTrace(EDGE_TRACE);
    expect(reading).toEqual({ kind: 'hybrid', keyExchange: 'X25519MLKEM768', protocol: 'TLS 1.3' });
    // The visitor's address and browser are in the answer. They are not in what is read out of it.
    expect(JSON.stringify(reading)).not.toMatch(/203\.0\.113\.7|Mozilla|IAD/);
  });

  it('says so when the browser did not use the hybrid', () => {
    expect(readEdgeTrace(traceWith({ kex: 'X25519' }))).toEqual({ kind: 'classical', keyExchange: 'X25519', protocol: 'TLS 1.3' });
    expect(readEdgeTrace(traceWith({ kex: 'P-256', tls: 'TLSv1.2' }))).toEqual({ kind: 'classical', keyExchange: 'P-256', protocol: 'TLS 1.2' });
  });

  it('reads a long description of the browser without losing the rest', () => {
    const long = traceWith({ uag: `Mozilla/5.0 ${'(a very long product token) '.repeat(40)}` });
    expect(long.length).toBeGreaterThan(1200);
    expect(readEdgeTrace(long)?.kind).toBe('hybrid');
  });

  it('is still read when the edge adds a line it did not have before', () => {
    const more = `${EDGE_TRACE}\nhttp3=on\nx-edge-new.field=1\n\nEarlyHints=off`;
    expect(readEdgeTrace(more)).toEqual({ kind: 'hybrid', keyExchange: 'X25519MLKEM768', protocol: 'TLS 1.3' });
    expect(readEdgeTrace(EDGE_TRACE.replace(/\n/g, '\r\n'))).toEqual({ kind: 'hybrid', keyExchange: 'X25519MLKEM768', protocol: 'TLS 1.3' });
    // The last line named wins, as it would for anything that reads the trace top to bottom.
    expect(readEdgeTrace(`${EDGE_TRACE}\nkex=X25519`)?.kind).toBe('classical');
  });

  it('is not read at all when it is something else', () => {
    // No key exchange named: an older edge, or a plain-http visit.
    expect(readEdgeTrace(traceWith({ kex: null }))).toBeNull();
    // A page of this site served where the trace would be, as a development server does.
    expect(readEdgeTrace('<!doctype html><html><head><title>privacycash.fun</title></head><body>kex=X25519MLKEM768</body></html>')).toBeNull();
    expect(readEdgeTrace('Not found')).toBeNull();
    expect(readEdgeTrace('')).toBeNull();
    expect(readEdgeTrace('kex=X25519MLKEM768\n<script>alert(1)</script>')).toBeNull();
    expect(readEdgeTrace(`kex=X25519MLKEM768\n${'a=b\n'.repeat(3000)}`)).toBeNull();
    // A name is letters, digits and a few marks. Markup, a sentence or a script is not one.
    expect(readEdgeTrace('kex=X25519MLKEM768\n<b>tls</b>=TLSv1.3')).toBeNull();
    expect(readEdgeTrace('kex=X25519MLKEM768\nthe key exchange=X25519')).toBeNull();
    expect(readEdgeTrace('kex=X25519MLKEM768\n=X25519')).toBeNull();
  });

  it('names nothing safe that it does not know', () => {
    expect(readEdgeTrace(traceWith({ kex: 'SOMETHING-NEW' }))).toEqual({ kind: 'unknown', keyExchange: 'SOMETHING-NEW', protocol: 'TLS 1.3' });
    expect(readEdgeTrace(traceWith({ kex: 'X25519MLKEM768', tls: 'TLSv1.2' }))).toEqual(NOT_READ);
  });

  it('is also read from the small JSON another host can be made to write', () => {
    expect(readEdgeTrace('{"kex":"X25519MLKEM768","tls":"TLSv1.3"}')).toEqual({ kind: 'hybrid', keyExchange: 'X25519MLKEM768', protocol: 'TLS 1.3' });
    // nginx prints a group it has no name for as its number.
    expect(readEdgeTrace('{"kex":"0x11ec","tls":"TLSv1.3"}')?.keyExchange).toBe('X25519MLKEM768');
    // What nginx 1.24 on OpenSSL 3.0, which has no hybrid, answered with the line docs/DEPLOY_RENDER.md gives.
    expect(readEdgeTrace('{"kex":"X25519","tls":"TLSv1.3"}')).toEqual({ kind: 'classical', keyExchange: 'X25519', protocol: 'TLS 1.3' });
    expect(readEdgeTrace('{"kex":"prime256v1","tls":"TLSv1.3"}')).toEqual({ kind: 'classical', keyExchange: 'P-256', protocol: 'TLS 1.3' });
    expect(readEdgeTrace('{"kex":"X25519","tls":"TLSv1.2"}')).toEqual({ kind: 'classical', keyExchange: 'X25519', protocol: 'TLS 1.2' });
    // An empty name is not read, and not guessed.
    expect(readEdgeTrace('{"kex":"","tls":"TLSv1.3"}')).toEqual({ kind: 'unknown', keyExchange: null, protocol: 'TLS 1.3' });
    expect(readEdgeTrace('{"kex":7}')).toBeNull();
    expect(readEdgeTrace('{"tls":"TLSv1.3"}')).toBeNull();
    expect(readEdgeTrace('{broken')).toBeNull();
    expect(readEdgeTrace('[]')).toBeNull();
  });
});

describe('the notice in words', () => {
  const words = noticeText();

  it('says the hybrid is in use only for a reading that is one', () => {
    const hybrid = readingWords({ kind: 'hybrid', keyExchange: 'X25519MLKEM768', protocol: 'TLS 1.3' });
    expect(hybrid).toMatchObject({ tone: 'safe', pill: 'In use', readout: 'X25519MLKEM768' });
    expect(hybrid.note).toBe('TLS 1.3. X25519 and ML-KEM-768 together. Read back from this site’s edge for this connection.');
    expect(readingWords({ kind: 'post-quantum', keyExchange: 'MLKEM768', protocol: 'TLS 1.3' })).toMatchObject({ tone: 'safe', pill: 'In use' });

    const plain = readingWords({ kind: 'classical', keyExchange: 'X25519', protocol: 'TLS 1.3' });
    expect(plain).toMatchObject({ tone: 'plain', pill: 'Not in use', readout: 'X25519' });
    expect(plain.note).toMatch(/encrypted, without the quantum-safe part/);

    for (const unread of ['not-https', 'unavailable', NOT_READ, { kind: 'unknown', keyExchange: 'SOMETHING-NEW', protocol: 'TLS 1.3' }] as const) {
      const said = readingWords(unread);
      expect(said.tone, JSON.stringify(unread)).toBe('unread');
      expect(said.pill).toBe('Not read');
      expect(said.note).toMatch(/nothing either way|no key exchange to read/);
    }
    expect(readingWords('checking')).toMatchObject({ tone: 'waiting', pill: 'Checking' });
    // "In use" is said of no reading but the two safe kinds.
    for (const reading of ['checking', 'not-https', 'unavailable', NOT_READ, { kind: 'classical', keyExchange: 'X25519', protocol: 'TLS 1.3' }] as const) {
      expect(readingWords(reading).pill).not.toBe('In use');
    }
  });

  it('claims the hybrid for no visitor it has not read it for', () => {
    // What is said to everyone is conditional on the browser. What is said of "this connection" is the reading.
    expect(NOTICE.lead).toMatch(/whenever the browser offers one/);
    expect(NOTICE.lead).toMatch(/The box above says how yours was keyed/);
    expect(NOTICE.recordingTitle).toMatch(/keyed with the hybrid/);
    expect(NOTICE.recordingNotThis).toMatch(/do not hold for this one/);
    expect(NOTICE.recordingNotRead).toMatch(/cannot say whether these lines hold/);
    expect(words).not.toMatch(/your connection (is|was) (quantum-safe|protected)/i);
  });

  it('never promises more than the key exchange gives', () => {
    expect(words).not.toMatch(/quantum[- ]proof|unbreakable|unhackable|uncrackable|military|bank[- ]grade|future[- ]proof|100%|fully (secure|safe|protected)|completely (secure|safe)|impossible to/i);
    // "Guarantee" and "safe from" appear nowhere; "promise" appears only to say there is none.
    expect(words).not.toMatch(/guarantee|safe from/i);
    for (const match of words.matchAll(/[^.]*\bpromise[^.]*/gi)) expect(match[0]).toMatch(/None of this is a promise/);
    // Nothing on chain, and no wallet, is called quantum-safe.
    for (const match of words.matchAll(/[^.]*\b(wallet|chain|balance|transaction|Rings|Solana|funds|token)s?\b[^.]*quantum-safe[^.]*/gi)) {
      expect(match[0]).toMatch(/does not make it quantum-safe/);
    }
    expect(words).not.toMatch(/anonym|untraceable|\binvisible\b/i);
  });

  it('says what is not covered in as many lines as what is', () => {
    const kept = NOTICE.recording.filter((row) => row.kept);
    expect(kept.length).toBeGreaterThan(0);
    expect(NOTICE.recording.some((row) => !row.kept)).toBe(true);
    expect(NOTICE.notCovered.length).toBeGreaterThanOrEqual(kept.length);
    const titles = NOTICE.notCovered.map((item) => item.title).join(' ');
    expect(titles).toMatch(/wallet and your transactions/);
    expect(titles).toMatch(/private on chain/);
    expect(titles).toMatch(/certificate/);
    expect(titles).toMatch(/device/);
    // The visitor's connection is one hop of several, and the notice says where it ends.
    expect(titles).toMatch(/rest of the way/);
    expect(words).toMatch(/Your connection ends at the edge of this site’s hosting\./);
    expect(words).toMatch(/from the server on to Helius/);
    expect(words).toContain('Ed25519');
    expect(words).toMatch(/this key exchange does not make it quantum-safe/);
    expect(words).toContain(`Check that the address bar says ${BRAND.domain}.`);
    expect(words).toMatch(/None of this is a promise that nothing can go wrong\./);
  });

  it('states the two methods and the standard correctly', () => {
    expect(words).toContain('X25519');
    expect(words).toContain('ML-KEM-768');
    expect(words).toMatch(/NIST standardised in 2024 as FIPS 203/);
    expect(words).toMatch(/Both results go into the key\. To read the connection, both would have to be broken\./);
  });

  it('can be read in about the minute it says', () => {
    const count = words.split(/\s+/).length;
    expect(count).toBeGreaterThan(250);
    expect(count).toBeLessThan(560);
    // The agreement names what was read, in the notice's own terms.
    expect(NOTICE.agree).toMatch(/I have read this/);
    expect(NOTICE.agree).toMatch(/protects and what it does not/);
    expect(NOTICE.accept).toBe('Accept and enter');
  });
});

describe('what is kept when the notice is accepted', () => {
  it('is which words were accepted and when, and is read back only for today’s words', () => {
    expect(NOTICE_VERSION).toMatch(/^\d{4}-\d{2}-\d{2}$/);
    const at = Date.UTC(2026, 11, 4, 12, 0);
    const stored = writeAcceptance(at);
    expect(JSON.parse(stored)).toEqual({ v: NOTICE_VERSION, at });
    expect(readAcceptance(stored)).toEqual({ version: NOTICE_VERSION, at });
    expect(acceptedLine({ version: NOTICE_VERSION, at })).toBe('Accepted in this browser on 4 December 2026.');
  });

  it('is nothing for an earlier notice, or for anything that is not an acceptance', () => {
    for (const stored of [
      null,
      undefined,
      '',
      'yes',
      'true',
      '1',
      '{}',
      '[]',
      'null',
      '{"v":"2025-01-01","at":1}',
      `{"v":"${NOTICE_VERSION}"}`,
      `{"v":"${NOTICE_VERSION}","at":"now"}`,
      `{"v":"${NOTICE_VERSION}","at":0}`,
      `{"v":"${NOTICE_VERSION}","at":-5}`,
      `{"v":"${NOTICE_VERSION}","at":1e999}`,
      `{"v":"${NOTICE_VERSION}","at":1,"pad":"${'x'.repeat(300)}"}`,
    ]) {
      expect(readAcceptance(stored), String(stored)).toBeNull();
    }
  });
});

describe('the notice on the site', () => {
  const read = (path: string): string => readFileSync(new URL(path, import.meta.url), 'utf8');

  it('is started by the shell every page runs', () => {
    const shell = read('../web/src/ui.ts');
    expect(shell).toContain("import { startQuantumNotice } from './quantum.js';");
    expect(shell.match(/startQuantumNotice\(\)/g)).toHaveLength(1);
    // Every page the build makes has a script, and that script runs the shell.
    const config = read('../web/vite.config.ts');
    const pages = [...config.matchAll(/resolve\(root, '([a-z0-9-]+\.html)'\)/g)].map((match) => match[1] as string);
    expect(pages.length).toBeGreaterThan(10);
    for (const page of pages) {
      const html = read(`../web/${page}`);
      const scripts = [...html.matchAll(/<script type="module" src="\/src\/(pages\/[A-Za-z0-9-]+\.(?:ts|mjs))"/g)].map((match) => match[1] as string);
      expect(scripts.length, page).toBeGreaterThan(0);
      expect(scripts.some((script) => /\binitShell\(/.test(read(`../web/src/${script}`))), page).toBe(true);
    }
  });

  it('can be opened again from the foot of every page, and leads to the docs without a script', () => {
    const footer = read('../web/partials/footer.html');
    expect(footer.match(/data-quantum-open/g)).toHaveLength(1);
    expect(footer).toContain(`<a href="${NOTICE_DOCS_PATH}" data-quantum-open>${NOTICE.footerLink}</a>`);
    expect(pageForPath(NOTICE_DOCS_PATH)).not.toBeNull();
  });

  it('asks the site’s own address and no other', () => {
    const page = read('../web/src/quantum.ts');
    expect(page).toContain("const TRACE_PATH = '/cdn-cgi/trace';");
    // One request, to a path on this site, without the visitor's cookies. The content policy would refuse anything else.
    expect(page.match(/\bfetch\(/g)).toHaveLength(1);
    expect(page).toContain("fetch(TRACE_PATH, { cache: 'no-store', credentials: 'omit', redirect: 'error', signal: controller.signal })");
    expect(page).not.toMatch(/https?:\/\//);
    expect(page).not.toMatch(/innerHTML|insertAdjacentHTML|document\.write/);
  });
});

describe('the docs’ page about the connection', () => {
  const page = pageForPath(NOTICE_DOCS_PATH);
  const body = page?.body ?? '';

  it('is among the pages, under Privacy', () => {
    expect(page?.title).toBe('The connection to this site');
    expect(page?.group).toBe('Privacy');
    expect(DOC_PAGES.filter((entry) => entry.slug === 'quantum-safe-key-exchange')).toHaveLength(1);
  });

  it('says of a recording exactly what the notice says', () => {
    const site = (text: string): string => text.replace(BRAND.domain, 'this site');
    for (const row of NOTICE.recording) {
      expect(body, row.what).toContain(`${site(row.what)} | ${row.kept ? `hidden | ${NOTICE.keptLabel}` : `public | ${NOTICE.shownLabel}`}`);
    }
    expect(body).toContain(`:::observer ${NOTICE.recordingTitle}`);
  });

  it('says what the key exchange does not cover, and promises nothing', () => {
    const text = renderMarkdown(body, docVars(statusFixture())).html.replace(/<[^>]+>/g, ' ');
    for (const expected of [
      /Ed25519/,
      /certificate/,
      /does not make it quantum-safe/,
      /Your device/,
      /not from the two ends of it/,
      /None of it is a promise that nothing can go wrong/,
      // The hop this site cannot read is said to be one it says nothing about.
      // The renderer writes an apostrophe as an entity, so it is matched as whatever stands there.
      /ends at the edge of this site\S{1,6}s hosting/,
      /has no way to read it back, so it says nothing about it/,
    ]) {
      expect(text).toMatch(expected);
    }
    expect(text).not.toMatch(/quantum[- ]proof|unbreakable|guarantee|future[- ]proof|safe from/i);
    // The three other pages that mention it send the reader here.
    for (const slug of ['faq', 'risks', 'keys-and-proofs']) {
      expect(pageForPath(`/docs/${slug}`)?.body, slug).toContain(`(${NOTICE_DOCS_PATH})`);
    }
  });

  it('states how the server’s own connection is keyed only as the server read it', () => {
    const transport = (overrides: Partial<TransportStatus>): StatusResponse =>
      statusFixture({ transport: { required: false, checkedAt: 1_796_000_000_000, upstreams: [{ name: 'Helius', relay: true, kind: 'hybrid', keyExchange: 'X25519MLKEM768' }], ...overrides } });

    expect(body).toContain('{{upstream_kex_sentence}}');
    expect(upstreamKexSentence(transport({}))).toBe('When this server last read it back, that connection was keyed with X25519MLKEM768, which is quantum-safe.');
    expect(upstreamKexSentence(transport({ required: true }))).toMatch(/quantum-safe\. It is set to refuse any service that offers no quantum-safe key exchange\.$/);
    expect(upstreamKexSentence(transport({ upstreams: [{ name: 'Helius', relay: true, kind: 'classical', keyExchange: 'X25519' }] }))).toBe(
      'When this server last read it back, that connection was keyed with X25519, the ordinary way: encrypted, without the quantum-safe part.',
    );
    // A service that is not the relay's says nothing about the relay's connection.
    const mixed = transport({
      upstreams: [
        { name: 'Helius', relay: true, kind: 'classical', keyExchange: 'X25519' },
        { name: 'Pinata', relay: false, kind: 'hybrid', keyExchange: 'X25519MLKEM768' },
      ],
    });
    expect(upstreamKexSentence(mixed)).not.toMatch(/quantum-safe\.$/);
    // Two relayed services, one of them ordinary: not called safe.
    const split = transport({
      upstreams: [
        { name: 'the RPC', relay: true, kind: 'hybrid', keyExchange: 'X25519MLKEM768' },
        { name: 'the Rings indexer and prover', relay: true, kind: 'classical', keyExchange: 'P-256' },
      ],
    });
    expect(upstreamKexSentence(split)).toMatch(/keyed with P-256, the ordinary way/);
    expect(upstreamKexSentence(transport({ upstreams: [{ name: 'Helius', relay: true, kind: 'unknown', keyExchange: null }] }))).toBe(
      'When this server last tried, it could not read back how that connection is keyed.',
    );
    // Nothing read yet, nothing reported, nobody to ask: each is said as what it is.
    expect(upstreamKexSentence(transport({ checkedAt: null }))).toBe('This server has not read back how that connection is keyed yet.');
    expect(upstreamKexSentence(transport({ upstreams: [] }))).toBe('This server has not read back how that connection is keyed yet.');
    expect(upstreamKexSentence(statusFixture())).toBe('This server does not say how that connection is keyed.');
    expect(upstreamKexSentence(null)).toBe('How that connection is keyed right now is something this page could not ask the server.');
    for (const status of [null, statusFixture(), transport({ checkedAt: null })]) expect(upstreamKexSentence(status)).not.toMatch(/quantum-safe/);
  });
});

describe('the server’s setting', () => {
  it('is off unless it is exactly YES', () => {
    expect(readEnv({}).quantumSafeUpstream).toBe(false);
    expect(readEnv({ QUANTUM_SAFE_UPSTREAM: 'NO' }).quantumSafeUpstream).toBe(false);
    expect(readEnv({ QUANTUM_SAFE_UPSTREAM: 'YES' }).quantumSafeUpstream).toBe(true);
    for (const wrong of ['yes', 'true', '1', 'on', 'REQUIRE']) {
      expect(() => readEnv({ QUANTUM_SAFE_UPSTREAM: wrong }), wrong).toThrow(EnvError);
      expect(() => readEnv({ QUANTUM_SAFE_UPSTREAM: wrong }), wrong).toThrow(/QUANTUM_SAFE_UPSTREAM must be exactly YES or NO/);
    }
  });
});

describe('the services the server calls', () => {
  const KEY = 'abcd1234-ef56-7890-abcd-ef1234567890';

  it('are none without an RPC', () => {
    expect(upstreamsOf(readEnv({}))).toEqual([]);
  });

  it('are Helius, once, and the prover’s policy host', () => {
    const found = upstreamsOf(readEnv({ HELIUS_API_KEY: KEY }));
    expect(found.map((entry) => [entry.name, entry.host, entry.port, entry.relay])).toEqual([
      ['Helius', 'mainnet.helius-rpc.com', 443, true],
      ['the prover policy host', 'd3gbdb0egjwcw9.cloudfront.net', 443, false],
    ]);
    // The key is in the address the server uses and in nothing this file hands out.
    expect(JSON.stringify(found)).not.toContain(KEY);
  });

  it('include Jupiter and Pinata when the server is set up to call them', () => {
    const found = upstreamsOf(readEnv({ HELIUS_API_KEY: KEY, JUPITER_API_KEY: 'jupiter-key-123456', PINATA_JWT: 'pinata.jwt.value' }));
    expect(found.map((entry) => entry.name)).toEqual(['Helius', 'the prover policy host', 'Jupiter', 'Pinata']);
    expect(found.find((entry) => entry.name === 'Jupiter')).toMatchObject({ host: 'api.jup.ag', relay: false });
    expect(found.find((entry) => entry.name === 'Pinata')).toMatchObject({ host: 'api.pinata.cloud', relay: false });
  });

  it('never write out an address the operator set', () => {
    const found = upstreamsOf(readEnv({ SOLANA_RPC_URL: 'https://secret-endpoint-name.rpc.example/abc', SPR_URL: 'https://secret-spr-name.rpc.example/v1/spr' }));
    expect(found.map((entry) => entry.name)).toEqual(['the RPC', 'the Rings indexer and prover', 'the prover policy host']);
    expect(found.map((entry) => entry.label).join(' ')).not.toMatch(/secret/);
    expect(found[0]).toMatchObject({ host: 'secret-endpoint-name.rpc.example', relay: true, label: 'the RPC set in SOLANA_RPC_URL' });
    const reading: UpstreamReading = { kind: 'classical', keyExchange: 'X25519', protocol: 'TLS 1.3', offersHybrid: false, problem: null };
    for (const entry of found) expect(describeUpstream(entry, reading, true)).not.toMatch(/secret/);
  });

  it('leave out an RPC on this machine over plain http, which has no key exchange', () => {
    expect(upstreamsOf(readEnv({ SOLANA_RPC_URL: 'http://localhost:8899', SPR_URL: 'http://127.0.0.1:8899/v1/spr' })).map((entry) => entry.name)).toEqual([]);
  });
});

describe('the operator’s documents', () => {
  const read = (path: string): string => readFileSync(new URL(`../${path}`, import.meta.url), 'utf8');
  const guide = read('docs/DEPLOY_RENDER.md');

  it('quote the log as the server writes it', () => {
    const helius = { host: 'mainnet.helius-rpc.com', port: 443, name: 'Helius', label: 'Helius (mainnet.helius-rpc.com)', relay: true };
    const hybrid: UpstreamReading = { kind: 'hybrid', keyExchange: 'X25519MLKEM768', protocol: 'TLS 1.3', offersHybrid: true, problem: null };
    expect(guide).toContain(`transport: ${describeUpstream(helius, hybrid, false)}`);
    // The first line depends on what this Node can offer. The guide quotes the one for a Node that can.
    if (canOfferHybrid()) expect(guide).toContain(`transport: ${describeRuntime(false)}`);
    const plain: UpstreamReading = { kind: 'classical', keyExchange: 'X25519', protocol: 'TLS 1.3', offersHybrid: false, problem: null };
    expect(describeUpstream(helius, plain, false)).toContain('the ordinary way. It offers no quantum-safe key exchange.');
    expect(guide).toContain('the ordinary way. It offers no quantum-safe key exchange.');
    expect(describeUpstream(helius, plain, true)).toContain('offers no quantum-safe key exchange (it would use ');
    expect(guide).toContain('offers no quantum-safe key exchange (it would use ...)');
    expect(guide).toContain('QUANTUM_SAFE_UPSTREAM=YES needs Node 22.20 or newer');
  });

  it('name the setting, the command and the address the notice reads, wherever an operator would look', () => {
    expect(guide).toContain('| `QUANTUM_SAFE_UPSTREAM` |');
    expect(guide).toContain('npm run quantum:check');
    expect(guide).toContain('/cdn-cgi/trace');
    // The line that makes nginx write what `readEdgeTrace` reads, as shared/src/quantum.ts says is there.
    expect(guide).toContain(`return 200 '{"kex":"$ssl_curve","tls":"$ssl_protocol"}';`);
    const readme = read('README.md');
    expect(readme).toContain('`npm run quantum:check [host ...]`');
    expect(readme).toContain('| `QUANTUM_SAFE_UPSTREAM` |');
    expect(JSON.parse(read('package.json')).scripts['quantum:check']).toBe('tsx --env-file-if-exists=.env ops/quantum.ts');
    expect(read('QUANTUM-SAFE-UPGRADE.md')).toContain('## Not verified');
  });

  it('count the docs pages there are', () => {
    expect(read('README.md')).toContain(`${DOC_PAGES.length} pages written in \`web/src/docs/pages/*.md\``);
  });
});

describe('a reading in the operator’s words', () => {
  const upstream = { host: 'mainnet.helius-rpc.com', port: 443, name: 'Helius', label: 'Helius (mainnet.helius-rpc.com)', relay: true };
  const reading = (overrides: Partial<UpstreamReading>): UpstreamReading => ({ kind: 'classical', keyExchange: 'X25519', protocol: 'TLS 1.3', offersHybrid: null, problem: null, ...overrides });

  it('says what was agreed, and what could have been', () => {
    expect(describeUpstream(upstream, reading({ kind: 'hybrid', keyExchange: 'X25519MLKEM768', offersHybrid: true }), false)).toBe('Helius (mainnet.helius-rpc.com) is keyed with X25519MLKEM768, which is quantum-safe.');
    expect(describeUpstream(upstream, reading({ offersHybrid: true }), false)).toMatch(/keyed with X25519, the ordinary way\. It offers a quantum-safe key exchange and did not choose it\.$/);
    expect(describeUpstream(upstream, reading({ offersHybrid: false }), false)).toMatch(/keyed with X25519, the ordinary way\. It offers no quantum-safe key exchange\.$/);
    expect(describeUpstream(upstream, reading({ offersHybrid: false }), true)).toBe('Helius (mainnet.helius-rpc.com) offers no quantum-safe key exchange (it would use X25519). With QUANTUM_SAFE_UPSTREAM=YES this server cannot reach it.');
    expect(describeUpstream(upstream, reading({}), false)).toBe('Helius (mainnet.helius-rpc.com) is keyed with X25519, the ordinary way.');
    expect(describeUpstream(upstream, { ...NOT_READ, offersHybrid: null, problem: 'ECONNREFUSED' }, false)).toBe('Helius (mainnet.helius-rpc.com) could not be read (ECONNREFUSED).');
  });

  it('keeps one line per service in the log, and says it again only when it changes', async () => {
    const lines: string[] = [];
    let next: UpstreamReading = reading({ kind: 'hybrid', keyExchange: 'X25519MLKEM768', offersHybrid: true });
    const transport = new Transport(readEnv({ HELIUS_API_KEY: 'abcd1234-ef56-7890-abcd-ef1234567890' }), (line) => lines.push(line), async (target) => {
      if (target.host !== 'mainnet.helius-rpc.com') throw new Error('unreachable in a test');
      return next;
    });
    // Before the first read there is nothing to report, and it is not reported as anything.
    expect(transport.status()).toEqual({
      required: false,
      checkedAt: null,
      upstreams: [
        { name: 'Helius', relay: true, kind: 'unknown', keyExchange: null },
        { name: 'the prover policy host', relay: false, kind: 'unknown', keyExchange: null },
      ],
    });
    await transport.check();
    await transport.check();
    expect(lines).toEqual([
      'transport: Helius (mainnet.helius-rpc.com) is keyed with X25519MLKEM768, which is quantum-safe.',
      'transport: the prover policy host (d3gbdb0egjwcw9.cloudfront.net) could not be read (unreachable in a test).',
    ]);
    const status = transport.status();
    expect(status.checkedAt).toBeGreaterThan(0);
    expect(status.upstreams[0]).toEqual({ name: 'Helius', relay: true, kind: 'hybrid', keyExchange: 'X25519MLKEM768' });
    // The status carries a name and a reading. No host, and nothing of the failure.
    expect(JSON.stringify(status)).not.toMatch(/helius-rpc|cloudfront|unreachable/);

    next = reading({ offersHybrid: true });
    await transport.check();
    expect(lines).toHaveLength(3);
    expect(lines[2]).toMatch(/^transport: Helius \(mainnet\.helius-rpc\.com\) is keyed with X25519, the ordinary way\./);
    expect(transport.status().upstreams[0]).toMatchObject({ kind: 'classical', keyExchange: 'X25519' });
  });
});

/**
 * Real handshakes, against servers made here. They need a Node whose TLS
 * library knows the hybrids (22.20 or newer); on an older one the server
 * says it cannot offer them, which the last test here holds it to instead.
 */
describe.runIf(canOfferHybrid())('a connection, read back', () => {
  let identity: TestIdentity;
  const servers: TestServer[] = [];
  const serve = async (groups: Parameters<typeof testServer>[1]): Promise<TestServer> => {
    const server = await testServer(identity, groups);
    servers.push(server);
    return server;
  };
  const read = (server: TestServer, groups?: string): Promise<UpstreamReading> => readUpstream(server, { ca: identity.cert, timeoutMs: 5_000, ...(groups ? { groups } : {}) });

  beforeAll(() => {
    identity = testIdentity();
  });

  afterAll(async () => {
    tls.DEFAULT_ECDH_CURVE = 'auto';
    await Promise.all(servers.map((server) => server.close()));
  });

  it('is the hybrid, by name, with a server that has it', async () => {
    const reading = await read(await serve(undefined));
    expect(reading).toEqual({ kind: 'hybrid', keyExchange: 'X25519MLKEM768', protocol: 'TLS 1.3', offersHybrid: true, problem: null });
    // And with one that has nothing else: an ordinary client could not have connected at all.
    const only = await serve('X25519MLKEM768');
    expect(await read(only)).toMatchObject({ kind: 'hybrid', keyExchange: 'X25519MLKEM768' });
    expect((await read(only, 'X25519')).problem).toMatch(/HANDSHAKE_FAILURE/);
    expect(only.refused).toContain('ERR_SSL_NO_SUITABLE_KEY_SHARE');
  });

  it('is named by the handshake that completed, for the other two hybrids as well', async () => {
    for (const name of ['SecP256r1MLKEM768', 'SecP384r1MLKEM1024']) {
      const server = await serve(name);
      expect(await read(server, HYBRID_ONLY_GROUPS), name).toMatchObject({ kind: 'hybrid', keyExchange: name, protocol: 'TLS 1.3', offersHybrid: true });
    }
  });

  it('is the ordinary one with a server that has no hybrid, and says it has none', async () => {
    expect(await read(await serve('X25519'))).toEqual({ kind: 'classical', keyExchange: 'X25519', protocol: 'TLS 1.3', offersHybrid: false, problem: null });
    expect(await read(await serve('prime256v1'))).toMatchObject({ kind: 'classical', keyExchange: 'P-256', offersHybrid: false });
    // TLS 1.2 has no hybrid to offer.
    expect(await read(await serve('tls12'))).toMatchObject({ kind: 'classical', protocol: 'TLS 1.2', offersHybrid: false });
  });

  it('says so when a server has the hybrid and chose the ordinary one', async () => {
    // One tier, the ordinary curve first: this server takes X25519 from a client that offers both.
    const reading = await read(await serve('X25519:X25519MLKEM768'));
    expect(reading).toMatchObject({ kind: 'classical', keyExchange: 'X25519', offersHybrid: true });
    // Asked to put the hybrid in a tier above it, the same library insists on it.
    expect(await read(await serve('X25519MLKEM768/X25519'), 'X25519:X25519MLKEM768')).toMatchObject({ kind: 'hybrid', keyExchange: 'X25519MLKEM768' });
  });

  it('is not read, and not guessed, when nothing answers', async () => {
    const gone = await serve(undefined);
    await gone.close();
    const reading = await read(gone);
    expect(reading).toMatchObject({ kind: 'unknown', keyExchange: null, offersHybrid: null });
    expect(reading.problem).toBe('ECONNREFUSED');
    // A certificate nobody vouches for is a failure too, not a reading.
    const stranger = await testServer(testIdentity(), undefined);
    servers.push(stranger);
    expect((await read(stranger)).kind).toBe('unknown');
  });

  it('refuses a server without a hybrid once the operator has asked for that, and still says what it has', async () => {
    const hybrid = await serve(undefined);
    const plain = await serve('X25519');
    expect(quantumSafeUpstreamRequired()).toBe(false);
    try {
      requireQuantumSafeUpstream();
      expect(quantumSafeUpstreamRequired()).toBe(true);
      expect(tls.DEFAULT_ECDH_CURVE).toBe(HYBRID_ONLY_GROUPS);
      expect(describeRuntime()).toMatch(/^QUANTUM_SAFE_UPSTREAM=YES\. This server offers the hybrid key exchanges and nothing else/);

      // An ordinary connection, as any part of the server would open it, now fails against the one and works against the other.
      const open = (server: TestServer): Promise<string> =>
        new Promise((resolve) => {
          const socket = tls.connect({ host: server.host, port: server.port, ca: identity.cert }, () => {
            socket.destroy();
            resolve('connected');
          });
          socket.once('error', (error) => resolve((error as { code?: string }).code ?? error.message));
        });
      expect(await open(hybrid)).toBe('connected');
      expect(await open(plain)).toMatch(/HANDSHAKE_FAILURE/);

      expect(await read(hybrid)).toMatchObject({ kind: 'hybrid', keyExchange: 'X25519MLKEM768', offersHybrid: true });
      const refused = await read(plain);
      expect(refused).toEqual({ kind: 'classical', keyExchange: 'X25519', protocol: 'TLS 1.3', offersHybrid: false, problem: null });
      expect(describeUpstream({ ...plain, name: 'Pinata', label: 'Pinata (api.pinata.cloud)', relay: false }, refused)).toBe(
        'Pinata (api.pinata.cloud) offers no quantum-safe key exchange (it would use X25519). With QUANTUM_SAFE_UPSTREAM=YES this server cannot reach it.',
      );
    } finally {
      tls.DEFAULT_ECDH_CURVE = 'auto';
    }
    expect(quantumSafeUpstreamRequired()).toBe(false);
    expect(describeRuntime()).toMatch(/^this server offers a quantum-safe key exchange to every service it calls/);
  });
});

describe.runIf(!canOfferHybrid())('a Node that cannot offer the hybrid', () => {
  it('says so, and refuses to be told to offer nothing else', () => {
    expect(describeRuntime()).toMatch(/cannot offer a quantum-safe key exchange/);
    expect(() => requireQuantumSafeUpstream()).toThrow(EnvError);
    expect(() => requireQuantumSafeUpstream()).toThrow(/needs Node 22\.20 or newer/);
    expect(tls.DEFAULT_ECDH_CURVE).toBe('auto');
  });
});
