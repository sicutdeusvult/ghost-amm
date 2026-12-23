import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { MAX_MERGE_INPUTS, MAX_RING_MERGE_INPUTS, ShieldedPoolError } from '@heliuslabs/spr/interface';
import { catalogCoverage } from '../ops/sdk-prover-check.js';

// Pinned in the loader records at mainnet deployment slot 484623741.
const required = {
  'transfer_eddsa_ring_1_2.key': '7c1279993d4dbf7001fb53d772aaedd5e3298cc921c07172007d7a1aa1b073fe',
  'transfer_ring_1_2.key': '4b8aef1041505021e293579fdb44b68a3d045b86a1136632b0b80e87ab33c858',
  'transfer_ring_2_4.key': 'dcf605014f0f692c266fb0fc6d8c00e6ed314fdf44aa08ef3b0260aaa7c860ce',
  'transfer_ring_3_4.key': '173e11da31931b66f3819e7dd5620de68560655faf88de9439e272ddaa4566e7',
};
const sdk = readFileSync(new URL('../node_modules/@heliuslabs/spr/dist/interface/proving-keys.js', import.meta.url), 'utf8');
const pins = new Map(Array.from(sdk.matchAll(/"([^"]+\.key)": "([0-9a-f]{64})"/g), m => [m[1], m[2]]));
const keys = Object.entries(required).map(([name, sha256]) => ({
  name, artifacts: [{ format: 'gnark' as const, size: 1, sha256, url: 'https://example.invalid' }],
}));

describe('SPP 1.1 release compatibility', () => {
  it('uses the post-ceremony key set independently of the shared npm version', () => {
    expect(pins.size).toBe(136);
    for (const [name, hash] of Object.entries(required)) expect(pins.get(name)).toBe(hash);
    expect(catalogCoverage({ keys }).ghostPins.verified).toBe(true);
  });

  it('keeps the three runtime-authorized shapes separate from the anonymous transfer', () => {
    expect(catalogCoverage({ keys: keys.slice(0, 1) }).ghostPins).toEqual({
      verified: false, absent: Object.keys(required).slice(1),
    });
    const previous = structuredClone(keys);
    previous[0]!.artifacts[0]!.sha256 = 'be870f661af275e750811807628d07117a6ff353d6dd69695e16940bbea4f016';
    expect(() => catalogCoverage({ keys: previous })).toThrow(/mismatch/);
  });

  it('recognizes the current ring limit and pool errors', () => {
    expect(MAX_RING_MERGE_INPUTS).toBe(MAX_MERGE_INPUTS - 1);
    expect(ShieldedPoolError.PublicWithdrawDisabled).toBe(7092);
    expect(ShieldedPoolError.UnexpectedAttestation).toBe(7093);
  });
});
