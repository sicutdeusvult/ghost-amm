"""Private child of interop/proofs/check.sh. No wallet, signer or RPC."""
import json
import os
from pathlib import Path
import subprocess
import sys

HERE = Path(__file__).resolve().parent


def run(mode):
    host = Path(subprocess.check_output(
        [sys.executable, "-I", "-B", HERE.parent / "runtime/stage.py", Path.cwd() / "stage"],
        text=True).strip())
    build = subprocess.run(
        ["cargo", "test", "--frozen", "--release", "--manifest-path", host / "Cargo.toml",
         "--bin", "ghost-service", "--no-run", "--message-format=json"],
        check=True, stdout=subprocess.PIPE)
    binary, = [v["executable"] for v in map(json.loads, build.stdout.splitlines())
               if v.get("reason") == "compiler-artifact" and v["target"]["name"] == "ghost-service"
               and v["profile"]["test"] and v.get("executable")]
    env = {"GHOST_SYNTHETIC_INPUTS": str(Path.cwd() / "inputs")}
    test = "replay_four"
    if mode == "--rust-hosted-v1":
        test = "submit_four"
        env["GHOST_SYNTHETIC_SUBMIT"] = "helius-v1-four"
        for key in ("HTTPS_PROXY", "SSL_CERT_FILE"):
            if key in os.environ:
                env[key] = os.environ[key]
    result = subprocess.run(
        [binary, "--ignored", "--exact", f"helius::transport::synthetic::{test}", "--nocapture"],
        env=env, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        timeout=480)
    sys.stdout.buffer.write(result.stdout)
    if result.returncode or b"test result: ok. 1 passed;" not in result.stdout:
        raise ValueError("incomplete test run")


if __name__ == "__main__":
    try:
        if len(sys.argv) != 2 or sys.argv[1] not in ("--rust-replay", "--rust-hosted-v1"):
            raise ValueError("expected fixture mode")
        run(sys.argv[1])
    except (OSError, ValueError, KeyError, subprocess.SubprocessError):
        sys.exit("Synthetic Rust verification incomplete. Check for prior dispatches before repeating.")
