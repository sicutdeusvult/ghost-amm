#!/usr/bin/env bash
# Synthetic ECHO only. Never load a wallet or accept an RPC endpoint.
# CI https://github.com/sicutdeusvult/ghost-amm/actions/runs/50487188843/job/155781678699
# Artifact https://github.com/sicutdeusvult/ghost-amm/actions/runs/50487188843/artifacts/17309033782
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
rev=0944461f86e727a3647919d13a6946512548d1f8
manifest=0554807a92e842bbd0c1ca4c2625b20b11d24c25b7bca2e723304c1cec629269
archive=e74a2db490b206f2f3bc87a3cd32bddd622fa7d343819b2cf5f0c892550930ea
service=8128a2bc4a3755a66b48684178e0f396568559e89aba37b03db0ff58ce6f638d
fixture=0b08c2c39e61b8e1b9cde11f92687c6937ca1dd08bb056d0386a2b89e937c314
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
