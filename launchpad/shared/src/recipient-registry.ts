/**
 * The SDK resolves plain Solana addresses but takes explicit ShieldedAddress
 * values as supplied. Bind these to the intended default-ring account before
 * building outputs. Custom-ring PDAs have their own rules and never enter here.
 */
import type { Address } from '@solana/kit';
import { ShieldedAddress, ShieldedKeypair } from '@heliuslabs/spr/keypair';
import type { SprClient } from '@heliuslabs/spr/client';
import { resolveRegisteredAddress } from '@heliuslabs/spr/wallet';
import type { RingsContext } from './privacy.js';

type Registry = Pick<SprClient, 'getAccount'>;
const messages = {
  RECIPIENT_OWNER_MISMATCH: 'The private recipient does not belong to the intended wallet. Check the recipient before continuing.',
  RECIPIENT_NOT_REGISTERED: 'The recipient has no current private wallet registration.',
  RECIPIENT_NULLIFIER_MISMATCH: 'The private recipient has a different identity from its registration. Verify the address before continuing.',
  RECIPIENT_VIEWING_MISMATCH: 'The private viewing key differs from the current registration. Refresh the recipient before continuing.',
  RECIPIENT_REGISTRY_UNAVAILABLE: 'The private recipient registration could not be verified. Retry when the registry is available.',
} as const;

export class RecipientRegistryError extends Error {
  constructor(readonly code: keyof typeof messages) {
    super(messages[code]);
    this.name = 'RecipientRegistryError';
  }
}

function same(a: Uint8Array, b: Uint8Array): boolean {
  return a.length === b.length && a.every((byte, i) => byte === b[i]);
}

function match(expected: ShieldedAddress, supplied: ShieldedAddress): void {
  if (!expected.signingPublicKey.equals(supplied.signingPublicKey)) throw new RecipientRegistryError('RECIPIENT_OWNER_MISMATCH');
  if (!same(expected.nullifierPublicKey, supplied.nullifierPublicKey)) throw new RecipientRegistryError('RECIPIENT_NULLIFIER_MISMATCH');
  if (!same(expected.viewingPublicKey.toBytes(), supplied.viewingPublicKey.toBytes())) throw new RecipientRegistryError('RECIPIENT_VIEWING_MISMATCH');
}

async function current(rpc: Registry, owner: Address, supplied: ShieldedAddress): Promise<ShieldedAddress | undefined> {
  if (supplied.signingPublicKey.signatureType() !== 'ed25519' || supplied.solanaAddress() !== owner) {
    throw new RecipientRegistryError('RECIPIENT_OWNER_MISMATCH');
  }
  // No cache or fallback on errors. The SDK checks the program, record owner,
  // PDA bump and layout, then reconstructs an address from the registered keys.
  const registered = await resolveRegisteredAddress({ rpc, owner }).catch(() => {
    throw new RecipientRegistryError('RECIPIENT_REGISTRY_UNAVAILABLE');
  });
  if (!registered) return undefined;
  match(registered.address, supplied);
  return registered.address;
}

/** Never silently replace a saved counterparty with a different set of keys. */
export async function registeredRecipient(rpc: Registry, owner: Address, supplied: ShieldedAddress): Promise<ShieldedAddress> {
  const resolved = await current(rpc, owner, supplied);
  if (!resolved) throw new RecipientRegistryError('RECIPIENT_NOT_REGISTERED');
  return resolved;
}

/**
 * A first deposit can precede registration. Only the identity independently
 * derived from this wallet's own keys can receive that deposit. A record, if
 * present, still has to match. Never use this for counterparty payments.
 */
export async function selfDepositRecipient(ctx: Pick<RingsContext, 'client' | 'owner' | 'wallet' | 'shielded' | 'keys'>): Promise<ShieldedAddress> {
  const derived = ctx.keys instanceof ShieldedKeypair ? ctx.keys.shieldedAddress() : ctx.keys.address();
  const local = ShieldedAddress.fromBytes(derived.toBytes());
  match(local, ctx.wallet.identity);
  match(local, ctx.shielded);
  return (await current(ctx.client, ctx.owner, local)) ?? local;
}
