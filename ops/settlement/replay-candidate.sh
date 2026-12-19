#!/usr/bin/env bash
# Synthetic ECHO only. Never load a wallet or accept an RPC endpoint.
# CI https://github.com/sicutdeusvult/ghost-amm/actions/runs/50476709253/job/155749637616
# Artifact https://github.com/sicutdeusvult/ghost-amm/actions/runs/50476709253/artifacts/17306090596
set -euo pipefail
umask 077
ulimit -c 0
if [[ $EUID -eq 0 || $(uname -sm) != 'Linux x86_64' ]]; then
  echo 'Use a regular unprivileged x86-64 Linux account.' >&2
  exit 1
fi
if [[ $# -ne 4 && !( $# -eq 2 && $2 == --check-archive-only ) ]]; then
  echo 'Expected the CI ZIP and either --check-archive-only or the absolute V70, V62A and public values paths.' >&2
  exit 1
fi
rev=634f3b0096e14f433f31f4c86ed71258b96211b7
manifest=f703a5146f113b56649ac69abc723e22a1029887a0b78e47e700ecf0b9051dfb
archive=b33055a9b716ff6a898be606fcbad523e926714b423a680ec461b8f0b4034c0e
service=87692dbefd0633e6e2fc24a94a0bdb4dcc12f57104ddae1d2d9d3551deb2f1a3
fixture=fa5618fbfa7ab09c3bd7c947c27534751cb4682248ef3a0bfbc4ec1382a8e418
[[ -f "$1" && ! -L "$1" && $(stat -c %s -- "$1") -le 100663296 ]] || { echo 'Missing or invalid CI archive.' >&2; exit 1; }
d=$(mktemp -d "$HOME/ghost-candidate.XXXXXXXX")
trap 'rc=$?; rm -rf -- "$d"; echo "Exit code $rc"' EXIT
cp -- "$1" "$d/worker.zip"
echo "$archive  $d/worker.zip" | sha256sum --status -c - || { echo 'Wrong worker archive.' >&2; exit 1; }
/usr/bin/python3 -I -B - "$d/worker.zip" "$service" "$fixture" <<'PY'
from hashlib import sha256
import sys, zipfile
expected = dict(zip(('ghost-service', 'worker_fixture'), sys.argv[2:]))
with zipfile.ZipFile(sys.argv[1]) as z:
    if sorted(z.namelist()) != sorted(expected):
        sys.exit('Unexpected archive contents')
    for item in z.infolist():
        if not 0 < item.file_size <= 96*1024*1024:
            sys.exit('Unexpected executable size')
        data = z.read(item)
        if not (data.startswith(b'\x7fELF\x02\x01') and data[18:20] == b'\x3e\x00' and sha256(data).hexdigest() == expected[item.filename]):
            sys.exit('Executable identity mismatch')
print('CI archive and both Linux executables verified. Synthetic use only.')
PY
if [[ $# -eq 2 ]]; then exit 0; fi
v70=$2
v62=$3
values=$4
[[ "$v70" == /* && "$v62" == /* && "$values" == /* && -d "$v70" && -d "$v62" &&
   -f "$values" && ! -L "$values" && $(stat -c %s -- "$values") -le 512 ]] ||
  { echo 'Expected two project paths and the small PUBLIC values file.' >&2; exit 1; }
[[ -x /usr/bin/bwrap ]] || { echo 'Bubblewrap required.' >&2; exit 1; }
export GIT_TERMINAL_PROMPT=0
git init -q "$d/repo"
cd "$d/repo"
git fetch -q --depth=1 https://github.com/sicutdeusvult/ghost-amm.git "$rev"
git -c core.autocrlf=false checkout -q --detach "$rev"
[[ $(git rev-parse HEAD) == "$rev" ]]
echo "$manifest  docs/review.sha256" | sha256sum -c -
sha256sum --quiet -c docs/review.sha256
echo 'Fetching public snapshots, pinned wheels and public SPR assets.'
bash tools/proof-review/prepare-echo.sh "$d/public"
/usr/bin/python3 -E -s -S -B -X faulthandler -u tools/restore_spr.py --fetch "$d/spr"
/usr/bin/python3 -I -B -X faulthandler -u tools/proof-review/settlement.py \
  --assets "$d/public" --search "$d/spr" --values "$values" \
  --worker-zip "$d/worker.zip" --service-sha256 "$service" --fixture-sha256 "$fixture" \
  --v70 "$v70" --v62a "$v62"
