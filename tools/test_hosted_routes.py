"""Offline route evidence fixtures. No network, signer or proof requests."""
from copy import deepcopy
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parent))
import hosted_routes as routes


class Routes(unittest.TestCase):
    def setUp(self):
        observer = routes.monitor.observer
        self.now = 1800000000
        views = {host: dict(head=observer.ARCHIVE_MIN_SLOT, slot=observer.ARCHIVE_MIN_SLOT + 1,
                            block_time=self.now - 2) for host in observer.HOSTS}
        self.chain = observer._report(self.now, views, dict(activated=False, paused=False, authority_rail=False),
                                      profile=observer.pool.SNAPSHOT)
        self.key = 'transfer_eddsa_ring_1_2.key'
        self.v1, self.v2 = routes.load(routes.BASELINE)['catalogs']
        health = dict(ok=True, count=4, listed={name: 'yes' for name in routes.KEYS})
        self.capture = dict(
            schema=1, endpoint=routes.ENDPOINT, started=self.now - 10, finished=self.now - 5,
            attested=True, proof_requested=False, serving_verified=False, release='BLOCKED',
            sdk=self.v1['sdk'], wire='v1', pcr0=self.v1['pcr0'], entries=4,
            before=health, after=deepcopy(health), runtime='default_key_loaded',
            requests=[dict(label=name, status=200, wire_header_matches=i >= 2)
                      for i, name in enumerate(routes.SEQUENCE)],
            artifacts={name: dict(sha256=digest, size=routes.KEY_SIZES[name])
                       for name, digest in routes.KEYS.items()})

    def review(self, expected=False):
        result = routes.compare(self.chain, self.capture, self.now)
        self.assertIs(result['metadata_match'], expected)
        self.assertIs(result['serving_verified'], False)
        self.assertIs(result['proofs_tested'], False)
        self.assertIs(result['release_authorized'], False)
        self.assertEqual(result['release'], 'BLOCKED')
        return result

    def test_rotated_keys_cannot_be_substituted(self):
        observer = routes.monitor.observer
        self.chain["profile"] = observer.pool.V11
        with self.assertRaises(ValueError):
            self.review()
        for row in self.chain["providers"].values():
            row.update(head=observer.MIN_SLOT, slot=observer.MIN_SLOT + 1)
        self.assertEqual({row["artifact"] for row in self.review()["keys"].values()}, {"hash_mismatch"})
        keys, sizes = routes.pins(observer.pool.V11)
        self.capture["artifacts"] = {name: dict(sha256=pin, size=sizes[name]) for name, pin in keys.items()}
        self.review(True)
        self.capture["artifacts"][self.key]["size"] = routes.KEY_SIZES[self.key]
        self.assertEqual(self.review()["keys"][self.key]["artifact"], "size_mismatch")

    def test_metadata_alone_never_confirms_serving_or_release(self):
        self.assertEqual(self.review(True)['ring'], 'pending')
        self.chain.update(activated=True, state='active')
        self.assertEqual(self.review(True)['ring'], 'active')

    def test_archived_observations_do_not_imply_proof_delivery(self):
        report = routes.load(routes.ROOT / 'docs/evidence/2026-12-19-hosted-routes.json')
        self.assertEqual(len(report['observations']), 2)
        # Replay against the time of collection. The CLI always uses wall time.
        for sample, count in zip(report['observations'], (4, 0)):
            result = routes.compare(report['chain'], sample, report['chain']['checked_at'])
            self.assertEqual(result['health_http'], [404, 404])
            self.assertTrue(result['checks']['fresh'])
            self.assertEqual(sum(r['artifact'] == 'match' for r in result['keys'].values()), count)
            self.assertFalse(result['metadata_match'] or result['serving_verified'])

    def test_health_unpublished(self):
        for i, label in [(2, 'before'), (5, 'after')]:
            self.capture['requests'][i].update(status=404, wire_header_matches=False)
            self.capture[label] = dict(ok=False, count=None, listed={name: 'unknown' for name in routes.KEYS})
        result = self.review()
        self.assertEqual(result['health_http'], [404, 404])
        self.assertTrue(result['checks']['four_exact_artifacts'])
        self.assertEqual(result['keys'][self.key]['health'], 'unknown')

    def test_no_catalog_routes_stitching_across_images(self):
        self.capture['artifacts'][self.key] = None
        self.assertEqual(self.review()['keys'][self.key]['artifact'], 'missing')
        self.capture['pcr0'] = self.v2['pcr0']
        self.assertFalse(self.review()['checks']['same_image_as_baseline'])

    def test_rejects_rotated_hash_and_wrong_size(self):
        item = self.capture['artifacts'][self.key]
        item['size'] += 1
        self.assertEqual(self.review()['keys'][self.key]['artifact'], 'size_mismatch')
        item['sha256'] = '6cd9fece05b23e9d1d7d43b552b1e4c26b1c9d48e14cac7629fd32eff39f9712'
        self.assertEqual(self.review()['keys'][self.key]['artifact'], 'hash_mismatch')

    def test_drift_alias_and_runtime_refusal(self):
        self.capture['after']['listed'][self.key] = 'no'
        self.assertEqual(self.review()['keys'][self.key]['health'], 'changed')
        for label in ('before', 'after'):
            self.capture[label]['listed'][self.key] = 'alias'
        self.assertEqual(self.review()['keys'][self.key]['health'], 'alias')
        for label in ('before', 'after'):
            self.capture[label]['listed'][self.key] = 'yes'
        self.capture['runtime'] = 'runtime_missing'
        self.assertFalse(self.review()['checks']['default_runtime_loaded'])

    def test_does_not_accept_old_or_future_reports(self):
        self.capture['finished'] = self.now + 1
        self.assertFalse(self.review()['checks']['fresh'])
        self.capture.update(started=self.now - 121, finished=self.now)
        self.assertFalse(self.review()['checks']['fresh'])
        self.chain['checked_at'] = self.now + 1
        with self.assertRaises(ValueError):
            self.review()

    def test_conflicting_chain_state(self):
        self.chain['activated'] = True
        with self.assertRaises(ValueError):
            self.review()

    def test_contradictory_evidence_fails_closed(self):
        for obj, field, bad in [
            (self.capture, 'proof_requested', True),
            (self.capture, 'serving_verified', True),
            (self.capture, 'attested', 1),
            (self.capture, 'endpoint', 'https://other.invalid'),
            (self.capture, 'sdk', self.v2['sdk']),
            (self.capture, 'entries', 3),
            (self.capture['before'], 'count', 0),
            (self.capture['requests'][2], 'status', 404),
            (self.capture['requests'][3], 'wire_header_matches', False),
            (self.capture['requests'][4], 'label', 'catalog'),
        ]:
            with self.subTest(field=field):
                original, obj[field] = obj[field], bad
                with self.assertRaises(ValueError):
                    self.review()
                obj[field] = original

    def test_cli_malformed_and_duplicate_fields_are_redacted(self):
        with tempfile.TemporaryDirectory() as path:
            sample = Path(path) / 'redacted'
            sample.write_text('{"label":"redacted","label":"value"}')
            result = subprocess.run([sys.executable, '-I', '-B', routes.__file__,
                                     '--chain', str(sample), '--sample', str(sample)],
                                    capture_output=True, timeout=10)
        self.assertEqual(result.returncode, 1)
        self.assertFalse(result.stderr)
        self.assertNotIn(b'redacted', result.stdout)
        self.assertEqual(json.loads(result.stdout)['release'], 'BLOCKED')


if __name__ == '__main__':
    unittest.main()
