/**
 * The geometry of the front page's drawings: where each token stands on the
 * ring scope, the trace of a price around a dial, and how much of an arc a
 * share fills. Nothing here touches the page, so every figure a visitor sees
 * drawn can be checked without a browser (tests/orbit.test.ts).
 *
 * The scope is a map of the most traded tokens. A token's ring says how far
 * along it is, from just launched at the rim to graduated at the centre. Its
 * place on the ring comes from its address, so it is found again where it was.
 * Its size is its rank in the list, and whether it is filled says which way
 * its price went. None of it is decoration: every mark is read from a field
 * the server sent.
 */

import { MARKET_PAGE_SIZE } from '../../shared/src/api.js';

/** What the scope needs to know about a token. A `TokenSummary` has all of it. */
export interface ScopeToken {
  readonly mint: string;
  readonly symbol: string;
  readonly stage: 'curve' | 'migrating' | 'graduated';
  /** 0-1: how full the curve is. */
  readonly progress: number;
  readonly createdAt: number;
  readonly change24h?: number | null;
}

export type RingId = 'new' | 'curve' | 'near' | 'graduated';

export interface ScopeRing {
  readonly id: RingId;
  /** What the ring is called on the drawing. */
  readonly label: string;
  /** The same thing as a sentence, for the list beside the drawing and for a screen reader. */
  readonly meaning: string;
  /** In the drawing's own units: it is 600 across, with its centre at 300, 300. */
  readonly radius: number;
}

/** From the rim inwards. */
export const SCOPE_RINGS: readonly ScopeRing[] = [
  { id: 'new', label: 'New', meaning: 'Launched in the last 24 hours', radius: 270 },
  { id: 'curve', label: 'On the curve', meaning: 'On its curve, under 80% of the way', radius: 205 },
  { id: 'near', label: 'Past 80%', meaning: 'Past 80% of the way to graduation', radius: 140 },
  { id: 'graduated', label: 'Graduated', meaning: 'Graduated, or on its way to a pool', radius: 75 },
];

export const SCOPE_SIZE = 600;
export const SCOPE_CENTRE = SCOPE_SIZE / 2;

/** A curve this full or fuller is on the ring before the last. */
export const NEAR_FROM = 0.8;
const DAY_MS = 86_400_000;

/** How many tokens the scope draws: one page of the market. */
export const SCOPE_LIMIT = MARKET_PAGE_SIZE;
/** The largest and smallest dot, as radii. */
export const DOT_MAX = 11;
export const DOT_MIN = 4.5;
/** How many of the most traded carry their ticker on the drawing. */
export const LABEL_LIMIT = 6;
/**
 * How large the tickers are lettered, in the drawing's own units, on a scope
 * of ordinary size and on a small one (a phone's), where the same lettering
 * would be too small to read. The styles set the type by the same two figures.
 */
export const LETTER = 12.5;
export const LETTER_SMALL = 15.5;
/** Nothing is lettered inside this distance of the centre, where the mark stands, or outside the rim. */
export const TAG_INNER = 52;
export const TAG_OUTER = 296;

/** Which ring a token belongs on. A curve that is nearly full counts as that before it counts as new. */
export function ringOf(token: ScopeToken, now: number): RingId {
  if (token.stage !== 'curve') return 'graduated';
  if (token.progress >= NEAR_FROM) return 'near';
  return now - token.createdAt < DAY_MS ? 'new' : 'curve';
}

/** Up, down, or neither: the sign of the day's change. Nothing to compare with is neither. */
export function trendOf(change: number | null | undefined): 'up' | 'down' | 'flat' {
  if (typeof change !== 'number' || !Number.isFinite(change) || change === 0) return 'flat';
  return change > 0 ? 'up' : 'down';
}

/** An angle in degrees from an address: the same address always gives the same angle. */
export function addressAngle(mint: string): number {
  let hash = 2166136261;
  for (let index = 0; index < mint.length; index += 1) {
    hash ^= mint.charCodeAt(index);
    hash = Math.imul(hash, 16777619) >>> 0;
  }
  // The low bits of this hash repeat for addresses that end alike; the high ones do not.
  return ((hash >>> 8) % 36000) / 100;
}

/**
 * Moves angles apart until neighbours are at least `gap` degrees from each
 * other, keeping every one as near to where it started as that allows and
 * never changing their order round the circle. With more points than the
 * circle has room for at that gap, they are spaced evenly. The answer is in
 * the order the angles were given.
 */
export function spreadAngles(angles: readonly number[], gap: number): number[] {
  const count = angles.length;
  if (count === 0) return [];
  if (count === 1) return [norm(angles[0] as number)];
  const order = angles.map((angle, index) => ({ angle: norm(angle), index })).sort((a, b) => a.angle - b.angle || a.index - b.index);
  const out = new Array<number>(count);
  const evenly = (): number[] => {
    const step = 360 / count;
    const start = (order[0] as { angle: number }).angle;
    order.forEach((item, place) => {
      out[item.index] = norm(start + place * step);
    });
    return out;
  };
  // With the circle nearly full there is nowhere to step back to: they share it out evenly.
  if (gap * count >= 330) return evenly();

  // The circle is cut open at its widest empty stretch, so the points lie along a line with room at both ends.
  let widest = 0;
  let cut = 0;
  for (let place = 0; place < count; place += 1) {
    const here = (order[place] as { angle: number }).angle;
    const next = (order[(place + 1) % count] as { angle: number }).angle;
    const stretch = norm(next - here) || 360;
    if (stretch > widest) {
      widest = stretch;
      cut = (place + 1) % count;
    }
  }
  const line = Array.from({ length: count }, (_, place) => order[(cut + place) % count] as { angle: number; index: number });
  const first = (line[0] as { angle: number }).angle;
  const along = line.map((item) => first + norm(item.angle - first));

  // Along a line, "at least `gap` apart" is "never going back" once each point's share of the gaps is taken off.
  // The nearest such arrangement is found by pooling: neighbours that would cross are moved together to their mean.
  const pools: Array<{ sum: number; size: number }> = [];
  along.forEach((position, place) => {
    pools.push({ sum: position - place * gap, size: 1 });
    while (pools.length > 1) {
      const last = pools[pools.length - 1] as { sum: number; size: number };
      const before = pools[pools.length - 2] as { sum: number; size: number };
      if (before.sum / before.size <= last.sum / last.size) break;
      before.sum += last.sum;
      before.size += last.size;
      pools.pop();
    }
  });
  const placed: number[] = [];
  for (const pool of pools) for (let member = 0; member < pool.size; member += 1) placed.push(pool.sum / pool.size + placed.length * gap);

  // The two ends meet again where the circle was cut. If moving them has brought them too close, the circle is shared out.
  if ((placed[0] as number) + 360 - (placed[count - 1] as number) < gap - 1e-9) return evenly();
  line.forEach((item, place) => {
    out[item.index] = norm(Math.round((placed[place] as number) * 1e6) / 1e6);
  });
  return out;
}

function norm(angle: number): number {
  const turned = angle % 360;
  return turned < 0 ? turned + 360 : turned;
}

/** A point on a ring: 0 degrees is twelve o'clock and the angle grows clockwise, as on a clock face. */
export function polar(radius: number, degrees: number, centre: number = SCOPE_CENTRE): { x: number; y: number } {
  const radians = ((degrees - 90) * Math.PI) / 180;
  return { x: round(centre + radius * Math.cos(radians)), y: round(centre + radius * Math.sin(radians)) };
}

const round = (value: number): number => Math.round(value * 100) / 100;

export interface ScopeDot {
  readonly mint: string;
  readonly symbol: string;
  readonly ring: RingId;
  /** Its place in the list it came from, from 0: the most traded first. */
  readonly rank: number;
  readonly angle: number;
  readonly x: number;
  readonly y: number;
  /** The dot's radius: the higher in the list, the larger. */
  readonly size: number;
  readonly trend: 'up' | 'down' | 'flat';
  /** Where its ticker is written, for the few that carry one. Null for the rest. */
  readonly tag: ScopeTag | null;
}

/**
 * Where a dot's ticker goes. The whole map turns and a ticker is kept level
 * while it does, so its lettering swings round its own middle: the room it
 * needs is a circle, not a box. It stands straight out from its dot, or
 * straight in, at a distance that keeps that circle clear of the dot.
 */
export interface ScopeTag {
  /** The middle of the lettering, measured from the dot's centre. */
  readonly x: number;
  readonly y: number;
  /** The radius of the room the lettering needs as it swings. */
  readonly room: number;
  /** The two ends of the short line from the dot to its ticker, measured from the dot's centre. */
  readonly from: { readonly x: number; readonly y: number };
  readonly to: { readonly x: number; readonly y: number };
}

/**
 * The room a ticker needs: half its length as written, "$" and the plate it
 * stands on included, for lettering of the given size.
 */
export function tagRoom(symbol: string, letter: number = LETTER): number {
  return round(letter * (0.7 + 0.296 * ([...(symbol || '???')].length + 1)));
}

/** The size of the dot for a place in a list of `count`: the first is the largest. */
export function dotSize(rank: number, count: number): number {
  if (count <= 1) return DOT_MAX;
  const share = 1 - Math.min(rank, count - 1) / (count - 1);
  return round(DOT_MIN + (DOT_MAX - DOT_MIN) * share ** 1.6);
}

/**
 * Places the tokens on the scope. They are taken in the order given, which is
 * the server's order (the most traded in the last 24 hours first), and no
 * more than a page of them is drawn. `letter` is the size the tickers will be
 * lettered at, which decides how much room each needs.
 */
export function placeDots(tokens: readonly ScopeToken[], now: number, letter: number = LETTER): ScopeDot[] {
  const listed = tokens.slice(0, SCOPE_LIMIT);
  const dots: ScopeDot[] = [];
  for (const ring of SCOPE_RINGS) {
    const members = listed.map((token, rank) => ({ token, rank })).filter(({ token }) => ringOf(token, now) === ring.id);
    // Room for the largest dot and a little air, as an angle on this ring.
    const gap = (2 * Math.asin(Math.min(1, (DOT_MAX + 5) / ring.radius)) * 180) / Math.PI;
    const angles = spreadAngles(members.map(({ token }) => addressAngle(token.mint)), gap);
    members.forEach(({ token, rank }, place) => {
      const angle = angles[place] as number;
      dots.push({
        mint: token.mint,
        symbol: token.symbol,
        ring: ring.id,
        rank,
        angle,
        ...polar(ring.radius, angle),
        size: dotSize(rank, listed.length),
        trend: trendOf(token.change24h),
        tag: null,
      });
    });
  }
  dots.sort((a, b) => a.rank - b.rank);
  // The most traded carry their ticker, where there is room for one that crosses nothing: no dot, no other ticker, not the mark at the centre.
  const lettered: Array<{ x: number; y: number; room: number }> = [];
  return dots.map((dot) => {
    if (lettered.length >= LABEL_LIMIT) return dot;
    const tag = placeTag(dot, dots, lettered, letter);
    if (!tag) return dot;
    lettered.push({ x: dot.x + tag.x, y: dot.y + tag.y, room: tag.room });
    return { ...dot, tag };
  });
}

/** Tries a dot's ticker straight out from it, then straight in. Null when neither place is clear. */
function placeTag(dot: ScopeDot, dots: readonly ScopeDot[], lettered: ReadonlyArray<{ x: number; y: number; room: number }>, letter: number): ScopeTag | null {
  const room = tagRoom(dot.symbol, letter);
  const reach = round(dot.size + room + 4);
  const radians = ((dot.angle - 90) * Math.PI) / 180;
  for (const side of [1, -1]) {
    const ux = Math.cos(radians) * side;
    const uy = Math.sin(radians) * side;
    const x = dot.x + ux * reach;
    const y = dot.y + uy * reach;
    const fromCentre = Math.hypot(x - SCOPE_CENTRE, y - SCOPE_CENTRE);
    if (fromCentre - room < TAG_INNER || fromCentre + room > TAG_OUTER) continue;
    if (dots.some((other) => other.mint !== dot.mint && Math.hypot(other.x - x, other.y - y) < room + other.size + 2)) continue;
    if (lettered.some((other) => Math.hypot(other.x - x, other.y - y) < room + other.room + 2)) continue;
    return {
      x: round(ux * reach),
      y: round(uy * reach),
      room,
      from: { x: round(ux * (dot.size + 3)), y: round(uy * (dot.size + 3)) },
      to: { x: round(ux * (reach - Math.min(room, letter))), y: round(uy * (reach - Math.min(room, letter))) },
    };
  }
  return null;
}

/* ---------------- The dial: a day of a price, drawn round a circle ---------------- */

/** The dial is drawn in a box this wide and high, with its centre in the middle. */
export const DIAL_SIZE = 120;
/** The trace runs from just after twelve o'clock round to just before it, leaving a gap between then and now. */
export const DIAL_START = 14;
export const DIAL_END = 346;
/** A price at its lowest is drawn on the inner radius, at its highest on the outer. */
export const DIAL_INNER = 27;
export const DIAL_OUTER = 51;

export interface DialTrace {
  /** The line, as an SVG path. Empty when there are fewer than two points. */
  readonly path: string;
  /** Where the newest point is: the end of the line. */
  readonly now: { x: number; y: number } | null;
  /** Where the oldest point is: its start. */
  readonly then: { x: number; y: number } | null;
}

/**
 * A run of prices, oldest first, drawn clockwise round the dial: the higher
 * the price, the farther from the centre. A run that never moved is a circle
 * half way out.
 */
export function dialTrace(points: readonly number[]): DialTrace {
  const usable = points.filter((value) => Number.isFinite(value));
  if (usable.length < 2) return { path: '', now: null, then: null };
  const low = Math.min(...usable);
  const high = Math.max(...usable);
  const span = high - low;
  const centre = DIAL_SIZE / 2;
  const places = usable.map((value, index) => {
    const share = span === 0 ? 0.5 : (value - low) / span;
    const angle = DIAL_START + ((DIAL_END - DIAL_START) * index) / (usable.length - 1);
    return polar(DIAL_INNER + (DIAL_OUTER - DIAL_INNER) * share, angle, centre);
  });
  const path = places.map((point, index) => `${index === 0 ? 'M' : 'L'}${point.x} ${point.y}`).join('');
  return { path, now: places[places.length - 1] ?? null, then: places[0] ?? null };
}

/* ---------------- The gauges: a share, drawn as part of an arc ---------------- */

/** A share from 0 to 1 as hundredths of an arc, for a path whose `pathLength` is 100. Anything that is not a share is none of it. */
export function arcShare(part: number, whole: number): number {
  if (!Number.isFinite(part) || !Number.isFinite(whole) || whole <= 0 || part <= 0) return 0;
  return Math.round(Math.min(1, part / whole) * 1000) / 10;
}

/**
 * Where a value stands between two ends, as hundredths of an arc: the lowest
 * fee tier at one end of a gauge and the highest at the other. Outside the
 * ends it is held at them.
 */
export function arcBetween(value: number, low: number, high: number): number {
  if (!Number.isFinite(value) || !(high > low)) return 0;
  return Math.round(Math.min(1, Math.max(0, (value - low) / (high - low))) * 1000) / 10;
}

/** A share as a percentage for reading: "2.9%", "0.04%", "100%". Null when there is nothing to take a share of. */
export function percentText(part: number, whole: number): string | null {
  if (!Number.isFinite(part) || !Number.isFinite(whole) || whole <= 0 || part < 0) return null;
  const percent = (part / whole) * 100;
  if (percent === 0) return '0%';
  if (percent >= 99.95) return '100%';
  if (percent >= 10) return `${percent.toFixed(0)}%`;
  if (percent >= 0.1) return `${percent.toFixed(1)}%`;
  return percent >= 0.01 ? `${percent.toFixed(2)}%` : 'under 0.01%';
}
