/** Offline replay of public Xark files in private, read-only operator archives. */
import { lstatSync, realpathSync, readdirSync } from 'node:fs';
import { isAbsolute, join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { loadKey, readExact, sha256, verifyWire } from './wire.mjs';

const program = 'a4f1387c6364806454d7d2c6eb2044e10693f0e4c4beafa50c830481f162beee';
const operations = ['open', 'fill', 'claim', 'refund'];
// Counts from V70 proofs_of, in operations order. Browser tests run as a pair.
const groups = {
  launch: [2, 6, 1, 1], service: [1, 2, 1, 0], curve: [1, 4, 1, 0],
  'keys-launch': [1, 0, 0, 0], page: [1, 1, 0, 0], only: [1, 1, 0, 0],
};
class Invalid extends Error {}
function check(ok, label) { if (!ok) throw new Invalid(label); }

function plain(path, directory = false) {
  const stat = lstatSync(path);
  check(isAbsolute(path) && realpathSync(path) === path &&
    (directory ? stat.isDirectory() : stat.isFile()), 'invalid_path');
  return path;
}

// Solana exports negate A. Xark stores the original A, B and C in Arkworks
// compressed form. Only encode points already checked by verifyWire.
export function compressedProof(wire) {
  const q = 21888242871839275222246405745257275088696311157297823662689037894645226208583n;
  function point(at, size, negate = false) {
    const x = Buffer.from(wire.subarray(at, at + size));
    // For G2 the sign compares c1 before c0.
    for (let end = at + 2 * size; end > at + size; end -= 32) {
      const y = BigInt('0x' + Buffer.from(wire.subarray(end - 32, end)).reverse().toString('hex'));
      if (y === 0n) continue;
      if ((y > q / 2n) !== negate) x[size - 1] |= 128;
      break;
    }
    return x;
  }
  return Buffer.concat([point(0, 32, true), point(64, 64), point(192, 32)]);
}

function mustReject(key, wire, inputs) {
  try {
    verifyWire(key, wire, inputs);
  } catch (err) {
    // A parse error or a broken verifier is not a successful negative control.
    if (err.message === 'pairing mismatch') return;
    throw err;
  }
  throw new Invalid('negative_control_accepted');
}

export function verifyReceipt(work, name, profile, relation, seen) {
  check(/^[a-zA-Z0-9_-]+$/.test(name), 'unknown_proof_name');
  const src = plain(join(work, name + '.proof'), true);
  const out = plain(join(work, name + '.export'), true);
  const key = loadKey(profile, relation);
  const other = loadKey(profile === 'release' ? 'seeded' : 'release', relation);
  const read = (dir, filename, size) => readExact(plain(join(dir, filename)), size);
  check(key.vk.equals(read(out, 'verifying_key.solana.bin', key.vk.length)), 'exported_key_mismatch');
  const wire = read(out, 'instruction_data.bin', 256 + key.fields * 32);
  const statement = read(src, 'public_inputs.bin', 8 + key.fields * 32);
  check(statement.readBigUInt64LE() === BigInt(key.fields), 'invalid_input_count');
  const inputs = statement.subarray(8);
  const digest = sha256(wire);
  check(!seen.has(digest), 'duplicate_proof');
  verifyWire(key, wire, inputs);
  check(compressedProof(wire).equals(read(src, 'proof.bin', 128)), 'native_proof_mismatch');
  mustReject(other, wire, inputs);
  // Change a canonical public field in BOTH representations so the pairing,
  // rather than the byte comparison, must detect the change.
  const changed = Buffer.from(wire);
  changed.fill(0, 256, 288);
  if (inputs.subarray(0, 32).equals(Buffer.alloc(32))) changed[256] = 1;
  mustReject(key, changed, changed.subarray(256));
  seen.add(digest);
}

export function inventory(work, group) {
  const entries = readdirSync(plain(work, true));
  const names = entries.filter(n => n.endsWith('.proof')).map(n => n.slice(0, -6)).sort();
  const exports = entries.filter(n => n.endsWith('.export')).map(n => n.slice(0, -7)).sort();
  check(names.length > 0 && names.length <= 31 && names.length === exports.length &&
    names.every((n, i) => n === exports[i] && /^[a-zA-Z0-9_-]+$/.test(n)), 'unpaired_exports');
  if (group === 'v68a') return names;
  const counts = operations.map(op => names.filter(n => n.startsWith(op + '-')).length);
  check(counts.every((n, i) => n === groups[group][i]) &&
    counts.reduce((x, y) => x + y, 0) === names.length, 'unexpected_operation_counts');
  return names;
}

function replay(root, seeded) {
  let group = 'root';
  const seen = new Set();
  const counts = { market: 0, refund: 0, seeded_opening_control: 0 };
  try {
    const top = readdirSync(plain(root, true));
    let jobs;
    if (seeded) {
      jobs = ['clients', 'service-a', 'service-b'];
    } else {
      const binary = readExact(plain(join(root, 'engine/sbf/ghost_atomic_cpi_gate.so')), 94840);
      check(sha256(binary) === program, 'program_digest_mismatch');
      check(top.includes('page') === top.includes('only'), 'incomplete_browser_pair');
      jobs = Object.keys(groups).filter(n => !['page', 'only'].includes(n) || top.includes(n));
    }
    for (group of jobs) {
      const work = seeded ? join(root, 'work', group) : join(root, group, 'work');
      const control = group === 'keys-launch';
      for (const name of inventory(work, seeded ? 'v68a' : group)) {
        const refund = seeded
          ? lstatSync(plain(join(work, name + '.proof', 'public_inputs.bin'))).size === 200
          : name.startsWith('refund-');
        const relation = refund ? 'refund' : 'market';
        verifyReceipt(work, name, seeded || control ? 'seeded' : 'release', relation, seen);
        counts[control ? 'seeded_opening_control' : relation]++;
      }
    }
    if (seeded) check(counts.market === 23 && counts.refund === 8, 'unexpected_seeded_totals');
    return { ok: true, ...counts, wrong_key_rejected: seen.size, changed_input_rejected: seen.size };
  } catch (err) {
    return { ok: false, group, verified_before_stop: seen.size,
      reason: err instanceof Invalid ? err.message : 'unreadable_or_invalid_receipt' };
  }
}

if (process.argv[1] === '-' || (process.argv[1] && pathToFileURL(process.argv[1]).href === import.meta.url)) {
  const args = process.argv.slice(2);
  if (args.length < 1 || args.length > 2) {
    console.error('Usage: node replay.mjs V70_DIRECTORY [V68A_LEDGER_DIRECTORY]');
    process.exitCode = 2;
  } else {
    const report = { v70: replay(args[0], false), ledger_checked: false, action_binding_checked: false,
      fresh_proofs_generated: false, release: 'BLOCKED' };
    if (args[1]) report.v68a = replay(args[1], true);
    console.log(JSON.stringify(report, null, 2));
    if (!report.v70.ok || (args.length === 2 && !report.v68a?.ok)) process.exitCode = 1;
  }
}
