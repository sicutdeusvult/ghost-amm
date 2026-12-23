# Mainnet settlement candidate

**Local v1.1 candidate.** See the [separate build and signed schema 2 profile](../local_spp/README.md)
for self-hosted proofs. The following notes describe the historical Helius v1 backend.

**23 December 2026.** The observer recognizes [SPP v1.1](../../../docs/SPP_V11.md).
This candidate's Rust keys belong to the previous pool. The supervisor rejects
the new profile, including when a ring is active. The historical procedure
below cannot authorize current mainnet settlement.

**20 December 2026. Funded intake remains closed.** This is a separate build for
one new market on a dedicated Linux host. The archived validator, deployed
program, public router and website remain unchanged. No target here performs
governance activation. The [independent review](../../../docs/SETTLEMENT_REVIEW.md)
and the release owner's authorization are outstanding.

## Reproduce the checks

Use Rust 1.98.1 on Linux, a non-root account, Python 3.10+ and the distribution
python3-cryptography package. The staging script copies the pinned source into
a fresh directory. It rejects unexpected templates. The frozen build retains
the original dependency checksums.

```sh
cargo fetch --locked --manifest-path engine/host/Cargo.toml
bash ops/settlement/runtime/check.sh
/usr/bin/python3 -I -B ops/settlement/runtime/supervisor.py observe
/usr/bin/python3 -I -B ops/settlement/backup/test_snapshot.py
/usr/bin/python3 -I -B deployments/settlement/host/test_host.py
```

The [read-only host check](HOST_CHECK.md) reports mount layout, account
separation and memory constraints even before activation. It never starts
a signer. A separate [isolated guest](../../../deployments/settlement/host/drill/README.md)
exercises the signer with a test-only worker client, including recovery.

The check script builds the service and fee signer, runs offline tests and
passes an inherited socket to the Rust test process. Synthetic approvals and
a temporary limits journal exercise admission, retries, rejection and refunds.
A second test exercises the supervisor launch path with a disposable child
and the actual Unix socket pair. Failure to spawn after initialization or a
child disconnect halts new intake. No operator key is needed.
The observer separately checks two finalized views
and always reports release blocked, including when governance is active.

To build an inspectable candidate and check the public Helius metadata from
the target network, use a fresh path outside the checkout.

```sh
stage="$(mktemp -d)/candidate"
host=$(python3 -I -B ops/settlement/runtime/stage.py "$stage")
export CARGO_TARGET_DIR="$stage/target"
cargo build --frozen --release --manifest-path "$host/Cargo.toml" --bins
"$CARGO_TARGET_DIR/release/ghost-service" --check-helius
cargo test --frozen --release --manifest-path "$host/Cargo.toml" --bin ghost-service live_ -- --ignored --nocapture
```

The binary uses direct HTTPS. The opt-in tests support a runner proxy and
send three fixed synthetic nullifiers to the public indexer. CI uses an
unoptimized build for correctness. Measure latency with the exact optimized
release on the qualified host.

## Prepare the original inputs for private review

The [20 December operator replay](../../../docs/evidence/2026-12-20-v70-replay.json)
passed the original inventory on the isolated worker. To prepare the files
for review of the supervised worker, use the [offline helper](prepare_inputs.py)
on the trusted Linux machine holding the originals. Keep the results private.
Use the [inventory prerequisites](../../../docs/RELEASE_INPUTS.md), including
the locked SDK and a trusted Node installation. Mount the source files
read-only. Use an ordinary account with absolute paths and an existing,
private directory (`$PRIVATE`, owned by that account with mode 0700) outside
the checkout and both originals. The destination must be new.

```sh
/usr/bin/python3 -I -B ops/settlement/runtime/prepare_inputs.py \
  --v70 "$V70" --v62a "$V62A" --values "$PUBLIC_VALUES" \
  --ptau "$POWER15" --out "$PRIVATE/inputs"
```

The helper checks the nine inventory results, Xark, both schemas and the
public circuit record. It copies 44 named V70 files, Xark, the public values,
the circuit record and the power-15 file. It repeats the checks on the copy
and compares every file against the original before publishing the local
directory. It refuses linked inputs and existing destinations. The copy
uses mode 0700 for directories, 0400 for data and 0500 for Xark.

Keep the 48 files on protected storage. They include private proving material.
Do not upload them to GitHub or include them in logs. The helper does not
run Xark, install the release, include the worker or signer, or grant approval.
The deployment ownership and permissions below apply separately.

## Deployment boundaries

- [Host preparation](../../../deployments/settlement/host/README.md) provides
  a single-purpose VM with separate encrypted state, vault and signing
  journal devices. Apply the same volume and restart tests on an existing
  host. Do not mount the Render subdirectory as production state.
- Install a pinned root-controlled checkout with its locked launchpad SDK
  at `/opt/ghost-amm`. Install the separate approved release at `/opt/ghost`.
  Only the worker and signer binaries, Xark, the original
  [V70 inputs](../../../docs/RELEASE_INPUTS.md) and public values belong
  in this release. Use `bin/{ghost-service,ghost-fee-signer,xark}`,
  `v70/` containing the trimmed operator bundle, `values`, `circuit.sha256`
  and `powersOfTau28_hez_final_15.ptau`. Use root-owned 0555 or 0550
  directories and binaries, 0444 or 0440 data files, and no links. Keep
  operator proving material private. Never substitute seeded test setup.
- `artifacts.py --print-pins /opt/ghost` measures seven SHA-256 digests.
  Independently compare them with the reviewed binaries, project trees and
  values. The supervisor also runs the deployed-program inventory and
  validates the complete platform address, including its viewing key.
- [Custody](../custody/README.md) specifies the three temporary credentials,
  approved signer policy, initial journal and systemd service. Keep the signer
  seed inaccessible to the service. Start the signer only under the approved
  policy. The service verifies the peer UID and policy before any signature.
- [Hosted proving](../prover/README.md) uses signed TEE v1 with local
  verification. [Indexing](../indexer/README.md) validates each current
  root and path. The local ledger reader follows confirmed history by name
  and checks its tree. The signer and worker require the same mint.
  The account must be absent at first start. Only create the new market and
  deposit notes after the current-tree checkpoint and service readiness.
- The [service unit](ghost-settlement.service) has no auto-start or restart.
  It requires the two dedicated mounts, the independent signer service and
  private tmpfs scratch. Keep the authenticated control listener on numeric
  loopback through the [server-only adapter](../bridge/README.md). Keep funded order creation closed at the public boundary.

## Two approvals over one release

Provision the following small root-owned files in `/etc/ghost`, with no
write permissions and no links. Limit read access to the authorized service.
Pin the two role keys independently of the release. Separate public keys
alone cannot establish that the reviewer is independent.

| File | Contract |
| --- | --- |
| `review.txt` | Signed-off reviewer evidence or a confidential review record binding the exact qualification, host, review scope and results |
| `release.json` | Strict ASCII JSON with the fields below, including SHA-256 of the exact review bytes |
| `reviewer.pub`, `owner.pub` | Distinct raw 32-byte Ed25519 public keys |
| `reviewer.sig`, `owner.sig` | Detached 64-byte signatures over ASCII `ghost-settlement-release-v1`, one zero byte, then the exact release bytes |

| Release fields | Required meaning |
| --- | --- |
| `schema`, `genesis`, `program` | Integer 1, pinned mainnet genesis and deployed Ghost address |
| `mint`, `market`, `bps` | One base58 mint, its market PDA and fee tier 200, 300 or 400 |
| `service_identity`, `service_address`, `fee_payer` | Base58 service identity, complete 99-byte service address in lowercase hex, separate base58 payer |
| `expires_unix`, `signer_cap`, `least_fee` | UTC seconds, maximum signature reservations and minimum fee in lamports |
| `min_balance`, `max_balance` | Positive approved fee payer bounds in lamports, checked against both providers |
| `source_id`, `vault_id` | Distinct nonzero 16-byte volume IDs encoded as lowercase hex |
| `pins`, `report_sha256` | The approved seven artifact digests and evidence digest |
| `policy` | Exactly `participants`, `first_slot`, `end_slot`, `per_order`, `per_participant`, `outstanding`, `aggregate` |

Participants are the sorted unique lowercase SHA-256 digests of the 99-byte
shielded payout addresses. This limits authorized recipients. It cannot
identify a depositor or prevent a direct deposit on a permissionless chain.
The limits journal charges the complete SOL input for buys and gross SOL
before fees for sells. It never credits a worker's assertion of finality.
The backup scope uses the [same digest](../backup/README.md) of release,
genesis and market. New fills leave at least 65 slots after order expiry.
A separate plan must cover every refund beyond the pilot or after a halt.

## Check the review package offline

Start with the [independent review scope](../../../docs/SETTLEMENT_REVIEW.md).
The reviewer checks the actual release, including the host tests and the
remediation evidence. On the controlled release host, independently measure
the seven artifacts with `artifacts.py --print-pins /opt/ghost`. Compare the
measurements to the reviewed artifacts. Keep the resulting JSON, exact
release and report in separate private files. Use absolute Linux paths to
regular files without links. Never take the measurements or trusted public
keys from the candidate's own assertions.

Before signing, each party can check the proposed documents and measurements.
Use Linux with Python 3.10+ and the distribution's python3-cryptography.

```sh
check=ops/settlement/runtime/review_release.py
/usr/bin/python3 -I -B "$check" inspect --release "$RELEASE" --report "$REVIEW" --pins "$MEASURED"
```

Review the identities, market, custody, limits, expiry and recovery
obligations. Compare all three digests between parties independently.
The payload digest covers the domain prefix, zero byte and exact JSON
bytes. The signatures cover those bytes directly. A change to whitespace
or a trailing newline changes the payload. Keep both private keys outside
the tools and release host. After the reviewer and owner sign externally,
verify their detached signatures using independently authenticated role keys.

```sh
/usr/bin/python3 -I -B "$check" verify --release "$RELEASE" --report "$REVIEW" --pins "$MEASURED" \
  --reviewer-pub "$REVIEWER_PUB" --owner-pub "$OWNER_PUB" \
  --reviewer-sig "$REVIEWER_SIG" --owner-sig "$OWNER_SIG"
```

Exit 0 means the selected checks passed. Only `verify` can report
`signatures_verified=true`. The [checker](review_release.py) reads local
files and emits digests or a failure stage. It never writes an approval,
tests the host, authenticates the reviewers' independence or starts a service.
Both modes report `release=BLOCKED`. The supervisor still checks signatures
and deployment prerequisites at startup.

## Prepare the systemd files

On the intended Linux host, install the pinned checkout, release, accounts
and signed configuration described above. From the trusted checkout run

```sh
sudo /usr/bin/python3 -I -B /opt/ghost-amm/ops/settlement/runtime/prepare_units.py
```

[Preparation](prepare_units.py) verifies both signatures, report digest,
expiry, stop flag, separate service UIDs, seven release pins and reviewed
unit templates. It stages a private `/root/ghost-units-<release SHA-256>`
directory and refuses to replace an existing package. No network request,
credential read, journal creation, installation or service start occurs.
The full SDK inventory still runs as the worker during its preflight.

Review the [five policy values](../custody/README.md#host-configuration)
and all three units. Reconfirm the release digest and host UIDs before
installation. After approval, the root-owned `fee-signer.env` belongs under
`/etc/ghost` with mode 0400. The three root-owned service units belong under
`/etc/systemd/system` with mode 0644. The signer initializer is a separate
one-shot service for a fresh journal only. Follow the
[signer lifecycle](../custody/README.md#service-lifecycle) and preserve
existing journals. Package creation leaves settlement blocked.

## Operations and outstanding evidence

Run `supervisor.py check` as the worker under the same protected environment.
It verifies the release, scratch layout, empty dedicated volumes, chain,
balance and hosted metadata without starting a writer. It refuses while the
ring is pending. Only the service unit uses `start`. The supervisor refreshes
chain and balance checks during proof and delivery. A short-lived observation
can be shared for five seconds. The worker rechecks the slot before signing
and sending. A single submission is journaled before broadcast. A finalized
success must match the exact bytes, slot and signature. Reconcile independently
before closing any exposure.

Stop public intake first. A root-created `/etc/ghost/STOP` or removal of the
release prevents the next supervisor authorization. Stop the service and
signer to end a pilot. Keep the writer barrier and signer journal even after
a clean exit. Preserve state if any operation is uncertain. Follow the
[cold backup and quarantine procedure](../backup/README.md), separately
preserving signer custody and off-host copies. Recovery does not automatically
resume signing, reopen orders or discard pending deliveries.

Funded use still requires independent receipt replay for the exact release,
dedicated-host qualification and failure drills, independent review,
separately authorized caps and custody, and governance activation.
Demonstrate that Xark, indexer, Helius, signing and delivery fit
the 32-slot window under load. A read-only probe, archived proof or isolated
validator run cannot establish this. Keep the pilot closed on any mismatch.
