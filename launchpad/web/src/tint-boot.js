/*
 * Sets the visitor's tint before the page is first drawn. It runs ahead of
 * every module, so it stands alone: no imports, nothing newer than a browser
 * from years ago understands. The names are the ones in tint.ts; the default
 * tint needs no attribute, so only the others are listed here.
 */
(function () {
  try {
    var kept = localStorage.getItem('pcf.tint');
    if (kept === 'ice' || kept === 'amber') document.documentElement.setAttribute('data-tint', kept);
  } catch (error) {
    /* A browser that keeps nothing shows the first tint. */
  }
})();
