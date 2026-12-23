/** Synthetic wallet only. No Solana RPC, operator config, transaction signing or submission.
 * Use the matching, trusted, local SPR prover and inspect the unsigned instructions in LiteSVM.
 */
import { readdir, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import { getTreeAddress } from '@heliuslabs/spr/addresses';
import { compressProof } from '@heliuslabs/spr/client';
import { DepositAsset } from '@heliuslabs/spr/instructions';
import { InstructionTag } from '@heliuslabs/spr/interface';
import { ProverClient, depositAccounts, depositLayout, encodeRingDepositInstructionData, ringAuthAddress } from '@heliuslabs/spr/internal';
import { SigningKey, ShieldedKeypair, X25519PublicKey, bytes16, bytes32, initializePoseidon } from '@heliuslabs/spr/keypair';
import { AssetRegistry, Mint, ProofInputUtxo, SOL_MINT, Utxo, ownerUtxoHash } from '@heliuslabs/spr/transaction';
import { LocalKeys } from '@heliuslabs/spr/wallet';
import { type Instruction, type Address, address, blockhash, getAddressEncoder, getTransactionSize, isSignerRole, isWritableRole } from '@solana/kit';
import { emptyNullifierRoot, spendProof, stateProof } from '../tests/ghost-engine-tree.js';
import { drawElement, drawSalt, drawViewTag } from '../shared/src/ghost-engine/draw.js';
import { type EngineWallet, type EngineLedger, type SpendMeans, buyWithNote, reviewOrder, sell, takeOut } from '../shared/src/ghost-engine/flows.js';
import { TOKEN_PROGRAM } from '../shared/src/ghost-engine/instructions.js';
import { poolNumberAddress } from '../shared/src/ghost-engine/mint.js';
import { type PaidNote, readNotes, readTransact } from '../shared/src/ghost-engine/notes.js';
import { depositNoteHash, ringElement, SOL_ASSET } from '../shared/src/ghost-engine/order.js';
import { quoteOfView } from '../shared/src/ghost-engine/profile.js';
import type { EngineSite } from '../shared/src/ghost-engine/site.js';
import { decompileMessage } from '../shared/src/tx.js';

const program = address('DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp');
const origin = 'http://127.0.0.1:3001';
const hex = (b: Uint8Array) => Buffer.from(b).toString('hex');
const unused = async (): Promise<never> => { throw new Error('Unexpected request in simulator'); };
function check(ok: unknown, message: string): asserts ok { if (!ok) throw Error(message); }
function serialize(ix: Instruction) {
  return { programId: ix.programAddress, data: Buffer.from(ix.data ?? []).toString('base64'),
    accounts: (ix.accounts ?? []).map(a => ({ pubkey: a.address, isSigner: isSignerRole(a.role), isWritable: isWritableRole(a.role) })) };
}

async function run(folder: string) {
  await initializePoseidon();
  const client = new ProverClient({ url: origin, allowInsecureHttp: true, fetch: async (target, init) => {
    const url = new URL(target instanceof Request ? target.url : target);
    check(url.origin === origin, 'Expected a loopback prover');
    return fetch(target, { ...init, redirect: 'error' });
  } });
  const catalog = await client.checkProvingKeys({ signal: AbortSignal.timeout(8000) });
  check(catalog.keys.some(k => k.name === 'transfer_eddsa_ring_1_2.key'), 'Missing wallet proof key');
  // Public test identities shared with the isolated SVM. Never use as real wallets.
  const key = SigningKey.fromEd25519Bytes(bytes32(new Uint8Array(32).fill(43)));
  const mintKey = SigningKey.fromEd25519Bytes(bytes32(new Uint8Array(32).fill(44)));
  const pair = ShieldedKeypair.fromKeypair(key), token = ShieldedKeypair.fromKeypair(mintKey);
  const keys = LocalKeys.fromKeypair(pair, client);
  const serviceKey = SigningKey.fromEd25519Bytes(bytes32(new Uint8Array(32).fill(47)));
  const service = ShieldedKeypair.fromKeypair(serviceKey), platform = ShieldedKeypair.generate();
  try {
    const shielded = keys.address(), payer = shielded.solanaAddress();
    const mint = token.shieldedAddress().solanaAddress();
    const registry = new AssetRegistry([[2n, mint]]);
    const number = await poolNumberAddress(mint);
    const tree = getTreeAddress(0);
    const leaves: Uint8Array[] = [];
    const consumed = new Set<string>();
    const instructions: ReturnType<typeof serialize>[] = [];
    const proofs: Buffer[] = [];
    const sizes: number[] = [];
    const config = { program, service: service.shieldedAddress(), platform: platform.shieldedAddress() };
    function note(asset: Address, amount: bigint) {
      const blinding = bytes32(drawElement());
      const input = ProofInputUtxo.fromKeypair(new Utxo({ owner: shielded.signingPublicKey, asset,
        mint: Mint.fromRegistry(registry, asset), blinding, amount, ringProgramId: program }), pair);
      const leaf = BigInt(leaves.push(input.hash()) - 1);
      const held: PaidNote = { asset, amount, ring: program, hash: hex(input.hash()), leaf, nullifier: hex(input.nullifier()),
        signature: 'synthetic', slot: 1n, spent: false, input };
      return { held, blinding };
    }
    const roots: string[] = [];
    function recordRoot() { roots.push(hex(stateProof(leaves, leaves.length - 1).root)); }
    async function deposit(asset: Address, amount: bigint) {
      const { held, blinding } = note(asset, amount);
      const owner = ownerUtxoHash(shielded.ownerHash(), blinding), empty = bytes32(new Uint8Array(32));
      const sol = asset === SOL_MINT;
      const assetBytes = sol ? SOL_ASSET : Uint8Array.from(getAddressEncoder().encode(mint));
      check(hex(depositNoteHash(ringElement(program), assetBytes, amount, empty, owner)) === held.hash, 'Deposit commitment');
      const txKey = pair.transactionViewingKey(owner);
      try {
        const salt = bytes16(drawSalt());
        const sourceTokenAccount = address('7AGsCnKtecC7daLzc949oViBw2Ypvb3LFeBRfZurXkLq');
        const leg = sol ? DepositAsset.sol() : DepositAsset.spl({ mint, sourceTokenAccount, tokenProgram: TOKEN_PROGRAM });
        const listed = await depositAccounts(tree, payer, depositLayout([{ asset: leg }]), await ringAuthAddress(program));
        const data = encodeRingDepositInstructionData({
          assets: [sol ? { kind: 'sol' } : { kind: 'spl', splInterfaceBump: listed.splInterfaceBumps[0]! }],
          deposits: [{ assetIndex: 0, amount, viewTag: bytes32(drawViewTag()), ownerUtxoHash: owner, ringDataHash: empty,
            encrypted: { txViewingPublicKey: txKey.publicKey().toBytes(), salt,
              ciphertext: txKey.encryptRingDeposit(shielded.viewingPublicKey, blinding, salt) } }],
        });
        instructions.push(serialize({ programAddress: program, accounts: listed.accounts, data: Uint8Array.of(2, InstructionTag.ringDeposit, ...data) }));
        recordRoot();
        return held;
      } finally { txKey.destroy(); }
    }
    const held = await deposit(SOL_MINT, 1_000_000_000n);

    let frame: Buffer | undefined;
    let change: PaidNote | undefined;
    let rootIndex = 1;
    const means: SpendMeans = { proofs: async n => {
      check(!consumed.has(hex(n.nullifier)), 'Repeated nullifier');
      return spendProof(tree, leaves, n, rootIndex, emptyNullifierRoot());
    } };
    const wallet: EngineWallet = {
      address: payer, keys, shielded, sign: async transaction => transaction, depositKeys: unused,
      signMessage: async message => pair.sign(message),
      prove: async assembled => {
        check(!frame, 'Unconsumed proof');
        const answer = await keys.prove(assembled.proverInputs, { signal: AbortSignal.timeout(45000) });
        check(answer.commitment && answer.commitmentPok, 'Missing BSB22 commitment');
        frame = Buffer.concat([assembled.publicInputHash, assembled.privateTxHash, answer.a, answer.b,
          answer.c, answer.commitment, answer.commitmentPok]);
        return compressProof(answer);
      },
    };
    const site: EngineSite = { config: async () => config, market: unused, opening: unused, askForFees: unused,
      register: async who => who.solanaAddress() === payer, quote: async (id, side, amount) => {
        check(id === mint, 'Unexpected market');
        return quoteOfView({ phase: 'pool', valuation: 420_000_000_000n }, 300n, side, amount, 30_000n);
      } };
    const ledger: EngineLedger = {
      lifetime: async () => ({ blockhash: blockhash(program), lastValidBlockHeight: 100n }),
      history: unused, transaction: unused, blockHeight: unused, rent: unused,
      balance: async () => 2_000_000_000n, slot: async () => 1n, outcome: async () => ({ slot: 2n, error: null }),
      account: async id => id === number ? Uint8Array.of(5,0,0,0,0,0,0,0,...getAddressEncoder().encode(mint),2,0,0,0,0,0,0,0) : null,
      send: async transaction => {
        const parsed = decompileMessage(Uint8Array.from(transaction.messageBytes));
        const ix = parsed.instructions[0];
        check(frame && ix?.data && ix.programAddress === program && parsed.instructions.length === 1 && parsed.feePayer === payer, 'Instruction envelope');
        const data = Uint8Array.from(ix.data);
        check(data[0] === 3 && data[1] === InstructionTag.ringTransact, 'Wallet instruction');
        const read = readTransact(data.slice(1), (ix.accounts ?? []).map(a => a.address));
        check(read && read.nullifiers.length === 1 && !consumed.has(hex(read.nullifiers[0]!)), 'Spend data');
        consumed.add(hex(read.nullifiers[0]!));
        const length = Buffer.alloc(2);
        length.writeUInt16LE(data.length);
        proofs.push(Buffer.concat([frame, length, data]));
        frame = undefined;
        instructions.push(serialize(ix));
        sizes.push(getTransactionSize(transaction));
        const first = leaves.length;
        const recovered = await readNotes(keys, [{
          slot: 2n, eventIndex: 0, txSignature: 'synthetic' as never, ringProgramId: program, proofless: false,
          txViewingPublicKey: X25519PublicKey.fromBytes(read.viewingKey), salt: bytes16(read.salt),
          messages: [], nullifiers: read.nullifiers.map(n => bytes32(n)),
          outputSlots: read.outputs.map((o, i) => ({ viewTag: bytes32(o.tag), payload: o.data ?? new Uint8Array(),
            outputContext: { hash: bytes32(o.hash), tree, leafIndex: BigInt(first + i) } })),
        }], [[2n, mint]]);
        check(recovered.notes.length === 1 && !recovered.unknownNumbers.length, 'Recover change');
        change = recovered.notes[0];
        leaves.push(...read.outputs.map(o => o.hash));
        rootIndex++;
        recordRoot();
        return 'local-' + proofs.length;
      },
    };
    const options = { sleep: async () => {} };
    // These terms come only from the fixed in-memory market above.
    const reviewed = async (side: 'buy' | 'sell', amount: bigint) => ({
      ...options,
      approved: reviewOrder(mint, side, amount, await site.quote(mint, side, amount), await ledger.slot(), 50, 9000n),
    });
    const buy = await buyWithNote(wallet, ledger, site, config, mint, held, 400_000_000n, await reviewed('buy', 400_000_000n), means);
    check(change && change.amount === buy.rest && change.asset === SOL_MINT && change.leaf === 2n &&
      hex(buy.orderNote) === hex(leaves[1]!), 'Buy change or order');
    const exit = await takeOut(wallet, ledger, config, change, 200_000_000n, payer, options, means);
    function recoveredChange(): PaidNote {
      check(change, 'No change');
      return change;
    }
    check(recoveredChange().amount === exit.rest && recoveredChange().asset === SOL_MINT, 'Exit change');
    const tokens = await deposit(mint, 5_000_000_000_000n);
    rootIndex++;
    const sale = await sell(wallet, ledger, site, config, mint, tokens, 3_000_000_000_000n, await reviewed('sell', 3_000_000_000_000n), means);
    check(recoveredChange().amount === sale.rest && recoveredChange().asset === mint &&
      hex(sale.orderNote) === hex(leaves[Number(tokens.leaf) + 1]!), 'Sell change or order');
    check(proofs.length === 3 && consumed.size === 3 && !frame, 'Proof count');
    await writeFile(join(folder, 'proofs.bin'), Buffer.concat(proofs), { mode: 0o600, flag: 'wx' });
    await writeFile(join(folder, 'roots.json'), JSON.stringify(roots), { mode: 0o600, flag: 'wx' });
    await writeFile(join(folder, 'orders.json'), JSON.stringify(instructions), { mode: 0o600, flag: 'wx' });
    console.log(JSON.stringify({ client: 'SPR 0.10', synthetic: true, submitted: 0, proofRequests: proofs.length,
      signedNoteMessages: 3, actions: ['buy', 'withdraw change', 'sell'], transactionBytes: sizes, independentVerification: 'required' }));
  } finally { keys.destroy(); service.destroy(); serviceKey.destroy(); platform.destroy(); pair.destroy(); token.destroy(); key.destroy(); mintKey.destroy(); }
}
const folder = process.argv[2];
if (!folder || process.argv.length !== 3 || (await readdir(folder).catch(() => ['unavailable'])).length) {
  console.error('Provide an existing empty directory for synthetic test data.');
  process.exitCode = 1;
} else {
  try { await run(folder); }
  catch {
    // Keep witness fields and raw prover errors out of shared build logs.
    console.error('Synthetic rehearsal failed. Verify the pinned local prover, test keys and output directory.');
    process.exitCode = 1;
  }
}
