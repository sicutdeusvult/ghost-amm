#!/usr/bin/env bash
# Build the seeded test program only for the isolated Agave rehearsal.
set -euo pipefail
umask 077
ulimit -c 0
[[ $# == 1 && $EUID != 0 && $(uname -sm) == 'Linux x86_64' &&
   ${RUNNER_TEMP:-} == /* && $RUNNER_TEMP != / && -d $RUNNER_TEMP && -O $RUNNER_TEMP &&
   $(realpath -e -- "$RUNNER_TEMP") == "$RUNNER_TEMP" &&
   $(dirname -- "$1") == "$RUNNER_TEMP" && ! -e $1 && ! -L $1 &&
   -x /usr/bin/bwrap ]] || { echo 'Expected private Linux runner scratch space and bubblewrap.' >&2; exit 1; }
out=$1
here=$(cd -- "$(dirname -- "$0")" && pwd -P)
tmp=$(mktemp -d "$RUNNER_TEMP/seeded-sbf.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
python3 -I -B "$here/stage.py" stage src

# The parent job already fetched Agave for the validator. Verify the archive
# independently before extracting only the v4.4.0 program compiler driver.
agave="$RUNNER_TEMP/agave.tar.bz2"
echo '5c9599d7fa397375df69d58e8d4f550ee45463dd6d1ecad9e5a1f053ce8e0933  '"$agave" | sha256sum --check
tar -xjf "$agave" --strip-components=2 solana-release/bin/cargo-build-sbf
curl -q -fsSL --retry 3 --proto '=https' --proto-redir '=https' --max-time 240 \
    https://github.com/anza-xyz/platform-tools/releases/download/v1.54/platform-tools-linux-x86_64.tar.bz2 \
    -o platform-tools.tar.bz2
echo 'fcc41631c7f77561bf5412218bf297501dccf0305ea280f338f0ace2aab9f31e  platform-tools.tar.bz2' | sha256sum --check
tools=/home/.cache/solana/v1.54/platform-tools
mkdir -p ".$tools" registry work
tar -xjf platform-tools.tar.bz2 -C ".$tools"
rm platform-tools.tar.bz2

box=(/usr/bin/env -i PATH="$tools/rust/bin:$tools/llvm/bin:/usr/bin:/bin" HOME=/home
     /usr/bin/bwrap --unshare-all --new-session --die-with-parent
     --ro-bind /bin /bin --ro-bind /usr /usr --ro-bind /lib /lib --ro-bind /lib64 /lib64
     --ro-bind-try /etc/alternatives /etc/alternatives --proc /proc --dev /dev --tmpfs /tmp
     --ro-bind "$tmp/home" /home --ro-bind "$tmp/src" /src --chdir /src/program)

# Only dependency fetch can access the network. The compiler gets the original
# registry index and compressed packages read-only, with an empty build cache.
"${box[@]}" --share-net --ro-bind /etc/ssl/certs /etc/ssl/certs \
    --ro-bind /etc/resolv.conf /etc/resolv.conf --ro-bind /etc/hosts /etc/hosts \
    --ro-bind-try /etc/nsswitch.conf /etc/nsswitch.conf --bind "$tmp/registry" /fetch \
    --setenv CARGO_HOME /fetch -- cargo fetch --locked </dev/null
mkdir -p work/cargo/registry
"${box[@]}" --bind "$tmp/work" /work --ro-bind "$tmp/cargo-build-sbf" /driver/cargo-build-sbf \
    --ro-bind "$tmp/registry/registry/cache" /work/cargo/registry/cache \
    --ro-bind "$tmp/registry/registry/index" /work/cargo/registry/index \
    --setenv CARGO_HOME /work/cargo --setenv CARGO_TARGET_DIR /work/target --setenv CARGO_NET_OFFLINE true \
    -- /driver/cargo-build-sbf --offline --arch v3 --tools-version v1.54 --skip-tools-install \
       --no-rustup-override --sbf-out-dir /work/out -j 4 -- --locked --offline --features local-insecure-test-only </dev/null

# The builder's disposable keypair and the build cache never leave the scratch directory.
python3 -I -B "$here/stage.py" collect work/out/ghost_atomic_cpi_gate.so "$out"
