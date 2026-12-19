"""Worker transport for the isolated ECHO validator and its public CI control."""
from contextlib import contextmanager
import fcntl
import http.client
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import select
import stat
import subprocess
import tempfile
import time

from solders.pubkey import Pubkey

import rehearse as vm
from lost_confirmation import Cut, Finish, proxy, Restart, Withhold
from launch import instruction
from rehearse import check


# Loopback-only credentials never enter a command line or test report.
_BEARERS = {}


def delivery_store(root, genesis):
    directory = root / 'delivery'
    if not directory.exists():
        check(not (root / 'store').exists(), 'Lost delivery state')
        directory.mkdir(mode=0o700)
        with os.fdopen(os.open(directory / 'genesis', os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600), 'w') as stream:
            stream.write(genesis)
            stream.flush()
            os.fsync(stream.fileno())
        for d in (directory, root):
            fd = os.open(d, os.O_DIRECTORY | os.O_RDONLY)
            try:
                os.fsync(fd)
            finally:
                os.close(fd)
    check((directory / 'genesis').read_text() == genesis, 'Ledger identity mismatch')
    return directory


def verify_pending(directory, genesis, name, raw, height=None):
    """Match the Rust sender's own record before the RPC receives the packet."""
    import validator as v
    path = directory / 'pending.json'
    pending = json.loads(vm.load(path, 2048, None))
    check(path.stat().st_mode & 0o777 == 0o600 and pending['schema'] == 1
          and pending['signature'] == name and pending['genesis'] == genesis
          and pending['program'] == str(vm.GHOST)
          and pending['wire_sha256'] == sha256(raw).hexdigest()
          and pending['blockhash'] == str(v.Hash.from_bytes(raw[8:40]))
          and pending['last_valid_block_height'] > 0
          and (height is None or pending['last_valid_block_height'] == height),
          'Submitted bytes do not match durable sender intent')
    return pending


def archive_reconciled(directory, expected, wire_digest):
    """Disposable sell test only, called after the independent finalized-ledger checks."""
    check(re.fullmatch('[0-9a-f]{64}', wire_digest) and 0 < len(expected) <= 2048,
          'Invalid sale archive inputs')
    fd = os.open(directory, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
    try:
        fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        pending = 'pending.json'
        src = os.open(pending, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK, dir_fd=fd)
        try:
            meta = os.fstat(src)
            check(stat.S_ISREG(meta.st_mode) and meta.st_nlink == 1
                  and stat.S_IMODE(meta.st_mode) == 0o600 and meta.st_uid == os.geteuid()
                  and meta.st_size == len(expected) and os.read(src, 2049) == expected
                  and json.loads(expected)['wire_sha256'] == wire_digest,
                  'Pending sell record changed')
            archive = 'finalized-' + wire_digest + '.json'
            os.link(pending, archive, src_dir_fd=fd, dst_dir_fd=fd, follow_symlinks=False)
            check(os.path.samestat(meta, os.stat(archive, dir_fd=fd, follow_symlinks=False)),
                  'Unexpected sell archive')
            # Any failure aborts the rehearsal before a new worker starts.
            os.fsync(fd)
            os.unlink(pending, dir_fd=fd)
            os.fsync(fd)
        finally:
            os.close(src)
    finally:
        os.close(fd)


@contextmanager
def worker(root, doc, first, genesis, *, settle=False, cut=None):
    # No automatic work loop or remote endpoints. Public CI always uses the
    # deliberately missing circuit tool and can never select the V70 keys.
    from validator import PORT, check_isolation
    check_isolation()
    platform, tool, projects = doc['platform'], root / 'no-xark', root
    if settle:
        projects = Path('/release/projects')
        platform = Path('/release/platform').read_text('ascii').strip()
        tool = Path('/runtime/worker_xark.py')
        check(re.fullmatch('[a-fA-F0-9]{198}', platform) and os.access(tool, os.X_OK)
              and root.parent == Path('/tmp'), 'Expected staged worker projects')
    rpc = PORT if cut is None else cut.port
    args = ['/runtime/ghost-service', root / 'identity', platform, tool,
            projects / 'market', root / 'store', '30000', f'http://127.0.0.1:{rpc}',
            str(first), '10', '127.0.0.1:0', '0', '1', '0', '-', projects / 'refund', 'names']
    token = os.urandom(32).hex()
    auth = root / ('control-' + os.urandom(8).hex())
    with os.fdopen(os.open(auth, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600), 'w') as stream:
        stream.write(token)
    (root / 'state').mkdir(mode=0o700, exist_ok=True)
    env = dict(GHOST_DOOR_TOKEN_FILE=str(auth), GHOST_TEST_GENESIS=genesis,
               GHOST_DELIVERY_DIR=str(delivery_store(root, genesis)), GHOST_PROOF_SCRATCH=str(root / 'state'),
               HOME=str(root), NO_PROXY='127.0.0.1,localhost', RUST_MIN_STACK='16777216',
               ZOLANA_PROVER_URL='http://127.0.0.1:3001')
    with subprocess.Popen(args, cwd=root, env=env, stdin=subprocess.DEVNULL,
                          stdout=subprocess.PIPE, stderr=subprocess.DEVNULL) as proc:
        try:
            if cut is not None:
                cut.attach(proc)
            readable, _, _ = select.select([proc.stdout], [], [], 40)
            check(readable, 'Worker startup timed out')
            line = os.read(proc.stdout.fileno(), 1024).decode('ascii')
            ready = re.fullmatch(r'READY door=127\.0\.0\.1:(\d{1,5}) wallet=([0-9a-f]{64}) address=([0-9a-f]{198})\n', line)
            check(ready and proc.poll() is None, 'Worker did not start')
            check(ready[2] == doc['worker_wallet'] and ready[3] == doc['worker_address'],
                  'Unexpected worker identity')
            port = int(ready[1])
            auth.unlink()
            plain = http.client.HTTPConnection('127.0.0.1', port, timeout=5)
            try:
                plain.request('GET', '/status')
                check(plain.getresponse().status == 401, 'Worker accepted a missing credential')
            finally:
                plain.close()
            _BEARERS[port] = token
            try:
                yield port
            finally:
                _BEARERS.pop(port, None)
            if cut is None:
                check(proc.poll() is None, 'Worker stopped unexpectedly')
            else:
                cut.verify()
        finally:
            if proc.poll() is None:
                proc.terminate()
                try:
                    proc.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    proc.kill()
                    proc.wait()


def ask(port, path, body=None):
    check(path in ('/status', '/register', '/opening', '/claim', '/work'), 'Unexpected worker request')
    connection = http.client.HTTPConnection('127.0.0.1', port, timeout=230)
    headers = {'Authorization': 'Bearer ' + _BEARERS[port]}
    try:
        if body is None:
            connection.request('GET', path, headers=headers)
        else:
            connection.request('POST', path, json.dumps(body), {**headers, 'Content-Type': 'application/json'})
        response = connection.getresponse()
        data = response.read(16385)
        check(response.status == 200 and len(data) <= 16384, 'Unexpected worker HTTP response')
        answer = json.loads(data)
        check(isinstance(answer, dict), 'Unexpected worker JSON')
        return answer
    except (OSError, ValueError, http.client.HTTPException):
        raise vm.CheckFailed('Worker request failed at ' + path) from None
    finally:
        connection.close()


def status(port, orders, addresses):
    answer = ask(port, '/status')
    expected = dict(markets=1, open=0, orders=orders, leaves=orders + 2, addresses=addresses,
                    asked=0, unread=0, set_aside=0, pool_proofs=0, wallet=0)
    check(answer.get('said') == 'STATUS', 'Expected worker status')
    for field, value in expected.items():
        check(answer.get(field) == str(value), 'Unexpected worker status field ' + field)
    check(int(answer['read']) > 0, 'Worker did not read any instructions')
    return answer


def signed_deposit(run, ix, block):
    import validator as v
    config = v.TransactionConfig(compute_unit_limit=200_000, priority_fee=200,
                                 loaded_accounts_data_size_limit=64 * 1024 * 1024)
    msg = v.MessageV1.try_compile(vm.USER, [ix], block, config)
    tx = v.VersionedTransaction(msg, [run.payer])
    return str(tx.signatures[0]), bytes(tx)


def exercise_sender(node, name, raw, boundary, height):
    with tempfile.TemporaryDirectory(dir='/tmp', prefix='delivery-') as name_dir:
        directory = delivery_store(Path(name_dir), node.genesis)

        before = []

        def validate(received, signature):
            check((received, signature) == (raw, name), 'Unexpected public deposit')
            item = verify_pending(directory, node.genesis, name, raw, height)
            check(item['kind'] == 2 and not before, 'Expected one deposit')
            before.append((directory / 'pending.json').read_bytes())

        with proxy(boundary(node, validate)) as cut:
            env = dict(HOME='/tmp', GHOST_TEST_RPC_PORT=str(cut.port),
                       GHOST_TEST_GENESIS=node.genesis, GHOST_DELIVERY_DIR=str(directory),
                       GHOST_TEST_HEIGHT=str(height))
            if boundary is Finish:
                env['GHOST_TEST_FINALIZE'] = '1'
            with subprocess.Popen(['/runtime/worker_fixture', '--ignored', '--exact',
                                   'lost_confirmation_sender'], stdin=subprocess.PIPE, env=env,
                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) as proc:
                try:
                    cut.attach(proc)
                    proc.communicate(raw, timeout=165 if boundary is Finish else 30)
                    cut.verify()
                finally:
                    if proc.poll() is None:
                        proc.kill()
                        proc.wait()
        if boundary is Finish:
            archive = directory / ('finalized-' + sha256(raw).hexdigest() + '.json')
            check(not os.path.lexists(directory / 'pending.json') and [vm.load(archive, 2048, None)] == before,
                  'Finalized intent was lost or changed')
            print('Rust sender archived the exact original intent after finalized byte comparison.', flush=True)
        else:
            verify_pending(directory, node.genesis, name, raw, height)
            print('Rust submission intent matched before handoff and survived SIGKILL.', flush=True)
        return cut


def guarded_deposit(run, ix, n):
    """Public test of the actual Rust RPC sender, with a synthetic depositor."""
    import validator as v
    node = run.vm
    head = node.rpc('getLatestBlockhash', [v.CONFIRMED])['value']
    name, raw = signed_deposit(run, ix, v.Hash.from_string(head['blockhash']))
    check(node.verified and node.get_clock().slot < 9001 and n in (1, 2), 'Wrong ledger or expired deposit')
    cut = exercise_sender(node, name, raw, Cut if n == 1 else Finish, head['lastValidBlockHeight'])
    landed = v.wait_for(lambda: node.rpc('getTransaction', [name, {**v.CONFIRMED,
                        'encoding': 'base64', 'maxSupportedTransactionVersion': 1}]), 'interrupted deposit')
    cut.reconcile(name, raw)
    row = v.receipt(landed, f'Worker buy {n}', raw, name, None, (vm.POOL_CALL,))
    node.receipts.append(row)
    node.errors[name] = None
    if n == 1:
        print('Interrupted Rust sender at first poll. Original deposit recovered.', flush=True)
    else:
        check(cut.receipt['slot'] == row.slot, 'Uninterrupted receipt slot mismatch')
    return row


def check_absent(node, name, block, last_height):
    """A missing receipt alone cannot establish that the transaction expired."""
    final = {'commitment': 'finalized'}
    height = node.rpc('getBlockHeight', [final])
    check(type(height) is int and height > last_height, 'Blockhash still in its validity window')
    check(node.rpc('isBlockhashValid', [block, final])['value'] is False,
          'Withheld blockhash remains valid')
    status = node.rpc('getSignatureStatuses', [[name], {'searchTransactionHistory': True}])
    check(status['value'] == [None] and node.rpc('getTransaction', [name, {**final,
          'encoding': 'base64', 'maxSupportedTransactionVersion': 1}]) is None,
          'Withheld deposit found in ledger')


def withheld_deposit(run, doc, market):
    """Public control only. Use a third unique order and never replace it."""
    import validator as v
    v.check_isolation()
    node = run.vm
    check(node.verified, 'Local validator required')
    ix = checked_deposit(doc['withheld'], 200_000_000)
    check(all(ix.data[78:110] != instruction(doc[k]).data[78:110] for k in ('buy1', 'buy2')),
          'Repeated public deposit commitment')
    head = node.rpc('getLatestBlockhash', [v.CONFIRMED])['value']
    block, last = head['blockhash'], head['lastValidBlockHeight']
    check(type(last) is int and last > node.rpc('getBlockHeight', [v.CONFIRMED]),
          'No live blockhash for withheld deposit')
    name, raw = signed_deposit(run, ix, v.Hash.from_string(block))
    check(all(row.signature != name for row in node.receipts), 'Previously used signature')

    def snapshot():
        return [node.get_account(k) for k in (vm.USER, vm.CUSTODY, vm.TREE, market)]

    before = snapshot()
    simulation = node.rpc('simulateTransaction', [v.b64(raw), {**v.CONFIRMED,
                          'encoding': 'base64', 'sigVerify': True}])['value']
    check(simulation['err'] is None and 0 < simulation['unitsConsumed'] <= 200_000,
          'Expected a valid synthetic deposit')
    exercise_sender(node, name, raw, Withhold, last)
    print('Withheld third deposit before forwarding. Waiting for finalized blockhash expiry.', flush=True)
    end = time.monotonic() + 180
    while node.rpc('getBlockHeight', [{'commitment': 'finalized'}]) <= last:
        check(time.monotonic() < end, 'Timed out waiting for finalized block height')
        time.sleep(1)
    check_absent(node, name, block, last)
    check(snapshot() == before, 'Withheld deposit changed payer, custody, tree or market')
    print('Withheld blockhash expired. No receipt or balance change.', flush=True)
    return dict(withheld_deposit_expired=True, withheld_deposit_absent=True,
                withheld_accounts_unchanged=True)


def checked_deposit(item, amount):
    ix = instruction(item)
    expected = [vm.rw(vm.TREE), vm.sign(vm.USER), vm.ro(vm.RING), vm.ro(vm.POOL), vm.ro(vm.SYSTEM), vm.rw(vm.CUSTODY)]
    check(ix.program_id == vm.GHOST and ix.accounts == expected and len(ix.data) == 317
          and ix.data[:6] == bytes([2, 18, 1, 0, 1, 0]) and ix.data[70:78] == vm.le(amount)
          and ix.data[78:110] != bytes(32) and ix.data[159:161] == vm.le(156, 2),
          'Unexpected worker order instruction')
    return ix


def place(run, doc, n):
    amount = (400_000_000, 100_000_000)[n-1]
    ix = checked_deposit(doc['buy' + str(n)], amount)
    balance = run.vm.get_balance
    before, held = balance(vm.USER), balance(vm.CUSTODY)
    row = guarded_deposit(run, ix, n)
    check(balance(vm.USER) + amount + row.fee() == before and balance(vm.CUSTODY) == held + amount,
          'Worker buy deposit accounting mismatch')
    vm.Trial.verify_tree(run, n+1, n+2, bytes.fromhex(doc['root' + str(n)]))


def exercise(run, doc):
    from validator import check_isolation
    check_isolation()
    check(run.vm.verified and run.vm.receipts and not Path('/mnt/c').exists(), 'Expected isolated worker ledger')
    try:
        with tempfile.TemporaryDirectory(dir='/tmp', prefix='worker-') as name:
            root = Path(name)
            with os.fdopen(os.open(root / 'identity', os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), 'w') as stream:
                stream.write(bytes([83] * 32).hex())
            for folder in ('market', 'refund'):
                (root / folder).mkdir(mode=0o700)
            record = root / 'store/record.bin'
            mint = Pubkey.create_with_seed(vm.USER, '44' * 16, vm.TOKEN)
            market, _ = Pubkey.find_program_address([b'ghost-v49-market', bytes(mint)], vm.GHOST)
            vault = vm.pool_pda(b'spl_asset_vault', bytes(mint))
            protected = {k: run.vm.get_account(k) for k in (market, mint, vault, vm.RING)}
            first = run.vm.receipts[0].slot
            prior, good = None, None
            for n in range(3):
                if n == 2:
                    absent = withheld_deposit(run, doc, market)
                with proxy(Restart(run.vm)) as watch, worker(root, doc, first, run.vm.genesis, cut=watch) as port:
                    if n == 0:
                        status(port, 0, 1)
                        for _ in range(2):
                            answer = ask(port, '/register', {'address': doc['worker_address']})
                            check(answer == {'said': 'REGISTERED', 'orders_read': '0'}, 'Worker registration failed')
                        status(port, 0, 2)
                    else:
                        # Check exact recovery before the first request can advance the record.
                        check(record.read_bytes() == good, 'Worker failed to recover the complete record prefix')
                        check(status(port, n, 3) == prior, 'Worker restart changed pending order state')
                    answer = ask(port, '/opening', {'market': bytes(mint).hex()})
                    check(answer.get('said') == 'NOT-READY' and 'instructions' not in answer
                          and answer.get('why', '').startswith('the_circuit_tool_did_not_start'),
                          'Worker did not reach the deliberately unavailable proving step')
                    check(not any((root / 'state').rglob('*.json')), 'Opening witness left behind')
                    if n < 2:
                        place(run, doc, n+1)
                        prior = status(port, n+1, 3)
                        check(status(port, n+1, 3) == prior, 'Worker counted an order twice')
                    check(all(run.vm.get_account(k) == v for k, v in protected.items()),
                          'Worker changed ECHO, token custody or ring state')
                good = record.read_bytes()
                check(len(good) > 45, 'Empty worker record')
                if n == 0:
                    with record.open('ab') as stream:
                        stream.write(bytes([9, 0, 0]))
                print(f'Worker pass {n+1} completed with {min(2, n+1)} pending orders.', flush=True)
            return absent
    except (OSError, ValueError, TypeError, KeyError, subprocess.SubprocessError):
        raise vm.CheckFailed('Isolated worker exercise failed') from None
