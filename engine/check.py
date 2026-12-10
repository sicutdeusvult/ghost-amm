"""V68A separate check of what the run left. Shares no code with the Rust harness, the service, its client for a
node, its front door, the bridge, the relations or the program.

It is the check of V62A, for a run in which one copy of the service reads the ledger by names: it asks its node
which transactions named the pool or the GHOST program, reads those, and reads no block. It holds the service's
source and the source of its client for a node against V62A's by the changes written out below, and the program,
the common code and the front door against V62A's, unchanged. Of every life that read by names it says, from the
ledger alone, what the node of that life must have been asked and what it must have answered: at which looks
names were asked for, of the pool and then of the program; how many names each answer held, which is every
transaction of the ledger that names the address, landed or failed, newer than the newest that life had read of
it; and which transactions were then asked for by name: every one that landed, once, in the order of the ledger.
It holds what the relay of that life wrote down against that. It holds the two things the test told that node to
be against what the relay wrote: a node that said three times it had not come as far as it was asked for, and a
node that left one name out. Of the life that was named less than the ledger holds it says that it must have gone
back, to where, and with which code it ended; of the life after it, that it asked for every block of the gap and
for no name before it had them. And it reads the record of that copy, which has two kinds of line no record had
before: where its tree was the ledger's, and where it went back.
As V62A's did, it checks a run on revision 7 of the program, whose door for a wallet's own notes has two
refusals: of a public transfer of a token, and of an output marked as a note of the pool's default ring. It says
what that door
does with an instruction from the instruction's bytes, with its own reading of them and its own statement of the
pool's test of a mark. It holds every changed copy that was sent before an order against that order as it
landed: the same accounts and the same bytes, but for the one thing the script says was changed and the accounts
the pool's SDK names for it. And it says of each what must have refused it: the program, and with which code,
or the pool, because the proof a copy carries is the order's.
As V58A's did, it checks a run in which the service pays back, by itself, an order whose last slot has
passed. It states that part of the service's policy as it states the rest; it says for every turn whether the
service must pay an order back, which one, and which order it must keep back because no refund can be built for
it; it reads the refund door the service's wallet signed from its bytes as it reads a maker's, holds the note
that was paid back against the order, and takes the fee and the tree fee from the service's wallet; and it holds
the refund a maker sent after the service's against the pool's refusal: nothing is paid twice.
As V57A's did, it checks a run in which a note names its token by the number the pool gave it. It derives
the addresses of the pool's registry itself and holds the registry the ledger starts with to the pool's layout,
byte for byte; it says for every life of the service which registry accounts that life must have asked its node
for, and holds what the relay wrote down against that; and it holds what every wallet found at the end, reading
the ring with the pool's SDK, against the notes it computed itself, each under the pool's number.
As V54B's did, it checks a run in which the service keeps a record of the ledger, can begin with the tree as
the ledger holds it, proves against the tree it read wherever its root stands, takes the word of an indexer only
when it holds, and shows the public a market in steps. It states the service's policy in plain words and numbers
and plays the whole run again from the script: who
did or asked what, and which slot the service's node told it when it was asked. For every question it says what the
service must answer, and for every turn what the service must do. It computes every market's state from the orders
with its own arithmetic, derives every address and every pool key from the master secret with its own SHA-256 and
Poseidon, and recomputes every note of the tree and every nullifier, the note a stranger deposited into the pool
itself, in the default ring, among them. Then it holds the ledger against that, transaction by transaction, from
the bytes: it builds each transaction's message of version 1 again from the instruction it must carry, compares it
with the bytes that were sent, and verifies the signature with its own Ed25519; it takes the fee from the wallet
that paid, also for the transactions that failed; it writes each statement as the program does and holds it against
the statement the circuit tool proved; decrypts each checkpoint; opens what was paid; and rebuilds each market
account that must follow, byte for byte, with the slots the validator's clock showed. It holds the run against the
rules of time: a window is at most 32 slots and ends with its order, an order is paid back only after its last
slot, and a door that comes after its window, or for a state the market has left, fails. It says of each
transaction that failed what it was and why the ledger refused it, and of the one the service's node refused
before sending what it was and that the ledger never saw it.
It reads what the validator recorded of what each instruction invoked, as the bridge heard it, and holds the pool's
own record of every change of the tree against the leaves and the spent notes computed here: the place of the first
leaf, the leaves of a deposit, the place of each spent note in the pool's queue. Bytes that look like such a record
and that the pool did not write under one of its own instructions are no record.
It reads what the service asked its node, as the relay between them wrote it down: eight questions and no other, each
transaction handed in once with a trial run and after that as it is, and exactly the transactions of this run.
It reads what was asked at the doors and what was answered, as the test wrote it down: each question is the one the
script's line means, each answer is the script's line as the door words it, and what was asked while a delivery was
on its way was answered before that delivery landed. It reads the journal of every life of the service and accounts
for every line: a life that works when it is asked wrote what the script says; a life that works by itself wrote
turns nobody asked for, and each of those is held against the policy at the slot it names.
It reads the record each copy of the service kept of the ledger, from its first byte, and holds every line against
the validator's blocks; it holds what each life says of its record against the record and against the blocks that
life asked its node for; it holds every time the tree account was shown to the service against the script, and
what the indexer of the run was asked against the notes each delivery spends; and it computes every view of a
market, and every quote, from the slot the service's journal names.
It holds the program's source against the source the V62A gate built, which the candidate keeps beside it: they
are one file. It holds the service and its client for a node against V62A's by the changes written out below, and
the common code, the front door and the lines that put the binary together against V62A's, unchanged.
It reads what the bridge heard from the validator -- every transaction's slot, fee and outcome, the blocks, and
what the final ledger holds -- and holds it against the run's own tables; and it ties the ledger to this
candidate: the genesis file whose hash the validator reported holds the three program files and the starting
accounts. It searches everything the run published, the transactions that failed among it, for whoever it names
and for every number it must hide.
It verifies no proof: the circuit tool and the programs did, and their verdicts are read from the evidence. It
does not open the encrypted bodies of the notes: the run did, with the SDK, and what it found is recomputed here.
"""
import hashlib, json, math, re, struct, sys
from pathlib import Path

c = Path(sys.argv[1]); e = c / 'evidence'; fx = c / 'fixtures'; sn = c / 'snapshots'; wk = c / 'work'; gn = c / 'genesis'; ld = c / 'ledger'
sha = lambda b: hashlib.sha256(b).digest()

# ----- the run, as this checker states it -----
RING_ID = bytes([84]) * 32; MARKET_SEED = b'ghost-v49-market'; STAGE_SEED = b'ghost-v49-stage'; SYSTEM = bytes(32); SOL = bytes(32); EXPIRY = 1_900_000_000
MARKETS = [('t300', 300, 71, 'Ghost Three', 'GHTHREE', 'https://example.invalid/ghost-three.json'), ('t200', 200, 72, 'Ghost Two', 'GHTWO', 'https://example.invalid/ghost-two.json'),
           ('t400', 400, 73, 'Ghost Four', 'GH400', '')]   # label, fee tier, the byte of its synthetic mint, name, symbol, metadata link
LABELS = [m[0] for m in MARKETS]; BPS = {m[0]: m[1] for m in MARKETS}; MINT = {m[0]: bytes([m[2]]) * 32 for m in MARKETS}
PEOPLE = ['creator', 'platform', 'alice', 'bob', 'carol', 'relayer', 'funder', 'governance', 'stranger']; ROLES = PEOPLE + ['service']
SOL9 = 10**9
LEAST_FEE = 30_000      # the least fee the service of this run works for, in lamports
FAR = 1_000_000         # the last slot of an order that is good for as long as the run lasts
SIGNATURE_FEE = 5000    # what the ledger takes for the one signature of a transaction, in lamports
UNIT_PRICE = 1000       # what every transaction of this run offers for a compute unit, in millionths of a lamport
LOADED = 64 * 1024 * 1024   # the account data a transaction may load, as every transaction of this run says: the runtime's ceiling
LARGEST = 2048          # the largest payload a door takes, in a stage or with itself: a proof and a pool transaction
SPENT = 7043            # what the pool says of a transaction that spends a note that is spent: its nullifier is recorded
# The doors of the program, by their first byte: a door whose payload is in a stage, and the same door with sixteen
# added, which carries its payload.
MARKET_DOOR, REFUND_DOOR, WITH_PAYLOAD = 8, 9, 16
# The compute units a transaction asks for, by the one instruction it carries: an instruction of the GHOST program
# by its first byte; a deposit sent to the pool itself; anything else.
UNITS = {8: 500_000, 24: 500_000, 9: 350_000, 25: 350_000, 3: 280_000, 2: 200_000}; UNITS_AT_THE_POOL = {15: 200_000}; UNITS_OTHERWISE = 60_000
# What failed on the ledger, and why, in the order of the ledger: four things a stranger tried with the opening
# the creator was given (his wallet in the place of hers, the payload cut off after its proof, a payload one byte
# longer than the largest, one account fewer than a door has); a refund before the last slot of its order; three
# things the stranger tried with a refund (cut off, too long, one account too few); that refund sent a second time,
# which the pool refused because the order note was spent; the refund the stranger sent for his small order
# after the service had paid it back, which the pool refused for the same reason; the delivery that was lost and
# turned up after its window, when the service had delivered again; an opening delivered too late; the service's
# delivery of a fill that a stranger had delivered before it; and the refund alice sent for her short order after
# the service had paid it back. New with revision 7 of the program: eight changed copies of two orders made of
# shielded notes, each sent before its order, six of bob's sale to the pool and two of carol's last order. Six
# the program refused; two it let through to the pool, which refused them.
FAILED = {'t300_open_taken.door': 'Err(Custom(7433))', 't300_open_cut.door': 'Err(Custom(7430))', 't300_open_padded.door': 'Err(Custom(7430))', 't300_open_six_accounts.door': 'Err(Custom(7430))', 't300_sell_alice_back.door': 'Err(Custom(7442))',
          't300_refund_carol_cut.door': 'Err(Custom(7440))', 't300_refund_carol_padded.door': 'Err(Custom(7440))', 't300_refund_carol_five_accounts.door': 'Err(Custom(7440))',
          't300_refund_carol_again.door': 'Err(Custom(7043))', 't300_refund_dust.door': 'Err(Custom(7043))', 'tick15.door': 'Err(Custom(7434))', 't200_open_late.door': 'Err(Custom(7434))',
          't300_pool_sell_bob_tokens_out': 'Err(Custom(7405))', 't300_pool_sell_bob_tokens_in': 'Err(Custom(7405))', 't300_pool_sell_bob_lamports_and_tokens_out': 'Err(Custom(7405))', 't300_pool_sell_bob_marked': 'Err(Custom(7406))',
          't300_pool_sell_bob_lamports_out': 'Err(Custom(7008))', 't300_pool_sell_bob_no_mark': 'Err(Custom(7008))', 'tick20.door': 'Err(Custom(7435))',
          't300_refund_alice.door': 'Err(Custom(7043))', 't300_pool_buy_carol_first_marked': 'Err(Custom(7406))', 't300_pool_buy_carol_second_marked': 'Err(Custom(7406))'}
# What the service's node refused when it ran it before taking it, and why: the delivery of the copy of the service
# that lost the race. It is on no ledger and cost nothing.
UNSENT = {'tick06.door': 'Err(Custom(7435))'}
# What every turn of the service came to, as the story of this run has it. The checker computes each of them from
# the policy below; this table says that the run is the run it claims to be.
STORY = {'tick01': 'fills t300_buy_bob', 'tick02': 'idle', 'tick03': 'fills t300_buy_alice', 'tick04': 'idle', 'tick05': 'idle', 'tick06b': 'fills t300_buy_bob_more',
         'tick06': 'fills t300_buy_bob_more, raced', 'tick07': 'fills t300_sell_alice, behind a deposit', 'tick08': 'idle', 'tick09': 'pays creator of t300', 'tick10': 'pays platform of t300, lost once', 'tick11': 'idle',
         'tick12': 'fills t300_buy_bob_to_graduation, stopped before', 'tick13': 'fills t300_buy_bob_to_graduation', 'tick14': 'pays back t300_dust_of_a_stranger', 'tick15': 'fills t300_pool_buy_alice, lost', 'tick16': 'fills t300_pool_buy_alice',
         'tick17': 'fills t200_buy_bob', 'tick18': 'idle', 'tick19': 'fills t300_pool_sell_bob, late', 'tick20': 'fills t300_pool_sell_alice, lost and taken', 'tick21': 'pays back t300_buy_alice_late', 'tick22': 'fills t300_pool_buy_carol, stopped after', 'tick23': 'idle', 'tick24': 'idle', 'tick25': 'idle',
         'free00': 'idle, by itself', 'free01': 'fills t200_buy_bob_alone, late, by itself', 'free02': 'pays creator of t200, late, by itself', 'free03': 'fills t200_buy_bob_past, past a deposit, by itself', 'free04': 'fills t200_buy_bob_cut, stopped on its way, by itself', 'free05': 'idle, by itself'}
# What became of every order.
FATE = {'t300_buy_bob': 'filled tick01', 't300_buy_alice': 'filled tick03', 't300_buy_carol': 'paid back t300_refund_carol', 't300_dust_of_a_stranger': 'paid back tick14', 't300_sell_alice': 'filled tick07',
        't300_buy_bob_more': 'filled tick06b', 't300_buy_bob_to_graduation': 'filled tick13', 't200_buy_bob': 'filled tick17', 't300_pool_buy_alice': 'filled tick16', 't300_pool_sell_bob': 'filled tick19',
        't300_pool_sell_alice': 'filled tick20_by_a_stranger', 't400_buy_bob': 'paid back t400_refund_bob', 't300_buy_alice_late': 'paid back tick21', 't300_buy_bob_low': 'paid back t300_refund_bob', 't300_pool_buy_carol': 'filled tick22', 't300_order_for_a_dead_end': 'left', 't300_short_order_for_a_dead_end': 'left', 't200_buy_bob_alone': 'filled free01', 't200_buy_bob_past': 'filled free03', 't200_buy_bob_cut': 'filled free04'}

def table(name, width, where=None):
    text = ((where or sn) / name).read_text(); rows = [line.split('\t') for line in text.splitlines()]
    assert rows and all(len(r) == width for r in rows), f'{name}: rows of {width} fields'
    return rows
f32 = lambda x: x.to_bytes(32, 'big'); num = lambda b: int.from_bytes(b, 'little'); le32 = lambda v: v.to_bytes(32, 'little')
def prf_bytes(label, n): return b'\x00' + sha(b'GHOST V50A fixture' + label.encode() + n.to_bytes(8, 'little'))[1:]
def prf(label, n): return int.from_bytes(prf_bytes(label, n), 'big')
def prf64(label, n): return int.from_bytes(prf_bytes(label, n)[24:], 'big')
def tagged(label, *parts):
    """31 bytes of SHA-256 over a label and its parts, as a number: what the service derives its secrets with."""
    return int.from_bytes(b'\x00' + sha(b'GHOST V50A' + label.encode() + b''.join(parts))[1:], 'big')
def fields(text): return dict(p.split('=', 1) for p in text.split(' ') if p)

# ----- the launch profile and the rules of an order, as plain numbers -----
SUPPLY = 1_000_000_000 * 10**6            # a thousand million tokens of six decimals
START, END = 30 * 10**9, 420 * 10**9      # the valuation the curve starts at and the one it ends at, in lamports
TIERS = (200, 300, 400)                   # the fee, in basis points
CREATOR_PERCENT = 30                      # of every fee; the rest is the platform's
GRADUATION = 88_576_623_265               # the quote reserve at which the curve is complete
DUST = 1                                  # the lamport that keeps the quote reserve note alive
PRICE_UNIT = 10**6 * 10**6                # an order's limit is in lamports for a million tokens
STEEPNESS = END // START - 1
assert (SUPPLY, STEEPNESS) == (10**15, 13), 'the launch profile'
CURVE, POOL = 0, 1
OPEN, BUY, SELL, CLAIM_PLATFORM, CLAIM_CREATOR = range(5)
SIDE_BUY, SIDE_SELL = 1, 2
# The curve is the constant product of STEEPNESS * base + SUPPLY and STEEPNESS * quote + END. Its price values the
# supply at START while nothing is raised, exactly; and GRADUATION is the last whole lamport at which it does not
# value the supply above END.
assert END == START * (STEEPNESS + 1) and END * SUPPLY == START * (STEEPNESS * SUPPLY + SUPPLY), 'the starting valuation'
assert (STEEPNESS * GRADUATION + END) ** 2 <= (STEEPNESS + 1) * END ** 2 < (STEEPNESS * (GRADUATION + 1) + END) ** 2, 'the graduation amount of the profile'

class Refused(Exception): pass
def need(ok, why):
    if not ok: raise Refused(why)
fee_of = lambda v, bps: -(-v * bps // 10000)   # rounded up to the lamport
def sides(s):
    """The two sides of the product the price of a state is taken from, and the factor a reserve counts with."""
    k = STEEPNESS if s['phase'] == CURVE else 1; own = int(s['phase'] == CURVE); return k * s['base'] + own * SUPPLY, k * s['quote'] + own * END, k
def split(s, fee):
    part = fee * CREATOR_PERCENT // 100; left = fee * CREATOR_PERCENT - 100 * part; assert left % 10 == 0, 'the share of the creator is a number of tenths'   # the relation states the share as 3 / 10
    return dict(s, platform=s['platform'] + fee - part, creator=s['creator'] + part), part, left // 10
def payment_for(net, bps):
    """The least payment whose amount after the fee is exactly `net`."""
    guess = -(-net * 10000 // (10000 - bps)); found = [p for p in range(guess - 3, guess + 4) if p - fee_of(p, bps) == net]
    assert found and found[0] - 1 - fee_of(found[0] - 1, bps) < net, 'no least payment nets exactly that'; return found[0]
def buy(s, bps, held, limit=2**64 - 1, last_slot=2**64 - 1, lands=0):
    """The fill of a buy order that holds `held` lamports: the fee comes out of what is used, the price is rounded
    down, and on the curve no more is used than completes it."""
    need(s['phase'] in (CURVE, POOL) and bps in TIERS and held >= 1, 'request'); need(0 <= limit < 2**64 and 0 <= last_slot < 2**64, 'an order whose limit or last slot is no 64-bit number')
    need(lands <= last_slot, 'the order has lapsed')
    x, y, k = sides(s); used = held
    if s['phase'] == CURVE and held - fee_of(held, bps) >= GRADUATION - s['quote']: used = payment_for(GRADUATION - s['quote'], bps)
    fee = fee_of(used, bps); net = used - fee; need(net >= 1, 'the fee is all of the payment'); need(y + k * net < 2**64, 'a divisor of more than 64 bits')
    out, rem = divmod(x * net, y + k * net); need(out >= 1, 'buys nothing'); need(out < s['base'], 'the whole base reserve')
    need(used * PRICE_UNIT <= limit * out, 'above the limit of the order')
    n, part, left = split(dict(s, base=s['base'] - out, quote=s['quote'] + net), fee)
    need(n['quote'] + n['platform'] + n['creator'] + DUST < 2**64, 'more than a note can hold')
    if s['phase'] == CURVE:
        need(n['quote'] <= GRADUATION, 'past the graduation amount')
        if n['quote'] == GRADUATION: n['phase'] = POOL
    return n, dict(out=out, fee=fee, gross=out, part=part, aux=[rem, fee * 10000 - used * bps, left], change=held - used)
def sell(s, bps, units, limit=0, last_slot=2**64 - 1, lands=0):
    """The fill of a sell order that holds `units` base units: the price is rounded down, the fee comes out of what
    is paid. A sale is always filled whole."""
    need(s['phase'] in (CURVE, POOL) and bps in TIERS and units >= 1, 'request'); need(0 <= limit < 2**64 and 0 <= last_slot < 2**64, 'an order whose limit or last slot is no 64-bit number')
    need(lands <= last_slot, 'the order has lapsed')
    x, y, k = sides(s); need(x + k * units < 2**64, 'a divisor of more than 64 bits')
    gross, rem = divmod(y * units, x + k * units); need(gross >= 1, 'worth nothing'); need(gross <= s['quote'], 'more than the quote reserve')
    need(s['phase'] == CURVE or gross < s['quote'], 'the whole quote reserve of a pool')
    fee = fee_of(gross, bps); out = gross - fee; need(out >= 1, 'pays nothing'); need(out * PRICE_UNIT >= limit * units, 'below the limit of the order')
    n, part, left = split(dict(s, base=s['base'] + units, quote=s['quote'] - gross), fee)
    return n, dict(out=out, fee=fee, gross=gross, part=part, aux=[rem, fee * 10000 - gross * bps, left], change=0)
def refuses(attempt, why=None):
    try: attempt()
    except Refused as said: return why is None or str(said) == why
    return False
FRESH = dict(base=SUPPLY, quote=0, platform=0, creator=0, phase=CURVE)
# ----- Poseidon over BN254 (x^5, the parameters of circom), written here -----
R = 21888242871839275222246405745257275088548364400416034343698204186575808495617
PARTIAL_ROUNDS = {2: 56, 3: 57, 4: 56, 5: 60, 6: 60, 7: 63, 8: 64, 9: 63, 10: 60, 11: 66}
_parameters = {}
def parameters(t):
    """Round constants and MDS matrix for width t from the Grain LFSR, as in the reference generator."""
    if t not in _parameters:
        full, partial = 8, PARTIAL_ROUNDS[t]
        bits = [int(ch) for ch in format(1, '02b') + format(0, '04b') + format(254, '012b') + format(t, '012b') + format(full, '010b') + format(partial, '010b') + '1' * 30]
        def step():
            b = bits[62] ^ bits[51] ^ bits[38] ^ bits[23] ^ bits[13] ^ bits[0]; bits.pop(0); bits.append(b); return b
        for _ in range(160): step()
        def bit():
            while step() == 0: step()
            return step()
        number = lambda: int(''.join(str(bit()) for _ in range(254)), 2)
        constants = []
        while len(constants) < (full + partial) * t:
            x = number()
            if x < R: constants.append(x)
        while True:
            xs = [number() % R for _ in range(2 * t)]
            if len(set(xs)) == 2 * t and all((xs[i] + xs[t + j]) % R for i in range(t) for j in range(t)): break
        _parameters[t] = (full, partial, constants, [[pow(xs[i] + xs[t + j], R - 2, R) for j in range(t)] for i in range(t)])
    return _parameters[t]
def poseidon(*inputs):
    t = len(inputs) + 1; full, partial, k, m = parameters(t); assert all(0 <= x < R for x in inputs), 'not a field element'
    s = [0, *inputs]
    for r in range(full + partial):
        s = [(x + k[r * t + i]) % R for i, x in enumerate(s)]
        if r < full // 2 or r >= full // 2 + partial: s = [pow(x, 5, R) for x in s]
        else: s[0] = pow(s[0], 5, R)
        s = [sum(m[i][j] * s[j] for j in range(t)) % R for i in range(t)]
    return s[0]
# Known answers: the circomlib vector for (1, 2), and the shielded pool's zero nullifier public key, Poseidon(0).
assert poseidon(1, 2) == 0x115cc0f5e7d690413df64c6b9662e9cf2a3617f2743245519e19607a4417189a, 'Poseidon self-test'
ZERO_NULLIFIER_PUBKEY = poseidon(0); assert ZERO_NULLIFIER_PUBKEY == 0x2a09a9fd93c590c26b91effbb2499f07e8f7aa12e2b4940a3aed2411cb65e11c, 'zero nullifier public key'
be = lambda b: int.from_bytes(b, 'big')
def hash_bytes(b):
    """The shielded pool's commitment to a byte string: 31-byte big-endian chunks folded with Poseidon."""
    chunks = [be(b[i:i + 31]) for i in range(0, len(b), 31)]; acc = chunks[0]
    for x in chunks[1:]: acc = poseidon(acc, x)
    return acc
# ----- addresses -----
P = 2**255 - 19; D = -121665 * pow(121666, P - 2, P) % P
def on_curve(b):
    y = int.from_bytes(b, 'little') & ((1 << 255) - 1)
    if y >= P: return False
    x2 = (y * y - 1) * pow(D * y * y + 1, P - 2, P) % P
    if x2 == 0: return True
    x = pow(x2, (P + 3) // 8, P)
    if (x * x - x2) % P: x = x * pow(2, (P - 1) // 4, P) % P
    return (x * x - x2) % P == 0
def pda(seeds, program):
    for bump in range(255, -1, -1):
        h = sha(b''.join(seeds) + bytes([bump]) + program + b'ProgramDerivedAddress')
        if not on_curve(h): return h
    raise AssertionError('no program address')
ALPHABET = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz'
def b58(s):
    n = 0
    for ch in s: n = n * 58 + ALPHABET.index(ch)
    return n.to_bytes(32, 'big')
def bump_of(seeds, program):
    for bump in range(255, -1, -1):
        if not on_curve(sha(b''.join(seeds) + bytes([bump]) + program + b'ProgramDerivedAddress')): return bump
def public_key(seed):
    """The Ed25519 public key of a 32-byte seed."""
    h = hashlib.sha512(seed).digest(); a = (int.from_bytes(h[:32], 'little') & ((1 << 254) - 8)) | (1 << 254)
    by = 4 * pow(5, P - 2, P) % P; bx2 = (by * by - 1) * pow(D * by * by + 1, P - 2, P) % P; bx = pow(bx2, (P + 3) // 8, P)
    if (bx * bx - bx2) % P: bx = bx * pow(2, (P - 1) // 4, P) % P
    if bx % 2: bx = P - bx
    def add(p1, p2):
        (x1, y1), (x2, y2) = p1, p2; k = D * x1 * x2 * y1 * y2 % P
        return ((x1 * y2 + x2 * y1) * pow(1 + k, P - 2, P) % P, (y1 * y2 + x1 * x2) * pow(1 - k, P - 2, P) % P)
    acc = (0, 1); base = (bx, by)
    while a:
        if a & 1: acc = add(acc, base)
        base = add(base, base); a >>= 1
    return (acc[1] | ((acc[0] & 1) << 255)).to_bytes(32, 'little')
SPP = b58('ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW'); TOKEN = b58('TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA'); ATA = b58('ATokenGPvbdGVxr1b2hvZbsiqW5xWH25efTNsLJA8knL')
ring_account = pda([b'ring_auth'], RING_ID); RING_BUMP = bump_of([b'ring_auth'], RING_ID); tree = pda([b'tree', (0).to_bytes(2, 'little')], SPP); custody = pda([b'sol_interface', b'\x00'], SPP); protocol_config = pda([b'protocol_config'], SPP)
market_address = {m: pda([MARKET_SEED, MINT[m]], RING_ID) for m in LABELS}; market_bump = {m: bump_of([MARKET_SEED, MINT[m]], RING_ID) for m in LABELS}; vault = {m: pda([b'spl_asset_vault', MINT[m]], SPP) for m in LABELS}
rent = lambda size: (128 + size) * 6960          # lamports that exempt an account of `size` bytes from rent
# What the pool keeps of the tokens it registered: a record for each mint, at an address it derives for the mint,
# with the number it gave the mint; and a counter with the number the next token gets. The pool numbers SOL 1 and
# its tokens from 2, in the order it registered them: this ledger starts as a pool does that registered t400,
# t300 and t200. No number is the byte its mint is made of, which was the number of the runs up to V54B.
NUMBER = {'t300': 3, 't200': 4, 't400': 2}; NEXT_NUMBER = 5; SOL_NUMBER = 1
registry = {m: pda([b'spl_asset_registry', MINT[m]], SPP) for m in LABELS}; token_counter = pda([b'spl_asset_counter'], SPP)
assert sorted(NUMBER.values()) == [2, 3, 4] and NEXT_NUMBER == 5 and all(NUMBER[m] != MINT[m][0] for m in LABELS), 'the numbers of a pool that registered three tokens'
RECORD_RENT, RING_RENT, MARKET_RENT, FEE, WALLET = rent(11), rent(69), rent(1008), 5000, 400 * SOL9
info = {r[0]: r[1] for r in table('addresses.tsv', 2)}; assert len(info) == 43, 'addresses.tsv: the addresses and the amounts of the run'
pools = [l.split(' ') for l in (fx / 'pools.txt').read_text().splitlines()]
assert pools == [[m, str(BPS[m]), market_address[m].hex(), MINT[m].hex(), str(market_bump[m])] for m in LABELS], 'pools.txt: each market at the program address of its mint'
# The master secret is a fixture of this candidate. Everything the service holds comes from it.
master = bytes.fromhex((fx / 'master.txt').read_text().strip()); assert master == sha(b'GHOST V50A fixture: the master secret of the test service') and len(master) == 32, 'master.txt: the test master'
roles = {l.split(' ')[0]: l.split(' ') for l in (fx / 'roles.txt').read_text().splitlines()}
assert list(roles) == ROLES and all(len(r) == 6 for r in roles.values()), 'roles.txt: the nine people and the service'
SEEDS = dict(creator=171, platform=172, alice=173, bob=174, carol=180, relayer=176, funder=177, governance=178, stranger=179)
wallets = {}
for r, (_, key, owner, viewing, nk, secret) in roles.items():
    w = dict(key=bytes.fromhex(key), owner=int(owner, 16), viewing=bytes.fromhex(viewing), nk=int(nk, 16), secret=be(bytes.fromhex(secret)))
    assert len(w['key']) == 32 and len(w['viewing']) == 33 and len(secret) == 62 and on_curve(w['key']), f'{r}: a wallet key'
    # A wallet's key is the public key of its seed: a fixed byte for each of the people, and for the service what
    # the master gives.
    assert w['key'] == public_key(sha(b'GHOST V50A service identity' + master) if r == 'service' else bytes([SEEDS[r]]) * 32), f'{r}: the key of its seed'
    # What a note commits to of its owner: the kind of key and the key, with the nullifier public key.
    assert w['nk'] == poseidon(w['secret']) and w['owner'] == poseidon(hash_bytes(b'\x53' + w['key']), w['nk']), f'{r}: nullifier key and owner hash'
    w['view'] = hash_bytes(w['viewing']); w['address'] = poseidon(w['owner'], w['view']); wallets[r] = w
# A market's address owns its notes under the nullifier key nobody holds a secret for; what is sent to it is
# encrypted to the service's viewing key.
for m in LABELS:
    assert not on_curve(market_address[m]), f'{m}: a market address is no key'
    wallets[f'market_{m}'] = dict(key=market_address[m], owner=poseidon(hash_bytes(b'\x53' + market_address[m]), ZERO_NULLIFIER_PUBKEY), viewing=wallets['service']['viewing'], nk=ZERO_NULLIFIER_PUBKEY, secret=0)
# The address one of the stranger's orders pays: his keys, with a viewing key of zeros. Nothing can be encrypted
# to it. It is nobody's wallet; it is here because the service learns it from the ledger.
dead_end = dict(wallets['stranger']); dead_end['viewing'] = dead_end['viewing'][:1] + bytes(32); dead_end['view'] = hash_bytes(dead_end['viewing']); dead_end['address'] = poseidon(dead_end['owner'], dead_end['view'])
key = {r: w['key'] for r, w in wallets.items()}; assert len(set(key.values())) == 13, 'the wallets and the markets are distinct'
creator_tokens = {m: pda([key['creator'], TOKEN, MINT[m]], ATA) for m in LABELS}
want = {'program': RING_ID, 'pool': SPP, 'tree': tree, 'custody': custody, 'protocol_config': protocol_config, 'ring_account': ring_account, 'token_program': TOKEN, 'token_counter': token_counter}
for m in LABELS: want.update({f'market_{m}': market_address[m], f'mint_{m}': MINT[m], f'vault_{m}': vault[m], f'creator_tokens_{m}': creator_tokens[m], f'registry_{m}': registry[m]})
for k, v in want.items(): assert info.get(k) == v.hex(), f'addresses.tsv: {k}'
assert [int(info.get(k, -1)) for k in ('rent_nullifier_record', 'rent_ring_account', 'rent_market', 'rent_empty', 'tree_fee', 'wallet_start', 'ring_bump', 'expiry', 'least_fee', 'unit_price', 'far', 'loaded', 'largest_payload', 'number_t300', 'number_t200', 'number_t400', 'next_number')] == [RECORD_RENT, RING_RENT, MARKET_RENT, rent(0), FEE, WALLET, RING_BUMP, EXPIRY, LEAST_FEE, UNIT_PRICE, FAR, LOADED, LARGEST, NUMBER['t300'], NUMBER['t200'], NUMBER['t400'], NEXT_NUMBER], 'rents, fees, wallets, the least fee, the unit price, the two limits and the pool\'s numbers'
first_slot, last_slot = int(info['first_slot']), int(info['last_slot']); assert 64 < first_slot < last_slot < FAR - 100_000, 'the slots of the run'
# The ring as every note of it carries it: the commitment to the program id. The run says the same.
RING = hash_bytes(RING_ID); assert (fx / 'ring.txt').read_text() == f'{RING_ID.hex()} {RING:064x}\n' and RING != 0, 'ring.txt: the program id and what a note carries of it'

# ----- the program: revision 7, as the V62A gate built it -----
# The candidate holds the source of revision 7 as the sealed V62A run has it, beside the source of the program that
# ran here. They are one file: this gate changes nothing of the program and builds none. (The V62A gate made
# revision 7 of revision 6 by six changes, which its checker wrote out.)
def edited(old, edits, what):
    for a, b in edits: assert old.count(a) == 1, f'{what}: {a[:60]!r} is in it {old.count(a)} times'; old = old.replace(a, b)
    return old
source = (c / 'program/src/lib.rs').read_text(); old_source = (c / 'reference/v62a/lib.rs').read_text()
assert hashlib.sha256(old_source.encode()).hexdigest() == '98787b8f7db53dcd5522ae16f5b073f79db00ab81623c4688c6130e878ae94cc', 'the program source kept for reference is not the source of revision 7 that V62A built'
assert source == old_source, 'the program is not revision 7 as the V62A gate built it'
# What the door for a wallet's own notes does, in the order it does it: the pool's instruction behind its byte;
# the rail; no public transfer of a token; no output the pool's own test counts as marked; then the pool. Nothing
# else in the source gives the two codes, and nothing else hands a transaction of a wallet's own notes to the pool.
DOOR_THREE = '''    if data.len()<2||data[1]!=tag::RING_TRANSACT{return Err(err(7403))}
    let (rail,token,marked)={let tx=TransactIxDataRef::from_bytes(&data[2..]).map_err(|_|err(7404))?;
        (matches!(tx.circuit,CircuitId::ConfidentialRingEddsa(..)|CircuitId::AnonymousRingEddsa(..)),tx.interface_transfers.iter().any(|t|t.is_spl()),tx.outputs.iter().any(|o|o.data.is_some_and(is_confidential_encrypted_output)))};
    if !rail{return Err(err(7404))}
    if token{return Err(err(7405))}
    if marked{return Err(err(7406))}
    call_pool(pid,accounts,accounts,data[1..].to_vec(),None)
'''
assert source.count(DOOR_THREE) == 1 and source.count('err(7405)') == 1 and source.count('err(7406)') == 1 and source.count('        3=>plain_transact(pid,accounts,data),') == 1 and source.count('plain_transact(') == 2 and source.count('is_confidential_encrypted_output') == 2, "the door for a wallet's own notes, as the source has it"
# The two doors of a market take no public transfer at all, as before: one line says so for both.
assert source.count('if !rail||!tx.interface_transfers.is_empty()||!tx.messages.is_empty()||tx.data_hash.is_some()||tx.ring_data_hash.is_some(){return Err(err(code))}') == 1 and source.count('signable(') == 3, 'what a door of a market signs'
def constant(name):
    m = re.search(r'^const ' + name + r':\[u8;32\]=\[([0-9,]+)\];$', source, re.M); assert m, f'the program source does not state {name}'; return bytes(int(v) for v in m.group(1).split(','))
for text in ('const ID:Pubkey=Pubkey::new_from_array([84;32]);', 'const POOL_SEED:&[u8]=b"ghost-v49-market";', 'const ST_SEED:&[u8]=b"ghost-v49-stage";', 'const SUPPLY:u64=1_000_000_000_000_000;', 'const TIERS:[u64;3]=[200,300,400];',
             'compile_error!("TEST ONLY: seeded verifying keys and synthetic keys; never deploy");', 'const PLEN:usize=1008;', 'const ST_CHUNK:usize=900;', f'const ST_MAX:usize={LARGEST};',
             f'        {MARKET_DOOR}|{MARKET_DOOR + WITH_PAYLOAD}=>market_door(pid,accounts,data),', f'        {REFUND_DOOR}|{REFUND_DOOR + WITH_PAYLOAD}=>refund_door(pid,accounts,data),',
             f'    let carried=data[0]=={MARKET_DOOR + WITH_PAYLOAD};', f'    let carried=data[0]=={REFUND_DOOR + WITH_PAYLOAD};', 'const FRESH:usize=32+1+8+8+32+7*32+4*32;'):
    assert source.count(text) == 1, f'the program source does not state {text}'
assert (c / 'verifier/src/lib.rs').read_text().count('pub const PROOF_BYTES: usize = 256;') == 1 and 32 + 1 + 8 + 8 + 32 + 7 * 32 + 4 * 32 == 433, 'a proof is 256 bytes; what is new of a statement is 433'
# A door that carries its payload takes no more and no less of it than a stage holds: more than a proof, at most
# the largest. The source says both bounds in one line for each door, before anything else is read.
assert source.count('if carried{if data.len()<=1+FRESH+PROOF_BYTES||data.len()>1+FRESH+ST_MAX||accounts.len()<7{return Err(err(7430))}}') == 1 and source.count('if carried{if data.len()<=73+PROOF_BYTES||data.len()>73+ST_MAX||accounts.len()<6{return Err(err(7440))}}') == 1, 'the bounds of a payload that comes with its door'
assert constant('RING_FIELD') == le32(RING) and constant('PLATFORM') == le32(wallets['platform']['owner']) and constant('MODULUS') == le32(R), 'the ring, the platform and the field order in the program source'
market_vk = (c / 'verifier/market.verifying_key.solana.bin').read_bytes(); refund_vk = (c / 'verifier/refund.verifying_key.solana.bin').read_bytes()
assert (len(market_vk), len(refund_vk)) == (448 + 34 * 64, 448 + 7 * 64), 'the two verifying keys: 33 and 6 public fields'
# The service's own source: it is a program of its own, and the harness holds none of it.
service_source = (c / 'host/src/service.rs').read_text(); harness_source = (c / 'host/tests/signed_service.rs').read_text(); binary_source = (c / 'host/src/bin/ghost-service.rs').read_text(); core_source = (c / 'host/src/core.rs').read_text()
node_source = (c / 'host/src/node.rs').read_text(); door_source = (c / 'host/src/door.rs').read_text()
assert harness_source.count('include!(') == 1 and 'include!("../src/core.rs");' in harness_source and '#[path' not in harness_source and not re.search(r'^\s*(pub )?mod ', harness_source, re.M), 'the harness includes the common code and nothing of the service'
assert [l for l in binary_source.splitlines() if l and not l.startswith('//')] == ['#![allow(dead_code,unused_imports)]', 'include!("../core.rs");', 'include!("../node.rs");', 'include!("../door.rs");', 'include!("../service.rs");', 'fn main(){serve()}'], 'the service binary: the common code, the client for a node, the front door, the service, and nothing else'
assert 'Mollusk' not in service_source + node_source + door_source and 'mollusk' not in core_source.lower(), 'the service knows no simulated ledger'
# The service is the service of V62A with the changes written out here, and its client for a node is V62A's with
# the changes written out here: the candidate holds both of the sealed V62A run beside the files that run here.
# The common code, the front door and the lines that put the binary together are V62A's, unchanged. What the
# service decides for a market is the text that passed V50A to V62A: no change below touches it. What is new is
# how the service comes to know what the ledger holds.
SERVICE_EDITS = [
    ('// One thread owns everything it knows.\n',
     "// Since V68A it reads the ledger in one of two ways, as it is told when it is started. `blocks`: every block, as\n// before. `names`: it asks its node which transactions named the pool or this program, and reads those and no\n// others; a ledger that others write to makes two or three blocks a second, and nearly none of them holds anything\n// for the service. What a node names is its word for what the ledger holds, so by names the service holds its\n// tree against the ledger's at every look, not once in a life. If the two differ, the node named less than the\n// ledger holds: the service cuts its record back to the last place at which the two were the same, writes down\n// that every block from there is to be read, and ends that life (exit code 4). Started again, it reads them.\n// It does the same when its node names a transaction late, one of a slot the service has read already: then the\n// record is cut back to the last such place before that slot.\n// One thread owns everything it knows.\n"),
    ('/// one for every block that held something for it, whole; one for a while in which there was nothing. Each line\n',
     "/// one for every block that held something for it, whole; one for a while in which there was nothing; and, of a\n/// service that reads by names, one for each place at which its tree was the ledger's (HELD: it holds one byte,\n/// 0 if the tree was held against the tree account there, 1 if every block up to there was read) and one where it\n/// went back (REREAD: it holds the slot up to which every block is to be read, and how often in a row). Each line\n"),
    ('const BEGAN:u8=0;const BLOCK:u8=1;const NOTHING:u8=2;\n',
     'const BEGAN:u8=0;const BLOCK:u8=1;const NOTHING:u8=2;const HELD:u8=3;const REREAD:u8=4;\n'),
    ('    tree:Leaves,first:Tree,record:Option<Record>,checked:bool,indexer:Option<SprIndexer>,',
     '    tree:Leaves,first:Tree,record:Option<Record>,checked:bool,names:bool,exact:u64,backs:u8,place:Option<(u64,[u8;32],u64)>,places:Vec<(u64,[u8;32],u64)>,indexer:Option<SprIndexer>,'),
    ('least_fee:u64,step:u64,digits:u32,indexer:Option<SprIndexer>)->Self{\n',
     'least_fee:u64,step:u64,digits:u32,indexer:Option<SprIndexer>,names:bool)->Self{\n'),
    ('record:None,checked:false,indexer,doubt:None,',
     'record:None,checked:false,names,exact:0,backs:0,place:None,places:Vec::new(),indexer,doubt:None,'),
    ('                (NOTHING,1..)=>{}\n                _=>break,\n            }\n            (at,chain,slot)=(next,hash,of);\n',
     "                (NOTHING,1..)=>{}\n                (HELD,1..)=>{if holds==[0]{self.backs=0;}else if holds!=[1]{break}}\n                (REREAD,1..)=>{if holds.len()!=9{break}self.exact=n64(&holds[..8]);self.backs=holds[8];}\n                _=>break,\n            }\n            // A place the record can be cut back to: where it began, and wherever its tree was the ledger's.\n            if kind==BEGAN||kind==HELD{self.place_at((next as u64,hash,of));}\n            (at,chain,slot)=(next,hash,of);\n"),
    ('        link.node.next=self.record.as_ref().unwrap().slot+1;\n    }\n',
     '        if self.place.is_none(){self.mark();}\n        link.node.next=self.record.as_ref().unwrap().slot+1;\n    }\n    /// The end of the record as it stands is a place it can be cut back to.\n    fn mark(&mut self){let r=self.record.as_ref().expect("the record");self.place_at((r.file.metadata().expect("the record").len(),r.chain,r.slot));}\n    /// A place the record can be cut back to: how long the record is there, what its lines chain to, and its slot.\n    /// The last one is where a tree that is not the ledger\'s is cut back to. The last one before a slot is where\n    /// the record is cut back to when the node names a transaction of that slot late. A node is found out if it\n    /// is late by WINDOW slots or less, so the places of that many slots are kept, and one that is older.\n    fn place_at(&mut self,p:(u64,[u8;32],u64)){\n        self.place=Some(p);self.places.push(p);\n        while self.places.len()>2&&self.places[1].2+WINDOW<p.2{self.places.remove(0);}\n    }\n    /// (By names.) What the node named is not what the ledger holds: less, so that the tree read is not the\n    /// ledger\'s; or late, a transaction of a slot the service had read already (`late`: that slot). The record\n    /// is cut back to the last place at which the tree read was the ledger\'s -- to the last such place before\n    /// the slot of a late transaction --, a line says that every block from there up to this look is to be read,\n    /// and this life ends: the next one reads them.\n    fn back(&mut self,late:Option<u64>)->!{\n        let (len,chain,slot)=match late{\n            Some(of)=>*self.places.iter().rev().find(|p|p.2<of).unwrap_or(&self.places[0]),\n            None=>self.place.expect("where the record began"),\n        };\n        let (now,backs)=(self.at,self.backs+1);\n        {use std::io::Seek as _;let r=self.record.as_mut().expect("the record");r.file.set_len(len).expect("the record");r.file.seek(std::io::SeekFrom::End(0)).expect("the record");(r.chain,r.slot)=(chain,slot);}\n        let mut holds=now.to_le_bytes().to_vec();holds.push(backs);self.keep(REREAD,slot,&holds);\n        match late{\n            Some(of)=>{\n                self.note("back",now,&format!("to={slot} every_block_to={now} in_a_row={backs} late={of}"),"the_node_named_a_transaction_late");\n                eprintln!("the node of this service named a transaction of slot {of} only after the service had read that slot: it goes back to slot {slot} and ends; started again, it reads every block from there to slot {now}");\n            }\n            None=>{\n                self.note("back",now,&format!("to={slot} every_block_to={now} in_a_row={backs}"),"the_node_named_less_than_the_ledger_holds");\n                eprintln!("the tree this service read by what its node named is not the ledger\'s: it goes back to slot {slot} and ends; started again, it reads every block from there to slot {now}");\n            }\n        }\n        std::process::exit(4);\n    }\n'),
    ('    fn sync(&mut self,link:&mut Link)->u64{\n        let held=if self.checked{None}else{let (seen,account)=link.node.account_at(&self.e.tree);account.map(|a|(seen,frontier(&a.2,&self.e.tree)))};\n        let now=link.slot();self.at=now;let mut read=link.node.blocks(now).into_iter().peekable();\n        while let Some((slot,mut groups))=read.next(){\n            while read.peek().is_some_and(|(next,_)|*next==slot){groups.extend(read.next().unwrap().1);}\n            groups.retain(|g|std::iter::once(&g.outer).chain(&g.inner).any(|i|i.program_id==self.e.app||i.program_id==self.e.spp));\n            if groups.is_empty(){continue}\n            if let Some((seen,tree))=&held{if slot>*seen{self.check(tree);}}\n            self.keep(BLOCK,slot,&groups_bytes(&groups));self.number(link,slot,&groups);self.block(slot,&groups);\n        }\n        if let Some((seen,tree))=&held{if now>=*seen{self.check(tree);}}\n        if self.record.as_ref().is_some_and(|r|now>=r.slot+MARK){self.keep(NOTHING,now,&[]);}\n        self.show(now/self.step);now\n    }\n',
     '    /// By names the tree is held against the ledger\'s at every look, not once in a life; an answer for the tree\n    /// account from before the slot the record stands at says nothing, and is not used. And by names there are\n    /// two readings in a look: every block up to the slot a life that went back wrote down, if there is one; then\n    /// what the node names of the pool and of the GHOST program. If it names, among them, a transaction of a slot\n    /// this life has read by names already, the node was late with it: back, as for a tree that is not the\n    /// ledger\'s, but to a place before that slot.\n    fn sync(&mut self,link:&mut Link)->u64{\n        if self.names{self.checked=false;}\n        let held=if self.checked{None}else{let (seen,account)=link.node.account_at(&self.e.tree);account.filter(|_|!self.names||seen>=self.record.as_ref().unwrap().slot).map(|a|(seen,frontier(&a.2,&self.e.tree)))};\n        let now=link.slot();self.at=now;let again=self.names&&link.node.next<=self.exact;\n        for reading in 0..2{\n            let read=match (reading,self.names){\n                (0,false)=>link.node.blocks(now),\n                (0,true) if again=>link.node.blocks(now.min(self.exact)),\n                (1,true) if link.node.next<=now=>link.node.named_blocks(now,&[self.e.spp,self.e.app]),\n                _=>vec![],\n            };\n            // (By names.) A transaction of a slot read already, named only now: nothing of this look is read.\n            if let Some(of)=link.node.late.take(){\n                if self.backs<2{self.back(Some(of))}\n                self.note("stop",now,"record","its_node_named_a_transaction_late_the_third_time_in_a_row");\n                eprintln!("the node of this service named a transaction of slot {of} only after the service had read that slot, the third time in a row; its record in {} cannot follow this node; it stops",self.work.display());std::process::exit(3);\n            }\n            let mut read=read.into_iter().peekable();\n            while let Some((slot,mut groups))=read.next(){\n                while read.peek().is_some_and(|(next,_)|*next==slot){groups.extend(read.next().unwrap().1);}\n                groups.retain(|g|std::iter::once(&g.outer).chain(&g.inner).any(|i|i.program_id==self.e.app||i.program_id==self.e.spp));\n                if groups.is_empty(){continue}\n                if let Some((seen,tree))=&held{if slot>*seen{self.check(*seen,tree);}}\n                self.keep(BLOCK,slot,&groups_bytes(&groups));self.number(link,slot,&groups);self.block(slot,&groups);\n            }\n            // Every block a life that went back was to read is read: that is a place to go back to.\n            if reading==0&&again&&link.node.next>self.exact{let to=self.exact;self.keep(HELD,to,&[1]);self.mark();self.exact=0;}\n        }\n        if let Some((seen,tree))=&held{if now>=*seen{self.check(*seen,tree);}}\n        if self.record.as_ref().is_some_and(|r|now>=r.slot+if self.names{MARK*256}else{MARK}){self.keep(NOTHING,now,&[]);}\n        self.show(now/self.step);now\n    }\n'),
    ('    fn check(&mut self,ledger:&(u64,[u8;32],Vec<[u8;32]>)){\n        if self.checked{return}self.checked=true;if (ledger.0,ledger.1)==(self.tree.leaves,self.tree.root()){return}\n',
     '    /// (By names: if they are the same, this is a place to go back to, written down when the record has grown\n    /// since the last one. If they are not, and not every block since that place was read, the node named less\n    /// than the ledger holds: back, and the next life reads every block. The third time in a row it stops.)\n    fn check(&mut self,seen:u64,ledger:&(u64,[u8;32],Vec<[u8;32]>)){\n        if self.checked{return}self.checked=true;\n        if (ledger.0,ledger.1)==(self.tree.leaves,self.tree.root()){\n            if self.names&&self.place.is_none_or(|p|p.0!=self.record.as_ref().unwrap().file.metadata().expect("the record").len()){self.keep(HELD,seen,&[0]);self.mark();self.backs=0;}\n            return\n        }\n        if self.names&&seen>self.exact&&self.backs<2{self.back(None)}\n'),
    ('    if a.len()!=16{eprintln!("usage: ghost-service <master secret file>',
     '    if a.len()!=17{eprintln!("usage: ghost-service <master secret file>'),
    ('<indexer of the pool, as http://host:port, or -: none> <refund relation folder>");std::process::exit(2);}\n',
     '<indexer of the pool, given as the node is, or -: none> <refund relation folder> <how the ledger is read: `blocks`, every block; or `names`, what the node names of the pool and of this program>");std::process::exit(2);}\n    let names=match a[16].as_str(){"blocks"=>false,"names"=>true,other=>{eprintln!("the ledger is read by `blocks` or by `names`, not by `{other}`");std::process::exit(2)}};\n'),
    ('a[6].parse().expect("the least fee"),step,digits,indexer);\n',
     'a[6].parse().expect("the least fee"),step,digits,indexer,names);\n'),
    ('    s.note("start",0,&format!("door={door} every={} step={step} digits={digits} indexer={} record={} leaves={}",every.as_millis(),u8::from(asks),s.record.as_ref().unwrap().slot,s.tree.leaves),"-");\n',
     '    s.note("start",0,&format!("door={door} every={} step={step} digits={digits} indexer={} record={} leaves={}{}",every.as_millis(),u8::from(asks),s.record.as_ref().unwrap().slot,s.tree.leaves,if names{" reads=names"}else{""}),"-");\n'),
    ('<node, as http://host:port> ',
     '<node: as http://host:port if it is on this machine, else as file:<path>, the first line of a file only its owner can read> '),
    ("/// The service's process. It opens its door, says where, and then one thread does everything, again and again:\n",
     '/// (V68A) Where the service\'s node is, or the pool\'s indexer: an address that may carry a key of whoever pays for\n/// it. Given as `file:<path>`, it is the first line of a file nobody but its owner can read; a file others can read\n/// is not taken, as with the master secret. Given in the open, it is taken only if it is of this machine: what\n/// stands on a command line, whoever can list the processes of the machine can read. Nothing the service says, at\n/// its start or later, holds the address.\nfn given(what:&str,value:&str)->String{\n    let Some(path)=value.strip_prefix("file:") else{\n        let host=value.strip_prefix("http://").unwrap_or("").split([\'/\',\'?\']).next().unwrap_or("");\n        let of_this_machine=["127.0.0.1","localhost","[::1]"].iter().any(|h|host==*h||host.strip_prefix(h).is_some_and(|p|p.len()>1&&p.starts_with(\':\')&&p[1..].bytes().all(|b|b.is_ascii_digit())));\n        if !of_this_machine{refuse(format!("the address of the {what} was given in the open, and it is not of this machine: this service takes such an address as file:<path>, the first line of a file nobody but its owner can read"))}\n        return value.to_string()\n    };\n    #[cfg(unix)]{use std::os::unix::fs::PermissionsExt as _;\n        let mode=fs::metadata(path).unwrap_or_else(|e|refuse(format!("the file {path}, which is to hold the address of the {what}, cannot be read: {e}"))).permissions().mode()&0o777;\n        if mode&0o077!=0{refuse(format!("the file {path}, which holds the address of the {what}, can be read by others than its owner (its mode is {mode:o}): this service does not take an address from it"))}}\n    let text=fs::read_to_string(path).unwrap_or_else(|e|refuse(format!("the file {path}, which is to hold the address of the {what}, cannot be read: {e}")));\n    let line=text.lines().next().unwrap_or("").trim();\n    if !(line.starts_with("http://")||line.starts_with("https://")){refuse(format!("the first line of the file {path} is not the address of the {what}, as http://... or https://..."))}\n    line.to_string()\n}\nfn refuse(why:String)->!{eprintln!("{why}");std::process::exit(2)}\n/// The service\'s process. It opens its door, says where, and then one thread does everything, again and again:\n'),
    ('    let indexer=(a[14]!="-").then(||SprIndexer::new(&a[14]));let asks=indexer.is_some();\n',
     '    let (node_at,indexer_at)=(given("node",&a[7]),(a[14]!="-").then(||given("indexer of the pool",&a[14])));\n    let indexer=indexer_at.as_deref().map(|at|SprIndexer::new(at));let asks=indexer.is_some();\n'),
    ('    let mut link=Link{node:Node::new(&a[7],0)};',
     '    let mut link=Link{node:Node::new(&node_at,0)};'),
]
NODE_EDITS = [
    ("// V54B: the service's own client for a node of the ledger. It speaks the JSON-RPC any node of the network answers,\n// over HTTP, and nothing else: no indexer, no service of the pool's maker. It asks six things: the newest slot the\n// ledger has confirmed, an account, the block of a slot, a recent blockhash, that a transaction be taken, and what\n// became of one. Everything it is told is somebody else's word: the service proves against it, and a proof against a\n// ledger that is not the real one is refused by the real one.\n",
     "// V68A: the service's own client for a node of the ledger. It speaks the JSON-RPC any node of the network answers,\n// over HTTP, and nothing else: no indexer, no service of the pool's maker. It asks eight things: the newest slot the\n// ledger has confirmed, an account, the block of a slot, a recent blockhash, that a transaction be taken, and what\n// became of one; and, since V68A, which transactions named an address, and one transaction by its name. With the\n// last two it can read what concerns the service without reading every block: a ledger that others write to makes\n// two or three blocks a second, and nearly none of them holds anything for the service. Everything it is told is\n// somebody else's word: the service proves against it, and a proof against a ledger that is not the real one is\n// refused by the real one.\n"),
    ('    fn call(&mut self,method:&str,params:Value)->Result<Value,Unheard>{\n        self.asked+=1;let body=json!({"jsonrpc":"2.0","id":self.asked,"method":method,"params":params}).to_string();\n        let silent=|why:String|Unheard{code:0,text:format!("{method}: {why}"),data:Value::Null};\n        let text=self.http.post(&self.url).header("Content-Type","application/json").body(body).send().and_then(|r|r.text()).map_err(|e|silent(format!("the node did not answer: {e}")))?;\n        let mut v:Value=serde_json::from_str(&text).map_err(|e|silent(format!("the node answered something that is no JSON: {e}")))?;\n        if let Some(e)=v.get("error").filter(|e|!e.is_null()){\n            return Err(Unheard{code:e["code"].as_i64().unwrap_or(0),text:format!("{method}: {}",e["message"].as_str().unwrap_or("an error without a text")),data:e["data"].clone()})\n        }\n        Ok(v["result"].take())\n    }\n',
     '    /// One question, and its answer or what was no answer. A node that many ask says at times that it was asked\n    /// too often, or is not there for a moment. Such a question is asked again, up to five times and for twenty\n    /// seconds at most, each time after a longer wait, before it counts as unanswered: by names the service asks\n    /// for many transactions in a row, and a node that counts its questions would end it at the first it refuses.\n    /// A transaction is handed in once: whether to hand it in again is the service\'s to decide, and it does.\n    fn call(&mut self,method:&str,params:Value)->Result<Value,Unheard>{\n        self.asked+=1;let body=json!({"jsonrpc":"2.0","id":self.asked,"method":method,"params":params}).to_string();\n        let silent=|why:String|Unheard{code:0,text:format!("{method}: {why}"),data:Value::Null};\n        let (tries,began)=(if method=="sendTransaction"{1}else{6},Instant::now());let mut last=silent("it was not asked".to_string());\n        for n in 0..tries{\n            if n>0{if began.elapsed()>Duration::from_secs(20){break}std::thread::sleep(Duration::from_millis(100<<n));}\n            let (status,text)=match self.http.post(&self.url).header("Content-Type","application/json").body(body.clone()).send().and_then(|r|{let s=r.status().as_u16();r.text().map(|t|(s,t))}){\n                Ok(heard)=>heard,\n                // (Without the address it was sent to: the address of a node that is paid for carries a key.)\n                Err(e)=>{last=silent(format!("the node did not answer: {}",e.without_url()));continue}\n            };\n            let parsed=serde_json::from_str::<Value>(&text);\n            // Asked too often, or not there for a moment, by the status of the answer.\n            if status==429||((500..600).contains(&status)&&parsed.is_err()){last=silent(format!("the node answered with the status {status}"));continue}\n            let mut v=match parsed{Ok(v)=>v,Err(e)=>return Err(silent(format!("the node answered something that is no JSON: {e}")))};\n            if let Some(e)=v.get("error").filter(|e|!e.is_null()){\n                let code=e["code"].as_i64().unwrap_or(0);\n                last=Unheard{code,text:format!("{method}: {}",e["message"].as_str().unwrap_or("an error without a text")),data:e["data"].clone()};\n                // Asked too often, in the node\'s own words for it.\n                if code==-32429||code==429{continue}\n                return Err(last)\n            }\n            return Ok(v["result"].take())\n        }\n        Err(last)\n    }\n'),
    ('struct Node{url:String,http:reqwest::blocking::Client,asked:u64,next:u64}\n',
     '/// (By names. `seen`: of each address it asked about, the names it was given in the last WINDOW slots it read, and\n/// the newest name older than those: the next question for that address asks for nothing older than that one, for\n/// an address many write to has thousands of names a day. `floor`: the first slot this client read by names.\n/// `late`: the slot of a transaction that succeeded and that the node named only after this client had read past\n/// its slot, if there is one: whoever uses the client has not read it, and has to go back.)\nstruct Node{url:String,http:reqwest::blocking::Client,asked:u64,next:u64,seen:Vec<(Pubkey,Vec<(u64,String)>,Option<String>)>,floor:Option<u64>,late:Option<u64>}\n/// For how many slots back the client asks, at every look, for names it has been given already: a node that names\n/// a transaction that much late, or less, is found out.\nconst WINDOW:u64=100;\n'),
    ('        Node{url:url.to_string(),http:b.build().expect("an HTTP client"),asked:0,next:first}\n',
     '        Node{url:url.to_string(),http:b.build().expect("an HTTP client"),asked:0,next:first,seen:Vec::new(),floor:None,late:None}\n'),
    ('    /// Hands one signed transaction to the node. The node runs it once before it takes it, against what the ledger\n',
     '    /// The names of the transactions that succeeded and that named `address`, in the slots `from` to `upto`, each\n    /// with its slot. The node is asked as of slot `upto` or later: one that has not come that far says so and is\n    /// asked again, and one that stays behind for a minute ends the process, as any node does that gives no\n    /// answer. An answer holds a thousand names at most, the newest first: the next is asked for from where the\n    /// one before ended.\n    /// A node can be late with a name: it says it has come as far as a slot, and names a transaction of that slot\n    /// only when it is asked the next time. So the client asks again, at every look, for the names of the last\n    /// WINDOW slots it has read, and holds what it is given against what it was given before. A transaction that\n    /// succeeded, in a slot it had read, with a name it was not given: its slot is kept in `late`. (One that\n    /// failed changed nothing, and is passed over.) Nothing older than the window is asked for: the newest name\n    /// that has left it is where the node may stop, and a node that does not know that name answers as if it had\n    /// not been said, and the slots decide. What a life read before it read by names it is not asked for.\n    fn named(&mut self,address:&Pubkey,from:u64,upto:u64)->Vec<(u64,String)>{\n        let floor=*self.floor.get_or_insert(from);let stop=floor.max(from.saturating_sub(WINDOW));\n        let at=self.seen.iter().position(|s|s.0==*address).unwrap_or_else(||{self.seen.push((*address,Vec::new(),None));self.seen.len()-1});\n        let until=self.seen[at].2.clone();let (mut met,mut before)=(Vec::new(),None::<String>);\n        loop{\n            let mut how=json!({"limit":1000,"commitment":"confirmed","minContextSlot":upto});\n            if let Some(b)=&before{how["before"]=json!(b);}\n            if let Some(u)=&until{how["until"]=json!(u);}\n            let mut behind=0;\n            let page=loop{match self.call("getSignaturesForAddress",json!([address.to_string(),how.clone()])){\n                Ok(p)=>break p,\n                // Not that far yet.\n                Err(e) if e.code==-32016&&behind<600=>{behind+=1;std::thread::sleep(Duration::from_millis(100));}\n                Err(e)=>panic!("{}",e.text),\n            }};\n            let page=page.as_array().unwrap_or_else(||panic!("getSignaturesForAddress: an answer that is no list")).clone();\n            let mut done=page.len()<1000;\n            for e in &page{\n                let (slot,name)=(e["slot"].as_u64().expect("the slot of a name"),e["signature"].as_str().expect("a name"));\n                if slot<stop{done=true;break}\n                if slot<=upto{met.push((slot,name.to_string(),e["err"].is_null()));}\n            }\n            if done{break}\n            before=page.last().and_then(|e|e["signature"].as_str()).map(str::to_string);\n        }\n        // The oldest first: what is new is kept as seen, and what is of a slot read before must have been seen.\n        let mut out=Vec::new();\n        for (slot,name,landed) in met.into_iter().rev(){\n            if slot>=from{if landed{out.push((slot,name.clone()));}self.seen[at].1.push((slot,name));}\n            else if landed&&!self.seen[at].1.iter().any(|s|s.1==name){self.late=Some(self.late.map_or(slot,|l|l.min(slot)));}\n        }\n        // What has left the window: the newest of it is the name the node may stop at, the next time.\n        let old=self.seen[at].1.iter().take_while(|s|s.0+WINDOW<=upto).count();\n        if old>0{self.seen[at].2=Some(self.seen[at].1[old-1].1.clone());self.seen[at].1.drain(..old);}\n        out\n    }\n    /// One transaction the ledger has confirmed, as a node hands it out: what a block holds of it.\n    fn transaction(&mut self,name:&str)->Value{\n        for _ in 0..600{\n            match self.call("getTransaction",json!([name,{"encoding":"json","commitment":"confirmed","maxSupportedTransactionVersion":1}])){\n                // Named, and not to be had yet: the node is still storing it.\n                Ok(Value::Null)=>{}\n                Ok(t)=>return t,\n                Err(e)=>panic!("{}",e.text),\n            }\n            std::thread::sleep(Duration::from_millis(100));\n        }\n        panic!("the node named the transaction {name} and did not hand it out within a minute")\n    }\n    /// The names of the transactions in the block of a slot, in the order the ledger ran them.\n    fn order(&mut self,slot:u64)->Vec<String>{\n        for _ in 0..600{\n            match self.call("getBlock",json!([slot,{"encoding":"json","transactionDetails":"signatures","rewards":false,"commitment":"confirmed","maxSupportedTransactionVersion":1}])){\n                Ok(Value::Null)=>{}\n                Ok(b)=>return b["signatures"].as_array().unwrap_or_else(||panic!("slot {slot}: a block without the names of its transactions")).iter().filter_map(|n|n.as_str().map(str::to_string)).collect(),\n                // Not there yet: the block is still being stored.\n                Err(e) if e.code==-32004||e.code==-32014=>{}\n                Err(e)=>panic!("{}",e.text),\n            }\n            std::thread::sleep(Duration::from_millis(100));\n        }\n        panic!("the node did not have the block of slot {slot} within a minute")\n    }\n    /// What `blocks` gives, asked for another way: of the blocks not read yet, up to slot `upto`, the transactions\n    /// that named one of `addresses`, in the order of the ledger. A transaction in which a program ran names that\n    /// program, so a node whose answers are whole leaves out nothing that a reader of whole blocks would keep of\n    /// these programs. Whether its answers are whole this client cannot know: whoever uses it holds what it read\n    /// against the ledger, and looks at `late` after every reading.\n    fn named_blocks(&mut self,upto:u64,addresses:&[Pubkey])->Vec<(u64,Vec<InstructionGroup>)>{\n        let mut names=std::collections::BTreeSet::new();\n        for a in addresses{let from=self.next;names.extend(self.named(a,from,upto));}\n        let names:Vec<(u64,String)>=names.into_iter().collect();let (mut out,mut i)=(Vec::new(),0);\n        while i<names.len(){\n            let slot=names[i].0;let mut of_slot:Vec<&String>=names[i..].iter().take_while(|n|n.0==slot).map(|n|&n.1).collect();i+=of_slot.len();\n            // Two in one slot: the block says which ran first.\n            if of_slot.len()>1{\n                let order=self.order(slot);\n                of_slot.sort_by_key(|n|order.iter().position(|o|o==*n).unwrap_or_else(||panic!("slot {slot}: the node named a transaction that the block it hands out does not hold")));\n            }\n            for name in of_slot{\n                let t=self.transaction(name);\n                assert!(t["slot"].as_u64()==Some(slot)&&t["meta"]["err"].is_null(),"the node hands out the transaction {name} as another than the one it named");\n                out.push((slot,groups_of(&t).unwrap_or_else(||panic!("slot {slot}: a transaction this client cannot read, so it cannot follow the tree past it"))));\n            }\n        }\n        self.next=self.next.max(upto+1);out\n    }\n    /// Hands one signed transaction to the node. The node runs it once before it takes it, against what the ledger\n'),
]
old_service = (c / 'reference/v62a/service.rs').read_text(); old_node = (c / 'reference/v62a/node.rs').read_text()
assert service_source == edited(old_service, SERVICE_EDITS, 'the service of V62A') and len(SERVICE_EDITS) == 18, 'the service is not the service of V62A with the changes this check lists'
assert node_source == edited(old_node, NODE_EDITS, 'the client for a node of V62A') and len(NODE_EDITS) == 5, 'the client for a node is not the client of V62A with the changes this check lists'
assert core_source == (c / 'reference/v62a/core.rs').read_text(), 'the common code is not the common code of V62A'
assert door_source == (c / 'reference/v62a/door.rs').read_text(), 'the front door is not the front door of V62A'
# The service, the client and the door of V62A are the files its gate pinned. (The common code kept for reference is
# held by this gate's own pins and by the sealed V62A candidate, not here.)
for kept, pinned in (('service.rs', 'f7cc049d31a5393e2a8559599948536f6558b063e27d02157bdaacee3e937e50'), ('node.rs', '00d170ec55064533e42fdb7cb046ad71ad6a9a5a12f1ec28037df952b23a830b'), ('door.rs', '69f14f9c607193c9ceef3a49a81b01b6f994f1e31a30030eab3942e09c8ded66')):
    assert hashlib.sha256((c / 'reference/v62a' / kept).read_bytes()).hexdigest() == pinned, f'{kept} kept for reference is not the one the V62A gate pinned'
assert binary_source == (c / 'reference/v62a/ghost-service.rs').read_text() and hashlib.sha256(binary_source.encode()).hexdigest() == '43e732af3177d31bbc0125049da992cc00d74a7f702b3158b046a009b548ee1c', 'the lines that put the service binary together are not those of V62A'
# Where the number of a token comes from, and where it goes: the common code takes it as it is given; the service
# takes it from the pool's registry account of the mint, which it asks its node for in one place, and gives it to
# every market it reads of and to every deposit it opens; no first byte of a mint is taken for a number anywhere.
assert 'mint_of' not in service_source + core_source + harness_source and 'u64::from(base[0])' not in core_source and core_source.count('fn token_of(base:&[u8;32],number:u64)->Mint{Mint::new(Address::new_from_array(*base),number)}') == 1 and core_source.count('token_of(') == 2, 'the common code takes the number of a token as it is given'
assert service_source.count('link.number(&self.e.spp,&mint,slot)') == 1 and service_source.count('self.number(link,') == 2 and service_source.count('self.node.account_at(&key)') == 1 and service_source.count('number_in(pool,mint,&owner,&data)') == 1 and service_source.count('self.numbers.insert(') == 1 and service_source.count('self.numbers.get(') == 2 and service_source.count('token_of(') == 2 and service_source.count('market_at(') == 1, 'the service takes the number of a token from the pool\'s registry on the ledger, and from nowhere else'
# One place signs: the common code, with the seed it is handed. The service hands it the seed the master gives; the
# harness hands it the seed of the client whose instruction it is, and never the service's. The client for a node
# signs nothing: it is handed a transaction that is signed.
calls = lambda text: len(re.findall(r'(?<![a-z_])signed\(', text))
assert core_source.count('sign_message') == 1 and 'sign_message' not in harness_source + service_source + node_source + door_source and (calls(service_source), calls(harness_source), calls(node_source), calls(door_source)) == (1, 1, 0, 0), 'who signs: the common code alone, called once by the service and once by the harness'
assert 'self.node.hand_in(&signed(signer,ix,&recent))' in service_source and service_source.count('&self.me.seed') == 1 and service_source.count('link.hand_in(') == 1, 'the service signs with its own seed, in one place'
assert 'let who=(0..SERVICE).find(|i|self.w[*i].solana==signers[0])' in harness_source and 'let tx=signed(&self.w[who].seed,ix,&recent)' in harness_source, 'the harness signs for the clients, and never for the service'
# The service builds two kinds of instruction and no other: the market door and the refund door, each carrying its
# payload.
assert service_source.count('market_door_with(') == 1 and service_source.count('refund_door_with(') == 1 and not re.search(r'(?<![a-z_])(staging|begin|write|cancel|market_door|refund_door|plain_door|deposit|create)\(&self\.e,', service_source), 'what the service builds'
# What is new in the service of V58A, each in one place. A refund is the one the common code builds for whoever
# knows the order: with no key of anybody, good from the slot after the order's last, paid to the address the
# order names. It is accepted by the relation's own rules before anything is proven; it is proven by the refund
# relation, and the statement the tool proved is the one built here; its door is the refund door with its payload,
# for the mint of the order's market, paid for by the service's wallet. An order is paid back only if its last
# slot is before the slot the service was told. A refund that cannot be built is the order's own fault: the order
# is kept back, and the turn goes on. The folder of the refund relation is the fifteenth thing the service is told.
# (How it is to read the ledger is the sixteenth, and the last: new in V68A, and held to further down.)
assert service_source.count('refund_of(&order,&spent,&market,me,None,order.expiry+1,payer,seed,leaves)') == 1 and service_source.count('refund_accepted(&r.app).then_some(r)') == 1 and service_source.count('refund_of(') == 1, 'the refund the service builds'
assert service_source.count('application_proof(&self.xark,&self.refund,&self.work,name,&json,"ghost-refund-verifier",REFUND_FIELDS)') == 1 and service_source.count('if wire[PROOF_BYTES..]!=public[..]{') == 2 and service_source.count('refund_door_with(&self.e,payer,&market.base,r.not_before,') == 1, 'how the service proves a refund, and the door it builds for it'
assert service_source.count('self.book[*i].order.expiry<slot&&!self.kept_back.contains(&self.book[*i].note.utxo_hash)') == 1 and service_source.count('self.kept_back.insert(subject)') == 1 and service_source.count('self.kept_back') == 2 and service_source.count('self.pay_back(link,i,&me,slot,&name)') == 1 and service_source.count('fn pay_back(') == 1, 'which orders the service pays back, and which it keeps back'
assert service_source.count('PathBuf::from(&a[15])') == 1 and service_source.count('a.len()!=17') == 1 and service_source.count('self.refund') == 1, 'where the service is told the folder of the refund relation'
# What the service asks a node: eight things, by the names every node of the network knows them by. Six are
# V62A's. Two are new: which transactions named an address, and one transaction by its name. It asks them all
# through one function; a transaction is handed in with a trial run first, against what the ledger has confirmed,
# and again as it is while the service waits for it.
ASKED = ['getAccountInfo', 'getBlock', 'getLatestBlockhash', 'getSignatureStatuses', 'getSignaturesForAddress', 'getSlot', 'getTransaction', 'sendTransaction']
assert sorted(set(re.findall(r'"((?:get|send|simulate|request)[A-Za-z]+)"', node_source))) == ASKED and node_source.count('self.http.post(') == 1 and 'Node' not in harness_source and not re.search(r'\b(Asked|open_door|DOORS)\b', harness_source) and 'reqwest' not in harness_source + service_source + core_source + door_source, 'what the service asks a node, and through what'
assert node_source.count('"preflightCommitment":"confirmed"') == 1 and node_source.count('"skipPreflight":true') == 1 and service_source.count('link.node.blocks(') == 2 and service_source.count('link.node.named_blocks(now,&[self.e.spp,self.e.app])') == 1 and service_source.count('named_blocks(') == 1 and '?LOG' not in service_source + node_source, 'how the service hands a transaction in, and that it reads the ledger itself: its blocks, or what its node names of the pool and of this program'
# The tree is followed from the pool's own record of a change, and a record counts where the pool's SDK says it
# does: the service asks the SDK's own functions for the parent of a record and for the record itself.
assert node_source.count('event_parent(g,') == 2 and node_source.count('reconstruct_general_event(parent,&ix.data)') == 1 and node_source.count('indexed_events_from_instruction_groups(*pool,') == 1 and service_source.count('changes_of(&self.e.spp,g)') == 1 and 'deposit_leaf(' not in service_source, 'how the service follows the tree'
# The front door is the door of V54A with one door more. It holds no state of the service and decides nothing: it
# knows the seven doors by name, takes one question a connection, and hands it to the service's one thread. The
# service opens it where it is told to, starts no other thread, and reads no line from anybody.
DOORS = [('GET', '/status'), ('POST', '/quote'), ('POST', '/market'), ('POST', '/register'), ('POST', '/claim'), ('POST', '/opening'), ('POST', '/work')]
assert re.findall(r'\("(GET|POST)","(/[a-z]+)"\)', door_source) == DOORS and sorted(set(re.findall(r'"(/[a-z]+)"', service_source))) == sorted(p for _, p in DOORS), 'the doors there are'
assert not re.search(r'\bService\b(?! Unavailable)', door_source) and 'std::thread::spawn' not in service_source + node_source and door_source.count('std::thread::spawn') == 2 and 'stdin' not in service_source + node_source + door_source, 'one thread owns the service; the door hands it questions and nothing else'
assert service_source.count('open_door(&a[10])') == 1 and len(re.findall(r'(?<![a-z])println!\(', service_source + node_source + door_source)) == 1 and 'TcpListener::bind(at)' in door_source, 'the service opens one door, where it is told to, and says so once'
# What is new in the service, each in one place. It asks an indexer one thing, through the pool's own client for
# one, and uses what it is told only if `holds` says it holds against the tree account. It proves against the tree
# it read, at the place `root_place` finds its root among the ledger's, and checks every path itself before a
# prover sees it. It writes its record through one function, which ends by making the file durable. It takes no
# master secret from a file others can read. And a quote is made from what is shown, never from a market's account.
assert service_source.count('.get_non_inclusion_proofs(') == 1 and service_source.count('let indexer=indexer_at.as_deref().map(|at|SprIndexer::new(at));') == 1 and service_source.count('SprIndexer::new(') == 1 and service_source.count('holds(p,n,tree_data,&self.e.tree)') == 1 and 'get_merkle_proofs' not in service_source, 'what the service asks an indexer, and that it checks the answer'
assert service_source.count('root_place(&tree_data,&self.e.tree,&self.tree.root())') == 2 and service_source.count('if climb(&n.utxo_hash,n.leaf_index,&path)!=root{return None}') == 1 and 'spend_proofs(' not in service_source, 'the tree the service proves against, and that it checks its own paths'
assert service_source.count('r.file.write_all(&whole).and_then(|_|r.file.sync_data())') == 1 and service_source.count('record.bin') == 2 and service_source.count('fn keep(') == 1, 'how the service writes its record'
assert service_source.count('if mode&0o077!=0{') == 2 and service_source.count('if mode&0o077!=0{eprintln!("the master secret file {} can be read by others than its owner') == 1 and service_source.count('std::process::exit(2)') == 4 and service_source.count('std::process::exit(3)') == 3 and service_source.count('std::process::exit(4)') == 1 and len(re.findall(r'std::process::exit\(', service_source + node_source + door_source)) == 8, 'a master secret file others can read is not taken; and when the service ends itself'
assert service_source.count('trade_row(&shown.state,bps,') == 1 and service_source.count('self.opened(link,') == 3, 'a quote is made from what the public is shown'
# What is new in the service of V68A, each in one place. It is told how to read the ledger, in a word, and takes
# no other word. By names it asks its node for what named the pool or this program, and for nothing else of the
# ledger but the blocks a life that went back wrote down. By names its tree is held against the ledger's at every
# look. A tree that is the ledger's is a place the record can be cut back to, and is written down as one. A tree
# that is not, by names, sends the service back in one place, which cuts the record, writes down up to which slot
# every block is to be read, and ends the process with 4; the third time in a row it is not sent back, and ends
# as a service by blocks does whose tree is another's, with 3. A transaction its client says was named late sends
# it back through the same place, to a place before the slot of that transaction: one of the places it keeps, those
# of the last WINDOW slots and one that is older.
assert service_source.count('let names=match a[16].as_str(){"blocks"=>false,"names"=>true,other=>{') == 1 and service_source.count('a[16]') == 1, 'how the service is told how to read the ledger'
assert service_source.count('const BEGAN:u8=0;const BLOCK:u8=1;const NOTHING:u8=2;const HELD:u8=3;const REREAD:u8=4;') == 1 and service_source.count('self.keep(HELD,') == 2 and service_source.count('self.keep(HELD,to,&[1]);self.mark();self.exact=0;') == 1 and service_source.count('self.keep(HELD,seen,&[0]);self.mark();self.backs=0;') == 1 and service_source.count('self.keep(REREAD,slot,&holds)') == 1 and service_source.count('self.keep(REREAD,') == 1, 'the two lines a record has since V68A, and where each is written'
assert service_source.count('if self.names{self.checked=false;}') == 1 and service_source.count('if self.names&&seen>self.exact&&self.backs<2{self.back(None)}') == 1 and service_source.count('self.back(') == 2 and service_source.count('fn back(&mut self,late:Option<u64>)->!{') == 1 and service_source.count('r.file.set_len(len)') == 1, 'by names the tree is held against the ledger at every look, and one place sends the service back'
assert service_source.count('if let Some(of)=link.node.late.take(){') == 1 and service_source.count('if self.backs<2{self.back(Some(of))}') == 1 and service_source.count('Some(of)=>*self.places.iter().rev().find(|p|p.2<of).unwrap_or(&self.places[0]),') == 1 and service_source.count('None=>self.place.expect("where the record began"),') == 1, 'a transaction that was named late sends the service back to a place before its slot'
assert service_source.count('fn place_at(&mut self,p:(u64,[u8;32],u64)){') == 1 and service_source.count('self.place=Some(p);self.places.push(p);') == 1 and service_source.count('while self.places.len()>2&&self.places[1].2+WINDOW<p.2{self.places.remove(0);}') == 1 and service_source.count('self.place=Some(') == 1 and service_source.count('self.place_at(') == 2, 'the places a record can be cut back to, and which of them are kept'
# The address of its node, and of the pool's indexer, is taken in one place: in the open only of this machine, and
# otherwise from a file nobody but its owner can read. Nothing the service or its client says holds it.
assert service_source.count('fn given(what:&str,value:&str)->String{') == 1 and service_source.count('let (node_at,indexer_at)=(given("node",&a[7]),(a[14]!="-").then(||given("indexer of the pool",&a[14])));') == 1 and service_source.count('Node::new(&node_at,0)') == 1 and service_source.count('a[7]') == 1 and service_source.count('a[14]') == 2 and service_source.count('fn refuse(why:String)->!{eprintln!("{why}");std::process::exit(2)}') == 1, 'how the service takes the address of its node and of the indexer'
assert service_source.count('if mode&0o077!=0{refuse(') == 1 and service_source.count('if !of_this_machine{refuse(') == 1 and service_source.count('["127.0.0.1","localhost","[::1]"]') == 1 and node_source.count('format!("the node did not answer: {}",e.without_url())') == 1 and node_source.count('self.url') == 1, 'an address in a file others can read is not taken, nor one of another machine in the open; and the client does not say where it sent a question'
assert service_source.count('(0,true) if again=>link.node.blocks(now.min(self.exact)),') == 1 and service_source.count('let again=self.names&&link.node.next<=self.exact;') == 1, 'a life that follows one that went back reads every block up to the slot that one wrote down'
# And in its client for a node: the question for the names of an address, asked as of the slot read up to, in parts
# of a thousand, for the last WINDOW slots read once more and for nothing older than the newest name that has left
# them; what is held of the answer: a transaction that succeeded, of a slot read before, with a name not given
# before, came late, and its slot is kept; one transaction by its name; the names of a block and nothing else of
# it, which say in what order two transactions of one slot ran.
assert node_source.count('fn named(&mut self,address:&Pubkey,from:u64,upto:u64)->Vec<(u64,String)>{') == 1 and node_source.count('json!({"limit":1000,"commitment":"confirmed","minContextSlot":upto})') == 1 and node_source.count('how["before"]=json!(b)') == 1 and node_source.count('how["until"]=json!(u)') == 1 and node_source.count('e.code==-32016') == 1, 'how the client asks which transactions named an address'
WINDOW = 100       # for how many slots back a client by names asks again for the names it was given: this check's own number
assert node_source.count('const WINDOW:u64=100;') == 1 and node_source.count('let floor=*self.floor.get_or_insert(from);let stop=floor.max(from.saturating_sub(WINDOW));') == 1 and node_source.count('if slot<stop{done=true;break}') == 1 and node_source.count('let until=self.seen[at].2.clone();') == 1, 'for how many slots back the client asks again, and where it stops'
assert node_source.count('else if landed&&!self.seen[at].1.iter().any(|s|s.1==name){self.late=Some(self.late.map_or(slot,|l|l.min(slot)));}') == 1 and node_source.count('self.late=') == 1 and node_source.count('let old=self.seen[at].1.iter().take_while(|s|s.0+WINDOW<=upto).count();') == 1 and node_source.count('if old>0{self.seen[at].2=Some(self.seen[at].1[old-1].1.clone());self.seen[at].1.drain(..old);}') == 1, 'what the client keeps of the names it was given, and when a name came late'
# A question the node does not answer because it was asked too often, or because it is away for a moment, is
# asked again in the one function every question goes through: six times at most, and a transaction once.
assert node_source.count('let (tries,began)=(if method=="sendTransaction"{1}else{6},Instant::now());') == 1 and node_source.count('if status==429||((500..600).contains(&status)&&parsed.is_err()){') == 1 and node_source.count('if code==-32429||code==429{continue}') == 1 and node_source.count('if began.elapsed()>Duration::from_secs(20){break}') == 1 and node_source.count('fn call(') == 1, 'when the client asks a question again'
assert node_source.count('fn named_blocks(') == 1 and node_source.count('fn order(') == 1 and node_source.count('fn transaction(') == 1 and node_source.count('"transactionDetails":"signatures"') == 1 and node_source.count('if of_slot.len()>1{') == 1 and node_source.count('let order=self.order(slot);') == 1, 'how the client reads what was named, and how it orders two of one slot'

# ----- hashes of the two relations, as V49A fixed them. The tags are ASCII: GHOSTORD, GHOSTMKC, ... -----
tag = lambda text: int.from_bytes(text.encode(), 'big')
ORDER_DOMAIN = tag('GHOSTORD'); assert ORDER_DOMAIN == 0x47484f53544f5244, 'the domain of an order hash'
def order_hash(o, w): return poseidon(ORDER_DOMAIN, o['side'], o['limit'], o['last_slot'], o['nonce'], poseidon(w['owner'], w['view']))
def config_hash(k): return poseidon(tag('GHOSTMKC'), *k)
def state_hash(k, x, phase, version, salt, kc): return poseidon(tag('GHOSTMKS'), config_hash(k), *x, phase, version, salt, kc)
def key_commitment(k): return poseidon(tag('GHOSTMKK'), k)
def next_pool_key(k): return poseidon(tag('GHOSTMKN'), k)
def pad(k, nonce, i): return poseidon(tag('GHOSTMKE'), k, nonce, i)
def result_pad(secret, nonce, i): return poseidon(tag('GHOSTMKR'), secret, nonce, i)
def commitment(owner, asset, amount, blinding, ring_data=0):
    """A note of the ring in tree 0, without application data: `owner` is the hash of its owner."""
    return poseidon(3, 0, hash_bytes(asset), amount, 0, poseidon(ring_data, RING), poseidon(owner, blinding))
def limbs(k): return [k[:16] + bytes(16), k[16:] + bytes(16)]
def config_of(m): return limbs(market_address[m]) + limbs(MINT[m]) + [le32(RING), le32(BPS[m]), le32(wallets['creator']['owner']), le32(wallets['platform']['owner'])]
# What the service derives from the master for a market: the pool key of each state. The first comes from the
# master and the market's address; every later one is the successor of the one before.
def service_key(m, version):
    k = tagged('pool key', master, market_address[m])
    for _ in range(1, version): k = next_pool_key(k)
    return k
OWN_KEY = {'t400': prf('creator-own-pool-key', 2)}      # the key its creator opens t400 with: hers, not the service's

# ----- the notes: every leaf of the tree, opened -----
# The run wrote the opening of each note somebody of it found on the ledger. Each is recomputed here: its
# commitment, and its nullifier under the nullifier secret of its owner (zero for a market's address).
note_rows = table('notes.tsv', 10); by_leaf = {}; N = len(note_rows); assert [r[0] for r in note_rows] == [str(i) for i in range(N)], 'notes.tsv: the notes in the order of their leaves'
for leaf, made_by, owner, asset, amount, blinding, carried, h, nullifier, what in note_rows:
    leaf = int(leaf); amount = int(amount); blinding = int(blinding, 16); assert leaf not in by_leaf and owner in wallets and 0 < blinding < R and 0 <= amount < 2**64, f'leaf {leaf}: notes.tsv'
    asset_bytes = SOL if asset == 'sol' else MINT[asset]; ring_data = 0 if carried == '-' else int(carried, 16); assert ring_data < R and (ring_data != 0) == (what in ('order', 'stray') and carried != '-'), f'leaf {leaf}: only an order note carries ring data'
    if what == 'outside':
        # A note of the default ring, made by a deposit sent to the pool itself: no ring is in it (where a ring's
        # note has the hash of its ring data and its ring, this has the hash of two zeros), and its blinding is no
        # secret: the pool derives it from the tree and the place of the leaf, with SHA-256, the first byte dropped.
        assert (asset, carried) == ('sol', '-') and blinding == be(b'\x00' + sha(b'Deposit' + tree + leaf.to_bytes(8, 'big'))[1:]), f'leaf {leaf}: the blinding the pool gives a deposit at this leaf'
        value = poseidon(3, 0, hash_bytes(SOL), amount, 0, poseidon(0, 0), poseidon(wallets[owner]['owner'], blinding))
    else: value = commitment(wallets[owner]['owner'], asset_bytes, amount, blinding, ring_data)
    assert f32(value).hex() == h, f'leaf {leaf} ({made_by}): the commitment of the opening'
    n = poseidon(value, blinding, wallets[owner]['secret']); assert f32(n).hex() == nullifier, f'leaf {leaf} ({made_by}): the nullifier'
    by_leaf[leaf] = dict(leaf=leaf, made_by=made_by, owner=owner, asset=asset, asset_bytes=asset_bytes, amount=amount, blinding=blinding, ring_data=ring_data, hash=value, nullifier=n, what=what)
assert sorted(by_leaf) == list(range(N)) and len({n['hash'] for n in by_leaf.values()}) == len({n['nullifier'] for n in by_leaf.values()}) == len({n['blinding'] for n in by_leaf.values()}) == N, 'every note has its own commitment, nullifier and blinding'
leaf_rows = table('leaves.tsv', 4); assert [(int(r[0]), r[3]) for r in leaf_rows] == [(i, f32(by_leaf[i]['hash']).hex()) for i in range(N)], 'leaves.tsv: the notes in the order of their leaves'
made = {}
for i in range(N): made.setdefault(by_leaf[i]['made_by'], []).append(by_leaf[i])
by_nullifier = {f32(n['nullifier']): n for n in by_leaf.values()}

# ----- the pool's wire formats, read byte by byte -----
class Reader:
    def __init__(self, data, what): self.d = data; self.i = 0; self.what = what
    def take(self, n):
        assert self.i + n <= len(self.d), f'{self.what}: the data ends early'
        self.i += n; return self.d[self.i - n:self.i]
    def u(self, n): return int.from_bytes(self.take(n), 'little')
    def option32(self):
        flag = self.u(1); assert flag in (0, 1), f'{self.what}: an option flag'
        return self.take(32) if flag else None
    def end(self): assert self.i == len(self.d), f'{self.what}: {len(self.d) - self.i} bytes nobody accounts for'
def read_deposit(data, what):
    """ring_deposit: the asset kinds, then per output the asset, a tag, the hidden owner's hash, the amount, the
    ring data hash, and a key, a salt and a ciphertext for the recipient."""
    r = Reader(data, what); kinds = []
    for _ in range(r.u(1)):
        k = r.u(1); assert k in (0, 1), f'{what}: asset kind'
        kinds.append(('token', r.u(1)) if k else ('sol', None))
    entries = []
    for _ in range(r.u(1)):
        asset = r.u(1); assert asset < len(kinds), f'{what}: asset index'
        entries.append({'asset': kinds[asset][0], 'tag': r.take(32), 'owner_utxo_hash': r.take(32), 'amount': r.u(8), 'ring_data_hash': r.take(32), 'key': r.take(33), 'salt': r.take(16), 'ciphertext': r.take(r.u(2))})
    r.end(); return kinds, entries
VARIANTS = {1: 'owner_signed', 3: 'anonymous'}
def read_transact(data, what):
    """ring_transact: what the proof commits to through the external data hash (expiry, the transaction's viewing
    key and salt, public transfers, the outputs with their tags and bodies, messages), then the private transaction
    hash, the circuit, the proof, the nullifiers and the roots."""
    r = Reader(data, what); t = {'expiry': r.u(8), 'viewing_key': r.take(33), 'salt': r.take(16)}
    assert r.u(1) == 0, f'{what}: no public transfer in this run'
    t['data_hash'] = r.option32(); t['ring_data_hash'] = r.option32(); t['outputs'] = []
    for _ in range(r.u(1)):
        o = {'hash': r.take(32)}; kind = r.u(1); assert kind == 0, f'{what}: every tag of this run is written out, none points at an account'
        o['tag'] = r.take(32); assert r.u(1) == 1, f'{what}: every output of this run carries a body'
        body = Reader(r.take(r.u(2)), what + ' body'); assert body.u(1) == 1 and body.u(4) == len(body.d) - 5, f'{what}: an encrypted body and its length'
        o['scheme'] = body.u(1); o['key'] = body.take(33); o['ciphertext'] = body.take(len(body.d) - body.i); t['outputs'].append(o)
    assert r.u(1) == 0, f'{what}: no message beside the outputs'
    t['private_tx_hash'] = r.take(32); variant = r.u(2); assert variant in VARIANTS, f'{what}: the circuit is one of the two ring circuits'
    t['rail'] = VARIANTS[variant]; t['shape'] = (r.u(1), r.u(1), r.u(1))
    if variant == 3: t['commitment'] = r.take(64); t['default_owner'] = (r.u(1), r.take(32))
    t['proof'] = r.take(192); t['inputs'] = [(r.take(32), r.u(1)) for _ in range(r.u(1))]; t['roots'] = [(r.u(2), r.u(2)) for _ in range(r.u(1))]
    r.end(); return t
# What revision 7 of the program asks of an instruction for a wallet's own notes, stated here from the bytes. The
# pool writes a public transfer as a byte for its kind -- 0 and 1 a deposit and a withdrawal of lamports, 2 and 3
# of a token -- eight bytes for its amount and, for a token, the bump of the pool's account for that token. It
# counts an output as marked for its default ring if the output's body is an encrypted body (a first byte of 1),
# states its own length rightly in the four bytes that follow, and begins with the scheme byte 3. A note of a ring
# has the scheme byte 4 there.
TOKEN_IN_THE_OPEN = 7405; MARKED = 7406; NOT_PROVED = 7008
def counts_as_marked(body): return len(body) >= 6 and body[0] == 1 and int.from_bytes(body[1:5], 'little') == len(body) - 5 and body[5] == 3
def at_the_door(data, what):
    """What the door for a wallet's own notes says of an instruction, by what the instruction says: the code it
    refuses it with, or nothing, and then the pool is asked."""
    assert data[:2] == bytes([3, 19]), f'{what}: the door, and the pool\'s ring_transact behind it'
    r = Reader(data[2:], what); r.take(8 + 33 + 16); legs = []
    for _ in range(r.u(1)):
        k = r.u(1); assert k in (0, 1, 2, 3), f'{what}: the kind of a public transfer'; legs.append((k, r.u(8), r.u(1) if k >= 2 else None))
    r.option32(); r.option32(); bodies = []
    for _ in range(r.u(1)):
        r.take(32); kind = r.u(1); assert kind in (0, 1), f'{what}: how a tag is written'; r.take(32 if kind == 0 else 1); flag = r.u(1); assert flag in (0, 1), f'{what}: whether an output carries a body'
        bodies.append(r.take(r.u(2)) if flag else None)
    if any(k >= 2 for k, _, _ in legs): return TOKEN_IN_THE_OPEN
    if any(b is not None and counts_as_marked(b) for b in bodies): return MARKED
    return None
def with_transfers(data, legs):
    """An order's instruction with public transfers added. An order names none: the count it carries is zero. It
    becomes their number, and each follows as the pool writes it."""
    at = 2 + 8 + 33 + 16; assert data[at] == 0, 'an order moves nothing in the open'
    return data[:at] + bytes([len(legs)]) + b''.join(bytes([k]) + amount.to_bytes(8, 'little') + (bytes([bump]) if k >= 2 else b'') for k, amount, bump in legs) + data[at + 1:]
def with_a_mark(data, j, fits=True):
    """An order's instruction with the body of output j marked for the pool's default ring: the scheme byte 3 where
    the ring's 4 stands. With `fits` false the length the body states is one more than it has."""
    r = Reader(data[2:], 'an order'); r.take(8 + 33 + 16); assert r.u(1) == 0; r.option32(); r.option32(); n = r.u(1); assert j < n, 'the output to mark'
    for i in range(n):
        r.take(32); assert r.u(1) == 0; r.take(32); assert r.u(1) == 1; size = r.u(2); at = 2 + r.i; body = bytearray(r.take(size))
        if i == j: break
    assert body[0] == 1 and int.from_bytes(body[1:5], 'little') == size - 5 and body[5] == 4 and not counts_as_marked(bytes(body)), 'the body of a note of the ring'
    body[5] = 3
    if not fits: body[1:5] = (size - 5 + 1).to_bytes(4, 'little')
    assert counts_as_marked(bytes(body)) == fits, 'a mark counts when its length fits, and not otherwise'; return data[:at] + bytes(body) + data[at + size:]
HEIGHT = 32; ZEROS = [0]
for _ in range(HEIGHT): ZEROS.append(poseidon(ZEROS[-1], ZEROS[-1]))
class Tree:
    def __init__(self): self.leaves = []; self.frontier = [0] * HEIGHT; self.root = ZEROS[HEIGHT]
    def append(self, leaf):
        index = len(self.leaves); self.leaves.append(leaf); node = leaf
        for level in range(HEIGHT):
            if index % 2 == 0: self.frontier[level] = node; node = poseidon(node, ZEROS[level])
            else: node = poseidon(self.frontier[level], node)
            index //= 2
        self.root = node

# ----- the ledger, instruction by instruction -----
# ----- signatures: Ed25519 as RFC 8032 has it, written here -----
ORDER = 2**252 + 27742317777372353535851937790883648493
def ed_point(b):
    y = int.from_bytes(b, 'little'); sign = y >> 255; y &= (1 << 255) - 1
    if y >= P: return None
    x2 = (y * y - 1) * pow(D * y * y + 1, P - 2, P) % P; x = pow(x2, (P + 3) // 8, P)
    if (x * x - x2) % P: x = x * pow(2, (P - 1) // 4, P) % P
    if (x * x - x2) % P or (x == 0 and sign): return None
    if (x & 1) != sign: x = P - x
    return (x, y, 1, x * y % P)
def ed_add(a, b):
    A = (a[1] - a[0]) * (b[1] - b[0]) % P; B = (a[1] + a[0]) * (b[1] + b[0]) % P; C = 2 * a[3] * b[3] * D % P; Z = 2 * a[2] * b[2] % P
    return ((B - A) * (Z - C) % P, (Z + C) * (B + A) % P, (Z - C) * (Z + C) % P, (B - A) * (B + A) % P)
def ed_mul(k, point):
    out = (0, 1, 1, 0)
    while k:
        if k & 1: out = ed_add(out, point)
        point = ed_add(point, point); k >>= 1
    return out
ED_BASE = ed_point((4 * pow(5, P - 2, P) % P).to_bytes(32, 'little'))
def ed_verify(public, message, signature):
    """Is this the signature of the key over the message? [s]B = R + [h]A, with h the hash of R, A and the message."""
    a, r, s_ = ed_point(public), ed_point(signature[:32]), int.from_bytes(signature[32:], 'little')
    if a is None or r is None or s_ >= ORDER: return False
    h = int.from_bytes(hashlib.sha512(signature[:32] + public + message).digest(), 'little') % ORDER
    left, right = ed_mul(s_, ED_BASE), ed_add(r, ed_mul(h, a))
    return (left[0] * right[2] - right[0] * left[2]) % P == 0 and (left[1] * right[2] - right[1] * left[2]) % P == 0
# A signature made here with a known seed verifies, and stops verifying when one bit of the message changes.
_seed = bytes(range(32)); _h = hashlib.sha512(_seed).digest(); _a = (int.from_bytes(_h[:32], 'little') & ((1 << 254) - 8)) | (1 << 254)
def ed_bytes(point): zi = pow(point[2], P - 2, P); return ((point[1] * zi % P) | ((point[0] * zi % P & 1) << 255)).to_bytes(32, 'little')
_pub = ed_bytes(ed_mul(_a, ED_BASE)); _r = int.from_bytes(hashlib.sha512(_h[32:] + b'ghost').digest(), 'little') % ORDER; _R = ed_bytes(ed_mul(_r, ED_BASE))
_sig = _R + ((_r + int.from_bytes(hashlib.sha512(_R + _pub + b'ghost').digest(), 'little') % ORDER * _a) % ORDER).to_bytes(32, 'little')
assert _pub == public_key(_seed) and ed_verify(_pub, b'ghost', _sig) and not ed_verify(_pub, b'ghosu', _sig) and not ed_verify(public_key(bytes(32)), b'ghost', _sig), 'the signature check of this checker'

# ----- a transaction of version 1, built here -----
def message_of(payer, blockhash, units, offered, program, metas, data):
    """The message one wallet signs, in the format of version 1: one byte that says so; a header (one signature, no
    other signer, so many addresses that are only read); what the header configures (four bits: the lamports
    offered above the fee of the signature, the compute unit limit, and the limit on the account data that may be
    loaded); a recent blockhash; the number of instructions (one) and of addresses; the addresses -- who pays
    first, then what is written to, then what is only read, each group in the order of the addresses themselves
    --; the three configured values; and the instruction: its program, the number of its accounts and the length
    of its data, then its accounts by their place in that list, then its data."""
    named = {k for k, _ in metas} | {program}; written = {k for k, w in metas if w} | {payer}; assert program not in written, 'a program is not written to'
    order = [payer] + sorted(k for k in named if k in written and k != payer) + sorted(k for k in named if k not in written)
    at = {k: i for i, k in enumerate(order)}; assert len(order) <= 64 and len(metas) < 256 and len(data) < 65536, 'a transaction of version 1 names at most 64 addresses'
    return (bytes([0x81, 1, 0, sum(1 for k in order if k not in written)]) + (0b1111).to_bytes(4, 'little') + blockhash + bytes([1, len(order)]) + b''.join(order)
            + offered.to_bytes(8, 'little') + units.to_bytes(4, 'little') + LOADED.to_bytes(4, 'little') + bytes([at[program], len(metas)]) + len(data).to_bytes(2, 'little') + bytes(at[k] for k, _ in metas) + data)
ix_rows = table('instructions.tsv', 12); acc = table('accounts.tsv', 5); lam = table('lamports.tsv', 4); tok = table('tokens.tsv', 4); rec = table('records.tsv', 6)
script = table('script.tsv', 6); refusal_rows = table('refusals.tsv', 11); refusals = {r[0]: r for r in refusal_rows}; refusals_met = []
assert list(refusals) == list(FAILED) and [r[3] for r in refusal_rows] == list(FAILED.values()), 'refusals.tsv: the twenty-two transactions that failed on the ledger, each for its reason'
unsent_rows = table('unsent.tsv', 8); unsent = {r[0]: r for r in unsent_rows}; unsent_met = []
assert list(unsent) == list(UNSENT) and [r[3] for r in unsent_rows] == list(UNSENT.values()), "unsent.tsv: the one transaction the service's node refused before it sent it, and why"
WATCHED = ROLES + ['tree', 'custody', 'ring_account'] + [f'market_{m}' for m in LABELS]
TOKENS = [x for m in LABELS for x in (f'creator_tokens_{m}', f'vault_{m}')]
accounts_of = {}; lamports_of = {}; tokens_of = {}
for r in acc: accounts_of.setdefault(r[0], []).append(r)
for r in lam: lamports_of.setdefault(r[0], []).append(r)
for r in tok: tokens_of.setdefault(r[0], []).append(r)
assert len({r[2] for r in ix_rows}) == len(ix_rows) and not {r[2] for r in ix_rows} & set(refusals) and not ({r[2] for r in ix_rows} | set(refusals)) & set(unsent), 'every instruction of the run has a name of its own'
def meta(k, signer, writable): return [k.hex(), str(int(signer)), str(int(writable))]
def on_the_wire(metas):
    """An account list as a transaction carries it. A transaction says once for each account whether it may be
    written to: an account an instruction names twice, once to be written and once to be read, is written to."""
    written = {m[0] for m in metas if m[2] == '1'}; return [[m[0], m[1], str(int(m[0] in written))] for m in metas]
def bytes_of(metas, data, program=RING_ID):
    """The size of a transaction of version 1 that carries this one instruction and that one wallet signs: a byte
    for the version, three of the header, four for what is configured, the blockhash, two counts, 32 bytes an
    address, sixteen of configured values, four of the instruction's header, a byte an account, the data, and the
    signature."""
    return 1 + 3 + 4 + 32 + 2 + 32 * len({m[0] for m in metas} | {program.hex()}) + 16 + 4 + len(metas) + len(data) + 64
def old_format_bytes(metas, data, program=RING_ID):
    """What the same instruction weighs as a transaction of the old format, with the two instructions that set the
    unit limit and the unit price: the transactions V51A sent. That format holds 1232 bytes."""
    keys_ = {m[0] for m in metas} | {program.hex()}; signers = {m[0] for m in metas if m[1] == '1'}
    return 1 + 64 * len(signers) + 3 + 1 + 32 * len(keys_) + 32 + 1 + 1 + 1 + len(metas) + (2 if len(data) >= 128 else 1) + len(data) + 32 + 3 + 5 + 3 + 9
balance = {w: None for w in WATCHED}; tokens = {x: (SUPPLY if x.startswith('creator') else 0) for x in TOKENS}
cursor = 0; published = []; summary = []
landing = first_slot     # the slot of the transaction before: every transaction of the run lands in a later slot than the one before it
sent = []                # every transaction the ledger took into a block, in the order of the blocks
fees = {r: 0 for r in ROLES}; failed_by = {r: [] for r in ROLES}
def transaction(name, file, slot, by, program, data, metas, cu, fee, limit, size, signature, ok):
    """One transaction as it was sent, from its bytes. The message is built here again from what it must carry --
    the units this run asks for, what it offers for them, and the one instruction with its accounts -- around the
    blockhash it names, and compared; the one signature, which follows the message, is the signature of the wallet
    that pays, verified here; and the fee is the fee of one signature and what was offered, whatever came of the
    transaction."""
    global landing
    assert slot > landing, f'{name}: lands in slot {slot}, not after the transaction before it (slot {landing})'; landing = slot
    raw = (sn / file).read_bytes(); want_limit = UNITS.get(data[0], UNITS_OTHERWISE) if program == RING_ID else UNITS_AT_THE_POOL.get(data[0], UNITS_OTHERWISE) if program == SPP else UNITS_OTHERWISE; offered = -(-want_limit * UNIT_PRICE // 10**6); want_fee = SIGNATURE_FEE + offered
    assert (limit, fee, size) == (want_limit, want_fee, len(raw)) and 0 < cu <= limit, f'{name}: asks for {limit} units, paid {fee}, weighs {size}, took {cu}; expected {want_limit}, {want_fee}, {len(raw)}'
    assert len(raw) <= 4096 and len(raw) == bytes_of(metas, data, program), f'{name}: {len(raw)} bytes; counted here {bytes_of(metas, data, program)}; a transaction of version 1 holds 4096'
    message, signed_by = raw[:-64], raw[-64:]; assert message[0] == 0x81 and signed_by.hex() == signature and signature not in {t['signature'] for t in sent}, f'{name}: a transaction of version 1 with one signature, its own'
    blockhash = message[8:40]; want = message_of(key[by], blockhash, want_limit, offered, program, [(bytes.fromhex(m[0]), m[2] == '1') for m in metas], data)
    assert message == want, f'{name}: the transaction is not this instruction, with the units and the offer of this run, paid for by {by}'
    assert ed_verify(key[by], message, signed_by), f'{name}: the signature is not the signature of {by}'
    sent.append(dict(name=name, slot=slot, by=by, ok=ok, fee=fee, cu=cu, bytes=len(raw), old_bytes=old_format_bytes(metas, data, program), signature=signature, blockhash=blockhash, program=program, data=data, metas=metas)); fees[by] += fee
def take(name, by, program=RING_ID):
    """The next instruction of the ledger that succeeded: its name, who signed and paid, its bytes and its accounts
    as its transaction has them, the slot it landed in, and what it did to every balance this run watches. Every
    balance starts where the transaction before left it. The fee is the ledger's: what is left of the change of the
    payer's balance is the instruction's doing."""
    global cursor
    assert cursor < len(ix_rows), f'{name}: the ledger ends before it'
    seq, s, n, who, p, size, count, cu, fee, limit, weight, signature = ix_rows[cursor]; slot = int(s); assert (int(seq), n, who, p) == (cursor, name, by, program.hex()), f'instructions.tsv: {name} by {by} expected as instruction {cursor}, found {n} by {who}'
    data = (sn / f'{cursor:03}-{name}.ix.bin').read_bytes(); mine = accounts_of.get(name, []); metas = [r[2:] for r in mine]
    assert len(data) == int(size) and len(metas) == int(count) and [int(r[1]) for r in mine] == list(range(len(metas))), f'{name}: its bytes and accounts'
    assert [m[0] for m in metas if m[1] == '1'] == [key[by].hex()], f'{name}: signed by {by} and by nobody else'
    transaction(name, f'{cursor:03}-{name}.tx.bin', slot, by, program, data, metas, int(cu), int(fee), int(limit), int(weight), signature, True)
    l = lamports_of.get(name, []); assert [r[1] for r in l] == WATCHED, f'{name}: lamports.tsv'
    before = {r[1]: int(r[2]) for r in l}; after = {r[1]: int(r[3]) for r in l}
    for w in WATCHED:
        assert balance[w] is None or before[w] == balance[w], f'{name}: {w} did not start where the transaction before left it'
        balance[w] = after[w]
    tk = tokens_of.get(name, []); assert [r[1] for r in tk] == TOKENS and {r[1]: int(r[2]) for r in tk} == tokens, f'{name}: tokens.tsv'
    published.append((name, data, [bytes.fromhex(m[0]) for m in metas])); cursor += 1
    delta = {w: after[w] - before[w] for w in WATCHED}; delta[by] += int(fee)
    return dict(name=name, slot=slot, seq=int(seq), by=by, program=program, data=data, metas=metas, cu=int(cu), fee=int(fee), limit=int(limit), bytes=int(weight), delta=delta, tokens={r[1]: int(r[3]) for r in tk})
def settled(x, lamports, token_change=None):
    """What an instruction did to the balances is exactly this, and nothing else."""
    global tokens
    want = {w: 0 for w in WATCHED}; want.update(lamports); assert x['delta'] == want, f"{x['name']}: lamports: {({w: (x['delta'][w], want[w]) for w in WATCHED if x['delta'][w] != want[w]})}"
    wt = dict(tokens); wt.update(token_change or {}); assert x['tokens'] == wt, f"{x['name']}: tokens"; tokens = wt
def size_of(x, kind, extra, **more):
    """What the instruction weighed as the transaction it travelled in, what it asked for and what it took."""
    summary.append(dict(name=x['name'], slot=x['slot'], kind=kind, instruction_bytes=len(x['data']), accounts=len(x['metas']), transaction_bytes=x['bytes'], needs_a_compute_unit_limit=bool(extra), compute_units=x['cu'], units_asked=x['limit'], fee=x['fee'], **more))
def refused(name, by, why):
    """A transaction that failed on the ledger. It is in a block all the same: its fee is gone from the wallet that
    pays, nothing else changed, and what it carried is public. The run says so, with the reason it must have."""
    assert name in refusals and refusals[name][2:4] == [by, why] and FAILED.get(name) == why, f'{name}: expected to fail on the ledger with {why}; refusals.tsv has {refusals.get(name)}'
    _, s, _, _, size, count, cu, fee, limit, weight, signature = refusals[name]; data = (sn / f'refused-{name}.ix.bin').read_bytes(); mine = accounts_of.get(name, []); metas = [r[2:] for r in mine]
    assert len(data) == int(size) and len(metas) == int(count) and [int(r[1]) for r in mine] == list(range(len(metas))) and [m[0] for m in metas if m[1] == '1'] == [key[by].hex()], f'{name}: its bytes and accounts'
    transaction(name, f'refused-{name}.tx.bin', int(s), by, RING_ID, data, metas, int(cu), int(fee), int(limit), int(weight), signature, False)
    l = lamports_of.get(name, []); assert [r[1] for r in l] == WATCHED and name not in tokens_of, f'{name}: lamports.tsv'
    for _, w, before, after in l:
        assert balance[w] is None or int(before) == balance[w], f'{name}: {w} did not start where the transaction before left it'
        assert int(after) == int(before) - (int(fee) if w == by else 0), f'{name}: a transaction that failed took its fee from {by} and changed nothing else; {w} changed'; balance[w] = int(after)
    published.append((name, data, [bytes.fromhex(m[0]) for m in metas])); failed_by[by].append(name); refusals_met.append(name)
    return dict(name=name, slot=int(s), data=data, metas=metas)
never_sent = []          # what the service's node refused: transactions that are on no ledger
def refused_before_sending(name, by, why):
    """A transaction the service's node refused when it ran it, before it sent it. The transaction exists: it is
    this instruction, signed by the wallet that would have paid. It is on no ledger: no slot, no fee, no change of
    any balance, and the validator knows no transaction with its signature."""
    assert name in unsent and unsent[name][2:4] == [by, why] and UNSENT.get(name) == why, f'{name}: expected to be refused before it was sent, with {why}; unsent.tsv has {unsent.get(name)}'
    _, s, _, _, size, count, weight, signature = unsent[name]; data = (sn / f'unsent-{name}.ix.bin').read_bytes(); raw = (sn / f'unsent-{name}.tx.bin').read_bytes(); mine = accounts_of.get(name, []); metas = [r[2:] for r in mine]
    assert len(data) == int(size) and len(metas) == int(count) and [int(r[1]) for r in mine] == list(range(len(metas))) and [m[0] for m in metas if m[1] == '1'] == [key[by].hex()], f'{name}: its bytes and accounts'
    limit = UNITS.get(data[0], UNITS_OTHERWISE); offered = -(-limit * UNIT_PRICE // 10**6); message, signed_by = raw[:-64], raw[-64:]
    assert len(raw) == int(weight) == bytes_of(metas, data) and message[0] == 0x81 and signed_by.hex() == signature and signature not in {t['signature'] for t in sent}, f'{name}: a transaction of version 1 with one signature, which the ledger never took'
    assert message == message_of(key[by], message[8:40], limit, offered, RING_ID, [(bytes.fromhex(m[0]), m[2] == '1') for m in metas], data) and ed_verify(key[by], message, signed_by), f'{name}: the transaction is not this instruction, signed by {by}'
    assert name not in lamports_of and name not in tokens_of and int(s) >= landing, f'{name}: a transaction that was never sent changed no balance'
    # (It is not among what the run published: no ledger holds it. The node that refused it saw all of it.)
    unsent_met.append(name); never_sent.append(dict(name=name, by=by, signature=signature, bytes=len(raw), blockhash=message[8:40], data=data, metas=metas))
    return dict(name=name, slot=int(s), data=data, metas=metas)
def deposit_at_the_pool(x, by, n):
    """A deposit sent to the pool itself, in the default ring: the asset kinds, then per entry the asset, a tag, the
    hash of the owner in the clear, the amount, and no memo. The pool makes the leaf: the owner's hash under a
    blinding anybody can derive, and no ring. No program of GHOST ran."""
    name = x['name']; assert x['program'] == SPP and x['data'][0] == 15, f'{name}: the deposit instruction of the pool itself'
    r = Reader(x['data'][1:], name); assert (r.u(1), r.u(1)) == (1, 0) and r.u(1) == 1 and r.u(1) == 0, f'{name}: one entry, of lamports'
    tag_, owner, amount, memo = r.take(32), r.take(32), r.u(8), r.u(1); r.end(); assert memo == 0 and be(owner) == wallets[n['owner']]['owner'] and amount == n['amount'] and n['what'] == 'outside', f'{name}: the owner and the amount of the note'
    assert n['leaf'] == len(t.leaves) and be(tag_) < R and tag_ not in key.values(), f'{name}: the next leaf, under a tag that names nobody'; t.append(n['hash']); tags_seen.append(tag_)
    assert x['metas'][:2] == [meta(tree, 0, 1), meta(key[by], 1, 1)] and custody.hex() in {m[0] for m in x['metas'][2:]} and RING_ID.hex() not in {m[0] for m in x['metas']} and ring_account.hex() not in {m[0] for m in x['metas']}, f'{name}: the tree, the depositor as only signer, custody; nothing of GHOST'
    tree_changed(x); settled(x, {by: -amount, 'custody': amount}); size_of(x, 'deposit at the pool itself', 0, payer=by)
def record_forged(x, by):
    """Bytes that look like the pool's record of a deposit into this tree at the next leaf, sent to the pool as an
    instruction of their own. The pool takes them and does nothing: no leaf, no balance but the fee. What the pool
    records, it records by invoking itself under the instruction that made the change; this stands under nothing."""
    name = x['name']; d = x['data']; assert x['program'] == SPP and d[:2] == bytes([14, 1]), f'{name}: the pool, its tag for a record, and the kind of a deposit'
    r = Reader(d[2:], name); assert r.u(4) == 0 and r.u(4) == 1, f'{name}: no input, one output'; r.take(32); claimed = r.take(32); assert r.u(4) == 0 and r.u(4) == 0, f'{name}: no body, no message'
    r.take(33 + 16); index = r.u(8); into = r.take(32); assert r.u(4) == 0, f'{name}: no transfer'; r.end()
    # (He names himself as the signer; as the one who pays he is written to, like the pool's governance above.)
    assert (index, into) == (len(t.leaves), tree) and be(claimed) not in {n['hash'] for n in by_leaf.values()} and x['metas'] == [meta(key[by], 1, 1)], f'{name}: it claims the next leaf of this tree, with a leaf that is in no tree'
    settled(x, {}); size_of(x, 'record forged', 0, payer=by); return claimed
def ring_image(active): return b'\x04' + bytes(32) + RING_ID + b'\x00\x00' + bytes([active, RING_BUMP])
# (root_lag: how many roots the pool has made since the one a transaction names. None, but for a delivery that
# lands behind somebody else's leaf: the pool knows its earlier roots.)
root_lag = 0
t = Tree(); history = 0; changed = None; queue = 0; records_seen = []; roots = []; spent = {}; tags_seen = []; image = {}; reserve = {}; stage_rents = 0; opened_results = 0; checkpoints = 0; statements = 0
def tree_changed(x):
    """The pool keeps one root for each slot: a second change of the tree in a slot takes the place of the first."""
    global history, changed
    if changed != x['slot']: history += 1; changed = x['slot']
    roots.append(f32(t.root)); snapshot = (sn / f"{x['seq']:03}-{x['name']}.tree.bin").read_bytes(); assert len(snapshot) == 40080 and f32(t.root) in snapshot, f"{x['name']}: the tree account does not hold the root computed here"
# A market account, laid out as the program source states it.
AT = dict(config=8, version=264, phase=272, state=280, anchors=312, key=376, nonce=408, cipher=440, slot=664, created=672, opened=680, graduated=688, bump=696, lengths=697, creator=700, mint=732, name=764, symbol=796, link=806, end=1008)
for k, v in AT.items():
    if k != 'end': assert source.count(f'const P_{k.upper()}:usize={v};') == 1, f'the program source does not put {k} at {v}'
def put(img, at, value): img[at:at + len(value)] = value
def deposit_step(x, by, entries_want, bodies, token_market=None):
    """One ring deposit, read from its bytes alone: each entry names an asset, an amount, a hash of its owner and the
    hash its ring data commits to. Those and the ring are the leaf. `entries_want` are the notes it must make, and
    `bodies` the length of what each carries for its recipient."""
    name = x['name']; assert x['data'][:2] == bytes([2, 18]), f'{name}: the deposit door and the pool\'s ring_deposit'
    kinds, entries = read_deposit(x['data'][2:], name); assert len(entries) == len(entries_want) == len(bodies), f'{name}: one entry per note'
    for en, n, body in zip(entries, entries_want, bodies):
        assert (en['asset'], en['amount'], be(en['ring_data_hash'])) == ('sol' if n['asset'] == 'sol' else 'token', n['amount'], n['ring_data']), f'{name}: an entry'
        assert be(en['owner_utxo_hash']) == poseidon(wallets[n['owner']]['owner'], n['blinding']), f'{name}: the hidden owner of an entry'
        leaf = poseidon(3, 0, hash_bytes(n['asset_bytes']), en['amount'], 0, poseidon(be(en['ring_data_hash']), RING), be(en['owner_utxo_hash'])); assert leaf == n['hash'] and n['leaf'] == len(t.leaves), f'{name}: the leaf an entry makes'
        t.append(leaf); tags_seen.append(en['tag']); assert be(en['tag']) < R and en['tag'] not in key.values(), f'{name}: a tag that names nobody'
        if body: assert en['key'][0] == 4 and en['key'] not in [w['viewing'] for w in wallets.values()] and len(en['ciphertext']) == body, f'{name}: a body of {body} bytes under a key of this deposit alone'
        else: assert (en['ciphertext'], en['salt']) == (b'', bytes(16)), f'{name}: no body'
    lamports = sum(n['amount'] for n in entries_want if n['asset'] == 'sol'); units = sum(n['amount'] for n in entries_want if n['asset'] != 'sol')
    head = [meta(tree, 0, 1), meta(key[by], 1, 1), meta(ring_account, 0, 0), meta(SPP, 0, 0)]; rest = {m[0] for m in x['metas'][4:]}
    assert x['metas'][:4] == head and custody.hex() in rest, f'{name}: the tree, the depositor as only signer, the ring\'s address unsigned, the pool, custody'
    if units: assert token_market and {MINT[token_market].hex(), creator_tokens[token_market].hex(), vault[token_market].hex(), TOKEN.hex()} <= rest and kinds == [('sol', None), ('token', bump_of([b'spl_asset_vault', MINT[token_market]], SPP))], f'{name}: the token accounts'
    else: assert kinds == [('sol', None)], f'{name}: lamports only'
    tree_changed(x)
    settled(x, {by: -lamports, 'custody': lamports}, {f'creator_tokens_{token_market}': tokens[f'creator_tokens_{token_market}'] - units, f'vault_{token_market}': tokens[f'vault_{token_market}'] + units} if units else None)
    size_of(x, 'public order' if entries_want[0]['what'] == 'order' else 'deposit', 0, payer=by)
def transact_step(x, door, payer, transact, spent_notes, made_notes, head_before, tail_after, stage_rent=0):
    """One ring transaction, read from its bytes: the nullifiers of the notes it spends against a root of the pool, the
    notes it makes, one nullifier record per input, the outputs appended. `head_before` and `tail_after` are the
    accounts a door adds around the pool's own."""
    global queue
    name = x['name']; rail = 'anonymous' if door == 'plain' else 'owner_signed'
    assert (transact['expiry'], transact['rail'], transact['data_hash'], transact['ring_data_hash']) == (EXPIRY, rail, None, None), f'{name}: expiry and rail; no data of the transaction as a whole'
    assert transact['shape'][0] == len(spent_notes) and transact['shape'][1] >= len(made_notes) and transact['shape'] in ((1, 2, 3), (2, 4, 3), (3, 4, 3)), f'{name}: the shape of the proof'
    assert rail != 'anonymous' or transact['default_owner'] == (0, bytes(32)), f'{name}: an anonymous spend of ring notes publishes no owner'
    assert [i for i, _ in transact['inputs']] == [f32(n['nullifier']) for n in spent_notes] and all(j == 0 for _, j in transact['inputs']) and transact['roots'] == [(history - root_lag, 0)], f'{name}: the nullifiers of the notes it spends, against the newest root, or the root so many before it'
    assert [o['hash'] for o in transact['outputs']] == [f32(n['hash']) for n in made_notes] and [n['leaf'] for n in made_notes] == list(range(len(t.leaves), len(t.leaves) + len(made_notes))), f'{name}: the notes it makes, as the next leaves'
    assert transact['viewing_key'][0] == 4 and transact['viewing_key'] not in [w['viewing'] for w in wallets.values()], f'{name}: a viewing key of the transaction alone'
    for o, n in zip(transact['outputs'], made_notes):
        # A plain note travels as 82 bytes; an order note as 82 and one record: its tag, its length and the 25 bytes of the terms.
        assert o['scheme'] == 4 and len(o['ciphertext']) == (82 + 3 + 25 if n['what'] == 'order' else 82), f'{name}: a body of the ring scheme, of the length of what it carries'
        assert o['key'] == transact['viewing_key'] and o['tag'] not in key.values() and be(o['tag']) < R, f'{name}: a tag and a body that do not name the owner'
        tags_seen.append(o['tag'])
    for n in spent_notes: assert n['leaf'] < len(t.leaves) and n['leaf'] not in spent, f"{name}: spends a note that is in the tree and unspent (leaf {n['leaf']})"; spent[n['leaf']] = name
    records = [pda([b'nullifier', tree, f32(n['nullifier'])], SPP) for n in spent_notes]
    pool = [meta(key[payer], 1, 1), meta(tree, 0, 1), meta(SPP, 0, 0), meta(SYSTEM, 0, 0), meta(ring_account, 0, 0), meta(tree, 0, 1)] + [meta(k, 0, 1) for k in records]
    assert x['metas'] == on_the_wire(head_before + pool + tail_after), f'{name}: the account list'
    mine = [r for r in rec if r[0] == name]; assert len(mine) == len(spent_notes), f'{name}: one nullifier record per input'
    for j, r in enumerate(mine):
        queue += 1; records_seen.append([name, str(j)])
        assert r[1:5] == [str(j), records[j].hex(), f32(spent_notes[j]['nullifier']).hex(), str(RECORD_RENT)] and bytes.fromhex(r[5]) == b'\x08' + queue.to_bytes(8, 'little') + bytes(2), f'{name}: nullifier record {j}'
    for n in made_notes: t.append(n['hash'])
    tree_changed(x); settled(x, {payer: stage_rent - FEE, 'tree': FEE - len(spent_notes) * RECORD_RENT})

# ----- stages -----
stages = []       # the stages that are open, in the order they were opened
never_made = {}   # the doors that failed with their payload on them, each with the notes its pool transaction would have made
def stage_begin(prefix, owner, last=None):
    """A stage is opened with the first chunk of its payload, at the program address of its owner and the SHA-256
    digest of the whole, and its owner pays its rent. `last` is the last slot it may be used in: 32 slots after the
    slot its owner knew of when she made it. The program takes it only while that slot is ahead, and at most 32
    slots ahead."""
    global stage_rents
    x = take(f'{prefix}.begin', owner); d = x['data']; slot = x['slot']; assert d[0] == 5 and len(d) >= 43, f'{prefix}: stage begin'
    digest = d[1:33]; expiry = num(d[33:41]); length = num(d[41:43]); stage = pda([STAGE_SEED, key[owner], digest], RING_ID)
    assert last in (None, expiry) and slot < expiry <= slot + 32 and 256 < length <= LARGEST and len(d) - 43 == min(900, length), f'{prefix}: a stage of at most 32 slots, opened with its first chunk while its last slot is ahead'
    assert x['metas'] == [meta(key[owner], 1, 1), meta(stage, 0, 1), meta(SYSTEM, 0, 0)], f'{prefix}: the stage is at the address of its owner and its digest'
    settled(x, {owner: -rent(84 + length)}); size_of(x, 'stage begin', 0, payer=owner); stage_rents += rent(84 + length)
    s = dict(prefix=prefix, key=stage, owner=owner, digest=digest, length=length, payload=d[43:], rent=rent(84 + length), metas=x['metas'][:2], instructions=1, last=expiry, begun=slot); stages.append(s); return s
def stage_writes(s):
    writes = 0
    while len(s['payload']) < s['length']:
        y = take(f"{s['prefix']}.write{writes}", s['owner']); w = y['data']
        assert w[0] == 6 and w[1:33] == s['digest'] and num(w[33:35]) == len(s['payload']) and 1 <= len(w) - 35 <= 900 and y['metas'] == s['metas'], f"{s['prefix']}: the next chunk, in order"
        s['payload'] += w[35:]; settled(y, {}); size_of(y, 'stage write', 0, payer=s['owner']); writes += 1; s['instructions'] += 1
    assert len(s['payload']) == s['length'] and sha(s['payload']) == s['digest'], f"{s['prefix']}: what is staged is what the stage is named for"
def exported(work, name, count):
    """A proof the circuit tool made in a work folder: 256 bytes and the statement, as exported for the program; the
    exported key is the key inside the program, and the tool reported the proof as verified."""
    folder = wk / work / f'{name}.export'; assert (folder / 'instruction_data.bin').is_file() and (e / f'verify-{work}-{name}.txt').is_file(), f'{work}/{name}: no proof of that name was left in that work folder'; w = (folder / 'instruction_data.bin').read_bytes(); assert len(w) == 256 + 32 * count, f'{work}/{name}: a proof and {count} fields'
    assert (folder / 'verifying_key.solana.bin').read_bytes() == (market_vk if count == 33 else refund_vk), f'{work}/{name}: the exported key is not the key inside the program'
    assert 'Proof verified' in (e / f'verify-{work}-{name}.txt').read_text(), f'{work}/{name}: the circuit tool did not report its proof as verified'
    assert not (wk / work / f'{name}.json').exists(), f'{work}/{name}: the witness was kept'
    return w[:256], [w[256 + 32 * i:288 + 32 * i] for i in range(count)]

# ----- the service's policy, as this checker states it -----
# The service holds the master secret and what it was told: the shielded addresses given to it and the payments
# asked for, both kept in its work folder. Everything else it reads from the ledger whenever it works.
#   It knows an address if it is the platform's, if somebody gave it, or if a public order on the ledger names it.
#   It can read an order if the order's note is unspent, the order's market was created before the order was made,
#   and it knows the address the order pays.
#   It runs a market if the pool key the master gives for the market's state opens the market's account.
#   A turn: it is told the newest slot the ledger has confirmed. First the payments asked for, in the order they
#   were asked: one is dropped if its market is not one the service runs, if nothing is owed, if less than the
#   least fee is owed, or if the service does not know the address to pay; the first that is not dropped is
#   delivered, and the turn ends. Otherwise the orders it can read, oldest first: the first one of a market it
#   runs that the rules accept now, in the window from the slot it was told to 32 slots on or to the order's last
#   slot, with a fee of at least the least fee, is filled, and the turn ends. An order whose fill cannot be built
#   is set aside for as long as the process lives. Otherwise the orders it can read whose last slot is before the
#   slot it was told, oldest first, of whatever market and whoever runs that market: the first whose refund can be
#   built is paid back, whole, to the address it names, and the turn ends. An order whose refund cannot be built is
#   kept back for as long as the process lives, and the turn goes on to the next. A turn that delivers nothing is
#   idle.
#   A delivery is one transaction the service signs with its own wallet: the market door or the refund door, with
#   its payload. It lands whole or not at all. The service opens no stage and has none to take back.
#   It hands the transaction to its node, which runs it once against what the ledger has confirmed: if it fails
#   there, it is not sent, and the turn ends with that. If the node takes it, the service waits: until the ledger
#   has confirmed the transaction; or until the newest confirmed slot is past the window of the delivery; or until
#   the market's account is no longer what it was when the transaction was handed in.
#   (A refund has no window of its own on the ledger. The service waits for it 32 slots from the slot it was told,
#   and watches no account: a refund does not depend on what a market has become.)
#   The tree it proves against is the tree the pool recorded: every change, whoever asked the pool for it. It names
#   the place the root of that tree has among the roots the ledger keeps: the newest, unless a leaf of somebody else
#   has landed since it read the ledger.
#   That a note was never spent it takes from an indexer, if it was given one and what the indexer says holds
#   against the ledger; otherwise from the first tree of spent notes, and it says in its turn that it did.
#   It keeps a record of every block that held something for it, and a later life reads the ledger from there.
#   What it shows the public of a market it runs is the market as it stood at the last slot that is a multiple of
#   its step, or as it was opened if that was later; rounded down to its digits, if it has any. A quote is the fill
#   of an order without a limit against what is shown, by the rules of the launch profile.
vec = lambda s: [s['base'], s['quote'], s['platform'], s['creator']]
def price_of(side, d, held):
    """The least limit a buy accepts and the greatest a sale accepts: the price it is filled at, rounded to the unit."""
    return -(-(held - d['change']) * PRICE_UNIT // d['out']) if side == SIDE_BUY else d['out'] * PRICE_UNIT // held
state = {}; version = {}; created_at = {}; supplied = set(); orders = {}; order_count = 0; files = {}; procs = {}; prepared = {}; outcome = {}; pending = {}; lost_once = []; behind = []; proofs_counted = set(); answers = 0; set_asides = {}; left = {}; lost = {}; deliveries = []
kept_backs = {}           # by copy: the orders it kept back, once for every life that found out
refunds_by_service = []   # the refund doors the service's wallet signed: the order, the slot it was told, the slot it landed in
tried = {}   # what a stranger tried with somebody's door before it was delivered: by market for an opening, by order for a refund
copies_tried = {}; copies_held = []   # the changed copies of an order made of notes that were sent before it, by order; and the ones held against their order
outside = []; forged = {}   # what a stranger did at the pool itself: the deposits that made a leaf, and the leaves he only claimed
def as_tried(door, about, kind, signer):
    """What the stranger sent is the door that was then delivered, with his wallet in the place of its signer's and
    one thing changed. Unchanged, an opening fails because he did not create the market. Cut off after the proof,
    padded beyond the largest payload, or with one account fewer than the smallest door has, a door fails for its
    shape, before the program reads anything else: 7430 for a market door, 7440 for a refund door. Each was sent
    before the door it was made from."""
    head, least, shape = (1 + 433, 7, 7430) if kind == 'market' else (73, 6, 7440)
    his = [[key['stranger'].hex() if k == key[signer].hex() else k, sg, w] for k, sg, w in door['metas']]; assert his != door['metas'] and len(door['metas']) >= least, f"{door['name']}: the door of {signer}"
    for what, r in tried.pop(about, []):
        data, metas, code = {"his_wallet_in_the_signer's_place": (door['data'], his, 7433), 'cut_off_after_the_proof': (door['data'][:head + 256], his, shape),
                             'a_payload_one_byte_longer_than_the_largest': (door['data'] + bytes(head + LARGEST + 1 - len(door['data'])), his, shape), 'one_account_fewer_than_a_door_has': (door['data'], his[:least - 1], shape)}[what]
        assert r['data'] == data and r['metas'] == metas and r['slot'] < door['slot'] and FAILED[r['name']] == f'Err(Custom({code}))', f"{r['name']}: the door of {about} as it was delivered, {what}, from the stranger's wallet, before it was delivered"
        assert (head + 256 < len(data) <= head + LARGEST and len(metas) >= least) == (code == 7433) and (code != 7433 or kind == 'market'), f"{r['name']}: why the program refused it"
# Which changed copies were sent before which order, in the order they were sent; and what the door for a wallet's
# own notes must say of each: the code it refuses it with, or nothing.
COPIES = {'t300_pool_sell_bob': ['tokens_out', 'tokens_in', 'lamports_and_tokens_out', 'marked', 'lamports_out', 'no_mark'], 't300_pool_buy_carol': ['first_marked', 'second_marked']}
AT_THE_DOOR = {'tokens_out': TOKEN_IN_THE_OPEN, 'tokens_in': TOKEN_IN_THE_OPEN, 'lamports_and_tokens_out': TOKEN_IN_THE_OPEN, 'marked': MARKED, 'first_marked': MARKED, 'second_marked': MARKED, 'lamports_out': None, 'no_mark': None}
def as_changed(x, o, outputs):
    """What was sent before an order made of notes is that order as it landed, from the same relayer, with one
    thing changed and the accounts the pool's SDK names for it added behind the order's. A public transfer moves
    one unit of the order's token or one lamport: to and from the token account of the market's creator, which
    exists, and to the public wallet of the order's maker. Six the program refuses by what they say: a token in
    the open, 7405, wherever among the transfers it stands; a marked output, 7406, whichever output it is. Two it
    does not refuse: a lamport in the open, and a body with the scheme byte of a mark whose length does not fit.
    Those reach the pool, and the pool refuses them, because the proof they carry is the order's (7008)."""
    m = o['market']; bump = bump_of([b'spl_asset_vault', MINT[m]], SPP); cpi_authority = pda([b'cpi_authority'], SPP)
    out = [meta(cpi_authority, 0, 0), meta(MINT[m], 0, 0), meta(vault[m], 0, 1), meta(creator_tokens[m], 0, 1), meta(TOKEN, 0, 0)]
    back = [meta(MINT[m], 0, 0), meta(vault[m], 0, 1), meta(key['creator'], 0, 0), meta(creator_tokens[m], 0, 1), meta(TOKEN, 0, 0)]
    lamports = [meta(custody, 0, 1), meta(key[o['maker']], 0, 1)]
    sent_before = copies_tried.pop(o['name'], []); assert [what for what, _ in sent_before] == COPIES.get(o['name'], []), f"{o['name']}: the changed copies sent before it"
    assert at_the_door(x['data'], o['name']) is None, f"{o['name']}: an order made of notes moves no token in the open and marks no output"
    for what, r in sent_before:
        if what == 'tokens_out': data, more = with_transfers(x['data'], [(3, 1, bump)]), out
        elif what == 'tokens_in': data, more = with_transfers(x['data'], [(2, 1, bump)]), back
        elif what == 'lamports_and_tokens_out': data, more = with_transfers(x['data'], [(1, 1, None), (3, 1, bump)]), lamports + out
        elif what == 'lamports_out': data, more = with_transfers(x['data'], [(1, 1, None)]), lamports
        elif what == 'marked': data, more = with_a_mark(x['data'], 0), []
        elif what == 'first_marked': assert outputs == 2, f"{r['name']}: an order with a rest"; data, more = with_a_mark(x['data'], 0), []
        elif what == 'second_marked': assert outputs == 2, f"{r['name']}: an order with a rest"; data, more = with_a_mark(x['data'], 1), []
        else: assert what == 'no_mark', what; data, more = with_a_mark(x['data'], 0, fits=False), []
        said_here = at_the_door(data, r['name']); assert said_here == AT_THE_DOOR[what], f"{r['name']}: what the door says of it, as this check reads its bytes"
        assert r['data'] == data and r['metas'] == x['metas'] + more and r['slot'] < x['slot'] and data != x['data'], f"{r['name']}: the order {o['name']} as it landed, {what}, from the same relayer, before the order"
        assert FAILED[r['name']] == f'Err(Custom({said_here if said_here else NOT_PROVED}))', f"{r['name']}: refused by the program if the door says so, and by the pool otherwise"
        copies_held.append((r['name'], o['name'], what, said_here))
copies = {}  # the deliveries of the service that somebody else delivered, by the turn they were made in
# A copy that began with the tree as the ledger held it knows nothing of what came before: `since` is how many
# instructions of the run had counted when it began. A copy that read the ledger from the first slot of the run
# began at none.
def since(p): return files[procs[p]['work']].get('since', 0)
def listed(p, m): return m in created_at and created_at[m] >= since(p)
def known(p): return {'platform'} | set(files[procs[p]['work']]['addresses']) | {o['maker'] for o in orders.values() if o['way'] == 'public' and o['seq'] >= since(p) and listed(p, o['market'])}
def book(p):
    k = known(p); return sorted((o for o in orders.values() if o['spent_by'] is None and o['maker'] in k and o['seq'] >= since(p) and listed(p, o['market']) and created_at[o['market']] < o['seq']), key=lambda o: o['seq'])
def unread(p): return [o for o in orders.values() if o['way'] == 'hidden' and o['maker'] not in known(p) and o['seq'] >= since(p)]
def serves(m): return version.get(m, 0) >= 1 and num(image[m][AT['key']:AT['nonce']]) == key_commitment(service_key(m, version[m]))
def fill_of(o, slot):
    """What filling an order in this slot comes to by the rules of the launch profile, if they accept it; and if
    they do not, whether the order has lapsed or the rules refuse it."""
    last = min(slot + 32, o['last_slot'])
    if slot > o['last_slot']: return 'lapsed'
    try: n, d = (buy if o['side'] == SIDE_BUY else sell)(state[o['market']], BPS[o['market']], o['held'], o['limit'], o['last_slot'], last)
    except Refused: return 'refused by the rules'
    return n, d, [slot, last]
def keys_of(m): return dict(key=service_key(m, version[m] + 1), key_before=service_key(m, version[m]) if version[m] else None)
def decide(p, slot, turn):
    """One turn: what the service drops, and the one thing it delivers, with the state of the market it saw when
    it decided."""
    proc = procs[p]; f = files[proc['work']]; parts = []; left[turn] = {}
    assert not any(s['owner'] == 'service' for s in stages), f'{turn}: the service owns a stage'
    while f['claims']:
        m, who = f['claims'][0]
        why = 'not_open' if not serves(m) else 'nothing_owed' if state[m][who] == 0 else 'too_little' if state[m][who] < LEAST_FEE else 'no_address' if who not in known(p) else None
        if why is None:
            return parts, dict(kind='claim', m=m, leaves=len(t.leaves), spends=[f32(n['nullifier']).hex() for n in reserve[m]], tells=f'pays {who} of {m}', delivery=f'claim-{MINT[m][:4].hex()}-{who}-v{version[m]}-s{slot}', seen=image[m][AT['state']:AT['anchors']],
                               row=dict(op=CLAIM_PLATFORM if who == 'platform' else CLAIM_CREATOR, old=state[m], new=dict(state[m], **{who: 0}), version=version[m], window=[slot, slot + 32], paid=state[m][who], change=0, payee=who, order=None, **keys_of(m)))
        f['claims'].pop(0); parts.append(f'{why}={who}')
    for o in book(p):
        m = o['market']
        if o['name'] in proc['set_aside'] or not serves(m): left[turn][o['name']] = 'set aside' if o['name'] in proc['set_aside'] else 'a market it does not run'; continue
        got = fill_of(o, slot)
        if isinstance(got, str) or got[1]['fee'] < LEAST_FEE: left[turn][o['name']] = got if isinstance(got, str) else 'a fee below the least'; continue
        # Nothing can be encrypted to the address this order pays: its fill cannot be built.
        if o['maker'] == 'dead_end': proc['set_aside'].add(o['name']); set_asides[p] = set_asides.get(p, 0) + 1; parts.append(f"set_aside={o['leaf']}"); left[turn][o['name']] = 'set aside'; continue
        n, dd, window = got
        return parts, dict(kind='fill', m=m, leaves=len(t.leaves), spends=[f32(n['nullifier']).hex() for n in reserve[m] + [by_leaf[o['leaf']]]], tells=f"fills {o['name']}", delivery=f"fill-{o['leaf']}-v{version[m]}-s{slot}", seen=image[m][AT['state']:AT['anchors']],
                           row=dict(op=BUY if o['side'] == SIDE_BUY else SELL, old=state[m], new=n, version=version[m], window=window, paid=dd['out'], change=dd['change'], payee=o['maker'], order=o, **keys_of(m)))
    # Nothing to pay and nothing to fill: the orders it can read whose last slot has passed, oldest first. No key
    # of a market is needed for a refund, so it does not matter whose market it is.
    for o in book(p):
        if slot <= o['last_slot']: continue
        if o['name'] in proc['kept_back']: left[turn][o['name']] = 'kept back'; continue
        # Nothing can be encrypted to the address this order pays: its refund cannot be built.
        if o['maker'] == 'dead_end': proc['kept_back'].add(o['name']); kept_backs.setdefault(p, []).append(o['name']); parts.append(f"kept_back={o['leaf']}"); left[turn][o['name']] = 'kept back'; continue
        del left[turn][o['name']]
        return parts, dict(kind='refund', m=o['market'], leaves=len(t.leaves), spends=[f32(by_leaf[o['leaf']]['nullifier']).hex()], tells=f"pays back {o['name']}", delivery=f"refund-{o['leaf']}-s{slot}", row=dict(window=[slot, slot + 32], order=o))
    return parts + ['idle'], None
def unnamed(p):
    """(V68A) How many transactions a copy that reads by names has not read because its node leaves their names
    out: those that landed after this life began. (What landed before, the life read when it started: from its
    node, which left nothing out then, or block by block.)"""
    proc = procs[p]; life = proc['life']; after_all = [x[1] for x in life['lapses'] if x[0] == 'names_after_all']
    return sum(1 for x in life['lapses'] if x[0] == 'leaves_out' and x[1] not in after_all and next(y for y in sent if y['name'] == x[1])['slot'] > proc['born'])
def status_of(p):
    proc = procs[p]
    return (f"STATUS read={cursor - since(p) - unnamed(p)} leaves={len(t.leaves)} markets={sum(listed(p, m) for m in created_at)} open={sum(serves(m) for m in created_at if listed(p, m))} orders={len(book(p))} unread={len(unread(p))} addresses={len(known(p))} "
            f"asked={len(files[proc['work']]['claims'])} set_aside={len(proc['set_aside'])} pool_proofs={proc['proofs']} wallet={balance['service']}")
# ----- what the public is shown -----
shown_log = {}   # by market: the slot and the state after every door that passed for it, its opening first
views_asked = []  # every question about what is shown that was answered with a view: the life, the market, the slot, the view, and whether the ledger had moved past it
def shown_state(phase, valuation):
    """The state a valuation stands for: on the curve, the point of the curve's product at which the price values the
    supply so; in the pool, the point of the product the pool began with. No fee ledger is in it."""
    product = (STEEPNESS + 1) * SUPPLY * END; most = 2**64 - 1
    if phase == CURVE:
        y = max(math.isqrt(valuation * (STEEPNESS + 1) * END), END); x = max(product // y, SUPPLY)
        return dict(base=min((x - SUPPLY) // STEEPNESS, most), quote=min((y - END) // STEEPNESS, most), platform=0, creator=0, phase=CURVE)
    base = (max(product // (STEEPNESS * GRADUATION + END), SUPPLY) - SUPPLY) // STEEPNESS; pool = base * GRADUATION
    quote = math.isqrt(valuation * pool // SUPPLY); return dict(base=min(pool if quote == 0 else pool // quote, most), quote=min(quote, most), platform=0, creator=0, phase=POOL)
def view_of(p, m, at):
    """What a life shows of a market when it stands at a slot: the state a quote is made from, and the valuation. The
    market as it stood at the last slot that is a multiple of the life's step, or as it was opened if that was
    later; as it is, if the life rounds to no digits, and otherwise the valuation rounded down to its digits and the
    state that valuation stands for. Nothing, for a market the service does not run."""
    proc = procs[p]; log = shown_log.get(m, [])
    if not listed(p, m) or not serves(m) or not log: return None
    edge = max(at // proc['step'] * proc['step'], log[0][0]); s = [st for sl, st in log if sl <= edge][-1]; x, y, _ = sides(s); exact = y * SUPPLY // x if x else 0
    behind = s != state[m]
    if proc['digits'] == 0: return dict(s), exact, behind
    unit = 1
    while exact // unit >= 10 ** proc['digits']: unit *= 10
    return shown_state(s['phase'], exact - exact % unit), exact - exact % unit, behind
def quote_of(p, m, side, amount, at):
    # A side that is neither, or an amount that is no number: no question, whatever the market. The ledger is not read for it.
    if side not in ('1', '2') or not amount.isdigit() or int(amount) >= 1 << 64: return 'NO-QUOTE not_a_question'
    side = int(side); amount = int(amount); v = view_of(p, m, at)
    if v is None: return 'NO-QUOTE not_open'
    try: n, d = (buy if side == SIDE_BUY else sell)(v[0], BPS[m], amount)
    except Refused: return 'NO-QUOTE not_fillable'
    if d['fee'] < LEAST_FEE: return 'NO-QUOTE too_small'
    return f"QUOTE out={d['out']} fee={d['fee']} price={price_of(side, d, amount)} change={d['change']} graduates={int(n['phase'] != v[0]['phase'])}"
def market_of(p, m, at):
    if not listed(p, m): return 'NO-MARKET no_such_market'
    v = view_of(p, m, at)
    if v is None: return 'NO-MARKET not_open'
    views_asked.append((p, m, at, v[1], v[2]))
    return f"MARKET slot={at // procs[p]['step'] * procs[p]['step']} phase={'curve' if v[0]['phase'] == CURVE else 'pool'} valuation={v[1]}"
def register_of(p, who):
    if who not in PEOPLE: return 'NOT-AN-ADDRESS'
    before = known(p); waiting = [o for o in orders.values() if o['way'] == 'hidden' and o['maker'] == who and who not in before]
    if who not in before: files[procs[p]['work']]['addresses'].append(who)
    return f"REGISTERED orders_read={sum(1 for o in waiting if o['spent_by'] is None and created_at[o['market']] < o['seq'])}"
def claim_of(p, m, who):
    if who not in ('platform', 'creator'): return 'NO-SUCH-LEDGER'
    if not listed(p, m): return 'NO-SUCH-MARKET'
    f = files[procs[p]['work']]
    if (m, who) in f['claims']: return 'ASKED-BEFORE'
    f['claims'].append((m, who)); return 'QUEUED'
def opening_of(p, m, slot):
    if not listed(p, m): return 'NOT-READY no_such_market'
    if version[m] != 0: return 'NOT-READY the_market_is_open'
    if m not in supplied: return 'NOT-READY the_two_notes_the_market_was_created_for_are_not_on_the_ledger,_or_not_readable'
    procs[p]['proofs'] += 1; procs[p]['life']['trees'].append(len(t.leaves)); prepared.setdefault(m, {})[slot] = procs[p]['work']; return 'OPENING 1'

# ----- a transition through the market door -----
def statement_of(img, fresh, tr):
    """The statement as the program writes it: what the account holds, what the pool transaction is, what is new."""
    stored_version = num(img[AT['version']:AT['phase']]); stored_phase = num(img[AT['phase']:AT['state']])
    return ([img[AT['config'] + 32 * i:AT['config'] + 32 * i + 32] for i in range(8)] + [img[AT['state']:AT['anchors']], fresh[:32], le32(stored_phase), le32(fresh[32]), le32(stored_version), le32(num(fresh[33:41])), le32(num(fresh[41:49])),
             img[AT['anchors']:AT['anchors'] + 32], img[AT['anchors'] + 32:AT['key']], tr['outputs'][0]['hash'][::-1], tr['outputs'][1]['hash'][::-1], tr['private_tx_hash'][::-1], img[AT['key']:AT['nonce']], fresh[49:81]] + [fresh[81 + 32 * i:113 + 32 * i] for i in range(11)])
def pool_metas(payer, tr):
    """The pool's accounts of a ring transaction as its SDK lists them: whoever pays, the tree the notes go to, the
    pool, the system program, the ring's address, the tree the notes come from, and one nullifier record an input."""
    return [meta(key[payer], 1, 1), meta(tree, 0, 1), meta(SPP, 0, 0), meta(SYSTEM, 0, 0), meta(ring_account, 0, 0), meta(tree, 0, 1)] + [meta(pda([b'nullifier', tree, i], SPP), 0, 1) for i, _ in tr['inputs']]
def failed_door(r, m, payer, window, proof):
    """A market door that failed on the ledger with its payload on it. What it carried is public all the same: it
    is the door of this market, paid for by `payer`, with this proof and this window. Returns what is new of its
    statement and its pool transaction."""
    d = r['data']; assert d[0] == MARKET_DOOR + WITH_PAYLOAD and 1 + 433 + 256 < len(d) <= 1 + 433 + LARGEST, f"{r['name']}: a market door with its payload"
    fresh = d[1:434]; payload = d[434:]; tr = read_transact(payload[256:], r['name'])
    assert payload[:256] == proof and [num(fresh[33:41]), num(fresh[41:49])] == window, f"{r['name']}: the proof the circuit tool made, for the window it was made for"
    assert r['metas'] == on_the_wire([meta(market_address[m], 0, 1)] + pool_metas(payer, tr) + [meta(market_address[m], 0, 0)]), f"{r['name']}: for this market, paid by {payer}"
    never_made[r['name']] = [o['hash'] for o in tr['outputs']]; return fresh, tr
def market_door(name, payer, m, s, row, proven):
    """The market door, read from its bytes: the statement the program writes, the pool transaction, the checkpoint,
    what was paid, and the market account that follows. `s` is the stage its payload is in, or nothing for a door
    that carries its payload. The slot is the one its transaction landed in: the clock the program read."""
    global checkpoints, statements, opened_results
    x = take(name, payer); slot = x['slot']; d = x['data']
    if s is None:
        assert d[0] == MARKET_DOOR + WITH_PAYLOAD and 1 + 433 + 256 < len(d) <= 1 + 433 + LARGEST, f'{name}: the market door, with its payload: more than a proof, at most the largest'; fresh = d[1:434]; payload = d[434:]
    else:
        assert d[0] == MARKET_DOOR and d[1:33] == s['digest'] and len(d) == 33 + 433, f'{name}: the market door, for this stage'; assert slot <= s['last'], f'{name}: lands while its stage is good'; fresh = d[33:]; payload = s['payload']
    proof, public = proven; assert payload[:256] == proof, f'{name}: the proof it comes with is the one the circuit tool made'
    assert (sn / f"{x['seq']:03}-{name}.payload.bin").read_bytes() == payload, f'{name}: the payload file is not what the door came with'
    tr = read_transact(payload[256:], name); img = image[m]; stored_version = num(img[AT['version']:AT['phase']]); stored_phase = num(img[AT['phase']:AT['state']])
    assert statement_of(img, fresh, tr) == public, f'{name}: the statement the program writes from its account, the pool transaction and the instruction is not the one that was proven'; statements += 1
    # The program's own rules: the opening is its creator's, the clock is inside the window, the phase is one of two.
    first, last = num(fresh[33:41]), num(fresh[41:49]); assert stored_version == row['version'] == version[m] and [first, last] == row['window'] and first <= slot <= last and last - first <= 32 and fresh[32] in (0, 1), f'{name}: version and window'
    assert stored_version > 0 or img[AT['creator']:AT['mint']] == key[payer], f'{name}: an opening delivered by somebody else'
    # What the transaction spends and makes: the market's two reserve notes and, for a fill, the order.
    ins = list(reserve[m]); outs = made[name]; o = row['order']
    if o: ins.append(by_leaf[o['leaf']]); assert slot <= last <= o['last_slot'] and o['spent_by'] is None, f'{name}: lands no later than the last slot of its order'
    transact_step(x, 'market', payer, tr, ins, outs, [meta(market_address[m], 0, 1)], [meta(market_address[m], 0, 0)] + ([meta(s['key'], 0, 1)] if s else []), s['rent'] if s else 0)
    if s: stages.remove(s)
    # The checkpoint: the key that opens it is the one the statement commits to; what it opens to is accepted only
    # because it recomputes the state hash and both reserve notes; and it is the state computed here.
    k = row['key']; nonce = num(public[19]); cfg = [num(v) for v in public[:8]]; assert key_commitment(k) == num(public[21]), f'{name}: the pool key is not the one the statement commits to'
    assert num(public[20]) == (key_commitment(row['key_before']) if row['version'] else 0), f'{name}: the key commitment before'
    plain = [(num(v) - pad(k, nonce, i)) % R for i, v in enumerate(public[22:29])]; new = plain[:4]; assert new == vec(row['new']), f'{name}: the reserves and ledgers the checkpoint opens to are not the ones computed here: {new} / {vec(row["new"])}'
    assert state_hash(cfg, new, num(public[11]), row['version'] + 1, plain[4], num(public[21])) == num(public[9]) and [num(public[10]), num(public[11])] == [row['old']['phase'], row['new']['phase']], f'{name}: the state hash of what the checkpoint opens to'
    owner = wallets[f'market_{m}']['owner']; want = [commitment(owner, MINT[m], new[0], plain[5]), commitment(owner, SOL, new[1] + new[2] + new[3] + DUST, plain[6])]
    assert want == [num(public[17]), num(public[18])] == [outs[0]['hash'], outs[1]['hash']] and [n['blinding'] for n in outs[:2]] == plain[5:7] and [(n['what'], n['owner']) for n in outs[:2]] == [('reserve', f'market_{m}')] * 2, f'{name}: the two reserve notes the checkpoint opens to'
    assert [num(public[15]), num(public[16])] == [reserve[m][0]['hash'], reserve[m][1]['hash']], f'{name}: the reserve notes before'
    wrong = [(num(v) - pad(k + 1, nonce, i)) % R for i, v in enumerate(public[22:29])]; assert wrong[:4] != new, f'{name}: another key opens the same numbers'; checkpoints += 1
    # What was paid, for the one who was paid: the amount and the blinding of the note, sealed with the blinding of
    # the order note for a fill and with the next pool key for a payment of fees. An opening pays nobody.
    sealed = [num(v) for v in public[29:33]]
    if row['op'] == OPEN: assert sealed == [0] * 4 and len(outs) == 2, f'{name}: an opening pays nobody'
    else:
        secret = by_leaf[o['leaf']]['blinding'] if o else k; payee = wallets[row['payee']]; asset = MINT[m] if row['op'] == BUY else SOL
        got = [(v - result_pad(secret, nonce, i)) % R for i, v in enumerate(sealed)]
        assert got[0] == row['paid'] and got[2] == row['change'] and (got[3] == 0) == (row['change'] == 0), f'{name}: what the result opens to'
        notes_paid = [commitment(payee['owner'], asset, got[0], got[1])] + ([commitment(payee['owner'], SOL, got[2], got[3])] if got[2] else [])
        assert notes_paid == [n['hash'] for n in outs[2:]] and [n['owner'] for n in outs[2:]] == [row['payee']] * len(notes_paid) and [n['blinding'] for n in outs[2:]] == [got[1]] + ([got[3]] if got[2] else []), f'{name}: the note paid, from what the door published'
        assert [n['what'] for n in outs[2:]] == ['paid', 'change'][:len(notes_paid)], f'{name}: what the notes paid are'
        other = [(v - result_pad(secret + 1, nonce, i)) % R for i, v in enumerate(sealed)]; assert other[0] != row['paid'], f'{name}: another secret opens the same amount'; opened_results += 1
    # The account after: version + 1, the phase, the state hash, the new reserve notes, the key commitment, the
    # nonce, the ciphertext, the slot.
    after = bytearray(img); put(after, AT['version'], (stored_version + 1).to_bytes(8, 'little')); put(after, AT['phase'], fresh[32].to_bytes(8, 'little')); put(after, AT['state'], public[9]); put(after, AT['anchors'], public[17] + public[18])
    put(after, AT['key'], public[21]); put(after, AT['nonce'], public[19]); put(after, AT['cipher'], b''.join(public[22:29])); put(after, AT['slot'], slot.to_bytes(8, 'little'))
    if stored_version == 0: put(after, AT['opened'], slot.to_bytes(8, 'little'))
    if fresh[32] != stored_phase: put(after, AT['graduated'], slot.to_bytes(8, 'little'))
    image[m] = bytes(after); assert (sn / f"{x['seq']:03}-{name}.market.bin").read_bytes() == image[m], f'{name}: the market account after'
    reserve[m] = outs[:2]; state[m] = dict(row['new']); version[m] += 1; shown_log.setdefault(m, []).append((slot, dict(state[m])))
    if o: o['spent_by'] = name
    size_of(x, 'market door, staged' if s else 'market door', 1, payer=payer, inputs=len(ins), outputs=len(outs), payload_bytes=len(payload), transactions=s['instructions'] + 1 if s else 1)
    deliveries.append(dict(name=name, by=payer, from_slot=row['window'][0], landed=slot, last=row['window'][1], staged=bool(s)))
def refund_statement(m, head, tr):
    """The statement of a refund as the program writes it: the address it would sign for, its own ring, the first
    slot, the pool transaction, and the encrypted result. `head` is the mint, the first slot and the result."""
    return limbs(market_address[m]) + [le32(RING), le32(num(head[32:40])), tr['private_tx_hash'][::-1], head[40:72]]
def refund_door(name, m, o, s, proven, payer='relayer'):
    """The refund door, read from its bytes. No market account is involved. `s` is the stage its payload is in, or
    nothing for a door that carries its payload. `payer` signs and pays: a relayer, for a maker who built the
    refund herself; or the service's own wallet, for a refund the service built."""
    global statements, opened_results
    x = take(name, payer); dd = x['data']; proof, public = proven
    if s is None:
        assert dd[0] == REFUND_DOOR + WITH_PAYLOAD and 73 + 256 < len(dd) <= 73 + LARGEST, f'{name}: the refund door, with its payload'; head = dd[1:73]; payload = dd[73:]
    else:
        assert dd[0] == REFUND_DOOR and dd[1:33] == s['digest'] and len(dd) == 105 and x['slot'] <= s['last'], f'{name}: the refund door, for this stage, while the stage is good'; head = dd[33:105]; payload = s['payload']
    # The order had lapsed when the door landed: the program's clock. (And when its maker staged it, if she did.)
    not_before = num(head[32:40]); assert head[:32] == MINT[m] and payload[:256] == proof and not_before == o['last_slot'] + 1 <= x['slot'], f'{name}: the mint of its market, the proof the circuit tool made, and the order has lapsed'
    assert s is None or not_before <= s['last'] - 32 <= s['begun'] < x['slot'], f'{name}: staged after the order had lapsed'
    assert (sn / f"{x['seq']:03}-{name}.payload.bin").read_bytes() == payload, f'{name}: the payload file is not what the door came with'
    tr = read_transact(payload[256:], name); assert refund_statement(m, head, tr) == public, f'{name}: the statement the program writes is not the one that was proven'; statements += 1
    spent_note = by_leaf[o['leaf']]; back, = made[name]; nonce = num(public[4])
    transact_step(x, 'refund', payer, tr, [spent_note], [back], [], [meta(market_address[m], 0, 0)] + ([meta(s['key'], 0, 1)] if s else []), s['rent'] if s else 0)
    if s: stages.remove(s)
    # Paid back whole, in the asset the order holds, to the address the order names; and its maker opens what was
    # paid with the blinding of her order note.
    blinding = (num(public[5]) - result_pad(spent_note['blinding'], nonce, 0)) % R
    assert (back['owner'], back['asset'], back['amount'], back['what'], back['blinding']) == (o['maker'], spent_note['asset'], spent_note['amount'], 'refund', blinding) and commitment(wallets[o['maker']]['owner'], spent_note['asset_bytes'], spent_note['amount'], blinding) == back['hash'], f'{name}: the note paid back'
    opened_results += 1; size_of(x, 'refund door, staged' if s else 'refund door', 1, payer=payer, payload_bytes=len(payload), transactions=s['instructions'] + 1 if s else 1)
def opening_row(m, window, k): return dict(op=OPEN, old=dict(base=0, quote=0, platform=0, creator=0, phase=CURVE), new=dict(FRESH), version=0, window=window, paid=0, change=0, payee=None, order=None, key=k, key_before=None)

# ----- the run, played again from the script -----
# Before anybody else moves: the program registers as a ring; the pool's governance activates the ring.
x = take('registration', 'platform'); assert x['data'] == b'\x01' and x['metas'] == [meta(key['platform'], 1, 1), meta(protocol_config, 0, 0), meta(ring_account, 0, 1), meta(SYSTEM, 0, 0), meta(SPP, 0, 0)], 'registration: the first instruction and its five accounts'
settled(x, {'platform': -RING_RENT, 'ring_account': RING_RENT}); size_of(x, 'registration', 0, payer='platform'); assert (sn / 'registration.ring.bin').read_bytes() == ring_image(0), 'the ring\'s account as registered: no authority, not active'
# The governance key signs and changes nothing of its own; as the one signer of its transaction it also pays for it,
# and whoever pays is written to.
x = take('activation', 'governance', SPP); assert x['data'] == bytes([11, 1, 0]) and x['metas'] == [meta(key['governance'], 1, 1), meta(protocol_config, 0, 0), meta(ring_account, 0, 1)], 'activation: the pool\'s own instruction, signed by its governance, the authority rail left off'
settled(x, {}); size_of(x, 'activation', 0, payer='governance'); assert (sn / 'activation.ring.bin').read_bytes() == ring_image(1), 'the ring\'s account once activated'
assert all(balance[w] + (RING_RENT if w == 'platform' else 0) + fees[w] == WALLET for w in ROLES) and fees['platform'] == fees['governance'] == SIGNATURE_FEE + 60 and sum(fees.values()) == 2 * (SIGNATURE_FEE + 60), 'every wallet starts with the same lamports'
assert [int(r[0]) for r in script] == list(range(len(script))) and [int(r[1]) for r in script] == sorted(int(r[1]) for r in script), 'script.tsv: in order'
by_name = {r[3]: r for r in script if r[2] in ('tick', 'clock')}
def said(row, want):
    global answers
    assert row[5] == want, f'script line {row[0]} ({row[2]} {row[3]} {row[4]}): the answer is {row[5]!r}; by the policy stated here it is {want!r}'; answers += 1
def told_of(row, d):
    """The slot a copy of the service was told when it was asked something that depends on the clock: the newest the
    ledger had confirmed. It is no older than anything that had landed, and no newer than what this run knew of
    when the line was written."""
    assert d.get('told', '').isdigit(), f'script line {row[0]}: it does not say which slot the service was told'
    told = int(d['told']); assert landing <= told <= int(row[1]), f'script line {row[0]}: the service was told slot {told}; the ledger was at {landing} or later'; return told
# ----- the door and the journal of each life of the service -----
# The service is asked at its door, and it keeps a journal: what it was asked and what it did, in the order it
# happened. For a life that works only when it is asked, the journal follows from the script, line by line, and
# is held to it here as the script is walked. A life that works by itself has turns nobody asked for. The test
# waits for each that the service writes down, and the script has a line for it where it happened: each is held
# against the policy at the slot it names, with what had landed by then. A turn of its own in which the service
# read nothing new and did nothing is not written down: the next turn that is says how many there were.
ASKED_AT = {'status': '/status', 'quote': '/quote', 'market': '/market', 'register': '/register', 'claim': '/claim', 'opening': '/opening'}; SIDE_WORD = {'1': 'buy', '2': 'sell'}
came_second = []    # the refunds makers sent after the service had paid their orders back
life_of = {}; door_lives = {}; door_how = {}; journal_slots = {}; own_turns = []; own_names = set(); quiet_turns = 0; journal_lines = 0; wrongs = []
lives = {}          # by copy: each life as it was started, with what its journal says of its record, and what is expected of its node's record
indexer_asked = []  # what the indexer of the run was asked, in order: what it did, and the nullifiers
past = []           # the deliveries proven against a tree that was no longer the ledger's newest when the service saw the ledger's
stopped_on_the_way = []; torn = {}; false_records = {}
# What is no question, and what the door answers to it: the status, and the one word.
WRONG = {'no_such_door': '404 NO-SUCH-DOOR', 'wrong_way_to_knock': '404 NO-SUCH-DOOR', 'not_http': '400 NOT-A-QUESTION', 'not_json': '400 NOT-A-QUESTION', 'not_an_object': '400 NOT-A-QUESTION',
         'body_in_pieces': '400 NOT-A-QUESTION', 'too_long': '413 NOT-A-QUESTION', 'head_too_long': '431 NOT-A-QUESTION', 'too_long_and_sent': '413 NOT-A-QUESTION', 'house_full': '503 NOT-NOW'}
def start_life(name, d):
    """A life begins: its part of the journal of its work folder, from its first line, which says where its door
    is, how it was started, how far its record reached and how many leaves the tree it read from it had."""
    global journal_lines
    assert set(d) - {'reads', 'node'} == {'work', 'every', 'step', 'digits', 'indexer', 'from'} and d.get('reads', 'names') == 'names' and d.get('node', 'file') == 'file' and all(d[k].isdigit() for k in ('every', 'step', 'digits', 'indexer')) and d['from'] in ('first', 'now') and int(d['step']) >= 1 and d['indexer'] in '01', f'{name}: how a life is started'
    n = life_of.get(name, 0); life_of[name] = n + 1; kept = c / 'work' / d['work'] / 'journal.tsv'; assert kept.is_file(), f"{d['work']}: this copy of the service left no journal"
    text = kept.read_text(); assert text.endswith('\n'), f"{d['work']}: the journal does not end with the end of a line"
    rows = [l.split('\t') for l in text.splitlines()]; assert all(len(r) == 4 and r[0] in ('start', 'asked', 'turn', 'flight', 'stop', 'back') and r[1].isdigit() for r in rows), f"{d['work']}: the lines of the journal"
    starts = [i for i, r in enumerate(rows) if r[0] == 'start']; assert starts[:1] == [0] and n < len(starts), f"{d['work']}: the journal has no life {n}"
    mine = rows[starts[n]:starts[n + 1] if n + 1 < len(starts) else len(rows)]; every, step, digits, indexer = (int(d[k]) for k in ('every', 'step', 'digits', 'indexer')); journal_lines += len(mine)
    first = re.fullmatch(r'door=127\.0\.0\.1:\d+ every=%d step=%d digits=%d indexer=%d record=(\d+) leaves=(\d+)' % (every, step, digits, indexer) + (' reads=names' if 'reads' in d else ''), mine[0][2]); assert first and mine[0][1] == '0' and mine[0][3] == '-', f'{name}: the first line of its journal: {mine[0]}'
    door_lives.setdefault(name, []).append([]); door_how.setdefault(name, []).append(' '.join(f'{k}={d[k]}' for k in ('every', 'step', 'digits', 'indexer', 'from') + (('reads',) if 'reads' in d else ()) + (('node',) if 'node' in d else ()))); journal_slots.setdefault(name, []).extend(int(r[1]) for r in mine[1:])
    life = dict(n=n, record=int(first.group(1)), leaves=int(first.group(2)), torn=torn.pop(name, 0), trees=[], now=d['from'] == 'now', names='reads' in d, lapses=[]); lives.setdefault(name, []).append(life)
    # A copy that is told to begin with the tree as the ledger holds it, and has no record yet: what the ledger's tree
    # keeps to go on from, as this check has it at this moment, and how much of the run had counted.
    if life['now'] and n == 0: files[d['work']]['since'] = cursor; life['began'] = (len(t.leaves), f32(t.root), [f32(v) for v in t.frontier])
    if 'node' in d:
        at = c / 'work' / f"{d['work']}.node.txt"; assert at.is_file() and re.fullmatch(r'http://127\.0\.0\.1:\d+\n', at.read_text()), f'{name}: the file with the address of its node'
    return dict(work=d['work'], set_aside=set(), kept_back=set(), proofs=0, every=every, step=step, digits=digits, indexer=indexer, life=life, journal=mine, at=1, held=[], door=door_lives[name][-1], turned=None, born=None)
def journal_next(p, kind, slots, detail, answer, what):
    """The next line of a life's journal is this one, and the slot it names is one of `slots`: the first and the last
    it may be."""
    proc = procs[p]; assert proc['at'] < len(proc['journal']), f'{what}: the journal of {p} ends before it'
    k, s, dt, an = proc['journal'][proc['at']]; proc['at'] += 1; first, last = slots
    assert k == kind and an == answer and (dt == detail if isinstance(detail, str) else detail.fullmatch(dt) is not None) and first <= int(s) <= last, (f'{what}: the journal of {p} has {k} {s} {dt!r} {an!r}; '
        f'expected {kind} {detail if isinstance(detail, str) else detail.pattern!r} {answer!r} at ' + (f'slot {first}' if first == last else f'a slot from {first} to {last}'))
    return dt
def end_life(p, what):
    """A life ends: the script has accounted for every line of its journal."""
    proc = procs.pop(p); assert proc['at'] == len(proc['journal']) and not proc['held'], f"{what}: the journal of {p} holds lines the script does not account for: {proc['journal'][proc['at']:][:2]}"
def asked_at_door(row, p, kind, d, answer):
    """A question at the door that asks for no turn: what the door was asked, and the line the journal has for it.
    A question that was asked while a delivery was on its way stands in the journal behind that turn."""
    proc = procs[p]; told = int(d['told']) if 'told' in d else None
    if kind == 'status': members = {}; text = '/status'
    elif kind == 'quote': members = {'market': MINT[d['market']].hex(), 'side': SIDE_WORD.get(d['side'], d['side']), 'amount': d['amount']}; text = f"/quote market={members['market']} side={members['side']} amount={members['amount']}"
    elif kind == 'claim':
        # (A market the script does not know by name is 32 bytes that are no mint of this run: read from the journal.)
        members = {'market': MINT[d['market']].hex() if d['market'] in MINT else None, 'ledger': d['who']}
        text = f"/claim market={members['market']} ledger={members['ledger']}" if members['market'] else re.compile(r'/claim market=[0-9a-f]{64} ledger=' + re.escape(d['who']))
    elif kind == 'opening': members = {'market': MINT[d['market']].hex()}; text = f"/opening market={members['market']}"
    elif kind == 'market':
        members = {'market': MINT[d['market']].hex() if d['market'] in MINT else None}; text = f"/market market={members['market']}" if members['market'] else re.compile(r'/market market=[0-9a-f]{64}')
    else: members = None; text = re.compile(r'/register address=[0-9a-f]+')      # an address: read from the journal, and held to the keys of the role the script names where the door's record is read
    entry = dict(method='GET' if kind == 'status' else 'POST', path=ASKED_AT[kind], members=members, answer=answer, during=d.get('during'), who=d.get('who') if kind == 'register' else None, line=row[0])
    proc['door'].append(entry); expected = ((told, told) if told is not None else (landing, int(row[1])), text, answer, entry, f'script line {row[0]}')
    if 'during' in d: proc['held'].append(expected)
    else: journal_asked(p, expected)
def journal_asked(p, expected):
    slots, text, answer, entry, what = expected; entry['journal'] = journal_next(p, 'asked', slots, text, answer, what)
def stood(p, d):
    """The slot a life stood at when it answered the question that is accounted for next: the slot the line of its
    journal names. (A question asked during a delivery stands behind the line of that turn and behind what was
    asked before it.)"""
    proc = procs[p]; i = proc['at'] + (1 + len(proc['held']) if 'during' in d else 0); assert i < len(proc['journal']), f'the journal of {p} ends before a question the script has'; return int(proc['journal'][i][1])
def under_way(p, d):
    """A question that was asked while the delivery of a turn was on its way. The turn had decided before, and made
    its proofs: what the service knows when it answers is what it knew then, and the ledger as it is."""
    turn = by_name.get(d['during']); assert turn is not None, f"there is no turn {d['during']} for a question to be asked during"
    td = fields(turn[4]); assert td.get('by') == p and re.fullmatch(r'late_[1-9]', td.get('fate', '')) and td.get('told', '').isdigit() and landing <= int(td['told']), f"{d['during']}: a turn whose delivery was on its way for a while"
    if d['during'] not in pending:
        pending[d['during']] = (int(td['told']), decide(p, int(td['told']), d['during'])); assert pending[d['during']][1][1] is not None, f"{d['during']}: a turn that delivers"
        procs[p]['proofs'] += 1; proofs_counted.add(d['during'])
def asked_for_a_turn(p, name, answer):
    """A turn that was asked for at the door: the question stands in the door's record before whatever was asked
    while its delivery was on its way."""
    door = procs[p]['door']; at = next((i for i, x in enumerate(door) if x['during'] == name), len(door)); assert all(x['during'] == name for x in door[at:]), f'{name}: what was asked during it'
    door.insert(at, dict(method='POST', path='/work', members={}, answer=answer, during=None, who=None, line=name))
def journal_turn(p, name, told, parts, delivery, answer, hi, by='door'):
    """The lines a turn leaves in the journal. One, if it delivered nothing or its node refused what it handed in:
    the answer. Otherwise the line of the hand-in, then whatever was asked while the delivery was on its way, then
    the line of what became of it."""
    proc = procs[p]
    def turn_line(want):
        global quiet_turns
        assert proc['at'] < len(proc['journal']), f'{name}: the journal of {p} ends before it'; k, s, dt, an = proc['journal'][proc['at']]; proc['at'] += 1
        head = re.fullmatch(r'by=(door|clock) idle_before=(\d+)', dt)
        assert k == 'turn' and int(s) == told and head and head.group(1) == by and an == want, f'{name}: the journal of {p} has {k} {s} {dt!r} {an!r}; expected a turn at slot {told}, by the {by}, that says {want!r}'
        # The turns of its own the service did not write down: it works one only when the ledger has moved since
        # its last turn, so there is at most one for every slot between its last turn and this one. A life that
        # works only when it is asked has none; the first turn of a life has none before it.
        # A life that finds its record reads nothing new in its first turns: they are counted from the slot it was started at.
        quiet = int(head.group(2)); most = 0 if not proc['every'] else max(0, told - proc['born']) if proc['turned'] is None else max(0, told - proc['turned'] - 1)
        assert quiet <= most and (proc['turned'] is None or told >= proc['turned']), f"{name}: the journal of {p} says {quiet} turns of its own went before this one without anything to write down; between slot {proc['turned']} and slot {told} there is room for {most}"
        # And one at least, where three slots or more passed since its last turn: a life of this run that works by
        # itself looks at the ledger every 400 ms, and three slots take longer than that, however they are set.
        # (While a delivery is on its way it works no turn: the slots count from the one it heard the end of its last delivery in.)
        free = most if proc.get('flown') is None else min(most, max(0, told - proc['flown'] - 1))
        assert quiet >= 1 or free < 3 or proc['every'] > 400, f"{name}: the journal of {p} says no turn of its own went before this one; {free} slots passed since its last turn or the end of its last delivery, and it looks every {proc['every']} ms"
        quiet_turns += quiet; proc['turned'] = told
    if delivery is None: turn_line(answer); assert not proc['held'], f'{name}: something was asked during a turn that delivered nothing'; return
    turn_line(' '.join(parts + [f'handed_in={delivery}']))
    for expected in proc['held']: journal_asked(p, expected)
    # (A life that was stopped while its delivery was on its way wrote nothing after that.)
    if answer is None: proc['held'] = []; return
    # The line of what became of the delivery has the slot at which the service read the ledger again: if the
    # delivery landed, no slot before the one it landed in. (A service that took a transaction for landed when its
    # node had only processed it would read a ledger that has not confirmed it, and name an earlier slot.)
    lo = sent[-1]['slot'] if answer.endswith(f'delivered={delivery}') else told
    proc['held'] = []; journal_next(p, 'flight', (lo, hi), delivery, answer, name); proc['flown'] = int(proc['journal'][proc['at'] - 1][1])
for row in script:
    _, slot, kind, name, detail, answer = row; slot = int(slot); d = fields(detail); assert slot >= landing, f'script line {row[0]}: written at slot {slot}, before what had landed by then'
    if kind in ('kill', 'status', 'quote', 'market', 'register', 'claim', 'opening', 'tick', 'clock', 'wrong', 'stop', 'node', 'gone'): assert (d.get('by') if kind in ('tick', 'clock') else name) in procs, f'script line {row[0]}: no such copy of the service is running'
    if kind == 'spawn':
        assert name not in procs and d.get('work') == f'service-{name}', f'{name}: started while it runs, or not as a copy is started'; files.setdefault(d['work'], dict(addresses=[], claims=[])); procs[name] = start_life(name, d); procs[name]['born'] = slot; said(row, 'READY')
    elif kind == 'kill': end_life(name, f'script line {row[0]}'); said(row, '-')
    elif kind == 'wrong':
        # ---- what is no question: the door answers it by itself, with the status that says why. The service's own
        # thread never hears of it, so its journal has no line for it: every line of the journal is accounted for
        # by another line of the script.
        assert set(d) == {'what'} and d['what'] in WRONG and d['what'] not in wrongs, f'script line {row[0]}: something that is no question, once'; wrongs.append(d['what']); said(row, WRONG[d['what']])
        procs[name]['door'].append(dict(method='!', path=d['what'], members=None, answer=WRONG[d['what']], during=None, who=None, line=row[0], wrong=True))
    elif kind == 'status': under_way(name, d) if 'during' in d else None; said(row, status_of(name)); asked_at_door(row, name, kind, d, answer)
    elif kind == 'quote': under_way(name, d) if 'during' in d else None; said(row, quote_of(name, d['market'], d['side'], d['amount'], stood(name, d))); asked_at_door(row, name, kind, d, answer)
    elif kind == 'market': under_way(name, d) if 'during' in d else None; said(row, market_of(name, d['market'], stood(name, d))); asked_at_door(row, name, kind, d, answer)
    elif kind == 'torn':
        # ---- the last line of a copy's record is cut off while the copy does not run: its next life finds a record
        # that ends in something which is no whole line.
        assert name not in procs and name in lives and name not in torn and d.get('bytes', '').isdigit() and 0 < int(d['bytes']) < 36, f'script line {row[0]}: a record is cut while its copy does not run'; torn[name] = 1; said(row, '-')
    elif kind == 'forge':
        # ---- a record is made that is not this ledger's: the record of a copy that ran, without one of its blocks.
        assert name not in procs and name not in lives and d.get('of') in lives and d.get('of') not in procs and d.get('without_the_block_of_slot', '').isdigit(), f'script line {row[0]}: a record made of the record of a copy that ran'
        false_records[name] = (d['of'], int(d['without_the_block_of_slot'])); said(row, '-')
    elif kind == 'stop':
        # ---- a copy started on a record that is not this ledger's is asked how it stands. It reads the ledger,
        # finds that the tree it read is not the ledger's, writes that into its journal and ends with 3. The
        # question gets no answer.
        proc = procs[name]; assert name in false_records and d == {'what': 'record'} and proc['at'] == 1, f'script line {row[0]}: the first question to a copy whose record is not this ledger\'s'
        proc['door'].append(dict(method='GET', path='/status', members={}, answer=None, during=None, who=None, line=row[0]))
        journal_next(name, 'stop', (landing, slot), 'record', 'the_tree_read_is_not_the_tree_of_the_ledger', f'script line {row[0]}'); end_life(name, f'script line {row[0]}'); said(row, '3')
    elif kind == 'node':
        # ---- (V68A) the test says what the node of a copy that reads by names is from here on: one that says so
        # many times first that it has not come as far as it is asked for; one that leaves the name of a
        # transaction out of what it names, one that has landed; or one that names such a transaction after all.
        # Nothing of this is on the ledger, and nothing is asked at a door: what the relay of that life wrote
        # down is held against these lines further down. (A life looks at the ledger once when it starts and once
        # for every question at its door: the line counts from the look that comes next.)
        life = procs[name]['life']; assert life['names'], f'script line {row[0]}: the node of a copy that reads by blocks is told nothing'
        next_look = 1 + len(procs[name]['door']); out_now = [x[1] for x in life['lapses'] if x[0] == 'leaves_out' and x[1] not in [y[1] for y in life['lapses'] if y[0] == 'names_after_all']]
        if set(d) == {'behind'}: assert d['behind'].isdigit() and 1 <= int(d['behind']) <= 9, f'script line {row[0]}: how often a node is behind'; life['lapses'].append(('behind', int(d['behind']), slot, next_look))
        elif set(d) == {'leaves_out'}:
            assert sum(1 for x in sent if x['name'] == d['leaves_out'] and x['ok']) == 1 and d['leaves_out'] not in [x[1] for x in life['lapses'] if x[0] == 'leaves_out'], f'script line {row[0]}: the name a node leaves out is that of a transaction that has landed, and it is told so once in a life'
            life['lapses'].append(('leaves_out', d['leaves_out'], slot, next_look))
        else: assert set(d) == {'names_after_all'} and d['names_after_all'] in out_now, f'script line {row[0]}: a node names after all what it was leaving out'; life['lapses'].append(('names_after_all', d['names_after_all'], slot, next_look))
        said(row, '-')
    elif kind == 'gone':
        # ---- (V68A) a copy that reads by names is asked how it stands, and ends instead of answering. Either its
        # node leaves out a transaction that made a leaf: the copy reads what it is named, holds its tree against
        # the ledger's, and they differ. Or its node names, after all, a transaction it had left out, of a slot
        # the copy has read: late. Either way the copy writes into its journal that it goes back, and to where,
        # and ends with 4. The question gets no answer. Where it went back to, and up to which slot every block
        # is to be read, is kept for its next life; whether it is the right place is held further down, against
        # its record.
        # (A name its node gives after all is late if its transaction landed after this life began: the life has
        # read past it. One that landed before, the life read when it began.)
        proc = procs[name]; life = proc['life']; shown = [x[1] for x in life['lapses'] if x[0] == 'names_after_all']; out_now = [x[1] for x in life['lapses'] if x[0] == 'leaves_out' and x[1] not in shown]
        after_all = [x for x in shown if next(y for y in sent if y['name'] == x)['slot'] > proc['born']]
        assert life['names'] and d == {'asked': 'STATUS', 'exit': '4'} and 'went_back' not in life and len(after_all) <= 1, f'script line {row[0]}: a copy by names ends with 4 once in a life'
        proc['door'].append(dict(method='GET', path='/status', members={}, answer=None, during=None, who=None, line=row[0], gone=True))
        if after_all:
            went = journal_next(name, 'back', (landing, slot), re.compile(r'to=\d+ every_block_to=\d+ in_a_row=1 late=\d+'), 'the_node_named_a_transaction_late', f'script line {row[0]}')
            to, upto, _, late = (int(x.split('=')[1]) for x in went.split(' ')); at = int(proc['journal'][proc['at'] - 1][1])
            assert late == next(x for x in sent if x['name'] == after_all[0])['slot'] and to < late <= upto == at, f'script line {row[0]}: it goes back to before the slot of the transaction it was named late, and every block up to the slot it looked at is to be read: {went}'
            life['late'] = late
        else:
            assert len(out_now) == 1, f'script line {row[0]}: a copy by names whose node leaves one name out ends with 4'
            went = journal_next(name, 'back', (landing, slot), re.compile(r'to=\d+ every_block_to=\d+ in_a_row=1'), 'the_node_named_less_than_the_ledger_holds', f'script line {row[0]}')
            to, upto = (int(x.split('=')[1]) for x in went.split(' ')[:2]); at = int(proc['journal'][proc['at'] - 1][1])
            hidden_slot = next(x for x in sent if x['name'] == out_now[0])['slot']; assert to < hidden_slot <= upto == at, f'script line {row[0]}: it goes back to before the slot of the transaction it was not named, and every block up to the slot it looked at is to be read: {went}'
        life['went_back'] = (to, upto); end_life(name, f'script line {row[0]}'); said(row, '-')
    elif kind == 'refused':
        # ---- the service is started with a master secret file others can read: it ends with 2 before it does anything.
        # (V68A) Three starts are refused, in this order: with a master secret file others can read; with the
        # address of its node in a file others can read; and with an address of another machine given in the open,
        # which the service does not repeat in what it says. Each time it ends with 2 and has written nothing:
        # the folder holds the two files the test put there.
        REFUSED = ['a_master_secret_file_others_can_read', 'a_file_with_the_address_of_its_node_that_others_can_read', 'an_address_of_another_machine_given_in_the_open']
        refused_so_far = sum(1 for r in script[:int(row[0])] if r[2] == 'refused'); assert name == 'open' and refused_so_far < 3 and d == {'what': REFUSED[refused_so_far]}, f'script line {row[0]}: a start that is refused'
        assert (e / 'service-open.stderr.txt').is_file() and (e / 'service-open-node.stderr.txt').is_file() and (c / 'work/service-open').is_dir(), f'script line {row[0]}: the start that was refused left nothing of what it said'
        said_of_the_node = (e / 'service-open-node.stderr.txt').read_text().splitlines()
        assert 'can be read by others than its owner (its mode is 644)' in (e / 'service-open.stderr.txt').read_text() and sorted(x.name for x in (c / 'work/service-open').iterdir()) == ['master.txt', 'node.txt'], 'what the service says of a master secret file others can read, and that it wrote nothing'
        assert len(said_of_the_node) == 2 and said_of_the_node[0].endswith('which holds the address of the node, can be read by others than its owner (its mode is 640): this service does not take an address from it') and said_of_the_node[1] == 'the address of the node was given in the open, and it is not of this machine: this service takes such an address as file:<path>, the first line of a file nobody but its owner can read', 'what the service says of an address of its node it does not take: nothing of the address itself'
        said(row, '2')
    elif kind == 'register': said(row, register_of(name, d['who'])); asked_at_door(row, name, kind, d, answer)
    elif kind == 'claim': said(row, claim_of(name, d['market'], d['who'])); asked_at_door(row, name, kind, d, answer)
    elif kind == 'opening': said(row, opening_of(name, d['market'], told_of(row, d))); asked_at_door(row, name, kind, d, answer)
    elif kind == 'create':
        # ---- a market is created: the data is the fee tier, the creator's owner hash, the state the market will be
        # opened from and the two notes its creator deposits, then the name, the symbol and the link.
        m = d['market']; x = take(name, 'creator'); slot = x['slot']; assert name == f'create_{m}' and m in LABELS and m not in created_at, f'{name}: a market of this run, created once'; _, bps, _, title, symbol, link = MARKETS[LABELS.index(m)]; supply, lamport = made[f'supply_{m}']
        assert (supply['what'], lamport['what'], supply['amount'], lamport['amount'], supply['asset'], lamport['asset'], supply['owner'], lamport['owner']) == ('supply', 'lamport', SUPPLY, DUST, m, 'sol', f'market_{m}', f'market_{m}'), f'{m}: the whole supply and one lamport, for the market\'s address'
        # The state a market is created in is the one anybody can name: nothing in it, no key, and a salt of zero.
        nothing = le32(state_hash([num(v) for v in config_of(m)], [0] * 4, CURVE, 0, 0, 0))
        want_data = bytes([4]) + bps.to_bytes(2, 'little') + le32(wallets['creator']['owner']) + nothing + le32(supply['hash']) + le32(lamport['hash']) + bytes([len(title), len(symbol), len(link)]) + title.encode() + symbol.encode() + link.encode()
        assert x['data'] == want_data and x['metas'] == [meta(market_address[m], 0, 1), meta(key['creator'], 1, 1), meta(MINT[m], 0, 1), meta(TOKEN, 0, 0), meta(SYSTEM, 0, 0)], f'{m}: the create instruction'
        img = bytearray(1008); put(img, 0, b'GHOSTMK5'); put(img, AT['config'], b''.join(config_of(m))); put(img, AT['state'], nothing); put(img, AT['anchors'], le32(supply['hash']) + le32(lamport['hash']))
        put(img, AT['created'], slot.to_bytes(8, 'little')); img[AT['bump']] = market_bump[m]; put(img, AT['lengths'], bytes([len(title), len(symbol), len(link)])); put(img, AT['creator'], key['creator']); put(img, AT['mint'], MINT[m])
        put(img, AT['name'], title.encode()); put(img, AT['symbol'], symbol.encode()); put(img, AT['link'], link.encode()); image[m] = bytes(img)
        assert (sn / f"{x['seq']:03}-{name}.market.bin").read_bytes() == image[m], f'{m}: the market account as created'
        settled(x, {'creator': -MARKET_RENT, f'market_{m}': MARKET_RENT}); size_of(x, 'create market', 0, payer='creator'); reserve[m] = [supply, lamport]; created_at[m] = x['seq']; version[m] = 0; said(row, '-')
    elif kind == 'supply':
        m = d['market']; assert m in created_at and m not in supplied, f'{name}: after the creation, once'; deposit_step(take(name, 'creator'), 'creator', made[name], [32, 32], m); supplied.add(m); said(row, '-')
    elif kind == 'fund':
        n, = made[name]; assert (n['owner'], n['amount'], n['asset'], n['what']) == (d['to'], int(d['amount']), 'sol', 'funding'), f'{name}: a first note'; deposit_step(take(name, 'funder'), 'funder', [n], [0]); said(row, '-')
    elif kind == 'outside':
        # ---- a stranger deposits into the pool itself, in the default ring. It is a leaf of the tree GHOST's notes
        # are in, and no instruction of GHOST made it.
        if 'inside' in d:
            # It lands while a turn of the service is under way: the service was told its slot and decided before,
            # and its delivery has not reached the ledger yet. What it decided is what the policy says without this leaf.
            turn = by_name.get(d['inside']); assert turn is not None, f"{name}: there is no turn {d['inside']} for it to be inside of"
            td = fields(turn[4]); assert td.get('fate') in ('land_behind_a_deposit', 'land_past_a_deposit') and td.get('by') in procs and td.get('told', '').isdigit() and landing <= int(td['told']) < slot, f'{name}: the turn it lands inside of'
            pending[d['inside']] = (int(td['told']), decide(td['by'], int(td['told']), d['inside']))
        n, = made[name]; assert (n['owner'], n['amount'], n['asset'], n['what'], n['leaf']) == ('stranger', int(d['amount']), 'sol', 'outside', int(d['leaf'])), f'{name}: the stranger\'s note of the default ring'
        deposit_at_the_pool(take(name, 'stranger', SPP), 'stranger', n); outside.append(name); said(row, 'landed')
    elif kind == 'forged':
        # ---- he sends the pool bytes that look like its record of one more deposit, at the next leaf. The tree
        # does not move, and whoever follows the tree from the pool's records must not count it.
        assert int(d['leaf']) == len(t.leaves) and name not in made, f'{name}: it claims the next leaf, and no note of this run was made by it'
        forged[name] = record_forged(take(name, 'stranger', SPP), 'stranger'); said(row, 'landed')
    elif kind == 'junk':
        # ---- what a stranger deposits for a market's address: a note that is the market's and that nobody can use.
        n, = made[name]; m = d['market']; assert (n['owner'], n['amount'], n['asset'], n['what']) == (f'market_{m}', int(d['amount']), 'sol', 'stray'), f'{name}: a stray note of the market'
        x = take(name, 'stranger')
        if d['what'] == 'a_lamport_whose_body_is_a_blinding': assert n['ring_data'] == 0 and m not in supplied; deposit_step(x, 'stranger', [n], [32])
        elif d['what'] == 'an_order_that_names_bytes_which_are_no_address': assert n['ring_data'] == prf('stranger-ring-data', 1); deposit_step(x, 'stranger', [n], [156])
        else:
            # An order by its form: the service reads it, learns the address it pays, and finds out that nothing can
            # be encrypted to that address only when it builds the fill.
            assert d['what'] == 'an_order_that_pays_an_address_nothing_can_be_encrypted_to'
            o = dict(name=name, market=m, maker='dead_end', way='public', side=int(d['side']), limit=int(d['limit']), last_slot=int(d['expiry']), nonce=int(d['nonce']), held=n['amount'], seq=x['seq'], leaf=n['leaf'], spent_by=None)
            assert n['ring_data'] == order_hash(o, dead_end) and o['side'] == SIDE_BUY, f'{name}: the order it commits to'; deposit_step(x, 'stranger', [n], [156]); orders[name] = o
        said(row, '-')
    elif kind in ('public', 'hidden'):
        order_count += 1; m = d['market']; who = d['maker']
        o = dict(name=name, market=m, maker=who, way=kind, side=int(d['side']), limit=int(d['limit']), last_slot=int(d['expiry']), nonce=int(d['nonce']), held=int(d['amount']), spent_by=None)
        assert o['nonce'] == prf64('order-nonce', order_count) and first_slot < o['last_slot'] <= FAR and m in created_at, f'{name}: the number drawn for it; a last slot of this run, or one far beyond it; a market that exists'
        n = made[name][0]; o['leaf'] = n['leaf']; assert (n['what'], n['ring_data'], n['owner'], n['amount'], n['asset']) == ('order', order_hash(o, wallets[who]), f'market_{m}', o['held'], 'sol' if o['side'] == SIDE_BUY else m), f'{name}: the order note'
        if kind == 'public':
            # A public wallet's order: a deposit, with a blinding its maker draws and a body for the market's viewing key.
            assert o['side'] == SIDE_BUY and n['blinding'] == prf('public-order-blinding', order_count) and len(made[name]) == 1, f'{name}: a public wallet holds lamports'; x = take(name, who); deposit_step(x, who, [n], [156])
        else:
            # An order from shielded notes: the plain door, the anonymous rail, a relayer pays. Its maker spends one
            # note of hers; which one, the instruction says only by its nullifier.
            x = take(name, 'relayer'); assert x['data'][:2] == bytes([3, 19]), f'{name}: the plain transact door and the pool\'s ring_transact'
            tr = read_transact(x['data'][2:], name); assert len(tr['inputs']) == 1 and tr['inputs'][0][0] in by_nullifier, f'{name}: one note in'
            note_in = by_nullifier[tr['inputs'][0][0]]; outs = made[name]; assert (note_in['owner'], note_in['asset'], note_in['leaf']) == (who, 'sol' if o['side'] == SIDE_BUY else m, int(d['input'])) and note_in['amount'] >= o['held'], f'{name}: its maker pays with a note of her own, in the asset the order holds'
            assert [k['what'] for k in outs] == ['order'] + (['rest'] if note_in['amount'] > o['held'] else []) and sum(k['amount'] for k in outs) == note_in['amount'] and all(k['owner'] == who and k['asset'] == note_in['asset'] for k in outs[1:]), f'{name}: the order note, and the rest back to its maker'
            transact_step(x, 'plain', 'relayer', tr, [note_in], outs, [], []); size_of(x, 'hidden order', 1, payer='relayer', outputs=len(outs))
            # What was sent before it and failed is held against it now that it landed; and it went through the door
            # as it is: no public transfer, no marked output.
            as_changed(x, o, len(tr['outputs']))
        o['seq'] = x['seq']; o['landed'] = x['slot']; orders[name] = o; said(row, '-')
    elif kind == 'changed':
        # ---- before an order made of shielded notes is sent, a changed copy of it is, by the same relayer. It fails
        # on the ledger; what was sent is held against the order when the order lands.
        about = d.get('of'); what = d.get('what'); assert about in COPIES and about not in orders and what in COPIES[about] and name == f'{about}_{what}', f'{name}: a changed copy of an order that has not landed'
        why = FAILED.get(name); assert why, f'{name}: a changed copy is among what failed'
        copies_tried.setdefault(about, []).append((what, refused(name, 'relayer', why))); said(row, f'refused {why}')
    elif kind == 'stranger':
        # ---- a stranger got hold of a door before it was delivered: an opening the service prepared for the creator,
        # or a refund its maker gave a relayer. He sends it from his own wallet, as it is or with one thing
        # changed. Each fails; what he sent is held against the door when it is delivered.
        if 'market' in d: about = d['market']; assert version.get(about) == 0 and prepared.get(about), f'{name}: an opening that was prepared and not yet delivered'
        else: about = d['order']; assert about in orders and orders[about]['spent_by'] is None and d['what'] != "his_wallet_in_the_signer's_place", f'{name}: the refund of an order that was made and that nobody filled'
        why = FAILED.get(f'{name}.door'); assert why, f'{name}: what the stranger tried is among what failed'
        tried.setdefault(about, []).append((d['what'], refused(f'{name}.door', 'stranger', why))); said(row, f'refused {why}')
    elif kind == 'deliver':
        # ---- the creator delivers an opening the service prepared for her: one transaction, the market door with its
        # payload, signed by her alone. Which preparation it is, the door says by the first slot of its window.
        m = d['market']; file = (sn / f'refused-{name}.door.ix.bin') if f'{name}.door' in refusals else (sn / f'{cursor:03}-{name}.door.ix.bin'); assert file.is_file(), f'{name}: its transaction neither landed nor was refused'; asked = num(file.read_bytes()[34:42])
        assert asked in prepared.get(m, {}), f'{name}: no opening was prepared for a window that begins at slot {asked}'; proven = exported(prepared[m][asked], f'open-{MINT[m][:4].hex()}-s{asked}', 33)
        if f'{name}.door' in refusals:
            # Too late: the 32 slots of the preparation were over when her transaction landed. What she sent was
            # still true of the market, which nobody had opened: it is the clock that failed it. The validator
            # rolled it back and kept her fee.
            r = refused(f'{name}.door', 'creator', 'Err(Custom(7434))'); fresh, tr = failed_door(r, m, 'creator', [asked, asked + 32], proven[0])
            assert statement_of(image[m], fresh, tr) == proven[1] and version[m] == 0 and r['slot'] > asked + 32, f'{name}: the opening she was given, delivered when its window was over'; said(row, 'refused Err(Custom(7434))')
        else:
            market_door(f'{name}.door', 'creator', m, None, opening_row(m, [asked, asked + 32], service_key(m, 1)), proven)
            # What the stranger sent before her landed inside the window too: it is not the clock that failed it.
            assert all(asked <= r['slot'] for _, r in tried.get(m, [])) and image[m][AT['creator']:AT['mint']] == key['creator']; as_tried(sent[-1], m, 'market', 'creator'); said(row, 'landed')
    elif kind == 'alone':
        # ---- the creator opens a market with a pool key of her own and proofs she made herself, in the old way: a
        # stage, the rest of the stage, and the door that names it.
        m = d['market']; assert m in OWN_KEY and m in supplied and version[m] == 0, f'{name}: the market its creator opens herself'; before = landing; s = stage_begin(name, 'creator'); stage_writes(s)
        seen_at = s['last'] - 32; assert before <= seen_at, f'{name}: she proved for a window that begins at the slot she knew of'
        market_door(f'{name}.door', 'creator', m, s, opening_row(m, [seen_at, seen_at + 32], OWN_KEY[m]), exported('clients', name, 33)); assert not serves(m), f'{m}: the service\'s key opens a market its creator opened with her own'; said(row, 'landed')
    elif kind == 'refund':
        # ---- a refund: its maker built it; a relayer delivers it through the refund door, with its payload in one
        # transaction, or in the old way with a stage.
        assert d.get('order') in orders and d.get('way') in ('door', 'stage'), f'{name}: the refund of an order of this run, with a door or with a stage'; o = orders[d['order']]; m = o['market']; assert o['spent_by'] is None, f'{name}: an order nobody filled'; proven = exported('clients', name, 6); s = None
        if d['way'] == 'stage': s = stage_begin(name, 'relayer'); stage_writes(s)
        refund_door(f'{name}.door', m, o, s, proven); o['spent_by'] = name; o['paid_back'] = True; as_tried(sent[-1], o['name'], 'refund', 'relayer'); said(row, 'landed')
    elif kind == 'early':
        # ---- a maker wants her order back before its last slot. The refund she builds is a true statement with a
        # proof that verifies: the relation asks only that its first slot comes after the order's last. The clock
        # of the ledger had not reached that slot, and the program refused before it read the payload.
        assert d.get('order') in orders, f'{name}: an order of this run'; o = orders[d['order']]; m = o['market']; assert o['spent_by'] is None, f'{name}: an order nobody filled'; proof, public = exported('clients', name, 6)
        r = refused(f'{name}.door', 'relayer', 'Err(Custom(7442))'); dd = r['data']; assert dd[0] == REFUND_DOOR + WITH_PAYLOAD and 73 + 256 < len(dd) <= 73 + LARGEST and dd[1:33] == MINT[m] and dd[73:329] == proof, f'{name}: a refund door with its payload'
        tr = read_transact(dd[329:], name); never_made[r['name']] = [out['hash'] for out in tr['outputs']]
        assert refund_statement(m, dd[1:73], tr) == public and num(dd[33:41]) == o['last_slot'] + 1 > r['slot'] and [i for i, _ in tr['inputs']] == [f32(by_leaf[o['leaf']]['nullifier'])], f'{name}: the refund of this order, good from the slot after its last, sent before that slot'
        assert r['metas'] == on_the_wire(pool_metas('relayer', tr) + [meta(market_address[m], 0, 0)]), f'{name}: the account list'; said(row, 'refused Err(Custom(7442))')
    elif kind == 'again':
        # ---- a refund that landed is signed and sent once more, by the relayer who sent it before: the same
        # instruction under a new blockhash. The program's proof verifies as it did; the pool refuses, because the
        # order note is spent: its nullifier is recorded.
        first = next((x for x in sent if x['name'] == d.get('of', '') + '.door'), None); assert first and first['ok'] and first['data'][0] == REFUND_DOOR + WITH_PAYLOAD and first['by'] == 'relayer', f"{name}: {d['of']} is a refund that landed"
        r = refused(f'{name}.door', 'relayer', f'Err(Custom({SPENT}))'); assert r['data'] == first['data'] and r['metas'] == first['metas'] and r['slot'] > first['slot'], f'{name}: the same instruction, after the first'; said(row, f'refused Err(Custom({SPENT}))')
    elif kind == 'second':
        # ---- a maker does not know that the service paid her back, and has her own refund built and sent as she
        # would have: a true statement with a proof that verifies, good from the slot after her order's last, sent
        # after that slot by a relayer. The program's proof verifies as any refund's does; the pool refuses,
        # because the order note is spent: the service's refund recorded its nullifier. Nothing is paid twice.
        assert d.get('order') in orders and set(d) == {'order', 'after'}, f'{name}: an order of this run, and the door that paid it back'; o = orders[d['order']]; m = o['market']
        first = next((x for x in sent if x['name'] == d['after']), None)
        assert first and first['ok'] and first['by'] == 'service' and first['data'][0] == REFUND_DOOR + WITH_PAYLOAD and o['spent_by'] == d['after'] and o.get('paid_back'), f"{name}: {d['after']} is the refund door of the service that paid this order back"
        proof, public = exported('clients', name, 6); r = refused(f'{name}.door', 'relayer', f'Err(Custom({SPENT}))'); dd = r['data']
        assert dd[0] == REFUND_DOOR + WITH_PAYLOAD and 73 + 256 < len(dd) <= 73 + LARGEST and dd[1:33] == MINT[m] and dd[73:329] == proof and r['slot'] > first['slot'], f'{name}: a refund door with its payload, after the door of the service'
        tr = read_transact(dd[329:], name); never_made[r['name']] = [out['hash'] for out in tr['outputs']]
        assert refund_statement(m, dd[1:73], tr) == public and num(dd[33:41]) == o['last_slot'] + 1 <= r['slot'] and [i for i, _ in tr['inputs']] == [f32(by_leaf[o['leaf']]['nullifier'])], f'{name}: the refund of this order, good from the slot after its last, sent after that slot'
        assert r['metas'] == on_the_wire(pool_metas('relayer', tr) + [meta(market_address[m], 0, 0)]) and dd != first['data'] and dd[73:329] != first['data'][73:329], f'{name}: the account list of a refund a relayer pays for; and another refund than the service\'s, with a proof of its own'
        came_second.append(name); said(row, f'refused Err(Custom({SPENT}))')
    elif kind in ('tick', 'clock'):
        # ---- one turn of a copy of the service: one somebody asked for at its door, or one of its own, which only a
        # life that looks at the ledger by itself works. The script has the slot the service worked at; for a turn
        # of its own that is the slot its journal names, or the first slot of the window its door carries. The
        # policy, at that slot, does the same.
        own = kind == 'clock'; who = 'clock' if own else 'door'; p = d['by']; fate = d['fate']
        assert fate in ('land', 'land_behind_a_deposit', 'land_past_a_deposit', 'lose', 'lose_once', 'lose_and_copied', 'stop_before', 'stop_after', 'stop_in_flight') or re.fullmatch(r'late_[1-9]', fate), f'{name}: what became of its delivery'
        assert set(d) <= {'by', 'fate', 'told', 'inside', 'raced', 'indexer'} and (d.get('indexer') in ('honest', 'lies', 'silent')) == bool(procs[p]['indexer']), f'{name}: what the line of a turn says'
        if own: assert procs[p]['every'] and fate in ('land', 'land_past_a_deposit', 'stop_in_flight') + tuple(f'late_{i}' for i in range(1, 10)), f'{name}: a turn nobody asked for, by a life that works by itself'; own_names.add(name)
        else: asked_for_a_turn(p, name, None if fate in ('stop_before', 'stop_after') else answer)
        if 'inside' in d:
            # Another copy is in the middle of its turn: it was told its slot and decided before this one began, and
            # its delivery has not reached the ledger yet. This copy is told a later slot.
            assert d['inside'] in by_name, f"{name}: there is no turn {d['inside']} for it to be inside of"
            first = by_name[d['inside']]; fd = fields(first[4]); assert fd.get('raced') == name and fd.get('by') in procs and fd.get('told', '').isdigit() and d.get('told', '').isdigit() and landing <= int(fd['told']) < int(d['told']), f'{name}: the copy it races was told an earlier slot'
            pending[d['inside']] = (int(fd['told']), decide(fd['by'], int(fd['told']), d['inside']))
        if name in pending or 'raced' in d or fate in ('lose_and_copied', 'land_behind_a_deposit', 'land_past_a_deposit'): assert name in pending, f'{name}: nothing happened inside this turn'; told, (parts, plan) = pending.pop(name); assert d.get('told') == str(told), f'{name}: the slot it was told'
        else: told = told_of(row, d); parts, plan = decide(p, told, name)
        if plan is None:
            assert fate == 'land', f'{name}: a turn that delivers nothing has no delivery to lose'; outcome[name] = 'idle'; said(row, ' '.join(parts)); journal_turn(p, name, told, parts, None, answer, slot, who)
            if own: own_turns.append((p, told, answer))
            continue
        proc = procs[p]; proc['proofs'] += name not in proofs_counted; m = plan['m']; delivery = plan['delivery']; tells = plan['tells']; window = plan['row']['window']; back = plan['kind'] == 'refund'
        # (Every refund of the service in this run lands, and the service hears so: none is lost, late, raced
        # or stopped.)
        assert not back or (fate == 'land' and name not in pending and 'inside' not in d and not own), f'{name}: a refund of the service that did not simply land'
        # What the service was shown of the tree when it proved: as many leaves as it had read, or one more, if a
        # stranger's leaf landed before it saw the ledger's tree. And what it asked the indexer, if it was given
        # one: where the nullifiers of the notes it spends are not. An indexer that lied or said nothing is named in
        # the turn, and the turn goes on without it.
        proc['life']['trees'].append(plan['leaves'] + (fate == 'land_past_a_deposit'))
        if proc['indexer']: indexer_asked.append((d['indexer'], plan['spends'])); parts = parts + {'lies': ['indexer=said_what_the_ledger_does_not_bear_out'], 'silent': ['indexer=did_not_answer']}.get(d['indexer'], [])
        proven = exported(proc['work'], delivery, 6 if back else 33); assert back or proven[1][8] == plan['seen'], f'{name}: the service proved from the state it saw when it decided'
        if fate == 'stop_before':
            # The process is stopped with the delivery in its hands: both proofs made, the transaction signed,
            # nothing sent. Nothing of it is on the ledger: no transaction, no stage, no fee.
            end_life(p, name); outcome[name] = tells + ', stopped before'; said(row, 'STOPPED')
        elif fate == 'stop_in_flight':
            # The service's node said it took the transaction, and nothing reached the ledger; then the process was
            # stopped. The line of the turn is in its journal, and nothing after it. The transaction is still a
            # whole delivery, wherever it is.
            journal_turn(p, name, told, parts, delivery, None, slot, who); end_life(p, name); lost[name] = (plan, proven); stopped_on_the_way.append(name); outcome[name] = tells + ', stopped on its way'; said(row, 'STOPPED')
        elif fate == 'lose':
            # The service's node took the transaction, and it never reaches the validator. It stays a signed
            # transaction that the ledger would still take: a whole delivery. The service waited for it until the
            # ledger had confirmed a slot past the window of the delivery, and no longer.
            assert slot > window[1], f'{name}: the turn ended at slot {slot}; the window of its delivery ends with slot {window[1]}'
            lost[name] = (plan, proven); outcome[name] = tells + ', lost'; said(row, ' '.join(parts + [f'not_landed={delivery} why=it_did_not_land_within_its_window'])); journal_turn(p, name, told, parts, delivery, answer, slot, who)
        elif fate == 'lose_and_copied':
            # The same, and a stranger delivered the same fill from his own wallet while it was on its way: the
            # market's account changed, the service saw that, and stopped waiting inside the window.
            assert name in copies and copies[name]['slot'] <= slot <= window[1] and plan['seen'] != image[m][AT['state']:AT['anchors']], f'{name}: the market moved while the service waited, inside the window of its delivery'
            lost[name] = (plan, proven); outcome[name] = tells + ', lost and taken'; said(row, ' '.join(parts + [f'not_landed={delivery} why=the_market_has_moved_on'])); journal_turn(p, name, told, parts, delivery, answer, slot, who)
        elif 'raced' in d:
            # The other copy's delivery landed first. This copy's node ran its transaction against what the ledger
            # had confirmed: the program writes another statement than the one proven, and refuses. The node did
            # not send it. It is on no ledger and cost nothing; what it carried was seen by the node alone.
            r = refused_before_sending(f'{name}.door', 'service', 'Err(Custom(7435))'); failed_door(r, m, 'service', window, proven[0])
            assert plan['seen'] != image[m][AT['state']:AT['anchors']] and window[0] <= landing <= window[1], f'{name}: a door for a state the market has left, refused inside its window'
            # A transaction that was never sent has no slot of its own. The run wrote down where the ledger stood
            # when the node refused it: not before the delivery that won, not after the line that tells of the turn.
            assert landing <= r['slot'] <= slot, f"{name}: refused at slot {r['slot']}; the delivery that won landed in {landing}, and the turn was written down at {slot}"
            outcome[name] = tells + ', raced'; said(row, ' '.join(parts + [f'not_landed={delivery} why=refused_before_it_was_sent:_' + '{"InstructionError":[0,{"Custom":7435}]}'])); journal_turn(p, name, told, parts, None, answer, slot, who)
        else:
            # (A delivery that lands behind a stranger's leaf was proven against the root before that leaf.)
            root_lag = 1 if fate in ('land_behind_a_deposit', 'land_past_a_deposit') else 0
            if back:
                # A refund the service built: the refund door, signed and paid for by the service's wallet. Its order
                # had lapsed when the service was told its slot, and the door landed within the 32 slots the service
                # waits for it.
                o = plan['row']['order']; refund_door(f'{name}.door', m, o, None, proven, 'service'); o['spent_by'] = f'{name}.door'; o['paid_back'] = True
                assert o['last_slot'] < told < sent[-1]['slot'] <= window[1] == told + 32, f'{name}: the refund of an order that had lapsed when the service was told its slot, landed within 32 slots'
                refunds_by_service.append(dict(name=f'{name}.door', order=o['name'], way=o['way'], told=told, landed=sent[-1]['slot']))
            else: market_door(f'{name}.door', 'service', m, None, plan['row'], proven)
            root_lag = 0
            if fate == 'stop_after':
                # The process is stopped when its delivery has landed and before it hears so. The delivery is
                # whole; whatever the service would have written down afterwards, it did not.
                end_life(p, name); outcome[name] = tells + ', stopped after'; said(row, 'STOPPED')
            else:
                if plan['kind'] == 'claim': files[proc['work']]['claims'].pop(0)
                if fate == 'lose_once':
                    # The service's node said it took the transaction, and nothing reached the validator. The
                    # service waited, handed the same transaction in again, and that one landed inside its window.
                    # (What the relay wrote down of the two times is held against this further down.)
                    assert told < sent[-1]['slot'] <= window[1], f'{name}: a delivery that was handed in again, and landed inside its window'; lost_once.append(f'{name}.door')
                elif fate in ('land_behind_a_deposit', 'land_past_a_deposit'):
                    # A stranger deposited into the pool itself after the slot the service had decided at, and his
                    # leaf landed first: while the delivery was in the hands of the service's node, or before the
                    # service had seen the ledger's tree at all. The delivery was proven against the tree before
                    # that leaf, and landed behind it.
                    before = sent[-2]; assert before['name'] in outside and told < before['slot'] < sent[-1]['slot'] <= window[1], f'{name}: a leaf of a stranger between the decision and the landing'; (behind if fate == 'land_behind_a_deposit' else past).append(name)
                elif fate != 'land':
                    # The service's node took the transaction; it reached the validator so many slots later, by
                    # another way. The service waited, saw its own transaction confirmed, and said so.
                    assert sent[-1]['slot'] >= told + int(fate[5:]) and sent[-1]['slot'] <= window[1], f'{name}: a delivery that was late, and inside its window'
                outcome[name] = tells + {'lose_once': ', lost once', 'land': '', 'land_behind_a_deposit': ', behind a deposit', 'land_past_a_deposit': ', past a deposit'}.get(fate, ', late'); said(row, ' '.join(parts + [f'delivered={delivery}'])); journal_turn(p, name, told, parts, delivery, answer, slot, who)
    elif kind == 'copied':
        # ---- a stranger saw a delivery of the service on its way and delivers it himself: the same instruction with
        # his wallet in the place of the service's. The program knows no service: the statement names no payer,
        # and whoever pays may deliver a transition that is not an opening. If the market has not moved and the
        # window is open, it lands, and it is the transition the service proved: the same notes, to the same
        # owners. The stranger paid its fee and the tree's.
        turn = d.get('of', '').split('.')[0]; assert d.get('of') == f'{turn}.door' and turn in by_name and turn not in copies and turn not in pending, f'{name}: a delivery that is on its way, taken once'
        # The delivery is the one the service made in that turn, which is still going on: the service was told its
        # slot and decided before the stranger moved. (The line of that turn comes when the turn is over.)
        td = fields(by_name[turn][4]); assert td.get('fate') == 'lose_and_copied' and td.get('by') in procs and td.get('told', '').isdigit() and landing <= int(td['told']) <= slot, f'{name}: the turn it was taken from'
        parts_plan = decide(td['by'], int(td['told']), turn); plan = parts_plan[1]; assert plan is not None and plan['kind'] == 'fill', f'{name}: the service delivers a fill in that turn'
        m = plan['m']; proven = exported(procs[td['by']]['work'], plan['delivery'], 33); assert plan['seen'] == image[m][AT['state']:AT['anchors']] == proven[1][8], f'{name}: the fill of a market that has not moved'
        pending[turn] = (int(td['told']), parts_plan); market_door(f'{name}.door', 'stranger', m, None, plan['row'], proven); copies[turn] = sent[-1]; said(row, 'landed')
    elif kind == 'late':
        # ---- a delivery that was lost on its way turns up. Nobody signs anything now: it is the transaction the
        # service signed in that turn. The validator takes it into a block and runs it. If its window is over, the
        # program refuses it for that; if the market has moved on since the service decided, because the statement
        # the program writes is no longer the one proven; otherwise it is a whole delivery, and it lands.
        turn = name.split('.')[0]; assert name == f'{turn}.door' and turn in lost, f'{name}: the delivery of a turn that was lost'
        plan, proven = lost.pop(turn); m = plan['m']; window = plan['row']['window']; moved = plan['seen'] != image[m][AT['state']:AT['anchors']]
        at = int(refusals[name][1]) if name in refusals else int(ix_rows[cursor][1]) if cursor < len(ix_rows) else None; assert at is not None, f'{name}: the ledger ends before it'
        why = 7434 if at > window[1] else 7435 if moved else None
        if why is None: market_door(name, 'service', m, None, plan['row'], proven); said(row, 'landed')
        else:
            r = refused(name, 'service', f'Err(Custom({why}))'); failed_door(r, m, 'service', window, proven[0])
            assert plan['kind'] != 'fill' or why == 7434 or orders[plan['row']['order']['name']]['spent_by'] not in (None, name), f'{name}: its order was filled by another delivery'
            if turn in copies:
                # The delivery a stranger took: what the service sent is what he sent, but for who pays, and the
                # notes it would have made are the ones his made.
                his = copies.pop(turn); mine = [[key['stranger'].hex() if k == key['service'].hex() else k, signer, writable] for k, signer, writable in r['metas']]
                assert r['data'] == his['data'] and mine == his['metas'] and his['slot'] < r['slot'] and never_made.pop(name) == [f32(n['hash']) for n in made[his['name']]], f'{name}: the delivery the stranger delivered before it'
            said(row, f'refused Err(Custom({why}))')
    else: raise AssertionError(f'script line {row[0]}: {kind}?')
assert cursor == len(ix_rows) and answers == len(script) and not procs and not pending and not lost and not tried and not copies, 'the ledger and the script end together, no copy of the service is left running, and nothing that was lost is still on its way'
assert refusals_met == [r[0] for r in refusal_rows], f'refusals.tsv: exactly the refusals this run must have, in order: {refusals_met}'
told_as = {k: v + (', by itself' if k in own_names else '') for k, v in outcome.items()}
assert told_as == STORY, f'the turns of the service: {({k: (told_as.get(k), STORY.get(k)) for k in set(told_as) | set(STORY) if told_as.get(k) != STORY.get(k)})}'
fate_of = {n: ('left' if o['spent_by'] is None else ('paid back ' if o.get('paid_back') else 'filled ') + o['spent_by'].split('.')[0]) for n, o in orders.items()}
assert fate_of == FATE, f'what became of the orders: {({k: (fate_of.get(k), FATE.get(k)) for k in set(fate_of) | set(FATE) if fate_of.get(k) != FATE.get(k)})}'
assert not stages, 'a stage is left on the ledger'

# ----- what is left at the end -----
for m in LABELS:
    assert (sn / f'final-{m}.market.bin').read_bytes() == image[m], f'{m}: the market account at the end'
    assert num(image[m][AT['version']:AT['phase']]) == version[m] and num(image[m][AT['phase']:AT['state']]) == state[m]['phase'], f'{m}: version and phase at the end'
final_tree = (sn / 'final.tree.bin').read_bytes(); assert len(final_tree) == 40080 and f32(t.root) in final_tree, 'the tree account at the end holds the last root computed here'
assert len(t.leaves) == N and queue == len(rec) == len(spent) and history == len({int(r[1]) for r in leaf_rows}), 'leaves, roots and nullifier records of the run: one root for each slot in which the tree changed'
# Every transaction of this run landed in a slot of its own, so every change of the tree has a root of its own.
assert history == sum(1 for x in summary if x['kind'] in ('deposit', 'deposit at the pool itself', 'public order', 'hidden order', 'market door', 'refund door', 'market door, staged', 'refund door, staged')), 'one root for each transaction that changed the tree'
assert [r[:2] for r in rec] == records_seen, 'records.tsv: the nullifier records in ledger order'
assert len(set(tags_seen)) == len(tags_seen) == N, 'one tag a note, and none is used twice'
# The notes nobody spent say what the pool holds: custody in lamports, each vault in tokens, each supply whole.
unspent = [n for n in by_leaf.values() if n['leaf'] not in spent]; held = {}; stray = {m: sum(n['amount'] for n in unspent if n['what'] == 'stray' and n['owner'] == f'market_{m}') for m in LABELS}
for n in unspent: held[n['owner'], n['asset']] = held.get((n['owner'], n['asset']), 0) + n['amount']
assert sum(v for (_, a), v in held.items() if a == 'sol') == balance['custody'] - rent(0), 'custody is what the unspent notes hold in lamports'
for m in LABELS:
    assert sum(v for (_, a), v in held.items() if a == m) == SUPPLY == tokens[f'vault_{m}'] and tokens[f'creator_tokens_{m}'] == 0, f'{m}: the supply is whole, in the pool\'s vault, and its creator holds none of it in public'
    s = state[m]; assert held[f'market_{m}', m] == s['base'] and held[f'market_{m}', 'sol'] == s['quote'] + s['platform'] + s['creator'] + DUST + stray[m], f'{m}: the two reserve notes hold the reserves, what is owed in fees and the lamport; the rest of what its address owns is what strangers left there'
assert all(n['what'] != 'order' for n in unspent) and sorted(n['amount'] for n in unspent if n['what'] == 'stray') == [1, 5000, SOL9 // 50, SOL9], 'no order note is left; what the stranger deposited for nobody stays where it is'
# The notes the stranger deposited at the pool itself are his, in the default ring, and unspent: leaves of the tree
# that are no notes of GHOST's ring. What he only claimed is no leaf.
theirs = [n for n in by_leaf.values() if n['what'] == 'outside']
assert [(n['owner'], n['amount'], n['made_by']) for n in theirs] == [('stranger', 123_456_789, 'pool_deposit_by_a_stranger'), ('stranger', 4_321, 'pool_deposit_in_between'), ('stranger', 2_468, 'pool_deposit_a_node_leaves_out'), ('stranger', 7_777, 'pool_deposit_before_the_proof'), ('stranger', 9_999, 'pool_deposit_after_all')] == [(n['owner'], n['amount'], n['made_by']) for n in unspent if n['what'] == 'outside'] and outside == ['pool_deposit_by_a_stranger', 'pool_deposit_in_between', 'pool_deposit_a_node_leaves_out', 'pool_deposit_before_the_proof', 'pool_deposit_after_all'] and behind == ['tick07'] and past == ['free03'], 'the five leaves of this tree that no instruction of GHOST made'
assert list(forged) == ['pool_record_forged'] and all(be(v) not in t.leaves for v in forged.values()), 'a leaf that was only claimed is in the tree'
# The three markets at the end: one graduated and run by the service, one on its curve and run by the service, one
# opened by its creator and run by nobody.
assert (state['t300']['phase'], state['t200']['phase'], version['t400'], serves('t300'), serves('t200'), serves('t400')) == (POOL, CURVE, 1, True, True, False) and state['t400'] == FRESH, 'the three markets at the end'
# What the run cost each wallet in public: what it deposited or paid in rent and tree fees, and the fee of every
# transaction it signed, also of those that failed. The wallets of the two hidden traders never moved: they signed
# nothing, and paid for nothing.
DOORS = ('market door', 'refund door', 'market door, staged', 'refund door, staged')
landed = [(x['name'], x['kind'], x.get('payer')) for x in summary]; doors = lambda who: sum(1 for _, k, p in landed if k in DOORS and p == who)
publicly = {r: sum(o['held'] for o in orders.values() if o['way'] == 'public' and o['maker'] == r) for r in ROLES}
spent_public = {r: WALLET - balance[r] for r in ROLES}; hidden_orders = sum(1 for o in orders.values() if o['way'] == 'hidden')
want_spent = {'creator': 3 * MARKET_RENT + 3 * DUST + 3 * FEE, 'platform': RING_RENT, 'alice': 0, 'bob': publicly['bob'], 'carol': 0, 'relayer': (hidden_orders + doors('relayer')) * FEE, 'funder': 14 * SOL9, 'governance': 0,
              'stranger': publicly['stranger'] + sum(stray.values()) + sum(n['amount'] for n in theirs) + doors('stranger') * FEE, 'service': doors('service') * FEE}
fee_of = lambda units: SIGNATURE_FEE + -(-units * UNIT_PRICE // 10**6); small, door, back, hidden, deposit = fee_of(UNITS_OTHERWISE), fee_of(UNITS[24]), fee_of(UNITS[25]), fee_of(UNITS[3]), fee_of(UNITS[2])
# The creator: three creations, three deposits, the two openings she delivers with one transaction each and the
# one that came too late, and the opening she makes alone in the old way (a stage, the rest of it, the door). The
# relayer: eight hidden orders and the eight changed copies of two of them, each for the fee of a hidden order;
# two refunds with one transaction each, the refund that came too early, the one sent twice and the two that came
# after the service's, and one refund in the old way (a stage and its door). The
# stranger: five deposits through GHOST and five at the pool itself, the bytes he sent the pool as a record, four
# market doors and three refund doors that failed, and the delivery of the service he delivered himself. The
# service: fifteen deliveries through the market door that landed, four of them nobody asked it for, and two that
# failed on the ledger; two refunds through the refund door; the one its node refused cost nothing.
want_fees = {'creator': 3 * small + 3 * deposit + 3 * door + (2 * small + door), 'platform': small, 'alice': 0, 'bob': 9 * deposit, 'carol': 0, 'relayer': (hidden_orders + 8) * hidden + (2 + 4) * back + (small + back),
             'funder': 2 * deposit, 'governance': small, 'stranger': 5 * deposit + 5 * fee_of(UNITS_AT_THE_POOL[15]) + small + (4 + 1) * door + 3 * back, 'service': (15 + 2) * door + 2 * back}
assert fees == want_fees and sum(fees.values()) == sum(x['fee'] for x in sent), f'the fees each wallet paid: {fees} / {want_fees}'
want_spent = {r: v + fees[r] for r, v in want_spent.items()}
assert spent_public == want_spent and (doors('service'), doors('relayer'), doors('creator'), doors('stranger'), hidden_orders) == (15 + 2, 3, 3, 1, 8), f'what the run cost each wallet: {spent_public} / {want_spent}'
# What a delivery costs the service: the tree fee of the pool and the fee of its one transaction. The least fee it
# works for covers that almost three times. A delivery that fails on the ledger costs it the fee of the transaction
# and nothing else; one that its node refuses, or that never reaches the ledger, costs nothing. The fill a stranger
# delivered cost the service the fee of its own transaction, which failed; it cost the stranger a whole delivery.
# A refund costs the service the tree fee of the pool and the fee of its one transaction, which asks for fewer
# units than a market door; and it earns the service nothing: the note is paid back whole.
delivery_cost = FEE + door; refund_cost = FEE + back
assert delivery_cost == 10500 and refund_cost == 10350 and 2 * delivery_cost < LEAST_FEE and WALLET - balance['service'] == 15 * delivery_cost + 2 * door + 2 * refund_cost and door < delivery_cost, 'what the run cost the service'
assert balance['ring_account'] == RING_RENT and all(balance[f'market_{m}'] == MARKET_RENT for m in LABELS), 'the ring\'s account and the market accounts'
# The service's wallet opened no stage. The two stages of the run are the creator's, for the market she opens
# alone, and the relayer's, for the one refund in the old way; each was closed by its door.
begun = [(n, p) for n, k, p in landed if k == 'stage begin']; assert begun == [('t400_open_alone.begin', 'creator'), ('t400_refund_bob.begin', 'relayer')] and stage_rents == rent(84 + 1431 - 434) + rent(84 + 848 - 73), 'the stages of the run, and their rent'
# The doors that failed with their payload on them published the notes of a transition that did not happen; the
# one the service's node refused showed them to that node. A delivery made again makes other notes than the one
# that failed: what a copy of the service draws for a delivery comes from the master, the market's state and the
# slot the copy was told, and the two copies that raced were told different slots. Nothing ties a delivery that
# failed to the one that landed but the notes they spend. The refund that came too early would have made a note
# that nobody has: its order was filled later.
every_leaf = {f32(n['hash']) for n in by_leaf.values()}; raced_at = [int(fields(by_name[n][4])['told']) for n in ('tick06', 'tick06b')]
assert sorted(never_made) == ['t200_open_late.door', 't300_refund_alice.door', 't300_refund_dust.door', 't300_sell_alice_back.door', 'tick06.door', 'tick15.door'] and raced_at[0] < raced_at[1], 'the doors that failed with a whole payload, but for the one whose transition somebody else delivered'
assert [len(never_made[n]) for n in ('tick06.door', 'tick15.door', 't300_sell_alice_back.door', 't200_open_late.door', 't300_refund_dust.door', 't300_refund_alice.door')] == [3, 3, 1, 2, 1, 1] and not any(set(v) & every_leaf for v in never_made.values()), 'a note of a transition that did not happen is in the tree'

# ----- what the ledger saw -----
# Everything the run published: every instruction's bytes and accounts (the staged payloads are among them), every
# state of every market account. Each wallet is searched for by everything that could name it: its Solana address,
# its owner hash, its nullifier key, its viewing key and the hash of its shielded address.
def marks(w): return {'address': w['key'], 'owner hash': f32(w['owner']), 'owner hash, reversed': le32(w['owner']), 'nullifier key': f32(w['nk']), 'nullifier key, reversed': le32(w['nk']), 'viewing key': w['viewing'][1:],
                      'shielded address': f32(poseidon(w['owner'], hash_bytes(w['viewing']))), 'shielded address, reversed': le32(poseidon(w['owner'], hash_bytes(w['viewing'])))}
states = sorted((p.name, p.read_bytes()) for p in sn.iterdir() if p.name.endswith('.market.bin')); assert len(states) == 3 + 19 + 3, 'every state of every market account: three creations, nineteen doors, three at the end'
assert len(published) == len(sent) == len(ix_rows) + len(refusal_rows) and unsent_met == list(UNSENT) and [x['name'] for x in never_sent] == list(UNSENT), 'what the run published: every transaction the ledger took, those that failed among them; what a node refused is not among it'
# The tables of the run are in the order of the ledger: the accounts and the balances of each transaction, then
# those of the next; the tokens after each transaction that succeeded; each leaf in the slot its transaction landed in.
# (The accounts of the transaction a node refused are written down where it was made; no balance has a line for it.)
assert [r[0] for r in acc if r[0] not in unsent] == [x['name'] for x in sent for _ in x['metas']] and [r[0] for r in acc if r[0] in unsent] == [x['name'] for x in never_sent for _ in x['metas']] and [r[0] for r in lam] == [x['name'] for x in sent for _ in WATCHED] and [r[0] for r in tok] == [x['name'] for x in sent if x['ok'] for _ in TOKENS], 'accounts.tsv, lamports.tsv and tokens.tsv: in the order of the ledger'
slot_of = {x['name']: x['slot'] for x in sent}; assert all(slot_of.get(r[2]) == int(r[1]) for r in leaf_rows), 'leaves.tsv: each leaf in the slot its transaction landed in'
signed = {r: [] for r in ROLES}
for x in sent: signed[x['by']].append(x['name'])
assert [x['name'] for x in sent if not x['ok']] == list(FAILED) and {r: v for r, v in failed_by.items() if v} == {'stranger': ['t300_open_taken.door', 't300_open_cut.door', 't300_open_padded.door', 't300_open_six_accounts.door', 't300_refund_carol_cut.door', 't300_refund_carol_padded.door', 't300_refund_carol_five_accounts.door'], 'relayer': ['t300_sell_alice_back.door', 't300_refund_carol_again.door', 't300_refund_dust.door', 't300_pool_sell_bob_tokens_out', 't300_pool_sell_bob_tokens_in', 't300_pool_sell_bob_lamports_and_tokens_out', 't300_pool_sell_bob_marked', 't300_pool_sell_bob_lamports_out', 't300_pool_sell_bob_no_mark', 't300_refund_alice.door', 't300_pool_buy_carol_first_marked', 't300_pool_buy_carol_second_marked'],
                                                                                                   'service': ['tick15.door', 'tick20.door'], 'creator': ['t200_open_late.door']}, 'what failed on the ledger, and who had signed it'
# Every changed copy was held against the order it was made from when that order landed: eight, before two orders,
# in the order they were sent. Six the program refused, two the pool.
assert not copies_tried and [(n, o) for n, o, _, _ in copies_held] == [(f'{o}_{w}', o) for o, ws in COPIES.items() for w in ws] and len(copies_held) == 8, 'the changed copies, each held against its order'
copies_by = {k: sum(1 for _, _, _, said_here in copies_held if said_here == k) for k in (TOKEN_IN_THE_OPEN, MARKED, None)}; assert copies_by == {TOKEN_IN_THE_OPEN: 3, MARKED: 3, None: 2}, f'what the door said of the changed copies: {copies_by}'
# No order made of notes moved anything in the open, and none marked an output: the door let each through as it was.
through_door_three = [x for x in sent if x['ok'] and x['program'] == RING_ID and x['data'][0] == 3]
assert [x['name'] for x in through_door_three] == [n for n, o in orders.items() if o['way'] == 'hidden'] and all(at_the_door(x['data'], x['name']) is None for x in through_door_three), 'what went through the door for a wallet\'s own notes: the orders made of notes, and nothing else'
# The pool's accounts for the tokens hold what they held, and so does the creator's: no token moved in the open
# after the three supplies were deposited.
assert all(tokens[f'vault_{m}'] == SUPPLY and tokens[f'creator_tokens_{m}'] == 0 for m in LABELS), 'the whole supply of every token is in the pool'
def named(role):
    """Which instructions name a wallet, by what; and how many states of a market account do."""
    out = {}; mk = marks(wallets[role])
    if role == 'service': del mk['viewing key']     # the service's viewing key is searched for on its own, below
    for name, data, keys_ in published:
        for what, v in mk.items():
            if v in data or (what == 'address' and v in keys_): out.setdefault(name, set()).add(what + (' (account)' if v in keys_ and v not in data else ''))
    return out, sum(1 for _, img in states if any(v in img for v in mk.values()))
seen = {r: named(r) for r in ROLES}
assert seen['alice'] == ({}, 0) and seen['carol'] == ({}, 0) and signed['alice'] == signed['carol'] == [], 'a hidden trader is named by something the run published'
for r in ('funder', 'governance', 'relayer', 'service'):
    assert seen[r] == ({n: {'address (account)'} for n in signed[r]}, 0), f'{r}: named by what its wallet signed, as the signer, and by nothing else'
# Bob's public wallet is named twice more: two changed copies of his sale would have sent a lamport to it in the
# open, and a public transfer names where it goes. They failed, and what they carried is public all the same. His
# sale itself names nobody.
want_bob = {n: {'address (account)'} for n in signed['bob']}; want_bob.update({'t300_pool_sell_bob_lamports_and_tokens_out': {'address (account)'}, 't300_pool_sell_bob_lamports_out': {'address (account)'}})
assert seen['bob'] == (want_bob, 0), 'bob: named by what his wallet signed, and by the two changed copies that would have paid a lamport to it'
# The stranger is named the same way, and once more: a deposit of the default ring says in the open whose note it
# makes. That is the default ring: it hides what and how much, and never who. No note of GHOST's ring says so.
want_stranger = {n: {'address (account)'} for n in signed['stranger']}; want_stranger['pool_deposit_by_a_stranger'] = want_stranger['pool_deposit_in_between'] = want_stranger['pool_deposit_a_node_leaves_out'] = want_stranger['pool_deposit_before_the_proof'] = want_stranger['pool_deposit_after_all'] = {'address (account)', 'owner hash'}
assert seen['stranger'] == (want_stranger, 0), 'the stranger: named by what his wallet signed, and by the deposit he made at the pool itself'
assert signed['bob'] == [n for n, o in orders.items() if o['way'] == 'public' and o['maker'] == 'bob'] and len(signed['stranger']) == 5 + 6 + 7 + 1 and signed['funder'] == ['fund_alice', 'fund_carol'] and signed['governance'] == ['activation'], 'what the public wallets signed: their deposits; the stranger also what he did at the pool itself, his seven attempts and the delivery he took'
assert all(re.fullmatch(r'(tick\d\db?|free\d\d)\.door', n) for n in signed['service']) and len(signed['service']) == 15 + 2 + 2 and all(x['data'][0] in (MARKET_DOOR + WITH_PAYLOAD, REFUND_DOOR + WITH_PAYLOAD) for x in sent if x['by'] == 'service') and [x['name'] for x in sent if x['by'] == 'service' and x['data'][0] == REFUND_DOOR + WITH_PAYLOAD] == ['tick14.door', 'tick21.door'], 'the service\'s wallet signed its deliveries, one transaction each, and nothing else: market doors, and two refund doors'
assert all(x['by'] == 'service' and x['data'][0] == MARKET_DOOR + WITH_PAYLOAD for x in never_sent), 'what a node refused was a delivery of the service'
want_creator = {n: {'address (account)'} for n in signed['creator']}; want_creator.update({f'create_{m}': {'address (account)', 'owner hash, reversed'} for m in LABELS})
# (And once more: the changed copy that would have deposited a token names the wallet whose token account it is.)
want_creator['t300_pool_sell_bob_tokens_in'] = {'address (account)'}
assert seen['creator'] == (want_creator, len(states)), 'the creator: her wallet creates, deposits and delivers the openings; her owner hash is in what she creates and in every market account'
assert seen['platform'] == ({'registration': {'address (account)'}}, len(states)), 'the platform: its wallet registers the ring; its owner hash is in every market account, and no instruction carries it'
# The viewing key the markets' notes are encrypted to is published nowhere; neither is the master, nor anything the
# service derives from it.
secrets = {'the viewing key of the markets': wallets['service']['viewing'][1:], 'the master': master, 'the seed of the service': sha(b'GHOST V50A service identity' + master)}
for what, v in secrets.items(): assert not any(v in data for _, data, _ in published) and not any(v in img for _, img in states), f'{what} is published'
# A market is named by its creation and by the doors that open for it. No order names its market: not a deposit,
# and not a transaction of its maker.
for m in LABELS:
    where = {name for name, data, keys_ in published if market_address[m] in keys_ or market_address[m] in data}
    want_where = {f'create_{m}'} | {x['name'] for x in summary if x['kind'] in DOORS and market_address[m].hex() in [r[2] for r in accounts_of[x['name']]]}
    # The doors that failed are on the ledger, and name their market: twelve of t300, one of t200. (The thirteenth
    # of t300 is the refund the stranger sent with five accounts: the market's address would have been the sixth.)
    failed_here = {x['name'] for x in sent if not x['ok'] and market_address[m].hex() in [k for k, _, _ in x['metas']]}; assert len(failed_here) == {'t300': 12, 't200': 1, 't400': 0}[m], f'{m}: the doors that failed'; want_where |= failed_here
    assert where == want_where and all(n.startswith('create_') or n.endswith('.door') for n in where), f'{m}: named by its creation and its doors only'
# Nothing the run published holds a hidden number in the clear: not a reserve, a fee, an amount paid, a hidden
# order's amount, a blinding or a pool key. What a deposit shows by its nature is public and is not searched for.
deposits_made = {x['name'] for x in summary if x['kind'] in ('deposit', 'deposit at the pool itself', 'public order')}
public_numbers = {SUPPLY, 0} | {n['amount'] for name in deposits_made for n in made[name]}
hidden_numbers = set(); pool_keys = {service_key(m, v) for m in ('t300', 't200') for v in range(1, version[m] + 1)} | set(OWN_KEY.values())
for m in LABELS: hidden_numbers |= set(vec(state[m]))
hidden_numbers |= {n['amount'] for n in by_leaf.values()} | {o['held'] for o in orders.values() if o['way'] == 'hidden'}
hidden_numbers = {v for v in hidden_numbers - public_numbers if v >= 2**24}
blindings = {n['blinding'] for n in by_leaf.values()} | pool_keys
searched = [v.to_bytes(8, 'little') for v in hidden_numbers] + [f32(v) for v in blindings] + [le32(v) for v in blindings]
found_in_the_clear = [(name, v.hex()) for name, data, _ in published if name not in deposits_made for v in searched if v in data] + [(name, v.hex()) for name, img in states for v in searched if v in img]
assert not found_in_the_clear and len(hidden_numbers) >= 30 and len(pool_keys) == version['t300'] + version['t200'] + 1, f'a hidden value in the clear: {found_in_the_clear[:3]}'

# ----- what the service asked its node -----
# Between each copy of the service and the validator stood a relay that passed every question and every answer on
# and wrote down what was asked: the name of each question, and of a transaction that was handed in its signature,
# whether the node was asked to run it first, and what the relay did with it.
# Each life begins with a line of its own. Of a question for a block the slot is written down, and of one for the
# pool's tree account how many leaves the tree had in the answer, and where its newest root stood; and of one for
# the pool's registry account of a mint of this run, the mint and the number the answer held.
handed_in = {}; questions = {}; slots_told = {}; node_lives = {}
def to58(b):
    n = int.from_bytes(b, 'big'); out = ''
    while n: n, r = divmod(n, 58); out = ALPHABET[r] + out
    return '1' * (len(b) - len(b.lstrip(bytes(1)))) + out
def from58(text, size):
    n = 0
    for ch in text: n = n * 58 + ALPHABET.index(ch)
    return n.to_bytes(size, 'big')
assert sorted(lives) == ['a', 'b', 'c', 'x'], 'the copies of the service that ran'
for copy in sorted(lives):
    slots_told[copy] = []; node_lives[copy] = []
    for l in (e / f'service-{copy}.asked.txt').read_text().splitlines():
        l = l.split('\t')
        if l == ['@']: node_lives[copy].append(dict(slots=[], blocks=[], trees=[], numbers=[], names=[], read=[], behind=0, order=[], looks=[], last='', tree_slots=[])); continue
        assert node_lives[copy], f'service {copy}: its relay wrote something down before its first life began'; of_life = node_lives[copy][-1]; questions[l[0]] = questions.get(l[0], 0) + 1; was = of_life['last']; of_life['last'] = l[0] + ('.tree' if l[1:2] == ['tree'] else '')
        if l[0] == 'sendTransaction': assert len(l) == 4 and len(l[1]) == 128 and l[2] in ('run_first', 'as_it_is') and l[3] in ('passed_on', 'lost', 'line_closed'), f'service {copy}: a transaction handed in: {l}'; handed_in.setdefault(l[1], []).append((copy, l[2], l[3]))
        elif l[0] == 'getSlot': assert len(l) == 2 and l[1].isdigit(), f'service {copy}: a question for the slot, and the slot it was told: {l}'; slots_told[copy].append(int(l[1])); of_life['slots'].append(int(l[1])); of_life['looks'] += [(int(l[1]), len(of_life['trees']) - 1)] if was == 'getAccountInfo.tree' else []
        elif l[0] == 'getBlock': assert len(l) in (2, 3) and l[1].isdigit() and l[2:] in ([], ['names']), f'service {copy}: a question for a block, and its slot: {l}'; of_life['order' if l[2:] else 'blocks'].append(int(l[1]))
        elif l[0] == 'getSignaturesForAddress':
            # (V68A) Which transactions named an address: the pool's or the program's. Either the node said it had
            # not come as far as it was asked for, and the validator was not asked; or the answer went on, with so
            # many names in it, whole or with the one name taken out that the test said this node does not hold.
            assert len(l) in (3, 4) and l[1] in (to58(SPP), to58(RING_ID)) and (l[2:] == ['behind'] or l[2].isdigit() and l[3] in ('whole', 'one_left_out')) and of_life['slots'], f'service {copy}: a question for the names of an address: {l}'
            if l[2] == 'behind': of_life['behind'] += 1
            else: of_life['names'].append((l[1] == to58(RING_ID), int(l[2]), l[3] == 'one_left_out', of_life['slots'][-1]))
        elif l[0] == 'getTransaction': assert len(l) == 2 and 80 <= len(l[1]) <= 90, f'service {copy}: a question for one transaction, by its name: {l}'; of_life['read'].append(from58(l[1], 64).hex())
        elif l[0] == 'getAccountInfo' and len(l) > 1 and l[1] == 'number':
            # The registry held the number of the mint, and no other: what the service was told is what the ledger starts with.
            assert len(l) == 4 and l[2] in [MINT[m].hex() for m in LABELS] and l[3] == str(NUMBER[LABELS[[MINT[m].hex() for m in LABELS].index(l[2])]]), f'service {copy}: a question for the pool\'s record of a mint, and the number it was told: {l}'; of_life['numbers'].append(LABELS[[MINT[m].hex() for m in LABELS].index(l[2])])
        elif l[0] == 'getAccountInfo' and len(l) > 1: assert len(l) == 5 and l[1] == 'tree' and all(x.isdigit() for x in l[2:]), f'service {copy}: a question for the tree account: {l}'; of_life['trees'].append((int(l[2]), int(l[3]))); of_life['tree_slots'].append(int(l[4]))
        else: assert len(l) == 1 and l[0] in ASKED, f'service {copy} asked its node something this check does not know: {l[0][:40]!r}'
    assert len(node_lives[copy]) == len(lives[copy]), f'service {copy}: one part of its relay\'s record for each of its lives'
assert sorted(questions) == ASKED, f'what the service asked its node: {sorted(questions)}'
# A transaction is handed in once with a trial run, by one copy, and after that as it is. What became of it the
# first time is what became of it every time, but for the one that was lost once: that was lost the first time, and
# passed on every time after, and there was a time after.
signature_of = {x['name']: x['signature'] for x in sent}; signature_of.update({x['name']: x['signature'] for x in never_sent})
assert lost_once == ['tick10.door'], 'the one delivery that was lost once'; again = [signature_of[n] for n in lost_once]
for sig, tries in handed_in.items():
    assert tries[0][1] == 'run_first' and all(x[1] == 'as_it_is' for x in tries[1:]) and len({x[0] for x in tries}) == 1, f'the transaction {sig[:16]}: handed in once with a trial run, and after that as it is'
    assert [x[2] for x in tries] == (['lost'] + ['passed_on'] * (len(tries) - 1) if sig in again else [tries[0][2]] * len(tries)) and (sig not in again or len(tries) >= 2), f'the transaction {sig[:16]}: what became of it each time it was handed in'
became = lambda what: [sig for sig, tries in handed_in.items() if tries[0][2] == what]
# What reached the validator through the relay, the first time or a later one.
through_the_relay = [sig for sig, tries in handed_in.items() if tries[-1][2] == 'passed_on']
# Passed on to the validator: the deliveries that landed from the service's own node, and the one the node refused.
# Lost: the six the test took off the wire for good, each of which reached the ledger later by another way, and
# the one it took off the wire once. Line closed: the one the service held when it was stopped; no ledger and no
# table of this run has its signature.
late = ['tick15.door', 'tick19.door', 'tick20.door', 'free01.door', 'free02.door', 'free04.door']; direct = [x['name'] for x in sent if x['by'] == 'service' and x['name'] not in late + lost_once]
# Every slot a copy was told is one the validator had reached, no slot before an earlier one; and every slot the
# script or a journal says a copy worked at is a slot that copy was told.
for copy, told_slots in slots_told.items(): assert told_slots == sorted(told_slots) and first_slot <= told_slots[0] and told_slots[-1] <= last_slot + 64, f'service {copy}: the slots its node told it'
worked_at = [(fields(r[4])['by'], int(fields(r[4])['told'])) for r in script if r[2] in ('tick', 'clock') and 'told' in fields(r[4])] + [(r[3], int(fields(r[4])['told'])) for r in script if r[2] == 'opening']
assert all(s in slots_told[p] for p, s in worked_at) and len(worked_at) >= 30, 'a slot the service worked at is a slot its node told it'
# And every slot a line of a journal names is one: the service writes down the slot it last read the ledger at.
assert all(x in set(slots_told[p]) for p, named in journal_slots.items() for x in named) and sum(len(v) for v in journal_slots.values()) == journal_lines - sum(life_of.values()), 'a slot a journal names is a slot the node of that copy told it'
assert sorted(became('passed_on')) == sorted(signature_of[n] for n in direct + list(UNSENT)) and sorted(became('lost')) == sorted(signature_of[n] for n in late + lost_once), "what the relay passed on, and what was lost on the way"
assert sorted(through_the_relay) == sorted(signature_of[n] for n in direct + lost_once + list(UNSENT)), 'what reached the validator from the service itself'
stopped_with = became('line_closed'); assert len(stopped_with) == 1 and stopped_with[0] not in signature_of.values() and len(handed_in) == len(signed['service']) + len(never_sent) + 1, 'the delivery the service was stopped with is on no ledger'
assert [tries[0][0] for sig, tries in handed_in.items() if sig == signature_of['tick06b.door']] == ['b'] and all(tries[0][0] == 'a' for sig, tries in handed_in.items() if sig != signature_of['tick06b.door']), 'which copy handed in what'

# ----- what was asked at the doors -----
# The test wrote down, for each copy of the service, every question it asked at the door and every answer that came:
# `@` begins a life, `> n` is question n of that life, `< n` its answer, or `-` if the process was stopped before
# it answered. Each question is the one the script's line means. Each answer is the line the script has, as the
# door words it: a JSON object whose `said` is the answer's word and whose other members are the ones that word
# has, every value a text. A question asked while a delivery was on its way stands, with its answer, between the
# question for that turn and the turn's answer.
ANSWERS = {'STATUS': ['read', 'leaves', 'markets', 'open', 'orders', 'unread', 'addresses', 'asked', 'set_aside', 'pool_proofs', 'wallet'], 'QUOTE': ['out', 'fee', 'price', 'change', 'graduates'], 'NO-QUOTE': ['why'],
           'MARKET': ['slot', 'phase', 'valuation'], 'NO-MARKET': ['why'],
           'REGISTERED': ['orders_read'], 'NOT-AN-ADDRESS': [], 'QUEUED': [], 'ASKED-BEFORE': [], 'NO-SUCH-LEDGER': [], 'NO-SUCH-MARKET': [], 'OPENING': ['instructions'], 'NOT-READY': ['why'], 'WORKED': ['turn']}
def line_of(body, what):
    """An answer of the door as the line the service means, and the instructions that came with an opening."""
    o = json.loads(body); assert isinstance(o, dict) and isinstance(o.get('said'), str) and o['said'] in ANSWERS, f'{what}: an answer this check does not know: {body[:80]}'
    members = ANSWERS[o['said']]; assert sorted(o) == sorted(['said'] + members), f"{what}: the members of the answer {o['said']}"
    if o['said'] == 'OPENING':
        ixs = o['instructions']; assert isinstance(ixs, list) and all(isinstance(i, dict) and sorted(i) == ['accounts', 'data', 'program'] and isinstance(i['accounts'], list) for i in ixs), f'{what}: the instructions of an opening'
        assert all(isinstance(a, dict) and sorted(a) == ['key', 'signer', 'writable'] and isinstance(a['signer'], bool) and isinstance(a['writable'], bool) for i in ixs for a in i['accounts']), f'{what}: the accounts of an instruction'
        return f'OPENING {len(ixs)}', ixs
    assert all(isinstance(o[m], str) for m in members), f'{what}: every value of an answer is a text'
    return (o['turn'] if o['said'] == 'WORKED' else ' '.join([o['said']] + [o[m] if m == 'why' else f'{m}={o[m]}' for m in members])), None
door_questions = 0; asked_meanwhile = 0; cut_short = 0; openings_given = []; not_questions = 0
for copy, lives_of_door in sorted(door_lives.items()):
    assert (e / f'door-{copy}.txt').is_file(), f'door-{copy}.txt: there is no record of what was asked at the door of this copy'
    text = (e / f'door-{copy}.txt').read_text(); assert text.endswith('\n'), f'door-{copy}.txt: the record does not end with the end of a line'; lines = text.splitlines(); starts = [i for i, l in enumerate(lines) if l.startswith('@ ')]
    assert starts[:1] == [0] and len(starts) == len(lives_of_door) == life_of[copy], f'door-{copy}.txt: one part for each life of the copy'
    for n, expected in enumerate(lives_of_door):
        what = f'door-{copy}.txt, life {n}'; part = lines[starts[n] + 1:starts[n + 1] if n + 1 < len(starts) else len(lines)]
        assert lines[starts[n]] == f'@ {door_how[copy][n]}' and all(l[:2] in ('> ', '< ') for l in part), f'{what}: the line it begins with says how the life was started, and every other line is a question or an answer'
        asked = [(i, l.split(' ', 4)) for i, l in enumerate(part) if l[0] == '>']; got = [(i, l.split(' ', 2)) for i, l in enumerate(part) if l[0] == '<']
        assert [q[1] for _, q in asked] == [str(i) for i in range(len(expected))] and sorted(int(a[1]) for _, a in got) == list(range(len(expected))), f'{what}: {len(expected)} questions, each with a number, each answered once or cut short'
        where_asked = [i for i, _ in asked]; where_answered = {int(a[1]): i for i, a in got}
        for k, ((_, q), x) in enumerate(zip(asked, expected)):
            assert len(q) == 5 and (q[2], q[3]) == (x['method'], x['path']), f"{what}: question {k} is {q[2:4]}; the script's line {x['line']} asks {x['method']} {x['path']}"; body = q[4]
            if x.get('wrong'):
                # What was no question: the door's own answer, a status and one word, at once.
                status, _, answer = part[where_answered[k]].split(' ', 2)[2].partition(' ')
                assert body == '' and f"{status} {json.loads(answer)['said']}" == x['answer'] and sorted(json.loads(answer)) == ['said'] and where_answered[k] == where_asked[k] + 1, f"{what}: question {k} was no question, and the door answers {x['answer']}"
                not_questions += 1; continue
            if x['path'] == '/register':
                # An address, as the script's role has it: a byte for its kind, the role's key, a zero, its second key and its
                # viewing key. Nobody's is no role's.
                o = json.loads(body); assert sorted(o) == ['address'] and x['journal'] == '/register address=' + o['address'], f'{what}: question {k}: the address that was given'
                shielded = {r: '01' + f[1] + '00' + f[4] + f[3] for r, f in roles.items()}; assert (o['address'] == shielded[x['who']] if x['who'] in shielded else o['address'] not in shielded.values()), f"{what}: question {k}: the address of {x['who']}"
            elif x['members'].get('market', '') is None and x['path'] == '/market':
                o = json.loads(body); assert sorted(o) == ['market'] and x['journal'] == f"/market market={o['market']}" and bytes.fromhex(o['market']) not in MINT.values(), f'{what}: question {k}: a market that is none of this run'
            elif x['members'].get('market', '') is None:
                o = json.loads(body); assert sorted(o) == ['ledger', 'market'] and o['ledger'] == x['members']['ledger'] and x['journal'] == f"/claim market={o['market']} ledger={o['ledger']}" and bytes.fromhex(o['market']) not in MINT.values(), f'{what}: question {k}: a market that is none of this run'
            else: assert (body == '' if x['path'] == '/status' else json.loads(body) == x['members']), f'{what}: question {k} asks {body[:120]}'
            status, _, answer = part[where_answered[k]].split(' ', 2)[2].partition(' ')
            if x['answer'] is None: assert (status, answer) == ('-', '') and (x['path'] == '/work' or copy in false_records or x.get('gone')), f'{what}: question {k} was cut short by the stop of the process'; cut_short += 1
            else:
                assert status == '200', f'{what}: question {k} was answered with status {status}'; line, ixs = line_of(answer, f'{what}, question {k}'); assert line == x['answer'], f"{what}: question {k} was answered {line!r}; the script has {x['answer']!r}"
                if ixs is not None: openings_given.append(ixs)
            # Where it stands: answered before anything else is asked, but for a turn that was asked other things during.
            inside = [j for j, y in enumerate(expected) if y['during'] is not None and y['during'] == x['line'] and x['path'] == '/work']
            if x['during'] is not None and x['during'] in own_names:
                # (Nobody asked for the turn it was asked during: no question for that turn stands around it.)
                asked_meanwhile += 1; assert where_answered[k] == where_asked[k] + 1, f'{what}: question {k} was answered before the next was asked'
            elif x['during'] is not None:
                turn = max(j for j, y in enumerate(expected[:k]) if y['path'] == '/work' and y['line'] == x['during']); asked_meanwhile += 1
                assert where_asked[turn] < where_asked[k] < where_answered[k] < where_answered[turn], f"{what}: question {k} was asked and answered while the delivery of {x['during']} was on its way"
            elif not inside: assert where_answered[k] == where_asked[k] + 1, f'{what}: question {k} was answered before the next was asked'
            door_questions += 1
# An opening the door gave is the instruction its creator handed to the ledger, or tried to: byte for byte, account
# for account, as a transaction carries them.
for ixs in openings_given:
    assert len(ixs) == 1 and any(x['by'] == 'creator' and x['data'].hex() == ixs[0]['data'] and x['program'].hex() == ixs[0]['program'] and x['metas'] == on_the_wire([meta(bytes.fromhex(a['key']), a['signer'], a['writable']) for a in ixs[0]['accounts']]) for x in sent), 'an opening the door gave is the instruction the creator delivered'
assert asked_meanwhile == 7 and cut_short == 5 and len(openings_given) == 3 and door_questions == sum(1 for r in script if r[2] in ('status', 'quote', 'market', 'register', 'claim', 'opening', 'tick', 'stop', 'gone')), 'what was asked at the doors'

assert sorted(wrongs) == sorted(WRONG) and not_questions == len(WRONG), 'what was no question: each case once, each answered by the door alone'

# ----- the ledger, as the bridge heard the validator -----
# The bridge wrote down what the validator answered: for every transaction it handed in, that the validator took
# it; for every transaction of the run, where it landed, what it cost and what came of it; the blocks, with what
# each instruction invoked; and at the end what the final ledger holds. Neither the harness nor the service wrote
# that file. It says what the tables of the run say.
heard = (e / 'ledger.txt').read_text().splitlines(); version_line = heard[0].split(' '); at = 1; fed = []; fed_to = first_slot; finals = None; handed = []; waited = []
assert len(version_line) == 2 and version_line[0] == '4.3.2' and len(version_line[1]) == 64, 'ledger.txt: the pinned validator and the hash of its genesis'
while at < len(heard):
    part = heard[at].split(' '); at += 1
    if part[0] == 'SEND': assert len(part) == 3, f'ledger.txt: the validator did not take a transaction: {" ".join(part)[:160]}'; handed.append([part[1], int(part[2])])
    elif part[0] == 'WAIT': assert part[2] == 'LANDED' and len(part) == 7, f'ledger.txt: a transaction that was waited for and did not land: {" ".join(part)[:160]}'; waited.append([part[1], int(part[3]), int(part[4]), int(part[5]), part[6]])
    elif part[0] == 'FEED':
        assert finals is None and int(part[1]) == fed_to + 1 <= int(part[2]), 'ledger.txt: the blocks were read in order, each slot once'; fed_to = int(part[2]); count = int(heard[at]); fed += [l.split(' ') for l in heard[at + 1:at + 1 + count]]; at += 1 + count
    elif part[0] == 'FINAL':
        assert finals is None and int(part[1]) == last_slot and at + int(part[2]) == len(heard), 'ledger.txt: what is final is asked once, at the end, for the last slot of the run'; finals = [l.split(' ') for l in heard[at:]]; at = len(heard)
    else: raise AssertionError(f'ledger.txt: {" ".join(part)[:80]}?')
# The validator names the instruction that failed by its place in its transaction: the first, and only one.
error_of = lambda why: 'OK' if why is None else '{"InstructionError":[0,{"Custom":%d}]}' % int(re.fullmatch(r'Err\(Custom\((\d+)\)\)', why).group(1))
assert waited == [[x['signature'], x['slot'], x['fee'], x['cu'], error_of(None if x['ok'] else FAILED[x['name']])] for x in sent], 'ledger.txt: every transaction of the run, as the validator took it: its slot, its fee, its units and what came of it'
# The bridge handed in every transaction but those the service's own node passed on.
assert handed == [[x['signature'], x['bytes']] for x in sent if x['signature'] not in through_the_relay] and len(handed) == len(sent) - len(direct) - len(lost_once), 'ledger.txt: what reached the validator through the bridge, and what through the service\'s node'
# The blocks hold the instructions that succeeded, in the order of the run, each in its slot, with the accounts as
# the transaction's message has them; no instruction of a transaction that failed, and nothing of anybody else.
# After each comes what it invoked, as the validator recorded it: a line that begins with a plus.
blocks = []
for l in fed:
    if l[0] == '+': assert blocks and len(l) == 5 and l[1].isdigit() and int(l[1]) >= 2, 'ledger.txt: something an instruction invoked'; blocks[-1][1].append((int(l[1]), bytes.fromhex(l[2]), b'' if l[3] == '-' else bytes.fromhex(l[3])))
    else: blocks.append((l, []))
assert [b[0] for b in blocks] == [[str(x['slot']), x['program'].hex(), x['data'].hex(), ','.join(f'{m[0]}:{m[1]}{m[2]}' for m in x['metas'])] for x in sent if x['ok']] and fed_to >= last_slot == sent[-1]['slot'], 'ledger.txt: the blocks of the validator hold what succeeded, and only that'
assert finals == [[x['signature'], str(x['slot']), 'OK' if x['ok'] else 'ERR'] for x in sent] + [[x['signature'], 'NONE'] for x in never_sent], 'ledger.txt: the final ledger holds every transaction of the run as it was confirmed, and knows nothing of the one a node refused'
# Every transaction named a blockhash of the ledger it was sent to; the validator took none that did not.
assert len({x['signature'] for x in sent + never_sent}) == len(sent) + len(never_sent) and all(len(x['blockhash']) == 32 and x['blockhash'] != bytes(32) for x in sent + never_sent), 'signatures and blockhashes'

# ----- the pool's own record of every change of the tree -----
# The pool records a change by invoking itself with its tag 14 and the record; so a record is something an
# instruction invoked. Anybody can send the pool the same bytes. A record counts only directly under an instruction
# of the pool that changes its state: a deposit or a transaction, of the default ring or of a ring. This is what
# the service follows the tree by; here it is held against the leaves and the spent notes this checker computed
# from the instructions themselves.
RECORD = 14; CHANGES = {15: 'deposit', 16: 'transact', 17: 'merge', 18: 'ring deposit', 19: 'ring transact', 20: 'ring merge', 21: 'ring authority transact'}
def records_under(x, invoked):
    """The records that count, of what one instruction invoked: each with the tag of the instruction of the pool it
    stands under. The instruction itself ran at depth 1; what stands under something is the nearest thing before
    it that ran one level up."""
    out = []
    for i, (depth, program, data) in enumerate(invoked):
        if program != SPP or data[:1] != bytes([RECORD]): continue
        above = next(((q, d2) for h, q, d2 in reversed(invoked[:i]) if h == depth - 1), (x['program'], x['data']) if depth == 2 else None)
        if above is not None and above[0] == SPP and above[1][:1] and above[1][0] in CHANGES: out.append((above[1][0], data[1], data[2:]))
    return out
spent_by = {}
for leaf, who in spent.items(): spent_by[who] = spent_by.get(who, 0) + 1
next_leaf = 0; next_in_queue = 1; records_read = {'deposit': 0, 'ring deposit': 0, 'ring transact': 0}; looked_like_one = 0
for x, (_, invoked) in zip([x for x in sent if x['ok']], blocks):
    name = x['name']; looked_like_one += sum(1 for _, q, d2 in [(1, x['program'], x['data'])] + invoked if q == SPP and d2[:1] == bytes([RECORD]))
    found = records_under(x, invoked); mine = made.get(name, []); inputs = spent_by.get(name, 0)
    if not mine: assert not found and not inputs, f'{name}: the pool recorded a change of the tree where this check computes none'; continue
    assert len(found) == 1 and [n['leaf'] for n in mine] == list(range(next_leaf, next_leaf + len(mine))), f'{name}: one record of the pool, for the next leaves'
    under, kind, body = found[0]; r = Reader(body, f'{name}: the record of the pool'); records_read[CHANGES[under]] += 1
    if kind == 1:
        # A deposit: the pool writes the whole record. No note is spent; each output is a leaf with its tag and
        # what the pool publishes of it; then the place of the first leaf, the tree, and the lamports or tokens
        # that moved.
        assert under in (15, 18) and inputs == 0 and r.u(4) == 0, f'{name}: a deposit spends nothing'; leaves_ = []
        for _ in range(r.u(4)): r.take(32); leaves_.append(r.take(32)); r.take(r.u(4))
        assert r.u(4) == 0, f'{name}: no message'; r.take(33 + 16); first = r.u(8); into = r.take(32)
        moved = [(r.u(1), r.u(8), r.option32()) for _ in range(r.u(4))]; r.end()
        assert leaves_ == [f32(n['hash']) for n in mine] and all(flag == 1 for flag, _, _ in moved) and sum(v for _, v, _ in moved) == sum(n['amount'] for n in mine), f'{name}: the leaves and the amounts the pool recorded are the ones computed here'
    else:
        # A transaction: the pool writes the places it assigned -- where the first spent note stands in the queue
        # of this tree, and where the first new leaf stands in the tree. The rest is in the instruction.
        assert kind == 2 and under == 19 and inputs >= 1, f'{name}: a transaction of the ring'
        queues = [(r.take(32), r.u(8)) for _ in range(r.u(4))]; into = r.take(32); first = r.u(8); r.end()
        assert queues == [(tree, next_in_queue)], f'{name}: its spent notes take the next places in the queue of this tree'
    assert (first, into) == (next_leaf, tree), f'{name}: the pool recorded leaf {first} as the first; computed here: {next_leaf}'; next_leaf += len(mine); next_in_queue += inputs
assert next_leaf == N and next_in_queue == 1 + len(spent) == 1 + queue and sum(records_read.values()) == history and records_read['deposit'] == len(outside) == 5, 'the pool recorded every change of the tree, and no other'
# What looked like a record and was none: the bytes the stranger sent the pool.
assert looked_like_one == sum(records_read.values()) + len(forged), 'bytes that look like a record of the pool: its own, and the ones a stranger sent'

# ----- the ledger is this candidate's -----
# The validator reported the hash of its genesis. The genesis file of the ledger folder has that hash, and it holds
# the three program files of this candidate and every starting account this candidate wrote, each whole: address,
# lamports, data, owner. It also says how long a slot is.
genesis_bin = (ld / 'genesis.bin').read_bytes(); assert sha(genesis_bin).hex() == version_line[1], 'the genesis file of the ledger is not the genesis the validator reported'
LOADER = b58('BPFLoaderUpgradeab1e11111111111111111111111'); EVER = (2**64 - 1).to_bytes(8, 'little')
def record(address, lamports, data, owner, executable): return address + lamports.to_bytes(8, 'little') + len(data).to_bytes(8, 'little') + data + owner + bytes([executable])
starting = [l.split('\t') for l in (gn / 'accounts.tsv').read_text().splitlines()]; assert len(starting) == 4 + 10 + 9 + 4 and all(len(r) == 4 for r in starting), 'accounts.tsv: the tree, the pool\'s three accounts, ten wallets, three tokens with their vaults and their creator\'s accounts, the pool\'s record of each token and its counter'
for address, owner, lamports, data in starting:
    data = b'' if data == '-' else bytes.fromhex(data); assert genesis_bin.count(record(bytes.fromhex(address), int(lamports), data, bytes.fromhex(owner), 0) + EVER) == 1, f'the genesis of the ledger does not hold the starting account {address}'
begun = {r[0]: (r[1], int(r[2]), r[3]) for r in starting}
assert all(begun[key[r].hex()] == (SYSTEM.hex(), WALLET, '-') for r in ROLES) and begun[tree.hex()][0] == SPP.hex() and len(begun[tree.hex()][2]) == 2 * 40080 and begun[custody.hex()] == (SYSTEM.hex(), rent(0), '-'), 'the wallets, the tree and custody at the start'
for m in LABELS:
    mint_data = bytes.fromhex(begun[MINT[m].hex()][2]); vault_data = bytes.fromhex(begun[vault[m].hex()][2]); held_data = bytes.fromhex(begun[creator_tokens[m].hex()][2])
    assert len(mint_data) == 82 and num(mint_data[36:44]) == SUPPLY and mint_data[44] == 6 and mint_data[4:36] == key['creator'], f'{m}: the mint at the start: the whole supply, six decimals'
    assert (vault_data[:32], num(vault_data[64:72]), held_data[:32], held_data[32:64], num(held_data[64:72])) == (MINT[m], 0, MINT[m], key['creator'], SUPPLY), f'{m}: the vault is empty and its creator holds the supply at the start'
# The pool's registry at the start, byte for byte: a record is one byte that says what it is (5), seven that are
# nothing, the mint, and the number; the counter is one byte (6), seven that are nothing, and the next number.
for m in LABELS:
    assert begun[registry[m].hex()] == (SPP.hex(), rent(48), (b'\x05' + bytes(7) + MINT[m] + NUMBER[m].to_bytes(8, 'little')).hex()) and not on_curve(registry[m]), f'{m}: the pool\'s record of the mint at the start, with its number'
assert begun[token_counter.hex()] == (SPP.hex(), rent(16), (b'\x06' + bytes(7) + NEXT_NUMBER.to_bytes(8, 'little')).hex()), 'the pool\'s counter of its tokens at the start'
programs = [l.split('\t') for l in (gn / 'programs.tsv').read_text().splitlines()]
assert [(r[0], r[1]) for r in programs] == [('pool', SPP.hex()), ('token_program', TOKEN.hex()), ('program', RING_ID.hex())] and [r[2] for r in programs] == ['spp.so', 'token.so', 'sbf/ghost_atomic_cpi_gate.so'], 'programs.tsv: the three programs and their files'
for what, address, file in programs:
    # A program of the upgradeable loader is two accounts: one that names the other, and the other with the file
    # after 45 bytes that say since when it is there and who may replace it: here, thirty-two zero bytes, an
    # address no signature verifies for.
    elf = (c / file).read_bytes(); data_address = pda([bytes.fromhex(address)], LOADER); body = b'\x03\x00\x00\x00' + bytes(8) + b'\x01' + bytes(32) + elf
    assert genesis_bin.count(bytes.fromhex(address) + rent(36).to_bytes(8, 'little') + (36).to_bytes(8, 'little') + b'\x02\x00\x00\x00' + data_address + LOADER + b'\x01') == 1, f'the genesis of the ledger does not hold the program {what}'
    assert genesis_bin.count(data_address + rent(len(body)).to_bytes(8, 'little') + len(body).to_bytes(8, 'little') + body + LOADER + b'\x00') == 1, f'the genesis of the ledger does not run the file {file} as {what}, or somebody may replace it'
# The end of a genesis file: the ticks a slot, an unused number, the length of a tick (6.25 ms, no tick count, no
# hash count), then fees, rent, inflation, the epoch schedule and the kind of cluster (3: development).
tail = genesis_bin[-173:]; ticks_per_slot = num(tail[:8]); tick_seconds, tick_nanos = struct.unpack('<QI', tail[16:28])
assert tail[28:30] == b'\x00\x00' and (tick_seconds, tick_nanos) == (0, 6_250_000) and num(tail[-4:]) == 3 and ticks_per_slot in (64, 128, 256, 512), 'the genesis file: its clock and its kind'
assert struct.unpack('<QdB', tail[-(4 + 33 + 48 + 17):-(4 + 33 + 48)]) == (6960, 1.0, 50), 'the genesis file: its rent'
slot_seconds = ticks_per_slot * tick_nanos / 1e9

# ----- how long things took -----
# The run measured itself: how long each transaction took to be confirmed, and each turn of the service, with how
# much of the turn was waiting for the ledger. Nothing is concluded from the seconds here; the slots are the
# ledger's. A delivery must land within its window, which begins at the slot the service was told and is at most
# 32 slots long: how much of that each delivery used is counted here.
timing = [l.split('\t') for l in (sn / 'timing.tsv').read_text().splitlines()]; assert all(len(r) == 5 for r in timing), 'timing.tsv'
confirmed_ms = {r[1]: int(r[3]) for r in timing if r[0] == 'transaction'}; turn_ms = {r[1]: (int(r[2]), int(r[3]), int(r[4])) for r in timing if r[0] == 'turn'}
assert list(confirmed_ms) == [x['name'] for x in sent] and all(int(r[2]) == x['slot'] for r, x in zip((r for r in timing if r[0] == 'transaction'), sent)), 'timing.tsv: one line for every transaction, in order'
assert set(turn_ms) == set(STORY) and all(turn_ms[r[3]][0] == int(fields(r[4])['told']) for r in script if r[2] in ('tick', 'clock')), 'timing.tsv: one line for every turn, with the slot the service was told'
whole_run = [r for r in timing if r[0] == 'run']; assert len(whole_run) == 1 and len(timing) == len(sent) + len(STORY) + 2 and int(whole_run[0][2]) >= last_slot - first_slot > 0, 'timing.tsv: one line for the run as a whole'
# The while in which nothing happened and the life that works by itself was asked nothing: how often it asked its
# node for the newest slot. It looks every so many milliseconds, and a look asks once, or twice if it works a turn.
quiet = [r for r in timing if r[0] == 'quiet']; assert len(quiet) == 1 and quiet[0][1] == 'quiet00' and (int(quiet[0][3]), int(quiet[0][4])) == (2000, 400) and 1 <= int(quiet[0][2]) <= 2 * (2000 // 400 + 2), f'timing.tsv: the quiet while: {quiet}'
quiet_looks = int(quiet[0][2])
slot_ms_measured = round(int(whole_run[0][3]) / int(whole_run[0][2]))    # how long a slot really lasted on this machine
by_service = [d for d in deliveries if d['by'] == 'service']; by_creator = [d for d in deliveries if d['by'] == 'creator']
by_others = [d for d in deliveries if d['by'] not in ('service', 'creator')]; assert [(d['name'], d['by']) for d in by_others] == [('tick20_by_a_stranger.door', 'stranger')], 'one delivery of the service was delivered by a stranger'
assert len(by_service) == 15 and len(by_creator) == 3 and all(d['from_slot'] <= d['landed'] <= d['last'] <= d['from_slot'] + 32 for d in deliveries), 'every delivery landed inside its window'
assert [d['name'] for d in deliveries if d['staged']] == ['t400_open_alone.door'] and all(d['from_slot'] < d['landed'] for d in deliveries), 'one delivery went the old way; none landed in the slot it was decided in'
used = lambda ds: [min(d['landed'] - d['from_slot'] for d in ds), max(d['landed'] - d['from_slot'] for d in ds)]
# How long a delivery took, for the turns that delivered and heard so: from the command to the answer.
delivered_turns = [n for n, v in outcome.items() if v != 'idle' and ',' not in v and n not in own_names]; prepare = [turn_ms[n][1] - turn_ms[n][2] for n in delivered_turns]; whole = [turn_ms[n][1] for n in delivered_turns]; assert len(delivered_turns) == 7 + 2, 'the turns that delivered and heard so: seven through the market door, two through the refund door'
# The fill of alice's first order was proven for a window that ends with her order, not 32 slots on; the turn after
# her short order came after its last slot, and within the life of bob's order at a price nobody sells at.
clamped = next(d for d in by_service if d['name'] == 'tick03.door'); assert clamped['last'] == orders['t300_buy_alice']['last_slot'] < clamped['from_slot'] + 32, 'tick03: a window that ends where the order does'
assert all(d['last'] == d['from_slot'] + 32 for d in deliveries if d['name'] != 'tick03.door'), 'every other window is 32 slots long'
# The delivery that was only late landed three slots or more after the slot its turn was told, and still inside its
# window. So did the one that was lost once: how long the service waited before it handed it in again is measured in
# seconds, by the test, and not in slots. The one the service was stopped after landed like any other.
found = next(d for d in by_service if d['name'] == 'tick19.door'); assert found['landed'] - found['from_slot'] >= 3 and found['landed'] <= found['last'], 'tick19: late, and inside its window'
found = next(d for d in by_service if d['name'] == 'tick10.door'); assert found['from_slot'] < found['landed'] <= found['last'], 'tick10: handed in again, and inside its window'
assert left['tick21'] == {'t300_order_for_a_dead_end': 'set aside', 't400_buy_bob': 'a market it does not run', 't300_short_order_for_a_dead_end': 'kept back', 't300_buy_bob_low': 'refused by the rules'} and orders['t300_buy_alice_late']['last_slot'] < turn_ms['tick21'][0] <= orders['t300_buy_bob_low']['last_slot'], 'tick21: what the service left alone, and why'
# The refunds of the service. Two orders were paid back by it: the stranger's small one, a public deposit, and
# alice's short one, made of shielded notes. Each had lapsed when the service was told its slot; each door landed
# after that slot and within 32 slots of it; each was the oldest order the service could pay back in a turn that
# had nothing to pay and nothing to fill. The order paid back in tick21 was not the oldest that had lapsed: the
# short order for the dead end is older, and the service kept that back in the same turn. In the turn the
# stranger's small order was paid back, the order for the market the service does not run was still good, and so
# was the first order for the dead end, which is set aside and never lapses.
assert [(r['name'], r['order'], r['way']) for r in refunds_by_service] == [('tick14.door', 't300_dust_of_a_stranger', 'public'), ('tick21.door', 't300_buy_alice_late', 'hidden')] and all(orders[r['order']]['last_slot'] < r['told'] < r['landed'] <= r['told'] + 32 for r in refunds_by_service), f'the refunds of the service: {refunds_by_service}'
assert orders['t300_short_order_for_a_dead_end']['seq'] < orders['t300_buy_alice_late']['seq'] and orders['t300_short_order_for_a_dead_end']['last_slot'] < turn_ms['tick21'][0] and orders['t300_short_order_for_a_dead_end']['spent_by'] is None, 'tick21: the order kept back is older than the one paid back, had lapsed, and is left'
assert left['tick14'] == {'t300_order_for_a_dead_end': 'set aside', 't200_buy_bob': 'a market it does not run'} and orders['t400_buy_bob']['last_slot'] >= turn_ms['tick21'][0], 'tick14: what the service left alone; tick21: the order for the market it does not run was still good'
# Filling comes before paying back. The turn before the one that paid the stranger's small order back was told a
# slot after that order's last, too: it found an order it could fill, filled it, and left the small one where it
# was.
assert left['tick13'] == {'t300_order_for_a_dead_end': 'set aside', 't300_dust_of_a_stranger': 'lapsed'} and orders['t300_dust_of_a_stranger']['last_slot'] < turn_ms['tick13'][0] < turn_ms['tick14'][0] and STORY['tick13'] == 'fills t300_buy_bob_to_graduation', 'tick13: an order that could be paid back waited while another was filled'
# Every life after that one met the short order for the dead end, and found out once that it cannot be paid back:
# the turn says so, and no later turn of the same life does.
assert kept_backs == {'a': ['t300_short_order_for_a_dead_end'] * 4} and [r[3] for r in script if r[2] in ('tick', 'clock') and 'kept_back=' in r[5]] == ['tick21', 'tick23', 'free00', 'free05'] and left['tick24'].get('t300_short_order_for_a_dead_end') == 'kept back', f'the orders kept back: {kept_backs}'
# The refunds makers sent after the service's: one for each order the service paid back, each refused by the pool.
assert came_second == ['t300_refund_dust', 't300_refund_alice'], f'the refunds that came second: {came_second}'
assert left['tick04'] == {'t300_order_for_a_dead_end': 'set aside', 't300_dust_of_a_stranger': 'a fee below the least'} and left['tick03'] == {} and left['tick05'].get('t300_sell_alice') == 'refused by the rules', 'what the service left alone in other turns, and why'

# ----- the record each copy kept of the ledger -----
# A copy writes every block that held something for it into a file in its work folder, and a later life reads the
# ledger from there. The file is read here from its first byte: every line is whole and follows the line before it.
# What it holds is what the validator's blocks hold, as the bridge heard them: every transaction of this run that
# succeeded, in its slot, with what it named and what it invoked, and nothing else. A life begins where the record
# of the life before it ended, or one line earlier if that line was cut off; it asks its node for no block before
# that, and for every block after it, once.
def record_of(copy):
    kept = c / 'work' / f'service-{copy}' / 'record.bin'; assert kept.is_file(), f'service {copy}: this copy of the service left no record of the ledger'
    held = kept.read_bytes(); at = 0; chain = bytes(32); out = []
    while at < len(held):
        n = int.from_bytes(held[at:at + 4], 'little'); line = held[at + 4:at + 4 + n]; link = held[at + 4 + n:at + 36 + n]
        assert n >= 9 and len(link) == 32 and sha(chain + line) == link, f'the record of {copy}: a line that is not whole, or does not follow the line before it'
        out.append((line[0], int.from_bytes(line[1:9], 'little'), line[9:])); chain = link; at += 36 + n
    return out
def groups_in(holds, what):
    at = 0
    def take(n):
        nonlocal at
        assert at + n <= len(holds), f'{what}: it ends in the middle of something'; at += n; return holds[at - n:at]
    def one():
        program = take(32); height = int.from_bytes(take(4), 'little'); accounts = [take(32) for _ in range(int.from_bytes(take(4), 'little'))]; return program, height, accounts, take(int.from_bytes(take(4), 'little'))
    groups = []
    for _ in range(int.from_bytes(take(4), 'little')): inner = int.from_bytes(take(4), 'little'); groups.append((one(), [one() for _ in range(inner)]))
    assert at == len(holds), f'{what}: something is left behind its last instruction'; return groups
in_block = {x['slot']: (x, invoked) for x, (_, invoked) in zip([x for x in sent if x['ok']], blocks)}; leaf_slot = [int(r[1]) for r in leaf_rows]
BEGAN, BLOCK, NOTHING, HELD, REREAD = 0, 1, 2, 3, 4; MARK = 16; names_lives = []; records = {}; blocks_read_again = 0; number_questions = 0
created_slot = {m: next(x['slot'] for x in sent if x['name'] == f'create_{m}') for m in LABELS}
for copy in sorted(lives):
    lines = record_of(copy); slots = [sl for _, sl, _ in lines]; without = false_records[copy][1] if copy in false_records else None
    began = lives[copy][0].get('began'); begun = first_slot if began is None else lives[copy][0]['record']
    if began is None: assert lines[0] == (BEGAN, first_slot, b''), f'the record of {copy}: it begins where the run began, with a tree that holds nothing'
    else:
        # A copy that began with the tree as the ledger held it: the first line of its record has that tree, as the
        # tree account keeps it: its leaves, its root, and for every level the subtree to the left. What it will
        # ever need of those is the level at which the next leaf stands to the right, and those are the ones
        # computed here; the others the pool leaves as they were.
        leaves_then, root_then, left_then = began; held = lines[0][2]; assert lines[0][:2] == (BEGAN, begun) and len(held) == 40 + 32 * HEIGHT and int.from_bytes(held[:8], 'little') == leaves_then and held[8:40] == root_then, f'the record of {copy}: it begins with the tree as the ledger held it'
        assert all(held[40 + 32 * level:72 + 32 * level] == left_then[level] for level in range(HEIGHT) if leaves_then >> level & 1) and sum(leaves_then >> level & 1 for level in range(HEIGHT)) >= 2, f'the record of {copy}: what the pool keeps to go on from'
    by_names = lives[copy][0]['names']; assert all(l['names'] == by_names for l in lives[copy]), f'the record of {copy}: a copy reads the ledger one way in all its lives'
    if not by_names: assert all(k in (BLOCK, NOTHING) for k, _, _ in lines[1:]) and slots == sorted(set(slots)), f'the record of {copy}: it goes on slot by slot'
    else:
        # (V68A) By names a record has two more kinds of line. HELD, with one byte 0: at that slot the tree the copy
        # had read was the tree the ledger's account held, and the record had grown since the last such place.
        # REREAD: the copy was named less than the ledger holds, and went back; the line stands directly behind
        # the place it went back to, has that place's slot, and holds the slot up to which every block is to be
        # read, and how often in a row the copy went back. Behind it stand the blocks of those slots that held
        # something, and then HELD with one byte 1, at that slot: every block up to there was read. The lines for
        # blocks go on slot by slot through all of it, each block once; no other line goes back in slots.
        assert all(k in (BLOCK, NOTHING, HELD, REREAD) for k, _, _ in lines[1:]) and slots == sorted(slots), f'the record of {copy}: it never goes back in slots'
        of_blocks = [sl for k, sl, _ in lines if k == BLOCK]; assert of_blocks == sorted(set(of_blocks)), f'the record of {copy}: the lines for blocks go on slot by slot'
        grown = False; gap = None; went = []
        for i, (k, sl, holds) in enumerate(lines[1:], 1):
            if k == BLOCK: grown = True; assert gap is None or gap[0] < sl <= gap[1], f'the record of {copy}, slot {sl}: a block behind a line that says to read every block lies in the slots that line names'
            elif k == HELD and holds == bytes(1): assert grown and gap is None, f'the record of {copy}, slot {sl}: a place at which the tree was the ledger\'s is written down when the record has grown, and not inside a gap'; grown = False
            elif k == HELD: assert holds == bytes([1]) and gap is not None and sl == gap[1], f'the record of {copy}, slot {sl}: every block of a gap was read, up to the slot the gap ends at'; gap = None; grown = False
            elif k == REREAD:
                assert lines[i - 1][0] in (BEGAN, HELD) and sl == lines[i - 1][1] and gap is None and len(holds) == 9 and int.from_bytes(holds[:8], 'little') > sl and holds[8] == 1, f'the record of {copy}, slot {sl}: where a copy went back to, and up to which slot every block is to be read'
                gap = (sl, int.from_bytes(holds[:8], 'little')); went.append(gap)
        assert gap is None and went == [l['went_back'] for l in lives[copy] if 'went_back' in l], f'the record of {copy}: every time the copy went back is in its record, with the slots its journal names, and every gap was read to its end: {went}'
    assert [sl for k, sl, _ in lines if k == BLOCK] == [sl for sl in sorted(in_block) if begun < sl <= slots[-1] and sl != without] and (without is None or without in in_block), f'the record of {copy}: one line for every block that held something, from where it began up to its last'
    for i, (k, sl, holds) in enumerate(lines[1:], 1):
        if k in (HELD, REREAD): continue
        if k == NOTHING: assert holds == b'' and sl >= slots[i - 1] + (MARK * 256 if by_names else MARK), f'the record of {copy}: a line for a while in which there was nothing, {MARK} slots at least, and by names 256 times as many'; continue
        x, invoked = in_block[sl]; groups = groups_in(holds, f'the record of {copy}, slot {sl}'); assert len(groups) == 1, f'the record of {copy}, slot {sl}: one instruction, as its transaction had'
        outer, inner = groups[0]; assert outer == (x['program'], 1, [bytes.fromhex(m[0]) for m in x['metas']], x['data']) and [(h, q, dd) for q, h, _, dd in inner] == invoked, f"the record of {copy}, slot {sl}: {x['name']} as the validator's block has it, with what it invoked"
    # (V68A, by names) The places of the record as this check expects them: where it began, and every slot at
    # which a line says the tree was the tree of the ledger, or that every block of a gap was read.
    places = [lines[0][1]]; held_want = []; has_grown = False
    for n, (life, node) in enumerate(zip(lives[copy], node_lives[copy])):
        what = f'service {copy}, life {n}'; before = node_lives[copy][n - 1] if n else None
        # (V68A) The relay writes down the slot of every answer for the tree account: the account held, in each,
        # exactly the leaves the ledger had at that slot.
        assert len(node['tree_slots']) == len(node['trees']) and all(held == sum(1 for sl in leaf_slot if sl <= at) for (held, _), at in zip(node['trees'], node['tree_slots'])), f"{what}: the tree account as it was shown, answer by answer, against the leaves the ledger had at the slot of each answer: {list(zip(node['trees'], node['tree_slots']))}"
        if copy in false_records: reached = slots[-1]; leaves_read = sum(1 for sl in leaf_slot if sl < without)
        else:
            # Where the life before it stopped reading: the last slot its node told it. Its record reached the last
            # line at or before that; one line earlier, if that line was cut off before this life began.
            # (V68A: a life that follows one which went back begins at the place that one went back to.)
            back_to = lives[copy][n - 1].get('went_back') if n else None
            reached = begun if before is None else back_to[0] if back_to else [sl for sl in slots if sl <= max(before['slots'] + [lives[copy][n - 1]['record']])][-1 - life['torn']]
            leaves_read = sum(1 for sl in leaf_slot if sl <= reached) if began is None else began[0] + sum(1 for sl in leaf_slot if begun < sl <= reached)
        assert (life['record'], life['leaves']) == (reached, leaves_read), f"{what}: its journal says its record reached slot {life['record']} with {life['leaves']} leaves; this check finds slot {reached} and {leaves_read} leaves"
        # The pool's record of a mint: a life asks its node for it once for every market it reads of, in the order
        # the creations stand on the ledger: first those in its record, then those in the blocks it asks its node
        # for. (A copy that began with the tree as the ledger held it knows no market that was created before; a
        # copy on a record with a block taken out does not read that block.)
        read_up_to = max(node['blocks'] + [reached] + [told for _, _, _, told in node['names']]); want_numbers = [m for m in sorted(created_slot, key=created_slot.get) if begun < created_slot[m] <= read_up_to and created_slot[m] != without]
        assert node['numbers'] == want_numbers, f"{what}: the pool's records it asked its node for: {node['numbers']}; this check expects {want_numbers}"; number_questions += len(want_numbers)
        if life['names']:
            # (V68A) What a life that reads by names asks its node of the ledger.
            # A block, whole, in one case only: it follows a life that went back, and then it asks for every block
            # from the place that life went back to up to the slot that life had looked at, each once, in order,
            # before it asks for a name. The names of a block alone, to order two transactions of one slot: never
            # in this run, which has no such slot (the tests of the client have, against a node of their own).
            gap = list(range(back_to[0] + 1, back_to[1] + 1)) if copy not in false_records and back_to else []
            assert node['blocks'] == gap and not node['order'], f"{what}: by names it asks for the blocks of the gap a life before it left, and for no other: {node['blocks']}"
            # It looks at the ledger by asking for the tree account and then for the slot, every time. At a look it
            # asks for names if there is a slot it has not read: of the pool, then of the program, as of that slot.
            looks = node['looks']; asks = node['names']; lapses = life['lapses']; seen_at = node['tree_slots']
            assert node['behind'] == sum(x[1] for x in lapses if x[0] == 'behind') and len(asks) % 2 == 0 and [a[0] for a in asks] == [False, True] * (len(asks) // 2), f'{what}: how often its node said it was behind, and that names are asked for of the pool and then of the program'
            assert all(seen_at[i] <= told for told, i in looks) and len(seen_at) == len(node['trees']), f'{what}: the tree account it is shown at a look is of a slot not later than the slot it is told next'
            # The names the test told the node of this life to leave out, and the slot the ledger was at when the
            # script says so; and, of a name the node names after all, the slot the ledger was at then. An answer
            # that would hold such a name is one name short from the first slot on, and whole again after the
            # second. (In the slot itself, before or after the line of the script: the relay wrote down which.)
            out_from = {signature_of[x[1]]: x[2] for x in lapses if x[0] == 'leaves_out'}; whole_from = {signature_of[x[1]]: x[2] for x in lapses if x[0] == 'names_after_all'}
            names_of = lambda x, app: (RING_ID if app else SPP).hex() in [m[0] for m in x['metas']] or x['program'] == (RING_ID if app else SPP)
            read_to = back_to[1] if gap else reached; first_by_names = None; got = {False: [], True: []}; stop_at = {False: None, True: None}; want_read = []; want_asks = []; came_late = None; not_named = []; stopped_at = 0; leaf_short = []
            # (Every block of the gap that held something is a line of the record; behind them stands the place at
            # which every block was read: nothing of the record has grown since that place.)
            if gap and looks: held_want.append((back_to[1], 1)); places.append(back_to[1]); has_grown = False
            for k, (told, i) in enumerate(looks):
                tree_at = seen_at[i]; new_slots = []
                if told > read_to:
                    if first_by_names is None: first_by_names = read_to + 1
                    # It asks again for the names of the last WINDOW slots it has read, and for nothing older:
                    # the newest name that has left that window is where its node may stop. What it is given of
                    # a slot it has not read is new. What it is given of a slot it has read, it must have been
                    # given before: a transaction that landed and that it was not given then came late.
                    oldest_asked = max(first_by_names, read_to + 1 - WINDOW); pair = {}
                    for app in (False, True):
                        stopped_at += stop_at[app] is not None
                        named_now = [x for x in sent if x['slot'] <= told and names_of(x, app) and (stop_at[app] is None or x['slot'] > stop_at[app])]
                        may_be_out = [x for x in named_now if x['signature'] in out_from and out_from[x['signature']] <= told and whole_from.get(x['signature'], told) >= told]
                        must_be_out = [x for x in may_be_out if out_from[x['signature']] < told and whole_from.get(x['signature'], told + 1) > told]
                        short_one = len(want_asks) < len(asks) and asks[len(want_asks)][2]; held_back = may_be_out if short_one else []
                        assert len(may_be_out) <= 1 and (not short_one or may_be_out) and (short_one or not must_be_out), f"{what}: an answer of its node is a name short exactly while the test tells the node to leave out a name the answer would hold; slot {told}, {'the program' if app else 'the pool'}"
                        want_asks.append((app, len(named_now) - len(held_back), bool(held_back), told))
                        for x in named_now:
                            if x in held_back or x['slot'] < oldest_asked: continue
                            if x['slot'] > read_to:
                                got[app].append((x['slot'], x['signature']))
                                if x['ok']: pair[x['slot']] = x
                            elif x['ok'] and (x['slot'], x['signature']) not in got[app]: came_late = x['slot'] if came_late is None else min(came_late, x['slot'])
                        gone_by = [g for g in got[app] if g[0] + WINDOW <= told]
                        if gone_by: stop_at[app] = gone_by[-1][0]; got[app] = got[app][len(gone_by):]
                    # Every transaction it was given anew and that landed is asked for by its name, in the order of
                    # the ledger. One that landed in these slots and was not given is one this life has not read.
                    want_read += [pair[sl]['signature'] for sl in sorted(pair)]; new_slots = sorted(pair)
                    not_named += [x for x in sent if x['ok'] and read_to < x['slot'] <= told and x['slot'] not in pair and (names_of(x, False) or names_of(x, True))]; read_to = told
                # A name that came late: the copy goes back, and writes nothing of this look into its record.
                if came_late is not None: assert k == len(looks) - 1, f'{what}: a copy that is given a name late does not look at the ledger again in that life'; break
                # The tree it has read is held against the ledger's as the account showed it, at the slot of that
                # answer: it has every leaf up to there unless a transaction that made one was not named to it.
                # If it is the ledger's, and the record has grown since the last such place, the place is written
                # down, with that slot, behind the blocks up to that slot and before the blocks after it.
                leaf_short = [x for x in not_named if x['slot'] <= tree_at and x['slot'] in set(leaf_slot)]
                if leaf_short: assert k == len(looks) - 1, f'{what}: a copy whose tree is not the tree of the ledger does not look at the ledger again in that life'; break
                if has_grown or [sl for sl in new_slots if sl <= tree_at]: held_want.append((tree_at, 0)); places.append(tree_at)
                has_grown = bool([sl for sl in new_slots if sl > tree_at])
            assert asks == want_asks, f"{what}: the names its node gave it, look by look: {asks}; this check expects {want_asks}"
            assert node['read'] == want_read and len(set(want_read)) == len(want_read), f"{what}: the transactions it asked its node for by name: every one that landed and named the pool or the program, once, in the order of the ledger; {len(node['read'])} / {len(want_read)}"
            # Whether it went back, why, and to where. A tree that is not the ledger's: to the last place at which
            # it was. A name that came late: to the last such place before the slot of that transaction. The
            # record ends there, and nothing has grown since.
            assert (came_late, bool(leaf_short) or came_late is not None) == (life.get('late'), 'went_back' in life), f'{what}: it went back exactly if its node named less than the ledger holds, or named a transaction late: late {came_late}, a leaf short {len(leaf_short)}'
            if 'went_back' in life:
                back_slot = places[-1] if came_late is None else max([sl for sl in places if sl < came_late] or places[:1])
                assert life['went_back'][0] == back_slot and life['went_back'][1] == looks[-1][0], f"{what}: where it went back to, and up to which slot every block is to be read: {life['went_back']}; this check expects the place at slot {back_slot}"
                while places[-1] > back_slot: places.pop()
                while held_want and held_want[-1][0] > back_slot: held_want.pop()
                has_grown = False
            names_lives.append(dict(copy=copy, life=n, looks=len(looks), pairs=len(asks) // 2, read=len(want_read), behind=node['behind'], left_out=sum(a[2] for a in asks), late=came_late, stopped_at=stopped_at, gap=len(gap), went_back='went_back' in life))
        else: assert not (node['names'] or node['read'] or node['behind'] or node['order']), f'{what}: a life that reads by blocks asks for no name'
        if node['blocks'] and not life['names']:
            assert sorted(set(node['blocks'])) == list(range(reached + 1, max(node['blocks']) + 1)) and max(node['blocks']) <= max(node['slots']), f'{what}: it asks its node for every block behind its record up to the slot it was told, and for none before'
        if life['torn']: blocks_read_again += sum(1 for sl in in_block if reached < sl <= max(before['slots']))
        # The tree account: once for the tree it has read, when it first looks; then once for every proof it makes.
        # What it was shown then is what the script accounts for: as many leaves as it had read, or one more.
        if began is not None and n == 0:
            # (A copy that begins with the tree as the ledger holds it asks for the tree account once more, first of all.)
            assert node['trees'] and node['trees'][0][0] == began[0], f'{what}: the tree it began with'; node = dict(node, trees=node['trees'][1:], tree_slots=node['tree_slots'][1:], looks=[(told, i - 1) for told, i in node['looks']])   # (V68A: and the looks count the answers that are left)
        if life['names']:
            # (V68A) By names the tree account is asked for at every look, and it held the leaves the ledger had at
            # the slot the life was then told; and once more for every proof, as by blocks.
            at_look = {i for _, i in node['looks']}
            assert all(node['trees'][i][0] == sum(1 for sl in leaf_slot if sl <= told) for told, i in node['looks']) and [seen for j, (seen, _) in enumerate(node['trees']) if j not in at_look] == life['trees'] and (node['looks'] or not node['slots']), f"{what}: the tree account as it was shown to it, at every look and for every proof: {node['trees']} / {life['trees']}"
        elif node['slots']:
            assert node['trees'] and node['trees'][0][0] == sum(1 for sl in leaf_slot if sl <= node['slots'][0]) and [seen for seen, _ in node['trees'][1:]] == life['trees'], f"{what}: the tree account as it was shown to it: {node['trees']} / {life['trees']}"
        else: assert not node['trees'] and not life['trees'], f'{what}: a life that never looked at the ledger'
    # (V68A, by names) Every place the record holds is one this check expects, at its slot, and no other is.
    if by_names: assert [(sl, holds[0]) for k, sl, holds in lines if k == HELD] == held_want, f"the record of {copy}: the places at which its tree was the tree of the ledger, or every block of a gap was read: {[(sl, holds[0]) for k, sl, holds in lines if k == HELD]}; this check expects {held_want}"
    # The end of a record: the last block that held something at or before the last slot the copy's node told it.
    # (What its lives before the last left out, the life after each would have asked for again: see above.)
    if copy not in false_records:
        told_last = max(node_lives[copy][-1]['slots'] + [lives[copy][-1]['record']])
        assert [sl for k, sl, _ in lines if k == BLOCK][-1:] == [sl for sl in sorted(in_block) if begun < sl <= told_last][-1:], f'the record of {copy}: it ends with the last block that held something before the copy was stopped'
    records[copy] = dict(lines=len(lines), blocks=sum(1 for k, _, _ in lines if k == BLOCK), whiles_with_nothing=sum(1 for k, _, _ in lines if k == NOTHING), last_slot=slots[-1], held=sum(1 for k, _, _ in lines if k == HELD), went_back=sum(1 for k, _, _ in lines if k == REREAD))
# Where the newest root of the tree account stood each time it was shown: the pool makes one root for every slot in
# which the tree changed, so its place follows from how many leaves the account held.
assert all(index == len({leaf_slot[i] for i in range(seen)}) for v in node_lives.values() for of_life in v for seen, index in of_life['trees']), 'the tree account as it was shown to the service: the place of its newest root'
# (V68A) The lives that read by names in this run: five, of two copies. Of the second copy, the first was told
# three times that its node was behind, was then named one leaf less than the ledger holds, and went back. The
# second read the gap, read on by names, was named a transaction late, and went back to before it. The third read
# that gap, read on to the end of the run, and at its last look gave its node a name of each address to stop at.
# And the copy that began with the tree as the ledger held it: its first life read the one deposit that came after
# it began, by its name; its second found its record and had nothing to read.
assert [(x['copy'], x['life'], x['went_back'], x['late'] is not None, x['behind'], x['gap'] >= 1) for x in names_lives] == [('b', 0, True, False, 3, False), ('b', 1, True, True, 0, True), ('b', 2, False, False, 0, True), ('c', 0, False, False, 0, False), ('c', 1, False, False, 0, False)], f'the lives that read by names: {names_lives}'
# The copy that began with the tree as the ledger held it, and no other, was given the address of its node in a file,
# in both of its lives: each line with which a life begins at a door says how it was started.
assert [(copy, n) for copy in sorted(door_how) for n, how in enumerate(door_how[copy]) if 'node=' in how] == [('c', 0), ('c', 1)] and all(how.endswith(' from=now reads=names node=file') for how in door_how['c']), f'which lives were given the address of their node in a file: {door_how}'
assert names_lives[0]['pairs'] >= 4 and names_lives[0]['read'] >= 24 and names_lives[2]['stopped_at'] >= 2 and [x['stopped_at'] for x in names_lives[3:]] == [0, 0] and [x['read'] for x in names_lives[3:]] == [1, 0] and sorted(k for k, v in lives.items() if v[0]['names']) == ['b', 'c'], f'the lives that read by names: {names_lives}'
assert records['a']['whiles_with_nothing'] >= 1 and blocks_read_again >= 1 and sum(l['torn'] for v in lives.values() for l in v) == 1 and not torn, 'one record was cut off once, and the blocks behind the cut were read again'
# The record that was not this ledger's is the record of another copy without one of its blocks; the copy that was
# started on it read a tree with fewer leaves than the ledger's, and stopped.
assert list(false_records) == ['x'] and records['x']['blocks'] == sum(1 for sl in in_block if sl <= records['x']['last_slot']) - 1 and lives['x'][0]['leaves'] < sum(1 for sl in leaf_slot if sl <= records['x']['last_slot']), 'the record that was not this ledger\'s'
assert record_of('x') == [l for l in record_of(false_records['x'][0]) if l[:2] != (BLOCK, false_records['x'][1])] and len(record_of('x')) == len(record_of(false_records['x'][0])) - 1, 'the record that was not this ledger\'s is the record of the copy it was made of, without the line of one block'
assert (e / 'service-x.stderr.txt').is_file() and 'is not this ledger\'s; it stops' in (e / 'service-x.stderr.txt').read_text(), 'what a copy says when the tree it read is not the ledger\'s'

# ----- what the indexer of the run was asked -----
# The test's indexer wrote down every question: what it did with it, and the nullifiers that were asked about. Each
# is a proof a copy that was given the indexer made, in order: the nullifiers of the notes that delivery spends.
assert (e / 'indexer.txt').is_file(), 'the indexer of the run left no record of what it was asked'
said_by_the_indexer = [l.split('\t') for l in (e / 'indexer.txt').read_text().splitlines()]
assert [(l[0], l[1].split(' ')) for l in said_by_the_indexer] == indexer_asked and all(len(l) == 2 for l in said_by_the_indexer), f'what the indexer was asked: {len(said_by_the_indexer)} questions; the script accounts for {len(indexer_asked)}'
indexer_did = {how: sum(1 for l in said_by_the_indexer if l[0] == how) for how in ('honest', 'lies', 'silent')}; assert all(indexer_did.values()), f'the indexer answered, lied and said nothing, each once at least: {indexer_did}'
# What the public was shown: every answer is the view computed here. Some were behind the ledger: a door had
# passed for that market since the view was fixed.
assert len(views_asked) >= 6 and sum(1 for v in views_asked if v[4]) >= 1, f'what the public was shown: {views_asked}'

# ----- the run, as its log says -----
log = (e / 'service-run.txt').read_text().splitlines(); turns = sum(1 for r in script if r[2] == 'tick'); starts = sum(1 for r in script if r[2] == 'spawn')
count = lambda kind: sum(1 for x in summary if x['kind'] == kind)
own_deliveries = [r[3] for r in script if r[2] == 'clock' and 'delivered=' in r[5]]; assert len(own_deliveries) + len(own_turns) + len(stopped_on_the_way) == sum(1 for r in script if r[2] == 'clock') == len(own_names), 'the turns nobody asked for'
# The orders of the run: how each was made, and what became of it. (Two more deposits looked like orders and paid an
# address nothing can be encrypted to: the service set the one aside and kept the other back, and both are left.)
orders_by = {'from_shielded_notes': hidden_orders, 'by_public_deposit': sum(1 for n, o in orders.items() if o['way'] != 'hidden' and fate_of[n] != 'left'),
             'filled': sum(1 for v in fate_of.values() if v.startswith('filled ')), 'paid_back': sum(1 for v in fate_of.values() if v.startswith('paid back '))}
assert orders_by == {'from_shielded_notes': 8, 'by_public_deposit': 10, 'filled': 13, 'paid_back': 5} and sum(1 for v in fate_of.values() if v == 'left') == 2, f'the orders of the run: {orders_by}'
# ----- what every wallet finds with the pool's SDK -----
# At the end of the run every wallet read the transactions of the ring with the pool's SDK and with the pool's
# registry as the ledger held it, its own viewing key tried on every output: an output of this ring does not name
# its recipient, and left as it stands the SDK passes over it. What the SDK found is written down, a line a note:
# whose it is, its leaf, its asset and the number the note names the asset by, its amount, its commitment, and
# whether the SDK holds it unspent. Here that is held against the notes this check computed itself: every note a
# transaction of the ring paid to one of the people -- by a door, by a refund door, or as what was left of a note
# an order was made of -- stands in it once, under the pool's number for its asset, and nothing else does; and a
# note is unspent exactly if no transaction of the run spent its nullifier. The file does this with the SDK's
# own two calls, on transactions it changed in nothing but the one key.
# (V68A) An output that is not a wallet's opens under that wallet's key into bytes that mean nothing, and the SDK
# holds them against nothing before it reads them as a note: once in many thousand tries they have the shape of
# one, of a number no registry holds, and the SDK counts that number and leaves the output out. The gates up to
# V62A held that no such number is counted at all, and a run in some hundreds would have failed for it. What is
# held since V68A: that no output which is a wallet's own names such a number -- the file reads those once
# more, her key written into them alone --, and that what the SDK kept is the notes computed here, as before.
# If the full reading counted such numbers, the run says how many in one line.
noise_lines = [l for l in log if l.startswith('GHOST V68A (of the outputs that were no note of the wallet that tried them, ')]
assert len(noise_lines) <= 1 and all(re.fullmatch(r'GHOST V68A \(of the outputs that were no note of the wallet that tried them, [1-9]\d* opened into bytes with the shape of a note of a number no registry holds; the SDK left each out\)', l) for l in noise_lines), 'the line that says how many outputs of others opened into the shape of a note'
scan = table('wallet-scan.tsv', 7); spent_in_the_run = {r[3] for r in rec}; paid_by_the_ring = [r for r in note_rows if r[9] in ('paid', 'change', 'refund', 'rest')]
assert all(r[2] in PEOPLE for r in paid_by_the_ring) and all(r[9] not in ('paid', 'change', 'refund', 'rest') for r in note_rows if r not in paid_by_the_ring), 'the notes a transaction of the ring paid to one of the people'
want_scan = [row for _, row in sorted(((PEOPLE.index(r[2]), int(r[0])), [r[2], r[0], r[3], str(SOL_NUMBER if r[3] == 'sol' else NUMBER[r[3]]), r[4], r[7], str(int(r[8] not in spent_in_the_run))]) for r in paid_by_the_ring)]
assert scan == want_scan and len(scan) == 27 and sum(1 for r in scan if r[2] != 'sol') == 10 and {r[3] for r in scan} == {'1', '3', '4'}, f'wallet-scan.tsv: what every wallet found with the pool\'s SDK is the notes computed here, each under the pool\'s number: {len(scan)} lines, {len(want_scan)} expected'
ring_transactions = hidden_orders + count('market door') + count('refund door') + count('market door, staged') + count('refund door, staged')
read_line = f"GHOST V68A EVERY WALLET READ THE RING WITH THE SDK OF THE POOL AND THE REGISTRY OF THE LEDGER, ITS OWN VIEWING KEY TRIED ON EVERY OUTPUT transactions={ring_transactions} wallets={len(ROLES)} notes={len(scan)} unspent={sum(1 for r in scan if r[6] == '1')} numbers={NUMBER['t300']},{NUMBER['t200']},{NUMBER['t400']}"
assert read_line in log and ring_transactions == 32, f'the reading of the ring: {read_line}'
assert harness_source.count('decrypt(&w.w[i].keys,&tried,&registry)') == 1 and harness_source.count('verify_owned(&w.w[i].keys,&seen)') == 1 and harness_source.count('AssetRegistry::new(') == 1 and harness_source.count('s.payload[BODY_KEY].copy_from_slice(own.as_bytes())') == 2 and harness_source.count('decrypt(&w.w[i].keys,&her_own,&registry)') == 1 and harness_source.count('if own_leaves.contains(&s.output_context.leaf_index)&&s.payload.len()>=BODY_KEY.end&&s.payload[0]==1{') == 1 and harness_source.count('assert!(hers_read.unknown_asset_ids.is_empty()&&hers_read.unknown_mints.is_empty(),') == 1 and harness_source.count('assert!(seen.unknown_mints.is_empty(),') == 1 and harness_source.count('unknown_asset_ids.is_empty()') == 1 and harness_source.count('assert!(decrypt(&w.w[i].keys,&ring_read,&registry).is_ok_and(|x|x.utxos.is_empty()),"{who}: the pool\'s SDK passes over the outputs of this ring as they stand");') == 1, 'how the wallets read the ring: the SDK\'s two calls, the ledger\'s registry, and the one key'
# The registry of the pool is asked for by nobody but the service and, at the end, this reading: no transaction of
# the run names a registry account or the counter, so both are at the end what they were at the start.
assert not any(r[2] in {registry[m].hex() for m in LABELS} | {token_counter.hex()} for r in acc), 'no transaction of the run names the pool\'s registry or its counter'
assert number_questions == sum(len(n['numbers']) for copy in node_lives for n in node_lives[copy]) and number_questions >= 3 * 6, 'the questions for the pool\'s records of the mints, over all lives'
ran = (f"GHOST V68A THE SUITE RAN markets=3 run_by_the_service=2 run_by_their_creator=1 service_starts={starts} turns={turns} turns_nobody_asked_for={len(own_names)} deliveries_nobody_asked_for={len(own_deliveries)} orders=18 filled=13 paid_back=5 doors_with_their_payload={count('market door')} "
       f"refund_doors_with_their_payload={count('refund door')} doors_with_a_stage={count('market door, staged')} refund_doors_with_a_stage={count('refund door, staged')} deposits=19 deposits_at_the_pool_itself={count('deposit at the pool itself')} pool_proofs_of_the_clients=15 "
       f"failed_on_the_ledger={len(refusal_rows)} refused_before_it_was_sent={len(unsent_rows)} leaves={N} history={history} instructions={len(ix_rows)} transactions={len(sent)} final={len(sent)} largest_transaction={max(x['bytes'] for x in sent)} first_slot={first_slot} last_slot={last_slot}")
assert ran in log and (starts, turns, N, history, len(ix_rows), len(refusal_rows), len(unsent_rows), len(script), len(sent), count('market door'), count('refund door'), count('market door, staged'), count('refund door, staged')) == (12, 26, 100, 56, 65, 22, 1, 217, 87, 18, 4, 1, 1) and (len(own_turns), len(own_deliveries), len(stopped_on_the_way)) == (2, 3, 1), f'the run: {ran}'
# What the run says of the door for a wallet's own notes, said again here from what this check computed.
said_of_the_door = (f"GHOST V68A THE DOOR FOR A WALLET'S OWN NOTES LET NO TOKEN OUT changed_copies={len(copies_held)} refused_for_a_token_in_the_open={copies_by[TOKEN_IN_THE_OPEN]} refused_for_an_output_marked_for_the_default_ring={copies_by[MARKED]} "
                    f"let_through_and_refused_by_the_pool={copies_by[None]} orders_made_of_notes_that_went_through_as_they_were={len(through_door_three)}")
assert said_of_the_door in log, f'the run on the door: {said_of_the_door}'
# (V68A) What the run says of the copy that read by names, said again here from what this check found. How often
# its node said it was behind, and how many names it left out, are counted in what the relay wrote down. The
# status the copy ended with, each time it went back, is the script's. And wherever the first copy and the second
# were asked how they stand, one right after the other, they held one ledger: as many leaves, as many markets,
# as many open orders. (The third copy that read by names began with the tree as the ledger held it: it knows no
# market, and is not held against the first.)
by_names = {x['copy'] for x in names_lives}; ended_with = [dict(f.split('=') for f in r[4].split(' '))['exit'] for r in script if r[2] == 'gone']
both_asked = [(x, y) for x, y in zip(script, script[1:]) if x[2] == y[2] == 'status' and {x[3], y[3]} == {'a', 'b'} and x[5].startswith('STATUS ') and y[5].startswith('STATUS ')]
held_of = lambda r: sorted(f for f in r[5].split(' ')[1:] if f.split('=')[0] in ('leaves', 'markets', 'open'))
assert by_names == {'b', 'c'} and ended_with == ['4', '4'] and len(both_asked) == 6 and all(len(held_of(x)) == 3 and held_of(x) == held_of(y) for x, y in both_asked), 'the copy that read by names and the copy that read every block held one ledger each time both were asked'
said_of_the_names = (f"GHOST V68A A COPY OF THE SERVICE READ THE LEDGER BY NAMES its_node_was_behind={sum(x['behind'] for x in names_lives)} answers_a_name_short={sum(x['left_out'] for x in names_lives)} names_given_late={sum(1 for x in names_lives if x['late'] is not None)} "
                     f"went_back_and_ended_with_4={len(ended_with)} one_ledger_with_the_copy_by_blocks={len(both_asked)}")
assert said_of_the_names in log, f'the run on the copy that read by names: {said_of_the_names}'
# (V68A) Before the run the client for a node was tested by itself, against a node its test file scripts: every
# test that file holds is in what the tests said, as passed, and no other; two of them pass by ending the client.
node_test_source = (c / 'host/tests/node_names.rs').read_text(); node_tests_said = (e / 'node-names.txt').read_text().splitlines()
node_tests = re.findall(r'^#\[test\]((?:\n#\[should_panic[^\n]*\])?)\nfn ([a-z0-9_]+)\(\)\{', node_test_source, re.M)
assert len(node_tests) == node_test_source.count('#[test]') == 10 and sum(1 for stop, _ in node_tests if stop) == 2 and node_test_source.count('include!("../src/node.rs");') == 1, 'the tests of the client for a node: ten, two of which end the client, on the client the service is built with'
assert sorted(l for l in node_tests_said if l.startswith('test ') and not l.startswith('test result')) == sorted(f"test {name}{' - should panic' if stop else ''} ... ok" for stop, name in node_tests), 'the tests of the client for a node: each one passed'
assert sum(1 for l in node_tests_said if re.fullmatch(r'test result: ok\. 10 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in [0-9.]+s', l)) == 1 and sum(1 for l in node_tests_said if l.startswith('test result')) == 1, 'the tests of the client for a node: what they said at the end'
# What the run says of the refunds, said again here from what this check computed.
back_line = (f"GHOST V68A THE SERVICE PAID BACK BY ITSELF THE ORDERS WHOSE LAST SLOT HAD PASSED, AND KEPT BACK THE ONE NOBODY CAN BE PAID FOR paid_back_by_the_service={len(refunds_by_service)} of_them_made_of_shielded_notes={sum(1 for r in refunds_by_service if r['way'] == 'hidden')} "
             f"kept_back={len({n for v in kept_backs.values() for n in v})} lives_that_found_that_out={sum(len(v) for v in kept_backs.values())} paid_back_by_their_makers={orders_by['paid_back'] - len(refunds_by_service)} refunds_of_makers_that_came_second={len(came_second)}")
assert back_line in log and orders_by['paid_back'] - len(refunds_by_service) == 3, f'the refunds of the run: {back_line}'
assert 'test result: ok. 1 passed; 0 failed' in ' '.join(log), 'the harness passed'
for p in ('a', 'b'):
    err = (e / f'service-{p}.stderr.txt').read_text()
    # Each time a copy of the service met an order for the dead end -- when it built the fill of the one, or the
    # refund of the other -- the failure it caught is in its error stream.
    caught = set_asides[p] + len(kept_backs.get(p, [])); assert err.count('NonContributoryKey') == caught and set_asides[p] >= 1, f'service {p}: the failures it caught, and set an order aside or kept one back for: {err.count("NonContributoryKey")} / {caught}'

# ----- summary -----
by_kind = {}
for srow in summary: by_kind.setdefault(srow['kind'], []).append(srow)
# The largest transaction of each kind, in bytes. They are the same on every machine: nothing in a transaction of
# this run has a length that depends on what it hides.
SIZES = {'registration': 324, 'activation': 260, 'create market': 515, 'deposit': 871, 'market door': 2299, 'public order': 673, 'hidden order': 1192, 'refund door': 1238, 'stage begin': 1200, 'stage write': 356, 'market door, staged': 923, 'refund door, staged': 528,
         'deposit at the pool itself': 369, 'record forged': 366}
sizes = {k: max(x['transaction_bytes'] for x in v) for k, v in by_kind.items()}; units = {k: [min(x['compute_units'] for x in v), max(x['compute_units'] for x in v)] for k, v in by_kind.items()}; asked = {k: v[0]['units_asked'] for k, v in by_kind.items()}
# What the new format is for: no door that landed with its payload would fit a transaction of the old format,
# with its 1232 bytes; everything else that landed would, the two doors that went the old way among it. The
# largest transaction of the run is the stranger's, with a payload one byte too long; the largest that landed is a
# fill.
with_payload = [x for x in sent if x['program'] == RING_ID and x['data'][0] in (MARKET_DOOR + WITH_PAYLOAD, REFUND_DOOR + WITH_PAYLOAD)]
assert len(with_payload) == 18 + 4 + 14 and all(x['old_bytes'] > 1232 for x in with_payload if x['ok']) and all(x['old_bytes'] <= 1232 for x in sent if x['ok'] and x not in with_payload), 'what fits the old format, and what does not'
largest = max(sent, key=lambda x: x['bytes']); assert (largest['name'], largest['bytes'], len(largest['data'])) == ('t300_open_padded.door', 2907, 1 + 433 + LARGEST + 1) and all(x['bytes'] <= 4096 for x in sent), 'the largest transaction of the run'
assert sizes == SIZES, f'sizes: {sizes}'
assert all(len({x['units_asked'] for x in v}) == 1 for v in by_kind.values()) and all(units[k][1] < asked[k] for k in by_kind), 'every transaction asked for more units than it took'
assert {x['transactions'] for x in by_kind['market door']} == {1} and {x['transactions'] for x in by_kind['refund door']} == {1} and [x['transactions'] for x in by_kind['market door, staged']] == [3] and [x['transactions'] for x in by_kind['refund door, staged']] == [2], 'transactions a transition and a refund take: one, or in the old way three and two'
elf = (c / 'sbf/ghost_atomic_cpi_gate.so').read_bytes()
seconds = lambda ms: round(ms / 1000, 1)
old = lambda kind: max(x['old_bytes'] for x in sent if x['ok'] and x['name'] in {y['name'] for y in by_kind[kind]})
ended = lambda how: sum(1 for v in outcome.values() if v.endswith(how))      # the turns whose delivery ended this way
status = {
    'suite_revision': 'V68A', 'release': 'BLOCKED', 'tokens_stay_in': 'PASSED_LOCAL_VALIDATOR_SEEDED_KEYS', 'the_refunds_of_the_service': 'PASSED_LOCAL_VALIDATOR_SEEDED_KEYS', 'the_numbers_of_the_pool': 'PASSED_LOCAL_VALIDATOR_SEEDED_KEYS', 'the_suite': 'PASSED_LOCAL_VALIDATOR_SEEDED_KEYS', 'the_service_by_itself': 'PASSED_LOCAL_VALIDATOR_SEEDED_KEYS', 'the_ledger_as_a_node_tells_it': 'PASSED_LOCAL_VALIDATOR_SEEDED_KEYS', 'the_ledger_by_names': 'PASSED_LOCAL_VALIDATOR_SEEDED_KEYS', 'signed_ledger_run': 'PASSED_LOCAL_VALIDATOR_SEEDED_KEYS', 'independent_audit': 'NOT_PERFORMED', 'production_ceremony': 'NOT_PERFORMED',
    'validator_version': version_line[0], 'genesis_hash': version_line[1], 'ticks_per_slot': ticks_per_slot, 'slot_seconds': slot_seconds, 'slot_milliseconds_as_measured': slot_ms_measured, 'first_slot': first_slot, 'last_slot': last_slot,
    'program_sha256': hashlib.sha256(elf).hexdigest(), 'program_bytes': len(elf), 'program': 'revision 7: the file and the source the V62A gate built; this gate builds none', 'program_source_changes': 0,
    'service': 'the service of V62A with the changes the checker lists: it can read the ledger by what its node names of the pool and of the program', 'service_source_changes': len(SERVICE_EDITS),
    'client_source_changes': len(NODE_EDITS), 'front_door_source_changes': 0, 'common_code_changes': 0, 'lives_that_read_the_ledger_by_names': names_lives, 'tests_of_the_client_for_a_node_that_passed': len(node_tests),
    'changed_copies_at_the_door_for_a_wallets_own_notes': {'sent': len(copies_held), 'refused_by_the_program_for_a_token_in_the_open': copies_by[TOKEN_IN_THE_OPEN], 'refused_by_the_program_for_a_marked_output': copies_by[MARKED], 'let_through_and_refused_by_the_pool': copies_by[None]}, 'orders_made_of_notes_that_went_through_that_door_as_they_were': len(through_door_three),
    'the_registry_of_the_pool_at_the_start': {m: NUMBER[m] for m in LABELS}, 'the_next_number_of_the_pool': NEXT_NUMBER, 'questions_for_the_record_of_a_mint': number_questions,
    'what_every_wallet_found_with_the_sdk_of_the_pool': {'transactions_of_the_ring': ring_transactions, 'notes': len(scan), 'unspent': sum(1 for r in scan if r[6] == '1'), 'by_asset': {a: sum(1 for r in scan if r[2] == a) for a in sorted({r[2] for r in scan})}},
    'records_of_the_ledger': records, 'blocks_read_again_after_a_record_was_cut_off': blocks_read_again, 'lives_that_found_a_record_when_they_started': sum(1 for k, v in lives.items() for l in v if l['n'] > 0 or k in false_records),
    'copies_that_began_with_the_tree_as_the_ledger_held_it': sum(1 for v in lives.values() if 'began' in v[0]), 'what_the_indexer_did_when_it_was_asked': indexer_did, 'deliveries_proven_against_a_tree_the_ledger_had_moved_past': len(past),
    'what_the_public_was_shown': {'answers': len(views_asked), 'of_them_behind_the_ledger': sum(1 for v in views_asked if v[4]), 'markets': len({v[1] for v in views_asked})}, 'transaction_format': 'version 1: at most 4096 bytes and 64 addresses',
    'what_the_service_asked_its_node': dict(sorted(questions.items())), 'transactions_the_service_handed_to_its_node': len(handed_in),
    'questions_at_the_doors': door_questions, 'what_was_no_question_and_was_answered_by_the_door_alone': not_questions, 'questions_answered_while_a_delivery_was_on_its_way': asked_meanwhile, 'journal_lines_accounted_for': journal_lines,
    'turns_nobody_asked_for': {'that_delivered': len(own_deliveries), 'that_delivered_nothing': len(own_turns), 'that_were_not_written_down': quiet_turns}, 'questions_for_the_newest_slot_in_two_quiet_seconds': quiet_looks, 'deliveries_that_landed_behind_a_leaf_of_somebody_else': len(behind),
    'records_of_the_pool_read_here': records_read, 'bytes_that_looked_like_a_record_and_were_none': len(forged), 'leaves_no_instruction_of_ghost_made': len(outside),
    'transactions': len(sent), 'transactions_that_succeeded': len(ix_rows), 'transactions_that_failed_on_the_ledger': dict(FAILED), 'transactions_refused_before_they_were_sent': dict(UNSENT), 'signatures_verified_here': len(sent) + len(never_sent),
    'messages_rebuilt_here': len(sent) + len(never_sent), 'all_final': True,
    'fees_paid_lamports': dict(fees), 'fees_paid_in_all': sum(fees.values()), 'unit_price_micro_lamports': UNIT_PRICE, 'what_a_delivery_costs_the_service_lamports': delivery_cost, 'what_a_refund_costs_the_service_lamports': refund_cost, 'what_a_refund_earns_the_service_lamports': 0, 'least_fee_lamports': LEAST_FEE,
    'markets': 3, 'markets_run_by_the_service': 2, 'markets_run_by_their_creator': 1, 'service_starts': starts, 'turns': turns, 'turns_by_outcome': {k: sum(1 for v in outcome.values() if (' '.join(v.split(' ')[:2]) if v.startswith('pays back ') else v.split(' ')[0]) == k and ',' not in v) for k in ('fills', 'pays', 'pays back', 'idle')},
    'deliveries_of_the_service': {'landed_and_heard_so': sum(1 for v in outcome.values() if v != 'idle' and ',' not in v), 'lost_once_and_landed_when_the_service_handed_it_in_again': ended(', lost once'),
                                  'landed_late_while_the_service_waited_for_it': ended(', late'), 'landed_and_the_service_was_stopped_before_it_heard': ended(', stopped after'), 'never_sent_because_the_service_was_stopped': ended(', stopped before'),
                                  'lost_a_race_to_another_copy_and_was_refused_by_its_node_before_it_was_sent': ended(', raced'), 'lost_and_failed_when_it_turned_up_after_its_window': ended(', lost'),
                                  'delivered_by_a_stranger_who_saw_it_and_failed_when_it_turned_up': ended(', lost and taken'),
                                  'landed_behind_a_leaf_of_somebody_else': ended(', behind a deposit'), 'proven_after_a_leaf_of_somebody_else_had_landed': ended(', past a deposit'),
                                  'stopped_on_its_way_and_landed_when_it_turned_up': ended(', stopped on its way')},
    'deliveries_made_without_anybody_asking': len(own_deliveries) + len(stopped_on_the_way),
    'stages_of_the_service': 0, 'stages_of_others': 2, 'orders': orders_by,
    'orders_the_service_left_alone': {'pays_an_address_it_was_never_given': 1, 'limit_never_met': 1, 'market_it_does_not_run': 1, 'fill_cannot_be_built': 1, 'refund_cannot_be_built': 1},
    'orders_the_service_paid_back': [dict(order=r['order'], made=('of shielded notes' if r['way'] == 'hidden' else 'by a public deposit'), last_slot=orders[r['order']]['last_slot'], told=r['told'], landed=r['landed']) for r in refunds_by_service],
    'orders_the_service_kept_back': sorted({n for v in kept_backs.values() for n in v}), 'lives_that_found_out_an_order_cannot_be_paid_back': sum(len(v) for v in kept_backs.values()), 'refunds_of_makers_that_came_after_the_service': list(came_second),
    'slots_from_the_slot_the_service_was_told_to_its_refund_door': [min(r['landed'] - r['told'] for r in refunds_by_service), max(r['landed'] - r['told'] for r in refunds_by_service)], 'slots_the_service_waits_for_a_refund': 32,
    'answers_predicted_here': answers, 'instructions': len(ix_rows), 'leaves': N, 'nullifier_records': len(rec), 'roots': history, 'notes_unspent': len(unspent),
    'statements_rebuilt_here_from_the_ledger': statements, 'checkpoints_decrypted_here': checkpoints, 'payments_opened_here': opened_results,
    'largest_transaction_bytes': sizes, 'largest_transaction_of_the_run_bytes': largest['bytes'], 'compute_units_asked': asked, 'compute_units_taken_with_the_pool_as_run': units,
    'slots_from_the_slot_the_service_was_told_to_its_door': used(by_service), 'slots_from_the_slot_an_opening_was_asked_for_to_its_door': used(by_creator), 'slots_a_delivery_has': 32,
    'seconds_a_delivery_took': [seconds(min(whole)), seconds(max(whole))], 'seconds_of_that_before_the_transaction_was_confirmed_or_waited_for': [seconds(min(prepare)), seconds(max(prepare))],
    'milliseconds_until_a_transaction_was_confirmed': [min(confirmed_ms.values()), max(confirmed_ms.values())],
    'named_by_instructions': {r: len(seen[r][0]) for r in ROLES}, 'hidden_numbers_searched': len(hidden_numbers), 'blindings_and_keys_searched': len(blindings), 'hidden_values_found_in_the_clear': 0,
}
assert sum(status['deliveries_of_the_service'].values()) == len(handed_in), f"every delivery the service handed to its node ended one way: {status['deliveries_of_the_service']}"
(e / 'gate-status.json').write_text(json.dumps(status, indent=1, sort_keys=True) + '\n')
for k in ('market door', 'refund door', 'hidden order', 'public order', 'deposit at the pool itself', 'record forged', 'create market', 'market door, staged', 'refund door, staged'):
    print(f"GHOST V68A {k}: {len(by_kind[k])} transactions, largest {sizes[k]} bytes, fee {by_kind[k][0]['fee']} lamports, compute units {units[k][0]}..{units[k][1]} of {asked[k]} asked for")
print(f"GHOST V68A {len(sent)} transactions of version 1 on the ledger of a validator {version_line[0]} with slots of {round(slot_seconds * 1000)} ms ({slot_ms_measured} ms as measured on this machine): {len(ix_rows)} succeeded, {len(refusal_rows)} failed and cost their fee; every one is final; fees in all {sum(fees.values())} lamports")
for n, w in FAILED.items(): print(f"GHOST V68A failed as it must: {n} {w}")
for n, w in UNSENT.items(): print(f"GHOST V68A refused by the service's node before it was sent, as it must be: {n} {w}; it is on no ledger and cost nothing")
print(f"GHOST V68A the service asked its node {sum(questions.values())} times, eight kinds of question and no other: " + ', '.join(f'{k} {v}' for k, v in sorted(questions.items())) + f"; it handed in {len(handed_in)} transactions, each once with a trial run")
print(f"GHOST V68A the service was asked {door_questions} questions at its doors, each the one the script means and each answered as the script has it; {not_questions} more things were no question, and the door answered each by itself; {asked_meanwhile} were asked and answered while a delivery was on its way, {cut_short} were cut short by a stop of the process; its journals hold {journal_lines} lines, each accounted for; turns nobody asked for: {len(own_deliveries)} that delivered and heard so, {len(stopped_on_the_way)} that was stopped with its delivery on its way, {len(own_turns)} that delivered nothing and was written down, {quiet_turns} that read nothing new and were only counted; in two quiet seconds it asked its node for the newest slot {quiet_looks} times")
print(f"GHOST V68A each copy kept a record of the ledger: " + ', '.join(f"{k} {v['blocks']} blocks and {v['whiles_with_nothing']} whiles with nothing up to slot {v['last_slot']}" for k, v in sorted(records.items())) + f"; every line is whole and is what the validator's blocks hold; {sum(1 for k, v in lives.items() for l in v if l['n'] > 0 or k in false_records)} lives found a record when they started and asked their node for no block before it; one record was cut off and {blocks_read_again} block was read again; one was not this ledger's, and the copy started on it stopped")
print(f"GHOST V68A the tree account was shown to the service {sum(len(n['trees']) for v in node_lives.values() for n in v)} times: once a life for the tree it had read, once for every proof; {len(behind)} delivery landed behind a stranger's leaf, {len(past)} was proven after a stranger's leaf had landed, against the root before it; one copy began with the tree as the ledger held it, {lives['c'][0]['began'][0]} leaves, and followed it from there")
print(f"GHOST V68A the indexer of the run was asked {len(said_by_the_indexer)} times, each time for the nullifiers of the notes a delivery spends: it answered {indexer_did['honest']}, lied {indexer_did['lies']} and said nothing {indexer_did['silent']}; what it said was used only when it held against the ledger")
print(f"GHOST V68A the public was shown a market {len(views_asked)} times, each time the view computed here; {sum(1 for v in views_asked if v[4])} of them were behind the ledger, as a view that changes in steps must be; every quote was made from what is shown")
print(f"GHOST V68A the pool recorded {sum(records_read.values())} changes of the tree, {len(outside)} of them deposits no instruction of GHOST made; each is the change computed here from the instructions: {N} leaves, {len(spent)} spent notes in the order of the pool's queue; bytes that looked like a record and were none: {len(forged)}")
print(f"GHOST V68A every message was built again here and every signature verified here; the genesis the validator reported holds this candidate's three program files and {len(starting)} starting accounts; the blocks hold what succeeded and nothing else")
print(f"GHOST V68A a delivery landed {used(by_service)[0]}..{used(by_service)[1]} slots after the slot the service's node told it (it has 32), an opening {used(by_creator)[0]}..{used(by_creator)[1]} slots after it was asked for; a delivery took {seconds(min(whole))}..{seconds(max(whole))} s, a transaction {min(confirmed_ms.values())}..{max(confirmed_ms.values())} ms to be confirmed; a delivery costs the service {delivery_cost} lamports, a refund {refund_cost}")
print(f"GHOST V68A the door for a wallet's own notes: {len(through_door_three)} orders made of shielded notes went through it as they were, none with a public transfer or a marked output; {len(copies_held)} changed copies were sent before two of them and failed: {copies_by[TOKEN_IN_THE_OPEN]} the program refused for a token in the open ({TOKEN_IN_THE_OPEN}), {copies_by[MARKED]} for an output marked for the pool's default ring ({MARKED}), and {copies_by[None]} it let through, a lamport in the open and a mark whose length does not fit, which the pool refused ({NOT_PROVED}); each is its order as it landed with that one thing changed; every token of the three supplies is in the pool's accounts")
went = [x['went_back'] for x in lives['b'] if 'went_back' in x]; came_late = next(x['late'] for x in names_lives if x['late'] is not None)
print(f"GHOST V68A the ledger by names: the second copy of the service read {sum(x['read'] for x in names_lives if x['copy'] == 'b')} transactions by their names, at {sum(x['pairs'] for x in names_lives if x['copy'] == 'b')} of its {sum(x['looks'] for x in names_lives if x['copy'] == 'b')} looks, each the next that landed and named the pool or the program, and held its tree against the ledger's at every look; its node said {sum(x['behind'] for x in names_lives)} times that it was behind, and was asked again; "
      + f"once its node left out a transaction that made a leaf: the copy found its tree another than the ledger's, went back to slot {went[0][0]} and ended with 4; once its node named a transaction of slot {came_late} a look late: the copy went back to slot {went[1][0]}, before it, and ended with 4; each time, started again, it asked for every block of the gap, {went[0][1] - went[0][0]} and {went[1][1] - went[1][0]}, and for no name before it had them; "
      + f"at its last look it asked for nothing older than a name it gave, {WINDOW} slots behind what it had read; its record holds {records['b']['held']} places it can go back to and {records['b']['went_back']} lines where it went back; the copy that began with the tree as the ledger held it read by names too, {sum(x['read'] for x in names_lives if x['copy'] == 'c')} transaction(s); the first copy read every block, as before")
print(f"GHOST V68A the program is revision 7, the file and the source the V62A gate built; the service is V62A's with {len(SERVICE_EDITS)} changes and its client for a node V62A's with {len(NODE_EDITS)}, each written out in the checker; the common code and the front door are V62A's, unchanged; the service's wallet signed {len(signed['service'])} transactions that reached the ledger, each a market door or a refund door with its payload")
print(f"GHOST V68A the refunds of the service: with nothing to pay and nothing to fill it paid back {len(refunds_by_service)} orders whose last slot had passed, " + ' and '.join(f"{r['order']} (last slot {orders[r['order']]['last_slot']}, told slot {r['told']}, landed in {r['landed']})" for r in refunds_by_service)
      + f"; each note went whole to the address its order names, and its maker opens it with the blinding of her order note; a refund cost the service {refund_cost} lamports and earned it nothing; {len(came_second)} makers sent a refund of their own afterwards and the pool refused each, because the note was spent; "
      + f"{len({n for v in kept_backs.values() for n in v})} order whose refund cannot be built was kept back, by {sum(len(v) for v in kept_backs.values())} lives, once each, and in the turn it was first kept back the next order was paid back")
print(f"GHOST V68A the numbers of the pool: the ledger starts with the pool's record of the three mints, numbered {NUMBER['t300']}, {NUMBER['t200']} and {NUMBER['t400']}, and its counter at {NEXT_NUMBER}; the service asked its node for such a record {number_questions} times, once in a life for every market it read of, and was told those numbers; every wallet read the {ring_transactions} transactions of the ring with the pool's SDK, its own viewing key tried on every output, and found the {len(scan)} notes computed here, each under the pool's number, {sum(1 for r in scan if r[6] == '1')} of them unspent")
print(f"GHOST V68A the checker predicted {answers} answers and {turns} turns of the service from its stated policy, rebuilt {statements} statements from the ledger, decrypted {checkpoints} checkpoints and opened {opened_results} payments; hidden values in the clear: 0")
print('GHOST V68A THE LEDGER BY NAMES RECONCILIATION MATCHED -- LOCAL CHECKER ONLY')
