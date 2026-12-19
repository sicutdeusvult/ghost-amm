"""Offline pilot accounting. No keys, network access, signing or release decision."""
from contextlib import contextmanager, ExitStack
from dataclasses import asdict, dataclass
import fcntl
import hashlib
import json
import os
from pathlib import Path

import guard
from guard import Hold, require
from intent import digest32, u64


STATE = "limits.v1"
STAGING = "limits.pending"
MAX_ORDERS = 4096
MAX_BYTES = 2 * 1024 * 1024


@dataclass(frozen=True, repr=False)
class Policy:
    scope_sha256: str
    participants: tuple[str, ...]
    first_slot: int
    end_slot: int
    per_order: int
    per_participant: int
    outstanding: int
    aggregate: int

    def __post_init__(self):
        ids = self.participants
        require(digest32(self.scope_sha256) and type(ids) is tuple and 0 < len(ids) <= MAX_ORDERS
                and all(map(digest32, ids)) and tuple(sorted(set(ids))) == ids, "invalid_scope")
        require(all(map(u64, (self.first_slot, self.end_slot, self.per_order, self.per_participant,
                              self.outstanding, self.aggregate)))
                and self.first_slot < self.end_slot
                and self.per_order <= self.per_participant <= self.aggregate
                and self.per_order <= self.outstanding <= self.aggregate, "invalid_limits")


@dataclass(frozen=True)
class Snapshot:
    reservations: int
    unresolved: int
    outstanding: int
    aggregate: int
    halted: bool
    last_slot: int


class _Ledger:
    """Rebuild all counters from the events under the caller's exact policy."""
    def __init__(self, policy):
        self.policy = policy
        self.orders = {}
        self.closed = {}
        self.receipts = set()
        self.totals = dict.fromkeys(policy.participants, 0)
        self.aggregate = self.pending = self.last = 0
        self.events = []
        self.halted = False

    def record(self, event):
        require(type(event) is list and event and type(event[0]) is str, "bad_event")
        kind = event[0]
        if kind == "halt":
            require(len(event) == 1 and not self.halted, "bad_halt")
            self.halted = True
        else:
            require(len(event) >= 3, "bad_fields")
            _, slot, order, *details = event
            require(u64(slot) and slot >= self.last and digest32(order), "invalid_order_or_slot")
            if kind == "reserve":
                require(len(details) == 3 and not self.halted, "intake_closed")
                participant, amount, expiry = details
                p = self.policy
                require(u64(expiry) and p.first_slot <= slot < expiry <= p.end_slot, "expired")
                require(digest32(participant) and participant in self.totals, "unknown_participant")
                require(u64(amount) and amount <= p.per_order, "order_limit")
                if order in self.orders:
                    require(self.orders[order] == details and order not in self.closed, "order_conflict")
                    return False
                require(len(self.orders) < MAX_ORDERS, "ledger_full")
                require(self.totals[participant] + amount <= p.per_participant, "participant_limit")
                require(self.pending + amount <= p.outstanding, "outstanding_limit")
                require(self.aggregate + amount <= p.aggregate, "aggregate_limit")
                self.orders[order] = details
                self.totals[participant] += amount
                self.aggregate += amount
                self.pending += amount
            else:
                require(kind in ("settled", "refunded") and len(details) == 1
                        and digest32(details[0]) and order in self.orders, "unverified_outcome")
                evidence = details[0]
                if order in self.closed:
                    require(self.closed[order] == (kind, evidence), "outcome_conflict")
                    return False
                require(evidence not in self.receipts, "evidence_reused")
                self.closed[order] = (kind, evidence)
                self.receipts.add(evidence)
                self.pending -= self.orders[order][1]
            self.last = slot
        self.events.append(event)
        return True

    def encode(self):
        scope = json.dumps(asdict(self.policy), sort_keys=True, separators=(",", ":")).encode("ascii")
        payload = json.dumps([1, hashlib.sha256(scope).hexdigest(), self.events],
                             separators=(",", ":")).encode("ascii")
        data = payload + b"\n" + hashlib.sha256(payload).hexdigest().encode("ascii") + b"\n"
        require(len(data) <= MAX_BYTES, "ledger_size")
        return data


def _read(fd, policy):
    require(set(os.listdir(fd)) == {STATE}, "unknown_layout")
    source = os.open(STATE, guard.READ, dir_fd=fd)
    try:
        info = guard.owned(source, False)
        require(0 < info.st_size <= MAX_BYTES and guard.mount_id(source) == guard.mount_id(fd), "unsafe_ledger")
        data = os.read(source, MAX_BYTES + 1)
        require(len(data) == info.st_size, "short_read")
    finally:
        os.close(source)
    try:
        _, _, events = json.loads(data.split(b"\n", 1)[0].decode("ascii"))
        require(type(events) is list and len(events) <= 2 * MAX_ORDERS + 1, "invalid_events")
        book = _Ledger(policy)
        for event in events:
            require(book.record(event), "duplicate_event")
        require(book.encode() == data, "ledger_integrity")
        return book
    except (ValueError, TypeError, RecursionError):
        raise Hold("invalid_ledger") from None


def _commit(fd, book):
    data = book.encode()
    guard.write_synced(fd, STAGING, data)
    os.replace(STAGING, STATE, src_dir_fd=fd, dst_dir_fd=fd)
    os.fsync(fd)
    require(_read(fd, book.policy).encode() == data, "readback_failed")


@contextmanager
def _locked(path, policy, *, create=False):
    require(type(policy) is Policy, "invalid_policy")
    policy.__post_init__()
    path = Path(path)
    require(os.geteuid() != 0 and path.is_absolute() and ".." not in path.parts
            and len(path.parts) >= 3, "invalid_location")
    with ExitStack() as stack:
        def opened(name, parent=None):
            handle = os.open(name, guard.DIR, dir_fd=parent)
            stack.callback(os.close, handle)
            return handle

        parent = opened("/")
        for part in path.parts[1:-1]:
            parent = opened(part, parent)
        guard.owned(parent, True)
        if create:
            os.mkdir(path.name, 0o700, dir_fd=parent)
            os.fsync(parent)
        fd = opened(path.name, parent)
        guard.owned(fd, True)
        require(guard.mount_id(fd) == guard.mount_id(parent), "nested_mount")
        fcntl.flock(fd, fcntl.LOCK_EX)
        if create:
            require(not os.listdir(fd), "initial_state_exists")
            yield fd, _Ledger(policy)
        else:
            os.fsync(fd)
            yield fd, _read(fd, policy)


def initialize(path, policy):
    """Provision a new directory once. Never called by reserve or recovery."""
    with _locked(path, policy, create=True) as (fd, book):
        _commit(fd, book)


def inspect(path, policy):
    with _locked(path, policy) as (_, b):
        return Snapshot(len(b.orders), len(b.orders) - len(b.closed), b.pending,
                        b.aggregate, b.halted, b.last)


def halt(path, policy):
    """Permanently stop new reservations while keeping reconciliation available."""
    with _locked(path, policy) as (fd, book):
        if not book.halted:
            book.record(["halt"])
            _commit(fd, book)


def reserve(path, policy, slot, order, participant, lamports, expiry):
    """True for a new durable charge, False for a matching open duplicate."""
    with _locked(path, policy) as (fd, book):
        if u64(slot) and slot >= policy.end_slot and not book.halted:
            book.record(["halt"])
            _commit(fd, book)
        if not book.record(["reserve", slot, order, participant, lamports, expiry]):
            return False
        _commit(fd, book)
        return True


def reconcile(path, policy, slot, order, outcome, reviewed_evidence):
    """Manual offline bookkeeping only, after independently verified finality."""
    require(type(outcome) is str and outcome in ("settled", "refunded"), "unverified_outcome")
    with _locked(path, policy) as (fd, book):
        if not book.record([outcome, slot, order, reviewed_evidence]):
            return False
        _commit(fd, book)
        return True
