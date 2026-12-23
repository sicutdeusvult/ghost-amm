#!/usr/bin/env bash
# Pinned public dependencies for a fresh Linux x86_64 builder. No wallet access.
set -euo pipefail
umask 077
[[ $# == 0 && $EUID != 0 && $(uname -sm) == 'Linux x86_64' &&
   $RUNNER_TEMP == /* && $RUNNER_TEMP != / && -d $RUNNER_TEMP && -O $RUNNER_TEMP &&
   $(realpath -e -- "$RUNNER_TEMP") == "$RUNNER_TEMP" && -x /usr/bin/bwrap ]]
root=$(cd -- "$(dirname -- "$0")/../.." && pwd -P)
cd "$root"
sha256sum --quiet -c docs/review.sha256
/usr/bin/python3 -Im venv "$RUNNER_TEMP/venv"
"$RUNNER_TEMP/venv/bin/python3" -Im pip --isolated install --disable-pip-version-check \
    --only-binary=:all: --require-hashes -r tools/svm/requirements.txt
npm ci --ignore-scripts --no-audit --no-fund --prefix launchpad
node launchpad/ops/spr-v11.mjs
cd "$RUNNER_TEMP"
download() {
    [[ ! -e $1 && ! -L $1 ]]
    curl -q --retry 3 --max-time 300 --proto '=https' --proto-redir '=https' -fsSL \
        "https://github.com/anza-xyz/$2" -o "$1"
    echo "$3  $1" | sha256sum --check
}
download agave.tar.bz2 agave/releases/download/v4.3.2/solana-release-x86_64-unknown-linux-gnu.tar.bz2 \
    5c9599d7fa397375df69d58e8d4f550ee45463dd6d1ecad9e5a1f053ce8e0933
download platform-tools.tar.bz2 platform-tools/releases/download/v1.54/platform-tools-linux-x86_64.tar.bz2 \
    fcc41631c7f77561bf5412218bf297501dccf0305ea280f338f0ace2aab9f31e
tar -xjf agave.tar.bz2 --strip-components=2 solana-release/bin/{solana-test-validator,solana-keygen}
echo '2fd7df7d451004a21cfc617aa29715f3f3e38362717dbc11570640f86caabba5  solana-test-validator' | sha256sum --check
