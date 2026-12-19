import '../ghost-engine.css';
import { address } from '@solana/kit';
import { type LaunchForm, type LaunchStep, type OrderReview, reviewOrder, FlowError, askForFees, buy, launch, launchFormProblem, paid, whatBecame } from '../../../shared/src/ghost-engine/flows.js';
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
const toleranceInput = byId<HTMLSelectElement>('engine-tolerance');
const durationInput = byId<HTMLSelectElement>('engine-good-for');
const launchButton = byId<HTMLButtonElement>('engine-launch');
const feesButton = byId<HTMLButtonElement>('engine-fees');
const paidButton = byId<HTMLButtonElement>('engine-paid');
/** The market that is shown, by its token address, and the amount the last estimate was for. */
let shown = '';
let estimated: OrderReview | null = null;
let revision = 0;
function invalidateQuote(): void {
  ++revision;
  estimated = null;
  orderForm.hidden = true;
  byId('engine-quote-facts').hidden = true;
}
mint.addEventListener('input', () => {
  invalidateQuote();
  shown = '';
  quoteButton.disabled = true;
  byId('engine-facts').hidden = true;
  byId('engine-curve').hidden = true;
});
/** True while this page is sending something for the wallet in use: the wallet is not to be changed under it. */
let working = false;
// A wallet change supersedes outstanding ledger and purchase callbacks. Order renders also
// have their own sequence because more than one can start during the same wallet session.
let walletRevision = 0;
let ordersRevision = 0;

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
async function paintOrders(locked = false): Promise<void> {
  const request = ++ordersRevision;
  const session = locked ? null : await getSession().catch(() => null);
  if (request !== ordersRevision) return;
  const list = byId('engine-orders');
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
    if (working) return;
    const request = ++revision;
    const requestedMint = mint.value.trim();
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
      const market = await showMarket(requestedMint);
      if (request !== revision) return;
      if (!market.shown) {
        setText('engine-state', market.why === 'not_open' ? 'This market is created and not open yet.' : 'The engine runs no market for this token.');
        return;
      }
      setText('engine-state', 'Shown in steps, and rounded.');
      setText('engine-phase', phaseWords(market.phase));
      // In dollars, at the price of SOL this site's server hands out, with the figure in SOL kept as the title; in SOL
      // where it has no price. An order is made and paid in SOL either way.
      const usd = await askUsdSoon();
      if (request !== revision) return;
      shown = requestedMint;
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
      if (request === revision) unavailable(error, 'engine-state');
    }
  })();
});

side.addEventListener('change', () => {
  const buying = side.value === 'buy';
  setText('engine-amount-label', buying ? 'You pay' : 'You sell');
  setText('engine-amount-unit', buying ? 'SOL' : 'tokens');
  invalidateQuote();
});

amount.addEventListener('input', invalidateQuote);

byId<HTMLFormElement>('engine-quote-form').addEventListener('submit', (event) => {
  event.preventDefault();
  void (async () => {
    if (working) return;
    const request = ++revision;
    const market = shown;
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
      const q = await estimate(market, buying ? 'buy' : 'sell', value);
      if (request !== revision) return;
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
        const slot = await engineLedger().slot();
        if (request !== revision || market !== shown) return;
        estimated = reviewOrder(address(market), 'buy', value, q, slot, Number(toleranceInput.value), BigInt(durationInput.value));
        orderForm.hidden = false;
        setText('engine-order-state', 'A purchase with SOL from your wallet is a public order: that you made it, and for how much, anybody can see. Its limit, its last slot and the address it pays are for the service alone.');
      } else {
        setText('engine-order-state', 'A sale is paid from shielded notes and needs a proof from your wallet. This page does not make one yet.');
      }
    } catch (error) {
      if (request !== revision) return;
      invalidateQuote();
      setText('engine-quote-state', whyNot(error));
    }
  })();
});

orderForm.addEventListener('submit', (event) => {
  event.preventDefault();
  void (async () => {
    if (working) return;
    const session = walletRevision;
    const displayed = estimated;
    if (!displayed || displayed.mint !== shown || shown !== mint.value.trim() || side.value !== 'buy' || typed(amount.value, 9) !== displayed.amount) {
      setText('engine-order-state', 'Estimate a purchase first.');
      return;
    }
    orderButton.disabled = true;
    working = true;
    try {
      const market = displayed.mint;
      const goodFor = BigInt(durationInput.value);
      const tolerance = Number(toleranceInput.value);
      const approved = reviewOrder(market, 'buy', displayed.amount, displayed.estimate, displayed.slot, tolerance, goodFor);
      const wallet = await unlocked();
      if (session !== walletRevision) return;
      if (!wallet) {
        setText('engine-order-state', NO_WALLET);
        return;
      }
      const config = await site.config();
      if (session !== walletRevision) return;
      if (estimated !== displayed || tolerance !== Number(toleranceInput.value) || goodFor !== BigInt(durationInput.value)) {
        setText('engine-order-state', 'The form changed. Review your order again.');
        return;
      }
      const q = approved.estimate;
      const confirmed = window.confirm([
        'Review public buy order',
        'Wallet ' + wallet.address,
        'Mint ' + market,
        'Deposit ' + units(approved.amount, 9) + ' SOL',
        'Estimated output ' + units(q.out, TOKEN_DECIMALS) + ' tokens',
        'Estimated market fee ' + units(q.fee, 9) + ' SOL',
        'Estimated change ' + units(q.change, 9) + ' SOL',
        'Maximum price ' + units(approved.limit, 21 - TOKEN_DECIMALS) + ' SOL per token',
        'Tolerance ' + (approved.toleranceBps / 100) + '%',
        'Valid through slot ' + approved.lastSlot,
        'A changed quote requires a new review. Continue to signing?',
      ].join('\n'));
      if (session !== walletRevision) return;
      if (!confirmed) {
        setText('engine-order-state', 'Cancelled. Nothing was signed.');
        return;
      }
      invalidateQuote();
      setText('engine-order-state', 'Checking the approved quote before signing…');
      const done = await buy(wallet, engineLedger(), site, config, market, approved.amount, { approved });
      keepOrder(localStorage, wallet.address, {
        mint: market,
        signature: done.signature,
        orderHash: hex(done.orderHash),
        lamports: done.lamports.toString(),
        limit: done.terms.limit.toString(),
        lastSlot: done.terms.lastSlot.toString(),
        nonce: done.terms.nonce.toString(),
        blinding: hex(done.blinding),
        madeAt: Date.now(),
      });
      // A sent order still belongs in the original wallet's recovery record.
      if (session !== walletRevision) return;
      setText('engine-order-state', `Your order is on the ledger. It is filled at the market's true price if that is at most ${limitOfOneToken(done.terms.limit)} SOL a token, within ${goodForWords(goodFor)} (by slot ${done.terms.lastSlot}). What it buys is paid to your shielded address.`);
      orderForm.hidden = true;
      estimated = null;
      await paintOrders();
    } catch (error) {
      if (session === walletRevision) setText('engine-order-state', whyNot(error));
    } finally {
      if (session === walletRevision) orderButton.disabled = false;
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
    if (working) return;
    const session = walletRevision;
    const market = shown;
    const current = () => session === walletRevision && market === shown;
    paidButton.disabled = true;
    working = true;
    byId('engine-paid-facts').hidden = true;
    byId('engine-paid-notes').replaceChildren();
    setText('engine-paid-state', 'Reading this market\'s newest transactions from the ledger…');
    try {
      const wallet = await unlocked();
      if (!current()) return;
      if (!wallet) {
        setText('engine-paid-state', NO_WALLET);
        return;
      }
      // Nothing is sent and nothing is signed: the ledger is read, and the wallet's viewing key is tried on what it holds.
      const ledger = remembering(engineLedger());
      const config = await site.config();
      if (!current()) return;
      const got = await paid(wallet, ledger, config, address(market), { pages: PAID_PAGES });
      if (!current()) return;
      // What became of the orders this browser kept for this market: each is looked for among the same transactions,
      // by the tags the service publishes what it pays that order under. Nothing more is asked of the ledger.
      const mine = keptOrders(localStorage, wallet.address).filter((order) => order.mint === market);
      if (mine.length > 0) {
        const at = await marketAddress(config.program, address(market), config.service.viewingPublicKey.toBytes());
        if (!current()) return;
        const kept = mine.map((order) => keptTerms(order, config.program, at, wallet.shielded));
        const told = kept.flatMap((one) => (one === null ? [] : [one]));
        const became = await whatBecame(ledger, config, address(market), told, { pages: PAID_PAGES });
        if (!current()) return;
        let next = 0;
        mine.forEach((order, i) => fates.set(order.signature, fateWords(kept[i] === null ? null : became.fates[next++] ?? null, became.more)));
        await paintOrders();
        if (!current()) return;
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
      if (current()) setText('engine-paid-state', whyNot(error));
    } finally {
      if (current()) paidButton.disabled = false;
      working = false;
    }
  })();
});

/** What was read for one wallet is not another's: it is taken away when the wallet changes. */
function forgetPaid(): void {
  byId('engine-paid-facts').hidden = true;
  setText('engine-paid-tokens', '—');
  setText('engine-paid-sol', '—');
  setText('engine-paid-read', '—');
  byId('engine-paid-notes').replaceChildren();
  setText('engine-paid-state', 'For the market shown above.');
}

// Remove all details synchronously, before looking up the replacement wallet.
watchWallet({
  busy: () => working,
  changed: (change) => {
    ++walletRevision;
    byId('engine-orders').replaceChildren();
    setText('engine-orders-state', '');
    setText('engine-order-state', '');
    if (shown) invalidateQuote();
    orderButton.disabled = false;
    paidButton.disabled = !shown;
    forgetPaid();
    fates.clear();
    return paintOrders(change === 'lock');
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
