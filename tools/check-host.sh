#!/usr/bin/env bash
# Build the development service and run only suites that use synthetic data.
set -euo pipefail

usage() { echo "Usage: bash tools/check-host.sh [--offline]" >&2; }
if (( $# > 1 )); then usage; exit 2; fi
case "${1:-}" in
    '') lock=--locked ;;
    --offline) lock=--frozen ;;
    *) usage; exit 2 ;;
esac

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root"
export RUSTUP_TOOLCHAIN=1.98.1 RUSTUP_AUTO_INSTALL=0
for tool in rustc cargo; do
    if ! version=$("$tool" --version) || [[ "$version" != "$tool 1.98.1 "* ]]; then
        echo 'Install Rust 1.98.1 with Cargo first. See docs/HOST_TESTS.md.' >&2
        exit 1
    fi
    echo "$version"
done

# Isolate this low-cost build from release artifacts by default. Keep the
# release profile's assertion behavior while disabling optimization and symbols.
export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$root/engine/host/target/host-check}"
export CARGO_BUILD_JOBS="${CARGO_BUILD_JOBS:-2}" CARGO_INCREMENTAL=0
export CARGO_PROFILE_RELEASE_OPT_LEVEL=0 CARGO_PROFILE_RELEASE_DEBUG=0
export CARGO_PROFILE_RELEASE_STRIP=debuginfo
export NO_PROXY=127.0.0.1,localhost no_proxy=127.0.0.1,localhost
args=(--manifest-path engine/host/Cargo.toml --release "$lock")
cargo build "${args[@]}" --bin ghost-service
cargo test "${args[@]}" --test node_names --test offline_service --test offline_refund -- --test-threads=1
