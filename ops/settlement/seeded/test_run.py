"""Public guards on the disposable run and its redacted receipt comparison."""
import hashlib
import json
from pathlib import Path
import runpy
import sys
import tempfile
import unittest

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
api = runpy.run_path(str(HERE / 'run.py'))
check = runpy.run_path(str(HERE / 'inside.py'))['evidence']
import v70_result as reference
import worker_control


def ledger():
    rows = [dict(label=label, code=reference.REJECTED.get(i), slot=i+1,
                 digest=hashlib.sha256(bytes([i])).hexdigest(),
                 signature='1' * (64 + i), units=100, lamports=5000)
            for i, label in enumerate(reference.LABELS)]
    return dict(genesis='a'*32, mode='settle', finalized=25,
                settlement=dict(worker_control.EXPECTED), transactions=rows)


class Synthetic(unittest.TestCase):
    def test_isolated_identity(self):
        with tempfile.TemporaryDirectory(dir=api['ROOT'].parent) as work:
            root = Path(work) / 'test'
            api['sources'](root)
            self.assertEqual(json.loads((root / 'deployments/mainnet/constants.json').read_text())['id'],
                             '54' * 32)
            with self.assertRaises(SystemExit):
                api['sources'](root)

    def test_recorded_operator_reference(self):
        path = api['ROOT'] / 'docs/evidence/worker-0944461-v70.json'
        doc = json.loads(path.read_bytes(), object_pairs_hook=reference.unique)
        self.assertEqual(doc['source'], reference.SOURCE)
        self.assertEqual(doc['evidence'], 'operator_report')
        self.assertEqual(doc['sha256'], reference.PINS)
        reference.exact(json.dumps(doc['summary']), reference.EXPECTED)

    def test_comparison(self):
        result = check(ledger(), True)
        self.assertEqual(result['summary'], reference.EXPECTED)
        self.assertEqual(len(result['receipts']), 25)
        for row in result['receipts']:
            self.assertEqual(set(row), {'label', 'code', 'units', 'lamports'})

    def test_receipt_mismatch(self):
        for i, key, value in [(0, 'label', 'invalid'), (1, 'code', 0), (10, 'code', True),
                              (3, 'signature', '1'*64), (5, 'slot', 1), (12, 'units', 0),
                              (4, 'digest', ledger()['transactions'][0]['digest'])]:
            with self.subTest(field=key), self.assertRaises((SystemExit, ValueError)):
                doc = ledger()
                doc['transactions'][i][key] = value
                check(doc, True)

    def test_accounting_mismatch(self):
        for key, value in [('market_version', 4), ('restart_submissions', False),
                           ('refunded_lamports', 0), ('original_sell_reconciled', False)]:
            with self.subTest(field=key), self.assertRaises(SystemExit):
                doc = ledger()
                doc['settlement'][key] = value
                check(doc, True)
        with self.assertRaises(ValueError):
            check(ledger(), False)
        with self.assertRaises(SystemExit):
            check(dict(ledger(), genesis='5eykt4UsFv8P8NJdTREpY1vzqKqZKvdpKuc147dw2N9d'), True)


if __name__ == '__main__':
    unittest.main()
