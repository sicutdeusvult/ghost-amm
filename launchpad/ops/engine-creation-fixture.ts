/** Rebuild the public ECHO genesis fixture. Synthetic identities only. No signing or RPC. */
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { address, isSignerRole, isWritableRole, type Instruction } from '@solana/kit';
import { decodeRingDepositInstructionData } from '@heliuslabs/spr/internal';
import { bytes32, initializePoseidon, ShieldedKeypair, SigningKey, X25519PublicKey } from '@heliuslabs/spr/keypair';
import { marketCreationInstructions } from '../shared/src/ghost-engine/instructions.js';
import { launchMintInstructions } from '../shared/src/ghost-engine/mint.js';
import { depositNoteHash, ringElement, SOL_ASSET } from '../shared/src/ghost-engine/order.js';
import { SUPPLY } from '../shared/src/ghost-engine/profile.js';
import { stateProof } from '../tests/ghost-engine-tree.js';

const release = JSON.parse(await readFile(new URL('../../deployments/mainnet/constants.json', import.meta.url), 'utf8'));
const program = address(release.program);
const hex = (b: Uint8Array) => Buffer.from(b).toString('hex');

function wire(ix: Instruction) {
  return {
    program: ix.programAddress,
    accounts: (ix.accounts ?? []).map(a => [a.address, isSignerRole(a.role), isWritableRole(a.role)]),
    data: Buffer.from(ix.data ?? []).toString('base64'),
  };
}

// Never use these fixed keys, contexts, salts or blindings outside a disposable test ledger.
const constant = (n: number) => Uint8Array.of(...new Uint8Array(31), n);
function note(n: number) {
  return { blinding: constant(n), context: constant(n + 1), viewTag: constant(n + 2), salt: new Uint8Array(16).fill(n + 3) };
}
await initializePoseidon();
const key43 = SigningKey.fromEd25519Bytes(bytes32(new Uint8Array(32).fill(43)));
const key47 = SigningKey.fromEd25519Bytes(bytes32(new Uint8Array(32).fill(47)));
const creator = ShieldedKeypair.fromKeypair(key43);
const service = ShieldedKeypair.fromKeypair(key47);
try {
  const payer = creator.shieldedAddress().solanaAddress();
  const issued = await launchMintInstructions(payer, '44'.repeat(16), 1_461_600n);
  const notes = [note(71), note(81)] as const;
  const { create, deposit, market } = await marketCreationInstructions(program, payer, creator, {
    mint: issued.mint, name: 'ECHO', symbol: 'ECHO', link: '', bps: 300, notes,
    serviceViewingKey: service.viewingPublicKey().toBytes(),
    // Deployment constants are in little-endian wire order. The SDK takes big-endian fields.
    platformOwnerHash: Uint8Array.from(Buffer.from(release.platform, 'hex')).reverse(),
  });
  const ring = ringElement(program);
  assert.equal(hex(Uint8Array.from(ring).reverse()), release.ringField);
  const data = Uint8Array.from(create.data!);
  const entries = decodeRingDepositInstructionData(Uint8Array.from(deposit.data!).slice(2)).deposits;
  assert.equal(entries.length, 2);
  const leaves = entries.map(({ amount, assetIndex, encrypted, ownerUtxoHash, ringDataHash }, i) => {
    const recovered = service.decryptRingDeposit(
      encrypted.ciphertext, X25519PublicKey.fromBytes(encrypted.txViewingPublicKey), encrypted.salt,
    );
    assert.equal(hex(recovered), hex(notes[i]!.blinding));
    assert.equal(amount, i === 0 ? SUPPLY : 1n);
    assert.equal(assetIndex, i === 0 ? 1 : 0);
    const leaf = depositNoteHash(ring, i === 0 ? market.mint : SOL_ASSET, amount, ringDataHash, ownerUtxoHash);
    assert.equal(hex(leaf), hex(data.slice(67 + 32 * i, 99 + 32 * i).reverse()));
    return leaf;
  });
  console.log(JSON.stringify({
    mint: issued.mint, source: issued.tokenAccount, market: market.account,
    issue: issued.instructions.map(wire), create: wire(create), deposit: wire(deposit), root: hex(stateProof(leaves, 1).root),
  }, null, 2));
} finally {
  creator.destroy();
  service.destroy();
  key43.destroy();
  key47.destroy();
}
