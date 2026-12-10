#!/usr/bin/env bash
# GHOST KEYS: the setup of the two key pairs of the GHOST engine, made by several people one after another.
#
# What this is. The engine checks two kinds of proof: one for every change of a market, one for the refund of
# an order. Each kind has a pair of keys: one to make proofs with, and one inside the program to check them
# with. Keys are made in a setup, from random numbers. Whoever knows the random numbers of a setup can make
# proofs of things that are not true, and the program would take them. So the setup is made in parts, by
# several people: each adds random numbers of their own, which their machine draws and never writes down. The
# keys can then be forged only if every one of them kept their numbers and all of them put them together.
# One honest person is enough.
#
# The mathematics is not in this script. It is in the circuit tool, xark 0.3.1, and its `ceremony` commands;
# this script calls them for both keys, keeps the two chains of parts in one folder, and checks what it can
# check without them. Nothing in a keys folder is secret, at any time: it is made to be handed on and published.
#
#   bash ghost-keys.sh phase1 <phase-1 file>
#       says whether the file is one of the public phase-1 files this script knows, by its BLAKE2b digest
#   bash ghost-keys.sh begin <keys folder> <phase-1 file> <market relation> <refund relation>
#       begins a setup in a folder that is not there yet. A relation is the folder of a circuit, built
#   bash ghost-keys.sh add <keys folder> <your name>
#       adds your part to both keys, and prints two lines for you to publish. Then hand the folder on
#   bash ghost-keys.sh list <keys folder>
#       the parts of both keys, in order: the name each was given, and the digest of its record
#   bash ghost-keys.sh check <keys folder> <phase-1 file>
#       checks every part of both chains, and that the keys in the folder are the ones the chains lead to
#   bash ghost-keys.sh grew <older copy of the keys folder> <keys folder>
#       checks that nothing was taken out or changed: every part of the older copy is in the folder as it was
#   bash ghost-keys.sh finish <keys folder> <phase-1 file> <new folder>
#       checks both chains and writes the finished keys into a new folder. The keys folder stays as it is
#
# The circuit tool is the file the variable XARK names, else `xark` on your PATH. Install it yourself:
#   cargo install xark-cli --version 0.3.1 --locked
# Do not take the tool from whoever sent you the folder: a changed tool could keep your numbers.
# What a name in a chain is worth: nothing in the chain proves who added a part. A name is what was typed.
# That is why `add` prints the digest of your record: publish it where people know it is you, and look for it
# again, with `list`, in the folder the finished keys are made from. A part can be taken out again only by
# also taking out every part after it; whoever published a digest finds out.
set -euo pipefail
export LC_ALL=C
stop(){ printf 'ghost-keys stopped: %s\n' "$*" >&2; exit 1; }
trap 'printf "ghost-keys stopped: a step failed and did not say why (line %s: %s). Paste this line back.\n" "$LINENO" "${BASH_COMMAND:0:200}" >&2' ERR
command -v python3 >/dev/null || stop 'python3 was not found'
py(){ python3 -I -B "$@"; }
# Both circuits are built under this name, each in its own folder.
BUILD=ghost-amm-note-binding
# The parts of a circuit's build that the circuit tool reads to know the circuit. No key is among them.
CIRCUIT_FILES='circuit.xbc digest schema.json sources.json deps build-key'
TMP=
leave(){ if [[ -n "$TMP" && -d "$TMP" ]]; then rm -rf -- "$TMP"; fi; }
trap leave EXIT

XARK_BIN=
tool(){
  XARK_BIN=${XARK:-}
  if [[ -z "$XARK_BIN" ]]; then XARK_BIN=$(command -v xark || true); fi
  if [[ -z "$XARK_BIN" || ! -x "$XARK_BIN" ]]; then stop 'the circuit tool xark was not found. Install it with:  cargo install xark-cli --version 0.3.1 --locked   or name the file with XARK=<path> in front of this command'; fi
  "$XARK_BIN" --version 2>/dev/null | grep -Eq '^xark 0\.3\.1([[:space:]]|$)' || stop "this setup is made with xark 0.3.1, and $XARK_BIN is not that version"
}

# The digest of a phase-1 file, and which public file it is. The public files are the ones the snarkjs project
# lists, made by the Perpetual Powers of Tau ceremony: this script knows the two a circuit of this size can use.
phase1_of(){ py - "$1" <<'GHOST_KEYS_PHASE1'
import hashlib, os, sys
PUBLIC = {
    '982372c867d229c236091f767e703253249a9b432c1710b4f326306bfa2428a17b06240359606cfe4d580b10a5a1f63fbed499527069c18ae17060472969ae6e': ('powersOfTau28_hez_final_15.ptau', 15),
    '6a6277a2f74e1073601b4f9fed6e1e55226917efb0f0db8a07d98ab01df1ccf43eb0e8c3159432acd4960e2f29fe84a4198501fa54c8dad9e43297453efec125': ('powersOfTau28_hez_final_16.ptau', 16),
}
path = sys.argv[1]
h = hashlib.blake2b(digest_size=64)
with open(path, 'rb') as f:
    for block in iter(lambda: f.read(1 << 20), b''): h.update(block)
digest = h.hexdigest()
name, power = PUBLIC.get(digest, ('', 0))
print(f"blake2b {digest}\nbytes {os.path.getsize(path)}\npublic {'yes' if name else 'no'}\nfile {name or '-'}\npower {power}")
GHOST_KEYS_PHASE1
}

# Whether a folder is a keys folder this script began, and what its two chains hold. Prints one line a part:
# the key, the number, the digest of the record, the name. Stops if a chain is not in one piece.
chains(){ py - "$1" <<'GHOST_KEYS_CHAINS'
import hashlib, json, os, re, sys
keys = sys.argv[1]
def no(why):
    print(f'ghost-keys: {why}', file=sys.stderr); sys.exit(1)
HEX = re.compile(r'^[0-9a-f]+$')
for key in ('market', 'refund'):
    d = os.path.join(keys, key)
    for name in ('baseline_delta_g1.bin', 'circuit_meta.json', 'contribution_count', 'proving_key.bin', 'verifying_key.bin'):
        if not os.path.isfile(os.path.join(d, name)): no(f'{keys} is not a keys folder: the {key} key has no {name}')
    if not os.path.isfile(os.path.join(keys, 'circuits', key, 'circuit.xbc')): no(f'{keys} is not a keys folder: the circuit of the {key} key is not in it')
    raw = open(os.path.join(d, 'contribution_count'), encoding='ascii').read().strip()
    if not raw.isdigit(): no(f'the {key} key: its count of parts is not a number')
    count = int(raw)
    records = sorted(f for f in os.listdir(d) if f.startswith('contribution_') and f.endswith('.json'))
    if records != [f'contribution_{i:04d}.json' for i in range(1, count + 1)]: no(f'the {key} key: its count says {count} part(s), and the records in the folder are {len(records)}: {", ".join(records) or "none"}')
    last = open(os.path.join(d, 'baseline_delta_g1.bin'), 'rb').read().hex()
    if len(last) != 64: no(f'the {key} key: where its chain begins is not 32 bytes')
    for i, record in enumerate(records, 1):
        blob = open(os.path.join(d, record), 'rb').read()
        try:
            c = json.loads(blob)
        except ValueError:
            no(f'the {key} key: the record of part {i} is not readable')
        want = {'delta_g2_contribution': 128, 'proof_commitment': 128, 'proof_response': 64, 'prev_delta_g1': 64, 'new_delta_g1': 64}
        if not isinstance(c, dict) or set(c) != set(want) | {'contributor_label'}: no(f'the {key} key: the record of part {i} does not hold what a record holds')
        for field, length in want.items():
            if not isinstance(c[field], str) or len(c[field]) != length or not HEX.match(c[field]): no(f'the {key} key: {field} in the record of part {i} is not {length // 2} bytes in hex')
        if c['prev_delta_g1'] != last: no(f'the {key} key: part {i} does not begin where the part before it ended')
        if c['new_delta_g1'] == last: no(f'the {key} key: part {i} changed nothing')
        last = c['new_delta_g1']
        label = c['contributor_label']
        if not isinstance(label, str) or not label or '\t' in label or '\n' in label: no(f'the {key} key: the name of part {i} is not a name')
        print(f'{key}\t{i:04d}\t{hashlib.sha256(blob).hexdigest()}\t{label}')
    # The key to make proofs with holds the point the chain ends at: it is the key of this chain's last part.
    if count and bytes.fromhex(last) not in open(os.path.join(d, 'proving_key.bin'), 'rb').read(): no(f'the {key} key: the key in the folder is not the key of the last part of its chain')
GHOST_KEYS_CHAINS
}

# The phase-1 file a setup was begun from is the one given now: the same digest.
same_phase1(){
  local keys=$1 ptau=$2 now was
  [[ -f "$ptau" ]] || stop "the phase-1 file is not there: $ptau"
  [[ -s "$keys/phase1.txt" ]] || stop "$keys does not say which phase-1 file it was begun from"
  now=$(phase1_of "$ptau" | head -n 1) || stop 'the phase-1 file could not be read'
  was=$(head -n 1 "$keys/phase1.txt")
  [[ "$now" == "$was" ]] || stop "this is not the phase-1 file the setup was begun from: its digest is another. The setup says: $was"
}

show_list(){
  local keys=$1 key number digest name
  while IFS=$'\t' read -r key number digest name; do
    printf 'the %s key, part %s: %s (record sha256 %s)\n' "$key" "$number" "$name" "$digest"
  done < <(chains "$keys")
}

case "${1:-}" in
  phase1)
    [[ $# == 2 ]] || stop 'usage: ghost-keys.sh phase1 <phase-1 file>'
    [[ -f "$2" ]] || stop "the phase-1 file is not there: $2"
    SAID=$(phase1_of "$2") || stop 'the phase-1 file could not be read'
    printf '%s\n' "$SAID"
    if [[ "$SAID" == *$'\npublic yes\n'* ]]; then exit 0; fi
    printf 'This is not one of the public phase-1 files this script knows. Keys made from it are for a rehearsal only.\n' >&2
    exit 3;;
  begin)
    [[ $# == 5 ]] || stop 'usage: ghost-keys.sh begin <keys folder> <phase-1 file> <market relation> <refund relation>'
    KEYS=$2; PTAU=$3; MARKET=$4; REFUND=$5
    [[ ! -e "$KEYS" ]] || stop "there is something at $KEYS already. A setup is begun in a folder that is not there yet, and none is ever written over"
    [[ -f "$PTAU" ]] || stop "the phase-1 file is not there: $PTAU"
    for f in $CIRCUIT_FILES; do
      [[ -s "$MARKET/target/xark/$BUILD/$f" ]] || stop "the market relation is not built: $MARKET/target/xark/$BUILD/$f is not there"
      [[ -s "$REFUND/target/xark/$BUILD/$f" ]] || stop "the refund relation is not built: $REFUND/target/xark/$BUILD/$f is not there"
    done
    tool
    SAID=$(phase1_of "$PTAU") || stop 'the phase-1 file could not be read'
    mkdir -p "$KEYS/circuits/market" "$KEYS/circuits/refund"
    for f in $CIRCUIT_FILES; do cp "$MARKET/target/xark/$BUILD/$f" "$KEYS/circuits/market/$f"; cp "$REFUND/target/xark/$BUILD/$f" "$KEYS/circuits/refund/$f"; done
    printf '%s\n' "$SAID" > "$KEYS/phase1.txt"
    for key in market refund; do
      printf 'ghost-keys: beginning the %s key from the phase-1 file (minutes for the market key)\n' "$key"
      "$XARK_BIN" ceremony init --ptau-file "$PTAU" --out "$KEYS/$key" "$KEYS/circuits/$key" > "$KEYS/begin-$key.txt" 2>&1 </dev/null || { tail -n 5 "$KEYS/begin-$key.txt" >&2; stop "the circuit tool did not begin the $key key: its last lines are above. A phase-1 file that is too small for the circuit is one reason"; }
    done
    cp "$0" "$KEYS/ghost-keys.sh"
    chains "$KEYS" > /dev/null || stop 'the folder that was begun is not in one piece'
    if [[ "$SAID" == *$'\npublic yes\n'* ]]; then
      printf 'ghost-keys: a setup is begun in %s, from a public phase-1 file. It has no part yet: add yours.\n' "$KEYS"
    else
      printf 'ghost-keys: a setup is begun in %s, from a phase-1 file that is NOT one of the public ones: a rehearsal. It has no part yet.\n' "$KEYS"
    fi;;
  add)
    [[ $# == 3 ]] || stop 'usage: ghost-keys.sh add <keys folder> <your name>'
    KEYS=$2; WHO=$3
    NAME_OK='^[A-Za-z0-9._@-]([A-Za-z0-9 ._@-]{0,62}[A-Za-z0-9._@-])?$'
    [[ "$WHO" =~ $NAME_OK ]] || stop 'a name is 1 to 64 letters, digits, spaces and . _ @ -, and does not begin or end with a space'
    [[ -d "$KEYS" ]] || stop "the keys folder is not there: $KEYS"
    chains "$KEYS" > /dev/null || stop "the keys folder is not in one piece: nothing was added. The line above says what is wrong"
    tool
    TMP=$(mktemp -d)
    # The refund key first: it is the small one. If the second step fails, the first is said, and can stay.
    for key in refund market; do
      read -r BEFORE < "$KEYS/$key/contribution_count"
      if [[ "$key" == market ]]; then SO_FAR='A part WAS added to the refund key: run the same command again, and the refund key will have two parts of yours, which is fine'; else SO_FAR='Nothing was added'; fi
      "$XARK_BIN" ceremony contribute --ceremony-dir "$KEYS/$key" --label "$WHO" > "$TMP/add-$key.txt" 2>&1 </dev/null || { tail -n 5 "$TMP/add-$key.txt" >&2; stop "the circuit tool did not add a part to the $key key: its last lines are above. $SO_FAR"; }
      read -r AFTER < "$KEYS/$key/contribution_count"
      [[ "$AFTER" == $((BEFORE + 1)) ]] || stop "the circuit tool said it added a part to the $key key, and the count of parts did not go up by one"
    done
    chains "$KEYS" > "$TMP/chains.tsv" || stop 'after your part the keys folder is not in one piece'
    printf 'ghost-keys: your part is in both keys. Publish these two lines where people know it is you:\n'
    for key in market refund; do
      LINE=$(grep -E "^$key"$'\t' "$TMP/chains.tsv" | tail -n 1)
      IFS=$'\t' read -r K NUMBER DIGEST LABEL <<< "$LINE"
      [[ "$LABEL" == "$WHO" ]] || stop "the last part of the $key key does not carry your name"
      printf '  GHOST keys, the %s key, part %s, by %s: record sha256 %s\n' "$K" "$NUMBER" "$LABEL" "$DIGEST"
    done
    printf 'ghost-keys: now hand the whole folder on, or back. Your random numbers were never written down: there is nothing to delete.\n';;
  list)
    [[ $# == 2 ]] || stop 'usage: ghost-keys.sh list <keys folder>'
    [[ -d "$2" ]] || stop "the keys folder is not there: $2"
    chains "$2" > /dev/null || stop 'the keys folder is not in one piece: the line above says what is wrong'
    if [[ -s "$2/phase1.txt" ]]; then printf 'begun from the phase-1 file with %s (%s)\n' "$(head -n 1 "$2/phase1.txt")" "$(sed -n 3p "$2/phase1.txt")"; fi
    show_list "$2";;
  check)
    [[ $# == 3 ]] || stop 'usage: ghost-keys.sh check <keys folder> <phase-1 file>'
    KEYS=$2; PTAU=$3
    [[ -d "$KEYS" ]] || stop "the keys folder is not there: $KEYS"
    chains "$KEYS" > /dev/null || stop 'the keys folder is not in one piece: the line above says what is wrong'
    same_phase1 "$KEYS" "$PTAU"
    tool
    TMP=$(mktemp -d)
    for key in refund market; do
      "$XARK_BIN" ceremony verify --ceremony-dir "$KEYS/$key" --ptau-file "$PTAU" "$KEYS/circuits/$key" > "$TMP/check-$key.txt" 2>&1 </dev/null || { tail -n 3 "$TMP/check-$key.txt" >&2; stop "the circuit tool does not verify the chain of the $key key: what it said is above"; }
    done
    show_list "$KEYS"
    printf 'ghost-keys: the circuit tool verified both chains: the keys in the folder are the keys the phase-1 file and the circuits begin with, changed by these parts and by nothing else.\n';;
  grew)
    [[ $# == 3 ]] || stop 'usage: ghost-keys.sh grew <older copy of the keys folder> <keys folder>'
    OLD=$2; KEYS=$3
    [[ -d "$OLD" && -d "$KEYS" ]] || stop 'both folders must be there'
    TMP=$(mktemp -d)
    chains "$OLD" > "$TMP/old.tsv" || stop 'the older copy is not in one piece: the line above says what is wrong'
    chains "$KEYS" > "$TMP/new.tsv" || stop 'the keys folder is not in one piece: the line above says what is wrong'
    for key in market refund; do
      for f in baseline_delta_g1.bin circuit_meta.json; do cmp -s "$OLD/$key/$f" "$KEYS/$key/$f" || stop "the $key key does not begin where the older copy begins ($f is another): it is another setup"; done
      cmp -s "$OLD/circuits/$key/circuit.xbc" "$KEYS/circuits/$key/circuit.xbc" || stop "the circuit of the $key key is not the circuit of the older copy"
      grep -E "^$key"$'\t' "$TMP/old.tsv" > "$TMP/old-$key.tsv" || true
      grep -E "^$key"$'\t' "$TMP/new.tsv" | head -n "$(wc -l < "$TMP/old-$key.tsv")" > "$TMP/head-$key.tsv" || true
      cmp -s "$TMP/old-$key.tsv" "$TMP/head-$key.tsv" || stop "the $key key: a part of the older copy is not in the folder as it was. Something was taken out or changed"
      printf 'the %s key: the %s part(s) of the older copy are in the folder as they were; it has %s now\n' "$key" "$(wc -l < "$TMP/old-$key.tsv")" "$(grep -cE "^$key"$'\t' "$TMP/new.tsv" || true)"
    done
    cmp -s "$OLD/phase1.txt" "$KEYS/phase1.txt" || stop 'the folder says it was begun from another phase-1 file than the older copy';;
  finish)
    [[ $# == 4 ]] || stop 'usage: ghost-keys.sh finish <keys folder> <phase-1 file> <new folder>'
    KEYS=$2; PTAU=$3; OUT=$4
    [[ -d "$KEYS" ]] || stop "the keys folder is not there: $KEYS"
    [[ ! -e "$OUT" ]] || stop "there is something at $OUT already: the finished keys are written into a folder that is not there yet"
    TMP=$(mktemp -d)
    chains "$KEYS" > "$TMP/chains.tsv" || stop 'the keys folder is not in one piece: the line above says what is wrong'
    for key in market refund; do
      grep -qE "^$key"$'\t' "$TMP/chains.tsv" || stop "the $key key has no part yet. Keys nobody added a part to can be forged by anybody: they are not finished"
    done
    same_phase1 "$KEYS" "$PTAU"
    tool
    mkdir -p "$OUT"
    cp -R "$KEYS/market" "$KEYS/refund" "$KEYS/circuits" "$OUT/"; cp "$KEYS/phase1.txt" "$OUT/phase1.txt"
    for key in refund market; do
      "$XARK_BIN" ceremony finalize --ceremony-dir "$OUT/$key" --ptau-file "$PTAU" "$OUT/circuits/$key" > "$OUT/finish-$key.txt" 2>&1 </dev/null || { tail -n 3 "$OUT/finish-$key.txt" >&2; stop "the circuit tool did not finish the $key key: what it said is above. The folder $OUT holds no finished keys: remove it"; }
      [[ -s "$OUT/$key/metadata.json" ]] || stop "the circuit tool left no record of the finished $key key"
    done
    chains "$OUT" > "$OUT/parts.tsv" || stop 'the finished keys are not in one piece'
    cmp -s "$TMP/chains.tsv" "$OUT/parts.tsv" || stop 'the finished keys do not hold the parts the keys folder holds'
    show_list "$OUT"
    printf 'ghost-keys: the finished keys are in %s (market/ and refund/: proving_key.bin, verifying_key.bin, metadata.json). The keys folder is as it was.\n' "$OUT";;
  *)
    sed -n '2,37p' "$0" | sed 's/^# \{0,1\}//'
    exit 2;;
esac
