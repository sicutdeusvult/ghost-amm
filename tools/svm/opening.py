"""One ECHO opening against the deposits in this disposable Agave ledger."""
import json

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


def open_echo(run, folder, *, control_only):
    doc = json.loads(vm.load(HERE / 'fixtures/creation.json', 8192, CREATE_SHA))
    market, mint = (Pubkey.from_string(doc[key]) for key in ('market', 'mint'))
    vault = pool_pda(b'spl_asset_vault', bytes(mint))
    at = run.vm.get_account
    before = at(market)
    check(before.owner == vm.GHOST and before.data[732:764] == bytes(mint), 'ECHO market changed')
    ix, fields, spends = instruction(market, before.data, folder)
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
