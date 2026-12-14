#!/usr/bin/env python3
"""Read the finalized GHOST deployment, optionally matching a local binary. No signing."""
import argparse
import base64
import hashlib
import json
import os
from pathlib import Path
import urllib.request

PROGRAM = "DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp"
DATA = "rDmHkhC7e5rW75fEQVU3iayG2mZBJRHKkSDMKTK563Y"
LOADER = "BPFLoaderUpgradeab1e11111111111111111111111"
AUTHORITY = "4SzSXhgfpshaubUusMSNu6ePP7Ysmi9yDyeMN37vjgr7"
RING = "FpgJWBu2xjZSFKgTU3hSE6Wjt3HFjNuLbULo6KV3f8AJ"
POOL = "ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW"
GENESIS = "5eykt4UsFv8P8NJdTREpY1vzqKqZKvdpKuc147dw2N9d"
FILE_HASH = "a4f1387c6364806454d7d2c6eb2044e10693f0e4c4beafa50c830481f162beee"
VERIFY_HASH = "9924742a072212f68970f6863806c02e03cd4f0b406f5796f623147412623479"
REPORTS = "https://api.github.com/repos/sicutdeusvult/ghost-amm/private-vulnerability-reporting"


def require(ok, why):
    if not ok:
        raise ValueError(why)


def b58(raw):
    alphabet = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
    n = int.from_bytes(raw, "big")
    result = ""
    while n:
        n, i = divmod(n, 58)
        result = alphabet[i] + result
    return "1" * (len(raw) - len(raw.lstrip(b"\0"))) + result


def rpc(method, params):
    url = os.environ.get("GHOST_RPC_URL") or "https://api.mainnet-beta.solana.com"
    require(url.startswith("https://"), "Use a trusted HTTPS mainnet RPC endpoint.")
    body = json.dumps(dict(id=1, jsonrpc="2.0", method=method, params=params)).encode()
    try:
        req = urllib.request.Request(url, body, {"Content-Type": "application/json"})
        with urllib.request.urlopen(req, timeout=30) as resp:
            reply = json.load(resp)
        require(reply["id"] == 1 and "error" not in reply, "RPC error")
        return reply["result"]
    except Exception:
        raise ValueError("RPC read failed for " + method + ". Check connectivity and rate limits.") from None


def account(record, owner, executable, length):
    require(record and record["owner"] == owner and record["executable"] is executable,
            "Missing account or unexpected owner/executable flag.")
    encoded, encoding = record["data"]
    require(encoding == "base64", "Unexpected encoding.")
    raw = base64.b64decode(encoded, validate=True)
    require(len(raw) == length, "Account length changed.")
    return raw


def validate(records, signer=None):
    program, program_data, registration = records
    a = account(program, LOADER, True, 36)
    require(a[:4] == b"\x02\0\0\0" and b58(a[4:]) == DATA, "ProgramData link changed.")
    d = account(program_data, LOADER, False, 45 + 94840)
    require(d[:4] == b"\x03\0\0\0" and int.from_bytes(d[4:12], "little") == 477906333,
            "Unexpected loader state or deployment slot.")
    require(d[12] == 1 and b58(d[13:45]) == AUTHORITY, "Upgrade authority changed.")
    require(signer is None or signer == AUTHORITY, "Signer differs from the upgrade authority.")
    elf = d[45:]
    require(hashlib.sha256(elf).hexdigest() == FILE_HASH, "Deployed bytes changed.")
    require(hashlib.sha256(elf.rstrip(b"\0")).hexdigest() == VERIFY_HASH, "Program hash changed.")
    r = account(registration, POOL, False, 69)
    require(r[:33] == b"\x04" + bytes(32) and b58(r[33:65]) == PROGRAM and r[68] == 253,
            "Unexpected ring registration.")
    require(all(v in (0, 1) for v in r[65:68]), "Invalid ring flags.")
    return elf, dict(zip(("authority_rail", "paused", "activated"), map(bool, r[65:68])))


def check_reporting():
    try:
        req = urllib.request.Request(REPORTS, headers={"Accept": "application/vnd.github+json",
                                                       "User-Agent": "ghost-amm-release"})
        with urllib.request.urlopen(req, timeout=20) as r:
            enabled = json.load(r)["enabled"]
    except Exception:
        raise ValueError("Could not confirm GitHub private vulnerability reporting.") from None
    require(enabled is True, "Enable GitHub private vulnerability reporting before publishing security.")
    print("GitHub private vulnerability reporting enabled.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--authority", help="expected signer public address only")
    parser.add_argument("--local", type=Path, help="compare every byte of this program file")
    parser.add_argument("--dump", type=Path, help="save a checked program file at a new path")
    parser.add_argument("--require-reporting", action="store_true", help="check the security contact")
    args = parser.parse_args()
    try:
        require(rpc("getGenesisHash", []) == GENESIS, "Wrong network.")
        result = rpc("getMultipleAccounts", [[PROGRAM, DATA, RING],
                     {"encoding": "base64", "commitment": "finalized"}])
        elf, flags = validate(result["value"], args.authority)
        print(f"Finalized mainnet slot {result['context']['slot']}  program {PROGRAM}")
        print(f"Deployment slot 477906333  authority {AUTHORITY}")
        print("Ring", json.dumps(flags))
        print(f"Full SHA-256 ({len(elf)} bytes)  {FILE_HASH}\nSolana Verify hash  {VERIFY_HASH}")
        if args.local:
            require(args.local.read_bytes() == elf, "Local build differs from mainnet.")
            print("Local build matches every deployed byte.")
        if args.require_reporting:
            check_reporting()
        if args.dump:
            with args.dump.open("xb") as f:
                f.write(elf)
    except (ValueError, KeyError, TypeError, OSError) as exc:
        parser.exit(1, f"Check stopped. {exc}\n")


if __name__ == "__main__":
    main()
