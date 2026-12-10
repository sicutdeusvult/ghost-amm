#!/usr/bin/env python3
"""Hold the sources in this repository against the gates that tested them.

A gate is one shell file that writes every source it tests, or takes it from the gate before it, and pins each by
its SHA-256. This program reads those pins out of the two newest gates and holds the files of this repository
against them:

  engine/     against gates/engine/ghost-atomic-cpi-v68a-ledger-by-names.sh
  launchpad/  against gates/launchpad/ghost-launchpad-v70-a-launchpads-shape.sh, for the files of the GHOST engine
              that gate adds to the launchpad or writes anew (its patch)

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
pad_gate = root / 'gates/launchpad/ghost-launchpad-v70-a-launchpads-shape.sh'; text = pad_gate.read_text()
say(f'the launchpad gate: {pad_gate.relative_to(root)} sha256 {sha(pad_gate.read_bytes())}')
listed = 0
for tag in ('V70_PINS', 'V70_ANEW_PINS'):
    body = heredoc(text, tag)
    if body is None: wrong.append(f'the launchpad gate holds no list {tag}'); continue
    for line in body.splitlines():
        m = re.fullmatch(r'([0-9a-f]{64})  (\S+)', line)
        if not m: wrong.append(f'{tag}: a line that is no pin: {line[:60]}'); continue
        at = root / 'launchpad' / m.group(2); listed += 1
        if not at.is_file(): wrong.append(f'launchpad/{m.group(2)}: not in this repository')
        elif sha(at.read_bytes()) == m.group(1): held += 1; say(f'  same      launchpad/{m.group(2)}')
        else: wrong.append(f'launchpad/{m.group(2)}: not the file the launchpad gate pins')
say(f'the launchpad gate pins {listed} files of the launchpad; the rest of launchpad/ is the launchpad repository itself, at the commit the gate was written against, with four of its files changed in a few lines each (the gate writes those lines out), its four program files left out and one document changed in three lines (launchpad/deployments/PROGRAM-FILES-LEFT-OUT.md)')

for line in other: print('not pinned by a digest:', line)
for line in wrong: print('WRONG:', line)
print(f'{held} files are the files the two gates pin; {len(other)} files are not pinned by a digest; {len(wrong)} wrong')
sys.exit(1 if wrong else 0)
