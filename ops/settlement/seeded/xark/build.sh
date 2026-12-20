#!/usr/bin/env bash
# Build the deliberately insecure public fixtures on a disposable hosted runner.
# No operator workspace, RPC, user wallet or production artifact enters this job.
set -euo pipefail
umask 077
[[ $# == 1 && ${GITHUB_ACTIONS:-} == true && ${RUNNER_OS:-} == Linux &&
   ${GHOST_RUNNER_ENVIRONMENT:-} == github-hosted && $EUID -ne 0 &&
   ${RUNNER_TEMP:-} == /* && $RUNNER_TEMP != / && -d $RUNNER_TEMP && -O $RUNNER_TEMP &&
   $(realpath -e -- "$RUNNER_TEMP") == "$RUNNER_TEMP" && ${1%/*} == "$RUNNER_TEMP" &&
   ! -e $1 && ! -L $1 ]] || { echo 'Expected a fresh hosted CI scratch directory.' >&2; exit 1; }
out=$1
here=$(cd -- "$(dirname -- "$0")" && pwd -P)
cd "$here/../../../.."
bash tools/xark-native.sh probe
/usr/bin/python3 -I -B "$here/test_stage.py"

tmp=$(mktemp -d "$RUNNER_TEMP/ghost-xark.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
work=$tmp/work
fetch=$tmp/fetch
mkdir "$fetch"
python3 -I -B "$here/stage.py" prepare "$work"
rustup toolchain install 1.98.1 --profile minimal --target wasm32-unknown-unknown --no-self-update
RUSTUP_TOOLCHAIN=1.98.1 bash tools/xark-native.sh build "$tmp/cli"
rust=/rustup/toolchains/1.98.1-x86_64-unknown-linux-gnu
box=(/usr/bin/env -i PATH="$rust/bin:/tools:/usr/bin:/bin" LANG=C.UTF-8 LC_ALL=C TERM=dumb
     HOME=/work/home RUSTUP_HOME=/rustup RUSTUP_TOOLCHAIN=1.98.1
     /usr/bin/bwrap --unshare-all --die-with-parent --new-session
     --ro-bind /usr /usr --ro-bind /bin /bin --ro-bind /lib /lib --ro-bind /lib64 /lib64
     --dev /dev --proc /proc --tmpfs /tmp --ro-bind-try /etc/alternatives /etc/alternatives
     --ro-bind "$(rustc +1.98.1 --print sysroot)" "$rust" --ro-bind "$(command -v rustup)" /tools/rustup)

# Only fetching uses networking. Compile from the locked registry archives in
# a separate offline namespace. No fetched source trees or host Cargo config.
for project in circuit refund; do
  "${box[@]}" --share-net --ro-bind /etc/ssl/certs /etc/ssl/certs \
    --ro-bind /etc/resolv.conf /etc/resolv.conf --ro-bind /etc/hosts /etc/hosts \
    --ro-bind-try /etc/nsswitch.conf /etc/nsswitch.conf --ro-bind "$work" /work \
    --bind "$fetch" /fetch --setenv CARGO_HOME /fetch --chdir "/work/$project" \
    -- cargo fetch --locked </dev/null
done
for project in circuit refund; do
  seed=4711
  if [[ $project == refund ]]; then seed=4712; fi
  offline=("${box[@]}" --bind "$work" /work --setenv CARGO_HOME /work/cargo
    --ro-bind "$fetch/registry/index" /work/cargo/registry/index
    --ro-bind "$fetch/registry/cache" /work/cargo/registry/cache
    --ro-bind "$tmp/cli/xark" /tools/xark --chdir "/work/$project")
  "${offline[@]}" -- /tools/xark build </dev/null
  cmp "engine/$project/Cargo.lock" "$work/$project/Cargo.lock"
  "${offline[@]}" --setenv RAYON_NUM_THREADS 2 --setenv RUST_MIN_STACK 16777216 \
    -- /tools/xark setup --deterministic-rng "$seed" --domain radix2 </dev/null
done

# Stage only the CLI, compact project files, two original seeded verifier
# references, isolated worker bridge and a test marker. Nothing is published.
python3 -I -B "$here/stage.py" stage "$work" "$tmp/cli/xark" "$out"
