"""Private subprocess of check.sh --loopback. Send only generated test requests."""
import http.client
import json
import os
from pathlib import Path
import socket
import subprocess
import sys
import tempfile
import time

TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))
import prover_smoke
from settlement_inputs import (FAILURES, KEYS, POOL, PROVER, digest, plain,
                               prover_get, prover_pins, read, require)

NAMES = sorted(key.removesuffix(".key") for key in KEYS)


def health(payload):
    report = json.loads(payload)
    require(report["status"] == "ok" and isinstance(report["keys"], list)
            and sorted(report["keys"]) == NAMES)


def post(name, data):
    require(name in NAMES and 0 < len(data) <= 1 << 20)
    # No redirect, proxy, fallback URL, credentials or automatic retries.
    client = http.client.HTTPConnection("127.0.0.1", 3001, timeout=120)
    try:
        client.request("POST", "/prove/" + name, data,
                       {"Content-Type": "application/json", "X-Sync": "true"})
        response = client.getresponse()
        require(response.status == 200)
        body = response.read(8193)
        require(0 < len(body) <= 8192)
        return body  # Strict JSON decoding and proof checks run outside this sandbox.
    finally:
        client.close()


def isolated():
    require({n for _, n in socket.if_nameindex()} == {"lo"})
    require(not Path("/home").exists() and not Path("/mnt").exists())
    for port in (3001, 9998):
        with socket.socket() as test:
            test.bind(("127.0.0.1", port))
    for file, pin in {"prover": PROVER, "spp.so": POOL, **{"keys/" + k: v for k, v in KEYS.items()}}.items():
        require(digest(Path("/spr") / file) == pin)
    cmd = ["/spr/prover", "start", "--auto-download=false", "--keys-dir", "/spr/keys/",
           "--prover-address", "127.0.0.1:3001", "--metrics-address", "127.0.0.1:9998",
           "--preload-circuits", prover_smoke.PRELOAD]
    for name in NAMES:
        cmd.extend(["--serve", name])
    with tempfile.TemporaryFile(dir="/tmp") as log:
        proc = subprocess.Popen(cmd, stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT)
        try:
            until = time.monotonic() + 120
            while time.monotonic() < until:
                require(proc.poll() is None)
                try:
                    prover_get("/ready")
                    loaded, warning = prover_smoke.log_checks(os.pread(log.fileno(), 1 << 20, 0))
                    if loaded:
                        break
                except FAILURES:
                    pass
                time.sleep(0.25)
            else:
                raise TimeoutError()
            print(f"Pinned local prover ready. gnark version warning = {warning}", file=sys.stderr)
            health(prover_get("/health"))
            require(prover_pins(prover_get("/proving-keys")))
            for name in NAMES:
                require(proc.poll() is None)
                data = read(Path("/inputs") / (name + ".key.request")).encode("ascii")
                print("Local synthetic proof request", name, file=sys.stderr, flush=True)
                body = post(name, data)
                with (Path("/out") / (name + ".key.json")).open("xb") as f:
                    f.write(body)
            health(prover_get("/health"))
            require(proc.poll() is None)
        finally:
            if proc.poll() is None:
                proc.terminate()
                try:
                    proc.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    proc.kill()
                    proc.wait()


def run(keys):
    require(os.geteuid() != 0 and keys.is_absolute() and keys.name == "keys")
    cwd = Path.cwd()
    out = cwd / "loopback"
    out.mkdir(mode=0o700)
    cmd = ["/usr/bin/bwrap", "--unshare-all", "--die-with-parent", "--new-session"]
    for path in ("/usr", "/bin", "/lib", "/lib64"):
        cmd += ["--ro-bind", path, path]
    for name in ("prover_loopback.py", "prover_smoke.py", "settlement_inputs.py"):
        cmd += ["--ro-bind", str(plain(TOOLS / name)), "/tools/" + name]
    for name in ("prover", "spp.so", *("keys/" + n for n in KEYS)):
        cmd += ["--ro-bind", str(plain(keys.parent / name)), "/spr/" + name]
    for key in KEYS:
        name = key + ".request"
        cmd += ["--ro-bind", str(plain(cwd / "inputs" / name)), "/inputs/" + name]
    cmd += ["--dev", "/dev", "--proc", "/proc", "--tmpfs", "/tmp", "--chdir", "/tmp",
            "--bind", str(out), "/out", "--", "/usr/bin/python3", "-I", "-B", "-c",
            "import runpy; runpy.run_path('/tools/prover_loopback.py')['isolated']()"]
    subprocess.run(cmd, check=True, timeout=660, stdin=subprocess.DEVNULL,
                   env={"PATH": "/usr/bin:/bin", "HOME": "/tmp", "GOMAXPROCS": "4"})


if __name__ == "__main__":
    os.umask(0o077)
    try:
        require(len(sys.argv) == 2)
        run(Path(sys.argv[1]))
    except (OSError, ValueError, subprocess.SubprocessError):
        sys.exit("Local proof collection incomplete. Release remains blocked.")
