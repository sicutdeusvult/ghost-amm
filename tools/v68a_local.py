#!/usr/bin/env python3
"""Run the historical V68A seeded test in one private Linux network namespace."""
import argparse
from contextlib import contextmanager
import hashlib
import http.client
import json
import os
from pathlib import Path
import re
import runpy
import shutil
import socket
import subprocess
import sys
import tempfile
import time
from types import SimpleNamespace

HELPER = "9c434c8e11df56eb466d791ca2c274e4b4c47bcf5f635143372d681f316b84b6"
CHECKER = "f278576486078d05329f5396fdd4d195150a0326949c0873904dfe4a35ff680d"
AGAVE = "2fd7df7d451004a21cfc617aa29715f3f3e38362717dbc11570640f86caabba5"
XARK = "601877774fddc659c403e90fdce3c9d95e793bda41576d64a5df2e8c559751e5"
GATE = Path("gates/engine/ghost-atomic-cpi-v68a-ledger-by-names.sh")
TOOLCHAIN = "1.98.1-x86_64-unknown-linux-gnu"
# The gate starts Xark through env -i. Set the compiler stack in Cargo's
# disposable home, leaving the gate, operator settings and archive untouched.
CARGO_CONFIG = """[net]
offline = true
[build]
jobs = 2
[env]
RUST_MIN_STACK = { value = "16777216", force = true }
"""
PASS = "GHOST V68A THE LEDGER BY NAMES PASSED -- LOCAL VALIDATOR ONLY, SEEDED TEST KEYS."
MATCH = "GHOST V68A THE LEDGER BY NAMES RECONCILIATION MATCHED -- LOCAL CHECKER ONLY"
SEEDED = "PASSED_LOCAL_VALIDATOR_SEEDED_KEYS"


def need(ok, reason):
    if not ok:
        raise SystemExit(reason)


def regular(file):
    return file.is_file() and file.resolve() == file.absolute()


def directory(path):
    return path.is_dir() and path.absolute() == path.resolve()


def digest(file):
    need(regular(file), "Expected an ordinary file without links.")
    h = hashlib.sha256()
    with file.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()


def verified_script(choices, expected, target):
    for path in choices:
        if regular(path) and path.stat().st_size <= 2**20:
            raw = path.read_bytes()
            if hashlib.sha256(raw).hexdigest() == expected:
                target.write_bytes(raw)
                return runpy.run_path(str(target))
    raise SystemExit("Missing or mismatched " + target.name)


def validator_path(candidate, given):
    home = Path.home()
    if given:
        choices = [given.absolute()]
    else:
        suffix = "agave/solana-release/bin/solana-test-validator"
        choices = [candidate.parent / suffix, home / suffix]
        choices.extend(candidate.parent.glob("*/" + suffix))
        choices.extend(home.glob(".local/share/solana/install/releases/*/solana-release/bin/solana-test-validator"))
    for v in choices:
        if regular(v) and os.access(v, os.X_OK) and digest(v) == AGAVE:
            return v
    raise SystemExit("Matching Agave 4.3.2 validator missing.")


def archive(candidate, validator, audit):
    need(directory(candidate) and candidate.parent.parent == Path.home() and
         re.fullmatch(r"ghost-amm-atomic-cpi\.[a-zA-Z0-9]+", candidate.parent.name) and
         re.fullmatch(r"tokens-stay-v62a\.[a-zA-Z0-9]+", candidate.name),
         "Expected the original V62A directory under the Linux home.")
    chain = audit["chain"](candidate)
    need(all(directory(p) and re.fullmatch(r"[a-zA-Z0-9.-]+", p.name) for p in chain),
         "Invalid predecessor directory.")
    checks = {}
    audit["inspect_candidate"](candidate, checks)
    need(all(checks.values()), "Archived inventory failed: " +
         ", ".join(sorted(k for k, v in checks.items() if not v)))
    need(audit["validator_matches"](candidate, validator), "Validator record mismatch.")
    need(digest(candidate / "tools/xark") == XARK, "Archived Xark digest mismatch.")
    need(digest(GATE) == audit["GATES"][str(GATE)], "V68A gate digest mismatch.")
    return chain + [candidate]


def runtime_mounts(candidate, output, audit, validator):
    """Use the archived absolute names only inside the private mount namespace."""
    folders = archive(candidate, validator, audit)
    w = candidate.parent
    rust = Path.home() / ".rustup/toolchains" / TOOLCHAIN
    rustup = Path.home() / ".cargo/bin/rustup"
    need(directory(rust) and regular(rustup) and os.access(rustup, os.X_OK),
         "Need the local 1.98.1 toolchain and rustup.")
    need(any((rust / "lib/rustlib/wasm32-unknown-unknown/lib").glob("libstd-*.rlib")),
         "Missing Rust 1.98.1 wasm32-unknown-unknown standard library.")
    registry = w / "cargo/registry"
    need(all(directory(registry / n) for n in ("index", "cache")),
         "Missing original Cargo registry cache or index.")
    for name in ("cargo/registry", "home", "host/target"):
        (output / name).mkdir(parents=True)
    (output / "cargo/config.toml").write_text(CARGO_CONFIG)
    mounts = ["--bind", str(output), str(w)]
    for p in folders:
        mounts += ["--ro-bind", str(p), str(p)]
    for n in ("index", "cache"):
        mounts += ["--ro-bind", str(registry / n), str(registry / n)]
    mounts += ["--ro-bind", str(rust), "/rustup/toolchains/" + TOOLCHAIN,
               "--ro-bind", str(rustup), "/tools/rustup",
               "--ro-bind", str(GATE.absolute()), "/tools/gate.sh",
               "--ro-bind-try", "/etc/alternatives", "/etc/alternatives"]
    return mounts


def sandbox(stage, candidate, mounts, ticks):
    cmd = ["/usr/bin/bwrap", "--unshare-all", "--die-with-parent", "--new-session"]
    for p in ("/usr", "/bin", "/lib", "/lib64"):
        cmd += ["--ro-bind", p, p]
    cmd += ["--dev", "/dev", "--proc", "/proc", "--tmpfs", "/tmp",
            "--dir", "/tools", "--ro-bind", str(stage), "/spr"]
    env = dict(PATH="/usr/bin:/bin", HOME="/tmp", GOMAXPROCS="2", LANG="C.UTF-8")
    if candidate:
        env.update(HOME=str(Path.home()), PATH="/rustup/toolchains/" + TOOLCHAIN + "/bin:/tools:/usr/bin:/bin",
                   RUSTUP_HOME="/rustup", RUSTUP_TOOLCHAIN="1.98.1", RUSTUP_AUTO_INSTALL="0",
                   GHOST_TEST_VALIDATOR="/spr/solana-test-validator", GHOST_V68A_TICKS_PER_SLOT=str(ticks))
        cmd += ["--dir", str(Path.home())] + mounts
    cmd += ["--chdir", "/tmp", "--", "/usr/bin/python3", "-I", "-B", "-u", "-c",
            "import runpy; runpy.run_path('/spr/runner.py')['inside']()"]
    rc = subprocess.run(cmd, env=env, stdin=subprocess.DEVNULL,
                        timeout=10800 if candidate else 360).returncode
    return 128 - rc if rc < 0 else rc


@contextmanager
def active_prover(root, audit, helper):
    args = SimpleNamespace(spr_dir=root, spr_only=True, check_prover=False)
    need(audit["inventory"](args)["inventory_ok"], "Staged public files changed.")
    cmd = [str(root / "prover"), "start", "--auto-download=false",
           "--keys-dir", str(root / "keys") + "/", "--prover-address", "127.0.0.1:3001",
           "--metrics-address", "127.0.0.1:9998"]
    for key in audit["KEYS"]:
        cmd += ["--serve", key[:-4]]
    cmd += ["--preload-circuits", helper["PRELOAD"]]
    log = Path("/tmp/prover.log")
    with log.open("xb") as stream:
        proc = subprocess.Popen(cmd, stdout=stream, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL)
    try:
        until = time.monotonic() + 120
        while time.monotonic() < until:
            need(proc.poll() is None, "Prover stopped during startup.")
            try:
                audit["prover_get"]("/ready")
                loaded, warning = helper["log_checks"](log.read_bytes())
                if loaded:
                    break
            except audit["FAILURES"]:
                pass
            time.sleep(0.5)
        else:
            raise SystemExit("Prover readiness or preload timed out.")
        args.check_prover = True
        need(audit["inventory"](args)["inventory_ok"], "Prover health or key metadata failed.")
        print("Prover ready, four keys loaded and verified.")
        if warning:
            print("gnark version warning remains open.")
        yield warning
        need(proc.poll() is None, "Prover exited before completion.")
    finally:
        if proc.poll() is None:
            proc.terminate()
            try:
                proc.wait(timeout=8)
            except subprocess.TimeoutExpired:
                proc.kill()
                proc.wait()


def probe_pair(validator, directory, audit):
    """Check fresh Agave and SPR readiness in the same private network."""
    def hash58(data):
        digest = hashlib.sha256(data).digest()
        n, out = int.from_bytes(digest, "big"), ""
        while n:
            n, digit = divmod(n, 58)
            out = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"[digit] + out
        return "1" * (len(digest) - len(digest.lstrip(b"\0"))) + out

    def rpc(method):
        conn = http.client.HTTPConnection("127.0.0.1", 19789, timeout=3)
        try:
            params = [{"commitment": "processed"}] if method == "getSlot" else []
            body = json.dumps(dict(jsonrpc="2.0", id=1, method=method, params=params))
            conn.request("POST", "/", body, {"Content-Type": "application/json"})
            response = conn.getresponse()
            obj = json.loads(response.read(4096))
            if response.status != 200 or obj["id"] != 1 or "error" in obj:
                raise ValueError()
            return obj["result"]
        finally:
            conn.close()

    proc, ledger = None, directory / "ledger"
    failures = (OSError, KeyError, TypeError, ValueError, RecursionError, http.client.HTTPException)
    try:
        if {name for _, name in socket.if_nameindex()} != {"lo"} or any(directory.iterdir()):
            raise SystemExit("Require isolated loopback and an empty ledger workspace.")
        env = dict(HOME=str(directory), TMPDIR=str(directory), PATH="/usr/bin:/bin", LANG="C.UTF-8")
        cmd = [validator, "--ledger", ledger, "--quiet", "--bind-address", "127.0.0.1",
               "--rpc-port", "19789", "--gossip-port", "20344", "--dynamic-port-range", "20400-20600",
               "--faucet-port", "19954", "--faucet-per-request-sol-cap", "0", "--faucet-per-time-sol-cap", "0",
               "--mint", hash58(b"ghost-v68a-keyless-local-genesis-mint"), "--warp-slot", "64", "--ticks-per-slot", "64"]
        proc = subprocess.Popen(cmd, cwd=directory, env=env, stdin=subprocess.DEVNULL,
                                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        deadline, first = time.monotonic() + 90, None
        while time.monotonic() < deadline:
            if proc.poll() is not None:
                raise SystemExit("Validator stopped during startup.")
            time.sleep(0.5)
            try:
                slot = rpc("getSlot")
                if type(slot) is not int or slot < 64 or rpc("getHealth") != "ok":
                    continue
                first = first or slot
                if slot > first:
                    break
            except failures:
                continue
        else:
            raise SystemExit("Validator readiness or slot progress timed out.")
        if rpc("getVersion")["solana-core"] != "4.3.2":
            raise SystemExit("Unexpected validator release.")
        if rpc("getGenesisHash") != hash58((ledger / "genesis.bin").read_bytes()):
            raise SystemExit("Local genesis mismatch.")
        audit["prover_get"]("/ready")
        if not audit["prover_pins"](audit["prover_get"]("/proving-keys")) or proc.poll() is not None:
            raise SystemExit("Joint readiness failed.")
        return dict(validator_ready=True, fresh_genesis=True, slots_advanced=True, prover_pins_concurrent=True)
    except failures:
        raise SystemExit("Local validator and prover check failed.") from None
    finally:
        if proc is not None and proc.poll() is None:
            proc.terminate()
            try:
                proc.wait(timeout=10)
            except subprocess.TimeoutExpired:
                proc.kill()
                proc.wait()


def verify_result(candidate):
    e = candidate / "evidence"
    manifest = e / "v68a-results.sha256"
    need(regular(manifest), "Missing or linked result manifest.")
    files = set()
    for row in manifest.read_text().splitlines():
        need(re.fullmatch(r"[a-f0-9]{64}  .+", row), "Malformed result manifest.")
        name = row[66:]
        path = candidate / name
        need(not Path(name).is_absolute() and ".." not in Path(name).parts and name not in files
             and digest(path) == row[:64], "Result digest mismatch.")
        files.add(name)
    required = {"evidence/gate-status.json", "evidence/postcheck.txt", "evidence/validator.json",
                "evidence/service-run.txt", "ledger/genesis.bin", "sbf/ghost_atomic_cpi_gate.so"}
    need(required <= files, "Missing sealed evidence.")
    need(MATCH in (e / "postcheck.txt").read_text().splitlines(), "Reconciliation missing.")
    status = json.loads((e / "gate-status.json").read_text())
    need(status["suite_revision"] == "V68A" and status["release"] == "BLOCKED" and
         status["signed_ledger_run"] == status["the_ledger_by_names"] == SEEDED and
         status["all_final"] is True and status["transactions"] == 87 and
         status["transactions_that_succeeded"] == 65 and
         len(status["transactions_that_failed_on_the_ledger"]) == 22 and
         status["tests_of_the_client_for_a_node_that_passed"] == 10 and
         status["markets"] == 3 and status["orders"] == dict(from_shielded_notes=8,
             by_public_deposit=10, filled=13, paid_back=5), "Unexpected V68A result.")
    need(json.loads((e / "validator.json").read_text())["sha256"] == AGAVE and
         status["program_sha256"] == digest(candidate / "sbf/ghost_atomic_cpi_gate.so"),
         "Unexpected validator or application digest.")
    proofs = list(e.glob("verify-*.txt"))
    need(len(proofs) == 31 and all("evidence/" + p.name in files and "Proof verified" in p.read_text()
                                  for p in proofs), "Unverified application proofs.")
    return dict(v68a_seeded_test_passed=True, markets=status["markets"], orders=status["orders"],
                finalized=status["transactions"], expected_ledger_failures=22,
                application_proofs=len(proofs), reconciliation=True,
                python_retry=(e / "python-ended-by-the-system.txt").exists(),
                manifest_sha256=digest(manifest))


PHASES = {
    "GHOST V68A SEALED V62A": "Archived checks passed",
    "GHOST V68A building the market": "Building market and refund circuits",
    "GHOST V68A building the service": "Building service and synthetic genesis",
    "GHOST V68A testing the client": "Testing the node client",
    "GHOST V68A starting the pinned": "Starting local validator",
    "GHOST V68A VALIDATOR READY": "Running synthetic transactions",
    "GHOST V68A local validator stopped": "Verifying application proofs",
    "GHOST V68A the checker reads": "Reconciling the ledger",
}


BUILD_ERRORS = {
    "missing_offline_package": r"no matching package|failed to download|offline mode|offline was specified",
    "cargo_lock": r"blocking waiting for file lock|cannot lock",
    "write_denied": r"permission denied|read-only file system",
    "disk_full": r"no space left on device|disk quota exceeded",
    "missing_file": r"no such file or directory|not found in",
    "missing_target": r"can't find crate for .(?:core|std).|target may not be installed",
    "linker": r"linking with|linker .+ not found|rust-lld: error",
    "rust_compile": r"could not compile|error\[e[0-9]{4}\]",
    "compiler_crash": r"internal compiler error|compiler unexpectedly panicked|rustc-ice|rustc-LLVM ERROR",
    "fatal_signal": r"\bSIG(?:SEGV|BUS|ILL|ABRT|FPE|TRAP|SYS|XCPU|XFSZ)\b|segmentation fault|illegal instruction|bus error",
    "stack_overflow": r"stack overflow|overflowed its stack",
    "rustc_interrupted": r"rustc interrupted by SIG[A-Z]+",
    "resource_limit": r"resource temporarily unavailable|too many open files|file too large|failed to spawn",
    "io_error": r"input/output error|failed to write|failed to create|failed to read",
    "spawn_failed": r"could not execute process|never executed|failed to execute process",
    "process_killed": r"\bkilled\b|sigkill|signal: 9\b",
    "allocation_failed": r"out of memory|memory allocation of \d+ bytes failed|cannot allocate memory",
    "wasm_rejected": r"wasm trap|failed to parse webassembly|unsupported wasm|invalid wasm",
    "cargo_failed": r"cargo build of the circuit failed|could not run cargo|failed to run custom build",
    "panic": r"panicked at|thread .+ panicked",
    "xark_error": r"(?m)^xark:",
}


def tail(path):
    if not regular(path):
        return b""
    with path.open("rb") as stream:
        stream.seek(max(0, os.fstat(stream.fileno()).st_size - 65536))
        return stream.read(65536)


def cargo_failure(raw):
    """Keep process diagnostics separate from the exit status of the enclosing gate."""
    text = raw.decode("utf-8", "replace")
    result = {}
    if "could not compile" in text:
        result["crate"] = "other_or_unknown"
        for crate, label in (("ghost-amm-note-binding", "circuit"), ("spr-circuit", "spr-circuit")):
            if f"could not compile `{crate}`" in text:
                result["crate"] = label
                break
    suggestion = re.search(r"\bRUST_MIN_STACK=([0-9]{1,10})\b", text)
    if suggestion:
        result["suggested_stack_bytes"] = int(suggestion[1])
    for label, pattern in (
        ("signal", r"\bsignal: *([0-9]{1,3})\b"),
        ("exit_status", r"\bexit (?:status|code): *([0-9]{1,3})\b"),
        ("os_error", r"\bos error ([0-9]{1,4})\b"),
    ):
        values = sorted({int(n) for n in re.findall(pattern, text, re.I)})
        if values:
            result[label] = values[:8]
    if "process didn't exit successfully" in text:
        result["child_failed"] = True
        if re.search(r"(?m)process didn't exit successfully: `(?:[^\n` ]*/)?rustc ", text):
            result["rustc_failed"] = True
    return result


def build_report(work):
    """Allowlisted measurements only. Never return log contents, paths or environment."""
    roots = list(work.glob("ledger-by-names-v68a.*"))
    if len(roots) != 1 or not directory(roots[0]):
        return {"candidate_found": False}
    root = roots[0]
    evidence = root / "evidence"
    report = {}
    data = tail(work / "gate.log")
    for folder, label in (("circuit", "market"), ("refund", "refund")):
        log = evidence / ("build-" + folder + ".txt")
        if not regular(log):
            continue
        raw = tail(log)
        data += b"\n" + raw
        target = root / folder / "target"
        wasm = target / "xark-wasm"
        counts = {"host": 0, "wasm": 0}
        for kind, prefix in (("host", wasm), ("wasm", wasm / "wasm32-unknown-unknown")):
            deps = prefix / "release/deps"
            if directory(deps):
                counts[kind] = sum(1 for _ in deps.glob("*.rmeta"))
        report[label] = dict(
            log_bytes=log.stat().st_size,
            banner_only=raw == b"xark building circuit `ghost-amm-note-binding`\n",
            metadata_files=counts,
            wasm_written=regular(wasm / "wasm32-unknown-unknown/release/ghost_amm_note_binding.wasm"),
            circuit_written=regular(target / "xark/ghost-amm-note-binding/circuit.xbc"),
        )
        failure = cargo_failure(raw)
        if failure:
            report[label]["cargo"] = failure
    text = data.decode("utf-8", "replace")
    report["signals"] = [tag for tag, pattern in BUILD_ERRORS.items() if re.search(pattern, text, re.I)]
    report["rust_errors"] = sorted(set(re.findall(r"error\[(E[0-9]{4})\]", text)))[:10]
    return report


def show_build(work):
    try:
        print(json.dumps(build_report(work), sort_keys=True), flush=True)
    except (OSError, RuntimeError):
        print("Build counters unavailable.", flush=True)


def run_gate(candidate):
    w = candidate.parent
    print("Checking the original V62A workspace and 24 predecessors.")
    cmd = ["/bin/bash", "/tools/gate.sh", str(w), str(candidate)]
    log = w / "gate.log"
    phase = "Archived checks"
    heartbeat = time.monotonic() + 30
    with log.open("xb") as output, log.open("rb") as reader:
        proc = subprocess.Popen(cmd, cwd=w, stdout=output, stderr=subprocess.STDOUT,
                                stdin=subprocess.DEVNULL)
        while True:
            status = proc.poll()
            for raw in reader:
                line = raw.decode("utf-8", "replace").strip()
                for prefix, label in PHASES.items():
                    if line.startswith(prefix):
                        phase = label
                        print(phase)
            if status is not None:
                break
            if time.monotonic() >= heartbeat:
                print("Still running. " + phase)
                if phase == "Building market and refund circuits":
                    show_build(w)
                heartbeat = time.monotonic() + 30
            time.sleep(0.5)
    with log.open("rb") as stream:
        stream.seek(max(0, log.stat().st_size - 65536))
        text = stream.read().decode("utf-8", "replace")
    if status or PASS not in text.splitlines():
        if phase == "Building market and refund circuits":
            show_build(w)
        lines = re.findall(r"(?:stopped at line |gate.sh: line |<stdin>\", line )(\d+)", text)
        reason = " at line " + lines[-1] if lines else ""
        if any(s in text for s in ("offline was specified", "offline mode", "failed to download")):
            reason += " (check the archived Cargo cache)"
        if "No space left on device" in text:
            reason += " (out of disk space)"
        raise SystemExit(f"Gate stopped during {phase}{reason}, status {status}. Keep gate.log private.")
    found = list(w.glob("ledger-by-names-v68a.*"))
    need(len(found) == 1 and directory(found[0]), "Expected exactly one fresh V68A candidate.")
    return verify_result(found[0])


def inside():
    root = Path("/spr")
    need({name for _, name in socket.if_nameindex()} == {"lo"} and not Path("/mnt/c").exists(),
         "Private loopback unavailable.")
    for port in (3001, 9998):
        with socket.socket() as sock:
            sock.bind(("127.0.0.1", port))
    need(digest(root / "check.py") == CHECKER and digest(root / "prover_smoke.py") == HELPER,
         "Staged checker changed.")
    audit = runpy.run_path(str(root / "check.py"))
    helper = runpy.run_path(str(root / "prover_smoke.py"))
    validator = root / "solana-test-validator"
    need(digest(validator) == AGAVE, "Staged validator digest mismatch.")
    name = (root / "mode").read_text()
    if name != "probe":
        need(digest(Path("/tools/gate.sh")) == audit["GATES"][str(GATE)], "Gate digest mismatch.")
        need(digest(Path(name) / "tools/xark") == XARK, "Archived Xark digest mismatch.")
        for tool in ("rustc", "cargo"):
            version = subprocess.check_output([tool, "--version"], timeout=15, stderr=subprocess.DEVNULL)
            need(version.startswith((tool + " 1.98.1 ").encode()), "Expected Rust 1.98.1.")
        need(shutil.which("cc") and shutil.which("ld"), "Missing Linux compiler or linker.")
    with active_prover(root, audit, helper) as warning:
        if name == "probe":
            print("Checking the validator and prover on a disposable ledger.")
            with tempfile.TemporaryDirectory(dir="/tmp") as tmp:
                result = probe_pair(validator, Path(tmp), audit)
        else:
            result = run_gate(Path(name))
    result.update(gnark_version_warning=warning, release="BLOCKED", production_proofs_tested=False)
    print(json.dumps(result, indent=2, sort_keys=True))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--probe", action="store_true", help="Joint startup only, no transactions")
    mode.add_argument("--candidate", type=Path, help="Original V62A candidate for the synthetic gate")
    mode.add_argument("--diagnose", type=Path, help="Read counters and error categories from a prior output")
    parser.add_argument("--search", type=Path, help="Directory holding the public SPR files")
    parser.add_argument("--helpers", type=Path, default=Path("tools"), help="Directory containing prover_smoke.py")
    parser.add_argument("--validator", type=Path, help="Explicit path to the recorded Agave binary")
    parser.add_argument("--ticks", type=int, choices=[64, 128, 256, 512], default=128)
    args = parser.parse_args()
    if args.diagnose:
        output = args.diagnose.absolute()
        need(directory(output) and output.parent == Path.home() and
             re.fullmatch(r"ghost-v68a-[a-zA-Z0-9_-]+", output.name),
             "Use the original output directory under the Linux home.")
        print(json.dumps(build_report(output), indent=2, sort_keys=True))
        return 0
    need(args.search, "Supply --search for the public SPR files.")
    need(not args.probe or args.validator, "The probe needs --validator.")
    need(os.geteuid() and os.access("/usr/bin/bwrap", os.X_OK), "Use an ordinary Linux user with Bubblewrap.")
    os.umask(0o077)
    home, search = Path.home(), args.search.absolute()
    need(directory(home) and str(home).startswith("/home/") and directory(search) and search != Path("/"),
         "Use Linux home and an ordinary search directory.")
    candidate = args.candidate.absolute() if args.candidate else None
    with tempfile.TemporaryDirectory(dir=home) as tmp:
        stage = Path(tmp)
        helper = verified_script(args.helpers.glob("prover_smoke*.py"), HELPER, stage / "prover_smoke.py")
        audit = verified_script([Path("tools/settlement_inputs.py")], CHECKER, stage / "inventory.py")
        print("Checking Agave and local inputs.", flush=True)
        validator = validator_path(candidate, args.validator)
        target = stage / "solana-test-validator"
        shutil.copyfile(validator, target)
        need(digest(target) == AGAVE, "Validator copy mismatch.")
        target.chmod(0o500)
        mounts = []
        if candidate:
            output = Path(tempfile.mkdtemp(prefix="ghost-v68a-", dir=home))
            print("Private output under the Linux home: " + output.name, flush=True)
            mounts = runtime_mounts(candidate, output, audit, validator)
            print("Temporary offline Cargo configuration ready (RUST_MIN_STACK=16777216).", flush=True)
            print("Candidate inventory, toolchain paths and pinned executables matched.", flush=True)
        helper["stage"](search, stage)
        (stage / "mode").write_text(str(candidate) if candidate else "probe")
        shutil.copyfile(__file__, stage / "runner.py")
        print("Starting isolated runtime. Release remains BLOCKED.", flush=True)
        return sandbox(stage, candidate, mounts, args.ticks)


if __name__ == "__main__":
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        sys.exit(130)
    except (OSError, ValueError, KeyError, subprocess.SubprocessError) as exc:
        sys.exit("Local check stopped: " + type(exc).__name__)
