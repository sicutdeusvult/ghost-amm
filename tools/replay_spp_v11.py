#!/usr/bin/env python3
"""Replay the four public SPP v1.1 test proofs offline from pinned source and keys.

Use a clean privacy-rings checkout, Go 1.27.5 on linux/amd64, and a populated
module cache. No prover, RPC, wallet, signing or external service is invoked.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parent))
from check_spp_v11 import ROOT, pinned, reference
from settlement_inputs import digest, plain, require
from verify_hosted_proofs import STATEMENTS

REPORT = ROOT / 'docs/evidence/2026-12-23-spp-v11-local.json'
REPORT_HASH = '50d722db88da29993e8a56ef28f6fa9cf885cc69ca8d4d03f51636434c5c25d6'
SOURCE_HASH = '0ce247082243ab40041ae4d827208caf91f5c7f048154b732d4454700b6baa1d'
PROOFS = ROOT / 'ops/settlement/interop/proofs'
# Preserve the first build's report above. These pins use the same source
# and Go version, with path-independent assembly metadata on clean builders.
REBUILD = {
    'prover_sha256': 'a7c63e3d9b107600387db6bcdf2860de206de82bfed427b6b4772f2b2e7e3b25',
    'fixture_binary_sha256': 'c6122c4fbcfbccf33af7542d4fecea4e196f48bc74788a25030e57ae026070a7',
    'verifier_sha256': 'a3340cbd34e88f40cc230f5e574a0783c8f754697a7439298772c00056518824',
}


def stage_source(source, target):
    """Hash each relative path, a NUL and its binary SHA-256, in sorted Path order."""
    tree = hashlib.sha256()
    remaining = 10_865_096
    for path in sorted(source.rglob('*')):
        require(not path.is_symlink())
        if path.is_dir():
            continue
        rel = path.relative_to(source)
        with plain(path).open('rb') as stream:
            data = stream.read(remaining + 1)
        remaining -= len(data)
        require(remaining >= 0)
        tree.update(rel.as_posix().encode() + b'\0' + hashlib.sha256(data).digest())
        dest = target / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(data)
    require(remaining == 0 and tree.hexdigest() == SOURCE_HASH)


def stage_controls(root, ref, report, keys):
    """Only substitute the four rotations and the exact new maximum file size."""
    server = root / 'prover/server'
    lock = json.loads(pinned(server / 'prover/provingkeys/proving-keys.lock',
                             report['proving_keys_lock_sha256']))['keys']
    build = report['build']
    template = pinned(PROOFS / 'main.go', build['verifier_template_sha256'])
    require(report['upstream_commit'] == ref['upstream']['commit'])
    require(report['key_sha256'] == ref['keys'] and STATEMENTS == report['public_statement_sha256'])
    require(template.count(b'90000000') == 1)
    template = template.replace(b'90000000', str(max(report['key_bytes'].values())).encode())
    answers = root / 'replies'
    answers.mkdir()
    for name, pin in ref['keys'].items():
        old = ref['previous_keys'][name].encode()
        require(template.count(old) == 1)
        template = template.replace(old, pin.encode())
        require(lock[name]['sha256'] == pin)
        source = plain(keys / name)
        require(source.stat().st_size == lock[name]['size'] == report['key_bytes'][name])
        require(digest(source) == pin)
        answer = name + '.json'
        body = pinned(REPORT.with_suffix('') / answer, report['canonical_proof_sha256'][name])
        (answers / answer).write_bytes(body)
    require(hashlib.sha256(template).hexdigest() == build['verifier_source_sha256'])
    (root / 'main.go').write_bytes(template)
    fixture = pinned(PROOFS / 'fixture_test.go.in', build['fixture_source_sha256'])
    (server / 'circuits/spp_transaction/shared/ghost_fixture_test.go').write_bytes(fixture)


def run(args, cwd, env):
    return subprocess.run(args, cwd=cwd, env=env, stdin=subprocess.DEVNULL, timeout=300,
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT, check=True).stdout


def build_flags(server, env):
    wrapper = Path(__file__).resolve().with_name('trim_gnark_asm.py')
    cache = run(['go', 'env', 'GOMODCACHE'], server, env).decode().rstrip('\n')
    require(Path(cache).is_absolute() and ';' not in cache and '=>' not in cache)
    require('"' not in str(wrapper))
    env['GOMODCACHE'] = cache
    # Give Go a distinct cache key for the trimmed assembly. The macro is
    # unused by gnark-crypto. Go does not key the cache on -toolexec alone.
    return ['-buildvcs=false', '-trimpath', '-mod=readonly',
            f'-toolexec=/usr/bin/python3 -ISB "{wrapper}"',
            '-asmflags=github.com/consensys/gnark-crypto/...=-D=GHOST_SPP_V11']


def replay(upstream, keys):
    report = json.loads(pinned(REPORT, REPORT_HASH))
    with tempfile.TemporaryDirectory() as temp:
        root = Path(temp).resolve()
        server = root / 'prover/server'
        stage_source(Path(os.path.abspath(upstream)) / 'prover/server', server)
        keys = Path(os.path.abspath(keys))
        stage_controls(root, reference(), report, keys)
        build_env = {k: os.environ[k] for k in ('PATH', 'HOME', 'GOPATH', 'GOCACHE', 'GOMODCACHE')
                     if k in os.environ}
        build_env.update(CGO_ENABLED='0', GOWORK='off', GOENV='off', GOTELEMETRY='off',
                         GOTOOLCHAIN='local', GOPROXY='off', GOMAXPROCS='4', TMPDIR=str(root))
        require(run(['go', 'version'], server, build_env).strip() == b'go version go1.27.5 linux/amd64')
        flags = build_flags(server, build_env)
        run(['go', 'test', '-c', *flags, '-o', '../../fixture.test', './circuits/spp_transaction/shared'],
            server, build_env)
        run(['go', 'build', *flags, '-o', '../../new-check', '../../main.go'], server, build_env)
        run(['go', 'mod', 'verify'], server, build_env)
        require(digest(root / 'fixture.test') == REBUILD['fixture_binary_sha256'])
        require(digest(root / 'new-check') == REBUILD['verifier_sha256'])
        (root / 'inputs').mkdir()
        env = dict(GOMAXPROCS='4', TMPDIR=str(root), AEGLOS_FIXTURES=str(root / 'inputs'))
        run(['./fixture.test', '-test.run', '^TestGhostSyntheticInputs$', '-test.timeout', '2m'], root, env)
        raw = run(['./new-check', 'responses', str(keys), 'inputs', 'replies'], root, env)
        lines = [line for line in raw.decode('ascii').splitlines() if line.startswith('RESPONSE ')]
        require(b' WRN ' not in raw and b' ERR ' not in raw and b'version (binary) mismatch' not in raw)
        proofs = report['canonical_proof_sha256']
        require(lines == [f'RESPONSE {n} {STATEMENTS[n]} {proofs[n]}' for n in sorted(STATEMENTS)])
    return dict(synthetic=True, proofs_verified=len(lines), alternate_statements_rejected=len(lines),
                hosted_compatibility_verified=False, release='BLOCKED', release_authorized=False)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument('--upstream', type=Path, required=True)
    parser.add_argument('--keys', type=Path, required=True)
    args = parser.parse_args()
    os.umask(0o077)
    try:
        print(json.dumps(replay(args.upstream, args.keys), sort_keys=True))
    except (OSError, KeyError, TypeError, RecursionError, ValueError, subprocess.SubprocessError):
        sys.exit('Offline proof replay incomplete. Check the source, Go toolchain, module cache and key pins.')
