#!/usr/bin/env bash
# Compile the independent ring candidate with the pinned V70 single-party verifiers.
set -euo pipefail
umask 077
ulimit -c 0
[[ $# == 3 && $EUID != 0 && $(uname -sm) == 'Linux x86_64' &&
   ${RUNNER_TEMP:-} == /* && $RUNNER_TEMP != / && -d $RUNNER_TEMP && -O $RUNNER_TEMP &&
   $(realpath -e -- "$RUNNER_TEMP") == "$RUNNER_TEMP" &&
   $(dirname -- "$3") == "$RUNNER_TEMP" && ! -e $3 && ! -L $3 &&
   -x /usr/bin/bwrap ]] || { echo 'Expected private Linux runner scratch space and bubblewrap.' >&2; exit 1; }
out=$3
here=$(cd -- "$(dirname -- "$0")" && pwd -P)
tmp=$(mktemp -d "$RUNNER_TEMP/independent-ring.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
crate="$tmp/spr-interface-0.10.0.crate"
curl -q -fsSL --retry 3 --proto '=https' --proto-redir '=https' --max-time 120 \
    https://static.crates.io/crates/spr-interface/spr-interface-0.10.0.crate -o "$crate"
GHOST_INTERFACE_CRATE="$crate" python3 -IB "$here/test_ring_source.py"
python3 -IB "$here/ring_source.py" stage "$1" "$2" "$crate" src

agave="$RUNNER_TEMP/agave.tar.bz2"
echo '5c9599d7fa397375df69d58e8d4f550ee45463dd6d1ecad9e5a1f053ce8e0933  '"$agave" | sha256sum --check
tar -xjf "$agave" --strip-components=2 solana-release/bin/cargo-build-sbf
platform="$RUNNER_TEMP/platform-tools.tar.bz2"
echo 'fcc41631c7f77561bf5412218bf297501dccf0305ea280f338f0ace2aab9f31e  '"$platform" | sha256sum --check
tools=/home/.cache/solana/v1.54/platform-tools
mkdir -p ".$tools" registry work
tar -xjf "$platform" -C ".$tools"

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
       --no-rustup-override --sbf-out-dir /work/out -j 4 -- --locked --offline </dev/null 2>&1 | tee "$tmp/sbf.log"
if grep -Eq 'overflows the maximum allowed frame space|overwrites values in the frame|exceeded max offset' "$tmp/sbf.log"; then
    echo 'SBF stack frame overflow' >&2
    exit 1
fi

# The builder's disposable keypair and the build cache never leave the scratch directory.
python3 -IB "$here/ring_source.py" collect src work/out/ghost_ring_independent.so "$out"
