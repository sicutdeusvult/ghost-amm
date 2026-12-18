/** No ledger, wallet or signing. Model the engine arithmetic, including change at graduation. */
import { getAddressDecoder } from '@solana/kit';
import { decodeRingDepositInstructionData } from '@heliuslabs/spr/internal';
import { ShieldedAddress, ShieldedPublicKey, ViewingKey, X25519PublicKey, bytes32, initializePoseidon } from '@heliuslabs/spr/keypair';
import { SOL_DECIMALS } from '../shared/src/constants.js';
import { drawCreationNote, drawElement, drawMintSeed, drawNonce, drawSalt, drawViewTag } from '../shared/src/ghost-engine/draw.js';
import { marketCreationInstructions, publicOrderInstruction } from '../shared/src/ghost-engine/instructions.js';
import { orderBody } from '../shared/src/ghost-engine/order.js';
import { type LaunchForm, launchFormProblem, limitWithTolerance } from '../shared/src/ghost-engine/flows.js';
import { MINT_DECIMALS, launchMintInstructions, poolAccountInstruction } from '../shared/src/ghost-engine/mint.js';
import {
  FEE_TIERS_BPS, SUPPLY, type Side, fill, openingState, quoteOfView, valuationOf,
} from '../shared/src/ghost-engine/profile.js';
import { formatUnits, parseUnits } from '../shared/src/units.js';

const sol = (x: bigint) => formatUnits(x, SOL_DECIMALS);
const tokens = (x: bigint) => formatUnits(x, MINT_DECIMALS);

// Exercise the real builders with a fixture program, a synthetic public address, and ephemeral
// viewing keys. Only program IDs leave this function. The proof-bearing opening needs a prover.
async function buildUnsigned(form: LaunchForm, amount: bigint, limit: bigint) {
  await initializePoseidon();
  const program = getAddressDecoder().decode(new Uint8Array(32).fill(84));
  const creatorKey = ViewingKey.generate();
  const serviceKey = ViewingKey.generate();
  try {
    const shielded = ShieldedAddress.fromPublicKeys(
      ShieldedPublicKey.fromEd25519(bytes32(new Uint8Array(32).fill(1))), bytes32(drawElement()), creatorKey.publicKey(),
    );
    const creator = shielded.solanaAddress();
    const made = await launchMintInstructions(creator, drawMintSeed(), 1_461_600n); // fixture rent
    const register = await poolAccountInstruction(creator, made.mint);
    const notes = [drawCreationNote(), drawCreationNote()] as const;
    const { market, create, deposit } = await marketCreationInstructions(
      program, creator, { shieldedAddress: () => shielded, transactionViewingKey: c => creatorKey.transactionViewingKey(c) },
      { ...form, mint: made.mint, notes, platformOwnerHash: drawElement(), serviceViewingKey: serviceKey.publicKey().toBytes() },
    );
    const terms = { side: 'buy' as const, limit, lastSlot: 500n, nonce: drawNonce(), pay: shielded };
    const blinding = drawElement();
    const order = await publicOrderInstruction(program, creator, creatorKey, {
      market, terms, lamports: amount, blinding, salt: drawSalt(), viewTag: drawViewTag(),
    });

    // A rehearsal only succeeds if the fixture service can read both creation notes and the order.
    function check(data: Uint8Array, expected: [bigint, Uint8Array][]) {
      const entries = decodeRingDepositInstructionData(data.subarray(2)).deposits;
      if (entries.length !== expected.length) throw new Error('Deposit count changed.');
      entries.forEach(({ amount, encrypted }, index) => {
        const [units, body] = expected[index]!;
        const clear = serviceKey.decryptRingDeposit(
          encrypted.ciphertext, X25519PublicKey.fromBytes(encrypted.txViewingPublicKey), encrypted.salt,
        );
        if (units !== amount || !Buffer.from(clear).equals(body)) throw new Error('Deposit contents changed.');
      });
    }
    check(new Uint8Array(deposit.data!), [[SUPPLY, notes[0].blinding], [1n, notes[1].blinding]]);
    check(order.built.data, [[amount, orderBody(blinding, terms)]]);
    return [...made.instructions, register, create, deposit, order.instruction].map(i => i.programAddress);
  } finally {
    creatorKey.destroy();
    serviceKey.destroy();
  }
}

export async function rehearseEngine(symbol = 'GHOSTTEST', tier = '300', buySol = '1') {
  const bps = FEE_TIERS_BPS.find(value => String(value) === tier);
  if (!bps) throw new Error('Choose a fee of 200, 300 or 400 basis points.');
  const form = { name: 'Local rehearsal', symbol, bps, link: '' };
  const problem = launchFormProblem(form);
  if (problem) throw new Error(problem);

  let state = openingState();
  const openingValuationSol = sol(valuationOf(state));
  const fee = BigInt(bps);
  const amount = parseUnits(buySol, SOL_DECIMALS);
  // Same service floor as the local engine suite. The opening view is exact.
  const leastFee = 30_000n;
  const quote = quoteOfView({ phase: state.phase, valuation: valuationOf(state) }, fee, 'buy', amount, leastFee);
  if (!quote.quoted) throw new Error('Opening order refused: ' + quote.why);

  let tokensHeld = 0n;
  let solPaid = 0n;
  function trade(side: Side, input: bigint, limit?: bigint) {
    if (side === 'sell' && input > tokensHeld) throw new Error('Insufficient simulated tokens.');
    const f = fill(state, fee, side, input, limit);
    if (!f || f.fee < leastFee) throw new Error('The simulated fill was refused or below the service fee floor.');
    tokensHeld += side === 'buy' ? f.out : -input;
    solPaid += side === 'buy' ? input - f.change : -f.out;
    const before = state.phase;
    state = f.next;
    if (tokensHeld + state.base !== SUPPLY || solPaid !== state.quote + state.platform + state.creator) {
      throw new Error('Trade accounting did not balance.');
    }
    return {
      side, before, after: state.phase, graduates: f.graduates,
      ...(side === 'buy' ? { inputSol: sol(input), tokensOut: tokens(f.out) } : { tokensIn: tokens(input), outputSol: sol(f.out) }),
      feeSol: sol(f.fee), changeSol: sol(f.change), reserveSol: sol(state.quote), valuationSol: sol(valuationOf(state)),
    };
  }
  const limit = limitWithTolerance('buy', quote.price, 0);
  const unsignedInstructionPrograms = await buildUnsigned(form, amount, limit);
  const trades = [trade('buy', amount, limit)];
  // A second test purchase deliberately overshoots. Only the exact gross needed is used.
  if (!trades[0]!.graduates) trades.push(trade('buy', parseUnits('100', SOL_DECIMALS)));
  trades.push(trade('sell', quote.out / 2n));
  return {
    mode: 'offline', symbol, feeBps: bps, unsignedInstructionPrograms,
    supply: tokens(SUPPLY), openingValuationSol, trades, tokensHeld: tokens(tokensHeld),
    creatorFeesSol: sol(state.creator), platformFeesSol: sol(state.platform),
  };
}
