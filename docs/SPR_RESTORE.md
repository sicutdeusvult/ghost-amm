# Restore the SPR 0.10.0 test prover

The [V68A engine gate](../gates/engine/ghost-atomic-cpi-v68a-ledger-by-names.sh) pins a specific shielded pool and four gnark proving keys. The six public files below let a local client use those same inputs. They contain no wallet or transaction signing material. Keep them outside Git.

## Recover or check the files

Use Python 3 on an isolated Linux x86-64 machine. From the repository root, choose a dedicated sibling directory on a filesystem that supports hard links. Allow 176,673,030 bytes for the six files.

```bash
python3 -B tools/restore_spr.py --fetch ../prover-010
python3 -B tools/restore_spr.py --check ../prover-010
```

Only `--fetch` accesses the network. The [restore tool](../tools/restore_spr.py) accepts fixed HTTPS sources and verifies length and SHA-256 before making each file available. It leaves existing files intact. If a check fails, inspect the discrepancy or retry with a new directory. Running without a mode performs the offline check. Neither mode starts a process from the download.

| Output | Source | Bytes |
| --- | --- | ---: |
| `prover` | [Helius CLI v0.10.0, Linux x64](https://github.com/helius-labs/privacy-rings/releases/tag/cli-v0.10.0) | 33,894,524 |
| `spp.so` | [Shielded pool v1.0.0](https://github.com/helius-labs/privacy-rings/releases/tag/shielded-pool-v1.0.0) | 634,120 |
| `keys/transfer_eddsa_ring_1_2.key` | Helius proving key distribution | 89,967,710 |
| `keys/transfer_ring_1_2.key` | Helius proving key distribution | 9,278,456 |
| `keys/transfer_ring_2_4.key` | Helius proving key distribution | 17,437,749 |
| `keys/transfer_ring_3_4.key` | Helius proving key distribution | 25,460,471 |

Review the [binary hashes](https://github.com/helius-labs/privacy-rings/blob/c16997e04f804cc7fe09e69529b062788cd89dcc/cli/release-artifacts.lock), [proving key hashes](https://github.com/helius-labs/privacy-rings/blob/c16997e04f804cc7fe09e69529b062788cd89dcc/prover/server/prover/provingkeys/proving-keys.lock) and [key distribution code](https://github.com/helius-labs/privacy-rings/blob/c16997e04f804cc7fe09e69529b062788cd89dcc/prover/server/prover/common/key_downloader.go) at the SDK revision. The [local inventory](../tools/settlement_inputs.py) supplies the expected digests. A [later upstream manifest](https://github.com/helius-labs/privacy-rings/blob/774de6e106b0b38bd8decdc22ebe7afcf2f1bd25/prover/server/prover/provingkeys/proving-keys.lock) changes `transfer_eddsa_ring_1_2.key` while keeping its name. Test any rotation with the corresponding SDK, pool, verification keys and circuits before adopting it.

## Check startup in isolation

On Linux x86-64 or Ubuntu in WSL 2, run the following from the review checkout root as an ordinary user with Bubblewrap installed. The probe checks that a private loopback interface and both ports are available inside a new network namespace. If isolation fails, stop and use a host that supports it.

```bash
(
  set -eu
  trap 'printf "Check exit code %s\n" "$?"' EXIT
  /usr/bin/python3 -I -B tools/prover_smoke.py --probe
  /usr/bin/python3 -I -B tools/prover_smoke.py --search /absolute/path/to/public-artifacts
) 2>&1
```

Choose the narrowest directory that contains all six files. They may be in different subdirectories. The [startup check](../tools/prover_smoke.py) looks for the four filenames above, `spp.so`, and the CLI named `prover`, `prover-server` or `prover-linux-x64-cli-v0.10.0`. It copies matching bytes to private temporary storage, rechecks them, and mounts the copies read-only. Downloads are disabled. The prover sees no host home directory. The test stops its own prover and removes the temporary directory on normal exit.

Look for `four_keys_preloaded`, `prover_ready`, `prover_health`, `gnark_key_metadata` and `inventory_ok` all set to `true`. Retain any `gnark_version_warning` for compatibility review. A passing result covers the local SPR files and service startup only. The validator and proof tests remain separate, and the release stays blocked. A later host-side health check cannot reach this temporary prover.

### If the prompt returns during the search

The probe checks isolation only. File discovery reads candidates in blocks of up to 1 MiB and reports each verified filename. On long scans the checker also reports a directory count about every five seconds as it visits directories. It never prints the discovered paths. Wait for the six matching hashes before expecting a prover result. The 120-second startup timer begins after the prover starts.

If the run stops early, keep the last progress line and exit code. A missing file or digest mismatch names the expected public file. A signal exit such as 137 can indicate a killed process, but the code alone cannot establish why. An incomplete run leaves the prover unverified. Keep the original digests and sandbox settings intact.

## Run a loopback check with another client

Use a private test host with both ports free. The local service accepts unauthenticated requests. Keep both listeners on loopback and use synthetic inputs only. In one terminal run the following from the repository root.

```bash
python3 -B tools/restore_spr.py --check ../prover-010 &&
  cd ../prover-010 &&
  env -i HOME="$PWD" PATH=/usr/bin:/bin GOMAXPROCS=2 ./prover start \
    --keys-dir "$PWD/keys/" --auto-download=false \
    --prover-address 127.0.0.1:3001 --metrics-address 127.0.0.1:9998 \
    --serve transfer_eddsa_ring_1_2 --serve transfer_ring_1_2 \
    --serve transfer_ring_2_4 --serve transfer_ring_3_4 \
    --preload-circuits transfer-eddsa-ring:1:2,transfer-ring:1:2,transfer-ring:2:4,transfer-ring:3:4
```

Wait for the log to confirm that all four keys loaded. In a second terminal in the same network namespace, run the following from the repository root.

```bash
export NO_PROXY=127.0.0.1,localhost no_proxy=127.0.0.1,localhost
export ZOLANA_PROVER_URL=http://127.0.0.1:3001
curl --noproxy '*' -fsS "$ZOLANA_PROVER_URL/ready" &&
  python3 -B tools/settlement_inputs.py --spr-dir ../prover-010 --spr-only --check-prover
```

Stop the prover with Ctrl+C when finished. Keep the compatibility warning in your test record. The pinned release reported gnark 0.16.4 loading constraint objects from 0.16.3 during local preload.

`/health` can answer before preload completes. `/proving-keys` reports a catalog that includes other circuits. The inventory verifies local file hashes and checks the service metadata. It cannot establish proof validity, run a trade, activate a ring or authorize a release. Continue with the [full settlement prerequisites](SETTLEMENT_INPUTS.md) and [audit scope](AUDIT_SCOPE.md).
