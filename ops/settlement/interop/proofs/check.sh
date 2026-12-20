#!/usr/bin/env bash
# Four public key files only. Synthetic inputs are generated under an ephemeral path.
set -euo pipefail
umask 077
ulimit -c 0
[[ ( $# == 1 || ( $# == 2 && ( $2 == --loopback || $2 == --hosted-v[12] ||
                                   $2 == --rust-replay || $2 == --rust-hosted-v1 ) ) ||
    ( $# == 3 && $2 == --responses && -d $3 && ! -L $3 ) ) && -d $1 ]] ||
  { echo 'Usage: check.sh KEY_DIR [--loopback | --responses RESPONSE_DIR | --hosted-v1 | --hosted-v2 | --rust-replay | --rust-hosted-v1]' >&2; exit 1; }
here="$(cd "$(dirname "$0")" && pwd -P)"
tools="$(cd "$here/../../../../tools" && pwd -P)"
keys="$(cd "$1" && pwd -P)"
if [[ $# == 3 ]]; then responses="$(cd -- "$3" && pwd -P)"; fi
sandbox=$(mktemp -d)
trap 'rm -rf -- "$sandbox"' EXIT
cd "$sandbox"
export CGO_ENABLED=0 GOWORK=off GOTOOLCHAIN=local GOFLAGS= GOENV=off GIT_TERMINAL_PROMPT=0
[[ $(go env GOVERSION) == go1.27.3 ]] || { echo 'Expected Go 1.27.3' >&2; exit 1; }
old=bbdecee0161cc02057ab7840d68127709082f79a
new=c16997e04f804cc7fe09e69529b062788cd89dcc
git init -q upstream
git -C upstream fetch -q --no-tags --depth=1 https://github.com/helius-labs/privacy-rings.git "$old" "$new"
build() (
  [[ $(git -C upstream rev-parse "$2:prover/server") == "$3" ]]
  mkdir "$1"
  git -C upstream archive "$2" prover/server | tar xf - --strip-components=2 -C "$1"
  cd "$1"
  printf '%s  go.mod\n%s  go.sum\n' "$4" "$5" | sha256sum --quiet -c -
  go build -mod=readonly -trimpath -o "../$1-check" "$here/main.go"
  if [[ $1 == new ]]; then
    path=circuits/spp_transaction/shared
    [[ ! -e "$path/ghost_fixture_test.go" ]]
    cp "$here/fixture_test.go.in" "$path/ghost_fixture_test.go"
    go test -c -trimpath -mod=readonly -o ../fixture.test "./$path"
  fi
  printf '%s  go.mod\n%s  go.sum\n' "$4" "$5" | sha256sum --quiet -c -
)
build old "$old" 7ebf6025a13ee8c3713d743965b05bd793194d82 \
  9fe64c1078d810c9576c5e7df011536c777883a607eb5898b60866e5a3ae46f0 \
  0d76ae00c1a8064a1f53011eafff7219966612d4491b8246731937e58222ec62
build new "$new" 53c90ba0b7c5ca731727745c5e0eba626de5422f \
  729aa755ff815c114c79bc2c55f389cd64f9064232450221b3a264cb1e1b7db4 \
  21ae56a58501b7e458db52a7aa37f8e4519361cdd5581f2fca942bc130a57527
mkdir inputs out
requests=0
if [[ $# == 2 ]]; then requests=1; fi
env -i GHOST_LOOPBACK="$requests" GOMAXPROCS=4 TMPDIR="$sandbox" AEGLOS_FIXTURES="$sandbox/inputs" ./fixture.test \
  -test.run '^TestGhostSyntheticInputs$' -test.timeout 2m >&2
verify=(/usr/bin/python3 -I -B "$tools/verify_hosted_proofs.py" --keys "$keys"
  --verifier-sha256 "$(sha256sum new-check | cut -d' ' -f1)")
if [[ ${2-} == --hosted-v[12] ]]; then
  /usr/bin/python3 -I -B "$tools/prove_routes.py" "${2#--hosted-}" "$keys" \
    "$(sha256sum new-check | cut -d' ' -f1)"
elif [[ ${2-} == --rust-replay || ${2-} == --rust-hosted-v1 ]]; then
  # Verify all generated binary statements and pinned responses before Rust.
  "${verify[@]}" --responses "${tools%/tools}/docs/evidence/2026-12-20-helius-v1" >&2
  /usr/bin/python3 -I -B "$here/../../prover/fixtures.py" "$2"
elif [[ $# == 3 ]]; then
  "${verify[@]}" --responses "$responses"
else
  /usr/bin/python3 -I -B "$here/check.py" "$keys" >report.json
  mkdir replies
  cp out/*.key.json replies/
  "${verify[@]}" --responses "$sandbox/replies" --self-test >&2
  if [[ ${2-} == --loopback ]]; then
    /usr/bin/python3 -I -B "$tools/prover_loopback.py" "$keys"
    "${verify[@]}" --responses "$sandbox/loopback" --self-test >&2
    echo "Verified four synthetic local HTTP proofs and rejected all four alternate statements. This mode checks loopback only." >&2
  fi
  cat report.json
fi
