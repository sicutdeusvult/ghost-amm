# Disposable first-boot and recovery drill

Run this in a dedicated GitHub-hosted Ubuntu 24.04 x64 job with
`GHOST_RUNNER_ENVIRONMENT` set to the runner environment. Allow 15 minutes.
From the checkout root run

```bash
bash deployments/settlement/host/drill/ci.sh
```

The runner obtains the guest kernel and tools from Ubuntu packages. Only
package installation uses sudo. QEMU runs as the ordinary runner user, with
no network devices or shared folders. Its three disks are new sparse files
inside a private temporary directory. The guest uses a synthetic account
database and the files contained in the [host template](../build.py).
It never receives cloud credentials, wallets or operational data.

The first guest calls the real [bootstrap](../bootstrap.py) setup function.
It scans all three devices, creates the worker and signer accounts, formats
and mounts ext4, prepares the worker and vault pair, checks the fstab entries
and creates the protected runtime directories. Each worker volume must pass
the independent lock and child exit test with 1 GiB free. The kernel must
deny access to the other service's private mount. Each service then persists
a random test record on its own device.

The guest resets without unmounting. The runner requires all three journals
to need recovery. A fresh guest attaches the same images in reverse order,
requires the production blank check to refuse each disk, and mounts them
without formatting. The runner compares a digest of serials, filesystem UUIDs
and all three records across distinct boot IDs. Clean shutdown must leave all
three journals clean. The images are discarded at job exit.

## Coverage limits

The two data images are 1,280 MiB each and the journal image is 128 MiB.
The guest checks the QEMU model and synthetic serials, substitutes the EBS
model string, and calls the real device resolver with these smaller sizes.
It uses a process UID/GID drop in place of PAM and skips the systemd manager
reload. Each boot starts with a new in-memory root and the second mount is
explicit. This exercise cannot validate EC2 attachment delivery, actual
EBS encryption, cloud-init, automatic fstab mounts, host fencing or the
production runtime. No worker or signer daemon starts. The drill always
reports release blocked. The separate [host qualification](../README.md)
and [cold backup exercise](../../../../ops/settlement/backup/README.md)
cover additional requirements.
