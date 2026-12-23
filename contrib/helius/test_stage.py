"""Small offline negative controls for staging release candidates."""
from hashlib import sha256
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import stage


class StageTest(unittest.TestCase):
    def test_pins_reject_modified_truncated_oversize_and_symlink(self):
        with tempfile.TemporaryDirectory() as work:
            key = Path(work) / "key"
            pin = sha256(b"abc").hexdigest()
            for data in (b"axc", b"ab", b"abcd"):
                key.write_bytes(data)
                with self.assertRaises(ValueError):
                    stage.pinned(key, pin, 3)
            key.write_bytes(b"abc")
            self.assertEqual(stage.pinned(key, pin, 3), b"abc")
            link = Path(work) / "link"
            link.symlink_to(key.name)
            with self.assertRaises(ValueError):
                stage.pinned(link, pin, 3)
            with self.assertRaises(FileExistsError):
                stage.write(key, b"")
            self.assertEqual(key.read_bytes(), b"abc")

    def test_no_partial_extra_replaced_or_unbound_key(self):
        with tempfile.TemporaryDirectory() as work:
            manifests = Path(work) / "candidate.json"
            expected = {name + ".key": {"file": name + ".zopro", "size": 8,
                        "key_sha256": sha256(name.encode()).hexdigest()} for name in stage.REQUESTS}
            public = {stage.EDDSA + ".key": expected.pop(stage.EDDSA + ".key")}
            public.update({str(i): {} for i in range(90)})
            source = {k: {"sha256": v["key_sha256"]} for k, v in (public | expected).items() if v}
            first = next(iter(expected))
            def read(path, digest):
                if path.name == "proving-keys.lock":
                    return json.dumps({"keys": source})
                return json.dumps({"baseUrl": stage.CDN, "keys": public})

            with patch.object(stage, "pinned", read), patch.object(stage, "CANDIDATE", manifests):
                manifests.write_text(json.dumps(expected))
                self.assertEqual(len(stage.manifests()[1]), 94)
                for bad in [{}, expected | {"extra.key": {}},
                            expected | {first: dict(expected[first], key_sha256="0" * 64)},
                            expected | {first: dict(expected[first], file="../other.zopro")},
                            expected | {first: dict(expected[first], size=0)}]:
                    manifests.write_text(json.dumps(bad))
                    with self.assertRaises(ValueError):
                        stage.manifests()
                public.pop("0")
                public[first] = expected[first]
                manifests.write_text(json.dumps(expected))
                with self.assertRaises(ValueError):
                    stage.manifests()

    def test_cdn_redirect_is_refused(self):
        self.assertIsNone(stage.NoRedirect().redirect_request(None))


if __name__ == "__main__":
    unittest.main()
