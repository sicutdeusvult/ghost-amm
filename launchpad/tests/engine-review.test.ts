import { createHash } from 'node:crypto';
import { PROTOCOL_CONFIG_SIZE, StateDiscriminator } from '@heliuslabs/spr/interface';
import bs58 from 'bs58';
import { describe, expect, it } from 'vitest';
import { GHOST_RELEASE, inspectEngine } from '../ops/engine-preflight.js';
import { rehearseEngine } from '../ops/engine-rehearse.js';
import { MAINNET_GENESIS_HASH } from '../shared/src/constants.js';
import { ringConfigAddress } from '../shared/src/custom-rings.js';
import { POOL, poolConfigAddress } from '../shared/src/ghost-engine/mint.js';
import { FEE_TIERS_BPS } from '../shared/src/ghost-engine/profile.js';
import { UPGRADEABLE_LOADER } from '../shared/src/ghost-engine/ring.js';
import type { RpcRead } from '../shared/src/ghost-markets/observe.js';
import { parseUnits } from '../shared/src/units.js';

const lamports = (sol: string) => parseUnits(sol, 9);
const image = Buffer.from('local fixture');
const digest = { fileBytes: image.length, sha256: createHash('sha256').update(image).digest('hex') };

async function snapshot() {
  const { program, programData, registration, upgradeAuthority, deploymentSlot } = GHOST_RELEASE;
  const loader = Buffer.alloc(36);
  loader[0] = 2;
  loader.set(bs58.decode(programData), 4);
  const deployed = Buffer.alloc(45 + image.length);
  deployed[0] = 3;
  deployed.writeBigUInt64LE(BigInt(deploymentSlot), 4);
  deployed[12] = 1;
  deployed.set(bs58.decode(upgradeAuthority), 13);
  deployed.set(image, 45);
  const ring = Buffer.alloc(69);
  ring[0] = 4;
  ring.set(bs58.decode(program), 33);
  ring[68] = (await ringConfigAddress(program)).bump;
  const pool = Buffer.alloc(PROTOCOL_CONFIG_SIZE);
  pool[0] = StateDiscriminator.protocolConfig;
  // Fourth 32-byte authority after the discriminator in SPR ProtocolConfig.
  pool.set(bs58.decode(GHOST_RELEASE.ringCreationAuthority), 97);
  pool[163] = 1; // permissionless SPL interfaces
  const account = (owner: string, executable: boolean, bytes: Buffer) =>
    ({ owner, executable, get data() { return [bytes.toString('base64'), 'base64']; } });
  const result = {
    context: { slot: deploymentSlot + 100 },
    value: [
      account(UPGRADEABLE_LOADER, true, loader),
      account(UPGRADEABLE_LOADER, false, deployed),
      account(POOL, false, ring),
      account(POOL, false, pool),
    ],
  };
  const rpc: RpcRead = async (method, params) => {
    if (method === 'getGenesisHash') return MAINNET_GENESIS_HASH;
    expect(method).toBe('getMultipleAccounts');
    expect(params).toEqual([
      [program, programData, registration, await poolConfigAddress()],
      { encoding: 'base64', commitment: 'finalized', minContextSlot: deploymentSlot },
    ]);
    return result;
  };
  return { rpc, result, loader, deployed, ring, pool };
}

describe('GHOST release inspection', () => {
  it('distinguishes activation from token permission and a pause', async () => {
    const { rpc, ring, pool } = await snapshot();
    expect(await inspectEngine(rpc, digest)).toMatchObject({
      state: 'waiting', activated: false, paused: false, authorityRail: false,
      ringCreationAuthority: GHOST_RELEASE.ringCreationAuthority,
      permissionlessNewTokens: true, permissionlessRingActivation: false,
      blockers: ['Ring activation pending'],
    });
    ring[67] = 1;
    ring[66] = 1;
    expect((await inspectEngine(rpc, digest)).blockers).toEqual(['Ring paused']);
    ring[66] = 0;
    pool[163] = 0;
    expect((await inspectEngine(rpc, digest)).blockers).toEqual(['New token registration restricted']);
    pool[163] = 1;
    expect(await inspectEngine(rpc, digest)).toMatchObject({ state: 'active', blockers: [], unchecked: expect.arrayContaining(['prover']) });
  });

  it('does not retroactively activate a registered ring or hide its pause', async () => {
    const { rpc, ring, pool } = await snapshot();
    pool[162] = 1;
    expect(await inspectEngine(rpc, digest)).toMatchObject({
      permissionlessRingActivation: true, activated: false, blockers: ['Ring activation pending'],
    });
    ring[66] = 1;
    expect(await inspectEngine(rpc, digest)).toMatchObject({
      activated: false, paused: true, blockers: ['Ring activation pending', 'Ring paused'],
    });
  });

  it('holds an active ring for review if the separate authority rail is enabled', async () => {
    const { rpc, ring } = await snapshot();
    ring[67] = ring[65] = 1;
    expect(await inspectEngine(rpc, digest)).toMatchObject({
      state: 'active', activated: true, paused: false, authorityRail: true,
      blockers: ['Unexpected authority rail enabled'],
    });
  });

  it('reports the observed activation authority and holds a rotation for review', async () => {
    const { rpc, ring, pool } = await snapshot();
    ring[67] = 1;
    pool.set(bs58.decode(GHOST_RELEASE.upgradeAuthority), 97);
    expect(await inspectEngine(rpc, digest)).toMatchObject({
      state: 'active', ringCreationAuthority: GHOST_RELEASE.upgradeAuthority,
      blockers: ['Pool ring activation authority changed'],
    });
  });

  it('rejects a different chain, bytes from a different release, and stale snapshots', async () => {
    const { rpc, result } = await snapshot();
    await expect(inspectEngine(async () => 'devnet')).rejects.toThrow(/mainnet/);
    await expect(inspectEngine(rpc)).rejects.toThrow(/size/);
    result.context.slot = GHOST_RELEASE.deploymentSlot - 1;
    await expect(inspectEngine(rpc, digest)).rejects.toThrow(/stale/);
  });

  it.each([
    ['loader', 4, 'program data address'],
    ['deployed', 4, 'Deployment slot'],
    ['deployed', 13, 'upgrade authority'],
    ['deployed', 45, 'Program hash'],
    ['ring', 1, 'ring authority'],
    ['ring', 33, 'Registration'],
    ['ring', 68, 'Registration'],
  ] as const)('rejects changed %s byte %i', async (file, offset, message) => {
    const fixture = await snapshot();
    fixture[file][offset] = fixture[file][offset]! ^ 1;
    await expect(inspectEngine(fixture.rpc, digest)).rejects.toThrow(message);
  });

  it.each([0, 1, 2, 3])('checks the owner and executable flag of account %i', async index => {
    const { rpc, result } = await snapshot();
    const account = result.value[index]!;
    account.executable = !account.executable;
    await expect(inspectEngine(rpc, digest)).rejects.toThrow(/executable/);
    account.executable = !account.executable;
    account.owner = GHOST_RELEASE.program;
    await expect(inspectEngine(rpc, digest)).rejects.toThrow(/owner/);
  });
});

describe('offline GHOST launch rehearsal', () => {
  it.each(FEE_TIERS_BPS)('balances graduation change and both fee accounts at %i bps', async tier => {
    const result = await rehearseEngine('HAUNT', String(tier), '1.25');
    expect(result).toMatchObject({ mode: 'offline', supply: '1000000000', openingValuationSol: '30' });
    expect(result.unsignedInstructionPrograms).toHaveLength(8);
    expect(result.unsignedInstructionPrograms[4]).toBe(POOL);
    expect(result.trades).toMatchObject([
      { side: 'buy', before: 'curve', after: 'curve', changeSol: '0' },
      { side: 'buy', graduates: true, after: 'pool', reserveSol: '88.576623265' },
      { side: 'sell', before: 'pool', after: 'pool' },
    ]);
    const [first, last] = result.trades;
    expect(lamports(last!.changeSol) + lamports(last!.reserveSol) + lamports(first!.feeSol) + lamports(last!.feeSol))
      .toBe(lamports('101.25'));
    const fees = result.trades.map(t => lamports(t.feeSol));
    expect(lamports(result.creatorFeesSol)).toBe(fees.reduce((sum, f) => sum + f * 3n / 10n, 0n));
    expect(lamports(result.creatorFeesSol) + lamports(result.platformFeesSol)).toBe(fees.reduce((a, b) => a + b));
  });

  it('skips the second buy when the first one completes the curve', async () => {
    const { trades } = await rehearseEngine('FAST', '300', '100');
    expect(trades).toMatchObject([{ side: 'buy', graduates: true }, { side: 'sell', before: 'pool' }]);
  });

  it('rejects an invalid symbol, fee tier, fractional lamport, and an opening below the fee floor', async () => {
    await expect(rehearseEngine('bad')).rejects.toThrow(/symbol/);
    await expect(rehearseEngine('GOOD', '250')).rejects.toThrow(/fee/);
    await expect(rehearseEngine('GOOD', '300', '0.0000000001')).rejects.toThrow(/decimal/);
    await expect(rehearseEngine('GOOD', '300', '0.000001')).rejects.toThrow(/too_small/);
  });
});
