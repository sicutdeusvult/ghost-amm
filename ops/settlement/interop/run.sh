#!/usr/bin/env bash
# Build the two library readers from public Helius module locks. No prover is started.
set -euo pipefail
umask 077
ulimit -c 0
[[ $# == 1 && -d $1 ]] || { echo 'Expected a directory containing four pinned SPR files.' >&2; exit 1; }
here="$(cd "$(dirname "$0")" && pwd -P)"
keys="$(cd "$1" && pwd -P)"
temp="$(mktemp -d)"
trap 'rm -rf -- "$temp"' EXIT
export CGO_ENABLED=0 GOWORK=off GOTOOLCHAIN=local GOFLAGS= GOENV=off
[[ $(go env GOVERSION) == go1.27.3 ]] || { echo 'Expected Go 1.27.3' >&2; exit 1; }
build_reader() (
  mkdir "$temp/$1"
  cd "$temp/$1"
  for f in go.mod go.sum; do
    curl -q --proto '=https' -fsS --max-time 90 --retry 2 -o "$f" \
      "https://raw.githubusercontent.com/helius-labs/privacy-rings/$2/prover/server/$f"
  done
  printf '%s  go.mod\n%s  go.sum\n' "$3" "$4" | sha256sum --quiet -c -
  go build -mod=readonly -trimpath -o reader "$here/reader.go"
  printf '%s  go.mod\n%s  go.sum\n' "$3" "$4" | sha256sum --quiet -c -
  if ./reader </dev/null >/dev/null 2>&1; then echo 'Missing input accepted' >&2; exit 1; fi
)
build_reader old bbdecee0161cc02057ab7840d68127709082f79a \
  9fe64c1078d810c9576c5e7df011536c777883a607eb5898b60866e5a3ae46f0 \
  0d76ae00c1a8064a1f53011eafff7219966612d4491b8246731937e58222ec62
build_reader current c16997e04f804cc7fe09e69529b062788cd89dcc \
  729aa755ff815c114c79bc2c55f389cd64f9064232450221b3a264cb1e1b7db4 \
  21ae56a58501b7e458db52a7aa37f8e4519361cdd5581f2fca942bc130a57527
/usr/bin/python3 -I -B "$here/compare.py" "$keys" "$temp/old/reader" "$temp/current/reader"
