# Local Ghost AMM prover for SPP v1.1

The [December pool upgrade](../../docs/SPP_V11.md) rotated the keys used by
Ghost. This bundle builds Helius's Go prover at
[f328bb4](https://github.com/helius-labs/privacy-rings/tree/f328bb498463527664f7bc6455f6d4f69dbdbf56/prover/server)
and loads four public gnark keys. It does not use a hosted prover. The
bundle and tests do not authorize mainnet trading or change governance.

## Build and check

From the repository root on Linux x86_64, use Python 3.10+ and Go 1.27.5
on PATH. Set `SPR` to an absolute, clean privacy-rings checkout at the
commit above. Only `prover/server` is needed for these checks. Choose an
absolute directory outside the Ghost checkout that does not exist yet.
The build needs HTTPS access to the locked Go dependencies and the public
Helius key CDN. Use a trusted build machine and a private staging folder.

```bash
bundle="$(mktemp -d)/spr"
/usr/bin/python3 -ISB tools/local-spp/test_prepare.py
/usr/bin/python3 -ISB tools/local-spp/prepare.py --fetch --upstream "$SPR" "$bundle"
/usr/bin/python3 -ISB tools/local-spp/prepare.py "$bundle"
```

[prepare.py](prepare.py) verifies the full source snapshot, compiler
version, unchanged Go dependency files, compiled binary, proving key
lock, and key sizes and hashes against the [reference](../spp-v11.json)
and [local report](../../docs/evidence/2026-12-23-spp-v11-local.json).
The first build recorded absolute Go cache paths in shared assembly
metadata. The [assembler wrapper](../trim_gnark_asm.py) extends Go's
`-trimpath` to those includes. The [rebuild pins](../replay_spp_v11.py)
cover the resulting prover, fixture and verifier binaries. The original
report and proof bytes remain unchanged.
The complete directory contains `prover` and four files under `keys/`.
The final check is offline and executes no prover.

## Prove and verify synthetic inputs

Use a non-root account with `/usr/bin/bwrap` and private Linux namespaces
available. Building the test binaries can fetch locked Go test dependencies.

```bash
/usr/bin/python3 -ISB tools/local-spp/smoke.py --upstream "$SPR" "$bundle"
```

[smoke.py](smoke.py) rebuilds the pinned [fixture and verifier](../../ops/settlement/interop/proofs/)
and checks all four request hashes before sending synthetic inputs over
isolated loopback. The server sees only public inputs, the read-only bundle,
and empty scratch space. The verifier checks each fresh proof against
its public statement and rejects the alternate statement. The test emits
hashes and counts. Check for four successes, four expected rejections and
zero hosted proof requests. The [settlement rehearsal](../../ops/settlement/seeded/README.md)
uses the same launcher for the v1.1 profile.

## Worker integration

For the isolated rehearsal, the worker and prover share a private
network namespace. To start only the prover in that namespace, mount the
five-file bundle read-only and use a non-root identity. The standalone
service needs only `run.sh`, `serve.py`, the bundle, Python and Bash.

```bash
bash tools/local-spp/run.sh "$bundle"
```

[serve.py](serve.py) checks for loopback as the sole network interface,
rejects altered, linked and extra files, and preloads only the four named
circuits. The server binds to `127.0.0.1:3001` and metrics to `127.0.0.1:9998`.
Readiness requires a successful preload, a healthy four-route list and
matching gnark hashes and sizes from the local catalog. Automatic key
downloads, keyless request paths and queues are disabled. The supervisor
discards raw server logs and stops the child on exit.

This is a private plaintext service. Never forward either port or expose
it to other tenants. Use a trusted host with isolation and appropriate
memory and storage controls. The service processes private witness data
when used with a worker, and has no hosted hardware attestation. Validate
each proof and its statement in the worker before use. Independent release
review and production host qualification remain open.


## Supervised candidate

The [supervised settlement candidate](../../ops/settlement/runtime/README.md)
uses a separate unprivileged `ghost-prover` account. Only the prover and
its proxy share a private network namespace. The `ghost` worker connects
through a filesystem Unix socket. There is no host TCP listener.

| Reviewed unit | Function |
| --- | --- |
| [ghost-local-spp.service](units/ghost-local-spp.service) | Verifies the immutable bundle and notifies systemd only after checking all four routes, sizes and digests. |
| [ghost-spp-proxy.socket](units/ghost-spp-proxy.socket) | The manager owns the parent directory and creates `/run/ghost-spp.sock` with `ghost:ghost` ownership and mode `0600`. |
| [ghost-spp-proxy.service](units/ghost-spp-proxy.service) | Joins the prover's private network and forwards the inherited socket only to `127.0.0.1:3001`. Metrics stay private. |

For a reviewed installation, the public bundle belongs to `root:root`
under `/opt/ghost-spp`. Both directories and the prover require mode
`0555`. Each key requires `0444`. Keep the script in the administrator's
trusted checkout at `/opt/ghost-amm/tools/local-spp/serve.py`. Use the
[unit preparation tool](../../ops/settlement/runtime/prepare_units.py)
to prepare the release after review. Building a bundle does not install
or start these units. The [socket rehearsal](../../ops/settlement/local_spp/test_socket.py)
tests the worker's preflight with the actual proxy and checks refusal of
a missing socket and an altered catalog.
