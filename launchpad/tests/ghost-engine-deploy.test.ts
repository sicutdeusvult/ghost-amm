/**
 * The deployment of a GHOST program, rehearsed on a ledger: what the loader
 * left of a program file it was given, and how the program's ring comes up
 * from there, step by step.
 *
 * Whoever runs this test has started a local validator that holds the
 * program at the address it was built for, and has then deployed the same
 * file once more, through the loader, with the Solana tools and a throwaway
 * key: at an address the program was not built for, since nobody but its
 * owner holds the key of its own. This file reads what the loader left
 * there. Then it does at the program's own address what its owner does on a
 * real network after the deployment: the program registers its ring, the
 * ring waits, and nothing moves in it; whoever governs the pool activates
 * it -- on this ledger a test wallet -- and then something does.
 */
import { appendFileSync, readFileSync } from 'node:fs';
import { type Address, type Instruction, type KeyPairSigner, address, createKeyPairSignerFromPrivateKeyBytes, getAddressDecoder, isAddress } from '@solana/kit';
import { ShieldedKeypair, SigningKey, initializePoseidon } from '@heliuslabs/spr/keypair';
import { beforeAll, describe, expect, it } from 'vitest';
import { NO_AUTHORITY } from '../shared/src/custom-rings.js';
import { drawBlinding, drawNonce, drawSalt, drawViewTag } from '../shared/src/ghost-engine/draw.js';
import { type EngineLedger, type EngineWallet, FlowError, land } from '../shared/src/ghost-engine/flows.js';
import { COMPUTE_UNITS, publicOrderInstruction } from '../shared/src/ghost-engine/instructions.js';
import { POOL, poolConfigAddress } from '../shared/src/ghost-engine/mint.js';
import { marketAddress } from '../shared/src/ghost-engine/order.js';
import {
  NEWEST_KIND, NEWEST_KIND_ONLY, REGISTRATION_BYTES, isTheFile, programKind, programOnLedger, readSwitch, registerRing, ringOnLedger, ringsActivateThemselves,
} from '../shared/src/ghost-engine/ring.js';
import { addSignature } from '../shared/src/signing.js';
import { TEST_PROGRAM, ledgerProgram, ringSteps } from './ghost-engine-ring.js';
import { RUN, markets, serviceSeed, walletSeeds } from './ghost-engine-run.js';
import { ledgerAt } from './ghost-engine-stand.js';

const LEDGER: string | undefined = process.env['GHOST_ENGINE_DEPLOY_LEDGER'] || undefined;
const DEPLOYED_AT: string | undefined = process.env['GHOST_ENGINE_DEPLOYED_AT'] || undefined;
const DEPLOYED_BY: string | undefined = process.env['GHOST_ENGINE_DEPLOYED_BY'] || undefined;
const FILE: string | undefined = process.env['GHOST_ENGINE_PROGRAM_FILE'] || undefined;
const RECORD: string | undefined = process.env['GHOST_ENGINE_DEPLOY_RECORD'] || undefined;
const REFUSED: string | undefined = process.env['GHOST_ENGINE_DEPLOY_REFUSED'] || undefined;
const ALL = Boolean(RUN && LEDGER && DEPLOYED_AT && DEPLOYED_BY && FILE && process.env['GHOST_ENGINE_PROGRAM']);
const NOT_ALL = 'the run, a validator that holds a GHOST program at an address of its own, the address the loader deployed the same file at, the wallet that deployed it, and the file are not all named';

/** The program's error for an instruction that reaches it under another address than its own. */
const NOT_THIS_PROGRAM = 7400;
/** The pool's error for anything asked of a ring that is not activated. */
const RING_WAITS = 7059;
const keypair = (seed: Uint8Array): ShieldedKeypair => ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(seed as never));
const asTheNodeWritesIt = (code: number): string => `custom program error: 0x${code.toString(16)}`;

describe.skipIf(!ALL)('the deployment of a GHOST program, rehearsed on a ledger', () => {
  const ledger: EngineLedger = ledgerAt(LEDGER ?? 'http://127.0.0.1:1');
  const signers = new Map<string, KeyPairSigner>();
  let program: Address;
  let elsewhere: Address;
  let file = new Uint8Array(0);
  let reached = 0;
  const cameAfter = (step: number): void => expect(reached, 'an earlier step of this file did not get through').toBe(step);
  const sent: string[] = [];
  const seen = (name: string, landed: { readonly signature: string; readonly slot: bigint }): void => {
    sent.push(name);
    if (RECORD) appendFileSync(RECORD, `${name}\t${landed.signature}\t${landed.slot}\n`);
  };
  const refused = (name: string, code: string, said: string): void => {
    if (REFUSED) appendFileSync(REFUSED, `${name}\t${code}\t${said.replace(/[\t\n]/g, ' ')}\n`);
  };
  /** A test wallet of the run, as the engine's flows take a wallet that sends and reads nothing. */
  const walletOf = (who: string): EngineWallet => {
    const signer = signers.get(who);
    const seed = walletSeeds()[who];
    if (!signer || !seed) throw new Error(`the run has no test wallet ${who}`);
    return {
      address: signer.address,
      shielded: keypair(seed).shieldedAddress(),
      sign: (transaction) => addSignature(signer, transaction),
      depositKeys: async () => {
        throw new Error('this file derives no key of a deposit');
      },
    };
  };
  /** A deposit into the program's ring: an order of one of the run's wallets, to a market that does not have to be there for the pool to take the note. */
  let deposit: Instruction | undefined;
  const depositOf = async (who: string): Promise<Instruction> => {
    const seed = walletSeeds()[who] ?? new Uint8Array(32);
    const maker = keypair(seed);
    const mint = getAddressDecoder().decode(Object.values(markets())[0]?.mint ?? new Uint8Array(32));
    const market = await marketAddress(program, mint, keypair(serviceSeed()).viewingPublicKey().toBytes());
    const built = await publicOrderInstruction(program, walletOf(who).address, maker, {
      market,
      terms: { side: 'buy', limit: 1n, lastSlot: (await ledger.slot()) + 5_000n, nonce: drawNonce(), pay: maker.shieldedAddress() },
      lamports: 1_000_000_000n,
      blinding: drawBlinding(),
      salt: drawSalt(),
      viewTag: drawViewTag(),
    });
    return built.instruction;
  };

  beforeAll(async () => {
    await initializePoseidon();
    for (const [who, seed] of Object.entries(walletSeeds())) signers.set(who, await createKeyPairSignerFromPrivateKeyBytes(seed));
    program = ledgerProgram();
    if (!DEPLOYED_AT || !isAddress(DEPLOYED_AT)) throw new Error('GHOST_ENGINE_DEPLOYED_AT is not an address');
    elsewhere = address(DEPLOYED_AT);
    file = new Uint8Array(readFileSync(FILE ?? ''));
  });

  it('reads what the loader left: the program is the file, byte for byte, of the newest kind, and the wallet that deployed it may replace it', async () => {
    cameAfter(0);
    expect([program === TEST_PROGRAM, elsewhere === program]).toEqual([false, false]);
    expect(programKind(file)).toBe(NEWEST_KIND);
    const deployed = await programOnLedger(ledger, elsewhere);
    expect(deployed, 'the loader left no program at the address it was told to deploy at').not.toBeNull();
    if (!deployed) return;
    expect(isTheFile(deployed, file)).toBe(true);
    expect(deployed.file.length).toBe(file.length);
    expect(deployed.authority).toBe(DEPLOYED_BY);
    expect(programKind(deployed.file)).toBe(NEWEST_KIND);
    // The same file stands at the address it was built for, where this ledger was started with it: nobody may
    // replace that one. (A validator that starts with a program names the address nobody holds a key of.)
    const own = await programOnLedger(ledger, program);
    expect(own === null ? null : [isTheFile(own, file), own.authority]).toEqual([true, NO_AUTHORITY]);
    // This ledger has thrown the switch: its loader takes the newest kind only. The file was taken.
    expect(readSwitch(await ledger.account(NEWEST_KIND_ONLY))?.state).toBe('on');
    reached = 1;
  }, 60_000);

  it('at an address it was not built for, the program refuses to register a ring: its error for another address than its own, and nothing is sent', async () => {
    cameAfter(1);
    let why: FlowError | undefined;
    await registerRing(walletOf('bob'), ledger, elsewhere).catch((error: unknown) => {
      if (!(error instanceof FlowError)) throw error;
      why = error;
    });
    expect(why, 'the registration of a ring by the program at another address than its own must not get through').toBeDefined();
    if (!why) return;
    expect([why.code, why.step]).toEqual(['NOT_SENT', 'registration']);
    expect(why.said).toContain(`Program ${elsewhere} failed: ${asTheNodeWritesIt(NOT_THIS_PROGRAM)}`);
    refused('registration_elsewhere', String(NOT_THIS_PROGRAM), why.said);
    expect((await ringOnLedger(ledger, elsewhere)).state).toBe('absent');
    reached = 2;
  }, 60_000);

  it('at its own address the program registers its ring, once, whoever sends it: the ring waits, and nobody can pause it or hand it over', async () => {
    cameAfter(2);
    expect((await ringOnLedger(ledger, program)).state).toBe('absent');
    // Anybody may send it: here a wallet that has nothing to do with the program.
    const stranger = walletOf('stranger');
    const before = await ledger.balance(stranger.address);
    const done = await registerRing(stranger, ledger, program);
    expect(done.already).toBe(false);
    if (done.already) return;
    seen('registration', done);
    const ring = await ringOnLedger(ledger, program);
    expect(ring.state).toBe('waiting');
    expect(ring.registration).toEqual({ program, config: ring.config, authority: '', activated: false, paused: false, authorityRail: false });
    // What it cost whoever sent it: what the account of the registration must hold, and the fee.
    const rent = await ledger.rent(REGISTRATION_BYTES);
    const fee = before - (await ledger.balance(stranger.address)) - rent;
    expect(fee > 0n && fee < 100_000n, `the registration cost ${before - (await ledger.balance(stranger.address))} lamports, ${rent} of them for its account`).toBe(true);
    // A second registration sends nothing; and the pool would refuse one.
    expect(await registerRing(walletOf('bob'), ledger, program)).toEqual({ already: true });
    reached = 3;
  }, 120_000);

  it('nothing moves in a ring that waits: a deposit into it is refused by the pool, and nothing is sent', async () => {
    cameAfter(3);
    const config = await ledger.account(await poolConfigAddress());
    expect(config !== null && ringsActivateThemselves(config), 'on this ledger a ring waits for whoever governs the pool').toBe(false);
    deposit = await depositOf('bob');
    let why: FlowError | undefined;
    await land(walletOf('bob'), ledger, 'deposit', [deposit], COMPUTE_UNITS.deposit).catch((error: unknown) => {
      if (!(error instanceof FlowError)) throw error;
      why = error;
    });
    expect(why, 'a deposit into a ring that is not activated must not get through').toBeDefined();
    if (!why) return;
    expect([why.code, why.step]).toEqual(['NOT_SENT', 'deposit']);
    // The pool's own program failed it, called by the ring's program; the ring's program failed with the pool's error.
    expect(why.said).toContain(`Program ${POOL} failed: ${asTheNodeWritesIt(RING_WAITS)}`);
    expect(why.said).toContain(`Program ${program} failed: ${asTheNodeWritesIt(RING_WAITS)}`);
    refused('deposit_into_a_ring_that_waits', String(RING_WAITS), why.said);
    reached = 4;
  }, 60_000);

  it('whoever governs the pool activates the ring, and the deposit that was refused goes through as it was', async () => {
    cameAfter(4);
    const activation = (await ringSteps(program)).find((step) => step.name === 'activation');
    expect(activation && deposit).toBeDefined();
    if (!activation || !deposit) return;
    const governor = [...signers.entries()].find(([, signer]) => signer.address === activation.payer)?.[0];
    expect(governor, 'the wallet that governs the pool of the run is one of its test wallets').toBeDefined();
    seen('activation', await land(walletOf(governor ?? ''), ledger, 'activation', [activation.instruction], activation.computeUnits));
    expect((await ringOnLedger(ledger, program)).state).toBe('active');
    seen('deposit', await land(walletOf('bob'), ledger, 'deposit', [deposit], COMPUTE_UNITS.deposit));
    console.log(
      `deploy: the loader of this ledger, which takes the newest kind of program only, was given the file of ${file.length} bytes and left it, byte for byte, at an address the program was not built for; there the program refused to register a ring (${asTheNodeWritesIt(NOT_THIS_PROGRAM)}). ` +
        `At its own address it registered its ring, sent by a wallet that has nothing to do with it; the ring waited, with nobody able to pause it or hand it over, and the pool refused a deposit into it (${asTheNodeWritesIt(RING_WAITS)}); whoever governs the pool of this ledger, a test wallet, activated it, and the same deposit went through. ${sent.length} transactions confirmed, none failed: ${sent.join(', ')}`,
    );
    reached = 5;
  }, 120_000);
});

if (!ALL) describe('the deployment of a GHOST program, rehearsed on a ledger', () => {
  it.skip(NOT_ALL, () => {});
});
