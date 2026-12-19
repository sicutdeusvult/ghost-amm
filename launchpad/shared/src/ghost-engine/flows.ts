/**
 * What a wallet does at the GHOST engine, from beginning to end: a launch, a
 * purchase, a creator asking for her fees.
 *
 * Everything here is the public path: nothing needs a proof from the wallet.
 * A launch is three transactions its creator signs. The first makes the
 * token: its mint, its whole supply, and the shielded pool's own account for
 * it. The second creates the market and deposits the supply for it, both or
 * neither. The third opens the market: the service makes that instruction,
 * with its proof, and the creator sends it. A purchase is one transaction: a
 * public order, a deposit that carries its terms for the service alone.
 *
 * This file knows no browser and no server. A wallet, a ledger and this
 * site's routes are handed to it as what they can do (`EngineWallet`,
 * `EngineLedger`, `EngineSite`), so that a page and a test run the same
 * steps.
 *
 * What is not here, because it needs a proof of the pool from the wallet: an
 * order paid from shielded notes, and a sale. An order that was not filled
 * by its last slot needs nothing from its maker: the service pays it back
 * when it next has nothing else to do, and `paid` finds the note.
 */
import { type Address, type Instruction, type Transaction, isAddress } from '@solana/kit';
import { type Bytes32, type ShieldedAddress, type ViewingKey, type X25519PublicKey, bytes32 } from '@heliuslabs/spr/keypair';
import { type IndexedShieldedTransaction, SOL_MINT, type ShieldedKeys } from '@heliuslabs/spr/transaction';
import { type Lifetime, composeV1, priorityFeeFor } from '../tx.js';
import { drawBlinding, drawCreationNote, drawElement, drawMintSeed, drawNonce, drawSalt, drawViewTag } from './draw.js';
import { COMPUTE_UNITS, DEFAULT_MICRO_LAMPORTS_PER_UNIT, doorInstruction, marketCreationInstructions, publicOrderInstruction } from './instructions.js';
import { readMarketAccount } from './markets.js';
import { MINT_BYTES, POOL, anybodyMayAddATokenToThePool, launchMintInstructions, poolAccountAddress, poolAccountInstruction, poolConfigAddress, poolNumberAddress, readLaunchMint, readPoolNumber } from './mint.js';
import { type LedgerTransaction, type PaidNote, paidBack, readNotes, shieldedTransactions } from './notes.js';
import { type Fate, type KeptTerms, fatesOf } from './fate.js';
import { type DepositKey, type DepositKeys, type OrderTerms, marketAddress, orderHash, publicOrderNote } from './order.js';
import { PRICE_UNIT, FEE_TIERS_BPS, type FeeTierBps, type Side } from './profile.js';
import { type NoteExit, type NoteOrder, type NoteProofs, POOL_TREE, type Prove, assembleNoteOrder, noteExitInputs, noteExitInstruction, noteExitOutputs, noteOrderInputs, noteOrderInstruction, noteOrderOutputs, seal } from './spend.js';
import { type EngineConfig, type EngineSite, EngineUnavailable, type Estimate, type FeesAsked, type Opening } from './site.js';

/** A wallet, as the engine's flows need it. */
export interface EngineWallet {
  /** The Solana address that holds the lamports, signs and pays. */
  readonly address: Address;
  /** The shielded address of the same person: what an order buys is paid to it, and a creator's share of the fees. */
  readonly shielded: ShieldedAddress;
  /** Adds this wallet's signature to a transaction. */
  sign(transaction: Transaction): Promise<Transaction>;
  /** The keys of deposits, one for each 32 bytes of context, each derived from this wallet's viewing key. */
  depositKeys(contexts: readonly Uint8Array[]): Promise<DepositKeys>;
  /** What this wallet offers for a compute unit right now, in millionths of a lamport. Never less than the engine's runs offer. */
  priority?(): number;
  /**
   * What reads this wallet's notes: the key holder of the pool's SDK, which is asked to decrypt and to derive and
   * hands out no key. Absent for a wallet that can send and cannot read.
   */
  readonly keys?: ShieldedKeys;
  /**
   * This wallet's Ed25519 signature over bytes as they are: 64 bytes. A note's owner signs the digest of the
   * transaction that spends it; the signature goes into the proof of the pool and stands on no ledger. Absent
   * for a wallet that cannot sign a message.
   */
  signMessage?(message: Uint8Array): Promise<Uint8Array>;
  /**
   * Has the pool's proof made for a transaction that spends this wallet's notes: the wallet's key holder puts in
   * the secret its nullifiers are made of and asks the pool's prover. Whoever proves sees the notes that are
   * spent, what they become, and that secret; with it, every spend of this wallet can be told from then on.
   * Absent for a wallet that cannot spend.
   */
  prove?: Prove;
}

/** A ledger, as the engine's flows need it. */
export interface EngineLedger {
  /** A recent blockhash and the last block height it is good for. */
  lifetime(): Promise<Lifetime>;
  /** Sends a signed transaction and resolves with its signature once the node has taken it. Rejects where the node refuses it: nothing was sent then. */
  send(transaction: Transaction): Promise<string>;
  /** Sends the same signed transaction once more: a network may drop what it was sent once. */
  resend?(transaction: Transaction): Promise<void>;
  /** Where a transaction stands: `null` while the ledger has not confirmed it. */
  outcome(signature: string): Promise<{ readonly slot: bigint; readonly error: string | null } | null>;
  blockHeight(): Promise<bigint>;
  slot(): Promise<bigint>;
  /** The data of an account, or `null` where there is none. */
  account(address: Address): Promise<Uint8Array | null>;
  /** The lamports an address holds. */
  balance(address: Address): Promise<bigint>;
  /** What an account of so many bytes must hold to stay, in lamports. */
  rent(bytes: number): Promise<bigint>;
  /**
   * The newest confirmed transactions that name an address, newest first: at most `limit` of them, and only those
   * older than the transaction `before`, where one is named. A node hands out a few at a time.
   */
  history(address: Address, limit: number, before?: string): Promise<readonly { readonly signature: string; readonly slot: bigint; readonly failed: boolean }[]>;
  /** A confirmed transaction with every instruction it ran, or `null` where the ledger has none of that signature. */
  transaction(signature: string): Promise<LedgerTransaction | null>;
}

/** Why a flow stopped. */
export type FlowCode =
  | 'BAD_FORM'
  | 'NOT_ENOUGH_SOL'
  | 'NO_POOL'
  | 'POOL_CLOSED_TO_NEW_TOKENS'
  | 'NOT_THIS_CREATORS_MINT'
  | 'NOT_SENT'
  | 'FAILED'
  | 'EXPIRED'
  | 'NOT_QUOTED'
  | 'NOT_OPENED'
  | 'NO_KEYS'
  | 'NOT_READ'
  | 'NOT_REGISTERED'
  | 'NOT_PROVED';

/** A flow that stopped: at which step, why, and what the ledger or the site said, if anything. */
export class FlowError extends Error {
  constructor(readonly code: FlowCode, readonly step: string, message: string, readonly said = '') {
    super(message);
    this.name = 'FlowError';
  }
}

/** A transaction that the ledger confirmed, and that did not fail. */
export interface Landed {
  readonly signature: string;
  readonly slot: bigint;
}

/** How a flow waits. Tests replace it; nothing else should. */
export interface FlowClock {
  readonly sleep?: (ms: number) => Promise<void>;
  /** Milliseconds between two looks at the ledger. */
  readonly pollMs?: number;
}

const hex = (bytes: Uint8Array): string => Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('');
const saidBy = (error: unknown): string => (error instanceof Error ? error.message : String(error)).slice(0, 600);
const RESEND_EVERY_MS = 2_000;

/** A wallet's keys, as far as deposits need them: every wallet of the pool's SDK has them, whatever it is made from. */
export interface ViewingKeys {
  /** Every viewing key held, the current one first. */
  viewingPublicKeys(): readonly X25519PublicKey[];
  transactionKeys(requests: readonly { readonly viewingPublicKey: X25519PublicKey; readonly firstNullifier: Bytes32 }[]): Promise<readonly ViewingKey[]>;
}

/**
 * `EngineWallet.depositKeys` for a wallet whose keys the pool's SDK holds: its
 * own wallet, or one derived from a wallet extension's signature. The keys are
 * asked for once, for every deposit a transaction will carry.
 */
export function derivedDepositKeys(keys: ViewingKeys): (contexts: readonly Uint8Array[]) => Promise<DepositKeys> {
  return async (contexts) => {
    const current = keys.viewingPublicKeys()[0];
    if (!current) throw new FlowError('NO_KEYS', 'keys', 'This wallet has no viewing key.');
    const made = await keys.transactionKeys(contexts.map((context) => ({ viewingPublicKey: current, firstNullifier: bytes32(context) })));
    const byContext = new Map<string, DepositKey>();
    contexts.forEach((context, i) => {
      const key = made[i];
      if (key) byContext.set(hex(context), key);
    });
    return {
      transactionViewingKey(context) {
        const key = byContext.get(hex(context));
        if (!key) throw new FlowError('NO_KEYS', 'keys', 'The key of a deposit was not derived before the deposit was built.');
        return key;
      },
    };
  };
}

/**
 * Signs a transaction of these instructions, sends it, and stays with it
 * until the ledger has confirmed it or it is too old to ever be confirmed.
 */
export async function land(wallet: EngineWallet, ledger: EngineLedger, step: string, instructions: readonly Instruction[], computeUnits: number, clock: FlowClock = {}): Promise<Landed> {
  const sleep = clock.sleep ?? ((ms: number) => new Promise<void>((resolve) => setTimeout(resolve, ms)));
  const pollMs = clock.pollMs ?? 400;
  const lifetime = await ledger.lifetime();
  const price = Math.max(wallet.priority?.() ?? 0, DEFAULT_MICRO_LAMPORTS_PER_UNIT);
  const signed = await wallet.sign(composeV1({ feePayer: wallet.address, lifetime, instructions, computeUnitLimit: computeUnits, priorityFeeLamports: priorityFeeFor(price, computeUnits) }));
  let signature: string;
  try {
    signature = await ledger.send(signed);
  } catch (error) {
    throw new FlowError('NOT_SENT', step, 'The ledger did not take the transaction. Nothing was sent.', saidBy(error));
  }
  let waited = 0;
  for (;;) {
    await sleep(pollMs);
    waited += pollMs;
    // A node that does not answer decides nothing either way.
    const outcome = await ledger.outcome(signature).catch(() => undefined);
    if (outcome) {
      if (outcome.error !== null) throw new FlowError('FAILED', step, 'The transaction failed on the ledger. It cost its fee and changed nothing else.', outcome.error);
      return { signature, slot: outcome.slot };
    }
    if (outcome === null) {
      const height = await ledger.blockHeight().catch(() => null);
      if (height !== null && height > lifetime.lastValidBlockHeight) {
        // Height first, outcome second: a transaction that made its last block is visible by the time it is asked for again.
        const last = await ledger.outcome(signature).catch(() => null);
        if (last && last.error === null) return { signature, slot: last.slot };
        if (last) throw new FlowError('FAILED', step, 'The transaction failed on the ledger. It cost its fee and changed nothing else.', last.error ?? '');
        throw new FlowError('EXPIRED', step, 'The transaction was not confirmed in time and can no longer be. Nothing was taken.');
      }
    }
    if (ledger.resend && waited >= RESEND_EVERY_MS) {
      waited = 0;
      await ledger.resend(signed).catch(() => undefined);
    }
  }
}

/* ------------------------------------------------------------------ */
/* A launch                                                            */
/* ------------------------------------------------------------------ */

/** What a creator fills in. */
export interface LaunchForm {
  /** 1 to 32 bytes of text. */
  readonly name: string;
  /** 1 to 10 capital letters and digits. */
  readonly symbol: string;
  /** Where the token's description is: up to 200 bytes. May be empty. */
  readonly link: string;
  /** The fee of the market, for good: 200, 300 or 400 hundredths of a percent. */
  readonly bps: FeeTierBps;
}

/** What is wrong with a launch form, as the GHOST program would refuse it, or `null`. */
export function launchFormProblem(form: LaunchForm): string | null {
  const bytes = (text: string): number => new TextEncoder().encode(text).length;
  const plain = (text: string): boolean => !/[\u0000-\u001f\u007f-\u009f]/.test(text);
  if (!(FEE_TIERS_BPS as readonly number[]).includes(form.bps)) return 'The fee is 2, 3 or 4 percent.';
  if (bytes(form.name) < 1 || bytes(form.name) > 32 || !plain(form.name)) return 'A name is 1 to 32 bytes of plain text.';
  if (!/^[A-Z0-9]{1,10}$/.test(form.symbol)) return 'A symbol is 1 to 10 capital letters and digits.';
  if (bytes(form.link) > 200 || !plain(form.link)) return 'A link is at most 200 bytes of plain text.';
  return null;
}

/** The bytes of the accounts a launch creates, besides the mint: two token accounts, the pool's entry for the token, the market. */
const LAUNCH_ACCOUNT_BYTES = [MINT_BYTES, 165, 165, 48, 1008] as const;
/** What the fees of a launch's three transactions and the pool's own fees come to at most, in lamports, at the engine's own price for a compute unit. */
const LAUNCH_FEES = 100_000n;

/** What a launch costs its creator in lamports: what the five accounts it creates must hold, and its fees. */
export async function launchCost(ledger: EngineLedger): Promise<bigint> {
  let total = LAUNCH_FEES;
  for (const bytes of LAUNCH_ACCOUNT_BYTES) total += await ledger.rent(bytes);
  return total;
}

/** The steps of a launch, in their order. */
export type LaunchStep = 'token' | 'market' | 'address' | 'opening';

export interface LaunchOptions extends FlowClock {
  /** Told when a step begins and when it is done, with the signature of its transaction if it has one. */
  readonly progress?: (step: LaunchStep, state: 'begun' | 'done', signature?: string) => void;
  /**
   * The mint of a launch that stopped after its first transaction: it is
   * taken up from there. It has to be this creator's and ready.
   */
  readonly mint?: Address;
  /** How long to wait before the service is asked for the opening again, in milliseconds: once for each further try. */
  readonly openingWaitsMs?: readonly number[];
}

/** A launch that got through. */
export interface Launched {
  readonly mint: Address;
  /** The market's account. */
  readonly market: Address;
  /** The transaction of each step. `token` is empty where the launch was taken up from a mint that was there. */
  readonly signatures: { readonly token: string; readonly market: string; readonly opening: string };
  /** Whether the service took the creator's shielded address. Where not, it is given again when she asks for her fees. */
  readonly registered: boolean;
}

/** How long to wait when this site says it was asked too often, in milliseconds. */
const ASKED_TOO_OFTEN_WAIT_MS = 20_000;

/**
 * Opens a market that is created and has its supply: asks this site for the
 * opening, which the service makes, and sends it as the creator. An opening
 * is good for a few slots only. One that came too late is asked for again.
 */
export async function openMarket(wallet: EngineWallet, ledger: EngineLedger, site: EngineSite, mint: Address, options: Pick<LaunchOptions, 'openingWaitsMs' | 'sleep' | 'pollMs'> = {}, config?: EngineConfig): Promise<Landed> {
  // A resumed launch uses the site's configured deployment, never an address from /opening.
  const { program, service } = config ?? await site.config();
  const market = (await marketAddress(program, mint, service.viewingPublicKey.toBytes())).account;
  const sleep = options.sleep ?? ((ms: number) => new Promise<void>((resolve) => setTimeout(resolve, ms)));
  const waits = options.openingWaitsMs ?? [5_000, 10_000, 20_000];
  let why = '';
  for (let attempt = 0; ; attempt++) {
    let opening: Opening;
    try {
      opening = await site.opening(mint);
    } catch (error) {
      // This site lets each visitor ask for so many openings a minute: each is a proof the service makes. Asked too
      // often is no reason to give a launch up at its last step: wait, and ask again.
      if (!(error instanceof EngineUnavailable) || error.code !== 'RATE_LIMIT' || attempt >= waits.length) throw error;
      await sleep(ASKED_TOO_OFTEN_WAIT_MS);
      continue;
    }
    if (opening.ready) {
      const [first] = opening.instructions;
      if (!first || opening.instructions.length !== 1) throw new FlowError('NOT_OPENED', 'opening', 'The service handed out an opening in more than one instruction, which this page does not send.');
      const checked = await doorInstruction(first, { creator: wallet.address, program, market });
      const raw = await ledger.account(market);
      const current = raw && await readMarketAccount(program, market, raw);
      if (!current?.listed || current.market.state !== 'created' || current.market.mint !== mint || current.market.creator !== wallet.address) {
        throw new FlowError('NOT_OPENED', 'opening', 'The ledger did not confirm an unopened market for this mint and creator.');
      }
      try {
        const slot = await ledger.slot();
        if (slot < checked.firstSlot || slot > checked.lastSlot) throw new FlowError('EXPIRED', 'opening', 'The opening slot window is not current.');
        return await land(wallet, ledger, 'opening', [checked.instruction], COMPUTE_UNITS.opening, options);
      } catch (error) {
        // Too late for its slots, or the market moved on: the next opening is a new one. A node that took nothing ends the flow.
        if (!(error instanceof FlowError) || error.code === 'NOT_SENT' || attempt >= waits.length) throw error;
        why = error.said || error.message;
      }
    } else {
      if (opening.why === 'the_market_is_open') throw new FlowError('NOT_OPENED', 'opening', 'This market is open already.', opening.why);
      why = opening.why;
      if (attempt >= waits.length) throw new FlowError('NOT_OPENED', 'opening', 'The service has no opening for this market yet. It can be asked again later: nothing is lost.', why);
    }
    await sleep(waits[attempt] ?? 0);
  }
}

/**
 * A launch, from nothing: the token, the market with its supply, the
 * creator's address for her fees, the opening. Three transactions, each
 * signed by the creator alone. Throws a `FlowError` that names the step it
 * stopped at. A launch that stopped after its token can be taken up again
 * with `options.mint`; one that stopped before its opening is opened with
 * `openMarket`.
 */
export async function launch(wallet: EngineWallet, ledger: EngineLedger, site: EngineSite, config: EngineConfig, form: LaunchForm, options: LaunchOptions = {}): Promise<Launched> {
  const problem = launchFormProblem(form);
  if (problem) throw new FlowError('BAD_FORM', 'token', problem);
  const tell = options.progress ?? (() => undefined);
  let mint = options.mint;
  let token = '';

  tell('token', 'begun');
  if (mint) {
    const data = await ledger.account(mint);
    const read = data ? readLaunchMint(data) : null;
    if (!read || !read.ready || read.authority !== wallet.address) throw new FlowError('NOT_THIS_CREATORS_MINT', 'token', 'That mint is not one this wallet can create a market for.', read && !read.ready ? read.why : '');
    if (!(await ledger.account(await poolAccountAddress(mint)))) token = (await land(wallet, ledger, 'token', [await poolAccountInstruction(wallet.address, mint)], COMPUTE_UNITS.poolAccount, options)).signature;
  } else {
    // Before anything is sent: a token the pool will not take cannot be launched, and its mint would be left over.
    const poolConfig = await ledger.account(await poolConfigAddress());
    if (!poolConfig) throw new FlowError('NO_POOL', 'token', 'The shielded pool was not found on this ledger.');
    if (!anybodyMayAddATokenToThePool(poolConfig)) throw new FlowError('POOL_CLOSED_TO_NEW_TOKENS', 'token', 'The shielded pool does not let just anybody add a token right now. A new token cannot be launched until it does.');
    const cost = await launchCost(ledger);
    if ((await ledger.balance(wallet.address)) < cost) throw new FlowError('NOT_ENOUGH_SOL', 'token', `A launch costs about ${cost} lamports, most of it what the accounts it creates must hold. This wallet holds less.`);
    const made = await launchMintInstructions(wallet.address, drawMintSeed(), await ledger.rent(MINT_BYTES));
    mint = made.mint;
    token = (await land(wallet, ledger, 'token', [...made.instructions, await poolAccountInstruction(wallet.address, mint)], COMPUTE_UNITS.mint + COMPUTE_UNITS.poolAccount, options)).signature;
  }
  tell('token', 'done', token || undefined);

  tell('market', 'begun');
  const notes = [drawCreationNote(), drawCreationNote()] as const;
  const keys = await wallet.depositKeys(notes.map((note) => note.context));
  const creation = await marketCreationInstructions(
    config.program,
    wallet.address,
    { transactionViewingKey: (context) => keys.transactionViewingKey(context), shieldedAddress: () => wallet.shielded },
    { mint, bps: form.bps, name: form.name, symbol: form.symbol, link: form.link, serviceViewingKey: config.service.viewingPublicKey.toBytes(), platformOwnerHash: config.platform.ownerHash(), notes },
  );
  // Both or neither: a market whose supply did not arrive could never be opened, and its mint could make no other.
  const market = await land(wallet, ledger, 'market', [creation.create, creation.deposit], COMPUTE_UNITS.createMarket + COMPUTE_UNITS.deposit, options);
  tell('market', 'done', market.signature);

  tell('address', 'begun');
  // The service pays a creator's share only to an address it has been told. A launch does not fail for it.
  const registered = await site.register(wallet.shielded).catch(() => false);
  tell('address', 'done');

  tell('opening', 'begun');
  const opening = await openMarket(wallet, ledger, site, mint, options, config);
  tell('opening', 'done', opening.signature);
  return { mint, market: creation.market.account, signatures: { token, market: market.signature, opening: opening.signature }, registered };
}

/* ------------------------------------------------------------------ */
/* A purchase                                                          */
/* ------------------------------------------------------------------ */

/**
 * The limit of an order, from the price of an estimate and how far the
 * order may be filled from it, in hundredths of a percent. An order is
 * filled at the market's true price or not at all, so a limit above the
 * estimate costs nothing by itself: it says how far the market may have
 * moved, and how far what is shown may be from the market as it is. What is
 * shown is rounded down, so a limit that is the estimate itself is often
 * not filled.
 */
export function limitWithTolerance(side: Side, price: bigint, toleranceBps: number): bigint {
  if (!Number.isInteger(toleranceBps) || toleranceBps < 0 || toleranceBps > 5_000) throw new RangeError('a tolerance is 0 to 50 percent, in hundredths of a percent');
  if (price <= 0n) throw new RangeError('a price is an amount');
  const part = BigInt(toleranceBps);
  return side === 'buy' ? price + (price * part + 9_999n) / 10_000n : price - (price * part) / 10_000n;
}

/** Local review snapshot. Its slot comes from the wallet's ledger, never the quote service. */
type Quoted = Readonly<Extract<Estimate, { quoted: true }>>;
export type OrderReview = Readonly<{
  mint: Address; side: Side; amount: bigint; estimate: Quoted;
  slot: bigint; lastSlot: bigint; limit: bigint; toleranceBps: number;
}>;

const u64 = (value: bigint): boolean => typeof value === 'bigint' && value >= 0n && value < (1n << 64n);

/** Build the exact economic terms to display before asking for approval. */
export function reviewOrder(mint: Address, side: Side, amount: bigint, quote: Estimate, slot: bigint, toleranceBps: number, goodForSlots: bigint): OrderReview {
  if (!quote.quoted) throw new FlowError('NOT_QUOTED', 'order', 'No order of this size can be filled right now.', quote.why);
  const { out, fee, change, price, graduates } = quote;
  if (!isAddress(mint) || (side !== 'buy' && side !== 'sell') || ![amount, slot, goodForSlots, out, fee, change, price].every(u64)
      || !amount || !out || !price || typeof graduates !== 'boolean' || !goodForSlots || goodForSlots > 1_000_000n
      || !u64(slot + goodForSlots) || !Number.isInteger(toleranceBps) || toleranceBps < 0 || toleranceBps > 5_000) {
    throw new FlowError('BAD_FORM', 'order', 'Invalid quote or order duration.');
  }
  // Match profile.fill exactly. Graduation returns unused SOL before buy price rounding.
  const used = amount - change;
  if (side === 'buy'
    ? used <= fee || (change > 0n && !graduates) || price !== (used * PRICE_UNIT + out - 1n) / out
    : graduates || change !== 0n || !u64(out + fee) || price !== out * PRICE_UNIT / amount) {
    throw new FlowError('NOT_QUOTED', 'order', 'The quote price does not match the amounts. Request a new estimate.');
  }
  const limit = limitWithTolerance(side, price, toleranceBps);
  if (!u64(limit)) throw new FlowError('BAD_FORM', 'order', 'The order limit is out of range.');
  const estimate = Object.freeze({ quoted: true as const, out, fee, change, price, graduates });
  return Object.freeze({ mint, side, amount, estimate, slot, lastSlot: slot + goodForSlots, limit, toleranceBps });
}

export interface BuyOptions extends FlowClock {
  /** Pass the snapshot shown to and explicitly approved by the wallet owner. */
  readonly approved: OrderReview;
}

/** Never derive the signed limit or extend the deadline from a second service response. */
async function checkedOrder(ledger: EngineLedger, site: EngineSite, mint: Address, side: Side, amount: bigint, approved: OrderReview): Promise<OrderReview> {
  if (!approved || !Object.isFrozen(approved) || !Object.isFrozen(approved.estimate)
      || approved.mint !== mint || approved.side !== side || approved.amount !== amount
      || !u64(approved.slot) || !u64(approved.lastSlot)) {
    throw new FlowError('BAD_FORM', 'order', 'Review the exact market, direction and amount before signing.');
  }
  const review = reviewOrder(mint, side, amount, approved.estimate, approved.slot, approved.toleranceBps, approved.lastSlot - approved.slot);
  if (review.limit !== approved.limit) throw new FlowError('BAD_FORM', 'order', 'The approved limit changed.');
  const fresh = await site.quote(mint, side, amount);
  if (!fresh.quoted) throw new FlowError('NOT_QUOTED', 'order', 'No order of this size can be filled right now.', fresh.why);
  const q = review.estimate;
  if (fresh.out !== q.out || fresh.price !== q.price || fresh.change !== q.change || fresh.fee !== q.fee || fresh.graduates !== q.graduates) {
    throw new FlowError('NOT_QUOTED', 'order', 'The quote changed. Review a new estimate before signing.');
  }
  const now = await ledger.slot();
  if (!u64(now) || now < review.slot || now > review.lastSlot) {
    throw new FlowError('NOT_QUOTED', 'order', 'This estimate expired or its slot is unavailable. Review a new estimate.');
  }
  return review;
}

/** A public order that is on the ledger. */
export interface Bought extends Landed {
  /** What the order's note commits to. Its maker keeps it: with it the order is found again. */
  readonly orderHash: Uint8Array;
  readonly terms: OrderTerms;
  readonly lamports: bigint;
  /** The blinding of the order's note. Its maker keeps it: it is needed to have the order paid back. */
  readonly blinding: Uint8Array;
  /** The commitment of the order's note. With the terms, its maker learns from it what became of the order (`whatBecame`). */
  readonly orderNote: Uint8Array;
  /** What this site said the order would get when it was made. */
  readonly estimate: Extract<Estimate, { quoted: true }>;
}

/** What a public order costs besides what it holds: the pool's fee for a deposit and the fee of its transaction, at most. */
const ORDER_FEES = 20_000n;

/**
 * A purchase: asks this site what the lamports would get, makes a public
 * order whose limit is that estimate and a tolerance, and sends it. The
 * service fills it at the market's true price if that is within the limit;
 * what it buys is paid to the wallet's shielded address. An order that is not
 * filled by its last slot is paid back to that address by the service, whole,
 * when the service next has nothing else to do: `paid` finds the note. Until
 * then the lamports are in a note of the market's address. While the order is
 * good, the engine's program lets them go nowhere but into a fill within the
 * order's limit; after its last slot, nowhere but back.
 */
export async function buy(wallet: EngineWallet, ledger: EngineLedger, site: EngineSite, config: EngineConfig, mint: Address, lamports: bigint, options: BuyOptions): Promise<Bought> {
  const { estimate, limit, lastSlot } = await checkedOrder(ledger, site, mint, 'buy', lamports, options.approved);
  if ((await ledger.balance(wallet.address)) < lamports + ORDER_FEES) throw new FlowError('NOT_ENOUGH_SOL', 'order', 'This wallet does not hold what the order holds and its fees.');
  const terms: OrderTerms = { side: 'buy', limit, lastSlot, nonce: drawNonce(), pay: wallet.shielded };
  const commitment = orderHash(terms);
  const blinding = drawBlinding();
  const market = await marketAddress(config.program, mint, config.service.viewingPublicKey.toBytes());
  const order = await publicOrderInstruction(config.program, wallet.address, await wallet.depositKeys([commitment]), {
    market,
    terms,
    lamports,
    blinding,
    salt: drawSalt(),
    viewTag: drawViewTag(),
  });
  const landed = await land(wallet, ledger, 'order', [order.instruction], COMPUTE_UNITS.deposit, options);
  return { ...landed, orderHash: order.built.orderHash, terms, lamports, blinding, orderNote: publicOrderNote(config.program, { market, terms, lamports, blinding }), estimate };
}

/* ------------------------------------------------------------------ */
/* A sale                                                              */
/* ------------------------------------------------------------------ */

/** What a wallet takes from outside to spend a note: see `spend.ts`. The proof it has made itself. */
export interface SpendMeans {
  /** Where the note is in the pool's tree, and that its nullifier is in no tree: from the pool's indexer. */
  readonly proofs: NoteProofs;
}

export interface SellOptions extends BuyOptions {
  /** For how long the pool takes the transaction, in seconds from now. Ten minutes where nothing is said. */
  readonly takenForSeconds?: number;
}

/** An order made of a note that is on the ledger. */
export interface Sold extends Landed {
  readonly orderHash: Uint8Array;
  readonly terms: OrderTerms;
  /** How much of the note the order holds, in base units of the token. */
  readonly amount: bigint;
  /** What the rest of the note is: it came back to the wallet as a note of its own, in this same transaction. */
  readonly rest: bigint;
  /**
   * The 32 bytes that were drawn for this transaction. With the note that was spent they make the order's note
   * and the rest again: paying the order back needs the order's note, as it needs a purchase's blinding.
   */
  readonly seed: Uint8Array;
  /** The commitment of the order's note. With the terms, its maker learns from it what became of the order (`whatBecame`). */
  readonly orderNote: Uint8Array;
  /** What this site said the order would get when it was made. */
  readonly estimate: Extract<Estimate, { quoted: true }>;
}

/**
 * A sale: an order made of a note of the market's token that the wallet
 * holds, for some of the note or all of it. This site is asked what the
 * tokens would get; the order's limit is that estimate less a tolerance. The
 * wallet states the transaction, signs its digest, has it proved by the
 * pool's prover, and sends it through the engine's door for a wallet's own
 * notes. The service fills
 * the order at the market's true price if that is at least the limit, and
 * pays the SOL to the wallet's shielded address; the rest of the note is the
 * wallet's again at once. An order that is not filled by its last slot is
 * paid back as a purchase is.
 *
 * An order made of a note names nobody on the ledger, not even to the
 * service: the service reads the orders of the addresses it was told and no
 * other. So it is told the wallet's shielded address first, as a creator's
 * is; an order it cannot read is never filled and never paid back by it.
 *
 * The transaction does not name the market's account. To find the rest and
 * to see the note as spent, `paid` is told the signature this returns.
 */
export async function sell(wallet: EngineWallet, ledger: EngineLedger, site: EngineSite, config: EngineConfig, mint: Address, note: PaidNote, amount: bigint, options: SellOptions, means: SpendMeans): Promise<Sold> {
  if (!wallet.keys || !wallet.signMessage || !wallet.prove) throw new FlowError('NO_KEYS', 'order', 'This wallet cannot spend a note: it holds no keys of the pool, cannot sign a message, or cannot have a proof made.');
  if (note.asset !== mint || note.ring !== config.program) throw new FlowError('BAD_FORM', 'order', 'A sale is made of a note of the market\'s own token in the engine\'s ring.');
  if (note.spent) throw new FlowError('BAD_FORM', 'order', 'This note was spent.');
  if (amount <= 0n || amount > note.amount) throw new FlowError('BAD_FORM', 'order', 'A sale is of some of the note, or of all of it.');
  const taken = options.takenForSeconds ?? 600;
  if (!Number.isInteger(taken) || taken < 30 || taken > 86_400) throw new FlowError('BAD_FORM', 'order', 'The pool takes a transaction for thirty seconds to a day.');
  const { estimate, limit, lastSlot } = await checkedOrder(ledger, site, mint, 'sell', amount, options.approved);
  if ((await ledger.balance(wallet.address)) < ORDER_FEES) throw new FlowError('NOT_ENOUGH_SOL', 'order', 'This wallet does not hold the fees of the transaction.');
  if (!(await site.register(wallet.shielded))) throw new FlowError('NOT_REGISTERED', 'order', 'The service did not take this wallet\'s shielded address: it could not read the order.');
  // The pool's number for the token: the notes the order makes name their token by it.
  const record = await ledger.account(await poolNumberAddress(mint));
  const number = record === null ? null : readPoolNumber(record, mint);
  if (number === null) throw new FlowError('NO_POOL', 'order', 'The shielded pool has not taken this token in.');
  const terms: OrderTerms = { side: 'sell', limit, lastSlot, nonce: drawNonce(), pay: wallet.shielded };
  const order: NoteOrder = {
    program: config.program,
    payer: wallet.address,
    spent: note.input,
    number,
    maker: wallet.shielded,
    market: await marketAddress(config.program, mint, config.service.viewingPublicKey.toBytes()),
    terms,
    amount,
    seed: drawElement(),
    tags: [drawViewTag(), drawViewTag()],
    expiryUnixTs: BigInt(Math.floor(Date.now() / 1000) + taken),
  };
  const outputs = noteOrderOutputs(order);
  const first = note.input.nullifier();
  // The key of this transaction: the wallet's key holder derives it and hands it out for this one sealing.
  const [tx] = await wallet.keys.transactionKeys([{ viewingPublicKey: wallet.shielded.viewingPublicKey, firstNullifier: first }]);
  if (tx === undefined) throw new FlowError('NO_KEYS', 'order', 'This wallet did not hand out the key of the transaction.');
  let inputs;
  try {
    inputs = noteOrderInputs(order, outputs, seal(tx, outputs.made));
  } finally {
    tx.destroy();
  }
  let instruction: Instruction;
  try {
    const where = await means.proofs({ hash: note.input.hash(), nullifier: first, leaf: note.leaf });
    const sign = wallet.signMessage.bind(wallet);
    const prove = wallet.prove.bind(wallet);
    const assembled = await assembleNoteOrder(inputs, config.program, { signingPublicKey: wallet.shielded.signingPublicKey, sign }, where);
    instruction = await noteOrderInstruction(config.program, wallet.address, assembled, await prove(assembled));
  } catch (error) {
    throw new FlowError('NOT_PROVED', 'order', 'The transaction of the pool could not be stated and proved.', saidBy(error));
  }
  const landed = await land(wallet, ledger, 'order', [instruction], COMPUTE_UNITS.ownNotes, options);
  return { ...landed, orderHash: orderHash(terms), terms, amount, rest: note.amount - amount, seed: order.seed, orderNote: orderNoteOf(outputs), estimate };
}

/** The commitment of the note an order of a note makes for the market: the first of the notes it makes. */
function orderNoteOf(outputs: ReturnType<typeof noteOrderOutputs>): Uint8Array {
  const first = outputs.made[0];
  if (first === undefined) throw new FlowError('BAD_FORM', 'order', 'An order makes a note for the market.');
  return first.hash(POOL_TREE);
}

/* ------------------------------------------------------------------ */
/* A purchase from inside the pool                                     */
/* ------------------------------------------------------------------ */

/** An order to buy, made of a note of SOL that is on the ledger. */
export interface BoughtWithNote extends Landed {
  readonly orderHash: Uint8Array;
  readonly terms: OrderTerms;
  /** How many lamports of the note the order holds. */
  readonly lamports: bigint;
  /** What the rest of the note is: it came back to the wallet as a note of its own, in this same transaction. */
  readonly rest: bigint;
  /** The 32 bytes that were drawn for this transaction: with the note that was spent they make the order's note and the rest again. */
  readonly seed: Uint8Array;
  /** The commitment of the order's note. With the terms, its maker learns from it what became of the order (`whatBecame`). */
  readonly orderNote: Uint8Array;
  /** What this site said the order would get when it was made. */
  readonly estimate: Extract<Estimate, { quoted: true }>;
}

/**
 * A purchase from inside the pool: an order to buy, made of a note of SOL
 * the wallet holds in the engine's ring. What a sale brought, a creator's
 * fees or an order that came back buys again without a lamport of it
 * leaving the pool: the order's note is the market's, the rest of the note
 * is the wallet's again at once, and what the order buys is paid to the
 * wallet's shielded address when the service fills it. No amount of it
 * stands on the ledger. What does is that this wallet paid for a
 * transaction of the engine's ring, and when.
 *
 * As for a sale, the service is told the wallet's shielded address first: an
 * order made of a note names nobody on the ledger, and the service reads the
 * orders of the addresses it was told. And as for a sale, `paid` is told the
 * signature this returns to see the note as spent and to find the rest.
 */
export async function buyWithNote(wallet: EngineWallet, ledger: EngineLedger, site: EngineSite, config: EngineConfig, mint: Address, note: PaidNote, lamports: bigint, options: SellOptions, means: SpendMeans): Promise<BoughtWithNote> {
  if (!wallet.keys || !wallet.signMessage || !wallet.prove) throw new FlowError('NO_KEYS', 'order', 'This wallet cannot spend a note: it holds no keys of the pool, cannot sign a message, or cannot have a proof made.');
  if (String(note.asset) !== String(SOL_MINT) || note.ring !== config.program) throw new FlowError('BAD_FORM', 'order', 'A purchase from inside the pool is made of a note of SOL in the engine\'s ring.');
  if (note.spent) throw new FlowError('BAD_FORM', 'order', 'This note was spent.');
  if (lamports <= 0n || lamports > note.amount) throw new FlowError('BAD_FORM', 'order', 'A purchase is made of some of the note, or of all of it.');
  const taken = options.takenForSeconds ?? 600;
  if (!Number.isInteger(taken) || taken < 30 || taken > 86_400) throw new FlowError('BAD_FORM', 'order', 'The pool takes a transaction for thirty seconds to a day.');
  const { estimate, limit, lastSlot } = await checkedOrder(ledger, site, mint, 'buy', lamports, options.approved);
  if ((await ledger.balance(wallet.address)) < ORDER_FEES) throw new FlowError('NOT_ENOUGH_SOL', 'order', 'This wallet does not hold the fees of the transaction.');
  if (!(await site.register(wallet.shielded))) throw new FlowError('NOT_REGISTERED', 'order', 'The service did not take this wallet\'s shielded address: it could not read the order.');
  const terms: OrderTerms = { side: 'buy', limit, lastSlot, nonce: drawNonce(), pay: wallet.shielded };
  const made: NoteOrder = {
    program: config.program,
    payer: wallet.address,
    spent: note.input,
    maker: wallet.shielded,
    market: await marketAddress(config.program, mint, config.service.viewingPublicKey.toBytes()),
    terms,
    amount: lamports,
    seed: drawElement(),
    tags: [drawViewTag(), drawViewTag()],
    expiryUnixTs: BigInt(Math.floor(Date.now() / 1000) + taken),
  };
  const outputs = noteOrderOutputs(made);
  const first = note.input.nullifier();
  const [tx] = await wallet.keys.transactionKeys([{ viewingPublicKey: wallet.shielded.viewingPublicKey, firstNullifier: first }]);
  if (tx === undefined) throw new FlowError('NO_KEYS', 'order', 'This wallet did not hand out the key of the transaction.');
  let inputs;
  try {
    inputs = noteOrderInputs(made, outputs, seal(tx, outputs.made));
  } finally {
    tx.destroy();
  }
  let instruction: Instruction;
  try {
    const place = await means.proofs({ hash: note.input.hash(), nullifier: first, leaf: note.leaf });
    const assembled = await assembleNoteOrder(inputs, config.program, { signingPublicKey: wallet.shielded.signingPublicKey, sign: wallet.signMessage.bind(wallet) }, place);
    instruction = await noteOrderInstruction(config.program, wallet.address, assembled, await wallet.prove(assembled));
  } catch (error) {
    throw new FlowError('NOT_PROVED', 'order', 'The transaction of the pool could not be stated and proved.', saidBy(error));
  }
  const landed = await land(wallet, ledger, 'order', [instruction], COMPUTE_UNITS.ownNotes, options);
  return { ...landed, orderHash: orderHash(terms), terms, lamports, rest: note.amount - lamports, seed: made.seed, orderNote: orderNoteOf(outputs), estimate };
}

/* ------------------------------------------------------------------ */
/* Lamports out of the pool                                            */
/* ------------------------------------------------------------------ */

/** How lamports are taken out. */
export interface TakeOutOptions extends FlowClock {
  /** How long the pool takes the transaction, in seconds from now. Ten minutes, where it is not said. */
  readonly takenForSeconds?: number;
}

/** Lamports that left the pool. */
export interface TakenOut extends Landed {
  /** The lamports that left, and the address on the ledger that got them. */
  readonly lamports: bigint;
  readonly to: Address;
  /** What the rest of the note is: it came back to the wallet as a note of its own, in this same transaction. */
  readonly rest: bigint;
  /** The 32 bytes that were drawn for this transaction: with the note that was spent they make the rest again. */
  readonly seed: Uint8Array;
}

/**
 * Lamports out of the pool: a note of SOL that the wallet holds in the
 * engine's ring -- what a sale brought, a creator's fees, an order that was
 * paid back -- is spent, some of it or all goes to an address on the ledger,
 * and the rest is the wallet's again as a note. The wallet states the
 * transaction, signs its digest, has it proved by the pool's prover, and
 * sends it through the engine's door for a wallet's own notes. Nobody else
 * has a part in it: no market, and not the service.
 *
 * The ledger shows the address and the amount to anybody. Whoever watches
 * can tell that this wallet's transaction took that much out of the pool,
 * not which note it was or where that note came from.
 *
 * To find the rest and to see the note as spent, `paid` is told the
 * signature this returns.
 */
export async function takeOut(wallet: EngineWallet, ledger: EngineLedger, config: EngineConfig, note: PaidNote, lamports: bigint, to: Address, options: TakeOutOptions, means: SpendMeans): Promise<TakenOut> {
  if (!wallet.keys || !wallet.signMessage || !wallet.prove) throw new FlowError('NO_KEYS', 'exit', 'This wallet cannot spend a note: it holds no keys of the pool, cannot sign a message, or cannot have a proof made.');
  if (String(note.asset) !== String(SOL_MINT) || note.ring !== config.program) throw new FlowError('BAD_FORM', 'exit', 'What is taken out here is a note of SOL in the engine\'s ring.');
  if (note.spent) throw new FlowError('BAD_FORM', 'exit', 'This note was spent.');
  if (lamports <= 0n || lamports > note.amount) throw new FlowError('BAD_FORM', 'exit', 'Some of the note is taken out, or all of it.');
  if (!isAddress(to)) throw new FlowError('BAD_FORM', 'exit', 'The lamports go to an address of the ledger.');
  const taken = options.takenForSeconds ?? 600;
  if (!Number.isInteger(taken) || taken < 30 || taken > 86_400) throw new FlowError('BAD_FORM', 'exit', 'The pool takes a transaction for thirty seconds to a day.');
  // An address that holds nothing must get what the ledger wants an account to hold: it takes no smaller transfer.
  if (to !== wallet.address) {
    const [holds, least] = await Promise.all([ledger.balance(to), ledger.rent(0)]);
    if (holds === 0n && lamports < least) throw new FlowError('BAD_FORM', 'exit', `An address that holds nothing has to get at least ${least} lamports.`);
  }
  if ((await ledger.balance(wallet.address)) < ORDER_FEES) throw new FlowError('NOT_ENOUGH_SOL', 'exit', 'This wallet does not hold the fees of the transaction.');
  const exit: NoteExit = {
    program: config.program,
    payer: wallet.address,
    spent: note.input,
    owner: wallet.shielded,
    to,
    lamports,
    seed: drawElement(),
    tag: drawViewTag(),
    expiryUnixTs: BigInt(Math.floor(Date.now() / 1000) + taken),
  };
  const outputs = noteExitOutputs(exit);
  const first = note.input.nullifier();
  const [tx] = await wallet.keys.transactionKeys([{ viewingPublicKey: wallet.shielded.viewingPublicKey, firstNullifier: first }]);
  if (tx === undefined) throw new FlowError('NO_KEYS', 'exit', 'This wallet did not hand out the key of the transaction.');
  let inputs;
  try {
    inputs = noteExitInputs(exit, outputs, seal(tx, outputs.made));
  } finally {
    tx.destroy();
  }
  let instruction: Instruction;
  try {
    const where = await means.proofs({ hash: note.input.hash(), nullifier: first, leaf: note.leaf });
    const sign = wallet.signMessage.bind(wallet);
    const prove = wallet.prove.bind(wallet);
    const assembled = await assembleNoteOrder(inputs, config.program, { signingPublicKey: wallet.shielded.signingPublicKey, sign }, where);
    instruction = await noteExitInstruction(config.program, wallet.address, assembled, await prove(assembled), to);
  } catch (error) {
    throw new FlowError('NOT_PROVED', 'exit', 'The transaction of the pool could not be stated and proved.', saidBy(error));
  }
  const landed = await land(wallet, ledger, 'exit', [instruction], COMPUTE_UNITS.exit, options);
  return { ...landed, lamports, to, rest: note.amount - lamports, seed: exit.seed };
}

/* ------------------------------------------------------------------ */
/* A creator's fees                                                    */
/* ------------------------------------------------------------------ */

/**
 * A creator asks for her share of the fees: the service is told her shielded
 * address, which it pays to and to no other, and that the fees be paid out.
 * It pays them in a transaction of its own, when it next works.
 */
export async function askForFees(wallet: Pick<EngineWallet, 'shielded'>, site: EngineSite, mint: Address): Promise<{ readonly registered: boolean; readonly asked: FeesAsked }> {
  const registered = await site.register(wallet.shielded);
  return { registered, asked: await site.askForFees(mint) };
}

/* ------------------------------------------------------------------ */
/* What became of an order                                             */
/* ------------------------------------------------------------------ */

export type { Fate, KeptTerms } from './fate.js';

export interface BecameOptions {
  /** The slot to read back to: for the oldest of the orders, the slot it landed in. Nothing paid an order before that. */
  readonly sinceSlot?: bigint;
  /** How many pages of the market's history are read at most, `HISTORY_PAGE` transactions each. 5 by default. */
  readonly pages?: number;
}

/** What became of some orders of one market. */
export interface Became {
  /** One for each order, in the order they were named. */
  readonly fates: readonly Fate[];
  /** How many transactions of the market were read. */
  readonly transactions: number;
  /** The reading stopped at its number of pages: an order that reads as not paid may have been paid before that. */
  readonly more: boolean;
}

/**
 * What became of orders a wallet made at one market: filled, paid back, or
 * neither yet. The market's history is read as `paid` reads it, and each
 * order is looked for by the tags the service publishes what it pays that
 * order under (`fate.ts`). Nothing is opened, so no key is needed, and the
 * service is not asked. The node that is asked learns that somebody reads
 * this market's transactions, as anybody may.
 */
export async function whatBecame(ledger: EngineLedger, config: EngineConfig, mint: Address, orders: readonly KeptTerms[], options: BecameOptions = {}): Promise<Became> {
  const pages = options.pages ?? 5;
  if (!Number.isInteger(pages) || pages < 1 || pages > 100) throw new FlowError('BAD_FORM', 'fates', 'A history is read a number of pages at a time.');
  const since = options.sinceSlot ?? 0n;
  const market = await marketAddress(config.program, mint, config.service.viewingPublicKey.toBytes());
  const listed: string[] = [];
  let before: string | undefined;
  let more = false;
  for (let page = 0; ; page++) {
    if (page === pages) {
      more = true;
      break;
    }
    const entries = await ledger.history(market.account, HISTORY_PAGE, before);
    const within = entries.filter((entry) => entry.slot >= since);
    for (const entry of within) if (!entry.failed) listed.push(entry.signature);
    const last = entries[entries.length - 1];
    if (last === undefined || entries.length < HISTORY_PAGE || within.length < entries.length) break;
    before = last.signature;
  }
  // The oldest first: the transaction that paid an order is the oldest one that carries a tag of it.
  const read: LedgerTransaction[] = [];
  for (const signature of listed.reverse()) {
    const transaction = await ledger.transaction(signature);
    if (transaction === null) throw new FlowError('NOT_READ', 'fates', 'The ledger did not hand out a transaction of the market that it listed.', signature);
    read.push(transaction);
  }
  return { fates: await fatesOf(orders, read, config.program, POOL, await ledger.slot()), transactions: read.length, more };
}

/* ------------------------------------------------------------------ */
/* What a wallet was paid                                              */
/* ------------------------------------------------------------------ */

/** How many transactions of a market's history are asked for at a time: what this site's relay hands out in one answer. */
export const HISTORY_PAGE = 10;

export interface PaidOptions {
  /**
   * The slot to read back to: transactions that landed before it are not read. For an order, the slot it landed
   * in: nothing paid it before that. 0 reads back to the market's creation.
   */
  readonly sinceSlot?: bigint;
  /** How many pages of the market's history are read at most, `HISTORY_PAGE` transactions each. 5 by default. */
  readonly pages?: number;
  /**
   * Transactions of the wallet's own in the engine's ring, by signature: they are read too, in whatever order
   * they are named. An order made of a note does not name the market's account, so the market's history does
   * not hold it; what it spent and what it gave back are found only where the wallet says which transaction it
   * was.
   */
  readonly own?: readonly string[];
}

/** A note a market paid a wallet. */
export interface MarketNote extends PaidNote {
  /** It is an order paid back: the transaction that made it went through the engine's refund door. */
  readonly paidBack: boolean;
}

/** What a wallet found of what a market paid it. */
export interface Paid {
  /** Its notes, in the order the pool's tree has them: what an order bought, change, an order paid back, a creator's fees. */
  readonly notes: readonly MarketNote[];
  /** What the unspent ones add up to: base units of the market's token, and lamports. A market pays in nothing else. */
  readonly tokens: bigint;
  readonly lamports: bigint;
  /** The pool's number for the market's token. */
  readonly number: bigint;
  /** How many transactions were read, the market's and the wallet's own, and how many outputs of them were tried. */
  readonly transactions: number;
  readonly tried: number;
  /** The reading stopped at its number of pages: older transactions of the market, if there are any, were not read. */
  readonly more: boolean;
}

/**
 * What a market paid a wallet: the notes the wallet's own viewing key opens
 * among the outputs of the market's transactions, read from the ledger and
 * held against it by the pool's SDK (`notes.ts`). Every delivery of the
 * service writes to the market's account, so the market's history is where
 * its payments are; an order itself does not name that account.
 *
 * The service is not asked and learns nothing from this. The node that is
 * asked learns that somebody reads this market's transactions, as anybody
 * may, and not which outputs opened.
 */
export async function paid(wallet: Pick<EngineWallet, 'keys'>, ledger: EngineLedger, config: EngineConfig, mint: Address, options: PaidOptions = {}): Promise<Paid> {
  if (!wallet.keys) throw new FlowError('NO_KEYS', 'notes', 'This wallet cannot read notes: it holds no keys of the pool.');
  const pages = options.pages ?? 5;
  if (!Number.isInteger(pages) || pages < 1 || pages > 100) throw new FlowError('BAD_FORM', 'notes', 'A history is read a number of pages at a time.');
  const since = options.sinceSlot ?? 0n;
  // The pool's number for the token: a note names its token by it, and the pool's SDK resolves it through this.
  const record = await ledger.account(await poolNumberAddress(mint));
  const number = record === null ? null : readPoolNumber(record, mint);
  if (number === null) throw new FlowError('NO_POOL', 'notes', 'The shielded pool has not taken this token in.');
  const market = await marketAddress(config.program, mint, config.service.viewingPublicKey.toBytes());
  const signatures: string[] = [];
  let before: string | undefined;
  let more = false;
  for (let page = 0; ; page++) {
    if (page === pages) {
      more = true;
      break;
    }
    const entries = await ledger.history(market.account, HISTORY_PAGE, before);
    const within = entries.filter((entry) => entry.slot >= since);
    for (const entry of within) if (!entry.failed) signatures.push(entry.signature);
    const last = entries[entries.length - 1];
    if (last === undefined || entries.length < HISTORY_PAGE || within.length < entries.length) break;
    before = last.signature;
  }
  // Oldest first, as the ledger has them: a note is spent by a transaction after the one that made it.
  const taken: LedgerTransaction[] = [];
  for (const signature of signatures.reverse()) {
    const transaction = await ledger.transaction(signature);
    if (transaction === null) throw new FlowError('NOT_READ', 'notes', 'The ledger did not hand out a transaction of the market that it listed.', signature);
    taken.push(transaction);
  }
  // The wallet's own transactions, after the market's. Their order does not matter to what is found: the pool's
  // SDK finds a note spent whichever it is given first, the transaction that made it or the one that spent it.
  const listed = new Set(signatures);
  for (const signature of options.own ?? []) {
    if (listed.has(signature)) continue;
    const transaction = await ledger.transaction(signature);
    if (transaction === null) throw new FlowError('NOT_READ', 'notes', 'The ledger does not have a transaction this wallet says it sent.', signature);
    if (transaction.failed || transaction.slot < since) continue;
    listed.add(signature);
    taken.push(transaction);
  }
  const read: IndexedShieldedTransaction[] = [];
  const refunds = new Set<string>();
  for (const transaction of taken) {
    read.push(...shieldedTransactions(transaction, POOL));
    if (paidBack(transaction, config.program)) refunds.add(transaction.signature);
  }
  const found = await readNotes(wallet.keys, read, [[number, mint]]);
  const notes: MarketNote[] = found.notes.map((note) => ({ ...note, paidBack: refunds.has(note.signature) }));
  const unspent = notes.filter((note) => !note.spent);
  const sum = (some: readonly PaidNote[]): bigint => some.reduce((total, note) => total + note.amount, 0n);
  return {
    notes,
    tokens: sum(unspent.filter((note) => note.asset === mint)),
    lamports: sum(unspent.filter((note) => note.asset === SOL_MINT)),
    number,
    transactions: taken.length,
    tried: found.tried,
    more,
  };
}
