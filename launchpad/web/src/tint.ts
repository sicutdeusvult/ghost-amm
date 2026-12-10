/**
 * The tint of the interface: which one colour the monochrome is drawn in.
 *
 * It is a preference of this browser and nothing else. It is kept in the
 * browser's own storage, it is never sent anywhere, and a browser that keeps
 * nothing shows the first tint. The colours themselves are in orbit.css,
 * under `[data-tint]`; this file only knows the names.
 *
 * `tint-boot.js` reads the same key before the page is first drawn, so a
 * visitor who chose a tint never sees a flash of another. It cannot import
 * this file (it has to run before any module does), so it carries its own
 * copy of the names; tests/orbit.test.ts holds the two together.
 */

export const TINTS = ['white', 'ice', 'amber'] as const;

export type Tint = (typeof TINTS)[number];

/** What a page shows until a visitor picks another. */
export const DEFAULT_TINT: Tint = 'white';

export const TINT_KEY = 'pcf.tint';

/** The colour of the page itself under each tint: what a phone's browser paints its own bars in. */
export const TINT_PAGE: Readonly<Record<Tint, string>> = {
  white: '#050506',
  ice: '#04070a',
  amber: '#070503',
};

/** What was kept, when it names a tint; the default for anything else. */
export function readTint(stored: string | null | undefined): Tint {
  return (TINTS as readonly string[]).includes(stored ?? '') ? (stored as Tint) : DEFAULT_TINT;
}
