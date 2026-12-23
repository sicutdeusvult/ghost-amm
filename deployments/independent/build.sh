#!/usr/bin/env bash
# Build the independent pool from public inputs only. No RPC, wallet or deployment.
set -euo pipefail
umask 077
ulimit -c 0
[[ $# == 4 && $EUID != 0 && $(uname -sm) == 'Linux x86_64' &&
   ${RUNNER_TEMP:-} == /* && $RUNNER_TEMP != / && -d $RUNNER_TEMP && -O $RUNNER_TEMP &&
   $(realpath -e -- "$RUNNER_TEMP") == "$RUNNER_TEMP" && -x /usr/bin/bwrap &&
   ! -e $3 && ! -L $3 ]] || {
    echo 'Expected Linux runner, bubblewrap and arguments UPSTREAM POOL_ID NEW_OUT_DIR ATTESTER_PUBLIC_HEX' >&2
    exit 1
}
here=$(cd -- "$(dirname -- "$0")" && pwd -P)
tmp=$(mktemp -d "$RUNNER_TEMP/independent-pool.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
python3 -IB "$here/pool_source.py" "$1" "$2" "$tmp/src" "$4"

# Same driver and compiler pins as the isolated settlement rehearsal.
(
    cd -- "$RUNNER_TEMP"
    sha256sum --check <<'PINS'
5c9599d7fa397375df69d58e8d4f550ee45463dd6d1ecad9e5a1f053ce8e0933  agave.tar.bz2
fcc41631c7f77561bf5412218bf297501dccf0305ea280f338f0ace2aab9f31e  platform-tools.tar.bz2
PINS
)
tools=/home/.cache/solana/v1.54/platform-tools
mkdir -p "$tmp$tools" "$tmp/work/cargo"
tar -xjf "$RUNNER_TEMP/agave.tar.bz2" -C "$tmp" --strip-components=2 solana-release/bin/cargo-build-sbf
tar -xjf "$RUNNER_TEMP/platform-tools.tar.bz2" -C "$tmp$tools"

box=(/usr/bin/env -i PATH="$tools/rust/bin:$tools/llvm/bin:/usr/bin:/bin" HOME=/home
     /usr/bin/bwrap --unshare-all --new-session --die-with-parent
     --ro-bind /bin /bin --ro-bind /usr /usr --ro-bind /lib /lib --ro-bind /lib64 /lib64
     --ro-bind-try /etc/alternatives /etc/alternatives --proc /proc --dev /dev --tmpfs /tmp
     --ro-bind "$tmp/home" /home --ro-bind "$tmp/src" /src --chdir /src/programs/shielded-pool
     --setenv CARGO_HOME /work/cargo --setenv CARGO_TARGET_DIR /work/target)

# Fetch the locked registry and Git dependencies separately. The source and
# toolchain stay read-only and the compiler never receives the network.
"${box[@]}" --share-net --ro-bind /etc/ssl/certs /etc/ssl/certs \
    --ro-bind /etc/resolv.conf /etc/resolv.conf --ro-bind /etc/hosts /etc/hosts \
    --ro-bind-try /etc/nsswitch.conf /etc/nsswitch.conf --bind "$tmp/work/cargo" /work/cargo \
    -- cargo fetch --locked </dev/null

# Upstream v1.1 tools/build-verifiable.sh, with our public attester in the
# production slot and the legacy optional-attestation migration disabled.
"${box[@]}" --bind "$tmp/work" /work --ro-bind "$tmp/cargo-build-sbf" /driver/cargo-build-sbf \
    --setenv CARGO_NET_OFFLINE true \
    -- /driver/cargo-build-sbf --offline --arch v3 --tools-version v1.54 --skip-tools-install \
       --no-rustup-override --sbf-out-dir /work/out -j 4 -- --locked --offline \
       --features bpf-entrypoint,mainnet-attester,confidential-eddsa </dev/null 2>&1 | tee "$tmp/sbf.log"
if grep -Eq 'overflows the maximum allowed frame space|overwrites values in the frame|exceeded max offset' "$tmp/sbf.log"; then
    echo 'SBF stack frame overflow' >&2
    exit 1
fi

# Never export the compiler's auto-generated temporary keypair.
python3 -IB "$here/pool_source.py" "$tmp/src" "$2" "$3" "$4" --collect "$tmp/work/out/shielded_pool_program.so"
