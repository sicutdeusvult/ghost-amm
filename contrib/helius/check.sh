#!/usr/bin/env bash
# Build the two upstream proposals in temporary trees with synthetic data.
# The Helius CDN supplies one public artifact. All proof traffic is loopback.
set -euo pipefail
umask 077
here=$(cd "$(dirname "$0")" && pwd -P)
root=$(cd "$here/../.." && pwd -P)
python3 -IB "$here/test_stage.py"
if [[ $# != 3 ]]; then
    echo "usage: bash contrib/helius/check.sh PRIVACY_RINGS ZK_TOOLS GNARK_KEYS" >&2
    exit 2
fi
rings=$(cd "$1" && pwd -P)
zk=$(cd "$2" && pwd -P)
keys=$(cd "$3" && pwd -P)
work=$(mktemp -d)
work=$(cd "$work" && pwd -P)
trap 'rm -rf -- "$work"' EXIT
cd "$work"

snapshot() {
    local src=$1 sha=$2 target=$3
    test "$(git -C "$src" rev-parse HEAD)" = "$sha"
    mkdir "$target"
    git -C "$src" archive --format=tar "$sha" | tar -xf - -C "$target"
    git -C "$target" apply --no-index --check "$here/$target.patch"
    git -C "$target" apply --no-index "$here/$target.patch"
}

snapshot "$rings" f328bb498463527664f7bc6455f6d4f69dbdbf56 privacy-rings
snapshot "$zk" f00eb694f79b98cee230c04b7c10443ef42fbdbf zk-tools
go_src="$work/privacy-rings/prover/server"
spr="$work/zk-tools/zopro/tools/spr"
fixture="$root/ops/settlement/interop/proofs/fixture_test.go.in"
echo "36e29b5b87fe746321f82590bbbcf139f7316c4515410380cf0c4309a34ac4d9  $fixture" | sha256sum --check
mkdir -p inputs requests dump gnark stage "$spr/zolana/prover"
cp -R "$go_src" "$spr/zolana/prover/server"
cp "$fixture" "$go_src/circuits/spp_transaction/shared/ghost_fixture_test.go"

export GOENV=off GOTELEMETRY=off GOTOOLCHAIN=local GOWORK=off CGO_ENABLED=0 GOMAXPROCS=4
(
    cd "$go_src"
    go test -buildvcs=false -mod=readonly -trimpath -c -o "$work/fixture.test" ./circuits/spp_transaction/shared
    go mod verify
)
env -i GHOST_LOOPBACK=1 GOMAXPROCS=4 TMPDIR="$work" AEGLOS_FIXTURES="$work/inputs" \
    ./fixture.test -test.run '^TestGhostSyntheticInputs$' -test.timeout 2m > generate.log 2>&1
python3 -IB "$here/stage.py" inputs "$keys"

export ZOPRO_DUMP="$work/dump" ZOPRO_REQUESTS="$work/requests" ZOPRO_KEYS="$work/gnark"
export ZOPRO_SHAPES=ring-1x2,ring-2x4,ring-3x4
# Go 1.27.5 tries to verify a nonexistent download zip for the local
# zopro/tools/gnark replacement. That source comes from the pinned zk-tools
# archive. Verify downloaded modules on a copy, and build with the original.
(
    cd "$spr"
    sha256sum go.mod go.sum > "$work/locks"
    cp go.mod "$work/downloads.mod"
    cp go.sum "$work/downloads.sum"
    go mod edit -modfile="$work/downloads.mod" -droprequire=zopro/tools/gnark
)
gnark() {
    (
        cd "$spr"
        go test -mod=readonly -count=1 -v -run '^TestZoproDump$' .
        sha256sum --quiet --check "$work/locks"
        go mod verify -modfile="$work/downloads.mod"
    )
}
gnark | tee dump.log
(
    cd zk-tools/zopro
    cargo test --locked --release -p zopro-spr --test transfer_ring -- --ignored --exact pack_runtime_transfers
)
gnark | tee verify.log
test "$(grep -c 'ZOPRO verified the Rust proof' verify.log)" = 3
python3 -IB "$here/stage.py" artifacts
echo "All three new packed keys match the proposed pins and all three proofs passed gnark."

# The provider's existing in-process test server always binds to 127.0.0.1.
# No production secrets, endpoints or wallet are used for proving.
cd privacy-rings
export SPR_RING_STAGE="$work/stage"
export NO_PROXY=127.0.0.1,localhost no_proxy=127.0.0.1,localhost
run=(test -p spr-prover-server --test routes --features insecure-local,proofs)
cargo "${run[@]}" --locked --no-run
cargo "${run[@]}" --frozen -- runtime_transfers:: --include-ignored --test-threads=1 | tee "$work/routes.log"
grep -q '^test runtime_transfers::encrypted_runtime_transfers ... ok$' "$work/routes.log"
grep -q '^test runtime_transfers::the_three_candidate_keys_are_bound_to_the_source_lock ... ok$' "$work/routes.log"
echo "Four encrypted loopback proof routes verified. Helius hosted service unchanged. Release blocked."
