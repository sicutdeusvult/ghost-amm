"""Offline synthetic reservation while the candidate worker is stopped.

An independent rehearsal controller supplies the pinned genesis, market,
review digest, preceding limits snapshot hash and finalized file inventory.
Never build these trusted inputs from an incoming request or auto-refresh
them from the disk being checked. Every failure is a hold. A charge never
authorizes a send. No signing material, worker invocation or network path.
"""
from contextlib import ExitStack, contextmanager
from dataclasses import dataclass
import fcntl
import hashlib
import json
import os
from pathlib import Path

import guard
from guard import Hold, require
from intent import digest32, u64
import limits


_MAINNET = "5eykt4UsFv8P8NJdTREpY1vzqKqZKvdpKuc147dw2N9d"
_PROGRAM = "DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp"
_ALPHABET = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"


def _identity(value, size=32):
    if type(value) is not str or not size <= len(value) <= 88:
        return False
    number = 0
    for ch in value:
        digit = _ALPHABET.find(ch)
        if digit < 0:
            return False
        number = number * 58 + digit
    zeros = len(value) - len(value.lstrip("1"))
    return number > 0 and zeros + (number.bit_length() + 7) // 8 == size


def scope_sha256(genesis, market, review_sha256):
    require(_identity(genesis) and _identity(market) and genesis not in (_MAINNET, market)
            and digest32(review_sha256), "invalid_synthetic_scope")
    body = json.dumps(["ghost-synthetic-v1", genesis, market, review_sha256],
                      separators=(",", ":")).encode("ascii")
    return hashlib.sha256(body).hexdigest()


@dataclass(frozen=True, repr=False)
class Review:
    """Trusted offline configuration. Archives are (wire digest, file digest) pairs."""
    synthetic: bool
    genesis: str
    market: str
    review_sha256: str
    policy: limits.Policy
    limits_sha256: str
    archives: tuple[tuple[str, str], ...]

    def validate(self):
        require(self.synthetic is True and type(self.policy) is limits.Policy
                and digest32(self.limits_sha256), "invalid_review")
        self.policy.__post_init__()
        require(self.policy.scope_sha256 == scope_sha256(self.genesis, self.market, self.review_sha256),
                "policy_scope")
        require(type(self.archives) is tuple and len(self.archives) <= limits.MAX_ORDERS
                and all(type(pair) is tuple and len(pair) == 2 and all(map(digest32, pair))
                        for pair in self.archives)
                and len(dict(self.archives)) == len(self.archives), "invalid_inventory")


@dataclass(frozen=True, repr=False)
class Charge:
    limits_sha256: str
    synthetic = True
    release = "BLOCKED"
    transactions_sent = 0

    def __bool__(self):
        return False


def _read(fd, name, maximum):
    source = os.open(name, guard.READ, dir_fd=fd)
    try:
        info = guard.owned(source, False)
        require(0 < info.st_size <= maximum and guard.mount_id(source) == guard.mount_id(fd),
                "unsafe_delivery_file")
        data = os.read(source, maximum + 1)
        require(len(data) == info.st_size, "incomplete_delivery_file")
        return data
    finally:
        os.close(source)


def _check_archive(raw, wire, review):
    # Refunds have a not-before slot, not the fills' 32-slot window.
    # Older refunds with program-wide scope fail the market identity check.
    try:
        item = json.loads(raw.decode("ascii"))
        canonical = json.dumps(item, sort_keys=True, separators=(",", ":")).encode("ascii")
        require(type(item) is dict and canonical == raw and set(item) == {
            "schema", "kind", "genesis", "program", "scope", "signature", "wire_sha256",
            "blockhash", "last_valid_block_height", "first_slot", "last_slot"}, "archive_format")
        require(type(item["schema"]) is int and item["schema"] == 1
                and type(item["kind"]) is int and item["kind"] in (24, 25)
                and item["genesis"] == review.genesis and item["scope"] == review.market
                and item["program"] == _PROGRAM and item["wire_sha256"] == wire
                and _identity(item["blockhash"]) and _identity(item["signature"], 64)
                and all(u64(item[k]) for k in ("first_slot", "last_slot", "last_valid_block_height"))
                and 0 < item["first_slot"] <= item["last_slot"] and item["last_valid_block_height"] > 0
                and (item["kind"] == 25 or item["last_slot"] - item["first_slot"] <= 32),
                "foreign_archive")
    except (ValueError, RecursionError, TypeError):
        raise Hold("archive_format") from None


def _check_delivery(fd, review):
    files = set(os.listdir(fd))
    require("pending.json" not in files, "delivery_pending")
    expected = {"genesis"} | {f"finalized-{wire}.json" for wire, _ in review.archives}
    require(files == expected, "delivery_inventory")
    require(_read(fd, "genesis", 48) == review.genesis.encode("ascii"), "foreign_genesis")
    for wire, expected_hash in review.archives:
        raw = _read(fd, f"finalized-{wire}.json", 2048)
        require(hashlib.sha256(raw).hexdigest() == expected_hash, "archive_changed")
        _check_archive(raw, wire, review)


@contextmanager
def _delivery_lock(path):
    require(os.geteuid() != 0 and path.is_absolute() and ".." not in path.parts
            and len(path.parts) >= 3, "invalid_delivery_location")
    with ExitStack() as stack:
        fd = os.open("/", guard.DIR)
        stack.callback(os.close, fd)
        for part in path.parts[1:]:
            fd = os.open(part, guard.DIR, dir_fd=fd)
            stack.callback(os.close, fd)
        guard.owned(fd, True)
        try:
            # Same advisory lock as delivery.rs on Linux. No concurrent worker.
            fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise Hold("delivery_busy") from None
        yield fd


def reserve_synthetic(book_path, delivery_path, review, *, genesis, market, slot,
                      order, participant, lamports, expiry):
    """Charge one simulated order. Never initialize, clear a hold or start a worker."""
    require(type(review) is Review, "invalid_review")
    review.validate()
    require(_identity(genesis) and _identity(market) and (genesis, market) ==
            (review.genesis, review.market), "foreign_request")
    book_path, delivery_path = Path(book_path), Path(delivery_path)
    require(book_path != delivery_path and book_path not in delivery_path.parents
            and delivery_path not in book_path.parents, "overlapping_storage")
    try:
        with _delivery_lock(delivery_path) as delivery:
            _check_delivery(delivery, review)
            # Compare the externally pinned state and mutate it in the same
            # limits critical section. A stale snapshot cannot race a halt.
            with limits._locked(book_path, review.policy) as (fd, book):
                require(hashlib.sha256(book.encode()).hexdigest() == review.limits_sha256,
                        "unreviewed_limits")
                require(not book.halted, "intake_closed")
                if u64(slot) and slot >= review.policy.end_slot:
                    book.record(["halt"])
                    limits._commit(fd, book)
                    raise Hold("intake_closed")
                require(book.record(["reserve", slot, order, participant, lamports, expiry]),
                        "repeat_order")
                limits._commit(fd, book)
                # If an out-of-band change is detected, preserve the charge
                # and require reconciliation. Never compensate automatically.
                _check_delivery(delivery, review)
                return Charge(hashlib.sha256(book.encode()).hexdigest())
    except OSError:
        raise Hold("storage_unavailable") from None
