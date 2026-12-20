// Server-only transport staged beside ghost-engine.ts. Never import in a web bundle.
import fs from 'node:fs';
import http from 'node:http';
import { ghostDoors, type GhostDoors } from '../../shared/src/ghost-engine/doors.js';
import { mintHex } from '../../shared/src/ghost-engine/site.js';

const DIR = '/run/ghost-bridge';
const HOST = '127.0.0.1';
const PORT = 9710;
const BASE = `http://${HOST}:${PORT}`;
const PATHS = ['/market', '/quote', '/register', '/opening', '/claim'];
const MAX_BYTES = 16_384;

function credential(): string {
  const uid = process.geteuid?.();
  const parent = fs.lstatSync('/run');
  const dir = fs.lstatSync(DIR);
  if (!uid || !parent.isDirectory() || parent.uid !== 0 || (parent.mode & 0o022)
      || !dir.isDirectory() || dir.uid !== uid || (dir.mode & 0o7777) !== 0o700
      || fs.statfsSync(DIR).type !== 0x01021994) throw Error();
  const { O_RDONLY, O_NOFOLLOW, O_NONBLOCK } = fs.constants;
  const fd = fs.openSync(DIR + '/door', O_RDONLY | O_NOFOLLOW | O_NONBLOCK);
  const bytes = Buffer.alloc(66);
  try {
    const meta = fs.fstatSync(fd);
    if (!meta.isFile() || meta.uid !== uid || meta.dev !== dir.dev || meta.nlink !== 1
        || ![0o400, 0o600].includes(meta.mode & 0o7777) || ![64, 65].includes(meta.size)
        || fs.readSync(fd, bytes) !== meta.size) throw Error();
    const token = bytes.toString('utf8', 0, meta.size);
    if (!/^[a-f0-9]{64}\n?$/.test(token) || /^0{64}/.test(token)) throw Error();
    return token.slice(0, 64);
  } finally {
    bytes.fill(0);
    fs.closeSync(fd);
  }
}

// Build a new one-shot HTTP/1.1 request. No caller-supplied headers, proxy,
// URL parsing, redirects, cookies or retries. Never relay response headers.
function transport(token: string, mint: string): typeof fetch {
  return async (url, init) => {
    const path = PATHS.find(p => BASE + p === url);
    const body = init?.body;
    if (!path || init?.method !== 'POST' || !init.signal || typeof body !== 'string'
        || Buffer.byteLength(body) > MAX_BYTES) throw Error();
    const q = JSON.parse(body);
    if (path !== '/register' && q.market !== mint) throw Error();
    if (path === '/claim' && q.ledger !== 'creator') throw Error();
    return new Promise<Response>((resolve, reject) => {
      const fail = () => reject(Error('Worker unavailable'));
      const req = http.request({
        host: HOST, port: PORT, method: 'POST', path, signal: init.signal!, agent: false,
        headers: {
          Authorization: 'Bearer ' + token, 'Content-Type': 'application/json',
          'Content-Length': Buffer.byteLength(body), Connection: 'close',
        },
      }, reply => {
        reply.on('error', fail);
        const n = Number(reply.headers['content-length']);
        if (reply.statusCode !== 200 || reply.headers['content-type'] !== 'application/json'
            || !Number.isSafeInteger(n) || n < 1 || n > MAX_BYTES) {
          reply.destroy();
          return resolve(Response.json({ said: 'NOT-NOW' }, { status: 503 }));
        }
        const chunks: Buffer[] = [];
        reply.on('data', chunk => chunks.push(chunk));
        reply.on('end', () => {
          if (!reply.complete) return fail();
          try {
            const text = JSON.stringify(JSON.parse(Buffer.concat(chunks).toString('utf8')));
            if (text.includes(token)) return fail();
            resolve(new Response(text));
          } catch { fail(); }
        });
      });
      req.on('error', fail);
      req.end(body);
    });
  };
}

export function loopbackDoors(url: string): GhostDoors | undefined {
  if (url !== BASE || process.platform !== 'linux'
      || process.env.GHOST_ENGINE_PROGRAM !== 'DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp') return;
  try {
    const mint = mintHex(process.env.GHOST_MINT ?? '');
    return ghostDoors({ baseUrl: BASE, fetch: transport(credential(), mint), timeoutMs: 15_000 });
  } catch {
    return undefined;
  }
}
