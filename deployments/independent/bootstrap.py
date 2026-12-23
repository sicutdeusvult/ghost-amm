#!/usr/bin/env python3
"""Unsigned pool instructions and a disposable, loopback-only governance rehearsal."""

import argparse
import json
import os
import subprocess
import sys
import tempfile
from base64 import b64decode
from dataclasses import dataclass, replace
from hashlib import sha256
from pathlib import Path

from solders.hash import Hash
from solders.instruction import AccountMeta, Instruction
from solders.keypair import Keypair
from solders.pubkey import Pubkey
from solders.system_program import CreateAccountParams, TransferParams, create_account, transfer
from solders.transaction import Transaction

SVM = Path(__file__).resolve().parents[2] / "tools/svm"
sys.path.insert(0, str(SVM))
import validator
from rehearse import (BUDGET, GHOST, POOL, SOL_DEPOSIT, SPL_DEPOSIT, SYSTEM, TOKEN,
                      check, le, load, ro, rw, sign)
from validator import LOADER, PORT, wait_for

TREE_STEPS, TREE_BYTES = 4, 40080
DEFAULT_QUEUE = 1_000
BATCHES = (DEFAULT_QUEUE, 499_900)
ORDERS_SHA = "41d91927f085d2f406459b1305309397e724981407a297d67fbbb3bb82f22f7c"


def tree_capital(rent, batch=DEFAULT_QUEUE):
    # spr-interface::state::tree_creation_lamports reserves three batches.
    check(type(batch) is int and batch in BATCHES, "Unsupported input queue size")
    return rent(TREE_BYTES) + 3 * batch * rent(11)


def pda(program, *seeds):
    return Pubkey.find_program_address(seeds, program)[0]


class Addresses:
    def __init__(self, pool: Pubkey, ghost: Pubkey):
        reserved = {POOL, GHOST, SYSTEM, LOADER, TOKEN}
        check(pool != ghost and not {pool, ghost} & reserved, "Require distinct, new program IDs")
        self.pool, self.ghost = pool, ghost
        self.program_data = pda(LOADER, bytes(pool))
        self.config = pda(pool, b"protocol_config")
        self.tree = pda(pool, b"tree", le(0, 2))
        self.ring, self.bump = Pubkey.find_program_address([b"ring_auth"], ghost)
        self.custody = pda(pool, b"sol_interface", b"\x00")
        self.cpi = pda(pool, b"cpi_authority")
        self.counter = pda(pool, b"spl_asset_counter")


@dataclass(frozen=True)
class Roles:
    protocol: Pubkey
    tree: Pubkey
    forester: Pubkey
    activation: Pubkey
    fee: Pubkey

    def __post_init__(self):
        check(all(isinstance(key, Pubkey) and key != SYSTEM for key in vars(self).values()),
              "Missing governance authority")

    def config_bytes(self, next_tree):
        # The in-account layout groups the keys before the three permission flags.
        return (b"\x03" + bytes(self.protocol) + bytes(self.tree) + bytes(self.forester)
                + bytes(self.activation) + bytes(self.fee) + bytes(3) + le(next_tree, 2))


def readonly_signer(key):
    return AccountMeta(key, True, False)


def initialize(a, payer, upgrade, roles):
    # CreateProtocolConfigData interleaves keys and flags, unlike ProtocolConfig.
    data = (b"\x00" + bytes(roles.protocol) + bytes(roles.tree) + bytes(1)
            + bytes(roles.forester) + bytes(roles.activation) + bytes(2) + bytes(roles.fee))
    return Instruction(a.pool, data, [sign(payer), readonly_signer(upgrade), rw(a.config),
                                      ro(SYSTEM), ro(a.pool), ro(a.program_data)])


def create_tree(a, payer, tree_authority, batch=DEFAULT_QUEUE):
    # v1.1.0 tree 0, 100 proof batches, default height and reimbursements.
    check(type(batch) is int and batch in BATCHES, "Unsupported input queue size")
    data = (b"\x02" + le(0, 2) + le(batch) + le(batch // 100) + le(40, 4)
            + le(5000) + le(5000) + le(88))
    return Instruction(a.pool, data, [sign(payer), readonly_signer(tree_authority),
                                      rw(a.config), rw(a.tree), ro(SYSTEM)])


def counter(a, protocol_authority):
    return Instruction(a.pool, b"\x06", [sign(protocol_authority), ro(a.config),
                                        rw(a.counter), ro(SYSTEM)])


def register(a, payer):
    # Only the rent payer signs the candidate ring's CPI.
    return Instruction(a.ghost, b"\x01", [sign(payer), ro(a.config), rw(a.ring), ro(SYSTEM), ro(a.pool)])


def activation(a, authority, active: bool):
    check(type(active) is bool, "Expected explicit activation flag")
    # Call SPP directly. The independent authority-transact rail stays off.
    return Instruction(a.pool, bytes((11, active, 0)),
                       [readonly_signer(authority), ro(a.config), rw(a.ring)])


def rotate(a, protocol_authority, next_activation):
    return Instruction(a.pool, b"\x01\x03" + bytes(next_activation),
                       [readonly_signer(protocol_authority), rw(a.config)])


def deposit(a, payer, asset=None):
    """Reuse only synthetic encrypted deposit bodies. Derive every destination anew."""
    rows = json.loads(load(SVM / "fixtures/v11/orders.json", 64000, ORDERS_SHA))
    metas = [rw(a.tree), sign(payer), ro(a.ring), ro(a.pool)]
    if asset is None:
        data = b64decode(rows[0]["data"], validate=True)
        metas.extend([ro(SYSTEM), rw(a.custody)])
    else:
        mint, source = asset
        vault, bump = Pubkey.find_program_address([b"spl_asset_vault", bytes(mint)], a.pool)
        original = b64decode(rows[3]["data"], validate=True)
        check(original[:5] == b"\x02\x12\x01\x01\xff", "Unexpected vault bump offset")
        data = original[:4] + bytes([bump]) + original[5:]
        metas.extend([ro(TOKEN), ro(mint), rw(source), rw(vault)])
    return Instruction(a.ghost, data, metas)


class Ledger(validator.LocalLedger):
    """Keep the rehearsal RPC and receipt checks. Accept only fresh independent state."""

    def __init__(self, process, ledger, programs, a):
        self.process, self.verified, self.last = process, False, None
        self.receipts, self.errors = [], {}
        wait_for(self.ready, "validator startup", 90)
        check(self.rpc("getVersion")["solana-core"] == "4.3.2", "Unexpected validator release")
        self.genesis = self.rpc("getGenesisHash")
        expected = Hash.from_bytes(sha256((ledger / "genesis.bin").read_bytes()).digest())
        check(self.genesis == str(expected), "Wrong validator genesis")
        for program, image, upgrade in programs:
            address = pda(LOADER, bytes(program))
            entry, data = self.get_account(program), self.get_account(address)
            check(entry and entry.executable and entry.owner == LOADER
                  and entry.data == le(2, 4) + bytes(address), "Unexpected loader link")
            header = le(3, 4) + le(0) + b"\x01" + bytes(upgrade)
            check(data and not data.executable and data.owner == LOADER
                  and data.data == header + image, "Unexpected upgrade authority or program bytes")
        check(all(self.get_account(key) is None for key in
                  (a.config, a.tree, a.ring, a.custody, a.cpi, a.counter, POOL, GHOST)),
              "Unexpected existing pool state or foreign program")
        self.verified = True

    def send(self, label, payer, *instructions, other=(), reject=None, evidence=()):
        check(self.verified, "Unverified ledger")
        recent = wait_for(self.fresh_hash, "recent blockhash")
        tx = Transaction.new_signed_with_payer(instructions, payer.pubkey(), [payer, *other], recent)
        check(len(bytes(tx)) <= 1232, "Transaction too large")
        expected = None if reject is None else {"InstructionError": [len(instructions) - 1, {"Custom": reject}]}
        receipt = self.submit(tx, label, expected, evidence)
        self.errors[receipt.signature] = expected
        return receipt


def owned(node, key, owner):
    account = node.get_account(key)
    check(account and account.owner == owner and not account.executable, f"Unexpected account for {key}")
    return account.data


def prepare_asset(node, a, payer, protocol):
    """Check that the rebased CPI authority controls its own new SPL vault."""
    mint_key, source_key = Keypair(), Keypair()
    mint, source = mint_key.pubkey(), source_key.pubkey()
    user, authority = payer.pubkey(), protocol.pubkey()
    rent = node.minimum_balance_for_rent_exemption

    def allocate(key, size):
        return create_account(CreateAccountParams(from_pubkey=user, to_pubkey=key,
                                                  lamports=rent(size), space=size, owner=TOKEN))

    node.send("Issue disposable SPL supply", payer,
              allocate(mint, 82), Instruction(TOKEN, bytes([20, 6]) + bytes(user) + bytes(1), [rw(mint)]),
              allocate(source, 165), Instruction(TOKEN, bytes([18]) + bytes(user), [rw(source), ro(mint)]),
              Instruction(TOKEN, bytes([7]) + le(SPL_DEPOSIT), [rw(mint), rw(source), sign(user)]),
              other=(mint_key, source_key))
    node.send("Reject payer creating asset counter", payer, counter(a, user), reject=7003)
    check(node.get_account(a.counter) is None, "Unauthorized asset counter persisted")
    # These three accounts are funded by the protocol signer, not the transaction payer.
    node.send("Fund protocol signer for SPL rent", payer,
              transfer(TransferParams(from_pubkey=user, to_pubkey=authority,
                                      lamports=sum(rent(size) for size in (0, 16, 48, 165)))))
    node.send("Initialize asset counter", payer, counter(a, authority), other=(protocol,))
    check(owned(node, a.counter, a.pool) == le(6) + le(2), "Wrong initial asset ID")
    registry = pda(a.pool, b"spl_asset_registry", bytes(mint))
    vault = pda(a.pool, b"spl_asset_vault", bytes(mint))
    create = Instruction(a.pool, b"\x07", [sign(authority), ro(a.config), rw(a.counter),
                                         rw(registry), ro(mint), rw(vault), ro(SYSTEM), ro(TOKEN)])
    node.send("Register synthetic mint", payer, create, other=(protocol,))
    check(owned(node, registry, a.pool) == le(5) + bytes(mint) + le(2)
          and owned(node, a.counter, a.pool) == le(6) + le(3)
          and owned(node, vault, TOKEN)[:72] == bytes(mint) + bytes(a.cpi) + le(0),
          "Wrong independent SPL registry or vault")
    return mint, source, vault


def exercise(node, a, payer, upgrade, batch):
    protocol, tree, first, second = (Keypair() for _ in range(4))
    user = payer.pubkey()
    roles = Roles(protocol.pubkey(), tree.pubkey(), Keypair().pubkey(), first.pubkey(), Keypair().pubkey())
    call = (f"Program {a.pool} invoke [2]",)
    node.send("Reject third-party initialization", payer, initialize(a, user, user, roles), reject=7003)
    check(node.get_account(a.config) is None, "Unauthorized configuration persisted")
    node.send("Initialize with loader upgrade authority", payer,
              initialize(a, user, upgrade.pubkey(), roles), other=(upgrade,))
    check(owned(node, a.config, a.pool) == roles.config_bytes(0), "Wrong protocol authorities or flags")
    node.send("Reject unauthorized tree", payer, create_tree(a, user, user, batch), reject=7003)
    check(node.get_account(a.tree) is None and owned(node, a.config, a.pool) == roles.config_bytes(0),
          "Unauthorized tree persisted")
    for step in range(1, TREE_STEPS + 1):
        node.send(f"Create tree step {step}", payer, create_tree(a, user, roles.tree, batch), other=(tree,))
    initial = owned(node, a.tree, a.pool)
    capital = tree_capital(node.minimum_balance_for_rent_exemption, batch)
    check(len(initial) == TREE_BYTES and initial[:4] == b"\x01\x01\x00\x00" and initial[72:80] == le(0)
          and node.get_balance(a.tree) == capital and owned(node, a.config, a.pool) == roles.config_bytes(1),
          "Unexpected tree or working capital")
    mint, source, vault = prepare_asset(node, a, payer, protocol)
    node.send("Register Ghost via CPI", payer, register(a, user), evidence=(*call, "GHOST_V49_RING_REGISTERED"))

    def ring_is(active):
        expected = b"\x04" + bytes(32) + bytes(a.ghost) + bytes([0, 0, active, a.bump])
        check(owned(node, a.ring, a.pool) == expected, "Unexpected ring activation or privileges")

    def decide(label, key, value, before, rejected=False):
        ring_is(before)
        node.send(label, payer, activation(a, key.pubkey(), value), other=(key,),
                  reject=7003 if rejected else None)
        ring_is(before if rejected else value)

    sol_ix = deposit(a, user)

    def inactive(label):
        before = node.get_balance(user)
        receipt = node.send(label, payer, BUDGET, sol_ix, reject=7059, evidence=call)
        check(node.get_balance(user) + receipt.fee() == before and node.get_account(a.custody) is None
              and owned(node, a.tree, a.pool) == initial, "Inactive deposit changed custody or tree")
        ring_is(False)

    decide("Reject activation by protocol admin", protocol, True, False, rejected=True)
    inactive("Reject deposit before activation")
    decide("Activate under Ghost governance", first, True, False)
    decide("Reject deactivation by upgrade authority", upgrade, False, True, rejected=True)
    decide("Deactivate before any deposits", first, False, True)
    inactive("Reject deposit after deactivation")
    node.send("Reject self-appointed successor", payer, rotate(a, first.pubkey(), second.pubkey()),
              other=(first,), reject=7003)
    check(owned(node, a.config, a.pool) == roles.config_bytes(1), "Unauthorized rotation persisted")
    node.send("Protocol rotates activation authority", payer, rotate(a, roles.protocol, second.pubkey()),
              other=(protocol,))
    rotated = replace(roles, activation=second.pubkey())
    check(owned(node, a.config, a.pool) == rotated.config_bytes(1), "Unexpected rotation")
    decide("Reject previous activation authority", first, True, False, rejected=True)
    decide("Activate under successor", second, True, False)

    before = node.get_balance(user)
    receipt = node.send("Shield synthetic SOL", payer, BUDGET, sol_ix, evidence=call)
    after_sol = owned(node, a.tree, a.pool)
    check(node.get_balance(user) + receipt.fee() + SOL_DEPOSIT == before
          and node.get_balance(a.custody) == SOL_DEPOSIT and owned(node, a.custody, SYSTEM) == b""
          and after_sol[72:80] == le(1) and after_sol[80:112] != initial[80:112],
          "Synthetic SOL custody or first leaf mismatch")
    node.send("Shield synthetic SPL", payer, BUDGET, deposit(a, user, (mint, source)), evidence=call)
    after_spl = owned(node, a.tree, a.pool)
    check(owned(node, vault, TOKEN)[:72] == bytes(mint) + bytes(a.cpi) + le(SPL_DEPOSIT)
          and owned(node, source, TOKEN)[64:72] == le(0) and node.get_balance(a.custody) == SOL_DEPOSIT
          and after_spl[72:80] == le(2) and after_spl[80:112] != after_sol[80:112],
          "Synthetic SPL custody or second leaf mismatch")
    ring_is(True)
    check(owned(node, a.config, a.pool) == rotated.config_bytes(1), "Configuration changed during deposit")
    result = node.finalize()
    rejects = [row["code"] for row in result["transactions"] if row["code"] is not None]
    check(rejects == [7003, 7003, 7003, 7003, 7059, 7003, 7059, 7003, 7003], "Missing negative control")
    return dict(**result, batch=batch, proof_batch=batch // 100, tree_lamports=capital, leaves=2,
                pool=str(a.pool), ghost=str(a.ghost), config=str(a.config), ring=str(a.ring),
                mint=str(mint), sol_root=after_sol[80:112].hex(), spl_root=after_spl[80:112].hex(),
                synthetic=True, release="BLOCKED", activation_rotated=True, authority_transact=False,
                sol_lamports=SOL_DEPOSIT, spl_units=SPL_DEPOSIT, rejections=len(rejects))


def wallet_instructions(a, owner, forester, sponsor, batch):
    """Shared by the unsigned proposal and a second ledger using a disposable owner."""
    check(len({owner, forester, sponsor}) == 3, "Separate operational accounts required")
    roles = Roles(owner, owner, forester, owner, owner)
    tree = create_tree(a, owner, owner, batch)
    steps = [("initialize", initialize(a, owner, owner, roles))]
    steps += [(f"tree_0_step_{i+1}", tree) for i in range(TREE_STEPS)]
    steps += [("asset_counter", counter(a, owner)), ("register_inactive", register(a, sponsor))]
    check(all(m.pubkey != owner for m in steps[-1][1].accounts), "Authority exposed to ring")
    return roles, steps, activation(a, owner, True)


def exercise_wallet(node, a, payer, batch):
    """Repeat the proposed account aliases and signer boundaries with synthetic keys."""
    owner, sponsor = payer.pubkey(), Keypair()
    roles, steps, activate = wallet_instructions(a, owner, Keypair().pubkey(), sponsor.pubkey(), batch)
    node.send("Fund disposable registration payer", payer,
              transfer(TransferParams(from_pubkey=owner, to_pubkey=sponsor.pubkey(),
                                      lamports=50_000_000)))
    for label, ix in steps:
        node.send(label, sponsor if ix.program_id == a.ghost else payer, ix)
    inactive = b"\x04" + bytes(32) + bytes(a.ghost) + bytes([0, 0, 0, a.bump])
    check(owned(node, a.config, a.pool) == roles.config_bytes(1)
          and owned(node, a.ring, a.pool) == inactive
          and node.get_balance(a.tree) == tree_capital(node.minimum_balance_for_rent_exemption, batch)
          and owned(node, a.counter, a.pool) == le(6) + le(2), "Wallet initialization mismatch")
    node.send("Reject activation by registration payer", sponsor, activation(a, sponsor.pubkey(), True),
              reject=7003)
    check(owned(node, a.ring, a.pool) == inactive, "Registration payer gained control")
    node.send("Separate activation by deployment wallet", payer, activate)
    check(owned(node, a.ring, a.pool) == inactive[:67] + bytes([1, a.bump]), "Wallet activation mismatch")
    return dict(**node.finalize(), batch=batch, owner=str(owner), pool=str(a.pool), ghost=str(a.ghost),
                release="BLOCKED", synthetic=True, authority_transact=False)


def scenario(validator_path, a, pool_path, ghost_path, batch, wallet=False):
    validator.check_isolation()
    binary, pool, ghost = (path.resolve(strict=True) for path in (validator_path, pool_path, ghost_path))
    load(binary, 256_000_000, validator.VALIDATOR)
    payer, upgrade, ghost_upgrade = Keypair(), Keypair(), Keypair()
    if wallet:
        upgrade = ghost_upgrade = payer
    programs = [(a.pool, load(pool, 2_000_000, None), upgrade.pubkey()),
                (a.ghost, load(ghost, 2_000_000, None), ghost_upgrade.pubkey())]
    with tempfile.TemporaryDirectory(prefix="ghost-independent-") as name:
        work = Path(name)
        ledger = work / "ledger"
        command = [
            binary, "--ledger", ledger, "--quiet", "--bind-address", "127.0.0.1",
            "--rpc-port", str(PORT), "--url", "http://127.0.0.1:8899", "--gossip-port", "20344",
            "--dynamic-port-range", "20400-20600", "--faucet-port", "19954",
            "--faucet-per-request-sol-cap", "0", "--faucet-per-time-sol-cap", "0",
            "--mint", str(payer.pubkey()), "--warp-slot", "64", "--ticks-per-slot", "64",
            "--upgradeable-program", str(a.pool), pool, str(upgrade.pubkey()),
            "--upgradeable-program", str(a.ghost), ghost, str(ghost_upgrade.pubkey()),
        ]
        env = dict(HOME=name, TMPDIR=name, PATH="/usr/bin:/bin", LANG="C.UTF-8", NO_PROXY="127.0.0.1")
        with (work / "console").open("wb") as log:
            proc = subprocess.Popen(command, cwd=work, env=env, stdout=log, stderr=subprocess.STDOUT)
        try:
            node = Ledger(proc, ledger, programs, a)
            result = (exercise_wallet(node, a, payer, batch) if wallet
                      else exercise(node, a, payer, upgrade, batch))
            result["pool_sha256"], result["ghost_sha256"] = [sha256(row[1]).hexdigest() for row in programs]
            return result
        except Exception:
            if proc.poll() is not None:
                print(json.dumps(validator.startup_diagnostics(work, proc.poll())), flush=True)
            raise
        finally:
            proc.terminate()
            try:
                proc.wait(timeout=10)
            except subprocess.TimeoutExpired:
                proc.kill()
                proc.wait()


def main():
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    for name in ("validator", "pool-so", "ghost-so"):
        parser.add_argument("--" + name, type=Path, required=True)
    for name in ("pool-id", "ghost-id"):
        parser.add_argument("--" + name, type=Pubkey.from_string, required=True)
    parser.add_argument("--batch", type=int, choices=BATCHES, default=DEFAULT_QUEUE)
    parser.add_argument("--report", type=Path)
    args = parser.parse_args()
    os.umask(0o077)
    run = (args.validator, Addresses(args.pool_id, args.ghost_id), args.pool_so, args.ghost_so, args.batch)
    result = scenario(*run)
    control = scenario(*run, wallet=True)
    check(control["genesis"] != result["genesis"] and control["finalized"] == 10
          and all(control[k] == result[k] for k in ("pool_sha256", "ghost_sha256")),
          "Wallet control ledger mismatch")
    result["wallet_control"] = control
    print("Deployment wallet layout verified on a separate ledger with 10 finalized transactions.")
    if args.report:
        with args.report.open("x") as out:
            json.dump(result, out, indent=2)
            out.write("\n")
    print("GHOST_INDEPENDENT", json.dumps({k: v for k, v in result.items()
                                          if k not in ("transactions", "wallet_control")}))


if __name__ == "__main__":
    main()
