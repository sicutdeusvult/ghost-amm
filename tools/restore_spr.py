#!/usr/bin/env python3
"""Verify or recover the public SPR files for local Ghost V68A testing.

Offline by default. Never executes the downloaded prover or invokes a wallet.
"""
import argparse
import http.client
import os
from pathlib import Path
import stat
import sys
import tempfile
import urllib.parse
import urllib.request

from settlement_inputs import KEYS, POOL, PROVER, ROOT, digest


RELEASE = "https://github.com/helius-labs/privacy-rings/releases/download/"
CDN = "https://d3gbdb0egjwcw9.cloudfront.net/proving-keys/78751f5d1c591777/"
KEY_SIZES = {
    "transfer_eddsa_ring_1_2.key": 89_967_710,
    "transfer_ring_1_2.key": 9_278_456,
    "transfer_ring_2_4.key": 17_437_749,
    "transfer_ring_3_4.key": 25_460_471,
}
# Relative output path, upstream URL, exact byte length, SHA-256 from the inventory.
FILES = [
    ("prover", RELEASE + "cli-v0.10.0/prover-linux-x64-cli-v0.10.0", 33_894_524, PROVER),
    ("spp.so", RELEASE + "shielded-pool-v1.0.0/shielded_pool_program.so", 634_120, POOL),
    *(("keys/" + name, CDN + name, size, KEYS[name]) for name, size in KEY_SIZES.items()),
]


class ReleaseRedirect(urllib.request.HTTPRedirectHandler):
    """Only allow the release download redirect, never a downgrade or mirror."""

    def redirect_request(self, req, fp, code, msg, headers, newurl):
        target = urllib.parse.urlsplit(newurl)
        if (not req.full_url.startswith(RELEASE) or target.scheme != "https"
                or target.netloc != "release-assets.githubusercontent.com"):
            raise ValueError("unexpected redirect")
        return super().redirect_request(req, fp, code, msg, headers, newurl)


def directory(path, fetch):
    if path.is_symlink():
        raise ValueError("refusing a linked directory")
    if fetch:
        path.mkdir(mode=0o700, exist_ok=True)
    info = path.stat()
    if not stat.S_ISDIR(info.st_mode):
        raise ValueError("expected a directory")
    if fetch and (info.st_uid != os.getuid() or info.st_mode & 0o022):
        raise ValueError("use a directory owned by you and writable only by you")


def check(path, size, sha):
    info = path.lstat()
    if not stat.S_ISREG(info.st_mode) or info.st_size != size or digest(path) != sha:
        raise ValueError("invalid file type, length or SHA-256")


def download(path, url, size, sha):
    opener = urllib.request.build_opener(ReleaseRedirect())
    with opener.open(url, timeout=90) as response:
        if response.status != 200 or int(response.headers.get("Content-Length", size)) != size:
            raise ValueError("unexpected response status or length")
        with tempfile.NamedTemporaryFile(dir=path.parent) as tmp:
            remaining = size
            while remaining:
                data = response.read(min(remaining, 1024 * 1024))
                if not data:
                    raise ValueError("truncated download")
                tmp.write(data)
                remaining -= len(data)
            if response.read(1):
                raise ValueError("oversized download")
            tmp.flush()
            check(Path(tmp.name), size, sha)
            if path.name == "prover":
                os.fchmod(tmp.fileno(), 0o700)
            # Atomic publication on the same filesystem, without replacing an existing entry.
            os.link(tmp.name, path)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", type=Path, help="Dedicated directory outside the checkout")
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--check", action="store_true", help="Verify existing files offline (default)")
    modes.add_argument("--fetch", action="store_true", help="Download missing public inputs over HTTPS")
    args = parser.parse_args()
    current = "destination"
    try:
        out = Path(os.path.abspath(args.destination))
        if (args.destination.resolve() != out or out == ROOT or ROOT in out.parents
                or any(p.is_symlink() for p in (out, *out.parents))):
            raise ValueError("choose a path outside the checkout without symlinks")
        directory(out, args.fetch)
        directory(out / "keys", args.fetch)
        pending = []
        for current, url, size, sha in FILES:
            path = out / current
            if args.fetch and not os.path.lexists(path):
                pending.append((current, url, size, sha))
            else:
                check(path, size, sha)
                print("Verified", current)
        for current, url, size, sha in pending:
            print("Fetching", current, flush=True)
            download(out / current, url, size, sha)
            print("Verified", current)
    except (OSError, ValueError, RuntimeError, http.client.HTTPException) as exc:
        # A release redirect can contain a signed URL. Keep network error details private.
        reason = str(exc) if type(exc) is ValueError else type(exc).__name__
        print(f"Cannot restore {current} ({reason})", file=sys.stderr)
        return 2
    print("All six SPR files verified. No release gates executed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
