import {
  PROTOCOL_CONFIG_SIZE, StateDiscriminator, TREE_ACCOUNT_SIZE, TREE_FEES_OFFSET,
  defaultTreeFees, encodeTreeFeeSchedule,
} from '@heliuslabs/spr/interface';
import { describe, expect, it } from 'vitest';
import { SPP_DEFAULT_TREE } from '../shared/src/constants.js';
import { createRingsClient, readProtocolFacts } from '../shared/src/privacy.js';

describe('the selected tree fee schedule', () => {
  const config = new Uint8Array(PROTOCOL_CONFIG_SIZE);
  config[0] = StateDiscriminator.protocolConfig;
  const facts = (tree?: Uint8Array) => readProtocolFacts({
    tree: SPP_DEFAULT_TREE,
    getAccount: async (address: string) => {
      if (address !== SPP_DEFAULT_TREE) return { data: config };
      return tree === undefined ? null : { data: tree };
    },
  } as never);

  it.each([12_345n, 0n])('reports %s lamports from the actual schedule', async (feePerTree) => {
    const tree = new Uint8Array(TREE_ACCOUNT_SIZE);
    tree[0] = StateDiscriminator.treeAccount;
    tree.set(encodeTreeFeeSchedule({ ...defaultTreeFees(), feePerTree }), TREE_FEES_OFFSET);
    expect((await facts(tree)).treeFeeFieldLamports).toBe(feePerTree);
  });

  it('distinguishes missing and undecodable schedules from a known zero fee', async () => {
    expect((await facts()).treeFeeFieldLamports).toBeNull();
    expect((await facts(new Uint8Array(2))).treeFeeFieldLamports).toBeNull();
  });
});

describe('the app uses signed mainnet prover policies even behind a local proxy', () => {
  const relay = 'http://localhost:5173/api/tee-policy';
  const v2 = relay + '/tee-policy/v2/mainnet.json';
  const v1 = relay + '/tee-policy/mainnet.json';

  async function rejectedRequests(status: number) {
    const urls: string[] = [];
    const client = await createRingsClient({
      rpcUrl: 'http://localhost:5173/api/rpc',
      sprUrl: 'http://localhost:5173/api/spr',
      teePolicyRelay: relay + '/',
      fetch: async (input) => {
        urls.push(String(input));
        // No response contains a valid signed policy. No prover should be contacted.
        return new Response('{}', { status: String(input) === v2 ? status : 200 });
      },
    });
    await expect(client.attestProver()).rejects.toThrow('CLIENT_PROVER_TEE_ATTESTATION');
    return urls;
  }

  it.each([200, 400, 429, 503])('stops on an invalid or unavailable v2 policy (%i)', async (status) => {
    expect(await rejectedRequests(status)).toEqual([v2]);
  });

  it.each([403, 404])('tries signed v1 only when v2 is unpublished (%i)', async (status) => {
    expect(await rejectedRequests(status)).toEqual([v2, v1]);
  });
});
