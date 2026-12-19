"""Private temporary storage and synthetic accounting only."""
from dataclasses import replace
import hashlib
import json
import os
from pathlib import Path
import signal
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import limits as l


A, B, C = ("11"*32, "22"*32, "33"*32)
X, Y, Z = ("44"*32, "55"*32, "66"*32)
PROOF = "77"*32


class PilotTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.path = Path(temp.name).resolve() / "limits"
        self.state = self.path / l.STATE
        self.policy = l.Policy("aa"*32, (A, B, C), 100, 150, 6, 8, 10, 14)
        self.args = (self.path, self.policy)
        l.initialize(*self.args)

    def charge(self, order=X, who=A, value=6, slot=100, expiry=130):
        return l.reserve(*self.args, slot, order, who, value, expiry)

    def close(self, order=X, outcome="settled", proof=PROOF, slot=100):
        return l.reconcile(*self.args, slot, order, outcome, proof)

    def test_strict_scope_and_integers(self):
        for key, bad in (("scope_sha256", "0"*64), ("participants", (A, A)),
                         ("participants", (B, A)), ("participants", [A]), ("participants", ()),
                         ("first_slot", True), ("end_slot", 100), ("per_order", 3.0),
                         ("per_order", 0), ("per_order", 9), ("per_participant", 15),
                         ("outstanding", 15), ("aggregate", 2**64)):
            with self.subTest(key=key), self.assertRaises(l.Hold):
                replace(self.policy, **{key:bad})
        for bad in (True, 1.1, None, "1", 0, -1, 2**64):
            for key in ("slot", "value", "expiry"):
                with self.assertRaises(l.Hold):
                    self.charge(**{key:bad})
        for bad in (dict(who=PROOF), dict(order="00"*32), dict(order=0), dict(slot=99),
                    dict(expiry=151), dict(expiry=100), dict(value=7)):
            with self.assertRaises(l.Hold):
                self.charge(**bad)
        self.assertEqual(l.inspect(*self.args).reservations, 0)

    def test_policy_mismatch_and_reinitialization(self):
        with self.assertRaises(FileExistsError):
            l.initialize(*self.args)
        for override in (dict(scope_sha256="ab"*32), dict(participants=(A, B)), dict(aggregate=18)):
            with self.assertRaises(l.Hold):
                l.inspect(self.path, replace(self.policy, **override))
        self.state.unlink()
        with self.assertRaises(l.Hold):
            self.charge()
        with self.assertRaises(FileExistsError):
            l.initialize(*self.args)

    def test_idempotent_reservation_and_evidence(self):
        self.assertTrue(self.charge())
        before = self.state.read_bytes()
        self.assertFalse(self.charge(slot=101))
        for bad in (dict(who=C), dict(value=1), dict(expiry=120)):
            with self.assertRaisesRegex(l.Hold, "order_conflict"):
                self.charge(**bad)
        self.assertEqual(self.state.read_bytes(), before)
        self.assertTrue(self.close())
        self.assertFalse(self.close())
        with self.assertRaises(l.Hold):
            self.charge()
        self.charge(Y, B)
        for args in ((Z,), (X, "refunded"), (Y,), (Y, "absent", Z), (Y, "expired", Z),
                     (Y, "refunded", "00"*32), (X, "settled", Y)):
            with self.assertRaises(l.Hold):
                self.close(*args)
        self.assertEqual(l.inspect(*self.args), l.Snapshot(2, 1, 6, 12, False, 100))

    def test_all_limits_remain_charged_until_manual_reconciliation(self):
        self.charge()
        self.charge(Y, A, 2)
        with self.assertRaisesRegex(l.Hold, "participant_limit"):
            self.charge(Z, A, 1)
        with self.assertRaisesRegex(l.Hold, "outstanding_limit"):
            self.charge(Z, B, 3)
        self.close(outcome="refunded")
        with self.assertRaisesRegex(l.Hold, "participant_limit"):
            self.charge(Z, A, 1)
        self.charge(Z, B)
        with self.assertRaisesRegex(l.Hold, "aggregate_limit"):
            self.charge("ab"*32, C, 1)
        self.assertEqual(l.inspect(*self.args), l.Snapshot(3, 2, 8, 14, False, 100))

    def test_expiry_never_restores_capacity_and_halt_is_permanent(self):
        self.charge(slot=101)
        with self.assertRaises(l.Hold):
            self.charge(Y, B, 1, slot=100)
        with self.assertRaises(l.Hold):
            self.charge(slot=130)
        self.assertEqual(l.inspect(*self.args).outstanding, 6)
        with self.assertRaises(l.Hold):
            self.charge(Y, B, 2, slot=150, expiry=151)
        self.assertTrue(l.inspect(*self.args).halted)
        with self.assertRaises(l.Hold):
            self.charge(Y, B, 2, slot=102)
        self.assertTrue(self.close(outcome="refunded", slot=155))
        self.assertEqual(l.inspect(*self.args), l.Snapshot(1, 0, 0, 6, True, 155))

    def test_stop_keeps_refunds_available(self):
        self.charge()
        l.halt(*self.args)
        l.halt(*self.args)
        with self.assertRaises(l.Hold):
            self.charge(Y, B, 1)
        self.close(outcome="refunded")
        self.assertEqual(l.inspect(*self.args).outstanding, 0)
        self.assertTrue(l.inspect(*self.args).halted)

    def test_refuse_damaged_and_noncanonical_events(self):
        self.charge()
        good = self.state.read_bytes()
        raw = json.loads(good.splitlines()[0])
        def with_events(events):
            body = json.dumps([1, raw[1], events], separators=(",", ":")).encode()
            return body + b"\n" + hashlib.sha256(body).hexdigest().encode() + b"\n"
        for bad in (good[:-1], b"", b"bad", good+good, good.replace(b"reserve", b"resErve"),
                    with_events(raw[2]*2), with_events([["halt"], *raw[2]]),
                    with_events([["unknown", 101, Y, PROOF]]),
                    with_events([["reserve", 105, X, A, True, 140]]),
                    with_events([["refunded", 105, X, PROOF]])):
            self.state.write_bytes(bad)
            with self.assertRaises(l.Hold):
                self.charge(Y, B, 1)

    def test_unsafe_files_and_extra_entries_are_refused(self):
        self.state.chmod(0o644)
        with self.assertRaises(l.Hold):
            self.charge()
        self.state.chmod(0o600)
        target = self.path.parent / "other"
        os.link(self.state, target)
        with self.assertRaises(l.Hold):
            self.charge()
        self.state.unlink()
        self.state.symlink_to(target)
        with self.assertRaises(OSError):
            self.charge()
        self.state.unlink()
        target.rename(self.state)
        (self.path / "extra").touch()
        with self.assertRaises(l.Hold):
            self.charge()

    def test_failed_sync_leaves_a_hold(self):
        sync = os.fsync
        def fail(fd):
            if (self.path/l.STAGING).exists():
                raise OSError("disk fault")
            sync(fd)
        with patch.object(os, "fsync", fail), self.assertRaises(OSError):
            self.charge()
        with self.assertRaisesRegex(l.Hold, "unknown_layout"):
            self.charge(Y, B, 1)

    def test_crash_after_rename_before_reply_cannot_double_charge(self):
        pid = os.fork()
        if pid == 0:
            try:
                rename = os.replace
                def crash(*args, **kwargs):
                    rename(*args, **kwargs)
                    os.kill(os.getpid(), signal.SIGKILL)
                with patch.object(os, "replace", crash):
                    self.charge()
            finally:
                os._exit(5)
        self.assertEqual(os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1]), -signal.SIGKILL)
        self.assertFalse(self.charge())
        self.assertEqual(l.inspect(*self.args).outstanding, 6)

    def test_independent_processes_cannot_overbook(self):
        read, write = os.pipe()
        children = []
        for n in range(8):
            pid = os.fork()
            if pid == 0:
                try:
                    os.close(write)
                    os.read(read, 1)
                    self.charge(f"{n+50:064x}", (A, B, C)[n % 3], 5)
                    os._exit(0)
                except l.Hold as exc:
                    if str(exc) in ("participant_limit", "outstanding_limit"):
                        os._exit(1)
                finally:
                    os._exit(5)
            children.append(pid)
        os.close(read)
        os.close(write)
        codes = sorted(os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1]) for pid in children)
        self.assertEqual(codes, [0, 0] + [1]*6)
        self.assertEqual(l.inspect(*self.args), l.Snapshot(2, 2, 10, 10, False, 100))


if __name__ == "__main__":
    unittest.main()
