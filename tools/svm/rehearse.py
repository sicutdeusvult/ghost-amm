#!/usr/bin/env python3
"""Exercise the pinned release ELF and SPR pool in memory. No RPC or wallet."""
import argparse
import json
import re
from base64 import b64decode
from hashlib import sha256
from pathlib import Path

from solders.account import Account
from solders.compute_budget import set_compute_unit_limit
from solders.instruction import AccountMeta, Instruction
from solders.keypair import Keypair
from solders.litesvm import LiteSVM
from solders.message import MessageV1
from solders.pubkey import Pubkey
from solders.system_program import CreateAccountParams, create_account
from solders.transaction import Transaction, VersionedTransaction
from solders.transaction_metadata import FailedTransactionMetadata
from solders.transaction_status import InstructionErrorCustom, TransactionErrorInstructionError

GHOST = Pubkey.from_string("DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp")
POOL = Pubkey.from_string("ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW")
TOKEN = Pubkey.from_string("TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA")
SYSTEM = Pubkey.default()
GHOST_SHA = "a4f1387c6364806454d7d2c6eb2044e10693f0e4c4beafa50c830481f162beee"
POOL_SHA = "dc68dd2793403f3aa23102cfbaba580eb612def73c05685a7ef99787d08030a2"
# Explicit selection only. A change to either image requires a new review.
ROTATED = "mainnet-484623741"
POOL_PROFILES = {
    "spr-0.10": (634120, POOL_SHA),
    "mainnet-482586541": (590720, "1d9e89c90eace62ab44137ba93e0d672c57495403b86353eaf25818be950bcb4"),
    ROTATED: (592264, "a66756a1d13af2707d76ad017fec67b9ef2e3ee0f31be3d2485e8acaff2a7f3b"),
}
FIXTURE_SHA = "94cbe5a96452b414d87327db332d7c09539a7318896ba75bece6ab346090925b"
ROTATED_FIXTURE_SHA = "69a85f4db129846f23efd273ea9c56a4ab8287ba98feba2f854066149c9cf4e7"
ROTATED_PROOF_SHA = "13608777849977aefbaa2ccab0ac1e520621c18516d9fbc844419d2a3d9aa03c"
SUPPLY = 10**15
SOL_DEPOSIT, SOL_EXIT, SPL_DEPOSIT = 1_000_000_000, 200_000_000, 5_000_000_000_000
POOL_CALL = f"Program {POOL} invoke [2]"
BUDGET = set_compute_unit_limit(1_400_000)


def pool_pda(*seeds):
    return Pubkey.find_program_address(seeds, POOL)[0]


def synthetic(seed):
    # Public reproducible test identities. Never load a real signer.
    return Keypair.from_seed(bytes([seed]) * 32)


CONFIG = pool_pda(b"protocol_config")
RING, BUMP = Pubkey.find_program_address([b"ring_auth"], GHOST)
TREE = pool_pda(b"tree", bytes(2))
CUSTODY = pool_pda(b"sol_interface", bytes(1))
AUTH = pool_pda(b"cpi_authority")
USER = synthetic(43).pubkey()
MINT = synthetic(44).pubkey()
TOKENS = synthetic(46).pubkey()
VAULT = pool_pda(b"spl_asset_vault", bytes(MINT))
MARKET, MARKET_BUMP = Pubkey.find_program_address([b"ghost-v49-market", bytes(MINT)], GHOST)


class CheckFailed(Exception):
    pass


def check(ok, label):
    if not ok:
        raise CheckFailed(label)


def le(n, size=8):
    return n.to_bytes(size, "little")


def ro(key):
    return AccountMeta(key, False, False)


def rw(key):
    return AccountMeta(key, False, True)


def sign(key):
    return AccountMeta(key, True, True)


def load(path, maximum, digest):
    check(path.is_file() and path.stat().st_size <= maximum, "File missing or oversized")
    data = path.read_bytes()
    check(digest is None or sha256(data).hexdigest() == digest, f"Unexpected SHA-256 for {path.name}")
    return data


def inputs(orders, roots, custom, expected_digest=FIXTURE_SHA):
    """Allow only the five public, unsigned GHOST instructions for this test."""
    wire = load(orders, 64_000, None)
    root_bytes = load(roots, 1_024, None)
    if not custom:
        check(sha256(wire + root_bytes).hexdigest() == expected_digest, "Unexpected reference fixture hash")
    rows, expected = json.loads(wire), json.loads(root_bytes)
    check(isinstance(rows, list) and len(rows) == 5, "Expected five instructions")
    check(isinstance(expected, list) and len(expected) == 5 and
          all(isinstance(s, str) and re.fullmatch("[0-9a-f]{64}", s) for s in expected),
          "Expected five tree roots")
    decoded = []
    for i, row in enumerate(rows):
        check(set(row) == {"programId", "data", "accounts"} and row["programId"] == str(GHOST),
              "Unexpected instruction fields or program")
        prefix = (2, 18) if i in (0, 3) else (3, 19)
        raw = b64decode(row["data"], validate=True)
        check(raw[:2] == bytes(prefix) and len(raw) <= 1232, "Unexpected GHOST selector")
        keys = []
        for m in row["accounts"]:
            check(set(m) == {"pubkey", "isSigner", "isWritable"} and
                  type(m["isSigner"]) is bool and type(m["isWritable"]) is bool, "Invalid account meta")
            keys.append(AccountMeta(Pubkey.from_string(m["pubkey"]), m["isSigner"], m["isWritable"]))
        check(4 <= len(keys) <= 32 and {k.pubkey for k in keys if k.is_signer} == {USER},
              "Expected only synthetic user signature")
        check({TREE, POOL, RING}.issubset({k.pubkey for k in keys}), "Wrong program accounts")
        decoded.append(Instruction(GHOST, raw, keys))
    return decoded, [bytes.fromhex(root) for root in expected]


class Trial:
    def __init__(self, programs):
        self.vm = vm = LiteSVM()
        # Fix placement before the separate model's fills at slots 100 and 140.
        vm.warp_to_slot(80)
        check(vm.get_clock().slot == 80, "Unexpected initial slot")
        check(vm.get_sigverify(), "Signature verification disabled")
        for address, binary in programs:
            vm.add_program(address, binary)
            check(vm.get_account(address).executable, "ELF not loaded")
        self.payer, self.gov = synthetic(43), synthetic(45)
        for key in (self.payer, self.gov):
            result = vm.airdrop(key.pubkey(), 10**13)
            check(not isinstance(result, FailedTransactionMetadata), "Local funding failed")
        # Genesis fixture using the SPR 0.10.0 ProtocolConfig layout. All
        # permissionless flags are off. Tree creation starts with ID zero.
        gov = bytes(self.gov.pubkey())
        cfg = bytes([3]) + gov * 2 + bytes([203]) * 32 + gov + bytes([204]) * 32 + bytes(5)
        rent = vm.minimum_balance_for_rent_exemption
        vm.set_account(CONFIG, Account(rent(166), cfg, POOL))
        for address in (CUSTODY, AUTH):
            vm.set_account(address, Account(rent(0), b"", SYSTEM))

    def send(self, label, *instructions, signer=None, other=(), reject=None, evidence=(), v1=False):
        vm = self.vm
        signer = signer or self.payer
        # A fresh blockhash lets the program itself reject duplicate spends.
        # Synthetic signatures stay inside LiteSVM.
        vm.expire_blockhash()
        if v1:
            msg = MessageV1.try_compile(signer.pubkey(), instructions, vm.latest_blockhash())
            tx = VersionedTransaction(msg, [signer, *other])
        else:
            tx = Transaction.new_signed_with_payer(
                instructions, signer.pubkey(), [signer, *other], vm.latest_blockhash())
        size = len(bytes(tx))
        check(size <= (4096 if v1 else 1232), f"{label} exceeds transaction size")
        result = vm.send_transaction(tx)
        failed = isinstance(result, FailedTransactionMetadata)
        meta = result.meta() if failed else result
        if failed:
            err = result.err()
            check(reject is not None and isinstance(err, TransactionErrorInstructionError)
                  and isinstance(err.err, InstructionErrorCustom) and err.err.code == reject
                  and err.index == len(instructions) - 1, f"{label} unexpected error {err}")
        else:
            check(reject is None, label + " unexpectedly succeeded")
        for phrase in evidence:
            check(any(phrase in line for line in meta.logs()), label + " missing runtime evidence")
        status = f"rejected ({reject})" if failed else "ok"
        print(label, status, size, "bytes", meta.compute_units_consumed(), "CU")
        return meta

    def ring_is(self, active):
        ring = self.vm.get_account(RING)
        expected = bytes([4]) + bytes(32) + bytes(GHOST) + bytes([0, 0, int(active), BUMP])
        check(ring.owner == POOL and ring.data == expected, "Unexpected ring account")

    def initialize(self):
        register = Instruction(GHOST, bytes([1]), [sign(USER), ro(CONFIG), rw(RING), ro(SYSTEM), ro(POOL)])
        self.send("Register via CPI", register, evidence=(POOL_CALL, "GHOST_V49_RING_REGISTERED"))
        self.ring_is(False)
        self.send("Non-governance activation", activation(USER), reject=7003)
        self.ring_is(False)
        # spr-interface 0.10.0 defaults for the input queue, tree height and fees.
        params = bytes([2, 0, 0]) + le(499900) + le(4999) + le(40, 4) + le(5000) + le(5000) + le(88)
        create = Instruction(POOL, params,
                             [sign(USER), sign(self.gov.pubkey()), rw(CONFIG), rw(TREE), ro(SYSTEM)])
        for step in range(1, 5):
            self.send(f"Tree step {step}", create, other=(self.gov,))
        tree = self.vm.get_account(TREE)
        check(tree.owner == POOL and len(tree.data) == 40080 and tree.data[:2] == b"\x01\x01"
              and tree.data[72:80] == bytes(8), "Tree not initialized")

    def activate(self):
        self.send("Local governance activation", activation(self.gov.pubkey()), signer=self.gov)
        self.ring_is(True)

    def market(self):
        def allocate(key, size):
            return create_account(CreateAccountParams(
                from_pubkey=USER, to_pubkey=key, lamports=self.vm.minimum_balance_for_rent_exemption(size),
                space=size, owner=TOKEN))

        vm = self.vm
        self.send("Issue synthetic SPL supply",
                  allocate(MINT, 82), Instruction(TOKEN, bytes([20, 6]) + bytes(USER) + bytes(1), [rw(MINT)]),
                  allocate(TOKENS, 165), Instruction(TOKEN, bytes([18]) + bytes(USER), [rw(TOKENS), ro(MINT)]),
                  Instruction(TOKEN, bytes([7]) + le(SUPPLY), [rw(MINT), rw(TOKENS), sign(USER)]),
                  other=(synthetic(44), synthetic(46)))
        before = vm.get_account(MINT)
        check(before.data[:45] == le(1, 4) + bytes(USER) + le(SUPPLY) + bytes([6]), "SPL setup")
        check(self.amount(TOKENS) == SUPPLY, "SPL supply")
        # Placeholder fields. This market remains at version zero, unopened.
        anchors = b"".join(le(i, 32) for i in [1, 2, 3, 4])

        def market_ix(tier):
            raw = bytes([4]) + le(tier, 2) + anchors + bytes([4, 4, 0]) + b"ECHOECHO"
            return Instruction(GHOST, raw, [rw(MARKET), sign(USER), rw(MINT), ro(TOKEN), ro(SYSTEM)])

        self.send("Unsupported tier", market_ix(250), reject=7410)
        check(vm.get_account(MARKET) is None and vm.get_account(MINT) == before, "Rejected tier mutated state")
        self.send("Create unopened market", market_ix(300),
                  evidence=(f"Program {TOKEN} invoke [2]", "GHOST_V49_MARKET_CREATED fee_bps=300"))
        created = vm.get_account(MARKET)
        data = created.data
        check(created.owner == GHOST and len(data) == 1008 and data[:8] == b"GHOSTMK5", "Market account")
        check(data[168:176] == le(300) and data[264:280] == bytes(16) and data[280:376] == anchors[32:],
              "Market state")
        check(data[696] == MARKET_BUMP and data[700:764] == bytes(USER) + bytes(MINT)
              and data[796:800] == b"ECHO", "Market identity")
        check(vm.get_account(MINT).data[:4] == bytes(4), "Mint authority retained")
        self.send("Duplicate market", market_ix(300), reject=7414)
        check(vm.get_account(MARKET) == created, "Duplicate mutated market")
        counter = pool_pda(b"spl_asset_counter")
        registry = pool_pda(b"spl_asset_registry", bytes(MINT))
        owner = self.gov.pubkey()
        self.send("Create asset counter", Instruction(POOL, bytes([6]),
                  [sign(owner), ro(CONFIG), rw(counter), ro(SYSTEM)]), signer=self.gov)
        self.send("Register SPL asset", Instruction(POOL, bytes([7]), [
            sign(owner), ro(CONFIG), rw(counter), rw(registry), ro(MINT), rw(VAULT), ro(SYSTEM), ro(TOKEN)
        ]), signer=self.gov)
        check(vm.get_account(registry).data == le(5) + bytes(MINT) + le(2), "Wrong asset registration")
        check(vm.get_account(VAULT).data[:64] == bytes(MINT) + bytes(AUTH), "Wrong asset vault")
        return created

    def amount(self, address):
        account = self.vm.get_account(address)
        check(account.owner == TOKEN and account.data[:32] == bytes(MINT), "Wrong SPL account")
        return int.from_bytes(account.data[64:72], "little")

    def unchanged_on_failure(self, label, *instructions, reject, v1=False):
        writable = {k.pubkey for ix in instructions for k in ix.accounts if k.is_writable}
        before = {key: self.vm.get_account(key) for key in writable if key != USER}
        funds = self.vm.get_balance(USER)
        meta = self.send(label, *instructions, reject=reject, v1=v1, evidence=(POOL_CALL,))
        check(self.vm.get_balance(USER) + meta.fee() == funds, label + " payer mismatch")
        check(all(self.vm.get_account(key) == account for key, account in before.items()),
              label + " failed to roll back")

    def verify_tree(self, cursor, count, root):
        # spr-tree 0.10.0 UtxoTreeLayout starts at byte 72.
        data = self.vm.get_account(TREE).data
        check(data[72:114] == le(count) + root + le(cursor, 2), "Tree leaf count, root or cursor mismatch")
        check(data[114:118] == le(cursor + 1, 2) + le(500, 2), "Unexpected root history length")
        offset = 72 + 56 + 32 * 32 + cursor * 32
        check(data[offset:offset + 32] == root, "Root history mismatch")

    def sequence(self, orders, roots):
        self.unchanged_on_failure("Deposit before activation", BUDGET, orders[0], reject=7059)
        self.ring_is(False)
        self.activate()
        baseline = self.vm.get_balance(CUSTODY)
        labels = ["SOL deposit", "Buy order note", "SOL exit", "SPL deposit", "Sell order note"]
        for i, ix in enumerate(orders):
            self.vm.warp_to_slot(self.vm.get_clock().slot + 1)
            if i in (1, 2, 4):
                # The SPR 0.10.0 single-input, single-tree encoding ends with
                # proof[192], count[1], input[33], count[1], context[4].
                damaged = bytearray(ix.data)
                check(len(damaged) > 231 and damaged[-39] == damaged[-5] == 1, "Unexpected proof framing")
                damaged[-39 - 192 + 121] ^= 1
                bad = Instruction(GHOST, bytes(damaged), ix.accounts)
                self.unchanged_on_failure(labels[i] + " damaged proof", BUDGET, bad, reject=7008)
            before = self.vm.get_balance(USER)
            meta = self.send(labels[i], BUDGET, ix, evidence=(POOL_CALL,))
            # The tree fee is 5,000 lamports on spends. Deposits pay no tree fee.
            net = [-SOL_DEPOSIT, -5000, SOL_EXIT - 5000, 0, -5000][i]
            check(self.vm.get_balance(USER) + meta.fee() == before + net, "User SOL balance mismatch")
            self.verify_tree(i + 1, [1, 3, 4, 5, 7][i], roots[i])
            expected_sol = baseline + SOL_DEPOSIT - (SOL_EXIT if i >= 2 else 0)
            expected_spl = SPL_DEPOSIT if i >= 3 else 0
            check(self.vm.get_balance(CUSTODY) == expected_sol, "SOL custody mismatch")
            check(self.amount(VAULT) == expected_spl and self.amount(TOKENS) == SUPPLY - expected_spl,
                  "SPL custody mismatch")
            if i in (1, 2, 4):
                self.unchanged_on_failure(labels[i] + " replay", BUDGET, ix, reject=7043)

    def atomic(self, orders, roots):
        self.activate()
        deposit, order = orders[:2]
        baseline = self.vm.get_balance(CUSTODY)
        self.unchanged_on_failure("Atomic rollback on duplicate spend", deposit, order, order,
                                  reject=7043, v1=True)
        self.send("Atomic deposit and order", deposit, order, v1=True, evidence=(POOL_CALL,))
        # Both appends are in one slot, so the final root occupies entry 1.
        self.verify_tree(1, 3, roots[1])
        check(self.vm.get_balance(CUSTODY) == baseline + SOL_DEPOSIT, "Atomic SOL custody mismatch")

    def rotation(self, orders, roots):
        """Only on a fresh v1.1 ledger. The original deposit is valid but its old spend must fail."""
        deposit, order = orders[:2]
        self.unchanged_on_failure("Deposit before activation", BUDGET, deposit, reject=7059)
        self.ring_is(False)
        self.activate()
        baseline = self.vm.get_balance(CUSTODY)
        self.unchanged_on_failure("Old proof atomic rollback", deposit, order, reject=7008, v1=True)
        self.send("Original SOL deposit", BUDGET, deposit, evidence=(POOL_CALL,))
        # Check the matching old root without the extra deadline test in Run.verify_tree.
        Trial.verify_tree(self, 1, 1, roots[0])
        self.unchanged_on_failure("Old proof rejected after rotation", BUDGET, order, reject=7008)
        check(self.vm.get_balance(CUSTODY) == baseline + SOL_DEPOSIT, "Rotation custody mismatch")

    def stages(self):
        vm = self.vm
        payload = bytes(range(256)) * 4
        digest = sha256(payload).digest()
        stage, _ = Pubkey.find_program_address([b"ghost-v49-stage", bytes(USER), digest], GHOST)

        def start():
            expiry = vm.get_clock().slot + 12
            raw = bytes([5]) + digest + le(expiry) + le(len(payload), 2) + payload[:512]
            self.send("Begin stage", Instruction(GHOST, raw, [sign(USER), rw(stage), ro(SYSTEM)]))
            return expiry

        def append(offset):
            raw = bytes([6]) + digest + le(offset, 2) + payload[512:]
            return Instruction(GHOST, raw, [sign(USER), rw(stage)])

        def cancel(staged):
            balance = vm.get_balance(USER)
            ix = Instruction(GHOST, bytes([7]) + digest, [sign(USER), rw(stage)])
            meta = self.send("Cancel stage", ix, evidence=("GHOST_V49_RENT_RETURNED",))
            check(vm.get_account(stage) is None, "Stage still open")
            check(vm.get_balance(USER) + meta.fee() == balance + staged.lamports, "Stage rent mismatch")

        expiry = start()
        partial = vm.get_account(stage)
        check(partial.owner == GHOST and partial.data[:8] == b"GHOSTST5"
              and partial.data[84:596] == payload[:512], "Partial stage mismatch")
        self.send("Wrong offset", append(511), reject=7423)
        check(vm.get_account(stage) == partial, "Offset rejection mutated stage")
        vm.warp_to_slot(expiry + 1)
        self.send("Expired write", append(512), reject=7423)
        check(vm.get_account(stage) == partial, "Expired write mutated stage")
        cancel(partial)
        start()
        self.send("Append to new stage", append(512))
        staged = vm.get_account(stage)
        check(staged.data[84:] == payload and staged.data[80:84] == le(len(payload), 2) * 2, "Stage mismatch")
        cancel(staged)


def activation(key):
    return Instruction(POOL, bytes([11, 1, 0]), [sign(key), ro(CONFIG), rw(RING)])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--ghost", required=True, type=Path)
    parser.add_argument("--pool", required=True, type=Path)
    parser.add_argument("--pool-profile", choices=POOL_PROFILES, default="spr-0.10",
                        help="Expected pool image for offline execution (default: spr-0.10)")
    parser.add_argument("--orders", type=Path)
    parser.add_argument("--roots", type=Path)
    parser.add_argument("--custom-fixture", action="store_true", help="Exercise a regenerated synthetic fixture")
    args = parser.parse_args()
    if bool(args.orders) != bool(args.roots) or (args.custom_fixture and not args.orders):
        parser.error("--orders and --roots must be supplied together")
    rotated = args.pool_profile == ROTATED
    if rotated and args.custom_fixture:
        parser.error("Use the pinned v1.1 fixture for the rotated profile")
    try:
        expected = POOL_PROFILES[args.pool_profile]
        programs = [(GHOST, load(args.ghost, 94840, GHOST_SHA)), (POOL, load(args.pool, *expected))]
        pin = ROTATED_FIXTURE_SHA if rotated else FIXTURE_SHA
        fixture = inputs(args.orders, args.roots, args.custom_fixture, pin) if args.orders else None
        print("Offline LiteSVM rehearsal using synthetic signers")
        print(f"Pool profile {args.pool_profile}  SHA-256 {expected[1]}")
        trial = Trial(programs)
        trial.initialize()
        created = trial.market()
        if fixture:
            print("Regenerated fixture" if args.custom_fixture else "Pinned reference fixture")
            trial.sequence(*fixture)
        else:
            trial.activate()
            print("No order fixture supplied. Skipping order, withdrawal and atomic checks.")
        trial.stages()
        check(trial.vm.get_account(MARKET) == created, "Market changed after creation")
        if fixture:
            print("Fresh VM for atomic version 1 transactions")
            other = Trial(programs)
            other.initialize()
            other.atomic(*fixture)
        if rotated:
            print("Fresh VM for pre-rotation negative controls")
            saved = Path(__file__).resolve().parent / "fixtures"
            previous = Trial(programs)
            previous.initialize()
            previous.rotation(*inputs(saved / "orders.json", saved / "roots.json", False))
            print("Fresh VM for ECHO creation and funding")
            from launch import launch
            creation = Trial(programs)
            creation.initialize()
            launch(creation)
        print("PASS local only. No market opening, fill, proof-based refund or mainnet transaction.")
    except CheckFailed as exc:
        parser.exit(1, f"Stopped. {exc}\n")
    except (ValueError, KeyError, TypeError, OSError, AttributeError, OverflowError):
        parser.exit(1, "Stopped. Invalid fixture or unreadable local input.\n")


if __name__ == "__main__":
    main()
