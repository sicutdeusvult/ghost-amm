/**
 * The transactions this repository builds, on a ledger.
 *
 * A run of the engine starts from a set of accounts and three programs, and
 * keeps them. A local validator started from the same accounts and programs
 * is a ledger at the point where that run began. This file does again, with
 * this repository's code, what the run did there before its first market
 * opened, and then places the run's public orders:
 *
 *   - the three creations and the three deposits of a supply are built here,
 *     from what a creator knows;
 *   - the public orders are built here, from what their makers know;
 *   - the ring's registration and activation, a stranger's deposit and two
 *     fundings are the run's instructions, taken as they were.
 *
 * Every one is put into a transaction by this repository's own code, signed
 * with the run's test wallet and sent. After each, the account it wrote is
 * read from the ledger and held against what the run's ledger had there.
 *
 * It needs no proof and no service: nothing here spends a note. It runs only
 * where `GHOST_ENGINE_RUN` names the run and `GHOST_ENGINE_LEDGER` names such
 * a validator, as `http://127.0.0.1:<port>`, and only against a ledger that
 * is new: a ring is registered once. Where `GHOST_ENGINE_LEDGER_RECORD` names
 * a file, every transaction that was confirmed is written to it: its name in
 * the run, its signature, its slot, and whether its instruction was built
 * here or taken from the run. Whoever wants to can then ask the validator.
 */
import { appendFileSync } from 'node:fs';
import {
  type Address, type Instruction, type KeyPairSigner, type Signature,
  createKeyPairSignerFromPrivateKeyBytes, createSolanaRpc, getAddressDecoder, getBase64EncodedWireTransaction, getSignatureFromTransaction,
} from '@solana/kit';
import { getSolInterfaceAddress, getTreeAddress } from '@heliuslabs/spr/addresses';
import { decodeRingDepositInstructionData, ringAuthAddress } from '@heliuslabs/spr/internal';
import { ShieldedKeypair, SigningKey, X25519PublicKey, initializePoseidon } from '@heliuslabs/spr/keypair';
import { LocalShieldedKeys } from '@heliuslabs/spr/transaction';
import { beforeAll, describe, expect, it } from 'vitest';
import {
  COMPUTE_UNITS, POOL_TREE, createMarketInstruction, creationDepositInstruction, ghostTransaction, publicOrderInstruction,
} from '../shared/src/ghost-engine/instructions.js';
import { type EngineSite, type EngineWallet, derivedDepositKeys, launch } from '../shared/src/ghost-engine/index.js';
import { type MarketAddress, type OrderTerms, SOL_ASSET, depositNoteHash, marketAddress, ringElement } from '../shared/src/ghost-engine/order.js';
import { SUPPLY } from '../shared/src/ghost-engine/profile.js';
import { addSignature } from '../shared/src/signing.js';
import { decompileMessage } from '../shared/src/tx.js';
import { RUN, accountAfter, butForSlot, fixtureBytes, markets, ringAsRegistered, roles, same, script, serviceSeed, transaction, transactions, unhex, walletSeeds } from './ghost-engine-run.js';
import { ledgerAt } from './ghost-engine-stand.js';

/** Where the validator answers. */
const LEDGER: string | undefined = process.env['GHOST_ENGINE_LEDGER'] || undefined;
/** Where to write down what was confirmed, if anywhere. */
const RECORD: string | undefined = process.env['GHOST_ENGINE_LEDGER_RECORD'] || undefined;
const NO_LEDGER = 'GHOST_ENGINE_LEDGER does not name a local validator that was started from the run GHOST_ENGINE_RUN names';

const decode = getAddressDecoder();
const PROGRAM = decode.decode(new Uint8Array(32).fill(84));
const keypair = (seed: Uint8Array): ShieldedKeypair => ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(seed as never));
/**
 * Where the account of a market keeps the slot it was created in, and the pool's tree the slot of its newest
 * root: eight bytes each. The market's account is written by the GHOST program and holds that slot nowhere else.
 * The tree is written by the pool program: if that keeps the slot in further places, the test finds and counts them.
 */
const MARKET_SLOT_AT = 672;
const TREE_SLOT_AT = 120;
/** What a signature costs, in lamports. */
const SIGNATURE_FEE = 5_000n;

describe('an account of another ledger', () => {
  it('is told from the run\'s by more than the slot in it', () => {
    const run = new Uint8Array(64).map((_, i) => i);
    const slotAt = (b: Uint8Array, at: number, slot: bigint): Uint8Array => {
      const out = new Uint8Array(b);
      Buffer.from(out.buffer).writeBigUInt64LE(slot, at);
      return out;
    };
    const there = slotAt(run, 16, 77n);
    const here = slotAt(run, 16, 119n);
    expect(butForSlot(here, there, 16, 119n)).toEqual({ same: true, places: 1 });
    // The slot is not the one it landed in; a byte elsewhere is another; the length is another.
    expect(butForSlot(here, there, 16, 118n).same).toBe(false);
    expect(butForSlot(Uint8Array.from(here, (b, i) => (i === 40 ? b ^ 1 : b)), there, 16, 119n)).toMatchObject({ same: false, why: 'byte 40 is not the run\'s, and 0 more' });
    expect(butForSlot(here.subarray(1), there, 16, 119n).same).toBe(false);
    // The same slot kept in a second place, wherever it is: found only if looking for it is allowed, and counted.
    for (const second of [32, 43]) {
      const [there2, here2] = [slotAt(there, second, 77n), slotAt(here, second, 119n)];
      expect(butForSlot(here2, there2, 16, 119n).same).toBe(false);
      expect(butForSlot(here2, there2, 16, 119n, true)).toEqual({ same: true, places: 2 });
      // A second place that holds anything else than the two slots is a difference.
      expect(butForSlot(slotAt(here, second, 120n), there2, 16, 119n, true).same).toBe(false);
      expect(butForSlot(here2, slotAt(there, second, 76n), 16, 119n, true).same).toBe(false);
    }
    // Two slots whose bytes differ in more than the lowest: 255 and 256.
    expect(butForSlot(slotAt(run, 16, 256n), slotAt(run, 16, 255n), 16, 256n)).toEqual({ same: true, places: 1 });
    expect(butForSlot(slotAt(slotAt(run, 16, 256n), 50, 256n), slotAt(slotAt(run, 16, 255n), 50, 255n), 16, 256n, true)).toEqual({ same: true, places: 2 });
  });
});

describe.skipIf(!RUN || !LEDGER)('the transactions of this repository on a ledger', () => {
  const rpc = createSolanaRpc(LEDGER ?? 'http://127.0.0.1:1');
  const wallets = new Map<string, KeyPairSigner>();
  const byName = new Map<string, KeyPairSigner>();
  const service = (): ShieldedKeypair => keypair(serviceSeed());
  const marketOf = async (label: string): Promise<MarketAddress> => marketAddress(PROGRAM, decode.decode(markets()[label]?.mint ?? new Uint8Array(32)), service().viewingPublicKey().toBytes());
  const count = { sent: 0, built: 0, taken: 0 };

  const data = async (address: Address): Promise<Uint8Array | undefined> => {
    const got = await rpc.getAccountInfo(address, { encoding: 'base64', commitment: 'confirmed' }).send();
    return got.value === null ? undefined : new Uint8Array(Buffer.from(got.value.data[0], 'base64'));
  };
  const lamports = async (address: Address): Promise<bigint> => (await rpc.getBalance(address, { commitment: 'confirmed' }).send()).value;

  /** One instruction in a transaction of this repository's making, signed by the test wallet that pays, sent, and confirmed: the slot it landed in. */
  const send = async (name: string, instruction: Instruction, payer: Address, computeUnits: number, how: 'built' | 'taken' = 'built'): Promise<bigint> => {
    const signer = wallets.get(payer);
    if (!signer) throw new Error(`${name}: no test wallet of the run has the address ${payer}`);
    const latest = (await rpc.getLatestBlockhash({ commitment: 'confirmed' }).send()).value;
    const signed = await addSignature(signer, ghostTransaction(instruction, { payer, lifetime: latest, computeUnits }));
    const signature: Signature = getSignatureFromTransaction(signed);
    try {
      await rpc.sendTransaction(getBase64EncodedWireTransaction(signed), { encoding: 'base64', preflightCommitment: 'confirmed' }).send();
    } catch (error) {
      const context = JSON.stringify((error as { context?: unknown }).context ?? {}, (_, v: unknown) => (typeof v === 'bigint' ? v.toString() : v));
      throw new Error(`${name}: the validator did not take the transaction: ${(error as Error).message} ${context.slice(0, 1500)}`);
    }
    for (let i = 0; i < 600; i++) {
      const status = (await rpc.getSignatureStatuses([signature]).send()).value[0];
      if (status && (status.confirmationStatus === 'confirmed' || status.confirmationStatus === 'finalized')) {
        if (status.err !== null) throw new Error(`${name}: the transaction failed on the ledger: ${JSON.stringify(status.err, (_, v: unknown) => (typeof v === 'bigint' ? v.toString() : v))}`);
        count.sent += 1;
        count[how] += 1;
        if (RECORD) appendFileSync(RECORD, `${name}\t${signature}\t${status.slot}\t${how}\n`);
        return status.slot;
      }
      await new Promise((resolve) => setTimeout(resolve, 100));
    }
    throw new Error(`${name}: the transaction was not confirmed within a minute`);
  };

  /** The run's own instruction of that name, sent again as it was. */
  const again = async (name: string): Promise<bigint> => {
    const sent = decompileMessage(transaction(name).message);
    const instruction = sent.instructions[0];
    if (!instruction) throw new Error(`${name}: the run's transaction has no instruction`);
    return send(name, instruction, sent.feePayer, sent.computeUnitLimit ?? 0, 'taken');
  };

  const u64 = (b: Uint8Array, at: number): bigint => Buffer.from(b.subarray(at, at + 8)).readBigUInt64LE();

  /** An account of this ledger is the run's but for the slot in it: see `butForSlot`. */
  const sameButSlot = (got: Uint8Array | undefined, want: Uint8Array, at: number, slot: bigint, what: string, elsewhere?: { places: number }): void => {
    expect(got, what).toBeDefined();
    if (!got) return;
    const found = butForSlot(got, want, at, slot, elsewhere !== undefined);
    expect(found.same, `${what} is not the run's but for the slot in it: ${found.why}`).toBe(true);
    if (elsewhere) elsewhere.places = Math.max(elsewhere.places, found.places);
  };
  /** In how many places the pool's tree keeps the slot of its newest root. */
  const inTheTree = { places: 0 };

  beforeAll(async () => {
    await initializePoseidon();
    for (const [name, seed] of Object.entries(walletSeeds())) {
      const signer = await createKeyPairSignerFromPrivateKeyBytes(seed);
      wallets.set(signer.address, signer);
      byName.set(name, signer);
    }
  });

  it('finds a validator of the run\'s version, with the three programs and a ledger that is new', async () => {
    const version = await rpc.getVersion().send();
    expect(version['solana-core']).toBe('4.3.2');
    for (const program of [PROGRAM, 'ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW' as Address, 'TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA' as Address]) {
      const got = await rpc.getAccountInfo(program, { encoding: 'base64', commitment: 'confirmed' }).send();
      expect(got.value?.executable, program).toBe(true);
    }
    // A ring is registered once: on a ledger that has it already, what follows cannot be done again.
    expect(await data(await ringAuthAddress(PROGRAM)), 'this ledger already has the ring: start the validator anew').toBeUndefined();
    // Every test wallet the run's transactions were signed by is here, with lamports.
    for (const [name, signer] of byName) expect(await lamports(signer.address), name).toBeGreaterThan(0n);
  }, 120_000);

  it('brings the ring up as the run did: its registration and its activation, sent again', async () => {
    await again('registration');
    const registered = await data(await ringAuthAddress(PROGRAM));
    expect(registered && same(registered, ringAsRegistered())).toBe(true);
    await again('activation');
    const active = await data(await ringAuthAddress(PROGRAM));
    expect(active?.length).toBe(registered?.length);
    expect(active && registered && same(active, registered)).toBe(false);
  }, 120_000);

  it('creates the three markets of the run: each account is the run\'s but for the slot it was created in', async () => {
    const public_ = roles();
    const creator = byName.get('creator');
    expect(creator).toBeDefined();
    if (!creator) return;
    const ring = ringElement(PROGRAM);
    // In the order the run created them: the order of its transactions.
    const order = transactions().map((t) => /^\d{3}-create_(.+)$/.exec(t.file)?.[1]).filter((label): label is string => label !== undefined);
    expect(order.length).toBe(3);
    for (const label of order) {
      const m = markets()[label];
      expect(m, label).toBeDefined();
      if (!m) continue;
      const market = await marketOf(label);
      // The two notes the market is created for are named in its creation, before they are deposited: their
      // hidden owners are in the run's deposit, which this creator would have drawn herself.
      const supplied = decodeRingDepositInstructionData(new Uint8Array(decompileMessage(transaction(`supply_${label}`).message).instructions[0]?.data ?? []).subarray(2));
      const notes = [depositNoteHash(ring, m.mint, SUPPLY, new Uint8Array(32), supplied.deposits[0]?.ownerUtxoHash ?? new Uint8Array(0)), depositNoteHash(ring, SOL_ASSET, 1n, new Uint8Array(32), supplied.deposits[1]?.ownerUtxoHash ?? new Uint8Array(0))] as const;
      const create = createMarketInstruction(PROGRAM, creator.address, { config: { market, ring, bps: m.bps, creatorOwnerHash: unhex(public_['creator']?.ownerHash ?? ''), platformOwnerHash: unhex(public_['platform']?.ownerHash ?? '') }, notes, name: m.name, symbol: m.symbol, link: m.link });
      const slot = await send(`create_${label}`, create, creator.address, COMPUTE_UNITS.createMarket);
      sameButSlot(await data(market.account), accountAfter(`create_${label}`, 'market'), MARKET_SLOT_AT, slot, `the account of market ${label}`);
    }
  }, 120_000);

  it('deposits what the run deposited before its first market opened: after each, the tree is the run\'s', async () => {
    const creatorSeed = walletSeeds()['creator'] ?? new Uint8Array(32);
    const creator = byName.get('creator');
    expect(creator).toBeDefined();
    if (!creator) return;
    const key = service();
    const tree = getTreeAddress(POOL_TREE);
    const labels = Object.keys(markets());
    // The run's transactions up to its first door, in their order, after the ring was brought up and the markets created.
    const all = transactions().map((t) => t.file).filter((f) => /^\d{3}-/.test(f));
    const first = all.findIndex((f) => f.includes('.'));
    const before = all.slice(0, first < 0 ? all.length : first).map((f) => f.slice(4)).filter((name) => !['registration', 'activation'].includes(name) && !name.startsWith('create_'));
    expect(before.length).toBeGreaterThanOrEqual(6);
    for (const name of before) {
      let slot: bigint;
      const label = /^supply_(.+)$/.exec(name)?.[1];
      if (label !== undefined) {
        // The deposit of a market's two notes, built here: the blindings are in the bodies the service reads.
        const recorded = decodeRingDepositInstructionData(new Uint8Array(decompileMessage(transaction(name).message).instructions[0]?.data ?? []).subarray(2));
        const blindings = recorded.deposits.map((d) => key.decryptRingDeposit(d.encrypted.ciphertext, X25519PublicKey.fromBytes(d.encrypted.txViewingPublicKey), d.encrypted.salt));
        const n = BigInt(2 * labels.indexOf(label));
        const note = (i: 0 | 1) => ({ blinding: blindings[i] ?? new Uint8Array(0), context: fixtureBytes('creation-context', n + BigInt(i)), salt: fixtureBytes('creation-salt', n + BigInt(i)).subarray(16), viewTag: fixtureBytes('creation-tag', n + BigInt(i)) });
        const deposit = await creationDepositInstruction(PROGRAM, creator.address, keypair(creatorSeed), await marketOf(label), [note(0), note(1)]);
          slot = await send(name, deposit, creator.address, COMPUTE_UNITS.deposit);
      } else {
        slot = await again(name);
      }
      sameButSlot(await data(tree), accountAfter(name, 'tree'), TREE_SLOT_AT, slot, `the tree after ${name}`, inTheTree);
    }
  }, 180_000);

  it('places every public order of the run: the pool holds the lamports of each, and its maker paid them and the fee', async () => {
    const seeds = walletSeeds();
    const key = service();
    const pool = getSolInterfaceAddress();
    const tree = getTreeAddress(POOL_TREE);
    let placed = 0;
    for (const l of script().filter((x) => x.kind === 'public')) {
      const seed = seeds[l.detail['maker'] ?? ''] ?? new Uint8Array(32);
      const maker = keypair(seed);
      const wallet = byName.get(l.detail['maker'] ?? '');
      expect(wallet, l.name).toBeDefined();
      if (!wallet) continue;
      const entry = decodeRingDepositInstructionData(new Uint8Array(decompileMessage(transaction(l.name).message).instructions[0]?.data ?? []).subarray(2)).deposits[0];
      expect(entry, l.name).toBeDefined();
      if (!entry) continue;
      const body = key.decryptRingDeposit(entry.encrypted.ciphertext, X25519PublicKey.fromBytes(entry.encrypted.txViewingPublicKey), entry.encrypted.salt);
      const terms: OrderTerms = { side: 'buy', limit: BigInt(l.detail['limit'] ?? '0'), lastSlot: BigInt(l.detail['expiry'] ?? '0'), nonce: BigInt(l.detail['nonce'] ?? '0'), pay: maker.shieldedAddress() };
      const amount = BigInt(l.detail['amount'] ?? '0');
      const order = await publicOrderInstruction(PROGRAM, wallet.address, maker, { market: await marketOf(l.detail['market'] ?? ''), terms, lamports: amount, blinding: body.subarray(0, 32), salt: entry.encrypted.salt, viewTag: entry.viewTag });
      const [held, had, was] = [await lamports(pool), await lamports(wallet.address), await data(tree)];
      const slot = await send(l.name, order.instruction, wallet.address, COMPUTE_UNITS.deposit);
      expect((await lamports(pool)) - held, `${l.name}: what the pool holds more`).toBe(amount);
      expect(had - (await lamports(wallet.address)), `${l.name}: what its maker has less`).toBe(amount + SIGNATURE_FEE + BigInt(COMPUTE_UNITS.deposit / 1_000));
      // The tree took a leaf: its newest root is of this slot, and it is another tree than before.
      const now = await data(tree);
      expect(now && u64(now, TREE_SLOT_AT), l.name).toBe(slot);
      expect(now && was && same(now, was), l.name).toBe(false);
      placed += 1;
    }
    expect(placed).toBeGreaterThanOrEqual(10);
    console.log(`ledger: ${count.sent} transactions of this repository's making confirmed on the local validator, none failed: ${count.built} instructions built here (3 creations, 3 deposits of a supply, ${placed} public orders), ${count.taken} taken from the run as they were; the pool's tree keeps the slot of its newest root in ${inTheTree.places} place${inTheTree.places === 1 ? '' : 's'}`);
  }, 300_000);

  it('refuses a launch from nothing before anything is signed: the pool of this ledger does not let just anybody add a token', async () => {
    const alice = byName.get('alice');
    expect(alice).toBeDefined();
    if (!alice) return;
    const keys = keypair(walletSeeds()['alice'] ?? new Uint8Array(32));
    let signed = 0;
    const wallet: EngineWallet = {
      address: alice.address,
      shielded: keys.shieldedAddress(),
      depositKeys: derivedDepositKeys(LocalShieldedKeys.fromKeypair(keys)),
      sign(transaction) {
        signed += 1;
        return addSignature(alice, transaction);
      },
    };
    // A site that must not be asked anything: the launch stops before it has a reason to.
    const never = (): never => {
      throw new Error('the site was asked');
    };
    const site: EngineSite = { config: never, market: never, quote: never, opening: never, register: never, askForFees: never };
    const before = await lamports(alice.address);
    const refused = await launch(wallet, ledgerAt(LEDGER ?? ''), site, { program: PROGRAM, service: service().shieldedAddress(), platform: keypair(walletSeeds()['platform'] ?? new Uint8Array(32)).shieldedAddress() }, { name: 'No Launch', symbol: 'NOPE', link: '', bps: 200 }).catch((error: unknown) => error);
    expect(refused).toMatchObject({ name: 'FlowError', code: 'POOL_CLOSED_TO_NEW_TOKENS', step: 'token' });
    expect([signed, await lamports(alice.address)]).toEqual([0, before]);
  });
});

if (!RUN || !LEDGER) describe('the transactions of this repository on a ledger', () => {
  it.skip(NO_LEDGER, () => {});
});
