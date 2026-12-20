// Called by check.sh in hosted mode. Only deterministic public test requests.
import { createHash } from 'node:crypto';
import { readFileSync, writeFileSync } from 'node:fs';

const origin = 'https://privacycash.fun';
const endpoint = origin + '/api/helius/v1/spr';
const requests = {
  'transfer_ring_1_2.key': '265b455c692ec960e3ca1944957fe15208964db8113c29d628a96f930c1f7897',
  'transfer_ring_2_4.key': '40ed8d69e1b600fbed798c138c25d3e39f2f96bfd7104e8175b6490a537f0ec5',
  'transfer_ring_3_4.key': '0269f88013b309d7633d115016b255f7da1f769a5721c6ec20c8b493ec37eabd',
  'transfer_eddsa_ring_1_2.key': '1dc2eecd84e72ccd8ff277b64aac8fefdb71a85009722acfb7a7c3743ca14e4e',
};
const sha = bytes => createHash('sha256').update(bytes).digest('hex');
const check = ok => { if (!ok) throw Error('Incomplete synthetic check'); };
const pathFor = name => '/prove/' + name.slice(0, -4);

export function fixtures(read) {
  return Object.entries(requests).map(([name, hash]) => {
    const bytes = read(name);
    check(sha(bytes) === hash);
    return { name, body: bytes.toString('utf8') };
  });
}

// Permit one policy fetch, one attestation, one catalog and at most one sync
// dispatch per pinned key. No SDK retry, re-attestation, queue or job polling.
export function transport(wire, send) {
  check(['v1', 'v2'].includes(wire));
  const policyPath = wire === 'v1' ? '/tee-policy/mainnet.json' : '/tee-policy/v2/mainnet.json';
  const seen = new Set();
  let active, phase = 'policy';
  async function guarded(input, init) {
    const req = new Request(input, init);
    const url = new URL(req.url);
    const headers = req.headers;
    const signal = AbortSignal.any([req.signal, AbortSignal.timeout(65000)]);
    const options = { signal, redirect: 'error', credentials: 'omit', cache: 'no-store' };
    if (phase === 'policy') {
      check(req.method === 'GET' && ![...headers].length &&
        req.url === 'https://d3gbdb0egjwcw9.cloudfront.net' + policyPath);
      phase = 'attest';
      return send(origin + '/api/tee-policy' + policyPath, options);
    }
    if (phase === 'attest') {
      check(req.method === 'GET' && req.url === endpoint + '/attestation' + url.search &&
        /^\?nonce=[0-9a-f]{64}$/.test(url.search) &&
        [...headers.keys()].every(k => k === 'spr-tee') &&
        headers.get('spr-tee') === (wire === 'v1' ? null : wire));
      phase = 'catalog';
      return send(req.url, { ...options, headers });
    }
    const enc = headers.get('spr-tee-enc') ?? '';
    check(headers.get('spr-tee') === wire && enc.length === (wire === 'v1' ? 64 : 2240) &&
      /^[a-f0-9]+$/.test(enc) && !/^0+$/.test(enc));
    if (phase === 'catalog') {
      check(req.method === 'GET' && req.url === endpoint + '/proving-keys' &&
        [...headers.keys()].join() === 'spr-tee,spr-tee-ciphertext,spr-tee-enc' &&
        /^(?:[0-9a-f]{2}){16,4096}$/.test(headers.get('spr-tee-ciphertext')));
      phase = 'proof';
      return send(req.url, { ...options, headers });
    }
    const row = active;
    check(row && !seen.has(row.route) && req.method === 'POST' && req.url === endpoint + row.route);
    check([...headers.keys()].join() === 'content-type,spr-tee,spr-tee-enc,x-sync' &&
      headers.get('x-sync') === 'true' && headers.get('content-type') === 'application/octet-stream');
    check(init.body instanceof Uint8Array && init.body.length > 16 && init.body.length <= 1 << 20);
    const body = Buffer.from(init.body);
    seen.add(row.route);
    const permit = await send(origin + '/api/proof-ticket', {
      ...options, method: 'POST', headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ route: row.route, digest: sha(body) }),
    });
    row.permit_http = permit.status;
    if (permit.status !== 200) {
      await permit.body?.cancel();
      throw Error('Permit unavailable');
    }
    const { ticket } = await permit.json();
    check(typeof ticket === 'string' && /^[a-f0-9]{64}$/.test(ticket));
    headers.set('x-proof-ticket', ticket);
    row.dispatched = true;
    const response = await send(req.url, { ...options, method: 'POST', headers, body });
    row.http = response.status;
    row.wire_header = response.headers.get('spr-tee') === wire;
    return response;
  }
  return {
    guarded,
    begin(name) {
      check(phase === 'proof' && Object.hasOwn(requests, name) && !seen.has(pathFor(name)));
      active = { route: pathFor(name), dispatched: false, permit_http: null, http: null,
        wire_header: false, outcome: 'incomplete' };
      return active;
    },
  };
}

export function failure(row, error) {
  if (!row.dispatched) return 'not_dispatched';
  if (!row.http) return 'transport_failed';
  if (!row.wire_header) return 'no_encrypted_reply';
  if (error?.code === 'CLIENT_PROVER_HTTP' && error.details?.method === 'prove') {
    row.encrypted_status = error.details.status;
    const code = error.details.reason?.split(':')[0];
    return ['proving_key_not_served', 'proving_key_mismatch'].includes(code) ? code : 'encrypted_refusal';
  }
  if (error?.code === 'CLIENT_PROVING_KEY_MISMATCH') return 'wrong_proving_key';
  return 'invalid_reply';
}

async function collect(config, report) {
  const { sdk, wire, pcr0, keys, sizes } = config;
  const inputs = fixtures(name => readFileSync('inputs/' + name + '.request'));
  const manifest = new URL('../package.json', import.meta.resolve('@heliuslabs/spr'));
  check(JSON.parse(readFileSync(manifest, 'utf8')).version === sdk);
  check(sdk === (wire === 'v1' ? '0.9.0-alpha' : '0.10.0-alpha'));
  const channel = transport(wire, globalThis.fetch.bind(globalThis));
  globalThis.fetch = channel.guarded;
  const { SignedTeePolicy } = await import('@heliuslabs/spr/client');
  const { ProverClient, PROVING_KEY_SHA256S, parseCheckedProof } = await import('@heliuslabs/spr/internal');
  check(inputs.every(({ name }) => PROVING_KEY_SHA256S[name] === keys[name]));
  const client = new ProverClient({
    url: endpoint, tee: SignedTeePolicy.forNetwork('mainnet'), fetch: channel.guarded,
  });
  const image = await client.attest();
  check(image.platform === 'aws-nitro' && Buffer.from(image.imageId).toString('hex') === pcr0);
  Object.assign(report, { sdk, wire, pcr0, attested: true });
  const catalog = (await client.checkProvingKeys()).keys;
  report.catalog_entries = catalog.length;
  report.matching_artifacts = [];
  for (const { name } of inputs) {
    const matches = catalog.filter(k => k.name === name);
    check(!catalog.some(k => k.name === name.slice(0, -4)));
    // A missing download is inconclusive. A conflicting pin stops all sends.
    if (!matches.length) continue;
    const files = matches[0].artifacts.filter(a => a.format === 'gnark');
    check(matches.length === 1 && files.length === 1 &&
      files[0].sha256 === keys[name] && files[0].size === sizes[name]);
    report.matching_artifacts.push(name);
  }
  for (const { name, body } of inputs) {
    const row = channel.begin(name);
    report.routes.push(row);
    const key = { name, sha256: keys[name] };
    let reply;
    try {
      reply = await client.send(body, 'sync', key, { timeoutMs: 70000 });
      check(row.dispatched && row.http === 200 && row.wire_header);
      parseCheckedProof(reply, key);
    } catch (error) {
      row.outcome = failure(row, error);
      if (!row.http || row.http === 429 || row.http >= 500) break;
      continue;
    }
    const data = JSON.stringify(reply);
    check(Buffer.byteLength(data) <= 8192);
    writeFileSync('replies/' + name + '.json', data, { mode: 0o600, flag: 'wx' });
    row.outcome = 'received';
  }
}

if (import.meta.main) {
  const report = { endpoint, started: Math.floor(Date.now() / 1000), attested: false,
    synthetic: true, routes: [], release: 'BLOCKED' };
  try {
    await collect(JSON.parse(readFileSync(0, 'utf8')), report);
    if (report.routes.length !== 4 || report.routes.some(r => r.outcome !== 'received')) process.exitCode = 2;
  } catch {
    report.error = 'collection_incomplete';
    process.exitCode = 1;
  }
  report.finished = Math.floor(Date.now() / 1000);
  console.log(JSON.stringify(report));
}
