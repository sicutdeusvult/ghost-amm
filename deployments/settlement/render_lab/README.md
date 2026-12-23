# Ghost settlement rehearsal on Render

This pilot measures whether the managed services can run the proving,
transport, isolated signing and backup workloads. It accepts no orders,
constructs no Solana transaction and has no path to a funded release. Do
not attach production credentials, data disks or environment groups.

## What runs

The [Blueprint](render.yaml) creates four new, single-instance services in
Frankfurt. Keep automatic Blueprint sync and automatic deploys off. Check
the plan for new resources only. Each disk belongs to its own service.
The website and the [existing preflight](../README.md) stay separate.

| Service | Tests | Persistent data |
| --- | --- | --- |
| Background worker | Authenticates each peer, verifies the test signer and restores two encrypted generations. | Two authenticated receipts, plus a pending record during publication. |
| Private prover | Generates four fresh SPP v1.1 proofs from pinned public test inputs. A separate Go executable checks the statements and four negative controls. | None. The build reproduces the pinned binaries and downloads the four public keys. |
| Private signer | Signs one fixed non-transaction challenge and returns the same saved receipt on retry. Rejects a conflicting reservation and an out-of-policy slot. | An isolated synthetic fixture and a single receipt. |
| Private vault | Accepts two immutable encrypted test archives with ordered publication. | Ciphertext and the previous archive digest. |

The signer and vault each use a 1 GB disk, as does the worker. They use
the same absolute path in three different containers. The lab rejects an
unmounted path and keeps the production supervisor's dedicated-volume
requirements intact. The prover uses the 2 GB plan. The other services use
512 MB each. Measure service memory under real test loads before resizing.

## Communication and recovery

Only the private services accept connections. They require a separate
Render-generated 256-bit key per worker-to-peer link. The worker has a
fourth, independent backup secret. Keep the keys stable across deployments
and out of logs. The vault never receives the backup key. The worker
binds its receipts to the signer's public identity. Losing any persistent
store or changing that identity requires investigation.

The [TCP channel](channel.py) uses AES-GCM with fresh random nonces and
a new server challenge on each connection. Authenticated data binds the
role, exact Git revision, challenge and direction. The response is also
bound to the encrypted request. Requests are bounded. The service handles
one authenticated operation at a time. Unauthenticated TCP probes cannot
request work. Inside the prover container, the original Go backend listens
only on loopback. The external command takes no witness or key arguments.

## Verification

Run the following as a non-root Linux user in a clean checkout with a Python
3.12 virtual environment, Git, curl and network access to the pinned public
build dependencies. The build stages the binaries under `.lab-bundle`.
Use a fresh checkout for a second build.

```bash
set -e
lab=deployments/settlement/render_lab
bash "$lab/build.sh" prover
for t in "$lab"/test_*.py; do python3 -IB "$t"; done
python3 -IB "$lab/test_channel.py" --bundle "$PWD/.lab-bundle"
```

[CI](../../../.github/workflows/render-lab.yml) uses this exercise on
encrypted loopback. On Render, verify that all four deploys are live on
the same revision. Look for three `private_ready` events and a worker
`render_lab_passed` event with four accepted proofs, four rejected
alternatives, seven files recovered and no hosted proof requests.
The `storage_rechecked` events every five minutes cover storage and signer
continuity only. After restarting the services with the same disks and
secrets, verify both `resumed` flags, unchanged signer identity, one
reservation and fresh proof hashes. A live process or open port alone
does not establish these results. On failure preserve the disks and
inspect the last bounded status. Do not initialize a replacement over data.

## Release boundary

The existing preflight's short loopback test uses temporary directories
on a single managed disk, an ephemeral signer in separate temporary
storage and zero proofs. It cannot certify independent service placement.

The distributed pilot also uses synthetic data. It does not run the Rust
settlement engine or replay a ledger. The [Agave settlement rehearsal](../../../ops/settlement/seeded/README.md)
covers the economic lifecycle separately. The simulated signer cannot
authorize a payment. This exercise cannot detect coordinated restoration
of all stores to an old snapshot or prove independent off-host recovery.
Production requires independently witnessed checkpoints, custody and
storage review, production worker integration, a signed release and
governance activation. There is no flag here to enable trading.
