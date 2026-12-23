/** Synthetic unopened market and correctly framed instruction. No real proofs, keys or network. */
import { getTreeAddress } from '@heliuslabs/spr/addresses';
import { encodeTransactInstructionData, ringTransactAccounts, type TransactInstructionData } from '@heliuslabs/spr/interface';
import { ringAuthAddress } from '@heliuslabs/spr/internal';
import { bytes16, bytes32, bytes33 } from '@heliuslabs/spr/keypair';
import { AccountRole, type Address, getAddressEncoder, getProgramDerivedAddress } from '@solana/kit';
import type { DoorInstruction } from '../shared/src/ghost-engine/doors.js';

const key = (address: Address) => new Uint8Array(getAddressEncoder().encode(address));
const hex = (address: Address) => Buffer.from(key(address)).toString('hex');
const bytes = (n: number) => bytes32(new Uint8Array(32).fill(n));

export async function openingFixture(program: Address, mint: Address, creator: Address, changes: Partial<TransactInstructionData> = {}) {
  const [market, bump] = await getProgramDerivedAddress({ programAddress: program, seeds: [new TextEncoder().encode('ghost-v49-market'), key(mint)] });
  const raw = new Uint8Array(1008);
  raw.set(new TextEncoder().encode('GHOSTMK5'));
  for (const [i, address] of [market, mint].entries()) {
    raw.set(key(address).slice(0, 16), 8 + 64 * i);
    raw.set(key(address).slice(16), 40 + 64 * i);
  }
  const view = new DataView(raw.buffer);
  view.setBigUint64(168, 300n, true);
  view.setBigUint64(672, 100n, true);
  raw.set([bump, 1, 1, 0], 696);
  raw.set(key(creator), 700);
  raw.set(key(mint), 732);
  raw[764] = raw[796] = 65;

  const inputs = [7, 8].map((n) => ({ nullifierHash: bytes(n), treeIndex: 0 }));
  const treeContexts = [{ utxoTreeRootIndex: 1, nullifierTreeRootIndex: 0 }];
  const tree = getTreeAddress(0);
  const metas = await ringTransactAccounts({
    payer: creator, ownerSigners: [market],
    inputTrees: [tree], outputTree: tree, ringAuth: await ringAuthAddress(program), inputs, treeContexts,
  });
  const txViewingPk = bytes33(Uint8Array.of(4, ...bytes(1)));
  const body = Uint8Array.of(1, 98, 0, 0, 0, 4, ...txViewingPk, ...new Uint8Array(64).fill(5));
  const payload = encodeTransactInstructionData({
    expiryUnixTs: 1_900_000_000n, txViewingPk, salt: bytes16(new Uint8Array(16)),
    interfaceTransfers: [], messages: [], privateTxHash: bytes(2), inputs, treeContexts,
    circuit: { kind: 'confidentialRingEddsa', inputs: 2, outputs: 4, publicAssetSlots: 3 },
    outputs: [3, 4].map((n) => ({ utxoHash: bytes(n), ownerTag: { kind: 'inline', value: bytes(n + 2) }, data: body })),
    proof: { a: bytes(9), b: new Uint8Array(128).fill(10) as never, c: bytes(11) },
    ...changes,
  });
  const data = Buffer.alloc(434 + 256 + payload.length);
  data[0] = 24;
  data.writeBigUInt64LE(4990n, 34);
  data.writeBigUInt64LE(5022n, 42);
  data.fill(1, 434, 690);
  data.set(payload, 690);
  const handed: DoorInstruction = {
    program: hex(program), data: data.toString('hex'),
    accounts: [
      { key: hex(market), signer: false, writable: true },
      // The market signs inside CPI. Its outer owner entry is read-only.
      ...metas.map((m) => ({
        key: hex(m.address),
        signer: m.address !== market && m.role === AccountRole.WRITABLE_SIGNER,
        writable: m.role === AccountRole.WRITABLE || m.role === AccountRole.WRITABLE_SIGNER,
      })),
    ],
  };
  return { handed, raw, market, creator, mint, program };
}
