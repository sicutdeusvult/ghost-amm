"""Inspect exact settlement release bytes offline or verify two detached signatures.

Use absolute Linux paths. Measure the seven pins independently and obtain both
public keys from trusted sources outside the candidate. Never supply a private key.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import stat
import sys
import time

sys.path.insert(0, str(Path(__file__).resolve().parent))
import host_check
import supervisor as s

ROLES = ('reviewer', 'owner')


def read(path, size=None):
    """Bound each read and reject links, special files and changes during the read."""
    with host_check._directory(path.parent) as parent:
        info = os.stat(path.name, dir_fd=parent, follow_symlinks=False)
        s.require(stat.S_ISREG(info.st_mode) and info.st_nlink == 1
                  and 0 < info.st_size <= s.MAX_DOC
                  and (size is None or info.st_size == size), 'file_type')
        with os.fdopen(os.open(path.name, s.guard.READ, dir_fd=parent), 'rb') as stream:
            data = stream.read(info.st_size + 1)
            end = os.fstat(stream.fileno())
        s.require(os.path.samestat(info, end) and len(data) == info.st_size == end.st_size
                  and info.st_ctime_ns == end.st_ctime_ns, 'changed_file')
        return data


class Parser(argparse.ArgumentParser):
    def error(self, message):
        # argparse errors can include the supplied paths and other input.
        raise s.guard.Hold('arguments')


def arguments(argv):
    parser = Parser(description=__doc__, allow_abbrev=False)
    modes = parser.add_subparsers(dest='mode', required=True)
    for mode in ('inspect', 'verify'):
        cmd = modes.add_parser(mode, allow_abbrev=False)
        for name in ('release', 'report', 'pins'):
            cmd.add_argument('--' + name, type=Path, action='append', required=True)
        if mode == 'verify':
            for role in ROLES:
                for ext in ('pub', 'sig'):
                    cmd.add_argument(f'--{role}-{ext}', type=Path, action='append', required=True)
    fields = vars(parser.parse_args(argv))
    mode = fields.pop('mode')
    s.require(all(len(items) == 1 for items in fields.values()), 'duplicate_argument')
    return mode, {name: items[0] for name, items in fields.items()}


def main(argv=None):
    result = dict(release='BLOCKED', release_authorized=False,
                  checks_passed=False, signatures_verified=False)
    stage = 'arguments'
    try:
        mode, paths = arguments(argv)
        stage = 'documents'
        raw, report = read(paths['release']), read(paths['report'])
        stage = 'pins'
        measured = json.loads(read(paths['pins']).decode('ascii'), object_pairs_hook=s.snapshot.unique,
                              parse_constant=s.observer._invalid)
        if mode == 'verify':
            stage = 'signatures_or_release'
            keys = [read(paths[role + '_pub'], 32) for role in ROLES]
            signatures = [read(paths[role + '_sig'], 64) for role in ROLES]
            plan, _ = s.verify(raw, report, keys, signatures)
        else:
            stage = 'release_or_report'
            plan, _ = s.parse_release(raw, report)
        stage = 'pins'
        s.require(plan['pins'] == measured, 'artifact_mismatch')
        stage = 'expiry'
        s.require(int(time.time()) < plan['expires_unix'], 'expired')
        result.update(checks_passed=True, signatures_verified=(mode == 'verify'),
                      release_sha256=hashlib.sha256(raw).hexdigest(),
                      report_sha256=plan['report_sha256'],
                      payload_sha256=hashlib.sha256(s.DOMAIN + raw).hexdigest())
    except Exception:
        # Never include operator values, paths, SDK messages or parser errors.
        result['failed_stage'] = stage
    print(json.dumps(result, sort_keys=True))
    return 0 if result['checks_passed'] else 2


if __name__ == '__main__':
    sys.exit(main())
