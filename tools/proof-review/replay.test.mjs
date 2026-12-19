import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, readFileSync, rmSync, symlinkSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';
import { compressedProof, inventory, verifyReceipt } from './replay.mjs';
import { loadKey, sha256 } from './wire.mjs';

function scratch(t) {
  const root = mkdtempSync(join(tmpdir(), 'private-sample-'));
  t.after(() => rmSync(root, { force: true, recursive: true }));
  return root;
}

function pair(root, name) {
  for (const ext of ['proof', 'export']) mkdirSync(join(root, name + '.' + ext));
}

test('re-encodes the public arithmetic control with A un-negated and G2 in c0,c1 order', () => {
  const wire = readFileSync(new URL('./arithmetic-square/instruction_data.bin', import.meta.url));
  assert.equal(sha256(compressedProof(wire)), 'd34c1ab99c06a2b2be5424d4eeda396de06b16484ba63e9a69d77e07040e3b35');
});

test('V70 launch needs two openings, six fills, one claim and one refund', t => {
  const root = scratch(t);
  for (const [op, count] of [['open', 2], ['fill', 6], ['claim', 1], ['refund', 1]]) {
    for (let i = 0; i < count; i++) pair(root, op + '-' + i);
  }
  assert.equal(inventory(root, 'launch').length, 10);
  assert.throws(() => inventory(root, 'service'), /operation_counts/);
  pair(root, 'refund-extra');
  assert.throws(() => inventory(root, 'launch'), /operation_counts/);
  mkdirSync(join(root, 'orphan.proof'));
  assert.throws(() => inventory(root, 'launch'), /unpaired_exports/);
});

test('seeded negative control requires exactly one opening', t => {
  const root = scratch(t);
  pair(root, 'open-synthetic');
  assert.deepEqual(inventory(root, 'keys-launch'), ['open-synthetic']);
  pair(root, 'fill-synthetic');
  assert.throws(() => inventory(root, 'keys-launch'), /operation_counts/);
});

test('cannot substitute a seeded export or follow links to a verifier', t => {
  const root = scratch(t);
  pair(root, 'open-test');
  const file = join(root, 'open-test.export', 'verifying_key.solana.bin');
  const check = () => verifyReceipt(root, 'open-test', 'release', 'market', new Set());
  writeFileSync(file, loadKey('seeded', 'market').vk);
  assert.throws(check, /exported_key_mismatch/);
  rmSync(file);
  symlinkSync(join(root, 'other'), file);
  writeFileSync(join(root, 'other'), loadKey('release', 'market').vk);
  assert.throws(check, /invalid_path/);
  assert.throws(() => verifyReceipt(root, '../outside', 'release', 'market', new Set()), /unknown_proof_name/);
});

test('bad input count and statement mismatches fail before pairing', t => {
  const root = scratch(t);
  pair(root, 'refund-test');
  const dir = join(root, 'refund-test.export');
  const inputs = join(root, 'refund-test.proof', 'public_inputs.bin');
  writeFileSync(join(dir, 'verifying_key.solana.bin'), loadKey('release', 'refund').vk);
  writeFileSync(join(dir, 'instruction_data.bin'), Buffer.alloc(448));
  const check = () => verifyReceipt(root, 'refund-test', 'release', 'refund', new Set());
  const statement = Buffer.alloc(200);
  writeFileSync(inputs, statement);
  assert.throws(check, /invalid_input_count/);
  statement.writeBigUInt64LE(6n);
  statement[8] = 1;
  writeFileSync(inputs, statement);
  assert.throws(check, /unexpected public inputs/);
});

test('CLI reports no private paths, fails closed and never executes archive files', t => {
  const root = scratch(t);
  mkdirSync(join(root, 'engine/sbf'), { recursive: true });
  const image = join(root, 'engine/sbf/ghost_atomic_cpi_gate.so');
  writeFileSync(image, Buffer.alloc(94840, 42));
  const script = fileURLToPath(new URL('./replay.mjs', import.meta.url));
  const result = spawnSync(process.execPath, [script, root, root], { encoding: 'utf8' });
  assert.equal(result.status, 1);
  assert.equal(result.stderr, '');
  assert.equal(result.stdout.includes(root), false);
  const report = JSON.parse(result.stdout);
  assert.equal(report.v70.reason, 'program_digest_mismatch');
  assert.equal(report.v68a.ok, false);
  assert.equal(report.ledger_checked, false);
  assert.equal(report.action_binding_checked, false);
  assert.equal(report.release, 'BLOCKED');
});
