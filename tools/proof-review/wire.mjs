/**
 * Offline GHOST proof review. Uses public Xark files only. No signing,
 * ledger access or acceptance of caller-supplied verifying keys in the CLI.
 */
import { createHash } from 'node:crypto';
import { closeSync, fstatSync, openSync, readSync } from 'node:fs';
import { createRequire } from 'node:module';

// Use exactly the BN254 implementation installed by the launchpad lockfile.
const require = createRequire(new URL('../../launchpad/package.json', import.meta.url));
const { bn254 } = require('@noble/curves/bn254.js');
const { Fp, Fr, Fp12 } = bn254.fields;

const arity = { market: 33, refund: 6 };
const profiles = {
  seeded: {
    root: '../../engine/verifier/',
    market: '7b44099f722dcd4e147cd5210f962026d2bf5be4f687ea1afb063ac87eb3c9e4',
    refund: '2f37aa1eef33d154d5756d5931f490750c9ca587230ba9fb7e66dbc708d247a0',
  },
  release: {
    root: '../../deployments/mainnet/verifier/',
    market: 'e2df50c988e3ee892c72a4e235866a59999fcb4d2e917725a4b1c9670a82413f',
    refund: '7f9be863e2d4749cf7650779c44ecb40d556a280ed9ee3727a95204a70d61130',
  },
};

function requireTrue(ok, message) {
  if (!ok) throw new Error(message);
}

export const sha256 = bytes => createHash('sha256').update(bytes).digest('hex');

export function readExact(file, length) {
  const fd = openSync(file, 'r');
  try {
    const stat = fstatSync(fd);
    requireTrue(stat.isFile() && stat.size === length, 'wrong file type or length');
    const buf = Buffer.alloc(length);
    let at = 0;
    while (at < length) {
      const n = readSync(fd, buf, at, length - at);
      requireTrue(n > 0, 'short read');
      at += n;
    }
    requireTrue(readSync(fd, Buffer.alloc(1)) === 0, 'trailing data');
    return buf;
  } finally { closeSync(fd); }
}

export function loadKey(profile, relation) {
  requireTrue(Object.hasOwn(profiles, profile) && Object.hasOwn(arity, relation), 'unknown key set or relation');
  const spec = profiles[profile];
  const fields = arity[relation];
  const vk = readExact(new URL(spec.root + relation + '.verifying_key.solana.bin', import.meta.url), 448 + 64 * (fields + 1));
  requireTrue(sha256(vk) === spec[relation], 'unexpected verification key digest');
  return { vk, fields };
}

// Xark 0.3.1 uses little-endian 32-byte limbs, G2 components in c0, c1 order,
// and an already-negated proof A. Do not silently reduce out-of-range values.
function limb(buf, at, order = Fp.ORDER) {
  const n = BigInt('0x' + Buffer.from(buf.subarray(at, at + 32)).reverse().toString('hex'));
  requireTrue(n < order, 'noncanonical field encoding');
  return n;
}
function checked(point) {
  requireTrue(!point.is0(), 'identity point');
  point.assertValidity();
  return point;
}
function g1(buf, at) {
  return checked(bn254.G1.Point.fromAffine({ x: limb(buf, at), y: limb(buf, at + 32) }));
}
function g2(buf, at) {
  const fp2 = n => ({ c0: limb(buf, n), c1: limb(buf, n + 32) });
  return checked(bn254.G2.Point.fromAffine({ x: fp2(at), y: fp2(at + 64) }));
}

/** Used for the upstream control vector and for the pinned keys above.
 * Input equality is necessary even when the proof checks cryptographically.
 * An operator must derive expected from the intended transaction independently.
 */
export function verifyWire({ vk, fields }, wire, expected) {
  requireTrue(Buffer.isBuffer(wire) && Buffer.isBuffer(expected) && Buffer.isBuffer(vk), 'expected byte buffers');
  requireTrue(Number.isInteger(fields) && fields >= 1 && fields <= 33, 'wrong number of fields');
  requireTrue(vk.length === 448 + (fields + 1) * 64, 'wrong key length');
  requireTrue(wire.length === 256 + fields * 32 && expected.length === fields * 32, 'wrong proof or statement length');
  requireTrue(wire.subarray(256).equals(expected), 'unexpected public inputs');

  const alpha = g1(vk, 0), beta = g2(vk, 64), gamma = g2(vk, 192), delta = g2(vk, 320);
  let input = g1(vk, 448);
  for (let i = 0; i < fields; i++) {
    const scalar = limb(expected, 32 * i, Fr.ORDER);
    const basis = g1(vk, 512 + 64 * i);
    if (scalar !== 0n) input = input.add(basis.multiplyUnsafe(scalar)); // public inputs only
  }
  const pairs = [
    { g1: g1(wire, 0), g2: g2(wire, 64) },
    { g1: alpha, g2: beta },
    { g1: checked(input), g2: gamma },
    { g1: g1(wire, 192), g2: delta },
  ];
  requireTrue(Fp12.eql(bn254.pairingBatch(pairs), Fp12.ONE), 'pairing mismatch');
}
