// Local RPC fixtures. No wallet access and no transaction submission.
import assert from 'node:assert/strict';
import { execFile } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { resolve } from 'node:path';
import test from 'node:test';
import { promisify } from 'node:util';
import {
    Format, PROGRAM_METADATA_PROGRAM_ADDRESS, findCanonicalPda, getMetadataEncoder, packDirectData,
} from '@solana-program/program-metadata';

const run = promisify(execFile);
const tool = resolve(import.meta.dirname, 'ring_metadata.mjs');
const program = 'DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp';
const genesis = '5eykt4UsFv8P8NJdTREpY1vzqKqZKvdpKuc147dw2N9d';

for (const seed of ['security', 'idl']) {
    test(seed + ' finalized comparison and failure guards', async t => {
        const [pda] = await findCanonicalPda({ seed, program });
        const content = readFileSync(resolve(import.meta.dirname, '../../deployments/mainnet/metadata', seed + '.json'), 'utf8');
        const packed = packDirectData({ content });
        const encode = overrides => Buffer.from(getMetadataEncoder().encode({
            ...packed, dataLength: packed.data.length, program, seed, authority: null,
            canonical: true, mutable: true, format: Format.Json, ...overrides,
        })).toString('base64');
        let data = encode({});
        let chain = genesis;
        const server = createServer(async (req, res) => {
            let body = '';
            for await (const chunk of req) body += chunk;
            const { id, method, params } = JSON.parse(body);
            assert.ok(['getGenesisHash', 'getAccountInfo'].includes(method));
            if (method === 'getAccountInfo') {
                assert.equal(params[0], pda);
                assert.equal(params[1].commitment ?? 'finalized', 'finalized');
            }
            const result = method === 'getGenesisHash' ? chain : {
                context: { slot: 1 },
                value: data && { data: [data, 'base64'], owner: PROGRAM_METADATA_PROGRAM_ADDRESS,
                    executable: false, lamports: 1, rentEpoch: 0, space: Buffer.from(data, 'base64').length },
            };
            res.writeHead(200, { 'Content-Type': 'application/json' });
            res.end(JSON.stringify({ jsonrpc: '2.0', id, result }));
        });
        await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
        t.after(() => { server.closeAllConnections(); server.close() });
        const invoke = (...args) => run(process.execPath, [tool, ...args], {
            timeout: 10000, env: { GHOST_RPC_URL: 'http://127.0.0.1:' + server.address().port },
        });
        assert.match((await invoke('check', seed)).stdout, /matches the local file/);
        data = encode({ canonical: false });
        await assert.rejects(invoke('plan', seed), /No overwrite attempted/);
        data = Buffer.of(1).toString('base64');
        await assert.rejects(invoke('plan', seed), /buffer already present/);
        data = null;
        await assert.rejects(invoke('check', seed), /absent/);
        chain = '11111111111111111111111111111111';
        await assert.rejects(invoke('check', seed), /mainnet-beta/);
        await assert.rejects(invoke('publish', seed, '--confirm', 'unreviewed'), /Digest mismatch/);
    });
}
