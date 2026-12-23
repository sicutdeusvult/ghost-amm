# How to check what this repository says

The [local settlement guide](LOCAL_SETTLEMENT.md) adds a way to exercise the compiled service,
client, recovery and pool proofs without the historical validator workspace. The
[review packet](AUDIT_SCOPE.md) lists the evidence still needed before launch.

Three depths. The first takes minutes and needs nothing but Python, Node and Rust. The second reads the ledger.
The third runs the gates and takes hours and a prepared machine.

## 1. The tree, in minutes

Run these from the top of the repository.

**No key and no secret is in it.**

```bash
python3 tools/scan_secrets.py . --allow tools/scan-allow.txt
```

It looks for private keys in PEM form, Solana key files, recovery phrases, addresses of nodes with a key in
them, web tokens, values given to names such as `KEY` or `SECRET`, and long base58 strings that are not marked
as the name of a transaction. `tools/scan-allow.txt` lists the places it finds that a person looked at, each
with the reason. The made-up keys in the launchpad's tests are among them.

**Check the historical sources and the current client separately.**

```bash
python3 tools/verify_tree.py
sha256sum --quiet -c docs/review.sha256
```

The verifier checks the V68A engine sources and all 90 historical V70 launchpad pins.
It reads 73 files from the current launchpad. For the other 17 it hashes the
original source embedded in the unchanged [V70 script](../gates/launchpad/ghost-launchpad-v70-a-launchpads-shape.sh).
The original instruction builder and opening flow are in `V70_FILE_03` and
`V70_FILE_23`. Their instruction, service and flow tests are in `V70_FILE_18`,
`V70_FILE_20` and `V70_FILE_28`. The original order page and the launch,
earlier-version and curve fixtures are in `V70_FILE_10`, `V70_FILE_29`,
`V70_FILE_38` and `V70_FILE_39`. The SDK upgrade preserves the engine notes, tests and guide in
`V70_FILE_11`, `V70_FILE_30`–`32` and `V70_FILE_34`, and the earlier web pages
in `V70_ANEW_00`, `V70_ANEW_04` and `V70_ANEW_05`. Reading them does not execute the script.

The verifier checks each of the 17 replacement files in `launchpad/` against
its own entry in [the review manifest](review.sha256). The second command
checks the entire manifest. Use an independently verified checkout and
manifest digest. The historical validator result covers the original client
only. Rehearse the updated client and worker together before release.

Two files of `engine/verifier` are not pinned by a digest: the verifying keys of the seeded test setup. The
gate makes that setup again on the machine it runs on and compares.

A digest is of bytes, so the files must be checked out as they are. Linux, macOS and WSL do that. On Windows,
clone with `git clone -c core.autocrlf=false`.

### Launchpad client and server checks

Run the focused tests from `launchpad/` after installing the locked dependencies.

```bash
npm run typecheck
npm test -- tests/ghost-engine-opening.test.ts tests/ghost-engine-flows.test.ts \
  tests/proof-budget.test.ts tests/relay.test.ts tests/upload-capacity.test.ts \
  tests/release-controls.test.ts tests/order-session.test.ts tests/relay-output.test.ts \
  tests/spr-{admission,budget,routes,timeout}.test.ts tests/rpc-budget.test.ts
```

The client reconstructs the opening accounts from the configured deployment,
creator and market. It reads the ledger before requesting a signature. The
program remains responsible for checking the proofs. The server admits
single-use permits for supported encrypted requests and keeps provider
dispatches separate from completed encrypted responses. Only the SDK can
read the inner result. Limits and tickets are local to one server process
and reset on restart. A scaled deployment needs coordinated accounting.

The wallet clears previous orders and payout facts on a session change.
Late replies can no longer replace the current order view. The SDK tests
use synthetic users, mocked providers and loopback requests. They cover
both encrypted envelopes and exact integer values in JSON replies.

The Rings relay admits the SDK's named indexer methods, health, attestation
and key discovery. Encrypted job polls require an accepted async submission
from the same client address for that circuit and wire version. This is a
local capacity control. Only the provider can authenticate a particular
job. A process restart or client network change may interrupt polling.
Check the original operation before considering any retry.

For rollout, test realistic wallet data sizes and slow mobile uploads
against the configured timeouts. Enforce upstream spending limits and
trusted client address handling at the deployment boundary. The local
request weights are engineering estimates. They do not predict billing.

The server bounds RPC concurrency and response bytes. It reserves free space
for SQLite when saving artwork locally. Existing images are retained. The
upload tests use disposable files. These checks cover launchpad storage
only. Settlement needs its own [dedicated volume](../ops/settlement/STORAGE_MONITOR.md).

**The service's client for a node passes its own tests.**

```bash
cd engine/host
cargo test --release --locked --test node_names -- --test-threads=1
```

Ten tests against a scripted node: two transactions in one slot, more than a thousand names, a name that comes
late, a node that is behind, a node that names a transaction its block does not hold, a node that was asked too
often, a node that stays away. The gates pin Rust 1.98.1. The first build compiles some six hundred crates.

`host/tests/signed_service.rs` is the run of the whole engine. It is not a test to start by hand: it needs the
validator, the pool's program file, the circuit tool and the provers, which a gate sets up around it.

**The launchpad type-checks and passes its own suite.**

```bash
cd launchpad
npm ci
npm run typecheck
npm test
```

The tests that need a ledger or a browser are skipped unless the gate's settings are there; the gate V70 runs
them.

## 2. The program on mainnet

[deployments/mainnet](../deployments/mainnet/README.md) gives the commands. They read from the ledger: that the
program is at its address, who may replace it, the slot it was last deployed in, the SHA-256 of the program
file, and the account of the ring's registration.

## 3. The gates

A gate is one shell file. It writes the sources of its step, builds them, starts a validator on loopback, runs
everything, and then runs a checker that shares no code with what it checks and reads only what the run left
behind. It ends with one line that says PASSED, or it stops and says why. It deploys nothing and uses no key of
anybody.

### What a gate needs

- Linux on x86-64. The gates were run in WSL 2 (Ubuntu) and in a Linux container.
- Rust 1.98.1 through `rustup`, `cargo build-sbf` with the platform tools v1.54, Python 3.8 or later.
- The validator of Agave 4.3.2: `solana-test-validator`. `GHOST_TEST_VALIDATOR` may name the binary.
- The shielded pool's local prover, answering on `127.0.0.1:3001`, with the proving keys of the ring circuits.
  A gate asks it for the digests of those keys and stops if they are not the ones the pool's SDK 0.10.0 pins.
- For a launchpad gate also Node 22.13 or later, Chrome, and the launchpad repository.
- A workspace folder, `~/ghost-amm-atomic-cpi.XXXXXX`, that holds the folder each earlier gate left: its
  *candidate*. A gate checks the seal of every candidate before it, back to the first.

### The newest two

```bash
# The engine. Its arguments: the workspace, and the candidate the gate V62A left in it.
bash gates/engine/ghost-atomic-cpi-v68a-ledger-by-names.sh \
     "$HOME/ghost-amm-atomic-cpi.XXXXXX" "$HOME/ghost-amm-atomic-cpi.XXXXXX/tokens-stay-v62a.XXXXXX"

# The launchpad. Its arguments: the workspace, the candidate of V62A, the launchpad repository, the phase-1
# file, a keys folder, and a file with the two values a program is built for.
bash gates/launchpad/ghost-launchpad-v70-a-launchpads-shape.sh \
     "$HOME/ghost-amm-atomic-cpi.XXXXXX" "$HOME/ghost-amm-atomic-cpi.XXXXXX/tokens-stay-v62a.XXXXXX" \
     /path/to/the/launchpad powersOfTau28_hez_final_15.ptau "$HOME/ghost-keys" "$HOME/ghost-values.txt"
```

The launchpad's newest gate was written against the engine of V62A. The gate that moves the launchpad to the
engine of V68A is not written yet.

On the operator's machine the engine gate took under half an hour.

### The chain, and what is missing from it here

Each engine gate seals the gates before it. The gate V68A ends with this line when every seal held:

    GHOST V68A SEALED V62A, V58A, V57A, V54B, V54A, V53A, V52A, V51A, V50A, V49B, V49A, V47A FIX1, V46E1,
    V46D5, V46D4, V46D3, V46D2, V46D1, V46C3, V46C2, V46C1, V46B3 FIX1, B2, B1 AND V45 BASELINE MATCHED

[gates/README.md](../gates/README.md) lists every gate in order. The gates from V46B3 FIX1 on are in this
repository. **The first three steps are not**: V45 FIX1, V46B1 and V46B2. They were made before the work this
repository records. The folders they leave hold the pool's program file, which every later gate takes from
them and pins by its SHA-256: a workspace made another way is accepted only if it holds the same file.

So today the chain can be run from its beginning only by somebody who has those first steps. What anybody can
do with this repository alone is depth 1 and depth 2, and read every gate: each holds, in full, what it built
and what it checked.

### What a passed gate does not say

A gate shows that what it tests behaved as written, on one machine, on one validator it started itself. It does
not show that the design is right, that the relations say what they are meant to say, or that anything holds on
a real network. Each gate's notes end with a section named "What it does not show".
