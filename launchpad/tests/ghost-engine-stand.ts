/**
 * A stand for the tests that run the engine's flows on a ledger: a local
 * validator that was started from a run of the engine, the engine's service
 * beside it as a process of its own, this site's routes in front of the
 * service's door, and the run's test wallets as the flows take a wallet.
 *
 * The validator is started by whoever runs the test. The stand brings the
 * ring up on it with the run's own two instructions, starts the service, and
 * stops it again. Nothing here is a test: the tests are in the files that use
 * it. A test may ask that the ring be registered and left waiting: then the
 * second instruction, the activation, is sent when the test asks for it.
 *
 * The ledger may hold another GHOST program than the run's: one built for an
 * address and a platform of its own, with a service built for it. Then the
 * stand brings that program's ring up, and names that platform to the
 * service and to this site (see `ghost-engine-ring.ts`).
 */
import { type ChildProcess, spawn } from 'node:child_process';
import { appendFileSync, chmodSync, copyFileSync, mkdirSync, openSync } from 'node:fs';
import type { AddressInfo } from 'node:net';
import { join } from 'node:path';
import { createInterface } from 'node:readline';
import {
  type Address, type KeyPairSigner, type Signature, type Transaction,
  createKeyPairSignerFromPrivateKeyBytes, createSolanaRpc, getAddressEncoder, getBase58Encoder, getBase64EncodedWireTransaction, getSignatureFromTransaction, signBytes,
} from '@solana/kit';
import { ShieldedKeypair, SigningKey, bytes32, ed25519DerivationMessage, initializePoseidon } from '@heliuslabs/spr/keypair';
import { getTreeAddress } from '@heliuslabs/spr/addresses';
import { compressProof } from '@heliuslabs/spr/client';
import { ProverClient } from '@heliuslabs/spr/internal';
import { LocalShieldedKeys } from '@heliuslabs/spr/transaction';
import { LocalKeys, type ProofAuthority, type ProofService } from '@heliuslabs/spr/wallet';
import express from 'express';
import { ghostEngineRouter } from '../server/src/ghost-engine.js';
import { ghostEngineMarketsRouter } from '../server/src/ghost-engine-markets.js';
import { ghostEngineStandingRouter } from '../server/src/ghost-engine-standing.js';
import { RateLimiter } from '../server/src/http.js';
import { type GhostDoors, ghostDoors } from '../shared/src/ghost-engine/doors.js';
import { type EngineLedger, type EngineWallet, type SpendMeans, derivedDepositKeys } from '../shared/src/ghost-engine/flows.js';
import { ghostTransaction } from '../shared/src/ghost-engine/instructions.js';
import { POOL } from '../shared/src/ghost-engine/mint.js';
import { ledgerTransaction } from '../shared/src/ghost-engine/notes.js';
import type { Prove } from '../shared/src/ghost-engine/spend.js';
import { type EngineConfig, type EngineSite, engineSite } from '../shared/src/ghost-engine/site.js';
import { addSignature } from '../shared/src/signing.js';
import { type RingStep, ledgerPlatform, ledgerProgram, ringSteps } from './ghost-engine-ring.js';
import { STAND_IN_PROVER, hex, roles, serviceSeed, walletSeeds } from './ghost-engine-run.js';
import { proofsOnLedger } from './ghost-engine-tree.js';

/** The least fee the engine's runs start the service with, in lamports: an order whose fee would be less is not filled. */
export const LEAST_FEE = 30_000n;

export interface StandOptions {
  /** The run of the engine. */
  readonly run: string;
  /** The validator, started anew from the run's accounts and programs. */
  readonly ledger: string;
  /** The service's program, built from the run's sources. */
  readonly service: string;
  /** A copy of the run's folder of the market relation. */
  readonly relation: string;
  /** A copy of the run's folder of the refund relation: the service pays an order back with it. */
  readonly refund: string;
  /** A folder the stand may fill: the service's work, and what it says. */
  readonly home: string;
  /** How the service shows a market: in steps of so many slots, rounded down to so many digits. */
  readonly stepSlots: number;
  readonly digits: number;
  /** A file every transaction the stand saw confirmed is written to: what it was, its signature, its slot. */
  readonly record?: string | undefined;
  /**
   * Where the pool's prover is, as the pool's SDK takes an address of one: a wallet that spends a note has its
   * proof made there. `STAND_IN_PROVER` for a ledger whose pool program takes no proof. Absent: nothing can be
   * spent on this stand.
   */
  readonly prover?: string | undefined;
  /**
   * How far the stand brings the ring: `up`, registered and activated, as every test needs it that sends
   * anything into the ring; or `registered`, where it waits for `activate`. Absent: `up`.
   */
  readonly ring?: 'up' | 'registered' | undefined;
  /**
   * How many people the test plays. They all come from this one machine, and this site counts everybody at one
   * address as one visitor: together they could ask it for no more in a minute than one visitor may. Whether the
   * last of them is then refused is a matter of how fast the machine is, and not of anything a flow does. So the
   * stand lets its one address ask as often as so many visitors may. Absent: one, which is the site's own limits.
   */
  readonly people?: number | undefined;
}

/**
 * This site's limiter in front of a machine that plays several visitors: what its one address may ask in a minute
 * is what so many visitors may. How often one visitor may ask is held on paper, with the limiter as the site has
 * it (`ghost-engine-http.test.ts`, `ghost-engine-markets.test.ts`, `ghost-engine-standing.test.ts`).
 */
export class LimiterOfMany extends RateLimiter {
  readonly #people: number;

  constructor(people: number) {
    super();
    if (!Number.isInteger(people) || people < 1 || people > 100) throw new Error(`a test plays one person, or a few: ${people}`);
    this.#people = people;
  }

  override take(key: string, limit: number, windowMs: number): boolean {
    return super.take(key, limit * this.#people, windowMs);
  }
}

export { STAND_IN_PROVER };

/**
 * What has the proof of the pool made for a wallet of the stand. The prover is asked by the wallet's own key
 * holder, which puts in the secret the wallet's nullifiers are made of: `holder` makes that key holder for a
 * prover.
 */
export function proving(where: string, holder: (prover: ProofService) => ProofAuthority): Prove {
  if (where === STAND_IN_PROVER) {
    return async (assembled) => ({ a: assembled.publicInputHash, b: new Uint8Array(128), c: new Uint8Array(32), commitment: new Uint8Array(32), commitmentPok: new Uint8Array(32) }) as never;
  }
  const authority = holder(new ProverClient({ url: where, allowInsecureHttp: true }));
  return async (assembled) => {
    try {
      return compressProof(await authority.prove(assembled.proverInputs)) as never;
    } catch (error) {
      // Everything the pool's SDK says of a proof it did not get: its code, its words, and what it was answered.
      const said = error as { readonly code?: unknown; readonly message?: unknown; readonly details?: unknown; readonly cause?: unknown };
      const details = said.details === undefined ? '' : JSON.stringify(said.details, (_, value: unknown) => (typeof value === 'bigint' ? value.toString() : value));
      throw new Error(`the pool's prover at ${where} gave no proof: ${[said.code, said.message, details, said.cause === undefined ? '' : String(said.cause)].filter((part) => typeof part === 'string' && part !== '').join(' | ').slice(0, 900)}`);
    }
  };
}

/** How a test wallet's shielded keys are made: as this site's own wallet makes them, or as it derives a wallet extension's. */
export type WalletKind = 'own' | 'extension';

export interface Stand {
  readonly program: Address;
  /** Where this site's routes to the engine are, over HTTP. */
  readonly url: string;
  readonly site: EngineSite;
  readonly config: EngineConfig;
  /** The door of the service that is for whoever runs it: its status, and a turn of its work. */
  readonly operator: GhostDoors;
  readonly ledger: EngineLedger;
  /** One of the run's test wallets, for the engine's flows. */
  wallet(who: string, kind: WalletKind): EngineWallet;
  /**
   * What a wallet of the stand finds a note's place with: the pool's tree read from this ledger, in place of the
   * pool's indexer. The proof it has made itself, where the stand was told the prover is.
   */
  spend(): SpendMeans;
  /** Counts and records a transaction a flow sent, by the name a test gives it: it has to be confirmed, and not failed. */
  seen(name: string, signature: string): Promise<bigint>;
  /** The data of an account, as the ledger has confirmed it. */
  data(address: Address): Promise<Uint8Array | undefined>;
  /** What a transaction did, as the ledger has it. */
  transaction(signature: string): Promise<{ readonly unitsConsumed: bigint; readonly fee: bigint; readonly instructions: number }>;
  /** How many transactions the stand saw confirmed. */
  sent(): number;
  /**
   * Sends the activation of the ring, as whoever governs the pool of this ledger: for a stand that left its ring
   * registered and waiting. Throws on a stand whose ring is activated already.
   */
  activate(): Promise<void>;
  stop(): Promise<void>;
}

const keypair = (seed: Uint8Array): ShieldedKeypair => ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(seed as never));
const text = (v: unknown): string => JSON.stringify(v, (_, x: unknown) => (typeof x === 'bigint' ? x.toString() : x));

/**
 * What a node said of a transaction it would not send on. It runs a transaction before it sends it, and one that
 * fails there is not sent: said here is the error, the programs that failed, and the last lines they wrote.
 */
export function refusal(error: unknown): string {
  const of = (error ?? {}) as { context?: { err?: unknown; logs?: unknown }; cause?: unknown };
  const logs = Array.isArray(of.context?.logs) ? of.context.logs.filter((line): line is string => typeof line === 'string') : [];
  const cut = (line: string): string => line.slice(0, 110);
  return [
    of.cause instanceof Error ? cut(of.cause.message) : of.context?.err === undefined ? '' : cut(text(of.context.err)),
    ...logs.filter((line) => / failed: /.test(line)).slice(-2).map(cut),
    ...logs.filter((line) => line.startsWith('Program log: ')).slice(-2).map(cut),
    cut(error instanceof Error ? error.message : String(error)),
  ].filter((part) => part !== '').join(' | ');
}

/** A local validator, as the engine's flows take a ledger. */
export function ledgerAt(url: string): EngineLedger {
  const rpc = createSolanaRpc(url);
  const base58 = getBase58Encoder();
  /** Asks the node as it is: what it answers is read by the code that a page runs too. */
  const ask = async (method: string, params: readonly unknown[]): Promise<unknown> => {
    const asked = await fetch(url, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ jsonrpc: '2.0', id: 1, method, params }) });
    const answer = (await asked.json()) as { result?: unknown; error?: { message?: string } };
    if (answer.error) throw new Error(`${method}: ${answer.error.message ?? 'the node refused'}`);
    return answer.result;
  };
  return {
    lifetime: async () => (await rpc.getLatestBlockhash({ commitment: 'confirmed' }).send()).value,
    async send(signed: Transaction) {
      await rpc.sendTransaction(getBase64EncodedWireTransaction(signed), { encoding: 'base64', preflightCommitment: 'confirmed' }).send().catch((error: unknown) => {
        throw new Error(refusal(error));
      });
      return getSignatureFromTransaction(signed);
    },
    async outcome(signature) {
      const status = (await rpc.getSignatureStatuses([signature as Signature]).send()).value[0];
      if (!status || (status.confirmationStatus !== 'confirmed' && status.confirmationStatus !== 'finalized')) return null;
      return { slot: status.slot, error: status.err === null ? null : text(status.err) };
    },
    blockHeight: async () => rpc.getBlockHeight({ commitment: 'confirmed' }).send(),
    slot: async () => rpc.getSlot({ commitment: 'confirmed' }).send(),
    async account(address) {
      const got = await rpc.getAccountInfo(address, { encoding: 'base64', commitment: 'confirmed' }).send();
      return got.value === null ? null : new Uint8Array(Buffer.from(got.value.data[0], 'base64'));
    },
    balance: async (address) => (await rpc.getBalance(address, { commitment: 'confirmed' }).send()).value,
    rent: async (bytes) => rpc.getMinimumBalanceForRentExemption(BigInt(bytes)).send(),
    async history(address, limit, before) {
      const listed = (await ask('getSignaturesForAddress', [address, { limit, commitment: 'confirmed', ...(before === undefined ? {} : { before }) }])) as readonly { signature: string; slot: number; err: unknown }[];
      return listed.map((entry) => ({ signature: entry.signature, slot: BigInt(entry.slot), failed: entry.err !== null }));
    },
    async transaction(signature) {
      const answer = await ask('getTransaction', [signature, { encoding: 'json', commitment: 'confirmed', maxSupportedTransactionVersion: 1 }]);
      return answer === null || answer === undefined ? null : ledgerTransaction(answer, signature, (text) => new Uint8Array(base58.encode(text)));
    },
  };
}

/** Brings the ring up, starts the service beside the ledger, and puts this site in front of its door. */
export async function standUp(options: StandOptions): Promise<Stand> {
  await initializePoseidon();
  const rpc = createSolanaRpc(options.ledger);
  const program = ledgerProgram();
  const signers = new Map<string, KeyPairSigner>();
  /**
   * What a wallet extension hands a page for its shielded keys: the wallet's signature over the pool's derivation
   * message, and nothing else of the wallet. Made here as an extension makes it, with the wallet's own key.
   */
  const derivations = new Map<string, Uint8Array>();
  for (const [who, seed] of Object.entries(walletSeeds())) {
    const signer = await createKeyPairSignerFromPrivateKeyBytes(seed);
    signers.set(who, signer);
    derivations.set(who, new Uint8Array(await signBytes(signer.keyPair.privateKey, ed25519DerivationMessage(bytes32(new Uint8Array(getAddressEncoder().encode(signer.address)))))));
  }
  let sent = 0;
  const seen = (name: string, signature: string, slot: bigint): void => {
    sent += 1;
    if (options.record) appendFileSync(options.record, `${name}\t${signature}\t${slot}\n`);
  };
  const slotNow = async (): Promise<bigint> => rpc.getSlot({ commitment: 'confirmed' }).send();

  const ledger = ledgerAt(options.ledger);

  /** One of the two steps that bring the ring up: its instruction, signed by the wallet of the run that pays for it, sent, and confirmed. */
  const bring = async ({ name, instruction, payer, computeUnits }: RingStep): Promise<void> => {
    const signer = [...signers.values()].find((s) => s.address === payer);
    if (!signer) throw new Error(`${name}: no test wallet of the run paid for the run's`);
    const latest = await ledger.lifetime();
    const signed = await addSignature(signer, ghostTransaction(instruction, { payer, lifetime: latest, computeUnits }));
    const signature = await ledger.send(signed);
    for (let i = 0; i < 600; i++) {
      const outcome = await ledger.outcome(signature);
      if (outcome) {
        if (outcome.error !== null) throw new Error(`${name}: the transaction failed on the ledger: ${outcome.error}`);
        return seen(name, signature, outcome.slot);
      }
      await new Promise((resolve) => setTimeout(resolve, 100));
    }
    throw new Error(`${name}: the transaction was not confirmed within a minute`);
  };

  /** Does the node hand out the block of a slot? One it has confirmed and cannot read back is answered with nothing. */
  const handsOut = async (slot: bigint): Promise<boolean> => {
    const asked = await fetch(options.ledger, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ jsonrpc: '2.0', id: 1, method: 'getBlock', params: [Number(slot), { encoding: 'json', transactionDetails: 'none', rewards: false, commitment: 'confirmed', maxSupportedTransactionVersion: 1 }] }),
    });
    const answer = (await asked.json()) as { result?: unknown };
    return answer.result !== undefined && answer.result !== null;
  };

  if ((await rpc.getVersion().send())['solana-core'] !== '4.3.2') throw new Error('the validator is not the one the run was made on');
  // The first slot the service reads. A local validator begins with a jump to its first slot, and the block right
  // after the jump is one it never hands out: the service would wait for it and give up. So the service begins at
  // a slot whose block the node does hand out, and everything a test does comes after it.
  let first = (await slotNow()) + 1n;
  for (let waited = 0; ; waited++) {
    if ((await slotNow()) > first && (await handsOut(first))) break;
    if ((await slotNow()) > first + 2n) first += 1n;
    if (waited > 600) throw new Error('the validator hands out no block');
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  const steps = await ringSteps(program);
  /** The steps that are still to be sent: the activation, where the ring was to be left waiting. */
  const left = steps.filter((step) => options.ring === 'registered' && step.name === 'activation');
  for (const step of steps) if (!left.includes(step)) await bring(step);

  // The service: its master secret in a file nobody else can read, the platform's address, the circuit tool and
  // the market relation, a folder for its work, the least fee, its node, the first slot it reads, how often it
  // looks at a delivery and at its door, its door on a port of its own choosing, no work unless it is asked, the
  // step and the digits of what it shows, no indexer -- on a ledger this young the first tree of spent notes is
  // the ledger's --, and the refund relation, with which it pays back an order whose last slot has passed.
  mkdirSync(join(options.home, 'work'), { recursive: true });
  copyFileSync(join(options.run, 'fixtures', 'master.txt'), join(options.home, 'master.txt'));
  chmodSync(join(options.home, 'master.txt'), 0o600);
  const platform = ledgerPlatform();
  const service = keypair(serviceSeed()).shieldedAddress();
  const says = openSync(join(options.home, 'service.stderr.txt'), 'a');
  const child: ChildProcess = spawn(
    options.service,
    [join(options.home, 'master.txt'), hex(platform.toBytes()), join(options.run, 'tools', 'xark'), options.relation, join(options.home, 'work'), LEAST_FEE.toString(), options.ledger, first.toString(), '100', '127.0.0.1:0', '0', options.stepSlots.toString(), options.digits.toString(), '-', options.refund],
    { env: { PATH: process.env['PATH'] ?? '', HOME: options.home, LANG: 'C.UTF-8', ZOLANA_PROVER_URL: 'http://127.0.0.1:3001', NO_PROXY: '127.0.0.1,localhost', no_proxy: '127.0.0.1,localhost' }, stdio: ['ignore', 'pipe', says] },
  );
  const endService = async (): Promise<void> => {
    if (child.exitCode !== null) return;
    const ended = new Promise((resolve) => child.once('exit', resolve));
    child.kill('SIGTERM');
    await Promise.race([ended, new Promise((resolve) => setTimeout(resolve, 5_000))]);
    if (child.exitCode === null) child.kill('SIGKILL');
  };
  let closeSite: (() => Promise<void>) | undefined;
  try {
    const ready = await new Promise<string>((resolve, reject) => {
      const lines = createInterface({ input: child.stdout ?? process.stdin });
      const late = setTimeout(() => reject(new Error('the service did not say that it is ready within two minutes: see service.stderr.txt in its folder')), 120_000);
      lines.once('line', (line) => {
        clearTimeout(late);
        resolve(line);
      });
      child.once('exit', (code) => reject(new Error(`the service ended before it was ready (it gave ${code}): see service.stderr.txt in its folder`)));
    });
    const door = /^READY door=(127\.0\.0\.1:\d+) wallet=([0-9a-f]{64}) address=([0-9a-f]{198})$/.exec(ready);
    // The service is the wallet and the address its master secret makes it: the keys this repository derives from
    // the same secret are the same keys.
    if (!door || door[2] !== roles()['service']?.solana || door[3] !== hex(service.toBytes())) throw new Error(`the service is not the one the run's master secret makes: ${ready.slice(0, 200)}`);
    const operator = ghostDoors({ baseUrl: `http://${door[1]}`, timeoutMs: 300_000 });

    // This site, with nothing but the address of the service's door and what a wallet has to know of the engine.
    const app = express();
    // The list of the engine's markets is read from the ledger, by this site's own node: here, the validator.
    // Each of the three counts its visitors by itself, as on the site; and each counts this machine as the people the test plays.
    const people = options.people ?? 1;
    app.use('/api/ghost-engine/markets', ghostEngineMarketsRouter(options.ledger, new LimiterOfMany(people), { program }));
    // Where the engine stands on the ledger is read the same way: the program at its address, and its ring.
    app.use('/api/ghost-engine/standing', ghostEngineStandingRouter(options.ledger, new LimiterOfMany(people), { program }));
    app.use('/api/ghost-engine', ghostEngineRouter(`http://${door[1]}`, new LimiterOfMany(people), { engine: { program, service: door[3], platform: hex(platform.toBytes()) } }));
    const server = app.listen(0, '127.0.0.1');
    await new Promise<void>((resolve, reject) => {
      server.once('listening', resolve);
      server.once('error', reject);
    });
    closeSite = () => new Promise<void>((resolve, reject) => server.close((error) => (error ? reject(error) : resolve())));
    const url = `http://127.0.0.1:${(server.address() as AddressInfo).port}/api/ghost-engine`;
    const site = engineSite({ baseUrl: url });
    const config = await site.config();

    return {
      program,
      url,
      site,
      config,
      operator,
      ledger,
      wallet(who, kind) {
        const seed = walletSeeds()[who];
        const signer = signers.get(who);
        const derivation = derivations.get(who);
        if (!seed || !signer || !derivation) throw new Error(`the run has no test wallet ${who}`);
        // As this site's own wallet: the shielded keypair of the seed. As a wallet extension's: the keys the pool's
        // SDK derives from the wallet's signature over the pool's derivation message, which is all a page gets.
        const keys = kind === 'own' ? LocalShieldedKeys.fromKeypair(keypair(seed)) : LocalShieldedKeys.fromDerivationSeed({ solanaPublicKey: signer.address, derivationSeed: derivation });
        return {
          address: signer.address,
          shielded: keys.address(),
          depositKeys: derivedDepositKeys(keys),
          sign: (unsigned) => addSignature(signer, unsigned),
          keys,
          signMessage: async (message) => new Uint8Array(await signBytes(signer.keyPair.privateKey, message)),
          // The same keys again, as a holder that can also have a proof made: for a spend, where a prover was named.
          ...(options.prover === undefined ? {} : { prove: proving(options.prover, (prover) => (kind === 'own' ? LocalKeys.fromKeypair(keypair(seed), prover) : LocalKeys.fromDerivationSeed({ solanaPublicKey: signer.address, derivationSeed: derivation }, prover))) }),
        };
      },
      spend() {
        return { proofs: proofsOnLedger(ledger, POOL, program, getTreeAddress(0)) };
      },
      async seen(name, signature) {
        const outcome = await ledger.outcome(signature);
        if (!outcome || outcome.error !== null) throw new Error(`${name}: the ledger has not confirmed ${signature}, or it failed there`);
        seen(name, signature, outcome.slot);
        return outcome.slot;
      },
      async data(address) {
        return (await ledger.account(address)) ?? undefined;
      },
      async transaction(signature) {
        const got = await rpc.getTransaction(signature as Signature, { commitment: 'confirmed', encoding: 'json', maxSupportedTransactionVersion: 1 as never }).send();
        if (!got || !got.meta) throw new Error(`the ledger has no transaction ${signature}`);
        return { unitsConsumed: BigInt(got.meta.computeUnitsConsumed ?? 0n), fee: BigInt(got.meta.fee), instructions: got.transaction.message.instructions.length };
      },
      sent: () => sent,
      async activate() {
        const step = left.shift();
        if (!step) throw new Error('the ring of this stand is activated already');
        await bring(step);
      },
      async stop() {
        if (closeSite) await closeSite();
        await endService();
      },
    };
  } catch (error) {
    if (closeSite) await closeSite().catch(() => undefined);
    await endService();
    throw error;
  }
}
