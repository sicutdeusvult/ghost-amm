"""Synthetic public metadata and real filesystem/subprocess tests. No network."""
from dataclasses import replace
import hashlib
import os
from pathlib import Path
import signal
import stat
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import guard
import intent
import test_guard


class IntentTests(test_guard.VolumeFixture, unittest.TestCase):
    def setUp(self):
        super().setUp()
        self.isolated()
        self.wire = b"synthetic transaction bytes excluded from storage"
        self.i = intent.Intent("11"*32, "22"*32, "33"*32, "44"*64,
                               hashlib.sha256(self.wire).hexdigest(), 200, 232)
        self.a = intent.Observation("55"*32, self.i.genesis, self.i.program, self.i.market,
                                    self.i.signature, self.i.wire_sha256, "success", 215, True)
        self.b = replace(self.a, source="66"*32)
        self.pending = self.base / intent.FILE

    def reserve(self):
        return intent.reserve_submission(*self.args, self.i)

    def review(self, *obs):
        return intent.review(self.mount, self.id, *(obs or (self.a, self.b)))

    def test_strict_metadata(self):
        for key, bad in [
            ("first_slot", True), ("last_slot", 233), ("last_slot", 199),
            ("first_slot", 0), ("last_slot", 2**64), ("first_slot", 200.0),
            ("signature", "aa"*63), ("signature", "00"*64), ("signature", "g"*128),
            ("program", self.i.market), ("market", "AB"*32), ("wire_sha256", "00"*32),
            ("genesis", "path"), ("market", None),
        ]:
            with self.subTest(key=key), self.assertRaises(guard.Hold):
                replace(self.i, **{key:bad})

    def test_barriers_before_handoff_and_pending_refusal(self):
        sync = os.fsync
        events = []
        def synced(fd):
            sync(fd)
            events.append("dir" if stat.S_ISDIR(os.fstat(fd).st_mode) else "file")
        with patch.object(os, "fsync", synced), self.reserve():
            self.assertEqual(events[-4:], ["file", "dir", "file", "dir"])
            self.assertEqual(self.pending.stat().st_mode & 0o777, 0o600)
            self.assertNotIn(self.wire, self.pending.read_bytes())
            with self.assertRaisesRegex(guard.Hold, "writer_active"):
                self.review()
        original = self.pending.read_bytes()
        with self.assertRaisesRegex(guard.Hold, "reconciliation_required"), self.reserve():
            self.fail()
        with self.assertRaises(guard.Hold), guard.reserve_writer(*self.args):
            self.fail()
        self.assertEqual(self.pending.read_bytes(), original)

    def test_killed_holder_reopens_read_only(self):
        pid = os.fork()
        if pid == 0:
            try:
                with self.reserve():
                    os.kill(os.getpid(), signal.SIGKILL)
            finally:
                os._exit(5)
        self.assertEqual(os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1]), -signal.SIGKILL)
        before = self.pending.stat()
        self.assertEqual(self.review(), "hold_finalized_success")
        self.assertEqual(self.pending.stat().st_mtime_ns, before.st_mtime_ns)
        with self.assertRaises(guard.Hold), self.reserve():
            self.fail()

    def test_failed_intent_sync_never_yields(self):
        sync = os.fsync
        def fail(fd):
            if self.pending.exists():
                raise OSError("fault during intent persistence")
            sync(fd)
        with patch.object(os, "fsync", fail), self.assertRaises(OSError), self.reserve():
            self.fail()
        with self.assertRaises(guard.Hold), self.reserve():
            self.fail()

    def test_torn_or_changed_record(self):
        with self.reserve():
            pass
        data = self.pending.read_bytes()
        for bad in [data[:-1], data.replace(b'"schema":1', b'"schema":2'),
                    data.replace(b'11', b'10', 1), b"x"*2048, data + data, b""]:
            self.pending.write_bytes(bad)
            with self.assertRaises(guard.Hold):
                self.review()
        self.pending.unlink()
        with self.assertRaises(guard.Hold):
            self.review()
        with self.assertRaises(guard.Hold), self.reserve():
            self.fail()

    def test_untrusted_or_duplicate_evidence(self):
        with self.reserve():
            pass
        for key, bad in [
            ("source", self.a.source), ("finalized", 1), ("market", "00"*32),
            ("wire_sha256", "00"*32), ("program", self.a.market), ("signature", "de"*64),
            ("genesis", "ef"*32), ("slot", True), ("status", "sent"),
        ]:
            with self.subTest(key=key), self.assertRaises(guard.Hold):
                self.review(self.a, replace(self.b, **{key:bad}))

    def test_decisions_never_authorize_retry(self):
        with self.reserve():
            pass
        for change in (dict(finalized=False), dict(status="failed"), dict(slot=216)):
            self.assertEqual(self.review(self.a, replace(self.b, **change)), "hold_unresolved")
        for expected, change in [
            ("hold_finalized_failed", dict(status="failed")),
            ("hold_finalized_success", dict(slot=232)),
            ("hold_unresolved", dict(slot=233)),
            ("hold_unresolved", dict(status="absent", slot=232, wire_sha256="")),
            ("hold_absent_past_window", dict(status="absent", slot=233, wire_sha256="")),
        ]:
            self.assertEqual(self.review(replace(self.a, **change), replace(self.b, **change)), expected)
        self.assertTrue((self.base / guard.PENDING).is_file())
        self.assertTrue(self.pending.is_file())


if __name__ == "__main__":
    unittest.main()
