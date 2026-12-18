#!/usr/bin/env python3
"""Regenerate the public GHOST ring source for the deployment at slot 477906333.

Uses the V70 source transformations only. Does not execute a shell, compile, sign,
deploy, read a wallet, rerun the gates or verify the origin of the proving setup.
The result must be compiled and compared with the public program separately.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
PROGRAM = "DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp"
BINARY = "a4f1387c6364806454d7d2c6eb2044e10693f0e4c4beafa50c830481f162beee"
CRATE = "586ea6741991290671566cd7125ed73a27028b0a81b6a5db63522fdee3d89e6d"
CONSTANTS = "7afdf5c220d2adb265a4429b775425674c1859dd2e5ee6d19c518f7e61e11315"
SOURCES = {
    "program/Cargo.toml": "93ec78f001ea741de2d11153e7af10d7407653cafdf9532bb1b8ee35cc7648d4",
    "program/Cargo.lock": "2a00ed52408ded7428fd99de8aafe10ca03cdbd8cb8418ec8c4120cd2679ab3c",
    "program/src/lib.rs": "98787b8f7db53dcd5522ae16f5b073f79db00ab81623c4688c6130e878ae94cc",
    "verifier/Cargo.toml": "89bf25000643e0e3adc435db855f4f64a2ffa1e822d7176a8b54266d61c3affd",
    "verifier/src/lib.rs": "065ba480a3b0f633eb81c7e8e380eae59ddd7c316bace39ef269fa1d5a0a74d8",
}
# Pin the two Python fragments separately. Never run the surrounding shell gate.
FRAGMENTS = {
    "V70_SOURCE": "bba6339c310dfa0e842b3396fb6a569912010cd42702d83b697def473bd655ab",
    "V70_YOURS": "2abcd89cad5e57b3cc95deb4d5cc70fa586c8b9823906c0f312641de55d4da0f",
}
# File offsets in .rodata for this exact digest only. Each verification key
# contains the 448-byte prefix, then (public inputs + 1) G1 points.
KEYS = {
    "market": (1432, 33, "e2df50c988e3ee892c72a4e235866a59999fcb4d2e917725a4b1c9670a82413f"),
    "refund": (4056, 6, "7f9be863e2d4749cf7650779c44ecb40d556a280ed9ee3727a95204a70d61130"),
}


def checked(data, digest, label):
    if hashlib.sha256(data).hexdigest() != digest:
        raise ValueError(f"SHA-256 mismatch for {label}")
    return data


def transform(tag, *args):
    gate = ROOT / "gates/launchpad/ghost-launchpad-v70-a-launchpads-shape.sh"
    pattern = rf"<<'{tag}'[^\n]*\n(.*?)\n{tag}\n".encode()
    blocks = re.findall(pattern, gate.read_bytes(), re.S)
    if len(blocks) != 1:
        raise ValueError(f"missing or duplicate gate fragment {tag}")
    body = checked(blocks[0] + b"\n", FRAGMENTS[tag], tag)
    subprocess.run([sys.executable, "-I", "-S", "-", *args], input=body, check=True)


def get_constants(path):
    data = json.loads(path.read_bytes())
    # Keep only the public fields the compiler uses, even for an operator export.
    values = {k: data[k] for k in ("program", "id", "ringField", "platform")}
    raw = (json.dumps(values, indent=2) + "\n").encode()
    return checked(raw, CONSTANTS, "mainnet program ID, ring and platform")


def generate(args):
    out = args.out.resolve()
    if out.exists() or args.out.is_symlink():
        raise ValueError("choose a fresh output directory")
    binary = checked(args.program.read_bytes(), BINARY, "mainnet program file")
    values = get_constants(args.inputs / "constants.json")
    crate = checked(args.crate.read_bytes(), CRATE, "spr-hasher 0.8.0")
    src = ROOT / "engine"
    with tempfile.TemporaryDirectory(dir=out.parent) as temp:
        dest = Path(temp) / "stage"
        for name, digest in SOURCES.items():
            raw = checked((src / name).read_bytes(), digest, name)
            (dest / name).parent.mkdir(parents=True, exist_ok=True)
            (dest / name).write_bytes(raw)
        for name, (start, n, digest) in KEYS.items():
            rel = f"verifier/{name}.verifying_key.solana.bin"
            key = checked(binary[start:start + 448 + (n + 1) * 64], digest, name)
            if binary.count(key) != 1 or key == (src / rel).read_bytes():
                raise ValueError(f"duplicate or seeded {name} key")
            if (args.inputs / rel).exists() and key != (args.inputs / rel).read_bytes():
                raise ValueError(f"export differs for {name}")
            (dest / rel).write_bytes(key)
        # Reuse the gate's checked code, including its exact crate patch. The
        # marker single-party is from the deployment record, not from the ELF.
        constants = dest / "constants.json"
        constants.write_bytes(values)
        archive = Path(temp) / "spr-hasher-0.8.0.crate"
        archive.write_bytes(crate)
        transform("V70_SOURCE", dest, "single-party")
        transform("V70_YOURS", dest, archive, constants, PROGRAM, "yes", src, dest)
        # Give solana-verify exactly one matching library in this repository.
        # Both manifest variants produce the original ELF without changing Rust.
        manifest = dest / "program/Cargo.toml"
        before = manifest.read_text(encoding="ascii")
        after = before.replace('name = "ghost_atomic_cpi_gate"', 'name = "ghost_ring_mainnet"')
        if after == before:
            raise ValueError("unexpected gate library name")
        after += '\n[package.metadata.solana]\ntools-version = "v1.54"\n'
        after += '\n[workspace.metadata.cli]\nsolana = "4.3.0"\n'
        manifest.write_text(after, encoding="ascii")
        (dest / "program.sha256").write_text(f"{BINARY}  ghost_ring_mainnet.so\n", encoding="ascii")
        dest.rename(out)
    print(f"Generated {out}. Build and compare all executable bytes before claiming a match.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--program", required=True, type=Path, help="94,840-byte mainnet program dump")
    parser.add_argument("--inputs", type=Path, default=ROOT / "deployments/mainnet",
                        help="directory with constants.json and optional public verifier files")
    parser.add_argument("--crate", required=True, type=Path, help="spr-hasher-0.8.0.crate")
    parser.add_argument("--out", required=True, type=Path, help="new directory under an existing parent")
    args = parser.parse_args()
    try:
        generate(args)
    except (ValueError, KeyError, TypeError, OSError, subprocess.CalledProcessError) as err:
        parser.exit(1, f"Generation stopped. {err}\n")


if __name__ == "__main__":
    main()
