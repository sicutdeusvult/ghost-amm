/** Compare a public SPR identity with the fee owner in the pinned release.
 * No signing, env-file loading, key derivation, or service configuration.
 */
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import { address, isOffCurveAddress, type Address } from '@solana/kit';
import { getUserRecordAddress } from '@heliuslabs/spr/addresses';
import { USER_REGISTRY_PROGRAM_ID } from '@heliuslabs/spr/interface';
import { initializePoseidon, ShieldedAddress } from '@heliuslabs/spr/keypair';
import { resolveRegisteredAddress } from '@heliuslabs/spr/wallet';
import { programConstants } from '../shared/src/ghost-engine/ring.js';
import { createReadRpc, type RpcRead } from '../shared/src/ghost-markets/observe.js';
import { account, GHOST_RELEASE, PreflightError, readEngineSnapshot } from './engine-preflight.js';

const hex = (b: Uint8Array) => Buffer.from(b).toString('hex');
const constantsFile = new URL('../../deployments/mainnet/constants.json', import.meta.url);

export function releaseOwner() {
  const bytes = readFileSync(constantsFile);
  if (createHash('sha256').update(bytes).digest('hex') !== '7afdf5c220d2adb265a4429b775425674c1859dd2e5ee6d19c518f7e61e11315') {
    throw new PreflightError('Release constants changed.');
  }
  const pin = JSON.parse(bytes.toString('utf8'));
  if (pin.program !== GHOST_RELEASE.program) throw new PreflightError('Unexpected release program.');
  return pin.platform as string;
}

export function publicWallet(value: string) {
  const owner = address(value);
  if (owner === GHOST_RELEASE.program || isOffCurveAddress(owner)) throw new PreflightError('Expected an Ed25519 platform wallet.');
  return owner;
}

/** Accept only the public line. Reject entire files, private material and ambiguous encodings. */
export function platformLine(text: string) {
  const digits = /^platform ([0-9a-f]{198})\r?\n?$/.exec(text)?.[1];
  if (!digits) throw new PreflightError('Expected one public platform line from GHOST values 1.');
  const result = ShieldedAddress.fromBytes(Uint8Array.from(Buffer.from(digits, 'hex')));
  if (result.signingPublicKey.signatureType() !== 'ed25519' || hex(result.toBytes()) !== digits) {
    throw new PreflightError('Invalid platform address.');
  }
  publicWallet(result.solanaAddress());
  return result;
}

export function ownerMatches(candidate: ShieldedAddress, expected: string) {
  return hex(programConstants(address(GHOST_RELEASE.program), candidate).platform) === expected;
}

/** The SDK verifies record version, owner, PDA bump and key layout. Never query a second bank. */
export async function compareRegistry(owner: Address, raw: unknown, expected: string, original?: ShieldedAddress) {
  const pda = await getUserRecordAddress(owner);
  const registered = await resolveRegisteredAddress({ owner, rpc: {
    async getAccount(key) {
      if (key !== pda) throw new PreflightError('Unexpected registry lookup.');
      if (raw === null) return undefined;
      const data = account(raw, USER_REGISTRY_PROGRAM_ID, false, 100);
      const lamports = (raw as { lamports?: number }).lamports;
      if (!lamports || !Number.isSafeInteger(lamports) || lamports < 0) throw new PreflightError('Invalid registry balance.');
      return { data: Uint8Array.from(data), owner: USER_REGISTRY_PROGRAM_ID, lamports: BigInt(lamports) };
    },
  } });
  const current = registered?.address;
  const ownerMatch = current ? ownerMatches(current, expected) : null;
  const originalOwnerMatch = original ? ownerMatches(original, expected) : null;
  // A viewing key can rotate independently of the committed owner hash.
  const fullAddressMatch = original && current ? hex(original.toBytes()) === hex(current.toBytes()) : null;
  return {
    registered: !!current, ownerMatch, originalOwnerMatch, fullAddressMatch,
    identityVerified: ownerMatch === true && originalOwnerMatch === true && fullAddressMatch === true,
    releaseAuthorized: false,
  };
}

export async function inspectPlatform(rpc: RpcRead, wallet: string, original?: ShieldedAddress) {
  const owner = publicWallet(wallet);
  if (original && original.solanaAddress() !== owner) throw new PreflightError('Public line belongs to a different wallet.');
  const expected = releaseOwner();
  const { report, related } = await readEngineSnapshot(rpc, [await getUserRecordAddress(owner)]);
  const identity = await compareRegistry(owner, related[0], expected, original);
  return { slot: report.slot, program: report.program, sha256: report.sha256,
    ring: report.state, blockers: report.blockers, ...identity };
}

async function main(args: string[]) {
  const [mode, wallet] = args;
  const offline = mode === '--offline' && (args.length === 1 || args.length === 2);
  if (!offline && !((mode === '--wallet' || mode === '--compare') && wallet && args.length === 2)) {
    throw new PreflightError('Use --wallet PUBLIC_ADDRESS, --offline [PUBLIC_ADDRESS] or --compare PUBLIC_ADDRESS.');
  }
  await initializePoseidon();
  const original = mode === '--wallet' ? undefined : platformLine(readFileSync(0, 'utf8'));
  if (offline && original) {
    const originalOwnerMatch = ownerMatches(original, releaseOwner());
    const walletMatch = wallet === undefined ? null : original.solanaAddress() === publicWallet(wallet);
    console.log(JSON.stringify({ walletMatch, originalOwnerMatch, registryChecked: false, releaseAuthorized: false }));
    if (!originalOwnerMatch || walletMatch === false) process.exitCode = 2;
    return;
  }
  const endpoint = process.env.GHOST_MAINNET_RPC || 'https://api.mainnet-beta.solana.com';
  if (new URL(endpoint).protocol !== 'https:') throw new PreflightError('Use a trusted HTTPS endpoint.');
  const result = await inspectPlatform(createReadRpc(endpoint), wallet!, original);
  console.log(JSON.stringify(result, null, 2));
  if (!result.identityVerified) process.exitCode = 2;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  main(process.argv.slice(2)).catch(error => {
    console.error(error instanceof PreflightError ? error.message : 'Could not verify the public input or finalized registry record.');
    process.exitCode = 1;
  });
}
