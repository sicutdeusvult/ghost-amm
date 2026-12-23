"""One read-only comparison of both pinned SPR clients and two finalized RPC views."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time

sys.path.insert(0, str(Path(__file__).resolve().parent))
import hosted_routes as routes
from provider_review import load, require
from settlement_inputs import read

ROOT = routes.ROOT
SDK = {"v1": "0.9.0-alpha", "v2": "0.10.0-alpha"}
LOCK = {
    "v1": "60a47593ca2f69032e67d9c34c71fa6a4e2152b1fdf9290a9a28ad8b3680dde8",
    "v2": "04815b4ef268a0d768955459f87c85b88bc4f10d9764906f54b2b45db3944963",
}


def stage(directory, wire):
    """Use the pinned launchpad lock for v2 and restore the original v1 bytes."""
    require(wire in SDK)
    project = load(ROOT / "launchpad/package.json")
    raw = read(ROOT / "launchpad/package-lock.json").encode("utf-8")
    # Check before replacing any records so a change to a v2-only package
    # cannot go unnoticed when staging the legacy client.
    require(hashlib.sha256(raw).hexdigest() == LOCK["v2"])
    lock = json.loads(raw)
    packages = lock["packages"]
    require(project["dependencies"] == packages[""]["dependencies"])
    current = load(ROOT / "tools/spr-v2-delta.json")
    require(set(current) == {"node_modules/@heliuslabs/spr",
                             "node_modules/@hpke/hybridkem-x-wing", "node_modules/mlkem"})
    require(all(packages[name] == record for name, record in current.items()))
    if wire == "v1":
        legacy = load(ROOT / "tools/spr-v1-delta.json")
        require(set(legacy) == {"node_modules/@heliuslabs/spr", "node_modules/@lightprotocol/hasher.rs"})
        for owner in (packages[""], project):
            owner["dependencies"]["@heliuslabs/spr"] = SDK[wire]
        for name in current:
            del packages[name]
        packages.update(legacy)
        lock["packages"] = dict(sorted(packages.items()))
        raw = (json.dumps(lock, ensure_ascii=False, indent=2) + "\n").encode("utf-8")
        require(hashlib.sha256(raw).hexdigest() == LOCK["v1"])
    require(packages["node_modules/@heliuslabs/spr"]["version"] == SDK[wire])
    directory.mkdir(mode=0o700)
    (directory / "package-lock.json").write_bytes(raw)
    (directory / "package.json").write_text(json.dumps(project), encoding="utf-8")


def compare_pair(chain, samples, now):
    require(set(samples) == SDK.keys())
    result = {}
    for wire, version in SDK.items():
        sample = samples[wire]
        require(sample["wire"] == wire and sample["sdk"] == version)
        info = routes.compare(chain, sample, now)
        require(info["checks"]["fresh"])
        result[wire] = dict(sdk=version, entries=sample["entries"],
                            exact_keys=sum(row["artifact"] == "match" for row in info["keys"].values()),
                            health_http=info["health_http"], runtime=info["runtime"],
                            metadata_match=info["metadata_match"], checks=info["checks"])
    return dict(schema=1, profile=chain["profile"], checked_at=chain["checked_at"], ring=chain["state"],
                slots=[x["slot"] for x in chain["providers"].values()], observations=result,
                **routes.LIMITS)


def observe(directory):
    env = {"HOME": str(directory), "PATH": os.environ["PATH"]}
    for wire in SDK:
        work = directory / wire
        stage(work, wire)
        subprocess.run(["npm", "ci", "--ignore-scripts", "--omit=dev", "--no-audit", "--no-fund"],
                       cwd=work, env=env, check=True, timeout=120,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    # The npm tag predates the December 22 rotation. Apply the same pinned
    # offline update as the launchpad only to the current observer.
    installed = directory / "v2"
    (installed / "ops").mkdir(mode=0o700)
    for name in ("spr-v11.json", "spr-v11.mjs"):
        shutil.copyfile(ROOT / "launchpad/ops" / name, installed / "ops" / name)
    subprocess.run(["node", "ops/spr-v11.mjs"], cwd=installed, env=env, check=True, timeout=30,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    script = (ROOT / "ops/settlement/hosted.mjs").read_bytes()
    samples = {}
    for wire in SDK:
        capture = directory / (wire + ".json")
        with capture.open("xb") as target:
            subprocess.run(["node", "--input-type=module"], input=script, cwd=directory / wire,
                           env=env, check=True, timeout=75, stdout=target, stderr=subprocess.DEVNULL)
        samples[wire] = load(capture)
    chain = routes.monitor.observer.observe()
    return compare_pair(chain, samples, int(time.time()))


def main():
    os.umask(0o077)
    try:
        require(len(sys.argv) == 1)
        with tempfile.TemporaryDirectory() as tmp:
            report = observe(Path(tmp).resolve())
    except (OSError, KeyError, TypeError, RecursionError, OverflowError, ValueError,
            subprocess.SubprocessError):
        print(json.dumps(dict(error="observation_incomplete", **routes.LIMITS)))
        return 1
    print(json.dumps(report, sort_keys=True))
    # An unavailable route is an observation. No return code authorizes a proof.
    return 0


if __name__ == "__main__":
    sys.exit(main())
