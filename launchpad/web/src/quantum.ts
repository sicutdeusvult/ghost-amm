/**
 * The quantum-safe key exchange, put in front of the visitor.
 *
 * On a first visit a notice opens over the page. It has to be read to its end
 * and accepted before the site can be used. It says what the key exchange of
 * the visitor's connection protects and what it does not, and at its top it
 * reads back how THIS connection was keyed, from the hosting edge that took
 * it. Nothing is said to be in use that was not read back as in use.
 *
 * What it keeps: one line in this browser's storage, saying which words were
 * accepted and when. What it sends: nothing. The one request it makes is to
 * this site's own address, for the edge's account of the connection, and of
 * that account it reads the key exchange and the protocol and drops the rest.
 *
 * The footer's link opens the same notice again, to be read without being
 * asked anything. The words are in `quantum-words.ts`, where they are tested.
 *
 * This file loads no SDK: `initShell` in `ui.ts` starts it on every page.
 */

import './quantum.css';

import { type ConnectionReading, readEdgeTrace } from '../../shared/src/quantum.js';
import { NOTICE, NOTICE_DOCS_PATH, type Unread, acceptedLine, readAcceptance, readingWords, writeAcceptance } from './quantum-words.js';

/** Where a Cloudflare edge, which is what this site is hosted behind, describes the connection a request came in on. */
const TRACE_PATH = '/cdn-cgi/trace';
const TRACE_TIMEOUT_MS = 6_000;

/** The one thing kept: which words were accepted in this browser, and when. */
const ACCEPTED_KEY = 'pcf.quantum.notice';

type Mode = 'gate' | 'review';

/* ---------------- What was accepted ---------------- */

/** For a browser that refuses storage: the acceptance then lasts as long as the page does. */
let acceptedHere: string | null = null;

function storedAcceptance(): string | null {
  for (const store of [() => localStorage, () => sessionStorage]) {
    try {
      const value = store().getItem(ACCEPTED_KEY);
      if (value) return value;
    } catch {
      // Storage is blocked or full. The next place is tried.
    }
  }
  return acceptedHere;
}

function keepAcceptance(value: string): void {
  acceptedHere = value;
  for (const store of [() => localStorage, () => sessionStorage]) {
    try {
      store().setItem(ACCEPTED_KEY, value);
      return;
    } catch {
      // Tried in the tab's own storage next, and failing that kept for this page only.
    }
  }
}

/** True until today's words have been accepted in this browser. */
export function quantumNoticePending(): boolean {
  return readAcceptance(storedAcceptance()) === null;
}

/* ---------------- Reading the connection back ---------------- */

/**
 * How this page's connection was keyed, as the edge that took it says.
 * Asked again each time the notice opens: what it shows is a reading, not a
 * memory of one.
 */
export async function readConnection(): Promise<ConnectionReading | Unread> {
  if (location.protocol !== 'https:') return 'not-https';
  const controller = new AbortController();
  const timer = window.setTimeout(() => controller.abort(), TRACE_TIMEOUT_MS);
  try {
    // Asked the way `api.ts` asks everything, without credentials: a browser that keeps such
    // requests on a connection of their own is then read on the one the relay's traffic uses.
    const response = await fetch(TRACE_PATH, { cache: 'no-store', credentials: 'omit', redirect: 'error', signal: controller.signal });
    if (!response.ok) return 'unavailable';
    // The answer also names the visitor's address and browser. Neither is read, kept or shown.
    return readEdgeTrace(await response.text()) ?? 'unavailable';
  } catch {
    return 'unavailable';
  } finally {
    window.clearTimeout(timer);
  }
}

/* ---------------- The notice ---------------- */

interface Parts {
  readonly dialog: HTMLDialogElement;
  readonly scroll: HTMLElement;
  readonly title: HTMLElement;
  readonly reading: HTMLElement;
  readonly pill: HTMLElement;
  readonly readout: HTMLElement;
  readonly spoken: HTMLElement;
  readonly note: HTMLElement;
  readonly recordingNote: HTMLElement;
  readonly more: HTMLElement;
  readonly agreeRow: HTMLElement;
  readonly agree: HTMLInputElement;
  readonly accepted: HTMLElement;
  readonly hint: HTMLElement;
  readonly leave: HTMLButtonElement;
  readonly accept: HTMLButtonElement;
  readonly close: HTMLButtonElement;
  readonly corner: HTMLButtonElement;
}

let parts: Parts | null = null;
let mode: Mode = 'review';
/** True once the end of the text has been on screen. It stays true: scrolling back up takes nothing away. */
let reachedEnd = false;
/** Goes up with every opening, so a reading that comes back late is not written into a later one. */
let round = 0;
let started = false;

function el<K extends keyof HTMLElementTagNameMap>(tag: K, className = '', text = ''): HTMLElementTagNameMap[K] {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text) node.textContent = text;
  return node;
}

/** Everything is made from the words as text. No markup is ever built from a string. */
function build(): Parts {
  const dialog = el('dialog', 'quantum-notice');
  dialog.setAttribute('aria-labelledby', 'quantum-title');
  dialog.setAttribute('aria-describedby', 'quantum-lead');

  const shell = el('div', 'qn-shell');
  const scroll = el('div', 'qn-scroll');
  scroll.tabIndex = 0;
  scroll.setAttribute('role', 'region');
  scroll.setAttribute('aria-label', NOTICE.scrollLabel);

  const head = el('header', 'qn-head');
  const kicker = el('p', 'qn-kicker');
  kicker.append(el('span', 'qn-dot'), NOTICE.kicker);
  const title = el('h2', 'qn-title', NOTICE.title);
  title.id = 'quantum-title';
  title.tabIndex = -1;
  const corner = el('button', 'icon-btn qn-corner', '×');
  corner.type = 'button';
  corner.setAttribute('aria-label', NOTICE.close);
  head.append(kicker, title, corner);

  const reading = el('section', 'qn-reading');
  reading.setAttribute('aria-label', NOTICE.readingKicker);
  const readingHead = el('div', 'qn-reading-head');
  const pill = el('span', 'qn-pill');
  readingHead.append(el('span', 'qn-reading-kicker', NOTICE.readingKicker), pill);
  // The name is drawn letter by letter as it resolves, so a screen reader is given it once, whole, beside it.
  const readout = el('p', 'qn-readout');
  readout.setAttribute('aria-hidden', 'true');
  const spoken = el('p', 'sr-only');
  spoken.setAttribute('role', 'status');
  const note = el('p', 'qn-reading-note');
  reading.append(readingHead, readout, spoken, note);

  const lead = el('p', 'qn-lead', NOTICE.lead);
  lead.id = 'quantum-lead';
  scroll.append(head, reading, lead);

  for (const section of NOTICE.sections) {
    scroll.append(el('h3', '', section.heading));
    for (const paragraph of section.paragraphs) scroll.append(el('p', '', paragraph));
  }

  // The box the rest of the site uses for what an observer sees, here for what a recording gives up.
  const recording = el('dl', 'visibility qn-recording');
  recording.append(el('div', 'visibility-title', NOTICE.recordingTitle));
  for (const row of NOTICE.recording) {
    recording.append(el('dt', '', row.what), el('dd', row.kept ? 'is-hidden' : 'is-public', row.kept ? NOTICE.keptLabel : NOTICE.shownLabel));
  }
  // What that box says is about a connection keyed with the hybrid. When this one was not, or was not read, the line under it says so.
  const recordingNote = el('p', 'qn-recording-note');
  scroll.append(recording, recordingNote);

  scroll.append(el('h3', '', NOTICE.notCoveredHeading));
  const list = el('ul', 'qn-not-covered');
  for (const item of NOTICE.notCovered) {
    const line = el('li');
    line.append(el('b', '', item.title), ` ${item.text}`);
    list.append(line);
  }
  scroll.append(list);

  scroll.append(el('h3', '', NOTICE.todoHeading));
  for (const paragraph of NOTICE.todo) scroll.append(el('p', '', paragraph));

  const more = el('p', 'qn-more');
  const link = el('a', 'orb-link', NOTICE.docsLink);
  link.href = NOTICE_DOCS_PATH;
  more.append(link);
  scroll.append(more);

  const agreeRow = el('label', 'check-row qn-agree');
  const agree = el('input');
  agree.type = 'checkbox';
  agreeRow.append(agree, el('span', '', NOTICE.agree));
  const accepted = el('p', 'qn-accepted');
  scroll.append(agreeRow, accepted);

  const foot = el('footer', 'qn-foot');
  const hint = el('p', 'qn-hint');
  hint.setAttribute('aria-live', 'polite');
  const actions = el('div', 'qn-actions');
  const leave = el('button', 'btn secondary', NOTICE.leave);
  leave.type = 'button';
  const accept = el('button', 'btn', NOTICE.accept);
  accept.type = 'button';
  const close = el('button', 'btn', NOTICE.close);
  close.type = 'button';
  actions.append(leave, accept, close);
  foot.append(hint, actions);

  shell.append(scroll, foot);
  dialog.append(shell);
  document.body.append(dialog);

  const made: Parts = { dialog, scroll, title, reading, pill, readout, spoken, note, recordingNote, more, agreeRow, agree, accepted, hint, leave, accept, close, corner };
  wire(made);
  return made;
}

function wire(p: Parts): void {
  const seen = (): void => {
    // A notice that is not on screen has no end to have reached.
    if (reachedEnd || !p.dialog.open || p.scroll.clientHeight === 0) return;
    // Within a few pixels of the end counts: a phone rounds its own scroll position.
    const atEnd = p.scroll.scrollTop + p.scroll.clientHeight >= p.scroll.scrollHeight - 12;
    // The text ends where the tick box begins. Once that line has been on screen the text has been
    // read to its end, however the visitor got there: a key that moves to the box brings it into
    // view, and some browsers then stop short of the very end.
    const view = p.scroll.getBoundingClientRect();
    const box = p.agreeRow.getBoundingClientRect();
    const boxInView = box.height > 0 && box.top <= view.bottom - 4;
    if (atEnd || boxInView) {
      reachedEnd = true;
      refresh(p);
    }
  };
  p.scroll.addEventListener('scroll', seen, { passive: true });
  // A window made taller can bring the end into view without a scroll.
  new ResizeObserver(seen).observe(p.scroll);

  p.agree.addEventListener('change', () => refresh(p));
  p.accept.addEventListener('click', () => {
    if (mode !== 'gate' || !reachedEnd || !p.agree.checked) return;
    keepAcceptance(writeAcceptance(Date.now()));
    shut(p);
  });
  p.leave.addEventListener('click', () => {
    // Nothing was accepted, so nothing of the site is used: the tab is taken somewhere empty.
    location.replace('about:blank');
  });
  for (const button of [p.close, p.corner]) {
    button.addEventListener('click', () => {
      if (mode === 'review') shut(p);
    });
  }

  // Escape closes a notice that is only being read again. One that has not been accepted stays.
  p.dialog.addEventListener('cancel', (event) => {
    if (mode === 'gate') event.preventDefault();
  });
  // A press on the dimmed page behind it closes it the same way.
  p.dialog.addEventListener('click', (event) => {
    if (mode === 'review' && event.target === p.dialog) shut(p);
  });
  // A browser may close a dialog over the page's objection (a second Escape in some). It is put back.
  p.dialog.addEventListener('close', () => {
    document.documentElement.classList.remove('quantum-open');
    if (mode === 'gate' && quantumNoticePending()) queueMicrotask(() => open('gate'));
  });
}

function shut(p: Parts): void {
  round += 1;
  if (p.dialog.open) p.dialog.close();
  document.documentElement.classList.remove('quantum-open');
}

/** What can be pressed, and what the line beside the buttons says, for where the visitor has got to. */
function refresh(p: Parts): void {
  const gate = mode === 'gate';
  p.dialog.dataset.mode = mode;
  // Every page asks until the notice is accepted, the docs included, so the link to them waits until it is.
  p.more.hidden = gate;
  p.agreeRow.hidden = !gate;
  p.leave.hidden = !gate;
  p.accept.hidden = !gate;
  p.close.hidden = gate;
  p.corner.hidden = gate;
  if (gate) {
    p.accepted.hidden = true;
    p.accept.disabled = !(reachedEnd && p.agree.checked);
    p.hint.textContent = !reachedEnd ? NOTICE.hintRead : !p.agree.checked ? NOTICE.hintTick : NOTICE.hintReady;
    return;
  }
  const acceptance = readAcceptance(storedAcceptance());
  p.accepted.hidden = acceptance === null;
  p.accepted.textContent = acceptance ? acceptedLine(acceptance) : '';
  p.hint.textContent = '';
}

/** Writes a reading into the box at the top. A name that has just been read resolves into place, once. */
function showReading(p: Parts, reading: ConnectionReading | Unread, animate: boolean): void {
  const words = readingWords(reading);
  p.reading.dataset.tone = words.tone;
  p.pill.textContent = words.pill;
  if (words.tone === 'safe') p.pill.dataset.ready = 'true';
  else delete p.pill.dataset.ready;
  p.note.textContent = words.note;
  p.recordingNote.textContent = words.tone === 'plain' ? NOTICE.recordingNotThis : words.tone === 'unread' ? NOTICE.recordingNotRead : '';
  p.recordingNote.hidden = words.tone === 'safe' || words.tone === 'waiting';
  p.spoken.textContent = reading === 'checking' ? '' : `${words.pill}: ${words.readout}. ${words.note}`;
  if (animate && words.tone !== 'waiting' && words.tone !== 'unread' && !matchMedia('(prefers-reduced-motion: reduce)').matches) {
    resolveInto(p.readout, words.readout);
  } else {
    p.readout.textContent = words.readout;
  }
}

/**
 * Settles a name into place from the left, a few letters at a time, the rest
 * still turning. Half a second, once, and only for a name that was really
 * read: it is the one moving thing in the notice, and it marks the one line
 * that is a measurement.
 */
function resolveInto(node: HTMLElement, text: string): void {
  const letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ0123456789';
  const steps = 9;
  const mine = round;
  let step = 0;
  const tick = (): void => {
    if (mine !== round) return;
    step += 1;
    const settled = Math.ceil((text.length * step) / steps);
    node.textContent =
      text.slice(0, settled) +
      Array.from(text.slice(settled), () => letters[Math.floor(Math.random() * letters.length)] ?? 'X').join('');
    if (step < steps) window.setTimeout(tick, 55);
  };
  tick();
}

function open(next: Mode): void {
  if (typeof HTMLDialogElement === 'undefined' || !HTMLDialogElement.prototype.showModal) return;
  parts ??= build();
  const p = parts;
  mode = next;
  round += 1;
  const mine = round;
  if (next === 'gate') {
    p.agree.checked = false;
    reachedEnd = false;
  } else {
    reachedEnd = true;
  }
  refresh(p);
  showReading(p, 'checking', false);
  if (!p.dialog.open) p.dialog.showModal();
  document.documentElement.classList.add('quantum-open');
  p.scroll.scrollTop = 0;
  // Reading starts at the top: the title takes the focus, not the first button.
  p.title.focus({ preventScroll: true });
  // A notice short enough to show whole on a tall screen has been seen to its end without a scroll.
  requestAnimationFrame(() => p.scroll.dispatchEvent(new Event('scroll')));
  void readConnection().then((reading) => {
    if (mine === round && p.dialog.open) showReading(p, reading, true);
  });
}

/** Opens the notice to be read again. The footer's link does this. */
export function openQuantumNotice(): void {
  open(quantumNoticePending() ? 'gate' : 'review');
}

/**
 * Starts the notice for this page: opens it if today's words have not been
 * accepted in this browser, and has the footer's link open it again. Calling
 * it twice does nothing the second time.
 */
export function startQuantumNotice(): void {
  if (started || typeof document === 'undefined') return;
  started = true;
  document.addEventListener('click', (event) => {
    const opener = event.target instanceof Element ? event.target.closest('[data-quantum-open]') : null;
    if (!opener) return;
    event.preventDefault();
    openQuantumNotice();
  });
  // Accepted in another tab of this browser: this one stops asking.
  window.addEventListener('storage', (event) => {
    if (event.key !== ACCEPTED_KEY || !parts || mode !== 'gate' || quantumNoticePending()) return;
    shut(parts);
  });
  // A page brought back by the Back button is shown as it was left. If it was left asking, and the
  // answer has been given since, it stops asking.
  window.addEventListener('pageshow', (event) => {
    if (!event.persisted || !parts || mode !== 'gate' || quantumNoticePending()) return;
    shut(parts);
  });
  if (quantumNoticePending()) open('gate');
}
