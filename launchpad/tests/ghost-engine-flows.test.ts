/**
 * What a wallet does at the GHOST engine, on paper: a launch, a purchase, a
 * creator asking for her fees, each with a ledger and a site that answer as
 * this file tells them to. What the flows send is taken apart and read; what
 * they do when a ledger refuses, fails, or never confirms is held to what
 * they say they do. The same flows run on a real ledger, with the engine's
 * service, in `ghost-engine-launch.test.ts`.
 */
import { getTreeAddress } from '@heliuslabs/spr/addresses';
import type { TransactInstructionData } from '@heliuslabs/spr/interface';
import type { DoorInstruction } from '../shared/src/ghost-engine/doors.js';
import { ShieldedKeypair, SigningKey, X25519PublicKey, bytes32, ed25519DerivationMessage, initializePoseidon } from '@heliuslabs/spr/keypair';
import { AssetRegistry, LocalShieldedKeys, Mint, ProofInputUtxo, SOL_MINT, Utxo } from '@heliuslabs/spr/transaction';
import { type Address, type Blockhash, type Transaction, createKeyPairSignerFromPrivateKeyBytes, getAddressDecoder, getAddressEncoder, getSignatureFromTransaction, signBytes } from '@solana/kit';
import { beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { openingFixture } from './ghost-engine-opening.js';
import {
  type EngineLedger, type EngineWallet, type LaunchStep, reviewOrder, FlowError, HISTORY_PAGE, askForFees, buy, buyWithNote, derivedDepositKeys, land, launch, launchCost, launchFormProblem, limitWithTolerance, openMarket, paid,
  sell, type SpendMeans, takeOut,
} from '../shared/src/ghost-engine/flows.js';
import { COMPUTE_UNITS, SYSTEM_PROGRAM, TOKEN_PROGRAM, publicOrderInstruction } from '../shared/src/ghost-engine/instructions.js';
import { launchMintAddress, poolAccountAddress, poolConfigAddress, poolNumberAddress, readPoolNumber } from '../shared/src/ghost-engine/mint.js';
import { type LedgerTransaction, type PaidNote, readTransact } from '../shared/src/ghost-engine/notes.js';
import { SOL_ASSET, depositNoteHash, marketAddress, orderHash, publicOrderNote, ringElement } from '../shared/src/ghost-engine/order.js';
import { type Assembled, noteExitInputs, noteExitOutputs, noteOrderOutputs } from '../shared/src/ghost-engine/spend.js';
import { SUPPLY } from '../shared/src/ghost-engine/profile.js';
import { type EngineConfig, type EngineSite, EngineUnavailable, type Estimate, type Opening } from '../shared/src/ghost-engine/site.js';
import { addSignature } from '../shared/src/signing.js';
import { decompileMessage, messageBytesOf } from '../shared/src/tx.js';
import { emptyNullifierRoot, spendProof } from './ghost-engine-tree.js';

const decode = getAddressDecoder();
const encode = getAddressEncoder();
const hex = (bytes: Uint8Array): string => Buffer.from(bytes).toString('hex');
const PROGRAM = decode.decode(new Uint8Array(32).fill(84));
const POOL = 'ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW';
const ASSOCIATED = 'ATokenGPvbdGVxr1b2hvZbsiqW5xWH25efTNsLJA8knL';
const keypair = (n: number): ShieldedKeypair => ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(new Uint8Array(32).fill(n) as never));
const quick = { sleep: async () => undefined, pollMs: 400 };
/** The pool's configuration with only its last switch set: anybody may add a token. And with none set. */
const poolConfig = (open: boolean): Uint8Array => Uint8Array.from({ length: 166 }, (_, i) => (i === 0 ? 3 : i === 163 ? Number(open) : i === 164 ? 1 : 0));

let config: EngineConfig;

interface Told {
  /** The node refuses what it is sent, with these words. */
  refuse?: string;
  /** How a transaction ends on the ledger, by the order it was sent in: an error, or `null` for none. Absent: none. */
  ends?: readonly (string | null)[];
  /** The ledger never confirms anything, and time passes. */
  never?: boolean;
  /** How many times a transaction is asked for before the ledger has it. */
  after?: number;
  accounts?: ReadonlyMap<string, Uint8Array>;
  lamports?: bigint;
  /** What single addresses hold, where it is not what every address holds. */
  holds?: ReadonlyMap<string, bigint>;
  /** Transactions no history lists, by signature: a wallet's own. */
  others?: Readonly<Record<string, { readonly slot: bigint; readonly failed: boolean }>>;
  /** Every transaction that names the address somebody asks the history of, the newest first. */
  history?: readonly { readonly signature: string; readonly slot: bigint; readonly failed: boolean }[];
  /** Transactions the ledger lists and does not hand out. */
  lost?: readonly string[];
}

function ledgerThat(told: Told = {}) {
  const sent: Transaction[] = [];
  const asked = new Map<string, number>();
  /** What was asked of the history, and which transactions were asked for, in order. */
  const pages: string[] = [];
  const fetched: string[] = [];
  let resent = 0;
  let height = 100n;
  let hashes = 0;
  const ledger: EngineLedger = {
    // Another blockhash each time, as on a ledger: the same instruction sent twice is two transactions.
    lifetime: async () => ({ blockhash: decode.decode(new Uint8Array(32).fill(++hashes)) as string as Blockhash, lastValidBlockHeight: 150n }),
    async send(transaction) {
      if (told.refuse) throw new Error(told.refuse);
      sent.push(transaction);
      return getSignatureFromTransaction(transaction);
    },
    async resend() {
      resent += 1;
    },
    async outcome(signature) {
      const times = (asked.get(signature) ?? 0) + 1;
      asked.set(signature, times);
      if (told.never) {
        height += 30n;
        return null;
      }
      if (times < (told.after ?? 1)) return null;
      const which = sent.findIndex((t) => getSignatureFromTransaction(t) === signature);
      return { slot: 700n + BigInt(which), error: told.ends?.[which] ?? null };
    },
    blockHeight: async () => height,
    slot: async () => 5_000n,
    account: async (address) => told.accounts?.get(address) ?? createdMarkets.get(address) ?? null,
    balance: async (address) => told.holds?.get(address) ?? told.lamports ?? 1_000_000_000_000n,
    rent: async (bytes) => BigInt((128 + bytes) * 6_960),
    async history(address, limit, before) {
      pages.push(`${address} ${limit} ${before ?? '-'}`);
      const all = told.history ?? [];
      const from = before === undefined ? 0 : all.findIndex((entry) => entry.signature === before) + 1;
      return all.slice(from, from + limit);
    },
    async transaction(signature): Promise<LedgerTransaction | null> {
      fetched.push(signature);
      const other = told.others?.[signature];
      const entry = (told.history ?? []).find((one) => one.signature === signature) ?? (other === undefined ? undefined : { signature, ...other });
      // A transaction that ran nothing of the pool: there is nothing in it to try.
      return !entry || told.lost?.includes(signature) ? null : { signature, slot: entry.slot, failed: entry.failed, groups: [] };
    },
  };
  /** What was sent, each transaction as its instructions: the program of each, and its data. */
  const read = () => sent.map((t) => decompileMessage(messageBytesOf(t)).instructions.map((i) => ({ program: i.programAddress, data: Array.from(i.data ?? []), accounts: (i.accounts ?? []).map((a) => a.address) })));
  return { ledger, sent, read, pages, fetched, resent: () => resent, units: () => sent.map((t) => decompileMessage(messageBytesOf(t)).computeUnitLimit) };
}

async function walletOf(n: number, told: { noPlace?: boolean; noProof?: boolean } = {}): Promise<EngineWallet & { signed(): number; messages(): number[]; proved(): string[]; digests(): Uint8Array[]; stated(): Assembled[] }> {
  const signer = await createKeyPairSignerFromPrivateKeyBytes(new Uint8Array(32).fill(n));
  const keys = keypair(n);
  let signed = 0;
  const messages: number[] = [];
  const proved: string[] = [];
  const digests: Uint8Array[] = [];
  const stated: Assembled[] = [];
  return {
    // A proof that proves nothing: marked bytes where a proof goes, and what it was asked to be of.
    async prove(assembled) {
      proved.push(String((assembled.proverInputs as { circuit?: unknown }).circuit));
      stated.push(assembled);
      if (told.noProof) throw new Error('the prover is away');
      return { a: new Uint8Array(32).fill(0xa1), b: new Uint8Array(128).fill(0xb2), c: new Uint8Array(32).fill(0xc3), commitment: new Uint8Array(32).fill(0xd4), commitmentPok: new Uint8Array(32).fill(0xe5) } as never;
    },
    proved: () => proved,
    stated: () => stated,
    digests: () => digests,
    async signMessage(message) {
      messages.push(message.length);
      digests.push(Uint8Array.from(message));
      return new Uint8Array(await signBytes(signer.keyPair.privateKey, message));
    },
    messages: () => messages,
    address: signer.address,
    shielded: keys.shieldedAddress(),
    depositKeys: derivedDepositKeys(LocalShieldedKeys.fromKeypair(keys)),
    sign(transaction) {
      signed += 1;
      return addSignature(signer, transaction);
    },
    keys: LocalShieldedKeys.fromKeypair(keys),
    signed: () => signed,
  };
}

function siteThat(told: { quote?: Estimate; openings?: readonly (Opening | Error | ((mint: Address) => Promise<Opening>))[]; registers?: boolean | Error } = {}): EngineSite & { asked: string[] } {
  const asked: string[] = [];
  let openings = 0;
  return {
    asked,
    config: async () => config,
    market: async () => ({ shown: false, why: 'no_such_market' }),
    async quote(mint, side, amount) {
      asked.push(`quote ${mint} ${side} ${amount}`);
      return told.quote ?? { quoted: false, why: 'not_open' };
    },
    async opening(mint) {
      asked.push(`opening ${mint}`);
      const next = told.openings?.[Math.min(openings, (told.openings?.length ?? 1) - 1)] ?? { ready: false, why: 'the_supply_is_not_there' };
      openings += 1;
      if (next instanceof Error) throw next;
      if (typeof next === 'function') return next(mint as Address);
      return next;
    },
    async register(shielded) {
      asked.push(`register ${hex(shielded.toBytes()).length}`);
      if (told.registers instanceof Error) throw told.registers;
      return told.registers ?? true;
    },
    async askForFees(mint) {
      asked.push(`fees ${mint}`);
      return 'queued';
    },
  };
}

const createdMarkets = new Map<Address, Uint8Array>();
beforeEach(() => { createdMarkets.clear(); });

const openingFor = (creator: Address, signer: Address = creator, repeat = 1) => async (mint: Address): Promise<Opening> => {
  const { market, raw, handed } = await openingFixture(PROGRAM, mint, creator);
  createdMarkets.set(market, raw);
  const accounts = handed.accounts.map((a) => a.signer ? { ...a, key: hex(new Uint8Array(encode.encode(signer))) } : a);
  return { ready: true, instructions: Array.from({ length: repeat }, () => ({ ...handed, accounts })) };
};

beforeAll(async () => {
  await initializePoseidon();
  config = { program: PROGRAM, service: keypair(90).shieldedAddress(), platform: keypair(91).shieldedAddress() };
});

describe('a transaction of a flow', () => {
  it('is signed, sent, and stayed with until the ledger has confirmed it', async () => {
    const wallet = await walletOf(21);
    const { ledger, sent, units } = ledgerThat({ after: 3 });
    const landed = await land(wallet, ledger, 'order', [{ programAddress: PROGRAM, accounts: [], data: Uint8Array.of(9) }], 200_000, quick);
    expect(landed).toEqual({ signature: getSignatureFromTransaction(sent[0] as Transaction), slot: 700n });
    expect([sent.length, wallet.signed(), units()[0]]).toEqual([1, 1, 200_000]);
    // What it offers for its units is what the engine's own runs offer: a thousandth of a lamport each.
    expect(decompileMessage(messageBytesOf(sent[0] as Transaction)).priorityFeeLamports).toBe(200n);
  });

  it('says so when the node takes nothing, when the ledger fails it, and when it can no longer be confirmed', async () => {
    const wallet = await walletOf(21);
    const one = [{ programAddress: PROGRAM, accounts: [], data: Uint8Array.of(9) }];
    await expect(land(wallet, ledgerThat({ refuse: 'simulation failed: custom program error 0x1cf4' }).ledger, 'order', one, 200_000, quick)).rejects.toMatchObject({ code: 'NOT_SENT', step: 'order', said: expect.stringContaining('0x1cf4') });
    await expect(land(wallet, ledgerThat({ ends: ['{"InstructionError":[0,{"Custom":7413}]}'] }).ledger, 'market', one, 200_000, quick)).rejects.toMatchObject({ code: 'FAILED', step: 'market', said: expect.stringContaining('7413') });
    await expect(land(wallet, ledgerThat({ never: true }).ledger, 'opening', one, 200_000, quick)).rejects.toMatchObject({ code: 'EXPIRED', step: 'opening' });
  });

  it('is sent again while it waits, since a network may drop what it was sent once', async () => {
    const wallet = await walletOf(21);
    const at = ledgerThat({ after: 12 });
    await land(wallet, at.ledger, 'order', [{ programAddress: PROGRAM, accounts: [], data: Uint8Array.of(9) }], 200_000, quick);
    expect(at.resent()).toBe(2);
    expect(at.sent.length).toBe(1);
  });
});

describe('the limit of an order', () => {
  it('is the estimate and a tolerance, rounded against whoever makes the order', () => {
    expect(limitWithTolerance('buy', 1_000n, 300)).toBe(1_030n);
    expect(limitWithTolerance('buy', 1_001n, 300)).toBe(1_032n);
    expect(limitWithTolerance('buy', 34_650_000_000n, 0)).toBe(34_650_000_000n);
    expect(limitWithTolerance('sell', 1_000n, 300)).toBe(970n);
    expect(limitWithTolerance('sell', 1_001n, 300)).toBe(971n);
    for (const no of [-1, 1.5, 5_001]) expect(() => limitWithTolerance('buy', 1_000n, no)).toThrow(RangeError);
    expect(() => limitWithTolerance('buy', 0n, 300)).toThrow(RangeError);
  });
});

describe('a launch form', () => {
  it('is refused here for what the GHOST program would refuse it for', () => {
    const good = { name: 'Ghost Cat', symbol: 'GCAT', link: 'https://example.org/gcat', bps: 300 } as const;
    expect(launchFormProblem(good)).toBeNull();
    expect(launchFormProblem({ ...good, link: '' })).toBeNull();
    expect(launchFormProblem({ ...good, name: 'x'.repeat(32), symbol: 'A1B2C3D4E5' })).toBeNull();
    expect(launchFormProblem({ ...good, name: '' })).toMatch(/name/);
    expect(launchFormProblem({ ...good, name: 'x'.repeat(33) })).toMatch(/name/);
    // 32 bytes, not 32 characters.
    expect(launchFormProblem({ ...good, name: 'ü'.repeat(17) })).toMatch(/name/);
    expect(launchFormProblem({ ...good, name: 'two\nlines' })).toMatch(/name/);
    for (const symbol of ['', 'gcat', 'G CAT', 'ABCDEFGHIJK', 'GÄT']) expect(launchFormProblem({ ...good, symbol }), symbol).toMatch(/symbol/);
    expect(launchFormProblem({ ...good, link: 'x'.repeat(201) })).toMatch(/link/);
    expect(launchFormProblem({ ...good, bps: 250 as never })).toMatch(/fee/);
  });
});

describe('a wallet\'s keys for a deposit', () => {
  it('are the keys of its shielded keypair, whether the pool\'s SDK holds that keypair or one signature of the wallet', async () => {
    const maker = keypair(33);
    const signer = await createKeyPairSignerFromPrivateKeyBytes(new Uint8Array(32).fill(33));
    const terms = { side: 'buy' as const, limit: 123_456_789n, lastSlot: 9_000n, nonce: 42n, pay: maker.shieldedAddress() };
    const order = { market: await marketAddress(PROGRAM, decode.decode(new Uint8Array(32).fill(72)), config.service.viewingPublicKey.toBytes()), terms, lamports: 2_000_000_000n, blinding: new Uint8Array(32).fill(1).fill(0, 0, 1), salt: new Uint8Array(16).fill(2), viewTag: new Uint8Array(32).fill(3).fill(0, 0, 1) };
    const derived = derivedDepositKeys(LocalShieldedKeys.fromKeypair(maker));
    const [own, asked] = [await publicOrderInstruction(PROGRAM, signer.address, maker, order), await publicOrderInstruction(PROGRAM, signer.address, await derived([orderHash(terms)]), order)];
    expect(hex(new Uint8Array(asked.instruction.data ?? []))).toBe(hex(new Uint8Array(own.instruction.data ?? [])));
    expect(asked.instruction.accounts).toEqual(own.instruction.accounts);
    // What a wallet extension gives a page is one signature, over the pool's derivation message. The keys the pool's
    // SDK derives from it are the same keys: the same address, and the same order byte for byte.
    const signature = new Uint8Array(await signBytes(signer.keyPair.privateKey, ed25519DerivationMessage(bytes32(new Uint8Array(encode.encode(signer.address))))));
    const extension = LocalShieldedKeys.fromDerivationSeed({ solanaPublicKey: signer.address, derivationSeed: signature });
    expect(hex(extension.address().toBytes())).toBe(hex(maker.shieldedAddress().toBytes()));
    const through = await publicOrderInstruction(PROGRAM, signer.address, await derivedDepositKeys(extension)([orderHash(terms)]), order);
    expect(hex(new Uint8Array(through.instruction.data ?? []))).toBe(hex(new Uint8Array(own.instruction.data ?? [])));
    // A key that was not asked for beforehand is not made up.
    const other = { ...order, terms: { ...terms, nonce: 43n } };
    await expect(publicOrderInstruction(PROGRAM, signer.address, await derived([orderHash(terms)]), other)).rejects.toMatchObject({ code: 'NO_KEYS' });
  });
});

describe('a purchase', () => {
  const quote: Estimate = { quoted: true, out: 61_000_000_000_000n, fee: 60_000_000n, price: 32_786_886n, change: 0n, graduates: false };

  it('is one public order: its limit the estimate and the tolerance, good for so many slots, paid to the wallet\'s shielded address', async () => {
    const wallet = await walletOf(22);
    const mint = decode.decode(new Uint8Array(32).fill(72));
    const at = ledgerThat();
    const site = siteThat({ quote });
    const done = await buy(wallet, at.ledger, site, config, mint, 2_000_000_000n, { approved: reviewOrder(mint, 'buy', 2_000_000_000n, quote, 5_000n, 300, 750n), ...quick });
    expect(site.asked).toEqual([`quote ${mint} buy 2000000000`]);
    // (An address is held against another by its bytes: the test runner takes any two addresses of the pool's SDK for equal.)
    expect({ ...done.terms, pay: hex(done.terms.pay.toBytes()) }).toEqual({ side: 'buy', limit: 33_770_493n, lastSlot: 5_750n, nonce: done.terms.nonce, pay: hex(wallet.shielded.toBytes()) });
    expect([done.lamports, done.estimate, done.slot]).toEqual([2_000_000_000n, quote, 700n]);
    expect(hex(done.orderHash)).toBe(hex(orderHash(done.terms)));
    expect(done.blinding.length === 32 && done.blinding[0] === 0).toBe(true);
    // One transaction with one instruction of the GHOST program: a deposit into the ring, for the engine's units.
    const [sent] = at.read();
    expect(at.sent.length).toBe(1);
    expect(sent?.map((i) => [i.program, i.data.slice(0, 2)])).toEqual([[PROGRAM, [2, 18]]]);
    expect(sent?.[0]?.accounts).toContain(wallet.address);
    expect(at.units()).toEqual([COMPUTE_UNITS.deposit]);
    // And it is the order the wallet would build for those terms and what it drew: nothing else went into it.
    const own = await publicOrderInstruction(PROGRAM, wallet.address, await wallet.depositKeys([done.orderHash]), {
      market: await marketAddress(PROGRAM, mint, config.service.viewingPublicKey.toBytes()), terms: done.terms, lamports: done.lamports, blinding: done.blinding, salt: new Uint8Array(16), viewTag: new Uint8Array(32),
    });
    expect(own.built.orderHash).toEqual(done.orderHash);
    // What it hands back as the order's note is the note that deposit makes: of SOL, of those lamports, with the
    // terms on it, for the hidden owner the instruction publishes.
    expect(hex(done.orderNote)).toBe(hex(depositNoteHash(ringElement(PROGRAM), SOL_ASSET, 2_000_000_000n, done.orderHash, own.built.ownerUtxoHash)));
    const market = await marketAddress(PROGRAM, mint, config.service.viewingPublicKey.toBytes());
    expect(hex(done.orderNote)).toBe(hex(publicOrderNote(PROGRAM, { market, terms: done.terms, lamports: done.lamports, blinding: done.blinding })));
    expect(() => publicOrderNote(PROGRAM, { market, terms: done.terms, lamports: 0n, blinding: done.blinding })).toThrow(RangeError);
    expect(() => publicOrderNote(PROGRAM, { market, terms: done.terms, lamports: done.lamports, blinding: new Uint8Array(32).fill(1) })).toThrow(RangeError);
  });

  it('freezes the displayed terms and refuses replacement, expiry or a mismatched review before signing', async () => {
    const wallet = await walletOf(22);
    const mint = decode.decode(new Uint8Array(32).fill(72));
    const amount = 2_000_000_000n;
    const source = { ...quote };
    const approved = reviewOrder(mint, 'buy', amount, source, 5_000n, 300, 750n);
    expect(Object.isFrozen(approved) && Object.isFrozen(approved.estimate)).toBe(true);
    source.out = 50_000_000_000_000n;
    source.price = 40_000_000n;
    expect(approved.estimate).toEqual(quote);
    const at = ledgerThat();
    for (const changed of [source, { ...quote, fee: 1n }, { ...quote, price: quote.price + 1n }]) {
      await expect(buy(wallet, at.ledger, siteThat({ quote: changed }), config, mint, amount, { approved })).rejects.toMatchObject({ code: 'NOT_QUOTED' });
    }
    for (const invalid of [undefined, { ...approved }, Object.freeze({ ...approved, mint: PROGRAM }), Object.freeze({ ...approved, amount: 1n }),
      Object.freeze({ ...approved, side: 'sell' }), Object.freeze({ ...approved, limit: approved.limit + 1n })]) {
      await expect(buy(wallet, at.ledger, siteThat({ quote }), config, mint, amount, { approved: invalid as typeof approved })).rejects.toMatchObject({ code: 'BAD_FORM' });
    }
    for (const now of [4_999n, 5_751n]) {
      await expect(buy(wallet, { ...at.ledger, slot: async () => now }, siteThat({ quote }), config, mint, amount, { approved })).rejects.toMatchObject({ code: 'NOT_QUOTED' });
    }
    expect([at.sent.length, wallet.signed()]).toEqual([0, 0]);
  });

  it('checks exact price rounding and accounts for graduation change', () => {
    const mint = decode.decode(new Uint8Array(32).fill(72));
    const q = { quoted: true as const, price: 666_666_666_667n, graduates: true, out: 3n, fee: 1n, change: 8n };
    expect(reviewOrder(mint, 'buy', 10n, q, 100n, 0, 12n).limit).toBe(q.price);
    for (const invalid of [{ price: q.price - 1n }, { out: 0n }, { change: 9n }, { graduates: false }]) {
      expect(() => reviewOrder(mint, 'buy', 10n, { ...q, ...invalid }, 100n, 0, 12n)).toThrow(FlowError);
    }
    expect(() => reviewOrder(mint, 'sell', 10n, q, 100n, 0, 12n)).toThrow(FlowError);
  });

  it('sends nothing where this site gives no estimate, and nothing where the wallet does not hold what the order holds', async () => {
    const wallet = await walletOf(22);
    const mint = decode.decode(new Uint8Array(32).fill(72));
    const none = ledgerThat();
    await expect(buy(wallet, none.ledger, siteThat({ quote: { quoted: false, why: 'too_small' } }), config, mint, 2_000_000_000n, { approved: reviewOrder(mint, 'buy', 2_000_000_000n, quote, 5_000n, 300, 750n), ...quick })).rejects.toMatchObject({ code: 'NOT_QUOTED', said: 'too_small' });
    const poor = ledgerThat({ lamports: 2_000_000_000n });
    await expect(buy(wallet, poor.ledger, siteThat({ quote }), config, mint, 2_000_000_000n, { approved: reviewOrder(mint, 'buy', 2_000_000_000n, quote, 5_000n, 300, 750n), ...quick })).rejects.toMatchObject({ code: 'NOT_ENOUGH_SOL' });
    await expect(buy(wallet, none.ledger, siteThat({ quote }), config, mint, 2_000_000_000n, { approved: Object.freeze({ ...reviewOrder(mint, 'buy', 2_000_000_000n, quote, 5_000n, 300, 750n), lastSlot: 5_000n }), ...quick })).rejects.toMatchObject({ code: 'BAD_FORM' });
    expect([none.sent.length, poor.sent.length, wallet.signed()]).toEqual([0, 0, 0]);
  });
});

describe('a launch', () => {
  const form = { name: 'Ghost Cat', symbol: 'GCAT', link: '', bps: 300 } as const;
  const open = async (): Promise<Map<string, Uint8Array>> => new Map([[await poolConfigAddress(), poolConfig(true)]]);

  it('is three transactions its creator signs: the token, the market with its supply, the opening', async () => {
    const wallet = await walletOf(23);
    const at = ledgerThat({ accounts: await open() });
    const site = siteThat({ openings: [openingFor(wallet.address)] });
    const steps: string[] = [];
    const done = await launch(wallet, at.ledger, site, config, form, { ...quick, progress: (step: LaunchStep, state, signature) => steps.push(`${step} ${state}${signature ? ' signed' : ''}`) });
    expect(steps).toEqual(['token begun', 'token done signed', 'market begun', 'market done signed', 'address begun', 'address done', 'opening begun', 'opening done signed']);
    expect([at.sent.length, wallet.signed()]).toEqual([3, 3]);
    const [token, market, opening] = at.read();
    // The token: its account, the mint, the creator's token account, the whole supply, the pool's own account for it.
    expect(token?.map((i) => i.program)).toEqual([SYSTEM_PROGRAM, TOKEN_PROGRAM, ASSOCIATED, TOKEN_PROGRAM, POOL]);
    expect(token?.[4]?.data).toEqual([7]);
    expect(token?.[1]?.accounts[0]).toBe(done.mint);
    expect(token?.[4]?.accounts[5]).toBe(await poolAccountAddress(done.mint));
    // The market and its supply, both or neither: the creation, then the deposit of the two notes it names.
    expect(market?.map((i) => [i.program, i.data.slice(0, 2)])).toEqual([[PROGRAM, [4, 300 & 0xff]], [PROGRAM, [2, 18]]]);
    expect(market?.[0]?.accounts.slice(0, 3)).toEqual([done.market, wallet.address, done.mint]);
    expect(done.market).toBe((await marketAddress(PROGRAM, done.mint, config.service.viewingPublicKey.toBytes())).account);
    expect(new TextDecoder().decode(Uint8Array.from(market?.[0]?.data.slice(134) ?? []))).toBe('Ghost CatGCAT');
    // The opening: what the service handed out, sent as it is.
    const { handed } = await openingFixture(PROGRAM, done.mint, wallet.address);
    expect(opening).toEqual([{ program: PROGRAM, data: [...Buffer.from(handed.data, 'hex')], accounts: handed.accounts.map((a) => decode.decode(Buffer.from(a.key, 'hex'))) }]);
    expect(at.units()).toEqual([COMPUTE_UNITS.mint + COMPUTE_UNITS.poolAccount, COMPUTE_UNITS.createMarket + COMPUTE_UNITS.deposit, COMPUTE_UNITS.opening]);
    expect(site.asked).toEqual(['register 198', `opening ${done.mint}`]);
    expect(done.registered).toBe(true);
    expect(done.signatures).toEqual({ token: getSignatureFromTransaction(at.sent[0] as Transaction), market: getSignatureFromTransaction(at.sent[1] as Transaction), opening: getSignatureFromTransaction(at.sent[2] as Transaction) });
    expect(done.mint).toBe(await launchMintAddress(wallet.address, new TextDecoder().decode(Uint8Array.from(token?.[0]?.data.slice(44, 76) ?? []))));
  });

  it('sends nothing where the pool does not let anybody add a token, where the pool is not there, where the wallet cannot pay, and for a form the program would refuse', async () => {
    const wallet = await walletOf(23);
    const site = siteThat();
    const closed = ledgerThat({ accounts: new Map([[await poolConfigAddress(), poolConfig(false)]]) });
    await expect(launch(wallet, closed.ledger, site, config, form, quick)).rejects.toMatchObject({ code: 'POOL_CLOSED_TO_NEW_TOKENS', step: 'token' });
    const nowhere = ledgerThat();
    await expect(launch(wallet, nowhere.ledger, site, config, form, quick)).rejects.toMatchObject({ code: 'NO_POOL' });
    const poor = ledgerThat({ accounts: await open(), lamports: 14_000_000n });
    await expect(launch(wallet, poor.ledger, site, config, form, quick)).rejects.toMatchObject({ code: 'NOT_ENOUGH_SOL' });
    await expect(launch(wallet, ledgerThat({ accounts: await open() }).ledger, site, config, { ...form, symbol: 'gcat' }, quick)).rejects.toMatchObject({ code: 'BAD_FORM' });
    expect([closed.sent.length, nowhere.sent.length, poor.sent.length, wallet.signed(), site.asked.length]).toEqual([0, 0, 0, 0, 0]);
    // What a launch costs: what its five accounts must hold, and its fees.
    expect(await launchCost(poor.ledger)).toBe(BigInt((128 * 5 + 82 + 165 + 165 + 48 + 1008) * 6_960) + 100_000n);
  });

  it('stops at the step that did not get through, and says which', async () => {
    const wallet = await walletOf(23);
    const site = siteThat({ openings: [openingFor(wallet.address)] });
    const at = ledgerThat({ accounts: await open(), ends: [null, '{"InstructionError":[1,{"Custom":7010}]}'] });
    const steps: string[] = [];
    await expect(launch(wallet, at.ledger, site, config, form, { ...quick, progress: (step, state) => steps.push(`${step} ${state}`) })).rejects.toMatchObject({ code: 'FAILED', step: 'market' });
    expect(steps).toEqual(['token begun', 'token done', 'market begun']);
    expect([at.sent.length, site.asked.length]).toEqual([2, 0]);
  });

  it('does not fail for an address the service did not take, and is taken up again from a mint that is there', async () => {
    const wallet = await walletOf(23);
    const mint = await launchMintAddress(wallet.address, 'b'.repeat(32));
    const ready = Uint8Array.from({ length: 82 }, () => 0);
    ready.set([1, 0, 0, 0, ...new Uint8Array(encode.encode(wallet.address))], 0);
    new DataView(ready.buffer).setBigUint64(36, SUPPLY, true);
    ready.set([6, 1], 44);
    const accounts = await open();
    accounts.set(mint, ready);
    accounts.set(await poolAccountAddress(mint), new Uint8Array(165));
    const at = ledgerThat({ accounts });
    const site = siteThat({ openings: [openingFor(wallet.address)], registers: new Error('the site is away') });
    const done = await launch(wallet, at.ledger, site, config, form, { ...quick, mint });
    // No transaction for the token: the mint is there, and the pool has its account for it.
    expect([done.mint, done.signatures.token, done.registered, at.sent.length]).toEqual([mint, '', false, 2]);
    expect(at.read().map((t) => t.map((i) => i.data[0]))).toEqual([[4, 2], [0x18]]);
    // A mint that is another creator's is not taken up.
    const other = await walletOf(24);
    await expect(launch(other, at.ledger, site, config, form, { ...quick, mint })).rejects.toMatchObject({ code: 'NOT_THIS_CREATORS_MINT' });
    expect(other.signed()).toBe(0);
  });
});

describe('the opening of a market', () => {
  it('is asked for again while the service has none yet, and sent when it has one', async () => {
    const wallet = await walletOf(25);
    const mint = decode.decode(new Uint8Array(32).fill(72));
    const at = ledgerThat();
    const site = siteThat({ openings: [{ ready: false, why: 'the_supply_is_not_there' }, { ready: false, why: 'the_supply_is_not_there' }, openingFor(wallet.address)] });
    const waited: number[] = [];
    const landed = await openMarket(wallet, at.ledger, site, mint, { pollMs: 400, sleep: async (ms) => void waited.push(ms), openingWaitsMs: [5_000, 10_000, 20_000] });
    expect(site.asked).toEqual([`opening ${mint}`, `opening ${mint}`, `opening ${mint}`]);
    expect(waited.filter((ms) => ms > 400)).toEqual([5_000, 10_000]);
    expect([landed.slot, at.sent.length, at.units()[0]]).toEqual([700n, 1, COMPUTE_UNITS.opening]);
  });

  it('asks for a new one when the one it sent came too late, and gives up after as many tries as it was given', async () => {
    const wallet = await walletOf(25);
    const mint = decode.decode(new Uint8Array(32).fill(72));
    const ready = openingFor(wallet.address);
    const once = ledgerThat({ ends: ['{"InstructionError":[0,{"Custom":7106}]}', null] });
    const site = siteThat({ openings: [ready] });
    expect((await openMarket(wallet, once.ledger, site, mint, { ...quick, openingWaitsMs: [1, 1] })).slot).toBe(701n);
    expect([once.sent.length, site.asked.length]).toEqual([2, 2]);
    const always = ledgerThat({ ends: ['late', 'late', 'late', 'late'] });
    await expect(openMarket(wallet, always.ledger, siteThat({ openings: [ready] }), mint, { ...quick, openingWaitsMs: [1, 1] })).rejects.toMatchObject({ code: 'FAILED', step: 'opening', said: 'late' });
    expect(always.sent.length).toBe(3);
    const never = ledgerThat();
    await expect(openMarket(wallet, never.ledger, siteThat(), mint, { ...quick, openingWaitsMs: [1] })).rejects.toMatchObject({ code: 'NOT_OPENED', said: 'the_supply_is_not_there' });
    expect(never.sent.length).toBe(0);
  });

  it('waits and asks again when this site says it was asked too often, and passes on any other trouble of the site', async () => {
    const wallet = await walletOf(25);
    const mint = decode.decode(new Uint8Array(32).fill(72));
    const ready = openingFor(wallet.address);
    const at = ledgerThat();
    const waited: number[] = [];
    const site = siteThat({ openings: [new EngineUnavailable('RATE_LIMIT', 'Too many requests to the GHOST engine.'), ready] });
    expect((await openMarket(wallet, at.ledger, site, mint, { pollMs: 400, sleep: async (ms) => void waited.push(ms), openingWaitsMs: [5_000] })).slot).toBe(700n);
    expect([waited.filter((ms) => ms > 400), site.asked.length, at.sent.length]).toEqual([[20_000], 2, 1]);
    const away = siteThat({ openings: [new EngineUnavailable('ENGINE_UNAVAILABLE', 'The GHOST engine did not answer.')] });
    await expect(openMarket(wallet, at.ledger, away, mint, quick)).rejects.toMatchObject({ code: 'ENGINE_UNAVAILABLE' });
    expect([away.asked.length, at.sent.length]).toEqual([1, 1]);
  });

  it('refuses substituted programs, markets, account roles and malformed openings before signing', async () => {
    const wallet = await walletOf(25);
    const mint = decode.decode(new Uint8Array(32).fill(72));
    const at = ledgerThat();
    const { handed: good, market, raw } = await openingFixture(PROGRAM, mint, wallet.address);
    createdMarkets.set(market, raw);
    const bad = async (ix: DoorInstruction) => {
      const site = siteThat({ openings: [{ ready: true, instructions: [ix] }] });
      await expect(openMarket(wallet, at.ledger, site, mint, { ...quick, openingWaitsMs: [] })).rejects.toThrow();
      expect([wallet.signed(), at.sent.length]).toEqual([0, 0]);
    };
    await bad({ ...good, program: '77'.repeat(32) });
    await bad((await openingFixture(PROGRAM, decode.decode(new Uint8Array(32).fill(73)), wallet.address)).handed);
    await bad({ ...good, accounts: [...good.accounts, good.accounts[0]!] });
    for (const [i] of good.accounts.entries()) {
      for (const field of ['signer', 'writable', 'key'] as const) {
        const accounts = good.accounts.map((a, j) => i !== j ? a :
          { ...a, [field]: field === 'key' ? 'aa'.repeat(32) : !a[field] });
        await bad({ ...good, accounts });
      }
    }
    for (const [index, value] of [[0, 8], [33, 1], [306, 1], [690+57, 1]] as const) {
      const bytes = Buffer.from(good.data, 'hex');
      bytes[index] = value;
      await bad({ ...good, data: hex(bytes) });
    }
    for (const [first, last] of [[4990n, 4999n], [5001n, 5020n], [5000n, 5033n], [5000n, 4999n]] as const) {
      const bytes = Buffer.from(good.data, 'hex');
      bytes.writeBigUInt64LE(first, 34);
      bytes.writeBigUInt64LE(last, 42);
      await bad({ ...good, data: hex(bytes) });
    }
    for (const data of ['18c0ffee', good.data.slice(0, -2), good.data+'00', '18'+'00'.repeat(2500)]) await bad({ ...good, data });
    for (const changes of [
      { circuit: { kind: 'ringAuthority', inputs: 2, outputs: 4, publicAssetSlots: 3 } },
      { circuit: { kind: 'confidentialRingEddsa', inputs: 3, outputs: 4, publicAssetSlots: 3 } },
      { interfaceTransfers: [{ kind: 'solWithdrawal', amount: 1n }] },
      { outputs: [] }, { inputs: [] }, { treeContexts: [] },
      { dataHash: bytes32(new Uint8Array(32)) }, { ringDataHash: bytes32(new Uint8Array(32)) },
      { messages: [{ viewTag: bytes32(new Uint8Array(32)), data: Uint8Array.of(1) }] },
    ] satisfies Partial<TransactInstructionData>[]) await bad((await openingFixture(PROGRAM, mint, wallet.address, changes)).handed);
  });

  it('signs nothing the service hands out that asks for another signature, nothing in more than one instruction, and nothing for a market that is open', async () => {
    const wallet = await walletOf(25);
    const stranger = (await walletOf(26)).address;
    const mint = decode.decode(new Uint8Array(32).fill(72));
    const at = ledgerThat();
    await expect(openMarket(wallet, at.ledger, siteThat({ openings: [openingFor(wallet.address, stranger)] }), mint, quick)).rejects.toThrow(RangeError);
    await expect(openMarket(wallet, at.ledger, siteThat({ openings: [openingFor(wallet.address, wallet.address, 2)] }), mint, quick)).rejects.toMatchObject({ code: 'NOT_OPENED' });
    await expect(openMarket(wallet, at.ledger, siteThat({ openings: [{ ready: false, why: 'the_market_is_open' }] }), mint, quick)).rejects.toMatchObject({ code: 'NOT_OPENED', said: 'the_market_is_open' });
    expect([at.sent.length, wallet.signed()]).toEqual([0, 0]);
  });
});

describe('a creator asking for her fees', () => {
  it('gives the service her shielded address first, and then asks', async () => {
    const wallet = await walletOf(27);
    const mint = decode.decode(new Uint8Array(32).fill(72));
    const site = siteThat();
    expect(await askForFees(wallet, site, mint)).toEqual({ registered: true, asked: 'queued' });
    expect(site.asked).toEqual(['register 198', `fees ${mint}`]);
    expect(await askForFees(wallet, siteThat({ registers: false }), mint)).toEqual({ registered: false, asked: 'queued' });
    expect(wallet.signed()).toBe(0);
  });
});

describe('a sale: an order made of a note the wallet holds', () => {
  const MINT = decode.decode(new Uint8Array(32).fill(71));
  /** The pool's first tree: the pool's SDK takes a note's place in no other for a note of that tree. */
  const TREE = getTreeAddress(0);
  const filled = (length: number, byte: number): Uint8Array => new Uint8Array(length).fill(byte);
  const quote: Estimate = { quoted: true, out: 380_000_000n, fee: 12_000_000n, price: 950_000_000_000_000n, change: 0n, graduates: false };
  /** The pool's record of the market's token, numbered 5, where the pool keeps it. */
  const withNumber = async (): Promise<Map<string, Uint8Array>> => new Map([[await poolNumberAddress(MINT), Uint8Array.of(5, 0, 0, 0, 0, 0, 0, 0, ...encode.encode(MINT), 5, 0, 0, 0, 0, 0, 0, 0)]]);
  /** A note of the market's token that wallet `n` holds, as a reading of the ledger hands one out. */
  const noteOf = (n: number, amount: bigint, more: Partial<PaidNote> = {}): PaidNote => {
    const keys = keypair(n);
    const input = ProofInputUtxo.fromKeypair(new Utxo({ owner: keys.shieldedAddress().signingPublicKey, asset: MINT, mint: Mint.fromRegistry(new AssetRegistry([[5n, MINT]]), MINT), amount, blinding: Uint8Array.of(0, ...filled(31, 9)) as never, ringProgramId: PROGRAM }), keys);
    return { asset: MINT, amount, ring: PROGRAM, signature: 'theFill', slot: 1_000n, leaf: 0n, hash: hex(input.hash()), nullifier: hex(input.nullifier()), spent: false, input, ...more };
  };
  /** In place of an indexer: the note's place as if the tree held it alone. */
  const meansThat = (told: { noPlace?: boolean; noProof?: boolean } = {}): SpendMeans & { asked: { places: number } } => {
    const asked = { places: 0 };
    return {
      asked,
      async proofs(note) {
        asked.places += 1;
        if (told.noPlace) throw new Error('the indexer is away');
        return spendProof(TREE, [note.hash], note, 3, emptyNullifierRoot());
      },
    };
  };
  const options = { approved: reviewOrder(MINT, 'sell', 400_000n, quote, 5_000n, 300, 750n), ...quick };

  it('requires a new review for changed shielded sell terms before proof or signature', async () => {
    const wallet = await walletOf(31);
    const at = ledgerThat();
    const site = siteThat({ quote: { ...quote, out: 340_000_000n, price: 850_000_000_000_000n } });
    await expect(sell(wallet, at.ledger, site, config, MINT, noteOf(31, 400_000n), 400_000n, options, meansThat())).rejects.toMatchObject({ code: 'NOT_QUOTED' });
    expect([at.sent.length, wallet.signed(), wallet.messages(), wallet.proved()]).toEqual([0, 0, [], []]);
  });


  it('is one transaction of the engine that the wallet states, signs the digest of, has proved and pays for: the site is asked what it would get, and told the wallet\'s address', async () => {
    const wallet = await walletOf(31);
    const note = noteOf(31, 1_000_000n);
    const l = ledgerThat({ accounts: await withNumber() });
    const site = siteThat({ quote });
    const means = meansThat();
    const sold = await sell(wallet, l.ledger, site, config, MINT, note, 400_000n, options, means);
    // The site was asked what the tokens would get, and then given the address the service has to know to read the order.
    expect(site.asked).toEqual([`quote ${MINT} sell 400000`, 'register 198']);
    expect([sold.terms.side, sold.terms.limit, sold.terms.lastSlot, hex(sold.terms.pay.toBytes()), sold.amount, sold.rest, sold.estimate]).toEqual(['sell', limitWithTolerance('sell', 950_000_000_000_000n, 300), 5_750n, hex(wallet.shielded.toBytes()), 400_000n, 600_000n, quote]);
    expect(hex(sold.orderHash)).toBe(hex(orderHash(sold.terms)));
    // The note's place was asked for once, and the wallet had one proof made: of a transaction whose owner signs inside the proof.
    expect([means.asked, wallet.proved()]).toEqual([{ places: 1 }, ['transferAnonymousRingEddsa']]);
    // The wallet signed one digest of 32 bytes, and one transaction.
    expect([wallet.messages(), wallet.signed()]).toEqual([[32], 1]);
    // One transaction with one instruction: the engine's, for a wallet's own notes, with the pool's transact behind it.
    const sent = l.read();
    expect([sent.length, sent[0]?.length, sent[0]?.[0]?.program, sent[0]?.[0]?.data.slice(0, 2), sent[0]?.[0]?.accounts[0], sent[0]?.[0]?.accounts.length]).toEqual([1, 1, PROGRAM, [3, 19], wallet.address, 7]);
    expect(l.units()).toEqual([COMPUTE_UNITS.ownNotes]);
    const transact = readTransact(Uint8Array.from(sent[0]?.[0]?.data ?? []).subarray(1), []);
    // It spends the note and makes two: the order's and the rest. The proof stands where the proof goes.
    expect([transact?.nullifiers.map(hex), transact?.outputs.length]).toEqual([[note.nullifier], 2]);
    // The two notes are the ones this wallet makes of that note for those terms, with the seed the sale hands back:
    // the order's, which is the market's and pays this wallet, and the rest, which is this wallet's.
    const terms = { side: 'sell' as const, limit: limitWithTolerance('sell', 950_000_000_000_000n, 300), lastSlot: 5_750n, nonce: sold.terms.nonce, pay: wallet.shielded };
    const again = noteOrderOutputs({ program: PROGRAM, payer: wallet.address, spent: note.input, number: 5n, maker: wallet.shielded, market: await marketAddress(PROGRAM, MINT, config.service.viewingPublicKey.toBytes()), terms, amount: 400_000n, seed: sold.seed, tags: [filled(32, 0), filled(32, 0)], expiryUnixTs: 0n });
    expect(transact?.outputs.map((output) => hex(output.hash))).toEqual(again.made.map((made) => hex(made.hash(0))));
    expect([sold.seed.length, hex(sold.orderHash)]).toEqual([32, hex(orderHash(terms))]);
    // What it hands back as the order's note is the first of the two: the market's, which the instruction publishes first.
    expect([hex(sold.orderNote), again.made.length]).toEqual([hex(transact?.outputs[0]?.hash ?? new Uint8Array()), 2]);
    expect(Buffer.from(sent[0]?.[0]?.data ?? []).includes(Buffer.from(filled(32, 0xa1)))).toBe(true);
    // A note that is sold whole makes one note, and nothing comes back.
    const whole = ledgerThat({ accounts: await withNumber() });
    const entire = { ...quote, price: 380_000_000_000_000n };
    const all = await sell(await walletOf(31), whole.ledger, siteThat({ quote: entire }), config, MINT, note, 1_000_000n,
      { ...options, approved: reviewOrder(MINT, 'sell', 1_000_000n, entire, 5_000n, 300, 750n) }, meansThat());
    expect([all.rest, readTransact(Uint8Array.from(whole.read()[0]?.[0]?.data ?? []).subarray(1), [])?.outputs.length]).toEqual([0n, 1]);
  });

  it('is refused before anything is asked: a wallet that cannot spend, a note that is not the market\'s or was spent, an amount the note does not hold', async () => {
    const wallet = await walletOf(31);
    const note = noteOf(31, 1_000_000n);
    const l = ledgerThat({ accounts: await withNumber() });
    const site = siteThat({ quote });
    const means = meansThat();
    const { keys: _keys, ...noKeys } = wallet;
    const { signMessage: _sign, ...noSigning } = wallet;
    const { prove: _prove, ...noProving } = wallet;
    for (const lacking of [noKeys, noSigning, noProving]) await expect(sell(lacking as EngineWallet, l.ledger, site, config, MINT, note, 1n, options, means)).rejects.toMatchObject({ code: 'NO_KEYS', step: 'order' });
    const bad: [PaidNote, bigint, typeof options & { takenForSeconds?: number }][] = [
      [noteOf(31, 1_000_000n, { asset: PROGRAM }), 1n, options],
      [noteOf(31, 1_000_000n, { ring: MINT }), 1n, options],
      [{ ...noteOf(31, 1_000_000n), ring: undefined } as never, 1n, options],
      [noteOf(31, 1_000_000n, { spent: true }), 1n, options],
      [note, 0n, options],
      [note, -1n, options],
      [note, 1_000_001n, options],
      [note, options.approved.amount, { ...options, approved: Object.freeze({ ...options.approved, lastSlot: 5_000n + 0n }) }],
      [note, 1n, { ...options, takenForSeconds: 29 }],
      [note, 1n, { ...options, takenForSeconds: 86_401 }],
      [note, 1n, { ...options, takenForSeconds: 1.5 }],
    ];
    for (const [which, amount, how] of bad) await expect(sell(wallet, l.ledger, site, config, MINT, which, amount, how, means)).rejects.toMatchObject({ code: 'BAD_FORM', step: 'order' });
    expect([site.asked, means.asked, l.sent.length, wallet.signed(), wallet.messages(), wallet.proved()]).toEqual([[], { places: 0 }, 0, 0, [], []]);
  });

  it('stops where this site has no price, the wallet has no lamports for the fees, the service does not take the address, or the pool has not taken the token in', async () => {
    const note = noteOf(31, 1_000_000n);
    const tries: [Parameters<typeof ledgerThat>[0], Parameters<typeof siteThat>[0], string, string[]][] = [
      [{ accounts: await withNumber() }, {}, 'NOT_QUOTED', [`quote ${MINT} sell 400000`]],
      [{ accounts: await withNumber(), lamports: 19_999n }, { quote }, 'NOT_ENOUGH_SOL', [`quote ${MINT} sell 400000`]],
      [{ accounts: await withNumber() }, { quote, registers: false }, 'NOT_REGISTERED', [`quote ${MINT} sell 400000`, 'register 198']],
      [{}, { quote }, 'NO_POOL', [`quote ${MINT} sell 400000`, 'register 198']],
    ];
    for (const [ledger, said, code, asked] of tries) {
      const wallet = await walletOf(31);
      const l = ledgerThat(ledger);
      const site = siteThat(said);
      const means = meansThat();
      await expect(sell(wallet, l.ledger, site, config, MINT, note, 400_000n, options, means), code).rejects.toMatchObject({ code, step: 'order' });
      expect([site.asked, means.asked, l.sent.length, wallet.signed(), wallet.messages(), wallet.proved()], code).toEqual([asked, { places: 0 }, 0, 0, [], []]);
    }
  });

  it('says so and sends nothing where the note\'s place or the proof cannot be had', async () => {
    const note = noteOf(31, 1_000_000n);
    for (const [told, said, signedDigests] of [[{ noPlace: true }, 'the indexer is away', 0], [{ noProof: true }, 'the prover is away', 1]] as const) {
      const wallet = await walletOf(31, told);
      const l = ledgerThat({ accounts: await withNumber() });
      const means = meansThat(told);
      await expect(sell(wallet, l.ledger, siteThat({ quote }), config, MINT, note, 400_000n, options, means)).rejects.toMatchObject({ code: 'NOT_PROVED', step: 'order', said });
      // Nothing went to the ledger and no transaction was signed. The digest is signed before the proof is asked for: it is part of what is proved.
      expect([l.sent.length, wallet.signed(), wallet.messages().length]).toEqual([0, 0, signedDigests]);
    }
  });
});

describe('lamports out of the pool: a note of SOL the wallet holds', () => {
  const MINT = decode.decode(new Uint8Array(32).fill(71));
  const TREE = getTreeAddress(0);
  /** An address somebody may hold: 32 bytes of one value. */
  const TO = decode.decode(new Uint8Array(32).fill(0x60));
  const filled = (length: number, byte: number): Uint8Array => new Uint8Array(length).fill(byte);
  /** A note of SOL in the engine's ring that wallet `n` holds, as a reading of the ledger hands one out. */
  const noteOf = (n: number, amount: bigint, more: Partial<PaidNote> = {}): PaidNote => {
    const keys = keypair(n);
    const input = ProofInputUtxo.fromKeypair(new Utxo({ owner: keys.shieldedAddress().signingPublicKey, asset: SOL_MINT, mint: Mint.fromRegistry(new AssetRegistry([]), SOL_MINT), amount, blinding: Uint8Array.of(0, ...filled(31, 9)) as never, ringProgramId: PROGRAM }), keys);
    return { asset: SOL_MINT as Address, amount, ring: PROGRAM, signature: 'theFill', slot: 1_000n, leaf: 0n, hash: hex(input.hash()), nullifier: hex(input.nullifier()), spent: false, input, ...more };
  };
  const meansThat = (told: { noPlace?: boolean; noProof?: boolean } = {}): SpendMeans & { asked: { places: number } } => {
    const asked = { places: 0 };
    return {
      asked,
      async proofs(note) {
        asked.places += 1;
        if (told.noPlace) throw new Error('the indexer is away');
        return spendProof(TREE, [note.hash], note, 3, emptyNullifierRoot());
      },
    };
  };

  it('is one transaction of the engine that the wallet states, signs the digest of, has proved and pays for: it names the lamports and the address, and nobody else is asked anything', async () => {
    const wallet = await walletOf(31);
    const note = noteOf(31, 1_000_000_000n);
    const l = ledgerThat();
    const means = meansThat();
    const began = Math.floor(Date.now() / 1000);
    const out = await takeOut(wallet, l.ledger, config, note, 400_000_000n, TO, quick, means);
    expect([out.lamports, out.to, out.rest, out.seed.length, out.slot]).toEqual([400_000_000n, TO, 600_000_000n, 32, 700n]);
    // The note's place was asked for once, and the wallet had one proof made: of a transaction whose owner signs inside the proof.
    expect([means.asked, wallet.proved()]).toEqual([{ places: 1 }, ['transferAnonymousRingEddsa']]);
    // The wallet signed one digest of 32 bytes, and one transaction.
    expect([wallet.messages(), wallet.signed()]).toEqual([[32], 1]);
    // One transaction with one instruction: the engine's, for a wallet's own notes, with the pool's transact behind
    // it. After the seven accounts of an order made of a note stand the pool's account of lamports and the address.
    const sent = l.read();
    expect([sent.length, sent[0]?.length, sent[0]?.[0]?.program, sent[0]?.[0]?.data.slice(0, 2), sent[0]?.[0]?.accounts[0], sent[0]?.[0]?.accounts.length, sent[0]?.[0]?.accounts[8]]).toEqual([1, 1, PROGRAM, [3, 19], wallet.address, 9, TO]);
    expect([l.units(), COMPUTE_UNITS.exit]).toEqual([[320_000], 320_000]);
    // It spends the note and makes one: the rest, which is this wallet's again. With the seed that is handed back
    // the wallet makes that note again, and its commitment is the one the instruction publishes.
    const transact = readTransact(Uint8Array.from(sent[0]?.[0]?.data ?? []).subarray(1), []);
    expect([transact?.nullifiers.map(hex), transact?.outputs.length]).toEqual([[note.nullifier], 1]);
    const again = noteExitOutputs({ program: PROGRAM, payer: wallet.address, spent: note.input, owner: wallet.shielded, to: TO, lamports: 400_000_000n, seed: out.seed, tag: filled(32, 0), expiryUnixTs: 0n });
    expect(transact?.outputs.map((output) => hex(output.hash))).toEqual(again.made.map((made) => hex(made.hash(0))));
    expect(Buffer.from(sent[0]?.[0]?.data ?? []).includes(Buffer.from(filled(32, 0xa1)))).toBe(true);
    // The pool is to take it within the ten minutes a taking out is good for where nothing else is said.
    const noProof = { a: filled(32, 0), b: filled(128, 0), c: filled(32, 0), commitment: filled(32, 0), commitmentPok: filled(32, 0) } as never;
    const by = wallet.stated()[0]?.withProof(noProof).expiryUnixTs ?? 0n;
    expect([by >= BigInt(began + 600), by <= BigInt(Math.floor(Date.now() / 1000) + 600)]).toEqual([true, true]);
    // The rest is published under a tag that was drawn. And what the wallet signed is the digest of a transaction
    // that pays these lamports to this address: stated again here, from what the instruction publishes and with
    // the address that was asked for, the transaction has the digest the wallet was handed.
    const tag = transact?.outputs[0]?.tag ?? filled(32, 0);
    expect(hex(tag)).not.toBe(hex(filled(32, 0)));
    const restated = noteExitInputs(
      { program: PROGRAM, payer: wallet.address, spent: note.input, owner: wallet.shielded, to: TO, lamports: 400_000_000n, seed: out.seed, tag, expiryUnixTs: by },
      again,
      { key: X25519PublicKey.fromBytes((transact?.viewingKey ?? filled(32, 0)) as never), salt: transact?.salt ?? filled(16, 0), bodies: (transact?.outputs ?? []).map((output) => output.data ?? new Uint8Array()) },
    );
    expect(wallet.digests().map(hex)).toEqual([hex(restated.messageHash())]);
    // A note that leaves whole makes none, and the address may be the wallet's own. Told for how long it is good,
    // the flow tells the pool that time.
    const whole = ledgerThat();
    const second = await walletOf(31);
    const then = Math.floor(Date.now() / 1000);
    const all = await takeOut(second, whole.ledger, config, note, 1_000_000_000n, wallet.address, { ...quick, takenForSeconds: 120 }, meansThat());
    const sooner = second.stated()[0]?.withProof(noProof).expiryUnixTs ?? 0n;
    expect([sooner >= BigInt(then + 120), sooner <= BigInt(Math.floor(Date.now() / 1000) + 120)]).toEqual([true, true]);
    expect([all.rest, all.to, whole.read()[0]?.[0]?.accounts[8], readTransact(Uint8Array.from(whole.read()[0]?.[0]?.data ?? []).subarray(1), [])?.outputs.length]).toEqual([0n, wallet.address, wallet.address, 0]);
  });

  it('is refused before anything is asked: a wallet that cannot spend, a note that is not of SOL in the engine\'s ring or was spent, lamports the note does not hold, and what is no address', async () => {
    const wallet = await walletOf(31);
    const note = noteOf(31, 1_000_000_000n);
    const l = ledgerThat();
    const means = meansThat();
    const { keys: _keys, ...noKeys } = wallet;
    const { signMessage: _sign, ...noSigning } = wallet;
    const { prove: _prove, ...noProving } = wallet;
    for (const lacking of [noKeys, noSigning, noProving]) await expect(takeOut(lacking as EngineWallet, l.ledger, config, note, 1n, TO, quick, means)).rejects.toMatchObject({ code: 'NO_KEYS', step: 'exit' });
    const bad: [PaidNote, bigint, Address, { takenForSeconds?: number }][] = [
      [noteOf(31, 1_000_000_000n, { asset: MINT }), 1n, TO, {}],
      [noteOf(31, 1_000_000_000n, { ring: MINT }), 1n, TO, {}],
      [{ ...noteOf(31, 1_000_000_000n), ring: undefined } as never, 1n, TO, {}],
      [noteOf(31, 1_000_000_000n, { spent: true }), 1n, TO, {}],
      [note, 0n, TO, {}],
      [note, -1n, TO, {}],
      [note, 1_000_000_001n, TO, {}],
      [note, 1n, 'not an address' as Address, {}],
      [note, 1n, '' as Address, {}],
      [note, 1n, TO, { takenForSeconds: 29 }],
      [note, 1n, TO, { takenForSeconds: 86_401 }],
      [note, 1n, TO, { takenForSeconds: 1.5 }],
    ];
    for (const [which, lamports, to, how] of bad) await expect(takeOut(wallet, l.ledger, config, which, lamports, to, { ...quick, ...how }, means)).rejects.toMatchObject({ code: 'BAD_FORM', step: 'exit' });
    expect([means.asked, l.sent.length, wallet.signed(), wallet.messages(), wallet.proved()]).toEqual([{ places: 0 }, 0, 0, [], []]);
  });

  it('stops where an address that holds nothing would get less than the ledger wants an account to hold, and where the wallet has no lamports for the fees', async () => {
    const note = noteOf(31, 1_000_000_000n);
    const empty = new Map([[TO as string, 0n]]);
    // The ledger of these tests wants 890880 lamports in an account without data.
    const tries: [Parameters<typeof ledgerThat>[0], bigint, Address | null, string | null][] = [
      [{ holds: empty }, 890_879n, TO, 'BAD_FORM'],
      [{ holds: empty }, 890_880n, TO, null],
      // An address that holds something takes any amount, and so does the wallet's own.
      [{ holds: new Map([[TO as string, 1n]]) }, 1n, TO, null],
      [{}, 1n, null, null],
      [{ lamports: 19_999n }, 400_000_000n, null, 'NOT_ENOUGH_SOL'],
      // A wallet that holds nothing is told that it cannot pay the fees, whatever it takes out for itself: its own
      // address is never asked how much it has to get.
      [{ lamports: 0n }, 1n, null, 'NOT_ENOUGH_SOL'],
    ];
    for (const [ledger, lamports, to, code] of tries) {
      const wallet = await walletOf(31);
      const l = ledgerThat(ledger);
      const means = meansThat();
      const going = takeOut(wallet, l.ledger, config, note, lamports, to ?? wallet.address, quick, means);
      if (code === null) {
        expect((await going).lamports, String(lamports)).toBe(lamports);
        expect(l.sent.length, String(lamports)).toBe(1);
      } else {
        await expect(going, code).rejects.toMatchObject({ code, step: 'exit' });
        expect([means.asked, l.sent.length, wallet.signed(), wallet.messages(), wallet.proved()], code).toEqual([{ places: 0 }, 0, 0, [], []]);
      }
    }
    await expect(takeOut(await walletOf(31), ledgerThat({ holds: empty }).ledger, config, note, 1n, TO, quick, meansThat())).rejects.toThrow('890880');
  });

  it('says so and sends nothing where the note\'s place or the proof cannot be had, or the node does not take the transaction', async () => {
    const note = noteOf(31, 1_000_000_000n);
    for (const [told, said, signedDigests] of [[{ noPlace: true }, 'the indexer is away', 0], [{ noProof: true }, 'the prover is away', 1]] as const) {
      const wallet = await walletOf(31, told);
      const l = ledgerThat();
      await expect(takeOut(wallet, l.ledger, config, note, 400_000_000n, TO, quick, meansThat(told))).rejects.toMatchObject({ code: 'NOT_PROVED', step: 'exit', said });
      expect([l.sent.length, wallet.signed(), wallet.messages().length]).toEqual([0, 0, signedDigests]);
    }
    const l = ledgerThat({ refuse: 'the pool failed it' });
    await expect(takeOut(await walletOf(31), l.ledger, config, note, 400_000_000n, TO, quick, meansThat())).rejects.toMatchObject({ code: 'NOT_SENT', step: 'exit', said: 'the pool failed it' });
    expect(l.sent.length).toBe(0);
  });
});

describe('a purchase from inside the pool: an order to buy, made of a note of SOL the wallet holds', () => {
  const MINT = decode.decode(new Uint8Array(32).fill(71));
  const TREE = getTreeAddress(0);
  const filled = (length: number, byte: number): Uint8Array => new Uint8Array(length).fill(byte);
  const quote: Estimate = { quoted: true, out: 12_000_000_000n, fee: 16_000_000n, price: 33_333_333_334n, change: 0n, graduates: false };
  /** A note of SOL in the engine's ring that wallet `n` holds, as a reading of the ledger hands one out. */
  const noteOf = (n: number, amount: bigint, more: Partial<PaidNote> = {}): PaidNote => {
    const keys = keypair(n);
    const input = ProofInputUtxo.fromKeypair(new Utxo({ owner: keys.shieldedAddress().signingPublicKey, asset: SOL_MINT, mint: Mint.fromRegistry(new AssetRegistry([]), SOL_MINT), amount, blinding: Uint8Array.of(0, ...filled(31, 9)) as never, ringProgramId: PROGRAM }), keys);
    return { asset: SOL_MINT as Address, amount, ring: PROGRAM, signature: 'theFill', slot: 1_000n, leaf: 0n, hash: hex(input.hash()), nullifier: hex(input.nullifier()), spent: false, input, ...more };
  };
  const meansThat = (told: { noPlace?: boolean; noProof?: boolean } = {}): SpendMeans & { asked: { places: number } } => {
    const asked = { places: 0 };
    return {
      asked,
      async proofs(note) {
        asked.places += 1;
        if (told.noPlace) throw new Error('the indexer is away');
        return spendProof(TREE, [note.hash], note, 3, emptyNullifierRoot());
      },
    };
  };
  const options = { approved: reviewOrder(MINT, 'buy', 400_000_000n, quote, 5_000n, 300, 750n), ...quick };

  it('requires a new review for changed shielded buy terms before proof or signature', async () => {
    const wallet = await walletOf(31);
    const at = ledgerThat();
    const site = siteThat({ quote: { ...quote, out: 10_000_000_000n, price: 40_000_000_000n } });
    await expect(buyWithNote(wallet, at.ledger, site, config, MINT, noteOf(31, 400_000_000n), 400_000_000n, options, meansThat())).rejects.toMatchObject({ code: 'NOT_QUOTED' });
    expect([at.sent.length, wallet.signed(), wallet.messages(), wallet.proved()]).toEqual([0, 0, [], []]);
  });


  it('is one transaction of the engine that the wallet states, signs the digest of, has proved and pays for: the site is asked what the lamports would buy, and told the wallet\'s address', async () => {
    const wallet = await walletOf(31);
    const note = noteOf(31, 1_000_000_000n);
    const l = ledgerThat();
    const site = siteThat({ quote });
    const means = meansThat();
    const bought = await buyWithNote(wallet, l.ledger, site, config, MINT, note, 400_000_000n, options, means);
    expect(site.asked).toEqual([`quote ${MINT} buy 400000000`, 'register 198']);
    const terms = { side: 'buy' as const, limit: limitWithTolerance('buy', 33_333_333_334n, 300), lastSlot: 5_750n, nonce: bought.terms.nonce, pay: wallet.shielded };
    expect([bought.terms.side, bought.terms.limit, bought.terms.lastSlot, hex(bought.terms.pay.toBytes()), bought.lamports, bought.rest, bought.estimate, hex(bought.orderHash)]).toEqual(['buy', terms.limit, 5_750n, hex(wallet.shielded.toBytes()), 400_000_000n, 600_000_000n, quote, hex(orderHash(terms))]);
    // The limit of a purchase is above the estimate, never below it.
    expect(terms.limit).toBeGreaterThan(33_333_333_334n);
    expect([means.asked, wallet.proved(), wallet.messages(), wallet.signed()]).toEqual([{ places: 1 }, ['transferAnonymousRingEddsa'], [32], 1]);
    // One transaction with one instruction: the engine's, for a wallet's own notes. Seven accounts: no lamport of it
    // moves in the open, so neither the pool's account of lamports nor any address is named.
    const sent = l.read();
    expect([sent.length, sent[0]?.length, sent[0]?.[0]?.program, sent[0]?.[0]?.data.slice(0, 2), sent[0]?.[0]?.accounts[0], sent[0]?.[0]?.accounts.length]).toEqual([1, 1, PROGRAM, [3, 19], wallet.address, 7]);
    expect([l.units(), COMPUTE_UNITS.ownNotes]).toEqual([[280_000], 280_000]);
    // It spends the note and makes two: the order's, which is the market's, of SOL, with the terms on it, and the
    // rest, which is this wallet's. With the seed that is handed back the wallet makes both again.
    const transact = readTransact(Uint8Array.from(sent[0]?.[0]?.data ?? []).subarray(1), []);
    expect([transact?.nullifiers.map(hex), transact?.outputs.length]).toEqual([[note.nullifier], 2]);
    const market = await marketAddress(PROGRAM, MINT, config.service.viewingPublicKey.toBytes());
    const again = noteOrderOutputs({ program: PROGRAM, payer: wallet.address, spent: note.input, maker: wallet.shielded, market, terms, amount: 400_000_000n, seed: bought.seed, tags: [filled(32, 0), filled(32, 0)], expiryUnixTs: 0n });
    expect(transact?.outputs.map((output) => hex(output.hash))).toEqual(again.made.map((made) => hex(made.hash(0))));
    expect(again.made.map((made) => [made.asset, made.amount, hex(made.ownerAddress?.toBytes() ?? new Uint8Array())])).toEqual([[SOL_MINT, 400_000_000n, hex(market.shielded.toBytes())], [SOL_MINT, 600_000_000n, hex(wallet.shielded.toBytes())]]);
    // What it hands back as the order's note is the first of the two.
    expect([bought.seed.length, hex(bought.orderNote)]).toEqual([32, hex(transact?.outputs[0]?.hash ?? new Uint8Array())]);
    // The pool is to take it within ten minutes where nothing else is said, and within the time it is told.
    const noProof = { a: filled(32, 0), b: filled(128, 0), c: filled(32, 0), commitment: filled(32, 0), commitmentPok: filled(32, 0) } as never;
    const now = (): bigint => BigInt(Math.floor(Date.now() / 1000));
    const by = wallet.stated()[0]?.withProof(noProof).expiryUnixTs ?? 0n;
    expect([by >= now() - 60n + 600n, by <= now() + 600n]).toEqual([true, true]);
    // A note that is spent whole makes one note, and nothing comes back.
    const whole = ledgerThat();
    const second = await walletOf(31);
    const entire = { ...quote, price: 83_333_333_334n };
    const all = await buyWithNote(second, whole.ledger, siteThat({ quote: entire }), config, MINT, note, 1_000_000_000n,
      { ...options, approved: reviewOrder(MINT, 'buy', 1_000_000_000n, entire, 5_000n, 300, 750n), takenForSeconds: 120 }, meansThat());
    expect([all.rest, all.lamports, readTransact(Uint8Array.from(whole.read()[0]?.[0]?.data ?? []).subarray(1), [])?.outputs.length]).toEqual([0n, 1_000_000_000n, 1]);
    const sooner = second.stated()[0]?.withProof(noProof).expiryUnixTs ?? 0n;
    expect([sooner >= now() - 60n + 120n, sooner <= now() + 120n]).toEqual([true, true]);
  });

  it('is refused before anything is asked: a wallet that cannot spend, a note that is not of SOL in the engine\'s ring or was spent, lamports the note does not hold', async () => {
    const wallet = await walletOf(31);
    const note = noteOf(31, 1_000_000_000n);
    const l = ledgerThat();
    const site = siteThat({ quote });
    const means = meansThat();
    const { keys: _keys, ...noKeys } = wallet;
    const { signMessage: _sign, ...noSigning } = wallet;
    const { prove: _prove, ...noProving } = wallet;
    for (const lacking of [noKeys, noSigning, noProving]) await expect(buyWithNote(lacking as EngineWallet, l.ledger, site, config, MINT, note, 1n, options, means)).rejects.toMatchObject({ code: 'NO_KEYS', step: 'order' });
    const bad: [PaidNote, bigint, typeof options & { takenForSeconds?: number }][] = [
      [noteOf(31, 1_000_000_000n, { asset: MINT }), 1n, options],
      [noteOf(31, 1_000_000_000n, { ring: MINT }), 1n, options],
      [{ ...noteOf(31, 1_000_000_000n), ring: undefined } as never, 1n, options],
      [noteOf(31, 1_000_000_000n, { spent: true }), 1n, options],
      [note, 0n, options],
      [note, -1n, options],
      [note, 1_000_000_001n, options],
      [note, options.approved.amount, { ...options, approved: Object.freeze({ ...options.approved, lastSlot: 5_000n + 0n }) }],
      [note, options.approved.amount, { ...options, approved: Object.freeze({ ...options.approved, lastSlot: 5_000n + 1_000_001n }) }],
      [note, 1n, { ...options, takenForSeconds: 29 }],
      [note, 1n, { ...options, takenForSeconds: 86_401 }],
      [note, 1n, { ...options, takenForSeconds: 1.5 }],
    ];
    for (const [which, lamports, how] of bad) await expect(buyWithNote(wallet, l.ledger, site, config, MINT, which, lamports, how, means)).rejects.toMatchObject({ code: 'BAD_FORM', step: 'order' });
    expect([site.asked, means.asked, l.sent.length, wallet.signed(), wallet.messages(), wallet.proved()]).toEqual([[], { places: 0 }, 0, 0, [], []]);
  });

  it('stops where this site has no price, the wallet has no lamports for the fees or the service does not take the address, and says so and sends nothing where the note\'s place or the proof cannot be had', async () => {
    const note = noteOf(31, 1_000_000_000n);
    const tries: [Parameters<typeof ledgerThat>[0], Parameters<typeof siteThat>[0], string, string[]][] = [
      [{}, {}, 'NOT_QUOTED', [`quote ${MINT} buy 400000000`]],
      [{ lamports: 19_999n }, { quote }, 'NOT_ENOUGH_SOL', [`quote ${MINT} buy 400000000`]],
      [{}, { quote, registers: false }, 'NOT_REGISTERED', [`quote ${MINT} buy 400000000`, 'register 198']],
    ];
    for (const [ledger, said, code, asked] of tries) {
      const wallet = await walletOf(31);
      const l = ledgerThat(ledger);
      const site = siteThat(said);
      const means = meansThat();
      await expect(buyWithNote(wallet, l.ledger, site, config, MINT, note, 400_000_000n, options, means), code).rejects.toMatchObject({ code, step: 'order' });
      expect([site.asked, means.asked, l.sent.length, wallet.signed(), wallet.messages(), wallet.proved()], code).toEqual([asked, { places: 0 }, 0, 0, [], []]);
    }
    // The fees are all the wallet has to hold in the open: the order is paid from the note.
    const poor = ledgerThat({ lamports: 20_000n });
    expect((await buyWithNote(await walletOf(31), poor.ledger, siteThat({ quote }), config, MINT, note, 400_000_000n, options, meansThat())).lamports).toBe(400_000_000n);
    for (const [told, said, signedDigests] of [[{ noPlace: true }, 'the indexer is away', 0], [{ noProof: true }, 'the prover is away', 1]] as const) {
      const wallet = await walletOf(31, told);
      const l = ledgerThat();
      await expect(buyWithNote(wallet, l.ledger, siteThat({ quote }), config, MINT, note, 400_000_000n, options, meansThat(told))).rejects.toMatchObject({ code: 'NOT_PROVED', step: 'order', said });
      expect([l.sent.length, wallet.signed(), wallet.messages().length]).toEqual([0, 0, signedDigests]);
    }
    const refused = ledgerThat({ refuse: 'the pool failed it' });
    await expect(buyWithNote(await walletOf(31), refused.ledger, siteThat({ quote }), config, MINT, note, 400_000_000n, options, meansThat())).rejects.toMatchObject({ code: 'NOT_SENT', step: 'order', said: 'the pool failed it' });
    expect(refused.sent.length).toBe(0);
  });
});

describe('what a market paid a wallet: reading the market\'s history', () => {
  const MINT = decode.decode(new Uint8Array(32).fill(71));
  /** The pool's record of a token it took in: what it is, the mint, and the number the pool gave it. */
  const record = (mint: Address, number: bigint): Uint8Array => Uint8Array.of(5, 0, 0, 0, 0, 0, 0, 0, ...encode.encode(mint), ...Array.from({ length: 8 }, (_, i) => Number((number >> BigInt(8 * i)) & 0xffn)));
  /** A history of so many transactions, the newest first: the newest landed in the highest slot. */
  const history = (count: number, failed: readonly number[] = []): { signature: string; slot: bigint; failed: boolean }[] =>
    Array.from({ length: count }, (_, i) => ({ signature: `sig${String(count - i).padStart(3, '0')}`, slot: 1_000n + BigInt(count - i), failed: failed.includes(count - i) }));
  const withNumber = async (number = 5n): Promise<Map<string, Uint8Array>> => new Map([[await poolNumberAddress(MINT), record(MINT, number)]]);

  it('reads the pool\'s number for a token from the pool\'s own record, and takes nothing else for one', () => {
    expect(readPoolNumber(record(MINT, 5n), MINT)).toBe(5n);
    expect(readPoolNumber(record(MINT, 2n), MINT)).toBe(2n);
    // A record of another mint, the number of SOL or none, and bytes that are no record.
    expect(readPoolNumber(record(PROGRAM, 5n), MINT)).toBeNull();
    expect(readPoolNumber(record(MINT, 1n), MINT)).toBeNull();
    expect(readPoolNumber(record(MINT, 0n), MINT)).toBeNull();
    expect(readPoolNumber(record(MINT, 5n).subarray(0, 47), MINT)).toBeNull();
    expect(readPoolNumber(Uint8Array.of(6, ...record(MINT, 5n).subarray(1)), MINT)).toBeNull();
    expect(readPoolNumber(new Uint8Array(), MINT)).toBeNull();
  });

  it('asks for the market\'s history a page at a time, the newest first, and reads each transaction, the oldest first', async () => {
    const wallet = await walletOf(21);
    const l = ledgerThat({ accounts: await withNumber(), history: history(13) });
    const got = await paid(wallet, l.ledger, config, MINT);
    const market = (await marketAddress(PROGRAM, MINT, config.service.viewingPublicKey.toBytes())).account;
    // Two pages: ten, then the three that are left. The second begins after the last of the first.
    expect(l.pages).toEqual([`${market} ${HISTORY_PAGE} -`, `${market} ${HISTORY_PAGE} sig004`]);
    expect(l.fetched).toEqual(Array.from({ length: 13 }, (_, i) => `sig${String(i + 1).padStart(3, '0')}`));
    expect([got.transactions, got.tried, got.notes.length, got.tokens, got.lamports, got.number, got.more]).toEqual([13, 0, 0, 0n, 0n, 5n, false]);
    expect(wallet.signed()).toBe(0);
    expect(l.sent.length).toBe(0);
  });

  it('reads no further back than it is told: so many pages, and says that it stopped there', async () => {
    const wallet = await walletOf(21);
    const l = ledgerThat({ accounts: await withNumber(), history: history(25) });
    const two = await paid(wallet, l.ledger, config, MINT, { pages: 2 });
    expect([two.transactions, two.more, l.pages.length]).toEqual([20, true, 2]);
    expect(l.fetched[0]).toBe('sig006');
    const l3 = ledgerThat({ accounts: await withNumber(), history: history(25) });
    const three = await paid(wallet, l3.ledger, config, MINT, { pages: 3 });
    expect([three.transactions, three.more, l3.pages.length]).toEqual([25, false, 3]);
    // The default is five pages.
    const l5 = ledgerThat({ accounts: await withNumber(), history: history(60) });
    expect([(await paid(wallet, l5.ledger, config, MINT)).transactions, l5.pages.length]).toEqual([50, 5]);
  });

  it('reads back to a slot and no further: nothing paid an order before the order landed', async () => {
    const wallet = await walletOf(21);
    const l = ledgerThat({ accounts: await withNumber(), history: history(25) });
    // The transactions of slots 1023, 1024 and 1025: the three newest.
    const got = await paid(wallet, l.ledger, config, MINT, { sinceSlot: 1_023n });
    expect(l.fetched).toEqual(['sig023', 'sig024', 'sig025']);
    expect([got.transactions, got.more, l.pages.length]).toEqual([3, false, 1]);
    // A slot that a page ends with exactly: the next page is asked for, and holds nothing newer.
    const edge = ledgerThat({ accounts: await withNumber(), history: history(25) });
    const all = await paid(wallet, edge.ledger, config, MINT, { sinceSlot: 1_016n });
    expect([all.transactions, edge.pages.length, edge.fetched[0]]).toEqual([10, 2, 'sig016']);
  });

  it('does not ask for a transaction that failed: it changed nothing', async () => {
    const wallet = await walletOf(21);
    const l = ledgerThat({ accounts: await withNumber(), history: history(6, [2, 5]) });
    const got = await paid(wallet, l.ledger, config, MINT);
    expect(l.fetched).toEqual(['sig001', 'sig003', 'sig004', 'sig006']);
    expect(got.transactions).toBe(4);
  });

  it('says why it read nothing: a wallet that holds no keys, a token the pool has not taken in, a transaction the ledger lists and does not hand out, a number of pages that is none', async () => {
    const wallet = await walletOf(21);
    const l = ledgerThat({ accounts: await withNumber(), history: history(3) });
    await expect(paid({}, l.ledger, config, MINT)).rejects.toMatchObject({ code: 'NO_KEYS', step: 'notes' });
    await expect(paid(wallet, ledgerThat({ history: history(3) }).ledger, config, MINT)).rejects.toMatchObject({ code: 'NO_POOL' });
    const other = new Map([[await poolNumberAddress(MINT), record(PROGRAM, 5n)]]);
    await expect(paid(wallet, ledgerThat({ accounts: other, history: history(3) }).ledger, config, MINT)).rejects.toMatchObject({ code: 'NO_POOL' });
    await expect(paid(wallet, ledgerThat({ accounts: await withNumber(), history: history(3), lost: ['sig002'] }).ledger, config, MINT)).rejects.toMatchObject({ code: 'NOT_READ', said: 'sig002' });
    for (const pages of [0, -1, 1.5, 101]) await expect(paid(wallet, l.ledger, config, MINT, { pages })).rejects.toMatchObject({ code: 'BAD_FORM' });
    // Nothing was asked of the ledger for a wallet without keys or a number of pages that is none.
    expect(l.pages).toEqual([]);
  });

  it('reads the wallet\'s own transactions too where it says which they were: each once, and none that failed or is older than was asked', async () => {
    const wallet = await walletOf(21);
    const others = { ownNew: { slot: 1_009n, failed: false }, ownMid: { slot: 1_002n, failed: false }, ownOld: { slot: 990n, failed: false }, ownFailed: { slot: 1_002n, failed: true } };
    const l = ledgerThat({ accounts: await withNumber(), history: history(3), others });
    const got = await paid(wallet, l.ledger, config, MINT, { own: ['ownNew', 'sig002', 'ownMid', 'ownFailed', 'ownOld', 'ownNew'] });
    // The market's three are asked for first, the oldest first; then the wallet's own, once each; one the market's history holds is not asked for again.
    expect(l.fetched).toEqual(['sig001', 'sig002', 'sig003', 'ownNew', 'ownMid', 'ownFailed', 'ownOld']);
    // What failed changed nothing and is not counted. With nothing said of a slot, an old one is read too.
    expect([got.transactions, got.more, l.pages.length]).toEqual([6, false, 1]);
    // Read back to a slot: the wallet's own older than that are left out, as the market's are.
    const since = ledgerThat({ accounts: await withNumber(), history: history(3), others });
    expect((await paid(wallet, since.ledger, config, MINT, { sinceSlot: 1_002n, own: ['ownNew', 'ownMid', 'ownOld'] })).transactions).toBe(4);
    // One the ledger does not have is said, by its signature.
    await expect(paid(wallet, ledgerThat({ accounts: await withNumber(), history: history(3) }).ledger, config, MINT, { own: ['ownLost'] })).rejects.toMatchObject({ code: 'NOT_READ', said: 'ownLost' });
    // With none named, nothing changes: the market's three.
    expect((await paid(wallet, ledgerThat({ accounts: await withNumber(), history: history(3), others }).ledger, config, MINT, { own: [] })).transactions).toBe(3);
  });

  it('reads a market nobody has traded at: nothing, and no page after the first', async () => {
    const wallet = await walletOf(21);
    const l = ledgerThat({ accounts: await withNumber(6n), history: [] });
    const got = await paid(wallet, l.ledger, config, MINT);
    expect([got.transactions, got.notes.length, got.number, got.more, l.pages.length]).toEqual([0, 0, 6n, false, 1]);
  });
});
