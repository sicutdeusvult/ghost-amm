"""Bind a disposable settlement rehearsal to the [84; 32] test program only.

This modifies three fresh copies of the validator modules. The normal Agave
runner and operator archives retain their original identities and checks.
"""
from hashlib import sha256
from pathlib import Path
import stat


ROOT = Path(__file__).resolve().parents[4]
PROGRAM = '6gBq2J7rg3x2ic1de6QBSXq5WLfuaLfswGz7tvmKkz6P'
CREATION = '7fc3d933b2519365436020997baf0bd9cdf24b569826df581455ffb7cdbdcf24'
CONSTANTS = 'c96fa0531263c05dc3284ed70ea0764288270efe4d81c63287ba7cf4a858b15f'
MODULES = {
    'rehearse.py': 'e2ed84e0005098a0d9d5a9c349714bf5f37e14ec98f871c043a9e0a8185f38e7',
    'launch.py': 'ad04fb7843ad980ae7ebfbc38b1b845d1816fde626ae58996ad7cda92da21cf8',
    'validator.py': '9ab8dc565f884dd5ab079b55fda3f7430e17b26e2a1760e6c2c6251ab2313127',
}
TEST_VK = {
    'market': '7b44099f722dcd4e147cd5210f962026d2bf5be4f687ea1afb063ac87eb3c9e4',
    'refund': '2f37aa1eef33d154d5756d5931f490750c9ca587230ba9fb7e66dbc708d247a0',
}
GHOST_SIZE = 94_792
GHOST_SHA = 'f284dc89bce36df58e270999cdc2172396160f7eef2b0b63f52d9b1a034b4f04'
RELEASE_SHA = 'a4f1387c6364806454d7d2c6eb2044e10693f0e4c4beafa50c830481f162beee'
ARCHIVED = 'mainnet-482586541'
ROTATED = 'mainnet-484623741'


def require(ok, message):
    if not ok:
        raise ValueError(message)


def checked(path, expected=None, limit=65536):
    info = path.lstat()
    require(path == path.resolve(strict=True) and stat.S_ISREG(info.st_mode)
            and info.st_nlink == 1 and 0 < info.st_size <= limit, 'Unsafe staged file')
    data = path.read_bytes()
    require(len(data) == info.st_size and (expected is None or sha256(data).hexdigest() == expected),
            'Staged file does not match test profile')
    return data


def test_image(runtime):
    elf = checked(runtime / 'ghost.so', GHOST_SHA, GHOST_SIZE)
    require(len(elf) == GHOST_SIZE and elf.startswith(b'\x7fELF\x02\x01') and elf[18:20] == b'\xf7\x00',
            'Expected a local test SBF image')
    for name, pin in TEST_VK.items():
        key = f'{name}.verifying_key.solana.bin'
        test = checked(ROOT / 'engine/verifier' / key, pin)
        deployed = checked(ROOT / 'deployments/mainnet/verifier' / key)
        require(elf.count(test) == 1 and deployed not in elf, 'Expected test verifiers only')
    return len(elf), GHOST_SHA


def once(source, old, new):
    require(source.count(old) == 1, 'Unexpected validator template')
    return source.replace(old, new)


def modules(runtime, *, profile=ARCHIVED):
    require(profile in (ARCHIVED, ROTATED), 'Unknown seeded pool profile')
    svm = runtime / 'tools/svm'
    copies = {name: checked(svm / name, pin).decode('utf-8') for name, pin in MODULES.items()}
    # Remove standalone entry points. Only the isolated worker orchestrator
    # supplies the fresh ledger and the paths to the three pinned binaries.
    vm, launch, validator = (copies[name] for name in MODULES)
    vm = vm.split('\ndef main():', 1)[0]
    vm = once(vm, 'GHOST = Pubkey.from_string("DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp")',
              'GHOST = Pubkey.from_bytes(bytes([84]) * 32)')
    vm = once(vm, f'GHOST_SHA = "{RELEASE_SHA}"',
              f'GHOST_SIZE = {GHOST_SIZE}\nGHOST_SHA = "{GHOST_SHA}"')
    # Both ring and market addresses are derived from GHOST by the original
    # modules. Check the synthetic creation fixture against both before using it.
    launch = once(launch, "CREATE_SHA = '35cf806e96982b06f5467ae85a62483111432b0a78fd646806bbe6396f32f900'",
                  f"CREATE_SHA = '{CREATION}'")
    launch = once(launch, "(HERE.parents[1] / 'deployments/mainnet/constants.json').read_text()",
                  f"load(HERE.parents[1] / 'deployments/mainnet/constants.json', 512, '{CONSTANTS}')")
    launch = once(launch, "    at = trial.vm.get_account", """    ring = Pubkey.find_program_address([b'ring_auth'], GHOST)[0]
    check(instruction(doc['create']).accounts[0] == rw(market)
          and instruction(doc['deposit']).accounts[2] == ro(ring), 'Foreign test PDAs')
    at = trial.vm.get_account""")
    validator = validator.split('\ndef main():', 1)[0]
    if profile == ROTATED:
        # Pin the local ledger's pool loader and its second image check to
        # the same deployment. Never choose a profile from untrusted bytes.
        validator = once(validator, f"PROFILE = '{ARCHIVED}'", 'PROFILE = vm.ROTATED')
    validator = once(validator, "        self.genesis = self.rpc('getGenesisHash')",
                     """        self.genesis = self.rpc('getGenesisHash')
        check(self.genesis != '5eykt4UsFv8P8NJdTREpY1vzqKqZKvdpKuc147dw2N9d', 'Mainnet forbidden')""")
    start = validator.index('    check(mode in (', validator.index('def scenario('))
    stop = validator.index('    orders, roots = fixture', start)
    validator = validator[:start] + """    check_isolation()
    check(mode == 'settle' and fixture == ([], []) and opening is None and not control_only
          and work_root == Path('/work') and Path.cwd() == Path('/tmp')
          and (binary, ghost, pool) == tuple(Path('/runtime') / n for n in ('validator', 'ghost.so', 'pool.so')),
          'Expected isolated synthetic settlement paths')
    vm.load(binary, 256_000_000, VALIDATOR)
    check(bytes(vm.GHOST) == bytes([84]) * 32 and images == [
        (vm.GHOST, vm.load(ghost, vm.GHOST_SIZE, vm.GHOST_SHA)),
        (vm.POOL, vm.load(pool, *vm.POOL_PROFILES[PROFILE]))], 'Wrong local program images')
""" + validator[stop:]
    return {'rehearse.py': vm, 'launch.py': launch, 'validator.py': validator}


def stage(runtime: Path, pins: dict, *, profile=ARCHIVED):
    """Run after installing the test SBF and generating the Rust creation fixture."""
    require(runtime.is_absolute() and runtime == runtime.resolve(strict=True)
            and not runtime.is_relative_to(ROOT), 'Use a fresh private directory outside the checkout')
    require(pins['program'] == PROGRAM and pins['creation_sha'] == CREATION, 'Wrong synthetic fixture')
    checked(runtime / 'deployments/mainnet/constants.json', CONSTANTS)
    checked(runtime / 'tools/svm/fixtures/creation.json', CREATION)
    size, digest = test_image(runtime)
    output = modules(runtime, profile=profile)
    for name, code in output.items():
        compile(code, name, 'exec')
    for name, code in output.items():
        (runtime / 'tools/svm' / name).write_text(code, encoding='utf-8')
    return {'ghost_size': size, 'ghost_sha': digest}
