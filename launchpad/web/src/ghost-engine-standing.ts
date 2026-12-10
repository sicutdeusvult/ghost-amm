/**
 * Where the GHOST engine stands on the ledger, as a page asks this site for
 * it, and what a page says of it.
 *
 * Three things have to be so before a token can be launched on the engine,
 * and each is in the open on the ledger: the engine's program is there, the
 * program has registered its ring with the shielded pool, and whoever
 * governs the pool has activated the ring. This site reads the three
 * (`server/src/ghost-engine-standing.ts`). A page says in one sentence where
 * they stand, and keeps its launch form closed until a launch can be sent:
 * the ring is active, and this site knows where the engine's service is.
 * It asks again by itself, and the form opens when the answer allows it.
 *
 * Every sentence here is made of what the ledger says and of one thing it
 * does not say: that the engine has not been audited.
 *
 * Nothing in this file needs a browser.
 */
import { EngineUnavailable } from '../../shared/src/ghost-engine/site.js';

export { EngineUnavailable } from '../../shared/src/ghost-engine/site.js';

/** Where the engine stands, as this site hands it out. */
export interface Standing {
  /** Whether the engine's program is at its address. */
  readonly program: 'absent' | 'deployed';
  /** Whether somebody may still replace the program, and the slot it was deployed in or last replaced. Only where it is deployed. */
  readonly replaceable?: boolean;
  readonly slot?: string;
  /** The program's ring: not registered; registered and waiting to be activated; paused; or active. */
  readonly ring: 'absent' | 'waiting' | 'paused' | 'active';
}

const RINGS: readonly string[] = ['absent', 'waiting', 'paused', 'active'];

/** Reads the site's answer. `null` for anything that is not one. */
export function readStanding(answer: unknown): Standing | null {
  if (typeof answer !== 'object' || answer === null) return null;
  const { program, replaceable, slot, ring } = answer as { program?: unknown; replaceable?: unknown; slot?: unknown; ring?: unknown };
  if (typeof ring !== 'string' || !RINGS.includes(ring)) return null;
  if (program === 'absent') return replaceable === undefined && slot === undefined ? { program, ring: ring as Standing['ring'] } : null;
  if (program !== 'deployed' || typeof replaceable !== 'boolean' || typeof slot !== 'string' || !/^(0|[1-9][0-9]{0,19})$/.test(slot)) return null;
  return { program, replaceable, slot, ring: ring as Standing['ring'] };
}

/** Asks this site where the engine stands. Throws `EngineUnavailable` where it does not say. */
export async function askStanding(send: typeof fetch = (input, init) => fetch(input, init), baseUrl = '/api/ghost-engine'): Promise<Standing> {
  let response: Response;
  try {
    response = await send(`${baseUrl.replace(/\/+$/, '')}/standing`, { headers: { accept: 'application/json' } });
  } catch {
    throw new EngineUnavailable('NO_ANSWER', 'This site did not answer.');
  }
  const answer = (await response.json().catch(() => null)) as { error?: { code?: string; message?: string } } | null;
  if (!response.ok) throw new EngineUnavailable(answer?.error?.code ?? 'NO_ANSWER', answer?.error?.message ?? 'This site did not say where the GHOST engine stands.');
  const read = readStanding(answer);
  if (read === null) throw new EngineUnavailable('BAD_ANSWER', 'This site did not say where the GHOST engine stands.');
  return read;
}

/** What a page knows of where the engine stands: nothing yet, an answer, or why there is none. */
export type Stage = { readonly kind: 'reading' } | { readonly kind: 'not_connected' } | { readonly kind: 'unread' } | { readonly kind: 'read'; readonly standing: Standing };

/** What a page knows after a question that was not answered: the engine is not connected to this site, or the answer could not be had. */
export function stageOf(error: unknown): Stage {
  return error instanceof EngineUnavailable && error.code === 'ENGINE_NOT_CONNECTED' ? { kind: 'not_connected' } : { kind: 'unread' };
}

/** The eight things a page can know, each by a name: what its sentence is marked with. */
export type StageName = 'reading' | 'not-connected' | 'unread' | 'no-program' | 'not-registered' | 'waiting' | 'paused' | 'active';

export function stageName(stage: Stage): StageName {
  if (stage.kind === 'reading') return 'reading';
  if (stage.kind === 'not_connected') return 'not-connected';
  if (stage.kind === 'unread') return 'unread';
  // No program, whatever is left of a ring: a program that was closed leaves its registration behind.
  if (stage.standing.program === 'absent') return 'no-program';
  return stage.standing.ring === 'absent' ? 'not-registered' : stage.standing.ring;
}

/** The one thing every sentence says that the ledger does not: there is no audit of the engine. */
export const NOT_AUDITED = 'It has not been audited.';

/** What a page says of who may change a deployed program. Empty where there is none. */
function replaceWords(standing: Standing): string {
  if (standing.program !== 'deployed') return '';
  return standing.replaceable
    ? ` Whoever holds the right to replace its program can replace it with any other, and with that take what its markets hold; the program was deployed, or last replaced, in slot ${standing.slot ?? ''}.`
    : ' Nobody can replace its program.';
}

/** Where the engine stands, as the one sentence every page of the engine carries. */
export function stageWords(stage: Stage): string {
  const name = stageName(stage);
  if (name === 'reading') return `Where the GHOST engine stands on the ledger is being read. ${NOT_AUDITED}`;
  if (name === 'not-connected') return `This site is not connected to the GHOST engine. ${NOT_AUDITED}`;
  if (name === 'unread') return `Where the GHOST engine stands on the ledger could not be read just now. ${NOT_AUDITED}`;
  if (name === 'no-program') return `The engine's program is not on the ledger this site reads, so nothing can be launched yet. ${NOT_AUDITED}`;
  const replace = stage.kind === 'read' ? replaceWords(stage.standing) : '';
  if (name === 'not-registered') return `The engine's program is on the ledger. Its ring is not registered with the shielded pool, so nothing can be launched yet. ${NOT_AUDITED}${replace}`;
  if (name === 'waiting') {
    return `The engine's program is on the ledger and its ring is registered with the shielded pool. The ring waits to be activated by whoever governs the pool: until then the pool refuses everything in it, and nothing can be launched. ${NOT_AUDITED}${replace}`;
  }
  if (name === 'paused') return `The engine's program is on the ledger. Its ring is paused: nothing moves in it, and nothing can be launched. ${NOT_AUDITED}${replace}`;
  return `The engine's program is on the ledger and its ring is active: tokens can be launched and traded. ${NOT_AUDITED}${replace}`;
}

/** What a launch form says when it opens after it had to wait. */
export const OPENED = 'The engine\'s ring is active: a launch can be sent. Three transactions, each signed by you alone.';

/** How long a page waits before it asks again while its launch form is closed, in milliseconds. */
export const ASK_AGAIN_MS = 20_000;

/**
 * Why a launch form is closed, or `null` where a launch can be sent.
 * `connected` is whether this site said where the engine's service is: it
 * is asked only where the ring is active, and `undefined` where the
 * question was not answered.
 */
export function whyClosed(stage: Stage, connected: boolean | undefined): string | null {
  const name = stageName(stage);
  if (name === 'reading') return 'Asking where the engine stands…';
  if (name === 'not-connected') return 'The GHOST engine is not connected to this site: nothing can be launched from here yet.';
  if (name === 'unread') return 'Where the engine stands could not be read just now. It is asked again by itself; until then this form stays closed.';
  if (name === 'no-program') return 'The engine\'s program is not on the ledger yet, so nothing can be launched. This form opens by itself when a launch can be sent.';
  if (name === 'not-registered') return 'The engine\'s ring is not registered yet, so nothing can be launched. This form opens by itself when a launch can be sent.';
  if (name === 'waiting') return 'The engine\'s ring waits to be activated, and nothing can be launched until it is. This form opens by itself when it is.';
  if (name === 'paused') return 'The engine\'s ring is paused, and nothing can be launched while it is. This form opens by itself when a launch can be sent.';
  if (connected === false) return 'The engine\'s ring is active, but the service that opens its markets is not connected to this site: nothing can be launched from here yet. This form opens by itself when it is.';
  if (connected === undefined) return 'The engine\'s ring is active, but this site did not say where the engine\'s service is just now. It is asked again by itself; until then this form stays closed.';
  return null;
}
