/**
 * The list of the engine's markets on the GHOST engine page. It is read
 * from this site when the page opens and when it is asked for again. A row
 * is built of text: nothing a creator typed becomes markup, and a link is a
 * link only where it is a plain https address.
 */
import '../ghost-engine.css';
import { EngineUnavailable, countWords, listMarkets, shownRow } from '../ghost-engine-markets.js';
import { byId, setText } from '../ui.js';

const list = byId<HTMLUListElement>('engine-markets');
const again = byId<HTMLButtonElement>('engine-markets-again');

function part(tag: 'span' | 'code' | 'strong', className: string, text: string): HTMLElement {
  const node = document.createElement(tag);
  node.className = className;
  node.textContent = text;
  return node;
}

/** Puts a market of the list into the form at the top of the page and asks for what is shown of it. */
function show(mint: string): void {
  const input = byId<HTMLInputElement>('engine-mint');
  input.value = mint;
  byId<HTMLFormElement>('engine-form').requestSubmit();
  byId('engine-market-title').scrollIntoView({ block: 'start' });
}

async function paint(): Promise<void> {
  again.disabled = true;
  setText('engine-markets-state', 'Reading…');
  try {
    const answer = await listMarkets();
    list.replaceChildren(
      ...answer.markets.map((market) => {
        const row = shownRow(market);
        const item = document.createElement('li');
        item.dataset['mint'] = row.mint;
        const button = document.createElement('button');
        button.type = 'button';
        button.className = 'btn secondary engine-market-show';
        button.textContent = 'Show';
        button.setAttribute('aria-label', `Show the market of ${row.symbol}, ${row.mint}`);
        button.addEventListener('click', () => show(row.mint));
        const head = document.createElement('div');
        head.className = 'engine-market-head';
        head.append(part('strong', 'engine-market-symbol', row.symbol), part('span', 'engine-market-name', row.name), button);
        const facts = document.createElement('div');
        facts.className = 'engine-market-facts';
        facts.append(part('span', 'engine-market-state', row.state), part('span', 'engine-market-fee', row.fee), part('span', 'engine-market-creator', row.creator));
        item.append(head, facts, part('code', 'engine-market-mint', row.mint));
        if (row.link !== '') {
          if (row.follow === null) {
            item.append(part('span', 'engine-market-link', row.link));
          } else {
            const anchor = document.createElement('a');
            anchor.className = 'engine-market-link';
            anchor.href = row.follow;
            anchor.rel = 'noopener noreferrer nofollow';
            anchor.target = '_blank';
            anchor.textContent = row.link;
            item.append(anchor);
          }
        }
        return item;
      }),
    );
    setText('engine-markets-state', countWords(answer));
  } catch (error) {
    list.replaceChildren();
    const code = error instanceof EngineUnavailable ? error.code : '';
    setText('engine-markets-state', code === 'ENGINE_NOT_CONNECTED' ? 'The GHOST engine is not connected to this site. Nothing can be listed.' : code === 'RATE_LIMIT' ? 'Asked too often. Wait a minute.' : 'The list could not be read.');
  } finally {
    again.disabled = false;
  }
}

byId<HTMLFormElement>('engine-markets-form').addEventListener('submit', (event) => {
  event.preventDefault();
  void paint();
});
void paint();
