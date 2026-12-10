import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { type Plugin, defineConfig } from 'vite';
import { nodePolyfills } from 'vite-plugin-node-polyfills';
import { engineFooter } from './src/ghost-engine-footer.js';

const root = import.meta.dirname;

/** Replaces `<!--#name-->` with `partials/name.html`, so every page shares one shell. */
function partials(): Plugin {
  return {
    name: 'pcf-partials',
    transformIndexHtml: {
      order: 'pre',
      handler(html) {
        // A build made with GHOST_ENGINE_ONLY=YES has the engine's foot on every page: the site's own, with what it says of launching changed.
        if (process.env['GHOST_ENGINE_ONLY'] === 'YES') html = html.replace('<!--#footer-->', () => engineFooter(readFileSync(resolve(root, 'partials', 'footer.html'), 'utf8')));
        return html.replace(/<!--#([a-z]+)-->/g, (_match, name: string) => readFileSync(resolve(root, 'partials', `${name}.html`), 'utf8'));
      },
    },
  };
}

/** In development, every address under /docs is the docs page, as it is on the server. */
function docsPaths(): Plugin {
  return {
    name: 'pcf-docs-paths',
    configureServer(server) {
      server.middlewares.use((request, _response, next) => {
        if (request.url && /^\/docs\/[a-z0-9-]+\/?(\?.*)?$/.test(request.url)) request.url = '/docs.html';
        next();
      });
    },
  };
}

/**
 * The two faces every page opens with: the one that is read and the one its
 * title is set in (see web/src/fonts.css). Their other files, for letters
 * outside basic Latin, are fetched only by a page that uses such a letter.
 */
const PRELOADED_FONTS: readonly RegExp[] = [/(^|\/)instrument-sans-latin-wght-normal-[\w-]+\.woff2$/, /(^|\/)unbounded-latin-wght-normal-[\w-]+\.woff2$/];

/**
 * Has every page ask for the interface's fonts as soon as the page itself
 * arrives, instead of after the stylesheet has been read and found to need
 * them. A file's built name is only known once the build has named it, so the
 * lines are added then. In development there is nothing to add.
 */
function preloadFont(): Plugin {
  return {
    name: 'pcf-preload-font',
    transformIndexHtml: {
      order: 'post',
      handler(html, context) {
        const built = Object.keys(context.bundle ?? {});
        const files = PRELOADED_FONTS.map((pattern) => built.find((name) => pattern.test(name))).filter((name): name is string => Boolean(name));
        if (files.length === 0) return html;
        return {
          html,
          tags: files.map((file) => ({ tag: 'link', attrs: { rel: 'preload', as: 'font', type: 'font/woff2', href: `/${file}`, crossorigin: true }, injectTo: 'head' as const })),
        };
      },
    },
  };
}

/**
 * The tint a visitor chose has to be on the page before the page is first
 * drawn, so the few lines that set it (src/tint-boot.js) run as a plain script
 * in the head, ahead of every module. The build names the file after its
 * contents, like every other script, so a browser keeps it for good, and the
 * site's content policy lets it run because it comes from this site. In
 * development the source file is served as it is.
 */
function tintBoot(): Plugin {
  let building = false;
  return {
    name: 'pcf-tint-boot',
    configResolved(config) {
      building = config.command === 'build';
    },
    buildStart() {
      if (building) this.emitFile({ type: 'asset', name: 'tint-boot.js', source: readFileSync(resolve(root, 'src/tint-boot.js'), 'utf8') });
    },
    transformIndexHtml: {
      order: 'post',
      handler(html, context) {
        const built = Object.keys(context.bundle ?? {}).find((name) => /(^|\/)tint-boot-[\w-]+\.js$/.test(name));
        const src = building ? (built ? `/${built}` : '') : '/src/tint-boot.js';
        if (!src) throw new Error('The tint script was not built, so no page can ask for it.');
        return { html, tags: [{ tag: 'script', attrs: { src }, injectTo: 'head-prepend' as const }] };
      },
    },
  };
}

export default defineConfig({
  root,
  publicDir: resolve(root, 'public'),
  plugins: [
    partials(),
    docsPaths(),
    preloadFont(),
    tintBoot(),
    // The Meteora SDKs and web3.js expect Node's Buffer and process in the browser.
    nodePolyfills({ include: ['buffer', 'process', 'util', 'stream', 'events', 'crypto'], globals: { Buffer: true, process: true, global: true } }),
  ],
  build: {
    outDir: resolve(root, 'dist'),
    emptyOutDir: true,
    target: 'es2022',
    sourcemap: false,
    // Nothing is inlined as a data: address. The site's content policy lets fonts load from this origin only,
    // so a small font file written into the stylesheet would be refused by the browser.
    assetsInlineLimit: 0,
    // The Rings hasher ships its WASM inlined; the trading pages load one large chunk, the market, protocol and docs pages do not.
    chunkSizeWarningLimit: 8000,
    rollupOptions: {
      input: {
        index: resolve(root, 'index.html'),
        analytics: resolve(root, 'analytics.html'),
        create: resolve(root, 'create.html'),
        token: resolve(root, 'token.html'),
        swap: resolve(root, 'swap.html'),
        rings: resolve(root, 'rings.html'),
        wallet: resolve(root, 'wallet.html'),
        pay: resolve(root, 'pay.html'),
        view: resolve(root, 'view.html'),
        prvmax: resolve(root, 'prvmax.html'),
        protocol: resolve(root, 'protocol.html'),
        ghostMarkets: resolve(root, 'ghost-markets.html'),
        ghostEngine: resolve(root, 'ghost-engine.html'),
        ghostHome: resolve(root, 'ghost-home.html'),
        ghostLaunch: resolve(root, 'ghost-launch.html'),
        nativeLaunch: resolve(root, 'native-launch.html'),
        nativeMarkets: resolve(root, 'native-markets.html'),
        nativeToken: resolve(root, 'native-token.html'),
        nativeFees: resolve(root, 'native-fees.html'),
        docs: resolve(root, 'docs.html'),
      },
    },
  },
  server: {
    port: 5173,
    proxy: {
      '/api': 'http://127.0.0.1:8080',
      '/u': 'http://127.0.0.1:8080',
    },
  },
});
