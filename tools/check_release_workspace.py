#!/usr/bin/env python3
"""Check one original V70 build in an explicitly selected operator home, offline."""
import argparse
import json
from pathlib import Path
import stat
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import check_release_inputs as audit


# The public rebuild checks these circuit bytes before testing its own keys.
# The release inventory still checks both original deployment verifiers.
RECORD = audit.DEPLOYMENT / 'circuit.sha256'
RECORD_SHA256 = '8eadf8dcd8b4423c383e9013ed06c925a8b4433ae83cfbe84265d333270e5cc4'


class SelectionError(ValueError):
    """Fixed labels only. Never return operator paths or raw exceptions."""


def one_directory(parent, prefix, label):
    # Count every matching entry, even a link or an incomplete second build.
    # Do not silently select the latest run or follow paths from a manifest.
    matches = (entry for entry in parent.iterdir() if entry.name.startswith(prefix))
    path = next(matches, None)
    if path is None:
        raise SelectionError(label + '_missing')
    if next(matches, None) is not None:
        raise SelectionError(label + '_ambiguous')
    if path.name == prefix or not stat.S_ISDIR(path.lstat().st_mode):
        raise SelectionError(label + '_invalid')
    return path


def inspect(operator_home, ptau=None):
    try:
        audit.require(operator_home.is_absolute() and '..' not in operator_home.parts
                      and operator_home != operator_home.parent)
        for parent in (*reversed(operator_home.parents), operator_home):
            audit.require(stat.S_ISDIR(parent.lstat().st_mode))
        workspace = one_directory(operator_home, 'ghost-amm-atomic-cpi.', 'workspace')
        bundle = one_directory(workspace, 'launchpad-v70.', 'v70')
        if audit.sha(audit.read(RECORD).encode()) != RECORD_SHA256:
            raise SelectionError('circuit_record_mismatch')
    except SelectionError as error:
        return dict(audit.inventory(), workspace_status=str(error))
    except audit.ERRORS:
        return dict(audit.inventory(), workspace_status='invalid_or_unreadable')
    report = audit.inventory(bundle=bundle, values=operator_home / 'ghost-values.txt',
                             ptau=ptau or operator_home / audit.POWER, circuits=RECORD)
    return dict(report, workspace_status='selected')


def main():
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument('operator_home', type=Path, help='Absolute home directory containing one original workspace')
    parser.add_argument('--ptau', type=Path, help='Absolute path if the public power-15 file is elsewhere')
    report = inspect(**vars(parser.parse_args()))
    print(json.dumps(report, indent=2, sort_keys=True))
    return 0 if report['inventory_ok'] else 2


if __name__ == '__main__':
    sys.exit(main())
