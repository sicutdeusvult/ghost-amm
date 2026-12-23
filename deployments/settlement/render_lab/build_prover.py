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
    parser.add_argument('upstream', type=Path)
    parser.add_argument('target', type=Path)
    args = parser.parse_args()
    build(args.upstream.resolve(strict=True), args.target.absolute())
