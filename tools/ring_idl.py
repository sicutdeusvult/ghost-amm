#!/usr/bin/env python3
"""Read revision 7 GHOST instruction or account data, including non-Borsh tails.

Examples from the repository root
    python3 tools/ring_idl.py instruction 01
    python3 tools/ring_idl.py account --file account-data.bin

Inputs are raw data only. Public keys, proofs and opaque bytes are shown as hex.
This checks framing only. It does not validate transaction accounts, ownership,
slot freshness, pool-specific bodies, cryptographic proofs or program identity.
"""
import argparse
import json
from pathlib import Path
import unicodedata

ROOT = Path(__file__).resolve().parents[1]
IDL = json.loads((ROOT / "deployments/mainnet/metadata/idl.json").read_text())
INSTRUCTIONS = {bytes(i["discriminator"]): i for i in IDL["instructions"]}
ACCOUNTS = {bytes(a["discriminator"]): a["name"] for a in IDL["accounts"]}
TYPES = {t["name"]: t["type"]["fields"] for t in IDL["types"]}
SIZES = {"u8": 1, "u16": 2, "u64": 8, "pubkey": 32}


def width(typ):
    if isinstance(typ, dict) and typ["array"][0] == "u8":
        return typ["array"][1]
    return SIZES[typ]


def require(condition, message):
    if not condition:
        raise ValueError(message)


def fields(layout, data):
    values = {}
    for field in layout:
        name, typ = field["name"], field["type"]
        size = width(typ)
        require(len(data) >= size, "truncated field " + name)
        raw, data = data[:size], data[size:]
        values[name] = (int.from_bytes(raw, "little")
                        if typ in ("u8", "u16", "u64") else raw.hex())
    return values, data


def decode_text(values, data=None):
    """Instruction text is packed. Market text is stored in fixed-size slots."""
    for name, low, high in (("name", 1, 32), ("symbol", 1, 10), ("link", 0, 200)):
        n = values[name + "Length"]
        require(low <= n <= high, "invalid length for " + name)
        if data is None:
            raw = bytes.fromhex(values[name + "Bytes"])[:n]
        else:
            require(len(data) >= n, "truncated " + name)
            raw, data = data[:n], data[n:]
        text = raw.decode("utf-8")
        require(all(unicodedata.category(c) != "Cc" for c in text), "control character")
        if name == "symbol":
            require(all(65 <= b <= 90 or 48 <= b <= 57 for b in raw), "invalid symbol")
        values[name] = text
    require(not data, "unexpected metadata suffix")


def instruction(data):
    layout = INSTRUCTIONS.get(data[:1])
    require(layout is not None, "missing or unknown selector")
    tag = data[0]
    values, tail = fields(layout["args"], data[1:])
    if tag in (2, 3):
        require(values["poolTag"] == {2: 18, 3: 19}[tag] and tail, "invalid pool envelope")
        values["poolBody"] = tail.hex()
    elif tag == 4:
        require(values["feeBps"] in (200, 300, 400), "invalid fee tier")
        decode_text(values, tail)
    elif tag == 5:
        length = values["payloadLength"]
        require(256 < length <= 2048 and len(tail) <= min(900, length), "invalid stage size")
        values["initialBytes"] = tail.hex()
    elif tag == 6:
        require(1 <= len(tail) <= 900 and values["offset"] + len(tail) <= 2048,
                "invalid stage write")
        values["chunk"] = tail.hex()
    elif tag in (24, 25):
        require(1 <= len(tail) <= 1792, "invalid inline pool body length")
        values["poolBody"] = tail.hex()
    else:
        require(not tail, "unexpected instruction suffix")
    if tag in (8, 24):
        require(values["phaseAfter"] <= 1, "invalid phase")
        require(0 <= values["lastSlot"] - values["firstSlot"] <= 32, "invalid slot window")
    return {"instruction": layout["name"], "args": values}


def account(data):
    name = ACCOUNTS.get(data[:8])
    require(name is not None, "missing or unknown account magic")
    values, tail = fields(TYPES[name], data[8:])
    if name == "Market":
        require(not tail, "unexpected market suffix")
        decode_text(values)
    elif name == "Stage":
        written = values["written"]
        require(256 < len(tail) == values["payloadLength"] <= 2048 and written <= len(tail),
                "invalid stage size")
        values["writtenBytes"] = tail[:written].hex()
    return {"account": name, "fields": values}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("kind", choices=("instruction", "account"))
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("hex", nargs="?")
    group.add_argument("--file", type=Path)
    args = parser.parse_args()
    try:
        raw = args.file.read_bytes() if args.file else bytes.fromhex(args.hex)
        print(json.dumps((account if args.kind == "account" else instruction)(raw), indent=2))
    except (ValueError, OSError) as exc:
        parser.error(str(exc))
