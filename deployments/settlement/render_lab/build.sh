#!/usr/bin/env bash
# Run from a fresh Ghost checkout. Never read credentials, build into a disk or use operator inputs.
set -euo pipefail
umask 077
lab=deployments/settlement/render_lab
sha256sum --quiet -c docs/review.sha256
python3 -m pip install --disable-pip-version-check --require-hashes --only-binary=:all: -r deployments/settlement/requirements.txt
case "$1" in
  client) exit 0 ;;
  prover) ;;
  *) exit 2 ;;
esac
test ! -e .lab-bundle
work=$(mktemp -d)
cleanup() {
  # Go makes downloaded module directories read-only. Confine cleanup to
  # the fresh cache for this invocation, without touching shared Go caches.
  if [[ -d "$work/modules" ]]; then
    find "$work/modules" -type d -exec chmod u+w -- {} +
  fi
  rm -rf -- "$work"
}
trap cleanup EXIT
curl -q -fsSL --retry 3 --max-time 240 --proto '=https' --proto-redir '=https' \
  https://go.dev/dl/go1.27.5.linux-amd64.tar.gz -o "$work/go.tar.gz"
echo "174b28eaedab04ef98bf14ee72d24122d14f66fcde618c76028b61d9f88fff91  $work/go.tar.gz" | sha256sum --check
tar -xzf "$work/go.tar.gz" -C "$work"
rev=f328bb498463527664f7bc6455f6d4f69dbdbf56
git -C "$work" init --quiet
git -C "$work" -c credential.helper= fetch -q --no-tags --depth=1 https://github.com/helius-labs/privacy-rings.git "$rev"
test "$(git -C "$work" rev-parse FETCH_HEAD)" = "$rev"
mkdir "$work/inputs"
git -C "$work" archive "$rev" prover/server | tar -xf - -C "$work/inputs"
# The source manifest and all binary pins are checked again by the bundle builder.
export PATH="$work/go/bin:$PATH" GOPATH="$work/modules" GOMODCACHE="$work/modules/pkg/mod" GOCACHE="$work/go-build"
python3 -IB "$lab/build_prover.py" "$work/inputs" "$PWD/.lab-bundle"
