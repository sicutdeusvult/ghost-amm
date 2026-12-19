#!/usr/bin/python3 -I
"""V70 bridge for the unchanged ghost-service CLI in the isolated rehearsal.

fresh.projects checks both complete projects before the launcher mounts the
staged files read-only. The service checks each returned statement against its
own Rust calculation before building the pool transaction.
"""
import os
from pathlib import Path
import re
import socket
import subprocess
import sys

RELEASE = Path('/release')
TMP = Path('/tmp')
RELATIONS = {
    'market': (33, r'(?:open-[0-9a-f]{8}|fill-[0-9]+-v[0-9]+|claim-[0-9a-f]{8}-(?:creator|platform)-v[0-9]+)-s[0-9]+'),
    'refund': (6, r'refund-[0-9]+-s[0-9]+'),
}


def require(ok):
    if not ok:
        raise ValueError('Invalid worker proof request or result')


def regular(path):
    require(path.is_file() and path.resolve() == path and path.stat().st_nlink == 1)
    return path


def exact(path, size):
    require(regular(path).stat().st_size == size)
    data = path.read_bytes()
    require(len(data) == size)
    return data


def run(action, *args):
    result = subprocess.run(
        [RELEASE / 'xark', action, *args], timeout=120, stdin=subprocess.DEVNULL,
        stdout=subprocess.PIPE if action == 'verify' else subprocess.DEVNULL,
        stderr=subprocess.DEVNULL, env=dict(PATH='/usr/bin:/bin', HOME='/tmp',
                                          LANG='C.UTF-8', RAYON_NUM_THREADS='2',
                                          RUST_MIN_STACK='16777216'))
    require(result.returncode == 0)
    if action == 'verify':
        require(b'Proof verified' in result.stdout)


def dispatch(args):
    project = Path.cwd()
    name = project.name
    require(name in RELATIONS and project == RELEASE / 'projects' / name)
    fields, pattern = RELATIONS[name]
    require(len(args) >= 3 and args[0] in ('prove', 'export'))
    path = Path(args[2])
    base = path if args[0] == 'prove' else path.parent
    state = base.parent
    require(state.parent.parent == TMP and state.name == 'state' and state.resolve() == state)
    require(re.fullmatch(pattern, base.stem))
    witness = base.with_suffix('.json')
    proof = base.with_suffix('.proof')
    export = base.with_suffix('.export')
    public = proof / 'public_inputs.bin'
    binary = proof / 'proof.bin'
    crate = f'ghost-{name}-verifier'
    if args[0] == 'prove':
        regular(witness)
        try:
            require(args == ['prove', '--inputs', str(witness), '--out', str(proof)])
            require(not os.path.lexists(proof))
            run('prove', project, '--proving-key', project / 'pk.bin',
                '--inputs', witness, '--out', proof)
            return

        except BaseException:
            witness.unlink(missing_ok=True)
            raise

    # The Rust caller removes the private inputs before asking for export.
    # This branch must never touch a surviving witness.
    require(not os.path.lexists(witness))
    require(args == ['export', '--proof', str(binary), '--public-inputs', str(public),
                     '--out', str(export), '--crate-name', crate])
    require(not os.path.lexists(export))
    statement = exact(public, 8 + fields * 32)
    require(statement[:8] == fields.to_bytes(8, 'little'))
    common = [project, '--verifying-key', project / 'vk.bin', '--proof', regular(binary),
              '--public-inputs', public]
    run('verify', *common)
    run('export', *common, '--out', export, '--crate-name', crate)
    vk = RELEASE / 'deployments/mainnet/verifier' / f'{name}.verifying_key.solana.bin'
    size = 448 + (fields + 1) * 64
    require(exact(export / 'verifying_key.solana.bin', size) == exact(vk, size))
    wire = exact(export / 'instruction_data.bin', 256 + fields * 32)
    require(wire[256:] == statement[8:])


def main(args):
    os.umask(0o077)
    try:
        require(os.geteuid() and not Path('/mnt/c').exists()
                and {n for _, n in socket.if_nameindex()} == {'lo'})
        dispatch(args)
    except (OSError, RuntimeError, ValueError, subprocess.SubprocessError):
        sys.exit('V70 worker proof check failed')


if __name__ == '__main__':
    main(sys.argv[1:])
