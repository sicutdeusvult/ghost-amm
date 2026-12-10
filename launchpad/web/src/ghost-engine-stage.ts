/**
 * The sentence a page of the engine carries about where the engine stands,
 * and a launch form that is closed until a launch can be sent.
 *
 * The sentence stands in every page as it was built
 * (`web/partials/enginestage.html`): there it says the one thing that needs
 * no question. Here it is written again from what this site reads off the
 * ledger. A page with a launch form hands the form over: its button stays
 * off, and the line beside it says why, until the engine's ring is active
 * and this site says where the engine's service is. While the form is
 * closed the page asks again every so often, as long as somebody is looking
 * at it, and the form opens by itself. Once it is open the page stops
 * asking: what a launch runs into after that, the launch says itself.
 *
 * The words are in `ghost-engine-standing.ts`, which needs no browser.
 */
import { ASK_AGAIN_MS, EngineUnavailable, OPENED, type Stage, askStanding, stageName, stageOf, stageWords, whyClosed } from './ghost-engine-standing.js';

/** A launch form, as a page hands it over. */
export interface LaunchFormHere {
  /** The button that sends the launch. */
  readonly button: HTMLButtonElement;
  /** The line that says how the form stands. */
  readonly state: HTMLElement;
  /** Asks this site where the engine's service is. Throws `EngineUnavailable` where it does not say. */
  readonly config: () => Promise<unknown>;
}

/** What `watchStage` hands back: whether a launch can be sent from the form it was given. Always false where it was given none. */
export interface StageWatch {
  readonly open: () => boolean;
}

/**
 * Writes the page's sentence from what this site reads off the ledger, and
 * keeps the launch form, where the page has one, closed until a launch can
 * be sent.
 */
export function watchStage(form?: LaunchFormHere): StageWatch {
  const sentence = document.getElementById('engine-stage');
  /** What the form's line said as the page was built: what it says again when the form is open from the first answer on. */
  const built = form?.state.textContent ?? '';
  let open = false;
  /** True once the form was closed for something else than a question that was still under way. */
  let waited = false;
  let asking = false;
  let again: ReturnType<typeof setTimeout> | undefined;

  const paint = (stage: Stage): void => {
    if (!sentence) return;
    sentence.textContent = stageWords(stage);
    sentence.dataset['standing'] = stageName(stage);
  };
  const close = (why: string, stage: Stage): void => {
    if (!form) return;
    form.button.disabled = true;
    form.state.textContent = why;
    if (form.button.form) form.button.form.dataset['launch'] = 'closed';
    if (stage.kind !== 'reading') waited = true;
  };

  async function look(): Promise<void> {
    if (asking || open) return;
    asking = true;
    try {
      let stage: Stage;
      try {
        stage = { kind: 'read', standing: await askStanding() };
      } catch (error) {
        stage = stageOf(error);
      }
      paint(stage);
      if (!form) return;
      let connected: boolean | undefined;
      if (stageName(stage) === 'active') {
        connected = await form.config().then(
          () => true,
          (error: unknown) => (error instanceof EngineUnavailable && error.code === 'ENGINE_NOT_CONNECTED' ? false : undefined),
        );
      }
      const why = whyClosed(stage, connected);
      if (why !== null) {
        close(why, stage);
        return;
      }
      open = true;
      form.button.disabled = false;
      form.state.textContent = waited ? OPENED : built;
      if (form.button.form) form.button.form.dataset['launch'] = 'open';
    } finally {
      asking = false;
      // Asked again only for a form that is closed, and only while somebody is looking at the page.
      if (form && !open && document.visibilityState === 'visible') again = setTimeout(() => void look(), ASK_AGAIN_MS);
    }
  }

  paint({ kind: 'reading' });
  const first = whyClosed({ kind: 'reading' }, undefined);
  if (first !== null) close(first, { kind: 'reading' });
  if (form) {
    document.addEventListener('visibilitychange', () => {
      if (document.visibilityState !== 'visible' || open) return;
      clearTimeout(again);
      void look();
    });
  }
  void look();
  return { open: () => open };
}
