import { createReadRpc } from '../shared/src/ghost-markets/observe.js';
import { PreflightError, inspectEngine } from './engine-preflight.js';
import { rehearseEngine } from './engine-rehearse.js';

async function main() {
  const [command, ...args] = process.argv.slice(2);
  if (command === 'rehearse' && args.length <= 3) {
    console.log(JSON.stringify(await rehearseEngine(...args), null, 2));
    return;
  }
  if (command !== 'preflight' || args.length) throw new Error('Use engine:preflight or engine:rehearse -- [SYMBOL [feeBps [buySOL]]].');
  try {
    const endpoint = process.env.GHOST_MAINNET_RPC || 'https://api.mainnet-beta.solana.com';
    if (new URL(endpoint).protocol !== 'https:') throw new PreflightError('Use a trusted HTTPS endpoint.');
    const result = await inspectEngine(createReadRpc(endpoint));
    console.log(JSON.stringify(result, null, 2));
    if (result.blockers.length) process.exitCode = 2;
  } catch (error) {
    if (error instanceof PreflightError) throw error;
    throw new Error('Could not verify the finalized RPC response. Check the provider and account layouts.');
  }
}

main().catch((error: Error) => {
  console.error(error.message);
  process.exitCode = 1;
});
