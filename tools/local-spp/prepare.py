#!/usr/bin/env python3
"""Verify a local v1.1 prover bundle, or build a new bundle from pinned public inputs."""
import argparse
import http.client
import json
import os
from pathlib import Path
import platform
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent)]
import serve
from check_spp_v11 import LOCKS, ROOT, pinned, reference
from replay_spp_v11 import REBUILD, REPORT, REPORT_HASH, build_flags, run, stage_source
from restore_spr import download
from settlement_inputs import digest, require

GO = b'go version go1.27.5 linux/amd64'
CDN = 'https://d3gbdb0egjwcw9.cloudfront.net/'


def build_environment(tmp):
    # Do not let Go auto-install another toolchain, use a parent workspace,
    # read user go env settings or inherit custom build/instrumentation flags.
    env = {k: os.environ[k] for k in ('PATH', 'HOME', 'GOPATH', 'GOCACHE', 'GOMODCACHE',
                                      'HTTPS_PROXY', 'https_proxy', 'SSL_CERT_FILE')
           if k in os.environ}
    env.update(CGO_ENABLED='0', GOARCH='amd64', GOAMD64='v1', GOOS='linux',
               GOENV='off', GOWORK='off', GOTELEMETRY='off', GOMAXPROCS='4',
               GOTOOLCHAIN='local', GOAUTH='off', TMPDIR=str(tmp))
    return env


def sources(upstream, tmp):
    require(sys.platform == 'linux' and platform.machine() == 'x86_64')
    require(upstream.is_absolute() and upstream.resolve(strict=True) == upstream)
    ref = reference()
    report = json.loads(pinned(REPORT, REPORT_HASH))
    require(report['upstream_commit'] == ref['upstream']['commit'])
    require(REBUILD['prover_sha256'] == serve.PROVER[1])
    require(report['key_sha256'] == ref['keys'] and ref['keys'].keys() == serve.KEYS.keys())
    server = tmp / 'prover/server'
    stage_source(upstream / 'prover/server', server)
    expected = report['proving_keys_lock_sha256']
    require(ref['source_sha256'][LOCKS + 'proving-keys.lock'] == expected)
    lock = json.loads(pinned(tmp / LOCKS / 'proving-keys.lock', expected))
    require(lock['prefix'] == ref['catalog_prefix'])
    for name, (size, sha) in serve.KEYS.items():
        require(lock['keys'][name] == dict(size=size, sha256=sha))
        require(report['key_bytes'][name] == size and ref['keys'][name] == sha)
    return server, ref, report


def build(server, target):
    env = build_environment(server.parent.parent)
    require(run(['go', 'version'], server, env).strip() == GO)
    lockfiles = [server / n for n in ('go.mod', 'go.sum')]
    before = [digest(p) for p in lockfiles]
    run(['go', 'build', *build_flags(server, env), '-o', str(target), '.'], server, env)
    print('Public prover build:', target.stat().st_size, 'bytes, SHA-256', digest(target), flush=True)
    run(['go', 'mod', 'verify'], server, env)
    require(before == [digest(p) for p in lockfiles])
    target.chmod(0o500)
    serve.check_file(target, serve.PROVER, executable=True)


def destination(path):
    require(path.is_absolute() and path.resolve() == path)
    require(not path.is_relative_to(ROOT) and not os.path.lexists(path))
    parent = path.parent.stat()
    require(parent.st_uid in (0, os.geteuid()))
    require(not (parent.st_mode & 0o022) or bool(parent.st_mode & 0o1000))


def fetch(upstream, path):
    destination(path)
    with tempfile.TemporaryDirectory(prefix='.local-spp-', dir=path.parent) as temp:
        tmp = Path(temp)
        server, ref, _ = sources(upstream, tmp)
        bundle = tmp / 'bundle'
        keys = bundle / 'keys'
        keys.mkdir(parents=True, mode=0o700)
        print('Pinned public prover source verified. Building with Go 1.27.5.', flush=True)
        build(server, bundle / 'prover')
        for name, (size, sha) in serve.KEYS.items():
            print('Checking', name, flush=True)
            download(keys / name, CDN + ref['catalog_prefix'] + '/' + name, size, sha)
            (keys / name).chmod(0o400)
        serve.verify(bundle)
        # Publish only a complete bundle. Never merge with a previous version.
        destination(path)
        bundle.rename(path)


def main():
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument('bundle', type=Path, help='absolute private directory outside the Ghost checkout')
    parser.add_argument('--fetch', action='store_true', help='build and download into a new directory')
    parser.add_argument('--upstream', type=Path, help='absolute path to the pinned privacy-rings checkout')
    args = parser.parse_args()
    if args.fetch != (args.upstream is not None):
        parser.error('use --fetch and --upstream together')
    if args.fetch:
        fetch(args.upstream, args.bundle)
    else:
        serve.verify(args.bundle)
    print('SPP v1.1 prover and four key files verified. No proofs requested. Release blocked.')


if __name__ == '__main__':
    os.umask(0o077)
    try:
        main()
    except (OSError, ValueError, KeyError, TypeError, RuntimeError, http.client.HTTPException,
            subprocess.SubprocessError):
        sys.exit('Local SPP preparation failed. Check source, dependencies, hashes and destination.')
