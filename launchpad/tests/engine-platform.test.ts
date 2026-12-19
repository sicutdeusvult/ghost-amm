import { address, getAddressEncoder, getProgramDerivedAddress } from '@solana/kit';
import { USER_REGISTRY_PROGRAM_ID } from '@heliuslabs/spr/interface';
import { initializePoseidon } from '@heliuslabs/spr/keypair';
import { beforeAll, describe, expect, it, vi } from 'vitest';
import { compareRegistry, inspectPlatform, ownerMatches, platformLine, publicWallet, releaseOwner } from '../ops/engine-platform.js';
import { GHOST_RELEASE } from '../ops/engine-preflight.js';
import { MAINNET_GENESIS_HASH } from '../shared/src/constants.js';

// Public synthetic maker 43, also checked by tools/test_release_inputs.py.
const wallet = address('5eUm8K9YiCqAxtyZgmmN1NGhmD3D2C9Azp2Za7nxwhiN');
const expected = 'daa90e7d6c38ff6b19bba6e06ea25721bba73dc5480e6a86e7193737cc6d1a24';
const line = 'platform 014508a07aa941707f3eb2db94c8897a80b2c1197476b6de213ac273df7d86c4ff'
  + '00284c4872eacd80a47f0a7845e60be27afa0215c1d6e3ff2b7a0e74d8b6fec0fe0'
  + '4b888efdbef080b208468443379710043b21ab9802e968769cc50f9f81ed59f4b';

async function fixture() {
  const identity = platformLine(line);
  const bytes = getAddressEncoder().encode(wallet);
  const [pda, bump] = await getProgramDerivedAddress({
    programAddress: USER_REGISTRY_PROGRAM_ID, seeds: [new TextEncoder().encode('zolana/registry/v0'), bytes],
  });
  const record = Buffer.concat([Buffer.of(1), bytes, Buffer.of(bump), identity.toBytes().slice(34), Buffer.of(0)]);
  const raw = { owner: USER_REGISTRY_PROGRAM_ID, executable: false, lamports: 10,
    get data() { return [record.toString('base64'), 'base64']; } };
  return { identity, raw, record, pda };
}

beforeAll(async () => { await initializePoseidon(); });

describe('public GHOST fee identity', () => {

  it('checks one V70 platform line against the little-endian owner without trusting the wallet alone', () => {
    const identity = platformLine(line + '\r\n');
    expect(identity.solanaAddress()).toBe(wallet);
    expect(ownerMatches(identity, expected)).toBe(true);
    expect(ownerMatches(identity, releaseOwner())).toBe(false);
    expect(() => publicWallet(GHOST_RELEASE.program)).toThrow();
    for (const bad of [line.slice(0, -2), line + '\nother', 'platform ' + wallet, line.toUpperCase(), line + '\n\n']) {
      expect(() => platformLine(bad)).toThrow();
    }
  });

  it('keeps owner and viewing key checks separate and never enables a release', async () => {
    const { identity, record, raw } = await fixture();
    expect(await compareRegistry(wallet, raw, expected, identity)).toEqual({
      registered: true, ownerMatch: true, originalOwnerMatch: true,
      fullAddressMatch: true, identityVerified: true, releaseAuthorized: false,
    });
    expect(await compareRegistry(wallet, raw, expected)).toMatchObject({ ownerMatch: true, identityVerified: false });
    expect(await compareRegistry(wallet, raw, releaseOwner(), identity)).toMatchObject({
      ownerMatch: false, originalOwnerMatch: false, fullAddressMatch: true, identityVerified: false,
    });
    record[67] = record[67]! ^ 1;
    expect(await compareRegistry(wallet, raw, expected, identity)).toMatchObject({
      ownerMatch: true, fullAddressMatch: false, identityVerified: false,
    });
    record[35] = record[35]! ^ 1;
    expect(await compareRegistry(wallet, raw, expected, identity)).toMatchObject({
      ownerMatch: false, originalOwnerMatch: true, identityVerified: false,
    });
  });

  it('distinguishes no record from malformed data, wrong owner, wallet or PDA bump', async () => {
    expect(await compareRegistry(wallet, null, expected)).toMatchObject({
      registered: false, ownerMatch: null, identityVerified: false,
    });
    const { raw } = await fixture();
    for (const bad of [{ owner: wallet }, { executable: true }, { data: ['', 'base64'] }, { lamports: 0 }]) {
      await expect(compareRegistry(wallet, { ...raw, ...bad }, expected)).rejects.toThrow();
    }
    for (const i of [0, 1, 33, 66, 99]) {
      const altered = await fixture();
      altered.record[i] = altered.record[i]! ^ 128;
      await expect(compareRegistry(wallet, altered.raw, expected)).rejects.toThrow();
    }
  });

  it('rejects a conflicting public line before any network call and insists on one complete bank', async () => {
    const { identity, pda } = await fixture();
    const rpc = vi.fn(async (method: string) => method === 'getGenesisHash' ? MAINNET_GENESIS_HASH :
      { context: { slot: GHOST_RELEASE.deploymentSlot + 1 }, value: [null, null, null, null] });
    await expect(inspectPlatform(rpc, GHOST_RELEASE.upgradeAuthority, identity)).rejects.toThrow(/different wallet/);
    expect(rpc).not.toHaveBeenCalled();
    await expect(inspectPlatform(rpc, wallet)).rejects.toThrow(/Incomplete/);
    expect(rpc).toHaveBeenCalledTimes(2);
    expect(rpc).toHaveBeenLastCalledWith('getMultipleAccounts', [
      [GHOST_RELEASE.program, GHOST_RELEASE.programData, GHOST_RELEASE.registration, expect.any(String), pda],
      { commitment: 'finalized', encoding: 'base64', minContextSlot: GHOST_RELEASE.deploymentSlot },
    ]);
  });
});

describe('offline fee owner recovery on synthetic data', () => {
  it('only exports a public line for the intended wallet, owner and consistent key halves', async () => {
    const { checkBytes } = await import('../ops/platform-owner-offline.mjs');
    const { identity } = await fixture();
    const synthetic = () => Uint8Array.from([...new Uint8Array(32).fill(43), ...identity.signingPublicKey.ed25519()]);
    const input = synthetic();
    expect(checkBytes(input, wallet, expected)).toBe(line);
    expect(input.every(x => x === 0)).toBe(true);
    expect(checkBytes(synthetic(), wallet, releaseOwner())).toBeNull();
    expect(() => checkBytes(synthetic(), GHOST_RELEASE.upgradeAuthority, expected)).toThrow();
    for (const index of [0, 32]) {
      const wrong = synthetic();
      wrong[index] = wrong[index]! ^ 1;
      expect(() => checkBytes(wrong, wallet, expected)).toThrow();
      expect(wrong.every(x => x === 0)).toBe(true);
    }
  });
});
