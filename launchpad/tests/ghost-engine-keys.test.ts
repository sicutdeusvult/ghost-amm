/**
 * The keys of the engine, on a ledger: a proof made under other keys than
 * the ones inside the engine's program is refused.
 *
 * The program checks two kinds of proof, each with a key that is part of
 * its build. The service makes those proofs, with the keys that belong to
 * them. Here the two do not belong together: the program on this ledger
 * holds one pair of keys, and the service of this file proves with another.
 * A token is launched by the flow a page runs
 * (`shared/src/ghost-engine/flows.ts`). Its first two transactions carry no
 * proof, and land. The third opens the market: it carries a proof of the
 * market's first state, made by the service. The node tries a transaction
 * before it sends it on, and the program fails this one with its error for
 * a proof of a market that does not verify; nothing is sent, and the market
 * stays closed.
 *
 * That is what a setup changes. With the keys of a seeded setup inside the
 * program, anybody can make a proof it takes; with the keys of a setup made
 * in parts inside it, a proof under the seeded keys is this file's proof.
 *
 * It runs only where `GHOST_ENGINE_RUN` names the run,
 * `GHOST_ENGINE_KEYS_LEDGER` a validator started anew from it whose pool
 * lets anybody add a token, `GHOST_ENGINE_SERVICE` the service's program,
 * `GHOST_ENGINE_OTHER_RELATION` and `GHOST_ENGINE_OTHER_REFUND` copies of
 * the two relations with keys the program on that ledger does NOT hold,
 * `GHOST_ENGINE_KEYS_HOME` a folder this test may fill, and
 * `GHOST_ENGINE_PROVER` the pool's prover. Where `GHOST_ENGINE_KEYS_RECORD`
 * names a file, the two transactions that landed are written to it; and
 * where `GHOST_ENGINE_KEYS_REFUSED` names one, what was refused: the step,
 * the program's error, and what the node said.
 */
import { appendFileSync } from 'node:fs';
import { afterAll, describe, expect, it } from 'vitest';
import { FlowError, launch } from '../shared/src/ghost-engine/flows.js';
import { anybodyMayAddATokenToThePool, poolConfigAddress } from '../shared/src/ghost-engine/mint.js';
import { asTheNodeWritesIt } from './ghost-engine-exits.js';
import { listedOn } from './ghost-engine-listed.js';
import { RUN } from './ghost-engine-run.js';
import { type Stand, standUp } from './ghost-engine-stand.js';

const LEDGER: string | undefined = process.env['GHOST_ENGINE_KEYS_LEDGER'] || undefined;
const SERVICE: string | undefined = process.env['GHOST_ENGINE_SERVICE'] || undefined;
const RELATION: string | undefined = process.env['GHOST_ENGINE_OTHER_RELATION'] || undefined;
const REFUND: string | undefined = process.env['GHOST_ENGINE_OTHER_REFUND'] || undefined;
const HOME: string | undefined = process.env['GHOST_ENGINE_KEYS_HOME'] || undefined;
const PROVER: string | undefined = process.env['GHOST_ENGINE_PROVER'] || undefined;
const REFUSED: string | undefined = process.env['GHOST_ENGINE_KEYS_REFUSED'] || undefined;
const ALL = Boolean(RUN && LEDGER && SERVICE && RELATION && REFUND && HOME && PROVER);
const NOT_ALL = 'the run, a validator started from it whose pool lets anybody add a token, the service built from it, a copy of each of the two relations with other keys than the program holds, a folder for the service and the pool\'s prover are not all named';

/** The program's error for a proof of the market relation that does not verify under the key it holds. */
const MARKET_PROOF_REFUSED = 7435;

describe.skipIf(!ALL)('the keys of the engine, on a ledger', () => {
  let stand: Stand | undefined;
  let reached = 0;
  const cameAfter = (step: number): Stand => {
    expect(reached, 'an earlier step of this file did not get through').toBe(step);
    if (!stand) throw new Error('the stand is not up');
    return stand;
  };
  afterAll(async () => {
    await stand?.stop();
  });

  it('stands on a ledger whose pool lets anybody add a token, with a service that proves under other keys than the program holds', async () => {
    expect(reached).toBe(0);
    stand = await standUp({ run: RUN ?? '', ledger: LEDGER ?? '', service: SERVICE ?? '', relation: RELATION ?? '', refund: REFUND ?? '', home: HOME ?? '', stepSlots: 8, digits: 3, record: process.env['GHOST_ENGINE_KEYS_RECORD'] || undefined, prover: PROVER });
    const config = await stand.data(await poolConfigAddress());
    expect(config && anybodyMayAddATokenToThePool(config)).toBe(true);
    const status = await stand.operator.status();
    expect([status.markets, status.open, status.orders]).toEqual([0n, 0n, 0n]);
    reached = 1;
  }, 300_000);

  it('launches a token up to its last step: the token and the market land, and the opening, whose proof was made under the other keys, is refused by the program before anything is sent', async () => {
    const s = cameAfter(1);
    const told: string[] = [];
    const signatures = new Map<string, string>();
    let refused: FlowError | undefined;
    await launch(s.wallet('alice', 'own'), s.ledger, s.site, s.config, { name: 'Other Keys', symbol: 'OTHER', link: '', bps: 300 }, {
      progress: (step, state, signature) => {
        told.push(`${step} ${state}`);
        if (signature) signatures.set(step, signature);
      },
    }).then(
      () => {
        throw new Error('the launch got through: the program took a proof made under keys it does not hold');
      },
      (error: unknown) => {
        if (!(error instanceof FlowError)) throw error;
        refused = error;
      },
    );
    // The flow came as far as the opening, and no further: that step began and was never done.
    expect(told).toEqual(['token begun', 'token done', 'market begun', 'market done', 'address begun', 'address done', 'opening begun']);
    if (!refused) throw new Error('nothing was refused');
    // The node did not take the transaction, and what it said names the program's error for such a proof.
    expect([refused.code, refused.step]).toEqual(['NOT_SENT', 'opening']);
    expect(refused.said).toContain(asTheNodeWritesIt(MARKET_PROOF_REFUSED));
    // The two transactions before it are on the ledger, confirmed and not failed; there is no third. (The stand
    // sent two before them, which every ledger of these tests begins with: the ring's registration and its activation.)
    await s.seen('token', signatures.get('token') ?? '');
    await s.seen('market', signatures.get('market') ?? '');
    expect([signatures.size, s.sent()]).toEqual([2, 4]);
    // The service read of the market, and it is not open: nobody can trade in it.
    const status = await s.operator.status();
    expect([status.markets, status.open, status.orders]).toEqual([1n, 0n, 0n]);
    if (REFUSED) appendFileSync(REFUSED, `opening\t${MARKET_PROOF_REFUSED}\t${refused.said.replace(/[\t\r\n]+/g, ' ')}\n`);
    console.log(`keys: the program on this ledger holds other keys than the service proves with. Of a launch, ${signatures.size} transactions were confirmed on the local validator, the token's and the market's, which carry no proof; the opening, which carries a proof of the market's first state, was not sent: the node tried it, and the program failed it with its error ${MARKET_PROOF_REFUSED} (${asTheNodeWritesIt(MARKET_PROOF_REFUSED)}). The service knows the market, and it is not open`);
    reached = 2;
  }, 600_000);

  it('is listed by this site as what it is: a market its creator made, and not open', async () => {
    const s = cameAfter(2);
    const list = await listedOn(s);
    expect(list.markets.map((row) => [row.name, row.symbol, row.link, row.feeBps, row.state, row.creator, row.opened, row.graduated])).toEqual([['Other Keys', 'OTHER', '', 300, 'created', s.wallet('alice', 'own').address, null, null]]);
    reached = 3;
  }, 60_000);
});

if (!ALL) describe('the keys of the engine, on a ledger', () => {
  it.skip(NOT_ALL, () => {});
});
