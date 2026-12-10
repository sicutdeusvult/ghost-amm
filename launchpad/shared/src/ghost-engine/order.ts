/**
 * An order for a GHOST market, as a wallet makes one.
 *
 * A GHOST market has no order book anybody can read. An order is a note in
 * the shielded pool, owned by the market's address, which carries its terms:
 * the side, a limit price, the last slot it may be filled in, and the
 * shielded address to pay. The GHOST service reads the note with its viewing
 * key, fills it by the rules of the launch profile, and pays that address in
 * the same transaction. An order that is not filled by its last slot is paid
 * back to the address it names: the service does that by itself when it has
 * nothing else to do, and its maker can build that transaction too.
 *
 * This file builds the one kind of order a public wallet can make by itself:
 * a deposit. Its maker and its amount are public, like any deposit into the
 * pool; its limit, its last slot and the address it pays are not. The other
 * kind, an order paid from shielded notes, needs a proof of the pool and is
 * not built here.
 *
 * Nothing here signs or sends. What comes out is the data of an instruction
 * and what its maker has to keep.
 */

import { type Address, getAddressEncoder, getProgramDerivedAddress } from '@solana/kit';
// The SDK keeps three things this file needs among its internals: the codec of a deposit into a ring, the hash of
// bytes as the pool's circuits take it, and the nullifier key that is nobody's. The SDK is pinned to one version,
// and tests/ghost-engine-order.test.ts holds what this file builds against what a run of the engine sent.
import { ZERO_NULLIFIER_PK, encodeRingDepositInstructionData, hashBytes } from '@heliuslabs/spr/internal';
import { type Bytes32, ShieldedAddress, type ViewingKey, X25519PublicKey, bytes16, bytes32, poseidon } from '@heliuslabs/spr/keypair';
import { ownerUtxoHash } from '@heliuslabs/spr/transaction';
import type { Side } from './profile.js';

/**
 * The key of one deposit's body. It encrypts the body to the service, and its
 * public half travels with the deposit, so that the service can open the body
 * and whoever made the deposit can find it again.
 */
export type DepositKey = Pick<ViewingKey, 'publicKey' | 'encryptRingDeposit'>;

/**
 * Whoever can make the key of a deposit from 32 bytes that tell the deposit
 * from every other: a wallet's viewing key. A shielded keypair is one. A
 * wallet whose keys are derived from a signature, as a wallet extension's
 * are, answers with keys it derived beforehand (`flows.ts`).
 */
export interface DepositKeys {
  transactionViewingKey(context: Bytes32): DepositKey;
}

/** The 25 bytes of an order's terms. */
export const TERMS_BYTES = 25;
/** The 99 bytes of a shielded address. */
export const ADDRESS_BYTES = 99;
/** What an order note commits to begins with this number, so that it is the hash of an order and of nothing else. */
export const ORDER_DOMAIN = 0x47484f53544f5244n;
/** The seed of a market's address: a program address of GHOST for the market's mint. */
const MARKET_SEED = new TextEncoder().encode('ghost-v49-market');
/** The first byte of the GHOST program's deposit instruction, and the pool's own byte for a deposit into a ring. */
const GHOST_DEPOSIT = 2;
const POOL_RING_DEPOSIT = 18;

const U64 = (1n << 64n) - 1n;

/** The terms of an order. */
export interface OrderTerms {
  readonly side: Side;
  /**
   * The limit price, in lamports per base unit times a million million: the
   * most a buy pays, the least a sale takes. See `PRICE_UNIT`.
   */
  readonly limit: bigint;
  /** The last slot the order may be filled in. After it, its maker can have it paid back. */
  readonly lastSlot: bigint;
  /** A number that tells this order from another with the same terms. Drawn at random. */
  readonly nonce: bigint;
  /** The shielded address a fill, or a refund, is paid to. */
  readonly pay: ShieldedAddress;
}

/** A market's address in the pool, for whoever sends it something. */
export interface MarketAddress {
  /** The market's mint. */
  readonly mint: Uint8Array;
  /** The market's account: a program address of GHOST. */
  readonly account: Address;
  /** The shielded address that owns the market's notes. What is sent to it is encrypted to the service's viewing key. */
  readonly shielded: ShieldedAddress;
}

function fixed(n: bigint, bytes: number, littleEndian: boolean): Uint8Array {
  if (n < 0n || n >= 1n << BigInt(8 * bytes)) throw new RangeError('a number that does not fit');
  const out = new Uint8Array(bytes);
  let v = n;
  for (let i = 0; i < bytes; i++) {
    out[littleEndian ? i : bytes - 1 - i] = Number(v & 0xffn);
    v >>= 8n;
  }
  return out;
}
const element = (n: bigint): Uint8Array => fixed(n, 32, false);
const sideByte = (side: Side): number => (side === 'buy' ? 1 : 2);

/**
 * The address of the market of a mint, under a GHOST program, read by a
 * service. A market's nullifier key is a public constant, nobody's: only the
 * GHOST program can authorize spending a market's notes. `service` is the viewing key of the service that runs the
 * program's markets: 33 bytes. It is public, and it has to be the right one:
 * an order sent to another key is an order no service can read.
 */
export async function marketAddress(program: Address, mint: Address, service: Uint8Array): Promise<MarketAddress> {
  const encode = getAddressEncoder();
  const mintBytes = new Uint8Array(encode.encode(mint));
  const [account] = await getProgramDerivedAddress({ programAddress: program, seeds: [MARKET_SEED, mintBytes] });
  const shielded = ShieldedAddress.forPda({ pda: account, nullifierPublicKey: ZERO_NULLIFIER_PK, viewingPublicKey: X25519PublicKey.fromBytes(service) });
  return { mint: mintBytes, account, shielded };
}

/** The 25 bytes of the terms as an order note carries them: the side, then limit, last slot and nonce, little-endian. */
export function termsBytes(order: OrderTerms): Uint8Array {
  const out = new Uint8Array(TERMS_BYTES);
  out[0] = sideByte(order.side);
  out.set(fixed(order.limit, 8, true), 1);
  out.set(fixed(order.lastSlot, 8, true), 9);
  out.set(fixed(order.nonce, 8, true), 17);
  return out;
}

/** The terms read back from their 25 bytes, for an address to pay. `null` for bytes that are no terms. */
export function readTerms(bytes: Uint8Array, pay: ShieldedAddress): OrderTerms | null {
  if (bytes.length !== TERMS_BYTES || (bytes[0] !== 1 && bytes[0] !== 2)) return null;
  const n = (at: number): bigint => bytes.subarray(at, at + 8).reduceRight((v, b) => (v << 8n) | BigInt(b), 0n);
  return { side: bytes[0] === 1 ? 'buy' : 'sell', limit: n(1), lastSlot: n(9), nonce: n(17), pay };
}

/**
 * What an order note commits to: the terms and the address to pay, hashed as
 * the market's proof relation hashes them. The address counts with its two
 * halves, as the pool hashes a shielded address: its owner and its viewing key.
 */
export function orderHash(order: OrderTerms): Uint8Array {
  const address = poseidon([order.pay.ownerHash(), hashBytes(order.pay.viewingPublicKey.toBytes())]);
  return poseidon([element(ORDER_DOMAIN), element(BigInt(sideByte(order.side))), element(order.limit), element(order.lastSlot), element(order.nonce), address]);
}

/**
 * The body of a public order, which only the service can open: the blinding
 * its maker drew, the terms, and the address to pay.
 */
export function orderBody(blinding: Uint8Array, order: OrderTerms): Uint8Array {
  if (blinding.length !== 32) throw new RangeError('a blinding is 32 bytes');
  const out = new Uint8Array(32 + TERMS_BYTES + ADDRESS_BYTES);
  out.set(blinding, 0);
  out.set(termsBytes(order), 32);
  out.set(order.pay.toBytes(), 32 + TERMS_BYTES);
  return out;
}

/** What a public order is made from. */
export interface PublicOrder {
  readonly market: MarketAddress;
  readonly terms: OrderTerms;
  /** What the order holds: lamports. A public order is a buy; what it buys is paid to `terms.pay` as a shielded note. */
  readonly lamports: bigint;
  /** The blinding of the order note: 32 bytes, the first of them zero, drawn at random and used once. */
  readonly blinding: Uint8Array;
  /** Sixteen bytes drawn at random and used once. */
  readonly salt: Uint8Array;
  /** 32 bytes the note is found by. Drawn at random: nothing reads it. */
  readonly viewTag: Uint8Array;
}

/** A public order, built. */
export interface BuiltPublicOrder {
  /** The data of the GHOST program's deposit instruction. Its accounts are the pool's accounts for a deposit into a ring. */
  readonly data: Uint8Array;
  /** What the order note commits to. Its maker needs it to find the note, and to have the order paid back. */
  readonly orderHash: Uint8Array;
  /** The hidden owner of the note, as the deposit publishes it. */
  readonly ownerUtxoHash: Uint8Array;
}

/**
 * The data of the instruction that makes a public order. `maker` is the
 * viewing key of whoever makes it, or her shielded keypair: the body is
 * encrypted under a key of this deposit alone, which the maker derives from
 * her own viewing key and the order's hash, so she can open it again and
 * nobody else but the service can.
 */
export function publicOrder(maker: DepositKeys, order: PublicOrder): BuiltPublicOrder {
  if (order.terms.side !== 'buy') throw new RangeError('a public order is a buy: it holds lamports');
  if (order.lamports <= 0n || order.lamports > U64) throw new RangeError('an order holds an amount');
  if (order.blinding.length !== 32 || order.blinding[0] !== 0) throw new RangeError('a blinding is 32 bytes, the first of them zero');
  if (order.salt.length !== 16 || order.viewTag.length !== 32) throw new RangeError('a salt is 16 bytes and a view tag 32');
  const commitment = orderHash(order.terms);
  const commitment32 = bytes32(commitment);
  const owner = ownerUtxoHash(order.market.shielded.ownerHash(), bytes32(order.blinding));
  const key = maker.transactionViewingKey(commitment32);
  const salt = bytes16(order.salt);
  const ciphertext = key.encryptRingDeposit(order.market.shielded.viewingPublicKey, orderBody(order.blinding, order.terms), salt);
  const pool = encodeRingDepositInstructionData({
    assets: [{ kind: 'sol' }],
    deposits: [{ assetIndex: 0, viewTag: bytes32(order.viewTag), ownerUtxoHash: owner, amount: order.lamports, ringDataHash: commitment32, encrypted: { txViewingPublicKey: key.publicKey().toBytes(), salt, ciphertext } }],
  });
  const data = new Uint8Array(2 + pool.length);
  data[0] = GHOST_DEPOSIT;
  data[1] = POOL_RING_DEPOSIT;
  data.set(pool, 2);
  return { data, orderHash: commitment, ownerUtxoHash: owner };
}

/**
 * The ring of a GHOST program as a note carries it, and as a market's state
 * commits to it.
 */
export function ringElement(program: Address): Uint8Array {
  return hashBytes(new Uint8Array(getAddressEncoder().encode(program)));
}

/**
 * The note a deposit into the ring makes, from what the deposit publishes:
 * the asset (32 zero bytes for SOL, the mint for a token), the amount, what
 * its ring data commits to (32 zero bytes for none) and its hidden owner.
 * Anybody can compute it; nobody learns the owner from it.
 */
export function depositNoteHash(ring: Uint8Array, asset: Uint8Array, amount: bigint, ringDataHash: Uint8Array, owner: Uint8Array): Uint8Array {
  return poseidon([element(3n), element(0n), hashBytes(asset), element(amount), new Uint8Array(32), poseidon([ringDataHash, ring]), owner]);
}

/** The asset of SOL in a note: 32 zero bytes. */
export const SOL_ASSET: Uint8Array = new Uint8Array(32);

/**
 * The commitment of the note a public order makes: what the pool appends to
 * its tree for the order. Its maker makes it again from what she kept of the
 * order, the lamports, the terms and the blinding, and with it the tags the
 * service publishes what it pays the order under (`fate.ts`).
 */
export function publicOrderNote(program: Address, order: Pick<PublicOrder, 'market' | 'terms' | 'lamports' | 'blinding'>): Uint8Array {
  if (order.blinding.length !== 32 || order.blinding[0] !== 0) throw new RangeError('a blinding is 32 bytes, the first of them zero');
  if (order.lamports <= 0n || order.lamports > U64) throw new RangeError('an order holds an amount');
  return depositNoteHash(ringElement(program), SOL_ASSET, order.lamports, orderHash(order.terms), ownerUtxoHash(order.market.shielded.ownerHash(), bytes32(order.blinding)));
}

/** What a market is, for its proofs: its address, its mint, its ring, its fee, and the two owners its fees are paid to. */
export interface MarketConfig {
  readonly market: MarketAddress;
  /** The ring of the GHOST program: `ringElement(program)`. */
  readonly ring: Uint8Array;
  readonly bps: number;
  /** The owner hash of the creator's shielded address: where her share of the fees is paid. */
  readonly creatorOwnerHash: Uint8Array;
  /** The owner hash the program pays the platform's share to. A constant of the program. */
  readonly platformOwnerHash: Uint8Array;
}

const CONFIG_DOMAIN = 0x47484f53544d4b43n;
const STATE_DOMAIN = 0x47484f53544d4b53n;

/** The two halves of 32 bytes as the proofs take them: sixteen bytes each, little-endian. */
function limbs(bytes: Uint8Array): [Uint8Array, Uint8Array] {
  const half = (part: Uint8Array): Uint8Array => element(part.reduceRight((v, b) => (v << 8n) | BigInt(b), 0n));
  return [half(bytes.subarray(0, 16)), half(bytes.subarray(16, 32))];
}

/**
 * What a market's account holds before anything is deposited: the hash of a
 * state with nothing in it. Anybody who knows the config can name it.
 */
export function firstStateHash(config: MarketConfig): Uint8Array {
  const account = new Uint8Array(getAddressEncoder().encode(config.market.account));
  const configHash = poseidon([element(CONFIG_DOMAIN), ...limbs(account), ...limbs(config.market.mint), config.ring, element(BigInt(config.bps)), config.creatorOwnerHash, config.platformOwnerHash]);
  const nothing = element(0n);
  return poseidon([element(STATE_DOMAIN), configHash, nothing, nothing, nothing, nothing, nothing, nothing, nothing, nothing]);
}

/** What a market is created with. */
export interface MarketCreation {
  readonly config: MarketConfig;
  /**
   * The two notes its creator deposits for it, in this order: the whole
   * supply of the token, and one lamport. Each is `depositNoteHash` of what
   * she will deposit.
   */
  readonly notes: readonly [Uint8Array, Uint8Array];
  readonly name: string;
  readonly symbol: string;
  /** Where the token's description is. May be empty. */
  readonly link: string;
}

/**
 * The data of the instruction that creates a market. Its accounts: the
 * market, its creator (who signs and pays), the mint, the token program, the
 * system program. The fee cannot be changed afterwards, and neither can the
 * owner the creator's share is paid to.
 */
export function createMarketData(creation: MarketCreation): Uint8Array {
  const { config } = creation;
  if (![200, 300, 400].includes(config.bps)) throw new RangeError('a market is created with a fee of 2, 3 or 4 percent');
  const text = new TextEncoder();
  const [name, symbol, link] = [text.encode(creation.name), text.encode(creation.symbol), text.encode(creation.link)];
  if (name.length > 255 || symbol.length > 255 || link.length > 255) throw new RangeError('a name, a symbol and a link are 255 bytes at most');
  for (const part of [config.creatorOwnerHash, config.platformOwnerHash, creation.notes[0], creation.notes[1]]) if (part.length !== 32) throw new RangeError('32 bytes each');
  // The program takes every hash with its last byte first.
  const turned = (bytes: Uint8Array): Uint8Array => Uint8Array.from(bytes).reverse();
  const out = new Uint8Array(1 + 2 + 4 * 32 + 3 + name.length + symbol.length + link.length);
  let at = 0;
  const put = (bytes: Uint8Array): void => {
    out.set(bytes, at);
    at += bytes.length;
  };
  put(Uint8Array.of(4));
  put(fixed(BigInt(config.bps), 2, true));
  put(turned(config.creatorOwnerHash));
  put(turned(firstStateHash(config)));
  put(turned(creation.notes[0]));
  put(turned(creation.notes[1]));
  put(Uint8Array.of(name.length, symbol.length, link.length));
  put(name);
  put(symbol);
  put(link);
  return out;
}

/** One of the two notes a market is created for, as its creator deposits it. */
export interface CreationNote {
  /** The blinding of the note: 32 bytes, the first of them zero, drawn at random and used once. */
  readonly blinding: Uint8Array;
  /** 32 bytes drawn at random and used once: the key of this entry's body is derived from them. */
  readonly context: Uint8Array;
  /** Sixteen bytes drawn at random and used once. */
  readonly salt: Uint8Array;
  /** 32 bytes drawn at random: nothing reads them. */
  readonly viewTag: Uint8Array;
}

/**
 * The data of the instruction with which a creator deposits the two notes
 * her market is created for: the whole supply of the token, and one lamport.
 * The body of each is its blinding, for the service alone: with it the
 * service can prove the opening, and the creator never holds a key of the
 * market. `splInterfaceBump` is the bump of the pool's account for the
 * token, as the pool's address helpers give it.
 */
export function creationDeposit(creator: DepositKeys, market: MarketAddress, supply: bigint, splInterfaceBump: number, notes: readonly [CreationNote, CreationNote]): Uint8Array {
  const entry = (note: CreationNote, assetIndex: number, amountOf: bigint) => {
    if (note.blinding.length !== 32 || note.blinding[0] !== 0) throw new RangeError('a blinding is 32 bytes, the first of them zero');
    const key = creator.transactionViewingKey(bytes32(note.context));
    const salt = bytes16(note.salt);
    return {
      assetIndex,
      viewTag: bytes32(note.viewTag),
      ownerUtxoHash: ownerUtxoHash(market.shielded.ownerHash(), bytes32(note.blinding)),
      amount: amountOf,
      ringDataHash: bytes32(new Uint8Array(32)),
      encrypted: { txViewingPublicKey: key.publicKey().toBytes(), salt, ciphertext: key.encryptRingDeposit(market.shielded.viewingPublicKey, note.blinding, salt) },
    };
  };
  const pool = encodeRingDepositInstructionData({ assets: [{ kind: 'sol' }, { kind: 'spl', splInterfaceBump }], deposits: [entry(notes[0], 1, supply), entry(notes[1], 0, 1n)] });
  const data = new Uint8Array(2 + pool.length);
  data[0] = GHOST_DEPOSIT;
  data[1] = POOL_RING_DEPOSIT;
  data.set(pool, 2);
  return data;
}
