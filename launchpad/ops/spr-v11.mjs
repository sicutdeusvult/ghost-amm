// Offline reconstruction of the Apache-2.0 Helius TypeScript SDK dated 22 Dec.
// 0.10.0-alpha on npm predates the SPP v1.1 release. Check every dist file
// against the locked npm input or the clean f328bb4 build before loading the SDK.
// This only changes files inside this checkout's installed @heliuslabs/spr.
import { createHash } from 'node:crypto';
import { lstatSync, readFileSync, readdirSync, renameSync, writeFileSync } from 'node:fs';
import { dirname, join, relative, sep } from 'node:path';
import { fileURLToPath } from 'node:url';
import assert from 'node:assert/strict';

const sha = bytes => createHash('sha256').update(bytes).digest('hex');
const spec = readFileSync(new URL('./spr-v11.json', import.meta.url));
assert.equal(sha(spec), 'be04304af4d61162f8b6f037d2a1e338aa3b744bb7e2c530261e8bd303eee8ee');
const meta = JSON.parse(spec);
let folder = dirname(dirname(fileURLToPath(import.meta.url)));
for (const component of ['node_modules', '@heliuslabs', 'spr', 'dist']) {
  folder = join(folder, component);
  assert(lstatSync(folder).isDirectory(), 'Expected a local, regular SDK installation');
}
const pkg = JSON.parse(readFileSync(join(folder, '..', 'package.json')));
assert.equal(pkg.name, meta.package);
assert.equal(pkg.version, meta.version);

function inventory(dir) {
  const files = [];
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    const file = join(dir, entry.name);
    if (entry.isDirectory()) files.push(...inventory(file));
    else {
      assert(entry.isFile(), 'Unexpected SDK entry');
      files.push(relative(folder, file).split(sep).join('/'));
    }
  }
  return files.sort();
}

const files = inventory(folder);
function identity(updates) {
  return sha(files.map(name => {
    const content = updates.get(name) ?? readFileSync(join(folder, name));
    return sha(content) + '  ' + name + '\n';
  }).join(''));
}
const changes = new Map();
const installed = identity(changes);
if (installed !== meta.target) {
  assert.equal(installed, meta.installed, 'Unknown or incomplete SDK. Reinstall with npm ci.');
  for (const [name, record] of Object.entries(meta.files)) {
    assert(files.includes(name));
    const original = readFileSync(join(folder, name));
    assert.equal(sha(original), record.old);
    const lines = original.toString('utf8').split(/(?<=\n)/);
    for (const [index, count, text] of record.edits.toReversed()) {
      lines.splice(index, count, text);
    }
    const result = lines.join('');
    assert.equal(sha(result), record.new, name);
    changes.set(name, result);
  }
  // Compute the result for all 263 files before replacing the first file.
  assert.equal(identity(changes), meta.target);
  for (const [name, text] of changes) {
    const target = join(folder, name);
    const temporary = target + '.spp-v11-' + process.pid;
    writeFileSync(temporary, text, { flag: 'wx', mode: 0o644 });
    renameSync(temporary, target);
  }
  changes.clear();
  assert.equal(identity(changes), meta.target);
}
console.log('SPR 0.10.0-alpha + Helius f328bb4 verified (' + files.length + ' files).');
