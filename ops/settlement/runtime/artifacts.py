"""Bind the immutable runtime files to an independently approved release.

The operator stores only the V70 inventory inputs under v70/. The trusted
checkout, its locked SDK, node and approval record stay outside this tree.
--print-pins measures candidate files for comparison. It cannot approve them.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import stat
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "tools"))
import check_release_inputs as audit
from settlement_inputs import digest, read, require

BINARIES = {"worker": "ghost-service", "signer": "ghost-fee-signer", "xark": "xark"}
PINS = frozenset((*BINARIES, "values", "circuits", *audit.PROJECT))


def _entry(path, *, ancestor=False):
    """Check each directory before descending. The service runs unprivileged."""
    info = path.lstat()
    require(info.st_uid == 0)
    if ancestor:
        require(stat.S_ISDIR(info.st_mode) and not info.st_mode & 0o022)
        return
    require(not info.st_mode & 0o7222)  # no writes, set-ID or sticky entries
    if stat.S_ISDIR(info.st_mode):
        return True
    require(stat.S_ISREG(info.st_mode) and info.st_nlink == 1)
    return False


def _walk(folder):
    for path in sorted(folder.iterdir()):
        directory = _entry(path)
        yield path, directory
        if directory:
            yield from _walk(path)


def _paths(release):
    require(isinstance(release, Path) and release.is_absolute() and ".." not in release.parts)
    require(not release.is_relative_to(audit.ROOT) and not audit.ROOT.is_relative_to(release))
    for parent in reversed(release.parents):
        _entry(parent, ancestor=True)
    require(_entry(release))
    binaries = {name: release / "bin" / file for name, file in BINARIES.items()}
    projects = {name: release / "v70" / folder for name, folder in audit.PROJECT.items()}
    return {**binaries, **projects, "values": release / "values", "circuits": release / "circuit.sha256"}


def _measure(release, paths):
    # Hash every project entry in sorted depth-first order. Length-independent
    # framing covers relative names, empty directories, schemas and proving keys.
    projects = {name: hashlib.sha256() for name in audit.PROJECT}
    for path, directory in _walk(release):
        for name, h in projects.items():
            project = paths[name]
            if path != project and path.is_relative_to(project):
                h.update(b"D" if directory else b"F")
                h.update(os.fsencode(path.relative_to(project)) + b"\0")
                if not directory:
                    h.update(bytes.fromhex(digest(path)))
    for name in projects:
        require(paths[name].is_dir() and any(paths[name].iterdir()))
    for name in BINARIES:
        binary = paths[name]
        require(binary.is_file() and binary.stat().st_size and os.access(binary, os.X_OK))
        require("security.capability" not in os.listxattr(binary, follow_symlinks=False))
    result = {k: digest(v) for k, v in paths.items() if k not in projects}
    result.update({k: h.hexdigest() for k, h in projects.items()})
    return result


def validate(release: Path, pins: dict) -> dict:
    """Return exact worker arguments after all seven pins and nine inventory checks."""
    try:
        require(type(pins) is dict and pins.keys() == PINS)
        require(all(type(v) is str and re.fullmatch("[0-9a-f]{64}", v) for v in pins.values()))
        paths = _paths(release)
        require(_measure(release, paths) == pins)
        node = shutil.which("node")
        require(node and not Path(node).resolve().is_relative_to(release))
        result = audit.inventory(bundle=release / "v70", values=paths["values"],
                                 ptau=release / audit.POWER, circuits=paths["circuits"])
        require(result["inventory_ok"] is True and result["platform_owner_status"] == "matched")
        # The owner hash alone omits the viewing key. Bind all 99 address bytes
        # to the independently pinned values file used by the SDK check.
        values = read(paths["values"])
        require(audit.sha(values.encode()) == pins["values"])
        platform = values.splitlines()[2].removeprefix("platform ")
        require(re.fullmatch("[a-f0-9]{198}", platform))
        return {k: paths[k] for k in (*BINARIES, *audit.PROJECT)} | {"platform": platform}
    except (OSError, ValueError, RuntimeError, IndexError, KeyError):
        raise ValueError("Release artifact validation failed") from None


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument("--print-pins", type=Path, required=True, metavar="RELEASE")
    release = parser.parse_args().print_pins
    try:
        print(json.dumps(_measure(release, _paths(release)), indent=2, sort_keys=True))
    except (OSError, ValueError, RuntimeError):
        sys.exit("Cannot measure release artifacts.")
