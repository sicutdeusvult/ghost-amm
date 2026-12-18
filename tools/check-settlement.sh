#!/usr/bin/env bash
# A local integration check. Run on a private, disposable Linux x86-64 test host.
# Requires pre-installed dependencies. No downloads, real RPC, signing or validator.
set -euo pipefail
umask 077
if [[ $# -lt 1 || $# -gt 2 || $1 != /* || $1 == / || ( $# == 2 && $2 != --with-ghost ) ]]; then
    echo 'Usage: bash tools/check-settlement.sh /absolute/path/to/prover-010 [--with-ghost]' >&2
    exit 2
fi
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root"
spr=$1
if [[ ${2:-} == --with-ghost ]]; then
    : "${GHOST_TEST_CANDIDATE:?set the disposable test candidate path}"
    : "${GHOST_TEST_XARK_SHA256:?set the trusted Xark digest}"
    [[ "$GHOST_TEST_CANDIDATE" = /* && -f "$GHOST_TEST_CANDIDATE/DO_NOT_DEPLOY.txt" ]] || {
        echo 'A marked test candidate is required' >&2
        exit 2
    }
fi
export RUSTUP_TOOLCHAIN=1.98.1 RUSTUP_AUTO_INSTALL=0
export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$root/engine/host/target/host-check}"
export CARGO_BUILD_JOBS="${CARGO_BUILD_JOBS:-2}" CARGO_INCREMENTAL=0
export CARGO_PROFILE_RELEASE_OPT_LEVEL=0 CARGO_PROFILE_RELEASE_DEBUG=0 CARGO_PROFILE_RELEASE_STRIP=debuginfo
export NO_PROXY=127.0.0.1,localhost no_proxy=127.0.0.1,localhost
export ZOLANA_PROVER_URL=http://127.0.0.1:3001
export npm_config_offline=true
[[ "$CARGO_TARGET_DIR" = /* ]] || { echo 'CARGO_TARGET_DIR must be absolute' >&2; exit 2; }
python3 -B tools/verify_tree.py --quiet
python3 -B tools/restore_spr.py --check "$spr"
python3 -B tools/test_settlement_inputs.py
python3 -B tools/test_lifecycle.py
node --test tools/proof-review/verify.test.mjs
for bps in 200 300 400; do
    (cd launchpad && npm run --silent engine:lifecycle -- "$bps") | python3 -B tools/check_lifecycle.py
done
bash tools/check-host.sh --offline
python3 -B tools/proof-review/check_native.py
application_check() {
    cargo test --manifest-path engine/host/Cargo.toml --release --frozen \
        --test offline_application -- --ignored --exact "$1" --nocapture
}
application_check invalid_application_proofs

# Refuse an existing listener. Use a single private network namespace for the
# prover, client, service and synthetic node. Never connect to a remote prover.
python3 -B - <<'PY'
import socket
for port in (3001, 9998):
    with socket.socket() as test:
        test.bind(("127.0.0.1", port))
PY
python3 -B tools/restore_spr.py --check "$spr"
scratch=$(mktemp -d)
pid=
cleanup() {
    if [[ -n "$pid" ]]; then
        kill "$pid" 2>/dev/null || true
        wait "$pid" || true
    fi
    rm -rf -- "$scratch"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
(
    cd "$scratch"
    exec env -i HOME="$PWD" PATH=/usr/bin:/bin GOMAXPROCS=2 "$spr/prover" start \
        --keys-dir "$spr/keys/" --auto-download=false \
        --prover-address 127.0.0.1:3001 --metrics-address 127.0.0.1:9998 \
        --serve transfer_eddsa_ring_1_2 --serve transfer_ring_1_2 \
        --serve transfer_ring_2_4 --serve transfer_ring_3_4 \
        --preload-circuits transfer-eddsa-ring:1:2,transfer-ring:1:2,transfer-ring:2:4,transfer-ring:3:4
) &
pid=$!
for ((i=0; i<90; i++)); do
    kill -0 "$pid"
    if curl -q --noproxy '*' -fs --max-time 2 "$ZOLANA_PROVER_URL/ready" >/dev/null; then break; fi
    sleep 1
done
kill -0 "$pid"
curl -q --noproxy '*' -fsS --max-time 3 "$ZOLANA_PROVER_URL/ready" >/dev/null
python3 -B tools/settlement_inputs.py --spr-dir "$spr" --spr-only --check-prover
(cd launchpad && npm run --silent engine:service-check -- "$CARGO_TARGET_DIR/release/ghost-service")
kill -0 "$pid"
if [[ ${2:-} == --with-ghost ]]; then
    application_check joint_settlement_proofs
    python3 -B tools/svm/check_handoff.py --prove
    kill -0 "$pid"
    echo 'Synthetic GHOST and pool proofs checked together. No validator settlement. Release blocked.'
else
    python3 -B tools/svm/check_handoff.py
    cargo test --manifest-path engine/host/Cargo.toml --release --frozen \
        --test offline_pool -- --ignored --test-threads=1
    kill -0 "$pid"
    echo 'Local client, service and SPR pool checks passed. GHOST proof generation and validator settlement skipped. Release blocked.'
fi
