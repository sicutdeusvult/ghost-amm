/**
 * Single-session public SPR observer. Run from a locked SDK installation via
 * node --input-type=module < /absolute/path/to/hosted.mjs
 * No remote URLs, credentials, wallet or proof parameters are accepted.
 */
import { readFileSync } from 'node:fs';

const endpoint = 'https://privacycash.fun/api/helius/v1/spr';
const names = ['transfer_eddsa_ring_1_2.key', 'transfer_ring_1_2.key', 'transfer_ring_2_4.key', 'transfer_ring_3_4.key'];
const output = {
  schema: 1, endpoint, started: Math.floor(Date.now() / 1000), requests: [],
  attested: false, proof_requested: false, serving_verified: false, release: 'BLOCKED',
};
const send = globalThis.fetch.bind(globalThis);
const stages = ['policy', 'attestation', 'health', 'catalog', 'runtime', 'health'];
let stage = 'dependencies';
const check = ok => { if (!ok) throw Error('Incomplete observation'); };

// Permit exactly one attestation. Do not mix results across re-attestations.
async function observe(input, init) {
  const request = new Request(input, init);
  const target = new URL(request.url);
  const { headers } = request;
  const label = stages[output.requests.length];
  check(label && request.method === 'GET' && request.body === null && !target.hash);
  let route = target.href;
  if (label === 'policy') {
    const policy = output.wire === 'v2' ? '/tee-policy/v2/mainnet.json' : '/tee-policy/mainnet.json';
    check(route === 'https://d3gbdb0egjwcw9.cloudfront.net' + policy && ![...headers.keys()].length);
    route = 'https://privacycash.fun/api/tee-policy' + policy;
  } else if (label === 'attestation') {
    check(route.startsWith(endpoint + '/attestation?') && /^\?nonce=[0-9a-f]{64}$/.test(target.search));
    check([...headers.keys()].every(k => k === 'spr-tee'));
    check(headers.get('spr-tee') === (output.wire === 'v2' ? 'v2' : null));
  } else {
    check(stage === label && output.attested && headers.get('spr-tee') === output.wire);
    check(route === endpoint + (label === 'health' ? '/health' : '/proving-keys'));
    check([...headers.keys()].sort().join(',') === 'spr-tee,spr-tee-ciphertext,spr-tee-enc');
    for (const key of ['spr-tee-enc', 'spr-tee-ciphertext']) check(/^[0-9a-f]{32,8192}$/.test(headers.get(key)));
  }
  const event = { label, status: null, wire_header_matches: false };
  output.requests.push(event);
  const response = await send(route, {
    method: 'GET', headers, redirect: 'error', credentials: 'omit',
    signal: AbortSignal.any([request.signal, AbortSignal.timeout(20000)]),
  });
  event.status = response.status;
  event.wire_header_matches = response.headers.get('spr-tee') === output.wire;
  if (response.status !== 200 || (output.attested && !event.wire_header_matches)) {
    await response.body?.cancel();
    throw Error('Refused response');
  }
  return response;
}

async function health(client) {
  let response;
  try {
    response = await client.proverHealth();
  } catch {
    // A gateway can leave health private or offer a plaintext endpoint only.
    // Always retain the inability to confirm serving, even if the catalog loads.
    return { ok: false, count: null, listed: Object.fromEntries(names.map(name => [name, 'unknown'])) };
  }
  const { status, circuits } = response;
  // The SDK projects only circuits. An empty list can also mean the field
  // was absent, e.g. a provider exposing keys through a different API.
  check(new Set(circuits).size === circuits.length);
  return {
    ok: status === 'ok', count: circuits.length,
    listed: Object.fromEntries(names.map(name => [
      name, circuits.includes(name) ? 'alias' :
        circuits.includes(name.slice(0, -4)) ? 'yes' : circuits.length ? 'no' : 'unknown',
    ])),
  };
}

function artifacts(keys) {
  const index = new Map(keys.map(k => [k.name, k.artifacts]));
  check(index.size === keys.length);
  return Object.fromEntries(names.map(name => {
    check(!index.has(name.slice(0, -4)));
    if (!index.has(name)) return [name, null];
    const gnark = index.get(name).filter(item => item.format === 'gnark');
    check(gnark.length === 1 && /^[0-9a-f]{64}$/.test(gnark[0].sha256));
    return [name, { sha256: gnark[0].sha256, size: gnark[0].size }];
  }));
}

globalThis.fetch = observe;
try {
  const manifest = new URL('../package.json', import.meta.resolve('@heliuslabs/spr'));
  const { version } = JSON.parse(readFileSync(manifest, 'utf8'));
  check(['0.9.0-alpha', '0.10.0-alpha'].includes(version));
  output.sdk = version;
  output.wire = version === '0.10.0-alpha' ? 'v2' : 'v1';
  const { createSprClient } = await import('@heliuslabs/spr');
  const { SignedTeePolicy } = await import('@heliuslabs/spr/client');
  stage = 'attestation';
  const client = await createSprClient({
    solanaRpcUrl: 'https://unused.invalid', indexerUrl: endpoint, proverUrl: endpoint,
    proverTee: SignedTeePolicy.forNetwork('mainnet'), fetch: observe,
  });
  const image = await client.attestProver();
  check(image.platform === 'aws-nitro' && image.imageId.length === 48);
  output.pcr0 = Buffer.from(image.imageId).toString('hex');
  output.attested = true;
  stage = 'health';
  output.before = await health(client);
  stage = 'catalog';
  const { keys } = await client.checkProverProvingKeys();
  output.entries = keys.length;
  output.artifacts = artifacts(keys);
  stage = 'runtime';
  try {
    const runtime = await client.fetchProvingKeySet();
    check(runtime.key('transfer_confidential_2_2.key').keySha256);
    output.runtime = 'default_key_loaded';
  } catch (e) {
    if (e?.code !== 'CLIENT_PROVING_KEY_SET') throw e;
    output.runtime = e.details?.check === 'runtime_missing' ? 'runtime_missing' : 'runtime_refused';
  }
  stage = 'health';
  output.after = await health(client);
  check(output.requests.length === stages.length);
} catch {
  output.failed_step = stage;
  process.exitCode = 1;
}
output.finished = Math.floor(Date.now() / 1000);
console.log(JSON.stringify(output, null, 2));
