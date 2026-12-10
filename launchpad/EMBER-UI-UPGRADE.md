# EMBER — PrivacyCash.fun frontend redesign

This is a UI-focused update to the uploaded v41 repository, inspired by the supplied Helius palette and o1 exchange references. It is **not a new protocol release**. The existing on-chain programs, deployment records, transaction construction, signing, wallet storage, backend APIs, fee rules, privacy semantics, fonts, artwork and package versions are unchanged.

## What changed

- `web/src/ember.css`: shared warm charcoal/coral theme, teal/red market direction, responsive controls, touch navigation, reduced-motion behavior, trading panels, charts, wallets, activity and mobile layout.
- `web/index.html` and `web/src/pages/index.ts`: new launchpad dashboard, animated original ghost orbit, real API overview metrics, responsive discovery cards, ranking rail, 24h volume, graduation progress, and existing card/grid/table, search, filters, pagination and refresh behavior.
- `web/analytics.html` and `web/src/pages/analytics.ts`: new read-only analytics page using the existing `/api/stats`, `/api/rings/overview` and `/api/tokens` endpoints. No new API endpoints or dependencies are required. Missing/unavailable metrics remain unavailable. Volume values are in SOL equivalent (curve sizing rates for non-SOL pairs), not USD. Native metrics are bounded recent observations, not 24-hour or lifetime totals.
- `web/rings.html` and `web/src/pages/rings.ts`: unified explorer and activity presentation, linked from the header via `/rings?view=live`. Existing public-index behavior and encrypted-amount disclosures remain intact.
- `web/src/ui.ts`, header/head partials, manifest and Vite entry configuration: shared navigation, original logo, first-visit non-blocking 1.85-second intro (skipped for reduced motion; dismissed on pointer or keyboard interaction), five-item mobile dock, analytics entry, browser theme color.

The mockup's sample USD values, cross-chain data, quote latency and privacy/success percentages were deliberately not implemented as real statistics. No partnership or verified-private-execution claim is introduced. The public-vs-confidential distinction remains visible, and native markets remain unaudited.

## Run and deploy

Use Node.js 22.13+ and the original environment configuration. Run from the repository root:

```sh
npm ci
npm run typecheck
npm test
npm run build
npm start
```

For local development use `npm run dev:server` and `npm run dev:web` in separate terminals. The existing development proxy connects Vite to the configured local server. Production uses the existing Express static `.html` extension routing for `/analytics`. No deployment or wallet migration is needed for the UI itself. Back up your current deployment and use staging before replacing the production build. Do not alter or re-deploy the on-chain programs for this UI upgrade.

## Validation performed

- Transpilation syntax diagnostics: five changed TypeScript files passed.
- CSS parser validation: passed. Dashboard, Rings and analytics HTML IDs checked for duplicates.
- 28 existing dependency-free native catalog, token UI, live market and owner-trading tests passed:
  `node --test tests/native-unified-market.node.mjs tests/native-token-ui.node.mjs tests/native-market-live.node.mjs tests/native-owner-trading.node.mjs`
- Chromium in-memory fixture using the actual new card renderer, shell markup and stylesheet: 320, 375, 390, 768, 1024, 1440, 1920px; no page or header horizontal overflow in those tested dashboard fixtures. Mobile menu open and Escape-close worked; reduced-motion preview was used. Fixture numbers and assets are illustrative, not production data. The preview used fallback fonts because npm dependencies could not be installed here.
- Full dependency install was blocked by unavailable npm packages (offline cache miss and online install timeout), so full Vite build, type checking, live APIs, wallet operations and end-to-end behavior are not certified. Test all production pages on real mobile Safari/Chrome and connect a test wallet on a staging deployment before release. No transactions were performed, no website was deployed.

## Release review

- Confirm analytics route and all navigation links, server index data and unavailable states.
- Confirm card/grid/table changes, pair filters, pagination, chart refresh, and long token names with live data.
- Test launch/swap/wallet/Rings flows against the existing environment without changing signing or fee behavior.
- Check native-v41 registration and review state, public execution disclosures, and mobile keyboard/safe-area behavior.

To roll back the UI, restore the twelve changed/added frontend files from the original archive (remove the three new frontend files). The rest of the original repo is retained unchanged.
