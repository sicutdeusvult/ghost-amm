/**
 * A browser for the tests that press the engine's page: Chrome or Chromium,
 * started without a window and driven over its own debugging protocol with
 * nothing but what Node has (a child process and a WebSocket). No package is
 * added for it.
 *
 * The browser gets a folder of its own, which is removed again, talks to no
 * proxy, and is told no address but the ones a test gives it. It is a real
 * browser all the same: a page a test opens runs as a visitor's would.
 *
 * A page is pressed with the browser's own pointer, at the middle of the
 * thing that is to be pressed, and only where that thing is the topmost
 * there: what a notice, a menu or another part of the page lies over cannot
 * be pressed, as a visitor could not press it. A field is pressed into in
 * the same way before its value is set, and a list before one of its
 * options is chosen; the value itself is set by script.
 *
 * A browser keeps the pages it opens apart from the machine by a sandbox of
 * its own. Run by root it refuses to start with it, and some machines do not
 * let it make one; there it is started without, where it is root that runs
 * it or `GHOST_ENGINE_BROWSER_NO_SANDBOX` is 1. The pages these tests open
 * are this repository's own, served from this machine.
 */
import { expect } from 'vitest';
import { type ChildProcess, spawn } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

/** Where a browser may be, in the order they are tried, after what `GHOST_ENGINE_BROWSER` names. */
const USUAL = ['google-chrome', 'google-chrome-stable', 'chromium', 'chromium-browser'];

/** The browser these tests may drive: the program `GHOST_ENGINE_BROWSER` names, or the first of the usual ones on the path. */
export function browserProgram(): string | undefined {
  const named = process.env['GHOST_ENGINE_BROWSER'];
  if (named) return existsSync(named) ? named : undefined;
  for (const folder of (process.env['PATH'] ?? '').split(':').filter(Boolean)) {
    for (const name of USUAL) if (existsSync(join(folder, name))) return join(folder, name);
  }
  return undefined;
}

interface Answer {
  readonly id?: number;
  readonly result?: Record<string, unknown>;
  readonly error?: { readonly message?: string };
  readonly method?: string;
  readonly params?: Record<string, unknown>;
  readonly sessionId?: string;
}

/** A page of the browser. */
export interface BrowserPage {
  /** Goes to an address and waits until the page has loaded. */
  goto(url: string): Promise<void>;
  /** Runs an expression in the page and hands back what it gives, as JSON gives it. A promise is waited for. */
  evaluate<T>(expression: string): Promise<T>;
  /** The text of the element a selector names, as a visitor reads it. Throws where there is none. */
  text(selector: string): Promise<string>;
  /** Whether the element a selector names is there and not hidden. The page is scrolled to it first, as a visitor would. */
  shown(selector: string): Promise<boolean>;
  /** Makes the window so many points wide and tall, as a phone's (with touch) or as a desk's. */
  size(width: number, height: number, phone: boolean): Promise<void>;
  /** Has the browser say, or stop saying, that its user asked for less motion. */
  lessMotion(asked: boolean): Promise<void>;
  /** Presses and lets go a key that has a name (ArrowRight, PageDown, End), with nothing typed. */
  key(name: string): Promise<void>;
  /** A picture of the window as it stands: the bytes of a PNG file. */
  window(): Promise<Uint8Array>;
  /** How many elements a selector names. */
  count(selector: string): Promise<number>;
  /** Presses into a field with the pointer, then sets its value, with the events a page listens for. */
  fill(selector: string, value: string): Promise<void>;
  /** Looks that a list can be reached with the pointer, then chooses an option of it by its value. */
  choose(selector: string, value: string): Promise<void>;
  /**
   * Presses the element a selector names with the pointer, at its middle. Throws where it is not there, is
   * disabled, has no size, or something else lies over it.
   */
  press(selector: string): Promise<void>;
  /** What lies over the middle of an element, in words; '' where the element itself is the topmost thing there. */
  covered(selector: string): Promise<string>;
  /** Turns the wheel over the middle of an element: so many points down. */
  wheel(selector: string, down: number): Promise<void>;
  /** Waits until the text of an element is what `is` takes, and hands it back. Throws with what it says instead when the time is over. */
  until(selector: string, is: (text: string) => boolean, milliseconds?: number): Promise<string>;
  /** What the page wrote to its console, and the errors nothing caught, since it was opened. */
  said(): readonly string[];
  errors(): readonly string[];
  /**
   * What the browser itself wrote down about the page, each line with its kind in brackets: `security` where the
   * page's own policy refused it something, `network` for an answer that was no success, and the like.
   */
  logged(): readonly string[];
  /** Every address the page asked for, as it asked. */
  asked(): readonly string[];
  /** Every answer the page was given that was no success: its status, and the address. */
  refused(): readonly string[];
  /** A picture of the page as the browser has drawn it, from its top to its end: the bytes of a PNG file. */
  picture(): Promise<Uint8Array>;
  /** Waits until the tab stands at a page of this path, loaded: after a press that leads to another page. */
  arrived(path: string, milliseconds?: number): Promise<void>;
}

export interface Browser {
  page(): Promise<BrowserPage>;
  /** The browser's own word for what it is. */
  readonly version: string;
  close(): Promise<void>;
}

const quoted = (value: string): string => JSON.stringify(value);

/** Starts a browser without a window. `program` is what `browserProgram` found. */
export async function startBrowser(program: string): Promise<Browser> {
  // One folder of its own for everything the browser writes: its profile, and its files of the moment, which
  // it would otherwise leave in the system's folder for them. The folder goes when the browser is closed.
  const home = mkdtempSync(join(tmpdir(), 'ghost-engine-browser-'));
  const profile = join(home, 'profile');
  const moment = join(home, 'tmp');
  mkdirSync(profile);
  mkdirSync(moment);
  // A browser keeps a socket under a name of its own in its folder for files of the moment, and the name of a
  // socket cannot be long: where that folder lies too deep, the browser would not start, and would not say why.
  if (join(moment, 'org.chromium.Chromium.XXXXXX', 'SingletonSocket').length > 104) {
    rmSync(home, { recursive: true, force: true });
    throw new Error(`the folder for files of the moment lies too deep for a browser's sockets (${tmpdir()}): give a shorter one as TMPDIR`);
  }
  const flags = [
    '--headless=new', '--remote-debugging-port=0', `--user-data-dir=${profile}`, '--no-first-run', '--no-default-browser-check', '--disable-gpu', '--disable-extensions',
    '--disable-background-networking', '--disable-component-update', '--disable-sync', '--metrics-recording-only', '--no-proxy-server', '--window-size=1280,900',
    '--disable-breakpad', '--disable-crash-reporter', '--password-store=basic', '--use-mock-keychain',
    ...(process.getuid?.() === 0 || process.env['GHOST_ENGINE_BROWSER_NO_SANDBOX'] === '1' ? ['--no-sandbox'] : []),
    'about:blank',
  ];
  // A group of its own: whatever the browser starts ends with it.
  const child: ChildProcess = spawn(program, flags, { stdio: ['ignore', 'ignore', 'pipe'], detached: true, env: { PATH: process.env['PATH'] ?? '', HOME: home, TMPDIR: moment, LANG: 'C.UTF-8' } });
  const endAll = (signal: NodeJS.Signals): void => {
    try {
      if (child.pid !== undefined) process.kill(-child.pid, signal);
    } catch {
      /* the group is gone */
    }
  };
  let wrote = '';
  const where = await new Promise<string>((resolve, reject) => {
    const late = setTimeout(() => reject(new Error(`the browser did not say where it listens: ${wrote.slice(-300)}`)), 60_000);
    child.stderr?.on('data', (chunk: Buffer) => {
      wrote += chunk.toString('utf8');
      const found = /DevTools listening on (ws:\/\/127\.0\.0\.1:\d+\/\S+)/.exec(wrote);
      if (found?.[1]) {
        clearTimeout(late);
        resolve(found[1]);
      }
    });
    child.once('exit', (code) => {
      clearTimeout(late);
      const sandbox = /sandbox/i.test(wrote) ? ' This machine does not let the browser make its sandbox: GHOST_ENGINE_BROWSER_NO_SANDBOX=1 starts it without one.' : '';
      reject(new Error(`the browser ended before it listened (${code}): ${wrote.slice(-300)}${sandbox}`));
    });
    child.once('error', (error) => {
      clearTimeout(late);
      reject(error);
    });
  });
  const socket = new WebSocket(where);
  await new Promise<void>((resolve, reject) => {
    socket.addEventListener('open', () => resolve(), { once: true });
    socket.addEventListener('error', () => reject(new Error('the browser did not take a connection')), { once: true });
  });
  let next = 0;
  const waiting = new Map<number, { resolve: (result: Record<string, unknown>) => void; reject: (error: Error) => void }>();
  const listeners = new Map<string, ((method: string, params: Record<string, unknown>) => void)[]>();
  socket.addEventListener('message', (event) => {
    const answer = JSON.parse(String(event.data)) as Answer;
    if (answer.id !== undefined) {
      const one = waiting.get(answer.id);
      waiting.delete(answer.id);
      if (answer.error) one?.reject(new Error(answer.error.message ?? 'the browser refused'));
      else one?.resolve(answer.result ?? {});
      return;
    }
    if (answer.method && answer.sessionId) for (const listener of listeners.get(answer.sessionId) ?? []) listener(answer.method, answer.params ?? {});
  });
  const send = (method: string, params: Record<string, unknown> = {}, sessionId?: string): Promise<Record<string, unknown>> =>
    new Promise((resolve, reject) => {
      const id = ++next;
      waiting.set(id, { resolve, reject });
      socket.send(JSON.stringify({ id, method, params, ...(sessionId ? { sessionId } : {}) }));
    });
  const version = String((await send('Browser.getVersion'))['product'] ?? 'a browser');

  async function page(): Promise<BrowserPage> {
    const { targetId } = (await send('Target.createTarget', { url: 'about:blank' })) as { targetId: string };
    const { sessionId } = (await send('Target.attachToTarget', { targetId, flatten: true })) as { sessionId: string };
    const said: string[] = [];
    const logged: string[] = [];
    const errors: string[] = [];
    const asked: string[] = [];
    const refused: string[] = [];
    let loaded: (() => void) | undefined;
    listeners.set(sessionId, [
      (method, params) => {
        if (method === 'Runtime.consoleAPICalled') {
          const args = (params['args'] as readonly { value?: unknown; description?: string }[] | undefined) ?? [];
          said.push(`${String(params['type'])}: ${args.map((a) => (a.value === undefined ? a.description ?? '' : String(a.value))).join(' ').slice(0, 400)}`);
        } else if (method === 'Log.entryAdded') {
          const entry = params['entry'] as { source?: string; level?: string; text?: string; url?: string } | undefined;
          logged.push(`${entry?.level ?? ''}: [${entry?.source ?? ''}] ${entry?.text ?? ''}${entry?.url ? ` (${entry.url})` : ''}`.slice(0, 600));
        } else if (method === 'Runtime.exceptionThrown') {
          const details = params['exceptionDetails'] as { text?: string; exception?: { description?: string } } | undefined;
          errors.push(`${details?.text ?? ''} ${details?.exception?.description ?? ''}`.trim().slice(0, 600));
        } else if (method === 'Network.requestWillBeSent') {
          const request = params['request'] as { url?: string; method?: string } | undefined;
          asked.push(`${request?.method ?? ''} ${request?.url ?? ''}`);
        } else if (method === 'Network.responseReceived') {
          const response = params['response'] as { url?: string; status?: number } | undefined;
          if ((response?.status ?? 0) >= 400) refused.push(`${response?.status ?? 0} ${response?.url ?? ''}`);
        } else if (method === 'Network.loadingFailed') {
          if (params['canceled'] !== true) refused.push(`failed ${String(params['errorText'] ?? '')}`);
        } else if (method === 'Page.loadEventFired') {
          loaded?.();
        }
      },
    ]);
    const tell = (method: string, params: Record<string, unknown> = {}) => send(method, params, sessionId);
    await tell('Page.enable');
    await tell('Runtime.enable');
    await tell('Network.enable');
    await tell('Log.enable');
    async function evaluate<T>(expression: string): Promise<T> {
      const got = (await tell('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true, userGesture: true })) as {
        result?: { value?: unknown };
        exceptionDetails?: { text?: string; exception?: { description?: string } };
      };
      if (got.exceptionDetails) throw new Error(`in the page: ${got.exceptionDetails.exception?.description ?? got.exceptionDetails.text ?? 'an error'}`.slice(0, 600));
      return got.result?.value as T;
    }
    const element = (selector: string): string => `(() => { const e = document.querySelector(${quoted(selector)}); if (!e) throw new Error('the page has no ' + ${quoted(selector)}); return e; })()`;
    const text = (selector: string): Promise<string> => evaluate<string>(`${element(selector)}.innerText`);
    /**
     * Where the pointer finds an element: its middle, once the window has it in view, and what the browser says
     * is the topmost thing at that point. `over` is '' where that is the element itself or something inside it.
     */
    const where = (selector: string): Promise<{ x: number; y: number; over: string }> =>
      evaluate(`(() => {
        const e = ${element(selector)};
        if (e.disabled) throw new Error(${quoted(selector)} + ' cannot be pressed now');
        e.scrollIntoView({ block: 'center', inline: 'center', behavior: 'instant' });
        const r = e.getBoundingClientRect();
        const x = r.left + r.width / 2, y = r.top + r.height / 2;
        if (r.width < 1 || r.height < 1) return { x, y, over: 'it has no size: it is not shown' };
        if (x < 0 || y < 0 || x >= window.innerWidth || y >= window.innerHeight) return { x, y, over: 'it is outside the window' };
        const top = document.elementFromPoint(x, y);
        if (top === null) return { x, y, over: 'nothing is there for a pointer' };
        if (top === e || e.contains(top)) return { x, y, over: '' };
        const words = (top.innerText || top.getAttribute('aria-label') || '').replace(/\\s+/g, ' ').trim().slice(0, 60);
        return { x, y, over: top.tagName.toLowerCase() + (top.id ? '#' + top.id : '') + (typeof top.className === 'string' && top.className ? '.' + top.className.trim().split(/\\s+/).join('.') : '') + (words ? ' "' + words + '"' : '') };
      })()`);
    /** Waits a little for an element to be the topmost thing at its middle (a page that is still opening moves), and says where it is. */
    async function reach(selector: string): Promise<{ x: number; y: number }> {
      let at = await where(selector);
      for (let i = 0; i < 12 && at.over !== ''; i++) {
        await new Promise((resolve) => setTimeout(resolve, 250));
        at = await where(selector);
      }
      if (at.over !== '') throw new Error(`${selector} cannot be pressed with a pointer: ${at.over.startsWith('it ') || at.over.startsWith('nothing') ? at.over : `${at.over} lies over it`}`);
      return at;
    }
    /** The pointer goes to the middle of an element and its button is pressed and let go there. */
    async function click(selector: string): Promise<void> {
      const at = await reach(selector);
      await tell('Input.dispatchMouseEvent', { type: 'mouseMoved', x: at.x, y: at.y });
      await tell('Input.dispatchMouseEvent', { type: 'mousePressed', x: at.x, y: at.y, button: 'left', buttons: 1, clickCount: 1 });
      await tell('Input.dispatchMouseEvent', { type: 'mouseReleased', x: at.x, y: at.y, button: 'left', buttons: 0, clickCount: 1 });
    }
    return {
      async goto(url) {
        const done = new Promise<void>((resolve) => {
          loaded = resolve;
        });
        const went = (await tell('Page.navigate', { url })) as { errorText?: string };
        if (went.errorText) throw new Error(`the browser did not open ${url}: ${went.errorText}`);
        await Promise.race([done, new Promise<void>((_, reject) => setTimeout(() => reject(new Error(`${url} did not finish loading`)), 120_000))]);
        loaded = undefined;
      },
      evaluate,
      text,
      shown: (selector) =>
        evaluate<boolean>(
          `(() => { const e = document.querySelector(${quoted(selector)}); if (e === null || e.hidden) return false; e.scrollIntoView({ block: 'center', inline: 'center', behavior: 'instant' }); return e.getClientRects().length > 0; })()`,
        ),
      async size(width, height, phone) {
        await tell('Emulation.setDeviceMetricsOverride', { width, height, deviceScaleFactor: 1, mobile: phone });
        await tell('Emulation.setTouchEmulationEnabled', { enabled: phone });
      },
      async lessMotion(asked) {
        await tell('Emulation.setEmulatedMedia', { features: [{ name: 'prefers-reduced-motion', value: asked ? 'reduce' : '' }] });
      },
      async key(name) {
        const codes: Record<string, number> = { ArrowLeft: 37, ArrowUp: 38, ArrowRight: 39, ArrowDown: 40, PageUp: 33, PageDown: 34, End: 35, Home: 36, Escape: 27 };
        const code = codes[name];
        if (code === undefined) throw new Error(`no key named ${name} is known here`);
        await tell('Input.dispatchKeyEvent', { type: 'rawKeyDown', key: name, code: name, windowsVirtualKeyCode: code, nativeVirtualKeyCode: code });
        await tell('Input.dispatchKeyEvent', { type: 'keyUp', key: name, code: name, windowsVirtualKeyCode: code, nativeVirtualKeyCode: code });
      },
      async window() {
        const got = (await tell('Page.captureScreenshot', { format: 'png' })) as { data?: unknown };
        if (typeof got.data !== 'string' || got.data === '') throw new Error('the browser gave no picture of the window');
        return Uint8Array.from(Buffer.from(got.data, 'base64'));
      },
      count: (selector) => evaluate<number>(`document.querySelectorAll(${quoted(selector)}).length`),
      async fill(selector, value) {
        await click(selector);
        await evaluate(`(() => { const e = ${element(selector)}; e.focus(); e.value = ${quoted(value)}; e.dispatchEvent(new Event('input', { bubbles: true })); e.dispatchEvent(new Event('change', { bubbles: true })); })()`);
      },
      async choose(selector, value) {
        await reach(selector);
        await evaluate(`(() => { const e = ${element(selector)}; if (![...e.options].some((o) => o.value === ${quoted(value)})) throw new Error(${quoted(selector)} + ' has no such option'); e.value = ${quoted(value)}; e.dispatchEvent(new Event('change', { bubbles: true })); })()`);
      },
      press: click,
      covered: async (selector) => (await where(selector)).over,
      async wheel(selector, down) {
        const at = await where(selector);
        await tell('Input.dispatchMouseEvent', { type: 'mouseWheel', x: at.x, y: at.y, deltaX: 0, deltaY: down });
      },
      async until(selector, is, milliseconds = 120_000) {
        const end = Date.now() + milliseconds;
        let last = '';
        while (Date.now() < end) {
          last = await text(selector);
          if (is(last)) return last;
          await new Promise((resolve) => setTimeout(resolve, 250));
        }
        throw new Error(`${selector} never said what was waited for. It says: ${JSON.stringify(last.slice(0, 300))}. The page's last words: ${JSON.stringify(said.slice(-6))}; its errors: ${JSON.stringify(errors.slice(-3))}`);
      },
      async arrived(path, milliseconds = 60_000) {
        const end = Date.now() + milliseconds;
        let last = '';
        while (Date.now() < end) {
          // While the tab goes from one page to another there is no page to ask: that is waited out.
          last = await evaluate<string>(`location.pathname + ' ' + document.readyState`).catch((error: unknown) => `(${error instanceof Error ? error.message : String(error)})`);
          if (last === `${path} complete`) return;
          await new Promise((resolve) => setTimeout(resolve, 100));
        }
        throw new Error(`the tab never stood at ${path}. It stands at: ${last.slice(0, 200)}`);
      },
      said: () => said,
      logged: () => logged,
      async picture() {
        // The whole page, not only what a window would show of it; a page that is very long is cut off. What a
        // page keeps at the top of the window while it is scrolled is drawn where the window stands: so the
        // window is put at the top of the page for the picture, and back where it was afterwards.
        // (At once, and not as a page that scrolls smoothly would have it: the picture is taken when it stands there.)
        const drawn = `new Promise((done) => requestAnimationFrame(() => requestAnimationFrame(() => done(window.scrollY))))`;
        const was = await evaluate<number>(`(() => { const y = window.scrollY; window.scrollTo({ top: 0, left: 0, behavior: 'instant' }); return y; })()`);
        for (let i = 0; i < 40 && (await evaluate<number>(drawn)) !== 0; i++) await new Promise((resolve) => setTimeout(resolve, 50));
        const metrics = (await tell('Page.getLayoutMetrics')) as { cssContentSize?: { width?: number; height?: number } };
        const width = Math.min(Math.max(Math.ceil(metrics.cssContentSize?.width ?? 1280), 320), 2_000);
        const height = Math.min(Math.max(Math.ceil(metrics.cssContentSize?.height ?? 900), 200), 16_000);
        const got = (await tell('Page.captureScreenshot', { format: 'png', captureBeyondViewport: true, clip: { x: 0, y: 0, width, height, scale: 1 } })) as { data?: unknown };
        await evaluate(`window.scrollTo({ top: ${Math.trunc(was)}, left: 0, behavior: 'instant' })`);
        if (typeof got.data !== 'string' || got.data === '') throw new Error('the browser gave no picture of the page');
        return Uint8Array.from(Buffer.from(got.data, 'base64'));
      },
      errors: () => errors,
      asked: () => asked,
      refused: () => refused,
    };
  }

  return {
    page,
    version,
    async close() {
      try {
        await Promise.race([send('Browser.close'), new Promise((resolve) => setTimeout(resolve, 3_000))]);
      } catch {
        /* it is going anyway */
      }
      socket.close();
      if (child.exitCode === null) {
        await new Promise<void>((resolve) => {
          const hard = setTimeout(() => {
            endAll('SIGKILL');
            resolve();
          }, 5_000);
          child.once('exit', () => {
            clearTimeout(hard);
            resolve();
          });
          endAll('SIGTERM');
        });
      }
      // Whatever of the group outlived its first process goes too.
      endAll('SIGKILL');
      rmSync(home, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
    },
  };
}

/** The notice this site puts over its pages on a first visit, where it has one: a dialog nothing under which can be pressed. */
const NOTICE = 'dialog.quantum-notice';
const ACCEPT = `${NOTICE} .qn-actions button:not(.secondary):not([hidden])`;

/**
 * Lets the page be used as a visitor gets to use it. Where the site opens its notice over the page, nothing under
 * it can be pressed, and the button that accepts it waits: the notice is read to its end with the wheel, its box is
 * ticked, and it is accepted, each with the pointer. Says what was done, in words.
 */
export async function letIn(p: BrowserPage, under: string): Promise<string> {
  // The page's own script has run when this is called, and the script opens the notice as it starts. Where the
  // notice is not open, it is waited for a little while all the same.
  let open = false;
  for (let i = 0; i < 20 && !open; i++) {
    open = await p.evaluate<boolean>(`document.querySelector(${JSON.stringify(NOTICE)})?.open === true`);
    if (!open) await new Promise((resolve) => setTimeout(resolve, 250));
  }
  if (!open) {
    expect(await p.evaluate<boolean>(`document.querySelector('dialog[open]') === null`), 'something else lies open over the page').toBe(true);
    return 'this site puts no notice over its pages';
  }
  const title = (await p.text(`${NOTICE} #quantum-title`)).trim();
  // Under it nothing can be pressed: the pointer finds the notice where the page's own button is.
  const over = await p.covered(under);
  expect(over, `${under} can be pressed while the notice is open`).not.toBe('');
  // The button that accepts waits until the end of the text has been on screen and the box is ticked.
  expect(await p.evaluate<boolean>(`document.querySelector(${JSON.stringify(ACCEPT)}).disabled`)).toBe(true);
  const atEnd = `(() => { const s = document.querySelector(${JSON.stringify(`${NOTICE} .qn-scroll`)}); return s.scrollTop + s.clientHeight >= s.scrollHeight - 2; })()`;
  let turns = 0;
  for (; turns < 200 && !(await p.evaluate<boolean>(atEnd)); turns++) {
    await p.wheel(`${NOTICE} .qn-scroll`, 400);
    await new Promise((resolve) => setTimeout(resolve, 40));
  }
  expect(await p.evaluate<boolean>(atEnd), 'the notice could not be read to its end with the wheel').toBe(true);
  expect(await p.evaluate<boolean>(`document.querySelector(${JSON.stringify(ACCEPT)}).disabled`), 'the notice can be accepted before its box is ticked').toBe(true);
  await p.press(`${NOTICE} .qn-agree`);
  expect(await p.evaluate<boolean>(`document.querySelector(${JSON.stringify(`${NOTICE} .qn-agree input`)}).checked`)).toBe(true);
  const accept = (await p.text(ACCEPT)).trim();
  await p.press(ACCEPT);
  for (let i = 0; i < 40 && (await p.evaluate<boolean>(`document.querySelector(${JSON.stringify(NOTICE)})?.open === true`)); i++) await new Promise((resolve) => setTimeout(resolve, 100));
  expect(await p.evaluate<boolean>(`document.querySelector('dialog[open]') === null`), 'the notice did not close').toBe(true);
  expect(await p.covered(under)).toBe('');
  const read = turns === 0 ? 'Its text was on screen to its end without a turn of the wheel' : `It was read to its end with the wheel (${turns} turns)`;
  return `this site puts a notice over its pages on a first visit ("${title}"). Under it nothing could be pressed: where the page's own button is, the pointer found ${over.slice(0, 80)}. ${read}, its box was ticked and "${accept}" was pressed, each with the pointer; it closed`;
}
