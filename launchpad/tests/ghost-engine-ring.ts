/**
 * The program a ledger's tests run the engine as, the platform it was built
 * for, and the two instructions that bring its ring up.
 *
 * The run of the engine has a test program at an address nobody holds a key of, built
 * for a platform whose key anybody can derive. A ledger may hold another
 * GHOST program instead: one built for an address and a platform of its
 * own. `GHOST_ENGINE_PROGRAM` and `GHOST_ENGINE_PLATFORM` name the two, and
 * they are named together: a program is built for one platform.
 */
import { type Address, type Instruction, address, getAddressDecoder, isAddress } from '@solana/kit';
import { getSetRingActivationInstructionAsync } from '@heliuslabs/spr/instructions';
import { ShieldedAddress, ShieldedKeypair, SigningKey } from '@heliuslabs/spr/keypair';
import { ringConfigAddress } from '../shared/src/custom-rings.js';
import { ringRegistration } from '../shared/src/ghost-engine/ring.js';
import { decompileMessage } from '../shared/src/tx.js';
import { transaction, unhex, walletSeeds } from './ghost-engine-run.js';

/** The address of the run's test program: 32 equal bytes. Nobody holds a key of it. */
export const TEST_PROGRAM: Address = getAddressDecoder().decode(new Uint8Array(32).fill(84));

/** What the two settings name, read when it is asked for. */
function named(): { readonly program: Address; readonly platform: string } | undefined {
  const program = process.env['GHOST_ENGINE_PROGRAM'] || undefined;
  const platform = process.env['GHOST_ENGINE_PLATFORM'] || undefined;
  if (program === undefined && platform === undefined) return undefined;
  if (program === undefined || platform === undefined) throw new Error('GHOST_ENGINE_PROGRAM and GHOST_ENGINE_PLATFORM are named together, or neither: a program is built for one platform');
  if (!isAddress(program)) throw new Error('GHOST_ENGINE_PROGRAM is not an address');
  if (program === TEST_PROGRAM) throw new Error('GHOST_ENGINE_PROGRAM names the test program of the run: that one is run without the two settings');
  if (!/^[0-9a-f]{198}$/.test(platform)) throw new Error('GHOST_ENGINE_PLATFORM is not a shielded address as the engine takes one: 198 hex digits');
  return { program: address(program), platform };
}

/** The program the ledger's tests run the engine as: the run's test program, unless another was named. */
export function ledgerProgram(): Address {
  return named()?.program ?? TEST_PROGRAM;
}

/**
 * The shielded address of the platform the ledger's program was built for: the run's synthetic platform, unless
 * another was named. No test holds a key of a platform that was named: none needs one.
 */
export function ledgerPlatform(): ShieldedAddress {
  const other = named();
  if (other) return ShieldedAddress.fromBytes(unhex(other.platform));
  return ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes((walletSeeds()['platform'] ?? new Uint8Array(32)) as never)).shieldedAddress();
}

/** The instruction with which whoever governs the pool activates the ring of a program: the pool's own, as its SDK builds it. */
export async function ringActivation(program: Address, governance: Address): Promise<Instruction> {
  const made = await getSetRingActivationInstructionAsync({ authority: governance, ringConfig: address((await ringConfigAddress(program)).address), activated: true, ringAuthorityTransactIsEnabled: false });
  // The pool's SDK may hand out a signer for the authority. An instruction of this file names addresses only.
  return { programAddress: made.programAddress, accounts: (made.accounts ?? []).map((a) => ({ address: a.address, role: a.role })), data: new Uint8Array(made.data ?? new Uint8Array()) };
}

/** One of the two steps that bring a ring up: an instruction, the test wallet of the run that pays for it and signs, and the units it asks for. */
export interface RingStep {
  readonly name: 'registration' | 'activation';
  readonly instruction: Instruction;
  readonly payer: Address;
  readonly computeUnits: number;
}

/**
 * The two steps that bring the ring of a program up on a ledger started from the run's accounts. For the run's
 * test program they are the run's own two instructions, as the run sent them. For another program they are the
 * same two for that program: the registration this repository builds, and the activation the pool's SDK builds
 * for whoever governs the pool -- on the run's ledgers a test wallet. Each is paid for and signed by the wallet
 * that paid for the run's, and asks for the units the run's asked for.
 */
export async function ringSteps(program: Address): Promise<readonly RingStep[]> {
  const steps: RingStep[] = [];
  for (const name of ['registration', 'activation'] as const) {
    const was = decompileMessage(transaction(name).message);
    const sent: Instruction | undefined = was.instructions[0];
    if (!sent) throw new Error(`${name}: the run's transaction has no instruction`);
    const instruction = program === TEST_PROGRAM ? sent : name === 'registration' ? await ringRegistration(program, was.feePayer) : await ringActivation(program, was.feePayer);
    steps.push({ name, instruction, payer: was.feePayer, computeUnits: was.computeUnitLimit ?? 0 });
  }
  return steps;
}
