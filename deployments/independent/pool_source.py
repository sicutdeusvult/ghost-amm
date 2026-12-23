"""Stage the pinned shielded pool for an isolated deployment. Public inputs only."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess

from solders.pubkey import Pubkey

UPSTREAM = "f328bb498463527664f7bc6455f6d4f69dbdbf56"
ORIGINAL = Pubkey.from_string("ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW")
LOADER = Pubkey.from_string("BPFLoaderUpgradeab1e11111111111111111111111")
RESERVED = {
    Pubkey.default(), ORIGINAL, LOADER, Pubkey.from_bytes(bytes([84]) * 32),
    Pubkey.from_string("DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp"),
    Pubkey.from_string("TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA"),
    Pubkey.from_string("regy3WAeRXMYuMYxr5iK3Bf9Arr3PcxGxyzAddbiqDQ"),
}
INTERFACE = Path("program-libs/interface/src/lib.rs")
PROGRAM = Path("programs/shielded-pool/src/lib.rs")
ATTESTER = INTERFACE.with_name("attester.rs")
SDK_DIGESTS = {
    "821c5b8b81119986b1f6d359f00a7081730db3875cff84d8cf8bb0ed970d9542",  # 0.10.0
    "10523b68ea6794a6d74adc8e52749c26282ede6c12cd94e68ffa0436ed6de03c",  # 0.11.0
}
PROJECT = "https://github.com/sicutdeusvult/ghost-amm"
MODIFIED = "// Modified by GHOST for an independent shielded pool. See the upstream Apache-2.0 license.\n"
# DER SubjectPublicKeyInfo header for a 65-byte uncompressed secp256k1 point.
SPKI = bytes.fromhex("3056301006072a8648ce3d020106052b8104000a03420004")


def digest(data):
    return hashlib.sha256(data).hexdigest()


def addresses(pool: Pubkey):
    if pool in RESERVED or not pool.is_on_curve():
        raise ValueError("Expected a fresh program public key")
    cpi, cpi_bump = Pubkey.find_program_address([b"cpi_authority"], pool)
    sol, sol_bump = Pubkey.find_program_address([b"sol_interface", b"\0"], pool)
    return {
        "program": str(pool), "cpi_authority": str(cpi), "cpi_bump": cpi_bump,
        "sol_interface": str(sol), "sol_bump": sol_bump,
        # Upstream derives both dynamically from the new program ID.
        "protocol_config": str(Pubkey.find_program_address([b"protocol_config"], pool)[0]),
        "program_data": str(Pubkey.find_program_address([bytes(pool)], LOADER)[0]),
    }


def replace_once(text, old, new):
    if text.count(old) != 1:
        raise ValueError("Unexpected upstream source shape")
    return text.replace(old, new)


def rebind(path_to_spr_interface_src_lib_rs: Path, pool: Pubkey):
    """Update a disposable copy of the exact 0.10.0 or 0.11.0 Rust interface."""
    path = path_to_spr_interface_src_lib_rs
    if path.is_symlink() or not path.is_file() or path.stat().st_nlink != 1:
        raise ValueError("Expected a private interface copy")
    raw = path.read_bytes()
    if digest(raw) not in SDK_DIGESTS:
        raise ValueError("Unexpected spr-interface source")
    a = addresses(pool)
    text = raw.decode()
    for before, after in (
        (str(ORIGINAL), a["program"]),
        ("CaM8DbtJ2mSecgaHYo9xeT7VSKq7AnaqEUm5p7e5LW4a", a["cpi_authority"]),
        ("CiNmas621VuyofiDSrEPfTXHKrdZuB6jMKECyNiMpLXE", a["sol_interface"]),
        ("SHIELDED_POOL_CPI_AUTHORITY_BUMP: u8 = 250;", f"SHIELDED_POOL_CPI_AUTHORITY_BUMP: u8 = {a['cpi_bump']};"),
        ("SOL_INTERFACE_BUMP: u8 = 248;", f"SOL_INTERFACE_BUMP: u8 = {a['sol_bump']};"),
    ):
        text = replace_once(text, before, after)
    path.write_text(MODIFIED + text)


def public_attester(value):
    if not re.fullmatch("[0-9a-f]{128}", value):
        raise ValueError("Expected the lowercase 64-byte attester public key (x || y)")
    key = bytes.fromhex(value)
    # SHA-256 of upstream's production, devnet and publicly known test keys.
    if digest(key) in {
        "098ab922195c3829c812324db06338bc7ddd948686667ab425768eba7da95ec7",
        "4f3b7fb24e8ea503e5ac0e50a95291062724777ea72246c4829d8c0115eddf1b",
        "644836561c828fcff090613433a32dcd3b6f473b318085ffbb858950c7f531ad",
    }:
        raise ValueError("Require a distinct attester, excluding upstream, devnet and public test keys")
    check = subprocess.run(["openssl", "pkey", "-pubin", "-inform", "DER", "-pubcheck", "-noout"],
                           input=SPKI + key, capture_output=True)
    if check.returncode:
        raise ValueError("Invalid secp256k1 public key")
    return key


def bind_attester(path, key):
    # Keep upstream's mutually exclusive feature selection and its signature verifier.
    raw = path.read_bytes()
    if digest(raw) != "9ef8d0fd738d947ec97ddc6e079ffb04a9fa4a79836ba1750fc8ec7326ffdb10":
        raise ValueError("Unexpected attester source")
    text = raw.decode()
    blocks = re.findall(r"pub const ATTESTER: \[u8; 64\] = \[\n([^\]]+)\];", text)
    if len(blocks) != 3:
        raise ValueError("Unexpected attester selection")
    text = replace_once(text, blocks[0], "    " + ", ".join(f"0x{v:02x}" for v in key) + ",\n")
    text = replace_once(text, "/// The key the mainnet prover signs with, read from its attested enclave under\n"
                        "/// the signed mainnet policy (`xtask tee-check`).",
                        "/// Independent deployment's public attester for non-ring proofs.")
    path.write_text(MODIFIED + text)


def stage(upstream, pool, dest, attester):
    addresses(pool)
    key = public_attester(attester)
    git = ["git", "--no-replace-objects", "-C", str(upstream)]
    if subprocess.check_output(git + ["rev-parse", "HEAD"], text=True).strip() != UPSTREAM:
        raise ValueError("Unexpected privacy-rings revision")
    # Export only committed files. Never copy a local .git, ignored keys or build cache.
    dest.mkdir(mode=0o700)
    archive = subprocess.check_output(git + ["archive", "--format=tar", UPSTREAM])
    subprocess.run(["tar", "-xf", "-", "--no-same-owner", "-C", str(dest)], input=archive, check=True)
    rebind(dest / INTERFACE, pool)
    bind_attester(dest / ATTESTER, key)
    path = dest / PROGRAM
    text = path.read_text()
    for old, new in (
        (str(ORIGINAL), str(pool)),
        ("Solana Privacy Rings Shielded Pool", "GHOST independent shielded pool"),
        ("https://github.com/helius-labs/privacy-rings", PROJECT),
        ("email:privacydisclosures@helius.xyz", "link:" + PROJECT + "/security/advisories/new"),
        ("Please report security vulnerabilities privately to privacydisclosures@helius.xyz.",
         PROJECT + "/security/policy"),
    ):
        text = replace_once(text, old, new)
    path.write_text(MODIFIED + text)


def records(image, name):
    start = b"=======BEGIN " + name + b" V1=======\0"
    end = b"=======END " + name + b" V1=======\0"
    values = re.findall(re.escape(start) + b"(.*?)" + re.escape(end), image, re.S)
    if not values or image.count(start) != len(values) or image.count(end) != len(values):
        raise ValueError("Missing or incomplete SBF metadata")
    return sorted(values)


def verify_setups(image):
    # Sorted metadata from the 134 spr-interface and two spr-tree setup records
    # at UPSTREAM. This also pins every insecure_test_setup field to false.
    setups = records(image, b"GROTH16 VK SETUP")
    if len(setups) != 136 or digest(b"".join(setups)) != "7accc86190042152da6adfaa791a8b90d713397a844e0967ba118e06f79cd2a6":
        raise ValueError("Unexpected verifying key setup")


def verify_features(image):
    features = records(image, b"SPR CIRCUIT FEATURE")
    # First record pins confidential-eddsa enabled and all its proving-key hashes.
    if (digest(features[0]) != "71f24205ab230284c0fe10bd6e8ea92bc66ffb17eeaa68b8b1115813669cc678"
            or features[1:] != [b"name\0public-withdraw\0enabled\0false\0",
                                b"name\0unattested-proofs\0enabled\0false\0"]):
        raise ValueError("Unexpected SBF feature flags")


def collect(src, pool, dest, attester, binary):
    a = addresses(pool)
    key = public_attester(attester)
    if binary.is_symlink() or not binary.is_file() or binary.stat().st_size > 1_000_000:
        raise ValueError("Expected the compiled pool")
    image = binary.read_bytes()
    if (not image.startswith(b"\x7fELF\x02\x01\x01") or image[16:20] != b"\x03\x00\xf7\x00"
            or image[48:52] != b"\x03\0\0\0"):
        raise ValueError("Expected an SBF v3 ELF")
    marker = b"spr-attester-v1\0"
    if (image.count(marker) != 1 or marker + key not in image or bytes(pool) not in image
            or bytes(ORIGINAL) in image or PROJECT.encode() not in image):
        raise ValueError("Independent pool identity mismatch")
    verify_setups(image)
    verify_features(image)
    dest.mkdir(mode=0o700)
    for name in ("LICENSE", "THIRD_PARTY_NOTICES"):
        (dest / name).write_bytes((src / name).read_bytes())
    report = dict(a, upstream=UPSTREAM, attester=attester, sha256=digest(image),
                  release="BLOCKED", setup_records=136, unattested_proofs=False, public_withdraw=False,
                  modified={str(p): digest((src / p).read_bytes()) for p in (PROGRAM, INTERFACE, ATTESTER)})
    (dest / "pool.json").write_text(json.dumps(report, indent=2, sort_keys=True) + "\n")
    (dest / "pool.so").write_bytes(image)
    print(f"Independent pool candidate, {len(image)} bytes, SHA-256 {digest(image)}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("upstream", type=Path)
    parser.add_argument("pool", type=Pubkey.from_string)
    parser.add_argument("dest", type=Path)
    parser.add_argument("attester")
    parser.add_argument("--collect", type=Path, help="Collect SBF from the isolated build")
    args = parser.parse_args()
    if args.collect:
        collect(args.upstream, args.pool, args.dest, args.attester, args.collect)
    else:
        stage(args.upstream, args.pool, args.dest, args.attester)
