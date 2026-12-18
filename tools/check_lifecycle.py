#!/usr/bin/env python3
"""Check an offline ECHO run from stdin. Arithmetic only, no proofs or chain state."""
import json
from math import isqrt
import sys

SUPPLY, TARGET, GRAD, UNIT = 10**15, 420_000_000_000, 88_576_623_265, 10**12
CURVE = 14 * SUPPLY * TARGET
POOL = ((CURVE // (TARGET + 13 * GRAD) - SUPPLY) // 13) * GRAD
AMOUNTS = ('input', 'output', 'feeLamports', 'changeLamports', 'limit', 'lastSlot', 'settledSlot')
TOTALS = ('creatorFeesLamports', 'platformFeesLamports', 'reserveLamports', 'publicFundingLamports')
WIRE = [('mint', 5, 676), ('market', 2, 1057), ('public_buy', 1, 665), ('public_buy', 1, 665)]
REJECTED = ['duplicate fill', 'reused wallet note', 'limit breach', 'early refund', 'late fill',
            'duplicate refund', 'altered receipt', 'failed refund', 'unrelated wallet']
LIMITS = 'Synthetic ledger and accounting model. No signed transactions, valid proofs, validator or live service.'
UNITS = 'Lamports and token base units. Buy input and sell output use lamports. Refunds return the input asset.'


def require(ok, label):
    if not ok:
        raise ValueError(label)


def ceil(n, d):
    return -(-n // d)


def reference(base, quote, pool, buy, amount, bps, estimate=False):
    """Solve backwards for the least remaining reserve preserving the product."""
    if estimate:  # Quoted limits use the public valuation, not the exact reserves.
        valuation = (quote * SUPPLY // base if pool else
                     (13 * quote + TARGET) * SUPPLY // (13 * base + SUPPLY))
        if pool:
            quote = isqrt(valuation * POOL // SUPPLY)
            base = POOL // quote
        else:
            y = isqrt(valuation * 14 * TARGET)
            base, quote = (CURVE // y - SUPPLY) // 13, (y - TARGET) // 13
    x, y, scale = (base, quote, 1) if pool else (13 * base + SUPPLY, 13 * quote + TARGET, 13)
    keep = 10_000 - bps
    if buy:
        gross = amount if pool else min(amount, ceil((GRAD - quote) * 10_000, keep))
        net = gross * keep // 10_000
        out = (x - ceil(x * y, y + scale * net)) // scale
        return out, gross - net, amount - gross, ceil(gross * UNIT, out)
    gross = (y - ceil(x * y, x + scale * amount)) // scale
    out = gross * keep // 10_000
    return out, gross - out, 0, out * UNIT // amount


def check(r):
    require(set(r) == {'mode', 'symbol', 'feeBps', 'limits', 'units', 'unsignedMessages', 'steps',
                       'simulatedReceipts', 'consumedWalletNotes', 'refund', 'rejected', *TOTALS}, 'schema')
    require(r['mode'] == 'offline' and r['symbol'] == 'ECHO', 'wrong exercise')
    require(r['limits'] == LIMITS and r['units'] == UNITS and r['rejected'] == REJECTED, 'metadata')
    require(r['unsignedMessages'] == [dict(step=s, instructions=n, bytes=b) for s, n, b in WIRE]
            and all(type(m['instructions']) is int for m in r['unsignedMessages']), 'wire summary')
    bps = r['feeBps']
    require(type(bps) is int and bps in (200, 300, 400), 'fee tier')
    require(r['simulatedReceipts'] == 8 and r['consumedWalletNotes'] == 3, 'receipt counts')
    require(r['refund'] == dict(atLastSlot='waiting', afterLastSlot='lapsed',
                                recovered='paid_back', exit='inputs_only'), 'refund status')
    steps = r['steps']
    require(type(steps) is list and len(steps) == 5, 'step count')
    base, quote, creator, platform = SUPPLY, 0, 0, 0
    inputs = [1_250_000_000, 100_000_000_000]
    funding = sum(inputs)
    slot = 100
    for i, row in enumerate(steps):
        buy, pool, refund = i != 2, i >= 2, i == 4
        require(set(row) == {'side', 'action', 'phase', *AMOUNTS}, 'step schema')
        require((row['side'], row['action'], row['phase']) ==
                ('buy' if buy else 'sell', 'refund' if refund else 'fill',
                 'pool' if i else 'curve'), 'order sequence')
        amount = inputs[i]
        args = base, quote, pool, buy, amount, bps
        out, fee, change, price = reference(*args)
        estimate = reference(*args, estimate=True)[3]
        limit = 1 if refund else ceil(estimate * (201 if buy else 199), 200)
        require(fee >= 30_000 and (price <= limit if buy else price >= limit) != refund, 'price limit')
        last = slot + 8
        slot = last + 1 if refund else slot + (2 if pool else 1)
        if refund:
            out, fee, change = amount, 0, 0
        else:
            base += -out if buy else amount
            quote += amount - fee - change if buy else -out - fee
            creator += fee * 3 // 10
            platform += fee - fee * 3 // 10
        values = amount, out, fee, change, limit, last, slot
        require(all(0 <= n < 2**64 and row[k] == str(n) for k, n in zip(AMOUNTS, values)),
                'amount, fee, change, limit or slot at step %d' % (i + 1))
        if i == 0:
            inputs.append(out // 2)
        elif i == 1:
            require(quote == GRAD and change > 0, 'graduation')
            returned = change
        elif i == 2:
            inputs.extend((out // 2, out - out // 2))
    require(quote + creator + platform + returned + inputs[4] == funding, 'conservation')
    require(r['creatorFeesLamports'] == str(creator) and r['platformFeesLamports'] == str(platform)
            and r['reserveLamports'] == str(quote) and r['publicFundingLamports'] == str(funding), 'totals')
    return bps


def unique(pairs):
    result = dict(pairs)
    require(len(result) == len(pairs), 'duplicate field')
    return result


def invalid_number(_):
    raise ValueError('noninteger')


def main():
    try:
        raw = sys.stdin.buffer.read(65_537)
        require(len(raw) <= 65_536, 'too large')
        tier = check(json.loads(raw, object_pairs_hook=unique, parse_float=invalid_number,
                                parse_constant=invalid_number))
    except (ValueError, KeyError, TypeError, RecursionError):
        print('Rejected offline lifecycle report.', file=sys.stderr)
        return 1
    print(f'ECHO {tier} bps offline amounts, limits, slots and fees verified. No proofs checked.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
