#!/usr/bin/env python3
"""Replay the reference order instructions on two throwaway Agave ledgers.

No caller-provided RPC, wallet, genesis or instructions. The process must have
only a loopback interface. The live program files are data inputs, checked
before launch and again through the validator's ProgramData accounts.
"""
import argparse
import base64
import http.client
import json
import os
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
from solders.message import MessageV1
from solders.pubkey import Pubkey
from solders.transaction import Transaction, VersionedTransaction

import rehearse as vm
from rehearse import check

HERE = Path(__file__).resolve().parent
VALIDATOR = '2fd7df7d451004a21cfc617aa29715f3f3e38362717dbc11570640f86caabba5'
PROFILE = 'mainnet-482586541'
LOADER = Pubkey.from_string('BPFLoaderUpgradeab1e11111111111111111111111')
CONFIRMED = {'commitment': 'confirmed'}
PORT = 19789


def b64(data):
    return base64.b64encode(data).decode('ascii')


def check_isolation():
    check(os.geteuid() != 0, 'Use an unprivileged user')
    check([n for _, n in socket.if_nameindex()] == ['lo'], 'Require an isolated loopback network')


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
    return Receipt(tx['slot'], name, label, sha256(raw).hexdigest(), code, meta['fee'], meta['computeUnitsConsumed'])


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
        tx = wait_for(lambda: self.rpc('getTransaction', [name, {**CONFIRMED, 'encoding': 'base64',
                                                                'maxSupportedTransactionVersion': 1}]), label)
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
        if v1:
            msg = MessageV1.try_compile(signer.pubkey(), instructions, block)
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
        if cursor == 2:
            gov = self.gov.pubkey()
            freeze = vm.Instruction(vm.POOL, bytes([11, 0, 0]), vm.activation(gov).accounts)
            self.send('Local governance deactivation', freeze, signer=self.gov)
            self.ring_is(False)
            self.unchanged_on_failure('Withdraw while frozen', vm.BUDGET, self.orders[2], reject=7059)
            self.activate()
            super().verify_tree(cursor, count, root)


def scenario(binary, ghost, pool, images, fixture, atomic):
    orders, roots = fixture
    with tempfile.TemporaryDirectory(prefix='ghost-agave-') as name:
        work = Path(name)
        genesis(work / 'accounts')
        ledger = work / 'ledger'
        env = dict(HOME=name, TMPDIR=name, PATH='/usr/bin:/bin', LANG='C.UTF-8', NO_PROXY='127.0.0.1,localhost')
        command = [binary, '--ledger', ledger, '--quiet', '--bind-address', '127.0.0.1', '--rpc-port', str(PORT),
                   '--gossip-port', '20344', '--dynamic-port-range', '20400-20600', '--faucet-port', '19954',
                   '--faucet-per-request-sol-cap', '0', '--faucet-per-time-sol-cap', '0',
                   '--mint', str(vm.USER), '--warp-slot', '64', '--ticks-per-slot', '64',
                   '--bpf-program', str(vm.GHOST), ghost, '--bpf-program', str(vm.POOL), pool,
                   '--account-dir', work / 'accounts']
        with (work / 'console').open('wb') as log:
            proc = subprocess.Popen(command, cwd=work, env=env, stdout=log, stderr=subprocess.STDOUT)
        try:
            node = LocalLedger(proc, ledger, images)
            run = Run(node, orders)
            run.initialize()
            if atomic:
                run.atomic(orders, roots)
            else:
                created = run.market()
                run.sequence(orders, roots)
                run.stages()
                check(node.get_account(vm.MARKET) == created, 'Unopened market changed')
            return node.finalize()
        except Exception:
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
    for key in ('validator', 'ghost', 'pool', 'report'):
        parser.add_argument('--' + key, type=Path, required=True)
    args = parser.parse_args()
    check_isolation()
    os.umask(0o077)
    binary, ghost, pool = (p.resolve(strict=True) for p in (args.validator, args.ghost, args.pool))
    vm.load(binary, 256_000_000, VALIDATOR)
    images = [(vm.GHOST, vm.load(ghost, 94840, vm.GHOST_SHA)), (vm.POOL, vm.load(pool, *vm.POOL_PROFILES[PROFILE]))]
    fixtures = HERE / 'fixtures'
    fixture = vm.inputs(fixtures / 'orders.json', fixtures / 'roots.json', False)
    runs = [scenario(binary, ghost, pool, images, fixture, atomic) for atomic in (False, True)]
    check(runs[0]['genesis'] != runs[1]['genesis'], 'Expected independent ledgers')
    rows = [r for run in runs for r in run['transactions']]
    accepted = sum(r['code'] is None for r in rows)
    check((accepted, len(rows) - accepted) == (29, 15), 'Incomplete scenario')
    report = dict(validator='4.3.2', validatorSha256=VALIDATOR, ghostSha256=vm.GHOST_SHA,
                  poolSha256=vm.POOL_PROFILES[PROFILE][1], fixtureSha256=vm.FIXTURE_SHA,
                  synthetic=True, opened=False, settled=False, releaseAuthorized=False, runs=runs)
    with args.report.open('x') as out:
        json.dump(report, out, indent=2)
        out.write('\n')
    print('PASS 44 finalized transactions, 29 accepted, 15 expected rejections. No opening or settlement.')


if __name__ == '__main__':
    main()
