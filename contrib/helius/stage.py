"""Stage pinned public inputs for the two upstream tests. Run inside check.sh."""
import hashlib
import json
from pathlib import Path
import sys
import urllib.request

LOCKS = Path("privacy-rings/prover/server/prover/provingkeys")
CANDIDATE = Path("privacy-rings/prover/prover-server/tests/fixtures/runtime_transfer_keys.json")
CDN = "https://d3gbdb0egjwcw9.cloudfront.net/proving-keys/db72024bf9791588/"
EDDSA = "transfer_eddsa_ring_1_2"
REQUESTS = {
    "transfer_ring_1_2": "265b455c692ec960e3ca1944957fe15208964db8113c29d628a96f930c1f7897",
    "transfer_ring_2_4": "40ed8d69e1b600fbed798c138c25d3e39f2f96bfd7104e8175b6490a537f0ec5",
    "transfer_ring_3_4": "0269f88013b309d7633d115016b255f7da1f769a5721c6ec20c8b493ec37eabd",
    EDDSA: "1dc2eecd84e72ccd8ff277b64aac8fefdb71a85009722acfb7a7c3743ca14e4e",
}


def require(ok):
    if not ok:
        raise ValueError("unexpected public artifact")


def checked(data, digest, size):
    require(len(data) == size and hashlib.sha256(data).hexdigest() == digest)
    return data


def pinned(path, digest, size=None):
    require(path.is_file() and not path.is_symlink())
    if size is None:
        size = path.stat().st_size
        require(0 < size <= 1_048_576)
    with path.open("rb") as stream:
        return checked(stream.read(size + 1), digest, size)


def write(target, data):
    with target.open("xb") as stream:
        stream.write(data)


def manifests():
    source = json.loads(pinned(LOCKS / "proving-keys.lock",
                              "fbb354d491b594700bf9a78fd743b7b7077159d06f068d6bdbecaf86b424f103"))
    served = json.loads(pinned(LOCKS / "zopro-keys.lock",
                              "25c7c74bc70b9ffc93445fe52c0a27bab25c4ed1962dda184498e39a35168ae8"))
    additions = json.loads(CANDIDATE.read_bytes())
    require(served["baseUrl"] == CDN and len(served["keys"]) == 91)
    require(set(additions) == {n + ".key" for n in REQUESTS if n != EDDSA})
    require(not (additions.keys() & served["keys"].keys()))
    candidate = served["keys"] | additions
    for name in REQUESTS:
        key = name + ".key"
        entry = candidate[key]
        require(entry["file"] == name + ".zopro" and 0 < entry["size"] < 32 * 1024**2)
        require(entry["key_sha256"] == source["keys"][key]["sha256"])
    return source["keys"], candidate


def inputs(keys):
    source, _ = manifests()
    for name, digest in REQUESTS.items():
        key = name + ".key"
        request = pinned(Path("inputs") / (key + ".request"), digest)
        write(Path("stage") / (name + ".json"), request)
        if name != EDDSA:
            pin = source[key]
            write(Path("gnark") / key, pinned(keys / key, pin["sha256"], pin["size"]))
            shape = "ring-" + name.removeprefix("transfer_ring_").replace("_", "x")
            write(Path("requests") / (shape + ".json"), request)


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None


def artifacts():
    _, candidate = manifests()
    for name in REQUESTS:
        entry = candidate[name + ".key"]
        file, digest, size = entry["file"], entry["sha256"], entry["size"]
        if name == EDDSA:
            with urllib.request.build_opener(NoRedirect()).open(CDN + file, timeout=90) as stream:
                data = checked(stream.read(size + 1), digest, size)
        else:
            shape = "ring-" + name.removeprefix("transfer_ring_").replace("_", "x")
            data = pinned(Path("dump") / shape / file, digest, size)
        write(Path("stage") / file, data)
        print(file, size, digest)


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "inputs":
        inputs(Path(sys.argv[2]))
    elif sys.argv[1:] == ["artifacts"]:
        artifacts()
    else:
        sys.exit("Run contrib/helius/check.sh")
