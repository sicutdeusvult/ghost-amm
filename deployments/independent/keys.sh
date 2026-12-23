#!/usr/bin/env bash
# Run only on the operator's trusted machine. Creates new keys, never signs or connects.
set -euo pipefail
shopt -s inherit_errexit
umask 077
ulimit -c 0
[[ $# == 0 && $EUID != 0 && -t 0 && -t 2 && $HOME == /* && -O $HOME ]] || {
    echo 'Use an interactive terminal on a trusted non-root Linux account.' >&2
    exit 1
}
for command in solana-keygen openssl od; do command -v "$command" >/dev/null; done
cd -P -- "$HOME"
[[ $PWD != /mnt/* && $PWD != /tmp/* && $PWD != / ]] || {
    echo 'Use a private Linux home directory.' >&2
    exit 1
}
# One exclusive directory. Never replace keys on a retry.
dir=$PWD/.ghost-independent-mainnet
mkdir -m 700 -- "$dir" || {
    echo 'Stopped. Check the existing directory and use public.json if already complete.' >&2
    exit 1
}
cd -- "$dir"
echo 'Protect this directory and back it up privately. Solana keypair files are unencrypted.' >&2
echo 'Choose a new encryption passphrase for the separate attester. Enter it again to export its public key.' >&2
openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:secp256k1 -aes-256-cbc -out attester.pem
public=$(openssl pkey -in attester.pem -pubout -outform DER | tail -c 64 | od -An -v -tx1 | tr -d ' \n')
[[ $public =~ ^[0-9a-f]{128}$ ]]
make_public() {
    local file="$1-keypair.json" id
    solana-keygen new --silent --no-bip39-passphrase --outfile "$file" >/dev/null
    chmod 600 "$file"
    id=$(solana-keygen pubkey "$file")
    [[ $id =~ ^[1-9A-HJ-NP-Za-km-z]{32,44}$ ]]
    printf '%s' "$id"
}
pool=$(make_public pool)
ghost=$(make_public ghost)
forester=$(make_public forester)
payer=$(make_public registration-payer)
printf '{"pool":"%s","ghost":"%s","forester":"%s","registration_payer":"%s","attester":"%s"}\n' \
    "$pool" "$ghost" "$forester" "$payer" "$public" >public.json
echo 'Only this public JSON can be shared. Keep every other file private.' >&2
cat public.json
