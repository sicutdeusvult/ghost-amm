/**
 * A launch from nothing, a purchase and a creator's fees, on a ledger: the
 * flows a page of this site runs (`shared/src/ghost-engine/flows.ts`), run
 * here with the engine's service beside a local validator.
 *
 * The ledger is the one a run of the engine starts with, but for one switch:
 * its shielded pool lets anybody add a token, as the pool's own tooling sets
 * a pool up (`tests/ghost-engine-pool.ts`). On it:
 *
 *   - a wallet that the run gave no part in any market launches a token from
 *     nothing: three transactions, and the market is open at 30 SOL;
 *   - a wallet of this site's own kind, and a wallet that holds only what a
 *     wallet extension gives a page (keys derived from one signature), each
 *     buy, with a limit taken from this site's estimate; the service fills
 *     both;
 *   - an order whose limit the market's true price is above is left alone;
 *   - the creator asks for her fees, and the service pays them;
 *   - the last slot of the order that was left alone passes, and the service
 *     pays it back by itself: all the order held, to the address it names;
 *   - a buyer sells half of what she bought: an order made of her note, which she states and signs here and has
 *     proved by the pool's prover; the service fills it, and she finds the SOL and the rest of her note;
 *   - a second sale, of the rest, is handed on with one bit turned in what it carries for a proof: the pool's
 *     program fails it when the node tries it, nothing is sent, and the rest is still hers;
 *   - she takes half of what her sale brought out of the pool, to her own address, and then the rest whole, to an
 *     address that held nothing; the maker of the order that was paid back takes it out, after two transactions
 *     that were changed once they were proved, one to take a lamport more and one to pay another address, were
 *     failed by the pool's program; the creator takes her fees out;
 *   - the second buyer, whose wallet holds only what a wallet extension gives a page, sells her whole note, and
 *     takes out all that the sale brought;
 *   - the first buyer sells half of what she has left and buys again with half of what that brings, from inside
 *     the pool: an order to buy, made of the note of SOL the sale brought. No lamport of it stands on the ledger;
 *   - every order that was made is told what became of it, by the tags the service publishes what it pays under
 *     and by nothing else: filled, or paid back, in the transaction in which its maker found what it was paid;
 *   - the first buyer tries to take her tokens out of the engine's ring, in the two ways the pool would let her
 *     (`tests/ghost-engine-exits.ts`): in the open, to her own token account, and without anything in the open,
 *     as a note of the pool's default ring for another wallet. The engine's program fails both when the node
 *     tries them, nothing is sent, and nothing left: the tokens of a launch stay in the pool;
 *   - a second launch is taken up again from its token;
 *   - and each of them reads what the market paid it, from the ledger, with
 *     the pool's SDK and its own viewing key: the buyers what they bought,
 *     the creator her fees, whoever was paid nothing, nothing, and the maker
 *     of the order that was paid back, a note that says so.
 *
 * What the service shows after each fill, and what each wallet finds, is held
 * against this repository's own arithmetic. The pool numbers a launched token
 * when it takes it in, the service reads that number from the pool's own
 * account, and a wallet resolves it through the same account: a note that
 * named any other number would not be found. The service makes the proofs
 * of everything but the sales and the takings out: those are the wallets'
 * own, made where `GHOST_ENGINE_PROVER` says the pool's prover is. It runs
 * only where `GHOST_ENGINE_RUN` names the run, `GHOST_ENGINE_OPEN_LEDGER` a
 * validator started anew from it with that one switch on,
 * `GHOST_ENGINE_SERVICE` the service's program, `GHOST_ENGINE_RELATION` a
 * copy of the run's market relation, `GHOST_ENGINE_REFUND` one of its refund
 * relation, and `GHOST_ENGINE_LAUNCH_HOME` a folder this test may fill. Where `GHOST_ENGINE_LEDGER_RECORD` names a file, every
 * transaction the flows sent is written to it, and where
 * `GHOST_ENGINE_NOTES_RECORD` names one, every note a wallet found: whose it
 * is, of what, how much, where in the pool's tree, its commitment, the
 * transaction that made it, and whether it is an order paid back. Where
 * `GHOST_ENGINE_FATES_RECORD` names one, every order with what became of it:
 * the transaction that paid it and where its notes are, and what its maker
 * kept of it, from which anybody makes its tags again. Where
 * `GHOST_ENGINE_REFUSED_RECORD` names one, the two ways out that were
 * refused: the error the node named, whether the pool's prover had made a
 * proof for it, and the instruction as it was handed to the node.
 */
import { appendFileSync } from 'node:fs';
import { decodeSplAssetCounter, decodeSplAssetRegistry } from '@heliuslabs/spr/interface';
import { getSplAssetCounterAddress, getSplAssetRegistryAddress } from '@heliuslabs/spr/addresses';
import { AssetRegistry, type IndexedShieldedTransaction, SOL_MINT, Wallet, decryptTransactions } from '@heliuslabs/spr/transaction';
import { type Address, getAddressDecoder, getAddressEncoder } from '@solana/kit';
import { afterAll, describe, expect, it } from 'vitest';
import { type Bought, type BoughtWithNote, type EngineWallet, type KeptTerms, type Launched, type MarketNote, type Sold, type TakenOut, reviewOrder, FlowError, HISTORY_PAGE, askForFees, buy, buyWithNote, land, launch, launchCost, limitWithTolerance, openMarket, paid, sell, takeOut, whatBecame } from '../shared/src/ghost-engine/flows.js';
import { COMPUTE_UNITS } from '../shared/src/ghost-engine/instructions.js';
import { MINT_BYTES, POOL, anybodyMayAddATokenToThePool, launchMintInstructions, poolAccountAddress, poolAccountInstruction, poolConfigAddress, readLaunchMint } from '../shared/src/ghost-engine/mint.js';
import { shieldedTransactions } from '../shared/src/ghost-engine/notes.js';
import { marketAddress, termsBytes } from '../shared/src/ghost-engine/order.js';
import { type Fill, type MarketState, type Phase, START_VALUATION, SUPPLY, fill, openingState, quoteOfView, roundedDown, valuationOf } from '../shared/src/ghost-engine/profile.js';
import { drawMintSeed } from '../shared/src/ghost-engine/draw.js';
import { NOTE_OF_THE_DEFAULT_RING, TOKEN_IN_THE_OPEN, type WayOut, asTheNodeWritesIt, noteOfTheDefaultRing, ownTokenAccount, poolTokenAccount, tokenInTheOpen } from './ghost-engine-exits.js';
import { listedOn } from './ghost-engine-listed.js';
import { RUN } from './ghost-engine-run.js';
import { LEAST_FEE, STAND_IN_PROVER, type Stand, standUp } from './ghost-engine-stand.js';

const LEDGER: string | undefined = process.env['GHOST_ENGINE_OPEN_LEDGER'] || undefined;
const SERVICE: string | undefined = process.env['GHOST_ENGINE_SERVICE'] || undefined;
const RELATION: string | undefined = process.env['GHOST_ENGINE_RELATION'] || undefined;
const REFUND: string | undefined = process.env['GHOST_ENGINE_REFUND'] || undefined;
const HOME: string | undefined = process.env['GHOST_ENGINE_LAUNCH_HOME'] || undefined;
const PROVER: string | undefined = process.env['GHOST_ENGINE_PROVER'] || undefined;
const ALL = Boolean(RUN && LEDGER && SERVICE && RELATION && REFUND && HOME && PROVER);
const NOT_ALL = 'the run, a validator started from it whose pool lets anybody add a token, the service built from it, a copy of each of its two relations, a folder for the service and the pool\'s prover are not all named';

const NOTES: string | undefined = process.env['GHOST_ENGINE_NOTES_RECORD'] || undefined;
const FATES: string | undefined = process.env['GHOST_ENGINE_FATES_RECORD'] || undefined;
const REFUSED: string | undefined = process.env['GHOST_ENGINE_REFUSED_RECORD'] || undefined;
/** Writes down the notes a wallet found, for whoever looks at the ledger afterwards. */
const found = (who: string, notes: readonly MarketNote[]): void => {
  if (NOTES) for (const note of notes) appendFileSync(NOTES, `${who}\t${note.asset}\t${note.amount}\t${note.leaf}\t${note.hash}\t${note.slot}\t${note.signature}\t${note.paidBack ? 'back' : 'paid'}\n`);
};

const SOL = 1_000_000_000n;
/** For how many slots the order that is left alone is good: long enough for the service to look at it while it is, short enough to wait for. */
const SHORT_LIFE = 60n;
/** How the service of this file shows a market: in steps of so many slots, rounded down to so many digits. */
const STEP_SLOTS = 8;
const DIGITS = 3;
const BPS = 400n;
const amountOf = (tokenAccount: Uint8Array | undefined): bigint => (tokenAccount && tokenAccount.length === 165 ? new DataView(tokenAccount.buffer, tokenAccount.byteOffset).getBigUint64(64, true) : -1n);

describe.skipIf(!ALL)('a launch from nothing, a purchase and a creator\'s fees, on a ledger', () => {
  let stand: Stand | undefined;
  let launched: Launched | undefined;
  /** Where the launch profile says the market of the first launch stands. */
  let state: MarketState = openingState();
  const count = { launches: 0, orders: 0, fills: 0, left: 0, claims: 0, paidBack: 0, sales: 0, sold: 0, refused: 0, exits: 0, changed: 0, found: 0, foundNothing: 0, tried: 0, inside: 0, insideFilled: 0, fates: 0, keptIn: 0 };
  /** The order the service leaves alone, and later pays back. */
  let leftAlone: Bought | undefined;
  /** The sale that got through. */
  let sale: Sold | undefined;
  /** Every order that was made, as its maker keeps it: its terms, and the commitment of its note. */
  const kept: { readonly name: string; readonly who: string; readonly slot: bigint; readonly order: KeptTerms }[] = [];
  const keep = (name: string, who: string, made: Pick<Bought | Sold | BoughtWithNote, 'terms' | 'orderNote' | 'slot'>): KeptTerms => {
    const order = { terms: made.terms, note: made.orderNote };
    kept.push({ name, who, slot: made.slot, order });
    return order;
  };
  /** The transactions of her own the first buyer has to name to read her notes: her orders made of notes, and what she took out. */
  const ownOfBob: string[] = [];
  /** The lamports that left the pool: first half of what the sale brought, then the rest. */
  const exits: TakenOut[] = [];
  /** Addresses nobody holds a key for and that hold nothing: 32 bytes of one value each. */
  const encode = getAddressEncoder();
  const [EMPTY, OTHER, THIEF] = [0x60, 0x61, 0x62].map((value) => getAddressDecoder().decode(new Uint8Array(32).fill(value))) as [Address, Address, Address];
  /** A number as the ledger writes one: eight bytes, the lowest first. */
  const u64 = (value: bigint): Uint8Array => {
    const out = new Uint8Array(8);
    new DataView(out.buffer).setBigUint64(0, value, true);
    return out;
  };
  /** Other bytes in the one place that holds these. Where there is no such place, or more than one, it is said. */
  const replaced = (bytes: Uint8Array, was: ArrayLike<number>, now: ArrayLike<number>): Uint8Array => {
    const at: number[] = [];
    for (let i = 0; i + was.length <= bytes.length; i += 1) if (Array.prototype.every.call(was, (byte: number, j: number) => bytes[i + j] === byte)) at.push(i);
    if (at.length !== 1 || was.length !== now.length) throw new Error(`the bytes that were to be changed stand in ${at.length} places of the transaction, not in one`);
    const out = Uint8Array.from(bytes);
    out.set(Array.from(now), at[0]);
    return out;
  };
  /**
   * Takes lamports out for a wallet, writes the transaction down, and holds what the ledger says against it: one
   * instruction, within the units it asked for; the address got what left the pool, to the lamport; and the wallet
   * paid the fee of the transaction and what the pool takes for a transaction of a ring.
   */
  const takenOut = async (s: Stand, name: string, wallet: EngineWallet, note: MarketNote, lamports: bigint, to: Address): Promise<TakenOut> => {
    const before = await s.ledger.balance(wallet.address);
    const held = await s.ledger.balance(to);
    const sentBefore = s.sent();
    const done = await takeOut(wallet, s.ledger, s.config, note, lamports, to, {}, s.spend()).catch((error: unknown) => {
      throw new Error(`the lamports did not get out: ${error instanceof FlowError ? `${error.code} at ${error.step}: ${error.message} What was said: ${error.said || 'nothing more'}` : String(error)}`);
    });
    await s.seen(name, done.signature);
    exits.push(done);
    count.exits += 1;
    const sent = await s.transaction(done.signature);
    expect([sent.instructions, s.sent()], name).toEqual([1, sentBefore + 1]);
    expect(sent.unitsConsumed, name).toBeLessThan(BigInt(COMPUTE_UNITS.exit));
    const cost = sent.fee + 5_000n;
    const after = await s.ledger.balance(wallet.address);
    if (to === wallet.address) expect(after, name).toBe(before + lamports - cost);
    else expect([after, await s.ledger.balance(to)], name).toEqual([before - cost, held + lamports]);
    facts.exitUnits.push(sent.unitsConsumed);
    facts.exitCost.push(cost);
    facts.out.push(lamports);
    return done;
  };
  const facts = { cost: 0n, tokenUnits: 0n, marketUnits: 0n, openingUnits: 0n, saleUnits: 0n, saleBytes: 0, saleCost: 0n, sold: 0n, got: 0n, failedWith: '', exitUnits: [] as bigint[], exitCost: [] as bigint[], out: [] as bigint[], changedSaid: [] as string[], soldWhole: 0n, gotWhole: 0n, fees: 0n, soldAgain: 0n, gotAgain: 0n, spentInside: 0n, restInside: 0n, boughtInside: 0n, insideUnits: 0n, insideCost: 0n, filledOrders: 0, paidBackOrders: 0, triedOut: 0n, triedAway: 0n, keptInSaid: [] as string[], keptInProved: 0 };
  /**
   * Hands a way out of the engine's ring to the node as a wallet would, and holds the answer: the node tried the
   * transaction, the engine's program failed it with the error that is expected, and the pool's program failed
   * nothing: it was not asked. Nothing was sent, and it cost nothing.
   */
  const refusedByTheEngine = async (s: Stand, name: string, wallet: EngineWallet, way: WayOut, code: number): Promise<void> => {
    const lamports = await s.ledger.balance(wallet.address);
    const sentBefore = s.sent();
    const answer = await land(wallet, s.ledger, 'exit', way.instructions, 400_000, {}).then(() => null, (error: unknown) => error);
    expect(answer, `${name}: a transaction that would take a token out of the engine's ring must not get through`).toBeInstanceOf(FlowError);
    const why = answer as FlowError;
    expect([why.code, why.step], why.said).toEqual(['NOT_SENT', 'exit']);
    expect(why.said, name).toContain(`Program ${s.program} failed: ${asTheNodeWritesIt(code)}`);
    expect(why.said, name).not.toContain(`Program ${POOL} failed`);
    expect([await s.ledger.balance(wallet.address), s.sent()], name).toEqual([lamports, sentBefore]);
    facts.keptInSaid.push(asTheNodeWritesIt(code));
    if (way.proved) facts.keptInProved += 1;
    if (REFUSED) appendFileSync(REFUSED, `${name}\t${code}\t${way.proved ? 'proved' : 'not proved'}\t${Buffer.from(way.door.data ?? new Uint8Array()).toString('hex')}\t${way.said.replace(/\s+/g, ' ').slice(0, 600)}\n`);
    count.keptIn += 1;
  };
  /** How far this file has come. Each step needs the one before it: one that did not get through fails the rest at once. */
  let reached = 0;
  const cameAfter = (step: number): Stand => {
    expect(reached, 'an earlier step of this file did not get through').toBe(step);
    if (!stand) throw new Error('the stand is not up');
    return stand;
  };
  const viewOf = (of: MarketState): { phase: Phase; valuation: bigint } => ({ phase: of.phase, valuation: roundedDown(valuationOf(of), DIGITS) });
  /** Asks this site for a market until it shows what is waited for, or a minute has passed: the site keeps an answer for a moment. */
  const shown = async (s: Stand, mint: Address, until: (valuation: bigint | null) => boolean): Promise<bigint | null> => {
    let last: bigint | null = null;
    for (let i = 0; i < 120; i++) {
      const market = await s.site.market(mint);
      last = market.shown ? market.valuation : null;
      if (until(last)) return last;
      await new Promise((resolve) => setTimeout(resolve, 500));
    }
    return last;
  };

  afterAll(async () => {
    await stand?.stop();
  });

  it('stands on a ledger whose pool lets anybody add a token, with the service beside it and this site in front', async () => {
    expect(reached).toBe(0);
    // Five people use this site here, all from this machine: Alice, Bob, Carol, a stranger, and the one who launches
    // the second token. Between them they tell the service an address or ask it for fees nine times, the seventh
    // time when Bob sells again; this site takes six such requests a minute from one visitor. Counted as one
    // visitor, they would be refused that sale wherever the machine is fast enough to get there within a minute of
    // the launch. The stand counts them as the five they are.
    stand = await standUp({ run: RUN ?? '', ledger: LEDGER ?? '', service: SERVICE ?? '', relation: RELATION ?? '', refund: REFUND ?? '', home: HOME ?? '', stepSlots: STEP_SLOTS, digits: DIGITS, record: process.env['GHOST_ENGINE_LEDGER_RECORD'] || undefined, prover: PROVER, people: 5 });
    const config = await stand.data(await poolConfigAddress());
    expect(config && anybodyMayAddATokenToThePool(config)).toBe(true);
    // The pool of the run has numbered three tokens: the next one it takes in gets the number 5.
    expect(decodeSplAssetCounter((await stand.data(await getSplAssetCounterAddress())) ?? new Uint8Array()).nextId).toBe(5n);
    const status = await stand.operator.status();
    expect([status.markets, status.open, status.orders]).toEqual([0n, 0n, 0n]);
    reached = 1;
  }, 300_000);

  it('launches a token from nothing: three transactions of a wallet the run gave no market, and the market is open at 30 SOL', async () => {
    const s = cameAfter(1);
    const creator = s.wallet('alice', 'own');
    const before = await s.ledger.balance(creator.address);
    const steps: string[] = [];
    launched = await launch(creator, s.ledger, s.site, s.config, { name: 'Launchpad Flow', symbol: 'LFLOW', link: 'https://example.org/lflow', bps: Number(BPS) as 400 }, { progress: (step, at) => steps.push(`${step} ${at}`) });
    expect(steps).toEqual(['token begun', 'token done', 'market begun', 'market done', 'address begun', 'address done', 'opening begun', 'opening done']);
    expect(launched.registered).toBe(true);
    for (const name of ['token', 'market', 'opening'] as const) await s.seen(name, launched.signatures[name]);
    // The mint: the whole supply, six decimals, nobody able to freeze, and nobody able to mint any more.
    expect(readLaunchMint((await s.data(launched.mint)) ?? new Uint8Array())).toEqual({ ready: true, authority: null });
    // The whole supply is in the pool's own account for the token, which this launch created; the creator kept none.
    const vault = await s.data(await poolAccountAddress(launched.mint));
    expect(amountOf(vault)).toBe(SUPPLY);
    const creatorsOwn = (await s.transaction(launched.signatures.token)).instructions;
    expect(creatorsOwn).toBe(5);
    // The pool numbered the token: the first it was asked to take in after the three the ledger starts with.
    const entry = decodeSplAssetRegistry((await s.data(await getSplAssetRegistryAddress(launched.mint))) ?? new Uint8Array());
    expect([entry.mint, entry.assetId]).toEqual([launched.mint, 5n]);
    expect(decodeSplAssetCounter((await s.data(await getSplAssetCounterAddress())) ?? new Uint8Array()).nextId).toBe(6n);
    // The market: its account, and what the public is shown of it.
    expect((await s.data(launched.market))?.length).toBe(1008);
    expect(await shown(s, launched.mint, (v) => v !== null)).toBe(START_VALUATION);
    const status = await s.operator.status();
    expect([status.markets, status.open]).toEqual([1n, 1n]);
    // What it took: the units of each transaction, of those it asked for, and what it cost its creator.
    const [token, market, opening] = [await s.transaction(launched.signatures.token), await s.transaction(launched.signatures.market), await s.transaction(launched.signatures.opening)];
    expect([token.instructions, market.instructions, opening.instructions]).toEqual([5, 2, 1]);
    // Each got through on what it asked for. How much room it had is said at the end, not required here: what an
    // instruction takes varies with the addresses it derives.
    expect(token.unitsConsumed).toBeLessThan(BigInt(COMPUTE_UNITS.mint + COMPUTE_UNITS.poolAccount));
    expect(market.unitsConsumed).toBeLessThan(BigInt(COMPUTE_UNITS.createMarket + COMPUTE_UNITS.deposit));
    expect(opening.unitsConsumed).toBeLessThan(BigInt(COMPUTE_UNITS.opening));
    const cost = before - (await s.ledger.balance(creator.address));
    expect(cost).toBeLessThanOrEqual(await launchCost(s.ledger));
    expect(cost).toBeGreaterThan((await launchCost(s.ledger)) - 100_000n);
    Object.assign(facts, { cost, tokenUnits: token.unitsConsumed, marketUnits: market.unitsConsumed, openingUnits: opening.unitsConsumed });
    count.launches += 1;
    state = openingState();
    reached = 2;
  }, 600_000);

  /** A purchase through the flow, then a turn of the service, which fills it; then the buyer reads what she was paid. */
  const purchase = async (s: Stand, wallet: EngineWallet, who: string, name: string, lamports: bigint): Promise<Bought> => {
    const done = await order(s, wallet, name, lamports);
    if (!launched || !done.filled) return done.bought;
    // What the market paid her since her order landed: one transaction of the market, and in it one note of hers,
    // of the launched token, for what this repository computes the fill to give. She gets no lamports back.
    const got = await paid(wallet, s.ledger, s.config, launched.mint, { sinceSlot: done.bought.slot });
    expect(got.notes.map((note) => [note.asset, note.amount, note.ring, note.spent])).toEqual([[launched.mint, done.filled.out, s.program, false]]);
    expect([got.tokens, got.lamports, got.number, got.transactions, got.more]).toEqual([done.filled.out, done.filled.change, 5n, 1, false]);
    expect(done.filled.change).toBe(0n);
    // The note is of the transaction that filled the order, and it came after the order.
    expect(got.notes[0]?.slot).toBeGreaterThan(done.bought.slot);
    found(who, got.notes);
    count.found += got.notes.length;
    count.tried += got.tried;
    return done.bought;
  };
  const order = async (s: Stand, wallet: EngineWallet, name: string, lamports: bigint): Promise<{ readonly bought: Bought; readonly filled: Fill | null }> => {
    if (!launched) throw new Error('nothing was launched');
    // What this site says the purchase would get is what this repository computes from what is shown.
    const view = viewOf(state);
    expect(await shown(s, launched.mint, (v) => v === view.valuation)).toBe(view.valuation);
    const own = quoteOfView(view, BPS, 'buy', lamports, LEAST_FEE);
    expect(own.quoted).toBe(true);
    const done = await buy(wallet, s.ledger, s.site, s.config, launched.mint, lamports, { approved: reviewOrder(launched.mint, 'buy', lamports, await s.site.quote(launched.mint, 'buy', lamports), await s.ledger.slot(), 300, 750n) });
    await s.seen(name, done.signature);
    keep(name, name.slice('order_of_'.length), done);
    count.orders += 1;
    if (!own.quoted) return { bought: done, filled: null };
    expect(done.estimate).toEqual(own);
    expect(done.terms.limit).toBe(limitWithTolerance('buy', own.price, 300));
    expect(done.terms.pay).toBe(wallet.shielded);
    // The fill is made from the market as it is, and the limit is far enough from the estimate for it.
    const filled = fill(state, BPS, 'buy', lamports, done.terms.limit);
    expect(filled, 'the true price is within the limit').not.toBeNull();
    if (!filled) return { bought: done, filled: null };
    const turn = await s.operator.work();
    expect(turn, 'what the service said of its turn').toMatch(/(^| )delivered=fill-/);
    count.fills += 1;
    state = filled.next;
    expect(await shown(s, launched.mint, (v) => v !== view.valuation)).toBe(viewOf(state).valuation);
    return { bought: done, filled };
  };

  it('fills the purchase of a wallet of this site\'s own kind: the limit is the estimate and a tolerance', async () => {
    const s = cameAfter(2);
    await purchase(s, s.wallet('bob', 'own'), 'bob', 'order_of_bob', 2n * SOL);
    if (!launched) return;
    // Nobody else finds anything in the same transactions: not a wallet that will buy next, not the market's
    // creator, whose fees are owed and not paid yet. They read the market's whole history: its creation, its
    // opening and the fill.
    for (const who of ['carol', 'alice', 'stranger']) {
      const other = await paid(s.wallet(who, 'own'), s.ledger, s.config, launched.mint);
      expect([other.notes.length, other.tokens, other.lamports, other.number, other.transactions, other.more], who).toEqual([0, 0n, 0n, 5n, 3, false]);
      expect(other.tried, who).toBeGreaterThan(0);
      count.foundNothing += 1;
    }
    reached = 3;
  }, 600_000);

  it('fills the purchase of a wallet that holds only what a wallet extension gives a page: keys derived from one signature', async () => {
    const s = cameAfter(3);
    const carol = s.wallet('carol', 'extension');
    // The same person either way: the keys derived from her wallet's signature are the keys of her shielded keypair.
    expect(carol.shielded.toBytes()).toEqual(s.wallet('carol', 'own').shielded.toBytes());
    await purchase(s, carol, 'carol', 'order_of_carol', SOL / 2n);
    expect(valuationOf(state)).toBeGreaterThan(START_VALUATION);
    if (!launched) return;
    // Her keys read the same, whichever way they were made: what her wallet of this site's own kind finds is the note
    // her extension's keys found.
    const same = await paid(s.wallet('carol', 'own'), s.ledger, s.config, launched.mint);
    const hers = await paid(carol, s.ledger, s.config, launched.mint);
    expect(same.notes).toEqual(hers.notes);
    expect(hers.notes.length).toBe(1);
    reached = 4;
  }, 600_000);

  it('leaves an order alone whose limit the market\'s true price is above: filled at the true price, or not at all', async () => {
    const s = cameAfter(4);
    if (!launched) return;
    const view = viewOf(state);
    const lamports = SOL;
    const own = quoteOfView(view, BPS, 'buy', lamports, LEAST_FEE);
    expect(own.quoted).toBe(true);
    if (!own.quoted) return;
    // What is shown is rounded down, so the estimate is below the market's true price: an order with no tolerance names a limit the fill is above.
    expect(valuationOf(state)).toBeGreaterThan(view.valuation);
    expect(fill(state, BPS, 'buy', lamports, own.price)).toBeNull();
    const done = await buy(s.wallet('stranger', 'own'), s.ledger, s.site, s.config, launched.mint, lamports, { approved: reviewOrder(launched.mint, 'buy', lamports, await s.site.quote(launched.mint, 'buy', lamports), await s.ledger.slot(), 0, SHORT_LIFE) });
    leftAlone = done;
    await s.seen('order_left_alone', done.signature);
    const waits = keep('order_left_alone', 'stranger', done);
    count.orders += 1;
    expect(done.terms.limit).toBe(own.price);
    const turn = await s.operator.work();
    expect(turn, 'what the service said of its turn').not.toMatch(/delivered=/);
    // (The service looked at it while it was good: an order whose last slot has passed is not left alone.)
    expect(await s.ledger.slot()).toBeLessThanOrEqual(done.terms.lastSlot);
    // Nothing paid it, and it can still be filled: it is waiting.
    expect((await whatBecame(s.ledger, s.config, launched.mint, [waits])).fates).toEqual([{ state: 'waiting' }]);
    count.left += 1;
    const status = await s.operator.status();
    expect([status.markets, status.open, status.orders]).toEqual([1n, 1n, 1n]);
    // An order that was left alone was paid nothing: its maker finds nothing, in all of the market's history.
    const nothing = await paid(s.wallet('stranger', 'own'), s.ledger, s.config, launched.mint);
    expect([nothing.notes.length, nothing.tokens, nothing.lamports, nothing.transactions]).toEqual([0, 0n, 0n, 4]);
    count.foundNothing += 1;
    // The price does not move: nothing was filled.
    await new Promise((resolve) => setTimeout(resolve, 400 * (STEP_SLOTS + 2) + 2_500));
    expect(await shown(s, launched.mint, () => true)).toBe(view.valuation);
    reached = 5;
  }, 600_000);

  it('pays the creator her share of the fees when she asks for it through this site', async () => {
    const s = cameAfter(5);
    if (!launched) return;
    // The launch gave the service her address; asking gives it again, which changes nothing.
    expect(await askForFees(s.wallet('alice', 'own'), s.site, launched.mint)).toEqual({ registered: true, asked: 'queued' });
    const turn = await s.operator.work();
    expect(turn, 'what the service said of its turn').toMatch(/(^| )delivered=claim-[0-9a-f]+-creator-/);
    count.claims += 1;
    expect(state.creator).toBeGreaterThan(0n);
    // She finds her fees: one note of lamports, for what this repository computes the two fills to owe her, in the
    // newest transaction of the market. She holds none of her own token.
    const alice = s.wallet('alice', 'own');
    const fees = await paid(alice, s.ledger, s.config, launched.mint);
    expect(fees.notes.map((note) => [note.asset, note.amount, note.ring, note.spent])).toEqual([[SOL_MINT, state.creator, s.program, false]]);
    expect([fees.tokens, fees.lamports, fees.transactions, fees.more]).toEqual([0n, state.creator, 5, false]);
    found('alice', fees.notes);
    count.found += fees.notes.length;
    // The buyers still hold what they bought: nothing the market did since spent it.
    for (const who of ['bob', 'carol']) {
      const held = await paid(s.wallet(who, 'own'), s.ledger, s.config, launched.mint);
      expect([held.notes.length, held.notes.every((note) => !note.spent && note.asset === launched?.mint), held.lamports], who).toEqual([1, true, 0n]);
    }
    // Left as the ring made them, the same transactions hold nothing for anybody: an output of this ring names its
    // recipient neither by its tag nor by a key. The pool's SDK is handed them as they are.
    const market = await marketAddress(s.config.program, launched.mint, s.config.service.viewingPublicKey.toBytes());
    const asTheyAre: IndexedShieldedTransaction[] = [];
    for (const entry of [...(await s.ledger.history(market.account, HISTORY_PAGE))].reverse()) {
      const transaction = await s.ledger.transaction(entry.signature);
      if (transaction) asTheyAre.push(...shieldedTransactions(transaction, POOL));
    }
    // An opening, two fills and a payment of fees: four transacts of the pool, each called by the engine's program.
    expect(asTheyAre.map((one) => one.ringProgramId)).toEqual([s.program, s.program, s.program, s.program]);
    for (const who of ['alice', 'bob', 'carol']) {
      const keys = s.wallet(who, 'own').keys;
      if (!keys) throw new Error('the stand\'s wallets hold their keys');
      const wallet = new Wallet({ identity: keys.address(), registry: new AssetRegistry([[5n, launched.mint]]) });
      const report = await decryptTransactions({ wallet, keys, transactions: asTheyAre });
      expect([wallet.utxos().length, report.storedUtxos], who).toEqual([0, 0]);
    }
    reached = 6;
  }, 600_000);

  it('pays back the order nobody filled when its last slot has passed: the service does, by itself, and its maker finds the note', async () => {
    const s = cameAfter(6);
    if (!launched || !leftAlone) return;
    // The last slot of the order passes. Nobody can fill it any more.
    for (let waited = 0; (await s.ledger.slot()) <= leftAlone.terms.lastSlot; waited++) {
      if (waited > 600) throw new Error('the last slot of the order did not pass');
      await new Promise((resolve) => setTimeout(resolve, 400));
    }
    // It has lapsed: nothing paid it, and nothing can fill it now.
    const lapsed = kept.find((one) => one.name === 'order_left_alone');
    if (!lapsed) throw new Error('the order that was left alone was not kept');
    expect((await whatBecame(s.ledger, s.config, launched.mint, [lapsed.order])).fates).toEqual([{ state: 'lapsed' }]);
    // The service has nothing to pay and nothing to fill: its turn pays the order back, through the refund door.
    const turn = await s.operator.work();
    expect(turn, 'what the service said of its turn').toMatch(/(^| )delivered=refund-\d+-s\d+$/);
    count.paidBack += 1;
    const status = await s.operator.status();
    expect([status.markets, status.open, status.orders]).toEqual([1n, 1n, 0n]);
    // Its maker finds it: one note of lamports, all the order held, and it says that it is an order paid back.
    const back = await paid(s.wallet('stranger', 'own'), s.ledger, s.config, launched.mint);
    expect(back.notes.map((note) => [note.asset, note.amount, note.ring, note.spent, note.paidBack])).toEqual([[SOL_MINT, leftAlone.lamports, s.program, false, true]]);
    expect([back.tokens, back.lamports, back.transactions, back.more]).toEqual([0n, leftAlone.lamports, 6, false]);
    found('stranger', back.notes);
    count.found += back.notes.length;
    // Nobody else was paid by it, and what the others hold is no order paid back.
    for (const who of ['alice', 'bob', 'carol']) {
      const held = await paid(s.wallet(who, 'own'), s.ledger, s.config, launched.mint);
      expect([held.notes.length, held.notes.some((note) => note.paidBack)], who).toEqual([1, false]);
    }
    // A turn after it finds nothing to do: the order is paid back once.
    expect(await s.operator.work(), 'what the service said of its next turn').toBe('idle');
    // The price does not move: an order paid back is no trade.
    await new Promise((resolve) => setTimeout(resolve, 400 * (STEP_SLOTS + 2) + 2_500));
    expect(await shown(s, launched.mint, () => true)).toBe(viewOf(state).valuation);
    reached = 7;
  }, 600_000);

  it('sells half of what a buyer bought: an order made of her note, stated and signed here and proved by the pool\'s prover; the service fills it, and she finds the SOL', async () => {
    const s = cameAfter(7);
    if (!launched) return;
    const bob = s.wallet('bob', 'own');
    // What she holds: the one note her purchase bought.
    const before = await paid(bob, s.ledger, s.config, launched.mint);
    expect(before.notes.map((note) => [note.asset, note.spent, note.ring])).toEqual([[launched.mint, false, s.program]]);
    const note = before.notes[0];
    if (!note) return;
    const amount = note.amount / 2n;
    // What this site says the sale would get is what this repository computes from what is shown.
    const view = viewOf(state);
    expect(await shown(s, launched.mint, (v) => v === view.valuation)).toBe(view.valuation);
    const own = quoteOfView(view, BPS, 'sell', amount, LEAST_FEE);
    expect(own.quoted).toBe(true);
    if (!own.quoted) return;
    const lamports = await s.ledger.balance(bob.address);
    // Where it does not get through, what was said is said here: the words of the pool's SDK, or of the prover.
    const done = await sell(bob, s.ledger, s.site, s.config, launched.mint, note, amount, { approved: reviewOrder(launched.mint, 'sell', amount, await s.site.quote(launched.mint, 'sell', amount), await s.ledger.slot(), 300, 750n) }, s.spend()).catch((error: unknown) => {
      throw new Error(`the sale did not get through: ${error instanceof FlowError ? `${error.code} at ${error.step}: ${error.message} What was said: ${error.said || 'nothing more'}` : String(error)}`);
    });
    await s.seen('sale_of_bob', done.signature);
    keep('sale_of_bob', 'bob', done);
    ownOfBob.push(done.signature);
    sale = done;
    count.sales += 1;
    expect(done.estimate).toEqual(own);
    expect([done.terms.side, done.terms.limit, Buffer.from(done.terms.pay.toBytes()).toString('hex'), done.amount, done.rest]).toEqual(['sell', limitWithTolerance('sell', own.price, 300), Buffer.from(bob.shielded.toBytes()).toString('hex'), amount, note.amount - amount]);
    // One instruction, and it got through on what it asked for. It cost her wallet the fee of its transaction and
    // what the pool takes for a transaction of a ring, and no token moved on the ledger: the note never left the pool.
    const sent = await s.transaction(done.signature);
    expect(sent.instructions).toBe(1);
    expect(sent.unitsConsumed).toBeLessThan(BigInt(COMPUTE_UNITS.ownNotes));
    const cost = lamports - (await s.ledger.balance(bob.address));
    expect(cost).toBe(sent.fee + 5_000n);
    Object.assign(facts, { saleUnits: sent.unitsConsumed, saleCost: cost, sold: amount });
    // The market's history does not hold the sale: read by the market alone, her note still looks unspent.
    const untold = await paid(bob, s.ledger, s.config, launched.mint);
    expect(untold.notes.map((one) => [one.amount, one.spent])).toEqual([[note.amount, false]]);
    // Told which transaction was hers, she finds the note spent, and the rest hers again, made by that transaction.
    const told = await paid(bob, s.ledger, s.config, launched.mint, { own: [done.signature] });
    expect(told.notes.map((one) => [one.asset, one.amount, one.spent, one.signature === done.signature, one.paidBack])).toEqual([[launched.mint, note.amount, true, false, false], [launched.mint, note.amount - amount, false, true, false]]);
    expect([told.tokens, told.lamports, told.transactions]).toEqual([note.amount - amount, 0n, before.transactions + 1]);
    // Nobody else finds anything in it: not the creator, not another buyer.
    for (const who of ['alice', 'carol']) {
      const other = await paid(s.wallet(who, 'own'), s.ledger, s.config, launched.mint, { own: [done.signature] });
      expect(other.notes.some((one) => one.signature === done.signature), who).toBe(false);
    }
    // The service fills it, at the market's true price, which the limit allows; and the price moves down.
    const filled = fill(state, BPS, 'sell', amount, done.terms.limit);
    expect(filled, 'the true price is within the limit').not.toBeNull();
    if (!filled) return;
    const turn = await s.operator.work();
    expect(turn, 'what the service said of its turn').toMatch(/(^| )delivered=fill-/);
    count.sold += 1;
    state = filled.next;
    expect(await shown(s, launched.mint, (v) => v !== view.valuation)).toBe(viewOf(state).valuation);
    expect(viewOf(state).valuation).toBeLessThan(view.valuation);
    // She finds the SOL: one more note, of lamports, for what this repository computes the fill to give.
    const after = await paid(bob, s.ledger, s.config, launched.mint, { own: [done.signature] });
    expect(after.notes.map((one) => [one.asset, one.amount, one.spent, one.paidBack])).toEqual([[launched.mint, note.amount, true, false], [launched.mint, note.amount - amount, false, false], [SOL_MINT, filled.out, false, false]]);
    expect([after.tokens, after.lamports]).toEqual([note.amount - amount, filled.out]);
    expect(after.notes[2]?.slot).toBeGreaterThan(done.slot);
    Object.assign(facts, { got: filled.out });
    found('bob', after.notes.slice(1));
    count.found += 2;
    const status = await s.operator.status();
    expect([status.markets, status.open, status.orders, status.unread]).toEqual([1n, 1n, 0n, 0n]);
    reached = 8;
  }, 600_000);

  it('gets nothing through with anything else where the proof goes: the pool\'s program fails a sale that carries the proof with one bit turned, nothing is sent, and the note is still hers', async () => {
    const s = cameAfter(8);
    if (!launched || !sale) return;
    const bob = s.wallet('bob', 'own');
    const made = sale.signature;
    // What she holds now: the rest of the note she sold from.
    const held = await paid(bob, s.ledger, s.config, launched.mint, { own: [made] });
    const rest = held.notes.find((note) => note.asset === launched?.mint && !note.spent);
    expect(rest?.amount).toBe(sale.rest);
    const asSheDoes = bob.prove;
    if (!rest || !asSheDoes) throw new Error('the rest of the note, or what her wallet has a proof made with, is not there');
    // Her wallet has the proof made as it should, and hands on another: the last bit of its first part is turned.
    let asked = 0;
    const other: EngineWallet = {
      ...bob,
      prove: async (assembled) => {
        const proof = await asSheDoes(assembled);
        asked += 1;
        const a = Uint8Array.from(proof.a);
        a[31] = (a[31] ?? 0) ^ 1;
        return { ...proof, a } as never;
      },
    };
    const lamports = await s.ledger.balance(bob.address);
    const sentBefore = s.sent();
    const answer = await sell(other, s.ledger, s.site, s.config, launched.mint, rest, rest.amount, { approved: reviewOrder(launched.mint, 'sell', rest.amount, await s.site.quote(launched.mint, 'sell', rest.amount), await s.ledger.slot(), 300, 750n) }, s.spend()).then(() => null, (error: unknown) => error);
    expect(answer, 'a sale that carries something else than its proof must not get through').toBeInstanceOf(FlowError);
    const why = answer as FlowError;
    // The node runs a transaction before it sends it on. The pool's program failed this one there: it was not sent.
    expect([why.code, why.step, asked], why.said).toEqual(['NOT_SENT', 'order', 1]);
    const failed = `Program ${POOL} failed: `;
    expect(why.said).toContain(failed);
    Object.assign(facts, { failedWith: (why.said.split(' | ').find((part) => part.startsWith(failed)) ?? '').slice(failed.length) });
    // It cost her nothing, the ledger holds nothing of it, and the rest is still hers: unspent, and the service has no order.
    expect([await s.ledger.balance(bob.address), s.sent()]).toEqual([lamports, sentBefore]);
    const still = await paid(bob, s.ledger, s.config, launched.mint, { own: [made] });
    expect(still.notes.map((note) => [note.asset, note.amount, note.spent])).toEqual(held.notes.map((note) => [note.asset, note.amount, note.spent]));
    const status = await s.operator.status();
    expect([status.orders, status.unread]).toEqual([0n, 0n]);
    count.refused += 1;
    reached = 9;
  }, 600_000);

  it('takes half of what the sale brought out of the pool, to the seller\'s own address: one transaction that she alone signs; the lamports are hers on the ledger, and the rest is a note of hers again', async () => {
    const s = cameAfter(9);
    if (!launched || !sale) return;
    const bob = s.wallet('bob', 'own');
    const held = await paid(bob, s.ledger, s.config, launched.mint, { own: [sale.signature] });
    const brought = held.notes.find((note) => note.asset !== launched?.mint && !note.spent);
    if (!brought) throw new Error('what the sale brought is not among her notes');
    expect([brought.asset, brought.amount]).toEqual([SOL_MINT, facts.got]);
    const lamports = brought.amount / 2n;
    const done = await takenOut(s, 'exit_of_bob', bob, brought, lamports, bob.address);
    expect([done.lamports, done.to, done.rest]).toEqual([lamports, bob.address, brought.amount - lamports]);
    // Told which transactions were hers, she finds the note spent and the rest hers again, made by this one.
    const told = await paid(bob, s.ledger, s.config, launched.mint, { own: [sale.signature, done.signature] });
    expect(told.notes.filter((note) => note.asset === SOL_MINT).map((note) => [note.amount, note.spent, note.signature === done.signature, note.paidBack])).toEqual([[brought.amount, true, false, false], [brought.amount - lamports, false, true, false]]);
    expect(told.lamports).toBe(brought.amount - lamports);
    // Nobody else finds anything in it.
    for (const who of ['alice', 'carol']) {
      const other = await paid(s.wallet(who, 'own'), s.ledger, s.config, launched.mint, { own: [done.signature] });
      expect(other.notes.some((note) => note.signature === done.signature), who).toBe(false);
    }
    const rest = told.notes.find((note) => note.signature === done.signature);
    if (!rest) return;
    found('bob', [rest]);
    count.found += 1;
    reached = 10;
  }, 600_000);

  it('takes the rest out whole, to an address that held nothing: no note is made, and the address holds exactly what left the pool', async () => {
    const s = cameAfter(10);
    const first = exits[0];
    if (!launched || !sale || !first) return;
    const bob = s.wallet('bob', 'own');
    const own = [sale.signature, first.signature];
    const held = await paid(bob, s.ledger, s.config, launched.mint, { own });
    const rest = held.notes.find((note) => note.signature === first.signature);
    if (!rest) throw new Error('the rest of what the sale brought is not among her notes');
    expect([await s.ledger.balance(EMPTY), rest.amount, rest.spent]).toEqual([0n, first.rest, false]);
    const done = await takenOut(s, 'exit_whole_of_bob', bob, rest, rest.amount, EMPTY);
    expect([done.lamports, done.to, done.rest, await s.ledger.balance(EMPTY)]).toEqual([rest.amount, EMPTY, 0n, rest.amount]);
    // Nothing is left of what the sale brought: both notes are spent, and this transaction made none.
    const told = await paid(bob, s.ledger, s.config, launched.mint, { own: [...own, done.signature] });
    expect(told.notes.filter((note) => note.asset === SOL_MINT).map((note) => [note.amount, note.spent])).toEqual([[facts.got, true], [rest.amount, true]]);
    expect([told.lamports, told.notes.some((note) => note.signature === done.signature)]).toEqual([0n, false]);
    reached = 11;
  }, 600_000);

  it('lets nobody who carries the transaction change how many lamports leave or where they go: the pool\'s program fails both, and then the order that was paid back is taken out as it was proved', async () => {
    const s = cameAfter(11);
    if (!launched) return;
    const stranger = s.wallet('stranger', 'own');
    const held = await paid(stranger, s.ledger, s.config, launched.mint);
    const back = held.notes.find((note) => note.paidBack && !note.spent);
    if (!back) throw new Error('the order that was paid back is not among his notes');
    expect([back.asset, back.amount]).toEqual([SOL_MINT, 1_000_000_000n]);
    const half = back.amount / 2n;
    const lamports = await s.ledger.balance(stranger.address);
    const sentBefore = s.sent();
    // Something between the wallet and the ledger that changes the transaction after it was proved, and before it
    // is signed for the ledger: whoever pays for a transaction can do that, and so can the software of a wallet.
    const between = (change: (message: Uint8Array) => Uint8Array): EngineWallet => ({
      ...stranger,
      sign: (unsigned) => stranger.sign({ ...unsigned, messageBytes: change(Uint8Array.from(unsigned.messageBytes)) } as never),
    });
    const said: string[] = [];
    const tries: [string, EngineWallet][] = [
      // One lamport more than was proved: the eight bytes of the amount stand once in the transaction.
      ['one lamport more', between((message) => replaced(message, u64(half), u64(half + 1n)))],
      // Another address than was proved: the address stands once among the accounts of the transaction.
      ['another address', between((message) => replaced(message, encode.encode(OTHER), encode.encode(THIEF)))],
    ];
    for (const [what, wallet] of tries) {
      const answer = await takeOut(wallet, s.ledger, s.config, back, half, OTHER, {}, s.spend()).then(() => null, (error: unknown) => error);
      expect(answer, `${what}: such a transaction must not get through`).toBeInstanceOf(FlowError);
      const why = answer as FlowError;
      // The node ran the transaction before it would send it on, and the pool's program failed it there.
      expect([why.code, why.step], `${what}: ${why.said}`).toEqual(['NOT_SENT', 'exit']);
      const failed = `Program ${POOL} failed: `;
      expect(why.said, what).toContain(failed);
      said.push((why.said.split(' | ').find((part) => part.startsWith(failed)) ?? '').slice(failed.length));
      // Nothing left the pool and nothing was sent: neither address holds a lamport, and the note is still his.
      expect([await s.ledger.balance(stranger.address), await s.ledger.balance(OTHER), await s.ledger.balance(THIEF), s.sent()], what).toEqual([lamports, 0n, 0n, sentBefore]);
      const still = await paid(stranger, s.ledger, s.config, launched.mint);
      expect(still.notes.map((note) => [note.amount, note.spent]), what).toEqual(held.notes.map((note) => [note.amount, note.spent]));
      count.changed += 1;
    }
    Object.assign(facts, { changedSaid: said });
    // As it was proved, it gets through: the whole order, to the wallet it came from.
    const done = await takenOut(s, 'exit_of_the_order_paid_back', stranger, back, back.amount, stranger.address);
    expect([done.lamports, done.rest]).toEqual([back.amount, 0n]);
    const told = await paid(stranger, s.ledger, s.config, launched.mint, { own: [done.signature] });
    expect(told.notes.map((note) => [note.amount, note.spent, note.paidBack])).toEqual([[back.amount, true, true]]);
    reached = 12;
  }, 600_000);

  it('takes a creator\'s fees out of the pool, to her own address', async () => {
    const s = cameAfter(12);
    if (!launched) return;
    const alice = s.wallet('alice', 'own');
    const held = await paid(alice, s.ledger, s.config, launched.mint);
    const fees = held.notes.find((note) => note.asset === SOL_MINT && !note.spent);
    if (!fees) throw new Error('the creator\'s fees are not among her notes');
    expect(held.notes.length).toBe(1);
    Object.assign(facts, { fees: fees.amount });
    const done = await takenOut(s, 'exit_of_the_fees', alice, fees, fees.amount, alice.address);
    expect([done.lamports, done.rest]).toEqual([fees.amount, 0n]);
    const told = await paid(alice, s.ledger, s.config, launched.mint, { own: [done.signature] });
    expect([told.notes.map((note) => [note.amount, note.spent]), told.lamports]).toEqual([[[fees.amount, true]], 0n]);
    reached = 13;
  }, 600_000);

  it('does both for a wallet that holds only what a wallet extension gives a page: it sells its whole note, the service fills the order, and it takes out all that the sale brought', async () => {
    const s = cameAfter(13);
    if (!launched) return;
    const carol = s.wallet('carol', 'extension');
    const before = await paid(carol, s.ledger, s.config, launched.mint);
    expect(before.notes.map((note) => [note.asset, note.spent])).toEqual([[launched.mint, false]]);
    const note = before.notes[0];
    if (!note) return;
    const view = viewOf(state);
    expect(await shown(s, launched.mint, (v) => v === view.valuation)).toBe(view.valuation);
    const own = quoteOfView(view, BPS, 'sell', note.amount, LEAST_FEE);
    expect(own.quoted).toBe(true);
    if (!own.quoted) return;
    const sold = await sell(carol, s.ledger, s.site, s.config, launched.mint, note, note.amount, { approved: reviewOrder(launched.mint, 'sell', note.amount, await s.site.quote(launched.mint, 'sell', note.amount), await s.ledger.slot(), 300, 750n) }, s.spend()).catch((error: unknown) => {
      throw new Error(`the sale did not get through: ${error instanceof FlowError ? `${error.code} at ${error.step}: ${error.message} What was said: ${error.said || 'nothing more'}` : String(error)}`);
    });
    await s.seen('sale_of_carol', sold.signature);
    keep('sale_of_carol', 'carol', sold);
    count.sales += 1;
    expect([sold.estimate, sold.amount, sold.rest]).toEqual([own, note.amount, 0n]);
    // The whole note went into the order: the sale made no note for her.
    const told = await paid(carol, s.ledger, s.config, launched.mint, { own: [sold.signature] });
    expect(told.notes.map((one) => [one.asset, one.amount, one.spent])).toEqual([[launched.mint, note.amount, true]]);
    const filled = fill(state, BPS, 'sell', note.amount, sold.terms.limit);
    expect(filled, 'the true price is within the limit').not.toBeNull();
    if (!filled) return;
    const turn = await s.operator.work();
    expect(turn, 'what the service said of its turn').toMatch(/(^| )delivered=fill-/);
    count.sold += 1;
    state = filled.next;
    expect(await shown(s, launched.mint, (v) => v !== view.valuation)).toBe(viewOf(state).valuation);
    expect(viewOf(state).valuation).toBeLessThan(view.valuation);
    // She finds the SOL, for what this repository computes the fill to give, and takes all of it out.
    const after = await paid(carol, s.ledger, s.config, launched.mint, { own: [sold.signature] });
    expect(after.notes.map((one) => [one.asset, one.amount, one.spent])).toEqual([[launched.mint, note.amount, true], [SOL_MINT, filled.out, false]]);
    const brought = after.notes[1];
    if (!brought) return;
    found('carol', [brought]);
    count.found += 1;
    const done = await takenOut(s, 'exit_of_carol', carol, brought, brought.amount, carol.address);
    expect([done.lamports, done.rest]).toEqual([filled.out, 0n]);
    const last = await paid(carol, s.ledger, s.config, launched.mint, { own: [sold.signature, done.signature] });
    expect([last.notes.map((one) => [one.asset, one.spent]), last.tokens, last.lamports]).toEqual([[[launched.mint, true], [SOL_MINT, true]], 0n, 0n]);
    Object.assign(facts, { soldWhole: note.amount, gotWhole: filled.out });
    const status = await s.operator.status();
    expect([status.orders, status.unread]).toEqual([0n, 0n]);
    reached = 14;
  }, 600_000);

  it('sells half of what the first buyer has left, and buys again with half of what that brings, from inside the pool: an order to buy made of her note of SOL, which the service fills; no lamport of it stands on the ledger', async () => {
    const s = cameAfter(14);
    if (!launched || !sale) return;
    const bob = s.wallet('bob', 'own');
    // Her own transactions so far: the sale, and the two that took out what it brought.
    for (const exit of exits.slice(0, 2)) ownOfBob.push(exit.signature);
    const start = await paid(bob, s.ledger, s.config, launched.mint, { own: ownOfBob });
    const left = start.notes.filter((note) => !note.spent);
    expect(left.map((note) => [note.asset, note.amount])).toEqual([[launched.mint, sale.rest]]);
    const rest = left[0];
    if (!rest) return;
    // A sale again, of half of it.
    let view = viewOf(state);
    expect(await shown(s, launched.mint, (v) => v === view.valuation)).toBe(view.valuation);
    const amount = rest.amount / 2n;
    const sold = await sell(bob, s.ledger, s.site, s.config, launched.mint, rest, amount, { approved: reviewOrder(launched.mint, 'sell', amount, await s.site.quote(launched.mint, 'sell', amount), await s.ledger.slot(), 300, 750n) }, s.spend()).catch((error: unknown) => {
      throw new Error(`the sale did not get through: ${error instanceof FlowError ? `${error.code} at ${error.step}: ${error.message} What was said: ${error.said || 'nothing more'}` : String(error)}`);
    });
    await s.seen('sale_again_of_bob', sold.signature);
    keep('sale_again_of_bob', 'bob', sold);
    ownOfBob.push(sold.signature);
    const soldFor = fill(state, BPS, 'sell', amount, sold.terms.limit);
    expect(soldFor, 'the true price is within the limit').not.toBeNull();
    if (!soldFor) return;
    expect(await s.operator.work(), 'what the service said of its turn').toMatch(/(^| )delivered=fill-/);
    state = soldFor.next;
    expect(await shown(s, launched.mint, (v) => v !== view.valuation)).toBe(viewOf(state).valuation);
    const afterSale = await paid(bob, s.ledger, s.config, launched.mint, { own: ownOfBob });
    const unspent = afterSale.notes.filter((note) => !note.spent);
    expect(unspent.map((note) => [note.asset, note.amount])).toEqual([[launched.mint, rest.amount - amount], [SOL_MINT, soldFor.out]]);
    const [stillHers, brought] = unspent;
    if (!stillHers || !brought) return;
    found('bob', [stillHers, brought]);
    count.found += 2;
    // A purchase from inside the pool, with half of what the sale brought. This site says what the lamports would
    // buy, as for any purchase, and the limit is that estimate and a tolerance.
    view = viewOf(state);
    const lamports = brought.amount / 2n;
    const own = quoteOfView(view, BPS, 'buy', lamports, LEAST_FEE);
    expect(own.quoted).toBe(true);
    if (!own.quoted) return;
    const before = await s.ledger.balance(bob.address);
    const sentBefore = s.sent();
    const bought = await buyWithNote(bob, s.ledger, s.site, s.config, launched.mint, brought, lamports, { approved: reviewOrder(launched.mint, 'buy', lamports, await s.site.quote(launched.mint, 'buy', lamports), await s.ledger.slot(), 300, 750n) }, s.spend()).catch((error: unknown) => {
      throw new Error(`the purchase from inside the pool did not get through: ${error instanceof FlowError ? `${error.code} at ${error.step}: ${error.message} What was said: ${error.said || 'nothing more'}` : String(error)}`);
    });
    await s.seen('purchase_with_a_note_of_bob', bought.signature);
    const order = keep('purchase_with_a_note_of_bob', 'bob', bought);
    ownOfBob.push(bought.signature);
    count.inside += 1;
    expect(bought.estimate).toEqual(own);
    expect([bought.terms.side, bought.terms.limit, Buffer.from(bought.terms.pay.toBytes()).toString('hex'), bought.lamports, bought.rest]).toEqual(['buy', limitWithTolerance('buy', own.price, 300), Buffer.from(bob.shielded.toBytes()).toString('hex'), lamports, brought.amount - lamports]);
    // One instruction of one transaction, within the units an order made of a note asks for. All it cost her wallet
    // is the fee of the transaction and what the pool takes for a transaction of a ring: the order was paid from
    // the note, and no lamport of it stood on the ledger.
    const sent = await s.transaction(bought.signature);
    expect([sent.instructions, s.sent()]).toEqual([1, sentBefore + 1]);
    expect(sent.unitsConsumed).toBeLessThan(BigInt(COMPUTE_UNITS.ownNotes));
    const cost = before - (await s.ledger.balance(bob.address));
    expect(cost).toBe(sent.fee + 5_000n);
    // Nothing paid the order yet, and it can still be filled.
    expect((await whatBecame(s.ledger, s.config, launched.mint, [order])).fates).toEqual([{ state: 'waiting' }]);
    // The note of SOL is spent, and the rest of it is hers again, made by that transaction.
    const told = await paid(bob, s.ledger, s.config, launched.mint, { own: ownOfBob });
    const restOfIt = told.notes.find((note) => note.signature === bought.signature);
    expect([told.notes.find((note) => note.hash === brought.hash)?.spent, restOfIt?.asset, restOfIt?.amount, restOfIt?.spent]).toEqual([true, SOL_MINT, brought.amount - lamports, false]);
    // The service fills it, at the market's true price, which the limit allows; and the price moves up.
    const filled = fill(state, BPS, 'buy', lamports, bought.terms.limit);
    expect(filled, 'the true price is within the limit').not.toBeNull();
    if (!filled || !restOfIt) return;
    expect(await s.operator.work(), 'what the service said of its turn').toMatch(/(^| )delivered=fill-/);
    count.insideFilled += 1;
    state = filled.next;
    expect(await shown(s, launched.mint, (v) => v !== view.valuation)).toBe(viewOf(state).valuation);
    expect(viewOf(state).valuation).toBeGreaterThan(view.valuation);
    // She finds what it bought: one more note of the token, for what this repository computes the fill to give, and
    // no lamports back.
    const after = await paid(bob, s.ledger, s.config, launched.mint, { own: ownOfBob });
    expect(filled.change).toBe(0n);
    expect(after.notes.filter((note) => !note.spent).map((note) => [note.asset, note.amount])).toEqual([[launched.mint, rest.amount - amount], [SOL_MINT, brought.amount - lamports], [launched.mint, filled.out]]);
    expect([after.tokens, after.lamports]).toEqual([rest.amount - amount + filled.out, brought.amount - lamports]);
    const tokens = after.notes.find((note) => !note.spent && note.asset === launched?.mint && note.amount === filled.out && note.slot > bought.slot);
    if (!tokens) throw new Error('what the purchase bought is not among her notes');
    found('bob', [restOfIt, tokens]);
    count.found += 2;
    Object.assign(facts, { soldAgain: amount, gotAgain: soldFor.out, spentInside: lamports, restInside: brought.amount - lamports, boughtInside: filled.out, insideUnits: sent.unitsConsumed, insideCost: cost });
    const status = await s.operator.status();
    expect([status.orders, status.unread]).toEqual([0n, 0n]);
    reached = 15;
  }, 600_000);

  it('says of every order what became of it, by the tags of its payment alone: filled or paid back, in the transaction in which its maker found what it was paid', async () => {
    const s = cameAfter(15);
    if (!launched) return;
    // Seven orders: three public ones, two sales, and the sale and the purchase from inside the pool.
    expect(kept.map((one) => one.name)).toEqual(['order_of_bob', 'order_of_carol', 'order_left_alone', 'sale_of_bob', 'sale_of_carol', 'sale_again_of_bob', 'purchase_with_a_note_of_bob']);
    const became = await whatBecame(s.ledger, s.config, launched.mint, kept.map((one) => one.order));
    expect(became.more).toBe(false);
    expect(became.fates.map((fate) => fate.state)).toEqual(['filled', 'filled', 'paid_back', 'filled', 'filled', 'filled', 'filled']);
    // What each maker finds with her own viewing key, in all she was paid: the notes at the places a fate names are
    // hers, of the transaction it names, and an order paid back says so of its note.
    // (A payment is a transaction of the market, so the market's own history holds it: nothing else has to be named.)
    const mine = new Map<string, readonly MarketNote[]>();
    for (const [who, kind] of [['bob', 'own'], ['carol', 'extension'], ['stranger', 'own']] as const) mine.set(who, (await paid(s.wallet(who, kind), s.ledger, s.config, launched.mint)).notes);
    const seen = new Set<string>();
    kept.forEach(({ name, who, slot, order }, i) => {
      const fate = became.fates[i];
      if (!fate || !('signature' in fate)) throw new Error(`${name}: nothing paid it`);
      const hers = (mine.get(who) ?? []).filter((note) => note.signature === fate.signature);
      expect([fate.leaves.length, hers.map((note) => note.leaf), hers.every((note) => note.paidBack === (fate.state === 'paid_back'))], name).toEqual([1, fate.leaves, true]);
      // No two orders were paid by one transaction: each delivery of the service pays one.
      expect(seen.has(fate.signature), name).toBe(false);
      seen.add(fate.signature);
      // The order landed before it was paid.
      expect(fate.slot, name).toBeGreaterThan(slot);
      if (FATES) appendFileSync(FATES, `${name}\t${fate.state}\t${fate.signature}\t${fate.slot}\t${fate.leaves.join(',')}\t${Buffer.from(termsBytes(order.terms)).toString('hex')}\t${Buffer.from(order.terms.pay.toBytes()).toString('hex')}\t${Buffer.from(order.note).toString('hex')}\n`);
      count.fates += 1;
    });
    // Read one page back only, the reading says that it stopped there.
    const newest = await whatBecame(s.ledger, s.config, launched.mint, kept.map((one) => one.order), { pages: 1 });
    expect([newest.transactions, newest.more]).toEqual([HISTORY_PAGE, true]);
    // An order nobody made has no fate: nothing on the ledger carries a tag of it.
    const never = { terms: { ...(kept[0]?.order.terms ?? leftAlone?.terms), nonce: 1n }, note: kept[0]?.order.note ?? new Uint8Array(32) } as KeptTerms;
    expect((await whatBecame(s.ledger, s.config, launched.mint, [never])).fates).toEqual([{ state: 'waiting' }]);
    Object.assign(facts, { filledOrders: became.fates.filter((fate) => fate.state === 'filled').length, paidBackOrders: became.fates.filter((fate) => fate.state === 'paid_back').length });
    reached = 16;
  }, 600_000);

  it('lets no token out of the pool in the open: a transaction of the first buyer\'s own note that would pay half of it to her token account, stated and signed with the pool\'s SDK alone, is failed by the engine\'s program; nothing is sent, and nothing left', async () => {
    const s = cameAfter(16);
    if (!launched) return;
    const bob = s.wallet('bob', 'own');
    // What she holds: notes of the token in the engine's ring. She takes the first.
    const held = await paid(bob, s.ledger, s.config, launched.mint, { own: ownOfBob });
    const note = held.notes.find((one) => one.asset === launched?.mint && !one.spent && one.ring === s.program);
    if (!note) throw new Error('the first buyer holds no note of the token');
    const amount = note.amount / 2n;
    // Every unit of the token is in the pool's account for it, and she has no token account.
    const vault = await poolTokenAccount(launched.mint);
    const hers = ownTokenAccount(bob.address, launched.mint);
    expect([amountOf(await s.data(vault)), await s.data(hers)]).toEqual([SUPPLY, undefined]);
    const way = await tokenInTheOpen({ wallet: bob, program: s.program, note, number: held.number, amount, proofs: s.spend().proofs });
    // Two instructions: the one that makes her token account, and the one for the engine's door.
    expect([way.instructions.length, way.door.programAddress, way.door.data?.[0]]).toEqual([2, s.program, 3]);
    await refusedByTheEngine(s, 'token_in_the_open', bob, way, TOKEN_IN_THE_OPEN);
    // Nothing left: the pool's account holds the whole supply, no token account was made, and her notes are as they were.
    expect([amountOf(await s.data(vault)), await s.data(hers)]).toEqual([SUPPLY, undefined]);
    const still = await paid(bob, s.ledger, s.config, launched.mint, { own: ownOfBob });
    expect(still.notes.map((one) => [one.asset, one.amount, one.spent, one.leaf])).toEqual(held.notes.map((one) => [one.asset, one.amount, one.spent, one.leaf]));
    Object.assign(facts, { triedOut: amount });
    reached = 17;
  }, 600_000);

  it('lets no token out of the engine\'s ring without anything in the open either: a transaction that would make half of the same note a note of the pool\'s default ring, for another wallet, is failed by the engine\'s program; nothing is sent, and nobody finds anything', async () => {
    const s = cameAfter(17);
    if (!launched) return;
    const bob = s.wallet('bob', 'own');
    const other = s.wallet('carol', 'own');
    const held = await paid(bob, s.ledger, s.config, launched.mint, { own: ownOfBob });
    const note = held.notes.find((one) => one.asset === launched?.mint && !one.spent && one.ring === s.program);
    if (!note) throw new Error('the first buyer holds no note of the token');
    const amount = note.amount / 2n;
    const before = await paid(other, s.ledger, s.config, launched.mint);
    const way = await noteOfTheDefaultRing({ wallet: bob, program: s.program, note, number: held.number, amount, proofs: s.spend().proofs }, other.shielded);
    // One instruction, for the engine's door, and nothing in it that moves in the open.
    expect([way.instructions.length, way.door.programAddress, way.door.data?.[0]]).toEqual([1, s.program, 3]);
    await refusedByTheEngine(s, 'note_of_the_default_ring', bob, way, NOTE_OF_THE_DEFAULT_RING);
    // Her notes are as they were, the other wallet finds nothing new, and the pool's account holds the whole supply.
    const still = await paid(bob, s.ledger, s.config, launched.mint, { own: ownOfBob });
    expect(still.notes.map((one) => [one.asset, one.amount, one.spent, one.leaf])).toEqual(held.notes.map((one) => [one.asset, one.amount, one.spent, one.leaf]));
    const after = await paid(other, s.ledger, s.config, launched.mint);
    expect([after.notes.length, after.transactions]).toEqual([before.notes.length, before.transactions]);
    expect(amountOf(await s.data(await poolTokenAccount(launched.mint)))).toBe(SUPPLY);
    Object.assign(facts, { triedAway: amount });
    reached = 18;
  }, 600_000);

  it('takes a launch up again from its token, and opens nothing twice', async () => {
    const s = cameAfter(18);
    if (!launched) return;
    const creator = s.wallet('relayer', 'extension');
    // A launch that stopped after its first transaction: the token is there, and the pool has its account for it.
    const made = await launchMintInstructions(creator.address, drawMintSeed(), await s.ledger.rent(MINT_BYTES));
    const token = await land(creator, s.ledger, 'token', [...made.instructions, await poolAccountInstruction(creator.address, made.mint)], COMPUTE_UNITS.mint + COMPUTE_UNITS.poolAccount);
    await s.seen('token_of_the_second', token.signature);
    expect(readLaunchMint((await s.data(made.mint)) ?? new Uint8Array())).toEqual({ ready: true, authority: creator.address });
    // Somebody else cannot take it up: the mint is not hers.
    await expect(launch(s.wallet('carol', 'own'), s.ledger, s.site, s.config, { name: 'Not Mine', symbol: 'NOPE', link: '', bps: 200 }, { mint: made.mint })).rejects.toMatchObject({ code: 'NOT_THIS_CREATORS_MINT' });
    const second = await launch(creator, s.ledger, s.site, s.config, { name: 'Second Launch', symbol: 'SECOND', link: '', bps: 200 }, { mint: made.mint });
    expect([second.mint, second.signatures.token, second.registered]).toEqual([made.mint, '', true]);
    await s.seen('market_of_the_second', second.signatures.market);
    await s.seen('opening_of_the_second', second.signatures.opening);
    count.launches += 1;
    expect(decodeSplAssetRegistry((await s.data(await getSplAssetRegistryAddress(made.mint))) ?? new Uint8Array()).assetId).toBe(6n);
    expect(amountOf(await s.data(await poolAccountAddress(made.mint)))).toBe(SUPPLY);
    expect(await shown(s, made.mint, (v) => v !== null)).toBe(START_VALUATION);
    // A market that is open is not opened again, whoever asks.
    const again = await openMarket(creator, s.ledger, s.site, made.mint).catch((error: unknown) => error);
    expect(again).toBeInstanceOf(FlowError);
    expect((again as FlowError).code).toBe('NOT_OPENED');
    const status = await s.operator.status();
    expect([status.markets, status.open, status.orders]).toEqual([2n, 2n, 0n]);
    // The second market has paid nobody: its creator reads its creation and its opening, under the pool's number 6.
    const ofTheSecond = await paid(creator, s.ledger, s.config, made.mint);
    expect([ofTheSecond.notes.length, ofTheSecond.number, ofTheSecond.transactions, ofTheSecond.more]).toEqual([0, 6n, 2, false]);
    count.foundNothing += 1;
    // A wallet that cannot read is told so, and a token the pool has not taken in has no notes to read.
    await expect(paid({}, s.ledger, s.config, launched.mint)).rejects.toMatchObject({ code: 'NO_KEYS' });
    await expect(paid(creator, s.ledger, s.config, s.program)).rejects.toMatchObject({ code: 'NO_POOL' });
    const units = [...facts.exitUnits].sort((a, b) => (a < b ? -1 : a > b ? 1 : 0));
    expect([count.exits, count.changed, count.sales, count.sold, new Set(facts.exitCost).size, count.inside, count.insideFilled, count.fates, count.keptIn]).toEqual([5, 2, 2, 2, 1, 1, 1, 7, 2]);
    expect(facts.out.reduce((sum, one) => sum + one, 0n)).toBe(facts.got + 1_000_000_000n + facts.fees + facts.gotWhole);
    console.log(`flows: ${s.sent()} transactions confirmed on the local validator, none failed: 2 launches from nothing (a token in 5 instructions, a market with its supply in 2, an opening; the second taken up from its token), ${count.orders} public orders (${count.fills} filled, one by a wallet of each kind; ${count.left} left alone because the market's true price was above its limit, and paid back by the service when its last slot had passed: ${count.paidBack}), ${count.claims} fee ledger paid, ${count.sales} orders made of notes (a sale of ${facts.sold} base units, half of what a purchase bought, by a wallet of this site's own kind: stated and signed by the wallet that held the note; ${PROVER === STAND_IN_PROVER ? 'no prover made a proof of it: the pool of this ledger takes the hash of the statement in place of one' : `its proof was made by the pool's prover at ${PROVER}`}; it took ${facts.saleUnits} of ${COMPUTE_UNITS.ownNotes} units and cost the wallet ${facts.saleCost} lamports; the service filled it for ${facts.got} lamports; ${count.refused} more sale, of the rest, was handed on with one bit turned in what it carries for a proof: the pool's program failed it when the node tried it (${facts.failedWith}), nothing was sent, and it cost nothing; and a sale of a whole note, ${facts.soldWhole} base units, by a wallet that holds only what a wallet extension gives a page, which the service filled for ${facts.gotWhole} lamports: ${count.sold} filled), ${count.exits} transactions that took lamports out of the pool through the same door, each proved as the sales were (${facts.out.join(', ')} lamports: half of what the first sale brought to the seller's own address, the rest of it whole to an address that held nothing, the order that was paid back, the creator's fees, and all that the second sale brought, these three to the wallet's own address; together ${facts.out.reduce((sum, one) => sum + one, 0n)} lamports, every lamport the market paid these wallets in notes; they took ${units[0]} to ${units[units.length - 1]} of ${COMPUTE_UNITS.exit} units, and each cost its wallet ${facts.exitCost[0]} lamports; ${count.changed} more were changed after they were proved, one to take a lamport more and one to pay another address: the pool's program failed both when the node tried them (${facts.changedSaid.join('; ')}), and nothing left the pool); then, from inside the pool, ${count.inside} more sale and ${count.inside} purchase by the first buyer: she sold ${facts.soldAgain} base units, half of what she had left, which the service filled for ${facts.gotAgain} lamports, and bought again with ${facts.spentInside} of those lamports, in an order to buy made of that note of SOL and proved as the sales were (it took ${facts.insideUnits} of ${COMPUTE_UNITS.ownNotes} units and cost her wallet ${facts.insideCost} lamports; no lamport of the order stood on the ledger), which the service filled for ${facts.boughtInside} base units: ${count.insideFilled} filled; the rest of that note, ${facts.restInside} lamports, is still a note of hers; ${count.fates} orders were told what became of them by the tags the service publishes what it pays under, and by nothing else: ${facts.filledOrders} filled and ${facts.paidBackOrders} paid back, each in the transaction in which its maker found what it was paid, and one that was left alone read as waiting, then as lapsed, before it was paid back; ${count.keptIn} transactions that would have taken the token out of the engine's ring were stated and signed by the first buyer with the pool's SDK alone, ${facts.keptInProved} of them with a proof ${PROVER === STAND_IN_PROVER ? 'in the place of which this ledger takes the hash of the statement' : `made by the pool's prover at ${PROVER}`}: one to pay ${facts.triedOut} base units of a note of hers in the open, to her own token account, and one to make ${facts.triedAway} base units of it a note of the pool's default ring for another wallet, with nothing in the open; the engine's program failed both when the node tried them (${facts.keptInSaid.join('; ')}), nothing was sent, no token account was made, and the pool's account for the token holds the whole supply; a launch cost its creator ${facts.cost} lamports; of the units it asked for it used ${facts.tokenUnits} of ${COMPUTE_UNITS.mint + COMPUTE_UNITS.poolAccount} for the token, ${facts.marketUnits} of ${COMPUTE_UNITS.createMarket + COMPUTE_UNITS.deposit} for the market and its supply, ${facts.openingUnits} of ${COMPUTE_UNITS.opening} for the opening; the pool numbered the two tokens 5 and 6, and the service paid in notes that name the first by its number; ${count.found} notes were read from the ledger by the wallets they are for, with the pool's SDK, each wallet with its own viewing key (2 that purchases bought, 1 of a creator's fees, 1 order paid back, the rest of the note that was sold from and what that sale brought, the rest of what was taken out by half, what the second sale brought, and from inside the pool the rest of the note that was sold from again, what that sale brought, the rest of the note the purchase was made of, and what the purchase bought), and ${count.foundNothing} readings by wallets that were paid nothing found nothing; left as the ring made them, the same transactions held nothing for anybody`);
    reached = 19;
  }, 600_000);

  it('is listed by this site: the two markets of this ledger, the newer first, each on its curve under the name its creator typed', async () => {
    const s = cameAfter(19);
    const list = await listedOn(s);
    expect(list.markets.map((row) => [row.name, row.symbol, row.link, row.feeBps, row.state, row.creator, row.graduated])).toEqual([
      ['Second Launch', 'SECOND', '', 200, 'curve', s.wallet('relayer', 'extension').address, null],
      ['Launchpad Flow', 'LFLOW', 'https://example.org/lflow', Number(BPS), 'curve', s.wallet('alice', 'own').address, null],
    ]);
    for (const row of list.markets) expect(BigInt(row.created) < BigInt(row.opened ?? '0'), row.symbol).toBe(true);
    reached = 20;
  }, 60_000);
});

if (!ALL) describe('a launch from nothing, a purchase and a creator\'s fees, on a ledger', () => {
  it.skip(NOT_ALL, () => {});
});
