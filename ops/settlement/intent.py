"""One offline settlement intent. No signing, sending, automatic retries or clearing."""
from contextlib import contextmanager
from dataclasses import dataclass, fields
import hashlib
import json
import os
import re

import guard
from guard import require

FILE = "submission.pending"
LIMIT = 1024


def digest32(value):
    return type(value) is str and bool(re.fullmatch("[0-9a-f]{64}", value)) and value != "0"*64


def u64(value):
    return type(value) is int and 0 < value < 2**64


@dataclass(frozen=True, repr=False)
class Intent:
    """Only public identifiers, signature, digest and slot bounds. No wire data."""
    genesis: str
    program: str
    market: str
    signature: str
    wire_sha256: str
    first_slot: int
    last_slot: int

    def __post_init__(self):
        require(all(map(digest32, (self.genesis, self.program, self.market, self.wire_sha256)))
                and len({self.genesis, self.program, self.market}) == 3, "invalid_identity")
        require(type(self.signature) is str and re.fullmatch("[0-9a-f]{128}", self.signature)
                and self.signature != "0"*128, "invalid_signature")
        require(u64(self.first_slot) and u64(self.last_slot)
                and 0 <= self.last_slot - self.first_slot <= 32, "invalid_slot_window")


def encode(intent, volume_id):
    require(type(intent) is Intent, "intent_type")
    intent.__post_init__()
    require(type(volume_id) is str and re.fullmatch("[0-9a-f]{32}", volume_id), "volume_id")
    public = {field.name: getattr(intent, field.name) for field in fields(Intent)}
    payload = json.dumps(dict(schema=1, volume=volume_id, intent=public), sort_keys=True,
                         separators=(",", ":")).encode("ascii")
    return payload + b"\n" + hashlib.sha256(payload).hexdigest().encode("ascii") + b"\n"


def read(base, volume_id):
    fd = os.open(FILE, guard.READ, dir_fd=base)
    try:
        info = guard.owned(fd, False)
        require(guard.mount_id(fd) == guard.mount_id(base)
                and 0 < info.st_size <= LIMIT, "intent_storage")
        record = os.read(fd, LIMIT + 1)
        require(len(record) == info.st_size, "intent_length")
    finally:
        os.close(fd)
    try:
        intent = Intent(**json.loads(record.split(b"\n", 1)[0].decode("ascii"))["intent"])
    except (ValueError, KeyError, TypeError, RecursionError):
        raise guard.Hold("intent_encoding") from None
    # Exact canonical comparison rejects duplicate fields, unknown fields,
    # noncanonical values, altered volume IDs, checksum changes and torn writes.
    require(encode(intent, volume_id) == record, "intent_integrity")
    return intent


@contextmanager
def reserve_submission(mount, volume_id, minimum_bytes, mode, intent):
    """Yield the lock only after both files and their directory are durable."""
    data = encode(intent, volume_id)
    with guard._checked(mount, volume_id, minimum_bytes, mode) as (lock, base):
        guard.write_synced(base, guard.PENDING, guard.BARRIER)
        guard.write_synced(base, FILE, data)
        require(read(base, volume_id) == intent, "intent_readback")
        yield lock


@dataclass(frozen=True, repr=False)
class Observation:
    """Trusted adapter input. Source IDs must come from separate configured readers."""
    source: str
    genesis: str
    program: str
    market: str
    signature: str
    wire_sha256: str
    status: str
    slot: int
    finalized: bool


def review(mount, volume_id, a, b):
    """Cold inspection under lock. All outcomes require a human reconciliation."""
    with guard._volume(mount, volume_id, review=True) as (_, base, _):
        require(set(os.listdir(base)) == {"volume-id", "work", guard.PENDING, FILE},
                "incomplete_reservation")
        item = read(base, volume_id)
        for obs in (a, b):
            require(type(obs) is Observation and digest32(obs.source)
                    and type(obs.finalized) is bool and u64(obs.slot)
                    and type(obs.status) is str
                    and obs.status in ("success", "failed", "absent"), "invalid_observation")
            for name in ("genesis", "program", "market", "signature"):
                value = getattr(obs, name)
                require(type(value) is str and value == getattr(item, name), "different_request")
            require(type(obs.wire_sha256) is str and
                    obs.wire_sha256 == ("" if obs.status == "absent" else item.wire_sha256),
                    "different_wire")
        require(a.source != b.source, "duplicate_reader")
        if not (a.finalized and b.finalized) or a.status != b.status:
            return "hold_unresolved"
        if a.status == "absent":
            # A finalized head past the market slot window is not proof of
            # non-inclusion, nor the blockhash's last valid block height.
            return ("hold_absent_past_window" if min(a.slot, b.slot) > item.last_slot
                    else "hold_unresolved")
        if a.slot != b.slot or not item.first_slot <= a.slot <= item.last_slot:
            return "hold_unresolved"
        return "hold_finalized_" + a.status
