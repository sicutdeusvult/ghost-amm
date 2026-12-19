"""Offline checks with synthetic files. Never read an operator bundle."""
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

import check_release_inputs as audit


def put(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data if isinstance(data, bytes) else data.encode())


def le64(n):
    return n.to_bytes(8, 'little')


class ReleaseInputs(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name).resolve()
        self.bundle = self.root / 'private-operator-bundle'
        self.circuits = self.root / 'circuit.sha256'

    def test_dry_run_and_redaction(self):
        with patch.object(audit.subprocess, 'run') as command:
            report = audit.inventory()
            self.assertEqual(len(report['failed_or_unchecked']), 9)
            missing = audit.inventory(self.bundle, self.bundle / 'secret-label', self.root, self.circuits)
            self.assertEqual(report, missing)
            self.assertNotIn(str(self.root), json.dumps(report))
            self.assertNotIn('secret-label', json.dumps(report))
            command.assert_not_called()
        self.assertFalse(report['inventory_ok'])
        self.assertEqual(report['release'], 'BLOCKED')

    def test_gate_records_and_pinned_key_serialization(self):
        # Independent Xark 0.3.1 vk.bin digests from the seeded local control.
        controls = {'market': '0563b71651cc457a2dfbac13840f37f05220ae73517c7c59a25b8fc6421a3974',
                    'refund': '9e7edc0751193a0226432d6f33a70d8e601caceadefbcee6e32b6bbafc15a5bd'}
        for name in controls:
            self.assertIn(audit.RECORD[name], (audit.ROOT / 'docs/STATUS.md').read_text())
            seeded = (audit.ROOT / 'engine/verifier' / f'{name}.verifying_key.solana.bin').read_bytes()
            self.assertEqual(audit.sha(audit.compressed_vk(seeded)), controls[name])
            export = self.bundle / 'export' / name / 'verifying_key.solana.bin'
            put(export, audit.pinned_vk(name))
            audit.check_export(self.bundle, name)
            put(export, seeded)
            with self.assertRaises(ValueError):
                audit.check_export(self.bundle, name)

    def test_values_file_binds_program_wallet_and_owner(self):
        # Public synthetic address of maker 43 from tools/svm. Never funded.
        wallet = '5eUm8K9YiCqAxtyZgmmN1NGhmD3D2C9Azp2Za7nxwhiN'
        platform = ('014508a07aa941707f3eb2db94c8897a80b2c1197476b6de213ac273df7d86c4ff'
                    '00284c4872eacd80a47f0a7845e60be27afa0215c1d6e3ff2b7a0e74d8b6fec0fe0'
                    '4b888efdbef080b208468443379710043b21ab9802e968769cc50f9f81ed59f4b')
        values = self.root / 'public-values'
        def write(owner):
            body = f'GHOST values 1\nprogram {audit.PROGRAM}\nplatform {platform}\nplatform-wallet {owner}\n'
            put(values, body + f'check {audit.sha(body.encode())}\n')
        write(wallet)
        expected = json.loads((audit.DEPLOYMENT / 'constants.json').read_text())
        self.assertEqual(audit.digest(audit.DEPLOYMENT / 'constants.json'), audit.CONSTANTS)
        mismatch = audit.inventory(values=values)
        self.assertFalse(mismatch['checks']['platform_owner'])
        self.assertEqual(mismatch['platform_owner_status'], 'owner_mismatch')
        expected['platform'] = 'daa90e7d6c38ff6b19bba6e06ea25721bba73dc5480e6a86e7193737cc6d1a24'
        audit.check_values(values, expected, self.bundle)
        with self.assertRaisesRegex(audit.PlatformError, 'program_mismatch'):
            audit.check_values(values, dict(expected, ringField='00' * 32), self.bundle)
        write(audit.PROGRAM)
        with self.assertRaisesRegex(audit.PlatformError, 'wallet_mismatch'):
            audit.check_values(values, expected, self.bundle)
        put(values, values.read_bytes()[:-1])
        with patch.object(audit.subprocess, 'run') as command:
            self.assertFalse(audit.inventory(values=values)['checks']['platform_owner'])
            command.assert_not_called()

    def test_slow_or_broken_sdk_never_reports_a_mismatch_or_passes(self):
        values = self.root / 'public-values'
        body = f'GHOST values 1\nprogram {audit.PROGRAM}\nplatform {"00"*99}\nplatform-wallet {audit.PROGRAM}\n'
        put(values, body + f'check {audit.sha(body.encode())}\n')
        private = b'never-echo-operator-data'
        cases = [
            (subprocess.TimeoutExpired('sensitive', 90, output=private), 'sdk_timeout'),
            (OSError(private), 'sdk_error'),
            (subprocess.CompletedProcess([], 0, stdout=private), 'sdk_error'),
            (subprocess.CompletedProcess([], 2, stdout=private), 'sdk_error'),
            (subprocess.CompletedProcess([], 1, stdout=b'owner'), 'sdk_error'),
        ]
        for reply, status in cases:
            with self.subTest(status=status), patch.object(audit.subprocess, 'run', side_effect=[reply]) as command:
                report = audit.inventory(values=values)
                self.assertEqual(command.call_args.kwargs['timeout'], 90)
                self.assertEqual(report['platform_owner_status'], status)
                self.assertFalse(report['checks']['platform_owner'])
                self.assertIn('platform_owner', report['failed_or_unchecked'])
                self.assertNotIn('sensitive', json.dumps(report))
                self.assertNotIn(private.decode(), json.dumps(report))
        with patch.object(audit.shutil, 'which', return_value=None):
            self.assertEqual(audit.inventory(values=values)['platform_owner_status'], 'node_unavailable')

    def test_no_candidate_links_or_executables(self):
        path = self.bundle / 'engine/sbf/ghost_atomic_cpi_gate.so'
        put(path, b'untrusted')
        path.chmod(0o755)
        values = self.root / 'values'
        values.symlink_to(path)
        with patch.object(audit.subprocess, 'run') as command:
            self.assertFalse(audit.inventory(self.bundle, values)['inventory_ok'])
            command.assert_not_called()
        with self.assertRaises(ValueError):
            audit.read(values)

    def test_duplicate_fields_and_record_rows(self):
        with self.assertRaises(ValueError):
            audit.strict_json('{"a":1,"a":2}')
        line = f'{"a" * 64}  circuit/{audit.BUILD}/circuit.xbc\n'
        put(self.circuits, line * 2)
        with self.assertRaises(ValueError):
            audit.circuit_pin(self.circuits, 'circuit')

    def test_phase1_mismatch(self):
        ptau = self.root / 'wrong-file'
        put(ptau, b'untrusted')
        with self.assertRaises(ValueError):
            audit.phase1(self.bundle / 'keys', ptau)

    def test_project_contract_and_rejections(self):
        # Only the public verifier bytes are real. Stub the contribution pin
        # inside this test to exercise the parser on an inert framed file.
        name = 'refund'
        setup = self.bundle / 'keys' / name
        project = self.bundle / 'refund'
        build = project / audit.BUILD
        for filename in ('Cargo.toml', 'Cargo.lock', 'src/lib.rs'):
            put(project / filename, (audit.ROOT / 'engine/refund' / filename).read_bytes())
        for artifact in ('deps', 'sources.json', 'digest', 'schema.json', 'build-key'):
            put(build / artifact, 'synthetic')
        circuit = b'fixture'
        put(build / 'circuit.xbc', circuit)
        put(self.bundle / 'keys/circuits/refund/circuit.xbc', circuit)
        put(self.circuits, f'{audit.sha(circuit)}  refund/{audit.BUILD}/circuit.xbc\n')
        before, after = b'1' * 32, b'2' * 32
        record = json.dumps(dict(prev_delta_g1=before.hex(), new_delta_g1=after.hex())).encode()
        put(setup / 'contribution_count', '1')
        put(setup / 'contribution_0001.json', record)
        put(setup / 'baseline_delta_g1.bin', before)
        vk = audit.compressed_vk(audit.pinned_vk(name))
        prefix = b'XKPK\x02\x00' + le64(16) + vk + bytes(32) + after
        vectors = b''.join(le64(n) + bytes(n * size) for n, size in
                           [(10, 32), (10, 32), (10, 64), (15, 32), (3, 32)])
        pk = prefix + vectors
        initial = dict(circuit_hash=audit.sha(circuit), num_public_inputs=6, num_constraints=8)
        meta = dict(initial, protocol='groth16', curve='bn254', backend_version='0.3.1',
                    setup_mode='phase2-from-ptau+mpc[1 contributors]', production_safe=True,
                    deterministic_rng_seed=None, verifying_key_sha256=audit.sha(vk), qap_domain_size=16)
        put(setup / 'circuit_meta.json', json.dumps(initial))
        for path, data in [(setup / 'proving_key.bin', pk), (build / 'pk.bin', pk),
                           (setup / 'verifying_key.bin', vk), (build / 'vk.bin', vk),
                           (setup / 'metadata.json', json.dumps(meta)), (build / 'metadata.json', json.dumps(meta))]:
            put(path, data)
        def run():
            audit.check_project(self.bundle, self.circuits, name)
        with self.assertRaises(ValueError):
            run()
        with patch.dict(audit.RECORD, {name: audit.sha(record)}):
            run()
            for path, bad in [(build / 'circuit.xbc', b'other'), (project / 'src/lib.rs', b'changed'),
                              (build / 'vk.bin', bytes(len(vk))), (build / 'pk.bin', pk[:-1]),
                              (setup / 'contribution_0002.json', b'{}')]:
                with self.subTest(path=path.name):
                    saved = path.read_bytes() if path.exists() else None
                    put(path, bad)
                    with self.assertRaises(ValueError):
                        run()
                    if saved is None:
                        path.unlink()
                    else:
                        put(path, saved)
            for bad in (pk[:-2], pk + b'x', pk[:14] + bytes(len(vk)) + pk[14 + len(vk):],
                        pk.replace(after, before), pk.replace(le64(16), le64(8))):
                put(setup / 'proving_key.bin', bad)
                put(build / 'pk.bin', bad)
                with self.assertRaises(ValueError):
                    run()
            put(setup / 'proving_key.bin', pk)
            put(build / 'pk.bin', pk)
            for change in (dict(production_safe=False), dict(num_public_inputs=33),
                           dict(deterministic_rng_seed=4712), dict(backend_version='other')):
                for folder in (setup, build):
                    put(folder / 'metadata.json', json.dumps(dict(meta, **change)))
                with self.assertRaises(ValueError):
                    run()

    def test_a_passing_inventory_cannot_approve_release(self):
        with patch.multiple(audit, **{key: lambda *x: None for key in
                            ('phase1', 'check_values', 'check_project', 'check_record', 'check_export')}), \
                patch.object(audit, 'digest', return_value=audit.BINARY):
            report = audit.inventory(self.bundle, self.root, self.root, self.circuits)
        self.assertTrue(report['inventory_ok'])
        self.assertEqual(report['platform_owner_status'], 'matched')
        self.assertEqual(report['release'], 'BLOCKED')
        self.assertFalse(report['ceremony_verified'])
        self.assertFalse(report['validator_executed'])


if __name__ == '__main__':
    unittest.main()
