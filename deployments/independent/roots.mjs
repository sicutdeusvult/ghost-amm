// Check both of tree 0's public deposit roots independently of the SBF programs.
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { addressBytes, hashBytes, poseidon } from '../../launchpad/node_modules/@heliuslabs/spr/dist/internal.js';
import { initializePoseidon } from '../../launchpad/node_modules/@heliuslabs/spr/dist/keypair/index.js';

assert.equal(process.argv.length, 3, 'Expected one isolated validator receipt');
const receipt = JSON.parse(readFileSync(process.argv[2], 'utf8'));
assert.equal(receipt.synthetic, true);
assert.equal(receipt.release, 'BLOCKED');
assert.equal(receipt.leaves, 2);

const fixture = readFileSync(new URL('../../tools/svm/fixtures/v11/orders.json', import.meta.url));
assert.equal(createHash('sha256').update(fixture).digest('hex'),
             '41d91927f085d2f406459b1305309397e724981407a297d67fbbb3bb82f22f7c');
const orders = JSON.parse(fixture);
const zero = Buffer.alloc(32);
await initializePoseidon();

function field(value) {
  const result = Buffer.alloc(32);
  result.writeBigUInt64BE(value, 24);
  return result;
}

function leaf(program, asset, packet, amountOffset, expectedAmount) {
  // The pinned single-entry ring packets encode owner hash, u64 amount and
  // ring data hash contiguously. The SPL vault bump has no role in the leaf.
  const data = Buffer.from(packet.data, 'base64');
  const amount = data.readBigUInt64LE(amountOffset);
  assert.equal(Number(amount), expectedAmount);
  const ownerUtxoHash = data.subarray(amountOffset - 32, amountOffset);
  const ringDataHash = data.subarray(amountOffset + 8, amountOffset + 40);
  const ringHash = poseidon([ringDataHash, hashBytes(addressBytes(program))]);
  // UTXO domain, tree ID, asset, amount, application data, ring and owner.
  return poseidon([field(3n), zero, hashBytes(asset), field(amount), zero, ringHash, ownerUtxoHash]);
}

function root(first, second) {
  let left = first;
  let right = second;
  let empty = zero;
  for (let height = 0; height < 32; height++) {
    left = poseidon([left, right]);
    empty = poseidon([empty, empty]);
    right = empty;
  }
  return Buffer.from(left).toString('hex');
}

// Check the interpretation against the historical first leaf before rebinding.
const reference = leaf(orders[0].programId, zero, orders[0], 70, 1_000_000_000);
assert.equal(root(reference, zero), '0cd2f475c05bc351cbabeb71993c52974e710c1f318da226966ace03dc17f3b9');
assert.notEqual(receipt.ghost, orders[0].programId);
const sol = leaf(receipt.ghost, zero, orders[0], 70, receipt.sol_lamports);
const spl = leaf(receipt.ghost, addressBytes(receipt.mint), orders[3], 71, receipt.spl_units);
assert.equal(receipt.sol_root, root(sol, zero), 'Wrong root after SOL deposit');
assert.equal(receipt.spl_root, root(sol, spl), 'Wrong root after SPL deposit');
console.log('SDK verified the independent tree roots after both deposits.');
