/**
 * node --import tsx ops/sdk-prover-check.ts [--default-pins-only]
 *
 * The full v2 diagnostic requires the static catalog and the separate default runtime set.
 * The default-pins-only mode reports just the application's static signer and merge coverage.
 * Neither mode establishes custom routing or authorizes a launch. Exit 2 means incomplete or rejected.
 * No wallet, env file, RPC call, proof request, transaction or key download.
 */
import { createHash } from 'node:crypto';
import { pathToFileURL } from 'node:url';
import { ClientError, type ProvingKeyReport } from '@heliuslabs/spr/client';
import { createRingsClient } from '../shared/src/privacy.js';

const API = 'https://privacycash.fun/api';
const SPR = API + '/helius/v1/spr';
const RELAY = API + '/tee-policy';
const POLICY = RELAY + '/tee-policy/';
const DEFAULT = /^(?:transfer_confidential_[0-9]+_[0-9]+|merge_[0-9]+_1)\.key$/;

// Helius privacy-rings f328bb498463527664f7bc6455f6d4f69dbdbf56
// prover/server/prover/provingkeys/{proving-keys.lock,zopro-keys.lock}.
// SHA-256 of compact JSON rows in ASCII name order. These bind the proving artifacts
// from which the SDK's verifiers were generated. No on-chain byte comparison is implied.
// Default rows [name, gnark sha256], runtime cache rows add zopro sha256 and size.
const DEFAULT_DIGEST = '83d52d7f396deef1ec6ddb50886fbba04ba663531eedbed4a68c63389da0a3b9';
const RUNTIME_DIGEST = 'e15a18131e325c1ca988fa3a0b025ecec3be37adf98a9bb5a213e5162e907917';
const GHOST = {
  'transfer_eddsa_ring_1_2.key': '7c1279993d4dbf7001fb53d772aaedd5e3298cc921c07172007d7a1aa1b073fe',
  'transfer_ring_1_2.key': '4b8aef1041505021e293579fdb44b68a3d045b86a1136632b0b80e87ab33c858',
  'transfer_ring_2_4.key': 'dcf605014f0f692c266fb0fc6d8c00e6ed314fdf44aa08ef3b0260aaa7c860ce',
  'transfer_ring_3_4.key': '173e11da31931b66f3819e7dd5620de68560655faf88de9439e272ddaa4566e7',
};

class Refused extends Error {}

/** A successful SDK comparison alone permits omitted rows. Require membership as well. */
export function catalogCoverage(catalog: ProvingKeyReport) {
  const keys = new Map<string, string>();
  for (const { name, artifacts } of catalog.keys) {
    const gnark = artifacts.filter(a => a.format === 'gnark');
    const digest = gnark[0]?.sha256;
    if (keys.has(name) || gnark.length !== 1 || !digest || !/^[0-9a-f]{64}$/.test(digest)) {
      throw new Refused('Ambiguous or malformed catalog');
    }
    keys.set(name, digest);
  }
  const rows = [...keys].filter(([name]) => DEFAULT.test(name)).sort(([a], [b]) => a < b ? -1 : a > b ? 1 : 0);
  const sha256 = createHash('sha256').update(JSON.stringify(rows)).digest('hex');
  const absent: string[] = [];
  for (const [name, pin] of Object.entries(GHOST)) {
    if (!keys.has(name)) absent.push(name);
    else if (keys.get(name) !== pin) throw new Refused('GHOST pin mismatch');
  }
  return {
    entries: keys.size,
    defaultPins: { count: rows.length, sha256, verified: rows.length === 41 && sha256 === DEFAULT_DIGEST },
    ghostPins: { absent, verified: absent.length === 0 },
  };
}

type Wire = 'v1' | 'v2';

/** Allow only the signed policy, a fresh SDK challenge and encrypted metadata GETs. */
export function publicReader(send: typeof fetch, challenge: (wire: Wire) => void): typeof fetch {
  const seen = new Set<string>();
  let selected: Wire | undefined;
  return async (input, init = {}) => {
    if (typeof input !== 'string' && !(input instanceof URL)) throw new Refused('Unexpected request');
    const url = new URL(input);
    const headers = new Headers(init.headers);
    const wire = headers.get('spr-tee');
    const names = [...headers.keys()];
    if ((init.method ?? 'GET') !== 'GET' || init.body != null || url.username || url.password || url.hash) {
      throw new Refused('Unexpected request');
    }
    if (url.href === POLICY + 'v2/mainnet.json' || url.href === POLICY + 'mainnet.json') {
      if (names.length) throw new Refused('Unexpected policy headers');
    } else if (url.origin + url.pathname === SPR + '/attestation') {
      if (!/^\?nonce=[0-9a-f]{64}$/.test(url.search) || seen.has(url.search) ||
          !(names.length === 0 || (names.length === 1 && wire === 'v2'))) {
        throw new Refused('Invalid challenge');
      }
      seen.add(url.search);
      const current = wire === 'v2' ? 'v2' : 'v1';
      if (selected !== undefined && selected !== current) throw new Refused('Prover protocol changed');
      selected = current;
      challenge(selected);
    } else if (url.href === SPR + '/proving-keys') {
      if (!selected || names.length !== 3 || wire !== selected ||
          !/^(?:[0-9a-f]{2}){16,4096}$/.test(headers.get('spr-tee-enc') ?? '') ||
          !/^(?:[0-9a-f]{2}){16,4096}$/.test(headers.get('spr-tee-ciphertext') ?? '')) {
        throw new Refused('Encrypted key catalog required');
      }
    } else {
      throw new Refused('Unexpected route');
    }
    const request = { method: 'GET', headers, signal: init.signal, credentials: 'omit', cache: 'no-store', redirect: 'error' } as const;
    return send(url.href, request);
  };
}

export async function checkProver(defaultOnly = false, send: typeof fetch = globalThis.fetch) {
  const metadata = {
    scope: defaultOnly ? 'default-pins-only' : 'default-and-ghost',
    checkedAt: new Date().toISOString(),
    network: 'mainnet', relay: SPR, staticPins: true, onChainVerifierChecked: false, proofRequested: false,
    hostedRoutingVerified: false, releaseAuthorized: false,
  };
  let stage = 'attestation';
  let wire: Wire | undefined;
  let attestation: { wire: Wire; platform: string; imageId: string } | null = null;
  let catalog: ReturnType<typeof catalogCoverage> | null = null;
  try {
    const client = await createRingsClient({
      rpcUrl: API + '/helius', sprUrl: SPR, teePolicyRelay: RELAY,
      fetch: publicReader(send, version => { wire = version; }),
    });
    const context = { timeoutMs: 45_000 };
    const attested = await client.attestProver(context);
    if (!wire) throw new Refused('No live challenge');
    attestation = { wire, platform: attested.platform, imageId: Buffer.from(attested.imageId).toString('hex') };
    stage = 'static-pins';
    catalog = catalogCoverage(await client.checkProverProvingKeys(context));
    stage = 'runtime-metadata';
    let runtime: 'matched' | 'not-published' = 'matched';
    try {
      // Read only. The app uses static pins, never install a runtime set from this response.
      const set = await client.fetchProvingKeySet(context);
      if (set.cacheKey !== RUNTIME_DIGEST) throw new Refused('Unexpected runtime set');
    } catch (error) {
      if (!(error instanceof ClientError && error.code === 'CLIENT_PROVING_KEY_SET' &&
            error.details && 'check' in error.details && error.details.check === 'runtime_missing')) throw error;
      runtime = 'not-published';
    }
    // The SDK's runtime set contains only signer and merge shapes. Never
    // infer custom route support from that set or a default-only pass.
    const fullMetadataBlockers: string[] = [];
    if (wire !== 'v2') fullMetadataBlockers.push('wire_v2_required');
    if (!catalog.defaultPins.verified) fullMetadataBlockers.push('default_pins_incomplete');
    if (!catalog.ghostPins.verified) fullMetadataBlockers.push('ghost_pins_incomplete');
    if (runtime !== 'matched') fullMetadataBlockers.push('runtime_missing');
    const fullMetadataMatched = fullMetadataBlockers.length === 0;
    const ok = defaultOnly ? catalog.defaultPins.verified : fullMetadataMatched;
    return { ...metadata, attestation, catalog, runtime, fullMetadataBlockers, fullMetadataMatched, ok };
  } catch (error) {
    // Do not echo provider responses, URLs with nonces, or arbitrary error messages.
    const failure = error instanceof ClientError ? error.code : error instanceof Refused ? error.message : 'Check failed';
    return { ...metadata, attestation, catalog, stage, failure, fullMetadataMatched: false, ok: false };
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const args = process.argv.slice(2);
  if (args.length > 1 || (args.length === 1 && args[0] !== '--default-pins-only')) {
    console.error('Usage: node --import tsx ops/sdk-prover-check.ts [--default-pins-only]');
    process.exitCode = 2;
  } else {
    const check = await checkProver(args.length === 1);
    console.log(JSON.stringify(check, null, 2));
    process.exitCode = check.ok ? 0 : 2;
  }
}
