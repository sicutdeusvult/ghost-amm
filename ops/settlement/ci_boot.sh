#!/usr/bin/env bash
# Clean and forced restarts in offline Linux guests. Only package setup uses sudo.
set +x
set -euo pipefail
umask 077
ulimit -c 0
export PATH=/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C

fail() { printf '%s\n' "$1" >&2; exit 1; }
[[ $# == 0 && ${GITHUB_ACTIONS:-} == true && ${RUNNER_OS:-} == Linux &&
   ${GHOST_RUNNER_ENVIRONMENT:-} == github-hosted && $EUID -ne 0 &&
   $(uname -m) == x86_64 ]] || fail 'Requires an unprivileged GitHub-hosted Ubuntu x64 job.'
[[ ${RUNNER_TEMP:-} == /* && $RUNNER_TEMP != / && -d $RUNNER_TEMP && -O $RUNNER_TEMP &&
   $(realpath -e -- "$RUNNER_TEMP") == "$RUNNER_TEMP" ]] || fail 'Invalid runner scratch directory.'

here=$(cd -- "$(dirname -- "$0")" && pwd -P)
tmp=$(mktemp -d -- "$RUNNER_TEMP/ghost-boot.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP
cd "$tmp"
sudo -n /usr/bin/apt-get -qq update
sudo -n /usr/bin/apt-get -qq install --no-install-recommends -y qemu-system-x86 cpio e2fsprogs kmod zstd

# Extract Ubuntu's guest kernel without installing a kernel or changing GRUB.
pkg=$(apt-cache depends linux-image-virtual | awk '$1 == "Depends:" && $2 ~ /^linux-image-[0-9]/ {print $2}')
[[ $pkg =~ ^linux-image-[0-9.]+-[0-9]+-generic$ ]] || fail 'Unexpected Ubuntu virtual kernel.'
version=${pkg#linux-image-}
apt-get -qq download "$pkg" "linux-modules-$version" busybox-static
for deb in ./*.deb; do dpkg-deb -x "$deb" guest; done
grep -Fxq CONFIG_DEVTMPFS=y "guest/boot/config-$version" || fail 'Guest requires devtmpfs.'
# Depend only on the extracted guest modules and their recorded dependencies.
if [[ ! -d guest/lib/modules && -d guest/usr/lib/modules ]]; then ln -s usr/lib guest/lib; fi
depmod -b "$tmp/guest" "$version"
mkdir -p root/modules
for driver in virtio_pci virtio_blk ext4; do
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

for name in clean-data clean-receipt forced-data forced-receipt; do
    (set -o noclobber; : >"$name.img")
    [[ -f $name.img && ! -L $name.img && -O $name.img && $(stat -c %h "$name.img") == 1 ]] ||
        fail 'Invalid scratch image.'
    truncate -s 64M "$name.img"
    mkfs.ext4 -q -m 0 -E root_owner=0:0 "$name.img"
done

# Copy only system Python, its standard library and dependencies, BusyBox
# and the four offline modules. Never copy a checkout, HOME or /etc.
umask 022
chmod 755 root
mkdir -p root/{bin,usr/bin,dev,sys,proc,data,receipt,check}
busybox=$(find guest -type f -name busybox)
install -m 755 "$busybox" root/bin/busybox
ln -s busybox root/bin/sh
install -m 755 /usr/bin/python3 root/usr/bin/python3
stdlib=$(python3 -I -B -c 'import sysconfig; print(sysconfig.get_path("stdlib"))')
find "$stdlib" -type f \( -name '*.py' -o -name '*.so' \) -print0 |
    xargs -0 cp --parents -t root
ldd /usr/bin/python3 "$stdlib"/lib-dynload/*.so |
    awk '$2 == "=>" && $3 ~ /^\// {print $3} $1 ~ /^\// && $2 ~ /^\(0x/ {print $1}' |
    sort -u | while read -r lib; do install -Dm755 "$lib" "root$lib"; done
install -m 644 "$here"/{guard,qualify_volume,storage_monitor,host_volume}.py root/check/
python3 -I -B -c 'import secrets; print(secrets.token_hex(16))' >root/identity

cat >root/init <<'INIT'
#!/bin/sh
set -eu
[ "$$" = 1 ] || exit 1
/bin/busybox mount -t devtmpfs devtmpfs /dev
exec </dev/console >/dev/console 2>&1
echo GHOST_STAGE modules
/bin/busybox mount -t proc proc /proc
/bin/busybox mount -t sysfs sysfs /sys
for module in /modules/*.ko; do
    [ ! -f "$module" ] || /bin/busybox insmod "$module"
done
echo GHOST_STAGE devices
attempts=0
while [ ! -b /dev/vda ] || [ ! -b /dev/vdb ]; do
    [ "$attempts" -lt 10 ] || exit 1
    /bin/busybox sleep 1
    attempts=$((attempts+1))
done
echo GHOST_STAGE mounting
for dev in /sys/block/vd?; do
    name=$(/bin/busybox cat "$dev/serial")
    case "$name" in data|receipt) ;; *) exit 1 ;; esac
    /bin/busybox mount -t ext4 -o rw,nosuid,nodev,noexec "/dev/${dev##*/}" "/$name"
done
echo GHOST_STAGE runtime
result=$(/usr/bin/python3 -I -B /drill.py)
if /bin/busybox grep -qw ghost_force_reset=1 /proc/cmdline; then
    # Inside PID 1 in the offline guest only. Skip sync and both unmounts.
    # QEMU -no-reboot exits on reset. The host checks both journal flags.
    echo "GHOST_RESET $result"
    /bin/busybox reboot -n -f
    exit 1
fi
echo GHOST_STAGE unmounting
/bin/busybox umount /receipt
/bin/busybox umount /data
echo "GHOST_COMPLETE $result"
/bin/busybox poweroff -f
INIT
chmod 755 root/init

cat >root/drill.py <<'PY'
import hashlib, json, os, re, subprocess, sys, uuid
from pathlib import Path

os.umask(0o077)
identity = Path("/identity")
base = Path("/data/ghost")
receipt = Path("/receipt/offline/check")
boot = hashlib.sha256(uuid.UUID(Path("/proc/sys/kernel/random/boot_id").read_text().strip()).bytes).hexdigest()
pin, = [v.split("=", 1)[1] for v in Path("/proc/cmdline").read_text().split() if v.startswith("ghost_pin=")]
if len({Path(d).stat().st_dev for d in ("/", "/data", "/receipt")}) != 3:
    raise SystemExit("Missing dedicated filesystems")

def check(action, expected, digest=None, code=0):
    print("GHOST_STAGE", expected, file=sys.stderr, flush=True)
    args = ["/usr/bin/python3", "-I", "-B", "/check/host_volume.py", action, "--expect", "boot-change",
            "--mount", "/data", "--volume-id", identity.read_text().strip(), "--min-free-bytes", "1048576",
            "--receipt", str(receipt)]
    if digest is not None:
        args += ["--receipt-sha256", digest]
    result = subprocess.run(args, user=1000, group=1000, extra_groups=[], env={},
                            capture_output=True, timeout=70)
    report = json.loads(result.stdout)
    if (result.returncode != code or report["result"] != expected or report["release"] != "BLOCKED"
            or report["synthetic"] is not True or report["production_storage_qualified"] is not False
            or report["worker_started"] is not False or report["release_authorized"] is not False):
        if re.fullmatch("[a-z_]{1,48}", str(report.get("result"))):
            print("GHOST_RESULT", report["result"], file=sys.stderr, flush=True)
        raise SystemExit("Unexpected offline drill result")
    return report

if pin == "prepare":
    for directory in (base, base / "work", receipt.parent):
        directory.mkdir(mode=0o700)
        os.chown(directory, 1000, 1000)
    (base / "volume-id").write_bytes(identity.read_bytes())
    os.chown(base / "volume-id", 1000, 1000)
    # Persist the pre-provisioned inventory, including the regular file's data,
    # before the test starts. No guest-wide sync follows the marker write.
    for path in (base / "volume-id", base / "work", base, base.parent,
                 receipt.parent, receipt.parent.parent):
        fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW)
        try:
            os.fsync(fd)
        finally:
            os.close(fd)
    pin = check("prepare", "prepared")["receipt_sha256"]
    check("verify", "boot_unchanged", pin, 2)
elif re.fullmatch("[0-9a-f]{64}", pin):
    wrong = ("0" if pin[0] != "0" else "1") + pin[1:]
    check("verify", "receipt_digest", wrong, 2)
    verified = check("verify", "boot_change_readback_passed", pin)
    if verified["boot_changed"] is not True or verified["receipt_sha256"] != pin or any((base / "work").iterdir()):
        raise SystemExit("Readback or cleanup failed")
else:
    raise SystemExit("Invalid receipt pin")
if hashlib.sha256(receipt.read_bytes()).hexdigest() != pin:
    raise SystemExit("Independent receipt changed")
print(boot, pin)
PY
(cd root && find . -print0 | cpio --null -o -H newc --owner=0:0 --quiet | gzip -1 >../initramfs.gz)
umask 077

boot_guest() {
    local row stage rc=0 reset=0 label=GHOST_COMPLETE
    if [[ $2 == forced && $1 == prepare ]]; then reset=1; label=GHOST_RESET; fi
    timeout -k 5s 180s env -i PATH="$PATH" HOME="$tmp" qemu-system-x86_64 \
        -accel tcg -cpu max -smp 1 -m 768 -nodefaults -display none -monitor none -nic none \
        -serial file:console -no-reboot -kernel "guest/boot/vmlinuz-$version" -initrd initramfs.gz \
        -append "console=ttyS0 quiet panic=1 random.trust_cpu=on ghost_pin=$1 ghost_force_reset=$reset" \
        -drive "if=none,id=d0,file=$2-data.img,format=raw" -device virtio-blk-pci,drive=d0,serial=data \
        -drive "if=none,id=d1,file=$2-receipt.img,format=raw" -device virtio-blk-pci,drive=d1,serial=receipt \
        </dev/null || rc=$?
    row=$(tr -d '\r' <console | grep -aE '^GHOST_(COMPLETE|RESET) ' || true)
    if (( rc != 0 )) || ! [[ $row =~ ^$label\ ([0-9a-f]{64})\ ([0-9a-f]{64})$ ]]; then
        stage=$(tr -d '\r' <console | grep -aE '^GHOST_(STAGE|RESULT) [a-z_]{1,48}$' | tail -2 || true)
        fail "Guest failed (QEMU exit $rc). Last stage: ${stage:-kernel or init}."
    fi
    boot_id=${BASH_REMATCH[1]}
    receipt_hash=${BASH_REMATCH[2]}
    rm -- console
}

check_journals() {
    local volume features state
    for volume in data receipt; do
        features=$(dumpe2fs -h "$1-$volume.img" | grep '^Filesystem features:')
        [[ " $features " == *' has_journal '* ]] || fail 'Missing ext4 journal.'
        state=clean
        if [[ " $features " == *' needs_recovery '* ]]; then state=dirty; fi
        [[ $state == "$2" ]] || fail "Unexpected $volume journal state ($state)."
    done
    echo "Both ext4 journals checked ($2)."
}

for scenario in clean forced; do
    echo "Booting offline Ubuntu kernel $version for $scenario restart."
    check_journals "$scenario" clean
    boot_guest prepare "$scenario"
    first=$boot_id
    pin=$receipt_hash
    if [[ $scenario == forced ]]; then
        check_journals forced dirty
    else
        check_journals clean clean
    fi
    echo 'Same-boot verification refused. Booting a fresh guest against the same disks.'
    boot_guest "$pin" "$scenario"
    [[ $first != "$boot_id" && $pin == "$receipt_hash" ]] || fail 'Boot identity or receipt mismatch.'
    check_journals "$scenario" clean
    echo "Verified $scenario restart, incorrect receipt pin rejected and synthetic marker removed."
done
echo '{"synthetic":true,"guest_boot_change":true,"unclean_guest_restart":true,"production_storage_qualified":false,"worker_started":false,"release_authorized":false,"release":"BLOCKED"}'
