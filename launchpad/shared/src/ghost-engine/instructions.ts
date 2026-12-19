/**
 * The instructions a wallet sends to the GHOST program, whole: the program,
 * every account in the order the program reads them, and the data. And the
 * transaction each travels in: version 1, one instruction, signed by the one
 * wallet that pays for it.
 *
 * `order.ts` builds the data. This file adds the accounts and the envelope,
 * so that what leaves it can be signed and sent as it is.
 *
 * Nothing here needs a proof. What needs one is not in this file: an order
 * made from shielded notes, a sale, a refund.
 *
 * The accounts of a deposit are the pool's accounts for a deposit into a
 * ring, as the pool's SDK lists them: this file asks the SDK and does not
 * repeat its list. Three things it uses for that (`depositAccounts`,
 * `depositLayout`, `ringAuthAddress`) come from the SDK's `internal` module,
 * which may change without notice: the SDK is pinned to one exact version,
 * and the tests that hold every account against a run of the engine fail if
 * any of them moves.
 */
import { AccountRole, type AccountMeta, type Address, type Instruction, type Transaction, getAddressDecoder, getAddressEncoder } from '@solana/kit';
import { getAssociatedTokenAddress, getTreeAddress } from '@heliuslabs/spr/addresses';
import { InstructionTag, SHIELDED_POOL_PROGRAM_ID, nullifierPdaAccounts } from '@heliuslabs/spr/interface';
import { DepositAsset } from '@heliuslabs/spr/instructions';
import { depositAccounts, depositLayout, ringAuthAddress } from '@heliuslabs/spr/internal';
import { type ShieldedAddress, bytes32 } from '@heliuslabs/spr/keypair';
import { ownerUtxoHash } from '@heliuslabs/spr/transaction';
import { type Lifetime, composeV1, priorityFeeFor } from '../tx.js';
import { readTransact } from './notes.js';
import type { DoorInstruction } from './doors.js';
import {
  type BuiltPublicOrder, type CreationNote, type DepositKeys, type MarketAddress, type MarketCreation, type PublicOrder,
  SOL_ASSET, createMarketData, creationDeposit, depositNoteHash, marketAddress, publicOrder, ringElement,
} from './order.js';
import { type FeeTierBps, SUPPLY } from './profile.js';

/** The token program a market's mint belongs to: the first one. A mint of Token-2022 is not a market's mint. */
export const TOKEN_PROGRAM = 'TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA' as Address;
export const SYSTEM_PROGRAM = '11111111111111111111111111111111' as Address;
/** The tree of the pool the engine's markets use: its first. */
export const POOL_TREE = 0;

/**
 * The compute units a transaction asks for, by the one instruction it
 * carries. They are what the engine's runs ask for: what was measured with
 * the released pool program, with room above it, since the units an
 * instruction takes vary with the addresses it derives.
 */
export const COMPUTE_UNITS = {
  /** A deposit into the ring: a public order, or the two notes of a creation. Measured: about 44,000. */
  deposit: 200_000,
  /** The creation of a market. Measured: about 25,000. */
  createMarket: 60_000,
  /** The opening of a market: an instruction of the service, with its proof. Measured: about 380,000. */
  opening: 500_000,
  /** The mint of a launch, its whole supply and the creator's account for it: four instructions. See `mint.ts`. */
  mint: 50_000,
  /** The pool's own account for a token: one instruction of the pool. With the mint, measured: about 23,000. See `mint.ts`. */
  poolAccount: 50_000,
  /** A transaction of the pool a wallet makes of its own note, with its proof: an order made of a note. Measured: about 207,000. */
  ownNotes: 280_000,
  /** The same with lamports leaving the pool: the pool moves them on top of what an order takes. */
  exit: 320_000,
} as const;

/** The accounts of a deposit into the ring of a GHOST program, and the bumps of the pool's accounts for its tokens. */
async function ringDepositAccounts(program: Address, depositor: Address, assets: readonly DepositAsset[]): Promise<{ accounts: AccountMeta[]; splInterfaceBumps: number[] }> {
  const layout = depositLayout(assets.map((asset) => ({ asset })));
  const listed = await depositAccounts(getTreeAddress(POOL_TREE), depositor, layout, await ringAuthAddress(program));
  // The pool's SDK may hand out a signer for the depositor. An instruction of this file names addresses only.
  return { accounts: listed.accounts.map((a) => ({ address: a.address, role: a.role })), splInterfaceBumps: [...listed.splInterfaceBumps] };
}

/** A public order, as its instruction. */
export interface PublicOrderInstruction {
  readonly instruction: Instruction;
  /** What the order note commits to, and its hidden owner: what its maker keeps to find the order again. */
  readonly built: BuiltPublicOrder;
}

/**
 * The instruction that makes a public order. `wallet` is the Solana address
 * that holds the lamports, signs and pays; `maker` is the viewing key of the
 * same person, or her shielded keypair. What the order buys is paid to the
 * address its terms name.
 */
export async function publicOrderInstruction(program: Address, wallet: Address, maker: DepositKeys, order: PublicOrder): Promise<PublicOrderInstruction> {
  const built = publicOrder(maker, order);
  const { accounts } = await ringDepositAccounts(program, wallet, [DepositAsset.sol()]);
  return { instruction: { programAddress: program, accounts, data: built.data }, built };
}

/**
 * The instruction that creates a market: the market, its creator (who signs
 * and pays), the mint, the token program, the system program.
 */
export function createMarketInstruction(program: Address, creator: Address, creation: MarketCreation): Instruction {
  const mint = getAddressDecoder().decode(creation.config.market.mint);
  return {
    programAddress: program,
    accounts: [
      { address: creation.config.market.account, role: AccountRole.WRITABLE },
      { address: creator, role: AccountRole.WRITABLE_SIGNER },
      { address: mint, role: AccountRole.WRITABLE },
      { address: TOKEN_PROGRAM, role: AccountRole.READONLY },
      { address: SYSTEM_PROGRAM, role: AccountRole.READONLY },
    ],
    data: createMarketData(creation),
  };
}

/**
 * The instruction with which a creator deposits the two notes her market is
 * created for: the whole supply of the token, from her own token account
 * for the mint, and one lamport. `wallet` is her Solana address, `creator`
 * her viewing key, or her shielded keypair.
 */
export async function creationDepositInstruction(program: Address, wallet: Address, creator: DepositKeys, market: MarketAddress, notes: readonly [CreationNote, CreationNote]): Promise<Instruction> {
  const mint = getAddressDecoder().decode(market.mint);
  const source = await getAssociatedTokenAddress(wallet, mint, TOKEN_PROGRAM);
  const { accounts, splInterfaceBumps } = await ringDepositAccounts(program, wallet, [DepositAsset.spl({ mint, sourceTokenAccount: source, tokenProgram: TOKEN_PROGRAM }), DepositAsset.sol()]);
  const bump = splInterfaceBumps[0];
  if (splInterfaceBumps.length !== 1 || bump === undefined) throw new RangeError('a creation deposits one token');
  return { programAddress: program, accounts, data: creationDeposit(creator, market, SUPPLY, bump, notes) };
}

/** What a creator decides and draws when she creates a market. */
export interface NewMarket {
  /** The mint of the token. Its whole supply is in the creator's own token account for it, and nowhere else. */
  readonly mint: Address;
  /** The fee of the market, for good: 200, 300 or 400 hundredths of a percent. */
  readonly bps: FeeTierBps;
  readonly name: string;
  readonly symbol: string;
  /** Where the token's description is. May be empty. */
  readonly link: string;
  /** The viewing key of the service that runs the program's markets: 33 bytes. It is public. */
  readonly serviceViewingKey: Uint8Array;
  /** The owner hash the program pays the platform's share of the fees to: a constant of the program. */
  readonly platformOwnerHash: Uint8Array;
  /** What she draws for the two notes: the whole supply, and one lamport. See `drawCreationNote`. */
  readonly notes: readonly [CreationNote, CreationNote];
}

/**
 * A market's creator, as a creation needs her: her viewing key, for the two
 * deposits, and her shielded address, to whose owner her share of every fee
 * is paid. A shielded keypair is both.
 */
export interface MarketCreator extends DepositKeys {
  shieldedAddress(): ShieldedAddress;
}

/** A market's creation, ready to send: two transactions of one instruction each, in this order. */
export interface MarketCreationInstructions {
  readonly market: MarketAddress;
  /** Creates the market's account. It names the two notes the market is created for, before they exist. */
  readonly create: Instruction;
  /** Deposits those two notes: the whole supply of the token and one lamport. */
  readonly deposit: Instruction;
}

/**
 * The two instructions with which a creator creates a market, from what she
 * decides and draws. `wallet` is her Solana address, which signs and pays
 * both; `creator` her shielded keys, to whose owner her share of every fee
 * is paid for as long as the market trades. The market can be opened when
 * both have landed: the service makes the opening, and she sends it.
 */
export async function marketCreationInstructions(program: Address, wallet: Address, creator: MarketCreator, market: NewMarket): Promise<MarketCreationInstructions> {
  const address = await marketAddress(program, market.mint, market.serviceViewingKey);
  const ring = ringElement(program);
  const nobody = new Uint8Array(32);
  const owner = (note: CreationNote): Uint8Array => ownerUtxoHash(address.shielded.ownerHash(), bytes32(note.blinding));
  const notes = [depositNoteHash(ring, address.mint, SUPPLY, nobody, owner(market.notes[0])), depositNoteHash(ring, SOL_ASSET, 1n, nobody, owner(market.notes[1]))] as const;
  const create = createMarketInstruction(program, wallet, {
    config: { market: address, ring, bps: market.bps, creatorOwnerHash: creator.shieldedAddress().ownerHash(), platformOwnerHash: market.platformOwnerHash },
    notes,
    name: market.name,
    symbol: market.symbol,
    link: market.link,
  });
  return { market: address, create, deposit: await creationDepositInstruction(program, wallet, creator, address, market.notes) };
}

const unhex = (text: string): Uint8Array => {
  if (!/^([0-9a-f]{2})*$/.test(text)) throw new RangeError('not hex');
  const out = new Uint8Array(text.length / 2);
  for (let i = 0; i < out.length; i++) out[i] = Number.parseInt(text.slice(2 * i, 2 * i + 2), 16);
  return out;
};

// V70 market_door_with: discriminator, fresh statement, application proof, SPR payload.
const FRESH_BYTES = 433;
const PROOF_START = 1 + FRESH_BYTES;
const SPR_START = PROOF_START + 256;
const MAX_PAYLOAD_BYTES = 2048;

interface OpeningContext {
  readonly program: Address;
  /** Locally derived market PDA for the requested mint. */
  readonly market: Address;
  readonly creator: Address;
}

/**
 * Reconstruct the account list locally. Only an inline, curve-phase opening
 * may reach the creator's wallet. The chain verifies the two proofs.
 */
export async function doorInstruction(handed: DoorInstruction, { program, market, creator }: OpeningContext) {
  const encode = getAddressEncoder();
  const hex = (key: Address) => Array.from(encode.encode(key), (v) => v.toString(16).padStart(2, '0')).join('');
  if (handed.program !== hex(program) || handed.accounts.length !== 10 || handed.data.length > 2 * (PROOF_START + MAX_PAYLOAD_BYTES)) {
    throw new RangeError('Unexpected GHOST opening program, account count or length.');
  }
  const data = unhex(handed.data);
  // An opening has no payouts. It sets phase zero and carries four zero result fields.
  if (data.length <= SPR_START || data[0] !== 24 || data[33] !== 0 || data.subarray(PROOF_START - 128, PROOF_START).some(Boolean)
      || !data.subarray(PROOF_START, SPR_START).some(Boolean)) throw new RangeError('Invalid GHOST opening header or empty proof.');
  const view = new DataView(data.buffer, data.byteOffset, data.byteLength);
  const firstSlot = view.getBigUint64(34, true);
  const lastSlot = view.getBigUint64(42, true);
  if (lastSlot < firstSlot || lastSlot - firstSlot > 32n) throw new RangeError('Invalid opening slot window.');

  // The host emits exactly two inline ciphertexts, no public transfers,
  // optional hashes or messages. An empty address table excludes indirect tags.
  const tx = data.subarray(SPR_START);
  const parsed = readTransact(Uint8Array.of(InstructionTag.ringTransact, ...tx), []);
  // The fixed tail is a five-byte circuit id, a 192-byte proof, two
  // nullifiers with their tree indexes, and one four-byte root context.
  const tailBytes = 5 + 192 + 1 + 2 * 33 + 1 + 4;
  const tail = tx.subarray(-tailBytes);
  const outputBytes = parsed?.outputs.reduce((sum, o) => sum + 68 + (o.data?.length ?? 0), 0) ?? 0;
  if (!parsed || tx.length !== 61 + outputBytes + 1 + 32 + tailBytes ||
      view.getBigUint64(SPR_START, true) !== 1_900_000_000n || tx[57] !== 0 || tx[58] !== 0 || tx[59] !== 0 || parsed.outputs.length !== 2 ||
      parsed.outputs.some((o) => !o.data?.length) || parsed.messages.length !== 0 ||
      ![1, 0, 2, 4, 3].every((v, i) => tail[i] === v) || !tail.subarray(5, 197).some(Boolean) ||
      parsed.nullifiers.length !== 2 || parsed.nullifiers.some((n) => !n.some(Boolean)) ||
      tx.at(-39) !== 0 || tx.at(-6) !== 0 || tx.at(-5) !== 1) {
    throw new RangeError('Unexpected SPR opening transfer.');
  }
  const tree = getTreeAddress(POOL_TREE);
  const [ring, spent] = await Promise.all([ringAuthAddress(program), nullifierPdaAccounts(tree, parsed.nullifiers)]);
  const accounts: AccountMeta[] = [
    { address: market, role: AccountRole.WRITABLE },
    { address: creator, role: AccountRole.WRITABLE_SIGNER },
    { address: tree, role: AccountRole.WRITABLE },
    { address: SHIELDED_POOL_PROGRAM_ID, role: AccountRole.READONLY },
    { address: SYSTEM_PROGRAM, role: AccountRole.READONLY },
    { address: ring, role: AccountRole.READONLY },
    { address: tree, role: AccountRole.WRITABLE },
    ...spent,
    { address: market, role: AccountRole.READONLY },
  ];
  // Only the market and tree intentionally occur twice. The market signs inside CPI.
  if (new Set([program, ...accounts.map((a) => a.address)]).size !== 9) throw new RangeError('Aliased opening accounts.');
  for (const [i, expected] of accounts.entries()) {
    const actual = handed.accounts[i];
    const writable = expected.role === AccountRole.WRITABLE || expected.role === AccountRole.WRITABLE_SIGNER;
    if (!actual || actual.key !== hex(expected.address) || actual.signer !== (i === 1) || actual.writable !== writable) {
      throw new RangeError('Opening account or permission mismatch.');
    }
  }
  return { instruction: { programAddress: program, accounts, data }, firstSlot, lastSlot };
}

/** What a transaction of this file offers for a compute unit, in millionths of a lamport, if nothing else is said. */
export const DEFAULT_MICRO_LAMPORTS_PER_UNIT = 1_000;

/** What a transaction is made from, besides its instruction. */
export interface Envelope {
  /** The wallet that signs and pays. */
  readonly payer: Address;
  /** A recent blockhash of the ledger, and the last block height it is good for. */
  readonly lifetime: Lifetime;
  /** The compute units the transaction asks for: one of `COMPUTE_UNITS`. */
  readonly computeUnits: number;
  /** What it offers for a compute unit, in millionths of a lamport. */
  readonly microLamportsPerUnit?: number;
}

/**
 * One transaction of version 1 with one instruction, not yet signed. Version
 * 1 names the compute units and the priority fee in the message itself: the
 * transaction holds no instruction for the compute budget.
 */
export function ghostTransaction(instruction: Instruction, envelope: Envelope): Transaction {
  const signers = (instruction.accounts ?? []).filter((a) => a.role === AccountRole.WRITABLE_SIGNER || a.role === AccountRole.READONLY_SIGNER);
  if (signers.some((a) => a.address !== envelope.payer)) throw new RangeError('one wallet signs a transaction of the engine, and it pays');
  return composeV1({
    feePayer: envelope.payer,
    lifetime: envelope.lifetime,
    instructions: [instruction],
    computeUnitLimit: envelope.computeUnits,
    priorityFeeLamports: priorityFeeFor(envelope.microLamportsPerUnit ?? DEFAULT_MICRO_LAMPORTS_PER_UNIT, envelope.computeUnits),
  });
}
