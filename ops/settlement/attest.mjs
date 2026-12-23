/**
 * Mainnet SPR attestation and catalog observation. Never signs or sends transactions.
 * Use the upgraded launchpad checkout and pinned post-rotation SDK build.
 *   cd launchpad
 *   npm ci --no-audit --no-fund
 *   node --input-type=module < ../ops/settlement/attest.mjs
 * This observer compares either wire to the SPP v1.1 key set. For simultaneous
 * finalized RPC validation and session checks use tools/observe_routes.py.
 * Requires Node 24. Exit 0 means the read completed, 2 means the SDK declined
 * the runtime key set, 1 means verification or a required request failed.
 * Runtime sets cover default confidential signer and merge shapes only.
 * Neither a matching download nor a valid attestation proves hosted routing.
 */
import { readFileSync } from 'node:fs';

const service = 'https://privacycash.fun';
const spr = service + '/api/helius/v1/spr';
const cdn = 'https://d3gbdb0egjwcw9.cloudfront.net';
const expected = {
  'transfer_eddsa_ring_1_2.key': ['7c1279993d4dbf7001fb53d772aaedd5e3298cc921c07172007d7a1aa1b073fe', 90_975_788],
  'transfer_ring_1_2.key': ['4b8aef1041505021e293579fdb44b68a3d045b86a1136632b0b80e87ab33c858', 9_278_456],
  'transfer_ring_2_4.key': ['dcf605014f0f692c266fb0fc6d8c00e6ed314fdf44aa08ef3b0260aaa7c860ce', 17_437_749],
  'transfer_ring_3_4.key': ['173e11da31931b66f3819e7dd5620de68560655faf88de9439e272ddaa4566e7', 25_460_471],
};
const report = { profile: 'mainnet-484623741', attested: false, requests: [], serving_verified: false, release: 'BLOCKED' };
const send = globalThis.fetch.bind(globalThis);
function requireCheck(ok) {
  if (!ok) throw new Error('check failed');
}

async function observe(input, init) {
  const request = new Request(input, init);
  const target = new URL(request.url);
  const headers = request.headers;
  requireCheck(request.method === 'GET' && request.body === null);
  const policy = report.wire === 'v2' ? '/tee-policy/v2/mainnet.json' : '/tee-policy/mainnet.json';
  let route, label;
  if (target.href === cdn + policy) {
    requireCheck(![...headers.keys()].length);
    route = service + '/api/tee-policy' + policy;
    label = 'signed_policy';
  } else if (target.href.startsWith(spr + '/attestation?') &&
             /^\?nonce=[0-9a-f]{64}$/.test(target.search) && !target.hash) {
    requireCheck([...headers.keys()].every(k => k === 'spr-tee'));
    requireCheck(headers.get('spr-tee') === (report.wire === 'v2' ? 'v2' : null));
    route = target.href;
    label = 'attestation';
  } else {
    requireCheck(target.href === spr + '/proving-keys');
    requireCheck(report.attested && headers.get('spr-tee') === report.wire);
    requireCheck([...headers.keys()].sort().join(',') === 'spr-tee,spr-tee-ciphertext,spr-tee-enc');
    for (const key of ['spr-tee-enc', 'spr-tee-ciphertext']) {
      requireCheck(/^[0-9a-f]{32,8192}$/.test(headers.get(key)));
    }
    route = target.href;
    label = 'encrypted_catalog';
  }
  const response = await send(route, {
    method: 'GET', headers, redirect: 'error', credentials: 'omit',
    signal: AbortSignal.any([request.signal, AbortSignal.timeout(20000)]),
  });
  report.requests.push({ label, status: response.status });
  return response;
}

globalThis.fetch = observe;
let phase = 'dependencies';
try {
  const manifest = new URL('../package.json', import.meta.resolve('@heliuslabs/spr'));
  const { version } = JSON.parse(readFileSync(manifest, 'utf8'));
  requireCheck(['0.9.0-alpha', '0.10.0-alpha'].includes(version));
  report.sdk = version;
  report.wire = version === '0.10.0-alpha' ? 'v2' : 'v1';
  const { createSprClient } = await import('@heliuslabs/spr');
  const { SignedTeePolicy } = await import('@heliuslabs/spr/client');
  phase = 'attestation';
  const client = await createSprClient({
    solanaRpcUrl: 'https://unused.invalid', indexerUrl: spr, proverUrl: spr, fetch: observe,
    proverTee: SignedTeePolicy.forNetwork('mainnet'),
  });
  const image = await client.attestProver();
  requireCheck(image.platform === 'aws-nitro' && image.imageId.length === 48);
  report.attested = true;
  report.platform = image.platform;
  report.pcr0 = Buffer.from(image.imageId).toString('hex');
  phase = 'catalog';
  const { keys } = await client.checkProverProvingKeys();
  requireCheck(new Set(keys.map(k => k.name)).size === keys.length);
  report.catalog_size = keys.length;
  report.catalog_matches = {};
  for (const [name, [hash, size]] of Object.entries(expected)) {
    requireCheck(!keys.some(k => k.name === name.slice(0, -4)));
    const rows = keys.filter(k => k.name === name);
    const entries = rows.flatMap(k => k.artifacts.filter(a => a.format === 'gnark'));
    report.catalog_matches[name] = rows.length === 1 && entries.length === 1
      && entries[0].sha256 === hash && entries[0].size === size;
  }
  phase = 'runtime';
  const runtime = await client.fetchProvingKeySet();
  requireCheck(runtime.key('transfer_confidential_2_2.key').keySha256);
  report.runtime = 'default_key_loaded';
  report.runtime_custom_matches = 0;
  for (const [name, [hash]] of Object.entries(expected)) {
    try {
      if (runtime.key(name).keySha256 === hash) report.runtime_custom_matches++;
    } catch (e) {
      if (e?.code !== 'CLIENT_PROVING_KEY_SET') throw e;
    }
  }
} catch (e) {
  report.failed_step = phase;
  if (phase === 'runtime' && e?.code === 'CLIENT_PROVING_KEY_SET') {
    report.runtime = e.details?.check === 'runtime_missing' ? 'runtime_missing' : 'runtime_refused';
    process.exitCode = 2;
  } else {
    report.error = 'verification_incomplete';
    process.exitCode = 1;
  }
}
console.log(JSON.stringify(report, null, 2));
