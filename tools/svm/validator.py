#!/usr/bin/env python3
"""Replay reference orders on fresh Agave ledgers. SPP v1.1 adds a rotation control.

No caller-provided RPC, wallet, genesis or instructions. The process must have
only a loopback interface. The live program files are data inputs, checked
before launch and again through the validator's ProgramData accounts.
"""
import argparse
import base64
import http.client
import json
import os
import re
import resource
import socket
import subprocess
import tempfile
import time
from dataclasses import dataclass
from hashlib import sha256
from pathlib import Path
from types import SimpleNamespace

from solders.account import Account
from solders.hash import Hash
from solders.message import MessageV1, TransactionConfig
from solders.pubkey import Pubkey
from solders.transaction import Transaction, VersionedTransaction

import rehearse as vm
from launch import launch, CREATE_SHA
from rehearse import check

HERE = Path(__file__).resolve().parent
VALIDATOR = '2fd7df7d451004a21cfc617aa29715f3f3e38362717dbc11570640f86caabba5'
# Seeded ECHO and the original V70 harness always use the pre-rotation pool.
PROFILE = 'mainnet-482586541'
# The original VM spends expire after ten minutes on a real validator.
# This separate client run used a synthetic clock when constructing the proofs.
ORDER_SHA = 'bdab6aa5bb6c403068b4557a9cd0c2223c498d3720089fe35ca72dc7de6ce412'
PROOF_SHA = 'a8d5e71b863934fb6a09f05fe93d0ccfa372237db3f4758d29608193bb4856fe'
DEADLINE = 1_900_000_000
LOADER = Pubkey.from_string('BPFLoaderUpgradeab1e11111111111111111111111')
CONFIRMED = {'commitment': 'confirmed'}
PORT = 19789


def b64(data):
    return base64.b64encode(data).decode('ascii')


def check_isolation():
    check(os.geteuid() != 0, 'Use an unprivileged user')
    check([n for _, n in socket.if_nameindex()] == ['lo'], 'Require an isolated loopback network')


def load_fixture(profile=PROFILE):
    check(profile in (PROFILE, vm.ROTATED), 'Unknown Agave pool profile')
    rotated = profile == vm.ROTATED
    p = HERE / 'fixtures' / ('v11' if rotated else 'agave')
    vm.load(p / 'proofs.bin', 16_384, vm.ROTATED_PROOF_SHA if rotated else PROOF_SHA)
    orders, roots = p / 'orders.json', p / 'roots.json'
    fixture = vm.inputs(orders, roots, False, vm.ROTATED_FIXTURE_SHA if rotated else ORDER_SHA)
    check(all(int.from_bytes(fixture[0][i].data[2:10], 'little') == DEADLINE for i in [1, 2, 4]),
          'Unexpected signed pool deadline')
    now = time.time()
    check(1_797_602_525 < now < DEADLINE - 600, 'Regenerate the time-bound fixture with a test prover')
    return fixture


def genesis(directory):
    directory.mkdir()
    gov = bytes(vm.synthetic(45).pubkey())
    config = bytes([3]) + gov * 2 + bytes([203]) * 32 + gov + bytes([204]) * 32 + bytes(5)
    for address, owner, data, amount in (
        (vm.CONFIG, vm.POOL, config, 2_046_240),
        (vm.AUTH, vm.SYSTEM, b'', 890_880),
        (vm.CUSTODY, vm.SYSTEM, b'', 890_880),
        (vm.synthetic(45).pubkey(), vm.SYSTEM, b'', 10**13),
    ):
        row = dict(pubkey=str(address), account=dict(lamports=amount, owner=str(owner), executable=False,
                                                    data=[b64(data), 'base64'], rentEpoch=2**64 - 1, space=len(data)))
        (directory / f'{address}.json').write_text(json.dumps(row))


def wait_for(fn, label, timeout=50):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        result = fn()
        if result:
            return result
        time.sleep(0.10)
    raise vm.CheckFailed('Timed out waiting for ' + label)


@dataclass
class Receipt:
    slot: int
    signature: str
    label: str
    digest: str
    code: int | None
    lamports: int
    units: int

    def fee(self):
        return self.lamports


def receipt(tx, label, raw, name, expected, evidence):
    wire, enc = tx['transaction']
    meta = tx['meta']
    check(enc == 'base64' and base64.b64decode(wire, validate=True) == raw, label + ' wire mismatch')
    check(meta['err'] == expected, f"{label} unexpected result {meta['err']}")
    for phrase in evidence:
        check(any(phrase in line for line in meta['logMessages']), label + ' missing runtime evidence')
    code = expected['InstructionError'][1]['Custom'] if expected else None
    return Receipt(tx['slot'], name, label, sha256(raw).hexdigest(), code, meta['fee'], meta.get('computeUnitsConsumed', 0))


class LocalLedger:
    def __init__(self, process, ledger, programs):
        self.process, self.verified = process, False
        self.receipts = []
        self.last = None
        wait_for(self.ready, 'validator startup', 90)
        check(self.rpc('getVersion')['solana-core'] == '4.3.2', 'Unexpected validator release')
        self.genesis = self.rpc('getGenesisHash')
        check(self.genesis == str(Hash.from_bytes(sha256((ledger / 'genesis.bin').read_bytes()).digest())),
              'Node does not serve the new local genesis')
        for address, image in programs:
            self.program(address, image)
        check(self.get_account(vm.RING) is None and self.get_account(vm.TREE) is None, 'Ledger already used')
        check(self.get_account(vm.CONFIG).data[1:33] == bytes(vm.synthetic(45).pubkey()), 'Foreign governance')
        self.verified = True
        print('Local genesis', self.genesis, 'both loaded program images match', flush=True)

    def rpc(self, method, params=None):
        check(self.process.poll() is None, 'Local validator exited')
        if method == 'sendTransaction':
            check(self.verified, 'Local identity not verified')
        conn = http.client.HTTPConnection('127.0.0.1', PORT, timeout=10)
        try:
            req = {'jsonrpc': '2.0', 'id': 1, 'method': method, 'params': params or []}
            conn.request('POST', '/', json.dumps(req), {'Content-Type': 'application/json'})
            response = conn.getresponse()
            check(response.status == 200, 'Local RPC HTTP error')
            obj = json.load(response)
            check(obj.get('id') == 1 and 'result' in obj, f"RPC {method}: {str(obj.get('error'))[:250]}")
            return obj['result']
        finally:
            conn.close()

    def ready(self):
        if self.process.poll() is not None:
            raise vm.CheckFailed('Validator stopped during startup')
        try:
            return self.rpc('getHealth') == 'ok' and self.get_clock().slot >= 64
        except (OSError, vm.CheckFailed, http.client.HTTPException):
            return False

    def get_account(self, key):
        a = self.rpc('getAccountInfo', [str(key), {**CONFIRMED, 'encoding': 'base64'}])['value']
        if a is None:
            return None
        return Account(a['lamports'], base64.b64decode(a['data'][0], validate=True),
                       Pubkey.from_string(a['owner']), a['executable'], a['rentEpoch'])

    def program(self, key, expected):
        entry = self.get_account(key)
        address = Pubkey.find_program_address([bytes(key)], LOADER)[0]
        check(entry.owner == LOADER and entry.executable and entry.data == vm.le(2, 4) + bytes(address),
              'Local loader link mismatch')
        data = self.get_account(address)
        check(data.owner == LOADER and not data.executable and data.data[:12] == vm.le(3, 4) + bytes(8)
              and data.data[12:45] == bytes([1]) + bytes(32) and data.data[45:] == expected, 'Local program data mismatch')

    def get_balance(self, key):
        return self.rpc('getBalance', [str(key), CONFIRMED])['value']

    def minimum_balance_for_rent_exemption(self, size):
        return self.rpc('getMinimumBalanceForRentExemption', [size])

    def get_clock(self):
        return SimpleNamespace(slot=self.rpc('getSlot', [CONFIRMED]))

    def warp_to_slot(self, slot):
        # Wait on the real validator clock, including stage expiry.
        wait_for(lambda: self.get_clock().slot >= slot, 'slot advance')

    def fresh_hash(self):
        block = self.rpc('getLatestBlockhash', [CONFIRMED])['value']['blockhash']
        if self.last != block:
            self.last = block
            return Hash.from_string(block)

    def submit(self, signed, label, expected, evidence):
        raw, name = bytes(signed), str(signed.signatures[0])
        check(self.verified and self.get_clock().slot < 9001, 'Unexpected ledger or expired test orders')
        # Send intentional failures too. A simulation failure alone cannot prove rollback on ledger.
        result = self.rpc('sendTransaction', [b64(raw), {'encoding': 'base64', 'skipPreflight': True, 'maxRetries': 3}])
        check(result == name, 'Unexpected RPC signature')
        def landed():
            tx = self.rpc('getTransaction', [name, {**CONFIRMED, 'encoding': 'base64',
                                                    'maxSupportedTransactionVersion': 1}])
            return tx if tx and tx.get('meta') is not None else None
        tx = wait_for(landed, label)
        row = receipt(tx, label, raw, name, expected, evidence)
        self.receipts.append(row)
        print(row.slot, label, 'ok' if row.code is None else f'rejected ({row.code})', len(raw), 'bytes',
              row.units, 'CU', flush=True)
        return row

    def finalize(self):
        names = [r.signature for r in self.receipts]
        check(len(names) == len(set(names)) and names, 'Missing or duplicate signatures')
        wait_for(lambda: self.rpc('getSlot', [{'commitment': 'finalized'}]) >= self.receipts[-1].slot,
                 'finalized root', 90)
        statuses = self.rpc('getSignatureStatuses', [names, {'searchTransactionHistory': True}])['value']
        for row, status in zip(self.receipts, statuses, strict=True):
            check(status and status['confirmationStatus'] == 'finalized' and status['slot'] == row.slot,
                  'Missing finality for ' + row.label)
            tx = self.rpc('getTransaction', [row.signature, {'commitment': 'finalized', 'encoding': 'base64',
                                                           'maxSupportedTransactionVersion': 1}])
            check(tx and tx['slot'] == row.slot and tx['meta']['err'] == status['err'] and
                  tx['meta']['fee'] == row.lamports and tx['meta']['err'] == self.errors[row.signature] and
                  sha256(base64.b64decode(tx['transaction'][0], validate=True)).hexdigest() == row.digest,
                  'Finalized receipt changed for ' + row.label)
        return dict(genesis=self.genesis, finalized=len(names), transactions=[vars(r) for r in self.receipts])


class Run(vm.Trial):
    def __init__(self, ledger, orders):
        self.vm = ledger
        self.vm.errors = {}
        self.payer, self.gov = vm.synthetic(43), vm.synthetic(45)
        self.orders = orders

    def send(self, label, *instructions, signer=None, other=(), reject=None, evidence=(), v1=False):
        signer = signer or self.payer
        block = wait_for(self.vm.fresh_hash, 'fresh recent blockhash')
        # Match the SDK's inline V1 budget and the account-data ceiling in V68A.
        # The isolated VM uses a legacy budget instruction on individual spends.
        units = 1_400_000
        if instructions[0] == vm.BUDGET:
            v1 = True
            instructions = instructions[1:]
            body = instructions[0].data
            if body[0] == 2:
                units = 200_000
            else:
                # The interface-transfer count follows the tag, expiry, viewing key and salt.
                check(body[:2] == bytes([3, 19]) and body[59] in (0, 1), 'Unknown spend format')
                units = 320_000 if body[59] else 280_000
        if v1:
            if len(instructions) == 2 and instructions[0].data[0] == 4:
                units = 260_000
            if len(instructions) == 1 and instructions[0].program_id == vm.GHOST:
                units = {b'\x18': 500_000, b'\x19': 350_000}.get(instructions[0].data[:1], units)
            config = TransactionConfig(compute_unit_limit=units, loaded_accounts_data_size_limit=64 * 1024 * 1024,
                                       priority_fee=units // 1000)
            msg = MessageV1.try_compile(signer.pubkey(), instructions, block, config)
            tx = VersionedTransaction(msg, [signer, *other])
        else:
            tx = Transaction.new_signed_with_payer(instructions, signer.pubkey(), [signer, *other], block)
        check(len(bytes(tx)) <= (4096 if v1 else 1232), label + ' transaction too large')
        expected = None if reject is None else {'InstructionError': [len(instructions) - 1, {'Custom': reject}]}
        row = self.vm.submit(tx, label, expected, evidence)
        self.vm.errors[row.signature] = expected
        return row

    def verify_tree(self, cursor, count, root):
        super().verify_tree(cursor, count, root)
        if cursor == 1 and count == 1:
            # Exercise the historical SDK deadline separately from the fresh proof mutations.
            saved = HERE / 'fixtures'
            old, _ = vm.inputs(saved / 'orders.json', saved / 'roots.json', False)
            self.unchanged_on_failure('Expired pool transaction', vm.BUDGET, old[1], reject=7005)
        if cursor == 2:
            gov = self.gov.pubkey()
            freeze = vm.Instruction(vm.POOL, bytes([11, 0, 0]), vm.activation(gov).accounts)
            self.send('Local governance deactivation', freeze, signer=self.gov)
            self.ring_is(False)
            self.unchanged_on_failure('Withdraw while frozen', vm.BUDGET, self.orders[2], reject=7059)
            self.activate()
            super().verify_tree(cursor, count, root)


def startup_diagnostics(work, status, *, launch_errno=None):
    """Only numeric metadata and known markers. Never export log lines or paths."""
    ledger = work / 'ledger'
    # Agave's validator.log is a link to a timestamped file. Read regular files only.
    logs = [work / 'console', ledger / 'validator.log']
    if ledger.is_dir() and not ledger.is_symlink():
        logs.extend(sorted(ledger.glob('validator-*.log'))[-2:])
    tails = []
    for path in logs:
        try:
            if path.parent.is_symlink() or path.is_symlink() or not path.is_file():
                continue
            with path.open('rb') as stream:
                stream.seek(max(0, os.fstat(stream.fileno()).st_size - 65536))
                tails.append(stream.read(65536))
        except OSError:
            continue
    data = b'\n'.join(tails).lower()
    markers = {
        'panic': b'panicked|panic at',
        'io_uring': b'io_uring|iouring',
        'direct_io': b'direct i/o|direct io|o_direct',
        'memory': b'out of memory|cannot allocate memory|memory allocation .*? failed',
        'locked_memory': b'memlock|mlock',
        'disk_full': b'no space left|disk quota exceeded',
        'file_limit': b'too many open files|failed to increase open file',
        'threads': b'failed to spawn|threadpoolbuilderror|resource temporarily unavailable',
        'port_busy': b'address already in use|failed to bind',
        'permission': b'permission denied|operation not permitted|read-only file system',
        'unsupported': b'not supported|function not implemented',
        'invalid_argument': b'invalid argument|invalid input',
        'missing_file': b'no such file or directory|cannot open shared object',
        'stack': b'stack overflow|overflowed its stack',
        'cpu': b'illegal instruction|unsupported cpu',
        'rocksdb': b'rocksdb.*?error|error.*?rocksdb',
    }
    errors = {int(n) for n in re.findall(rb'(?:os error |os *\{ *code: *)([0-9]{1,4})\b', data)}
    if launch_errno is not None:
        errors.add(launch_errno)
    return dict(validator_exit=status if status is not None and status >= 0 else None,
                validator_signal=-status if status is not None and status < 0 else None,
                genesis_written=(ledger / 'genesis.bin').is_file(),
                log_bytes_checked=sum(map(len, tails)), os_errors=sorted(errors),
                log_markers=[label for label, pattern in markers.items() if re.search(pattern, data)],
                open_files=resource.getrlimit(resource.RLIMIT_NOFILE)[0],
                memlock_bytes=resource.getrlimit(resource.RLIMIT_MEMLOCK)[0],
                release='BLOCKED')


def scenario(binary, ghost, pool, images, fixture, mode, *, opening=None, control_only=False,
             work_root=None):
    check(mode in ('orders', 'atomic', 'creation', 'rotation', 'startup', 'worker', 'settle') and (opening is None or mode == 'creation'),
          'Unexpected local scenario')
    if mode == 'settle':
        check_isolation()
    orders, roots = fixture
    with tempfile.TemporaryDirectory(prefix='ghost-agave-', dir=work_root) as name:
        work = Path(name)
        genesis(work / 'accounts')
        ledger = work / 'ledger'
        env = dict(HOME=name, TMPDIR=name, PATH='/usr/bin:/bin', LANG='C.UTF-8', NO_PROXY='127.0.0.1,localhost')
        command = [binary, '--ledger', ledger, '--quiet', '--bind-address', '127.0.0.1', '--rpc-port', str(PORT),
                   '--gossip-port', '20344', '--dynamic-port-range', '20400-20600', '--faucet-port', '19954',
                   '--faucet-per-request-sol-cap', '0', '--faucet-per-time-sol-cap', '0',
                   # The service must prove and deliver within 32 slots. Slow
                   # only this disposable clock, preserving the on-chain limit.
                   '--mint', str(vm.USER), '--warp-slot', '64', '--ticks-per-slot', '256' if mode == 'settle' else '64',
                   '--bpf-program', str(vm.GHOST), ghost, '--bpf-program', str(vm.POOL), pool,
                   '--account-dir', work / 'accounts']
        try:
            with (work / 'console').open('wb') as log:
                proc = subprocess.Popen(command, cwd=work, env=env, stdout=log, stderr=subprocess.STDOUT)
        except OSError as exc:
            print(json.dumps(startup_diagnostics(work, None, launch_errno=exc.errno)), flush=True)
            raise vm.CheckFailed('Cannot start validator') from None
        node = None
        try:
            node = LocalLedger(proc, ledger, images)
            if mode == 'startup':
                slot = node.get_clock().slot
                wait_for(lambda: node.get_clock().slot > slot, 'slot advance', 20)
                return dict(validator_ready=True, fresh_genesis=True, both_images_matched=True,
                            slots_advanced=True, transactions_sent=0, release='BLOCKED')
            run = Run(node, orders)
            run.initialize()
            extra = {}
            if mode == 'settle':
                from settle import exercise
                fixture = json.loads(vm.load(Path('/tmp/worker-fixture.json'), 16384, None))
                extra['settlement'] = exercise(run, fixture)
            elif mode == 'worker':
                from worker_service import exercise
                fixture = json.loads(vm.load(Path('/tmp/worker-fixture.json'), 16384, None))
                launch(run, worker_deposit=fixture['deposit'])
                extra['withheld'] = exercise(run, fixture)
            elif mode == 'creation':
                launch(run)
                if opening is not None:
                    from opening import open_echo
                    open_echo(run, opening, control_only=control_only)
            elif mode == 'atomic':
                run.atomic(orders, roots)
            elif mode == 'rotation':
                run.rotation(orders, roots)
            else:
                created = run.market()
                run.sequence(orders, roots)
                run.stages()
                check(node.get_account(vm.MARKET) == created, 'Unopened market changed')
            result = node.finalize()
            print(mode, result['finalized'], 'finalized', flush=True)
            return dict(mode=mode, **result, **extra)
        except Exception as exc:
            if node is None or mode == 'startup' or proc.poll() is not None:
                print(json.dumps(startup_diagnostics(work, proc.poll())), flush=True)
                if not isinstance(exc, vm.CheckFailed):
                    raise vm.CheckFailed('Validator startup or process check failed') from None
                raise
            if opening is not None or mode in ('worker', 'settle'):
                raise  # Never echo the validator console in the operator rehearsal.
            for path in [work / 'console', ledger / 'validator.log']:
                if path.is_file():
                    print(path.read_text(errors='replace')[-1600:])
            raise
        finally:
            proc.terminate()
            try:
                proc.wait(timeout=10)
            except subprocess.TimeoutExpired:
                proc.kill()
                proc.wait()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--pool-profile', choices=(PROFILE, vm.ROTATED), default=PROFILE)
    for key in ('validator', 'ghost', 'pool', 'report'):
        parser.add_argument('--' + key, type=Path, required=True)
    args = parser.parse_args()
    check_isolation()
    os.umask(0o077)
    binary, ghost, pool = (p.resolve(strict=True) for p in (args.validator, args.ghost, args.pool))
    vm.load(binary, 256_000_000, VALIDATOR)
    profile = args.pool_profile
    images = [(vm.GHOST, vm.load(ghost, 94840, vm.GHOST_SHA)), (vm.POOL, vm.load(pool, *vm.POOL_PROFILES[profile]))]
    fixture = load_fixture(profile)
    runs = [scenario(binary, ghost, pool, images, fixture, mode) for mode in ('orders', 'atomic', 'creation')]
    check(len(set(run['genesis'] for run in runs)) == 3, 'Expected independent ledgers')
    rows = [r for run in runs for r in run['transactions']]
    accepted = sum(r['code'] is None for r in rows)
    check((accepted, len(rows) - accepted) == (39, 19), 'Incomplete scenario')
    rotated = profile == vm.ROTATED
    if rotated:
        control = scenario(binary, ghost, pool, images, load_fixture(PROFILE), 'rotation')
        check(control['finalized'] == 11 and [r['code'] for r in control['transactions']
              if r['code'] is not None] == [7003, 7059, 7008, 7008], 'Incomplete rotation control')
        check(control['genesis'] not in {r['genesis'] for r in runs}, 'Reused rotation ledger')
        runs.append(control)
    report = dict(validator='4.3.2', validatorSha256=VALIDATOR, ghostSha256=vm.GHOST_SHA,
                  poolSha256=vm.POOL_PROFILES[profile][1], fixtureSha256=vm.ROTATED_FIXTURE_SHA if rotated else ORDER_SHA,
                  creationSha256=CREATE_SHA, expiredFixtureSha256=vm.FIXTURE_SHA,
                  synthetic=True, opened=False, settled=False, releaseAuthorized=False, runs=runs)
    if rotated:
        report['rejectedFixtureSha256'] = ORDER_SHA
    with args.report.open('x') as out:
        json.dump(report, out, indent=2)
        out.write('\n')
    print('PASS', '69 finalized transactions, 46 accepted, 23 expected rejections.' if rotated else
          '58 finalized transactions, 39 accepted, 19 expected rejections.', 'No opening or settlement.')


if __name__ == '__main__':
    main()
