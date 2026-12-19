#!/usr/bin/env python3
"""One-shot, read-only Ghost deployment and ring monitor. No signing or activation."""

from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
from pathlib import Path
import sys
import time
import urllib.request

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
import check_mainnet as chain
import check_pool_release as pool

HOSTS = ("api.mainnet-beta.solana.com", "solana-rpc.publicnode.com")
METHODS = ("getGenesisHash", "getSlot", "getMultipleAccounts", "getBlockTime")
# Checked against launchpad/ops/engine-preflight.ts and SPR 0.10 ProtocolConfig.
CONFIG = "EienwBSpsbAetT3RAAMzVA9rB5RHgCF7yTH7FFST6AK5"
GOVERNANCE = "Dhf62DbddAc2uDNqnz13W8Z1MpF5MVJ8dvh3Uvhif7Tr"
MIN_SLOT = 483_370_713
MAX_SPREAD = 64
MAX_ADVANCE = 128
MAX_AGE = 120
MAX_FUTURE = 20
MAX_BODY = 1_048_576


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args):
        raise ValueError("redirect")


def _unique(items):
    result = dict(items)
    chain.require(len(result) == len(items), "duplicate field")
    return result


def _invalid(_):
    raise ValueError("invalid number")


def _read(host, method, params):
    chain.require(host in HOSTS and method in METHODS, "request refused")
    body = json.dumps(dict(id=1, jsonrpc="2.0", method=method, params=params)).encode("ascii")
    req = urllib.request.Request("https://" + host + "/", data=body,
                                 headers={"Content-Type": "application/json"})
    with urllib.request.build_opener(NoRedirect()).open(req, timeout=12) as result:
        chain.require(result.status == 200 and result.geturl() == req.full_url, "HTTP error")
        raw = result.read(MAX_BODY + 1)
    chain.require(len(raw) <= MAX_BODY, "large response")
    obj = json.loads(raw.decode("utf-8"), object_pairs_hook=_unique,
                     parse_constant=_invalid, parse_float=_invalid)
    chain.require(type(obj) is dict and obj.get("jsonrpc") == "2.0"
                  and type(obj.get("id")) is int and obj["id"] == 1
                  and "error" not in obj and "result" in obj, "RPC error")
    return obj["result"]


def _validate(records):
    # All six accounts come from a single finalized bank at each provider.
    chain.require(type(records) is list and len(records) == 6, "incomplete bank")
    _, flags = chain.validate(records[:3])
    program = chain.account(records[3], chain.LOADER, True, 36)
    data = chain.account(records[4], chain.LOADER, False, 45 + pool.SIZE)
    chain.require(program[:4] == (2).to_bytes(4, "little") and chain.b58(program[4:]) == pool.DATA
                  and data[:4] == (3).to_bytes(4, "little")
                  and int.from_bytes(data[4:12], "little") == pool.DEPLOYED
                  and data[12] == 1 and chain.b58(data[13:45]) == pool.AUTHORITY,
                  "pool loader mismatch")
    image = data[45:]
    chain.require(hashlib.sha256(image).hexdigest() == pool.SHA and len(pool.KEYS) == 4,
                  "pool image mismatch")
    pool.check_key_records(image)
    config = chain.account(records[5], chain.POOL, False, 166)
    chain.require(config[0] == 3 and chain.b58(config[97:129]) == GOVERNANCE
                  and config[162:164] == bytes([0, 1]), "governance or policy changed")
    return flags


def _sample(host):
    # Keep errors local. Never emit account bytes, exception text or response bodies.
    stage = "genesis"
    try:
        chain.require(_read(host, "getGenesisHash", []) == chain.GENESIS, stage)
        stage = "head"
        head = _read(host, "getSlot", [dict(commitment="finalized")])
        chain.require(type(head) is int and MIN_SLOT <= head < 2**64, stage)
        stage = "snapshot"
        keys = [chain.PROGRAM, chain.DATA, chain.RING, chain.POOL, pool.DATA, CONFIG]
        bank = _read(host, "getMultipleAccounts", [
            keys, dict(encoding="base64", commitment="finalized", minContextSlot=head)])
        slot = bank["context"]["slot"]
        chain.require(type(slot) is int and head <= slot <= min(head + MAX_ADVANCE, 2**64 - 1), stage)
        stage = "identity"
        flags = _validate(bank["value"])
        stage = "timestamp"
        stamp = _read(host, "getBlockTime", [slot])
        chain.require(type(stamp) is int and 0 < stamp < 2**63, stage)
        return dict(head=head, slot=slot, block_time=stamp), flags
    except Exception:
        return dict(error=stage), None


def _report(now, views, flags=None, error=None):
    if flags is None:
        flags = dict(activated=None, paused=None, authority_rail=None)
        state = "unknown"
    elif flags["authority_rail"]:
        state = "unexpected_authority_rail"
    elif flags["paused"]:
        state = "paused"
    else:
        state = "active" if flags["activated"] else "pending"
    return dict(schema=1, checked_at=now, profile=pool.SNAPSHOT, healthy=error is None,
                providers=views, error=error, state=state, **flags,
                release="BLOCKED", release_authorized=False)


def observe():
    """Healthy means agreement on recent pinned state. It never authorizes release."""
    started = time.monotonic()
    with ThreadPoolExecutor(max_workers=2) as workers:
        (a, flags), (b, other) = workers.map(_sample, HOSTS)
    now = int(time.time())
    views = dict(zip(HOSTS, (a, b)))
    if flags is None or other is None:
        return _report(now, views, error="provider_check_failed")
    if (time.monotonic() - started > 60
            or any(not -MAX_FUTURE <= now - item["block_time"] <= MAX_AGE for item in (a, b))):
        return _report(now, views, error="stale_or_clock_skew")
    if (abs(a["head"] - b["head"]) > MAX_SPREAD or abs(a["slot"] - b["slot"]) > MAX_SPREAD
            or abs(a["block_time"] - b["block_time"]) > 45):
        return _report(now, views, error="provider_lag")
    if flags != other:
        return _report(now, views, error="ring_disagreement")
    return _report(now, views, flags)


def main():
    if len(sys.argv) != 1:
        result = _report(int(time.time()), {}, error="no_arguments_allowed")
    else:
        try:
            result = observe()
        except Exception:
            result = _report(int(time.time()), {}, error="monitor_unavailable")
    print(json.dumps(result, sort_keys=True, separators=(",", ":")))
    return 0 if result["healthy"] else 2


if __name__ == "__main__":
    sys.exit(main())
