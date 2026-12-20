# Disposable first-boot and recovery drill

Run this in a dedicated GitHub-hosted Ubuntu 24.04 x64 job with
`GHOST_RUNNER_ENVIRONMENT` set to the runner environment. Allow 25 minutes.
From the checkout root run

```bash
export RUSTUP_TOOLCHAIN=1.98.1 CARGO_PROFILE_RELEASE_OPT_LEVEL=0 CARGO_PROFILE_RELEASE_DEBUG=0
rustup toolchain install 1.98.1 --profile minimal --no-self-update
cargo fetch --locked --manifest-path engine/host/Cargo.toml
bash deployments/settlement/host/drill/ci.sh
```

The runner obtains the guest kernel and tools from Ubuntu packages. Only
package installation uses sudo. QEMU runs as the ordinary runner user, with
no network devices or shared folders. Its disks are new sparse files
inside a private temporary directory. The guest uses a synthetic account
database and the files contained in the [host template](../build.py).
It never receives cloud credentials, user wallets or operational data.
[build.sh](build.sh) compiles the staged fee signer and a worker test
binary with frozen dependencies. Only the disposable copy of the Rust
test harness includes [fee_client.rs](fee_client.rs).

The first guest calls the real [bootstrap](../bootstrap.py) setup function.
It scans all three devices, creates the worker and signer accounts, formats
and mounts ext4, prepares the worker and vault pair, checks the fstab entries
and creates the protected runtime directories. The guest checks the exact
bootstrap command and exercises the pair tool in check mode as the worker.
It runs the standalone host inventory, rejects swapped filesystem UUIDs
and verifies the [existing-host check](../existing.py) leaves all three
mounts empty. Explicit preparation uses that helper to run the same pair
tool under the worker UID. A second attempt must fail.
Each worker volume must pass
the independent lock and child exit test with 1 GiB free. The kernel must
deny access to the other service's private mount. The worker UID creates
the seven-file synthetic fixture and seals it to the vault with the real
[backup tool](../../../../ops/settlement/backup/snapshot.py). A separate
random marker is persisted under the signer UID. Only the public test
fixture uses a deterministic test key and a reproducible checkpoint.

## Fee authorization across a restart

During the first boot [fee.py](fee.py) starts the actual fee signer as
`ghost-signer`. The unprivileged `ghost` process uses the real supervisor
channel and limits journal. The Rust client computes a synthetic buy,
receives an idempotent reservation for it, and checks that a second order
exceeds the policy. Its signing request goes through a Unix socket with
peer credential checks. The signer records one durable reservation.
The test requires locked memory and separate tmpfs credentials. The
worker account cannot read the signer credential or journal. Before
sealing the snapshot, the supervisor halts the limits ledger. This actual
ledger is one of the seven encrypted files. The expected contents are
recomputed independently from the public policy and the single order.

The second guest recreates the volatile credentials from the same public
test constants and opens the retained journals. The halted limits ledger
refuses both repeated and new fills. Separately, the test client repeats
the original signing request with a different recent blockhash. The signer
refuses a second signature. The client then requests an expired-order
refund and verifies the returned signature. The two-signature cap
then denies a further request. No packet leaves the guest. The fixture
uses a fixed guest clock, synthetic slot readings, dummy proofs and inert
blockhashes. It tests custody and accounting separately from the
[validator exercise](../../../../ops/settlement/seeded/README.md).

## Recovery

The guest resets without unmounting. The runner requires all three journals
to need recovery. A fresh guest attaches the same images in reverse order,
requires the production blank check to refuse each disk, and mounts them
without formatting. The guest checks the runner's pinned digest of serials,
UUIDs, archive bytes, the limits file, the signer journal and the signer
marker before starting the second custody test or attempting recovery.
The source is unmounted and stays unavailable to the unprivileged recovery
process. The guest prepares a fresh fourth device, reconstructs the expected
checkpoint in RAM and verifies all seven restored files against it. Both
normal and restored worker startup must refuse the quarantine. The runner
checks distinct boot IDs and requires all four journals to be clean after
shutdown. The images are discarded at job exit.

## Coverage limits

The two data images are 1,280 MiB each and the journal and recovery images are 128 MiB each.
The guest checks the QEMU model and synthetic serials, substitutes the EBS
model string, and calls the real device resolver with these smaller sizes.
It uses a process UID/GID drop in place of PAM and skips the systemd manager
reload. Each boot starts with a new in-memory root and the second mount is
explicit. This exercise cannot validate EC2 attachment delivery, actual
EBS encryption, cloud-init, automatic fstab mounts, host fencing or the
full mainnet runtime. The production worker entry point stays closed. The drill always
reports release blocked. The separate [host qualification](../README.md)
and [cold backup exercise](../../../../ops/settlement/backup/README.md)
cover additional requirements.
