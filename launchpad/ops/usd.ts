/**
 * `npm run usd:check` — asks the node this site uses what a SOL costs, the
 * way the server asks for its pages.
 *
 * The pages show volumes and market values in dollars at the price the
 * server hands out at `/api/usd` (`server/src/usd.ts`). The server reads it
 * from the node named by `HELIUS_API_KEY`: one `getAsset` of wrapped SOL,
 * with its price as a token. This command asks the same question once, from
 * this computer, and prints the answer.
 *
 * It sends nothing but that question, reads no wallet and needs no key but
 * the node's. It prints the price and never the node's address, which
 * carries the key.
 *
 * It ends with a failure where the node gives no price. The site then shows
 * every figure in SOL, as it did before: nothing else depends on the price.
 */
import { askSolPrice } from '../server/src/usd.js';
import { fail, heading, line, loadEnv } from './lib.js';

const env = loadEnv();
heading('The price of SOL, as the pages of this site are given it');
if (!env.heliusRpcUrl) fail('No node is named (HELIUS_API_KEY is not set): the server hands out no price, and the pages show SOL.');
const price = await askSolPrice(env.heliusRpcUrl);
if (price === null) {
  fail('The node gave no price for wrapped SOL in USDC (getAsset with showFungible). The pages will show SOL until it does. Whether the plan of this key includes the token prices of the DAS API is for Helius to say.');
}
line('one SOL', `${price} USDC, as the node says now`);
line('on the pages', 'kept a minute, never shown older than a quarter of an hour, and by the node\'s own account up to ten minutes old');
console.log('\nFigures in dollars are what SOL figures are worth at this price. Nothing a visitor pays or is paid is worked out from it.');
