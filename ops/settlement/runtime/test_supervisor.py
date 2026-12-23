"""No external calls. Synthetic approvals are generated in memory for one test only."""
from contextlib import contextmanager, nullcontext
import hashlib
import json
import os
from pathlib import Path
import socket
import subprocess
import sys
import tempfile
import unittest
from types import SimpleNamespace
from unittest.mock import Mock, patch

from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from cryptography.hazmat.primitives.serialization import Encoding, PublicFormat

sys.path.insert(0, str(Path(__file__).resolve().parent))
import supervisor as s


def release():
    return dict(schema=1, genesis=s.admission._MAINNET, program=s.admission._PROGRAM,
                mint='1'*31+'2', market='1'*31+'3', fee_payer='1'*31+'4', service_identity='1'*31+'5',
                service_address='12'*99, signer_cap=6, expires_unix=300, bps=300, least_fee=1,
                min_balance=2, max_balance=13, source_id='11'*16, vault_id='22'*16,
                pins={k:'78'*32 for k in s.artifacts.PINS}, report_sha256=hashlib.sha256(b'test').hexdigest(),
                policy=dict(first_slot=100, end_slot=240, per_order=7, per_participant=12, aggregate=16,
                            outstanding=12, participants=['ab'*32]))


def report():
    return s.observer._report(100, {h:dict(slot=100+i) for i,h in enumerate(s.observer.HOSTS)},
                              dict(activated=True, paused=False, authority_rail=False),
                              profile=s.observer.pool.SNAPSHOT)


class Supervisor(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.path = Path(tmp.name).resolve() / 'limits'
        self.plan = release()
        self.private = [Ed25519PrivateKey.generate() for _ in range(2)]
        self.keys = [k.public_key().public_bytes(Encoding.Raw, PublicFormat.Raw) for k in self.private]
        self.raw, self.signatures = self.signed(self.plan)
        _, self.policy = s.verify(self.raw, b'test', self.keys, self.signatures)
        s.limits.initialize(self.path, self.policy)

    def signed(self, plan):
        raw = json.dumps(plan).encode()
        return raw, [k.sign(s.DOMAIN + raw) for k in self.private]

    def test_require_distinct_signatures_report_and_unchanged_bytes(self):
        with self.assertRaises(s.guard.Hold):
            s.verify(self.raw, b'test', self.keys[:1]*2, self.signatures[:1]*2)
        with self.assertRaises(InvalidSignature):
            s.verify(self.raw + b' ', b'test', self.keys, self.signatures)
        with self.assertRaises(InvalidSignature):
            s.verify(self.raw, b'test', self.keys[::-1], self.signatures)
        with self.assertRaises(s.guard.Hold):
            s.verify(self.raw, b'changed', self.keys, self.signatures)

    def test_signed_but_wrong_release(self):
        for bad in [dict(program=self.plan['market']), dict(vault_id=self.plan['source_id']),
                    dict(service_identity=self.plan['fee_payer']), dict(signer_cap=True), dict(bps=250),
                    dict(genesis='test'), dict(schema=True), dict(pins={}), dict(override='yes')]:
            raw, signatures = self.signed({**self.plan, **bad})
            with self.assertRaises(s.guard.Hold):
                s.verify(raw, b'test', self.keys, signatures)

    def test_policy_binds_release_and_checkpoint(self):
        self.assertEqual(self.policy.scope_sha256, s.snapshot.scope_sha256(
            self.plan['genesis'], self.plan['market'], hashlib.sha256(self.raw).hexdigest()))
        raw, signatures = self.signed(dict(self.plan, signer_cap=2))
        _, other = s.verify(raw, b'test', self.keys, signatures)
        with self.assertRaises(s.guard.Hold):
            s.limits.inspect(self.path, other)

    def test_chain_must_be_active_and_within_window(self):
        self.assertEqual(s.active(report(), self.policy), (100,101))
        for bad in [dict(healthy=False), dict(error='stale'), dict(state='pending'),
                    dict(paused=True), dict(activated=False), dict(authority_rail=True),
                    dict(providers={}), dict(providers={h:dict(slot=240) for h in s.observer.HOSTS})]:
            with self.assertRaises(s.guard.Hold):
                s.active({**report(), **bad}, self.policy)

    def test_active_v11_or_unidentified_pool_cannot_open_legacy_worker(self):
        for profile in (s.observer.pool.V11, "other", None):
            candidate = report()
            candidate.pop("profile")
            if profile:
                candidate["profile"] = profile
            with self.assertRaisesRegex(s.guard.Hold, 'unsupported_worker_profile'):
                s.active(candidate, self.policy)

    def test_fee_payer_two_banks(self):
        def read(amount):
            return dict(context=dict(slot=103), value=[dict(owner='1'*32, executable=False,
                        data=['','base64'], lamports=amount)])
        with patch.object(s.observer, '_read', return_value=read(6)):
            s.balances(self.plan, 100, 102)
        for amounts in ((1,1),(3,7),(14,14)):
            with patch.object(s.observer, '_read', side_effect=list(map(read, amounts))), self.assertRaises(s.guard.Hold):
                s.balances(self.plan, 100, 102)

    def test_limits_halt_and_refunds(self):
        def ask(*args):
            return s.authorize(list(args), self.path, self.policy, 100, 102)
        order, customer = 'fa'*32, 'ab'*32
        self.assertFalse(ask('fill', 105, order, customer, 7, 176))
        self.assertTrue(ask('fill', 105, order, customer, 7, 155))
        self.assertTrue(ask('fill', 106, order, customer, 7, 155))
        self.assertFalse(ask('fill', 106, order, customer, 6, 155))
        self.assertFalse(ask('fill', 106, 'aa'*32, customer, 6, 155))
        self.assertFalse(ask('window', 105, 138))
        s.limits.halt(self.path, self.policy)
        self.assertFalse(ask('fill', 106, 'aa'*32, customer, 1, 150))
        self.assertTrue(ask('refund', 106, customer, 105))
        self.assertFalse(ask('refund', 106, customer, 106))
        self.assertFalse(ask('refund', 106, 'ca'*32, 102))
        self.assertEqual(s.limits.inspect(self.path,self.policy).outstanding, 7)
        with self.assertRaises(s.guard.Hold):
            ask('window', 99, 121)

    def test_frame_limits_and_broken_channel(self):
        for frame in [b'', (1025).to_bytes(4, 'big'), b'\x00\x00\x00\x03[]']:
            left, right = socket.socketpair()
            with left, right:
                right.sendall(frame)
                right.shutdown(socket.SHUT_WR)
                with self.assertRaises(s.guard.Hold):
                    s.serve(left, lambda:(100,102), self.path, self.policy)

    def test_local_proving_requires_an_independent_signed_release(self):
        plan = dict(self.plan, schema=2, proving=s.local_profile())
        raw, sigs = self.signed(plan)
        parsed, policy = s.verify(raw, b'test', self.keys, sigs)
        self.assertNotEqual(policy.scope_sha256, self.policy.scope_sha256)
        with self.assertRaises(InvalidSignature):
            s.verify(raw, b'test', self.keys, self.signatures)
        for override in [dict(schema=1), dict(schema=3), dict(proving={}),
                         dict(proving={**plan['proving'], 'backend':'helius-v1'}),
                         dict(proving={**plan['proving'], 'keys':{}}),
                         dict(proving={**plan['proving'], 'prover_sha256':'ff'*32})]:
            wrong, signatures = self.signed({**plan, **override})
            with self.assertRaises(s.guard.Hold):
                s.verify(wrong, b'test', self.keys, signatures)
        files = {k:k for k in ('worker','platform','xark','market','refund')}
        args, env = s.worker(parsed, files, 89, 11)
        self.assertEqual(args[14], 'local-spp-v11')
        self.assertFalse(any('PROVER' in name or 'PROXY' in name for name in env))

    def test_v11_plan_rejects_old_pool_inactive_registration_and_wrong_slot(self):
        slot = s.observer.pool.V11_DEPLOYED
        state = report()
        policy = SimpleNamespace(first_slot=slot, end_slot=slot+99)
        profile = s.observer.pool.V11
        state['providers'] = {h:dict(slot=slot+i) for i,h in enumerate(s.observer.HOSTS)}
        with self.assertRaises(s.guard.Hold):
            s.active(state, policy, profile=profile)
        state['profile'] = profile
        self.assertEqual(s.active(state, policy, profile=profile), (slot, slot+1))
        for bad in [dict(activated=False), dict(state='pending'), dict(authority_rail=True),
                    dict(providers={h:dict(slot=slot-1) for h in s.observer.HOSTS})]:
            with self.assertRaises(s.guard.Hold):
                s.active({**state, **bad}, policy, profile=profile)

    def test_local_worker_requires_private_socket(self):
        # The integration job exercises the real socket in a private namespace.
        import stat
        info = dict(st_uid=os.geteuid(), st_mode=stat.S_IFSOCK | 0o600, st_nlink=1)
        with patch.object(s,'LOCAL_SOCKET') as path, patch.object(s.artifacts, '_entry'):
            path.lstat.return_value = SimpleNamespace(**info)
            s.local_socket()
            for bad in [dict(st_mode=stat.S_IFREG | 0o600), dict(st_mode=stat.S_IFSOCK | 0o660),
                        dict(st_nlink=2), dict(st_uid=os.geteuid()+1)]:
                path.lstat.return_value = SimpleNamespace(**{**info, **bad})
                with self.assertRaises(s.guard.Hold):
                    s.local_socket()

    def test_worker_configuration_has_no_signer_seed_or_environment_inheritance(self):
        files = {k:k for k in ('worker','platform','xark','market','refund')}
        args, env = s.worker(self.plan, files, 89, 11)
        self.assertEqual(len(args), 17)
        self.assertEqual(args[7], s.RPC)
        self.assertEqual(env['GHOST_SIGNER_MINT'], env['GHOST_MINT'])
        self.assertFalse(set(env) & {'GHOST_SIGNER_SEED_FILE', 'GHOST_TEST_GENESIS','HTTPS_PROXY','LD_PRELOAD'})

    @contextmanager
    def launch_fixture(self, launch=True, *, missing=False):
        # Exercise run() with a real directory fd, socket pair, child process,
        # framed Rust-compatible requests and a real disposable limits ledger.
        # All dependencies on a live release, RPC and credentials stop here.
        disk = os.open(self.path.parent, s.guard.DIR)
        self.addCleanup(os.close, disk)
        initialize = Mock()
        probe = Mock(return_value=(100, 102))
        build_args = s.worker
        child = """
import json, os, socket, stat, sys
assert stat.S_ISDIR(os.fstat(int(sys.argv[1])).st_mode)
with socket.socket(fileno=int(os.environ['GHOST_CONTROL_FD'])) as channel:
    channel.settimeout(4)
    for item in (['check'], ['fill', 105, 'fa'*32, 'ab'*32, 7, 155]):
        frame = json.dumps(item).encode('ascii')
        channel.sendall(len(frame).to_bytes(4, 'big') + frame)
        if channel.recv(1) != bytes([1]):
            sys.exit(3)
"""
        def fixture_worker(plan, files, uid, fd):
            _, env = build_args(plan, files, uid, fd)
            return ([str(self.path.parent/'absent')] if missing else
                    [sys.executable, '-I', '-B', '-c', child, str(disk)]), env

        files = {k:k for k in ('worker','platform','xark','market','refund')}
        with (patch.object(s, 'WORK', self.path.parent),
              patch.object(s.os, 'geteuid', return_value=os.geteuid() or 101),
              patch.object(s.pwd, 'getpwuid', return_value=SimpleNamespace(pw_name='ghost')),
              patch.object(s.pwd, 'getpwnam', return_value=SimpleNamespace(pw_uid=os.geteuid()+1)),
              patch.object(s, 'approval', return_value=(self.raw, self.plan, self.policy)),
              patch.object(s.artifacts, 'validate', return_value=files),
              patch.object(s, 'scratch'),
              patch.object(s, 'volumes', return_value=nullcontext((disk, initialize))) as mounts,
              patch.object(s, 'monitor', return_value=probe),
              patch.object(s.subprocess, 'run') as metadata,
              patch.object(s, 'worker', side_effect=fixture_worker) as worker):
            yield initialize, probe, worker
            mounts.assert_called_once_with(self.plan, launch)
            metadata.assert_called_once()
            self.assertEqual(metadata.call_args.args[0], ['worker','--check-helius'])

    def test_run_launches_real_control_channel_and_halts_on_disconnect(self):
        with self.launch_fixture() as (initialize, probe, worker):
            with self.assertRaisesRegex(s.guard.Hold, 'worker_disconnected'):
                s.run(True)
            initialize.assert_called_once_with(self.policy)
            worker.assert_called_once()
            self.assertEqual(probe.call_count, 4)
        totals = s.limits.inspect(self.path, self.policy)
        self.assertTrue(totals.halted)
        self.assertEqual((totals.aggregate, totals.outstanding, totals.unresolved), (7, 7, 1))

    def test_failed_spawn_after_initialization_halts_intake(self):
        with self.launch_fixture(missing=True) as (initialize, _, _):
            with self.assertRaises(FileNotFoundError):
                s.run(True)
            initialize.assert_called_once_with(self.policy)
        self.assertTrue(s.limits.inspect(self.path, self.policy).halted)

    def test_check_does_not_initialize_or_launch(self):
        with self.launch_fixture(False) as (initialize, probe, worker):
            s.run(False)
            initialize.assert_not_called()
            worker.assert_not_called()
            self.assertEqual(probe.call_count, 2)
        self.assertFalse(s.limits.inspect(self.path, self.policy).halted)

    def test_rust_channel(self):
        binary = os.getenv('GHOST_WORKER_TEST_BIN')
        if not binary:
            self.skipTest('set GHOST_WORKER_TEST_BIN to the compiled Rust test binary')
        parent, child = socket.socketpair()
        with parent, child:
            parent.settimeout(10)
            with subprocess.Popen([binary,'--exact','runtime::tests::supervised_round_trip','--ignored'],
                                  pass_fds=(child.fileno(),), env={'GHOST_CONTROL_FD':str(child.fileno())}) as proc:
                child.close()
                with self.assertRaisesRegex(s.guard.Hold,'worker_disconnected'):
                    s.serve(parent, lambda:(100,102), self.path, self.policy)
                self.assertEqual(proc.wait(timeout=10), 0)
        totals = s.limits.inspect(self.path, self.policy)
        self.assertEqual((totals.outstanding,totals.unresolved,totals.aggregate), (7,1,7))


if __name__ == '__main__':
    unittest.main()
