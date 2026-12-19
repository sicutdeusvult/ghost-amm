"""One isolated ECHO market driven by the actual service and disposable signers."""
from base64 import b64decode
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile

from solders.instruction import AccountMeta, Instruction
from solders.pubkey import Pubkey
from solders.signature import Signature
from solders.system_program import TransferParams, transfer

from launch import instruction, launch
from opening import MARKERS, _transfer
import rehearse as vm
from rehearse import check, le, ro, rw, sign
import validator as v
from worker_service import archive_reconciled, ask, worker, verify_pending
from lost_confirmation import interrupt, proxy, Restart

BUY = 100_000_000_000
EXPIRED = 100_000_000
FUND = 1_000_000_000
TREE_FEE = 5_000
MINT = Pubkey.create_with_seed(vm.USER, '44' * 16, vm.TOKEN)
MARKET = Pubkey.find_program_address([b'ghost-v49-market', bytes(MINT)], vm.GHOST)[0]
DEST = vm.synthetic(96).pubkey()
SUBJECT = {'market': bytes(MINT).hex()}
STEPS = ('fund', 'open', 'buy', 'fill_buy', 'sell', 'fill_sell', 'creator', 'platform',
         'withdraw_seller', 'withdraw_creator', 'expired', 'refund', 'done')


def economics():
    """Independent integer reference for the 300 bps tier and half-token sale."""
    quote = 88_576_623_265
    used = (quote * 10_000 + 9699) // 9700
    fee = used - quote
    tokens = 14 * vm.SUPPLY * quote // (420_000_000_000 + 13 * quote)
    sale = tokens // 2
    gross = quote * sale // (vm.SUPPLY - tokens + sale)
    sale_fee = (gross * 300 + 9999) // 10_000
    creator = fee * 3 // 10 + sale_fee * 3 // 10
    return ((fee * 3 // 10, fee - fee * 3 // 10),
            (creator, fee + sale_fee - creator),
            ((gross - sale_fee) // 2, creator // 2))


def signed_instruction(raw, name, payer):
    """Check the service's exact V1 envelope, one signer, one instruction."""
    check(190 <= len(raw) <= 4096, 'Wrong worker envelope length')
    message = raw[:-64]
    sig = Signature.from_bytes(raw[-64:])
    check(str(sig) == name and sig.verify(payer, message), 'Invalid worker receipt signature')
    count, readonly = message[41], message[3]
    at = 42 + 32 * count
    check(message[:3] == b'\x81\x01\x00' and message[4:8] == le(15, 4)
          and message[40] == 1 and 2 <= count <= 64 and 0 < readonly < count
          and at + 20 <= len(message), 'Wrong worker message shape')
    program, n = message[at+16:at+18]
    size = int.from_bytes(message[at+18:at+20], 'little')
    start = at+20+n
    check(start + size == len(message) and size > 690 and message[start] in (24, 25),
          'Unexpected worker instruction type or size')
    units = 350_000 if message[start] == 25 else 500_000
    keys = [Pubkey.from_bytes(message[i:i+32]) for i in range(42, at, 32)]
    check(keys[0] == payer and len(set(keys)) == count and
          message[at:at+16] == le(units // 1000) + le(units, 4) + le(64 * 1024 * 1024, 4),
          'Wrong worker payer, accounts or resource budget')
    ids = message[at+20:start]
    check(program < count and keys[program] == vm.GHOST and program >= count - readonly
          and set(ids) | {program} == set(range(count)) and program not in ids,
          'Wrong worker program or instruction length')
    metas = [AccountMeta(keys[i], i == 0, i < count - readonly) for i in ids]
    return Instruction(vm.GHOST, message[-size:], metas)


def sell_proof_name(before, ordered, first):
    # worker_flow.rs scans output zero as the order and output one as change.
    # The first new leaf index equals the number of leaves before that order.
    check(ordered == before + 2, 'Expected one sell order and one change note')
    return f'fill-{before}-v2-s{first}'


def self_test():
    """Exercise the receipt parser with signed in-memory data. No submission."""
    key = vm.synthetic(81)
    payer = key.pubkey()
    config = v.TransactionConfig(compute_unit_limit=500_000, loaded_accounts_data_size_limit=64 * 1024 * 1024,
                                 priority_fee=500)
    def generate(program, tag=24):
        ix = Instruction(program, bytes([tag]) + bytes(999), [rw(MARKET), sign(payer), ro(vm.POOL), rw(MARKET)])
        msg = v.MessageV1.try_compile(payer, [ix], v.Hash.default(), config)
        tx = v.VersionedTransaction(msg, [key])
        return ix, bytes(tx), str(tx.signatures[0])
    ix, raw, name = generate(vm.GHOST)
    parsed = signed_instruction(raw, name, payer)
    check(parsed.accounts == ix.accounts and parsed.data == ix.data, 'Worker V1 parser disagrees with compiler')
    _, wrong_budget, bad_name = generate(vm.GHOST, 25)
    config = v.TransactionConfig(compute_unit_limit=350_000, loaded_accounts_data_size_limit=64 * 1024 * 1024,
                                 priority_fee=350)
    refund, encoded, refund_id = generate(vm.GHOST, 25)
    check(signed_instruction(encoded, refund_id, payer).data == refund.data, 'Refund V1 budget mismatch')
    _, other, second = generate(vm.POOL, 25)
    for args in [(wrong_budget, bad_name, payer), (raw, name, vm.USER), (raw, second, payer), (other, second, payer),
                 (raw[:100] + bytes([raw[100] ^ 1]) + raw[101:], name, payer)]:
        try:
            signed_instruction(*args)
        except vm.CheckFailed:
            continue
        raise vm.CheckFailed('Accepted unexpected worker envelope')
    check(economics() == ((821844958, 1917638236), (1341348333, 3129812778),
                          (27995459653, 670674166)), 'ECHO economics changed')
    check(sell_proof_name(8, 10, 124) == 'fill-8-v2-s124', 'Sell proof referenced change')
    for leaves in (8, 9, 11):
        try:
            sell_proof_name(8, leaves, 124)
        except vm.CheckFailed:
            continue
        raise vm.CheckFailed('Accepted wrong sell output count')


def replay(root, history):
    # A separate Rust process rebuilds the tree, reopens checkpoints and
    # decrypts the owned notes. It gets no service record and no RPC.
    with tempfile.TemporaryDirectory(dir=root) as name:
        source, dest = Path(name) / 'in', Path(name) / 'out'
        source.write_text(json.dumps(dict(mint=str(MINT), history=history)), encoding='ascii')
        env = dict(HOME=name, NO_PROXY='127.0.0.1,localhost', RUST_MIN_STACK='16777216',
                   ZOLANA_PROVER_URL='http://127.0.0.1:3001',
                   GHOST_FLOW_IN=str(source), GHOST_FLOW_OUT=str(dest))
        proc = subprocess.run(['/runtime/worker_fixture', '--exact', 'worker_flow'], env=env, cwd=name,
                              stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                              stderr=subprocess.STDOUT, timeout=120)
        if proc.returncode or b'test result: ok. 1 passed' not in proc.stdout:
            lines = re.findall(rb'worker_(?:fixture|spend|flow)\.rs:([0-9]{1,6}):', proc.stdout)
            raise vm.CheckFailed('Worker replay failed before ' + STEPS[len(history)]
                                 + ' at Rust lines ' + str([int(n) for n in lines[:3]]))
        doc = json.loads(vm.load(dest, 32768, None))
        check(doc['next'] == STEPS[len(history)], 'Worker replay out of sequence')
        return doc


def opening(port):
    print('Preparing V70 opening through the worker.', flush=True)
    result = ask(port, '/opening', SUBJECT)
    check(result.get('said') == 'OPENING' and len(result['instructions']) == 1,
          'Worker did not prepare a V70 opening')
    item = result['instructions'][0]
    accounts = [AccountMeta(Pubkey.from_bytes(bytes.fromhex(m['key'])), m['signer'], m['writable'])
                for m in item['accounts']]
    check(item['program'] == bytes(vm.GHOST).hex(), 'Wrong worker opening program')
    return Instruction(vm.GHOST, bytes.fromhex(item['data']), accounts)


def check_door(ix, payer, inputs, phase):
    data = ix.data
    check(len(data) > 690 and data[0] == 24 and data[33] == phase and data[434:690] != bytes(256),
          'Missing market proof or wrong worker phase')
    tail = data[-(6 + 33 * inputs):]
    check(tail[0] == inputs and tail[-5] == 1, 'Wrong market inputs')
    spends = [vm.pool_pda(b'nullifier', bytes(vm.TREE), tail[i:i+32])
              for i in range(1, 33 * inputs, 33)]
    check(len(set(spends)) == inputs and ix.accounts ==
          [rw(MARKET), sign(payer), rw(vm.TREE), ro(vm.POOL), ro(vm.SYSTEM), ro(vm.RING),
           rw(vm.TREE), *map(rw, spends), ro(MARKET) if payer == vm.USER else rw(MARKET)],
          'Unexpected market door accounts')


def transition(root, name, prior, after, data, version, slot):
    """Match the exact exported proof and statement to the finalized ledger path."""
    check(re.fullmatch('[a-z0-9-]{1,96}', name), 'Wrong proof name')
    wire = vm.load(root / 'state' / (name + '.export') / 'instruction_data.bin', 1312, None)
    fields = [wire[i:i+32] for i in range(256, len(wire), 32)]
    before = prior.data
    phase = int(version >= 2)
    first, last = (int.from_bytes(data[i:i+8], 'little') for i in (34, 42))
    check(len(wire) == 1312 and data[434:690] == wire[:256] and first <= slot <= last == first+32
          and name.endswith('-s' + str(first)) and before[8:264] == b''.join(fields[:8])
          and before[280:408] == b''.join(fields[i] for i in (8, 15, 16, 20))
          and fields[10:15] == [le(n, 32) for n in (int(version >= 3), phase, version-1, first, last)]
          and data[1:33] == fields[9] and data[50:434] == b''.join(fields[21:]),
          'Worker proof is not bound to this ECHO step')
    expected = bytearray(before)
    expected[264:280] = le(version) + le(phase)
    expected[280:664] = b''.join(fields[i] for i in [9, 17, 18, 21, 19, *range(22, 29)])
    expected[664:672] = le(slot)
    if version == 1:
        expected[680:688] = le(slot)
    if version == 2:
        expected[688:696] = le(slot)
    check(after.owner == prior.owner == vm.GHOST and after.lamports == prior.lamports
          and after.data == bytes(expected), 'Unexpected ECHO successor')


def signatures(node, payer):
    records = node.rpc('getSignaturesForAddress', [str(payer), {**v.CONFIRMED, 'limit': 32}])
    names = {r['signature'] for r in records}
    check(len(records) == len(names) < 32 and all(r['err'] is None for r in records),
          'Unexpected worker signature history')
    return names


def delivery(port, node, payer, known, label, version, ledger):
    print('Proving and delivering', label.lower(), flush=True)
    response = ask(port, '/work', {})
    prefix = 'claim-' + bytes(MINT).hex()[:8] + '-' + ledger if ledger else r'fill-[0-9]+'
    refund = ledger == 'refund'
    action = 'refund-22' if refund else prefix + '-v' + str(version-1)
    match = re.fullmatch(r'delivered=(' + action + r'-s[0-9]+)', response.get('turn', ''))
    if response.get('said') != 'WORKED' or not match:
        # Keep worker errors, bodies, paths and local RPC details private.
        reason = response.get('turn', '').split('=', 1)[0]
        if reason not in ('not_prepared', 'not_landed', 'idle', 'refused', 'set_aside',
                          'too_little', 'no_address', 'nothing_owed', 'kept_back'):
            reason = 'unknown'
        raise vm.CheckFailed(label + ' failed (' + reason + ')')
    return collect(node, payer, known, label, version, ledger, match[1])


def collect(node, payer, known, label, version, ledger, proof, cut=None):
    """Read the validator independently of the worker connection."""
    refund = ledger == 'refund'
    found = v.wait_for(lambda: signatures(node, payer) - known, label + ' signature')
    check(len(found) == 1, 'Expected one new worker signature')
    name = found.pop()
    tx = v.wait_for(lambda: node.rpc('getTransaction', [name, {**v.CONFIRMED, 'encoding': 'base64',
                                                              'maxSupportedTransactionVersion': 1}]), label)
    raw = b64decode(tx['transaction'][0], validate=True)
    ix = signed_instruction(raw, name, payer)
    if cut is not None:
        cut.reconcile(name, raw)
    if refund:
        evidence = ('GHOST_V49_REFUND_PROOF_ACCEPTED', vm.POOL_CALL, 'GHOST_V49_REFUND_SETTLED')
    else:
        check_door(ix, payer, 2 if ledger else 3, 1)
        evidence = MARKERS[:-1] + (f'GHOST_V49_STATE_WRITTEN version={version} phase=1',)
        if version == 2:
            evidence += ('GHOST_V49_GRADUATED',)
    row = v.receipt(tx, label, raw, name, None, evidence)
    limit = 350_000 if refund else 500_000
    check(row.fee() == 5000 + limit//1000 and 0 < row.units <= limit, 'Wrong worker fees or resource use')
    node.receipts.append(row)
    node.errors[name] = None
    known.add(name)
    print(row.slot, label, 'ok', len(raw), 'bytes', row.units, 'CU', flush=True)
    return row, ix, proof


def exercise(run, doc):
    v.check_isolation()
    check(run.vm.verified and run.vm.receipts and not Path('/mnt/c').exists(),
          'Expected verified isolated ledger')
    try:
        with tempfile.TemporaryDirectory(dir='/tmp', prefix='worker-') as name:
            return lifecycle(run, doc, Path(name))
    except (OSError, ValueError, TypeError, KeyError, IndexError, subprocess.SubprocessError):
        raise vm.CheckFailed('Isolated settlement check failed') from None


def lifecycle(run, doc, root):
    node = run.vm
    at, balance = node.get_account, node.get_balance
    payer = Pubkey.from_bytes(bytes.fromhex(doc['worker_wallet']))
    first = node.receipts[0].slot
    with os.fdopen(os.open(root / 'identity', os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), 'w') as stream:
        stream.write(bytes([83] * 32).hex())
    history = []
    initial = replay(root, history)
    launch(run, worker_deposit=doc['deposit'])
    vault = vm.pool_pda(b'spl_asset_vault', bytes(MINT))
    protected = {k: at(k) for k in (MINT, vault, vm.RING, vm.CONFIG)}
    creation = node.receipts[-2]
    check(creation.label == 'Create and fund ECHO' and creation.code is None
          and at(payer) is None and at(DEST) is None, 'Unexpected ECHO worker ledger')
    available = balance(vm.USER)
    credit = run.send('Fund worker', transfer(TransferParams(from_pubkey=vm.USER, to_pubkey=payer, lamports=FUND)))
    check(balance(payer) == FUND and balance(vm.USER) + FUND + credit.fee() == available,
          'Worker funding mismatch')
    known = {credit.signature}
    v.wait_for(lambda: signatures(node, payer) == known, 'worker funding')
    buy_fees, fees, withdrawals = economics()
    baseline = balance(vm.CUSTODY)
    record = root / 'store/record.bin'
    spends_seen = {}

    def append(row, ix, version, accrued):
        item = dict(data=v.b64(ix.data), slot=row.slot)
        if ix.data[0] == 24:
            item['market'] = v.b64(at(MARKET).data)
        # Check the individual spend records and their sequence independently
        # of both the service's spent set and the client replay.
        if ix.data[0] != 2:
            count = 3 if row.label in ('Worker buy fill', 'Worker sell fill') else (2 if ix.data[0] == 24 else 1)
            trailer = ix.data[-(6+count*33):]
            check(trailer[0] == count and trailer[-5] == 1, 'Wrong spend record layout')
            for pos in range(1, count*33, 33):
                key = vm.pool_pda(b'nullifier', bytes(vm.TREE), trailer[pos:pos+32])
                check(key not in spends_seen and trailer[pos+32] == 0, 'Reused or foreign spend')
                spent = at(key)
                check(spent is not None and spent.owner == vm.POOL
                      and spent.data == bytes([8]) + le(len(spends_seen)+1) + bytes(2), 'Wrong spend record')
                spends_seen[key] = spent
        history.append(item)
        result = replay(root, history)
        check(result['version'] == version and result['phase'] == int(version >= 2)
              and (result['creator_fee'], result['platform_fee']) == accrued,
              'Worker replay disagrees with fee or phase model')
        vm.Trial.verify_tree(run, result['cursor'], result['leaves'], bytes.fromhex(result['root']))
        check(all(at(k) == a for k, a in protected.items()), 'Token supply, custody or governance changed')
        check(not any((root / 'state').glob('*.json')), 'Service witness left behind')
        return result

    def status(port, state, pending=0):
        response = ask(port, '/status')
        expected = dict(markets=1, open=int(state['version'] > 0), orders=pending,
                        leaves=state['leaves'], asked=0, addresses=2, unread=0,
                        set_aside=0, wallet=balance(payer))
        check(response.get('said') == 'STATUS' and int(response['read']) > 0,
              'Unexpected service status')
        for field, value in expected.items():
            check(response[field] == str(value), 'Unexpected service status field ' + field)
        return response

    def wallet_step(port, state, label, version, accrued, *, deposit=0, exit_amount=0):
        ix = instruction(state['instruction'])
        check(ix.program_id == vm.GHOST and [m.pubkey for m in ix.accounts if m.is_signer] == [vm.USER],
              'Unexpected wallet program or signer')
        if deposit:
            check(ix.data[:6] == bytes([2, 18, 1, 0, 1, 0]) and ix.data[70:78] == le(deposit)
                  and state['lamports'] == deposit, 'Wrong graduation deposit')
        else:
            check(ix.data[:2] == bytes([3, 19]) and ix.data[59] == int(exit_amount > 0),
                  'Wrong wallet transfer count')
            if exit_amount:
                check(state['lamports'] == exit_amount and state['recipient'] == str(DEST),
                      'Unexpected SOL withdrawal terms')
        before, user, custody, dest = at(MARKET), balance(vm.USER), balance(vm.CUSTODY), balance(DEST)
        row = run.send(label, vm.BUDGET, ix, evidence=(vm.POOL_CALL,))
        check(at(MARKET) == before and balance(vm.CUSTODY) == custody + deposit - exit_amount
              and balance(DEST) == dest + exit_amount
              and balance(vm.USER) + deposit + row.fee() + (0 if deposit else TREE_FEE) == user,
              label + ' balance mismatch')
        result = append(row, ix, version, accrued)
        status(port, result, pending=int(not exit_amount))
        return result

    def settle(port, label, version, accrued, ledger=''):
        prior = at(MARKET)
        funds, custody = balance(payer), balance(vm.CUSTODY)
        if ledger:
            body = dict(SUBJECT, ledger=ledger)
            check(ask(port, '/claim', body) == {'said': 'QUEUED'}
                  and ask(port, '/claim', body) == {'said': 'ASKED-BEFORE'},
                  'Claim queue did not deduplicate ' + ledger)
        row, ix, proof = delivery(port, node, payer, known, label, version, ledger)
        transition(root, proof, prior, at(MARKET), ix.data, version, row.slot)
        check(balance(payer) + row.fee() + TREE_FEE == funds and balance(vm.CUSTODY) == custody,
              label + ' balance mismatch')
        result = append(row, ix, version, accrued)
        status(port, result)
        return result

    def snapshot():
        return {key: at(key) for key in (MARKET, payer, vm.TREE, vm.CUSTODY, DEST, vm.USER)}

    state = append(creation, instruction(doc['deposit']), 0, (0, 0))
    with worker(root, doc, first, node.genesis, settle=True) as port:
        check(ask(port, '/register', {'address': initial['creator_address']})
              == {'said': 'REGISTERED', 'orders_read': '0'}, 'Creator registration failed')
        status(port, state)
        prior = at(MARKET)
        ix = opening(port)
        check_door(ix, vm.USER, 2, 0)
        proof = 'open-' + bytes(MINT).hex()[:8] + '-s' + str(int.from_bytes(ix.data[34:42], 'little'))
        row = run.send('Worker opening', ix, v1=True, evidence=MARKERS)
        transition(root, proof, prior, at(MARKET), ix.data, 1, row.slot)
        state = append(row, ix, 1, (0, 0))
        status(port, state)
        wallet_step(port, state, 'Buy deposit', 1, (0, 0), deposit=BUY)
        state = settle(port, 'Worker buy fill', 2, buy_fees)
        prior = status(port, state)
        check(prior['pool_proofs'] == '2', 'Expected opening and buy proofs')
    prefix = record.read_bytes()
    check(len(prefix) > 45, 'Missing worker record')
    saved = snapshot()
    with record.open('ab') as stream:
        stream.write(bytes([9, 0, 0]))

    # Only the one-shot intent codec and synced file writes are exercised
    # here. The private test directory is NOT a qualified persistent mount.
    import guard
    import intent
    volume = os.urandom(16).hex()
    pending_before_send = None

    def sale_intent(raw, name):
        sale = signed_instruction(raw, name, payer)
        return intent.Intent(bytes(v.Hash.from_string(node.genesis)).hex(), bytes(vm.GHOST).hex(),
                             bytes(MARKET).hex(), bytes(Signature.from_string(name)).hex(),
                             sha256(raw).hexdigest(), int.from_bytes(sale.data[34:42], 'little'),
                             int.from_bytes(sale.data[42:50], 'little'))

    def validate_sale(raw, name):
        nonlocal pending_before_send
        ix = signed_instruction(raw, name, payer)
        check_door(ix, payer, 3, 1)
        check(name not in known, 'Repeated worker signature before interruption')
        item = sale_intent(raw, name)
        saved_intent = verify_pending(root / 'delivery', node.genesis, name, raw)
        check(saved_intent['scope'] == str(MARKET) and saved_intent['kind'] == 24
              and saved_intent['first_slot'] == item.first_slot
              and saved_intent['last_slot'] == item.last_slot, 'Incorrect market intent')
        pending_before_send = vm.load(root / 'delivery/pending.json', 2048, None)
        check(json.loads(pending_before_send) == saved_intent, 'Unstable sale intent')
        fd = os.open(root, guard.DIR)
        try:
            guard.write_synced(fd, guard.PENDING, guard.BARRIER)
            guard.write_synced(fd, intent.FILE, intent.encode(item, volume))
            check(intent.read(fd, volume) == item, 'Missing durable sell intent')
        finally:
            os.close(fd)

    with interrupt(node, validate_sale) as cut, worker(root, doc, first, node.genesis, settle=True, cut=cut) as port:
        check(record.read_bytes() == prefix and status(port, state) == dict(prior, pool_proofs='0'),
              'Worker failed to recover settled orders from truncated tail')
        check(ask(port, '/work', {}) == {'said': 'WORKED', 'turn': 'idle'}
              and saved == snapshot() and signatures(node, payer) == known,
              'Worker replayed a completed settlement')
        print('Recovered completed buy, reserves and fee ledgers without a new transaction.', flush=True)
        ordered = wallet_step(port, state, 'Sell order', 2, buy_fees)
        before, funds, custody = at(MARKET), balance(payer), balance(vm.CUSTODY)
        prefix = record.read_bytes()
        print('Interrupting sell after send acknowledgement, before confirmation reply.', flush=True)
        try:
            ask(port, '/work', {})
        except vm.CheckFailed:
            cut.verify()
        else:
            raise vm.CheckFailed('Sell completed without the planned interruption')

    # The worker is dead. Do not retry. Reconcile one new signature, exact
    # bytes, state transition, three spends, and both fee ledgers first.
    check(record.read_bytes() == prefix, 'Unconfirmed sell already recorded by worker')
    fd = os.open(root, guard.DIR)
    try:
        stored = intent.read(fd, volume)
    finally:
        os.close(fd)
    check(stored == sale_intent(cut.wire, cut.signature), 'Sell intent changed after interruption')
    name = sell_proof_name(state['leaves'], ordered['leaves'], stored.first_slot)
    check(re.findall(r'handed_in=(fill-[0-9]+-v2-s[0-9]+)', (root / 'store/journal.tsv').read_text()) == [name],
          'Wrong sell proof identity')
    row, ix, proof = collect(node, payer, known, 'Worker sell fill', 3, '', name, cut)
    check(row.digest == stored.wire_sha256 and stored.first_slot <= row.slot <= stored.last_slot,
          'Observed sell does not match pending intent')
    transition(root, proof, before, at(MARKET), ix.data, 3, row.slot)
    check(balance(payer) + row.fee() + TREE_FEE == funds and balance(vm.CUSTODY) == custody,
          'Interrupted sell balance mismatch')
    state = append(row, ix, 3, fees)
    saved = snapshot()
    # Do not let the next worker begin while the interrupted sell is only confirmed.
    v.wait_for(lambda: node.rpc('getSlot', [{'commitment': 'finalized'}]) >= row.slot, 'sell finality', 90)
    finalized = node.rpc('getTransaction', [row.signature, {'commitment': 'finalized', 'encoding': 'base64',
                                                            'maxSupportedTransactionVersion': 1}])
    check(finalized and finalized['slot'] == row.slot and finalized['meta']['err'] is None,
          'Interrupted sell did not finalize')
    cut.reconcile(row.signature, b64decode(finalized['transaction'][0], validate=True))
    # Only this disposable harness clears the isolated hold, after independent
    # finality, account, wire and proof checks. There is no live reset endpoint.
    pending = root / 'delivery/pending.json'
    verify_pending(pending.parent, node.genesis, cut.signature, cut.wire)
    check(pending_before_send is not None, 'Missing original sale intent')
    archive_reconciled(pending.parent, pending_before_send, row.digest)
    with proxy(Restart(node)) as restart, worker(root, doc, first, node.genesis, settle=True, cut=restart) as port:
        check(status(port, state)['pool_proofs'] == '0' and record.read_bytes().startswith(prefix),
              'Restart failed to read confirmed sell')
        check(ask(port, '/work', {}) == {'said': 'WORKED', 'turn': 'idle'}
              and status(port, state)['pool_proofs'] == '0'
              and saved == snapshot() and signatures(node, payer) == known,
              'Worker replayed interrupted settlement')
        restart.resume()
        print('Original sell signature and payout reconciled. Restart submitted nothing.', flush=True)
        settle(port, 'Worker creator claim', 4, (0, fees[1]), 'creator')
        state = settle(port, 'Worker platform claim', 5, (0, 0), 'platform')
        saved = snapshot()
        for ledger in ('creator', 'platform'):
            check(ask(port, '/claim', dict(SUBJECT, ledger=ledger)) == {'said': 'QUEUED'}
                  and ask(port, '/work', {}) == {'said': 'WORKED', 'turn': f'nothing_owed={ledger} idle'}
                  and saved == snapshot() and signatures(node, payer) == known,
                  'Settled fee ledger could be paid twice')
        state = wallet_step(port, state, 'Seller SOL withdrawal', 5, (0, 0), exit_amount=withdrawals[0])
        state = wallet_step(port, state, 'Creator SOL withdrawal', 5, (0, 0), exit_amount=withdrawals[1])
        # Deposit an order with a deadline before this local ledger's first trade.
        # It can only exercise the refund branch of the service.
        state = wallet_step(port, state, 'Expired deposit', 5, (0, 0), deposit=EXPIRED)
        before, funds, custody = at(MARKET), balance(payer), balance(vm.CUSTODY)
        row, ix, proof = delivery(port, node, payer, known, 'Worker refund', 5, 'refund')
        archive = root / 'delivery' / ('finalized-' + row.digest + '.json')
        receipt = json.loads(vm.load(archive, 2048, None))
        check(receipt['scope'] == str(MARKET) and receipt['kind'] == 25
              and receipt['signature'] == row.signature and receipt['genesis'] == node.genesis
              and receipt['wire_sha256'] == row.digest and receipt['program'] == str(vm.GHOST)
              and 65 == receipt['first_slot'] <= row.slot <= receipt['last_slot'],
              'Archived refund scope or settlement window mismatch')
        wire = vm.load(root / 'state' / (proof + '.export') / 'instruction_data.bin', 448, None)
        fields = [wire[i:i+32] for i in range(256, len(wire), 32)]
        check(len(wire) == 448 and row.slot >= 65 and wire[:256] != bytes(256)
              and fields[:2] == [before.data[8:40], before.data[40:72]]
              and fields[2:4] == [before.data[136:168], le(65, 32)]
              and ix.data[:329] == bytes([25]) + bytes(MINT) + le(65) + fields[5] + wire[:256],
              'Refund proof did not match the expired ECHO order')
        spends = _transfer(ix.data[329:], state['cursor'], refund=True, fields=fields)
        check(ix.accounts == [sign(payer), rw(vm.TREE), ro(vm.POOL), ro(vm.SYSTEM), ro(vm.RING),
                              rw(vm.TREE), *map(rw, spends), ro(MARKET)]
              and at(MARKET) == before and balance(payer) + row.fee() + TREE_FEE == funds
              and balance(vm.CUSTODY) == custody, 'Refund changed reserve or custody state')
        state = append(row, ix, 5, (0, 0))
        check(state['next'] == 'done' and state['leaves'] == 24 and status(port, state)['pool_proofs'] == '3'
              and balance(vm.CUSTODY) == baseline + BUY + EXPIRED - sum(withdrawals)
              and balance(DEST) == sum(withdrawals) and signatures(node, payer) == known
              and len(list((root / 'delivery').glob('finalized-*.json'))) == 5
              and not (root / 'delivery/pending.json').exists()
              and len(known) == 6 and len(spends_seen) == 16 and all(at(k) == a for k, a in spends_seen.items()),
              'Incomplete ECHO settlement or unexpected balances')
    return dict(worker_restarts=2, sell_confirmation_interrupted=True, original_sell_reconciled=True,
                sell_intent_matched=True, restart_submissions=restart.attempts, worker_transactions=len(known)-1, market_version=state['version'],
                graduated=state['phase'] == 1, fills=2, creator_fee_lamports=fees[0],
                platform_fee_lamports=fees[1], seller_exit_lamports=withdrawals[0],
                creator_exit_lamports=withdrawals[1], duplicate_claims_rejected=2, refunded_lamports=EXPIRED, leaves=state['leaves'])
