# The gates

A gate is one shell file that tests one step. It writes the sources of that step, builds them, starts a
validator on loopback, runs everything, and then runs a checker that shares no code with what it checks and
reads only what the run left behind. It ends with a line that says PASSED, or it stops and says why. A gate
deploys nothing and uses no key of anybody.

Nothing was added to the engine or to the launchpad without a gate that passed first on the operator's machine.

[docs/VERIFY.md](../docs/VERIFY.md) says what a gate needs and how to run one. The notes each gate wrote are in
[docs/notes](../docs/notes).

```
engine/      the newest gate of the engine
launchpad/   the newest gate of the launchpad
tools/       what goes with them: the keys of a setup, the values a program is built for, a check of a node
history/     every earlier gate, as it was delivered
```

Every file here is as it was delivered and run. `tools/verify_tree.py` reads the two newest gates and holds the
sources of this repository against what they pin.

## The engine

In order. *Chain* means: the newest gate checks the seal of what this gate left behind. The first three steps
of the chain, V45 FIX1, V46B1 and V46B2, are older than this repository and are not in it.

| Gate | File | | What it added |
|---|---|---|---|
| V46B3 | `history/engine/ghost-atomic-cpi-v46b3-signed-settlement.sh` | replaced by FIX1 | |
| V46B3 FIX1 | `history/engine/ghost-atomic-cpi-v46b3-fix1-signed-settlement.sh` | chain | A sealed fixture replayed as signed transactions on a local validator. |
| V46C1 | `history/engine/ghost-atomic-cpi-v46c1-default-ring-proofs.sh` | chain | Proofs for notes whose reserve owner is a program address. |
| V46C2 | `history/engine/ghost-atomic-cpi-v46c2-default-ring-program.sh` | chain | The program for those notes, in a simulator, with the pinned program of the pool. |
| V46C3 | `history/engine/ghost-atomic-cpi-v46c3-signed-lifecycle.sh` | chain | The same lifecycle as signed transactions on the pinned validator. |
| V46D1 | `history/engine/ghost-atomic-cpi-v46d1-reserve-checkpoint.sh` | chain | Revision 2: every operation publishes the opening of its state. |
| V46D2 | `history/engine/ghost-atomic-cpi-v46d2-private-checkpoint.sh` | chain | The checkpoint, encrypted: its proofs. |
| V46D3 | `history/engine/ghost-atomic-cpi-v46d3-private-checkpoint-program.sh` | chain | Revision 3: the program for the private checkpoint. |
| V46D4 | `history/engine/ghost-atomic-cpi-v46d4-signed-recovery.sh` | chain | Revision 3 on a ledger, and a pool recovered from that ledger. |
| V46D5 | `history/engine/ghost-atomic-cpi-v46d5-live-proofs.sh` | chain | Every proof made during the run, from recovered data. |
| V46E1 | `history/engine/ghost-atomic-cpi-v46e1-private-funding.sh` | chain | Private funding and withdrawals. |
| V47A | `history/engine/ghost-atomic-cpi-v47a-launch-profile.sh` | replaced by FIX1 | |
| V47A FIX1 | `history/engine/ghost-atomic-cpi-v47a-fix1-launch-profile.sh` | chain | The launch profile as a relation: supply, curve, fee, split, locked liquidity. |
| V47B | `history/engine/ghost-atomic-cpi-v47b-launch-program.sh` | not in the chain | Revision 4: a program for the launch profile, before there were orders. |
| V48A | `history/engine/ghost-atomic-cpi-v48a-ring-rail.sh` | a study | What the pool's rails for rings do, measured. |
| V48B | `history/engine/ghost-atomic-cpi-v48b-order-rail.sh` | replaced by FIX1 | |
| V48B FIX1 | `history/engine/ghost-atomic-cpi-v48b-fix1-order-rail.sh` | a study | Orders on the pool's rail for rings, measured. |
| V49A | `history/engine/ghost-atomic-cpi-v49a-market-door.sh` | chain | The two relations: the market relation and the refund relation. |
| V49B | `history/engine/ghost-atomic-cpi-v49b-market-program.sh` | chain | Revision 5: the program that is the ring. |
| V50A | `history/engine/ghost-atomic-cpi-v50a-market-service.sh` | chain | The service, as a program of its own. |
| V51A | `history/engine/ghost-atomic-cpi-v51a-signed-service.sh` | chain | The service on a ledger that checks signatures. |
| V52A | `history/engine/ghost-atomic-cpi-v52a-one-transaction.sh` | chain | Revision 6: one transaction a delivery. |
| V53A | `history/engine/ghost-atomic-cpi-v53a-node-ledger.sh` | chain | The service asks a node, and follows the pool's tree itself. |
| V54A | `history/engine/ghost-atomic-cpi-v54a-front-door.sh` | chain | The service by itself, with a door. |
| V54B | `history/engine/ghost-atomic-cpi-v54b-suite.sh` | chain | Its record, the pool's earlier roots, an indexer, the one view the public is shown. |
| V57A | `history/engine/ghost-atomic-cpi-v57a-pool-numbers.sh` | chain | The number the pool gives a token. |
| V58A | `history/engine/ghost-atomic-cpi-v58a-refunds.sh` | chain | The service pays back an order nobody filled. |
| V62A | `history/engine/ghost-atomic-cpi-v62a-tokens-stay-in.sh` | chain | Revision 7: the tokens of a launch do not leave the pool. |
| **V68A** | `engine/ghost-atomic-cpi-v68a-ledger-by-names.sh` | **newest** | The service reads the ledger by what its node names, and checks the node. |

## The launchpad

Each launchpad gate takes the candidate of an engine gate, the launchpad repository, and from V63B on a keys
folder. Each stands by itself: the newest holds everything the ones before it added.

| Gate | File | | What it added |
|---|---|---|---|
| V55A | `history/launchpad/ghost-launchpad-v55a-engine-client.sh` | replaced by FIX1 | |
| V55A FIX1 | `history/launchpad/ghost-launchpad-v55a-fix1-engine-client.sh` | | The launchpad's client of the engine. |
| V55B | `history/launchpad/ghost-launchpad-v55b-transactions.sh` | | The launchpad's transactions, on a ledger. |
| V56A | `history/launchpad/ghost-launchpad-v56a-together.sh` | | The launchpad and the service, together on a ledger. |
| V56B | `history/launchpad/ghost-launchpad-v56b-flows.sh` | | The flows of the page, on a ledger. |
| V57B | `history/launchpad/ghost-launchpad-v57b-paid.sh` | | What a wallet was paid. |
| V58B | `history/launchpad/ghost-launchpad-v58b-paid-back.sh` | | An order that was not filled comes back. |
| V59B | `history/launchpad/ghost-launchpad-v59b-sold.sh` | | A wallet sells what it bought. |
| V60B | `history/launchpad/ghost-launchpad-v60b-taken-out.sh` | | A wallet takes its SOL out of the pool. |
| V61B | `history/launchpad/ghost-launchpad-v61b-fates.sh` | | Every order says what became of it; a wallet buys from inside the pool. |
| V62B | `history/launchpad/ghost-launchpad-v62b-stays-in.sh` | | The tokens of a launch stay in the pool, seen from the launchpad. |
| V63B | `history/launchpad/ghost-launchpad-v63b-keys-and-curve.sh` | | The keys of a setup made in parts; a market that completes its curve. |
| V64 | `history/launchpad/ghost-launchpad-v64-your-program.sh` | | The program built for one address and one platform wallet, with the keys of a setup; its deployment rehearsed. |
| V65 | `history/launchpad/ghost-launchpad-v65-markets-and-page.sh` | | The markets listed from the ledger; the page pressed in a real browser. |
| V66 | `history/launchpad/ghost-launchpad-v66-the-engine-alone.sh` | | The engine as the site's one way to launch, behind one setting. |
| V67 | `history/launchpad/ghost-launchpad-v67-ready-and-waiting.sh` | | The site reads from the ledger where the engine stands, and keeps its form closed until the ring is active. |
| V68 | `history/launchpad/ghost-launchpad-v68-on-one-screen.sh` | replaced by V69 | Every page on one screen. Taken out again: the pages scroll. |
| V69 | `history/launchpad/ghost-launchpad-v69-a-launchpads-shape.sh` | replaced by V70 | It stopped on the operator's machine for a reason that was in one of its tests. |
| **V70** | `launchpad/ghost-launchpad-v70-a-launchpads-shape.sh` | **newest** | A bar across the top, every token as a card, a summary beside the launch form. |

## The tools

| File | What it is |
|---|---|
| `tools/ghost-keys.sh` | The setup of the two key pairs, made in parts by several people one after another. Nothing in a keys folder is secret. |
| `tools/ghost-values.sh` | The two public values a program is built for, made from two key files. It sends nothing anywhere and copies neither file. |
| `tools/ghost-node-check.sh` | Asks a node what the service will ask it, with the service's own client. Reading only. |
