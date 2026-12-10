/**
 * This site's own ring, for the Rings page: which program it is and where
 * its registration sits (`/api/ghost-engine/ring`), and what the card of it
 * says. Nothing here touches a page, so all of it can be tested.
 */

export interface OwnRing {
  /** The address of the GHOST engine's program. */
  readonly program: string;
  /** The address its registration with the shielded pool sits at. */
  readonly ring: string;
}

const ADDRESS = /^[1-9A-HJ-NP-Za-km-z]{32,44}$/;

/** Reads the site's answer. Null unless it is two addresses, and not the same one twice. */
export function readOwnRing(answer: unknown): OwnRing | null {
  if (typeof answer !== 'object' || answer === null) return null;
  const { program, ring } = answer as { program?: unknown; ring?: unknown };
  if (typeof program !== 'string' || typeof ring !== 'string' || !ADDRESS.test(program) || !ADDRESS.test(ring) || program === ring) return null;
  return { program, ring };
}

/** Asks this site which ring is its own. Null where it has none, or did not say. Never throws. */
export async function askOwnRing(send: typeof fetch = (input, init) => fetch(input, init), baseUrl = '/api/ghost-engine'): Promise<OwnRing | null> {
  try {
    const response = await send(`${baseUrl.replace(/\/+$/, '')}/ring`, { headers: { accept: 'application/json' }, credentials: 'omit' });
    if (!response.ok) return null;
    return readOwnRing(await response.json());
  } catch {
    return null;
  }
}

/** What a ring is, in the three things that happen in it. The drawing on the card lights them one after the other. */
export const RING_STEPS: readonly string[] = Object.freeze([
  'A deposit is public: SOL goes into the shielded pool and becomes a note.',
  'An order is a note marked for this ring. Its limit, its last slot and the address it pays are not public.',
  'Only the engine\'s program moves the notes of its ring, by its rules. A market\'s price moves in steps and is shown rounded.',
]);

/** What stands over the three steps. */
export const RING_LEAD =
  'A ring is a program\'s own part of the shielded pool. What is marked for this ring can be moved only by the GHOST engine\'s program: that is how an order waits in the pool without an order book anybody can read.';

/** What stands under them. */
export const RING_FOOT = 'Confidential, not anonymous: deposits and withdrawals are public, and so is every change of a market. The engine has not been audited.';

/** How many other rings the register holds, in words, for the line under the card. Empty where there are none. */
export function otherRingsWords(others: number): string {
  if (!Number.isFinite(others) || others <= 0) return '';
  const count = Math.floor(others);
  return count === 1 ? 'One other ring is registered on Solana mainnet. This page shows this site\'s.' : `${count.toLocaleString('en-US')} other rings are registered on Solana mainnet. This page shows this site's.`;
}
