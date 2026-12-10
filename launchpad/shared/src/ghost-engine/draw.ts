/**
 * What a wallet draws at random when it makes an order or creates a market.
 *
 * Each value is used once. The blinding of a note is what hides its owner:
 * whoever knows it and the owner can find the note. The others tell two
 * deposits apart and key the encryption of what a deposit carries.
 *
 * Every 32 bytes drawn here begin with a zero byte, so that they are numbers
 * the pool's circuits can take whatever they are used for. The randomness is
 * the platform's own (`crypto.getRandomValues`), in a browser and on a server.
 */
import type { CreationNote } from './order.js';

const random = (bytes: number): Uint8Array => {
  const out = new Uint8Array(bytes);
  globalThis.crypto.getRandomValues(out);
  return out;
};

/** 32 bytes, the first of them zero. */
export function drawElement(): Uint8Array {
  const out = random(32);
  out[0] = 0;
  return out;
}

/** The blinding of a note. */
export const drawBlinding = drawElement;
/** What a note is found by. Nothing reads it. */
export const drawViewTag = drawElement;

/** Sixteen bytes for the encryption of what a deposit carries. */
export function drawSalt(): Uint8Array {
  return random(16);
}

/** A number that tells an order from another with the same terms. */
export function drawNonce(): bigint {
  return new DataView(random(8).buffer).getBigUint64(0, true);
}

/** What a creator draws for one of the two notes her market is created for. */
export function drawCreationNote(): CreationNote {
  return { blinding: drawBlinding(), context: drawElement(), salt: drawSalt(), viewTag: drawViewTag() };
}

/**
 * The seed of a launch's mint: 32 digits and small letters. The mint's
 * address is made from its creator's address and this, so two launches of
 * one creator are two mints.
 */
export function drawMintSeed(): string {
  return Array.from(random(16), (b) => b.toString(16).padStart(2, '0')).join('');
}
