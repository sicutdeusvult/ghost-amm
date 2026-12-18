#!/usr/bin/env python3
"""Exercise both verifier crates offline without writing to pinned source trees."""
import os
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory
import tomllib


HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]


def packages(lock):
    with lock.open("rb") as file:
        rows = tomllib.load(file)["package"]
    return {(p["name"], p["version"], p.get("source"), p.get("checksum")) for p in rows}


def check(source, setup, tmp):
    print(f"Testing {source.relative_to(ROOT)}/verifier ({setup})", flush=True)
    crate = tmp / setup
    (crate / "src").mkdir(parents=True)
    for name in ("Cargo.toml", "src/lib.rs", "market.verifying_key.solana.bin",
                 "refund.verifying_key.solana.bin"):
        shutil.copyfile(source / "verifier" / name, crate / name)
    (crate / "tests").mkdir()
    shutil.copyfile(HERE / "verifier_native.rs", crate / "tests/verifier_native.rs")
    shutil.copytree(HERE / "arithmetic-square", crate / "tests/arithmetic-square")
    lock = source / "program/Cargo.lock"
    shutil.copyfile(lock, crate / "Cargo.lock")
    env = dict(os.environ, GHOST_TEST_SETUP=setup)
    env.setdefault("CARGO_TARGET_DIR", str(tmp / "target"))
    # Standalone verifier crates have no lockfile. Let Cargo remove unused
    # program dependencies from a copy, then disallow any new package identity.
    subprocess.run(["cargo", "metadata", "--offline", "--format-version=1"],
                   cwd=crate, env=env, stdout=subprocess.DEVNULL, check=True)
    if packages(crate / "Cargo.lock") - packages(lock):
        raise SystemExit("Verifier dependencies diverged from program/Cargo.lock")
    subprocess.run(["cargo", "test", "--release", "--frozen", "--test", "verifier_native"],
                   cwd=crate, env=env, check=True)


if __name__ == "__main__":
    with TemporaryDirectory(prefix="ghost-proof-") as work:
        check(ROOT / "engine", "seeded", Path(work))
        check(ROOT / "deployments/mainnet", "single-party", Path(work))
