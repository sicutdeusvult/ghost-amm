/**
 * Mainnet SPR attestation and catalog observation. Never signs or sends transactions.
 * From a trusted privacycash checkout pinned to either supported SDK:
 *   npm ci --ignore-scripts --no-audit --no-fund
 *   node --input-type=module < /path/to/attest.mjs
 * Tested 19 December 2026 on Node 24.24.0, @solana/kit 8.6.0 with these
 * sicutdeusvult/privacycash dependency locks and public relay observations
 *   1067c1eae6270e419979313e5f210e97a197d9c0  0.9.0-alpha  v1  136 catalog keys, 4 matches
 *   1285256fb7611022ad4c069e3a6aafb725193669  0.10.0-alpha v2  41 catalog keys, 0 matches
 * Both verified Nitro. The v1 SDK runtime set excluded all four custom shapes.
 * The v2 SDK reported runtime_missing. Recheck before any integration decision.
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
  'transfer_eddsa_ring_1_2.key': 'be870f661af275e750811807628d07117a6ff353d6dd69695e16940bbea4f016',
  'transfer_ring_1_2.key': '22437f8f22194cb10bf8938a4c66c634d75f6d2abf4c8ed0b1f4c4e3ba9a09fe',
  'transfer_ring_2_4.key': '4695b1c2e454fd05c6a50f1deb35bb93df2951caa948a8ce187379d149892b21',
  'transfer_ring_3_4.key': 'f24e44410cb5d321676da222f7c29d3d2f018f89ad8f94fc0ae4a678930574dd',
};
const report = { attested: false, requests: [], serving_verified: false, release: 'BLOCKED' };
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
  report.catalog_size = keys.length;
  report.catalog_matches = {};
  for (const [name, hash] of Object.entries(expected)) {
    const rows = keys.filter(k => k.name === name);
    const entries = rows.flatMap(k => k.artifacts.filter(a => a.format === 'gnark'));
    report.catalog_matches[name] = rows.length === 1 && entries.length === 1 && entries[0].sha256 === hash;
  }
  phase = 'runtime';
  const runtime = await client.fetchProvingKeySet();
  requireCheck(runtime.key('transfer_confidential_2_2.key').keySha256);
  report.runtime = 'default_key_loaded';
  report.runtime_custom_matches = 0;
  for (const [name, hash] of Object.entries(expected)) {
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
