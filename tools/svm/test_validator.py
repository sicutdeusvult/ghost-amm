"""Offline checks for the Agave fixture, safety boundaries and receipt verification."""
import json
from hashlib import sha256
from pathlib import Path
import tempfile
import unittest
from unittest.mock import Mock, patch

import validator as v

vm = v.vm


class ReplayTest(unittest.TestCase):
    def test_isolation(self):
        for uid, devices, valid in [(0, ['lo'], False), (10, ['lo', 'eth0'], False), (10, ['lo'], True)]:
            with patch.object(v.os, 'geteuid', return_value=uid), \
                 patch.object(v.socket, 'if_nameindex', return_value=list(enumerate(devices))):
                if valid:
                    v.check_isolation()
                else:
                    with self.assertRaises(vm.CheckFailed):
                        v.check_isolation()

    def test_foreign_ledger_cannot_send(self):
        ledger = v.LocalLedger.__new__(v.LocalLedger)
        ledger.process = Mock()
        ledger.process.poll.return_value = None
        ledger.verified = False
        with patch.object(v.http.client, 'HTTPConnection') as conn, self.assertRaises(vm.CheckFailed):
            ledger.rpc('sendTransaction', [])
        conn.assert_not_called()

    def test_genesis(self):
        with tempfile.TemporaryDirectory() as work:
            folder = Path(work) / 'accounts'
            v.genesis(folder)
            records = {p.stem: json.loads(p.read_bytes())['account'] for p in folder.iterdir()}
        self.assertEqual(len(records), 4)
        self.assertEqual(records[str(vm.CONFIG)]['owner'], str(vm.POOL))
        for address in [vm.CUSTODY, vm.AUTH]:
            self.assertEqual(records[str(address)]['owner'], str(vm.SYSTEM))
            self.assertEqual(records[str(address)]['lamports'], 890880)
        self.assertNotIn(str(vm.RING), records)

    def test_deadlines(self):
        with patch.object(v.time, 'time', return_value=1_800_000_000):
            orders, roots = v.load_fixture()
            self.assertEqual((len(orders), len(roots)), (5, 5))
        for stamp in [1_797_602_524, v.DEADLINE - 600, v.DEADLINE]:
            with patch.object(v.time, 'time', return_value=stamp), self.assertRaises(vm.CheckFailed):
                v.load_fixture()

    def test_receipt_requires_same_wire_error_and_log(self):
        raw = b'public unit test'
        error = {'InstructionError': [1, {'Custom': 7008}]}
        tx = dict(slot=50, transaction=[v.b64(raw), 'base64'],
                  meta=dict(err=error, fee=5000, logMessages=[vm.POOL_CALL]))
        row = v.receipt(tx, 'buy', raw, 'test', error, [vm.POOL_CALL])
        self.assertEqual((row.code, row.fee(), row.digest), (7008, 5000, sha256(raw).hexdigest()))
        for body, result, logs in [(raw + b'x', error, []), (raw, None, []),
                                   (raw, {'InstructionError': [0, {'Custom': 7008}]}, []),
                                   (raw, error, ['missing'])]:
            with self.assertRaises(vm.CheckFailed):
                v.receipt(tx, 'buy', body, 'test', result, logs)

    def test_recorded_run(self):
        raw = (Path(__file__).resolve().parents[2] / 'docs/evidence/agave-50332272511.json').read_bytes()
        self.assertEqual(sha256(raw).hexdigest(), 'ff7f81cef7163732e467c6a9c2c68ddd3214efac6fe3f60f4e03587b4a17964e')
        doc = json.loads(raw)
        self.assertTrue(doc['synthetic'])
        self.assertFalse(doc['opened'] or doc['settled'] or doc['releaseAuthorized'])
        self.assertEqual(doc['validatorSha256'], v.VALIDATOR)
        self.assertEqual(doc['poolSha256'], vm.POOL_PROFILES[v.PROFILE][1])
        self.assertEqual(doc['ghostSha256'], vm.GHOST_SHA)
        self.assertEqual(doc['creationSha256'], v.CREATE_SHA)
        self.assertEqual(doc['fixtureSha256'], v.ORDER_SHA)
        runs = doc['runs']
        self.assertEqual(len({r['genesis'] for r in runs}), 3)
        for run, expected in zip(runs, [('orders', 36, 14), ('atomic', 9, 2), ('creation', 13, 3)], strict=True):
            rows = run['transactions']
            self.assertEqual((run['mode'], len(rows), sum(t['code'] is not None for t in rows)), expected)
            self.assertEqual(len({t['signature'] for t in rows}), run['finalized'])
            self.assertEqual(run['finalized'], len(rows))


if __name__ == '__main__':
    unittest.main()
