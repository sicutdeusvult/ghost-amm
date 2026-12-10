/**
 * `npm run quantum:check [host ...]` — reads back how connections are keyed.
 *
 * With no argument it looks at two things from this computer: this site's own
 * address (PUBLIC_ORIGIN), the way a visitor's browser reaches it, and every
 * service the server calls in this environment. With arguments it looks at
 * those hosts instead (`npm run quantum:check privacycash.fun`).
 *
 * It opens TLS connections and sends nothing over them. It needs no key.
 *
 * What it prints is true of connections made from THIS computer with THIS
 * Node. The server makes its own from where it runs, reads them back itself
 * when it starts, and says so in its log on lines that begin `transport:`.
 *
 * It ends with a failure when the site's own address, or a service the relay
 * passes a browser's requests on to, is not keyed with a quantum-safe key
 * exchange. Anything else that is not is a warning.
 */

import { isQuantumSafe } from '../shared/src/quantum.js';
import { type Upstream, type UpstreamReading, canOfferHybrid, describeUpstream, readUpstream, upstreamsOf } from '../server/src/transport.js';
import { fail, heading, loadEnv } from './lib.js';

let failures = 0;
let warnings = 0;
const ok = (message: string): void => console.log(`  ✓ ${message}`);
const bad = (message: string): void => {
  failures += 1;
  console.log(`  ✗ ${message}`);
};
const warn = (message: string): void => {
  warnings += 1;
  console.log(`  ! ${message}`);
};

/** A host, or host:port, as typed. Anything with a scheme or a path is cut down to its host. */
function hostOf(text: string): { host: string; port: number } | null {
  try {
    const url = new URL(/^[a-z][a-z0-9+.-]*:\/\//i.test(text) ? text : `https://${text}`);
    if (url.protocol !== 'https:' || !url.hostname) return null;
    return { host: url.hostname, port: url.port ? Number(url.port) : 443 };
  } catch {
    return null;
  }
}

function report(upstream: Upstream, reading: UpstreamReading, matters: boolean): void {
  // The sentence is about this computer's connection, so "this server cannot reach it" is never part of it.
  const sentence = describeUpstream(upstream, reading, false);
  if (isQuantumSafe(reading.kind)) ok(sentence);
  else if (matters && reading.kind === 'classical') bad(sentence);
  else warn(sentence);
}

async function main(): Promise<void> {
  const asked = process.argv.slice(2).filter((argument) => !argument.startsWith('-'));

  heading('This computer');
  if (!canOfferHybrid()) {
    bad(
      `this Node (${process.version}, OpenSSL ${process.versions.openssl}) cannot offer a quantum-safe key exchange, so nothing below can be read with it. Node 22.20 or newer can. The server's own Node is the one in .node-version and NODE_VERSION.`,
    );
    console.log(`\n✗ ${failures} blocking problem(s).\n`);
    process.exit(1);
  }
  ok(`this Node (${process.version}, OpenSSL ${process.versions.openssl}) offers a quantum-safe key exchange`);

  if (asked.length > 0) {
    heading('The hosts you named');
    for (const text of asked) {
      const target = hostOf(text);
      if (!target) {
        bad(`${text} is not a host name`);
        continue;
      }
      const label = target.port === 443 ? target.host : `${target.host}:${target.port}`;
      report({ ...target, name: label, label, relay: true }, await readUpstream(target), true);
    }
  } else {
    const env = loadEnv();

    heading('This site, as a browser reaches it');
    const site = env.publicOrigin && !env.localOrigin ? hostOf(env.publicOrigin) : null;
    if (!site) {
      warn('PUBLIC_ORIGIN is not set to a public address in this environment, so the site itself was not read. Name it: `npm run quantum:check privacycash.fun`.');
    } else {
      report({ ...site, name: site.host, label: site.host, relay: true }, await readUpstream(site), true);
    }

    heading('The services the server calls');
    const upstreams = upstreamsOf(env);
    if (upstreams.length === 0) {
      warn('none is configured in this environment (HELIUS_API_KEY is not set), so there is nothing to read');
    }
    for (const upstream of upstreams) report(upstream, await readUpstream(upstream), upstream.relay);
    if (upstreams.length > 0) {
      console.log('    These are this computer\'s connections. The server reads its own when it starts: look for the `transport:` lines in its log.');
      console.log(
        env.quantumSafeUpstream
          ? '    QUANTUM_SAFE_UPSTREAM is YES in this environment. On the server it means a service without a ✓ here cannot be reached.'
          : '    QUANTUM_SAFE_UPSTREAM is not set. It may be set to YES on the server only if every line above has a ✓: a service without one could then not be reached.',
      );
    }
  }

  console.log(`\n${failures === 0 ? '✓ No blocking problems.' : `✗ ${failures} blocking problem(s).`}${warnings ? ` ${warnings} warning(s).` : ''}\n`);
  if (failures > 0) process.exit(1);
}

main().catch(fail);
