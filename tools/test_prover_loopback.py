"""Unit checks for the local-only proof client. The live test uses check.sh --loopback."""
import json
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import prover_loopback as local


class LoopbackTest(unittest.TestCase):
    def test_exact_served_keys(self):
        names = local.NAMES
        self.assertEqual(len(names), 4)
        local.health(json.dumps({"status": "ok", "keys": names[::-1]}))
        for keys in ([], names[1:], names + names[:1], names + ["other"], list(local.KEYS)):
            with self.assertRaises(ValueError):
                local.health(json.dumps({"status": "ok", "keys": keys}))
        with self.assertRaises(ValueError):
            local.health(json.dumps({"status": "offline", "keys": names}))

    @patch("http.client.HTTPConnection")
    def test_only_exact_routes(self, conn):
        client = conn.return_value
        reply = client.getresponse.return_value
        reply.status, reply.read.return_value = 200, b"{}"
        for name in local.NAMES:
            self.assertEqual(local.post(name, b"{}"), b"{}")
            conn.assert_called_once_with("127.0.0.1", 3001, timeout=120)
            client.request.assert_called_once_with("POST", "/prove/" + name, b"{}",
                                                   {"Content-Type": "application/json", "X-Sync": "true"})
            reply.read.assert_called_once_with(8193)
            client.close.assert_called_once()
            conn.reset_mock()
        for name, body in (("x", b"{}"), (local.NAMES[0], b""), (local.NAMES[0], b"x" * 1048577)):
            with self.assertRaises(ValueError):
                local.post(name, body)
        conn.assert_not_called()

    @patch("http.client.HTTPConnection")
    def test_no_retry_redirect_or_truncation(self, conn):
        client = conn.return_value
        reply = client.getresponse.return_value
        for status, data in [(202, b"{}"), (302, b"{}"), (404, b"{}"), (200, b""), (200, b"x" * 8193)]:
            reply.status, reply.read.return_value = status, data
            with self.assertRaises(ValueError):
                local.post(local.NAMES[0], b"{}")
            conn.assert_called_once()
            client.close.assert_called_once()
            conn.reset_mock()

    @patch("socket.if_nameindex", return_value=[(1, "lo"), (2, "eth0")])
    def test_other_network_refused(self, _):
        with self.assertRaises(ValueError):
            local.isolated()


if __name__ == "__main__":
    unittest.main()
