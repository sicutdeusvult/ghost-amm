import { readFileSync } from 'node:fs';
import { ClientError, type SprClient } from '@heliuslabs/spr/client';
import { describe, expect, it, vi } from 'vitest';
import { catalogCoverage, checkProver, publicReader } from '../ops/sdk-prover-check.js';
import * as privacy from '../shared/src/privacy.js';

const api = 'https://privacycash.fun/api';
const prover = api + '/helius/v1/spr';
const challenge = prover + '/attestation?nonce=' + 'a'.repeat(64);
const policy = api + '/tee-policy/tee-policy/v2/mainnet.json';
const encrypted = { 'Spr-Tee': 'v2', 'Spr-Tee-Enc': '01'.repeat(32), 'Spr-Tee-Ciphertext': '02'.repeat(32) };

describe('public prover check', () => {
  it('refuses malformed policy before an attestation challenge, without falling back', async () => {
    const send = vi.fn(async () => new Response('{"invalid":true}'));
    const result = await checkProver(false, send);
    expect(result).toMatchObject({ ok: false, attestation: null, stage: 'attestation', failure: 'CLIENT_PROVER_TEE_ATTESTATION' });
    expect(send).toHaveBeenCalledOnce();
    expect(send).toHaveBeenCalledWith(policy, expect.objectContaining({ method: 'GET', credentials: 'omit', redirect: 'error' }));
  });

  it('redacts network errors and never requests a proof', async () => {
    const result = await checkProver(true, async () => { throw new Error('test-provider-detail'); });
    expect(result.ok).toBe(false);
    expect(JSON.stringify(result)).not.toContain('test-provider-detail');
  });

  it('denies non-metadata routes, redirects, supplied credentials and plaintext catalog requests', async () => {
    const send = vi.fn(async () => new Response(''));
    const read = publicReader(send, () => {});
    for (const url of [
      prover + '/prove', prover + '/prove/transfer_ring_1_2', prover + '/health', api + '/helius',
      policy + '?api-key=test', policy.replace('https:', 'http:'), policy.replace('privacycash.fun', 'example.com'),
      policy.replace('https://', 'https://example@'), challenge + '&nonce=00', challenge.slice(0, -1), prover + '/proving-keys',
    ]) await expect(read(url)).rejects.toThrow();
    await expect(read(policy, { method: 'POST' })).rejects.toThrow();
    await expect(read(policy, { body: 'test' })).rejects.toThrow();
    await expect(read(challenge, { headers: { authorization: 'test' } })).rejects.toThrow();
    await expect(read(prover + '/proving-keys', { headers: encrypted })).rejects.toThrow();
    expect(send).not.toHaveBeenCalled();
  });

  it('requires a new SDK nonce and matching encrypted catalog headers', async () => {
    const send = vi.fn(async () => new Response(''));
    const observe = vi.fn();
    const read = publicReader(send, observe);
    await read(challenge, { headers: { 'Spr-Tee': 'v2' } });
    expect(observe).toHaveBeenCalledWith('v2');
    await expect(read(challenge)).rejects.toThrow();
    await expect(read(challenge.replace('a'.repeat(64), 'c'.repeat(64)))).rejects.toThrow(/protocol changed/);
    await expect(read(prover + '/proving-keys')).rejects.toThrow();
    await expect(read(prover + '/proving-keys', { headers: { ...encrypted, 'Spr-Tee': 'v1' } })).rejects.toThrow();
    for (const bad of ['01', '0'.repeat(33), 'x'.repeat(64), '0'.repeat(8194)]) {
      await expect(read(prover + '/proving-keys', { headers: { ...encrypted, 'Spr-Tee-Enc': bad } })).rejects.toThrow();
      await expect(read(prover + '/proving-keys', { headers: { ...encrypted, 'Spr-Tee-Ciphertext': bad } })).rejects.toThrow();
    }
    await read(prover + '/proving-keys', { headers: encrypted });
    expect(send).toHaveBeenCalledTimes(2);
  });
});

// The package does not publicly export this table. Read the installed release text for
// an offline cross-check only. Production always calls the public SDK comparison.
const sdk = readFileSync(new URL('../node_modules/@heliuslabs/spr/dist/interface/proving-keys.js', import.meta.url), 'utf8');
const keys = Array.from(sdk.matchAll(/"([^"]+\.key)": "([0-9a-f]{64})"/g), ([, name, sha256]) => ({
  name: name!, artifacts: [{ format: 'gnark' as const, sha256: sha256!, size: 1, url: 'https://example.invalid' }],
}));

describe('metadata scope', () => {
  const runtime = 'e15a18131e325c1ca988fa3a0b025ecec3be37adf98a9bb5a213e5162e907917';
  async function observe(onlyDefault: boolean, catalog: typeof keys, digest: string | null, v2 = true) {
    const make = vi.spyOn(privacy, 'createRingsClient').mockImplementation(async options => ({
      async attestProver() {
        await options.fetch!(challenge, v2 ? { headers: { 'Spr-Tee': 'v2' } } : {});
        return { platform: 'aws-nitro', imageId: new Uint8Array(48) };
      },
      async checkProverProvingKeys() { return { keys: catalog }; },
      async fetchProvingKeySet() {
        if (digest === null) throw new ClientError('CLIENT_PROVING_KEY_SET', { details: { check: 'runtime_missing' } });
        return { cacheKey: digest };
      },
    } as unknown as SprClient));
    try {
      return await checkProver(onlyDefault, async () => new Response(''));
    } finally {
      make.mockRestore();
    }
  }

  it('distinguishes default static coverage from missing custom keys and runtime metadata', async () => {
    const defaults = keys.filter(k => !k.name.includes('ring'));
    for (const onlyDefault of [true, false]) {
      expect(await observe(onlyDefault, defaults, null)).toMatchObject({
        ok: onlyDefault, hostedRoutingVerified: false, releaseAuthorized: false, fullMetadataMatched: false,
        fullMetadataBlockers: ['ghost_pins_incomplete', 'runtime_missing'],
      });
    }
  });

  it('requires v2 and the runtime set even when all static catalog entries are present', async () => {
    expect(await observe(false, keys, null)).toMatchObject({ ok: false, fullMetadataBlockers: ['runtime_missing'] });
    expect(await observe(false, keys, runtime, false)).toMatchObject({ ok: false, fullMetadataBlockers: ['wire_v2_required'] });
    expect(await observe(false, keys, runtime)).toMatchObject({
      ok: true, fullMetadataMatched: true, fullMetadataBlockers: [], releaseAuthorized: false, hostedRoutingVerified: false,
    });
    expect(await observe(true, keys, '0'.repeat(64))).toMatchObject({
      ok: false, stage: 'runtime-metadata', fullMetadataMatched: false, releaseAuthorized: false,
    });
  });
});

describe('release pin coverage', () => {
  it('binds the full signer and merge set and checks the four GHOST keys independently', () => {
    expect(keys).toHaveLength(136);
    const full = catalogCoverage({ keys: [...keys].reverse() });
    expect(full.defaultPins).toMatchObject({ count: 41, verified: true });
    expect(full.ghostPins).toEqual({ absent: [], verified: true });
    const filtered = catalogCoverage({ keys: keys.filter(k => !k.name.includes('ring')) });
    expect(filtered.defaultPins.verified).toBe(true);
    expect(filtered.ghostPins.absent).toHaveLength(4);
    expect(filtered.ghostPins.verified).toBe(false);
  });

  it('refuses missing, ambiguous or rotated metadata even under the same name', () => {
    const merge = keys.find(k => k.name === 'merge_24_1.key')!;
    const ghost = keys.find(k => k.name === 'transfer_eddsa_ring_1_2.key')!;
    expect(catalogCoverage({ keys: keys.filter(k => k !== merge) }).defaultPins.verified).toBe(false);
    const changed = (entry: typeof merge) => keys.map(k => k === entry
      ? { ...k, artifacts: [{ ...k.artifacts[0]!, sha256: '0'.repeat(64) }] } : k);
    expect(catalogCoverage({ keys: changed(merge) }).defaultPins.verified).toBe(false);
    expect(() => catalogCoverage({ keys: changed(ghost) })).toThrow(/mismatch/);
    expect(() => catalogCoverage({ keys: [...keys, merge] })).toThrow(/Ambiguous/);
    expect(() => catalogCoverage({ keys: [{ ...merge, artifacts: [...merge.artifacts, ...merge.artifacts] }] })).toThrow(/Ambiguous/);
  });
});
