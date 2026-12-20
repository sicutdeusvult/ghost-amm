#!/usr/bin/env bash
# Stage the actual fee signer and a worker test harness for the disposable guest.
set -euo pipefail
umask 077
here=$(cd -- "$(dirname -- "$0")" && pwd -P)
tmp=${1:?expected a private temporary directory}
[[ $tmp == /* && $tmp != / && -d $tmp && -O $tmp && $(realpath -e -- "$tmp") == "$tmp" ]]
host=$(/usr/bin/python3 -I -B "$here/../../../../ops/settlement/runtime/stage.py" "$tmp/candidate")
export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$tmp/target}"
args=(--manifest-path "$host/Cargo.toml" --release --frozen)
cargo build "${args[@]}" --bin ghost-fee-signer
install -m 755 "$CARGO_TARGET_DIR/release/ghost-fee-signer" "$tmp/signer"
# Never modify the candidate checkout or install a production worker.
install -m 644 "$here/fee_client.rs" "$host/src/bin/fee_client.rs"
printf '\n#[cfg(test)] mod fee_client;\n' >>"$host/src/bin/ghost-service.rs"
cargo test "${args[@]}" --bin ghost-service --no-run --message-format=json >"$tmp/build.jsonl"
/usr/bin/python3 -I -B - "$tmp" <<'PY'
import json, shutil, sys
from pathlib import Path
out = Path(sys.argv[1])
with (out / 'build.jsonl').open() as f:
    worker, = [v['executable'] for v in map(json.loads, f) if v.get('reason') == 'compiler-artifact'
               and v['target']['name'] == 'ghost-service' and v['profile']['test'] and v.get('executable')]
shutil.copyfile(worker, out / 'client')
(out / 'client').chmod(0o755)
PY
