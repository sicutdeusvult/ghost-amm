import { linkSync, mkdtempSync, readdirSync, readFileSync, rmSync, statfsSync, truncateSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { basename, join } from 'node:path';
import { afterEach, describe, expect, it, vi } from 'vitest';

import { Store } from '../server/src/db.js';
import { readEnv } from '../server/src/env.js';
import { Uploads } from '../server/src/uploads.js';

vi.mock('node:fs', async (original) => {
  const fs = await original<typeof import('node:fs')>();
  return { ...fs, statfsSync: vi.fn(fs.statfsSync), linkSync: vi.fn(fs.linkSync) };
});

const origin = 'https://privacycash.fun';
const image = (tag: number) => Uint8Array.of(0xff, 0xd8, 0xff, tag);
const stores: Store[] = [];
let dir: string;

function open() {
  const store = new Store(dir);
  stores.push(store);
  return new Uploads(readEnv({ DATA_DIR: dir, PUBLIC_ORIGIN: origin }), store);
}

afterEach(() => {
  vi.resetAllMocks();
  for (const store of stores.splice(0)) store.close();
  rmSync(dir, { recursive: true, force: true });
});

describe('local upload capacity', () => {
  it('counts earlier uploads across writers and restarts, while serving exact duplicates', async () => {
    dir = mkdtempSync(join(tmpdir(), 'pcf-uploads-'));
    const first = open();
    const second = open();
    const prior = join(first.directory, 'existing.jpg');
    writeFileSync(prior, '');
    truncateSync(prior, 128 * 1024 * 1024 - statfsSync(dir).bsize);
    const [saved, refused] = await Promise.allSettled([
      first.image(image(1), '192.0.2.1', origin),
      second.image(image(2), '192.0.2.2', origin),
    ]);
    expect(saved.status).toBe('fulfilled');
    expect(refused).toMatchObject({ status: 'rejected', reason: { status: 507 } });
    for (const store of stores.splice(0)) store.close();
    const restarted = open();
    await expect(restarted.image(image(3), '192.0.2.3', origin)).rejects.toMatchObject({ status: 507 });
    const url = await restarted.image(image(1), '192.0.2.4', origin);
    expect(saved).toMatchObject({ value: url });
    expect(readFileSync(join(first.directory, basename(url)))).toEqual(Buffer.from(image(1)));
    expect(readdirSync(first.directory)).toHaveLength(2);
  });

  it('keeps disk space and inodes for the database and counts refusals against request limits', async () => {
    dir = mkdtempSync(join(tmpdir(), 'pcf-uploads-'));
    const uploads = open();
    const disk = statfsSync(dir);
    vi.mocked(statfsSync).mockReturnValueOnce({ ...disk, bavail: 1 });
    await expect(uploads.image(image(1), '192.0.2.3', origin)).rejects.toMatchObject({ status: 507 });
    vi.mocked(statfsSync).mockReturnValueOnce({ ...disk, files: 10000, ffree: 1 });
    await expect(uploads.image(image(2), '192.0.2.3', origin)).rejects.toMatchObject({ status: 507 });
    expect(readdirSync(uploads.directory)).toEqual([]);
    expect(stores[0]!.uploadsSince(0)).toBe(2);
  });

  it('fails closed on unavailable capacity or failed publication without leaking partial files', async () => {
    dir = mkdtempSync(join(tmpdir(), 'pcf-uploads-'));
    const uploads = open();
    const unavailable = () => { throw new Error('private storage diagnostic'); };
    vi.mocked(statfsSync).mockImplementationOnce(unavailable);
    await expect(uploads.image(image(1), '192.0.2.4', origin)).rejects.toMatchObject({ status: 507 });
    vi.mocked(linkSync).mockImplementationOnce(unavailable);
    await expect(uploads.image(image(1), '192.0.2.4', origin)).rejects.toMatchObject({ status: 507 });
    expect(readdirSync(uploads.directory)).toEqual([]);
    const url = await uploads.image(image(1), '192.0.2.4', origin);
    writeFileSync(join(uploads.directory, basename(url)), image(2));
    await expect(uploads.image(image(1), '192.0.2.4', origin)).rejects.toMatchObject({ status: 507 });
  });
});
