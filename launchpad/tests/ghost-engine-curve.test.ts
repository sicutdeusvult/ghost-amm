/**
 * A market that completes its curve, on a ledger: the flows a page of this
 * site runs (`shared/src/ghost-engine/flows.ts`), with the engine's service
 * beside a local validator.
 *
 * A launch starts on a curve, valued at 30 SOL. When the curve has collected
 * what completes it, the market is valued at 420 SOL, less the lamport that
 * whole numbers cost, and is a pool from then on: the same market, the same
 * notes, and another rule for its price
 * (`shared/src/ghost-engine/profile.ts`). On a ledger that is the one of
 * `tests/ghost-engine-launch.test.ts`:
 *
 *   - a token is launched, and a first purchase moves the market along its
 *     curve: this site says how far;
 *   - a second purchase is larger than what the curve still takes. This
 *     site's estimate says so before it is made: that it completes the
 *     curve, and how much of it comes back. The service fills what completes
 *     the curve and pays the rest back in the same transaction: the buyer
 *     finds two notes, what she bought and her change. The market is a pool;
 *   - in the pool a purchase is filled, and a sale, an order made of a note;
 *     after each, what this site shows is what this repository computes;
 *   - the creator asks for her fees, and is paid her share of every fill,
 *     those after the curve too;
 *   - every order that was made is told what became of it by its tags alone:
 *     the one that completed the curve was paid in two notes.
 *
 * Nothing takes the market's notes out again when its curve is complete, or
 * ever: there is no instruction of the engine that does. What the curve
 * collected and what was not sold stay the market's, and trade against each
 * other.
 *
 * It runs only where `GHOST_ENGINE_RUN` names the run,
 * `GHOST_ENGINE_CURVE_LEDGER` a validator started anew from it whose pool
 * lets anybody add a token, `GHOST_ENGINE_SERVICE` the service's program,
 * `GHOST_ENGINE_RELATION` and `GHOST_ENGINE_REFUND` copies of the run's two
 * relations, `GHOST_ENGINE_CURVE_HOME` a folder this test may fill, and
 * `GHOST_ENGINE_PROVER` the pool's prover. Where `GHOST_ENGINE_CURVE_RECORD`
 * names a file, every transaction the flows sent is written to it; where
 * `GHOST_ENGINE_CURVE_NOTES` names one, every note a wallet found; and where
 * `GHOST_ENGINE_CURVE_FATES` names one, every order with what became of it,
 * as `tests/ghost-engine-launch.test.ts` writes them.
 */
import { appendFileSync } from 'node:fs';
import { SOL_MINT } from '@heliuslabs/spr/transaction';
import type { Address } from '@solana/kit';
import { afterAll, describe, expect, it } from 'vitest';
import { type Bought, type KeptTerms, type Launched, type MarketNote, type Sold, reviewOrder, FlowError, askForFees, buy, launch, paid, sell, whatBecame } from '../shared/src/ghost-engine/flows.js';
import { COMPUTE_UNITS } from '../shared/src/ghost-engine/instructions.js';
import { anybodyMayAddATokenToThePool, poolAccountAddress, poolConfigAddress } from '../shared/src/ghost-engine/mint.js';
import { termsBytes } from '../shared/src/ghost-engine/order.js';
import { type MarketState, type Phase, GRADUATION_QUOTE, GRADUATION_VALUATION, START_VALUATION, SUPPLY, curveProgress, fill, openingState, quoteOfView, roundedDown, valuationOf } from '../shared/src/ghost-engine/profile.js';
import { listedOn } from './ghost-engine-listed.js';
import { RUN } from './ghost-engine-run.js';
import { LEAST_FEE, STAND_IN_PROVER, type Stand, standUp } from './ghost-engine-stand.js';

const LEDGER: string | undefined = process.env['GHOST_ENGINE_CURVE_LEDGER'] || undefined;
const SERVICE: string | undefined = process.env['GHOST_ENGINE_SERVICE'] || undefined;
const RELATION: string | undefined = process.env['GHOST_ENGINE_RELATION'] || undefined;
const REFUND: string | undefined = process.env['GHOST_ENGINE_REFUND'] || undefined;
const HOME: string | undefined = process.env['GHOST_ENGINE_CURVE_HOME'] || undefined;
const PROVER: string | undefined = process.env['GHOST_ENGINE_PROVER'] || undefined;
const NOTES: string | undefined = process.env['GHOST_ENGINE_CURVE_NOTES'] || undefined;
const FATES: string | undefined = process.env['GHOST_ENGINE_CURVE_FATES'] || undefined;
const ALL = Boolean(RUN && LEDGER && SERVICE && RELATION && REFUND && HOME && PROVER);
const NOT_ALL = 'the run, a validator started from it whose pool lets anybody add a token, the service built from it, a copy of each of its two relations, a folder for the service and the pool\'s prover are not all named';

/** How the service of this file shows a market: in steps of so many slots, rounded down to so many digits. */
const STEP_SLOTS = 8;
const DIGITS = 3;
/** The fee of this launch, in hundredths of a percent. */
const TIER = 400;
const BPS = BigInt(TIER);
const SOL = 1_000_000_000n;
/** What the first purchase holds, what the one that completes the curve holds, and what the one in the pool holds. */
const FIRST = 2n * SOL;
const LARGE = 120n * SOL;
const IN_THE_POOL = 1n * SOL;
const amountOf = (tokenAccount: Uint8Array | undefined): bigint => (tokenAccount && tokenAccount.length === 165 ? new DataView(tokenAccount.buffer, tokenAccount.byteOffset).getBigUint64(64, true) : -1n);
const told = (error: unknown): string => (error instanceof FlowError ? `${error.code} at ${error.step}: ${error.message} What was said: ${error.said || 'nothing more'}` : String(error));

describe.skipIf(!ALL)('a market that completes its curve, on a ledger', () => {
  let stand: Stand | undefined;
  let launched: Launched | undefined;
  /** Where the launch profile says the market stands. */
  let state: MarketState = openingState();
  /** Every order that was made, as its maker keeps it. */
  const kept: { readonly name: string; readonly who: string; readonly slot: bigint; readonly order: KeptTerms }[] = [];
  const keep = (name: string, who: string, made: Pick<Bought | Sold, 'terms' | 'orderNote' | 'slot'>): void => {
    kept.push({ name, who, slot: made.slot, order: { terms: made.terms, note: made.orderNote } });
  };
  /** The sale's own transaction: its maker has to name it to read the rest of her note. */
  const ownOfBob: string[] = [];
  const found = (who: string, notes: readonly MarketNote[]): void => {
    if (NOTES) for (const note of notes) appendFileSync(NOTES, `${who}\t${note.asset}\t${note.amount}\t${note.leaf}\t${note.hash}\t${note.slot}\t${note.signature}\t${note.paidBack ? 'back' : 'paid'}\n`);
  };
  const facts = { progressBefore: 0, tookOfTheLarge: 0n, bought: 0n, change: 0n, feeOfTheLarge: 0n, boughtInThePool: 0n, sold: 0n, got: 0n, fees: 0n, platform: 0n, atTheEnd: 0n, valuations: [] as bigint[] };
  let reached = 0;
  const cameAfter = (step: number): Stand => {
    expect(reached, 'an earlier step of this file did not get through').toBe(step);
    if (!stand) throw new Error('the stand is not up');
    return stand;
  };
  const viewOf = (of: MarketState): { phase: Phase; valuation: bigint } => ({ phase: of.phase, valuation: roundedDown(valuationOf(of), DIGITS) });
  /** Asks this site for the market until it shows what is waited for, or a minute has passed. */
  const shown = async (s: Stand, mint: Address, want: { phase: Phase; valuation: bigint }): Promise<{ phase: Phase; valuation: bigint; progress: number } | null> => {
    let last: { phase: Phase; valuation: bigint; progress: number } | null = null;
    for (let i = 0; i < 120; i++) {
      const market = await s.site.market(mint);
      last = market.shown ? { phase: market.phase, valuation: market.valuation, progress: market.progress } : null;
      if (last && last.phase === want.phase && last.valuation === want.valuation) return last;
      await new Promise((resolve) => setTimeout(resolve, 500));
    }
    return last;
  };
  /** What this site says a purchase or a sale would get is what this repository computes from what is shown. */
  const estimated = async (s: Stand, mint: Address, side: 'buy' | 'sell', amount: bigint) => {
    const view = viewOf(state);
    expect(await shown(s, mint, view), 'what this site shows before an order').toMatchObject(view);
    const own = quoteOfView(view, BPS, side, amount, LEAST_FEE);
    expect(await s.site.quote(mint, side, amount)).toEqual(own);
    if (!own.quoted) throw new Error('this repository computes no estimate for the order');
    return own;
  };
  afterAll(async () => {
    await stand?.stop();
  });

  it('stands on a ledger whose pool lets anybody add a token, with the service beside it and this site in front', async () => {
    expect(reached).toBe(0);
    stand = await standUp({ run: RUN ?? '', ledger: LEDGER ?? '', service: SERVICE ?? '', relation: RELATION ?? '', refund: REFUND ?? '', home: HOME ?? '', stepSlots: STEP_SLOTS, digits: DIGITS, record: process.env['GHOST_ENGINE_CURVE_RECORD'] || undefined, prover: PROVER });
    const config = await stand.data(await poolConfigAddress());
    expect(config && anybodyMayAddATokenToThePool(config)).toBe(true);
    const status = await stand.operator.status();
    expect([status.markets, status.open, status.orders]).toEqual([0n, 0n, 0n]);
    reached = 1;
  }, 300_000);

  it('launches a token, and a first purchase moves the market along its curve: this site says how far', async () => {
    const s = cameAfter(1);
    const made = (launched = await launch(s.wallet('alice', 'own'), s.ledger, s.site, s.config, { name: 'Along The Curve', symbol: 'CURVE', link: '', bps: TIER }, {}));
    await s.seen('token', made.signatures.token);
    await s.seen('market', made.signatures.market);
    await s.seen('opening', made.signatures.opening);
    expect(await shown(s, made.mint, { phase: 'curve', valuation: START_VALUATION })).toEqual({ phase: 'curve', valuation: START_VALUATION, progress: 0 });
    const bob = s.wallet('bob', 'own');
    const own = await estimated(s, made.mint, 'buy', FIRST);
    expect([own.graduates, own.change]).toEqual([false, 0n]);
    const order = await buy(bob, s.ledger, s.site, s.config, made.mint, FIRST, { approved: reviewOrder(made.mint, 'buy', FIRST, await s.site.quote(made.mint, 'buy', FIRST), await s.ledger.slot(), 300, 750n) });
    await s.seen('order_of_bob', order.signature);
    keep('order_of_bob', 'bob', order);
    const filled = fill(state, BPS, 'buy', FIRST, order.terms.limit);
    if (!filled) throw new Error('the true price is not within the limit');
    expect(await s.operator.work(), 'what the service said of its turn').toMatch(/(^| )delivered=fill-/);
    state = filled.next;
    // On its curve still, and this site says how far: the lamports the curve has collected, of those that complete it.
    const view = viewOf(state);
    const now = await shown(s, made.mint, view);
    expect(now).toEqual({ ...view, progress: curveProgress(view) });
    expect([state.phase, state.quote < GRADUATION_QUOTE, (now?.progress ?? 0) > 0 && (now?.progress ?? 1) < 0.1]).toEqual(['curve', true, true]);
    const his = await paid(bob, s.ledger, s.config, made.mint, { sinceSlot: order.slot });
    expect(his.notes.map((note) => [note.asset, note.amount, note.spent])).toEqual([[made.mint, filled.out, false]]);
    found('bob', his.notes);
    Object.assign(facts, { progressBefore: now?.progress ?? 0 });
    facts.valuations.push(view.valuation);
    reached = 2;
  }, 600_000);

  it('completes the curve with a purchase larger than what the curve still takes: the service fills what completes it and pays the rest back in the same transaction, and the market is a pool from then on', async () => {
    const s = cameAfter(2);
    if (!launched) return;
    const carol = s.wallet('carol', 'own');
    // This site says it before the order is made: that it completes the curve, and how much of it comes back.
    const own = await estimated(s, launched.mint, 'buy', LARGE);
    expect([own.graduates, own.change > 0n, own.change < LARGE]).toEqual([true, true, true]);
    const lamports = await s.ledger.balance(carol.address);
    const order = await buy(carol, s.ledger, s.site, s.config, launched.mint, LARGE, { approved: reviewOrder(launched.mint, 'buy', LARGE, await s.site.quote(launched.mint, 'buy', LARGE), await s.ledger.slot(), 300, 750n) }).catch((error: unknown) => {
      throw new Error(`the purchase that completes the curve did not get through: ${told(error)}`);
    });
    await s.seen('order_that_completes_the_curve', order.signature);
    keep('order_that_completes_the_curve', 'carol', order);
    // The order holds all of it: her wallet paid the 120 SOL, the fee of its transaction, and nothing else.
    const sent = await s.transaction(order.signature);
    expect(lamports - (await s.ledger.balance(carol.address))).toBe(LARGE + sent.fee);
    const filled = fill(state, BPS, 'buy', LARGE, order.terms.limit);
    if (!filled) throw new Error('the true price is not within the limit');
    // What completes the curve is taken, to the lamport, and the rest is change: the curve holds what completes it.
    expect([filled.graduates, filled.change > 0n, filled.next.phase, filled.next.quote]).toEqual([true, true, 'pool', GRADUATION_QUOTE]);
    expect(await s.operator.work(), 'what the service said of its turn').toMatch(/(^| )delivered=fill-/);
    state = filled.next;
    // The market is a pool. A valuation is a whole number of lamports, rounded down: this one is a lamport under what
    // a completed curve is valued at. This site rounds it down again, to its digits, and says that the curve is complete.
    expect(valuationOf(state)).toBe(GRADUATION_VALUATION - 1n);
    const view = viewOf(state);
    expect(view).toEqual({ phase: 'pool', valuation: roundedDown(GRADUATION_VALUATION - 1n, DIGITS) });
    expect(await shown(s, launched.mint, view)).toEqual({ ...view, progress: 1 });
    // She finds two notes, both of the one transaction that filled her order: what she bought, and her change.
    const hers = await paid(carol, s.ledger, s.config, launched.mint, { sinceSlot: order.slot });
    expect(hers.notes.map((note) => [note.asset, note.amount, note.spent, note.paidBack])).toEqual([[launched.mint, filled.out, false, false], [SOL_MINT, filled.change, false, false]]);
    expect([hers.notes[0]?.signature === hers.notes[1]?.signature, (hers.notes[1]?.leaf ?? 0n) - (hers.notes[0]?.leaf ?? 0n)]).toEqual([true, 1n]);
    found('carol', hers.notes);
    // Every unit of the token is still in the pool's account: a market that completes its curve moves nothing out.
    expect(amountOf(await s.data(await poolAccountAddress(launched.mint)))).toBe(SUPPLY);
    Object.assign(facts, { tookOfTheLarge: LARGE - filled.change, bought: filled.out, change: filled.change, feeOfTheLarge: filled.fee });
    facts.valuations.push(view.valuation);
    reached = 3;
  }, 600_000);

  it('fills a purchase and a sale in the pool: after each, what this site shows is what this repository computes for a pool', async () => {
    const s = cameAfter(3);
    if (!launched) return;
    const bob = s.wallet('bob', 'own');
    // A purchase: in a pool nothing completes, and nothing comes back.
    const own = await estimated(s, launched.mint, 'buy', IN_THE_POOL);
    expect([own.graduates, own.change]).toEqual([false, 0n]);
    const order = await buy(bob, s.ledger, s.site, s.config, launched.mint, IN_THE_POOL, { approved: reviewOrder(launched.mint, 'buy', IN_THE_POOL, await s.site.quote(launched.mint, 'buy', IN_THE_POOL), await s.ledger.slot(), 300, 750n) });
    await s.seen('order_in_the_pool', order.signature);
    keep('order_in_the_pool', 'bob', order);
    const bought = fill(state, BPS, 'buy', IN_THE_POOL, order.terms.limit);
    if (!bought) throw new Error('the true price is not within the limit');
    expect(await s.operator.work(), 'what the service said of its turn').toMatch(/(^| )delivered=fill-/);
    const before = viewOf(state);
    state = bought.next;
    expect(await shown(s, launched.mint, viewOf(state))).toEqual({ ...viewOf(state), progress: 1 });
    expect(viewOf(state).valuation).toBeGreaterThanOrEqual(before.valuation);
    facts.valuations.push(viewOf(state).valuation);
    // A sale: half of the note his first purchase bought, an order made of that note.
    const his = await paid(bob, s.ledger, s.config, launched.mint);
    expect(his.notes.map((note) => [note.asset, note.spent])).toEqual([[launched.mint, false], [launched.mint, false]]);
    expect(his.notes[1]?.amount).toBe(bought.out);
    const note = his.notes[0];
    if (!note) return;
    const amount = note.amount / 2n;
    const estimate = await estimated(s, launched.mint, 'sell', amount);
    const sale = await sell(bob, s.ledger, s.site, s.config, launched.mint, note, amount, { approved: reviewOrder(launched.mint, 'sell', amount, await s.site.quote(launched.mint, 'sell', amount), await s.ledger.slot(), 300, 750n) }, s.spend()).catch((error: unknown) => {
      throw new Error(`the sale did not get through: ${told(error)}`);
    });
    await s.seen('sale_in_the_pool', sale.signature);
    keep('sale_in_the_pool', 'bob', sale);
    ownOfBob.push(sale.signature);
    expect(sale.estimate).toEqual(estimate);
    expect((await s.transaction(sale.signature)).unitsConsumed).toBeLessThan(BigInt(COMPUTE_UNITS.ownNotes));
    const sold = fill(state, BPS, 'sell', amount, sale.terms.limit);
    if (!sold) throw new Error('the true price is not within the limit');
    expect(await s.operator.work(), 'what the service said of its turn').toMatch(/(^| )delivered=fill-/);
    const high = viewOf(state);
    state = sold.next;
    expect(await shown(s, launched.mint, viewOf(state))).toEqual({ ...viewOf(state), progress: 1 });
    expect(viewOf(state).valuation).toBeLessThan(high.valuation);
    facts.valuations.push(viewOf(state).valuation);
    // He finds what the purchase bought, the rest of the note he sold from, and the SOL the sale brought.
    const after = await paid(bob, s.ledger, s.config, launched.mint, { own: ownOfBob });
    expect(after.notes.filter((one) => !one.spent).map((one) => [one.asset, one.amount])).toEqual([[launched.mint, bought.out], [launched.mint, note.amount - amount], [SOL_MINT, sold.out]]);
    found('bob', after.notes.filter((one) => !one.spent));
    Object.assign(facts, { boughtInThePool: bought.out, sold: amount, got: sold.out });
    reached = 4;
  }, 600_000);

  it('pays the creator her share of the fees of every fill, those after the curve too', async () => {
    const s = cameAfter(4);
    if (!launched) return;
    const creator = s.wallet('alice', 'own');
    // What the four fills owe her, by this repository's arithmetic: none of it was paid yet.
    const owed = state.creator;
    expect(owed).toBeGreaterThan(0n);
    expect((await paid(creator, s.ledger, s.config, launched.mint)).notes).toEqual([]);
    const asked = await askForFees(creator, s.site, launched.mint);
    expect(asked.asked).toBe('queued');
    expect(await s.operator.work(), 'what the service said of its turn').toMatch(/(^| )delivered=claim-/);
    const hers = await paid(creator, s.ledger, s.config, launched.mint);
    expect(hers.notes.map((note) => [note.asset, note.amount, note.spent])).toEqual([[SOL_MINT, owed, false]]);
    found('alice', hers.notes);
    // The price does not move for it, and the market is a pool as it was.
    state = { ...state, creator: 0n };
    expect(await shown(s, launched.mint, viewOf(state))).toEqual({ ...viewOf(state), progress: 1 });
    Object.assign(facts, { fees: owed, platform: state.platform, atTheEnd: viewOf(state).valuation });
    reached = 5;
  }, 600_000);

  it('says of every order what became of it, by its tags alone: the one that completed the curve was paid in two notes, what it bought and its change', async () => {
    const s = cameAfter(5);
    if (!launched) return;
    expect(kept.map((one) => one.name)).toEqual(['order_of_bob', 'order_that_completes_the_curve', 'order_in_the_pool', 'sale_in_the_pool']);
    const became = await whatBecame(s.ledger, s.config, launched.mint, kept.map((one) => one.order));
    expect(became.more).toBe(false);
    expect(became.fates.map((fate) => [fate.state, 'leaves' in fate ? fate.leaves.length : 0])).toEqual([['filled', 1], ['filled', 2], ['filled', 1], ['filled', 1]]);
    const mine = new Map<string, readonly MarketNote[]>();
    mine.set('bob', (await paid(s.wallet('bob', 'own'), s.ledger, s.config, launched.mint, { own: ownOfBob })).notes);
    mine.set('carol', (await paid(s.wallet('carol', 'own'), s.ledger, s.config, launched.mint)).notes);
    kept.forEach(({ name, who, slot, order }, i) => {
      const fate = became.fates[i];
      if (!fate || !('signature' in fate)) throw new Error(`${name}: nothing paid it`);
      // The notes at the places a fate names are their maker's, of the transaction it names.
      const hers = (mine.get(who) ?? []).filter((note) => note.signature === fate.signature);
      expect(hers.map((note) => note.leaf), name).toEqual(fate.leaves);
      expect(fate.slot, name).toBeGreaterThan(slot);
      if (FATES) appendFileSync(FATES, `${name}\t${fate.state}\t${fate.signature}\t${fate.slot}\t${fate.leaves.join(',')}\t${Buffer.from(termsBytes(order.terms)).toString('hex')}\t${Buffer.from(order.terms.pay.toBytes()).toString('hex')}\t${Buffer.from(order.note).toString('hex')}\n`);
    });
    const status = await s.operator.status();
    expect([status.markets, status.open, status.orders, status.unread]).toEqual([1n, 1n, 0n, 0n]);
    expect(s.sent()).toBe(9);
    console.log(`curve: ${s.sent()} transactions of wallets confirmed on the local validator, none failed: the ring's registration and its activation, the 3 of a launch, and 4 orders, each of which the service filled. A first purchase of ${FIRST} lamports left the market on its curve, ${facts.progressBefore} of the way as this site shows it. A purchase of ${LARGE} lamports was larger than what the curve still took: this site said so before it was made, the service took ${facts.tookOfTheLarge} lamports of it, which completed the curve to the lamport (${GRADUATION_QUOTE} collected), and paid the other ${facts.change} back in the same transaction; its maker found two notes, ${facts.bought} base units and her change. The market was a pool from then on, shown at ${facts.valuations[1]} lamports with its curve complete. In the pool a purchase of ${IN_THE_POOL} lamports bought ${facts.boughtInThePool} base units and got no change, and a sale of ${facts.sold} base units, an order made of a note, brought ${facts.got} lamports (${PROVER === STAND_IN_PROVER ? 'no prover made a proof of it: the pool of this ledger takes the hash of the statement in place of one' : `its proof was made by the pool's prover at ${PROVER}`}); what this site showed after each fill was what this repository computes: ${facts.valuations.join(', ')}. The creator was paid ${facts.fees} lamports, her share of the fees of all four fills; ${facts.platform} lamports are the platform's share, which nobody asked for here. Every order was told what became of it by its tags alone: 4 filled, the one that completed the curve in two notes. The pool's account holds the whole supply of the token`);
    reached = 6;
  }, 600_000);

  it('is listed by this site as a pool, since the slot its curve was complete in', async () => {
    const s = cameAfter(6);
    const list = await listedOn(s);
    expect(list.markets.map((row) => [row.name, row.symbol, row.link, row.feeBps, row.state, row.creator])).toEqual([['Along The Curve', 'CURVE', '', TIER, 'pool', s.wallet('alice', 'own').address]]);
    const [row] = list.markets;
    // Created, then opened, then its curve complete: three slots, in that order.
    expect(BigInt(row?.created ?? '0') < BigInt(row?.opened ?? '0') && BigInt(row?.opened ?? '0') < BigInt(row?.graduated ?? '0')).toBe(true);
    reached = 7;
  }, 60_000);
});

if (!ALL) describe('a market that completes its curve, on a ledger', () => {
  it.skip(NOT_ALL, () => {});
});
