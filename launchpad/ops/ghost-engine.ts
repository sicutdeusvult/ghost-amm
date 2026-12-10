/**
 * GHOST engine operator commands: the engine's own program, and its ring.
 *
 *   npm run engine:constants <program> <platform>   what a program for this address and platform is built with
 *   npm run engine:ring <program> [program file]    how the program and its ring stand on mainnet (reads only)
 *   npm run engine:register <program> [yes]         has the program register its ring; without `yes` nothing is sent
 *
 * A GHOST program is built for one address and one platform, and it is
 * deployed with the Solana tools, not from here: docs/GHOST_ENGINE.md says
 * how. Its ring comes up in two steps. The program registers itself, with
 * one instruction that anybody may send; `engine:register` sends it, and
 * DEPLOYER_KEY pays for the account of the registration. Then Rings
 * governance activates the ring. Nothing in this repository can do that, and
 * until it is done the pool refuses everything in the ring.
 *
 * `engine:constants` needs no settings and touches no network. The other
 * two read Solana mainnet through the RPC of this project's settings.
 */

import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';

import { type Address, address, isAddress } from '@solana/kit';
import { type Connection, PublicKey, Transaction, TransactionInstruction } from '@solana/web3.js';
import { ShieldedAddress, initializePoseidon } from '@heliuslabs/spr/keypair';

import { poolConfigAddress } from '../shared/src/ghost-engine/mint.js';
import {
  REGISTRATION_BYTES, UPGRADEABLE_LOADER, isTheFile, programConstants, programOnLedger, ringOnLedger, ringRegistration, ringsActivateThemselves,
} from '../shared/src/ghost-engine/ring.js';
import { legacyInstructionFields } from '../shared/src/tx.js';
import { formatUnits } from '../shared/src/units.js';
import { EnvError } from '../server/src/env.js';
import { assertNetwork, confirmed, connect, explorerTx, fail, heading, keypairFromEnv, line, loadEnv, parseArgs, simulateSendConfirm } from './lib.js';

const hex = (bytes: Uint8Array): string => Buffer.from(bytes).toString('hex');

/** The address of a GHOST program, as an argument. */
function programArg(value: string | undefined): Address {
  if (!value || !isAddress(value)) throw new EnvError('Give the address of the GHOST program, as the first word after the command.');
  return address(value);
}

/** What the accounts of a ledger hold, as the engine's code reads them: the data, or null where there is no account. */
function accountsOf(connection: Connection): { account(at: Address): Promise<Uint8Array | null> } {
  return {
    async account(at) {
      const info = await connection.getAccountInfo(new PublicKey(at), 'confirmed');
      return info === null ? null : new Uint8Array(info.data);
    },
  };
}

/** Prints how a program and its ring stand, and returns what was read. */
async function standing(connection: Connection, program: Address, file: string | undefined) {
  const ledger = accountsOf(connection);
  heading(`GHOST program ${program} (Solana mainnet)`);
  const at = await connection.getAccountInfo(new PublicKey(program), 'confirmed');
  const deployed = at !== null && at.executable && at.owner.toBase58() === UPGRADEABLE_LOADER ? await programOnLedger(ledger, program) : null;
  if (deployed === null) {
    line('program', at === null ? 'NOT DEPLOYED: there is no account at this address' : 'NOT A PROGRAM: the account at this address is not a deployed program');
    console.log('');
    return { deployed, ring: null };
  }
  line('program', `deployed, last written in slot ${deployed.slot}, ${deployed.file.length} bytes kept`);
  line('sha256 of what is kept', createHash('sha256').update(deployed.file).digest('hex'));
  line('may be replaced by', deployed.authority ?? 'nobody: that right was given up');
  if (file !== undefined) {
    const bytes = new Uint8Array(readFileSync(file));
    line('is the file you named', isTheFile(deployed, bytes) ? `yes: its ${bytes.length} bytes, and nothing but zeros after them` : 'NO: what is deployed is another file');
    line('sha256 of the file you named', createHash('sha256').update(bytes).digest('hex'));
  }
  const ring = await ringOnLedger(ledger, program);
  const words = { absent: 'not registered', waiting: 'registered, NOT ACTIVATED: the pool refuses everything in it', paused: 'activated, and paused', active: 'active' } as const;
  line('ring', words[ring.state]);
  line('account of the registration', ring.config);
  if (ring.registration) line('who may pause or hand over the ring', ring.registration.authority === '' ? 'nobody' : ring.registration.authority);
  const config = await ledger.account(await poolConfigAddress());
  line('a new ring on mainnet', config === null ? 'could not be read' : ringsActivateThemselves(config) ? 'is active from the moment it registers' : 'waits until Rings governance activates it');
  console.log('');
  return { deployed, ring };
}

async function main(): Promise<void> {
  const args = parseArgs(process.argv.slice(2));
  const { command, rest } = args;

  if (command === 'constants') {
    // Needs no settings and touches no network: one line, for a program to read.
    const program = programArg(rest[0]);
    const platform = rest[1] ?? '';
    if (!/^[0-9a-f]{198}$/.test(platform)) throw new EnvError('Give the shielded address of the platform as the second word: 198 hex digits.');
    await initializePoseidon();
    const shielded = ShieldedAddress.fromBytes(new Uint8Array(Buffer.from(platform, 'hex')));
    if (hex(shielded.toBytes()) !== platform) throw new EnvError('The shielded address of the platform does not read back as it was given.');
    const constants = programConstants(program, shielded);
    console.log(JSON.stringify({ program, id: hex(constants.id), ringField: hex(constants.ringField), platform: hex(constants.platform), platformWallet: shielded.solanaAddress() }));
    return;
  }

  if (command !== 'ring' && command !== 'register') {
    console.log('Usage:');
    console.log('  npm run engine:constants <program> <platform>   what a program for this address and platform is built with');
    console.log('  npm run engine:ring <program> [program file]    how the program and its ring stand on mainnet (reads only)');
    console.log('  npm run engine:register <program> [yes]         has the program register its ring; without `yes` nothing is sent');
    process.exit(command ? 1 : 0);
  }

  const program = programArg(rest[0]);
  const env = loadEnv();
  const connection = connect(env);
  await assertNetwork(connection, env);
  await initializePoseidon();

  if (command === 'ring') {
    await standing(connection, program, rest[1]);
    return;
  }

  const { deployed, ring } = await standing(connection, program, undefined);
  if (deployed === null || ring === null) throw new EnvError('There is no GHOST program at that address on mainnet. Deploy it first: a program registers itself, and one that is not there cannot.');
  if (ring.state !== 'absent') {
    console.log('  The ring is registered already. Nothing to do.\n');
    return;
  }
  const rent = await connection.getMinimumBalanceForRentExemption(REGISTRATION_BYTES);
  if (!confirmed(args)) {
    console.log(`  Dry run. Add the word \`yes\` after the address to send the registration (needs DEPLOYER_KEY to pay: ${formatUnits(BigInt(rent), 9)} SOL for the account of the registration, and the fee).\n`);
    return;
  }
  const payer = keypairFromEnv('DEPLOYER_KEY');
  const fields = legacyInstructionFields(await ringRegistration(program, address(payer.publicKey.toBase58())));
  const instruction = new TransactionInstruction({
    programId: new PublicKey(fields.programId),
    keys: fields.keys.map((key) => ({ pubkey: new PublicKey(key.pubkey), isSigner: key.isSigner, isWritable: key.isWritable })),
    data: Buffer.from(fields.data),
  });
  const signature = await simulateSendConfirm(connection, new Transaction().add(instruction), [payer], 'register the ring');
  line('transaction', explorerTx(signature, env));
  const after = await ringOnLedger(accountsOf(connection), program);
  console.log(
    after.state === 'absent'
      ? '\n  ! The transaction confirmed, and the registration is not read back yet. Run `npm run engine:ring` in a moment.\n'
      : after.state === 'waiting'
        ? '\n✓ Registered. The ring is not activated: Rings governance does that, and until then the pool refuses everything in it.\n'
        : `\n✓ Registered. The ring is ${after.state}.\n`,
  );
}

main().catch(fail);
