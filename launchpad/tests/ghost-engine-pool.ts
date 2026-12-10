/**
 * A shielded pool that lets anybody add a token, for a local ledger.
 *
 * The pool takes a token in once it holds an account of its own for it,
 * which an instruction of the pool creates. Who may send that instruction is
 * a switch in the pool's configuration. The ledger a run of the engine starts
 * with has the switch off. The pool's accounts for its three tokens are
 * there from the start, each with the number the pool gave it, and so is the
 * counter the pool takes the next number from: a launch from nothing is not
 * possible on it.
 *
 * This file makes the one account that changes that, from the run's own: the
 * pool's configuration with the one switch on. Nothing else of the run's
 * starting ledger is touched. The switch being on is what the pool's own
 * tooling sets when a pool is created: "governance admits trees and rings,
 * anyone may create an SPL interface".
 *
 * Run as a program, it writes that account into a folder of account files
 * for `solana-test-validator --account-dir`, in place of the run's
 * configuration there:
 *
 *   GHOST_ENGINE_RUN=<candidate> npx tsx tests/ghost-engine-pool.ts <folder>
 */
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { getProtocolConfigAddress, getSplAssetCounterAddress } from '@heliuslabs/spr/addresses';
import { decodeProtocolConfig, decodeSplAssetCounter } from '@heliuslabs/spr/interface';
import { getAddressDecoder, getAddressEncoder } from '@solana/kit';
import { type StartingAccount, same, startingAccounts } from './ghost-engine-run.js';

/** Where the switch is in the 166 bytes of the pool's configuration: after its first byte, five addresses and two other switches. */
export const SWITCH_AT = 163;

/**
 * The configuration of a pool that lets anybody add a token, made from the accounts a run's ledger starts with,
 * and the number that ledger's pool gives the next token it takes in.
 */
export async function openPool(start: readonly StartingAccount[] = startingAccounts()): Promise<{ readonly config: StartingAccount; readonly nextNumber: bigint }> {
  const encode = getAddressEncoder();
  const address = new Uint8Array(encode.encode(await getProtocolConfigAddress()));
  const closed = start.find((account) => same(account.address, address));
  if (!closed || closed.data.length !== 166 || closed.data[0] !== 3) throw new Error('the run does not start with the configuration of the pool');
  const was = decodeProtocolConfig(closed.data);
  if (was.splInterfaceCreationIsPermissionless || closed.data[SWITCH_AT] !== 0) throw new Error('the pool of the run lets anybody add a token already');
  const data = Uint8Array.from(closed.data);
  data[SWITCH_AT] = 1;
  const now = decodeProtocolConfig(data);
  // One switch, and nothing else: every authority and both other switches are the run's.
  const but = (config: ReturnType<typeof decodeProtocolConfig>): string => JSON.stringify({ ...config, splInterfaceCreationIsPermissionless: null });
  if (!now.splInterfaceCreationIsPermissionless || but(now) !== but(was)) throw new Error('the switch is not where this file takes it to be');
  // The counter is the run's own, untouched: the pool numbers SOL 1 and its tokens from 2, so a counter stands at 2 or later.
  const counterAddress = new Uint8Array(encode.encode(await getSplAssetCounterAddress()));
  const counter = start.find((account) => same(account.address, counterAddress));
  if (!counter || !same(counter.owner, closed.owner) || counter.data.length !== 16) throw new Error('the run does not start with the counter of the pool\'s tokens');
  const nextNumber = decodeSplAssetCounter(counter.data).nextId;
  if (nextNumber < 2n) throw new Error('the counter of the run is not one the pool could have left');
  return { config: { ...closed, data }, nextNumber };
}

/** An account as a file for `solana-test-validator --account-dir`: its name, and what is in it. */
export function accountFile(account: StartingAccount): { readonly name: string; readonly text: string } {
  const decode = getAddressDecoder();
  const [pubkey, owner] = [decode.decode(account.address), decode.decode(account.owner)];
  // The epoch is written out as the validator's own files have it: it does not fit a number of JavaScript.
  const text = `{"account": {"data": ["${Buffer.from(account.data).toString('base64')}", "base64"], "executable": false, "lamports": ${account.lamports}, "owner": "${owner}", "rentEpoch": 18446744073709551615}, "pubkey": "${pubkey}"}\n`;
  return { name: `${pubkey}.json`, text };
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const folder = process.argv[2];
  if (!folder || !existsSync(folder)) throw new Error('name the folder of account files the validator will be started with');
  const { config, nextNumber } = await openPool();
  const configFile = accountFile(config);
  if (!existsSync(join(folder, configFile.name))) throw new Error('the folder does not hold the configuration of the pool');
  const before = JSON.parse(readFileSync(join(folder, configFile.name), 'utf8')) as { account: { data: [string, string] } };
  const closed = startingAccounts().find((account) => same(account.address, config.address));
  if (!closed || before.account.data[0] !== Buffer.from(closed.data).toString('base64')) throw new Error('the configuration in the folder is not the run\'s');
  writeFileSync(join(folder, configFile.name), configFile.text);
  console.log(`pool: the configuration ${configFile.name.slice(0, -5)} now lets anybody add a token (byte ${SWITCH_AT}: 0 -> 1, nothing else); the counter of the run is untouched, and the next token gets the number ${nextNumber}`);
}
