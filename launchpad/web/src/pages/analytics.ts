import '../market.css';
import { api } from '../api.js';
import { compactSol } from '../format.js';
import { compact } from '../pairs.js';
import { mountRuntime } from '../shell.js';
import { sparkSvg } from '../spark.js';
import { byId, escapeHtml, initShell, setText, tokenArt } from '../ui.js';
import { NO_USD, askUsd, usdNote, usdOfLamports, usdOfUnits } from '../usd.js';

initShell('analytics');
void mountRuntime();
let loading = false;
const refresh = byId<HTMLButtonElement>('analytics-refresh');
const number = (value: number): string => Number.isFinite(value) ? value.toLocaleString() : '—';
const sol = (value: string): string => `${compactSol(value)} SOL`;
// Volumes and what is shielded are shown in dollars, at the price of SOL this site's server hands out; in SOL where it has none.
let usd = NO_USD;
const money = (lamports: string): string => usdOfLamports(lamports, usd) ?? sol(lamports);
const unit = (id: string, inSol: string): void => setText(id, usd.solUsd === null ? inSol : 'US dollars');
async function load(): Promise<void> {
  if (loading) return;
  loading = true;
  refresh.disabled = true;
  try {
    const [market, rings, trending, price] = await Promise.allSettled([api.stats(), api.ringOverview(), api.tokenPage({page: 1, sort: 'hot', query: ''}), askUsd()]);
    usd = price.status === 'fulfilled' ? price.value : NO_USD;
    unit('a-volume-unit', 'SOL equivalent'); unit('a-day-unit', 'SOL equivalent');
    const note = byId('a-usd-note');
    note.textContent = usd.solUsd === null ? '' : `${usdNote(usd)} A coin that stands for a dollar counts as one.`;
    note.hidden = usd.solUsd === null;
    if (market.status === 'fulfilled') {
      const v = market.value;
      setText('a-tokens', number(v.tokens)); setText('a-volume', money(v.volumeLamports));
      setText('a-day', money(v.volume24hLamports)); setText('a-grad', number(v.graduated));
    } else ['a-tokens','a-volume','a-day','a-grad'].forEach(id => setText(id,'—'));
    if (rings.status === 'fulfilled' && rings.value.enabled) {
      const v = rings.value;
      setText('a-tx',number(v.tx24h));setText('a-active',number(v.active24h));setText('a-assets',number(v.tokens));setText('a-shielded',money(v.solShielded));setText('a-shielded-unit', usd.solUsd === null ? 'Aggregate vault balance' : `${sol(v.solShielded)} in the vaults`);
      const counts = [['Shields',v.shields24h],['Unshields',v.unshields24h],['Transfers',v.transfers24h]] as const;
      const max = Math.max(1,...counts.map(([,value])=>value));
      byId('a-bars').innerHTML = counts.map(([label,value])=>`<div class="analytics-bar-row"><span>${label}</span><progress max="${max}" value="${Math.max(0,value)}" aria-label="${label}: ${number(value)}"></progress><b>${number(value)}</b></div>`).join('');
      setText('a-coverage', `${v.complete ? 'Configured history read.' : 'History is partial.'}${v.through ? ` Indexed through ${new Date(v.through).toLocaleString()}.` : ' No indexed timestamp yet.'}`);
    } else {
      ['a-tx','a-active','a-assets','a-shielded'].forEach(id=>setText(id,'—'));
      setText('a-bars','Rings index unavailable.');setText('a-coverage','');
    }
    if (trending.status === 'fulfilled') {
      byId('a-trending').innerHTML = trending.value.tokens.slice(0,6).map(t=>`<a class="analytics-token" href="/token?mint=${encodeURIComponent(t.mint)}"><span class="token-avatar">${tokenArt(t)}</span><span><b>$${escapeHtml(t.symbol)}</b><small>${escapeHtml(t.name)}</small></span><span class="tk-chart">${sparkSvg(t.spark??[])}</span><span class="analytics-value">${escapeHtml(usdOfUnits(t.volume24h, t.pair, usd) ?? compact(t.volume24h,t.pair))}</span></a>`).join('') || '<p class="muted">No indexed markets.</p>';
    } else setText('a-trending','Market list unavailable.');
    const available = [market.status === 'fulfilled',rings.status === 'fulfilled' && rings.value.enabled,trending.status === 'fulfilled'];
    setText('analytics-state', `${available.every(Boolean) ? 'Index data read' : available.some(Boolean) ? 'Some data sources unavailable' : 'Data sources unavailable'} · ${new Date().toLocaleTimeString()}`);
  } catch { setText('analytics-state','Could not read index data. Try refreshing.'); }
  finally {loading=false;refresh.disabled=false;}
}
refresh.addEventListener('click',()=>void load());
void load();
window.setInterval(()=>{if(!document.hidden)void load();},30_000);
