/**
 * The launchpad's shape (`pad.css`): the navigation as a bar across the top
 * of every page, and the one thing this file puts into that bar, what a SOL
 * costs in dollars.
 *
 * The figure is the one the pages reckon their dollars with: this site's own
 * server hands it out (`usd.ts`), and it can be minutes old. Where the server
 * has no price the bar shows nothing in its place.
 */
import './pad.css';
import { askUsd } from './usd.js';

/** What the bar shows for a price of SOL: `$187.42`, or `$1,234` from a thousand dollars up. Empty where there is no price. */
export function solPriceWords(solUsd: number | null): string {
  if (solUsd === null || !Number.isFinite(solUsd) || solUsd <= 0) return '';
  if (solUsd >= 1000) return `$${Math.round(solUsd).toLocaleString('en-US')}`;
  return `$${solUsd.toFixed(2)}`;
}

/** Puts the price of SOL into the bar, before the network's light. Does nothing where the page has no bar. */
export function startPad(): void {
  try {
    const actions = document.querySelector('.nav-actions');
    if (!actions || actions.querySelector('[data-sol-usd]')) return;
    const chip = document.createElement('span');
    chip.className = 'pad-sol';
    chip.dataset['solUsd'] = '';
    chip.hidden = true;
    chip.title = 'What one SOL costs in dollars, as this site last read it. It can be minutes old.';
    const label = document.createElement('span');
    label.textContent = 'SOL';
    const figure = document.createElement('b');
    chip.append(label, figure);
    actions.prepend(chip);
    void askUsd().then((usd) => {
      const words = solPriceWords(usd.solUsd);
      figure.textContent = words;
      chip.hidden = words === '';
    });
  } catch {
    // A bar without the price is still the bar.
  }
}
