#!/usr/bin/env bash
# Never invokes the live worker or signer. Uses a disposable staged build.
set -euo pipefail
umask 077
here=$(cd -- "$(dirname -- "$0")" && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
host=$(/usr/bin/python3 -I -B "$here/stage.py" "$tmp/candidate")
args=(--manifest-path "$host/Cargo.toml" --release --frozen --bin ghost-service --bin ghost-fee-signer)
cargo build "${args[@]}"
cargo test "${args[@]}"
cargo test "${args[@]}" --no-run --message-format=json > "$tmp/build.jsonl"
GHOST_WORKER_TEST_BIN=$(/usr/bin/python3 -I -B - "$tmp/build.jsonl" <<'PY'
import json, sys
with open(sys.argv[1]) as f:
    worker, = [v['executable'] for v in map(json.loads,f) if v.get('reason') == 'compiler-artifact'
               and v['target']['name'] == 'ghost-service' and v['profile']['test'] and v.get('executable')]
print(worker)
PY
)
export GHOST_WORKER_TEST_BIN
/usr/bin/python3 -I -B "$here/test_artifacts.py"
/usr/bin/python3 -I -B "$here/test_prepare_inputs.py"
/usr/bin/python3 -I -B "$here/test_review_release.py"
/usr/bin/python3 -I -B "$here/../../../deployments/settlement/host/test_existing.py"
/usr/bin/python3 -I -B "$here/test_supervisor.py"
/usr/bin/python3 -I -B "$here/test_prepare_units.py"
