/**
 * The launchpad and the service together, on a ledger.
 *
 * A local validator started from the accounts and programs a run of the
 * engine started from, and beside it the engine's service as a process of its
 * own, reading that ledger. This file does, with this repository's code, the
 * public path of a market from its creation to its first fills:
 *
 *   - a creator creates a market the run does not have, with what she draws
 *     herself, and deposits its supply;
 *   - she asks this site for the opening, which the service makes, and sends
 *     it;
 *   - a trader asks this site what a purchase would get, and makes a public
 *     order;
 *   - whoever runs the service lets it work: it fills the order, with its
 *     proofs, and pays the creator's share when she asks for it.
 *
 * Everything the public would ask goes through this site's own routes, over
 * real HTTP, to the service's door. What the service shows of the market
 * after each fill is held against this repository's own arithmetic: the
 * price is where the launch profile says that purchase moves it.
 *
 * The service makes the proofs. Nothing here does. It runs only where
 * `GHOST_ENGINE_RUN` names the run, `GHOST_ENGINE_LEDGER` a validator that
 * was started anew from it, `GHOST_ENGINE_SERVICE` the service's program,
 * built from that run's sources, `GHOST_ENGINE_RELATION` a copy of the run's
 * folder of the market relation, `GHOST_ENGINE_REFUND` one of its folder of
 * the refund relation, and `GHOST_ENGINE_SERVICE_HOME` a folder
 * this test may fill: the service's work, and what it says, are left there.
 * Where `GHOST_ENGINE_LEDGER_RECORD` names a file, every transaction this file
 * sent and saw confirmed is written to it: what it was, its signature, its
 * slot. Whoever wants to can then ask the validator.
 */
import { type ChildProcess, spawn } from 'node:child_process';
import { appendFileSync, chmodSync, copyFileSync, mkdirSync, openSync } from 'node:fs';
import type { AddressInfo } from 'node:net';
import { join } from 'node:path';
import { createInterface } from 'node:readline';
import {
  type Address, type Instruction, type KeyPairSigner, type Signature,
  createKeyPairSignerFromPrivateKeyBytes, createSolanaRpc, getAddressDecoder, getAddressEncoder, getBase64EncodedWireTransaction, getSignatureFromTransaction,
} from '@solana/kit';
import { ShieldedKeypair, SigningKey, initializePoseidon } from '@heliuslabs/spr/keypair';
import express from 'express';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { ghostEngineRouter } from '../server/src/ghost-engine.js';
import { RateLimiter } from '../server/src/http.js';
import { type GhostDoors, type DoorInstruction, ghostDoors } from '../shared/src/ghost-engine/doors.js';
import { drawBlinding, drawCreationNote, drawNonce, drawSalt, drawViewTag } from '../shared/src/ghost-engine/draw.js';
import { COMPUTE_UNITS, doorInstruction, ghostTransaction, marketCreationInstructions, publicOrderInstruction } from '../shared/src/ghost-engine/instructions.js';
import type { MarketAddress } from '../shared/src/ghost-engine/order.js';
import { FEE_TIERS_BPS, START_VALUATION, type MarketState, type Phase, fill, openingState, quoteOfView, roundedDown, valuationOf } from '../shared/src/ghost-engine/profile.js';
import { addSignature } from '../shared/src/signing.js';
import { ledgerPlatform, ledgerProgram, ringSteps } from './ghost-engine-ring.js';
import { RUN, hex, markets, roles, serviceSeed, walletSeeds } from './ghost-engine-run.js';

const LEDGER: string | undefined = process.env['GHOST_ENGINE_LEDGER'] || undefined;
const SERVICE: string | undefined = process.env['GHOST_ENGINE_SERVICE'] || undefined;
const RELATION: string | undefined = process.env['GHOST_ENGINE_RELATION'] || undefined;
const REFUND: string | undefined = process.env['GHOST_ENGINE_REFUND'] || undefined;
const HOME: string | undefined = process.env['GHOST_ENGINE_SERVICE_HOME'] || undefined;
const RECORD: string | undefined = process.env['GHOST_ENGINE_LEDGER_RECORD'] || undefined;
const ALL = Boolean(RUN && LEDGER && SERVICE && RELATION && REFUND && HOME);
const NOT_ALL = 'the run, a validator started from it, the service built from it, a copy of each of its two relations and a folder for the service are not all named';

const decode = getAddressDecoder();
const PROGRAM = ledgerProgram();
const keypair = (seed: Uint8Array): ShieldedKeypair => ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(seed as never));
const SOL = 1_000_000_000n;
/** The least fee the engine's runs start the service with, in lamports: an order whose fee would be less is not filled. */
const LEAST_FEE = 30_000n;
/**
 * How the service of this file shows a market: as it stood when the last step ended, a step being so many slots,
 * and rounded down to so many digits. A quote is made from what is shown; a fill from the market as it is.
 */
const STEP_SLOTS = 8;
const DIGITS = 3;

describe.skipIf(!ALL)('the launchpad and the service on a ledger', () => {
  const rpc = createSolanaRpc(LEDGER ?? 'http://127.0.0.1:1');
  const wallets = new Map<string, KeyPairSigner>();
  const byName = new Map<string, KeyPairSigner>();
  const service = (): ShieldedKeypair => keypair(serviceSeed());
  let child: ChildProcess | undefined;
  let operator: GhostDoors | undefined;
  let site = '';
  let closeSite: (() => Promise<void>) | undefined;
  /** What the service shows of a market that stands in `of`: the phase, and the valuation rounded down. */
  const viewOf = (of: MarketState): { phase: Phase; valuation: bigint } => ({ phase: of.phase, valuation: roundedDown(valuationOf(of), DIGITS) });
  /** The market this file creates, and where the launch profile says it stands. */
  let market: MarketAddress | undefined;
  let mint = '';
  let bps = 0n;
  let state: MarketState = openingState();
  const count = { sent: 0, fills: 0, claims: 0 };
  /** How far this file has come. Each step needs the one before it: one that did not get through fails the rest at once. */
  let reached = 0;
  const cameAfter = (step: number): void => expect(reached, 'an earlier step of this file did not get through').toBe(step);

  const slotNow = async (): Promise<bigint> => rpc.getSlot({ commitment: 'confirmed' }).send();
  const data = async (address: Address): Promise<Uint8Array | undefined> => {
    const got = await rpc.getAccountInfo(address, { encoding: 'base64', commitment: 'confirmed' }).send();
    return got.value === null ? undefined : new Uint8Array(Buffer.from(got.value.data[0], 'base64'));
  };

  /** One instruction in a transaction of this repository's making, signed by the test wallet that pays, sent, and confirmed. */
  const send = async (name: string, instruction: Instruction, payer: Address, computeUnits: number): Promise<bigint> => {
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
        if (RECORD) appendFileSync(RECORD, `${name}\t${signature}\t${status.slot}\n`);
        return status.slot;
      }
      await new Promise((resolve) => setTimeout(resolve, 100));
    }
    throw new Error(`${name}: the transaction was not confirmed within a minute`);
  };

  /** What this site answers, over HTTP. */
  const get = async (path: string): Promise<Record<string, unknown>> => (await (await fetch(`${site}${path}`)).json()) as Record<string, unknown>;
  const post = async (path: string, body: unknown): Promise<Record<string, unknown>> =>
    (await (await fetch(`${site}${path}`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) })).json()) as Record<string, unknown>;
  /** Asks this site for the market until it shows what is waited for, or a minute has passed: the site keeps an answer for a moment. */
  const shown = async (until: (m: Record<string, unknown>) => boolean): Promise<Record<string, unknown>> => {
    let last: Record<string, unknown> = {};
    for (let i = 0; i < 120; i++) {
      last = await get(`/market/${mint}`);
      if (until(last)) return last;
      await new Promise((resolve) => setTimeout(resolve, 500));
    }
    return last;
  };

  beforeAll(async () => {
    await initializePoseidon();
    for (const [name, seed] of Object.entries(walletSeeds())) {
      const signer = await createKeyPairSignerFromPrivateKeyBytes(seed);
      wallets.set(signer.address, signer);
      byName.set(name, signer);
    }
  });

  afterAll(async () => {
    if (closeSite) await closeSite();
    if (child && child.exitCode === null) {
      const ended = new Promise((resolve) => child?.once('exit', resolve));
      child.kill('SIGTERM');
      await Promise.race([ended, new Promise((resolve) => setTimeout(resolve, 5_000))]);
      if (child.exitCode === null) child.kill('SIGKILL');
    }
  });

  /** Does the node hand out the block of a slot? One it has confirmed and cannot read back is answered with nothing. */
  const handsOut = async (slot: bigint): Promise<boolean> => {
    const asked = await fetch(LEDGER ?? '', {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ jsonrpc: '2.0', id: 1, method: 'getBlock', params: [Number(slot), { encoding: 'json', transactionDetails: 'none', rewards: false, commitment: 'confirmed', maxSupportedTransactionVersion: 1 }] }),
    });
    const answer = (await asked.json()) as { result?: unknown };
    return answer.result !== undefined && answer.result !== null;
  };

  it('brings the ring up, starts the service beside the ledger, and puts this site in front of its door', async () => {
    cameAfter(0);
    expect((await rpc.getVersion().send())['solana-core']).toBe('4.3.2');
    // The first slot the service reads. A local validator begins with a jump to its first slot, and the block
    // right after the jump is one it never hands out: the service would wait for it and give up. So the service
    // begins at a slot whose block the node does hand out, and everything this file does comes after it.
    let first = (await slotNow()) + 1n;
    for (let waited = 0; ; waited++) {
      if ((await slotNow()) > first && (await handsOut(first))) break;
      if ((await slotNow()) > first + 2n) first += 1n;
      expect(waited, 'the validator hands out no block').toBeLessThan(600);
      await new Promise((resolve) => setTimeout(resolve, 100));
    }
    for (const step of await ringSteps(PROGRAM)) await send(step.name, step.instruction, step.payer, step.computeUnits);
    // The service: its master secret in a file nobody else can read, the platform's address, the circuit tool and
    // the market relation, a folder for its work, the least fee, its node, the first slot it reads, how often it
    // looks at a delivery and at its door, its door on a port of its own choosing, no work unless it is asked, the
    // step and the digits of what it shows, and no indexer: on a ledger this young the first tree of spent notes
    // is the ledger's.
    const home = HOME ?? '';
    const run = RUN ?? '';
    mkdirSync(join(home, 'work'), { recursive: true });
    copyFileSync(join(run, 'fixtures', 'master.txt'), join(home, 'master.txt'));
    chmodSync(join(home, 'master.txt'), 0o600);
    const platform = ledgerPlatform();
    const said = openSync(join(home, 'service.stderr.txt'), 'a');
    child = spawn(
      SERVICE ?? '',
      [join(home, 'master.txt'), hex(platform.toBytes()), join(run, 'tools', 'xark'), RELATION ?? '', join(home, 'work'), LEAST_FEE.toString(), LEDGER ?? '', first.toString(), '100', '127.0.0.1:0', '0', STEP_SLOTS.toString(), DIGITS.toString(), '-', REFUND ?? ''],
      { env: { PATH: process.env['PATH'] ?? '', HOME: home, LANG: 'C.UTF-8', ZOLANA_PROVER_URL: 'http://127.0.0.1:3001', NO_PROXY: '127.0.0.1,localhost', no_proxy: '127.0.0.1,localhost' }, stdio: ['ignore', 'pipe', said] },
    );
    const ready = await new Promise<string>((resolve, reject) => {
      const lines = createInterface({ input: child?.stdout ?? process.stdin });
      const late = setTimeout(() => reject(new Error('the service did not say that it is ready within two minutes: see service.stderr.txt in its folder')), 120_000);
      lines.once('line', (line) => {
        clearTimeout(late);
        resolve(line);
      });
      child?.once('exit', (code) => reject(new Error(`the service ended before it was ready (it gave ${code}): see service.stderr.txt in its folder`)));
    });
    const door = /^READY door=(127\.0\.0\.1:\d+) wallet=([0-9a-f]{64}) address=([0-9a-f]{198})$/.exec(ready);
    expect(door, ready).not.toBeNull();
    // The service is the wallet and the address its master secret makes it: the keys this repository derives from
    // the same secret are the same keys.
    expect(door?.[2]).toBe(roles()['service']?.solana);
    expect(door?.[3]).toBe(hex(service().shieldedAddress().toBytes()));
    operator = ghostDoors({ baseUrl: `http://${door?.[1]}`, timeoutMs: 300_000 });
    const status = await operator.status();
    expect([status.markets, status.open, status.orders]).toEqual([0n, 0n, 0n]);
    // This site, with nothing but the address of the service's door.
    const app = express();
    app.use('/api/ghost-engine', ghostEngineRouter(`http://${door?.[1]}`, new RateLimiter()));
    const server = app.listen(0, '127.0.0.1');
    await new Promise<void>((resolve, reject) => {
      server.once('listening', resolve);
      server.once('error', reject);
    });
    site = `http://127.0.0.1:${(server.address() as AddressInfo).port}/api/ghost-engine`;
    closeSite = () => new Promise<void>((resolve, reject) => server.close((error) => (error ? reject(error) : resolve())));
    expect((await get('/profile'))['supply']).toBeDefined();
    reached = 1;
  }, 300_000);

  it('creates a market the run does not have, and is told that it cannot be opened before its supply is there', async () => {
    cameAfter(1);
    const creator = byName.get('creator');
    expect(creator).toBeDefined();
    if (!creator) return;
    // A mint of the run's ledger, whose supply the creator holds; a fee the run did not give it; notes drawn here.
    const [label, of] = Object.entries(markets())[1] ?? ['', undefined];
    expect(of, label).toBeDefined();
    if (!of) return;
    const tier = FEE_TIERS_BPS.find((t) => t !== of.bps) ?? FEE_TIERS_BPS[0];
    bps = BigInt(tier);
    mint = hex(of.mint);
    const made = await marketCreationInstructions(PROGRAM, creator.address, keypair(walletSeeds()['creator'] ?? new Uint8Array(32)), {
      mint: decode.decode(of.mint),
      bps: tier,
      name: 'Launchpad Test',
      symbol: 'LPTEST',
      link: '',
      serviceViewingKey: service().viewingPublicKey().toBytes(),
      platformOwnerHash: ledgerPlatform().ownerHash(),
      notes: [drawCreationNote(), drawCreationNote()],
    });
    market = made.market;
    expect(await get(`/market/${mint}`)).toEqual({ shown: false, why: 'no_such_market' });
    await send('create', made.create, creator.address, COMPUTE_UNITS.createMarket);
    expect(await shown((m) => m['why'] === 'not_open')).toEqual({ shown: false, why: 'not_open' });
    const early = await get(`/opening/${mint}`);
    expect(early['ready']).toBe(false);
    await send('supply', made.deposit, creator.address, COMPUTE_UNITS.deposit);
    expect(new Uint8Array(getAddressEncoder().encode(made.market.account)).length).toBe(32);
    reached = 2;
  }, 300_000);

  it('opens it: the opening the service makes, asked for through this site and sent by the creator', async () => {
    cameAfter(2);
    const creator = byName.get('creator');
    expect(creator && market).toBeDefined();
    if (!creator || !market) return;
    const answer = await get(`/opening/${mint}`);
    expect(answer['ready'], JSON.stringify(answer).slice(0, 300)).toBe(true);
    const handed = (answer['instructions'] as DoorInstruction[] | undefined) ?? [];
    expect(handed.length).toBe(1);
    const before = await data(market.account);
    const first = handed[0];
    if (!first) return;
    await send('opening', (await doorInstruction(first, { creator: creator.address, program: PROGRAM, market: market.account })).instruction, creator.address, COMPUTE_UNITS.opening);
    const after = await data(market.account);
    expect(before && after && hex(before) !== hex(after)).toBe(true);
    // The public is shown the market as it is opened: on the curve, the whole supply worth 30 SOL.
    expect(await shown((m) => m['shown'] === true)).toEqual({ shown: true, slot: expect.stringMatching(/^[0-9]+$/), phase: 'curve', valuation: START_VALUATION.toString(), progress: 0 });
    expect(await get(`/opening/${mint}`)).toEqual({ ready: false, why: 'the_market_is_open' });
    state = openingState();
    reached = 3;
  }, 300_000);

  /** A public order by one of the run's test wallets, with what this file draws; then a turn of the service, which fills it. */
  const buy = async (who: string, lamports: bigint): Promise<void> => {
    const wallet = byName.get(who);
    expect(wallet && market && operator, who).toBeDefined();
    if (!wallet || !market || !operator) return;
    const maker = keypair(walletSeeds()[who] ?? new Uint8Array(32));
    // What this site says the purchase would get is what this repository computes from what is shown: the market
    // as it stood when the last step ended, rounded.
    const view = viewOf(state);
    const was = await shown((m) => m['valuation'] === view.valuation.toString());
    expect(was['valuation']).toBe(view.valuation.toString());
    const quote = await get(`/quote/${mint}?side=buy&amount=${lamports}`);
    const own = quoteOfView(view, bps, 'buy', lamports, LEAST_FEE);
    expect(own.quoted).toBe(true);
    if (!own.quoted) return;
    expect(quote).toEqual({ quoted: true, estimate: true, out: own.out.toString(), fee: own.fee.toString(), price: own.price.toString(), change: own.change.toString(), graduates: own.graduates });
    // The fill itself is made from the market as it is, which this file knows because it made every order so far.
    // The price of a fill is the least limit it accepts: with any limit below it the order would not be filled.
    const filled = fill(state, bps, 'buy', lamports);
    expect(filled).not.toBeNull();
    if (!filled) return;
    const order = await publicOrderInstruction(PROGRAM, wallet.address, maker, {
      market,
      terms: { side: 'buy', limit: filled.price, lastSlot: (await slotNow()) + 5_000n, nonce: drawNonce(), pay: maker.shieldedAddress() },
      lamports,
      blinding: drawBlinding(),
      salt: drawSalt(),
      viewTag: drawViewTag(),
    });
    await send(`order_of_${who}`, order.instruction, wallet.address, COMPUTE_UNITS.deposit);
    const turn = await operator.work();
    expect(turn, 'what the service said of its turn').toMatch(/(^| )delivered=fill-/);
    count.fills += 1;
    state = filled.next;
    // When the step has ended, the public is shown where the launch profile puts the market after that purchase.
    expect(viewOf(state).valuation).toBeGreaterThan(view.valuation);
    const now = await shown((m) => m['valuation'] !== was['valuation']);
    expect(now['valuation']).toBe(viewOf(state).valuation.toString());
  };

  it('fills a purchase: the estimate is this repository\'s own, and the price moves to where the launch profile puts it', async () => {
    cameAfter(3);
    await buy('bob', 2n * SOL);
    reached = 4;
  }, 600_000);

  it('fills a second purchase, of another trader, from where the first left the market', async () => {
    cameAfter(4);
    await buy('carol', SOL / 2n);
    expect(valuationOf(state)).toBeGreaterThan(START_VALUATION);
    reached = 5;
  }, 600_000);

  it('pays the creator her share of the fees when she asks for it through this site, and the price does not move', async () => {
    cameAfter(5);
    expect(operator).toBeDefined();
    if (!operator) return;
    // The service pays a share to an address it has been told: the market's account holds only what the address
    // commits to. So the creator gives this site her shielded address first.
    const creator = keypair(walletSeeds()['creator'] ?? new Uint8Array(32)).shieldedAddress();
    expect(await post('/register', { address: hex(creator.toBytes()) })).toEqual({ registered: true });
    expect(await post('/claim', { market: mint })).toEqual({ claim: 'queued' });
    const turn = await operator.work();
    expect(turn, 'what the service said of its turn').toMatch(/(^| )delivered=claim-[0-9a-f]+-creator-/);
    count.claims += 1;
    // Fees are owed on two ledgers and are no part of any price.
    await new Promise((resolve) => setTimeout(resolve, 400 * (STEP_SLOTS + 2) + 2_500));
    expect((await get(`/market/${mint}`))['valuation']).toBe(viewOf(state).valuation.toString());
    const bob = keypair(walletSeeds()['bob'] ?? new Uint8Array(32)).shieldedAddress();
    expect(await post('/register', { address: hex(bob.toBytes()) })).toEqual({ registered: true });
    const status = await operator.status();
    expect([status.markets, status.open, status.orders]).toEqual([1n, 1n, 0n]);
    console.log(`service: ${count.sent} transactions of this repository's making confirmed, among them the creation of a market at ${bps} hundredths of a percent, its supply and its opening; the service filled ${count.fills} public orders and paid ${count.claims} fee ledger; the valuation it shows, in steps of ${STEP_SLOTS} slots and rounded to ${DIGITS} digits, went from ${START_VALUATION} to ${viewOf(state).valuation}, which is what this repository computes`);
  }, 600_000);
});

if (!ALL) describe('the launchpad and the service on a ledger', () => {
  it.skip(NOT_ALL, () => {});
});
