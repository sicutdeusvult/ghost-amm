# Optional Ghost observer service for Linux

The [one-shot unit](ghost-observer.service) runs the [read-only observer](../OBSERVER.md) at most once per [five-minute timer interval](ghost-observer.timer). It has no signer, incoming port, settlement connection, transaction method or activation path. It reads two fixed public mainnet providers. No provider token or environment file is used. It runs independently of the trading worker.

## Host preparation

Use a dedicated monitoring host with a recent systemd, Python 3.10 or later, a working UTC clock, DNS resolution and a trusted CA bundle. Allow direct HTTPS to `api.mainnet-beta.solana.com` and `solana-rpc.publicnode.com` at the egress boundary. The unit unsets proxy settings and restricts socket families. The systemd settings alone cannot enforce a hostname allowlist. Keep unrelated workloads, credentials and worker data off this host.

From the reviewed checkout, run the two offline suites as a regular user and check the units on the intended systemd host.

```bash
python3 -I -B ops/settlement/test_observer.py
python3 -I -B ops/settlement/monitor/test_monitor.py
systemd-analyze verify ops/settlement/monitor/ghost-observer.service ops/settlement/monitor/ghost-observer.timer
```

For a new installation, provision a dedicated system user and group named `ghost-observer` without privileged groups, interactive login or a home directory. Use a fresh, root-owned code directory. The following installation commands assume the host operator has approved installation and created the account. Copy only the listed files.

```bash
dest=/opt/ghost-observer
sudo install -d -o root -g root -m 0755 "$dest" "$dest/tools" "$dest/ops" "$dest/ops/settlement" "$dest/ops/settlement/monitor"
sudo install -o root -g root -m 0644 tools/check_mainnet.py tools/check_pool_release.py tools/settlement_inputs.py "$dest/tools/"
sudo install -o root -g root -m 0644 ops/settlement/observer.py "$dest/ops/settlement/"
sudo install -o root -g root -m 0644 ops/settlement/monitor/monitor.py "$dest/ops/settlement/monitor/"
sudo install -o root -g root -m 0644 ops/settlement/monitor/ghost-observer.service ops/settlement/monitor/ghost-observer.timer /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl start ghost-observer.service
sudo -u ghost-observer /usr/bin/python3 -I -B /opt/ghost-observer/ops/settlement/monitor/monitor.py status
sudo systemctl enable --now ghost-observer.timer
```

Review the first observation before enabling the timer. Monitor the timer, the last unit result and the age of the record. Use `journalctl -u ghost-observer.service` to investigate. The service has a 60-second deadline. Keep the system user unprivileged when reading status. Its directory belongs to that account alone.

## Local status and failure handling

`sample` takes an exclusive directory lock, removes the previous report before contacting the network, syncs the new 0600 file and publishes it by atomic rename inside `/run/ghost-observer`. This 0700 directory is reserved solely for this unit and is cleared by reboot. A failed observation publishes unknown state. An interrupted write, bad permissions, extra files or lock contention also makes the local status unknown. A failed process before it acquires the lock may leave a previous result, so check the systemd outcome as well as status. A reader during a poll can retry after that poll ends.

`status` only reads the local file. It rejects missing, torn, linked, oversized, malformed, future or older-than-360-second records. It checks the checksum, format, profile, timing bounds and consistency of state and flags. The checksum detects corruption. Anyone controlling the monitoring account can rewrite a report and compute a new checksum. Treat this as local telemetry only.

Both commands return 0 for a valid observation and 2 for unknown status. Alert on any pause, authority rail, change of activation, missed poll or nonzero exit. Even an active observation always reports `release=BLOCKED` and `release_authorized=false`. Never connect status to a trading switch, signer or worker restart.

To stop monitoring, disable the timer and stop the one-shot service. Any retained result will age out.

```bash
sudo systemctl disable --now ghost-observer.timer
sudo systemctl stop ghost-observer.service
```
