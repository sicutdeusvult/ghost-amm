import '../ghost-engine.css';
import { type Address, address } from '@solana/kit';
import { type LaunchForm, type LaunchStep, FlowError, askForFees, buy, launch, launchFormProblem, paid, whatBecame } from '../../../shared/src/ghost-engine/flows.js';
import { marketAddress } from '../../../shared/src/ghost-engine/order.js';
import type { FeeTierBps } from '../../../shared/src/ghost-engine/profile.js';
import { engineLedger, engineWallet } from '../ghost-engine-wallet.js';
import {
  EngineUnavailable, PAID_PAGES, TOKEN_DECIMALS, estimate, fateWords, goodForWords, keepOrder, keptOrders, keptTerms, limitOfOneToken, noteWords, paidWords, phaseWords, priceOfOneToken, readWords, remembering, showMarket, site, typed, units,
  whyNot,
} from '../ghost-engine.js';
import { watchStage } from '../ghost-engine-stage.js';
import { watchWallet } from '../session-bus.js';
import { mountRuntime } from '../shell.js';
import { byId, initShell, setText } from '../ui.js';
import { askUsdSoon, usdNote, usdOfLamports, usdOfSolText } from '../usd.js';
import { getSession } from '../wallet.js';

initShell('protocol');
void mountRuntime();

const mint = byId<HTMLInputElement>('engine-mint');
const side = byId<HTMLSelectElement>('engine-side');
const amount = byId<HTMLInputElement>('engine-amount');
const quoteButton = byId<HTMLButtonElement>('engine-quote');
const orderForm = byId<HTMLFormElement>('engine-order-form');
const orderButton = byId<HTMLButtonElement>('engine-order');
const launchButton = byId<HTMLButtonElement>('engine-launch');
const feesButton = byId<HTMLButtonElement>('engine-fees');
const paidButton = byId<HTMLButtonElement>('engine-paid');
/** The market that is shown, by its token address, and the amount the last estimate was for. */
let shown = '';
let estimated: bigint | null = null;
/** True while this page is sending something for the wallet in use: the wallet is not to be changed under it. */
let working = false;

const NO_WALLET = 'Unlock or connect a wallet first: the button at the top of the page.';
const hex = (bytes: Uint8Array): string => Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('');

function unavailable(error: unknown, where: string): void {
  const words = error instanceof EngineUnavailable
    ? error.code === 'ENGINE_NOT_CONNECTED' ? 'The GHOST engine is not connected to this site. Nothing can be shown.' : error.code === 'RATE_LIMIT' ? 'Asked too often. Wait a minute.' : 'The GHOST engine did not answer.'
    : 'That is not a token address.';
  setText(where, words);
}

/** The wallet that is unlocked in this tab, for the engine's flows, or nothing. */
async function unlocked() {
  const session = await getSession().catch(() => null);
  return session ? engineWallet(session) : null;
}

/** What became of orders of the unlocked wallet, by the signature of each, as far as the last look at the ledger told. */
const fates = new Map<string, string>();

/** The orders the unlocked wallet made in this browser, each with what became of it where the ledger was looked at. */
async function paintOrders(): Promise<void> {
  const list = byId('engine-orders');
  const session = await getSession().catch(() => null);
  const orders = session ? keptOrders(localStorage, session.address) : [];
  list.replaceChildren(
    ...orders.map((order) => {
      const item = document.createElement('li');
      const fate = fates.get(order.signature);
      item.textContent = `${units(BigInt(order.lamports), 9)} SOL for ${order.mint}, at most ${limitOfOneToken(BigInt(order.limit))} SOL a token, good until slot ${order.lastSlot}${fate === undefined ? '' : `: ${fate}`}`;
      return item;
    }),
  );
  setText('engine-orders-state', !session ? 'No wallet is unlocked.' : orders.length === 0 ? 'None.' : orders.length === 1 ? 'One order.' : `${orders.length} orders.`);
}

byId<HTMLFormElement>('engine-form').addEventListener('submit', (event) => {
  event.preventDefault();
  void (async () => {
    byId('engine-facts').hidden = true;
    byId('engine-curve').hidden = true;
    byId('engine-quote-facts').hidden = true;
    orderForm.hidden = true;
    quoteButton.disabled = true;
    feesButton.disabled = true;
    paidButton.disabled = true;
    byId('engine-paid-facts').hidden = true;
    byId('engine-paid-notes').replaceChildren();
    setText('engine-paid-state', 'For the market shown above.');
    shown = '';
    estimated = null;
    setText('engine-state', 'Asking…');
    try {
      const market = await showMarket(mint.value);
      if (!market.shown) {
        setText('engine-state', market.why === 'not_open' ? 'This market is created and not open yet.' : 'The engine runs no market for this token.');
        return;
      }
      shown = mint.value.trim();
      setText('engine-state', 'Shown in steps, and rounded.');
      setText('engine-phase', phaseWords(market.phase));
      // In dollars, at the price of SOL this site's server hands out, with the figure in SOL kept as the title; in SOL
      // where it has no price. An order is made and paid in SOL either way.
      const usd = await askUsdSoon();
      const worthSol = `${units(market.valuation, 9, 4)} SOL`;
      const oneSol = priceOfOneToken(market.valuation);
      const worth = usdOfLamports(market.valuation, usd);
      const one = usdOfSolText(oneSol, usd);
      setText('engine-valuation', worth ?? worthSol);
      byId('engine-valuation').title = worth === null ? '' : worthSol;
      setText('engine-price', one ?? `${oneSol} SOL`);
      byId('engine-price').title = one === null ? '' : `${oneSol} SOL`;
      const usdLine = byId('engine-usd-note');
      usdLine.textContent = worth === null ? '' : `${usdNote(usd)} Orders are made and paid in SOL.`;
      usdLine.hidden = worth === null;
      setText('engine-slot', market.slot.toString());
      byId('engine-progress').style.width = `${Math.round(market.progress * 100)}%`;
      setText('engine-progress-text', market.phase === 'pool' ? 'The curve is complete.' : `About ${Math.round(market.progress * 100)}% of the way to a pool.`);
      byId('engine-facts').hidden = false;
      byId('engine-curve').hidden = false;
      quoteButton.disabled = false;
      feesButton.disabled = false;
      paidButton.disabled = false;
    } catch (error) {
      unavailable(error, 'engine-state');
    }
  })();
});

side.addEventListener('change', () => {
  const buying = side.value === 'buy';
  setText('engine-amount-label', buying ? 'You pay' : 'You sell');
  setText('engine-amount-unit', buying ? 'SOL' : 'tokens');
  byId('engine-quote-facts').hidden = true;
  orderForm.hidden = true;
  estimated = null;
});

amount.addEventListener('input', () => {
  // An order is made for the amount that was estimated, and for no other.
  orderForm.hidden = true;
  estimated = null;
});

byId<HTMLFormElement>('engine-quote-form').addEventListener('submit', (event) => {
  event.preventDefault();
  void (async () => {
    const buying = side.value === 'buy';
    const value = typed(amount.value, buying ? 9 : TOKEN_DECIMALS);
    byId('engine-quote-facts').hidden = true;
    orderForm.hidden = true;
    estimated = null;
    if (!shown || value === null) {
      setText('engine-quote-state', shown ? 'That is not an amount.' : 'Show a market first.');
      return;
    }
    setText('engine-quote-state', 'Asking…');
    try {
      const q = await estimate(shown, buying ? 'buy' : 'sell', value);
      if (!q.quoted) {
        setText('engine-quote-state', q.why === 'too_small' ? 'Too small: the service does not work for the fee of such an order.' : q.why === 'not_open' ? 'This market is not open.' : 'No order of this size can be filled at this market right now.');
        return;
      }
      setText('engine-out', buying ? `${units(q.out, TOKEN_DECIMALS)} tokens` : `${units(q.out, 9)} SOL`);
      setText('engine-fee', `${units(q.fee, 9)} SOL`);
      setText('engine-graduates', q.graduates ? `Yes. ${units(q.change, 9)} SOL of it would come back.` : 'No');
      byId('engine-quote-facts').hidden = false;
      setText('engine-quote-state', 'An estimate, made from what is shown. An order names its own limit: it is filled at the market\'s true price or not at all.');
      if (buying) {
        estimated = value;
        orderForm.hidden = false;
        setText('engine-order-state', 'A purchase with SOL from your wallet is a public order: that you made it, and for how much, anybody can see. Its limit, its last slot and the address it pays are for the service alone.');
      } else {
        setText('engine-order-state', 'A sale is paid from shielded notes and needs a proof from your wallet. This page does not make one yet.');
      }
    } catch (error) {
      unavailable(error, 'engine-quote-state');
    }
  })();
});

orderForm.addEventListener('submit', (event) => {
  event.preventDefault();
  void (async () => {
    if (!shown || estimated === null || side.value !== 'buy') {
      setText('engine-order-state', 'Estimate a purchase first.');
      return;
    }
    const wallet = await unlocked();
    if (!wallet) {
      setText('engine-order-state', NO_WALLET);
      return;
    }
    orderButton.disabled = true;
    working = true;
    setText('engine-order-state', 'Asking for the estimate once more, then your wallet signs one transaction…');
    try {
      const market: Address = address(shown);
      const goodFor = BigInt(byId<HTMLSelectElement>('engine-good-for').value);
      const done = await buy(wallet, engineLedger(), site, await site.config(), market, estimated, {
        toleranceBps: Number(byId<HTMLSelectElement>('engine-tolerance').value),
        goodForSlots: goodFor,
      });
      keepOrder(localStorage, wallet.address, {
        mint: shown,
        signature: done.signature,
        orderHash: hex(done.orderHash),
        lamports: done.lamports.toString(),
        limit: done.terms.limit.toString(),
        lastSlot: done.terms.lastSlot.toString(),
        nonce: done.terms.nonce.toString(),
        blinding: hex(done.blinding),
        madeAt: Date.now(),
      });
      setText('engine-order-state', `Your order is on the ledger. It is filled at the market's true price if that is at most ${limitOfOneToken(done.terms.limit)} SOL a token, within ${goodForWords(goodFor)} (by slot ${done.terms.lastSlot}). What it buys is paid to your shielded address.`);
      orderForm.hidden = true;
      estimated = null;
      await paintOrders();
    } catch (error) {
      setText('engine-order-state', whyNot(error));
    } finally {
      orderButton.disabled = false;
      working = false;
    }
  })();
});

const STEPS: readonly LaunchStep[] = ['token', 'market', 'address', 'opening'];

byId<HTMLFormElement>('engine-launch-form').addEventListener('submit', (event) => {
  event.preventDefault();
  // A form that is closed sends nothing, however it was submitted: the line beside it says why it is closed.
  if (!stage.open()) return;
  void (async () => {
    const form: LaunchForm = {
      name: byId<HTMLInputElement>('engine-launch-name').value.trim(),
      symbol: byId<HTMLInputElement>('engine-launch-symbol').value.trim().toUpperCase(),
      link: byId<HTMLInputElement>('engine-launch-link').value.trim(),
      bps: Number(byId<HTMLSelectElement>('engine-launch-fee').value) as FeeTierBps,
    };
    byId('engine-launch-facts').hidden = true;
    // What will be sent is what the field shows: a symbol is capitals.
    byId<HTMLInputElement>('engine-launch-symbol').value = form.symbol;
    const problem = launchFormProblem(form);
    if (problem) {
      setText('engine-launch-state', problem);
      return;
    }
    const wallet = await unlocked();
    if (!wallet) {
      setText('engine-launch-state', NO_WALLET);
      return;
    }
    launchButton.disabled = true;
    working = true;
    byId('engine-launch-steps').hidden = false;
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
      setText('engine-launch-state', done.registered ? 'Launched. The market is open.' : 'Launched. The market is open. The service did not take your shielded address: it is given again when you ask for your fees.');
      mint.value = done.mint;
    } catch (error) {
      if (error instanceof FlowError && (STEPS as readonly string[]).includes(error.step)) byId(`engine-step-${error.step}`).dataset['state'] = 'failed';
      setText('engine-launch-state', whyNot(error));
    } finally {
      launchButton.disabled = false;
      working = false;
    }
  })();
});

byId<HTMLFormElement>('engine-fees-form').addEventListener('submit', (event) => {
  event.preventDefault();
  void (async () => {
    if (!shown) {
      setText('engine-fees-state', 'Show a market first.');
      return;
    }
    const wallet = await unlocked();
    if (!wallet) {
      setText('engine-fees-state', NO_WALLET);
      return;
    }
    feesButton.disabled = true;
    working = true;
    setText('engine-fees-state', 'Asking…');
    try {
      const { registered, asked } = await askForFees(wallet, site, address(shown));
      const words = asked === 'queued' ? 'Asked. The service pays the creator\'s share when it next works, in a transaction of its own.'
        : asked === 'asked_before' ? 'It was asked for already and has not been paid yet.'
        : asked === 'no_such_market' ? 'The service runs no market for this token.'
        : 'The service did not take the request.';
      setText('engine-fees-state', registered ? words : `${words} The service did not take your shielded address.`);
    } catch (error) {
      setText('engine-fees-state', whyNot(error));
    } finally {
      feesButton.disabled = false;
      working = false;
    }
  })();
});

byId<HTMLFormElement>('engine-paid-form').addEventListener('submit', (event) => {
  event.preventDefault();
  void (async () => {
    if (!shown) {
      setText('engine-paid-state', 'Show a market first.');
      return;
    }
    const wallet = await unlocked();
    if (!wallet) {
      setText('engine-paid-state', NO_WALLET);
      return;
    }
    const market = shown;
    paidButton.disabled = true;
    working = true;
    byId('engine-paid-facts').hidden = true;
    byId('engine-paid-notes').replaceChildren();
    setText('engine-paid-state', 'Reading this market\'s newest transactions from the ledger…');
    try {
      // Nothing is sent and nothing is signed: the ledger is read, and the wallet's viewing key is tried on what it holds.
      const ledger = remembering(engineLedger());
      const config = await site.config();
      const got = await paid(wallet, ledger, config, address(market), { pages: PAID_PAGES });
      // What became of the orders this browser kept for this market: each is looked for among the same transactions,
      // by the tags the service publishes what it pays that order under. Nothing more is asked of the ledger.
      const mine = keptOrders(localStorage, wallet.address).filter((order) => order.mint === market);
      if (mine.length > 0) {
        const at = await marketAddress(config.program, address(market), config.service.viewingPublicKey.toBytes());
        const kept = mine.map((order) => keptTerms(order, config.program, at, wallet.shielded));
        const told = kept.flatMap((one) => (one === null ? [] : [one]));
        const became = await whatBecame(ledger, config, address(market), told, { pages: PAID_PAGES });
        let next = 0;
        mine.forEach((order, i) => fates.set(order.signature, fateWords(kept[i] === null ? null : became.fates[next++] ?? null, became.more)));
        await paintOrders();
      }
      setText('engine-paid-tokens', `${units(got.tokens, TOKEN_DECIMALS)} tokens`);
      setText('engine-paid-sol', `${units(got.lamports, 9)} SOL`);
      setText('engine-paid-read', readWords(got));
      byId('engine-paid-notes').replaceChildren(
        ...got.notes.map((note) => {
          const item = document.createElement('li');
          item.textContent = noteWords(note, market);
          return item;
        }),
      );
      byId('engine-paid-facts').hidden = false;
      setText('engine-paid-state', paidWords(got));
    } catch (error) {
      setText('engine-paid-state', whyNot(error));
    } finally {
      paidButton.disabled = false;
      working = false;
    }
  })();
});

/** What was read for one wallet is not another's: it is taken away when the wallet changes. */
function forgetPaid(): void {
  byId('engine-paid-facts').hidden = true;
  byId('engine-paid-notes').replaceChildren();
  setText('engine-paid-state', 'For the market shown above.');
}

// The header's wallet panel asks before it changes the wallet under this page, and tells it afterwards: what is kept
// here is kept for each wallet by itself, and an estimate was made for nobody in particular.
watchWallet({
  busy: () => working,
  changed: () => {
    forgetPaid();
    fates.clear();
    return paintOrders();
  },
});
void paintOrders();

// Where the engine stands on the ledger is asked as the page opens, and again while the launch form is closed: the
// form opens by itself when a launch can be sent (`../ghost-engine-stage.ts`).
const stage = watchStage({ button: launchButton, state: byId('engine-launch-state'), config: () => site.config() });

// A market named in the address of this page is shown as the page opens: the front page's list leads here so.
const named = new URLSearchParams(location.search).get('mint');
if (named !== null && named.trim() !== '') {
  mint.value = named.trim().slice(0, 64);
  byId<HTMLFormElement>('engine-form').requestSubmit();
}
