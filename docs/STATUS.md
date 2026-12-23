# Where GHOST stands

**23 December 2026.** [The pool upgrade](SPP_V11.md) replaced all four
Ghost keys. The current v2 catalog matched one. The ring remains inactive.
The earlier results below apply to the historical releases.

**18 December 2026** · [Latest progress](PROGRESS.md) · [Settlement checks](LOCAL_SETTLEMENT.md) · [Review packet](AUDIT_SCOPE.md)

The [mainnet build](https://github.com/sicutdeusvult/ghost-amm/actions/runs/50300834999) passed.
The finalized read at slot 483,013,452 found a registered ring awaiting activation. The production
service remained disconnected. Local proof and service checks do not authorize a launch.

## Historical report from 10 December 2026

Every line says where it comes from: the ledger, a run on the operator's machine, or a
run in the authoring sandbox. Nothing here is a promise.

## In one paragraph

The program is on mainnet and its ring is registered with the shielded pool. The ring is not activated, so the
pool refuses everything in it: nothing can be launched or traded. No service runs against mainnet. Every test
so far ran on a local validator. Nobody but the writers has reviewed any of it.

## On mainnet

Reported by the operator on 5 December 2026, from their own commands. [deployments/mainnet](../deployments/mainnet/README.md)
has the commands that read the same from the ledger.

| | |
|---|---|
| Program | `DKNhicW6jXV2o5goNqFrKqNTii7ZSP8guZPM2chqYqQp` |
| Loader | the upgradeable loader; program data at `rDmHkhC7e5rW75fEQVU3iayG2mZBJRHKkSDMKTK563Y` |
| Deployed in slot | 477906333 |
| Size | 94,840 bytes |
| SHA-256 of the program file | `a4f1387c6364806454d7d2c6eb2044e10693f0e4c4beafa50c830481f162beee` |
| May be replaced by | `4SzSXhgfpshaubUusMSNu6ePP7Ysmi9yDyeMN37vjgr7`, one wallet of the operator's |
| Ring registration | account `FpgJWBu2xjZSFKgTU3hSE6Wjt3HFjNuLbULo6KV3f8AJ` |
| Registration transaction | `285tYun3qL66Y1ZSzwGeJAziL2NzwQYZRNKeEk67m6MvxAbhdNX9oAzUzeYMfCybse57RJg7noe61bFd8tMBgTNh` |
| Ring | registered, **not activated**: it waits for the pool's governance |
| Markets | none |
| Service | none runs |

The program file on mainnet is the one the launchpad's gate builds from the operator's keys folder and values
file: the gate V70 built it again on 10 December and got the same digest.

## The keys of the two relations

| | |
|---|---|
| Phase-1 file | the public file `powersOfTau28_hez_final_15.ptau` |
| Parts | one, added by one person on the operator's machine |
| Record of the market key | SHA-256 `d870992b6533aee240755cad4225062b0f8b202af1bd7ebd991a59dcecb66ab8` |
| Record of the refund key | SHA-256 `7d677a8d259f5438a46c608929a2519dcb93e401b4ac252e2dea1e58d32afb4a` |

A key with one part can be forged under by whoever added that part, if they kept their random numbers.

## What was tested, and where

| What | Gate | On the operator's machine | What ran |
|---|---|---|---|
| The engine: program revision 7, the two relations, the service reading the ledger by names | V68A | passed, 10 December 2026 | A local validator of Agave 4.3.2 with the pinned pool program. 87 transactions. Every proof of the pool made by the pool's prover on that machine. A checker that shares no code with the run rebuilt every statement and predicted every answer of the service. |
| The launchpad with the engine in it, the program built for the operator's address and keys, its deployment rehearsed, the pages in Chrome | V70 | passed, 10 December 2026 | Local validators. The launchpad's whole suite: 74 files, 1,336 tests passed, 135 skipped. |

In the authoring sandbox the same gates ran with stand-ins for the pool's proofs, and were made to fail on
purpose in many ways to see that they stop. The notes of each gate list those trials (section 7 or 8 of each).

A gate passing says that what it tests behaved as written on one machine with one validator. It does not say
the design is right.

## Not done

**Review**
- No audit. No review of the relations, the program, the service or the launchpad by anybody but the writers.

**Keys and control**
- A setup of the keys with several independent people.
- The right to replace the program is one wallet's. It has not been given up or put under several keys.
  Giving it up cannot be taken back, and a program whose keys get another part is another file.

**The network**
- Activation of the ring by the pool's governance.
- A rehearsal on a real network. The service has not met a real node, a fork, load, or another writer.
- The service's client has not been run against a real provider's node. `gates/tools/ghost-node-check.sh`
  does that, reading only; no result is recorded here yet.

**The service**
- Where it runs: a machine with a disk that stays, and a prover for the pool's proofs.
- Nothing starts it again by itself after it ends with status 4.
- A prover and an indexer of the pool for a ring of its own on mainnet: a question for the pool's maker.

**The launchpad**
- The advisories against its packages. `npm audit` names 23 of them (7 high, 8 moderate, 8 low, none critical),
  18 without the development tools. Most come with the Solana packages the site uses. Nobody has gone through
  them.
- Selling from the page. The flow exists and ran on a ledger in a test; the page does not offer it, because a
  browser has no way yet to learn where its note is in the pool's tree or to have the pool's proof made.
- A look at the pages in Safari on a phone. They were tested in Chrome.

## Known weaknesses, found and not yet fixed

- **Sequence.** The market relation fixes the price given the state, not the order of fills. Whoever runs the
  service can place its own orders around another's, inside that order's limit.
- **A late name that made no leaf**, named by a node more than 100 slots late or across a restart of the
  service, is not found (`LEDGER-BY-NAMES.md`, section 4).
- **A node that answers with a server error in a body the client can parse** is not asked again: the service
  ends there and has to be started again. Found on 10 December 2026 while trying the node check against a
  node that was wrong on purpose.
- **A lost pool key stops a market for good**, and its fees stay owed inside the pool.

## What is not part of the release

The launchpad repository also holds launches on Meteora curves and an earlier program for public native
markets. With `GHOST_ENGINE_ONLY=YES` both are closed. Their code and their tests are still in `launchpad/`,
because the site was tested with them in it.
