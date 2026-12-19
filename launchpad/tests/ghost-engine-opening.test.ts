import { ShieldedKeypair, SigningKey, initializePoseidon } from '@heliuslabs/spr/keypair';
import { type Address, getAddressDecoder } from '@solana/kit';
import { beforeAll, describe, expect, it, vi } from 'vitest';
import type { DoorInstruction } from '../shared/src/ghost-engine/doors.js';
import { type EngineLedger, type EngineWallet, openMarket } from '../shared/src/ghost-engine/flows.js';
import { doorInstruction } from '../shared/src/ghost-engine/instructions.js';
import type { EngineSite } from '../shared/src/ghost-engine/site.js';
import { openingFixture } from './ghost-engine-opening.js';

const address = (n: number): Address => getAddressDecoder().decode(new Uint8Array(32).fill(n));
const program = address(84), creator = address(5), mint = address(11);
let fixture: Awaited<ReturnType<typeof openingFixture>>;
beforeAll(async () => {
  await initializePoseidon();
  fixture = await openingFixture(program, mint, creator);
});

describe('creator approval of a GHOST opening', () => {
  it('checks every account key and flag, including duplicate roles, before compiling', async () => {
    const { handed } = fixture;
    for (const [i, a] of handed.accounts.entries()) {
      for (const delta of [{ key: '37'.repeat(32) }, { writable: !a.writable }, { signer: !a.signer }]) {
        const accounts = handed.accounts.map((other, j) => i === j ? { ...a, ...delta } : other);
        await expect(doorInstruction({ ...handed, accounts }, fixture)).rejects.toThrow(RangeError);
      }
    }
    await expect(doorInstruction({ ...handed, accounts: handed.accounts.slice(1) }, fixture)).rejects.toThrow(RangeError);
    await expect(doorInstruction({ ...handed, accounts: [...handed.accounts, handed.accounts[0]!] }, fixture)).rejects.toThrow(RangeError);
  });

  it('requires an opening with no payouts, two private inputs, one tree and no trailing data', async () => {
    const { handed } = fixture;
    const bytes = Buffer.from(handed.data, 'hex');
    for (const [offset, value] of [[0, 25], [33, 1], [306, 1], [690 + 57, 1], [bytes.length - 269, 2],
      [bytes.length - 39, 1], [bytes.length - 6, 1], [bytes.length - 5, 2]] as const) {
      const wrong = Buffer.from(bytes);
      wrong[offset] = value;
      await expect(doorInstruction({ ...handed, data: wrong.toString('hex') }, fixture)).rejects.toThrow(RangeError);
    }
    for (const data of [handed.data.slice(0, -2), handed.data + '00', '18', '18' + '00'.repeat(2500)]) {
      await expect(doorInstruction({ ...handed, data }, fixture)).rejects.toThrow(RangeError);
    }
  });

  it('never asks the wallet to sign a different program, market, creator, state or slot window', async () => {
    const wallet = { address: creator, sign: vi.fn() } as unknown as EngineWallet;
    const ledger = { account: async () => raw, slot: async () => 5000n, lifetime: vi.fn(), send: vi.fn() } as unknown as EngineLedger;
    const service = ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(new Uint8Array(32).fill(17) as never)).shieldedAddress();
    let raw: Uint8Array | null = fixture.raw;
    let proposed: DoorInstruction = fixture.handed;
    const site = {
      config: async () => ({ program, service, platform: service }),
      opening: async () => ({ ready: true, instructions: [proposed] }),
    } as unknown as EngineSite;
    const open = (requested = mint) => openMarket(wallet, ledger, site, requested, { openingWaitsMs: [] });
    proposed = { ...fixture.handed, program: '00'.repeat(32) };
    await expect(open()).rejects.toThrow(RangeError);
    proposed = fixture.handed;
    await expect(open(address(12))).rejects.toThrow(RangeError);
    raw = null;
    await expect(open()).rejects.toMatchObject({ code: 'NOT_OPENED' });
    raw = (await openingFixture(program, mint, address(13))).raw;
    await expect(open()).rejects.toMatchObject({ code: 'NOT_OPENED' });
    raw = fixture.raw.slice();
    const view = new DataView(raw.buffer);
    for (const offset of [264, 664, 680]) view.setBigUint64(offset, offset === 264 ? 1n : 4000n, true);
    await expect(open()).rejects.toMatchObject({ code: 'NOT_OPENED' });
    raw = fixture.raw;
    for (const [first, last] of [[4900n, 4932n], [5001n, 5033n], [4999n, 5032n], [5000n, 4999n]] as const) {
      const data = Buffer.from(fixture.handed.data, 'hex');
      data.writeBigUInt64LE(first, 34);
      data.writeBigUInt64LE(last, 42);
      proposed = { ...fixture.handed, data: data.toString('hex') };
      await expect(open()).rejects.toThrow();
    }
    expect(ledger.lifetime).not.toHaveBeenCalled();
    expect(wallet.sign).not.toHaveBeenCalled();
    expect(ledger.send).not.toHaveBeenCalled();
  });
});
