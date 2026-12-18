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


if __name__ == '__main__':
    unittest.main()
