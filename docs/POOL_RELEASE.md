# Which shielded pool did we test?

On 18 December 2026 two providers reported the same [pool program](https://explorer.solana.com/address/ring1GaLCuJnkUMVkX2JeZLTTX17wKsV4fZmPVzXANW) at finalized slots 483,058,018 and 483,058,041. The deployed bytes differ from the historical test artifact. The GHOST ring was inactive at both slots.

| Offline profile | Source | Bytes | Full SHA-256 |
| --- | --- | ---: | --- |
| `spr-0.10` (default) | [Historical gate](SETTLEMENT_INPUTS.md), shielded-pool-v1.0.0 | 634,120 | `dc68dd2793403f3aa23102cfbaba580eb612def73c05685a7ef99787d08030a2` |
| `mainnet-482586541` | [ProgramData](https://explorer.solana.com/address/CMV9fRyA66cwi1ce4bynyXR9zDU7f99gXZWCUNesp8xr), deployed at slot 482,586,541 | 590,720 | `1d9e89c90eace62ab44137ba93e0d672c57495403b86353eaf25818be950bcb4` |

## Reproduce

From the repository root, follow the [reference setup](SVM_REHEARSAL.md#run-the-reference-scenario). Keep its `py` and `work` variables in the same shell. The first two comparisons use read-only HTTPS RPC. Compare fresh slots, program identities, authorities, hashes and ring flags across providers.

```bash
set -eu
"$py" -B tools/test_pool_release.py
GHOST_RPC_URL=https://api.mainnet-beta.solana.com "$py" -B tools/check_pool_release.py \
  --profile mainnet-482586541 --dump "$work/pool-mainnet.so"
GHOST_RPC_URL=https://solana-rpc.publicnode.com "$py" -B tools/check_pool_release.py \
  --profile mainnet-482586541 --local "$work/pool-mainnet.so"
```

[The checker](../tools/check_pool_release.py) reads both programs, their loader accounts and the ring together at one finalized slot per provider. Exit 0 confirms a byte match only. Exit 1 means verification failed. Exit 2 means the verified snapshot differs from the selected profile or local file. Omitting `--profile` selects the historical image and is expected to return 2 for this deployment. A changed deployment requires separate review.

Run the same order fixture offline against the verified snapshot.

```bash
"$py" -B tools/svm/rehearse.py --pool-profile mainnet-482586541 \
  --ghost "$work/mainnet.so" --pool "$work/pool-mainnet.so" \
  --orders tools/svm/fixtures/orders.json --roots tools/svm/fixtures/roots.json
```

Both profiles passed 27 transactions and 14 expected rejections each with the reference fixture and again with regenerated orders. Swapping the two images stopped execution before the first transaction. The deployed image contains setup records for all four expected proving-key digests. These records cannot establish remote prover availability or independent setup provenance.

The VM uses synthetic accounts and local governance. It checks deposits, order notes, a SOL withdrawal and rollback. The market remains unopened. This exercise cannot prove settlement, replace the validator lifecycle or authorize launch.
