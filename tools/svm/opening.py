"""Check ECHO opening and order settlement in one disposable Agave ledger."""
import json
from typing import NamedTuple

from solders.instruction import Instruction
from solders.pubkey import Pubkey

import rehearse as vm
from launch import CREATE_SHA, HERE
from rehearse import check, le, pool_pda, ro, rw, sign

FIRST, LAST = 100, 132
PROOF = 256
MARKERS = ('GHOST_V49_MARKET_PROOF_ACCEPTED', 'GHOST_V49_CPI_ENTER', vm.POOL_CALL,
           'GHOST_V49_CPI_RETURNED', 'GHOST_V49_STATE_WRITTEN version=1 phase=0')


def read(folder, name, size):
    path = folder / name
    check(not path.is_symlink(), 'Linked opening input')
    data = vm.load(path, size, None)
    check(len(data) == size, 'Wrong opening input size')
    return data


def check_transfer(tx, fields, nullifiers):
    """The one SPR 0.10 layout built by this fixture. Two real outputs, two compact padding slots."""
    check(362 <= len(tx) <= 2048 - PROOF and tx[:8] == le(1_900_000_000)
          and tx[57:61] == bytes([0, 0, 0, 2]), 'Unexpected transfer shape or expiry')
    pos = 61
    for commitment in fields[17:19]:
        # Commitment, inline tag, Some(ciphertext) and its u16 length.
        check(pos + 68 <= len(tx) and tx[pos:pos+32] == commitment[::-1]
              and tx[pos+32] == 0 and tx[pos+65] == 1, 'Opening output mismatch')
        size = int.from_bytes(tx[pos+66:pos+68], 'little')
        check(size > 0, 'Empty opening ciphertext')
        pos += 68 + size
    # No messages, then the private transaction hash, ring circuit (2,4,3),
    # a 192-byte pool proof, two inputs and one tree context (UTXO 1, nullifier 0).
    check(len(tx) == pos + 1 + 32 + 5 + 192 + 72 and tx[pos] == 0
          and tx[pos+1:pos+33] == fields[19][::-1]
          and tx[pos+33:pos+38] == bytes([1, 0, 2, 4, 3]), 'SPR statement mismatch')
    check(len(set(nullifiers)) == 2 and all(n != bytes(32) and len(n) == 32 for n in nullifiers)
          and tx[-72:] == b'\x02' + b''.join(n + b'\x00' for n in nullifiers) + b'\x01\x01\x00\x00\x00',
          'Opening spends or tree root indexes differ')


def instruction(market, before, folder):
    wire = read(folder, 'wire', PROOF + 33 * 32)
    fields = [wire[i:i+32] for i in range(PROOF, len(wire), 32)]
    check(len(before) == 1008 and before[:8] == b'GHOSTMK5' and before[264:280] == bytes(16)
          and before[700:732] == bytes(vm.USER) and before[8:264] == b''.join(fields[:8])
          and before[280:312] == fields[8] and before[312:376] == fields[15] + fields[16]
          and before[376:408] == fields[20] == bytes(32), 'Wrong starting ECHO account')
    check(fields[10:15] == [le(n, 32) for n in (0, 0, 0, FIRST, LAST)], 'Unexpected opening window or version')
    raw = read(folder, 'nullifiers', 64)
    nullifiers = (raw[:32], raw[32:])
    check(not (folder / 'transfer').is_symlink(), 'Linked transfer')
    tx = vm.load(folder / 'transfer', 2048 - PROOF, None)
    check_transfer(tx, fields, nullifiers)
    spends = [pool_pda(b'nullifier', bytes(vm.TREE), n) for n in nullifiers]
    # The market appears twice, once as the writable account and once as
    # the pool's owner. Only the creator signs the outer transaction.
    accounts = [rw(market), sign(vm.USER), rw(vm.TREE), ro(vm.POOL), ro(vm.SYSTEM), ro(vm.RING),
                rw(vm.TREE), *map(rw, spends), ro(market)]
    fresh = fields[9] + fields[11][:1] + fields[13][:8] + fields[14][:8] + b''.join(fields[21:])
    header = bytes([24]) + fresh
    data = header + wire[:PROOF] + tx
    metas = b''.join(bytes(a.pubkey) + bytes([a.is_signer, a.is_writable]) for a in accounts)
    check(read(folder, 'host_data', len(data)) == header + bytes(PROOF) + tx,
          'Instruction differs from Rust host')
    check(read(folder, 'host_accounts', 340) == metas, 'Account list differs from Rust host')
    return Instruction(vm.GHOST, data, accounts), fields, spends


def successor(before, fields, slot):
    check(FIRST <= slot <= LAST, 'Opening outside the proven slot window')
    data = bytearray(before)
    data[264:280] = le(1) + le(0)
    data[280:664] = b''.join(fields[i] for i in [9, 17, 18, 21, 19, *range(22, 29)])
    data[664:672] = data[680:688] = le(slot)
    return bytes(data)


class Leg(NamedTuple):
    order: Instruction
    order_spends: list
    order_root: bytes
    settlement: Instruction
    spends: list
    root: bytes
    fields: list


def _metas(folder, name, accounts):
    expected = b''.join(bytes(a.pubkey) + bytes([a.is_signer, a.is_writable]) for a in accounts)
    check(read(folder, name, len(expected)) == expected, 'Unexpected ECHO accounts or permissions')


def _transfer(tx, cursor, *, anonymous=False, refund=False, fields=None):
    """Parse the compact orders (1→1), fills (3→3) and refund (1→1)."""
    count = 1 if anonymous or refund else 3
    check(tx[:8] == le(1_900_000_000) and tx[57:61] == bytes([0, 0, 0, count]),
          'Unexpected ECHO transfer layout')
    pos = 61
    for i in range(count):
        size = 149 if anonymous else 121
        check(tx[pos+32:pos+33] == bytes(1) and tx[pos+65:pos+68] == b'\x01' + le(size, 2),
              'Unexpected ECHO output framing')
        if count == 3 and i < 2:
            check(tx[pos:pos+32] == fields[17+i][::-1], 'ECHO reserve commitment mismatch')
        pos += 68 + size
    # No messages. Each anonymous instruction carries a BSB22 commitment and no default owner.
    circuit = bytes([3 if anonymous else 1, 0, count, count + 1, 3])
    check(tx[pos:pos+1] == bytes(1) and tx[pos+33:pos+38] == circuit, 'Unexpected ECHO circuit')
    if not anonymous:
        check(tx[pos+1:pos+33] == fields[4 if refund else 19][::-1], 'ECHO proof hash mismatch')
    pos += 38
    if anonymous:
        check(tx[pos+64:pos+97] == bytes(33), 'Unexpected public owner on anonymous order')
        pos += 97
    pos += 192
    check(tx[pos:pos+1] == bytes([count]) and len(tx) == pos + 1 + count * 33 + 5
          and tx[-5:] == b'\x01' + le(cursor, 2) + bytes(2), 'Unexpected ECHO proof or root index')
    spends = []
    for i in range(count):
        start = pos + 1 + i * 33
        n = tx[start:start+32]
        check(n != bytes(32) and tx[start+32] == 0, 'Invalid ECHO nullifier or tree')
        spends.append(pool_pda(b'nullifier', bytes(vm.TREE), n))
    return spends


def check_roundtrip(folder, market, mint, fields, control_only):
    """Validate all six instructions, even in CI where the opening must be rejected."""
    pool = [sign(vm.USER), rw(vm.TREE), ro(vm.POOL), ro(vm.SYSTEM), ro(vm.RING), rw(vm.TREE)]
    roots = {bytes(32), read(folder, 'preroot', 32), read(folder, 'postroot', 32)}
    original = read(folder, 'nullifiers', 64)
    seen = {pool_pda(b'nullifier', bytes(vm.TREE), original[i:i+32]) for i in (0, 32)}
    legs = []
    for index in (1, 2, 3):
        sub = folder / str(index)
        check(sub.is_dir() and not sub.is_symlink(), 'Missing or linked ECHO leg')
        cursor = 2 * index
        refund = index == 3
        if index == 1:
            data = read(sub, 'order_data', 317)
            check(data[:6] == bytes([2, 18, 1, 0, 1, 0]) and data[70:78] == le(400_000_000)
                  and data[78:110] != bytes(32) and data[159:161] == le(156, 2),
                  'Wrong ECHO deposit or encrypted order')
            accounts = [rw(vm.TREE), sign(vm.USER), ro(vm.RING), ro(vm.POOL), ro(vm.SYSTEM), rw(vm.CUSTODY)]
            order_spends = []
        else:
            data = read(sub, 'order_data', 646)
            check(data[:2] == bytes([3, 19]), 'Wrong ECHO order selector')
            order_spends = _transfer(data[2:], cursor, anonymous=True)
            accounts = [*pool, *map(rw, order_spends)]
        _metas(sub, 'order_accounts', accounts)
        order = Instruction(vm.GHOST, data, accounts)
        wire = read(sub, 'wire', PROOF + (6 if refund else 33) * 32)
        check((wire[:PROOF] == bytes(PROOF)) == control_only, 'Wrong ECHO settlement proof mode')
        new = [wire[i:i+32] for i in range(PROOF, len(wire), 32)]
        if refund:
            check(new[:3] == fields[:2] + [fields[4]] and new[3] == le(241, 32),
                  'Wrong ECHO refund market or deadline')
            header = bytes([25]) + bytes(mint) + le(241) + new[5]
        else:
            first = FIRST + 40 * index
            check(new[:8] == fields[:8] and new[8] == fields[9] and new[15:17] == fields[17:19]
                  and new[20] == fields[21] and new[10:15] == [le(n, 32) for n in (0, 0, index, first, first+32)],
                  'Wrong ECHO fill predecessor or window')
            header = bytes([24]) + new[9] + bytes(1) + le(first) + le(first+32) + b''.join(new[21:])
        host = read(sub, 'host_data', 848 if refund else 1653)
        check(host.startswith(header + bytes(PROOF)), 'Unexpected ECHO host instruction')
        tx = host[len(header)+PROOF:]
        spends = _transfer(tx, cursor+1, refund=refund, fields=new)
        accounts = [*pool, *map(rw, spends), ro(market)]
        if not refund:
            accounts.insert(0, rw(market))
        _metas(sub, 'host_accounts', accounts)
        settlement = Instruction(vm.GHOST, header + wire[:PROOF] + tx, accounts)
        for key in [*order_spends, *spends]:
            check(key not in seen, 'Duplicate ECHO spend')
            seen.add(key)
        order_root, root = (read(sub, name, 32) for name in ('order_root', 'postroot'))
        check(order_root != root and roots.isdisjoint([order_root, root]), 'Repeated ECHO root')
        roots.update([order_root, root])
        legs.append(Leg(order, order_spends, order_root, settlement, spends, root, new))
        fields = new
    return legs


def fill_successor(before, fields, slot):
    """Preserve the original opening time across both curve fills."""
    version = int.from_bytes(before[264:272], 'little')
    first = FIRST + 40 * version
    check(version in (1, 2) and first <= slot <= first + 32 and fields[12] == le(version, 32)
          and before[272:280] == bytes(8) and before[280:408] == b''.join(fields[i] for i in (8, 15, 16, 20)),
          'Wrong ECHO version, predecessor or fill slot')
    data = bytearray(before)
    data[264:272] = le(version+1)
    data[280:664] = b''.join(fields[i] for i in [9, 17, 18, 21, 19, *range(22, 29)])
    data[664:672] = le(slot)
    return bytes(data)


def settle_roundtrip(run, market, legs, protected, opening_spends):
    at = run.vm.get_account
    records = {k: at(k) for k in opening_spends}
    labels = [('Deposit ECHO buy', 'Fill ECHO buy'), ('Place ECHO sell', 'Fill ECHO sell'),
              ('Place expiring ECHO buy', 'Refund ECHO buy')]

    def verify(cursor, leaves, root, spent):
        vm.Trial.verify_tree(run, cursor, leaves, root)
        for key in spent:
            record = at(key)
            check(record is not None and record.owner == vm.POOL
                  and record.data == bytes([8]) + le(len(records)+1) + bytes(2), 'Wrong ECHO spend record')
            records[key] = record
        check(all(at(k) == v for k, v in records.items()), 'Previous ECHO spend changed')
        check(all(at(k) == v for k, v in protected.items()), 'ECHO custody or ring changed')

    for index, leg in enumerate(legs, start=1):
        before = at(market)
        order, settlement = labels[index-1]
        cursor = index * 2
        leaves = index * 4 + 1
        check(all(at(k) is None for k in [*leg.order_spends, *leg.spends]), 'ECHO order already spent')
        run.send(order, vm.BUDGET, leg.order, evidence=(vm.POOL_CALL,))
        if index == 1:
            old = protected[vm.CUSTODY]
            new = at(vm.CUSTODY)
            check(new.lamports == old.lamports + 400_000_000 and new.owner == old.owner and new.data == old.data,
                  'Incorrect public ECHO deposit')
            protected[vm.CUSTODY] = new
        check(at(market) == before and all(at(k) is None for k in leg.spends), 'ECHO order changed settlement')
        verify(cursor+1, leaves, leg.order_root, leg.order_spends)
        if index == 3:
            check(run.vm.get_clock().slot < 240, 'Missed early ECHO refund control')
            snapshot = {k: at(k) for k in (market, vm.TREE, *leg.spends, *protected, *records)}
            funds = run.vm.get_balance(vm.USER)
            early = run.send('Reject early ECHO refund', leg.settlement, v1=True, reject=7442)
            check(early.slot < 241 and all(at(k) == v for k, v in snapshot.items())
                  and run.vm.get_balance(vm.USER) + early.fee() == funds, 'Early ECHO refund changed state')
            run.vm.warp_to_slot(241)
            evidence = ('GHOST_V49_REFUND_PROOF_ACCEPTED', vm.POOL_CALL, 'GHOST_V49_REFUND_SETTLED')
            row = run.send(settlement, leg.settlement, v1=True, evidence=evidence)
            check(row.slot >= 241 and at(market) == before, 'ECHO refund changed market or landed early')
            verify(cursor+2, leaves+1, leg.root, leg.spends)
        else:
            run.vm.warp_to_slot(FIRST + 40 * index)
            evidence = MARKERS[:-1] + (f'GHOST_V49_STATE_WRITTEN version={index+1} phase=0',)
            row = run.send(settlement, leg.settlement, v1=True, evidence=evidence)
            after = at(market)
            check(after.owner == vm.GHOST and before.lamports == after.lamports
                  and after.data == fill_successor(before.data, leg.fields, row.slot), 'ECHO fill successor mismatch')
            verify(cursor+2, leaves+3, leg.root, leg.spends)


def open_echo(run, folder, *, control_only):
    doc = json.loads(vm.load(HERE / 'fixtures/creation.json', 8192, CREATE_SHA))
    market, mint = (Pubkey.from_string(doc[key]) for key in ('market', 'mint'))
    vault = pool_pda(b'spl_asset_vault', bytes(mint))
    at = run.vm.get_account
    before = at(market)
    check(before.owner == vm.GHOST and before.data[732:764] == bytes(mint), 'ECHO market changed')
    ix, fields, spends = instruction(market, before.data, folder)
    legs = check_roundtrip(folder, market, mint, fields, control_only)
    pre, post = (read(folder, name, 32) for name in ('preroot', 'postroot'))
    check(pre == bytes.fromhex(doc['root']) and pre != post, 'Wrong ECHO roots')
    vm.Trial.verify_tree(run, 1, 2, pre)
    check(all(at(n) is None for n in spends), 'Creation notes already spent')
    protected = {k: at(k) for k in (mint, vault, vm.CUSTODY, vm.RING)}
    check(protected[vault].data[64:72] == le(vm.SUPPLY), 'Wrong opening custody')
    run.vm.warp_to_slot(FIRST)
    check(FIRST <= run.vm.get_clock().slot < LAST, 'Opening window missed')
    # A missing application proof must leave even a valid SPR transfer unspent.
    snapshot = {k: at(k) for k in (market, vm.TREE, *spends, *protected)}
    empty = Instruction(vm.GHOST, read(folder, 'host_data', len(ix.data)), ix.accounts)
    check((empty.data == ix.data) == control_only, 'Unexpected proof mode')
    run.send('Reject empty ECHO proof', empty, v1=True, reject=7435)
    check(all(at(k) == account for k, account in snapshot.items()), 'Rejected opening changed state')
    if control_only:
        return
    check(run.vm.get_clock().slot < LAST, 'Opening window missed after control')
    row = run.send('Open ECHO', ix, v1=True, evidence=MARKERS)
    after = at(market)
    check(after.owner == vm.GHOST and before.lamports == after.lamports
          and after.data == successor(before.data, fields, row.slot), 'ECHO successor mismatch')
    vm.Trial.verify_tree(run, 2, 4, post)
    for index, key in enumerate(spends, start=1):
        record = at(key)
        check(record is not None and record.owner == vm.POOL
              and record.data == bytes([8]) + le(index) + le(0, 2), 'Missing ECHO spend record')
    check(all(at(k) == account for k, account in protected.items()), 'ECHO custody or ring changed')
    settle_roundtrip(run, market, legs, protected, spends)
