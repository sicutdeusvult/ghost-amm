"""Authenticated transport, replay and service separation tests. No external traffic."""
from contextlib import ExitStack
from io import BytesIO
import os
from pathlib import Path
import struct
import sys
import unittest
from unittest.mock import patch

from cryptography.exceptions import InvalidTag

sys.path.insert(0, str(Path(__file__).resolve().parent))
import service
from service import channel, require

REV = 'a' * 40


class Wire(BytesIO):
    recv = BytesIO.read
    sendall = BytesIO.write


class Checks(unittest.TestCase):
    def setUp(self):
        self.key = os.urandom(32)
        self.link = channel.Link('signer', REV, self.key)

    def test_roundtrip_bad_auth_wrong_role_and_revision(self):
        calls = []
        def echo(q):
            calls.append(q)
            return q
        with channel.local_service(self.link, echo) as send:
            request = {'op': 'test'}
            self.assertEqual(send(request), request)
            for other in (channel.Link('vault', REV, self.key), channel.Link('signer', 'b'*40, self.key),
                          channel.Link('signer', REV, os.urandom(32))):
                with self.assertRaises(ConnectionError):
                    self._wrong(other, echo)
            self.assertEqual(calls, [request])
            self.assertEqual(send({'ok': 1}), {'ok': 1})

    def _wrong(self, link, handler):
        with channel.PrivateServer(('127.0.0.1', 0), self.link, handler) as srv:
            import threading
            thread = threading.Thread(target=srv.handle_request)
            thread.start()
            try:
                link.call(srv.server_address, {'op': 'private'})
            finally:
                thread.join()

    def test_request_secrecy_replay_and_reflection(self):
        ctx = self.link.prefix + os.urandom(32)
        frame = Wire()
        channel.send(frame, self.link.cipher, ctx + b'Q', {'hidden': 'never-in-cleartext'})
        wire = frame.getvalue()
        self.assertNotIn(b'never-in-cleartext', wire)
        for wrong in (ctx + b'A', self.link.prefix + os.urandom(32) + b'Q'):
            with self.assertRaises(InvalidTag):
                channel.receive(Wire(wire), self.link.cipher, wrong)
        with self.assertRaises(InvalidTag):
            channel.receive(Wire(wire[:-1] + bytes([wire[-1] ^ 1])), self.link.cipher, ctx + b'Q')

    def test_response_bound_to_exact_request(self):
        ctx = self.link.prefix + os.urandom(32) + b'A'
        frame = Wire()
        channel.send(frame, self.link.cipher, ctx + os.urandom(32), {'ack': True})
        with self.assertRaises(InvalidTag):
            channel.receive(Wire(frame.getvalue()), self.link.cipher, ctx + os.urandom(32))

    def test_bounds_and_json(self):
        for size in (0, 27, channel.MAX_FRAME + 1):
            with self.assertRaises(ValueError):
                channel.receive(Wire(struct.pack('!I', size)), self.link.cipher, b'')
        with self.assertRaises(ConnectionError):
            channel.receive(Wire(struct.pack('!I', 40)), self.link.cipher, b'')
        with self.assertRaises(ValueError):
            channel.send(Wire(), self.link.cipher, b'', {'x': 'a' * channel.MAX_FRAME})
        with self.assertRaises(ValueError):
            channel.unique([('a', 1), ('a', 2)])

    def test_private_host_only(self):
        for host in ('localhost', 'https://example.org', 'ghost-lab-vault', '127.0.0.1',
                     'ghost-lab-signer.bad.example', 'ghost-lab-signer:10000'):
            with patch.dict(os.environ, LAB_SIGNER_HOST=host), self.assertRaises(ValueError):
                service.address('signer')
        with patch.dict(os.environ, LAB_SIGNER_HOST='ghost-lab-signer-ab12'):
            self.assertEqual(service.address('signer'), ('ghost-lab-signer-ab12', 10000))

    def test_strict_render_key_parsing(self):
        import base64
        for encoder in (base64.b64encode, base64.urlsafe_b64encode):
            encoded = encoder(self.key).decode()
            for data in (encoded, encoded.rstrip('=')):
                with patch.dict(os.environ, LAB_SIGNER_KEY=data):
                    self.assertEqual(service.secret('signer'), self.key)
                    self.assertNotIn('LAB_SIGNER_KEY', os.environ)
        for data in ('', 'invalid', 'A' * 43, 'A' * 42 + 'B=', 'x' * 45):
            with patch.dict(os.environ, LAB_SIGNER_KEY=data), self.assertRaises(ValueError):
                service.secret('signer')

    def test_authenticated_failure_never_logs_payload(self):
        def fail(_):
            raise OSError('private diagnostic')
        with patch.object(service, 'emit') as log, self.assertRaises(OSError):
            service.measured('vault', fail, {'private': 'private request'})
        log.assert_called_once_with('operation_failed', role='vault', kind='OSError')

    def test_refuse_web_service_or_wrong_identity_before_start(self):
        for kind, name in [('web', 'ghost-lab-vault'), ('pserv', 'ghost-lab-prover'),
                           ('worker', 'ghost-lab-vault'), ('pserv', 'privacycash')]:
            with patch.dict(os.environ, RENDER='true', RENDER_GIT_COMMIT=REV,
                            RENDER_SERVICE_TYPE=kind, RENDER_SERVICE_NAME=name), \
                    patch.object(sys, 'argv', ['service.py', 'vault']), \
                    patch.object(service.os, 'umask'), patch.object(service, 'private') as launch, \
                    self.assertRaises(ValueError):
                service.run()
            launch.assert_not_called()

    def test_receipt_identity_survives_worker_restart(self):
        with service.scratch_services(REV) as (root, calls):
            checks = service.state_checks(root, calls['signer'], calls['vault'], self.key)
            self.assertEqual(checks['recovery']['encrypted_files_verified'], 7)
            from tempfile import TemporaryDirectory
            with TemporaryDirectory() as replaced:
                other = lambda q: service.signing.respond(Path(replaced).resolve(), q)
                with self.assertRaises(service.recovery.guard.Hold):
                    service.state_checks(root, other, calls['vault'], self.key)
            again = service.state_checks(root, calls['signer'], calls['vault'], self.key)
            self.assertTrue(again['signer']['resumed'] and again['recovery']['resumed'])

    def test_no_partial_or_hosted_result(self):
        row = dict(synthetic=True, proofs_verified=4, alternate_statements_rejected=4,
                   hosted_proof_requests=0, release='BLOCKED', release_authorized=False,
                   proof_sha256={k: os.urandom(32).hex() for k in service.ROUTES})
        self.assertEqual(service.check_proofs(row)['proofs_verified'], 4)
        for change in (dict(proofs_verified=3), dict(hosted_proof_requests=1),
                       dict(proof_sha256={}), dict(release_authorized=0), dict(synthetic=False),
                       dict(proof_sha256=dict.fromkeys(service.ROUTES, 'a' * 64))):
            with self.assertRaises(ValueError):
                service.check_proofs(dict(row, **change))


def integration(bundle):
    """Run all four roles through the actual encrypted client, twice reopening state."""
    import proving
    with ExitStack() as stack:
        root, calls = stack.enter_context(service.scratch_services(REV))
        handler = stack.enter_context(proving.backend(bundle))
        link = channel.Link('prover', REV, os.urandom(32))
        prove = stack.enter_context(channel.local_service(link, handler))
        key = os.urandom(32)
        first = service.state_checks(root, calls['signer'], calls['vault'], key)
        proofs = service.check_proofs(prove({'op': 'prove_all'}))
        second = service.state_checks(root, calls['signer'], calls['vault'], key,
                                      first['signer']['signer_id'])
        for role in ('signer', 'recovery'):
            require(not first[role]['resumed'] and second[role]['resumed'])
        service.emit('integration_passed', **proofs, **second)


if __name__ == '__main__':
    if len(sys.argv) == 3 and sys.argv[1] == '--bundle':
        integration(Path(sys.argv[2]).resolve(strict=True))
    else:
        unittest.main()
