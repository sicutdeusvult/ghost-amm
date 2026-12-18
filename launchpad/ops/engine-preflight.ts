/** Check the private engine against deployments/mainnet/README.md in one finalized bank. */
import { createHash } from 'node:crypto';
import { PROTOCOL_CONFIG_SIZE, decodeProtocolConfig } from '@heliuslabs/spr/interface';
import { MAINNET_GENESIS_HASH } from '../shared/src/constants.js';
import { readRingRegistration, ringStateOf } from '../shared/src/custom-rings.js';
import { POOL, poolConfigAddress } from '../shared/src/ghost-engine/mint.js';
import {
  REGISTRATION_BYTES, UPGRADEABLE_LOADER, readProgramAccount, readProgramData,
} from '../shared/src/ghost-engine/ring.js';
import type { RpcRead } from '../shared/src/ghost-markets/observe.js';

export const GHOST_RELEASE = Object.freeze({
  program: 'DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp',
  programData: 'rDmHkhC7e5rW75fEQVU3iayG2mZBJRHKkSDMKTK563Y',
  deploymentSlot: 477906333,
  upgradeAuthority: '4SzSXhgfpshaubUusMSNu6ePP7Ysmi9yDyeMN37vjgr7',
  fileBytes: 94840,
  sha256: 'a4f1387c6364806454d7d2c6eb2044e10693f0e4c4beafa50c830481f162beee',
  registration: 'FpgJWBu2xjZSFKgTU3hSE6Wjt3HFjNuLbULo6KV3f8AJ',
  // SPP governance can change this address independently of the GHOST program.
  // Review a rotation against independent finalized reads before replacing this pin.
  ringCreationAuthority: 'Dhf62DbddAc2uDNqnz13W8Z1MpF5MVJ8dvh3Uvhif7Tr',
});

// Display only locally defined reasons. RPC errors may include a URL containing a provider key.
export class PreflightError extends Error {}

export function account(raw: unknown, owner: string, executable: boolean, size: number): Buffer {
  const a = raw as { owner?: unknown; executable?: unknown; data?: unknown } | null;
  if (a?.owner !== owner || a.executable !== executable) throw new PreflightError('Missing account or unexpected owner or executable flag.');
  const d = a.data;
  if (!Array.isArray(d) || d.length !== 2 || d[1] !== 'base64' || typeof d[0] !== 'string' || d[0].length !== 4 * Math.ceil(size / 3)) {
    throw new PreflightError('Unexpected account size or encoding.');
  }
  const bytes = Buffer.from(d[0], 'base64');
  if (bytes.length !== size || bytes.toString('base64') !== d[0]) throw new PreflightError('Malformed account bytes.');
  return bytes;
}

/** Never use a caller-supplied digest in the live command. The override allows small offline fixtures. */
export async function inspectEngine(rpc: RpcRead, image: { fileBytes: number; sha256: string } = GHOST_RELEASE) {
  return (await readEngineSnapshot(rpc, [], image)).report;
}

/** Related records must be read from the same finalized bank as the program. */
export async function readEngineSnapshot(rpc: RpcRead, related: readonly string[],
  image: { fileBytes: number; sha256: string } = GHOST_RELEASE) {
  if (await rpc('getGenesisHash') !== MAINNET_GENESIS_HASH) throw new PreflightError('Expected Solana mainnet-beta.');
  const { program, programData, deploymentSlot, upgradeAuthority, registration } = GHOST_RELEASE;
  const pool = await poolConfigAddress();
  const result = await rpc('getMultipleAccounts', [
    [program, programData, registration, pool, ...related],
    { encoding: 'base64', commitment: 'finalized', minContextSlot: deploymentSlot },
  ]) as { context?: { slot?: number }; value?: unknown[] } | null;
  const slot = result?.context?.slot;
  if (!slot || !Number.isSafeInteger(slot) || slot < deploymentSlot || !Array.isArray(result?.value) || result.value.length !== 4 + related.length) {
    throw new PreflightError('Incomplete or stale snapshot.');
  }
  const [executable, data, ring, config] = result.value;
  if (readProgramAccount(account(executable, UPGRADEABLE_LOADER, true, 36)) !== programData) {
    throw new PreflightError('Unexpected program data address.');
  }
  const deployed = readProgramData(account(data, UPGRADEABLE_LOADER, false, 45 + image.fileBytes));
  if (deployed?.slot !== BigInt(deploymentSlot) || deployed.authority !== upgradeAuthority) {
    throw new PreflightError('Deployment slot or upgrade authority changed.');
  }
  const sha256 = createHash('sha256').update(deployed.file).digest('hex');
  if (sha256 !== image.sha256) throw new PreflightError('Program hash differs from the release.');
  const entry = await readRingRegistration(registration, account(ring, POOL, false, REGISTRATION_BYTES));
  if (entry?.program !== program || entry.authority !== '') throw new PreflightError('Registration or ring authority differs from the release.');
  const state = ringStateOf(entry);
  const protocol = decodeProtocolConfig(account(config, POOL, false, PROTOCOL_CONFIG_SIZE));
  const newTokens = protocol.splInterfaceCreationIsPermissionless === true;
  const blockers: string[] = [];
  // Permissionless activation applies at registration only. Inspect the existing
  // ring's own flags, including pause when the ring is also inactive.
  if (!entry.activated) blockers.push('Ring activation pending');
  if (entry.paused) blockers.push('Ring paused');
  if (entry.authorityRail) blockers.push('Unexpected authority rail enabled');
  if (protocol.ringCreationAuthority !== GHOST_RELEASE.ringCreationAuthority) {
    blockers.push('Pool ring activation authority changed');
  }
  if (!newTokens) blockers.push('New token registration restricted');
  const report = {
    network: 'mainnet-beta', commitment: 'finalized', slot,
    program, programData, deploymentSlot, upgradeAuthority, fileBytes: deployed.file.length, sha256,
    registration, state, activated: entry.activated, paused: entry.paused, authorityRail: entry.authorityRail,
    poolConfig: pool, ringCreationAuthority: protocol.ringCreationAuthority,
    permissionlessRingActivation: protocol.ringActivationIsPermissionless === true, permissionlessNewTokens: newTokens,
    blockers, unchecked: ['service', 'prover', 'indexer', 'independent review'],
  };
  return { report, related: result.value.slice(4) };
}
