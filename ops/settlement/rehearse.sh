#!/usr/bin/env bash
# One disposable operator ECHO test only. Read-only online preparation, isolated runtime.
set -euo pipefail
umask 077
ulimit -c 0
if [[ $EUID -eq 0 || $(uname -sm) != 'Linux x86_64' ]]; then
  echo 'Use a regular user on x86-64 Linux.' >&2
  exit 1
fi
if [[ $# -ne 2 && $# -ne 4 ]]; then
  echo 'Supply archive, original V70 project, V62A workspace and public values file, or archive and --check-archive-only.' >&2
  exit 1
fi
archive=$1
[[ -f "$archive" && ! -L "$archive" ]] || { echo 'Missing 77e5878 worker ZIP.' >&2; exit 1; }
d=$(mktemp -d "$HOME/ghost-interrupt.XXXXXXXX")
trap 'rc=$?; rm -rf -- "$d"; echo "Exit code $rc"' EXIT
# Reuse the two known executables. Never run any script from the old ZIP.
cp -- "$archive" "$d/input.zip"
outer=c8952cb7bf239a958d298adc7a68052505c122b877254fdc221a9042692c94a8
inner=67de2fa20c53bfc3fd30e43113e6a95b8f01f7460ce51bb883145fff2e3a9224
service=80ff20c72ef0be07dc84f8c7d5f7a947e24d48d53f6fd7138c7ae75263a4afd9
fixture=476f3682aa6e55898d73c93d76d67b2c803e040448954f71745f84bc6c877717
/usr/bin/python3 -I -B - "$d" "$outer" "$inner" "$service" "$fixture" <<'PY'
from hashlib import sha256
from pathlib import Path
import sys, zipfile
base = Path(sys.argv[1])
def check(blob, pin):
    if sha256(blob).hexdigest() != pin:
        sys.exit('Archive or executable digest mismatch')
check((base/'input.zip').read_bytes(), sys.argv[2])
with zipfile.ZipFile(base/'input.zip') as archive:
    data = archive.read('ghost-worker-linux-x86_64.zip')
check(data, sys.argv[3])
(base/'worker.zip').write_bytes(data)
with zipfile.ZipFile(base/'worker.zip') as inner:
    check(inner.read('ghost-service'), sys.argv[4])
    check(inner.read('worker_fixture'), sys.argv[5])
print('Worker archives and both original executables matched.')
PY
if [[ $# -eq 2 && $2 == --check-archive-only ]]; then exit 0; fi
[[ $# -eq 4 ]] || exit 1
v70=$2
v62=$3
values=$4
[[ "$v70" == /* && "$v62" == /* && "$values" == /* && -d "$v70" && -d "$v62" &&
   -f "$values" && ! -L "$values" && $(stat -c %s -- "$values") -le 512 ]] ||
  { echo 'Use absolute paths to both original projects and the public GHOST values file.' >&2; exit 1; }
rev=6b5be483122e104c6ea2e2e81b5eda3ec12c2a06
manifest=49438b96fc7a442719ee55eec3a962614c929fc6465033483db2389f92ab3ef1
export GIT_TERMINAL_PROMPT=0
git init -q "$d/repo"
cd "$d/repo"
git fetch -q --depth=1 https://github.com/sicutdeusvult/ghost-amm.git "$rev"
git -c core.autocrlf=false checkout -q --detach "$rev"
[[ $(git rev-parse HEAD) == "$rev" ]]
echo "$manifest  docs/review.sha256" | sha256sum -c -
sha256sum --quiet -c docs/review.sha256
echo 'Fetching public program snapshots, wheels and six pinned SPR files.'
bash tools/proof-review/prepare-echo.sh "$d/public"
/usr/bin/python3 -E -s -S -B -X faulthandler -u tools/restore_spr.py --fetch "$d/spr"
/usr/bin/python3 -I -B -X faulthandler -u tools/proof-review/settlement.py \
  --assets "$d/public" --search "$d/spr" --values "$values" \
  --worker-zip "$d/worker.zip" --service-sha256 "$service" --fixture-sha256 "$fixture" \
  --v70 "$v70" --v62a "$v62"
