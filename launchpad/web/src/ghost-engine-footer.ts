/**
 * The foot of every page, for a build of this site whose one way to launch
 * a token is the GHOST engine (`GHOST_ENGINE_ONLY=YES` set for the build).
 *
 * It is made from the site's own foot (`web/partials/footer.html`), so that
 * the release stamp, the notice's link and everything else in it stay the
 * site's: three things are changed and nothing is written twice. The facts
 * about launching become the engine's; the links to the native markets
 * give way to one link to the engine; and the foot carries a mark by which
 * the server can tell what the build was made for.
 *
 * If the site's foot is no longer written as this file knows it, the build
 * fails here and says so: a foot that still named a closed way to launch
 * would be worse than no build.
 *
 * Nothing in this file needs a browser or a file system: it turns one text
 * into another.
 */
import { CREATOR_SHARE, FEE_TIERS_BPS } from '../../shared/src/ghost-engine/profile.js';

/** What a build made for the engine alone carries in the foot of every page. */
export const ENGINE_BUILD_MARK = 'data-launches="ghost-engine"';

const percent = (bps: number): string => `${bps / 100}%`;
const creator = Number((CREATOR_SHARE[0] * 100n) / CREATOR_SHARE[1]);

/** The facts in the foot, for the engine: each is what the launch profile says. */
export const ENGINE_FACTS: readonly string[] = [
  'Solana Privacy Rings',
  'GHOST engine markets',
  `Fees fixed at ${FEE_TIERS_BPS.slice(0, -1).map(percent).join(', ')} or ${percent(FEE_TIERS_BPS[FEE_TIERS_BPS.length - 1] as number)}`,
  `Engine fees: Creator ${creator}% / Platform ${100 - creator}%`,
  'A completed curve becomes a pool nobody can take out',
  'Self-custodial',
];

/**
 * The links of the site's foot that lead to the native markets. A build for the engine alone has none of them in
 * its foot: the first gives way to the engine's link. (Two of the three pages are still served, for whoever holds
 * something in a native market, and the wallet page leads there: see `server/src/ghost-engine-only.ts`.)
 */
const NATIVE_LINKS: readonly string[] = ['<a href="/ghost-markets">GHOST program</a>', '<a href="/native-markets">Native markets</a>', '<a href="/native-fees">Native fees</a>'];
const ENGINE_LINK = '<a href="/ghost-engine">GHOST engine</a>';
const OPENING = '<footer class="site-footer">';
const FACTS = /<ul class="footer-facts">.*?<\/ul>/gs;

function times(text: string, part: string): number {
  return text.split(part).length - 1;
}

/** Makes the engine's foot from the site's. Throws where the site's foot is not written as this file knows it. */
export function engineFooter(footer: string): string {
  const no = (what: string): never => {
    throw new Error(`The foot of the pages (web/partials/footer.html) is not written as the build for GHOST_ENGINE_ONLY knows it: ${what}. The foot for the engine cannot be made from it.`);
  };
  if (times(footer, OPENING) !== 1) no('it does not open once as the site\'s foot opens');
  const facts = footer.match(FACTS) ?? [];
  if (facts.length !== 1) no('it does not hold one list of facts');
  for (const link of NATIVE_LINKS) if (times(footer, link) !== 1) no(`it does not hold once the link ${link}`);
  if (footer.includes(ENGINE_BUILD_MARK) || footer.includes(ENGINE_LINK)) no('it is the engine\'s foot already');
  let made = footer.replace(OPENING, `<footer class="site-footer" ${ENGINE_BUILD_MARK}>`);
  made = made.replace(facts[0] as string, `<ul class="footer-facts">${ENGINE_FACTS.map((fact) => `<li>${fact}</li>`).join('')}</ul>`);
  made = made.replace(NATIVE_LINKS[0] as string, ENGINE_LINK);
  for (const link of NATIVE_LINKS.slice(1)) made = made.replace(link, '');
  return made;
}
