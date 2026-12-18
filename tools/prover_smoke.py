#!/usr/bin/env python3
"""Check the historic SPR prover on private Linux loopback. Run from the repo root."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import runpy
import socket
import stat
import subprocess
import sys
import tempfile
import time
from types import SimpleNamespace

CHECKER = "f278576486078d05329f5396fdd4d195150a0326949c0873904dfe4a35ff680d"
BINARIES = {"prover", "prover-server", "prover-linux-x64-cli-v0.10.0"}
SKIP = {".git", ".ssh", ".gnupg", ".rustup", "node_modules", "wallets"}
PRELOAD = "transfer-eddsa-ring:1:2,transfer-ring:1:2,transfer-ring:2:4,transfer-ring:3:4"


def copy_match(audit, src, target, expected):
    """Keep the original file descriptor open. Never execute a file from the search tree."""
    audit["plain"](src)
    with os.fdopen(os.open(src, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK), "rb") as stream:
        info = os.fstat(stream.fileno())
        if not stat.S_ISREG(info.st_mode) or not 0 < info.st_size <= 90_000_000:
            return False
        data = stream.read(info.st_size + 1)
    if len(data) != info.st_size or hashlib.sha256(data).hexdigest() != expected:
        return False
    with target.open("xb") as out:
        out.write(data)
    return True


def stage(search, dest):
    """Only copy the six known public files. Recheck the copies inside the sandbox."""
    checker = Path("tools/settlement_inputs.py")
    if checker.is_symlink() or not checker.is_file():
        raise SystemExit("Run from the review checkout root.")
    raw = checker.read_bytes()
    if hashlib.sha256(raw).hexdigest() != CHECKER:
        raise SystemExit("Inventory checker digest mismatch.")
    script = dest / "check.py"
    script.write_bytes(raw)
    audit = runpy.run_path(str(script))
    pins = dict(audit["KEYS"], prover=audit["PROVER"])
    pins["spp.so"] = audit["POOL"]
    (dest / "keys").mkdir()
    for base, dirs, files in os.walk(search, followlinks=False):
        dirs[:] = [d for d in dirs if d not in SKIP and Path(base) / d != dest]
        for name in sorted(set(files) & (BINARIES | pins.keys())):
            key = "prover" if name in BINARIES else name
            if key not in pins:
                continue
            src = Path(base) / name
            target = dest / "keys" / key if key in audit["KEYS"] else dest / key
            try:
                if not copy_match(audit, src, target, pins[key]):
                    continue
            except (OSError, ValueError):
                if target.exists():
                    raise
                continue
            if audit["digest"](target) != pins.pop(key):
                raise SystemExit("Staged copy digest mismatch.")
            target.chmod(0o500 if key == "prover" else 0o400)
        if not pins:
            return
    raise SystemExit("Missing or mismatched public files: " + ", ".join(sorted(pins)))


def log_checks(data):
    clean = re.sub(rb"\x1b\[[0-9;]*m", b"", data)
    loaded = re.search(rb"Successfully preloaded all keys[^\n]*\bcount=4\b", clean)
    return bool(loaded), b"gnark version (binary) mismatch" in clean


def smoke(root, log):
    audit = runpy.run_path(str(root / "check.py"))
    args = SimpleNamespace(spr_dir=root, spr_only=True, check_prover=False)
    if not audit["inventory"](args)["inventory_ok"]:
        raise SystemExit("Staged SPR inventory failed.")
    command = [str(root / "prover"), "start", "--auto-download=false",
               "--keys-dir", str(root / "keys") + "/",
               "--prover-address", "127.0.0.1:3001", "--metrics-address", "127.0.0.1:9998"]
    for key in audit["KEYS"]:
        command += ["--serve", key[:-4]]
    command += ["--preload-circuits", PRELOAD]
    with log.open("wb") as stream:
        child = subprocess.Popen(command, stdout=stream, stderr=subprocess.STDOUT,
                                 stdin=subprocess.DEVNULL)
    try:
        until = time.monotonic() + 120
        while time.monotonic() < until:
            if child.poll() is not None:
                raise SystemExit("Prover stopped during startup.")
            try:
                audit["prover_get"]("/ready")
                if log_checks(log.read_bytes())[0]:
                    break
            except audit["FAILURES"]:
                pass
            time.sleep(0.5)
        else:
            raise SystemExit("Timed out waiting for /ready and four preloaded keys.")
        args.check_prover = True
        report = audit["inventory"](args)
        if child.poll() is not None:
            raise SystemExit("Prover stopped during inventory.")
        loaded, warning = log_checks(log.read_bytes())
        return dict(prover_ready=True, four_keys_preloaded=loaded,
                    gnark_version_warning=warning, **report["checks"],
                    inventory_ok=report["inventory_ok"] and loaded,
                    failed_or_unchecked=report["failed_or_unchecked"],
                    gates_executed=False, release="BLOCKED")
    finally:
        if child.poll() is None:
            child.terminate()
            try:
                child.wait(timeout=5)
            except subprocess.TimeoutExpired:
                child.kill()
                child.wait()


def inside():
    if {name for _, name in socket.if_nameindex()} != {"lo"}:
        raise SystemExit("Unexpected network interface.")
    for port in (3001, 9998):
        with socket.socket() as test:
            test.bind(("127.0.0.1", port))
    if Path("/home").exists() or Path("/mnt/c").exists():
        raise SystemExit("Unexpected mount.")
    if not Path("/spr").exists():
        print("Private loopback ready")
        return
    result = smoke(Path("/spr"), Path("/tmp/prover.log"))
    print(json.dumps(result, indent=2))
    if not result["inventory_ok"]:
        raise SystemExit(2)


def sandbox(dest=None):
    cmd = ["/usr/bin/bwrap", "--unshare-all", "--die-with-parent", "--new-session"]
    for system in ("/usr", "/bin", "/lib", "/lib64"):
        cmd += ["--ro-bind", system, system]
    cmd += ["--dev", "/dev", "--proc", "/proc", "--tmpfs", "/tmp", "--chdir", "/tmp",
            "--ro-bind", str(Path(__file__).resolve()), "/test.py"]
    if dest is not None:
        cmd += ["--ro-bind", str(dest), "/spr"]
    cmd += ["--", "/usr/bin/python3", "-I", "-B", "-c",
            "import runpy; runpy.run_path('/test.py')['inside']()"]
    env = dict(PATH="/usr/bin:/bin", HOME="/tmp", GOMAXPROCS="2")
    return subprocess.run(cmd, env=env, stdin=subprocess.DEVNULL, timeout=160).returncode


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--probe", action="store_true", help="Test sandbox and loopback only")
    mode.add_argument("--search", type=Path, help="Find matching public artifacts under this directory")
    args = parser.parse_args()
    if os.geteuid() == 0 or not os.access("/usr/bin/bwrap", os.X_OK):
        raise SystemExit("Use an ordinary Linux user with Bubblewrap installed.")
    os.umask(0o077)
    if args.probe:
        return sandbox()
    search = args.search.absolute()
    if not search.is_dir() or search != search.resolve() or search == Path("/"):
        raise SystemExit("Choose an existing directory without symlinks.")
    with tempfile.TemporaryDirectory(dir=Path.home()) as tmp:
        print("Checking public SPR files...", flush=True)
        stage(search, Path(tmp))
        print("Six hashes matched. Starting private loopback test...", flush=True)
        return sandbox(Path(tmp))


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, subprocess.TimeoutExpired) as exc:
        sys.exit("Local check stopped: " + type(exc).__name__)
