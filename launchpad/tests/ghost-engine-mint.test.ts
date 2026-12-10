/**
 * The mint of a launch and the pool's own account for a token, on paper:
 * the instructions byte for byte where the token program fixes them, and
 * every address and every reading held against what a run of the engine
 * starts with, where `GHOST_ENGINE_RUN` names one.
 */
import { getProtocolConfigAddress, getSplAssetCounterAddress, getSplAssetRegistryAddress } from '@heliuslabs/spr/addresses';
import { AccountRole, createKeyPairSignerFromPrivateKeyBytes, getAddressDecoder, getAddressEncoder } from '@solana/kit';
import { describe, expect, it } from 'vitest';
import { drawMintSeed } from '../shared/src/ghost-engine/draw.js';
import { SYSTEM_PROGRAM, TOKEN_PROGRAM } from '../shared/src/ghost-engine/instructions.js';
import {
  MINT_BYTES, anybodyMayAddATokenToThePool, launchMintAddress, launchMintInstructions, poolAccountAddress, poolAccountInstruction, poolConfigAddress, readLaunchMint,
} from '../shared/src/ghost-engine/mint.js';
import { SUPPLY } from '../shared/src/ghost-engine/profile.js';
import { openPool } from './ghost-engine-pool.js';
import { NO_RUN, RUN, hex, markets, roles, same, startingAccounts, unhex } from './ghost-engine-run.js';

const decode = getAddressDecoder();
const encode = getAddressEncoder();
const bytesOf = (address: string): Uint8Array => new Uint8Array(encode.encode(address as never));
const le = (n: bigint, bytes: number): number[] => Array.from({ length: bytes }, (_, i) => Number((n >> BigInt(8 * i)) & 0xffn));
const ASSOCIATED = 'ATokenGPvbdGVxr1b2hvZbsiqW5xWH25efTNsLJA8knL';
const RENT = 1_461_600n;

/** A mint as the token program lays it out: who may mint, the supply, the decimals, whether it is initialized, who may freeze. */
function mintBytes(of: { authority?: Uint8Array; supply?: bigint; decimals?: number; initialized?: boolean; freeze?: Uint8Array }): Uint8Array {
  const out = new Uint8Array(MINT_BYTES);
  if (of.authority) out.set([1, 0, 0, 0, ...of.authority], 0);
  out.set(le(of.supply ?? SUPPLY, 8), 36);
  out[44] = of.decimals ?? 6;
  out[45] = of.initialized === false ? 0 : 1;
  if (of.freeze) out.set([1, 0, 0, 0, ...of.freeze], 46);
  return out;
}

describe('the mint of a launch', () => {
  it('is four instructions its creator alone signs: the account, the mint, her token account, the whole supply', async () => {
    const creator = (await createKeyPairSignerFromPrivateKeyBytes(new Uint8Array(32).fill(21))).address;
    const seed = '0123456789abcdef0123456789abcdef';
    const made = await launchMintInstructions(creator, seed, RENT);
    expect(made.mint).toBe(await launchMintAddress(creator, seed));
    expect(made.instructions.map((i) => i.programAddress)).toEqual([SYSTEM_PROGRAM, TOKEN_PROGRAM, ASSOCIATED, TOKEN_PROGRAM]);
    const [account, mint, token, supply] = made.instructions;
    // The system program: create an account at an address made from a seed. The base, the seed, what it must hold, its size, its owner.
    expect(Array.from(account?.data ?? [])).toEqual([3, 0, 0, 0, ...bytesOf(creator), ...le(32n, 8), ...new TextEncoder().encode(seed), ...le(RENT, 8), ...le(BigInt(MINT_BYTES), 8), ...bytesOf(TOKEN_PROGRAM)]);
    expect(account?.accounts).toEqual([{ address: creator, role: AccountRole.WRITABLE_SIGNER }, { address: made.mint, role: AccountRole.WRITABLE }]);
    // The token program: a mint of six decimals that its creator may mint and nobody may freeze. As the engine's own run makes its mints.
    // The engine's run sends the same 35 bytes; what this library adds after them is the place of the key nobody has.
    expect(Array.from(mint?.data?.subarray(0, 35) ?? [])).toEqual([20, 6, ...bytesOf(creator), 0]);
    expect(Array.from(mint?.data?.subarray(35) ?? [1]).every((b) => b === 0)).toBe(true);
    expect(mint?.accounts).toEqual([{ address: made.mint, role: AccountRole.WRITABLE }]);
    // Her own token account for it, where there is none yet.
    expect(Array.from(token?.data ?? [])).toEqual([1]);
    expect(token?.accounts?.map((a) => a.address)).toEqual([creator, made.tokenAccount, creator, made.mint, SYSTEM_PROGRAM, TOKEN_PROGRAM]);
    // The whole supply, minted into it.
    expect(Array.from(supply?.data ?? [])).toEqual([7, ...le(SUPPLY, 8)]);
    expect(supply?.accounts).toEqual([{ address: made.mint, role: AccountRole.WRITABLE }, { address: made.tokenAccount, role: AccountRole.WRITABLE }, { address: creator, role: AccountRole.READONLY_SIGNER }]);
    // Nobody signs but the creator.
    const signers = new Set(made.instructions.flatMap((i) => (i.accounts ?? []).filter((a) => a.role === AccountRole.WRITABLE_SIGNER || a.role === AccountRole.READONLY_SIGNER).map((a) => a.address)));
    expect([...signers]).toEqual([creator]);
  });

  it('is another mint for another seed and for another creator, and a drawn seed is one the system program takes', async () => {
    const [a, b] = [(await createKeyPairSignerFromPrivateKeyBytes(new Uint8Array(32).fill(21))).address, (await createKeyPairSignerFromPrivateKeyBytes(new Uint8Array(32).fill(22))).address];
    const seeds = [drawMintSeed(), drawMintSeed()];
    for (const seed of seeds) expect(seed).toMatch(/^[0-9a-f]{32}$/);
    expect(seeds[0]).not.toBe(seeds[1]);
    const mints = new Set([await launchMintAddress(a, seeds[0] ?? ''), await launchMintAddress(a, seeds[1] ?? ''), await launchMintAddress(b, seeds[0] ?? '')]);
    expect(mints.size).toBe(3);
    await expect(launchMintAddress(a, 'A seed with spaces')).rejects.toThrow(RangeError);
    await expect(launchMintInstructions(a, seeds[0] ?? '', 0n)).rejects.toThrow(RangeError);
  });

  it('is read as the GHOST program reads it before it creates a market', () => {
    const creator = new Uint8Array(32).fill(9);
    expect(readLaunchMint(mintBytes({ authority: creator }))).toEqual({ ready: true, authority: decode.decode(creator) });
    // After the market is created nobody may mint: the supply is final.
    expect(readLaunchMint(mintBytes({}))).toEqual({ ready: true, authority: null });
    expect(readLaunchMint(mintBytes({ authority: creator, decimals: 9 }))).toEqual({ ready: false, why: 'decimals' });
    expect(readLaunchMint(mintBytes({ authority: creator, supply: SUPPLY - 1n }))).toEqual({ ready: false, why: 'supply' });
    expect(readLaunchMint(mintBytes({ authority: creator, supply: 0n }))).toEqual({ ready: false, why: 'supply' });
    expect(readLaunchMint(mintBytes({ authority: creator, freeze: creator }))).toEqual({ ready: false, why: 'can_freeze' });
    expect(readLaunchMint(mintBytes({ authority: creator, initialized: false }))).toEqual({ ready: false, why: 'not_initialized' });
    expect(readLaunchMint(new Uint8Array(165))).toEqual({ ready: false, why: 'not_a_mint' });
    expect(readLaunchMint(new Uint8Array(0))).toEqual({ ready: false, why: 'not_a_mint' });
  });
});

describe('the pool\'s own account for a token', () => {
  it('is created by one instruction of the pool: the accounts the pool reads, in its order, and one byte', async () => {
    const payer = (await createKeyPairSignerFromPrivateKeyBytes(new Uint8Array(32).fill(21))).address;
    const mint = await launchMintAddress(payer, 'a'.repeat(32));
    const made = await poolAccountInstruction(payer, mint);
    expect(made.programAddress).toBe('ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW');
    // Who pays and signs, the pool's configuration, the counter of its tokens, the token's entry, the mint, the
    // account itself, the system program, the token program.
    expect(made.accounts).toEqual([
      { address: payer, role: AccountRole.WRITABLE_SIGNER },
      { address: await getProtocolConfigAddress(), role: AccountRole.READONLY },
      { address: await getSplAssetCounterAddress(), role: AccountRole.WRITABLE },
      { address: await getSplAssetRegistryAddress(mint), role: AccountRole.WRITABLE },
      { address: mint, role: AccountRole.READONLY },
      { address: await poolAccountAddress(mint), role: AccountRole.WRITABLE },
      { address: SYSTEM_PROGRAM, role: AccountRole.READONLY },
      { address: TOKEN_PROGRAM, role: AccountRole.READONLY },
    ]);
    // The pool's number for this instruction, in the version of the pool the engine is built for, and nothing after it.
    expect(Array.from(made.data ?? [])).toEqual([7]);
    expect(await poolConfigAddress()).toBe(await getProtocolConfigAddress());
  });
});

describe.skipIf(!RUN)('a mint and the pool, against what a run of the engine starts with', () => {
  it('reads the three mints of the run as ready, with the run\'s creator still able to mint', () => {
    const start = startingAccounts();
    const creator = decode.decode(unhex(roles()['creator']?.solana ?? ''));
    const of = Object.values(markets());
    expect(of.length).toBe(3);
    for (const market of of) {
      const account = start.find((a) => same(a.address, market.mint));
      expect(account, hex(market.mint)).toBeDefined();
      expect(hex(account?.owner ?? new Uint8Array())).toBe(hex(bytesOf(TOKEN_PROGRAM)));
      expect(readLaunchMint(account?.data ?? new Uint8Array())).toEqual({ ready: true, authority: creator });
    }
  });

  it('finds the pool\'s account for each token of the run where the run has it', async () => {
    const start = startingAccounts();
    for (const market of Object.values(markets())) {
      const at = bytesOf(await poolAccountAddress(decode.decode(market.mint)));
      const account = start.find((a) => same(a.address, at));
      // A token account of that mint, where the run's own code put the pool's.
      expect(account?.data.length, hex(market.mint)).toBe(165);
      expect(hex(account?.data.subarray(0, 32) ?? new Uint8Array())).toBe(hex(market.mint));
    }
  });

  it('reads the pool\'s switch: off on the ledger the run starts with, on in a pool that lets anybody add a token, and nothing else is different', async () => {
    const start = startingAccounts();
    const at = bytesOf(await poolConfigAddress());
    const closed = start.find((a) => same(a.address, at));
    expect(closed).toBeDefined();
    expect(anybodyMayAddATokenToThePool(closed?.data ?? new Uint8Array())).toBe(false);
    const counterAt = bytesOf(await getSplAssetCounterAddress());
    const { config, nextNumber } = await openPool(start);
    expect(anybodyMayAddATokenToThePool(config.data)).toBe(true);
    const differ = Array.from(config.data, (b, i) => (b === closed?.data[i] ? -1 : i)).filter((i) => i >= 0);
    expect(differ).toEqual([163]);
    expect([hex(config.address), hex(config.owner), config.lamports]).toEqual([hex(closed?.address ?? at), hex(closed?.owner ?? at), closed?.lamports]);
    // The counter the pool numbers its tokens with is the run's own: where the pool's SDK looks for it, the pool's,
    // and past the three tokens the run starts with.
    const counter = start.find((a) => same(a.address, counterAt));
    expect([hex(counter?.owner ?? at), hex(counter?.data ?? at)]).toEqual([hex(closed?.owner ?? at), '06000000000000000500000000000000']);
    expect(nextNumber).toBe(5n);
  });
});

if (!RUN) describe('a mint and the pool, against what a run of the engine starts with', () => {
  it.skip(NO_RUN, () => {});
});
