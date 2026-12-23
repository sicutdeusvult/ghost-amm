#!/usr/bin/env bash
# Run only in a disposable local clone of the pinned upstream tree.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd -P)
upstream=$(cd "${1:?supply a clean checkout of privacy-rings}" && pwd -P)
cd "$upstream"
test "$(git rev-parse HEAD)" = f328bb498463527664f7bc6455f6d4f69dbdbf56
test -z "$(git status --porcelain --untracked-files=all)"
echo '289bf508c0ecfbb27fdc96dfda742b2792624221b4ab0b87b2638f795a732f72  Cargo.lock' | sha256sum --check
python3 -IB "$root/tools/check_spp_v11.py" --upstream "$upstream"

# Build a temporary copy. Leave the supplied source and its lock untouched.
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
git archive --format=tar HEAD | tar -xf - -C "$work"
cd "$work"
tests=sdk-libs/client/tests
mkdir "$tests/ghost"
cp "$root/tools/rust-v11/ghost_spp_v11.rs" "$tests/"
cp "$root/tools/spp-v11.json" "$tests/ghost/"
cp -R "$root/docs/evidence/2026-12-23-spp-v11-local" "$tests/ghost/current"
cp -R "$root/docs/evidence/2026-12-20-helius-v1" "$tests/ghost/previous"
# Helius disables automatic integration-test discovery.
cat >>sdk-libs/client/Cargo.toml <<'GHOST_TEST'

[[test]]
name = "ghost_spp_v11"
path = "tests/ghost_spp_v11.rs"
GHOST_TEST

cargo test --locked -p spr-client --test ghost_spp_v11 --no-run
cargo test --frozen -p spr-client --test ghost_spp_v11
