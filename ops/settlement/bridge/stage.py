"""Stage only the trusted Ghost router and its imports, with no server entry point."""
import argparse
import hashlib
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
ROUTER = 'server/src/ghost-engine.ts'
PINS = {
    ROUTER: '7e87a13da26dd8d2da6871374ac4b0e0b62386c7eaed0ca7380891cd65587ae9',
    'server/src/http.ts': 'f9f5f64ceba1a105dc1023149b6d5e5fcd1252012d1ae063b2b0638e9bd6e846',
    'shared/src/ghost-engine/doors.ts': '96045f5bb4af469663de4512e9f05add5418809301efa5b5f66299365092c2ad',
    'shared/src/ghost-engine/profile.ts': '4e957c5454c66612c42e3377621a3b012732d7703dee27d748a71f0ce1edf06e',
    'shared/src/ghost-engine/site.ts': '1a8433923802abde1ae68154f989e8fc7ebd2eb5ba46876a4ccc342bf7771aee',
    'package.json': 'd4ce8fc76c47fd9225a2d68153701178040987a49d2e51786e1bbac51c16eafe',
    'package-lock.json': '60a47593ca2f69032e67d9c34c71fa6a4e2152b1fdf9290a9a28ad8b3680dde8',
    'tsconfig.base.json': '6efb06a279dfa58b1029dcb5afe45777a9262347e51f399e5b01fa23eff4b957',
    'tsconfig.node.json': '6573b3768f6e3eb88b037a21b3fed537d4a6a8b9d7d35042752ed93f8b29dffb',
}


def stage(dest):
    if dest != dest.resolve() or dest.is_relative_to(ROOT) or dest.is_symlink():
        raise ValueError('Choose a new canonical absolute path outside the checkout')
    files = {path: (ROOT / 'launchpad' / path).read_bytes() for path in PINS}
    if any(hashlib.sha256(files[path]).hexdigest() != pin for path, pin in PINS.items()):
        raise ValueError('Launchpad source changed')
    # Keep the existing parsers and public route restrictions. Remove the
    # generic HTTP fallback and leave an unconfigured router disconnected.
    code = files[ROUTER].decode()
    before = 'ghostDoors({ baseUrl: serviceUrl, timeoutMs: 8_000 })'
    if code.count(before) != 1:
        raise ValueError('Unexpected router source')
    code = code.replace(before, 'loopbackDoors(serviceUrl)')
    files[ROUTER] = b"import { loopbackDoors } from './loopback.js';\n" + code.encode()
    files['server/src/loopback.ts'] = (HERE / 'loopback.ts').read_bytes()
    files['test-bridge.mjs'] = (HERE / 'test-bridge.mjs').read_bytes()
    dest.mkdir(mode=0o700)
    for path, body in files.items():
        target = dest / path
        target.parent.mkdir(parents=True, exist_ok=True)
        with target.open('xb') as f:
            f.write(body)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('dest', type=Path)
    stage(parser.parse_args().dest)
