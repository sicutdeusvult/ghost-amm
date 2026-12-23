#!/usr/bin/env bash
# Install both new programs on fresh isolated ledgers. Never accept an RPC endpoint.
set -euo pipefail
umask 077
ulimit -c 0
[[ ( $# == 1 || $# == 2 ) && -d $1 && $EUID != 0 && $RUNNER_TEMP == /* && $RUNNER_TEMP != / &&
   -O $RUNNER_TEMP && $(realpath -e -- "$RUNNER_TEMP") == "$RUNNER_TEMP" ]]
upstream=$(realpath -e -- "$1")
here=$(cd -- "$(dirname -- "$0")" && pwd -P)
root=$(cd -- "$here/../.." && pwd -P)
work=$RUNNER_TEMP
export PATH="$work/venv/bin:$PATH"
# Only public inputs can be supplied. The ledger always uses disposable authorities.
if [[ $# == 2 ]]; then
    manifest=$2
else
    manifest="$work/disposable.json"
    attester=$(openssl ecparam -name secp256k1 -genkey -noout | openssl pkey -pubout -outform DER |
               tail -c 64 | od -An -v -tx1 | tr -d ' \n')
    python3 -IB - "$manifest" "$attester" <<'PY'
import json, sys
from solders.keypair import Keypair
data = {k: str(Keypair().pubkey()) for k in ("pool", "ghost", "forester", "registration_payer")}
with open(sys.argv[1], "x") as f:
    json.dump(dict(data, attester=sys.argv[2]), f)
PY
fi
ids=$(python3 -IB "$here/mainnet.py" "$manifest" inputs)
read -r pool ghost attester <<< "$ids"
echo "Isolated rehearsal for pool $pool, GHOST $ghost"
bash "$here/build.sh" "$upstream" "$pool" "$work/pool-out" "$attester" &
pid=$!
status=0
bash "$here/ring_build.sh" "$pool" "$ghost" "$work/ring-out" || status=1
wait "$pid" || status=1
if ((status)); then exit 1; fi
mkdir -m 700 "$work/receipts"
for batch in 1000 499900; do
    # Exercise the actual defaults for the chosen profile. Keep the larger
    # queue as an explicit comparison on separate disposable ledgers.
    flags=()
    if [[ $batch != 1000 ]]; then flags=(--batch "$batch"); fi
    run=$(mktemp -d "$work/ledger.XXXXXXXX")
    /usr/bin/env -i PATH=/usr/bin:/bin LANG=C.UTF-8 HOME=/work TMPDIR=/work \
        /usr/bin/bwrap --unshare-all --new-session --die-with-parent \
        --ro-bind /usr /usr --ro-bind /bin /bin --ro-bind /lib /lib --ro-bind /lib64 /lib64 \
        --ro-bind-try /etc/alternatives /etc/alternatives --dev /dev --proc /proc --tmpfs /tmp \
        --ro-bind "$root/tools/svm" /src/tools/svm --ro-bind "$here" /src/deployments/independent \
        --ro-bind "$work/venv" /venv --ro-bind "$work/solana-test-validator" /validator \
        --ro-bind "$work/pool-out/pool.so" /pool.so --ro-bind "$work/ring-out/ring.so" /ring.so \
        --bind "$run" /work --chdir /work \
        -- /venv/bin/python3 -IBu /src/deployments/independent/bootstrap.py \
           --validator /validator --pool-id "$pool" --ghost-id "$ghost" --pool-so /pool.so \
           --ghost-so /ring.so --report /work/receipts.json "${flags[@]}" </dev/null
    [[ -f $run/receipts.json && ! -L $run/receipts.json ]]
    mv -- "$run/receipts.json" "$work/receipts/queue-$batch.json"
    rm -rf -- "$run"
    node "$here/roots.mjs" "$work/receipts/queue-$batch.json"
    python3 -IB "$here/mainnet.py" "$manifest" plan "$work" "${flags[@]}" >"$work/review-$batch.json"
done
sha256sum "$work"/receipts/queue-*.json
