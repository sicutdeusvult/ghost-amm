import { mkdtempSync, readdirSync, readFileSync, rmSync, statfsSync, truncateSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { basename, join } from 'node:path';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { Store } from '../server/src/db.js';
import { readEnv } from '../server/src/env.js';
import { MAX_IMAGE_BYTES, Uploads } from '../server/src/uploads.js';

vi.mock('node:fs', async (original) => {
  const fs = await original<typeof import('node:fs')>();
  return { ...fs, statfsSync: vi.fn(fs.statfsSync) };
});

const origin = 'https://artwork.example';
const image = (tag: number) => {
  const bytes = new Uint8Array(MAX_IMAGE_BYTES);
  bytes.set([0xff, 0xd8, 0xff, tag]);
  return bytes;
};
let root: string;
const stores: Store[] = [];
function writer() {
  const db = new Store(root);
  stores.push(db);
  return new Uploads(readEnv({ DATA_DIR: root, PUBLIC_ORIGIN: origin }), db);
}
function closeStores() {
  for (const db of stores.splice(0)) db.close();
}
afterEach(() => {
  vi.resetAllMocks();
  closeStores();
  rmSync(root, { recursive: true, force: true });
});

describe('fallback artwork storage with maximum-size files', () => {
  it('counts an interrupted staging file during admission and after reopening the database', async () => {
    root = mkdtempSync(join(tmpdir(), 'pcf-asset-'));
    const a = writer(), b = writer();
    const pending = join(a.directory, '.pending-synthetic');
    writeFileSync(pending, '');
    // Sparse fixture leaves capacity for one full image. Never fill a host volume.
    truncateSync(pending, 128 * 1024 * 1024 - MAX_IMAGE_BYTES);
    const [saved, refused] = await Promise.allSettled([
      a.image(image(1), '192.0.2.1', origin),
      b.image(image(2), '192.0.2.2', origin),
    ]);
    if (saved.status !== 'fulfilled') throw saved.reason;
    expect(refused).toMatchObject({ status: 'rejected', reason: { status: 507 } });
    closeStores();
    const restarted = writer();
    const duplicate = await restarted.image(image(1), '192.0.2.3', origin);
    expect(duplicate).toBe(saved.value);
    await expect(restarted.image(image(2), '192.0.2.4', origin)).rejects.toMatchObject({ status: 507 });
    expect(readdirSync(a.directory).sort()).toEqual(['.pending-synthetic', basename(duplicate)].sort());
    // Simulate operator removal of an unreferenced test fixture. No permanent artwork is evicted.
    rmSync(pending);
    await expect(restarted.image(image(2), '192.0.2.5', origin)).resolves.toMatch(/^https:\/\/artwork\.example\/u\//);
    expect(readFileSync(join(a.directory, basename(duplicate))).equals(image(1))).toBe(true);
  });

  it('requires the SQLite reserve plus a directory block after allocating a full image', async () => {
    root = mkdtempSync(join(tmpdir(), 'pcf-asset-'));
    const uploads = writer();
    const disk = statfsSync(root);
    const bsize = 4096;
    const floor = (256 * 1024 * 1024 + MAX_IMAGE_BYTES) / bsize + 1;
    const report = { ...disk, bsize, ffree: 2048 };
    vi.mocked(statfsSync).mockReturnValueOnce({ ...report, bavail: floor - 1 });
    await expect(uploads.image(image(1), '192.0.2.1', origin)).rejects.toMatchObject({ status: 507 });
    expect(readdirSync(uploads.directory)).toEqual([]);
    vi.mocked(statfsSync).mockReturnValueOnce({ ...report, bavail: floor });
    const url = await uploads.image(image(2), '192.0.2.1', origin);
    expect(readdirSync(uploads.directory)).toEqual([basename(url)]);
    expect(readFileSync(join(uploads.directory, basename(url))).equals(image(2))).toBe(true);
  });
});
