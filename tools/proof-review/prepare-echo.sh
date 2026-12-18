#!/usr/bin/env bash
# Online step. Only public, pinned dependencies. No operator paths or signing.
set -euo pipefail
umask 077
dir="${1:?supply a new directory outside the checkout}"
mkdir -m 700 -- "$dir"
get_wheel() {
    local file="$dir/${1##*/}"
    curl -q --proto '=https' -fsS --max-time 120 --retry 2 -o "$file" "https://files.pythonhosted.org/packages/$1"
}
get_wheel 49/d3/b8441a820a491ddfc024b0b0cf0393375b75ea13866d9c66727e54c2fc80/typing_extensions-4.16.0-py3-none-any.whl
get_wheel 41/ed/05aebce69f78c104feff2ffcdd5a6f9d668a208aba3a8bf56e3750809fd8/jsonalias-0.1.1-py3-none-any.whl
get_wheel a9/16/014a7b58d12332420947ae49ed7c7efd030c196d64d58a2944ebdc0f8a88/solders-0.29.0-cp310-abi3-manylinux_2_17_x86_64.manylinux2014_x86_64.whl
for rpc in https://api.mainnet-beta.solana.com https://solana-rpc.publicnode.com; do
    if GHOST_RPC_URL="$rpc" /usr/bin/python3 -B tools/check_pool_release.py \
        --profile mainnet-482586541 --dump "$dir/pool.so" >/dev/null; then
        GHOST_RPC_URL="$rpc" /usr/bin/python3 -B tools/check_mainnet.py --dump "$dir/ghost.so" >/dev/null
        echo 'Finalized public program images match. Pool snapshot ready.'
        exit 0
    fi
done
echo 'Could not verify the pinned snapshot. No validator was started.' >&2
exit 1
