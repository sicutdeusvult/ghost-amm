"""Offline checks for the Agave fixture, safety boundaries and receipt verification."""
import json
import fcntl
import os
from hashlib import sha256
from pathlib import Path
import tempfile
import unittest
from unittest.mock import Mock, patch

import validator as v

vm = v.vm


class ReconciledArchive(unittest.TestCase):
    def setUp(self):
        from worker_service import archive_reconciled
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.directory = Path(folder.name)
        self.pending = self.directory / 'pending.json'
        self.digest = sha256(b'synthetic sale').hexdigest()
        self.archive = self.directory / ('finalized-' + self.digest + '.json')
        self.original = json.dumps(dict(wire_sha256=self.digest)).encode()
        self.pending.write_bytes(self.original)
        self.pending.chmod(0o600)
        self.complete = lambda: archive_reconciled(self.directory, self.original, self.digest)

    def test_archive_synced_before_removing_hold(self):
        events = []
        sync = os.fsync
        def watch(fd):
            events.append((self.pending.exists(), self.archive.exists()))
            sync(fd)
        with patch.object(os, 'fsync', side_effect=watch):
            self.complete()
        self.assertEqual(events, [(True, True), (False, True)])
        self.assertEqual(self.archive.read_bytes(), self.original)

    def test_failed_first_sync_keeps_both_and_refuses_retry(self):
        with patch.object(os, 'fsync', side_effect=OSError), self.assertRaises(OSError):
            self.complete()
        self.assertTrue(self.pending.samefile(self.archive))
        with self.assertRaises(vm.CheckFailed):
            self.complete()

    def test_reject_changed_record_or_archive_collision(self):
        self.pending.write_bytes(self.original + b' ')
        with self.assertRaises(vm.CheckFailed):
            self.complete()
        self.assertFalse(self.archive.exists())
        self.pending.write_bytes(self.original)
        self.archive.write_bytes(b'prior')
        with self.assertRaises(FileExistsError):
            self.complete()
        self.assertEqual(self.pending.read_bytes(), self.original)
        self.assertEqual(self.archive.read_bytes(), b'prior')

    def test_writer_holds_the_delivery_directory(self):
        fd = os.open(self.directory, os.O_RDONLY | os.O_DIRECTORY)
        try:
            fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
            with self.assertRaises(BlockingIOError):
                self.complete()
        finally:
            os.close(fd)
        self.assertTrue(self.pending.exists())
        self.assertFalse(self.archive.exists())


class ConfirmationLoss(unittest.TestCase):
    def test_withheld_submission_never_forwarded(self):
        from lost_confirmation import Withhold
        withheld = Withhold(self.ledger, self.validate)
        withheld.attach(self.child)
        self.assertIsNone(withheld.request('sendTransaction', self.args))
        withheld.verify()
        self.child.kill.assert_called_once()
        self.ledger.rpc.assert_not_called()
        self.validate.assert_called_once_with(self.raw, self.name)

    def test_absence_requires_expiry_and_clean_history(self):
        from worker_service import check_absent
        responses = [101, {'value': False}, {'value': [None]}, None]
        self.ledger.rpc.side_effect = responses
        check_absent(self.ledger, self.name, 'block', 100)
        self.assertEqual(self.ledger.rpc.call_args_list[0].args, ('getBlockHeight', [{'commitment':'finalized'}]))
        self.assertEqual(self.ledger.rpc.call_args_list[2].args[1][1], {'searchTransactionHistory':True})
        for index, value in ((0, 100), (0, 99), (1, {'value':True}), (2, {'value':[{}]}),
                             (2, {'value':[]}), (3, {'slot':43})):
            altered = responses.copy()
            altered[index] = value
            self.ledger.rpc.side_effect = altered
            with self.assertRaises(vm.CheckFailed):
                check_absent(self.ledger, self.name, 'block', 100)

    def test_idle_restart_blocks_even_an_identical_send(self):
        from lost_confirmation import Restart
        watch = Restart(self.ledger)
        watch.attach(self.child)
        watch.request('getSlot', [])
        with self.assertRaises(vm.CheckFailed):
            watch.request('sendTransaction', self.args)
        self.ledger.rpc.assert_called_once_with('getSlot', [])
        self.assertEqual(watch.attempts, 1)
        with self.assertRaises(vm.CheckFailed):
            watch.resume()

    def test_must_read_before_resuming(self):
        from lost_confirmation import Restart
        watch = Restart(self.ledger)
        watch.attach(self.child)
        with self.assertRaises(vm.CheckFailed):
            watch.resume()
        watch.request('getAccountInfo', [])
        watch.resume()
        self.assertEqual(watch.request('sendTransaction', self.args), self.name)
        self.assertEqual(watch.attempts, 0)
        with self.assertRaises(vm.CheckFailed):
            watch.resume()

    def setUp(self):
        from lost_confirmation import Cut
        self.raw = bytes([129, 1, 0]) + bytes(200)
        self.name = '1' * 64
        self.ledger = Mock(verified=True)
        self.ledger.rpc.return_value = self.name
        self.validate = Mock()
        self.cut = Cut(self.ledger, self.validate)
        self.child = Mock(returncode=-9)
        self.child.poll.return_value = None
        self.child.wait.return_value = -9
        self.cut.attach(self.child)
        self.args = [v.b64(self.raw), dict(encoding='base64', preflightCommitment='confirmed', maxRetries=0)]

    def test_ack_and_first_matching_poll_only(self):
        self.assertEqual(self.cut.request('sendTransaction', self.args), self.name)
        self.child.kill.assert_not_called()
        self.validate.assert_called_once_with(self.raw, self.name)
        self.cut.request('getSignatureStatuses', [[self.name]])
        self.child.kill.assert_called_once()
        self.ledger.rpc.assert_called_once_with('sendTransaction', self.args)
        self.cut.reconcile(self.name, self.raw)
        for key, wire in [(self.name, b'other'), ('other', self.raw)]:
            with self.assertRaises(vm.CheckFailed):
                self.cut.reconcile(key, wire)

    def test_no_submission_or_wrong_ack(self):
        with self.assertRaises(vm.CheckFailed):
            self.cut.request('getSignatureStatuses', [[self.name]])
        self.ledger.rpc.return_value = 'wrong'
        with self.assertRaises(vm.CheckFailed):
            self.cut.request('sendTransaction', self.args)
        self.assertIsNone(self.cut.signature)
        self.child.kill.assert_not_called()

    def test_never_forward_retries_or_unrelated_status(self):
        self.cut.request('sendTransaction', self.args)
        for method, params in [('sendTransaction', self.args), ('getSlot', []),
                               ('getSignatureStatuses', [['unrelated']])]:
            with self.assertRaises(vm.CheckFailed):
                self.cut.request(method, params)
        self.ledger.rpc.assert_called_once()
        self.child.kill.assert_not_called()

    def test_unknown_ledger_and_bad_wire(self):
        from lost_confirmation import Cut
        with self.assertRaises(vm.CheckFailed):
            Cut(Mock(verified=False), self.validate)
        with self.assertRaises(vm.CheckFailed):
            self.cut.request('sendTransaction', [v.b64(b'wrong'), self.args[1]])
        self.validate.side_effect = vm.CheckFailed('wrong transaction')
        with self.assertRaises(vm.CheckFailed):
            self.cut.request('sendTransaction', self.args)
        self.ledger.rpc.assert_not_called()


class ReplayTest(unittest.TestCase):
    def test_startup_redacts_timestamped_log_and_console(self):
        with tempfile.TemporaryDirectory() as name:
            work = Path(name)
            ledger = work / 'ledger'
            ledger.mkdir()
            (work / 'console').write_text('private-console panicked at /private/path:1')
            log = ledger / 'validator-1234567.log'
            log.write_text('a' * 70000 + ' private-detail io_uring Os { code: 22, message: "Invalid argument" }')
            (ledger / 'validator.log').symlink_to(log)
            (ledger / 'genesis.bin').touch()
            result = v.startup_diagnostics(work, 1)
            self.assertTrue(result['genesis_written'])
            self.assertEqual(result['validator_exit'], 1)
            self.assertEqual(result['os_errors'], [22])
            self.assertEqual(set(result['log_markers']), {'panic', 'io_uring', 'invalid_argument'})
            self.assertLess(result['log_bytes_checked'], 66000)
            self.assertNotIn('private', json.dumps(result))

    def test_signal_without_logs_does_not_infer_cause(self):
        with tempfile.TemporaryDirectory() as name:
            result = v.startup_diagnostics(Path(name), -9)
            self.assertEqual(result['validator_signal'], 9)
            self.assertIsNone(result['validator_exit'])
            self.assertEqual(result['log_markers'], [])
            self.assertEqual(result['release'], 'BLOCKED')

    def test_startup_only_never_submits(self):
        with tempfile.TemporaryDirectory() as name, patch.object(v.subprocess, 'Popen') as spawn, \
                patch.object(v, 'LocalLedger') as ledger, patch.object(v, 'Run') as run:
            ledger.return_value.get_clock.side_effect = [Mock(slot=65), Mock(slot=66)]
            report = v.scenario('validator', 'ghost', 'pool', [], ([], []), 'startup', work_root=name)
            self.assertTrue(report['slots_advanced'])
            self.assertEqual(report['transactions_sent'], 0)
            self.assertEqual(Path(spawn.call_args.kwargs['cwd']).parent, Path(name))
            self.assertFalse(any(Path(name).iterdir()))
            spawn.return_value.terminate.assert_called_once()
            run.assert_not_called()

    def test_early_exit_classified_before_cleanup(self):
        with tempfile.TemporaryDirectory() as name, patch.object(v.subprocess, 'Popen') as spawn, \
                patch('builtins.print') as log:
            def early_exit(*args, **kwargs):
                kwargs['stdout'].write(b'private-path: No space left on device (os error 28)')
                kwargs['stdout'].flush()
                proc = Mock()
                proc.poll.return_value = 1
                return proc
            spawn.side_effect = early_exit
            with self.assertRaisesRegex(vm.CheckFailed, 'stopped during startup'):
                v.scenario('validator', 'ghost', 'pool', [], ([], []), 'startup', work_root=name)
            self.assertFalse(any(Path(name).iterdir()))
            self.assertEqual(log.call_count, 1)
            data = log.call_args.args[0]
            self.assertNotIn('private-path', data)
            self.assertEqual(json.loads(data)['os_errors'], [28])
            self.assertEqual(json.loads(data)['log_markers'], ['disk_full'])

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
