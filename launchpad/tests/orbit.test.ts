/**
 * Orbit, the look of the pages: what its drawings are worked out from, and the
 * few rules the stylesheets are held to. Nothing here needs a browser. How the
 * pages look in one is checked by hand and recorded in ORBIT-UI-UPGRADE.md.
 */

import { readFileSync, readdirSync } from 'node:fs';
import { describe, expect, it } from 'vitest';

import { icon } from '../web/src/icons.js';
import {
  DIAL_INNER,
  DIAL_OUTER,
  DIAL_SIZE,
  DOT_MAX,
  DOT_MIN,
  LABEL_LIMIT,
  LETTER,
  LETTER_SMALL,
  NEAR_FROM,
  SCOPE_CENTRE,
  SCOPE_LIMIT,
  SCOPE_RINGS,
  type ScopeToken,
  TAG_INNER,
  TAG_OUTER,
  addressAngle,
  arcBetween,
  arcShare,
  dialTrace,
  dotSize,
  percentText,
  placeDots,
  polar,
  ringOf,
  spreadAngles,
  tagRoom,
  trendOf,
} from '../web/src/scope.js';
import { FEE_TIERS } from '../shared/src/tiers.js';
import { DEFAULT_TINT, TINTS, TINT_KEY, TINT_PAGE, readTint } from '../web/src/tint.js';

const read = (path: string): string => readFileSync(new URL(path, import.meta.url), 'utf8');

const NOW = Date.UTC(2026, 11, 4, 12);
const HOUR = 3_600_000;
const BASE58 = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz';

/** An address-like string from a number: the same number always gives the same one. */
function mint(seed: number): string {
  let state = (seed + 1) * 2654435761;
  let out = '';
  for (let index = 0; index < 44; index += 1) {
    state = (Math.imul(state ^ (state >>> 15), 2246822519) + 3266489917) >>> 0;
    out += BASE58[state % 58];
  }
  return out;
}

function token(seed: number, over: Partial<ScopeToken> = {}): ScopeToken {
  return { mint: mint(seed), symbol: `T${seed}`, stage: 'curve', progress: 0.3, createdAt: NOW - 40 * 24 * HOUR, change24h: 0.1, ...over };
}

/** A page of the market as the server might send it: every ring has tokens, tickers of every length. */
function market(count: number): ScopeToken[] {
  const symbols = ['A', 'OTTER', 'STATIC', 'MIRAGEMIRA', 'HALO', 'PMOON', 'LNTRN'];
  return Array.from({ length: count }, (_, index) =>
    token(index, {
      symbol: symbols[index % symbols.length] as string,
      stage: index % 6 === 0 ? 'graduated' : index % 11 === 5 ? 'migrating' : 'curve',
      progress: index % 6 === 3 ? 0.9 : 0.1 + ((index * 7) % 60) / 100,
      createdAt: index % 6 === 4 ? NOW - 3 * HOUR : NOW - (10 + index) * 24 * HOUR,
      change24h: index % 3 === 0 ? 0.2 : index % 3 === 1 ? -0.1 : null,
    }),
  );
}

describe('which ring a token stands on', () => {
  it('goes by how far along it is: new at the rim, graduated at the centre', () => {
    expect(SCOPE_RINGS.map((ring) => ring.id)).toEqual(['new', 'curve', 'near', 'graduated']);
    // Outermost first, each ring inside the one before it.
    const radii = SCOPE_RINGS.map((ring) => ring.radius);
    expect([...radii].sort((a, b) => b - a)).toEqual(radii);
    expect(ringOf(token(1, { createdAt: NOW - 2 * HOUR }), NOW)).toBe('new');
    expect(ringOf(token(1, { createdAt: NOW - 25 * HOUR }), NOW)).toBe('curve');
    expect(ringOf(token(1, { progress: NEAR_FROM }), NOW)).toBe('near');
    expect(ringOf(token(1, { stage: 'graduated', progress: 1 }), NOW)).toBe('graduated');
    expect(ringOf(token(1, { stage: 'migrating', progress: 1 }), NOW)).toBe('graduated');
  });

  it('counts a curve that is nearly full as that, however new it is', () => {
    expect(ringOf(token(1, { progress: 0.93, createdAt: NOW - HOUR }), NOW)).toBe('near');
    expect(ringOf(token(1, { progress: NEAR_FROM - 0.0001, createdAt: NOW - HOUR }), NOW)).toBe('new');
  });

  it('says in a sentence what each ring means, for the panel beside the drawing', () => {
    for (const ring of SCOPE_RINGS) {
      expect(ring.label.length).toBeGreaterThan(2);
      expect(ring.meaning.length).toBeGreaterThan(ring.label.length);
    }
  });
});

describe('which way a price went', () => {
  it('is the sign of the change, and neither when there is nothing to compare with', () => {
    expect(trendOf(0.12)).toBe('up');
    expect(trendOf(-0.0001)).toBe('down');
    for (const nothing of [0, null, undefined, Number.NaN, Number.POSITIVE_INFINITY]) expect(trendOf(nothing)).toBe('flat');
  });
});

describe('where a token stands on its ring', () => {
  it('comes from its address, so the same token is found at the same angle', () => {
    for (let seed = 0; seed < 200; seed += 1) {
      const angle = addressAngle(mint(seed));
      expect(angle).toBeGreaterThanOrEqual(0);
      expect(angle).toBeLessThan(360);
      expect(addressAngle(mint(seed))).toBe(angle);
    }
    // Addresses are spread round the circle, not bunched in one part of it.
    const quarters = [0, 0, 0, 0];
    for (let seed = 0; seed < 400; seed += 1) quarters[Math.floor(addressAngle(mint(seed)) / 90)] = (quarters[Math.floor(addressAngle(mint(seed)) / 90)] as number) + 1;
    for (const share of quarters) expect(share).toBeGreaterThan(60);
  });

  it('is twelve o’clock at 0 degrees and runs clockwise', () => {
    expect(polar(100, 0)).toEqual({ x: SCOPE_CENTRE, y: SCOPE_CENTRE - 100 });
    expect(polar(100, 90)).toEqual({ x: SCOPE_CENTRE + 100, y: SCOPE_CENTRE });
    expect(polar(100, 180)).toEqual({ x: SCOPE_CENTRE, y: SCOPE_CENTRE + 100 });
    expect(polar(50, 270, 60)).toEqual({ x: 10, y: 60 });
  });
});

describe('keeping neighbours apart', () => {
  const circular = (a: number, b: number): number => Math.min((((a - b) % 360) + 360) % 360, (((b - a) % 360) + 360) % 360);
  const leastGap = (angles: readonly number[]): number => {
    let least = 360;
    for (let i = 0; i < angles.length; i += 1) for (let j = i + 1; j < angles.length; j += 1) least = Math.min(least, circular(angles[i] as number, angles[j] as number));
    return least;
  };

  it('leaves angles that are already apart where they are', () => {
    expect(spreadAngles([10, 100, 200, 300], 20)).toEqual([10, 100, 200, 300]);
    expect(spreadAngles([], 20)).toEqual([]);
    expect(spreadAngles([725], 20)).toEqual([5]);
  });

  it('moves a crowd apart, each as little as that takes, and answers in the order asked', () => {
    const crowd = [100, 101, 102, 103, 250, 99];
    const spread = spreadAngles(crowd, 12);
    expect(spread).toHaveLength(crowd.length);
    expect(leastGap(spread)).toBeGreaterThanOrEqual(12 - 1e-6);
    // The one that had room is not moved.
    expect(spread[4]).toBe(250);
    // The crowd keeps its order round the circle: 99 before 100 before 101.
    const byStart = crowd.map((angle, index) => ({ angle, now: spread[index] as number })).filter((item) => item.angle < 200).sort((a, b) => a.angle - b.angle);
    for (let index = 1; index < byStart.length; index += 1) expect((byStart[index] as { now: number }).now).toBeGreaterThan((byStart[index - 1] as { now: number }).now);
    // Nobody is sent far: the crowd of five needs 48 degrees and started within 4.
    for (const item of byStart) expect(circular(item.angle, item.now)).toBeLessThan(30);
  });

  it('works across twelve o’clock, where 359 and 1 are neighbours', () => {
    const spread = spreadAngles([359, 1, 2, 358], 10);
    expect(leastGap(spread)).toBeGreaterThanOrEqual(10 - 1e-6);
  });

  it('shares the circle out evenly when there is no room to do better', () => {
    const many = Array.from({ length: 12 }, (_, index) => 40 + index);
    const spread = spreadAngles(many, 30);
    expect(leastGap(spread)).toBeCloseTo(30, 6);
  });

  it('holds for any crowd that fits', () => {
    for (let round = 0; round < 60; round += 1) {
      const count = 2 + (round % 12);
      const gap = 6 + (round % 5) * 4;
      if (gap * count >= 330) continue;
      const angles = Array.from({ length: count }, (_, index) => addressAngle(mint(round * 31 + index)));
      const spread = spreadAngles(angles, gap);
      expect(leastGap(spread), `round ${round}`).toBeGreaterThanOrEqual(gap - 1e-6);
      for (const angle of spread) {
        expect(angle).toBeGreaterThanOrEqual(0);
        expect(angle).toBeLessThan(360);
      }
    }
  });
});

describe('the dots of the scope', () => {
  it('draws no more than a page of the market, the most traded largest', () => {
    const dots = placeDots(market(40), NOW);
    expect(dots).toHaveLength(SCOPE_LIMIT);
    expect(dots.map((dot) => dot.rank)).toEqual(Array.from({ length: SCOPE_LIMIT }, (_, index) => index));
    expect((dots[0] as { size: number }).size).toBe(DOT_MAX);
    expect((dots[SCOPE_LIMIT - 1] as { size: number }).size).toBe(DOT_MIN);
    for (let index = 1; index < dots.length; index += 1) expect((dots[index] as { size: number }).size).toBeLessThanOrEqual((dots[index - 1] as { size: number }).size);
    expect(dotSize(0, 1)).toBe(DOT_MAX);
    expect(dotSize(99, 10)).toBe(DOT_MIN);
  });

  it('puts every dot on the ring its token belongs on, at that ring’s radius', () => {
    const tokens = market(SCOPE_LIMIT);
    const dots = placeDots(tokens, NOW);
    for (const dot of dots) {
      const from = tokens.find((item) => item.mint === dot.mint) as ScopeToken;
      expect(dot.ring).toBe(ringOf(from, NOW));
      const ring = SCOPE_RINGS.find((item) => item.id === dot.ring) as { radius: number };
      expect(Math.hypot(dot.x - SCOPE_CENTRE, dot.y - SCOPE_CENTRE)).toBeCloseTo(ring.radius, 1);
      expect(dot.trend).toBe(trendOf(from.change24h));
    }
    // Every ring of this market has somebody on it.
    expect(new Set(dots.map((dot) => dot.ring)).size).toBe(SCOPE_RINGS.length);
  });

  it('never draws one dot over another on the same ring', () => {
    for (const count of [2, 9, 17, SCOPE_LIMIT]) {
      const dots = placeDots(market(count), NOW);
      for (const a of dots) {
        for (const b of dots) {
          if (a.mint >= b.mint || a.ring !== b.ring) continue;
          expect(Math.hypot(a.x - b.x, a.y - b.y), `${a.symbol} and ${b.symbol} of ${count}`).toBeGreaterThanOrEqual(a.size + b.size);
        }
      }
    }
  });

  it('is the same drawing for the same market, whenever it is asked', () => {
    expect(placeDots(market(SCOPE_LIMIT), NOW)).toEqual(placeDots(market(SCOPE_LIMIT), NOW));
    expect(placeDots([], NOW)).toEqual([]);
  });

  it('writes a ticker beside the most traded, where it crosses nothing', () => {
    for (const count of [1, 6, 15, SCOPE_LIMIT]) {
      const dots = placeDots(market(count), NOW);
      const lettered = dots.filter((dot) => dot.tag);
      expect(lettered.length).toBeLessThanOrEqual(LABEL_LIMIT);
      // With one token on an empty scope there is always room for its ticker.
      if (count === 1) expect(lettered).toHaveLength(1);
      for (const dot of lettered) {
        const tag = dot.tag as NonNullable<typeof dot.tag>;
        const middle = { x: dot.x + tag.x, y: dot.y + tag.y };
        expect(tag.room).toBe(tagRoom(dot.symbol));
        // It stands straight out from its dot or straight in, clear of the dot itself.
        expect(Math.hypot(tag.x, tag.y)).toBeGreaterThanOrEqual(dot.size + tag.room);
        const fromCentre = Math.hypot(middle.x - SCOPE_CENTRE, middle.y - SCOPE_CENTRE);
        expect(fromCentre - tag.room).toBeGreaterThanOrEqual(TAG_INNER);
        expect(fromCentre + tag.room).toBeLessThanOrEqual(TAG_OUTER);
        // The map turns under a ticker that is kept level, so the room it needs is a circle: no dot is inside it.
        for (const other of dots) {
          if (other.mint === dot.mint) continue;
          expect(Math.hypot(other.x - middle.x, other.y - middle.y), `${dot.symbol} over ${other.symbol}`).toBeGreaterThanOrEqual(tag.room + other.size);
        }
        // And no other ticker's room meets it.
        for (const other of lettered) {
          if (other.mint === dot.mint) continue;
          const theirs = other.tag as NonNullable<typeof other.tag>;
          expect(Math.hypot(other.x + theirs.x - middle.x, other.y + theirs.y - middle.y)).toBeGreaterThanOrEqual(tag.room + theirs.room);
        }
      }
    }
  });

  it('gives a longer ticker more room, and larger lettering more again', () => {
    expect(tagRoom('MIRAGEMIRA')).toBeGreaterThan(tagRoom('OTTER'));
    expect(tagRoom('')).toBe(tagRoom('???'));
    expect(tagRoom('OTTER', LETTER_SMALL)).toBeGreaterThan(tagRoom('OTTER', LETTER));
    expect(tagRoom('OTTER', LETTER)).toBe(tagRoom('OTTER'));
    // A small scope's tickers are placed with the room its larger lettering needs, and still cross nothing.
    const dots = placeDots(market(SCOPE_LIMIT), NOW, LETTER_SMALL);
    for (const dot of dots.filter((item) => item.tag)) {
      const tag = dot.tag as NonNullable<typeof dot.tag>;
      expect(tag.room).toBe(tagRoom(dot.symbol, LETTER_SMALL));
      for (const other of dots) {
        if (other.mint !== dot.mint) expect(Math.hypot(other.x - dot.x - tag.x, other.y - dot.y - tag.y)).toBeGreaterThanOrEqual(tag.room + other.size);
      }
    }
  });

  it('letters them at the two sizes the styles set', () => {
    const css = read('../web/src/orbit.css');
    expect(css).toContain(`font-size: calc(${LETTER} / 600 * 100cqw);`);
    expect(css).toContain(`font-size: calc(${LETTER_SMALL} / 600 * 100cqw);`);
    // The page changes the room it gives at the width the styles change the type.
    const script = read('../web/src/pages/index.ts');
    const at = /const SMALL_SCOPE = (\d+);/.exec(script)?.[1];
    expect(at).toBeDefined();
    expect(css).toContain(`@container (max-width: ${Number(at) - 1}px)`);
  });
});

describe('a day of a price, drawn round the dial', () => {
  const radius = (point: { x: number; y: number }): number => Math.hypot(point.x - DIAL_SIZE / 2, point.y - DIAL_SIZE / 2);

  it('puts the lowest price on the inner ring and the highest on the outer', () => {
    const trace = dialTrace([5, 1, 3, 9]);
    expect(trace.path.startsWith('M')).toBe(true);
    expect(trace.path.match(/L/g)).toHaveLength(3);
    const points = [...trace.path.matchAll(/[ML](-?[\d.]+) (-?[\d.]+)/g)].map((match) => ({ x: Number(match[1]), y: Number(match[2]) }));
    expect(points).toHaveLength(4);
    expect(radius(points[1] as { x: number; y: number })).toBeCloseTo(DIAL_INNER, 1);
    expect(radius(points[3] as { x: number; y: number })).toBeCloseTo(DIAL_OUTER, 1);
    expect(trace.then).toEqual(points[0]);
    expect(trace.now).toEqual(points[3]);
    // Clockwise from just after twelve: the first point is to the right of the middle, the last to the left of it.
    expect((points[0] as { x: number }).x).toBeGreaterThan(DIAL_SIZE / 2);
    expect((points[3] as { x: number }).x).toBeLessThan(DIAL_SIZE / 2);
  });

  it('draws a price that never moved as a circle half way out', () => {
    const trace = dialTrace([2, 2, 2, 2, 2]);
    for (const match of trace.path.matchAll(/[ML](-?[\d.]+) (-?[\d.]+)/g)) {
      expect(radius({ x: Number(match[1]), y: Number(match[2]) })).toBeCloseTo((DIAL_INNER + DIAL_OUTER) / 2, 1);
    }
  });

  it('draws nothing from fewer than two readings, or from readings that are not numbers', () => {
    expect(dialTrace([])).toEqual({ path: '', now: null, then: null });
    expect(dialTrace([7])).toEqual({ path: '', now: null, then: null });
    expect(dialTrace([Number.NaN, 4])).toEqual({ path: '', now: null, then: null });
    expect(dialTrace([Number.NaN, 4, 8]).path).not.toBe('');
  });
});

describe('a share, drawn as part of an arc', () => {
  it('fills the arc by the share, and not at all when there is nothing to take a share of', () => {
    expect(arcShare(37, 1284)).toBe(2.9);
    expect(arcShare(1, 2)).toBe(50);
    expect(arcShare(5, 4)).toBe(100);
    for (const [part, whole] of [[0, 10], [3, 0], [-1, 10], [Number.NaN, 10], [1, Number.NaN]] as const) expect(arcShare(part, whole)).toBe(0);
  });

  it('places a value between two ends, held at the ends when it is outside them', () => {
    expect(arcBetween(0.03, 0.02, 0.04)).toBe(50);
    expect(arcBetween(0.029, 0.02, 0.04)).toBe(45);
    expect(arcBetween(0.01, 0.02, 0.04)).toBe(0);
    expect(arcBetween(0.09, 0.02, 0.04)).toBe(100);
    expect(arcBetween(Number.NaN, 0.02, 0.04)).toBe(0);
    expect(arcBetween(0.03, 0.04, 0.02)).toBe(0);
  });

  it('writes a share so that a small one is not rounded away to nothing', () => {
    expect(percentText(37, 1284)).toBe('2.9%');
    expect(percentText(1, 3)).toBe('33%');
    expect(percentText(1, 1)).toBe('100%');
    expect(percentText(0, 5)).toBe('0%');
    expect(percentText(4, 10_000)).toBe('0.04%');
    expect(percentText(1, 10_000_000)).toBe('under 0.01%');
    expect(percentText(1, 0)).toBeNull();
    expect(percentText(Number.NaN, 4)).toBeNull();
  });
});

describe('the tint', () => {
  it('is one of three, and anything else that was kept is the first', () => {
    expect(TINTS).toEqual(['white', 'ice', 'amber']);
    expect(DEFAULT_TINT).toBe(TINTS[0]);
    for (const tint of TINTS) expect(readTint(tint)).toBe(tint);
    for (const other of [null, undefined, '', 'red', 'ICE', ' ice', '<script>']) expect(readTint(other)).toBe(DEFAULT_TINT);
  });

  it('is set before the page is drawn by a script that names the same tints and the same key', () => {
    const boot = read('../web/src/tint-boot.js');
    expect(boot).toContain(`'${TINT_KEY}'`);
    for (const tint of TINTS.filter((item) => item !== DEFAULT_TINT)) expect(boot).toContain(`'${tint}'`);
    // It runs ahead of every module and under the site's content policy: nothing is imported, nothing is evaluated from text.
    expect(boot).not.toMatch(/\bimport\b|\beval\b|\bFunction\b|innerHTML/);
    // The build writes it into every page's head by name, and refuses to build a page without it.
    const config = read('../web/vite.config.ts');
    expect(config).toContain("src/tint-boot.js'");
    expect(config).toContain('tintBoot()');
  });

  it('has every colour of the first tint again for each of the others', () => {
    const css = read('../web/src/orbit.css');
    const block = (selector: string): string => {
      const start = css.indexOf(`${selector} {`);
      expect(start, selector).toBeGreaterThanOrEqual(0);
      return css.slice(start, css.indexOf('}', start));
    };
    const colours = (text: string): string[] => [...text.matchAll(/^\s*(--[a-z0-9-]+):\s*#[0-9a-f]{6,8};/gm)].map((match) => match[1] as string);
    const first = colours(block(':root'));
    expect(first.length).toBeGreaterThanOrEqual(18);
    for (const tint of TINTS.filter((item) => item !== DEFAULT_TINT)) {
      expect(colours(block(`:root[data-tint='${tint}']`)).sort(), tint).toEqual([...first].sort());
    }
    // The colour a phone's browser paints its own bars in is the page's colour under that tint.
    expect(TINT_PAGE[DEFAULT_TINT]).toBe(/--black:\s*(#[0-9a-f]{6});/.exec(block(':root'))?.[1]);
    for (const tint of TINTS.filter((item) => item !== DEFAULT_TINT)) {
      expect(TINT_PAGE[tint], tint).toBe(/--black:\s*(#[0-9a-f]{6});/.exec(block(`:root[data-tint='${tint}']`))?.[1]);
    }
    expect(read('../web/partials/head.html')).toContain(`<meta name="theme-color" content="${TINT_PAGE[DEFAULT_TINT]}">`);
  });

  it('can be picked from the header, one button a tint', () => {
    const header = read('../web/partials/header.html');
    for (const tint of TINTS) expect(header.match(new RegExp(`data-tint-set="${tint}"`, 'g')), tint).toHaveLength(1);
    expect(header.match(/data-tint-set=/g)).toHaveLength(TINTS.length);
    // The first tint is the one lit before any script has run.
    expect(header).toMatch(new RegExp(`data-tint-set="${DEFAULT_TINT}" aria-pressed="true"`));
  });
});

describe('the navigation', () => {
  const header = read('../web/partials/header.html');
  const links = [...header.matchAll(/<a href="([^"]+)" data-nav="([a-z]+)">(<svg class="icon"[^>]*>.*?<\/svg>)<span>([^<]+)<\/span><\/a>/g)].map((match) => ({
    href: match[1] as string,
    key: match[2] as string,
    drawn: match[3] as string,
    label: match[4] as string,
  }));

  it('is five places on the rail and five more behind More', () => {
    expect(links.map((link) => link.key)).toEqual(['market', 'create', 'swap', 'rings', 'wallet', 'analytics', 'activity', 'prvmax', 'protocol', 'docs']);
    const more = header.slice(header.indexOf('<div class="nav-more"'));
    expect([...more.matchAll(/data-nav="([a-z]+)"/g)].map((match) => match[1])).toEqual(['analytics', 'activity', 'prvmax', 'protocol', 'docs']);
    expect(header.match(/data-more-toggle/g)).toHaveLength(1);
    expect(header).toContain('aria-controls="nav-more"');
    expect(header).toContain('id="nav-more"');
    // Every address is one the site has: a page of the build, or the Rings page's own view.
    const config = read('../web/vite.config.ts');
    const pages = new Set([...config.matchAll(/resolve\(root, '([a-z0-9-]+)\.html'\)/g)].map((match) => (match[1] === 'index' ? '/' : `/${match[1]}`)));
    for (const link of links) expect(pages.has(link.href.split('?')[0] as string), link.href).toBe(true);
  });

  it('draws each link with the icon set’s own icon, so the static header and the scripts cannot drift apart', () => {
    const icons = { market: 'market', create: 'plus', swap: 'swap', rings: 'rings', wallet: 'wallet', analytics: 'chart', activity: 'pulse', prvmax: 'layers', protocol: 'lock', docs: 'docs' } as const;
    for (const link of links) expect(link.drawn, link.key).toBe(icon(icons[link.key as keyof typeof icons]));
    expect(header).toContain(icon('more'));
  });

  it('keeps the places the rest of the site fills in', () => {
    for (const hook of ['data-runtime', 'data-identity', 'data-menu-toggle', 'id="nav-links"', 'class="nav-wrap"', 'class="brand"']) expect(header, hook).toContain(hook);
    // The phone's dock is the rail's five places.
    const shell = read('../web/src/ui.ts');
    expect(shell).toContain("['market', 'create', 'swap', 'rings', 'wallet'].includes(key)");
  });

  it('turns from a rail into a menu at one width, which the script and the styles agree on', () => {
    const shell = read('../web/src/ui.ts');
    const css = read('../web/src/orbit.css');
    const from = /RAIL_FROM = '\(min-width: (\d+)px\)'/.exec(shell)?.[1];
    expect(from).toBe('1180');
    expect(css).toContain(`@media (min-width: ${from}px)`);
    expect(css).toContain(`@media (max-width: ${Number(from) - 1}px)`);
  });
});

describe('the stylesheets', () => {
  const styles = readdirSync(new URL('../web/src/', import.meta.url)).filter((name) => name.endsWith('.css'));

  it('are the system, the pages, and Orbit over them', () => {
    const shell = read('../web/src/ui.ts');
    const imported = [...shell.matchAll(/^import '\.\/([a-z]+\.css)';$/gm)].map((match) => match[1]);
    expect(imported).toEqual(['fonts.css', 'style.css', 'app.css', 'ghost.css', 'walletpop.css', 'orbit.css']);
    expect(styles).toContain('orbit.css');
    expect(styles).not.toContain('ember.css');
  });

  it('never write a colour out, so a tint reaches every rule', () => {
    // quantum.css writes the first tint's values beside its tokens on purpose (see its head), and cinema.css is not loaded by any page.
    for (const name of styles.filter((item) => !['quantum.css', 'cinema.css'].includes(item))) {
      const text = read(`../web/src/${name}`)
        .replace(/\/\*[\s\S]*?\*\//g, '')
        .replace(/url\("data:[^"]*"\)/g, '')
        .replace(/url\(#[\w-]+\)/g, '');
      const written: string[] = [];
      // Declaration by declaration. A token's own definition is the one place a colour has to be written.
      for (const match of text.matchAll(/(?<=[{;])[^{};]+(?=[;}])/g)) {
        const declaration = match[0].trim();
        if (/^--[\w-]+\s*:/.test(declaration)) continue;
        for (const colour of declaration.matchAll(/#[0-9a-f]{3,8}\b|rgba?\([^)]*\)|hsla?\([^)]*\)/gi)) {
          // Black at some strength is a shadow or a veil, which has no tint. #0000 is nothing at all.
          if (/^(rgba\(0, 0, 0, (0?\.\d+|1)\)|#0000)$/.test(colour[0])) continue;
          written.push(declaration.slice(0, 70));
        }
        // A colour by its name is a colour written out too. A mask is the exception: there black means "show" and is no colour.
        const [property = '', value = ''] = declaration.split(/:(.*)/s);
        if (/^(white-space|(-webkit-)?mask(-image)?)$/.test(property.trim())) continue;
        if (/(?<![-\w])(white|black|gr[ae]y|silver|red|green|blue|orange|yellow|gold|crimson|tomato|lime|aqua|teal|navy|purple|pink|brown)(?![-\w(])/.test(value)) written.push(declaration.slice(0, 70));
      }
      expect(written, name).toEqual([]);
    }
  });

  it('has every strength of the ink in the system and again in each tint', () => {
    const strengths = ['--ink-04', '--ink-08', '--ink-12', '--ink-20', '--ink-40', '--ink-60', '--ink-80'];
    const system = read('../web/src/style.css');
    const orbit = read('../web/src/orbit.css');
    for (const token of strengths) {
      expect(system, token).toMatch(new RegExp(`\\n  ${token}: rgba\\(255, 255, 255, 0\\.\\d+\\);`));
      // Once for the first tint and once for each of the others.
      expect(orbit.match(new RegExp(`\\n  ${token}: #[0-9a-f]{8};`, 'g')), token).toHaveLength(TINTS.length);
    }
    // A rule may only ask for a strength that exists.
    for (const name of styles) for (const asked of read(`../web/src/${name}`).matchAll(/var\((--ink-\d+)\)/g)) expect(strengths, `${name}: ${asked[1]}`).toContain(asked[1]);
  });

  it('writes no colour into a page from a script or from the markup', () => {
    const sources = [
      ...readdirSync(new URL('../web/', import.meta.url)).filter((name) => name.endsWith('.html')).map((name) => `../web/${name}`),
      ...readdirSync(new URL('../web/partials/', import.meta.url)).map((name) => `../web/partials/${name}`),
      ...readdirSync(new URL('../web/src/', import.meta.url)).filter((name) => name.endsWith('.ts')).map((name) => `../web/src/${name}`),
      ...readdirSync(new URL('../web/src/pages/', import.meta.url)).filter((name) => name.endsWith('.ts')).map((name) => `../web/src/pages/${name}`),
    ];
    expect(sources.length).toBeGreaterThan(40);
    for (const path of sources) {
      const text = read(path);
      // A style written on an element, or a drawing's own paint, with a colour in it.
      expect(text.match(/style="[^"]*(?:#[0-9a-f]{3,8}\b|rgba?\()[^"]*"/gi) ?? [], path).toEqual([]);
      // A QR code is black on its plate whatever the tint: a camera has to read it.
      if (!path.endsWith('/qr.ts')) expect(text.match(/\b(?:fill|stroke|stop-color)="(?!none|currentColor|url\()[^"$]+"/g) ?? [], path).toEqual([]);
    }
  });

  it('take every font from this site and nothing from anywhere else', () => {
    const fonts = read('../web/src/fonts.css');
    const sources = [...fonts.matchAll(/src:\s*([^;]+);/g)].map((match) => match[1] as string);
    expect(sources.length).toBeGreaterThanOrEqual(6);
    for (const source of sources) expect(source).toMatch(/^url\('@fontsource(-variable)?\/[a-z-]+\/files\/[a-z0-9-]+\.woff2'\) format\('woff2'\)$|^local\(/);
    const packages = JSON.parse(read('../package.json')) as { devDependencies: Record<string, string> };
    for (const match of fonts.matchAll(/url\('(@fontsource(?:-variable)?\/[a-z-]+)\//g)) expect(packages.devDependencies[match[1] as string], match[1]).toBeDefined();
    for (const name of styles) expect(read(`../web/src/${name}`), name).not.toMatch(/https?:\/\/(?!www\.w3\.org\/2000\/svg)/);
    // The two faces every page opens with are asked for with the page.
    const config = read('../web/vite.config.ts');
    expect(config).toContain('instrument-sans-latin-wght-normal');
    expect(config).toContain('unbounded-latin-wght-normal');
  });

  it('stop everything that moves by itself for someone who asked for less motion', () => {
    const css = read('../web/src/orbit.css');
    const blocks = [...css.matchAll(/@media \(prefers-reduced-motion: reduce\) \{([\s\S]*?)\n\}\n/g)];
    // One block, and the last thing in the file: a rule written after it could start an animation again.
    expect(blocks).toHaveLength(1);
    const only = blocks[0] as RegExpMatchArray;
    expect((only.index as number) + only[0].length).toBe(css.length);
    const still = only[1] as string;
    // Every animation Orbit starts on its own is named in a reduced-motion block.
    const animated = new Set<string>();
    for (const rule of css.replace(/\/\*[\s\S]*?\*\//g, '').matchAll(/([^{}]+)\{([^{}]*)\}/g)) {
      const body = rule[2] as string;
      if (!/\banimation:\s*orb-[a-z-]+[^;]*\binfinite\b/.test(body)) continue;
      for (const selector of (rule[1] as string).split(',')) animated.add(selector.trim().replace(/^body /, ''));
    }
    expect(animated.size).toBeGreaterThanOrEqual(7);
    for (const selector of animated) expect(still, selector).toContain(selector.split(/[:\s]/)[0] as string);
  });
});

describe('the front page', () => {
  const page = read('../web/index.html');
  const script = read('../web/src/pages/index.ts');

  it('has every place its script fills', () => {
    const asked = new Set([...script.matchAll(/(?:byId(?:<[A-Za-z]+>)?|setText|gauge)\('([a-z0-9-]+)'/g)].map((match) => match[1] as string));
    for (const list of script.matchAll(/for \(const id of \[([^\]]+)\]\)/g)) for (const id of (list[1] as string).matchAll(/'([a-z0-9-]+)'/g)) asked.add(id[1] as string);
    expect(asked.size).toBeGreaterThan(25);
    for (const id of asked) expect(page.match(new RegExp(`id="${id}"`, 'g')), id).toHaveLength(1);
  });

  it('shows no figure before the server has sent one', () => {
    // Every total and every figure of the panel starts as a dash. A drawing with made-up numbers in it would be a statistic nobody measured.
    for (const id of ['s-tokens', 's-graduated', 's-day', 's-volume', 's-day-share', 's-fees', 's-fee-rate', 's-reserve', 'ro-cap', 'ro-vol', 'ro-price', 'ro-grad', 'ro-rank']) {
      expect(new RegExp(`id="${id}"[^>]*>—<`).test(page), id).toBe(true);
    }
    expect(page).toContain('<div class="orb-sky" id="scope-sky"></div>');
    expect(page).toContain('id="ro-trace" d=""');
    // The gauges start empty: the styles give them no length until the script does.
    expect(read('../web/src/orbit.css')).toMatch(/\.orb-gauge-fill \{[^}]*stroke-dasharray: 0 100;/);
  });

  it('names its rings in words beside the drawing, in the order they are drawn', () => {
    const named = [...page.matchAll(/<li data-ring="([a-z]+)">/g)].map((match) => match[1]);
    expect(named).toEqual(SCOPE_RINGS.map((ring) => ring.id));
    expect(page.match(/<circle cx="300" cy="300" r="(\d+)"\/>/g)?.map((circle) => Number(/r="(\d+)"/.exec(circle)?.[1]))).toEqual(SCOPE_RINGS.map((ring) => ring.radius));
  });

  it('keeps the drawing from a screen reader and says the same in words', () => {
    expect(page).toMatch(/<div class="orb-scope" id="scope"[^>]*aria-hidden="true"/);
    expect(page).toContain('id="ro-say" role="status"');
    expect(page).toContain('aria-label="Previous token"');
    expect(page).toContain('aria-label="Next token"');
  });

  it('draws the fee arc between the lowest fee tier and the highest, and names both', () => {
    // The page says in words and in the drawing which two rates the average lies between. A tier added or changed has to change both.
    const rates = FEE_TIERS.map((tier) => tier.feeBps);
    const low = Math.min(...rates);
    const high = Math.max(...rates);
    expect(script).toContain(`arcBetween(fees / volume, ${low / 10_000}, ${high / 10_000})`);
    expect(page).toContain(`<text class="orb-gauge-end" x="10" y="65">${low / 100}%</text>`);
    expect(page).toContain(`<text class="orb-gauge-end is-right" x="110" y="65">${high / 100}%</text>`);
    expect(page).toContain(`between the ${low / 100}% and ${high / 100}% tiers`);
  });

  it('gives an entrance only to a token that is new to the scope', () => {
    // The market is read again every few seconds. A dot that only changed size or direction is redrawn as it stands; all of them growing in again would be a flicker.
    const css = read('../web/src/orbit.css').replace(/\/\*[\s\S]*?\*\//g, '');
    const rule = (selector: string): string => {
      const found = [...css.matchAll(/([^{}]+)\{([^{}]*)\}/g)].filter((match) => (match[1] as string).split(',').some((part) => part.trim() === selector));
      return found.map((match) => match[2] as string).join('\n');
    };
    expect(rule('.orb-dot-body')).not.toMatch(/animation/);
    expect(rule('.orb-dot.is-new .orb-dot-body')).toMatch(/animation:\s*orb-dot-in\b/);
    expect(script).toContain("arrived.has(dot.mint) ? ' is-new' : ''");
    expect(script).toMatch(/const arrived = new Set\(dots\.map\(\(dot\) => dot\.mint\)\.filter\(\(mint\) => !onScope\.has\(mint\)\)\);/);
  });
});
