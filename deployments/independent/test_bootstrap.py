import sys
import unittest
from pathlib import Path
from unittest.mock import patch

from solders.keypair import Keypair
from solders.pubkey import Pubkey

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bootstrap as b
from rehearse import CheckFailed


class BootstrapTests(unittest.TestCase):
    def setUp(self):
        self.a = b.Addresses(Pubkey.from_string("FMUEmtxhU46GzhKF4FW9MLJdQWiLgjiXP9TYRWSrqTpV"),
                             Pubkey.from_string("6TcyBfPdBt1kjsvDZLzmBFnuMaLWiTaAt4RjUr9VA5YD"))
        self.payer, self.upgrade = Keypair().pubkey(), Keypair().pubkey()
        self.roles = b.Roles(*(Keypair().pubkey() for _ in range(5)))

    def test_isolated_programs(self):
        a = self.a
        self.assertEqual(str(a.config), "E6BGANwB29vLBbBsUaKfrjmwTge8JrV4M7gSN2Y4DEwj")
        self.assertEqual(str(a.custody), "2S92S57yatXyFPxfnBvFuobJEdb1xtVGECZmeFUsYGba")
        self.assertEqual(str(a.ring), "Xr2JhiwdcrUqjQfY5vrKnStnq1qJ6ssE44SsQbFcaJ8")
        self.assertEqual(str(a.cpi), "6Aj3nRg4nMfpKayzQbvCmZWmd6vhZoFi4q5AnPNChWHL")
        self.assertEqual(str(a.program_data), "CM29UAhm5beKs78H8DpzQG2kiJmwcjbkXi2Nnuq5JaiM")
        for bad in (b.GHOST, b.POOL, b.SYSTEM, b.LOADER, b.TOKEN):
            with self.assertRaises(CheckFailed):
                b.Addresses(bad, a.ghost)
            with self.assertRaises(CheckFailed):
                b.Addresses(a.pool, bad)
        with self.assertRaises(CheckFailed):
            b.Addresses(a.ghost, a.ghost)

    def test_protocol_layout(self):
        r, a = self.roles, self.a
        ix = b.initialize(a, self.payer, self.upgrade, r)
        self.assertEqual(ix.program_id, a.pool)
        self.assertEqual([m.pubkey for m in ix.accounts],
                         [self.payer, self.upgrade, a.config, b.SYSTEM, a.pool, a.program_data])
        self.assertEqual([m.pubkey for m in ix.accounts if m.is_signer], [self.payer, self.upgrade])
        self.assertEqual([m.pubkey for m in ix.accounts if m.is_writable], [self.payer, a.config])
        self.assertEqual(len(ix.data), 164)
        self.assertEqual([ix.data[i] for i in [0, 65, 130, 131]], [0] * 4)
        self.assertEqual([Pubkey.from_bytes(ix.data[i:i+32]) for i in (1, 33, 66, 98, 132)],
                         [r.protocol, r.tree, r.forester, r.activation, r.fee])
        self.assertEqual(r.config_bytes(1), b"\x03" + b"".join(bytes(x) for x in vars(r).values())
                         + bytes.fromhex("0000000100"))
        with self.assertRaises(CheckFailed):
            b.replace(r, activation=b.SYSTEM)

    def test_no_privileged_signer_for_registration(self):
        a = self.a
        register = b.register(a, self.payer)
        self.assertEqual(register.program_id, a.ghost)
        self.assertEqual([m.pubkey for m in register.accounts if m.is_signer], [self.payer])
        self.assertEqual([m.pubkey for m in register.accounts],
                         [self.payer, a.config, a.ring, b.SYSTEM, a.pool])
        for on in (True, False):
            ix = b.activation(a, self.roles.activation, on)
            self.assertEqual(ix.program_id, a.pool)
            self.assertEqual(ix.data, bytes([11, on, 0]))
            self.assertEqual(ix.accounts, [b.readonly_signer(self.roles.activation), b.ro(a.config), b.rw(a.ring)])
        with self.assertRaises(CheckFailed):
            b.activation(a, self.roles.activation, 2)

    def test_tree_working_capital_and_instruction(self):
        self.assertEqual(b.create_tree(self.a, self.payer, self.roles.tree),
                         b.create_tree(self.a, self.payer, self.roles.tree, 1000))
        self.assertEqual(b.tree_capital(lambda size: size + 10), 40090 + 3000 * 21)
        for batch, proof_size in ((1000, 10), (499900, 4999)):
            ix = b.create_tree(self.a, self.payer, self.roles.tree, batch)
            self.assertEqual(ix.data[:3], bytes([2, 0, 0]))
            self.assertEqual(int.from_bytes(ix.data[3:11], "little"), batch)
            self.assertEqual(int.from_bytes(ix.data[11:19], "little"), proof_size)
            self.assertEqual(b.tree_capital(lambda size: size + 10, batch), 40090 + 3 * batch * 21)
        for bad in (0, 100, 999, 1000.0, 500000):
            with self.assertRaises(CheckFailed):
                b.tree_capital(lambda _: 1, bad)
            with self.assertRaises(CheckFailed):
                b.create_tree(self.a, self.payer, self.roles.tree, bad)

    def test_synthetic_deposits_bind_new_vault_and_tree(self):
        a = self.a
        sol = b.deposit(a, self.payer)
        self.assertEqual(sol.accounts, [b.rw(a.tree), b.sign(self.payer), b.ro(a.ring),
                                       b.ro(a.pool), b.ro(b.SYSTEM), b.rw(a.custody)])
        self.assertEqual(int.from_bytes(sol.data[70:78], "little"), b.SOL_DEPOSIT)
        mint, source = Keypair().pubkey(), Keypair().pubkey()
        spl = b.deposit(a, self.payer, (mint, source))
        self.assertEqual(int.from_bytes(spl.data[71:79], "little"), b.SPL_DEPOSIT)
        self.assertEqual(spl.accounts[-1], b.rw(Pubkey.create_program_address(
            [b"spl_asset_vault", bytes(mint), spl.data[4:5]], a.pool)))

    def test_refuse_external_network_before_launch(self):
        with patch.object(b.validator.socket, "if_nameindex", return_value=[(1, "lo"), (2, "eth0")]), \
             patch.object(b.os, "geteuid", return_value=1000), patch.object(b.subprocess, "Popen") as process:
            with self.assertRaisesRegex(CheckFailed, "loopback"):
                b.scenario(None, self.a, None, None, 1000)
            process.assert_not_called()


if __name__ == "__main__":
    unittest.main()
