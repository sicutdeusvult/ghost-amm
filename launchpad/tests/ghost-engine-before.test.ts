/**
 * What the engine let through before its revision 7: a token leaving its
 * ring, in the two ways the pool has for it, on a ledger.
 *
 * The engine's program of revision 6 handed every transaction of a wallet's
 * own notes to the pool as it was. Revision 7 refuses two kinds of them
 * (`tests/ghost-engine-exits.ts` says which, and builds them). This file
 * runs the two on a ledger that is the one of
 * `tests/ghost-engine-launch.test.ts` but for its engine: the program of
 * revision 6 stands where the run's stands. A token is launched from
 * nothing, a wallet buys, the service fills, and then the buyer
 *
 *   - pays half of what she bought to her own token account, in the open;
 *   - makes half of the rest a note of the pool's default ring, for another
 *     wallet, with nothing in the open.
 *
 * Each is stated and signed as a wallet would with the pool's SDK alone, and
 * its proof is asked for where `GHOST_ENGINE_PROVER` says the pool's prover
 * is. What comes of each is one of two things, and the file says which:
 *
 *   - it landed: the pool took it, and the token is where the way leads:
 *     in an ordinary token account, or in a note that the other wallet
 *     reads and that names no ring;
 *   - the prover made no proof of it: then nothing was sent, and what the
 *     prover said is kept. That the pool's circuits take such a transaction
 *     is then not shown here.
 *
 * Anything else fails the file: a proof that was made and a transaction
 * that the node or the ledger then did not take.
 *
 * It runs only where `GHOST_ENGINE_RUN` names the run,
 * `GHOST_ENGINE_BEFORE_LEDGER` a validator started anew from it with the
 * engine's program of revision 6 and a pool that lets anybody add a token,
 * `GHOST_ENGINE_SERVICE` the service's program, `GHOST_ENGINE_RELATION` and
 * `GHOST_ENGINE_REFUND` copies of the run's two relations,
 * `GHOST_ENGINE_BEFORE_HOME` a folder this test may fill, and
 * `GHOST_ENGINE_PROVER` the pool's prover. Where `GHOST_ENGINE_BEFORE_RECORD`
 * names a file, what came of each way is written to it: the transaction
 * and its slot, how much, and where it went; or what the prover said.
 */
import { appendFileSync } from 'node:fs';
import type { Address } from '@solana/kit';
import { afterAll, describe, expect, it } from 'vitest';
import { type EngineWallet, type Launched, reviewOrder, FlowError, buy, land, launch, paid } from '../shared/src/ghost-engine/flows.js';
import { SUPPLY } from '../shared/src/ghost-engine/profile.js';
import { type WayOut, noteOfTheDefaultRing, ownTokenAccount, poolTokenAccount, tokenInTheOpen } from './ghost-engine-exits.js';
import { RUN } from './ghost-engine-run.js';
import { STAND_IN_PROVER, type Stand, standUp } from './ghost-engine-stand.js';

const LEDGER: string | undefined = process.env['GHOST_ENGINE_BEFORE_LEDGER'] || undefined;
const SERVICE: string | undefined = process.env['GHOST_ENGINE_SERVICE'] || undefined;
const RELATION: string | undefined = process.env['GHOST_ENGINE_RELATION'] || undefined;
const REFUND: string | undefined = process.env['GHOST_ENGINE_REFUND'] || undefined;
const HOME: string | undefined = process.env['GHOST_ENGINE_BEFORE_HOME'] || undefined;
const PROVER: string | undefined = process.env['GHOST_ENGINE_PROVER'] || undefined;
const RECORD: string | undefined = process.env['GHOST_ENGINE_BEFORE_RECORD'] || undefined;
const ALL = Boolean(RUN && LEDGER && SERVICE && RELATION && REFUND && HOME && PROVER);
const NOT_ALL = 'the run, a validator started from it with the engine\'s program of revision 6, the service built from the run, a copy of each of its two relations, a folder for the service and the pool\'s prover are not all named';

const amountOf = (tokenAccount: Uint8Array | undefined): bigint => (tokenAccount && tokenAccount.length === 165 ? new DataView(tokenAccount.buffer, tokenAccount.byteOffset).getBigUint64(64, true) : -1n);
const told = (error: unknown): string => (error instanceof FlowError ? `${error.code} at ${error.step}: ${error.message} What was said: ${error.said || 'nothing more'}` : String(error));
const oneLine = (text: string): string => text.replace(/\s+/g, ' ').slice(0, 600);

describe.skipIf(!ALL)('what the engine let through before its revision 7: a token leaving its ring, on a ledger', () => {
  let stand: Stand | undefined;
  let launched: Launched | undefined;
  /** The slot the purchase landed in: nothing paid the buyer before it. */
  let since = 0n;
  /** The buyer's own transactions, which she has to name to read her notes. */
  const own: string[] = [];
  /** How much of the token has left the pool's account. */
  let outOfThePool = 0n;
  const came = { landed: 0, notProved: 0 };
  const said: string[] = [];
  let reached = 0;
  const cameAfter = (step: number): Stand => {
    expect(reached, 'an earlier step of this file did not get through').toBe(step);
    if (!stand) throw new Error('the stand is not up');
    return stand;
  };
  /** The buyer's notes, and the one of the token she can spend: unspent, in the engine's ring. */
  const holds = async (s: Stand, wallet: EngineWallet, mint: Address) => {
    const read = await paid(wallet, s.ledger, s.config, mint, { sinceSlot: since, own });
    return { read, note: read.notes.find((one) => one.asset === mint && !one.spent && one.ring === s.program) };
  };
  /**
   * Hands a way out to the node as a wallet would. With a proof, it has to land. Without one nothing is sent:
   * what the prover said is kept, and the caller is told that nothing came of it.
   */
  const taken = async (s: Stand, name: string, wallet: EngineWallet, way: WayOut): Promise<{ readonly signature: string; readonly slot: bigint } | undefined> => {
    if (!way.proved) {
      came.notProved += 1;
      said.push(`${name}: ${oneLine(way.said)}`);
      if (RECORD) appendFileSync(RECORD, `${name}\tnot proved\t${oneLine(way.said)}\n`);
      return undefined;
    }
    const done = await land(wallet, s.ledger, 'exit', way.instructions, 400_000, {}).catch((error: unknown) => {
      throw new Error(`${name}: its proof was made, and it did not get through on the engine of revision 6: ${told(error)}`);
    });
    own.push(done.signature);
    came.landed += 1;
    return done;
  };
  afterAll(async () => {
    await stand?.stop();
  });

  it('stands on a ledger whose engine is the program of revision 6, with the service beside it and this site in front', async () => {
    expect(reached).toBe(0);
    stand = await standUp({ run: RUN ?? '', ledger: LEDGER ?? '', service: SERVICE ?? '', relation: RELATION ?? '', refund: REFUND ?? '', home: HOME ?? '', stepSlots: 8, digits: 3, prover: PROVER });
    const status = await stand.operator.status();
    expect([status.markets, status.open, status.orders]).toEqual([0n, 0n, 0n]);
    reached = 1;
  }, 300_000);

  it('launches a token and fills a purchase, as on the ledger of the launch: the buyer holds a note of the token in the engine\'s ring, and every unit of the token is in the pool\'s account', async () => {
    const s = cameAfter(1);
    launched = await launch(s.wallet('alice', 'own'), s.ledger, s.site, s.config, { name: 'Before', symbol: 'BEFORE', link: '', bps: 400 }, {});
    const bob = s.wallet('bob', 'own');
    const bought = await buy(bob, s.ledger, s.site, s.config, launched.mint, 2_000_000_000n, { approved: reviewOrder(launched.mint, 'buy', 2_000_000_000n, await s.site.quote(launched.mint, 'buy', 2_000_000_000n), await s.ledger.slot(), 300, 750n) });
    since = bought.slot;
    expect(await s.operator.work(), 'what the service said of its turn').toMatch(/(^| )delivered=fill-/);
    const { read, note } = await holds(s, bob, launched.mint);
    expect(read.notes.map((one) => [one.asset, one.spent, one.ring])).toEqual([[launched.mint, false, s.program]]);
    expect(note?.amount).toBe(read.tokens);
    expect([amountOf(await s.data(await poolTokenAccount(launched.mint))), await s.data(ownTokenAccount(bob.address, launched.mint))]).toEqual([SUPPLY, undefined]);
    reached = 2;
  }, 600_000);

  it('in the open: half of what she bought is paid to her own token account, by one transaction of her own note', async () => {
    const s = cameAfter(2);
    if (!launched) return;
    const bob = s.wallet('bob', 'own');
    const { read, note } = await holds(s, bob, launched.mint);
    if (!note) throw new Error('the buyer holds no note of the token');
    const amount = note.amount / 2n;
    const vault = await poolTokenAccount(launched.mint);
    const hers = ownTokenAccount(bob.address, launched.mint);
    const way = await tokenInTheOpen({ wallet: bob, program: s.program, note, number: read.number, amount, proofs: s.spend().proofs });
    const done = await taken(s, 'in_the_open', bob, way);
    if (done) {
      // The token is hers on the ledger, as any token is anybody's: the pool's account holds that much less.
      outOfThePool = amount;
      expect([amountOf(await s.data(hers)), amountOf(await s.data(vault))]).toEqual([amount, SUPPLY - amount]);
      const after = await holds(s, bob, launched.mint);
      expect(after.read.notes.map((one) => [one.amount, one.spent])).toEqual([[note.amount, true], [note.amount - amount, false]]);
      if (RECORD) appendFileSync(RECORD, `in_the_open\tlanded\t${done.signature}\t${done.slot}\t${amount}\t${hers}\t${vault}\n`);
    } else {
      expect([amountOf(await s.data(vault)), await s.data(hers)]).toEqual([SUPPLY, undefined]);
    }
    reached = 3;
  }, 600_000);

  it('without anything in the open: half of what she has left becomes a note of the pool\'s default ring, for another wallet, which reads it', async () => {
    const s = cameAfter(3);
    if (!launched) return;
    const bob = s.wallet('bob', 'own');
    const other = s.wallet('carol', 'own');
    const { read, note } = await holds(s, bob, launched.mint);
    if (!note) throw new Error('the buyer holds no note of the token');
    const amount = note.amount / 2n;
    const vault = await poolTokenAccount(launched.mint);
    const before = await paid(other, s.ledger, s.config, launched.mint, { sinceSlot: since, own });
    expect(before.notes.length).toBe(0);
    const way = await noteOfTheDefaultRing({ wallet: bob, program: s.program, note, number: read.number, amount, proofs: s.spend().proofs }, other.shielded);
    const done = await taken(s, 'to_the_default_ring', bob, way);
    if (done) {
      // Nothing moved in the open: the pool's account holds what it held. The note is the other wallet's now, and
      // names no ring: the engine's program has no say in what becomes of it.
      expect(amountOf(await s.data(vault))).toBe(SUPPLY - outOfThePool);
      const hers = await paid(other, s.ledger, s.config, launched.mint, { sinceSlot: since, own });
      expect(hers.notes.map((one) => [one.asset, one.amount, one.spent, one.ring, one.signature])).toEqual([[launched.mint, amount, false, undefined, done.signature]]);
      const after = await holds(s, bob, launched.mint);
      expect(after.note?.amount).toBe(note.amount - amount);
      if (RECORD) appendFileSync(RECORD, `to_the_default_ring\tlanded\t${done.signature}\t${done.slot}\t${amount}\t${hers.notes[0]?.leaf ?? ''}\t${vault}\n`);
    } else {
      const hers = await paid(other, s.ledger, s.config, launched.mint, { sinceSlot: since, own });
      expect(hers.notes.length).toBe(0);
    }
    expect(came.landed + came.notProved).toBe(2);
    console.log(`before: on a ledger whose engine is the program of revision 6, ${came.landed} of the 2 ways a token could leave the engine's ring landed${came.landed ? ` (${PROVER === STAND_IN_PROVER ? 'no prover made a proof: the pool of this ledger takes the hash of the statement in place of one' : `each with a proof made by the pool's prover at ${PROVER}`})` : ''}${outOfThePool ? `; in the open, ${outOfThePool} base units were paid from the pool's account to the buyer's own token account` : ''}${done ? `; with nothing in the open, ${amount} base units became a note of the pool's default ring that another wallet reads` : ''}; of ${came.notProved} the prover made no proof, and nothing of it was sent${said.length ? `: ${said.join(' || ')}` : ''}`);
    reached = 4;
  }, 600_000);
});

if (!ALL) describe('what the engine let through before its revision 7: a token leaving its ring, on a ledger', () => {
  it.skip(NOT_ALL, () => {});
});
