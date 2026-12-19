#!/usr/bin/env python3
"""Attribute gnark warnings to individual archived SPR keys on isolated loopback.

Use after the ordinary four-key smoke test. This is diagnostic only. It never
rewrites key metadata, selects a different verifier or approves a release.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import runpy
import socket
import subprocess
import sys
import tempfile
import time
from types import SimpleNamespace


SMOKE = "9c434c8e11df56eb466d791ca2c274e4b4c47bcf5f635143372d681f316b84b6"
CHECKER = "f278576486078d05329f5396fdd4d195150a0326949c0873904dfe4a35ff680d"
WARNING = b"gnark version (binary) mismatch"
VERSION = rb"0\.\d{1,2}\.\d{1,3}"
LIMIT = 2 ** 20


def need(ok, message):
    if not ok:
        raise SystemExit(message)


def verified(path, pin):
    need(path.is_file() and not path.is_symlink() and
         hashlib.sha256(path.read_bytes()).hexdigest() == pin, "Review helper mismatch.")
    return runpy.run_path(str(path))


def versions(data):
    # Only emit numeric version markers, never path names, messages or environment.
    return sorted({v.decode() for v in re.findall(
        rb"(?<![0-9.])v?(" + VERSION + rb")(?![0-9.])", data)})


def build_version(data):
    # Go build info: dep TAB path TAB version TAB checksum. No strings(1) or
    # Go installation required. Missing/ambiguous data remains unknown.
    hits = re.findall(rb"\ndep\tgithub\.com/consensys/gnark\tv(" + VERSION + rb")\t", data)
    return hits[0].decode() if len(hits) == 1 else None


def summary(data):
    need(len(data) <= LIMIT, "Unexpected prover log size.")
    clean = re.sub(rb"\x1b\[[0-9;]*m", b"", data)
    loaded = re.findall(rb"Successfully preloaded all keys[^\n]*?\bcount=(\d+)\b", clean)
    need(loaded == [b"1"], "Expected exactly one preloaded key.")
    warnings = [line for line in clean.splitlines() if WARNING in line]
    def diagnostic_field(field):
        # gnark CheckSerializationHeader emits binary and object as named
        # fields. Never guess which is which from sorted version numbers.
        values = {v.decode() for line in warnings for v in re.findall(
            rb'(?:^|[ ,{])"?' + field + rb'"?[:=] *"?v?(' + VERSION + rb')(?=[" ,}]|$)', line)}
        return next(iter(values)) if len(values) == 1 else None
    return dict(mismatch=bool(warnings), warning_count=len(warnings),
                reported_binary=diagnostic_field(b"binary"), reported_object=diagnostic_field(b"object"),
                warning_versions=versions(b"\n".join(warnings)))


def selector(name):
    family, inputs, outputs = name.removesuffix(".key").rsplit("_", 2)
    return ":".join([family.replace("_", "-"), inputs, outputs])


def preload(audit, name):
    # Each invocation can see just one named key in its keys directory.
    keydir = Path("/tmp") / name.removesuffix(".key")
    keydir.mkdir()
    (keydir / name).symlink_to(Path("/spr/keys") / name)
    cmd = ["/spr/prover", "start", "--auto-download=false",
           "--keys-dir", str(keydir) + "/", "--serve", name.removesuffix(".key"),
           "--preload-circuits", selector(name),
           "--prover-address", "127.0.0.1:3001", "--metrics-address", "127.0.0.1:9998"]
    with tempfile.TemporaryFile(dir="/tmp") as log:
        proc = subprocess.Popen(cmd, stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT)
        try:
            until = time.monotonic() + 100
            while time.monotonic() < until:
                need(proc.poll() is None, "Single-key prover stopped during startup.")
                try:
                    audit["prover_get"]("/ready")
                    audit["prover_get"]("/health")
                    data = os.pread(log.fileno(), LIMIT + 1, 0)
                    if b"Successfully preloaded all keys" in data:
                        result = summary(data)
                        need(proc.poll() is None, "Single-key prover exited unexpectedly.")
                        return result
                except audit["FAILURES"]:
                    pass
                time.sleep(0.25)
            raise SystemExit("Single-key preload timed out.")
        finally:
            if proc.poll() is None:
                proc.terminate()
                try:
                    proc.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    proc.kill()
                    proc.wait()


def inspect_inventory(root, audit):
    args = SimpleNamespace(spr_dir=root, spr_only=True, check_prover=False)
    need(audit["inventory"](args)["inventory_ok"], "Archived SPR inventory mismatch.")
    binary = build_version((root / "prover").read_bytes())
    rows = {}
    for name in audit["KEYS"]:
        row = preload(audit, name)
        # A marker is corroboration only. The prover emission determines mismatch.
        row["key_version_markers"] = versions((root / "keys" / name).read_bytes())
        rows[name] = row
    affected = sum(row["mismatch"] for row in rows.values())
    declared = {row["reported_binary"] for row in rows.values() if row["mismatch"]}
    if binary:
        declared.add(binary)
    binary = next(iter(declared)) if len(declared) == 1 and None not in declared else None
    corroborated = bool(binary) and all(
        len(row["key_version_markers"]) == 1 and
        (row["key_version_markers"][0] != binary) == row["mismatch"] and
        (not row["mismatch"] or row["reported_object"] == row["key_version_markers"][0])
        for row in rows.values())
    return dict(gnark_binary=binary, keys=rows, mismatched_keys=affected,
                markers_explain_warnings=corroborated,
                gnark_version_warning=bool(affected), release="BLOCKED")


def inside():
    need({name for _, name in socket.if_nameindex()} == {"lo"} and
         not Path("/home").exists() and not Path("/mnt").exists(), "Unexpected sandbox.")
    root = Path("/spr")
    return inspect_inventory(root, verified(root / "check.py", CHECKER))


def diagnose(root):
    """Use only the six public binaries and checker staged by fresh.stage_spr."""
    root = Path(root).absolute()
    need(root.resolve() == root and root.is_dir() and os.geteuid() != 0,
         "Use an ordinary Linux user and a staged public directory.")
    cmd = ["/usr/bin/bwrap", "--unshare-all", "--die-with-parent", "--new-session"]
    for folder in ("/usr", "/bin", "/lib", "/lib64"):
        cmd += ["--ro-bind", folder, folder]
    cmd += ["--dev", "/dev", "--proc", "/proc", "--tmpfs", "/tmp", "--chdir", "/tmp",
            "--ro-bind", root, "/spr", "--ro-bind", Path(__file__).resolve(), "/gnark.py",
            "--", "/usr/bin/python3", "-I", "-B", "-c",
            "import runpy,json;print(json.dumps(runpy.run_path('/gnark.py')['inside']()))"]
    result = subprocess.run(cmd, env=dict(PATH="/usr/bin:/bin", HOME="/tmp", GOMAXPROCS="2"),
                            stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, timeout=480)
    need(result.returncode == 0, "Isolated gnark diagnostic stopped.")
    report = json.loads(result.stdout)
    print(json.dumps(report, indent=2), flush=True)
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--search", required=True, type=Path)
    search = parser.parse_args().search.absolute()
    need(os.geteuid() != 0 and search.is_dir() and search == search.resolve()
         and search != Path("/"), "Choose a directory without symlinks as an ordinary Linux user.")
    os.umask(0o077)
    helper = verified(Path("tools/prover_smoke.py"), SMOKE)
    with tempfile.TemporaryDirectory(dir=Path.home()) as tmp:
        helper["stage"](search, Path(tmp))
        diagnose(tmp)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, subprocess.TimeoutExpired) as exc:
        sys.exit("Local gnark diagnostic stopped: " + type(exc).__name__)
