#!/usr/bin/env bash
# Native Linux x86-64. Build a verifier independently, or check the original
# V70 chains after the separate nine-check inventory. Never run candidate code.
set -euo pipefail
umask 077
fail() { printf '%s\n' "$1" >&2; exit 1; }
usage() { fail 'Usage: bash xark-native.sh probe | build NEW_DIRECTORY | verify XARK APPROVED_SHA256 V70 POWER15'; }
[[ $EUID != 0 ]] || fail 'Use an ordinary user account.'
[[ $(uname -sm) == 'Linux x86_64' ]] || fail 'This recipe is for Linux x86-64.'
[[ -x /usr/bin/bwrap ]] || fail 'Bubblewrap missing. On Ubuntu install the bubblewrap package.'
box=(/usr/bin/env -i PATH=/usr/bin:/bin /usr/bin/bwrap
     --unshare-all --die-with-parent --new-session
     --ro-bind /usr /usr --ro-bind /bin /bin --ro-bind /lib /lib --ro-bind /lib64 /lib64
     --dev /dev --proc /proc --tmpfs /tmp --setenv HOME /tmp)

probe() {
  "${box[@]}" --chdir /tmp -- /bin/sh -ec 'test ! -e /home && test ! -e /mnt/c && test -w /tmp' </dev/null ||
    fail 'Sandbox unavailable. Use a separate clean Linux host. No isolation settings were changed.'
  echo 'Offline sandbox ready'
}

regular() {
  [[ $1 == /* && -f $1 && ! -L $1 && $(realpath -e -- "$1") == "$1" ]] ||
    fail 'Use absolute paths to ordinary files without symbolic links.'
}

check_sha() {
  local digest
  regular "$1"
  digest=$(sha256sum < "$1")
  [[ ${digest%% *} == "$2" ]] || fail "$3 digest mismatch"
}

revision() {
  local rev
  rev=$("${box[@]}" --chdir /tmp --ro-bind "$1" /xark -- /xark --version </dev/null 2>/dev/null) ||
    fail 'Could not start the verifier in isolation.'
  [[ $rev == 'xark 0.3.1 (28ae048f25f6)' ]] || fail 'Wrong Xark revision.'
  echo "$rev"
}

build() {
  local out=$1 sysroot cli=xark-cli-0.3.1
  [[ $out == /* && $out != /mnt/* && ! -e $out && ! -L $out ]] ||
    fail 'Choose a new absolute directory on the Linux filesystem.'
  [[ -x /usr/bin/cc && -x /usr/bin/curl && -s /etc/ssl/certs/ca-certificates.crt ]] ||
    fail 'Check Ubuntu packages build-essential, curl and ca-certificates.'
  cd /
  sysroot=$(rustc --print sysroot)
  [[ $sysroot == /* && $sysroot != / && -x $sysroot/bin/cargo && -x $sysroot/bin/rustc ]] ||
    fail 'Use a trusted Rust toolchain with Cargo and a C compiler.'
  mkdir -m 700 -- "$out"
  cd "$out"
  out=$(pwd -P)
  mkdir work
  # On Ubuntu cc is a symlink through /etc/alternatives/cc.
  local -a compiler=(--ro-bind "$sysroot" /rust --bind "$out/work" /work
    --ro-bind-try /etc/alternatives /etc/alternatives
    --setenv PATH /rust/bin:/usr/bin:/bin --setenv CARGO_HOME /work/cargo
    --chdir /work)
  local -a online=(--share-net --ro-bind /etc/ssl/certs /etc/ssl/certs
    --ro-bind /etc/resolv.conf /etc/resolv.conf --ro-bind /etc/hosts /etc/hosts
    --ro-bind-try /etc/nsswitch.conf /etc/nsswitch.conf)
  "${box[@]}" "${compiler[@]}" -- /bin/sh -ec 'rustc --version && cargo --version && cc --version >/dev/null' </dev/null
  echo 'Downloading pinned CLI and locked dependencies'
  "${box[@]}" "${compiler[@]}" "${online[@]}" -- /usr/bin/curl -q -fsS --max-time 90 \
    -o /work/xark.crate "https://static.crates.io/crates/xark-cli/$cli.crate" </dev/null
  check_sha "$out/work/xark.crate" a2fe8601a8e288f9cafb3318da01efe8d0c37fc5180cb9d765bbbdfde09d24e7 Source
  "${box[@]}" "${compiler[@]}" -- /bin/tar -xzf xark.crate </dev/null
  "${box[@]}" "${compiler[@]}" "${online[@]}" -- cargo fetch --locked --manifest-path "$cli/Cargo.toml" </dev/null
  echo 'Compiling offline'
  "${box[@]}" "${compiler[@]}" -- cargo build --frozen --release --jobs 4 --bin xark \
    --manifest-path "$cli/Cargo.toml" --target-dir /work/target </dev/null
  regular "$out/work/target/release/xark"
  install -m 500 -- work/target/release/xark xark
  revision "$out/xark"
  sha256sum xark
}

verify() {
  local tool=$1 expected=$2 root=$3 power=$4 name dir xbc file record circuit
  local -a files
  [[ $root == /* && -d $root && $(realpath -e -- "$root") == "$root" ]] ||
    fail 'Use the canonical absolute path of the original V70 folder.'
  [[ $tool != "$root"/* && $expected =~ ^[0-9a-f]{64}$ ]] ||
    fail 'Supply an independently reviewed build outside V70 and its SHA-256.'
  check_sha "$tool" "$expected" Verifier
  check_sha "$power" 3ef2ecc5b75d687048cf2d59195119b42fb07c5af639c5f283d84bfa69829e7f 'Phase 1'
  revision "$tool"
  for name in refund market; do
    echo "Checking $name"
    dir="$root/keys/$name"
    xbc="$root/keys/circuits/$name/circuit.xbc"
    if [[ $name == refund ]]; then
      circuit=d2ad615add9e846342c4573ac1bd41fe55b5fc0079780ccc53e42536f86ac55c
      record=7d677a8d259f5438a46c608929a2519dcb93e401b4ac252e2dea1e58d32afb4a
    else
      circuit=6cbe75bc33bf86e1c024e0c91c1e29882066643c9874ff2668b1743c3ce0dc66
      record=d870992b6533aee240755cad4225062b0f8b202af1bd7ebd991a59dcecb66ab8
    fi
    check_sha "$xbc" "$circuit" "$name circuit"
    check_sha "$dir/contribution_0001.json" "$record" "$name contribution"
    files=(--ro-bind "$tool" /xark --ro-bind "$power" /power.ptau --dir /circuit
           --ro-bind "$xbc" /circuit/circuit.xbc --dir /chain)
    for file in circuit_meta.json contribution_count contribution_0001.json baseline_delta_g1.bin \
                proving_key.bin verifying_key.bin; do
      regular "$dir/$file"
      files+=(--ro-bind "$dir/$file" "/chain/$file")
    done
    [[ $(<"$dir/contribution_count") == 1 ]] || fail 'Unexpected number of contributions.'
    "${box[@]}" --chdir /tmp "${files[@]}" -- /xark ceremony verify --ceremony-dir /chain \
      --ptau-file /power.ptau /circuit </dev/null 2>/dev/null |
      grep '^Verified 1 contribution(s);' >/dev/null || fail "$name verification failed"
    echo "$name chain verified"
  done
  echo 'Both contribution chains verified. Release remains blocked.'
}

case ${1:-} in
  probe) [[ $# == 1 ]] || usage; probe ;;
  build) [[ $# == 2 ]] || usage; probe; build "$2" ;;
  verify) [[ $# == 5 ]] || usage; probe; verify "$2" "$3" "$4" "$5" ;;
  *) usage ;;
esac
