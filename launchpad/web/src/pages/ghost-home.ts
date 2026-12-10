/**
 * The front page of this site where the GHOST engine is its one way to
 * launch a token, in the shape of a launchpad: what to do first, the wallet
 * in use beside it, four figures of the market, and under them every token
 * as a card, to be ordered, picked and searched.
 *
 * The cards are the engine's markets, read from the ledger, and before them
 * the tokens of an earlier time this site still shows. A card is built of
 * text: nothing a creator typed becomes markup, and a link a creator typed
 * is a link only where it is a plain https address. What a market is worth
 * and how much of its curve is complete, the page asks of the service, a
 * market at a time and only so many of them: in steps, and rounded
 * (`../ghost-pad.ts`).
 *
 * Where the setting is off, this page is a preview at its own address, and
 * says so.
 */
import '../ghost-engine.css';
import '../ghost-pad.css';
import { decimalText } from '../format.js';
import { type ListedRow, EngineUnavailable, countWords as listedWords, listMarkets, shownRow } from '../ghost-engine-markets.js';
import { type KeptFigures, type KeptToken, askKeptAnswer, askLaunches, marketPage, readKept, readKeptFigures, stageWords, tokenPage } from '../ghost-engine-only.js';
import { watchStage } from '../ghost-engine-stage.js';
import {
  CARDS_A_TIME, METER_STEPS, MOST_VIEWS, type PadCard, type PadFilter, type PadSort, type PadView, VIEWS_A_QUESTION, askViews, badgeWords, countWords, meterSteps, meterWords, orderCards, pickCards, readFilter, readSort,
  tilesOf, valuedWords, worthWords,
} from '../ghost-pad.js';
import { icon } from '../icons.js';
import { addressAngle, spreadAngles } from '../scope.js';
import { onWalletAnnounced } from '../session-bus.js';
import { mountRuntime } from '../shell.js';
import { byId, deterministicAvatar, initShell, setText, short } from '../ui.js';
import { NO_USD, type Usd, askUsd, usdNote, usdText } from '../usd.js';
import { activeAddress, activeWallet, hasVault } from '../vault.js';

initShell('market');
void mountRuntime();

/** A card, and what the page needs beside it to draw one. */
interface Shown extends PadCard {
  /** Where the card leads: the market's page, or the page a kept token had. */
  readonly href: string;
  /** The short word for where it trades, and the sentence for where it stands. */
  readonly where: string;
  readonly stands: string;
  /** Two more figures of a kept token, as this site has them. */
  readonly volume?: string;
  readonly change?: number | null;
  readonly price?: string;
  /** The fee, the creator and the link of an engine market, as texts. */
  readonly fee?: string;
  readonly creator?: string;
  readonly link?: string;
  readonly follow?: string | null;
}

let keptRows: ReadonlyArray<{ readonly token: KeptToken; readonly figures: KeptFigures | undefined }> = [];
let engineRows: readonly ListedRow[] = [];
let engineCount: number | null = null;
let usdNow: Usd = NO_USD;
/** What the service showed of a market, by its token's address. Asked once for each, and again when the list is read again. */
const views = new Map<string, PadView>();
/** True once the service said it is not there, or that this visitor asks too often: it is not asked again until the list is. */
let viewsQuiet = false;

let sort: PadSort = 'new';
let filter: PadFilter = 'all';
let query = '';
let showing = CARDS_A_TIME;

const cardsBox = byId<HTMLUListElement>('home-cards');
const again = byId<HTMLButtonElement>('home-markets-again');
const more = byId<HTMLButtonElement>('home-more');

function part(tag: 'span' | 'code' | 'strong' | 'b' | 'small', className: string, text: string): HTMLElement {
  const node = document.createElement(tag);
  if (className) node.className = className;
  node.textContent = text;
  return node;
}

/** What a kept token is worth, in SOL: its own figure where it is priced in SOL, through the price of SOL where it is priced in dollars. */
function keptWorthSol(figures: KeptFigures | undefined): number | null {
  if (!figures || figures.cap === '') return null;
  const cap = Number(figures.cap);
  if (!Number.isFinite(cap) || cap < 0) return null;
  if (figures.pair === 'SOL') return cap;
  return (figures.pair === 'USDC' || figures.pair === 'USDT') && usdNow.solUsd !== null ? cap / usdNow.solUsd : null;
}

/**
 * An amount of what a kept token is priced in, as a page writes it: in dollars where it can, otherwise in its pair.
 * `text` is the amount as a decimal number written out, which is what is shown where there is no price of SOL.
 */
function keptAmount(text: string, pair: string): string {
  const amount = Number(text);
  if (!/^\d+(\.\d+)?$/.test(text) || !Number.isFinite(amount)) return '';
  if (pair === 'USDC' || pair === 'USDT') return usdText(amount);
  if (pair === 'SOL' && usdNow.solUsd !== null) return usdText(amount * usdNow.solUsd);
  return `${decimalText(text)} ${pair}`;
}

/** Every card of the page, as the lists and the views were last read. */
function cards(): Shown[] {
  const kept = keptRows.map(({ token, figures }): Shown => {
    const volume = figures && /^\d{1,30}$/.test(figures.volume24h) ? keptAmount((Number(figures.volume24h) / 10 ** figures.decimals).toFixed(6), figures.pair) : '';
    return {
      mint: token.mint,
      symbol: token.symbol,
      name: token.name,
      kind: 'kept',
      state: token.stage === 'graduated' ? 'pool' : 'curve',
      created: null,
      worthSol: keptWorthSol(figures),
      progress: null,
      href: tokenPage(token.mint),
      where: token.stage === 'graduated' ? 'Meteora pool' : token.stage === 'migrating' ? 'Moving to a pool' : 'Meteora curve',
      stands: stageWords(token.stage),
      volume,
      change: figures?.change24h ?? null,
      price: keptAmount(token.price, token.pair) === '' ? '' : `${keptAmount(token.price, token.pair)} a token`,
    };
  });
  const engine = engineRows.map((row): Shown => {
    const shown = shownRow(row);
    const view = views.get(row.mint);
    return {
      mint: row.mint,
      symbol: shown.symbol,
      name: shown.name,
      kind: 'engine',
      state: row.state,
      created: BigInt(row.created),
      worthSol: view?.shown ? view.worthSol : null,
      progress: row.state === 'pool' ? 1 : view?.shown ? view.progress : null,
      href: marketPage(row.mint),
      where: badgeWords(row.state),
      stands: shown.state,
      fee: shown.fee,
      creator: shown.creator,
      link: shown.link,
      follow: shown.follow,
    };
  });
  return [...kept, ...engine];
}

/** The steps of a curve: twenty marks that rise, the lit ones for what is complete. */
function meter(card: PadCard): HTMLElement {
  const lit = meterSteps(card);
  const box = document.createElement('span');
  box.className = 'pad-meter';
  box.setAttribute('role', 'img');
  box.setAttribute('aria-label', card.state === 'pool' ? 'Its curve is complete' : card.state === 'created' ? 'Not open yet' : card.progress === null ? 'On its curve' : `${meterWords(card).replace('Curve ', '')} of its curve is complete`);
  for (let n = 0; n < METER_STEPS; n += 1) {
    const step = document.createElement('i');
    step.style.setProperty('--n', String(n));
    if (n < lit) step.className = 'on';
    box.append(step);
  }
  return box;
}

function avatar(mint: string): HTMLElement {
  const holder = document.createElement('span');
  holder.className = 'token-avatar pad-avatar';
  holder.setAttribute('aria-hidden', 'true');
  // The mark is drawn from a number made of the address: nothing of the address, and nothing a creator typed, is in it.
  holder.innerHTML = deterministicAvatar(mint);
  return holder;
}

function figure(label: string, value: string, className = ''): HTMLElement {
  const box = document.createElement('span');
  box.className = `pad-figure ${className}`.trim();
  box.append(part('small', '', label), part('b', '', value));
  return box;
}

function cardNode(card: Shown): HTMLLIElement {
  const item = document.createElement('li');
  item.className = 'pad-card';
  item.dataset['mint'] = card.mint;
  item.dataset['kind'] = card.kind;
  item.dataset['state'] = card.state;

  const link = document.createElement('a');
  link.className = 'pad-card-link engine-market-show';
  link.href = card.href;
  link.setAttribute('aria-label', card.kind === 'kept' ? `Open the page of ${card.symbol}, ${card.mint}` : `Open the market of ${card.symbol}, ${card.mint}`);
  const names = document.createElement('span');
  names.className = 'pad-card-names';
  names.append(part('strong', 'engine-market-symbol', card.symbol), part('span', 'engine-market-name', card.name));
  link.append(avatar(card.mint), names);

  const badge = part('span', 'pad-badge engine-market-chip', card.where);
  badge.title = card.stands;

  const figures = document.createElement('div');
  figures.className = 'pad-card-figures';
  figures.append(figure('Market value', worthWords(card.worthSol, usdNow), 'pad-card-value'));
  if (card.kind === 'engine') figures.append(figure('Fee', (card.fee ?? '').replace(' fee', '')));
  else if (card.volume) figures.append(figure('Volume, 24h', card.volume));

  const curve = document.createElement('div');
  curve.className = 'pad-card-curve';
  const words = part('span', 'pad-meter-words', meterWords(card));
  curve.append(meter(card), words);

  const foot = document.createElement('div');
  foot.className = 'pad-card-foot';
  if (card.kind === 'engine') {
    foot.append(part('span', 'engine-market-creator', card.creator ?? ''), part('span', 'engine-market-state', card.stands));
  } else {
    if (card.price) foot.append(part('span', 'engine-market-price', card.price));
    if (typeof card.change === 'number' && Number.isFinite(card.change) && Math.abs(card.change) >= 0.05) {
      const up = card.change > 0;
      const change = part('span', `pad-change ${up ? 'is-up' : 'is-down'}`, `${up ? '▲' : '▼'} ${Math.abs(card.change).toFixed(1)}%`);
      change.setAttribute('aria-label', `${up ? 'Up' : 'Down'} ${Math.abs(card.change).toFixed(1)}% in a day`);
      foot.append(change);
    }
    foot.append(part('span', 'engine-market-state', card.stands));
  }

  item.append(link, badge, figures, curve, foot, part('code', 'engine-market-mint', card.mint));
  if (card.kind === 'engine' && card.link) {
    if (!card.follow) item.append(part('span', 'engine-market-link', card.link));
    else {
      const out = document.createElement('a');
      out.className = 'engine-market-link';
      out.href = card.follow;
      out.rel = 'noopener noreferrer nofollow';
      out.target = '_blank';
      out.textContent = card.link;
      item.append(out);
    }
  }
  return item;
}

/** The small radar: one dot for every token, nearer the middle once its curve is complete. */
function paintRadar(all: readonly PadCard[]): void {
  const dots = all.slice(0, 60).map((card) => ({ mint: card.mint, ring: card.state === 'pool' ? 36 : card.state === 'curve' ? 64 : 92, angle: 0 }));
  for (const ring of [36, 64, 92]) {
    const on = dots.filter((dot) => dot.ring === ring);
    const angles = spreadAngles(on.map((dot) => addressAngle(dot.mint)), ring === 36 ? 40 : 18);
    on.forEach((dot, n) => {
      dot.angle = angles[n] ?? 0;
    });
  }
  byId('home-dots').replaceChildren(
    ...dots.map((dot) => {
      const node = document.createElement('i');
      const radians = (dot.angle * Math.PI) / 180;
      node.className = dot.ring === 36 ? 'is-pool' : dot.ring === 64 ? 'is-curve' : 'is-new';
      node.style.left = `${(50 + (dot.ring / 2) * Math.sin(radians)).toFixed(2)}%`;
      node.style.top = `${(50 - (dot.ring / 2) * Math.cos(radians)).toFixed(2)}%`;
      return node;
    }),
  );
  byId('home-radar').dataset['state'] = dots.length > 0 ? 'ready' : 'empty';
}

function paintTiles(all: readonly PadCard[]): void {
  const read = engineCount !== null || keptRows.length > 0;
  const tiles = tilesOf(all, engineCount);
  setText('home-n', read ? String(tiles.tokens) : '—');
  setText('home-on-curve', read ? String(tiles.onCurve) : '—');
  setText('home-in-pool', read ? String(tiles.inPool) : '—');
  setText('home-cap', worthWords(tiles.worthSol, usdNow));
  const note = byId('home-cap-note');
  const words = valuedWords(tiles);
  note.textContent = words;
  note.hidden = words === '';
  const usd = byId('home-usd-note');
  const said = usdNote(usdNow);
  usd.textContent = said === '' ? '' : `${said} A market is made, traded and paid in SOL.`;
  usd.hidden = said === '';
}

/** The newest market of the engine, in a line of its own over the cards. */
function paintNewest(all: readonly Shown[]): void {
  const strip = byId<HTMLAnchorElement>('home-newest');
  const newest = orderCards(all.filter((card) => card.kind === 'engine'), 'new')[0];
  strip.hidden = newest === undefined;
  if (!newest) return;
  strip.href = newest.href;
  strip.setAttribute('aria-label', `The newest launch: ${newest.symbol}, ${newest.mint}`);
  byId('home-newest-art').innerHTML = deterministicAvatar(newest.mint);
  setText('home-newest-symbol', newest.symbol);
  setText('home-newest-name', newest.name);
  setText('home-newest-state', newest.stands);
  setText('home-newest-value', newest.worthSol === null ? '' : worthWords(newest.worthSol, usdNow));
}

function paintList(all: readonly Shown[]): void {
  const fit = pickCards(orderCards(all, sort), filter, query);
  const shown = fit.slice(0, showing);
  cardsBox.replaceChildren(...shown.map(cardNode));
  more.hidden = fit.length <= shown.length;
  more.textContent = `Show ${Math.min(CARDS_A_TIME, fit.length - shown.length)} more`;
  const read = engineCount !== null || keptRows.length > 0;
  setText('home-count', read ? countWords(fit.length, all.length) : 'Reading…');
  const empty = byId('home-empty');
  empty.hidden = !read || fit.length > 0;
  empty.textContent = all.length === 0 ? 'No token has been launched here yet. The first one can be yours.' : 'No token fits. Clear the search, or pick All.';
}

let waiting = 0;
/** Draws the page from what is known, once for however many things changed in this moment. */
function later(): void {
  if (waiting !== 0) return;
  waiting = requestAnimationFrame(() => {
    waiting = 0;
    paint();
  });
}

function paint(): void {
  const all = cards();
  paintRadar(all);
  paintTiles(all);
  paintNewest(all);
  paintList(all);
  byId('home-kept-note').hidden = keptRows.length === 0;
}

function why(error: unknown, what: string): string {
  const code = error instanceof EngineUnavailable ? error.code : '';
  return code === 'ENGINE_NOT_CONNECTED' ? 'The GHOST engine is not connected to this site. Nothing can be listed.' : code === 'RATE_LIMIT' ? 'Asked too often. Wait a minute.' : what;
}

/**
 * Asks this site what the newest open markets are shown to be worth: one question for as many as a question
 * holds, the newest first, and a second for the rest. A card without an answer shows none.
 */
async function readViews(): Promise<void> {
  const need = engineRows.filter((row) => row.state !== 'created').slice(0, MOST_VIEWS).filter((row) => !views.has(row.mint));
  for (let from = 0; from < need.length && !viewsQuiet; from += VIEWS_A_QUESTION) {
    try {
      const answers = await askViews(need.slice(from, from + VIEWS_A_QUESTION).map((row) => row.mint));
      for (const [mint, view] of answers) if (view !== null) views.set(mint, view);
      later();
    } catch (error) {
      // Not there, or asked too often: the next question would be answered the same way.
      const code = error instanceof EngineUnavailable ? error.code : '';
      if (code === 'ENGINE_NOT_CONNECTED' || code === 'ENGINE_UNAVAILABLE' || code === 'RATE_LIMIT' || code === 'NO_ANSWER') viewsQuiet = true;
    }
  }
}

async function readKeptTokens(): Promise<void> {
  let launches;
  try {
    launches = await askLaunches();
  } catch {
    // A site that does not say how tokens are launched on it shows this page as a preview.
    byId('home-preview').hidden = false;
    return;
  }
  byId('home-preview').hidden = launches.engineOnly;
  if (!launches.engineOnly || launches.kept.length === 0) return;
  try {
    const answer = await askKeptAnswer(launches.kept);
    const kept = readKept(answer, launches.kept);
    const figures = readKeptFigures(answer, launches.kept);
    keptRows = kept.map((token) => ({ token, figures: figures.get(token.mint) }));
  } catch {
    keptRows = [];
  }
  later();
}

async function readMarkets(): Promise<void> {
  again.disabled = true;
  setText('home-markets-state', 'Reading…');
  try {
    const answer = await listMarkets();
    engineRows = answer.markets;
    engineCount = answer.count;
    setText('home-markets-state', listedWords(answer));
  } catch (error) {
    engineRows = [];
    engineCount = null;
    setText('home-markets-state', why(error, 'The list could not be read.'));
  } finally {
    again.disabled = false;
  }
  later();
  void readViews();
}

/* ---------------- The keys over the cards ---------------- */

function press(group: HTMLElement, pressed: HTMLElement): void {
  for (const button of group.querySelectorAll('button')) button.setAttribute('aria-pressed', String(button === pressed));
}

const sorts = byId('home-sorts');
sorts.addEventListener('click', (event) => {
  const button = (event.target as HTMLElement).closest<HTMLButtonElement>('button[data-sort]');
  if (!button) return;
  sort = readSort(button.dataset['sort']);
  press(sorts, button);
  showing = CARDS_A_TIME;
  paint();
});

const filters = byId('home-filters');
filters.addEventListener('click', (event) => {
  const button = (event.target as HTMLElement).closest<HTMLButtonElement>('button[data-filter]');
  if (!button) return;
  filter = readFilter(button.dataset['filter']);
  press(filters, button);
  showing = CARDS_A_TIME;
  paint();
});

byId<HTMLInputElement>('home-search').addEventListener('input', (event) => {
  query = (event.target as HTMLInputElement).value;
  showing = CARDS_A_TIME;
  paint();
});

const VIEW_KEY = 'pcf.pad.view';
const layouts = byId('home-views');
function showLayout(layout: 'cards' | 'rows'): void {
  cardsBox.dataset['view'] = layout;
  for (const button of layouts.querySelectorAll<HTMLButtonElement>('button[data-view]')) button.setAttribute('aria-pressed', String(button.dataset['view'] === layout));
}
for (const button of layouts.querySelectorAll<HTMLButtonElement>('button[data-view]')) button.innerHTML = icon(button.dataset['view'] === 'rows' ? 'rows' : 'cards');
layouts.addEventListener('click', (event) => {
  const button = (event.target as HTMLElement).closest<HTMLButtonElement>('button[data-view]');
  if (!button) return;
  const layout = button.dataset['view'] === 'rows' ? 'rows' : 'cards';
  showLayout(layout);
  try {
    localStorage.setItem(VIEW_KEY, layout);
  } catch {
    // The choice then lasts for this page only.
  }
});
try {
  showLayout(localStorage.getItem(VIEW_KEY) === 'rows' ? 'rows' : 'cards');
} catch {
  showLayout('cards');
}

more.addEventListener('click', () => {
  showing += CARDS_A_TIME;
  paint();
});

byId<HTMLFormElement>('home-markets-form').addEventListener('submit', (event) => {
  event.preventDefault();
  // Read again, and ask again what the markets are worth.
  views.clear();
  viewsQuiet = false;
  void readMarkets();
});

/* ---------------- The wallet in use ---------------- */

let walletShown = '';
/** What everyone can see of the wallet in use: its SOL, and how many tokens it holds. Asked when the wallet changes. */
function paintWallet(): void {
  const box = byId('home-wallet');
  const address = activeAddress();
  const name = byId('home-wallet-name');
  if (!address) {
    walletShown = '';
    const locked = hasVault();
    box.dataset['state'] = locked ? 'locked' : 'none';
    name.hidden = true;
    setText('home-wallet-sol', '—');
    setText('home-wallet-held', '—');
    setText('home-wallet-state', locked ? 'Your wallet is locked. The button at the top of the page unlocks it.' : 'No wallet is open in this tab. One is made on the wallet page, and stays in this browser.');
    return;
  }
  const wallet = activeWallet();
  name.hidden = false;
  name.textContent = wallet && wallet.name !== 'Wallet 1' ? wallet.name : short(address);
  name.title = address;
  box.dataset['state'] = 'open';
  if (walletShown === address) return;
  walletShown = address;
  setText('home-wallet-sol', '…');
  setText('home-wallet-held', '…');
  setText('home-wallet-state', 'What everyone can see of this wallet. What it holds in the shielded pool is on the wallet page.');
  void (async () => {
    try {
      const heavy = await import('../wallet-pop-data.js');
      const held = await heavy.readPublic(address);
      if (walletShown !== address) return;
      setText('home-wallet-sol', `${held.sol} SOL`);
      setText('home-wallet-held', held.assets.length === 1 ? '1 token' : `${held.assets.length} tokens`);
    } catch {
      if (walletShown !== address) return;
      setText('home-wallet-sol', '—');
      setText('home-wallet-held', '—');
      setText('home-wallet-state', 'The balance could not be read. The wallet page reads it again.');
    }
  })();
}
onWalletAnnounced(paintWallet);
paintWallet();

/* ---------------- As the page opens ---------------- */

paint();
void askUsd().then((usd) => {
  usdNow = usd;
  later();
});
void readKeptTokens();
void readMarkets();
// Where the engine stands on the ledger, in the sentence this page carries: asked once, as the page opens.
watchStage();
