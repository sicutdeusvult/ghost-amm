#!/usr/bin/env python3
"""Check the GHOST display IDL against the Rust interface and independent byte fixtures."""
import re
from struct import pack
import unittest

from ring_idl import ACCOUNTS, IDL, INSTRUCTIONS, ROOT, TYPES, account, instruction, width


class RingInterface(unittest.TestCase):
    def test_program(self):
        self.assertEqual(IDL["address"], "DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp")
        self.assertEqual(IDL["metadata"]["spec"], "0.1.0")
        self.assertEqual(len(INSTRUCTIONS), len(IDL["instructions"]))
        self.assertEqual(len(ACCOUNTS), len(IDL["accounts"]))
        self.assertEqual(ACCOUNTS, {b"GHOSTMK5": "Market", b"GHOSTST5": "Stage"})
        sizes = {k: len(k) + sum(width(a["type"]) for a in v["args"])
                 for k, v in INSTRUCTIONS.items()}
        expected = {1: 1, 2: 2, 3: 2, 4: 134, 5: 43, 6: 35, 7: 33,
                    8: 466, 9: 105, 24: 690, 25: 329}
        self.assertEqual(sizes, {bytes([k]): v for k, v in expected.items()})
        self.assertEqual(len(IDL["errors"]), 35)

    def test_source(self):
        sources = [ROOT / "engine/program/src/lib.rs", ROOT / "deployments/mainnet/program/src/lib.rs"]
        if not any(path.exists() for path in sources):
            self.skipTest("Run inside the source repository to check Rust interface parity")
        for path in sources:
            if not path.exists():
                continue
            with self.subTest(path=path):
                rust = path.read_text()
                body = rust.split("pub fn process_instruction", 1)[1]
                tags = re.findall(r"^\s*([0-9|]+)\s*=>", body, re.M)
                self.assertEqual({bytes([int(n)]) for t in tags for n in t.split("|")}, set(INSTRUCTIONS))
                self.assertEqual({e["code"] for e in IDL["errors"]},
                                 set(map(int, re.findall(r"\b74\d\d\b", rust))))
                for magic in ACCOUNTS:
                    self.assertIn('b"' + magic.decode() + '"', rust)
                for name, value in (("PLEN", 1008), ("ST_HEADER", 84), ("ST_MAX", 2048), ("ST_CHUNK", 900)):
                    self.assertIn(f"const {name}:usize={value};", rust)
                starts = {"marketLimbs": "CONFIG", "stateHash": "STATE", "reserveNotes": "ANCHORS",
                          "keyCommitment": "KEY", "encryptedCheckpoint": "CIPHER", "lastSlot": "SLOT",
                          "createdSlot": "CREATED", "openedSlot": "OPENED", "graduatedSlot": "GRADUATED",
                          "nameLength": "LENGTHS", "nameBytes": "NAME", "symbolBytes": "SYMBOL", "linkBytes": "LINK"}
                offset = 8
                for field in TYPES["Market"]:
                    name = field["name"]
                    const = starts.get(name, name.upper())
                    if name in starts or name in ("version", "phase", "nonce", "bump", "creator", "mint"):
                        self.assertIn(f"const P_{const}:usize={offset};", rust)
                    offset += width(field["type"])
                self.assertEqual(offset, 1008)

    def test_account_flags(self):
        def flags(tag):
            return [(a["name"], a.get("writable", False), a.get("signer", False))
                    for a in INSTRUCTIONS[bytes([tag])]["accounts"]]
        self.assertEqual(flags(4)[:3], [("market", True, False), ("creator", True, True), ("mint", True, False)])
        self.assertEqual(flags(5)[:2], [("owner", True, True), ("stage", True, False)])
        self.assertEqual(flags(6), flags(7))
        self.assertEqual(flags(1)[2], ("ringAuthority", True, False))
        self.assertEqual(flags(2)[:3], [("outputTree", True, False), ("depositor", True, True),
                                        ("ringAuthority", False, False)])
        self.assertEqual(flags(3)[0], ("payer", True, True))
        for tag in (8, 24):
            self.assertEqual(flags(tag), [("market", True, False)] + flags(3))
        for tag in (9, 25):
            self.assertEqual(flags(tag), flags(3))

    def test_plain_and_create(self):
        self.assertEqual(instruction(bytes([1]))["instruction"], "registerRing")
        for tag, pool in ((2, 18), (3, 19)):
            self.assertEqual(instruction(bytes([tag, pool, 99]))["args"]["poolBody"], "63")
        raw = pack("<BH", 4, 300) + bytes(range(128)) + bytes([2, 3, 1]) + "éG42/".encode()
        values = instruction(raw)["args"]
        self.assertEqual((values["feeBps"], values["name"], values["symbol"], values["link"]), (300, "é", "G42", "/"))
        self.assertEqual(values["supplyNote"], bytes(range(64, 96)).hex())
        for data in (raw[:-1], raw + bytes(1), raw.replace(b"G42", b"g42"), b"", bytes([10]),
                     bytes([1, 0]), bytes([2, 19, 1]), bytes([3, 19])):
            self.assertRaises(ValueError, instruction, data)

    def test_stages(self):
        digest = bytes(range(32))
        begin = bytes([5]) + digest + pack("<QH", 600, 2048)
        write = bytes([6]) + digest + pack("<H", 900)
        cancel = bytes([7]) + digest
        self.assertEqual(instruction(begin)["args"]["initialBytes"], "")
        self.assertEqual(instruction(begin + bytes(900))["args"]["payloadLength"], 2048)
        self.assertEqual(instruction(write + bytes(900))["args"]["offset"], 900)
        self.assertEqual(instruction(cancel)["args"]["digest"], digest.hex())
        stage = b"GHOSTST5" + bytes(32) + digest + pack("<QHH", 600, 3, 257) + b"abc" + bytes(254)
        self.assertEqual(account(stage)["fields"]["writtenBytes"], b"abc".hex())
        self.assertRaises(ValueError, account, stage[:-1])
        for data in (begin + bytes(901), write, write + bytes(901), cancel + bytes(1)):
            self.assertRaises(ValueError, instruction, data)

    def test_proof_envelopes(self):
        fresh = bytes(32) + pack("<BQQ", 1, 42, 74) + bytes(32 + 224 + 128)
        refund = bytes(32) + pack("<Q", 42) + bytes(32)
        proof = bytes(range(256))
        for tag, header in ((8, fresh), (9, refund)):
            staged = bytes([tag]) + bytes(32) + header
            inline = bytes([tag + 16]) + header + proof
            self.assertEqual(instruction(staged)["args"]["firstSlot"], 42)
            fields = instruction(inline + b"abc")["args"]
            self.assertEqual((fields["firstSlot"], fields["proof"], fields["poolBody"]), (42, proof.hex(), b"abc".hex()))
            for data in (staged[:-1], staged + bytes(1), inline, inline + bytes(1793)):
                self.assertRaises(ValueError, instruction, data)

    def test_market(self):
        data = bytearray(1008)
        data[:8] = b"GHOSTMK5"
        data[168:176] = pack("<Q", 400)
        data[697:700] = bytes([4, 1, 0])
        data[764:768] = b"Test"
        data[796] = ord("T")
        values = account(bytes(data))["fields"]
        self.assertEqual((values["name"], values["symbol"], values["feeBps"]), ("Test", "T", 400))
        self.assertRaises(ValueError, account, bytes(data[:-1]))
        self.assertRaises(ValueError, account, bytes(1008))


if __name__ == "__main__":
    unittest.main()
