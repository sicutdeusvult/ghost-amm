# Settlement host

## Existing Linux server

Start with the unprivileged [read-only inventory](../../../ops/settlement/runtime/HOST_CHECK.md).
It does not select disks. The following administrative check is only for
first use on a dedicated Linux x86-64 server with kernel 6.8 or newer,
Python 3.10+, util-linux and swap disabled. Keep all writers stopped.
Verify the checkout independently and install it under `/opt/ghost-amm`
with root-owned files and directories protected from other writers.
The worker must be able to read the storage scripts.

Use three **already mounted**, distinct, encrypted data volumes with
read-write ext4 or XFS filesystems. Verify encryption, isolation, persistent
mounts and capacity separately. The [helper](existing.py) checks whole
filesystem mounts and distinct device numbers. Separate partitions can
share one physical disk. The administrator must confirm the backing storage.

| Mount | Service account | First-use requirement |
| --- | --- | --- |
| `/srv/ghost-state` | `ghost` | Empty, at least 1 GiB available |
| `/srv/ghost-vault` | `ghost` | Empty, at least 1 GiB available |
| `/var/lib/ghost-fee-signer` | `ghost-signer` | Empty, space and inodes available |

Use distinct non-root service accounts. Each mount root and any empty
`lost+found` directory must belong to its service account with mode 0700.
The worker also needs a private 0700 directory on tmpfs at `/run/ghost-proof`.
For a previously initialized host, use the [recovery procedure](../../../ops/settlement/backup/README.md).
Never clear a volume to make the check pass.

In a private root shell set the three lowercase, hyphenated filesystem UUIDs
from the independently confirmed volume inventory. The check compares each
mounted device with its `/dev/disk/by-uuid` entry and a direct read-only
`blkid` probe. Run without the write option first.

```sh
/usr/bin/python3 -I -S -B /opt/ghost-amm/deployments/settlement/host/existing.py \
  --state-uuid "$STATE_UUID" --vault-uuid "$VAULT_UUID" --signer-uuid "$SIGNER_UUID"
```

`pair_checked` means the blank layout passed without initialization.
Only after authorizing first use, repeat that command with `--prepare`.
The worker account creates the two private layouts. The signer journal
stays empty. On refusal stop and inspect the mounts privately. A failure
during preparation may leave partial state. The helper never formats a
disk, changes ownership, installs credentials or starts services.
`pair_prepared` still leaves storage unqualified and the release blocked.
Complete [host testing and independent review](../../../docs/SETTLEMENT_REVIEW.md)
on the actual deployment.

## Fresh settlement host on AWS

[build.py](build.py) emits a standalone CloudFormation template for a single-purpose
Ubuntu 24.04 x86-64 VM on standard EC2 tenancy. The candidate runs no worker or
signer and contains no credentials. It leaves settlement blocked. The template
has no dependency on the Render staging service.

### Resource and cost decisions

Choose an AWS account, region, existing VPC, private subnet, its availability
zone, instance type and volume size. The subnet needs DNS and outbound HTTPS
access to Systems Manager and its message endpoints, through private endpoints
or existing NAT. The security group allows IPv4 TCP 443 outbound and no ingress.
The host has no public IPv4 address or SSH key. It requires IMDSv2 and uses a
new IAM role with only session channel and registration actions. Restrict
Session Manager operator access as privileged host administration.

| Resource | Configuration | Lifetime |
| --- | --- | --- |
| EC2 | m7i.large, m7i.xlarge or m7i.2xlarge | One instance |
| System | Encrypted 24 GiB gp3 | Deleted at termination |
| State | Encrypted gp3, 16, 32, 64 or 128 GiB | Retained |
| Backup vault | Encrypted gp3, same size as state | Retained |
| Signing journal | Separate encrypted 4 GiB gp3 | Retained |

Estimate [EC2](https://aws.amazon.com/ec2/pricing/on-demand/),
[EBS](https://aws.amazon.com/ebs/pricing/) and network charges for the selected
region before provisioning. Each retained disk continues to incur charges after
deletion of the stack or replacement of a resource. Capacity choices require
workload measurement. All disks share an availability zone and host. Keep a
separate protected off-host copy, independent receipt inventory and checkpoint
authority for recovery.

### Offline build

Run from the root of a trusted checkout. The tests use simulated devices and
the builder verifies the five embedded kit files against the review manifest.
The generated template includes the [first-boot source](bootstrap.py) and kit
in compressed EC2 user data. It downloads no scripts or packages at boot.

```bash
python3 -I -B deployments/settlement/host/test_host.py
python3 -I -B deployments/settlement/host/build.py > ghost-host.json
cfn-lint -t ghost-host.json
```

The last command uses the optional local CloudFormation linter. Neither passing
tests nor linting establishes that the AWS account can create the resources.

### Approved fresh deployment only

The following command creates billable resources. Set all variables to the
approved inventory, including a new stack name. Use an AWS principal allowed
to create the resources and pass the new EC2 role. The request keeps failed
resources for diagnosis and enables termination protection.

```bash
set -eu
aws cloudformation create-stack --region "$REGION" --stack-name "$STACK" \
  --template-body file://ghost-host.json --capabilities CAPABILITY_IAM \
  --enable-termination-protection --disable-rollback --parameters \
  "ParameterKey=Vpc,ParameterValue=$VPC" \
  "ParameterKey=PrivateSubnet,ParameterValue=$SUBNET" \
  "ParameterKey=Zone,ParameterValue=$ZONE" \
  "ParameterKey=InstanceType,ParameterValue=$INSTANCE_TYPE" \
  "ParameterKey=VolumeGiB,ParameterValue=$VOLUME_GIB"
aws cloudformation wait stack-create-complete --region "$REGION" --stack-name "$STACK"
aws cloudformation describe-stacks --region "$REGION" --stack-name "$STACK" \
  --query 'Stacks[0].{Outputs:Outputs,Parameters:Parameters}'
```

Record the resolved [Canonical AMI](https://ubuntu.com/aws/docs/aws-how-to/instances/find-ubuntu-images/),
instance ID and three volume IDs externally. Stack creation reports AWS resource
allocation. First boot runs separately and may take many minutes to scan every
byte of the new volumes. Keep other administrators and writers fenced. The
initializer requires Linux 6.8 or newer, disabled swap, three distinct
[matching EBS NVMe serials](https://docs.aws.amazon.com/ebs/latest/userguide/identify-nvme-ebs-device.html),
correct sizes, exclusive read access, no mounts, no partitions and all zero
bytes before it creates any filesystem. It takes no snapshot or existing volume
arguments. Never invoke the initializer manually, rerun cloud-init or apply
stack updates to a populated host.

Use the output instance ID with
[Session Manager](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-getting-started-instance-profile.html).
Confirm the [SSM agent](https://docs.aws.amazon.com/systems-manager/latest/userguide/ami-preinstalled-agent.html)
has enrolled. Inside the session run

```bash
sudo cloud-init status --wait
sudo cat /root/ghost-inventory.json
sudo lsblk -o NAME,SERIAL,SIZE,FSTYPE,UUID,MOUNTPOINTS
sudo stat -c '%U %G %a %n' /srv/ghost-state /srv/ghost-vault /var/lib/ghost-fee-signer \
  /run/ghost-fee-signer /run/ghost-signer-secrets /run/ghost-worker-secrets /run/ghost-proof
/usr/bin/python3 -I -B -c 'import cryptography'
```

Require successful cloud-init and an inventory showing `pair_prepared` and
`release=BLOCKED`. Independently compare every mounted device serial and UUID
against the stack outputs and inventory. Keep the inventory off the host.
Filesystem UUIDs without hyphens are the two [paired volume IDs](../../../ops/settlement/PREPARE_STORAGE.md).
The free-space floor is 1 GiB per data volume. Device names and numbers can
change on reboot. Recheck serials and UUIDs on every attachment.

The `ghost` account owns state, vault, proof and worker secret directories.
The `ghost-signer` account owns the journal and signer secret directories.
These private directories use mode 0700. The socket directory alone uses
`ghost-signer:ghost` and mode 2750. The four runtime directories are recreated
by systemd-tmpfiles. No signer journal, seed or wallet is initialized.
Require the corresponding mount points in each service unit and refuse to
start on missing or mismatched storage. Run the
[host drill](../../../ops/settlement/HOST_VOLUME.md) on both empty worker
volumes before admitting data. Test independent recovery on separate fresh
media and reconcile the signer journal before considering any release.

On failure, preserve all disks, logs and partial layouts for review. Avoid
automatic replacement. Before any authorized removal, fence writers, verify
backups and unmount all three filesystems before
[detaching the volumes](https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ec2-volumeattachment.html).
Keep retained disks inventoried until separately authorized retirement.
