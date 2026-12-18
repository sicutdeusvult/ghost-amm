import { describe, expect, it } from 'vitest';
import { decision, lifecycle } from '../ops/engine-lifecycle.js';
import { FEE_TIERS_BPS, GRADUATION_QUOTE, type FeeTierBps } from '../shared/src/ghost-engine/profile.js';

describe('GHOST offline authorization model', () => {
  it('reserves the final slot for filling and never permits a refund and fill in the same slot', () => {
    for (const slot of [0n, 9n, 10n, 11n, 1_000n]) {
      expect(decision(10n, slot, false, true, 'fill')).toBe(slot <= 10n ? 'fill' : 'expired');
      expect(decision(10n, slot, false, true, 'refund')).toBe(slot <= 10n ? 'too_early' : 'refund');
      if (slot <= 10n) expect(decision(10n, slot, false, false, 'fill')).toBe('outside_limit_or_floor');
      for (const action of ['fill', 'refund'] as const) {
        expect(decision(10n, slot, true, true, action)).toBe('already_settled');
        expect(decision(10n, slot, true, false, action)).toBe('already_settled');
      }
    }
  });
  it('does not simulate a fee tier the program cannot launch', async () => {
    await expect(lifecycle(250 as FeeTierBps)).rejects.toThrow('fee tier');
  });
});

describe('GHOST client against encrypted synthetic ledger receipts', () => {
  it.each(FEE_TIERS_BPS)('recovers settlement, graduation change and the whole expired buy at %i bps', async tier => {
    const report = await lifecycle(tier);
    expect(report.mode).toBe('offline');
    expect(report.limits).toContain('No signed transactions');
    expect(report.unsignedMessages.map(m => m.instructions)).toEqual([5, 2, 1, 1]);
    expect(report.unsignedMessages.every(m => m.bytes > 0 && m.bytes <= 4096)).toBe(true);
    expect(report.simulatedReceipts).toBe(8);
    expect(report.consumedWalletNotes).toBe(3);
    const [opening, graduation, sale, repurchase, refund] = report.steps;
    expect(report.steps.map(s => [s.side, s.action, s.phase])).toEqual([
      ['buy', 'fill', 'curve'], ['buy', 'fill', 'pool'], ['sell', 'fill', 'pool'],
      ['buy', 'fill', 'pool'], ['buy', 'refund', 'pool'],
    ]);
    const change = BigInt(graduation!.changeLamports);
    expect(change).toBeGreaterThan(0n);
    const funding = BigInt(report.publicFundingLamports);
    expect(funding).toBe(101_250_000_000n);
    expect(funding - change - BigInt(opening!.feeLamports) - BigInt(graduation!.feeLamports)).toBe(GRADUATION_QUOTE);
    expect(BigInt(opening!.output) / 2n).toBe(BigInt(sale!.input));
    expect(BigInt(repurchase!.input) + BigInt(refund!.input)).toBe(BigInt(sale!.output));
    expect(refund).toMatchObject({ input: refund!.output, feeLamports: '0', changeLamports: '0' });
    expect(report.refund).toEqual({ atLastSlot:'waiting', afterLastSlot:'lapsed', recovered:'paid_back', exit:'inputs_only' });
    const fees = report.steps.map(step => BigInt(step.feeLamports));
    expect(fees.reduce((total, fee) => total + fee * 3n / 10n, 0n)).toBe(BigInt(report.creatorFeesLamports));
    const total = fees.reduce((sum, fee) => sum + fee, 0n);
    expect(total).toBe(BigInt(report.creatorFeesLamports) + BigInt(report.platformFeesLamports));
    expect(total + BigInt(report.reserveLamports) + change + BigInt(refund!.output)).toBe(funding);
    expect(report.rejected).toHaveLength(9);
    expect(JSON.stringify(report)).not.toMatch(/blinding|ciphertext|viewingKey|seed|signature"|"nonce"|nullifier/i);
  }, 30_000);
});
