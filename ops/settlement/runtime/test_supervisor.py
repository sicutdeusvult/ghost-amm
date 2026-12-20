"""No external calls. Synthetic approvals are generated in memory for one test only."""
import hashlib
import json
import os
from pathlib import Path
import socket
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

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
                              dict(activated=True, paused=False, authority_rail=False))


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

    def test_worker_configuration_has_no_signer_seed_or_environment_inheritance(self):
        files = {k:k for k in ('worker','platform','xark','market','refund')}
        args, env = s.worker(self.plan, files, 89, 11)
        self.assertEqual(len(args), 17)
        self.assertEqual(args[7], s.RPC)
        self.assertEqual(env['GHOST_SIGNER_MINT'], env['GHOST_MINT'])
        self.assertFalse(set(env) & {'GHOST_SIGNER_SEED_FILE', 'GHOST_TEST_GENESIS','HTTPS_PROXY','LD_PRELOAD'})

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
