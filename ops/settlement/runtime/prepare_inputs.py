"""Stage only the original V70 inputs for offline review. Release remains BLOCKED."""
import argparse
import ctypes
import json
import os
from pathlib import Path
import shutil
import stat
import sys
import tempfile

TOOLS = Path(__file__).resolve().parents[3] / 'tools'
sys.path[:0] = [str(TOOLS), str(TOOLS / 'proof-review')]
import check_release_inputs as audit
import check_release_workspace as workspace
import fresh
from settlement_inputs import digest, plain, require


def bundle_files():
    # Never traverse the workspace or accept names from a build or deps file.
    yield Path('engine/sbf/ghost_atomic_cpi_gate.so')
    yield Path('keys/phase1.txt')
    for name, folder in audit.PROJECT.items():
        yield Path('export') / name / 'verifying_key.solana.bin'
        yield Path('keys/circuits') / name / 'circuit.xbc'
        for file in ('contribution_count', 'contribution_0001.json', 'baseline_delta_g1.bin',
                     'proving_key.bin', 'verifying_key.bin', 'circuit_meta.json', 'metadata.json'):
            yield Path('keys') / name / file
        for file in ('Cargo.toml', 'Cargo.lock', 'src/lib.rs'):
            yield Path(folder) / file
        for file in ('circuit.xbc', 'deps', 'sources.json', 'digest', 'schema.json', 'build-key',
                     'vk.bin', 'pk.bin', 'metadata.json'):
            yield Path(folder) / audit.BUILD / file


def verify(bundle, values, ptau, circuits, xark):
    require(digest(circuits) == workspace.RECORD_SHA256 and digest(xark) == fresh.XARK)
    for name, (folder, circuit, schema) in fresh.CIRCUITS.items():
        require(audit.PROJECT[name] == folder and audit.circuit_pin(circuits, folder) == circuit)
        require(digest(bundle / folder / audit.BUILD / 'schema.json') == schema)
    report = audit.inventory(bundle=bundle, values=values, ptau=ptau, circuits=circuits)
    require(report['inventory_ok'] is True and report['platform_owner_status'] == 'matched'
            and len(report['checks']) == 9 and all(report['checks'].values()))


def publish(stage, out):
    # Linux RENAME_NOREPLACE prevents replacing even a newly created empty directory.
    rename = ctypes.CDLL(None).renameat2
    rename.argtypes = [ctypes.c_int, ctypes.c_char_p, ctypes.c_int, ctypes.c_char_p, ctypes.c_uint]
    rename.restype = ctypes.c_int
    require(rename(-100, os.fsencode(stage), -100, os.fsencode(out), 1) == 0)


def prepare(v70, v62a, values, ptau, out):
    require(os.geteuid() != 0 and sys.platform == 'linux')
    for path in (v70, v62a, out.parent):
        require(path.is_absolute() and '..' not in path.parts and path.resolve(strict=True) == path
                and path.is_dir())
    parent = out.parent.stat()
    require(parent.st_uid == os.geteuid() and stat.S_IMODE(parent.st_mode) == 0o700)
    require(out.name not in ('', '..') and not os.path.lexists(out))
    for tree in (audit.ROOT, v70, v62a):
        require(not out.is_relative_to(tree) and not tree.is_relative_to(out))
    node = shutil.which('node')
    require(node and Path(node).is_absolute()
            and all(not Path(node).resolve().is_relative_to(tree) for tree in (v70, v62a)))

    xark = v62a / 'tools/xark'
    files = {Path('v70') / rel: v70 / rel for rel in bundle_files()}
    files.update({Path('values'): values, Path(audit.POWER): ptau,
                  Path('circuit.sha256'): workspace.RECORD, Path('bin/xark'): xark})
    for source in files.values():
        require(plain(source).stat().st_nlink == 1)
    before = {rel: digest(source) for rel, source in files.items()}
    verify(v70, values, ptau, workspace.RECORD, xark)

    with tempfile.TemporaryDirectory(dir=out.parent) as tmp:
        stage = Path(tmp) / 'inputs'
        stage.mkdir(mode=0o700)
        for rel, source in files.items():
            dest = stage / rel
            parent = stage
            for name in rel.parts[:-1]:
                parent /= name
                parent.mkdir(mode=0o700, exist_ok=True)
            fd = os.open(plain(source), os.O_RDONLY | os.O_NONBLOCK | os.O_NOFOLLOW)
            with os.fdopen(fd, 'rb') as src, dest.open('xb') as dst:
                info = os.fstat(fd)
                require(stat.S_ISREG(info.st_mode) and info.st_nlink == 1)
                shutil.copyfileobj(src, dst)
            dest.chmod(0o500 if rel == Path('bin/xark') else 0o400)
        verify(stage / 'v70', stage / 'values', stage / audit.POWER,
               stage / 'circuit.sha256', stage / 'bin/xark')
        for rel, source in files.items():
            require(digest(stage / rel) == before[rel] == digest(source))
        publish(stage, out)
    return len(files)


class Parser(argparse.ArgumentParser):
    def error(self, message):
        raise ValueError('invalid arguments')


def main(argv=None):
    parser = Parser(description=__doc__, allow_abbrev=False)
    for name in ('v70', 'v62a', 'values', 'ptau', 'out'):
        parser.add_argument('--' + name, type=Path, required=True)
    result = dict(release='BLOCKED', prepared=False, worker_started=False, installed=False)
    try:
        args = parser.parse_args(argv)
        result.update(files=prepare(**vars(args)), prepared=True)
    except Exception:
        # Never print private paths, operator data, or diagnostics from the SDK.
        print(json.dumps(result))
        return 2
    print(json.dumps(result))
    return 0


if __name__ == '__main__':
    os.umask(0o077)
    sys.exit(main())
