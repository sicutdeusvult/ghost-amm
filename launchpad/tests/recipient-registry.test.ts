import { beforeAll, describe, expect, it, vi } from 'vitest';
import { type Address, address, getAddressEncoder, getProgramDerivedAddress } from '@solana/kit';
import { LocalShieldedKeys, MergeEncryptionScheme, SOL_MINT, ShieldedKeypair, Wallet } from '@heliuslabs/spr';
import { ShieldedAddress } from '@heliuslabs/spr/keypair';
import { USER_REGISTRY_PROGRAM_ID } from '../shared/src/constants.js';
import { buildGhostLeg, depositTransaction, transferTransaction, type RingsContext } from '../shared/src/privacy.js';
import { registeredRecipient, selfDepositRecipient } from '../shared/src/recipient-registry.js';
import { setup } from './helpers.js';

// Real SDK record decoding and address derivation with in-memory account reads.
// No private key leaves the fixture. No network, signer, or prover is needed.
let tree: Awaited<ReturnType<typeof setup>>;
beforeAll(async () => { tree = await setup(); });

async function fixture() {
  const pair = ShieldedKeypair.generate();
  const local = pair.shieldedAddress();
  const owner = local.solanaAddress();
  const other = ShieldedKeypair.generate().shieldedAddress();
  const program: Address = address(USER_REGISTRY_PROGRAM_ID);
  const bytes = getAddressEncoder().encode(owner);
  const [pda, bump] = await getProgramDerivedAddress({
    programAddress: program,
    seeds: [new TextEncoder().encode('zolana/registry/v0'), bytes],
  });
  const record = (keys = local) => ({
    owner: program, lamports: 1n,
    data: Uint8Array.of(1, ...bytes, bump, ...keys.nullifierPublicKey, ...keys.viewingPublicKey.toBytes(), MergeEncryptionScheme.Disabled),
  });
  const getAccount = vi.fn(async (target: Address) => target === pda ? record() : undefined);
  const proveTransact = vi.fn(() => { throw Error('unexpected prover'); });
  const getLatestBlockhash = vi.fn(async () => ({blockhash:'11111111111111111111111111111111', lastValidBlockHeight: 100n}));
  const rpc = { ...tree, getAccount, getLatestBlockhash, proveTransact };
  const ctx = {
    client: rpc, owner, wallet: new Wallet({identity:local}), shielded:local,
    keys: LocalShieldedKeys.fromKeypair(pair), keypair:pair,
  } as unknown as RingsContext;
  const stale = ShieldedAddress.fromPublicKeys(local.signingPublicKey, local.nullifierPublicKey, other.viewingPublicKey);
  const altered = ShieldedAddress.fromPublicKeys(local.signingPublicKey, other.nullifierPublicKey, local.viewingPublicKey);
  return { ctx, local, owner, other, rpc, pda, record, stale, altered };
}

describe('Default ring recipient checks', () => {
  it('re-reads the registry for each saved address and refuses to substitute rotated keys', async () => {
    const {rpc, owner, local, pda, record, stale} = await fixture();
    const saved = ShieldedAddress.fromBytes(local.toBytes());
    const checked = await registeredRecipient(rpc, owner, saved);
    expect(checked.toBytes()).toEqual(saved.toBytes());
    expect(checked).not.toBe(saved);
    rpc.getAccount.mockResolvedValueOnce(record(stale));
    await expect(registeredRecipient(rpc, owner, saved)).rejects.toMatchObject({code:'RECIPIENT_VIEWING_MISMATCH'});
    expect(rpc.getAccount.mock.calls.map(([target]) => target)).toEqual([pda,pda]);
  });

  it('binds the expected owner independently of the supplied signing identity', async () => {
    const {rpc, owner, other, local} = await fixture();
    const program = ShieldedAddress.forPda({ pda:owner, viewingPublicKey:local.viewingPublicKey, nullifierPublicKey:local.nullifierPublicKey });
    for (const supplied of [other, program]) {
      await expect(registeredRecipient(rpc, owner, supplied)).rejects.toMatchObject({code:'RECIPIENT_OWNER_MISMATCH'});
    }
    expect(rpc.getAccount).not.toHaveBeenCalled();
  });

  it('checks a preconfigured Ghost counterparty before selecting notes or requesting a proof', async () => {
    const {ctx, rpc, owner, local, stale, altered} = await fixture();
    const leg = (recipient: ShieldedAddress) => buildGhostLeg(ctx, {
      recipient, recipientOwner:owner, feePayer:owner, asset:SOL_MINT, amount:1n,
    });
    await expect(leg(stale)).rejects.toMatchObject({code:'RECIPIENT_VIEWING_MISMATCH'});
    await expect(leg(altered)).rejects.toMatchObject({code:'RECIPIENT_NULLIFIER_MISMATCH'});
    rpc.getAccount.mockResolvedValueOnce(undefined);
    await expect(leg(local)).rejects.toMatchObject({code:'RECIPIENT_NOT_REGISTERED'});
    // A current recipient reaches the independent balance check in this empty fixture.
    await expect(leg(local)).rejects.toMatchObject({code:'INSUFFICIENT_PRIVATE_BALANCE'});
    expect(rpc.proveTransact).not.toHaveBeenCalled();
  });

  it('keeps ordinary transfers on the SDK registered-owner path', async () => {
    const {ctx, rpc, local, owner} = await fixture();
    const send = (recipient: Address) => transferTransaction(ctx, {recipient, amount:1n, asset:SOL_MINT});
    await expect(send(local as unknown as Address)).rejects.toMatchObject({code:'RECIPIENT_OWNER_MISMATCH'});
    rpc.getAccount.mockResolvedValueOnce(undefined);
    await expect(send(owner)).rejects.toMatchObject({
      code: 'WALLET_BUILD_TRANSFER',
      cause: { code: 'WALLET_CREATE_TRANSFER', cause: { code: 'WALLET_RECIPIENT_NOT_REGISTERED' } },
    });
    expect(rpc.getAccount).toHaveBeenCalledOnce();
    expect(rpc.proveTransact).not.toHaveBeenCalled();
  });

  it('rejects malformed, wrong-owner, wrong-program and wrong-bump records for self deposits', async () => {
    const {ctx,rpc,record,other} = await fixture();
    const wrongOwner = record();
    wrongOwner.data.set(getAddressEncoder().encode(other.solanaAddress()),1);
    const wrongBump = record();
    wrongBump.data[33] = wrongBump.data[33]! ^ 1;
    for (const account of [wrongOwner, wrongBump, {...record(),owner:other.solanaAddress()}, {...record(),data:Uint8Array.of(1)}]) {
      rpc.getAccount.mockResolvedValueOnce(account);
      await expect(selfDepositRecipient(ctx)).rejects.toMatchObject({code:'RECIPIENT_REGISTRY_UNAVAILABLE'});
    }
  });

  it('allows a first deposit only to the independently derived identity and only on a successful read', async () => {
    const {ctx,rpc,owner,local,stale,altered,other} = await fixture();
    const deposit = () => depositTransaction(ctx, {amount:1n, asset:SOL_MINT});
    rpc.getAccount.mockResolvedValueOnce(undefined);
    const tx = await deposit();
    expect(tx.signatures[owner]).toBeNull();
    expect((await deposit()).signatures[owner]).toBeNull();
    rpc.getAccount.mockRejectedValueOnce(Error('unavailable'));
    await expect(deposit()).rejects.toMatchObject({code:'RECIPIENT_REGISTRY_UNAVAILABLE'});
    for (const shielded of [stale, altered, other]) {
      await expect(selfDepositRecipient({...ctx, shielded})).rejects.toThrow();
    }
    await expect(selfDepositRecipient({...ctx, owner:other.solanaAddress()})).rejects.toMatchObject({code:'RECIPIENT_OWNER_MISMATCH'});
    await expect(selfDepositRecipient({...ctx, wallet:new Wallet({identity:stale})})).rejects.toThrow();
    expect(ctx.wallet.identity.toBytes()).toEqual(local.toBytes());
    expect(rpc.getLatestBlockhash).toHaveBeenCalledTimes(2);
  });

  it('accepts a matching local identity without a built-in signer and refuses a substituted key provider', async () => {
    const {ctx, rpc, local} = await fixture();
    const external = {...ctx, keypair:undefined};
    rpc.getAccount.mockResolvedValueOnce(undefined);
    expect((await selfDepositRecipient(external)).toBytes()).toEqual(local.toBytes());
    const changed = await fixture();
    await expect(selfDepositRecipient({...external, keys:changed.ctx.keys})).rejects.toMatchObject({code:'RECIPIENT_OWNER_MISMATCH'});
    expect(rpc.getAccount).toHaveBeenCalledOnce();
  });

  it('fails closed on a counterparty lookup error, including an empty system account', async () => {
    const {rpc, local, owner} = await fixture();
    rpc.getAccount.mockRejectedValueOnce(Error('connection interrupted'));
    await expect(registeredRecipient(rpc, owner, local)).rejects.toMatchObject({code:'RECIPIENT_REGISTRY_UNAVAILABLE'});
    // The SDK treats donated lamports at the PDA as an absent registration.
    rpc.getAccount.mockResolvedValueOnce({owner:SOL_MINT, data:new Uint8Array(), lamports:1n});
    await expect(registeredRecipient(rpc, owner, local)).rejects.toMatchObject({code:'RECIPIENT_NOT_REGISTERED'});
  });

  it('refuses private deposits when a registration exists but differs from the wallet', async () => {
    const {ctx,rpc,record,stale,altered} = await fixture();
    for (const identity of [stale,altered]) {
      rpc.getAccount.mockResolvedValueOnce(record(identity));
      await expect(depositTransaction(ctx, {amount:1n, asset:SOL_MINT})).rejects.toThrow();
    }
    expect(rpc.getLatestBlockhash).not.toHaveBeenCalled();
  });
});
