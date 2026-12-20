"""Check three existing blank mounts. Only --prepare creates the two worker layouts."""
import argparse
import fcntl
import hashlib
import json
import os
from pathlib import Path
import pwd
import re
import stat
import subprocess
import sys
import uuid

ROOT = Path(__file__).absolute().parents[3]
OPS = ROOT / "ops/settlement"
KIT = ("guard.py", "host_volume.py", "prepare_storage.py", "qualify_volume.py",
       "storage_monitor.py", "runtime/host_check.py")
FLAGS = ("--state-uuid", "--vault-uuid", "--signer-uuid")
DEV = Path("/dev")
RESULT = dict(release="BLOCKED", production_storage_qualified=False,
              release_authorized=False, worker_started=False)


def require(ok):
    if not ok:
        raise ValueError("existing host check refused")


def trusted(path):
    for parent in reversed(path.parents):
        info = parent.lstat()
        require(stat.S_ISDIR(info.st_mode) and info.st_uid == 0 and not info.st_mode & 0o022)
    info = path.lstat()
    require(stat.S_ISREG(info.st_mode) and info.st_nlink == 1
            and info.st_uid == 0 and not info.st_mode & 0o022)
    return path.read_bytes()


def modules():
    # The administrator independently verifies and installs the checkout first.
    manifest = trusted(ROOT / "docs/review.sha256").decode("ascii").splitlines()
    for path in [Path(__file__).absolute(), *(OPS / name for name in KIT)]:
        expected = "  " + str(path.relative_to(ROOT))
        digest = hashlib.sha256(trusted(path)).hexdigest()
        require([line for line in manifest if line.endswith(expected)] == [digest + expected])
    sys.path[:0] = [str(OPS), str(OPS / "runtime")]
    import host_check
    import host_volume
    return host_check, host_volume


def run(cmd, **kwargs):
    return subprocess.run(cmd, check=True, timeout=60, stdin=subprocess.DEVNULL,
                          capture_output=True, text=True, cwd="/", env={"LC_ALL": "C"},
                          **kwargs).stdout


def device(directory, pin, number):
    # Only resolve the one expected root-owned udev symlink. Open its direct
    # block node without following any further links. Probe without a cache.
    with directory(DEV / "disk/by-uuid") as aliases:
        alias = os.stat(pin, dir_fd=aliases, follow_symlinks=False)
        require(stat.S_ISLNK(alias.st_mode) and alias.st_uid == 0)
        target = os.readlink(pin, dir_fd=aliases)
    match = re.fullmatch(r"(?:\.\./\.\./|/dev/)([a-zA-Z0-9][a-zA-Z0-9_.-]*)", target)
    require(match)
    name = match[1]
    with directory(DEV) as devices:
        node = os.stat(name, dir_fd=devices, follow_symlinks=False)
        require(stat.S_ISBLK(node.st_mode) and node.st_rdev == number)
        fd = os.open(name, os.O_RDONLY | os.O_NONBLOCK | os.O_NOFOLLOW, dir_fd=devices)
        try:
            opened = os.fstat(fd)
            require(os.path.samestat(node, opened) and opened.st_rdev == number)
            actual = run(["/usr/sbin/blkid", "-p", "-s", "UUID", "-o", "value",
                          f"/proc/self/fd/{fd}"], pass_fds=(fd,))
            require(actual.strip() == pin)
        finally:
            os.close(fd)
    return DEV / name


def private(fd, uid):
    info = os.fstat(fd)
    require(stat.S_ISDIR(info.st_mode) and info.st_uid == uid and stat.S_IMODE(info.st_mode) == 0o700)
    space = os.fstatvfs(fd)
    require(not space.f_flag & os.ST_RDONLY and space.f_bavail > 0 and space.f_favail > 0)
    return info


def journal_blank(guard, fd, uid):
    entries = os.listdir(fd)
    if entries:
        require(entries == ["lost+found"])
        lost = os.open("lost+found", guard.DIR, dir_fd=fd)
        try:
            private(lost, uid)
            require(guard.mount_id(lost) == guard.mount_id(fd) and not os.listdir(lost))
        finally:
            os.close(lost)


def pair(worker, paths, devices, pins, prepare):
    cmd = ["/usr/bin/python3", "-I", "-B", "-S", str(OPS / "prepare_storage.py"),
           "pair", "--min-free-bytes", str(1 << 30)]
    for i, flag in enumerate(("--source", "--target")):
        cmd.extend([flag, str(paths[i]), flag + "-device", str(devices[i]),
                    flag + "-id", pins[i].replace("-", "")])
    if prepare:
        cmd.append("--prepare")
    response = run(cmd, user=worker.pw_uid, group=worker.pw_gid, extra_groups=(), umask=0o077)
    expected = "pair_prepared" if prepare else "pair_checked"
    require(json.loads(response) == dict(RESULT, result=expected))
    return expected


def check(pins, prepare=False):
    require(type(prepare) is bool and len(pins) == len(set(pins)) == 3)
    for pin in pins:
        value = uuid.UUID(pin)
        require(value.int and str(value) == pin)
    kernel = os.uname()
    require(os.geteuid() == 0 and kernel.sysname == "Linux" and kernel.machine == "x86_64"
            and tuple(map(int, kernel.release.split(".")[:2])) >= (6, 8))
    host, volume = modules()
    worker, signer = (pwd.getpwnam(name) for name in ("ghost", "ghost-signer"))
    require(worker.pw_uid != signer.pw_uid and min(worker.pw_uid, worker.pw_gid,
                                                  signer.pw_uid, signer.pw_gid) > 0)
    require(host._swap() == "disabled" and host._scratch(worker.pw_uid) == "private_tmpfs")
    paths = (host.STATE, host.VAULT, host.JOURNAL)

    def inspect(locked):
        devices, numbers, mids = [], set(), []
        for path, account, pin in zip(paths, (worker, worker, signer), pins, strict=True):
            with volume.directory(path) as fd:
                mids.append(volume.guard.verify_mount(path, fd))
                info = private(fd, account.pw_uid)
                if path == host.JOURNAL:
                    require(os.path.samestat(info, os.fstat(locked))
                            and volume.guard.mount_id(locked) == mids[-1])
                    journal_blank(volume.guard, fd, signer.pw_uid)
                require(info.st_dev not in numbers)
                numbers.add(info.st_dev)
                devices.append(device(volume.directory, pin, info.st_dev))
        return devices, numbers, mids

    # The pair initializer holds both worker locks and checks both empty
    # layouts before writing either one. Hold the third lock across that child.
    with volume.directory(host.JOURNAL) as journal:
        fcntl.flock(journal, fcntl.LOCK_EX | fcntl.LOCK_NB)
        before = inspect(journal)
        result = pair(worker, paths, before[0], pins, prepare)
        require(inspect(journal) == before)
        return result


class Parser(argparse.ArgumentParser):
    def error(self, message):
        raise ValueError("invalid arguments")


def main(argv):
    parser = Parser(description=__doc__, allow_abbrev=False)
    for flag in FLAGS:
        parser.add_argument(flag, required=True)
    parser.add_argument("--prepare", action="store_true")
    try:
        args = parser.parse_args(argv)
        require(len(argv) == 6 + int(args.prepare))
        result = check((args.state_uuid, args.vault_uuid, args.signer_uuid), args.prepare)
    except Exception:
        # Never echo device names, account details, paths, UUIDs or raw errors.
        result = "refused"
    print(json.dumps(dict(RESULT, result=result, signer_started=False)))
    return 2 if result == "refused" else 0


if __name__ == "__main__":
    os.umask(0o077)
    sys.exit(main(sys.argv[1:]))
