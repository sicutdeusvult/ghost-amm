#!/usr/bin/env bash
# GHOST values: the two public values your program is built for, made from two key files of yours.
#
#   bash ghost-values.sh <launchpad repository> <program key file> <platform wallet key file> <values file>
#
# What it reads: two key files as `solana-keygen new` writes them. It sends nothing anywhere and copies neither.
#   <program key file>          the key of the address your program is to be deployed at. It is used once, to
#                               deploy. Until then, whoever holds it can take that address.
#   <platform wallet key file>  the key of the wallet the platform's share of every fee is paid to, as notes in
#                               your ring. Only this key spends them, and the address is compiled into the
#                               program: keep the file for as long as the program runs, and a copy elsewhere.
# What it writes: <values file>, four lines and a check line. Nothing in that file is secret:
#   program          the address of the first key
#   platform         the shielded address of the second key, as the pool's SDK derives it (198 hex digits)
#   platform-wallet  the address of the second key
# A key file is made with:   solana-keygen new --no-bip39-passphrase --silent -o <file>
# That writes the file and shows nothing of the key. The file is then the only copy there is: put a second copy
# somewhere safe, and show its contents to nobody.
#
# What it needs: node 22.13 or newer, and the packages of the launchpad's repository with the pool's SDK
# @heliuslabs/spr 0.9.0-alpha. Where the repository has them installed they are used where they are; where it
# has not, they are installed into a folder of this tool's own (npm ci), which is removed again. The repository
# is never written to.
set -euo pipefail
export LC_ALL=C
stop(){ printf 'GHOST values stopped: %s\n' "$*" >&2; exit 1; }
trap 'printf "GHOST values stopped: a step failed and did not say why (line %s: %s). Paste this line back.\n" "$LINENO" "${BASH_COMMAND:0:200}" >&2' ERR
T=
leave(){ trap '' INT TERM; if [[ -n "$T" && -d "$T" ]]; then find "$T" -maxdepth 0 -exec rm -rf {} + 2>/dev/null || true; fi; }
trap leave EXIT
trap 'printf "GHOST values stopped: it was told to end\n" >&2; exit 130' INT TERM
[[ $# == 4 ]] || { printf 'Arguments must be: <launchpad repository> <program key file> <platform wallet key file> <values file>\n' >&2; exit 2; }
[[ -d "$1" ]] || stop "the launchpad repository is not a folder that exists: $1"
MAKE='solana-keygen new --no-bip39-passphrase --silent -o'
[[ -f "$2" ]] || stop "the program key file is not there: $2. Make it with:  $MAKE \"$2\"  and put a copy of the file somewhere safe"
[[ -f "$3" ]] || stop "the platform wallet key file is not there: $3. Make it with:  $MAKE \"$3\"  and put a copy of the file somewhere safe"
[[ -n "$4" ]] || stop 'the values file has no name'
R=$(realpath "$1"); PROGRAM_KEY=$(realpath "$2"); PLATFORM_KEY=$(realpath "$3"); OUT=$(realpath -m "$4")
[[ ! -e "$OUT" ]] || stop "there is something at $OUT: this tool writes over nothing. Give it another name, or move that file away"
[[ -d "$(dirname "$OUT")" && -w "$(dirname "$OUT")" ]] || stop "the folder the values file is to be written in is not there, or cannot be written to: $(dirname "$OUT")"
if [[ "$PROGRAM_KEY" -ef "$PLATFORM_KEY" ]]; then stop 'the two key files are one file: the program and the platform wallet each need a key of their own'; fi
case "$OUT" in "$R"/*) stop 'the values file must not be inside the launchpad repository';; esac
for tool in node python3 tar find sha256sum mktemp realpath; do command -v "$tool" >/dev/null || stop "a tool this needs was not found: $tool"; done
NODE=$(node --version)
python3 -I -c "import sys;v=sys.argv[1].lstrip('v').split('.');sys.exit(0 if (int(v[0]),int(v[1]))>=(22,13) else 1)" "$NODE" || stop "node is $NODE; the launchpad needs 22.13 or newer"
[[ -s "$R/package.json" && -s "$R/package-lock.json" ]] || stop "the first argument is not the launchpad's repository: $R"
python3 -I -c "import json,sys;p=json.load(open(sys.argv[1]));sys.exit(0 if p.get('name')=='privacycash-fun' and p.get('dependencies',{}).get('@heliuslabs/spr')=='0.9.0-alpha' else 1)" "$R/package.json" || stop "the repository is not privacycash-fun with @heliuslabs/spr pinned to 0.9.0-alpha: this tool was written against that"
T=$(mktemp -d "${TMPDIR:-/tmp}/ghost-values.XXXXXX")
# The packages: the repository's own where it has them, and else an installation of this tool's own.
if [[ -d "$R/node_modules/@heliuslabs/spr" && -d "$R/node_modules/@solana/kit" ]]; then
  ln -s "$R/node_modules" "$T/node_modules"
else
  command -v npm >/dev/null || stop 'npm was not found, and the repository has no packages installed'
  printf 'GHOST values: the repository has no packages installed: running npm ci --ignore-scripts in a folder of this tool (this downloads what the lock file names from the npm registry)\n'
  mkdir "$T/repo"
  (cd "$R" && tar cf - --exclude=./node_modules --exclude=./.git --exclude=./build --exclude=./web/dist --exclude='./.env*' --exclude='./*.log' .) | (cd "$T/repo" && tar xf -) || stop 'the repository could not be copied'
  (cd "$T/repo" && npm ci --ignore-scripts --no-audit --no-fund) > "$T/npm-ci.txt" 2>&1 || { tail -n 20 "$T/npm-ci.txt" >&2; stop 'npm ci failed'; }
  ln -s "$T/repo/node_modules" "$T/node_modules"
fi
SPR=$(python3 -I -c "import json,sys;print(json.load(open(sys.argv[1]))['version'])" "$T/node_modules/@heliuslabs/spr/package.json") || stop 'the installed packages have no @heliuslabs/spr'
[[ "$SPR" == 0.9.0-alpha ]] || stop "the installed @heliuslabs/spr is $SPR, not 0.9.0-alpha"
# The one step that reads the two key files. It opens no connection, and prints three public lines.
cat > "$T/values.mjs" <<'GHOST_VALUES_JS'
import { readFileSync } from 'node:fs';
import { createKeyPairSignerFromBytes, getAddressEncoder, signBytes } from '@solana/kit';
import { ShieldedAddress, ShieldedKeypair, SigningKey, bytes32, ed25519DerivationMessage, initializePoseidon } from '@heliuslabs/spr/keypair';
import { LocalShieldedKeys } from '@heliuslabs/spr/transaction';

const hex = (bytes) => Buffer.from(bytes).toString('hex');
/** A key file as `solana-keygen new` writes it: 64 numbers, the seed of the key and then its public key. */
function keyFile(path, what) {
  let numbers;
  try {
    numbers = JSON.parse(readFileSync(path, 'utf8'));
  } catch {
    throw new Error(`${what} is not a key file as solana-keygen writes one: it could not be read as a list of numbers`);
  }
  if (!Array.isArray(numbers) || numbers.length !== 64 || numbers.some((n) => !Number.isInteger(n) || n < 0 || n > 255)) {
    throw new Error(`${what} is not a key file as solana-keygen writes one: it is not a list of 64 numbers from 0 to 255`);
  }
  return Uint8Array.from(numbers);
}
/** The signer of a key file, made from all 64 bytes: a file whose public half is not the public key of its seed is refused. */
async function signerOf(path, what) {
  const bytes = keyFile(path, what);
  try {
    return { bytes, signer: await createKeyPairSignerFromBytes(bytes) };
  } catch {
    throw new Error(`${what} is not a key: its second half is not the public key of its first half`);
  }
}
async function main() {
  const [programFile, platformFile] = process.argv.slice(2);
  await initializePoseidon();
  const program = (await signerOf(programFile, 'the program key file')).signer;
  const { bytes: platformBytes, signer: wallet } = await signerOf(platformFile, 'the platform wallet key file');
  if (program.address === wallet.address) throw new Error('the two key files hold one key: the program and the platform wallet each need a key of their own');
  // The shielded address of the wallet, made in the two ways the launchpad makes one: from the key itself, and
  // from the wallet's signature over the pool's derivation message, which is all a wallet extension hands a page.
  const own = ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(platformBytes.slice(0, 32))).shieldedAddress();
  const signature = new Uint8Array(await signBytes(wallet.keyPair.privateKey, ed25519DerivationMessage(bytes32(new Uint8Array(getAddressEncoder().encode(wallet.address))))));
  const derived = LocalShieldedKeys.fromDerivationSeed({ solanaPublicKey: wallet.address, derivationSeed: signature }).address();
  const bytes = own.toBytes();
  if (bytes.length !== 99 || hex(derived.toBytes()) !== hex(bytes)) throw new Error('the two ways of making the shielded address of the platform wallet do not give one address');
  const back = ShieldedAddress.fromBytes(bytes);
  if (hex(back.toBytes()) !== hex(bytes) || back.solanaAddress() !== wallet.address) throw new Error('the shielded address of the platform wallet does not read back as the address of that wallet');
  process.stdout.write(`program ${program.address}\nplatform ${hex(bytes)}\nplatform-wallet ${wallet.address}\n`);
}
main().catch((error) => {
  process.stderr.write(`GHOST values: ${error instanceof Error ? error.message : String(error)}\n`);
  process.exitCode = 1;
});
GHOST_VALUES_JS
(cd "$T" && node values.mjs "$PROGRAM_KEY" "$PLATFORM_KEY" </dev/null) > "$T/values.txt" 2> "$T/values.said.txt" || { grep -F 'GHOST values: ' "$T/values.said.txt" >&2 || tail -n 6 "$T/values.said.txt" >&2 || true; stop 'the two values could not be made: the line above says why'; }
# What was printed is looked at once more before it is written down, and a check line is put under it: the
# SHA-256 of the four lines above it. It finds a values file that was cut short or mistyped; it proves nothing.
python3 -I - "$T/values.txt" "$T/out.txt" <<'GHOST_VALUES_PY' || stop 'what was made is not two values as this tool writes them'
import hashlib, re, sys
lines = open(sys.argv[1], encoding='ascii').read().split('\n')
B58 = r'[1-9A-HJ-NP-Za-km-z]{32,44}'
assert len(lines) == 4 and lines[3] == '', lines
assert re.fullmatch('program ' + B58, lines[0]) and re.fullmatch('platform [0-9a-f]{198}', lines[1]) and re.fullmatch('platform-wallet ' + B58, lines[2]), lines
body = 'GHOST values 1\n' + '\n'.join(lines[:3]) + '\n'
open(sys.argv[2], 'w', encoding='ascii').write(body + 'check ' + hashlib.sha256(body.encode('ascii')).hexdigest() + '\n')
GHOST_VALUES_PY
cp "$T/out.txt" "$OUT" || stop "the values file could not be written: $OUT"
printf 'GHOST values: written to %s\n' "$OUT"
sed -n 2,4p "$OUT" | sed 's/^/  /'
printf 'Nothing in that file is secret. The two key files are: keep each, and a copy of each somewhere else.\n'
printf 'Give the values file to the gate. The program it builds is for these two values and for no others.\n'
