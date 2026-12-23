/**
 * Byte-level compatibility with GHOST's Rust 0.10.0 SDK. The fixture is emitted
 * by ghost-amm/engine/host/tests/sdk_vectors.rs, see tools/sdk-vectors.md there.
 * Fixed salts, test identities and proof placeholders are for this suite alone.
 * No validator, wallet, network, prover or transaction submission is involved.
 */
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { getTreeAddress } from '@heliuslabs/spr/addresses';
import { ProofAttestation } from '@heliuslabs/spr/interface';
import { decodeRingDepositInstructionData } from '@heliuslabs/spr/internal';
import { ShieldedKeypair, SigningKey, X25519PublicKey, bytes16, bytes32, initializePoseidon } from '@heliuslabs/spr/keypair';
import {
  AssetRegistry, Mint, ProofInputUtxo, SOL_MINT, Utxo, encodeConfidentialSlots,
} from '@heliuslabs/spr/transaction';
import { AccountRole, getAddressDecoder, type Instruction } from '@solana/kit';
import { beforeAll, describe, expect, it } from 'vitest';
import { publicOrderInstruction } from '../shared/src/ghost-engine/instructions.js';
import { readTransact, withViewingKey } from '../shared/src/ghost-engine/notes.js';
import { marketAddress, orderBody, publicOrderNote, termsBytes, type MarketAddress } from '../shared/src/ghost-engine/order.js';
import {
  assembleNoteOrder, noteExitInputs, noteExitInstruction, noteExitOutputs, noteOrderInputs,
  noteOrderInstruction, noteOrderOutputs, type NoteOrderOutputs,
} from '../shared/src/ghost-engine/spend.js';
import { atTheDoor } from './ghost-engine-exits.js';
import { emptyNullifierRoot, spendProof } from './ghost-engine-tree.js';

interface RustInstruction {
  program: string;
  accounts: { address: string; signer: boolean; writable: boolean }[];
  bytes: string;
}
interface Vectors {
  schema: string;
  coreSha256: string;
  lockSha256: string;
  maker: string;
  market: string;
  publicOrder: { commitment: string; terms: string; leaf: string; instruction: RustInstruction };
  spends: {
    id: number; kind: 'buy' | 'sell' | 'exit'; whole: boolean; instruction: RustInstruction;
    leaf: string; nullifier: string; privateHash: string; messageHash: string;
  }[];
}
const raw = readFileSync(new URL('./fixtures/ghost-rust-010.json', import.meta.url), 'utf8').replaceAll('\r\n', '\n');
const vectors: Vectors = JSON.parse(raw);
const repeated = (n: number, byte: number) => new Uint8Array(n).fill(byte);
const hex = (b: Uint8Array) => Buffer.from(b).toString('hex');
function field(n: number) {
  const b = Buffer.alloc(32);
  b.writeBigUInt64BE(BigInt(n), 24);
  return bytes32(new Uint8Array(b));
}
const addr = (n: number) => getAddressDecoder().decode(repeated(32, n));
const program = addr(84), mint = addr(71), payer = addr(3), to = addr(96);
const registry = new AssetRegistry([[5n, mint]]);
const secret = SigningKey.fromEd25519Bytes(bytes32(repeated(32, 31)));
const maker = ShieldedKeypair.fromKeypair(secret);
const service = ShieldedKeypair.fromKeypair(SigningKey.fromEd25519Bytes(bytes32(repeated(32, 90))));
const terms = (side: 'buy' | 'sell', id: number) => ({
  side, limit: 35_000_000n + BigInt(id), lastSlot: 9_000n + BigInt(id),
  nonce: 0xfeed_beef_0123_4567n + BigInt(id), pay: maker.shieldedAddress(),
});
let market: MarketAddress;

beforeAll(async () => {
  await initializePoseidon();
  market = await marketAddress(program, mint, service.viewingPublicKey().toBytes());
});

function compare(ix: Instruction, reference: RustInstruction) {
  expect(ix.programAddress).toBe(reference.program);
  expect(ix.accounts?.map(a => ({
    address: a.address,
    signer: a.role === AccountRole.WRITABLE_SIGNER || a.role === AccountRole.READONLY_SIGNER,
    writable: a.role === AccountRole.WRITABLE_SIGNER || a.role === AccountRole.WRITABLE,
  }))).toEqual(reference.accounts);
  expect(hex(Uint8Array.from(ix.data ?? []))).toBe(reference.bytes);
}

describe('GHOST Rust SDK 0.10.0 vs JS 0.10.0-alpha instruction bytes', () => {
  it('pins engine inputs and requires the complete matrix', () => {
    expect(createHash('sha256').update(raw).digest('hex')).toBe('4894fe7980ee4a334abf178a4e6452a6ee89678c6fa890c7cee65da79a3c08e9');
    expect(vectors.schema).toBe('ghost-spr-0.10.0-wire-v1');
    expect(vectors.coreSha256).toBe('b6aefb4f261b0aced8b7db214c7d779c17b0373587f389356ddcd1cc92dc91aa');
    expect(vectors.lockSha256).toBe('eab76246f505ac16c066d88249376bb12bfd47c3cb7e43849c4b265177c7581a');
    expect(vectors.market).toBe(market.account);
    expect(vectors.maker).toBe(maker.shieldedAddress().solanaAddress());
    expect(vectors.spends.map(v => [v.id, v.kind, v.whole])).toEqual([
      [1, 'buy', false], [2, 'buy', true], [3, 'sell', false],
      [4, 'sell', true], [5, 'exit', false], [6, 'exit', true],
    ]);
  });

  it('rebuilds the public SOL order, decrypts its Rust body and binds the deposit leaf', async () => {
    const order = { market, terms: terms('buy', 0), lamports: 400_000_000n, blinding: field(123), salt: repeated(16, 42), viewTag: field(10) };
    const made = await publicOrderInstruction(program, maker.shieldedAddress().solanaAddress(), maker, order);
    const ref = vectors.publicOrder;
    compare(made.instruction, ref.instruction);
    expect(hex(termsBytes(order.terms))).toBe(ref.terms);
    expect(hex(made.built.orderHash)).toBe(ref.commitment);
    expect(hex(publicOrderNote(program, order))).toBe(ref.leaf);
    const data = Uint8Array.from(Buffer.from(ref.instruction.bytes, 'hex'));
    const entry = decodeRingDepositInstructionData(data.subarray(2)).deposits[0]!;
    const { ciphertext, txViewingPublicKey, salt } = entry.encrypted;
    const body = service.decryptRingDeposit(ciphertext, X25519PublicKey.fromBytes(txViewingPublicKey), salt);
    expect(hex(body)).toBe(hex(orderBody(order.blinding, order.terms)));
  });

  for (const reference of vectors.spends) {
    const { id, kind, whole } = reference;
    it('reconstructs the ' + (whole ? 'whole ' : 'partial ') + kind + ' including ciphertext, accounts and proof layout', async () => {
      const asset = kind === 'sell' ? mint : SOL_MINT;
      const total = kind === 'sell' ? 1_000_000n : 1_000_000_000n;
      const amount = whole ? total : total * 2n / 5n;
      const owner = maker.shieldedAddress();
      const spent = ProofInputUtxo.fromKeypair(new Utxo({
        owner: owner.signingPublicKey, asset, mint: Mint.fromRegistry(registry, asset),
        amount: total, blinding: field(100 + id), ringProgramId: program,
      }), maker);
      expect(hex(spent.hash())).toBe(reference.leaf);
      expect(hex(spent.nullifier())).toBe(reference.nullifier);
      const tx = maker.transactionViewingKey(spent.nullifier());
      // The reference bytes are only used in assertions. Re-encrypt from scratch
      // with the agreed test salt, never by borrowing ciphertext from Rust.
      function seal(outputs: NoteOrderOutputs) {
        const salt = bytes16(repeated(16, id));
        const key = tx.publicKey();
        const bodies = encodeConfidentialSlots(outputs.made, registry, tx, salt).map(slot => {
          if (!slot) throw Error('A real output must have a body');
          return withViewingKey(slot.data, key);
        });
        return { key, salt, bodies };
      }
      const common = { program, payer, spent, seed: field(200 + id), expiryUnixTs: 1_900_000_000n };
      const tags = [field(300 + 2 * id), field(301 + 2 * id)] as const;
      const inputs = (() => {
        if (kind === 'exit') {
          const exit = { ...common, owner, to, lamports: amount, tag: tags[0] };
          const outputs = noteExitOutputs(exit);
          return noteExitInputs(exit, outputs, seal(outputs));
        }
        const order = { ...common, maker: owner, market, terms: terms(kind, id), amount, tags };
        const outputs = noteOrderOutputs(order);
        return noteOrderInputs(order, outputs, seal(outputs));
      })();
      expect(hex(inputs.privateTxHash())).toBe(reference.privateHash);
      expect(hex(inputs.messageHash())).toBe(reference.messageHash);
      const proof = spendProof(getTreeAddress(0), [spent.hash()], {
        hash: spent.hash(), nullifier: spent.nullifier(), leaf: 0n,
      }, 3, emptyNullifierRoot());
      const assembled = await assembleNoteOrder(inputs, program, {
        signingPublicKey: maker.signingPublicKey(), sign: async bytes => secret.sign(bytes),
      }, proof);
      const placeholder = {
        a: repeated(32, 0xa1), b: repeated(128, 0xb2), c: repeated(32, 0xc3),
        commitment: repeated(32, 0xd4), commitmentPok: repeated(32, 0xe5),
      };
      // The ring instruction must omit the optional default-ring attestation.
      for (const payload of [placeholder, {
        ...placeholder, attestation: ProofAttestation.secp256k1(Uint8Array.of(...repeated(64, 0x11), 1) as never),
      }]) {
        const ix = kind === 'exit'
          ? await noteExitInstruction(program, payer, assembled, payload as never, to)
          : await noteOrderInstruction(program, payer, assembled, payload as never);
        compare(ix, reference.instruction);
      }
      const wire = Uint8Array.from(Buffer.from(reference.instruction.bytes, 'hex'));
      const read = readTransact(wire.subarray(1), []);
      expect(read?.outputs.length).toBe((whole ? 1 : 2) - Number(kind === 'exit'));
      expect(read?.nullifiers.map(hex)).toEqual([reference.nullifier]);
      expect(readTransact(Uint8Array.of(...wire.subarray(1), 0, ...repeated(64, 0x11), 1), [])).toBeNull();
      const door = atTheDoor(wire);
      expect(door?.refusedWith).toBeNull();
      expect(door?.inTheOpen).toEqual(kind === 'exit' ? [{ token: false, deposit: false, amount }] : []);
    });
  }
});
