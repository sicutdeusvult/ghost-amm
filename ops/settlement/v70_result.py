#!/usr/bin/env python3
"""Offline, operator-reported evidence for the 0944461 V70 rehearsal only."""
import hashlib
import json
import os
from pathlib import Path
import re
import stat
import sys

SOURCE = '0944461f86e727a3647919d13a6946512548d1f8'
PINS = {
    'docs/review.sha256': '0554807a92e842bbd0c1ca4c2625b20b11d24c25b7bca2e723304c1cec629269',
    'ghost-worker-linux-x86_64.zip': 'e74a2db490b206f2f3bc87a3cd32bddd622fa7d343819b2cf5f0c892550930ea',
    'ghost-service': '8128a2bc4a3755a66b48684178e0f396568559e89aba37b03db0ff58ce6f638d',
    'worker_fixture': '0b08c2c39e61b8e1b9cde11f92687c6937ca1dd08bb056d0386a2b89e937c314',
}
OPERATOR_ZIP = '22cf97f5f7e0cf9b309bed0666ab22c899a68388fb43f55f56121d1d36e7abc1'
MAX_OUTPUT = 512 * 1024
STARTUP = dict(validator_ready=True, fresh_genesis=True, both_images_matched=True,
               slots_advanced=True, transactions_sent=0, release='BLOCKED')
EXPECTED = dict(
    synthetic=True, validator_executed=True, finalized=25, expected_rejections=3,
    settlement_proofs=6, release='BLOCKED', worker_restarts=2, sell_confirmation_interrupted=True,
    original_sell_reconciled=True, sell_intent_matched=True, restart_submissions=0,
    worker_transactions=5, market_version=5, graduated=True, fills=2,
    creator_fee_lamports=1341348333, platform_fee_lamports=3129812778,
    seller_exit_lamports=27995459653, creator_exit_lamports=670674166,
    duplicate_claims_rejected=2, refunded_lamports=100000000, leaves=24, gnark_version_warning=True)
LABELS = (
    'Register via CPI', 'Non-governance activation', 'Tree step 1', 'Tree step 2', 'Tree step 3',
    'Tree step 4', 'Issue ECHO to creator', 'Create ECHO asset counter', 'Register ECHO',
    'Local governance activation', 'Roll back repeated ECHO funding', 'Create and fund ECHO',
    'Repeated creation deposit from empty account', 'Fund worker', 'Worker opening', 'Buy deposit',
    'Worker buy fill', 'Sell order', 'Worker sell fill', 'Worker creator claim', 'Worker platform claim',
    'Seller SOL withdrawal', 'Creator SOL withdrawal', 'Expired deposit', 'Worker refund')
REJECTED = {1: 7003, 10: 1, 12: 1}
# Only the preamble and the progress messages between rows can contain variable diagnostics.
ROW = re.compile(r'([0-9]{1,10}) ([A-Za-z0-9 -]{1,64}) (ok|rejected \([0-9]+\)) ([0-9]{1,5}) bytes ([0-9]{1,7}) CU')
PREAMBLE = (
    'CI archive and both Linux executables verified. Synthetic use only.', 'docs/review.sha256: OK',
    'Finalized public program images match. Pool snapshot ready.',
    'All six SPR files verified. No release gates executed.')
MARKERS = (
    'Checking Agave, deployed images and CI executables.', 'Isolated step startup',
    'Checking market and refund projects against V70.', 'Checking gnark versions independently per key.',
    'Running the settlement worker in a new private namespace.',
    'Prover ready, four keys loaded and verified.', 'gnark version warning remains open.',
    'Starting synthetic ECHO settlement. Release remains blocked.', 'Preparing V70 opening through the worker.',
    'Recovered completed buy, reserves and fee ledgers without a new transaction.',
    'Interrupting sell after send acknowledgement, before confirmation reply.',
    'Original sell signature and payout reconciled. Restart submitted nothing.',
    'settle 25 finalized')


def require(condition):
    if not condition:
        raise ValueError('incomplete or inconsistent evidence')


def archive_hash(path):
    with os.fdopen(os.open(path, os.O_RDONLY | os.O_NONBLOCK | os.O_NOFOLLOW), 'rb') as stream:
        info = os.fstat(stream.fileno())
        require(stat.S_ISREG(info.st_mode) and 0 < info.st_size <= 96 * 1024 * 1024)
        digest = hashlib.sha256()
        for _ in range((info.st_size + 65535) // 65536):
            digest.update(stream.read(65536))
        require(not stream.read(1))
    value = digest.hexdigest()
    require(value in (PINS['ghost-worker-linux-x86_64.zip'], OPERATOR_ZIP))
    return value


def unique(pairs):
    result = dict(pairs)
    require(len(result) == len(pairs))
    return result


def exact(body, expected):
    value = json.loads(body, object_pairs_hook=unique)
    # JSON canonicalization distinguishes true, 1 and 1.0 at every depth.
    require(json.dumps(value, sort_keys=True) == json.dumps(expected, sort_keys=True))


def gnark_report():
    # Expected stdout of gnark.diagnose for the historical four files.
    keys = {}
    for family in ('ring_1_2', 'ring_2_4', 'ring_3_4', 'eddsa_ring_1_2'):
        mismatch = family.startswith('ring_')
        keys['transfer_' + family + '.key'] = dict(
            mismatch=mismatch, warning_count=int(mismatch),
            reported_binary='0.16.4' if mismatch else None,
            reported_object='0.16.3' if mismatch else None,
            warning_versions=['0.16.3', '0.16.4'] if mismatch else [],
            key_version_markers=['0.16.3' if mismatch else '0.16.4'])
    return dict(gnark_binary='0.16.4', keys=keys, mismatched_keys=3,
                markers_explain_warnings=True, gnark_version_warning=True, release='BLOCKED')


def check_transcript(transcript, exit_code):
    require(type(transcript) is bytes and 0 < len(transcript) <= MAX_OUTPUT)
    lines = transcript.decode('utf-8').splitlines()
    # CLI reads the replay-candidate.sh EXIT trap. Integrated callers can
    # instead supply the checked subprocess return code.
    if exit_code is not None:
        require(type(exit_code) is int and exit_code == 0)
    if lines[-1] == 'Exit code 0':
        lines.pop()
    else:
        require(exit_code == 0)
    require(not any(line.startswith('Exit code ') for line in lines))
    require([line for line in lines if line in MARKERS] == list(MARKERS))
    places = [lines.index(item) for item in MARKERS]
    if exit_code is None or any(line in PREAMBLE for line in lines):
        require([line for line in lines if line in PREAMBLE] == list(PREAMBLE))
        require(lines.index(PREAMBLE[-1]) < places[0])
    exact(lines[places[2] - 1], STARTUP)
    exact('\n'.join(lines[places[3]+1:places[4]]), gnark_report())
    exact('\n'.join(lines[places[-1]+1:]), EXPECTED)

    rows = [(i, match) for i, line in enumerate(lines) if (match := ROW.fullmatch(line))]
    require(len(rows) == len(LABELS) and places[7] < rows[0][0] and rows[-1][0] < places[-1])
    require(rows[13][0] < places[8] < rows[14][0] and rows[16][0] < places[9] < rows[17][0]
            and rows[17][0] < places[10] < rows[18][0] < places[11] < rows[19][0])
    previous = 0
    for i, (_, row) in enumerate(rows):
        slot, label, status, size, units = row.groups()
        require(label == LABELS[i] and status == (f'rejected ({REJECTED[i]})' if i in REJECTED else 'ok'))
        require(0 < int(size) <= 4096 and 0 < int(slot) and int(slot) >= previous)
        if i >= 13:
            require(previous < int(slot) and 0 < int(units) <= 500_000)
        previous = int(slot)


def validate(transcript: bytes, archive: Path, *, exit_code=None) -> dict:
    """Check a local report against known outputs. Cannot attest what executed."""
    try:
        check_transcript(transcript, exit_code)
        digest = archive_hash(archive)
    except (OSError, ValueError, TypeError, RecursionError, IndexError, OverflowError):
        raise ValueError('V70 evidence rejected') from None
    # Emit only predeclared public fields. Never include log excerpts or paths.
    return dict(schema=1, evidence='operator_report', source=SOURCE, sha256=dict(PINS),
                supplied_archive_sha256=digest, summary=dict(EXPECTED),
                independently_verified=False, release='BLOCKED')


def main():
    try:
        require(len(sys.argv) == 2)
        result = validate(sys.stdin.buffer.read(MAX_OUTPUT + 1), Path(sys.argv[1]))
    except (ValueError, OSError):
        print('V70 evidence rejected. Keep the transcript private.', file=sys.stderr)
        return 2
    print(json.dumps(result, indent=2))
    return 0


if __name__ == '__main__':
    sys.exit(main())
