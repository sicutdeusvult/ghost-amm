/**
 * A run of the GHOST engine, for the tests that hold the launchpad's code
 * against it.
 *
 * The engine is tested by gates that run it on a local validator and keep
 * what the run left: the script of the run with every answer of the service,
 * what was asked at its doors, every instruction as it was sent. Such a
 * folder is a candidate. It holds test keys and test data and is never part
 * of this repository: the tests read it where `GHOST_ENGINE_RUN` says it is,
 * and say that they were skipped where it says nothing.
 */
import { createHash } from 'node:crypto';
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';

/** Where the candidate is, if the tests were told. */
export const RUN: string | undefined = process.env['GHOST_ENGINE_RUN'] || undefined;

/**
 * In place of the address of the pool's prover, for a ledger whose pool program was built for a machine that has
 * none: such a program takes the hash of the public statement where the first point of a proof stands, and checks
 * that it is the hash of the statement the transaction makes. The released pool program refuses it.
 */
export const STAND_IN_PROVER = 'stand-in';

/** Why the tests that need a run were skipped. */
export const NO_RUN = 'GHOST_ENGINE_RUN does not name a passed candidate of the engine gate (V62A)';

export const hex = (bytes: Uint8Array): string => Buffer.from(bytes).toString('hex');
export const unhex = (text: string): Uint8Array => new Uint8Array(Buffer.from(text, 'hex'));
export const same = (a: Uint8Array, b: Uint8Array): boolean => a.length === b.length && a.every((x, i) => x === b[i]);

function run(): string {
  if (!RUN || !existsSync(join(RUN, 'evidence', 'v62a-results.sha256'))) throw new Error(NO_RUN);
  return RUN;
}

/** One line of the run's script: what was done or asked, and what the service answered. */
export interface ScriptLine {
  readonly slot: bigint;
  readonly kind: string;
  readonly name: string;
  readonly detail: Readonly<Record<string, string>>;
  readonly said: string;
  readonly answer: Readonly<Record<string, string>>;
}

const pairs = (text: string): Record<string, string> => Object.fromEntries(text.split(' ').filter((p) => p.includes('=')).map((p) => [p.slice(0, p.indexOf('=')), p.slice(p.indexOf('=') + 1)]));

/** The script of the run, line by line. */
export function script(): ScriptLine[] {
  return readFileSync(join(run(), 'snapshots', 'script.tsv'), 'utf8').split('\n').filter(Boolean).map((line) => {
    const f = line.split('\t');
    const answer = f[5] ?? '';
    return { slot: BigInt(f[1] ?? '0'), kind: f[2] ?? '', name: f[3] ?? '', detail: pairs(f[4] ?? ''), said: answer.split(' ')[0] ?? '', answer: pairs(answer) };
  });
}

/** The data of an instruction of the run, by the name the script gives its transaction. */
export function instructionData(name: string): Uint8Array {
  const folder = join(run(), 'snapshots');
  const file = readdirSync(folder).find((f) => /^\d{3}-/.test(f) && f.slice(4) === `${name}.ix.bin`);
  if (!file) throw new Error(`the run has no instruction ${name}`);
  return new Uint8Array(readFileSync(join(folder, file)));
}

/** The data of the instruction of a transaction of the run that failed on the ledger, by the name the script gives it. */
export function refusedInstructionData(name: string): Uint8Array {
  const file = join(run(), 'snapshots', `refused-${name}.ix.bin`);
  if (!existsSync(file)) throw new Error(`the run has no refused instruction ${name}`);
  return new Uint8Array(readFileSync(file));
}

/** A transaction of the run that failed on the ledger: its name, its slot, the wallet that paid for it, and the error it ended with as the ledger writes it. */
export interface Refusal {
  readonly name: string;
  readonly slot: bigint;
  readonly signer: string;
  readonly error: string;
}

/** Every transaction of the run that failed on the ledger, in the order they were sent. */
export function refusals(): Refusal[] {
  return readFileSync(join(run(), 'snapshots', 'refusals.tsv'), 'utf8').split('\n').filter(Boolean).map((line) => {
    const f = line.split('\t');
    return { name: f[0] ?? '', slot: BigInt(f[1] ?? '0'), signer: f[2] ?? '', error: f[3] ?? '' };
  });
}

/** A transaction of the run as it was signed: its message, and the signature of the one wallet that signed it. */
export interface SignedTransaction {
  /** The name of its file in the run, without what tells its kind. */
  readonly file: string;
  readonly message: Uint8Array;
  readonly signature: Uint8Array;
}

const signed = (folder: string, file: string): SignedTransaction => {
  const bytes = new Uint8Array(readFileSync(join(folder, file)));
  return { file: file.slice(0, -'.tx.bin'.length), message: bytes.subarray(0, bytes.length - 64), signature: bytes.subarray(bytes.length - 64) };
};

/** Every transaction the run signed, whether the ledger took it, refused it, or never saw it. */
export function transactions(): SignedTransaction[] {
  const folder = join(run(), 'snapshots');
  return readdirSync(folder).filter((f) => f.endsWith('.tx.bin')).sort().map((f) => signed(folder, f));
}

/** The transaction the run sent under a name of its script, with one instruction and no stage. */
export function transaction(name: string): SignedTransaction {
  const folder = join(run(), 'snapshots');
  const file = readdirSync(folder).find((f) => /^\d{3}-/.test(f) && f.slice(4) === `${name}.tx.bin`);
  if (!file) throw new Error(`the run has no transaction ${name}`);
  return signed(folder, file);
}

/**
 * An account of the run's ledger as it was after a transaction of the run: `market` is the account of the market
 * the transaction names first, `tree` the first tree of the pool.
 */
export function accountAfter(name: string, kind: 'market' | 'tree'): Uint8Array {
  const folder = join(run(), 'snapshots');
  const file = readdirSync(folder).find((f) => /^\d{3}-/.test(f) && f.slice(4) === `${name}.${kind}.bin`);
  if (!file) throw new Error(`the run kept no ${kind} account after ${name}`);
  return new Uint8Array(readFileSync(join(folder, file)));
}

/** The account of the ring as the run's registration left it: registered, not yet active. */
export function ringAsRegistered(): Uint8Array {
  return new Uint8Array(readFileSync(join(run(), 'snapshots', 'registration.ring.bin')));
}

/** What `butForSlot` found. */
export interface ButForSlot {
  /** The account is the run's but for the slot in it. */
  readonly same: boolean;
  /** In how many places it holds that slot: one, unless more were allowed and found. */
  readonly places: number;
  /** Why it is not the same, if it is not. */
  readonly why?: string;
}

/**
 * Is an account of another ledger the run's account but for a slot? The run's account holds, at `at`, the slot
 * something landed in on the run's ledger; the other holds there the slot it landed in on its own, `slot`. Every
 * other byte has to be the run's. With `further`, the account may hold that same slot in more places, eight
 * bytes each, wherever they are: each must hold the run's slot in the run's account and `slot` in the other.
 * Anything else that differs is a difference.
 */
export function butForSlot(got: Uint8Array, want: Uint8Array, at: number, slot: bigint, further = false): ButForSlot {
  const u64 = (b: Uint8Array, from: number): bigint => (from < 0 || from + 8 > b.length ? -1n : Buffer.from(b.subarray(from, from + 8)).readBigUInt64LE());
  if (got.length !== want.length) return { same: false, places: 0, why: `it has ${got.length} bytes, the run's ${want.length}` };
  if (u64(got, at) !== slot) return { same: false, places: 0, why: `it holds ${u64(got, at)} where its slot is, not ${slot}` };
  const there = u64(want, at);
  let differing: number[] = [];
  for (let i = 0; i < got.length; i++) if (got[i] !== want[i] && (i < at || i >= at + 8)) differing.push(i);
  let places = 1;
  while (further && differing.length > 0) {
    const first = differing[0] ?? 0;
    const start = [0, 1, 2, 3, 4, 5, 6, 7].map((back) => first - back).find((from) => u64(want, from) === there && u64(got, from) === slot);
    if (start === undefined) break;
    differing = differing.filter((i) => i < start || i >= start + 8);
    places += 1;
  }
  return differing.length === 0 ? { same: true, places } : { same: false, places, why: `byte ${differing[0]} is not the run's, and ${differing.length - 1} more` };
}

/** An account the run's ledger starts with. */
export interface StartingAccount {
  readonly address: Uint8Array;
  readonly owner: Uint8Array;
  readonly lamports: bigint;
  readonly data: Uint8Array;
}

/** The accounts the run's ledger starts with, as the run wrote them down: the pool's with its registry of the three tokens, the wallets', the three mints'. */
export function startingAccounts(): StartingAccount[] {
  return readFileSync(join(run(), 'genesis', 'accounts.tsv'), 'utf8').split('\n').filter(Boolean).map((line) => {
    const f = line.split('\t');
    return { address: unhex(f[0] ?? ''), owner: unhex(f[1] ?? ''), lamports: BigInt(f[2] ?? '0'), data: f[3] === '-' ? new Uint8Array() : unhex(f[3] ?? '') };
  });
}

/** A leaf of the pool's tree as the run wrote it down: its place, the transaction that made it, whose it is, which token, how much, and its commitment. */
export interface Leaf {
  readonly leaf: bigint;
  readonly transaction: string;
  readonly owner: string;
  readonly asset: string;
  readonly amount: bigint;
  /** The commitment the pool appended, in hex. */
  readonly hash: string;
  /** Its blinding and its nullifier, in hex, as the run's test knew them: what only its owner and whoever made it know. */
  readonly blinding: string;
  readonly nullifier: string;
  /** What the run calls it: an order, a market's reserve, what an order was paid, change, a refund. */
  readonly what: string;
}

/** Every leaf of the pool's tree at the end of the run, in the order of the tree. */
export function leaves(): Leaf[] {
  return readFileSync(join(run(), 'snapshots', 'notes.tsv'), 'utf8').split('\n').filter(Boolean).map((line) => {
    const f = line.split('\t');
    return { leaf: BigInt(f[0] ?? '0'), transaction: f[1] ?? '', owner: f[2] ?? '', asset: f[3] ?? '', amount: BigInt(f[4] ?? '0'), hash: f[7] ?? '', blinding: f[5] ?? '', nullifier: f[8] ?? '', what: f[9] ?? '' };
  });
}

/** A note a wallet of the run found when it read the ring with the pool's SDK for Rust, its own viewing key tried on every output. */
export interface FoundNote {
  readonly wallet: string;
  readonly leaf: bigint;
  readonly asset: string;
  /** The pool's number for the token, as the note names it. */
  readonly number: bigint;
  readonly amount: bigint;
  readonly hash: string;
  readonly unspent: boolean;
}

/** What every wallet of the run found at the end of the run. */
export function walletScan(): FoundNote[] {
  return readFileSync(join(run(), 'snapshots', 'wallet-scan.tsv'), 'utf8').split('\n').filter(Boolean).map((line) => {
    const f = line.split('\t');
    return { wallet: f[0] ?? '', leaf: BigInt(f[1] ?? '0'), asset: f[2] ?? '', number: BigInt(f[3] ?? '0'), amount: BigInt(f[4] ?? '0'), hash: f[5] ?? '', unspent: f[6] === '1' };
  });
}

/** Where a transaction of the run landed: its slot, its signature, and which wallet of the run paid for it. */
export function landed(name: string): { readonly slot: bigint; readonly signature: Uint8Array; readonly payer: string } {
  const line = readFileSync(join(run(), 'snapshots', 'instructions.tsv'), 'utf8').split('\n').map((l) => l.split('\t')).find((f) => f[2] === name);
  if (!line) throw new Error(`the run sent no transaction ${name}`);
  return { slot: BigInt(line[1] ?? '0'), signature: unhex(line[11] ?? ''), payer: line[3] ?? '' };
}

/**
 * The data of the pool's transact in every transaction of the run's ring that the ledger took, in the order they
 * landed, without the byte that names the instruction. A door carries it after its application proof, whether
 * the door's payload came with it or was staged before; an order made of shielded notes carries it after two
 * bytes. `first` is the first byte of the engine's own instruction in that transaction, as the run sent it: it
 * names the door, or the order.
 */
export function ringTransacts(): { readonly name: string; readonly data: Uint8Array; readonly first: number }[] {
  const folder = join(run(), 'snapshots');
  const out: { at: string; name: string; data: Uint8Array; first: number }[] = [];
  for (const file of readdirSync(folder)) {
    const door = /^(\d{3})-(.+)\.payload\.bin$/.exec(file);
    const plain = /^(\d{3})-([a-z0-9_]+)\.ix\.bin$/.exec(file);
    if (door) {
      const sent = new Uint8Array(readFileSync(join(folder, `${door[1]}-${door[2]}.ix.bin`)));
      out.push({ at: door[1] ?? '', name: door[2] ?? '', data: new Uint8Array(readFileSync(join(folder, file))).subarray(256), first: sent[0] ?? -1 });
    } else if (plain) {
      const data = new Uint8Array(readFileSync(join(folder, file)));
      if (data[0] === 3 && data[1] === 19) out.push({ at: plain[1] ?? '', name: plain[2] ?? '', data: data.subarray(2), first: 3 });
    }
  }
  return out.sort((a, b) => a.at.localeCompare(b.at)).map(({ name, data, first }) => ({ name, data, first }));
}

/** The public keys of the run's test wallets: the Solana address, the owner hash, the viewing key, the nullifier key. */
export function roles(): Readonly<Record<string, { readonly solana: string; readonly ownerHash: string; readonly viewing: string; readonly nullifier: string }>> {
  return Object.fromEntries(readFileSync(join(run(), 'fixtures', 'roles.txt'), 'utf8').trim().split('\n').map((l) => l.split(' ')).map((f) => [f[0] ?? '', { solana: f[1] ?? '', ownerHash: f[2] ?? '', viewing: f[3] ?? '', nullifier: f[4] ?? '' }]));
}

/** The seed of the run's test service: derived from the test master secret, which is no secret. */
export function serviceSeed(): Uint8Array {
  const master = unhex((readFileSync(join(run(), 'fixtures', 'master.txt'), 'utf8').trim().split(/\s+/)[0] ?? ''));
  return new Uint8Array(createHash('sha256').update(Buffer.from('GHOST V50A service identity')).update(master).digest());
}

const harness = (): string => readFileSync(join(run(), 'host', 'tests', 'signed_service.rs'), 'utf8');

/** The seeds of the run's test wallets, as its test source names them: 32 equal bytes each. */
export function walletSeeds(): Readonly<Record<string, Uint8Array>> {
  const list = /const ROLES:\[\(&str,u8\);\d+\]=\[(.*?)\];/s.exec(harness())?.[1] ?? '';
  return Object.fromEntries([...list.matchAll(/\("([a-z]+)",(\d+)\)/g)].map((m) => [m[1] ?? '', new Uint8Array(32).fill(Number(m[2]))]));
}

/** The markets of the run, as its test source names them. */
export function markets(): Readonly<Record<string, { readonly bps: number; readonly mint: Uint8Array; readonly name: string; readonly symbol: string; readonly link: string }>> {
  const list = /const MARKETS:.*?=\[(.*?)\];/s.exec(harness())?.[1] ?? '';
  return Object.fromEntries([...list.matchAll(/\("([a-z0-9]+)",(\d+),\[(\d+);32\],"([^"]*)","([^"]*)","([^"]*)"\)/g)].map((m) => [m[1] ?? '', { bps: Number(m[2]), mint: new Uint8Array(32).fill(Number(m[3])), name: m[4] ?? '', symbol: m[5] ?? '', link: m[6] ?? '' }]));
}

/** A number the run's test derives from a label and a count, as its test source does: for what a wallet would draw at random. */
export function fixtureBytes(label: string, n: bigint): Uint8Array {
  const count = Buffer.alloc(8);
  count.writeBigUInt64LE(n);
  const out = new Uint8Array(createHash('sha256').update(Buffer.from('GHOST V50A fixture')).update(Buffer.from(label)).update(count).digest());
  out[0] = 0;
  return out;
}

/** One exchange at a door of the run: what was sent and what came back. `status` 0: the caller got no answer. */
export interface Exchange {
  readonly copy: string;
  readonly method: string;
  readonly door: string;
  readonly body: string;
  /** What was sent was no question: the name the run gives it. */
  readonly notAQuestion?: string;
  readonly status: number;
  readonly answer: string;
}

/** Everything that was asked at the doors of the run's copies of the service, in order. */
export function exchanges(): Exchange[] {
  const out: Exchange[] = [];
  const folder = join(run(), 'evidence');
  for (const file of readdirSync(folder).filter((f) => /^door-[a-z]+\.txt$/.test(f)).sort()) {
    const copy = file.slice(5, -4);
    const asked = new Map<string, { method: string; door: string; body: string; notAQuestion?: string }>();
    for (const line of readFileSync(join(folder, file), 'utf8').split('\n')) {
      if (line.startsWith('@')) {
        asked.clear();
        continue;
      }
      const question = /^> (\d+) (GET|POST) (\/[a-z]+) (.*)$/.exec(line);
      const none = /^> (\d+) ! (\S+)/.exec(line);
      const answer = /^< (\d+) (?:(\d{3}) (.*)|-)$/.exec(line);
      if (question) asked.set(question[1] ?? '', { method: question[2] ?? '', door: question[3] ?? '', body: question[4] ?? '' });
      else if (none) asked.set(none[1] ?? '', { method: '', door: '', body: '', notAQuestion: none[2] ?? '' });
      else if (answer) {
        const q = asked.get(answer[1] ?? '');
        if (!q) throw new Error(`${file}: an answer without its question: ${line.slice(0, 60)}`);
        out.push({ copy, ...q, status: Number(answer[2] ?? 0), answer: answer[3] ?? '' });
        asked.delete(answer[1] ?? '');
      } else if (line !== '') throw new Error(`${file}: a line that is neither a question nor an answer: ${line.slice(0, 60)}`);
    }
  }
  return out;
}
