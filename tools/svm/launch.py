"""ECHO creation and both encrypted reserve deposits on a fresh synthetic ledger."""
from base64 import b64decode
import json
from pathlib import Path

from solders.instruction import AccountMeta, Instruction
from solders.pubkey import Pubkey

from rehearse import (AUTH, BUDGET, CONFIG, CUSTODY, GHOST, POOL, POOL_CALL, SUPPLY, SYSTEM,
                       TOKEN, TREE, USER, check, le, load, pool_pda, ro, rw, sign)

HERE = Path(__file__).resolve().parent
CREATE_SHA = '35cf806e96982b06f5467ae85a62483111432b0a78fd646806bbe6396f32f900'


def instruction(record):
    metas = [AccountMeta(Pubkey.from_string(k), signer, writable) for k, signer, writable in record['accounts']]
    check(all(a.pubkey == USER for a in metas if a.is_signer), 'Unexpected launch signer')
    return Instruction(Pubkey.from_string(record['program']), b64decode(record['data'], validate=True), metas)


def launch(trial, *, worker_deposit=None):
    """Call after Trial.initialize(). No previous market, tree leaves or token interface."""
    doc = json.loads(load(HERE / 'fixtures/creation.json', 8192, CREATE_SHA))
    release = json.loads((HERE.parents[1] / 'deployments/mainnet/constants.json').read_text())
    check(str(GHOST) == release['program'], 'Wrong deployment')
    mint = Pubkey.create_with_seed(USER, '44' * 16, TOKEN)
    source = Pubkey.from_string(doc['source'])
    market, bump = Pubkey.find_program_address([b'ghost-v49-market', bytes(mint)], GHOST)
    check(doc['market'] == str(market) and doc['mint'] == str(mint), 'Wrong synthetic ECHO market')
    vault = pool_pda(b'spl_asset_vault', bytes(mint))
    at = trial.vm.get_account

    def balance(key, owner):
        account = at(key)
        check(account.owner == TOKEN and account.data[:64] == bytes(mint) + bytes(owner), 'Incorrect token custody')
        return int.from_bytes(account.data[64:72], 'little')

    check(at(TREE).data[72:80] == bytes(8), 'Nonempty tree')
    trial.send('Issue ECHO to creator', *map(instruction, doc['issue']))
    check(at(mint).data[:46] == le(1, 4) + bytes(USER) + le(SUPPLY) + bytes([6, 1]), 'Invalid ECHO supply')
    check(balance(source, USER) == SUPPLY, 'Creator did not receive entire supply')

    gov = trial.gov.pubkey()
    counter = pool_pda(b'spl_asset_counter')
    registry = pool_pda(b'spl_asset_registry', bytes(mint))
    trial.send('Create ECHO asset counter', Instruction(POOL, bytes([6]),
               [sign(gov), ro(CONFIG), rw(counter), ro(SYSTEM)]), signer=trial.gov)
    trial.send('Register ECHO', Instruction(POOL, bytes([7]), [
        sign(gov), ro(CONFIG), rw(counter), rw(registry), ro(mint), rw(vault), ro(SYSTEM), ro(TOKEN)
    ]), signer=trial.gov)
    check(at(registry).data == le(5) + bytes(mint) + le(2) and balance(vault, AUTH) == 0, 'ECHO registry')
    trial.activate()

    create, deposit = instruction(doc['create']), instruction(doc['deposit'])
    if worker_deposit is not None:
        # The CI worker has its own viewing key. Only the two encrypted note
        # bodies and their view tags may change. The tree root must still match.
        other = instruction(worker_deposit)
        check(other.program_id == deposit.program_id and other.accounts == deposit.accounts
              and len(other.data) == len(deposit.data) == 383
              and other.data[:7] == deposit.data[:7], 'Wrong worker deposit accounts or assets')
        for start in (7, 195):
            check(other.data[start] == deposit.data[start]
                  and other.data[start+33:start+105] == deposit.data[start+33:start+105]
                  and other.data[start+154:start+156] == le(32, 2),
                  'Worker deposit changed an ECHO commitment')
        deposit = other
    check(create.program_id == deposit.program_id == GHOST and create.data[:3] == bytes([4]) + le(300, 2)
          and deposit.data[:2] == bytes([2, 18]), 'Wrong ECHO instructions')
    custody = trial.vm.get_balance(CUSTODY)
    check(at(market) is None, 'Existing launch account')
    # A second debit from the empty account must roll back even the mint authority change.
    trial.unchanged_on_failure('Roll back repeated ECHO funding', create, deposit, deposit, reject=1, v1=True)
    check(at(market) is None and balance(source, USER) == SUPPLY and at(mint).data[:4] == le(1, 4),
          'Partial ECHO launch')
    funds = trial.vm.get_balance(USER)
    paid = trial.send('Create and fund ECHO', create, deposit, v1=True,
                      evidence=('GHOST_V49_MARKET_CREATED fee_bps=300', POOL_CALL))
    check(at(mint).data[:4] == bytes(4), 'ECHO mint authority retained')
    original = at(market)
    data = original.data
    check(original.owner == GHOST and len(data) == 1008 and data[:8] == b'GHOSTMK5'
          and data[136:168] == bytes.fromhex(release['ringField']) and data[168:176] == le(300)
          and data[200:232] == create.data[3:35] and data[232:264] == bytes.fromhex(release['platform'])
          and data[264:280] == bytes(16) and data[280:376] == create.data[35:131]
          and data[696] == bump and data[700:764] == bytes(USER) + bytes(mint)
          and data[796:800] == b'ECHO', 'Incorrect market state or creation commitments')

    trial.verify_tree(1, 2, bytes.fromhex(doc['root']))
    check(balance(source, USER) == 0 and balance(vault, AUTH) == SUPPLY, 'ECHO supply not conserved')
    check(trial.vm.get_balance(CUSTODY) == custody + 1 and trial.vm.get_balance(USER) + paid.fee() + 1 + original.lamports == funds,
          'Incorrect launch SOL accounting')
    trial.unchanged_on_failure('Repeated creation deposit from empty account', BUDGET, deposit, reject=1)
    check(at(market) == original, 'Unopened ECHO market changed')
