/**
 * Isolated GHOST client and accounting exercise. Every key is disposable.
 * Unsigned messages are decompiled locally. Simulated ledger events contain
 * no valid proof, transaction signatures, network calls or live accounts.
 */
import { pathToFileURL } from 'node:url';
import { getTreeAddress } from '@heliuslabs/spr/addresses';
import { encodeTransactInstructionData, InstructionTag } from '@heliuslabs/spr/interface';
import { decodeRingDepositInstructionData } from '@heliuslabs/spr/internal';
import {
  ShieldedAddress, ShieldedKeypair, ViewingKey, X25519PublicKey, bytes16, bytes32, initializePoseidon,
} from '@heliuslabs/spr/keypair';
import {
  AssetRegistry, LocalShieldedKeys, Mint, SOL_MINT, createProofOutput, type ProofOutputUtxo,
} from '@heliuslabs/spr/transaction';
import {
  type Address, type Instruction, blockhash, getAddressDecoder, getAddressEncoder, getTransactionSize,
} from '@solana/kit';
import { composeV1, decompileMessage } from '../shared/src/tx.js';
import { drawCreationNote, drawElement, drawMintSeed, drawNonce, drawSalt, drawViewTag } from '../shared/src/ghost-engine/draw.js';
import { type KeptTerms, fatesOf, resultTag } from '../shared/src/ghost-engine/fate.js';
import { limitWithTolerance } from '../shared/src/ghost-engine/flows.js';
import { COMPUTE_UNITS, marketCreationInstructions, publicOrderInstruction } from '../shared/src/ghost-engine/instructions.js';
import { POOL, launchMintInstructions, poolAccountInstruction } from '../shared/src/ghost-engine/mint.js';
import { type LedgerTransaction, type PaidNote, readNotes, shieldedTransactions } from '../shared/src/ghost-engine/notes.js';
import {
  type OrderTerms, orderBody, orderHash, publicOrderNote, readTerms, termsBytes,
} from '../shared/src/ghost-engine/order.js';
import {
  DUST, FEE_TIERS_BPS, GRADUATION_QUOTE, SUPPLY, type FeeTierBps, type Side,
  fill, openingState, quoteOfView, valuationOf,
} from '../shared/src/ghost-engine/profile.js';
import {
  type NoteOrder, type Sealed, noteExitInputs, noteExitOutputs, noteOrderInputs, noteOrderOutputs, seal,
} from '../shared/src/ghost-engine/spend.js';

const program = getAddressDecoder().decode(new Uint8Array(32).fill(84));
const tree = getAddressEncoder().encode(getTreeAddress(0));
const leastFee = 30_000n;
const expiryUnixTs = 1_900_000_000n;
const equal = (a: Uint8Array, b: Uint8Array) => Buffer.from(a).equals(b);
const hex = (a: Uint8Array) => Buffer.from(a).toString('hex');

// Never print assertions with key material, ciphertext, salts or wallet data.
function check(ok: unknown, label: string): asserts ok {
  if (!ok) throw new Error('Offline lifecycle check failed at ' + label);
}

/** Model one order admission decision. No state in this process authorizes a live payment. */
export function decision(lastSlot: bigint, now: bigint, settled: boolean, fillable: boolean, action: 'fill' | 'refund') {
  if (settled) return 'already_settled';
  if (action === 'refund') return now > lastSlot ? 'refund' : 'too_early';
  if (now > lastSlot) return 'expired';
  return fillable ? 'fill' : 'outside_limit_or_floor';
}

/** Rebuild tags using only the material retained for a receipt lookup. */
function recover(kept: KeptTerms): KeptTerms {
  const packed = Buffer.concat([kept.note, termsBytes(kept.terms), kept.terms.pay.toBytes()]);
  const pay = ShieldedAddress.fromBytes(Uint8Array.from(packed.subarray(57)));
  const terms = readTerms(packed.subarray(32, 57), pay);
  check(terms && equal(orderHash(terms), orderHash(kept.terms)), 'restored order binding');
  return { terms, note: Uint8Array.from(packed.subarray(0, 32)) };
}

/** A synthetic receipt for the actual client parser. The slots and encrypted
 * bodies are real SDK outputs. Proof and root fields are inert placeholders.
 * No object returned here is a sendable instruction or a signed transaction. */
function receipt(
  slot: bigint, firstLeaf: bigint, door: 3 | 24 | 25, outputs: readonly ProofOutputUtxo[],
  tags: readonly Uint8Array[], sealed: Sealed, nullifier: Uint8Array,
): LedgerTransaction {
  const proof = { a: new Uint8Array(32), b: new Uint8Array(128), c: new Uint8Array(32) };
  const data = encodeTransactInstructionData({
    expiryUnixTs, txViewingPk: sealed.key.toBytes(), salt: bytes16(sealed.salt),
    interfaceTransfers: [], messages: [],
    outputs: outputs.map((note, i) => ({
      utxoHash: note.hash(0), ownerTag: { kind: 'inline', value: bytes32(tags[i]!) }, data: sealed.bodies[i]!,
    })),
    privateTxHash: bytes32(new Uint8Array(32)),
    circuit: { kind: 'confidentialRingEddsa', inputs: 1, outputs: outputs.length > 2 ? 4 : 2, publicAssetSlots: 1 },
    proof: proof as Parameters<typeof encodeTransactInstructionData>[0]['proof'],
    inputs: [{ nullifierHash: bytes32(nullifier), treeIndex: 0 }],
    treeContexts: [{ utxoTreeRootIndex: 0, nullifierTreeRootIndex: 0 }],
  });
  const first = Buffer.alloc(8);
  first.writeBigUInt64LE(firstLeaf);
  const event = Uint8Array.of(InstructionTag.emitEvent, 2, 1, 0, 0, 0, ...tree, ...new Uint8Array(8), ...tree, ...first);
  return {
    slot, signature: 'fixture-' + slot, failed: false,
    groups: [{
      outer: { program, accounts: [], stackHeight: 1, data: Uint8Array.of(door) },
      inner: [
        { program: POOL, accounts: [], stackHeight: 2, data: Uint8Array.of(InstructionTag.ringTransact, ...data) },
        { program: POOL, accounts: [], stackHeight: 3, data: event },
      ],
    }],
  };
}

export async function lifecycle(bps: FeeTierBps = 300) {
  check(FEE_TIERS_BPS.includes(bps), 'fee tier');
  await initializePoseidon();
  const maker = ShieldedKeypair.generate();
  const reader = LocalShieldedKeys.fromKeypair(maker);
  const unrelated = ShieldedKeypair.generate();
  const stranger = LocalShieldedKeys.fromKeypair(unrelated);
  const service = ViewingKey.generate();
  try {
    const pay = maker.shieldedAddress();
    const payer = pay.solanaAddress();
    const fee = BigInt(bps);
    const messages: { step: string; instructions: number; bytes: number }[] = [];
    function wire(step: string, instructions: Instruction[], computeUnitLimit: number) {
      const tx = composeV1({
        feePayer: payer, computeUnitLimit, instructions,
        lifetime: { blockhash: blockhash(program), lastValidBlockHeight: 100n },
      });
      const parsed = decompileMessage(Uint8Array.from(tx.messageBytes));
      check(parsed.version === 1 && parsed.feePayer === payer && parsed.instructions.length === instructions.length, step);
      parsed.instructions.forEach((value, i) => {
        const original = instructions[i]!;
        check(value.programAddress === original.programAddress &&
          equal(Uint8Array.from(value.data ?? []), Uint8Array.from(original.data ?? [])) &&
          (value.accounts ?? []).map(a => a.address).join() === (original.accounts ?? []).map(a => a.address).join(),
          step + ' instruction bytes and account order');
      });
      messages.push({ step, instructions: instructions.length, bytes: getTransactionSize(tx) });
      return parsed.instructions;
    }
    const made = await launchMintInstructions(payer, drawMintSeed(), 1_461_600n);
    const mint = made.mint;
    wire('mint', [...made.instructions, await poolAccountInstruction(payer, mint)], COMPUTE_UNITS.mint + COMPUTE_UNITS.poolAccount);
    const creationNotes = [drawCreationNote(), drawCreationNote()] as const;
    const { market, create, deposit } = await marketCreationInstructions(program, payer, maker, {
      mint, name: 'Local lifecycle', symbol: 'ECHO', link: '', bps, notes: creationNotes,
      platformOwnerHash: unrelated.ownerHash(), serviceViewingKey: service.publicKey().toBytes(),
    });
    function openDeposit(instruction: Instruction, expected: [bigint, Uint8Array][]) {
      const deposits = decodeRingDepositInstructionData(Uint8Array.from(instruction.data!).subarray(2)).deposits;
      check(deposits.length === expected.length, 'deposit count');
      for (const [i, { amount, encrypted }] of deposits.entries()) {
        const clear = service.decryptRingDeposit(encrypted.ciphertext,
          X25519PublicKey.fromBytes(encrypted.txViewingPublicKey), encrypted.salt);
        const [units, bytes] = expected[i]!;
        check(amount === units && equal(clear, bytes), 'decrypted deposit');
      }
    }
    const creation = wire('market', [create, deposit], COMPUTE_UNITS.createMarket + COMPUTE_UNITS.deposit);
    openDeposit(creation[1]!, [[SUPPLY, creationNotes[0].blinding], [DUST, creationNotes[1].blinding]]);

    // From here the market is assumed open. No opening proof was requested.
    const registry = [[5n, mint]] as const;
    const assets = new AssetRegistry(registry);
    const events: LedgerTransaction[] = [];
    const consumed = new Set<string>();
    const settled = new Set<string>();
    let state = openingState();
    let deposited = 0n;
    let firstLeaf = 2n;
    let slot = 100n;
    const steps: {
      side: Side; action: 'fill' | 'refund'; phase: string; input: string; output: string;
      feeLamports: string; changeLamports: string; limit: string; lastSlot: string; settledSlot: string;
    }[] = [];
    function output(ownerAddress: ShieldedAddress, asset: Address, amount: bigint) {
      return createProofOutput({ asset, mint: Mint.fromRegistry(assets, asset), amount, ownerAddress, ringProgramId: program, blinding: bytes32(drawElement()) });
    }
    function append(door: 3 | 24 | 25, outputs: readonly ProofOutputUtxo[], tags: readonly Uint8Array[], sealed: Sealed, nullifier: Uint8Array) {
      const event = receipt(++slot, firstLeaf, door, outputs, tags, sealed, nullifier);
      firstLeaf += BigInt(outputs.length);
      events.push(event);
      return event;
    }
    const history = () => events.flatMap(event => shieldedTransactions(event, POOL));
    const read = async () => (await readNotes(reader, history(), registry)).notes;
    const live = async () => (await read()).filter(note => !note.spent);
    async function reconcile() {
      const notes = await live();
      const sum = (asset: Address) => notes.reduce((total, note) => total + (note.asset === asset ? note.amount : 0n), 0n);
      check(notes.every(n => n.ring === program), 'receipt ring');
      check(sum(mint) + state.base === SUPPLY, 'supply conservation');
      check(sum(SOL_MINT) + state.quote + state.platform + state.creator === deposited, 'SOL conservation');
    }
    const terms = (side: Side, amount: bigint, hold = false): OrderTerms => {
      const view = { phase: state.phase, valuation: valuationOf(state) };
      const quote = quoteOfView(view, fee, side, amount, leastFee);
      check(quote.quoted, 'market quote');
      return { side, pay, nonce: drawNonce(), lastSlot: slot + 8n, limit: hold ? 1n : limitWithTolerance(side, quote.price, 50) };
    };
    async function fund(amount: bigint) {
      const order = { market, terms: terms('buy', amount), lamports: amount, blinding: drawElement(), salt: drawSalt(), viewTag: drawViewTag() };
      const { instruction } = await publicOrderInstruction(program, payer, maker, order);
      const entry = wire('public_buy', [instruction], COMPUTE_UNITS.deposit);
      openDeposit(entry[0]!, [[amount, orderBody(order.blinding, order.terms)]]);
      deposited += amount;
      return { terms: order.terms, note: publicOrderNote(program, order), amount };
    }
    async function spend(note: PaidNote, amount: bigint, hold = false) {
      check(!consumed.has(note.nullifier) && !note.spent, 'reused wallet note');
      const side = note.asset === SOL_MINT ? 'buy' : 'sell';
      const order: NoteOrder = {
        program, payer, spent: note.input, number: side === 'sell' ? 5n : undefined, maker: pay, market, terms: terms(side, amount, hold),
        amount, seed: drawElement(), tags: [drawViewTag(), drawViewTag()], expiryUnixTs,
      };
      const outputs = noteOrderOutputs(order);
      const txKey = maker.transactionViewingKey(note.input.nullifier());
      try {
        const sealed = seal(txKey, outputs.made);
        const inputs = noteOrderInputs(order, outputs, sealed);
        check(inputs.checkShape().outputs === 2 && inputs.messageHash().length === 32, 'note spend input shape');
        check(equal(outputs.made[0]!.data.ringData()!, termsBytes(order.terms)), 'private order terms');
        append(3, outputs.made, order.tags, sealed, note.input.nullifier());
        consumed.add(note.nullifier);
        const after = await read();
        check(after.some(n => n.nullifier === note.nullifier && n.spent), 'wallet spend discovery');
        return { terms: order.terms, note: outputs.made[0]!.hash(0), amount };
      } finally { txKey.destroy(); }
    }
    type Order = KeptTerms & { amount: bigint };
    async function settle(order: Order, action: 'fill' | 'refund') {
      const { side, limit, lastSlot } = order.terms;
      const transition = fill(state, fee, side, order.amount, limit);
      const id = hex(order.note);
      const outcome = decision(lastSlot, slot + 1n, settled.has(id), !!transition && transition.fee >= leastFee, action);
      if (outcome !== action) return outcome;
      const outputs: ProofOutputUtxo[] = [];
      const tags: Uint8Array[] = [];
      let paid: bigint, charged = 0n, change = 0n;
      if (action === 'fill') {
        check(transition, 'fillability');
        paid = transition.out;
        charged = transition.fee;
        change = transition.change;
        const gross = side === 'buy' ? order.amount - change : paid + charged;
        check(charged === (gross * fee + 9999n) / 10000n, 'rounded fee');
        check(transition.next.creator - state.creator === charged * 3n / 10n &&
          transition.next.platform - state.platform === charged - charged * 3n / 10n, 'fee split');
        state = transition.next;
        outputs.push(output(market.shielded, mint, state.base),
          output(market.shielded, SOL_MINT, state.quote + state.platform + state.creator + DUST));
        tags.push(drawViewTag(), drawViewTag());
      } else {
        paid = order.amount;
      }
      const tokenPayment = (side === 'buy') === (action === 'fill');
      outputs.push(output(order.terms.pay, tokenPayment ? mint : SOL_MINT, paid));
      tags.push(await resultTag(order, 0));
      if (change) {
        outputs.push(output(order.terms.pay, SOL_MINT, change));
        tags.push(await resultTag(order, 1));
      }
      const txKey = ViewingKey.generate();
      try {
        // The app does not have the service's reserve witness or proof.
        // This frame only models receipt discovery with synthetic input metadata.
        const event = append(action === 'refund' ? 25 : 24, outputs, tags, seal(txKey, outputs), drawElement());
        settled.add(id);
        const [fate] = await fatesOf([recover(order)], events, program, POOL, slot);
        check(fate && (fate.state === 'paid_back' || fate.state === 'filled'), 'receipt lookup');
        check(fate.state === (action === 'fill' ? 'filled' : 'paid_back') && fate.signature === event.signature, 'payment type');
        const received = (await live()).filter(n => n.signature === event.signature);
        check(received.length === (change ? 2 : 1) && received.length === fate.leaves.length &&
          received.every((n, i) => n.leaf === fate.leaves[i] && n.hash === hex(outputs[outputs.length - received.length + i]!.hash(0))), 'receipt leaves and commitments');
        check(received[0]!.amount === paid && received[0]!.asset === (tokenPayment ? mint : SOL_MINT), 'payment units');
        if (change) check(received[1]!.asset === SOL_MINT && received[1]!.amount === change, 'graduation change');
        steps.push({ side, action, phase: state.phase, input: String(order.amount), output: String(paid),
          feeLamports: String(charged), changeLamports: String(change),
          limit: String(limit), lastSlot: String(lastSlot), settledSlot: String(slot) });
        await reconcile();
      } finally { txKey.destroy(); }
      return outcome;
    }

    const initial = await fund(1_250_000_000n);
    check(await settle(initial, 'fill') === 'fill', 'first purchase');
    const first = (await live())[0]!;
    check((await readNotes(reader, history(), [])).unknownNumbers.includes(5n), 'missing registry entry');
    check(await settle(initial, 'fill') === 'already_settled', 'duplicate fill rejection');
    const graduation = await fund(100_000_000_000n);
    check(await settle(graduation, 'fill') === 'fill' && state.phase === 'pool' &&
      state.quote === GRADUATION_QUOTE && BigInt(steps[1]!.changeLamports) > 0n, 'graduation');
    const sale = await spend(first, first.amount / 2n);
    check(await settle(sale, 'fill') === 'fill', 'shielded sale');
    let rejected = false;
    try { await spend(first, first.amount); } catch (e) {
      rejected = e instanceof Error && e.message.endsWith('reused wallet note');
    }
    check(rejected, 'duplicate wallet spend rejection');

    const proceeds = (await live()).find(n => n.signature === events.at(-1)!.signature && n.asset === SOL_MINT)!;
    const repurchase = await spend(proceeds, proceeds.amount / 2n);
    check(await settle(repurchase, 'fill') === 'fill', 'shielded purchase');
    const rest = (await live()).find(n => n.asset === SOL_MINT && n.amount === proceeds.amount - repurchase.amount)!;
    const expired = await spend(rest, rest.amount, true);
    const before = state;
    check(await settle(expired, 'fill') === 'outside_limit_or_floor', 'limit rejection');
    const retained = recover(expired);
    slot = expired.terms.lastSlot - 1n;
    check(await settle(expired, 'refund') === 'too_early', 'refund at final fill slot');
    const fate = async (now: bigint) => (await fatesOf([retained], events, program, POOL, now))[0]?.state;
    check(await fate(slot + 1n) === 'waiting' && await fate(slot + 2n) === 'lapsed', 'expiry boundary');
    slot++;
    check(await settle(expired, 'fill') === 'expired', 'late fill');
    check(await settle(expired, 'refund') === 'refund', 'refund after expiry');
    check(state === before && await settle(expired, 'refund') === 'already_settled', 'duplicate refund');
    const refund = events.at(-1)!;
    const modified = { ...retained, terms: { ...retained.terms, nonce: retained.terms.nonce ^ 1n } };
    check((await fatesOf([modified], events, program, POOL, slot))[0]?.state === 'lapsed', 'altered receipt');
    check((await fatesOf([retained], [{ ...refund, failed: true }], program, POOL, slot))[0]?.state === 'lapsed', 'failed refund');
    check((await readNotes(stranger, history(), registry)).notes.length === 0, 'unrelated wallet');
    const returned = (await live()).find(n => n.signature === refund.signature)!;
    const exit = { program, payer, owner: pay, spent: returned.input, lamports: returned.amount, to: payer,
      seed: drawElement(), tag: drawViewTag(), expiryUnixTs };
    const madeExit = noteExitOutputs(exit);
    const exitKey = maker.transactionViewingKey(returned.input.nullifier());
    try {
      const inputs = noteExitInputs(exit, madeExit, seal(exitKey, madeExit.made));
      check(madeExit.made.length === 0 && inputs.checkShape().inputs === 1 && inputs.messageHash().length === 32,
        'full exit after refund');
    } finally { exitKey.destroy(); }

    return {
      mode: 'offline', symbol: 'ECHO', feeBps: bps,
      limits: 'Synthetic ledger and accounting model. No signed transactions, valid proofs, validator or live service.',
      units: 'Lamports and token base units. Buy input and sell output use lamports. Refunds return the input asset.',
      unsignedMessages: messages, steps, simulatedReceipts: events.length, consumedWalletNotes: consumed.size,
      creatorFeesLamports: String(state.creator), platformFeesLamports: String(state.platform),
      reserveLamports: String(state.quote), publicFundingLamports: String(deposited),
      refund: { atLastSlot: 'waiting', afterLastSlot: 'lapsed', recovered: 'paid_back', exit: 'inputs_only' },
      rejected: ['duplicate fill', 'reused wallet note', 'limit breach', 'early refund', 'late fill', 'duplicate refund',
        'altered receipt', 'failed refund', 'unrelated wallet'],
    };
  } finally { reader.destroy(); stranger.destroy(); maker.destroy(); unrelated.destroy(); service.destroy(); }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const tier = FEE_TIERS_BPS.find(bps => String(bps) === (process.argv[2] ?? '300'));
  if (!tier || process.argv.length > 3) {
    console.error('Usage: npm run --silent engine:lifecycle -- [200|300|400]');
    process.exitCode = 1;
  } else lifecycle(tier).then(report => console.log(JSON.stringify(report, null, 2))).catch((error: unknown) => {
    const message = error instanceof Error ? error.message : '';
    console.error(message.startsWith('Offline lifecycle check failed at ') ? message : 'Offline lifecycle could not complete.');
    process.exitCode = 1;
  });
}
