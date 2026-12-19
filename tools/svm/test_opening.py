"""Offline checks for the ECHO transaction builder. No wallet or validator required."""
from pathlib import Path
import tempfile
import unittest

import opening as o

vm = o.vm


class EchoTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.folder = Path(tmp.name)
        fields = [vm.le(n + 10, 32) for n in range(33)]
        fields[10:15] = [vm.le(n, 32) for n in (0, 0, 0, 100, 132)]
        fields[20] = bytes(32)
        state = bytearray(1008)
        state[:8] = b'GHOSTMK5'
        state[8:264] = b''.join(fields[:8])
        state[280:312] = fields[8]
        state[312:376] = fields[15] + fields[16]
        state[672:680] = vm.le(77)
        state[700:732] = bytes(vm.USER)
        self.state = bytes(state)
        self.fields = fields
        self.ns = [bytes([v]) * 32 for v in (1, 2)]
        transfer = vm.le(1_900_000_000) + bytes(52) + bytes([2])
        for output in (17, 18):
            transfer += fields[output][::-1] + bytes(33) + bytes([1, 1, 0, 45])
        transfer += bytes(1) + fields[19][::-1] + bytes([1, 0, 2, 4, 3]) + bytes(192)
        transfer += bytes([2]) + self.ns[0] + bytes(1) + self.ns[1] + bytes([0, 1, 1, 0, 0, 0])
        self.tx = transfer
        (self.folder / 'transfer').write_bytes(transfer)
        (self.folder / 'wire').write_bytes(bytes([7]) * 256 + b''.join(fields))
        (self.folder / 'nullifiers').write_bytes(b''.join(self.ns))
        header = bytes([24]) + fields[9] + bytes(1) + vm.le(100) + vm.le(132) + b''.join(fields[21:])
        (self.folder / 'host_data').write_bytes(header + bytes(256) + transfer)
        spends = [vm.pool_pda(b'nullifier', bytes(vm.TREE), n) for n in self.ns]
        keys = [vm.MARKET, vm.USER, vm.TREE, vm.POOL, vm.SYSTEM, vm.RING, vm.TREE, *spends, vm.MARKET]
        accounts = b''.join(bytes(k) + bytes([i == 1, i in [0, 1, 2, 6, 7, 8]]) for i, k in enumerate(keys))
        (self.folder / 'host_accounts').write_bytes(accounts)

    def test_instruction(self):
        ix, fields, spends = o.instruction(vm.MARKET, self.state, self.folder)
        self.assertEqual(ix.program_id, vm.GHOST)
        self.assertEqual(len(ix.accounts), 10)
        self.assertEqual([x.pubkey for x in ix.accounts if x.is_signer], [vm.USER])
        self.assertEqual([ix.accounts[i].pubkey for i in [7, 8]], spends)
        self.assertEqual(ix.data[:50], bytes([24]) + fields[9] + bytes(1) + vm.le(100) + vm.le(132))
        self.assertEqual(ix.data[50:434], b''.join(fields[21:]))
        self.assertEqual(ix.data[434:], bytes([7]) * 256 + self.tx)

    def test_host_equivalence(self):
        for name, pos in [('host_data', 434), ('host_accounts', 32)]:
            p = self.folder / name
            original = p.read_bytes()
            data = bytearray(original)
            data[pos] ^= 1
            p.write_bytes(data)
            with self.subTest(name=name), self.assertRaises(vm.CheckFailed):
                o.instruction(vm.MARKET, self.state, self.folder)
            p.write_bytes(original)

    def test_spend_binding(self):
        for offset in (57, 60, 61, 93, 126, 127, 131, -301, -268, -72, -71, -4):
            altered = bytearray(self.tx)
            altered[offset] ^= 1
            with self.subTest(offset=offset), self.assertRaises(vm.CheckFailed):
                o.check_transfer(bytes(altered), self.fields, self.ns)
        with self.assertRaises(vm.CheckFailed):
            o.check_transfer(self.tx, self.fields, self.ns[::-1])

    def test_wrong_predecessor(self):
        for offset in [8, 264, 280, 312, 376, 700]:
            state = bytearray(self.state)
            state[offset] ^= 1
            with self.subTest(offset=offset), self.assertRaises(vm.CheckFailed):
                o.instruction(vm.MARKET, bytes(state), self.folder)

    def test_successor(self):
        for slot in (100, 132):
            state = o.successor(self.state, self.fields, slot)
            self.assertEqual(state[264:280], vm.le(1) + vm.le(0))
            self.assertEqual(state[280:312], self.fields[9])
            self.assertEqual(state[408:440], self.fields[19])
            self.assertEqual(state[664:688], vm.le(slot) + vm.le(77) + vm.le(slot))
            self.assertEqual(state[688:], self.state[688:])
        for slot in (99, 133):
            with self.assertRaises(vm.CheckFailed):
                o.successor(self.state, self.fields, slot)

    def roundtrip(self):
        def packed(keys):
            return b''.join(bytes(a.pubkey) + bytes([a.is_signer, a.is_writable]) for a in keys)

        def transfer(cursor, n, fields=None):
            hidden = fields is None
            data = vm.le(1_900_000_000) + bytes(52) + bytes([n])
            for i in range(n):
                output = fields[17+i][::-1] if n == 3 and i < 2 else bytes([45]) * 32
                size = 149 if hidden else 121
                data += output + bytes(33) + bytes([1]) + vm.le(size, 2) + bytes(size)
            txid = bytes(32) if hidden else fields[19 if n == 3 else 4][::-1]
            data += bytes(1) + txid + bytes([3 if hidden else 1, 0, n, n+1, 3])
            data += bytes(97 if hidden else 0) + bytes(192) + bytes([n])
            keys = []
            for i in range(n):
                nullifier = bytes([cursor * 10 + i]) * 32
                data += nullifier + bytes(1)
                keys.append(vm.rw(vm.pool_pda(b'nullifier', bytes(vm.TREE), nullifier)))
            return data + bytes([1, cursor, 0, 0, 0]), keys

        (self.folder / 'preroot').write_bytes(vm.le(1, 32))
        (self.folder / 'postroot').write_bytes(vm.le(2, 32))
        pool = [vm.sign(vm.USER), vm.rw(vm.TREE), vm.ro(vm.POOL), vm.ro(vm.SYSTEM), vm.ro(vm.RING), vm.rw(vm.TREE)]
        previous = self.fields
        for i in (1, 2, 3):
            d = self.folder / str(i)
            d.mkdir()
            (d / 'order_root').write_bytes(vm.le(2*i+1, 32))
            (d / 'postroot').write_bytes(vm.le(2*i+2, 32))
            if i == 1:
                order = bytes([2, 18, 1, 0, 1, 0]) + bytes(64) + vm.le(400_000_000)
                order += vm.le(1, 32) + bytes(49) + vm.le(156, 2) + bytes(156)
                keys = [pool[1], pool[0], pool[4], pool[2], pool[3], vm.rw(vm.CUSTODY)]
            else:
                body, spends = transfer(2*i, 1)
                order, keys = bytes([3, 19]) + body, pool + spends
            (d / 'order_data').write_bytes(order)
            (d / 'order_accounts').write_bytes(packed(keys))
            if i < 3:
                fields = [vm.le(50*i+j, 32) for j in range(33)]
                fields[:9] = previous[:8] + [previous[9]]
                fields[10:15] = [vm.le(k, 32) for k in (0, 0, i, 100+40*i, 132+40*i)]
                fields[15:17] = previous[17:19]
                fields[20] = previous[21]
                head = bytes([24]) + fields[9] + bytes(1) + fields[13][:8] + fields[14][:8] + b''.join(fields[21:])
                previous = fields
            else:
                fields = previous[:2] + [previous[4], vm.le(241, 32), vm.le(40, 32), vm.le(41, 32)]
                head = bytes([25]) + bytes(vm.MINT) + vm.le(241) + fields[5]
            tx, spends = transfer(2*i+1, 3 if i < 3 else 1, fields)
            keys = ([vm.rw(vm.MARKET)] if i < 3 else []) + pool + spends + [vm.ro(vm.MARKET)]
            (d / 'wire').write_bytes(bytes([7]) * 256 + b''.join(fields))
            (d / 'host_data').write_bytes(head + bytes(256) + tx)
            (d / 'host_accounts').write_bytes(packed(keys))

    def test_roundtrip_preflight(self):
        self.roundtrip()
        args = (self.folder, vm.MARKET, vm.MINT, self.fields)
        legs = o.check_roundtrip(*args, False)
        self.assertEqual([len(s.spends) for s in legs], [3, 3, 1])
        self.assertEqual([s.settlement.data[0] for s in legs], [24, 24, 25])
        self.assertEqual([s.order.data[0] for s in legs], [2, 3, 3])
        self.assertEqual(legs[2].settlement.data[73:329], bytes([7])*256)
        with self.assertRaises(vm.CheckFailed):
            o.check_roundtrip(*args, True)
        for path, pos in [('1/order_data', 70), ('1/order_accounts', 32), ('1/host_data', 434),
                          ('2/wire', 256+8*32), ('2/wire', 256+20*32), ('2/order_data', -4),
                          ('2/host_data', -4), ('2/host_accounts', 33), ('3/host_data', 33),
                          ('3/wire', 256), ('3/order_data', -39), ('3/postroot', 0)]:
            p = self.folder / path
            original = p.read_bytes()
            data = bytearray(original)
            data[pos] ^= 1 if path != '3/postroot' else 8
            p.write_bytes(data)
            with self.subTest(path=path, pos=pos), self.assertRaises(vm.CheckFailed):
                o.check_roundtrip(*args, False)
            p.write_bytes(original)
        for i in range(1, 4):
            p = self.folder / str(i) / 'wire'
            p.write_bytes(bytes(256) + p.read_bytes()[256:])
        self.assertEqual(len(o.check_roundtrip(*args, True)), 3)
        with self.assertRaises(vm.CheckFailed):
            o.check_roundtrip(*args, False)

    def test_both_fills_preserve_opening(self):
        self.roundtrip()
        legs = o.check_roundtrip(self.folder, vm.MARKET, vm.MINT, self.fields, False)
        before = o.successor(self.state, self.fields, 102)
        for first, leg, version in [(140, legs[0], 2), (180, legs[1], 3)]:
            for slot in (first-1, first+33):
                with self.assertRaises(vm.CheckFailed):
                    o.fill_successor(before, leg.fields, slot)
            after = o.fill_successor(before, leg.fields, first+32)
            self.assertEqual(after[264:280], vm.le(version) + bytes(8))
            self.assertEqual(after[664:688], vm.le(first+32) + vm.le(77) + vm.le(102))
            with self.assertRaises(vm.CheckFailed):
                o.fill_successor(after, leg.fields, first+32)
            before = after


if __name__ == '__main__':
    unittest.main()
