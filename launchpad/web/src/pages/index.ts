import '../market.css';
import type { NativeCard } from '../native-v33/catalog.mjs';
import { catalogWindow } from '../native-v33/catalog-data.mjs';
import { MARKET_PAGE_SIZE } from '../../../shared/src/api.js';
type CardToken = TokenSummary & {native?: NativeCard['native']};
type CatalogPage = Omit<TokenPageResponse,'tokens'> & {tokens: readonly CardToken[]};

import { type StatusResponse, type TokenPageResponse, type TokenSort, type TokenSummary } from '../../../shared/src/api.js';
import { INITIAL_SUPPLY_UNITS } from '../../../shared/src/constants.js';
import { percentOf } from '../../../shared/src/units.js';
import { api } from '../api.js';
import { changeChip, pairChip } from '../chips.js';
import { compactSol, decimalText, feeLabel, shortAmount, smallPrice } from '../format.js';
import { NO_USD, askUsd, usdOfDecimal, usdOfLamports, usdOfUnits } from '../usd.js';
import { icon } from '../icons.js';
import { moduleTag } from '../module-tag.js';
import { compact } from '../pairs.js';
import { type MarketView, marketViewSearch, pageRange, pageWindow, readMarketView } from '../paging.js';
import { LETTER, LETTER_SMALL, SCOPE_LIMIT, SCOPE_RINGS, SCOPE_SIZE, type ScopeDot, arcBetween, arcShare, dialTrace, percentText, placeDots, ringOf } from '../scope.js';
import { mountRuntime, setupMessage } from '../shell.js';
import { sparkSvg } from '../spark.js';
import { byId, escapeHtml, ghostState, initShell, setText, tokenArt } from '../ui.js';

initShell('market');

/** How the tokens on a page are laid out: detailed cards, a tight grid of tiles, or a table. */
type Layout = 'cards' | 'grid' | 'table';
const LAYOUTS: readonly Layout[] = ['cards', 'grid', 'table'];
const LAYOUT_KEY = 'pcf.market.view';
const LAYOUT_ICONS = { cards: 'cards', grid: 'grid', table: 'rows' } as const;

const grid = byId('token-grid');
const search = byId<HTMLInputElement>('search');
const sortTabs = byId('sort-tabs');
const pairFilter = byId('pair-filter');
const strips = byId('strips');
const viewToggle = byId('view-toggle');
const count = byId('market-count');
const updated = byId('market-updated');
const pager = byId('pager');

/** Which page, order and search the address bar asks for. */
let view: MarketView = readMarketView(location.search);
let layout: Layout = readLayout();
/** The page on screen. Null until the first one has loaded. */
let shown: CatalogPage | null = null;
/** What the list was last built from. While it is the same, a refresh changes figures in place and rebuilds nothing. */
let built = '';
/** The tokens as they were last drawn, by mint: what a refresh is compared with. */
const drawn = new Map<string, CardToken>();
/** What each figure on screen was last set to, so one that did not change is left alone. */
const written = new WeakMap<Element, string>();
/** Counts requests, so an answer that arrives after a newer question is dropped. */
let asked = 0;
/** True while a page the visitor asked for is on its way. The background refresh waits for it. */
let turning = false;
let searchTimer: number | undefined;
/** True when tokens can be priced in more than one pair token here, which makes the totals approximate. */
let multiPair = false;
/** When the list on screen was last read from the server. */
let readAt = 0;

function readLayout(): Layout {
  try {
    const kept = localStorage.getItem(LAYOUT_KEY);
    if ((LAYOUTS as readonly string[]).includes(kept ?? '')) return kept as Layout;
  } catch {
    // A browser that keeps nothing still gets a layout.
  }
  // Detailed cards are the default on every viewport; compact layouts remain selectable.
  return 'cards';
}

/* ---------------- What a token says about itself ---------------- */

const symbolOf = (token: CardToken): string => `$${escapeHtml(token.symbol || '???')}`;
const nameOf = (token: CardToken): string => escapeHtml(token.name || 'Unnamed token');
const hrefOf = (token: CardToken): string => token.native ? `/native-token?market=${encodeURIComponent(token.native.market)}` : `/token?mint=${encodeURIComponent(token.mint)}`;
const ringBadge = (token: CardToken): string => token.native?.registered ? '<span class="tk-ring-badge" title="Verified Privacy Rings asset: encrypted holdings supported. Market execution is public. Native markets are unaudited." aria-label="Rings asset; trades are public"><svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M12 22s8-4 8-11V5l-8-3-8 3v6c0 7 8 11 8 11z"/><path d="m9 12 2 2 4-4"/></svg> Rings</span>' : token.native ? '<span class="tk-tag" title="Native market; Rings registration not verified">Native</span>' : '';
const change = (token: CardToken): string => token.native ? '<span class="chg flat" data-f="chg" title="24h return unavailable for this bounded history">—</span>' : changeChip(token.change24h);

/** "42s", "7m", "3h", "12d": how long ago a token was launched, short enough for a card. */
function ageText(time: number): string {
  const seconds = Math.floor(Math.max(0, Date.now() - Number(time || 0)) / 1000);
  if (seconds < 60) return `${seconds}s`;
  if (seconds < 3600) return `${Math.floor(seconds / 60)}m`;
  if (seconds < 86_400) return `${Math.floor(seconds / 3600)}h`;
  return `${Math.floor(seconds / 86_400)}d`;
}

/**
 * The price of SOL in dollars this site's server hands out. With it, prices,
 * market values and volumes are shown in dollars; without it (the server has
 * none, or has not answered yet) they are shown in the token each market is
 * priced in, as they always were.
 */
let usdNow = NO_USD;

/** A price. A very small one is written the way trading screens write it: 0.0, the count of zeros, the digits. */
function priceHtml(price: string, pair = ''): string {
  if (price.startsWith('Below ')) return escapeHtml(price);
  const dollars = pair ? usdOfDecimal(price, pair, usdNow) : null;
  if (dollars !== null) return escapeHtml(dollars);
  const small = smallPrice(price);
  return small ? `0.0<sub>${small.zeros}</sub>${escapeHtml(small.digits)}` : escapeHtml(decimalText(price));
}

function capHtml(token: CardToken): string {
  if (token.native && !token.native.capKnown) return "—";
  const dollars = usdOfDecimal(token.marketCap, token.pair.symbol, usdNow);
  if (dollars !== null) return escapeHtml(dollars);
  return `${escapeHtml(decimalText(token.marketCap))} <i>${escapeHtml(token.pair.symbol)}</i>`;
}

/** A card has room for five digits of market cap; a tile and a phone's row for four. */
const CARD_CAP_FROM = 100_000;
const TIGHT_CAP_FROM = 10_000;

/** Market cap cut short from `from` up: 79,724 is 79.7K. Smaller ones are written out. */
function capShortHtml(token: CardToken, from: number = TIGHT_CAP_FROM): string {
  if (token.native && !token.native.capKnown) return "—";
  const dollars = usdOfDecimal(token.marketCap, token.pair.symbol, usdNow);
  if (dollars !== null) return escapeHtml(dollars);
  const value = Number(token.marketCap);
  const short = (Number.isFinite(value) && value >= from ? shortAmount(value) : null) ?? decimalText(token.marketCap);
  return `${escapeHtml(short)} <i>${escapeHtml(token.pair.symbol)}</i>`;
}

/** A tile's market cap is the number alone: the pair stands in the line above it. */
function capTileHtml(token: CardToken): string {
  if (token.native && !token.native.capKnown) return "—";
  const dollars = usdOfDecimal(token.marketCap, token.pair.symbol, usdNow);
  if (dollars !== null) return escapeHtml(dollars);
  const value = Number(token.marketCap);
  return escapeHtml((Number.isFinite(value) && value >= TIGHT_CAP_FROM ? shortAmount(value) : null) ?? decimalText(token.marketCap));
}

/** What a token has traded since launch, on its curve and after it. */
function volumeHtml(token: CardToken): string {
  if (token.native && token.native.recentVolume === null) return '—';
  const partial = token.native?.incomplete ? '≥ ' : '';
  const dollars = usdOfUnits(token.native ? token.native.recentVolume! : token.volume ?? '0', token.pair, usdNow);
  if (dollars !== null) return partial + escapeHtml(dollars);
  const text = compact(token.native ? token.native.recentVolume! : token.volume ?? '0', token.pair);
  const cut = text.lastIndexOf(' ');
  return cut > 0 ? partial + `${escapeHtml(text.slice(0, cut))} <i>${escapeHtml(text.slice(cut + 1))}</i>` : partial + escapeHtml(text);
}

const percentDone = (token: CardToken): number => (token.stage === 'curve' ? Math.round(Math.max(0, Math.min(1, token.progress)) * 100) : 100);

function stageText(token: CardToken): string {
  if (token.stage === 'graduated') return 'Graduated';
  if (token.stage === 'migrating') return 'Migrating';
  return `${percentDone(token)}%`;
}

function track(token: CardToken): string {
  const percent = percentDone(token);
  // `--n` is the same share as a bare number: where the styles draw the progress as a ring, they turn it by that much.
  return `<span class="track${token.stage === 'curve' ? '' : ' is-done'}" role="progressbar" aria-label="Progress to graduation" aria-valuemin="0" aria-valuemax="100" aria-valuenow="${percent}" style="--n:${percent}"><i data-f="bar" style="width:${percent}%"></i></span>`;
}

/** The fee tier, and after it whatever else is permanent about the token: fee modules, supply burned. */
function tags(token: CardToken): string {
  const list = [`${feeLabel(token.feeBps)} fee`];
  const modules = moduleTag(token);
  if (modules) list.push(modules.charAt(0) + modules.slice(1).toLowerCase());
  const burned = BigInt(token.burned || '0');
  if (burned > 0n && !token.native) list.push(`${percentOf(burned, INITIAL_SUPPLY_UNITS)}% burned`);
  return list.map((text) => `<span class="tk-tag">${escapeHtml(text)}</span>`).join('');
}

/**
 * What the styles need to know about a token to keep it readable in a narrow
 * frame: a ticker of nine or ten letters is set a little smaller, and a pair
 * symbol longer than four letters is written once on a card, not twice.
 */
function marks(token: CardToken): string {
  return `${[...(token.symbol || '')].length >= 9 ? ' data-long' : ''}${[...(token.pair.symbol || '')].length > 4 ? ' data-unit-long' : ''}`;
}

const chartMarkup = (token: CardToken): string => token.native && (token.spark?.length ?? 0)<2 ? '<span class="tk-no-history">Awaiting trade history</span>' : sparkSvg(token.spark ?? []);
const chart = (token: CardToken): string => `<div class="tk-chart" data-f="spark" title="${token.native ? 'Recent finalized executions (up to 10 signatures)' : 'Last 24 hours'}">${chartMarkup(token)}</div>`;
const age = (token: CardToken): string => token.native && !token.createdAt ? '<span class="tk-age" title="Launch time unavailable">—</span>' : `<time class="tk-age" data-age="${token.createdAt}" title="Launched ${escapeHtml(new Date(token.createdAt).toLocaleString())}">${ageText(token.createdAt)}</time>`;

/* ---------------- The three layouts ---------------- */

function card(token: CardToken, index: number): string {
  return `<article class="tk" data-mint="${escapeHtml(token.mint)}"${marks(token)} style="--i:${index}"><a class="tk-link" href="${hrefOf(token)}">
    <div class="tk-card-meta"><span class="tk-venue">${token.native ? 'GHOST Native' : 'Meteora'}</span>${ringBadge(token)}${age(token)}</div>
    <div class="tk-head"><div class="token-avatar">${tokenArt(token)}</div><div class="tk-id"><div class="tk-top"><b class="tk-sym">${symbolOf(token)}</b></div><span class="tk-name">${nameOf(token)}</span></div>${change(token)}</div>
    <div class="tk-capline"><div><span>${token.native ? 'Estimated market cap' : 'Market cap'}</span><strong data-f="capcard">${capShortHtml(token, CARD_CAP_FROM)}</strong></div>${chart(token)}</div>
    <dl class="tk-stats"><div><dt>${token.native ? 'Recent volume' : 'Volume 24h'}</dt><dd data-f="vol24">${dayVolumeHtml(token)}</dd></div><div><dt>${token.native ? 'Recent trades' : 'Curve reserve'}</dt><dd data-f="reserve">${reserveHtml(token)}</dd></div><div><dt>Price</dt><dd data-f="price">${priceHtml(token.price)}</dd></div></dl>
    <div class="tk-foot">${track(token)}<span class="tk-progress"><span class="tk-progress-label">Graduation</span><b class="tk-pct" data-f="pct">${stageText(token)}</b></span><span class="tk-tags">${pairChip(token.pair)}${tags(token)}</span></div>
  </a></article>`;
}

function dayVolumeHtml(token: CardToken): string {
  return token.native ? volumeHtml(token) : escapeHtml(usdOfUnits(token.volume24h ?? '0', token.pair, usdNow) ?? compact(token.volume24h ?? '0', token.pair));
}
function reserveHtml(token: CardToken): string {
  if (token.native) return token.native.recentCount == null ? '—' : `${token.native.incomplete ? '≥ ' : ''}${escapeHtml(token.native.recentCount)}`;
  // A graduated pool is not the bonding curve: do not label its balance as liquidity.
  return token.stage === 'curve' ? escapeHtml(usdOfUnits(token.reserve, token.pair, usdNow) ?? compact(token.reserve, token.pair)) : '—';
}

function tile(token: CardToken, index: number): string {
  return `<article class="tk tile" data-mint="${escapeHtml(token.mint)}"${marks(token)} style="--i:${index}"><a class="tk-link" href="${hrefOf(token)}">
    <div class="tile-top"><div class="token-avatar">${tokenArt(token)}</div>${ringBadge(token)}${change(token)}</div>
    <div class="tk-id"><b class="tk-sym">${symbolOf(token)}</b><span class="tk-name"><span class="tile-name">${nameOf(token)}</span><span class="tile-pair">${escapeHtml(token.pair.symbol)}</span></span></div>
    ${chart(token)}
    <div class="tile-cap"><span data-f="captile">${capTileHtml(token)}</span><b class="tk-pct" data-f="pct">${stageText(token)}</b></div>
    ${track(token)}
  </a></article>`;
}

/**
 * A row of the table. On a phone the same row is laid out as a strip: the
 * token, its chart, its market cap over its change, and how far along its
 * curve it is drawn on the line under it. `--len` is the length of the ticker,
 * which that strip keeps room for, and `--p` is that line's length.
 */
function row(token: CardToken, index: number, rank: number): string {
  return `<tr class="tk-row" data-mint="${escapeHtml(token.mint)}" data-href="${hrefOf(token)}"${marks(token)}${token.stage === 'curve' ? '' : ' data-done'} style="--i:${index};--len:${[...(token.symbol || '???')].length};--p:${percentDone(token)}%">
    <td class="c-rank">${rank}</td>
    <td class="c-token"><a class="tk-cell" href="${hrefOf(token)}"><div class="token-avatar">${tokenArt(token)}</div><div class="tk-id"><div class="tk-line"><b class="tk-sym">${symbolOf(token)}</b>${pairChip(token.pair)}${ringBadge(token)}</div><span class="tk-name"><b class="row-stage" data-f="pct">${stageText(token)}</b>${nameOf(token)}</span></div></a></td>
    <td class="num c-price" data-f="price">${priceHtml(token.price, token.pair.symbol)}</td>
    <td class="num c-chg">${change(token)}</td>
    <td class="num c-cap"><span class="cap-full" data-f="cap">${capHtml(token)}</span><span class="cap-short" data-f="capshort">${capShortHtml(token)}</span></td>
    <td class="num c-vol" data-f="vol" title="${token.native ? 'Recent finalized volume only' : 'Lifetime volume'}">${volumeHtml(token)}${token.native ? ' <small>recent</small>' : ''}</td>
    <td class="c-grad"><div class="tk-grad">${track(token)}<b class="tk-pct" data-f="pct">${stageText(token)}</b></div></td>
    <td class="c-fee">${escapeHtml(feeLabel(token.feeBps))}</td>
    <td class="num c-age">${age(token)}</td>
    <td class="c-spark">${chart(token)}</td>
  </tr>`;
}

/** A column heading that also sets the order. */
function heading(label: string, sort: TokenSort): string {
  const on = view.sort === sort;
  return `<button type="button" data-sort="${sort}" aria-pressed="${on}" title="Order by ${label.toLowerCase()}">${label}</button>`;
}

function table(tokens: readonly CardToken[], firstRank: number): string {
  return `<div class="tk-table-wrap"><table class="tk-table"><thead><tr><th class="c-rank">#</th><th class="c-token">Token</th><th class="num c-price">Price</th><th class="num c-chg">24h</th><th class="num c-cap">${heading('Market cap', 'cap')}</th><th class="num c-vol">${heading('Volume', 'volume')}</th><th class="c-grad">${heading('Graduation', 'graduation')}</th><th class="c-fee">Fee</th><th class="num c-age">${heading('Age', 'new')}</th><th class="num c-spark">Chart</th></tr></thead><tbody>${tokens
    .map((token, index) => row(token, index, firstRank + index))
    .join('')}</tbody></table></div>`;
}

/** Everything about a token that is not a moving figure. When any of it changes the list is built again. */
function fixedPart(token: CardToken): string {
  return JSON.stringify([token.native?.registered,token.native?.assetId,token.native?.capKnown,token.native?.recentVolume,token.native?.recentCount,token.native?.incomplete,token.createdAt,token.mint, token.name, token.symbol, token.image, token.stage, token.feeBps, token.pair.symbol, moduleTag(token), BigInt(token.burned || '0') > 0n ? token.burned : '']);
}

/* ---------------- Drawing ---------------- */

/**
 * Sets one figure of a token on screen, if it changed. A row of the table
 * holds some figures twice, once for a wide screen and once for a narrow one,
 * so every place the figure stands is set. `moved` makes it catch the eye for
 * a moment.
 */
function write(holder: Element, field: string, html: string, moved?: 'up' | 'down'): void {
  for (const target of holder.querySelectorAll<HTMLElement>(`[data-f="${field}"]`)) {
    if (written.get(target) === html) continue;
    const first = !written.has(target);
    written.set(target, html);
    if (first) continue;
    target.innerHTML = html;
    if (!moved) continue;
    target.classList.remove('flash-up', 'flash-down');
    // Reading a layout property lets the same animation play again on a figure that is still flashing.
    void target.offsetWidth;
    target.classList.add(moved === 'up' ? 'flash-up' : 'flash-down');
  }
}

function moved(before: string | undefined, after: string): 'up' | 'down' | undefined {
  const was = Number(before);
  const is = Number(after);
  if (!Number.isFinite(was) || !Number.isFinite(is) || was === is) return undefined;
  return is > was ? 'up' : 'down';
}

/** Brings the figures of the tokens already on screen up to date, without rebuilding their cards. */
function refreshFigures(tokens: readonly CardToken[]): void {
  for (const token of tokens) {
    const holder = grid.querySelector(`[data-mint="${CSS.escape(token.mint)}"]`);
    if (!holder) continue;
    const before = drawn.get(token.mint);
    const capMoved = moved(before?.marketCap, token.marketCap);
    write(holder, 'cap', capHtml(token), capMoved);
    write(holder, 'capcard', capShortHtml(token, CARD_CAP_FROM), capMoved);
    write(holder, 'capshort', capShortHtml(token), capMoved);
    write(holder, 'captile', capTileHtml(token), capMoved);
    write(holder, 'vol', volumeHtml(token));
    write(holder, 'vol24', dayVolumeHtml(token));
    write(holder, 'reserve', reserveHtml(token));
    write(holder, 'price', priceHtml(token.price, token.pair.symbol), moved(before?.price, token.price));
    write(holder, 'pct', stageText(token));
    write(holder, 'spark', chartMarkup(token));
    const chip = holder.querySelector('[data-f="chg"]');
    const nextChip = change(token);
    if (chip && written.get(chip) !== nextChip) {
      const known = written.has(chip);
      if (known) {
        chip.outerHTML = nextChip;
        const fresh = holder.querySelector('[data-f="chg"]');
        if (fresh) written.set(fresh, nextChip);
      } else {
        written.set(chip, nextChip);
      }
    }
    // The line under a phone's row is as long as the curve is full.
    if (holder instanceof HTMLTableRowElement) holder.style.setProperty('--p', `${percentDone(token)}%`);
    for (const bar of holder.querySelectorAll<HTMLElement>('[data-f="bar"]')) {
      bar.style.width = `${percentDone(token)}%`;
      bar.parentElement?.setAttribute('aria-valuenow', String(percentDone(token)));
      bar.parentElement?.style.setProperty('--n', String(percentDone(token)));
    }
    drawn.set(token.mint, token);
  }
}

/** Notes what every figure shows right after a build, so the first refresh has something to compare with. */
function remember(tokens: readonly CardToken[]): void {
  drawn.clear();
  for (const token of tokens) drawn.set(token.mint, token);
  refreshFigures(tokens);
}

function renderPager(): void {
  if (!shown || shown.total === 0) {
    pager.hidden = true;
    pager.innerHTML = '';
    return;
  }
  const { page, pages, size, total } = shown;
  if (pages <= 1) {
    pager.innerHTML = `<div class="pager-note">${pageRange(page, size, total)}</div>`;
    pager.hidden = false;
    return;
  }
  const numbers = pageWindow(page, pages)
    .map((item) =>
      item === 'gap'
        ? '<span class="pager-gap" aria-hidden="true">…</span>'
        : `<button type="button" class="pager-page" data-page="${item}" aria-label="Page ${item}" ${item === page ? 'aria-current="page"' : ''}>${item}</button>`,
    )
    .join('');
  pager.innerHTML = `<button type="button" class="pager-step" data-page="${page - 1}" aria-label="Previous page" ${page <= 1 ? 'disabled' : ''}>Prev</button><div class="pager-pages">${numbers}</div><button type="button" class="pager-step" data-page="${page + 1}" aria-label="Next page" ${page >= pages ? 'disabled' : ''}>Next</button><div class="pager-note">Page ${page} of ${pages} · ${pageRange(page, size, total)}</div>`;
  pager.hidden = false;
}

function emptyState(): string {
  if (view.query) {
    return ghostState(
      'Nothing by that name',
      `No listed token matches “${escapeHtml(view.query)}”${view.pair ? ` among those priced in ${escapeHtml(view.pair)}` : ''}. Search by ticker, by name, or by the start of a mint address.<br><br><button class="btn flat" type="button" data-clear-search>Clear the search</button>`,
    );
  }
  if (view.pair) {
    return ghostState(
      `Nothing priced in ${escapeHtml(view.pair)} yet`,
      'No token has been launched against that pair token so far.<br><br><button class="btn flat" type="button" data-clear-pair>Show every pair</button> <a class="btn flat" href="/create">Launch one</a>',
    );
  }
  return ghostState('No tokens yet', 'Nothing has been launched here so far.<br><br><a class="btn flat" href="/create">Launch the first one</a>');
}

/** Draws the page on screen. `settled` skips the entrance, for a refresh of a page already being looked at. */
function render(settled: boolean): void {
  if (!shown) return;
  const { tokens, total, page, size } = shown;
  count.textContent = view.query ? `${total.toLocaleString()} match${total === 1 ? '' : 'es'}` : `${total.toLocaleString()} token${total === 1 ? '' : 's'}${view.pair ? ` priced in ${view.pair}` : ''}`;
  grid.setAttribute('aria-busy', 'false');
  const structure = JSON.stringify([layout, view.query, view.pair, view.sort, tokens.map(fixedPart)]);
  if (settled && structure === built) {
    refreshFigures(tokens);
  } else {
    built = structure;
    grid.dataset.view = layout;
    grid.classList.toggle('is-settled', settled);
    grid.innerHTML = tokens.length === 0 ? emptyState() : layout === 'table' ? table(tokens, (page - 1) * size + 1) : tokens.map(layout === 'grid' ? tile : card).join('');
    remember(tokens);
  }
  renderPager();
}

/**
 * The rows of buttons that scroll sideways when they are wider than their
 * place: each group by itself on a wide screen, the two as one row on a
 * narrow one.
 */
const SCROLLERS: readonly HTMLElement[] = [sortTabs, pairFilter, strips];

/**
 * `data-more` says on which side of a scrolling row there is more of it, and
 * the styles fade that edge, so a row that is cut off reads as one that goes on.
 */
function markStrips(): void {
  for (const row of SCROLLERS) {
    const left = row.scrollLeft > 2;
    const right = row.scrollWidth - row.clientWidth - row.scrollLeft > 2;
    row.dataset.more = left && right ? 'both' : left ? 'left' : right ? 'right' : 'none';
  }
}

/**
 * Brings the choice that may be out of sight into it: the pair, when one is
 * picked, and otherwise the order. It moves the row and never the page, and
 * it is only done when the view was set from the address, never under a
 * finger that is scrolling the row.
 */
function revealChoice(): void {
  const lit = (view.pair ? pairFilter : sortTabs).querySelector<HTMLElement>('[aria-pressed="true"]');
  if (lit) {
    for (const row of SCROLLERS) {
      if (!row.contains(lit) || row.scrollWidth <= row.clientWidth) continue;
      const frame = row.getBoundingClientRect();
      const box = lit.getBoundingClientRect();
      // Out of sight, or under the fade at either end: put it in the middle of the row.
      if (box.left < frame.left + 48 || box.right > frame.right - 48) row.scrollLeft += box.left + box.width / 2 - (frame.left + frame.width / 2);
    }
  }
  markStrips();
}

/** Lights the controls that match the view: the order, the pair, the layout. */
function syncControls(): void {
  sortTabs.querySelectorAll<HTMLButtonElement>('[data-sort]').forEach((button) => {
    button.setAttribute('aria-pressed', String(button.dataset.sort === view.sort));
  });
  pairFilter.querySelectorAll<HTMLButtonElement>('[data-pair]').forEach((button) => {
    button.setAttribute('aria-pressed', String((button.dataset.pair ?? '') === view.pair));
  });
  viewToggle.querySelectorAll<HTMLButtonElement>('[data-view]').forEach((button) => {
    button.setAttribute('aria-pressed', String(button.dataset.view === layout));
  });
  markStrips();
}

function setLayout(next: Layout): void {
  if (next === layout) return;
  layout = next;
  try {
    localStorage.setItem(LAYOUT_KEY, next);
  } catch {
    // The choice then lasts for this visit only.
  }
  syncControls();
  built = '';
  render(false);
}

/* ---------------- Loading ---------------- */

function address(): string {
  return `${location.pathname}${marketViewSearch(view)}`;
}

function sinceRead(): string {
  if (!readAt) return '';
  const seconds = Math.floor((Date.now() - readAt) / 1000);
  return seconds < 8 ? 'Updated just now' : seconds < 90 ? `Updated ${seconds}s ago` : `Updated ${Math.floor(seconds / 60)}m ago`;
}

async function loadPage(options: { quiet?: boolean; scroll?: boolean } = {}): Promise<void> {
  const mine = ++asked;
  const quiet = options.quiet === true;
  if (!quiet) {
    turning = true;
    grid.setAttribute('aria-busy', 'true');
    grid.classList.add('is-turning');
  }
  try {
    const requestView = view;
    const [legacyFirst, catalog] = await Promise.all([api.tokenPage({...requestView,page:1}), import('../native-v33/catalog.mjs').catch(()=>null)]);
    const snapshot = catalog ? await catalog.nativeCatalog() : null;
    if (mine !== asked) return;
    const matches = catalog ? catalog.matchingNative(snapshot,requestView) : [];
    const window = catalogWindow(matches.length,legacyFirst.total,requestView.page,MARKET_PAGE_SIZE);
    const legacyRows: TokenSummary[] = [];
    if (window.legacyTake) {
      const first = Math.floor(window.legacyStart/MARKET_PAGE_SIZE)+1;
      const skip = window.legacyStart%MARKET_PAGE_SIZE;
      const pages = [first]; if (skip+window.legacyTake>MARKET_PAGE_SIZE) pages.push(first+1);
      for (const p of pages) legacyRows.push(...(p===1?legacyFirst:await api.tokenPage({...requestView,page:p})).tokens);
      legacyRows.splice(0,skip);legacyRows.splice(window.legacyTake);
    }
    const nativeRows = snapshot && catalog ? await catalog.catalogTokens(matches.slice(window.nativeStart,window.nativeEnd),snapshot) : [];
    const data: CatalogPage = {tokens:[...nativeRows,...legacyRows],total:window.total,pages:window.pages,page:window.page,size:window.size};
    if (mine === asked) byId('market-native-note').textContent = snapshot ? `${matches.length} native match${matches.length===1?'':'es'}, native first` : 'Native index unavailable. Meteora shown.';
    if (mine !== asked) return;
    shown = data;
    readAt = Date.now();
    updated.textContent = sinceRead();
    // A page past the end comes back as the last page: the address follows what is shown.
    if (data.page !== view.page) {
      view = { ...view, page: data.page };
      history.replaceState(null, '', address());
    }
    render(quiet);
    if (options.scroll) byId('market').scrollIntoView({ behavior: 'smooth', block: 'start' });
    // The first page of the default order is also what the scope is drawn from.
    if (view.page === 1 && !view.query && !view.pair && view.sort === 'hot') renderScope(legacyFirst.tokens);
  } catch {
    if (mine !== asked) return;
    // A refresh that fails leaves the page that is already on screen alone.
    if (!quiet || !shown) {
      shown = null;
      built = '';
      count.textContent = '— tokens';
      updated.textContent = '';
      pager.hidden = true;
      grid.setAttribute('aria-busy', 'false');
      grid.dataset.view = 'cards';
      if (!scopeFed) scopeDown();
      grid.innerHTML = ghostState('The listing did not answer', 'The server could not be reached, so there is nothing to show yet.<br><br><button class="btn flat" type="button" data-retry>Try again</button>');
    }
  } finally {
    if (mine === asked) {
      turning = false;
      grid.classList.remove('is-turning');
    }
  }
}

/** Moves to another view. `push` adds a step the Back button returns to. */
function go(next: MarketView, options: { push?: boolean; scroll?: boolean } = {}): void {
  view = next;
  if (options.push) history.pushState(null, '', address());
  else history.replaceState(null, '', address());
  syncControls();
  void loadPage({ scroll: options.scroll === true });
}

/* ---------------- The scope ---------------- */

/*
 * The drawing at the head of the page: the most traded Meteora tokens, each a
 * dot on the ring for how far along it is. Where a dot stands, how large it
 * is and whether it is filled are worked out in scope.ts from what the server
 * sent; this part only draws them and shows one of them in the panel beside.
 */

const scope = byId('scope');
const sky = document.getElementById('scope-sky');
const sweep = scope.querySelector<HTMLElement>('.orb-sweep');
const scopeNote = byId('scope-note');
const readout = byId('scope-readout');
const stepBack = byId<HTMLButtonElement>('ro-prev');
const stepOn = byId<HTMLButtonElement>('ro-next');

/** The tokens the scope was last drawn from, the most traded first. */
let scopeTokens: readonly TokenSummary[] = [];
/** What the dots were last built from. While it is the same, a refresh leaves them where they are. */
let scopeKey = '';
/** True once the scope has been given a list, whether or not there was anything on it. */
let scopeFed = false;
/** The token the panel beside the scope shows. */
let picked = '';
/** The tokens that have a dot on the scope now. One that is not among them arrives with a small entrance; the rest are redrawn where they stood. */
let onScope = new Set<string>();

const DAY_MS = 86_400_000;

/** A place on the drawing as a share of its width: the drawing is square, and 600 of its own units across. */
const share = (units: number): string => `${((units / SCOPE_SIZE) * 100).toFixed(3)}%`;

/**
 * The turning layer: the dots and the short lines to their tickers as one
 * drawing, then a blip and a ticker for each as elements of the page laid
 * over it. A browser turns the whole layer without drawing it again, keeps a
 * ticker level by turning it back, and plays a blip, all without redrawing
 * anything: a page that is left open does not keep the processor busy.
 */
function skyMarkup(dots: readonly ScopeDot[], arrived: ReadonlySet<string>): string {
  const drawn = dots
    .map((dot) => {
      const line = dot.tag ? `<line class="orb-tag-line" x1="${dot.tag.from.x}" y1="${dot.tag.from.y}" x2="${dot.tag.to.x}" y2="${dot.tag.to.y}"/>` : '';
      return `<g class="orb-dot is-${dot.trend}${arrived.has(dot.mint) ? ' is-new' : ''}" data-mint="${escapeHtml(dot.mint)}" transform="translate(${dot.x} ${dot.y})"><circle class="orb-dot-hit" r="${Math.max(17, dot.size + 7)}"/><circle class="orb-dot-body" r="${dot.size}"/>${line}</g>`;
    })
    .join('');
  // A blip is as wide as its dot and is timed by the dot's angle, which the styles read from `--a`.
  const blips = dots.map((dot) => `<i class="orb-ping" style="left:${share(dot.x)};top:${share(dot.y)};width:${share(dot.size * 2)};--a:${dot.angle}"></i>`).join('');
  const tickers = dots
    .map((dot) => (dot.tag ? `<span class="orb-tag" style="left:${share(dot.x + dot.tag.x)};top:${share(dot.y + dot.tag.y)}">$${escapeHtml(dot.symbol || '???')}</span>` : ''))
    .join('');
  return `<svg class="orb-sky-dots" viewBox="0 0 ${SCOPE_SIZE} ${SCOPE_SIZE}" focusable="false">${drawn}</svg>${blips}${tickers}`;
}

/** A small scope letters its tickers larger for its size, so they need more room. The styles change the type at the same width. */
const SMALL_SCOPE = 480;
const letterNow = (): number => (scope.clientWidth > 0 && scope.clientWidth < SMALL_SCOPE ? LETTER_SMALL : LETTER);

/**
 * How long the scope's turning has been running, in milliseconds. A dot that
 * is drawn later than the page has to join that turning where it is, not
 * start one of its own: the styles take this from every delay.
 */
function turningFor(): number {
  const running = sweep?.getAnimations?.()[0]?.currentTime;
  return typeof running === 'number' && Number.isFinite(running) ? running : 0;
}

function renderScope(tokens: readonly TokenSummary[]): void {
  scopeFed = true;
  scopeTokens = tokens.slice(0, SCOPE_LIMIT);
  const dots = placeDots(scopeTokens, Date.now(), letterNow());
  const key = JSON.stringify(dots.map((dot) => [dot.mint, dot.symbol, dot.ring, dot.angle, dot.size, dot.trend, dot.tag]));
  if (sky && key !== scopeKey) {
    scopeKey = key;
    // The market moves all the time: a dot changes size as its token changes place, or fills as its price turns.
    // Each such change redraws the layer as it stands. Only a token that was not on the scope before makes an entrance.
    const arrived = new Set(dots.map((dot) => dot.mint).filter((mint) => !onScope.has(mint)));
    onScope = new Set(dots.map((dot) => dot.mint));
    sky.style.setProperty('--since', `${Math.round(turningFor())}ms`);
    sky.innerHTML = skyMarkup(dots, arrived);
  }
  scope.dataset.state = dots.length > 0 ? 'ready' : 'empty';
  scopeNote.textContent =
    dots.length === 0
      ? 'No token has been launched on Meteora here yet, so the scope is empty.'
      : `${dots.length === 1 ? 'The one Meteora token listed here' : `The ${dots.length} most traded Meteora tokens of the last 24 hours`}, each on the ring for how far along its curve it is.`;
  if (!scopeTokens.some((token) => token.mint === picked)) picked = scopeTokens[0]?.mint ?? '';
  renderReadout();
}

/** The list could not be read and there is nothing drawn yet. A scope that is already drawn is left as it is. */
function scopeDown(): void {
  scope.dataset.state = 'down';
  scopeNote.textContent = 'The market could not be read, so the scope is empty.';
  renderReadout();
}

/** Shows one token of the scope in the panel beside it, and rings its dot. */
function renderReadout(): void {
  const place = scopeTokens.findIndex((token) => token.mint === picked);
  const token = scopeTokens[place];
  sky?.querySelectorAll('.orb-dot.is-picked').forEach((node) => node.classList.remove('is-picked'));
  stepBack.disabled = stepOn.disabled = scopeTokens.length < 2;
  if (!token) {
    readout.dataset.state = scopeFed || scope.dataset.state === 'down' ? 'empty' : 'waiting';
    scope.dataset.ring = '';
    setText('ro-ring', 'On the scope');
    setText('ro-rank', '—');
    setText('ro-sym', '—');
    setText('ro-name', scope.dataset.state === 'down' ? 'The market could not be read' : scopeFed ? 'Nothing to show yet' : 'Waiting for the market');
    for (const id of ['ro-art', 'ro-chg']) byId(id).innerHTML = '';
    for (const id of ['ro-cap', 'ro-vol', 'ro-price', 'ro-grad']) setText(id, '—');
    byId<HTMLAnchorElement>('ro-link').href = '#market';
    drawDial([], '');
    return;
  }
  readout.dataset.state = 'ready';
  sky?.querySelector(`[data-mint="${CSS.escape(token.mint)}"]`)?.classList.add('is-picked');
  const now = Date.now();
  const ring = SCOPE_RINGS.find((item) => item.id === ringOf(token, now));
  // The ring the token stands on is drawn brighter, and named above it in words.
  scope.dataset.ring = ring?.id ?? '';
  setText('ro-ring', ring?.meaning ?? 'On the scope');
  setText('ro-rank', `${place + 1} of ${scopeTokens.length}`);
  byId<HTMLAnchorElement>('ro-link').href = hrefOf(token);
  byId('ro-art').innerHTML = tokenArt(token);
  byId('ro-sym').innerHTML = symbolOf(token);
  byId('ro-name').innerHTML = nameOf(token);
  byId('ro-chg').innerHTML = change(token);
  byId('ro-cap').innerHTML = capShortHtml(token, CARD_CAP_FROM);
  byId('ro-vol').innerHTML = dayVolumeHtml(token);
  byId('ro-price').innerHTML = usdOfDecimal(token.price, token.pair.symbol, usdNow) !== null ? priceHtml(token.price, token.pair.symbol) : `${priceHtml(token.price)} <i>${escapeHtml(token.pair.symbol)}</i>`;
  setText('ro-grad', stageText(token));
  drawDial(token.spark ?? [], now - token.createdAt < DAY_MS ? 'since it was launched' : 'over the last 24 hours');
}

/** The small dial in the panel: the token's price, drawn clockwise from the oldest reading to now. */
function drawDial(points: readonly number[], span: string): void {
  const trace = dialTrace(points);
  byId('ro-trace').setAttribute('d', trace.path);
  // The two ends of the line are marked. With no line there is nothing to mark, and the marks are put away.
  const mark = (id: string, at: { x: number; y: number } | null): void => {
    const node = byId(id);
    node.setAttribute('visibility', at ? 'visible' : 'hidden');
    if (!at) return;
    node.setAttribute('cx', String(at.x));
    node.setAttribute('cy', String(at.y));
  };
  mark('ro-then', trace.then);
  mark('ro-now', trace.now);
  setText('ro-clock-note', trace.path ? `Its price ${span}, clockwise to now. Farther out is higher.` : span ? 'No price history to draw yet.' : 'A token’s price is drawn here, round the clock.');
}

/** Picks a token for the panel. `say` has a screen reader announce it: for a choice the visitor made, not for a refresh. */
function pick(mint: string, say: boolean): void {
  if (!scopeTokens.some((token) => token.mint === mint)) return;
  picked = mint;
  renderReadout();
  if (!say) return;
  const token = scopeTokens.find((item) => item.mint === mint);
  if (token) setText('ro-say', `${byId('ro-rank').textContent ?? ''}: $${token.symbol || '???'}, ${token.name || 'unnamed token'}`);
}

function step(by: number): void {
  if (scopeTokens.length === 0) return;
  const place = Math.max(0, scopeTokens.findIndex((token) => token.mint === picked));
  const next = scopeTokens[(place + by + scopeTokens.length) % scopeTokens.length];
  if (next) pick(next.mint, true);
}

stepBack.addEventListener('click', () => step(-1));
stepOn.addEventListener('click', () => step(1));

// Under a pointer a dot is picked as it is passed over, and a press opens it. Under a finger the first touch picks and the second opens.
sky?.addEventListener('pointerover', (event) => {
  if (event.pointerType === 'touch') return;
  const mint = (event.target as Element).closest<SVGGElement>('.orb-dot')?.dataset.mint;
  if (mint && mint !== picked) pick(mint, false);
});
sky?.addEventListener('click', (event) => {
  const mint = (event.target as Element).closest<SVGGElement>('.orb-dot')?.dataset.mint;
  if (!mint) return;
  if (mint !== picked) {
    pick(mint, false);
    return;
  }
  const token = scopeTokens.find((item) => item.mint === mint);
  if (token) location.assign(hrefOf(token));
});

// A window made narrow or wide enough to change the size of the lettering has the tickers placed again for it.
if ('ResizeObserver' in window) {
  let lettered = letterNow();
  new ResizeObserver(() => {
    if (letterNow() === lettered) return;
    lettered = letterNow();
    if (scopeFed) renderScope(scopeTokens);
  }).observe(scope);
}

async function loadScope(): Promise<void> {
  try {
    renderScope((await api.tokenPage({ page: 1, sort: 'hot', query: '' })).tokens);
  } catch {
    if (!scopeFed) scopeDown();
  }
}

/* ---------------- Controls ---------------- */

viewToggle.querySelectorAll<HTMLButtonElement>('[data-view]').forEach((button) => {
  const kind = button.dataset.view as Layout;
  button.innerHTML = icon(LAYOUT_ICONS[kind]);
  button.addEventListener('click', () => setLayout(kind));
});

sortTabs.addEventListener('click', (event) => {
  const button = (event.target as HTMLElement).closest<HTMLButtonElement>('button[data-sort]');
  if (!button) return;
  const sort = button.dataset.sort as TokenSort;
  if (sort !== view.sort) go({ ...view, sort, page: 1 }, { push: true });
});

pairFilter.addEventListener('click', (event) => {
  const button = (event.target as HTMLElement).closest<HTMLButtonElement>('button[data-pair]');
  if (!button) return;
  const pair = button.dataset.pair ?? '';
  if (pair !== view.pair) go({ ...view, pair, page: 1 }, { push: true });
});

pager.addEventListener('click', (event) => {
  const button = (event.target as HTMLElement).closest<HTMLButtonElement>('button[data-page]');
  if (!button || button.disabled) return;
  const page = Number(button.dataset.page);
  if (!Number.isInteger(page) || page < 1 || page === view.page) return;
  go({ ...view, page }, { push: true, scroll: true });
});

grid.addEventListener('click', (event) => {
  const target = event.target as HTMLElement;
  if (target.closest('[data-clear-search]')) {
    search.value = '';
    go({ ...view, query: '', page: 1 }, { push: true });
    search.focus();
    return;
  }
  if (target.closest('[data-clear-pair]')) {
    go({ ...view, pair: '', page: 1 }, { push: true });
    return;
  }
  if (target.closest('[data-retry]')) {
    void loadPage();
    return;
  }
  const sorter = target.closest<HTMLButtonElement>('button[data-sort]');
  if (sorter) {
    const sort = sorter.dataset.sort as TokenSort;
    if (sort !== view.sort) go({ ...view, sort, page: 1 }, { push: true });
    return;
  }
  // Anywhere on a table row opens the token. Its own link is left to behave as a link, so it can open in a new tab.
  const line = target.closest<HTMLElement>('tr[data-href]');
  if (line && !target.closest('a, button') && !window.getSelection()?.toString()) location.assign(line.dataset.href ?? '/');
});

for (const row of SCROLLERS) {
  row.addEventListener('scroll', markStrips, { passive: true });
  if ('ResizeObserver' in window) new ResizeObserver(markStrips).observe(row);
}

// A wide field says what can be searched for; a narrow one has room for two words, the narrowest for one.
const narrowScreen = matchMedia('(max-width: 820px)');
const smallScreen = matchMedia('(max-width: 359px)');
const hintSearch = (): void => {
  search.placeholder = smallScreen.matches ? 'Search' : narrowScreen.matches ? 'Search tokens' : 'Search ticker, name or address';
};
// An older Safari has the query and not this way of listening to it; the hint is then set once.
narrowScreen.addEventListener?.('change', hintSearch);
smallScreen.addEventListener?.('change', hintSearch);
hintSearch();

search.addEventListener('input', () => {
  window.clearTimeout(searchTimer);
  // Wait for a pause in the typing, then ask once.
  searchTimer = window.setTimeout(() => {
    const query = search.value.trim().slice(0, 64);
    if (query !== view.query) go({ ...view, query, page: 1 });
  }, 280);
});

// "/" goes to the search, as it does on most sites that have one; Escape leaves it.
document.addEventListener('keydown', (event) => {
  const typing = event.target instanceof HTMLElement && (event.target.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(event.target.tagName));
  if (event.key === '/' && !typing && !event.ctrlKey && !event.metaKey && !event.altKey) {
    event.preventDefault();
    search.focus();
    search.select();
  } else if (event.key === 'Escape' && event.target === search) {
    search.blur();
  }
});

/**
 * The pair filter lists the pair tokens that are in use on this site. With SOL
 * alone in use there is nothing to choose between, so the control stays hidden.
 */
function renderPairFilter(status: StatusResponse | null): void {
  const inUse = (status?.pairs ?? []).filter((pair) => pair.problem === null);
  // A pair named in the address stays selectable even when the site does not know it: the answer is then an empty list.
  const ids = [...new Set([...inUse.map((pair) => pair.id), ...(view.pair ? [view.pair] : [])])];
  const wanted = inUse.length > 1 || view.pair !== '';
  pairFilter.hidden = !wanted;
  pairFilter.innerHTML = wanted
    ? `<button type="button" data-pair="" aria-pressed="false">All pairs</button>${ids
        .map((id) => `<button type="button" data-pair="${escapeHtml(id)}" aria-pressed="false">${escapeHtml(inUse.find((pair) => pair.id === id)?.symbol ?? id)}</button>`)
        .join('')}`
    : '';
  syncControls();
  revealChoice();
}

window.addEventListener('popstate', () => {
  view = readMarketView(location.search);
  search.value = view.query;
  syncControls();
  revealChoice();
  void loadPage();
});

/** Fills a gauge's arc to so many hundredths of it. One that has nothing to show is left as the bare rail. */
function gauge(id: string, hundredths: number): void {
  const arc = byId(id);
  arc.style.strokeDasharray = `${hundredths} 100`;
  arc.toggleAttribute('data-none', hundredths <= 0);
}

async function loadStats(): Promise<void> {
  try {
    const stats = await api.stats();
    // In SOL terms. With more than one pair token in use the other pairs count at their sizing rate, hence "about".
    const about = multiPair ? '≈ ' : '';
    const inSol = (lamports: string | undefined): string => {
      const dollars = usdOfLamports(lamports ?? '0', usdNow);
      return dollars !== null ? `${about}${escapeHtml(dollars)}` : `${about}${escapeHtml(compactSol(lamports ?? '0'))} <i>SOL</i>`;
    };
    // Only the shares are worked out from these, never an amount that is shown: a float's sixteen digits are plenty for a share.
    const volume = Number(stats.volumeLamports ?? '0');
    const day = Number(stats.volume24hLamports ?? '0');
    const fees = Number(stats.feeLamports ?? '0');

    setText('s-tokens', stats.tokens.toLocaleString());
    setText('s-graduated', stats.graduated.toLocaleString());
    const graduated = percentText(stats.graduated, stats.tokens);
    setText('s-graduated-share', graduated ? `, ${graduated} of them` : '');
    gauge('g-graduated', arcShare(stats.graduated, stats.tokens));

    // Everything traded here in the last day, and what part that is of everything traded since each token's launch.
    byId('s-day').innerHTML = inSol(stats.volume24hLamports);
    byId('s-volume').innerHTML = inSol(stats.volumeLamports);
    setText('s-day-share', percentText(day, volume) ?? '—');
    gauge('g-day', arcShare(day, volume));

    // What traders have paid in fees, and where that puts the average between the lowest tier and the highest.
    byId('s-fees').innerHTML = inSol(stats.feeLamports);
    setText('s-fee-rate', percentText(fees, volume) ?? '—');
    gauge('g-fee', volume > 0 ? arcBetween(fees / volume, 0.02, 0.04) : 0);

    byId('s-reserve').innerHTML = inSol(stats.reserveLamports);
  } catch {
    if (!shown) for (const id of ['s-tokens', 's-graduated', 's-day', 's-volume', 's-day-share', 's-fees', 's-fee-rate', 's-reserve']) setText(id, '—');
  }
}

async function load(): Promise<void> {
  search.value = view.query;
  grid.dataset.view = layout;
  syncControls();
  const status = await mountRuntime();
  const banner = setupMessage(status);
  if (banner) {
    const node = byId('setup-banner');
    node.innerHTML = banner;
    node.hidden = false;
  }
  multiPair = (status?.pairs ?? []).filter((pair) => pair.problem === null).length > 1;
  renderPairFilter(status);
  // The price of SOL is waited for a moment only: a page of markets is not held up by it, and the next reading of the
  // list (every fifteen seconds) is in dollars once the price is here.
  const price = askUsd().then((usd) => {
    usdNow = usd;
  });
  await Promise.race([price, new Promise((resolve) => window.setTimeout(resolve, 1200))]);
  await Promise.all([loadPage(), loadStats()]);
  // Anywhere but the first page of the default order, the scope asks for its own list.
  if (!scopeFed) void loadScope();
}

void load();

window.setInterval(() => {
  if (document.hidden) return;
  if (!turning) void loadPage({ quiet: true });
  void loadStats();
}, 15_000);

window.setInterval(() => {
  if (document.hidden) return;
  void loadScope();
}, 60_000);

// "3m" keeps counting between refreshes, and so does how long ago the list was read.
window.setInterval(() => {
  if (document.hidden) return;
  updated.textContent = sinceRead();
}, 5_000);

window.setInterval(() => {
  if (document.hidden) return;
  grid.querySelectorAll<HTMLElement>('[data-age]').forEach((node) => {
    node.textContent = ageText(Number(node.dataset.age));
  });
}, 30_000);
