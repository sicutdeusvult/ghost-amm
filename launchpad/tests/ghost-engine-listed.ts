/**
 * The list of the engine's markets on the ledger of a stand: asked of this
 * site as a page asks it, and held, row by row, against the account of each
 * market as the ledger has it.
 *
 * Where `GHOST_ENGINE_LIST_RECORD` names a file, what the site handed out is
 * written to it as it came: a gate can then ask the ledger itself and hold
 * the two against one another.
 */
import { writeFileSync } from 'node:fs';
import type { Address } from '@solana/kit';
import { expect } from 'vitest';
import { type ListedAnswer, listedAnswer, readMarketAccount } from '../shared/src/ghost-engine/markets.js';
import { feeWords, listMarkets } from '../web/src/ghost-engine-markets.js';
import type { Stand } from './ghost-engine-stand.js';

export async function listedOn(stand: Stand): Promise<ListedAnswer> {
  const list = await listMarkets(fetch, stand.url);
  expect(list.markets.length).toBe(list.count);
  expect(BigInt(list.slot)).toBeLessThanOrEqual(await stand.ledger.slot());
  for (const row of list.markets) {
    const data = await stand.data(row.account as Address);
    const read = await readMarketAccount(stand.program, row.account as Address, data ?? new Uint8Array());
    expect(read.listed, `${row.symbol}: ${read.listed ? '' : read.why}`).toBe(true);
    // A row says what the account says, and nothing of how often the market changed.
    if (read.listed) expect(listedAnswer({ slot: 0n, markets: [read.market], refused: [], count: 1, more: false }).markets[0], row.symbol).toEqual(row);
  }
  const created = list.markets.map((row) => BigInt(row.created));
  expect(created, 'newest first').toEqual([...created].sort((a, b) => (a > b ? -1 : a < b ? 1 : 0)));
  const record = process.env['GHOST_ENGINE_LIST_RECORD'];
  if (record) writeFileSync(record, `${JSON.stringify(list)}\n`);
  const words = { created: 'created and not open', curve: 'on its curve', pool: 'a pool' } as const;
  console.log(`list: this site lists ${list.count === 1 ? 'the one market' : `the ${list.count} markets`} of the program on this ledger, read from the ledger without the service, newest first: ${list.markets.map((row) => `${row.symbol} (${feeWords(row.feeBps)}, ${words[row.state]})`).join(', ')}. Each row is what the account of its market says.`);
  return list;
}
