/**
 * The arithmetic of a GHOST market, held against itself and against a run of
 * the engine: every quote the run's service gave from a view that is in the
 * run's script is the quote computed here.
 */
import { describe, expect, it } from 'vitest';
import {
  FEE_TIERS_BPS, GRADUATION_QUOTE, GRADUATION_VALUATION, START_VALUATION, SUPPLY, type MarketView, type Phase,
  ceilFee, curveProgress, fill, grossFor, lamportsPerToken, openingState, quoteOfView, roundedDown, stateOfView, valuationOf, wholeRoot,
} from '../shared/src/ghost-engine/profile.js';
import { NO_RUN, RUN, markets, script } from './ghost-engine-run.js';

const SOL = 1_000_000_000n;

describe('the launch profile', () => {
  it('opens every market at 30 SOL for the supply', () => {
    expect(valuationOf(openingState())).toBe(START_VALUATION);
    expect(curveProgress({ phase: 'curve', valuation: START_VALUATION })).toBe(0);
  });

  it('rounds a fee up and finds the payment that leaves an amount after it', () => {
    expect(ceilFee(1n, 200n)).toBe(1n);
    expect(ceilFee(10_000n, 200n)).toBe(200n);
    expect(ceilFee(10_001n, 200n)).toBe(201n);
    for (const bps of FEE_TIERS_BPS) {
      for (const need of [1n, 999n, SOL, GRADUATION_QUOTE]) {
        const gross = grossFor(need, BigInt(bps));
        if (gross !== null) expect(gross - ceilFee(gross, BigInt(bps))).toBe(need);
      }
    }
  });

  it('takes whole roots', () => {
    for (const n of [0n, 1n, 2n, 3n, 4n, 15n, 16n, 17n, 10n ** 30n, 10n ** 30n + 1n, (1n << 127n) - 1n]) {
      const r = wholeRoot(n);
      expect(r * r <= n && (r + 1n) * (r + 1n) > n).toBe(true);
    }
  });

  it('completes the curve with no more of an order than completes it, and becomes a pool worth 420 SOL', () => {
    for (const bps of FEE_TIERS_BPS) {
      const all = fill(openingState(), BigInt(bps), 'buy', 1000n * SOL);
      expect(all).not.toBeNull();
      if (all === null) continue;
      expect(all.graduates).toBe(true);
      expect(all.next.phase).toBe('pool');
      expect(all.next.quote).toBe(GRADUATION_QUOTE);
      expect(all.change).toBeGreaterThan(0n);
      expect(1000n * SOL - all.change - all.fee).toBe(GRADUATION_QUOTE);
      const worth = valuationOf(all.next);
      expect(worth <= GRADUATION_VALUATION && worth > GRADUATION_VALUATION - 1000n).toBe(true);
      // The fee: three tenths to the creator, rounded down; the rest to the platform.
      expect(all.next.creator).toBe((all.fee * 3n) / 10n);
      expect(all.next.platform + all.next.creator).toBe(all.fee);
    }
  });

  it('refuses a buy on the curve that would leave change without completing it, and a fill of nothing', () => {
    expect(fill(openingState(), 200n, 'buy', 0n)).toBeNull();
    expect(fill(openingState(), 200n, 'sell', 1n)).toBeNull();
    const some = fill(openingState(), 200n, 'buy', SOL);
    expect(some?.change).toBe(0n);
    expect(some?.graduates).toBe(false);
  });

  it('never lets a fill lower the product of the two sides, and keeps to a limit', () => {
    let state = openingState();
    for (const [side, amount] of [['buy', 3n * SOL], ['buy', 7n * SOL + 1n], ['sell', 10_000_000_000_000n], ['buy', 500_000_000n], ['sell', 123_456_789_012n]] as const) {
      const f = fill(state, 300n, side, amount);
      expect(f).not.toBeNull();
      if (f === null) continue;
      // The price a fill reports is the least limit a buy accepts and the greatest a sale accepts.
      expect(fill(state, 300n, side, amount, f.price)).not.toBeNull();
      expect(fill(state, 300n, side, amount, side === 'buy' ? f.price - 1n : f.price + 1n)).toBeNull();
      state = f.next;
    }
    expect(state.platform + state.creator).toBeGreaterThan(0n);
  });

  it('finds for a valuation the state that has it, on the curve and in the pool', () => {
    for (const phase of ['curve', 'pool'] as Phase[]) {
      for (const valuation of [START_VALUATION, 33_700_000_000n, 100n * SOL, 419_000_000_000n, GRADUATION_VALUATION - 1n]) {
        const state = stateOfView({ phase, valuation });
        const again = valuationOf(state);
        // The state stands on whole numbers: its valuation is the view's but for what the rounding of a reserve moves it.
        expect(again > (valuation * 999_999n) / 1_000_000n && again < (valuation * 1_000_001n) / 1_000_000n).toBe(true);
        expect(state.platform + state.creator).toBe(0n);
      }
    }
    expect(stateOfView({ phase: 'curve', valuation: START_VALUATION })).toEqual(openingState());
  });

  it('rounds a valuation down to so many digits', () => {
    expect(roundedDown(419_999_999_999n, 3)).toBe(419_000_000_000n);
    expect(roundedDown(33_712_345_678n, 3)).toBe(33_700_000_000n);
    expect(roundedDown(999n, 3)).toBe(999n);
    expect(roundedDown(1_000n, 3)).toBe(1_000n);
    expect(roundedDown(123_456n, 0)).toBe(123_456n);
  });

  it('says what a token costs and how far a curve is', () => {
    expect(lamportsPerToken({ phase: 'curve', valuation: START_VALUATION }, 6)).toBe(30n);
    expect(curveProgress({ phase: 'pool', valuation: 500n * SOL })).toBe(1);
    const half = curveProgress({ phase: 'curve', valuation: 200n * SOL });
    expect(half > 0 && half < 1).toBe(true);
  });
});

describe.skipIf(!RUN)('the launch profile against a run of the engine', () => {
  it('computes every quote the service gave from a view the script shows', () => {
    const lines = script();
    const fees = markets();
    const LEAST_FEE = 30_000n;
    // What a copy of the service showed of each market, as its answers to /market say. A copy that shows markets in
    // steps answers a quote from the same view. Copies that show a market as it is are left out: their quotes are
    // made from a state the script does not hold.
    const life = new Map<string, { digits: string; step: bigint }>();
    const view = new Map<string, { of: bigint; view: MarketView }>();
    const count = { computed: 0, curve: 0, pool: 0, stepEnded: 0 };
    for (const l of lines) {
      if (l.kind === 'spawn') {
        life.set(l.name, { digits: l.detail['digits'] ?? '0', step: BigInt(l.detail['step'] ?? '1') });
        for (const k of [...view.keys()]) if (k.startsWith(`${l.name} `)) view.delete(k);
        continue;
      }
      const copy = life.get(l.name);
      if ((l.kind !== 'market' && l.kind !== 'quote') || !copy || copy.digits === '0') continue;
      const market = l.detail['market'] ?? '';
      if (l.kind === 'market') {
        if (l.said === 'MARKET') view.set(`${l.name} ${market}`, { of: BigInt(l.answer['slot'] ?? '0'), view: { phase: l.answer['phase'] as Phase, valuation: BigInt(l.answer['valuation'] ?? '0') } });
        continue;
      }
      const shown = view.get(`${l.name} ${market}`);
      if (l.said !== 'QUOTE' || !shown) continue;
      // What is shown moves only when a step ends, and an answer to /market names the slot at which its step began.
      // The slot of a line of the script was asked for after the answer was given: the service had been told no
      // newer one. So a quote whose line is still in the step of the view shown before it was made from that view.
      // A quote asked for after that step ended may have been made from the next view, which the script does not
      // hold: it is counted, and left out. How the questions of a run fall on the slots is the run's timing.
      if (l.slot >= shown.of + copy.step) {
        count.stepEnded += 1;
        continue;
      }
      const bps = fees[market]?.bps;
      expect(bps).toBeDefined();
      const q = quoteOfView(shown.view, BigInt(bps ?? 0), l.detail['side'] === '1' ? 'buy' : 'sell', BigInt(l.detail['amount'] ?? '0'), LEAST_FEE);
      expect(q.quoted ? `QUOTE out=${q.out} fee=${q.fee} price=${q.price} change=${q.change} graduates=${q.graduates ? 1 : 0}` : `NO-QUOTE ${q.why}`)
        .toBe(`QUOTE out=${l.answer['out']} fee=${l.answer['fee']} price=${l.answer['price']} change=${l.answer['change']} graduates=${l.answer['graduates']}`);
      count.computed += 1;
      count[shown.view.phase] += 1;
    }
    // The run asks a copy that shows in steps for five quotes on markets it has shown: two in a pool, three on a
    // curve, before and after a step ends. Three of them the run itself holds inside the step of their view.
    expect(count.computed + count.stepEnded).toBeGreaterThanOrEqual(5);
    expect(count.computed).toBeGreaterThanOrEqual(3);
    console.log(`profile: ${count.computed} quotes of the run computed here from the view each was made from (${count.curve} on a curve, ${count.pool} in a pool); ${count.stepEnded} left out because a step had ended since their view was shown`);
  });
});

if (!RUN) describe('the launch profile against a run of the engine', () => {
  it.skip(NO_RUN, () => {});
});
