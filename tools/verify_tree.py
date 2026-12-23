#!/usr/bin/env python3
"""Hold the sources in this repository against the gates that tested them.

A gate is one shell file that writes every source it tests, or takes it from the gate before it, and pins each by
its SHA-256. This program reads those pins out of the two newest gates and holds the files of this repository
against them:

  engine/     against gates/engine/ghost-atomic-cpi-v68a-ledger-by-names.sh
  launchpad/  against gates/launchpad/ghost-launchpad-v70-a-launchpads-shape.sh, for the files of the GHOST engine
              that gate adds to the launchpad or writes anew (its patch). For superseded files,
              check the originals inside V70 and the active files separately against docs/review.sha256.

It prints one line a file and ends with status 0 only if every file that a gate pins is the file the gate pins.
Files no gate pins by a digest are listed as such, with what does stand behind them. It needs Python 3.8 or later
and nothing else. It reads; it writes nothing.

Usage: python3 tools/verify_tree.py [--quiet]"""
import hashlib, re, sys
from pathlib import Path
root = Path(__file__).resolve().parent.parent; quiet = '--quiet' in sys.argv
sha = lambda b: hashlib.sha256(b).hexdigest()
wrong = []; held = 0; other = []
def say(line):
    if not quiet: print(line)
def heredoc(text, tag):
    m = re.search(r"<<'" + re.escape(tag) + r"'[^\n]*\n(.*?)\n" + re.escape(tag) + r"\n", text, re.S)
    return None if m is None else m.group(1) + '\n'

# ---- the engine ----
engine_gate = root / 'gates/engine/ghost-atomic-cpi-v68a-ledger-by-names.sh'; text = engine_gate.read_text()
say(f'the engine gate: {engine_gate.relative_to(root)} sha256 {sha(engine_gate.read_bytes())}')
pins = {name: digest for digest, name in re.findall(r"'([0-9a-f]{64})  ([^']+)'", text)}
ENGINE = ['program/Cargo.toml', 'program/Cargo.lock', 'program/src/lib.rs', 'verifier/Cargo.toml', 'verifier/src/lib.rs', 'circuit/Cargo.toml', 'circuit/Cargo.lock', 'circuit/src/lib.rs',
          'refund/Cargo.toml', 'refund/Cargo.lock', 'refund/src/lib.rs', 'host/Cargo.toml', 'host/Cargo.lock', 'host/src/core.rs', 'host/src/node.rs', 'host/src/door.rs', 'host/src/service.rs',
          'host/src/bin/ghost-service.rs', 'host/tests/signed_service.rs', 'host/tests/node_names.rs', 'bridge.py', 'check.py']
NOTES = ['MARKET-DOOR.md', 'MARKET-PROGRAM.md', 'MARKET-SERVICE.md', 'SIGNED-SERVICE.md', 'ONE-TRANSACTION.md', 'NODE-LEDGER.md', 'FRONT-DOOR.md', 'SUITE.md', 'POOL-NUMBERS.md', 'REFUNDS.md',
         'TOKENS-STAY-IN.md', 'LEDGER-BY-NAMES.md']
for name, at in [(n, root / 'engine' / n) for n in ENGINE] + [(n, root / 'docs/notes/engine' / n) for n in NOTES]:
    if name not in pins: wrong.append(f'{name}: the engine gate pins no such file'); continue
    if not at.is_file(): wrong.append(f'{at.relative_to(root)}: not in this repository'); continue
    if sha(at.read_bytes()) == pins[name]: held += 1; say(f'  same      {at.relative_to(root)}')
    else: wrong.append(f'{at.relative_to(root)}: not the file the engine gate pins ({pins[name][:16]}...)')
# What the gate writes itself it also holds whole, between two lines: the same bytes must stand here.
for tag, name in (('V68A_NODE_RUST', 'host/src/node.rs'), ('V68A_SERVICE_RUST', 'host/src/service.rs'), ('V68A_HOST_RUST', 'host/tests/signed_service.rs'), ('V68A_NODE_TEST_RUST', 'host/tests/node_names.rs'),
                  ('V68A_BRIDGE_PY', 'bridge.py'), ('V68A_CHECK_PY', 'check.py')):
    body = heredoc(text, tag)
    if body is None or body.encode() != (root / 'engine' / name).read_bytes(): wrong.append(f'engine/{name}: not the text the engine gate holds between its lines {tag}')
# The toolchain file of the two relations: every engine gate names its digest in its baseline.
for name in ('circuit/rust-toolchain.toml', 'refund/rust-toolchain.toml'):
    at = root / 'engine' / name
    if sha(at.read_bytes()) in text: held += 1; say(f'  same      {at.relative_to(root)}  (its digest stands in the gate\'s baseline)')
    else: wrong.append(f'engine/{name}: its digest does not stand in the engine gate')
# The two verifying keys of the seeded test setup: no gate names their digests. The gate makes that setup again
# on the machine it runs on and compares what it gets with the keys of the candidate before it, byte for byte.
for name in ('verifier/market.verifying_key.solana.bin', 'verifier/refund.verifying_key.solana.bin'):
    at = root / 'engine' / name; other.append(f'engine/{name}: {sha(at.read_bytes())}  (a key of the seeded TEST setup; the gate makes it again and compares)')

# ---- the launchpad: the files the newest launchpad gate adds or writes anew ----
pad_gate = root / 'gates/launchpad/ghost-launchpad-v70-a-launchpads-shape.sh'
raw_gate = pad_gate.read_bytes()
text = raw_gate.decode('utf-8')
say(f'the launchpad gate: {pad_gate.relative_to(root)} sha256 {sha(raw_gate)}')
if sha(raw_gate) != '47ef3c9fc03ab748bca2f8684c373f9c46153280ea0c600c55a51546ede82bc8':
    wrong.append('V70 archive changed')

# The gate itself stores each original, including the final newline. Never
# fall back to those bytes when a current client file is missing or changed.
originals = {
    'docs/GHOST_ENGINE.md': 'V70_FILE_11',
    'shared/src/ghost-engine/notes.ts': 'V70_FILE_30',
    'tests/ghost-engine-notes.test.ts': 'V70_FILE_31',
    'shared/src/ghost-engine/spend.ts': 'V70_FILE_32',
    'tests/ghost-engine-spend.test.ts': 'V70_FILE_34',
    'web/rings.html': 'V70_ANEW_00',
    'web/token.html': 'V70_ANEW_04',
    'web/src/pages/token.ts': 'V70_ANEW_05',
    'shared/src/ghost-engine/instructions.ts': 'V70_FILE_03',
    'web/src/pages/ghost-engine.ts': 'V70_FILE_10',
    'tests/ghost-engine-instructions.test.ts': 'V70_FILE_18',
    'tests/ghost-engine-service.test.ts': 'V70_FILE_20',
    'shared/src/ghost-engine/flows.ts': 'V70_FILE_23',
    'tests/ghost-engine-flows.test.ts': 'V70_FILE_28',
    'tests/ghost-engine-launch.test.ts': 'V70_FILE_29',
    'tests/ghost-engine-before.test.ts': 'V70_FILE_38',
    'tests/ghost-engine-curve.test.ts': 'V70_FILE_39',
}
manifest = (root / 'docs/review.sha256').read_text(encoding='utf-8').splitlines()
listed = set()
current = 0
for tag in ('V70_PINS', 'V70_ANEW_PINS'):
    body = heredoc(text, tag)
    if body is None: wrong.append(f'the launchpad gate holds no list {tag}'); continue
    for line in body.splitlines():
        m = re.fullmatch(r'([0-9a-f]{64})  (\S+)', line)
        if not m: wrong.append(f'{tag}: a line that is no pin: {line[:60]}'); continue
        digest, name = m.groups()
        if name in listed: wrong.append(f'{name}: duplicate V70 pin')
        listed.add(name)
        path = 'launchpad/' + name
        at = root / path
        if at.is_symlink() or not at.is_file():
            wrong.append(f'{path}: expected a regular file')
            continue
        actual = sha(at.read_bytes())
        if name in originals:
            original = heredoc(text, originals[name])
            if original is None or sha(original.encode('utf-8')) != digest:
                wrong.append(f'{path}: V70 embedded original differs from its pin')
            else:
                held += 1
                say(f'  archived  {path} ({originals[name]})')
            rows = [row for row in manifest if row.endswith('  ' + path)]
            if rows != [actual + '  ' + path] or actual == digest:
                wrong.append(f'{path}: expected a separately pinned replacement in docs/review.sha256')
            else:
                current += 1
                say(f'  current   {path} (review manifest)')
        elif actual == digest: held += 1; say(f'  same      {path}')
        else: wrong.append(f'{path}: not the file the launchpad gate pins')
if len(listed) != 90 or not originals.keys() <= listed:
    wrong.append('incomplete V70 pin inventory')
print(f'V70: {len(listed)} historical pins including {len(originals)} embedded originals. '
      f'{current} current replacements matched the review manifest.')

for line in other: print('not pinned by a digest:', line)
for line in wrong: print('WRONG:', line)
print(f'{held} files are the files the two gates pin; {len(other)} files are not pinned by a digest; {len(wrong)} wrong')
sys.exit(1 if wrong else 0)
