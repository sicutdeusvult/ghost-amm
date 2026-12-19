"""No sender, signing keys or RPC. Tests use disposable owner-only directories."""
from dataclasses import replace
import fcntl
import hashlib
import json
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import admission as a
import limits


GENESIS, MARKET = "1"*31 + "2", "1"*31 + "3"
PERSON, ORDER, SECOND = "11"*32, "22"*32, "33"*32


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


class AdmissionTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        base = Path(temp.name).resolve()
        self.book, self.delivery = base/"book", base/"delivery"
        self.delivery.mkdir(mode=0o700)
        self.anchor = self.delivery/"genesis"
        self.anchor.write_text(GENESIS, encoding="ascii")
        self.anchor.chmod(0o600)
        self.state = self.book/limits.STATE
        scope = a.scope_sha256(GENESIS, MARKET, "44"*32)
        self.policy = limits.Policy(scope, (PERSON,), 1, 21, 4, 6, 6, 8)
        limits.initialize(self.book, self.policy)
        self.review = a.Review(True, GENESIS, MARKET, "44"*32, self.policy, digest(self.state), ())

    def reserve(self, review=None, **changes):
        request = dict(genesis=GENESIS, market=MARKET, slot=4, order=ORDER,
                       participant=PERSON, lamports=4, expiry=20)
        return a.reserve_synthetic(self.book, self.delivery, review or self.review,
                                   **{**request, **changes})

    def test_accounting_only_and_no_duplicate(self):
        charge = self.reserve()
        self.assertFalse(charge)
        self.assertEqual((charge.synthetic, charge.release, charge.transactions_sent), (True, "BLOCKED", 0))
        self.assertEqual(charge.limits_sha256, digest(self.state))
        with self.assertRaisesRegex(a.Hold, "unreviewed_limits"):
            self.reserve(order=SECOND, lamports=1)
        approved = replace(self.review, limits_sha256=charge.limits_sha256)
        with self.assertRaisesRegex(a.Hold, "repeat_order"):
            self.reserve(approved)
        with self.assertRaisesRegex(a.Hold, "order_conflict"):
            self.reserve(approved, lamports=1)
        with self.assertRaisesRegex(a.Hold, "participant_limit"):
            self.reserve(approved, order=SECOND)
        self.assertEqual(limits.inspect(self.book, self.policy).outstanding, 4)
        self.assertEqual(set(self.delivery.iterdir()), {self.anchor})

    def test_scope_and_request_binding(self):
        for change in (dict(synthetic=False), dict(synthetic=1), dict(genesis=a._MAINNET),
                       dict(market=GENESIS), dict(genesis="1"*32), dict(market="not-base58"),
                       dict(review_sha256="66"*32), dict(genesis="1"*31+"4")):
            with self.assertRaises(a.Hold):
                self.reserve(replace(self.review, **change))
        for change in (dict(genesis=MARKET), dict(market=GENESIS), dict(slot=False),
                       dict(participant=SECOND), dict(expiry=4), dict(lamports=True)):
            with self.assertRaises(a.Hold):
                self.reserve(**change)
        self.assertEqual(self.review.limits_sha256, digest(self.state))

    def test_pending_entry_even_if_empty_or_dangling(self):
        pending = self.delivery/"pending.json"
        pending.touch()
        for data in (b"", b"{", b'{"schema":1}'):
            pending.write_bytes(data)
            with self.assertRaisesRegex(a.Hold, "delivery_pending"):
                self.reserve()
            self.assertEqual(pending.read_bytes(), data)
        pending.unlink()
        pending.symlink_to("missing")
        with self.assertRaisesRegex(a.Hold, "delivery_pending"):
            self.reserve()
        self.assertEqual(self.review.limits_sha256, digest(self.state))

    def test_active_delivery_writer_and_missing_delivery(self):
        locked = os.open(self.delivery, a.guard.DIR)
        try:
            fcntl.flock(locked, fcntl.LOCK_EX)
            with self.assertRaisesRegex(a.Hold, "delivery_busy"):
                self.reserve()
        finally:
            os.close(locked)
        self.anchor.unlink()
        with self.assertRaisesRegex(a.Hold, "delivery_inventory"):
            self.reserve()
        self.delivery.rmdir()
        with self.assertRaisesRegex(a.Hold, "storage_unavailable"):
            self.reserve()
        self.assertFalse(self.delivery.exists())

    def test_altered_storage_and_rewound_snapshot(self):
        initial = self.state.read_bytes()
        self.state.write_bytes(initial[:-1])
        with self.assertRaises(a.Hold):
            self.reserve()
        self.state.write_bytes(initial)
        updated = self.reserve()
        self.state.write_bytes(initial)
        with self.assertRaisesRegex(a.Hold, "unreviewed_limits"):
            self.reserve(replace(self.review, limits_sha256=updated.limits_sha256))
        self.state.unlink()
        with self.assertRaises(a.Hold):
            self.reserve()
        self.assertFalse(self.state.exists())

    def test_anchor_mismatch_unsafe_permissions_symlink_or_extra_file(self):
        self.anchor.write_text(MARKET, encoding="ascii")
        with self.assertRaisesRegex(a.Hold, "foreign_genesis"):
            self.reserve()
        self.anchor.write_text(GENESIS, encoding="ascii")
        self.anchor.chmod(0o644)
        with self.assertRaises(a.Hold):
            self.reserve()
        self.anchor.chmod(0o600)
        (self.delivery/"stale").touch()
        with self.assertRaisesRegex(a.Hold, "delivery_inventory"):
            self.reserve()
        (self.delivery/"stale").unlink()
        moved = self.delivery.parent/"moved"
        self.delivery.rename(moved)
        self.delivery.symlink_to(moved)
        with self.assertRaises(a.Hold):
            self.reserve()
        self.assertEqual(self.review.limits_sha256, digest(self.state))

    def test_halt_and_expiry_are_terminal(self):
        with self.assertRaisesRegex(a.Hold, "intake_closed"):
            self.reserve(slot=21)
        self.assertTrue(limits.inspect(self.book, self.policy).halted)
        approved = replace(self.review, limits_sha256=digest(self.state))
        with self.assertRaisesRegex(a.Hold, "intake_closed"):
            self.reserve(approved)
        self.assertEqual(limits.inspect(self.book, self.policy).aggregate, 0)

    def test_preexisting_halt(self):
        limits.halt(self.book, self.policy)
        with self.assertRaisesRegex(a.Hold, "intake_closed"):
            self.reserve(replace(self.review, limits_sha256=digest(self.state)))

    def test_archive_inventory_must_match_exactly(self):
        wire = "ab"*32
        path = self.delivery / ("finalized-" + wire + ".json")
        path.write_bytes(b'{"synthetic_fixture":true}')
        path.chmod(0o600)
        inventory = ((wire, digest(path)),)
        with self.assertRaisesRegex(a.Hold, "delivery_inventory"):
            self.reserve()
        with self.assertRaisesRegex(a.Hold, "invalid_inventory"):
            self.reserve(replace(self.review, archives=inventory*2))
        approved = replace(self.review, archives=inventory)
        with self.assertRaisesRegex(a.Hold, "archive_format"):
            self.reserve(approved)
        path.write_bytes(b"changed")
        with self.assertRaisesRegex(a.Hold, "archive_changed"):
            self.reserve(approved)
        path.unlink()
        with self.assertRaisesRegex(a.Hold, "delivery_inventory"):
            self.reserve(approved)

    def test_only_reviewed_market_scoped_archives(self):
        wire = "ab"*32
        path = self.delivery / ("finalized-" + wire + ".json")
        item = dict(genesis=GENESIS, program=a._PROGRAM, scope=MARKET, kind=24,
                    schema=1, signature="1"*63+"2", wire_sha256=wire, blockhash="1"*31+"6",
                    first_slot=2, last_slot=3, last_valid_block_height=100)
        def reviewed(**changes):
            path.write_text(json.dumps({**item, **changes}, sort_keys=True, separators=(",", ":")))
            path.chmod(0o600)
            return replace(self.review, archives=((wire, digest(path)),))
        for changes in (dict(genesis=a._MAINNET), dict(scope=GENESIS), dict(kind=26),
                        dict(kind=25, scope=a._PROGRAM), dict(last_slot=35), dict(first_slot=4),
                        dict(schema=True), dict(signature="bad"), dict(wire_sha256="ba"*32)):
            with self.assertRaisesRegex(a.Hold, "foreign_archive"):
                self.reserve(reviewed(**changes))
        result = self.reserve(reviewed())
        self.assertEqual(result.release, "BLOCKED")

    def test_market_bound_refund_after_expiry(self):
        wire = "ab"*32
        path = self.delivery / ("finalized-" + wire + ".json")
        item = dict(genesis=GENESIS, program=a._PROGRAM, scope=MARKET, kind=25,
                    schema=1, signature="1"*63+"2", wire_sha256=wire, blockhash="1"*31+"6",
                    first_slot=65, last_slot=249, last_valid_block_height=320)
        path.write_text(json.dumps(item, sort_keys=True, separators=(",", ":")))
        path.chmod(0o600)
        result = self.reserve(replace(self.review, archives=((wire, digest(path)),)))
        self.assertEqual(result.release, "BLOCKED")

    def test_late_hold_keeps_charge_for_reconciliation(self):
        commit = limits._commit
        def append_hold(fd, book):
            commit(fd, book)
            (self.delivery / "pending.json").touch()
        with patch.object(limits, "_commit", append_hold), self.assertRaisesRegex(a.Hold, "delivery_pending"):
            self.reserve()
        self.assertTrue((self.delivery / "pending.json").is_file())
        self.assertEqual(limits.inspect(self.book, self.policy).outstanding, 4)

    def test_sync_failure_never_permits_retry(self):
        with patch.object(limits.os, "replace", side_effect=OSError), self.assertRaises(a.Hold):
            self.reserve()
        with self.assertRaisesRegex(a.Hold, "unknown_layout"):
            self.reserve()


if __name__ == "__main__":
    unittest.main()
