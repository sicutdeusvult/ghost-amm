// GHOST mainnet. Canonical PMP creation only, one seed at a time.
// The CLI's --export ADDRESS uses a no-op signer. Only "publish" gets a keypair.
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { readFileSync, realpathSync } from 'node:fs';
import { isAbsolute, resolve, sep } from 'node:path';
import { setTimeout as sleep } from 'node:timers/promises';
import { createSolanaRpc, fetchEncodedAccount } from '@solana/kit';
import {
    AccountDiscriminator, DataSource, Encoding, Compression, Format, PROGRAM_METADATA_PROGRAM_ADDRESS,
    decodeMetadata, findCanonicalPda, getAccountSize, packDirectData, unpackDirectData,
} from '@solana-program/program-metadata';

const root = resolve(import.meta.dirname, '../..');
const program = 'DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp';
const authority = '4SzSXhgfpshaubUusMSNu6ePP7Ysmi9yDyeMN37vjgr7';
const endpoint = process.env.GHOST_RPC_URL || 'https://api.mainnet-beta.solana.com';
const [action, seed, ...rest] = process.argv.slice(2);
const publish = action === 'publish';

function stop(message) {
    console.error(message);
    process.exit(1);
}

function signerPath() {
    const path = process.env.GHOST_AUTHORITY_KEYPAIR;
    if (!path || !isAbsolute(path)) stop('Set GHOST_AUTHORITY_KEYPAIR to an absolute path outside the repository.');
    const file = realpathSync(path);
    if (file.startsWith(root + sep)) stop('Keep all keypairs outside the repository.');
    const signer = spawnSync('solana-keygen', ['pubkey', file], { encoding: 'utf8' });
    if (signer.status !== 0 || signer.stdout.trim() !== authority) stop('Cannot confirm upgrade authority using solana-keygen.');
    return file;
}

function runCli(content) {
    const options = publish ? ['--keypair', signerPath()] : ['--export', authority, '--export-encoding', 'instruction-list'];
    if (publish) {
        const args = ['tools/check_mainnet.py', '--authority', authority];
        if (seed === 'security') args.push('--require-reporting');
        const preflight = spawnSync('python3', args, { cwd: root, stdio: 'inherit' });
        if (preflight.status !== 0) stop('Deployment check failed. No metadata sent.');
    }
    // Keep RPC credentials out of argv and error output. Pass the exact reviewed bytes.
    const cli = resolve(import.meta.dirname, 'node_modules/@solana-program/program-metadata/bin/cli.cjs');
    const result = spawnSync(process.execPath, [
        '-e', 'process.argv.push("--rpc",process.env.GHOST_RPC_URL);require(process.argv[1])',
        cli, 'create', seed, program, '--text', content, '--format', 'json',
        '--compression', 'zlib', '--encoding', 'utf8', ...options,
    ], { env: { ...process.env, GHOST_RPC_URL: endpoint }, encoding: 'utf8' });
    if (result.status !== 0) {
        stop(publish
            ? 'Creation failed or was interrupted. Check the PDA and transaction history for partial writes before continuing.'
            : 'Could not export a creation plan. Check the RPC and the PMP CLI installation.');
    }
    if (!publish) process.stdout.write(result.stdout);
}

async function main() {
    if (!['security', 'idl'].includes(seed) || !['check', 'plan', 'publish'].includes(action) ||
        (publish ? rest.length !== 2 || rest[0] !== '--confirm' : rest.length !== 0)) {
        stop('Usage: node tools/pmp/ring_metadata.mjs <check|plan|publish> <security|idl> [--confirm SHA256]');
    }
    const bytes = readFileSync(resolve(root, 'deployments/mainnet/metadata', seed + '.json'));
    const content = new TextDecoder('utf-8', { fatal: true }).decode(bytes);
    if (!Buffer.from(content).equals(bytes)) stop('Expected plain UTF-8 metadata.');
    const json = JSON.parse(content);
    if (seed === 'idl' ? json.address !== program : json.name !== 'GHOST' || !json.contacts?.length) {
        stop('Unexpected metadata identity or missing contact.');
    }
    const digest = createHash('sha256').update(bytes).digest('hex');
    if (publish && rest[1] !== digest) stop('Digest mismatch. Review the current plan first.');
    const rpc = createSolanaRpc(endpoint);
    if (await rpc.getGenesisHash().send() !== '5eykt4UsFv8P8NJdTREpY1vzqKqZKvdpKuc147dw2N9d') stop('Expected Solana mainnet-beta.');
    const [address] = await findCanonicalPda({ program, seed });
    console.log(`GHOST ${seed}   ${address}\nSHA-256 ${digest}`);

    async function read(waiting = false) {
        const account = await fetchEncodedAccount(rpc, address, { commitment: 'finalized' });
        if (!account.exists) return false;
        // A multi-transaction upload can finalize its buffer before the initializer.
        if (account.data[0] === AccountDiscriminator.Buffer) {
            if (waiting) return false;
            stop('Upload buffer already present. Inspect its status before continuing.');
        }
        const m = decodeMetadata(account).data;
        if (account.programAddress !== PROGRAM_METADATA_PROGRAM_ADDRESS || account.executable ||
            m.discriminator !== AccountDiscriminator.Metadata || !m.canonical || m.program !== program ||
            m.seed !== seed || m.format !== Format.Json || m.dataSource !== DataSource.Direct ||
            m.encoding !== Encoding.Utf8 || m.compression !== Compression.Zlib ||
            m.dataLength !== m.data.length || unpackDirectData(m) !== content) {
            stop('Canonical account differs or is incomplete. Inspect it manually. No overwrite attempted.');
        }
        console.log('Finalized canonical metadata matches the local file.');
        return true;
    }

    if (await read()) return;
    if (action === 'check') stop('Canonical account absent at finalized commitment.');
    const compressed = packDirectData({ content }).data.length;
    const size = getAccountSize(compressed);
    const rent = await rpc.getMinimumBalanceForRentExemption(size).send();
    console.log(`${bytes.length} bytes, ${compressed} compressed, ${size} account bytes. Rent deposit ${rent} lamports plus transaction fees.`);
    if (!publish) console.log('Unsigned preview. No transactions will be sent.');
    runCli(content);
    if (!publish) return;
    console.log('Waiting for finalized readback. Do not retry publication while confirmation is pending.');
    for (let attempt = 0; attempt < 20; attempt++) {
        await sleep(2500);
        if (await read(true)) return;
    }
    stop('Readback not confirmed. Inspect finalized status with check before taking further action.');
}

// Never pass through provider exception strings or logs containing local keypair paths.
main().catch(() => stop('Unable to complete checks. Inspect the local files, RPC and canonical account. After any send, check finalized state.'));
