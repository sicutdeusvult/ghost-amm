/**
 * The mint of a launch, and the pool's own account for its token.
 *
 * The GHOST program creates a market only for a mint that is exactly what a
 * launch needs: of the first token program, six decimals, the whole supply
 * minted, nobody able to freeze an account, and its creator still able to
 * mint. The program takes that ability away in the instruction that creates
 * the market: from then on the supply is final.
 *
 * And the shielded pool takes a token in only once it holds an account of
 * its own for that token, which the pool calls an SPL interface. It is
 * created once for each mint, by an instruction of the pool. Whether just
 * anybody may send that instruction is a switch in the pool's
 * configuration; where it is off, only the pool's own authority can.
 *
 * This file builds both, as instructions for one transaction that the
 * creator alone signs: the mint is an account at an address made from her
 * own address and a seed, so that no second key has to sign for it.
 */
import { type Address, type Instruction, address, getAddressDecoder } from '@solana/kit';
import { getProtocolConfigAddress, getSplAssetRegistryAddress, getSplAssetVaultAddress } from '@heliuslabs/spr/addresses';
import { getCreateSplInterfaceInstructionAsync } from '@heliuslabs/spr/instructions';
import { SHIELDED_POOL_PROGRAM_ID, decodeProtocolConfig, decodeSplAssetRegistry } from '@heliuslabs/spr/interface';
import {
  createAssociatedTokenAccountIdempotentInstruction, createInitializeMint2Instruction, createMintToInstruction, getAssociatedTokenAddressSync,
} from '@solana/spl-token';
import { PublicKey, SystemProgram } from '@solana/web3.js';
import { fromLegacyInstructions } from '../tx.js';
import { TOKEN_PROGRAM } from './instructions.js';
import { SUPPLY } from './profile.js';

/** The bytes of a mint of the first token program. */
export const MINT_BYTES = 82;
/** The decimals of every market's token: a thousand million tokens are the whole supply. */
export const MINT_DECIMALS = 6;
/** The characters of a mint's seed: as many as the system program takes. */
export const MINT_SEED_LENGTH = 32;

/** The address of a launch's mint: made from its creator's address and a seed, for the token program. */
export async function launchMintAddress(creator: Address, seed: string): Promise<Address> {
  if (!/^[0-9a-z]{1,32}$/.test(seed)) throw new RangeError('a seed is 1 to 32 digits and small letters');
  return address((await PublicKey.createWithSeed(new PublicKey(creator), seed, new PublicKey(TOKEN_PROGRAM))).toBase58());
}

/** A launch's mint, as instructions. */
export interface LaunchMint {
  readonly mint: Address;
  /** The creator's own token account for the mint, which holds the whole supply until she deposits it. */
  readonly tokenAccount: Address;
  /**
   * Four instructions, in this order: the account of the mint, the mint
   * itself, the creator's token account for it, and the whole supply minted
   * into that account. The creator signs and pays; nobody else signs.
   */
  readonly instructions: readonly Instruction[];
}

/**
 * The instructions that make the mint of a launch. `rent` is what an account
 * of `MINT_BYTES` bytes must hold to stay, in lamports, as the ledger says.
 * After them the mint is what `readLaunchMint` calls ready for its creator.
 */
export async function launchMintInstructions(creator: Address, seed: string, rent: bigint): Promise<LaunchMint> {
  if (rent <= 0n || rent > 10_000_000_000n) throw new RangeError('the rent of a mint is an amount');
  const mint = await launchMintAddress(creator, seed);
  const [owner, mintKey, program] = [new PublicKey(creator), new PublicKey(mint), new PublicKey(TOKEN_PROGRAM)];
  const tokenAccount = getAssociatedTokenAddressSync(mintKey, owner, false, program);
  const instructions = fromLegacyInstructions([
    SystemProgram.createAccountWithSeed({ fromPubkey: owner, newAccountPubkey: mintKey, basePubkey: owner, seed, lamports: Number(rent), space: MINT_BYTES, programId: program }),
    // No freeze authority: the program refuses a mint whose accounts somebody could freeze.
    createInitializeMint2Instruction(mintKey, MINT_DECIMALS, owner, null, program),
    createAssociatedTokenAccountIdempotentInstruction(owner, tokenAccount, owner, mintKey, program),
    createMintToInstruction(mintKey, tokenAccount, owner, SUPPLY, [], program),
  ]);
  return { mint, tokenAccount: address(tokenAccount.toBase58()), instructions };
}

/** What a mint is for a launch: ready, with who may still mint, or why it is not. */
export type LaunchMintState =
  | { readonly ready: true; readonly authority: Address | null }
  | { readonly ready: false; readonly why: 'not_a_mint' | 'not_initialized' | 'decimals' | 'supply' | 'can_freeze' };

/**
 * A mint's account, read as the GHOST program reads it before it creates a
 * market. `authority` is who may still mint: the creator, before the market
 * is created; nobody, after.
 */
export function readLaunchMint(data: Uint8Array): LaunchMintState {
  if (data.length !== MINT_BYTES) return { ready: false, why: 'not_a_mint' };
  const view = new DataView(data.buffer, data.byteOffset, data.byteLength);
  if (data[45] !== 1) return { ready: false, why: 'not_initialized' };
  if (data[44] !== MINT_DECIMALS) return { ready: false, why: 'decimals' };
  if (view.getBigUint64(36, true) !== SUPPLY) return { ready: false, why: 'supply' };
  if (view.getUint32(46, true) !== 0) return { ready: false, why: 'can_freeze' };
  const may = view.getUint32(0, true);
  if (may !== 0 && may !== 1) return { ready: false, why: 'not_a_mint' };
  return { ready: true, authority: may === 1 ? getAddressDecoder().decode(data.subarray(4, 36)) : null };
}

/** The shielded pool's program. */
export const POOL: Address = SHIELDED_POOL_PROGRAM_ID;

/**
 * The account in which the pool keeps the number it gave a token when it took the token in. A note names its token
 * by that number to whoever reads it, and the pool's SDK resolves the number through this record.
 */
export async function poolNumberAddress(mint: Address): Promise<Address> {
  return getSplAssetRegistryAddress(mint);
}

/**
 * The pool's number for a token, read from the account at `poolNumberAddress(mint)`: `null` where the bytes are no
 * such record, or a record of another mint. The pool numbers SOL 1 and its tokens from 2. Only the pool's program
 * can put an account at that address, so the bytes are the pool's own.
 */
export function readPoolNumber(data: Uint8Array, mint: Address): bigint | null {
  try {
    const record = decodeSplAssetRegistry(data);
    return record.mint === mint && record.assetId >= 2n ? record.assetId : null;
  } catch {
    return null;
  }
}

/** The pool's own account for a token: where the pool keeps what was deposited of it. */
export async function poolAccountAddress(mint: Address): Promise<Address> {
  return getSplAssetVaultAddress(mint);
}

/** The account of the pool's configuration, which says who may create the pool's account for a token. */
export async function poolConfigAddress(): Promise<Address> {
  return getProtocolConfigAddress();
}

/**
 * Whether the pool lets anybody create its account for a token, read from
 * the account of the pool's configuration. Where it does not, only the
 * pool's own authority can, and a token nobody has brought to the pool yet
 * cannot be launched.
 */
export function anybodyMayAddATokenToThePool(poolConfig: Uint8Array): boolean {
  return decodeProtocolConfig(poolConfig).splInterfaceCreationIsPermissionless === true;
}

/**
 * The instruction of the pool that creates its account for a token. `payer`
 * signs and pays what the two accounts it creates must hold. It fails where
 * the pool already has the account, and where the pool does not let anybody
 * create one.
 */
export async function poolAccountInstruction(payer: Address, mint: Address): Promise<Instruction> {
  const made = await getCreateSplInterfaceInstructionAsync({ authority: payer, mint, tokenProgram: TOKEN_PROGRAM });
  // The pool's SDK may hand out a signer for the payer. An instruction of this file names addresses only.
  return { programAddress: made.programAddress, accounts: (made.accounts ?? []).map((a) => ({ address: a.address, role: a.role })), data: new Uint8Array(made.data ?? new Uint8Array()) };
}
