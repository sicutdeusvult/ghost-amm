"""Offline release binding checks using disposable public files and no executable inputs."""
import os
from pathlib import Path
import stat
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import artifacts as a


class Artifacts(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory(dir=a.audit.ROOT.parent)
        self.addCleanup(tmp.cleanup)
        self.release = Path(tmp.name).resolve() / "release"
        self.platform = "ab" * 99
        for file in a.BINARIES.values():
            self.put("bin/" + file, file, 0o555)
        for folder in a.audit.PROJECT.values():
            self.put(f"v70/{folder}/src/lib.rs", folder)
            self.put(f"v70/{folder}/target/schema.json", "{}")
        self.put("values", f"GHOST values 1\nprogram test\nplatform {self.platform}\n")
        self.put("circuit.sha256", "synthetic")
        self.put(a.audit.POWER, "synthetic")
        # Simulate root ownership on the test runner. Real path types, links,
        # executable access, file bytes and file permissions still apply.
        lstat = Path.lstat
        self.foreign = None
        self.writable = None

        def metadata(path):
            original = lstat(path)
            fields = list(original)
            fields[stat.ST_UID] = 1001 if path == self.foreign else 0
            if stat.S_ISDIR(original.st_mode):
                fields[stat.ST_MODE] &= ~0o7222
            if path == self.writable:
                fields[stat.ST_MODE] |= 0o020
            return os.stat_result(fields)

        self.enter(patch.object(Path, "lstat", metadata))
        self.enter(patch.object(a.shutil, "which", return_value="/usr/bin/node"))
        self.pins = a._measure(self.release, a._paths(self.release))

    def enter(self, context):
        context.start()
        self.addCleanup(context.stop)

    def put(self, name, data, mode=0o444):
        path = self.release / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(data)
        path.chmod(mode)

    def reject(self, pins=None):
        with self.assertRaisesRegex(ValueError, "^Release artifact validation failed$"):
            a.validate(self.release, self.pins if pins is None else pins)

    @patch.object(a.audit, "inventory", return_value={"inventory_ok": True, "platform_owner_status": "matched"})
    def test_exact_paths_and_platform(self, audit):
        self.assertEqual(self.pins.keys(), a.PINS)
        verified = a.validate(self.release, self.pins)
        for k, file in a.BINARIES.items():
            self.assertEqual(verified[k], self.release / "bin" / file)
        self.assertEqual(verified["market"], self.release / "v70/circuit")
        self.assertEqual(verified["refund"], self.release / "v70/refund")
        self.assertEqual(verified["platform"], self.platform)
        audit.assert_called_once_with(bundle=self.release / "v70", values=self.release / "values",
                                      ptau=self.release / a.audit.POWER, circuits=self.release / "circuit.sha256")

    @patch.object(a.audit, "inventory")
    def test_each_pin_required_and_checked_before_sdk(self, audit):
        for key in a.PINS:
            altered = self.pins.copy()
            del altered[key]
            self.reject(altered)
            self.reject(dict(self.pins, **{key: "0" * 64}))
        self.reject(dict(self.pins, extra="a" * 64))
        self.put("v70/refund/target/additional", "extra")
        self.reject()
        audit.assert_not_called()

    def test_existing_inventory_refuses_incomplete_candidate(self):
        with patch.object(a.audit.subprocess, "run") as process:
            self.reject()
            process.assert_not_called()

    @patch.object(a.audit, "inventory")
    def test_changed_or_unapproved_viewing_key(self, audit):
        audit.return_value = {"inventory_ok": True, "platform_owner_status": "input_unverified"}
        self.reject()

        def swap(**_):
            (self.release / "values").unlink()
            self.put("values", f"GHOST values 1\nprogram test\nplatform {'ab' * 98}cd\n")
            return {"inventory_ok": True, "platform_owner_status": "matched"}

        audit.side_effect = swap
        self.reject()

    @patch.object(a.audit, "inventory")
    def test_ownership_modes_links_and_special_files(self, audit):
        worker = self.release / "bin/ghost-service"
        for path in (worker, self.release, self.release.parent, self.release / "v70/refund/target"):
            self.foreign = path
            self.reject()
            self.foreign = None
            self.writable = path
            self.reject()
            self.writable = None
        for mode in (0o755, 0o4555, 0o444):
            worker.chmod(mode)
            self.reject()
        worker.chmod(0o555)
        with patch.object(a.os, "listxattr", return_value=["security.capability"]):
            self.reject()
        other = self.release / "other"
        other.symlink_to(worker)
        self.reject()
        other.unlink()
        os.mkfifo(other)
        self.reject()
        other.unlink()
        os.link(worker, other)
        self.reject()
        audit.assert_not_called()


if __name__ == "__main__":
    unittest.main()
