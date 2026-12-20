#!/usr/bin/env bash
# First-boot storage checks on disposable QEMU NVMe images. The runner
# never mounts or formats them. Only runner package setup requires sudo.
set +x
set -euo pipefail
umask 077
ulimit -c 0
export LC_ALL=C
fail() { printf '%s\n' "$1" >&2; exit 1; }
[[ $# == 0 && ${GITHUB_ACTIONS:-} == true && ${RUNNER_OS:-} == Linux &&
   ${GHOST_RUNNER_ENVIRONMENT:-} == github-hosted && $EUID -ne 0 &&
   $(uname -m) == x86_64 ]] || fail 'Requires a GitHub-hosted Ubuntu x64 job.'
[[ ${RUNNER_TEMP:-} == /* && $RUNNER_TEMP != / && -d $RUNNER_TEMP && -O $RUNNER_TEMP &&
   $(realpath -e -- "$RUNNER_TEMP") == "$RUNNER_TEMP" ]] || fail 'Invalid runner scratch directory.'
here=$(cd -- "$(dirname -- "$0")" && pwd -P)
tmp=$(mktemp -d -- "$RUNNER_TEMP/ghost-host.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
bash "$here/build.sh" "$tmp"
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
cd "$tmp"
sudo -n /usr/bin/apt-get -qq update
sudo -n /usr/bin/apt-get -qq install --no-install-recommends -y qemu-system-x86 cpio e2fsprogs kmod zstd python3-cryptography python3-cffi-backend

pkg=$(apt-cache depends linux-image-virtual | awk '$1 == "Depends:" && $2 ~ /^linux-image-[0-9]/ {print $2}')
[[ $pkg =~ ^linux-image-[0-9.]+-[0-9]+-generic$ ]] || fail 'Unexpected Ubuntu virtual kernel.'
version=${pkg#linux-image-}
apt-get -qq download "$pkg" "linux-modules-$version" busybox-static e2fsprogs
for deb in ./*.deb; do dpkg-deb -x "$deb" guest; done
grep -Fxq CONFIG_DEVTMPFS=y "guest/boot/config-$version" || fail 'Guest requires devtmpfs.'
if [[ ! -d guest/lib/modules && -d guest/usr/lib/modules ]]; then ln -s usr/lib guest/lib; fi
depmod -b "$tmp/guest" "$version"
mkdir -p root/modules
for driver in nvme ext4; do
    modprobe -d "$tmp/guest" -S "$version" --show-depends "$driver"
done | awk '$1 == "insmod" && !seen[$2]++ {print $2}' >modules
index=0
while read -r module; do
    [[ $module == "$tmp/guest/"* && -f $module ]] || fail 'Unexpected driver path.'
    printf -v target 'root/modules/%03d.ko' "$((++index))"
    case $module in
        *.ko.zst) zstd -dq -c "$module" >"$target" ;;
        *.ko.xz) xz -dc "$module" >"$target" ;;
        *.ko) cp "$module" "$target" ;;
        *) fail 'Unsupported guest driver format.' ;;
    esac
done <modules

# The guest has a fresh synthetic account database. Never import runner
# accounts, configuration, tokens, package caches or a working tree.
umask 022
chmod 755 root
mkdir -p root/{bin,usr/{bin,sbin},dev,proc,sys,run,var/{lib,mail,log},etc/{tmpfiles.d,default,skel},opt,srv,root,tmp}
chmod 1777 root/tmp
busybox=$(find guest -type f -name busybox)
install -m 755 "$busybox" root/bin/busybox
ln -s busybox root/bin/sh
printf 'root:x:0:0:root:/root:/bin/sh\n' >root/etc/passwd
printf 'root:x:0:\n' >root/etc/group
printf 'root:!:::::::\n' >root/etc/shadow
printf 'root:!::\n' >root/etc/gshadow
chmod 600 root/etc/{shadow,gshadow}
printf 'SYS_UID_MIN 500\nSYS_UID_MAX 999\nSYS_GID_MIN 500\nSYS_GID_MAX 999\n' >root/etc/login.defs
install -m 644 guest/etc/mke2fs.conf root/etc/
ln -s /proc/mounts root/etc/mtab
bins=(/usr/bin/{mount,lsblk,python3,systemd-tmpfiles} /usr/sbin/{blkid,mkfs.ext4,nologin,useradd})
for binary in "${bins[@]}"; do install -Dm755 "$binary" "root$binary"; done
stdlib=$(python3 -I -B -c 'import sysconfig; print(sysconfig.get_path("stdlib"))')
find "$stdlib" -type f \( -name '*.py' -o -name '*.so' \) -print0 | xargs -0 cp --parents -t root
dist=/usr/lib/python3/dist-packages
cp --parents -t root /usr/lib/x86_64-linux-gnu/ossl-modules/legacy.so
find "$dist/cryptography" -type f \( -name '*.py' -o -name '*.so' \) -print0 | xargs -0 cp --parents -t root
cp --parents -t root "$dist"/_cffi_backend*.so
mapfile -t libs < <(find "$dist/cryptography" -type f -name '*.so')
ldd ./signer ./client "${libs[@]}" "$dist"/_cffi_backend*.so "${bins[@]}" "$stdlib"/lib-dynload/*.so |
    awk '$2 == "=>" && $3 ~ /^\// {print $3} $1 ~ /^\// && $2 ~ /^\(0x/ {print $1}' |
    sort -u | while read -r lib; do install -Dm755 "$lib" "root$lib"; done
python3 -I -B - "$here/.." <<'PY'
import base64, json, lzma, sys
from pathlib import Path
sys.path.insert(0, str(Path(sys.argv[1]).resolve()))
import build
files = json.loads(lzma.decompress(base64.b64decode(build.bundle(), validate=True)))
if set(files) != {'bootstrap.py', *build.KIT}:
    raise SystemExit('Unexpected bundle')
root = Path('root/opt/ghost-bootstrap')
root.mkdir()
for name, data in files.items():
    (root / name).write_text(data)
PY
ops="$here/../../../../ops/settlement"
# A minimal, root-controlled checkout for the existing-host path in the same VM.
repo=root/opt/ghost-amm
install -Dm644 "$ops/../../docs/review.sha256" "$repo/docs/review.sha256"
install -Dm644 "$here/../existing.py" "$repo/deployments/settlement/host/existing.py"
install -Dm644 "$ops/runtime/host_check.py" "$repo/ops/settlement/runtime/host_check.py"
install -m 644 "$ops"/{guard,host_volume,prepare_storage,qualify_volume,storage_monitor}.py "$repo/ops/settlement/"
install -m 644 "$ops"/{admission,intent,limits,restore_drill,test_guard}.py root/opt/ghost-bootstrap/
mkdir root/opt/ghost-bootstrap/backup
install -m 644 "$ops"/backup/{snapshot,test_snapshot}.py root/opt/ghost-bootstrap/backup/
mkdir root/opt/ghost-bootstrap/runtime root/tools
install -m 644 "$ops"/runtime/{supervisor,artifacts}.py root/opt/ghost-bootstrap/runtime/
install -m 644 "$ops/observer.py" "$here/fee.py" root/opt/ghost-bootstrap/
install -m 644 "$ops"/../../tools/{check_release_inputs,check_mainnet,check_pool_release,rebuild_mainnet,settlement_inputs}.py root/tools/
install -m 755 signer root/usr/bin/ghost-fee-signer
install -m 755 client root/usr/bin/ghost-test-client
install -m 644 "$here/guest.py" "$here/cold.py" root/
install -m 755 "$here/init" root/
(cd root && find . -print0 | cpio --null -o -H newc --owner=0:0 --quiet | gzip -1 >../initramfs.gz)
umask 077
for id in 1 2 3 4; do
    size=1280M
    if [[ $id -ge 3 ]]; then size=128M; fi
    (set -o noclobber; : >"$id.img")
    [[ -f $id.img && ! -L $id.img && -O $id.img && $(stat -c %h "$id.img") == 1 ]] || fail 'Scratch image.'
    truncate -s "$size" "$id.img"
done

boot_guest() {
    local pin=$1 phase=$2 row rc=0 id serial
    local -a devices=()
    shift 2
    for id; do
        serial=vol$(printf '%017d' "$id" | tr 0 "$id")
        devices+=(-drive "if=none,id=d$id,file=$id.img,format=raw" -device "nvme,drive=d$id,serial=$serial")
    done
    timeout -k 5s 330s env -i PATH="$PATH" HOME="$tmp" qemu-system-x86_64 \
        -rtc base=2026-01-01T00:00:00,clock=vm -accel tcg -cpu max -smp 2 -m 1024 -nodefaults -display none -monitor none -nic none \
        -smbios 'type=1,product=Ghost disposable NVMe drill' -serial file:console -no-reboot \
        -kernel "guest/boot/vmlinuz-$version" -initrd initramfs.gz \
        -append "console=ttyS0 quiet panic=1 random.trust_cpu=on ghost_pin=$pin" \
        "${devices[@]}" </dev/null || rc=$?
    row=$(tr -d '\r' <console | grep -aE '^GHOST_(RESET|COMPLETE) ' || true)
    if (( rc != 0 )) || ! [[ $row =~ ^GHOST_$phase\ ([0-9a-f]{32})\ ([0-9a-f]{64})$ ]]; then
        tr -d '\r' <console | grep -aE '^GHOST_STAGE [a-z_]{1,48}$' | tail -3 || true
        fail "Guest failed (QEMU exit $rc)."
    fi
    boot=${BASH_REMATCH[1]}
    digest=${BASH_REMATCH[2]}
    rm -- console
}

journals() {
    local id features state
    for id in "${@:2}"; do
        features=$(dumpe2fs -h "$id.img" | grep '^Filesystem features:')
        [[ " $features " == *' has_journal '* ]] || fail 'Missing ext4 journal.'
        state=clean
        if [[ " $features " == *' needs_recovery '* ]]; then state=dirty; fi
        [[ $state == "$1" ]] || fail 'Unexpected journal state.'
    done
}

boot_guest fresh RESET 1 2 3
first=$boot
pin=$digest
journals dirty 1 2 3
echo 'The guest prepared three NVMe filesystems, enforced separate UIDs and reset without unmounting.'
echo 'Existing-mount check passed. Swapped UUIDs and a second initialization were refused.'
boot_guest "$pin" COMPLETE 3 2 1 4
[[ $first != "$boot" && $pin == "$digest" ]] || fail 'Boot identity or record mismatch.'
journals clean 1 2 3 4
echo 'All three retained disks refused blank checks. Reordered disks, UUIDs and signer marker verified.'
echo 'Split signer, worker limits, restart reservation, duplicate refusal and signature cap verified.'
echo 'Encrypted recovery matched seven files on a fresh fourth disk after reset. Quarantine held.'
echo '{"synthetic":true,"production_storage_qualified":false,"worker_started":false,"release":"BLOCKED"}'
