import sys
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import rent


class RentTests(unittest.TestCase):
    def test_exact_loader_sizes_and_one_tree(self):
        requests = []

        def rate(size):
            return 500 + 7 * size

        def rpc(method, args):
            if method == "getGenesisHash":
                self.assertEqual(args, [])
                return rent.chain.GENESIS
            self.assertEqual(method, "getMinimumBalanceForRentExemption")
            self.assertEqual(args[1:], [{"commitment": "finalized"}])
            requests.append(args[0])
            return rate(args[0])

        with patch.object(rent.chain, "rpc", side_effect=rpc):
            report = rent.quote(600000, 90000)
        persistent = [166, 16, 69, 36, 36, 600045, 90045]
        self.assertCountEqual(requests, set(persistent + [600037, 90037, 40080, 11]))
        self.assertCountEqual(report["persistent_lamports"].values(), map(rate, persistent))
        self.assertEqual(report["temporary_buffer_lamports"], {"pool": rate(600037), "ghost": rate(90037)})
        self.assertEqual(set(report["profiles"]), {"1000", "499900"})
        self.assertEqual(report["selected_queue"], 1000)
        self.assertEqual(report["selected_persistent_sol"], report["profiles"]["1000"]["persistent_subtotal_sol"])
        with patch.object(rent.chain, "rpc", side_effect=rpc):
            comparison = rent.quote(600000, 90000, 499900)
        self.assertEqual(comparison["selected_queue"], 499900)
        self.assertEqual(comparison["selected_persistent_sol"], report["profiles"]["499900"]["persistent_subtotal_sol"])
        for batch, capital in ((1000, 3000 * rate(11)), (499900, 1499700 * rate(11))):
            profile = report["profiles"][str(batch)]
            self.assertEqual(profile["tree_working_capital_lamports"], capital)
            self.assertEqual(profile["tree_lamports"], capital + rate(40080))
            total = sum(map(rate, persistent)) + capital + rate(40080)
            self.assertEqual(profile["persistent_subtotal_lamports"], total)
            self.assertEqual(profile["persistent_subtotal_sol"].replace(".", ""), str(total).zfill(10))

    def test_reject_invalid_lengths_without_network_access(self):
        with patch.object(rent.chain, "rpc") as rpc:
            with self.assertRaisesRegex(ValueError, "queue"):
                rent.quote(600000, 90000, 1001)
            for bad in (0, -1, True, 128.0, "256", 10 * 1024**2 - 44):
                with self.assertRaises(ValueError):
                    rent.quote(bad, 100000)
                with self.assertRaises(ValueError):
                    rent.quote(500000, bad)
            rpc.assert_not_called()

    def test_require_mainnet_before_pricing(self):
        with patch.object(rent.chain, "rpc", return_value="devnet") as rpc:
            with self.assertRaisesRegex(ValueError, "mainnet"):
                rent.quote(600000, 90000)
            rpc.assert_called_once_with("getGenesisHash", [])

    def test_reject_invalid_rent(self):
        for bad in (None, 0, False, True, "1000", 1.0, -100, 2**64):
            with patch.object(rent.chain, "rpc", side_effect=[rent.chain.GENESIS, bad]):
                with self.assertRaisesRegex(ValueError, "rent response"):
                    rent.quote(600000, 90000)


if __name__ == "__main__":
    unittest.main()
