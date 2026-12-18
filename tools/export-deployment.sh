#!/usr/bin/env bash
# For the operator. Copies the PUBLIC inputs of the program that stands on mainnet into deployments/mainnet/ of
# this repository, from the folder the launchpad's gate left on your machine (launchpad-v70.XXXXXX, or the folder
# of a later launchpad gate).
#
# What it copies, and nothing else:
#   program/src/lib.rs, program/Cargo.toml, program/Cargo.lock    the source of the program as it was built
#   verifier/src/lib.rs, verifier/Cargo.toml                      the verifier
#   verifier/market.verifying_key.solana.bin, refund...           the two verifying keys of your setup
#   constants.json                                                the two values the program was built for
#   keys-list.txt                                                 the parts of your keys: names and digests
#   spr-hasher.diff                                               the one changed file of the pool's SDK
#   program.sha256                                                the digest of the program file
# All of it is public already: it is in the program file anybody can read off the ledger.
#
# What it never copies: a proving key, a part of a setup, a wallet, a key file, the program file itself, a
# ledger, a proof. It reads the gate's folder and writes only into deployments/mainnet/.
#
# It refuses to copy anything unless the program file in the gate's folder has the digest that
# deployments/mainnet/README.md records for mainnet. So what it copies is the source of what stands there.
#
# Usage:  bash tools/export-deployment.sh <the folder the launchpad gate left> <this repository>
set -euo pipefail
export LC_ALL=C
stop(){ echo "export stopped: $1" >&2; exit 1; }
[[ $# == 2 ]] || { echo 'Usage: bash tools/export-deployment.sh <the folder the launchpad gate left> <this repository>' >&2; exit 2; }
C=$(realpath -e "$1") || stop 'the first argument is not a folder that exists'
R=$(realpath -e "$2") || stop 'the second argument is not a folder that exists'
[[ -s "$R/deployments/mainnet/README.md" && -s "$R/tools/scan_secrets.py" ]] || stop 'the second argument is not this repository'
[[ "$(basename "$C")" == launchpad-v[0-9]*.* && -s "$C/engine/sbf/ghost_atomic_cpi_gate.so" && -s "$C/evidence/constants.json" ]] || stop 'the first argument is not the folder of a launchpad gate that built a program (launchpad-vNN.XXXXXX)'
WANT=$(grep -oE '`[0-9a-f]{64}`' "$R/deployments/mainnet/README.md" | head -n 1 | tr -d '`')
[[ ${#WANT} == 64 ]] || stop 'deployments/mainnet/README.md does not record the digest of the program'
HAVE=$(sha256sum "$C/engine/sbf/ghost_atomic_cpi_gate.so" | cut -c1-64)
[[ "$HAVE" == "$WANT" ]] || stop "the program file in that folder is not the one recorded for mainnet (it is $HAVE). Nothing was copied."
grep -Fq '"program":"DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp"' "$C/evidence/constants.json" || stop 'the values in that folder are not those of the program on mainnet. Nothing was copied.'
D="$R/deployments/mainnet"
[[ ! -e "$D/program/Cargo.toml" ]] || stop 'this checkout already contains a mainnet build. Export into a clean checkout of engine-v68a-launchpad-v70 instead.'
# name in the gate's folder -> name here -> the most bytes it may have
while read -r from to most; do
  [[ -f "$C/$from" && ! -L "$C/$from" ]] || stop "the gate's folder holds no file $from. Nothing more was copied."
  size=$(stat -c %s "$C/$from"); (( size > 0 && size <= most )) || stop "$from has $size bytes: not what this tool expects. Nothing more was copied."
  mkdir -p "$(dirname "$D/$to")"; cp "$C/$from" "$D/$to"; chmod 644 "$D/$to"
done <<'LIST'
engine/program/src/lib.rs program/src/lib.rs 100000
engine/program/Cargo.toml program/Cargo.toml 4000
engine/program/Cargo.lock program/Cargo.lock 400000
engine/verifier/src/lib.rs verifier/src/lib.rs 10000
engine/verifier/Cargo.toml verifier/Cargo.toml 4000
engine/verifier/market.verifying_key.solana.bin verifier/market.verifying_key.solana.bin 2624
engine/verifier/refund.verifying_key.solana.bin verifier/refund.verifying_key.solana.bin 896
evidence/constants.json constants.json 2000
evidence/keys-list.txt keys-list.txt 20000
evidence/spr-hasher.diff spr-hasher.diff 20000
LIST
printf '%s  ghost_atomic_cpi_gate.so\n' "$HAVE" > "$D/program.sha256"
# The line of the build that names a folder of this machine is taken out of what is published: nothing else is.
if grep -q "$(dirname "$C")" "$D"/constants.json "$D"/keys-list.txt "$D"/spr-hasher.diff "$D"/program/Cargo.toml 2>/dev/null; then stop 'a copied file names a folder of this machine. Look at deployments/mainnet/ before you publish it.'; fi
(cd "$R" && python3 tools/scan_secrets.py deployments --allow tools/scan-allow.txt) || stop 'the scan found something in what was copied. Look at the lines above before you publish anything.'
echo "copied into $D:"; (cd "$D" && find . -type f | sort | sed 's/^/  /')
echo 'Read deployments/mainnet/program/src/lib.rs beside engine/program/src/lib.rs before you publish:  diff engine/program/src/lib.rs deployments/mainnet/program/src/lib.rs'
