/**
 * Isolated operator CLI. Use the reviewed launchpad lockfile on a disconnected
 * host. Standard input must be an owner-only regular Solana keypair file.
 * No RPC, transaction, network fetch, data file output or dependency installation.
 */
import { createHash } from 'node:crypto';
import { fstatSync, readFileSync, readSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import { initializePoseidon, ShieldedKeypair, SigningKey } from '@heliuslabs/spr/keypair';

function requireValid(value) {
  if (!value) throw new Error('Verification stopped.');
}

function pinnedOwner() {
  const file = readFileSync(new URL('../../deployments/mainnet/constants.json', import.meta.url));
  requireValid(createHash('sha256').update(file).digest('hex') ===
    '7afdf5c220d2adb265a4429b775425674c1859dd2e5ee6d19c518f7e61e11315');
  return JSON.parse(file.toString('utf8')).platform;
}

// Return only a public address that matches both independent commitments.
// A test can pass a synthetic owner. The CLI always reads the release pin.
export function checkBytes(bytes, wallet, expectedOwner) {
  let signing, identity;
  try {
    requireValid(bytes instanceof Uint8Array && bytes.length === 64);
    signing = SigningKey.fromEd25519Bytes(bytes.subarray(0, 32));
    requireValid(signing.publicKey().ed25519().every((byte, i) => byte === bytes[32 + i]));
    identity = ShieldedKeypair.fromKeypair(signing);
    const recipient = identity.shieldedAddress();
    requireValid(recipient.solanaAddress() === wallet);
    if (Buffer.from(recipient.ownerHash()).reverse().toString('hex') !== expectedOwner) return null;
    const publicBytes = recipient.toBytes();
    requireValid(publicBytes.length === 99);
    return 'platform ' + Buffer.from(publicBytes).toString('hex');
  } finally {
    identity?.destroy();
    signing?.destroy();
    bytes.fill(0);
  }
}

async function main(args) {
  const [wallet, mode] = args;
  requireValid((args.length === 1 || (args.length === 2 && mode === '--public-line')) &&
    /^[1-9A-HJ-NP-Za-km-z]{32,44}$/.test(wallet));
  const stat = fstatSync(0);
  requireValid(stat.isFile() && stat.uid === process.geteuid() &&
    (stat.mode & 0o077) === 0 && stat.size > 0 && stat.size <= 1024);
  const pin = pinnedOwner();
  await initializePoseidon();
  const raw = Buffer.alloc(stat.size + 1);
  let numbers, verified;
  try {
    requireValid(readSync(0, raw, 0, raw.length, 0) === stat.size);
    numbers = JSON.parse(raw.toString('utf8', 0, stat.size));
    requireValid(Array.isArray(numbers) && numbers.length === 64 &&
      numbers.every(n => Number.isInteger(n) && n >= 0 && n <= 255));
    verified = checkBytes(Uint8Array.from(numbers), wallet, pin);
  } finally {
    raw.fill(0);
    if (Array.isArray(numbers)) numbers.fill(0);
  }
  if (!verified) {
    console.error('Platform owner differs from the release. No address exported.');
    process.exitCode = 2;
    return;
  }
  console.log(mode ? verified : 'Platform wallet and shielded owner match. Release remains blocked.');
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  main(process.argv.slice(2)).catch(() => {
    // Never echo parser exceptions, arguments, signatures, key bytes or paths.
    console.error('Verification stopped. Check the public wallet, local input permissions and release files.');
    process.exitCode = 1;
  });
}
