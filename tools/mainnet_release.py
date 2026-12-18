#!/usr/bin/env python3
"""GHOST slot 477906333. The default action reads public state and previews metadata."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import time
import urllib.request

sys.dont_write_bytecode = True
from check_mainnet import AUTHORITY, PROGRAM, VERIFY_HASH, require, rpc

ROOT = Path(__file__).resolve().parents[1]
REPO = "https://github.com/sicutdeusvult/ghost-amm"
REV = "3eabdc558c47d664d4ed8c4dc5bd6998e3dcbc6a"
PDA = "6GZxM3ixR7ZWDzKeymfw15j9qo8g1KATe76XMrD4AbgF"
VERIFY_PROGRAM = "verifycLy8mB96wd9wqq3WDXQwM4oU6r42Th37Db9fC"
BUILD = ["--workspace-path", "deployments/mainnet/program",
         "--library-name", "ghost_ring_mainnet", "--arch", "v3"]
DIGESTS = {
    "security": "9f789fb91e89395d558852ffc4a8b7e5723bd5806f16cc48cb8f2f791bcb7c10",
    "idl": "afe7d9a660bf6e05f740efdf9610557d9db9e8d16a0e135df4a1a75962729f7a",
}
URL = os.environ.get("GHOST_RPC_URL") or "https://api.mainnet-beta.solana.com"
STATUS = "https://verify.osec.io/status/" + PROGRAM


def run(cmd, capture=False, **kwargs):
    return subprocess.run(cmd, check=True, cwd=ROOT, text=True, capture_output=capture, **kwargs).stdout


def preflight(reporting=False):
    run([sys.executable, "-B", "tools/check_mainnet.py"] + (["--require-reporting"] if reporting else []))


def metadata(action, seed):
    data = (ROOT / "deployments/mainnet/metadata" / (seed + ".json")).read_bytes()
    require(hashlib.sha256(data).hexdigest() == DIGESTS[seed], "The reviewed " + seed + " file changed.")
    if seed == "security":
        require(json.loads(data)["source_revision"] == REV, "Source revision differs.")
    cmd = ["node", "tools/pmp/ring_metadata.mjs", action, seed]
    if action == "publish":
        cmd += ["--confirm", DIGESTS[seed]]
    run(cmd)


def authority_path():
    value = os.environ.get("GHOST_AUTHORITY_KEYPAIR", "")
    require(Path(value).is_absolute(), "Set GHOST_AUTHORITY_KEYPAIR to a local absolute filename.")
    path = Path(value).resolve()
    require(ROOT not in path.parents and path.is_file(), "Keep the signing file outside the repository.")
    require(run(["solana-keygen", "pubkey", str(path)], True).strip() == AUTHORITY,
            "The local signer does not match the upgrade authority.")
    return str(path)


def verification_account():
    return rpc("getAccountInfo", [PDA, {"commitment": "finalized", "encoding": "base64"}])["value"]


def require_pda():
    record = verification_account()
    require(record and record["owner"] == VERIFY_PROGRAM and record["executable"] is False,
            "No finalized verification record for this authority. Wait for finality or check the upload.")
    text = run(["solana-verify", "get-program-pda", "-u", URL, "--program-id", PROGRAM,
                "--signer", AUTHORITY], True)
    fields = dict(line.split(": ", 1) for line in text.splitlines() if ": " in line)
    wanted = {"Program Id": PROGRAM, "Signer": AUTHORITY, "Git Url": REPO, "Commit": REV,
              "Deployed Slot": "477906333", "Version": "0.6.1"}
    require(all(fields.get(k) == v for k, v in wanted.items()) and json.loads(fields["Args"]) == BUILD,
            "Verification record differs from the reviewed build. No job submitted.")
    print(text)


def verifier():
    require(run(["solana-verify", "--version"], True).strip() == "solana-verify 0.6.1",
            "Use solana-verify 0.6.1 for these pinned parameters.")
    preflight()
    require(run(["solana-verify", "get-program-hash", PROGRAM, "-u", URL], True).strip() == VERIFY_HASH,
            "Solana Verify computed a different program hash.")


def status():
    with urllib.request.urlopen(STATUS, timeout=30) as resp:
        info = json.load(resp)
    print(json.dumps({key: info.get(key) for key in ("is_verified", "repo_url", "commit",
          "on_chain_hash", "executable_hash", "last_verified_at")}, indent=2))
    require(info.get("is_verified") is True and info.get("on_chain_hash") == VERIFY_HASH
            and info.get("executable_hash") == VERIFY_HASH and info.get("commit") == REV
            and info.get("repo_url") in (REPO, REPO + ".git"),
            "The public verifier has not confirmed this exact release.")


def main(action):
    if action == "plan":
        preflight(True)
        print(f"Source  {REPO}/commit/{REV}\nSolana Verify args  {' '.join(BUILD)}", flush=True)
        for seed in DIGESTS:
            metadata("plan", seed)
    elif action == "verify":
        verifier()
        require(verification_account() is None, "A verification record already exists. Inspect it before any update.")
        path = authority_path()
        print(f"Approve only if both hashes equal {VERIFY_HASH}.", flush=True)
        run(["solana-verify", "verify-from-repo", REPO, "-u", URL, "--program-id", PROGRAM,
             "--commit-hash", REV, *BUILD, "--keypair", path])
        # A mismatch or a declined prompt can still give CLI exit status zero.
        for _ in range(12):
            if verification_account() is not None:
                break
            time.sleep(3)
        require_pda()
    elif action == "submit":
        verifier()
        require_pda()
        run(["solana-verify", "remote", "submit-job", "-u", URL, "--program-id", PROGRAM,
             "--uploader", AUTHORITY])
    elif action in DIGESTS:
        preflight(action == "security")
        authority_path()
        metadata("plan", action)
        print("Review the plan above. This creates a canonical mainnet account and spends SOL for rent and fees.")
        require(input(f"Type {action} to publish, or press Enter to cancel: ") == action, "Cancelled.")
        metadata("publish", action)
    elif action == "check":
        preflight(True)
        for seed in DIGESTS:
            metadata("check", seed)
        status()
        print("Public verification and both canonical records match this release.")
    elif action == "status":
        status()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", nargs="?", default="plan",
                        choices=["plan", "verify", "submit", "security", "idl", "check", "status"])
    try:
        main(parser.parse_args().action)
    except subprocess.CalledProcessError:
        sys.exit("Command failed. Check the preceding result and finalized accounts before retrying.")
    except (OSError, EOFError):
        sys.exit("Could not access a required tool, file, terminal or endpoint. Check the release guide.")
    except (ValueError, KeyError) as error:
        sys.exit(str(error))
