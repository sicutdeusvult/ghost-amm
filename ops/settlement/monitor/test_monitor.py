"""Offline publication and consumption tests under a private temporary directory."""
import io
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import monitor as m


class Monitor(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.directory = Path(tmp.name).resolve()
        self.root = self.directory / "run"
        self.root.mkdir(mode=0o700)
        self.result = self.root / m.NAME
        self.stage = self.root / m.NEXT
        self.now = 1800000000
        self.addCleanup(patch.stopall)
        patch.object(m, "ROOT", self.root).start()
        patch.object(m.time, "time", return_value=self.now).start()
        patch("socket.getaddrinfo", side_effect=AssertionError("network")).start()
        slot = m.observer.MIN_SLOT + 500
        views = {host: dict(head=slot + i, slot=slot + i + 2, block_time=self.now - i - 7)
                 for i, host in enumerate(m.observer.HOSTS)}
        flags = dict(activated=True, paused=False, authority_rail=False)
        self.good = m.observer._report(self.now, views, flags)
        self.observe = patch.object(m.observer, "observe", return_value=self.good).start()

    def command(self, *args):
        with patch.object(sys, "argv", ["monitor.py", *args]), patch("sys.stdout", new=io.StringIO()) as out:
            code = m.main()
            text = out.getvalue()
        self.assertNotIn("sensitive-placeholder", text)
        result = json.loads(text)
        self.assertEqual(result["release"], "BLOCKED")
        self.assertIs(result["release_authorized"], False)
        if code:
            self.assertEqual(code, 2)
            self.assertIs(result["healthy"], False)
            self.assertEqual(result["state"], "unknown")
            for key in ("activated", "paused", "authority_rail"):
                self.assertIsNone(result[key])
        return code, result

    def test_round_trip_and_no_read_network(self):
        self.assertEqual(self.command("sample"), (0, self.good))
        self.assertEqual(self.result.stat().st_mode & 0o777, 0o600)
        self.assertEqual(self.command("status"), (0, self.good))
        self.observe.assert_called_once_with()

    def test_archived_observations_require_explicit_replay_and_original_slots(self):
        old = m.observer.pool.SNAPSHOT
        prior = dict(self.good, profile=old)
        with self.assertRaises(ValueError):
            m.validate(prior, self.now, profile=old)
        prior["providers"] = {h: dict(view, head=m.observer.MIN_SLOT - 2, slot=m.observer.MIN_SLOT - 1)
                              for h, view in self.good["providers"].items()}
        self.assertEqual(m.validate(prior, self.now, profile=old), prior)
        with self.assertRaises(ValueError):
            m.validate(prior, self.now)
        with self.assertRaises(ValueError):
            m.validate(dict(prior, profile=m.observer.pool.V11), self.now)
        for view in prior["providers"].values():
            view["slot"] = m.observer.MIN_SLOT
        with self.assertRaises(ValueError):
            m.validate(prior, self.now, profile=old)

    def test_missing_data_and_extra_arguments(self):
        for args in (["status"], [], ["sample", "sensitive-placeholder"], ["activate"]):
            self.assertEqual(self.command(*args)[0], 2)
        self.observe.assert_not_called()

    def test_stale_and_future_records(self):
        m.sample()
        for delta in (-1, m.MAX_AGE + 1):
            with patch.object(m.time, "time", return_value=self.now + delta):
                self.assertEqual(self.command("status")[0], 2)

    def test_malformed_torn_or_modified_body(self):
        m.sample()
        valid = self.result.read_bytes()
        head = self.good["providers"][m.observer.HOSTS[0]]["head"]
        for raw in (b"", valid[:-4], b"x" * (m.LIMIT + 1), valid + b"\n",
                    valid.replace(f'"head":{head}'.encode(), f'"head":{head + 1}'.encode()),
                    valid.replace(b'"report":', b'"report":{},"report":')):
            self.assertNotEqual(raw, valid)
            self.result.write_bytes(raw)
            self.assertEqual(self.command("status")[0], 2)

    def test_matching_checksum_does_not_override_policy(self):
        m.sample()
        for values in (dict(release="READY"), dict(release_authorized=True), dict(healthy=1),
                       dict(activated=1), dict(state="pending"), dict(schema=2),
                       dict(profile="other"), dict(providers={}), dict(error="sensitive-placeholder"),
                       dict(extra="sensitive-placeholder")):
            self.result.write_bytes(m.pack({**self.good, **values}))
            self.assertEqual(self.command("status")[0], 2)
        for key, value in (("slot", False), ("block_time", 1), ("head", m.observer.MIN_SLOT)):
            changed = json.loads(m.encode(self.good))
            changed["providers"][m.observer.HOSTS[0]][key] = value
            self.result.write_bytes(m.pack(changed))
            self.assertEqual(self.command("status")[0], 2)

    def test_failed_or_killed_poll_invalidates_previous_active(self):
        m.sample()
        self.observe.return_value = m.observer._report(self.now, {"sensitive-placeholder": {}},
                                                       error="provider_lag")
        self.assertEqual(self.command("sample")[0], 2)
        self.assertEqual(self.command("status")[1]["error"], "provider_lag")
        self.observe.return_value = self.good
        m.sample()
        self.observe.side_effect = TimeoutError("sensitive-placeholder")
        self.assertEqual(self.command("sample")[0], 2)
        self.assertFalse(self.result.exists())
        self.assertEqual(self.command("status")[0], 2)

    def test_rename_failure_blocks_then_recovers(self):
        m.sample()
        with patch.object(m.os, "replace", side_effect=OSError("sensitive-placeholder")):
            self.assertEqual(self.command("sample")[0], 2)
        self.assertTrue(self.stage.exists())
        self.assertFalse(self.result.exists())
        self.assertEqual(self.command("status")[0], 2)
        self.assertEqual(self.command("sample"), (0, self.good))
        self.assertFalse(self.stage.exists())

    def test_overlapping_writer_and_reader_never_fall_back(self):
        m.sample()
        with m.directory(True):
            self.assertEqual(self.command("status")[0], 2)
            self.assertEqual(self.command("sample")[0], 2)
        self.observe.assert_called_once_with()

    def test_failed_directory_sync_discards_result(self):
        with patch.object(m.os, "fsync", side_effect=[None, None, OSError("no sync")]):
            self.assertEqual(self.command("sample")[0], 2)
        self.assertFalse(self.result.exists())
        self.assertEqual(self.command("status")[0], 2)

    def test_private_modes_and_unexpected_files(self):
        m.sample()
        self.result.chmod(0o644)
        self.assertEqual(self.command("status")[0], 2)
        self.assertEqual(self.command("sample")[0], 2)
        self.result.chmod(0o600)
        self.root.chmod(0o755)
        self.assertEqual(self.command("status")[0], 2)
        self.root.chmod(0o700)
        (self.root / "other").touch()
        self.assertEqual(self.command("sample")[0], 2)
        self.assertTrue((self.root / "other").exists())
        self.assertEqual(self.command("status")[0], 2)

    def test_linked_inputs_preserved_and_rejected(self):
        m.sample()
        outside = self.directory / "other"
        self.result.rename(outside)
        before = outside.read_bytes()
        for path in (self.result, self.stage):
            for link in (os.symlink, os.link):
                link(outside, path)
                self.assertEqual(self.command("status")[0], 2)
                self.assertEqual(self.command("sample")[0], 2)
                self.assertEqual(outside.read_bytes(), before)
                path.unlink()
        linked = self.directory / "linked"
        linked.symlink_to(self.root)
        with patch.object(m, "ROOT", linked):
            self.assertEqual(self.command("sample")[0], 2)


if __name__ == "__main__":
    unittest.main()
