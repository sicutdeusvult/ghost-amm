"""Private driver for the two opt-in hosted modes of interop/proofs/check.sh."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
from types import SimpleNamespace

sys.path.insert(0, str(Path(__file__).resolve().parent))
import observe_routes as clients
import verify_hosted_proofs as verifier
from provider_review import KEYS, KEY_SIZES, load, require
from settlement_inputs import digest

SCRIPT = clients.ROOT / "ops/settlement/interop/proofs/hosted.mjs"


def config(wire):
    version = clients.SDK[wire]
    image, = [r for r in load(clients.routes.BASELINE)["catalogs"]
              if r["sdk"] == version and r["wire"] == wire]
    return dict(wire=wire, sdk=version, pcr0=image["pcr0"], keys=KEYS, sizes=KEY_SIZES)


def collect(directory, settings):
    # This driver only knows the old statement keys. Refuse live dispatch
    # after rotation, even when the caller provides a complete archived kit.
    chain = clients.routes.monitor.observer
    require(chain.pool.read_snapshot()[0] < chain.pool.V11_DEPLOYED)
    # The wrapper supplies an empty private build tree. Never reuse saved replies.
    package = directory / "sdk"
    clients.stage(package, settings["wire"])
    env = {"HOME": str(directory), "PATH": os.environ["PATH"]}
    # Preserve the system's HTTPS transport without inheriting SDK credentials,
    # user npm settings or Node startup hooks.
    for key in ("HTTPS_PROXY", "https_proxy", "NODE_USE_ENV_PROXY", "NODE_EXTRA_CA_CERTS"):
        if key in os.environ:
            env[key] = os.environ[key]
    subprocess.run(["npm", "ci", "--ignore-scripts", "--omit=dev", "--no-audit", "--no-fund"],
                   cwd=package, env=env, check=True, timeout=120,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    script = shutil.copyfile(SCRIPT, package / "hosted.mjs")
    (directory / "replies").mkdir(mode=0o700)
    capture = directory / "delivery.json"
    with capture.open("xb") as out:
        proc = subprocess.run(["node", str(script)], input=json.dumps(settings).encode(),
                              cwd=directory, env=env, timeout=330,
                              stdout=out, stderr=subprocess.DEVNULL)
    require(proc.returncode in (0, 2))
    return load(capture), proc.returncode


def complete(delivery, settings):
    require(delivery["synthetic"] is True and delivery["attested"] is True
            and delivery["release"] == "BLOCKED" and delivery["endpoint"] == clients.routes.ENDPOINT)
    require(all(delivery[k] == settings[k] for k in ("wire", "sdk", "pcr0")))
    rows = delivery["routes"]
    require(len(rows) == 4 and {r["route"] for r in rows} ==
            {"/prove/" + key.removesuffix(".key") for key in KEYS})
    require(all(r["dispatched"] is True and r["wire_header"] is True
                and r["permit_http"] == r["http"] == 200 and r["outcome"] == "received"
                for r in rows))


def run(wire, keys, binary_hash):
    settings = config(wire)
    work = Path.cwd()
    require(digest(work / "new-check") == binary_hash)
    for name, pin in KEYS.items():
        require(digest(keys / name) == pin)
    delivery, status = collect(work, settings)
    report = dict(schema=1, delivery=delivery, verification=None, synthetic_delivery_verified=False,
                  release="BLOCKED", release_authorized=False)
    if status == 0:
        complete(delivery, settings)
        report["verification"] = verifier.run(SimpleNamespace(
            keys=keys, verifier_sha256=binary_hash, responses=work / "replies", self_test=False))
        report["synthetic_delivery_verified"] = True
    return report, status


if __name__ == "__main__":
    os.umask(0o077)
    try:
        require(len(sys.argv) == 4)
        result, code = run(sys.argv[1], Path(sys.argv[2]), sys.argv[3])
    except (OSError, KeyError, TypeError, RecursionError, ValueError, subprocess.SubprocessError):
        sys.exit("Hosted check incomplete. Check for prior dispatches before repeating. Release blocked.")
    print(json.dumps(result, indent=2, sort_keys=True))
    sys.exit(code)
