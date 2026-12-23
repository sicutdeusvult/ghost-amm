# Ghost AMM · 23 December 2026

## 23 December 2026 · Shielded pool v1.1

The [new pool and client](SPP_V11.md) rotated all four Ghost key digests.
Four local proofs passed with four negative controls. The attested v2 catalog
listed the EdDSA key and omitted the three program-authorized keys. The ring
remains inactive. The historical Rust worker stays disabled.

## 20 December 2026 · Original rehearsal

[Open the terminal](https://privacycash.fun/ghost-amm) · [Run the local checks](LOCAL_SETTLEMENT.md) · [Review the evidence](AUDIT_SCOPE.md)

**Original V70 build located and replayed.** The [operator's local run](evidence/2026-12-20-v70-replay.json)
passed all nine [file checks](RELEASE_INPUTS.md), including the deployed
program, platform owner and both proving projects. The worker archive and
tools matched. Harness `b147ae2` ran worker `0944461` on an isolated validator.
All 23 results matched the [earlier report](evidence/worker-0944461-v70.json).
Of 25 finalized test transactions, 22 succeeded and three were rejected as
expected. Six settlement proofs verified. After two restarts the worker
reconciled the interrupted sell without resubmitting it. The known
[gnark warning](GNARK.md) remains in both reports.

This closes the original workspace search and operator rehearsal. The
[supervised worker](../ops/settlement/runtime/README.md) is a separate build.
The operator report alone cannot verify the setup ceremony, establish
independent review or approve a release.

For the supervised release, the [offline preparation tool](../ops/settlement/runtime/README.md#prepare-the-original-inputs-for-private-review)
selects 48 files for private review. It checks the source and the staged copy
and leaves the original projects in place. Its tests use disposable inputs.

**Settlement host and release.** [Two Render deployments](evidence/2026-12-20-settlement-host.json)
of [the recovery fix](https://github.com/sicutdeusvult/ghost-amm/pull/27)
reopened the same seven-file checkpoint. At each startup the test worker
encrypted a separate synthetic ledger, read the archive back from the
managed disk, rejected a changed receipt and recovered all seven files
into quarantine. Each run used a fresh temporary key. Only the plain test
checkpoint and marker persisted between deployments.

The worker reported one managed ext4 subdirectory. The three dedicated
mounts, separate worker and signer accounts and private proof scratch
directory were absent. This service can monitor the ring and test recovery.
It cannot run the settlement service.

An [existing Linux server](../deployments/settlement/host/README.md#existing-linux-server)
can now be inventoried without privileges. The administrator can then check
three blank mounts against the expected filesystem UUIDs. The
[offline release check](../ops/settlement/runtime/README.md#check-the-review-package-offline)
can compare the proposed release with its report and seven measurements
before verifying both detached signatures. Actual host qualification and
independent approval remain open.

[PR #28](https://github.com/sicutdeusvult/ghost-amm/pull/28) adds an
[original workspace check](RELEASE_INPUTS.md#check-the-original-workspace-in-one-command)
and [offline service preparation](../ops/settlement/runtime/README.md#prepare-the-systemd-files).
The historical manifest matched all 207 archived files. The public
phase-one file matched the recorded digest. The new service preparation
tests used disposable signatures and verified the worker, signer and
one-time initializer units. The [fourth public rehearsal](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50619549580/job/156193836809)
matched all 23 V70 summary fields with six settlement proofs, 25 finalized
transactions and no repeat submissions across two restarts. It used the
public test setup. No production authorization was issued.

**Hosted proving from Rust.** The [Rust client](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50616058525/job/156183016138)
obtained and verified all four [synthetic v1 proofs](evidence/2026-12-20-rust-v1.json)
through the live PrivacyCash relay. Each permit and upload returned HTTP 200.
The client rejected all four altered statements. [PR #25](https://github.com/sicutdeusvult/ghost-amm/pull/25)
also fixed supervisor startup. In an [isolated guest](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50615240574/job/156180431163)
the separate fee signer refused a duplicate after a forced restart. Recovery
matched all seven files on a fresh disk and kept the worker stopped.
A [third public rehearsal](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50615240574/job/156180430968)
matched all 23 summary fields again, with 22 successful test transactions,
three expected rejections and no duplicate submission after restart.

**What still blocks funded trades.** The website provides the interface and
proof relay. The Render [test worker](../deployments/settlement/README.md)
checks storage and observes the ring. It cannot settle orders. The
[settlement service](../ops/settlement/runtime/README.md) still needs all
of the following.

- Qualify a Linux host with separate devices for trade records, encrypted
  backups and the fee signer's journal. Exercise signing, indexing, recovery
  and the full 32-slot settlement deadline on that host under load.
- Obtain the [independent review](SETTLEMENT_REVIEW.md) and separate owner
  authorization for the actual release and limits.
- [Pool governance](GOVERNANCE.md) controls mainnet ring activation. Both
  finalized views still reported it pending at slots 483,786,586 and 483,786,584.

**Settlement with public test keys.** [PR #23](https://github.com/sicutdeusvult/ghost-amm/pull/23)
completed a buy, sell, fee claims, withdrawals and an expired-deposit
refund on two fresh ledgers. The [first run](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50608960262/job/156160694438)
and [repeat run](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50609823574/job/156163421280) used different genesis hashes.
The [transaction results](evidence/2026-12-20-seeded.json) show 22 successes
and three expected rejections on each ledger. Both runs verified six
settlement proofs, recovered the interrupted sell without resubmission
and matched all 23 V70 summary fields, including the known gnark warning.
All transaction sizes and fees matched between runs. Slot numbers differed
on 11 rows and compute use differed on six. The
[separate control](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50608960163/job/156160694095)
rebuilt both archived worker executables with their original SHA-256 values.
The [public rehearsal](../ops/settlement/seeded/README.md) uses test keys
and cannot verify the original market and refund proving projects.

**Recovery and activation.** The [guest test](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50609823574/job/156163421519)
booted the host setup, sealed an encrypted snapshot and forced a reset
with three mounted disks. The next boot recognized all three disks in a
different order. With the source unmounted it recovered seven files onto
a fresh fourth disk and kept the worker in quarantine. The
[CloudFormation template](../deployments/settlement/host/README.md)
passed static validation against three regional schemas. No cloud host
was provisioned. Both [mainnet reads](evidence/2026-12-20-readiness.json)
still showed activation pending. Funded order entry stays closed.

**Settlement candidate.** [PR #22](https://github.com/sicutdeusvult/ghost-amm/pull/22)
adds a [separate supervised build](../ops/settlement/runtime/README.md).
The [binary check](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50603406458/job/156143247733)
verified the signed Helius v1 policy, enclave image and four key entries over
direct HTTPS. The [restore drill](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50603406458/job/156143247787)
matched seven files across three disposable filesystems. Two finalized
reads at slots 483739885 and 483739888 matched the deployed Ghost executable
and both application verifiers. Activation was pending. No new worker runs on
mainnet. The operator has since checked the original V70 projects. Host
qualification, live timing and recovery trials, approval signatures and
independent review remain outstanding.

**Helius hosted proofs.** The [live relay test](HOSTED_ROUTES.md) verified
all four synthetic Ghost proofs on SDK 0.9 and rejected four alternate
statements. SDK 0.10 received four authenticated `proving_key_not_served`
refusals. The [report](evidence/2026-12-20-helius.json) includes the key,
statement and proof hashes. Production stays on v1. Trading remains closed.

**V70 rehearsal for 0944461.** The [operator report](evidence/worker-0944461-v70.json)
matches all 23 expected summary fields and the [published hashes](evidence/worker-0944461.json).
The local validator finalized 25 synthetic transactions, including three
expected rejections. The worker recovered the original sell without sending
another transaction. Independent ledger review remains open.

**Reproduction checks.** The [client and relay tests](../launchpad/tests/release-controls.test.ts)
exercise wallet confirmation, cancellation, indexer reads and simultaneous
proof requests. The [offline proof checker](HOSTED_PROOFS.md) accepts four
synthetic responses and rejects each alternate statement. The
[storage kit](../ops/settlement/STORAGE_KIT.md) checks planned restarts
and encrypted recovery onto a second disk. The
[guest boot exercise](../ops/settlement/BOOT_DRILL.md) uses disposable
filesystems. None of these tests authorizes production settlement.

**Order review.** The wallet pins the quoted amounts, fee, change, price limit
and expiry to the selected mint and side. Buyers see the final terms before
signing. A changed quote needs a new review. The same check applies to both
shielded order paths in the client. Private orders remain closed.

**Relay capacity.** The launchpad separates uploads from provider requests.
It limits the time spent reading a body, keeps separate capacity for wallet
queries, metadata and proofs, and counts provider work even if a request
fails. The relay checks SDK routes and returns typed data with local browser
policies. [The test guide](VERIFY.md#launchpad-client-and-server-checks)
covers both response formats and wallet changes. These limits apply to one
process. They reset on restart. Keep separate spending limits with the provider.

**Staging.** The [Render monitor](../deployments/settlement/README.md) created
a synthetic record at 18:27:28 UTC on `f546d38`. After a second deployment,
`ac2f840` reopened it at 18:36:42 UTC and matched the pre-recorded digest.
Both deployments reported a rejection by the production storage guard.
The [dedicated volume kit](../ops/settlement/HOST_VOLUME.md) passed a separate
[clean ext4 remount and disk-full test](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50523654248/job/155894327817)
on disposable storage. The [guest restart test](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50529198009/job/155911605763)
passed both clean shutdown and a forced reset. Both ext4 journals needed
recovery after the reset and were clean after restart. A separate
[encrypted recovery test](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50529198009/job/155911606125)
matched all seven files with the source disk detached. The recovered
files stayed quarantined. A real production host still needs qualification.

The [local reader tests](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50523654248/job/155894328095)
repeated all seven fresh proofs and six cross-version checks. The
[validator run](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50523654333/job/155894327770)
rebuilt the same worker and fixture binaries as the 0944461 rehearsal and
repeated the 15-transaction deposit control. Independent review remains open.

**Worker candidate and live terminal.** The [Recovery tab](https://privacycash.fun/ghost-amm#recovery)
compares the operator's interrupted sell with a separate withheld deposit control.
The [new worker](../ops/settlement/CANDIDATE.md) authenticates its local API and
records the signed transaction's digest before submitting. In the [candidate job](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50487188843/job/155781678699),
the first deposit survived a lost confirmation. The second reached finality with matching
bytes. A third was withheld until its blockhash expired. All 15 submitted transactions
finalized, including three expected rejections. This job exercised no V70 fills.
[Current network checks](evidence/2026-12-19-readiness.json) found the four digests
in the pool image and none in the attested v2 catalog.

**Settlement recovery.** On isolated Agave, we stopped the Rust sender
after a deposit was accepted and before the first confirmation reply.
[The test](INTERRUPTION.md) recovered that deposit and finalized 15
transactions. In a separate [V70 operator run](evidence/worker-6b5be48.json),
the worker lost the sell confirmation. The original sell matched the
saved intent and the restart sent zero transactions. The
[storage checks](../ops/settlement/README.md) cover a killed writer,
incomplete records and conflicting receipts. The [prover comparison](PROVIDER_REVIEW.md)
found different catalogs on the two attested endpoints. Production remains
closed pending [independent review](SETTLEMENT_REVIEW.md), compatible
proving, governance approval and a tested production service.

**What can I try?** Open **Local simulator** and choose a fee tier. Buy enough to complete the
bonding curve, then sell some tokens into the pool. Switch between price and valuation, inspect
the volume of each fill and reset to start again. The ECHO chart uses local inputs and simulated
trades. It requires no wallet and sends no transactions.

**Try an order that waits.** After the first trade, select **Limit** and choose a buy or sell price.
Up to six orders can wait for 1, 5 or 15 minutes. Only trades you simulate move the price.
If an order expires, recover its reserved SOL or tokens under **Local orders & recovery**.
Choose **Keep on reload** to save the simulation inputs in this tab. The saved history excludes
wallet details and custom token names. In the example below, order 37 is waiting after 36 fills.

**Can I trade privately on mainnet?** No. The program is deployed and registered. Ring activation is
pending, the website has no connected settlement service and the market list is empty. The site
keeps launches and orders closed pending independent review.

[![Desktop terminal with local ECHO fills, a queued limit buy and mainnet activation status](pictures/terminal/echo.png)](https://privacycash.fun/ghost-amm)

## ECHO traded through the settlement worker

On 19 December the operator reported **25 finalized transactions on one isolated validator**.
The [V70 worker](WORKER_REHEARSAL.md) handled a buy that graduated ECHO, restarted after
confirmation and filled a sell. The creator and platform claimed their fees. Repeated claims
produced no additional payments. The seller and creator withdrew part of their payouts.
An expired order returned 0.1 test SOL as a shielded note.

The [operator summary](evidence/worker-77e5878.json) includes three expected rejections.
The service used synthetic identities and local governance. The [gnark warning](GNARK.md)
remains open. Production trading remains closed.

## Earlier settlement on a local validator

On 18 December the operator reported a fresh [V68A run](SETTLEMENT_INPUTS.md#run-the-historical-settlement-test-in-isolation)
on three synthetic markets. **All 87 transactions finalized.** The validator accepted 65 and
rejected 22 as expected. Eight orders came from shielded notes and ten from public deposits.
Thirteen orders filled and five were refunded. The runner verified 31 application proofs
and reconciled the ledger without a retry.

The run used revision 7 and deliberately insecure seeded keys. The V70 worker run
above used the original proving projects on a separate ledger.

## Archived proofs and fresh tests

The operator reported that the [offline verifier](PROOF_CHECKS.md#replay-archived-application-proofs)
accepted **23 V70 market proofs and one refund proof** with the deployed verification keys.
The seeded opening control passed only under its test key. The V68A archive separately passed
23 market and eight refund checks with test keys. Across the 56 proofs, every wrong key and
every changed public input was rejected. The replay checked saved statements. It could not
reconstruct the intended actions or confirm what the validator accepted.

The [fresh proof check](PROOF_CHECKS.md#generate-fresh-synthetic-proofs) builds the statements from
synthetic transactions, generates new SPR and GHOST proofs and checks their shared transaction
hashes. Only an operator with the original proving projects can run the release-key portion.

## ECHO on Agave

The [validator rehearsal](AGAVE_REHEARSAL.md) used the deployed GHOST and pool executables on
three new, isolated ledgers. **39 transactions succeeded and 19 failed as expected.** All 58
reached finality. A failed launch restored the creator's supply and mint authority. A successful
launch created ECHO and deposited both starting notes. The local market remained unopened.
Read the [receipts](evidence/agave-50332272511.json) and the [operator input checklist](RELEASE_INPUTS.md).

## Two encrypted orders, two possible outcomes

The [local VM](SVM_REHEARSAL.md) ran the same GHOST program bytes recorded on mainnet.
It accepted a buy order funded with 0.4 test SOL, a withdrawal of 0.2 SOL from change,
and a sell order for three million synthetic tokens. All five tree roots matched the client.
Altering a proof, repeating a spend or adding a failing instruction to an atomic transaction
left the protected accounts unchanged. In total, 27 transactions succeeded and 14 failed as expected.

The [Rust engine](SVM_REHEARSAL.md#check-the-same-orders-in-rust) recovered those orders.
We tested two outcomes separately using disposable keys. Both orders could be refunded in full
after expiry. In a separate run with assumed pool reserves, both orders could fill before expiry.
The VM market itself remained unopened. The V70 worker run used a separate market and ledger.

[Compare Rust and JavaScript](../tools/sdk-vectors.md) · [Check governance status](GOVERNANCE.md) · [See the release criteria](AUDIT_SCOPE.md#release-decision)

## From a buy to a refund

A buyer commits to an order with a price limit, a final slot and a payment address. The settlement
service can read the order. The public sees a rounded market view. A direct SOL deposit exposes the
source and amount. See [the trust model](TRUST.md) before treating an order as private.

A valid fill can spend the order through its final slot. Once that slot passes, an unfilled order
can instead return the entire input asset to the committed address. A buy returns SOL and a sell
returns tokens. The [3% example](LOCAL_SETTLEMENT.md) follows 101.25 simulated SOL through
graduation, a sale, a second buy and an expired order. The refund is **3.632094902 SOL**.

| What we ran | What it establishes |
| --- | --- |
| [Client and accounting](../launchpad/ops/engine-lifecycle.ts) | Four unsigned messages and eight simulated receipts per run. A separate [integer checker](../tools/check_lifecycle.py) reconciled the 2%, 3% and 4% scenarios. |
| [Rust host](HOST_TESTS.md) | 16 tests passed. Native constraints checked 18 market transitions and both kinds of expired orders. |
| [Service restart](../launchpad/ops/engine-local-service.ts) | The TypeScript client reached all seven routes on a real local process. It recovered a registered address after a torn write and refused a damaged initial record. The RPC fixture served an empty ledger. |
| [SPR proofs](AUDIT_SCOPE.md#isolated-pool-proofs) | Eight proofs verified across four pool circuits. Sixteen checks rejected changes to proofs or public inputs. The pinned prover logged a gnark version warning. |
| [Joint proof run](PROOF_CHECKS.md#run-both-proof-systems-together) | The same synthetic transactions passed eight SPR and six GHOST checks, including a full refund. Both exported GHOST keys matched the repository’s deliberately insecure test keys. No production key was used. |
| [Verifier controls](PROOF_CHECKS.md) | Six Rust and nine Node checks passed using a public arithmetic control and invalid GHOST inputs. The test and deployed keys differ. |
| [Launchpad snapshot](../launchpad) | 1,362 tests passed and 135 were skipped. This snapshot uses the TypeScript 0.9.0-alpha SDK. The service uses Rust SDK 0.10.0. The 0.10.0-alpha client produced the VM fixtures separately. |

The checks in this table use disposable data and run separately from the V68A validator.
See the [earlier V68A and V70 reports](STATUS.md) for the original operator runs.

## What is on Solana

The [mainnet build](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50300834999) passed.
The [read-only preflight](../launchpad/ops/engine-preflight.ts) checked the program and registration at
finalized slot **483,013,452**. A [second check](../tools/check_mainnet.py) at **483,022,142**
confirmed the same binary and inactive ring. Read again before relying on any status.

| Field | Observation |
| --- | --- |
| Program | [DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp](https://explorer.solana.com/address/DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp) |
| Deployed | Slot 477,906,333 · 94,840 bytes |
| Full file SHA-256 | `a4f1387c6364806454d7d2c6eb2044e10693f0e4c4beafa50c830481f162beee` |
| Ring | [FpgJWBu2xjZSFKgTU3hSE6Wjt3HFjNuLbULo6KV3f8AJ](https://explorer.solana.com/address/FpgJWBu2xjZSFKgTU3hSE6Wjt3HFjNuLbULo6KV3f8AJ) · awaiting governance activation |
| Upgrade control | A single wallet can replace the program. See [deployment details](../deployments/mainnet/README.md). |

## Elsewhere on privacycash.fun

The [PRV/SOL page](https://privacycash.fun/token?mint=GKg5RfhuCVprXSyESwpNznuzrWD5mCmjeg1eb1LejyZP)
shows a **public Meteora market**. The desk route labeled “Ghost fill” on that page is separate
from Ghost AMM. None of the charts below shows private Ghost AMM trades or balances.

- **Trades** streams a partial sample of up to 30 finalized swaps and falls back to polling.
  Set a one-time SOL price alert in the tab. A move outside the observed sample can be missed.
- **Candles** use observed closes. RSI (14) needs 15 closes, the MACD line needs 26
  and the signal and histogram need 34. Switch from Ticks to a longer view for the full MACD.

[![PRV and SOL candles with volume, RSI and MACD](pictures/terminal/public-swaps.png)](https://privacycash.fun/token?mint=GKg5RfhuCVprXSyESwpNznuzrWD5mCmjeg1eb1LejyZP)

**Holders** samples up to 20 of the largest public token accounts. Refresh twice to compare
balances or turn on 30-second updates while the page is visible. Compare the latest sample with
the previous or oldest of up to 12 snapshots held in page memory. A pool or custodian can represent
many holders. A balance change alone cannot identify a trade or a person.

![Public PRV distribution with two finalized snapshots and 20 comparable groups](pictures/terminal/movement.png)

| [Ghost on mobile](https://privacycash.fun/ghost-amm) | [Portfolio](https://privacycash.fun/portfolio) |
| --- | --- |
| <img src="pictures/terminal/mobile.png" width="300" alt="Mobile Ghost simulator and activation status"> | <img src="pictures/terminal/portfolio.png" width="300" alt="Portfolio with no wallet selected"> |

- **[Portfolio](https://privacycash.fun/portfolio)** estimates realized and unrealized Rings P&amp;L
  from matched deposits and withdrawals in local history. It uses weighted average cost and keeps SOL
  and USDC separate from manual USD figures. Unmatched flows, public change, extra proceeds and
  network fees fall outside the estimate. Positions must reconcile with the available balance.
- **[Wallet](https://privacycash.fun/wallet)** supports mobile connection and a manual check of up to
  eight recent public transactions. An unknown result never triggers an automatic retry.
- **Creator dashboard** in Wallet lists up to 100 launches and checks eligible Meteora fees on the curve and the largest
  pool position separately. It checks amounts again at confirmation. No funded claim was made in this test.

These screenshots show the website on December 18. The [launchpad directory](../launchpad) preserves
a separate test snapshot. See the [settlement and proof work](https://github.com/sicutdeusvult/ghost-amm/pull/3)
for the code and reproducible checks behind the service.

## Before the first private market

1. Independently reproduce the [worker rehearsal](WORKER_REHEARSAL.md) and [lost confirmation test](INTERRUPTION.md) with the proposed release client, supported prover and service. Also test a fill that never lands.
2. Finish SDK compatibility work, especially incomplete history, wallet recovery and prevention of duplicate spends. Review proof setup and upgrade control independently.
3. Validate a durable, isolated service, its signer, indexer, prover and restart policy. Recheck governance activation and all [release criteria](AUDIT_SCOPE.md) before any capped pilot.

[Mainnet build and IDL changes](https://github.com/sicutdeusvult/ghost-amm/pull/1) · [Read-only preflight and rehearsal](https://github.com/sicutdeusvult/ghost-amm/pull/2) · [Report a concern privately](../SECURITY.md)
