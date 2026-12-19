# Clean restart of an offline guest

The settlement workflow runs `bash ops/settlement/ci_boot.sh` in a disposable
GitHub-hosted Ubuntu 24.04 x64 job with no secrets and checkout credentials
disabled. The job supplies `GHOST_RUNNER_ENVIRONMENT` from
`runner.environment`. The script takes no arguments.

The runner uses sudo only to install Ubuntu packages and refresh package
indexes. It extracts the distribution's generic kernel, modules and static
BusyBox into a fresh private directory without installing that kernel.
Package setup needs network access. Both guest boots run under unprivileged
QEMU software emulation with no NIC, host directory sharing, KVM or host
device passthrough. Only the guest powers off. The host never mounts the
two 64 MiB ext4 images.

1. The first guest provisions an empty synthetic volume and a receipt
   directory on separate virtual disks. UID 1000 runs `host_volume.py prepare`
   with `--expect boot-change`. Verification must refuse the unchanged boot.
   The guest unmounts both disks and reports the boot and receipt digests.
2. The runner retains the receipt digest outside both images. It starts a
   fresh kernel and initramfs with the original disks and that digest.
   Verification must first reject an incorrect digest. The original digest
   must then pass readback, remove the exact marker, leave empty work and
   preserve the receipt. Both disks must unmount again.
3. The runner checks distinct boot digests and identical receipt digests.
   A timeout, missing completion or failed check fails CI. Failure messages
   identify the last recognized guest stage. The scratch directory, images
   and serial logs are discarded.

A passing run demonstrates clean guest restart behavior on synthetic data.
Both disks share one disposable runner. The drill cannot establish physical
failure isolation, power-loss durability, production volume identity or
provider recovery behavior. Follow [the dedicated host drill](HOST_VOLUME.md)
on the actual candidate and separately test recovery and fencing. This job
never starts a worker and always leaves release blocked.
