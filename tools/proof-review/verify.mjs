import { loadKey, readExact, sha256, verifyWire } from './wire.mjs';

function main(args) {
  if (args.length !== 4) {
    throw new Error('usage: verify.mjs <seeded|release> <market|refund> <instruction_data.bin> <expected-public.le>');
  }
  const [profile, relation, proofPath, publicPath] = args;
  const key = loadKey(profile, relation);
  const proof = readExact(proofPath, 256 + key.fields * 32);
  const expected = readExact(publicPath, key.fields * 32);
  verifyWire(key, proof, expected);
  console.log(JSON.stringify({
    profile, relation, setup: profile === 'seeded' ? 'seeded-test-only' : 'single-party',
    publicFields: key.fields, verificationKeySha256: sha256(key.vk),
    proofWireSha256: sha256(proof), expectedInputsSha256: sha256(expected),
    proofVerified: true, ledgerChecked: false, setupAudited: false,
  }));
}

try { main(process.argv.slice(2)); }
catch (error) {
  // Don't print raw proof, point or statement bytes from decoder exceptions.
  console.error('Proof review failed. Check profile, relation, file lengths, expected inputs and pairing.');
  if (error instanceof Error && error.message.startsWith('usage:')) console.error(error.message);
  process.exitCode = 1;
}
