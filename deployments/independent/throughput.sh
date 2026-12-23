#!/usr/bin/env bash
# Run the pinned native forester in a fresh source tree. No chain configuration or signing.
set -euo pipefail
umask 077
ulimit -c 0
[[ $# == 2 && -d $1 && ! -e $2 && ! -L $2 ]] || {
    echo 'Usage: bash throughput.sh PRIVACY_RINGS_CHECKOUT NEW_REPORT_JSON' >&2
    exit 2
}
here=$(cd -- "$(dirname -- "$0")" && pwd -P)
upstream=$(realpath -e -- "$1")
report=$(realpath -m -- "$2")
revision=f328bb498463527664f7bc6455f6d4f69dbdbf56
[[ $(git --no-replace-objects -C "$upstream" rev-parse HEAD) == "$revision" ]] || {
    echo "Expected privacy-rings $revision" >&2
    exit 1
}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir "$tmp/src" "$tmp/keys"
git --no-replace-objects -C "$upstream" archive --format=tar "$revision" |
    tar --no-same-owner -xf - -C "$tmp/src"
cp "$here/ghost_throughput.rs" "$tmp/src/protocol-ops/forester-prover/tests/"
cd "$tmp/src"

export GOTOOLCHAIN=local GOFLAGS=-buildvcs=false GOMAXPROCS=4
export CARGO_PROFILE_RELEASE_LTO=false CARGO_PROFILE_RELEASE_CODEGEN_UNITS=16
export CARGO_PROFILE_RELEASE_DEBUG=0 CARGO_INCREMENTAL=0
[[ $(go version) == 'go version go1.27.5 '* && $(rustc --version) == 'rustc 1.98.1 '* ]] || {
    echo 'Use Go 1.27.5 and Rust 1.98.1 for a comparable run.' >&2
    exit 1
}
file=batch_address-append_40_10.key
export FORESTER_TEST_KEYS_DIR="$tmp/keys"
curl -qfsSL --retry 3 --max-time 240 --max-filesize 136666912 --proto '=https' --proto-redir '=https' \
    "https://d3gbdb0egjwcw9.cloudfront.net/proving-keys/db72024bf9791588/$file" \
    --output "$tmp/keys/$file"
echo "589c90ea00bc771e7b61c28c20290c4dfaa9a33790d7231261d7bbe621459843  $tmp/keys/$file" | sha256sum --check
args=(--release -p spr-forester-prover --test ghost_throughput)
cargo test --locked "${args[@]}" --no-run
export GHOST_REPORT="$report"
GOPROXY=off cargo test --frozen "${args[@]}" -- --nocapture
