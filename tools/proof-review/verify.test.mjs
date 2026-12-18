import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { loadKey, sha256, verifyWire } from './wire.mjs';

// Public Xark arithmetic_square vector. Its separate upstream key never enters
// the GHOST CLI. See docs/PROOF_CHECKS.md for the source, license and scope.
const fixture = file => readFileSync(new URL('./arithmetic-square/' + file, import.meta.url));
const key = { vk: fixture('verifying_key.solana.bin'), fields: 1 };
const wire = fixture('instruction_data.bin');
const input = wire.subarray(256);

test('the public Xark 0.3.1 arithmetic_square proof verifies under its own key', () => {
  assert.equal(sha256(key.vk), '8a049d8dd22d50fa4695170a5e6376b4c7bd32dffc354e2ba2a57fef4e1cff0f');
  assert.equal(sha256(wire), 'cbf628559574c8d04a45978d29f5f86ee9f96fce107d518544a390229471e84d');
  assert.doesNotThrow(() => verifyWire(key, wire, input));
});

test('wrong public statement or valid points in the wrong order fail', () => {
  const wrong = Buffer.from(wire);
  wrong[256] ^= 1;
  assert.throws(() => verifyWire(key, wrong, input), /unexpected public inputs/);
  assert.throws(() => verifyWire(key, wrong, wrong.subarray(256)), /pairing mismatch/);
  const swapped = Buffer.concat([wire.subarray(192, 256), wire.subarray(64, 192), wire.subarray(0, 64), input]);
  assert.throws(() => verifyWire(key, swapped, input), /pairing mismatch/);
});

test('malformed, noncanonical and identity encodings fail', () => {
  for (const bad of [wire.subarray(0, 287), Buffer.concat([wire, Buffer.alloc(1)])]) {
    assert.throws(() => verifyWire(key, bad, input), /length/);
  }
  for (const at of [0, 64, 192, 256]) {
    const bad = Buffer.from(wire);
    bad[at + 31] |= 128;
    assert.throws(() => verifyWire(key, bad, bad.subarray(256)), /noncanonical/);
  }
  const bad = Buffer.from(wire);
  bad[1] ^= 1;
  assert.throws(() => verifyWire(key, bad, input));
  assert.throws(() => verifyWire(key, Buffer.from(wire).fill(0, 0, 64), input), /identity/);
  assert.throws(() => verifyWire({ ...key, vk: Buffer.from(key.vk).fill(255, 0, 32) }, wire, input), /noncanonical/);
});

test('unknown profile, relation and prototype properties cannot select a verification key', () => {
  for (const name of ['unknown', '__proto__', 'constructor', '../market']) {
    assert.throws(() => loadKey(name, 'refund'), /unknown/);
    assert.throws(() => loadKey('seeded', name), /unknown/);
  }
});

for (const profile of ['seeded', 'release']) {
  for (const [relation, count] of [['market', 33], ['refund', 6]]) {
    test(profile + ' ' + relation + ' key matches its pin and rejects a different circuit at full arity', () => {
      const actual = loadKey(profile, relation);
      assert.equal(actual.fields, count);
      const publicInputs = Buffer.alloc(count * 32);
      for (let i = 0; i < count; i++) publicInputs[32 * i] = i + 1;
      const foreign = Buffer.concat([wire.subarray(0, 256), publicInputs]);
      // Reaching this precise error requires every key point to pass decoding
      // and the full four-pair check to have returned false.
      assert.throws(() => verifyWire(actual, foreign, publicInputs), /pairing mismatch/);
    });
  }
}

test('CLI fails closed for missing arguments and unrelated proofs', () => {
  const cli = fileURLToPath(new URL('./verify.mjs', import.meta.url));
  const file = fileURLToPath(new URL('./arithmetic-square/instruction_data.bin', import.meta.url));
  for (const args of [[], ['release', 'refund', file, file]]) {
    const run = spawnSync(process.execPath, [cli, ...args], { encoding: 'utf8' });
    assert.equal(run.status, 1);
    assert.equal(run.stdout, '');
    assert.match(run.stderr, /Proof review failed/);
    assert.equal(run.stderr.includes('usage: verify.mjs'), args.length === 0);
  }
});
