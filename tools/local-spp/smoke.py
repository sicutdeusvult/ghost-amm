#!/usr/bin/env python3
"""Prove the four pinned synthetic requests, then verify every response offline."""
import argparse
import hashlib
import http.client
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import serve
from serve import require

# SHA-256 of deterministic JSON from the existing Go synthetic fixture.
REQUESTS = {
    'transfer_eddsa_ring_1_2.key': '1dc2eecd84e72ccd8ff277b64aac8fefdb71a85009722acfb7a7c3743ca14e4e',
    'transfer_ring_1_2.key': '265b455c692ec960e3ca1944957fe15208964db8113c29d628a96f930c1f7897',
    'transfer_ring_2_4.key': '40ed8d69e1b600fbed798c138c25d3e39f2f96bfd7104e8175b6490a537f0ec5',
    'transfer_ring_3_4.key': '0269f88013b309d7633d115016b255f7da1f769a5721c6ec20c8b493ec37eabd',
}


def request(key, data):
    require(hashlib.sha256(data).hexdigest() == REQUESTS[key])
    client = http.client.HTTPConnection(serve.ADDRESS, serve.PORT, timeout=120)
    try:
        client.request('POST', '/prove/' + key.removesuffix('.key'), data,
                       {'Content-Type': 'application/json', 'X-Sync': 'true'})
        response = client.getresponse()
        body = response.read(8193)
        require(response.status == 200 and 0 < len(body) <= 8192)
        require(json.loads(body, object_pairs_hook=serve.unique)['provingKeySha256'] == serve.KEYS[key][1])
        return body  # The Go verifier also requires byte-for-byte canonical encoding.
    finally:
        client.close()


def isolated():
    require(not Path('/home').exists() and not Path('/mnt').exists())
    with serve.active(Path('/spr')) as proc:
        for name in sorted(REQUESTS):
            require(proc.poll() is None)
            with (Path('/inputs') / (name + '.request')).open('rb') as src:
                body = request(name, src.read(65537))
            with (Path('/out') / (name + '.json')).open('xb') as f:
                f.write(body)
        serve.metadata(serve.get('/health'), serve.get('/proving-keys'))


def sandbox(bundle, root):
    require(os.geteuid() and REQUESTS.keys() == serve.KEYS.keys())
    out = root / 'fresh'
    out.mkdir(mode=0o700)
    cmd = ['/usr/bin/bwrap', '--unshare-all', '--die-with-parent', '--new-session']
    for path in ('/usr', '/bin', '/lib', '/lib64'):
        cmd.extend(['--ro-bind', path, path])
    for name in ('smoke.py', 'serve.py'):
        cmd.extend(['--ro-bind', HERE / name, '/tools/' + name])
    for name in REQUESTS:
        leaf = name + '.request'
        cmd.extend(['--ro-bind', root / 'inputs' / leaf, '/inputs/' + leaf])
    cmd.extend(['--dev', '/dev', '--proc', '/proc', '--tmpfs', '/tmp', '--chdir', '/tmp',
                '--ro-bind', bundle, '/spr', '--bind', out, '/out', '--',
                '/usr/bin/python3', '-ISB', '/tools/smoke.py', '--inside'])
    subprocess.run(cmd, check=True, timeout=660, stdin=subprocess.DEVNULL,
                   env={'PATH': '/usr/bin:/bin', 'HOME': '/tmp'})


def controls(root, upstream, keys):
    import prepare
    import replay_spp_v11 as replay
    server, ref, report = prepare.sources(upstream, root)
    replay.stage_controls(root, ref, report, keys)
    env = prepare.build_environment(root)
    require(prepare.run(['go', 'version'], server, env).strip() == prepare.GO)
    flags = replay.build_flags(server, env)
    prepare.run(['go', 'test', '-c', *flags, '-o', '../../fixture.test',
                 './circuits/spp_transaction/shared'], server, env)
    prepare.run(['go', 'build', *flags, '-o', '../../new-check', '../../main.go'], server, env)
    prepare.run(['go', 'mod', 'verify'], server, env)
    for name, field in [('fixture.test', 'fixture_binary_sha256'), ('new-check', 'verifier_sha256')]:
        require(prepare.digest(root / name) == replay.REBUILD[field])
    (root / 'inputs').mkdir()
    prepare.run(['./fixture.test', '-test.run', '^TestGhostSyntheticInputs$', '-test.timeout', '2m'],
                root, dict(GHOST_LOOPBACK='1', GOMAXPROCS='4', TMPDIR=str(root),
                           AEGLOS_FIXTURES=str(root / 'inputs')))
    for name, sha in REQUESTS.items():
        require(prepare.digest(root / 'inputs' / (name + '.request')) == sha)


def check(root, keys):
    import prepare
    import replay_spp_v11 as replay
    # Fresh responses live in their own directory. Neither the namespace nor
    # the verifier reads the archive staged in "replies" by stage_controls.
    out = root / 'fresh'
    require({p.name for p in out.iterdir()} == {n + '.json' for n in REQUESTS})
    raw = prepare.run(['./new-check', 'responses', str(keys), 'inputs', 'fresh'],
                      root, dict(GOMAXPROCS='4', TMPDIR=str(root)))
    require(b' WRN ' not in raw and b' ERR ' not in raw and b'version (binary) mismatch' not in raw)
    lines = [line for line in raw.decode('ascii').splitlines() if line.startswith('RESPONSE ')]
    hashes = {k: prepare.digest(out / (k + '.json')) for k in sorted(REQUESTS)}
    require(lines == [f'RESPONSE {k} {replay.STATEMENTS[k]} {sha}' for k, sha in hashes.items()])
    return dict(synthetic=True, proofs_verified=len(lines), alternate_statements_rejected=len(lines),
                proof_sha256=hashes, hosted_proof_requests=0, release='BLOCKED', release_authorized=False)


def main():
    if sys.argv[1:] == ['--inside']:
        isolated()
        return
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument('--upstream', type=Path, required=True)
    parser.add_argument('bundle', type=Path)
    args = parser.parse_args()
    serve.verify(args.bundle)
    with tempfile.TemporaryDirectory() as work:
        root = Path(work).resolve()
        keys = args.bundle / 'keys'
        controls(root, args.upstream, keys)
        sandbox(args.bundle, root)
        print(json.dumps(check(root, keys), sort_keys=True))


if __name__ == '__main__':
    os.umask(0o077)
    try:
        main()
    except (OSError, ValueError, KeyError, TypeError, RecursionError, RuntimeError,
            subprocess.SubprocessError, http.client.HTTPException):
        sys.exit('Local SPP rehearsal incomplete. Release blocked.')
