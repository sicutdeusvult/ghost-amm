# Checking the full V70 worker report

The [validator](v70_result.py) runs offline on the operator's machine. It recognizes
the [0944461 candidate](../../docs/evidence/worker-0944461.json) only. It does
not execute the archive. The included tests generate **simulated transcripts**.
The [first operator report](../../docs/evidence/worker-0944461-v70.json) records
the 25-transaction result for the original candidate. It contains no
`harness` field, so it does not establish that the updated WSL launcher ran.

## Original workspace replay on 20 December 2026

The [second operator report](../../docs/evidence/2026-12-20-v70-replay.json)
preserves the JSON from the final `GHOST_RESULT` line. The outer fields
record the [nine input checks](../../docs/RELEASE_INPUTS.md), matched owner,
worker archive and local prerequisites. Inside `evidence`, `source` identifies
the worker and `harness.source` identifies the updated rehearsal code. Their
review manifests have different digests. The two runs agree on the worker
archive, both executable hashes and all 23 summary fields, including the
gnark warning and zero submissions on recovery.

The regression test compares that public record with the pinned values.
It has no access to the private files or ledger. Both reports retain
`independently_verified: false` and `release: BLOCKED`.

## Collect and check on the original machine

From the repository root, use the [candidate instructions](CANDIDATE.md) for
the CI ZIP, the V70 and V62A projects and the public GHOST values document.
Use a trusted Linux account. Do not supply a signing key. The rehearsal
fetches public artifacts before starting the private validator.

```bash
(
  set -euo pipefail
  umask 077
  output=$(mktemp "$HOME/ghost-v70-stdout.XXXXXXXX")
  trap 'rm -f -- "$output"' EXIT
  bash ops/settlement/replay-candidate.sh "$CI_ZIP" "$V70" "$V62A" "$PUBLIC_VALUES" >"$output"
  /usr/bin/python3 -I -B ops/settlement/v70_result.py "$CI_ZIP" <"$output"
)
```

With a complete, privately captured stdout transcript already on disk, run
only the last Python command with the same archive and transcript. This also
accepts the exact distributed `ghost-v70-0944461.zip` in place of the CI ZIP
when checking output from that package. Keep stderr separate. Leave out
shell prompts, extra status text and terminal wrapping. Never upload raw
output, wallet files, project inputs, worker state or a ledger.

## Meaning of the result

Exit 0 prints a fixed-schema JSON record. Exit 2 reports a check failure
without printing the private text or file paths. The checker requires the
expected ZIP digest, wrapper checks, validator startup, historical per-key
gnark diagnostics, 25 transaction rows in order, sell interruption and
recovery markers, the exact 23-field summary and the launcher exit code.
A public 15-transaction deposit check or a previous summary by itself
cannot satisfy these checks.

The `sha256` object records expected source manifest and executable pins.
Only the supplied archive digest is computed by this checker. The launcher
checks the executable hashes. The transcript does not cryptographically
bind that archive to the run. A changed or fabricated log can misrepresent
what ran. Treat the result as an **operator report**. Independently replay
the ledger and verify the build before relying on it. The historical gnark
warning remains recorded, and the release field stays `BLOCKED`.

An integrating launcher can call `validate(stdout_bytes, archive_path,
exit_code=child.returncode)` on the unmodified stdout from
`tools/proof-review/settlement.py` or the whole public wrapper. Use the
actual child exit status. Missing output or mismatches raise `ValueError`.
The parser accepts at most 512 KiB. No signatures, slots, operator paths,
host names, raw messages or variable input fields are copied to the report.

Run the fixture tests from the repository root with
`/usr/bin/python3 -I -B ops/settlement/test_v70_result.py`.

## WSL retry using an existing distribution

The [WSL launcher](wsl.py) reads the original `ghost-v70-checked.zip` as data.
It checks both ZIP digests before using the worker archive. It never executes
the old embedded Python script. It fetches the pinned b147ae2 harness, checks
its manifest, and verifies both installed Linux binaries. The harness reads
each dependency archive into memory once and checks the combined digest of
all 57 extracted files before starting Agave. Error messages identify the
archive stage, without printing its members. A mismatch stops the test.

From the directory containing the ZIP, supply the absolute path to the
checked-out script on your own Ubuntu account. Use the original public
`~/ghost-values.txt` and the two project directories. Never supply a wallet.

```bash
/usr/bin/python3 -I -B "$SCRIPT" --check-archive-only
/usr/bin/python3 -I -B "$SCRIPT" "$V70" "$V62A"
```

The first command is optional. The second runs the isolated rehearsal and
checks the direct subprocess output and exit status. In the operator report
`source` and `sha256` refer to the original 0944461 worker build. The separate
`harness` object records the updated test sources. Only share the sanitized
final JSON. A successful local run still leaves release blocked.
