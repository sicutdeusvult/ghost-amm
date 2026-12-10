/**
 * The ring of a GHOST program, held against a run of the engine: the two
 * instructions that bring a ring up, the three constants a program is built
 * with, and what a ledger keeps of a deployed program.
 *
 * The run's program stands at a test address, and its ring was brought up
 * on the run's ledger by two transactions the run kept. What this
 * repository builds for that program has to be those two instructions, and
 * the constants it computes for it have to be the ones in the source the
 * run's program was built from. For a program of another address the same
 * code is asked, and what may differ is named.
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { AccountRole, type Address, type Blockhash, type Instruction, type Transaction, createKeyPairSignerFromPrivateKeyBytes, getAddressDecoder, getAddressEncoder, getSignatureFromTransaction, mergeRoles } from '@solana/kit';
import { ringAuthAddress } from '@heliuslabs/spr/internal';
import { ShieldedKeypair, SigningKey, initializePoseidon } from '@heliuslabs/spr/keypair';
import { beforeAll, describe, expect, it } from 'vitest';
import { ringConfigAddress } from '../shared/src/custom-rings.js';
import type { EngineLedger, EngineWallet } from '../shared/src/ghost-engine/flows.js';
import { poolConfigAddress } from '../shared/src/ghost-engine/mint.js';
import {
  REGISTRATION_BYTES, REGISTRATION_UNITS, isTheFile, programConstants, programOnLedger, readProgramAccount, readProgramData, registerRing, ringOnLedger, ringRegistration,
} from '../shared/src/ghost-engine/ring.js';
import { addSignature } from '../shared/src/signing.js';
import { decompileMessage, messageBytesOf } from '../shared/src/tx.js';
import { TEST_PROGRAM, ledgerPlatform, ledgerProgram, ringActivation, ringSteps } from './ghost-engine-ring.js';
import { NO_RUN, RUN, hex, ringAsRegistered, roles, transaction, walletSeeds } from './ghost-engine-run.js';

const decode = getAddressDecoder();
const encode = getAddressEncoder();
const bytesOf = (address: Address): Uint8Array => new Uint8Array(encode.encode(address));
const keypair = (seed: Uint8Array): ShieldedKeypair => ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(seed as never));
const line = (i: Instruction | undefined): string =>
  i === undefined ? 'no instruction' : `${i.programAddress} ${(i.accounts ?? []).map((a) => `${a.address}:${a.role}`).join(',')} ${hex(new Uint8Array(i.data ?? []))}`;
/**
 * An instruction as it stands in a transaction this wallet pays for: whoever pays signs and is written to, so a
 * wallet the instruction only asks to sign stands in the transaction as one that is written to as well.
 */
const paidBy = (i: Instruction, payer: Address): Instruction => ({ ...i, accounts: (i.accounts ?? []).map((a) => (a.address === payer ? { address: a.address, role: mergeRoles(a.role, AccountRole.WRITABLE_SIGNER) } : a)) });
/** A program of another address: one a key could have, which the run knows nothing of. */
const seedOfAnother = new Uint8Array(32).fill(201);
let ANOTHER: Address;

beforeAll(async () => {
  await initializePoseidon();
  ANOTHER = (await createKeyPairSignerFromPrivateKeyBytes(seedOfAnother)).address;
});

describe.skipIf(!RUN)('the ring of a GHOST program, against a run of the engine', () => {
  it('builds the registration of the run\'s test program, and it is the instruction the run sent', async () => {
    const sent = decompileMessage(transaction('registration').message);
    const built = await ringRegistration(TEST_PROGRAM, sent.feePayer);
    expect(line(built)).toBe(line(sent.instructions[0]));
    expect(sent.instructions.length).toBe(1);
    expect(sent.computeUnitLimit).toBe(REGISTRATION_UNITS);
    // Five accounts, the wallet that pays the only one that signs; the pool's configuration is read, not written.
    expect((built.accounts ?? []).map((a) => a.role)).toEqual([3, 0, 1, 0, 0]);
    expect(built.accounts?.[1]?.address).toBe(await poolConfigAddress());
  });

  it('has the pool\'s SDK build the activation of the run\'s ring, and it is the instruction the run sent', async () => {
    const sent = decompileMessage(transaction('activation').message);
    const built = await ringActivation(TEST_PROGRAM, sent.feePayer);
    // The pool asks its governor to sign, and writes nothing to that wallet; in the run it paid for the transaction too.
    expect((built.accounts ?? []).map((a) => a.role)).toEqual([2, 0, 1]);
    expect(line(paidBy(built, sent.feePayer))).toBe(line(sent.instructions[0]));
    expect(sent.instructions.length).toBe(1);
    // It is the pool's instruction, signed by whoever governs the pool: on the run's ledger a test wallet. The
    // ring's own program is not called, and the wallet that registered the ring is not asked.
    expect(built.programAddress).toBe('ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW');
    expect(sent.feePayer).not.toBe(decompileMessage(transaction('registration').message).feePayer);
  });

  it('hands out the run\'s own two instructions for the run\'s program, and the same two for a program of another address: only the program and the address of its ring are other', async () => {
    const run = await ringSteps(TEST_PROGRAM);
    const other = await ringSteps(ANOTHER);
    expect(run.map((s) => s.name)).toEqual(['registration', 'activation']);
    expect(other.map((s) => [s.name, s.payer, s.computeUnits])).toEqual(run.map((s) => [s.name, s.payer, s.computeUnits]));
    for (const step of run) expect(line(step.instruction)).toBe(line(decompileMessage(transaction(step.name).message).instructions[0]));
    const [ringOfTheRun, ringOfTheOther] = [await ringAuthAddress(TEST_PROGRAM), await ringAuthAddress(ANOTHER)];
    expect(ringOfTheOther).not.toBe(ringOfTheRun);
    // Put the run's program and its ring where the other program and its ring stand, and the lines are the run's.
    const asTheRuns = (text: string): string => text.split(ANOTHER).join(TEST_PROGRAM).split(ringOfTheOther).join(ringOfTheRun);
    for (const [i, step] of other.entries()) {
      expect(line(step.instruction)).not.toBe(line(run[i]?.instruction));
      expect(asTheRuns(line(paidBy(step.instruction, step.payer)))).toBe(line(run[i]?.instruction));
    }
    expect(other[0]?.instruction.programAddress).toBe(ANOTHER);
    expect(other[1]?.instruction.programAddress).toBe(run[1]?.instruction.programAddress);
  });

  it('derives the address of a ring as the pool\'s SDK does, for the run\'s program and for another', async () => {
    for (const program of [TEST_PROGRAM, ANOTHER]) {
      const own = await ringConfigAddress(program);
      expect(own.address).toBe(await ringAuthAddress(program));
      expect((await ringRegistration(program, ANOTHER)).accounts?.[2]?.address).toBe(own.address);
    }
  });

  it('reads the account the run\'s registration left: a ring that waits, which nobody can pause or hand over', async () => {
    const left = ringAsRegistered();
    expect(left.length).toBe(REGISTRATION_BYTES);
    const ring = await ringAuthAddress(TEST_PROGRAM);
    const ledger = { account: async (address: Address) => (address === ring ? left : null) };
    const read = await ringOnLedger(ledger, TEST_PROGRAM);
    expect([read.config, read.state]).toEqual([ring, 'waiting']);
    expect(read.registration).toEqual({ program: TEST_PROGRAM, config: ring, authority: '', activated: false, paused: false, authorityRail: false });
    // A program that has not registered: there is no account at its ring's address.
    expect(await ringOnLedger(ledger, ANOTHER)).toEqual({ config: await ringAuthAddress(ANOTHER), state: 'absent' });
    // An account at a ring's address that is not that ring's registration is an error, not a state.
    const wrong = { account: async () => left };
    await expect(ringOnLedger(wrong, ANOTHER)).rejects.toThrow('does not read as the ring of');
  });

  it('computes the three constants the run\'s program was built with, from its address and its platform', () => {
    const source = readFileSync(join(RUN ?? '', 'program', 'src', 'lib.rs'), 'utf8');
    const written = (name: string): string => hex(Uint8Array.from((new RegExp(`\\nconst ${name}:\\[u8;32\\]=\\[([0-9,]+)\\];\\n`).exec(source)?.[1] ?? '').split(',').map(Number)));
    expect(source.split('\nconst ID:Pubkey=Pubkey::new_from_array([84;32]);\n').length).toBe(2);
    const platform = keypair(walletSeeds()['platform'] ?? new Uint8Array(32)).shieldedAddress();
    const constants = programConstants(TEST_PROGRAM, platform);
    expect(hex(constants.id)).toBe('54'.repeat(32));
    expect([written('RING_FIELD').length, written('PLATFORM').length]).toEqual([64, 64]);
    expect(hex(constants.ringField)).toBe(written('RING_FIELD'));
    expect(hex(constants.platform)).toBe(written('PLATFORM'));
    // The platform's constant is its owner hash as the run wrote it down, read from the other end.
    expect(hex(Uint8Array.from(constants.platform).reverse())).toBe(roles()['platform']?.ownerHash);
    // Another address, another ring; another platform, another owner hash. The address itself is taken as it is.
    const other = programConstants(ANOTHER, keypair(seedOfAnother).shieldedAddress());
    expect(hex(other.id)).toBe(hex(bytesOf(ANOTHER)));
    expect([hex(other.ringField) === hex(constants.ringField), hex(other.platform) === hex(constants.platform)]).toEqual([false, false]);
    expect([other.ringField.length, other.platform.length]).toEqual([32, 32]);
  });

  it('takes the program and the platform of a ledger from two settings that are named together', () => {
    const [was, wasPlatform] = [process.env['GHOST_ENGINE_PROGRAM'], process.env['GHOST_ENGINE_PLATFORM']];
    const set = (program: string | undefined, platform: string | undefined): void => {
      for (const [name, value] of [['GHOST_ENGINE_PROGRAM', program], ['GHOST_ENGINE_PLATFORM', platform]] as const) {
        if (value === undefined) delete process.env[name];
        else process.env[name] = value;
      }
    };
    try {
      set(undefined, undefined);
      expect(ledgerProgram()).toBe(TEST_PROGRAM);
      expect(hex(ledgerPlatform().ownerHash())).toBe(roles()['platform']?.ownerHash);
      const platform = hex(keypair(seedOfAnother).shieldedAddress().toBytes());
      expect(platform.length).toBe(198);
      set(ANOTHER, platform);
      expect(ledgerProgram()).toBe(ANOTHER);
      expect(hex(ledgerPlatform().toBytes())).toBe(platform);
      for (const [program, address, why] of [
        [ANOTHER, undefined, 'named together'],
        [undefined, platform, 'named together'],
        ['not an address', platform, 'is not an address'],
        [TEST_PROGRAM, platform, 'the test program of the run'],
        [ANOTHER, platform.slice(2), '198 hex digits'],
        [ANOTHER, platform.toUpperCase(), '198 hex digits'],
      ] as const) {
        set(program, address);
        expect(() => ledgerProgram(), why).toThrow(why);
        expect(() => ledgerPlatform(), why).toThrow(why);
      }
    } finally {
      set(was, wasPlatform);
    }
  });
});

describe('what a ledger keeps of a deployed program', () => {
  const file = Uint8Array.from({ length: 300 }, (_, i) => (i * 7 + 1) % 251);
  const kept = decode.decode(new Uint8Array(32).fill(8));
  const holder = decode.decode(new Uint8Array(32).fill(9));
  const at = decode.decode(new Uint8Array(32).fill(7));
  const slot = Uint8Array.of(210, 4, 0, 0, 0, 0, 0, 0);
  const programAccount = Uint8Array.of(2, 0, 0, 0, ...bytesOf(kept));
  /** The account that keeps a program's file: with somebody who may replace it or with nobody, and with room after the file. */
  const keeps = (authority: Address | null, room: number, of: Uint8Array = file): Uint8Array =>
    Uint8Array.of(3, 0, 0, 0, ...slot, authority === null ? 0 : 1, ...(authority === null ? new Uint8Array(32) : bytesOf(authority)), ...of, ...new Uint8Array(room));

  it('reads the account at a program\'s address and the account its file is kept in: who may replace the program, or that nobody may', () => {
    expect(readProgramAccount(programAccount)).toBe(kept);
    for (const not of [new Uint8Array(0), programAccount.subarray(0, 35), Uint8Array.of(...programAccount, 0), Uint8Array.of(3, ...programAccount.subarray(1)), keeps(holder, 0)]) expect(readProgramAccount(not)).toBeNull();
    const held = readProgramData(keeps(holder, 0));
    expect([held?.slot, held?.authority, hex(held?.file ?? new Uint8Array(0))]).toEqual([1234n, holder, hex(file)]);
    const final = readProgramData(keeps(null, 5));
    expect([final?.slot, final?.authority, final?.file.length]).toEqual([1234n, null, file.length + 5]);
    for (const not of [new Uint8Array(0), keeps(holder, 0).subarray(0, 44), programAccount, Uint8Array.of(2, ...keeps(holder, 0).subarray(1)), Uint8Array.of(...keeps(holder, 0).subarray(0, 12), 2, ...keeps(holder, 0).subarray(13))]) {
      expect(readProgramData(not)).toBeNull();
    }
  });

  it('says whether a deployed program is a given file: its bytes, and nothing but zeros in the room after them', () => {
    const read = (data: Uint8Array) => readProgramData(data) ?? { slot: 0n, authority: null, file: new Uint8Array(0) };
    expect(isTheFile(read(keeps(holder, 0)), file)).toBe(true);
    expect(isTheFile(read(keeps(null, 64)), file)).toBe(true);
    // One byte of the file is another; the file is longer than what is kept; something stands in the room after it.
    const changed = Uint8Array.from(file);
    changed[150] = (changed[150] ?? 0) ^ 1;
    expect(isTheFile(read(keeps(holder, 0, changed)), file)).toBe(false);
    expect(isTheFile(read(keeps(holder, 0, file.subarray(0, 299))), file)).toBe(false);
    expect(isTheFile(read(keeps(holder, 0, Uint8Array.of(...file, 0, 0, 1))), file)).toBe(false);
    expect(isTheFile(read(keeps(holder, 0)), new Uint8Array(0))).toBe(false);
  });

  it('reads a deployed program off a ledger, and finds none where an account is missing or is something else', async () => {
    const ledgerOf = (accounts: ReadonlyMap<string, Uint8Array>) => ({ account: async (address: Address) => accounts.get(address) ?? null });
    const there = await programOnLedger(ledgerOf(new Map([[at, programAccount], [kept, keeps(holder, 0)]])), at);
    expect([there?.authority, there === null ? false : isTheFile(there, file)]).toEqual([holder, true]);
    expect(await programOnLedger(ledgerOf(new Map()), at)).toBeNull();
    expect(await programOnLedger(ledgerOf(new Map([[at, programAccount]])), at)).toBeNull();
    expect(await programOnLedger(ledgerOf(new Map([[at, keeps(holder, 0)], [kept, keeps(holder, 0)]])), at)).toBeNull();
    expect(await programOnLedger(ledgerOf(new Map([[at, programAccount], [kept, programAccount]])), at)).toBeNull();
  });
});

describe.skipIf(!RUN)('a wallet that registers a ring', () => {
  const quick = { sleep: async () => undefined, pollMs: 400 };
  /** A ledger that confirms what it is sent, and holds the accounts it is told to. */
  function ledgerWith(accounts: ReadonlyMap<string, Uint8Array>, ends: string | null = null) {
    const sent: Transaction[] = [];
    const never = async (): Promise<never> => {
      throw new Error('a registration does not ask this of a ledger');
    };
    const ledger: EngineLedger = {
      lifetime: async () => ({ blockhash: decode.decode(new Uint8Array(32).fill(1)) as string as Blockhash, lastValidBlockHeight: 150n }),
      async send(transaction) {
        sent.push(transaction);
        return getSignatureFromTransaction(transaction);
      },
      outcome: async () => ({ slot: 700n, error: ends }),
      blockHeight: async () => 100n,
      slot: async () => 5_000n,
      account: async (address) => accounts.get(address) ?? null,
      balance: never,
      rent: never,
      history: never,
      transaction: never,
    };
    return { ledger, sent };
  }
  async function walletOf(n: number): Promise<EngineWallet> {
    const signer = await createKeyPairSignerFromPrivateKeyBytes(new Uint8Array(32).fill(n));
    return {
      address: signer.address,
      shielded: keypair(new Uint8Array(32).fill(n)).shieldedAddress(),
      sign: (transaction) => addSignature(signer, transaction),
      depositKeys: async () => {
        throw new Error('a registration makes no deposit');
      },
    };
  }

  it('sends the registration of a ring that is not there, one instruction paid for by the wallet, and nothing for a ring that is', async () => {
    const wallet = await walletOf(31);
    const absent = ledgerWith(new Map());
    const done = await registerRing(wallet, absent.ledger, ANOTHER, quick);
    expect(done.already).toBe(false);
    expect(absent.sent.length).toBe(1);
    const read = decompileMessage(messageBytesOf(absent.sent[0] as Transaction));
    expect([read.feePayer, read.computeUnitLimit, read.instructions.length]).toEqual([wallet.address, REGISTRATION_UNITS, 1]);
    expect(line(read.instructions[0])).toBe(line(await ringRegistration(ANOTHER, wallet.address)));
    if (!done.already) expect([done.signature, done.slot]).toEqual([getSignatureFromTransaction(absent.sent[0] as Transaction), 700n]);
    // The run's ring, as its registration left it: there already, whether or not it is active.
    const there = ledgerWith(new Map([[await ringAuthAddress(TEST_PROGRAM), ringAsRegistered()]]));
    expect(await registerRing(wallet, there.ledger, TEST_PROGRAM, quick)).toEqual({ already: true });
    expect(there.sent.length).toBe(0);
  });

  it('says so when the registration fails on the ledger, and when something else stands at the ring\'s address', async () => {
    const wallet = await walletOf(31);
    const failing = ledgerWith(new Map(), '{"InstructionError":[2,{"Custom":7400}]}');
    await expect(registerRing(wallet, failing.ledger, ANOTHER, quick)).rejects.toMatchObject({ code: 'FAILED', step: 'registration', said: '{"InstructionError":[2,{"Custom":7400}]}' });
    const wrong = ledgerWith(new Map([[await ringAuthAddress(ANOTHER), ringAsRegistered()]]));
    await expect(registerRing(wallet, wrong.ledger, ANOTHER, quick)).rejects.toThrow('does not read as the ring of');
    expect(wrong.sent.length).toBe(0);
  });
});

if (!RUN) describe('the ring of a GHOST program, against a run of the engine', () => {
  it.skip(NO_RUN, () => {});
});
