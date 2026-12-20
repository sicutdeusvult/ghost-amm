"""Fresh EC2 first boot only. Never reuse this on retained or recovered volumes."""
import json
import os
from pathlib import Path
import pwd
import re
import stat
import subprocess
import sys
import time
import uuid

MOUNTS = ("/srv/ghost-state", "/srv/ghost-vault", "/var/lib/ghost-fee-signer")
OPTIONS = "rw,nodev,nosuid,noexec"


def require(condition, reason):
    if not condition:
        raise RuntimeError(reason)


def run(*args, **kwargs):
    return subprocess.run(args, check=True, stdin=subprocess.DEVNULL, capture_output=True,
                          text=True, **kwargs).stdout


def inventory():
    fields = "NAME,SERIAL,MODEL,TYPE,SIZE,RO,MOUNTPOINTS,MAJ:MIN"
    return json.loads(run("/usr/bin/lsblk", "--json", "--bytes", "-o", fields))["blockdevices"]


def resolve(rows, volume, size):
    matches = [r for r in rows if (r["serial"] or "").strip() in (volume, volume.replace("-", ""))]
    if not matches:
        return None
    require(len(matches) == 1, "duplicate serial")
    r = matches[0]
    require(re.fullmatch(r"nvme[0-9]+n1", r["name"])
            and r["model"].strip() == "Amazon Elastic Block Store" and r["type"] == "disk"
            and not r["ro"] and r["size"] == size and not r.get("children")
            and not any(r["mountpoints"]), "unexpected EBS device")
    return "/dev/" + r["name"], os.makedev(*map(int, r["maj:min"].split(":")))


def discover(ids, gib):
    require(len(ids) == len(set(ids)) == 3 and all(re.fullmatch(r"vol-[0-9a-f]{17}", i) for i in ids)
            and gib in (16, 32, 64, 128), "stack inputs")
    sizes = [n << 30 for n in (gib, gib, 4)]
    for _ in range(150):
        rows = inventory()
        found = [resolve(rows, i, size) for i, size in zip(ids, sizes)]
        if all(found):
            require(len({n for path, n in found}) == len(ids), "aliased devices")
            return [dict(ebs=i, bytes=size, device=dev, number=num, mount=mount,
                         uuid=str(uuid.uuid4()))
                    for i, size, (dev, num), mount in zip(ids, sizes, found, MOUNTS)]
        time.sleep(2)
    raise RuntimeError("volume attachment timeout")


def pin(disk):
    require(resolve(inventory(), disk["ebs"], disk["bytes"]) == (disk["device"], disk["number"]),
            "device changed")


def blank(stream, size):
    zeros = bytes(4 << 20)
    for remaining in range(size, 0, -len(zeros)):
        require(stream.read(min(len(zeros), remaining)) == zeros[:remaining], "nonblank or short read")
    require(not stream.read(1), "unexpected length")


def check(disk):
    pin(disk)
    fd = os.open(disk["device"], os.O_RDONLY | os.O_EXCL | os.O_NOFOLLOW)
    with os.fdopen(fd, "rb", buffering=0) as stream:
        info = os.fstat(fd)
        require(stat.S_ISBLK(info.st_mode) and info.st_rdev == disk["number"], "wrong node")
        blank(stream, disk["bytes"])


def initialize(disk, account):
    node, mount = disk["device"], Path(disk["mount"])
    pin(disk)
    fd = os.open(node, os.O_RDONLY | os.O_NOFOLLOW)
    try:
        info = os.fstat(fd)
        require(stat.S_ISBLK(info.st_mode) and info.st_rdev == disk["number"], "device replaced")
        pin(disk)
        run("/usr/sbin/mkfs.ext4", "-q", "-U", disk["uuid"], f"/proc/self/fd/{fd}", pass_fds=(fd,))
    finally:
        os.close(fd)
    pin(disk)
    run("/usr/bin/mount", "-t", "ext4", "-o", OPTIONS, node, mount)
    require(mount.stat().st_dev == disk["number"] and os.path.ismount(mount)
            and {p.name for p in mount.iterdir()} == {"lost+found"}, "wrong mount")
    for path in (mount / "lost+found", mount):
        path.chmod(0o700)
        os.chown(path, account.pw_uid, account.pw_gid)


def prepare(disks):
    args = ["/usr/sbin/runuser", "-u", "ghost", "--", "/usr/bin/python3", "-I", "-B",
            "/opt/ghost-bootstrap/prepare_storage.py", "pair", "--prepare", "--min-free-bytes", "1073741824"]
    for role, d in zip(("--source", "--target"), disks[:2]):
        args += [role, d["mount"], role + "-device", d["device"], role + "-id", d["uuid"].replace("-", "")]
    result = json.loads(run(*args))
    require(result["result"] == "pair_prepared" and result["release"] == "BLOCKED", "pair refused")
    return result


def setup(disks):
    # Check every byte on every device before writing the first filesystem.
    for d in disks:
        check(d)
    for d in disks:
        Path(d["mount"]).mkdir(mode=0o700)
    for name in ("ghost", "ghost-signer"):
        run("/usr/sbin/useradd", "--system", "--user-group", "--no-create-home",
            "--shell", "/usr/sbin/nologin", name)
    for d in disks:
        initialize(d, pwd.getpwnam("ghost-signer" if d == disks[2] else "ghost"))
    result = prepare(disks)
    with open("/etc/fstab", "a") as out:
        for d in disks:
            out.write(f'\nUUID={d["uuid"]} {d["mount"]} ext4 {OPTIONS},nofail 0 2\n')
        out.flush()
        os.fsync(out.fileno())
    with open("/etc/tmpfiles.d/ghost.conf", "x") as out:
        out.write("d /run/ghost-fee-signer 2750 ghost-signer ghost -\n"
                  "d /run/ghost-proof 0700 ghost ghost -\n"
                  "d /run/ghost-signer-secrets 0700 ghost-signer ghost-signer -\n"
                  "d /run/ghost-worker-secrets 0700 ghost ghost -\n")
    run("/usr/bin/systemd-tmpfiles", "--create", "/etc/tmpfiles.d/ghost.conf")
    run("/usr/bin/systemctl", "daemon-reload")
    with open("/root/ghost-inventory.json", "x") as out:
        json.dump({"volumes": disks, "preparation": result}, out, indent=2)
        out.flush()
        os.fsync(out.fileno())


if __name__ == "__main__":
    os.umask(0o077)
    require(os.geteuid() == 0 and len(sys.argv) == 5, "invalid invocation")
    kernel = os.uname()
    require(kernel.machine == "x86_64" and tuple(map(int, kernel.release.split(".")[:2])) >= (6, 8),
            "unsupported kernel")
    require(len(Path("/proc/swaps").read_text().splitlines()) == 1, "swap enabled")
    setup(discover(sys.argv[1:4], int(sys.argv[4])))
