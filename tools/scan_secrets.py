#!/usr/bin/env python3
"""Look through a tree for anything that could be a key or a secret, and print every place found.

It looks for: private keys in PEM form; Solana key files (a JSON list of 64 numbers); words of a recovery
phrase in a row; addresses of nodes with a key in them; tokens that begin as a web token does; values given to
names such as KEY, SECRET, TOKEN, PASSWORD; identifiers of the form providers use for an API key; long base58
strings that are not marked as a transaction's name; and files whose names say they hold a key.

Usage: scan_secrets.py <folder> [--allow <file>] [--full] [--words <file>]
The words a recovery phrase is made of are read from bip39-english.txt beside this file, or from --words.
The allow file lists, one a line, what a person looked at and found to be no secret: `<path>:<text>` for one
text in one file, `*:<text>` for a text wherever it stands. Lines that begin with # say why.
--full prints what was found whole, as an allow file has to name it; without it a long text is shortened.
Exit status 0: nothing found that is not allowed. 1: something found."""
import os, re, sys
from pathlib import Path
root = Path(sys.argv[1]); args = sys.argv[2:]; full = '--full' in args
beside = Path(__file__).resolve().parent / 'bip39-english.txt'       # the 2048 words a recovery phrase is made of
words = set(Path(args[args.index('--words') + 1]).read_text().split()) if '--words' in args else (set(beside.read_text().split()) if beside.is_file() else set())
allow_file = Path(args[args.index('--allow') + 1]).resolve() if '--allow' in args else None
allow = {l.rstrip('\n') for l in allow_file.read_text().splitlines() if l.strip() and not l.startswith('#')} if allow_file else set()
SKIP_DIRS = {'node_modules', '.git', 'target', 'dist', 'build'}
BINARY = {'.png', '.jpg', '.jpeg', '.gif', '.webp', '.ico', '.woff', '.woff2', '.ttf', '.otf', '.pdf', '.zip', '.gz', '.so', '.bin', '.wasm', '.mp4', '.webm'}
NAMES = re.compile(r'(^\.env($|\.(?!example$))|keypair.*\.json$|^id\.json$|\.pem$|\.key$|^master\.txt$|wallet.*\.json$|\.p12$|\.pfx$)', re.I)
PEM = re.compile(r'-----BEGIN [A-Z ]*PRIVATE KEY-----')
KEYFILE = re.compile(r'\[\s*(?:\d{1,3}\s*,\s*){63}\d{1,3}\s*\]')
JWT = re.compile(r'\beyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}')
NODE = re.compile(r'https?://[^\s"\'<>`]*[?&](?:api[-_]?key|apikey|key|token|access_token)=([^\s"\'<>`&]+)', re.I)
UUID = re.compile(r'\b[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b', re.I)
ASSIGN = re.compile(r'\b([A-Z][A-Z0-9_]*(?:KEY|SECRET|TOKEN|PASSWORD|PASSPHRASE|MNEMONIC|JWT|SEED)[A-Z0-9_]*)\s*[=:]\s*["\']?([^\s"\'#,;)}\]]{12,})')
B58 = re.compile(r'(?<![1-9A-HJ-NP-Za-km-z])[1-9A-HJ-NP-Za-km-z]{86,90}(?![1-9A-HJ-NP-Za-km-z])')
PLACEHOLDER = re.compile(r'^(\$|<|\{|process\.env|your|xxx|\.\.\.|example|changeme|not-to-be-said|test|dummy|fake|sample|placeholder|none|null|undefined|true|false)', re.I)
# Twelve words in a row, nine of them different: a phrase is drawn at random, and a row of `true false true` is none.
def phrase(run): return len(run) >= 12 and len(set(run)) >= 9
found = []
def report(path, line_no, kind, text):
    rel = str(path.relative_to(root)); shown = text if full or len(text) <= 60 else text[:28] + '...' + text[-12:]
    if f'{rel}:{text}' in allow or f'*:{text}' in allow: return
    found.append((rel, line_no, kind, shown))
for folder, dirs, files in os.walk(root):
    dirs[:] = sorted(d for d in dirs if d not in SKIP_DIRS)
    for name in sorted(files):
        path = Path(folder) / name
        if allow_file and path.resolve() == allow_file: continue      # the list itself names what it allows
        if path.resolve() == beside: continue                         # the word list is 2048 of those words
        if NAMES.search(name): report(path, 0, 'a file whose name says it holds a key', name)
        if path.suffix.lower() in BINARY or path.is_symlink(): continue
        try: text = path.read_text(encoding='utf-8')
        except (UnicodeDecodeError, OSError): report(path, 0, 'a file that is no text and no known kind of picture', name); continue
        for n, line in enumerate(text.split('\n'), 1):
            if PEM.search(line): report(path, n, 'a private key in PEM form', PEM.search(line).group(0))
            for m in JWT.finditer(line): report(path, n, 'a web token', m.group(0))
            for m in NODE.finditer(line):
                if not PLACEHOLDER.match(m.group(1)): report(path, n, 'an address with a key in it', m.group(0))
            for m in UUID.finditer(line): report(path, n, 'an identifier of the form of an API key', m.group(0))
            for m in ASSIGN.finditer(line):
                if not PLACEHOLDER.match(m.group(2)) and not m.group(2).startswith(('process.', 'env.', 'env[', 'os.', 'import.', 'String(', 'readFileSync', 'await ', 'new ', 'read', 'parse', 'load', 'get', 'derive', 'opts.', 'options.', 'config.', 'args.', 'argv', 'this.')): report(path, n, f'a value given to {m.group(1)}', m.group(2))
            for m in B58.finditer(line):
                # A digest written in hex is no key: the whole run of letters and digits around what was found is looked at.
                lo, hi = m.start(), m.end()
                while lo > 0 and line[lo - 1].isalnum(): lo -= 1
                while hi < len(line) and line[hi].isalnum(): hi += 1
                if re.fullmatch(r'[0-9a-fA-F]+', line[lo:hi]): continue
                near = line[max(0, m.start() - 80):m.start()].lower()
                if not re.search(r'sig|tx|transaction|name|deploy|registration|285tyun', near): report(path, n, 'a long base58 string not marked as the name of a transaction', m.group(0))
            if words:
                run = []
                for w in re.findall(r'[a-z]+|[^a-z]+', line):
                    if w in words: run.append(w)
                    elif w.strip(' \t,') == '': continue
                    else:
                        if phrase(run): report(path, n, 'twelve or more words of a recovery phrase in a row', ' '.join(run))
                        run = []
                if phrase(run): report(path, n, 'twelve or more words of a recovery phrase in a row', ' '.join(run))
        for m in KEYFILE.finditer(text): report(path, text.count('\n', 0, m.start()) + 1, 'a list of 64 numbers, as a Solana key file holds', m.group(0))
for rel, n, kind, shown in found: print(f'{rel}:{n}: {kind}: {shown}')
print(f'scanned {root}: {len(found)} place(s) to look at')
sys.exit(1 if found else 0)
