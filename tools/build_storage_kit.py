#!/usr/bin/env python3
"""Export just the offline host drill from a reviewed Ghost checkout."""
import argparse
from hashlib import sha256
from pathlib import Path
import re
import zipfile


ROOT = Path(__file__).resolve().parents[1]
INCLUDE = ("HOST_VOLUME.md", "guard.py", "host_volume.py", "qualify_volume.py",
           "storage_monitor.py", "test_guard.py", "test_host_volume.py",
           "test_qualify_volume.py")
RECOVERY = ("PREPARE_STORAGE.md", "prepare_storage.py", "test_prepare_storage.py",
            "BACKUP_DRILL.md", "backup_drill.py", "test_backup_drill.py",
            "RESTORE.md", "restore_drill.py", "test_restore_drill.py",
            "admission.py", "intent.py", "limits.py", "STORAGE_KIT.md")


def build(destination, *, recovery=False):
    pins = {}
    for row in (ROOT / "docs/review.sha256").read_text("utf-8").splitlines():
        value, sep, path = row.partition("  ")
        if not (re.fullmatch("[a-f0-9]{64}", value) and sep and path and path not in pins):
            raise ValueError("Malformed review manifest")
        pins[path] = value
    files = {}
    checksums = []
    for name in sorted(INCLUDE + (RECOVERY if recovery else ())):
        relative = "ops/settlement/" + name
        path = ROOT / relative
        if path.resolve(strict=True) != path or not path.is_file():
            raise ValueError("Expected reviewed regular file")
        content = path.read_bytes()
        value = sha256(content).hexdigest()
        if pins.get(relative) != value:
            raise ValueError("Unreviewed kit input " + relative)
        files[name] = content
        checksums.append(f"{value}  {name}\n")
    files["SHA256SUMS"] = "".join(checksums).encode("ascii")
    with zipfile.ZipFile(destination, "x", compression=zipfile.ZIP_STORED) as archive:
        for name, content in files.items():
            entry = zipfile.ZipInfo(name, (1980, 1, 1, 0, 0, 0))
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, content)
    return sha256(destination.read_bytes()).hexdigest()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument("destination", type=Path)
    parser.add_argument("--recovery", action="store_true",
                        help="include blank volume setup and synthetic two-disk recovery")
    args = parser.parse_args()
    print(build(args.destination, recovery=args.recovery), " " + args.destination.name)
