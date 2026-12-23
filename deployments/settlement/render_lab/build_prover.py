"""Stage pinned public SPP v1.1 assets and the offline verifier for the Render lab."""
import argparse
import os
from pathlib import Path
import shutil
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parent))
import proving
from proving import prepare, require, smoke


GO_SHA256 = '309fc42328fbde1e2e57f9f464c0114f7c2a87cd9096c054ea7fb258894168c9'


def toolchain(work):
    """Set the environment inside Python after any native runtime PATH setup."""
    compiler = work / 'go/bin/go'
    require(compiler.resolve(strict=True) == compiler and prepare.digest(compiler) == GO_SHA256)
    os.environ.update(PATH=f'{compiler.parent}:/usr/bin:/bin', GOPATH=str(work / 'modules'),
                      GOMODCACHE=str(work / 'modules/pkg/mod'), GOCACHE=str(work / 'go-build'))
    env = prepare.build_environment(work)
    require(shutil.which('go', path=env['PATH']) == str(compiler))
    require(prepare.run(['go', 'version'], work, env).strip() == prepare.GO)
    print('Pinned Go executable verified in the builder process.', flush=True)


def build(upstream, target):
    require(target.is_absolute() and target.resolve() == target and not os.path.lexists(target))
    # prepare.fetch enforces a fresh build outside the source checkout. Publish
    # only the final allowlisted files into the Render build output.
    temp = Path(tempfile.gettempdir()).resolve()
    if temp.is_relative_to(prepare.ROOT):
        temp = Path('/tmp')
    with tempfile.TemporaryDirectory(dir=temp) as work, \
            tempfile.TemporaryDirectory(dir=target.parent) as stage:
        root = Path(work).resolve()
        output = Path(stage).resolve() / 'ready'
        output.mkdir(mode=0o700)
        prepare.fetch(upstream, root / 'spr')
        smoke.controls(root, upstream, root / 'spr/keys')
        shutil.copytree(root / 'spr', output / 'spr')
        shutil.copytree(root / 'inputs', output / 'inputs')
        shutil.copyfile(root / 'new-check', output / 'new-check')
        (output / 'new-check').chmod(0o500)
        proving.inspect(output)
        require(not os.path.lexists(target))
        output.rename(target)
    print('Render lab ready. Four pinned synthetic inputs, prover and offline verifier. Release blocked.')


if __name__ == '__main__':
    os.umask(0o077)
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument('--tools', type=Path)
    parser.add_argument('upstream', type=Path)
    parser.add_argument('target', type=Path)
    args = parser.parse_args()
    if args.tools:
        toolchain(args.tools.resolve(strict=True))
    build(args.upstream.resolve(strict=True), args.target.absolute())
