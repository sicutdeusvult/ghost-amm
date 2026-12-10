/**
 * The launch form of the GHOST engine, on a page of its own: `/create`
 * where the engine is this site's one way to launch a token.
 *
 * A launch is three transactions, each signed by the wallet that is
 * unlocked in this tab and by nobody else. The page says what it is at
 * while they are sent, and when the market is open it leads to the market.
 * The form is closed until a launch can be sent: the page asks this site
 * where the engine stands on the ledger, says so, and opens the form by
 * itself when the engine's ring is active and its service is connected
 * (`../ghost-engine-stage.ts`).
 *
 * Beside the form stands a summary: the token as it will be listed, drawn
 * again with every key, the rules that are the same for every launch, the
 * button, and the four steps of a launch, each marked as it is done.
 */
import '../ghost-engine.css';
import '../ghost-pad.css';
import { type LaunchForm, type LaunchStep, FlowError, launch, launchFormProblem } from '../../../shared/src/ghost-engine/flows.js';
import { FEE_TIERS_BPS, type FeeTierBps } from '../../../shared/src/ghost-engine/profile.js';
import { engineLedger, engineWallet } from '../ghost-engine-wallet.js';
import { site, whyNot } from '../ghost-engine.js';
import { marketPage } from '../ghost-engine-only.js';
import { watchStage } from '../ghost-engine-stage.js';
import { watchWallet } from '../session-bus.js';
import { mountRuntime } from '../shell.js';
import { byId, deterministicAvatar, initShell, setText } from '../ui.js';
import { askUsd, usdText } from '../usd.js';
import { getSession } from '../wallet.js';

initShell('create');
void mountRuntime();

const launchButton = byId<HTMLButtonElement>('engine-launch');
/** True while this page is sending something for the wallet in use: the wallet is not to be changed under it. */
let working = false;

const NO_WALLET = 'Unlock or connect a wallet first: the button at the top of the page.';
const STEPS: readonly LaunchStep[] = ['token', 'market', 'address', 'opening'];

const launchForm = byId<HTMLFormElement>('engine-launch-form');
/** The fee that is chosen: one of the three a market can have. The middle one where the form says nothing. */
function chosenFee(): FeeTierBps {
  const asked = Number(new FormData(launchForm).get('bps'));
  return FEE_TIERS_BPS.find((tier) => tier === asked) ?? 300;
}

/** The summary beside the form: the token as it would be listed, from what the fields hold at this moment. */
function paintSummary(): void {
  const name = byId<HTMLInputElement>('engine-launch-name').value.trim();
  const symbol = byId<HTMLInputElement>('engine-launch-symbol').value.trim().toUpperCase();
  const fee = `${chosenFee() / 100}%`;
  setText('launch-preview-name', name === '' ? 'Your token' : name);
  setText('launch-preview-symbol', symbol === '' ? 'SYMBOL' : symbol);
  setText('launch-preview-fee', `${fee} fee`);
  setText('launch-fee', fee);
  // The mark is drawn from a number made of the symbol: nothing that was typed is in it.
  byId('launch-art').innerHTML = deterministicAvatar(symbol === '' ? 'TOKEN' : symbol);
}
launchForm.addEventListener('input', paintSummary);
launchForm.addEventListener('change', paintSummary);
paintSummary();
// What the first and the last price of the curve are in dollars, where this site has a price of SOL.
void askUsd().then((usd) => {
  if (usd.solUsd === null) return;
  for (const [id, sol] of [['launch-start-usd', 30], ['launch-end-usd', 420]] as const) {
    const line = byId(id);
    line.textContent = `, about ${usdText(sol * usd.solUsd)}`;
    line.hidden = false;
  }
});

byId<HTMLFormElement>('engine-launch-form').addEventListener('submit', (event) => {
  event.preventDefault();
  // A form that is closed sends nothing, however it was submitted: the line beside it says why it is closed.
  if (!stage.open()) return;
  void (async () => {
    const form: LaunchForm = {
      name: byId<HTMLInputElement>('engine-launch-name').value.trim(),
      symbol: byId<HTMLInputElement>('engine-launch-symbol').value.trim().toUpperCase(),
      link: byId<HTMLInputElement>('engine-launch-link').value.trim(),
      bps: chosenFee(),
    };
    byId('engine-launch-facts').hidden = true;
    byId('engine-launch-next').hidden = true;
    // What will be sent is what the field shows: a symbol is capitals.
    byId<HTMLInputElement>('engine-launch-symbol').value = form.symbol;
    paintSummary();
    const problem = launchFormProblem(form);
    if (problem) {
      setText('engine-launch-state', problem);
      return;
    }
    const session = await getSession().catch(() => null);
    if (!session) {
      setText('engine-launch-state', NO_WALLET);
      return;
    }
    const wallet = await engineWallet(session);
    launchButton.disabled = true;
    working = true;
    for (const step of STEPS) byId(`engine-step-${step}`).dataset['state'] = 'waiting';
    setText('engine-launch-state', 'Your wallet signs three transactions, one after the other.');
    try {
      const done = await launch(wallet, engineLedger(), site, await site.config(), form, {
        progress: (step, state) => {
          byId(`engine-step-${step}`).dataset['state'] = state;
        },
      });
      setText('engine-launch-mint', done.mint);
      setText('engine-launch-market', done.market);
      byId('engine-launch-facts').hidden = false;
      byId<HTMLAnchorElement>('engine-launch-open').href = marketPage(done.mint);
      byId('engine-launch-next').hidden = false;
      setText('engine-launch-state', done.registered ? 'Launched. The market is open.' : 'Launched. The market is open. The service did not take your shielded address: it is given again when you ask for your fees.');
    } catch (error) {
      if (error instanceof FlowError && (STEPS as readonly string[]).includes(error.step)) byId(`engine-step-${error.step}`).dataset['state'] = 'failed';
      setText('engine-launch-state', whyNot(error));
    } finally {
      launchButton.disabled = false;
      working = false;
    }
  })();
});

// The header's wallet panel asks before it changes the wallet under this page: a launch that is being sent is one wallet's.
watchWallet({ busy: () => working, changed: () => undefined });

// Where the engine stands on the ledger is asked as the page opens, and again while the form is closed: the form
// opens by itself when a launch can be sent.
const stage = watchStage({ button: launchButton, state: byId('engine-launch-state'), config: () => site.config() });
