/**
 * The two ways a token could leave the engine's ring, on paper: this
 * repository's reading of an instruction for the engine's door for a
 * wallet's own notes (`atTheDoor` in `tests/ghost-engine-exits.ts`), held
 * against a run of the engine.
 *
 * The run of the engine gate V62A sent eight changed copies of two of its
 * orders through that door, each before its order: three with a public
 * transfer of a token, three with an output marked as a note of the pool's
 * default ring, one with a public transfer of a lamport, and one whose
 * output only looks marked. The program of revision 7 refused the first six
 * and handed the last two to the pool. Read here, from the bytes the run
 * kept, each copy gets what the run says it got; and none of the orders the
 * run made of notes is one the program refuses.
 */
import { describe, expect, it } from 'vitest';
import { NOTE_OF_THE_DEFAULT_RING, TOKEN_IN_THE_OPEN, atTheDoor } from './ghost-engine-exits.js';
import { NO_RUN, RUN, instructionData, refusals, refusedInstructionData, script } from './ghost-engine-run.js';

/** The error of the pool for a proof that does not prove what the transaction says. */
const NOT_PROVED = 7008;

describe.skipIf(!RUN)('the door for a wallet\'s own notes, against a run of the engine', () => {
  it('reads each of the eight changed copies of the run as the engine\'s program did: six it refused, for a token in the open or for a note of the pool\'s default ring, and two it handed to the pool', () => {
    const changed = script().filter((line) => line.kind === 'changed');
    expect(changed.map((line) => [line.detail['of'], line.detail['what']])).toEqual([
      ['t300_pool_sell_bob', 'tokens_out'], ['t300_pool_sell_bob', 'tokens_in'], ['t300_pool_sell_bob', 'lamports_and_tokens_out'], ['t300_pool_sell_bob', 'marked'], ['t300_pool_sell_bob', 'lamports_out'], ['t300_pool_sell_bob', 'no_mark'],
      ['t300_pool_buy_carol', 'first_marked'], ['t300_pool_buy_carol', 'second_marked'],
    ]);
    const failed = refusals();
    const read = changed.map((line) => {
      const door = atTheDoor(refusedInstructionData(line.name));
      if (!door) throw new Error(`${line.name}: not an instruction for the door of a wallet's own notes`);
      // What the run says came of it: it failed on the ledger, with the error of the engine's program or with the pool's.
      const ended = failed.filter((one) => one.name === line.name);
      expect([line.said, ended.length, ended[0]?.signer], line.name).toEqual(['refused', 1, 'relayer']);
      return { name: line.name, what: line.detail['what'], door, ended: Number(/^Err\(Custom\((\d+)\)\)$/.exec(ended[0]?.error ?? '')?.[1] ?? -1) };
    });
    // What the program refuses, it refuses with its own error; what it hands on, the pool failed: the proof a copy carries is its order's.
    for (const one of read) expect(one.ended, one.name).toBe(one.door.refusedWith ?? NOT_PROVED);
    expect(read.map((one) => one.door.refusedWith)).toEqual([TOKEN_IN_THE_OPEN, TOKEN_IN_THE_OPEN, TOKEN_IN_THE_OPEN, NOTE_OF_THE_DEFAULT_RING, null, null, NOTE_OF_THE_DEFAULT_RING, NOTE_OF_THE_DEFAULT_RING]);
    // What was changed in each, read from its bytes.
    const by = Object.fromEntries(read.map((one) => [one.what, one.door]));
    expect(by['tokens_out']?.inTheOpen).toEqual([{ token: true, deposit: false, amount: 1n }]);
    expect(by['tokens_in']?.inTheOpen).toEqual([{ token: true, deposit: true, amount: 1n }]);
    expect(by['lamports_and_tokens_out']?.inTheOpen).toEqual([{ token: false, deposit: false, amount: 1n }, { token: true, deposit: false, amount: 1n }]);
    expect(by['lamports_out']?.inTheOpen).toEqual([{ token: false, deposit: false, amount: 1n }]);
    expect(by['marked']?.outputs).toEqual([{ scheme: 3, ofTheDefaultRing: true }]);
    expect(by['first_marked']?.outputs).toEqual([{ scheme: 3, ofTheDefaultRing: true }, { scheme: 4, ofTheDefaultRing: false }]);
    expect(by['second_marked']?.outputs).toEqual([{ scheme: 4, ofTheDefaultRing: false }, { scheme: 3, ofTheDefaultRing: true }]);
    // The scheme byte of the pool's own ring under a length that does not fit is no mark: the pool does not take it for one.
    expect(by['no_mark']?.outputs).toEqual([{ scheme: 3, ofTheDefaultRing: false }]);
    console.log(`exits: ${read.length} changed copies of the run read here as the engine's program of revision 7 reads them: ${read.filter((one) => one.door.refusedWith === TOKEN_IN_THE_OPEN).length} name a public transfer of a token (${TOKEN_IN_THE_OPEN}), ${read.filter((one) => one.door.refusedWith === NOTE_OF_THE_DEFAULT_RING).length} have an output written as a note of the pool's default ring (${NOTE_OF_THE_DEFAULT_RING}), and ${read.filter((one) => one.door.refusedWith === null).length} have neither and went on to the pool, which failed them (${NOT_PROVED}): each ended in the run as it is read here`);
  });

  it('finds nothing the program refuses in the eight orders the run made of notes: no public transfer of a token, and every output under the scheme of a ring', () => {
    const made = script().filter((line) => line.kind === 'hidden');
    expect(made.length).toBe(8);
    for (const line of made) {
      const door = atTheDoor(instructionData(line.name));
      expect(door?.refusedWith, line.name).toBeNull();
      expect(door?.inTheOpen, line.name).toEqual([]);
      expect(door?.outputs.every((output) => output.scheme === 4 && !output.ofTheDefaultRing), line.name).toBe(true);
    }
  });

  it('reads nothing where the bytes are not such an instruction: another door, another instruction of the pool, or bytes that end too soon', () => {
    const order = instructionData(script().find((line) => line.kind === 'hidden')?.name ?? '');
    expect(atTheDoor(order)).not.toBeNull();
    expect(atTheDoor(Uint8Array.of(2, ...order.subarray(1)))).toBeNull();
    expect(atTheDoor(Uint8Array.of(3, 18, ...order.subarray(2)))).toBeNull();
    expect(atTheDoor(order.subarray(0, 70))).toBeNull();
    expect(atTheDoor(new Uint8Array(0))).toBeNull();
  });
});

if (!RUN) describe('the door for a wallet\'s own notes, against a run of the engine', () => {
  it.skip(NO_RUN, () => {});
});
