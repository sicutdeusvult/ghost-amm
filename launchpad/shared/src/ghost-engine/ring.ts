/**
 * The ring of a GHOST program: the one account the program registers with
 * the pool, the instruction that has it register, and how the account reads.
 *
 * A GHOST program is deployed at an address, and that address is its ring:
 * every note of its markets names it. Before anything can move in the ring,
 * two things have to happen on the ledger the program was deployed on.
 *
 *   1. The program registers itself. Anyone may send the instruction and
 *      pay for it: the program signs for its own ring address, and gives the
 *      pool an authority of zero, so that no key can pause the ring or
 *      change its entry. Whoever sends it gains nothing by it.
 *   2. Rings governance activates the ring. Nothing here can do that: it is
 *      an instruction of the pool that only the governance key can sign.
 *
 * Between the two the ring is registered and not activated, and the pool
 * refuses everything in it.
 *
 * A GHOST program is built for one address and one platform. Three things
 * stand in it as constants: its own address, the ring as every note of it
 * carries it, and the platform's owner hash. `programConstants` computes
 * them as the program's source writes them. And what a ledger keeps of a
 * deployed program is read here too: who may still replace it, and whether
 * the file it runs is a given file.
 *
 * A program file is of a kind: the version of the instruction set it was
 * built for, 0 to 3. A network runs every kind that was ever deployed on
 * it. But a network that has thrown a certain switch lets only the newest
 * kind be deployed, replaced, or made final. `programKind` reads the kind
 * of a file, and `readSwitch` how that switch stands on a ledger.
 */
import { AccountRole, type Address, type Instruction, getAddressDecoder, getAddressEncoder } from '@solana/kit';
import { getProtocolConfigAddress } from '@heliuslabs/spr/addresses';
import { decodeProtocolConfig } from '@heliuslabs/spr/interface';
import type { ShieldedAddress } from '@heliuslabs/spr/keypair';
import { type RingRegistration, type RingState, readRingRegistration, ringConfigAddress, ringStateOf } from '../custom-rings.js';
import { type EngineLedger, type EngineWallet, type FlowClock, type Landed, land } from './flows.js';
import { SYSTEM_PROGRAM } from './instructions.js';
import { POOL } from './mint.js';
import { ringElement } from './order.js';

/** The compute units the registration asks for: what the engine's runs ask for. Measured: about 16,000. */
export const REGISTRATION_UNITS = 60_000;

/** The first byte of the program's instruction that registers its ring. It has no other data. */
const REGISTER = 1;

/** The bytes of the account a registration leaves. Whoever pays for the registration pays what such an account must hold. */
export const REGISTRATION_BYTES = 69;

/** The three constants a GHOST program is built with, each as the program's source writes it: 32 bytes. */
export interface ProgramConstants {
  /** The program's own address. An instruction that reaches the program under another address is refused. */
  readonly id: Uint8Array;
  /** The ring as every note of it carries it: the hash of the program's address, a field element, little-endian. */
  readonly ringField: Uint8Array;
  /** The platform as a note names its owner: the owner hash of its shielded address, little-endian. */
  readonly platform: Uint8Array;
}

const reversed = (bytes: Uint8Array): Uint8Array => Uint8Array.from(bytes).reverse();

/** What a GHOST program at `program`, with `platform` as its platform, holds as constants. */
export function programConstants(program: Address, platform: ShieldedAddress): ProgramConstants {
  return {
    id: new Uint8Array(getAddressEncoder().encode(program)),
    ringField: reversed(ringElement(program)),
    platform: reversed(platform.ownerHash()),
  };
}

/**
 * The instruction that has a GHOST program register its ring: the wallet
 * that pays, the pool's configuration, the ring's address, the system
 * program and the pool's program, in the order the program reads them.
 */
export async function ringRegistration(program: Address, payer: Address): Promise<Instruction> {
  const ring = (await ringConfigAddress(program)).address as Address;
  return {
    programAddress: program,
    accounts: [
      { address: payer, role: AccountRole.WRITABLE_SIGNER },
      { address: await getProtocolConfigAddress(), role: AccountRole.READONLY },
      { address: ring, role: AccountRole.WRITABLE },
      { address: SYSTEM_PROGRAM, role: AccountRole.READONLY },
      { address: POOL, role: AccountRole.READONLY },
    ],
    data: Uint8Array.of(REGISTER),
  };
}

/** A program's ring as the ledger has it: not registered, or registered with its three switches. */
export interface RingOnLedger {
  /** The address the ring's registration sits at, whether it is there or not. */
  readonly config: Address;
  /** `absent`: the program has not registered. Otherwise whether anything can move, and if not, whose switch stops it. */
  readonly state: 'absent' | RingState;
  /** The registration as its account reads. Absent where the ring is. */
  readonly registration?: RingRegistration;
}

/**
 * Reads a program's ring off a ledger. An account at the ring's address
 * that does not read as that program's registration is an error and not a
 * state: nothing but the program can put an account there.
 */
export async function ringOnLedger(ledger: Pick<EngineLedger, 'account'>, program: Address): Promise<RingOnLedger> {
  const config = (await ringConfigAddress(program)).address as Address;
  const data = await ledger.account(config);
  if (data === null) return { config, state: 'absent' };
  const registration = await readRingRegistration(config, data);
  if (!registration || registration.program !== program) throw new Error(`The account at ${config} does not read as the ring of ${program}.`);
  return { config, state: ringStateOf(registration), registration };
}

/** What a registration came to: the transaction that made it, or that the ring was there already. */
export type Registered = ({ readonly already: false } & Landed) | { readonly already: true };

/**
 * Has a GHOST program register its ring, paid for by this wallet, unless
 * the ledger has the ring already. It does not activate it.
 */
export async function registerRing(wallet: EngineWallet, ledger: EngineLedger, program: Address, clock: FlowClock = {}): Promise<Registered> {
  if ((await ringOnLedger(ledger, program)).state !== 'absent') return { already: true };
  const landed = await land(wallet, ledger, 'registration', [await ringRegistration(program, wallet.address)], REGISTRATION_UNITS, clock);
  return { already: false, ...landed };
}

/** The loader the programs of today are deployed with: one that lets a program be replaced, by whoever holds that right. */
export const UPGRADEABLE_LOADER = 'BPFLoaderUpgradeab1e11111111111111111111111' as Address;

/** The account at a deployed program's address, as its loader writes it: it names the account the program's file is kept in. `null` for anything else. */
export function readProgramAccount(data: Uint8Array): Address | null {
  if (data.length !== 36 || data[0] !== 2 || data[1] !== 0 || data[2] !== 0 || data[3] !== 0) return null;
  return getAddressDecoder().decode(data.subarray(4, 36));
}

/** What the account that keeps a program's file says. */
export interface DeployedProgram {
  /** The slot the program was deployed in, or last replaced. */
  readonly slot: bigint;
  /** Who may replace the program. `null`: that right was given up, and the program stays as it is. */
  readonly authority: Address | null;
  /** The program's file, with whatever room the account has beyond it. */
  readonly file: Uint8Array;
}

/** The account that keeps a program's file, as its loader writes it. `null` for anything else. */
export function readProgramData(data: Uint8Array): DeployedProgram | null {
  if (data.length < 45 || data[0] !== 3 || data[1] !== 0 || data[2] !== 0 || data[3] !== 0 || (data[12] !== 0 && data[12] !== 1)) return null;
  const slot = new DataView(data.buffer, data.byteOffset + 4, 8).getBigUint64(0, true);
  // The account always has room for the name of whoever may replace the program, whether or not anybody may.
  return { slot, authority: data[12] === 1 ? getAddressDecoder().decode(data.subarray(13, 45)) : null, file: data.subarray(45) };
}

/** Whether a deployed program is this file: its bytes, and nothing but zeros in the room after them. */
export function isTheFile(deployed: DeployedProgram, file: Uint8Array): boolean {
  if (file.length === 0 || deployed.file.length < file.length) return false;
  return file.every((byte, i) => deployed.file[i] === byte) && deployed.file.subarray(file.length).every((byte) => byte === 0);
}

/**
 * Reads a deployed program off a ledger: the account at its address, and
 * the account that one names. `null` where there is no program. Whether the
 * account at the address belongs to the loader is not read here: what it
 * holds is, and the account it names.
 */
export async function programOnLedger(ledger: Pick<EngineLedger, 'account'>, program: Address): Promise<DeployedProgram | null> {
  const at = await ledger.account(program);
  const kept = at === null ? null : readProgramAccount(at);
  const file = kept === null ? null : await ledger.account(kept);
  return file === null ? null : readProgramData(file);
}

/**
 * Whether a ring is active from the moment it registers, read from the
 * account of the pool's configuration. Where it is not, a registered ring
 * waits for whoever governs the pool, and nothing moves in it until then.
 */
export function ringsActivateThemselves(poolConfig: Uint8Array): boolean {
  return decodeProtocolConfig(poolConfig).ringActivationIsPermissionless === true;
}

/** The newest kind of program file: the only one a network takes, once it has thrown the switch below. */
export const NEWEST_KIND = 3;

/**
 * The switch of a network after which its loader lets only programs of the
 * newest kind be deployed, replaced, or made final (SIMD-0500). Programs
 * that are there keep running, whatever their kind. A switch is an account
 * at this address.
 */
export const NEWEST_KIND_ONLY = 'B8JJXCy5amZyWG9r7EnUYLwzXSXTxG7GZ1qZ1qggo83g' as Address;

/**
 * The kind of a program file: the version of the instruction set it was
 * built for. `null` for bytes that are no program file of 64 bits.
 */
export function programKind(file: Uint8Array): number | null {
  if (file.length < 64 || file[0] !== 0x7f || file[1] !== 0x45 || file[2] !== 0x4c || file[3] !== 0x46 || file[4] !== 2 || file[5] !== 1) return null;
  return new DataView(file.buffer, file.byteOffset + 0x30, 4).getUint32(0, true);
}

/** How a switch of a network stands: not thrown, thrown and waiting for the next epoch to begin, or in force since a slot. */
export type Switch = { readonly state: 'off' } | { readonly state: 'pending' } | { readonly state: 'on'; readonly since: bigint };

/**
 * Reads a switch from its account: `data` is what the account at the
 * switch's address holds, or `null` where there is no account. Returns
 * `null` for an account that is not a switch.
 */
export function readSwitch(data: Uint8Array | null): Switch | null {
  if (data === null) return { state: 'off' };
  if (data.length < 9 || (data[0] !== 0 && data[0] !== 1)) return null;
  return data[0] === 0 ? { state: 'pending' } : { state: 'on', since: new DataView(data.buffer, data.byteOffset + 1, 8).getBigUint64(0, true) };
}
