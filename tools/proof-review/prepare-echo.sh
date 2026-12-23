#!/usr/bin/env bash
# Online step. Only public, pinned dependencies. No operator paths or signing.
set -euo pipefail
umask 077
dir="${1:?supply a new directory outside the checkout}"
profile=mainnet-482586541
if [[ $# == 3 && $2 == --pool-profile ]]; then
    profile=$3
elif [[ $# != 1 ]]; then
    echo 'Usage: prepare-echo.sh DIR [--pool-profile mainnet-482586541|mainnet-484623741]' >&2
    exit 2
fi
[[ $profile == mainnet-482586541 || $profile == mainnet-484623741 ]] || exit 2
mkdir -m 700 -- "$dir"
get_wheel() {
    local file="$dir/${1##*/}"
    curl -q --proto '=https' -fsS --max-time 120 --retry 2 -o "$file" "https://files.pythonhosted.org/packages/$1"
}
get_wheel 49/d3/b8441a820a491ddfc024b0b0cf0393375b75ea13866d9c66727e54c2fc80/typing_extensions-4.16.0-py3-none-any.whl
get_wheel 41/ed/05aebce69f78c104feff2ffcdd5a6f9d668a208aba3a8bf56e3750809fd8/jsonalias-0.1.1-py3-none-any.whl
get_wheel a9/16/014a7b58d12332420947ae49ed7c7efd030c196d64d58a2944ebdc0f8a88/solders-0.29.0-cp310-abi3-manylinux_2_17_x86_64.manylinux2014_x86_64.whl
pool_ready=false
if [[ $profile == mainnet-482586541 ]]; then
    # The V70 and seeded proof fixtures require the pre-rotation image. A
    # live RPC can no longer supply it. Authenticate the archived release.
    curl -q --proto '=https' --proto-redir '=https' -fsSL --max-time 120 --retry 2 \
        -o "$dir/pool.so" https://github.com/helius-labs/privacy-rings/releases/download/shielded-pool-v1.0.1/shielded_pool_program.so
    (cd -- "$dir" && echo '1d9e89c90eace62ab44137ba93e0d672c57495403b86353eaf25818be950bcb4  pool.so' | sha256sum --check)
    pool_ready=true
fi
for rpc in https://api.mainnet-beta.solana.com https://solana-rpc.publicnode.com; do
    if [[ $pool_ready == false ]]; then
        GHOST_RPC_URL="$rpc" /usr/bin/python3 -B tools/check_pool_release.py \
            --profile "$profile" --dump "$dir/pool.so" >/dev/null || continue
        pool_ready=true
    fi
    if GHOST_RPC_URL="$rpc" /usr/bin/python3 -B tools/check_mainnet.py --dump "$dir/ghost.so" >/dev/null; then
        echo "Finalized GHOST image verified. Pool $profile prepared for isolated tests."
        exit 0
    fi
done
echo 'Could not verify the pinned snapshot. No validator was started.' >&2
exit 1
