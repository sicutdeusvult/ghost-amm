"""Offline transcript fixtures only. No rehearsal results are produced here."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path[:0] = [str(HERE), str(ROOT / 'tools/proof-review')]
import gnark
import v70_result as v
import worker_control
import wsl

CONTROL = json.loads((ROOT / 'docs/evidence/worker-0944461.json').read_text())
EARLIER = json.loads((ROOT / 'docs/evidence/worker-6b5be48.json').read_text())


def simulated():
    """Generate an independent stdout fixture from existing synthetic harness outputs."""
    messages = [
        'CI archive and both Linux executables verified. Synthetic use only.', 'docs/review.sha256: OK',
        'Finalized public program images match. Pool snapshot ready.',
        'All six SPR files verified. No release gates executed.',
        'Checking Agave, deployed images and CI executables.', 'Isolated step startup',
        'Local genesis PRIVATE both loaded program images match',
        '{"validator_ready":true,"fresh_genesis":true,"both_images_matched":true,'
        '"slots_advanced":true,"transactions_sent":0,"release":"BLOCKED"}',
        'Checking market and refund projects against V70.', 'Checking gnark versions independently per key.',
        json.dumps(v.gnark_report(), indent=2), 'Running the settlement worker in a new private namespace.',
        'Prover ready, four keys loaded and verified.', 'gnark version warning remains open.',
        'Starting synthetic ECHO settlement. Release remains blocked.',
        'Local genesis PRIVATE-SLOT both loaded program images match']
    notes = {14: 'Preparing V70 opening through the worker.',
             17: 'Recovered completed buy, reserves and fee ledgers without a new transaction.',
             18: 'Interrupting sell after send acknowledgement, before confirmation reply.',
             19: 'Original sell signature and payout reconciled. Restart submitted nothing.',
             24: 'Proving and delivering worker refund'}
    for i, label in enumerate([*v.LABELS[:13], *worker_control.LABELS]):
        if i in notes:
            messages.append(notes[i])
        status = {1:'rejected (7003)', 10:'rejected (1)', 12:'rejected (1)'}.get(i, 'ok')
        messages.append(f'{65+i} {label} {status} 1238 bytes 253493 CU')
    messages.extend(['settle 25 finalized', json.dumps(EARLIER, indent=2), 'Exit code 0'])
    return ('\n'.join(messages) + '\n').encode()


class Results(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.archive = Path(temp.name) / 'fake.zip'
        self.archive.write_bytes(b'fake CI archive')
        self.original = simulated()
        self.fake_pin = hashlib.sha256(self.archive.read_bytes()).hexdigest()

    def parse(self, blob, **kwargs):
        with patch.object(v, 'OPERATOR_ZIP', self.fake_pin):
            return v.validate(blob, self.archive, **kwargs)

    def test_pins_match_record_and_launcher(self):
        self.assertEqual(v.SOURCE, CONTROL['source'])
        self.assertEqual(v.PINS, CONTROL['sha256'])
        launcher = (HERE / 'replay-candidate.sh').read_text()
        for pin in [v.SOURCE, *v.PINS.values()]:
            self.assertIn('=' + pin + '\n', launcher)
        self.assertEqual(v.EXPECTED, EARLIER)
        for key, value in worker_control.EXPECTED.items():
            self.assertEqual(v.EXPECTED[key], value)
            self.assertIs(type(value), type(v.EXPECTED[key]))

    def test_published_operator_summary_matches_candidate(self):
        # Compare the public projection only. This cannot attest to the underlying ledger.
        report = (ROOT / 'docs/evidence/worker-0944461-v70.json').read_text()
        v.exact(report, dict(schema=1, evidence='operator_report', source=CONTROL['source'],
                             sha256=CONTROL['sha256'], independently_verified=False, release='BLOCKED',
                             supplied_archive_sha256=CONTROL['sha256']['ghost-worker-linux-x86_64.zip'],
                             summary=v.EXPECTED))
        self.assertEqual(CONTROL['workerControl']['finalized'], 15)
        self.assertEqual(CONTROL['workerControl']['settlement_proofs'], 0)

    def test_original_workspace_replay_matches_both_revisions(self):
        # Compare only the sanitized operator record. No private inputs or ledger.
        evidence = ROOT / 'docs/evidence'
        earlier = json.loads((evidence / 'worker-0944461-v70.json').read_text())
        self.assertNotIn('harness', earlier)
        harness = dict(source=wsl.HARNESS, manifest_sha256=wsl.REVIEW)
        report = (evidence / '2026-12-20-v70-replay.json').read_text()
        v.exact(report, dict(evidence=dict(earlier, harness=harness),
                             inventory_ok=True, owner='matched', passed=9, total=9,
                             failed_or_unchecked=[], missing_or_mismatched_tools=[],
                             replay='matched', worker='matched', release='BLOCKED'))

    def test_gnark_shape_matches_pinned_diagnostic(self):
        expected = v.gnark_report()
        for name, row in expected['keys'].items():
            data = b'Successfully preloaded all keys count=1\n'
            if 'eddsa' not in name:
                data += b'gnark version (binary) mismatch! binary=0.16.4 object=0.16.3\n'
            self.assertEqual(gnark.summary(data), {k:val for k,val in row.items() if k != 'key_version_markers'})

    def test_output_is_sanitized_and_operator_only(self):
        result = self.parse(self.original)
        self.assertEqual(result['summary'], EARLIER)
        self.assertTrue(result['summary']['gnark_version_warning'])
        self.assertFalse(result['independently_verified'])
        self.assertEqual(result['release'], 'BLOCKED')
        self.assertEqual(result['evidence'], 'operator_report')
        self.assertNotIn('PRIVATE', json.dumps(result))
        self.assertNotIn(str(self.archive), json.dumps(result))
        self.assertEqual(self.parse(self.original.replace(b'\n', b'\r\n')), result)

    def test_explicit_child_status_or_bash_trap_required(self):
        short = self.original.removesuffix(b'Exit code 0\n')
        self.assertEqual(self.parse(short, exit_code=0), self.parse(self.original))
        with self.assertRaises(ValueError):
            self.parse(short)
        for code in (False, 1, -9, 0.0, '0'):
            with self.assertRaises(ValueError):
                self.parse(self.original, exit_code=code)
        with self.assertRaises(ValueError):
            self.parse(short + b'Exit code 1\n', exit_code=0)

    def test_direct_settlement_requires_external_exit_status(self):
        body = self.original[self.original.index(b'Checking Agave,'):]
        with self.assertRaises(ValueError):
            self.parse(body)
        self.assertEqual(self.parse(body.removesuffix(b'Exit code 0\n'), exit_code=0), self.parse(self.original))

    def test_wrong_archive_and_symlink(self):
        with self.assertRaises(ValueError):
            v.validate(self.original, self.archive)
        link = self.archive.with_suffix('.link')
        link.symlink_to(self.archive)
        self.archive = link
        with self.assertRaises(ValueError):
            self.parse(self.original)

    def test_both_pinned_archive_kinds(self):
        with patch.dict(v.PINS, {'ghost-worker-linux-x86_64.zip': self.fake_pin}):
            self.assertEqual(v.validate(self.original, self.archive)['supplied_archive_sha256'], self.fake_pin)

    def test_control_only_and_summary_only_rejected(self):
        for doc in (CONTROL, CONTROL['workerControl'], EARLIER):
            with self.assertRaises(ValueError):
                self.parse(json.dumps(doc).encode() + b'\nExit code 0\n')

    def test_truncation_ambiguity_and_excess_input(self):
        for blob in (b'', self.original[1100:], self.original[:-70], self.original * 2, b'\xff',
                     self.original+b'garbage', b'['*2000, b'x'*v.MAX_OUTPUT + self.original):
            with self.assertRaises(ValueError):
                self.parse(blob)

    def test_wrong_fields_types_duplicate_keys_and_missing_steps(self):
        for old, new in (
                (b'"restart_submissions": 0',b'"restart_submissions": 1'),
                (b'"fills": 2',b'"fills": 2.0'),
                (b'"graduated": true',b'"graduated": 1'),
                (b'"gnark_version_warning": true',b'"gnark_version_warning": false'),
                (b'"expected_rejections": 3',b'"expected_rejections": 2, "expected_rejections": 3'),
                (b'"worker_restarts": 2',b'"worker_restarts": 2, "PRIVATE": true'),
                (b'"reported_object": "0.16.3"',b'"reported_object": "0.16.4"'),
                (b'"transactions_sent":0',b'"transactions_sent":false'),
                (b'docs/review.sha256: OK',b'docs/review.sha256: FAILED'),
                (b'Interrupting sell',b'no interruption'), (b'rejected (7003)',b'ok'),
                (b'Worker opening ok',b'Worker opening rejected (1)'),
                (b'89 Worker refund',b'88 Worker refund'),
                (b'Worker refund ok 1238 bytes 253493 CU',b'Worker refund ok 1238 bytes 500001 CU'),
                (b'89 Worker refund ok 1238 bytes 253493 CU\n',b''),
                (b'settle 25 finalized',b'worker 15 finalized'),
                (b'"release": "BLOCKED"',b'"release": "APPROVED"')):
            self.assertIn(old, self.original)
            with self.subTest(old=old), self.assertRaises(ValueError):
                self.parse(self.original.replace(old,new))

    def test_cli_fails_privately(self):
        command = [sys.executable, '-I','-B', str(HERE / 'v70_result.py'), '/missing/PRIVATE']
        for blob in (self.original, b'PRIVATE invalid input'):
            result = subprocess.run(command, input=blob, capture_output=True, timeout=10)
            self.assertEqual(result.returncode, 2)
            self.assertEqual(result.stdout, b'')
            self.assertNotIn(b'PRIVATE', result.stderr)


if __name__ == '__main__':
    unittest.main()
