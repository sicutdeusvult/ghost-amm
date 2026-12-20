"""Install the signed, ticketed Helius v1 client in a disposable host build."""
from pathlib import Path
import shutil

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
EVIDENCE = ROOT / 'docs/evidence/2026-12-20-helius-v1'


def replace_one(source: str, old: str, new: str) -> str:
    if source.count(old) != 1:
        raise ValueError('Unexpected settlement worker template')
    return source.replace(old, new)


def stage(src: Path) -> None:
    src = src.resolve(strict=True)
    if src.is_relative_to(ROOT / 'engine'):
        raise ValueError('Stage the host into a separate directory first')
    core = (src / 'core.rs').read_text()
    start = core.index('/// The local shielded pool prover.')
    end = core.index('/// Proves a ring transaction for the tree', start)
    core = core[:start] + 'include!("helius/worker.rs");\n' + core[end:]
    core = replace_one(core, 'fn prove_ring(prover:&ProverClient,', 'fn prove_ring(prover:&helius::Hosted,')
    core = replace_one(core, '/// Every pool transaction of this gate expires long after the clock of the simulated ledger.\n'
                       'const EXPIRY:u64=1_900_000_000;\n', '')
    core = replace_one(core, 'expiry_unix_ts=EXPIRY;', 'expiry_unix_ts=helius::expiry();')
    service = (src / 'service.rs').read_text()
    service = replace_one(service, 'prover:ProverClient,', 'prover:helius::Hosted,')
    service = replace_one(service, 'prover:local_prover(),',
                          'prover:helius::Hosted::new().expect("invalid hosted prover pins"),')

    # Already in the frozen graph through spr-client. Declare the HTTP trait
    # and serde directly, retaining both source and checksum for every locked package.
    manifest, lock = src.parent / 'Cargo.toml', src.parent / 'Cargo.lock'
    cargo = replace_one(manifest.read_text(), 'spr-circuit = "=0.10.0"',
                        'spr-api = "=0.10.0"\nspr-circuit = "=0.10.0"')
    cargo = replace_one(cargo, 'serde_json = "=1.0.154"',
                        'serde = { version = "=1.0.229", features = ["derive"] }\nserde_json = "=1.0.154"')
    frozen = lock.read_text()
    start = frozen.index('name = "ghost-atomic-cpi-host"')
    end = frozen.index('[[package]]', start)
    frozen = frozen[:start] + replace_one(frozen[start:end], ' "spr-circuit",',
                                         ' "spr-api",\n "spr-circuit",') + frozen[end:]

    end = frozen.index('[[package]]', start)
    frozen = frozen[:start] + replace_one(frozen[start:end], ' "serde_json",',
                                         ' "serde",\n "serde_json",') + frozen[end:]
    out = src / 'helius'
    out.mkdir()
    for name in ('worker.rs', 'hosted.rs', 'transport.rs', 'tests.rs', 'transport_tests.rs', 'synthetic.rs'):
        shutil.copyfile(HERE / name, out / name)
    for name in ('transfer_ring_1_2', 'transfer_ring_2_4', 'transfer_ring_3_4', 'transfer_eddsa_ring_1_2'):
        shutil.copyfile(EVIDENCE / f'{name}.key.json', out / f'{name}.key.json')
    (src / 'core.rs').write_text(core)
    (src / 'service.rs').write_text(service)
    manifest.write_text(cargo)
    lock.write_text(frozen)
