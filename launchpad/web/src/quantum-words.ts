/**
 * How the site words its quantum-safe key exchange. Kept apart from the page
 * so the wording can be tested: a notice that overstates is worse than none.
 *
 * Every sentence here is about the key exchange of a connection to this site
 * and nothing wider. It protects a recording of that connection from being
 * opened later. It does nothing for a wallet's signatures, for what Rings
 * hides on chain, or for the device the page runs on, and the notice says so
 * in as many words as it spends on what is protected.
 * `tests/quantum.test.ts` holds the words to that.
 */

import { BRAND } from '../../shared/src/constants.js';
import { type ConnectionReading, hybridByName } from '../../shared/src/quantum.js';

/**
 * The date of these words. Raise it when they change in a way people should
 * read again: every visitor is then shown the notice once more, whatever they
 * accepted before.
 */
export const NOTICE_VERSION = '2026-12-04';

/** Where the long version is. */
export const NOTICE_DOCS_PATH = '/docs/quantum-safe-key-exchange';

export interface NoticeSection {
  readonly heading: string;
  readonly paragraphs: readonly string[];
}

/** One line of the box that says what a recording of the connection gives up later. */
export interface RecordingRow {
  readonly what: string;
  /** True when the key exchange keeps it closed; false when a recording shows it anyway. */
  readonly kept: boolean;
}

/** Something the key exchange does nothing for: a few words, then the sentence that says why. */
export interface NotCovered {
  readonly title: string;
  readonly text: string;
}

export const NOTICE = Object.freeze({
  kicker: 'Your connection to this site',
  title: 'Quantum-safe key exchange',
  lead: 'This site keys a browser\u2019s connection with a hybrid, quantum-safe key exchange whenever the browser offers one. The box above says how yours was keyed. What follows is what that protects and what it does not. It takes about a minute to read.',
  readingKicker: 'This connection',
  sections: Object.freeze([
    {
      heading: 'What it is',
      paragraphs: Object.freeze([
        'A connection to this site is encrypted with a key the two ends agree on as it opens. With the hybrid it is agreed two ways at once: with X25519, which the web has used for years, and with ML-KEM-768, which NIST standardised in 2024 as FIPS 203 to hold against quantum computers.',
        'Both results go into the key. To read the connection, both would have to be broken.',
      ]),
    },
    {
      heading: 'Why it matters',
      paragraphs: Object.freeze([
        'Encrypted traffic can be recorded now and kept until a quantum computer can break the ordinary key exchange. A connection keyed with the hybrid is built to stay closed then too.',
      ]),
    },
  ] satisfies NoticeSection[]),
  recordingTitle: 'A recording of a connection keyed with the hybrid, opened years from now',
  recording: Object.freeze([
    { what: 'Which pages you opened and which tokens you looked at', kept: true },
    { what: 'Which wallet addresses your browser asked about', kept: true },
    { what: 'What this site relayed for you to Solana and to Rings', kept: true },
    { what: `That your network address connected to ${BRAND.domain}, when, and how much data moved`, kept: false },
  ] satisfies RecordingRow[]),
  keptLabel: 'PROTECTED',
  shownLabel: 'VISIBLE',
  /** Under that box, for a visitor whose own connection was not keyed with the hybrid: the lines above are not about it. */
  recordingNotThis: 'The box at the top says the hybrid was not agreed for this connection. These lines do not hold for this one.',
  /** And for one whose connection could not be read. */
  recordingNotRead: 'This page could not read how this connection was keyed, so it cannot say whether these lines hold for it.',
  notCoveredHeading: 'What it does not cover',
  notCovered: Object.freeze([
    {
      title: 'Your wallet and your transactions.',
      text: 'Solana accepts transactions signed with Ed25519, which a large enough quantum computer could forge. Changing that is for the Solana network to do, not for this site.',
    },
    {
      title: 'What is private on chain.',
      text: 'Balances and amounts are hidden by the cryptography of Solana Privacy Rings. That is not this key exchange, and this key exchange does not make it quantum-safe. What the chain shows stays as public as before.',
    },
    {
      title: 'The rest of the way.',
      text: 'Your connection ends at the edge of this site’s hosting. From there to this site’s server, and from the server on to Helius, what you ask for travels over other connections. The docs say what is known of each.',
    },
    {
      title: 'This site’s certificate.',
      text: 'It is what proves to your browser that this is the real site, and like certificates everywhere it is still signed the ordinary way. A recording cannot use that later. Somebody with a quantum computer at the moment you connect could.',
    },
    {
      title: 'Your device.',
      text: `Malware, a browser extension, or a copy of this site at another address can read what you type. Check that the address bar says ${BRAND.domain}.`,
    },
  ] satisfies NotCovered[]),
  todoHeading: 'What you need to do',
  todo: Object.freeze([
    'Nothing, if the box at the top says the hybrid is in use. If it says it is not, the browser most likely does not offer it yet: the site works the same, encrypted the ordinary way. Current Chrome, Edge, Brave, Opera and Firefox offer it, and Safari does from version 26.',
    'ML-KEM is new, which is why the older method stays in the key: if one of the two is ever broken, the other still holds. None of this is a promise that nothing can go wrong.',
  ]),
  docsLink: 'The long version, in the docs',
  agree: 'I have read this, and I understand what the quantum-safe key exchange protects and what it does not.',
  accept: 'Accept and enter',
  leave: 'Leave',
  close: 'Close',
  scrollLabel: 'What it protects and what it does not',
  hintRead: 'Read to the end to continue.',
  hintTick: 'Tick the box to continue.',
  hintReady: 'You can enter.',
  /** The words on the footer's link, which opens the notice again. */
  footerLink: 'Quantum-safe key exchange',
});

/** How the reading at the top of the notice is drawn. */
export type ReadingTone = 'safe' | 'plain' | 'waiting' | 'unread';

export interface ReadingWords {
  readonly tone: ReadingTone;
  /** The two or three words in the pill. */
  readonly pill: string;
  /** The key exchange's name in large letters, or what stands in for one. */
  readonly readout: string;
  /** The sentence under it. */
  readonly note: string;
}

/** Why there is no reading. */
export type Unread = 'checking' | 'not-https' | 'unavailable';

const READ_BACK = 'Read back from this site’s edge for this connection.';

/**
 * The reading at the top of the notice, in words. Only a key exchange this
 * site knows to be quantum-safe is called in use; only one it knows to be
 * ordinary is called not in use. Everything else is "not read", which claims
 * nothing either way.
 */
export function readingWords(reading: ConnectionReading | Unread): ReadingWords {
  if (reading === 'checking') {
    return { tone: 'waiting', pill: 'Checking', readout: '· · ·', note: 'Asking this site’s edge how this connection was keyed.' };
  }
  if (reading === 'not-https') {
    return { tone: 'unread', pill: 'Not read', readout: '—', note: 'This page was not opened over HTTPS, so there is no key exchange to read.' };
  }
  if (reading === 'unavailable' || reading.keyExchange === null) {
    return {
      tone: 'unread',
      pill: 'Not read',
      readout: '—',
      note: 'This site’s edge did not say how this connection was keyed, so this page says nothing either way. That is usual on a preview address.',
    };
  }
  const protocol = reading.protocol ? `${reading.protocol}. ` : '';
  if (reading.kind === 'hybrid') {
    const halves = hybridByName(reading.keyExchange);
    const made = halves ? `${halves.classical} and ${halves.postQuantum} together. ` : 'An ordinary method and a post-quantum one together. ';
    return { tone: 'safe', pill: 'In use', readout: reading.keyExchange, note: `${protocol}${made}${READ_BACK}` };
  }
  if (reading.kind === 'post-quantum') {
    return { tone: 'safe', pill: 'In use', readout: reading.keyExchange, note: `${protocol}A post-quantum key exchange on its own. ${READ_BACK}` };
  }
  if (reading.kind === 'classical') {
    return {
      tone: 'plain',
      pill: 'Not in use',
      readout: reading.keyExchange,
      note: `${protocol}The ordinary key exchange. The hybrid was not agreed for this connection, most often because the browser does not offer it. It is encrypted, without the quantum-safe part.`,
    };
  }
  return {
    tone: 'unread',
    pill: 'Not read',
    readout: reading.keyExchange,
    note: 'This site’s edge named a key exchange this page does not know, so it says nothing either way.',
  };
}

/** What is kept in the browser once the notice has been accepted. */
export interface Acceptance {
  /** The date of the words that were accepted. */
  readonly version: string;
  /** When, in milliseconds. */
  readonly at: number;
}

/** The acceptance as it is stored. */
export function writeAcceptance(at: number): string {
  return JSON.stringify({ v: NOTICE_VERSION, at });
}

/**
 * Reads a stored acceptance. Null for anything that is not one, and for one
 * given to other words than today's: a visitor who accepted an earlier notice
 * has not read this one.
 */
export function readAcceptance(stored: string | null | undefined): Acceptance | null {
  if (!stored || stored.length > 200) return null;
  let parsed: unknown;
  try {
    parsed = JSON.parse(stored);
  } catch {
    return null;
  }
  if (typeof parsed !== 'object' || parsed === null) return null;
  const { v, at } = parsed as { v?: unknown; at?: unknown };
  if (v !== NOTICE_VERSION || typeof at !== 'number' || !Number.isFinite(at) || at <= 0) return null;
  return { version: v, at };
}

/** "Accepted in this browser on 4 December 2026." */
export function acceptedLine(acceptance: Acceptance): string {
  const day = new Date(acceptance.at).toLocaleDateString('en-GB', { day: 'numeric', month: 'long', year: 'numeric' });
  return `Accepted in this browser on ${day}.`;
}

/** Every sentence of the notice, in one string, for the tests that hold the words to their limits. */
export function noticeText(): string {
  return [
    NOTICE.title,
    NOTICE.lead,
    ...NOTICE.sections.flatMap((section) => [section.heading, ...section.paragraphs]),
    NOTICE.recordingTitle,
    ...NOTICE.recording.map((row) => row.what),
    NOTICE.recordingNotThis,
    NOTICE.recordingNotRead,
    NOTICE.notCoveredHeading,
    ...NOTICE.notCovered.flatMap((item) => [item.title, item.text]),
    NOTICE.todoHeading,
    ...NOTICE.todo,
    NOTICE.agree,
  ].join(' ');
}
